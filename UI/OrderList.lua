local _, ns = ...

local UI = ns.UI
local L = ns.L
local C = UI.COLORS
local T = UI.TEXT
local W = ns.Widgets
local Writs = ns.Writs
local Plan = ns.Plan
local Market = ns.Market
local Prices = ns.Prices
local Shopper = ns.Shopper
local Inventory = ns.Inventory

local OrderList = {}
ns.OrderList = OrderList

local TITLE_HEIGHT, PART_HEIGHT, PART_GAP = 22, 22, 2
local ROW_HEIGHT = TITLE_HEIGHT + (PART_HEIGHT + PART_GAP) * 2
local HEADER_HEIGHT = 26
local ROW_GAP, GROUP_GAP = 8, 12
local SWITCH_GAP = 8
local PART_ICON, ICON_CROP, ICON_GAP = 18, 0.08, 6
local TEXT_GAP = 8
local STATE_WIDTH = 88
local ESTIMATE_FORMAT = "≈ %s"
local PRICE_UNKNOWN = "—"
local TIP_GAP = " "
local BUTTON_WIDTH = 70
local BUTTON_HEIGHT = 20
local EXCLUDED_ALPHA = 0.5
local SCROLL_GUTTER = 8
local CLOSE_SIZE = 20

local function OwnedState(entry, part)
    if part.isWrit and entry.active then return L.OWN_ACTIVE end
    local need = part.isWrit and 1 or entry.writ.count
    if Inventory.InBags(part.item) >= need then return L.OWN_BAGS end
    if Inventory.InBank(part.item) > 0 then return L.OWN_BANK end
    return L.OWN_MAIL
end

local function PartLabel(entry, part)
    if part.isWrit then return L.PART_WRIT end
    local count = entry.writ.count
    if count > 1 then return string.format(L.PART_ITEMS, count) end
    return L.PART_ITEM
end

local function MissingText(part)
    local available = Market.Available(part.offer)
    if available > 0 then return string.format(L.STATE_SHORT, available) end
    return L.STATE_NONE
end

local function PriceColor(entry, part)
    local offer = part.offer
    if Shopper.IsPartPoor(part) then return C.bad end
    if Market.IsRisky(offer) then return C.warn end
    if Shopper.State(entry) == Shopper.MISSING then return C.muted end
    return C.text
end

local function EstimateState(part, fallback)
    local price = Prices.Known(part.item)
    if price then return string.format(ESTIMATE_FORMAT, UI.Money(price * part.need)), C.muted end
    return fallback, C.muted
end

local function PartState(entry, part)
    if part.need == 0 then return OwnedState(entry, part), C.good end
    local state = Shopper.PartState(part)
    if state == Shopper.UNKNOWN then return EstimateState(part, PRICE_UNKNOWN) end
    if state == Shopper.SEARCHING then return EstimateState(part, L.STATE_SEARCHING) end
    if state == Shopper.MISSING then return MissingText(part), C.bad end
    if state == Shopper.BUYING then return L.STATE_BUYING, C.accent end
    local offer = part.offer
    if Market.Status(offer) == Market.CONFIRM then return UI.Money(Market.NextCost(offer)), PriceColor(entry, part) end
    return UI.Money(Market.CostFor(offer, part.need)), PriceColor(entry, part)
end

local function AddLine(text, color)
    GameTooltip:AddLine(text, color[1], color[2], color[3], true)
end

local function CanRefresh(part)
    local offer = part.offer
    return part.need > 0 and offer ~= nil and Market.Status(offer) ~= Market.BUYING
end

local function OtherPart(entry, part)
    for _, other in ipairs(entry.parts) do
        if other ~= part then return other end
    end
end

local function PartTooltipLines(entry, part)
    if part.need == 0 then
        AddLine(OwnedState(entry, part), C.good)
        return
    end
    local state = Shopper.PartState(part)
    if state == Shopper.UNKNOWN then return end
    if state == Shopper.SEARCHING then
        AddLine(L.STATE_SEARCHING, C.muted)
        return
    end
    local offer = part.offer
    if not Market.Enough(offer, part.need) then
        AddLine(MissingText(part), C.bad)
        return
    end
    AddLine(string.format(L.TIP_PRICE, UI.Money(Market.CostFor(offer, part.need)), Market.Available(offer)), C.text)
    if Market.IsPricey(offer) then AddLine(string.format(L.TIP_USUAL, UI.Money(Market.Usual(offer))), C.warn) end
    if Market.IsRaised(offer) then
        AddLine(string.format(L.TIP_RAISED, UI.Money(Market.SeenPrice(offer.item)), UI.Money(offer.base)), C.warn)
    end
    if offer.beyond then AddLine(string.format(L.TIP_BEYOND, offer.quantity, UI.Money(offer.beyond)), C.warn) end
    local other = OtherPart(entry, part)
    if other.need > 0 and Shopper.PartState(other) == Shopper.MISSING then
        AddLine(other.isWrit and L.TIP_PAIR_WRIT or L.TIP_PAIR_ITEM, C.bad)
    end
end

