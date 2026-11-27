local _, ns = ...

local UI = ns.UI
local L = ns.L
local C = UI.COLORS
local T = UI.TEXT
local W = ns.Widgets
local Writs = ns.Writs
local Plan = ns.Plan
local Market = ns.Market
local Shopper = ns.Shopper
local Inventory = ns.Inventory
local Route = ns.Route

local TAB_ID = "WaylaidWritRoute"
local FRAME_TOP, FRAME_BOTTOM, FRAME_SIDE = -40, 27, 4
local PAD = 12
local RIGHT_WIDTH = 320
local COLUMN_GAP = 18
local BLOCK_GAP = 8
local SEGMENT_HEIGHT = 22
local CONTROL_ROW = 24
local TEXT_GAP = 12
local HEADER_HEIGHT = 24
local MAIN_HEIGHT = 26
local MAIN_TEXT_INSET = 8
local FOOTER_LINE = 18
local REPAINT_DELAY = 0.05
local TAB_OFFSET = 3
local MIN_TAB_WIDTH, TAB_PADDING = 70, 20

local frame, tab, map, list, continentPicker
local footer = {}
local trip = {}
local held = {}

local function Listed(continent)
    for _, listed in ipairs(Writs.Continents()) do
        if listed == continent then return true end
    end
    return false
end

local function SelectedContinent()
    local chosen = ns.charDB.continent
    if chosen and Listed(chosen) then return chosen end
    local here = C_Map.GetBestMapForUnit("player")
    local continent = here and Writs.ContinentOf(here)
    if continent and Listed(continent) then return continent end
    return Writs.Continents()[1]
end

local function ContinentItems()
    local items = {}
    for index, continent in ipairs(Writs.Continents()) do
        local info = C_Map.GetMapInfo(continent)
        items[index] = { value = continent, text = info and info.name or tostring(continent) }
    end
    return items
end

local function CreateContinentPicker(parent, width)
    local continents = Writs.Continents()
    continentPicker = W.Segmented(parent, width, {
        count = #continents,
        items = ContinentItems,
        get = SelectedContinent,
        set = function(continent)
            ns.charDB.continent = continent
            map:SetContinent(continent)
        end,
    })
    return continentPicker
end

local function PartName(part)
    local name = Writs.ItemName(part.item)
    local quantity = part.offer.nextQuantity
    if quantity > 1 then return string.format(L.MAIN_ITEMS, name, quantity) end
    return name
end

local function AnyPoor()
    for _, entry in ipairs(Plan.entries) do
        if entry.included and Shopper.IsPoor(entry) then return true end
    end
    return false
end

local function MainState()
    if Market.IsBusy() then return L.MAIN_BUYING, false end
    if #Plan.entries == 0 then return Plan.HasZones() and L.MAIN_NOTHING or L.MAIN_PICK, false end
    local unknown = Shopper.UnknownCount()
    if unknown > 0 then return string.format(L.MAIN_FIND, unknown), true end
    local entry, part = Shopper.Next()
    if entry then
        local cost = UI.Money(Market.NextCost(part.offer), true)
        if Shopper.IsArmed(part) then return string.format(L.MAIN_CONFIRM, PartName(part), cost), Shopper.ArmReady() end
        return string.format(L.MAIN_BUY, PartName(part), cost), true
    end
    if Market.AnySearching() then return L.MAIN_SEARCHING, false end
    if AnyPoor() then return L.MAIN_POOR, false end
    return L.MAIN_DONE, false
end

