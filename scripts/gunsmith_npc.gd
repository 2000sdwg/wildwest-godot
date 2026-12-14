class_name GunsmithNpc
extends CharacterBody2D
## GunsmithNpc — живой оружейник на улице у салуна: спавнится кодом, ведёт заказ на порох
## и торгует спецпатронами после открытия мастерской. Связь со сценой идёт только через
## группы "player", "ui_overlay" и "vfx": скрипт не знает ни одного пути к чужим узлам.

# ==================== КОНСТАНТЫ ====================
## Слой мирного NPC и маска мира: герой и бандиты упираются в кузнеца, но не проходят сквозь.
const LAYER_NPC: int = 32
const MASK_WORLD: int = 59
## Радиус круга коллизии: коллизия создаётся кодом, если её нет в узле.
const COLLISION_RADIUS: float = 14.0
## Радиус взаимодействия: подпись и [E] доступны только вблизи.
const INTERACT_RADIUS: float = 84.0
## Группы сцены: герой, окно-оверлей и всплывающий текст.
const GROUP_INTERACTABLES: StringName = &"interactables"
const GROUP_GUNSMITH: StringName = &"gunsmith_npc"
const GROUP_PLAYER: StringName = &"player"
const GROUP_UI_OVERLAY: StringName = &"ui_overlay"
const INTERACT_KEY: Key = KEY_E
## Флаг мира: мастерская открыта, спецпатроны в продаже.
const FLAG_GUNSMITH_UNLOCKED: String = "gunsmith_unlocked"
## Вектор полуденного солнца, отступ, радиус и сплющивание контактной тени.
const SUN_DIRECTION: Vector2 = Vector2(0.58, 0.82)
const SHADOW_OFFSET: float = 14.0
const SHADOW_RADIUS: float = 26.0
const SHADOW_SQUASH: float = 0.50
const SHADOW_ALPHA: float = 0.30
## Силуэт кузнеца: ноги, корпус в тёмной рубахе и широкие плечи, px.
const LEG_HEIGHT: float = 26.0
const LEG_HALF_WIDTH: float = 5.0
const LEG_GAP: float = 2.0
const TORSO_TOP: float = -58.0
const TORSO_HEIGHT: float = 34.0
const TORSO_HALF_WIDTH: float = 16.0
const SHOULDER_EXTRA: float = 5.0
const SHOULDER_HEIGHT: float = 10.0
## Грубый кожаный фартук поверх рубахи и латунная пряжка на поясе, px.
const APRON_HALF_WIDTH: float = 11.0
const APRON_TOP_INSET: float = 7.0
const APRON_BOTTOM_INSET: float = 1.0
const APRON_STRAP_HEIGHT: float = 2.0
const BUCKLE_SIZE: Vector2 = Vector2(6.0, 4.0)
## Голова, тёмная шляпа и борода: лицо кузнеца узнаётся издалека, px.
const HEAD_CENTER: Vector2 = Vector2(0.0, -66.0)
const HEAD_RADIUS: float = 8.0
const BEARD_SIZE: Vector2 = Vector2(12.0, 6.0)
const HAT_BRIM_SIZE: Vector2 = Vector2(38.0, 5.0)
const HAT_BRIM_TOP: float = -77.0
const HAT_CROWN_SIZE: Vector2 = Vector2(18.0, 12.0)
const HAT_CROWN_TOP: float = -87.0
const OUTLINE_WIDTH: float = 2.0
## Походный ящик-верстак рядом с кузнецом: смещение, габариты и крышка с латунной полосой.
const WORKBENCH_OFFSET: Vector2 = Vector2(28.0, -4.0)
const BENCH_SIZE: Vector2 = Vector2(36.0, 20.0)
const BENCH_LID_HEIGHT: float = 7.0
const BENCH_BAND_HEIGHT: float = 2.0
## Инструменты и гильзы на верстаке: ручки клещей и три латунных патрона.
const TOOL_HANDLE_SIZE: Vector2 = Vector2(2.0, 12.0)
const TOOL_HANDLE_GAP: float = 5.0
const CASING_SIZE: Vector2 = Vector2(3.0, 7.0)
const CASING_GAP: float = 5.0
const CASING_COUNT: int = 3
## Маркер задания: восклицание над головой и значок спецпатрона после открытия лавки.
const QUEST_MARK_TEXT: String = "!"
const QUEST_MARK_OFFSET: Vector2 = Vector2(0.0, -114.0)
const QUEST_MARK_FONT_SIZE: int = 18
const AMMO_MARK_OFFSET: Vector2 = Vector2(0.0, -108.0)
const AMMO_MARK_SIZE: Vector2 = Vector2(16.0, 14.0)
## Подписи взаимодействия: до открытия мастерской кузнец ждёт порох, после — торгует.
const QUEST_CAPTION: String = "[E] Оружейник (Мастерская и дело)"
const STALL_CAPTION: String = "[E] Оружейник (Спецпатроны)"
const CAPTION_FONT_SIZE: int = 12
const CAPTION_OFFSET: Vector2 = Vector2(0.0, 24.0)
const CAPTION_PADDING: Vector2 = Vector2(5.0, 3.0)

