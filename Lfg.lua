-- Santa's List: Looking For Group
--   * Listing rows: marks of anyone in that group after the level, e.g.
--     "Looter, Nice".
--   * Hovering a listing: a small box to the RIGHT of the game's group box
--     lists each marked player. (Right, so it never covers other addons'
--     boxes that sit under the game's box.)
--   * Whispering a group's leader or inviting from a listing warns when the
--     group has a player with a bad mark.
-- The group finder loads on demand, so the hooks wait for it.

local _, NL = ...

local LFG_ADDON = "Blizzard_GroupFinder_VanillaStyle"

local function Text(v)
    if NL.IsSecret(v) or type(v) ~= "string" or v == "" then
        return nil
    end
    return v
end

-- Names of everyone in a listing, leader first. Names the game hides are
-- skipped.
function NL.ListingNames(resultID)
    local names, seen = {}, {}
    local function Add(name)
        name = NL.Plain(Text(name))
        local key = name and name:lower()
        if key and not seen[key] then
            seen[key] = true
            names[#names + 1] = name
        end
    end
    local info = NL.Safe(C_LFGList.GetSearchResultInfo, resultID)
    if type(info) ~= "table" then
        return names
    end
    Add(info.leaderName)
    local count = info.numMembers
    if NL.IsSecret(count) or type(count) ~= "number" then
        return names
    end
    for i = 1, math.min(count, 40) do
        local member = NL.Safe(C_LFGList.GetSearchResultPlayerInfo, resultID, i)
        if type(member) == "table" then
            Add(member.name)
        end
    end
    return names
end

-- Marked players of a listing: { {name=, text=}, ... }, anyBad.
local function Marked(resultID)
    local list, anyBad = {}, false
    for _, name in ipairs(NL.ListingNames(resultID)) do
        local text = NL.MarkText(name)
        if text then
            list[#list + 1] = { name = name, text = text }
            anyBad = anyBad or NL.IsBad(name)
        end
    end
    return list, anyBad
end
NL.ListingMarked = Marked

-------------------------------------------------------------------------------
-- Rows
-------------------------------------------------------------------------------

-- All distinct marks in the group as one short text, bad ones first.
local function RowText(list)
    local bad, good, seen = {}, {}, {}
    for _, m in ipairs(NL.MARKS) do
        for _, p in ipairs(list) do
            local e = NL.Entry(p.name)
            if e and e.marks[m.key] and not seen[m.key] then
                seen[m.key] = true
                local t = "|cff" .. (m.good and NL.GOOD_COLOR or NL.BAD_COLOR) .. m.short .. "|r"
                if m.good then
                    good[#good + 1] = t
                else
                    bad[#bad + 1] = t
                end
            end
        end
    end
    for _, g in ipairs(good) do
        bad[#bad + 1] = g
    end
    return table.concat(bad, ", ")
end

local function UpdateRow(row)
    if not row or not row.resultID then
        return
    end
    local list = NL.Get("lfgMarks") and Marked(row.resultID) or {}
    local tag = row.SantasListTag
    if #list == 0 then
        if tag then
            tag:Hide()
        end
        return
    end
    if not tag then
        tag = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        tag:SetJustifyH("LEFT")
        row.SantasListTag = tag
    end
    tag:SetText(RowText(list))
    tag:ClearAllPoints()
    -- After the level when it shows (solo players), else after the name.
    local after = row.Level
    if not (after and after:IsShown() and after:GetText() and after:GetText() ~= "") then
        after = row.Name
    end
    if after and after.GetStringWidth then
        local width = math.min(after:GetStringWidth() or 0, after:GetWidth() or 0)
        tag:SetPoint("LEFT", after, "LEFT", width + 6, 0)
    else
        tag:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, -4)
    end
    tag:Show()
end

-------------------------------------------------------------------------------
-- Hover box
-------------------------------------------------------------------------------

local box

local function Box()
    if box then
        return box
    end
    box = CreateFrame("Frame", "SantasListLfgBox", UIParent, "TooltipBackdropTemplate")
    box:SetFrameStrata("TOOLTIP")
    box:SetClampedToScreen(true)
    box.title = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    box.title:SetPoint("TOPLEFT", 10, -9)
    box.title:SetText(NL.TITLE)
    box.lines = {}
    box:Hide()
    return box
end

local function Line(i)
    local b = Box()
    local fs = b.lines[i]
    if not fs then
        fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetJustifyH("LEFT")
        b.lines[i] = fs
    end
    return fs
end

local function ShowBox(tooltip, resultID)
    local list = NL.Get("lfgMarks") and Marked(resultID) or {}
    if #list == 0 then
        if box then
            box:Hide()
        end
        return
    end
    local b = Box()
    local width = b.title:GetStringWidth() or 0
    local y = -28
    for i, p in ipairs(list) do
        local fs = Line(i)
        fs:SetText(p.name .. ": " .. p.text)
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", 10, y)
        fs:Show()
        width = math.max(width, fs:GetStringWidth() or 0)
        y = y - 15
    end
    for i = #list + 1, #b.lines do
        b.lines[i]:Hide()
    end
    b:SetSize(width + 22, -y + 6)
    b:ClearAllPoints()
    local right = tooltip:GetRight()
    local screen = UIParent:GetRight()
    if right and screen and right + b:GetWidth() + 4 > screen then
        b:SetPoint("TOPRIGHT", tooltip, "TOPLEFT", -2, 0)
    else
        b:SetPoint("TOPLEFT", tooltip, "TOPRIGHT", 2, 0)
    end
    b:Show()
end

-------------------------------------------------------------------------------
-- Whispering or inviting from a listing
-------------------------------------------------------------------------------
-- The listing's Send Message and Invite buttons only carry the leader's
-- name, so look up which listing that leader has.

local function ListingOf(leader)
    local key = NL.Key(leader)
    if not key or not C_LFGList.GetSearchResults then
        return nil
    end
    local _, results = NL.Safe(C_LFGList.GetSearchResults)
    if type(results) ~= "table" then
        return nil
    end
    for _, id in ipairs(results) do
        local info = NL.Safe(C_LFGList.GetSearchResultInfo, id)
        if type(info) == "table" and NL.Key(Text(info.leaderName)) == key then
            return id
        end
    end
end

-- Warn about bad players in the leader's listing (the leader themselves is
-- covered by the invite warnings in Group.lua).
function NL.WarnListing(leader)
    local id = ListingOf(leader)
    if not id then
        return
    end
    local leaderKey = NL.Key(leader)
    for _, name in ipairs(NL.ListingNames(id)) do
        if NL.Key(name) ~= leaderKey then
            NL.Alert(name, "is in " .. NL.Plain(leader) .. "'s group", "warnLfg")
        end
    end
end

-------------------------------------------------------------------------------
-- Hooks
-------------------------------------------------------------------------------

local hooked = false

local function Hook()
    if hooked or type(LFGBrowseSearchEntry_Update) ~= "function" then
        return
    end
    hooked = true
    hooksecurefunc("LFGBrowseSearchEntry_Update", function(row)
        pcall(UpdateRow, row)
    end)
    if type(LFGBrowseSearchEntryTooltip_UpdateAndShow) == "function" then
        hooksecurefunc("LFGBrowseSearchEntryTooltip_UpdateAndShow", function(tooltip, resultID)
            pcall(ShowBox, tooltip, resultID)
        end)
    end
    if LFGBrowseSearchEntryTooltip then
        LFGBrowseSearchEntryTooltip:HookScript("OnHide", function()
            if box then
                box:Hide()
            end
        end)
    end
end

-- Inviting from a listing goes through C_PartyInfo.InviteUnit; the group
-- has one player then (only solo listings can be invited), already covered
-- in Group.lua. The Send Message button and the listing's right-click menu
-- both open the whisper through ChatFrameUtil.SendTell.
if ChatFrameUtil and ChatFrameUtil.SendTell then
    hooksecurefunc(ChatFrameUtil, "SendTell", function(name)
        if LFGBrowseFrame and LFGBrowseFrame:IsVisible() then
            pcall(NL.WarnListing, name)
        end
    end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, _, name)
    if name == LFG_ADDON then
        Hook()
    end
end)
Hook()

-- Marks or settings changed: refresh rows that are on screen.
local function RefreshRows()
    local scroll = LFGBrowseFrame and LFGBrowseFrame.ScrollBox
    if scroll and scroll.ForEachFrame and LFGBrowseFrame:IsVisible() then
        scroll:ForEachFrame(function(row)
            pcall(UpdateRow, row)
        end)
    end
end
NL.OnChange(RefreshRows)
NL.OnSetting(RefreshRows)