local function ShowPartTooltip(line)
    local entry, part = line.row.entry, line.part
    GameTooltip:SetOwner(line, "ANCHOR_RIGHT")
    GameTooltip:SetItemByID(part.item)
    AddLine(TIP_GAP, C.text)
    PartTooltipLines(entry, part)
    if CanRefresh(part) then W.AddGesture(L.TIP_RIGHT_CLICK, L.TIP_REFRESH) end
    GameTooltip:Show()
end

local function CanRefreshEntry(entry)
    for _, part in ipairs(Shopper.Parts(entry)) do
        if CanRefresh(part) then return true end
    end
    return false
end

local function ShowTitleTooltip(row)
    local writ = row.entry.writ
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetText(Writs.Name(writ), 1, 1, 1)
    if writ.spot then
        AddLine(string.format(L.TIP_TURN_IN, writ.spot.name, Writs.ZoneName(writ.zone)), C.text)
    else
        AddLine(L.TIP_TURN_IN_UNKNOWN, C.muted)
    end
    if CanRefreshEntry(row.entry) then W.AddGesture(L.TIP_RIGHT_CLICK, L.TIP_REFRESH_WRIT) end
    GameTooltip:Show()
end

local function ButtonState(entry, part)
    if not entry.included or part.need == 0 then return nil end
    if Shopper.PartState(part) == Shopper.UNKNOWN then return L.FIND_PRICE, true, "default" end
    local enabled = Shopper.CanBuy(entry, part)
    if Shopper.IsArmed(part) then return L.CONFIRM, enabled and Shopper.ArmReady(), "primary" end
    return L.BUY, enabled, "default"
end

local function OnPartButton(entry, part)
    if Shopper.PartState(part) == Shopper.UNKNOWN then
        Shopper.FindPrices(entry)
    else
        Shopper.BuyPart(entry, part)
    end
end

local function OnPartMouseUp(line, button)
    if button == "RightButton" and CanRefresh(line.part) then Shopper.Refresh(line.row.entry, line.part) end
end

local function CreatePart(row, index)
    local line = CreateFrame("Frame", nil, row)
    line:SetHeight(PART_HEIGHT)
    local indent = row.switch:GetWidth() + SWITCH_GAP
    line:SetPoint("TOPLEFT", indent, -(TITLE_HEIGHT + PART_GAP + (index - 1) * (PART_HEIGHT + PART_GAP)))
    line:SetPoint("RIGHT")
    line:EnableMouse(true)
    line.row = row
    line.icon = line:CreateTexture(nil, "ARTWORK")
    line.icon:SetSize(PART_ICON, PART_ICON)
    line.icon:SetPoint("LEFT")
    line.icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
    line.button = W.Button(line, nil, function(self) OnPartButton(row.entry, self:GetParent().part) end, "default", BUTTON_WIDTH)
    line.button:SetHeight(BUTTON_HEIGHT)
    line.button:SetPoint("RIGHT")
    line.state = UI.Text(line, T.label, C.text)
    line.state:SetPoint("RIGHT", -(BUTTON_WIDTH + TEXT_GAP), 0)
    line.state:SetWidth(STATE_WIDTH)
    line.state:SetJustifyH("RIGHT")
    line.label = UI.Text(line, T.label, C.text)
    line.label:SetPoint("LEFT", line.icon, "RIGHT", ICON_GAP, 0)
    line.label:SetPoint("RIGHT", line.state, "LEFT", -TEXT_GAP, 0)
    line.label:SetJustifyH("LEFT")
    line:SetScript("OnEnter", ShowPartTooltip)
    line:SetScript("OnLeave", W.HideHint)
    line:SetScript("OnMouseUp", OnPartMouseUp)
    line.UpdateTooltip = ShowPartTooltip
    return line
end

local function PaintPart(line, entry, part)
    line.part = part
    line.icon:SetTexture(Writs.Icon(part.item))
    line.label:SetText(PartLabel(entry, part))
    local text, color = PartState(entry, part)
    line.state:SetText(text)
    line.state:SetTextColor(unpack(color))
    local label, enabled, style = ButtonState(entry, part)
    line.button:SetShown(label ~= nil)
    if not label then return end
    line.button.text:SetText(label)
    line.button:SetStyle(style)
    W.SetEnabled(line.button, enabled)
end

local function CreateRow(list)
    local row = CreateFrame("Button", nil, list.content)
    row:SetHeight(ROW_HEIGHT)
    W.RowHover(row)
    row.switch = W.CreateSwitch(row)
    row.switch:SetPoint("TOPLEFT", 0, -(TITLE_HEIGHT - row.switch:GetHeight()) / 2)
    row.rep = UI.Text(row, T.label, C.muted)
    row.rep:SetPoint("TOPRIGHT", 0, -(TITLE_HEIGHT - T.label) / 2)
    row.name = UI.BoldText(row, T.body, C.text)
    row.name:SetPoint("TOPLEFT", row.switch, "TOPRIGHT", SWITCH_GAP, -(row.switch:GetHeight() - T.body) / 2)
    row.name:SetPoint("RIGHT", row.rep, "LEFT", -TEXT_GAP, 0)
    row.name:SetJustifyH("LEFT")
    row.lines = { CreatePart(row, 1), CreatePart(row, 2) }
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            if CanRefreshEntry(self.entry) then Shopper.Refresh(self.entry) end
        else
            Plan.SetIncluded(self.entry.writ, not self.entry.included)
        end
    end)
    row:HookScript("OnEnter", function(self)
        W.SetSwitchHover(self.switch, true)
        ShowTitleTooltip(self)
    end)
    row:HookScript("OnLeave", function(self)
        W.SetSwitchHover(self.switch, false)
        W.HideHint(self)
    end)
    return row
