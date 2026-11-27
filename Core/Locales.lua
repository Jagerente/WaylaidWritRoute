local _, ns = ...

local L = {}
ns.L = L

local STRINGS = {}

STRINGS.enUS = {
    NAV_AUCTION = "Auction",
    NAV_TRIP = "Turn-in",
    NAV_OTHER = "Other",
    NAV_ABOUT = "About",

    TAB = "Writs",
    TAB_TITLE = "Craftsman's Writs",
    ORDERS = "Shopping list",
    REFRESH = "Refresh prices",
    CLEAR_ZONES = "Clear zones",
    UNKNOWN_ZONE = "Writs with no place on the map",
    UNKNOWN_ZONE_DESC = "Their turn-in place shows up only after you take the quest.",
    ZONE_UNKNOWN = "No place on the map",
    ITEM_LOADING = "Item %d",
    REP_GAIN = "Reputation: +%d",

    MAP_TIP_OPEN = "Left to turn in today: %d, turned in: %d",
    MAP_TIP_COST = "About %s at recent prices",
    MAP_TIP_COST_PART = "About %s, %d with no known price",
    MAP_TIP_COST_NONE = "No prices known yet",
    MAP_TIP_ADD = "Add to the shopping list",
    MAP_TIP_REMOVE = "Remove from the shopping list",

    LIST_EMPTY = "Pick zones on the map.",
    LIST_ALL_DONE = "You turned in every writ of these zones today.",
    GROUP_TOTALS = "+%d rep, %s",
    SENTENCE_JOIN = ". ",
    PART_WRIT = "Writ",
    PART_ITEM = "Item",
    PART_ITEMS = "Item ×%d",
    STATE_SEARCHING = "looking up…",
    STATE_BUYING = "buying…",
    STATE_NONE = "not on sale",
    STATE_SHORT = "only %d on sale",
    REP_SHORT = "+%d rep",
    TIP_PRICE = "%s, on the auction house: %d",
    TIP_PAIR_WRIT = "Its writ is not on the auction house, so the item waits.",
    TIP_PAIR_ITEM = "Its item is not on the auction house, so the writ waits.",
    OWN_BAGS = "in bags",
    OWN_BANK = "in the bank",
    OWN_MAIL = "in the mailbox",
    OWN_ACTIVE = "quest taken",
    BUY = "Buy",
    FIND_PRICE = "Find price",
    CONFIRM = "Confirm",

    TIP_TURN_IN = "Turn in: %s, %s",
    TIP_TURN_IN_UNKNOWN = "The quest log shows where to turn it in",
    TIP_USUAL = "Usually %s each",
    TIP_RAISED = "Was %s, now %s each",
    TIP_BEYOND = "%d at this price, then from %s each",

    FOOTER_TOTAL = "Total %s, writs: %d",
    FOOTER_MISSING = "Not on the auction house: %d",
    FOOTER_SHORT = "%s short",
    MAIN_BUY = "Buy %s (%s)",
    MAIN_CONFIRM = "Confirm %s (%s)",
    MAIN_ITEMS = "%s ×%d",
    MAIN_BUYING = "Buying…",
    MAIN_PICK = "Pick zones on the map",
    MAIN_NOTHING = "Nothing to buy",
    MAIN_SEARCHING = "Looking up prices…",
    MAIN_POOR = "Not enough gold",
    MAIN_DONE = "Everything is bought",
    MAIN_FIND = "Find prices (%d)",
    TIP_CLICK = "Click",
    TIP_RIGHT_CLICK = "Right-click",
    TIP_REFRESH = "Refresh the price",
    TIP_REFRESH_WRIT = "Refresh the writ and the item",

    TRIP_TITLE = "Writs to turn in",
    TRIP_TITLE_COUNT = "Writs to turn in (%d)",
    TIME_HOURS = "%d:%02d:%02d",
    TIME_MINUTES = "%d:%02d",
    TIP_TIME_LEFT = "The quest fails in %s",
    REP_AMOUNT = "%d / %d",
    REP_AMOUNT_GAIN = "%d / %d (+%d)",
    REP_POSITION = "%s %d / %d, %d more to %s",
    REP_TIP_GAIN = "Writs you hold: %d, +%d reputation",
    REP_TIP_AFTER = "After turning them in: %s",
    REP_TIP_BASE = "Base reputation of the writs, without racial or other bonuses.",
    TRIP_HELD = "Writs to turn in: %d",
    TRIP_NONE = "No writs to turn in",
    TRIP_MAIL = "Waiting in the mailbox: %d",
    TRIP_TAKE = "take the quest",
    TRIP_WRIT_MAIL = "writ in the mailbox",
    TRIP_READY = "ready",
    TRIP_ITEM_MAIL = "item in the mailbox",
    TRIP_ITEM_BANK = "item in the bank",
    TRIP_ITEM_MISSING = "no item",
    TRIP_USE = "Take quest",
    TRIP_USE_COUNT = "Take quest (%d)",
    ROUTE = "Route",
    ROUTE_DESC = "EasyFind leads you through every place where your writs are turned in.",
    ROUTE_NO_GPS_DESC = "Puts a map pin on the nearest place to turn in. With EasyFind GPS it lays a route through all of them.",
    ROUTE_STOP = "%s (%d)",
    ROUTE_EMPTY = "No writs to turn in.",
    ROUTE_UNPLACED_ONLY = "Take the quests first: the game shows where these writs go only after that.",
    ROUTE_WAYPOINT = "Map pin: %s, %s.",
    ROUTE_SKIPPED = "Not in the route: %d. Take their quests, and the game shows where they go.",

    SECTION_PRICES = "Price guard",
    PRICE_STEP = "Price jump guard",
    PRICE_STEP_EXPLAIN = "A purchase takes only lots priced at most this much above the cheapest one. If the price went up since you first saw it, the button asks you to confirm.",
    PRICE_LIMIT = "Ask when dearer than usual by",
    PRICE_LIMIT_EXPLAIN = "Usual is the price you saw on earlier visits, or Auctionator's. A dearer lot needs a second click.",
    OFF = "off",
    SECTION_TRIP = "Writs to turn in",
    TRIP_AUTO = "Show the window when you hold writs",
    TRIP_AUTO_DESC = "Opens when you have writs to turn in and hides at the auction house. The × hides it until you buy more.",
    KEY_USE = "Take quest key",
    TRIP_BACKGROUND = "Window background",

    COIN_GOLD = "g",
    COIN_SILVER = "s",
    COIN_COPPER = "c",

    SECTION_OTHER = "Other",
    KEY_DESC = "Click and press a key. Right-click clears the key.",
    KEY_PRESS = "Press a key",
    KEY_NONE = "Not set",
    MINIMAP_BUTTON = "Minimap button",
    MINIMAP_BUTTON_DESC = "Click opens the writs to turn in, right-click the settings.",
    MINIMAP_LEFT_CLICK = "Click: writs to turn in",
    MINIMAP_RIGHT_CLICK = "Right-click: settings",
    MINIMAP_DRAG = "Drag: move around the minimap",
    LANGUAGE = "Language",
    LANGUAGE_auto = "Game",
    LANGUAGE_enUS = "English",
    LANGUAGE_ruRU = "Русский",
    RESET = "Reset all settings",
    RESET_CONFIRM = "Click again to reset everything",
    BINDING_use = "Take the next writ quest",
    SETTINGS_DESC = "Buys Craftsman's Writs and their items on the auction house and lays a route to turn them in.",
    SETTINGS_OPEN = "Open settings",

    ABOUT_AUTHOR = "Author",
    ABOUT_SHAPESHIFT = "Click to shapeshift",
    ABOUT_WEBSITE = "Website",
    ABOUT_COPY = "Copy",
    ABOUT_COPY_HINT = "Press Ctrl+C",
    ABOUT_COMMAND = "Chat commands",
    ABOUT_COMMAND_TRIP = "Writs to turn in",
    ABOUT_COMMAND_OPTIONS = "This window",
    ABOUT_FONT_CREDIT = "Fira Sans font, SIL Open Font License 1.1.",
}

