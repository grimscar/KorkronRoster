local _, KR = ...

local UI, Style = KR.UI, KR.Style
local Card = {}
UI.MemberCard = Card

local WIDTH = 360
local TOP = Style.TOP
local NO_MAIN = "No main (characters listed separately)"

local frame, member

local function Label(parent, template, x, y, width)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "KorkronRosterFontHighlightSmall")
    fs:SetPoint("TOPLEFT", x, y)
    if width then fs:SetWidth(width) end
    fs:SetJustifyH("LEFT")
    return fs
end

local function Header(parent, text, y)
    local fs = Label(parent, "KorkronRosterFontNormal", 16, y)
    fs:SetText(text)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("LEFT", fs, "RIGHT", 6, 0)
    line:SetPoint("RIGHT", parent, "RIGHT", -16, 0)
    line:SetColorTexture(1, 0.82, 0, 0.25)
    return fs
end

local function ChooseMain(value)
    KR.DB:SetMain(value or nil)
    KR.DB:SyncSelf()
    KR.Sync:SendProfile(false)
    if value then
        KR:Print("Your main in this guild is now |cffffd100%s|r. Your other characters show it once they log in.", value)
    else
        KR:Print("Main character cleared.")
    end
    KR:Fire("DATA_UPDATED")
end

local function ShowMainMenu(anchor)
    local current = KR.DB:GetMainSetting()
    local options = { { label = NO_MAIN, value = false, selected = current == nil } }
    for _, p in ipairs(KR.DB:GetMyCharacters()) do
        options[#options + 1] = {
            label = "|cff" .. KR.ClassColorHex(p.class) .. p.fullName .. "|r",
            value = p.fullName,
            selected = p.fullName == current,
        }
    end
    UI.ShowMenu(anchor, options, function(opt) ChooseMain(opt.value) end)
end

local function ProfLine(parent, y)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(WIDTH - 40, 18)
    btn:SetPoint("TOPLEFT", 20, y)
    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetSize(16, 16)
    btn.icon:SetPoint("LEFT")
    btn.text = btn:CreateFontString(nil, "OVERLAY", "KorkronRosterFontHighlightSmall")
    btn.text:SetPoint("LEFT", btn.icon, "RIGHT", 6, 0)
    btn.text:SetPoint("RIGHT")
    btn.text:SetJustifyH("LEFT")
    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 0.82, 0, 0.08)
    btn:SetScript("OnClick", function(self)
        if self.prof and member then UI.Inspector:Open(member, self.prof) end
    end)
    return btn
end

