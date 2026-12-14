class_name SaloonUiOverlay
extends CanvasLayer
## SaloonUiOverlay — единственный модальный блок игры: диалог квестодателя, склад-касса
## и сводка дня с концом суток. UI собирается кодом в цветах Global.PAL, поэтому сцене
## достаточно одного CanvasLayer без вложенных узлов и файлов тем.

# ==================== ПЕРЕЧИСЛЕНИЯ ====================
## Открытое окно: диалог, склад, сводка дня, доска, слух, журнал, мини-игра, поставщик,
## оружейник, настройка слоу-мо или меню паузы с настройками, которое останавливает мир.
enum ViewMode {
	NONE,
	QUEST,
	SHOP,
	SUMMARY,
	MINIGAME,
	NOTICE_BOARD,
	RUMOR,
	JOURNAL,
	SUPPLIER,
	PAUSE_MENU,
	GUNSMITH,
	DEBUG_TUNING,
	## Налив пива: физика пены, инерция струи и три диаметра посуды.
	BEER_POUR,
	## Авторский виски: портрет гостя, сетка добавок и живой блокнот бармена.
	WHISKEY_SERVE,
}

## Вид мини-игры тайминга: обслуживание гостя, пианино или дартс.
enum MinigameKind {
	NONE,
	SERVE_DRINK,
	SERVE_FOOD,
	PIANO,
	DARTS,
}

# ==================== КОНСТАНТЫ ====================
const GROUP_UI_OVERLAY: StringName = &"ui_overlay"
const GROUP_PLAYER: StringName = &"player"
const GROUP_VFX: StringName = &"vfx"
## Слой окна: выше боевого HUD, ниже занавеса перехода между сценами.
const LAYER_UI: int = 30
const KEY_CLOSE: Key = KEY_ESCAPE
## Клавиша журнала: работает и из мира, и из открытого журнала.
const KEY_JOURNAL: Key = KEY_J
## Квест пианиста и его стадии.
const QUEST_ID_PIANO: String = "quest_piano_camp"
const QUEST_STAGE_NOT_TAKEN: int = 0
const QUEST_STAGE_ACTIVE: int = 1
const QUEST_STAGE_CLEARED: int = 2
const QUEST_STAGE_DONE: int = 3
## Флаги мира, которые трогает диалог и склад.
const FLAG_CAMP_ROAD: String = "camp_road_unlocked"
const FLAG_HAS_PIANO: String = "has_piano"
const FLAG_HAS_DARTS: String = "has_darts"
## Цены и размеры партий склада: закупка окупается за пару заказов.
const PRICE_REVOLVER: int = 10
const PRICE_RIFLE: int = 14
const PRICE_ALCOHOL: int = 14
const PRICE_PROVISIONS: int = 11
const PRICE_HEAL: int = 10
const PRICE_DARTS: int = 35
const AMMO_BUNDLE: int = 6
const SUPPLY_BUNDLE: int = 35
## Порох в подарок за любую покупку патронов: порох — ингредиент авторского виски.
const GUNPOWDER_PER_AMMO_BUY: int = 2
const GUNPOWDER_FLOAT_TEXT: String = "+%d Порох (для виски)"
## Награда за квест пианиста: деньги, атмосфера зала и сама разблокировка.
const QUEST_REWARD: int = 45
const QUEST_ATMOSPHERE_BONUS: int = 12
## id мини-игр: по ним Global помнит, что сегодня уже сыграно.
const MINIGAME_ID_PIANO: String = "piano"
const MINIGAME_ID_DARTS: String = "darts"
## Габариты панели, отступы и кегли, px.
const PANEL_MIN_WIDTH: float = 520.0
const TEXT_WIDTH: float = 496.0
const PANEL_PADDING: int = 18
const COLUMN_SEPARATION: int = 10
const BORDER_WIDTH: int = 2
const CORNER_RADIUS: int = 6
const DIVIDER_HEIGHT: float = 2.0
const FONT_SIZE_TITLE: int = 20
const FONT_SIZE_BODY: int = 14
const FONT_SIZE_BUTTON: int = 14
## Отступ всплывающего текста над героем, px.
const FLOAT_TEXT_OFFSET: Vector2 = Vector2(0.0, -78.0)
## Мини-игра тайминга: габариты полосы и число раундов.
const BAR_MIN_WIDTH: float = 420.0
const BAR_MIN_HEIGHT: float = 44.0
const MINIGAME_SERVE_ROUNDS: int = 1
const MINIGAME_PROP_ROUNDS: int = 3
## Скорость бегунка и ширины зон попадания по видам мини-игр.
const MINIGAME_SERVE_SPEED: float = 1.15
const MINIGAME_SERVE_GOOD: float = 0.34
const MINIGAME_SERVE_GREEN: float = 0.14
const MINIGAME_PIANO_SPEED: float = 1.35
const MINIGAME_PIANO_GOOD: float = 0.34
const MINIGAME_PIANO_GREEN: float = 0.14
const MINIGAME_DARTS_SPEED: float = 1.55
const MINIGAME_DARTS_GOOD: float = 0.30
const MINIGAME_DARTS_GREEN: float = 0.12
## Подписи мини-игры: кнопка удара, подсказка и результат раунда.
const MINIGAME_HIT_BUTTON: String = "УДАР / СТОП [Пробел]"
const MINIGAME_HINT: String = "[Пробел / E / Клик] Поймай зелёную зону"
const MINIGAME_CANCEL_BUTTON: String = "Отмена [Esc]"
## Пивной налив: кнопка подачи стакана и заголовок окна.
const BEER_SERVE_BUTTON: String = "Подать стакан [E / Enter]"
## Авторский виски: заголовок окна, подсказка и кнопка отмены смешивания.
const WHISKEY_TITLE: String = "Авторский виски"
const WHISKEY_BODY: String = "Подбери добавку по типажу гостя. Открытые свойства записываются в блокнот."
const WHISKEY_CANCEL_BUTTON: String = "Отмена [Esc]"
const MINIGAME_PERFECT_TEXT: String = "ИДЕАЛЬНО!"
const MINIGAME_GOOD_TEXT: String = "ХОРОШО"
const MINIGAME_MISS_TEXT: String = "ПРОМАХ"
const MINIGAME_PROGRESS_TEXT: String = "Раунд %d/%d • Очки: %d"
## Заголовки мини-игр: имя объекта подставляется из самого объекта.
const MINIGAME_PIANO_TITLE: String = "%s: поймай 3 аккорда"
const MINIGAME_DARTS_TITLE: String = "%s: 3 броска в центр"
const MINIGAME_SERVE_DRINK_TITLE: String = "Налив напитка"
const MINIGAME_SERVE_FOOD_TITLE: String = "Подача еды"
## Выплаты мини-игр: очки раундов (0..6) превращаются в деньги, атмосферу и поток.
const PIANO_CASH_BASE: int = 6
const PIANO_CASH_PER_POINT: int = 3
const PIANO_MOOD_BASE: int = 2
const PIANO_FLOW_BASE: float = 0.07
const PIANO_FLOW_PER_POINT: float = 0.03
const DARTS_CASH_BASE: int = 5
const DARTS_CASH_PER_POINT: int = 2
const DARTS_MOOD_BASE: int = 1
const DARTS_MOOD_PER_POINT: float = 0.8
const DARTS_FLOW_BASE: float = 0.05
const DARTS_FLOW_PER_POINT: float = 0.025
const MINIGAME_RESULT_TEXT: String = "+$%d • Атмосфера +%d • Поток +%.0f%%"
const MINIGAME_WORLD_TEXT_OFFSET: Vector2 = Vector2(0.0, -34.0)
## Клавиши удара мини-игры: пробел и [E] жмутся одинаково.
const MINIGAME_HIT_KEY_PRIMARY: Key = KEY_SPACE
const MINIGAME_HIT_KEY_SECONDARY: Key = KEY_E

# ==================== МЕНЮ ПАУЗЫ ====================
## Меню [Esc] останавливает мир и собирает всё, что раньше теснилось на HUD.
const PAUSE_TITLE: String = "Пауза и настройки"
const PAUSE_RESUME_BUTTON: String = "Продолжить [Esc]"
const PAUSE_RESET_BUTTON: String = "Сбросить масштаб (%d%%)"
const PAUSE_TUNING_BUTTON: String = "Слоу-мо и выдача патронов (Настройка / Тест)"
const UI_SCALE_LABEL_TEXT: String = "Масштаб интерфейса: %d%%"
## Памятка управления: памятка перенесена с боевой панели целиком, без сокращений.
const PAUSE_CONTROLS_TEXT: String = (
	"Бой: [WASD] Ходьба • [ЛКМ] Выстрел / Удар • [ПКМ] Фокус / Стойка"
	+ " • [Shift] Взвод / Спринт • [R] Перезарядка • [Space] Перекат\n"
	+ "Тактика: [Q] Слоу-мо • [V] Выпить бутылку • [Колёсико] Смена оружия"
	+ " • [4] Кулаки ([ПКМ] стойка, [ЛКМ] удар) • [1–4] Оружие\n"
	+ "Мир и салун: [E] Взаимодействие • [F] Фонарь • [J] Журнал"
	+ " • [Q] Убрать швабру • [Esc] Пауза / Закрыть\n"
	+ "Отладка: [N] День/Ночь • [T] Ускорить время • [K] След. день"
	+ " • [P] Тест Пианино/Дартс • [I] Налёт"
)

