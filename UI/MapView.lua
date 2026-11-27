local _, ns = ...

local UI = ns.UI
local L = ns.L
local C = UI.COLORS
local T = UI.TEXT
local W = ns.Widgets
local Writs = ns.Writs
local Plan = ns.Plan
local Prices = ns.Prices
local Inventory = ns.Inventory

local MapView = {}
ns.MapView = MapView

local ART_LAYER = 1
local ART_TINT = { 0.62, 0.6, 0.56, 1 }
local MARKER_SIZE, RING_SIZE = 20, 24
local HOVER_GROW = 1.18
local HOVER_TIME = 0.12
local DONE_ALPHA = 0.45
local MARKER_FILL = { 0.078, 0.076, 0.072, 0.92 }
local RING_IDLE = { 0.957, 0.949, 0.929, 0.55 }
local LABEL_BACK = { 0, 0, 0, 0.6 }
local LABEL_PAD = 3
local LABEL_GAP = 2
local EDGE_MARGIN = RING_SIZE

local function Spread(zones, axis)
    local low, high = 1, 0
    for _, zone in ipairs(zones) do
        low, high = math.min(low, zone[axis]), math.max(high, zone[axis])
    end
    return low, high
end

local function Place(offset, size, span, low, high)
    if high >= low then
        offset = math.max(offset, EDGE_MARGIN - low * size)
        offset = math.min(offset, span - EDGE_MARGIN - high * size)
    end
    return math.min(0, math.max(span - size, offset))
end

local function Fit(view, layer, zones)
    local scale = math.max(view.width / layer.layerWidth, view.height / layer.layerHeight)
    local width, height = layer.layerWidth * scale, layer.layerHeight * scale
    local lowX, highX = Spread(zones, "x")
    local lowY, highY = Spread(zones, "y")
    view.artX = Place((view.width - width) / 2, width, view.width, lowX, highX)
    view.artY = Place((view.height - height) / 2, height, view.height, lowY, highY)
    view.artWidth, view.artHeight = width, height
    return scale
end

local function DrawArt(view, continent, zones)
    for _, tile in ipairs(view.tiles) do tile:Hide() end
    local layers = C_Map.GetMapArtLayers(continent)
    local layer = layers and layers[ART_LAYER]
    local textures = layer and C_Map.GetMapArtLayerTextures(continent, ART_LAYER)
    view.backdrop:Show()
    view.artX, view.artY, view.artWidth, view.artHeight = 0, 0, view.width, view.height
    if not textures or #textures == 0 then return end
    local scale = Fit(view, layer, zones)
    local columns = math.ceil(layer.layerWidth / layer.tileWidth)
    local rows = math.ceil(layer.layerHeight / layer.tileHeight)
    local tileWidth, tileHeight = layer.tileWidth * scale, layer.tileHeight * scale
    for row = 1, rows do
        for column = 1, columns do
            local index = (row - 1) * columns + column
            local tile = view.tiles[index]
            if not tile then
                tile = view.canvas:CreateTexture(nil, "BACKGROUND", nil, 1)
                tile:SetVertexColor(unpack(ART_TINT))
                view.tiles[index] = tile
            end
            tile:SetTexture(textures[index])
            tile:SetSize(tileWidth, tileHeight)
            tile:ClearAllPoints()
            tile:SetPoint("TOPLEFT", view.artX + (column - 1) * tileWidth, -(view.artY + (row - 1) * tileHeight))
            tile:Show()
        end
    end
    view.backdrop:Hide()
end

local function ZoneEstimate(zone)
    local cost, unknown = 0, 0
    for _, writ in ipairs(zone.writs) do
        if not Writs.IsDone(writ) then
            if not Writs.IsActive(writ) and Inventory.Have(writ.writ) == 0 then
                local price = Prices.Known(writ.writ)
                if price then cost = cost + price else unknown = unknown + 1 end
            end
            local missing = writ.count - math.min(writ.count, Inventory.Have(writ.item))
            if missing > 0 then
                local price = Prices.Known(writ.item)
                if price then cost = cost + price * missing else unknown = unknown + 1 end
            end
        end
    end
    return cost, unknown
end

