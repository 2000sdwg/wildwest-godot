class_name ShootableProp
extends StaticBody2D
## ShootableProp — стреляемая цель: бутылка или керосиновая лампа.
## Пуля бьёт её (слой 3), стекло разлетается осколками, лампа до выстрела светит тёплым пятном.
## Разбитая утварь салуна остаётся осколками на полу: об них можно порезаться, пока игрок
## не сотрёт их шваброй с пола; утренний ремонт возвращает предмет только на очищенное место.

# ==================== ПЕРЕЧИСЛЕНИЯ ====================
## Состояние утвари: целая, осколки на полу, место убрано до утреннего ремонта.
enum PropState {
	INTACT,
	SHARDS,
	CLEANED,
}

# ==================== КОНСТАНТЫ ====================
## Слой 3 — стреляемые цели: пулю держат только они и высокие стены.
const LAYER_SHOOTABLE: int = 4
## Ноль в слое — цель уже разбита: пули проходят мимо, пока утварь не починят утром.
const LAYER_DISABLED: int = 0
## Счёт за разбитое в салуне: он же строка ремонта в сводке дня.
const REPAIR_COST_BOTTLE: int = 3
const REPAIR_COST_LAMP: int = 8
## Размер коллизии, px: бутылке хватает узкого прямоугольника.
const PROP_SHAPE: Vector2 = Vector2(16.0, 22.0)
## Осколки на полу: позиции и размер пиксельных черепков.
const SHARD_OFFSETS: Array[Vector2] = [
	Vector2(-9.0, 7.0),
	Vector2(-3.0, 10.0),
	Vector2(4.0, 6.0),
	Vector2(9.0, 9.0),
	Vector2(0.0, 3.0),
	Vector2(-12.0, 2.0),
]
const SHARD_SIZE: Vector2 = Vector2(3.0, 2.0)
## Опасность осколков: об них режутся вплотную, убирают с запасом радиуса, px.
const SHARD_HAZARD_RADIUS: float = 20.0
const SHARD_CLEANUP_RADIUS: float = 68.0
const SHARD_DAMAGE: int = 2
const SHARD_DAMAGE_COOLDOWN: float = 0.9
## Сколько секунд трения шваброй нужно, чтобы убрать осколки с пола.
const SHARD_CLEAN_DURATION: float = 1.25
## Подписи уборки: швабра в руках или напоминание, где её взять.
const SHARD_SCRUB_CAPTION: String = "[ЛКМ] Тереть шваброй"
const SHARD_NEED_MOP_CAPTION: String = "Нужна швабра (у стойки)"
const SHARD_CLEANED_TEXT: String = "Осколки убраны"
const SHARD_CAPTION_BASELINE: float = -40.0
## Шкала прогресса уборки: размер полосы и её отступ над подписью, px.
const SHARD_BAR_SIZE: Vector2 = Vector2(34.0, 4.0)
const SHARD_BAR_GAP: float = 10.0
const CAPTION_FONT_SIZE: int = 10
const CAPTION_PADDING: Vector2 = Vector2(3.0, 2.0)
## Отступ всплывающей цены ремонта от центра предмета, px.
const REPAIR_TEXT_OFFSET: Vector2 = Vector2(0.0, -22.0)
## Радиальная текстура света лампы.
const LIGHT_TEXTURE_SIZE: int = 128
const LAMP_LIGHT_COLOR: Color = Color(1.0, 0.78, 0.42)
const LAMP_LIGHT_ENERGY: float = 1.3
const LAMP_LIGHT_SCALE: float = 1.9
const LAMP_LIGHT_HEIGHT: float = -4.0
const LAMP_FLICKER: float = 0.07
## Пламя: HDR-жёлтый, чтобы глоу подхватывал огонёк.
const FLAME_COLOR: Color = Color(1.4, 1.2, 0.6)
const FLAME_CORE_COLOR: Color = Color(1.7, 1.6, 1.1)
## Вектор полуденного солнца и отступ тени, px.
const SUN_DIRECTION: Vector2 = Vector2(0.58, 0.82)
const SHADOW_OFFSET: float = 6.0
const SHADOW_ALPHA: float = 0.3
## Группа менеджера эффектов: осколки спавнятся через неё, без путей к узлам.
const VFX_GROUP: StringName = &"vfx"
## Группа героя: осколки опасны только ему.
const GROUP_PLAYER: StringName = &"player"
## Группа стреляемых пропсов: швабра героя находит осколки по ней.
const GROUP_SHOOTABLE_PROPS: StringName = &"shootable_props"

