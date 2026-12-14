class_name SaloonDoor
extends Node2D
## SaloonDoor — распашная створка салуна на пружине: герой задевает её, и она качается
## туда-сюда. Своя пружина вместо RigidBody2D: створке нужен только импульс и звон.

# ==================== КОНСТАНТЫ ====================
## Жёсткость пружины возврата и демпфирование качания.
const SPRING: float = 36.0
const DAMP: float = 5.2
## Предел отклонения от base_angle: створка не проламывается в стену.
const MAX_SWING: float = 1.45
## Импульс от проходящего игрока и его минимальная скорость, px/s.
const PUSH_IMPULSE: float = 16.0
const PUSH_MIN_SPEED: float = 6.0
## Толщина створки, px.
const DOOR_WIDTH: float = 10.0
## Вектор полуденного солнца для тени и её отступ, px.
const SUN_DIRECTION: Vector2 = Vector2(0.58, 0.82)
const SHADOW_OFFSET: float = 6.0
const SHADOW_ALPHA: float = 0.28
## Маска слоя 4 — зона ловит только тело игрока.
const PLAYER_MASK: int = 8

# ==================== ЭКСПОРТ ====================
## Длина створки от петли до края, px.
@export var door_length: float = 60.0
## Базовый угол: PI/2 — верхняя створка, -PI/2 — нижняя.
@export var base_angle: float = PI * 0.5

# ==================== СОСТОЯНИЕ ====================
## Отклонение от base_angle, радианы.
var swing_angle: float = 0.0
## Угловая скорость качания, рад/с.
var angular_vel: float = 0.0

# ==================== СЛУЖЕБНОЕ ====================
## Зона, которая ловит проходящего игрока.
var _trigger: Area2D = null


func _ready() -> void:
	rotation = base_angle
	_build_trigger()


func _physics_process(delta: float) -> void:
	# Пружина тянет створку в исходное положение, демпфер гасит раскачку.
	var accel: float = -SPRING * swing_angle - DAMP * angular_vel
	angular_vel += accel * delta
	swing_angle = clampf(swing_angle + angular_vel * delta, -MAX_SWING, MAX_SWING)
	if is_equal_approx(absf(swing_angle), MAX_SWING):
		angular_vel = 0.0
	rotation = base_angle + swing_angle
	queue_redraw()


func _draw() -> void:
	var outline: Color = Global.PAL["outline"]
	var wood: Array = Global.PAL["woodWarm"]
	var half_width: float = DOOR_WIDTH * 0.5

	# Тень лежит по солнцу; смещение переводится в локальные координаты створки.
	var shadow_offset: Vector2 = SUN_DIRECTION.rotated(-rotation) * SHADOW_OFFSET
	var shadow: Color = Color(outline.r, outline.g, outline.b, SHADOW_ALPHA)
	var corners: PackedVector2Array = PackedVector2Array([
		shadow_offset + Vector2(0.0, -half_width),
		shadow_offset + Vector2(door_length, -half_width),
		shadow_offset + Vector2(door_length, half_width),
		shadow_offset + Vector2(0.0, half_width),
	])
	draw_colored_polygon(corners, shadow)

	var panel: Rect2 = Rect2(Vector2(0.0, -half_width), Vector2(door_length, DOOR_WIDTH))
	draw_rect(panel, outline)
	draw_rect(panel.grow(-2.0), wood[1])
	# Верхняя кромка светлее: доска читается объёмной при полуденном свете.
	draw_rect(Rect2(panel.position, Vector2(door_length, 1.5)), wood[0])
	# Поперечные планки делят створку на три части — классический салунный вид.
	for index in range(1, 3):
		var x: float = door_length * float(index) / 3.0
		draw_line(Vector2(x, -half_width + 2.0), Vector2(x, half_width - 2.0), wood[3], 1.0)
	# Петля у основания.
	draw_circle(Vector2(2.0, 0.0), 2.5, wood[4])

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Зона вдоль створки: тело игрока в ней передаёт импульс качания.
func _build_trigger() -> void:
	_trigger = Area2D.new()
	_trigger.name = "Trigger"
	_trigger.collision_layer = 0
	_trigger.collision_mask = PLAYER_MASK
	_trigger.monitorable = false

	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(door_length, DOOR_WIDTH + 24.0)
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	collision.position = Vector2(door_length * 0.5, 0.0)
	_trigger.add_child(collision)
	_trigger.body_entered.connect(_on_body_entered)
	add_child(_trigger)


## Импульс по скорости игрока: створка улетает в ту сторону, куда её толкнули.
func _on_body_entered(body: Node2D) -> void:
	var player_body: CharacterBody2D = body as CharacterBody2D
	if player_body == null:
		return
	var normal: Vector2 = Vector2.RIGHT.rotated(rotation).orthogonal()
	var along: float = player_body.velocity.dot(normal)
	if absf(along) < PUSH_MIN_SPEED:
		return
	angular_vel += signf(along) * PUSH_IMPULSE
