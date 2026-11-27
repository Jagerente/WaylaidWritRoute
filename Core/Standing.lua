local _, ns = ...

local Standing = {}
ns.Standing = Standing

local TRADE_FACTIONS = { Alliance = 2586, Horde = 2587 }
local RANK_STARTS = { -42000, -6000, -3000, 0, 3000, 9000, 21000, 42000 }
local EXALTED = #RANK_STARTS

local projected = {}

function Standing.Current()
    local faction = TRADE_FACTIONS[UnitFactionGroup("player")]
    return faction and C_Reputation.GetFactionDataByID(faction)
end

function Standing.RankName(rank)
    return _G["FACTION_STANDING_LABEL" .. rank] or tostring(rank)
end

function Standing.IsMax(rank)
    return rank >= EXALTED
end

local function RankOf(value)
    for rank = EXALTED, 1, -1 do
        if value >= RANK_STARTS[rank] then return rank end
    end
    return 1
end

local function Fill(target, rank, value, low, high)
    target.rank, target.value = rank, value
    target.into, target.span = value - low, high - low
    target.left = high - value
    return target
end

function Standing.Now(data, target)
    return Fill(target, data.reaction, data.currentStanding, data.currentReactionThreshold, data.nextReactionThreshold)
end

function Standing.After(data, gain)
    local value = data.currentStanding + gain
    if value < data.nextReactionThreshold then
        return Fill(projected, data.reaction, value, data.currentReactionThreshold, data.nextReactionThreshold)
    end
    local rank = RankOf(value)
    if Standing.IsMax(rank) then return Fill(projected, rank, value, RANK_STARTS[rank], RANK_STARTS[rank]) end
    return Fill(projected, rank, value, RANK_STARTS[rank], RANK_STARTS[rank + 1])
end

local function Changed()
    ns.Fire("STANDING_CHANGED")
end

ns.Listen("LOGIN", function()
    ns.RegisterEvent("UPDATE_FACTION", Changed)
    ns.RegisterEvent("FACTION_STANDING_CHANGED", Changed)
end)
