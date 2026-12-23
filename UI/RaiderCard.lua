local _, KR = ...

local UI, Style = KR.UI, KR.Style
local Raids = KR.Raids
local Card = {}
UI.RaiderCard = Card

local WIDTH = 460
local TOP = Style.TOP
local SECTION = 34
local BOTTOM = 44
local MAX_MONTHS = 12
local MAX_LOOT = 6

Card.NO_LOOT_ADDON = {
    missing = "Install Kor'kron Loot to see raid attendance: it records who's in each raid.",
    old = "Update Kor'kron Loot to see raid attendance.",
}

local frame, member

function Card.Duration(secs)
    local minutes = math.floor((secs or 0) / 60 + 0.5)
    if minutes < 60 then return minutes .. "m" end
    return string.format("%dh %02dm", math.floor(minutes / 60), minutes % 60)
end

local function Day(t)
    return date("%b %d", t)
end

local function Where(raid)
    return #raid.zones > 0 and table.concat(raid.zones, " & ") or "Raid"
end

local function Plural(n, one, many)
    return n .. " " .. (n == 1 and one or many)
end

local function RaidLine(entry)
    local raid, p = entry.raid, entry.presence
    local mark
    if p.here then
        mark = "|cff40ff40In the raid|r " .. Card.Duration(p.secs)
        if p.bosses > 0 then mark = mark .. string.format(", %d of %d bosses", p.kills, p.bosses) end
    elseif p.online > 0 then
        mark = "|cffffd100Online, not in the raid|r (" .. Card.Duration(p.online) .. ")"
    else
        mark = "|cff9d9d9dNot there|r"
    end
    return Day(raid.start) .. "  " .. Where(raid) .. "  " .. mark
end

