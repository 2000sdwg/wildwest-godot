extends Node
## Global — Autoload-синглтон с общими данными игры.
## Портировано с old_js_reference/js/config.js (палитра, арсенал, состояние игрока).

# ==================== СИГНАЛЫ ====================
## Деньги или резерв патронов изменились: HUD и лавка обновляются без polling.
signal stats_changed()
## Флаг мира переключился: пианино, дартс и NPC салуна реагируют в тот же кадр.
signal flag_changed(flag_name: String, value: bool)
## Наступил новый день: салун, припасы и HUD обновляются без опроса часов.
signal day_advanced(new_day: int)
## Стадия квеста сменилась: квестодатель и HUD читают цель без опроса словаря.
signal quest_updated(quest_id: String, stage: int)
## Модальное окно открылось или закрылось: герой, оружие и прицел замирают.
signal modal_state_changed(is_open: bool)
## Журнал заданий изменился: HUD, доска объявлений и журнал читают реестр без опроса.
signal quest_journal_changed()
## Швабра взята или поставлена: герой переключает анимацию, оружие уступает руки.
signal mop_state_changed(equipped: bool)
## Масштаб интерфейса изменился: HUD, панель мира и оверлей перезарядки пересчитывают геометрию.
signal ui_scale_changed(new_scale: float)
## Тактическое слоу-мо включилось или выключилось: HUD и виньетка реагируют в тот же кадр.
signal slowmo_changed(is_active: bool)

# ==================== ПЕРЕЧИСЛЕНИЯ ====================
## Ветка задания: основной сюжет, поставки алкоголя, охота за головами и заказ Оружейника.
enum QuestBranch { MAIN, SUPPLY, BOUNTY, GUNSMITH }

# ==================== КОНСТАНТЫ ====================
## Длина суток и время подъёма: новые сутки начинаются утром (08:00), а не в полночь.
const MINUTES_PER_DAY: float = 1440.0
const DAY_START_MINUTES: float = 480.0
## Предел запасов салуна в процентах: HUD показывает их как долю склада.
const MAX_SUPPLY: int = 100
## Уровни алкоголя и утренняя поставка по тиру: чем дороже сорт, тем щедрее подвоз.
const ALCOHOL_TIERS: Array[String] = ["farm", "moonshine", "whiskey"]
const ALCOHOL_RESTORE: Dictionary = { "farm": 30, "moonshine": 45, "whiskey": 65 }
const ALCOHOL_RESTORE_FALLBACK: int = 30
const PROVISIONS_RESTORE: int = 40
## Типы патронов в каморах барабана и в трубе Winchester: обычные плюс два спецпатрона.
const AMMO_KIND_STANDARD: String = "standard"
const AMMO_KIND_AP: String = "ap"
const AMMO_KIND_INCENDIARY: String = "incendiary"
## Порядок типов в панели выбора и в резерве HUD: обычные всегда первыми.
const AMMO_KINDS: Array[String] = ["standard", "ap", "incendiary"]
## Слот сохранения и версия формата: заготовка сейва под одну карету.
const SAVE_SLOT_PATH: String = "user://save_slot_1.json"
const SAVE_VERSION: int = 1

# ==================== ТАКТИЧЕСКОЕ СЛОУ-МО И АЛКОГОЛЬ ====================
## Дефолты Этапа 1А: мир 0.25x, герой 0.85x — он действует заметно быстрее мира.
## Длительность эффекта 5 секунд, а 0.50x — насколько мягче отдача и инерция ствола.
const SLOWMO_DEFAULT_DURATION: float = 5.0
const SLOWMO_DEFAULT_WORLD_SCALE: float = 0.25
const SLOWMO_DEFAULT_PLAYER_SCALE: float = 0.85
const SLOWMO_DEFAULT_HANDLING_MULT: float = 0.50
## Пределы ползунков меню паузы: мир не медленнее 0.10x и не быстрее 0.60x.
const SLOWMO_WORLD_SCALE_MIN: float = 0.10
const SLOWMO_WORLD_SCALE_MAX: float = 0.60
## Полный откат заряда: 5 минут реального времени.
const SLOWMO_BASE_COOLDOWN: float = 300.0
## Досрочное выключение не прощает откат целиком: минимум 20% остаётся долгом.
const SLOWMO_MIN_STOP_FRAC: float = 0.20
## Сколько процентов склада бара стоит одна переносная бутылка.
const BOTTLE_BAR_COST: int = 10
## Насколько глоток сокращает откат: пойло вдвое, самогон и виски — ещё сильнее.
const BOTTLE_CD_MULT: Dictionary = {
	"farm": 0.50,
	"moonshine": 0.40,
	"whiskey": 0.30,
}

# ==================== МАСШТАБ ИНТЕРФЕЙСА ====================
## Пределы, шаг и стартовое значение масштаба HUD: слайдер паузы ходит ровно по этим числам.
## Старт 0.80: компактные панели не съедают обзор боя, а 1.20 нужен для крупных мониторов.
const UI_SCALE_MIN: float = 0.65
const UI_SCALE_MAX: float = 1.20
const UI_SCALE_STEP: float = 0.05
const UI_SCALE_DEFAULT: float = 0.80

# ==================== ПЕРЕХОДЫ МЕЖДУ СЦЕНАМИ ====================
## Слой затемнения выше любого HUD: экран не должен мигать между сценами.
const FADE_LAYER_INDEX: int = 100
## Сколько секунд идёт затемнение и рассвет обратно.
const FADE_TIME: float = 0.25
## Цвет занавеса: тёмная умбра, прозрачность — стартовое состояние.
const FADE_COLOR: Color = Color(0.05, 0.04, 0.03, 0.0)
## Стадия квеста: не взят, активен, цель достигнута, закрыт.
const QUEST_STAGE_NOT_TAKEN: int = 0
const QUEST_STAGE_ACTIVE: int = 1
const QUEST_STAGE_CLEARED: int = 2
const QUEST_STAGE_DONE: int = 3
## Основной сюжетный квест — пианист и лагерь бандитов на восточной дороге.
const QUEST_ID_PIANO_CAMP: String = "quest_piano_camp"
## Награда основного квеста: деньги и атмосфера зала.
const PIANO_QUEST_REWARD_MONEY: int = 45
const PIANO_QUEST_REWARD_ATMO: int = 12
## Заказ Оружейника: порох и чертежи, отбитые у бандитов в каньоне.
const QUEST_ID_GUNSMITH: String = "quest_gunsmith_powder"
const GUNSMITH_QUEST_REWARD_MONEY: int = 30

# ==================== АТМОСФЕРА И ЭКОНОМИКА САЛУНА ====================
## Единая шкала атмосферы зала: от «Тихо» до «Аншлага».
const ATMOSPHERE_MIN: int = 0
const ATMOSPHERE_MAX: int = 100
## Границы зала салуна в мировых координатах World.tscn: внутри них утварь требует ремонта.
const SALOON_INTERIOR_RECT: Rect2 = Rect2(112.0, 112.0, 800.0, 672.0)
## Группа луж крови: утренний штраф и уборка шваброй находят их без путей к узлам.
const BLOOD_PUDDLE_GROUP: StringName = &"blood_puddles"
## Базовые цены напитков по тирам: комфортная маржа примерно вдвое от закупки.
const DRINK_BASE_PRICES: Dictionary = {
	"farm": 6,
	"moonshine": 10,
	"whiskey": 15,
}
const FOOD_BASE_PRICE: int = 5
## Надбавка к атмосфере за тир алкоголя: дорогой сорт собирает публику.
const TIER_ATMO_BONUS: Dictionary = {
	"farm": 0,
	"moonshine": 10,
	"whiskey": 20,
}

# ==================== АВТОРСКИЙ ВИСКИ: ИНГРЕДИЕНТЫ И ГОСТИ ====================
## Названия свойств напитка: по ним блокнот бармена и гости объясняют вкус.
const WHISKEY_TRAIT_LABELS: Dictionary = {
	"fresh": "Свежесть",
	"smoke": "Дым",
	"heat": "Жар",
	"sweet": "Сладость",
	"wild_risk": "Дикий риск",
}
## Дикий риск — не свойство ингредиента, а событие подачи: змеиная голова.
const WHISKEY_WILD_RISK_TRAIT: String = "wild_risk"
## Четыре архетипа гостей: две противоположные пары «свежесть <-> дым» и «жар <-> сладость».
const PATRON_ARCHETYPES: Dictionary = {
	"cowboy": {
		"name": "Ковбой",
		"likes": "fresh",
		"hates": "smoke",
		"hint": "Вся глотка в дорожной пыли... Освежи, только не копти!",
		"hate_line": "Тьфу, гарью и дымом несёт! Убери это!",
		"like_line": "Вот это свежесть! Как дождь в прерии!",
	},
	"miner": {
		"name": "Шахтёр",
		"likes": "heat",
		"hates": "sweet",
		"hint": "В штольне сырость до костей. Дай чего покрепче, не компот!",
		"hate_line": "Фу, слащавый сироп! Компот для детей!",
		"like_line": "Ох, пробирает до пяток! Настоящий жар!",
	},
	"dandy": {
		"name": "Денди",
		"likes": "sweet",
		"hates": "heat",
		"hint": "Удиви меня мягким букетом, только без этого вашего пожара.",
		"hate_line": "Ужас! Жжёт горло, как керосин!",
		"like_line": "Изысканная сладость! Вы знаете толк, бармен!",
	},
	"gunslinger": {
		"name": "Стрелок",
		"likes": "smoke",
		"hates": "fresh",
		"hint": "Налей чего-нибудь с пороховым душком. Водицу себе оставь.",
		"hate_line": "Тьфу, травяная водица! Где характер?!",
		"like_line": "То, что надо — дымный удар с характером!",
	},
}
## Порядок ингредиентов в реестре и блокноте бармена: от простого к дикому.
const WHISKEY_INGREDIENT_ORDER: Array[String] = [
	"cactus",
	"river_water",
	"ammonia",
	"red_pepper",
	"burnt_sugar",
	"black_molasses",
	"tobacco",
	"gunpowder",
	"snake_head",
]
## Матрица 9 ингредиентов: свойства, название напитка, множитель чаевых и дикий риск.
## Каждое из четырёх свойств встречается ровно у трёх ингредиентов — букет честный.
const WHISKEY_INGREDIENTS: Dictionary = {
	"cactus": {
		"name": "Кактус",
		"drink_name": "Колючая роса",
		"traits": ["fresh"],
		"tip_mult": 1.0,
		"wild_risk": false,
	},
	"river_water": {
		"name": "Речная вода",
		"drink_name": "Муть Миссисипи",
		"traits": ["fresh", "sweet"],
		"tip_mult": 1.0,
		"wild_risk": false,
	},
	"ammonia": {
		"name": "Нашатырный спирт",
		"drink_name": "Разбуди мертвеца",
		"traits": ["fresh", "heat"],
		"tip_mult": 1.05,
		"wild_risk": false,
	},
	"red_pepper": {
		"name": "Красный перец",
		"drink_name": "Краска для гланд",
		"traits": ["heat"],
		"tip_mult": 1.0,
		"wild_risk": false,
	},
	"burnt_sugar": {
		"name": "Жжёный сахар",
		"drink_name": "Семейный вечер",
		"traits": ["sweet"],
		"tip_mult": 1.0,
		"wild_risk": false,
	},
	"black_molasses": {
		"name": "Чёрная патока",
		"drink_name": "Бархатная сажа",
		"traits": ["sweet", "smoke"],
		"tip_mult": 1.0,
		"wild_risk": false,
	},
	"tobacco": {
		"name": "Табак",
		"drink_name": "Заплетай-нога",
		"traits": ["smoke"],
		"tip_mult": 1.0,
		"wild_risk": false,
	},
	"gunpowder": {
		"name": "Порох",
		"drink_name": "Лак для гробов",
		"traits": ["smoke", "heat"],
		"tip_mult": 1.10,
		"wild_risk": false,
	},
	"snake_head": {
		"name": "Голова гремучей змеи",
		"drink_name": "Змеиный укус",
		"traits": [],
		"tip_mult": 1.40,
		"wild_risk": true,
	},
}
## Уличные ящики: обычные ингредиенты, змеиной головы на улице не бывает.
const CRATE_INGREDIENTS_STREET: Array[String] = [
	"river_water",
	"ammonia",
	"red_pepper",
	"burnt_sugar",
	"black_molasses",
	"tobacco",
]
## Ящики лагеря бандитов: редкие ингредиенты и змеиная голова вдвое чаще прочих.
const CRATE_INGREDIENTS_CAMP: Array[String] = [
	"ammonia",
	"red_pepper",
	"black_molasses",
	"tobacco",
	"snake_head",
	"snake_head",
]
## Реакции на подачу: чистый виски, нейтраль и змеиная голова.
const WHISKEY_PLAIN_DRINK_NAME: String = "Чистый виски"
const WHISKEY_PLAIN_REACTION: String = "Обычный честный виски. Без сюрпризов."
const WHISKEY_NEUTRAL_REACTION: String = "Неплохо, пить можно, но не совсем по моему вкусу."
const WHISKEY_DANDY_WILD_REACTION: String = "О боже, там змеиная голова?! Уберите немедленно!"
const WHISKEY_WILD_REACTION: String = "Чёрт возьми, змеиный укус! Это лучший вечер в году!"
const WHISKEY_WILD_DISCOVERY: String = "Дикий риск (+40% чаевых)"
const WHISKEY_WILD_DANDY_DISCOVERY: String = "Дикий риск (Денди в ужасе!)"

