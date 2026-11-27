local _, ns = ...

local Writs = ns.Writs
local Plan = ns.Plan

local Route = {}
ns.Route = Route

local held = {}
local stops = {}
local byPlace = {}

local function GPS()
    local api = EasyFind and EasyFind.API
    return api and api.HasAction("gps", "navigateTrip") and api or nil
end

function Route.HasGPS()
    return GPS() ~= nil
end

local function World(map, x, y)
    local continent, position = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(x, y))
    if not continent or not position then return nil end
    return continent, position.x, position.y
end

local function PlayerWorld()
    local map = C_Map.GetBestMapForUnit("player")
    local position = map and C_Map.GetPlayerMapPosition(map, "player")
    if not position then return nil end
    return World(map, position.x, position.y)
end

local function NewStop(name, map, x, y)
    local stop = { name = name, map = map, x = x, y = y, writs = {} }
    stop.continent, stop.wx, stop.wy = World(map, x, y)
    stops[#stops + 1] = stop
    return stop
end

local function QuestSpot(writ)
    local api = GPS()
    if not api or not Writs.IsActive(writ) then return nil end
    return api.CallAction("gps", "questDestination", writ.quest)
end

local function Collect()
    wipe(stops)
    wipe(byPlace)
    local unplaced = 0
    for _, writ in ipairs(Plan.Held(held)) do
        local spot = writ.spot
        local stop = spot and byPlace[spot]
        if spot and not stop then
            stop = NewStop(spot.name, spot.map, spot.x, spot.y)
            byPlace[spot] = stop
        elseif not spot then
            local dest = QuestSpot(writ)
            if dest then stop = NewStop(Writs.Name(writ), dest.mapID, dest.x, dest.y) end
        end
        if stop then
            stop.writs[#stop.writs + 1] = writ
        else
            unplaced = unplaced + 1
        end
    end
    return unplaced
end

local function Distance(a, wx, wy)
    local dx, dy = a.wx - wx, a.wy - wy
    return dx * dx + dy * dy
end

local function Nearest(list, wx, wy)
    local best, bestIndex
    for index, stop in ipairs(list) do
        if not best or Distance(stop, wx, wy) < Distance(best, wx, wy) then best, bestIndex = stop, index end
    end
    return table.remove(list, bestIndex)
end

local function Chain(list, wx, wy, out)
    while #list > 0 do
        local stop = Nearest(list, wx or list[1].wx, wy or list[1].wy)
        out[#out + 1] = stop
        wx, wy = stop.wx, stop.wy
    end
end

local function ByCount(a, b)
    if #a.stops ~= #b.stops then return #a.stops > #b.stops end
    return a.continent < b.continent
end

local function Order()
    local continent, wx, wy = PlayerWorld()
    local groups, byContinent, lost = {}, {}, {}
    for _, stop in ipairs(stops) do
        if stop.continent then
            local group = byContinent[stop.continent]
            if not group then
                group = { continent = stop.continent, stops = {} }
                byContinent[stop.continent] = group
                groups[#groups + 1] = group
            end
            group.stops[#group.stops + 1] = stop
        else
            lost[#lost + 1] = stop
        end
    end
    table.sort(groups, ByCount)
    local ordered = {}
    local here = byContinent[continent]
    if here then Chain(here.stops, wx, wy, ordered) end
    for _, group in ipairs(groups) do
        if group ~= here then Chain(group.stops, nil, nil, ordered) end
    end
    for _, stop in ipairs(lost) do ordered[#ordered + 1] = stop end
    return ordered
end

local TURN_IN_MARK = "turnin"

local function Destination(stop)
    local count = #stop.writs
    local name = count > 1 and string.format(ns.L.ROUTE_STOP, stop.name, count) or stop.name
    return {
        name = name, npcName = stop.name, mapID = stop.map, x = stop.x, y = stop.y,
        icon = Writs.Icon(stop.writs[1].item), questMark = TURN_IN_MARK,
    }
end

local function MarkFirst(stop)
    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(stop.map, stop.x, stop.y))
    C_SuperTrack.SetSuperTrackedUserWaypoint(true)
end

function Route.Start()
    local unplaced = Collect()
    if #stops == 0 then
        ns.Print(unplaced > 0 and ns.L.ROUTE_UNPLACED_ONLY or ns.L.ROUTE_EMPTY)
        return
    end
    local ordered = Order()
    local api = GPS()
    if api then
        local list = {}
        for index, stop in ipairs(ordered) do list[index] = Destination(stop) end
        api.CallAction("gps", "navigateTrip", list, { popout = true })
    else
        MarkFirst(ordered[1])
        ns.Print(string.format(ns.L.ROUTE_WAYPOINT, ordered[1].name, Writs.ZoneName(ordered[1].map)))
    end
    if unplaced > 0 then ns.Print(string.format(ns.L.ROUTE_SKIPPED, unplaced)) end
end
