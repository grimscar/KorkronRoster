local _, KR = ...

local Style = KR.Style
local UI = {}
KR.UI = UI

function UI.CreateList(parent, name, rowHeight, createRow, updateRow)
    local list = CreateFrame("Frame", name, parent)
    list.rowHeight = rowHeight
    list.items = {}
    list.rows = {}

    local scroll = CreateFrame("ScrollFrame", name .. "Scroll", list, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMRIGHT", -22, 0)
    Style.ScrollBar(scroll)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(1, 1)
    scroll:SetScrollChild(child)
    list.scroll = scroll

    function list:VisibleCount()
        return math.max(1, math.floor(scroll:GetHeight() / rowHeight))
    end

    function list:Redraw()
        local first = math.floor(scroll:GetVerticalScroll() / rowHeight + 0.5)
        local visible = self:VisibleCount()
        for i = 1, visible do
            local row = self.rows[i]
            if not row then
                row = createRow(self)
                row:SetHeight(rowHeight)
                row:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(i - 1) * rowHeight)
                row:SetPoint("RIGHT", scroll, "RIGHT", 0, 0)
                row.stripe = row:CreateTexture(nil, "BACKGROUND")
                row.stripe:SetAllPoints()
                row:EnableMouseWheel(true)
                row:SetScript("OnMouseWheel", function(_, delta) self:Scroll(delta) end)
                self.rows[i] = row
            end
            local index = first + i
            local item = self.items[index]
            if item then
                if index % 2 == 0 then
                    row.stripe:SetColorTexture(1, 1, 1, 0.03)
                else
                    row.stripe:SetColorTexture(0, 0, 0, 0.2)
                end
                updateRow(row, item, index)
                row:Show()
            else
                row:Hide()
            end
        end
        for i = visible + 1, #self.rows do
            self.rows[i]:Hide()
        end
    end

    function list:Layout()
        child:SetWidth(math.max(1, scroll:GetWidth()))
        local hidden = math.max(0, #self.items - self:VisibleCount())
        child:SetHeight(scroll:GetHeight() + hidden * rowHeight)
        if scroll:GetVerticalScroll() > hidden * rowHeight then
            scroll:SetVerticalScroll(hidden * rowHeight)
        end
        self:Redraw()
    end

    function list:SetItems(items)
        self.items = items
        self:Layout()
    end

    function list:ScrollToTop()
        scroll:SetVerticalScroll(0)
    end

    function list:Scroll(delta)
        local bar = scroll.ScrollBar or _G[scroll:GetName() .. "ScrollBar"]
        if bar then bar:SetValue(bar:GetValue() - delta * rowHeight * 3) end
    end
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta) list:Scroll(delta) end)

    scroll:HookScript("OnVerticalScroll", function() list:Redraw() end)
    list:SetScript("OnSizeChanged", function() list:Layout() end)
    return list
end

function UI.MakePopup(frame)
    frame:SetToplevel(true)
    frame:HookScript("OnShow", function(self) self:Raise() end)
end

function UI.SetResizeBounds(frame, minWidth, minHeight, maxWidth, maxHeight)
    if frame.SetResizeBounds then
        frame:SetResizeBounds(minWidth, minHeight, maxWidth, maxHeight)
    else
        frame:SetMinResize(minWidth, minHeight)
        frame:SetMaxResize(maxWidth, maxHeight)
    end
end

function UI.SizeGrip(frame, sizing, onDone)
    local grip = CreateFrame("Button", nil, frame)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -4, 4)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function() frame:StartSizing(sizing) end)
    grip:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
        if onDone then onDone(frame) end
    end)
end

function UI.Button(parent, width, height)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width, height or 22)
    Style.Button(btn)
    return btn
end

function UI.CheckButton(parent)
    local cb = CreateFrame("CheckButton", nil, parent)
    cb:SetSize(24, 24)
    Style.CheckBox(cb)
    return cb
end

function UI.EditBox(parent, width, name)
    local box = CreateFrame("EditBox", name, parent, "BackdropTemplate")
    box:SetSize(width, 20)
    box:SetAutoFocus(false)
    Style.EditBox(box)
    return box
end

local menu
local MENU_ROW = 18
local MENU_PAD = 6