# ==================== МАСШТАБ ИНТЕРФЕЙСА ====================
## Текущий масштаб интерфейса: его читают CombatHUD и TacticalReloadOverlay.
var ui_scale: float = UI_SCALE_DEFAULT

# ==================== ПРОГРЕССИЯ И СЛОУ-МО ====================
## Открыто ли тактическое замедление: временно true для тестов, позже откроется по сюжету.
var slowmo_unlocked: bool = true
## Открытые стволы: задел под кампанию Этапа 4, кулаки открыты всегда.
var unlocked_weapons: Dictionary = {
	"walker": true,
	"lightning": true,
	"winchester": true,
	"fists": true,
}
## Сколько рывков замедления доступно и сколько осталось: прокачка числа зарядов.
var slowmo_max_charges: int = 1
var slowmo_charges: int = 1
## Тюнинг замедления под ползунки меню паузы: длительность, скорость мира, скорость героя
## и мягкость отдачи/инерции ствола (1.0 — обычная, 0.50 — вдвое послушнее).
var slowmo_duration: float = SLOWMO_DEFAULT_DURATION
var slowmo_world_scale: float = SLOWMO_DEFAULT_WORLD_SCALE
var slowmo_player_scale: float = SLOWMO_DEFAULT_PLAYER_SCALE
var slowmo_handling_mult: float = SLOWMO_DEFAULT_HANDLING_MULT
## Полный откат заряда: прокачка скорости отката.
var slowmo_cooldown_duration: float = SLOWMO_BASE_COOLDOWN
## Активное замедление: остаток секунд и остаток отката до следующего заряда.
var slowmo_active: bool = false
var slowmo_time_left: float = 0.0
var slowmo_cooldown_left: float = 0.0
## Глоток до запуска режет ближайший откат: множитель ждёт своего часа.
var slowmo_next_cd_mult: float = 1.0
## Переносная бутылка: пусто — нет бутылки, иначе "farm", "moonshine" или "whiskey".
var carried_bottle_tier: String = ""

# ==================== ПАЛИТРА ====================
## Палитра из config.js (G.PAL).
## Рампы — массивы тонов от [0] (блик) к последнему (тень); outline — единый контур.
var PAL: Dictionary = {
	# Пыльная дорога и сухая земля
	"dirt": [Color.html("#cbb58e"), Color.html("#b39a72"), Color.html("#977d58"), Color.html("#786041"), Color.html("#54412b")],
	# Терракота и камень каньона
	"canyon": [Color.html("#b8845c"), Color.html("#996544"), Color.html("#7b4c32"), Color.html("#5b3623"), Color.html("#3b2115")],
	# Серые сланцевые камни и булыжники у обочин
	"stone": [Color.html("#9c998e"), Color.html("#7e7c73"), Color.html("#616059"), Color.html("#454540"), Color.html("#2b2b28")],
	# Золотистая сухая трава
	"grass": [Color.html("#e3c068"), Color.html("#c89e45"), Color.html("#a37b2f"), Color.html("#785820"), Color.html("#4f3814")],
	# Полынь, кусты и оливковая листва
	"foliage": [Color.html("#8ea164"), Color.html("#6d824d"), Color.html("#50643b"), Color.html("#38472b"), Color.html("#222c1b")],
	# Амбарный бордовый фасад
	"barnRed": [Color.html("#a83c2e"), Color.html("#862a20"), Color.html("#631d17"), Color.html("#42120f"), Color.html("#260a08")],
	# Сланцево-бирюзовый фасад
	"slateTeal": [Color.html("#6b9196"), Color.html("#4d7075"), Color.html("#365257"), Color.html("#24383c"), Color.html("#152225")],
	# Выгоревшее на солнце серебристо-бежевое дерево
	"woodPale": [Color.html("#b8ab93"), Color.html("#968770"), Color.html("#756652"), Color.html("#524637"), Color.html("#332b22")],
	# Тёплое старое дерево салуна, стоек и настилов
	"woodWarm": [Color.html("#8f633e"), Color.html("#724c2d"), Color.html("#573820"), Color.html("#3d2616"), Color.html("#26170d")],
	# Серая дранка / черепица крыш
	"shingle": [Color.html("#8f8a80"), Color.html("#706c64"), Color.html("#55524c"), Color.html("#3c3935"), Color.html("#242220")],
	# Небо и отражение в воде
	"water": [Color.html("#7ba4ad"), Color.html("#56808c"), Color.html("#3b616e"), Color.html("#26434f"), Color.html("#172b33")],
	# Кремовые облака (3 тона)
	"cloud": [Color.html("#e8e3d5"), Color.html("#cfc8b6"), Color.html("#a8a293")],
	# Кровь — смачные пиксельные брызги (4 тона)
	"blood": [Color.html("#c9241c"), Color.html("#991812"), Color.html("#6e100c"), Color.html("#450907")],
	# Полированная сталь (Walker, блики)
	"steelLight": [Color.html("#e3dfd5"), Color.html("#bab6ac"), Color.html("#8b8880"), Color.html("#5c5a54"), Color.html("#33312e")],
	# Воронёная сталь (Lightning, Winchester)
	"steelDark": [Color.html("#9ea6b0"), Color.html("#707882"), Color.html("#4c535c"), Color.html("#2f343b"), Color.html("#1a1d21")],
	# Латунь (коробка, гильзы, декор бара)
	"brass": [Color.html("#f2da91"), Color.html("#d6ae52"), Color.html("#ad8232"), Color.html("#78561d"), Color.html("#422d0e")],
	# Свинец (пули, капсюли, фурнитура)
	"lead": [Color.html("#b8b4ad"), Color.html("#8f8b85"), Color.html("#696661"), Color.html("#474542"), Color.html("#292726")],
	# Кожа (шляпы, ремни, сапоги)
	"leather": [Color.html("#8f6544"), Color.html("#6b472d"), Color.html("#4c311e"), Color.html("#332013"), Color.html("#1c110a")],
	# Ткань (плащ героя)
	"cloth": [Color.html("#4f5e6e"), Color.html("#35424f"), Color.html("#232d38"), Color.html("#171e26"), Color.html("#0e1318")],
	# Руки и лицо
	"skin": [Color.html("#deb592"), Color.html("#c49876"), Color.html("#9e7456"), Color.html("#75533c"), Color.html("#4a3223")],
	# Стекло окон и блики
	"glass": [Color.html("#b8d4d9"), Color.html("#7ba4ad"), Color.html("#4d7075"), Color.html("#2c474f"), Color.html("#17262b")],
	# Единый тёмно-умбровый контур
	"outline": Color.html("#140f0c"),
}

