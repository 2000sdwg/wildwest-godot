class_name AtmosphereController
extends Node
## AtmosphereController — время суток и воздух сцены: CanvasModulate красит полдень
## и ночь, WorldEnvironment включает 2D Glow, DustMotes рисует пыль в воздухе.
## Всё создаётся кодом, чтобы сцена оставалась компактной и правки жили в одном месте.

# ==================== КОНСТАНТЫ ====================
## Знойный полдень и глубокая ночь: ночью светятся лампы и фонарь в руке.
const DAY_COLOR: Color = Color(1.0, 0.96, 0.88, 1.0)
const NIGHT_COLOR: Color = Color(0.14, 0.17, 0.28, 1.0)
## Тёплый закатный оттенок вечера: закат читается мягче полудня, но светлее ночи.
const EVENING_COLOR: Color = Color(0.86, 0.56, 0.36, 1.0)
## Группа игровых часов: смена фазы суток приходит от TimeManager, а не по таймеру.
const TIME_MANAGER_GROUP: StringName = &"time_manager"
## Имена узлов: существующий узел находится по имени, отсутствующий создаётся.
const MODULATE_NAME: StringName = &"DayNightModulate"
const ENVIRONMENT_NAME: StringName = &"WorldEnvironment"
const DUST_NAME: StringName = &"DustMotes"
## Клавиша переключения дня и ночи и длительность перехода, сек.
const TOGGLE_KEY: Key = KEY_N
const TRANSITION_TIME: float = 0.6
## Прозрачность пыли днём и ночью и скорость подстройки.
const DUST_ALPHA_DAY: float = 0.35
const DUST_ALPHA_NIGHT: float = 0.12
const DUST_ALPHA_RATE: float = 3.0
## Глоу: аддитивный блендинг держит вспышки яркими, а тени остаются чистыми.
const GLOW_HDR_THRESHOLD: float = 0.88
const GLOW_INTENSITY: float = 0.65
const GLOW_BLOOM: float = 0.16
const ADJUSTMENT_CONTRAST: float = 1.06
const ADJUSTMENT_SATURATION: float = 1.08

# ==================== СОСТОЯНИЕ ====================
## Модулятор цвета всей сцены: единственный узел, который знает про ночь.
var _modulate: CanvasModulate = null
## Окружение с 2D Glow.
var _environment_node: WorldEnvironment = null
## Пыль в воздухе.
var _dust: DustMotes = null
## Текущая и целевая прозрачность пыли.
var _dust_alpha: float = DUST_ALPHA_DAY
var _dust_alpha_target: float = DUST_ALPHA_DAY
## Активный твин перехода день/ночь.
var _tween: Tween = null
## Игровые часы: их сигнал phase_changed перекрашивает сцену на закат и ночь.
var _time_manager: TimeManager = null


func _ready() -> void:
	_setup_modulate()
	_setup_environment()
	_setup_dust()
	_apply_time_of_day(bool(Global.is_night), false)
	_bind_time_manager()


func _process(delta: float) -> void:
	# Часы появляются в дереве своим чередом: пока ссылки нет, атмосфера ищет их снова.
	if _time_manager == null or not is_instance_valid(_time_manager):
		_bind_time_manager()
	if _dust == null:
		return
	_dust_alpha = lerpf(_dust_alpha, _dust_alpha_target, minf(1.0, delta * DUST_ALPHA_RATE))
	_dust.set_alpha(_dust_alpha)


func _unhandled_input(event: InputEvent) -> void:
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	var code: Key = key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
	if code != TOGGLE_KEY:
		return
	_apply_time_of_day(not Global.is_night, true)
	get_viewport().set_input_as_handled()

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Переключает полдень и ночь: цвет тянется твином, пыль гаснет следом.
func _apply_time_of_day(night: bool, animate: bool) -> void:
	var target: Color = NIGHT_COLOR if night else DAY_COLOR
	_apply_scene_color(target, night, animate)


## Красит сцену в целевой цвет фазы: вечер, ночь и день идут одним путём.
func _apply_scene_color(target: Color, night: bool, animate: bool) -> void:
	Global.is_night = night
	_dust_alpha_target = DUST_ALPHA_NIGHT if night else DUST_ALPHA_DAY
	if _modulate == null:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not animate:
		_modulate.color = target
		_dust_alpha = _dust_alpha_target
		return
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_modulate, "color", target, TRANSITION_TIME)


## Подписка на часы: фаза суток приходит сигналом, поэтому опроса времени нет.
func _bind_time_manager() -> void:
	if not is_inside_tree():
		return
	var candidate: TimeManager = get_tree().get_first_node_in_group(TIME_MANAGER_GROUP) as TimeManager
	if candidate == null or candidate == _time_manager:
		return
	if _time_manager != null and _time_manager.phase_changed.is_connected(_on_phase_changed):
		_time_manager.phase_changed.disconnect(_on_phase_changed)
	_time_manager = candidate
	if not _time_manager.phase_changed.is_connected(_on_phase_changed):
		_time_manager.phase_changed.connect(_on_phase_changed)
	_on_phase_changed(_time_manager.current_phase)


## Фаза суток сменилась: ночь и вечер тянутся твином, утро и день возвращают полдень.
func _on_phase_changed(phase_name: String) -> void:
	match phase_name:
		"NIGHT":
			_apply_scene_color(NIGHT_COLOR, true, true)
		"EVENING":
			_apply_scene_color(EVENING_COLOR, false, true)
		_:
			_apply_scene_color(DAY_COLOR, false, true)


## Цвет всей сцены: без модулятора ночь остаётся полднем, и лампы не читаются.
func _setup_modulate() -> void:
	_modulate = _find_in_scene(MODULATE_NAME) as CanvasModulate
	if _modulate != null:
		return
	_modulate = CanvasModulate.new()
	_modulate.name = MODULATE_NAME
	_modulate.color = DAY_COLOR
	add_child(_modulate)


## WorldEnvironment с BG_CANVAS: 2D Glow работает только поверх canvas-фона.
func _setup_environment() -> void:
	_environment_node = _find_in_scene(ENVIRONMENT_NAME) as WorldEnvironment
	if _environment_node == null:
		_environment_node = WorldEnvironment.new()
		_environment_node.name = ENVIRONMENT_NAME
		add_child(_environment_node)

	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	environment.glow_enabled = true
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	environment.glow_hdr_threshold = GLOW_HDR_THRESHOLD
	environment.glow_intensity = GLOW_INTENSITY
	environment.glow_bloom = GLOW_BLOOM
	environment.adjustment_enabled = true
	environment.adjustment_contrast = ADJUSTMENT_CONTRAST
	environment.adjustment_saturation = ADJUSTMENT_SATURATION
	_environment_node.environment = environment


## Пыль в воздухе: отдельный узел над миром, чтобы не мешать сортировке стен.
func _setup_dust() -> void:
	_dust = _find_in_scene(DUST_NAME) as DustMotes
	if _dust != null:
		return
	_dust = DustMotes.new()
	_dust.name = DUST_NAME
	_dust.z_index = 45
	add_child(_dust)


## Поиск узла по имени в текущей сцене: связь через дерево, без get_parent().
func _find_in_scene(node_name: StringName) -> Node:
	if not is_inside_tree():
		return null
	var root: Node = get_tree().current_scene
	if root == null:
		root = get_tree().root
	return root.find_child(String(node_name), true, false)

# ==================== ВНУТРЕННИЕ КЛАССЫ ====================

## Пылинки: 48 золотистых пикселя, которые медленно плывут вокруг активной камеры.
## Пул позиций обёрнут вокруг камеры, поэтому пыль есть всегда и не требует спавна.
class DustMotes:
	extends Node2D

	## Сколько пылинок в воздухе и их размер, px.
	const MOTE_COUNT: int = 48
	const MOTE_SIZE: float = 2.0
	## Область вокруг камеры, px: за её краем пылинка переезжает на другую сторону.
	const FIELD_SIZE: Vector2 = Vector2(1360.0, 800.0)
	## Цвет пыли и пределы скорости дрейфа, px/s.
	const MOTE_COLOR: Color = Color(0.96, 0.87, 0.62)
	const DRIFT_MIN: float = 6.0
	const DRIFT_MAX: float = 22.0

	## Мировые позиции и скорости дрейфа: packed-массивы дешевле Array[Vector2].
	var _positions: PackedVector2Array = PackedVector2Array()
	var _drifts: PackedVector2Array = PackedVector2Array()
	## Текущая прозрачность: днём видно, ночью почти растворяется.
	var _alpha: float = 0.35


	func _ready() -> void:
		z_index = 45
		var half: Vector2 = FIELD_SIZE * 0.5
		for _index in range(MOTE_COUNT):
			_positions.append(Vector2(randf_range(-half.x, half.x), randf_range(-half.y, half.y)))
			_drifts.append(Vector2(_random_drift(), _random_drift()))


	func _process(delta: float) -> void:
		var camera: Camera2D = get_viewport().get_camera_2d()
		var center: Vector2 = camera.global_position if camera != null else Vector2.ZERO
		var half: Vector2 = FIELD_SIZE * 0.5
		for index in range(_positions.size()):
			var mote_pos: Vector2 = _positions[index] + _drifts[index] * delta
			var local: Vector2 = mote_pos - center
			if local.x > half.x:
				mote_pos.x -= FIELD_SIZE.x
			elif local.x < -half.x:
				mote_pos.x += FIELD_SIZE.x
			if local.y > half.y:
				mote_pos.y -= FIELD_SIZE.y
			elif local.y < -half.y:
				mote_pos.y += FIELD_SIZE.y
			_positions[index] = mote_pos
		queue_redraw()


	func _draw() -> void:
		var color: Color = MOTE_COLOR
		color.a = _alpha
		var half: Vector2 = Vector2.ONE * MOTE_SIZE * 0.5
		for mote_pos in _positions:
			draw_rect(Rect2(to_local(mote_pos) - half, Vector2.ONE * MOTE_SIZE), color)


	## Прозрачность задаёт контроллер атмосферы: днём пыль видна, ночью почти нет.
	func set_alpha(value: float) -> void:
		_alpha = value


	## Дрейф по одной оси: направление случайное, скорость в диапазоне DRIFT_MIN..MAX.
	func _random_drift() -> float:
		var speed: float = randf_range(DRIFT_MIN, DRIFT_MAX)
		return speed if randf() < 0.5 else -speed
