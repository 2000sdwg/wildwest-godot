class_name NavMeshBuilder
extends NavigationRegion2D
## NavMeshBuilder — навигационная сетка арены: печётся из статических коллайдеров
## узлов группы "nav_obstacles", поэтому стены, ящики и мебель автоматически
## вырезаются из проходимой зоны без ручной расстановки вершин.

# ==================== КОНСТАНТЫ ====================
## Маска парсинга: высокие стены (1) и низкие укрытия (2) — оба слоя мешают проходу.
const PARSED_MASK: int = 3

# ==================== ЭКСПОРТ ====================
## Проходимая зона арены в координатах сцены: за её краем навигации нет.
@export var map_bounds: Rect2 = Rect2(-100.0, -100.0, 2200.0, 1100.0)
## Радиус агента: чем больше, тем шире отступ от стен и ящиков.
@export var nav_agent_radius: float = 20.0
## Группа узлов-препятствий: их коллайдеры вырезаются из проходимой зоны.
@export var obstacle_group: StringName = &"nav_obstacles"


func _ready() -> void:
	if not Global.flag_changed.is_connected(_on_flag_changed):
		Global.flag_changed.connect(_on_flag_changed)
	# Первая печать отложена: к этому моменту вся сцена уже собрана.
	call_deferred("_bake_now", false)

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Печать сетки: новый NavigationPolygon каждый раз, иначе сервер не пересчитает регион.
func _bake_now(on_thread: bool) -> void:
	if not is_inside_tree():
		return
	var poly: NavigationPolygon = NavigationPolygon.new()
	poly.parsed_geometry_type = NavigationPolygon.PARSED_GEOMETRY_STATIC_COLLIDERS
	poly.parsed_collision_mask = PARSED_MASK
	poly.source_geometry_mode = NavigationPolygon.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	poly.source_geometry_group_name = obstacle_group
	poly.agent_radius = nav_agent_radius
	var outline: PackedVector2Array = PackedVector2Array([
		map_bounds.position,
		Vector2(map_bounds.end.x, map_bounds.position.y),
		map_bounds.end,
		Vector2(map_bounds.position.x, map_bounds.end.y),
	])
	poly.add_outline(outline)
	navigation_polygon = poly
	bake_navigation_polygon(on_thread)


## Флаг мира сменился: пианино и дартс меняют коллизию, сетку нужно перепечь.
func _on_flag_changed(_flag_name: String, _value: bool) -> void:
	# UnlockableProp переключает collision_layer через set_deferred — ждём кадр физики.
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	_bake_now(true)
