local _, KR = ...

local UI = KR.UI
local BankStock = KR.BankStock
local View = {}
UI.BankStock = View

local filter = { search = "" }
local controls

local function Lower(s)
    return string.lower(s or "")
end

local function ItemName(id)
    local name = KR.Recipes.ItemInfo(id)
    if name then return name end
    UI.PrimeItem(id)
    return "Item " .. id
end

local function ItemType(id)
    local get = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not get then return "Other" end
    local _, kind, sub = get(id)
    kind, sub = KR.Text(kind), KR.Text(sub)
    if sub and sub ~= "" then return sub end
    if kind and kind ~= "" then return kind end
    return "Other"
end

local function TabsText(r)
    local parts = {}
    for _, t in ipairs(r.tabs) do
        parts[#parts + 1] = "|cffcfc5b4" .. BankStock.TabName(t.tab) .. "|r |cffffffff" .. t.count .. "|r"
    end
    return table.concat(parts, "    ")
end

local function ItemTip(cell, r)
    local tabs = BankStock.Tabs()
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:SetItemByID(r.item)
    GameTooltip:AddLine(" ")
    for _, t in ipairs(r.tabs) do
        GameTooltip:AddDoubleLine(BankStock.TabName(t.tab), t.count .. "  |cff9d9d9d(" .. KR.FormatAgo(tabs[t.tab].at) .. ")|r",
            1, 0.82, 0, 1, 1, 1)
    end
    GameTooltip:AddLine("Shift-click to link in chat", 0, 1, 0)
    GameTooltip:Show()
end

local function ItemClick(r)
    if IsModifiedClick and IsModifiedClick("CHATLINK") then
        local _, link = KR.Recipes.ItemInfo(r.item)
        UI.InsertLink(link)
    end
end

View.VIEW = {
    key = "stock", label = "Stock", everyone = true, panel = View, sort = { key = "type", asc = true },
    columns = {
        {
            id = "name", title = "Item", width = 300, asc = true, value = function(r) return Lower(r.name) end,
            text = function(r)
                local _, link = KR.Recipes.ItemInfo(r.item)
                return UI.ItemColor(link) .. r.name .. "|r", KR.Recipes.Icon({ itemID = r.item })
            end,
            tip = ItemTip,
            click = ItemClick,
        },
        {
            id = "type", title = "Type", width = 150, asc = true, value = function(r) return Lower(r.type) end,
            text = function(r) return "|cffcfc5b4" .. r.type .. "|r" end,
        },
        {
            id = "total", title = "Count", width = 70, align = "CENTER", value = function(r) return r.total end,
            text = function(r) return "|cffffffff" .. r.total .. "|r" end,
        },
        { id = "tabs", title = "In bank tabs", width = 560, text = TabsText },
    },
    tiebreak = function(a, b)
        if a.name ~= b.name then return Lower(a.name) < Lower(b.name) end
        return a.item < b.item
    end,
}

function View.Rows()
    local tabs = BankStock.Tabs()
    if filter.tab and not tabs[filter.tab] then filter.tab = nil end
    local byItem, rows = {}, {}
    for tab, snap in pairs(tabs) do
        if not filter.tab or filter.tab == tab then
            for id, count in pairs(snap.items) do
                local r = byItem[id]
                if not r then
                    r = { item = id, total = 0, tabs = {} }
                    byItem[id] = r
                end
                r.total = r.total + count
                r.tabs[#r.tabs + 1] = { tab = tab, count = count }
            end
        end
    end
    for _, r in pairs(byItem) do
        r.type = ItemType(r.item)
        if not filter.type or filter.type == r.type then
            r.name = ItemName(r.item)
            if filter.search == "" or string.find(Lower(r.name), filter.search, 1, true) then
                table.sort(r.tabs, function(a, b) return a.tab < b.tab end)
                rows[#rows + 1] = r
            end
        end
    end
    return rows
end

function View.EmptyText()
    if next(BankStock.Tabs()) then return "Nothing matches these filters." end
    return "Nothing yet. What's in the guild bank shows here after you or a guildmate running Kor'kron Roster opens the guild bank."
end

local function Tip(owner, title, text)
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    GameTooltip:AddLine(title)
    GameTooltip:AddLine(text, 1, 1, 1, true)
    GameTooltip:Show()
end

local function ShowTabMenu(anchor, onChange)
    local options = { { label = "All bank tabs", selected = filter.tab == nil } }
    local tabs = {}
    for tab in pairs(BankStock.Tabs()) do tabs[#tabs + 1] = tab end
    table.sort(tabs)
    for _, tab in ipairs(tabs) do
        options[#options + 1] = { label = BankStock.TabName(tab), tab = tab, selected = filter.tab == tab }
    end
    UI.ShowMenu(anchor, options, function(opt)
        filter.tab = opt.tab
        onChange(true)
    end)
end

local function ShowTypeMenu(anchor, onChange)
    local seen, types = {}, {}
    for _, snap in pairs(BankStock.Tabs()) do
        for id in pairs(snap.items) do
            local kind = ItemType(id)
            if not seen[kind] then
                seen[kind] = true
                types[#types + 1] = kind
            end
        end
    end
    table.sort(types)
    local options = { { label = "All types", selected = filter.type == nil } }
    for _, kind in ipairs(types) do options[#options + 1] = { label = kind, kind = kind, selected = filter.type == kind } end
    UI.ShowMenu(anchor, options, function(opt)
        filter.type = opt.kind
        onChange(true)
    end)
end

local function ShowOfficerMenu(anchor, onChange)
    local list = BankStock.OfficerList()
    local options = { { header = "Tabs only officers may see" } }
    for _, tab in ipairs(BankStock.KnownTabs()) do
        options[#options + 1] = { label = BankStock.TabName(tab), tab = tab, selected = list ~= nil and list.tabs[tab] == true }
    end
    options[#options + 1] = { label = "None: every tab is for members", none = true, selected = list ~= nil and next(list.tabs) == nil }
    UI.ShowMenu(anchor, options, function(opt)
        local now = BankStock.OfficerList()
        if opt.none then
            BankStock.SetOfficerTab(nil)
        else
            BankStock.SetOfficerTab(opt.tab, not (now and now.tabs[opt.tab]))
        end
        onChange(false)
    end, 220)
end

local function SummaryText()
    local gold, kinds, items, count, newest = BankStock.Gold(), {}, 0, 0, nil
    for _, snap in pairs(BankStock.Tabs()) do
        count = count + 1
        for id, n in pairs(snap.items) do
            kinds[id] = true
            items = items + n
        end
        if not newest or snap.at > newest.at then newest = snap end
    end
    local nKinds = 0
    for _ in pairs(kinds) do nKinds = nKinds + 1 end
    local parts = {}
    if gold then parts[#parts + 1] = "Gold " .. UI.Money(gold.amount) .. " |cff9d9d9d(" .. KR.FormatAgo(gold.at) .. ")|r" end
    if newest then
        parts[#parts + 1] = string.format("%d kinds of item, %d in all, in %d %s", nKinds, items, count, count == 1 and "tab" or "tabs")
        parts[#parts + 1] = "newest look " .. KR.FormatAgo(newest.at) .. " by " .. UI.PersonText(newest.by)
    end
    if KR.Ranks.AmOfficer() and not BankStock.OfficerList() then
        parts[#parts + 1] = "|cffe0604fofficers' visits wait for the Guild Master's officers-only tabs|r"
    end
    return table.concat(parts, "  |  ")
end

local function SummaryTip(owner)
    local tabs = BankStock.Tabs()
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    GameTooltip:AddLine("Guild bank stock")
    GameTooltip:AddLine("What's in the guild bank, as the last guildmate running Kor'kron Roster to open each tab saw it. "
        .. "Anyone's visit updates it for the whole guild.", 1, 1, 1, true)
    for _, tab in ipairs(BankStock.KnownTabs()) do
        local snap = tabs[tab]
        if snap then
            GameTooltip:AddDoubleLine(BankStock.TabName(tab), KR.FormatAgo(snap.at) .. " by " .. snap.by, 1, 0.82, 0, 1, 1, 1)
        end
    end
    local list = BankStock.OfficerList()
    if list and next(list.tabs) then
        local names = {}
        for tab in pairs(list.tabs) do names[#names + 1] = BankStock.TabName(tab) end
        table.sort(names)
        GameTooltip:AddLine("Officers only, never shared: " .. table.concat(names, ", "), 0.6, 0.6, 0.6, true)
    elseif not list then
        GameTooltip:AddLine("Until the Guild Master marks which tabs are officers only, only members' visits update the stock.", 0.88, 0.38, 0.31, true)
    end
    GameTooltip:Show()
end

local function MenuButton(pane, width, show, onChange)
    local btn = UI.Button(pane, width)
    btn:SetScript("OnClick", function(self) KR.Safe(show, self, onChange) end)
    return btn
end

function View:Build(pane, onChange)
    controls = {}
    local search = UI.EditBox(pane, 150, "KorkronStockSearch")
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
        onChange(true)
    end)
    controls.search = search

    controls.tab = MenuButton(pane, 130, ShowTabMenu, onChange)
    controls.tab:SetPoint("LEFT", search, "RIGHT", 8, 0)
    controls.type = MenuButton(pane, 130, ShowTypeMenu, onChange)
    controls.type:SetPoint("LEFT", controls.tab, "RIGHT", 4, 0)
    controls.officers = MenuButton(pane, 140, ShowOfficerMenu, onChange)
    controls.officers:SetPoint("LEFT", controls.type, "RIGHT", 16, 0)
    controls.officers:SetText("Officers-only tabs")
    controls.officers:SetScript("OnEnter", function(self)
        Tip(self, "Officers-only tabs", "Pick the bank tabs only officers may see. They're never sent to the guild or shown "
            .. "here. Until you pick them (or None), officers' visits don't update the stock; members' visits always do.")
    end)
    controls.officers:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local summary = CreateFrame("Button", nil, pane)
    summary:SetPoint("TOPLEFT", 0, -26)
    summary:SetPoint("BOTTOMRIGHT", pane, "TOPRIGHT", -4, -46)
    summary.text = summary:CreateFontString(nil, "OVERLAY", "KorkronRosterFontHighlightSmall")
    summary.text:SetAllPoints()
    summary.text:SetJustifyH("LEFT")
    summary.text:SetWordWrap(false)
    summary:SetScript("OnEnter", function(self) KR.Safe(SummaryTip, self) end)
    summary:SetScript("OnLeave", function() GameTooltip:Hide() end)
    controls.summary = summary
    pane.stockTab, pane.stockType, pane.stockOfficers, pane.stockSummary = controls.tab, controls.type, controls.officers, summary.text
end

function View:Update(view, anchor)
    for _, c in pairs(controls) do c:SetShown(view ~= nil) end
    if not view then return end
    controls.search:ClearAllPoints()
    if anchor then
        controls.search:SetPoint("LEFT", anchor, "RIGHT", 16, 0)
    else
        controls.search:SetPoint("TOPLEFT", 0, 0)
    end
    controls.tab:SetText(filter.tab and BankStock.TabName(filter.tab) or "All bank tabs")
    controls.type:SetText(filter.type or "All types")
    controls.officers:SetShown(KR.Ranks.AmGuildMaster())
    controls.summary.text:SetText(SummaryText())
end