# ==================== ЭКСПОРТ ====================
## Имя оружейника в диалоге: подставляется в заголовок окна и в подпись лавки.
@export var npc_name: String = "Кайл «Наковальня» (Оружейник)"

# ==================== СОСТОЯНИЕ ====================
## Герой в радиусе взаимодействия: подпись рисуется только вблизи.
var _player_near: bool = false


func _ready() -> void:
	# Top-down: без гравитации, движение строго по плоскости.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = LAYER_NPC
	collision_mask = MASK_WORLD
	add_to_group(GROUP_INTERACTABLES)
	# В группу гостей салуна не входим: менеджер населения не должен считать кузнеца гостем.
	add_to_group(GROUP_GUNSMITH)
	_ensure_collision_shape()


func _process(_delta: float) -> void:
	_update_player_near()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or Global.ui_modal_open:
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	var code: Key = key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
	if code != INTERACT_KEY:
		return
	_open_gunsmith_dialogue()
	# Клавиша [E] больше никому не достаётся: рядом не должен сработать второй объект.
	get_viewport().set_input_as_handled()


## Тень по солнцу, фигура кузнеца с фартуком, верстак рядом, маркер и подпись вблизи.
func _draw() -> void:
	var outline: Color = Global.PAL["outline"]
	_draw_contact_shadow(outline)
	_draw_legs(outline)
	_draw_body(outline)
	_draw_apron(outline)
	_draw_head(outline)
	_draw_workbench(outline)
	_draw_marker(outline)
	if _player_near:
		_draw_caption(outline)

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Коллизия кодом: узел спавнится из менеджера и не имеет собственных детей в сцене.
func _ensure_collision_shape() -> void:
	for child in get_children():
		if child is CollisionShape2D:
			return
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = COLLISION_RADIUS
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.name = "CollisionShape2D"
	collider.shape = shape
	add_child(collider)


## Герой в радиусе и на ногах: подпись и клавиша [E] доступны только тогда.
func _update_player_near() -> void:
	var player: Player = get_tree().get_first_node_in_group(GROUP_PLAYER) as Player
	_player_near = (
		player != null
		and not player.is_dead
		and global_position.distance_to(player.global_position) <= INTERACT_RADIUS
	)


## Окно оружейника открывает оверлей из группы: путь к UI скрипт не знает.
func _open_gunsmith_dialogue() -> void:
	var overlay: Node = get_tree().get_first_node_in_group(GROUP_UI_OVERLAY)
	if overlay == null or not overlay.has_method("open_gunsmith_dialogue"):
		return
	overlay.call("open_gunsmith_dialogue", npc_name)


## Тень по солнцу: кузнец стоит на земле, а не парит над дорогой.
func _draw_contact_shadow(outline: Color) -> void:
	var shadow: Color = Color(outline.r, outline.g, outline.b, SHADOW_ALPHA)
	draw_set_transform(SUN_DIRECTION * SHADOW_OFFSET, 0.0, Vector2(1.0, SHADOW_SQUASH))
	draw_circle(Vector2.ZERO, SHADOW_RADIUS, shadow)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Ноги в тёмной коже: тяжёлая стойка держит широкий корпус кузнеца.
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


