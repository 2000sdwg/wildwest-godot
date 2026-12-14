class_name UnlockableProp
extends StaticBody2D
## UnlockableProp — мебель салуна, которая появляется только после покупки: пианино и
## дартс ждут в сцене выключенными и просыпаются по флагу мира из Global.

# ==================== ПЕРЕЧИСЛЕНИЯ ====================
## Вид объекта решает, какие акцентные детали рисуются поверх корпуса.
enum PropKind {
	PIANO,
	DARTS,
	GENERIC,
}

# ==================== КОНСТАНТЫ ====================
## Слой 2 — низкие укрытия: за пианино прячется герой, поэтому объект ещё и укрытие.
const LAYER_LOW_COVER: int = 2
## Ноль в слое — объект закрыт и не мешает проходу.
const LAYER_DISABLED: int = 0
const LOW_COVER_GROUP: StringName = &"low_cover"
const UNLOCKABLE_GROUP: StringName = &"unlockable_props"
## Флаги мира, по которым определяется вид акцента.
const FLAG_PIANO: String = "has_piano"
const FLAG_DARTS: String = "has_darts"
## id мини-игр: по ним Global помнит, что сегодня уже сыграно.
const MINIGAME_ID_PIANO: String = "piano"
const MINIGAME_ID_DARTS: String = "darts"
## Группы взаимодействия: герой ищется по группе, окно мини-игры — по оверлею.
const GROUP_PLAYER: StringName = &"player"
const GROUP_UI_OVERLAY: StringName = &"ui_overlay"
const VFX_GROUP: StringName = &"vfx"
const INTERACT_KEY: Key = KEY_E
## Вектор полуденного солнца, отступ тени и её прозрачность.
const SUN_DIRECTION: Vector2 = Vector2(0.58, 0.82)
const SHADOW_OFFSET: float = 8.0
const SHADOW_ALPHA: float = 0.26
## Толщина тёмного контура корпуса и шаг клавиш, px.
const OUTLINE_WIDTH: float = 2.0
const KEY_STEP: float = 8.0
const KEY_ROW_HEIGHT: float = 12.0
const BOARD_HEIGHT: float = 4.0
## Блик акцента: период пульсации, сек, и сила осветления.
const GLINT_PERIOD: float = 3.4
const GLINT_LIGHTEN: float = 0.28
## Светлая часть мишени дартса: литерал, потому что палитра грузится в рантайме.
const DARTS_FACE_COLOR: Color = Color(0.96, 0.93, 0.86, 1.0)
## Подпись под мебелью: кегль, отступ, подложка и тексты.
const CAPTION_FONT_SIZE: int = 12
const CAPTION_GAP: float = 14.0
const CAPTION_PADDING: Vector2 = Vector2(5.0, 3.0)
const CAPTION_PLAY: String = "[E] Сыграть (%s)"
const CAPTION_PLAYED: String = "Сыграно сегодня"
const FLOAT_TEXT_OFFSET: Vector2 = Vector2(0.0, -28.0)
const ALREADY_PLAYED_TEXT: String = "Сегодня уже сыграно!"

# ==================== ЭКСПОРТ ====================
## Название объекта для подсказок и меню.
@export var prop_name: String = "Пианино"
## Флаг мира, который открывает объект.
@export var required_flag: String = FLAG_PIANO
## id мини-игры: пусто — выводится из флага (piano или darts).
@export var minigame_id: String = ""
## Радиус, в котором герой может сыграть, px.
@export var interact_radius: float = 82.0
## Размер корпуса и коллизии, px.
@export var prop_size: Vector2 = Vector2(96.0, 48.0)
## Цвет акцентных деталей: клавиши пианино или мишень дартса.
@export var accent_color: Color = Color(0.72, 0.52, 0.24, 1.0)

# ==================== СОСТОЯНИЕ ====================
## Открыт ли объект: закрытый невидим, без коллизии и без кадров.
var is_unlocked: bool = false
## Герой рядом: подпись рисуется только вблизи, иначе зал был бы в тексте.
var _player_near: bool = false

# ==================== СЛУЖЕБНОЕ ====================
## Внутренние часы блика: акцент переливается, мебель читается живой.
var _time: float = 0.0


