class_name Player
extends CharacterBody2D
## Player — герой в top-down стиле под масштаб тайлов 64x64.
## Движение, тактический перекат, замедление в воде и контекстный присед
## перенесены из old_js_reference/js/sim.js; прицел, разброс и упор ствола
## в стену пересчитаны под удвоенный масштаб сцены.

# ==================== СИГНАЛЫ ====================
## Здоровье изменилось: HUD обновляет полосу без опроса каждый кадр.
signal hp_changed(current_hp: int, max_hp_val: int)
## Герой погиб: сцена и HUD показывают плашку смерти.
signal died()

# ==================== КОНСТАНТЫ ====================
## Темп сглаживания разгона и торможения (sim.js: Math.min(1, dt * 14)).
const MOVE_SMOOTH_RATE: float = 14.0
## Замедление в воде: скорость умножается на этот коэффициент.
const WATER_SPEED_MULT: float = 0.62
## Окно Squash & Stretch в начале и в конце переката, сек.
const ROLL_SQUASH_TIME: float = 0.05
## Масштаб «приплюснутого» спрайта на входе и выходе из переката.
const ROLL_SQUASH_SCALE: Vector2 = Vector2(1.15, 0.85)
## Разброс, набегающий при выходе из переката (sim.js: G.CFG.rollEndSpread).
const ROLL_END_SPREAD: float = 0.11
## Смещение корпуса (Lean) в сторону прицела, px.
const LEAN_OFFSET: float = 2.0
## Минимальная скорость для Lean (sim.js: vx^2 + vy^2 > 144).
const LEAN_MIN_SPEED: float = 12.0
## Скорость сглаживания crouch_frac (sim.js: Math.min(1, dt * 13)).
const CROUCH_LERP_RATE: float = 13.0
## crouch_frac, когда герой пригнулся за низким укрытием.
const CROUCH_FULL: float = 1.0
## crouch_frac, когда герой привстаёт, чтобы стрелять поверх кромки (ПКМ).
const CROUCH_PEEK: float = 0.2
## Насколько $TorsoSprite опускается вниз при полном приседе, px.
const CROUCH_TORSO_DROP: float = 2.0
## Радиус поиска низкого укрытия (sim.js: G.CFG.coverDetectDist).
const COVER_DETECT_RADIUS: float = 28.0
## Группа, которой помечается низкое укрытие (PhysicsBody2D).
const LOW_COVER_GROUP: StringName = &"low_cover"
## Мета-флаг низкого укрытия (альтернатива группе).
const LOW_COVER_META: StringName = &"low_cover"
## Группа, по которой HUD и прочие системы находят героя.
const GROUP_PLAYER: StringName = &"player"
## Сколько секунд герой должен простоять на месте до попытки закурить.
const SMOKE_IDLE_DELAY: float = 7.0
## Шанс закурить после выдержки SMOKE_IDLE_DELAY.
const SMOKE_CHANCE: float = 0.5
## Порог «стоит на месте» для курения, px/s (sim.js: vx^2 + vy^2 <= 16).
const SMOKE_IDLE_SPEED: float = 4.0
## Штраф за скорость поворота ствола (sim.js: abs(aimVel) * 0.024).
const SPREAD_SWING_RATE: float = 0.024
## Потолок штрафа за поворот ствола, радианы.
const SPREAD_SWING_MAX: float = 0.14
## Ствол никогда не бывает идеально точным.
const SPREAD_MIN: float = 0.004
## Скорость роста и спада разброса (sim.js: spreadRate 16 / 9).
const SPREAD_GROW_RATE: float = 16.0
const SPREAD_SHRINK_RATE: float = 9.0
## Потолок отношения скорости к шаговой при расчёте разброса на ходу.
const SPREAD_MOVE_RATIO_MAX: float = 1.35
## Маркер героя: ствол 5 px с обводкой 1 px, плечи 20x38 и контур 2 px, px.
const BARREL_WIDTH: float = 5.0
const BARREL_OUTLINE: float = 1.0
const SHOULDER_LENGTH: float = 38.0
const SHOULDER_WIDTH: float = 20.0
const SHOULDER_HIGHLIGHT: float = 3.0
const MARKER_OUTLINE: float = 2.0
## Голова/шляпа: радиус, блик сверху-слева и сжатие в приседе.
const HEAD_RADIUS: float = 11.0
const HEAD_HIGHLIGHT_RADIUS: float = 3.5
const HEAD_HIGHLIGHT_OFFSET: Vector2 = Vector2(-4.0, -4.0)
const HEAD_CROUCH_SCALE: float = 0.15
## Контактная тень: вектор полуденного солнца, отступ, радиус, сжатие, прозрачность.
const SUN_DIRECTION: Vector2 = Vector2(0.58, 0.82)
const SHADOW_OFFSET: float = 8.0
const SHADOW_RADIUS: float = 18.0
const SHADOW_SQUASH: float = 0.62
const SHADOW_ALPHA: float = 0.34
## В приседе герой ниже — тень уезжает под него.
const SHADOW_CROUCH_SCALE: float = 0.72
## Кольцо приседа: порог crouch_frac, радиус, толщина и прозрачность.
const CROUCH_RING_MIN: float = 0.25
const CROUCH_RING_RADIUS: float = 22.0
const CROUCH_RING_WIDTH: float = 2.0
const CROUCH_RING_ALPHA: float = 0.6
## Ствол начинается в 6 px от плеча и отскакивает назад на 6 px за выстрел.
const BARREL_START: float = 6.0
const BARREL_KICK: float = 6.0
## Открытый барабан в руке при перезарядке: радиусы и отступ от корпуса, px.
const RELOAD_CHAMBER_RADIUS: float = 5.0
const RELOAD_CHAMBER_HOLE: float = 1.6
const RELOAD_CHAMBER_OFFSET: float = 16.0
const RELOAD_CHAMBER_FORWARD: float = 4.0
## Свет: радиальная текстура 256x256, параметры фонаря и вспышки дула.
const LIGHT_TEXTURE_SIZE: int = 256
const LANTERN_COLOR: Color = Color(1.0, 0.85, 0.55)
const LANTERN_ENERGY: float = 1.35
const LANTERN_TEXTURE_SCALE: float = 2.2
const LANTERN_FLICKER: float = 0.05
const LANTERN_FLICKER_FAST: float = 0.035
const MUZZLE_FLASH_COLOR: Color = Color(1.0, 0.92, 0.65)
const MUZZLE_FLASH_ENERGY: float = 2.4
const MUZZLE_FLASH_SCALE: float = 1.6
const MUZZLE_FLASH_TIME: float = 0.06
## Тряска камеры: затухание, порог и скорость гашения отскока ствола.
const SHAKE_DECAY: float = 16.0
const SHAKE_THRESHOLD: float = 0.1
const RECOIL_ANIM_DECAY: float = 6.5
## Маска слоя 2 — в запросе укрытий участвуют только низкие укрытия.
const COVER_QUERY_MASK: int = 2
## Сколько секунд лежит погибший герой до автоматического возрождения.
const RESPAWN_DELAY: float = 2.5
## Сколько секунд корпус подсвечивается кровью после попадания.
const HURT_FLASH_TIME: float = 0.25
## Минимальный присед, при котором укрытие реально закрывает корпус.
const COVER_PROTECT_CROUCH: float = 0.35
## Тряска камеры от попадания пули, px.
const HURT_SHAKE: float = 7.5
## Лужа крови под телом: радиус, сжатие и отступ, px.
const DEATH_POOL_RADIUS: float = 22.0
const DEATH_POOL_SQUASH: float = 0.55
const DEATH_POOL_OFFSET: Vector2 = Vector2(2.0, 6.0)
## Лежащий силуэт: длина и толщина «плаща» на земле, px.
const DEATH_BODY_LENGTH: float = 46.0
const DEATH_BODY_WIDTH: float = 20.0
## Группа менеджера эффектов: кровь и всплывающий текст идут через неё, без путей к узлам.
const VFX_GROUP: StringName = &"vfx"
## Отступ всплывающего текста урона над головой, px.
const HURT_TEXT_OFFSET: Vector2 = Vector2(0.0, -24.0)

