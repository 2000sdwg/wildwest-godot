class_name SaloonLifeManager
extends Node
## SaloonLifeManager — режиссёр живой сцены: считает, сколько гостей должно быть в салуне
## и на улице, выдаёт им точки и реагирует на флаги мира. Формула посещаемости: база от
## атмосферы зала плюс вечерний наплыв.

# ==================== КОНСТАНТЫ ====================
const NPC_SCENE: PackedScene = preload("res://scenes/SaloonNpc.tscn")
const BANDIT_SCENE: PackedScene = preload("res://scenes/Bandit.tscn")
const GROUP_SALOON_NPCS: StringName = &"saloon_npcs"
const GROUP_PLAYER: StringName = &"player"
const VFX_GROUP: StringName = &"vfx"
## Оружейник спавнится кодом и живёт вне группы гостей: population его не считает.
const GROUP_GUNSMITH: StringName = &"gunsmith_npc"
## Свободная точка на улице севернее доски объявлений: не мешает дверям и налётчикам.
const GUNSMITH_SPOT: Vector2 = Vector2(990.0, 235.0)
## Контейнер спавна: пустой Node2D "SaloonNpcs" из World.tscn.
const SPAWN_PARENT_NAME: StringName = &"SaloonNpcs"
## Контейнер налётчиков: пустой Node2D "Bandits" из World.tscn.
const BANDIT_PARENT_NAME: StringName = &"Bandits"

# ==================== ВЕЧЕРНИЙ НАЛЁТ ====================
## Окно налёта: вечер с 18:30 до 20:30 — самое людное время зала.
const INCIDENT_MIN_MINUTE: float = 1110.0
const INCIDENT_MAX_MINUTE: float = 1230.0
## После 21:30 налёт не начинается: зал уже закрывается.
const INCIDENT_WINDOW_END_MINUTE: float = 1290.0
## Награда за отбитый налёт: деньги и атмосфера зала.
const INCIDENT_REWARD_MONEY: int = 15
const INCIDENT_REWARD_ATMO: int = 8
## Точки спавна налётчиков прямо перед распашными дверьми салуна.
const RAID_SPAWN_SPOTS: Array[Vector2] = [
	Vector2(965.0, 418.0),
	Vector2(995.0, 476.0),
	Vector2(1035.0, 446.0),
]
## Куда налётчики заходят внутри зала: стойка, столы и центр.
const RAID_TARGETS: Array[Vector2] = [
	Vector2(540.0, 380.0),
	Vector2(560.0, 520.0),
	Vector2(660.0, 448.0),
]
## Оружие налётчиков и их здоровье: короткие стволы, чтобы бой был честным.
const RAID_WEAPONS: Array[String] = ["lightning", "walker", "lightning"]
const RAID_HP: int = 65
## Тревога родилась у дверей салуна: отсюда расходится паника гостей.
const RAID_ALARM_POS: Vector2 = Vector2(896.0, 448.0)
## Если героя нет в сцене, тревога показывается над залом.
const RAID_ALERT_FALLBACK_POS: Vector2 = Vector2(540.0, 360.0)
## Клавиша живого теста налёта.
const INCIDENT_TEST_KEY: Key = KEY_I

# ==================== КОНТРАКТ НА ОКРАИНЕ ====================
## Окраина — восток улицы World.tscn: там ждёт цель контракта BOUNTY со свитой.
const OUTSKIRTS_BOSS_POS: Vector2 = Vector2(1470.0, 320.0)
const OUTSKIRTS_ESCORT_POS: Vector2 = Vector2(1510.0, 520.0)
const OUTSKIRTS_BOSS_HP: int = 95
const OUTSKIRTS_ESCORT_HP: int = 60
## Подписи появления цели и её устранения: игрок всегда знает следующий шаг.
const OUTSKIRTS_SPAWN_TEXT: String = "ЦЕЛЬ ЗАМЕЧЕНА НА ВОСТОЧНОЙ ОКРАИНЕ!"
const OUTSKIRTS_DONE_TEXT: String = "ЦЕЛЬ УСТРАНЕНА! ЗАБЕРИТЕ НАГРАДУ НА ДОСКЕ"

