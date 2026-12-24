local _, KR = ...

local UI, Style = KR.UI, KR.Style
local Mine, Data = KR.MyConsumables, KR.ConsumableData
local Cells = UI.BankConsumables
local Window = {}
UI.MyConsumables = Window

local WIDTH, HEIGHT = 1060, 480
local ROW = 20
local MAX_COLUMNS = 9
local FILTER_Y = Style.TOP - 28
local HEAD_Y = Style.TOP - 56
local CHECK = "Interface\\Buttons\\UI-CheckBox-Check"

local frame, list, current, shown
local headers, viewButtons = {}, {}
local filter = { view = "list", search = "" }

local nameOf, classes, seenClass = {}, {}, {}
for _, c in ipairs(Data.consumables) do nameOf[c.id] = c.name end
for _, spec in ipairs(Data.specs) do
    if not seenClass[spec.class] then
        seenClass[spec.class] = true
        classes[#classes + 1] = spec.class
    end
end

local function Lower(s)
    return string.lower(s or "")
end

local function Beige(text)
    return "|cffcfc5b4" .. text .. "|r"
end

local function Tip(owner, title, text)
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    GameTooltip:AddLine(title)
    GameTooltip:AddLine(text, 1, 1, 1, true)
    GameTooltip:Show()
end

local function HideTip()
    GameTooltip:Hide()
end

local function Refresh()
    KR:Throttle("myConsumablesRefresh", 0.25, function() Window:Refresh() end)
end

local function SpecName(spec)
    return spec.name .. " " .. UI.ClassName(spec.class)
end

local function GuideLines(r)
    local spec = Mine.Spec(shown)
    local line = spec and Mine.Line(spec, r.item)
    if not line then return end
    if line.why then GameTooltip:AddLine(SpecName(spec) .. " guide: " .. line.why, 1, 0.82, 0, true) end
    local listed, others = {}, {}
    for _, id in ipairs(line.items) do
        if id ~= r.item then
            local names = (shown.wants[id] and not line.why) and listed or others
            names[#names + 1] = nameOf[id]
        end
    end
    if #listed > 0 then GameTooltip:AddLine("Doesn't stack with: " .. table.concat(listed, ", "), 1, 0.82, 0, true) end
    if #others > 0 then GameTooltip:AddLine("Or instead: " .. table.concat(others, ", "), 1, 0.82, 0, true) end
end

local function NameText(r)
    local text, icon = Cells.NameText(r)
    if r.fallback then text = text .. " |cffe09a40(fallback)|r" end
    return text, icon
end

local function ConsumableTip(cell, r)
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:SetItemByID(r.item)
    GameTooltip:AddLine(" ")
    if r.c.uses then GameTooltip:AddLine("Used by: " .. r.c.uses, 1, 0.82, 0, true) end
    GuideLines(r)
    GameTooltip:AddLine("Shift-click to link in chat", 0, 1, 0)
    GameTooltip:Show()
end

local function HaveTip(cell)
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Have")
    GameTooltip:AddLine("In this character's bags and bank.", 1, 1, 1, true)
    GameTooltip:Show()
end

local function WantText(r)
    if not r.want then return "|cff606060-|r" end
    if r.want == 0 then return "|cff9d9d9dset|r" end
    return "|cffffd100" .. r.want .. "|r"
end

local function WantTip(cell)
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Want")
    GameTooltip:AddLine("How many you want on hand. Short and the Gather list count from it.", 1, 1, 1, true)
    GameTooltip:AddLine("Click to set it", 0, 1, 0)
    GameTooltip:Show()
end

local function WantClick(r)
    StaticPopup_Show("KORKRON_MY_CONSUMABLE_WANT", r.name, nil, { list = shown, id = r.item })
end

local function SaveWant(popup, data)
    local box = Cells.EditBoxOf(popup)
    local text = strtrim(box and box:GetText() or "")
    if Mine.SetWant(data.list, data.id, text == "" and 0 or text) then Window:Refresh() end
end

StaticPopupDialogs["KORKRON_MY_CONSUMABLE_WANT"] = {
    text = "How many %s do you want on hand?",
    button1 = OKAY,
    button2 = CANCEL,
    hasEditBox = true,
    OnShow = function(self, data)
        data = data or self.data
        local box = Cells.EditBoxOf(self)
        local n = data.list.wants[data.id] or 0
        box:SetText(n > 0 and tostring(n) or "")
        box:HighlightText()
    end,
    OnAccept = function(self, data) KR.Safe(SaveWant, self, data) end,
    EditBoxOnEnterPressed = function(box, data)
        local popup = box:GetParent()
        KR.Safe(SaveWant, popup, data)
        popup:Hide()
    end,
    EditBoxOnEscapePressed = function(box) box:GetParent():Hide() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

local function OnListText(r)
    if r.want then return nil, CHECK end
    return "|cff40ff40Add|r"
end

local function OnListTip(cell, r)
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:AddLine(r.want and "On this list. Click to take it off." or "Click to put it on this list.", 1, 1, 1)
    GameTooltip:Show()
end

local function OnListClick(r)
    if r.want then Mine.Remove(shown, r.item) else Mine.SetWant(shown, r.item, 0) end
    Window:Refresh()
end

local NAME = { title = "Consumable", width = 250, text = NameText, tip = ConsumableTip, click = Cells.ItemClick }
local WANT = { title = "Want", width = 56, align = "CENTER", text = WantText, tip = WantTip, click = WantClick }
local HAVE = { title = "Have", width = 56, align = "CENTER", text = function(r) return Cells.Number(r.p.have) end,
    tip = HaveTip }
local MADE_BY = { title = "Made by", width = 160, text = function(r) return Beige(r.c.by) end }

local VIEWS = {
    {
        key = "list", label = "My list", width = 70,
        tip = "The consumables on this list: how many you want, have and are short of, what one costs to buy or "
            .. "craft (the cheaper in green), and how they're made.",
        columns = {
            NAME, WANT, HAVE,
            { title = "Short", width = 56, align = "CENTER", text = function(r) return Cells.Number(r.p.short, "|cffe0604f") end },
            { title = "Crafts", width = 56, align = "CENTER", tip = Cells.CraftsTip,
                text = function(r) return r.c.makes and Cells.Number(r.p.crafts) or "" end },
            { title = "Buy", width = 80, align = "CENTER", text = Cells.BuyText, tip = Cells.BuyTip },
            { title = "Craft", width = 80, align = "CENTER", text = Cells.CraftText, tip = Cells.CraftTip },
            MADE_BY,
            { title = "Guild crafters", width = 200, text = Cells.CraftersText, tip = Cells.CraftersTip },
        },
    },
    {
        key = "add", label = "Add consumables", width = 120,
        tip = "Every raid consumable. Put one on this list, or take it off, with the first column.",
        columns = {
            { title = "", width = 40, align = "CENTER", text = OnListText, tip = OnListTip, click = OnListClick },
            NAME,
            { title = "Category", width = 120, text = function(r) return Beige(Data.categories[r.c.cat]) end },
            WANT, HAVE, MADE_BY,
        },
    },
    {
        key = "gather", label = "Gather list", width = 86,
        tip = "The raw materials to gather or buy for what this list is short of, with what buying them costs, then the "
            .. "parts to craft first. Click a part's Where from to buy it ready-made instead.",
        columns = {
            { title = "Material or part", width = 220, text = Cells.NameText, click = Cells.ItemClick,
                tip = function(cell, r) UI.ItemTooltip(cell, { itemID = r.item }) end },
            { title = "Where from", width = 190, text = function(r) return Beige(r.what) end, tip = Cells.WhereTip,
                click = Cells.WhereClick },
            { title = "Needed", width = 64, align = "CENTER", text = function(r) return Cells.Number(r.p.need) end },
            { title = "Have", width = 56, align = "CENTER", text = function(r) return Cells.Number(r.p.have) end, tip = HaveTip },
            { title = "Still needed", width = 84, align = "CENTER",
                text = function(r) return Cells.Number(r.p.short, "|cffe0604f") end },
            { title = "Price", width = 80, align = "CENTER", text = Cells.UnitPriceText, tip = Cells.UnitPriceTip },
            { title = "Cost", width = 84, align = "CENTER", text = Cells.CostText },
            { title = "Crafts", width = 56, align = "CENTER", text = function(r) return r.part and Cells.Number(r.p.crafts) or "" end },
            { title = "Guild crafters", width = 160, text = function(r) return r.part and Cells.CraftersText(r) or "" end,
                tip = Cells.CraftersTip },
        },
    },
}

local function ViewOf(key)
    for _, v in ipairs(VIEWS) do
        if v.key == key then return v end
    end
end

local function ConsumableRows(plan)
    local rows, adding = {}, filter.view == "add"
    for _, c in ipairs(Data.consumables) do
        local want = shown.wants[c.id]
        if (adding or want) and (not adding or not filter.cat or filter.cat == c.cat)
            and (filter.search == "" or string.find(Lower(c.name), filter.search, 1, true)) then
            rows[#rows + 1] = Cells.Priced({ item = c.id, name = c.name, c = c, p = plan.consumables[c.id], want = want,
                fallback = Mine.IsFallback(shown, c.id) })
        end
    end
    return rows
end

local function EmptyText(plan)
    if not shown then return "No lists yet. Press New to start one: empty, or from a spec's guide." end
    if filter.search ~= "" or (current.key == "add" and filter.cat) then return "Nothing matches." end
    if current.key == "list" then return "Nothing on this list yet. Put consumables on it from Add consumables." end
    local wanted, short = false, false
    for id, n in pairs(shown.wants) do
        local p = plan.consumables[id]
        if n > 0 then wanted = true end
        if p and p.short > 0 then short = true end
    end
    if not wanted then return "Nothing to gather yet. Set how many you want of each consumable on My list." end
    if short then return "Nothing to gather: what's short isn't made from materials (see My list)." end
    return "Nothing to gather: this character has everything on this list."
end

local function StatusText(plan)
    if current.key == "gather" then return Cells.GatherSummary(plan) end
    local on, unset, short = 0, 0, 0
    for id, n in pairs(shown.wants) do
        local p = plan.consumables[id]
        on = on + 1
        if n == 0 then unset = unset + 1 end
        if p and p.short > 0 then short = short + 1 end
    end
    local text = string.format("%d on this list, %d short", on, short)
    if unset > 0 then text = text .. string.format(", %d without a number yet", unset) end
    return text .. Cells.ShortCosts(plan) .. "  |  Have counts this character's bags and bank"
end

local function Select(l)
    shown = l
    Mine.Show(l)
    list:ScrollToTop()
    Window:Refresh()
end

local function ShowView(key)
    filter.view = key
    list:ScrollToTop()
    Window:Refresh()
end

local function StartRename()
    if not shown then return end
    frame.listBtn:Hide()
    frame.nameBox:SetText(shown.name)
    frame.nameBox:Show()
    frame.nameBox:SetFocus()
    frame.nameBox:HighlightText()
end

local function EndRename()
    frame.nameBox:Hide()
    frame.listBtn:Show()
end

local function RenameTo(name)
    if shown and Mine.Rename(shown, name) then Window:Refresh() end
end

local function NewList(spec)
    filter.view = spec and "list" or "add"
    Select(Mine.Create(spec and SpecName(spec) or ("List " .. (#Mine.List() + 1)), spec))
    if not spec then StartRename() end
end

local function ShowSpecMenu(anchor, class)
    local options = {}
    for _, spec in ipairs(Data.specs) do
        if spec.class == class then options[#options + 1] = { label = spec.name, spec = spec } end
    end
    UI.ShowMenu(anchor, options, function(opt) NewList(opt.spec) end)
end

local function ShowNewMenu(anchor)
    local options = { { label = "Empty list" }, { header = "From a spec's guide" } }
    for _, class in ipairs(classes) do
        options[#options + 1] = { label = "|cff" .. KR.ClassColorHex(class) .. UI.ClassName(class) .. "|r", class = class }
    end
    UI.ShowMenu(anchor, options, function(opt)
        if opt.class then ShowSpecMenu(anchor, opt.class) else NewList() end
    end)
end

local function ShowListMenu(anchor)
    local options = {}
    for _, l in ipairs(Mine.List()) do options[#options + 1] = { label = l.name, id = l.id, selected = l == shown } end
    if #options == 0 then options[1] = { header = "No lists yet" } end
    UI.ShowMenu(anchor, options, function(opt) Select(Mine.Get(opt.id)) end, 220)
end

local function ShowCategoryMenu(anchor)
    local options = { { label = "All categories", selected = filter.cat == nil } }
    for i, name in ipairs(Data.categories) do options[#options + 1] = { label = name, cat = i, selected = filter.cat == i } end
    UI.ShowMenu(anchor, options, function(opt)
        filter.cat = opt.cat
        list:ScrollToTop()
        Window:Refresh()
    end)
end

local function CopyList()
    if shown then Select(Mine.Copy(shown)) end
end

local function DeleteList(l)
    Mine.Delete(l)
    Select(l == shown and Mine.List()[1] or shown)
end

StaticPopupDialogs["KORKRON_MY_CONSUMABLES_DELETE"] = {
    text = "Delete your list %s?",
    button1 = YES,
    button2 = NO,
    OnAccept = function(_, data) KR.Safe(DeleteList, data) end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

local function AskDelete()
    if shown then StaticPopup_Show("KORKRON_MY_CONSUMABLES_DELETE", shown.name, nil, shown) end
end

local EDIT_BUTTONS = {
    { text = "New", width = 56, fn = ShowNewMenu,
        tip = "Start a new list: empty, or from a spec's guide with one of each kind of consumable it names, so none "
            .. "replaces another. Then set how many you want of each." },
    { text = "Copy", width = 56, fn = CopyList, tip = "Make a new list from this one, for example Fury from Protection." },
    { text = "Rename", width = 66, fn = StartRename, tip = "Type a new name, then press Enter." },
    { text = "Delete", width = 62, fn = AskDelete, tip = "Delete this list. Asks first." },
}

local function BuildBar()
    local listBtn = UI.Button(frame, 220)
    listBtn:SetPoint("TOPLEFT", 14, Style.TOP)
    listBtn:SetScript("OnClick", function(self) KR.Safe(ShowListMenu, self) end)
    listBtn:SetScript("OnEnter", function(self)
        Tip(self, "Your lists", "Pick which list to show. Each of your characters opens on the list it used last.")
    end)
    listBtn:SetScript("OnLeave", HideTip)
    frame.listBtn = listBtn

    local nameBox = UI.EditBox(frame, 220, "KorkronMyConsumablesName")
    nameBox:SetPoint("TOPLEFT", 14, Style.TOP - 1)
    nameBox:SetMaxLetters(Mine.MAX_NAME)
    nameBox:Hide()
    nameBox:SetScript("OnEnterPressed", function(self)
        KR.Safe(RenameTo, self:GetText())
        EndRename()
    end)
    nameBox:SetScript("OnEscapePressed", EndRename)
    nameBox:SetScript("OnEditFocusLost", EndRename)
    frame.nameBox = nameBox

    local prev = listBtn
    for _, b in ipairs(EDIT_BUTTONS) do
        local btn = UI.Button(frame, b.width)
        btn:SetPoint("LEFT", prev, "RIGHT", 4, 0)
        btn:SetText(b.text)
        btn:SetScript("OnClick", function(self) KR.Safe(b.fn, self) end)
        btn:SetScript("OnEnter", function(self) Tip(self, b.text, b.tip) end)
        btn:SetScript("OnLeave", HideTip)
        prev = btn
    end
    for i, v in ipairs(VIEWS) do
        local btn = UI.Button(frame, v.width)
        btn:SetPoint("LEFT", prev, "RIGHT", i == 1 and 24 or 4, 0)
        btn:SetText(v.label)
        btn.view = v.key
        btn:SetScript("OnClick", function() KR.Safe(ShowView, v.key) end)
        btn:SetScript("OnEnter", function(self) Tip(self, v.label, v.tip) end)
        btn:SetScript("OnLeave", HideTip)
        viewButtons[#viewButtons + 1] = btn
        prev = btn
    end
end

local function BuildFilters()
    local search = UI.EditBox(frame, 150, "KorkronMyConsumablesSearch")
    search:SetPoint("TOPLEFT", 16, FILTER_Y)
    search.placeholder = search:CreateFontString(nil, "OVERLAY", "KorkronRosterFontDisableSmall")
    search.placeholder:SetPoint("LEFT", 6, 0)
    search.placeholder:SetText("Item")
    search:HookScript("OnEditFocusGained", function(self) self.placeholder:Hide() end)
    search:HookScript("OnEditFocusLost", function(self) self.placeholder:SetShown(self:GetText() == "") end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    search:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
    search:SetScript("OnTextChanged", function(self)
        filter.search = Lower(strtrim(self:GetText() or ""))
        self.placeholder:SetShown(self:GetText() == "" and not self:HasFocus())
        list:ScrollToTop()
        Refresh()
    end)

    local cat = UI.Button(frame, 150)
    cat:SetPoint("LEFT", search, "RIGHT", 8, 0)
    cat:SetScript("OnClick", function(self) KR.Safe(ShowCategoryMenu, self) end)
    frame.cat = cat
end

local function CellEnter(cell)
    cell:GetParent().highlight:Show()
    if cell.col and cell.col.tip and cell.item then KR.Safe(cell.col.tip, cell, cell.item) end
end

local function CellLeave(cell)
    cell:GetParent().highlight:Hide()
    GameTooltip:Hide()
end

local function CellClick(cell, button)
    if button ~= "RightButton" and cell.col and cell.col.click and cell.item then KR.Safe(cell.col.click, cell.item) end
end

local function CreateRow(parent)
    local row = CreateFrame("Frame", nil, parent)
    row.highlight = row:CreateTexture(nil, "BORDER")
    row.highlight:SetAllPoints()
    row.highlight:SetColorTexture(1, 0.82, 0, 0.08)
    row.highlight:Hide()
    row.cells = {}
    for i = 1, MAX_COLUMNS do
        local cell = UI.CreateCell(row, ROW)
        cell:SetScript("OnEnter", CellEnter)
        cell:SetScript("OnLeave", CellLeave)
        cell:SetScript("OnClick", CellClick)
        row.cells[i] = cell
    end
    return row
end

local function UpdateRow(row, item)
    if row.layout ~= current.key then
        local x = 0
        for i, cell in ipairs(row.cells) do
            local col = current.columns[i]
            cell:ClearAllPoints()
            if col then
                cell:SetPoint("LEFT", row, "LEFT", x, 0)
                cell:SetWidth(col.width)
                cell:Show()
                x = x + col.width + 2
            else
                cell:Hide()
            end
        end
        row.layout = current.key
    end
    for i, col in ipairs(current.columns) do
        local cell = row.cells[i]
        cell.col, cell.item = col, item
        local text, icon = col.text(item)
        UI.SetCell(cell, col.align or "LEFT", text, icon)
    end
end

local function BuildTable()
    local C = Style.COLOR
    for i = 1, MAX_COLUMNS do
        local hdr = CreateFrame("Frame", nil, frame)
        hdr:SetHeight(20)
        local bg = hdr:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(C.button[1], C.button[2], C.button[3], 0.9)
        local line = hdr:CreateTexture(nil, "BORDER")
        line:SetPoint("BOTTOMLEFT")
        line:SetPoint("BOTTOMRIGHT")
        line:SetHeight(1)
        line:SetColorTexture(C.iron[1], C.iron[2], C.iron[3], 1)
        hdr.text = hdr:CreateFontString(nil, "OVERLAY", "KorkronRosterFontNormalSmall")
        hdr.text:SetPoint("LEFT", 4, 0)
        hdr.text:SetPoint("RIGHT", -4, 0)
        headers[i] = hdr
    end

    list = UI.CreateList(frame, "KorkronMyConsumablesList", ROW, CreateRow, UpdateRow)
    list:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, HEAD_Y - 22)
    list:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 30)

    frame.empty = list:CreateFontString(nil, "OVERLAY", "KorkronRosterFontDisable")
    frame.empty:SetPoint("CENTER", list, "CENTER", 0, 0)
    frame.empty:SetWidth(520)
end

local function Build()
    frame = CreateFrame("Frame", "KorkronMyConsumables", UIParent)
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:SetResizable(true)
    UI.SetResizeBounds(frame, WIDTH, 300, WIDTH, 1000)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetFrameStrata("HIGH")
    frame:Hide()
    tinsert(UISpecialFrames, "KorkronMyConsumables")
    UI.MakePopup(frame)
    Style.Window(frame, "My Consumables")

    BuildBar()
    BuildFilters()
    BuildTable()
    frame.status = frame:CreateFontString(nil, "OVERLAY", "KorkronRosterFontHighlightSmall")
    frame.status:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 16, 11)
    frame.status:SetPoint("RIGHT", frame, "RIGHT", -28, 0)
    frame.status:SetJustifyH("LEFT")
    frame.status:SetWordWrap(false)
    UI.SizeGrip(frame, "BOTTOM")
end

local function UpdateBar()
    frame.listBtn:SetText(shown and shown.name or "No lists yet")
    for _, btn in ipairs(viewButtons) do Style.SetButtonKind(btn, btn.view == current.key) end
    frame.cat:SetShown(current.key == "add")
    frame.cat:SetText(filter.cat and Data.categories[filter.cat] or "All categories")
end

local function UpdateHeaders()
    local x = 14
    for i, hdr in ipairs(headers) do
        local col = current.columns[i]
        hdr:SetShown(col ~= nil)
        if col then
            hdr:ClearAllPoints()
            hdr:SetPoint("TOPLEFT", frame, "TOPLEFT", x, HEAD_Y)
            hdr:SetWidth(col.width)
            hdr.text:SetJustifyH(col.align or "LEFT")
            hdr.text:SetText("|cffffd100" .. col.title .. "|r")
            x = x + col.width + 2
        end
    end
end

function Window:Refresh()
    if not (frame and frame:IsShown()) then return end
    current = ViewOf(filter.view)
    local plan = shown and Mine.Plan(shown)
    local rows = {}
    if plan then rows = current.key == "gather" and Cells.GatherRows(plan, filter.search) or ConsumableRows(plan) end
    UpdateBar()
    UpdateHeaders()
    list:SetItems(rows)
    frame.empty:SetShown(#rows == 0)
    frame.empty:SetText(EmptyText(plan))
    frame.status:SetText(plan and StatusText(plan) or "")
end

function Window:Toggle()
    if frame and frame:IsShown() then
        frame:Hide()
        return
    end
    if not frame then Build() end
    shown = Mine.Shown()
    frame:Show()
    self:Refresh()
end

local function RefreshIfShown()
    if frame and frame:IsShown() then Refresh() end
end

KR:On("DATA_UPDATED", RefreshIfShown)
KR:RegisterEvent("BAG_UPDATE_DELAYED", RefreshIfShown)
KR:RegisterEvent("PLAYERBANKSLOTS_CHANGED", RefreshIfShown)
