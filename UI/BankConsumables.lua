local _, KR = ...

local UI = KR.UI
local Consumables, Prices = KR.Consumables, KR.Prices
local Data = KR.ConsumableData
local View = {}
UI.BankConsumables = View

local SHOWN_CRAFTERS = 3
local NONE = "|cff606060-|r"
local PLAIN, CHEAPER = "|cffffffff", "|cff40ff40"
local SHOW = {
    { key = "all", label = "All consumables" },
    { key = "target", label = "With a target" },
    { key = "short", label = "Short" },
}

local NEWER_RECIPE = "In a guild crafter's newer recipe"

local filter = { search = "", show = "all" }
local controls

local nameOf = {}
for _, m in ipairs(Data.materials) do nameOf[m.id] = m.name end
for _, p in ipairs(Data.parts) do nameOf[p.id] = p.name end

local function ItemName(id)
    return nameOf[id] or KR.Recipes.ItemInfo(id) or ("Item " .. id)
end

local function Lower(s)
    return string.lower(s or "")
end

local function Number(n, color)
    if n == 0 then return "|cff606060-|r" end
    return (color or "|cffffffff") .. n .. "|r"
end

local function NameText(r)
    local _, link = KR.Recipes.ItemInfo(r.item)
    if not link then UI.PrimeItem(r.item) end
    return UI.ItemColor(link) .. r.name .. "|r", KR.Recipes.Icon({ itemID = r.item })
end

local function ItemClick(r)
    if IsModifiedClick and IsModifiedClick("CHATLINK") then
        local _, link = KR.Recipes.ItemInfo(r.item)
        UI.InsertLink(link)
    end
end

