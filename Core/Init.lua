local ADDON_NAME, KR = ...

KorkronRoster = KR

local GetMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata

KR.name = ADDON_NAME
KR.version = (GetMetadata and GetMetadata(ADDON_NAME, "Version")) or "dev"
KR.PROTOCOL = 2
KR.COLOR = "c41f3b"
KR.TITLE = "|cffc41f3bKor'kron|r Roster"

local CHAT_TAG = "|cffc41f3bKor'kron Roster:|r "

local function Format(fmt, ...)
    local n = select("#", ...)
    if n == 0 then return tostring(fmt) end
    local args = { ... }
    for i = 1, n do args[i] = tostring(args[i]) end
    return string.format(fmt, unpack(args, 1, n))
end

function KR:Print(fmt, ...)
    DEFAULT_CHAT_FRAME:AddMessage(CHAT_TAG .. Format(fmt, ...))
end

function KR:Debug(fmt, ...)
    if not (self.db and self.db.settings and self.db.settings.debug) then return end
    DEFAULT_CHAT_FRAME:AddMessage("|cff888888[KR debug]|r " .. Format(fmt, ...))
end

function KR.Readable(value)
    return not (issecretvalue and issecretvalue(value))
end

function KR.Text(value)
    if type(value) == "string" and KR.Readable(value) then return value end
    return nil
end

KR.errors = {}

local function RecordError(err)
    err = tostring(err)
    for _, e in ipairs(KR.errors) do
        if e.message == err then
            e.count = e.count + 1
            return
        end
    end
    local first = #KR.errors == 0
    table.insert(KR.errors, { message = err, count = 1, time = time() })
    if #KR.errors > 20 then table.remove(KR.errors, 1) end
    if first and DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage(CHAT_TAG .. "something went wrong. If something isn't working, let an officer know.")
    end
end

local function Traceback(e)
    local stack = debugstack and debugstack(2, 4, 0)
    return tostring(e) .. (stack and ("\n" .. stack) or "")
end

function KR.Safe(fn, ...)
    local n = select("#", ...)
    local ok, result
    if n == 0 then
        ok, result = xpcall(fn, Traceback)
    else
        local args = { ... }
        ok, result = xpcall(function() return fn(unpack(args, 1, n)) end, Traceback)
    end
    if not ok then
        RecordError(result)
        return nil
    end
    return result
end

local eventFrame = CreateFrame("Frame")
local eventHandlers = {}

function KR:RegisterEvent(event, handler)
    if not eventHandlers[event] then
        if not pcall(eventFrame.RegisterEvent, eventFrame, event) then return false end
        eventHandlers[event] = {}
    end
    table.insert(eventHandlers[event], handler)
    return true
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local list = eventHandlers[event]
    if not list then return end
    for i = 1, #list do
        KR.Safe(list[i], ...)
    end
end)

local callbacks = {}

function KR:On(message, fn)
    callbacks[message] = callbacks[message] or {}
    table.insert(callbacks[message], fn)
end

function KR:Fire(message, ...)
    local list = callbacks[message]
    if not list then return end
    for i = 1, #list do
        KR.Safe(list[i], ...)
    end
end

function KR:After(delay, fn)
    if C_Timer and C_Timer.After then
        C_Timer.After(delay, function() KR.Safe(fn) end)
    else
        KR.Safe(fn)
    end
end

local debounceTokens = {}
function KR:Debounce(key, delay, fn)
    local token = (debounceTokens[key] or 0) + 1
    debounceTokens[key] = token
    self:After(delay, function()
        if debounceTokens[key] == token then fn() end
    end)
end

local throttleState = {}
function KR:Throttle(key, interval, fn)
    local st = throttleState[key]
    if not st then
        st = {}
        throttleState[key] = st
    end
    st.fn = fn
    if st.pending then return end
    st.pending = true
    local wait = math.max(0, (st.last or -interval) + interval - GetTime())
    self:After(wait, function()
        st.pending = false
        st.last = GetTime()
        st.fn()
    end)
