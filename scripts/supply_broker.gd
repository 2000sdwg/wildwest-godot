class_name SupplyBroker
extends CharacterBody2D
## SupplyBroker — живой поставщик салуна: днём торгует у стойки, к ночи уходит домой на
## юго-восточную окраину улицы. Связь со сценой идёт только через группы "player",
## "ui_overlay" и "vfx": поставщик не знает ни одного пути к чужим узлам.

# ==================== ПЕРЕЧИСЛЕНИЯ ====================
## Где поставщик сейчас: дома, в пути или уже на рабочем месте у стойки.
enum BrokerState { AT_HOME, WALKING_TO_SALOON, AT_SALOON, WALKING_HOME }

# ==================== КОНСТАНТЫ ====================
## Расписание: в салуне с 12:00 до 22:00, остальное время — дома.
const SALOON_START_MINUTE: float = 720.0
const SALOON_END_MINUTE: float = 1320.0
## Скорость шага, дистанции прибытия и взаимодействия, период перестроения пути.
const WALK_SPEED: float = 82.0
const ARRIVE_DIST: float = 14.0
const INTERACT_RADIUS: float = 82.0
const REPATH_INTERVAL: float = 0.30
## Сколько секунд упора в препятствие терпит поставщик, прежде чем встать на точку.
const STUCK_LIMIT: float = 3.0
## Группы сцены: игрок, окно-оверлей и всплывающий текст.
const GROUP_INTERACTABLES: StringName = &"interactables"
const GROUP_SUPPLY_BROKER: StringName = &"supply_broker"
const GROUP_PLAYER: StringName = &"player"
const GROUP_UI_OVERLAY: StringName = &"ui_overlay"
const GROUP_VFX: StringName = &"vfx"
## Группы соседей и мягкое расхождение: поставщик не слипается с гостями и бандитами.
const GROUP_BANDITS: StringName = &"bandits"
const GROUP_SALOON_NPCS: StringName = &"saloon_npcs"
const SEPARATION_RADIUS: float = 34.0
const SEPARATION_STRENGTH: float = 55.0
const INTERACT_KEY: Key = KEY_E
## Реплики: дома сделок нет, в пути поставщик просит подождать до салуна.
const HOME_SLEEP_TEXT: String = "Сплю... Приходи в салун днём (12:00–22:00)"
const HOME_DAY_TEXT: String = "Дома не торгую. Встретимся в салуне в 12:00"
const WALKING_TEXT: String = "Поговорим в салуне у стойки!"
const FLOAT_TEXT_OFFSET: Vector2 = Vector2(0.0, -34.0)
## Вектор полуденного солнца, отступ, радиус и сплющивание контактной тени.
const SUN_DIRECTION: Vector2 = Vector2(0.58, 0.82)
const SHADOW_OFFSET: float = 14.0
const SHADOW_RADIUS: float = 26.0
const SHADOW_SQUASH: float = 0.50
const SHADOW_ALPHA: float = 0.30
## Силуэт поставщика: ноги, корпус, широкие плечи и жилет поверх рубахи, px.
const LEG_HEIGHT: float = 26.0
const LEG_HALF_WIDTH: float = 5.0
const LEG_GAP: float = 2.0
const TORSO_TOP: float = -58.0
const TORSO_HEIGHT: float = 34.0
const TORSO_HALF_WIDTH: float = 15.0
const SHOULDER_EXTRA: float = 4.0
const SHOULDER_HEIGHT: float = 10.0
const VEST_PANEL_WIDTH: float = 7.0
const VEST_TOP_INSET: float = 4.0
const VEST_BOTTOM_INSET: float = 4.0
## Голова, широкая шляпа и штрих направления взгляда, px.
const HEAD_CENTER: Vector2 = Vector2(0.0, -66.0)
const HEAD_RADIUS: float = 8.0
const HAT_BRIM_SIZE: Vector2 = Vector2(36.0, 5.0)
const HAT_BRIM_TOP: float = -77.0
const HAT_CROWN_SIZE: Vector2 = Vector2(18.0, 11.0)
const HAT_CROWN_TOP: float = -86.0
const FACING_LENGTH: float = 9.0
const FACING_WIDTH: float = 2.0
const OUTLINE_WIDTH: float = 2.0
## Знак готового контракта и значок партии над головой, px.
const READY_MARK_TEXT: String = "!"
const READY_MARK_OFFSET: Vector2 = Vector2(0.0, -114.0)
const READY_MARK_FONT_SIZE: int = 18
const CRATE_MARK_OFFSET: Vector2 = Vector2(0.0, -108.0)
const CRATE_SIZE: Vector2 = Vector2(16.0, 14.0)
const CRATE_BAND_HEIGHT: float = 2.0
## Подписи взаимодействия: дела у стойки и «только в салуне», кегль и отступ, px.
const SALOON_CAPTION: String = "[E] Поставщик (дела и грузы)"
const HOME_CAPTION: String = "[E] Поставщик (дела только в салуне)"
const CAPTION_FONT_SIZE: int = 12
const CAPTION_OFFSET: Vector2 = Vector2(0.0, 24.0)
const CAPTION_PADDING: Vector2 = Vector2(5.0, 3.0)

