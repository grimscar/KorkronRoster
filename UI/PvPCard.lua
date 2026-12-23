local _, KR = ...

local UI, Style = KR.UI, KR.Style
local PvP = KR.PvP
local Card = {}
UI.PvPCard = Card

local WIDTH = 460
local TOP = Style.TOP
local SECTION = 34
local BOTTOM = 44

local frame, member

local function Label(template, width)
    local fs = frame:CreateFontString(nil, "OVERLAY", template)
    fs:SetJustifyH("LEFT")
    if width then fs:SetWidth(width) end
    return fs
end

local function Section(title, above, x)
    return UI.CardSection(frame, title, above, x, WIDTH - 40)
end

local function Build()
    frame = CreateFrame("Frame", "KorkronPvPCard", UIParent)
    frame:SetSize(WIDTH, 520)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetFrameStrata("DIALOG")
    frame:Hide()
    tinsert(UISpecialFrames, "KorkronPvPCard")
    UI.MakePopup(frame)
    Style.Window(frame, "PvP Card")

    frame.classIcon = frame:CreateTexture(nil, "ARTWORK")
    frame.classIcon:SetSize(40, 40)
    frame.classIcon:SetPoint("TOPLEFT", 16, TOP - 2)
    frame.classIcon:SetTexture(KR.CLASS_ICON_TEXTURE)
    frame.rankIcon = frame:CreateTexture(nil, "ARTWORK")
    frame.rankIcon:SetSize(40, 40)
    frame.rankIcon:SetPoint("TOPRIGHT", -16, TOP - 2)

    frame.name = Label("KorkronRosterFontNormalLarge", WIDTH - 140)
    frame.name:SetPoint("TOPLEFT", 64, TOP - 2)
    frame.info = Label("KorkronRosterFontHighlightSmall", WIDTH - 140)
    frame.info:SetPoint("TOPLEFT", 64, TOP - 22)
    frame.status = Label("KorkronRosterFontHighlightSmall", WIDTH - 140)
    frame.status:SetPoint("TOPLEFT", 64, TOP - 36)
    for _, fs in ipairs({ frame.name, frame.info, frame.status }) do fs:SetWordWrap(false) end

    frame.rank = Section("Rank", frame.classIcon, 0)
    frame.week = Section("This week", frame.rank, -4)
    frame.honor = Section("Honor", frame.week, -4)
    frame.battlegrounds = Section("Battlegrounds", frame.honor, -4)

    frame.footer = frame:CreateFontString(nil, "OVERLAY", "KorkronRosterFontDisableSmall")
    frame.footer:SetPoint("BOTTOMLEFT", 16, 16)

    frame.whisper = UI.Button(frame, 90)
    frame.whisper:SetPoint("BOTTOMRIGHT", -12, 10)
    frame.whisper:SetText("Whisper")
    frame.whisper:SetScript("OnClick", function() UI.Whisper(member) end)

    frame.player = UI.Button(frame, 100)
    frame.player:SetPoint("RIGHT", frame.whisper, "LEFT", -4, 0)
    frame.player:SetText("Player Card")
    frame.player:SetScript("OnClick", function() UI.MemberCard:Open(member) end)
end

local function NextRewards(p)
    local top = p.seasonMax > 0 and p.seasonMax or #KR.PVP_RANK_NAMES.Horde
    for rank = p.rankNum + 1, top do
        local rewards = PvP.Rewards(rank)
        if #rewards > 0 then
            local texts = {}
            for i, r in ipairs(rewards) do texts[i] = r.text end
            return rank, table.concat(texts, ", ")
        end
    end
end

