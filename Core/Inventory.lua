local _, ns = ...

local Writs = ns.Writs
local GetItemCount = C_Item.GetItemCount

local Inventory = {}
ns.Inventory = Inventory

local MAIL_ATTACHMENTS = 16

local bags, total = {}, {}
local mail
local inbox = {}

local function Arrived(item, grown)
    local waiting = mail[item]
    if not waiting or grown <= 0 then return end
    mail[item] = waiting > grown and waiting - grown or nil
end

local function Recount()
    local changed = false
    for item in pairs(Writs.items) do
        local inBags = GetItemCount(item, false) or 0
        local everywhere = GetItemCount(item, true, false, false, true) or inBags
        if bags[item] ~= inBags or total[item] ~= everywhere then
            if total[item] then Arrived(item, everywhere - total[item]) end
            bags[item], total[item] = inBags, everywhere
            changed = true
        end
    end
    if changed then ns.Fire("INVENTORY_CHANGED") end
end

function Inventory.InBags(item)
    return bags[item] or 0
end

function Inventory.InBank(item)
    return math.max(0, (total[item] or 0) - (bags[item] or 0))
end

function Inventory.InMail(item)
    return mail and mail[item] or 0
end

function Inventory.Have(item)
    return (total[item] or 0) + Inventory.InMail(item)
end

function Inventory.Total(item)
    return total[item] or 0
end

function Inventory.AddBought(item, quantity, totalBefore)
    local arrived = math.max(0, Inventory.Total(item) - totalBefore)
    local waiting = quantity - arrived
    if waiting <= 0 then return end
    mail[item] = Inventory.InMail(item) + waiting
    ns.Fire("INVENTORY_CHANGED")
end

function Inventory.MailWaiting()
    local count = 0
    for _, quantity in pairs(mail) do count = count + quantity end
    return count
end

local function CountInbox()
    wipe(inbox)
    for index = 1, GetInboxNumItems() do
        local _, _, _, _, _, cod, _, attachments = GetInboxHeaderInfo(index)
        if attachments and attachments > 0 and (cod or 0) == 0 then
            for slot = 1, MAIL_ATTACHMENTS do
                local _, item, _, count = GetInboxItem(index, slot)
                if item and Writs.items[item] then inbox[item] = (inbox[item] or 0) + count end
            end
        end
    end
end

local function OnInboxUpdate()
    Recount()
    CountInbox()
    local shown, all = GetInboxNumItems()
    local complete = shown >= (all or shown)
    local changed = false
    for item in pairs(Writs.items) do
        local count = inbox[item]
        local current = mail[item]
        if count ~= current and (complete or (count or 0) > (current or 0)) then
            mail[item] = count
            changed = true
        end
    end
    if changed then ns.Fire("INVENTORY_CHANGED") end
end

ns.Listen("DB_READY", function()
    mail = ns.charDB.mail
end)

ns.Listen("LOGIN", function()
    ns.RegisterEvent("BAG_UPDATE_DELAYED", Recount)
    ns.RegisterEvent("PLAYER_ENTERING_WORLD", Recount)
    ns.RegisterEvent("BANKFRAME_CLOSED", Recount)
    ns.RegisterEvent("MAIL_INBOX_UPDATE", OnInboxUpdate)
    Recount()
end)
