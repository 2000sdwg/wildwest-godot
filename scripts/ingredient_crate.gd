class_name IngredientCrate
extends StaticBody2D
## IngredientCrate — маленький деревянный ящик или кактус-сагуаро в мире.
## Это НЕ укрытие: объект живёт на слое стреляемых целей и в группе "shootable_props",
## поэтому и пуля, и кулак героя ломают его с первого попадания. Внутри — ингредиент
## для авторского виски, который подбирается касанием. Утром целая тара возвращается.

# ==================== КОНСТАНТЫ ====================
## Слой 3 — стреляемые цели: пуля и кулак находят тару без правок боевых скриптов.
const LAYER_SHOOTABLE: int = 4
## Ноль в слое — ящик уже разбит: попадания проходят мимо до утреннего обновления.
const LAYER_DISABLED: int = 0
const GROUP_SHOOTABLE_PROPS: StringName = &"shootable_props"
## Группа тары мира: по ней режиссёр сцены проверяет, что дублей нет.
const GROUP_INGREDIENT_CRATES: StringName = &"ingredient_crates"
const VFX_GROUP: StringName = &"vfx"
## Размеры тары, px: заметно меньше 64x64 столов-укрытий.
const PROP_SHAPE: Vector2 = Vector2(22.0, 22.0)
const CRATE_SIZE: Vector2 = Vector2(22.0, 22.0)
## Рисунок выше пола и укрытий, но ниже бойцов.
const DRAW_Z_INDEX: int = 3
## Виды тары: обычный ящик или кактус.
const KIND_CRATE: String = "crate"
const KIND_CACTUS: String = "cactus"
## Сцена, где утреннее обновление возвращает разбитую тару на место.
const WORLD_SCENE_NAME: StringName = &"World"
## Вектор полуденного солнца и тень под тарой.
const SUN_DIRECTION: Vector2 = Vector2(0.58, 0.82)
const SHADOW_OFFSET: float = 5.0
const SHADOW_RADIUS: float = 11.0
const SHADOW_ALPHA: float = 0.28

# ==================== ЭКСПОРТ ====================
## Что это: "crate" (ящик) или "cactus" (кактус).
@export var prop_kind: String = "crate"
## Тара лагеря бандитов: редкие ингредиенты и змеиная голова.
@export var is_camp_loot: bool = false

# ==================== СОСТОЯНИЕ ====================
## Тара уже разбита: ждёт утра и не принимает повторных ударов.
var _broken: bool = false


func _ready() -> void:
	collision_layer = LAYER_SHOOTABLE
	collision_mask = 0
	z_index = DRAW_Z_INDEX
	set_meta("material", "wood" if prop_kind == KIND_CRATE else "dirt")
	add_to_group(GROUP_SHOOTABLE_PROPS)
	add_to_group(GROUP_INGREDIENT_CRATES)
	_ensure_shape()
	# Уличная тара обновляется утром: в лагере сцена пересоздаётся целиком.
	if _is_world_scene() and not Global.day_advanced.is_connected(_on_day_advanced):
		Global.day_advanced.connect(_on_day_advanced)


func _draw() -> void:
	var outline: Color = Global.PAL["outline"]
	var shadow_center: Vector2 = SUN_DIRECTION * SHADOW_OFFSET + Vector2(0.0, CRATE_SIZE.y * 0.5)
	draw_circle(shadow_center, SHADOW_RADIUS, Color(outline.r, outline.g, outline.b, SHADOW_ALPHA))
	if prop_kind == KIND_CACTUS:
		_draw_cactus(outline)
		return
	_draw_crate(outline)

# ==================== ПУБЛИЧНЫЙ API ====================

## Попадание пули или кулака: тара ломается с первого раза и выдаёт ингредиент.
func take_damage(_amount: int, hit_dir: Vector2) -> void:
	if _broken:
		return
	_broken = true
	set_deferred("collision_layer", LAYER_DISABLED)
	_spawn_break_vfx(hit_dir)
	_spawn_drop()
	queue_redraw()

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Утро: тара возвращается на прежнее место и снова ловит пули.
func _on_day_advanced(_new_day: int) -> void:
	if not _broken:
		return
	_broken = false
	set_deferred("collision_layer", LAYER_SHOOTABLE)
	queue_redraw()


## Текущая сцена — улица мира: только там разбитая тара ждёт нового дня.
func _is_world_scene() -> bool:
	if not is_inside_tree():
		return false
	var scene: Node = get_tree().current_scene
	return scene != null and scene.name == WORLD_SCENE_NAME


## Щепки ящика или пыль кактуса: материал задаёт цвет и разлёт обломков.
func _spawn_break_vfx(hit_dir: Vector2) -> void:
	if not is_inside_tree():
		return
	var vfx: VfxManager = get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager
	if vfx == null:
		return
	var normal: Vector2 = -hit_dir.normalized() if hit_dir.length_squared() > 0.0 else Vector2.UP
	var mat_type: String = "wood" if prop_kind == KIND_CRATE else "dirt"
	vfx.spawn_impact_vfx(global_position, normal, mat_type)


