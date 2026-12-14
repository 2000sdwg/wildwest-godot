class_name CombatHUD
extends CanvasLayer
## CombatHUD — компактная боевая панель: ствол в руках, каморы барабана, резерв патронов
## и состояние механизма (взвод, перезарядка, упор в стену). Данные читает напрямую
## у Player и WeaponController, поэтому панель не требует сигналов и отдельной сцены.

# ==================== КОНСТАНТЫ ====================
## Группа, по которой ищется герой, если ссылки не заданы в инспекторе.
const GROUP_PLAYER: StringName = &"player"
## Слой HUD: панель обязана оказаться выше любого внутриигрового слоя.
const LAYER_HUD: int = 10

# ==================== ЭКСПОРТ ====================
## Герой, чей бой показывается. Пусто — ищется в группе "player".
@export var player: Player = null
## Контроллер оружия героя. Пусто — берётся первый WeaponController среди детей героя.
@export var weapon_controller: WeaponController = null

# ==================== СЛУЖЕБНОЕ ====================
## Корневой Control на весь экран: от его размера считаются якоря панели и плашки.
var _hud_root: Control = null
## Панель создаётся кодом: в сцене HUD — один CanvasLayer без вложенных узлов.
var _panel: PanelView = null
## Плашка часов и состояния мира в левом верхнем углу экрана.
var _world_plate: WorldPlate = null
## Плашка смерти по центру экрана: видна только пока герой лежит.
var _death_overlay: DeathOverlay = null
## Виджет тактической перезарядки: барабан/труба по центру, живёт в реальном времени.
var _reload_overlay: TacticalReloadOverlay = null
## Холодная бирюзовая виньетка слоу-мо: лежит под панелью и не замутняет центр.
var _slowmo_vignette: SlowmoVignette = null
## Индикатор замедления в виде бутылки виски: справа от боевой панели.
var _slowmo_bottle: SlowmoBottleView = null


func _ready() -> void:
	# Слой и видимость задаются кодом: сцена не должна уметь спрятать боевую панель.
	visible = true
	layer = LAYER_HUD
	_resolve_refs()
	# Слайдер масштаба в меню паузы шлёт сигнал: панели остаются компактными и читаемыми.
	if not Global.ui_scale_changed.is_connected(_on_ui_scale_changed):
		Global.ui_scale_changed.connect(_on_ui_scale_changed)
	_build_panel()
	_apply_ui_scale(Global.ui_scale)


## Масштаб интерфейса пришёл из паузы: обе панели пересчитывают свой размер без пересборки.
func _on_ui_scale_changed(new_scale: float) -> void:
	_apply_ui_scale(new_scale)


## Прижимает панели к углам экрана при любом масштабе: масштабируется геометрия и кегль,
## а не Control.scale — иначе пиксельный текст рендерится в буфер и приходит мыльным.
func _apply_ui_scale(scale_val: float) -> void:
	var s: float = clampf(scale_val, Global.UI_SCALE_MIN, Global.UI_SCALE_MAX)
	if _world_plate != null and is_instance_valid(_world_plate):
		# Поворот и масштаб остаются единичными: текст рисуется в целевом кегле.
		_world_plate.pivot_offset = Vector2.ZERO
		_world_plate.scale = Vector2.ONE
		_world_plate.ui_scale = s
		_world_plate.offset_left = roundf(WorldPlate.PLATE_MARGIN * s)
		_world_plate.offset_top = roundf(WorldPlate.PLATE_MARGIN * s)
		_world_plate.offset_right = _world_plate.offset_left + roundf(WorldPlate.PLATE_SIZE.x * s)
		_world_plate.offset_bottom = _world_plate.offset_top + roundf(WorldPlate.PLATE_SIZE.y * s)
		_world_plate.queue_redraw()
	if _panel != null and is_instance_valid(_panel):
		# Точка роста — левый нижний угол панели: она остаётся прижатой к краю экрана.
		_panel.pivot_offset = Vector2.ZERO
		_panel.scale = Vector2.ONE
		_panel.ui_scale = s
		_panel.offset_left = roundf(PanelView.PANEL_MARGIN * s)
		_panel.offset_bottom = -roundf(PanelView.PANEL_MARGIN * s)
		_panel.offset_top = _panel.offset_bottom - roundf(PanelView.PANEL_SIZE.y * s)
		_panel.offset_right = _panel.offset_left + roundf(PanelView.PANEL_SIZE.x * s)
		_panel.queue_redraw()
	if _slowmo_bottle != null and is_instance_valid(_slowmo_bottle):
		# Бутылка стоит справа от боевой панели на её нижней линии: масштаб тот же, нативный.
		_slowmo_bottle.pivot_offset = Vector2.ZERO
		_slowmo_bottle.scale = Vector2.ONE
		_slowmo_bottle.ui_scale = s
		_slowmo_bottle.offset_left = roundf(
			(PanelView.PANEL_MARGIN + PanelView.PANEL_SIZE.x + SlowmoBottleView.PANEL_GAP) * s
		)
		_slowmo_bottle.offset_bottom = -roundf(PanelView.PANEL_MARGIN * s)
		_slowmo_bottle.offset_top = (
			_slowmo_bottle.offset_bottom
			- roundf(SlowmoBottleView.BOTTLE_PANEL_SIZE.y * s)
		)
		_slowmo_bottle.offset_right = (
			_slowmo_bottle.offset_left
			+ roundf(SlowmoBottleView.BOTTLE_PANEL_SIZE.x * s)
		)
		_slowmo_bottle.queue_redraw()


func _process(_delta: float) -> void:
	# Герой попадает в группу в своём _ready, а после возрождения ссылки мертвы —
	# пока они не готовы, HUD ищет их заново вместо того, чтобы остаться пустым.
	if not _refs_ready():
		_resolve_refs()
		_sync_panel_refs()
	if _panel != null:
		_panel.queue_redraw()
	if _world_plate != null:
		_world_plate.queue_redraw()
	_sync_slowmo_bottle()
	_sync_death_overlay()


## Бутылка слоу-мо видна только при открытой прогрессии: закрытый эффект не маячит на HUD.
func _sync_slowmo_bottle() -> void:
	if _slowmo_bottle == null or not is_instance_valid(_slowmo_bottle):
		return
	_slowmo_bottle.visible = Global.slowmo_unlocked
	if _slowmo_bottle.visible:
		_slowmo_bottle.queue_redraw()

# ==================== СЛУЖЕБНОЕ ====================

## Ссылки годны, только пока узлы живы: перезагрузка сцены делает старые ссылки мёртвыми.
func _refs_ready() -> bool:
	if player == null or not is_instance_valid(player):
		return false
	if weapon_controller == null or not is_instance_valid(weapon_controller):
		return false
	return true


## Ищет героя в группе, а его контроллер оружия — среди детей героя.
func _resolve_refs() -> void:
	if player != null and not is_instance_valid(player):
		player = null
	if weapon_controller != null and not is_instance_valid(weapon_controller):
		weapon_controller = null
	if player == null:
		player = get_tree().get_first_node_in_group(GROUP_PLAYER) as Player
	if player == null:
		return
	if weapon_controller == null:
		weapon_controller = _find_weapon_controller(player)


