class_name VfxManager
extends Node2D
## VfxManager — единственная точка спавна искр, дыма, осколков и гильз.
## Частицы живут в общем пуле словарей: один узел и один _draw вместо сотен Node2D,
## поэтому очередь из шести выстрелов не роняет кадр.

# ==================== КОНСТАНТЫ ====================
## Группа, по которой стрельба, пули и цели находят менеджер эффектов.
const GROUP_VFX: StringName = &"vfx"
## Потолок живых частиц: при переполнении самая старая переиспользуется.
const MAX_PARTICLES: int = 260
## Искры выстрела — HDR-белый, чтобы глоу подхватывал вспышку.
const MUZZLE_SPARK_COLOR: Color = Color(1.4, 1.25, 0.75)
const SPARK_SPEED_MIN: float = 220.0
const SPARK_SPEED_MAX: float = 520.0
const SPARK_SPREAD: float = 0.5
## Пороховой дым: крупный, медленный и долгий.
const SMOKE_COLORS: Array[Color] = [
	Color(0.78, 0.76, 0.72, 0.55),
	Color(0.85, 0.82, 0.74, 0.5),
	Color(0.66, 0.64, 0.60, 0.45),
]
const SMOKE_SPEED_MIN: float = 30.0
const SMOKE_SPEED_MAX: float = 95.0
const SMOKE_SPREAD: float = 0.42
const SMOKE_GROW_MIN: float = 4.0
const SMOKE_GROW_MAX: float = 9.0
## HDR-искры камня и металла.
const IMPACT_SPARK_COLOR: Color = Color(1.5, 1.3, 0.7)
## Разброс осколков вокруг нормали попадания, радианы.
const IMPACT_SPREAD: float = 1.1
## Кровь: конус вдоль пули, вязкое торможение и тяжёлые капли.
const BLOOD_SPREAD: float = 0.42
const BLOOD_SPEED_MIN: float = 90.0
const BLOOD_SPEED_MAX: float = 260.0
const BLOOD_LIFE_MIN: float = 0.25
const BLOOD_LIFE_MAX: float = 0.55
const BLOOD_SIZE_MIN: float = 1.6
const BLOOD_SIZE_MAX: float = 3.4
const BLOOD_DRAG: float = 6.0
const BLOOD_GRAVITY: float = 140.0
const BLOOD_COUNT: int = 10
const BLOOD_FATAL_COUNT: int = 22
## Обратный брызг: кровь летит и в сторону стрелка, а не только по ходу пули.
const BLOOD_BACK_COUNT: int = 4
const BLOOD_BACK_SPREAD: float = 0.5
const BLOOD_BACK_SPEED: float = 130.0
## Всплывающий текст: потолок записей, время жизни, подъём и кегль.
const MAX_FLOAT_TEXTS: int = 24
const FLOAT_TEXT_LIFE: float = 0.85
const FLOAT_TEXT_RISE: float = -42.0
const FLOAT_TEXT_SIZE: int = 14
## Пыль из-под тряпки швабры: мелкие полупрозрачные пылинки, взлетающие вверх и в стороны.
const DUST_COUNT_MIN: int = 4
const DUST_COUNT_MAX: int = 5
const DUST_LIFE: float = 0.35
## Путь пылинки за время жизни, px: скорость считается как путь / DUST_LIFE.
const DUST_TRAVEL_MIN: float = 10.0
const DUST_TRAVEL_MAX: float = 22.0
const DUST_SIZE_MIN: float = 1.4
const DUST_SIZE_MAX: float = 2.4
const DUST_ALPHA: float = 0.55
## Лужи крови: радиус склейки соседних пятен, потолок луж на сцене и их размеры, px.
const BLOOD_MERGE_RADIUS: float = 24.0
const MAX_BLOOD_PUDDLES: int = 26
const BLOOD_RADIUS_FATAL: float = 24.0
const BLOOD_RADIUS_NORMAL: float = 17.0

