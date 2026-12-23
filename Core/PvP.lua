local _, KR = ...

local PvP = {}
KR.PvP = PvP

local RANK_FACTION = 2800
local HONOR_CURRENCY = 1792
local MAX_COUNT = 1e8
local EMPTY = {}

PvP.SHARED = { "earned", "threshold", "points", "weekCap", "seasonMax", "season", "lastWeekHK", "lastWeekPoints" }

PvP.BATTLEGROUNDS = {
    { key = "wsg", name = "Warsong Gulch", short = "WSG", mark = 20558,
        goals = { { "wsgFlags", "Flags captured" }, { "wsgReturns", "Flags returned" } } },
    { key = "ab", name = "Arathi Basin", short = "AB", mark = 20559,
        goals = { { "abAssaults", "Bases assaulted" }, { "abDefends", "Bases defended" } } },
    { key = "av", name = "Alterac Valley", short = "AV", mark = 20560,
        goals = { { "avTowers", "Towers captured" }, { "avDefends", "Towers defended" } } },
    { key = "di", name = "Darkspear Islands", short = "Darkspear", mark = 274895,
        goals = { { "diAssaults", "Bases assaulted" }, { "diDefends", "Bases defended" }, { "diFlags", "Flags captured" } } },
}

PvP.STATS = {
    { "played", 839 }, { "won", 840 }, { "kb", 1491 }, { "duelsWon", 319 }, { "duelsLost", 320 },
    { "wsgPlayed", 52 }, { "wsgWon", 105 }, { "wsgKB", 1497 }, { "wsgDeaths", 56 }, { "wsgFlags", 395 }, { "wsgReturns", 586 },
    { "abPlayed", 55 }, { "abWon", 51 }, { "abKB", 1496 }, { "abDeaths", 59 }, { "abAssaults", 64348 }, { "abDefends", 64349 },
    { "avPlayed", 53 }, { "avWon", 49 }, { "avKB", 1495 }, { "avDeaths", 57 }, { "avTowers", 394 }, { "avDefends", 393 },
    { "diPlayed", 64179 }, { "diWon", 64176 }, { "diKB", 64181 }, { "diDeaths", 64182 }, { "diAssaults", 64350 },
    { "diDefends", 64351 }, { "diFlags", 64352 },
}

local function DayNumber(y, m, d)
    if m <= 2 then y = y - 1 end
    local era = math.floor(y / 400)
    local yoe = y - era * 400
    local doy = math.floor((153 * ((m + 9) % 12) + 2) / 5) + d - 1
    return era * 146097 + yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy - 719468
end
PvP.DayNumber = DayNumber

local function Today()
    local realm = C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime and C_DateAndTime.GetCurrentCalendarTime()
    if realm and realm.year and realm.month and realm.monthDay then
        return realm.year, realm.month, realm.monthDay
    end
    local d = date("*t", (GetServerTime and GetServerTime()) or time())
    return d.year, d.month, d.day
end

local function DayKey(day)
    return date("!%Y-%m-%d", day * 86400 + 43200)
end

function PvP.GetKeys()
    local resetDay = (KR.db and KR.db.settings.resetDay) or 3
    local today = DayNumber(Today())
    local wday = (today + 4) % 7 + 1
    local weekStart = today - (wday - resetDay) % 7
    return DayKey(today), DayKey(weekStart), DayKey(weekStart - 7)
end

local function Num(v)
    return tonumber(v) or 0
end

local function ReadRank()
    local MF = C_MajorFactions
    local info = MF and MF.GetMajorFactionProgressionInfo and MF.GetMajorFactionProgressionInfo(RANK_FACTION)
    if type(info) ~= "table" then return nil end
    local base = MF.GetTotalReputationForRenownLevel and MF.GetTotalReputationForRenownLevel(RANK_FACTION, Num(info.renownLevel))
    for _, v in ipairs({ info.renownLevel, info.renownReputationEarned, info.renownLevelThreshold,
        info.currentWeekProgressiveMaxLevel, info.maxLevel, info.weekNumber, base }) do
        if not KR.Readable(v) then return nil end
    end
    local earned = Num(info.renownReputationEarned)
    return {
        rankNum = Num(info.renownLevel), earned = earned, threshold = Num(info.renownLevelThreshold),
        points = Num(base) + earned, weekCap = Num(info.currentWeekProgressiveMaxLevel), seasonMax = Num(info.maxLevel),
        seasonWeek = Num(info.weekNumber),
    }
end

local function Statistic(id)
    local v = GetStatistic(id)
    if not KR.Readable(v) then return nil end
    return tonumber(v) or tonumber((string.gsub(tostring(v or ""), "%D", ""))) or 0
