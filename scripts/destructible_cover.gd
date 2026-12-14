class_name DestructibleCover
extends StaticBody2D
## DestructibleCover — низкое укрытие: герой за ним приседает, но пули летят над кромкой.
## Держит урон на «пробой»: сколы при частичной прочности, сквозные пробоины после нуля.

# ==================== КОНСТАНТЫ ====================
## Слой 2 — низкие укрытия: игрок упирается, пуля проходит насквозь.
const LAYER_LOW_COVER: int = 2
## Группа, по которой герой ищет укрытие.
const LOW_COVER_GROUP: StringName = &"low_cover"
## Вектор полуденного солнца и отступ тени, px.
const SUN_DIRECTION: Vector2 = Vector2(0.58, 0.82)
const SHADOW_OFFSET: float = 10.0
const SHADOW_ALPHA: float = 0.26
## Шаг досок и толщина рамки, px.
const PLANK_STEP: float = 16.0
const FRAME_WIDTH: float = 2.0
## Размер сквозной пробоины, px, и количество пробоин на стадии 2.
const HOLE_SIZE: float = 13.0
const HOLE_OFFSETS: Array[Vector2] = [Vector2(-13.0, -9.0), Vector2(11.0, 8.0)]
## Стадии износа: целый, сколы, пробит насквозь.
const STAGE_INTACT: int = 0
const STAGE_CHIPPED: int = 1
const STAGE_BREACHED: int = 2
## Счёт за разбитую мебель в салуне: сколы дешевле сквозного пролома.
const REPAIR_COST_CHIPPED: int = 6
const REPAIR_COST_BREACHED_EXTRA: int = 10
## Радиус, с которого видно подсказку [E] у груды обломков, px.
const DEBRIS_CLEANUP_MARGIN: float = 52.0
## Груда досок: раскладка кусков (x, y, угол) и размер одного обломка, px.
const DEBRIS_LAYOUT: Array[Vector3] = [
	Vector3(-15.0, 7.0, -0.26),
	Vector3(3.0, 11.0, 0.18),
	Vector3(15.0, 2.0, -0.48),
	Vector3(-6.0, -3.0, 0.62),
	Vector3(9.0, -6.0, -0.12),
	Vector3(-1.0, 1.0, 1.32),
]
const DEBRIS_PLANK_LENGTH: float = 34.0
const DEBRIS_PLANK_HEIGHT: float = 7.0
## Подписи уборки: обломки разбирают шваброй, [E] больше не работает.
const DEBRIS_SCRUB_CAPTION: String = "[ЛКМ] Тереть шваброй"
const DEBRIS_NEED_MOP_CAPTION: String = "Нужна швабра (у стойки)"
const DEBRIS_CLEANED_TEXT: String = "Обломки убраны"
## Сколько секунд трения шваброй нужно, чтобы разобрать груду досок.
const DEBRIS_CLEAN_DURATION: float = 1.45
const DEBRIS_CAPTION_BASELINE: float = -34.0
## Шкала прогресса уборки: размер полосы и её отступ над подписью, px.
const DEBRIS_BAR_SIZE: Vector2 = Vector2(38.0, 4.0)
const DEBRIS_BAR_GAP: float = 10.0
const CAPTION_FONT_SIZE: int = 10
const CAPTION_PADDING: Vector2 = Vector2(3.0, 2.0)
## Отступ всплывающего счёта ремонта от центра мебели, px.
const REPAIR_TEXT_OFFSET: Vector2 = Vector2(0.0, -24.0)
const GROUP_PLAYER: StringName = &"player"
## Группа менеджера эффектов: всплывающий счёт ремонта спавнится через неё.
const VFX_GROUP: StringName = &"vfx"

# ==================== ЭКСПОРТ ====================
## Размер укрытия, px: от него считаются коллизия и отрисовка.
@export var cover_size: Vector2 = Vector2(64.0, 64.0)
## Материал для эффектов попадания: "wood", "stone", "metal".
@export var material_type: String = "wood"
## Сколько урона укрытие держит до появления проломов.
@export var max_breach_hp: int = 180