## Контроллер оружия ищется рекурсивно: вложенность узлов героя HUD не ломает.
func _find_weapon_controller(parent: Node) -> WeaponController:
	for child in parent.get_children():
		var candidate: WeaponController = child as WeaponController
		if candidate != null:
			return candidate
		var nested: WeaponController = _find_weapon_controller(child)
		if nested != null:
			return nested
	return null


func _sync_panel_refs() -> void:
	if _panel != null:
		_panel.player = player
		_panel.weapon_controller = weapon_controller
	if _reload_overlay != null:
		_reload_overlay.player = player
		_reload_overlay.weapon_controller = weapon_controller


## Создаёт полноэкранный Control и набивает его панелью и плашкой смерти.
func _build_panel() -> void:
	if _panel != null:
		return
	_build_hud_root()
	if _hud_root == null:
		return

	# Виньетка слоу-мо создаётся первой: она лежит под панелями и не закрывает бой.
	_build_slowmo_vignette()

	_panel = PanelView.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.anchor_left = 0.0
	_panel.anchor_top = 1.0
	_panel.anchor_right = 0.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = PanelView.PANEL_MARGIN
	_panel.offset_top = -(PanelView.PANEL_SIZE.y + PanelView.PANEL_MARGIN)
	_panel.offset_right = PanelView.PANEL_MARGIN + PanelView.PANEL_SIZE.x
	_panel.offset_bottom = -PanelView.PANEL_MARGIN
	_sync_panel_refs()
	_hud_root.add_child(_panel)
	_build_slowmo_bottle()
	_apply_ui_scale(Global.ui_scale)

	# Виджет перезарядки лежит поверх панели, но под экраном смерти: смерть важнее.
	_reload_overlay = TacticalReloadOverlay.new()
	_reload_overlay.name = "TacticalReloadOverlay"
	_reload_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reload_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reload_overlay.visible = false
	_hud_root.add_child(_reload_overlay)
	_sync_panel_refs()

	_death_overlay = DeathOverlay.new()
	_death_overlay.name = "DeathOverlay"
	_death_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_death_overlay.visible = false
	_hud_root.add_child(_death_overlay)

	_build_world_plate()


## Плашка мира: прижата к левому верхнему углу, чтобы не спорить с боевой панелью.
func _build_world_plate() -> void:
	if _world_plate != null or _hud_root == null:
		return
	_world_plate = WorldPlate.new()
	_world_plate.name = "WorldPlate"
	_world_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_plate.anchor_left = 0.0
	_world_plate.anchor_top = 0.0
	_world_plate.anchor_right = 0.0
	_world_plate.anchor_bottom = 0.0
	_world_plate.offset_left = WorldPlate.PLATE_MARGIN
	_world_plate.offset_top = WorldPlate.PLATE_MARGIN
	_world_plate.offset_right = WorldPlate.PLATE_MARGIN + WorldPlate.PLATE_SIZE.x
	_world_plate.offset_bottom = WorldPlate.PLATE_MARGIN + WorldPlate.PLATE_SIZE.y
	_hud_root.add_child(_world_plate)
	_apply_ui_scale(Global.ui_scale)


## Корень HUD на весь экран: без него якоря панели считаются от пустого CanvasLayer
## и панель уезжает при смене разрешения или режима окна.
func _build_hud_root() -> void:
	if _hud_root != null and is_instance_valid(_hud_root):
		return
	_hud_root = Control.new()
	_hud_root.name = "HudRoot"
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_hud_root)


## Виньетка на весь экран: холодная бирюза по краям, центр остаётся чистым для боя.
func _build_slowmo_vignette() -> void:
	if _slowmo_vignette != null or _hud_root == null:
		return
	_slowmo_vignette = SlowmoVignette.new()
	_slowmo_vignette.name = "SlowmoVignette"
	_slowmo_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slowmo_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.add_child(_slowmo_vignette)


## Бутылка виски: прижата к нижнему краю справа от боевой панели, масштаб — нативный.
func _build_slowmo_bottle() -> void:
	if _slowmo_bottle != null or _hud_root == null:
		return
	_slowmo_bottle = SlowmoBottleView.new()
	_slowmo_bottle.name = "SlowmoBottle"
	_slowmo_bottle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slowmo_bottle.anchor_left = 0.0
	_slowmo_bottle.anchor_top = 1.0
	_slowmo_bottle.anchor_right = 0.0
	_slowmo_bottle.anchor_bottom = 1.0
	_slowmo_bottle.visible = Global.slowmo_unlocked
	_hud_root.add_child(_slowmo_bottle)
	_apply_ui_scale(Global.ui_scale)


## Плашка смерти живёт по флагу героя: HUD не заводит собственного состояния боя.
func _sync_death_overlay() -> void:
	if _death_overlay == null:
		return
	var dead: bool = player != null and is_instance_valid(player) and player.is_dead
	_death_overlay.visible = dead
	if dead:
		_death_overlay.queue_redraw()

# ==================== ПАНЕЛЬ ====================

