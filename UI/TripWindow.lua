local _, ns = ...

local UI = ns.UI
local L = ns.L
local C = UI.COLORS
local T = UI.TEXT
local W = ns.Widgets
local Writs = ns.Writs
local Plan = ns.Plan
local Inventory = ns.Inventory
local Route = ns.Route

local TripWindow = {}
ns.TripWindow = TripWindow

local WIDTH, INITIAL_HEIGHT = 300, 200
local PAD = 12
local HEADER_HEIGHT = 30
local GLYPH_HEIGHT, GLYPH_GAP = 14, 8
local ZONE_HEIGHT, ROW_HEIGHT, ZONE_GAP = 22, 22, 6
local ICON_SIZE, ICON_CROP, ICON_GAP = 18, 0.08, 6
local TEXT_GAP = 8
local CLOSE_SIZE, CROSS_SIZE, CLOSE_AREA = 24, 18, 30
local MAX_LIST_HEIGHT = 320
local FOOTER_HEIGHT = 22
local BUTTON_GAP = 8
local SECTION_GAP = 10
local LINE_HEIGHT = 16
local BAR_GAP = 8
local PERCENT = 100
local REPAINT_DELAY = 0.1
local USE_BUTTON = "WaylaidWritRouteUseButton"
local TIMER_TICK = 1
local WARN_SECONDS, DANGER_SECONDS = 15 * 60, 5 * 60
local SECONDS_PER_MINUTE, SECONDS_PER_HOUR = 60, 3600

local window, list, useButton, routeButton, standing
local held = {}
local rows, headers = {}, {}
local pendingVisibility = false
local lastHeld = 0
local userShown = false
local auctionOpen = false
local deadlines = {}
local ticker

local function ReadDeadlines()
    wipe(deadlines)
    local now = GetTime()
    for _, writ in ipairs(held) do
        if Writs.IsActive(writ) then
            local total, elapsed = C_QuestLog.GetTimeAllowed(writ.quest)
            if total and total > 0 then deadlines[writ.quest] = now + total - (elapsed or 0) end
        end
    end
end

local function TimeLeft(writ)
    local deadline = deadlines[writ.quest]
    return deadline and math.max(0, deadline - GetTime())
end

local function FormatLeft(seconds)
    seconds = math.floor(seconds)
    local hours = math.floor(seconds / SECONDS_PER_HOUR)
    local minutes = math.floor(seconds % SECONDS_PER_HOUR / SECONDS_PER_MINUTE)
    local rest = seconds % SECONDS_PER_MINUTE
    if hours > 0 then return string.format(L.TIME_HOURS, hours, minutes, rest) end
    return string.format(L.TIME_MINUTES, minutes, rest)
end

local function TimerColor(seconds)
    if seconds < DANGER_SECONDS then return C.bad end
    if seconds < WARN_SECONDS then return C.warn end
    return C.muted
end

local function PaintTimer(row)
    local left = TimeLeft(row.writ)
    if not left then
        row.timer:SetText("")
        return
    end
    row.timer:SetText(FormatLeft(left))
    row.timer:SetTextColor(unpack(TimerColor(left)))
end

local function PaintTimers()
    for _, row in ipairs(rows) do
        if row:IsShown() then PaintTimer(row) end
    end
end

local function UpdateTicker()
    local wanted = window:IsShown() and next(deadlines) ~= nil
    if wanted and not ticker then
        ticker = C_Timer.NewTicker(TIMER_TICK, PaintTimers)
    elseif not wanted and ticker then
        ticker:Cancel()
        ticker = nil
    end
end

local function CanStart(writ)
    return not Writs.IsActive(writ) and Inventory.InBags(writ.writ) > 0
end

local function State(writ)
    if not Writs.IsActive(writ) then
        if Inventory.InBags(writ.writ) == 0 then return L.TRIP_WRIT_MAIL, C.warn end
        return L.TRIP_TAKE, C.accent
    end
    if Inventory.InBags(writ.item) >= writ.count then return L.TRIP_READY, C.good end
    if Inventory.InMail(writ.item) > 0 then return L.TRIP_ITEM_MAIL, C.warn end
    if Inventory.InBank(writ.item) > 0 then return L.TRIP_ITEM_BANK, C.warn end
    return L.TRIP_ITEM_MISSING, C.bad
