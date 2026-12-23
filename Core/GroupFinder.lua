local _, KR = ...

local GroupFinder = {}
KR.GroupFinder = GroupFinder

local Comm = KR.Comm

GroupFinder.MAX_NOTE = 60
GroupFinder.NEAR = 5
GroupFinder.HOURS = { 1, 2, 4 }
GroupFinder.ACTIVITIES = {
    { key = "d", label = "Dungeon", phrase = "for a dungeon" },
    { key = "r", label = "Raid", phrase = "for a raid" },
    { key = "b", label = "Battleground", phrase = "for a battleground" },
    { key = "q", label = "Questing", phrase = "to quest" },
    { key = "a", label = "Anything", phrase = "for anything" },
}
GroupFinder.ROLES = {
    { key = "T", label = "Tank" },
    { key = "H", label = "Healer" },
    { key = "D", label = "DPS" },
}

local ACTIVITY = {}
for _, a in ipairs(GroupFinder.ACTIVITIES) do ACTIVITY[a.key] = a end

local MAX_SECONDS = 4 * 3600
local ASK_EVERY = 60
local OFFLINE_GRACE = 120

local mine, listed = nil, {}
local lastAsk = -ASK_EVERY

function GroupFinder.Roles(text)
    local out = {}
    for _, r in ipairs(GroupFinder.ROLES) do
        if string.find(text or "", r.key, 1, true) then out[#out + 1] = r.key end
    end
    return table.concat(out)
end

function GroupFinder.RolesText(roles)
    local names = {}
    for _, r in ipairs(GroupFinder.ROLES) do
        if string.find(roles, r.key, 1, true) then names[#names + 1] = r.label end
    end
    if #names <= 1 then return names[1] or "" end
    return table.concat(names, ", ", 1, #names - 1) .. " or " .. names[#names]
end

function GroupFinder.Activity(key)
    return ACTIVITY[key]
end

function GroupFinder.Near(m)
    local level = UnitLevel("player")
    return m ~= nil and m.level ~= nil and math.abs(m.level - level) <= GroupFinder.NEAR
end

local function Encode(l)
    return table.concat({ "LF", l.roles, l.what, math.max(1, math.floor(l.ends - GetTime())), l.note }, "^")
end

function GroupFinder.Mine()
    if mine and GetTime() >= mine.ends then mine = nil end
    return mine
end

function GroupFinder.List(what, roles, note, hours)
    roles = GroupFinder.Roles(roles)
    if not (ACTIVITY[what] and roles ~= "" and hours and hours > 0 and hours <= 4 and IsInGuild()) then return false end
    mine = { what = what, roles = roles, note = KR.Truncate(KR.CleanNote(note), GroupFinder.MAX_NOTE), ends = GetTime() + hours * 3600 }
    Comm:Send(Encode(mine), "ALERT")
    KR:Fire("DATA_UPDATED")
    return true
end

function GroupFinder.Unlist()
    if not mine then return end
    mine = nil
    Comm:Send("LFX", "ALERT")
    KR:Fire("DATA_UPDATED")
end

function GroupFinder.Request()
    if GetTime() - lastAsk < ASK_EVERY then return end
    lastAsk = GetTime()
    Comm:Send("LFQ", "NORMAL")
end

function GroupFinder.Get(name)
    local l = listed[name]
    if not l then return nil end
    local m = KR.DB:GetMember(name)
    local now = GetTime()
    if now >= l.ends or not m or (not m.online and now - l.heard > OFFLINE_GRACE) then
        listed[name] = nil
        return nil
    end
    return l
end

function GroupFinder.Listed()
    local out = {}
    for name in pairs(listed) do
        local m = GroupFinder.Get(name) and KR.DB:GetMember(name)
        if m then out[#out + 1] = m end
    end
    local me = GroupFinder.Mine() and KR.DB:GetMember(KR.PlayerName())
    if me then out[#out + 1] = me end
    return out
end

function GroupFinder.Invite(m)
    C_PartyInfo.InviteUnit((string.gsub(m.name, " ", "-")))
end

function GroupFinder.Listing(m)
    if KR.IsMe(m.name) then return GroupFinder.Mine() end
    return GroupFinder.Get(m.name)
end

local function Tell(name, m, l)
    if not (KR.db.settings.groupNotices and GroupFinder.Near(m)) then return end
    KR:Print("%s (level %d) is free as %s %s%s. See the Group Finder tab (/kr group).", KR.PlayerLink(name), m.level,
        GroupFinder.RolesText(l.roles), ACTIVITY[l.what].phrase, l.note ~= "" and (": \"" .. l.note .. "\"") or "")
end

Comm:RegisterHandler("LF", function(name, msg)
    local _, roles, what, seconds, note = strsplit("^", msg)
    seconds = tonumber(seconds)
    local m = KR.DB:GetMember(name)
    if not (m and ACTIVITY[what] and roles and roles ~= "" and GroupFinder.Roles(roles) == roles and seconds
        and seconds >= 1 and seconds <= MAX_SECONDS) then
        return
    end
    local new = GroupFinder.Get(name) == nil
    listed[name] = { what = what, roles = roles, note = KR.Truncate(KR.CleanNote(note), GroupFinder.MAX_NOTE),
        ends = GetTime() + seconds, heard = GetTime() }
    if new then Tell(name, m, listed[name]) end
    KR:Fire("DATA_UPDATED")
end)

Comm:RegisterHandler("LFX", function(name)
    if listed[name] then
        listed[name] = nil
        KR:Fire("DATA_UPDATED")
    end
end)

Comm:RegisterHandler("LFQ", function()
    if not GroupFinder.Mine() then return end
    KR:Debounce("groupFinderAnswer", 1 + math.random() * 3, function()
        local still = GroupFinder.Mine()
        if still then Comm:Send(Encode(still), "NORMAL") end
    end)
end)