# ==================== СОСТОЯНИЕ ====================
## Остаток прочности до пролома.
var breach_hp: int = 180
## Укрытие пробито: в досках сквозные тёмные пробоины.
var is_breached: bool = false
## Стадия износа: 0 — целое, 1 — сколы и трещины, 2 — пробито.
var damage_stage: int = STAGE_INTACT
## Груда досок уже разобрана шваброй: утром на её месте поставят новую мебель.
var is_debris_cleaned: bool = false
## Сколько швабры уже втёрто в груду досок, секунды.
var debris_clean_progress: float = 0.0

# ==================== СЛУЖЕБНОЕ ====================
## Сколько попаданий получено: по нему раскладываются дополнительные сколы.
var _hits: int = 0
## Стоит ли укрытие внутри зала: только тогда урон идёт в счёт ремонта.
var _is_saloon_property: bool = false
## Какая стадия износа уже оплачена: одна и та же мебель не считается дважды.
var _reported_damage_stage: int = 0
## Герой рядом с грудой обломков: подсказка [E] и приём ввода включены.
var _player_near_debris: bool = false


func _ready() -> void:
	collision_layer = LAYER_LOW_COVER
	collision_mask = 0
	add_to_group(LOW_COVER_GROUP)
	set_meta("material", material_type)
	breach_hp = max_breach_hp
	is_breached = false
	damage_stage = STAGE_INTACT
	is_debris_cleaned = false
	_hits = 0
	_ensure_shape()
	_is_saloon_property = Global.is_inside_saloon_interior(global_position, get_tree().current_scene)
	if _is_saloon_property and not Global.day_advanced.is_connected(_on_day_advanced):
		Global.day_advanced.connect(_on_day_advanced)


func _process(_delta: float) -> void:
	if _is_saloon_property and is_breached and not is_debris_cleaned:
		var player_node: Node2D = get_tree().get_first_node_in_group(GROUP_PLAYER) as Node2D
		var near_now: bool = (
			player_node != null
			and not bool(player_node.get("is_dead"))
			and _distance_to_rect(player_node.global_position) <= DEBRIS_CLEANUP_MARGIN
		)
		if near_now != _player_near_debris:
			_player_near_debris = near_now
			queue_redraw()
		return
	if _player_near_debris:
		_player_near_debris = false
		queue_redraw()


func _draw() -> void:
	var outline: Color = Global.PAL["outline"]
	# Разбитая мебель зала — груда досок: целого стола больше нет, укрытием она не служит.
	if _is_saloon_property and is_breached:
		if is_debris_cleaned:
			return
		_draw_debris_pile(outline, _debris_fade())
		if _player_near_debris:
			_draw_debris_cleanup(outline)
		return
	var half: Vector2 = cover_size * 0.5
	var rect: Rect2 = Rect2(-half, cover_size)
	var wood: Array = Global.PAL["woodWarm"]

	# Тень по солнцу: укрытие читается объёмным даже в полдень.
	var shadow_offset: Vector2 = SUN_DIRECTION * SHADOW_OFFSET
	draw_rect(
		Rect2(-half + shadow_offset, cover_size),
		Color(outline.r, outline.g, outline.b, SHADOW_ALPHA)
	)

	draw_rect(rect, outline)
	draw_rect(rect.grow(-FRAME_WIDTH), wood[2])

	# Доски: чередование тонов вместо сплошной заливки — дерево видно издалека.
	var plank_top: float = rect.position.y + FRAME_WIDTH
	var plank_index: int = 0
	var inner_bottom: float = rect.end.y - FRAME_WIDTH
	var inner_left: float = rect.position.x + FRAME_WIDTH
	var inner_width: float = rect.size.x - FRAME_WIDTH * 2.0
	while plank_top < inner_bottom:
		var plank_height: float = minf(PLANK_STEP, inner_bottom - plank_top)
		var tone: Color = wood[1] if plank_index % 2 == 0 else wood[2]
		draw_rect(Rect2(Vector2(inner_left, plank_top), Vector2(inner_width, plank_height)), tone)
		plank_top += plank_height
		plank_index += 1

	_draw_damage_stage(rect, outline)

