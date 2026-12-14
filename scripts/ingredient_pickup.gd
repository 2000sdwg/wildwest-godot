class_name IngredientPickup
extends Area2D
## IngredientPickup — подбираемый ингредиент для авторского виски: баночка на земле,
## которую достаточно коснуться героем. Летит из разбитого ящика или кактуса, слегка
## подпрыгивает, чтобы её не теряли из виду, и сама уходит в запас бара.

# ==================== КОНСТАНТЫ ====================
## Подбор не мешает физике: слой 0, маска — только герой (слой 4).
const LAYER_NONE: int = 0
const PLAYER_MASK: int = 8
const PLAYER_GROUP: StringName = &"player"
const VFX_GROUP: StringName = &"vfx"
## Радиус подбора, px: чуть больше тела героя, чтобы не ловить пиксель.
const PICKUP_RADIUS: float = 26.0
## Размер баночки, px, и отступ всплывающего текста.
const JAR_SIZE: Vector2 = Vector2(13.0, 15.0)
const FLOAT_TEXT_OFFSET: Vector2 = Vector2(0.0, -24.0)
## Подпрыгивание: амплитуда, px, и скорость, рад/с.
const BOB_AMPLITUDE: float = 2.5
const BOB_SPEED: float = 3.4
## Подбор лежит выше пола, но ниже бойцов.
const DRAW_Z_INDEX: int = 4
## Тень под баночкой.
const SHADOW_RADIUS: float = 7.0
const SHADOW_ALPHA: float = 0.25
const SHADOW_DROP: float = 4.0

# ==================== ЭКСПОРТ ====================
## Ключ ингредиента из Global.WHISKEY_INGREDIENTS.
@export var ingredient_id: String = "cactus"
## Сколько порций даёт одна баночка.
@export var amount: int = 1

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
	var outline: Color = Global.PAL["outline"]
	var accent: Color = _accent_color()
	var bob: float = sin(_time * BOB_SPEED) * BOB_AMPLITUDE

	# Тень остаётся на земле: подпрыгивает только сама баночка.
	draw_circle(
		Vector2(0.0, SHADOW_DROP),
		SHADOW_RADIUS,
		Color(outline.r, outline.g, outline.b, SHADOW_ALPHA)
	)

	var jar: Rect2 = Rect2(Vector2(-JAR_SIZE.x * 0.5, -JAR_SIZE.y + bob), JAR_SIZE)
	draw_rect(jar.grow(1.0), outline)
	# Стекло баночки светлее к типу ингредиента: на песке читается как склянка.
	draw_rect(jar, accent.darkened(0.35))
	draw_rect(
		Rect2(jar.position + Vector2(1.0, 4.0), Vector2(JAR_SIZE.x - 2.0, JAR_SIZE.y - 6.0)),
		accent
	)
	# Пробка: тёплое дерево поверх горлышка.
	draw_rect(
		Rect2(jar.position + Vector2(2.0, -3.0), Vector2(JAR_SIZE.x - 4.0, 3.0)),
		Global.PAL["woodWarm"][1]
	)
	# Блик по левой кромке: склянка не сливается с дорогой.
	draw_rect(
		Rect2(jar.position + Vector2(1.0, 2.0), Vector2(1.5, JAR_SIZE.y - 4.0)),
		Color(1.0, 1.0, 1.0, 0.32)
	)

# ==================== ПУБЛИЧНЫЙ API ====================

## Подбор: только живой герой, иначе баночка ждёт его возвращения.
func _on_body_entered(body: Node2D) -> void:
	if body == null or not body.is_in_group(PLAYER_GROUP):
		return
	if body.get("is_dead") == true:
		return
	Global.add_ingredient(ingredient_id, amount)
	var vfx: VfxManager = _vfx()
	if vfx != null:
		vfx.spawn_float_text(
			global_position + FLOAT_TEXT_OFFSET,
			"+%d %s" % [amount, _ingredient_name()],
			_accent_color().lightened(0.25)
		)
	queue_free()

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Имя ингредиента для всплывашки: реестр бара — единственный источник истины.
func _ingredient_name() -> String:
	var raw: Variant = Global.WHISKEY_INGREDIENTS.get(ingredient_id, null)
	if raw is Dictionary:
		var info: Dictionary = raw
		return String(info.get("name", ingredient_id))
	return ingredient_id


## Цветовой акцент баночки по типу ингредиента: зелень кактуса, муть реки, жар перца.
func _accent_color() -> Color:
	match ingredient_id:
		"cactus":
			return Color(0.42, 0.68, 0.33)
		"river_water":
			return Color(0.38, 0.66, 0.82)
		"ammonia":
			return Color(0.62, 0.80, 0.92)
		"red_pepper":
			return Color(0.82, 0.22, 0.16)
		"burnt_sugar":
			return Color(0.62, 0.38, 0.18)
		"black_molasses":
			return Color(0.36, 0.22, 0.14)
		"tobacco":
			return Color(0.55, 0.42, 0.22)
		"gunpowder":
			return Color(0.30, 0.30, 0.34)
		"snake_head":
			return Color(0.72, 0.18, 0.42)
	return Global.PAL["brass"][1]


## Коллизия подбора создаётся кодом: в сцене лежит один узел без детей.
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


## Менеджер эффектов из группы "vfx": текст подбора не зависит от пути узла.
func _vfx() -> VfxManager:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager
