class_name MopStation
extends Node2D
## MopStation — стойка со шваброй у западной стены салуна.
## [E] берёт швабру в руки и ставит её обратно: пока швабра в руках, герой моет пол,
## а оружие уступает ему руки — стрельба, взвод и перезарядка молчат.

# ==================== КОНСТАНТЫ ====================
## Дистанция, с которой видна подпись [E], px.
const INTERACT_RADIUS: float = 76.0
## Станция стоит на полу, но под героем и мебелью зала.
const STATION_Z_INDEX: int = 5
## Группы игрока, интерактивных объектов и менеджера эффектов: связь без путей к узлам.
const GROUP_PLAYER: StringName = &"player"
const GROUP_INTERACTABLES: StringName = &"interactables"
const VFX_GROUP: StringName = &"vfx"
const INTERACT_KEY: Key = KEY_E
## Ведро: радиус, тёмный обод, синеватая вода и тень по полуденному солнцу.
const BUCKET_RADIUS: float = 13.0
const WATER_RADIUS: float = 9.0
const RIM_WIDTH: float = 2.0
const SUN_DIRECTION: Vector2 = Vector2(0.58, 0.82)
const SHADOW_OFFSET: float = 7.0
const SHADOW_SQUASH: float = 0.55
const SHADOW_ALPHA: float = 0.30
## Прислонённая швабра: угол наклона ручки, её длина и тряпка на конце, px.
const HANDLE_ANGLE: float = -1.25
const HANDLE_LENGTH: float = 46.0
const HANDLE_WIDTH: float = 4.0
const MOP_CLOTH_RADIUS: float = 7.0
## Отступ всплывающего текста над стойкой, px.
const FLOAT_TEXT_OFFSET: Vector2 = Vector2(0.0, -28.0)
## Подписи действия: кегль, базовая линия и плашка под текст.
const CAPTION_FONT_SIZE: int = 10
const CAPTION_BASELINE: float = -34.0
const CAPTION_PADDING: Vector2 = Vector2(3.0, 2.0)
## Швабра в руках — её можно поставить; швабра у стойки — её можно взять.
const CAPTION_EQUIPPED: String = "[E] Поставить швабру"
const CAPTION_STORED: String = "[E] Взять швабру"
const TAKEN_TEXT: String = "Швабра в руках (ЛКМ — мыть, [1-3] — оружие)"
const STORED_TEXT: String = "Швабра поставлена в ведро"

# ==================== СОСТОЯНИЕ ====================
## Герой в радиусе стойки: подпись и клавиша [E] доступны только тогда.
var _player_near: bool = false


func _ready() -> void:
	add_to_group(GROUP_INTERACTABLES)
	z_index = STATION_Z_INDEX
	if not Global.mop_state_changed.is_connected(_on_mop_changed):
		Global.mop_state_changed.connect(_on_mop_changed)


## Дистанция до героя решает, видна ли подпись; рисунок зависит от флага швабры.
func _process(_delta: float) -> void:
	var player_node: Node2D = get_tree().get_first_node_in_group(GROUP_PLAYER) as Node2D
	var near_now: bool = false
	if player_node != null and not bool(player_node.get("is_dead")):
		near_now = global_position.distance_to(player_node.global_position) <= INTERACT_RADIUS
	_player_near = near_now
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or Global.ui_modal_open:
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	if key_event.keycode != INTERACT_KEY:
		return
	Global.set_mop_equipped(not Global.has_mop_equipped)
	var msg: String = TAKEN_TEXT if Global.has_mop_equipped else STORED_TEXT
	var vfx: VfxManager = _vfx()
	if vfx != null:
		vfx.spawn_float_text(global_position + FLOAT_TEXT_OFFSET, msg, Global.PAL["brass"][0])
	get_viewport().set_input_as_handled()


## Ведро с водой и прислонённая к нему швабра: стойку видно без подписи.
func _draw() -> void:
	var outline: Color = Global.PAL["outline"]
	var wood: Array = Global.PAL["woodWarm"]
	var water: Array = Global.PAL["water"]
	draw_set_transform(SUN_DIRECTION * SHADOW_OFFSET, 0.0, Vector2(1.0, SHADOW_SQUASH))
	draw_circle(Vector2.ZERO, BUCKET_RADIUS, Color(outline.r, outline.g, outline.b, SHADOW_ALPHA))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	draw_circle(Vector2.ZERO, BUCKET_RADIUS + RIM_WIDTH, outline)
	draw_circle(Vector2.ZERO, BUCKET_RADIUS, wood[1])
	draw_arc(Vector2.ZERO, BUCKET_RADIUS - 1.0, 0.0, TAU, 24, wood[3], RIM_WIDTH, true)
	draw_circle(Vector2(0.0, -2.0), WATER_RADIUS, water[2])
	draw_circle(Vector2(-3.0, -4.0), WATER_RADIUS * 0.45, water[1])

	if not Global.has_mop_equipped:
		_draw_leaning_mop(outline, wood)
	if _player_near:
		_draw_caption(_caption_text(), outline)

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Швабра в руках: очередь моет пол, поэтому станция показывает подпись «поставить».
func _caption_text() -> String:
	return CAPTION_EQUIPPED if Global.has_mop_equipped else CAPTION_STORED


## Прислонённая швабра: длинный деревянный черенок с серой тряпкой на конце.
func _draw_leaning_mop(outline: Color, wood: Array) -> void:
	var cloth: Array = Global.PAL["woodPale"]
	var base: Vector2 = Vector2(BUCKET_RADIUS * 0.4, -BUCKET_RADIUS * 0.4)
	var top: Vector2 = base + Vector2.from_angle(HANDLE_ANGLE) * HANDLE_LENGTH
	draw_line(base, top, outline, HANDLE_WIDTH + 2.0)
	draw_line(base, top, wood[2], HANDLE_WIDTH)
	draw_circle(top, MOP_CLOTH_RADIUS + 1.0, outline)
	draw_circle(top, MOP_CLOTH_RADIUS, cloth[2])
	draw_circle(top + Vector2(-1.0, -2.0), MOP_CLOTH_RADIUS * 0.55, cloth[1])


## Подпись действия: тёмная плашка, чтобы текст читался на любом полу.
func _draw_caption(text: String, outline: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_FONT_SIZE)
	var origin: Vector2 = Vector2(-text_size.x * 0.5, CAPTION_BASELINE)
	var plate: Rect2 = Rect2(origin - CAPTION_PADDING, text_size + CAPTION_PADDING * 2.0)
	draw_rect(plate, Color(outline.r, outline.g, outline.b, 0.78))
	draw_string(
		font,
		origin,
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		CAPTION_FONT_SIZE,
		Global.PAL["brass"][0]
	)


## Менеджер эффектов из группы "vfx": всплывающий текст не зависит от пути узла.
func _vfx() -> VfxManager:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager


## Флаг швабры сменился: рисунок станции переключается в тот же кадр.
func _on_mop_changed(_equipped: bool) -> void:
	queue_redraw()
