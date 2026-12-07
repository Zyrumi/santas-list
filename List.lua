-- Santa's List: the list window (/santa, or the minimap button)
-- Drawn as Santa's ledger: a parchment page with the Nice list and the
-- Naughty list side by side. Each column shows the players with that kind
-- of mark and their marks of that kind (icon and word). A player with both
-- kinds is in both columns. Hover a name for all their marks and when they
-- were last changed; click it to change their marks or remove them.

local _, NL = ...

local Window = {}
NL.Window = Window

local ROW_HEIGHT = 22
local INK = { 0.20, 0.12, 0.05 }        -- dark brown ink
local INK_MUTED = { 0.42, 0.31, 0.18 }
local LINE = { 0.45, 0.32, 0.16, 0.35 } -- ruled line under each row
-- Darker than the chat colors so they read on parchment.
local NICE_INK = "1c3f8a"
local NAUGHTY_INK = "8a1c14"
local COLUMNS = {
    { key = "nice", title = "Nice list", good = true, ribbon = { 0.17, 0.33, 0.15 }, icon = "INV_ValentinesCandy",
      empty = "Nobody on the nice list yet." },
    { key = "naughty", title = "Naughty list", good = false, ribbon = { 0.50, 0.10, 0.07 }, icon = "Spell_Shadow_ShadowWordPain",
      empty = "Nobody on the naughty list yet." },
}

local win, summary, search
local columns = {}

local function Ink(fs, color)
    color = color or INK
    fs:SetTextColor(color[1], color[2], color[3])
    if fs.SetShadowOffset then
        fs:SetShadowOffset(0, 0)
    end
end

local function Icon(name, size)
    return ("|TInterface\\Icons\\%s:%d:%d:0:0:64:64:5:59:5:59|t"):format(name, size, size)
end

local function HasKind(e, good)
    for key in pairs(e.marks) do
        local m = NL.MARK_BY_KEY[key]
        if m and (m.good == true) == good then
            return true
        end
    end
    return false
end