local function PaintFooter()
    local totals = Shopper.Totals()
    footer.total:SetText(string.format(L.FOOTER_TOTAL, UI.Money(totals.cost), totals.count))
    footer.rep:SetText(string.format(L.REP_SHORT, totals.rep))
    local notes = {}
    if totals.missing > 0 then notes[#notes + 1] = string.format(L.FOOTER_MISSING, totals.missing) end
    local short = totals.cost - GetMoney()
    if short > 0 then notes[#notes + 1] = string.format(L.FOOTER_SHORT, UI.Money(short)) end
    footer.note:SetText(table.concat(notes, L.SENTENCE_JOIN))
    local text, enabled = MainState()
    footer.main.text:SetText(text)
    W.SetEnabled(footer.main, enabled)
end

local function PaintTrip()
    Plan.Held(held)
    local mail = Inventory.MailWaiting()
    trip.held:SetText(#held > 0 and string.format(L.TRIP_HELD, #held) or L.TRIP_NONE)
    trip.mail:SetShown(mail > 0)
    trip.mail:SetText(string.format(L.TRIP_MAIL, mail))
    W.SetEnabled(trip.route, #held > 0)
end

local function Paint()
    if not frame or not frame:IsShown() then return end
    map:Refresh()
    list:Refresh(true)
    PaintFooter()
    PaintTrip()
end

local function SchedulePaint()
    ns.Schedule("auctionTab", REPAINT_DELAY, Paint)
end

local function CreateUnknownToggle(parent, width)
    local toggle = W.Toggle(parent, width, {
        label = "UNKNOWN_ZONE",
        desc = "UNKNOWN_ZONE_DESC",
        get = function() return Plan.IsZoneSelected(Writs.UNKNOWN) end,
        set = function() Plan.ToggleZone(Writs.UNKNOWN) end,
    })
    ns.Listen("PLAN_CHANGED", function() toggle:Refresh(true) end)
    return toggle
end

local function CreateTrip(parent)
    trip.route = W.Button(parent, "ROUTE", Route.Start)
    trip.route:SetPoint("BOTTOMRIGHT")
    trip.route:HookScript("OnEnter", function(self)
        W.ShowHint(self, Route.HasGPS() and "ROUTE_DESC" or "ROUTE_NO_GPS_DESC")
    end)
    trip.route:HookScript("OnLeave", W.HideHint)
    trip.held = UI.Text(parent, T.body, C.text)
    trip.held:SetPoint("LEFT", parent, "BOTTOMLEFT", 0, trip.route:GetHeight() / 2)
    trip.mail = UI.Text(parent, T.label, C.warn)
    trip.mail:SetPoint("LEFT", trip.held, "RIGHT", TEXT_GAP, 0)
end

local function CreateLeft(parent, width, height)
    local left = CreateFrame("Frame", nil, parent)
    left:SetPoint("TOPLEFT", PAD, -PAD)
    left:SetSize(width, height)
    local picker = CreateContinentPicker(left, width)
    picker:SetPoint("TOPLEFT")
    CreateTrip(left)
    local clear = W.Button(left, "CLEAR_ZONES", Plan.ClearZones)
    clear:SetPoint("BOTTOMRIGHT", trip.route, "TOPRIGHT", 0, BLOCK_GAP)
    local unknown = CreateUnknownToggle(left, width - clear:GetWidth() - TEXT_GAP)
    unknown:SetPoint("LEFT", left, "BOTTOMLEFT", 0, trip.route:GetHeight() + BLOCK_GAP + clear:GetHeight() / 2)
    local mapHeight = height - SEGMENT_HEIGHT - BLOCK_GAP * 3 - trip.route:GetHeight() - CONTROL_ROW
    map = ns.MapView.Create(left, width, mapHeight)
    map:SetPoint("TOPLEFT", picker, "BOTTOMLEFT", 0, -BLOCK_GAP)
end

local function CreateFooter(parent, width)
    footer.main = W.Button(parent, nil, Shopper.Main, "primary", width)
    footer.main:SetHeight(MAIN_HEIGHT)
    footer.main:SetPoint("BOTTOMLEFT")
    footer.main.text:SetWidth(width - MAIN_TEXT_INSET * 2)
    footer.note = UI.Text(parent, T.label, C.bad)
    footer.note:SetPoint("BOTTOMLEFT", footer.main, "TOPLEFT", 0, BLOCK_GAP)
    footer.note:SetPoint("RIGHT")
    footer.note:SetJustifyH("LEFT")
    footer.total = UI.BoldText(parent, T.body, C.text)
    footer.total:SetPoint("BOTTOMLEFT", footer.note, "TOPLEFT", 0, 4)
    footer.rep = UI.Text(parent, T.label, C.muted)
    footer.rep:SetPoint("BOTTOMRIGHT", footer.note, "TOPRIGHT", 0, 4)
end

local function CreateRight(parent)
    local right = CreateFrame("Frame", nil, parent)
    right:SetPoint("TOPRIGHT", -PAD, -PAD)
    right:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    right:SetWidth(RIGHT_WIDTH)
    local heading = UI.BoldText(right, T.title, C.text)
    heading:SetPoint("TOPLEFT")
    W.Bind(heading, "ORDERS")
    local refresh = W.Button(right, "REFRESH", function() Shopper.Refresh() end)
    refresh:SetPoint("TOPRIGHT")
    CreateFooter(right, RIGHT_WIDTH)
    list = ns.OrderList.Create(right, RIGHT_WIDTH)
    list:SetPoint("TOPLEFT", 0, -(HEADER_HEIGHT + BLOCK_GAP))
    list:SetPoint("BOTTOMRIGHT", 0, MAIN_HEIGHT + BLOCK_GAP * 2 + FOOTER_LINE * 2)
end

local function OnShown()
    Market.SetOpen(true)
    map:SetContinent(SelectedContinent())
    continentPicker:Refresh(false)
    Paint()
end

local function CreateFrameIn(host)
    frame = CreateFrame("Frame", "WaylaidWritRouteAuctionFrame", host)
    frame:SetPoint("TOPLEFT", FRAME_SIDE, FRAME_TOP)
    frame:SetPoint("BOTTOMRIGHT", -FRAME_SIDE, FRAME_BOTTOM)
    frame:EnableMouse(true)
    frame:Hide()
    UI.Fill(frame, C.window)
    local width = host:GetWidth() - FRAME_SIDE * 2
    local height = host:GetHeight() + FRAME_TOP - FRAME_BOTTOM
    CreateLeft(frame, width - PAD * 2 - COLUMN_GAP - RIGHT_WIDTH, height - PAD * 2)
    CreateRight(frame)
    frame:SetScript("OnShow", OnShown)
    frame:SetScript("OnHide", function() Market.SetOpen(false) end)
end

local function LibTab()
    local lib = LibStub and LibStub("LibAHTab-1-0", true)
    if not lib then return false end
    lib:CreateTab(TAB_ID, frame, L.TAB, L.TAB_TITLE)
    tab = lib:GetButton(TAB_ID)
    return true
end

local function RenameTab()
    if not tab then return end
    tab:SetText(L.TAB)
    tab.tabHeader = L.TAB_TITLE
    PanelTemplates_TabResize(tab, TAB_PADDING, nil, MIN_TAB_WIDTH)
end

local function SelectOwnTab(host)
    host:SetDisplayMode({})
    host.displayMode = nil
    for _, native in ipairs(host.Tabs) do PanelTemplates_DeselectTab(native) end
    PanelTemplates_SelectTab(tab)
    host:SetTitle(L.TAB_TITLE)
    frame:Show()
end

local function OwnTab(host)
    local root = CreateFrame("Frame", nil, host)
    root:SetSize(1, 1)
    root:SetPoint("TOPLEFT", host.Tabs[#host.Tabs], "TOPRIGHT")
    tab = CreateFrame("Button", "WaylaidWritRouteAuctionTab", root, "AuctionHouseFrameDisplayModeTabTemplate")
    tab:SetText(L.TAB)
    PanelTemplates_TabResize(tab, TAB_PADDING, nil, MIN_TAB_WIDTH)
    tab:SetPoint("TOPLEFT", root, "TOPLEFT", TAB_OFFSET, 0)
    PanelTemplates_DeselectTab(tab)
    tab:SetScript("OnClick", function() SelectOwnTab(host) end)
    hooksecurefunc(host, "SetDisplayMode", function(_, mode)
        if mode == nil or #mode == 0 then return end
        frame:Hide()
        PanelTemplates_DeselectTab(tab)
    end)
end

local function Create()
    local host = AuctionHouseFrame
    CreateFrameIn(host)
    if not LibTab() then OwnTab(host) end
end

ns.Listen("LOGIN", function()
    ns.RegisterEvent("AUCTION_HOUSE_SHOW", function()
        if not frame then Create() end
    end)
end)

for _, message in ipairs({ "PLAN_CHANGED", "MARKET_CHANGED", "SHOPPER_CHANGED", "NAMES_CHANGED", "LOCALE_CHANGED" }) do
    ns.Listen(message, SchedulePaint)
end

ns.Listen("LOCALE_CHANGED", RenameTab)