# ==================== ДОСКА, СЛУХ И ЖУРНАЛ ====================
## Заголовки окон и разделов: ветку задания игрок читает с первого слова.
const BOARD_TITLE: String = "Доска объявлений"
const RUMOR_TITLE: String = "Захмелевший гость"
const JOURNAL_TITLE: String = "Журнал заданий"
const HEADER_MAIN: String = "ОСНОВНОЙ СЮЖЕТ"
const HEADER_SUPPLY: String = "ПОСТАВКИ АЛКОГОЛЯ И ПРОВИЗИИ (SUPPLY)"
const HEADER_BOUNTY: String = "ОХОТА ЗА ГОЛОВАМИ (BOUNTY)"
const HEADER_GUNSMITH: String = "ОРУЖЕЙНИК"
## Заказ Оружейника и флаг открытия мастерской: свои имена, как у квеста пианиста.
const QUEST_ID_GUNSMITH: String = "quest_gunsmith_powder"
const FLAG_GUNSMITH_UNLOCKED: String = "gunsmith_unlocked"
## Окно поставщика: реплика, раздел контрактов и подписи кнопок сделки.
const SUPPLIER_FALLBACK_TITLE: String = "Поставщик"
const SUPPLIER_REPLICA: String = "Нужен крепкий товар или провизия? В каньоне есть чем поживиться..."
const HEADER_SUPPLY_CONTRACTS: String = "КОНТРАКТЫ НА ПОСТАВКУ (SUPPLY)"
const SUPPLIER_CLAIM_BUTTON: String = "Сдать груз и забрать партию"
const STAGE_READY_TEXT: String = "Готово к сдаче"
const STAGE_ACTIVE_TEXT: String = "В процессе"
const EMPTY_SLOT_TEXT: String = "Нет активного задания"
const FREE_SLOT_TEXT: String = "Слот свободен."
const TRACK_BUTTON_TEXT: String = "Отслеживать в HUD"
const STOCKS_TEXT: String = "Запасы бара: Пойло %d%% | Самогон %d%% | Виски %d%%"
const RUMOR_REPLICA: String = (
	"Хорошее пойло развязывает язык... Говорят, %s ошивается неподалёку."
	+ " За голову платят $%d."
)
## Заказ Оружейника: реплики, кнопки сделки и всплывающие итоги.
const GUNSMITH_FALLBACK_TITLE: String = "Оружейник"
const GUNSMITH_REPLICA_NOT_TAKEN: String = (
	"Бандиты в каньоне увели мой ящик с особым порохом и штампами:"
	+ " без них бронебойные и зажигательные пули не катятся."
	+ " Отбей груз — и мастерская откроется для тебя."
)
const GUNSMITH_REPLICA_ACTIVE: String = (
	"Порох и штампы остались в лагере на восточной дороге."
	+ " Зачисти лагерь и вернись ко мне."
)
const GUNSMITH_REPLICA_CLEARED: String = (
	"Вижу, ты не из пугливых: порох и штампы у тебя."
	+ " Отдай их — и я открою мастерскую, а спецпатроны пойдут в продажу."
)
const GUNSMITH_ACCEPT_BUTTON: String = "Взять задание (Открыть дорогу в лагерь)"
const GUNSMITH_TURN_IN_BUTTON: String = "Отдать порох (+$%d, открыть спецпатроны)"
const GUNSMITH_LATER_BUTTON: String = "Позже [Esc]"
const GUNSMITH_WAIT_BUTTON: String = "Понял [Esc]"
const GUNSMITH_CLOSE_BUTTON: String = "Закрыть [Esc]"
const GUNSMITH_ACCEPT_FLOAT: String = "ЗАДАНИЕ ОРУЖЕЙНИКА ВЗЯТО!"
const GUNSMITH_UNLOCK_FLOAT: String = "МАСТЕРСКАЯ ОТКРЫТА! СПЕЦПАТРОНЫ ДОСТУПНЫ"
## Цены спецпатронов: партия из шести штук, зажигательные дороже бронебойных.
const SPECIAL_BUNDLE: int = 6
const PRICE_REV_AP: int = 18
const PRICE_REV_INC: int = 20
const PRICE_RIF_AP: int = 22
const PRICE_RIF_INC: int = 24
## Сводка запаса патронов: одна строка на тип оружия, читается в лавке и в настройке.
const AMMO_STATUS_TEXT: String = (
	"Деньги: $%d\n"
	+ "Револьвер — Обычн.: %d | AP: %d | Зажигат.: %d\n"
	+ "Винтовка — Обычн.: %d | AP: %d | Зажигат.: %d"
)
## Настройка слоу-мо и выдача патронов: заголовок, кнопки и подписи ползунков.
const TUNING_TITLE: String = "Настройка слоу-мо и выдача патронов"
const TUNING_RESET_COOLDOWN_BUTTON: String = "Полная бутылка слоу-мо (сбросить кулдаун)"
const TUNING_RESET_DEFAULTS_BUTTON: String = "Сбросить настройки слоу-мо по умолчанию"
const TUNING_BACK_BUTTON: String = "← Назад в паузу"
const FIELD_SLOWMO_DURATION: StringName = &"slowmo_duration"
const FIELD_SLOWMO_WORLD_SCALE: StringName = &"slowmo_world_scale"
const FIELD_SLOWMO_PLAYER_SCALE: StringName = &"slowmo_player_scale"
const FIELD_SLOWMO_HANDLING_MULT: StringName = &"slowmo_handling_mult"
## Пределы и шаги ползунков: значения идут прямо в поля Global в реальном времени.
const SLOWMO_DURATION_MIN: float = 2.0
const SLOWMO_DURATION_MAX: float = 10.0
const SLOWMO_DURATION_STEP: float = 0.5
const SLOWMO_WORLD_MIN: float = 0.10
const SLOWMO_WORLD_MAX: float = 0.60
const SLOWMO_WORLD_STEP: float = 0.05
const SLOWMO_PLAYER_MIN: float = 0.50
const SLOWMO_PLAYER_MAX: float = 1.30
const SLOWMO_PLAYER_STEP: float = 0.05
const SLOWMO_HANDLING_MIN: float = 0.10
const SLOWMO_HANDLING_MAX: float = 1.00
const SLOWMO_HANDLING_STEP: float = 0.05
const SLOWMO_LABEL_FORMATS: Dictionary = {
	&"slowmo_duration": "Длительность слоу-мо: %.1f с",
	&"slowmo_world_scale": "Замедление мира: %.2fx",
	&"slowmo_player_scale": "Скорость героя: %.2fx",
	&"slowmo_handling_mult": "Отдача/инерция в слоу-мо: %d%%",
}
const TUNING_SLOWMO_HANDLING_PERCENT: float = 100.0
## Компактная выдача патронов: два ряда по три кнопки, партия совпадает с лавкой.
const TUNING_AMMO_REV_STANDARD: String = "+6 Рев. Обыч."
const TUNING_AMMO_REV_AP: String = "+6 Рев. AP"
const TUNING_AMMO_REV_INCENDIARY: String = "+6 Рев. Зажиг."
const TUNING_AMMO_RIFLE_STANDARD: String = "+6 Винт. Обыч."
const TUNING_AMMO_RIFLE_AP: String = "+6 Винт. AP"
const TUNING_AMMO_RIFLE_INCENDIARY: String = "+6 Винт. Зажиг."
## Тестовая выдача ингредиентов виски из меню настройки: по +2 каждой позиции.
const DEBUG_GIVE_INGREDIENTS_BUTTON: String = "Выдать по +2 всех ингредиентов (Виски)"
const DEBUG_GIVE_INGREDIENTS_AMOUNT: int = 2
const DEBUG_GIVE_INGREDIENTS_FLOAT: String = "ИНГРЕДИЕНТЫ: +%d КАЖДОГО"
## Палитра окон: литералы, потому что Global.PAL грузится в рантайме.
const DIM_COLOR: Color = Color(0.02, 0.015, 0.01, 0.62)
const PANEL_FILL: Color = Color(0.09, 0.068, 0.052, 0.97)
const PANEL_FRAME: Color = Color(0.6784314, 0.5098039, 0.1960784)
const DIVIDER_COLOR: Color = Color(0.42, 0.31, 0.13, 1.0)
const TITLE_COLOR: Color = Color(0.9490196, 0.854902, 0.5686275)
const TEXT_COLOR: Color = Color(0.7294118, 0.7137255, 0.6745098)
const BUTTON_FILL: Color = Color(0.18, 0.13, 0.09, 1.0)
const BUTTON_FILL_HOVER: Color = Color(0.26, 0.19, 0.12, 1.0)
const BUTTON_FILL_PRESSED: Color = Color(0.13, 0.09, 0.06, 1.0)
const BUTTON_BORDER: Color = Color(0.6784314, 0.5098039, 0.1960784)
const BUTTON_TEXT: Color = Color(0.9490196, 0.854902, 0.5686275)
const BUTTON_TEXT_HOVER: Color = Color(1.0, 0.96, 0.82, 1.0)

# ==================== СОСТОЯНИЕ ====================
## Какое окно открыто сейчас: от него зависит реакция на Esc.
var _view_mode: ViewMode = ViewMode.NONE
## id квеста и имя говорящего для текущего диалога.
var _quest_id: String = QUEST_ID_PIANO
var _speaker_name: String = ""
## Вид активной мини-игры: NONE — полоса тайминга скрыта.
var _minigame_kind: MinigameKind = MinigameKind.NONE
## Сколько раундов нужно поймать и сколько уже сыграно.
var _minigame_rounds: int = 1
var _minigame_round: int = 1
## Сумма очков раундов (0..2 за раунд) и качество последнего удара.
var _minigame_score: int = 0
var _minigame_last_quality: int = 0
## Геометрия полосы: скорость бегунка и ширины зон «хорошо» и «идеально».
var _minigame_speed: float = MINIGAME_SERVE_SPEED
var _minigame_good_width: float = MINIGAME_SERVE_GOOD
var _minigame_green_width: float = MINIGAME_SERVE_GREEN
## Гость, чей заказ обслуживается, и мировая точка мини-игры (для всплывающего текста).
var _active_npc: SaloonNpc = null
var _minigame_world_pos: Vector2 = Vector2.ZERO
## Контракт BOUNTY, вывешенный доской: он же и берётся, пока слот не занят.
var _bounty_board_offer: Dictionary = {}
## Гость со слухом и его наводка: держим, чтобы погасить значок после сделки.
var _rumor_npc: SaloonNpc = null
var _rumor_offer: Dictionary = {}

# ==================== УЗЛЫ UI ====================
## Полноэкранный корень окна: он же ловит мышь, пока блок открыт.
var _root: Control = null
var _panel: PanelContainer = null
var _title_label: Label = null
var _body_label: Label = null
var _button_box: VBoxContainer = null
## Колонка панели: полоса тайминга живёт между текстом и кнопками.
var _column: VBoxContainer = null
## Полоса мини-игры: собственный Control рисует дорожку, зоны и бегунок.
var _timing_bar: TimingBarView = null
## Пивная мини-игра: процедурный стакан, физика пены и инерция крана.
var _beer_view: BeerPourMinigame = null
## Окно авторского виски: мини-портрет гостя, сетка добавок и живой блокнот бармена.
var _whiskey_view: WhiskeyServeView = null
## Слот меню паузы: подпись и слайдер масштаба интерфейса живут между полосой и кнопками.
var _extra_box: VBoxContainer = null
## Подпись текущего масштаба: обновляется мгновенно, без перестройки окна.
var _scale_value_label: Label = null
## Слайдер масштаба: шаг и пределы берутся из Global, поэтому HUD и меню не расходятся.
var _ui_scale_slider: HSlider = null
## Подписи ползунков слоу-мо: ключ — поле Global, значение — Label текущего значения.
var _slowmo_labels: Dictionary = {}


func _ready() -> void:
	layer = LAYER_UI
	# Меню паузы обязано работать при get_tree().paused = true: слайдер, кнопки и [Esc].
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GROUP_UI_OVERLAY)
	_build_ui()


