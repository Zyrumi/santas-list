-- Santa's List: the list window (/santa, or the minimap button)
-- Three tabs: Everyone, Nice list (players with a good mark) and Naughty
-- list (players with a bad mark), a search box, and one row per player:
-- name, marks and the day they were last changed. Click a row to change
-- that player's marks or remove them.

local _, NL = ...

local Window = {}
NL.Window = Window

local ROW_HEIGHT = 20
local TABS = {
    { key = "all", text = "Everyone" },
    { key = "nice", text = "Nice list" },
    { key = "naughty", text = "Naughty list" },
}

local win, content, summary, emptyNote, search
local rows, tabButtons = {}, {}
local tab = "all"

local function HasKind(e, good)
    for key in pairs(e.marks) do
        local m = NL.MARK_BY_KEY[key]
        if m and (m.good == true) == good then
            return true
        end
    end
    return false
end

-- Players to show for a tab and search text, sorted by name.
function Window.Entries(tabKey, text)
    local list = {}
    text = text and text:lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
    for key, e in pairs(NL.DB().players) do
        local show = tabKey == "all"
            or (tabKey == "nice" and HasKind(e, true))
            or (tabKey == "naughty" and HasKind(e, false))
        if show and (text == "" or key:find(text, 1, true)) then
            list[#list + 1] = e
        end
    end
    table.sort(list, function(a, b)
        return a.name:lower() < b.name:lower()
    end)
    return list
end

local function Counts()
    local all, nice, naughty = 0, 0, 0
    for _, e in pairs(NL.DB().players) do
        all = all + 1
        if HasKind(e, true) then
            nice = nice + 1
        end
        if HasKind(e, false) then
            naughty = naughty + 1
        end
    end
    return all, nice, naughty
end

local function OpenRowMenu(row)
    local name = row.entryName
    if not name or not (MenuUtil and MenuUtil.CreateContextMenu) then
        return
    end
    MenuUtil.CreateContextMenu(row, function(_, rootDescription)
        rootDescription:CreateTitle(name)
        for _, m in ipairs(NL.MARKS) do
            local color = m.good and NL.GOOD_COLOR or NL.BAD_COLOR
            rootDescription:CreateCheckbox("|cff" .. color .. m.label .. "|r",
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

local function Row(i)
    local row = rows[i]
    if row then
        return row
    end
    row = CreateFrame("Button", nil, content)
    row:SetHeight(ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_HEIGHT)
    row:SetPoint("RIGHT", content, "RIGHT", 0, 0)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    row.name:SetPoint("LEFT", 6, 0)
    row.name:SetWidth(150)
    row.name:SetJustifyH("LEFT")
    row.marks = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.marks:SetPoint("LEFT", 162, 0)
    row.marks:SetWidth(210)
    row.marks:SetJustifyH("LEFT")
    row.date = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    row.date:SetPoint("RIGHT", -6, 0)
    row.date:SetJustifyH("RIGHT")
    row:SetScript("OnClick", OpenRowMenu)
    rows[i] = row
    return row
end

function Window.Fill()
    if not win then
        return
    end
    local list = Window.Entries(tab, search and search:GetText() or "")
    for i, e in ipairs(list) do
        local row = Row(i)
        row.entryName = e.name
        row.name:SetText(e.name)
        row.marks:SetText(NL.MarkText(e.name) or "")
        row.date:SetText(type(e.changed) == "number" and date("%Y-%m-%d", e.changed) or "")
        row:Show()
    end
    for i = #list + 1, #rows do
        rows[i]:Hide()
        rows[i].entryName = nil
    end
    content:SetHeight(math.max(1, #list * ROW_HEIGHT))

    local all, nice, naughty = Counts()
    summary:SetText(("%d players: %d on the nice list, %d on the naughty list"):format(all, nice, naughty))
    if all == 0 then
        emptyNote:SetText("Nobody here yet. Right-click a player's name in chat, their portrait or their party frame and pick Santa's List to mark them.")
        emptyNote:Show()
    elseif #list == 0 then
        emptyNote:SetText("Nobody matches.")
        emptyNote:Show()
    else
        emptyNote:Hide()
    end
    for _, b in ipairs(tabButtons) do
        if b.key == tab then
            b:LockHighlight()
            b.text:SetFontObject("GameFontHighlight")
        else
            b:UnlockHighlight()
            b.text:SetFontObject("GameFontNormal")
        end
    end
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
    scroll:SetPoint("BOTTOMRIGHT", hasBar and -26 or 0, 0)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(460, 1)
    scroll:SetScrollChild(child)
    scroll:HookScript("OnSizeChanged", function(_, width)
        if type(width) == "number" and width > 0 then
            child:SetWidth(width)
        end
    end)
    return child
end

local function Create()
    win = CreateFrame("Frame", "SantasListWindow", UIParent, "BackdropTemplate")
    win:Hide()
    win:SetSize(540, 480)
    win:SetFrameStrata("HIGH")
    win:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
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
    icon:SetSize(36, 36)
    icon:SetPoint("TOPLEFT", 22, -20)
    icon:SetTexture(NL.ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 10, -1)
    title:SetText(NL.TITLE)
    summary = win:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    summary:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)

    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)

    -- Tabs
    local x = 22
    for _, t in ipairs(TABS) do
        local b = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
        b:SetSize(110, 22)
        b:SetPoint("TOPLEFT", x, -64)
        b:SetText(t.text)
        b.text = b:GetFontString() or b:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        b.key = t.key
        b:SetScript("OnClick", function()
            tab = t.key
            Window.Fill()
        end)
        tabButtons[#tabButtons + 1] = b
        x = x + 114
    end

    -- Search
    local ok
    ok, search = pcall(CreateFrame, "EditBox", nil, win, "SearchBoxTemplate")
    if not ok or not search then
        search = CreateFrame("EditBox", nil, win, "InputBoxTemplate")
    end
    search:SetSize(150, 20)
    search:SetPoint("TOPRIGHT", -26, -65)
    search:SetAutoFocus(false)
    search:HookScript("OnTextChanged", function()
        Window.Fill()
    end)

    -- Column titles
    local nameHead = win:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    nameHead:SetPoint("TOPLEFT", 28, -96)
    nameHead:SetText("Player")
    local marksHead = win:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    marksHead:SetPoint("TOPLEFT", 184, -96)
    marksHead:SetText("Marks")
    local dateHead = win:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    dateHead:SetPoint("TOPRIGHT", -56, -96)
    dateHead:SetText("Changed")

    local inset = CreateFrame("Frame", nil, win)
    inset:SetPoint("TOPLEFT", 22, -112)
    inset:SetPoint("BOTTOMRIGHT", -22, 48)
    content = ScrollArea(inset)
    emptyNote = content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    emptyNote:SetPoint("TOPLEFT", 8, -8)
    emptyNote:SetWidth(440)
    emptyNote:SetJustifyH("LEFT")

    local settings = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    settings:SetSize(120, 24)
    settings:SetPoint("BOTTOMRIGHT", -22, 18)
    settings:SetText("Settings")
    settings:SetScript("OnClick", function()
        win:Hide()
        NL.OpenOptions()
    end)
    local hint = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    hint:SetPoint("BOTTOMLEFT", 24, 24)
    hint:SetText("Click a player to change their marks or remove them.")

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

-- For tests: pick a tab or search without clicking.
function Window.SetTab(key)
    tab = key
    if win and win:IsShown() then
        Window.Fill()
    end
end

function Window.Rows()
    return rows
end

function Window.Search()
    return search
end

NL.OnChange(function()
    if win and win:IsShown() then
        pcall(Window.Fill)
    end
end)
