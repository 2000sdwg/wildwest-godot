class_name Crosshair
extends Node2D
## Crosshair — двойной прицел: точка у курсора (куда игрок наводит мышь) и перекрестие
## реального ствола на той же дистанции, разведённое по текущему разбросу.
## Линия между ними показывает недоворот пружины наведения, риски — разлёт пули.

# ==================== КОНСТАНТЫ ====================
## Размер белой точки и её тёмного контура, px (2x2 поверх 4x4).
const DOT_SIZE: float = 2.0
const DOT_OUTLINE_SIZE: float = 4.0
## Рамка вокруг курсора в режиме фокуса (ПКМ), px.
const FOCUS_FRAME_SIZE: float = 10.0
## Нижняя граница дистанции прицела: вплотную к герою перекрестие не схлопывается в точку.
const AIM_MIN_DISTANCE: float = 60.0
## Перекрестие считается разошедшимся с курсором, только если зазор больше этого, px.
const AIM_LEAD_GAP: float = 8.0
## Линия недоворота ствола: цвет и толщина.
const AIM_LEAD_COLOR: Color = Color(0.83, 0.36, 0.27, 0.40)
const AIM_LEAD_WIDTH: float = 1.5
## Центральная точка перекрестия: цветной квадрат 4x4 в тёмном контуре 6x6.
const AIM_DOT_SIZE: float = 4.0
const AIM_DOT_OUTLINE_SIZE: float = 6.0
## Длина и толщина одной прямой риски, px.
const AIM_TICK_LENGTH: float = 10.0
const AIM_TICK_WIDTH: float = 2.0
## Пределы отхода рисок от центра на дистанции прицела, px.
const AIM_SPREAD_MIN_PX: float = 8.0
const AIM_SPREAD_MAX_PX: float = 140.0
## Цвета: курсор, ствол, ствол при упоре в стену.
const CURSOR_COLOR: Color = Color(1.0, 1.0, 1.0, 1.0)
const AIM_COLOR: Color = Color(0.86, 0.13, 0.11, 1.0)
const BLOCKED_COLOR: Color = Color(0.93, 0.49, 0.08, 1.0)
## Группа, по которой пуля находит прицел для хитмаркера.
const GROUP_CROSSHAIR: StringName = &"crosshair"
## Хитмаркер: сколько живёт, отступ от центра, длина луча, толщина и контур.
const HITMARKER_TIME: float = 0.16
const HITMARKER_OFFSET: float = 10.0
const HITMARKER_LENGTH: float = 7.0
const HITMARKER_WIDTH: float = 2.0
const HITMARKER_OUTLINE: float = 2.0
const HITMARKER_COLOR: Color = Color(1.0, 0.85, 0.45)
const HITMARKER_FATAL_COLOR: Color = Color(1.0, 0.32, 0.26)

# ==================== ЭКСПОРТ ====================
## Герой, чей ствол рисуется. Пусто — берётся owner.
@export var player: Player = null

# ==================== СЛУЖЕБНОЕ ====================
## Остаток жизни хитмаркера, сек; 0 — крестик не рисуется.
var _hitmarker_time_left: float = 0.0
## Попадание смертельное: крестик краснеет и крупнеет.
var _hitmarker_fatal: bool = false


func _ready() -> void:
	if player == null:
		player = owner as Player
	if player == null:
		push_warning("Crosshair: Player не найден, прицел отключён.")
		set_process(false)
		return
	add_to_group(GROUP_CROSSHAIR)
	z_index = 100
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)


func _process(delta: float) -> void:
	_hitmarker_time_left = maxf(0.0, _hitmarker_time_left - delta)
	queue_redraw()


func _draw() -> void:
	if player == null:
		return
	# Открытое окно или барабан: курсор ведёт мышь по слотам, свой прицел молчит.
	if Global.ui_modal_open or player.is_reloading:
		return
	_draw_cursor()
	var aim_pos: Vector2 = _draw_aim_marks()
	if _hitmarker_time_left > 0.0:
		_draw_hitmarker(aim_pos)

# ==================== ПУБЛИЧНЫЙ API ====================

## Показывает попадание на 0.16 сек. Зовёт пуля: игрок видит результат без взгляда на цель.
func trigger_hitmarker(fatal: bool) -> void:
	_hitmarker_fatal = fatal
	_hitmarker_time_left = HITMARKER_TIME


