local _, KR = ...

local BankStock = {}
KR.BankStock = BankStock

local Comm = KR.Comm

local DAY = 86400
local SLOTS = 98
local MAX_TABS = 16
local QUERY_TIMEOUT = 3
local SETTLE = 0.25
local SCAN_DELAY = 1.5
local SCAN_EVERY = 10
local SEND_EVERY = 15
local CHUNK = 180
local MAX_PARTS = 14
local MAX_NAME = 60
local BUFFER_TIMEOUT = 120
local OLDEST = 3 * 365 * DAY
local FUTURE = 3600
local Now = GetServerTime or time

local bankOpen, scan = false, nil
local buffers, heard = {}, {}
local toSend = { tabs = {} }

local function Book()
    local key = KR.DB:GetGuildKey()
    if not key then return nil end
    local all = KR.db.bankStock
    all[key] = all[key] or { tabs = {}, names = {} }
    return all[key]
end

function BankStock.Tabs()
    local book = Book()
    return book and book.tabs or {}
end

function BankStock.Gold()
    local book = Book()
    return book and book.gold
end

function BankStock.OfficerList()
    local book = Book()
    return book and book.officer
end

function BankStock.TabName(tab)
    local book = Book()
    return book and book.names[tab] or ("Tab " .. tab)
end

