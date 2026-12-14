class_name BloodPuddle
extends Node2D
## BloodPuddle — лужа крови на полу салуна.
## Лужа живёт в группе "blood_puddles": утром невытертая кровь бьёт по атмосфере зала,
## а герой со шваброй в руках стирает её за CLEAN_DURATION секунд.

# ==================== КОНСТАНТЫ ====================
## Сколько секунд трения шваброй нужно, чтобы лужа исчезла полностью.
const CLEAN_DURATION: float = 1.25
## Боковых пятен ровно четыре: столько же случайных смещений и радиусов.
const SEED_COUNT: int = 4
## Разброс боковых пятен вокруг центра, px.
const SEED_OFFSET_RANGE: float = 8.0
## Радиус пятна как доля puddle_radius: край лужи рваный, а не идеально круглый.
const SEED_RADIUS_MIN: float = 0.45
const SEED_RADIUS_MAX: float = 0.85
## Предел роста лужи и шаг расширения от новой крови в то же место.
const MAX_RADIUS: float = 30.0
const EXPAND_STEP: float = 4.0
const EXPAND_CLEAN_RESET: float = 0.35
## Сжатие по вертикали: пол в top-down лежит под углом, лужа читается эллипсом.
const PUDDLE_SQUASH: float = 0.62
## Толщина тёмной окантовки пятна, px.
const RIM_WIDTH: float = 1.5
## Осевая линия пятна: дуга рисуется сегментами по кругу.
const RIM_SEGMENTS: int = 32
## Плотность крови на старте уборки: заливка и тёмная окантовка.
const FILL_ALPHA: float = 0.82
const RIM_ALPHA: float = 0.55

# ==================== СОСТОЯНИЕ ====================
## Сколько швабры уже втёрто в пол, секунды.
var clean_progress: float = 0.0
## Радиус лужи, px: его увеличивает кровь, попавшая в то же место.
var puddle_radius: float = 20.0
## Смещения боковых пятен: форма генерится один раз в _ready.
var _seed_offsets: Array[Vector2] = []
## Доли радиуса боковых пятен: капля растёт вместе с лужей и гаснет вместе с ней.
var _seed_scales: Array[float] = []
## Лужа уже вымыта: кровь списана из счёта дня, узел удалён.
var _cleaned: bool = false


func _ready() -> void:
	add_to_group(Global.BLOOD_PUDDLE_GROUP)
	z_index = 1
	_generate_seeds()
	Global.register_saloon_blood(1)


## Лужа тает по мере трения: прозрачность и окантовка уходят вместе с progress.
## Один множитель alpha гасит сразу контур, капли-пятна и окантовку, поэтому
## после уборки на полу не остаётся ни квадратов, ни отдельных капель.
func _draw() -> void:
	var alpha: float = get_clean_alpha()
	if alpha <= 0.0:
		return
	var blood_col: Color = Global.PAL["blood"][1]
	blood_col.a = FILL_ALPHA * alpha
	var rim_col: Color = Global.PAL["blood"][2]
	rim_col.a = RIM_ALPHA * alpha
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, PUDDLE_SQUASH))
	draw_circle(Vector2.ZERO, puddle_radius, blood_col)
	for index in range(_seed_offsets.size()):
		draw_circle(_seed_offsets[index], puddle_radius * _seed_scales[index], blood_col)
	draw_arc(Vector2.ZERO, puddle_radius, 0.0, TAU, RIM_SEGMENTS, rim_col, RIM_WIDTH, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ==================== ПУБЛИЧНЫЙ API ====================

## Новая кровь в ту же точку: пятно расползается, часть работы швабры смывается.
func expand_puddle() -> void:
	if _cleaned:
		return
	puddle_radius = minf(MAX_RADIUS, puddle_radius + EXPAND_STEP)
	clean_progress = maxf(0.0, clean_progress - EXPAND_CLEAN_RESET)
	queue_redraw()


## Трение шваброй. true — лужа вымыта, узел удалён и кровь списана из счёта дня.
func scrub_with_mop(amount: float) -> bool:
	# Повторное трение по уже вымытой луже ничего не списывает: счёт дня ровно на -1.
	if _cleaned:
		return true
	clean_progress = minf(CLEAN_DURATION, clean_progress + maxf(0.0, amount))
	if clean_progress < CLEAN_DURATION:
		queue_redraw()
		return false
	_finish_cleaning()
	return true


## Доля оставшейся крови 1..0: 1 — свежая лужа, 0 — пол чистый.
func get_clean_alpha() -> float:
	return clampf(1.0 - clean_progress / CLEAN_DURATION, 0.0, 1.0)

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Полная уборка: кровь списывается ровно один раз, узел уходит из дерева без остатка.
func _finish_cleaning() -> void:
	if _cleaned:
		return
	_cleaned = true
	clean_progress = CLEAN_DURATION
	Global.register_saloon_blood(-1)
	queue_free()


## Форма лужи: четыре пятна вокруг основного эллипса — кровь не выглядит ровным кругом.
func _generate_seeds() -> void:
	_seed_offsets.clear()
	_seed_scales.clear()
	for _index in range(SEED_COUNT):
		var offset: Vector2 = Vector2(
			randf_range(-SEED_OFFSET_RANGE, SEED_OFFSET_RANGE),
			randf_range(-SEED_OFFSET_RANGE, SEED_OFFSET_RANGE)
		)
		_seed_offsets.append(offset)
		_seed_scales.append(randf_range(SEED_RADIUS_MIN, SEED_RADIUS_MAX))
