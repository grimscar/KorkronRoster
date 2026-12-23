local _, KR = ...

local Raids = {}
KR.Raids = Raids

local NIGHT = 6 * 3600
local CENTRAL = 6 * 3600

local groups = {}

function Raids.Source()
    local KL = _G.KorkronLoot
    if type(KL) ~= "table" then return nil, "missing" end
    if not (KL.Attendance and KL.Attendance.Runs and KL.Ledger and KL.Ledger.Entries) then return nil, "old" end
    return KL
end

function Raids.Month(t)
    return date("!%Y-%m", t - CENTRAL)
end

function Raids.MonthName(t)
    local same = date("!%Y", t - CENTRAL) == date("!%Y", time() - CENTRAL)
    return date(same and "!%B" or "!%B %Y", t - CENTRAL)
end

local function AddZone(raid, zone)
    if not zone then return end
    for _, z in ipairs(raid.zones) do
        if z == zone then return end
    end
    raid.zones[#raid.zones + 1] = zone
end

local function Build(KL)
    local runs = KL.Attendance.Runs()
    local raids, extras = {}, {}
    for i = #runs, 1, -1 do
        local rec = runs[i]
        local last = raids[#raids]
        local raid
        if rec.counts == true and last and rec.id - last.start < NIGHT then
            raid = last
            raid.runs[#raid.runs + 1] = rec
        else
            raid = { start = rec.id, zones = {}, runs = { rec }, undecided = rec.counts == nil }
            if rec.counts == true then raids[#raids + 1] = raid else extras[#extras + 1] = raid end
        end
        AddZone(raid, rec.zone)
    end
    return raids, extras
end

local function Groups(KL)
    local version = KL.Attendance.version
    if groups.source ~= KL or groups.version ~= version then
        groups.raids, groups.extras = Build(KL)
        groups.source, groups.version = KL, version
    end
    return groups.raids, groups.extras
end

function Raids.Characters(m)
    local main = KR.DB:MainOf(m) or m.name
    local chars = { [main] = true, [m.name] = true }
    for _, alt in ipairs(KR.DB:GetAlts(main)) do chars[alt.name] = true end
    return chars
end

local function Presence(raid, chars)
    local p = { here = false, secs = 0, kills = 0, bosses = 0, online = 0 }
    for _, rec in ipairs(raid.runs) do
        p.bosses = p.bosses + #rec.bosses
        for name in pairs(chars) do
            local seen = rec.people[name]
            if seen then
                p.here = true
                p.secs = p.secs + seen.s
                p.kills = p.kills + seen.k
            end
            p.online = p.online + (rec.online[name] or 0)
        end
    end
    p.kills = math.min(p.kills, p.bosses)
    return p
end

function Raids.ThisMonth(m)
    local KL = Raids.Source()
    if not KL then return nil end
    local chars, now = Raids.Characters(m), Raids.Month(time())
    local month = { counted = 0, attended = 0 }
    local raids = Groups(KL)
    for i = #raids, 1, -1 do
        local key = Raids.Month(raids[i].start)
        if key < now then break end
        if key == now then
            month.counted = month.counted + 1
            if Presence(raids[i], chars).here then month.attended = month.attended + 1 end
        end
    end
    return month
end

function Raids.For(m)
    local KL, why = Raids.Source()
    if not KL then return nil, why end
    local chars, now = Raids.Characters(m), Raids.Month(time())
    local raids, extras = Groups(KL)
    local out = { months = {}, raids = {}, extras = {}, loot = {}, attended = 0, counted = 0 }
    local byMonth = {}
    for i = #raids, 1, -1 do
        local raid = raids[i]
        local presence, key = Presence(raid, chars), Raids.Month(raid.start)
        local month = byMonth[key]
        if not month then
            month = { key = key, start = raid.start, counted = 0, attended = 0 }
            byMonth[key] = month
            out.months[#out.months + 1] = month
        end
        month.counted = month.counted + 1
        out.counted = out.counted + 1
        if presence.here then
            month.attended = month.attended + 1
            out.attended = out.attended + 1
            out.last = out.last or raid
            out.first = raid
        end
        if key == now then out.raids[#out.raids + 1] = { raid = raid, presence = presence } end
    end
    out.thisMonth = byMonth[now] or { key = now, counted = 0, attended = 0 }
    for i = #extras, 1, -1 do
        local presence = Presence(extras[i], chars)
        if presence.here then out.extras[#out.extras + 1] = { raid = extras[i], presence = presence } end
    end
    for _, e in ipairs(KL.Ledger.Entries()) do
        if chars[e.winner] and e.how ~= "DE" then out.loot[#out.loot + 1] = e end
    end
    return out
end

KR:RegisterEvent("PLAYER_LOGIN", function()
    local KL = Raids.Source()
    if KL and KL.On then KL:On("ATTENDANCE_UPDATED", function() KR:Fire("DATA_UPDATED") end) end
end)