func _unhandled_input(event: InputEvent) -> void:
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	var code: Key = key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
	# Журнал доступен из мира: [J] открывает его и закрывает, не трогая другие окна.
	if code == KEY_JOURNAL:
		# Поверх паузы журнал не открывается: сначала игрок возвращается в бой.
		if get_tree().paused and _view_mode != ViewMode.JOURNAL:
			return
		_handle_journal_key()
		get_viewport().set_input_as_handled()
		return
	if code == KEY_CLOSE:
		_handle_close_key()
		return
	if _view_mode == ViewMode.NONE:
		return
	# Пивной налив: [E] подаёт стакан, пробел живёт в самом виджете (зажим для крана).
	if _view_mode == ViewMode.BEER_POUR:
		if code == KEY_E or code == KEY_ENTER or code == KEY_KP_ENTER:
			_on_beer_serve_pressed()
			get_viewport().set_input_as_handled()
			return
		if code == KEY_SPACE:
			get_viewport().set_input_as_handled()
		return
	# Экран реакции виски: [E], [Пробел] и [Enter] читаются как «Продолжить».
	if _view_mode == ViewMode.WHISKEY_SERVE:
		if _whiskey_view == null or not _whiskey_view.is_showing_result():
			return
		if code == KEY_E or code == KEY_SPACE or code == KEY_ENTER or code == KEY_KP_ENTER:
			_on_whiskey_result_closed()
			get_viewport().set_input_as_handled()
		return
	if _view_mode != ViewMode.MINIGAME:
		return
	if code == MINIGAME_HIT_KEY_PRIMARY or code == MINIGAME_HIT_KEY_SECONDARY:
		_handle_minigame_hit()
		get_viewport().set_input_as_handled()


## [Esc] по приоритету: закрыть открытое окно, затем барабан, и только потом пауза.
func _handle_close_key() -> void:
	# Настройка — подменю паузы: Esc возвращает в меню, не снимая паузу.
	if _view_mode == ViewMode.DEBUG_TUNING:
		open_pause_menu()
		get_viewport().set_input_as_handled()
		return
	if _view_mode != ViewMode.NONE:
		close()
		get_viewport().set_input_as_handled()
		return
	# Открытый барабан закрывается первым: пауза не должна перекрывать перезарядку.
	var controller: WeaponController = _active_weapon_controller()
	if controller != null and controller.is_reloading:
		controller.close_reload()
		get_viewport().set_input_as_handled()
		return
	if not Global.ui_modal_open:
		open_pause_menu()
		get_viewport().set_input_as_handled()

# ==================== ПУБЛИЧНЫЙ API ====================

## Диалог квестодателя: текст зависит от стадии квеста, кнопки — от цели.
func open_quest_dialogue(quest_id: String, speaker_name: String) -> void:
	_view_mode = ViewMode.QUEST
	_quest_id = quest_id
	_speaker_name = speaker_name
	_build_quest_view()
	_show_panel()


## Склад и закупка: деньги, резерв, припасы и лечение в одном окне.
func open_shop() -> void:
	_view_mode = ViewMode.SHOP
	_build_shop_view()
	_show_panel()


## Сводка дня и сон: итоги суток и кнопка «начать следующий день».
func open_day_summary() -> void:
	_view_mode = ViewMode.SUMMARY
	_build_summary_view()
	_show_panel()


## Обслуживание гостя: напиток наливается в мини-игре с пеной, еда — полосой тайминга.
func open_serve_minigame(npc: SaloonNpc, is_food: bool) -> void:
	if is_food:
		_start_minigame(MinigameKind.SERVE_FOOD, npc, Vector2.ZERO, MINIGAME_SERVE_FOOD_TITLE)
		return
	open_beer_minigame(npc)


## Пивная мини-игра: стакан с физикой пены, кран по [ЛКМ / Пробел] и подача по [E].
func open_beer_minigame(npc: SaloonNpc) -> void:
	_active_npc = npc
	_view_mode = ViewMode.BEER_POUR
	_clear_view()
	_title_label.text = "Налив пива"
	_body_label.text = (
		"Зажми [ЛКМ по стакану / Пробел] — налить"
		+ " • [E / Enter] — подать • [Esc] — отмена"
	)
	# Полоса тайминга и пивной виджет делят одно место в колонке: виден только нужный.
	if _timing_bar != null:
		_timing_bar.visible = false
		_timing_bar.set_process(false)
	if _beer_view != null:
		_beer_view.visible = true
		_beer_view.start_order()
	_add_button(BEER_SERVE_BUTTON, _on_beer_serve_pressed)
	_add_button(MINIGAME_CANCEL_BUTTON, close)
	_show_panel()


## Авторский виски: портрет гостя, его фраза-зацепка и десять вариантов подачи.
func open_whiskey_minigame(npc: SaloonNpc) -> void:
	if npc == null or not is_instance_valid(npc):
		return
	_active_npc = npc
	_view_mode = ViewMode.WHISKEY_SERVE
	_clear_view()
	_title_label.text = WHISKEY_TITLE
	_body_label.text = WHISKEY_BODY
	# Полоса тайминга и пивной стакан уступают место окну виски.
	if _timing_bar != null:
		_timing_bar.visible = false
		_timing_bar.set_process(false)
	if _beer_view != null:
		_beer_view.visible = false
		_beer_view.set_process(false)
	if _whiskey_view != null:
		_whiskey_view.visible = true
		_whiskey_view.setup_for_guest(npc.get_archetype_id())
	_add_button(WHISKEY_CANCEL_BUTTON, close)
	_show_panel()


## Мини-игра мебели: пианино и дартс приносят чаевые, атмосферу и поток на день.
func open_prop_minigame(minigame_id: String, title: String, world_pos: Vector2) -> void:
	if minigame_id == MINIGAME_ID_PIANO:
		_start_minigame(
			MinigameKind.PIANO,
			null,
			world_pos,
			MINIGAME_PIANO_TITLE % title
		)
		return
	if minigame_id == MINIGAME_ID_DARTS:
		_start_minigame(
			MinigameKind.DARTS,
			null,
			world_pos,
			MINIGAME_DARTS_TITLE % title
		)


## Доска объявлений: только повторяемая охота BOUNTY — поставки перешли к поставщику.
func open_notice_board() -> void:
	_view_mode = ViewMode.NOTICE_BOARD
	_build_notice_board_view()
	_show_panel()


## Окно поставщика: контракты SUPPLY берутся и сдаются только у него в салуне.
func open_supplier_dialogue(speaker_name: String) -> void:
	_view_mode = ViewMode.SUPPLIER
	_speaker_name = speaker_name
	_build_supplier_view()
	_show_panel()


## Окно оружейника: заказ на порох и лавка спецпатронов после открытия мастерской.
func open_gunsmith_dialogue(speaker_name: String) -> void:
	_view_mode = ViewMode.GUNSMITH
	_speaker_name = speaker_name
	_build_gunsmith_view()
	_show_panel()


## Слух захмелевшего гостя: наводка на голову и контракт BOUNTY одной сделкой.
func open_rumor_dialogue(npc: SaloonNpc, offer: Dictionary) -> void:
	_view_mode = ViewMode.RUMOR
	_rumor_npc = npc
	_rumor_offer = offer.duplicate(true)
	_build_rumor_view()
	_show_panel()


## Журнал заданий: три ветки, запасы по тирам и выбор цели для строки HUD.
func open_journal() -> void:
	_view_mode = ViewMode.JOURNAL
	_build_journal_view()
	_show_panel()


## Меню паузы [Esc]: мир замирает, здесь же живут масштаб интерфейса и памятка управления.
func open_pause_menu() -> void:
	_view_mode = ViewMode.PAUSE_MENU
	_clear_view()
	_title_label.text = PAUSE_TITLE
	_add_scale_controls()
	_body_label.text = PAUSE_CONTROLS_TEXT
	_add_button(PAUSE_RESUME_BUTTON, close)
	_add_button(PAUSE_TUNING_BUTTON, open_debug_tuning_menu)
	_add_button(
		PAUSE_RESET_BUTTON % int(round(Global.UI_SCALE_DEFAULT * 100.0)),
		_on_reset_ui_scale
	)
	_show_panel()
	# Пауза ставится после показа: окно уже нарисовано, а мир замирает до [Esc].
	get_tree().paused = true


## Подменю паузы: ползунки слоу-мо пишут прямо в Global, рядом лежит выдача любых патронов.
func open_debug_tuning_menu() -> void:
	_view_mode = ViewMode.DEBUG_TUNING
	_clear_view()
	_title_label.text = TUNING_TITLE
	_body_label.text = _ammo_status_text()
	_add_slowmo_controls()
	_add_debug_ammo_controls()
	_add_button(DEBUG_GIVE_INGREDIENTS_BUTTON, _on_debug_give_ingredients)
	_add_button(TUNING_RESET_COOLDOWN_BUTTON, _on_reset_slowmo_cooldown)
	_add_button(TUNING_RESET_DEFAULTS_BUTTON, _on_reset_slowmo_defaults)
	_add_button(TUNING_BACK_BUTTON, open_pause_menu)
	_show_panel()
	# Настройка живёт внутри паузы: мир остаётся замороженным до возврата в бой.
	get_tree().paused = true


## Закрывает окно и снимает модальный режим: герой и прицел возвращаются в бой.
func close() -> void:
	if _view_mode == ViewMode.NONE:
		return
	# Мини-игру Esc отменяет без штрафа: недоделанный раунд ничего не теряет.
	if _view_mode == ViewMode.MINIGAME:
		_cancel_minigame()
		return
	# Недолитое пиво Esc тоже отменяет без штрафа: заказ остаётся у гостя.
	if _view_mode == ViewMode.BEER_POUR:
		_reset_beer_state()
		return
	# Отмена на выборе виски не списывает запас: заказ остаётся у гостя без штрафа.
	if _view_mode == ViewMode.WHISKEY_SERVE:
		_reset_whiskey_state()
		return
	# Слух без сделки остаётся у гостя: окно закрыто, а наводка не потеряна.
	if _view_mode == ViewMode.RUMOR:
		_rumor_npc = null
		_rumor_offer.clear()
	_view_mode = ViewMode.NONE
	if _root != null:
		_root.visible = false
	# Пауза снимается вместе с окном: меню [Esc] не должно оставить мир замороженным.
	if get_tree().paused:
		get_tree().paused = false
	Global.set_modal_open(false)

# ==================== ЭКРАНЫ ОКОН ====================

## Диалог квеста: реплика и кнопки подбираются по текущей стадии.
func _build_quest_view() -> void:
	_clear_view()
	_title_label.text = _speaker_name
	match Global.get_quest_stage(_quest_id):
		QUEST_STAGE_NOT_TAKEN:
			_body_label.text = (
				"Слышал, ты парень с револьвером? Бандиты с восточной дороги"
				+ " разграбили мой обоз: запчасти для пианино остались в лагере."
			)
			_add_button("Взять задание (Открыть дорогу в лагерь)", _on_accept_quest)
			_add_button("Позже", close)
		QUEST_STAGE_ACTIVE:
			_body_label.text = "Лагерь бандитов на восточной дороге. Зачисти его и возвращайся!"
			_add_button("Понял", close)
		QUEST_STAGE_CLEARED:
			_body_label.text = (
				"Отличная работа! Запчасти спасены — вот твоя награда,"
				+ " а пианино уже ставят в зал!"
			)
			_add_button("Забрать награду (+$45, Пианино)", _on_take_reward)
		_:
			_body_label.text = "С этим пианино народ повалит толпами. Спасибо, дружище!"
			_add_button("Закрыть", close)