# ==================== АРСЕНАЛ ====================
## Характеристики оружия (config.js: G.WEAPONS), пересчитанные под тайлы 64x64:
## длины ствола, зоны упора в стену и скорости пуль удвоены относительно JS.
## action: "sa" — одиночное действие, "da" — двойное, "lever" — скоба, "melee" — кулаки.
var WEAPONS: Dictionary = {
	"walker": {
		"id": "walker",
		"name": "Colt Walker (SA)",
		"action": "sa",
		"ui_shape": "cylinder",
		"capacity": 6,
		"ammo_type": "revolver",
		"damage": 50,
		"barrel_len": 38.0,
		"wall_check_len": 44.0,
		"weight": 1.18,
		"spring_k": 162.0,
		"damping": 15.2,
		"recoil_kick": 0.28,
		"recoil_push": 12.0,
		"base_spread": 0.044,
		"move_spread": 0.098,
		"focus_mult": 0.46,
		"bloom_per_shot": 0.075,
		"bloom_decay": 0.14,
		"max_spread": 0.28,
		"cock_time": 0.22,
		"reload_one_time": 0.23,
		"bullet_speed": 1900.0,
		# Пробивает уже изрешечённый ящик: тяжёлый калибр проходит сквозь пролом.
		"penetration": 1,
	},
	"lightning": {
		"id": "lightning",
		"name": "Colt 1877 Lightning (DA)",
		"action": "da",
		"ui_shape": "cylinder",
		"capacity": 6,
		"ammo_type": "revolver",
		"damage": 28,
		"barrel_len": 30.0,
		"wall_check_len": 36.0,
		"weight": 0.72,
		"spring_k": 230.0,
		"damping": 18.5,
		"recoil_kick": 0.19,
		"recoil_push": 7.2,
		"base_spread": 0.085,
		"move_spread": 0.130,
		"focus_mult": 0.64,
		"bloom_per_shot": 0.095,
		"bloom_decay": 0.13,
		"max_spread": 0.34,
		"trigger_pull_time": 0.095,
		"trigger_tug": 0.048,
		"da_cooldown": 0.40,
		"reload_one_time": 0.20,
		"bullet_speed": 1600.0,
		# Лёгкий самовзводный ствол ящик не прошивает — только копит проломы.
		"penetration": 0,
	},
	"winchester": {
		"id": "winchester",
		"name": "Winchester 1873",
		"action": "lever",
		"ui_shape": "tube",
		"capacity": 8,
		"ammo_type": "rifle",
		"damage": 92,
		"barrel_len": 56.0,
		"wall_check_len": 64.0,
		"weight": 1.62,
		"spring_k": 108.0,
		"damping": 10.8,
		"recoil_kick": 0.23,
		"recoil_push": 10.4,
		"base_spread": 0.024,
		"move_spread": 0.155,
		"focus_mult": 0.22,
		"bloom_per_shot": 0.055,
		"bloom_decay": 0.13,
		"max_spread": 0.30,
		"cock_time": 0.36,
		"reload_one_time": 0.24,
		"bullet_speed": 2500.0,
		# Винтовочный калибр прошивает два ящика подряд.
		"penetration": 2,
	},
	"fists": {
		"id": "fists",
		"name": "Кулаки",
		"action": "melee",
		"ui_shape": "melee",
		"capacity": 0,
		"ammo_type": "none",
		"damage": 26,
		"barrel_len": 24.0,
		"wall_check_len": 28.0,
		"weight": 0.42,
		"spring_k": 260.0,
		"damping": 20.0,
		"recoil_kick": 0.16,
		"recoil_push": 4.0,
		"base_spread": 0.02,
		"move_spread": 0.02,
		"focus_mult": 0.80,
		"bloom_per_shot": 0.02,
		"bloom_decay": 0.25,
		"max_spread": 0.08,
		"melee_cooldown": 0.34,
		"melee_range": 60.0,
		"bullet_speed": 0.0,
		# Кулаками доски не разбить: укрытие держит удар полностью.
		"penetration": 0,
	},
}

## Порядок стволов под клавиши 1..4 (совпадает с config.js: G.WEAPONS).
var WEAPON_ORDER: Array[String] = ["walker", "lightning", "winchester", "fists"]

# ==================== СОСТОЯНИЕ ИГРОКА ====================
## Деньги на покупки в Оружейной лавке ($).
var money: int = 30
## Конечный запас обычных патронов по типам оружия: старый API и старые сейвы целы.
var ammo_reserve: Dictionary = { "revolver": 18, "rifle": 12 }
## Главный задел: спецпатроны начинаются с нуля — их добывают и покупают, а не выдают.
var special_ammo_reserve: Dictionary = {
	"revolver": { "ap": 0, "incendiary": 0 },
	"rifle": { "ap": 0, "incendiary": 0 },
}
## Слайдеры физики (config.js: G.CFG.phys): инерция наведения, отдача, жёсткость пружины.
var phys_inertia: float = 1.0
var phys_recoil: float = 1.0
var phys_spring: float = 1.0
## Ночное время суток (фонарь, видимость, освещение).
var is_night: bool = false
## Взят ли фонарь в руки.
var lantern_held: bool = false

# ==================== МОДАЛЬНЫЙ БЛОК И СЕССИЯ ====================
## Открыт диалог, склад или сводка дня: бой и движение замирают.
var ui_modal_open: bool = false
## Здоровье героя переживает переход между сценами: player.tscn пересоздаётся.
var player_hp: int = 100
## Имя Marker2D в целевой сцене, куда встанет герой после перехода.
var pending_spawn_name: String = ""
## Итоги текущего дня: считаются здесь, показываются в сводке дня.
var day_earned: int = 0
var day_spent: int = 0
var day_kills: int = 0
## Стадии квестов: 0 — не взят, 1 — активен, 2 — цель достигнута, 3 — закрыт.
var quests: Dictionary = {
	QUEST_ID_PIANO_CAMP: QUEST_STAGE_NOT_TAKEN,
	QUEST_ID_GUNSMITH: QUEST_STAGE_NOT_TAKEN,
}
## Четыре слота активных заданий: по одному на ветку, ключ — QuestBranch.
var active_quests: Dictionary = {
	QuestBranch.MAIN: {},
	QuestBranch.SUPPLY: {},
	QuestBranch.BOUNTY: {},
	QuestBranch.GUNSMITH: {},
}
## id задания, которое HUD показывает строкой цели.
var tracked_quest_id: String = QUEST_ID_PIANO_CAMP
## Счётчики закрытых контрактов: расширяют доску объявлений новыми партиями.
var completed_supply_count: int = 0
var completed_bounty_count: int = 0
## Серийный номер контракта BOUNTY: id и цель чередуются, чтобы охота не повторялась.
var _bounty_serial: int = 1

# ==================== СОСТОЯНИЕ МИРА И САЛУНА ====================
## Текущий день игры: растёт при смене суток.
var day: int = 1
## Время суток в минутах от полуночи, диапазон 0.0..1440.0.
var time_minutes: float = 600.0
## Атмосфера салуна — единая шкала вместо репутации: её же читают гости и HUD.
var atmosphere: int = 20
## Временный бонус к атмосфере за мини-игры текущего дня.
var daily_mood_bonus: int = 0
## Множитель денежного потока салуна на сегодня (пианино и дартс).
var daily_flow_mult: float = 1.0
## Сыгранные сегодня мини-игры: {"piano": true, "darts": true}, сбрасывается утром.
var daily_minigames_done: Dictionary = {}
## Дневная экономика по источникам: сводка дня показывает их отдельными строками.
var day_bar_active_earned: int = 0
var day_bar_passive_earned: int = 0
var day_minigame_earned: int = 0
var day_loot_earned: int = 0
## Счёт за разбитое в салуне: списывается утренним ремонтом.
var day_repair_cost: int = 0
var day_broken_props: int = 0
var day_damaged_covers: int = 0
## Швабра в руках: герой моет пол вместо стрельбы, оружие уступает руки.
var has_mop_equipped: bool = false
## Неубранные лужи крови в зале: каждая бьёт по атмосфере утром следующего дня.
var day_uncleaned_blood: int = 0
## Налёт на салун идёт прямо сейчас: мирные прячутся, HUD показывает тревогу.
var saloon_incident_active: bool = false
## Аккумулятор минут для фонового тика салуна.
var _passive_min_accum: float = 0.0
## Тип алкоголя: "farm", "moonshine", "whiskey" — от него зависит подвоз.
var alcohol_tier: String = "farm"
## Запас алкоголя и провизии в процентах склада (0..100).
var alcohol_supply: int = 100
var provisions_supply: int = 100
## Партии алкоголя по тирам: со склада продаётся только "farm", остальное — трофеи вылазок.
var alcohol_stocks: Dictionary = {
	"farm": 100,
	"moonshine": 0,
	"whiskey": 0,
}
## Наём доставщиков по тирам: задел на будущее, интерфейса у него пока нет.
var hired_couriers: Dictionary = {
	"moonshine": false,
	"whiskey": false,
}
## Запас ингредиентов на полке бара: стартовый набор — пара кактусов и табака.
var ingredient_stocks: Dictionary = {
	"cactus": 2,
	"river_water": 0,
	"ammonia": 0,
	"red_pepper": 0,
	"burnt_sugar": 0,
	"black_molasses": 0,
	"tobacco": 2,
	"gunpowder": 0,
	"snake_head": 0,
}
## Блокнот бармена по ингредиентам: ключ — ingredient_id, значение — открытые свойства.
var whiskey_notes_ingredients: Dictionary = {}
## Блокнот бармена по гостям: ключ — archetype_id, значение — { "likes", "hates" }.
var whiskey_notes_archetypes: Dictionary = {}
## Флаги мира: разблокировки объектов салуна и сюжетные зацепки.
var world_flags: Dictionary = {
	"has_piano": false,
	"has_darts": false,
	"saloon_lady_enabled": true,
	"moonshine_unlocked": false,
	"whiskey_road_unlocked": false,
	"camp_road_unlocked": false,
	"sheriff_quest_active": false,
	"gunsmith_unlocked": false,
}

# ==================== СЛУЖЕБНОЕ ====================
## Идёт переход между сценами: повторные нажатия [E] не должны его ломать.
var _is_transitioning: bool = false
## Слой занавеса перехода и сам прямоугольник затемнения.
var _fade_layer: CanvasLayer = null
var _fade_rect: ColorRect = null


func _ready() -> void:
	_build_fade_layer()
	# Витрина салуна всегда смотрит на лучший оплаченный тир: запас партий — источник истины.
	_sync_active_alcohol_tier()


## Тик тактического слоу-мо: длительность, откат зарядов и страховка от зависшего замедления.
## delta здесь уже умножен на Engine.time_scale, поэтому реальный шаг считается делением.
func _process(delta: float) -> void:
	# Пауза и модалка замораживают бой: замедление мира не должно пережить их.
	if slowmo_active and (get_tree().paused or ui_modal_open):
		stop_slowmo()
	var real_delta: float = delta / maxf(0.05, Engine.time_scale)
	if slowmo_active:
		slowmo_time_left = maxf(0.0, slowmo_time_left - real_delta)
		if slowmo_time_left <= 0.0:
			stop_slowmo()
			return
	# Откат идёт только в мире: пауза и открытое окно заряды не восстанавливают.
	if slowmo_active or get_tree().paused or ui_modal_open:
		return
	if slowmo_charges >= slowmo_max_charges:
		return
	slowmo_cooldown_left = maxf(0.0, slowmo_cooldown_left - real_delta)
	if slowmo_cooldown_left > 0.0:
		return
	slowmo_charges = mini(slowmo_max_charges, slowmo_charges + 1)
	# Прокачанное число зарядов откатывается по очереди: следующий таймер встаёт сразу.
	if slowmo_charges < slowmo_max_charges:
		slowmo_cooldown_left = slowmo_cooldown_duration * slowmo_next_cd_mult
		slowmo_next_cd_mult = 1.0
	stats_changed.emit()

# ==================== СЛОУ-МО ====================

## Включает или выключает замедление по [Q]. Возвращает false, если рывков нет.
func toggle_slowmo() -> bool:
	if not slowmo_unlocked:
		return false
	if slowmo_active:
		stop_slowmo()
		return true
	if slowmo_charges <= 0:
		return false
	slowmo_charges -= 1
	slowmo_active = true
	slowmo_time_left = slowmo_duration
	Engine.time_scale = clampf(slowmo_world_scale, SLOWMO_WORLD_SCALE_MIN, SLOWMO_WORLD_SCALE_MAX)
	slowmo_changed.emit(true)
	stats_changed.emit()
	return true


