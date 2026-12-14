class_name SaloonNpc
extends CharacterBody2D
## SaloonNpc — посетитель салуна или прохожий улицы: идёт к выданной точке, сидит или
## стоит с ленивым покачиванием головы, а по таймеру просит у SaloonLifeManager новое
## место. Внешность задаётся ролью, отдельные спрайты и сцены не нужны.

# ==================== ПЕРЕЧИСЛЕНИЯ ====================
## Роль NPC: гость салуна, хозяйка зала или прохожий улицы.
enum Role {
	PATRON,
	SALOON_LADY,
	STREET_WALKER,
}

## Что NPC делает прямо сейчас. Сравнивается только через enum.
enum Activity {
	IDLE_AT_SPOT,
	WALKING_TO_SPOT,
	LEAVING,
	PANIC_CROUCH,
	PANIC_FLEE,
}

## Вид заказа у стойки: гость просит пиво, еду или авторский виски.
enum OrderKind {
	NONE,
	DRINK,
	FOOD,
	WHISKEY,
}

## Типаж гостя: две противоположные пары вкусов — «свежесть <-> дым» и «жар <-> сладость».
enum PatronArchetype {
	COWBOY,
	MINER,
	DANDY,
	GUNSLINGER,
}

# ==================== КОНСТАНТЫ ====================
## Слой 6 — мирные NPC: пули их не задевают, но стены, мебель и персонажи — да.
## Маска 59: стены, укрытия, герой, бандиты и другие мирные — сквозь людей не ходят.
const LAYER_SALOON_NPC: int = 32
const MASK_WORLD: int = 59
const GROUP_SALOON_NPCS: StringName = &"saloon_npcs"
## Группы соседей и мягкое расхождение: гости не слипаются в толпу у стойки.
const GROUP_BANDITS: StringName = &"bandits"
const GROUP_SUPPLY_BROKER: StringName = &"supply_broker"
const SEPARATION_RADIUS: float = 34.0
const SEPARATION_STRENGTH: float = 55.0
## Узел-режиссёр живёт прямо в World.tscn рядом с контейнером спавна.
const SPAWNER_NAME: StringName = &"SaloonLifeManager"
## Дистанция прибытия на точку, px.
const ARRIVE_DIST: float = 10.0
## Скорости шага: хозяйка салуна ходит размашистее гостей.
const WALK_SPEED_LADY: float = 92.0
const WALK_SPEED_DEFAULT: float = 74.0
## Скорость доворота взгляда и затухания скорости в покое.
const LOOK_LERP_RATE: float = 8.0
const IDLE_SLOW_RATE: float = 10.0
## Паника при стрельбе и налётах: скорость бегства, время приседа и порог прибытия, px.
const PANIC_SPEED: float = 138.0
const PANIC_CROUCH_DURATION: float = 12.0
const PANIC_ARRIVE_DIST: float = 16.0
const PANIC_STUCK_TIMEOUT: float = 1.2
## Знак тревоги над головой присевшего: короткий «!», чтобы паника читалась издалека.
const PANIC_MARK_OFFSET: Vector2 = Vector2(0.0, -40.0)
const PANIC_MARK_WIDTH: float = 3.0
const PANIC_MARK_HEIGHT: float = 9.0
## Осмотр по сторонам: частота, амплитуда и сдвиг фазы по id узла.
const LOOK_SWAY_RATE: float = 1.4
const LOOK_SWAY_AMOUNT: float = 0.35
const LOOK_PHASE_MODULO: int = 17
const LOOK_JITTER: float = 0.6
## Запасной таймер, если менеджер жизни не выдал новую точку.
const DWELL_FALLBACK: float = 12.0
## Детектор застревания: путь прямой, поэтому мебель на линии не должна держать NPC вечно.
const STUCK_SPEED: float = 8.0
const STUCK_TIMEOUT: float = 0.8
## Минимальный шаг навигационного пути: точка ближе этого считается «уже здесь».
const NAV_MIN_STEP: float = 1.5
## Вектор полуденного солнца, отступ, радиус и сплющивание контактной тени.
const SUN_DIRECTION: Vector2 = Vector2(0.58, 0.82)
const SHADOW_OFFSET: float = 7.0
const SHADOW_RADIUS: float = 7.0
const SHADOW_SQUASH: float = 0.62
const SHADOW_ALPHA: float = 0.28
## Пропорции фигуры, px: корпус, голова, поля и тулья шляпы.
const TORSO_SIZE: Vector2 = Vector2(14.0, 14.0)
const TORSO_SEATED_HEIGHT: float = 10.0
const HEAD_RADIUS: float = 5.5
const BRIM_HALF_WIDTH: float = 9.0
const BRIM_HEIGHT: float = 3.5
const CROWN_SIZE: Vector2 = Vector2(8.0, 5.0)
## Толщина контура, наклон корпуса по взгляду и высота воротника, px.
const OUTLINE_STEP: float = 1.5
const LEAN_OFFSET: float = 1.6
const COLLAR_HEIGHT: float = 2.0
## Цвета хозяйки салуна: бордовое платье, кремовый акцент, тёмные волосы.
const LADY_DRESS_COLOR: Color = Color(0.68, 0.24, 0.28, 1.0)
const LADY_TRIM_COLOR: Color = Color(0.9, 0.86, 0.78, 1.0)
const LADY_HAIR_COLOR: Color = Color(0.31, 0.19, 0.12, 1.0)

