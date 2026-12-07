-- Santa's List: group warnings
-- Warns (red text mid-screen, raid warning sound, chat line) when a player
-- with a bad mark (rude, bigot, ninja looter or puller):
--   * invites you to a group,
--   * gets invited by you, or you ask to join them,
--   * joins your group, or is already in a group you join.
-- The warnings can't stop anything; they tell you in time to decline, leave
-- or kick.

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

local function CheckGroup()
    pending = false
    if not NL.Safe(IsInGroup) then
        wipe(known)
        quietNext = false
        return
    end
    local list = Members()
    if not list then
        return
    end
    local me = NL.MyKey()
    for _, name in ipairs(list) do
        local key = NL.Key(name)
        if key and key ~= me and not known[key] then
            known[key] = true
            if not quietNext then
                WarnIfBad(name, "is in your group", "warnJoin")
            end
        end
    end
    quietNext = false
end
NL.CheckGroup = CheckGroup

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