local function TurnInCounts(zone)
    local counts, order = {}, {}
    for _, writ in ipairs(zone.writs) do
        if not Writs.IsDone(writ) then
            local name = writ.spot.name
            if not counts[name] then order[#order + 1] = name end
            counts[name] = (counts[name] or 0) + 1
        end
    end
    return counts, order
end

local function AddLine(text, color)
    GameTooltip:AddLine(text, color[1], color[2], color[3], true)
end

function MapView.ZoneTooltip(owner, zone)
    local open, rep = Plan.OpenIn(zone)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(Writs.ZoneName(zone.map), 1, 1, 1)
    AddLine(string.format(L.MAP_TIP_OPEN, open, #zone.writs - open), C.text)
    if open > 0 then
        AddLine(string.format(L.REP_GAIN, rep), C.muted)
        local cost, unknown = ZoneEstimate(zone)
        if unknown == 0 then
            AddLine(string.format(L.MAP_TIP_COST, UI.Money(cost)), C.muted)
        elseif cost > 0 then
            AddLine(string.format(L.MAP_TIP_COST_PART, UI.Money(cost), unknown), C.muted)
        else
            AddLine(L.MAP_TIP_COST_NONE, C.muted)
        end
    end
    if zone.map ~= Writs.UNKNOWN then
        local counts, order = TurnInCounts(zone)
        for _, name in ipairs(order) do
            GameTooltip:AddDoubleLine(name, counts[name], C.text[1], C.text[2], C.text[3], C.muted[1], C.muted[2], C.muted[3])
        end
    end
    if open > 0 then
        W.AddGesture(L.TIP_CLICK, Plan.IsZoneSelected(zone.map) and L.MAP_TIP_REMOVE or L.MAP_TIP_ADD)
    end
    GameTooltip:Show()
end

local function Grow(marker, value)
    marker.ring:SetSize(RING_SIZE * value, RING_SIZE * value)
    marker.fill:SetSize(MARKER_SIZE * value, MARKER_SIZE * value)
end

local function CreateMarker(view)
    local marker = CreateFrame("Button", nil, view.canvas)
    marker:SetSize(RING_SIZE, RING_SIZE)
    marker:SetFrameLevel(view.canvas:GetFrameLevel() + 5)
    marker.ring = W.Circle(marker, "ARTWORK")
    marker.ring:SetPoint("CENTER")
    marker.fill = W.Circle(marker, "OVERLAY")
    marker.fill:SetPoint("CENTER")
    marker.count = UI.BoldText(marker, T.caption, C.text)
    marker.count:SetPoint("CENTER", 0, 0)
    marker.label = UI.Text(view.canvas, T.caption, C.text, nil, "OVERLAY")
    marker.label:SetPoint("TOP", marker, "BOTTOM", 0, -LABEL_GAP - LABEL_PAD)
    marker.labelBack = view.canvas:CreateTexture(nil, "ARTWORK")
    marker.labelBack:SetColorTexture(unpack(LABEL_BACK))
    marker.labelBack:SetPoint("TOPLEFT", marker.label, -LABEL_PAD, LABEL_PAD)
    marker.labelBack:SetPoint("BOTTOMRIGHT", marker.label, LABEL_PAD, -LABEL_PAD)
    marker.grow = {}
    UI.SnapTween(marker.grow, 1, function(_, value) Grow(marker, value) end)
    marker:SetScript("OnClick", function(self)
        if Plan.OpenIn(self.zone) > 0 then Plan.ToggleZone(self.zone.map) end
        MapView.ZoneTooltip(self, self.zone)
    end)
    marker:SetScript("OnEnter", function(self)
        UI.Tween(self.grow, HOVER_GROW, HOVER_TIME, function(_, value) Grow(self, value) end)
        MapView.ZoneTooltip(self, self.zone)
    end)
    marker:SetScript("OnLeave", function(self)
        UI.Tween(self.grow, 1, HOVER_TIME, function(_, value) Grow(self, value) end)
        W.HideHint(self)
    end)
    return marker
end

local function PaintMarker(marker)
    local zone = marker.zone
    local open = Plan.OpenIn(zone)
    local selected = Plan.IsZoneSelected(zone.map)
    marker.count:SetText(open)
    marker.ring:SetVertexColor(unpack(selected and C.accent or RING_IDLE))
    marker.fill:SetVertexColor(unpack(selected and C.accent or MARKER_FILL))
    marker.count:SetTextColor(unpack(selected and C.onAccent or C.text))
    marker:SetAlpha(open > 0 and 1 or DONE_ALPHA)
    marker.label:SetText(Writs.ZoneName(zone.map))
    marker.label:SetShown(selected)
    marker.labelBack:SetShown(selected)
end

local function PlaceMarkers(view, zones)
    for index, zone in ipairs(zones) do
        local marker = view.markers[index] or CreateMarker(view)
        view.markers[index] = marker
        marker.zone = zone
        marker:ClearAllPoints()
        local x = view.artX + zone.x * view.artWidth
        local y = view.artY + zone.y * view.artHeight
        marker:SetPoint("CENTER", view.canvas, "TOPLEFT", x, -y)
        PaintMarker(marker)
        marker:Show()
    end
    for index = #zones + 1, #view.markers do
        view.markers[index]:Hide()
        view.markers[index].label:Hide()
        view.markers[index].labelBack:Hide()
    end
end

local ViewMixin = {}

function ViewMixin:SetContinent(continent)
    local zones = Writs.ZonesOn(continent, self.zones)
    DrawArt(self, continent, zones)
    PlaceMarkers(self, zones)
end

function ViewMixin:Refresh()
    for _, marker in ipairs(self.markers) do
        if marker:IsShown() then PaintMarker(marker) end
    end
end

function MapView.Create(parent, width, height)
    local view = CreateFrame("Frame", nil, parent)
    Mixin(view, ViewMixin)
    view:SetSize(width, height)
    view.width, view.height = width, height
    view.canvas = CreateFrame("Frame", nil, view)
    view.canvas:SetAllPoints()
    view.canvas:SetClipsChildren(true)
    view.backdrop = UI.Fill(view.canvas, C.control)
    view.tiles, view.markers, view.zones = {}, {}, {}
    return view
end