# ==================== ЗАКАЗЫ У СТОЙКИ ====================
## Группы взаимодействия: заказ обслуживается у гостя, окно мини-игры — у оверлея.
const GROUP_PLAYER: StringName = &"player"
const GROUP_UI_OVERLAY: StringName = &"ui_overlay"
const VFX_GROUP: StringName = &"vfx"
const INTERACT_KEY: Key = KEY_E
## Радиус подсказки заказа, терпение гостя и пауза до следующего заказа, сек.
const ORDER_INTERACT_RADIUS: float = 84.0
const ORDER_PATIENCE_MAX: float = 38.0
const ORDER_COOLDOWN_MIN: float = 14.0
const ORDER_COOLDOWN_MAX: float = 26.0
## Радиус, в котором хозяйка зала поднимает чаевые за обслуживание.
const LADY_TIP_RADIUS: float = 140.0
## Не больше трёх заказов одновременно: иначе зал превращается в очередь.
const ORDER_MAX_ACTIVE: int = 3
const ORDER_RETRY_COOLDOWN: float = 5.0
## Шанс заказа еды и минимальный запас склада под заказ.
const ORDER_FOOD_CHANCE: float = 0.30
const ORDER_SUPPLY_MIN: int = 6
## Расход склада: промах дороже, потому что гость ждал зря.
const ORDER_CONSUME_MISS: int = 10
const ORDER_CONSUME_HIT: int = 6
## Множители цены по качеству обслуживания и надбавка хозяйки зала.
const QUALITY_MULT_MISS: float = 0.5
const QUALITY_MULT_OK: float = 1.0
const QUALITY_MULT_PERFECT: float = 1.55
const LADY_TIP_MULT: float = 1.25
## Подписи результата обслуживания и отказа склада.
const ORDER_RESULT_PERFECT: String = "(ИДЕАЛЬНО!)"
const ORDER_RESULT_OK: String = "(ОК)"
const ORDER_RESULT_MISS: String = "(ПРОЛИЛ)"
const ORDER_NO_DRINK_TEXT: String = "НЕТ АЛКОГОЛЯ!"
const ORDER_NO_FOOD_TEXT: String = "НЕТ ПРОВИАНТА!"
## Подписи под заказом: клавиша и действие.
const ORDER_DRINK_CAPTION: String = "[E] Налить"
const ORDER_FOOD_CAPTION: String = "[E] Подать"
const ORDER_WHISKEY_CAPTION: String = "[E] Смешать виски"
## Шанс, что гость хочет не пиво, а авторский виски; наценка авторского напитка.
const ORDER_WHISKEY_CHANCE: float = 0.35
const WHISKEY_PRICE_MULT: float = 1.35
## Идеальный виски развязывает язык щедрее пива: наводка на голову выпадает вдвое чаще.
const WHISKEY_RUMOR_CHANCE: float = 0.50
## Значок заказа виски: тёмный янтарь в гранёном стекле и золотой обод.
const WHISKEY_LIQUID_COLOR: Color = Color(0.45, 0.25, 0.07, 1.0)
const WHISKEY_GLINT_COLOR: Color = Color(1.0, 1.0, 1.0, 0.45)

## Метка заказа над головой: плашка, полоска терпения и подпись [E], px.
const ORDER_MARK_OFFSET: Vector2 = Vector2(0.0, -46.0)
const ORDER_BADGE_SIZE: Vector2 = Vector2(22.0, 18.0)
const ORDER_BAR_SIZE: Vector2 = Vector2(30.0, 4.0)
const ORDER_BAR_GAP: float = 3.0
const ORDER_CAPTION_OFFSET_Y: float = 18.0
const ORDER_CAPTION_FONT_SIZE: int = 10
const ORDER_CAPTION_PADDING: Vector2 = Vector2(3.0, 2.0)
const ORDER_RESULT_OFFSET: Vector2 = Vector2(0.0, -34.0)

# ==================== СЛУХ О КОНТРАКТЕ ====================
## Шанс, что идеально налитый напиток развяжет язык и гость выдаст наводку на голову.
const DRUNKARD_RUMOR_CHANCE: float = 0.30
## Радиус, в котором гость со слухом отзывается на [E], px.
const RUMOR_INTERACT_RADIUS: float = 84.0
## Слух задерживает гостя в зале: игрок должен успеть расспросить до его ухода.
const RUMOR_DWELL_MIN: float = 35.0
## Значок слуха: голубоватый кружок в золотой оправе над шляпой.
const RUMOR_MARK_OFFSET: Vector2 = Vector2(0.0, -52.0)
const RUMOR_MARK_RADIUS: float = 9.0
const RUMOR_MARK_FONT_SIZE: int = 15
const RUMOR_MARK_GLYPH: String = "?"
const RUMOR_MARK_FILL: Color = Color(0.63, 0.85, 0.93, 1.0)
const RUMOR_MARK_RIM: Color = Color(0.9490196, 0.8549020, 0.5686275)
const RUMOR_CAPTION_TEXT: String = "[E] Расспросить о деле"
const RUMOR_TEXT: String = "Язык развязался! [E] Слух"
const RUMOR_TEXT_OFFSET: Vector2 = Vector2(0.0, -52.0)
## Рабочие часы салуна в минутах от полуночи: ночью заказов нет.
const SALOON_OPEN_MINUTES: float = 600.0
const SALOON_CLOSE_MINUTES: float = 1320.0

# ==================== ЭКСПОРТ ====================
## Роль NPC: её ставит SaloonLifeManager до add_child.
@export var role: Role = Role.PATRON

# ==================== СОСТОЯНИЕ ====================
## Типаж гостя: определяет внешность, вкусы и реакцию на авторский виски.
var archetype: PatronArchetype = PatronArchetype.COWBOY
## Текущее занятие NPC.
var activity: Activity = Activity.WALKING_TO_SPOT
## Точка, к которой NPC идёт: место у бара, за столом или выход с улицы.
var target_spot: Vector2 = Vector2.ZERO
## Сидит ли NPC: поза ниже и компактнее.
var is_seated: bool = false
## Текущий заказ у стойки: NONE, DRINK или FOOD.
var order_kind: OrderKind = OrderKind.NONE
## Остаток терпения гостя, сек: на нуле заказ пропадает.
var order_patience: float = 0.0
## Гость развязал язык после идеального напитка: у него есть наводка на голову BOUNTY.
var has_bounty_rumor: bool = false

# ==================== СЛУЖЕБНОЕ ====================
## Сколько секунд NPC готов оставаться на текущей точке.
var _spot_timer: float = 0.0
## Направление взгляда: голова и шляпа смещаются в эту сторону.
var _look_angle: float = 0.0
## Скорость шага: зависит от роли.
var _walk_speed: float = 78.0
## Внутренние часы покачивания.
var _time: float = 0.0
## Сколько секунд NPC уже не может сдвинуться с места.
var _stuck_timer: float = 0.0
## Готов ли навигационный агент: до первого кадра физики сетка ещё печётся.
var _nav_ready: bool = false
## Пауза до следующего заказа: гость не просит напиток каждую секунду.
var _order_cooldown: float = 8.0
## Герой стоит у гостя с активным заказом: подсказка [E] и ввод включены.
var _player_near_order: bool = false
## Остаток приседа в панике, сек: пока он идёт, гость не возвращается к заказам.
var _panic_timer: float = 0.0
## Наводка, которую гость отдаёт по [E]: пустой словарь — слуха нет.
var _rumor_offer: Dictionary = {}
## Герой стоит рядом с болтливым гостем: подсказка и ввод включены.
var _player_near_rumor: bool = false

@onready var _nav_agent: NavigationAgent2D = $NavigationAgent2D


func _ready() -> void:
	# Плавающий режим: NPC не скользит по инерции и не застревает на кромках.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = LAYER_SALOON_NPC
	collision_mask = MASK_WORLD
	add_to_group(GROUP_SALOON_NPCS)
	_look_angle = randf_range(-PI, PI)
	_walk_speed = WALK_SPEED_LADY if role == Role.SALOON_LADY else WALK_SPEED_DEFAULT
	# Типаж выбирается случайно: зал наполняется разными вкусами.
	if role == Role.PATRON:
		archetype = _pick_random_archetype()
	# Первый заказ приходит не сразу: зал наполняется постепенно.
	_order_cooldown = randf_range(4.0, 14.0)
	if target_spot == Vector2.ZERO:
		# Точку не выдали: NPC сразу просит место у режиссёра, а не идёт в (0, 0).
		activity = Activity.IDLE_AT_SPOT
		_spot_timer = 0.0
	# Навигационная карта появляется своим чередом: ждём её в корутине.
	_wait_nav_ready()


