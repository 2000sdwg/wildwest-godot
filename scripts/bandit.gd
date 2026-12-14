class_name Bandit
extends CharacterBody2D
## Bandit — бандит с тактикой: патруль, поиск по звуку выстрела, бой из-за низкого
## укрытия с выглядыванием, перезарядка за ящиком и отступ, когда патроны кончились.

# ==================== ПЕРЕЧИСЛЕНИЯ ====================
## Состояние ИИ. Сравнивается только через enum: строки состояний запрещены.
enum State {
	PATROL,
	ALERT,
	SEARCH,
	COMBAT,
	NO_AMMO_RETREAT,
	DEAD,
}

# ==================== КОНСТАНТЫ ====================
## Слой 5 — бандит; маска 59: стены, мебель, герой, другие бандиты и мирные NPC.
## Персонажи сталкиваются жёстко, поэтому бандиты не проходят сквозь друг друга и NPC.
const LAYER_BANDIT: int = 16
const MASK_WORLD: int = 59
## Маска высоких стен: ей проверяются линия видимости и свободная точка за укрытием.
const WALL_MASK: int = 1
const BANDIT_GROUP: StringName = &"bandits"
const PLAYER_GROUP: StringName = &"player"
const LOW_COVER_GROUP: StringName = &"low_cover"
const VFX_GROUP: StringName = &"vfx"
## Группа мирных NPC: выстрел налётчика поднимает панику в зале.
const SALOON_NPC_GROUP: StringName = &"saloon_npcs"
## Группа поставщика: он тоже живой персонаж и не должен слипаться с бандитами.
const SUPPLY_BROKER_GROUP: StringName = &"supply_broker"
## Мягкое расхождение: радиус и сила отталкивания от соседей, px и px/s.
const SEPARATION_RADIUS: float = 34.0
const SEPARATION_STRENGTH: float = 55.0
## Радиус, в котором мирные слышат выстрел бандита, px.
const SALOON_ALERT_RADIUS: float = 420.0
## Налётчик входит в зал с готовой целью: столько секунд он ищет героя, сек.
const RAID_SEARCH_TIMER: float = 25.0
const BULLET_SCENE: PackedScene = preload("res://scenes/Bullet.tscn")

## Скорости шага по состояниям, px/s.
const PATROL_SPEED: float = 85.0
const SEARCH_SPEED: float = 125.0
const COMBAT_SPEED: float = 150.0
const RETREAT_SPEED: float = 145.0
const MOVE_SMOOTH_RATE: float = 12.0
## Патруль: дистанция прибытия, пауза на точке и размах осмотра, рад.
const PATROL_ARRIVE_DIST: float = 12.0
const PATROL_PAUSE: float = 1.5
const PATROL_LOOK_SWING: float = 0.55

## Зрение и слух: множители дистанции, углы обзора, радиус слышимости выстрела.
const SIGHT_COMBAT_MULT: float = 1.15
const CROUCHED_SIGHT_MULT: float = 0.65
const COMBAT_FOV_DEG: float = 160.0
const HEAR_RANGE: float = 720.0
const COMBAT_MEMORY: float = 1.2
const SEARCH_TIMER_COMBAT: float = 6.0
const SEARCH_TIMER_HEARD: float = 7.0

## Укрытие: радиус поиска ящика, отступ точки за ним и дистанция прибытия, px.
const COVER_SEARCH_RADIUS: float = 340.0
const COVER_SPOT_MARGIN: float = 24.0
const COVER_ARRIVE_DIST: float = 14.0
const CROUCH_LERP_RATE: float = 10.0
const CROUCH_FULL: float = 1.0
const CROUCH_PEEK: float = 0.15
const COVER_PROTECT_CROUCH: float = 0.35

## Стрельба: множитель реакции пружины, наводка-телеграф, разброс и дистанция боя.
const AIM_REACTION: float = 0.75
const TELEGRAPH_TIME: float = 0.75
const TELEGRAPH_BLINK_THRESHOLD: float = 0.55
const PEEK_COOLDOWN_GATE: float = 0.35
const MAX_FIRE_DIST: float = 620.0
const BANDIT_SPREAD_MULT: float = 2.2
const BANDIT_SPREAD_BONUS: float = 0.05
const RELOAD_STEP_SCALE: float = 1.4
const RETREAT_BREAK_DIST: float = 900.0
const ALLY_LINE_CHECK_DIST: float = 900.0
const ALLY_LINE_TOLERANCE: float = 26.0
const STRAFE_SPEED_MULT: float = 0.6
## Честный урон пуль бандита: бой напряжённый, но не смертельный с одной пули.
const WEAPON_DAMAGE: Dictionary = {
	"walker": 15,
	"lightning": 11,
	"winchester": 22,
}
## Кулдаун между выстрелами по типу ствола, сек.
const WEAPON_COOLDOWN: Dictionary = {
	"walker": 1.9,
	"lightning": 1.25,
	"winchester": 2.4,
}
## Сколько денег и патронов выпадает с трупа.
const LOOT_MONEY_MIN: int = 5
const LOOT_MONEY_MAX: int = 15
const LOOT_AMMO_MIN: int = 3
const LOOT_AMMO_MAX: int = 6
## Дроп спецпатронов (вариант 4Б): Главарь делится щедро, обычный бандит — редко.
const BOSS_SPECIAL_DROP_CHANCE: float = 0.50
const BOSS_SPECIAL_DROP_MIN: int = 2
const BOSS_SPECIAL_DROP_MAX: int = 4
const NORMAL_SPECIAL_DROP_CHANCE: float = 0.10
const NORMAL_SPECIAL_DROP_AMOUNT: int = 1
## Кошель Главаря тяжелее обычного: с босса падает больше денег.
const BOSS_LOOT_MONEY_MIN: int = 16
const BOSS_LOOT_MONEY_MAX: int = 26

