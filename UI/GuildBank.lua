local _, KR = ...

local UI, Style = KR.UI, KR.Style
local GuildBank = KR.GuildBank
local Pane = {}
UI.GuildBank = Pane

local ROW = 20
local MAX_COLUMNS = 10
local FILTER2_Y = -26
local HEAD_Y = -52
local LIST_Y = -74
local MONEY = GuildBank.MONEY
local COIN_ICON = "Interface\\Icons\\INV_Misc_Coin_01"

local pane, list
local headers, viewButtons = {}, {}
local filter = { person = "", item = "", what = "all", range = "all" }
local drilled = {}
local from, to

local function Lower(s)
    return string.lower(s or "")
end

local function Refresh()
    KR:Throttle("bankRefresh", 0.25, function() Pane:Refresh() end)
end

local Money = UI.Money

local function NetMoney(copper)
    if copper < 0 then return "|cffe0604f-|r" .. Money(-copper) end
    return Money(copper)
end

local function Num(n, color)
    if n == 0 then return "|cff5555550|r" end
    return color .. n .. "|r"
end

local function Net(n)
    if n > 0 then return "|cff40ff40+" .. n .. "|r" end
    return Num(n, "|cffe0604f")
end

local function ItemText(e)
    local _, link = KR.Recipes.ItemInfo(e.item)
    if not link then UI.PrimeItem(e.item) end
    return UI.ItemColor(link) .. e.iname .. "|r", KR.Recipes.Icon({ itemID = e.item })
end

local function ItemLink(e)
    local _, link = KR.Recipes.ItemInfo(e.item)
    return link
end

local function DayStart(t, back)
    local d = date("*t", t)
    return time({ year = d.year, month = d.month, day = d.day - (back or 0), hour = 0 })
end

local function DayEnd(t)
    local d = date("*t", t)
    return time({ year = d.year, month = d.month, day = d.day + 1, hour = 0 }) - 1
end

local function MonthStart(t, back)
    local d = date("*t", t)
    return time({ year = d.year, month = d.month - (back or 0), day = 1, hour = 0 })
end

local RANGES = {
    { key = "today", label = "Today", bounds = function(now) return DayStart(now), DayEnd(now) end },
    { key = "yesterday", label = "Yesterday", bounds = function(now) return DayStart(now, 1), DayStart(now) - 1 end },
    { key = "week", label = "Last 7 days", bounds = function(now) return DayStart(now, 6), DayEnd(now) end },
    { key = "days30", label = "Last 30 days", bounds = function(now) return DayStart(now, 29), DayEnd(now) end },
    { key = "month", label = "This month", bounds = function(now) return MonthStart(now), DayEnd(now) end },
    { key = "lastMonth", label = "Last month", bounds = function(now) return MonthStart(now, 1), MonthStart(now) - 1 end },
    { key = "all", label = "All time", bounds = function() return nil, nil end },
}

local WHAT = {
    { key = "all", label = "Items and gold" },
    { key = "items", label = "All items", items = true },
    { key = "itemIn", label = "Items put in", items = true, kinds = { deposit = true } },
    { key = "itemOut", label = "Items taken out", items = true, kinds = { withdraw = true } },
    { key = "moves", label = "Items moved", items = true, kinds = { move = true } },
    { key = "gold", label = "All gold", gold = true },
    { key = "goldIn", label = "Gold put in", gold = true, kinds = { deposit = true, depositSummary = true } },
    { key = "goldOut", label = "Gold taken out", gold = true, kinds = { withdraw = true, repair = true, withdrawForTab = true } },
}

local ACTION = {
    deposit = "|cff40ff40deposited|r",
    withdraw = "|cffff8040withdrew|r",
    move = "|cffaaaaaamoved|r",
    repair = "|cffff8040withdrew for repairs|r",
    withdrawForTab = "|cffff8040withdrew for a tab|r",
    buyTab = "|cffaaaaaabought a bank tab|r",
    depositSummary = "|cff40ff40deposited|r",
}

local function Find(options, key)
    for _, o in ipairs(options) do
        if o.key == key then return o end
    end
end

