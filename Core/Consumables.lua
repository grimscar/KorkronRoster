local _, KR = ...

local Consumables = {}
KR.Consumables = Consumables

local Comm, Recipes, Ranks = KR.Comm, KR.Recipes, KR.Ranks
local Data = KR.ConsumableData

local MAX_TARGET = 9999
local FUTURE = 3600
local Now = GetServerTime or time

local consumableOf, partOf = {}, {}
for _, c in ipairs(Data.consumables) do consumableOf[c.id] = c end
for _, p in ipairs(Data.parts) do partOf[p.id] = p end

local shareStarted = {}
local catchingUp

local function Book()
    local key = KR.DB:GetGuildKey()
    if not key then return nil end
    local all = KR.db.consumableTargets
    all[key] = all[key] or {}
    return all[key]
end

local function Encode(cmd, id, t)
    return table.concat({ cmd, id, t.n, t.stamp, t.by }, "^")
end

local function Decode(msg)
    local _, id, n, stamp, by = strsplit("^", msg)
    id, n, stamp, by = tonumber(id), tonumber(n), tonumber(stamp), KR.NameKey(by)
    if not (id and consumableOf[id] and n and stamp and by) or n < 0 or n > MAX_TARGET or n % 1 ~= 0 then return nil end
    return id, { n = n, stamp = stamp, by = by }
end

local function Newer(a, b)
    if a.stamp ~= b.stamp then return a.stamp > b.stamp end
    return a.by > b.by
end

local function Merge(id, t)
    local book = Book()
    if not book or t.stamp > Now() + FUTURE then return false end
    local old = book[id]
    if old and not Newer(t, old) then return false end
    book[id] = t
    return true
end

function Consumables.CanSet()
    return Ranks.AmOfficer()
end

function Consumables.Get(id)
    local book = Book()
    return book and book[id]
end

function Consumables.Target(id)
    local t = Consumables.Get(id)
    return t and t.n or 0
end

function Consumables.SetTarget(id, n)
    local book = Book()
    n = tonumber(n)
    if not book or not consumableOf[id] or not n or not Consumables.CanSet() then return false end
    n = math.max(0, math.min(MAX_TARGET, math.floor(n)))
    local old = book[id]
    if n == (old and old.n or 0) then return false end
    local t = { n = n, by = KR.PlayerName(), stamp = math.max(Now(), old and old.stamp + 1 or 0) }
    book[id] = t
    Comm:Send(Encode("CT", id, t), "NORMAL")
    KR:Fire("DATA_UPDATED")
    return true
end

function Consumables.InBank()
    local counts = {}
    for _, snap in pairs(KR.BankStock.Tabs()) do
        for id, n in pairs(snap.items) do counts[id] = (counts[id] or 0) + n end
    end
    return counts
end