## Маркер: корпус 20x38, контур 2 px, шляпа r=11, ствол 5 px.
const SHOULDER_LENGTH: float = 38.0
const SHOULDER_WIDTH: float = 20.0
const SHOULDER_HIGHLIGHT: float = 3.0
const MARKER_OUTLINE: float = 2.0
const HEAD_RADIUS: float = 11.0
const HEAD_CROUCH_SCALE: float = 0.15
const BARREL_WIDTH: float = 5.0
const BARREL_START: float = 6.0
const HIT_FLASH_TIME: float = 0.15
## Вспышка попадания: белый с золотом — видно, что пуля дошла.
const HIT_FLASH_COLOR: Color = Color(1.0, 0.92, 0.62)
## Блик-телеграф на срезе ствола перед выстрелом.
const TELEGRAPH_COLOR: Color = Color(1.4, 1.3, 0.7)
const TELEGRAPH_SIZE: float = 3.4
## Тень по солнцу и кольцо приседа в укрытии.
const SUN_DIRECTION: Vector2 = Vector2(0.58, 0.82)
const SHADOW_OFFSET: float = 8.0
const SHADOW_RADIUS: float = 18.0
const SHADOW_SQUASH: float = 0.62
const SHADOW_ALPHA: float = 0.34
const COVER_RING_RADIUS: float = 22.0
const COVER_RING_WIDTH: float = 2.0
const COVER_RING_ALPHA: float = 0.6
const CROUCH_RING_MIN: float = 0.25
## Полоски над головой: HP 40x5 и жёлтая перезарядка 40x3.
const HP_BAR_SIZE: Vector2 = Vector2(40.0, 5.0)
const HP_BAR_OFFSET_Y: float = -34.0
const RELOAD_BAR_SIZE: Vector2 = Vector2(40.0, 3.0)
const RELOAD_BAR_GAP: float = 2.0
const BAR_BACK_COLOR: Color = Color(0.16, 0.13, 0.11)
const BAR_HP_COLOR: Color = Color(0.7882353, 0.1411765, 0.1098039)
const BAR_RELOAD_COLOR: Color = Color(0.8901961, 0.7529412, 0.4078431)
## Главарь: шляпа крупнее на 1.5 px и золотая подпись 11 px над полоской HP.
const BOSS_HAT_RADIUS_BONUS: float = 1.5
const BOSS_TITLE_FONT_SIZE: int = 11
const BOSS_TITLE_GAP: float = 6.0
## Труп: лужа крови и плоский силуэт плаща на земле.
const DEAD_POOL_RADIUS: float = 20.0
const DEAD_POOL_SQUASH: float = 0.55
const DEAD_POOL_OFFSET: Vector2 = Vector2(2.0, 6.0)
const DEAD_BODY_LENGTH: float = 46.0
const DEAD_BODY_WIDTH: float = 20.0
## Светлая полоса на плаще трупа: силуэт читается тканью, а не пятном крови.
const DEAD_COAT_HIGHLIGHT: float = 3.0
## Кровь под трупом вытирается шваброй с той же скоростью, что и BloodPuddle.CLEAN_DURATION.
const CORPSE_CLEAN_DURATION: float = 1.25
## Труп полностью убран с пола: швабра стирает и кровь, и само тело.
const CORPSE_CLEANED_TEXT: String = "Убрано"
## Горение: период тика, цвет текста ожога и запас здоровья тика по умолчанию.
const BURN_TICK_INTERVAL: float = 1.0
const BURN_TEXT_COLOR: Color = Color(1.0, 0.52, 0.16)
## Пламя на горящем бандите: число язычков над плечами, их высота, ширина и шаг, px.
const BURN_FLAME_COUNT: int = 3
const BURN_FLAME_HEIGHT: float = 15.0
const BURN_FLAME_WIDTH: float = 5.0
const BURN_FLAME_STEP: float = 9.0
const BURN_FLAME_COLORS: Array[Color] = [
	Color(1.0, 0.42, 0.12, 0.92),
	Color(1.05, 0.7, 0.22, 0.9),
	Color(1.15, 0.9, 0.45, 0.85),
]
## Отступ всплывающего текста над головой, px.
const FLOAT_TEXT_OFFSET: Vector2 = Vector2(0.0, -24.0)
## Навигация: интервал перецеливания пути и порог сдвига цели, px.
const NAV_REPATH_INTERVAL: float = 0.25
const NAV_REPATH_DISTANCE: float = 24.0
## Минимальный шаг навигационного пути: точка ближе этого считается «уже здесь».
const NAV_MIN_STEP: float = 2.0

# ==================== ЭКСПОРТ ====================
## Ствол бандита: "walker", "lightning" или "winchester".
@export var weapon_id: String = "walker"
## Максимальное здоровье.
@export var max_hp: int = 80
## Дальность взгляда, px.
@export var sight_dist: float = 540.0
## Угол обзора в патруле, градусы (в бою бандит смотрит шире — 160°).
@export var fov_deg: float = 100.0
## Вторая точка патруля относительно стартовой.
@export var patrol_offset: Vector2 = Vector2(140.0, 0.0)
## Главарь отряда: золотая лента на шляпе, вечная полоска HP и щедрый дроп.
@export var is_boss: bool = false
## Подпись Главаря над полоской HP; пустая строка — бейдж без текста.
@export var boss_title: String = ""

# ==================== СОСТОЯНИЕ ====================
## Текущее здоровье.
var hp: int = 80
## Состояние ИИ.
var state: State = State.PATROL
## Угол ствола после пружинного сглаживания, радианы.
var aim_angle: float = 0.0
## Скорость изменения угла ствола, рад/с.
var aim_vel: float = 0.0
## Куда бандит хочет направить ствол.
var target_angle: float = 0.0
## Патроны в стволе и запас.
var ammo: int = 6
var max_ammo: int = 6
var reserve_ammo: int = 12
## Идёт ли дозарядка (по одному патрону, как у героя).
var is_reloading: bool = false
var reload_timer: float = 0.0
## Остаток кулдауна между выстрелами, сек.
var shoot_cooldown: float = 0.0
## Накопленная наводка до выстрела и её нормированная доля 0..1 для блика.
var aim_timer: float = 0.0
var telegraph_frac: float = 0.0
## Укрытие, за которым бандит сидит, и точка подхода к нему.
var active_cover_body: DestructibleCover = null
var cover_spot: Vector2 = Vector2.ZERO
var is_in_cover: bool = false
var is_peeking: bool = false
var crouch_frac: float = 0.0
## Ствол упёрся в стену: стрелять нельзя.
var wall_blocked: bool = false
## Последняя известная точка игрока (визуально или на слух).
var last_known_pos: Vector2 = Vector2.ZERO
## Сколько бандит помнит игрока после потери из виду, сек.
var alert_timer: float = 0.0
## Остаток поиска на последней точке, сек.
var search_timer: float = 0.0
## Бандит пришёл с вечерним налётом на салун: его ведёт за собой SaloonLifeManager.
var is_saloon_raider: bool = false

# ==================== СЛУЖЕБНОЕ ====================
## Остаток белой вспышки от попадания, сек.
var _hit_flash: float = 0.0
## Сколько крови ещё держится под трупом: 1 — свежая лужа, 0 — пол вытерт шваброй.
var _corpse_blood_alpha: float = 1.0
## Прозрачность всего трупа: швабра стирает и кровь, и силуэт тела целиком.
var _corpse_fade: float = 1.0
## Труп уже убран с пола: повторная уборка не запускает исчезновение заново.
var _corpse_cleaned: bool = false
## Горение: остаток секунд, таймер до следующего тика и урон одного тика.
var _burn_time_left: float = 0.0
var _burn_tick_timer: float = 0.0
var _burn_tick_damage: int = 8
## Паспорт оружия из Global: ёмкость, пружина, скорость пули.
var _weapon_def: Dictionary = {}
## Две точки патруля и текущий индекс цели.
var _patrol_points: Array[Vector2] = []
var _patrol_index: int = 0
var _patrol_wait: float = 0.0
## База, вокруг которой бандит осматривается на месте.
var _scan_base_angle: float = 0.0
## Внутренние часы для осмотра и блика-телеграфа.
var _time: float = 0.0
## Сообщение «ПУСТО!» показывается один раз за жизнь.
var _retreat_announced: bool = false
## Сторона смещения, когда союзник перекрыл линию огня.
var _strafe_sign: float = 1.0
## Переиспользуемый запрос точки: проверка, что место за ящиком не в стене.
var _point_query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
## Готов ли навигационный агент: до первого кадра физики сетка сцены ещё печётся.
var _nav_ready: bool = false
## Остаток до следующего перецеливания пути, сек.
var _nav_repath_timer: float = 0.0
## Точка, на которую сейчас нацелен агент: по ней считается сдвиг цели.
var _nav_target: Vector2 = Vector2.ZERO
## Цель налёта, выданная до add_child: _ready не должен проиграть гонку спавну.
var _pending_raid_target: Vector2 = Vector2.ZERO
## Есть невыполненная заявка налёта: применяется в конце _ready.
var _has_pending_raid: bool = false