## Панель рисует себя сама: HUD не тянет за собой отдельную сцену и файлы шрифтов.
class PanelView:
	extends Control

	## Размер панели и отступ от краёв экрана, px: панель прижата к левому нижнему углу.
	const PANEL_SIZE: Vector2 = Vector2(360.0, 108.0)
	const PANEL_MARGIN: float = 12.0
	## Внутренние отступы и базовые линии строк, px.
	const PANEL_PADDING: float = 8.0
	const TITLE_BASELINE: float = 18.0
	const DIVIDER_Y: float = 24.0
	const CHAMBER_TOP: float = 30.0
	const STATUS_BASELINE: float = 58.0
	const HP_BAR_TOP: float = 68.0
	const HP_BAR_SIZE: Vector2 = Vector2(156.0, 10.0)
	const HP_TEXT_GAP: float = 8.0
	const HP_TEXT_LIFT: float = 9.0
	const STATS_BASELINE: float = 98.0
	## Подсказки управления переехали в меню паузы: на HUD осталась только его клавиша.
	const MENU_HINT_TEXT: String = "[Esc] Меню"
	## Пиктограмма патрона, шаг между слотами и головка пули, px.
	const CHAMBER_SIZE: Vector2 = Vector2(18.0, 12.0)
	const CHAMBER_GAP: float = 4.0
	const CHAMBER_BULLET_RADIUS: float = 2.0
	## Кегль строк панели, px.
	const FONT_SIZE_TITLE: int = 13
	const FONT_SIZE_STATUS: int = 12
	const FONT_SIZE_HINT: int = 11
	## Названия стволов для шапки панели.
	const WEAPON_TITLES: Dictionary = {
		"walker": "Walker",
		"lightning": "Lightning",
		"winchester": "Winchester",
		"fists": "Кулаки",
	}
	## Цвета сняты с Global.PAL, чтобы панель не выбивалась из общей палитры игры.
	## Литералы вместо Color.html(): палитра грузится в рантайме и в const-выражение не входит.
	const COLOR_FRAME: Color = Color(0.0784314, 0.0588235, 0.0470588)        # PAL outline #140f0c
	const COLOR_FILL: Color = Color(0.055, 0.075, 0.094, 0.88)               # PAL cloth, под ночь
	const COLOR_TITLE: Color = Color(0.9490196, 0.8549020, 0.5686275)        # PAL brass[0] #f2da91
	const COLOR_RESERVE: Color = Color(0.7294118, 0.7137255, 0.6745098)      # PAL steelLight[1]
	const COLOR_DIVIDER: Color = Color(0.6784314, 0.5098039, 0.1960784)      # PAL brass[2] #ad8232
	const COLOR_LIVE_CASE: Color = Color(0.8392157, 0.6823529, 0.3215686)    # PAL brass[1] #d6ae52
	const COLOR_LIVE_BULLET: Color = Color(0.7215686, 0.7058824, 0.6784314)  # PAL lead[0] #b8b4ad
	## Спецпатроны: цвета те же, что в TacticalReloadOverlay — тип читается и на панели.
	const COLOR_AP_CASE: Color = Color(0.4392157, 0.4705882, 0.5098039)
	const COLOR_AP_BULLET: Color = Color(0.4196078, 0.7843137, 0.8784314)
	const COLOR_ING_CASE: Color = Color(0.6784314, 0.5098039, 0.1960784)
	const COLOR_ING_BULLET: Color = Color(0.9098039, 0.3215686, 0.1411765)
	const COLOR_SPENT: Color = Color(0.4705882, 0.3372549, 0.1137255)        # PAL brass[3] #78561d
	const COLOR_EMPTY: Color = Color(0.1607843, 0.1529412, 0.1490196)        # PAL lead[4] #292726
	const COLOR_READY: Color = Color(0.5568627, 0.6313725, 0.3921569)        # PAL foliage[0]
	const COLOR_NEED_COCK: Color = Color(0.7882353, 0.1411765, 0.1098039)    # PAL blood[0] #c9241c
	const COLOR_RELOAD: Color = Color(0.8901961, 0.7529412, 0.4078431)       # PAL grass[0] #e3c068
	const COLOR_BLOCKED: Color = Color(0.93, 0.49, 0.08, 1.0)                # оранжевый, как риски упора
	const COLOR_HINT: Color = Color(0.5450980, 0.5333333, 0.5019608)         # PAL steelLight[2] #8b8880
	## Полоса здоровья: зелёный > 50%, жёлтый 25..50%, красный < 25%.
	const COLOR_HP_HIGH: Color = Color(0.5568627, 0.6313725, 0.3921569)       # PAL foliage[0]
	const COLOR_HP_MID: Color = Color(0.8901961, 0.7529412, 0.4078431)        # PAL grass[0]
	const COLOR_HP_LOW: Color = Color(0.7882353, 0.1411765, 0.1098039)        # PAL blood[0]
	const COLOR_HP_BACK: Color = Color(0.1607843, 0.1529412, 0.1490196)       # PAL lead[4]
	const COLOR_MONEY: Color = Color(0.9490196, 0.8549020, 0.5686275)         # PAL brass[0]
	## Группа бандитов: счётчик живых врагов считается по ней.
	const GROUP_BANDITS: StringName = &"bandits"

	## Герой, чьё состояние показывается. Заполняет CombatHUD.
	var player: Player = null
	## Контроллер оружия героя. Заполняет CombatHUD.
	var weapon_controller: WeaponController = null
	## Масштаб интерфейса: геометрия и кегль считаются нативно, без Control.scale.
	var ui_scale: float = Global.UI_SCALE_DEFAULT

	## Геометрия панели: базовый px, умноженный на масштаб и округлённый до пикселя.
	func _s(v: float) -> float:
		return roundf(v * ui_scale)

	## Кегль шрифта: минимум 9 px, иначе пиксельный текст расплывается в кашу.
	func _fs(base_px: int) -> int:
		return maxi(9, int(roundf(float(base_px) * ui_scale)))

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		_draw_background()
		_draw_title(font)
		_draw_chambers()
		_draw_status(font)
		_draw_health(font)
		_draw_stats(font)

	# ==================== СЛУЖЕБНОЕ ====================

	func _draw_background() -> void:
		var rect: Rect2 = Rect2(Vector2.ZERO, size)
		var padding: float = _s(PANEL_PADDING)
		draw_rect(rect, COLOR_FRAME)
		draw_rect(rect.grow(-1.0), COLOR_FILL)
		draw_line(
			Vector2(padding, _s(DIVIDER_Y)),
			Vector2(size.x - padding, _s(DIVIDER_Y)),
			COLOR_DIVIDER,
			1.0
		)


	## Шапка: название ствола слева, резерв патронов справа.
	func _draw_title(font: Font) -> void:
		var padding: float = _s(PANEL_PADDING)
		var baseline: float = _s(TITLE_BASELINE)
		var font_size: int = _fs(FONT_SIZE_TITLE)
		draw_string(
			font,
			Vector2(padding, baseline),
			_weapon_title(),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			COLOR_TITLE
		)
		var reserve_text: String = _reserve_text()
		if reserve_text.is_empty():
			return
		var reserve_width: float = font.get_string_size(
			reserve_text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size
		).x
		draw_string(
			font,
			Vector2(size.x - padding - reserve_width, baseline),
			reserve_text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			COLOR_RESERVE
		)


	## Шапка панели: со шваброй в руках ствола нет — заголовок честно говорит об уборке.
	func _weapon_title() -> String:
		if Global.has_mop_equipped:
			return "Швабра"
		if weapon_controller == null:
			return "НЕТ ОРУЖИЯ"
		var weapon_id: String = weapon_controller.get_active_weapon_id()
		return str(WEAPON_TITLES.get(weapon_id, weapon_id.to_upper()))


	## Резерв патронов: у швабры и кулаков патронов нет, строка остаётся пустой.
	func _reserve_text() -> String:
		if Global.has_mop_equipped or weapon_controller == null:
			return ""
		if weapon_controller.get_active_weapon_id() == "fists":
			return ""
		var weapon: Dictionary = Global.get_weapon_definition(weapon_controller.get_active_weapon_id())
		var ammo_type: String = str(weapon.get("ammo_type", "none"))
		if ammo_type == "none":
			return ""
		# Спецпатроны показываются отдельными цифрами: обычный резерв остаётся на месте.
		if Global.has_any_special_ammo(ammo_type):
			return "РЕЗЕРВ: %d | AP:%d ЗАЖ:%d" % [
				Global.get_reserve(ammo_type),
				Global.get_ammo_count(ammo_type, Global.AMMO_KIND_AP),
				Global.get_ammo_count(ammo_type, Global.AMMO_KIND_INCENDIARY),
			]
		return "РЕЗЕРВ: %d" % Global.get_reserve(ammo_type)

	## Каморы барабана / патроны магазина: по пиктограмме на каждую единицу ёмкости.
	func _draw_chambers() -> void:
		# Швабра патронов не имеет: ряд камор и спецпатронов не рисуется вовсе.
		if Global.has_mop_equipped:
			return
		# Кулаки без камор и резерва: панель показывает только стойку и здоровье.
		if weapon_controller != null and weapon_controller.get_active_weapon_id() == "fists":
			return
		var states: Array[String] = _chamber_states()
		var box: Vector2 = Vector2(_s(CHAMBER_SIZE.x), _s(CHAMBER_SIZE.y))
		var step: float = box.x + _s(CHAMBER_GAP)
		var padding: float = _s(PANEL_PADDING)
		var top: float = _s(CHAMBER_TOP)
		for index in range(states.size()):
			_draw_chamber(Vector2(padding + step * float(index), top), states[index], box)


	## Каморы барабана и патроны трубы читаются напрямую: у обоих стволов есть chambers.
	func _chamber_states() -> Array[String]:
		var states: Array[String] = []
		if weapon_controller == null:
			return states
		var weapon: Dictionary = Global.get_weapon_definition(weapon_controller.get_active_weapon_id())
		var capacity: int = int(weapon.get("capacity", 0))
		if capacity <= 0:
			return states
		var weapon_state: Dictionary = weapon_controller.get_weapon_state()
		var chambers: Array = weapon_state.get("chambers", [])
		for chamber in chambers:
			states.append(str(chamber))
		# Оружие ближнего боя камор не имеет; ряд добивается до ёмкости ствола.
		while states.size() < capacity:
			states.append("empty")
		return states


	func _draw_chamber(origin: Vector2, chamber_state: String, box: Vector2) -> void:
		var rect: Rect2 = Rect2(origin, box)
		draw_rect(rect, COLOR_FRAME)
		var inner: Rect2 = rect.grow(-1.0)
		if Global.is_live_chamber(chamber_state):
			draw_rect(inner, _chamber_case_color(chamber_state))
			# Головка патрона: её цвет сразу говорит, чем заряжен ствол.
			var bullet_center: Vector2 = Vector2(
				inner.get_center().x,
				inner.position.y + inner.size.y * 0.45
			)
			draw_circle(
				bullet_center,
				maxf(1.0, _s(CHAMBER_BULLET_RADIUS)),
				_chamber_bullet_color(chamber_state)
			)
			return
		if chamber_state == "spent":
			draw_rect(inner, COLOR_SPENT)
			return
		draw_rect(inner, COLOR_EMPTY)


	## Гильза по типу патрона: обычная латунь, серая сталь AP, тёмная латунь зажигательных.
	func _chamber_case_color(kind: String) -> Color:
		if kind == Global.AMMO_KIND_AP:
			return COLOR_AP_CASE
		if kind == Global.AMMO_KIND_INCENDIARY:
			return COLOR_ING_CASE
		return COLOR_LIVE_CASE


	## Пуля по типу патрона: свинец, бронебойный голубой сердечник, трассер.
	func _chamber_bullet_color(kind: String) -> Color:
		if kind == Global.AMMO_KIND_AP:
			return COLOR_AP_BULLET
		if kind == Global.AMMO_KIND_INCENDIARY:
			return COLOR_ING_BULLET
		return COLOR_LIVE_BULLET

	## Крупный статус механизма: перезарядка и упор в стену важнее состояния взвода.
	func _draw_status(font: Font) -> void:
		# Со шваброй стрельбы нет: строка зовёт тереть пол и вернуть оружие клавишами.
		if Global.has_mop_equipped:
			_draw_status_text(font, "УБОРКА: [ЛКМ] Тереть | [1–3 / Q] Оружие", COLOR_READY)
			return
		if weapon_controller == null:
			_draw_status_text(font, "ОРУЖИЕ НЕ НАЙДЕНО", COLOR_NEED_COCK)
			return
		# Кулаки: строка зовёт держать ПКМ, а в стойке — бить ЛКМ.
		if weapon_controller.get_active_weapon_id() == "fists":
			if player != null and player.is_focusing:
				_draw_status_text(font, "БОКСЁРСКАЯ СТОЙКА: [ЛКМ] УДАР", COLOR_READY)
			else:
				_draw_status_text(font, "КУЛАКИ: [ПКМ] БОКСЁРСКАЯ СТОЙКА", COLOR_RELOAD)
			return
		if weapon_controller.is_reloading:
			_draw_status_text(
				font,
				"ПЕРЕЗАРЯДКА: [R] +1 | [ЛКМ] Слот | [ПКМ] Закр.",
				COLOR_RELOAD
			)
			return
		if player != null and player.wall_blocked:
			_draw_status_text(font, "УПОР В СТЕНУ — СТВОЛ ПОДНЯТ", COLOR_BLOCKED)
			return
		if weapon_controller.is_cocked:
			_draw_status_text(font, "ВЗВЕДЁН (ГОТОВ)", COLOR_READY)
			return
		_draw_status_text(font, "НУЖЕН ВЗВОД [SHIFT]", COLOR_NEED_COCK)


	func _draw_status_text(font: Font, text: String, color: Color) -> void:
		var padding: float = _s(PANEL_PADDING)
		draw_string(
			font,
			Vector2(padding, _s(STATUS_BASELINE)),
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			size.x - padding * 2.0,
			_fs(FONT_SIZE_STATUS),
			color
		)

	## Полоса здоровья героя: цвет меняется по порогам, цифры — рядом с полосой.
	func _draw_health(font: Font) -> void:
		var bar_size: Vector2 = Vector2(_s(HP_BAR_SIZE.x), _s(HP_BAR_SIZE.y))
		var bar_top: float = _s(HP_BAR_TOP)
		var rect: Rect2 = Rect2(Vector2(_s(PANEL_PADDING), bar_top), bar_size)
		draw_rect(rect, COLOR_FRAME)
		draw_rect(rect.grow(-1.0), COLOR_HP_BACK)
		if player == null:
			return
		var ratio: float = clampf(
			float(player.hp) / float(maxi(1, player.max_hp)),
			0.0,
			1.0
		)
		if ratio > 0.0:
			var inset: float = maxf(1.0, _s(2.0))
			draw_rect(
				Rect2(
					rect.position + Vector2.ONE,
					Vector2(
						maxf(0.0, bar_size.x - inset) * ratio,
						maxf(0.0, bar_size.y - inset)
					)
				),
				_hp_color(ratio)
			)
		draw_string(
			font,
			Vector2(rect.end.x + _s(HP_TEXT_GAP), bar_top + _s(HP_TEXT_LIFT)),
			"HP: %d / %d" % [player.hp, player.max_hp],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			_fs(FONT_SIZE_STATUS),
			COLOR_RESERVE
		)


	func _hp_color(ratio: float) -> Color:
		if ratio > 0.5:
			return COLOR_HP_HIGH
		if ratio >= 0.25:
			return COLOR_HP_MID
		return COLOR_HP_LOW


	## Нижняя строка: деньги слева, тихая подпись меню по центру, счётчик врагов справа.
	func _draw_stats(font: Font) -> void:
		var padding: float = _s(PANEL_PADDING)
		var baseline: float = _s(STATS_BASELINE)
		var font_size: int = _fs(FONT_SIZE_HINT)
		draw_string(
			font,
			Vector2(padding, baseline),
			"$%d" % Global.money,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			COLOR_MONEY
		)
		var hint_width: float = font.get_string_size(
			MENU_HINT_TEXT,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size
		).x
		draw_string(
			font,
			Vector2((size.x - hint_width) * 0.5, baseline),
			MENU_HINT_TEXT,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			COLOR_HINT
		)
		var enemies_text: String = "ВРАГОВ: %d" % _alive_enemies()
		var enemies_width: float = font.get_string_size(
			enemies_text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size
		).x
		draw_string(
			font,
			Vector2(size.x - padding - enemies_width, baseline),
			enemies_text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			COLOR_HP_LOW
		)


	## Живые бандиты в группе "bandits": трупы остаются в группе, но не считаются.
	func _alive_enemies() -> int:
		var count: int = 0
		for node in get_tree().get_nodes_in_group(GROUP_BANDITS):
			var bandit: Bandit = node as Bandit
			if bandit == null:
				continue
			if bandit.state == Bandit.State.DEAD:
				continue
			count += 1
		return count