local function Build()
    frame = CreateFrame("Frame", "KorkronMemberCard", UIParent)
    frame:SetSize(WIDTH, 552)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetFrameStrata("DIALOG")
    frame:Hide()
    tinsert(UISpecialFrames, "KorkronMemberCard")
    UI.MakePopup(frame)
    Style.Window(frame, "Player Card")

    frame.classIcon = frame:CreateTexture(nil, "ARTWORK")
    frame.classIcon:SetSize(40, 40)
    frame.classIcon:SetPoint("TOPLEFT", 16, TOP - 2)
    frame.classIcon:SetTexture(KR.CLASS_ICON_TEXTURE)

    frame.name = Label(frame, "KorkronRosterFontNormalLarge", 64, TOP - 2, WIDTH - 80)
    frame.info = Label(frame, "KorkronRosterFontHighlightSmall", 64, TOP - 22, WIDTH - 180)
    frame.rank = Label(frame, "KorkronRosterFontHighlightSmall", 64, TOP - 36, WIDTH - 180)
    frame.status = Label(frame, "KorkronRosterFontHighlightSmall", 64, TOP - 50, WIDTH - 80)
    for _, fs in ipairs({ frame.name, frame.info, frame.rank, frame.status }) do
        fs:SetWordWrap(false)
    end


    frame.setRank = UI.Button(frame, 90, 20)
    frame.setRank:SetPoint("TOPRIGHT", -16, TOP - 24)
    frame.setRank:SetText("Set Rank")
    frame.setRank:SetScript("OnClick", function(self) UI.ShowRankMenu(self, member) end)
    frame.setRank:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Set rank")
        GameTooltip:AddLine("Move them to another guild rank. You can pick any rank below your own.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    frame.setRank:SetScript("OnLeave", function() GameTooltip:Hide() end)

    Header(frame, "Main & Alts", TOP - 74)
    frame.family = Label(frame, "KorkronRosterFontHighlightSmall", 20, TOP - 94, WIDTH - 40)
    frame.family:SetWordWrap(true)

    frame.mainLabel = Label(frame, "KorkronRosterFontNormalSmall", 20, TOP - 124)
    local picker = UI.Button(frame, 230)
    picker:SetPoint("LEFT", frame.mainLabel, "RIGHT", 8, 0)
    picker:SetScript("OnClick", function(self)
        if self.mode == "own" then
            ShowMainMenu(self)
        elseif self.mode == "officer" then
            UI.MainPicker:Open(member)
        end
    end)
    picker:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Main character")
        if self.mode == "own" then
            GameTooltip:AddLine("Pick which of your characters is your main. Your other characters in this guild then show up as \"Alt (Main)\" for everyone.", 1, 1, 1, true)
            GameTooltip:AddLine("Only characters you have logged into with Kor'kron Roster are listed.", 0.7, 0.7, 0.7, true)
        elseif self.mode == "officer" then
            GameTooltip:AddLine("Pick which character this one is an alt of, or this character itself if it's the main. Everyone with Kor'kron Roster sees it, so you can link players who don't run the addon.", 1, 1, 1, true)
            GameTooltip:AddLine("If the player picks a main themselves, their own pick counts.", 0.7, 0.7, 0.7, true)
        else
            GameTooltip:AddLine("They picked their main in Kor'kron Roster themselves, so their own pick counts.", 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    picker:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.picker = picker

    frame.viewMain = UI.Button(frame, 110)
    frame.viewMain:SetPoint("TOPRIGHT", -16, TOP - 118)
    frame.viewMain:SetText("View Main")
    frame.viewMain:SetScript("OnClick", function()
        local main = member and KR.DB:MainOf(member)
        local m = main and KR.DB:GetMember(main)
        if m then Card:Open(m) end
    end)

    Header(frame, "Professions", TOP - 156)
    frame.profs = {}
    for i = 1, 5 do frame.profs[i] = ProfLine(frame, TOP - 174 - (i - 1) * 19) end

    Header(frame, "PvP", TOP - 276)
    frame.pvp = Label(frame, "KorkronRosterFontHighlightSmall", 20, TOP - 294, WIDTH - 40)
    frame.pvp:SetSpacing(2)
    frame.pvpCard = UI.Button(frame, 80, 18)
    frame.pvpCard:SetPoint("TOPRIGHT", -16, TOP - 272)
    frame.pvpCard:SetText("PvP Card")
    frame.pvpCard:SetScript("OnClick", function() UI.PvPCard:Open(member) end)

    Header(frame, "Raids", TOP - 336)
    frame.raids = Label(frame, "KorkronRosterFontHighlightSmall", 20, TOP - 354, WIDTH - 40)
    frame.raids:SetSpacing(2)
    frame.raiderCard = UI.Button(frame, 90, 18)
    frame.raiderCard:SetPoint("TOPRIGHT", -16, TOP - 332)
    frame.raiderCard:SetText("Raider Card")
    frame.raiderCard:SetScript("OnClick", function() UI.RaiderCard:Open(member) end)

    Header(frame, "Notes", TOP - 396)
    frame.notes = Label(frame, "KorkronRosterFontHighlightSmall", 20, TOP - 414, WIDTH - 40)
    frame.notes:SetWordWrap(true)
    frame.notes:SetSpacing(2)

    frame.footer = frame:CreateFontString(nil, "OVERLAY", "KorkronRosterFontDisableSmall")
    frame.footer:SetPoint("BOTTOMLEFT", 16, 14)

    frame.whisper = UI.Button(frame, 90)
    frame.whisper:SetPoint("BOTTOMRIGHT", -12, 10)
    frame.whisper:SetText("Whisper")
    frame.whisper:SetScript("OnClick", function() UI.Whisper(member) end)

    frame:SetScript("OnHide", function()
        UI.HideMenu()
        UI.MainPicker:Hide()
    end)
end

local function ShowPicker(m, main)
    local picker = frame.picker
    if KR.DB:IsMyCharacter(m.name) then
        picker.mode = "own"
        frame.mainLabel:SetText("Your main:")
        picker:SetWidth(230)
        picker:SetText(KR.DB:GetMainSetting() or "Choose...")
    elseif KR.Links.CanSet(m) then
        picker.mode = m.main and "theirs" or "officer"
        frame.mainLabel:SetText("Main:")
        picker:SetWidth(150)
        picker:SetText(main or "Choose...")
    else
        picker.mode = nil
    end
    picker:SetEnabled(picker.mode ~= "theirs")
    frame.mainLabel:SetShown(picker.mode ~= nil)
    picker:SetShown(picker.mode ~= nil)
end

local function BGs(s)
    return s and string.format(", BGs %d won, %d lost", s.won or 0, (s.played or 0) - (s.won or 0)) or ""
end

local function PvPText(p)
    local PvP = KR.PvP
    local rank = PvP.RankName(p.rankNum)
    local first = (not p.known and "|cff9d9d9dNo rank shared yet|r")
        or (rank and string.format("|A:%s:14:14|a |cffffd100%s|r (Rank %d)", PvP.RankIcon(p.rankNum), rank, p.rankNum)) or "Unranked"
    local progress = PvP.ProgressText(p)
    if progress then first = first .. "   " .. progress end
    local week = string.format("This week |cffffd100%d|r points, |cffffffff%d|r HKs%s", p.weekPoints, p.weekHK, BGs(p.statsWeek))
    if PvP.Capped(p) then week = week .. "  |cff40ff40(capped)|r" end
    return string.format("%s\n%s\nToday |cff66ff66%d|r HKs, lifetime |cffff8040%d|r HKs%s",
        first, week, p.todayHK, p.lifetimeHK, BGs(p.stats))
end

function Card:Refresh()
    if not frame or not frame:IsShown() or not member then return end
    local m = member

    local coords = KR.CLASS_ICON_TCOORDS[m.class]
    if coords then
        frame.classIcon:SetTexCoord(unpack(coords))
        frame.classIcon:Show()
    else
        frame.classIcon:Hide()
    end
    frame.classIcon:SetDesaturated(not m.online)
    frame.name:SetText(UI.ColoredName(m))
    frame.info:SetText(string.format("Level %s %s", m.level or "?", UI.ClassName(m.class)))
    frame.rank:SetText("|cffffd100" .. (m.guildRank or "") .. "|r")
    frame.setRank:SetShown(KR.Ranks.CanEdit(m))
    frame.status:SetText(UI.OnlineText(m))

    local main, by = KR.DB:MainOf(m)
    local markedBy = KR.DB:MarkedMainBy(m)
    local alts = KR.DB:GetAlts(main or m.name)
    local lines = {}
    if main then
        lines[#lines + 1] = "Alt of |cffffd100" .. main .. "|r" .. (by and (" |cff9d9d9d(set by " .. by .. ")|r") or "")
        local others = {}
        for _, alt in ipairs(alts) do
            if alt.name ~= m.name then others[#others + 1] = UI.ColoredName(alt) end
        end
        if #others > 0 then lines[#lines + 1] = "Other alts: " .. table.concat(others, ", ") end
    elseif #alts > 0 or markedBy then
        local names = {}
        for i, alt in ipairs(alts) do names[i] = UI.ColoredName(alt) end
        lines[#lines + 1] = "Main character" .. (markedBy and (" |cff9d9d9d(set by " .. markedBy .. ")|r") or "")
        lines[#lines + 1] = #names > 0 and ("Alts: " .. table.concat(names, ", ")) or "|cff9d9d9dNo alts linked.|r"
    else
        lines[#lines + 1] = "|cff9d9d9dNo alts linked.|r"
    end
    frame.family:SetText(table.concat(lines, "\n"))

    ShowPicker(m, main or (markedBy and m.name))
    frame.viewMain:SetShown(not KR.DB:IsMyCharacter(m.name) and main ~= nil and KR.DB:GetMember(main) ~= nil)

    local shown = 0
    for _, slot in ipairs(KR.PROF_SLOTS) do
        local p = m[slot]
        if p and (p.rank or 0) > 0 and p.name ~= "-" then
            shown = shown + 1
            local line = frame.profs[shown]
            local data = m.recipes and m.recipes[p.name]
            line.prof = p.name
            line.icon:SetTexture(KR.ProfIcon(p.name))
            line.text:SetText(string.format("%s |cffaaaaaa%d/%d|r%s", p.name, p.rank, p.max or 0,
                data and ("  |cff66bbff" .. data.count .. " recipes|r") or ""))
            line:Show()
        end
    end
    for i = shown + 1, #frame.profs do frame.profs[i]:Hide() end
    if shown == 0 then
        frame.profs[1].prof = nil
        frame.profs[1].icon:SetTexture(nil)
        frame.profs[1].text:SetText("|cff9d9d9dNo professions known.|r")
        frame.profs[1]:Show()
    end

    frame.pvp:SetText(PvPText(KR.PvP.Current(m.pvp)))
    frame.raids:SetText(UI.RaiderCard.Summary(m))

    local notes = {}
    if m.note and m.note ~= "" then notes[#notes + 1] = "Public: |cffffffff" .. m.note .. "|r" end
    if m.officerNote and m.officerNote ~= "" then notes[#notes + 1] = "Officer: |cffff8040" .. m.officerNote .. "|r" end
    frame.notes:SetText(#notes > 0 and table.concat(notes, "\n") or "|cff9d9d9dNo notes.|r")

    frame.footer:SetText(m.version and ("Kor'kron Roster " .. m.version .. ", synced " .. KR.FormatAgo(m.lastSync)) or "Not running Kor'kron Roster")
    frame.whisper:SetShown(not KR.IsMe(m.name))
end

function Card:Open(m)
    if not m then return end
    if not frame then Build() end
    member = m
    UI.HideMenu()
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
        KR:Throttle("cardRefresh", 0.5, function() Card:Refresh() end)
    end
end)