# ==================== ЭКСПОРТ ====================
## Имя поставщика в диалоге: подставляется в заголовок окна.
@export var npc_name: String = "Джо «Бочка» (Поставщик)"
## Домашняя точка на юго-востоке улицы и рабочая точка у стойки салуна.
@export var home_spot: Vector2 = Vector2(1240.0, 675.0)
@export var saloon_spot: Vector2 = Vector2(600.0, 290.0)

# ==================== СОСТОЯНИЕ ====================
## Текущая фаза расписания: от неё зависит и движение, и текст взаимодействия.
var state: BrokerState = BrokerState.AT_HOME
## Навигационная карта построена: до этого путь ведём прямой линией к цели.
var _nav_ready: bool = false
## Остаток до следующего перестроения пути и накопленное время упора.
var _repath_timer: float = 0.0
var _stuck_timer: float = 0.0
## Угол взгляда: корпус доворачивается к цели плавно, без рывков.
var _look_angle: float = -PI * 0.5
## Герой в радиусе взаимодействия: подпись рисуется только вблизи.
var _player_near: bool = false

# ==================== УЗЛЫ ====================
@onready var _nav_agent: NavigationAgent2D = $NavigationAgent2D


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group(GROUP_INTERACTABLES)
	add_to_group(GROUP_SUPPLY_BROKER)
	# Старт сцены сразу ставит поставщика на место по часам: без пешего перехода в полдень.
	if _is_saloon_hours():
		global_position = saloon_spot
		state = BrokerState.AT_SALOON
		_look_angle = PI * 0.5
	else:
		global_position = home_spot
		state = BrokerState.AT_HOME
		_look_angle = -PI * 0.5
	_wait_nav_ready()


func _physics_process(delta: float) -> void:
	_sync_schedule()
	if state == BrokerState.WALKING_TO_SALOON or state == BrokerState.WALKING_HOME:
		_advance_walk(delta)
	else:
		velocity = Vector2.ZERO
	_update_player_near()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or Global.ui_modal_open:
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	if key_event.keycode != INTERACT_KEY:
		return
	if state == BrokerState.AT_SALOON:
		_open_supplier_dialogue()
	elif state == BrokerState.AT_HOME:
		# Сделки идут только в баре: дома поставщик отсылает героя на дневную смену.
		var msg: String = HOME_SLEEP_TEXT
		if Global.time_minutes < SALOON_END_MINUTE and Global.time_minutes >= Global.DAY_START_MINUTES:
			msg = HOME_DAY_TEXT
		_announce_float(msg)
	else:
		_announce_float(WALKING_TEXT)
	# Клавиша [E] больше никому не достаётся: рядом не должен сработать второй объект.
	get_viewport().set_input_as_handled()


## Тень по солнцу и массивный силуэт контрабандиста: поставщика видно с другого конца улицы.
func _draw() -> void:
	var outline: Color = Global.PAL["outline"]
	_draw_contact_shadow(outline)
	_draw_legs(outline)
	_draw_body(outline)
	_draw_head(outline)
	_draw_facing_mark(outline)
	if state == BrokerState.AT_SALOON:
		_draw_saloon_marker(outline)
		if _player_near:
			_draw_caption(SALOON_CAPTION, outline)
		return
	if _player_near:
		_draw_caption(HOME_CAPTION, outline)

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Рабочие часы салуна: поставщик торгует только в этом окне.
func _is_saloon_hours() -> bool:
	return Global.time_minutes >= SALOON_START_MINUTE and Global.time_minutes < SALOON_END_MINUTE


## Расписание переключает фазу только на границах окна, пеший переход не сбивается.
func _sync_schedule() -> void:
	var want_saloon: bool = _is_saloon_hours()
	if want_saloon and (state == BrokerState.AT_HOME or state == BrokerState.WALKING_HOME):
		state = BrokerState.WALKING_TO_SALOON
		_stuck_timer = 0.0
		_set_nav_target(saloon_spot)
		return
	if not want_saloon and (state == BrokerState.AT_SALOON or state == BrokerState.WALKING_TO_SALOON):
		state = BrokerState.WALKING_HOME
		_stuck_timer = 0.0
		_set_nav_target(home_spot)


## Шаг к цели по навигационному пути: без пути идём напрямую, упор лечится телепортом.
func _advance_walk(delta: float) -> void:
	var goal: Vector2 = saloon_spot if state == BrokerState.WALKING_TO_SALOON else home_spot
	var dist: float = global_position.distance_to(goal)
	if dist <= ARRIVE_DIST:
		velocity = Vector2.ZERO
		state = BrokerState.AT_SALOON if state == BrokerState.WALKING_TO_SALOON else BrokerState.AT_HOME
		_look_angle = PI * 0.5 if state == BrokerState.AT_SALOON else -PI * 0.5
		return
	_repath_timer -= delta
	if _repath_timer <= 0.0:
		_repath_timer = REPATH_INTERVAL
		_set_nav_target(goal)
	var next_pos: Vector2 = goal
	if _nav_ready and not _nav_agent.is_navigation_finished():
		next_pos = _nav_agent.get_next_path_position()
	var dir: Vector2 = next_pos - global_position
	if dir.length_squared() > 0.01:
		dir = dir.normalized()
		_look_angle = lerp_angle(_look_angle, dir.angle(), minf(1.0, delta * 8.0))
		# Жёсткая коллизия держит соседей порознь, мягкий толчок не даёт им слипнуться.
		velocity = dir * WALK_SPEED + _compute_separation_push()
	else:
		velocity = Vector2.ZERO
	var before_pos: Vector2 = global_position
	move_and_slide()
	if global_position.distance_to(before_pos) < 0.4:
		_stuck_timer += delta
		if _stuck_timer >= STUCK_LIMIT:
			# Дверной проём мог не попасть в навигационную сетку: встаём на точку напрямую.
			global_position = goal
			velocity = Vector2.ZERO
			_stuck_timer = 0.0
	else:
		_stuck_timer = 0.0


## Цель для NavigationAgent2D: агент сам решит, как обойти стены и утварь.
func _set_nav_target(target_pos: Vector2) -> void:
	_nav_agent.target_position = target_pos


## Мягкое расхождение с соседями: у дверей поставщик не застревает в гостях и бандитах.
func _compute_separation_push(radius: float = SEPARATION_RADIUS, strength: float = SEPARATION_STRENGTH) -> Vector2:
	var push: Vector2 = Vector2.ZERO
	if not is_inside_tree():
		return push
	var groups: Array[StringName] = [GROUP_BANDITS, GROUP_SALOON_NPCS, GROUP_SUPPLY_BROKER]
	for group_name in groups:
		for entry in get_tree().get_nodes_in_group(group_name):
			var node_ref: Variant = entry
			if not is_instance_valid(node_ref):
				continue
			var other: Node2D = node_ref as Node2D
			if other == null or other == self:
				continue
			var offset: Vector2 = global_position - other.global_position
			var dist: float = offset.length()
			if dist >= radius or dist <= 0.1:
				continue
			push += (offset / dist) * ((radius - dist) / radius) * strength
	return push


## Герой в радиусе и на ногах: подпись и клавиша [E] доступны только тогда.
func _update_player_near() -> void:
	var player: Player = get_tree().get_first_node_in_group(GROUP_PLAYER) as Player
	_player_near = (
		player != null
		and not player.is_dead
		and global_position.distance_to(player.global_position) <= INTERACT_RADIUS
	)