# ==================== ВИНЬЕТКА СЛОУ-МО ====================

## Холодная бирюзово-синяя виньетка: полосы по краям экрана, центр остаётся чистым.
## Альфа нарастает и гаснет по реальному времени, поэтому замедление мира её не тормозит.
class SlowmoVignette:
	extends Control

	## Сколько ступеней по краям и толщина одной ступени, px.
	const BAND_COUNT: int = 4
	const BAND_STEP: float = 16.0
	## Базовая прозрачность полосы: края читаются, но бой не замутняется.
	const BAND_ALPHA: float = 0.16
	## Темп нарастания и спада виньетки (доля за реальную секунду).
	const FADE_RATE: float = 6.0
	## Холодный бирюзово-синий оттенок и тонкая внутренняя рамка.
	const COLD_COLOR: Color = Color(0.16, 0.54, 0.68)
	const INNER_FRAME: Color = Color(0.38, 0.82, 0.92, 0.35)
	const INNER_MARGIN: float = 8.0
	const INNER_WIDTH: float = 1.5

	## Текущая прозрачность: 0 — слоу-мо выключено, 1 — полная виньетка.
	var _alpha: float = 0.0

	func _process(delta: float) -> void:
		var real_delta: float = delta / maxf(0.05, Engine.time_scale)
		var target: float = 1.0 if Global.slowmo_active else 0.0
		_alpha = move_toward(_alpha, target, FADE_RATE * real_delta)
		if _alpha > 0.001:
			queue_redraw()

	func _draw() -> void:
		if _alpha <= 0.01:
			return
		for index in range(BAND_COUNT):
			var inset: float = BAND_STEP * float(index)
			var alpha: float = BAND_ALPHA * _alpha * (1.0 - float(index) * 0.15)
			var color: Color = Color(COLD_COLOR.r, COLD_COLOR.g, COLD_COLOR.b, alpha)
			var horizontal_w: float = maxf(0.0, size.x - inset * 2.0)
			var vertical_h: float = maxf(0.0, size.y - inset * 2.0)
			# Полосы идут ступенями от края к центру: резкая рамка не нужна.
			draw_rect(Rect2(Vector2(inset, inset), Vector2(horizontal_w, BAND_STEP)), color)
			draw_rect(
				Rect2(Vector2(inset, size.y - inset - BAND_STEP), Vector2(horizontal_w, BAND_STEP)),
				color
			)
			draw_rect(Rect2(Vector2(inset, inset), Vector2(BAND_STEP, vertical_h)), color)
			draw_rect(
				Rect2(Vector2(size.x - inset - BAND_STEP, inset), Vector2(BAND_STEP, vertical_h)),
				color
			)
		if _alpha <= 0.02:
			return
		var frame: Color = Color(INNER_FRAME.r, INNER_FRAME.g, INNER_FRAME.b, INNER_FRAME.a * _alpha)
		var inner: Rect2 = Rect2(
			Vector2(INNER_MARGIN, INNER_MARGIN),
			size - Vector2.ONE * INNER_MARGIN * 2.0
		)
		draw_rect(inner, frame, false, INNER_WIDTH)