## Точка курсора: белая 2x2 в тёмном контуре 4x4 — читается на песке и на тени.
func _draw_cursor() -> void:
	var mouse_local: Vector2 = to_local(get_global_mouse_position())
	var outline: Color = Global.PAL["outline"]
	var outline_half: Vector2 = Vector2.ONE * DOT_OUTLINE_SIZE * 0.5
	var dot_half: Vector2 = Vector2.ONE * DOT_SIZE * 0.5

	draw_rect(Rect2(mouse_local - outline_half, Vector2.ONE * DOT_OUTLINE_SIZE), outline)
	draw_rect(Rect2(mouse_local - dot_half, Vector2.ONE * DOT_SIZE), CURSOR_COLOR)

	if not player.is_focusing:
		return
	var frame_half: Vector2 = Vector2.ONE * FOCUS_FRAME_SIZE * 0.5
	draw_rect(
		Rect2(mouse_local - frame_half, Vector2.ONE * FOCUS_FRAME_SIZE),
		CURSOR_COLOR,
		false,
		1.0
	)


## Перекрестие реального ствола: центр сидит там, где окажется пуля на дистанции мыши,
## риски разведены на текущий разброс, при упоре в стену — оранжевые.
## Возвращает центр перекрестия: в нём же рисуется хитмаркер.
func _draw_aim_marks() -> Vector2:
	var mouse_local: Vector2 = to_local(get_global_mouse_position())
	var dist: float = maxf(AIM_MIN_DISTANCE, mouse_local.length())
	var direction: Vector2 = Vector2.RIGHT.rotated(player.aim_angle)
	var real_pos: Vector2 = direction * dist
	var aim_color: Color = BLOCKED_COLOR if player.wall_blocked else AIM_COLOR

	# Пружина наведения ещё не довернула ствол: тонкая линия связывает курсор и реальный ствол.
	if mouse_local.distance_to(real_pos) > AIM_LEAD_GAP:
		draw_line(mouse_local, real_pos, AIM_LEAD_COLOR, AIM_LEAD_WIDTH)

	_draw_aim_dot(real_pos, aim_color)

	# Малый угол: тангенс разброса даёт боковое расхождение рисок на дистанции прицела.
	var spread_px: float = clampf(tan(player.current_spread) * dist, AIM_SPREAD_MIN_PX, AIM_SPREAD_MAX_PX)
	_draw_aim_tick(real_pos, Vector2.LEFT, spread_px, aim_color)
	_draw_aim_tick(real_pos, Vector2.RIGHT, spread_px, aim_color)
	_draw_aim_tick(real_pos, Vector2.UP, spread_px, aim_color)
	_draw_aim_tick(real_pos, Vector2.DOWN, spread_px, aim_color)
	return real_pos


## Центральная точка: цветной квадрат 4x4 в тёмном контуре 6x6 — видна на песке и на тени.
func _draw_aim_dot(center: Vector2, color: Color) -> void:
	var outline: Color = Global.PAL["outline"]
	var outline_half: Vector2 = Vector2.ONE * AIM_DOT_OUTLINE_SIZE * 0.5
	var dot_half: Vector2 = Vector2.ONE * AIM_DOT_SIZE * 0.5

	draw_rect(Rect2(center - outline_half, Vector2.ONE * AIM_DOT_OUTLINE_SIZE), outline)
	draw_rect(Rect2(center - dot_half, Vector2.ONE * AIM_DOT_SIZE), color)


## Одна риска: отрезок длиной AIM_TICK_LENGTH, отведённый от центра на spread_px.
func _draw_aim_tick(center: Vector2, axis: Vector2, spread_px: float, color: Color) -> void:
	var near: Vector2 = center + axis * spread_px
	draw_line(near, near + axis * AIM_TICK_LENGTH, color, AIM_TICK_WIDTH)


## Хитмаркер: диагональный крестик вокруг центра перекрестия с тёмной подложкой.
func _draw_hitmarker(center: Vector2) -> void:
	var color: Color = HITMARKER_FATAL_COLOR if _hitmarker_fatal else HITMARKER_COLOR
	var outline: Color = Global.PAL["outline"]
	var marker_scale: float = 1.35 if _hitmarker_fatal else 1.0
	var diagonals: Array[Vector2] = [
		Vector2(1.0, 1.0).normalized(),
		Vector2(1.0, -1.0).normalized(),
		Vector2(-1.0, 1.0).normalized(),
		Vector2(-1.0, -1.0).normalized(),
	]
	for axis in diagonals:
		var near: Vector2 = center + axis * HITMARKER_OFFSET * marker_scale
		var far: Vector2 = near + axis * HITMARKER_LENGTH * marker_scale
		draw_line(near, far, outline, HITMARKER_WIDTH + HITMARKER_OUTLINE)
		draw_line(near, far, color, HITMARKER_WIDTH)