# ==================== ПУБЛИЧНЫЙ API ====================

## Мировой прямоугольник укрытия с центром в global_position.
func get_rect_world() -> Rect2:
	return Rect2(global_position - cover_size * 0.5, cover_size)


## Лежит ли укрытие на отрезке между стрелком и присевшим бойцом.
## Внутри прямоугольника проверка не работает: стрелок вплотную к кромке не должен терять защиту.
func blocks_segment(from_pos: Vector2, to_pos: Vector2) -> bool:
	var rect: Rect2 = get_rect_world()
	if rect.has_point(from_pos) or rect.has_point(to_pos):
		return false
	var corners: Array[Vector2] = [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	]
	for index in range(corners.size()):
		var edge_a: Vector2 = corners[index]
		var edge_b: Vector2 = corners[(index + 1) % corners.size()]
		if Geometry2D.segment_intersects_segment(from_pos, to_pos, edge_a, edge_b) != null:
			return true
	return false


## Урон по укрытию: до нуля герой сидит за целой доской, дальше — за проломом.
func take_damage(amount: int, _dir: Vector2) -> void:
	if amount <= 0 or is_breached:
		return
	_hits += 1
	breach_hp = maxi(0, breach_hp - amount)
	if breach_hp <= 0:
		is_breached = true
		damage_stage = STAGE_BREACHED
	elif breach_hp < max_breach_hp:
		damage_stage = maxi(damage_stage, STAGE_CHIPPED)
	_report_saloon_damage()
	queue_redraw()


## Трение шваброй по груде досок: true — обломки разобраны, мебель ждёт утра.
func scrub_with_mop(amount: float) -> bool:
	if not (_is_saloon_property and is_breached and not is_debris_cleaned):
		return false
	debris_clean_progress += amount
	queue_redraw()
	if debris_clean_progress >= DEBRIS_CLEAN_DURATION:
		is_debris_cleaned = true
		_player_near_debris = false
		_spawn_float_text(DEBRIS_CLEANED_TEXT, Global.PAL["brass"][0])
		queue_redraw()
		return true
	return false

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Разбитая мебель в зале попадает в счёт ремонта: каждая стадия оплачивается один раз.
## Полный пролом превращает мебель в груду досок: укрытием она больше не работает.
func _report_saloon_damage() -> void:
	if not _is_saloon_property:
		return
	if damage_stage >= STAGE_CHIPPED and _reported_damage_stage < STAGE_CHIPPED:
		_reported_damage_stage = STAGE_CHIPPED
		Global.register_saloon_damage(REPAIR_COST_CHIPPED, false)
		_spawn_float_text("-$%d" % REPAIR_COST_CHIPPED, Global.PAL["blood"][0])
	if damage_stage >= STAGE_BREACHED and _reported_damage_stage < STAGE_BREACHED:
		_reported_damage_stage = STAGE_BREACHED
		Global.register_saloon_damage(REPAIR_COST_BREACHED_EXTRA, false)
		_spawn_float_text("-$%d" % REPAIR_COST_BREACHED_EXTRA, Global.PAL["blood"][0])
		set_deferred("collision_layer", 0)
		# Груда досок ждёт уборки игроком: сама она с пола не исчезнет.
		is_debris_cleaned = false


## Утро: мебель восстанавливают только там, где обломки разобрали.
## Неразобранная груда досок остаётся на полу до следующей уборки.
func _on_day_advanced(_new_day: int) -> void:
	if is_breached and not is_debris_cleaned:
		return
	breach_hp = max_breach_hp
	is_breached = false
	damage_stage = STAGE_INTACT
	_reported_damage_stage = 0
	is_debris_cleaned = false
	debris_clean_progress = 0.0
	_hits = 0
	set_deferred("collision_layer", LAYER_LOW_COVER)
	queue_redraw()