func _physics_process(delta: float) -> void:
	_time += delta
	if activity == Activity.PANIC_FLEE:
		_process_panic_flee(delta)
	elif activity == Activity.PANIC_CROUCH:
		_process_panic_crouch(delta)
	elif activity == Activity.WALKING_TO_SPOT or activity == Activity.LEAVING:
		var to_target: Vector2 = target_spot - global_position
		var dist: float = to_target.length()
		if dist <= ARRIVE_DIST:
			velocity = Vector2.ZERO
			if activity == Activity.LEAVING:
				queue_free()
				return
			activity = Activity.IDLE_AT_SPOT
			_look_angle = _look_angle + randf_range(-LOOK_JITTER, LOOK_JITTER)
		else:
			# Прямой вектор — фолбэк: пока путь не простроен, NPC всё равно идёт к цели.
			var dir: Vector2 = to_target / dist
			if _nav_ready and not _nav_agent.is_navigation_finished():
				var next_pos: Vector2 = _nav_agent.get_next_path_position()
				var to_next: Vector2 = next_pos - global_position
				if to_next.length() > NAV_MIN_STEP:
					dir = to_next.normalized()
			_look_angle = lerp_angle(_look_angle, dir.angle(), minf(1.0, delta * LOOK_LERP_RATE))
			# Жёсткая коллизия не даёт гостям пройти друг сквозь друга, мягкий толчок разводит их.
			velocity = dir * _walk_speed + _compute_separation_push()
			move_and_slide()
			# Мебель на линии останавливает NPC: без проверки он толкался бы в неё вечно.
			if get_real_velocity().length() < STUCK_SPEED:
				_stuck_timer += delta
				if _stuck_timer >= STUCK_TIMEOUT:
					_resolve_stuck()
			else:
				_stuck_timer = 0.0
	else:
		velocity = velocity.lerp(Vector2.ZERO, minf(1.0, delta * IDLE_SLOW_RATE))
		_spot_timer -= delta
		# Живое покачивание: NPC осматривает зал, а не стоит манекеном.
		_look_angle += (
			sin(_time * LOOK_SWAY_RATE + float(get_instance_id() % LOOK_PHASE_MODULO))
			* LOOK_SWAY_AMOUNT
			* delta
		)
		if _spot_timer <= 0.0:
			# Место спрашивается у режиссёра: сам NPC не знает про занятость точек.
			_request_next_spot()
	_update_orders(delta)
	_update_rumor_state()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if Global.ui_modal_open:
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	var code: Key = key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
	if code != INTERACT_KEY:
		return
	# Слух важнее заказа: гость с наводкой сначала отдаёт контракт, потом наливает.
	if has_bounty_rumor and _player_near_rumor:
		_open_rumor_dialogue()
		get_viewport().set_input_as_handled()
		return
	if not _player_near_order:
		return
	if not _has_order_supplies():
		_spawn_result_text(_missing_supply_text(), Global.PAL["blood"][0])
		get_viewport().set_input_as_handled()
		return
	var overlay: Node = get_tree().get_first_node_in_group(GROUP_UI_OVERLAY)
	if overlay == null:
		return
	if order_kind == OrderKind.WHISKEY:
		# Заказ виски открывает смешивание: пока метода нет (Этап 2.2б), [E] молчит.
		if not overlay.has_method("open_whiskey_minigame"):
			return
		overlay.call("open_whiskey_minigame", self)
		get_viewport().set_input_as_handled()
		return
	if not overlay.has_method("open_serve_minigame"):
		return
	overlay.call("open_serve_minigame", self, order_kind == OrderKind.FOOD)
	# Клавиша [E] больше никому не достаётся: рядом не должен сработать второй объект.
	get_viewport().set_input_as_handled()


func _draw() -> void:
	var outline: Color = Global.PAL["outline"]
	_draw_contact_shadow(outline)
	var facing: Vector2 = Vector2.RIGHT.rotated(_look_angle)
	match role:
		Role.SALOON_LADY:
			_draw_lady(facing, outline)
		Role.STREET_WALKER:
			_draw_walker(facing, outline)
		_:
			_draw_patron(facing, outline)
	if activity == Activity.PANIC_CROUCH:
		_draw_panic_mark(outline)
	elif has_bounty_rumor:
		_draw_rumor_mark(outline)
	elif order_kind != OrderKind.NONE:
		_draw_order(outline)

# ==================== ПУБЛИЧНЫЙ API ====================

## Обслуживание заказа: качество 0 — промах, 1 — хорошо, 2 — идеально.
func complete_order(quality: int) -> void:
	var is_food: bool = order_kind == OrderKind.FOOD
	order_kind = OrderKind.NONE
	_order_cooldown = randf_range(ORDER_COOLDOWN_MIN, ORDER_COOLDOWN_MAX)
	var cost_pct: int = ORDER_CONSUME_MISS if quality == 0 else ORDER_CONSUME_HIT
	if is_food:
		Global.provisions_supply = maxi(0, Global.provisions_supply - cost_pct)
	else:
		# Склад расходуется по партиям тиров: сначала уходит лучший оплаченный сорт.
		Global.consume_active_alcohol(cost_pct)

	var base_p: float = float(Global.FOOD_BASE_PRICE if is_food else Global.get_drink_base_price())
	var quality_mult: float = QUALITY_MULT_MISS
	if quality >= 2:
		quality_mult = QUALITY_MULT_PERFECT
	elif quality == 1:
		quality_mult = QUALITY_MULT_OK
	# Хозяйка зала рядом — гость щедрее на чай.
	var lady_mult: float = LADY_TIP_MULT if _is_lady_near() else 1.0
	var total: int = maxi(
		2,
		int(round(base_p * quality_mult * Global.get_saloon_income_mult() * lady_mult))
	)
	Global.add_bar_active_income(total)
	if quality >= 2:
		Global.add_atmosphere(2)
	elif quality == 1:
		Global.add_atmosphere(1)
	_try_offer_bounty_rumor(is_food, quality)
	Global.stats_changed.emit()

	var result_label: String = ORDER_RESULT_MISS
	if quality >= 2:
		result_label = ORDER_RESULT_PERFECT
	elif quality == 1:
		result_label = ORDER_RESULT_OK
	var color: Color = Global.PAL["brass"][0] if quality > 0 else Global.PAL["blood"][0]
	_spawn_result_text("+$%d %s" % [total, result_label], color)