@onready var _muzzle: Marker2D = $Muzzle
@onready var _wall_check_ray: RayCast2D = $WallCheckRay
@onready var _nav_agent: NavigationAgent2D = $NavigationAgent2D


func _ready() -> void:
	# Top-down: без гравитации, движение строго по плоскости.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = LAYER_BANDIT
	collision_mask = MASK_WORLD
	add_to_group(BANDIT_GROUP)

	_weapon_def = Global.get_weapon_definition(weapon_id)
	weapon_id = str(_weapon_def.get("id", weapon_id))
	max_ammo = int(_weapon_def.get("capacity", 6))
	ammo = max_ammo
	hp = max_hp
	last_known_pos = global_position

	_patrol_points = [global_position, global_position + patrol_offset]
	_patrol_index = 1 if patrol_offset.length_squared() > 1.0 else 0
	if patrol_offset.length_squared() > 1.0:
		aim_angle = patrol_offset.angle()
	target_angle = aim_angle
	_scan_base_angle = aim_angle

	_point_query.collision_mask = WALL_MASK
	_point_query.collide_with_bodies = true
	_point_query.collide_with_areas = false
	# Налётчик уже с целью: поиск начинается с первого кадра, без круга по патрулю.
	if _has_pending_raid:
		_has_pending_raid = false
		state = State.SEARCH
		last_known_pos = _pending_raid_target
		search_timer = RAID_SEARCH_TIMER
		target_angle = global_position.angle_to_point(_pending_raid_target)
		aim_angle = target_angle
	# Утро убирает трупы с улицы и из зала: к рассвету город чистый.
	if not Global.day_advanced.is_connected(_on_day_advanced):
		Global.day_advanced.connect(_on_day_advanced)
	# Навигационная карта появляется своим чередом: агент подключается в корутине.
	_wait_nav_ready()


func _physics_process(delta: float) -> void:
	_time += delta
	_hit_flash = maxf(0.0, _hit_flash - delta)
	shoot_cooldown = maxf(0.0, shoot_cooldown - delta)
	_tick_burn(delta)

	match state:
		State.DEAD:
			queue_redraw()
			return
		State.PATROL:
			_state_patrol(delta)
		State.ALERT, State.SEARCH:
			_state_search(delta)
		State.COMBAT:
			_state_combat(delta)
		State.NO_AMMO_RETREAT:
			_state_retreat(delta)

	_update_wall_check()
	_step_aim_spring(delta, AIM_REACTION)
	_update_crouch(delta)
	_update_muzzle_pose()
	queue_redraw()


## Геометрический маркер бандита в стиле героя: тень, присед, корпус, шляпа, ствол,
## блик-телеграф перед выстрелом и полоски HP/перезарядки над головой.
func _draw() -> void:
	if state == State.DEAD:
		_draw_dead()
		return
	_draw_shadow()
	if is_in_cover and crouch_frac > CROUCH_RING_MIN:
		_draw_cover_ring()
	_draw_body()
	_draw_burn_flames()
	_draw_barrel()
	_draw_telegraph()
	_draw_bars()

# ==================== ПУБЛИЧНЫЙ API ====================

## Настройка налётчика до add_child: ствол, здоровье и цель внутри зала задаются заранее,
## чтобы первый кадр _ready уже начал поиск, а не патруль.
func setup_saloon_raid(raid_target: Vector2, raid_weapon_id: String, raid_hp: int) -> void:
	is_saloon_raider = true
	weapon_id = raid_weapon_id
	max_hp = raid_hp
	_pending_raid_target = raid_target
	_has_pending_raid = true


## Делает бандита Главарем: титул, прибавка здоровья и золотая лента на шляпе.
## Зовётся режиссёром лагеря и не бьёт по здоровью дважды: повторный вызов без бонуса.
func promote_to_boss(title: String = "Главарь", hp_bonus: int = 55) -> void:
	is_boss = true
	boss_title = title
	if hp_bonus > 0:
		max_hp += hp_bonus
		hp = max_hp
	queue_redraw()


## Выстрел услышан: бандит идёт в поиск на точку звука, а не «видит» героя.
func on_hear_shot(shot_pos: Vector2) -> void:
	if state == State.DEAD or state == State.COMBAT or state == State.NO_AMMO_RETREAT:
		return
	if global_position.distance_to(shot_pos) > HEAR_RANGE:
		return
	state = State.SEARCH
	last_known_pos = shot_pos
	search_timer = SEARCH_TIMER_HEARD
	target_angle = global_position.angle_to_point(shot_pos)
	_scan_base_angle = target_angle
	is_in_cover = false
	is_peeking = false
	aim_timer = 0.0
	telegraph_frac = 0.0


## Укрытие, которое реально накрывает бандита от выстрела из shot_origin.
func get_protecting_cover(shot_origin: Vector2) -> DestructibleCover:
	if state == State.DEAD or not is_in_cover or is_peeking:
		return null
	if crouch_frac < COVER_PROTECT_CROUCH or active_cover_body == null:
		return null
	if active_cover_body.blocks_segment(shot_origin, global_position):
		return active_cover_body
	return null


## Урон по бандиту: вспышка, кровь и мгновенный переход в бой, если он был спокоен.
func take_damage(amount: int, hit_dir: Vector2) -> void:
	if state == State.DEAD:
		return
	if amount <= 0:
		return
	hp -= amount
	_hit_flash = HIT_FLASH_TIME

	var vfx: VfxManager = _vfx()
	if vfx != null:
		vfx.spawn_blood_vfx(global_position, hit_dir, hp <= 0)
		vfx.spawn_blood_puddle(global_position, hp <= 0)
		vfx.spawn_float_text(
			global_position + FLOAT_TEXT_OFFSET,
			"-%d" % amount,
			Global.PAL["blood"][0]
		)

	if hp <= 0:
		_die(hit_dir)
		return

	# Попадание в спину не оставляет вариантов: бандит разворачивается и стреляет.
	if state == State.PATROL or state == State.ALERT:
		var player: Player = _find_player()
		if player != null:
			last_known_pos = player.global_position
			target_angle = global_position.angle_to_point(player.global_position)
		state = State.COMBAT
		alert_timer = 0.0
		search_timer = 0.0


## Поджог: длительность горения складывается, урон тика берётся по максимуму.
## Первый тик проходит ровно через секунду — три секунды огня дают три отметки урона.
func apply_burn(duration: float, tick_damage: int) -> void:
	if state == State.DEAD or duration <= 0.0:
		return
	var fresh: bool = _burn_time_left <= 0.0
	_burn_time_left = maxf(_burn_time_left, duration)
	_burn_tick_damage = maxi(_burn_tick_damage, tick_damage)
	if fresh:
		_burn_tick_timer = BURN_TICK_INTERVAL
	queue_redraw()


## Огонь: урон без крови на полу — горящий бандит не оставляет луж и брызг.
## Спокойный налётчик от огня сразу вступает в бой: его видно и слышно лагерю.
func apply_fire_damage(amount: int) -> void:
	if state == State.DEAD or amount <= 0:
		return
	hp = maxi(0, hp - amount)
	_hit_flash = HIT_FLASH_TIME
	var vfx: VfxManager = _vfx()
	if vfx != null:
		vfx.spawn_float_text(global_position + FLOAT_TEXT_OFFSET, "-%d" % amount, BURN_TEXT_COLOR)
		vfx.spawn_burn_tick_vfx(global_position)
	queue_redraw()
	if hp <= 0:
		_die(Vector2.ZERO)
		return
	if state == State.PATROL or state == State.ALERT:
		var player: Player = _find_player()
		if player != null:
			last_known_pos = player.global_position
			target_angle = global_position.angle_to_point(player.global_position)
		state = State.COMBAT
		alert_timer = 0.0
		search_timer = 0.0


