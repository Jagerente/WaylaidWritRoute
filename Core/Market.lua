local _, ns = ...

local Inventory = ns.Inventory
local Prices = ns.Prices
local Plan = ns.Plan

local Market = { open = false, offers = {} }
ns.Market = Market

Market.IDLE = "idle"
Market.QUEUED = "queued"
Market.SEARCHING = "searching"
Market.READY = "ready"
Market.NONE = "none"
Market.BUYING = "buying"
Market.CONFIRM = "confirm"

local COMMODITY, ITEM = "commodity", "item"
local SEARCH_ATTEMPTS = 3
local KEY_RETRY = 1
local PURCHASE_TIMEOUT = 10
local RESEARCH_DELAY = 0.5
local PERCENT = 100

local offers = Market.offers
local needs = {}
local seen = {}
local accepted = {}
local waitingKeys = {}
local purchase, purchaseTimer

local function Changed()
    ns.Fire("MARKET_CHANGED")
end

local function Pump()
    ns.AuctionQueue:Pump()
end

local function Ceiling(base)
    return base * (1 + ns.db.priceStep / PERCENT)
end

function Market.Status(offer)
    if purchase and purchase.offer == offer then
        return purchase.quote and Market.CONFIRM or Market.BUYING
    end
    if offer.search then return offer.search end
    if not offer.lots then return Market.IDLE end
    return offer.base and Market.READY or Market.NONE
end

function Market.IsBusy()
    return purchase ~= nil and not purchase.quote
end

function Market.AnySearching()
    for _, offer in pairs(offers) do
        if offer.search then return true end
    end
    return false
end

local function ClearPrice(offer)
    offer.base, offer.beyond, offer.auction = nil, nil, nil
    offer.quantity, offer.cost, offer.nextCost, offer.nextQuantity = 0, 0, 0, 0
end

local function TakeWithinCeiling(offer)
    local ceiling = Ceiling(offer.base)
    for _, lot in ipairs(offer.lots) do
        if offer.quantity >= offer.need then return end
        if lot.unitPrice > ceiling then
            offer.beyond = lot.unitPrice
            return
        end
        local take = math.min(offer.need - offer.quantity, lot.quantity)
        offer.quantity = offer.quantity + take
        offer.cost = offer.cost + take * lot.unitPrice
    end
end

local function Reprice(offer)
    ClearPrice(offer)
    local cheapest = offer.lots and offer.lots[1]
    if not cheapest then return end
    offer.base = cheapest.unitPrice
    TakeWithinCeiling(offer)
    if offer.kind == COMMODITY then
        offer.nextCost, offer.nextQuantity = offer.cost, offer.quantity
    elseif offer.quantity > 0 then
        offer.auction = cheapest
        offer.nextCost, offer.nextQuantity = cheapest.unitPrice, 1
    end
end

function Market.NextCost(offer)
    if purchase and purchase.offer == offer and purchase.quote then return purchase.quote end
    return offer.nextCost
end

function Market.SeenPrice(item)
    return seen[item]
end

function Market.Usual(offer)
    if accepted[offer.item] then return nil end
    return Prices.Usual(offer.item)
end

function Market.IsRaised(offer)
    local first = seen[offer.item]
    return offer.base ~= nil and first ~= nil and offer.base > Ceiling(first)
end

function Market.IsPricey(offer)
    local limit, usual = ns.db.priceLimit, Market.Usual(offer)
    return limit > 0 and offer.base ~= nil and usual ~= nil and offer.base > usual * (1 + limit / PERCENT)
end

function Market.IsRisky(offer)
    return Market.Status(offer) == Market.CONFIRM or Market.IsRaised(offer) or Market.IsPricey(offer)
end

function Market.CostFor(offer, count)
    if not offer.base then return nil end
    local left, cost = count, 0
    for _, lot in ipairs(offer.lots) do
        if left <= 0 then break end
        local take = math.min(left, lot.quantity)
        cost = cost + take * lot.unitPrice
        left = left - take
    end
    if left > 0 then return nil end
    return cost
end

function Market.Available(offer)
    local count = 0
    for _, lot in ipairs(offer.lots or {}) do count = count + lot.quantity end
    return count
end

function Market.Enough(offer, count)
    return offer.base ~= nil and offer.quantity > 0 and Market.Available(offer) >= count
end

local function KindOf(offer)
    if offer.kind then return offer.kind end
    local info = C_AuctionHouse.GetItemKeyInfo(offer.key)
    if info then offer.kind = info.isCommodity and COMMODITY or ITEM end
    return offer.kind
end

local searcher = {}

local function Queue(offer)
    offer.search = Market.QUEUED
    ns.AuctionQueue:Add(searcher, offer.item)
end

local function Enqueue(offer, again)
    if offer.search or (purchase and purchase.offer == offer) then return end
    if offer.lots and not again then return end
    offer.attempts = 0
    Queue(offer)
end

local function Store(offer, lots)
    offer.lots, offer.search = lots, nil
    Reprice(offer)
    if offer.base then
        Prices.Remember(offer.item, offer.base)
        seen[offer.item] = seen[offer.item] or offer.base
    end
    Changed()