## Расстояние от точки до прямоугольника укрытия: по нему считается «подошёл к обломкам».
func _distance_to_rect(point: Vector2) -> float:
	var rect: Rect2 = get_rect_world()
	var closest: Vector2 = Vector2(
		clampf(point.x, rect.position.x, rect.end.x),
		clampf(point.y, rect.position.y, rect.end.y)
	)
	return point.distance_to(closest)


## Всплывающий счёт ремонта над мебелью: цена видна в момент поломки.
func _spawn_float_text(text: String, color: Color) -> void:
	if not is_inside_tree():
		return
	var vfx: VfxManager = get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager
	if vfx == null:
		return
	vfx.spawn_float_text(global_position + REPAIR_TEXT_OFFSET, text, color)


## Груда сломанных досок: наклонённые обломки с контуром и тенью вместо целого стола.
## fade гасит прозрачность по мере трения шваброй: доски уходят с пола на глазах.
func _draw_debris_pile(outline: Color, fade: float) -> void:
	var wood: Array = Global.PAL["woodWarm"]
	var pale: Array = Global.PAL["woodPale"]
	var shadow: Color = Color(outline.r, outline.g, outline.b, SHADOW_ALPHA)
	var rim: Color = _with_alpha(outline, fade)
	for index in range(DEBRIS_LAYOUT.size()):
		var piece: Vector3 = DEBRIS_LAYOUT[index]
		var center: Vector2 = Vector2(piece.x, piece.y)
		var angle: float = piece.z
		var length: float = DEBRIS_PLANK_LENGTH * (0.72 + 0.1 * float(index % 3))
		var size: Vector2 = Vector2(length, DEBRIS_PLANK_HEIGHT)
		var plank: Rect2 = Rect2(-size * 0.5, size)
		draw_set_transform(center + Vector2(3.0, 4.0), angle, Vector2.ONE)
		draw_rect(plank, _with_alpha(shadow, fade))
		draw_set_transform(center, angle, Vector2.ONE)
		draw_rect(plank.grow(1.0), rim)
		var tone: Color = wood[1] if index % 2 == 0 else wood[2]
		draw_rect(plank, _with_alpha(tone, fade))
		draw_rect(
			Rect2(Vector2(plank.position.x + 1.0, plank.position.y + 1.0), Vector2(size.x * 0.5, 1.5)),
			_with_alpha(pale[1], fade)
		)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Щепки по краям груды: место читается выбитым, а не аккуратно сложенным.
	draw_rect(Rect2(Vector2(-24.0, 12.0), Vector2(5.0, 3.0)), _with_alpha(pale[2], fade))
	draw_rect(Rect2(Vector2(19.0, -13.0), Vector2(4.0, 3.0)), _with_alpha(pale[2], fade))


## Прогресс уборки: 1 — доски целы, 0 — груда полностью вытерта шваброй.
func _debris_fade() -> float:
	return clampf(1.0 - (debris_clean_progress / DEBRIS_CLEAN_DURATION), 0.0, 1.0)


## Цвет с общей прозрачностью: одинаковое затухание досок, контура и щепок.
func _with_alpha(color: Color, fade: float) -> Color:
	var faded: Color = color
	faded.a = color.a * fade
	return faded


## Подсказка уборки: [E] больше не работает — обломки разбирают шваброй в руках.
func _draw_debris_cleanup(outline: Color) -> void:
	if debris_clean_progress > 0.0:
		_draw_debris_progress_bar(outline)
	var caption: String = DEBRIS_SCRUB_CAPTION if Global.has_mop_equipped else DEBRIS_NEED_MOP_CAPTION
	_draw_centered_label(caption, Vector2(0.0, DEBRIS_CAPTION_BASELINE), outline)