## Тики горения: пока бандит горит, огонь снимает здоровье раз в секунду.
func _tick_burn(delta: float) -> void:
	if state == State.DEAD or _burn_time_left <= 0.0:
		return
	_burn_time_left = maxf(0.0, _burn_time_left - delta)
	_burn_tick_timer -= delta
	if _burn_tick_timer > 0.0:
		return
	_burn_tick_timer = BURN_TICK_INTERVAL
	apply_fire_damage(_burn_tick_damage)


## Кровь под трупом и сам труп вытираются шваброй героя: тело тает вместе с пятном
## и исчезает с пола полностью. Живого бандита не моют — метод молча игнорирует всё,
## кроме State.DEAD.
func scrub_with_mop(delta: float) -> void:
	if state != State.DEAD or _corpse_cleaned:
		return
	_corpse_fade = maxf(0.0, _corpse_fade - delta / CORPSE_CLEAN_DURATION)
	_corpse_blood_alpha = _corpse_fade
	queue_redraw()
	if _corpse_fade > 0.0:
		return
	_corpse_cleaned = true
	_spawn_float_text(CORPSE_CLEANED_TEXT, Global.PAL["brass"][0])
	queue_free()

# ==================== СОСТОЯНИЯ ====================

## Патруль: ходит между двумя точками обхода и осматривается на паузах.
func _state_patrol(delta: float) -> void:
	var player: Player = _find_player()
	if _can_see_player(player):
		_enter_combat(player)
		return

	if _patrol_points.size() < 2 or patrol_offset.length_squared() <= 1.0:
		velocity = Vector2.ZERO
		move_and_slide()
		_scan_in_place(delta)
		return

	var point: Vector2 = _patrol_points[_patrol_index]
	if global_position.distance_to(point) <= PATROL_ARRIVE_DIST:
		velocity = Vector2.ZERO
		move_and_slide()
		_patrol_wait += delta
		_scan_in_place(delta)
		if _patrol_wait >= PATROL_PAUSE:
			_patrol_wait = 0.0
			_patrol_index = (_patrol_index + 1) % _patrol_points.size()
			var next_point: Vector2 = _patrol_points[_patrol_index]
			_scan_base_angle = global_position.angle_to_point(next_point)
		return

	_move_towards_nav(point, PATROL_SPEED, delta)
	_scan_base_angle = target_angle


## Поиск по звуку и памяти: идёт на последнюю точку и осматривается там.
func _state_search(delta: float) -> void:
	search_timer = maxf(0.0, search_timer - delta)
	var player: Player = _find_player()
	if _can_see_player(player):
		_enter_combat(player)
		return
	if search_timer <= 0.0:
		_enter_patrol()
		return
	if global_position.distance_to(last_known_pos) <= PATROL_ARRIVE_DIST:
		velocity = Vector2.ZERO
		move_and_slide()
		_scan_in_place(delta)
		return
	_move_towards_nav(last_known_pos, SEARCH_SPEED, delta)


## Бой: держит дистанцию, садится за ящик, выглядывает на выстрел и перезаряжается в укрытии.
func _state_combat(delta: float) -> void:
	var player: Player = _find_player()
	if player == null:
		_enter_search(last_known_pos, SEARCH_TIMER_COMBAT)
		return

	if _can_see_player(player):
		last_known_pos = player.global_position
		alert_timer = 0.0
	else:
		# Память боя: секунду бандит ещё ждёт игрока на прежнем месте, потом ищет.
		alert_timer += delta
		if alert_timer >= COMBAT_MEMORY:
			_enter_search(last_known_pos, SEARCH_TIMER_COMBAT)
			return

	_handle_ammo(delta)
	_update_tactical_cover(player, delta)
	_update_combat_fire(player, delta)


## Отступ без патронов: держит дистанцию и не подставляется под выстрел.
func _state_retreat(delta: float) -> void:
	var player: Player = _find_player()
	if player == null:
		_enter_patrol()
		return
	var away: Vector2 = global_position - player.global_position
	if away.length() > RETREAT_BREAK_DIST:
		_enter_patrol()
		return
	if away == Vector2.ZERO:
		away = Vector2.LEFT
	_move_towards(global_position + away.normalized() * 64.0, RETREAT_SPEED, delta)
	# Уходит спиной вперёд: игрок остаётся в поле зрения до конца отступления.
	target_angle = global_position.angle_to_point(player.global_position)

# ==================== ПЕРЕХОДЫ ====================

func _enter_combat(player: Player) -> void:
	if state == State.DEAD:
		return
	state = State.COMBAT
	last_known_pos = player.global_position
	alert_timer = 0.0
	search_timer = 0.0


func _enter_search(point: Vector2, timer: float) -> void:
	if state == State.DEAD:
		return
	state = State.SEARCH
	last_known_pos = point
	search_timer = timer
	is_in_cover = false
	is_peeking = false
	aim_timer = 0.0
	telegraph_frac = 0.0
	_scan_base_angle = global_position.angle_to_point(point)


func _enter_patrol() -> void:
	if state == State.DEAD:
		return
	state = State.PATROL
	_patrol_wait = 0.0
	is_in_cover = false
	is_peeking = false
	is_reloading = false
	active_cover_body = null
	aim_timer = 0.0
	telegraph_frac = 0.0


func _enter_no_ammo_retreat() -> void:
	if state == State.DEAD or state == State.NO_AMMO_RETREAT:
		return
	state = State.NO_AMMO_RETREAT
	is_reloading = false
	is_peeking = false
	is_in_cover = false
	aim_timer = 0.0
	telegraph_frac = 0.0
	if _retreat_announced:
		return
	_retreat_announced = true
	_spawn_float_text("ПУСТО!", Global.PAL["brass"][0])

# ==================== ПАТРОНЫ ====================

## Патроны кончились — прячется за ящиком и дозаряжается; пусто в резерве — отступает.
func _handle_ammo(delta: float) -> void:
	if is_reloading:
		_tick_reload(delta)
		return
	if ammo > 0:
		return
	if reserve_ammo <= 0:
		_enter_no_ammo_retreat()
		return
	_start_reload()


func _start_reload() -> void:
	is_reloading = true
	is_peeking = false
	reload_timer = 0.0
	aim_timer = 0.0
	telegraph_frac = 0.0


## Дозарядка по одному патрону: темп медленнее героя, иначе бандит не даёт шанса.
func _tick_reload(delta: float) -> void:
	if ammo >= max_ammo or reserve_ammo <= 0:
		is_reloading = false
		reload_timer = 0.0
		return
	reload_timer += delta
	var step: float = _reload_step_time()
	if reload_timer < step:
		return
	reload_timer -= step
	ammo += 1
	reserve_ammo -= 1
	if ammo >= max_ammo or reserve_ammo <= 0:
		is_reloading = false


func _reload_step_time() -> float:
	return maxf(0.05, float(_weapon_def.get("reload_one_time", 0.22)) * RELOAD_STEP_SCALE)

# ==================== ТАКТИКА ====================

