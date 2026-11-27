local _, ns = ...

local Market = ns.Market
local Plan = ns.Plan

local Shopper = {}
ns.Shopper = Shopper

Shopper.HAVE = "have"
Shopper.UNKNOWN = "unknown"
Shopper.SEARCHING = "searching"
Shopper.MISSING = "missing"
Shopper.BUYING = "buying"
Shopper.BUYABLE = "buyable"

local ARM_DELAY = 1
local RANK = { buying = 1, missing = 2, searching = 3, unknown = 4, buyable = 5 }

local armed
local totals = { cost = 0, count = 0, rep = 0, missing = 0 }

local function Changed()
    ns.Fire("SHOPPER_CHANGED")
end

local function Disarm()
    if not armed then return end
    armed = nil
    Changed()
end

local function NewPart(isWrit)
    return { isWrit = isWrit, need = 0 }
end

local function Parts(entry)
    local parts = entry.parts
    if not parts then
        parts = { NewPart(true), NewPart(false) }
        entry.parts = parts
    end
    local writ = entry.writ
    parts[1].item, parts[1].need = writ.writ, entry.needWrit
    parts[2].item, parts[2].need = writ.item, entry.needItem
    for _, part in ipairs(parts) do
        part.offer = part.need > 0 and Market.offers[part.item] or nil
    end
    return parts
end
Shopper.Parts = Parts

local function PartState(part)
    local offer = part.offer
    if not offer then return Shopper.UNKNOWN end
    local status = Market.Status(offer)
    if status == Market.BUYING then return Shopper.BUYING end
    if status == Market.CONFIRM then return Shopper.BUYABLE end
    if status == Market.IDLE then return Shopper.UNKNOWN end
    if status == Market.QUEUED or status == Market.SEARCHING then return Shopper.SEARCHING end
    if not Market.Enough(offer, part.need) then return Shopper.MISSING end
    return Shopper.BUYABLE
end
Shopper.PartState = PartState

function Shopper.State(entry)
    if entry.ready then return Shopper.HAVE end
    local worst
    for _, part in ipairs(Parts(entry)) do
        if part.need > 0 then
            local state = PartState(part)
            if not worst or RANK[state] < RANK[worst] then worst = state end
        end
    end
    return worst
end

function Shopper.Cost(entry)
    local cost = 0
    for _, part in ipairs(Parts(entry)) do
        if part.need > 0 then
            local partCost = part.offer and Market.CostFor(part.offer, part.need)
            if not partCost then return nil end
            cost = cost + partCost
        end
    end
    return cost
end

local function Scarcity(part)
    return Market.Available(part.offer) - part.need
end

local function Scarcer(part, best)
    local mine, theirs = Scarcity(part), Scarcity(best)
    return mine < theirs or (mine == theirs and not part.isWrit)
end

function Shopper.NextPart(entry)
    if Shopper.State(entry) ~= Shopper.BUYABLE then return nil end
    local best
    for _, part in ipairs(entry.parts) do
        if part.need > 0 then
            if Market.Status(part.offer) == Market.CONFIRM then return part end
            if not best or Scarcer(part, best) then best = part end
        end
    end
    return best
end

local function Affordable(part)
    return Market.NextCost(part.offer) <= GetMoney()
end

function Shopper.Next()
    for _, entry in ipairs(Plan.entries) do
        if entry.included then
            local part = Shopper.NextPart(entry)
            if part and Affordable(part) then return entry, part end
        end
    end
end

function Shopper.IsArmed(part)
    return armed ~= nil and part ~= nil and armed.offer == part.offer
end

function Shopper.ArmReady()
    return armed ~= nil and GetTime() - armed.at >= ARM_DELAY
end

function Shopper.IsPartPoor(part)
    return not Affordable(part)
end

function Shopper.IsPoor(entry)
    local part = Shopper.NextPart(entry)
    return part ~= nil and not Affordable(part)
end

function Shopper.CanBuy(entry, part)
    return entry.included and part.need > 0 and not Market.IsBusy() and Shopper.State(entry) == Shopper.BUYABLE
        and PartState(part) == Shopper.BUYABLE and Affordable(part)
end

function Shopper.BuyPart(entry, part)
    if not entry or not part or not Shopper.CanBuy(entry, part) then return end
    local offer = part.offer
    if Market.IsRisky(offer) then
        if not Shopper.IsArmed(part) then
            armed = { offer = offer, at = GetTime() }
            C_Timer.After(ARM_DELAY, Changed)
            Changed()
            return
        end
        if not Shopper.ArmReady() then return end
    end
    armed = nil
    Market.Buy(offer)
end

local function FindEntry(entry)
    for _, part in ipairs(Parts(entry)) do
        if part.offer then Market.Find(part.offer) end
    end
end

function Shopper.FindPrices(entry)
    if entry then return FindEntry(entry) end
    for _, each in ipairs(Plan.entries) do
        if each.included then FindEntry(each) end
    end
end

function Shopper.UnknownCount()
    local count = 0
    for _, entry in ipairs(Plan.entries) do
        if entry.included and Shopper.State(entry) == Shopper.UNKNOWN then count = count + 1 end
    end
    return count
end

function Shopper.Main()
    if Shopper.UnknownCount() > 0 then
        Shopper.FindPrices()
    else
        Shopper.BuyPart(Shopper.Next())
    end
end

function Shopper.Refresh(entry, part)
    Disarm()
    if part then
        Market.Refresh(part.offer)
    elseif entry then
        for _, each in ipairs(Parts(entry)) do
            if each.offer then Market.Refresh(each.offer) end
        end
    else
        Market.Refresh()
    end
end

function Shopper.Totals()
    totals.cost, totals.count, totals.rep, totals.missing = 0, 0, 0, 0
    for _, entry in ipairs(Plan.entries) do
        if entry.included then
            totals.rep = totals.rep + entry.writ.rep
            local state = Shopper.State(entry)
            local cost = state ~= Shopper.HAVE and Shopper.Cost(entry)
            if state == Shopper.MISSING then
                totals.missing = totals.missing + 1
            elseif cost then
                totals.cost = totals.cost + cost
                totals.count = totals.count + 1
            end
        end
    end
    return totals
end

ns.Listen("PLAN_CHANGED", Disarm)
ns.Listen("PURCHASE_DONE", Disarm)
ns.Listen("LOGIN", function()
    ns.RegisterEvent("PLAYER_MONEY", Changed)
end)