# ==================== БУТЫЛКА СЛОУ-МО ====================

## Индикатор тактического замедления: процедурная бутылка виски с уровнем жидкости.
## Заряд тает во время слоу-мо и наполняется на откате; снизу — метка переносной бутылки.
class SlowmoBottleView:
	extends Control

	## Базовый размер плашки и отступ от боевой панели, px.
	const BOTTLE_PANEL_SIZE: Vector2 = Vector2(78.0, 108.0)
	const PANEL_GAP: float = 8.0
	## Геометрия бутылки в локальных координатах плашки, px.
	const NECK_WIDTH: float = 12.0
	const NECK_HEIGHT: float = 9.0
	const CAP_WIDTH: float = 15.0
	const CAP_HEIGHT: float = 5.0
	const BODY_WIDTH: float = 34.0
	const BODY_TOP: float = 38.0
	const BODY_BOTTOM: float = 86.0
	## Базовые линии верхней и нижней подписи, px.
	const TOP_BASELINE: float = 13.0
	const BOTTOM_BASELINE: float = 103.0
	## Кегли строк, px.
	const FONT_SIZE_TOP: int = 11
	const FONT_SIZE_BOTTOM: int = 10
	## Палитра: та же тёплая плашка, стекло, виски и холодная бирюза активного слоу-мо.
	const COLOR_FRAME: Color = Color(0.0784314, 0.0588235, 0.0470588)
	const COLOR_FILL: Color = Color(0.055, 0.075, 0.094, 0.88)
	const COLOR_GLASS: Color = Color(0.42, 0.55, 0.57, 0.42)
	const COLOR_GLASS_HIGHLIGHT: Color = Color(0.78, 0.86, 0.88, 0.45)
	const COLOR_WHISKEY: Color = Color(0.84, 0.54, 0.16)
	const COLOR_GLOW: Color = Color(0.38, 0.82, 0.92)
	const COLOR_FOAM: Color = Color(1.0, 0.86, 0.55, 0.85)
	const COLOR_CAP: Color = Color(0.5450980, 0.5333333, 0.5019608)
	const COLOR_READY: Color = Color(0.5568627, 0.6313725, 0.3921569)
	const COLOR_MUTED: Color = Color(0.5450980, 0.5333333, 0.5019608)
	const COLOR_TIME: Color = Color(0.38, 0.82, 0.92)
	const COLOR_GOLD: Color = Color(0.9490196, 0.8549020, 0.5686275)
	## Цветные точки сортов: сорт виден по метке [V], не открывая склад.
	const TIER_DOTS: Dictionary = {
		"farm": Color(0.61, 0.72, 0.34),
		"moonshine": Color(0.86, 0.68, 0.28),
		"whiskey": Color(0.92, 0.62, 0.22),
	}
	## Масштаб интерфейса: геометрия и кегль считаются нативно, без Control.scale.
	var ui_scale: float = Global.UI_SCALE_DEFAULT

	## Геометрия плашки: базовый px, умноженный на масштаб и округлённый до пикселя.
	func _s(v: float) -> float:
		return roundf(v * ui_scale)

	## Кегль шрифта: минимум 9 px, иначе пиксельный текст расплывается в кашу.
	func _fs(base_px: int) -> int:
		return maxi(9, int(roundf(float(base_px) * ui_scale)))

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		_draw_plate()
		_draw_bottle()
		_draw_top_text(font)
		_draw_bottom_text(font)

	## Тёмная плашка в стиле PanelView: при активном слоу-мо рамка светится бирюзой.
	func _draw_plate() -> void:
		var rect: Rect2 = Rect2(Vector2.ZERO, size)
		draw_rect(rect, COLOR_FRAME)
		draw_rect(rect.grow(-1.0), COLOR_FILL)
		if not Global.slowmo_active:
			return
		var glow: Color = COLOR_GLOW
		glow.a = 0.85
		draw_rect(rect.grow(-1.0), glow, false, maxf(1.0, _s(1.6)))

	## Процедурная бутылка: пробка, горлышко, плечики, стеклянный корпус и блик.
	func _draw_bottle() -> void:
		var center_x: float = size.x * 0.5
		var body_w: float = _s(BODY_WIDTH)
		var body_top: float = _s(BODY_TOP)
		var body_bottom: float = _s(BODY_BOTTOM)
		var body_rect: Rect2 = Rect2(
			Vector2(center_x - body_w * 0.5, body_top),
			Vector2(body_w, maxf(1.0, body_bottom - body_top))
		)
		var outline_width: float = maxf(1.0, _s(1.0))
		var neck_w: float = _s(NECK_WIDTH)
		var neck_h: float = _s(NECK_HEIGHT)
		var neck_top: float = body_top - neck_h

		draw_rect(body_rect, COLOR_GLASS)
		_draw_liquid(center_x, body_rect)
		draw_rect(body_rect, COLOR_FRAME, false, outline_width)
		# Плечики: горлышко плавно расширяется в корпус.
		var shoulder: PackedVector2Array = PackedVector2Array([
			Vector2(center_x - neck_w * 0.5, neck_top),
			Vector2(center_x + neck_w * 0.5, neck_top),
			Vector2(center_x + body_w * 0.5, body_top),
			Vector2(center_x - body_w * 0.5, body_top),
		])
		draw_colored_polygon(shoulder, COLOR_GLASS)
		draw_polyline(
			PackedVector2Array([
				shoulder[0],
				shoulder[1],
				shoulder[2],
				shoulder[3],
				shoulder[0],
			]),
			COLOR_FRAME,
			outline_width
		)
		var neck_rect: Rect2 = Rect2(
			Vector2(center_x - neck_w * 0.5, neck_top),
			Vector2(neck_w, neck_h)
		)
		draw_rect(neck_rect, COLOR_GLASS)
		draw_rect(neck_rect, COLOR_FRAME, false, outline_width)
		var cap_rect: Rect2 = Rect2(
			Vector2(center_x - _s(CAP_WIDTH) * 0.5, neck_top - _s(CAP_HEIGHT)),
			Vector2(_s(CAP_WIDTH), _s(CAP_HEIGHT))
		)
		draw_rect(cap_rect, COLOR_CAP)
		draw_rect(cap_rect, COLOR_FRAME, false, outline_width)
		# Блик: вертикальная светлая полоса слева от центра корпуса.
		draw_line(
			Vector2(center_x - body_w * 0.3, body_top + _s(4.0)),
			Vector2(center_x - body_w * 0.3, body_bottom - _s(6.0)),
			COLOR_GLASS_HIGHLIGHT,
			maxf(1.0, _s(2.0))
		)

	## Жидкость внутри корпуса: янтарь в покое, светящийся янтарь в активном слоу-мо.
	func _draw_liquid(center_x: float, body_rect: Rect2) -> void:
		var ratio: float = clampf(Global.get_slowmo_fill_ratio(), 0.0, 1.0)
		if ratio <= 0.001:
			return
		var inset: float = maxf(1.0, _s(1.5))
		var inner_w: float = maxf(1.0, body_rect.size.x - inset * 2.0)
		var inner_h: float = maxf(1.0, body_rect.size.y - inset * 2.0)
		var liquid_h: float = inner_h * ratio
		var liquid_top: float = body_rect.position.y + inset + inner_h - liquid_h
		var liquid: Color = COLOR_WHISKEY
		if Global.slowmo_active:
			liquid = COLOR_WHISKEY.lerp(COLOR_GLOW, 0.35)
		draw_rect(
			Rect2(Vector2(center_x - inner_w * 0.5, liquid_top), Vector2(inner_w, liquid_h)),
			liquid
		)
		# Кромка-«пена»: уровень читается даже на тонком слое.
		draw_line(
			Vector2(center_x - inner_w * 0.5, liquid_top),
			Vector2(center_x + inner_w * 0.5, liquid_top),
			COLOR_FOAM,
			maxf(1.0, _s(1.5))
		)

	## Верхняя строка: таймер слоу-мо, готовность заряда или остаток отката.
	func _draw_top_text(font: Font) -> void:
		var font_size: int = _fs(FONT_SIZE_TOP)
		var baseline: float = _s(TOP_BASELINE)
		if Global.slowmo_active:
			_draw_centered(font, "%.1fс" % Global.slowmo_time_left, baseline, font_size, COLOR_TIME)
			return
		if Global.slowmo_charges >= Global.slowmo_max_charges:
			var ready_text: String = "[Q] ГОТ."
			if Global.slowmo_max_charges > 1:
				ready_text = "[Q] x%d" % Global.slowmo_charges
			_draw_centered(font, ready_text, baseline, font_size, COLOR_READY)
			return
		var total: int = maxi(0, int(ceilf(Global.slowmo_cooldown_left)))
		var minutes: int = floori(float(total) / 60.0)
		var seconds: int = total - minutes * 60
		_draw_centered(font, "%d:%02d" % [minutes, seconds], baseline, font_size, COLOR_MUTED)

	## Нижняя строка: метка [V] и скидка сорта переносной бутылки.
	func _draw_bottom_text(font: Font) -> void:
		var font_size: int = _fs(FONT_SIZE_BOTTOM)
		var baseline: float = _s(BOTTOM_BASELINE)
		var tier: String = Global.carried_bottle_tier
		if tier.is_empty():
			_draw_centered(font, "[V] пусто", baseline, font_size, COLOR_MUTED)
			return
		var mult: float = float(Global.BOTTLE_CD_MULT.get(tier, 0.50))
		var label: String = "[V] -%d%%" % int(round((1.0 - mult) * 100.0))
		var text_width: float = font.get_string_size(
			label,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size
		).x
		var start_x: float = (size.x - text_width) * 0.5
		_draw_text_at(font, label, Vector2(start_x, baseline), font_size, COLOR_GOLD)
		var dot_color: Color = COLOR_GOLD
		if TIER_DOTS.has(tier):
			dot_color = TIER_DOTS[tier]
		draw_circle(Vector2(start_x - _s(5.0), baseline - _s(3.5)), maxf(1.5, _s(3.0)), dot_color)

	## Текст по центру плашки: draw_string не центрует сам при width = -1.
	func _draw_centered(
		font: Font,
		text: String,
		baseline: float,
		font_size: int,
		color: Color
	) -> void:
		var text_width: float = font.get_string_size(
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size
		).x
		_draw_text_at(font, text, Vector2((size.x - text_width) * 0.5, baseline), font_size, color)

	func _draw_text_at(
		font: Font,
		text: String,
		pos: Vector2,
		font_size: int,
		color: Color
	) -> void:
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