## Ключ типажа в реестре Global.PATRON_ARCHETYPES: по нему считается подача виски.
func get_archetype_id() -> String:
	match archetype:
		PatronArchetype.MINER:
			return "miner"
		PatronArchetype.DANDY:
			return "dandy"
		PatronArchetype.GUNSLINGER:
			return "gunslinger"
	return "cowboy"


## Подача авторского виски: оценка рецепта, деньги, атмосфера и шанс на слух.
## Возвращает результат Global.resolve_whiskey_serve с добавленным полем "earned".
func complete_whiskey_order(ingredient_id: String) -> Dictionary:
	var res: Dictionary = Global.resolve_whiskey_serve(get_archetype_id(), ingredient_id)
	var quality: int = int(res.get("quality", 1))
	var tip_mult: float = float(res.get("tip_mult", 1.0))
	order_kind = OrderKind.NONE
	_order_cooldown = randf_range(ORDER_COOLDOWN_MIN, ORDER_COOLDOWN_MAX)
	# Промах дороже: гость ждал особый напиток и получил не то.
	Global.consume_active_alcohol(ORDER_CONSUME_MISS if quality == 0 else ORDER_CONSUME_HIT)

	var quality_mult: float = QUALITY_MULT_MISS
	if quality >= 2:
		quality_mult = QUALITY_MULT_PERFECT
	elif quality == 1:
		quality_mult = QUALITY_MULT_OK
	# Хозяйка зала рядом — гость щедрее на чай.
	var lady_mult: float = LADY_TIP_MULT if _is_lady_near() else 1.0
	var base_p: float = float(Global.get_drink_base_price())
	var total: int = maxi(
		2,
		int(round(
			base_p
			* WHISKEY_PRICE_MULT
			* quality_mult
			* tip_mult
			* Global.get_saloon_income_mult()
			* lady_mult
		))
	)
	Global.add_bar_active_income(total)
	if quality >= 2:
		Global.add_atmosphere(3)
	elif quality == 1:
		Global.add_atmosphere(1)
	else:
		Global.add_atmosphere(-1)
	if quality >= 2:
		_try_offer_bounty_rumor_with_chance(false, quality, WHISKEY_RUMOR_CHANCE)
	Global.stats_changed.emit()

	var result_label: String = ORDER_RESULT_MISS
	if quality >= 2:
		result_label = ORDER_RESULT_PERFECT
	elif quality == 1:
		result_label = ORDER_RESULT_OK
	var color: Color = Global.PAL["brass"][0] if quality > 0 else Global.PAL["blood"][0]
	_spawn_result_text("+$%d %s" % [total, result_label], color)
	res["earned"] = total
	return res


## Выдаёт NPC новую точку: сидячее место у бара или прогулочный маршрут в зале.
func assign_spot(pos: Vector2, seated: bool = false, dwell_time: float = 18.0) -> void:
	target_spot = pos
	is_seated = seated
	_spot_timer = dwell_time
	activity = Activity.WALKING_TO_SPOT
	_sync_nav_target()


## Отправляет NPC к выходу: дойдя до точки, узел удаляется сам.
func start_leaving(exit_pos: Vector2) -> void:
	target_spot = exit_pos
	is_seated = false
	activity = Activity.LEAVING
	_sync_nav_target()


## Стрельба или налёт: часть гостей бежит на улицу, остальные приседают и ждут.
## Заказ сбрасывается сразу — в панике никто не просит налить.
func on_saloon_gunfire(threat_pos: Vector2) -> void:
	if activity == Activity.LEAVING or activity == Activity.PANIC_FLEE:
		return
	order_kind = OrderKind.NONE
	_player_near_order = false
	if role == Role.STREET_WALKER or randf() < 0.60:
		activity = Activity.PANIC_FLEE
		is_seated = false
		var flee_dir: Vector2 = (global_position - threat_pos).normalized()
		if flee_dir.length_squared() < 0.01:
			flee_dir = Vector2.RIGHT
		# Гости внутри салуна убегают через восточный выход наружу, а не в стену.
		if Global.is_inside_saloon_interior(global_position, get_tree().current_scene):
			target_spot = Vector2(1240.0, 448.0 + randf_range(-60.0, 60.0))
		else:
			target_spot = global_position + flee_dir * 380.0
		_sync_nav_target()
	else:
		activity = Activity.PANIC_CROUCH
		is_seated = true
		_panic_timer = PANIC_CROUCH_DURATION
		velocity = Vector2.ZERO
	queue_redraw()


## Налёт отбит: присевший гость распрямляется и снова живёт обычной жизнью зала.
func calm_down() -> void:
	if activity != Activity.PANIC_CROUCH:
		return
	activity = Activity.IDLE_AT_SPOT
	_panic_timer = 0.0
	_spot_timer = randf_range(6.0, 14.0)
	queue_redraw()

## Наводка передана в журнал: значок гаснет, второй раз слух не расспросить.
func consume_rumor() -> void:
	has_bounty_rumor = false
	_rumor_offer.clear()
	_player_near_rumor = false
	queue_redraw()

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Ждёт первый кадр физики: навигационная карта сцены к этому моменту уже готова.
func _wait_nav_ready() -> void:
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	_nav_ready = true
	if target_spot != Vector2.ZERO:
		_nav_agent.target_position = target_spot


## Передаёт агенту новую цель: до готовности карты запрос просто откладывается.
func _sync_nav_target() -> void:
	if not _nav_ready or _nav_agent == null:
		return
	_nav_agent.target_position = target_spot


## Просьба о новой точке: сначала ставится страховочный таймер, чтобы не спамить кадр.
func _request_next_spot() -> void:
	_spot_timer = DWELL_FALLBACK
	var spawner: Node = _resolve_spawner()
	if spawner != null and spawner.has_method("request_next_spot"):
		spawner.call("request_next_spot", self)


## Застрял в мебели: уходящий считается ушедшим, остающийся — дошёл и отдыхает.
func _resolve_stuck() -> void:
	_stuck_timer = 0.0
	velocity = Vector2.ZERO
	if activity == Activity.LEAVING:
		queue_free()
		return
	activity = Activity.IDLE_AT_SPOT


## Паническое бегство: до точки по навигации с прямым фолбэком, затем узел удаляется.
func _process_panic_flee(delta: float) -> void:
	var to_target: Vector2 = target_spot - global_position
	var dist: float = to_target.length()
	if dist <= PANIC_ARRIVE_DIST:
		queue_free()
		return
	var dir: Vector2 = to_target / dist
	if _nav_ready and not _nav_agent.is_navigation_finished():
		var next_pos: Vector2 = _nav_agent.get_next_path_position()
		var to_next: Vector2 = next_pos - global_position
		if to_next.length() > NAV_MIN_STEP:
			dir = to_next.normalized()
	_look_angle = lerp_angle(_look_angle, dir.angle(), minf(1.0, delta * LOOK_LERP_RATE))
	velocity = dir * PANIC_SPEED + _compute_separation_push()
	move_and_slide()
	# Упереться в угол на бегу — это уже прибытие: NPC не должен дрожать в стене.
	if get_real_velocity().length() < STUCK_SPEED:
		_stuck_timer += delta
		if _stuck_timer >= PANIC_STUCK_TIMEOUT:
			queue_free()
	else:
		_stuck_timer = 0.0