end

local function ReadStats()
    if not GetStatistic then return nil end
    local out = {}
    for _, s in ipairs(PvP.STATS) do
        local v = Statistic(s[2])
        if not v then return nil end
        out[s[1]] = v
    end
    return out
end

local function Fell(stats, before)
    for field, v in pairs(stats) do
        if v < (before[field] or 0) then return true end
    end
    return false
end

local function NotLoaded(stats, pvp)
    if pvp.stats then return Fell(stats, pvp.stats) end
    if Num(pvp.lifetimeHK) == 0 then return false end
    for _, v in pairs(stats) do
        if v > 0 then return false end
    end
    return true
end

local function ScanStats(pvp, track, weekKey)
    local stats = ReadStats()
    if not stats or NotLoaded(stats, pvp) then return end
    if track.statsWeekKey ~= weekKey or not track.statsBase then
        track.statsBase, track.statsWeekKey = pvp.stats or stats, weekKey
    end
    local week = {}
    for field, v in pairs(stats) do week[field] = v - (track.statsBase[field] or v) end
    pvp.stats, pvp.statsWeek, pvp.statsWeekKey = stats, week, weekKey
end

local function HonorInfo()
    local info = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo and C_CurrencyInfo.GetCurrencyInfo(HONOR_CURRENCY)
    return type(info) == "table" and info or nil
end

local function ReadHeld(pvp)
    local info = HonorInfo()
    if info and KR.Readable(info.quantity) then pvp.honor = Num(info.quantity) end
    if not (C_Item and C_Item.GetItemCount) then return end
    local marks = {}
    for _, bg in ipairs(PvP.BATTLEGROUNDS) do
        local n = C_Item.GetItemCount(bg.mark, true)
        if not KR.Readable(n) then return end
        marks[bg.key] = Num(n)
    end
    pvp.marks = marks
end

function PvP.HonorCap()
    local info = HonorInfo()
    return info and KR.Readable(info.maxQuantity) and Num(info.maxQuantity) or 0
end

local function StatList(stats)
    local parts = {}
    for i, s in ipairs(PvP.STATS) do parts[i] = stats[s[1]] or 0 end
    return table.concat(parts, ",")
end

function PvP.Pack(pvp)
    if pvp.honor == nil and pvp.stats == nil then return nil end
    local marks = {}
    for i, bg in ipairs(PvP.BATTLEGROUNDS) do marks[i] = (pvp.marks or EMPTY)[bg.key] or 0 end
    return table.concat({ "PS", pvp.honor or "", table.concat(marks, ","), pvp.stats and StatList(pvp.stats) or "" }, "^")
end

function PvP.PackWeek(pvp)
    if not (pvp.statsWeek and pvp.statsWeekKey) then return nil end
    return table.concat({ "PW", pvp.statsWeekKey, StatList(pvp.statsWeek) }, "^")
end