# ==================== ОГОНЬ ====================
## Период тика горения, сек: три секунды огня дают три отметки урона.
const BURN_TICK_INTERVAL: float = 1.0
## Оранжевый текст ожога: кровь при огне не спавнится, и текст отличает его от пули.
const BURN_TEXT_COLOR: Color = Color(1.0, 0.52, 0.16)
## Перекат сбивает пламя: остаток горения сокращается вдвое.
const ROLL_BURN_MULT: float = 0.5
## Пламя на горящем герое: число язычков у корпуса, их высота, ширина и шаг, px.
const BURN_FLAME_COUNT: int = 3
const BURN_FLAME_HEIGHT: float = 15.0
const BURN_FLAME_WIDTH: float = 5.0
const BURN_FLAME_STEP: float = 9.0
const BURN_FLAME_COLORS: Array[Color] = [
	Color(1.0, 0.42, 0.12, 0.92),
	Color(1.05, 0.7, 0.22, 0.9),
	Color(1.15, 0.9, 0.45, 0.85),
]

# ==================== ШВАБРА ====================
## Вылет швабры от героя до тряпки, радиус захвата пола и частота пыли, px и сек.
const MOP_REACH: float = 44.0
const MOP_SCRUB_RADIUS: float = 48.0
const MOP_DUST_INTERVAL: float = 0.14
## Укрытие прямоугольное: для него дистанция считается до кромки, а не до центра.
const MOP_COVER_SCRUB_RADIUS: float = 34.0
## Труп лежит силуэтом 46x20: кровь выходит за корпус, поэтому радиус захвата больше.
const MOP_CORPSE_SCRUB_RADIUS: float = 56.0
## Размах тряпки из стороны в сторону, радианы, и темп анимации мытья.
const MOP_SCRUB_SWING: float = 0.45
const MOP_ANIM_RATE: float = 14.0
## Черенок начинается у плеч; тряпка — пушистый серый ком на конце, px.
const MOP_HANDLE_START: float = 12.0
const MOP_HANDLE_WIDTH: float = 3.0
const MOP_CLOTH_RADIUS: float = 6.0
## Группы пола: лужи крови, осколки стреляемой утвари и тела убитых убираются шваброй.
const BLOOD_PUDDLE_GROUP: StringName = &"blood_puddles"
const SHOOTABLE_PROP_GROUP: StringName = &"shootable_props"
const BANDIT_GROUP: StringName = &"bandits"

# ==================== БОКС ====================
## Скорость шага в боксёрской стойке: кулаки не отягощают героя так, как ствол на фокусе.
const BOXING_STANCE_SPEED: float = 165.0
## Полный замах удара: _punch_anim падает с 1.0 до 0.0 за это время, сек.
const PUNCH_ANIM_TIME: float = 0.20
## Рывок корпуса вперёд в момент удара, px/s (масштабируется компенсацией слоу-мо).
const PUNCH_LUNGE: float = 140.0
## Геометрия кулаков: радиус, вынос вперёд и развод в стороны, px.
## Опущенные кулаки висят по бокам плеч, вне круга шляпы, чтобы не спорить с головой.
const FIST_RADIUS: float = 5.0
const FIST_IDLE_FORWARD: float = 10.0
const FIST_IDLE_SPREAD: float = 13.0
const FIST_STANCE_FORWARD: float = 18.0
const FIST_STANCE_SPREAD: float = 10.0
const FIST_PUNCH_FORWARD: float = 18.0
const FIST_SWAY_AMOUNT: float = 1.2
## Поворот корпуса в момент удара: бьющее плечо уходит вперёд, радианы.
const FIST_TWIST: float = 0.10

# ==================== ТАКТИЧЕСКАЯ КАМЕРА ====================
## Мёртвая зона вокруг центра экрана: в ней камера стоит ровно, прицел не дрожит.
const CAM_DEADZONE: float = 55.0
## Экранная дистанция курсора, на которой смещение выходит на максимум, px.
const CAM_CURSOR_MAX_DIST: float = 360.0
## Максимальное смещение камеры в обычном режиме и с фокусом (ПКМ), px.
const CAM_OFFSET_NORMAL: float = 120.0
const CAM_OFFSET_FOCUS: float = 175.0
## Доля направления ствола в гибридном векторе смещения: курсор ведёт, ствол поправляет.
const CAM_AIM_BLEND: float = 0.25
## Множители смещения: у стены камера прижимается, в приседе смотрит ближе.
const CAM_WALL_MULT: float = 0.5
const CAM_CROUCH_MULT: float = 0.78
## Темп экспоненциального сглаживания смещения камеры.
const CAM_SMOOTH_RATE: float = 8.5

# ==================== ЭКСПОРТ ====================
## Максимальный запас здоровья героя.
@export var max_hp: int = 100
## Скорость шага под тайл 64x64, px/s.
@export var walk_speed: float = 220.0
## Скорость шага с зажатой ПКМ (фокус), px/s.
@export var focus_speed: float = 130.0
## Скорость шага с открытым барабаном/окном подачи, px/s.
@export var reload_speed: float = 110.0
## Скорость спринта по Shift, px/s.
@export var sprint_speed: float = 310.0
## Разрешён ли спринт по Shift.
@export var can_sprint: bool = true
## Скорость рывка во время переката, px/s.
@export var roll_speed: float = 420.0
## Длительность переката по Space, сек.
@export var roll_dur: float = 0.26
## Пауза между перекатами, сек.
@export var roll_cooldown: float = 0.45
## Герой находится в воде (брод, лужи): скорость шага падает на 38%.
## Выставляется извне зонами воды.
@export var in_water: bool = false
## Автопоиск низких укрытий физическим запросом (можно отключить и вести вручную).
@export var detect_low_cover: bool = true

# ==================== ПРИЦЕЛ И РАЗБРОС ====================
## Текущий угол ствола после пружинного сглаживания, радианы.
var aim_angle: float = 0.0
## Скорость изменения угла ствола, рад/с: нужна и отдаче, и штрафу за поворот.
var aim_vel: float = 0.0
## Куда игрок навёл мышь — цель для пружины наведения.
var target_angle: float = 0.0
## Зажата ли ПКМ; выставляет WeaponController через _unhandled_input.
var is_focusing: bool = false
## Текущий разброс оружия, радианы. Используется пулей и прицелом.
var current_spread: float = 0.044
## Накопленный «блум» от выстрелов, радианы.
var bloom: float = 0.0
## Ствол упёрся в стену: стрелять нельзя.
var wall_blocked: bool = false
## Длина ствола активного оружия, px.
var barrel_len: float = 38.0
## Зона проверки упора ствола в стену, px.
var wall_check_len: float = 44.0
## Вес оружия — делитель жёсткости пружины наведения.
var weapon_weight: float = 1.18
## Пружина и демпфирование наведения конкретного ствола.
var weapon_spring_k: float = 162.0
var weapon_damping: float = 15.2
## Параметры разброса активного оружия.
var base_spread: float = 0.044
var move_spread: float = 0.098
var focus_mult: float = 0.46
var bloom_per_shot: float = 0.075
var bloom_decay: float = 0.14
var max_spread: float = 0.28
## Паспорт активного оружия (для визуала и отладки).
var current_weapon: Dictionary = {}