## Склад: текущие деньги, резерв, припасы и здоровье плюс кнопки закупки.
func _build_shop_view() -> void:
	_clear_view()
	_title_label.text = "Склад и закупка"
	_body_label.text = _shop_status_text()
	_add_button("Патроны револьвера (+6) — $%d" % PRICE_REVOLVER, _on_buy_revolver)
	_add_button("Патроны винтовки (+6) — $%d" % PRICE_RIFLE, _on_buy_rifle)
	_add_button("Закупить алкоголь (+35%%) — $%d" % PRICE_ALCOHOL, _on_buy_alcohol)
	_add_button("Закупить провиант (+35%%) — $%d" % PRICE_PROVISIONS, _on_buy_provisions)
	# Переносная бутылка: бесплатно за счёт склада своего бара, максимум одна с собой.
	if Global.carried_bottle_tier.is_empty():
		_add_button(
			"Взять бутылку с собой (%s, -10%% склада, [V] ускоряет слоу-мо)"
			% _tier_label(Global.alcohol_tier),
			_on_take_bottle
		)
	_add_button("Перевязка (HP до 100) — $%d" % PRICE_HEAL, _on_buy_heal)
	if not Global.has_flag(FLAG_HAS_DARTS):
		_add_button("Купить Дартс в зал — $%d" % PRICE_DARTS, _on_buy_darts)
	_add_button("Закрыть [Esc]", close)


## Сводка дня: полная прозрачная разбивка выручки, ремонта и состояния зала.
func _build_summary_view() -> void:
	_clear_view()
	_title_label.text = "Итоги Дня %d" % Global.day
	_body_label.text = (
		"Бар (обслуживание и чаевые): +$%d\n"
		+ "Бар (фоновый поток): +$%d\n"
		+ "Мини-игры (пианино / дартс): +$%d\n"
		+ "Лут и задания: +$%d\n"
		+ "Покупки и расходы: -$%d\n"
		+ "Ремонт салуна (%d стекл., %d меб.): -$%d\n"
		+ "Неубранная кровь в зале: %d луж (штраф при сне: -%d Атмосферы)\n"
		+ "Атмосфера: %d/100 (%s) | Поток: x%.2f\n"
		+ "Алкоголь: %d%% | Провиант: %d%% | Убито врагов: %d"
	) % [
		Global.day_bar_active_earned,
		Global.day_bar_passive_earned,
		Global.day_minigame_earned,
		Global.day_loot_earned,
		Global.day_spent,
		Global.day_broken_props,
		Global.day_damaged_covers,
		Global.day_repair_cost,
		Global.day_uncleaned_blood,
		mini(12, Global.day_uncleaned_blood * 2),
		Global.get_effective_atmosphere(),
		Global.get_atmosphere_label_ru(),
		Global.get_saloon_income_mult(),
		Global.alcohol_supply,
		Global.provisions_supply,
		Global.day_kills,
	]
	_add_button("Лечь спать (Оплатить ремонт и начать День %d)" % (Global.day + 1), _on_sleep)
	_add_button("Остаться [Esc]", close)


## Строка состояния склада: игрок видит, за что платит, не закрывая окно.
func _shop_status_text() -> String:
	var player: Player = _player()
	var hp: int = player.hp if player != null else Global.player_hp
	var max_hp: int = player.max_hp if player != null else Global.player_hp
	var bottle_text: String = "нет"
	if not Global.carried_bottle_tier.is_empty():
		bottle_text = _tier_label(Global.carried_bottle_tier)
	return (
		"Деньги: $%d\n"
		+ "Резерв патронов: револьвер %d • винтовка %d\n"
		+ "Алкоголь: %d%% | Провиант: %d%%\n"
		+ "Бутылка с собой: %s\n"
		+ "Здоровье: %d / %d HP"
	) % [
		Global.money,
		Global.get_reserve("revolver"),
		Global.get_reserve("rifle"),
		Global.alcohol_supply,
		Global.provisions_supply,
		bottle_text,
		hp,
		max_hp,
	]

# ==================== ДОСКА, СЛУХ И ЖУРНАЛ ====================

## Доска: единственный раздел — охота за головами; статус слота и кнопка взятия.
func _build_notice_board_view() -> void:
	_clear_view()
	_title_label.text = BOARD_TITLE
	_body_label.text = _board_status_text()
	_add_bounty_section()
	_add_button("Закрыть [Esc]", close)


## Статус доски: игрок видит занятость слота BOUNTY до нажатия кнопок.
func _board_status_text() -> String:
	return "%s\n%s" % [HEADER_BOUNTY, _branch_line(Global.QuestBranch.BOUNTY)]


## Состояние ветки: название со статусом или пометка о свободном слоте.
func _branch_line(branch: int) -> String:
	var quest: Dictionary = Global.get_active_quest(branch)
	if quest.is_empty():
		return FREE_SLOT_TEXT
	return "%s — %s" % [String(quest.get("title", "")), _stage_text(int(quest.get("stage", 0)))]


## Подпись стадии: «готово к сдаче» получает отдельный цвет в HUD, здесь — слово.
func _stage_text(stage: int) -> String:
	if stage == Global.QUEST_STAGE_CLEARED:
		return STAGE_READY_TEXT
	return STAGE_ACTIVE_TEXT


## Окно поставщика: имя, атмосферная реплика и раздел контрактов на поставку.
func _build_supplier_view() -> void:
	_clear_view()
	_title_label.text = _speaker_name if not _speaker_name.is_empty() else SUPPLIER_FALLBACK_TITLE
	_body_label.text = SUPPLIER_REPLICA + "\n\n" + _supplier_status_text()
	_add_supplier_section()
	_add_button("Закрыть [Esc]", close)


## Статус контракта SUPPLY: занятый слот показывает название, описание и стадию.
func _supplier_status_text() -> String:
	var active_sup: Dictionary = Global.get_active_quest(Global.QuestBranch.SUPPLY)
	if active_sup.is_empty():
		return "%s\n%s" % [HEADER_SUPPLY_CONTRACTS, FREE_SLOT_TEXT]
	return "%s\n%s\n%s\nСтатус: %s" % [
		HEADER_SUPPLY_CONTRACTS,
		String(active_sup.get("title", "")),
		String(active_sup.get("desc", "")),
		_stage_text(int(active_sup.get("stage", 0))),
	]


## Поставки: занятый слот ведёт к сдаче груза, свободный — предложения поставщика.
func _add_supplier_section() -> void:
	var active_sup: Dictionary = Global.get_active_quest(Global.QuestBranch.SUPPLY)
	if not active_sup.is_empty():
		if int(active_sup.get("stage", 0)) == Global.QUEST_STAGE_CLEARED:
			_add_button(SUPPLIER_CLAIM_BUTTON, _on_claim_supplier_supply)
		return
	for offer in Global.get_available_supply_offers():
		_add_button(_supplier_offer_caption(offer), _on_accept_supplier_offer.bind(offer))


## Подпись предложения поставки: партия и деньги видны до взятия контракта.
func _supplier_offer_caption(offer: Dictionary) -> String:
	var tier_id: String = String(offer.get("reward_tier", ""))
	var provisions: int = int(offer.get("reward_provisions", 0))
	var cash: int = int(offer.get("reward_money", 0))
	var title: String = String(offer.get("title", ""))
	if tier_id.is_empty():
		return "Взять: %s (Провизия +%d%%, $%d)" % [title, provisions, cash]
	return "Взять: %s (%s +%d%%, Провизия +%d%%, $%d)" % [
		title,
		_tier_label(tier_id),
		int(offer.get("reward_alcohol", 0)),
		provisions,
		cash,
	]


## Русское имя тира: латиница в интерфейсе читалась бы как служебная метка.
func _tier_label(tier_id: String) -> String:
	if tier_id == "whiskey":
		return "Виски"
	if tier_id == "moonshine":
		return "Самогон"
	return "Пойло"


## Окно Оружейника: стадия заказа и флаг мастерской решают, показать дело или лавку.
func _build_gunsmith_view() -> void:
	_clear_view()
	_title_label.text = _speaker_name if not _speaker_name.is_empty() else GUNSMITH_FALLBACK_TITLE
	var stage: int = Global.get_quest_stage(QUEST_ID_GUNSMITH)
	if Global.has_flag(FLAG_GUNSMITH_UNLOCKED) or stage == QUEST_STAGE_DONE:
		_build_gunsmith_shop()
		return
	match stage:
		QUEST_STAGE_NOT_TAKEN:
			_body_label.text = GUNSMITH_REPLICA_NOT_TAKEN
			_add_button(GUNSMITH_ACCEPT_BUTTON, _on_accept_gunsmith_quest)
			_add_button(GUNSMITH_LATER_BUTTON, close)
		QUEST_STAGE_ACTIVE:
			_body_label.text = GUNSMITH_REPLICA_ACTIVE
			_add_button(GUNSMITH_WAIT_BUTTON, close)
		QUEST_STAGE_CLEARED:
			_body_label.text = GUNSMITH_REPLICA_CLEARED
			_add_button(
				GUNSMITH_TURN_IN_BUTTON % Global.GUNSMITH_QUEST_REWARD_MONEY,
				_on_complete_gunsmith_quest
			)
			_add_button(GUNSMITH_LATER_BUTTON, close)
		_:
			_body_label.text = GUNSMITH_REPLICA_ACTIVE
			_add_button(GUNSMITH_WAIT_BUTTON, close)


## Лавка спецпатронов: запас по типам и четыре партии бронебойных и зажигательных.
func _build_gunsmith_shop() -> void:
	_body_label.text = _ammo_status_text()
	_add_button(
		"Револьвер: Бронебойные AP (+%d) — $%d" % [SPECIAL_BUNDLE, PRICE_REV_AP],
		_on_buy_special_ammo.bind("revolver", Global.AMMO_KIND_AP, PRICE_REV_AP)
	)
	_add_button(
		"Револьвер: Зажигательные (+%d) — $%d" % [SPECIAL_BUNDLE, PRICE_REV_INC],
		_on_buy_special_ammo.bind("revolver", Global.AMMO_KIND_INCENDIARY, PRICE_REV_INC)
	)
	_add_button(
		"Винтовка: Бронебойные AP (+%d) — $%d" % [SPECIAL_BUNDLE, PRICE_RIF_AP],
		_on_buy_special_ammo.bind("rifle", Global.AMMO_KIND_AP, PRICE_RIF_AP)
	)
	_add_button(
		"Винтовка: Зажигательные (+%d) — $%d" % [SPECIAL_BUNDLE, PRICE_RIF_INC],
		_on_buy_special_ammo.bind("rifle", Global.AMMO_KIND_INCENDIARY, PRICE_RIF_INC)
	)
	_add_button(GUNSMITH_CLOSE_BUTTON, close)