end

local function NextToStart()
    local count, first = 0, nil
    for _, writ in ipairs(held) do
        if CanStart(writ) then
            count = count + 1
            first = first or writ
        end
    end
    return first, count
end

local function SavePosition()
    local point, _, _, x, y = window:GetPoint()
    local position = ns.db.tripPosition
    position.point, position.x, position.y = point, math.floor(x + 0.5), math.floor(y + 0.5)
end

local function Place()
    local position = ns.db.tripPosition
    window:ClearAllPoints()
    window:SetPoint(position.point, UIParent, position.point, position.x, position.y)
end

local function PaintBackground()
    window.background:SetAlpha(ns.db.tripBackground / PERCENT)
end

local function CreateRow()
    local row = CreateFrame("Frame", nil, list.content)
    row:SetHeight(ROW_HEIGHT)
    row:EnableMouse(true)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ICON_SIZE, ICON_SIZE)
    row.icon:SetPoint("LEFT")
    row.icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
    row.state = UI.Text(row, T.label, C.muted)
    row.state:SetPoint("RIGHT")
    row.timer = UI.Text(row, T.label, C.muted)
    row.timer:SetPoint("RIGHT", row.state, "LEFT", -TEXT_GAP, 0)
    row.name = UI.Text(row, T.label, C.text)
    row.name:SetPoint("LEFT", row.icon, "RIGHT", ICON_GAP, 0)
    row.name:SetPoint("RIGHT", row.timer, "LEFT", -TEXT_GAP, 0)
    row.name:SetJustifyH("LEFT")
    row:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetItemByID(self.writ.writ)
        local spot = self.writ.spot
        local text = spot and string.format(L.TIP_TURN_IN, spot.name, Writs.ZoneName(self.writ.zone)) or L.TIP_TURN_IN_UNKNOWN
        GameTooltip:AddLine(text, C.text[1], C.text[2], C.text[3], true)
        local left = TimeLeft(self.writ)
        if left then
            local color = TimerColor(left)
            GameTooltip:AddLine(string.format(L.TIP_TIME_LEFT, FormatLeft(left)), color[1], color[2], color[3], true)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", W.HideHint)
    return row
end

local function CreateZoneHeader()
    local header = UI.BoldText(list.content, T.label, C.accent)
    header:SetJustifyH("LEFT")
    return header
end

local function PaintList()
    table.sort(held, Writs.Before)
    local y, used, zones, zone = 0, 0, 0, nil
    local width = WIDTH - PAD * 2
    for _, writ in ipairs(held) do
        if writ.zone ~= zone then
            zone = writ.zone
            zones = zones + 1
            if zones > 1 then y = y + ZONE_GAP end
            local header = headers[zones] or CreateZoneHeader()
            headers[zones] = header
            header:ClearAllPoints()
            header:SetPoint("TOPLEFT", 0, -y - (ZONE_HEIGHT - T.label) / 2)
            header:SetText(Writs.ZoneName(zone))
            header:Show()
            y = y + ZONE_HEIGHT
        end
        used = used + 1
        local row = rows[used] or CreateRow()
        rows[used] = row
        row.writ = writ
        row:SetWidth(width)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -y)
        row.icon:SetTexture(Writs.Icon(writ.item))
        row.name:SetText(Writs.Name(writ))
        local text, color = State(writ)
        row.state:SetText(text)
        row.state:SetTextColor(unpack(color))
        PaintTimer(row)
        row:Show()
        y = y + ROW_HEIGHT
    end
    for index = used + 1, #rows do rows[index]:Hide() end
    for index = zones + 1, #headers do headers[index]:Hide() end
    list.content:SetHeight(math.max(1, y))
    return y
end