local function SortedCrafters(id)
    local g = KR.DB:GetGuild()
    local online, offline = {}, {}
    for _, name in ipairs(Consumables.Crafters(id)) do
        local m = g and KR.DB:GetMember(name, false, g)
        if m and m.online then
            online[#online + 1] = "|cff40ff40" .. name .. "|r"
        else
            offline[#offline + 1] = "|cff9d9d9d" .. name .. "|r"
        end
    end
    for _, n in ipairs(offline) do online[#online + 1] = n end
    return online
end

local function CraftersText(r)
    local names = SortedCrafters(r.item)
    if #names == 0 then return "" end
    local shown = {}
    for i = 1, math.min(SHOWN_CRAFTERS, #names) do shown[i] = names[i] end
    local more = #names - #shown
    return table.concat(shown, ", ") .. (more > 0 and (" |cffaaaaaa+" .. more .. "|r") or "")
end

local function CraftersTip(cell, r)
    local names = SortedCrafters(r.item)
    if #names == 0 then return end
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Guild crafters")
    GameTooltip:AddLine(table.concat(names, ", "), 1, 1, 1, true)
    GameTooltip:AddLine("From the recipes guildmates running Kor'kron Roster have shared.", 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end

local function ConsumableTip(cell, r)
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:SetItemByID(r.item)
    GameTooltip:AddLine(" ")
    if r.c.uses then GameTooltip:AddLine("Used by: " .. r.c.uses, 1, 0.82, 0, true) end
    GameTooltip:AddLine("Shift-click to link in chat", 0, 1, 0)
    GameTooltip:Show()
end

local function EditBoxOf(popup)
    return popup.editBox or popup.EditBox or (popup.GetEditBox and popup:GetEditBox())
end

local function SaveTarget(popup, id)
    local box = EditBoxOf(popup)
    local text = strtrim(box and box:GetText() or "")
    Consumables.SetTarget(id, text == "" and 0 or text)
end

StaticPopupDialogs["KORKRON_CONSUMABLE_TARGET"] = {
    text = "How many %s should the guild bank keep?\n(0 or empty for no target)",
    button1 = OKAY,
    button2 = CANCEL,
    hasEditBox = true,
    OnShow = function(self, id)
        local box = EditBoxOf(self)
        local n = Consumables.Target(id or self.data)
        box:SetText(n > 0 and tostring(n) or "")
        box:HighlightText()
    end,
    OnAccept = function(self, id) KR.Safe(SaveTarget, self, id) end,
    EditBoxOnEnterPressed = function(box, id)
        local popup = box:GetParent()
        KR.Safe(SaveTarget, popup, id)
        popup:Hide()
    end,
    EditBoxOnEscapePressed = function(box) box:GetParent():Hide() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

local function TargetClick(r)
    if Consumables.CanSet() then StaticPopup_Show("KORKRON_CONSUMABLE_TARGET", r.name, nil, r.item) end
end

local function TargetTip(cell, r)
    local t = Consumables.Get(r.item)
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Target")
    GameTooltip:AddLine("How many the guild bank should keep. Officers set it for the whole guild.", 1, 1, 1, true)
    if t and t.n > 0 then
        GameTooltip:AddLine("Set by " .. t.by .. " " .. KR.FormatAgo(t.stamp), 0.6, 0.6, 0.6)
    end
    if Consumables.CanSet() then GameTooltip:AddLine("Click to set it", 0, 1, 0) end
    GameTooltip:Show()
end

local function CraftsTip(cell, r)
    if not r.c.makes then return end
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:AddLine(r.c.by)
    GameTooltip:AddLine("Each one makes " .. r.c.makes .. ". Crafts round up to cover what's short.", 1, 1, 1, true)
    GameTooltip:Show()
end

local function Price(copper, color)
    return UI.Money(math.floor(copper + 0.5), color)
end

local function AgeText(days)
    if days == 0 then return "today" end
    if days == 1 then return "yesterday" end
    if days then return days .. " days ago" end
    return "a while ago"
end

local function PriceLine(id)
    local price, kind, age = Prices.Of(id)
    if kind == "vendor" then return "Sold by vendors: the game's list price. Reputation can take some off." end
    if price then return "The lowest buyout Auctionator saw at the auction house, " .. AgeText(age) .. "." end
    if Prices.HaveAuctions() then return "Auctionator hasn't seen it at the auction house." end
    return "Auction house prices come from the Auctionator addon, which isn't running."
end

local function PriceTip(cell, title, id)
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:AddLine(title)
    GameTooltip:AddLine(PriceLine(id), 1, 1, 1, true)
    GameTooltip:Show()
end

local function Priced(row)
    row.buy = Prices.Of(row.item)
    row.craft, row.craftMissing = Prices.Craft(row.item)
    if row.buy and row.craft and row.craftMissing == 0 and row.buy ~= row.craft then
        row.cheaper = row.buy < row.craft and "buy" or "craft"
    end
    return row
end

local function BuyText(r)
    if not r.buy then return NONE end
    return Price(r.buy, r.cheaper == "buy" and CHEAPER or PLAIN)
end

local function CraftText(r)
    if not r.craft then return "" end
    if r.craftMissing > 0 then return NONE end
    return Price(r.craft, r.cheaper == "craft" and CHEAPER or PLAIN)
end

local function BuyTip(cell, r)
    PriceTip(cell, "Buy one", r.item)
end

local function Count(n)
    return (string.gsub(string.format("%.2f", n), "%.?0+$", ""))
end

local function InListOrder(materials)
    local order, listed, others = {}, {}, {}
    for _, m in ipairs(Data.materials) do
        if materials[m.id] then order[#order + 1], listed[m.id] = m.id, true end
    end
    for _, p in ipairs(Data.parts) do
        if materials[p.id] then order[#order + 1], listed[p.id] = p.id, true end
    end
    for id in pairs(materials) do
        if not listed[id] then others[#others + 1] = id end
    end
    table.sort(others)
    for _, id in ipairs(others) do order[#order + 1] = id end
    return order
end

local function CraftTip(cell, r)
    local _, missing, materials = Prices.Craft(r.item)
    if not materials then return end
    local order, bought = InListOrder(materials), false
    for _, id in ipairs(order) do bought = bought or Consumables.BuyPart(id) end
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Craft one")
    GameTooltip:AddLine(bought and "Its materials, with the parts you buy ready-made, at auction house and vendor prices:"
        or "Its raw materials, at auction house and vendor prices:", 1, 1, 1, true)
    for _, id in ipairs(order) do
        local n = materials[id]
        local price, kind = Prices.Of(id)
        local cost = price and (Price(n * price) .. (kind == "vendor" and " |cff9d9d9d(vendor)|r" or "")) or NONE
        GameTooltip:AddDoubleLine(Count(n) .. " " .. ItemName(id), cost, 1, 1, 1, 1, 1, 1)
    end
    if missing > 0 then GameTooltip:AddLine("No total while a material has no price.", 0.6, 0.6, 0.6, true) end
    local recipe = Consumables.Recipe(r.item)
    if recipe.scanned then
        GameTooltip:AddLine("Recipe as " .. recipe.crafter .. "'s profession window showed it " .. KR.FormatAgo(recipe.scanned)
            .. ", newer than the game data Roster came with.", 0.6, 0.6, 0.6, true)
    end
    GameTooltip:Show()
end

local function CraftValue(r)
    return (r.craft and r.craftMissing == 0) and r.craft or -1
end

local function Crafted(r)
    return r.part and not r.p.buy
end

local function UnitPriceText(r)
    if Crafted(r) then return "" end
    return r.price and Price(r.price) or NONE
end

local function CostText(r)
    if Crafted(r) then return "" end
    if not r.price or r.p.short == 0 then return NONE end
    return Price(r.p.short * r.price)
end

local function UnitPriceTip(cell, r)
    if not Crafted(r) then PriceTip(cell, "Price of one", r.item) end
end

local function WhereClick(r)
    if r.part then Consumables.SetBuyPart(r.item, not r.p.buy) end
end

local function WhereTip(cell, r)
    if not r.part then return end
    local buy = Prices.Of(r.item)
    local craft, missing = Prices.Craft(r.item)
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:AddLine(r.name)
    GameTooltip:AddLine(r.p.buy and "Bought ready-made: its materials are left off this list."
        or "Crafted first: its materials are on this list.", 1, 1, 1, true)
    GameTooltip:AddDoubleLine("Buy one", buy and Price(buy) or NONE, 1, 1, 1, 1, 1, 1)
    GameTooltip:AddDoubleLine("Craft one", missing == 0 and Price(craft) or NONE, 1, 1, 1, 1, 1, 1)
    GameTooltip:AddLine(r.p.buy and "Click to craft it from its materials" or "Click to buy it ready-made", 0, 1, 0)
    GameTooltip:Show()
end

local function TotalText(total)
    if total.missing == 0 then return Price(total.cost) end
    if total.missing == total.count then return "no prices yet" end
    return Price(total.cost) .. " (" .. total.missing .. " without a price)"
end

local function AuctionsNote()
    if Prices.HaveAuctions() then return "" end
    return "  |  auction house prices need Auctionator"
end

function View.ShortCosts(plan)
    local buy, materials = Prices.Totals(plan)
    if buy.count == 0 then return "" end
    local text = "  |  to buy what's short: " .. TotalText(buy)
    if materials.count > 0 then text = text .. "  |  its materials: " .. TotalText(materials) end
    return text .. AuctionsNote()
end

View.Number, View.NameText, View.ItemClick, View.EditBoxOf = Number, NameText, ItemClick, EditBoxOf
View.CraftersText, View.CraftersTip, View.CraftsTip = CraftersText, CraftersTip, CraftsTip
View.Priced, View.BuyText, View.CraftText, View.BuyTip, View.CraftTip = Priced, BuyText, CraftText, BuyTip, CraftTip
View.UnitPriceText, View.CostText, View.UnitPriceTip = UnitPriceText, CostText, UnitPriceTip
View.WhereTip, View.WhereClick = WhereTip, WhereClick

View.CONSUMABLES = {
    key = "consumables", label = "Consumables", width = 96, everyone = true, panel = View, sort = { key = "cat", asc = true },
    columns = {
        { id = "name", title = "Consumable", width = 240, asc = true, value = function(r) return Lower(r.name) end,
            text = NameText, tip = ConsumableTip, click = ItemClick },
        { id = "cat", title = "Category", width = 115, asc = true, value = function(r) return r.order end,
            text = function(r) return "|cffcfc5b4" .. Data.categories[r.c.cat] .. "|r" end },
        { id = "have", title = "In bank", width = 64, align = "CENTER", value = function(r) return r.p.have end,
            text = function(r) return Number(r.p.have) end },
        { id = "target", title = "Target", width = 64, align = "CENTER", value = function(r) return r.p.target end,
            text = function(r) return Number(r.p.target, "|cffffd100") end, tip = TargetTip, click = TargetClick },
        { id = "short", title = "Short", width = 64, align = "CENTER", value = function(r) return r.p.short end,
            text = function(r) return Number(r.p.short, "|cffe0604f") end },
        { id = "crafts", title = "Crafts", width = 60, align = "CENTER", value = function(r) return r.p.crafts end,
            text = function(r) return r.c.makes and Number(r.p.crafts) or "" end, tip = CraftsTip },
        { id = "buy", title = "Buy", width = 80, align = "CENTER", value = function(r) return r.buy or -1 end,
            text = BuyText, tip = BuyTip },
        { id = "craft", title = "Craft", width = 80, align = "CENTER", value = CraftValue, text = CraftText, tip = CraftTip },
        { id = "by", title = "Made by", width = 190, asc = true, value = function(r) return Lower(r.c.by) end,
            text = function(r) return "|cffcfc5b4" .. r.c.by .. "|r" end },
        { id = "crafters", title = "Guild crafters", width = 225, value = function(r) return #Consumables.Crafters(r.item) end,
            text = CraftersText, tip = CraftersTip },
    },
    tiebreak = function(a, b) return a.order < b.order end,
}

View.GATHER = {
    key = "gather", label = "Gather list", width = 86, everyone = true, panel = View, sort = { key = "what", asc = true },
    columns = {
        { id = "name", title = "Material or part", width = 240, asc = true, value = function(r) return Lower(r.name) end,
            text = NameText, click = ItemClick, tip = function(cell, r)
                GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(r.item)
                GameTooltip:Show()
            end },
        { id = "what", title = "Where from", width = 230, asc = true, value = function(r) return r.order end,
            text = function(r) return "|cffcfc5b4" .. r.what .. "|r" end, tip = WhereTip, click = WhereClick },
        { id = "need", title = "Needed", width = 70, align = "CENTER", value = function(r) return r.p.need end,
            text = function(r) return Number(r.p.need) end },
        { id = "have", title = "In bank", width = 70, align = "CENTER", value = function(r) return r.p.have end,
            text = function(r) return Number(r.p.have) end },
        { id = "short", title = "Still needed", width = 90, align = "CENTER", value = function(r) return r.p.short end,
            text = function(r) return Number(r.p.short, "|cffe0604f") end },
        { id = "price", title = "Price", width = 80, align = "CENTER", value = function(r) return r.price or -1 end,
            text = UnitPriceText, tip = UnitPriceTip },
        { id = "cost", title = "Cost", width = 90, align = "CENTER", value = function(r) return r.price and r.p.short * r.price or -1 end,
            text = CostText },
        { id = "crafts", title = "Crafts", width = 60, align = "CENTER", value = function(r) return r.p.crafts or 0 end,
            text = function(r) return r.part and Number(r.p.crafts) or "" end },
        { id = "crafters", title = "Guild crafters", width = 250, value = function(r) return #Consumables.Crafters(r.item) end,
            text = function(r) return r.part and CraftersText(r) or "" end, tip = CraftersTip },
    },
    tiebreak = function(a, b) return a.order < b.order end,
}

local function ConsumableRows()
    local plan = Consumables.Plan()
    local rows = {}
    for i, c in ipairs(Data.consumables) do
        local p = plan.consumables[c.id]
        if (not filter.cat or filter.cat == c.cat)
            and (filter.search == "" or string.find(Lower(c.name), filter.search, 1, true))
            and (filter.show == "all" or (filter.show == "target" and p.target > 0) or (filter.show == "short" and p.short > 0)) then
            rows[#rows + 1] = Priced({ item = c.id, name = c.name, c = c, p = p, order = c.cat * 1000 + i })
        end
    end
    return rows
end

function View.GatherRows(plan, search)
    local rows = {}
    local function Add(row)
        if row.p.need > 0 and (search == "" or string.find(Lower(row.name), search, 1, true)) then
            rows[#rows + 1] = row
        end
    end
    for i, m in ipairs(Data.materials) do
        Add({ item = m.id, name = m.name, what = m.source, p = plan.materials[m.id], order = i, price = Prices.Of(m.id) })
    end
    local extras = {}
    for id, p in pairs(plan.materials) do
        if p.extra then extras[#extras + 1] = id end
    end
    table.sort(extras)
    for i, id in ipairs(extras) do
        Add({ item = id, name = ItemName(id), what = NEWER_RECIPE, p = plan.materials[id], order = #Data.materials + i,
            price = Prices.Of(id) })
    end
    for i, part in ipairs(Data.parts) do
        local p = plan.parts[part.id]
        Add({ item = part.id, name = part.name, what = p.buy and "Buy ready-made" or ("Craft first: " .. part.by), part = part,
            p = p, order = #Data.materials + #extras + i, price = p.buy and Prices.Of(part.id) or nil })
    end
    return rows
end

function View.Rows(view)
    if view.key == "gather" then return View.GatherRows(Consumables.Plan(), filter.search) end
    return ConsumableRows()
end

local function AnyTarget()
    for _, c in ipairs(Data.consumables) do
        if Consumables.Target(c.id) > 0 then return true end
    end
    return false
end

function View.EmptyText(view)
    if view.key == "gather" and not AnyTarget() then
        return "Nothing to gather yet. Officers set targets on the Consumables view: how many of each the guild bank should keep."
    elseif view.key == "gather" and filter.search == "" then
        return "Nothing to gather: the guild bank covers every target."
    end
    return "Nothing matches these filters."
end

function View.GatherSummary(plan)
    local kinds, items, parts = 0, 0, 0
    for _, p in pairs(plan.materials) do
        if p.short > 0 then kinds, items = kinds + 1, items + p.short end
    end
    for _, p in pairs(plan.parts) do
        if p.buy and p.short > 0 then kinds, items = kinds + 1, items + p.short end
        if p.crafts > 0 then parts = parts + 1 end
    end
    local text = string.format("To gather or buy: %d %s, %d in all  |  to craft first: %d %s", kinds,
        kinds == 1 and "material" or "materials", items, parts, parts == 1 and "part" or "parts")
    local _, materials = Prices.Totals(plan)
    if materials.count == 0 then return text end
    return text .. "  |  buying them all: " .. TotalText(materials) .. AuctionsNote()
end

local function SummaryText(view)
    local plan = Consumables.Plan()
    if view.key == "gather" then return View.GatherSummary(plan) end
    local targets, short = 0, 0
    for _, p in pairs(plan.consumables) do
        if p.target > 0 then targets = targets + 1 end
        if p.short > 0 then short = short + 1 end
    end
    local text = string.format("%d with a target, %d short", targets, short) .. View.ShortCosts(plan)
    if Consumables.CanSet() then return text .. "  |  click a Target to set it" end
    return text .. "  |  officers set the targets"
end

local function SummaryTip(owner, view)
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    if view.key == "gather" then
        GameTooltip:AddLine("Gather list")
        GameTooltip:AddLine("Everything the guild needs to make what's short of its targets, down to raw materials, less "
            .. "what's already in the guild bank. Crafts round up at every step, and parts are made before what takes "
            .. "them.", 1, 1, 1, true)
        GameTooltip:AddLine("Price is one material at the auction house (Auctionator's prices) or a vendor; Cost is "
            .. "what's still needed at that price.", 1, 1, 1, true)
        GameTooltip:AddLine("Click a part's Where from to buy it ready-made instead of its materials.", 1, 1, 1, true)
    else
        GameTooltip:AddLine("Raid consumables")
        GameTooltip:AddLine("In bank counts the guild bank as the Stock view shows it; Short is the target less what's in "
            .. "the bank.", 1, 1, 1, true)
        GameTooltip:AddLine("Buy is one bought at the auction house, at the lowest buyout Auctionator saw; Craft is one "
            .. "made from its raw materials, at auction house and vendor prices. The cheaper of the two is green.",
            1, 1, 1, true)
    end
    GameTooltip:AddLine("Recipes from the game's own data (build " .. Data.build .. "), unless a guild crafter's "
        .. "profession window has shown a newer one since.", 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end

local function Tip(owner, title, text)
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    GameTooltip:AddLine(title)
    GameTooltip:AddLine(text, 1, 1, 1, true)
    GameTooltip:Show()
end

local function ShowCategoryMenu(anchor, onChange)
    local options = { { label = "All categories", selected = filter.cat == nil } }
    for i, name in ipairs(Data.categories) do options[#options + 1] = { label = name, cat = i, selected = filter.cat == i } end
    UI.ShowMenu(anchor, options, function(opt)
        filter.cat = opt.cat
        onChange(true)
    end)
end

local function ShowShowMenu(anchor, onChange)
    local options = {}
    for _, s in ipairs(SHOW) do options[#options + 1] = { label = s.label, key = s.key, selected = filter.show == s.key } end
    UI.ShowMenu(anchor, options, function(opt)
        filter.show = opt.key
        onChange(true)
    end)
end

local function MenuButton(pane, width, show, onChange)
    local btn = UI.Button(pane, width)
    btn:SetScript("OnClick", function(self) KR.Safe(show, self, onChange) end)
    return btn
end

function View:Build(pane, onChange)
    controls = {}
    local search = UI.EditBox(pane, 150, "KorkronConsumableSearch")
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

    controls.cat = MenuButton(pane, 150, ShowCategoryMenu, onChange)
    controls.cat:SetPoint("LEFT", search, "RIGHT", 8, 0)
    controls.show = MenuButton(pane, 130, ShowShowMenu, onChange)
    controls.show:SetPoint("LEFT", controls.cat, "RIGHT", 4, 0)
    controls.show:SetScript("OnEnter", function(self)
        Tip(self, "Show", "Every consumable, only those with a target, or only those the guild bank is short of.")
    end)
    controls.show:SetScript("OnLeave", function() GameTooltip:Hide() end)

    controls.mine = UI.Button(pane, 90)
    controls.mine:SetPoint("TOPRIGHT", pane, "TOPRIGHT", -4, 0)
    controls.mine:SetText("My lists")
    controls.mine:SetScript("OnClick", function() KR.Safe(UI.MyConsumables.Toggle, UI.MyConsumables) end)
    controls.mine:SetScript("OnEnter", function(self)
        Tip(self, "My lists", "Your own consumables lists, one for each character or spec: how many of each you want, what "
            .. "this character has, and what to gather. Only you see them.")
    end)
    controls.mine:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local summary = CreateFrame("Button", nil, pane)
    summary:SetPoint("TOPLEFT", 0, -26)
    summary:SetPoint("BOTTOMRIGHT", pane, "TOPRIGHT", -4, -46)
    summary.text = summary:CreateFontString(nil, "OVERLAY", "KorkronRosterFontHighlightSmall")
    summary.text:SetAllPoints()
    summary.text:SetJustifyH("LEFT")
    summary.text:SetWordWrap(false)
    summary:SetScript("OnEnter", function(self) if self.view then KR.Safe(SummaryTip, self, self.view) end end)
    summary:SetScript("OnLeave", function() GameTooltip:Hide() end)
    controls.summary = summary
    pane.consumableCat, pane.consumableShow, pane.consumableSummary = controls.cat, controls.show, summary.text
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
    local consumables = view.key == "consumables"
    controls.cat:SetShown(consumables)
    controls.show:SetShown(consumables)
    controls.cat:SetText(filter.cat and Data.categories[filter.cat] or "All categories")
    for _, s in ipairs(SHOW) do
        if s.key == filter.show then controls.show:SetText(s.label) end
    end
    controls.summary.view = view
    controls.summary.text:SetText(SummaryText(view))
end