## Тонкая шкала прогресса уборки: видно, сколько ещё тереть, не глядя на HUD.
func _draw_debris_progress_bar(outline: Color) -> void:
	var ratio: float = clampf(debris_clean_progress / DEBRIS_CLEAN_DURATION, 0.0, 1.0)
	var origin: Vector2 = Vector2(
		-DEBRIS_BAR_SIZE.x * 0.5,
		DEBRIS_CAPTION_BASELINE - DEBRIS_BAR_GAP
	)
	draw_rect(Rect2(origin, DEBRIS_BAR_SIZE), outline)
	draw_rect(
		Rect2(
			origin + Vector2.ONE,
			Vector2((DEBRIS_BAR_SIZE.x - 2.0) * ratio, DEBRIS_BAR_SIZE.y - 2.0)
		),
		Global.PAL["brass"][0]
	)


## Текст с тёмной подложкой: Node2D не имеет темы, шрифт берётся у движка.
func _draw_centered_label(text: String, offset: Vector2, outline: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_FONT_SIZE)
	var origin: Vector2 = offset - Vector2(text_size.x * 0.5, 0.0)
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


## Коллизия по размеру укрытия, если её не поставили руками в сцене.
func _ensure_shape() -> void:
	for child in get_children():
		if child is CollisionShape2D:
			return
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = cover_size
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	add_child(collision)


## Стадия износа читается без подсказок: целые доски, трещины, сквозные пробоины.
func _draw_damage_stage(rect: Rect2, outline: Color) -> void:
	if damage_stage >= STAGE_BREACHED:
		_draw_through_holes(rect, outline)
		return
	if damage_stage >= STAGE_CHIPPED:
		_draw_scratches(rect, outline)


## Стадия 1: тёмные трещины и светлые сколы — укрытие ещё держит, но уже пострадало.
func _draw_scratches(rect: Rect2, outline: Color) -> void:
	var wood: Array = Global.PAL["woodWarm"]
	var pale: Array = Global.PAL["woodPale"]
	var crack: Color = wood[4]
	var centre: Vector2 = rect.get_center()
	var crack_count: int = mini(2 + _hits, 5)
	for index in range(crack_count):
		var origin: Vector2 = centre + Vector2(
			-14.0 + float(index) * 8.0,
			-11.0 + float(index % 3) * 9.0
		)
		var knee: Vector2 = origin + Vector2(7.0, 5.0)
		draw_line(origin, knee, crack, 1.0)
		draw_line(knee, knee + Vector2(-4.0, 7.0), crack, 1.0)
		draw_rect(Rect2(origin + Vector2(-3.0, 2.0), Vector2(4.0, 3.0)), pale[1])
	# Первый скол — дыра до подложки: силуэт укрытия сразу перестаёт быть монолитным.
	draw_rect(Rect2(centre + Vector2(-5.0, -7.0), Vector2(7.0, 5.0)), outline)


## Стадия 2: две сквозные тёмные пробоины со светлыми щепками по краям.
func _draw_through_holes(rect: Rect2, outline: Color) -> void:
	var pale: Array = Global.PAL["woodPale"]
	var half_hole: Vector2 = Vector2.ONE * HOLE_SIZE * 0.5
	var centre: Vector2 = rect.get_center()
	for offset in HOLE_OFFSETS:
		var hole: Rect2 = Rect2(centre + offset - half_hole, Vector2.ONE * HOLE_SIZE)
		draw_rect(hole.grow(2.0), pale[0])
		draw_rect(hole, outline)
		# Щепки по кромкам: пролом выглядит выбитым, а не нарисованным.
		draw_rect(Rect2(hole.position + Vector2(-2.0, 1.0), Vector2(3.0, 4.0)), pale[1])
		draw_rect(Rect2(hole.end - Vector2(1.0, 5.0), Vector2(3.0, 3.0)), pale[1])