## Точки входа и выхода у дверей салуна на улице.
const EXIT_SPOTS: Array[Vector2] = [
	Vector2(960.0, 448.0),
	Vector2(1180.0, 448.0),
]
## Места у барной стойки: гости сидят лицом к бару.
const BAR_SPOTS: Array[Vector2] = [
	Vector2(280.0, 285.0),
	Vector2(360.0, 285.0),
	Vector2(440.0, 285.0),
	Vector2(520.0, 285.0),
]
## Места за столами: по два стула на каждый из трёх столов зала.
const TABLE_SPOTS: Array[Vector2] = [
	Vector2(238.0, 420.0),
	Vector2(322.0, 420.0),
	Vector2(578.0, 420.0),
	Vector2(662.0, 420.0),
	Vector2(258.0, 620.0),
	Vector2(342.0, 620.0),
]
## Прогулочные точки в зале салуна.
const STROLL_SPOTS: Array[Vector2] = [
	Vector2(400.0, 520.0),
	Vector2(560.0, 560.0),
	Vector2(700.0, 360.0),
	Vector2(470.0, 660.0),
]
## Прогулочные точки улицы вокруг салуна.
const STREET_STROLL_SPOTS: Array[Vector2] = [
	Vector2(950.0, 240.0),
	Vector2(1080.0, 300.0),
	Vector2(1200.0, 400.0),
	Vector2(1330.0, 480.0),
	Vector2(1120.0, 600.0),
	Vector2(1420.0, 660.0),
]
## Точки разблокируемых объектов: пианино в углу зала, дартс у северной стены.
const PIANO_SPOT: Vector2 = Vector2(210.0, 660.0)
const DARTS_SPOT: Vector2 = Vector2(780.0, 210.0)

# ==================== ТАРА С ИНГРЕДИЕНТАМИ НА УЛИЦЕ ====================
## Группа разбиваемой тары: по ней проверяется, что спавн не создал дублей.
const GROUP_INGREDIENT_CRATES: StringName = &"ingredient_crates"
## Ящики на улице: вне салуна, не на дверях, Доске, Оружейнике и Поставщике.
const WORLD_CRATE_SPOTS: Array[Vector2] = [
	Vector2(1070.0, 175.0),
	Vector2(1345.0, 315.0),
	Vector2(1135.0, 720.0),
]
## Кактусы на улице: те же правила — открытая пыльная обочина.
const WORLD_CACTUS_SPOTS: Array[Vector2] = [
	Vector2(1015.0, 645.0),
	Vector2(1435.0, 215.0),
	Vector2(1485.0, 615.0),
]

## Формула посетителей: база от атмосферы плюс вечерний наплыв.
const BASE_PATRONS: int = 2
const MAX_ATMO_PATRON_BONUS: int = 6
const EVENING_BONUS: int = 2
const MAX_PATRONS: int = 10
const STREET_WALKERS_DAY: int = 2
const STREET_WALKERS_NIGHT: int = 1

## Границы суток для салуна: вечер с 18:00, ночь с 22:00, утро с 06:00.
const HOUR_EVENING_START: int = 18
const HOUR_NIGHT_START: int = 22
const HOUR_MORNING_START: int = 6
const MINUTES_PER_HOUR: int = 60

## Сколько секунд NPC отдыхает на точке, по типу места.
const DWELL_BAR: float = 22.0
const DWELL_TABLE: float = 18.0
const DWELL_STROLL: float = 12.0
const DWELL_STREET: float = 16.0
const DWELL_LADY: float = 10.0
## Период проверки населения, разброс точки спавна и отступ текста от героя, px.
const POPULATION_CHECK_INTERVAL: float = 1.5
const SPAWN_JITTER: float = 10.0
const FLOAT_TEXT_OFFSET: Vector2 = Vector2(0.0, -72.0)
## Клавиша живого теста разблокировок и число её состояний.
const TEST_FLAGS_KEY: Key = KEY_P
const TEST_FLAGS_STATES: int = 3

# ==================== СОСТОЯНИЕ ====================
## Родитель для спавна: Node2D "SaloonNpcs" из World.tscn.
var spawn_parent: Node2D = null

