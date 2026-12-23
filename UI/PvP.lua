local _, KR = ...

local UI, Style = KR.UI, KR.Style
local PvP = KR.PvP
local View = {}
UI.PvP = View

View.HEIGHT = 28

local VIEWS = {
    { key = "standings", label = "Standings" },
    { key = "battlegrounds", label = "Battlegrounds" },
    { key = "rewards", label = "Rewards" },
}
local PERIODS = { { key = "all", label = "All time" }, { key = "week", label = "This week" } }

local strip, base, pages
local dayKey, weekKey, lastWeekKey, own, capPoints, honorCap

local function Lower(s)
    return string.lower(s or "")
end

local function Now(m)
    return PvP.Current(m.pvp, dayKey, weekKey, lastWeekKey)
end

local function Dim(text)
    return "|cff555555" .. text .. "|r"
end

local function Count(n, color)
    if n == nil then return Dim("-") end
    if n == 0 then return Dim("0") end
    return (color or "|cffffffff") .. n .. "|r"
end

local function Record(won, played)
    if played == 0 then return Dim("0-0") end
    return "|cff40ff40" .. won .. "|r-|cffff6060" .. (played - won) .. "|r"
end

function View.Rate(won, played)
    if played == 0 then return Dim("-") end
    return math.floor(won / played * 100 + 0.5) .. "%"
end

local Rate = View.Rate

local function Stats(p)
    if KR.db.settings.pvpPeriod == "week" then return p.statsWeek end
    return p.stats
end

function View.CapLeft(p, cap)
    if not p.known then return nil end
    if PvP.Capped(p) then return 0 end
    return cap and math.max(0, cap - p.points) or nil
end

function View.Tooltip(cell, m)
    local p = Now(m)
    local name = PvP.RankName(p.rankNum)
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:AddLine(m.name .. " - PvP", 0.77, 0.12, 0.23)
    if not p.known then
        GameTooltip:AddLine("No rank shared yet: they need Kor'kron Roster 2.13.0 or newer.", 0.6, 0.6, 0.6, true)
    else
        GameTooltip:AddLine(name and ("|A:" .. PvP.RankIcon(p.rankNum) .. ":16:16|a " .. name .. " (Rank " .. p.rankNum .. ")") or "Unranked", 1, 0.82, 0)
    end
    local progress = PvP.ProgressText(p)
    if progress then GameTooltip:AddLine(progress .. " |cffaaaaaa(" .. p.earned .. " of " .. p.threshold .. " points)|r", 1, 1, 1) end
    if p.season > 0 then
        GameTooltip:AddLine("Season " .. p.season .. (p.seasonMax > 0 and (": ranks go up to " .. p.seasonMax) or ""), 0.8, 0.8, 0.8)
    end
    local left = View.CapLeft(p, capPoints)
    if PvP.Capped(p) then
        GameTooltip:AddLine("At this week's cap, Rank " .. p.weekCap, 0.25, 1, 0.25)
    elseif p.weekCap > 0 then
        GameTooltip:AddLine("This week's cap: Rank " .. p.weekCap .. (left and (", " .. left .. " points to go") or ""), 0.8, 0.8, 0.8)
    end
    GameTooltip:AddLine(" ")
    local week = p.statsWeek
    GameTooltip:AddDoubleLine("This week", string.format("%d points, %d HKs%s", p.weekPoints, p.weekHK,
        week and string.format(", battlegrounds %d won, %d lost", week.won or 0, (week.played or 0) - (week.won or 0)) or ""),
        1, 0.82, 0, 1, 1, 1)
    GameTooltip:AddDoubleLine("Last week", string.format("%d points, %d HKs", p.lastWeekPoints, p.lastWeekHK), 1, 0.82, 0, 1, 1, 1)
    GameTooltip:AddDoubleLine("Today", p.todayHK .. " HKs", 1, 0.82, 0, 1, 1, 1)
    local all = p.stats
    GameTooltip:AddDoubleLine("All time", string.format("%d HKs%s", p.lifetimeHK,
        all and string.format(", battlegrounds %d won, %d lost", all.won or 0, (all.played or 0) - (all.won or 0)) or ""),
        1, 0.82, 0, 1, 1, 1)
    if p.honor then GameTooltip:AddDoubleLine("Honor", p.honor .. (honorCap > 0 and (" of " .. honorCap) or ""), 1, 0.82, 0, 1, 1, 1) end
    if m.lastSync then GameTooltip:AddLine("Updated " .. KR.FormatAgo(m.lastSync), 0.6, 0.6, 0.6) end
    GameTooltip:AddLine("Click for the PvP card, right-click to whisper", 0, 1, 0)
    GameTooltip:Show()
