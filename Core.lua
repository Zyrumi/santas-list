-- Santa's List: core
-- Your own marks on other players. Nothing is ever sent to anyone: the list
-- lives in SantasListDB on your PC and is the same on all your characters.
--
-- SantasListDB.players["first surname"] = {
--     name = "First Surname",        -- as the game showed it, realm left off
--     marks = { ninja = true, ... }, -- keys from NL.MARKS
--     where = { ninja = { place = "Shadowfang Keep", at = time() }, ... },
--     note = "Needed on the robes as a warrior", -- optional, your words
--     changed = time(),
-- }
-- Marks saved before "where" existed simply have no place.

local ADDON_NAME, NL = ...

NL.TITLE = "Santa's List"
local PREFIX = "|cffff8040Santa's List:|r "

-- Order here is the order in menus and tooltips.
-- good = true marks are shown in blue, the rest in red. The words carry the
-- meaning too, so the colors are never the only hint.
NL.MARKS = {
    { key = "nice",  label = "Nice",         short = "Nice",  good = true, icon = "INV_ValentinesCandy" },
    { key = "good",  label = "Good player",  short = "Good",  good = true, icon = "Achievement_Reputation_01" },
    { key = "rude",  label = "Toxic: rude",  short = "Rude", icon = "Ability_Warrior_BattleShout" },
    { key = "bigot", label = "Toxic: bigot", short = "Bigot", icon = "Spell_Shadow_ShadowWordPain",
      tip = "Racist, homophobic, sexist or other hate." },
    -- Key stays "ninja" so marks saved before the rename keep working.
    { key = "ninja", label = "Ninja looter", short = "Looter", icon = "INV_Misc_Coin_01",
      tip = "Rolls Need on loot they can't use, or takes loot that isn't theirs." },
    { key = "puller", label = "Ninja puller", short = "Puller", icon = "Ability_Warrior_Charge",
      tip = "Pulls before the tank or group is ready, or pulls extra packs, and wipes the group." },
}

NL.GOOD_COLOR = "66b3ff"
NL.BAD_COLOR = "ff5040"

local byKey = {}
for _, m in ipairs(NL.MARKS) do
    byKey[m.key] = m
end
NL.MARK_BY_KEY = byKey

function NL.Print(msg)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. msg)
    end
end

-- The game can hand addons "secret" values (in dungeons, raids and combat)
-- that may not be read or compared. Treat those as unknown.
function NL.IsSecret(v)
    return issecretvalue ~= nil and issecretvalue(v) == true
end

function NL.Safe(fn, ...)
    if type(fn) ~= "function" then
        return nil
    end
    local ok, a, b, c = pcall(fn, ...)
    if not ok then
        return nil
    end
    return a, b, c
end

-------------------------------------------------------------------------------
-- Names
-------------------------------------------------------------------------------
-- Forever names ("Helene Fischer") are unique in the whole region, so the
-- realm part the game sometimes glues on ("Name-Realm") is left off. Player
-- names can't contain "-", so everything from the first "-" is the realm.

function NL.Plain(name)
    if NL.IsSecret(name) or type(name) ~= "string" then
        return nil
    end
    name = name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    name = name:match("^([^%-]*)") or name
    name = name:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
    if name == "" then
        return nil
    end
    return name
end

function NL.Key(name)
    name = NL.Plain(name)
    return name and name:lower() or nil
end

-- Name of a unit that is a player, or nil (NPCs, secret names, no unit).
function NL.UnitPlayerName(unit)
    if type(unit) ~= "string" or NL.IsSecret(unit) then
        return nil
    end
    local isPlayer = NL.Safe(UnitIsPlayer, unit)
    if NL.IsSecret(isPlayer) or not isPlayer then
        return nil
    end
    local name = NL.Safe(UnitName, unit)
    return NL.Plain(name)
end

function NL.MyKey()
    return NL.Key(NL.Safe(UnitName, "player"))
end

-------------------------------------------------------------------------------
-- Saved list
-------------------------------------------------------------------------------

