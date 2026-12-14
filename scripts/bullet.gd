class_name Bullet
extends Area2D
## Bullet — пуля, летящая по прямой линии (перенос пуль из sim.js на физику Godot).
## Скорость, урон и пробитие задаёт стрелок перед добавлением в дерево сцены.

# ==================== КОНСТАНТЫ ====================
## Время жизни пули, сек — страховка от бесконечного полёта по пустому миру.
const LIFETIME: float = 1.5
## Длина и толщина трассера-хвоста, px.
const TRACER_LENGTH: float = 24.0
const TRACER_WIDTH: float = 2.0
## Цвет трассера: светлая латунь (#f2da91), контрастна и песку, и тени.
const TRACER_COLOR: Color = Color(0.9490196, 0.8549020, 0.5686275)
## Слои 1 + 3 + 4 + 5: высокие стены, стреляемые пропсы, герой и бандиты.
## Низкие укрытия (слой 2) в маску не входят — пули летят над их кромкой.
const HIT_MASK: int = 29
## Сама пуля никому не мешает: её ловят лучами, а не пересечением тел.
const LAYER_NONE: int = 0
## Группы менеджера эффектов, прицела и героя: связь через группы, без путей к узлам.
const VFX_GROUP: StringName = &"vfx"
const CROSSHAIR_GROUP: StringName = &"crosshair"
const PLAYER_GROUP: StringName = &"player"
const DEFAULT_MATERIAL: String = "wood"
## Пробитие ящика стоит 40% энергии пули, но не ниже этого порога урона.
const COVER_DAMAGE_SCALE: float = 0.6
const COVER_MIN_DAMAGE: int = 6
## Отступ эффекта попадания в укрытие от его кромки, px.
const COVER_IMPACT_BACKSTEP: float = 8.0

# ==================== СПЕЦПАТРОНЫ ====================
## Трассер бронебойной пули: яркая сталь-голубая струна, длиннее и толще латунной.
const AP_TRACER_COLOR: Color = Color(0.45, 0.86, 1.0)
const AP_TRACER_WIDTH: float = 2.5
const AP_TRACER_LENGTH: float = 30.0
## Сколько преград бронебойная пуля проходит насквозь и сколько урона теряет за каждую.
const AP_MAX_PIERCE: int = 3
const AP_DAMAGE_RETAIN: float = 0.85
const AP_MIN_DAMAGE: int = 8
## Сколько целей бронебойная пуля способна разобрать за один кадр: после пробития
## отрезок пути продлевается, иначе второй враг проскакивает мимо ствола.
const PIERCE_STEPS: int = 4
const PIERCE_STEP_OFFSET: float = 2.0
## Трассер зажигательной пули: огненно-оранжевый хвост с ярким жёлтым кончиком.
const FIRE_TRACER_COLOR: Color = Color(1.0, 0.42, 0.14)
const FIRE_TRACER_WIDTH: float = 2.6
const FIRE_TRACER_LENGTH: float = 26.0
const FIRE_TRACER_TIP_COLOR: Color = Color(1.7, 1.35, 0.45)
const FIRE_TRACER_TIP_RADIUS: float = 2.4
## Вспышка зажигательной пули: радиус ожога, урон рядом, урон по мебели и по стеклу.
const FIRE_SPLASH_RADIUS: float = 75.0
const FIRE_SPLASH_DAMAGE: int = 12
const FIRE_COVER_DAMAGE: int = 95
const FIRE_GLASS_DAMAGE: int = 25
## Поджог: длительность горения и урон одного тика.
const FIRE_BURN_DURATION: float = 3.0
const FIRE_BURN_TICK_DAMAGE: int = 8
## Горящее пятно на полу: радиус и время жизни.
const FIRE_PATCH_RADIUS: float = 52.0
const FIRE_PATCH_DURATION: float = 3.5
## Огонь в зале бьёт по атмосфере салуна и поднимает панику у гостей.
const FIRE_SALOON_ATMO_PENALTY: int = -4
const SALOON_ALERT_RADIUS: float = 440.0
## Тряска камеры героя, которому досталось огнём в упор, px.
const FIRE_PLAYER_SHAKE: float = 5.5
## Текст штрафа атмосферы над очагом и его отступ, px.
const FIRE_TEXT: String = "-4 Атмосфера (Огонь!)"
const FIRE_TEXT_COLOR: Color = Color(1.0, 0.45, 0.15)
const FIRE_TEXT_OFFSET: Vector2 = Vector2(0.0, -28.0)
## Группы целей огня: бандиты, стекло, деревянная мебель и мирные гости.
const BANDIT_GROUP: StringName = &"bandits"
const SHOOTABLE_PROP_GROUP: StringName = &"shootable_props"
const LOW_COVER_GROUP: StringName = &"low_cover"
const SALOON_NPC_GROUP: StringName = &"saloon_npcs"