end

local function OpenCard(_, m, button)
    if button == "RightButton" then
        if not KR.IsMe(m.name) then UI.Whisper(m) end
    else
        UI.PvPCard:Open(m)
    end
end

local function Column(id, title, width, value, text, asc)
    return {
        id = id, title = title, width = width, align = "CENTER", asc = asc,
        sortValue = function(m) return value(Now(m)) end,
        render = function(cell, m) UI.SetCell(cell, "CENTER", text(Now(m))) end,
        tooltip = View.Tooltip,
        click = OpenCard,
    }
end

local function NumberColumn(field, title, width, color)
    return Column(field, title, width, function(p) return p[field] end, function(p) return Count(p[field], color) end)
end

local function StatColumn(id, title, width, field, color)
    return Column(id, title, width, function(p)
        local s = Stats(p)
        return s and (s[field] or 0) or -1
    end, function(p)
        local s = Stats(p)
        return Count(s and (s[field] or 0), color)
    end)
end

local function RecordColumn(id, title, width, wonField, playedField)
    return Column(id, title, width, function(p)
        local s = Stats(p)
        return s and ((s[wonField] or 0) * 10000 + (s[playedField] or 0)) or -1
    end, function(p)
        local s = Stats(p)
        return s and Record(s[wonField] or 0, s[playedField] or 0) or Dim("-")
    end)
end

local function RateColumn(wonField, playedField)
    return Column("rate", "Win %", 60, function(p)
        local s = Stats(p)
        return (s and (s[playedField] or 0) > 0) and (s[wonField] or 0) / s[playedField] or -1
    end, function(p)
        local s = Stats(p)
        return s and Rate(s[wonField] or 0, s[playedField] or 0) or Dim("-")
    end)
end

local function RankText(rankNum)
    if rankNum <= 0 then return "|cff666666Unranked|r" end
    return string.format("|A:%s:16:16|a |cffffd100%s|r |cffaaaaaa(R%d)|r", PvP.RankIcon(rankNum), PvP.RankName(rankNum), rankNum)
end

local RANK_COLUMN = {
    id = "rankNum", title = "PvP Rank", width = 150,
    sortValue = function(m)
        local p = Now(m)
        return p.known and p.points or -1
    end,
    render = function(cell, m)
        local p = Now(m)
        UI.SetCell(cell, "LEFT", p.known and RankText(p.rankNum) or Dim("-"))
    end,
    tooltip = View.Tooltip,
    click = OpenCard,
}

local PROGRESS_COLUMN = Column("progress", "Next rank", 110,
    function(p) return p.threshold > 0 and p.earned / p.threshold or 0 end,
    function(p) return PvP.ProgressText(p) or Dim("-") end)

local CAP_COLUMN = Column("weekCap", "Week cap", 80, function(p) return View.CapLeft(p, capPoints) or math.huge end, function(p)
    local left = View.CapLeft(p, capPoints)
    if left == 0 then return "|cff40ff40Reached|r" end
    return left and ("|cffffffff" .. left .. "|r |cffaaaaaato go|r") or Dim("-")
end, true)

local HONOR_COLUMN = Column("honor", "Honor", 70, function(p) return p.honor or -1 end, function(p)
    if not p.honor then return Dim("-") end
    local near = honorCap > 0 and p.honor >= honorCap * 0.9
    return Count(p.honor, near and "|cffff8040" or "|cffffd100")
end)

local WEEK_RECORD_COLUMN = Column("bgWeek", "BGs (week)", 80, function(p)
    local s = p.statsWeek
    return s and ((s.won or 0) * 10000 + (s.played or 0)) or -1
end, function(p)
    local s = p.statsWeek
    return s and Record(s.won or 0, s.played or 0) or Dim("-")
end)

local function NameColumn()
    return {
        id = "name", title = "Name", width = 200, asc = true,
        sortValue = base.name.sortValue,
        render = base.name.render,
        tooltip = View.Tooltip,
        click = OpenCard,
    }
end