end

local function PaintRow(row, animate)
    local entry = row.entry
    row.name:SetText(Writs.Name(entry.writ))
    row.rep:SetText(string.format(L.REP_SHORT, entry.writ.rep))
    W.SetSwitch(row.switch, entry.included, animate)
    row:SetAlpha(entry.included and 1 or EXCLUDED_ALPHA)
    for index, part in ipairs(Shopper.Parts(entry)) do
        PaintPart(row.lines[index], entry, part)
    end
end

local function GroupTotals(group)
    local cost, rep = 0, 0
    for _, entry in ipairs(group.entries) do
        if entry.included then
            rep = rep + entry.writ.rep
            cost = cost + (Shopper.Cost(entry) or 0)
        end
    end
    return cost, rep
end

local function CreateHeader(list)
    local header = CreateFrame("Frame", nil, list.content)
    header:SetHeight(HEADER_HEIGHT)
    header.name = UI.BoldText(header, T.heading, C.accent)
    header.name:SetPoint("LEFT")
    local close = CreateFrame("Button", nil, header)
    close:SetSize(CLOSE_SIZE, CLOSE_SIZE)
    close:SetPoint("RIGHT")
    local cross = UI.Text(close, T.title, C.muted)
    cross:SetPoint("CENTER", 0, 1)
    cross:SetText("×")
    close:SetScript("OnClick", function() Plan.ToggleZone(header.zone) end)
    close:SetScript("OnEnter", function() cross:SetTextColor(unpack(C.text)) end)
    close:SetScript("OnLeave", function() cross:SetTextColor(unpack(C.muted)) end)
    header.totals = UI.Text(header, T.label, C.muted)
    header.totals:SetPoint("RIGHT", close, "LEFT", -TEXT_GAP, 0)
    return header
end

local function PaintHeader(header, group)
    header.zone = group.zone
    header.name:SetText(Writs.ZoneName(group.zone))
    local cost, rep = GroupTotals(group)
    if cost > 0 then
        header.totals:SetText(string.format(L.GROUP_TOTALS, rep, UI.Money(cost)))
    else
        header.totals:SetText(string.format(L.REP_SHORT, rep))
    end
end

local function Acquire(pool, index, create, list)
    local frame = pool[index]
    if not frame then
        frame = create(list)
        pool[index] = frame
    end
    frame:ClearAllPoints()
    frame:Show()
    return frame
end

local function HideRest(pool, used)
    for index = used + 1, #pool do
        pool[index]:Hide()
        pool[index].entry = nil
    end
end

local ListMixin = {}

function ListMixin:Refresh(animate)
    local y, rows, headers = 0, 0, 0
    local width = self.width - SCROLL_GUTTER
    for groupIndex, group in ipairs(Plan.groups) do
        if groupIndex > 1 then y = y + GROUP_GAP end
        headers = headers + 1
        local header = Acquire(self.headers, headers, CreateHeader, self)
        header:SetWidth(width)
        header:SetPoint("TOPLEFT", 0, -y)
        PaintHeader(header, group)
        y = y + HEADER_HEIGHT
        for _, entry in ipairs(group.entries) do
            rows = rows + 1
            local row = Acquire(self.rows, rows, CreateRow, self)
            local fresh = row.entry ~= entry
            row.entry = entry
            row:SetWidth(width)
            row:SetPoint("TOPLEFT", 0, -y)
            PaintRow(row, animate and not fresh)
            y = y + ROW_HEIGHT + ROW_GAP
        end
    end
    HideRest(self.headers, headers)
    HideRest(self.rows, rows)
    self.content:SetHeight(math.max(1, y))
    local empty = #Plan.groups == 0
    self.empty:SetShown(empty)
    if empty then self.empty:SetText(Plan.HasZones() and L.LIST_ALL_DONE or L.LIST_EMPTY) end
end

function OrderList.Create(parent, width)
    local scroll = W.Scroll(parent)
    Mixin(scroll, ListMixin)
    scroll.width = width
    scroll.rows, scroll.headers = {}, {}
    scroll.empty = UI.Text(scroll, T.body, C.muted)
    scroll.empty:SetPoint("TOPLEFT")
    scroll.empty:SetWidth(width - SCROLL_GUTTER)
    scroll.empty:SetWordWrap(true)
    scroll.empty:SetJustifyH("LEFT")
    scroll.empty:SetSpacing(3)
    return scroll
end
