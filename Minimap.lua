-- Santa's List: minimap button and the minimap's addon menu
--   Left-click:  the list window
--   Right-click: settings
--   Drag:        move the button around the minimap's edge
-- The button can be hidden in the settings; the entry in the minimap's
-- addon menu is always there.

local _, NL = ...

NL.ICON = "Interface\\Icons\\INV_Holiday_Christmas_Present_01"

local GAP = 5 -- how far outside the minimap's edge
local button

local function Saved()
    return NL.Settings().minimap
end

local function Place()
    if not button then
        return
    end
    local radius = (Minimap:GetWidth() or 140) / 2 + GAP
    local r = math.rad(Saved().angle or 200)
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(r) * radius, math.sin(r) * radius)
end

local function FollowCursor()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale() or 1
    if not (mx and my and cx and cy) then
        return
    end
    local dx, dy = cx / scale - mx, cy / scale - my
    local a = math.deg(math.atan2 and math.atan2(dy, dx) or math.atan(dy, dx))
    if a < 0 then
        a = a + 360
    end
    Saved().angle = a
    Place()
end

local function Click(mouse)
    if mouse == "RightButton" then
        NL.OpenOptions()
    elseif NL.Window then
        NL.Window.Toggle()
    end
end

local function Tooltip(owner, anchor)
    GameTooltip:SetOwner(owner, anchor or "ANCHOR_LEFT")
    GameTooltip:SetText(NL.TITLE, 1, 0.82, 0)
    GameTooltip:AddLine("Left-click: Open the list", 1, 1, 1, true)
    GameTooltip:AddLine("Right-click: Settings", 1, 1, 1, true)
    if owner == button then
        GameTooltip:AddLine("Drag: Move", 0.6, 0.6, 0.6, true)
    end
    GameTooltip:Show()
end

local function Create()
    button = CreateFrame("Button", "SantasListMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 8)
    button:RegisterForClicks("AnyUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetSize(22, 22)
    bg:SetPoint("CENTER", 0, 1)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(NL.ICON)
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", 0, 1)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")

    button:SetScript("OnClick", function(_, mouse) Click(mouse) end)
    button:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", FollowCursor)
    end)
    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)
    button:SetScript("OnEnter", function(self) Tooltip(self) end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Refresh()
    if not Minimap then
        return
    end
    if Saved().hide then
        if button then
            button:Hide()
        end
        return
    end
    if not button then
        Create()
    end
    Place()
    button:Show()
end
NL.RefreshMinimap = Refresh

local function AddMenuEntry()
    local menu = AddonCompartmentFrame
    if not (menu and menu.RegisterAddon) then
        return
    end
    menu:RegisterAddon({
        text = NL.TITLE,
        icon = NL.ICON,
        notCheckable = true,
        func = function(_, inputData)
            Click(type(inputData) == "table" and inputData.buttonName or "LeftButton")
        end,
        funcOnEnter = function(btn) Tooltip(btn, "ANCHOR_LEFT") end,
        funcOnLeave = function() GameTooltip:Hide() end,
    })
end

NL.OnSetting(Refresh)

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
    local ok, err = pcall(Refresh)
    if not ok then
        NL.Print("minimap button: " .. tostring(err))
    end
    ok, err = pcall(AddMenuEntry)
    if not ok then
        NL.Print("addon menu: " .. tostring(err))
    end
end)