## Ищет ближайший ящик к игроку и занимает точку с его дальней стороны.
func _update_tactical_cover(player: Player, delta: float) -> void:
	var cover: DestructibleCover = _find_best_cover(player)
	if cover == null:
		active_cover_body = null
		is_in_cover = false
		is_peeking = false
		_move_towards_nav(player.global_position, COMBAT_SPEED, delta)
		return

	active_cover_body = cover
	cover_spot = _cover_spot_for(cover, player.global_position)
	if is_reloading:
		is_peeking = false

	if global_position.distance_to(cover_spot) <= COVER_ARRIVE_DIST or _is_at_cover(cover, player):
		velocity = Vector2.ZERO
		move_and_slide()
		is_in_cover = true
		target_angle = global_position.angle_to_point(last_known_pos)
		return

	is_in_cover = false
	_move_towards_nav(cover_spot, COMBAT_SPEED, delta)


## Бандит уже стоит у ящика с дальней от игрока стороны. Коллизия самого ящика не даёт
## встать точно в точку подхода, поэтому «в укрытии» считается и позиция вплотную к нему.
func _is_at_cover(cover: DestructibleCover, player: Player) -> bool:
	var rect: Rect2 = cover.get_rect_world().grow(COVER_ARRIVE_DIST)
	if not rect.has_point(global_position):
		return false
	return (
		global_position.distance_squared_to(player.global_position)
		> cover.global_position.distance_squared_to(player.global_position)
	)


## Ящик, за которым есть смысл сидеть: рядом с бандитом и ближе к игроку, чем он сам.
func _find_best_cover(player: Player) -> DestructibleCover:
	var best: DestructibleCover = null
	var best_dist: float = COVER_SEARCH_RADIUS
	var threat_dist: float = global_position.distance_to(player.global_position)
	for node in get_tree().get_nodes_in_group(LOW_COVER_GROUP):
		var cover: DestructibleCover = node as DestructibleCover
		if cover == null:
			continue
		var dist: float = global_position.distance_to(cover.global_position)
		if dist > best_dist:
			continue
		if player.global_position.distance_to(cover.global_position) > threat_dist:
			continue
		best_dist = dist
		best = cover
	return best


## Точка за укрытием с противоположной от игрока стороны: отступ half_extent + 24 px.
func _cover_spot_for(cover: DestructibleCover, threat_pos: Vector2) -> Vector2:
	var away: Vector2 = cover.global_position - threat_pos
	if away == Vector2.ZERO:
		away = Vector2.DOWN
	away = away.normalized()
	var half_extent: float = (
		absf(away.x) * cover.cover_size.x * 0.5
		+ absf(away.y) * cover.cover_size.y * 0.5
	)
	var spot: Vector2 = cover.global_position + away * (half_extent + COVER_SPOT_MARGIN)
	if not _is_inside_wall(spot):
		return spot
	# Точка за ящиком занята стеной: подходим ближе к кромке, но не в саму стену.
	spot = cover.global_position + away * (half_extent + COVER_SPOT_MARGIN * 0.5)
	if _is_inside_wall(spot):
		return global_position
	return spot


## Выглядывание, наводка с бликом-телеграфом и выстрел. Наводка копится 0.75 сек.
func _update_combat_fire(player: Player, delta: float) -> void:
	if is_reloading:
		is_peeking = false
		_fade_telegraph(delta)
		return
	if shoot_cooldown > PEEK_COOLDOWN_GATE:
		is_peeking = false
		_fade_telegraph(delta)
		return
	if not is_in_cover and active_cover_body != null:
		# Ещё бежит к укрытию — стрельба на бегу была бы нечестной к игроку.
		_fade_telegraph(delta)
		return
	if wall_blocked:
		is_peeking = false
		_fade_telegraph(delta)
		return
	if global_position.distance_to(player.global_position) > MAX_FIRE_DIST:
		is_peeking = false
		_fade_telegraph(delta)
		return
	if _is_ally_in_line_of_fire():
		# Союзник на линии огня: смещаемся вбок, а не стреляем в спину своему.
		is_peeking = false
		_strafe(delta)
		_fade_telegraph(delta)
		return

	is_peeking = true
	target_angle = global_position.angle_to_point(player.global_position)
	aim_timer += delta
	telegraph_frac = clampf(aim_timer / TELEGRAPH_TIME, 0.0, 1.0)
	if aim_timer < TELEGRAPH_TIME:
		return
	if shoot_cooldown > 0.0:
		return
	_fire()


func _fade_telegraph(delta: float) -> void:
	aim_timer = maxf(0.0, aim_timer - delta * 2.0)
	telegraph_frac = clampf(aim_timer / TELEGRAPH_TIME, 0.0, 1.0)


## Выстрел: пуля в мир, кулдаун по стволу, отдача и вспышка через VFX.
func _fire() -> void:
	var host: Node = get_tree().current_scene
	var bullet: Bullet = BULLET_SCENE.instantiate() as Bullet
	if host == null or bullet == null:
		return

	var muzzle_pos: Vector2 = _muzzle.global_position
	var spread: float = float(_weapon_def.get("base_spread", 0.05)) * BANDIT_SPREAD_MULT + BANDIT_SPREAD_BONUS
	var angle: float = aim_angle + randf_range(-spread, spread)

	ammo = maxi(0, ammo - 1)
	shoot_cooldown = float(WEAPON_COOLDOWN.get(weapon_id, 1.9))
	aim_timer = 0.0
	telegraph_frac = 0.0
	is_peeking = false
	# Отдача уводит ствол: следующий выстрел уже не идеально точный.
	aim_angle = _norm_angle(aim_angle + randf_range(-0.06, 0.06))
	aim_vel += randf_range(-2.0, 2.0)

	bullet.direction = Vector2.RIGHT.rotated(angle)
	bullet.speed = float(_weapon_def.get("bullet_speed", 1900.0))
	bullet.damage = int(WEAPON_DAMAGE.get(weapon_id, 15))
	bullet.shooter = self
	bullet.origin_pos = muzzle_pos
	bullet.penetration = int(_weapon_def.get("penetration", 0))
	host.add_child(bullet)
	bullet.global_position = muzzle_pos

	var vfx: VfxManager = _vfx()
	if vfx != null:
		vfx.spawn_muzzle_vfx(muzzle_pos, angle, weapon_id)
	# Выстрел налётчика слышит зал: мирные приседают или бегут к выходу.
	_alert_saloon_npcs(muzzle_pos)


## Союзник на линии огня: боковое смещение вместо выстрела в своего.
func _is_ally_in_line_of_fire() -> bool:
	var direction: Vector2 = Vector2.RIGHT.rotated(aim_angle)
	for node in get_tree().get_nodes_in_group(BANDIT_GROUP):
		if node == self:
			continue
		var ally: Bandit = node as Bandit
		if ally == null or ally.state == State.DEAD:
			continue
		var to_ally: Vector2 = ally.global_position - global_position
		var along: float = to_ally.dot(direction)
		if along <= 0.0 or along > ALLY_LINE_CHECK_DIST:
			continue
		var lateral: float = absf(to_ally.cross(direction))
		if lateral > ALLY_LINE_TOLERANCE:
			continue
		_strafe_sign = 1.0 if to_ally.cross(direction) >= 0.0 else -1.0
		return true
	return false


func _strafe(delta: float) -> void:
	var side: Vector2 = Vector2.RIGHT.rotated(aim_angle).orthogonal() * _strafe_sign
	velocity = velocity.lerp(side * COMBAT_SPEED * STRAFE_SPEED_MULT, minf(1.0, delta * MOVE_SMOOTH_RATE))
	move_and_slide()

# ==================== ВОСПРИЯТИЕ ====================