local function Scanned(built)
    local seen = Recipes.GetIndex().newest[built.id]
    if not seen or seen.scanned <= (Data.stamp or 0) then return nil end
    local wanted, takes = {}, {}
    for _, t in ipairs(built.takes) do wanted[t[1]] = t[2] end
    local same = #seen.recipe.reagents == #built.takes
    for _, rg in ipairs(seen.recipe.reagents) do
        local part = rg.itemID and partOf[rg.itemID]
        if not rg.itemID or rg.count < 1 or (built.step and part and part.step >= built.step) then return nil end
        takes[#takes + 1] = { rg.itemID, rg.count }
        same = same and wanted[rg.itemID] == rg.count
    end
    if #takes == 0 or same then return nil end
    return { id = built.id, name = built.name, by = built.by, makes = built.makes, step = built.step, takes = takes,
        scanned = seen.scanned, crafter = seen.by }
end

function Consumables.Recipe(id)
    local built = consumableOf[id] or partOf[id]
    if not (built and built.takes) then return built end
    return Scanned(built) or built
end

function Consumables.BuyPart(id)
    return KR.db.settings.buyParts[id] == true
end

function Consumables.SetBuyPart(id, buy)
    if not partOf[id] then return end
    KR.db.settings.buyParts[id] = buy or nil
    KR:Fire("DATA_UPDATED")
end

local function Takes(recipe, crafts, need, raw)
    for _, t in ipairs(recipe.takes) do
        local into = partOf[t[1]] and need or raw
        into[t[1]] = (into[t[1]] or 0) + t[2] * crafts
    end
end

function Consumables.PlanFor(targetOf, stock)
    local plan = { consumables = {}, parts = {}, materials = {} }
    local need, raw = {}, {}
    for _, c in ipairs(Data.consumables) do
        local target, have = targetOf(c.id), stock[c.id] or 0
        local short = math.max(0, target - have)
        local crafts = c.makes and math.ceil(short / c.makes) or 0
        if crafts > 0 then Takes(Consumables.Recipe(c.id), crafts, need, raw) end
        plan.consumables[c.id] = { target = target, have = have, short = short, crafts = crafts }
    end
    for i = #Data.parts, 1, -1 do
        local p = Data.parts[i]
        local needed = need[p.id] or 0
        local have = math.max(0, (stock[p.id] or 0) - targetOf(p.id))
        local short = math.max(0, needed - have)
        local buy = Consumables.BuyPart(p.id)
        local crafts = buy and 0 or math.ceil(short / p.makes)
        if crafts > 0 then Takes(Consumables.Recipe(p.id), crafts, need, raw) end
        plan.parts[p.id] = { need = needed, have = have, short = short, crafts = crafts, buy = buy }
    end
    for _, m in ipairs(Data.materials) do
        local needed, have = raw[m.id] or 0, stock[m.id] or 0
        plan.materials[m.id] = { need = needed, have = have, short = math.max(0, needed - have) }
    end
    for id, needed in pairs(raw) do
        if not plan.materials[id] then
            local have = stock[id] or 0
            plan.materials[id] = { need = needed, have = have, short = math.max(0, needed - have), extra = true }
        end
    end
    return plan
end

function Consumables.Plan()
    return Consumables.PlanFor(Consumables.Target, Consumables.InBank())
end

local function AddMaterials(recipe, crafts, into)
    for _, t in ipairs(recipe.takes) do
        local part = partOf[t[1]]
        if part and not Consumables.BuyPart(part.id) then
            AddMaterials(Consumables.Recipe(part.id), crafts * t[2] / part.makes, into)
        else
            into[t[1]] = (into[t[1]] or 0) + crafts * t[2]
        end
    end
end

function Consumables.MaterialsForOne(id)
    local made = consumableOf[id] or partOf[id]
    if not (made and made.takes) then return nil end
    local materials = {}
    AddMaterials(Consumables.Recipe(id), 1 / made.makes, materials)
    return materials
end

function Consumables.Crafters(id)
    local entry = Recipes.GetIndex().byItem[id]
    return entry and entry.crafters or {}
end

local function Digest()
    local parts = {}
    for id, t in pairs(Book() or {}) do parts[#parts + 1] = id .. "=" .. t.n .. "@" .. t.stamp .. t.by end
    table.sort(parts)
    return Recipes.Hash(table.concat(parts, ","))
end

local function Share(target)
    local book = Book()
    if not book then return end
    Comm:Send("CTS^" .. target, "BULK")
    for id, t in pairs(book) do Comm:Send(Encode("CTL", id, t), "BULK") end
    Comm:Send("CTE^" .. target, "BULK")
end

function Consumables.Request()
    if not Book() then return end
    catchingUp = {}
    Comm:Send("CTQ^" .. Digest(), "NORMAL")
end

Comm:RegisterHandler("CT", function(name, msg)
    local id, t = Decode(msg)
    if not id or t.by ~= name or not Ranks.IsOfficer(name) then return end
    if Merge(id, t) then KR:Fire("DATA_UPDATED") end
end)

Comm:RegisterHandler("CTQ", function(name, msg)
    if not Ranks.AmOfficer() or select(2, strsplit("^", msg)) == Digest() then return end
    local asked = GetTime()
    KR:Debounce("targetShare" .. name, 2 + math.random() * 6, function()
        if (shareStarted[name] or -1) >= asked then return end
        Share(name)
    end)
end)

Comm:RegisterHandler("CTS", function(name, msg)
    if not Ranks.IsOfficer(name) then return end
    local target = KR.NameKey(select(2, strsplit("^", msg)))
    if target then shareStarted[target] = GetTime() end
end)

Comm:RegisterHandler("CTL", function(name, msg)
    local book = Book()
    if not book or not Ranks.IsOfficer(name) then return end
    local id, t = Decode(msg)
    if not id then return end
    if catchingUp and not (book[id] and Newer(book[id], t)) then catchingUp[id] = true end
    if Merge(id, t) then KR:Fire("DATA_UPDATED") end
end)

Comm:RegisterHandler("CTE", function(_, msg)
    if not catchingUp or not KR.IsMe(KR.NameKey(select(2, strsplit("^", msg)))) then return end
    local had = catchingUp
    catchingUp = nil
    if not Ranks.AmOfficer() then return end
    for id, t in pairs(Book() or {}) do
        if not had[id] then Comm:Send(Encode("CTL", id, t), "BULK") end
    end
end)