# ==================== ПЛАШКА СМЕРТИ ====================

## Плашка смерти по центру экрана: войлочная полоса без плясок текста, читается сразу.
class DeathOverlay:
	extends Control

	## Размер плашки, кегль и толщина рамки, px.
	const PLATE_SIZE: Vector2 = Vector2(520.0, 88.0)
	const FONT_SIZE_PLATE: int = 26
	const PLATE_BORDER: float = 3.0
	const PLATE_TEXT: String = "ВЫ ПОГИБЛИ — [R] ВОЗРОДИТЬСЯ"
	## Цвета сняты с палитры: бордовая заливка, кровавая рамка, кремовый текст.
	const PLATE_FILL: Color = Color(0.1490196, 0.0392157, 0.0313726, 0.88)
	const PLATE_FRAME: Color = Color(0.7882353, 0.1411765, 0.1098039)     # PAL blood[0]
	const PLATE_TEXT_COLOR: Color = Color(0.9803922, 0.9019608, 0.7215686)
	const PLATE_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.55)
	## Полноэкранное затемнение под плашкой, чтобы бой не отвлекал от смерти.
	const VIGNETTE: Color = Color(0.05, 0.02, 0.02, 0.35)

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		var center: Vector2 = size * 0.5
		draw_rect(Rect2(Vector2.ZERO, size), VIGNETTE)

		var rect: Rect2 = Rect2(center - PLATE_SIZE * 0.5, PLATE_SIZE)
		draw_rect(rect, PLATE_FRAME)
		draw_rect(rect.grow(-PLATE_BORDER), PLATE_FILL)

		# Ширина текста считается заранее: draw_string с width = -1 не центрует сам.
		var text_width: float = font.get_string_size(
			PLATE_TEXT,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			FONT_SIZE_PLATE
		).x
		var baseline: Vector2 = Vector2(
			center.x - text_width * 0.5,
			center.y + float(FONT_SIZE_PLATE) * 0.36
		)
		draw_string(
			font,
			baseline + Vector2(2.0, 2.0),
			PLATE_TEXT,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			FONT_SIZE_PLATE,
			PLATE_SHADOW
		)
		draw_string(
			font,
			baseline,
			PLATE_TEXT,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			FONT_SIZE_PLATE,
			PLATE_TEXT_COLOR
		)