## Видит ли бандит игрока: дистанция, угол обзора и чистая линия по высоким стенам.
func _can_see_player(player: Player) -> bool:
	if player == null or player.is_dead:
		return false

	var limit: float = sight_dist
	if state == State.COMBAT:
		limit *= SIGHT_COMBAT_MULT
	# Присевшего за ящиком без фокуса видно хуже: он прячется, а не целится.
	if player.crouch_frac > COVER_PROTECT_CROUCH and not player.is_focusing:
		limit *= CROUCHED_SIGHT_MULT
	if global_position.distance_to(player.global_position) > limit:
		return false

	var to_player: Vector2 = global_position.direction_to(player.global_position)
	if to_player == Vector2.ZERO:
		return _has_line_of_sight(player.global_position)

	var half_angle: float = deg_to_rad(fov_deg) * 0.5
	if state != State.PATROL:
		half_angle = deg_to_rad(COMBAT_FOV_DEG) * 0.5
	var facing: float = Vector2.RIGHT.rotated(aim_angle).angle()
	if absf(_angle_diff(facing, to_player.angle())) > half_angle:
		return false
	return _has_line_of_sight(player.global_position)


## Высокая стена между бандитом и точкой режет обзор, но не слух.
func _has_line_of_sight(target_pos: Vector2) -> bool:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, target_pos)
	query.collision_mask = WALL_MASK
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	return hit.is_empty()


func _find_player() -> Player:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(PLAYER_GROUP) as Player


## Точка занята высоким телом (стеной или столбом): там нельзя встать за ящиком.
func _is_inside_wall(point: Vector2) -> bool:
	_point_query.position = point
	var hits: Array[Dictionary] = get_world_2d().direct_space_state.intersect_point(_point_query, 1)
	return not hits.is_empty()

# ==================== ДВИЖЕНИЕ И ПРИЦЕЛ ====================

## Идёт к точке по навигационному пути: цель агента обновляется раз в 0.25 сек или при
## сдвиге цели, чтобы перестроение пути не стоило кадров на каждом шаге.
func _move_towards_nav(dest: Vector2, speed: float, delta: float) -> void:
	_nav_repath_timer = maxf(0.0, _nav_repath_timer - delta)
	if _nav_ready:
		var target_moved: bool = (
			_nav_target.distance_squared_to(dest) > NAV_REPATH_DISTANCE * NAV_REPATH_DISTANCE
		)
		if _nav_repath_timer <= 0.0 or target_moved:
			_nav_agent.target_position = dest
			_nav_target = dest
			_nav_repath_timer = NAV_REPATH_INTERVAL

	var point: Vector2 = dest
	if _nav_ready and not _nav_agent.is_navigation_finished():
		var next_pos: Vector2 = _nav_agent.get_next_path_position()
		if global_position.distance_squared_to(next_pos) > NAV_MIN_STEP * NAV_MIN_STEP:
			point = next_pos
	# Путь пуст или агент ещё не готов: прямой шаг к цели остаётся страховкой.
	_move_towards(point, speed, delta)


## Ждёт первый кадр физики: навигационная карта сцены к этому моменту уже готова.
func _wait_nav_ready() -> void:
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	_nav_ready = true


func _move_towards(point: Vector2, speed: float, delta: float) -> void:
	var direction: Vector2 = global_position.direction_to(point)
	if direction == Vector2.ZERO:
		velocity = _compute_separation_push()
		move_and_slide()
		return
	target_angle = direction.angle()
	velocity = velocity.lerp(direction * speed, minf(1.0, delta * MOVE_SMOOTH_RATE))
	# Жёсткая коллизия не даёт бандитам слипнуться, а мягкий толчок разводит их по сторонам.
	velocity += _compute_separation_push()
	move_and_slide()


## Мягкое расхождение с соседями: у кромки двери бандиты не застревают друг в друге.
func _compute_separation_push(radius: float = SEPARATION_RADIUS, strength: float = SEPARATION_STRENGTH) -> Vector2:
	var push: Vector2 = Vector2.ZERO
	if not is_inside_tree():
		return push
	var groups: Array[StringName] = [BANDIT_GROUP, SALOON_NPC_GROUP, SUPPLY_BROKER_GROUP]
	for group_name in groups:
		for entry in get_tree().get_nodes_in_group(group_name):
			var node_ref: Variant = entry
			if not is_instance_valid(node_ref):
				continue
			var other: Node2D = node_ref as Node2D
			if other == null or other == self:
				continue
			var offset: Vector2 = global_position - other.global_position
			var dist: float = offset.length()
			if dist >= radius or dist <= 0.1:
				continue
			push += (offset / dist) * ((radius - dist) / radius) * strength
	return push


## Осмотр на месте: ствол медленно гуляет по сектору вокруг запомненного направления.
func _scan_in_place(_delta: float) -> void:
	target_angle = _scan_base_angle + sin(_time * 1.7) * PATROL_LOOK_SWING


## Пружина наведения (та же физика, что у героя, но реакция быстрее — множитель AIM_REACTION).
func _step_aim_spring(delta: float, rate_scale: float) -> void:
	var inertia: float = maxf(0.01, Global.phys_inertia)
	var spring_mul: float = maxf(0.05, Global.phys_spring) * rate_scale
	var weight: float = maxf(0.3, float(_weapon_def.get("weight", 1.0)))
	var mass: float = weight * inertia
	var eff_k: float = float(_weapon_def.get("spring_k", 162.0)) / mass * spring_mul
	var eff_damp: float = float(_weapon_def.get("damping", 15.2)) / sqrt(mass) / sqrt(maxf(0.25, spring_mul))
	var sub_dt: float = delta * 0.5
	for _step in range(2):
		var diff: float = _angle_diff(aim_angle, target_angle)
		var acc: float = diff * eff_k - aim_vel * eff_damp
		aim_vel += acc * sub_dt
		aim_angle = _norm_angle(aim_angle + aim_vel * sub_dt)


## Присед: за ящиком садится, на выстрел привстаёт — корпус реально уходит за кромку.
func _update_crouch(delta: float) -> void:
	var target: float = 0.0
	if is_in_cover and is_peeking:
		target = CROUCH_PEEK
	elif is_in_cover:
		target = CROUCH_FULL
	crouch_frac = lerpf(crouch_frac, target, minf(1.0, delta * CROUCH_LERP_RATE))


## Упор ствола в стену: луч крутится вместе с прицелом бандита.
func _update_wall_check() -> void:
	_wall_check_ray.rotation = aim_angle
	_wall_check_ray.target_position = Vector2(
		float(_weapon_def.get("wall_check_len", 44.0)) + 10.0,
		0.0
	)
	_wall_check_ray.force_raycast_update()
	wall_blocked = _wall_check_ray.is_colliding()


## Дуло едет вместе со стволом; в упоре и в приседе ствол короче — бандит не выставляет его.
func _update_muzzle_pose() -> void:
	var barrel: float = float(_weapon_def.get("barrel_len", 38.0))
	if wall_blocked:
		barrel *= 0.5
	elif crouch_frac > COVER_PROTECT_CROUCH and not is_peeking:
		barrel *= 0.45
	_muzzle.position = Vector2.RIGHT.rotated(aim_angle) * barrel
	_muzzle.rotation = aim_angle

# ==================== СМЕРТЬ ====================