# ==================== ЭКСПОРТ ====================
## Что это: "bottle" или "oil_lamp".
@export var prop_kind: String = "bottle"

# ==================== СОСТОЯНИЕ ====================
## Целая утварь, осколки на полу или уже убранное место под утренний ремонт.
var state: PropState = PropState.INTACT
## Сколько швабры уже втёрто в осколки, секунды.
var shard_clean_progress: float = 0.0

# ==================== СЛУЖЕБНОЕ ====================
## Стоит ли цель внутри зала: только тогда разбитое стекло идёт в счёт ремонта.
var _is_saloon_property: bool = false
## Герой рядом с осколками: подсказка [E] и приём ввода включены.
var _player_near_shards: bool = false
## Остаток паузы между порезами об осколки, сек.
var _hazard_timer: float = 0.0
## Свет лампы: у бутылки его нет.
var _lamp_light: PointLight2D = null
## Внутренние часы мерцания пламени.
var _time: float = 0.0


func _ready() -> void:
	collision_layer = LAYER_SHOOTABLE
	collision_mask = 0
	set_meta("material", "glass")
	add_to_group(GROUP_SHOOTABLE_PROPS)
	_ensure_shape()
	_is_saloon_property = Global.is_inside_saloon_interior(global_position, get_tree().current_scene)
	if _is_saloon_property and not Global.day_advanced.is_connected(_on_day_advanced):
		Global.day_advanced.connect(_on_day_advanced)
	# Процесс нужен и бутылке: осколки на полу тикают уроном и подсказкой швабры.
	if prop_kind == "oil_lamp":
		_build_lamp_light()


func _process(delta: float) -> void:
	if state == PropState.INTACT:
		_update_lamp_flicker(delta)
		return
	if state == PropState.SHARDS:
		_update_shard_hazard(delta)
		return
	if _player_near_shards:
		_player_near_shards = false
		queue_redraw()


func _draw() -> void:
	var outline: Color = Global.PAL["outline"]
	if state == PropState.SHARDS:
		_draw_broken_shards(outline)
		if _player_near_shards:
			_draw_shard_cleanup(outline)
		return
	if state == PropState.CLEANED:
		# Место убрано и ждёт утреннего ремонта: рисовать нечего.
		return
	var shadow_offset: Vector2 = SUN_DIRECTION * SHADOW_OFFSET
	var shadow: Color = Color(outline.r, outline.g, outline.b, SHADOW_ALPHA)
	if prop_kind == "oil_lamp":
		_draw_lamp(shadow_offset, shadow, outline)
		return
	_draw_bottle(shadow_offset, shadow, outline)

# ==================== ПУБЛИЧНЫЙ API ====================

## Пуля разбивает цель: осколки стекла в точке попадания и счёт ремонта в салуне.
func take_damage(_amount: int, _dir: Vector2) -> void:
	if state != PropState.INTACT:
		return
	_spawn_glass_burst(_dir)
	if not _is_saloon_property:
		queue_free()
		return
	state = PropState.SHARDS
	set_deferred("collision_layer", LAYER_DISABLED)
	if _lamp_light != null:
		_lamp_light.visible = false
	var repair_cost: int = REPAIR_COST_LAMP if prop_kind == "oil_lamp" else REPAIR_COST_BOTTLE
	Global.register_saloon_damage(repair_cost, true)
	_spawn_float_text("-$%d" % repair_cost, Global.PAL["blood"][0])
	queue_redraw()


## Трение шваброй по осколкам: true — пол убран, место ждёт утреннего ремонта.
func scrub_with_mop(amount: float) -> bool:
	if state != PropState.SHARDS:
		return false
	shard_clean_progress += amount
	queue_redraw()
	if shard_clean_progress >= SHARD_CLEAN_DURATION:
		state = PropState.CLEANED
		_player_near_shards = false
		_spawn_float_text(SHARD_CLEANED_TEXT, Global.PAL["brass"][0])
		queue_redraw()
		return true
	return false

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Утро: место под утварь чистят, предмет возвращается только если осколки убрали.
## Неубранные осколки остаются на полу: ремонт не заметает их под ковёр.
func _on_day_advanced(_new_day: int) -> void:
	if state != PropState.CLEANED:
		return
	state = PropState.INTACT
	set_deferred("collision_layer", LAYER_SHOOTABLE)
	if _lamp_light != null:
		_lamp_light.visible = true
	queue_redraw()