# ==================== СПЕЦПАТРОНЫ ====================
## Пробитие брони: короткий пучок сталь-голубых искр вперёд по ходу пули.
const AP_PIERCE_COLOR: Color = Color(0.55, 0.92, 1.25)
const AP_PIERCE_SPREAD: float = 0.32
const AP_PIERCE_SPEED_MIN: float = 240.0
const AP_PIERCE_SPEED_MAX: float = 540.0
## Огненная вспышка зажигательной пули: HDR-оранжевый и жёлтый жар плюс тёмный дым.
const FIRE_PARTICLE_COLOR: Color = Color(1.4, 0.65, 0.2)
const FIRE_PARTICLE_HOT_COLOR: Color = Color(1.5, 1.1, 0.35)
const FIRE_SMOKE_COLORS: Array[Color] = [
	Color(0.22, 0.19, 0.17, 0.55),
	Color(0.17, 0.15, 0.13, 0.5),
	Color(0.31, 0.26, 0.22, 0.45),
]
const FIRE_PARTICLE_LIFE: float = 0.45
const FIRE_PARTICLE_DRAG: float = 5.0
## Тик горения: короткий рывок искр вверх над горящей целью.
const BURN_SPARK_COLOR: Color = Color(1.4, 0.6, 0.18)
const BURN_SPARK_HOT_COLOR: Color = Color(1.5, 1.05, 0.3)
## Слой горящего пятна: горит на полу под ногами персонажей, а не поверх них.
const FIRE_PATCH_Z_INDEX: int = 2

# ==================== ПЕРЕЧИСЛЕНИЯ ====================
## Тип частицы определяет только способ отрисовки: квадрат или клуб дыма.
enum ParticleKind {
	SPARK,
	SMOKE,
	SHARD,
	CHIP,
	DUST,
}

# ==================== СОСТОЯНИЕ ====================
## Переиспользуемый пул частиц: словари не создаются заново, пока есть свободные.
var _particles: Array[Dictionary] = []
## Всплывающие тексты урона и наград: узлы не создаются, всё живёт в этом же _draw.
var _float_texts: Array[Dictionary] = []


func _ready() -> void:
	add_to_group(GROUP_VFX)
	z_index = 40


func _process(delta: float) -> void:
	var particles_alive: bool = _update_particles(delta)
	var texts_alive: bool = _update_float_texts(delta)
	if particles_alive or texts_alive:
		queue_redraw()


func _draw() -> void:
	for particle in _particles:
		if not bool(particle.get("active", false)):
			continue
		var particle_pos: Vector2 = to_local(particle["pos"])
		var max_life: float = maxf(0.001, float(particle["max_life"]))
		var ratio: float = clampf(float(particle["life"]) / max_life, 0.0, 1.0)
		var color: Color = particle["color"]
		color.a = color.a * ratio
		var size: float = maxf(1.0, float(particle["size"]))
		var half: Vector2 = Vector2.ONE * size * 0.5
		if int(particle["kind"]) == int(ParticleKind.SMOKE):
			_draw_smoke_puff(particle_pos, half, color)
			continue
		draw_rect(Rect2(particle_pos - half, Vector2.ONE * size), color)
	_draw_float_texts()

# ==================== ПУБЛИЧНЫЙ API ====================

## Выстрел: яркие искры на срезе ствола и клубы порохового дыма.
## Walker дымит сильнее остальных — это читаемая разница между стволами.
func spawn_muzzle_vfx(pos: Vector2, angle: float, weapon_id: String) -> void:
	var spark_count: int = randi_range(6, 9)
	for _index in range(spark_count):
		var spark_dir: Vector2 = Vector2.RIGHT.rotated(angle + randf_range(-SPARK_SPREAD, SPARK_SPREAD))
		_spawn(
			ParticleKind.SPARK,
			pos,
			spark_dir * randf_range(SPARK_SPEED_MIN, SPARK_SPEED_MAX),
			randf_range(0.08, 0.15),
			randf_range(2.0, 3.0),
			MUZZLE_SPARK_COLOR,
			0.0,
			6.0,
			0.0
		)

	var smoke_count: int = randi_range(6, 12)
	if weapon_id == "walker":
		smoke_count += 4
	for _index in range(smoke_count):
		var drift: Vector2 = Vector2.RIGHT.rotated(angle + randf_range(-SMOKE_SPREAD, SMOKE_SPREAD))
		var puff: Color = SMOKE_COLORS[randi() % SMOKE_COLORS.size()]
		_spawn(
			ParticleKind.SMOKE,
			pos + drift * randf_range(2.0, 10.0),
			drift * randf_range(SMOKE_SPEED_MIN, SMOKE_SPEED_MAX),
			randf_range(0.6, 1.2),
			randf_range(3.0, 5.0),
			puff,
			randf_range(SMOKE_GROW_MIN, SMOKE_GROW_MAX),
			2.4,
			-8.0
		)