end

local function Retry(offer)
    offer.attempts = offer.attempts + 1
    if offer.attempts < SEARCH_ATTEMPTS then return Queue(offer) end
    Store(offer, {})
end

local function RequeueWaitingKeys()
    for item in pairs(waitingKeys) do
        local offer = offers[item]
        if offer and offer.search == Market.QUEUED then ns.AuctionQueue:Add(searcher, item) end
    end
    wipe(waitingKeys)
    Pump()
end

function searcher.Begin(item)
    local offer = offers[item]
    if not offer or offer.search ~= Market.QUEUED then return false end
    if not KindOf(offer) then
        waitingKeys[item] = true
        ns.Schedule("itemKeys", KEY_RETRY, RequeueWaitingKeys)
        return false
    end
    offer.search = Market.SEARCHING
    Changed()
    return true
end

function searcher.TimedOut(item)
    local offer = offers[item]
    if offer and offer.search == Market.SEARCHING then Retry(offer) end
end

local function OnItemKeyInfo(item)
    if waitingKeys[item] then RequeueWaitingKeys() end
end

local function ReadCommodities(item)
    local lots = {}
    for index = 1, C_AuctionHouse.GetNumCommoditySearchResults(item) do
        local result = C_AuctionHouse.GetCommoditySearchResultInfo(item, index)
        local available = result and result.quantity - (result.numOwnerItems or 0) or 0
        if available > 0 then lots[#lots + 1] = { quantity = available, unitPrice = result.unitPrice } end
    end
    return lots
end

local function ByUnitPrice(a, b)
    return a.unitPrice < b.unitPrice
end

local function ReadItems(itemKey)
    local lots = {}
    for index = 1, C_AuctionHouse.GetNumItemSearchResults(itemKey) do
        local result = C_AuctionHouse.GetItemSearchResultInfo(itemKey, index)
        if result and result.buyoutAmount and result.quantity > 0 and not result.containsOwnerItem then
            lots[#lots + 1] = { auctionID = result.auctionID, quantity = result.quantity, unitPrice = result.buyoutAmount }
        end
    end
    table.sort(lots, ByUnitPrice)
    return lots
end

local function Answered(has, full, quantity)
    return has and (full or quantity > 0)
end

local function TakeResults(offer, answered, read)
    if answered then
        Store(offer, read())
    elseif offer.search == Market.SEARCHING then
        Retry(offer)
    end
end

local function Accepts(offer, kind)
    return offer ~= nil and not (purchase and purchase.offer == offer) and KindOf(offer) == kind
end

local function OnCommodityResults(item)
    local offer = offers[item]
    if Accepts(offer, COMMODITY) then
        local AH = C_AuctionHouse
        local answered = Answered(AH.HasSearchResults(offer.key), AH.HasFullCommoditySearchResults(item),
            AH.GetCommoditySearchResultsQuantity(item))
        TakeResults(offer, answered, function() return ReadCommodities(item) end)
    end
    ns.AuctionQueue:Done(searcher, item)
end

local function OnItemResults(itemKey)
    local item = itemKey and itemKey.itemID
    local offer = item and offers[item]
    if Accepts(offer, ITEM) then
        local AH = C_AuctionHouse
        local answered = Answered(AH.HasSearchResults(itemKey), AH.HasFullItemSearchResults(itemKey),
            AH.GetItemSearchResultsQuantity(itemKey))
        TakeResults(offer, answered, function() return ReadItems(itemKey) end)
    end
    ns.AuctionQueue:Done(searcher, item)
end

local function NewOffer(item)
    local offer = { item = item, key = C_AuctionHouse.MakeItemKey(item), need = 0, attempts = 0 }
    ClearPrice(offer)
    KindOf(offer)
    offers[item] = offer
    return offer
end

function Market.Sync()
    Plan.Needs(needs)
    for item, offer in pairs(offers) do
        offer.need = needs[item] or 0
    end
    for item, need in pairs(needs) do
        local offer = offers[item] or NewOffer(item)
        offer.need = need
    end
    for _, offer in pairs(offers) do Reprice(offer) end
    Changed()
end

function Market.Find(offer)
    Enqueue(offer)
    Changed()
    Pump()
end

local function DropQuote()
    if not (purchase and purchase.quote) then return end
    C_AuctionHouse.CancelCommoditiesPurchase()
    purchase = nil
end

function Market.Refresh(offer)
    if not offer or (purchase and purchase.offer == offer) then DropQuote() end
    if offer then
        Enqueue(offer, true)
    else
        for _, each in pairs(offers) do
            if each.need > 0 then Enqueue(each, true) end
        end
    end
    Changed()
    Pump()
end

local function Finish()
    if purchaseTimer then purchaseTimer:Cancel() end
    local done = purchase
    purchase, purchaseTimer = nil, nil
    return done
end

local function Failed()
    local offer = Finish().offer
    offer.search = Market.QUEUED
    C_Timer.After(RESEARCH_DELAY, function()
        if offers[offer.item] == offer and offer.search == Market.QUEUED then
            ns.AuctionQueue:Add(searcher, offer.item)
            Pump()
        end
    end)
    Changed()
    ns.Fire("PURCHASE_DONE")
end

local function StartTimer()
    if purchaseTimer then purchaseTimer:Cancel() end
    local current = purchase
    purchaseTimer = C_Timer.NewTimer(PURCHASE_TIMEOUT, function()
        if purchase == current and not purchase.quote then Failed() end
    end)
end

local function Begin(offer, quantity, limit, auction)
    DropQuote()
    purchase = {
        offer = offer, quantity = quantity, limit = limit, auction = auction,
        totalBefore = Inventory.Total(offer.item),
    }
    StartTimer()
    Changed()
end

local function Confirm()
    C_AuctionHouse.ConfirmCommoditiesPurchase(purchase.offer.item, purchase.quantity)
    purchase.quote = nil
    StartTimer()
    Changed()
end

function Market.Buy(offer)
    if Market.IsBusy() or not offer then return false end
    local status = Market.Status(offer)
    if status == Market.CONFIRM then
        Confirm()
        return true
    end
    if status ~= Market.READY or offer.nextQuantity <= 0 then return false end
    seen[offer.item] = offer.base
    accepted[offer.item] = true
    if offer.kind == COMMODITY then
        C_AuctionHouse.StartCommoditiesPurchase(offer.item, offer.quantity)
        Begin(offer, offer.quantity, offer.cost)
    else
        C_AuctionHouse.PlaceBid(offer.auction.auctionID, offer.auction.unitPrice)
        Begin(offer, 1, nil, offer.auction)
    end
    return true
end

local function OnPriceUpdated(_, totalPrice)
    if not purchase or purchase.quote or purchase.offer.kind ~= COMMODITY then return end
    if totalPrice <= purchase.limit then return Confirm() end
    if purchaseTimer then purchaseTimer:Cancel() end
    purchase.quote, purchaseTimer = totalPrice, nil
    Changed()
    ns.Fire("PURCHASE_DONE")
end

local function TakeUnits(lots, quantity)
    local left = quantity
    while left > 0 and lots[1] do
        local lot = lots[1]
        local take = math.min(left, lot.quantity)
        lot.quantity, left = lot.quantity - take, left - take
        if lot.quantity == 0 then table.remove(lots, 1) end
    end
end

local function TakeAuction(lots, auction)
    auction.quantity = auction.quantity - 1
    if auction.quantity > 0 then return end
    for index, lot in ipairs(lots) do
        if lot == auction then return table.remove(lots, index) end
    end
end

local function Bought()
    local done = Finish()
    local offer = done.offer
    if offer.lots and done.auction then
        TakeAuction(offer.lots, done.auction)
    elseif offer.lots then
        TakeUnits(offer.lots, done.quantity)
    end
    Reprice(offer)
    Inventory.AddBought(offer.item, done.quantity, done.totalBefore)
    Changed()
    ns.Fire("PURCHASE_DONE")
end

local function OnFailure()
    if Market.IsBusy() then Failed() end
end

local function OnCommodityBought()
    if Market.IsBusy() and purchase.offer.kind == COMMODITY then Bought() end
end

local function OnPurchaseCompleted(auctionID)
    if Market.IsBusy() and purchase.auction and purchase.auction.auctionID == auctionID then Bought() end
end

local function Reset()
    if purchase and purchase.offer.kind == COMMODITY then C_AuctionHouse.CancelCommoditiesPurchase() end
    Finish()
    ns.AuctionQueue:Clear(searcher)
    wipe(offers)
    wipe(seen)
    wipe(accepted)
    wipe(waitingKeys)
end

function Market.SetOpen(open)
    if Market.open == open then return end
    Market.open = open
    if open then Market.Sync() end
end

local function OnClosed()
    Market.open = false
    Reset()
    Changed()
end

ns.Listen("PLAN_CHANGED", function()
    if Market.open then Market.Sync() end
end)

ns.Listen("SETTING_CHANGED", function(key)
    if key ~= nil and key ~= "priceStep" and key ~= "priceLimit" then return end
    for _, offer in pairs(offers) do Reprice(offer) end
    Changed()
end)

ns.Listen("LOGIN", function()
    ns.RegisterEvent("AUCTION_HOUSE_CLOSED", OnClosed)
    ns.RegisterEvent("ITEM_KEY_ITEM_INFO_RECEIVED", OnItemKeyInfo)
    ns.RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED", OnCommodityResults)
    ns.RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED", OnItemResults)
    ns.RegisterEvent("COMMODITY_PRICE_UPDATED", OnPriceUpdated)
    ns.RegisterEvent("COMMODITY_PRICE_UNAVAILABLE", OnFailure)
    ns.RegisterEvent("COMMODITY_PURCHASE_SUCCEEDED", OnCommodityBought)
    ns.RegisterEvent("COMMODITY_PURCHASE_FAILED", OnFailure)
    ns.RegisterEvent("AUCTION_HOUSE_SHOW_ERROR", OnFailure)
    ns.RegisterEvent("AUCTION_HOUSE_PURCHASE_COMPLETED", OnPurchaseCompleted)
end)
