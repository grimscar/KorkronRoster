local _, KR = ...

local UI, Style = KR.UI, KR.Style
local RaidPlans = KR.RaidPlans
local Windows = {}
UI.RaidWindows = Windows

local WIDTH, HEIGHT = 1000, 380
local MIN_WIDTH, MIN_HEIGHT = 760, 300
local CASCADE = 30

local windows = {}

local function Saved(id)
    local all = KR.db.settings.raidWindows
    all[id] = all[id] or {}
    return all[id]
end

local function Remember(win)
    local s = Saved(win.board.planId)
    s.left, s.top, s.width, s.height = win:GetLeft(), win:GetTop(), win:GetWidth(), win:GetHeight()
end

local function StopMoving(win)
    win:StopMovingOrSizing()
    Remember(win)
end

local function Build(i)
    local name = "KorkronRaidWindow" .. i
    local win = CreateFrame("Frame", name, UIParent)
    win:SetMovable(true)
    win:SetResizable(true)
    UI.SetResizeBounds(win, MIN_WIDTH, MIN_HEIGHT, UIParent:GetWidth(), UIParent:GetHeight())
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", StopMoving)
    win:SetFrameStrata("HIGH")
    win:Hide()
    tinsert(UISpecialFrames, name)
    UI.MakePopup(win)
    Style.Window(win, "")
    UI.SizeGrip(win, "BOTTOMRIGHT", Remember)

    win.board = UI.RaidPlanner.NewBoard(win, nil, name)
    win.board.pane:SetPoint("TOPLEFT", 14, Style.TOP)
    win.board.pane:SetPoint("BOTTOMRIGHT", -12, 22)
    windows[i] = win
    return win
end

local function OpenFor(id)
    for _, win in ipairs(windows) do
        if win:IsShown() and win.board.planId == id then return win end
    end
end

local function Unused()
    for _, win in ipairs(windows) do
        if not win:IsShown() then return win end
    end
    return Build(#windows + 1)
end

local function Place(win, s)
    win:ClearAllPoints()
    if s.left then
        win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", s.left, s.top)
    else
        local open = 0
        for _, other in ipairs(windows) do
            if other:IsShown() then open = open + 1 end
        end
        win:SetPoint("CENTER", UIParent, "CENTER", open * CASCADE, -open * CASCADE)
    end
    win:SetSize(s.width or WIDTH, s.height or HEIGHT)
end

local function Update(win)
    local id = win.board.planId
    local plan = RaidPlans.Get(id)
    if plan then
        win.title:SetText(plan.name)
        win.board:Refresh()
    else
        KR.db.settings.raidWindows[id] = nil
        win:Hide()
    end
end

function Windows:Open(plan)
    local win = OpenFor(plan.id)
    if win then
        win:Raise()
        return
    end
    win = Unused()
    local s = Saved(plan.id)
    if not s.filter then
        local f = KR.db.settings.raidFilter
        s.filter = { class = f.class, online = f.online, mains = f.mains }
    end
    win.board:ShowPlan(plan.id, s.filter)
    Place(win, s)
    win:Show()
    win.board:Layout()
    Update(win)
end

function Windows:Refresh()
    for _, win in ipairs(windows) do
        if win:IsShown() then Update(win) end
    end
end

KR:On("DATA_UPDATED", function()
    KR:Throttle("raidWindowsRefresh", 0.25, function() Windows:Refresh() end)
end)
