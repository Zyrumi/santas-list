-- Santa's List: "Rate your group" card
-- Shows when a group that was in a dungeon ends (Group.lua), or with
-- /santa rate for the group you are in now. One row per player with a
-- button per mark: click to mark or unmark. The marks get the dungeon as
-- their place. If you don't touch the card it closes by itself.

local _, NL = ...

local UI = NL.UI
local ROW = 30
local TOP = 64           -- rows start under the title
local AUTO_CLOSE = 90    -- seconds, unless you use the card

local card
local rows = {}
local place
local touched = false
local generation = 0

local function Touch()
    touched = true
end

local function SetButton(btn, on)
    btn.icon:SetDesaturated(not on)
    btn.icon:SetAlpha(on and 1 or 0.45)
    btn.tick:SetShown(on)
end

local function RefreshRow(row)
    for _, btn in ipairs(row.buttons) do
        SetButton(btn, NL.HasMark(row.player, btn.mark.key))
    end
end

local function Refresh()
    if not (card and card:IsShown()) then
        return
    end
    for _, row in ipairs(rows) do
        if row.player then
            RefreshRow(row)
        end
    end
end

local function ButtonTooltip(btn)
    Touch()
    local m, player = btn.mark, btn.row.player
    if not player then
        return
    end
    GameTooltip:SetOwner(btn, "ANCHOR_TOP")
    local c = m.good and { 0.4, 0.7, 1 } or { 1, 0.31, 0.25 }
    GameTooltip:SetText(m.label, c[1], c[2], c[3])
    if m.tip then
        GameTooltip:AddLine(m.tip, 0.9, 0.9, 0.9, true)
    end
    GameTooltip:AddLine(NL.HasMark(player, m.key) and "Click: Unmark" or "Click: Mark", 1, 1, 1)
    GameTooltip:Show()
end

local function ButtonClick(btn)
    Touch()
    local player = btn.row.player
    if player then
        NL.SetMark(player, btn.mark.key, not NL.HasMark(player, btn.mark.key), place)
        ButtonTooltip(btn)
    end
end

local function Row(i)
    if rows[i] then
        return rows[i]
    end
    local row = CreateFrame("Frame", nil, card)
    row:SetSize(360, ROW)
    row:SetPoint("TOPLEFT", 22, -TOP - (i - 1) * ROW)
    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    row.name:SetPoint("LEFT", 4, 0)
    row.name:SetWidth(140)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    UI.Ink(row.name)
    row.buttons = {}
    for j, m in ipairs(NL.MARKS) do
        local btn = CreateFrame("Button", nil, row)
        btn:SetSize(24, 24)
        -- A small gap between the good marks and the bad ones.
        btn:SetPoint("LEFT", 150 + (j - 1) * 30 + (m.good and 0 or 10), 0)
        btn.row, btn.mark = row, m
        btn.icon = btn:CreateTexture(nil, "ARTWORK")
        btn.icon:SetAllPoints()
        btn.icon:SetTexture("Interface\\Icons\\" .. m.icon)
        btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        -- A tick on marked icons, so it never depends on color alone.
        btn.tick = btn:CreateTexture(nil, "OVERLAY")
        btn.tick:SetSize(18, 18)
        btn.tick:SetPoint("BOTTOMRIGHT", 6, -6)
        btn.tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        btn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        btn:SetScript("OnClick", ButtonClick)
        btn:SetScript("OnEnter", ButtonTooltip)
        btn:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
        row.buttons[j] = btn
    end
    rows[i] = row
    return row
end

local function Create()
    card = CreateFrame("Frame", "SantasListRateCard", UIParent, "BackdropTemplate")
    card:Hide()
    card:SetSize(410, 200)
    card:SetFrameStrata("HIGH")
    UI.Page(card)
    card:SetPoint("TOP", UIParent, "TOP", 0, -140)
    card:SetScript("OnEnter", Touch)
    card:HookScript("OnDragStart", Touch)
    if UISpecialFrames then
        table.insert(UISpecialFrames, "SantasListRateCard") -- Esc closes it
    end

    local icon = card:CreateTexture(nil, "ARTWORK")
    icon:SetSize(28, 28)
    icon:SetPoint("TOPLEFT", 26, -22)
    icon:SetTexture(NL.ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local title = card:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, -1)
    title:SetText("Rate your group")
    UI.Ink(title, UI.INK_TITLE)
    card.place = card:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    card.place:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
    UI.Ink(card.place, UI.INK_MUTED)

    local close = CreateFrame("Button", nil, card, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)

    local hint = card:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    hint:SetPoint("BOTTOMLEFT", 28, 28)
    hint:SetWidth(250)
    hint:SetJustifyH("LEFT")
    hint:SetText("Click an icon to mark. Hover it to see what it means.")
    UI.Ink(hint, UI.INK_MUTED)
    local done = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
    done:SetSize(90, 22)
    done:SetPoint("BOTTOMRIGHT", -24, 22)
    done:SetText("Done")
    done:SetScript("OnClick", function()
        card:Hide()
    end)
end

-- names: players to rate (without you); where: the place for their marks.
function NL.ShowRateCard(names, where)
    if type(names) ~= "table" or #names == 0 then
        return
    end
    if not card then
        local ok, err = pcall(Create)
        if not ok then
            NL.Print("rate card: " .. tostring(err))
            return
        end
    end
    place = where
    card.place:SetText(where or "")
    for i, name in ipairs(names) do
        local row = Row(i)
        row.player = name
        row.name:SetText(name)
        RefreshRow(row)
        row:Show()
    end
    for i = #names + 1, #rows do
        rows[i]:Hide()
        rows[i].player = nil
    end
    card:SetHeight(TOP + #names * ROW + 66)
    touched = false
    generation = generation + 1
    local mine = generation
    card:Show()
    if C_Timer and C_Timer.After then
        C_Timer.After(AUTO_CLOSE, function()
            if mine == generation and not touched and card:IsShown() then
                card:Hide()
            end
        end)
    end
end

-- /santa rate: the group you are in now.
function NL.RateGroupNow()
    local names = NL.GroupMates and NL.GroupMates() or {}
    if #names == 0 then
        NL.Print("You are not in a group.")
        return
    end
    NL.ShowRateCard(names, NL.Here())
end

NL.OnChange(Refresh)

-- For tests.
NL.RateCard = {
    Rows = function()
        return rows
    end,
    IsShown = function()
        return card ~= nil and card:IsShown()
    end,
    Hide = function()
        if card then
            card:Hide()
        end
    end,
}