# ==================== СЛУЖЕБНОЕ ====================
## Кто занял точку: ключ — позиция, значение — NPC. Мёртвые записи чистятся на месте.
var _claimed: Dictionary = {}
## Аккумулятор периода проверки населения.
var _check_timer: float = 0.0
## Счётчик имён, чтобы узлы в отладчике не сливались в один.
var _npc_counter: int = 0
## Шаг тестовой клавиши [P]: пианино, дартс, оба выключены.
var _test_flags_step: int = 0
## Налёт на салун уже случился сегодня: второй раз за вечер зал не штурмуют.
var _incident_done_today: bool = false
## Минута суток, на которой начнётся вечерний налёт текущего дня.
var _incident_trigger_minute: float = 1140.0
## Живые налётчики текущего налёта: по ним считается завершение боя.
var _incident_bandits: Array[Bandit] = []
## id контракта BOUNTY, чью цель окраина уже выставила: смена id — новый спавн.
var _outskirts_bounty_id: String = ""
## Живые цели контракта на окраине: по ним считается зачистка.
var _outskirts_bounty_enemies: Array[Bandit] = []


func _ready() -> void:
	spawn_parent = _resolve_spawn_parent()
	if not Global.flag_changed.is_connected(_on_world_flag_changed):
		Global.flag_changed.connect(_on_world_flag_changed)
	if not Global.day_advanced.is_connected(_on_day_advanced):
		Global.day_advanced.connect(_on_day_advanced)
	# Вечерний налёт случается в разное время: зал не должен ждать его по часам.
	_incident_trigger_minute = randf_range(INCIDENT_MIN_MINUTE, INCIDENT_MAX_MINUTE)
	_check_timer = POPULATION_CHECK_INTERVAL
	call_deferred("_refresh_population")
	# Оружейник появляется на улице один раз за сессию: повторный спавн не плодит дублей.
	call_deferred("_ensure_gunsmith")
	# Уличная тара с ингредиентами: ящики и кактусы живут вне зала.
	call_deferred("_ensure_ingredient_props")


func _process(delta: float) -> void:
	_update_incident()
	_update_outskirts_bounty()
	_check_timer -= delta
	if _check_timer > 0.0:
		return
	_check_timer = POPULATION_CHECK_INTERVAL
	_refresh_population()


func _unhandled_input(event: InputEvent) -> void:
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	var code: Key = key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
	if code == INCIDENT_TEST_KEY and not Global.ui_modal_open:
		_handle_incident_test()
		get_viewport().set_input_as_handled()
		return
	if code != TEST_FLAGS_KEY:
		return
	_cycle_test_flags()
	get_viewport().set_input_as_handled()

# ==================== ПУБЛИЧНЫЙ API ====================

## Заявка NPC на новое место: роль выбирает пул точек, ночь отправляет гостей домой.
func request_next_spot(npc: SaloonNpc) -> void:
	if npc == null or not is_instance_valid(npc):
		return
	if npc.activity == SaloonNpc.Activity.LEAVING:
		return
	if npc.role == SaloonNpc.Role.PATRON and _is_night_hour(_current_hour()):
		_release_claims(npc)
		npc.start_leaving(_pick_exit_spot())
		return
	# Прошлое место освобождается до выбора нового: иначе NPC копил бы брони.
	_release_claims(npc)
	var spot: Dictionary = _pick_spot_for(npc.role, npc)
	if spot.is_empty():
		# Свободных мест нет: NPC топчется на месте и спросит снова по таймеру.
		npc.assign_spot(npc.global_position, false, DWELL_STROLL)
		return
	var spot_pos: Vector2 = spot["pos"]
	npc.assign_spot(spot_pos, bool(spot["seated"]), float(spot["dwell"]))


