-- Santa's List: core
-- Your own marks on other players. Nothing is ever sent to anyone: the list
-- lives in SantasListDB on your PC and is the same on all your characters.
--
-- SantasListDB.players["first surname"] = {
--     name = "First Surname",        -- as the game showed it, realm left off
--     marks = { ninja = true, ... }, -- keys from NL.MARKS
--     changed = time(),
-- }

local ADDON_NAME, NL = ...

NL.TITLE = "Santa's List"
local PREFIX = "|cffff8040Santa's List:|r "

-- Order here is the order in menus and tooltips.
-- good = true marks are shown in blue, the rest in red. The words carry the
-- meaning too, so the colors are never the only hint.
NL.MARKS = {
    { key = "nice",  label = "Nice",         short = "Nice",  good = true },
    { key = "good",  label = "Good player",  short = "Good",  good = true },
    { key = "rude",  label = "Toxic: rude",  short = "Rude" },
    { key = "bigot", label = "Toxic: bigot", short = "Bigot",
      tip = "Racist, homophobic, sexist or other hate." },
    -- Key stays "ninja" so marks saved before the rename keep working.
    { key = "ninja", label = "Ninja looter", short = "Looter",
      tip = "Rolls Need on loot they can't use, or takes loot that isn't theirs." },
    { key = "puller", label = "Ninja puller", short = "Puller",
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

function NL.SetMark(name, mark, on)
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
        e.marks[mark] = true
        e.name = plain
        e.changed = time()
    elseif e then
        e.marks[mark] = nil
        e.changed = time()
        if next(e.marks) == nil then
            players[key] = nil
        end
    end
    for _, fn in ipairs(listeners) do
        pcall(fn, key)
    end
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
    for _, fn in ipairs(listeners) do
        pcall(fn, key)
    end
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
-- 30 seconds, so a burst of events doesn't stack alerts.

local lastAlert = {}
local ALERT_GAP = 30

function NL.Alert(name, what)
    local key = NL.Key(name)
    if not key then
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
    NL.Print(text)
    if RaidNotice_AddMessage and RaidWarningFrame then
        pcall(RaidNotice_AddMessage, RaidWarningFrame, "Santa's List: " .. text,
            ChatTypeInfo and ChatTypeInfo.RAID_WARNING or { r = 1, g = 0.3, b = 0.2 })
    end
    if PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then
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
    if cmd == "" or cmd == "list" then
        List()
    elseif cmd == "remove" and rest ~= "" then
        if NL.Remove(rest) then
            NL.Print("Removed " .. NL.Plain(rest) .. ".")
        else
            NL.Print(rest .. " is not on your list.")
        end
    elseif cmd == "help" then
        NL.Print("Right-click a player and pick Santa's List to mark them.")
        NL.Print("/santa: everyone you marked. /santa First Surname: one player. /santa remove First Surname: forget them.")
    else
        local text = NL.MarkText(msg)
        if text then
            NL.Print(NL.Entry(msg).name .. ": " .. text)
        else
            NL.Print(msg .. " is not on your list. /santa help shows the commands.")
        end
    end
end