local function BuildMenu()
    menu = CreateFrame("Frame", "KorkronDropDownMenu", UIParent, "BackdropTemplate")
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    Style.Panel(menu)
    menu.buttons = {}
    menu:Hide()
    tinsert(UISpecialFrames, "KorkronDropDownMenu")
end

local function MenuButton(i)
    local btn = menu.buttons[i]
    if btn then return btn end
    btn = CreateFrame("Button", nil, menu)
    btn:SetHeight(MENU_ROW)
    btn:SetPoint("TOPLEFT", MENU_PAD, -MENU_PAD - (i - 1) * MENU_ROW)
    btn:SetPoint("RIGHT", menu, "RIGHT", -MENU_PAD, 0)
    local gold = Style.COLOR.gold
    btn.hl = btn:CreateTexture(nil, "HIGHLIGHT")
    btn.hl:SetAllPoints()
    btn.hl:SetColorTexture(gold[1], gold[2], gold[3], 0.12)
    btn.check = Style.Tick(btn, 14)
    btn.check:SetPoint("LEFT", 1, 0)
    btn.text = btn:CreateFontString(nil, "OVERLAY", "KorkronRosterFontHighlightSmall")
    btn.text:SetPoint("RIGHT", 0, 0)
    btn.text:SetJustifyH("LEFT")
    btn:SetScript("OnClick", function(self)
        local opt, pick = self.option, menu.onPick
        menu:Hide()
        if opt and not opt.header and pick then KR.Safe(pick, opt) end
    end)
    menu.buttons[i] = btn
    return btn
end