## Гасит замедление и возвращает миру обычный ход. Досрочное выключение оставляет
## долг отката пропорционально потраченному времени, но не меньше SLOWMO_MIN_STOP_FRAC.
func stop_slowmo() -> void:
	if not slowmo_active:
		Engine.time_scale = 1.0
		return
	var used_frac: float = clampf(
		1.0 - (slowmo_time_left / maxf(0.1, slowmo_duration)),
		SLOWMO_MIN_STOP_FRAC,
		1.0
	)
	slowmo_active = false
	slowmo_time_left = 0.0
	Engine.time_scale = 1.0
	var added_cd: float = slowmo_cooldown_duration * used_frac * slowmo_next_cd_mult
	slowmo_next_cd_mult = 1.0
	if slowmo_cooldown_left <= 0.0:
		slowmo_cooldown_left = added_cd
	else:
		slowmo_cooldown_left = minf(slowmo_cooldown_duration, slowmo_cooldown_left + added_cd)
	slowmo_changed.emit(false)
	stats_changed.emit()


## Компенсация времени героя: в слоу-мо он действует быстрее замедленного мира.
func get_player_time_comp() -> float:
	if slowmo_active and Engine.time_scale > 0.05:
		return clampf(slowmo_player_scale, 0.10, 1.50) / Engine.time_scale
	return 1.0


## Мягкость отдачи, разброса и тряски камеры в слоу-мо: 1.0 — обычная, 0.50 — вдвое мягче.
func get_slowmo_handling_mult() -> float:
	if not slowmo_active:
		return 1.0
	return clampf(slowmo_handling_mult, 0.10, 1.0)


## Возвращает рывки в строй: сбрасывает откат и восстанавливает заряды до максимума.
func reset_slowmo_cooldown() -> void:
	slowmo_charges = slowmo_max_charges
	slowmo_cooldown_left = 0.0
	slowmo_next_cd_mult = 1.0
	stats_changed.emit()


## Возвращает тюнинг замедления к дефолтам Этапа 1А: кнопка «сброс» в меню паузы.
func reset_slowmo_tuning_defaults() -> void:
	slowmo_duration = SLOWMO_DEFAULT_DURATION
	slowmo_world_scale = SLOWMO_DEFAULT_WORLD_SCALE
	slowmo_player_scale = SLOWMO_DEFAULT_PLAYER_SCALE
	slowmo_handling_mult = SLOWMO_DEFAULT_HANDLING_MULT
	stats_changed.emit()


## Уровень жидкости в бутылке HUD: 0.0 — пусто, 1.0 — полный заряд.
func get_slowmo_fill_ratio() -> float:
	var max_charges: float = float(maxi(1, slowmo_max_charges))
	if slowmo_active:
		var active_part: float = clampf(slowmo_time_left / maxf(0.1, slowmo_duration), 0.0, 1.0)
		return clampf((float(slowmo_charges) + active_part) / max_charges, 0.0, 1.0)
	if slowmo_charges >= slowmo_max_charges:
		return 1.0
	var fill_part: float = clampf(
		1.0 - slowmo_cooldown_left / maxf(1.0, slowmo_cooldown_duration),
		0.0,
		1.0
	)
	return clampf((float(slowmo_charges) + fill_part) / max_charges, 0.0, 1.0)

# ==================== ПЕРЕНОСНАЯ БУТЫЛКА ====================

## Берёт одну бутылку лучшего сорта со склада бара: максимум одна бутылка с собой.
func take_bottle_from_bar() -> bool:
	if not carried_bottle_tier.is_empty():
		return false
	_sync_active_alcohol_tier()
	if alcohol_supply < BOTTLE_BAR_COST:
		return false
	var tier: String = alcohol_tier
	consume_active_alcohol(BOTTLE_BAR_COST)
	carried_bottle_tier = tier
	stats_changed.emit()
	return true


## Глоток из переносной бутылки: режет текущий или ближайший откат по сорту напитка.
func drink_carried_bottle() -> Dictionary:
	if carried_bottle_tier.is_empty():
		return { "ok": false, "reason": "empty" }
	var already_full: bool = not slowmo_active and slowmo_charges >= slowmo_max_charges
	if already_full and slowmo_next_cd_mult < 0.99:
		return { "ok": false, "reason": "ready" }
	var mult: float = float(BOTTLE_CD_MULT.get(carried_bottle_tier, 0.50))
	var cut_pct: int = int(round((1.0 - mult) * 100.0))
	if slowmo_cooldown_left > 0.0:
		slowmo_cooldown_left *= mult
	else:
		# Заряд полон или замедление активно: скидка ждёт ближайшего отката.
		slowmo_next_cd_mult = minf(slowmo_next_cd_mult, mult)
	carried_bottle_tier = ""
	stats_changed.emit()
	return { "ok": true, "cut_pct": cut_pct }

# ==================== ПРОГРЕССИЯ ОРУЖИЯ ====================

## Открыт ли ствол: кулаки доступны всегда, остальные читаются из реестра разблокировок.
func is_weapon_unlocked(weapon_id: String) -> bool:
	if weapon_id == "fists":
		return true
	if weapon_id.is_empty():
		return false
	return bool(unlocked_weapons.get(weapon_id, false))

# ==================== ДЕНЬГИ ====================

## Начисляет деньги (отрицательные значения игнорируются).
func add_money(amount: int) -> void:
	if amount <= 0:
		return
	money += amount
	day_earned += amount
	stats_changed.emit()


## Списывает деньги, если их достаточно. Возвращает true при успешной оплате.
func spend_money(amount: int) -> bool:
	if amount < 0:
		return false
	if amount == 0:
		return true
	if money < amount:
		return false
	money -= amount
	day_spent += amount
	stats_changed.emit()
	return true

# ==================== АТМОСФЕРА ====================

## Сдвигает атмосферу зала в пределах шкалы: её читают гости, HUD и сводка дня.
func add_atmosphere(delta_val: int) -> void:
	atmosphere = clampi(atmosphere + delta_val, ATMOSPHERE_MIN, ATMOSPHERE_MAX)
	stats_changed.emit()


## Итоговая атмосфера с надбавками тира, мини-игр и развлечений зала.
func get_effective_atmosphere() -> int:
	var bonus: int = int(TIER_ATMO_BONUS.get(alcohol_tier, 0)) + daily_mood_bonus
	if has_flag("has_piano"):
		bonus += 12
	if has_flag("has_darts"):
		bonus += 8
	return clampi(atmosphere + bonus, ATMOSPHERE_MIN, ATMOSPHERE_MAX)


## Короткая подпись шкалы для HUD и сводки дня.
func get_atmosphere_label_ru() -> String:
	var eff: int = get_effective_atmosphere()
	if eff < 25:
		return "Тихо"
	if eff < 50:
		return "Живо"
	if eff < 75:
		return "Шумно"
	return "Аншлаг"


## Множитель денежного потока салуна: атмосфера и мини-игры дня.
func get_saloon_income_mult() -> float:
	var eff: int = get_effective_atmosphere()
	return (1.0 + float(eff) * 0.008) * daily_flow_mult


## Базовая цена напитка текущего тира: от неё считаются заказ, склад и фон.
func get_drink_base_price() -> int:
	return int(DRINK_BASE_PRICES.get(alcohol_tier, 6))

# ==================== АВТОРСКИЙ ВИСКИ: ЗАПАСЫ И БЛОКНОТ ====================

## Текущий запас ингредиента на полке бара; неизвестный ключ считается пустым.
func get_ingredient_count(ingredient_id: String) -> int:
	return maxi(0, int(ingredient_stocks.get(ingredient_id, 0)))


## Приход ингредиента из ящика, кактуса или тестовой выдачи: только известные ключи.
func add_ingredient(ingredient_id: String, amount: int) -> void:
	if amount <= 0 or not WHISKEY_INGREDIENTS.has(ingredient_id):
		return
	ingredient_stocks[ingredient_id] = get_ingredient_count(ingredient_id) + amount
	stats_changed.emit()


## Расход порции на смешивание напитка. false — на полке не хватило запаса.
func consume_ingredient(ingredient_id: String, amount: int = 1) -> bool:
	if amount <= 0 or not WHISKEY_INGREDIENTS.has(ingredient_id):
		return false
	var count: int = get_ingredient_count(ingredient_id)
	if count < amount:
		return false
	ingredient_stocks[ingredient_id] = count - amount
	stats_changed.emit()
	return true


## Выдаёт amount каждой позиции реестра: кнопка живого теста Этапа 2.2б.
func add_all_ingredients(amount: int) -> void:
	if amount <= 0:
		return
	for ingredient_id: String in WHISKEY_INGREDIENT_ORDER:
		ingredient_stocks[ingredient_id] = get_ingredient_count(ingredient_id) + amount
	stats_changed.emit()


## Открытые свойства ингредиента: блокнот бармена рисует по ним подсказки.
func get_ingredient_discovered_traits(ingredient_id: String) -> Array[String]:
	var traits: Array[String] = []
	var raw: Variant = whiskey_notes_ingredients.get(ingredient_id, null)
	if not (raw is Array):
		return traits
	var saved: Array = raw
	for entry in saved:
		traits.append(str(entry))
	return traits


## Записи блокнота по архетипу: { "likes": ingredient_id, "hates": ingredient_id }.
func get_archetype_notes(archetype_id: String) -> Dictionary:
	var raw: Variant = whiskey_notes_archetypes.get(archetype_id, null)
	if not (raw is Dictionary):
		return { "likes": "", "hates": "" }
	var notes: Dictionary = raw
	return {
		"likes": String(notes.get("likes", "")),
		"hates": String(notes.get("hates", "")),
	}