## Мерцание пламени: только у целой лампы, у бутылки света нет вовсе.
func _update_lamp_flicker(delta: float) -> void:
	if _lamp_light == null:
		return
	_time += delta
	var flicker: float = 1.0 + sin(_time * 13.0) * LAMP_FLICKER + sin(_time * 31.0) * LAMP_FLICKER * 0.6
	_lamp_light.energy = LAMP_LIGHT_ENERGY * flicker


## Осколки опасны вплотную и убираются с рук: дистанция решает и урон, и подсказку [E].
func _update_shard_hazard(delta: float) -> void:
	_hazard_timer = maxf(0.0, _hazard_timer - delta)
	var player_node: Node2D = get_tree().get_first_node_in_group(GROUP_PLAYER) as Node2D
	var near_now: bool = false
	if player_node != null and not bool(player_node.get("is_dead")):
		var dist: float = global_position.distance_to(player_node.global_position)
		near_now = dist <= SHARD_CLEANUP_RADIUS
		# Порез об стекло: перекат и модальное окно выводят героя из-под урона.
		if (
			dist <= SHARD_HAZARD_RADIUS
			and _hazard_timer <= 0.0
			and not Global.ui_modal_open
			and not bool(player_node.get("is_rolling"))
		):
			_hazard_timer = SHARD_DAMAGE_COOLDOWN
			if player_node.has_method("take_damage"):
				player_node.call("take_damage", SHARD_DAMAGE, Vector2.ZERO)
	if near_now == _player_near_shards:
		return
	_player_near_shards = near_now
	queue_redraw()


## Осколки разбитой утвари: острые черепки с белым бликом — по ним видно опасность на полу.
## По мере трения шваброй черепки бледнеют и сжимаются: работа видна до конца уборки.
func _draw_broken_shards(outline: Color) -> void:
	var fade: float = clampf(1.0 - (shard_clean_progress / SHARD_CLEAN_DURATION), 0.0, 1.0)
	var shrink: float = lerpf(0.6, 1.0, fade)
	var glass: Array = Global.PAL["glass"]
	var glint: Color = Color(1.0, 1.0, 1.0, 0.85 * fade)
	var rim: Color = outline
	rim.a = outline.a * fade
	for index in range(SHARD_OFFSETS.size()):
		var center: Vector2 = SHARD_OFFSETS[index] * shrink
		var reach: float = (SHARD_SIZE.x + 2.0) * shrink
		var shard: PackedVector2Array = PackedVector2Array([
			center + Vector2(-reach, reach * 0.5),
			center + Vector2(0.0, -reach),
			center + Vector2(reach, reach * 0.6),
		])
		var tone: Color = glass[1] if index % 2 == 0 else glass[2]
		tone.a = tone.a * fade
		draw_colored_polygon(shard, tone)
		draw_polyline(
			PackedVector2Array([shard[0], shard[1], shard[2], shard[0]]),
			rim,
			1.0
		)
		draw_rect(Rect2(center + Vector2(-1.0, -reach * 0.4), Vector2(1.5, 1.5)), glint)


## Подсказка уборки: [E] больше не работает — осколки трут шваброй в руках.
func _draw_shard_cleanup(outline: Color) -> void:
	if shard_clean_progress > 0.0:
		_draw_shard_progress_bar(outline)
	var caption: String = SHARD_SCRUB_CAPTION if Global.has_mop_equipped else SHARD_NEED_MOP_CAPTION
	_draw_caption(caption, outline)


## Тонкая шкала прогресса уборки: видно, сколько ещё тереть, не глядя на HUD.
func _draw_shard_progress_bar(outline: Color) -> void:
	var ratio: float = clampf(shard_clean_progress / SHARD_CLEAN_DURATION, 0.0, 1.0)
	var origin: Vector2 = Vector2(-SHARD_BAR_SIZE.x * 0.5, SHARD_CAPTION_BASELINE - SHARD_BAR_GAP)
	draw_rect(Rect2(origin, SHARD_BAR_SIZE), outline)
	draw_rect(
		Rect2(
			origin + Vector2.ONE,
			Vector2((SHARD_BAR_SIZE.x - 2.0) * ratio, SHARD_BAR_SIZE.y - 2.0)
		),
		Global.PAL["brass"][0]
	)