## Вечерний налёт: бандиты входят в зал от дверей, мирные разбегаются.
## Повторный вызов во время налёта ничего не делает — бой уже идёт.
func start_saloon_incident() -> void:
	if Global.saloon_incident_active:
		return
	Global.saloon_incident_active = true
	_incident_done_today = true
	_incident_bandits.clear()
	# Аншлаг в зале зовёт третьего налётчика, тихий вечер — только двоих.
	var count: int = 3 if Global.get_effective_atmosphere() >= 50 else 2
	var container: Node = _resolve_bandit_container()
	if container == null:
		Global.saloon_incident_active = false
		return
	for index in range(count):
		var raider: Bandit = BANDIT_SCENE.instantiate() as Bandit
		if raider == null:
			continue
		raider.global_position = RAID_SPAWN_SPOTS[index]
		raider.setup_saloon_raid(RAID_TARGETS[index], RAID_WEAPONS[index], RAID_HP)
		# Узел входит в дерево отложенно: спавн идёт из кадра процесса менеджера.
		container.call_deferred("add_child", raider)
		_incident_bandits.append(raider)
	_alert_saloon_npcs(RAID_ALARM_POS)
	_spawn_float_text("НАЛЁТ НА САЛУН! ЗАЩИТИТЕ ЗАЛ!", Global.PAL["blood"][0])
	Global.stats_changed.emit()

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Проверка населения: ночью гости расходятся, днём добираются до целевого числа.
func _refresh_population() -> void:
	if not is_inside_tree():
		return
	# Мёртвые записи живут в _claimed до первого обращения: чистим до подсчёта населения.
	_prune_freed_claims()
	# Во время налёта зал не наполняется новыми гостями: люди прячутся, а не заходят.
	if Global.saloon_incident_active:
		return
	var hours: int = _current_hour()
	if _is_night_hour(hours):
		_send_patrons_home()
		_trim_street_walkers(STREET_WALKERS_NIGHT)
		return
	_send_lady_home_if_disabled()
	_ensure_lady()
	_ensure_street_walkers(STREET_WALKERS_DAY)
	_ensure_patrons(_target_patron_count(hours))


## Формула посещаемости: атмосфера — база, вечерние часы дают наплыв.
func _target_patron_count(hours: int) -> int:
	var atmo_bonus: int = clampi(
		floori(float(Global.get_effective_atmosphere()) / 15.0),
		0,
		MAX_ATMO_PATRON_BONUS
	)
	var target: int = BASE_PATRONS + atmo_bonus
	if hours >= HOUR_EVENING_START and hours < HOUR_NIGHT_START:
		target += EVENING_BONUS
	return mini(target, MAX_PATRONS)


## Доспавнивает недостающих гостей: ночью сюда не попадаем.
func _ensure_patrons(target: int) -> void:
	var missing: int = target - _count_role(SaloonNpc.Role.PATRON)
	for _index in range(maxi(0, missing)):
		_spawn_npc(SaloonNpc.Role.PATRON)


func _ensure_street_walkers(target: int) -> void:
	var missing: int = target - _count_role(SaloonNpc.Role.STREET_WALKER)
	for _index in range(maxi(0, missing)):
		_spawn_npc(SaloonNpc.Role.STREET_WALKER)


## Хозяйка зала держится одной: второй такой же NPC за стойкой смотрелся бы дублем.
func _ensure_lady() -> void:
	if not Global.has_flag("saloon_lady_enabled"):
		return
	if _count_role(SaloonNpc.Role.SALOON_LADY) > 0:
		return
	_spawn_npc(SaloonNpc.Role.SALOON_LADY)


func _send_lady_home_if_disabled() -> void:
	if Global.has_flag("saloon_lady_enabled"):
		return
	for npc in _npcs_of_role(SaloonNpc.Role.SALOON_LADY):
		if not is_instance_valid(npc):
			continue
		_release_claims(npc)
		npc.start_leaving(_pick_exit_spot())


## Ночь: гости уходят к дверям и удаляются, точки освобождаются заранее.
func _send_patrons_home() -> void:
	for npc in _npcs_of_role(SaloonNpc.Role.PATRON):
		if not is_instance_valid(npc):
			continue
		_release_claims(npc)
		npc.start_leaving(_pick_exit_spot())


## Ночью на улице остаётся максимум один прохожий.
func _trim_street_walkers(limit: int) -> void:
	var walkers: Array[SaloonNpc] = _npcs_of_role(SaloonNpc.Role.STREET_WALKER)
	var extra: int = walkers.size() - limit
	if extra <= 0:
		return
	for index in range(extra):
		var npc: SaloonNpc = walkers[index]
		if not is_instance_valid(npc):
			continue
		_release_claims(npc)
		npc.start_leaving(_pick_exit_spot())


## Создаёт NPC: точка выдаётся до add_child, чтобы он сразу пошёл в нужную сторону.
func _spawn_npc(role: SaloonNpc.Role) -> void:
	var spawn_root: Node2D = _resolve_spawn_parent()
	if spawn_root == null:
		return
	var npc: SaloonNpc = NPC_SCENE.instantiate() as SaloonNpc
	if npc == null:
		return
	_npc_counter += 1
	npc.name = "SaloonNpc%d" % _npc_counter
	npc.role = role
	npc.position = _spawn_point_for(role)
	var spot: Dictionary = _pick_spot_for(role, npc)
	if not spot.is_empty():
		var spot_pos: Vector2 = spot["pos"]
		npc.assign_spot(spot_pos, bool(spot["seated"]), float(spot["dwell"]))
	spawn_root.call_deferred("add_child", npc)