## Сводка патронов: обычные и спецпатроны обоих стволов одной таблицей.
func _ammo_status_text() -> String:
	return AMMO_STATUS_TEXT % [
		Global.money,
		Global.get_ammo_count("revolver", Global.AMMO_KIND_STANDARD),
		Global.get_ammo_count("revolver", Global.AMMO_KIND_AP),
		Global.get_ammo_count("revolver", Global.AMMO_KIND_INCENDIARY),
		Global.get_ammo_count("rifle", Global.AMMO_KIND_STANDARD),
		Global.get_ammo_count("rifle", Global.AMMO_KIND_AP),
		Global.get_ammo_count("rifle", Global.AMMO_KIND_INCENDIARY),
	]

## Охота: занятый слот ведёт к сдаче, свободный вывешивает текущий контракт доски.
func _add_bounty_section() -> void:
	var active: Dictionary = Global.get_active_quest(Global.QuestBranch.BOUNTY)
	if not active.is_empty():
		if int(active.get("stage", 0)) == Global.QUEST_STAGE_CLEARED:
			_add_button("Сдать контракт и забрать награду (+$ / +Атмосфера)", _on_claim_bounty)
		return
	if _bounty_board_offer.is_empty():
		_bounty_board_offer = Global.create_bounty_offer("board")
	_add_button(
		"Взять контракт: %s (+$%d)" % [
			String(_bounty_board_offer.get("title", "")),
			int(_bounty_board_offer.get("reward_money", 0)),
		],
		_on_accept_bounty
	)


## Диалог слуха: реплика захмелевшего гостя и две кнопки — взять наводку или нет.
func _build_rumor_view() -> void:
	_clear_view()
	_title_label.text = RUMOR_TITLE
	_body_label.text = RUMOR_REPLICA % [
		String(_rumor_offer.get("target_name", "")),
		int(_rumor_offer.get("reward_money", 0)),
	]
	_add_button("Взять наводку (Контракт BOUNTY)", _on_take_rumor)
	_add_button("Не сейчас [Esc]", close)


## Журнал: три ветки со статусами, запасы по тирам и кнопки выбора цели HUD.
func _build_journal_view() -> void:
	_clear_view()
	_title_label.text = JOURNAL_TITLE
	_body_label.text = _journal_status_text()
	_add_track_buttons()
	_add_button("Закрыть [Esc / J]", close)


## Текст журнала: ветки идут блоками, запасы бара — последней строкой.
func _journal_status_text() -> String:
	var blocks: PackedStringArray = PackedStringArray([
		_journal_branch_block(Global.QuestBranch.MAIN, HEADER_MAIN),
		"",
		_journal_branch_block(Global.QuestBranch.SUPPLY, HEADER_SUPPLY),
		"",
		_journal_branch_block(Global.QuestBranch.BOUNTY, HEADER_BOUNTY),
	])
	# Заказ Оружейника появляется в журнале только когда он взят: пустой слот не мешает.
	if not Global.get_active_quest(Global.QuestBranch.GUNSMITH).is_empty():
		blocks.append("")
		blocks.append(_journal_branch_block(Global.QuestBranch.GUNSMITH, HEADER_GUNSMITH))
	blocks.append("")
	blocks.append(_stocks_line())
	return "\n".join(blocks)


## Блок ветки: название, описание и статус, либо пометка о пустом слоте.
func _journal_branch_block(branch: int, header: String) -> String:
	var quest: Dictionary = Global.get_active_quest(branch)
	if quest.is_empty():
		return "[%s]\n%s" % [header, EMPTY_SLOT_TEXT]
	return "[%s]\n%s\n%s\nСтатус: %s" % [
		header,
		String(quest.get("title", "")),
		String(quest.get("desc", "")),
		_stage_text(int(quest.get("stage", 0))),
	]


## Запасы по партиям: журнал показывает, чего в баре не хватает.
func _stocks_line() -> String:
	return STOCKS_TEXT % [
		int(Global.alcohol_stocks.get("farm", 0)),
		int(Global.alcohol_stocks.get("moonshine", 0)),
		int(Global.alcohol_stocks.get("whiskey", 0)),
	]


## Кнопки отслеживания: по одной на занятую ветку, чтобы HUD вёл к нужной цели.
func _add_track_buttons() -> void:
	var branches: Array[int] = [
		Global.QuestBranch.MAIN,
		Global.QuestBranch.SUPPLY,
		Global.QuestBranch.BOUNTY,
		Global.QuestBranch.GUNSMITH,
	]
	for branch: int in branches:
		var quest: Dictionary = Global.get_active_quest(branch)
		if quest.is_empty():
			continue
		var quest_id: String = String(quest.get("id", ""))
		_add_button(
			"%s: %s" % [TRACK_BUTTON_TEXT, String(quest.get("title", ""))],
			_on_track_quest.bind(quest_id)
		)

# ==================== ОБРАБОТЧИКИ КНОПОК ====================

## Задание взято: дорога в лагерь открывается, стадия квеста идёт вперёд.
func _on_accept_quest() -> void:
	Global.set_quest_stage(QUEST_ID_PIANO, QUEST_STAGE_ACTIVE)
	Global.set_flag(FLAG_CAMP_ROAD, true)
	close()
	_spawn_float_text("ДОРОГА В ЛАГЕРЬ ОТКРЫТА!", Global.PAL["brass"][0])


## Награда забрана: деньги, атмосфера зала, пианино в зале и закрытый квест.
func _on_take_reward() -> void:
	Global.add_loot_or_quest_money(QUEST_REWARD)
	Global.add_atmosphere(QUEST_ATMOSPHERE_BONUS)
	Global.set_flag(FLAG_HAS_PIANO, true)
	Global.set_quest_stage(QUEST_ID_PIANO, QUEST_STAGE_DONE)
	close()
	_spawn_float_text("+$%d • ПИАНИНО ОТКРЫТО!" % QUEST_REWARD, Global.PAL["brass"][0])


## Заказ Оружейника взят: дорога в лагерь открывается, окно закрывается сразу.
func _on_accept_gunsmith_quest() -> void:
	Global.set_quest_stage(QUEST_ID_GUNSMITH, QUEST_STAGE_ACTIVE)
	Global.set_flag(FLAG_CAMP_ROAD, true)
	close()
	_spawn_float_text(GUNSMITH_ACCEPT_FLOAT, Global.PAL["brass"][0])


## Порох отдан: награда, открытая мастерская и сразу лавка в том же окне.
func _on_complete_gunsmith_quest() -> void:
	Global.add_loot_or_quest_money(Global.GUNSMITH_QUEST_REWARD_MONEY)
	Global.set_flag(FLAG_GUNSMITH_UNLOCKED, true)
	Global.set_quest_stage(QUEST_ID_GUNSMITH, QUEST_STAGE_DONE)
	_spawn_float_text(GUNSMITH_UNLOCK_FLOAT, Global.PAL["brass"][0])
	_build_gunsmith_view()


## Покупка партии спецпатронов: деньги списываются, окно сразу показывает новый запас.
func _on_buy_special_ammo(ammo_type: String, ammo_kind: String, price: int) -> void:
	if not _try_pay(price):
		return
	Global.add_ammo_rounds(ammo_type, SPECIAL_BUNDLE, ammo_kind)
	_award_ammo_gunpowder()
	_build_gunsmith_view()


func _on_buy_revolver() -> void:
	if not _try_pay(PRICE_REVOLVER):
		return
	Global.add_reserve_rounds("revolver", AMMO_BUNDLE)
	_award_ammo_gunpowder()
	_build_shop_view()


func _on_buy_rifle() -> void:
	if not _try_pay(PRICE_RIFLE):
		return
	Global.add_reserve_rounds("rifle", AMMO_BUNDLE)
	_award_ammo_gunpowder()
	_build_shop_view()


func _on_buy_alcohol() -> void:
	if not _try_pay(PRICE_ALCOHOL):
		return
	# Со склада за деньги берётся только базовое пойло: самогон и виски — трофеи вылазок.
	Global.add_alcohol_stock("farm", SUPPLY_BUNDLE)
	_build_shop_view()


func _on_buy_provisions() -> void:
	if not _try_pay(PRICE_PROVISIONS):
		return
	Global.provisions_supply = clampi(
		Global.provisions_supply + SUPPLY_BUNDLE,
		0,
		Global.MAX_SUPPLY
	)
	Global.stats_changed.emit()
	_build_shop_view()


func _on_buy_heal() -> void:
	if not _try_pay(PRICE_HEAL):
		return
	var player: Player = _player()
	if player != null:
		player.heal_full()
	_build_shop_view()


func _on_buy_darts() -> void:
	if not _try_pay(PRICE_DARTS):
		return
	Global.set_flag(FLAG_HAS_DARTS, true)
	_build_shop_view()


## Взятие бутылки со склада: бесплатно, но списывает 10% активного запаса бара.
func _on_take_bottle() -> void:
	if Global.take_bottle_from_bar():
		_build_shop_view()
		var brass: Array = Global.PAL["brass"]
		var gold: Color = brass[0]
		_spawn_float_text("БУТЫЛКА ВЗЯТА [V]", gold)
		return
	var blood: Array = Global.PAL["blood"]
	var red: Color = blood[0]
	_spawn_float_text("МАЛО АЛКОГОЛЯ НА СКЛАДЕ", red)


## Сон: новый день, оплаченный ремонт, полное здоровье и прощальное сообщение в мире.
func _on_sleep() -> void:
	Global.advance_day()
	var player: Player = _player()
	if player != null:
		player.heal_full()
	close()
	_spawn_float_text(
		"НАСТУПИЛ ДЕНЬ %d • САЛУН ОТРЕМОНТИРОВАН" % Global.day,
		Global.PAL["brass"][0]
	)

## Взятие поставки у поставщика: слот SUPPLY заполняется, окно закрывается сразу.
func _on_accept_supplier_offer(offer: Dictionary) -> void:
	Global.accept_quest(offer)
	close()
	_spawn_float_text(
		"ВЗЯТА ПОСТАВКА: %s" % String(offer.get("title", "")),
		Global.PAL["brass"][0]
	)


## Сдача груза поставщику: алкоголь и провизия приходят одной сделкой, окно закрывается.
func _on_claim_supplier_supply() -> void:
	var done: Dictionary = Global.claim_branch_reward(Global.QuestBranch.SUPPLY)
	if done.is_empty():
		return
	close()
	_spawn_float_text(
		"ПАРТИЯ ПРИНЯТА: %s!" % String(done.get("title", "")),
		Global.PAL["brass"][0]
	)