# ==================== СОСТОЯНИЕ ====================
## Идёт ли перекат.
var is_rolling: bool = false
## Идёт ли перезарядка — выставляет WeaponController.
var is_reloading: bool = false
## Герой курит: только в полном простое и с пустой левой рукой.
var is_smoking: bool = false
## Плавный коэффициент приседа: 0 — полный рост, 1 — пригнулся.
var crouch_frac: float = 0.0
## Рядом есть низкое укрытие, за которым можно присесть.
var near_low_cover: bool = false
## Тело низкого укрытия рядом с героем (null, если рядом пусто).
var active_cover_body: PhysicsBody2D = null
## Секунды полного покоя для попытки закурить.
var idle_timer: float = 0.0
## Сколько осталось до конца переката, сек.
var roll_time_left: float = 0.0
## Сколько осталось до готовности следующего переката, сек.
var roll_cooldown_left: float = 0.0
## Направление текущего переката (единичный вектор).
var roll_direction: Vector2 = Vector2.ZERO
## Текущее здоровье героя.
var hp: int = 100
## Герой погиб: движение, стрельба и перекат заблокированы до возрождения.
var is_dead: bool = false

# ==================== СЛУЖЕБНОЕ ====================
## Остаток красной подсветки корпуса после попадания, сек.
var _hurt_flash_timer: float = 0.0
## Остаток лежания до автоматического возрождения, сек.
var _respawn_timer: float = 0.0
## Точка старта: на неё герой возвращается после смерти.
var _spawn_position: Vector2 = Vector2.ZERO
## Позиция корпуса из сцены — от неё считаются Lean и присед.
var _torso_base_position: Vector2 = Vector2.ZERO
## Направление ввода, зафиксированное в текущем физическом кадре.
var _input_dir: Vector2 = Vector2.ZERO
## Горение: остаток секунд, таймер до следующего тика и урон одного тика.
var _burn_time_left: float = 0.0
var _burn_tick_timer: float = 0.0
var _burn_tick_damage: int = 8
## Переиспользуемый круг запроса для поиска укрытий (без аллокаций в кадре).
var _cover_shape: CircleShape2D = CircleShape2D.new()
## Переиспользуемые параметры физического запроса укрытий.
var _cover_query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
## Сила тряски камеры, px: гасится экспонентом каждый физический кадр.
var _shake_mag: float = 0.0
## Сглаженное тактическое смещение камеры к курсору и стволу, px.
var _aim_cam_offset: Vector2 = Vector2.ZERO
## Текущий случайный сдвиг тряски: складывается со смещением прицеливания.
var _shake_offset: Vector2 = Vector2.ZERO
## Анимация отскока ствола: 1 сразу после выстрела, 0 — ствол на месте.
var _recoil_kick_anim: float = 0.0
## Остаток вспышки дула, сек.
var _flash_time_left: float = 0.0
## Внутренние часы мерцания фонаря.
var _time: float = 0.0
## Радиальная текстура для всех источников света героя.
var _radial_texture: GradientTexture2D = null
## Вспышка дула — создаётся кодом внутри $Muzzle.
var _muzzle_flash_light: PointLight2D = null
## Анимация мытья шваброй: фаза качания тряпки и остаток до следующего облачка пыли.
var _mop_anim_time: float = 0.0
var _mop_dust_timer: float = 0.0
## Анимация удара кулаком: 1.0 сразу после удара, 0.0 — кулак вернулся в стойку.
var _punch_anim: float = 0.0
## Бьющая рука: -1 левая, +1 правая. Чередуется в WeaponController.
var _punch_hand: int = 1

# ==================== УЗЛЫ СЦЕНЫ ====================
@onready var _shadow_sprite: Sprite2D = $ShadowSprite
@onready var _legs_sprite: Sprite2D = $LegsSprite
@onready var _torso_sprite: Sprite2D = $TorsoSprite
@onready var _muzzle: Marker2D = $Muzzle
@onready var _wall_check_ray: RayCast2D = $WallCheckRay
@onready var _lantern_light: PointLight2D = $LanternLight
@onready var _camera: Camera2D = $Camera2D


func _ready() -> void:
	# Top-down: без гравитации и «пола», движение строго по плоскости.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group(GROUP_PLAYER)
	_spawn_position = global_position
	_apply_pending_spawn()
	# Здоровье переживает переход между сценами: герой появляется раненым, но живым.
	hp = clampi(Global.player_hp, 1, max_hp)
	Global.player_hp = hp
	_torso_base_position = _torso_sprite.position
	# Заглушки уходят под собственную отрисовку героя: ствол, барабан и контур приседа
	# рисуются в _draw и должны читаться поверх спрайтов.
	_shadow_sprite.z_index = -2
	_legs_sprite.z_index = -1
	_torso_sprite.z_index = -1
	_wall_check_ray.enabled = true
	_cover_shape.radius = COVER_DETECT_RADIUS
	_cover_query.shape = _cover_shape
	_cover_query.collide_with_bodies = true
	_cover_query.collide_with_areas = false
	_cover_query.exclude = [get_rid()]
	_cover_query.collision_mask = COVER_QUERY_MASK
	_radial_texture = _create_radial_texture()
	_setup_lantern()
	_setup_muzzle_flash()
	_sync_lantern()


func _physics_process(delta: float) -> void:
	# В слоу-мо герой действует быстрее мира: компенсация растягивает его собственное время.
	var comp: float = Global.get_player_time_comp()
	var p_delta: float = delta * comp
	# Камера обновляется первой: при открытом меню и смерти она плавно возвращается в центр.
	_update_camera(p_delta)
	if is_dead:
		_tick_death(p_delta)
		return
	# Модальный блок UI забирает управление: герой стоит, прицел не крутится.
	if Global.ui_modal_open:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	# Огонь не ждёт: горение тикает даже со шваброй в руках.
	_tick_burn(p_delta)
	# Со шваброй руки заняты: герой ходит без штрафов прицела и моет пол вместо стрельбы.
	if Global.has_mop_equipped:
		_update_mop_process(p_delta)
		return

	_input_dir = _read_move_input()

	_hurt_flash_timer = maxf(0.0, _hurt_flash_timer - p_delta)
	_update_roll_timers(p_delta)
	_update_movement(p_delta, comp)
	_update_cover_detection()
	_update_aim(p_delta)
	_update_spread(p_delta, comp)
	_update_wall_check()
	_update_crouch(p_delta)
	_apply_sprite_pose()
	_update_smoking(p_delta)
	_update_punch_anim(p_delta)
	_time += p_delta
	_update_lights(p_delta)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	# Пока открыт диалог или магазин, перекат и фонарь не срабатывают.
	if Global.ui_modal_open:
		return
	var code: Key = key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
	if is_dead:
		# Лежащий герой слушает только возрождение: остальные клавиши боя бессмысленны.
		if code == KEY_R:
			respawn()
		return
	match code:
		KEY_SPACE:
			try_roll()
		KEY_F:
			toggle_lantern()
		KEY_Q:
			_toggle_slowmo_from_input()
		KEY_V:
			_drink_bottle_from_input()


## Геометрический маркер героя: контактная тень, плечи, голова, ствол и барабан.
## Заглушки-спрайты скрыты, поэтому весь силуэт живёт здесь и читается поверх пола.
func _draw() -> void:
	if is_dead:
		_draw_dead_body()
		return
	_draw_contact_shadow()
	if crouch_frac > CROUCH_RING_MIN:
		_draw_crouch_ring()
	_draw_shoulders()
	_draw_head()
	_draw_burn_flames()
	# Швабра занимает обе руки: ствол поверх неё не рисуется.
	if Global.has_mop_equipped:
		_draw_mop()
	elif str(current_weapon.get("id", "")) == "fists":
		# Кулаки не рисуются дулом: у них своя пара рук и боксёрская стойка.
		_draw_fists()
	else:
		_draw_barrel()
	if is_reloading:
		_draw_reload_chamber()

# ==================== ПУБЛИЧНЫЙ API ====================

## Переключает фонарь в руке и синхронизирует свет с Global.lantern_held.
## С фонарём в левой руке курение жёстко запрещено.
func toggle_lantern() -> void:
	Global.lantern_held = not Global.lantern_held
	_sync_lantern()
	if Global.lantern_held:
		_stop_smoking()