## Точка появления: гости и хозяйка входят с улицы, прохожие появляются на дороге.
func _spawn_point_for(role: SaloonNpc.Role) -> Vector2:
	var base: Vector2 = _pick_exit_spot()
	if role == SaloonNpc.Role.STREET_WALKER:
		base = STREET_STROLL_SPOTS[randi() % STREET_STROLL_SPOTS.size()]
	return base + Vector2(randf_range(-SPAWN_JITTER, SPAWN_JITTER), randf_range(-SPAWN_JITTER, SPAWN_JITTER))


## Выбирает свободную точку под роль и сразу закрепляет её за NPC.
func _pick_spot_for(role: SaloonNpc.Role, npc: Node) -> Dictionary:
	_prune_freed_claims()
	var candidates: Array[Dictionary] = _candidates_for(role)
	if candidates.is_empty():
		return {}
	candidates.shuffle()
	for spot in candidates:
		var spot_pos: Vector2 = spot["pos"]
		if not _is_spot_free(spot_pos):
			continue
		_claimed[spot_pos] = npc
		return spot
	return {}


## Пул точек по роли: гость идёт к бару, столу, пианино или дартсу, прохожий — на улицу.
func _candidates_for(role: SaloonNpc.Role) -> Array[Dictionary]:
	var spots: Array[Dictionary] = []
	match role:
		SaloonNpc.Role.SALOON_LADY:
			_add_spot_entries(spots, STROLL_SPOTS, false, DWELL_LADY)
			_add_spot_entries(spots, TABLE_SPOTS, false, DWELL_LADY)
		SaloonNpc.Role.STREET_WALKER:
			_add_spot_entries(spots, STREET_STROLL_SPOTS, false, DWELL_STREET)
		_:
			_add_spot_entries(spots, BAR_SPOTS, true, DWELL_BAR)
			_add_spot_entries(spots, TABLE_SPOTS, true, DWELL_TABLE)
			_add_spot_entries(spots, STROLL_SPOTS, false, DWELL_STROLL)
			if Global.has_flag("has_piano"):
				spots.append(_spot_entry(PIANO_SPOT, true, DWELL_BAR))
			if Global.has_flag("has_darts"):
				spots.append(_spot_entry(DARTS_SPOT, false, DWELL_STROLL))
	return spots


func _add_spot_entries(target: Array[Dictionary], source: Array[Vector2], seated: bool, dwell: float) -> void:
	for spot_pos in source:
		target.append(_spot_entry(spot_pos, seated, dwell))


func _spot_entry(spot_pos: Vector2, seated: bool, dwell: float) -> Dictionary:
	return {
		"pos": spot_pos,
		"seated": seated,
		"dwell": dwell,
	}


## Точка свободна, если её не занял живой NPC: записи об удалённых чистятся здесь же.
func _is_spot_free(spot_pos: Vector2) -> bool:
	if not _claimed.has(spot_pos):
		return true
	# Значение берётся как Variant: приведение к типу освобождённого объекта роняет каст.
	var raw: Variant = _claimed[spot_pos]
	if is_instance_valid(raw):
		return false
	_claimed.erase(spot_pos)
	return true


## Освобождает все точки NPC: он уходит или выбирает новое место.
func _release_claims(npc: Node) -> void:
	var target_valid: bool = npc != null and is_instance_valid(npc)
	for spot_pos in _claimed.keys():
		var raw: Variant = _claimed[spot_pos]
		if not is_instance_valid(raw):
			_claimed.erase(spot_pos)
			continue
		if target_valid and raw == npc:
			_claimed.erase(spot_pos)


## Убирает из _claimed записи, чей держатель уже удалён: иначе Dictionary копит мёртвые ссылки.
func _prune_freed_claims() -> void:
	if _claimed.is_empty():
		return
	for spot_pos in _claimed.keys():
		var raw: Variant = _claimed[spot_pos]
		if not is_instance_valid(raw):
			_claimed.erase(spot_pos)


