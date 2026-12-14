class_name SaloonStation
extends Node2D
## SaloonStation — станция салуна: склад-касса для закупок и койка для сна. Узел сам
## рисует мебель и подсказку, а окна отдаёт оверлею через группу "ui_overlay",
## поэтому станция не знает ни одной ссылки на UI-узлы.

# ==================== ПЕРЕЧИСЛЕНИЯ ====================
## Вид станции: склад и закупка или койка с концом дня.
enum StationKind {
	SHOP,
	BED,
}

# ==================== КОНСТАНТЫ ====================
const GROUP_INTERACTABLES: StringName = &"interactables"
const GROUP_PLAYER: StringName = &"player"
const GROUP_UI_OVERLAY: StringName = &"ui_overlay"
const INTERACT_KEY: Key = KEY_E
## Вектор полуденного солнца, отступ и сплющивание контактной тени.
const SUN_DIRECTION: Vector2 = Vector2(0.58, 0.82)
const SHADOW_OFFSET: float = 7.0
const SHADOW_ALPHA: float = 0.28
const OUTLINE_WIDTH: float = 2.0
## Ящик припасов: корпус, толщина крышки и размер латунного уголка, px.
const CRATE_SIZE: Vector2 = Vector2(44.0, 32.0)
const CRATE_LID_HEIGHT: float = 6.0
const CORNER_SIZE: float = 4.0
## Койка: корпус, высота подушки и толщина одеяла, px.
const BED_SIZE: Vector2 = Vector2(52.0, 84.0)
const PILLOW_SIZE: Vector2 = Vector2(40.0, 14.0)
const BLANKET_TOP_RATIO: float = 0.42
## Подпись под мебелью: кегль, отступ и подложка.
const CAPTION_FONT_SIZE: int = 12
const CAPTION_GAP: float = 18.0
const CAPTION_PADDING: Vector2 = Vector2(5.0, 3.0)
const SHOP_CAPTION: String = "[E] Склад и закупка"
const BED_CAPTION: String = "[E] Отдохнуть (Конец дня)"

# ==================== ЭКСПОРТ ====================
## Вид станции: склад или койка.
@export var kind: StationKind = StationKind.SHOP
## Радиус, в котором герой может воспользоваться станцией, px.
@export var interact_radius: float = 78.0

# ==================== СОСТОЯНИЕ ====================
## Герой рядом: подпись рисуется только вблизи, иначе зал был бы в тексте.
var _player_near: bool = false


func _ready() -> void:
	add_to_group(GROUP_INTERACTABLES)
	z_index = 5


func _process(_delta: float) -> void:
	var player: Node2D = get_tree().get_first_node_in_group(GROUP_PLAYER) as Node2D
	_player_near = (
		player != null
		and global_position.distance_to(player.global_position) <= interact_radius
	)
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
	var overlay: Node = get_tree().get_first_node_in_group(GROUP_UI_OVERLAY)
	if overlay == null:
		return
	var method: StringName = &"open_shop" if kind == StationKind.SHOP else &"open_day_summary"
	if not overlay.has_method(method):
		return
	overlay.call(method)
	get_viewport().set_input_as_handled()



## Мебель станции: ящик-касса у бара или койка у западной стены зала.
func _draw() -> void:
	var outline: Color = Global.PAL["outline"]
	if kind == StationKind.BED:
		_draw_bed(outline)
	else:
		_draw_shop_crate(outline)
	if _player_near:
		_draw_caption(outline)

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Деревянный ящик припасов: тёплое дерево, латунные уголки и крышка с замком.
func _draw_shop_crate(outline: Color) -> void:
	var wood: Array = Global.PAL["woodWarm"]
	var brass: Array = Global.PAL["brass"]
	_draw_shadow(Vector2(CRATE_SIZE.x, CRATE_SIZE.y * 0.5))

	var body: Rect2 = Rect2(Vector2(-CRATE_SIZE.x * 0.5, -CRATE_SIZE.y * 0.5), CRATE_SIZE)
	draw_rect(body, outline)
	draw_rect(body.grow(-OUTLINE_WIDTH), wood[2])
	# Крышка светлее корпуса: ящик читается объёмным сверху.
	draw_rect(
		Rect2(
			body.position + Vector2(OUTLINE_WIDTH, OUTLINE_WIDTH),
			Vector2(CRATE_SIZE.x - OUTLINE_WIDTH * 2.0, CRATE_LID_HEIGHT)
		),
		wood[1]
	)
	# Латунные уголки: касса, а не обычный ящик.
	for corner in [
		body.position,
		Vector2(body.end.x - CORNER_SIZE, body.position.y),
		Vector2(body.position.x, body.end.y - CORNER_SIZE),
		body.end - Vector2(CORNER_SIZE, CORNER_SIZE),
	]:
		draw_rect(Rect2(corner, Vector2(CORNER_SIZE, CORNER_SIZE)), brass[2])
	# Замок по центру крышки — точка, к которой тянется взгляд.
	draw_rect(
		Rect2(Vector2(-3.0, body.position.y + 2.0), Vector2(6.0, 5.0)),
		brass[1]
	)