## Попадание: материал цели решает, что полетит из стены — осколки, щепки или искры.
func spawn_impact_vfx(pos: Vector2, normal: Vector2, mat_type: String) -> void:
	var base_angle: float = normal.angle()
	match mat_type:
		"glass":
			var glass: Array = Global.PAL["glass"]
			_burst(12, ParticleKind.SHARD, pos, base_angle, 3.0, 420.0, 0.16, 0.34, 1.0, 3.0, glass, 260.0, 3.5, 0.0)
		"wood":
			var wood: Array = Global.PAL["woodWarm"]
			_burst(9, ParticleKind.CHIP, pos, base_angle, 2.4, 300.0, 0.22, 0.46, 1.0, 2.5, wood, 340.0, 4.0, 0.0)
		"stone", "metal":
			var sparks: Array[Color] = [IMPACT_SPARK_COLOR, IMPACT_SPARK_COLOR.lightened(0.25)]
			_burst(10, ParticleKind.SPARK, pos, base_angle, 2.2, 460.0, 0.10, 0.22, 1.0, 2.5, sparks, 0.0, 8.0, 0.0)
		_:
			var dirt: Array = Global.PAL["dirt"]
			_burst(10, ParticleKind.DUST, pos, base_angle, 1.4, 180.0, 0.2, 0.45, 1.5, 3.5, dirt, 120.0, 3.0, 0.0)


## Гильза из ствола: своя физика полёта и тень на земле.
func spawn_shell(pos: Vector2, eject_angle: float) -> void:
	var casing: ShellCasing = ShellCasing.new()
	add_child(casing)
	casing.setup(pos, eject_angle)


## Кровь при попадании: конус капель вдоль пули и короткий брызг назад.
## Смертельное попадание бьёт вдвое-втрое щедрее — гибель видно без полосы HP.
func spawn_blood_vfx(pos: Vector2, dir: Vector2, is_fatal: bool) -> void:
	var blood: Array = Global.PAL["blood"]
	var base_angle: float = dir.angle()
	var count: int = BLOOD_FATAL_COUNT if is_fatal else BLOOD_COUNT
	for _index in range(count):
		var spray: Vector2 = Vector2.RIGHT.rotated(base_angle + randf_range(-BLOOD_SPREAD, BLOOD_SPREAD))
		_spawn(
			ParticleKind.SPARK,
			pos + spray * randf_range(2.0, 8.0),
			spray * randf_range(BLOOD_SPEED_MIN, BLOOD_SPEED_MAX),
			randf_range(BLOOD_LIFE_MIN, BLOOD_LIFE_MAX),
			randf_range(BLOOD_SIZE_MIN, BLOOD_SIZE_MAX),
			blood[randi() % blood.size()],
			0.0,
			BLOOD_DRAG,
			BLOOD_GRAVITY
		)
	for _index in range(BLOOD_BACK_COUNT):
		var back: Vector2 = Vector2.RIGHT.rotated(base_angle + PI + randf_range(-BLOOD_BACK_SPREAD, BLOOD_BACK_SPREAD))
		_spawn(
			ParticleKind.SPARK,
			pos,
			back * randf_range(BLOOD_SPEED_MIN, BLOOD_BACK_SPEED),
			randf_range(BLOOD_LIFE_MIN, BLOOD_LIFE_MAX),
			randf_range(BLOOD_SIZE_MIN, BLOOD_SIZE_MAX),
			blood[randi() % blood.size()],
			0.0,
			BLOOD_DRAG,
			BLOOD_GRAVITY
		)