## Текущий час суток: салун живёт по тем же часам, что и HUD.
func _current_hour() -> int:
	var minutes: int = int(clampf(Global.time_minutes, 0.0, Global.MINUTES_PER_DAY - 1.0))
	return floori(float(minutes) / float(MINUTES_PER_HOUR))


func _is_night_hour(hours: int) -> bool:
	return hours >= HOUR_NIGHT_START or hours < HOUR_MORNING_START


func _pick_exit_spot() -> Vector2:
	return EXIT_SPOTS[randi() % EXIT_SPOTS.size()]


## Сколько NPC роли сейчас в сцене: уходящие не считаются.
func _count_role(role: SaloonNpc.Role) -> int:
	return _npcs_of_role(role).size()


func _npcs_of_role(role: SaloonNpc.Role) -> Array[SaloonNpc]:
	var found: Array[SaloonNpc] = []
	if not is_inside_tree():
		return found
	for node in get_tree().get_nodes_in_group(GROUP_SALOON_NPCS):
		# Группа может отдать ссылку на уже освобождённый узел: каст делаем только для живых.
		var raw: Variant = node
		if not is_instance_valid(raw):
			continue
		var npc: SaloonNpc = raw as SaloonNpc
		if npc == null or npc.is_queued_for_deletion():
			continue
		if npc.role != role:
			continue
		if npc.activity == SaloonNpc.Activity.LEAVING:
			continue
		found.append(npc)
	return found


## Оружейник на улице: узел спавнится кодом, повторный вызов не создаёт двойника.
func _ensure_gunsmith() -> void:
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group(GROUP_GUNSMITH):
		# Живой узел в группе уже есть: второй кузнец не нужен.
		var raw: Variant = node
		if is_instance_valid(raw):
			return
	var gunsmith: GunsmithNpc = GunsmithNpc.new()
	gunsmith.name = "GunsmithNpc"
	gunsmith.position = GUNSMITH_SPOT
	var parent: Node = _resolve_spawn_parent()
	if parent == null:
		parent = get_tree().current_scene
	if parent == null:
		return
	# Узел входит в дерево отложенно: спавн идёт из кадра _ready менеджера.
	parent.call_deferred("add_child", gunsmith)


## Уличная тара с ингредиентами: три ящика и три кактуса в открытых точках дороги.
## Повторный вызов не плодит дублей: живой узел в группе останавливает спавн.
func _ensure_ingredient_props() -> void:
	if not is_inside_tree():
		return
	if _has_ingredient_crates():
		return
	var parent: Node = _resolve_spawn_parent()
	if parent == null:
		parent = get_tree().current_scene
	if parent == null:
		return
	for index in range(WORLD_CRATE_SPOTS.size()):
		var crate: IngredientCrate = IngredientCrate.new()
		crate.name = "IngredientCrate%d" % (index + 1)
		crate.prop_kind = "crate"
		crate.is_camp_loot = false
		crate.position = WORLD_CRATE_SPOTS[index]
		# Узел входит в дерево отложенно: спавн идёт из кадра _ready менеджера.
		parent.call_deferred("add_child", crate)
	for index in range(WORLD_CACTUS_SPOTS.size()):
		var cactus: IngredientCrate = IngredientCrate.new()
		cactus.name = "IngredientCactus%d" % (index + 1)
		cactus.prop_kind = "cactus"
		cactus.is_camp_loot = false
		cactus.position = WORLD_CACTUS_SPOTS[index]
		parent.call_deferred("add_child", cactus)


## Есть ли уже живая тара в сцене: по группе, без путей к узлам.
func _has_ingredient_crates() -> bool:
	for node in get_tree().get_nodes_in_group(GROUP_INGREDIENT_CRATES):
		var raw: Variant = node
		if is_instance_valid(raw):
			return true
	return false


## Узел-контейнер для NPC: пустой Node2D "SaloonNpcs" из World.tscn.
func _resolve_spawn_parent() -> Node2D:
	if spawn_parent != null and is_instance_valid(spawn_parent):
		return spawn_parent
	if not is_inside_tree():
		return null
	var scene: Node = get_tree().current_scene
	if scene == null:
		return null
	var found: Node = scene.find_child(String(SPAWN_PARENT_NAME), true, false)
	spawn_parent = found as Node2D
	return spawn_parent