## Что выпало: кактус даёт себя, лагерь — редкие позиции со змеиной головой.
func _spawn_drop() -> void:
	var drop_id: String = _roll_drop_id()
	if drop_id.is_empty() or not is_inside_tree():
		return
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var pickup: IngredientPickup = IngredientPickup.new()
	pickup.ingredient_id = drop_id
	pickup.amount = 1
	pickup.position = global_position
	# Подбор входит в дерево отложенно: удар приходит из физического шага пули.
	scene.call_deferred("add_child", pickup)


## Реестр дропа: у кактуса — сам кактус, у ящика — пул уличный или лагерный.
func _roll_drop_id() -> String:
	if prop_kind == KIND_CACTUS:
		return "cactus"
	var pool: Array[String] = Global.CRATE_INGREDIENTS_CAMP if is_camp_loot else Global.CRATE_INGREDIENTS_STREET
	if pool.is_empty():
		return ""
	return pool[randi() % pool.size()]


## Коллизия тары, если её не поставили руками в сцене: квадрат 22x22.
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


## Компактный ящичек 22x22: диагональная планка и цветной ярлык — не спутать со столом.
func _draw_crate(outline: Color) -> void:
	var wood: Array = Global.PAL["woodWarm"]
	var pale: Array = Global.PAL["woodPale"]
	var half: Vector2 = CRATE_SIZE * 0.5
	if _broken:
		# Разбитый ящик: пара щепок и тёмное дно до утра.
		draw_rect(Rect2(Vector2(-half.x, 2.0), Vector2(CRATE_SIZE.x, 4.0)), wood[3])
		draw_rect(Rect2(Vector2(-half.x + 2.0, -1.0), Vector2(7.0, 2.0)), pale[2])
		draw_rect(Rect2(Vector2(1.0, 0.0), Vector2(8.0, 2.0)), wood[2])
		return
	var body: Rect2 = Rect2(-half, CRATE_SIZE)
	draw_rect(body.grow(1.0), outline)
	draw_rect(body, wood[1])
	# Светлая верхняя кромка: ящик читается как объём на песке.
	draw_rect(Rect2(body.position + Vector2(1.0, 1.0), Vector2(CRATE_SIZE.x - 2.0, 2.0)), wood[0])
	# Диагональная планка — подпись ящика, а не стола-укрытия.
	var diag: PackedVector2Array = PackedVector2Array([
		body.position + Vector2(1.0, CRATE_SIZE.y - 2.0),
		body.position + Vector2(3.5, CRATE_SIZE.y - 1.0),
		body.position + Vector2(CRATE_SIZE.x - 1.0, 2.0),
		body.position + Vector2(CRATE_SIZE.x - 3.5, 1.0),
	])
	draw_colored_polygon(diag, pale[1])
	# Цветной ярлычок-штамп: тара с товаром видна издалека.
	draw_rect(Rect2(Vector2(-3.0, -3.5), Vector2(6.0, 5.0)), Global.PAL["brass"][2])
	draw_rect(Rect2(Vector2(-2.0, -2.5), Vector2(4.0, 3.0)), Global.PAL["barnRed"][1])


## Сочный сагуаро с двумя «руками»: разбитый оставляет крошечный зелёный пенёк.
func _draw_cactus(outline: Color) -> void:
	var foliage: Array = Global.PAL["foliage"]
	if _broken:
		draw_rect(Rect2(Vector2(-4.0, 4.0), Vector2(8.0, 6.0)), foliage[2])
		draw_rect(Rect2(Vector2(-4.0, 3.0), Vector2(8.0, 1.5)), foliage[0])
		return
	var trunk: Rect2 = Rect2(Vector2(-4.0, -14.0), Vector2(8.0, 26.0))
	_draw_cactus_part(trunk, outline, foliage)
	# Две руки на разной высоте: силуэт сагуаро узнаётся с первого взгляда.
	_draw_cactus_part(Rect2(Vector2(-11.0, -6.0), Vector2(7.0, 5.0)), outline, foliage)
	_draw_cactus_part(Rect2(Vector2(-11.0, -12.0), Vector2(5.0, 6.0)), outline, foliage)
	_draw_cactus_part(Rect2(Vector2(4.0, -10.0), Vector2(7.0, 5.0)), outline, foliage)
	_draw_cactus_part(Rect2(Vector2(6.0, -16.0), Vector2(5.0, 6.0)), outline, foliage)
	# Светлая грань по левой кромке ствола: объём без шейдеров.
	draw_rect(Rect2(Vector2(-3.0, -13.0), Vector2(1.5, 23.0)), foliage[0])
	# Мелкие светлые колючки: кактус не путается с кустом полыни.
	var spine: Color = Global.PAL["woodPale"][0]
	for index in range(4):
		var spine_y: float = -12.0 + float(index) * 6.0
		draw_rect(Rect2(Vector2(-6.0, spine_y), Vector2(1.5, 1.0)), spine)
		draw_rect(Rect2(Vector2(4.5, spine_y + 2.0), Vector2(1.5, 1.0)), spine)


## Один сегмент кактуса: тёмный контур плюс зелёный объём.
func _draw_cactus_part(part: Rect2, outline: Color, foliage: Array) -> void:
	draw_rect(part.grow(1.0), outline)
	draw_rect(part, foliage[1])