## Всплывающий текст урона, наград и предупреждений. Узлы не создаются: запись в пул.
func spawn_float_text(pos: Vector2, text: String, color: Color) -> void:
	if text.is_empty():
		return
	if _float_texts.size() >= MAX_FLOAT_TEXTS:
		_float_texts.remove_at(0)
	_float_texts.append({
		"pos": pos,
		"vel_y": FLOAT_TEXT_RISE,
		"text": text,
		"color": color,
		"life": FLOAT_TEXT_LIFE,
		"max_life": FLOAT_TEXT_LIFE,
	})


## Пыль из-под тряпки швабры: 4-5 мелких пылинок взлетают вверх и расходятся в стороны.
func spawn_dust_puff(world_pos: Vector2) -> void:
	var pale: Array = Global.PAL["woodPale"]
	var dust_color: Color = pale[1]
	dust_color.a = DUST_ALPHA
	var count: int = randi_range(DUST_COUNT_MIN, DUST_COUNT_MAX)
	for _index in range(count):
		var drift: Vector2 = Vector2(randf_range(-1.0, 1.0), -randf_range(0.35, 1.0)).normalized()
		var travel: float = randf_range(DUST_TRAVEL_MIN, DUST_TRAVEL_MAX)
		_spawn(
			ParticleKind.DUST,
			world_pos,
			drift * (travel / DUST_LIFE),
			DUST_LIFE,
			randf_range(DUST_SIZE_MIN, DUST_SIZE_MAX),
			dust_color,
			0.0,
			0.0,
			0.0
		)


## Пробитие брони: короткий пучок сталь-голубых искр вперёд по ходу пули.
## Читаемое «сквозное» попадание — игрок видит, что AP прошёл цель насквозь.
func spawn_ap_pierce_vfx(pos: Vector2, dir: Vector2) -> void:
	var base_angle: float = dir.angle()
	var colors: Array[Color] = [AP_PIERCE_COLOR, AP_PIERCE_COLOR.lightened(0.2)]
	var count: int = randi_range(6, 8)
	for _index in range(count):
		var spark_dir: Vector2 = Vector2.RIGHT.rotated(
			base_angle + randf_range(-AP_PIERCE_SPREAD, AP_PIERCE_SPREAD)
		)
		_spawn(
			ParticleKind.SPARK,
			pos,
			spark_dir * randf_range(AP_PIERCE_SPEED_MIN, AP_PIERCE_SPEED_MAX),
			randf_range(0.10, 0.22),
			randf_range(1.4, 2.6),
			colors[randi() % colors.size()],
			0.0,
			8.0,
			0.0
		)


## Вспышка зажигательной пули: веер огня на radius px и тёмные клубы дыма поверх жара.
func spawn_fire_burst(pos: Vector2, radius: float) -> void:
	var fire_colors: Array[Color] = [FIRE_PARTICLE_COLOR, FIRE_PARTICLE_HOT_COLOR]
	var reach: float = maxf(1.0, radius)
	var count: int = randi_range(14, 18)
	for _index in range(count):
		var burst_dir: Vector2 = Vector2.RIGHT.rotated(randf_range(0.0, TAU))
		var travel: float = reach * randf_range(0.35, 1.0)
		_spawn(
			ParticleKind.SPARK,
			pos + burst_dir * randf_range(2.0, 10.0),
			burst_dir * (travel / FIRE_PARTICLE_LIFE),
			randf_range(FIRE_PARTICLE_LIFE * 0.6, FIRE_PARTICLE_LIFE),
			randf_range(2.0, 4.2),
			fire_colors[randi() % fire_colors.size()],
			0.0,
			FIRE_PARTICLE_DRAG,
			0.0
		)

	var smoke_count: int = randi_range(5, 7)
	for _index in range(smoke_count):
		var drift: Vector2 = Vector2.RIGHT.rotated(randf_range(0.0, TAU))
		var puff: Color = FIRE_SMOKE_COLORS[randi() % FIRE_SMOKE_COLORS.size()]
		_spawn(
			ParticleKind.SMOKE,
			pos + drift * randf_range(4.0, 18.0),
			drift * randf_range(12.0, 46.0) + Vector2(0.0, -26.0),
			randf_range(0.5, 1.0),
			randf_range(3.0, 5.0),
			puff,
			7.0,
			2.2,
			-10.0
		)