## Присед в панике: стоит на месте, пока таймер не выйдет и налёт не закончится.
func _process_panic_crouch(delta: float) -> void:
	velocity = Vector2.ZERO
	_panic_timer -= delta
	if _panic_timer <= 0.0 and not Global.saloon_incident_active:
		calm_down()


## Мягкое расхождение с соседями: в дверях салуна гости не застревают друг в друге.
func _compute_separation_push(radius: float = SEPARATION_RADIUS, strength: float = SEPARATION_STRENGTH) -> Vector2:
	var push: Vector2 = Vector2.ZERO
	if not is_inside_tree():
		return push
	var groups: Array[StringName] = [GROUP_SALOON_NPCS, GROUP_BANDITS, GROUP_SUPPLY_BROKER]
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


## Случайный типаж гостя: явный match — никаких арифметических приведений enum.
func _pick_random_archetype() -> PatronArchetype:
	match randi() % 4:
		0:
			return PatronArchetype.COWBOY
		1:
			return PatronArchetype.MINER
		2:
			return PatronArchetype.DANDY
	return PatronArchetype.GUNSLINGER


## Режиссёр жизни салуна — прямой ребёнок текущей сцены, без путей через родителей.
func _resolve_spawner() -> Node:
	if not is_inside_tree():
		return null
	var scene: Node = get_tree().current_scene
	if scene == null:
		return null
	return scene.get_node_or_null(NodePath(String(SPAWNER_NAME)))

# ==================== ЛОГИКА ЗАКАЗОВ ====================

## Заказы живут только в зале и только в рабочие часы: улица и ночь заказов не знают.
func _update_orders(delta: float) -> void:
	_update_order_state(delta)
	var player_node: Node2D = get_tree().get_first_node_in_group(GROUP_PLAYER) as Node2D
	_player_near_order = (
		order_kind != OrderKind.NONE
		and player_node != null
		and global_position.distance_to(player_node.global_position) <= ORDER_INTERACT_RADIUS
	)


## Слух живёт только у гостя на месте: в пути и в панике наводку не отдают.
func _update_rumor_state() -> void:
	if activity != Activity.IDLE_AT_SPOT or Global.saloon_incident_active:
		has_bounty_rumor = false
		_rumor_offer.clear()
		_player_near_rumor = false
		return
	var player_node: Node2D = get_tree().get_first_node_in_group(GROUP_PLAYER) as Node2D
	_player_near_rumor = (
		has_bounty_rumor
		and player_node != null
		and global_position.distance_to(player_node.global_position) <= RUMOR_INTERACT_RADIUS
	)


## Диалог слуха: оверлей получает и самого гостя, чтобы погасить наводку после сделки.
func _open_rumor_dialogue() -> void:
	var overlay: Node = get_tree().get_first_node_in_group(GROUP_UI_OVERLAY)
	if overlay == null or not overlay.has_method("open_rumor_dialogue"):
		return
	overlay.call("open_rumor_dialogue", self, _rumor_offer)


## Идеально налитый напиток развязывает язык: только BOUNTY, никогда поставки.
func _try_offer_bounty_rumor(is_food: bool, quality: int) -> void:
	_try_offer_bounty_rumor_with_chance(is_food, quality, DRUNKARD_RUMOR_CHANCE)


## Общий путь слуха с настраиваемым шансом: авторский виски развязывает язык щедрее.
func _try_offer_bounty_rumor_with_chance(is_food: bool, quality: int, rumor_chance: float) -> void:
	if is_food or quality != 2:
		return
	if has_bounty_rumor or Global.has_active_branch(Global.QuestBranch.BOUNTY):
		return
	if randf() > rumor_chance:
		return
	has_bounty_rumor = true
	_rumor_offer = Global.create_bounty_offer("drunkard")
	# Гость задерживается в зале: без этого он ушёл бы раньше, чем игрок подойдёт.
	_spot_timer = maxf(_spot_timer, RUMOR_DWELL_MIN)
	var vfx: VfxManager = get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager
	if vfx == null:
		return
	vfx.spawn_float_text(
		global_position + RUMOR_TEXT_OFFSET,
		RUMOR_TEXT,
		Global.PAL["brass"][0]
	)


## Тик заказа: гость за стойкой заказывает, ждёт и теряет терпение.
func _update_order_state(delta: float) -> void:
	if role != Role.PATRON or activity != Activity.IDLE_AT_SPOT or Global.saloon_incident_active:
		order_kind = OrderKind.NONE
		return
	if not Global.is_inside_saloon_interior(global_position, get_tree().current_scene):
		order_kind = OrderKind.NONE
		return
	if not _is_working_hours():
		order_kind = OrderKind.NONE
		return
	if order_kind == OrderKind.NONE:
		_order_cooldown -= delta
		if _order_cooldown > 0.0:
			return
		if _count_active_orders() < ORDER_MAX_ACTIVE:
			var wants_food: bool = (
				randf() < ORDER_FOOD_CHANCE
				and Global.provisions_supply >= ORDER_SUPPLY_MIN
			)
			if wants_food:
				order_kind = OrderKind.FOOD
			elif randf() < ORDER_WHISKEY_CHANCE:
				# Гость просит авторский напиток: [E] открывает смешивание виски.
				order_kind = OrderKind.WHISKEY
			else:
				order_kind = OrderKind.DRINK
			order_patience = ORDER_PATIENCE_MAX

		else:
			# Зал уже полон заказов: гость подождёт следующего окна.
			_order_cooldown = ORDER_RETRY_COOLDOWN
		return
	if Global.ui_modal_open:
		return
	order_patience -= delta
	if order_patience > 0.0:
		return
	order_kind = OrderKind.NONE
	_order_cooldown = randf_range(ORDER_COOLDOWN_MIN, ORDER_COOLDOWN_MAX)


func _is_working_hours() -> bool:
	return Global.time_minutes >= SALOON_OPEN_MINUTES and Global.time_minutes < SALOON_CLOSE_MINUTES


## Сколько заказов уже висит по залу: заказы считаются по группе гостей.
func _count_active_orders() -> int:
	var active: int = 0
	for node in get_tree().get_nodes_in_group(GROUP_SALOON_NPCS):
		var npc: SaloonNpc = node as SaloonNpc
		if npc == null or npc.is_queued_for_deletion():
			continue
		if npc.order_kind != OrderKind.NONE:
			active += 1
	return active


