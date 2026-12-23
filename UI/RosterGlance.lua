local _, KR = ...

local UI, Style = KR.UI, KR.Style
local Glance = {}
UI.RosterGlance = Glance

Glance.HEIGHT = 62

local TOP_LEVEL = 60
local COLUMN = 10
local LADDER_H = 40
local DOT = 6
local STACK = 4
local CLASSES_X = TOP_LEVEL * COLUMN + 28
local CLASS_W = 48
local RACE_W = 96
local MAX_RACES = 6
local MAX_NAMES = 12
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

local strip
local filter = {}
local counts = { levels = {}, classes = {}, online = {}, races = {}, unknown = 0 }

local function Bracket(level)
    if level >= TOP_LEVEL then return TOP_LEVEL, TOP_LEVEL end
    local lo = math.floor(level / 10) * 10
    return math.max(1, lo), lo + 9
end

local function BracketText(level)
    local lo, hi = Bracket(level)
    return lo == hi and ("level " .. lo) or ("levels " .. lo .. "-" .. hi)
end

local function LevelOf(m)
    return math.min(TOP_LEVEL, math.max(1, m.level or 1))
end

local function ClassRGB(class)
    local c = (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[class]) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class])
    if c then return c.r, c.g, c.b end
    return 0.6, 0.6, 0.6
end

local function CharMatches(m)
    if filter.level then
        local lo, hi = Bracket(filter.level)
        local level = LevelOf(m)
        if level < lo or level > hi then return false end
    end
    if filter.class and m.class ~= filter.class then return false end
    if filter.race and m.race ~= filter.race then return false end
    return true
end

function Glance:Active()
    return filter.level ~= nil or filter.class ~= nil or filter.race ~= nil
end

function Glance:Matches(m, p)
    if not self:Active() then return true end
    if not p then return CharMatches(m) end
    for _, c in ipairs(p.chars) do
        if CharMatches(c) then return true end
    end
    return false
end

local function Toggle(key, value)
    filter[key] = filter[key] ~= value and value or nil
    UI.Main:Refresh()
end

local function ByOnline(a, b)
    if a.online ~= b.online then return a.online and true or false end
    return a.name < b.name
end

function Glance:Update(base)
    local levels, classes, online, races, unknown = {}, {}, {}, {}, 0
    for _, m in ipairs(base) do
        local level = LevelOf(m)
        levels[level] = levels[level] or {}
        table.insert(levels[level], m)
        if m.class then
            classes[m.class] = (classes[m.class] or 0) + 1
            if m.online then online[m.class] = (online[m.class] or 0) + 1 end
        end
        if m.race then races[m.race] = (races[m.race] or 0) + 1 else unknown = unknown + 1 end
    end
    for _, list in pairs(levels) do table.sort(list, ByOnline) end
    counts = { levels = levels, classes = classes, online = online, races = races, unknown = unknown }
    if strip and strip:IsShown() then self:Draw() end
end

