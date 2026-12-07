-- Santa's List: trade and whisper warnings
-- Warns (same as the group warnings) when a player with a warning mark
--   * opens a trade with you, or you with them,
--   * whispers you. Only their first whisper per session warns, so a long
--     conversation doesn't keep setting off the alarm.

local _, NL = ...

local whispered = {} -- key -> true once their whisper has warned

local events = CreateFrame("Frame")
events:RegisterEvent("TRADE_SHOW")
events:RegisterEvent("CHAT_MSG_WHISPER")
events:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "TRADE_SHOW" then
        -- While the trade window is open, the other player is the "NPC" unit.
        NL.Alert(NL.UnitPlayerName("NPC"), "is trading with you", "warnTrade")
    elseif event == "CHAT_MSG_WHISPER" then
        local key = NL.Key(arg2)
        if not key or whispered[key] or not NL.WarnsAbout(arg2) then
            return
        end
        if NL.Get("warnWhisper") ~= false then
            whispered[key] = true
        end
        NL.Alert(arg2, "whispered you", "warnWhisper")
    end
end)
