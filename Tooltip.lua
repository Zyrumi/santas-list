-- Santa's List: player tooltips
-- One line under a marked player's tooltip: "Santa's List: Rude, Looter",
-- and your note under it when there is one.

local _, NL = ...

local function AddMarks(tooltip, name)
    local text = name and NL.MarkText(name)
    if not text then
        return
    end
    tooltip:AddLine(NL.TITLE .. ": " .. text)
    local note = NL.Note(name)
    if note then
        tooltip:AddLine("\"" .. note .. "\"", 0.85, 0.85, 0.85, true)
    end
end

local function AddLine(tooltip)
    if not NL.Get("tooltip") or not tooltip or not tooltip.GetUnit then
        return
    end
    local _, unit = tooltip:GetUnit()
    local name = NL.UnitPlayerName(unit)
    if not name then
        return
    end
    AddMarks(tooltip, name)
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
        and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip)
        pcall(AddLine, tooltip)
    end)
end

-- The Recent Allies list in the Social window builds its own tooltip from
-- the list entry, not from a unit, so add the line there too. Hooking the
-- mixins works because the list's entries are made from them later, when
-- the list is first shown.
local function AddAllyLine(entry, tooltip)
    if not NL.Get("tooltip") then
        return
    end
    local data = entry and entry.elementData
    local name = data and data.characterData and data.characterData.fullName
    if tooltip and tooltip.AddLine then
        AddMarks(tooltip, name)
    end
end

local ALLY_HOOKS = {
    { "RecentAlliesSocialCardMixin", "BuildTooltip" },
    { "RecentAlliesEntryMixin", "BuildRecentAllyTooltip" },
}
local allyHooked = {}

local function HookAllies()
    for i, h in ipairs(ALLY_HOOKS) do
        local mixin = _G[h[1]]
        if not allyHooked[i] and type(mixin) == "table" and type(mixin[h[2]]) == "function" then
            allyHooked[i] = true
            hooksecurefunc(mixin, h[2], function(entry, tooltip)
                pcall(AddAllyLine, entry, tooltip)
            end)
        end
    end
end

HookAllies()
local allyEvents = CreateFrame("Frame")
allyEvents:RegisterEvent("ADDON_LOADED")
allyEvents:SetScript("OnEvent", function(_, _, name)
    if name == "Blizzard_RecentAllies" then
        HookAllies()
    end
end)
