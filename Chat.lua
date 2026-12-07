-- Naughty List: names in chat
-- A marked player's name in chat gets their marks after it:
-- [Bob Smith (Looter)]. Works for every chat type the game shows a sender
-- name for (General, Trade, say, yell, whispers, group, guild).
--
-- Uses the game's own sender name filter, which exists for exactly this:
-- the message itself is never touched. In dungeons and raids the game hides
-- chat names from addons, so no marks show there.

local _, NL = ...

-- Arguments after the decorated name are the chat event's own: text,
-- sender name, language, ...
local function Decorate(event, decoratedName, text, senderName)
    if NL.IsSecret(senderName) or NL.IsSecret(decoratedName) or type(decoratedName) ~= "string" then
        return nil
    end
    local marks = NL.MarkText(senderName, false, " ")
    if not marks then
        return nil
    end
    return decoratedName .. " (" .. marks .. ")"
end

if ChatFrameUtil and ChatFrameUtil.AddSenderNameFilter then
    ChatFrameUtil.AddSenderNameFilter(Decorate)
end

NL.ChatDecorate = Decorate