# ==================== ДАННЫЕ ВЫСТРЕЛА ====================
## Направление полёта (единичный вектор).
var direction: Vector2 = Vector2.RIGHT
## Скорость пули, px/s.
var speed: float = 1900.0
## Урон при попадании.
var damage: int = 10
## Кто выстрелил — по нему пуля никогда не попадает.
var shooter: Node2D = null
## Тело-укрытие, которое пуля не должна задевать: герой стреляет поверх кромки.
var ignore_body: CollisionObject2D = null
## Точка выстрела: от неё считается геометрия защиты укрытием у цели.
var origin_pos: Vector2 = Vector2.ZERO
## Сколько укрытий пуля ещё способна прошить насквозь: калибр решает.
var penetration: int = 0
## Тип патрона, которым выстрелили: обычный, бронебойный или зажигательный.
## Выставляет WeaponController перед add_child — от него зависит вся баллистика.
var ammo_kind: String = Global.AMMO_KIND_STANDARD

# ==================== СЛУЖЕБНОЕ ====================
## Сколько секунд пуля ещё проживёт.
var _life_left: float = LIFETIME
## Пуля уже нашла цель: повторные сигналы Area2D не должны нанести второй урон за кадр.
var _consumed: bool = false
## Уже прошитые насквозь укрытия: второй раз одна и та же доска урон не платит.
var _penetrated_ids: Array[int] = []
## Тела, которые пуля игнорирует физически (стрелок, своя кромка, перекатившийся боец).
var _ignored_rids: Array[RID] = []
## Сколько преград и целей бронебойная пуля ещё пройдёт насквозь.
var _ap_pierce_left: int = 0
## Зажигательная пуля уже сработала: вспышка и поджог не повторяются.
var _detonated: bool = false


func _ready() -> void:
	_life_left = LIFETIME
	rotation = direction.angle()
	collision_layer = LAYER_NONE
	collision_mask = HIT_MASK
	# Пуля, добавленная до установки позиции, берёт точку спавна за точку выстрела.
	if origin_pos == Vector2.ZERO:
		origin_pos = global_position
	var shooter_body: CollisionObject2D = shooter as CollisionObject2D
	if shooter_body != null:
		_ignored_rids.append(shooter_body.get_rid())
	if ignore_body != null:
		_ignored_rids.append(ignore_body.get_rid())
	# Бронебойный сердечник начинает с полным запасом пробитий.
	if ammo_kind == Global.AMMO_KIND_AP:
		_ap_pierce_left = AP_MAX_PIERCE
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	if _consumed:
		return
	var travel: Vector2 = direction * speed * delta
	var travel_length: float = travel.length()
	# Луч по всему пути за кадр: на 1900 px/s пуля за один шаг физики проходит больше
	# собственного диаметра и без трассировки проскакивает тонкие стены насквозь.
	# После пробития отрезок продлевается от точки попадания: бронебойная пуля собирает
	# вторую и третью цель в том же кадре, а не пролетает мимо на полной скорости.
	var seg_from: Vector2 = global_position
	var seg_end: Vector2 = seg_from + travel
	for _step in range(PIERCE_STEPS):
		var hit: Dictionary = _sweep(seg_from, seg_end)
		if hit.is_empty():
			break
		var hit_point: Vector2 = hit.get("position", seg_from)
		var hit_normal: Vector2 = hit.get("normal", -direction)
		var target: Node = hit.get("collider") as Node
		if _resolve_hit(target, hit_point, hit_normal):
			global_position = hit_point
			_consumed = true
			queue_free()
			return
		# Пуля прошла сквозь цель (пробитие) или мимо переката: остаток пути добираем.
		seg_from = hit_point + direction * PIERCE_STEP_OFFSET
		if seg_from.distance_to(global_position) >= travel_length:
			break

	global_position += travel
	_life_left -= delta
	if _life_left <= 0.0:
		queue_free()