## Тик горения: 3-4 оранжевых язычка искр вверх и лёгкий дым над горящей целью.
## Кровь здесь не спавнится: горящий боец не должен заливать пол лужами.
func spawn_burn_tick_vfx(pos: Vector2) -> void:
	var fire_colors: Array[Color] = [BURN_SPARK_COLOR, BURN_SPARK_HOT_COLOR]
	var count: int = randi_range(3, 4)
	for _index in range(count):
		var rise: Vector2 = Vector2(
			randf_range(-0.5, 0.5),
			-randf_range(0.7, 1.0)
		).normalized()
		_spawn(
			ParticleKind.SPARK,
			pos + Vector2(randf_range(-5.0, 5.0), randf_range(-8.0, 0.0)),
			rise * randf_range(30.0, 70.0),
			randf_range(0.22, 0.42),
			randf_range(1.6, 2.6),
			fire_colors[randi() % fire_colors.size()],
			0.0,
			3.0,
			-30.0
		)

	for _index in range(2):
		var puff: Color = FIRE_SMOKE_COLORS[randi() % FIRE_SMOKE_COLORS.size()]
		_spawn(
			ParticleKind.SMOKE,
			pos + Vector2(randf_range(-4.0, 4.0), -12.0),
			Vector2(randf_range(-14.0, 14.0), -34.0),
			randf_range(0.35, 0.6),
			randf_range(2.0, 3.2),
			puff,
			5.0,
			1.6,
			-12.0
		)


## Горящее пятно на земле: спавнит FirePatch и отдаёт его в текущую сцену отложенно,
## потому что взрыв приходит из физического шага попадания пули.
func spawn_fire_patch(world_pos: Vector2, radius: float = 52.0, duration: float = 3.5) -> void:
	if not is_inside_tree():
		return
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var patch: FirePatch = FirePatch.new()
	patch.position = world_pos
	patch.patch_radius = maxf(8.0, radius)
	patch.patch_duration = maxf(0.5, duration)
	# z_index 2 — пятно горит на полу под ногами персонажей, а не поверх них.
	patch.z_index = FIRE_PATCH_Z_INDEX
	scene.call_deferred("add_child", patch)


## Кровь на полу: лужа появляется только в зале салуна и склеивается с близкой соседкой.
## Потолок луж держит пол читаемым: десяток перестрелок не заливает зал сплошным красным.
func spawn_blood_puddle(world_pos: Vector2, is_lethal: bool = false) -> void:
	if not is_inside_tree():
		return
	if not Global.is_inside_saloon_interior(world_pos, get_tree().current_scene):
		return
	var puddles: Array[Node] = get_tree().get_nodes_in_group(Global.BLOOD_PUDDLE_GROUP)
	for entry in puddles:
		var node_ref: Variant = entry
		if not is_instance_valid(node_ref):
			continue
		var existing: Node2D = node_ref as Node2D
		if existing == null:
			continue
		if existing.global_position.distance_to(world_pos) > BLOOD_MERGE_RADIUS:
			continue
		if existing.has_method("expand_puddle"):
			existing.call("expand_puddle")
		return
	if puddles.size() >= MAX_BLOOD_PUDDLES:
		return
	var puddle: BloodPuddle = BloodPuddle.new()
	puddle.global_position = world_pos
	puddle.puddle_radius = BLOOD_RADIUS_FATAL if is_lethal else BLOOD_RADIUS_NORMAL
	# Узел добавляется отложенно: кровь спавнится из физического шага попадания.
	get_tree().current_scene.call_deferred("add_child", puddle)

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Движение пула частиц: гравитация, торможение и рост клуба дыма.
func _update_particles(delta: float) -> bool:
	var alive: bool = false
	for particle in _particles:
		if not bool(particle.get("active", false)):
			continue
		alive = true
		var life: float = float(particle["life"]) - delta
		if life <= 0.0:
			particle["active"] = false
			continue
		particle["life"] = life

		var velocity: Vector2 = particle["vel"]
		velocity.y += float(particle["gravity"]) * delta
		velocity = velocity.lerp(Vector2.ZERO, clampf(float(particle["drag"]) * delta, 0.0, 1.0))
		particle["vel"] = velocity

		var particle_pos: Vector2 = particle["pos"]
		particle["pos"] = particle_pos + velocity * delta
		particle["size"] = float(particle["size"]) + float(particle["grow"]) * delta
	return alive


## Подъём и затухание всплывающих текстов: истёкшие записи уходят из пула.
func _update_float_texts(delta: float) -> bool:
	var alive: bool = false
	for index in range(_float_texts.size() - 1, -1, -1):
		var entry: Dictionary = _float_texts[index]
		var life: float = float(entry["life"]) - delta
		if life <= 0.0:
			_float_texts.remove_at(index)
			continue
		alive = true
		entry["life"] = life
		var entry_pos: Vector2 = entry["pos"]
		entry["pos"] = entry_pos + Vector2(0.0, float(entry["vel_y"]) * delta)
	return alive


## Текст с чёрной подложкой: читается и на песке, и на тёмном полу салуна.
func _draw_float_texts() -> void:
	if _float_texts.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	for entry in _float_texts:
		var max_life: float = maxf(0.001, float(entry["max_life"]))
		var ratio: float = clampf(float(entry["life"]) / max_life, 0.0, 1.0)
		var color: Color = entry["color"]
		color.a = clampf(color.a, 0.0, 1.0) * ratio
		var ft_text: String = str(entry["text"])
		var world_pos: Vector2 = entry["pos"]
		# Центрирование ручное: draw_string с width = -1 не центрует сам.
		var text_width: float = font.get_string_size(
			ft_text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			FLOAT_TEXT_SIZE
		).x
		var ft_pos: Vector2 = to_local(world_pos) - Vector2(text_width * 0.5, 0.0)
		var shadow: Color = Color(0.0, 0.0, 0.0, color.a * 0.8)
		draw_string(
			font,
			ft_pos + Vector2(1.0, 1.0),
			ft_text,
			HORIZONTAL_ALIGNMENT_CENTER,
			-1,
			FLOAT_TEXT_SIZE,
			shadow
		)
		draw_string(
			font,
			ft_pos,
			ft_text,
			HORIZONTAL_ALIGNMENT_CENTER,
			-1,
			FLOAT_TEXT_SIZE,
			color
		)

## Один залп частиц: скорости, жизни и цвета берутся из переданных диапазонов.
func _burst(
	count: int,
	kind: ParticleKind,
	pos: Vector2,
	base_angle: float,
	speed_min: float,
	speed_max: float,
	life_min: float,
	life_max: float,
	size_min: float,
	size_max: float,
	colors: Array,
	gravity: float,
	drag: float,
	grow: float
) -> void:
	for _index in range(count):
		var dir: Vector2 = Vector2.RIGHT.rotated(base_angle + randf_range(-IMPACT_SPREAD, IMPACT_SPREAD))
		_spawn(
			kind,
			pos,
			dir * randf_range(speed_min, speed_max),
			randf_range(life_min, life_max),
			randf_range(size_min, size_max),
			colors[randi() % colors.size()],
			grow,
			drag,
			gravity
		)


## Занимает слот пула и заполняет его полями частицы.
func _spawn(
	kind: ParticleKind,
	pos: Vector2,
	velocity: Vector2,
	life: float,
	size: float,
	color: Color,
	grow: float,
	drag: float,
	gravity: float
) -> void:
	var particle: Dictionary = _acquire()
	particle["active"] = true
	particle["kind"] = int(kind)
	particle["pos"] = pos
	particle["vel"] = velocity
	particle["life"] = life
	particle["max_life"] = life
	particle["size"] = size
	particle["color"] = color
	particle["grow"] = grow
	particle["drag"] = drag
	particle["gravity"] = gravity