## Хватает ли склада под текущий заказ: гость не ждёт пустой стакан.
func _has_order_supplies() -> bool:
	if order_kind == OrderKind.DRINK or order_kind == OrderKind.WHISKEY:
		return Global.alcohol_supply >= ORDER_SUPPLY_MIN
	if order_kind == OrderKind.FOOD:
		return Global.provisions_supply >= ORDER_SUPPLY_MIN
	return false


func _missing_supply_text() -> String:
	return ORDER_NO_FOOD_TEXT if order_kind == OrderKind.FOOD else ORDER_NO_DRINK_TEXT


## Хозяйка зала рядом: её присутствие поднимает чаевые за обслуживание.
func _is_lady_near() -> bool:
	for node in get_tree().get_nodes_in_group(GROUP_SALOON_NPCS):
		var npc: SaloonNpc = node as SaloonNpc
		if npc == null or npc.role != Role.SALOON_LADY:
			continue
		if global_position.distance_to(npc.global_position) <= LADY_TIP_RADIUS:
			return true
	return false


## Всплывающий текст: сумма заказа или причина отказа видны без взгляда на HUD.
func _spawn_result_text(text: String, color: Color) -> void:
	if not is_inside_tree():
		return
	var vfx: VfxManager = get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager
	if vfx == null:
		return
	vfx.spawn_float_text(global_position + ORDER_RESULT_OFFSET, text, color)


## Контактная тень: сжатый эллипс по направлению солнца, читается под любой фигурой.
func _draw_contact_shadow(outline: Color) -> void:
	var shadow: Color = Color(outline.r, outline.g, outline.b, SHADOW_ALPHA)
	draw_set_transform(SUN_DIRECTION * SHADOW_OFFSET, 0.0, Vector2(1.0, SHADOW_SQUASH))
	draw_circle(Vector2.ZERO, SHADOW_RADIUS, shadow)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Знак тревоги над головой: короткий «!» вместо заказа — гость присел и ждёт развязки.
func _draw_panic_mark(outline: Color) -> void:
	var blood: Array = Global.PAL["blood"]
	var brass: Array = Global.PAL["brass"]
	var bar: Rect2 = Rect2(
		PANIC_MARK_OFFSET - Vector2(PANIC_MARK_WIDTH * 0.5, PANIC_MARK_HEIGHT * 0.5),
		Vector2(PANIC_MARK_WIDTH, PANIC_MARK_HEIGHT)
	)
	var dot: Rect2 = Rect2(
		PANIC_MARK_OFFSET + Vector2(-PANIC_MARK_WIDTH * 0.5, PANIC_MARK_HEIGHT * 0.5 + 2.0),
		Vector2(PANIC_MARK_WIDTH, PANIC_MARK_WIDTH)
	)
	draw_rect(bar.grow(1.0), outline)
	draw_rect(bar, blood[0])
	draw_rect(dot.grow(1.0), outline)
	draw_rect(dot, blood[0])
	# Жёлтый блик по кромке: знак читается и на тёмном полу, и на светлом.
	draw_rect(Rect2(bar.position + Vector2(0.5, 1.0), Vector2(1.0, bar.size.y - 2.0)), brass[0])


## Значок слуха: голубоватый «?» в золотой оправе — наводка видна через весь зал.
func _draw_rumor_mark(outline: Color) -> void:
	var brass: Array = Global.PAL["brass"]
	draw_circle(RUMOR_MARK_OFFSET, RUMOR_MARK_RADIUS + 1.5, outline)
	draw_circle(RUMOR_MARK_OFFSET, RUMOR_MARK_RADIUS, RUMOR_MARK_RIM)
	draw_circle(RUMOR_MARK_OFFSET, RUMOR_MARK_RADIUS - 2.0, RUMOR_MARK_FILL)
	var font: Font = ThemeDB.fallback_font
	var text_size: Vector2 = font.get_string_size(
		RUMOR_MARK_GLYPH,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		RUMOR_MARK_FONT_SIZE
	)
	var origin: Vector2 = RUMOR_MARK_OFFSET - Vector2(text_size.x * 0.5, -text_size.y * 0.34)
	draw_string(
		font,
		origin,
		RUMOR_MARK_GLYPH,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		RUMOR_MARK_FONT_SIZE,
		outline
	)
	if not _player_near_rumor:
		return
	_draw_centered_label(
		RUMOR_CAPTION_TEXT,
		Vector2(0.0, ORDER_CAPTION_OFFSET_Y),
		ORDER_CAPTION_FONT_SIZE,
		brass[0],
		outline
	)


## Знак заказа над головой: стакан или тарелка, полоска терпения и подсказка [E].
func _draw_order(outline: Color) -> void:
	var brass: Array = Global.PAL["brass"]
	var pale: Array = Global.PAL["woodPale"]
	var barn_red: Array = Global.PAL["barnRed"]
	var plate: Rect2 = Rect2(ORDER_MARK_OFFSET - ORDER_BADGE_SIZE * 0.5, ORDER_BADGE_SIZE)
	draw_rect(plate.grow(1.0), outline)
	draw_rect(plate, Color(outline.r, outline.g, outline.b, 0.82))
	if order_kind == OrderKind.FOOD:
		# Тарелка: бежевый диск с бордовой каймой — еду видно с другого конца зала.
		draw_circle(ORDER_MARK_OFFSET, 6.0, barn_red[1])
		draw_circle(ORDER_MARK_OFFSET, 4.0, pale[0])
	elif order_kind == OrderKind.WHISKEY:
		_draw_whiskey_badge(barn_red)
	else:
		# Стакан: янтарный корпус с бликом по кромке.
		var cup: Rect2 = Rect2(ORDER_MARK_OFFSET + Vector2(-4.0, -5.0), Vector2(8.0, 10.0))
		draw_rect(cup, outline)
		draw_rect(cup.grow(-1.0), brass[2])
		draw_rect(Rect2(cup.position + Vector2(1.0, 1.0), Vector2(6.0, 2.0)), brass[0])
	_draw_patience_bar(ORDER_MARK_OFFSET + Vector2(0.0, ORDER_BADGE_SIZE.y * 0.5 + ORDER_BAR_GAP))
	if not _player_near_order:
		return
	var caption: String = ORDER_DRINK_CAPTION
	if order_kind == OrderKind.FOOD:
		caption = ORDER_FOOD_CAPTION
	elif order_kind == OrderKind.WHISKEY:
		caption = ORDER_WHISKEY_CAPTION
	_draw_centered_label(
		caption,
		Vector2(0.0, ORDER_CAPTION_OFFSET_Y),
		ORDER_CAPTION_FONT_SIZE,
		brass[0],
		outline
	)