end

local realmSuffix

local function RealmSuffix()
    if realmSuffix then return realmSuffix end
    local realm = GetNormalizedRealmName and GetNormalizedRealmName()
    if not realm or realm == "" then
        realm = string.gsub(GetRealmName() or "", "[%s%-']", "")
    end
    if realm == "" then return nil end
    realmSuffix = "-" .. realm
    return realmSuffix
end

function KR.NameKey(name)
    if not KR.Text(name) then return nil end
    name = strtrim(name)
    local suffix = RealmSuffix()
    if suffix and #name > #suffix and string.sub(name, -#suffix) == suffix then
        name = string.sub(name, 1, -#suffix - 1)
    end
    name = string.gsub(name, "[%s%-]+", " ")
    return name ~= "" and name or nil
end

function KR.FirstName(name)
    return name and (string.match(name, "^([^%s%-]+)") or name)
end

local playerKey

function KR.PlayerName()
    if playerKey then return playerKey end
    local candidates = {}
    if GetUnitName then
        local ok, n = pcall(GetUnitName, "player", true)
        if ok then candidates[#candidates + 1] = n end
    end
    if UnitNameUnmodified then candidates[#candidates + 1] = UnitNameUnmodified("player") end
    if UnitFullName then candidates[#candidates + 1] = (UnitFullName("player")) end
    for _, n in ipairs(candidates) do
        local key = KR.NameKey(n)
        if key and string.find(key, " ", 1, true) then
            playerKey = key
            return key
        end
    end
    return KR.NameKey(UnitName("player"))
end

function KR.HasFullPlayerName()
    return playerKey ~= nil or string.find(KR.PlayerName() or "", " ", 1, true) ~= nil
end

function KR.LearnPlayerName(key)
    if key and not playerKey and string.find(key, " ", 1, true) and KR.FirstName(key) == UnitName("player") then
        playerKey = key
        KR:Debug("Your full name is %s.", key)
        return true
    end
    return false
end

function KR.IsMe(name)
    return name ~= nil and name == KR.PlayerName()
end

function KR.CompareVersions(a, b)
    local pa, pb = {}, {}
    for n in string.gmatch(tostring(a or ""), "%d+") do pa[#pa + 1] = tonumber(n) end
    for n in string.gmatch(tostring(b or ""), "%d+") do pb[#pb + 1] = tonumber(n) end
    for i = 1, math.max(#pa, #pb) do
        local x, y = pa[i] or 0, pb[i] or 0
        if x ~= y then return x < y and -1 or 1 end
    end
    return 0
end

function KR.Truncate(s, n)
    if #s <= n then return s end
    while n > 0 and string.byte(s, n + 1) >= 128 and string.byte(s, n + 1) < 192 do n = n - 1 end
    return string.sub(s, 1, n)
end

function KR.CleanNote(s)
    return strtrim((string.gsub(tostring(s or ""), "[%^|\r\n]", "")))
end

function KR.PlayerLink(name)
    local m = KR.DB:GetMember(name)
    return "|Hplayer:" .. (m and m.whisperTarget or name) .. "|h[" .. name .. "]|h"
end

function KR.ClassColorHex(classTag)
    local c = (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[classTag]) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[classTag])
    if not c then return "ffffff" end
    return string.format("%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
end

function KR.ElapsedSeconds(years, months, days, hours)
    if KR.Readable(years) and KR.Readable(months) and KR.Readable(days) and KR.Readable(hours) and years then
        return (((years * 365) + (months * 30) + days) * 24 + hours) * 3600
    end
    return nil
end

function KR.FormatAgo(timestamp)
    if not timestamp or timestamp <= 0 then return "never" end
    local diff = math.max(0, time() - timestamp)
    if diff < 60 then return "just now" end
    if diff < 3600 then return math.floor(diff / 60) .. "m ago" end
    if diff < 86400 then return math.floor(diff / 3600) .. "h ago" end
    return math.floor(diff / 86400) .. "d ago"
end