## Свободный слот пула. Словарь — ссылочный тип, поэтому запись сразу живёт в пуле.
func _acquire() -> Dictionary:
	for particle in _particles:
		if not bool(particle.get("active", false)):
			return particle
	if _particles.size() >= MAX_PARTICLES:
		return _particles[0]
	var particle: Dictionary = {}
	_particles.append(particle)
	return particle


## Клуб дыма: квадрат с двумя перекладинами — без шейдеров читается как мягкое пятно.
func _draw_smoke_puff(center: Vector2, half: Vector2, color: Color) -> void:
	var size: float = half.x * 2.0
	draw_rect(Rect2(center - half, Vector2.ONE * size), color)
	var arm: float = maxf(1.0, size * 0.4)
	var arm_color: Color = color
	arm_color.a *= 0.7
	draw_rect(
		Rect2(center + Vector2(-arm * 0.5, -half.y - arm), Vector2(arm, size + arm * 2.0)),
		arm_color
	)
	draw_rect(
		Rect2(center + Vector2(-half.x - arm, -arm * 0.5), Vector2(size + arm * 2.0, arm)),
		arm_color
	)

# ==================== ГОРЯЩЕЕ ПЯТНО ====================

## FirePatch — лужа огня на полу: тёмная обугленная подложка и пульсирующие язычки
## пламени. Живёт на низком z_index, поэтому горит под ногами персонажей; каждые
## 0.7 сек обжигает бандитов и героя в своём радиусе и гаснет сам.
class FirePatch:
	extends Node2D

	## Урон одного ожога и период между ожогами, сек.
	const TICK_DAMAGE: int = 6
	const TICK_INTERVAL: float = 0.7
	## Последние секунды жизни пятно плавно гаснет.
	const FADE_TIME: float = 0.7
	## Редкие искры и дым пятно кидает через этот интервал, сек.
	const VFX_INTERVAL: float = 0.55
	## Геометрия пламени: число язычков, высота, ширина и шаг между ними, px.
	const FLAME_COUNT: int = 6
	const FLAME_HEIGHT_MIN: float = 10.0
	const FLAME_HEIGHT_MAX: float = 22.0
	const FLAME_WIDTH: float = 5.0
	const FLAME_STEP: float = 9.0
	## Обугленная подложка: сжатие эллипса и цвета обгоревшего пола.
	const SCORCH_SQUASH: float = 0.62
	const SCORCH_COLOR: Color = Color(0.12, 0.1, 0.09, 0.5)
	const SCORCH_CORE_COLOR: Color = Color(0.26, 0.16, 0.11, 0.42)
	## Язычки: от плотного оранжевого к яркому жёлтому.
	const FLAME_COLORS: Array[Color] = [
		Color(1.02, 0.42, 0.12, 0.9),
		Color(1.08, 0.66, 0.2, 0.88),
		Color(1.2, 0.9, 0.42, 0.85),
	]
	## Группы, которые обжигает огонь: мирные NPC сюда не входят вовсе.
	const BANDIT_GROUP: StringName = &"bandits"
	const PLAYER_GROUP: StringName = &"player"
	const VFX_GROUP: StringName = &"vfx"

	## Радиус ожога и полное время жизни пятна, сек. Заполняет VfxManager.
	var patch_radius: float = 52.0
	var patch_duration: float = 3.5

	## Остаток жизни пятна, сек.
	var _life_left: float = 3.5
	## Внутренние часы анимации пламени.
	var _time: float = 0.0
	## Остаток до следующего ожога и до следующей порции искр, сек.
	var _tick_timer: float = TICK_INTERVAL
	var _vfx_timer: float = VFX_INTERVAL


	func _ready() -> void:
		_life_left = maxf(0.2, patch_duration)
		_tick_timer = TICK_INTERVAL
		_vfx_timer = VFX_INTERVAL


	func _process(delta: float) -> void:
		_time += delta
		_life_left -= delta
		if _life_left <= 0.0:
			queue_free()
			return
		_tick_timer -= delta
		if _tick_timer <= 0.0:
			_tick_timer += TICK_INTERVAL
			_burn_actors()
		_vfx_timer -= delta
		if _vfx_timer <= 0.0:
			_vfx_timer = VFX_INTERVAL
			_spawn_flame_vfx()
		queue_redraw()


	## Обугленное пятно на полу под язычками пламени.
	func _draw() -> void:
		var fade: float = _fade()
		_draw_scorch(fade)
		_draw_flames(fade)


	## Прозрачность пятна: в последние FADE_TIME секунд огонь медленно умирает.
	func _fade() -> float:
		if _life_left >= FADE_TIME:
			return 1.0
		return clampf(_life_left / FADE_TIME, 0.0, 1.0)


	## Подложка: два вложенных эллипса обгоревшего пола.
	func _draw_scorch(fade: float) -> void:
		var base: Color = SCORCH_COLOR
		base.a = SCORCH_COLOR.a * fade
		var core: Color = SCORCH_CORE_COLOR
		core.a = SCORCH_CORE_COLOR.a * fade
		draw_set_transform(Vector2(0.0, 4.0), 0.0, Vector2(1.0, SCORCH_SQUASH))
		draw_circle(Vector2.ZERO, patch_radius, base)
		draw_circle(Vector2.ZERO, patch_radius * 0.62, core)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


	## Язычки пламени: каждый качается и дышит по своей фазе — огонь живой.
	func _draw_flames(fade: float) -> void:
		var hot: Color = FLAME_COLORS[FLAME_COLORS.size() - 1]
		for index in range(FLAME_COUNT):
			var phase: float = _time * 8.4 + float(index) * 1.9
			var sway: float = sin(phase) * 0.5
			var lift: float = clampf(0.72 + 0.28 * sin(phase * 1.6 + 1.1), 0.0, 1.0)
			var base_x: float = (float(index) - float(FLAME_COUNT - 1) * 0.5) * FLAME_STEP
			var height: float = lerpf(FLAME_HEIGHT_MIN, FLAME_HEIGHT_MAX, lift)
			var half_width: float = FLAME_WIDTH * 0.5 * (0.85 + sway * 0.3)
			var color: Color = FLAME_COLORS[index % FLAME_COLORS.size()]
			color.a = color.a * fade
			draw_colored_polygon(
				PackedVector2Array([
					Vector2(base_x - half_width, 0.0),
					Vector2(base_x + half_width, 0.0),
					Vector2(base_x + sway * 6.0, -height),
				]),
				color
			)
			# Горячее ядро ниже и уже: пламя читается объёмным даже на песке.
			var core_color: Color = hot
			core_color.a = hot.a * fade * 0.8
			draw_colored_polygon(
				PackedVector2Array([
					Vector2(base_x - half_width * 0.5, 0.0),
					Vector2(base_x + half_width * 0.5, 0.0),
					Vector2(base_x + sway * 3.0, -height * 0.55),
				]),
				core_color
			)


	## Ожог: только бандиты и герой. Мирные гости и поставщик огнём не страдают.
	func _burn_actors() -> void:
		if not is_inside_tree():
			return
		var reach: float = patch_radius
		for entry in get_tree().get_nodes_in_group(BANDIT_GROUP):
			var bandit_ref: Variant = entry
			if not is_instance_valid(bandit_ref):
				continue
			var bandit: Bandit = bandit_ref as Bandit
			if bandit == null or bandit.state == Bandit.State.DEAD:
				continue
			if bandit.global_position.distance_to(global_position) > reach:
				continue
			bandit.apply_fire_damage(TICK_DAMAGE)
		for entry in get_tree().get_nodes_in_group(PLAYER_GROUP):
			var player_ref: Variant = entry
			if not is_instance_valid(player_ref):
				continue
			var player: Player = player_ref as Player
			if player == null or player.is_dead or player.is_rolling:
				continue
			if player.global_position.distance_to(global_position) > reach:
				continue
			player.apply_fire_damage(TICK_DAMAGE)


	## Редкие искры и дым: пятно напоминает о себе и между ожогами.
	func _spawn_flame_vfx() -> void:
		if not is_inside_tree():
			return
		var vfx: VfxManager = get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager
		if vfx == null:
			return
		vfx.spawn_burn_tick_vfx(global_position)