## Значок заказа виски: гранёный стакан с тёмно-янтарной жидкостью и золотым ободом.
func _draw_whiskey_badge(barn_red: Array) -> void:
	var brass: Array = Global.PAL["brass"]
	var outline: Color = Global.PAL["outline"]
	var cup: Rect2 = Rect2(ORDER_MARK_OFFSET + Vector2(-4.5, -6.0), Vector2(9.0, 11.0))
	draw_rect(cup.grow(1.0), outline)
	draw_rect(cup, Global.PAL["glass"][2])
	# Жидкость на две трети стакана: тёмный янтарь, а не пивная пена.
	draw_rect(Rect2(cup.position + Vector2(1.0, 4.5), Vector2(7.0, 5.0)), WHISKEY_LIQUID_COLOR)
	# Гранёные рёбра: два вертикальных блика читаются как стекло.
	draw_rect(Rect2(cup.position + Vector2(2.0, 1.0), Vector2(1.0, 4.0)), WHISKEY_GLINT_COLOR)
	draw_rect(Rect2(cup.position + Vector2(6.0, 1.0), Vector2(1.0, 4.0)), WHISKEY_GLINT_COLOR)
	# Золотой обод и бордовая лента: заказ выглядит особенным издалека.
	draw_rect(Rect2(cup.position + Vector2(-1.0, -1.5), Vector2(11.0, 1.5)), brass[0])
	draw_rect(Rect2(cup.position + Vector2(-1.0, 10.0), Vector2(11.0, 1.5)), barn_red[0])



## Полоска терпения: гость ждёт, и это видно до того, как заказ пропал.
func _draw_patience_bar(center: Vector2) -> void:
	var blood: Array = Global.PAL["blood"]
	var brass: Array = Global.PAL["brass"]
	var back: Rect2 = Rect2(center - ORDER_BAR_SIZE * 0.5, ORDER_BAR_SIZE)
	draw_rect(back, Color(0.16, 0.1529412, 0.1490196, 0.9))
	var ratio: float = clampf(order_patience / ORDER_PATIENCE_MAX, 0.0, 1.0)
	if ratio <= 0.0:
		return
	var fill: Rect2 = Rect2(back.position, Vector2(back.size.x * ratio, back.size.y))
	draw_rect(fill, brass[1] if ratio > 0.35 else blood[0])


## Текст с тёмной подложкой: Node2D не имеет темы, шрифт берётся у движка.
func _draw_centered_label(
	text: String,
	offset: Vector2,
	font_size: int,
	color: Color,
	outline: Color
) -> void:
	var font: Font = ThemeDB.fallback_font
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var origin: Vector2 = offset - Vector2(text_size.x * 0.5, 0.0)
	var plate: Rect2 = Rect2(origin - ORDER_CAPTION_PADDING, text_size + ORDER_CAPTION_PADDING * 2.0)
	draw_rect(plate, Color(outline.r, outline.g, outline.b, 0.78))
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Корпус роли: сидячая поза ниже и компактнее, корпус наклоняется по взгляду.
func _torso_rect(facing: Vector2) -> Rect2:
	var height: float = TORSO_SEATED_HEIGHT if is_seated else TORSO_SIZE.y
	var lean: Vector2 = facing * LEAN_OFFSET
	return Rect2(Vector2(-TORSO_SIZE.x * 0.5, -height) + lean, Vector2(TORSO_SIZE.x, height))


## Центр головы: над корпусом, со сдвигом в сторону взгляда.
func _head_center(torso: Rect2, facing: Vector2) -> Vector2:
	var center: Vector2 = Vector2(torso.get_center().x, torso.position.y - HEAD_RADIUS * 0.6)
	return center + facing * LEAN_OFFSET * 0.5


## Голова: контур, лицо и пиксель зрачка в стороне обзора.
func _draw_head(center: Vector2, facing: Vector2, outline: Color, skin: Color) -> void:
	draw_circle(center, HEAD_RADIUS + OUTLINE_STEP, outline)
	draw_circle(center, HEAD_RADIUS, skin)
	var eye: Vector2 = center + facing * (HEAD_RADIUS * 0.55) + Vector2(-1.0, -1.0)
	draw_rect(Rect2(eye, Vector2(2.0, 2.0)), outline)


## Шляпа: широкие поля и тулья — по ней роль читается издалека.
func _draw_hat(center: Vector2, outline: Color, brim_color: Color, crown_color: Color) -> void:
	_draw_hat_shaped(
		center,
		outline,
		brim_color,
		crown_color,
		CROWN_SIZE.y,
		Color(0.0, 0.0, 0.0, 0.0)
	)


## Шляпа с настраиваемой тульей и лентой: цилиндр денди и лента стрелка.
func _draw_hat_shaped(
	center: Vector2,
	outline: Color,
	brim_color: Color,
	crown_color: Color,
	crown_height: float,
	band_color: Color
) -> void:
	var brim_top: float = center.y - HEAD_RADIUS - BRIM_HEIGHT * 0.5
	var brim: Rect2 = Rect2(
		Vector2(center.x - BRIM_HALF_WIDTH, brim_top),
		Vector2(BRIM_HALF_WIDTH * 2.0, BRIM_HEIGHT)
	)
	draw_rect(brim.grow(1.0), outline)
	draw_rect(brim, brim_color)
	var crown: Rect2 = Rect2(
		Vector2(center.x - CROWN_SIZE.x * 0.5, brim_top - crown_height),
		Vector2(CROWN_SIZE.x, crown_height)
	)
	draw_rect(crown.grow(1.0), outline)
	draw_rect(crown, crown_color)
	if band_color.a > 0.0:
		draw_rect(
			Rect2(crown.position + Vector2(0.0, crown_height - 3.0), Vector2(CROWN_SIZE.x, 2.0)),
			band_color
		)


## Гость салуна: типаж читается по жилету, робе, цилиндру или плащу.
func _draw_patron(facing: Vector2, outline: Color) -> void:
	var torso: Rect2 = _torso_rect(facing)
	match archetype:
		PatronArchetype.MINER:
			_draw_patron_miner(torso, facing, outline)
		PatronArchetype.DANDY:
			_draw_patron_dandy(torso, facing, outline)
		PatronArchetype.GUNSLINGER:
			_draw_patron_gunslinger(torso, facing, outline)
		_:
			_draw_patron_cowboy(torso, facing, outline)


## Тело гостя: контур, корпус и светлая кромка слева — общая база всех типажей.
func _draw_patron_body(torso: Rect2, body_color: Color, edge_color: Color, outline: Color) -> void:
	draw_rect(torso.grow(OUTLINE_STEP), outline)
	draw_rect(torso, body_color)
	# Светлая кромка слева: корпус не сливается с тёмным полом салуна.
	draw_rect(
		Rect2(torso.position + Vector2(1.0, 1.0), Vector2(2.5, torso.size.y - 2.0)),
		edge_color
	)