func _ready() -> void:
	collision_layer = LAYER_LOW_COVER
	collision_mask = 0
	add_to_group(LOW_COVER_GROUP)
	add_to_group(UNLOCKABLE_GROUP)
	if minigame_id.is_empty():
		minigame_id = _resolve_minigame_id()
	_ensure_shape()
	if not Global.flag_changed.is_connected(_on_flag_changed):
		Global.flag_changed.connect(_on_flag_changed)
	_sync_unlocked_state()


func _process(delta: float) -> void:
	_time += delta
	var player: Node2D = get_tree().get_first_node_in_group(GROUP_PLAYER) as Node2D
	_player_near = (
		is_unlocked
		and player != null
		and global_position.distance_to(player.global_position) <= interact_radius
	)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _player_near or Global.ui_modal_open:
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	var code: Key = key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
	if code != INTERACT_KEY:
		return
	if Global.has_played_minigame_today(minigame_id):
		_spawn_float_text(ALREADY_PLAYED_TEXT, Global.PAL["brass"][1])
		get_viewport().set_input_as_handled()
		return
	var overlay: Node = get_tree().get_first_node_in_group(GROUP_UI_OVERLAY)
	if overlay == null or not overlay.has_method("open_prop_minigame"):
		return
	overlay.call("open_prop_minigame", minigame_id, prop_name, global_position)
	# Клавиша [E] больше никому не достаётся: рядом не должен сработать второй объект.
	get_viewport().set_input_as_handled()


func _draw() -> void:
	if not is_unlocked:
		return
	var outline: Color = Global.PAL["outline"]
	var wood: Array = Global.PAL["woodWarm"]
	var rect: Rect2 = Rect2(prop_size * -0.5, prop_size)
	_draw_contact_shadow(rect, outline)
	draw_rect(rect, outline)
	draw_rect(rect.grow(-OUTLINE_WIDTH), wood[1])
	# Верхняя доска светлее: корпус не сливается с досками пола салуна.
	draw_rect(
		Rect2(
			rect.position + Vector2(OUTLINE_WIDTH, OUTLINE_WIDTH),
			Vector2(prop_size.x - OUTLINE_WIDTH * 2.0, BOARD_HEIGHT)
		),
		wood[0]
	)
	match _prop_kind():
		PropKind.PIANO:
			_draw_piano(rect, outline)
		PropKind.DARTS:
			_draw_darts(rect, outline)
		_:
			_draw_generic(rect)
	if _player_near:
		_draw_caption(rect, outline)

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Синхронизация с флагом мира: видимость, коллизия и кадры включаются вместе.
func _sync_unlocked_state() -> void:
	is_unlocked = Global.has_flag(required_flag)
	visible = is_unlocked
	set_deferred("collision_layer", LAYER_LOW_COVER if is_unlocked else LAYER_DISABLED)
	set_process(is_unlocked)
	if is_unlocked:
		_time = 0.0
		queue_redraw()


## Коллизия по размеру корпуса: подресурс правится на месте, чтобы не течь ссылками.
func _ensure_shape() -> void:
	for child in get_children():
		var existing: CollisionShape2D = child as CollisionShape2D
		if existing == null:
			continue
		var rect_shape: RectangleShape2D = existing.shape as RectangleShape2D
		if rect_shape != null:
			rect_shape.size = prop_size
		return
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = prop_size
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	add_child(collision)


## Вид акцента выводится из флага: сцена не хранит лишних свойств.
func _prop_kind() -> PropKind:
	if required_flag == FLAG_PIANO:
		return PropKind.PIANO
	if required_flag == FLAG_DARTS:
		return PropKind.DARTS
	return PropKind.GENERIC


## id мини-игры по флагу: пианино и дартс платят разными ставками.
func _resolve_minigame_id() -> String:
	if required_flag == FLAG_DARTS:
		return MINIGAME_ID_DARTS
	return MINIGAME_ID_PIANO


## Всплывающая подсказка: «сегодня уже сыграно» видно без открытия окна.
func _spawn_float_text(text: String, color: Color) -> void:
	if not is_inside_tree():
		return
	var vfx: VfxManager = get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager
	if vfx == null:
		return
	vfx.spawn_float_text(global_position + FLOAT_TEXT_OFFSET, text, color)