## Итог подачи авторского виски: качество 0/1/2, множитель чаевых, реакция и открытие.
## Порция списывается здесь же: не хватило запаса — гость получает чистый виски.
func resolve_whiskey_serve(archetype_id: String, ingredient_id: String) -> Dictionary:
	if ingredient_id.is_empty() or not WHISKEY_INGREDIENTS.has(ingredient_id):
		stats_changed.emit()
		return _plain_whiskey_result()
	if not consume_ingredient(ingredient_id, 1):
		# Запас кончился: гость всё равно получает стакан, но без добавки.
		stats_changed.emit()
		return _plain_whiskey_result()
	var ing: Dictionary = WHISKEY_INGREDIENTS[ingredient_id]
	var arch_key: String = archetype_id if PATRON_ARCHETYPES.has(archetype_id) else "cowboy"
	var arch: Dictionary = PATRON_ARCHETYPES[arch_key]
	var result: Dictionary = {
		"quality": 1,
		"tip_mult": 1.0,
		"drink_name": String(ing.get("drink_name", "")),
		"reaction": WHISKEY_NEUTRAL_REACTION,
		"discovered": "",
	}
	if bool(ing.get("wild_risk", false)):
		# Дикий риск открывается подачей, а не свойством: змеиная голова вне матрицы.
		_discover_ingredient_trait(ingredient_id, WHISKEY_WILD_RISK_TRAIT)
		if arch_key == "dandy":
			result["quality"] = 0
			result["tip_mult"] = 0.5
			result["reaction"] = WHISKEY_DANDY_WILD_REACTION
			result["discovered"] = WHISKEY_WILD_DANDY_DISCOVERY
		else:
			result["quality"] = 2
			result["tip_mult"] = 1.40
			result["reaction"] = WHISKEY_WILD_REACTION
			result["discovered"] = WHISKEY_WILD_DISCOVERY
		stats_changed.emit()
		return result
	var traits: Array = ing.get("traits", [])
	var likes: String = String(arch.get("likes", ""))
	var hates: String = String(arch.get("hates", ""))
	if traits.has(hates):
		result["quality"] = 0
		result["tip_mult"] = 0.5
		result["reaction"] = String(arch.get("hate_line", ""))
		_discover_ingredient_trait(ingredient_id, hates)
		_discover_archetype_note(arch_key, "hates", ingredient_id)
		result["discovered"] = _discovery_line(hates, arch)
	elif traits.has(likes):
		result["quality"] = 2
		result["tip_mult"] = float(ing.get("tip_mult", 1.0))
		result["reaction"] = String(arch.get("like_line", ""))
		_discover_ingredient_trait(ingredient_id, likes)
		_discover_archetype_note(arch_key, "likes", ingredient_id)
		result["discovered"] = _discovery_line(likes, arch)
	stats_changed.emit()
	return result

# ==================== ПАРТИИ АЛКОГОЛЯ ====================

## Приход партии: вылазка SUPPLY, закупка склада или награда контракта.
func add_alcohol_stock(tier_id: String, amount: int) -> void:
	if not alcohol_stocks.has(tier_id) or amount <= 0:
		return
	alcohol_stocks[tier_id] = clampi(int(alcohol_stocks[tier_id]) + amount, 0, MAX_SUPPLY)
	_sync_active_alcohol_tier()
	stats_changed.emit()


## Расход активного тира: заказы гостей и фоновый поток тратят лучшую партию первой.
func consume_active_alcohol(amount: int) -> void:
	if amount <= 0:
		return
	_sync_active_alcohol_tier()
	var cur_tier: String = alcohol_tier
	alcohol_stocks[cur_tier] = maxi(0, int(alcohol_stocks[cur_tier]) - amount)
	_sync_active_alcohol_tier()
	stats_changed.emit()

# ==================== ДНЕВНАЯ ЭКОНОМИКА ====================

## Ручное обслуживание гостей и чаевые: заказ у стойки.
func add_bar_active_income(amount: int) -> void:
	if amount <= 0:
		return
	day_bar_active_earned += amount
	add_money(amount)


## Фоновый поток салуна: гости тратят деньги, пока герой занят другим.
func add_bar_passive_income(amount: int) -> void:
	if amount <= 0:
		return
	day_bar_passive_earned += amount
	add_money(amount)


## Чаевые за пианино и ставки в дартс.
func add_minigame_income(amount: int) -> void:
	if amount <= 0:
		return
	day_minigame_earned += amount
	add_money(amount)


## Лут с бандитов и награды квестов: отдельный источник в сводке дня.
func add_loot_or_quest_money(amount: int) -> void:
	if amount <= 0:
		return
	day_loot_earned += amount
	add_money(amount)


## Сыграна ли мини-игра сегодня: пианино и дартс платят один раз в сутки.
func has_played_minigame_today(minigame_id: String) -> bool:
	return bool(daily_minigames_done.get(minigame_id, false))


## Фиксирует мини-игру дня: бонус к атмосфере, потоку и чаевые одной сделкой.
func complete_daily_minigame(
	minigame_id: String,
	mood_add: int,
	flow_mult_add: float,
	cash_reward: int
) -> void:
	daily_minigames_done[minigame_id] = true
	daily_mood_bonus += maxi(0, mood_add)
	daily_flow_mult = clampf(daily_flow_mult + maxf(0.0, flow_mult_add), 1.0, 2.0)
	if cash_reward > 0:
		add_minigame_income(cash_reward)
	else:
		stats_changed.emit()


## Лежит ли точка в зале салуна: уличная утварь не требует ремонта.
func is_inside_saloon_interior(world_pos: Vector2, scene_node: Node) -> bool:
	return scene_node != null and scene_node.name == "World" and SALOON_INTERIOR_RECT.has_point(world_pos)


## Учитывает разрушение в салуне: счёт утреннего ремонта и счётчики для сводки.
func register_saloon_damage(cost: int, is_prop: bool) -> void:
	if cost <= 0:
		return
	day_repair_cost += cost
	if is_prop:
		day_broken_props += 1
	else:
		day_damaged_covers += 1
	stats_changed.emit()

# ==================== ШВАБРА И КРОВЬ ====================

## Берёт или ставит швабру: сигнал переключает анимацию героя и поведение оружия.
func set_mop_equipped(equipped: bool) -> void:
	if has_mop_equipped == equipped:
		return
	has_mop_equipped = equipped
	mop_state_changed.emit(has_mop_equipped)
	stats_changed.emit()


## Учёт лужи крови в зале: лужа появилась (+1) или вымыта (-1).
func register_saloon_blood(delta_count: int) -> void:
	day_uncleaned_blood = maxi(0, day_uncleaned_blood + delta_count)
	stats_changed.emit()


## Фоновая выручка салуна за прожитые минуты: работает в часы 10:00..21:59.
func process_saloon_passive_minutes(delta_minutes: float) -> void:
	if delta_minutes <= 0.0:
		return
	if time_minutes < 600.0 or time_minutes >= 1320.0:
		return
	_passive_min_accum += delta_minutes
	while _passive_min_accum >= 30.0:
		_passive_min_accum -= 30.0
		if alcohol_supply >= 4:
			consume_active_alcohol(4)
			var food_bonus: int = 0
			if provisions_supply >= 2:
				provisions_supply = maxi(0, provisions_supply - 2)
				food_bonus = 2
			var raw_earn: float = (
				(float(get_drink_base_price()) * 0.65 + float(food_bonus))
				* get_saloon_income_mult()
			)
			var earn: int = maxi(2, int(round(raw_earn)))
			add_bar_passive_income(earn)
		else:
			# Пустой склад в рабочие часы гонит гостей: атмосфера падает.
			add_atmosphere(-1)

# ==================== ЗАПАС ПАТРОНОВ ====================

## Текущий резерв патронов указанного типа ("revolver" / "rifle").
func get_reserve(ammo_type: String) -> int:
	return int(ammo_reserve.get(ammo_type, 0))


## Забирает один патрон из резерва. Возвращает false, если патронов нет.
func take_reserve_round(ammo_type: String) -> bool:
	if not ammo_reserve.has(ammo_type):
		return false
	var count: int = int(ammo_reserve[ammo_type])
	if count <= 0:
		return false
	ammo_reserve[ammo_type] = count - 1
	stats_changed.emit()
	return true


## Добавляет патроны в резерв (только для существующего типа боеприпаса).
func add_reserve_rounds(ammo_type: String, amount: int) -> void:
	if amount <= 0:
		return
	if not ammo_reserve.has(ammo_type):
		return
	ammo_reserve[ammo_type] = int(ammo_reserve[ammo_type]) + amount
	stats_changed.emit()

# ==================== СПЕЦПАТРОНЫ И ЛЮБОЙ ТИП ПАТРОНА ====================

## Живой патрон в каморе: обычный, бронебойный, зажигательный или старый "live" из сейва.
func is_live_chamber(value: String) -> bool:
	if value == AMMO_KIND_STANDARD or value == AMMO_KIND_AP or value == AMMO_KIND_INCENDIARY:
		return true
	return value == "live"


## Остаток патронов любого типа: обычные живут в ammo_reserve, спецпатроны — отдельно.
func get_ammo_count(ammo_type: String, ammo_kind: String = AMMO_KIND_STANDARD) -> int:
	if ammo_kind == AMMO_KIND_STANDARD:
		return get_reserve(ammo_type)
	if not _is_special_kind(ammo_kind):
		return 0
	return _special_count(ammo_type, ammo_kind)


## Весь резерв типа оружия: обычные патроны плюс оба спецпатрона.
func get_total_reserve(ammo_type: String) -> int:
	var total: int = get_reserve(ammo_type)
	for kind: String in AMMO_KINDS:
		if not _is_special_kind(kind):
			continue
		total += _special_count(ammo_type, kind)
	return total


## Есть ли у типа оружия спецпатроны: от этого зависит видимость панели выбора.
func has_any_special_ammo(ammo_type: String) -> bool:
	if _special_count(ammo_type, AMMO_KIND_AP) > 0:
		return true
	return _special_count(ammo_type, AMMO_KIND_INCENDIARY) > 0


## Списывает один патрон указанного типа. Обычные идут через привычный ammo_reserve.
func take_ammo_round(ammo_type: String, ammo_kind: String = AMMO_KIND_STANDARD) -> bool:
	if ammo_kind == AMMO_KIND_STANDARD:
		return take_reserve_round(ammo_type)
	if not _is_special_kind(ammo_kind):
		return false
	if _special_count(ammo_type, ammo_kind) <= 0:
		return false
	var kinds: Dictionary = special_ammo_reserve[ammo_type]
	kinds[ammo_kind] = int(kinds[ammo_kind]) - 1
	stats_changed.emit()
	return true


## Возвращает патроны в резерв: выемка из ствола, награда контракта или покупка.
func add_ammo_rounds(
	ammo_type: String,
	amount: int,
	ammo_kind: String = AMMO_KIND_STANDARD
) -> void:
	if amount <= 0:
		return
	if ammo_kind == AMMO_KIND_STANDARD:
		add_reserve_rounds(ammo_type, amount)
		return
	if not _is_special_kind(ammo_kind) or not special_ammo_reserve.has(ammo_type):
		return
	var kinds: Dictionary = special_ammo_reserve[ammo_type]
	kinds[ammo_kind] = maxi(0, int(kinds.get(ammo_kind, 0)) + amount)
	stats_changed.emit()

# ==================== СОСТОЯНИЕ ОРУЖИЯ ====================

## Паспорт оружия по id; неизвестный id откатывается на кулаки.
func get_weapon_definition(weapon_id: String) -> Dictionary:
	if not WEAPONS.has(weapon_id):
		return WEAPONS["fists"]
	return WEAPONS[weapon_id]


