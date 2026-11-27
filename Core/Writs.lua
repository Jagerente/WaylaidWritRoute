local _, ns = ...

local Writs = { list = ns.WRITS, byWrit = {}, items = {}, zones = {}, byZone = {} }
ns.Writs = Writs

Writs.UNKNOWN = 0

local NAME_DELAY = 0.2
local QUEST_DELAY = 0.3
local CONTINENT = Enum.UIMapType.Continent

local GetItemNameByID, GetItemIconByID = C_Item.GetItemNameByID, C_Item.GetItemIconByID
local IsQuestFlaggedCompleted, IsOnQuest = C_QuestLog.IsQuestFlaggedCompleted, C_QuestLog.IsOnQuest

local turnedIn = {}
local zoneNames = {}

local function AddToZone(writ)
    local zone = Writs.byZone[writ.zone]
    if not zone then
        zone = { map = writ.zone, writs = {} }
        Writs.byZone[writ.zone] = zone
        Writs.zones[#Writs.zones + 1] = zone
    end
    zone.writs[#zone.writs + 1] = writ
end

for _, writ in ipairs(ns.WRITS) do
    writ.spot = writ.place and ns.PLACES[writ.place]
    writ.zone = writ.spot and writ.spot.map or Writs.UNKNOWN
    Writs.byWrit[writ.writ] = writ
    Writs.items[writ.writ] = true
    Writs.items[writ.item] = true
    AddToZone(writ)
end

function Writs.ItemName(item)
    return GetItemNameByID(item) or string.format(ns.L.ITEM_LOADING, item)
end

function Writs.Name(writ)
    return Writs.ItemName(writ.item)
end

function Writs.Icon(item)
    return GetItemIconByID(item)
end

function Writs.ZoneName(map)
    if map == Writs.UNKNOWN then return ns.L.ZONE_UNKNOWN end
    local name = zoneNames[map]
    if not name then
        local info = C_Map.GetMapInfo(map)
        name = info and info.name or tostring(map)
        zoneNames[map] = name
    end
    return name
end

function Writs.Before(a, b)
    if a.zone ~= b.zone then
        if (a.zone == Writs.UNKNOWN) ~= (b.zone == Writs.UNKNOWN) then return b.zone == Writs.UNKNOWN end
        return Writs.ZoneName(a.zone) < Writs.ZoneName(b.zone)
    end
    return Writs.Name(a) < Writs.Name(b)
end

function Writs.IsDone(writ)
    local expires = turnedIn[writ.quest]
    if expires and GetTime() < expires then return true end
    return IsQuestFlaggedCompleted(writ.quest) == true
end

function Writs.IsActive(writ)
    return IsOnQuest(writ.quest) == true
end

function Writs.ContinentOf(map)
    local info = C_Map.GetMapInfo(map)
    while info and info.mapType ~= CONTINENT do
        info = info.parentMapID and info.parentMapID > 0 and C_Map.GetMapInfo(info.parentMapID) or nil
    end
    return info and info.mapID
end

local function OnContinent(map, continent, x, y)
    local left, right, top, bottom = C_Map.GetMapRectOnMap(map, continent)
    if not left then return nil end
    return left + (right - left) * x, top + (bottom - top) * y
end

local function Locate(zone)
    zone.continent = Writs.ContinentOf(zone.map)
    if not zone.continent then return end
    local sumX, sumY, count = 0, 0, 0
    for _, writ in ipairs(zone.writs) do
        local x, y = OnContinent(zone.map, zone.continent, writ.spot.x, writ.spot.y)
        if x then
            sumX, sumY, count = sumX + x, sumY + y, count + 1
        end
    end
    if count > 0 then zone.x, zone.y = sumX / count, sumY / count end
end

local continents

function Writs.Continents()
    if continents then return continents end
    continents = {}
    local seen = {}
    for _, zone in ipairs(Writs.zones) do
        if zone.map ~= Writs.UNKNOWN then
            Locate(zone)
            local continent = zone.continent
            if continent and zone.x and not seen[continent] then
                seen[continent] = true
                continents[#continents + 1] = continent
            end
        end
    end
    table.sort(continents)
    return continents
end

function Writs.ZonesOn(continent, out)
    wipe(out)
    for _, zone in ipairs(Writs.zones) do
        if zone.continent == continent and zone.x then out[#out + 1] = zone end
    end
    return out
end

local function OnItemLoaded(item)
    if not Writs.items[item] then return end
    ns.Schedule("names", NAME_DELAY, function() ns.Fire("NAMES_CHANGED") end)
end

local function QuestsChanged()
    ns.Schedule("quests", QUEST_DELAY, function() ns.Fire("QUESTS_CHANGED") end)
end

local function DailyResetIn()
    local seconds = C_DateAndTime.GetSecondsUntilDailyReset()
    return seconds and seconds > 0 and seconds or 0
end

local function OnTurnedIn(quest)
    turnedIn[quest] = GetTime() + DailyResetIn()
    QuestsChanged()
end

ns.Listen("LOGIN", function()
    ns.RegisterEvent("ITEM_DATA_LOAD_RESULT", OnItemLoaded)
    ns.RegisterEvent("QUEST_TURNED_IN", OnTurnedIn)
    ns.RegisterEvent("QUEST_ACCEPTED", QuestsChanged)
    ns.RegisterEvent("QUEST_REMOVED", QuestsChanged)
    for item in pairs(Writs.items) do
        C_Item.RequestLoadItemDataByID(item)
    end
end)