# ==================== ПЛАШКА МИРА ====================

## Плашка часов и состояния мира в левом верхнем углу: день, время, фаза суток,
## репутация, запасы и разблокировки читаются без единого клика.
class WorldPlate:
	extends Control

	## Размер плашки, отступ от края экрана и внутренний отступ, px.
	const PLATE_SIZE: Vector2 = Vector2(360.0, 96.0)
	const PLATE_MARGIN: float = 12.0
	const PLATE_PADDING: float = 8.0
	## Базовые линии строк и разделитель под шапкой плашки, px.
	const CLOCK_BASELINE: float = 18.0
	const DIVIDER_Y: float = 23.0
	const SUPPLY_BASELINE: float = 38.0
	const REPAIR_BASELINE: float = 52.0
	const UNLOCK_BASELINE: float = 66.0
	const OBJECTIVE_BASELINE: float = 82.0
	## Кегль строк и зазор между подписью и значением, px.
	const FONT_SIZE_CLOCK: int = 13
	const FONT_SIZE_LINE: int = 11
	const LABEL_GAP: float = 4.0
	## Цвета сняты с Global.PAL литералами: палитра грузится в рантайме.
	const COLOR_FRAME: Color = Color(0.0784314, 0.0588235, 0.0470588)
	const COLOR_FILL: Color = Color(0.055, 0.075, 0.094, 0.86)
	const COLOR_DIVIDER: Color = Color(0.6784314, 0.5098039, 0.1960784)
	const COLOR_CLOCK: Color = Color(0.9490196, 0.8549020, 0.5686275)
	const COLOR_LINE: Color = Color(0.7294118, 0.7137255, 0.6745098)
	const COLOR_UNLOCK_ON: Color = Color(0.5568627, 0.6313725, 0.3921569)
	const COLOR_UNLOCK_OFF: Color = Color(0.5450980, 0.5333333, 0.5019608)
	## Цель квеста: жёлтая строка, зелёная после выполнения.
	const COLOR_OBJECTIVE: Color = Color(0.8901961, 0.7529412, 0.4078431)
	const COLOR_OBJECTIVE_DONE: Color = Color(0.5568627, 0.6313725, 0.3921569)
	## Тревога налёта: строка цели краснеет и перебивает квест, пока зал под ударом.
	const COLOR_ALERT: Color = Color(0.7882353, 0.1411765, 0.1098039)
	const ALERT_OBJECTIVE_TEXT: String = "ТРЕВОГА: НАЛЁТ НА САЛУН! ОТБЕЙТЕ ВРАГОВ!"
	## Счёт за разбитое в салуне: красноватая строка ремонта.
	const COLOR_REPAIR: Color = Color(0.7882353, 0.1411765, 0.1098039)
	## Зазор между строкой ремонта и пометкой о крови на полу, px.
	const BLOOD_NOTE_GAP: float = 12.0
	## Текст пустого журнала заданий: игрок знает, где взять новое дело.
	const NO_OBJECTIVE_TEXT: String = "Цель: нет дела (Доска [E] / Журнал [J])"
	## Пометка готовности: поставку несём поставщику в салун, голову — на доску объявлений.
	const READY_SUFFIX: String = " — ГОТОВО!"
	const READY_SUPPLY_SUFFIX: String = " — ГОТОВО (к Поставщику в салун)!"
	## Группа часов: строки времени и подпись фазы берутся у TimeManager.
	const GROUP_TIME_MANAGER: StringName = &"time_manager"
	## Запасные подписи фаз, если часов в дереве ещё нет.
	const PHASE_LABELS_RU: Dictionary = {
		"MORNING": "Утро",
		"DAY": "День",
		"EVENING": "Вечер",
		"NIGHT": "Ночь",
	}

	## Часы сцены: находятся по группе при первой отрисовке.
	var _time_manager: TimeManager = null
	## Масштаб интерфейса: геометрия и кегль считаются нативно, без Control.scale.
	var ui_scale: float = Global.UI_SCALE_DEFAULT

	## Геометрия плашки: базовый px, умноженный на масштаб и округлённый до пикселя.
	func _s(v: float) -> float:
		return roundf(v * ui_scale)

	## Кегль шрифта: минимум 9 px, иначе пиксельный текст расплывается в кашу.
	func _fs(base_px: int) -> int:
		return maxi(9, int(roundf(float(base_px) * ui_scale)))

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		_bind_time_manager()
		var rect: Rect2 = Rect2(Vector2.ZERO, size)
		var padding: float = _s(PLATE_PADDING)
		var text_width: float = size.x - padding * 2.0
		draw_rect(rect, COLOR_FRAME)
		draw_rect(rect.grow(-1.0), COLOR_FILL)
		draw_line(
			Vector2(padding, _s(DIVIDER_Y)),
			Vector2(size.x - padding, _s(DIVIDER_Y)),
			COLOR_DIVIDER,
			1.0
		)
		draw_string(
			font,
			Vector2(padding, _s(CLOCK_BASELINE)),
			_clock_text(),
			HORIZONTAL_ALIGNMENT_LEFT,
			text_width,
			_fs(FONT_SIZE_CLOCK),
			COLOR_CLOCK
		)
		draw_string(
			font,
			Vector2(padding, _s(SUPPLY_BASELINE)),
			_supply_text(),
			HORIZONTAL_ALIGNMENT_LEFT,
			text_width,
			_fs(FONT_SIZE_LINE),
			COLOR_LINE
		)
		_draw_repair_note(font)
		_draw_blood_note(font)
		_draw_unlock_status(font)
		_draw_objective(font)

	# ==================== СЛУЖЕБНОЕ ====================

	## Пианино и дартс: подпись серым, значение — зелёным при разблокировке.
	func _draw_unlock_status(font: Font) -> void:
		var piano_label: String = "Пианино: "
		var x: float = _s(PLATE_PADDING)
		var baseline: float = _s(UNLOCK_BASELINE)
		var font_size: int = _fs(FONT_SIZE_LINE)
		draw_string(
			font,
			Vector2(x, baseline),
			piano_label,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			COLOR_LINE
		)
		x += _text_width(font, piano_label) + _s(LABEL_GAP)
		var piano_value: String = _unlock_value("has_piano")
		draw_string(
			font,
			Vector2(x, baseline),
			piano_value,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			_unlock_color("has_piano")
		)
		x += _text_width(font, piano_value)
		var separator: String = "  |  "
		draw_string(
			font,
			Vector2(x, baseline),
			separator,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			COLOR_UNLOCK_OFF
		)
		x += _text_width(font, separator)
		var darts_label: String = "Дартс: "
		draw_string(
			font,
			Vector2(x, baseline),
			darts_label,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			COLOR_LINE
		)
		x += _text_width(font, darts_label) + _s(LABEL_GAP)
		draw_string(
			font,
			Vector2(x, baseline),
			_unlock_value("has_darts"),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			_unlock_color("has_darts")
		)


	## Строка цели: отслеживаемый квест реестра, иначе подсказка про доску и журнал.
	## Во время налёта строка уступает место тревоге: защита зала важнее любого квеста.
	func _draw_objective(font: Font) -> void:
		var padding: float = _s(PLATE_PADDING)
		var baseline: float = _s(OBJECTIVE_BASELINE)
		var font_size: int = _fs(FONT_SIZE_LINE)
		var text_width: float = size.x - padding * 2.0
		if Global.saloon_incident_active:
			draw_string(
				font,
				Vector2(padding, baseline),
				ALERT_OBJECTIVE_TEXT,
				HORIZONTAL_ALIGNMENT_LEFT,
				text_width,
				font_size,
				COLOR_ALERT
			)
			return
		var quest: Dictionary = Global.get_tracked_quest()
		var text: String = NO_OBJECTIVE_TEXT
		var color: Color = COLOR_OBJECTIVE
		if not quest.is_empty():
			text = _tracked_quest_text(quest)
			if int(quest.get("stage", 0)) == Global.QUEST_STAGE_CLEARED:
				color = COLOR_OBJECTIVE_DONE
		draw_string(
			font,
			Vector2(padding, baseline),
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			text_width,
			font_size,
			color
		)


	## Строка цели: ветка, название и пометка готовности к сдаче.
	func _tracked_quest_text(quest: Dictionary) -> String:
		var branch: int = int(quest.get("branch", Global.QuestBranch.BOUNTY))
		var suffix: String = ""
		if int(quest.get("stage", 0)) == Global.QUEST_STAGE_CLEARED:
			suffix = READY_SUPPLY_SUFFIX if branch == Global.QuestBranch.SUPPLY else READY_SUFFIX
		return "[%s] %s%s" % [_branch_tag(branch), String(quest.get("title", "")), suffix]


	## Метка ветки: откуда задание, понятно без открытия журнала.
	func _branch_tag(branch: int) -> String:
		if branch == Global.QuestBranch.MAIN:
			return "ОСНОВНОЙ"
		if branch == Global.QuestBranch.SUPPLY:
			return "ПОСТАВКА"
		if branch == Global.QuestBranch.GUNSMITH:
			return "ОРУЖЕЙНИК"
		return "ОХОТА"


	func _text_width(font: Font, text: String) -> float:
		return font.get_string_size(
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			_fs(FONT_SIZE_LINE)
		).x


	func _unlock_value(flag_name: String) -> String:
		return "ДА" if Global.has_flag(flag_name) else "нет"


	func _unlock_color(flag_name: String) -> Color:
		return COLOR_UNLOCK_ON if Global.has_flag(flag_name) else COLOR_UNLOCK_OFF


	func _bind_time_manager() -> void:
		if _time_manager != null and is_instance_valid(_time_manager):
			return
		_time_manager = get_tree().get_first_node_in_group(GROUP_TIME_MANAGER) as TimeManager


	## Шапка плашки: день, время и подпись фазы суток.
	func _clock_text() -> String:
		return "День %d • %s (%s)" % [Global.day, _time_text(), _phase_text()]


	## Вторая строка: атмосфера, поток денег и остаток алкоголя на складе.
	func _supply_text() -> String:
		return "Атмосфера: %d (%s) | Поток: x%.2f | Алкоголь: %s (%d%%)" % [
			Global.get_effective_atmosphere(),
			Global.get_atmosphere_label_ru(),
			Global.get_saloon_income_mult(),
			Global.alcohol_tier,
			Global.alcohol_supply,
		]


	## Счёт за разбитое в зале: строка появляется, только когда есть за что платить.
	func _draw_repair_note(font: Font) -> void:
		if Global.day_repair_cost <= 0:
			return
		var padding: float = _s(PLATE_PADDING)
		draw_string(
			font,
			Vector2(padding, _s(REPAIR_BASELINE)),
			"Ремонт: -$%d" % Global.day_repair_cost,
			HORIZONTAL_ALIGNMENT_LEFT,
			size.x - padding * 2.0,
			_fs(FONT_SIZE_LINE),
			COLOR_REPAIR
		)


	## Невытертая кровь в зале: красная пометка рядом с ремонтом — её видно до утра.
	func _draw_blood_note(font: Font) -> void:
		if Global.day_uncleaned_blood <= 0:
			return
		var padding: float = _s(PLATE_PADDING)
		var x: float = padding
		if Global.day_repair_cost > 0:
			x += _text_width(font, "Ремонт: -$%d" % Global.day_repair_cost) + _s(BLOOD_NOTE_GAP)
		var penalty: int = mini(12, Global.day_uncleaned_blood * 2)
		draw_string(
			font,
			Vector2(x, _s(REPAIR_BASELINE)),
			"Кровь: %d луж (-%d Атм.)" % [Global.day_uncleaned_blood, penalty],
			HORIZONTAL_ALIGNMENT_LEFT,
			maxf(1.0, size.x - x - padding),
			_fs(FONT_SIZE_LINE),
			COLOR_REPAIR
		)


	func _time_text() -> String:
		if _time_manager != null and is_instance_valid(_time_manager):
			return _time_manager.get_formatted_time()
		var minutes: int = int(clampf(Global.time_minutes, 0.0, Global.MINUTES_PER_DAY - 1.0))
		var hour: int = floori(float(minutes) / 60.0)
		return "%02d:%02d" % [hour, minutes - hour * 60]


	func _phase_text() -> String:
		if _time_manager != null and is_instance_valid(_time_manager):
			return _time_manager.get_phase_label_ru()
		var minutes: int = int(clampf(Global.time_minutes, 0.0, Global.MINUTES_PER_DAY - 1.0))
		var hour: int = floori(float(minutes) / 60.0)
		var phase: String = "MORNING"
		if hour >= 22 or hour < 6:
			phase = "NIGHT"
		elif hour >= 18:
			phase = "EVENING"
		elif hour >= 12:
			phase = "DAY"
		return str(PHASE_LABELS_RU.get(phase, "День"))