STRINGS.ruRU = {
    NAV_AUCTION = "Аукцион",
    NAV_TRIP = "Сдача",
    NAV_OTHER = "Прочее",
    NAV_ABOUT = "Об аддоне",

    TAB = "Заказы",
    TAB_TITLE = "Заказы ремесленника",
    ORDERS = "Список покупок",
    REFRESH = "Обновить цены",
    CLEAR_ZONES = "Снять выбор",
    UNKNOWN_ZONE = "Заказы без места на карте",
    UNKNOWN_ZONE_DESC = "Место сдачи у них видно только после взятия задания.",
    ZONE_UNKNOWN = "Без места на карте",
    ITEM_LOADING = "Предмет %d",
    REP_GAIN = "Репутация: +%d",

    MAP_TIP_OPEN = "Можно сдать сегодня: %d, уже сдано: %d",
    MAP_TIP_COST = "Примерно %s по последним ценам",
    MAP_TIP_COST_PART = "Примерно %s, без цены: %d",
    MAP_TIP_COST_NONE = "Цены пока неизвестны",
    MAP_TIP_ADD = "Добавить в список покупок",
    MAP_TIP_REMOVE = "Убрать из списка покупок",

    LIST_EMPTY = "Выберите зоны на карте.",
    LIST_ALL_DONE = "Все заказы этих зон на сегодня сданы.",
    GROUP_TOTALS = "+%d реп., %s",
    SENTENCE_JOIN = ". ",
    PART_WRIT = "Заказ",
    PART_ITEM = "Предмет",
    PART_ITEMS = "Предмет ×%d",
    STATE_SEARCHING = "узнаём цену…",
    STATE_BUYING = "покупаем…",
    STATE_NONE = "нет в продаже",
    STATE_SHORT = "в продаже только %d",
    REP_SHORT = "+%d реп.",
    TIP_PRICE = "%s, на аукционе: %d",
    TIP_PAIR_WRIT = "Заказа нет на аукционе, поэтому предмет не покупается.",
    TIP_PAIR_ITEM = "Предмета нет на аукционе, поэтому заказ не покупается.",
    OWN_BAGS = "в сумках",
    OWN_BANK = "в банке",
    OWN_MAIL = "на почте",
    OWN_ACTIVE = "задание взято",
    BUY = "Купить",
    FIND_PRICE = "Найти цену",
    CONFIRM = "Подтвердить",

    TIP_TURN_IN = "Сдать: %s, %s",
    TIP_TURN_IN_UNKNOWN = "Где сдать, покажет журнал заданий",
    TIP_USUAL = "Обычно %s за шт.",
    TIP_RAISED = "Было %s, стало %s за шт.",
    TIP_BEYOND = "По этой цене %d шт., дальше от %s",

    FOOTER_TOTAL = "Итого %s, заказов: %d",
    FOOTER_MISSING = "Нет на аукционе: %d",
    FOOTER_SHORT = "Не хватает %s",
    MAIN_BUY = "Купить %s (%s)",
    MAIN_CONFIRM = "Подтвердить %s (%s)",
    MAIN_ITEMS = "%s ×%d",
    MAIN_BUYING = "Покупаем…",
    MAIN_PICK = "Выберите зоны на карте",
    MAIN_NOTHING = "Покупать нечего",
    MAIN_SEARCHING = "Узнаём цены…",
    MAIN_POOR = "Не хватает золота",
    MAIN_DONE = "Всё куплено",
    MAIN_FIND = "Найти цены (%d)",
    TIP_CLICK = "ЛКМ",
    TIP_RIGHT_CLICK = "ПКМ",
    TIP_REFRESH = "Обновить цену",
    TIP_REFRESH_WRIT = "Обновить заказ и предмет",

    TRIP_TITLE = "Заказы к сдаче",
    TRIP_TITLE_COUNT = "Заказы к сдаче (%d)",
    TIME_HOURS = "%d:%02d:%02d",
    TIME_MINUTES = "%d:%02d",
    TIP_TIME_LEFT = "Задание отменится через %s",
    REP_AMOUNT = "%d / %d",
    REP_AMOUNT_GAIN = "%d / %d (+%d)",
    REP_POSITION = "%s %d / %d, ещё %d до «%s»",
    REP_TIP_GAIN = "Заказов на руках: %d, +%d репутации",
    REP_TIP_AFTER = "После сдачи: %s",
    REP_TIP_BASE = "Базовая репутация заказов, без расовых и других бонусов.",
    TRIP_HELD = "К сдаче: %d",
    TRIP_NONE = "Сдавать нечего",
    TRIP_MAIL = "Ждут на почте: %d",
    TRIP_TAKE = "взять задание",
    TRIP_WRIT_MAIL = "заказ на почте",
    TRIP_READY = "можно сдать",
    TRIP_ITEM_MAIL = "предмет на почте",
    TRIP_ITEM_BANK = "предмет в банке",
    TRIP_ITEM_MISSING = "нет предмета",
    TRIP_USE = "Взять задание",
    TRIP_USE_COUNT = "Взять задание (%d)",
    ROUTE = "Маршрут",
    ROUTE_DESC = "EasyFind проведёт по всем местам, где сдаются ваши заказы.",
    ROUTE_NO_GPS_DESC = "Ставит метку на карте у ближайшего места сдачи. С EasyFind GPS прокладывает маршрут через все места.",
    ROUTE_STOP = "%s (%d)",
    ROUTE_EMPTY = "Сдавать нечего.",
    ROUTE_UNPLACED_ONLY = "Сначала возьмите задания: где сдавать эти заказы, игра показывает только после этого.",
    ROUTE_WAYPOINT = "Метка на карте: %s, %s.",
    ROUTE_SKIPPED = "Не в маршруте: %d. Возьмите их задания, и игра покажет, куда их сдавать.",

    SECTION_PRICES = "Защита от цены",
    PRICE_STEP = "Защита от скачка цены",
    PRICE_STEP_EXPLAIN = "Покупка берёт только лоты, которые дороже самого дешёвого не больше чем на этот процент. Если цена выросла с тех пор, как вы её увидели, кнопка попросит подтвердить.",
    PRICE_LIMIT = "Спрашивать, если дороже обычного на",
    PRICE_LIMIT_EXPLAIN = "Обычная цена — та, что вы видели в прошлые визиты, или цена Auctionator. Лот дороже требует второго нажатия.",
    OFF = "выкл.",
    SECTION_TRIP = "Заказы к сдаче",
    TRIP_AUTO = "Показывать окно, когда есть заказы",
    TRIP_AUTO_DESC = "Открывается, когда есть заказы к сдаче, и прячется у аукциона. Крестик скрывает его, пока вы не купите ещё.",
    KEY_USE = "Клавиша «Взять задание»",
    TRIP_BACKGROUND = "Фон окна",

    COIN_GOLD = "з",
    COIN_SILVER = "с",
    COIN_COPPER = "м",

    SECTION_OTHER = "Прочее",
    KEY_DESC = "Нажмите и затем нужную клавишу. ПКМ убирает клавишу.",
    KEY_PRESS = "Нажмите клавишу",
    KEY_NONE = "Не задана",
    MINIMAP_BUTTON = "Кнопка у миникарты",
    MINIMAP_BUTTON_DESC = "Нажатие открывает заказы к сдаче, ПКМ — настройки.",
    MINIMAP_LEFT_CLICK = "ЛКМ: заказы к сдаче",
    MINIMAP_RIGHT_CLICK = "ПКМ: настройки",
    MINIMAP_DRAG = "Перетащите, чтобы передвинуть",
    LANGUAGE = "Язык",
    LANGUAGE_auto = "Как в игре",
    LANGUAGE_enUS = "English",
    LANGUAGE_ruRU = "Русский",
    RESET = "Сбросить все настройки",
    RESET_CONFIRM = "Нажмите ещё раз, чтобы сбросить всё",
    BINDING_use = "Взять следующее задание заказа",
    SETTINGS_DESC = "Покупает заказы ремесленника и их предметы на аукционе и прокладывает маршрут, чтобы их сдать.",
    SETTINGS_OPEN = "Открыть настройки",

    ABOUT_AUTHOR = "Автор",
    ABOUT_SHAPESHIFT = "Нажмите, чтобы сменить облик",
    ABOUT_WEBSITE = "Сайт",
    ABOUT_COPY = "Копировать",
    ABOUT_COPY_HINT = "Нажмите Ctrl+C",
    ABOUT_COMMAND = "Команды в чате",
    ABOUT_COMMAND_TRIP = "Заказы к сдаче",
    ABOUT_COMMAND_OPTIONS = "Это окно",
    ABOUT_FONT_CREDIT = "Шрифт Fira Sans, лицензия SIL Open Font License 1.1.",
}

ns.LANGUAGES = { "auto", "enUS", "ruRU" }

local BINDINGS = {
    use = "BINDING_NAME_CLICK WaylaidWritRouteUseButton:LeftButton",
}

local function Resolve(choice)
    if choice and STRINGS[choice] then return choice end
    local gameLocale = GetLocale()
    return STRINGS[gameLocale] and gameLocale or "enUS"
end

function ns.ApplyLanguage(choice)
    local code = Resolve(choice)
    wipe(L)
    for key, text in pairs(STRINGS.enUS) do
        L[key] = text
    end
    if code ~= "enUS" then
        for key, text in pairs(STRINGS[code]) do
            L[key] = text
        end
    end
    BINDING_HEADER_WAYLAIDWRITROUTE = ns.TITLE
    for key, global in pairs(BINDINGS) do
        _G[global] = L["BINDING_" .. key]
    end
    ns.Fire("LOCALE_CHANGED")
end

ns.ApplyLanguage("auto")

ns.Listen("DB_READY", function()
    ns.ApplyLanguage(ns.db.locale)
end)

ns.Listen("SETTING_CHANGED", function(key)
    if key == nil or key == "locale" then
        ns.ApplyLanguage(ns.db.locale)
    end
end)