local function RankText(p)
    if not p.known then return "|cff9d9d9dNo rank shared yet: they need Kor'kron Roster 2.13.0 or newer.|r" end
    local name = PvP.RankName(p.rankNum)
    local lines = { name and string.format("|cffffd100%s|r (Rank %d)", name, p.rankNum) or "Unranked" }
    local progress = PvP.ProgressText(p)
    if progress then lines[1] = lines[1] .. "   " .. progress .. " |cffaaaaaa(" .. p.earned .. " of " .. p.threshold .. " points)|r" end
    local season = string.format("%s%d rank points so far", p.season > 0 and ("Season " .. p.season .. ": ") or "", p.points)
    local left = UI.PvP.CapLeft(p, PvP.CapPoints(p.weekCap))
    if left == 0 then
        season = season .. ", |cff40ff40at this week's cap (Rank " .. p.weekCap .. ")|r"
    elseif p.weekCap > 0 then
        season = season .. ", this week's cap is Rank " .. p.weekCap .. (left and (", " .. left .. " points to go") or "")
    end
    lines[#lines + 1] = season
    local rank, rewards = NextRewards(p)
    if rank then lines[#lines + 1] = "Next rewards at Rank " .. rank .. ": |cffffffff" .. rewards .. "|r" end
    return table.concat(lines, "\n")
end

local function WeekText(p)
    local s = p.statsWeek
    local line = string.format("|cffffd100%d|r rank points, |cffffffff%d|r HKs (%d today)", p.weekPoints, p.weekHK, p.todayHK)
    if s then line = line .. string.format(", battlegrounds |cff40ff40%d won|r, |cffff6060%d lost|r", s.won or 0, (s.played or 0) - (s.won or 0)) end
    return line .. string.format("\n|cffaaaaaaLast week: %d rank points, %d HKs|r", p.lastWeekPoints, p.lastWeekHK)
end

local function HonorText(p)
    if p.honor == nil and p.marks == nil then return "|cff9d9d9dNot shared yet: they need Kor'kron Roster 2.13.0 or newer.|r" end
    local cap = PvP.HonorCap()
    local lines = { p.honor and string.format("|cffffd100%d|r Honor%s", p.honor, cap > 0 and (" of " .. cap) or "") or "Honor unknown" }
    if p.marks then
        local marks = {}
        for _, bg in ipairs(PvP.BATTLEGROUNDS) do marks[#marks + 1] = bg.name .. " " .. (p.marks[bg.key] or 0) end
        lines[#lines + 1] = "Marks of Honor: " .. table.concat(marks, ", ")
    end
    return table.concat(lines, "\n")
end

local function Games(all, week, wonField, playedField)
    local played, won = all[playedField] or 0, all[wonField] or 0
    if played == 0 then return "no games yet" end
    local text = string.format("%d %s, %d won (%s)", played, played == 1 and "game" or "games", won, UI.PvP.Rate(won, played))
    local weekPlayed = week[playedField] or 0
    if weekPlayed > 0 then
        text = text .. string.format(", this week %d won, %d lost", week[wonField] or 0, weekPlayed - (week[wonField] or 0))
    end
    return text
end

local function BattlegroundText(p)
    local all, week = p.stats, p.statsWeek
    if not all then return "|cff9d9d9dNot shared yet: they need Kor'kron Roster 2.13.0 or newer.|r" end
    local lines = {
        "|cffffd100All battlegrounds:|r " .. Games(all, week, "won", "played"),
        string.format("|cffaaaaaaKilling blows %d  |  Duels %d won, %d lost|r", all.kb or 0, all.duelsWon or 0, all.duelsLost or 0),
    }
    for _, bg in ipairs(PvP.BATTLEGROUNDS) do
        local k = bg.key
        lines[#lines + 1] = "|cffffd100" .. bg.name .. ":|r " .. Games(all, week, k .. "Won", k .. "Played")
        if (all[k .. "Played"] or 0) > 0 then
            local parts = {}
            for i, goal in ipairs(bg.goals) do parts[i] = goal[2] .. " " .. (all[goal[1]] or 0) end
            parts[#parts + 1] = "Killing blows " .. (all[k .. "KB"] or 0)
            parts[#parts + 1] = "Deaths " .. (all[k .. "Deaths"] or 0)
            lines[#lines + 1] = "|cffaaaaaa" .. table.concat(parts, "  |  ") .. "|r"
        end
    end
    return table.concat(lines, "\n")
end

local function FitHeight()
    local h = -TOP + 48 + BOTTOM
    for _, fs in ipairs({ frame.rank, frame.week, frame.honor, frame.battlegrounds }) do
        h = h + SECTION + fs:GetStringHeight()
    end
    frame:SetHeight(h)
end

function Card:Refresh()
    if not frame or not frame:IsShown() or not member then return end
    local m = member
    local p = PvP.Current(m.pvp)

    local coords = KR.CLASS_ICON_TCOORDS[m.class]
    frame.classIcon:SetShown(coords ~= nil)
    if coords then frame.classIcon:SetTexCoord(unpack(coords)) end
    frame.classIcon:SetDesaturated(not m.online)
    frame.rankIcon:SetAtlas(PvP.RankIcon(p.rankNum))
    frame.name:SetText(UI.ColoredName(m))
    frame.info:SetText(string.format("Level %s %s  |cffffd100%s|r", m.level or "?", UI.ClassName(m.class), m.guildRank or ""))
    frame.status:SetText(UI.OnlineText(m))

    frame.rank:SetText(RankText(p))
    frame.week:SetText(WeekText(p))
    frame.honor:SetText(HonorText(p))
    frame.battlegrounds:SetText(BattlegroundText(p))
    FitHeight()

    frame.footer:SetText(m.version and ("Kor'kron Roster " .. m.version .. ", synced " .. KR.FormatAgo(m.lastSync)) or "Not running Kor'kron Roster")
    frame.whisper:SetShown(not KR.IsMe(m.name))
end

function Card:Open(m)
    if not m then return end
    if not frame then Build() end
    member = m
    if not frame:IsShown() then
        frame:ClearAllPoints()
        if KorkronRosterMainFrame and KorkronRosterMainFrame:IsShown() then
            frame:SetPoint("TOPLEFT", KorkronRosterMainFrame, "TOPRIGHT", 4, 0)
        else
            frame:SetPoint("CENTER")
        end
    end
    frame:Show()
    frame:Raise()
    self:Refresh()
end

function Card:Hide()
    if frame then frame:Hide() end
end

KR:On("DATA_UPDATED", function()
    if frame and frame:IsShown() then
        KR:Throttle("pvpCardRefresh", 0.5, function() Card:Refresh() end)
    end
end)
