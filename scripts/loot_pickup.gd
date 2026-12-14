class_name LootPickup
extends Area2D
## LootPickup — патроны и деньги с убитого бандита. Подбирается касанием героя,
## лежит поверх пола и слегка подпрыгивает, чтобы его не теряли из виду.

# ==================== КОНСТАНТЫ ====================
## Пуля и лут никому не мешают физически: слой 0, маска — только герой (слой 4).
const LAYER_NONE: int = 0
const PLAYER_MASK: int = 8
const PLAYER_GROUP: StringName = &"player"
const VFX_GROUP: StringName = &"vfx"
## Радиус подбора, px: чуть больше тела героя, чтобы не ловить пиксель.
const PICKUP_RADIUS: float = 26.0
## Размер пачки и отступ всплывающего текста, px.
const PACK_SIZE: Vector2 = Vector2(16.0, 12.0)
const FLOAT_TEXT_OFFSET: Vector2 = Vector2(0.0, -22.0)
## Подпрыгивание: амплитуда, px, и скорость, рад/с.
const BOB_AMPLITUDE: float = 2.5
const BOB_SPEED: float = 3.4
## Лут лежит выше пола, но ниже бойцов.
const DRAW_Z_INDEX: int = 4
## Тень под пачкой.
const SHADOW_RADIUS: float = 7.0
const SHADOW_ALPHA: float = 0.25
const SHADOW_DROP: float = 4.0
## Цвет текста подбора: спецпатроны читаются голубым AP и оранжевым «зажигательным».
const TEXT_COLOR_AP: Color = Color(0.45, 0.86, 1.0)
const TEXT_COLOR_INCENDIARY: Color = Color(1.0, 0.48, 0.18)
## Акцент пачки на земле: стально-голубой AP и огненно-оранжевый зажигательный.
const ACCENT_AP: Color = Color(0.55, 0.74, 0.88)
const ACCENT_INCENDIARY: Color = Color(1.0, 0.50, 0.16)
## Размер верхней акцентной полосы пачки, px.
const ACCENT_STRIP_HEIGHT: float = 3.0

# ==================== ЭКСПОРТ ====================
## Сколько денег даёт пачка.
@export var money_amount: int = 8
## Тип патронов: "revolver" или "rifle" (ключи Global.ammo_reserve).
@export var ammo_type: String = "revolver"
## Сколько патронов даёт пачка.
@export var ammo_amount: int = 4
## Тип спецпатрона: "" — обычная пачка, "ap" — бронебойные, "incendiary" — зажигательные.
@export var special_ammo_kind: String = ""
## Сколько спецпатронов даёт пачка.
@export var special_ammo_amount: int = 0

# ==================== СЛУЖЕБНОЕ ====================
## Внутренние часы подпрыгивания, сек.
var _time: float = 0.0


func _ready() -> void:
	collision_layer = LAYER_NONE
	collision_mask = PLAYER_MASK
	z_index = DRAW_Z_INDEX
	_ensure_shape()
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var brass: Array = Global.PAL["brass"]
	var lead: Array = Global.PAL["lead"]
	var outline: Color = Global.PAL["outline"]
	var bob: float = sin(_time * BOB_SPEED) * BOB_AMPLITUDE
	var origin: Vector2 = Vector2(-PACK_SIZE.x * 0.5, -PACK_SIZE.y * 0.5 + bob)

	# Тень остаётся на земле: подпрыгивает только сама пачка.
	draw_circle(
		Vector2(0.0, SHADOW_DROP),
		SHADOW_RADIUS,
		Color(outline.r, outline.g, outline.b, SHADOW_ALPHA)
	)

	var pack: Rect2 = Rect2(origin, PACK_SIZE)
	draw_rect(pack.grow(1.0), outline)
	draw_rect(pack, brass[2])
	# Верхняя кромка светлее — пачка читается как объём на песке.
	draw_rect(
		Rect2(pack.position + Vector2(1.0, 1.0), Vector2(PACK_SIZE.x - 2.0, ACCENT_STRIP_HEIGHT)),
		_special_accent_color(brass[1])
	)
	# Свинцовые головки патронов в ряд: сразу видно, что это боеприпас.
	for index in range(3):
		var head_x: float = pack.position.x + 3.0 + float(index) * 4.5
		draw_rect(Rect2(Vector2(head_x, pack.position.y + 4.0), Vector2(2.5, 5.0)), lead[0])

# ==================== ПУБЛИЧНЫЙ API ====================

## Подбор: только живой герой, иначе лут ждёт его возвращения.
func _on_body_entered(body: Node2D) -> void:
	if body == null or not body.is_in_group(PLAYER_GROUP):
		return
	if bool(body.get("is_dead")):
		return
	if money_amount > 0:
		Global.add_loot_or_quest_money(money_amount)
	if ammo_amount > 0:
		Global.add_reserve_rounds(ammo_type, ammo_amount)
	# Спецпатроны идут отдельным резервом: обычные патроны их не заменяют.
	var has_special: bool = not special_ammo_kind.is_empty() and special_ammo_amount > 0
	if has_special:
		Global.add_ammo_rounds(ammo_type, special_ammo_amount, special_ammo_kind)

	var text: String = ""
	if money_amount > 0:
		text = "+$%d" % money_amount
	if ammo_amount > 0:
		text += " +%d патр." % ammo_amount
	if has_special:
		text += " +%d %s" % [special_ammo_amount, _special_tag()]
	var vfx: VfxManager = _vfx()
	if vfx != null and not text.is_empty():
		vfx.spawn_float_text(
			global_position + FLOAT_TEXT_OFFSET,
			text.strip_edges(),
			_text_color(has_special, Global.PAL["brass"][0])
		)
	queue_free()

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Короткий тег спецпатронов во всплывающей строке подбора.
func _special_tag() -> String:
	if special_ammo_kind == Global.AMMO_KIND_AP:
		return "AP"
	return "ЗАЖ"


## Цвет строки подбора: спецпатроны подсвечиваются своим цветом, обычный лут — золотом.
func _text_color(has_special: bool, fallback: Color) -> Color:
	if not has_special:
		return fallback
	if special_ammo_kind == Global.AMMO_KIND_AP:
		return TEXT_COLOR_AP
	return TEXT_COLOR_INCENDIARY


## Акцент пачки на земле: спецпатрон красит верхнюю кромку в свой цвет.
func _special_accent_color(fallback: Color) -> Color:
	if special_ammo_amount <= 0:
		return fallback
	if special_ammo_kind == Global.AMMO_KIND_AP:
		return ACCENT_AP
	if special_ammo_kind == Global.AMMO_KIND_INCENDIARY:
		return ACCENT_INCENDIARY
	return fallback

## Коллизия подбора создаётся кодом: в сцене лут — один узел без детей.
func _ensure_shape() -> void:
	for child in get_children():
		if child is CollisionShape2D:
			return
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = PICKUP_RADIUS
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	add_child(collision)


## Менеджер эффектов из группы "vfx": текст награды не зависит от пути узла.
func _vfx() -> VfxManager:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager
