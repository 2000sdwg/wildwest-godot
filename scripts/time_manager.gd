class_name TimeManager
extends Node
## TimeManager — игровые часы сцены: двигает Global.time_minutes, объявляет смену фаз
## суток и умеет ускоряться по [T] и перематывать сутки по [K]. Часы живут одним узлом,
## поэтому подписка на phase_changed не требует поиска по дереву.

# ==================== СИГНАЛЫ ====================
## Кадровое обновление часов: день, минуты от полуночи и текущая фаза.
signal clock_updated(day: int, minutes_of_day: int, phase_name: String)
## Фаза суток сменилась: атмосфера плавно перекрашивает сцену.
signal phase_changed(phase_name: String)

# ==================== КОНСТАНТЫ ====================
## Группа, по которой атмосфера, HUD и салун находят часы.
const GROUP_TIME_MANAGER: StringName = &"time_manager"
## Группа менеджера эффектов: всплывающий текст ускорения и нового дня.
const VFX_GROUP: StringName = &"vfx"
## Фаза уходит в сигнал и в HUD, поэтому имена — константы-строки.
const PHASE_MORNING: String = "MORNING"
const PHASE_DAY: String = "DAY"
const PHASE_EVENING: String = "EVENING"
const PHASE_NIGHT: String = "NIGHT"
## Границы фаз по часам: утро 06:00, день 12:00, вечер 18:00, ночь 22:00.
const HOUR_MORNING_START: int = 6
const HOUR_DAY_START: int = 12
const HOUR_EVENING_START: int = 18
const HOUR_NIGHT_START: int = 22
const MINUTES_PER_HOUR: int = 60
## Русские подписи фаз для HUD.
const PHASE_LABELS_RU: Dictionary = {
	PHASE_MORNING: "Утро",
	PHASE_DAY: "День",
	PHASE_EVENING: "Вечер",
	PHASE_NIGHT: "Ночь",
}
## Клавиши ускорения времени и перемотки суток.
const FAST_TIME_KEY: Key = KEY_T
const NEXT_DAY_KEY: Key = KEY_K
const FAST_TIME_TEXT: String = "ВРЕМЯ x%d"
const NEXT_DAY_TEXT: String = "ДЕНЬ %d"
## Смещение всплывающего текста от центра камеры, px: сообщение не лезет под HUD.
const FLOAT_TEXT_OFFSET: Vector2 = Vector2(0.0, -140.0)

# ==================== ЭКСПОРТ ====================
## Скорость часов: одна игровая минута примерно за 1.25 секунды реального времени.
@export var base_minutes_per_sec: float = 0.8
## Множитель ускорения хода времени по [T].
@export var fast_mult: float = 12.0

# ==================== СОСТОЯНИЕ ====================
## Ускорен ли ход времени.
var is_fast_time: bool = false
## Текущая фаза суток; сравнивается только с константами PHASE_*.
var current_phase: String = PHASE_DAY


func _ready() -> void:
	add_to_group(GROUP_TIME_MANAGER)
	current_phase = _phase_for_minutes(Global.time_minutes)
	clock_updated.emit(Global.day, int(Global.time_minutes), current_phase)


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var mult: float = fast_mult if is_fast_time else 1.0
	var added_minutes: float = base_minutes_per_sec * mult * delta
	Global.time_minutes += added_minutes
	# Салун зарабатывает фоном: выручка считается по прожитым минутам, а не по кадрам.
	Global.process_saloon_passive_minutes(added_minutes)
	# Сутки переваливают за полночь только здесь: время в Global всегда в 0..1440.
	while Global.time_minutes >= Global.MINUTES_PER_DAY:
		Global.time_minutes -= Global.MINUTES_PER_DAY
		Global.advance_day()
	var phase: String = _phase_for_minutes(Global.time_minutes)
	if phase != current_phase:
		current_phase = phase
		phase_changed.emit(current_phase)
	clock_updated.emit(Global.day, int(Global.time_minutes), current_phase)


func _unhandled_input(event: InputEvent) -> void:
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	var code: Key = key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
	if code == FAST_TIME_KEY:
		_toggle_fast_time()
		get_viewport().set_input_as_handled()
		return
	if code == NEXT_DAY_KEY:
		skip_to_next_day()
		get_viewport().set_input_as_handled()

# ==================== ПУБЛИЧНЫЙ API ====================

## Время в формате "ЧЧ:ММ" — HUD не пересчитывает минуты сам.
func get_formatted_time() -> String:
	var minutes: int = int(clampf(Global.time_minutes, 0.0, Global.MINUTES_PER_DAY - 1.0))
	var hour: int = floori(float(minutes) / float(MINUTES_PER_HOUR))
	var minute: int = minutes - hour * MINUTES_PER_HOUR
	return "%02d:%02d" % [hour, minute]


## Подпись фазы по-русски: "Утро", "День", "Вечер", "Ночь".
func get_phase_label_ru() -> String:
	return str(PHASE_LABELS_RU.get(current_phase, PHASE_LABELS_RU[PHASE_DAY]))


## Перематывает сутки: новый день начинается в 08:00, фаза объявляется сразу.
func skip_to_next_day() -> void:
	Global.advance_day()
	_apply_phase_for_current_time()
	_spawn_float_text(NEXT_DAY_TEXT % Global.day)

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Переключает ускорение и озвучивает множитель всплывающим текстом.
func _toggle_fast_time() -> void:
	is_fast_time = not is_fast_time
	var mult: int = int(fast_mult) if is_fast_time else 1
	_spawn_float_text(FAST_TIME_TEXT % mult)


## Объявляет фазу после скачка времени: иначе атмосфера ждала бы следующего кадра.
func _apply_phase_for_current_time() -> void:
	var phase: String = _phase_for_minutes(Global.time_minutes)
	if phase != current_phase:
		current_phase = phase
		phase_changed.emit(current_phase)
	clock_updated.emit(Global.day, int(Global.time_minutes), current_phase)


## Фаза по минутам от полуночи: единый источник правды и для часов, и для HUD.
func _phase_for_minutes(minutes: float) -> String:
	var total: int = int(clampf(minutes, 0.0, Global.MINUTES_PER_DAY - 1.0))
	var hour: int = floori(float(total) / float(MINUTES_PER_HOUR))
	if hour >= HOUR_NIGHT_START or hour < HOUR_MORNING_START:
		return PHASE_NIGHT
	if hour < HOUR_DAY_START:
		return PHASE_MORNING
	if hour < HOUR_EVENING_START:
		return PHASE_DAY
	return PHASE_EVENING


## Всплывающий текст над камерой: часы не имеют своей позиции в мире.
func _spawn_float_text(text: String) -> void:
	var vfx: VfxManager = get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager
	if vfx == null:
		return
	var anchor: Vector2 = FLOAT_TEXT_OFFSET
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera != null:
		anchor += camera.global_position
	vfx.spawn_float_text(anchor, text, Global.PAL["brass"][0])