## Пробует начать перекат. Возвращает true, если перекат начался.
func try_roll() -> bool:
	if is_dead or is_rolling or roll_cooldown_left > 0.0:
		return false
	# Со шваброй в руках не кувыркаются: черенок занимает обе руки.
	if Global.has_mop_equipped:
		return false

	_stop_smoking()

	# Направление — вектор ввода; без ввода перекат идёт по линии прицела (как в sim.js).
	var dir: Vector2 = _read_move_input()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT.rotated(aim_angle)
	roll_direction = dir.normalized()
	roll_time_left = roll_dur
	roll_cooldown_left = roll_cooldown
	is_rolling = true
	# Перекат сбивает пламя: остаток горения сокращается вдвое (стоп-дроп-ролл).
	if _burn_time_left > 0.0:
		_burn_time_left *= ROLL_BURN_MULT
	return true


## Можно ли сейчас закурить: пустая левая рука, полный покой и никаких действий.
func can_smoke() -> bool:
	if is_dead or Global.lantern_held or Global.has_mop_equipped:
		return false
	if is_rolling or is_reloading or is_focusing:
		return false
	return velocity.length() <= SMOKE_IDLE_SPEED


## Укрытие, которое реально закрывает корпус от выстрела из shot_origin. Пуля спрашивает
## об этом саму цель: защита зависит и от приседа, и от геометрии ящика.
func get_protecting_cover(shot_origin: Vector2) -> DestructibleCover:
	if is_dead or is_rolling or is_focusing:
		return null
	if crouch_frac < COVER_PROTECT_CROUCH:
		return null
	var cover: DestructibleCover = active_cover_body as DestructibleCover
	if cover == null:
		return null
	if cover.blocks_segment(shot_origin, global_position):
		return cover
	return null


## Получает урон пулей. Перекат даёт неуязвимость, присед за ящиком — защиту сверху.
func take_damage(amount: int, hit_dir: Vector2) -> void:
	if is_dead or is_rolling:
		return
	if amount <= 0:
		return
	hp = maxi(0, hp - amount)
	Global.player_hp = hp
	_hurt_flash_timer = HURT_FLASH_TIME
	shake_camera(HURT_SHAKE)
	hp_changed.emit(hp, max_hp)

	var vfx: VfxManager = _vfx()
	if vfx != null:
		vfx.spawn_blood_vfx(global_position, hit_dir, hp <= 0)
		vfx.spawn_blood_puddle(global_position, hp <= 0)
		vfx.spawn_float_text(global_position + HURT_TEXT_OFFSET, "-%d" % amount, Global.PAL["blood"][0])

	if hp > 0:
		return
	is_dead = true
	# Мёртвому герою замедление не нужно: мир обязан вернуться к обычному ходу.
	Global.stop_slowmo()
	_respawn_timer = RESPAWN_DELAY
	velocity = Vector2.ZERO
	is_rolling = false
	roll_time_left = 0.0
	died.emit()


## Возрождение на точке старта с полным здоровьем и сброшенным разбросом.
func respawn() -> void:
	is_dead = false
	hp = max_hp
	Global.player_hp = hp
	global_position = _spawn_position
	velocity = Vector2.ZERO
	bloom = 0.0
	is_rolling = false
	roll_time_left = 0.0
	_hurt_flash_timer = 0.0
	_respawn_timer = 0.0
	crouch_frac = 0.0
	_burn_time_left = 0.0
	_burn_tick_timer = 0.0
	hp_changed.emit(hp, max_hp)


## Полное лечение: койка в салуне и аптечка возвращают героя в строй.
func heal_full() -> void:
	hp = max_hp
	Global.player_hp = hp
	# Огонь тушат вместе с лечением: герой встаёт с койки целым.
	_burn_time_left = 0.0
	_burn_tick_timer = 0.0
	hp_changed.emit(hp, max_hp)


## Поджог героя: огонь в упор и горящие пятна на полу. Перекат пламя только сбивает.
func apply_burn(duration: float, tick_damage: int) -> void:
	if is_dead or is_rolling or duration <= 0.0:
		return
	var fresh: bool = _burn_time_left <= 0.0
	_burn_time_left = maxf(_burn_time_left, duration)
	_burn_tick_damage = maxi(_burn_tick_damage, tick_damage)
	if fresh:
		_burn_tick_timer = BURN_TICK_INTERVAL
	queue_redraw()


## Огонь: урон без крови — герой не должен тонуть в лужах от собственного пламени.
func apply_fire_damage(amount: int) -> void:
	if is_dead or is_rolling or amount <= 0:
		return
	hp = maxi(0, hp - amount)
	Global.player_hp = hp
	_hurt_flash_timer = HURT_FLASH_TIME
	hp_changed.emit(hp, max_hp)
	var vfx: VfxManager = _vfx()
	if vfx != null:
		vfx.spawn_float_text(global_position + HURT_TEXT_OFFSET, "-%d" % amount, BURN_TEXT_COLOR)
		vfx.spawn_burn_tick_vfx(global_position)
	queue_redraw()
	if hp > 0:
		return
	is_dead = true
	# Огонь добил героя: слоу-мо гасится, мир не остаётся на 0.40x.
	Global.stop_slowmo()
	_respawn_timer = RESPAWN_DELAY
	velocity = Vector2.ZERO
	is_rolling = false
	roll_time_left = 0.0
	died.emit()


## Тики горения: пока герой горит, огонь снимает здоровье раз в секунду.
func _tick_burn(delta: float) -> void:
	if _burn_time_left <= 0.0:
		return
	_burn_time_left = maxf(0.0, _burn_time_left - delta)
	_burn_tick_timer -= delta
	if _burn_tick_timer > 0.0:
		return
	_burn_tick_timer = BURN_TICK_INTERVAL
	apply_fire_damage(_burn_tick_damage)


## Применяет параметры ствола к пружине наведения, разбросу и упору в стену.
func set_weapon_definition(w_def: Dictionary) -> void:
	current_weapon = w_def
	barrel_len = float(w_def.get("barrel_len", 38.0))
	wall_check_len = float(w_def.get("wall_check_len", 44.0))
	weapon_weight = maxf(0.3, float(w_def.get("weight", 1.0)))
	weapon_spring_k = float(w_def.get("spring_k", 162.0))
	weapon_damping = float(w_def.get("damping", 15.2))
	base_spread = float(w_def.get("base_spread", 0.055))
	move_spread = float(w_def.get("move_spread", 0.1))
	focus_mult = float(w_def.get("focus_mult", 1.0))
	bloom_per_shot = float(w_def.get("bloom_per_shot", 0.07))
	bloom_decay = float(w_def.get("bloom_decay", 0.13))
	max_spread = float(w_def.get("max_spread", 0.30))
	current_spread = clampf(current_spread, SPREAD_MIN, max_spread)
	bloom = minf(bloom, max_spread)
	# Смена оружия гасит инерцию наведения, иначе ствол «долетает» от прошлого баланса.
	aim_vel *= 0.35


## Отдача ствола вверх со случайным боковым уводом (sim.js: executeShot).
## В слоу-мо отдача мягче: множитель послушности гасит увод и рывок прицела.
func apply_recoil(kick: float) -> void:
	var direction: float = -1.0 if randf() < 0.5 else 1.0
	direction *= randf_range(0.75, 1.25)
	var recoil_mult: float = Global.phys_recoil * Global.get_slowmo_handling_mult()
	aim_angle = _norm_angle(aim_angle + direction * kick * recoil_mult * 0.42)
	aim_vel += direction * kick * recoil_mult * 16.0


## Добавляет «блум» после выстрела, не превышая потолок разброса ствола.
func add_bloom(amount: float, max_sp: float) -> void:
	var bloom_add: float = amount * Global.get_slowmo_handling_mult()
	bloom = minf(max_sp, bloom + bloom_add * Global.phys_recoil)


## Глобальная позиция дула — единственная точка, из которой летят пули.
func get_muzzle_position() -> Vector2:
	return _muzzle.global_position


## Единичный вектор реального направления ствола.
func get_aim_direction() -> Vector2:
	return Vector2.RIGHT.rotated(aim_angle)


## Встряхивает камеру. Сила не суммируется: очередь выстрелов не должна «залипать».
func shake_camera(amount: float) -> void:
	_shake_mag = maxf(_shake_mag, amount)