## Корпус в тёмной рубахе и широкие плечи: силуэт тяжелее гостя салуна.
func _draw_body(outline: Color) -> void:
	var cloth: Array = Global.PAL["cloth"]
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


## Грубый кожаный фартук с латунной пряжкой: главная примета оружейника.
func _draw_apron(outline: Color) -> void:
	var leather: Array = Global.PAL["leather"]
	var brass: Array = Global.PAL["brass"]
	var apron_top: float = TORSO_TOP + APRON_TOP_INSET
	var apron_height: float = TORSO_HEIGHT - APRON_TOP_INSET - APRON_BOTTOM_INSET
	var apron: Rect2 = Rect2(
		Vector2(-APRON_HALF_WIDTH, apron_top),
		Vector2(APRON_HALF_WIDTH * 2.0, apron_height)
	)
	draw_rect(apron.grow(OUTLINE_WIDTH * 0.5), outline)
	draw_rect(apron, leather[2])
	# Кожаная лямка через плечо: фартук держится на кузнеце, а не висит на груди.
	var strap: Rect2 = Rect2(
		Vector2(-APRON_HALF_WIDTH * 0.5, TORSO_TOP),
		Vector2(APRON_HALF_WIDTH, APRON_STRAP_HEIGHT)
	)
	draw_rect(strap, leather[1])
	# Латунная пряжка пояса: тёплый блик в тёмной коже.
	var buckle: Rect2 = Rect2(
		Vector2(-BUCKLE_SIZE.x * 0.5, apron.end.y - BUCKLE_SIZE.y - 2.0),
		BUCKLE_SIZE
	)
	draw_rect(buckle.grow(1.0), outline)
	draw_rect(buckle, brass[1])


## Голова под тёмной шляпой и борода: кузнец читается даже силуэтом.
func _draw_head(outline: Color) -> void:
	var skin: Array = Global.PAL["skin"]
	var leather: Array = Global.PAL["leather"]
	var dirt: Array = Global.PAL["dirt"]
	draw_circle(HEAD_CENTER, HEAD_RADIUS + OUTLINE_WIDTH * 0.5, outline)
	draw_circle(HEAD_CENTER, HEAD_RADIUS, skin[1])

	var beard: Rect2 = Rect2(
		Vector2(
			HEAD_CENTER.x - BEARD_SIZE.x * 0.5,
			HEAD_CENTER.y + HEAD_RADIUS - BEARD_SIZE.y * 0.5
		),
		BEARD_SIZE
	)
	draw_rect(beard.grow(OUTLINE_WIDTH * 0.5), outline)
	draw_rect(beard, leather[3])

	var brim: Rect2 = Rect2(Vector2(-HAT_BRIM_SIZE.x * 0.5, HAT_BRIM_TOP), HAT_BRIM_SIZE)
	draw_rect(brim.grow(OUTLINE_WIDTH * 0.5), outline)
	draw_rect(brim, dirt[2])

	var crown: Rect2 = Rect2(Vector2(-HAT_CROWN_SIZE.x * 0.5, HAT_CROWN_TOP), HAT_CROWN_SIZE)
	draw_rect(crown.grow(OUTLINE_WIDTH * 0.5), outline)
	draw_rect(crown, dirt[1])