-- Players in a column ("nice" or "naughty") matching the search text,
-- sorted by name.
function Window.Entries(kind, text)
    local good = kind == "nice"
    local list = {}
    text = text and text:lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
    for key, e in pairs(NL.DB().players) do
        if HasKind(e, good) and (text == "" or key:find(text, 1, true)) then
            list[#list + 1] = e
        end
    end
    table.sort(list, function(a, b)
        return a.name:lower() < b.name:lower()
    end)
    return list
end

-- "<icon> Looter  <icon> Puller": one kind of marks, ink colored.
-- iconsOnly drops the words, for rows where they don't fit.
function Window.MarksOfKind(e, good, iconsOnly)
    local parts = {}
    local color = good and NICE_INK or NAUGHTY_INK
    for _, m in ipairs(NL.MARKS) do
        if e.marks[m.key] and (m.good == true) == good then
            if iconsOnly then
                parts[#parts + 1] = Icon(m.icon, 16)
            else
                parts[#parts + 1] = Icon(m.icon, 14) .. " |cff" .. color .. m.short .. "|r"
            end
        end
    end
    return table.concat(parts, iconsOnly and " " or "  ")
end

local function RowTooltip(row)
    local e = row.entryName and NL.Entry(row.entryName)
    if not e then
        return
    end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetText(e.name, 1, 1, 1)
    for _, m in ipairs(NL.MARKS) do
        if e.marks[m.key] then
            local c = m.good and { 0.4, 0.7, 1 } or { 1, 0.31, 0.25 }
            GameTooltip:AddLine(Icon(m.icon, 16) .. " " .. m.label, c[1], c[2], c[3])
        end
    end
    if type(e.changed) == "number" then
        GameTooltip:AddLine("Last changed " .. date("%Y-%m-%d", e.changed), 0.7, 0.7, 0.7)
    end
    GameTooltip:AddLine("Click: Change marks", 1, 1, 1)
    GameTooltip:Show()
end

local function OpenRowMenu(row)
    local name = row.entryName
    if not name or not (MenuUtil and MenuUtil.CreateContextMenu) then
        return
    end
    GameTooltip:Hide()
    MenuUtil.CreateContextMenu(row, function(_, rootDescription)
        rootDescription:CreateTitle(name)
        for _, m in ipairs(NL.MARKS) do
            local color = m.good and NL.GOOD_COLOR or NL.BAD_COLOR
            rootDescription:CreateCheckbox(Icon(m.icon, 16) .. " |cff" .. color .. m.label .. "|r",
                function()
                    return NL.HasMark(name, m.key)
                end,
                function()
                    NL.ToggleMark(name, m.key)
                end)
        end
        rootDescription:CreateDivider()
        rootDescription:CreateButton("Remove from the list", function()
            NL.Remove(name)
        end)
    end)
end

local function Row(col, i)
    local row = col.rows[i]
    if row then
        return row
    end
    row = CreateFrame("Button", nil, col.content)
    row:SetHeight(ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_HEIGHT)
    row:SetPoint("RIGHT", col.content, "RIGHT", 0, 0)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(0.55, 0.40, 0.15, 0.18)
    local line = row:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(LINE[1], LINE[2], LINE[3], LINE[4])
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", 2, 0)
    line:SetPoint("BOTTOMRIGHT", -2, 0)
    -- Marks take the width they need on the right; the name gets the rest.
    row.marks = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    row.marks:SetPoint("RIGHT", -4, 0)
    row.marks:SetJustifyH("RIGHT")
    row.marks:SetWordWrap(false)
    Ink(row.marks)
    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    row.name:SetPoint("LEFT", 4, 0)
    row.name:SetPoint("RIGHT", row.marks, "LEFT", -8, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    Ink(row.name)
    row:SetScript("OnClick", OpenRowMenu)
    row:SetScript("OnEnter", RowTooltip)
    row:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    col.rows[i] = row
    return row
end

local function FillColumn(col, text)
    local list = Window.Entries(col.def.key, text)
    for i, e in ipairs(list) do
        local row = Row(col, i)
        row.entryName = e.name
        row.name:SetText(e.name)
        row.marks:SetText(Window.MarksOfKind(e, col.def.good))
        -- The name comes first: if name and words don't both fit, show
        -- the marks as icons only (the words are in the row's tooltip).
        local need = (row.name:GetStringWidth() or 0) + (row.marks:GetStringWidth() or 0) + 16
        if need > col.width then
            row.marks:SetText(Window.MarksOfKind(e, col.def.good, true))
        end
        row:Show()
    end
    for i = #list + 1, #col.rows do
        col.rows[i]:Hide()
        col.rows[i].entryName = nil
    end
    col.content:SetHeight(math.max(1, #list * ROW_HEIGHT))
    col.count:SetText(#list)
    if #list == 0 then
        col.emptyNote:SetText(text ~= "" and "Nobody matches." or col.def.empty)
        col.emptyNote:Show()
    else
        col.emptyNote:Hide()
    end
    return #list
end

function Window.Fill()
    if not win then
        return
    end
    local text = search and search:GetText() or ""
    for _, col in ipairs(columns) do
        FillColumn(col, text)
    end
    local all = 0
    for _ in pairs(NL.DB().players) do
        all = all + 1
    end
    summary:SetText(all == 1 and "1 player" or (all .. " players"))
end

local function SavePosition()
    local point, _, relPoint, x, y = win:GetPoint()
    if point then
        NL.Settings().windowPos = { point, relPoint, x, y }
    end
end

local function ScrollArea(parent)
    local scroll
    for _, template in ipairs({ "ScrollFrameTemplate", "UIPanelScrollFrameTemplate" }) do
        local ok, frame = pcall(CreateFrame, "ScrollFrame", nil, parent, template)
        if ok and frame then
            scroll = frame
            break
        end
    end
    local hasBar = scroll ~= nil
    -- Only show the scroll bar when the list is longer than the page.
    if hasBar and scroll.ScrollBar and scroll.ScrollBar.SetHideIfUnscrollable then
        pcall(scroll.ScrollBar.SetHideIfUnscrollable, scroll.ScrollBar, true)
    end
    if not scroll then
        scroll = CreateFrame("ScrollFrame", nil, parent)
        scroll:EnableMouseWheel(true)
        scroll:SetScript("OnMouseWheel", function(self, delta)
            local range = self:GetVerticalScrollRange() or 0
            local v = (self:GetVerticalScroll() or 0) - delta * 40
            self:SetVerticalScroll(math.max(0, math.min(range, v)))
        end)
    end
    scroll:SetPoint("TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMRIGHT", hasBar and -22 or 0, 0)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(230, 1)
    scroll:SetScrollChild(child)
    scroll:HookScript("OnSizeChanged", function(_, width)
        if type(width) == "number" and width > 0 then
            child:SetWidth(width)
        end
    end)
    return child
end

local function Column(def, left, right)
    -- Row width: the column less the scroll bar's gutter.
    local col = { def = def, rows = {}, width = right - left - 22 }
    -- Ribbon: a colored band with the list's name, its icon and a count.
    local ribbon = CreateFrame("Frame", nil, win)
    ribbon:SetPoint("TOPLEFT", win, "TOPLEFT", left, -78)
    ribbon:SetPoint("TOPRIGHT", win, "TOPLEFT", right, -78)
    ribbon:SetHeight(24)
    local band = ribbon:CreateTexture(nil, "ARTWORK")
    band:SetAllPoints()
    band:SetColorTexture(def.ribbon[1], def.ribbon[2], def.ribbon[3], 0.92)
    local title = ribbon:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("LEFT", 8, 0)
    title:SetText(Icon(def.icon, 16) .. " " .. def.title)
    title:SetTextColor(1, 0.97, 0.9)
    col.count = ribbon:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    col.count:SetPoint("RIGHT", -8, 0)
    col.count:SetTextColor(1, 0.97, 0.9)

    local area = CreateFrame("Frame", nil, win)
    area:SetPoint("TOPLEFT", ribbon, "BOTTOMLEFT", 0, -4)
    area:SetPoint("BOTTOMRIGHT", win, "BOTTOMLEFT", right, 54)
    col.content = ScrollArea(area)
    col.emptyNote = col.content:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    col.emptyNote:SetPoint("TOPLEFT", 6, -8)
    col.emptyNote:SetWidth(210)
    col.emptyNote:SetJustifyH("LEFT")
    Ink(col.emptyNote, INK_MUTED)
    return col
end

local function Create()
    win = CreateFrame("Frame", "SantasListWindow", UIParent, "BackdropTemplate")
    win:Hide()
    win:SetSize(580, 500)
    win:SetFrameStrata("HIGH")
    win:SetBackdrop({
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    -- The page: the parchment of quest and book pages, plain parchment
    -- color if this client doesn't have it.
    local page = win:CreateTexture(nil, "BACKGROUND")
    page:SetPoint("TOPLEFT", 11, -12)
    page:SetPoint("BOTTOMRIGHT", -12, 11)
    if not (page.SetAtlas and page:SetAtlas("QuestBG-Parchment")) then
        page:SetColorTexture(0.91, 0.85, 0.70)
    end
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePosition()
    end)
    local p = NL.Settings().windowPos
    if type(p) == "table" and p[1] then
        win:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else
        win:SetPoint("CENTER", 0, 40)
    end
    if UISpecialFrames then
        table.insert(UISpecialFrames, "SantasListWindow") -- Esc closes it
    end

    local icon = win:CreateTexture(nil, "ARTWORK")
    icon:SetSize(40, 40)
    icon:SetPoint("TOPLEFT", 26, -24)
    icon:SetTexture(NL.ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
    title:SetPoint("LEFT", icon, "RIGHT", 10, 4)
    title:SetText(NL.TITLE)
    Ink(title, { 0.45, 0.07, 0.04 })
    summary = win:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    summary:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 1, -3)
    Ink(summary, INK_MUTED)

    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)

    columns[1] = Column(COLUMNS[1], 26, 286)
    columns[2] = Column(COLUMNS[2], 300, 554)

    -- Bottom: search, hint, settings
    local ok
    ok, search = pcall(CreateFrame, "EditBox", nil, win, "SearchBoxTemplate")
    if not ok or not search then
        search = CreateFrame("EditBox", nil, win, "InputBoxTemplate")
    end
    search:SetSize(160, 20)
    search:SetPoint("BOTTOMLEFT", 32, 22)
    search:SetAutoFocus(false)
    search:HookScript("OnTextChanged", function()
        Window.Fill()
    end)
    local hint = win:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    hint:SetPoint("LEFT", search, "RIGHT", 14, 0)
    hint:SetText("Click a name to change their marks.")
    Ink(hint, INK_MUTED)
    local settings = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    settings:SetSize(100, 24)
    settings:SetPoint("BOTTOMRIGHT", -26, 20)
    settings:SetText("Settings")
    settings:SetScript("OnClick", function()
        win:Hide()
        NL.OpenOptions()
    end)

    win:SetScript("OnShow", function()
        local okFill, err = pcall(Window.Fill)
        if not okFill then
            NL.Print("list window: " .. tostring(err))
        end
    end)
end

function Window.Show()
    if not win then
        local ok, err = pcall(Create)
        if not ok then
            NL.Print("list window: " .. tostring(err))
            if not win then
                return
            end
        end
    end
    if win:IsShown() then
        pcall(Window.Fill)
    else
        win:Show() -- fills in OnShow
    end
end

function Window.Toggle()
    if win and win:IsShown() then
        win:Hide()
    else
        Window.Show()
    end
end

function Window.IsShown()
    return win ~= nil and win:IsShown()
end

-- For tests: the rows of a column (1 = nice, 2 = naughty) and the search box.
function Window.Rows(i)
    return columns[i] and columns[i].rows or {}
end

function Window.Search()
    return search
end

NL.OnChange(function()
    if win and win:IsShown() then
        pcall(Window.Fill)
    end
end)