local function BattlegroundPage(bg)
    local columns = { base.level, base.class, NameColumn() }
    local function Add(col) columns[#columns + 1] = col end
    if not bg then
        Add(StatColumn("played", "Games", 60, "played"))
        Add(StatColumn("won", "Won", 60, "won", "|cff40ff40"))
        Add(RateColumn("won", "played"))
        for _, b in ipairs(PvP.BATTLEGROUNDS) do Add(RecordColumn(b.key, b.short, 85, b.key .. "Won", b.key .. "Played")) end
        Add(StatColumn("kb", "KBs", 70, "kb"))
        Add(Column("duels", "Duels", 80, function(p)
            local s = Stats(p)
            return s and ((s.duelsWon or 0) * 10000 + (s.duelsLost or 0)) or -1
        end, function(p)
            local s = Stats(p)
            return s and Record(s.duelsWon or 0, (s.duelsWon or 0) + (s.duelsLost or 0)) or Dim("-")
        end))
    else
        local k = bg.key
        Add(StatColumn("played", "Games", 60, k .. "Played"))
        Add(StatColumn("won", "Won", 60, k .. "Won", "|cff40ff40"))
        Add(RateColumn(k .. "Won", k .. "Played"))
        for _, goal in ipairs(bg.goals) do Add(StatColumn(goal[1], goal[2], 110, goal[1], "|cffffd100")) end
        Add(StatColumn("kb", "KBs", 70, k .. "KB"))
        Add(StatColumn("deaths", "Deaths", 70, k .. "Deaths"))
        Add(Column("marks", "Marks", 70, function(p) return p.marks and p.marks[k] or -1 end,
            function(p) return Count(p.marks and p.marks[k]) end))
    end
    return {
        id = "PVP_BG_" .. (bg and bg.key or "all"), columns = columns, defaultSort = { key = "played", asc = false },
        items = base.items, tiebreak = base.tiebreak,
    }
end

local function VendorText()
    return KR.Text(_G[UnitFactionGroup("player") == "Alliance" and "PVP_RANK_REWARDS_VENDOR_ALLIANCE" or "PVP_RANK_REWARDS_VENDOR_HORDE"])
end

local function RewardText(r)
    local texts = {}
    for i, reward in ipairs(r.rewards) do texts[i] = reward.text end
    return #texts > 0 and ("|cffffffff" .. table.concat(texts, ", ") .. "|r") or Dim("none")
end

local function OpensIn(r)
    if own.weekCap <= 0 then return nil end
    if r.rank <= own.weekCap then return 0 end
    return own.seasonWeek > 0 and (own.seasonWeek + r.rank - own.weekCap) or nil
end

local function RewardsTooltip(cell, r)
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Rank " .. r.rank .. ", " .. PvP.RankName(r.rank), 1, 0.82, 0)
    for _, reward in ipairs(r.rewards) do
        GameTooltip:AddLine((reward.icon and ("|T" .. reward.icon .. ":16:16|t ") or "") .. reward.text, 1, 1, 1)
    end
    local vendor = VendorText()
    if vendor then GameTooltip:AddLine(vendor, 1, 1, 1, true) end
    local week = OpensIn(r)
    if week == 0 then
        GameTooltip:AddLine("This week's cap lets anyone reach it now.", 0.25, 1, 0.25, true)
    elseif week then
        GameTooltip:AddLine("If the cap keeps rising one rank a week, it opens in week " .. week .. " of the season.", 0.8, 0.8, 0.8, true)
    end
    GameTooltip:AddLine(" ")
    if #r.reached > 0 then
        local names = {}
        for i, m in ipairs(r.reached) do names[i] = UI.ColoredName(m) end
        GameTooltip:AddLine(#r.reached .. " reached it: " .. table.concat(names, ", "), 1, 1, 1, true)
    else
        GameTooltip:AddLine("Nobody in the guild has reached it yet.", 0.6, 0.6, 0.6)
    end
    if #r.close > 0 then
        local names = {}
        for i, c in ipairs(r.close) do names[i] = UI.ColoredName(c.m) .. " " .. math.floor(c.share * 100) .. "%" end
        GameTooltip:AddLine("On their way: " .. table.concat(names, ", "), 1, 1, 1, true)
    end
    GameTooltip:Show()
end

local function RewardColumn(id, title, width, value, text, align)
    return {
        id = id, title = title, width = width, align = align, asc = true,
        sortValue = value,
        render = function(cell, r) UI.SetCell(cell, align or "LEFT", text(r)) end,
        tooltip = RewardsTooltip,
    }
end

local REWARD_COLUMNS = {
    RewardColumn("rank", "Rank", 170, function(r) return r.rank end, function(r) return RankText(r.rank) end),
    {
        id = "rewards", title = "Rewards", width = 380, asc = true,
        sortValue = function(r) return Lower(RewardText(r)) end,
        render = function(cell, r) UI.SetCell(cell, "LEFT", RewardText(r), r.rewards[1] and r.rewards[1].icon) end,
        tooltip = RewardsTooltip,
    },
    RewardColumn("reached", "Reached", 80, function(r) return #r.reached end, function(r) return Count(#r.reached) end, "CENTER"),
    RewardColumn("close", "On their way", 330, function(r) return #r.close end, function(r)
        local names = {}
        for i = 1, math.min(3, #r.close) do
            local c = r.close[i]
            names[i] = UI.ColoredName(c.m) .. " |cffaaaaaa" .. math.floor(c.share * 100) .. "%|r"
        end
        if #r.close > 3 then names[#names + 1] = "|cffaaaaaa+" .. (#r.close - 3) .. "|r" end
        return #names > 0 and table.concat(names, ", ") or ""
    end),
    RewardColumn("opens", "Opens", 110, function(r) return OpensIn(r) or 999 end, function(r)
        local week = OpensIn(r)
        if week == 0 then return "|cff40ff40now|r" end
        return week and ("|cffaaaaaaweek " .. week .. "|r") or Dim("-")
    end, "CENTER"),
}

local function RewardRows()
    local top = own.seasonMax > 0 and own.seasonMax or #KR.PVP_RANK_NAMES.Horde
    local rows = {}
    for rank = 1, top do rows[rank] = { rank = rank, rewards = PvP.Rewards(rank), reached = {}, close = {} } end
    for _, m in KR.DB:IterateMembers() do
        local p = Now(m)
        for rank = 1, math.min(p.rankNum, top) do table.insert(rows[rank].reached, m) end
        local nextRow = p.known and rows[p.rankNum + 1]
        if nextRow then table.insert(nextRow.close, { m = m, share = p.threshold > 0 and p.earned / p.threshold or 0 }) end
    end
    local search, out = base.search(), {}
    for _, r in ipairs(rows) do
        table.sort(r.reached, function(a, b) return a.name < b.name end)
        table.sort(r.close, function(a, b)
            if a.share ~= b.share then return a.share > b.share end
            return a.m.name < b.m.name
        end)
        if search == "" or string.find(Lower(RewardText(r)), search, 1, true) or string.find(Lower(PvP.RankName(r.rank)), search, 1, true) then
            out[#out + 1] = r
        end
    end
    return out
end

local function Page()
    local s = KR.db.settings
    if s.pvpView == "battlegrounds" then return pages["bg_" .. s.pvpBG] or pages.bg_all end
    return pages[s.pvpView] or pages.standings
end

local function Pick(setting, value)
    KR.db.settings[setting] = value
    UI.Main:SelectTab("PVP")
end

local function UpdateStrip()
    if not strip then return end
    local s = KR.db.settings
    local onBattlegrounds = s.pvpView == "battlegrounds"
    for _, btn in ipairs(strip.views) do Style.SetButtonKind(btn, btn.key == s.pvpView) end
    for _, btn in ipairs(strip.filters) do
        btn:SetShown(onBattlegrounds)
        Style.SetButtonKind(btn, s[btn.setting] == btn.key)
    end
    local vendor = s.pvpView == "rewards" and VendorText()
    strip.note:SetText(vendor or "")
end

local function Days(seconds)
    local days = math.floor(seconds / 86400)
    if days >= 2 then return days .. " days" end
    if days == 1 then return "1 day" end
    return math.max(1, math.floor(seconds / 3600)) .. " hours"
end

local function SeasonText()
    if own.seasonWeek <= 0 or own.weekCap <= 0 then return nil end
    local text = string.format("Season week %d: up to Rank %d this week, %d by the season's end", own.seasonWeek, own.weekCap, own.seasonMax)
    local ends = PvP.SeasonEnds()
    if ends then text = text .. ", in " .. Days(ends) end
    return text
end

local function Status()
    local capped, won, played = 0, 0, 0
    for _, m in KR.DB:IterateMembers() do
        local p = Now(m)
        if PvP.Capped(p) then capped = capped + 1 end
        if p.statsWeek then won, played = won + (p.statsWeek.won or 0), played + (p.statsWeek.played or 0) end
    end
    local parts = { SeasonText() }
    local callToArms = PvP.CallToArms()
    if callToArms then parts[#parts + 1] = "|cffffd100Call to Arms:|r " .. callToArms end
    parts[#parts + 1] = "|cff40ff40" .. capped .. " at this week's cap|r"
    parts[#parts + 1] = string.format("battlegrounds this week: |cff40ff40%d won|r, |cffff6060%d lost|r", won, played - won)
    return table.concat(parts, "  |  ")
end

local function Prepare()
    dayKey, weekKey, lastWeekKey = PvP.GetKeys()
    own = Now({ pvp = KR.DB:GetProfile().pvp })
    capPoints = PvP.CapPoints(own.weekCap)
    honorCap = PvP.HonorCap()
    UpdateStrip()
end

local function StripButton(label, width, onClick)
    local btn = UI.Button(strip, width)
    btn:SetText(label)
    btn:SetScript("OnClick", function() KR.Safe(onClick) end)
    return btn
end

function View:Attach(frame)
    strip = CreateFrame("Frame", "KorkronPvPStrip", frame)
    strip:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, Style.TOP - 32)
    strip:SetPoint("RIGHT", frame, "RIGHT", -12, 0)
    strip:SetHeight(View.HEIGHT)
    strip.views, strip.filters = {}, {}
    local prev
    for _, v in ipairs(VIEWS) do
        local btn = StripButton(v.label, 110, function() Pick("pvpView", v.key) end)
        if prev then btn:SetPoint("LEFT", prev, "RIGHT", 4, 0) else btn:SetPoint("TOPLEFT", 0, 0) end
        btn.key = v.key
        strip.views[#strip.views + 1] = btn
        prev = btn
    end
    local choices = { { key = "all", label = "All" } }
    for _, bg in ipairs(PvP.BATTLEGROUNDS) do choices[#choices + 1] = { key = bg.key, label = bg.short } end
    for i, c in ipairs(choices) do
        local btn = StripButton(c.label, c.key == "di" and 84 or 56, function() Pick("pvpBG", c.key) end)
        btn:SetPoint("LEFT", prev, "RIGHT", i == 1 and 20 or 4, 0)
        btn.key, btn.setting = c.key, "pvpBG"
        strip.filters[#strip.filters + 1] = btn
        prev = btn
    end
    for i, c in ipairs(PERIODS) do
        local btn = StripButton(c.label, 80, function() Pick("pvpPeriod", c.key) end)
        btn:SetPoint("LEFT", prev, "RIGHT", i == 1 and 20 or 4, 0)
        btn.key, btn.setting = c.key, "pvpPeriod"
        strip.filters[#strip.filters + 1] = btn
        prev = btn
    end
    strip.note = strip:CreateFontString(nil, "OVERLAY", "KorkronRosterFontHighlightSmall")
    strip.note:SetPoint("LEFT", strip.views[#strip.views], "RIGHT", 20, 0)
    strip.note:SetPoint("RIGHT", strip, "RIGHT", 0, 0)
    strip.note:SetJustifyH("LEFT")
    strip.note:SetWordWrap(false)
    strip:Hide()
end

function View:SetShown(shown)
    if strip then strip:SetShown(shown) end
end

function View:Tab(shared)
    base = shared
    local standings = {
        base.level, base.class, NameColumn(), RANK_COLUMN, PROGRESS_COLUMN,
        NumberColumn("weekPoints", "Points (week)", 90, "|cffffd100"), CAP_COLUMN, HONOR_COLUMN,
        NumberColumn("todayHK", "HKs today", 75, "|cff66ff66"),
        NumberColumn("weekHK", "HKs (week)", 80, "|cffffffff"),
        NumberColumn("lifetimeHK", "Lifetime HKs", 90, "|cffff8040"),
        WEEK_RECORD_COLUMN,
    }
    pages = {
        standings = { id = "PVP", columns = standings, defaultSort = { key = "lifetimeHK", asc = false },
            items = base.items, tiebreak = base.tiebreak },
        rewards = { id = "PVP_REWARDS", columns = REWARD_COLUMNS, defaultSort = { key = "rank", asc = true },
            items = RewardRows, tiebreak = function(a, b) return a.rank < b.rank end },
        bg_all = BattlegroundPage(nil),
    }
    for _, bg in ipairs(PvP.BATTLEGROUNDS) do pages["bg_" .. bg.key] = BattlegroundPage(bg) end
    return { id = "PVP", label = "PvP", title = "Guild PvP", strip = View, page = Page, prepare = Prepare, status = Status }
end