## Создаёт состояние оружия: каморы барабана, счётчики и флаги взвода.
## Каморки заполняются обычными патронами; оружие ближнего боя (capacity 0) — пустой массив.
func create_weapon_state(weapon_id: String) -> Dictionary:
	var weapon_def: Dictionary = get_weapon_definition(weapon_id)
	var chambers: Array[String] = []
	var capacity: int = int(weapon_def.get("capacity", 0))
	for _i in range(capacity):
		chambers.append(AMMO_KIND_STANDARD)
	return {
		"id": weapon_id,
		"chambers": chambers,
		"ammo": capacity,
		"spent": 0,
		"cocked": true,
		"cylinder_open": false,
		"cylinder_idx": 0,
		"chamber_spent": false,
	}


## Пересчитывает ammo/spent из камор барабана и трубы (sim.js: syncChamberCounts).
func sync_weapon_counts(weapon_state: Dictionary) -> void:
	var chambers: Array = weapon_state.get("chambers", [])
	var live: int = 0
	var spent: int = 0
	for chamber in chambers:
		var value: String = str(chamber)
		if is_live_chamber(value):
			live += 1
		elif value == "spent":
			spent += 1
	weapon_state["ammo"] = live
	weapon_state["spent"] = spent

# ==================== ФЛАГИ МИРА ====================

## Текущее значение флага мира; неизвестный флаг считается выключенным.
func has_flag(flag_name: String) -> bool:
	return bool(world_flags.get(flag_name, false))


## Переключает флаг и оповещает мир: пианино, дартс и NPC реагируют без опроса.
func set_flag(flag_name: String, value: bool) -> void:
	var current: bool = bool(world_flags.get(flag_name, false))
	if current == value:
		return
	world_flags[flag_name] = value
	flag_changed.emit(flag_name, value)
	stats_changed.emit()

# ==================== КВЕСТЫ И МОДАЛЬНЫЙ БЛОК ====================

## Убитый бандит: счётчик дня для вечерней сводки.
func register_bandit_kill() -> void:
	day_kills += 1
	stats_changed.emit()


## Текущая стадия квеста; неизвестный квест считается невзятым.
func get_quest_stage(quest_id: String) -> int:
	return int(quests.get(quest_id, QUEST_STAGE_NOT_TAKEN))


## Ставит стадию квеста и оповещает квестодателя, HUD и салун.
func set_quest_stage(quest_id: String, stage: int) -> void:
	if quest_id.is_empty():
		return
	quests[quest_id] = stage
	quest_updated.emit(quest_id, stage)
	# Основной сюжет живёт в общем реестре: журнал и HUD читают его как обычную ветку.
	if quest_id == QUEST_ID_PIANO_CAMP:
		_sync_main_quest_entry(stage)
	# Заказ Оружейника — такая же ветка реестра: отдельный слот и строка цели HUD.
	elif quest_id == QUEST_ID_GUNSMITH:
		_sync_gunsmith_quest_entry(stage)
	stats_changed.emit()

# ==================== РЕЕСТР КВЕСТОВ ====================

## Занята ли ветка: слот квестов один на ветку, новый контракт берётся только в пустой.
func has_active_branch(branch: int) -> bool:
	var quest: Dictionary = active_quests.get(branch, {})
	return not quest.is_empty()


## Активный квест ветки; пустой словарь — слот свободен.
func get_active_quest(branch: int) -> Dictionary:
	return active_quests.get(branch, {})


## Принимает контракт: копия данных кладётся в свой слот и сразу берётся на отслеживание.
func accept_quest(quest_data: Dictionary) -> void:
	var branch: int = int(quest_data.get("branch", QuestBranch.BOUNTY))
	active_quests[branch] = quest_data.duplicate(true)
	tracked_quest_id = String(quest_data.get("id", ""))
	quest_journal_changed.emit()
	stats_changed.emit()


## Цель ветки устранена: квест ждёт сдачи у квестодателя или на доске объявлений.
func mark_branch_ready_to_turn_in(branch: int) -> void:
	var quest: Dictionary = active_quests.get(branch, {})
	if quest.is_empty() or int(quest.get("stage", 0)) != 1:
		return
	quest["stage"] = 2
	active_quests[branch] = quest
	quest_journal_changed.emit()
	stats_changed.emit()


## Сдача квеста: награды выдаются одной сделкой, слот освобождается, копия возвращается.
func claim_branch_reward(branch: int) -> Dictionary:
	var quest: Dictionary = active_quests.get(branch, {})
	if quest.is_empty() or int(quest.get("stage", 0)) != 2:
		return {}
	var cash: int = int(quest.get("reward_money", 0))
	var atmo: int = int(quest.get("reward_atmo", 0))
	var r_tier: String = String(quest.get("reward_tier", ""))
	var r_alc: int = int(quest.get("reward_alcohol", 0))
	var r_prov: int = int(quest.get("reward_provisions", 0))
	if cash > 0:
		add_loot_or_quest_money(cash)
	if atmo > 0:
		add_atmosphere(atmo)
	if not r_tier.is_empty() and r_alc > 0:
		add_alcohol_stock(r_tier, r_alc)
	if r_prov > 0:
		provisions_supply = clampi(provisions_supply + r_prov, 0, MAX_SUPPLY)
	if branch == QuestBranch.SUPPLY:
		completed_supply_count += 1
	elif branch == QuestBranch.BOUNTY:
		completed_bounty_count += 1
	var finished: Dictionary = quest.duplicate(true)
	active_quests[branch] = {}
	if tracked_quest_id == String(finished.get("id", "")):
		tracked_quest_id = _find_first_active_quest_id()
	quest_journal_changed.emit()
	stats_changed.emit()
	return finished


## Переключает строку цели HUD: журнал не заводит собственного состояния отслеживания.
func set_tracked_quest(q_id: String) -> void:
	tracked_quest_id = q_id
	quest_journal_changed.emit()
	stats_changed.emit()


## Квест для HUD: отслеживаемый, иначе первый живой слот реестра.
func get_tracked_quest() -> Dictionary:
	for branch: int in [QuestBranch.MAIN, QuestBranch.SUPPLY, QuestBranch.BOUNTY, QuestBranch.GUNSMITH]:
		var quest: Dictionary = active_quests.get(branch, {})
		if not quest.is_empty() and String(quest.get("id", "")) == tracked_quest_id:
			return quest
	for branch: int in [QuestBranch.MAIN, QuestBranch.SUPPLY, QuestBranch.BOUNTY, QuestBranch.GUNSMITH]:
		var quest: Dictionary = active_quests.get(branch, {})
		if not quest.is_empty():
			tracked_quest_id = String(quest.get("id", ""))
			return quest
	return {}


## Есть ли контракт в лагерь бандитов: от него открывается восточная дорога.
func has_active_camp_contract() -> bool:
	for branch: int in [QuestBranch.MAIN, QuestBranch.SUPPLY, QuestBranch.BOUNTY, QuestBranch.GUNSMITH]:
		var quest: Dictionary = active_quests.get(branch, {})
		if quest.is_empty():
			continue
		if int(quest.get("stage", 0)) != 1:
			continue
		if String(quest.get("location_mode", "")) == "camp":
			return true
	return false


## Повторяемый контракт BOUNTY: цель и место чередуются, чтобы охота не приедалась.
func create_bounty_offer(source_tag: String) -> Dictionary:
	var idx: int = _bounty_serial
	_bounty_serial += 1
	var names: Array[String] = ["Красноглазый Билл", "Джек Косой", "Хромой Хэнк", "Сэмми Бритва", "Бешеный Пит"]
	var target: String = names[idx % names.size()]
	var is_outskirts: bool = (idx % 2 == 1)
	var loc_mode: String = "outskirts" if is_outskirts else "camp"
	var place_txt: String = "на восточной окраине города" if is_outskirts else "в каньоне за восточной дорогой"
	return {
		"id": "bounty_%d" % idx,
		"branch": QuestBranch.BOUNTY,
		"title": "Охота за головой: %s" % target,
		"desc": "Разыскать и устранить %s (%s), затем забрать награду на доске объявлений." % [target, place_txt],
		"location_mode": loc_mode,
		"target_name": target,
		"stage": 1,
		"reward_money": 24 if is_outskirts else 34,
		"reward_atmo": 5 if is_outskirts else 8,
		"reward_tier": "",
		"reward_alcohol": 0,
		"reward_provisions": 0,
		"source": source_tag,
	}


## Предложения SUPPLY выдаёт живой поставщик в салуне: у доски объявлений остаётся только охота.
func get_available_supply_offers() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	list.append({
		"id": "supply_moonshine",
		"branch": QuestBranch.SUPPLY,
		"title": "Поставка: Перехват самогона",
		"desc": "Отбить партию крепкого самогона у перегонщиков в каньоне (лагерь на востоке) и вернуться к поставщику в салун.",
		"location_mode": "camp",
		"target_name": "Охрана самогонщиков",
		"stage": 1,
		"reward_money": 12,
		"reward_atmo": 6,
		"reward_tier": "moonshine",
		"reward_alcohol": 65,
		"reward_provisions": 20,
		"source": "supplier",
	})
	list.append({
		"id": "supply_provisions",
		"branch": QuestBranch.SUPPLY,
		"title": "Поставка: Обоз с провизией",
		"desc": "Захватить у бандитов в каньоне повозку с припасами для кухни салуна и доложить поставщику.",
		"location_mode": "camp",
		"target_name": "Охрана обоза припасов",
		"stage": 1,
		"reward_money": 10,
		"reward_atmo": 5,
		"reward_tier": "",
		"reward_alcohol": 0,
		"reward_provisions": 65,
		"source": "supplier",
	})
	# Виски открывается опытом: первая закрытая поставка или уже нашумевший салун.
	if completed_supply_count >= 1 or get_effective_atmosphere() >= 30:
		list.append({
			"id": "supply_whiskey",
			"branch": QuestBranch.SUPPLY,
			"title": "Поставка: Кентуккийский виски",
			"desc": "Отбить в каньоне ящики выдержанного виски — высшего пойла для салуна, и вернуться к поставщику.",
			"location_mode": "camp",
			"target_name": "Налётчики на обоз виски",
			"stage": 1,
			"reward_money": 20,
			"reward_atmo": 10,
			"reward_tier": "whiskey",
			"reward_alcohol": 55,
			"reward_provisions": 25,
			"source": "supplier",
		})
	return list


## Модальный блок UI: пока окно открыто, герой и оружие замирают, курсор виден.
func set_modal_open(is_open: bool) -> void:
	# Открытое окно не должно оставить мир замедленным: замедление гасится сразу.
	if is_open:
		stop_slowmo()
	ui_modal_open = is_open
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if is_open else Input.MOUSE_MODE_HIDDEN)
	modal_state_changed.emit(is_open)

# ==================== МАСШТАБ ИНТЕРФЕЙСА ====================

## Ставит масштаб HUD: значение зажимается в пределы и выравнивается по шагу слайдера.
## Сигнал ui_scale_changed получают CombatHUD и оверлей перезарядки — они пересчитывают геометрию.
func set_ui_scale(value: float) -> void:
	var clamped: float = clampf(
		snappedf(clampf(value, UI_SCALE_MIN, UI_SCALE_MAX), UI_SCALE_STEP),
		UI_SCALE_MIN,
		UI_SCALE_MAX
	)
	if is_equal_approx(ui_scale, clamped):
		return
	ui_scale = clamped
	ui_scale_changed.emit(ui_scale)
	stats_changed.emit()