## Взятие охоты: предложение доски уходит в слот BOUNTY и сразу ведёт HUD.
func _on_accept_bounty() -> void:
	if _bounty_board_offer.is_empty():
		return
	var offer: Dictionary = _bounty_board_offer
	_bounty_board_offer = {}
	Global.accept_quest(offer)
	_build_notice_board_view()
	_spawn_float_text(
		"ПОЛУЧЕН КОНТРАКТ: %s" % String(offer.get("title", "")),
		Global.PAL["brass"][0]
	)


## Сдача охоты: деньги и атмосфера, как за любой уличный бой.
func _on_claim_bounty() -> void:
	var reward: Dictionary = Global.claim_branch_reward(Global.QuestBranch.BOUNTY)
	if reward.is_empty():
		return
	_build_notice_board_view()
	_spawn_float_text(_claim_text(reward), Global.PAL["brass"][0])


## Наводка взята: контракт уходит в журнал, гость забывает слух и гаснет значком.
func _on_take_rumor() -> void:
	if _rumor_offer.is_empty():
		close()
		return
	var offer: Dictionary = _rumor_offer
	var title: String = String(offer.get("title", ""))
	Global.accept_quest(offer)
	if _rumor_npc != null and is_instance_valid(_rumor_npc):
		_rumor_npc.consume_rumor()
	_rumor_npc = null
	_rumor_offer.clear()
	close()
	_spawn_float_text("ПОЛУЧЕН КОНТРАКТ: %s" % title, Global.PAL["brass"][0])


## Цель HUD переключена: журнал перерисовывается, чтобы выбор был виден сразу.
func _on_track_quest(quest_id: String) -> void:
	Global.set_tracked_quest(quest_id)
	_build_journal_view()
	var tracked: Dictionary = Global.get_tracked_quest()
	_spawn_float_text(
		"ОТСЛЕЖИВАЕТСЯ: %s" % String(tracked.get("title", quest_id)),
		Global.PAL["brass"][0]
	)