local function PaintSubtitle()
    local mail = Inventory.MailWaiting()
    if mail > 0 then
        window.subtitle:SetText(string.format(L.TRIP_MAIL, mail))
        window.subtitle:SetTextColor(unpack(C.warn))
    elseif #held == 0 then
        window.subtitle:SetText(L.TRIP_NONE)
        window.subtitle:SetTextColor(unpack(C.muted))
    end
    local shown = mail > 0 or #held == 0
    window.subtitle:SetShown(shown)
    return shown and LINE_HEIGHT or 0
end

local function HeldRep()
    local rep = 0
    for _, writ in ipairs(held) do rep = rep + writ.rep end
    return rep
end

local function PaintStanding(animate)
    local shown = standing:Paint(HeldRep(), #held, animate)
    standing:SetShown(shown)
    window.subtitle:ClearAllPoints()
    if shown then
        window.subtitle:SetPoint("TOPLEFT", standing, "BOTTOMLEFT", 0, -BAR_GAP)
        return ns.StandingBar.HEIGHT + BAR_GAP
    end
    window.subtitle:SetPoint("TOPLEFT", PAD, -PAD - HEADER_HEIGHT)
    return 0
end

local function PaintUseButton()
    local writ, count = NextToStart()
    useButton.text:SetText(count > 0 and string.format(L.TRIP_USE_COUNT, count) or L.TRIP_USE)
    if InCombatLockdown() then return end
    useButton:SetAttribute("item", writ and ("item:" .. writ.writ) or nil)
    W.SetEnabled(useButton, writ ~= nil)
end

local function Paint()
    if not window or not window:IsShown() then return end
    window.title:SetText(#held > 0 and string.format(L.TRIP_TITLE_COUNT, #held) or L.TRIP_TITLE)
    ReadDeadlines()
    local top = PAD + HEADER_HEIGHT + PaintStanding(true) + PaintSubtitle() + SECTION_GAP
    list:ClearAllPoints()
    list:SetPoint("TOPLEFT", PAD, -top)
    local listHeight = math.min(PaintList(), MAX_LIST_HEIGHT)
    list:SetHeight(math.max(listHeight, ROW_HEIGHT))
    PaintUseButton()
    W.SetEnabled(routeButton, #held > 0)
    if not InCombatLockdown() then
        window:SetHeight(top + math.max(listHeight, ROW_HEIGHT) + SECTION_GAP + FOOTER_HEIGHT + PAD)
    end
    UpdateTicker()
end

local function SecureButton(parent, label)
    local button = CreateFrame("Button", USE_BUTTON, parent, "SecureActionButtonTemplate")
    button:RegisterForClicks("AnyUp", "AnyDown")
    button:SetAttribute("type", "item")
    button:SetHeight(FOOTER_HEIGHT)
    local fill = button:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints()
    W.HoverFill(button, fill, C.accent, C.accentHover)
    button.text = UI.BoldText(button, T.label, C.onAccent)
    button.text:SetPoint("CENTER")
    button.text:SetText(label)
    return button
end

local function CreateHeader()
    local glyph = UI.AddonGlyph(window, GLYPH_HEIGHT)
    glyph:SetPoint("TOPLEFT", PAD, -PAD - 3)
    window.title = UI.BoldText(window, T.title, C.text)
    window.title:SetPoint("LEFT", glyph, "RIGHT", GLYPH_GAP, 0)
    local grip = CreateFrame("Frame", nil, window)
    grip:SetPoint("TOPLEFT")
    grip:SetPoint("TOPRIGHT", -CLOSE_AREA, 0)
    grip:SetHeight(PAD + HEADER_HEIGHT)
    grip:EnableMouse(true)
    W.DragHandle(grip, function()
        if InCombatLockdown() then return false end
        window:Raise()
        window:StartMoving()
    end, function()
        window:StopMovingOrSizing()
        SavePosition()
    end)

    local close = CreateFrame("Button", nil, window)
    close:SetSize(CLOSE_SIZE, CLOSE_SIZE)
    close:SetPoint("TOPRIGHT", -PAD + ICON_GAP, -PAD + 2)
    local cross = UI.Text(close, CROSS_SIZE, C.muted)
    cross:SetPoint("CENTER", 0, 1)
    cross:SetText("×")
    close:SetScript("OnClick", function() TripWindow.Close() end)
    close:SetScript("OnEnter", function() cross:SetTextColor(unpack(C.text)) end)
    close:SetScript("OnLeave", function() cross:SetTextColor(unpack(C.muted)) end)

    standing = ns.StandingBar.Create(window, WIDTH - PAD * 2)
    standing:SetPoint("TOPLEFT", PAD, -PAD - HEADER_HEIGHT)
    window.subtitle = UI.Text(window, T.label, C.muted)
end

local function CreateFooter()
    local half = (WIDTH - PAD * 2 - BUTTON_GAP) / 2
    useButton = SecureButton(window, L.TRIP_USE)
    useButton:SetWidth(half)
    useButton:SetPoint("BOTTOMLEFT", PAD, PAD)
    routeButton = W.Button(window, "ROUTE", Route.Start, "default", half)
    routeButton:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    routeButton:HookScript("OnEnter", function(self)
        W.ShowHint(self, Route.HasGPS() and "ROUTE_DESC" or "ROUTE_NO_GPS_DESC")
    end)
    routeButton:HookScript("OnLeave", W.HideHint)
end

local function Create()
    window = CreateFrame("Frame", "WaylaidWritRouteTripWindow", UIParent)
    window:SetSize(WIDTH, INITIAL_HEIGHT)
    window:SetFrameStrata("MEDIUM")
    window:SetToplevel(true)
    window:SetMovable(true)
    window:SetClampedToScreen(true)
    window:EnableMouse(true)
    window:Hide()
    window.background = UI.Fill(window, { C.window[1], C.window[2], C.window[3], 1 })
    PaintBackground()
    CreateHeader()
    list = W.Scroll(window)
    list:SetWidth(WIDTH - PAD * 2)
    CreateFooter()
    Place()
    window:SetScript("OnShow", Paint)
    window:SetScript("OnHide", UpdateTicker)
end

local function WantShown()
    if userShown then return true end
    return ns.db.trip and not ns.charDB.tripClosed and #held > 0 and not auctionOpen
end

local function ApplyVisibility()
    if InCombatLockdown() then
        pendingVisibility = true
        return
    end
    pendingVisibility = false
    window:SetShown(WantShown())
    Paint()
end

local function Update()
    Plan.Held(held)
    if #held > lastHeld then ns.charDB.tripClosed = nil end
    lastHeld = #held
    ApplyVisibility()
end

local function ScheduleUpdate()
    ns.Schedule("trip", REPAINT_DELAY, Update)
end

function TripWindow.Toggle()
    if InCombatLockdown() then return end
    userShown = not (window and window:IsShown())
    if not userShown then ns.charDB.tripClosed = true end
    Update()
end

function TripWindow.Close()
    if InCombatLockdown() then return end
    userShown = false
    ns.charDB.tripClosed = true
    ApplyVisibility()
end

for _, message in ipairs({ "PLAN_CHANGED", "INVENTORY_CHANGED", "QUESTS_CHANGED", "NAMES_CHANGED", "LOCALE_CHANGED", "STANDING_CHANGED" }) do
    ns.Listen(message, ScheduleUpdate)
end

ns.Listen("SETTING_CHANGED", function(key)
    if key == nil or key == "trip" then ScheduleUpdate() end
    if key == nil or key == "tripBackground" then PaintBackground() end
    if key == nil and not InCombatLockdown() then Place() end
end)

local function SetAuctionOpen(open)
    auctionOpen = open
    ScheduleUpdate()
end

ns.Listen("LOGIN", function()
    Create()
    lastHeld = #Plan.Held(held)
    ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
        if pendingVisibility then ApplyVisibility() else Paint() end
    end)
    ns.RegisterEvent("AUCTION_HOUSE_SHOW", function() SetAuctionOpen(true) end)
    ns.RegisterEvent("AUCTION_HOUSE_CLOSED", function() SetAuctionOpen(false) end)
    ns.RegisterEvent("QUEST_LOG_UPDATE", ScheduleUpdate)
    ScheduleUpdate()
end)