## Переход между сценами через затемнение: герой появляется у Marker2D spawn_name.
func travel_to_scene(scene_path: String, spawn_name: String = "") -> void:
	if _is_transitioning or scene_path.is_empty():
		return
	_is_transitioning = true
	# Пауза из меню [Esc] не должна переехать в новую сцену: мир стартует живым.
	get_tree().paused = false
	# Слоу-мо живёт в пределах стычки: новая сцена начинается с обычного хода времени.
	stop_slowmo()
	set_modal_open(false)
	# Швабра и кровь живут в пределах сцены: на новом месте пол чистый.
	set_mop_equipped(false)
	day_uncleaned_blood = 0
	pending_spawn_name = spawn_name
	# Возвращение с вылазки съедает час игрового времени: салун работает без героя.
	if scene_path.ends_with("World.tscn") and _is_returning_from_field_trip():
		time_minutes = minf(1380.0, time_minutes + 60.0)
		process_saloon_passive_minutes(60.0)
	if _fade_rect == null:
		_is_transitioning = false
		return

	var fade_in: Tween = create_tween()
	fade_in.tween_property(_fade_rect, "color:a", 1.0, FADE_TIME)
	await fade_in.finished
	# Налёт живёт в пределах сцены: на новом месте тревога не должна висеть с порога.
	saloon_incident_active = false
	get_tree().change_scene_to_file(scene_path)
	# Кадр на построение новой сцены: занавес должен открываться уже поверх неё.
	await get_tree().process_frame

	var fade_out: Tween = create_tween()
	fade_out.tween_property(_fade_rect, "color:a", 0.0, FADE_TIME)
	await fade_out.finished
	_is_transitioning = false

# ==================== СУТКИ И ПРИПАСЫ ====================

## Новый день: утренние 08:00, ремонт салуна, подвоз припасов по тиру и сигнал дня.
func advance_day() -> void:
	day += 1
	time_minutes = DAY_START_MINUTES
	# Утро снимает ночную тревогу: налётчики к рассвету уже разошлись.
	saloon_incident_active = false
	# Ремонт списывается до сброса счётчиков: разбитое за день оплачивается этим утром.
	if day_repair_cost > 0:
		if money >= day_repair_cost:
			money -= day_repair_cost
			day_spent += day_repair_cost
		else:
			day_spent += money
			money = 0
			atmosphere = clampi(atmosphere - 3, ATMOSPHERE_MIN, ATMOSPHERE_MAX)
	# Кровь на полу утром бьёт по атмосфере зала: гости не сядут за залитый стол.
	if day_uncleaned_blood > 0:
		var penalty: int = mini(12, day_uncleaned_blood * 2)
		atmosphere = clampi(atmosphere - penalty, ATMOSPHERE_MIN, ATMOSPHERE_MAX)
	var alcohol_gain: int = int(ALCOHOL_RESTORE.get(alcohol_tier, ALCOHOL_RESTORE_FALLBACK))
	# Подвоз идёт в партию активного тира: alcohol_supply теперь считается от партий.
	add_alcohol_stock(alcohol_tier, alcohol_gain)
	provisions_supply = mini(MAX_SUPPLY, provisions_supply + PROVISIONS_RESTORE)
	# Защита от софтлока: с пустым складом и пустым кошельком салун не поднять до вечера.
	if (
		int(alcohol_stocks["farm"]) < 12
		and int(alcohol_stocks["moonshine"]) == 0
		and int(alcohol_stocks["whiskey"]) == 0
		and money < 14
	):
		add_alcohol_stock("farm", 18)
	# Сводка дня начинается с чистого листа: итоги прошлых суток уже показаны.
	day_earned = 0
	day_spent = 0
	day_kills = 0
	day_bar_active_earned = 0
	day_bar_passive_earned = 0
	day_minigame_earned = 0
	day_loot_earned = 0
	day_repair_cost = 0
	day_broken_props = 0
	day_damaged_covers = 0
	# Невытертые лужи остаются на полу: считаем их заново, чтобы кровь не пропадала даром.
	day_uncleaned_blood = get_tree().get_nodes_in_group(BLOOD_PUDDLE_GROUP).size()
	set_mop_equipped(false)
	# Новый день возвращает замедление в строй: отдых в салуне восстанавливает рывки.
	stop_slowmo()
	slowmo_charges = slowmo_max_charges
	slowmo_cooldown_left = 0.0
	slowmo_next_cd_mult = 1.0
	daily_mood_bonus = 0
	daily_flow_mult = 1.0
	daily_minigames_done.clear()
	_passive_min_accum = 0.0
	player_hp = 100
	day_advanced.emit(day)
	stats_changed.emit()

# ==================== СОХРАНЕНИЕ ====================

## Снимок мира под user://save_slot_1.json: сутки, запасы, деньги, патроны и флаги.
func build_save_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"day": day,
		"time_minutes": time_minutes,
		"atmosphere": atmosphere,
		"alcohol_tier": alcohol_tier,
		"alcohol_supply": alcohol_supply,
		"provisions_supply": provisions_supply,
		"money": money,
		"ammo_reserve": ammo_reserve.duplicate(true),
		"special_ammo_reserve": special_ammo_reserve.duplicate(true),
		"world_flags": world_flags.duplicate(true),
		"is_night": is_night,
		"ui_scale": ui_scale,
		"slowmo_unlocked": slowmo_unlocked,
		"slowmo_max_charges": slowmo_max_charges,
		"slowmo_duration": slowmo_duration,
		"slowmo_world_scale": slowmo_world_scale,
		"slowmo_player_scale": slowmo_player_scale,
		"slowmo_handling_mult": slowmo_handling_mult,
		"carried_bottle_tier": carried_bottle_tier,
		"unlocked_weapons": unlocked_weapons.duplicate(true),
		"ingredient_stocks": ingredient_stocks.duplicate(true),
		"whiskey_notes_ingredients": whiskey_notes_ingredients.duplicate(true),
		"whiskey_notes_archetypes": whiskey_notes_archetypes.duplicate(true),
	}


## Применяет снимок к миру: каждое поле проверяется по типу, битый сейв не ломает игру.
func apply_save_data(data: Dictionary) -> void:
	if data.is_empty():
		return
	day = maxi(1, int(data.get("day", day)))
	time_minutes = clampf(float(data.get("time_minutes", time_minutes)), 0.0, MINUTES_PER_DAY - 1.0)
	atmosphere = clampi(int(data.get("atmosphere", atmosphere)), ATMOSPHERE_MIN, ATMOSPHERE_MAX)
	var tier_value: Variant = data.get("alcohol_tier", alcohol_tier)
	if tier_value is String and ALCOHOL_TIERS.has(tier_value):
		alcohol_tier = str(tier_value)
	alcohol_supply = clampi(int(data.get("alcohol_supply", alcohol_supply)), 0, MAX_SUPPLY)
	provisions_supply = clampi(int(data.get("provisions_supply", provisions_supply)), 0, MAX_SUPPLY)
	money = maxi(0, int(data.get("money", money)))
	_apply_saved_ammo(data.get("ammo_reserve", null))
	_apply_saved_special_ammo(data.get("special_ammo_reserve", null))
	_apply_saved_flags(data.get("world_flags", null))
	is_night = bool(data.get("is_night", is_night))
	_apply_saved_ui_scale(data.get("ui_scale", null))
	_apply_saved_slowmo(data)
	_apply_saved_ingredient_stocks(data.get("ingredient_stocks", null))
	_apply_saved_ingredient_notes(data.get("whiskey_notes_ingredients", null))
	_apply_saved_archetype_notes(data.get("whiskey_notes_archetypes", null))
	stats_changed.emit()


## Пишет снимок мира в слот user://save_slot_1.json.
func save_to_slot() -> bool:
	var file: FileAccess = FileAccess.open(SAVE_SLOT_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(build_save_data(), "\t"))
	file.close()
	return true


## Читает слот и применяет его; отсутствие или порча файла — это false, а не падение.
func load_from_slot() -> bool:
	if not FileAccess.file_exists(SAVE_SLOT_PATH):
		return false
	var file: FileAccess = FileAccess.open(SAVE_SLOT_PATH, FileAccess.READ)
	if file == null:
		return false
	var raw: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return false
	apply_save_data(parsed)
	return true

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Возврат из лагеря бандитов: герой уходил из World, значит салун работал без него.
func _is_returning_from_field_trip() -> bool:
	if not is_inside_tree():
		return false
	var scene: Node = get_tree().current_scene
	return scene != null and scene.name != "World"


## Витрина склада: активен лучший тир с запасом, процент — остаток именно этой партии.
func _sync_active_alcohol_tier() -> void:
	var chosen_tier: String = "farm"
	if int(alcohol_stocks.get("whiskey", 0)) > 0:
		chosen_tier = "whiskey"
	elif int(alcohol_stocks.get("moonshine", 0)) > 0:
		chosen_tier = "moonshine"
	alcohol_tier = chosen_tier
	alcohol_supply = clampi(int(alcohol_stocks.get(chosen_tier, 0)), 0, MAX_SUPPLY)


## Слот MAIN повторяет стадию квеста пианиста: журнал не хранит второго источника истины.
func _sync_main_quest_entry(stage: int) -> void:
	if stage == QUEST_STAGE_ACTIVE or stage == QUEST_STAGE_CLEARED:
		var desc: String = "Зачистить лагерь бандитов на восточной дороге и вернуться к пианисту."
		if stage == QUEST_STAGE_CLEARED:
			desc = "Лагерь зачищен! Вернитесь к пианисту Эли за наградой."
		active_quests[QuestBranch.MAIN] = {
			"id": QUEST_ID_PIANO_CAMP,
			"branch": QuestBranch.MAIN,
			"title": "Запчасти для пианино",
			"desc": desc,
			"location_mode": "camp",
			"target_name": "Лагерь бандитов",
			"stage": stage,
			"reward_money": PIANO_QUEST_REWARD_MONEY,
			"reward_atmo": PIANO_QUEST_REWARD_ATMO,
			"reward_tier": "",
			"reward_alcohol": 0,
			"reward_provisions": 0,
			"source": "pianist",
		}
		tracked_quest_id = QUEST_ID_PIANO_CAMP
	elif stage == QUEST_STAGE_DONE:
		active_quests[QuestBranch.MAIN] = {}
		if tracked_quest_id == QUEST_ID_PIANO_CAMP:
			tracked_quest_id = _find_first_active_quest_id()
	quest_journal_changed.emit()


