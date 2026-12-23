local _, KR = ...

local GuildBank = {}
KR.GuildBank = GuildBank

local Comm = KR.Comm

local HOUR = 3600
local DAY = 86400
local MONEY = 0
local READ_TIMEOUT = 5
local READ_DELAY = 2
local READ_EVERY = 10
local CHUNK = 200
local MAX_PARTS = 80
local BATCH_LINES = 60
local BUFFER_TIMEOUT = 120
local OLDEST = 3 * 365 * DAY
local SHARE_DAYS = 30
local OVERLAP = 2 * HOUR
local JITTER = 600
local Now = GetServerTime or time

GuildBank.MONEY = MONEY

local ITEM_CODES = { deposit = "d", withdraw = "w", move = "m" }
local MONEY_CODES = { deposit = "d", withdraw = "w", repair = "r", withdrawForTab = "t", buyTab = "b", depositSummary = "s" }
local ITEM_KINDS, MONEY_KINDS = {}, {}
for kind, code in pairs(ITEM_CODES) do ITEM_KINDS[code] = kind end
for kind, code in pairs(MONEY_CODES) do MONEY_KINDS[code] = kind end

local INTO = { deposit = true, depositSummary = true }
local OUT_OF = { withdraw = true, repair = true, withdrawForTab = true }

local reading, buffers = nil, {}
local bankOpen = false
local batch = 0
local shareStarted = {}

function GuildBank.CanView()
    return KR.Ranks.AmOfficer()
end

local function Book()
    local key = KR.DB:GetGuildKey()
    if not key then return nil end
    local all = KR.db.bankLogs
    all[key] = all[key] or { logs = {}, tabs = {} }
    return all[key]
end

function GuildBank.Logs()
    local book = Book()
    return book and book.logs or {}
end

function GuildBank.TabName(stream)
    if stream == MONEY then return "Gold" end
    local book = Book()
    return book and book.tabs[stream] or ("Tab " .. stream)
end

function GuildBank.Direction(e)
    if e.item then
        if e.kind == "deposit" then return "in" end
        if e.kind == "withdraw" then return "out" end
    elseif INTO[e.kind] then
        return "in"
    elseif OUT_OF[e.kind] then
        return "out"
    end
    return nil
end

local function Kind(e)
    return table.concat({ e.kind, e.name, e.item or "", e.count or "", e.from or "", e.to or "", e.amount or "" }, ";")
end

local function Slack(at, now)
    return HOUR + JITTER + math.max(0, now - at) / 10
end

local function Align(window, seen, now)
    local alike, nextOf = {}, {}
    for i, e in ipairs(window) do
        local kind = Kind(e)
        alike[kind] = alike[kind] or {}
        table.insert(alike[kind], i)
    end
    local partner = {}
    for j, e in ipairs(seen) do
        local kind = Kind(e)
        local list, k, slack = alike[kind] or {}, nextOf[kind] or 1, Slack(e.at, now)
        while list[k] and window[list[k]].at < e.at - slack do k = k + 1 end
        if list[k] and window[list[k]].at <= e.at + slack then
            partner[j] = list[k]
            k = k + 1
        end
        nextOf[kind] = k
    end
    return partner
end

local function Copy(e)
    return { at = e.at, kind = e.kind, name = e.name, item = e.item, iname = e.iname, count = e.count,
        from = e.from, to = e.to, amount = e.amount }
end