## Вспышка дула на 0.06 сек и отскок ствола — зовёт WeaponController в момент выстрела.
func trigger_muzzle_flash() -> void:
	_recoil_kick_anim = 1.0
	_flash_time_left = MUZZLE_FLASH_TIME
	if _muzzle_flash_light == null:
		return
	_muzzle_flash_light.visible = true


## Боксёрская стойка: кулаки подняты, ЛКМ бьёт только в ней (ПКМ держит стойку).
func is_in_boxing_stance() -> bool:
	if is_dead or Global.has_mop_equipped or not is_focusing:
		return false
	return str(current_weapon.get("id", "")) == "fists"


## Запускает замах удара: бьющая рука чередуется, корпус делает лёгкий рывок вперёд.
func trigger_punch(hand: int) -> void:
	_punch_hand = -1 if hand < 0 else 1
	_punch_anim = 1.0
	# Рывок масштабируется компенсацией: в слоу-мо шаг вперёд остаётся резким.
	velocity += Vector2.RIGHT.rotated(aim_angle) * PUNCH_LUNGE * Global.get_player_time_comp()
	queue_redraw()

# ==================== ВВОД ====================

## Направление движения по WASD / стрелкам (единичный вектор или Vector2.ZERO).
func _read_move_input() -> Vector2:
	var dir: Vector2 = Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		dir.y += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if dir == Vector2.ZERO:
		return Vector2.ZERO
	return dir.normalized()


## Зажат ли Shift (левый или правый).
func _is_shift_held() -> bool:
	return Input.is_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_SHIFT)


## Бежит ли герой: спринт зажат, есть направление и не зажата ПКМ.
## С открытым барабаном/окном подачи руки заняты — спринт запрещён.
func _is_sprinting() -> bool:
	if not can_sprint or is_focusing or is_reloading:
		return false
	return _input_dir != Vector2.ZERO and _is_shift_held()


## [Q]: тактическое замедление. Со шваброй клавиша принадлежит уборке, а не слоу-мо.
func _toggle_slowmo_from_input() -> void:
	if Global.has_mop_equipped:
		return
	if not Global.slowmo_unlocked:
		var steel: Array = Global.PAL["steelLight"]
		var gray: Color = steel[2]
		_popup_text("СЛОУ-МО ПОКА ЗАКРЫТО", gray)
		get_viewport().set_input_as_handled()
		return
	var ok: bool = Global.toggle_slowmo()
	if not ok:
		var blood: Array = Global.PAL["blood"]
		var red: Color = blood[0]
		_popup_text("СЛОУ-МО НА ОТКАТЕ", red)
	get_viewport().set_input_as_handled()


## [V]: глоток из переносной бутылки — откат слоу-мо сокращается, заряд возвращается раньше.
func _drink_bottle_from_input() -> void:
	var res: Dictionary = Global.drink_carried_bottle()
	if bool(res.get("ok", false)):
		var brass: Array = Global.PAL["brass"]
		var gold: Color = brass[0]
		_popup_text("ГЛОТОК! ОТКАТ -%d%%" % int(res.get("cut_pct", 50)), gold)
	else:
		var blood: Array = Global.PAL["blood"]
		var red: Color = blood[0]
		var text: String = "СЛОУ-МО УЖЕ ГОТОВО"
		if Global.carried_bottle_tier.is_empty():
			text = "НЕТ БУТЫЛКИ (СКЛАД В САЛУНЕ)"
		_popup_text(text, red)
	get_viewport().set_input_as_handled()


## Отклик горячих клавиш над героем: игрок видит результат, не глядя на HUD.
func _popup_text(text: String, color: Color) -> void:
	var vfx: VfxManager = _vfx()
	if vfx == null:
		return
	vfx.spawn_float_text(global_position + HURT_TEXT_OFFSET, text, color)

# ==================== ДВИЖЕНИЕ ====================

func _update_movement(delta: float, comp: float) -> void:
	if is_rolling:
		# Во время переката ввод игнорируется: рывок строго по roll_direction.
		velocity = roll_direction * roll_speed * comp
		move_and_slide()
		return

	var speed: float = walk_speed
	# Приоритет скоростей: перезарядка перебивает спринт и фокус — с открытым
	# барабаном герой идёт медленнее всего, зато не теряет контроль над прицелом.
	if is_reloading:
		speed = reload_speed
	elif _is_sprinting():
		speed = sprint_speed
	elif is_focusing:
		# Боксёрская стойка не сковывает шаг: кулаки легче любого ствола.
		speed = BOXING_STANCE_SPEED if is_in_boxing_stance() else focus_speed
	if in_water:
		speed *= WATER_SPEED_MULT

	# Компенсация слоу-мо: целевая скорость выше, чтобы в замедленном мире шаг остался живым.
	var target: Vector2 = _input_dir * speed * comp
	velocity = velocity.lerp(target, minf(1.0, delta * MOVE_SMOOTH_RATE))
	move_and_slide()


func _update_roll_timers(delta: float) -> void:
	if roll_cooldown_left > 0.0:
		roll_cooldown_left = maxf(0.0, roll_cooldown_left - delta)
	if not is_rolling:
		return
	roll_time_left = maxf(0.0, roll_time_left - delta)
	if roll_time_left > 0.0:
		return
	is_rolling = false
	# Выход из переката стоит точности — как в sim.js (rollEndSpread).
	bloom = minf(max_spread, bloom + ROLL_END_SPREAD)

# ==================== ПРИЦЕЛ ====================

func _update_aim(delta: float) -> void:
	target_angle = global_position.angle_to_point(get_global_mouse_position())
	_step_aim_spring(delta, 1.0)


## Пружина наведения ствола (sim.js: stepAimSpring) — два подшага по delta * 0.5.
## В слоу-мо инерция гасится множителем послушности: ствол слушается прицела резче.
func _step_aim_spring(delta: float, rate_scale: float) -> void:
	var handling: float = Global.get_slowmo_handling_mult()
	var inertia: float = maxf(0.01, Global.phys_inertia * handling)
	var spring_mul: float = maxf(0.05, Global.phys_spring) * rate_scale
	var mass: float = weapon_weight * inertia
	var eff_k: float = weapon_spring_k / mass * spring_mul
	var eff_damp: float = weapon_damping / sqrt(mass) / sqrt(maxf(0.25, spring_mul))
	var sub_dt: float = delta * 0.5
	for _step in range(2):
		var diff: float = _angle_diff(aim_angle, target_angle)
		var acc: float = diff * eff_k - aim_vel * eff_damp
		aim_vel += acc * sub_dt
		aim_angle = _norm_angle(aim_angle + aim_vel * sub_dt)


## Динамический разброс (sim.js: baseSpread + moveSpread + bloom + swingPenalty).
func _update_spread(delta: float, comp: float) -> void:
	bloom = maxf(0.0, bloom - bloom_decay * delta)

	# Скорость героя в слоу-мо выше: делим на компенсированную шаговую, иначе штраф ложный.
	var move_ratio: float = clampf(
		velocity.length() / maxf(1.0, walk_speed * comp),
		0.0,
		SPREAD_MOVE_RATIO_MAX
	)
	var focus_factor: float = 1.0
	if is_focusing and not is_reloading:
		focus_factor = focus_mult
	var swing_penalty: float = minf(SPREAD_SWING_MAX, absf(aim_vel) * SPREAD_SWING_RATE)

	var raw_spread: float = (base_spread + move_ratio * move_spread) * focus_factor
	raw_spread += bloom + swing_penalty
	var target_spread: float = clampf(raw_spread, SPREAD_MIN, max_spread)
	var rate: float = SPREAD_GROW_RATE if target_spread > current_spread else SPREAD_SHRINK_RATE
	current_spread = lerpf(current_spread, target_spread, minf(1.0, delta * rate))