## Койка: деревянный каркас, бордовое одеяло и светлая подушка.
func _draw_bed(outline: Color) -> void:
	var wood: Array = Global.PAL["woodWarm"]
	var blanket: Array = Global.PAL["barnRed"]
	var pale: Array = Global.PAL["woodPale"]
	_draw_shadow(Vector2(BED_SIZE.x, BED_SIZE.y * 0.6))

	var frame: Rect2 = Rect2(Vector2(-BED_SIZE.x * 0.5, -BED_SIZE.y * 0.5), BED_SIZE)
	draw_rect(frame, outline)
	draw_rect(frame.grow(-OUTLINE_WIDTH), wood[1])
	var inner: Rect2 = frame.grow(-OUTLINE_WIDTH - 2.0)
	# Одеяло закрывает нижнюю часть койки: изголовье остаётся под подушкой.
	var blanket_top: float = inner.position.y + inner.size.y * BLANKET_TOP_RATIO
	draw_rect(
		Rect2(
			Vector2(inner.position.x, blanket_top),
			Vector2(inner.size.x, inner.end.y - blanket_top)
		),
		blanket[1]
	)
	draw_rect(
		Rect2(Vector2(inner.position.x, blanket_top), Vector2(inner.size.x, 3.0)),
		blanket[0]
	)
	var pillow: Rect2 = Rect2(
		Vector2(inner.get_center().x - PILLOW_SIZE.x * 0.5, inner.position.y + 4.0),
		PILLOW_SIZE
	)
	draw_rect(pillow.grow(1.0), outline)
	draw_rect(pillow, pale[0])
	# Спинка изголовья: койка стоит у стены, а не лежит посреди зала.
	draw_rect(
		Rect2(Vector2(frame.position.x, frame.position.y - 6.0), Vector2(BED_SIZE.x, 6.0)),
		wood[3]
	)


## Тень по солнцу: мебель стоит на полу салуна.
func _draw_shadow(size: Vector2) -> void:
	var outline: Color = Global.PAL["outline"]
	var shadow: Color = Color(outline.r, outline.g, outline.b, SHADOW_ALPHA)
	draw_rect(Rect2(-size * 0.5 + SUN_DIRECTION * SHADOW_OFFSET, size), shadow)


## Подпись станции: короткая строка с клавишей, читается без наведения.
func _draw_caption(outline: Color) -> void:
	var brass: Array = Global.PAL["brass"]
	var text: String = BED_CAPTION if kind == StationKind.BED else SHOP_CAPTION
	var font: Font = ThemeDB.fallback_font
	var text_size: Vector2 = font.get_string_size(
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		CAPTION_FONT_SIZE
	)
	var origin: Vector2 = Vector2(-text_size.x * 0.5, _caption_baseline(text_size))
	var plate: Rect2 = Rect2(origin - CAPTION_PADDING, text_size + CAPTION_PADDING * 2.0)
	draw_rect(plate, Color(outline.r, outline.g, outline.b, 0.78))
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_FONT_SIZE, brass[0])


## Базовая линия подписи: под мебелью, на одном отступе для обеих станций.
func _caption_baseline(text_size: Vector2) -> float:
	var half_height: float = BED_SIZE.y * 0.5 if kind == StationKind.BED else CRATE_SIZE.y * 0.5
	return half_height + CAPTION_GAP + text_size.y