local function Interleave(window, seen, partner)
    local out, matched, nextAt = {}, {}, nil
    for j = #seen, 1, -1 do
        local e, saved = seen[j], window[partner[j]]
        if saved then
            saved.at = math.min(saved.at, e.at)
            matched[partner[j]] = j
            nextAt = saved.at
        else
            local line = Copy(e)
            if nextAt and nextAt < line.at and nextAt >= line.at - JITTER then line.at = nextAt end
            out[#out + 1] = { e = line, j = j, new = true }
        end
    end
    for i, saved in ipairs(window) do out[#out + 1] = { e = saved, j = matched[i], i = i } end
    table.sort(out, function(a, b)
        if a.e.at ~= b.e.at then return a.e.at < b.e.at end
        if (a.j == nil) ~= (b.j == nil) then return a.j == nil end
        return (a.j or a.i) < (b.j or b.i)
    end)
    return out
end

local function MarkGaps(out, seen, before)
    for k, x in ipairs(out) do
        local y = out[k - 1] or before
        if x.new then
            if x.j == 1 then
                x.e.gap = y and true or nil
            else
                x.e.gap = seen[x.j].gap
            end
        elseif x.j then
            if y and y.j == x.j - 1 then x.e.gap = (x.e.gap and seen[x.j].gap) or nil end
        elseif y and y.new and y.j == #seen then
            x.e.gap = true
        end
    end
end

local function Merge(log, seen, now)
    if #seen == 0 then return log, 0 end
    local margin = Slack(seen[1].at, now) + HOUR
    local lo = #log + 1
    while lo > 1 and log[lo - 1].at >= seen[1].at - margin do lo = lo - 1 end
    local hi = lo - 1
    while hi < #log and log[hi + 1].at <= seen[#seen].at + margin do hi = hi + 1 end

    local window = {}
    for k = lo, hi do window[#window + 1] = log[k] end
    local out = Interleave(window, seen, Align(window, seen, now))
    MarkGaps(out, seen, lo > 1 and { e = log[lo - 1] } or nil)
    local last = out[#out]
    if hi < #log and last.new and last.j == #seen then log[hi + 1].gap = true end

    local merged, added = {}, 0
    for k = 1, lo - 1 do merged[#merged + 1] = log[k] end
    for _, x in ipairs(out) do
        merged[#merged + 1] = x.e
        if x.new then added = added + 1 end
    end
    for k = hi + 1, #log do merged[#merged + 1] = log[k] end
    return merged, added
end

local function Add(book, stream, seen)
    local merged, added = Merge(book.logs[stream] or {}, seen, Now())
    book.logs[stream] = merged
    return added
end

local function ItemLine(tab, i, now)
    local kind, who, link, count, tab1, tab2, years, months, days, hours = GetGuildBankTransaction(tab, i)
    kind, link = KR.Text(kind), KR.Text(link)
    local name, age = KR.NameKey(who), KR.ElapsedSeconds(years, months, days, hours)
    local item = link and tonumber(string.match(link, "item:(%d+)"))
    count = KR.Readable(count) and tonumber(count)
    if not (ITEM_CODES[kind] and name and age and item and count) then return nil end
    local moved = kind == "move"
    return {
        at = now - age, kind = kind, name = name, item = item, iname = string.match(link, "%[(.-)%]") or "",
        count = count, from = moved and tonumber(tab1) or nil, to = moved and tonumber(tab2) or nil,
    }
end

local function MoneyLine(i, now)
    local kind, who, amount, years, months, days, hours = GetGuildBankMoneyTransaction(i)
    kind = KR.Text(kind)
    local name, age = KR.NameKey(who), KR.ElapsedSeconds(years, months, days, hours)
    amount = KR.Readable(amount) and tonumber(amount)
    if not (MONEY_CODES[kind] and name and age and amount) then return nil end
    return { at = now - age, kind = kind, name = name, amount = amount }
end

local function ReadGame(stream)
    local now = Now()
    local total
    if stream == MONEY then
        total = GetNumGuildBankMoneyTransactions()
    else
        total = GetNumGuildBankTransactions(stream)
    end
    local seen = {}
    for i = 1, (KR.Readable(total) and total or 0) do
        local e
        if stream == MONEY then e = MoneyLine(i, now) else e = ItemLine(stream, i, now) end
        if e then seen[#seen + 1] = e end
    end
    if #seen > 1 and seen[1].at > seen[#seen].at then
        local flipped = {}
        for i = #seen, 1, -1 do flipped[#flipped + 1] = seen[i] end
        seen = flipped
    end
    return seen, total
end

local function Clean(s)
    return (string.gsub(s or "", "[;~%^|]", ""))
end

local function Encode(stream, e)
    local codes = stream == MONEY and MONEY_CODES or ITEM_CODES
    return table.concat({ e.at, codes[e.kind], e.name, e.item or "", e.count or "", e.from or "", e.to or "",
        e.amount or "", Clean(e.iname), e.gap and 1 or "" }, ";")
end

local function Number(s, low, high)
    local n = tonumber(s)
    return n and n >= low and n <= high and n == math.floor(n) and n or nil
end

local function DecodeLine(stream, text, now)
    local at, code, who, item, count, from, to, amount, iname, gap = strsplit(";", text)
    local kind = (stream == MONEY and MONEY_KINDS or ITEM_KINDS)[code]
    local e = { at = Number(at, now - OLDEST, now + HOUR), kind = kind, name = KR.NameKey(who), gap = gap == "1" or nil }
    if not (e.at and kind and e.name and iname) then return nil end
    if stream == MONEY then
        e.amount = Number(amount, 0, 1e11)
        return e.amount and e or nil
    end
    e.item, e.count, e.iname = Number(item, 1, 1e7), Number(count, 1, 10000), iname
    if kind == "move" then
        e.from, e.to = Number(from, 1, 99), Number(to, 1, 99)
        if not (e.from and e.to) then return nil end
    end
    return e.item and e.count and e or nil
end

local function Decode(stream, text)
    local now = Now()
    local seen = {}
    for line in string.gmatch(text, "[^~]+") do
        local e = DecodeLine(stream, line, now)
        if not e or (seen[#seen] and seen[#seen].at > e.at) then return nil end
        seen[#seen + 1] = e
    end
    return seen
end

local function SendBatch(stream, entries, first, last)
    batch = batch + 1
    local lines = {}
    for k = first, last do lines[#lines + 1] = Encode(stream, entries[k]) end
    local header = table.concat({ "BD", stream, Now() .. "-" .. batch }, "^") .. "^"
    local chunks = Comm.Split(table.concat(lines, "~"), CHUNK)
    for i, chunk in ipairs(chunks) do
        Comm:Send(header .. i .. "^" .. #chunks .. "^" .. chunk, "BULK")
    end
end

local function Send(stream, entries)
    if #entries == 0 then return end
    local first = 1
    repeat
        local last = math.min(#entries, first + BATCH_LINES - 1)
        SendBatch(stream, entries, first, last)
        first = last
    until last >= #entries
end

local function ReadStream(stream)
    local book = Book()
    if not book then return end
    local seen, total = ReadGame(stream)
    local added = Add(book, stream, seen)
    KR:Debug("Guild bank, %s: the game shows %s lines, %s readable, %s new.", GuildBank.TabName(stream), total, #seen, added)
    if added > 0 then
        Send(stream, seen)
        KR:Fire("DATA_UPDATED")
    end
end

local function Streams(book)
    local out = {}
    local count = GetNumGuildBankTabs()
    for tab = 1, (KR.Readable(count) and count or 0) do
        local name, _, viewable = GetGuildBankTabInfo(tab)
        name = KR.Text(name)
        if name then book.tabs[tab] = name end
        if viewable then out[#out + 1] = tab end
    end
    if MAX_GUILDBANK_TABS then
        out[#out + 1] = MONEY
    else
        KR:Debug("Guild bank: the game hasn't said how many tabs a bank can have, so the gold log isn't read.")
    end
    return out
end

local Step, ReadSoon

local function ReadWaiting()
    local stream = reading.waiting
    reading.waiting, reading.pos = nil, reading.pos + 1
    ReadStream(stream)
    Step()
end

function Step()
    if not bankOpen then
        reading = nil
        return
    end
    local stream = reading.queue[reading.pos]
    if stream == nil then
        local again = reading.again
        reading = nil
        if again then ReadSoon() end
        return
    end
    reading.waiting = stream
    QueryGuildBankLog(stream == MONEY and MAX_GUILDBANK_TABS + 1 or stream)
    local token = {}
    reading.token = token
    KR:After(READ_TIMEOUT, function()
        if reading and reading.token == token and reading.waiting then ReadWaiting() end
    end)
end

local function StartReading()
    local book = Book()
    if not (bankOpen and book) then return end
    if reading then
        reading.again = true
        return
    end
    reading = { queue = Streams(book), pos = 1 }
    Step()
end

function ReadSoon()
    KR:Debounce("bankRead", READ_DELAY, function() KR:Throttle("bankRead", READ_EVERY, StartReading) end)
end

local function Marks(book)
    local parts = {}
    for stream, log in pairs(book.logs) do
        local newest = log[#log]
        if newest then
            local count = 0
            for k = #log, 1, -1 do
                if log[k].at < newest.at - OVERLAP then break end
                count = count + 1
            end
            parts[#parts + 1] = stream .. "=" .. newest.at .. ":" .. count
        end
    end
    table.sort(parts)
    return table.concat(parts, ",")
end

local function ParseMarks(text)
    local marks = {}
    for stream, at, count in string.gmatch(text or "", "(%d+)=(%d+):(%d+)") do
        marks[tonumber(stream)] = { at = tonumber(at), count = tonumber(count) }
    end
    return marks
end

local function Since(log, from)
    local first = #log + 1
    while first > 1 and log[first - 1].at >= from do first = first - 1 end
    local out = {}
    for k = first, #log do out[#out + 1] = log[k] end
    return out
end

local function Ahead(book, marks)
    local cutoffs = {}
    local oldest = Now() - SHARE_DAYS * DAY
    for stream, log in pairs(book.logs) do
        local mark = marks[stream]
        local from = mark and math.max(mark.at - OVERLAP, oldest) or oldest
        local count = #Since(log, from)
        if count > 0 and (not mark or count > mark.count or (mark.at - OVERLAP < oldest)) then
            cutoffs[stream] = from
        end
    end
    return cutoffs
end

local function Share(book, cutoffs)
    for stream, from in pairs(cutoffs) do Send(stream, Since(book.logs[stream], from)) end
end

function GuildBank.Request()
    local book = Book()
    if not book then return end
    Comm:Send("BQ^" .. Marks(book), "NORMAL")
end

Comm:RegisterHandler("BD", function(name, msg)
    local stream, key, i, n, data = string.match(msg, "^BD%^(%d+)%^([%d%-]+)%^(%d+)%^(%d+)%^(.*)$")
    stream, i, n = tonumber(stream), tonumber(i), tonumber(n)
    if not stream or n < 1 or n > MAX_PARTS or i < 1 or i > n then return end
    local book = Book()
    if not book then return end
    local now = GetTime()
    for k, b in pairs(buffers) do
        if now - b.time > BUFFER_TIMEOUT then buffers[k] = nil end
    end
    local bkey = name .. "^" .. stream .. "^" .. key
    local buf = buffers[bkey]
    if not buf or buf.total ~= n then
        buf = { total = n, got = 0, parts = {} }
        buffers[bkey] = buf
    end
    buf.time = now
    if not buf.parts[i] then
        buf.parts[i] = data
        buf.got = buf.got + 1
    end
    if buf.got < n then return end
    buffers[bkey] = nil
    local seen = Decode(stream, table.concat(buf.parts, "", 1, n))
    if not seen then
        KR:Debug("Guild bank: dropped lines from %s that don't make sense.", name)
        return
    end
    local added = Add(book, stream, seen)
    KR:Debug("Guild bank, %s: %s lines from %s, %s new.", GuildBank.TabName(stream), #seen, name, added)
    if added > 0 then KR:Fire("DATA_UPDATED") end
end)

Comm:RegisterHandler("BQ", function(name, msg)
    local book = Book()
    if not book then return end
    local cutoffs = Ahead(book, ParseMarks(select(2, strsplit("^", msg))))
    if not next(cutoffs) then return end
    local asked = GetTime()
    KR:Debounce("bankShare" .. name, 2 + math.random() * 6, function()
        local started = shareStarted[name]
        if started and started.time >= asked then
            for stream in pairs(cutoffs) do
                local log, theirs = book.logs[stream], started.marks[stream]
                if theirs and log[#log].at <= theirs.at + HOUR then cutoffs[stream] = nil end
            end
            if not next(cutoffs) then return end
        end
        Comm:Send("BS^" .. name .. "^" .. Marks(book), "BULK")
        Share(book, cutoffs)
        Comm:Send("BE^" .. name .. "^" .. Marks(book), "BULK")
    end)
end)

Comm:RegisterHandler("BS", function(_, msg)
    local _, target, marks = strsplit("^", msg)
    target = KR.NameKey(target)
    if target then shareStarted[target] = { time = GetTime(), marks = ParseMarks(marks) } end
end)

Comm:RegisterHandler("BE", function(_, msg)
    local _, target, marks = strsplit("^", msg)
    local book = Book()
    if not book or not KR.IsMe(KR.NameKey(target)) then return end
    Share(book, Ahead(book, ParseMarks(marks)))
end)

KR:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", function(kind)
    if kind ~= Enum.PlayerInteractionType.GuildBanker then return end
    bankOpen = true
    ReadSoon()
end)

KR:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", function(kind)
    if kind == Enum.PlayerInteractionType.GuildBanker then bankOpen = false end
end)

KR:RegisterEvent("GUILDBANKLOG_UPDATE", function()
    if reading and reading.waiting then ReadWaiting() end
end)

for _, event in ipairs({ "GUILDBANKBAGSLOTS_CHANGED", "GUILDBANK_UPDATE_MONEY" }) do
    KR:RegisterEvent(event, function()
        if bankOpen then ReadSoon() end
    end)
end
