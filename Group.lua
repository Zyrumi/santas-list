-- Santa's List: group warnings
-- Warns (red text mid-screen, raid warning sound, chat line) when a player
-- with a bad mark (rude, bigot, ninja looter or puller):
--   * invites you to a group,
--   * gets invited by you, or you ask to join them,
--   * joins your group, or is already in a group you join.
-- The warnings can't stop anything; they tell you in time to decline, leave
-- or kick.
-- Also: when you join a group, one chat line names everyone in it who is on
-- your list (nice ones too). And when a group that was in a dungeon ends,
-- the "Rate your group" card (RateCard.lua) shows everyone you had in it.

local _, NL = ...

-- kind: the setting for this kind of warning (see NL.DEFAULTS). NL.Alert
-- checks the marks and settings.
local function WarnIfBad(name, what, kind)
    NL.Alert(name, what, kind)
end

-------------------------------------------------------------------------------
-- They invite you
-------------------------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("PARTY_INVITE_REQUEST")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("PLAYER_ENTERING_WORLD")

-------------------------------------------------------------------------------
-- You invite them / ask to join them
-------------------------------------------------------------------------------
-- Every invite goes through these: the /invite command, menus, Looking For
-- Group. The hook runs after the invite has gone out.

local function HookInvites()
    if C_PartyInfo then
        if C_PartyInfo.InviteUnit then
            hooksecurefunc(C_PartyInfo, "InviteUnit", function(name)
                WarnIfBad(name, "was just invited by you", "warnInvite")
            end)
        end
        if C_PartyInfo.RequestInviteFromUnit then
            hooksecurefunc(C_PartyInfo, "RequestInviteFromUnit", function(name)
                WarnIfBad(name, "leads the group you asked to join", "warnInvite")
            end)
        end
    end
    -- Old global name; on clients where it is just C_PartyInfo.InviteUnit
    -- the hook above already covers it.
    if type(InviteUnit) == "function" and not (C_PartyInfo and InviteUnit == C_PartyInfo.InviteUnit) then
        hooksecurefunc("InviteUnit", function(name)
            WarnIfBad(name, "was just invited by you", "warnInvite")
        end)
    end
end
HookInvites()

-------------------------------------------------------------------------------
-- Joins your group
-------------------------------------------------------------------------------
-- Compares the group with the last look. Anyone new with a bad mark gets a
-- warning; that also covers you joining a group they are already in. After a
-- loading screen or /reload the group is read quietly once, so the same
-- people don't warn again.

local known = {}        -- key -> true for everyone seen in the group
local quietNext = true  -- next read only remembers, no warnings
local pending = false

local function Members()
    local list = {}
    local inRaid = NL.Safe(IsInRaid)
    local count = NL.Safe(GetNumGroupMembers) or 0
    if NL.IsSecret(inRaid) or NL.IsSecret(count) then
        return nil
    end
    local prefix, n = "party", count - 1
    if inRaid then
        prefix, n = "raid", count
    end
    for i = 1, n do
        local name = NL.UnitPlayerName(prefix .. i)
        if name then
            list[#list + 1] = name
        end
    end
    return list
end

-- Everyone in this group since you joined it, and the dungeon it was in.
local mates, mateOrder, dungeon = {}, {}, nil

local function GroupEnded()
    local order, place = mateOrder, dungeon
    wipe(mates)
    mateOrder, dungeon = {}, nil
    if place and #order > 0 and NL.Get("rateCard") and NL.ShowRateCard then
        NL.ShowRateCard(order, place)
    end
end

local function InDungeon()
    local inside, kind = NL.Safe(IsInInstance)
    return inside == true and kind == "party"
end

local function Summary(names)
    local parts = {}
    for _, name in ipairs(names) do
        parts[#parts + 1] = name .. " (" .. (NL.MarkText(name) or "") .. ")"
    end
    NL.Print("In this group: " .. table.concat(parts, ", "))
end

local function CheckGroup()
    pending = false
    if not NL.Safe(IsInGroup) then
        wipe(known)
        quietNext = false
        GroupEnded()
        return
    end
    local list = Members()
    if not list then
        return
    end
    if InDungeon() then
        dungeon = NL.Here() or dungeon
    end
    local me = NL.MyKey()
    -- First look at a group you just joined: everyone in it is new.
    local justJoined = next(known) == nil
    local new = {}
    for _, name in ipairs(list) do
        local key = NL.Key(name)
        if key and key ~= me then
            if not mates[key] then
                mates[key] = true
                mateOrder[#mateOrder + 1] = name
            end
            if not known[key] then
                known[key] = true
                new[#new + 1] = name
            end
        end
    end
    if not quietNext then
        local listed = {}
        if justJoined and NL.Get("groupSummary") then
            for _, name in ipairs(new) do
                if NL.Entry(name) then
                    listed[#listed + 1] = name
                end
            end
        end
        -- The summary line names them, so the warnings skip their own chat line.
        for _, name in ipairs(new) do
            NL.Alert(name, "is in your group", "warnJoin", #listed > 0)
        end
        if #listed > 0 then
            Summary(listed)
        end
    end
    quietNext = false
end
NL.CheckGroup = CheckGroup

-- The others in your group now (empty when you are not in one).
function NL.GroupMates()
    if not NL.Safe(IsInGroup) then
        return {}
    end
    local me, out = NL.MyKey(), {}
    for _, name in ipairs(Members() or {}) do
        if NL.Key(name) ~= me then
            out[#out + 1] = name
        end
    end
    return out
end

events:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "PARTY_INVITE_REQUEST" then
        WarnIfBad(arg1, "invited you to a group", "warnInvite")
    elseif event == "PLAYER_ENTERING_WORLD" then
        -- arg1 = first login, arg2 = /reload: read the group quietly.
        if arg1 or arg2 then
            quietNext = true
        end
        if not pending then
            pending = true
            C_Timer.After(1, CheckGroup)
        end
    elseif event == "GROUP_ROSTER_UPDATE" then
        -- Comes in bursts while people join; look once per burst.
        if not pending then
            pending = true
            C_Timer.After(0.5, CheckGroup)
        end
    end
end)