## Упор ствола в стену: луч крутится вместе с прицелом, дуло едет к срезу ствола.
func _update_wall_check() -> void:
	_wall_check_ray.rotation = aim_angle
	_wall_check_ray.target_position = Vector2(wall_check_len + 10.0, 0.0)
	_wall_check_ray.force_raycast_update()

	var blocked: bool = _wall_check_ray.is_colliding()
	# Из-за низкого укрытия стреляют поверх кромки: своё укрытие не считается стеной.
	if blocked and is_focusing and active_cover_body != null:
		if _wall_check_ray.get_collider() == active_cover_body:
			blocked = false
	wall_blocked = blocked

	_muzzle.position = Vector2.RIGHT.rotated(aim_angle) * barrel_len
	_muzzle.rotation = aim_angle

# ==================== УКРЫТИЯ ====================

## Ищет ближайшее низкое укрытие — PhysicsBody2D в группе или с метой "low_cover".
func _update_cover_detection() -> void:
	if not detect_low_cover:
		return

	_cover_query.transform = Transform2D(0.0, global_position)
	var hits: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(_cover_query, 8)

	var found: PhysicsBody2D = null
	var best_distance: float = INF
	for hit in hits:
		var body: PhysicsBody2D = hit.get("collider") as PhysicsBody2D
		if body == null or not _is_low_cover(body):
			continue
		# Расстояние до центра тела — дешёвый и стабильный критерий близости.
		var distance: float = global_position.distance_squared_to(body.global_position)
		if distance < best_distance:
			best_distance = distance
			found = body

	active_cover_body = found
	near_low_cover = found != null


## Является ли тело низким укрытием (группа "low_cover" или мета "low_cover").
func _is_low_cover(body: PhysicsBody2D) -> bool:
	if body.is_in_group(LOW_COVER_GROUP):
		return true
	return bool(body.get_meta(LOW_COVER_META, false))

# ==================== ПРИСЕД ====================

## Метод приседа обновляет только crouch_frac: сам присед рисуется кольцом.
func _update_crouch(delta: float) -> void:
	var target: float = 0.0
	# За укрытием не приседают на бегу и во время переката.
	if near_low_cover and not is_rolling and not _is_sprinting():
		# ПКМ: привстаём, чтобы стрелять поверх низкой кромки укрытия.
		target = CROUCH_PEEK if is_focusing else CROUCH_FULL
	crouch_frac = lerpf(crouch_frac, target, minf(1.0, delta * CROUCH_LERP_RATE))

# ==================== ШВАБРА ====================

## Ходьба и мытьё со шваброй: прицел идёт прямо за курсором, без пружины и упора в стену.
## ЛКМ ведёт тряпку по полу, пыль и уборка живут в точке вылета швабры.
func _update_mop_process(delta: float) -> void:
	_stop_smoking()
	_hurt_flash_timer = maxf(0.0, _hurt_flash_timer - delta)
	_update_roll_timers(delta)
	_input_dir = _read_move_input()
	target_angle = global_position.angle_to_point(get_global_mouse_position())
	aim_angle = target_angle
	aim_vel = 0.0
	wall_blocked = false
	# Швабра не мешает шагу: ни фокус, ни открытый барабан не замедляют героя.
	velocity = velocity.lerp(_input_dir * walk_speed, minf(1.0, delta * MOVE_SMOOTH_RATE))
	move_and_slide()

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_mop_anim_time += delta * MOP_ANIM_RATE
		_mop_dust_timer -= delta
		var sweep_angle: float = aim_angle + sin(_mop_anim_time) * MOP_SCRUB_SWING
		var tip_pos: Vector2 = global_position + Vector2.from_angle(sweep_angle) * MOP_REACH
		if _mop_dust_timer <= 0.0:
			_mop_dust_timer = MOP_DUST_INTERVAL
			var vfx: VfxManager = _vfx()
			if vfx != null:
				vfx.spawn_dust_puff(tip_pos)
		_scrub_area_at(tip_pos, delta)
	else:
		_mop_anim_time = 0.0

	_apply_sprite_pose()
	_time += delta
	_update_lights(delta)
	queue_redraw()


## Тряпка чистит всё, что лежит под ней: лужи крови, осколки утвари, груды досок
## и кровавые пятна под трупами бандитов — после уборки пол остаётся чистым.
func _scrub_area_at(tip_pos: Vector2, delta: float) -> void:
	if not is_inside_tree():
		return
	var groups: Array[StringName] = [
		BLOOD_PUDDLE_GROUP,
		SHOOTABLE_PROP_GROUP,
		LOW_COVER_GROUP,
		BANDIT_GROUP,
	]
	for group_name in groups:
		for entry in get_tree().get_nodes_in_group(group_name):
			var node_ref: Variant = entry
			if not is_instance_valid(node_ref):
				continue
			var target: Node2D = node_ref as Node2D
			if target == null or not target.has_method("scrub_with_mop"):
				continue
			if group_name == LOW_COVER_GROUP:
				# Укрытие прямоугольное: дистанция считается до его кромки, а не до центра.
				var cover: DestructibleCover = target as DestructibleCover
				if cover == null or cover._distance_to_rect(tip_pos) > MOP_COVER_SCRUB_RADIUS:
					continue
			elif group_name == BANDIT_GROUP:
				# Труп: пятно крови лежит шире силуэта, поэтому тряпка достаёт дальше.
				if target.global_position.distance_to(tip_pos) > MOP_CORPSE_SCRUB_RADIUS:
					continue
			elif target.global_position.distance_to(tip_pos) > MOP_SCRUB_RADIUS:
				continue
			target.call("scrub_with_mop", delta)

# ==================== БОКС ====================

## Замах удара дотлевает за PUNCH_ANIM_TIME: кулак возвращается в стойку сам.
func _update_punch_anim(delta: float) -> void:
	if _punch_anim <= 0.0:
		return
	_punch_anim = maxf(0.0, _punch_anim - delta / PUNCH_ANIM_TIME)

# ==================== ВИЗУАЛ ====================

## Контактная тень: овал, сдвинутый по полуденному солнцу; в приседе тень короче.
func _draw_contact_shadow() -> void:
	var crouch_pull: float = 1.0 - crouch_frac * (1.0 - SHADOW_CROUCH_SCALE)
	var offset: Vector2 = SUN_DIRECTION * SHADOW_OFFSET * crouch_pull
	var outline: Color = Global.PAL["outline"]
	draw_set_transform(offset, 0.0, Vector2(1.0, SHADOW_SQUASH))
	draw_circle(Vector2.ZERO, SHADOW_RADIUS, Color(outline.r, outline.g, outline.b, SHADOW_ALPHA))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Кольцо приседа: латунный обод показывает, что герой реально сидит за кромкой.
func _draw_crouch_ring() -> void:
	var brass: Array = Global.PAL["brass"]
	var color: Color = brass[2]
	color.a = CROUCH_RING_ALPHA * clampf(crouch_frac, 0.0, 1.0)
	draw_arc(Vector2.ZERO, CROUCH_RING_RADIUS, 0.0, TAU, 28, color, CROUCH_RING_WIDTH, true)


## Пламя у корпуса горящего героя: опасность огня видна без взгляда на полосу HP.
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


## Плечи-корпус 20x38 вдоль прицела: контур 2 px, ткань плаща и блик на спине.
func _draw_shoulders() -> void:
	var cloth: Array = Global.PAL["cloth"]
	var outline: Color = Global.PAL["outline"]
	var squash: Vector2 = _roll_sprite_scale()
	var body: Rect2 = Rect2(
		Vector2(-SHOULDER_LENGTH, -SHOULDER_WIDTH) * 0.5,
		Vector2(SHOULDER_LENGTH, SHOULDER_WIDTH)
	)
	draw_set_transform(Vector2.ZERO, aim_angle, squash)
	draw_rect(body, outline)
	var inner: Rect2 = body.grow(-MARKER_OUTLINE)
	# Попадание заливает корпус кровью: игрок видит урон даже краем глаза.
	if _hurt_flash_timer > 0.0:
		var blood: Array = Global.PAL["blood"]
		draw_rect(inner, blood[0])
		draw_rect(Rect2(inner.position, Vector2(inner.size.x, SHOULDER_HIGHLIGHT)), blood[1])
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	draw_rect(inner, cloth[1])
	# Светлая кромка на спине: без неё силуэт сливается с тенью под собой.
	draw_rect(Rect2(inner.position, Vector2(inner.size.x, SHOULDER_HIGHLIGHT)), cloth[0])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Голова/шляпа поверх корпуса: кожаный круг с контуром, тульёй и бликом слева-сверху.