function UI.ShowMenu(anchor, options, onPick, width)
    if not menu then BuildMenu() end
    if menu:IsShown() and menu.anchor == anchor then
        menu:Hide()
        return
    end
    menu.anchor, menu.onPick = anchor, onPick
    for i, opt in ipairs(options) do
        local btn = MenuButton(i)
        btn.option = opt
        btn.text:ClearAllPoints()
        btn.text:SetPoint("RIGHT", 0, 0)
        if opt.header then
            btn.text:SetFontObject("KorkronRosterFontNormalSmall")
            btn.text:SetPoint("LEFT", 0, 0)
            btn.text:SetText(opt.header)
            btn.check:Hide()
            btn:EnableMouse(false)
        else
            btn.text:SetFontObject("KorkronRosterFontHighlightSmall")
            btn.text:SetPoint("LEFT", 18, 0)
            btn.text:SetText(opt.label)
            btn.check:SetShown(opt.selected and true or false)
            btn:EnableMouse(true)
        end
        btn:Show()
    end
    for i = #options + 1, #menu.buttons do menu.buttons[i]:Hide() end
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    menu:SetSize((width or math.max(160, anchor:GetWidth())) + MENU_PAD * 2, #options * MENU_ROW + MENU_PAD * 2)
    menu:Show()
    menu:Raise()
end

function UI.HideMenu()
    if menu then menu:Hide() end
end

function UI.ShowRankMenu(anchor, m)
    UI.ShowMenu(anchor, KR.Ranks.Options(m), function(opt)
        KR.Ranks.Choose(m, opt.index)
    end, 200)
end

function UI.CreateCell(parent, height)
    local cell = CreateFrame("Button", nil, parent)
    cell:SetHeight(height)
    cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    cell.icon = cell:CreateTexture(nil, "ARTWORK")
    cell.icon:SetSize(16, 16)
    cell.text = cell:CreateFontString(nil, "OVERLAY", "KorkronRosterFontHighlightSmall")
    if cell.text.SetWordWrap then cell.text:SetWordWrap(false) end
    return cell
end

function UI.SetCell(cell, align, text, icon, coords)
    cell.text:ClearAllPoints()
    cell.icon:ClearAllPoints()
    if icon then
        cell.icon:SetTexture(icon)
        if coords then
            cell.icon:SetTexCoord(unpack(coords))
        else
            cell.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        end
        cell.icon:Show()
        if text then
            cell.icon:SetPoint("LEFT", 4, 0)
            cell.text:SetPoint("LEFT", cell.icon, "RIGHT", 4, 0)
        else
            cell.icon:SetPoint("CENTER")
        end
    else
        cell.icon:Hide()
        cell.text:SetPoint("LEFT", 4, 0)
    end
    cell.text:SetPoint("RIGHT", -4, 0)
    cell.text:SetJustifyH(align or "LEFT")
    cell.text:SetText(text or "")
end

function UI.HourText(at)
    return (string.gsub(string.lower(date("%m/%d/%y ~%I%p", at)), "~0", "~"))
end

local COIN_COLORS = { g = "|cffffd700", s = "|cffc7c7cf", c = "|cffeda55f" }

function UI.Money(copper, color)
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local parts = {}
    local function Add(n, coin)
        parts[#parts + 1] = color and (n .. coin) or (COIN_COLORS[coin] .. n .. coin .. "|r")
    end
    if g > 0 then Add(g, "g") end
    if s > 0 then Add(s, "s") end
    if c > 0 or #parts == 0 then Add(c, "c") end
    local text = table.concat(parts, " ")
    return color and (color .. text .. "|r") or text
end

function UI.ItemColor(link)
    return link and (string.match(link, "^|c%x%x%x%x%x%x%x%x") or string.match(link, "^|cn[^:|]+:")) or "|cffffffff"
end

function UI.ClassName(classTag)
    local names = LOCALIZED_CLASS_NAMES_MALE
    return (names and names[classTag]) or (classTag and (classTag:sub(1, 1) .. classTag:sub(2):lower())) or ""
end

function UI.ColoredName(m)
    local name = m.name or "?"
    if not m.online then return "|cff808080" .. name .. "|r" end
    return "|cff" .. KR.ClassColorHex(m.class) .. name .. "|r"
end

function UI.PersonText(name, g)
    local m = name and KR.DB:GetMember(name, false, g)
    return m and UI.ColoredName(m) or ("|cff808080" .. (name or "") .. "|r")
end

function UI.OnlineText(m)
    if m.online then return "|cff40ff40Online|r" .. ((m.zone and m.zone ~= "") and (" - " .. m.zone) or "") end
    return "|cff9d9d9dOffline, last seen " .. KR.FormatAgo(m.lastOnline) .. "|r"
end

function UI.CardSection(frame, title, above, x, width)
    local head = frame:CreateFontString(nil, "OVERLAY", "KorkronRosterFontNormal")
    head:SetJustifyH("LEFT")
    head:SetText(title)
    head:SetPoint("TOPLEFT", above, "BOTTOMLEFT", x, -14)
    local line = frame:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("LEFT", head, "RIGHT", 6, 0)
    line:SetPoint("RIGHT", frame, "RIGHT", -16, 0)
    line:SetColorTexture(1, 0.82, 0, 0.25)
    local body = frame:CreateFontString(nil, "OVERLAY", "KorkronRosterFontHighlightSmall")
    body:SetJustifyH("LEFT")
    body:SetWidth(width)
    body:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 4, -6)
    body:SetWordWrap(true)
    body:SetSpacing(3)
    body.head, body.line = head, line
    return body
end

function UI.CraftersSorted(e, g)
    g = g or KR.DB:GetGuild()
    local online, offline = {}, {}
    for _, name in ipairs(e.crafters) do
        local m = g and KR.DB:GetMember(name, false, g)
        if m and m.online then online[#online + 1] = m else offline[#offline + 1] = m or { name = name } end
    end
    return online, offline
end

function UI.CrafterList(e, max)
    local online, offline = UI.CraftersSorted(e)
    local names = {}
    for _, m in ipairs(online) do names[#names + 1] = UI.ColoredName(m) end
    for _, m in ipairs(offline) do names[#names + 1] = "|cff808080" .. m.name .. "|r" end
    if max and #names > max then
        return table.concat(names, ", ", 1, max) .. " |cffaaaaaa+" .. (#names - max) .. "|r"
    end
    return table.concat(names, ", ")
end

function UI.ItemTooltip(owner, r)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if r.itemID then
        GameTooltip:SetItemByID(r.itemID)
    elseif r.spellID and GameTooltip.SetSpellByID then
        GameTooltip:SetSpellByID(r.spellID)
    else
        GameTooltip:AddLine(r.name, 1, 0.82, 0)
    end
    GameTooltip:AddLine("Shift-click to link in chat", 0, 1, 0)
    GameTooltip:Show()
end

function UI.DisplayName(m)
    local text = UI.ColoredName(m)
    local main = KR.DB:MainOf(m)
    if main then text = text .. " |cff9d9d9d(" .. main .. ")|r" end
    return text
end

function UI.Whisper(m, text)
    local name = m and (m.whisperTarget or m.name)
    if not name then return end
    if not ChatFrame_SendTell then return end
    ChatFrame_SendTell(name)
    if not text then return end

    local tries = 0
    local function TryInsert()
        tries = tries + 1
        local editBox = (ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow())
            or (ChatEdit_ChooseBoxForSend and ChatEdit_ChooseBoxForSend())
        if not editBox then
            if tries < 20 then KR:After(0.05, TryInsert) end
            return
        end
        local pending = string.find(editBox:GetText() or "", "^/") ~= nil
        local whispering = not editBox.GetAttribute or editBox:GetAttribute("chatType") == "WHISPER"
        if (pending or not whispering) and tries < 20 then
            KR:After(0.05, TryInsert)
            return
        end
        editBox:Insert(text)
    end
    KR:After(0, TryInsert)
end

function UI.PrimeItem(itemID)
    if not itemID then return end
    if C_Item and C_Item.RequestLoadItemDataByID then
        C_Item.RequestLoadItemDataByID(itemID)
    else
        KR.Recipes.ItemInfo(itemID)
    end
end

function UI.ReagentLines(r, qty)
    local lines = {}
    for _, rg in ipairs(r.reagents or {}) do
        UI.PrimeItem(rg.itemID)
        local name = KR.Recipes.ItemInfo(rg.itemID) or rg.name or ("Item #" .. (rg.itemID or "?"))
        lines[#lines + 1] = (rg.count or 1) * qty .. "x " .. name
    end
    return lines
end

function UI.GetRecipeLink(r, callback)
    local link = KR.Recipes.Link(r)
    if link or not r.itemID then
        callback(link)
        return
    end
    UI.PrimeItem(r.itemID)
    local tries = 0
    local function Poll()
        tries = tries + 1
        link = KR.Recipes.Link(r)
        if link or tries >= 10 then
            callback(link)
        else
            KR:After(0.1, Poll)
        end
    end
    KR:After(0.1, Poll)
end

function UI.WhisperRecipe(m, r)
    if not r then
        UI.Whisper(m)
        return
    end
    UI.GetRecipeLink(r, function(link)
        UI.Whisper(m, "Could you craft " .. (link or r.name) .. " for me?")
    end)
end

function UI.InsertLink(link)
    if not link then return false end
    if ChatEdit_InsertLink then return ChatEdit_InsertLink(link) end
    return false
end

function UI.MemberTooltip(owner, m)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(UI.ColoredName(m))
    local main = KR.DB:MainOf(m)
    if main then
        GameTooltip:AddLine("Alt of " .. main, 0.8, 0.8, 0.8)
    else
        local alts = KR.DB:GetAlts(m.name)
        if #alts > 0 then
            local names = {}
            for i, alt in ipairs(alts) do names[i] = alt.name end
            GameTooltip:AddLine("Alts: " .. table.concat(names, ", "), 0.8, 0.8, 0.8, true)
        end
    end
    local classLine = "Level " .. (m.level or "?")
    if m.guildRank then classLine = classLine .. "  |cffffd100" .. m.guildRank .. "|r" end
    GameTooltip:AddLine(classLine, 1, 1, 1)
    if m.online then
        if m.zone and m.zone ~= "" then GameTooltip:AddLine(m.zone, 0.4, 1, 0.4) end
    else
        GameTooltip:AddLine("Offline - last seen " .. KR.FormatAgo(m.lastOnline), 0.6, 0.6, 0.6)
    end
    if m.note and m.note ~= "" then GameTooltip:AddLine("Note: " .. m.note, 0.9, 0.9, 0.7, true) end
    if m.version then
        GameTooltip:AddLine("Kor'kron Roster " .. m.version .. ", synced " .. KR.FormatAgo(m.lastSync), 0.6, 0.6, 0.6)
    else
        GameTooltip:AddLine("Not running Kor'kron Roster", 0.6, 0.6, 0.6)
    end
    GameTooltip:AddLine("Click for player card, right-click to whisper", 0, 1, 0)
    GameTooltip:Show()
end