local function Signature(pvp)
    local parts = { pvp.rankNum, pvp.todayHK, pvp.weekHK, pvp.weekPoints, pvp.lifetimeHK }
    for _, field in ipairs(PvP.SHARED) do parts[#parts + 1] = pvp[field] end
    for i = 1, #PvP.SHARED + 5 do parts[i] = tostring(parts[i]) end
    parts[#parts + 1] = PvP.Pack(pvp) or ""
    parts[#parts + 1] = PvP.PackWeek(pvp) or ""
    return table.concat(parts, ":")
end

function PvP:Scan()
    if not KR.db then return false end
    local p = KR.DB:GetProfile()
    local pvp, track = p.pvp, p.pvpTrack
    local before = Signature(pvp)
    local dayKey, weekKey, lastWeekKey = PvP.GetKeys()

    local rank = ReadRank()
    if rank then
        for field, value in pairs(rank) do pvp[field] = value end
    end
    local season = GetCurrentArenaSeason and GetCurrentArenaSeason()
    if KR.Readable(season) and tonumber(season) then pvp.season = tonumber(season) end

    local lifetime = GetPVPLifetimeStats and GetPVPLifetimeStats()
    lifetime = math.max(KR.Readable(lifetime) and Num(lifetime) or 0, Num(pvp.lifetimeHK))
    local points = Num(pvp.points)

    if track.dayKey ~= dayKey then
        track.dayKey, track.dayStartHK = dayKey, lifetime
    elseif not track.dayStartHK or track.dayStartHK > lifetime then
        track.dayStartHK = lifetime
    end
    if track.weekKey ~= weekKey then
        local follows = track.weekKey == lastWeekKey
        pvp.lastWeekHK = follows and Num(pvp.weekHK) or 0
        pvp.lastWeekPoints = follows and Num(pvp.weekPoints) or 0
        track.weekKey, track.weekStartHK, track.weekStartPoints = weekKey, lifetime, points
    end
    if not track.weekStartHK or track.weekStartHK > lifetime then track.weekStartHK = lifetime end
    if not track.weekStartPoints or track.weekStartPoints > points then track.weekStartPoints = points end

    local sessionHK = GetPVPSessionStats and GetPVPSessionStats()
    sessionHK = KR.Readable(sessionHK) and Num(sessionHK) or 0

    pvp.lifetimeHK = lifetime
    pvp.todayHK = math.max(sessionHK, lifetime - track.dayStartHK)
    pvp.weekHK = math.max(lifetime - track.weekStartHK, pvp.todayHK)
    pvp.weekPoints = points - track.weekStartPoints
    pvp.dayKey, pvp.weekKey = dayKey, weekKey
    ScanStats(pvp, track, weekKey)
    ReadHeld(pvp)

    return before ~= Signature(pvp)
end

function PvP:SetToday(count)
    local p = KR.DB:GetProfile()
    self:Scan()
    p.pvpTrack.dayStartHK = math.max(0, p.pvp.lifetimeHK - count)
    if (p.pvpTrack.weekStartHK or 0) > p.pvpTrack.dayStartHK then
        p.pvpTrack.weekStartHK = p.pvpTrack.dayStartHK
    end
    self:Scan()
    return p.pvp.todayHK
end

function PvP:SetWeek(count)
    local p = KR.DB:GetProfile()
    self:Scan()
    p.pvpTrack.weekStartHK = math.max(0, p.pvp.lifetimeHK - count)
    self:Scan()
    return p.pvp.weekHK
end

function PvP.Current(pvp, dayKey, weekKey, lastWeekKey)
    if not dayKey then dayKey, weekKey, lastWeekKey = PvP.GetKeys() end
    local thisWeek = pvp.weekKey == nil or pvp.weekKey == weekKey
    local lastWeek = pvp.weekKey ~= nil and pvp.weekKey == lastWeekKey
    local function Week(field) return thisWeek and Num(pvp[field]) or 0 end
    local function LastWeek(field, thisWeeks)
        if thisWeek then return Num(pvp[field]) end
        return lastWeek and Num(pvp[thisWeeks]) or 0
    end
    return {
        rankNum = Num(pvp.rankNum), earned = Num(pvp.earned), threshold = Num(pvp.threshold), points = Num(pvp.points),
        known = pvp.points ~= nil, seasonMax = Num(pvp.seasonMax), season = Num(pvp.season), weekCap = Week("weekCap"),
        seasonWeek = Week("seasonWeek"),
        todayHK = (pvp.dayKey == nil or pvp.dayKey == dayKey) and Num(pvp.todayHK) or 0,
        weekHK = Week("weekHK"), weekPoints = Week("weekPoints"),
        lastWeekHK = LastWeek("lastWeekHK", "weekHK"), lastWeekPoints = LastWeek("lastWeekPoints", "weekPoints"),
        lifetimeHK = Num(pvp.lifetimeHK),
        stats = pvp.stats, statsWeek = pvp.stats and (pvp.statsWeekKey == weekKey and pvp.statsWeek or EMPTY),
        honor = pvp.honor, marks = pvp.marks,
    }
end

function PvP.CapPoints(weekCap)
    local MF = C_MajorFactions
    local total = weekCap > 0 and MF and MF.GetTotalReputationForRenownLevel and MF.GetTotalReputationForRenownLevel(RANK_FACTION, weekCap)
    return KR.Readable(total) and tonumber(total) or nil
end

local rewards = {}

function PvP.Rewards(rank)
    if rewards[rank] then return rewards[rank] end
    local MF = C_MajorFactions
    local list = MF and MF.GetRenownRewardsForLevel and MF.GetRenownRewardsForLevel(RANK_FACTION, rank)
    if type(list) ~= "table" then return EMPTY end
    local out, seen = {}, {}
    for _, r in ipairs(list) do
        local text = KR.Text(r.description) or KR.Text(r.name)
        if text and not seen[text] then
            seen[text] = true
            out[#out + 1] = { text = text, icon = r.icon }
        end
    end
    rewards[rank] = out
    return out
end

function PvP.SeasonEnds()
    local left = C_SeasonInfo and C_SeasonInfo.GetTimeUntilCurrentPVPSeasonEnd and C_SeasonInfo.GetTimeUntilCurrentPVPSeasonEnd()
    return KR.Readable(left) and (tonumber(left) or 0) > 0 and tonumber(left) or nil
end

local calendarAsked = false

function PvP.CallToArms()
    local C = C_Calendar
    if not (C and C.GetMonthInfo and C.GetNumDayEvents and C.GetDayEvent and C_DateAndTime) then return nil end
    if not calendarAsked and C.OpenCalendar then
        calendarAsked = true
        C.OpenCalendar()
    end
    local now, shown = C_DateAndTime.GetCurrentCalendarTime(), C.GetMonthInfo()
    if not (now and shown and shown.year) then return nil end
    local offset = (now.year - shown.year) * 12 + now.month - shown.month
    for i = 1, C.GetNumDayEvents(offset, now.monthDay) do
        local e = C.GetDayEvent(offset, now.monthDay, i)
        local title = e and e.calendarType == "HOLIDAY" and KR.Text(e.title)
        local bg = title and string.match(title, "^Call to Arms: (.+)$")
        if bg then return bg end
    end
    return nil
end

KR:RegisterEvent("CALENDAR_UPDATE_EVENT_LIST", function()
    KR:Throttle("pvpCalendar", 2, function() KR:Fire("DATA_UPDATED") end)
end)

local lastSent = {}

function PvP.SendStats(force)
    local pvp = KR.DB:GetProfile().pvp
    for _, msg in ipairs({ PvP.Pack(pvp) or false, PvP.PackWeek(pvp) or false }) do
        local kind = msg and string.sub(msg, 1, 2)
        if msg and (force or lastSent[kind] ~= msg) then
            lastSent[kind] = msg
            KR.Comm:Send(msg, "NORMAL")
        end
    end
end

local function Counts(text, n)
    local list = { strsplit(",", text or "") }
    if #list < n then return nil end
    for i = 1, n do
        local v = tonumber(list[i])
        if not v or v < 0 or v >= MAX_COUNT or v % 1 ~= 0 then return nil end
        list[i] = v
    end
    return list
end

local function Fields(list)
    local t = {}
    for i, s in ipairs(PvP.STATS) do t[s[1]] = list[i] end
    return t
end

KR.Comm:RegisterHandler("PS", function(name, msg)
    local _, honorText, markText, statText = strsplit("^", msg)
    local honor = honorText ~= "" and Counts(honorText, 1)
    local marks = Counts(markText, #PvP.BATTLEGROUNDS)
    local stats = statText ~= "" and Counts(statText, #PvP.STATS)
    if honor == nil or not marks or stats == nil then return end
    local m = KR.DB:GetMember(name, true)
    if not m then return end
    m.pvp.honor = honor and honor[1] or nil
    m.pvp.marks = {}
    for i, bg in ipairs(PvP.BATTLEGROUNDS) do m.pvp.marks[bg.key] = marks[i] end
    m.pvp.stats = stats and Fields(stats) or nil
    KR:Fire("DATA_UPDATED")
end)

KR.Comm:RegisterHandler("PW", function(name, msg)
    local _, weekKey, statText = strsplit("^", msg)
    local stats = Counts(statText, #PvP.STATS)
    if not (stats and string.match(weekKey or "", "^%d%d%d%d%-%d%d%-%d%d$")) then return end
    local m = KR.DB:GetMember(name, true)
    if not m then return end
    m.pvp.statsWeek, m.pvp.statsWeekKey = Fields(stats), weekKey
    KR:Fire("DATA_UPDATED")
end)

function PvP.Capped(cur)
    return cur.weekCap > 0 and cur.rankNum >= cur.weekCap
end

function PvP.ProgressText(cur)
    if cur.seasonMax > 0 and cur.rankNum >= cur.seasonMax then return "season's top rank" end
    if cur.threshold <= 0 then return nil end
    return math.floor(cur.earned / cur.threshold * 100) .. "% to Rank " .. (cur.rankNum + 1)
end

function PvP.RankName(rankNum)
    if not rankNum or rankNum <= 0 then return nil end
    local first = Enum and Enum.PvPRanks and tonumber(Enum.PvPRanks.Rank_1) or 5
    local faction = UnitFactionGroup("player")
    local name = KR.Text(_G["PVP_RANK_" .. (first + rankNum - 1) .. "_" .. (faction == "Alliance" and 1 or 0)])
    if name and name ~= "" then return name end
    local names = KR.PVP_RANK_NAMES[faction] or KR.PVP_RANK_NAMES.Horde
    return names[rankNum] or ("Rank " .. rankNum)
end

function PvP.RankIcon(rankNum)
    return "UI-Character-Info-Honor-Icon-" .. ((rankNum or 0) > 0 and rankNum or (UnitFactionGroup("player") == "Alliance" and "Alliance" or "Horde"))
end