## Гибель: бандит выключается из физики и оставляет лут на месте падения.
func _die(_hit_dir: Vector2) -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	is_in_cover = false
	is_peeking = false
	is_reloading = false
	aim_timer = 0.0
	telegraph_frac = 0.0
	# Свежая кровь под телом: швабра героя может вытереть её дочиста.
	_corpse_blood_alpha = 1.0
	# Труп появляется целым: уборка стирает и кровь, и сам силуэт тела.
	_corpse_fade = 1.0
	_corpse_cleaned = false
	# Мёртвый уже не горит: пламя уходит вместе с жизнью.
	_burn_time_left = 0.0
	_burn_tick_timer = 0.0
	z_index = 1
	# Слои меняются отложенно: урон приходит из физического шага, менять состояние тела
	# прямо в этот момент нельзя — Godot ругается на flush queries.
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	Global.register_bandit_kill()
	_spawn_loot()


## Утро: трупы убирают с улицы и из зала — к рассвету город чистый.
func _on_day_advanced(_new_day: int) -> void:
	if state != State.DEAD:
		return
	queue_free()


## Лут падает на месте трупа: деньги и патроны того же типа, что и ствол бандита.
## Спецпатроны выпадают случайным типом: Главарь делится щедро, обычный бандит — редко.
func _spawn_loot() -> void:
	var host: Node = get_tree().current_scene
	if host == null:
		return
	var loot: LootPickup = LootPickup.new()
	if is_boss:
		loot.money_amount = randi_range(BOSS_LOOT_MONEY_MIN, BOSS_LOOT_MONEY_MAX)
	else:
		loot.money_amount = randi_range(LOOT_MONEY_MIN, LOOT_MONEY_MAX)
	loot.ammo_type = str(_weapon_def.get("ammo_type", "revolver"))
	loot.ammo_amount = randi_range(LOOT_AMMO_MIN, LOOT_AMMO_MAX)
	var sp_kind: String = (
		Global.AMMO_KIND_AP if randf() < 0.5 else Global.AMMO_KIND_INCENDIARY
	)
	if is_boss:
		if randf() < BOSS_SPECIAL_DROP_CHANCE:
			loot.special_ammo_kind = sp_kind
			loot.special_ammo_amount = randi_range(BOSS_SPECIAL_DROP_MIN, BOSS_SPECIAL_DROP_MAX)
	elif randf() < NORMAL_SPECIAL_DROP_CHANCE:
		loot.special_ammo_kind = sp_kind
		loot.special_ammo_amount = NORMAL_SPECIAL_DROP_AMOUNT
	# Корень мира стоит в нуле координат, поэтому position = global_position.
	loot.position = global_position
	# Узел добавляется отложенно: спавн идёт из физического шага.
	host.call_deferred("add_child", loot)

# ==================== СЛУЖЕБНОЕ ====================

## Нормализует угол в диапазон (-PI, PI].
func _norm_angle(angle: float) -> float:
	return wrapf(angle, -PI, PI)


## Кратчайшая разница между углами.
func _angle_diff(from: float, to: float) -> float:
	return _norm_angle(to - from)


## Менеджер эффектов из группы "vfx": кровь, текст и вспышка не зависят от пути узла.
func _vfx() -> VfxManager:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager


func _spawn_float_text(text: String, color: Color) -> void:
	var vfx: VfxManager = _vfx()
	if vfx == null:
		return
	vfx.spawn_float_text(global_position + FLOAT_TEXT_OFFSET, text, color)


## Мирные рядом с выстрелом пригибаются: паника расходится от точки, а не по всему миру.
func _alert_saloon_npcs(shot_pos: Vector2) -> void:
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group(SALOON_NPC_GROUP):
		var npc: Node2D = node as Node2D
		if npc == null or not npc.has_method("on_saloon_gunfire"):
			continue
		if npc.global_position.distance_to(shot_pos) > SALOON_ALERT_RADIUS:
			continue
		npc.call("on_saloon_gunfire", global_position)

# ==================== ОТРИСОВКА ====================

## Контактная тень по полуденному солнцу: бандит читается объёмным даже в полдень.
func _draw_shadow() -> void:
	var outline: Color = Global.PAL["outline"]
	draw_set_transform(SUN_DIRECTION * SHADOW_OFFSET, 0.0, Vector2(1.0, SHADOW_SQUASH))
	draw_circle(Vector2.ZERO, SHADOW_RADIUS, Color(outline.r, outline.g, outline.b, SHADOW_ALPHA))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Кольцо приседа: бандит реально сидит за кромкой, а не просто стоит рядом.
func _draw_cover_ring() -> void:
	var barn_red: Array = Global.PAL["barnRed"]
	var color: Color = barn_red[0]
	color.a = COVER_RING_ALPHA * clampf(crouch_frac, 0.0, 1.0)
	draw_arc(Vector2.ZERO, COVER_RING_RADIUS, 0.0, TAU, 28, color, COVER_RING_WIDTH, true)


## Корпус 20x38 вдоль прицела, вспышка попадания заливает его белым с золотом.
func _draw_body() -> void:
	var outline: Color = Global.PAL["outline"]
	var ramp: Array = Global.PAL["barnRed"]
	var body: Rect2 = Rect2(
		Vector2(-SHOULDER_LENGTH, -SHOULDER_WIDTH) * 0.5,
		Vector2(SHOULDER_LENGTH, SHOULDER_WIDTH)
	)
	var hit: bool = _hit_flash > 0.0

	draw_set_transform(Vector2.ZERO, aim_angle, Vector2.ONE)
	draw_rect(body, outline)
	var inner: Rect2 = body.grow(-MARKER_OUTLINE)
	draw_rect(inner, HIT_FLASH_COLOR if hit else ramp[2])
	draw_rect(
		Rect2(inner.position, Vector2(inner.size.x, SHOULDER_HIGHLIGHT)),
		HIT_FLASH_COLOR if hit else ramp[1]
	)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_hat()


## Чёрно-коричневая шляпа r=11 с лентой — единственное яркое пятно бандита.
## У Главаря лента золотая, а тулья на 1.5 px крупнее: босс виден издалека.
func _draw_hat() -> void:
	var outline: Color = Global.PAL["outline"]
	var leather: Array = Global.PAL["leather"]
	var barn_red: Array = Global.PAL["barnRed"]
	var brass: Array = Global.PAL["brass"]
	var radius: float = HEAD_RADIUS * (1.0 - crouch_frac * HEAD_CROUCH_SCALE)
	if is_boss:
		radius += BOSS_HAT_RADIUS_BONUS
	var ribbon: Color = brass[0] if is_boss else barn_red[0]

	draw_circle(Vector2.ZERO, radius + MARKER_OUTLINE, outline)
	draw_circle(Vector2.ZERO, radius, leather[4])
	draw_arc(Vector2.ZERO, radius * 0.92, 0.0, TAU, 24, leather[3], 1.5, true)
	draw_rect(
		Rect2(Vector2(-radius, radius * 0.2), Vector2(radius * 2.0, 2.5)),
		ribbon
	)


## Ствол вдоль aim_angle: в упоре в стену и в приседе без выглядывания он короче.
func _draw_barrel() -> void:
	var direction: Vector2 = Vector2.RIGHT.rotated(aim_angle)
	var length: float = float(_weapon_def.get("barrel_len", 38.0))
	if wall_blocked or (crouch_frac > COVER_PROTECT_CROUCH and not is_peeking):
		length *= 0.5
	var from: Vector2 = direction * BARREL_START
	var to: Vector2 = from + direction * length
	draw_line(from, to, Global.PAL["outline"], BARREL_WIDTH + MARKER_OUTLINE)
	draw_line(from, to, Global.PAL["steelDark"][1], BARREL_WIDTH)


