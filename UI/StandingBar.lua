local _, ns = ...

local UI = ns.UI
local L = ns.L
local C = UI.COLORS
local T = UI.TEXT
local W = ns.Widgets
local Standing = ns.Standing

local StandingBar = {}
ns.StandingBar = StandingBar

StandingBar.HEIGHT = 18

local TEXT_INSET = 6
local MOVE_TIME = 0.25
local MIN_WIDTH = 0.001
local FILL = { 0.588, 0.443, 0.161, 1 }
local GAIN = { 0.902, 0.698, 0.282, 0.32 }

local now = {}

local function Fraction(part, whole)
    if whole <= 0 then return 1 end
    return math.max(0, math.min(1, part / whole))
end

local function AddLine(text, color)
    GameTooltip:AddLine(text, color[1], color[2], color[3], true)
end

local function RankLine(position)
    if Standing.IsMax(position.rank) then return Standing.RankName(position.rank) end
    return string.format(L.REP_POSITION, Standing.RankName(position.rank), position.into, position.span, position.left,
        Standing.RankName(position.rank + 1))
end

local function ShowTooltip(bar)
    local data = Standing.Current()
    if not data then return end
    GameTooltip:SetOwner(bar, "ANCHOR_BOTTOM")
    GameTooltip:SetText(data.name, 1, 1, 1)
    AddLine(RankLine(Standing.Now(data, now)), C.text)
    if bar.gain > 0 and not Standing.IsMax(data.reaction) then
        AddLine(" ", C.text)
        AddLine(string.format(L.REP_TIP_GAIN, bar.writs, bar.gain), C.muted)
        AddLine(string.format(L.REP_TIP_AFTER, RankLine(Standing.After(data, bar.gain))), C.good)
        AddLine(L.REP_TIP_BASE, C.muted)
    end
    GameTooltip:Show()
end

local function SizeTo(texture, width)
    return function(_, fraction) texture:SetWidth(math.max(MIN_WIDTH, width * fraction)) end
end

local BarMixin = {}

function BarMixin:Paint(gain, writs, animate)
    self.gain, self.writs = gain, writs
    local data = Standing.Current()
    if not data then return false end
    Standing.Now(data, now)
    local filled, gained = 1, 1
    if Standing.IsMax(now.rank) then
        self.amount:SetText("")
    else
        filled, gained = Fraction(now.into, now.span), Fraction(now.into + gain, now.span)
        local key = gain > 0 and L.REP_AMOUNT_GAIN or L.REP_AMOUNT
        self.amount:SetFormattedText(key, now.into, now.span, gain)
    end
    self.rank:SetText(Standing.RankName(now.rank))
    if animate then
        UI.Tween(self.fillMotion, filled, MOVE_TIME, self.sizeFill)
        UI.Tween(self.gainMotion, gained, MOVE_TIME, self.sizeGain)
    else
        UI.SnapTween(self.fillMotion, filled, self.sizeFill)
        UI.SnapTween(self.gainMotion, gained, self.sizeGain)
    end
    return true
end

function StandingBar.Create(parent, width)
    local bar = CreateFrame("Frame", nil, parent)
    Mixin(bar, BarMixin)
    bar:SetSize(width, StandingBar.HEIGHT)
    bar:EnableMouse(true)
    UI.Fill(bar, C.control)
    local gained = bar:CreateTexture(nil, "ARTWORK", nil, 1)
    gained:SetColorTexture(unpack(GAIN))
    gained:SetPoint("TOPLEFT")
    gained:SetPoint("BOTTOMLEFT")
    local filled = bar:CreateTexture(nil, "ARTWORK", nil, 2)
    filled:SetColorTexture(unpack(FILL))
    filled:SetPoint("TOPLEFT")
    filled:SetPoint("BOTTOMLEFT")
    bar.sizeFill, bar.sizeGain = SizeTo(filled, width), SizeTo(gained, width)
    bar.fillMotion, bar.gainMotion = {}, {}
    bar.rank = UI.BoldText(bar, T.label, C.text)
    bar.rank:SetPoint("LEFT", TEXT_INSET, 0)
    bar.amount = UI.Text(bar, T.label, C.text)
    bar.amount:SetPoint("RIGHT", -TEXT_INSET, 0)
    bar.gain, bar.writs = 0, 0
    bar:SetScript("OnEnter", ShowTooltip)
    bar:SetScript("OnLeave", W.HideHint)
    return bar
end