local function ParseWhen(text, isEnd)
    local m, d, y, rest = string.match(text, "^%s*(%d+)/(%d+)/?(%d*)%s*(.-)%s*$")
    m, d, y = tonumber(m), tonumber(d), tonumber(y)
    if not (m and d) or m < 1 or m > 12 or d < 1 or d > 31 then return nil end
    if not y then
        y = date("*t").year
    elseif y < 100 then
        y = 2000 + y
    end
    local hour
    if rest ~= "" then
        local h, half = string.match(Lower(rest), "^(%d+)[:%d]*%s*([ap]?)m?$")
        hour = tonumber(h)
        if not hour or hour > 23 or (half ~= "" and (hour < 1 or hour > 12)) then return nil end
        if half == "p" and hour < 12 then hour = hour + 12 elseif half == "a" and hour == 12 then hour = 0 end
    end
    local t = { year = y, month = m, day = d, hour = hour or 0 }
    if not isEnd then return time(t) end
    if hour then t.hour = hour + 1 else t.day = d + 1 end
    return time(t) - 1
end

local function BoxText(t)
    return t and (string.gsub(string.lower(date("%m/%d/%y %I%p", t)), " 0", " ")) or ""
end

local function Bounds()
    if filter.range == "custom" then return filter.from, filter.to end
    return Find(RANGES, filter.range).bounds(time())
end

local function StreamWanted(stream)
    local what = Find(WHAT, filter.what)
    if (what.items and stream == MONEY) or (what.gold and stream ~= MONEY) then return false end
    return not filter.tab or stream == filter.tab
end

local function InRange(at)
    return (not from or at >= from) and (not to or at <= to)
end

local function TextWanted(value, key)
    local want = filter[key]
    if want == "" then return true end
    if not value then return false end
    value = Lower(value)
    if want == drilled[key] then return value == want end
    return string.find(value, want, 1, true) ~= nil
end

local function Wanted(e)
    local kinds = Find(WHAT, filter.what).kinds
    if kinds and not kinds[e.kind] then return false end
    return TextWanted(e.name, "person") and TextWanted(e.iname, "item") and InRange(e.at)
end