## Контейнер налётчиков: пустой Node2D "Bandits" из World.tscn, иначе корень сцены.
func _resolve_bandit_container() -> Node:
	if not is_inside_tree():
		return null
	var scene: Node = get_tree().current_scene
	if scene == null:
		return null
	var found: Node = scene.find_child(String(BANDIT_PARENT_NAME), true, false)
	if found != null:
		return found
	return scene


## Контракт на окраине: спавн цели по id, затем ожидание зачистки и сдача на доске.
func _update_outskirts_bounty() -> void:
	var quest: Dictionary = Global.get_active_quest(Global.QuestBranch.BOUNTY)
	if quest.is_empty() or int(quest.get("stage", 0)) != 1:
		return
	if String(quest.get("location_mode", "")) != "outskirts":
		return
	var quest_id: String = String(quest.get("id", ""))
	if quest_id.is_empty():
		return
	# Новый контракт — новая цель: старые тела уже не считаются, id сменился.
	if _outskirts_bounty_id != quest_id:
		_spawn_outskirts_bounty(quest)
		return
	if _count_live_outskirts_enemies() > 0:
		return
	_outskirts_bounty_enemies.clear()
	_outskirts_bounty_id = ""
	Global.mark_branch_ready_to_turn_in(Global.QuestBranch.BOUNTY)
	_spawn_float_text(OUTSKIRTS_DONE_TEXT, Global.PAL["brass"][0])


## Выставляет цель контракта: главарь и подручный на восточной окраине улицы.
func _spawn_outskirts_bounty(quest: Dictionary) -> void:
	_outskirts_bounty_id = String(quest.get("id", ""))
	_outskirts_bounty_enemies.clear()
	var container: Node = _resolve_bandit_container()
	if container == null:
		return
	var boss: Bandit = _make_outskirts_bandit(
		"OutskirtsBoss",
		OUTSKIRTS_BOSS_POS,
		"walker",
		OUTSKIRTS_BOSS_HP,
		Vector2(0.0, 120.0)
	)
	if boss == null:
		return
	# Цель контракта на окраине — полноценный Босс: золотая лента, полоса HP и щедрый дроп.
	boss.promote_to_boss(String(quest.get("target_name", "Главарь")), 0)
	container.call_deferred("add_child", boss)
	_outskirts_bounty_enemies.append(boss)
	var escort: Bandit = _make_outskirts_bandit(
		"OutskirtsEscort",
		OUTSKIRTS_ESCORT_POS,
		"lightning",
		OUTSKIRTS_ESCORT_HP,
		Vector2(-90.0, 0.0)
	)
	if escort != null:
		container.call_deferred("add_child", escort)
		_outskirts_bounty_enemies.append(escort)
	_spawn_float_text(OUTSKIRTS_SPAWN_TEXT, Global.PAL["brass"][0])


## Готовит бандита до add_child: _ready арендует здоровье по max_hp и помнит патруль.
func _make_outskirts_bandit(
	bandit_name: String,
	spawn_pos: Vector2,
	weapon: String,
	max_health: int,
	offset: Vector2
) -> Bandit:
	var bandit: Bandit = BANDIT_SCENE.instantiate() as Bandit
	if bandit == null:
		return null
	bandit.name = bandit_name
	bandit.position = spawn_pos
	bandit.weapon_id = weapon
	bandit.max_hp = max_health
	bandit.patrol_offset = offset
	return bandit


## Живые цели контракта: трупы остаются в группе, но в счёт не идут.
func _count_live_outskirts_enemies() -> int:
	var alive: int = 0
	var survivors: Array[Bandit] = []
	for entry in _outskirts_bounty_enemies:
		# Сначала Variant и проверка жизни: каст к Bandit у освобождённого узла бросает ошибку.
		var raw: Variant = entry
		if not is_instance_valid(raw):
			continue
		var bandit: Bandit = raw as Bandit
		if bandit == null:
			continue
		survivors.append(bandit)
		if bandit.state != Bandit.State.DEAD:
			alive += 1
	_outskirts_bounty_enemies = survivors
	return alive


## Часы налёта: вечерний запуск один раз в день и завершение боя по последнему налётчику.
func _update_incident() -> void:
	if Global.saloon_incident_active:
		if _count_live_raiders() <= 0:
			_finish_saloon_incident()
		return
	if _incident_done_today:
		return
	if Global.time_minutes < _incident_trigger_minute:
		return
	if Global.time_minutes >= INCIDENT_WINDOW_END_MINUTE:
		return
	start_saloon_incident()


