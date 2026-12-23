local _, KR = ...

local Mine = {}
KR.MyConsumables = Mine

local Consumables, Data = KR.Consumables, KR.ConsumableData

Mine.MAX_NAME = 40
local MAX_WANT = 9999

local known = {}
for _, c in ipairs(Data.consumables) do known[c.id] = true end

local function Book()
    return KR.db.myConsumables
end

function Mine.List()
    local out = {}
    for _, list in pairs(Book().lists) do out[#out + 1] = list end
    table.sort(out, function(a, b)
        local la, lb = string.lower(a.name), string.lower(b.name)
        if la ~= lb then return la < lb end
        return a.id < b.id
    end)
    return out
end

function Mine.Get(id)
    return id and Book().lists[id]
end

function Mine.Create(name, spec)
    local book = Book()
    book.lastId = (book.lastId or 0) + 1
    local list = { id = book.lastId, name = KR.CleanNote(name), spec = spec and spec.skill, wants = {} }
    for _, line in ipairs(spec and spec.lines or {}) do
        if not line.why then list.wants[line.items[1]] = 0 end
    end
    book.lists[list.id] = list
    return list
end

function Mine.Copy(list)
    local copy = Mine.Create(list.name .. " (copy)")
    copy.spec = list.spec
    for id, n in pairs(list.wants) do copy.wants[id] = n end
    return copy
end

function Mine.Rename(list, name)
    name = KR.CleanNote(name)
    if name == "" or name == list.name then return false end
    list.name = name
    return true
end

function Mine.Delete(list)
    Book().lists[list.id] = nil
end

function Mine.SetWant(list, id, n)
    n = tonumber(n)
    if not (known[id] and n) then return false end
    list.wants[id] = math.max(0, math.min(MAX_WANT, math.floor(n)))
    return true
end

function Mine.Remove(list, id)
    list.wants[id] = nil
end

function Mine.Shown()
    return Mine.Get(Book().shown[KR.PlayerName()]) or Mine.List()[1]
end

function Mine.Show(list)
    Book().shown[KR.PlayerName()] = list and list.id
end

function Mine.Spec(list)
    for _, spec in ipairs(Data.specs) do
        if spec.skill == list.spec then return spec end
    end
end

function Mine.Line(spec, id)
    for _, line in ipairs(spec.lines) do
        for _, item in ipairs(line.items) do
            if item == id then return line end
        end
    end
end

function Mine.IsFallback(list, id)
    local spec = Mine.Spec(list)
    local line = spec and Mine.Line(spec, id)
    if not line or line.why or not list.wants[id] then return false end
    for _, item in ipairs(line.items) do
        if item == id then return false end
        if list.wants[item] then return true end
    end
    return false
end

function Mine.Carried()
    local counts = {}
    for _, group in ipairs({ Data.consumables, Data.parts, Data.materials }) do
        for _, item in ipairs(group) do counts[item.id] = C_Item.GetItemCount(item.id, true) end
    end
    return counts
end

function Mine.Plan(list)
    return Consumables.PlanFor(function(id) return list.wants[id] or 0 end, Mine.Carried())
end
