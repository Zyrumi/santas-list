-- Santa's List: right-click menus
-- Adds a "Santa's List" submenu with a tick box per mark (and a note for
-- players already on the list) to the game's
-- player menus: portraits, party and raid frames, names in chat, the friends
-- and guild lists. The game's menu system lets addons add entries without
-- touching Blizzard's own buttons.

local _, NL = ...

-- Menu tags are MENU_UNIT_<type>. Tags that don't exist on this client are
-- simply never opened.
local TAGS = {
    "MENU_UNIT_PLAYER",
    "MENU_UNIT_ENEMY_PLAYER",
    "MENU_UNIT_TARGET",
    "MENU_UNIT_FOCUS",
    "MENU_UNIT_PARTY",
    "MENU_UNIT_RAID_PLAYER",
    "MENU_UNIT_RAID",
    "MENU_UNIT_FRIEND",
    "MENU_UNIT_FRIEND_OFFLINE",
    "MENU_UNIT_CHAT_ROSTER",
    "MENU_UNIT_GUILD",
    "MENU_UNIT_GUILD_OFFLINE",
    "MENU_UNIT_COMMUNITIES_MEMBER",
    "MENU_UNIT_COMMUNITIES_GUILD_MEMBER",
    "MENU_UNIT_COMMUNITIES_WOW_MEMBER",
    "MENU_UNIT_RECENT_ALLY",
    "MENU_UNIT_RECENT_ALLY_OFFLINE",
}

-- The player the menu is about: the unit's name when the menu is for a
-- unit (portraits, frames), else the name the menu carries (chat, lists).
function NL.MenuName(contextData)
    if type(contextData) ~= "table" then
        return nil
    end
    local unit = contextData.unit
    if unit and not NL.IsSecret(unit) then
        return NL.UnitPlayerName(unit)
    end
    local name = contextData.name
    if NL.IsSecret(name) or type(name) ~= "string" then
        return nil
    end
    return NL.Plain(name)
end

local function AddEntries(owner, rootDescription, contextData)
    local name = NL.MenuName(contextData)
    if not name or NL.Key(name) == NL.MyKey() then
        return
    end
    rootDescription:CreateDivider()
    local sub = rootDescription:CreateButton(NL.TITLE)
    for _, m in ipairs(NL.MARKS) do
        local color = m.good and NL.GOOD_COLOR or NL.BAD_COLOR
        local box = sub:CreateCheckbox("|cff" .. color .. m.label .. "|r",
            function()
                return NL.HasMark(name, m.key)
            end,
            function()
                NL.ToggleMark(name, m.key)
            end)
        if m.tip and box.SetTooltip then
            box:SetTooltip(function(tooltip)
                GameTooltip_SetTitle(tooltip, m.label)
                GameTooltip_AddNormalLine(tooltip, m.tip)
            end)
        end
    end
    -- Notes are for players on the list (mark them first).
    if NL.Entry(name) then
        sub:CreateDivider()
        sub:CreateButton(NL.Note(name) and "Edit note..." or "Add a note...", function()
            NL.EditNote(name)
        end)
    end
end

if Menu and Menu.ModifyMenu then
    for _, tag in ipairs(TAGS) do
        Menu.ModifyMenu(tag, function(owner, rootDescription, contextData)
            local ok, err = pcall(AddEntries, owner, rootDescription, contextData)
            if not ok and NL.debug then
                NL.Print("menu error: " .. tostring(err))
            end
        end)
    end
end