## Блик-телеграф: звёздочка на срезе ствола показывает игроку момент выстрела.
func _draw_telegraph() -> void:
	if telegraph_frac <= TELEGRAPH_BLINK_THRESHOLD:
		return
	var barrel: float = float(_weapon_def.get("barrel_len", 38.0))
	if wall_blocked or (crouch_frac > COVER_PROTECT_CROUCH and not is_peeking):
		barrel *= 0.5
	var tip: Vector2 = Vector2.RIGHT.rotated(aim_angle) * barrel
	var size: float = TELEGRAPH_SIZE * (0.6 + telegraph_frac * 0.6)
	draw_circle(tip, size, TELEGRAPH_COLOR)
	draw_line(tip - Vector2(size, 0.0), tip + Vector2(size, 0.0), TELEGRAPH_COLOR, 1.5)
	draw_line(tip - Vector2(0.0, size), tip + Vector2(0.0, size), TELEGRAPH_COLOR, 1.5)


## Пламя над плечами горящего бандита: враг горит, это видно сразу и без HUD.
func _draw_burn_flames() -> void:
	if _burn_time_left <= 0.0:
		return
	var fade: float = clampf(_burn_time_left, 0.0, 1.0)
	for index in range(BURN_FLAME_COUNT):
		var phase: float = _time * 9.0 + float(index) * 2.1
		var sway: float = sin(phase) * 0.4
		var lift: float = clampf(0.72 + 0.3 * sin(phase * 1.7), 0.0, 1.0)
		var base_x: float = (float(index) - float(BURN_FLAME_COUNT - 1) * 0.5) * BURN_FLAME_STEP
		var height: float = BURN_FLAME_HEIGHT * lift
		var half_width: float = BURN_FLAME_WIDTH * 0.5 * (0.85 + sway * 0.3)
		var color: Color = BURN_FLAME_COLORS[index % BURN_FLAME_COLORS.size()]
		color.a = color.a * fade
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(base_x - half_width, 0.0),
				Vector2(base_x + half_width, 0.0),
				Vector2(base_x + sway * 5.0, -height),
			]),
			color
		)


## Полоски над головой: HP, когда ранен, и жёлтая перезарядка чуть выше.
## У Главаря полоска видна всегда, а над ней горит золотая подпись титула.
func _draw_bars() -> void:
	var outline: Color = Global.PAL["outline"]
	if is_boss or hp < max_hp:
		var ratio: float = clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
		var top: Vector2 = Vector2(-HP_BAR_SIZE.x * 0.5, HP_BAR_OFFSET_Y)
		var frame: Rect2 = Rect2(top - Vector2.ONE, HP_BAR_SIZE + Vector2.ONE * 2.0)
		draw_rect(frame, outline)
		draw_rect(Rect2(top, HP_BAR_SIZE), BAR_BACK_COLOR)
		if ratio > 0.0:
			draw_rect(
				Rect2(top, Vector2(HP_BAR_SIZE.x * ratio, HP_BAR_SIZE.y)),
				BAR_HP_COLOR
			)

	if is_boss and not boss_title.is_empty():
		_draw_boss_title(outline)

	if not is_reloading:
		return
	var reload_top: Vector2 = Vector2(
		-HP_BAR_SIZE.x * 0.5,
		HP_BAR_OFFSET_Y - RELOAD_BAR_SIZE.y - RELOAD_BAR_GAP
	)
	var step: float = _reload_step_time()
	var reload_ratio: float = clampf(reload_timer / step, 0.0, 1.0)
	draw_rect(
		Rect2(reload_top - Vector2.ONE, RELOAD_BAR_SIZE + Vector2.ONE * 2.0),
		outline
	)
	draw_rect(Rect2(reload_top, RELOAD_BAR_SIZE), BAR_BACK_COLOR)
	if reload_ratio > 0.0:
		draw_rect(
			Rect2(reload_top, Vector2(RELOAD_BAR_SIZE.x * reload_ratio, RELOAD_BAR_SIZE.y)),
			BAR_RELOAD_COLOR
		)


## Золотая подпись Главаря над полоской HP: титул читается с первого взгляда.
func _draw_boss_title(outline: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var text_size: Vector2 = font.get_string_size(
		boss_title,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		BOSS_TITLE_FONT_SIZE
	)
	var baseline: Vector2 = Vector2(-text_size.x * 0.5, HP_BAR_OFFSET_Y - BOSS_TITLE_GAP)
	var plate: Rect2 = Rect2(
		baseline + Vector2(-2.0, -text_size.y),
		text_size + Vector2(4.0, 2.0)
	)
	draw_rect(plate, Color(outline.r, outline.g, outline.b, 0.78))
	draw_string(
		font,
		baseline,
		boss_title,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		BOSS_TITLE_FONT_SIZE,
		Global.PAL["brass"][0]
	)


## Труп: тёмно-бордовая лужа под плоским силуэтом плаща.
## Швабра стирает всё тело одним множителем _corpse_fade: кровь, контур, плащ,
## светлая полоса и шляпа уходят с пола вместе — труп не остаётся «тенью».
func _draw_dead() -> void:
	if _corpse_fade <= 0.0:
		return
	var fade: float = clampf(_corpse_fade, 0.0, 1.0)
	var outline: Color = _with_alpha(Global.PAL["outline"], fade)
	var coat: Array = Global.PAL["leather"]

	# Лужа кладётся первой: тело должно лежать поверх собственной крови.
	if _corpse_blood_alpha > 0.0:
		_draw_dead_pool(_corpse_blood_alpha)

	var body: Rect2 = Rect2(
		Vector2(-DEAD_BODY_LENGTH, -DEAD_BODY_WIDTH) * 0.5,
		Vector2(DEAD_BODY_LENGTH, DEAD_BODY_WIDTH)
	)
	draw_rect(body.grow(1.0), outline)
	# Плащ — тёмно-коричневая ткань: раньше силуэт заливался barnRed[3], почти
	# совпадавшим с тёмной кровью, и после уборки пола читался как квадрат крови.
	draw_rect(body, _with_alpha(coat[3], fade))
	draw_rect(
		Rect2(body.position, Vector2(body.size.x, DEAD_COAT_HIGHLIGHT)),
		_with_alpha(coat[2], fade)
	)
	# Шляпа слетела вбок — по ней видно, что на полу лежит тело, а не пятно.
	var hat_pos: Vector2 = Vector2(-DEAD_BODY_LENGTH * 0.5 - 6.0, 2.0)
	draw_circle(hat_pos, HEAD_RADIUS * 0.8, outline)
	draw_circle(hat_pos, HEAD_RADIUS * 0.62, _with_alpha(coat[1], fade))


## Кровавое пятно под трупом: два вложенных эллипса гаснут одним множителем alpha.
func _draw_dead_pool(alpha: float) -> void:
	var blood: Array = Global.PAL["blood"]
	var pool_col: Color = blood[3]
	pool_col.a = clampf(pool_col.a, 0.0, 1.0) * alpha
	var core_col: Color = blood[2]
	core_col.a = clampf(core_col.a, 0.0, 1.0) * alpha
	draw_set_transform(DEAD_POOL_OFFSET, 0.0, Vector2(1.0, DEAD_POOL_SQUASH))
	draw_circle(Vector2.ZERO, DEAD_POOL_RADIUS, pool_col)
	draw_circle(Vector2.ZERO, DEAD_POOL_RADIUS * 0.62, core_col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Цвет с общей прозрачностью: тело, кровь и контур стираются одним множителем.
func _with_alpha(color: Color, fade: float) -> Color:
	var faded: Color = color
	faded.a = clampf(color.a, 0.0, 1.0) * fade
	return faded