## Походный ящик-верстак справа от кузнеца: крышка, инструменты и латунные гильзы.
func _draw_workbench(outline: Color) -> void:
	var wood: Array = Global.PAL["woodWarm"]
	var brass: Array = Global.PAL["brass"]
	var steel: Array = Global.PAL["steelDark"]
	var bench: Rect2 = Rect2(
		WORKBENCH_OFFSET + Vector2(-BENCH_SIZE.x * 0.5, -BENCH_SIZE.y),
		BENCH_SIZE
	)
	draw_rect(bench.grow(OUTLINE_WIDTH * 0.5), outline)
	draw_rect(bench, wood[2])
	# Крышка верстака светлее корпуса: ящик читается объёмным, а не плоской плашкой.
	var lid: Rect2 = Rect2(bench.position, Vector2(BENCH_SIZE.x, BENCH_LID_HEIGHT))
	draw_rect(lid, wood[0])
	var band: Rect2 = Rect2(
		Vector2(bench.position.x, lid.end.y - BENCH_BAND_HEIGHT),
		Vector2(BENCH_SIZE.x, BENCH_BAND_HEIGHT)
	)
	draw_rect(band, brass[2])
	# Ручки клещей торчат из-за крышки: на верстаке идёт работа.
	var handle_top: float = lid.position.y - TOOL_HANDLE_SIZE.y + 3.0
	var left_handle: Rect2 = Rect2(
		Vector2(WORKBENCH_OFFSET.x - TOOL_HANDLE_GAP - TOOL_HANDLE_SIZE.x * 0.5, handle_top),
		TOOL_HANDLE_SIZE
	)
	var right_handle: Rect2 = Rect2(
		Vector2(WORKBENCH_OFFSET.x + TOOL_HANDLE_GAP - TOOL_HANDLE_SIZE.x * 0.5, handle_top),
		TOOL_HANDLE_SIZE
	)
	var handles: Array[Rect2] = [left_handle, right_handle]
	for handle: Rect2 in handles:
		draw_rect(handle.grow(1.0), outline)
		draw_rect(handle, steel[1])
	# Латунные гильзы на крышке: заказ на порох виден без слов.
	var casing_base: float = lid.position.y - 1.0
	for index in range(CASING_COUNT):
		var casing: Rect2 = Rect2(
			Vector2(
				WORKBENCH_OFFSET.x + CASING_GAP * float(index - 1) - CASING_SIZE.x * 0.5,
				casing_base - CASING_SIZE.y
			),
			CASING_SIZE
		)
		draw_rect(casing.grow(0.5), outline)
		draw_rect(casing, brass[1])


## Маркер над головой: «!» зовёт за заданием, значок патрона сообщает об открытой лавке.
func _draw_marker(outline: Color) -> void:
	var stage: int = Global.get_quest_stage(Global.QUEST_ID_GUNSMITH)
	if stage == Global.QUEST_STAGE_NOT_TAKEN or stage == Global.QUEST_STAGE_CLEARED:
		_draw_centered_label(
			QUEST_MARK_TEXT,
			QUEST_MARK_OFFSET,
			QUEST_MARK_FONT_SIZE,
			Global.PAL["brass"][0],
			outline
		)
		return
	if Global.has_flag(FLAG_GUNSMITH_UNLOCKED):
		_draw_ammo_mark(outline)


## Значок спецпатрона: сине-оранжевый ящичек в латунном ободке над шляпой.
func _draw_ammo_mark(outline: Color) -> void:
	var brass: Array = Global.PAL["brass"]
	var water: Array = Global.PAL["water"]
	var canyon: Array = Global.PAL["canyon"]
	var mark: Rect2 = Rect2(AMMO_MARK_OFFSET - AMMO_MARK_SIZE * 0.5, AMMO_MARK_SIZE)
	draw_rect(mark.grow(OUTLINE_WIDTH * 0.5), outline)
	draw_rect(mark.grow(1.0), brass[2])
	var fill: Rect2 = mark.grow(-1.0)
	draw_rect(fill, water[1])
	# Оранжевая полоса — зажигательный заряд, латунная точка — бронебойный.
	var stripe: Rect2 = Rect2(
		Vector2(fill.position.x, fill.position.y + fill.size.y * 0.5 - 2.0),
		Vector2(fill.size.x, 4.0)
	)
	draw_rect(stripe, canyon[0])
	draw_circle(Vector2(fill.position.x + fill.size.x * 0.5, fill.position.y + 3.0), 1.5, brass[0])


## Подпись взаимодействия: игрок видит, что кузнец живой, а не декорация.
func _draw_caption(outline: Color) -> void:
	var text: String = STALL_CAPTION if Global.has_flag(FLAG_GUNSMITH_UNLOCKED) else QUEST_CAPTION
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