function BankStock.KnownTabs()
    local out = {}
    local book = Book()
    for tab in pairs(book and book.names or {}) do out[#out + 1] = tab end
    for tab in pairs(book and book.tabs or {}) do
        if not book.names[tab] then out[#out + 1] = tab end
    end
    table.sort(out)
    return out
end

local function OfficersOnly(book, tab)
    return book.officer ~= nil and book.officer.tabs[tab] == true
end

local function Shareable(book, tab)
    if OfficersOnly(book, tab) then return false end
    return book.officer ~= nil or not KR.Ranks.AmOfficer()
end

local function Whole(s, low, high)
    local n = tonumber(s)
    return n and n >= low and n <= high and n == math.floor(n) and n or nil
end

local function CleanName(s)
    return (string.gsub(s or "", "[%^~|]", ""))
end

local function Encode(snap)
    local ids = {}
    for id in pairs(snap.items) do ids[#ids + 1] = id end
    table.sort(ids)
    local parts = { CleanName(snap.name) }
    for _, id in ipairs(ids) do parts[#parts + 1] = id .. ":" .. snap.items[id] end
    return table.concat(parts, "~")
end

local function Decode(text)
    local name, rest = string.match(text, "^([^~]*)(.*)$")
    if #name > MAX_NAME then return nil end
    local items, kinds = {}, 0
    for pair in string.gmatch(rest, "[^~]+") do
        local id, count = string.match(pair, "^(%d+):(%d+)$")
        id, count = Whole(id, 1, 1e7), Whole(count, 1, 1e6)
        if not (id and count) or items[id] then return nil end
        items[id] = count
        kinds = kinds + 1
        if kinds > SLOTS then return nil end
    end
    return { name = name ~= "" and name or nil, items = items }
end

local function SendTab(tab, snap)
    local header = table.concat({ "BI", tab, snap.at, snap.by }, "^") .. "^"
    local chunks = Comm.Split(Encode(snap), CHUNK)
    for i, chunk in ipairs(chunks) do
        Comm:Send(header .. i .. "^" .. #chunks .. "^" .. chunk, "BULK")
    end
end

local function SendGold(gold)
    Comm:Send(table.concat({ "BG", gold.at, gold.by, gold.amount }, "^"), "BULK")
end

local function SendOfficers(book)
    local tabs = {}
    for tab in pairs(book.officer.tabs) do tabs[#tabs + 1] = tab end
    table.sort(tabs)
    Comm:Send("BO^" .. book.officer.stamp .. "^" .. table.concat(tabs, ","), "NORMAL")
end

local function SendNow()
    local book = Book()
    if not book then return end
    for tab in pairs(toSend.tabs) do
        if book.tabs[tab] then SendTab(tab, book.tabs[tab]) end
    end
    if toSend.gold and book.gold then SendGold(book.gold) end
    toSend = { tabs = {} }
end

local function SendSoon()
    KR:Throttle("bankStockSend", SEND_EVERY, SendNow)
end

local function ReadGold(book)
    local copper = GetGuildBankMoney()
    copper = KR.Readable(copper) and tonumber(copper)
    if not copper then return end
    book.gold = { at = Now(), by = KR.PlayerName(), amount = copper }
    toSend.gold = true
end

local function ReadTab(tab)
    local items, any = {}, false
    for slot = 1, (MAX_GUILDBANK_SLOTS_PER_TAB or SLOTS) do
        local link = GetGuildBankItemLink(tab, slot)
        local _, count = GetGuildBankItemInfo(tab, slot)
        if not (KR.Readable(link) and KR.Readable(count)) then return nil end
        local id = link and tonumber(string.match(link, "item:(%d+)"))
        count = tonumber(count)
        if id and count and count > 0 then
            items[id] = (items[id] or 0) + count
            any = true
        end
    end
    return items, any
end

local function ViewableTabs(book)
    local out, last = {}, nil
    local count = GetNumGuildBankTabs()
    local current = GetCurrentGuildBankTab and GetCurrentGuildBankTab()
    for tab = 1, (KR.Readable(count) and count or 0) do
        local name, _, viewable = GetGuildBankTabInfo(tab)
        name = KR.Text(name)
        if name and name ~= "" then book.names[tab] = name end
        if viewable then
            if tab == current then last = tab else out[#out + 1] = tab end
        end
    end
    out[#out + 1] = last
    return out
end

local Step

local function Finish()
    local book, read = Book(), scan.read
    scan = nil
    if not book then return end
    if bankOpen then ReadGold(book) end
    for tab in pairs(read) do toSend.tabs[tab] = true end
    KR:Fire("DATA_UPDATED")
    SendSoon()
end

local function ReadWaiting(answered)
    if not bankOpen then
        Finish()
        return
    end
    local tab = scan.queue[scan.pos]
    scan.token = nil
    local book = Book()
    local items, any = ReadTab(tab)
    local keep = book and items and (answered or any)
    KR:Debug("Guild bank stock, %s: %s (%s).", BankStock.TabName(tab),
        keep and "read" or "not read", answered and "the game answered" or "no answer")
    if keep and Shareable(book, tab) then
        book.tabs[tab] = { at = scan.at, by = KR.PlayerName(), name = book.names[tab], items = items }
        scan.read[tab] = true
    end
    scan.pos = scan.pos + 1
    Step()
end

function Step()
    local tab = scan.queue[scan.pos]
    if not (tab and bankOpen) then
        Finish()
        return
    end
    local token = {}
    scan.token, scan.settling = token, nil
    QueryGuildBankTab(tab)
    KR:After(QUERY_TIMEOUT, function()
        if scan and scan.token == token and not scan.settling then ReadWaiting(false) end
    end)
end

local function StartScan()
    local book = Book()
    if not bankOpen or scan or not book then return end
    scan = { queue = ViewableTabs(book), pos = 1, at = Now(), read = {} }
    Step()
end

local function ScanSoon()
    KR:Debounce("bankStock", SCAN_DELAY, function() KR:Throttle("bankStockScan", SCAN_EVERY, StartScan) end)
end

local function Answered()
    local token = scan.token
    if not token or scan.settling then return end
    scan.settling = token
    KR:After(SETTLE, function()
        if scan and scan.token == token then ReadWaiting(true) end
    end)
end

local function DropOfficerTabs(book)
    for tab in pairs(book.officer.tabs) do book.tabs[tab] = nil end
end

function BankStock.SetOfficerTab(tab, on)
    local book = Book()
    if not (book and KR.Ranks.AmGuildMaster()) then return end
    local tabs = {}
    if tab and book.officer then
        for t in pairs(book.officer.tabs) do tabs[t] = true end
    end
    if tab then tabs[tab] = on or nil end
    book.officer = { stamp = math.max(Now(), (book.officer and book.officer.stamp or 0) + 1), tabs = tabs }
    DropOfficerTabs(book)
    SendOfficers(book)
    KR:Fire("DATA_UPDATED")
end

local function Marks(book)
    local parts = {}
    for tab, snap in pairs(book.tabs) do parts[#parts + 1] = tab .. ":" .. snap.at end
    table.sort(parts)
    return table.concat(parts, ",")
end

function BankStock.Request()
    local book = Book()
    if not book then return end
    Comm:Send(table.concat({ "BIQ", Marks(book), book.gold and book.gold.at or 0,
        book.officer and book.officer.stamp or 0 }, "^"), "NORMAL")
end

local function Heard(key, at)
    local h = heard[key]
    if not h or h.at < at then heard[key] = { at = at, time = GetTime() } end
end

local function HeardSince(key, at, since)
    local h = heard[key]
    return h ~= nil and h.at >= at and h.time >= since
end

local function TakeTab(book, tab, at, by, snap)
    Heard(tab, at)
    if OfficersOnly(book, tab) then return false end
    local held = book.tabs[tab]
    if held and held.at >= at then return false end
    snap.at, snap.by = at, by
    book.tabs[tab] = snap
    if snap.name then book.names[tab] = snap.name end
    return true
end

Comm:RegisterHandler("BI", function(name, msg)
    local tab, at, by, i, n, data = string.match(msg, "^BI%^(%d+)%^(%d+)%^([^%^]+)%^(%d+)%^(%d+)%^(.*)$")
    tab, at, i, n, by = Whole(tab, 1, MAX_TABS), Whole(at, Now() - OLDEST, Now() + FUTURE), tonumber(i), tonumber(n), KR.NameKey(by)
    local book = Book()
    if not (tab and at and by and book and n and n >= 1 and n <= MAX_PARTS and i >= 1 and i <= n) then return end
    local now = GetTime()
    for k, b in pairs(buffers) do
        if now - b.time > BUFFER_TIMEOUT then buffers[k] = nil end
    end
    local key = table.concat({ name, tab, at, by }, "^")
    local buf = buffers[key]
    if not buf or buf.total ~= n then
        buf = { total = n, got = 0, parts = {} }
        buffers[key] = buf
    end
    buf.time = now
    if not buf.parts[i] then
        buf.parts[i] = data
        buf.got = buf.got + 1
    end
    if buf.got < n then return end
    buffers[key] = nil
    local snap = Decode(table.concat(buf.parts, "", 1, n))
    if not snap then
        KR:Debug("Guild bank stock: dropped a tab from %s that doesn't make sense.", name)
        return
    end
    if TakeTab(book, tab, at, by, snap) then KR:Fire("DATA_UPDATED") end
end)

Comm:RegisterHandler("BG", function(_, msg)
    local _, at, by, amount = strsplit("^", msg)
    at, by, amount = Whole(at, Now() - OLDEST, Now() + FUTURE), KR.NameKey(by), Whole(amount, 0, 1e11)
    local book = Book()
    if not (at and by and amount and book) then return end
    Heard("gold", at)
    if book.gold and book.gold.at >= at then return end
    book.gold = { at = at, by = by, amount = amount }
    KR:Fire("DATA_UPDATED")
end)

Comm:RegisterHandler("BO", function(name, msg)
    local _, stamp, list = strsplit("^", msg)
    stamp = Whole(stamp, 1, Now() + FUTURE)
    local book = Book()
    if not (stamp and book and KR.Ranks.IsGuildMaster(name)) then return end
    if book.officer and book.officer.stamp >= stamp then return end
    local tabs = {}
    for tab in string.gmatch(list or "", "[^,]+") do
        tab = Whole(tab, 1, MAX_TABS)
        if not tab then return end
        tabs[tab] = true
    end
    book.officer = { stamp = stamp, tabs = tabs }
    DropOfficerTabs(book)
    KR:Fire("DATA_UPDATED")
end)

Comm:RegisterHandler("BIQ", function(name, msg)
    local _, marks, goldAt, stamp = strsplit("^", msg)
    local book = Book()
    if not book then return end
    if KR.Ranks.AmGuildMaster() and book.officer and book.officer.stamp > (tonumber(stamp) or 0) then
        KR:Debounce("bankOfficers", 1 + math.random() * 2, function() SendOfficers(book) end)
    end
    local theirs = {}
    for tab, at in string.gmatch(marks or "", "(%d+):(%d+)") do theirs[tonumber(tab)] = tonumber(at) end
    local newer = {}
    for tab, snap in pairs(book.tabs) do
        if snap.at > (theirs[tab] or 0) then newer[tab] = snap.at end
    end
    local gold = book.gold and book.gold.at > (tonumber(goldAt) or 0) and book.gold.at or nil
    if not (next(newer) or gold) then return end
    local asked = GetTime()
    KR:Debounce("bankStockAnswer" .. name, 2 + math.random() * 6, function()
        for tab, at in pairs(newer) do
            if book.tabs[tab] and not HeardSince(tab, at, asked) then SendTab(tab, book.tabs[tab]) end
        end
        if gold and book.gold and not HeardSince("gold", gold, asked) then SendGold(book.gold) end
    end)
end)

KR:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", function(kind)
    if kind ~= Enum.PlayerInteractionType.GuildBanker then return end
    bankOpen = true
    ScanSoon()
end)

KR:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", function(kind)
    if kind == Enum.PlayerInteractionType.GuildBanker then bankOpen = false end
end)

for _, event in ipairs({ "GUILDBANKBAGSLOTS_CHANGED", "GUILDBANK_UPDATE_TABS" }) do
    KR:RegisterEvent(event, function()
        if not bankOpen then return end
        if scan then Answered() else ScanSoon() end
    end)
end

KR:RegisterEvent("GUILDBANK_UPDATE_MONEY", function()
    local book = bankOpen and Book()
    if not book then return end
    ReadGold(book)
    KR:Fire("DATA_UPDATED")
    SendSoon()
end)