## Корутина ждёт построения навигационной карты сцены: до неё путь прямой.
func _wait_nav_ready() -> void:
	await get_tree().physics_frame
	_nav_ready = true


## Окно поставщика открывает оверлей из группы: путь к UI скрипт не знает.
func _open_supplier_dialogue() -> void:
	var overlay: Node = get_tree().get_first_node_in_group(GROUP_UI_OVERLAY)
	if overlay == null or not overlay.has_method("open_supplier_dialogue"):
		return
	overlay.call("open_supplier_dialogue", npc_name)


## Всплывающий текст у самого поставщика: отказ и приглашение видны без HUD.
func _announce_float(text: String) -> void:
	if not is_inside_tree():
		return
	var vfx: VfxManager = get_tree().get_first_node_in_group(GROUP_VFX) as VfxManager
	if vfx == null:
		return
	vfx.spawn_float_text(global_position + FLOAT_TEXT_OFFSET, text, Global.PAL["brass"][1])


## Тень по солнцу: поставщик стоит на земле, а не парит над дорогой.
func _draw_contact_shadow(outline: Color) -> void:
	var shadow: Color = Color(outline.r, outline.g, outline.b, SHADOW_ALPHA)
	draw_set_transform(SUN_DIRECTION * SHADOW_OFFSET, 0.0, Vector2(1.0, SHADOW_SQUASH))
	draw_circle(Vector2.ZERO, SHADOW_RADIUS, shadow)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Ноги в тёмной коже: тяжёлая стойка держит широкий корпус без наклона.
func _draw_legs(outline: Color) -> void:
	var leather: Array = Global.PAL["leather"]
	var left_leg: Rect2 = Rect2(
		Vector2(-LEG_HALF_WIDTH - LEG_GAP, -LEG_HEIGHT),
		Vector2(LEG_HALF_WIDTH * 2.0, LEG_HEIGHT)
	)
	var right_leg: Rect2 = Rect2(
		Vector2(LEG_GAP, -LEG_HEIGHT),
		Vector2(LEG_HALF_WIDTH * 2.0, LEG_HEIGHT)
	)
	var legs: Array[Rect2] = [left_leg, right_leg]
	for leg: Rect2 in legs:
		draw_rect(leg.grow(OUTLINE_WIDTH * 0.5), outline)
		draw_rect(leg, leather[3])


## Корпус: рубаха, широкие плечи и жилет из двух полок — просвет рубахи читается спереди.
func _draw_body(outline: Color) -> void:
	var cloth: Array = Global.PAL["cloth"]
	var leather: Array = Global.PAL["leather"]
	var torso: Rect2 = Rect2(
		Vector2(-TORSO_HALF_WIDTH, TORSO_TOP),
		Vector2(TORSO_HALF_WIDTH * 2.0, TORSO_HEIGHT)
	)
	draw_rect(torso.grow(OUTLINE_WIDTH), outline)
	draw_rect(torso, cloth[3])

	var shoulder_half: float = TORSO_HALF_WIDTH + SHOULDER_EXTRA
	var shoulders: Rect2 = Rect2(
		Vector2(-shoulder_half, TORSO_TOP),
		Vector2(shoulder_half * 2.0, SHOULDER_HEIGHT)
	)
	draw_rect(shoulders.grow(OUTLINE_WIDTH), outline)
	draw_rect(shoulders, cloth[3])

	var vest_top: float = TORSO_TOP + VEST_TOP_INSET
	var vest_height: float = TORSO_HEIGHT - VEST_TOP_INSET - VEST_BOTTOM_INSET
	var left_panel: Rect2 = Rect2(
		Vector2(-TORSO_HALF_WIDTH, vest_top),
		Vector2(VEST_PANEL_WIDTH, vest_height)
	)
	var right_panel: Rect2 = Rect2(
		Vector2(TORSO_HALF_WIDTH - VEST_PANEL_WIDTH, vest_top),
		Vector2(VEST_PANEL_WIDTH, vest_height)
	)
	var panels: Array[Rect2] = [left_panel, right_panel]
	for panel: Rect2 in panels:
		draw_rect(panel.grow(OUTLINE_WIDTH * 0.5), outline)
		draw_rect(panel, leather[1])