## Ковбой: коричневый кожаный жилет и пыльная широкополая шляпа.
func _draw_patron_cowboy(torso: Rect2, facing: Vector2, outline: Color) -> void:
	var leather: Array = Global.PAL["leather"]
	var hat: Array = Global.PAL["dirt"]
	_draw_patron_body(torso, leather[2], leather[0], outline)
	var head_center: Vector2 = _head_center(torso, facing)
	_draw_head(head_center, facing, outline, Global.PAL["skin"][1])
	_draw_hat(head_center, outline, hat[3], hat[4])


## Шахтёр: тёмно-серая рабочая роба, плоская кепка и полоска бороды.
func _draw_patron_miner(torso: Rect2, facing: Vector2, outline: Color) -> void:
	var steel: Array = Global.PAL["steelDark"]
	var stone: Array = Global.PAL["stone"]
	_draw_patron_body(torso, steel[3], steel[1], outline)
	# Рабочая лямка через грудь: роба шахтёра отличается от жилета ковбоя.
	draw_rect(
		Rect2(
			torso.position + Vector2(torso.size.x * 0.5 - 1.5, 3.0),
			Vector2(3.0, torso.size.y - 4.0)
		),
		steel[1]
	)
	var head_center: Vector2 = _head_center(torso, facing)
	_draw_head(head_center, facing, outline, Global.PAL["skin"][1])
	# Плоская кепка: тулья вдвое ниже обычной шляпы.
	_draw_hat_shaped(
		head_center,
		outline,
		stone[3],
		stone[2],
		CROWN_SIZE.y * 0.5,
		Color(0.0, 0.0, 0.0, 0.0)
	)
	# Тёмная полоска бороды внизу лица: шахтёр узнаётся и без шляпы.
	draw_rect(
		Rect2(
			head_center + Vector2(-HEAD_RADIUS * 0.7, HEAD_RADIUS * 0.35),
			Vector2(HEAD_RADIUS * 1.4, HEAD_RADIUS * 0.6)
		),
		stone[4]
	)


## Денди: светлый нарядный жилет с золотой полоской и высокий чёрный цилиндр.
func _draw_patron_dandy(torso: Rect2, facing: Vector2, outline: Color) -> void:
	var pale: Array = Global.PAL["woodPale"]
	var cloth: Array = Global.PAL["cloth"]
	var brass: Array = Global.PAL["brass"]
	_draw_patron_body(torso, pale[0], pale[2], outline)
	# Золотая жилетная полоска и пуговица: наряд читается как щёгольский.
	draw_rect(
		Rect2(torso.position + Vector2(1.0, torso.size.y * 0.45), Vector2(torso.size.x - 2.0, 2.0)),
		brass[0]
	)
	draw_rect(Rect2(torso.get_center() + Vector2(-1.0, 2.0), Vector2(2.0, 2.0)), brass[1])
	var head_center: Vector2 = _head_center(torso, facing)
	_draw_head(head_center, facing, outline, Global.PAL["skin"][0])
	# Цилиндр почти вдвое выше обычной тульи: силуэт денди виден через весь зал.
	_draw_hat_shaped(head_center, outline, cloth[4], cloth[4], CROWN_SIZE.y * 1.9, brass[1])


## Стрелок: тёмный плащ, яркий красный платок и чёрная шляпа с красной лентой.
func _draw_patron_gunslinger(torso: Rect2, facing: Vector2, outline: Color) -> void:
	var cloth: Array = Global.PAL["cloth"]
	var leather: Array = Global.PAL["leather"]
	var barn_red: Array = Global.PAL["barnRed"]
	_draw_patron_body(torso, cloth[4], cloth[2], outline)
	# Плащ шире корпуса: стрелок стоит тёмным силуэтом.
	var cloak: Rect2 = Rect2(
		Vector2(torso.position.x - 2.0, torso.position.y + 3.0),
		Vector2(torso.size.x + 4.0, torso.size.y - 3.0)
	)
	draw_rect(cloak.grow(1.0), outline)
	draw_rect(cloak, cloth[3])
	# Яркий шейный платок: единственное цветное пятно на тёмном плаще.
	draw_rect(
		Rect2(torso.position + Vector2(1.0, 1.0), Vector2(torso.size.x - 2.0, 3.5)),
		barn_red[0]
	)
	var head_center: Vector2 = _head_center(torso, facing)
	_draw_head(head_center, facing, outline, Global.PAL["skin"][1])
	_draw_hat_shaped(head_center, outline, leather[4], leather[4], CROWN_SIZE.y, barn_red[0])


## Хозяйка салуна: бордовое платье с кремовым подолом, волосы собраны в узел.
func _draw_lady(facing: Vector2, outline: Color) -> void:
	var body: Rect2 = _torso_rect(facing)
	var skirt_top: float = body.position.y + body.size.y * 0.55
	var skirt: Rect2 = Rect2(
		Vector2(body.position.x - 4.0, skirt_top),
		Vector2(body.size.x + 8.0, -skirt_top)
	)
	draw_rect(skirt.grow(OUTLINE_STEP), outline)
	draw_rect(skirt, LADY_DRESS_COLOR)
	draw_rect(
		Rect2(Vector2(skirt.position.x + 1.0, skirt.end.y - 2.0), Vector2(skirt.size.x - 2.0, 2.0)),
		LADY_TRIM_COLOR
	)
	draw_rect(body.grow(OUTLINE_STEP), outline)
	draw_rect(body, LADY_DRESS_COLOR)
	draw_rect(
		Rect2(Vector2(body.position.x + 1.0, body.position.y + 1.0), Vector2(body.size.x - 2.0, COLLAR_HEIGHT)),
		LADY_TRIM_COLOR
	)
	var head_center: Vector2 = _head_center(body, facing)
	# Узел волос сзади: по нему видно, куда повёрнута голова.
	draw_circle(head_center - facing * 2.0, HEAD_RADIUS + 1.5, LADY_HAIR_COLOR)
	_draw_head(head_center, facing, outline, Global.PAL["skin"][0])


## Прохожий улицы: синяя ткань и светлая кепка — заметен на пыльной дороге.
func _draw_walker(facing: Vector2, outline: Color) -> void:
	var cloth: Array = Global.PAL["cloth"]
	var hat: Array = Global.PAL["woodPale"]
	var torso: Rect2 = _torso_rect(facing)
	draw_rect(torso.grow(OUTLINE_STEP), outline)
	draw_rect(torso, cloth[2])
	draw_rect(
		Rect2(torso.position + Vector2(1.0, 1.0), Vector2(2.5, torso.size.y - 2.0)),
		cloth[1]
	)
	var head_center: Vector2 = _head_center(torso, facing)
	_draw_head(head_center, facing, outline, Global.PAL["skin"][1])
	_draw_hat(head_center, outline, hat[1], hat[0])