## Подпись под мебелью: клавиша [E] и название, либо отметка о сыгранном дне.
func _draw_caption(rect: Rect2, outline: Color) -> void:
	var brass: Array = Global.PAL["brass"]
	var steel: Array = Global.PAL["steelLight"]
	var played: bool = Global.has_played_minigame_today(minigame_id)
	var text: String = CAPTION_PLAYED if played else (CAPTION_PLAY % prop_name)
	var color: Color = steel[2] if played else brass[0]
	var font: Font = ThemeDB.fallback_font
	var text_size: Vector2 = font.get_string_size(
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		CAPTION_FONT_SIZE
	)
	var origin: Vector2 = Vector2(-text_size.x * 0.5, rect.end.y + CAPTION_GAP)
	var plate: Rect2 = Rect2(origin - CAPTION_PADDING, text_size + CAPTION_PADDING * 2.0)
	draw_rect(plate, Color(outline.r, outline.g, outline.b, 0.78))
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_FONT_SIZE, color)


## Тень по солнцу: мебель стоит на полу, а не парит над ним.
func _draw_contact_shadow(rect: Rect2, outline: Color) -> void:
	var shadow: Color = Color(outline.r, outline.g, outline.b, SHADOW_ALPHA)
	draw_rect(Rect2(rect.position + SUN_DIRECTION * SHADOW_OFFSET, rect.size), shadow)


## Пианино: ряд клавиш по нижней кромке и пюпитр на крышке.
func _draw_piano(rect: Rect2, outline: Color) -> void:
	var inner_width: float = rect.size.x - OUTLINE_WIDTH * 2.0 - 4.0
	var keys: Rect2 = Rect2(
		Vector2(rect.position.x + OUTLINE_WIDTH + 2.0, rect.end.y - KEY_ROW_HEIGHT - 3.0),
		Vector2(inner_width, KEY_ROW_HEIGHT)
	)
	draw_rect(keys, outline)
	var key_count: int = maxi(1, int(keys.size.x / KEY_STEP))
	var key_width: float = keys.size.x / float(key_count)
	for index in range(key_count):
		var key_rect: Rect2 = Rect2(
			Vector2(keys.position.x + key_width * float(index) + 0.5, keys.position.y + 1.0),
			Vector2(key_width - 1.0, keys.size.y - 2.0)
		)
		draw_rect(key_rect, _glint_color(1.0 if index % 2 == 0 else 0.82))
	# Пюпитр на крышке: силуэт читается как пианино, а не как ящик.
	var stand: Rect2 = Rect2(
		Vector2(rect.position.x + rect.size.x * 0.5 - 12.0, rect.position.y + OUTLINE_WIDTH + 1.0),
		Vector2(24.0, 10.0)
	)
	draw_rect(stand, outline)
	draw_rect(stand.grow(-1.0), _glint_color(0.7))


## Дартс: мишень на корпусе и дротик в ней.
func _draw_darts(rect: Rect2, outline: Color) -> void:
	var center: Vector2 = rect.get_center()
	var radius: float = minf(rect.size.x, rect.size.y) * 0.34
	draw_circle(center, radius + 1.5, outline)
	draw_circle(center, radius, _glint_color(1.0))
	draw_circle(center, radius * 0.62, DARTS_FACE_COLOR)
	draw_circle(center, radius * 0.28, _glint_color(0.85))
	# Дротик в мишени: попадание видно без единого кадра анимации.
	draw_line(
		center + Vector2(radius * 0.9, -radius * 0.9),
		center + Vector2(radius * 0.2, -radius * 0.2),
		outline,
		1.5
	)


## Заглушка под будущую мебель: акцентная полоса по центру корпуса.
func _draw_generic(rect: Rect2) -> void:
	draw_rect(
		Rect2(
			Vector2(rect.position.x + OUTLINE_WIDTH, rect.get_center().y - 2.0),
			Vector2(rect.size.x - OUTLINE_WIDTH * 2.0, 4.0)
		),
		_glint_color(0.9)
	)


## Цвет акцента с медленным бликом: мебель ловит свет керосиновых ламп.
func _glint_color(draw_scale: float) -> Color:
	var glint: float = 0.5 + 0.5 * sin(_time * (TAU / GLINT_PERIOD))
	var color: Color = accent_color.lerp(accent_color.lightened(GLINT_LIGHTEN), glint)
	color.a = accent_color.a * clampf(draw_scale, 0.0, 1.0)
	return color


## Реакция на флаг мира: чужие флаги объект не трогают.
func _on_flag_changed(flag_name: String, _value: bool) -> void:
	if flag_name != required_flag:
		return
	_sync_unlocked_state()