## Сколько налётчиков ещё на ногах: освобождённые узлы в счёт не идут.
func _count_live_raiders() -> int:
	var alive: int = 0
	var survivors: Array[Bandit] = []
	for entry in _incident_bandits:
		# Сначала Variant и проверка жизни: каст к Bandit у освобождённого узла бросает ошибку.
		var raw: Variant = entry
		if not is_instance_valid(raw):
			continue
		var bandit: Bandit = raw as Bandit
		if bandit == null:
			continue
		survivors.append(bandit)
		if bandit.state != Bandit.State.DEAD:
			alive += 1
	_incident_bandits = survivors
	return alive


## Налёт отбит: награда, спокойствие гостей и итоговая строка над героем.
func _finish_saloon_incident() -> void:
	if not Global.saloon_incident_active:
		return
	Global.saloon_incident_active = false
	_incident_bandits.clear()
	Global.add_loot_or_quest_money(INCIDENT_REWARD_MONEY)
	Global.add_atmosphere(INCIDENT_REWARD_ATMO)
	for node in get_tree().get_nodes_in_group(GROUP_SALOON_NPCS):
		if not is_instance_valid(node):
			continue
		if node.has_method("calm_down"):
			node.call("calm_down")
	_spawn_float_text(
		"НАЛЁТ ОТБИТ! +$%d • Атмосфера +%d" % [INCIDENT_REWARD_MONEY, INCIDENT_REWARD_ATMO],
		Global.PAL["brass"][0]
	)


## Мирные слышат тревогу: паника расходится от дверей салуна по всему залу.
func _alert_saloon_npcs(alarm_pos: Vector2) -> void:
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group(GROUP_SALOON_NPCS):
		if not is_instance_valid(node):
			continue
		if not node.has_method("on_saloon_gunfire"):
			continue
		node.call("on_saloon_gunfire", alarm_pos)


## Тестовая клавиша [I]: запуск налёта вручную или отказ, если бой уже идёт.
func _handle_incident_test() -> void:
	if Global.saloon_incident_active:
		_spawn_float_text("НАЛЁТ УЖЕ ИДЁТ!", Global.PAL["blood"][0])
		return
	start_saloon_incident()


## Флаг мира изменился: пианино и дартс сразу меняют число гостей.
func _on_world_flag_changed(_flag_name: String, _value: bool) -> void:
	call_deferred("_refresh_population")


## Новый день: утром салун снова собирает посетителей, а вечером ждёт новый налёт.
func _on_day_advanced(_new_day: int) -> void:
	_incident_done_today = false
	_incident_bandits.clear()
	_incident_trigger_minute = randf_range(INCIDENT_MIN_MINUTE, INCIDENT_MAX_MINUTE)
	call_deferred("_refresh_population")


## Тестовая клавиша [P]: пианино → дартс → оба выключены, с отчётом в мире.
func _cycle_test_flags() -> void:
	_test_flags_step += 1
	if _test_flags_step > TEST_FLAGS_STATES:
		_test_flags_step = 1
	Global.set_flag("has_piano", _test_flags_step == 1)
	Global.set_flag("has_darts", _test_flags_step == 2)
	_spawn_float_text(_flags_report(), Global.PAL["brass"][0])
	_refresh_population()


## Отчёт о разблокировках: подсказка в мире, а не чтение плашки HUD.
func _flags_report() -> String:
	var piano: String = "ДА" if Global.has_flag("has_piano") else "нет"
	var darts: String = "ДА" if Global.has_flag("has_darts") else "нет"
	return "ПИАНИНО: %s | ДАРТС: %s" % [piano, darts]


## Всплывающий текст над героем: менеджер эффектов ищется по группе "vfx".
func _spawn_float_text(text: String, color: Color) -> void:
	if not is_inside_tree():
		return
	var vfx: VfxManager = get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager
	if vfx == null:
		return
	var anchor: Vector2 = FLOAT_TEXT_OFFSET
	var player: Node2D = get_tree().get_first_node_in_group(GROUP_PLAYER) as Node2D
	if player != null:
		anchor += player.global_position
	else:
		var camera: Camera2D = get_viewport().get_camera_2d()
		if camera != null:
			anchor += camera.global_position
		else:
			anchor += RAID_ALERT_FALLBACK_POS
	vfx.spawn_float_text(anchor, text, color)