local function DrawLadder()
    local lo, hi
    if filter.level then lo, hi = Bracket(filter.level) end
    for level, col in ipairs(strip.columns) do
        local list = counts.levels[level] or {}
        local shown = #list > STACK and STACK - 1 or #list
        for k, dot in ipairs(col.dots) do
            local m = list[k]
            if k <= shown then
                local r, g, b = ClassRGB(m.class)
                dot:SetColorTexture(r, g, b, m.online and 1 or 0.35)
                dot:Show()
            else
                dot:Hide()
            end
        end
        col.more:SetText(#list > STACK and ("+" .. (#list - shown)) or "")
        col.hl:SetShown(lo ~= nil and level >= lo and level <= hi)
    end
    strip.mine:ClearAllPoints()
    strip.mine:SetPoint("TOPLEFT", strip.ladder, "BOTTOMLEFT", (math.min(TOP_LEVEL, UnitLevel("player")) - 1) * COLUMN, -1)
end

local function DrawRaces()
    local races = {}
    for race, n in pairs(counts.races) do races[#races + 1] = { race = race, n = n } end
    table.sort(races, function(a, b)
        if a.n ~= b.n then return a.n > b.n end
        return a.race < b.race
    end)
    for i, btn in ipairs(strip.races) do
        local r = races[i]
        btn.race = r and r.race
        btn:SetShown(r ~= nil)
        if r then
            btn.text:SetText(r.race .. " |cffffffff" .. r.n .. "|r")
            btn.hl:SetShown(filter.race == r.race)
        end
    end
    local hidden = math.max(0, #races - MAX_RACES)
    local parts = {}
    if hidden > 0 then parts[#parts + 1] = "+" .. hidden .. " more" end
    if counts.unknown > 0 then parts[#parts + 1] = counts.unknown .. " race unknown" end
    strip.unknown:ClearAllPoints()
    strip.unknown:SetPoint("LEFT", strip, "TOPLEFT", CLASSES_X + math.min(#races, MAX_RACES) * RACE_W + 4, -38)
    strip.unknown:SetText(table.concat(parts, ", "))
end

function Glance:Draw()
    DrawLadder()
    for _, btn in ipairs(strip.classes) do
        local n = counts.classes[btn.class] or 0
        btn.count:SetText(n)
        btn.icon:SetDesaturated(n == 0)
        btn.hl:SetShown(filter.class == btn.class)
    end
    DrawRaces()
    strip.clear:SetShown(self:Active())
end

local function Tip(owner, title, lines, hint)
    GameTooltip:SetOwner(owner, "ANCHOR_BOTTOM")
    GameTooltip:AddLine(title)
    for _, line in ipairs(lines) do GameTooltip:AddLine(line, 1, 1, 1) end
    GameTooltip:AddLine(hint, 0, 1, 0)
    GameTooltip:Show()
end

local function LevelTip(col)
    local list = counts.levels[col.level] or {}
    local lines = {}
    for i = 1, math.min(#list, MAX_NAMES) do lines[i] = UI.ColoredName(list[i]) end
    if #list > MAX_NAMES then lines[#lines + 1] = "|cff9d9d9d+" .. (#list - MAX_NAMES) .. " more|r" end
    if #list == 0 then lines[1] = "|cff9d9d9dNobody at this level.|r" end
    local same = filter.level and Bracket(filter.level) == Bracket(col.level)
    Tip(col, "Level " .. col.level, lines, same and "Click to show every level again." or ("Click to show only " .. BracketText(col.level) .. "."))
end

local function BuildLadder()
    local ladder = CreateFrame("Frame", nil, strip)
    ladder:SetPoint("TOPLEFT", 0, 0)
    ladder:SetSize(TOP_LEVEL * COLUMN, LADDER_H)
    local C = Style.COLOR
    local line = ladder:CreateTexture(nil, "BORDER")
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")
    line:SetHeight(1)
    line:SetColorTexture(C.iron[1], C.iron[2], C.iron[3], 1)
    strip.ladder = ladder
    strip.columns = {}
    for level = 1, TOP_LEVEL do
        local col = CreateFrame("Button", nil, ladder)
        col:SetSize(COLUMN, LADDER_H)
        col:SetPoint("BOTTOMLEFT", (level - 1) * COLUMN, 0)
        col.level = level
        col.hl = col:CreateTexture(nil, "BACKGROUND")
        col.hl:SetAllPoints()
        col.hl:SetColorTexture(1, 0.82, 0, 0.14)
        col.dots = {}
        for k = 1, STACK do
            local dot = col:CreateTexture(nil, "ARTWORK")
            dot:SetSize(DOT, DOT)
            dot:SetPoint("BOTTOM", 0, 2 + (k - 1) * (DOT + 2))
            col.dots[k] = dot
        end
        col.more = col:CreateFontString(nil, "OVERLAY", "KorkronRosterFontDisableSmall")
        col.more:SetPoint("BOTTOM", 0, 2 + (STACK - 1) * (DOT + 2))
        col:SetScript("OnEnter", function(self) KR.Safe(LevelTip, self) end)
        col:SetScript("OnLeave", function() GameTooltip:Hide() end)
        col:SetScript("OnClick", function(self) Toggle("level", (Bracket(self.level))) end)
        strip.columns[level] = col
    end
    for _, level in ipairs({ 1, 10, 20, 30, 40, 50, 60 }) do
        local tick = strip:CreateFontString(nil, "OVERLAY", "KorkronRosterFontDisableSmall")
        tick:SetPoint("TOP", ladder, "BOTTOMLEFT", (level - 0.5) * COLUMN, -4)
        tick:SetText(level)
    end
    strip.mine = strip:CreateTexture(nil, "OVERLAY")
    strip.mine:SetSize(COLUMN, 3)
    strip.mine:SetColorTexture(1, 0.82, 0, 0.9)
end

local function Chip(width, onClick, onEnter)
    local btn = CreateFrame("Button", nil, strip)
    btn:SetSize(width, 20)
    btn.hl = btn:CreateTexture(nil, "BACKGROUND")
    btn.hl:SetAllPoints()
    btn.hl:SetColorTexture(1, 0.82, 0, 0.18)
    btn:SetScript("OnClick", onClick)
    btn:SetScript("OnEnter", function(self) KR.Safe(onEnter, self) end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return btn
end

local function BuildClasses()
    strip.classes = {}
    for i, class in ipairs(CLASSES) do
        local btn = Chip(CLASS_W - 4, function(self) Toggle("class", self.class) end, function(self)
            local n = counts.classes[self.class] or 0
            Tip(self, UI.ClassName(self.class), { n .. " shown, " .. (counts.online[self.class] or 0) .. " online" },
                filter.class == self.class and "Click to show every class again." or "Click to show only them.")
        end)
        btn:SetPoint("TOPLEFT", CLASSES_X + (i - 1) * CLASS_W, -2)
        btn.class = class
        btn.icon = btn:CreateTexture(nil, "ARTWORK")
        btn.icon:SetSize(16, 16)
        btn.icon:SetPoint("LEFT", 2, 0)
        btn.icon:SetTexture(KR.CLASS_ICON_TEXTURE)
        btn.icon:SetTexCoord(unpack(KR.CLASS_ICON_TCOORDS[class]))
        btn.count = btn:CreateFontString(nil, "OVERLAY", "KorkronRosterFontHighlightSmall")
        btn.count:SetPoint("LEFT", btn.icon, "RIGHT", 4, 0)
        strip.classes[i] = btn
    end
end

local function BuildRaces()
    strip.races = {}
    for i = 1, MAX_RACES do
        local btn = Chip(RACE_W - 4, function(self) Toggle("race", self.race) end, function(self)
            Tip(self, self.race, { (counts.races[self.race] or 0) .. " shown" },
                filter.race == self.race and "Click to show every race again." or "Click to show only them.")
        end)
        btn:SetPoint("TOPLEFT", CLASSES_X + (i - 1) * RACE_W, -28)
        btn.text = btn:CreateFontString(nil, "OVERLAY", "KorkronRosterFontNormalSmall")
        btn.text:SetPoint("LEFT", 4, 0)
        btn.text:SetPoint("RIGHT", -4, 0)
        btn.text:SetJustifyH("LEFT")
        btn.text:SetWordWrap(false)
        strip.races[i] = btn
    end
    strip.unknown = strip:CreateFontString(nil, "OVERLAY", "KorkronRosterFontDisableSmall")
end

function Glance:Attach(parent)
    strip = CreateFrame("Frame", "KorkronRosterGlance", parent)
    strip:SetPoint("TOPLEFT", parent, "TOPLEFT", 14, Style.TOP - 30)
    strip:SetPoint("RIGHT", parent, "RIGHT", -12, 0)
    strip:SetHeight(Glance.HEIGHT)
    strip:Hide()
    BuildLadder()
    BuildClasses()
    BuildRaces()
    strip.clear = UI.Button(strip, 70)
    strip.clear:SetPoint("TOPRIGHT", 0, -28)
    strip.clear:SetText("Clear")
    strip.clear:SetScript("OnClick", function()
        wipe(filter)
        UI.Main:Refresh()
    end)
end

function Glance:SetShown(shown)
    if strip then strip:SetShown(shown) end
end