local function DB()
    if type(SantasListDB) ~= "table" then
        SantasListDB = {}
    end
    if type(SantasListDB.players) ~= "table" then
        SantasListDB.players = {}
    end
    return SantasListDB
end
NL.DB = DB

-------------------------------------------------------------------------------
-- Settings
-------------------------------------------------------------------------------
-- SantasListDB.settings, filled with these defaults. warnMarks says which
-- bad marks warn (a player can be marked Rude without every invite from
-- them setting off the alarm).

NL.DEFAULTS = {
    warnInvite = true, -- they invite you, you invite them, you ask to join
    warnJoin = true,   -- they join your group
    warnLfg = true,    -- they are in a Looking For Group listing you whisper
    center = true,     -- red text in the middle of the screen
    sound = true,      -- raid warning sound
    tooltip = true,    -- line on player tooltips
    lfgMarks = true,   -- marks on Looking For Group rows and the hover box
    warnTrade = true,  -- they open a trade with you (or you with them)
    warnWhisper = true, -- they whisper you (first whisper per session)
    groupSummary = true, -- chat line with the marked players in a group you join
    rateCard = true,   -- "Rate your group" card after a dungeon group ends
    minimap = { hide = false, angle = 200 },
    warnMarks = { rude = true, bigot = true, ninja = true, puller = true },
}

