local _, ns = ...

local OPTIONS_WORDS = { options = true, config = true, settings = true }

SLASH_WAYLAIDWRITROUTE1 = "/writs"
SLASH_WAYLAIDWRITROUTE2 = "/waylaidwritroute"
SlashCmdList.WAYLAIDWRITROUTE = function(message)
    local word = strtrim(message or ""):lower()
    if OPTIONS_WORDS[word] then
        ns.Options.Toggle()
    else
        ns.TripWindow.Toggle()
    end
end

function WaylaidWritRoute_OnAddonCompartmentClick(_, mouseButton)
    if mouseButton == "RightButton" then
        ns.Options.Toggle()
    else
        ns.TripWindow.Toggle()
    end
end