local function Lines()
    local logs, pos, out = GuildBank.Logs(), {}, {}
    for stream, log in pairs(logs) do
        if StreamWanted(stream) then pos[stream] = #log end
    end
    while true do
        local pick, pickAt
        for stream, k in pairs(pos) do
            local at = k > 0 and logs[stream][k].at
            if at and (not pick or at > pickAt or (at == pickAt and stream > pick)) then pick, pickAt = stream, at end
        end
        if not pick then break end
        local e = logs[pick][pos[pick]]
        pos[pick] = pos[pick] - 1
        if Wanted(e) then out[#out + 1] = { e = e, stream = pick, at = e.at } end
        if e.gap and InRange(e.at) then out[#out + 1] = { gap = true, stream = pick, at = e.at } end
    end
    return out
end

local function NewTotals(t)
    t.itemsIn, t.itemsOut, t.goldIn, t.goldOut, t.lines = 0, 0, 0, 0, 0
    return t
end

local function Count(t, e)
    local dir = GuildBank.Direction(e)
    t.lines = t.lines + 1
    if dir == "in" then
        if e.item then t.itemsIn = t.itemsIn + e.count else t.goldIn = t.goldIn + e.amount end
    elseif dir == "out" then
        if e.item then t.itemsOut = t.itemsOut + e.count else t.goldOut = t.goldOut + e.amount end
    end
    return dir
end

local function Group(lines, keyOf, make, add)
    local by, out = {}, {}
    for _, r in ipairs(lines) do
        local key = not r.gap and keyOf(r.e)
        if key then
            local t = by[key]
            if not t then
                t = NewTotals(make(r.e))
                by[key] = t
                out[#out + 1] = t
            end
            add(t, r.e, Count(t, r.e))
        end
    end
    return out
end

local function People(lines)
    return Group(lines, function(e) return e.name end,
        function(e) return { name = e.name, last = 0 } end,
        function(t, e) t.last = math.max(t.last, e.at) end)
end

local function Top(counts)
    local best, most = nil, 0
    for name, n in pairs(counts) do
        if n > most or (n == most and best and name < best) then best, most = name, n end
    end
    return best and (UI.PersonText(best) .. " |cff9d9d9d(" .. most .. ")|r") or "|cff555555-|r", best
end

local function Items(lines)
    local out = Group(lines, function(e) return e.item end,
        function(e) return { item = e.item, iname = e.iname, givers = {}, takers = {} } end,
        function(t, e, dir)
            local counts = (dir == "in" and t.givers) or (dir == "out" and t.takers)
            if counts then counts[e.name] = (counts[e.name] or 0) + e.count end
        end)
    for _, t in ipairs(out) do
        t.giver, t.giverName = Top(t.givers)
        t.taker, t.takerName = Top(t.takers)
    end
    return out
end

local function Days(lines)
    return Group(lines, function(e) return date("%Y%m%d", e.at) end,
        function(e) return { day = DayStart(e.at), people = {}, nPeople = 0 } end,
        function(t, e)
            if not t.people[e.name] then
                t.people[e.name] = true
                t.nPeople = t.nPeople + 1
            end
        end)
end

local function ShowView(key)
    KR.db.settings.bankView = key
    Pane:Refresh()
    list:ScrollToTop()
end

local function DrillBox(key, text)
    if not text then return end
    drilled[key] = Lower(text)
    pane[key]:SetText(text)
end

local function DrillTo(person, iname, what)
    DrillBox("person", person)
    DrillBox("item", iname)
    filter.what = what or filter.what
    ShowView("log")
end

local function DrillDay(day, what)
    filter.range, filter.from, filter.to = "custom", day, DayEnd(day)
    DrillTo(nil, nil, what)
end

local function DrillTip(cell)
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Click to see these lines in the Log.", 0, 1, 0)
    GameTooltip:Show()
end

local function PersonClick(name, button)
    if button == "RightButton" then
        local m = KR.DB:GetMember(name)
        if m then UI.MemberCard:Open(m) end
    else
        DrillTo(name)
    end
end

local function PersonTip(cell, name, verb)
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:AddLine(UI.PersonText(name))
    GameTooltip:AddLine("Click to " .. verb .. ".", 0, 1, 0)
    if KR.DB:GetMember(name) then GameTooltip:AddLine("Right-click for the player card.", 0, 1, 0) end
    GameTooltip:Show()
end

local function ItemClick(e, button)
    if IsModifiedClick and IsModifiedClick("CHATLINK") then
        UI.InsertLink(ItemLink(e))
    elseif button ~= "RightButton" then
        DrillTo(nil, e.iname)
    end
end

local function ItemTip(cell, e)
    UI.ItemTooltip(cell, { itemID = e.item, name = e.iname })
end

local function GapTip(cell, r)
    GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Lines may be missing here", 0.88, 0.38, 0.31)
    GameTooltip:AddLine("The game only keeps the newest lines of each bank log. Before this one, more changed in "
        .. GuildBank.TabName(r.stream) .. " than the game kept between two looks by someone running Kor'kron Roster, "
        .. "so what happened in between may be gone.", 1, 1, 1, true)
    GameTooltip:Show()
end

local function TabText(r)
    local e = r.e
    if e and e.kind == "move" then
        return GuildBank.TabName(e.from) .. " |cff9d9d9d>|r " .. GuildBank.TabName(e.to)
    end
    return GuildBank.TabName(r.stream)
end

local LOG_COLUMNS = {
    {
        id = "at", title = "When", width = 110, value = function(r) return r.at end,
        text = function(r) return "|cffaaaaaa" .. UI.HourText(r.at) .. "|r" end,
    },
    {
        id = "name", title = "Who", width = 170,
        text = function(r) return r.e and UI.PersonText(r.e.name) or "" end,
        tip = function(cell, r) if r.e then PersonTip(cell, r.e.name, "show only their lines") end end,
        click = function(r, button) if r.e then PersonClick(r.e.name, button) end end,
    },
    {
        id = "kind", title = "Did", width = 130,
        text = function(r) return r.e and ACTION[r.e.kind] or "" end,
    },
    {
        id = "what", title = "What", width = 330,
        text = function(r)
            if r.gap then return "|cffe0604fLines may be missing here|r" end
            if r.e.item then return ItemText(r.e) end
            return Money(r.e.amount), COIN_ICON
        end,
        tip = function(cell, r)
            if r.gap then GapTip(cell, r) elseif r.e.item then ItemTip(cell, r.e) end
        end,
        click = function(r, button) if r.e and r.e.item then ItemClick(r.e, button) end end,
    },
    {
        id = "count", title = "Count", width = 60, align = "CENTER",
        text = function(r) return (r.e and r.e.item) and ("|cffffffffx" .. r.e.count .. "|r") or "" end,
    },
    {
        id = "tab", title = "Bank tab", width = 170,
        text = function(r) return "|cffcfc5b4" .. TabText(r) .. "|r" end,
    },
}

local function TotalColumns(first, extra)
    local columns = { first }
    local function Add(id, title, width, what, text)
        columns[#columns + 1] = { id = id, title = title, width = width, align = "CENTER", what = what,
            value = function(t) return t[id] end, text = text }
    end
    Add("itemsIn", "Items in", 80, "itemIn", function(t) return Num(t.itemsIn, "|cff40ff40") end)
    Add("itemsOut", "Items out", 80, "itemOut", function(t) return Num(t.itemsOut, "|cffff8040") end)
    columns[#columns + 1] = { id = "itemNet", title = "Items net", width = 80, align = "CENTER", what = "items",
        value = function(t) return t.itemsIn - t.itemsOut end, text = function(t) return Net(t.itemsIn - t.itemsOut) end }
    Add("goldIn", "Gold in", 120, "goldIn", function(t) return Money(t.goldIn) end)
    Add("goldOut", "Gold out", 120, "goldOut", function(t) return Money(t.goldOut) end)
    columns[#columns + 1] = { id = "goldNet", title = "Gold net", width = 120, align = "CENTER", what = "gold",
        value = function(t) return t.goldIn - t.goldOut end, text = function(t) return NetMoney(t.goldIn - t.goldOut) end }
    Add("lines", "Lines", 60, nil, function(t) return "|cffffffff" .. t.lines .. "|r" end)
    for _, col in ipairs(extra or {}) do columns[#columns + 1] = col end
    return columns
end

local PEOPLE_COLUMNS = TotalColumns({
    id = "name", title = "Name", width = 190, asc = true,
    value = function(t) return Lower(t.name) end,
    text = function(t) return UI.PersonText(t.name) end,
    tip = function(cell, t) PersonTip(cell, t.name, "see their lines") end,
    click = function(t, button) PersonClick(t.name, button) end,
}, {
    {
        id = "last", title = "Last seen", width = 110, value = function(t) return t.last end,
        text = function(t) return "|cffaaaaaa" .. UI.HourText(t.last) .. "|r" end,
    },
})

local ITEM_COLUMNS = {
    {
        id = "iname", title = "Item", width = 260, asc = true,
        value = function(t) return Lower(t.iname) end,
        text = ItemText,
        tip = ItemTip,
        click = ItemClick,
    },
}
for _, col in ipairs({
    { id = "itemsIn", title = "Put in", what = "itemIn", value = function(t) return t.itemsIn end, text = function(t) return Num(t.itemsIn, "|cff40ff40") end },
    { id = "itemsOut", title = "Taken out", what = "itemOut", value = function(t) return t.itemsOut end, text = function(t) return Num(t.itemsOut, "|cffff8040") end },
    { id = "itemNet", title = "Net", what = "items", value = function(t) return t.itemsIn - t.itemsOut end, text = function(t) return Net(t.itemsIn - t.itemsOut) end },
}) do
    col.width, col.align = 80, "CENTER"
    ITEM_COLUMNS[#ITEM_COLUMNS + 1] = col
end
ITEM_COLUMNS[#ITEM_COLUMNS + 1] = {
    id = "giver", title = "Most put in by", width = 220, text = function(t) return t.giver end,
    click = function(t) DrillTo(t.giverName, t.iname, "itemIn") end,
}
ITEM_COLUMNS[#ITEM_COLUMNS + 1] = {
    id = "taker", title = "Most taken by", width = 220, text = function(t) return t.taker end,
    click = function(t) DrillTo(t.takerName, t.iname, "itemOut") end,
}

local DAY_COLUMNS = TotalColumns({
    id = "day", title = "Day", width = 130, value = function(t) return t.day end,
    text = function(t) return "|cffffffff" .. date("%a %m/%d/%y", t.day) .. "|r" end,
}, {
    {
        id = "nPeople", title = "People", width = 70, align = "CENTER", value = function(t) return t.nPeople end,
        text = function(t) return "|cffffffff" .. t.nPeople .. "|r" end,
    },
})

local PANELS = { UI.BankStock, UI.BankConsumables }

local VIEWS = {
    UI.BankStock.VIEW,
    UI.BankConsumables.CONSUMABLES,
    UI.BankConsumables.GATHER,
    { key = "log", label = "Log", columns = LOG_COLUMNS, rows = function(lines) return lines end, sort = { key = "at", asc = false } },
    {
        key = "people", label = "People", columns = PEOPLE_COLUMNS, rows = People, sort = { key = "lines", asc = false },
        tiebreak = function(a, b) return a.name < b.name end,
    },
    {
        key = "items", label = "Items", columns = ITEM_COLUMNS, rows = Items, sort = { key = "itemsIn", asc = false },
        tiebreak = function(a, b)
            if a.iname ~= b.iname then return Lower(a.iname) < Lower(b.iname) end
            return a.item < b.item
        end,
    },
    {
        key = "days", label = "Days", columns = DAY_COLUMNS, rows = Days, sort = { key = "day", asc = false },
        tiebreak = function(a, b) return a.day > b.day end,
    },
}

local DRILL = {
    people = function(t, col) DrillTo(t.name, nil, col.what) end,
    items = function(t, col) DrillTo(nil, t.iname, col.what) end,
    days = function(t, col) DrillDay(t.day, col.what) end,
}

local function CurrentView()
    local view = Find(VIEWS, KR.db.settings.bankView) or VIEWS[1]
    if view.everyone or GuildBank.CanView() then return view end
    return VIEWS[1]
end

local function Column(view, id)
    for _, col in ipairs(view.columns) do
        if col.id == id and col.value then return col end
    end
end

local function SortState(view)
    local s = KR.db.settings.bankSort[view.key]
    if type(s) ~= "table" or not Column(view, s.key) then
        s = { key = view.sort.key, asc = view.sort.asc }
        KR.db.settings.bankSort[view.key] = s
    end
    return s
end

local function Sort(view, rows)
    local s = SortState(view)
    if view.key == "log" then
        if s.asc then
            for i = 1, math.floor(#rows / 2) do rows[i], rows[#rows + 1 - i] = rows[#rows + 1 - i], rows[i] end
        end
        return
    end
    local get, tiebreak = Column(view, s.key).value, view.tiebreak
    local value = {}
    for _, r in ipairs(rows) do value[r] = get(r) end
    table.sort(rows, function(a, b)
        local va, vb = value[a], value[b]
        if va ~= vb then
            if s.asc then return va < vb end
            return va > vb
        end
        return tiebreak(a, b)
    end)
end

local function CellEnter(cell)
    cell:GetParent().highlight:Show()
    if not (cell.col and cell.item) then return end
    if cell.col.tip then
        KR.Safe(cell.col.tip, cell, cell.item)
    elseif cell.col.click or DRILL[CurrentView().key] then
        DrillTip(cell)
    end
end

local function CellLeave(cell)
    cell:GetParent().highlight:Hide()
    GameTooltip:Hide()
end

local function CellClick(cell, button)
    local col, item = cell.col, cell.item
    if not (col and item) then return end
    if col.click then
        KR.Safe(col.click, item, button)
    elseif button ~= "RightButton" and DRILL[CurrentView().key] then
        KR.Safe(DRILL[CurrentView().key], item, col)
    end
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
    local view = CurrentView()
    if row.layout ~= view.key then
        local x = 0
        for i, cell in ipairs(row.cells) do
            local col = view.columns[i]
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
        row.layout = view.key
    end
    for i, col in ipairs(view.columns) do
        local cell = row.cells[i]
        cell.col, cell.item = col, item
        local text, icon = col.text(item)
        UI.SetCell(cell, col.align or "LEFT", text, icon)
    end
end

local function UpdateHeaders(view)
    local s = SortState(view)
    local x = 0
    for i, hdr in ipairs(headers) do
        local col = view.columns[i]
        if col then
            hdr:ClearAllPoints()
            hdr:SetPoint("TOPLEFT", pane, "TOPLEFT", x, HEAD_Y)
            hdr:SetWidth(col.width)
            hdr.col = col
            hdr.text:SetJustifyH(col.align or "LEFT")
            local arrow = ""
            if s.key == col.id then arrow = s.asc and " |cffffffff^|r" or " |cffffffffv|r" end
            hdr.text:SetText("|cffffd100" .. col.title .. "|r" .. arrow)
            hdr:Show()
            x = x + col.width + 2
        else
            hdr:Hide()
        end
    end
end

local function HeaderClick(hdr)
    if not hdr.col.value then return end
    local s = SortState(CurrentView())
    if s.key == hdr.col.id then
        s.asc = not s.asc
    else
        s.key, s.asc = hdr.col.id, hdr.col.asc and true or false
    end
    Pane:Refresh()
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

local function Box(width, placeholder, name)
    local box = UI.EditBox(pane, width, name)
    box.placeholder = box:CreateFontString(nil, "OVERLAY", "KorkronRosterFontDisableSmall")
    box.placeholder:SetPoint("LEFT", 6, 0)
    box.placeholder:SetText(placeholder)
    box:HookScript("OnEditFocusGained", function(self) self.placeholder:Hide() end)
    box:HookScript("OnEditFocusLost", function(self) self.placeholder:SetShown(self:GetText() == "") end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    return box
end

local function SearchBox(width, placeholder, name, key)
    local box = Box(width, placeholder, name)
    box:SetScript("OnTextChanged", function(self)
        filter[key] = Lower(strtrim(self:GetText() or ""))
        self.placeholder:SetShown(self:GetText() == "" and not self:HasFocus())
        list:ScrollToTop()
        Refresh()
    end)
    box:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
    return box
end

local function SetBound(box, isEnd)
    local text = strtrim(box:GetText() or "")
    local at
    if text ~= "" then
        at = ParseWhen(text, isEnd)
        if not at then
            box:SetText(BoxText(isEnd and to or from))
            return
        end
    end
    if at == (isEnd and to or from) then return end
    filter.from, filter.to = from, to
    if isEnd then filter.to = at else filter.from = at end
    filter.range = (filter.from or filter.to) and "custom" or "all"
    Pane:Refresh()
end

local function DateBox(width, placeholder, name, isEnd)
    local box = Box(width, placeholder, name)
    box:HookScript("OnEditFocusLost", function(self) KR.Safe(SetBound, self, isEnd) end)
    box:SetScript("OnEscapePressed", function(self)
        self:SetText(BoxText(isEnd and to or from))
        self:ClearFocus()
    end)
    box:SetScript("OnTextChanged", function(self)
        self.placeholder:SetShown(self:GetText() == "" and not self:HasFocus())
    end)
    box:SetScript("OnEnter", function(self)
        Tip(self, placeholder, "Type a date like 11/20 or 11/20/26, with an hour if you like (11/20 8pm), then press Enter. Leave it empty for no limit.")
    end)
    box:SetScript("OnLeave", HideTip)
    return box
end

local function MenuButton(width, onClick)
    local btn = UI.Button(pane, width)
    btn:SetScript("OnClick", function(self) KR.Safe(onClick, self) end)
    return btn
end

local function ShowWhatMenu(anchor)
    local options = {}
    for _, w in ipairs(WHAT) do options[#options + 1] = { label = w.label, key = w.key, selected = filter.what == w.key } end
    UI.ShowMenu(anchor, options, function(opt)
        filter.what = opt.key
        Pane:Refresh()
    end)
end

local function ShowTabMenu(anchor)
    local options = { { label = "All bank tabs", selected = filter.tab == nil } }
    local tabs = {}
    for stream in pairs(GuildBank.Logs()) do
        if stream ~= MONEY then tabs[#tabs + 1] = stream end
    end
    table.sort(tabs)
    for _, stream in ipairs(tabs) do
        options[#options + 1] = { label = GuildBank.TabName(stream), stream = stream, selected = filter.tab == stream }
    end
    UI.ShowMenu(anchor, options, function(opt)
        filter.tab = opt.stream
        Pane:Refresh()
    end)
end

local function ShowRangeMenu(anchor)
    local options = {}
    for _, r in ipairs(RANGES) do options[#options + 1] = { label = r.label, key = r.key, selected = filter.range == r.key } end
    UI.ShowMenu(anchor, options, function(opt)
        filter.range = opt.key
        Pane:Refresh()
    end)
end

local function ClearFilters()
    filter.what, filter.tab, filter.range = "all", nil, "all"
    pane.person:SetText("")
    pane.item:SetText("")
    Pane:Refresh()
end

local function BuildFilters()
    local prev
    for _, v in ipairs(VIEWS) do
        local btn = UI.Button(pane, v.width or 64)
        if prev then btn:SetPoint("LEFT", prev, "RIGHT", 4, 0) else btn:SetPoint("TOPLEFT", 0, 0) end
        btn:SetText(v.label)
        btn.view, btn.everyone = v.key, v.everyone
        btn:SetScript("OnClick", function() KR.Safe(ShowView, v.key) end)
        viewButtons[#viewButtons + 1] = btn
        prev = btn
    end

    pane.person = SearchBox(150, "Person", "KorkronBankPerson", "person")
    pane.person:SetPoint("LEFT", prev, "RIGHT", 16, 0)
    pane.item = SearchBox(150, "Item", "KorkronBankItem", "item")
    pane.item:SetPoint("LEFT", pane.person, "RIGHT", 8, 0)
    pane.what = MenuButton(130, ShowWhatMenu)
    pane.what:SetPoint("LEFT", pane.item, "RIGHT", 8, 0)
    pane.tab = MenuButton(130, ShowTabMenu)
    pane.tab:SetPoint("LEFT", pane.what, "RIGHT", 4, 0)
    local clear = UI.Button(pane, 60)
    clear:SetPoint("LEFT", pane.tab, "RIGHT", 8, 0)
    clear:SetText("Clear")
    clear:SetScript("OnClick", function() KR.Safe(ClearFilters) end)
    clear:SetScript("OnEnter", function(self) Tip(self, "Clear", "Show everything again: every person, item, bank tab and date.") end)
    clear:SetScript("OnLeave", HideTip)

    pane.range = MenuButton(120, ShowRangeMenu)
    pane.range:SetPoint("TOPLEFT", 0, FILTER2_Y)
    pane.from = DateBox(110, "From", "KorkronBankFrom", false)
    pane.from:SetPoint("LEFT", pane.range, "RIGHT", 8, 0)
    pane.to = DateBox(110, "To", "KorkronBankTo", true)
    pane.to:SetPoint("LEFT", pane.from, "RIGHT", 6, 0)

    local summary = CreateFrame("Button", nil, pane)
    summary:SetPoint("TOPLEFT", pane.to, "TOPRIGHT", 16, 0)
    summary:SetPoint("BOTTOMRIGHT", pane, "TOPRIGHT", -4, FILTER2_Y - 20)
    summary.text = summary:CreateFontString(nil, "OVERLAY", "KorkronRosterFontHighlightSmall")
    summary.text:SetAllPoints()
    summary.text:SetJustifyH("LEFT")
    summary.text:SetWordWrap(false)
    summary:SetScript("OnEnter", function(self)
        Tip(self, "Guild bank history", "Copied from the game's guild bank logs whenever someone running Kor'kron Roster "
            .. "opens the guild bank, and kept after the game drops them. Times are to the nearest hour. The game only "
            .. "keeps the newest lines of each tab's log, so a busy tab can lose lines if nobody with the addon opens the "
            .. "bank in time; those spots are marked in the Log." .. (self.since and ("\n\nKept since " .. self.since .. ".") or ""))
    end)
    summary:SetScript("OnLeave", HideTip)
    pane.summary = summary

    pane.history = { pane.person, pane.item, pane.what, pane.tab, clear, pane.range, pane.from, pane.to, summary }
    for _, panel in ipairs(PANELS) do
        panel:Build(pane, function(top)
            if top then list:ScrollToTop() end
            Refresh()
        end)
    end
end

local function BuildList()
    local C = Style.COLOR
    for i = 1, MAX_COLUMNS do
        local hdr = CreateFrame("Button", nil, pane)
        hdr:SetHeight(20)
        hdr.bg = hdr:CreateTexture(nil, "BACKGROUND")
        hdr.bg:SetAllPoints()
        hdr.bg:SetColorTexture(C.button[1], C.button[2], C.button[3], 0.9)
        local line = hdr:CreateTexture(nil, "BORDER")
        line:SetPoint("BOTTOMLEFT")
        line:SetPoint("BOTTOMRIGHT")
        line:SetHeight(1)
        line:SetColorTexture(C.iron[1], C.iron[2], C.iron[3], 1)
        local hl = hdr:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.08)
        hdr.text = hdr:CreateFontString(nil, "OVERLAY", "KorkronRosterFontNormalSmall")
        hdr.text:SetPoint("LEFT", 4, 0)
        hdr.text:SetPoint("RIGHT", -4, 0)
        hdr:SetScript("OnClick", function(self) KR.Safe(HeaderClick, self) end)
        headers[i] = hdr
    end

    list = UI.CreateList(pane, "KorkronBankList", ROW, CreateRow, UpdateRow)
    list:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, LIST_Y)
    list:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", 0, 0)

    pane.empty = list:CreateFontString(nil, "OVERLAY", "KorkronRosterFontDisable")
    pane.empty:SetPoint("CENTER", list, "CENTER", 0, 0)
    pane.empty:SetWidth(520)
end

function Pane:Attach(parent)
    pane = CreateFrame("Frame", "KorkronGuildBank", parent)
    pane:SetPoint("TOPLEFT", parent, "TOPLEFT", 14, Style.TOP - 30)
    pane:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -12, 30)
    pane:Hide()
    BuildFilters()
    BuildList()
end

function Pane:SetShown(shown)
    if pane then pane:SetShown(shown) end
end

local function Oldest()
    local oldest
    for _, log in pairs(GuildBank.Logs()) do
        if log[1] and (not oldest or log[1].at < oldest) then oldest = log[1].at end
    end
    return oldest
end

local function UpdateSummary(lines, oldest)
    local totals, gaps = NewTotals({}), 0
    for _, r in ipairs(lines) do
        if r.gap then gaps = gaps + 1 else Count(totals, r.e) end
    end
    local text = string.format("%d lines  |  items |cff40ff40%d in|r, |cffff8040%d out|r  |  gold %s in, %s out",
        totals.lines, totals.itemsIn, totals.itemsOut, Money(totals.goldIn), Money(totals.goldOut))
    if gaps > 0 then
        text = text .. "  |  |cffe0604f" .. gaps .. (gaps == 1 and " spot" or " spots") .. " where lines may be missing|r"
    end
    pane.summary.text:SetText(text)
    pane.summary.since = oldest and UI.HourText(oldest)
end

local function UpdateFilters(view)
    local officer = GuildBank.CanView()
    local last
    for _, btn in ipairs(viewButtons) do
        local shown = officer or btn.everyone
        btn:SetShown(shown)
        if shown then last = btn end
        Style.SetButtonKind(btn, btn.view == view.key)
    end
    for _, w in ipairs(pane.history) do w:SetShown(not view.panel) end
    for _, panel in ipairs(PANELS) do panel:Update(view.panel == panel and view or nil, last) end
    if view.panel then return end
    pane.what:SetText(Find(WHAT, filter.what).label)
    pane.tab:SetText(filter.tab and GuildBank.TabName(filter.tab) or "All bank tabs")
    pane.range:SetText(filter.range == "custom" and "Custom dates" or Find(RANGES, filter.range).label)
    if not pane.from:HasFocus() then pane.from:SetText(BoxText(from)) end
    if not pane.to:HasFocus() then pane.to:SetText(BoxText(to)) end
end

local function HistoryRows(view)
    from, to = Bounds()
    local lines = Lines()
    local oldest = Oldest()
    UpdateSummary(lines, oldest)
    return view.rows(lines), oldest and "Nothing matches these filters." or
        "Nothing saved yet. The guild bank's logs are copied the next time you or a guildmate running Kor'kron Roster opens the guild bank."
end

function Pane:Refresh()
    if not pane or not pane:IsShown() then return end
    local view = CurrentView()
    local rows, empty
    if view.panel then
        rows, empty = view.panel.Rows(view), view.panel.EmptyText(view)
    else
        rows, empty = HistoryRows(view)
    end
    Sort(view, rows)
    UpdateFilters(view)
    UpdateHeaders(view)
    list:SetItems(rows)
    pane.empty:SetShown(#rows == 0)
    pane.empty:SetText(empty)
end
