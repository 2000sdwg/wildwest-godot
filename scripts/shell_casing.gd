class_name ShellCasing
extends Node2D
## ShellCasing — латунная гильза с псевдо-3D высотой: вылетает, отскакивает и ложится
## на землю. Своя физика вместо RigidBody2D: гильз на экране десятки, им не нужны
## коллизии — только читаемая дуга полёта и тень на земле.

# ==================== КОНСТАНТЫ ====================
## Тяготение высоты, px/s^2: гильза падает быстро, но полёт успевает прочитаться.
const GRAVITY: float = 580.0
## Упругость отскока и потеря горизонтальной скорости при касании земли.
const BOUNCE_RESTITUTION: float = 0.45
const BOUNCE_FRICTION: float = 0.62
## Сколько отскоков гильза звенит, прежде чем улечься.
const MAX_BOUNCES: int = 3
## Порог вертикальной скорости, ниже которого гильза уже не прыгает.
const SETTLE_SPEED: float = 12.0
## Горизонтальный разлёт и подъём при выбросе.
const EJECT_SPEED_MIN: float = 80.0
const EJECT_SPEED_MAX: float = 150.0
const EJECT_SPREAD: float = 0.35
const EJECT_LIFT_MIN: float = 110.0
const EJECT_LIFT_MAX: float = 180.0
## Скорость вращения в полёте, рад/с.
const ROT_SPEED_MIN: float = -16.0
const ROT_SPEED_MAX: float = 16.0
## Сколько гильза живёт до исчезновения, сек.
const LIFETIME: float = 12.0
## За сколько секунд до конца гильза гаснет.
const FADE_TIME: float = 1.5
## Наклон тени: то же полуденное солнце, что у героя и укрытий.
const SUN_DIRECTION: Vector2 = Vector2(0.58, 0.82)
## Размер гильзы, px: 6x3, как у пиксельной латуни.
const CASING_SIZE: Vector2 = Vector2(6.0, 3.0)
## Подъём гильзы над землёй и отступ тени на единицу высоты.
const HEIGHT_SCALE: float = 0.5
const SHADOW_SCALE: float = 0.28
const SHADOW_ALPHA: float = 0.3

# ==================== СОСТОЯНИЕ ====================
## Высота над землёй, px.
var z: float = 14.0
## Вертикальная скорость, px/s.
var vz: float = 0.0
## Скорость по земле, px/s.
var velocity: Vector2 = Vector2.ZERO
## Угол поворота гильзы, рад.
var rot: float = 0.0
## Скорость вращения, рад/с.
var vrot: float = 0.0
## Сколько отскоков уже было.
var bounces: int = 0

# ==================== СЛУЖЕБНОЕ ====================
## Остаток жизни, сек.
var _life: float = LIFETIME
## Гильза улеглась: дальше только тень и блеск латуни.
var _settled: bool = false


func _ready() -> void:
	_life = LIFETIME


func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	_fly(delta)
	queue_redraw()


func _draw() -> void:
	var outline: Color = Global.PAL["outline"]
	var brass: Array = Global.PAL["brass"]
	var alpha: float = clampf(_life / FADE_TIME, 0.0, 1.0)

	# Тень ползёт по солнцу пропорционально высоте — высота гильзы читается по ней.
	draw_set_transform(SUN_DIRECTION * z * SHADOW_SCALE, 0.0, Vector2(1.0, 0.7))
	draw_circle(Vector2.ZERO, CASING_SIZE.x * 0.45, Color(outline.r, outline.g, outline.b, SHADOW_ALPHA * alpha))
	draw_set_transform(Vector2(0.0, -z * HEIGHT_SCALE), rot, Vector2.ONE)

	var body: Rect2 = Rect2(-CASING_SIZE * 0.5, CASING_SIZE)
	draw_rect(body, _faded(outline, alpha))
	draw_rect(body.grow(-0.5), _faded(brass[1], alpha))
	# Блик на латуни: гильзу видно даже лежащей в тени.
	draw_rect(
		Rect2(Vector2(-CASING_SIZE.x * 0.5, -CASING_SIZE.y * 0.5), Vector2(1.5, CASING_SIZE.y)),
		_faded(brass[0], alpha)
	)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ==================== ПУБЛИЧНЫЙ API ====================

## Задаёт точку выброса и разлёт: гильза не должна лететь одинаково дважды.
func setup(pos: Vector2, eject_angle: float) -> void:
	global_position = pos
	var direction: Vector2 = Vector2.RIGHT.rotated(eject_angle + randf_range(-EJECT_SPREAD, EJECT_SPREAD))
	velocity = direction * randf_range(EJECT_SPEED_MIN, EJECT_SPEED_MAX)
	vz = randf_range(EJECT_LIFT_MIN, EJECT_LIFT_MAX)
	vrot = randf_range(ROT_SPEED_MIN, ROT_SPEED_MAX)
	rot = randf_range(0.0, TAU)
	_life = LIFETIME
	_settled = false

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Полёт по параболе высоты: пока гильза выше земли, она двигается и вращается.
func _fly(delta: float) -> void:
	if _settled:
		return
	global_position += velocity * delta
	vz -= GRAVITY * delta
	z += vz * delta
	rot += vrot * delta
	if z > 0.0:
		return
	_bounce()


## Отскок: каждый следующий ниже и короче, после MAX_BOUNCES гильза замирает.
func _bounce() -> void:
	z = 0.0
	bounces += 1
	if bounces > MAX_BOUNCES or absf(vz) < SETTLE_SPEED:
		_settle()
		return
	vz = -vz * BOUNCE_RESTITUTION
	velocity *= BOUNCE_FRICTION
	vrot *= 0.7


## Гильза улеглась: остаток жизни она просто лежит и гаснет.
func _settle() -> void:
	_settled = true
	z = 0.0
	vz = 0.0
	velocity = Vector2.ZERO
	vrot = 0.0
	rot = 0.0


## Цвет с поправкой на догорание в конце жизни.
func _faded(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * alpha)