## Слот GUNSMITH повторяет стадию заказа Оружейника: отдельная ветка журнала без
## второго источника истины. Цель — тот же лагерь бандитов на восточной дороге.
func _sync_gunsmith_quest_entry(stage: int) -> void:
	if stage == QUEST_STAGE_ACTIVE or stage == QUEST_STAGE_CLEARED:
		var desc: String = "Отбить у бандитов в каньоне порох и чертежи и вернуться к оружейнику."
		if stage == QUEST_STAGE_CLEARED:
			desc = "Порох и чертежи отбиты! Вернитесь к оружейнику в салун за наградой."
		active_quests[QuestBranch.GUNSMITH] = {
			"id": QUEST_ID_GUNSMITH,
			"branch": QuestBranch.GUNSMITH,
			"title": "Порох для оружейника",
			"desc": desc,
			"location_mode": "camp",
			"target_name": "Лагерь бандитов",
			"stage": stage,
			"reward_money": GUNSMITH_QUEST_REWARD_MONEY,
			"reward_atmo": 0,
			"reward_tier": "",
			"reward_alcohol": 0,
			"reward_provisions": 0,
			"source": "gunsmith",
		}
		tracked_quest_id = QUEST_ID_GUNSMITH
	elif stage == QUEST_STAGE_DONE:
		active_quests[QuestBranch.GUNSMITH] = {}
		if tracked_quest_id == QUEST_ID_GUNSMITH:
			tracked_quest_id = _find_first_active_quest_id()
	quest_journal_changed.emit()


## Первый живой слот реестра: на него переключается HUD, когда отслеживаемый квест закрыт.
func _find_first_active_quest_id() -> String:
	for branch: int in [QuestBranch.MAIN, QuestBranch.SUPPLY, QuestBranch.BOUNTY, QuestBranch.GUNSMITH]:
		var quest: Dictionary = active_quests.get(branch, {})
		if quest.is_empty():
			continue
		return String(quest.get("id", ""))
	return ""


## Резерв патронов из сейва: чужие ключи и отрицательные числа отбрасываются.
func _apply_saved_ammo(ammo_value: Variant) -> void:
	if not (ammo_value is Dictionary):
		return
	var saved: Dictionary = ammo_value
	for ammo_type in ammo_reserve.keys():
		if not saved.has(ammo_type):
			continue
		ammo_reserve[ammo_type] = maxi(0, int(saved[ammo_type]))


## Спецпатроны из сейва: тип оружия и тип патрона проверяются, битые ключи отбрасываются.
func _apply_saved_special_ammo(ammo_value: Variant) -> void:
	if not (ammo_value is Dictionary):
		return
	var saved: Dictionary = ammo_value
	for ammo_type in special_ammo_reserve.keys():
		if not saved.has(ammo_type):
			continue
		var saved_kinds: Variant = saved[ammo_type]
		if not (saved_kinds is Dictionary):
			continue
		var saved_dict: Dictionary = saved_kinds
		var kinds: Dictionary = special_ammo_reserve[ammo_type]
		for kind in kinds.keys():
			if not saved_dict.has(kind):
				continue
			kinds[kind] = maxi(0, int(saved_dict[kind]))


## Спецпатрон — любой тип, кроме обычного: панель выбора и резерв считают только их.
func _is_special_kind(ammo_kind: String) -> bool:
	return ammo_kind == AMMO_KIND_AP or ammo_kind == AMMO_KIND_INCENDIARY


## Остаток спецпатронов конкретного типа оружия; неизвестные ключи дают 0.
func _special_count(ammo_type: String, ammo_kind: String) -> int:
	if not special_ammo_reserve.has(ammo_type):
		return 0
	var kinds: Dictionary = special_ammo_reserve[ammo_type]
	return maxi(0, int(kinds.get(ammo_kind, 0)))


## Флаги из сейва: меняются только известные миру ключи, каждое изменение озвучивается.
func _apply_saved_flags(flags_value: Variant) -> void:
	if not (flags_value is Dictionary):
		return
	var saved: Dictionary = flags_value
	for flag_name in world_flags.keys():
		if not saved.has(flag_name):
			continue
		var value: bool = bool(saved[flag_name])
		if bool(world_flags[flag_name]) == value:
			continue
		world_flags[flag_name] = value
		flag_changed.emit(str(flag_name), value)


## Масштаб интерфейса из сейва: нечисловое или битое значение оставляет текущий масштаб.
func _apply_saved_ui_scale(scale_value: Variant) -> void:
	if not (scale_value is float or scale_value is int):
		return
	set_ui_scale(float(scale_value))


## Числовое поле сейва: строка или мусор оставляют текущее значение нетронутым.
func _saved_float(data: Dictionary, key: String, fallback: float) -> float:
	var value: Variant = data.get(key, null)
	if value is float or value is int:
		return float(value)
	return fallback


## Замедление и прогрессия из сейва: каждое поле проверяется по типу, битые данные
## оставляют текущее состояние. Активное замедление в сейв не попадает — мир грузится живым.
func _apply_saved_slowmo(data: Dictionary) -> void:
	slowmo_unlocked = bool(data.get("slowmo_unlocked", slowmo_unlocked))
	slowmo_max_charges = maxi(1, int(data.get("slowmo_max_charges", slowmo_max_charges)))
	slowmo_duration = maxf(0.5, float(data.get("slowmo_duration", slowmo_duration)))
	# Тюнинг ползунков проверяется по диапазонам: битый сейв не сделает мир замершим.
	slowmo_world_scale = clampf(
		_saved_float(data, "slowmo_world_scale", slowmo_world_scale),
		SLOWMO_WORLD_SCALE_MIN,
		SLOWMO_WORLD_SCALE_MAX
	)
	slowmo_player_scale = clampf(
		_saved_float(data, "slowmo_player_scale", slowmo_player_scale),
		0.10,
		1.50
	)
	slowmo_handling_mult = clampf(
		_saved_float(data, "slowmo_handling_mult", slowmo_handling_mult),
		0.10,
		1.0
	)
	slowmo_charges = clampi(slowmo_charges, 0, slowmo_max_charges)
	var bottle_value: Variant = data.get("carried_bottle_tier", carried_bottle_tier)
	if bottle_value is String:
		var bottle_tier: String = str(bottle_value)
		if bottle_tier.is_empty() or ALCOHOL_TIERS.has(bottle_tier):
			carried_bottle_tier = bottle_tier
	_apply_saved_unlocked_weapons(data.get("unlocked_weapons", null))


## Открытые стволы из сейва: меняются только известные реестру ключи, кулаки не трогаются.
func _apply_saved_unlocked_weapons(weapons_value: Variant) -> void:
	if not (weapons_value is Dictionary):
		return
	var saved: Dictionary = weapons_value
	for weapon_id: String in unlocked_weapons.keys():
		if not saved.has(weapon_id):
			continue
		unlocked_weapons[weapon_id] = bool(saved[weapon_id])


## Запас ингредиентов из сейва: только ключи реестра, отрицательные значения отбрасываются.
func _apply_saved_ingredient_stocks(stocks_value: Variant) -> void:
	if not (stocks_value is Dictionary):
		return
	var saved: Dictionary = stocks_value
	for ingredient_id: String in WHISKEY_INGREDIENT_ORDER:
		if not saved.has(ingredient_id):
			continue
		ingredient_stocks[ingredient_id] = maxi(0, int(saved[ingredient_id]))


## Блокнот по ингредиентам из сейва: чужие свойства и мусор не попадают в подсказки.
func _apply_saved_ingredient_notes(notes_value: Variant) -> void:
	if not (notes_value is Dictionary):
		return
	var saved: Dictionary = notes_value
	for ingredient_id: String in WHISKEY_INGREDIENT_ORDER:
		var raw: Variant = saved.get(ingredient_id, null)
		if not (raw is Array):
			continue
		var saved_traits: Array = raw
		var opened: Array[String] = []
		for entry in saved_traits:
			var trait_id: String = str(entry)
			if opened.has(trait_id) or not WHISKEY_TRAIT_LABELS.has(trait_id):
				continue
			opened.append(trait_id)
		if opened.is_empty():
			continue
		whiskey_notes_ingredients[ingredient_id] = opened


## Блокнот по гостям из сейва: значения проверяются по реестру ингредиентов.
func _apply_saved_archetype_notes(notes_value: Variant) -> void:
	if not (notes_value is Dictionary):
		return
	var saved: Dictionary = notes_value
	for archetype_id: String in PATRON_ARCHETYPES.keys():
		var raw: Variant = saved.get(archetype_id, null)
		if not (raw is Dictionary):
			continue
		var saved_notes: Dictionary = raw
		var likes: String = _valid_ingredient_id(String(saved_notes.get("likes", "")))
		var hates: String = _valid_ingredient_id(String(saved_notes.get("hates", "")))
		if likes.is_empty() and hates.is_empty():
			continue
		whiskey_notes_archetypes[archetype_id] = { "likes": likes, "hates": hates }


## Идентификатор ингредиента из сейва: неизвестный ключ превращается в пустую строку.
func _valid_ingredient_id(ingredient_id: String) -> String:
	if WHISKEY_INGREDIENTS.has(ingredient_id):
		return ingredient_id
	return ""


## Итог «Чистого виски»: заказ без добавки не списывает запас и не открывает свойств.
func _plain_whiskey_result() -> Dictionary:
	return {
		"quality": 1,
		"tip_mult": 1.0,
		"drink_name": WHISKEY_PLAIN_DRINK_NAME,
		"reaction": WHISKEY_PLAIN_REACTION,
		"discovered": "",
	}


## Строка открытия для всплывашки: свойство плюс архетип гостя.
func _discovery_line(trait_id: String, arch: Dictionary) -> String:
	var trait_label: String = String(WHISKEY_TRAIT_LABELS.get(trait_id, trait_id))
	return "Открыто: %s — %s" % [trait_label, String(arch.get("name", ""))]


## Запоминает открытое свойство ингредиента: повторная подача его не дублирует.
func _discover_ingredient_trait(ingredient_id: String, trait_id: String) -> void:
	if ingredient_id.is_empty() or trait_id.is_empty():
		return
	var opened: Array[String] = get_ingredient_discovered_traits(ingredient_id)
	if opened.has(trait_id):
		return
	opened.append(trait_id)
	whiskey_notes_ingredients[ingredient_id] = opened


## Запоминает вкус гостя: ключ "likes" или "hates" хранит id угодившего ингредиента.
func _discover_archetype_note(archetype_id: String, note_kind: String, ingredient_id: String) -> void:
	if archetype_id.is_empty() or ingredient_id.is_empty():
		return
	if note_kind != "likes" and note_kind != "hates":
		return
	var notes: Dictionary = get_archetype_notes(archetype_id)
	notes[note_kind] = ingredient_id
	whiskey_notes_archetypes[archetype_id] = notes


## Занавес перехода живёт на слое выше HUD и не ловит мышь: клики идут в мир.
func _build_fade_layer() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "FadeLayer"
	_fade_layer.layer = FADE_LAYER_INDEX
	add_child(_fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeRect"
	_fade_rect.color = FADE_COLOR
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)