## Итог сдачи одной строкой: деньги, атмосфера, партия алкоголя и провизия.
func _claim_text(reward: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	var cash: int = int(reward.get("reward_money", 0))
	if cash > 0:
		parts.append("+$%d" % cash)
	var atmo: int = int(reward.get("reward_atmo", 0))
	if atmo > 0:
		parts.append("Атмосфера +%d" % atmo)
	var tier: String = String(reward.get("reward_tier", ""))
	var alcohol: int = int(reward.get("reward_alcohol", 0))
	if not tier.is_empty() and alcohol > 0:
		parts.append("%s +%d%%" % [_tier_label(tier), alcohol])
	var provisions: int = int(reward.get("reward_provisions", 0))
	if provisions > 0:
		parts.append("Провизия +%d%%" % provisions)
	if parts.is_empty():
		return "КОНТРАКТ ЗАКРЫТ"
	return "СДАНО: %s" % ", ".join(parts)

# ==================== МИНИ-ИГРА ТАЙМИНГА ====================

## Запуск мини-игры: параметры полосы зависят от вида, окно открывается сразу.
func _start_minigame(
	kind: MinigameKind,
	npc: SaloonNpc,
	world_pos: Vector2,
	panel_title: String
) -> void:
	_active_npc = npc
	_minigame_world_pos = world_pos
	_minigame_kind = kind
	_minigame_score = 0
	_minigame_last_quality = 0
	_minigame_round = 1
	match kind:
		MinigameKind.PIANO:
			_minigame_rounds = MINIGAME_PROP_ROUNDS
			_configure_bar(MINIGAME_PIANO_SPEED, MINIGAME_PIANO_GOOD, MINIGAME_PIANO_GREEN)
		MinigameKind.DARTS:
			_minigame_rounds = MINIGAME_PROP_ROUNDS
			_configure_bar(MINIGAME_DARTS_SPEED, MINIGAME_DARTS_GOOD, MINIGAME_DARTS_GREEN)
		_:
			_minigame_rounds = MINIGAME_SERVE_ROUNDS
			_configure_bar(MINIGAME_SERVE_SPEED, MINIGAME_SERVE_GOOD, MINIGAME_SERVE_GREEN)
	_view_mode = ViewMode.MINIGAME
	_build_minigame_view(panel_title)
	_show_panel()


## Параметры полосы: скорость бегунка и ширины зон «хорошо» и «идеально».
func _configure_bar(speed: float, good_width: float, green_width: float) -> void:
	_minigame_speed = speed
	_minigame_good_width = good_width
	_minigame_green_width = green_width
	if _timing_bar == null:
		return
	_timing_bar.speed = _minigame_speed
	_timing_bar.good_width = _minigame_good_width
	_timing_bar.green_width = _minigame_green_width
	_timing_bar.reset()
	_timing_bar.visible = true
	_timing_bar.set_process(true)


## Экран мини-игры: заголовок, подсказка, полоса тайминга и кнопка удара.
func _build_minigame_view(panel_title: String) -> void:
	_clear_view()
	_title_label.text = panel_title
	_body_label.text = MINIGAME_HINT + "\n" + _minigame_progress_text()
	_add_button(MINIGAME_HIT_BUTTON, _handle_minigame_hit)
	_add_button(MINIGAME_CANCEL_BUTTON, close)


func _minigame_progress_text() -> String:
	return MINIGAME_PROGRESS_TEXT % [_minigame_round, _minigame_rounds, _minigame_score]


## Удар по полосе: попадание считается по расстоянию бегунка от центра.
func _handle_minigame_hit() -> void:
	if _minigame_kind == MinigameKind.NONE or _timing_bar == null:
		return
	var distance: float = absf(_timing_bar.cursor_pos - 0.5)
	var quality: int = 0
	if distance <= _minigame_green_width * 0.5:
		quality = 2
	elif distance <= _minigame_good_width * 0.5:
		quality = 1
	_minigame_last_quality = quality
	_minigame_score += quality
	if _minigame_round >= _minigame_rounds:
		_finish_minigame()
		return
	_minigame_round += 1
	_body_label.text = (
		MINIGAME_HINT
		+ "\n"
		+ _minigame_progress_text()
		+ " • "
		+ _quality_text(quality)
	)


func _quality_text(quality: int) -> String:
	if quality >= 2:
		return MINIGAME_PERFECT_TEXT
	if quality == 1:
		return MINIGAME_GOOD_TEXT
	return MINIGAME_MISS_TEXT


## Финальный удар: окно закрывается, результат уходит в заказ или в экономику дня.
func _finish_minigame() -> void:
	var kind: MinigameKind = _minigame_kind
	var score: int = _minigame_score
	var quality: int = _minigame_last_quality
	var npc: SaloonNpc = _active_npc
	var world_pos: Vector2 = _minigame_world_pos
	_reset_minigame_state()
	match kind:
		MinigameKind.SERVE_DRINK, MinigameKind.SERVE_FOOD:
			if npc != null and is_instance_valid(npc):
				npc.complete_order(quality)
		MinigameKind.PIANO:
			_payout_piano(score, world_pos)
		MinigameKind.DARTS:
			_payout_darts(score, world_pos)


## Пианино: чаевые 6 + 3 за очко, атмосфера 2 + очко, поток 0.07 + 0.03 за очко.
func _payout_piano(score: int, world_pos: Vector2) -> void:
	var cash: int = PIANO_CASH_BASE + score * PIANO_CASH_PER_POINT
	var mood: int = PIANO_MOOD_BASE + score
	var flow: float = PIANO_FLOW_BASE + float(score) * PIANO_FLOW_PER_POINT
	Global.complete_daily_minigame(MINIGAME_ID_PIANO, mood, flow, cash)
	_spawn_world_float_text(
		world_pos + MINIGAME_WORLD_TEXT_OFFSET,
		MINIGAME_RESULT_TEXT % [cash, mood, flow * 100.0],
		Global.PAL["brass"][0]
	)


## Дартс: ставки 5 + 2 за очко, атмосфера 1 + 0.8 за очко, поток 0.05 + 0.025 за очко.
func _payout_darts(score: int, world_pos: Vector2) -> void:
	var cash: int = DARTS_CASH_BASE + score * DARTS_CASH_PER_POINT
	var mood: int = DARTS_MOOD_BASE + int(round(float(score) * DARTS_MOOD_PER_POINT))
	var flow: float = DARTS_FLOW_BASE + float(score) * DARTS_FLOW_PER_POINT
	Global.complete_daily_minigame(MINIGAME_ID_DARTS, mood, flow, cash)
	_spawn_world_float_text(
		world_pos + MINIGAME_WORLD_TEXT_OFFSET,
		MINIGAME_RESULT_TEXT % [cash, mood, flow * 100.0],
		Global.PAL["brass"][0]
	)


## Отмена по Esc: штрафа нет, заказ у гостя просто ждёт следующего подхода.
func _cancel_minigame() -> void:
	_reset_minigame_state()


## Общий путь успеха и отмены: состояние сбрасывается, окно и модальный блок снимаются.
func _reset_minigame_state() -> void:
	_minigame_kind = MinigameKind.NONE
	_minigame_score = 0
	_minigame_last_quality = 0
	_minigame_round = 1
	_active_npc = null
	_minigame_world_pos = Vector2.ZERO
	if _timing_bar != null:
		_timing_bar.visible = false
		_timing_bar.set_process(false)
	_view_mode = ViewMode.NONE
	if _root != null:
		_root.visible = false
	Global.set_modal_open(false)

# ==================== ПИВНОЙ НАЛИВ ====================

## Подача стакана: оценка уходит в виджет, сигнал finished закроет окно.
func _on_beer_serve_pressed() -> void:
	if _beer_view != null and _beer_view.can_serve():
		_beer_view.try_serve()


## Виджет налил фидбек: качество уходит гостю, окно и модальный блок снимаются.
func _on_beer_minigame_finished(quality: int) -> void:
	var npc: SaloonNpc = _active_npc
	_reset_beer_state()
	if npc != null and is_instance_valid(npc):
		npc.complete_order(quality)


## Полный сброс пивного окна: Esc и фидбек закрывают его одинаково, без штрафа.
func _reset_beer_state() -> void:
	if _beer_view != null:
		_beer_view.visible = false
		_beer_view.stop_and_reset()
	_active_npc = null
	_view_mode = ViewMode.NONE
	if _root != null:
		_root.visible = false
	Global.set_modal_open(false)

# ==================== АВТОРСКИЙ ВИСКИ ====================

## Напиток выбран: заказ гостя закрывается, окно перестраивается в экран реакции.
func _on_whiskey_serve_requested(ingredient_id: String) -> void:
	if _active_npc == null or not is_instance_valid(_active_npc):
		close()
		return
	var res: Dictionary = _active_npc.complete_whiskey_order(ingredient_id)
	# Кнопка «Отмена» уходит: после подачи остаётся только «Продолжить».
	_clear_container(_button_box)
	if _whiskey_view != null:
		_whiskey_view.show_result(res)


## Игрок прочитал реакцию гостя: окно закрывается, модальный блок снимается.
func _on_whiskey_result_closed() -> void:
	_reset_whiskey_state()


## Сброс окна виски: Esc на выборе ничего не списывает, заказ остаётся у гостя.
func _reset_whiskey_state() -> void:
	if _whiskey_view != null:
		_whiskey_view.visible = false
	_active_npc = null
	_view_mode = ViewMode.NONE
	if _root != null:
		_root.visible = false
	Global.set_modal_open(false)

# ==================== ПОСТРОЕНИЕ UI ====================

## Собирает окно один раз: затемнение, панель с рамкой и колонку текста и кнопок.
func _build_ui() -> void:
	_root = Control.new()
	_root.name = "ModalRoot"
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)

	var dim: ColorRect = ColorRect.new()
	dim.name = "Dim"
	dim.color = DIM_COLOR
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	# CenterContainer держит панель по центру при любом размере окна.
	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.custom_minimum_size = Vector2(PANEL_MIN_WIDTH, 0.0)
	_panel.add_theme_stylebox_override("panel", _build_panel_style())
	center.add_child(_panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.name = "Padding"
	margin.add_theme_constant_override("margin_left", PANEL_PADDING)
	margin.add_theme_constant_override("margin_top", PANEL_PADDING)
	margin.add_theme_constant_override("margin_right", PANEL_PADDING)
	margin.add_theme_constant_override("margin_bottom", PANEL_PADDING)
	_panel.add_child(margin)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", COLUMN_SEPARATION)
	margin.add_child(column)
	_column = column

	_title_label = _make_label(FONT_SIZE_TITLE, TITLE_COLOR)
	_title_label.name = "Title"
	_column.add_child(_title_label)

	var divider: ColorRect = ColorRect.new()
	divider.name = "Divider"
	divider.color = DIVIDER_COLOR
	divider.custom_minimum_size = Vector2(0.0, DIVIDER_HEIGHT)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(divider)

	_body_label = _make_label(FONT_SIZE_BODY, TEXT_COLOR)
	_body_label.name = "Body"
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.custom_minimum_size = Vector2(TEXT_WIDTH, 0.0)
	_column.add_child(_body_label)

	# Полоса тайминга создаётся один раз: окна лишь показывают её и меняют параметры.
	_timing_bar = TimingBarView.new()
	_timing_bar.name = "TimingBar"
	_timing_bar.custom_minimum_size = Vector2(BAR_MIN_WIDTH, BAR_MIN_HEIGHT)
	_timing_bar.visible = false
	_timing_bar.set_process(false)
	_column.add_child(_timing_bar)

	# Пивной налив создаётся один раз: окна лишь показывают его и запускают заказ.
	_beer_view = BeerPourMinigame.new()
	_beer_view.name = "BeerPour"
	_beer_view.visible = false
	_beer_view.set_process(false)
	_beer_view.finished.connect(_on_beer_minigame_finished)
	_column.add_child(_beer_view)

	# Окно авторского виски создаётся один раз: заказы лишь перестраивают его содержимое.
	_whiskey_view = WhiskeyServeView.new()
	_whiskey_view.name = "WhiskeyServe"
	_whiskey_view.visible = false
	_whiskey_view.serve_requested.connect(_on_whiskey_serve_requested)
	_whiskey_view.finish_closed.connect(_on_whiskey_result_closed)
	_column.add_child(_whiskey_view)

	# Слот под настройки: меню паузы кладёт сюда подпись и слайдер масштаба интерфейса.
	_extra_box = VBoxContainer.new()
	_extra_box.name = "Extra"
	_extra_box.add_theme_constant_override("separation", COLUMN_SEPARATION)
	_column.add_child(_extra_box)

	_button_box = VBoxContainer.new()
	_button_box.name = "Buttons"
	_button_box.add_theme_constant_override("separation", COLUMN_SEPARATION)
	_column.add_child(_button_box)


## Тёмная панель с тёплой латунной рамкой и мягкой тенью.
func _build_panel_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = PANEL_FILL
	style.border_color = PANEL_FRAME
	style.set_border_width_all(BORDER_WIDTH)
	style.set_corner_radius_all(CORNER_RADIUS)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	style.shadow_size = 8
	return style


## Кнопка: деревянная плашка в латунной рамке, три состояния наведения.
func _build_button_style(fill: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = BUTTON_BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	return style


## Подпись окна: шрифт и цвет задаются темой, файлы шрифтов проекту не нужны.
func _make_label(font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## Добавляет кнопку в колонку: подпись, цвета и обработчик задаёт экран окна.
func _add_button(text: String, action: Callable) -> void:
	if _button_box == null:
		return
	_button_box.add_child(_make_compact_button(text, action))


## Компактная кнопка в деревянной плашке: одна на все окна, включая ряды выдачи патронов.
func _make_compact_button(text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", FONT_SIZE_BUTTON)
	button.add_theme_color_override("font_color", BUTTON_TEXT)
	button.add_theme_color_override("font_hover_color", BUTTON_TEXT_HOVER)
	button.add_theme_stylebox_override("normal", _build_button_style(BUTTON_FILL))
	button.add_theme_stylebox_override("hover", _build_button_style(BUTTON_FILL_HOVER))
	button.add_theme_stylebox_override("pressed", _build_button_style(BUTTON_FILL_PRESSED))
	button.pressed.connect(action)
	return button


## Очищает экран окна: слоты настроек и кнопки снимаются сразу, иначе старый набор мигал бы кадр.
func _clear_view() -> void:
	if _body_label != null:
		_body_label.text = ""
	# Пивной виджет живёт в колонке постоянно: любое другое окно обязано его спрятать.
	if _beer_view != null and _view_mode != ViewMode.BEER_POUR:
		_beer_view.visible = false
		_beer_view.set_process(false)
	# Окно виски живёт в колонке постоянно: любой другой экран обязан его спрятать.
	if _whiskey_view != null and _view_mode != ViewMode.WHISKEY_SERVE:
		_whiskey_view.visible = false
	_scale_value_label = null
	_ui_scale_slider = null
	_slowmo_labels.clear()
	_clear_container(_extra_box)
	_clear_container(_button_box)


## Убирает все дочерние узлы контейнера: слоты переиспользуются разными окнами.
func _clear_container(box: VBoxContainer) -> void:
	if box == null:
		return
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


## Слайдер и подпись масштаба: HUD и оверлей перезарядки слушают Global.ui_scale_changed.
func _add_scale_controls() -> void:
	if _extra_box == null:
		return
	_scale_value_label = _make_label(FONT_SIZE_BODY, TEXT_COLOR)
	_scale_value_label.name = "UiScaleValue"
	_scale_value_label.text = UI_SCALE_LABEL_TEXT % int(round(Global.ui_scale * 100.0))
	_extra_box.add_child(_scale_value_label)

	var slider: HSlider = HSlider.new()
	slider.name = "UiScaleSlider"
	slider.min_value = Global.UI_SCALE_MIN
	slider.max_value = Global.UI_SCALE_MAX
	slider.step = Global.UI_SCALE_STEP
	slider.value = Global.ui_scale
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size = Vector2(TEXT_WIDTH, 0.0)
	# Тяга слайдера сразу пересчитывает масштаб: подпись обновляется без перестройки окна.
	slider.value_changed.connect(_on_ui_scale_slider_changed)
	_ui_scale_slider = slider
	_extra_box.add_child(slider)


## Четыре ползунка слоу-мо: длительность, мир, герой и мягкость отдачи с инерцией.
func _add_slowmo_controls() -> void:
	if _extra_box == null:
		return
	_slowmo_labels.clear()
	_add_slowmo_slider(
		FIELD_SLOWMO_DURATION,
		SLOWMO_DURATION_MIN,
		SLOWMO_DURATION_MAX,
		SLOWMO_DURATION_STEP,
		Global.slowmo_duration
	)
	_add_slowmo_slider(
		FIELD_SLOWMO_WORLD_SCALE,
		SLOWMO_WORLD_MIN,
		SLOWMO_WORLD_MAX,
		SLOWMO_WORLD_STEP,
		Global.slowmo_world_scale
	)
	_add_slowmo_slider(
		FIELD_SLOWMO_PLAYER_SCALE,
		SLOWMO_PLAYER_MIN,
		SLOWMO_PLAYER_MAX,
		SLOWMO_PLAYER_STEP,
		Global.slowmo_player_scale
	)
	_add_slowmo_slider(
		FIELD_SLOWMO_HANDLING_MULT,
		SLOWMO_HANDLING_MIN,
		SLOWMO_HANDLING_MAX,
		SLOWMO_HANDLING_STEP,
		Global.slowmo_handling_mult
	)


## Ползунок с подписью текущего значения: тяга пишет прямо в поле Global без кнопки «применить».
func _add_slowmo_slider(
	field: StringName,
	min_value: float,
	max_value: float,
	step_value: float,
	current: float
) -> void:
	if _extra_box == null:
		return
	var value_label: Label = _make_label(FONT_SIZE_BODY, TEXT_COLOR)
	value_label.name = "SlowmoLabel_%s" % String(field)
	value_label.text = _slowmo_label_text(field, current)
	_extra_box.add_child(value_label)
	_slowmo_labels[field] = value_label

	var slider: HSlider = HSlider.new()
	slider.name = "SlowmoSlider_%s" % String(field)
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step_value
	slider.value = current
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size = Vector2(TEXT_WIDTH, 0.0)
	# Подключение после установки значения: окно не должно ловить ложный сигнал открытия.
	slider.value_changed.connect(_on_slowmo_slider_changed.bind(field))
	_extra_box.add_child(slider)


## Подпись ползунка: проценты берутся у отдачи, остальные поля — в своих единицах.
func _slowmo_label_text(field: StringName, value: float) -> String:
	var format_value: Variant = SLOWMO_LABEL_FORMATS.get(field, null)
	if not (format_value is String):
		return "%.2f" % value
	var format_text: String = str(format_value)
	if field == FIELD_SLOWMO_HANDLING_MULT:
		return format_text % int(round(value * TUNING_SLOWMO_HANDLING_PERCENT))
	return format_text % value


## Два ряда по три кнопки: обычные, бронебойные и зажигательные для револьвера и винтовки.
func _add_debug_ammo_controls() -> void:
	if _extra_box == null:
		return
	_add_ammo_row("revolver", TUNING_AMMO_REV_STANDARD, TUNING_AMMO_REV_AP, TUNING_AMMO_REV_INCENDIARY)
	_add_ammo_row("rifle", TUNING_AMMO_RIFLE_STANDARD, TUNING_AMMO_RIFLE_AP, TUNING_AMMO_RIFLE_INCENDIARY)


## Ряд выдачи патронов одного ствола: три кнопки делят ширину панели поровну.
func _add_ammo_row(
	ammo_type: String,
	standard_text: String,
	ap_text: String,
	incendiary_text: String
) -> void:
	if _extra_box == null:
		return
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "AmmoRow_%s" % ammo_type
	row.add_theme_constant_override("separation", COLUMN_SEPARATION)
	_extra_box.add_child(row)
	var buttons: Array[Button] = [
		_make_compact_button(
			standard_text,
			_on_debug_ammo.bind(ammo_type, Global.AMMO_KIND_STANDARD)
		),
		_make_compact_button(ap_text, _on_debug_ammo.bind(ammo_type, Global.AMMO_KIND_AP)),
		_make_compact_button(
			incendiary_text,
			_on_debug_ammo.bind(ammo_type, Global.AMMO_KIND_INCENDIARY)
		),
	]
	for button: Button in buttons:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)


## Ползунок сдвинулся: поле Global меняется в реальном времени, подпись догоняет без перестройки.
func _on_slowmo_slider_changed(value: float, field: StringName) -> void:
	if field == FIELD_SLOWMO_DURATION:
		Global.slowmo_duration = value
	elif field == FIELD_SLOWMO_WORLD_SCALE:
		Global.slowmo_world_scale = value
	elif field == FIELD_SLOWMO_PLAYER_SCALE:
		Global.slowmo_player_scale = value
	elif field == FIELD_SLOWMO_HANDLING_MULT:
		Global.slowmo_handling_mult = value
	_refresh_slowmo_label(field, value)
	Global.stats_changed.emit()


## Подпись ползунка: значение берётся из самого слайдера, словарь хранит только Label.
func _refresh_slowmo_label(field: StringName, value: float) -> void:
	var raw: Variant = _slowmo_labels.get(field, null)
	if raw == null:
		return
	var label: Label = raw as Label
	if label == null or not is_instance_valid(label):
		return
	label.text = _slowmo_label_text(field, value)


## Выдача партии патронов из меню паузы: сводка обновляется сразу после пополнения.
func _on_debug_ammo(ammo_type: String, ammo_kind: String) -> void:
	Global.add_ammo_rounds(ammo_type, SPECIAL_BUNDLE, ammo_kind)
	if _body_label != null:
		_body_label.text = _ammo_status_text()


## Порох за покупку патронов: короткая всплывашка подтверждает, что добавка пришла.
func _award_ammo_gunpowder() -> void:
	Global.add_ingredient("gunpowder", GUNPOWDER_PER_AMMO_BUY)
	_spawn_float_text(
		GUNPOWDER_FLOAT_TEXT % GUNPOWDER_PER_AMMO_BUY,
		Global.PAL["brass"][0]
	)


## Тестовая выдача ингредиентов: по +2 каждой позиции, сводка обновляется сразу.
func _on_debug_give_ingredients() -> void:
	Global.add_all_ingredients(DEBUG_GIVE_INGREDIENTS_AMOUNT)
	if _body_label != null:
		_body_label.text = _ammo_status_text() + "\n\n" + _ingredient_status_text()
	_spawn_float_text(
		DEBUG_GIVE_INGREDIENTS_FLOAT % DEBUG_GIVE_INGREDIENTS_AMOUNT,
		Global.PAL["brass"][0]
	)


## Запас ингредиентов виски одной строкой: после тестовой выдачи видны все девять позиций.
func _ingredient_status_text() -> String:
	var counts: PackedStringArray = PackedStringArray()
	for ingredient_id: String in Global.WHISKEY_INGREDIENT_ORDER:
		var raw: Variant = Global.WHISKEY_INGREDIENTS.get(ingredient_id, null)
		var ing_name: String = ingredient_id
		if raw is Dictionary:
			var ing: Dictionary = raw
			ing_name = String(ing.get("name", ingredient_id))
		counts.append("%s: %d" % [ing_name, Global.get_ingredient_count(ingredient_id)])
	return "Ингредиенты (виски): %s" % " | ".join(counts)


## Полная бутылка слоу-мо: заряды и откат возвращаются в строй, сводка подтверждает сделку.
func _on_reset_slowmo_cooldown() -> void:
	Global.reset_slowmo_cooldown()
	if _body_label != null:
		_body_label.text = _ammo_status_text()


## Заводские настройки слоу-мо: окно перерисовывается, ползунки встают на дефолты.
func _on_reset_slowmo_defaults() -> void:
	Global.reset_slowmo_tuning_defaults()
	open_debug_tuning_menu()


## Слайдер сдвинулся: Global округляет значение по шагу, подпись показывает итог.
func _on_ui_scale_slider_changed(value: float) -> void:
	Global.set_ui_scale(value)
	_refresh_scale_label()


## Сброс к заводскому масштабу: слайдер и подпись встают на место без лишнего сигнала.
func _on_reset_ui_scale() -> void:
	Global.set_ui_scale(Global.UI_SCALE_DEFAULT)
	if _ui_scale_slider != null and is_instance_valid(_ui_scale_slider):
		_ui_scale_slider.set_value_no_signal(Global.ui_scale)
	_refresh_scale_label()


## Подпись масштаба: проценты берутся из Global, чтобы слайдер и HUD не расходились.
func _refresh_scale_label() -> void:
	if _scale_value_label == null or not is_instance_valid(_scale_value_label):
		return
	_scale_value_label.text = UI_SCALE_LABEL_TEXT % int(round(Global.ui_scale * 100.0))


## Показ окна и включение модального режима: герой, оружие и прицел замирают.
func _show_panel() -> void:
	if _root == null:
		return
	_root.visible = true
	Global.set_modal_open(true)


## [J]: из мира открывает журнал, из журнала закрывает его; чужие окна не трогает.
func _handle_journal_key() -> void:
	if _view_mode == ViewMode.JOURNAL:
		close()
		return
	if Global.ui_modal_open:
		return
	open_journal()


## Покупка: true — деньги списаны; иначе герой видит отказ прямо в мире.
func _try_pay(price: int) -> bool:
	if Global.spend_money(price):
		return true
	_spawn_float_text("НЕ ХВАТАЕТ ДЕНЕГ", Global.PAL["blood"][0])
	return false


## Всплывающий текст у героя: покупка и награда видны без взгляда на HUD.
func _spawn_float_text(text: String, color: Color) -> void:
	if not is_inside_tree():
		return
	var vfx: VfxManager = get_tree().get_first_node_in_group(GROUP_VFX) as VfxManager
	if vfx == null:
		return
	var anchor: Vector2 = FLOAT_TEXT_OFFSET
	var player: Player = _player()
	if player != null:
		anchor += player.global_position
	else:
		var camera: Camera2D = get_viewport().get_camera_2d()
		if camera != null:
			anchor += camera.global_position
	vfx.spawn_float_text(anchor, text, color)


## Всплывающий текст в конкретной точке мира: итог мини-игры виден у самой мебели.
func _spawn_world_float_text(world_pos: Vector2, text: String, color: Color) -> void:
	if not is_inside_tree():
		return
	var vfx: VfxManager = get_tree().get_first_node_in_group(GROUP_VFX) as VfxManager
	if vfx == null:
		return
	vfx.spawn_float_text(world_pos, text, color)


## Герой из группы "player": оверлей не держит ссылок на узлы сцены.
func _player() -> Player:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(GROUP_PLAYER) as Player


## Контроллер оружия героя: по нему [Esc] решает, закрывать барабан или открывать паузу.
func _active_weapon_controller() -> WeaponController:
	var player: Player = _player()
	if player == null:
		return null
	return _find_weapon_controller(player)


## Контроллер ищется рекурсивно: вложенность узлов героя меню паузы не ломает.
func _find_weapon_controller(parent: Node) -> WeaponController:
	for child in parent.get_children():
		var candidate: WeaponController = child as WeaponController
		if candidate != null:
			return candidate
		var nested: WeaponController = _find_weapon_controller(child)
		if nested != null:
			return nested
	return null

# ==================== ВНУТРЕННИЕ КЛАССЫ ====================

## Полоса тайминга: тёмная дорожка, жёлтая зона «хорошо», зелёная «идеально» и бегунок.
class TimingBarView:
	extends Control

	## Внутренний отступ дорожки, ширина бегунка и его выступ за дорожку, px.
	const TRACK_INSET: float = 2.0
	const RUNNER_WIDTH: float = 6.0
	const RUNNER_OVERHANG: float = 3.0
	## Цвета литералами: палитра Global грузится в рантайме и в const не входит.
	const COLOR_FRAME: Color = Color(0.0784314, 0.0588235, 0.0470588, 1.0)
	const COLOR_TRACK: Color = Color(0.16, 0.1529412, 0.1490196, 1.0)
	const COLOR_GOOD: Color = Color(0.8901961, 0.7529412, 0.4078431, 0.55)
	const COLOR_GREEN: Color = Color(0.5568627, 0.6313725, 0.3921569, 0.85)
	const COLOR_RUNNER: Color = Color(0.9803922, 0.9019608, 0.7215686, 1.0)

	## Скорость хода бегунка, герц, и ширины зон в долях полосы.
	var speed: float = 1.15
	var good_width: float = 0.34
	var green_width: float = 0.14
	## Текущее положение бегунка: 0.0 — левый край, 1.0 — правый.
	var cursor_pos: float = 0.5
	## Фаза хода: по ней считается плавное движение туда-сюда.
	var _phase: float = PI * 0.5

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_phase += delta * speed
		# Косинус даёт плавный разворот на краях вместо рывка пилы.
		cursor_pos = 0.5 - 0.5 * cos(_phase * TAU)
		queue_redraw()

	func _draw() -> void:
		var rect: Rect2 = Rect2(Vector2.ZERO, size)
		draw_rect(rect, COLOR_FRAME)
		var track: Rect2 = rect.grow(-TRACK_INSET)
		draw_rect(track, COLOR_TRACK)
		var center_x: float = track.position.x + track.size.x * 0.5
		var good_rect: Rect2 = Rect2(
			Vector2(center_x - track.size.x * good_width * 0.5, track.position.y),
			Vector2(track.size.x * good_width, track.size.y)
		)
		draw_rect(good_rect, COLOR_GOOD)
		var green_rect: Rect2 = Rect2(
			Vector2(center_x - track.size.x * green_width * 0.5, track.position.y),
			Vector2(track.size.x * green_width, track.size.y)
		)
		draw_rect(green_rect, COLOR_GREEN)
		var runner_x: float = track.position.x + track.size.x * cursor_pos
		draw_rect(
			Rect2(
				Vector2(runner_x - RUNNER_WIDTH * 0.5, track.position.y - RUNNER_OVERHANG),
				Vector2(RUNNER_WIDTH, track.size.y + RUNNER_OVERHANG * 2.0)
			),
			COLOR_RUNNER
		)

	## Сброс бегунка в центр: каждый раунд начинается с нового хода.
	func reset() -> void:
		_phase = PI * 0.5
		cursor_pos = 0.5

