local _, ns = ...

local Prices = {}
ns.Prices = Prices

local MAX_AGE = 14 * 24 * 60 * 60

local stored
local earlier = {}

local function AuctionatorPrice(item)
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    if not (api and api.GetAuctionPriceByItemID) then return nil end
    local price = api.GetAuctionPriceByItemID(ns.ADDON, item)
    return type(price) == "number" and price > 0 and price or nil
end

local function Fresh(record)
    return record ~= nil and time() - record.t <= MAX_AGE
end

local function Open()
    if stored then return stored end
    local faction = UnitFactionGroup("player") or ""
    local key = GetRealmName() .. "-" .. faction
    local history = ns.db.prices
    local realmless = "-" .. faction
    if not history[key] and history[realmless] then
        history[key], history[realmless] = history[realmless], nil
    end
    history[key] = history[key] or {}
    stored = history[key]
    for item, record in pairs(stored) do earlier[item] = record end
    return stored
end

function Prices.Remember(item, unitPrice)
    Open()[item] = { p = math.floor(unitPrice + 0.5), t = time() }
end

function Prices.Usual(item)
    Open()
    local record = earlier[item]
    if Fresh(record) then return record.p end
    return AuctionatorPrice(item)
end

function Prices.Known(item)
    local record = Open()[item]
    if Fresh(record) then return record.p end
    return AuctionatorPrice(item)
end