## Подпись действия над осколками: тёмная плашка, чтобы текст читался на любом полу.
func _draw_caption(text: String, outline: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_FONT_SIZE)
	var origin: Vector2 = Vector2(-text_size.x * 0.5, SHARD_CAPTION_BASELINE)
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


## Всплывающий текст у предмета: цена ремонта или подтверждение уборки.
func _spawn_float_text(text: String, color: Color) -> void:
	if not is_inside_tree():
		return
	var vfx: VfxManager = get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager
	if vfx == null:
		return
	vfx.spawn_float_text(global_position + REPAIR_TEXT_OFFSET, text, color)


## Коллизия цели, если её не поставили руками в сцене.
func _ensure_shape() -> void:
	for child in get_children():
		if child is CollisionShape2D:
			return
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = PROP_SHAPE
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	add_child(collision)


## Осколки стекла: направление берётся из направления пули.
func _spawn_glass_burst(dir: Vector2) -> void:
	if not is_inside_tree():
		return
	var vfx: VfxManager = get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager
	if vfx == null:
		return
	var normal: Vector2 = -dir.normalized() if dir.length_squared() > 0.0 else Vector2.UP
	vfx.spawn_impact_vfx(global_position, normal, "glass")


## Тёплый свет лампы: ночью именно он рисует тени от стен и мебели.
func _build_lamp_light() -> void:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0)])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = LIGHT_TEXTURE_SIZE
	texture.height = LIGHT_TEXTURE_SIZE
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)

	_lamp_light = PointLight2D.new()
	_lamp_light.name = "LampLight"
	_lamp_light.texture = texture
	_lamp_light.color = LAMP_LIGHT_COLOR
	_lamp_light.energy = LAMP_LIGHT_ENERGY
	_lamp_light.texture_scale = LAMP_LIGHT_SCALE
	_lamp_light.shadow_enabled = true
	_lamp_light.position = Vector2(0.0, LAMP_LIGHT_HEIGHT)
	add_child(_lamp_light)


## Бутылка: тёмное стекло, горлышко и белый блик — видна и на стойке, и на столе.
func _draw_bottle(shadow_offset: Vector2, shadow: Color, outline: Color) -> void:
	var glass: Array = Global.PAL["glass"]
	draw_circle(shadow_offset, 6.0, shadow)

	var body: Rect2 = Rect2(-5.0, -2.0, 10.0, 12.0)
	draw_rect(body.grow(1.0), outline)
	draw_rect(body, glass[2])

	var neck: Rect2 = Rect2(-2.0, -9.0, 4.0, 8.0)
	draw_rect(neck.grow(1.0), outline)
	draw_rect(neck, glass[2])

	# Блик по левой кромке: стекло читается даже в полуденной тени.
	draw_rect(Rect2(-3.5, -1.0, 1.5, 9.0), glass[0])
	draw_rect(Rect2(-1.0, -8.0, 1.0, 5.0), glass[0])


## Керосиновая лампа: латунный корпус, стеклянный колпак и яркий огонёк.
func _draw_lamp(shadow_offset: Vector2, shadow: Color, outline: Color) -> void:
	var brass: Array = Global.PAL["brass"]
	var glass: Array = Global.PAL["glass"]
	draw_circle(shadow_offset, 7.0, shadow)

	var base: Rect2 = Rect2(-6.0, 0.0, 12.0, 9.0)
	draw_rect(base.grow(1.0), outline)
	draw_rect(base, brass[2])

	var globe: Rect2 = Rect2(-4.0, -8.0, 8.0, 9.0)
	draw_rect(globe.grow(1.0), outline)
	draw_rect(globe, glass[1])

	# Огонь рисуется последним: он должен читаться поверх стекла.
	draw_circle(Vector2(0.0, -4.0), 2.6, FLAME_COLOR)
	draw_circle(Vector2(0.0, -5.0), 1.2, FLAME_CORE_COLOR)