## Трассер: у каждого типа патрона свой цвет, длина и толщина — видно, чем стреляли.
func _draw() -> void:
	if ammo_kind == Global.AMMO_KIND_AP:
		draw_line(Vector2.ZERO, Vector2.LEFT * AP_TRACER_LENGTH, AP_TRACER_COLOR, AP_TRACER_WIDTH)
		return
	if ammo_kind == Global.AMMO_KIND_INCENDIARY:
		draw_line(Vector2.ZERO, Vector2.LEFT * FIRE_TRACER_LENGTH, FIRE_TRACER_COLOR, FIRE_TRACER_WIDTH)
		# Яркий кончик: зажигательный трассер читается и в спину огня, и на песке.
		draw_circle(Vector2.ZERO, FIRE_TRACER_TIP_RADIUS, FIRE_TRACER_TIP_COLOR)
		return
	draw_line(Vector2.ZERO, Vector2.LEFT * TRACER_LENGTH, TRACER_COLOR, TRACER_WIDTH)

# ==================== ОБРАБОТКА ПОПАДАНИЙ ====================

func _on_body_entered(body: Node2D) -> void:
	if _consumed:
		return
	if _is_ignored_object(body as CollisionObject2D):
		return
	if not _resolve_hit(body, global_position, -direction):
		return
	_consumed = true
	queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _consumed:
		return
	if _is_ignored_object(area as CollisionObject2D):
		return
	if not _resolve_hit(area, global_position, -direction):
		return
	_consumed = true
	queue_free()

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Единая обработка попадания. true — пуля останавливается и удаляется, false — летит дальше.
func _resolve_hit(target: Node, hit_pos: Vector2, hit_normal: Vector2) -> bool:
	if target == null or target == shooter or target == ignore_body:
		return false

	# Перекат делает бойца неуязвимым: пуля проходит мимо и больше его не ищет.
	var rolling: Variant = target.get("is_rolling")
	if rolling != null and bool(rolling):
		_ignore_collision_object(target)
		return false

	# Защита укрытием: цель сама знает, накрывает ли её ящик от этой точки выстрела.
	if target.has_method("get_protecting_cover"):
		var cover: DestructibleCover = target.call("get_protecting_cover", origin_pos) as DestructibleCover
		if cover != null and not _penetrated_ids.has(cover.get_instance_id()):
			if _resolve_cover_hit(cover, hit_pos):
				return true

	if target.has_method("take_damage"):
		target.call("take_damage", damage, direction)
		if shooter != null and shooter.is_in_group(PLAYER_GROUP) and target != shooter:
			_trigger_hitmarker()
		# Бронебойный сердечник проходит цель насквозь и летит к следующей.
		if ammo_kind == Global.AMMO_KIND_AP and _ap_pierce_left > 0:
			_ap_pierce_left -= 1
			damage = maxi(AP_MIN_DAMAGE, int(round(float(damage) * AP_DAMAGE_RETAIN)))
			_ignore_collision_object(target)
			_spawn_ap_pierce(hit_pos)
			return false
		if ammo_kind == Global.AMMO_KIND_INCENDIARY:
			_detonate_incendiary(hit_pos, target)
		return true

	# Высокая стена: эффект по материалу, урона нет; бронебойную останавливает всегда.
	var mat_type: String = str(target.get_meta("material", DEFAULT_MATERIAL))
	_spawn_impact(hit_pos, hit_normal, mat_type)
	if ammo_kind == Global.AMMO_KIND_INCENDIARY:
		_detonate_incendiary(hit_pos, null)
	return true


