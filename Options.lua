-- Santa's List: settings page (Esc > Options > AddOns > Santa's List)
--   Warnings: which events warn, how, and which bad marks count.
--   Show marks: player tooltips, Looking For Group.
--   Minimap button.

local _, NL = ...

local refreshers = {}

local function RefreshAll()
    for _, fn in ipairs(refreshers) do
        pcall(fn)
    end
end

local function AddTooltip(frame, title, text)
    if not text then
        return
    end
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title, 1, 0.82, 0)
        GameTooltip:AddLine(text, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
end

local function Heading(parent, text, y)
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    fs:SetPoint("TOPLEFT", 16, y)
    fs:SetText(text)
    return fs
end

local function Note(parent, text, x, y)
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetWidth(540)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    return fs
end

-- get() returns the value; set(v) stores it.
local function Check(parent, label, tip, x, y, get, set)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(26, 26)
    cb:SetPoint("TOPLEFT", x, y)
    for _, key in ipairs({ "Text", "text" }) do
        if type(cb[key]) == "table" and cb[key].SetText then
            cb[key]:SetText("")
        end
    end
    local fs = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    fs:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    fs:SetText(label)
    cb.label = fs
    cb:SetScript("OnClick", function(self)
        set(self:GetChecked() and true or false)
        RefreshAll()
    end)
    AddTooltip(cb, label, tip)
    refreshers[#refreshers + 1] = function()
        cb:SetChecked(get() and true or false)
    end
    return cb
end

local function Setting(key)
    return function()
        return NL.Get(key)
    end, function(v)
        NL.Set(key, v)
    end
end

local function Build()
    local panel = CreateFrame("Frame", "SantasListOptions", UIParent)
    panel:Hide()
    local y = -16

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, y)
    title:SetText(NL.TITLE)
    local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    open:SetSize(140, 24)
    open:SetPoint("TOPLEFT", 300, y + 4)
    open:SetText("Open the list")
    open:SetScript("OnClick", function()
        if NL.Window then
            if SettingsPanel and SettingsPanel.Close then
                pcall(SettingsPanel.Close, SettingsPanel)
            end
            NL.Window.Show()
        end
    end)
    y = y - 22
    Note(panel, "Your marks stay on this PC and are never shared.", 16, y)
    y = y - 30

    Heading(panel, "Warn me when a player with a warning mark", y)
    y = y - 24
    local warnings = {
        { "warnInvite", "Invites me, gets invited by me, or leads a group I ask to join" },
        { "warnLfg", "Is in a Looking For Group listing I whisper the leader of" },
    }
    for _, w in ipairs(warnings) do
        local get, set = Setting(w[1])
        Check(panel, w[2], nil, 24, y, get, set)
        y = y - 26
    end
    local short = {
        { "warnJoin", "Joins my group", nil },
        { "warnTrade", "Trades with me", "When they open a trade with you, or you with them." },
        { "warnWhisper", "Whispers me", "Only their first whisper per session warns." },
    }
    for i, w in ipairs(short) do
        local get, set = Setting(w[1])
        Check(panel, w[2], w[3], 24 + (i - 1) * 190, y, get, set)
    end
    y = y - 26
    y = y - 6
    Heading(panel, "Warning marks", y)
    y = y - 18
    Note(panel, "Only these marks warn. The others still show on tooltips and in Looking For Group.", 24, y)
    y = y - 20
    local x = 24
    for _, m in ipairs(NL.MARKS) do
        if not m.good then
            local key = m.key
            Check(panel, "|cff" .. NL.BAD_COLOR .. m.label .. "|r", m.tip, x, y,
                function()
                    return NL.Settings().warnMarks[key] ~= false
                end,
                function(v)
                    NL.Settings().warnMarks[key] = v
                    NL.SettingsChanged()
                end)
            x = x + 150
            if x > 400 then
                x = 24
                y = y - 26
            end
        end
    end
    if x ~= 24 then
        y = y - 26
    end
    y = y - 6
    Heading(panel, "How to warn", y)
    y = y - 24
    local get, set = Setting("center")
    Check(panel, "Red text in the middle of the screen", nil, 24, y, get, set)
    get, set = Setting("sound")
    Check(panel, "Raid warning sound", nil, 340, y, get, set)
    y = y - 22
    Note(panel, "A line in chat is always added.", 24, y)
    y = y - 26

    Heading(panel, "Groups", y)
    y = y - 24
    get, set = Setting("groupSummary")
    Check(panel, "Name the marked players in a group I join", "One line in chat with everyone in the group who is on your list, nice ones too.", 24, y, get, set)
    y = y - 26
    get, set = Setting("rateCard")
    Check(panel, "Ask me to rate my group after a dungeon", "A card with everyone from the group when a group that was in a dungeon ends. It closes by itself if you leave it alone. /santa rate shows it any time.", 24, y, get, set)
    y = y - 32

    Heading(panel, "Show marks", y)
    y = y - 24
    get, set = Setting("tooltip")
    Check(panel, "On player tooltips", "A line under a marked player's tooltip, also in the Recent Allies list.", 24, y, get, set)
    y = y - 26
    get, set = Setting("lfgMarks")
    Check(panel, "In Looking For Group", "Marks on the listing rows and in a small box beside the group's tooltip.", 24, y, get, set)
    y = y - 26
    Check(panel, "Minimap button", "The button opens the list (left-click) and these settings (right-click). The entry in the minimap's addon menu is always there.", 24, y,
        function()
            return not NL.Settings().minimap.hide
        end,
        function(v)
            NL.Settings().minimap.hide = not v
            NL.SettingsChanged()
        end)

    panel:SetScript("OnShow", RefreshAll)
    return panel
end

local category

local function Register()
    if category or not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then
        return
    end
    local ok, panel = pcall(Build)
    if not ok then
        NL.Print("settings page: " .. tostring(panel))
        return
    end
    category = Settings.RegisterCanvasLayoutCategory(panel, NL.TITLE)
    Settings.RegisterAddOnCategory(category)
end

local openAfterCombat = false

function NL.OpenOptions()
    Register()
    if not category or not (Settings and Settings.OpenToCategory) then
        NL.Print("the settings page could not be opened")
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        openAfterCombat = true
        NL.Print("the settings open when this fight is over")
        return
    end
    Settings.OpenToCategory(category:GetID())
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        Register()
    elseif openAfterCombat then
        openAfterCombat = false
        NL.OpenOptions()
    end
end)