local function Fill(t, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(t[k]) ~= "table" then
                t[k] = {}
            end
            Fill(t[k], v)
        elseif t[k] == nil then
            t[k] = v
        end
    end
end

function NL.Settings()
    local db = DB()
    if type(db.settings) ~= "table" then
        db.settings = {}
    end
    Fill(db.settings, NL.DEFAULTS)
    return db.settings
end

function NL.Get(key)
    return NL.Settings()[key]
end

local settingListeners = {}
function NL.OnSetting(fn)
    settingListeners[#settingListeners + 1] = fn
end

function NL.SettingsChanged()
    for _, fn in ipairs(settingListeners) do
        pcall(fn)
    end
end

function NL.Set(key, value)
    NL.Settings()[key] = value
    NL.SettingsChanged()
end

function NL.Entry(name)
    local key = NL.Key(name)
    if not key then
        return nil
    end
    return DB().players[key]
end

function NL.HasMark(name, mark)
    local e = NL.Entry(name)
    return e ~= nil and e.marks[mark] == true
end

local listeners = {}
function NL.OnChange(fn)
    listeners[#listeners + 1] = fn
end

local function Changed(key)
    for _, fn in ipairs(listeners) do
        pcall(fn, key)
    end
end

-- Where you are: the dungeon or raid when inside one, else the zone.
function NL.Here()
    local name, kind = NL.Safe(GetInstanceInfo)
    if type(name) == "string" and name ~= "" and type(kind) == "string" and kind ~= "none"
            and not NL.IsSecret(name) then
        return name
    end
    local zone = NL.Safe(GetRealZoneText) or NL.Safe(GetZoneText)
    if type(zone) == "string" and zone ~= "" and not NL.IsSecret(zone) then
        return zone
    end
    return nil
end

-- place: where it happened; leave out for where you are now.
function NL.SetMark(name, mark, on, place)
    local plain, key = NL.Plain(name), NL.Key(name)
    if not key or not byKey[mark] or key == NL.MyKey() then
        return
    end
    local players = DB().players
    local e = players[key]
    if on then
        if not e then
            e = { name = plain, marks = {} }
            players[key] = e
        end
        if not e.marks[mark] then
            if type(e.where) ~= "table" then
                e.where = {}
            end
            e.where[mark] = { place = place or NL.Here(), at = time() }
        end
        e.marks[mark] = true
        e.name = plain
        e.changed = time()
    elseif e then
        e.marks[mark] = nil
        if type(e.where) == "table" then
            e.where[mark] = nil
        end
        e.changed = time()
        if next(e.marks) == nil then
            players[key] = nil
        end
    end
    Changed(key)
end

-- "Shadowfang Keep, 2026-12-07" for one mark, or nil for marks saved
-- before places were kept.
function NL.WhereText(name, mark)
    local e = NL.Entry(name)
    local w = e and type(e.where) == "table" and e.where[mark]
    if type(w) ~= "table" then
        return nil
    end
    local day = type(w.at) == "number" and date("%Y-%m-%d", w.at) or nil
    if w.place and day then
        return w.place .. ", " .. day
    end
    return w.place or day
end

-- Your own note on a player on the list; nil when there is none.
function NL.Note(name)
    local e = NL.Entry(name)
    local note = e and e.note
    if type(note) == "string" and note ~= "" then
        return note
    end
    return nil
end

-- Only players on the list can have a note. Empty text removes it.
function NL.SetNote(name, text)
    local e = NL.Entry(name)
    if not e then
        return false
    end
    text = type(text) == "string" and text:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ") or ""
    e.note = text ~= "" and text or nil
    e.changed = time()
    Changed(NL.Key(name))
    return true
end

-- A small box to type the note in.
local function NoteBox(dialog)
    return dialog.GetEditBox and dialog:GetEditBox() or dialog.EditBox or dialog.editBox
end

function NL.EditNote(name)
    local e = NL.Entry(name)
    if not e or not StaticPopup_Show then
        return
    end
    if not StaticPopupDialogs.SANTASLIST_NOTE then
        StaticPopupDialogs.SANTASLIST_NOTE = {
            text = "Note for %s",
            button1 = "Save",
            button2 = "Cancel",
            hasEditBox = 1,
            maxLetters = 200,
            editBoxWidth = 280,
            OnShow = function(self, data)
                local box = NoteBox(self)
                if box then
                    box:SetText(NL.Note(data) or "")
                    box:HighlightText()
                end
            end,
            OnAccept = function(self, data)
                local box = NoteBox(self)
                if box then
                    NL.SetNote(data, box:GetText())
                end
            end,
            EditBoxOnEnterPressed = function(box, data)
                local dialog = box:GetParent()
                NL.SetNote(data, box:GetText())
                dialog:Hide()
            end,
            EditBoxOnEscapePressed = function(box)
                box:GetParent():Hide()
            end,
            timeout = 0,
            whileDead = 1,
            hideOnEscape = 1,
        }
    end
    StaticPopup_Show("SANTASLIST_NOTE", e.name, nil, e.name)
end

function NL.ToggleMark(name, mark)
    NL.SetMark(name, mark, not NL.HasMark(name, mark))
end

function NL.Remove(name)
    local key = NL.Key(name)
    if not key or not DB().players[key] then
        return false
    end
    DB().players[key] = nil
    Changed(key)
    return true
end

-- True when any of their marks is a bad one.
function NL.IsBad(name)
    local e = NL.Entry(name)
    if not e then
        return false
    end
    for key in pairs(e.marks) do
        if byKey[key] and not byKey[key].good then
            return true
        end
    end
    return false
end

-- True when they have a bad mark that is set to warn.
function NL.WarnsAbout(name)
    local e = NL.Entry(name)
    if not e then
        return false
    end
    local warnMarks = NL.Settings().warnMarks
    for key in pairs(e.marks) do
        if byKey[key] and not byKey[key].good and warnMarks[key] ~= false then
            return true
        end
    end
    return false
end

-- "Rude, Looter" with each word colored; bad marks first. onlyBad leaves
-- the good ones out. Returns nil when there is nothing to show.
function NL.MarkText(name, onlyBad)
    local e = NL.Entry(name)
    if not e then
        return nil
    end
    local bad, good = {}, {}
    for _, m in ipairs(NL.MARKS) do
        if e.marks[m.key] then
            if m.good then
                good[#good + 1] = "|cff" .. NL.GOOD_COLOR .. m.short .. "|r"
            else
                bad[#bad + 1] = "|cff" .. NL.BAD_COLOR .. m.short .. "|r"
            end
        end
    end
    if not onlyBad then
        for _, g in ipairs(good) do
            bad[#bad + 1] = g
        end
    end
    if #bad == 0 then
        return nil
    end
    return table.concat(bad, ", ")
end

-------------------------------------------------------------------------------
-- Alerts
-------------------------------------------------------------------------------
-- Red text in the middle of the screen (where raid warnings show), the raid
-- warning sound and a chat line. The same player and reason only once per
-- 30 seconds, so a burst of events doesn't stack alerts. kind is the
-- setting that turns this kind of warning on or off (warnInvite, warnJoin,
-- warnLfg, warnTrade, warnWhisper). Only marks set to warn in the settings count.

local lastAlert = {}
local ALERT_GAP = 30

-- noChat: skip the chat line (the group summary line already names them).
function NL.Alert(name, what, kind, noChat)
    local key = NL.Key(name)
    if not key or (kind and NL.Get(kind) == false) or not NL.WarnsAbout(name) then
        return
    end
    local id = key .. "|" .. what
    local now = GetTime()
    if lastAlert[id] and now - lastAlert[id] < ALERT_GAP then
        return
    end
    lastAlert[id] = now
    local marks = NL.MarkText(name, true) or ""
    local text = ("%s %s (%s)"):format(NL.Plain(name), what, marks)
    if not noChat then
        NL.Print(text)
    end
    if NL.Get("center") and RaidNotice_AddMessage and RaidWarningFrame then
        pcall(RaidNotice_AddMessage, RaidWarningFrame, "Santa's List: " .. text,
            ChatTypeInfo and ChatTypeInfo.RAID_WARNING or { r = 1, g = 0.3, b = 0.2 })
    end
    if NL.Get("sound") and PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then
        pcall(PlaySound, SOUNDKIT.RAID_WARNING)
    end
end

-------------------------------------------------------------------------------
-- /santa (also /naughty)
-------------------------------------------------------------------------------

local function List()
    local rows = {}
    for _, e in pairs(DB().players) do
        rows[#rows + 1] = e
    end
    if #rows == 0 then
        NL.Print("Your list is empty. Right-click a player (portrait, party frame or name in chat) to mark them.")
        return
    end
    table.sort(rows, function(a, b)
        return a.name:lower() < b.name:lower()
    end)
    NL.Print(("%d marked:"):format(#rows))
    for _, e in ipairs(rows) do
        NL.Print("  " .. e.name .. ": " .. (NL.MarkText(e.name) or ""))
    end
end

SLASH_SANTASLIST1 = "/santa"
SLASH_SANTASLIST2 = "/naughty"
SlashCmdList.SANTASLIST = function(msg)
    msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local cmd, rest = msg:match("^(%S+)%s*(.*)$")
    cmd = cmd and cmd:lower() or ""
    if cmd == "" then
        if NL.Window then
            NL.Window.Toggle()
        else
            List()
        end
    elseif cmd == "list" then
        List()
    elseif cmd == "rate" then
        if NL.RateGroupNow then
            NL.RateGroupNow()
        end
    elseif cmd == "settings" or cmd == "options" then
        if NL.OpenOptions then
            NL.OpenOptions()
        end
    elseif cmd == "remove" and rest ~= "" then
        if NL.Remove(rest) then
            NL.Print("Removed " .. NL.Plain(rest) .. ".")
        else
            NL.Print(rest .. " is not on your list.")
        end
    elseif cmd == "help" then
        NL.Print("Right-click a player and pick Santa's List to mark them.")
        NL.Print("/santa: open the list. /santa list: the list in chat. /santa settings: settings.")
        NL.Print("/santa rate: rate the players in your group now.")
        NL.Print("/santa First Surname: one player. /santa remove First Surname: forget them.")
    else
        local text = NL.MarkText(msg)
        if text then
            NL.Print(NL.Entry(msg).name .. ": " .. text)
        else
            NL.Print(msg .. " is not on your list. /santa help shows the commands.")
        end
    end
end