## Укрытие на пути пули. true — пуля остановлена, false — прошла сквозь и летит к цели.
func _resolve_cover_hit(cover: DestructibleCover, hit_pos: Vector2) -> bool:
	var was_already_breached: bool = cover.is_breached
	cover.take_damage(damage, direction)
	if ammo_kind == Global.AMMO_KIND_AP:
		# Бронебойный пробивает даже целую доску: искры видны, урон уходит дальше.
		_spawn_ap_pierce(hit_pos)
		if _ap_pierce_left <= 0:
			return true
		_ap_pierce_left -= 1
		_penetrated_ids.append(cover.get_instance_id())
		damage = maxi(AP_MIN_DAMAGE, int(round(float(damage) * AP_DAMAGE_RETAIN)))
		return false

	_spawn_impact(
		hit_pos - direction * COVER_IMPACT_BACKSTEP,
		-direction,
		cover.material_type
	)
	if was_already_breached and penetration > 0:
		# Пробитый ящик пробивной калибр прошивает насквозь, теряя 40% урона.
		penetration -= 1
		_penetrated_ids.append(cover.get_instance_id())
		damage = maxi(COVER_MIN_DAMAGE, int(round(float(damage) * COVER_DAMAGE_SCALE)))
		return false
	# Целый ящик (или слабый калибр с penetration == 0) гасит пулю целиком.
	if ammo_kind == Global.AMMO_KIND_INCENDIARY:
		_detonate_incendiary(hit_pos, null)
	return true


## Луч по всему пути пули за кадр. Игнорируемые тела из проверки исключены.
func _sweep(from: Vector2, to: Vector2) -> Dictionary:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to)
	query.exclude = _ignored_rids
	query.collide_with_areas = false
	query.collision_mask = HIT_MASK
	return get_world_2d().direct_space_state.intersect_ray(query)


## Тело уже отмечено как «не наше» (стрелок, своя кромка или пройденный боец).
func _is_ignored_object(target: CollisionObject2D) -> bool:
	if target == null:
		return true
	return _ignored_rids.has(target.get_rid())


## Убирает тело из физических проверок пули до конца её полёта.
func _ignore_collision_object(target: Node) -> void:
	var body: CollisionObject2D = target as CollisionObject2D
	if body == null:
		return
	var rid: RID = body.get_rid()
	if _ignored_rids.has(rid):
		return
	_ignored_rids.append(rid)


## Осколки, щепки и искры в точке попадания — единственный визуальный след пули.
func _spawn_impact(point: Vector2, normal: Vector2, mat_type: String) -> void:
	var vfx: VfxManager = _vfx()
	if vfx != null:
		vfx.spawn_impact_vfx(point, normal, mat_type)


## Искры пробития: бронебойная пуля оставляет читаемый «сквозной» след на цели.
func _spawn_ap_pierce(point: Vector2) -> void:
	var vfx: VfxManager = _vfx()
	if vfx != null:
		vfx.spawn_ap_pierce_vfx(point, direction)


## Менеджер эффектов из группы "vfx": пуля не знает путей к узлам сцены.
func _vfx() -> VfxManager:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager

# ==================== ЗАЖИГАТЕЛЬНЫЕ ====================

## Зажигательная пуля: вспышка, пятно огня и поджог всего, что попало в радиус.
## Вызывается один раз — _detonated держит защиту от повторного срабатывания.
func _detonate_incendiary(center: Vector2, direct_target: Node) -> void:
	if _detonated:
		return
	_detonated = true
	var vfx: VfxManager = _vfx()
	if vfx != null:
		vfx.spawn_fire_burst(center, FIRE_SPLASH_RADIUS)
		vfx.spawn_fire_patch(center, FIRE_PATCH_RADIUS, FIRE_PATCH_DURATION)
	_burn_bandits(center, direct_target)
	_burn_player(center, direct_target)
	_shatter_glass_near(center)
	_damage_covers_near(center)
	_panic_saloon_npcs(center)
	_penalize_saloon_atmosphere(vfx, center)