func _draw_head() -> void:
	var leather: Array = Global.PAL["leather"]
	var outline: Color = Global.PAL["outline"]
	var radius: float = HEAD_RADIUS * (1.0 - crouch_frac * HEAD_CROUCH_SCALE)
	draw_circle(Vector2.ZERO, radius + MARKER_OUTLINE, outline)
	draw_circle(Vector2.ZERO, radius, leather[2])
	# Поля шляпы: тёмный обод внутри тульи читается как мягкая тень.
	draw_arc(Vector2.ZERO, radius * 0.9, 0.0, TAU, 24, leather[3], 1.5, true)
	draw_circle(HEAD_HIGHLIGHT_OFFSET, HEAD_HIGHLIGHT_RADIUS, leather[0])


## Кулаки: вне стойки висят у плеч, в стойке подняты перед корпусом, бьющий — вылетает.
func _draw_fists() -> void:
	var skin: Array = Global.PAL["skin"]
	var outline: Color = Global.PAL["outline"]
	# Разворот корпуса на замахе: бьющее плечо уходит вперёд вместе с кулаком.
	var twist: float = 0.0
	if _punch_anim > 0.0:
		twist = FIST_TWIST * float(_punch_hand) * sin(_punch_anim * PI)
	var direction: Vector2 = Vector2.RIGHT.rotated(aim_angle + twist)
	var side: Vector2 = direction.orthogonal()
	var stance: bool = is_focusing
	var forward_base: float = FIST_STANCE_FORWARD if stance else FIST_IDLE_FORWARD
	var spread: float = FIST_STANCE_SPREAD if stance else FIST_IDLE_SPREAD
	# В стойке кулаки слегка покачиваются: силуэт дышит, а не замирает.
	var sway: float = sin(_time * 8.0) * FIST_SWAY_AMOUNT if stance else 0.0
	for hand: int in [-1, 1]:
		var forward: float = forward_base + sway
		if _punch_anim > 0.0 and hand == _punch_hand:
			# Резкий вылет бьющей руки: максимум на середине замаха.
			forward += FIST_PUNCH_FORWARD * sin(_punch_anim * PI)
		var center: Vector2 = direction * forward + side * (spread * float(hand))
		draw_circle(center, FIST_RADIUS + 1.0, outline)
		draw_circle(center, FIST_RADIUS, skin[1])
		# Костяшки: светлая кромка на внешней стороне кулака.
		draw_circle(center + direction * (FIST_RADIUS * 0.35), FIST_RADIUS * 0.5, skin[0])


## Ствол: сталь с контуром 1 px, отскок назад после выстрела и «задирание» у стены.
func _draw_barrel() -> void:
	var direction: Vector2 = Vector2.RIGHT.rotated(aim_angle)
	var length: float = barrel_len
	var start: float = BARREL_START - _recoil_kick_anim * BARREL_KICK
	if wall_blocked:
		# Упор в стену: ствол вдвое короче и прижат к груди — герой «поднимает» дуло.
		length = barrel_len * 0.5
		start -= barrel_len * 0.18

	var from: Vector2 = direction * start
	var to: Vector2 = from + direction * length
	draw_line(from, to, Global.PAL["outline"], BARREL_WIDTH + BARREL_OUTLINE * 2.0)
	draw_line(from, to, _barrel_color(), BARREL_WIDTH)


## Материал ствола: полированная сталь у Walker, воронёная у остальных стволов,
## голая кожа вместо оружия у кулаков.
func _barrel_color() -> Color:
	var weapon_id: String = str(current_weapon.get("id", ""))
	if weapon_id == "fists":
		var skin: Array = Global.PAL["skin"]
		return skin[1]
	var ramp: Array = Global.PAL["steelLight"] if weapon_id == "walker" else Global.PAL["steelDark"]
	return ramp[1]


## Швабра в руках: черенок от плеч до тряпки; тряпка качается вместе с мытьём пола.
func _draw_mop() -> void:
	var sweep_angle: float = aim_angle + sin(_mop_anim_time) * MOP_SCRUB_SWING
	var direction: Vector2 = Vector2.from_angle(sweep_angle)
	var handle_start: Vector2 = direction * MOP_HANDLE_START
	var tip_pos: Vector2 = direction * MOP_REACH
	var wood: Array = Global.PAL["woodWarm"]
	var pale: Array = Global.PAL["woodPale"]
	var outline: Color = Global.PAL["outline"]

	draw_line(handle_start, tip_pos, outline, MOP_HANDLE_WIDTH + 2.0)
	draw_line(handle_start, tip_pos, wood[1], MOP_HANDLE_WIDTH)
	draw_circle(tip_pos, MOP_CLOTH_RADIUS + 1.0, outline)
	draw_circle(tip_pos, MOP_CLOTH_RADIUS, pale[2])
	draw_circle(tip_pos + Vector2(-1.5, -1.5), MOP_CLOTH_RADIUS * 0.55, pale[1])


## Открытый барабан у левой руки: перезарядка видна без взгляда на HUD.
func _draw_reload_chamber() -> void:
	var direction: Vector2 = Vector2.RIGHT.rotated(aim_angle)
	var center: Vector2 = direction.orthogonal() * -RELOAD_CHAMBER_OFFSET + direction * RELOAD_CHAMBER_FORWARD
	var outline: Color = Global.PAL["outline"]
	var brass: Array = Global.PAL["brass"]

	draw_circle(center, RELOAD_CHAMBER_RADIUS + 1.0, outline)
	draw_circle(center, RELOAD_CHAMBER_RADIUS, brass[0])
	draw_circle(center, RELOAD_CHAMBER_HOLE, outline)


## Менеджер эффектов из группы "vfx": кровь и текст урона не зависят от пути узла.
func _vfx() -> VfxManager:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager


## Процедурная радиальная текстура 256x256: без неё PointLight2D светит квадратом.
func _create_radial_texture() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0)])

	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = LIGHT_TEXTURE_SIZE
	texture.height = LIGHT_TEXTURE_SIZE
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	return texture


## Фонарь в левой руке: тёплое пятно, которое рисует реальные тени от стен и столбов.
func _setup_lantern() -> void:
	_lantern_light.texture = _radial_texture
	_lantern_light.color = LANTERN_COLOR
	_lantern_light.energy = LANTERN_ENERGY
	_lantern_light.texture_scale = LANTERN_TEXTURE_SCALE
	_lantern_light.shadow_enabled = true


## Вспышка дула живёт внутри $Muzzle, поэтому свет выстрела всегда на срезе ствола.
func _setup_muzzle_flash() -> void:
	_muzzle_flash_light = PointLight2D.new()
	_muzzle_flash_light.name = "MuzzleFlashLight"
	_muzzle_flash_light.texture = _radial_texture
	_muzzle_flash_light.color = MUZZLE_FLASH_COLOR
	_muzzle_flash_light.energy = MUZZLE_FLASH_ENERGY
	_muzzle_flash_light.texture_scale = MUZZLE_FLASH_SCALE
	_muzzle_flash_light.shadow_enabled = true
	_muzzle_flash_light.visible = false
	_muzzle.add_child(_muzzle_flash_light)