## Голова под широкой шляпой: лицо видно, а тень полей держит силуэт узнаваемым.
func _draw_head(outline: Color) -> void:
	var skin: Array = Global.PAL["skin"]
	var dirt: Array = Global.PAL["dirt"]
	draw_circle(HEAD_CENTER, HEAD_RADIUS + OUTLINE_WIDTH * 0.5, outline)
	draw_circle(HEAD_CENTER, HEAD_RADIUS, skin[1])

	var brim: Rect2 = Rect2(Vector2(-HAT_BRIM_SIZE.x * 0.5, HAT_BRIM_TOP), HAT_BRIM_SIZE)
	draw_rect(brim.grow(OUTLINE_WIDTH * 0.5), outline)
	draw_rect(brim, dirt[2])

	var crown: Rect2 = Rect2(Vector2(-HAT_CROWN_SIZE.x * 0.5, HAT_CROWN_TOP), HAT_CROWN_SIZE)
	draw_rect(crown.grow(OUTLINE_WIDTH * 0.5), outline)
	draw_rect(crown, dirt[1])


## Штрих по направлению взгляда: видно, смотрит поставщик на дверь или на стойку.
func _draw_facing_mark(outline: Color) -> void:
	var facing: Vector2 = Vector2(cos(_look_angle), sin(_look_angle))
	var start: Vector2 = HEAD_CENTER + facing * (HEAD_RADIUS * 0.5)
	draw_line(start, start + facing * FACING_LENGTH, outline, FACING_WIDTH)


## Знак у стойки: готовый контракт — жёлтое «!», пустой слот — значок партии.
func _draw_saloon_marker(outline: Color) -> void:
	var active_sup: Dictionary = Global.get_active_quest(Global.QuestBranch.SUPPLY)
	if not active_sup.is_empty():
		if int(active_sup.get("stage", 0)) == Global.QUEST_STAGE_CLEARED:
			_draw_centered_label(
				READY_MARK_TEXT,
				READY_MARK_OFFSET,
				READY_MARK_FONT_SIZE,
				Global.PAL["brass"][1],
				outline
			)
		return
	_draw_crate_mark(outline)


## Значок ящика поставки: герой видит, что у поставщика есть свободный слот под контракт.
func _draw_crate_mark(outline: Color) -> void:
	var wood: Array = Global.PAL["woodWarm"]
	var brass: Array = Global.PAL["brass"]
	var crate: Rect2 = Rect2(CRATE_MARK_OFFSET - CRATE_SIZE * 0.5, CRATE_SIZE)
	draw_rect(crate.grow(OUTLINE_WIDTH * 0.5), outline)
	draw_rect(crate, wood[1])
	draw_rect(
		Rect2(
			crate.position + Vector2(0.0, CRATE_SIZE.y * 0.5 - CRATE_BAND_HEIGHT * 0.5),
			Vector2(CRATE_SIZE.x, CRATE_BAND_HEIGHT)
		),
		brass[2]
	)
	draw_line(crate.position + Vector2(2.0, 2.0), crate.end - Vector2(2.0, 2.0), wood[3], 1.5)


## Подпись взаимодействия: игрок видит, что поставщик живой, а не декорация.
func _draw_caption(text: String, outline: Color) -> void:
	_draw_centered_label(
		text,
		CAPTION_OFFSET,
		CAPTION_FONT_SIZE,
		Global.PAL["brass"][0],
		outline
	)


## Текст по центру с тёмной подложкой: Node2D не имеет темы, шрифт берётся у движка.
func _draw_centered_label(
	text: String,
	offset: Vector2,
	font_size: int,
	color: Color,
	outline: Color
) -> void:
	var font: Font = ThemeDB.fallback_font
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var origin: Vector2 = offset - Vector2(text_size.x * 0.5, 0.0)
	var plate: Rect2 = Rect2(origin - CAPTION_PADDING, text_size + CAPTION_PADDING * 2.0)
	draw_rect(plate, Color(outline.r, outline.g, outline.b, 0.78))
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