local function MonthText(r)
    local m = r.thisMonth
    local lines = {}
    if m.counted == 0 then
        lines[1] = "|cff9d9d9dNo counted raids yet.|r"
    else
        lines[1] = string.format("|cffffd100%d|r of %s%s", m.attended, Plural(m.counted, "raid", "raids"),
            m.attended == m.counted and "  |cff40ff40(every one)|r" or "")
    end
    for _, entry in ipairs(r.raids) do lines[#lines + 1] = RaidLine(entry) end
    local extras = {}
    for _, entry in ipairs(r.extras) do
        if Raids.Month(entry.raid.start) == m.key then
            extras[#extras + 1] = string.format("%s %s (%s%s)", Day(entry.raid.start), Where(entry.raid),
                Card.Duration(entry.presence.secs), entry.raid.undecided and ", not decided yet" or "")
        end
    end
    if #extras > 0 then lines[#lines + 1] = "|cffaaaaaaExtra runs, which don't count: " .. table.concat(extras, ", ") .. "|r" end
    return table.concat(lines, "\n")
end

local function EarlierText(r)
    local lines = {}
    for _, month in ipairs(r.months) do
        if month.key ~= r.thisMonth.key and #lines < MAX_MONTHS then
            lines[#lines + 1] = string.format("%s: %d of %s%s", Raids.MonthName(month.start), month.attended,
                Plural(month.counted, "raid", "raids"), month.attended == month.counted and "  |cff40ff40(100%)|r" or "")
        end
    end
    return #lines > 0 and table.concat(lines, "\n") or "|cff9d9d9dNo earlier months yet.|r"
end

local function AllTimeText(r)
    if r.counted == 0 and #r.extras == 0 then return "|cff9d9d9dNo raids recorded yet.|r" end
    local text = string.format("Attended %d of %s", r.attended, Plural(r.counted, "counted raid", "counted raids"))
    if #r.extras > 0 then text = text .. ", plus " .. Plural(#r.extras, "extra run", "extra runs") end
    if r.first then
        text = text .. string.format("\nFirst raid %s, last raid %s (%s)", date("%b %d, %Y", r.first.start), Day(r.last.start), Where(r.last))
    end
    return text
end

local function LootText(r)
    if #r.loot == 0 then return "|cff9d9d9dNothing won yet in runs with Kor'kron Loot.|r" end
    local lines = { Plural(#r.loot, "item", "items") .. " won in runs with Kor'kron Loot" }
    for i = 1, math.min(#r.loot, MAX_LOOT) do
        local e = r.loot[i]
        local _, link = KR.Recipes.ItemInfo(e.itemID)
        lines[#lines + 1] = Day(e.time) .. "  " .. (link or ("[item " .. e.itemID .. "]"))
    end
    return table.concat(lines, "\n")
end

function Card.Summary(m)
    local r, why = Raids.For(m)
    if not r then return "|cff9d9d9d" .. Card.NO_LOOT_ADDON[why] .. "|r" end
    local month = r.thisMonth
    local first = Raids.MonthName(time()) .. ": "
    if month.counted == 0 then
        first = first .. "|cff9d9d9dno counted raids yet|r"
    else
        first = first .. string.format("|cffffd100%d|r of %s", month.attended, Plural(month.counted, "raid", "raids"))
    end
    local second = r.last and string.format("Last raid %s, %s  |  %s in all", Day(r.last.start), Where(r.last),
        Plural(r.attended, "raid", "raids")) or "|cff9d9d9dNo raids yet.|r"
    return first .. "\n" .. second
end

local function Build()
    frame = CreateFrame("Frame", "KorkronRaiderCard", UIParent)
    frame:SetSize(WIDTH, 420)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetFrameStrata("DIALOG")
    frame:Hide()
    tinsert(UISpecialFrames, "KorkronRaiderCard")
    UI.MakePopup(frame)
    Style.Window(frame, "Raider Card")

    frame.classIcon = frame:CreateTexture(nil, "ARTWORK")
    frame.classIcon:SetSize(40, 40)
    frame.classIcon:SetPoint("TOPLEFT", 16, TOP - 2)
    frame.classIcon:SetTexture(KR.CLASS_ICON_TEXTURE)

    local function Line(template, y)
        local fs = frame:CreateFontString(nil, "OVERLAY", template)
        fs:SetJustifyH("LEFT")
        fs:SetWidth(WIDTH - 80)
        fs:SetPoint("TOPLEFT", 64, TOP - y)
        fs:SetWordWrap(false)
        return fs
    end
    frame.name = Line("KorkronRosterFontNormalLarge", 2)
    frame.info = Line("KorkronRosterFontHighlightSmall", 22)
    frame.status = Line("KorkronRosterFontHighlightSmall", 36)

    frame.month = UI.CardSection(frame, "This month", frame.classIcon, 0, WIDTH - 40)
    frame.earlier = UI.CardSection(frame, "Earlier months", frame.month, -4, WIDTH - 40)
    frame.allTime = UI.CardSection(frame, "All time", frame.earlier, -4, WIDTH - 40)
    frame.loot = UI.CardSection(frame, "Loot won", frame.allTime, -4, WIDTH - 40)

    frame.footer = frame:CreateFontString(nil, "OVERLAY", "KorkronRosterFontDisableSmall")
    frame.footer:SetPoint("BOTTOMLEFT", 16, 16)
    frame.footer:SetText("Counted raids only. Alts count for their main.")

    frame.whisper = UI.Button(frame, 90)
    frame.whisper:SetPoint("BOTTOMRIGHT", -12, 10)
    frame.whisper:SetText("Whisper")
    frame.whisper:SetScript("OnClick", function() UI.Whisper(member) end)

    frame.player = UI.Button(frame, 100)
    frame.player:SetPoint("RIGHT", frame.whisper, "LEFT", -4, 0)
    frame.player:SetText("Player Card")
    frame.player:SetScript("OnClick", function() UI.MemberCard:Open(member) end)
end

local function FitHeight(sections)
    local h = -TOP + 48 + BOTTOM
    for _, fs in ipairs(sections) do
        if fs:IsShown() then h = h + SECTION + fs:GetStringHeight() end
    end
    frame:SetHeight(h)
end

function Card:Refresh()
    if not frame or not frame:IsShown() or not member then return end
    local m = member
    local coords = KR.CLASS_ICON_TCOORDS[m.class]
    frame.classIcon:SetShown(coords ~= nil)
    if coords then frame.classIcon:SetTexCoord(unpack(coords)) end
    frame.classIcon:SetDesaturated(not m.online)
    frame.name:SetText(UI.ColoredName(m))
    frame.info:SetText(string.format("Level %s %s  |cffffd100%s|r", m.level or "?", UI.ClassName(m.class), m.guildRank or ""))
    frame.status:SetText(UI.OnlineText(m))

    local r, why = Raids.For(m)
    local extra = { frame.earlier, frame.allTime, frame.loot }
    for _, fs in ipairs(extra) do
        fs:SetShown(r ~= nil)
        fs.head:SetShown(r ~= nil)
        fs.line:SetShown(r ~= nil)
    end
    if r then
        frame.month.head:SetText(Raids.MonthName(time()))
        frame.month:SetText(MonthText(r))
        frame.earlier:SetText(EarlierText(r))
        frame.allTime:SetText(AllTimeText(r))
        frame.loot:SetText(LootText(r))
    else
        frame.month.head:SetText("Raids")
        frame.month:SetText("|cff9d9d9d" .. Card.NO_LOOT_ADDON[why] .. "|r")
    end
    FitHeight({ frame.month, frame.earlier, frame.allTime, frame.loot })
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
        KR:Throttle("raiderCardRefresh", 0.5, function() Card:Refresh() end)
    end
end)