## Фонарь дышит, вспышка дула гаснет через MUZZLE_FLASH_TIME.
func _update_lights(delta: float) -> void:
	if _lantern_light.visible:
		var flicker: float = 1.0 + sin(_time * 11.0) * LANTERN_FLICKER + sin(_time * 27.0) * LANTERN_FLICKER_FAST
		_lantern_light.energy = LANTERN_ENERGY * flicker
	if _flash_time_left <= 0.0:
		return
	_flash_time_left = maxf(0.0, _flash_time_left - delta)
	if _flash_time_left > 0.0:
		return
	if _muzzle_flash_light != null:
		_muzzle_flash_light.visible = false


## Тактическая камера героя: смещение к курсору и стволу плюс тряска выстрела.
## Вектор курсора считается от центра вьюпорта, иначе offset камеры двигал бы сам прицел.
func _update_camera(delta: float) -> void:
	var target_offset: Vector2 = Vector2.ZERO
	var vp_size: Vector2 = get_viewport_rect().size
	var zoom_vec: Vector2 = _camera.zoom if _camera != null else Vector2.ONE
	var screen_vec: Vector2 = (get_viewport().get_mouse_position() - vp_size * 0.5) / zoom_vec

	if not Global.ui_modal_open and not is_dead:
		var dist: float = screen_vec.length()
		if dist > CAM_DEADZONE:
			var cursor_dir: Vector2 = screen_vec / dist
			var gun_dir: Vector2 = Vector2.from_angle(aim_angle)
			var hybrid_dir: Vector2 = cursor_dir.lerp(gun_dir, CAM_AIM_BLEND)
			if hybrid_dir.length_squared() > 0.0001:
				hybrid_dir = hybrid_dir.normalized()
			else:
				hybrid_dir = cursor_dir
			var max_offset: float = CAM_OFFSET_FOCUS if is_focusing else CAM_OFFSET_NORMAL
			if wall_blocked:
				max_offset *= CAM_WALL_MULT
			elif crouch_frac > 0.35 and not is_focusing:
				max_offset *= CAM_CROUCH_MULT
			var t: float = clampf(
				(dist - CAM_DEADZONE) / (CAM_CURSOR_MAX_DIST - CAM_DEADZONE),
				0.0,
				1.0
			)
			# Сглаженная ступень: у мёртвой зоны смещение нарастает мягко, а не рывком.
			t = t * t * (3.0 - 2.0 * t)
			target_offset = hybrid_dir * (max_offset * t)

	var alpha: float = 1.0 - exp(-CAM_SMOOTH_RATE * delta)
	_aim_cam_offset = _aim_cam_offset.lerp(target_offset, alpha)

	# Тряска живёт здесь же: камера получает одну запись offset за кадр.
	_shake_mag *= exp(-SHAKE_DECAY * delta)
	_recoil_kick_anim = maxf(0.0, _recoil_kick_anim - delta * RECOIL_ANIM_DECAY)
	if _shake_mag > SHAKE_THRESHOLD:
		_shake_offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_mag
	else:
		_shake_mag = 0.0
		_shake_offset = Vector2.ZERO

	if _camera != null:
		_camera.offset = _aim_cam_offset + _shake_offset


func _apply_sprite_pose() -> void:
	# Корпус повторяет доворот ствола — пружину видно по спрайту, а не только по пулям.
	_torso_sprite.rotation = aim_angle

	# Lean: корпус на 2 px в сторону прицела, ноги остаются на месте.
	var lean: Vector2 = Vector2.ZERO
	if is_focusing and velocity.length() > LEAN_MIN_SPEED:
		lean = Vector2.RIGHT.rotated(aim_angle) * LEAN_OFFSET
	_torso_sprite.position = _torso_base_position + lean + Vector2(0.0, crouch_frac * CROUCH_TORSO_DROP)

	# Squash & Stretch: только на входе и выходе из переката.
	var squash: Vector2 = _roll_sprite_scale()
	_shadow_sprite.scale = squash
	_legs_sprite.scale = squash
	_torso_sprite.scale = squash


## Масштаб спрайтов по фазе переката: «приплюснут» в первые и последние 0.05 сек.
func _roll_sprite_scale() -> Vector2:
	if not is_rolling:
		return Vector2.ONE
	var elapsed: float = roll_dur - roll_time_left
	if elapsed <= ROLL_SQUASH_TIME or roll_time_left <= ROLL_SQUASH_TIME:
		return ROLL_SQUASH_SCALE
	return Vector2.ONE

# ==================== СМЕРТЬ И ВОЗРОЖДЕНИЕ ====================

## Лежащий герой не ходит и не стреляет: тикают только таймеры до возрождения.
func _tick_death(delta: float) -> void:
	velocity = Vector2.ZERO
	_hurt_flash_timer = maxf(0.0, _hurt_flash_timer - delta)
	_respawn_timer = maxf(0.0, _respawn_timer - delta)
	_time += delta
	_update_lights(delta)
	queue_redraw()
	if _respawn_timer <= 0.0:
		respawn()


## Тёмный силуэт плаща на земле и лужа крови под ним — тело читается без HUD.
func _draw_dead_body() -> void:
	var blood: Array = Global.PAL["blood"]
	var outline: Color = Global.PAL["outline"]
	var cloth: Array = Global.PAL["cloth"]

	# Лужа кладётся первой: тело должно лежать поверх собственной крови.
	draw_set_transform(DEATH_POOL_OFFSET, 0.0, Vector2(1.0, DEATH_POOL_SQUASH))
	draw_circle(Vector2.ZERO, DEATH_POOL_RADIUS, blood[2])
	draw_circle(Vector2.ZERO, DEATH_POOL_RADIUS * 0.66, blood[1])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var body: Rect2 = Rect2(
		Vector2(-DEATH_BODY_LENGTH, -DEATH_BODY_WIDTH) * 0.5,
		Vector2(DEATH_BODY_LENGTH, DEATH_BODY_WIDTH)
	)
	draw_rect(body.grow(1.0), outline)
	draw_rect(body, cloth[3])
	# Шляпа слетела вбок — мелкая деталь, по которой смерть видна сразу.
	draw_circle(Vector2(-DEATH_BODY_LENGTH * 0.5 - 6.0, 2.0), HEAD_RADIUS * 0.8, outline)
	draw_circle(Vector2(-DEATH_BODY_LENGTH * 0.5 - 6.0, 2.0), HEAD_RADIUS * 0.62, Global.PAL["leather"][2])

# ==================== КУРЕНИЕ ====================

func _update_smoking(delta: float) -> void:
	if not can_smoke():
		# Фонарь в руке, шаг, прицел, перезарядка или перекат мгновенно отменяют курение.
		_stop_smoking()
		return
	if is_smoking:
		return

	# Герой стоит на месте с пустой левой рукой — копим ровно 7 секунд.
	idle_timer += delta
	if idle_timer < SMOKE_IDLE_DELAY:
		return
	# Обязательно сбрасываем: следующая попытка ровно через SMOKE_IDLE_DELAY секунд.
	idle_timer = 0.0
	if randf() < SMOKE_CHANCE:
		is_smoking = true


func _stop_smoking() -> void:
	is_smoking = false
	idle_timer = 0.0

# ==================== ФОНАРЬ ====================

## Синхронизирует видимость света с глобальным флагом фонаря.
func _sync_lantern() -> void:
	_lantern_light.visible = Global.lantern_held

# ==================== ПЕРЕХОДЫ МЕЖДУ СЦЕНАМИ ====================

## Ставит героя на Marker2D целевой сцены: Global помнит имя точки после перехода.
func _apply_pending_spawn() -> void:
	if Global.pending_spawn_name.is_empty():
		return
	if not is_inside_tree():
		return
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var marker: Node2D = scene.find_child(Global.pending_spawn_name, true, false) as Node2D
	if marker != null:
		global_position = marker.global_position
		_spawn_position = global_position
	Global.pending_spawn_name = ""

# ==================== УГЛЫ ====================

## Нормализует угол в диапазон (-PI, PI].
func _norm_angle(angle: float) -> float:
	return wrapf(angle, -PI, PI)


## Кратчайшая разница между углами (sim.js: G.MATH.angleDiff).
func _angle_diff(from: float, to: float) -> float:
	return _norm_angle(to - from)
