-- Santa's List: shared look for the list window and the rate-your-group card
-- A parchment page in a dialog border, dark ink text (never gold on
-- parchment) and mark icons.

local _, NL = ...

local UI = {}
NL.UI = UI

UI.INK = { 0.20, 0.12, 0.05 }        -- dark brown ink
UI.INK_MUTED = { 0.42, 0.31, 0.18 }
UI.INK_TITLE = { 0.45, 0.07, 0.04 }  -- dark red, for page titles
-- Darker than the chat colors so they read on parchment.
UI.NICE_INK = "1c3f8a"
UI.NAUGHTY_INK = "8a1c14"

function UI.Ink(fs, color)
    color = color or UI.INK
    fs:SetTextColor(color[1], color[2], color[3])
    if fs.SetShadowOffset then
        fs:SetShadowOffset(0, 0)
    end
end

-- Inline icon for font strings, with the icon's own border trimmed.
function UI.Icon(name, size)
    return ("|TInterface\\Icons\\%s:%d:%d:0:0:64:64:5:59:5:59|t"):format(name, size, size)
end

-- Dialog border with the parchment of quest and book pages inside, plain
-- parchment color if this client doesn't have it. Movable by dragging.
function UI.Page(frame)
    frame:SetBackdrop({
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    local page = frame:CreateTexture(nil, "BACKGROUND")
    page:SetPoint("TOPLEFT", 11, -12)
    page:SetPoint("BOTTOMRIGHT", -12, 11)
    if not (page.SetAtlas and page:SetAtlas("QuestBG-Parchment")) then
        page:SetColorTexture(0.91, 0.85, 0.70)
    end
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
end
