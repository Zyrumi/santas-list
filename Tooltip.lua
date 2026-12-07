-- Naughty List: player tooltips
-- One line under a marked player's tooltip: "Naughty List: Ninja, Rude".

local _, NL = ...

local function AddLine(tooltip)
    if not tooltip or not tooltip.GetUnit then
        return
    end
    local _, unit = tooltip:GetUnit()
    local name = NL.UnitPlayerName(unit)
    if not name then
        return
    end
    local text = NL.MarkText(name)
    if text then
        tooltip:AddLine(NL.TITLE .. ": " .. text)
    end
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
        and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip)
        pcall(AddLine, tooltip)
    end)
end
