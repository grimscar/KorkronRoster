local _, KR = ...

local UI, Style = KR.UI, KR.Style
local GroupFinder = KR.GroupFinder
local Form = {}
UI.GroupFinder = Form

local frame

local function Label(parent, font, text, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetText(text)
    return fs
end

local function Choice()
    return KR.db.settings.groupListing
end

local function HoursText(hours)
    return hours == 1 and "1 hour" or (hours .. " hours")
end

local function Update()
    local c = Choice()
    frame.what:SetText(GroupFinder.Activity(c.what).label)
    frame.hours:SetText(HoursText(c.hours))
    for _, r in ipairs(GroupFinder.ROLES) do frame.roles[r.key]:SetChecked(string.find(c.roles, r.key, 1, true) ~= nil) end
    frame.submit:SetEnabled(c.roles ~= "")
end

local function PickRole(key, on)
    local c = Choice()
    c.roles = GroupFinder.Roles(on and (c.roles .. key) or (string.gsub(c.roles, key, "")))
    Update()
end

local function Submit()
    local c = Choice()
    c.note = frame.note:GetText()
    if GroupFinder.List(c.what, c.roles, c.note, c.hours) then
        frame:Hide()
        UI.Main:Show("GROUP")
    end
end

local function Build()
    frame = CreateFrame("Frame", "KorkronGroupFinderForm", UIParent)
    frame:SetSize(380, 236)
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetFrameStrata("DIALOG")
    frame:Hide()
    tinsert(UISpecialFrames, "KorkronGroupFinderForm")
    UI.MakePopup(frame)
    Style.Window(frame, "|cffc41f3bKor'kron|r - List me")

    local top = Style.TOP - 8
    Label(frame, "KorkronRosterFontNormalSmall", "Looking for:", 18, top - 4)
    frame.what = UI.Button(frame, 140)
    frame.what:SetPoint("TOPLEFT", 110, top)
    frame.what:SetScript("OnClick", function(self)
        local options = {}
        for _, a in ipairs(GroupFinder.ACTIVITIES) do options[#options + 1] = { label = a.label, key = a.key, selected = Choice().what == a.key } end
        UI.ShowMenu(self, options, function(opt)
            Choice().what = opt.key
            Update()
        end)
    end)

    Label(frame, "KorkronRosterFontNormalSmall", "Roles:", 18, top - 38)
    frame.roles = {}
    for i, r in ipairs(GroupFinder.ROLES) do
        local box = UI.CheckButton(frame)
        box:SetPoint("TOPLEFT", 106 + (i - 1) * 86, top - 32)
        box.label = box:CreateFontString(nil, "OVERLAY", "KorkronRosterFontHighlightSmall")
        box.label:SetPoint("LEFT", box, "RIGHT", 2, 0)
        box.label:SetText(r.label)
        box:SetScript("OnClick", function(self) PickRole(r.key, self:GetChecked()) end)
        frame.roles[r.key] = box
    end

    Label(frame, "KorkronRosterFontNormalSmall", "Note:", 18, top - 72)
    frame.note = UI.EditBox(frame, 240, "KorkronGroupFinderNote")
    frame.note:SetPoint("TOPLEFT", 110, top - 68)
    frame.note:SetMaxLetters(GroupFinder.MAX_NOTE)
    frame.note:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    frame.note:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    Label(frame, "KorkronRosterFontNormalSmall", "For:", 18, top - 106)
    frame.hours = UI.Button(frame, 100)
    frame.hours:SetPoint("TOPLEFT", 110, top - 102)
    frame.hours:SetScript("OnClick", function(self)
        local options = {}
        for _, h in ipairs(GroupFinder.HOURS) do options[#options + 1] = { label = HoursText(h), hours = h, selected = Choice().hours == h } end
        UI.ShowMenu(self, options, function(opt)
            Choice().hours = opt.hours
            Update()
        end)
    end)

    local hint = frame:CreateFontString(nil, "OVERLAY", "KorkronRosterFontDisableSmall")
    hint:SetPoint("BOTTOMLEFT", 18, 16)
    hint:SetPoint("RIGHT", -136, 0)
    hint:SetJustifyH("LEFT")
    hint:SetText("Guildmates running Kor'kron Roster see you on their Group Finder tab until the time is up or you log out.")

    frame.submit = UI.Button(frame, 110)
    Style.SetButtonKind(frame.submit, true)
    frame.submit:SetPoint("BOTTOMRIGHT", -14, 12)
    frame.submit:SetText("List me")
    frame.submit:SetScript("OnClick", function() KR.Safe(Submit) end)
    frame:SetScript("OnHide", function() UI.HideMenu() end)
end

function Form:Open()
    if not frame then Build() end
    frame.note:SetText(Choice().note or "")
    Update()
    frame:Show()
    frame:Raise()
end