## Бандиты в радиусе вспышки: прямой цели урон уже пришёл от самой пули, остальным — ожог.
## Поджигаются все, включая прямую цель: огонь продолжает жечь и после попадания.
func _burn_bandits(center: Vector2, direct_target: Node) -> void:
	for entry in get_tree().get_nodes_in_group(BANDIT_GROUP):
		var bandit_ref: Variant = entry
		if not is_instance_valid(bandit_ref):
			continue
		var bandit: Bandit = bandit_ref as Bandit
		if bandit == null or bandit.state == Bandit.State.DEAD:
			continue
		if bandit.global_position.distance_to(center) > FIRE_SPLASH_RADIUS:
			continue
		if bandit != direct_target:
			bandit.take_damage(FIRE_SPLASH_DAMAGE, direction)
		bandit.apply_burn(FIRE_BURN_DURATION, FIRE_BURN_TICK_DAMAGE)


## Герой в радиусе вспышки: выстрел в упор обжигает и его самого.
func _burn_player(center: Vector2, direct_target: Node) -> void:
	for entry in get_tree().get_nodes_in_group(PLAYER_GROUP):
		var player_ref: Variant = entry
		if not is_instance_valid(player_ref):
			continue
		var player: Player = player_ref as Player
		if player == null or player.is_dead or player.is_rolling:
			continue
		if player.global_position.distance_to(center) > FIRE_SPLASH_RADIUS:
			continue
		if player != direct_target:
			player.take_damage(FIRE_SPLASH_DAMAGE, direction)
		player.apply_burn(FIRE_BURN_DURATION, FIRE_BURN_TICK_DAMAGE)
		player.shake_camera(FIRE_PLAYER_SHAKE)


## Стеклянная утварь в радиусе: бутылки и лампы лопаются от жара и идут в счёт ремонта.
func _shatter_glass_near(center: Vector2) -> void:
	for entry in get_tree().get_nodes_in_group(SHOOTABLE_PROP_GROUP):
		var prop_ref: Variant = entry
		if not is_instance_valid(prop_ref):
			continue
		var prop: Node2D = prop_ref as Node2D
		if prop == null or not prop.has_method("take_damage"):
			continue
		if prop.global_position.distance_to(center) > FIRE_SPLASH_RADIUS:
			continue
		prop.call("take_damage", FIRE_GLASS_DAMAGE, direction)


## Деревянная мебель в радиусе: сильные сколы и проломы — за них платят в салуне.
func _damage_covers_near(center: Vector2) -> void:
	for entry in get_tree().get_nodes_in_group(LOW_COVER_GROUP):
		var cover_ref: Variant = entry
		if not is_instance_valid(cover_ref):
			continue
		var cover: DestructibleCover = cover_ref as DestructibleCover
		if cover == null:
			continue
		if cover._distance_to_rect(center) > FIRE_SPLASH_RADIUS:
			continue
		cover.take_damage(FIRE_COVER_DAMAGE, direction)


## Мирные гости: огонь их не ранит — только пугает, как и выстрел в зале.
func _panic_saloon_npcs(center: Vector2) -> void:
	for entry in get_tree().get_nodes_in_group(SALOON_NPC_GROUP):
		var npc_ref: Variant = entry
		if not is_instance_valid(npc_ref):
			continue
		var npc: Node2D = npc_ref as Node2D
		if npc == null or not npc.has_method("on_saloon_gunfire"):
			continue
		if npc.global_position.distance_to(center) > SALOON_ALERT_RADIUS:
			continue
		npc.call("on_saloon_gunfire", center)


## Огонь в зале: атмосфера салуна падает, игрок видит причину штрафа.
func _penalize_saloon_atmosphere(vfx: VfxManager, center: Vector2) -> void:
	if not Global.is_inside_saloon_interior(center, get_tree().current_scene):
		return
	Global.add_atmosphere(FIRE_SALOON_ATMO_PENALTY)
	if vfx == null:
		return
	vfx.spawn_float_text(center + FIRE_TEXT_OFFSET, FIRE_TEXT, FIRE_TEXT_COLOR)


## Хитмаркер прицела: игрок видит попадание, не глядя на цель.
func _trigger_hitmarker() -> void:
	var crosshair: Crosshair = get_tree().get_first_node_in_group(CROSSHAIR_GROUP) as Crosshair
	if crosshair == null:
		return
	crosshair.trigger_hitmarker(false)

