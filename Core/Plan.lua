local _, ns = ...

local Writs = ns.Writs
local Inventory = ns.Inventory

local Plan = { entries = {}, groups = {} }
ns.Plan = Plan

local entries, groups = Plan.entries, Plan.groups
local byWrit = {}
local spare = {}

local function Changed()
    ns.Fire("PLAN_CHANGED")
end

function Plan.IsZoneSelected(map)
    return ns.charDB.zones[map] == true
end

function Plan.ToggleZone(map)
    ns.charDB.zones[map] = not Plan.IsZoneSelected(map) or nil
    Plan.Rebuild()
end

function Plan.ClearZones()
    wipe(ns.charDB.zones)
    Plan.Rebuild()
end

function Plan.HasZones()
    return next(ns.charDB.zones) ~= nil
end

function Plan.IsIncluded(writ)
    return not ns.charDB.skip[writ.writ]
end

function Plan.SetIncluded(writ, included)
    ns.charDB.skip[writ.writ] = not included or nil
    Plan.Refresh()
end

local function HasWrit(writ)
    return Writs.IsActive(writ) or Inventory.Have(writ.writ) > 0
end

local function Allot(item, count)
    local left = spare[item]
    if not left then left = Inventory.Have(item) end
    local taken = math.min(left, count)
    spare[item] = left - taken
    return taken
end

local function Fill(entry)
    local writ = entry.writ
    entry.included = Plan.IsIncluded(writ)
    entry.active = Writs.IsActive(writ)
    entry.needWrit = HasWrit(writ) and 0 or 1
    entry.haveItem = Allot(writ.item, writ.count)
    entry.needItem = writ.count - entry.haveItem
    entry.ready = entry.needWrit == 0 and entry.needItem == 0
end

local function ByWrit(a, b)
    return Writs.Before(a.writ, b.writ)
end

local function NewEntry(writ)
    local entry = byWrit[writ] or { writ = writ, zone = writ.zone }
    byWrit[writ] = entry
    return entry
end

local function Group(entries)
    wipe(groups)
    local current
    for _, entry in ipairs(entries) do
        if not current or current.zone ~= entry.zone then
            current = { zone = entry.zone, entries = {} }
            groups[#groups + 1] = current
        end
        current.entries[#current.entries + 1] = entry
    end
end

function Plan.Refresh()
    wipe(spare)
    for _, entry in ipairs(entries) do
        if entry.included then Fill(entry) end
    end
    for _, entry in ipairs(entries) do
        if not entry.included then Fill(entry) end
    end
    Changed()
end

function Plan.Rebuild()
    wipe(entries)
    for map in pairs(ns.charDB.zones) do
        local zone = Writs.byZone[map]
        for _, writ in ipairs(zone and zone.writs or {}) do
            if not Writs.IsDone(writ) then entries[#entries + 1] = NewEntry(writ) end
        end
    end
    table.sort(entries, ByWrit)
    Group(entries)
    Plan.Refresh()
end

function Plan.OpenIn(zone)
    local open, rep = 0, 0
    for _, writ in ipairs(zone.writs) do
        if not Writs.IsDone(writ) then
            open = open + 1
            rep = rep + writ.rep
        end
    end
    return open, rep
end

function Plan.Needs(out)
    wipe(out)
    for _, entry in ipairs(entries) do
        if entry.included then
            local writ = entry.writ
            if entry.needWrit > 0 then out[writ.writ] = (out[writ.writ] or 0) + entry.needWrit end
            if entry.needItem > 0 then out[writ.item] = (out[writ.item] or 0) + entry.needItem end
        end
    end
    return out
end

function Plan.Held(out)
    wipe(out)
    for _, writ in ipairs(Writs.list) do
        if HasWrit(writ) and not Writs.IsDone(writ) then out[#out + 1] = writ end
    end
    return out
end

ns.Listen("LOGIN", Plan.Rebuild)
ns.Listen("INVENTORY_CHANGED", Plan.Refresh)
ns.Listen("QUESTS_CHANGED", Plan.Rebuild)
ns.Listen("NAMES_CHANGED", Plan.Rebuild)
