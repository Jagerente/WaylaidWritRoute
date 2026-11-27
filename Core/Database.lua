local _, ns = ...

local DEFAULTS = {
    locale = "auto",
    priceStep = 20,
    priceLimit = 50,
    trip = true,
    tripBackground = 92,
    tripPosition = { point = "CENTER", x = 430, y = 220 },
    minimap = { hide = false, angle = 150 },
    prices = {},
}

local CHAR_DEFAULTS = {
    zones = {},
    skip = {},
    mail = {},
}

local CHAR_RETIRED = { "mapHidden" }

local function ApplyDefaults(target, defaults)
    for key, value in pairs(defaults) do
        if type(value) == "table" then
            target[key] = ApplyDefaults(type(target[key]) == "table" and target[key] or {}, value)
        elseif target[key] == nil then
            target[key] = value
        end
    end
    return target
end

local function DropRetired(db, retired)
    for _, key in ipairs(retired) do db[key] = nil end
    return db
end

ns.Listen("INIT", function()
    WaylaidWritRouteDB = ApplyDefaults(WaylaidWritRouteDB or {}, DEFAULTS)
    WaylaidWritRouteCharDB = ApplyDefaults(DropRetired(WaylaidWritRouteCharDB or {}, CHAR_RETIRED), CHAR_DEFAULTS)
    ns.db = WaylaidWritRouteDB
    ns.charDB = WaylaidWritRouteCharDB
    ns.Fire("DB_READY")
end)

function ns.Set(key, value)
    if ns.db[key] == value then return end
    ns.db[key] = value
    ns.Fire("SETTING_CHANGED", key, value)
end

function ns.ResetSettings()
    local prices = ns.db.prices
    wipe(ns.db)
    ApplyDefaults(ns.db, DEFAULTS)
    ns.db.prices = prices
    ns.Fire("SETTING_CHANGED")
end
