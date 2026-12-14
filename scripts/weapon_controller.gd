class_name WeaponController
extends Node
## WeaponController — вся стрельба героя: смена ствола, взвод курка, покаморная
## перезарядка, отдача и спавн пуль. Логика перенесена из old_js_reference/js/sim.js
## (tryFire, tryCock, openReload, insertOneRound, executeShot).

signal weapon_changed(weapon_id: String)
signal ammo_updated(weapon_state: Dictionary)
signal shot_fired(muzzle_pos: Vector2, angle: float)
signal dry_fired()
signal shell_ejected(pos: Vector2, eject_angle: float)
## Изменился слот барабана/трубы: оверлей перезарядки вспыхивает на этом индексе
## (-1 — изменились сразу все слоты, например после «высыпать всё»).
signal slot_changed(slot_index: int, was_insert: bool)

# ==================== КОНСТАНТЫ ====================
## Сцена пули — спавнится из дула в мир.
const BULLET_SCENE: PackedScene = preload("res://scenes/Bullet.tscn")
## Клавиши 1..4 в порядке Global.WEAPON_ORDER.
const WEAPON_KEYS: Array[int] = [KEY_1, KEY_2, KEY_3, KEY_4]
## Группа менеджера эффектов и доля recoil_push, уходящая в тряску камеры.
const VFX_GROUP: StringName = &"vfx"
const SHAKE_PER_PUSH: float = 0.75
## Группа бандитов: выстрел слышен всем, кто ещё способен воевать.
const BANDIT_GROUP: StringName = &"bandits"
## Группа мирных NPC: выстрел в салуне поднимает панику в зале и у дверей.
const SALOON_NPC_GROUP: StringName = &"saloon_npcs"
## Радиус паники от дула: за его пределами гости не слышат выстрел, px.
const SALOON_ALERT_RADIUS: float = 440.0
## Центр салуна: выстрел рядом с ним тоже пугает зал.
const SALOON_CENTER: Vector2 = Vector2(512.0, 448.0)
const SALOON_CENTER_RADIUS: float = 420.0
## Куда летят гильзы: барабан бьёт вправо-вниз, скоба Winchester — вправо-вверх.
const REVOLVER_EJECT_ANGLE: float = 0.65
const LEVER_EJECT_ANGLE: float = 0.45
## Ручная вставка кликом идёт быстрее шага [R]: игрок успевает пересобрать очередь.
const MANUAL_RELOAD_SPEED_MULT: float = 0.75
## Выемка патрона короче вставки: гильза выходит легче, чем садится новая.
const UNLOAD_TIME_MULT: float = 0.35
## Кулачный удар: сектор от центра героя — радиус, косинус конуса (~±56°) и маска стен.
## Мирные NPC (слой 32) не попадают ни в одну маску: драка в зале их не задевает.
const MELEE_HIT_RADIUS: float = 82.0
const MELEE_CONE_COS: float = 0.55
const MELEE_CLOSE_DIST: float = 22.0
const MELEE_WALL_MASK: int = 1
## Группа разбиваемой утвари: кулак бьёт бутылки и лампы, пока они целы.
const SHOOTABLE_PROP_GROUP: StringName = &"shootable_props"
## Отталкивание бандита ударом и тряска камеры от попадания кулаком.
const MELEE_KNOCKBACK: float = 240.0
const MELEE_SHAKE: float = 3.4
## Группа прицела: хитмаркер попадания живёт на нём.
const CROSSHAIR_GROUP: StringName = &"crosshair"

# ==================== ЭКСПОРТ ====================
## Герой, которому принадлежит оружие. Пусто — берётся owner.
@export var player: Player = null
## Порядок стволов под клавиши 1..4.
@export var weapon_ids: Array[String] = ["walker", "lightning", "winchester", "fists"]

# ==================== СОСТОЯНИЕ ====================
## Индекс активного ствола в weapon_ids.
var weapon_index: int = 0
## Состояние ствола: каморы, ammo, spent, cylinder_idx, cocked.
var weapon_state: Dictionary = {}
## Состояние каждого ствола по id: смена [1-4] не стирает заряженные спецпатроны.
var _weapon_states: Dictionary = {}
## Открыт барабан/окно подачи — стрельба заблокирована.
var is_reloading: bool = false
## Взведено ли оружие (после выстрела SA/lever — false).
var is_cocked: bool = true
## Остаток взвода курка/скобы, сек.
var cock_timer: float = 0.0
## Остаток тяги спуска у самовзводного Lightning, сек.
var da_pull_timer: float = 0.0
## Остаток паузы двойного действия, сек.
var da_cooldown_timer: float = 0.0
## Остаток анимации вставки патрона, сек.
var insert_timer: float = 0.0
## Стреляная гильза ждёт выброса скобой.
var chamber_spent: bool = false
## Тип последнего выстрелянного патрона: на нём построят эффекты попадания (Шаг 1.2).
var last_fired_ammo_kind: String = Global.AMMO_KIND_STANDARD
## Чередование рук в драке: +1 правая, -1 левая; удар меняет руку каждый раз.
var _next_punch_hand: int = 1

# ==================== СЛУЖЕБНОЕ ====================
## Выбранный тип патрона по типу боеприпаса: панель оверлея пишет сюда выбор игрока.
var _selected_ammo_by_type: Dictionary = {
	"revolver": Global.AMMO_KIND_STANDARD,
	"rifle": Global.AMMO_KIND_STANDARD,
}
## Длительность текущей вставки/выемки: по ней считается полоска прогресса оверлея.
var _insert_duration: float = 0.22
## Барабан/окно закроются сами, когда дотлеет таймер вставки.
var _auto_close_pending: bool = false
## Скоба Winchester уже выбросила гильзу в текущем взводе — второй раз не звенит.
var _lever_ejected: bool = false
## Внутренние часы для дрожи спуска (sim.js: state.time).
var _time: float = 0.0


func _ready() -> void:
	if player == null:
		player = owner as Player
	if player == null:
		push_warning("WeaponController: Player не найден, стрельба отключена.")
		set_process(false)
		set_process_unhandled_input(false)
		return
	# Герой стартует с первым открытым стволом: закрытые сюжетом стволы не выдаются.
	var start_slot: int = 0
	for index in range(weapon_ids.size()):
		if Global.is_weapon_unlocked(weapon_ids[index]):
			start_slot = index
			break
	_equip(start_slot, true)


func _process(delta: float) -> void:
	if player == null:
		return
	# Перекат, смерть, модальное окно и швабра в руках закрывают барабан: руки не свободны.
	if is_reloading and (
		player.is_rolling
		or player.is_dead
		or Global.ui_modal_open
		or Global.has_mop_equipped
	):
		close_reload()
	# В слоу-мо механизмы героя живут быстрее мира: таймеры получают его время.
	var eff_delta: float = delta * Global.get_player_time_comp()
	_time += eff_delta
	_tick_cock(eff_delta)
	_tick_double_action(eff_delta)
	_tick_insert(eff_delta)


func _unhandled_input(event: InputEvent) -> void:
	if player == null:
		return
	# Модальный блок UI перехватывает мышь и клавиши: в диалоге и магазине не стреляем.
	if Global.ui_modal_open:
		return
	# Со шваброй руки заняты: стрельба, взвод и перезарядка молчат до [1-3] или [Q].
	# Ствол поверх швабры не рисуется: Player._draw сам выбирает черенок вместо ствола.
	if Global.has_mop_equipped:
		var mop_key: InputEventKey = event as InputEventKey
		var mop_pressed: bool = mop_key != null and mop_key.pressed and not mop_key.echo
		var mop_code: Key = KEY_NONE
		if mop_pressed:
			mop_code = (
				mop_key.physical_keycode
				if mop_key.physical_keycode != KEY_NONE
				else mop_key.keycode
			)
		# [Q] только убирает швабру: слоу-мо не должно включиться этим же нажатием.
		if mop_pressed and mop_code == KEY_Q:
			Global.set_mop_equipped(false)
			get_viewport().set_input_as_handled()
			return
		var wants_weapon: bool = (
			mop_pressed
			and (
				mop_code == KEY_1
				or mop_code == KEY_2
				or mop_code == KEY_3
			)
		)
		# Колёсико мыши тоже освобождает руки: прокрутка убирает швабру и меняет ствол.
		var wheel_step: int = _wheel_step(event)
		if wheel_step != 0:
			Global.set_mop_equipped(false)
			cycle_weapon(wheel_step)
			get_viewport().set_input_as_handled()
			return
		if not wants_weapon:
			return
		# Выбор оружия возвращает швабру на стойку и срабатывает этим же нажатием.
		Global.set_mop_equipped(false)
	var key_event: InputEventKey = event as InputEventKey
	if key_event != null:
		if not key_event.pressed or key_event.echo:
			return
		_handle_key(key_event)
		return
	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event != null:
		_handle_mouse(mouse_event)

# ==================== ВВОД ====================

func _handle_key(event: InputEventKey) -> void:
	var code: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	var slot: int = WEAPON_KEYS.find(code)
	if slot != -1:
		select_weapon(slot)
		return
	match code:
		KEY_ESCAPE:
			# [Esc] сначала закрывает барабан: меню паузы не открывается поверх перезарядки.
			if is_reloading:
				close_reload()
				get_viewport().set_input_as_handled()
		KEY_R:
			try_reload()
		KEY_SHIFT:
			try_cock()


func _handle_mouse(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_RIGHT:
			player.is_focusing = event.pressed
			# Прицеливание закрывает барабан: руки заняты стволом (sim.js: peeking).
			if event.pressed and is_reloading:
				close_reload()
		MOUSE_BUTTON_LEFT:
			if event.pressed:
				try_fire()
		MOUSE_BUTTON_WHEEL_UP:
			# Перезарядка держит руки: колёсико молчит, пока открыт барабан.
			if event.pressed and not is_reloading:
				cycle_weapon(-1)
		MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed and not is_reloading:
				cycle_weapon(1)


## Шаг прокрутки колёсика: -1 вверх, +1 вниз, 0 — это не колёсико или не нажатие.
func _wheel_step(event: InputEvent) -> int:
	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event == null or not mouse_event.pressed:
		return 0
	if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
		return -1
	if mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		return 1
	return 0

# ==================== ПУБЛИЧНЫЙ API ====================

## id активного ствола; вне диапазона — кулаки.
func get_active_weapon_id() -> String:
	if weapon_index < 0 or weapon_index >= weapon_ids.size():
		return "fists"
	return weapon_ids[weapon_index]


## Копия состояния ствола для HUD и внешних систем.
func get_weapon_state() -> Dictionary:
	return weapon_state


## Прогресс вставки/выемки от 0 до 1: по нему оверлей рисует тонкую полоску.
func get_insert_progress() -> float:
	if insert_timer <= 0.0:
		return 0.0
	return clampf(insert_timer / maxf(0.01, _insert_duration), 0.0, 1.0)


## Выбранный тип патрона активного ствола; кончившийся тип заменяется доступным.
func get_selected_ammo_kind() -> String:
	var ammo_type: String = _active_ammo_type()
	var current: String = str(_selected_ammo_by_type.get(ammo_type, Global.AMMO_KIND_STANDARD))
	if Global.get_ammo_count(ammo_type, current) > 0:
		return current
	# Выбранный тип кончился: берём первый доступный, иначе [R] молчал бы впустую.
	for kind: String in Global.AMMO_KINDS:
		if Global.get_ammo_count(ammo_type, kind) <= 0:
			continue
		_selected_ammo_by_type[ammo_type] = kind
		return kind
	_selected_ammo_by_type[ammo_type] = Global.AMMO_KIND_STANDARD
	return Global.AMMO_KIND_STANDARD


## Запоминает выбор типа патрона: панель оверлея зовёт это кликом по карточке.
func set_selected_ammo_kind(ammo_kind: String) -> void:
	if not Global.AMMO_KINDS.has(ammo_kind):
		return
	var ammo_type: String = _active_ammo_type()
	if Global.get_ammo_count(ammo_type, ammo_kind) <= 0:
		return
	_selected_ammo_by_type[ammo_type] = ammo_kind
	ammo_updated.emit(weapon_state)


## Переключает ствол по номеру слота (0..3 — клавиши 1..4).
func select_weapon(slot: int) -> void:
	if player == null:
		return
	if slot < 0 or slot >= weapon_ids.size():
		return
	# Закрытый сюжетом ствол не выдаётся: клавиша молчит, пока прогрессия его не откроет.
	if not Global.is_weapon_unlocked(weapon_ids[slot]):
		return
	if slot == weapon_index and not weapon_state.is_empty():
		return
	if is_reloading:
		close_reload()
	da_pull_timer = 0.0
	cock_timer = 0.0
	_equip(slot, true)


## Колёсико мыши: следующий (+1) или предыдущий (-1) открытый ствол по кругу.
## Закрытые сюжетом стволы пропускаются, поэтому прокрутка не выдаёт чужое оружие.
func cycle_weapon(step: int) -> void:
	if player == null or weapon_ids.is_empty() or step == 0:
		return
	var count: int = weapon_ids.size()
	for offset in range(1, count + 1):
		var idx: int = posmod(weapon_index + step * offset, count)
		if not Global.is_weapon_unlocked(weapon_ids[idx]):
			continue
		# Единственный открытый ствол не переключается сам на себя.
		if idx == weapon_index:
			return
		select_weapon(idx)
		return


## Взвод курка (SA) или досыл скобы (lever). Двойное действие взводится само.
func try_cock() -> void:
	if player == null or player.is_dead or player.is_rolling:
		return
	var weapon: Dictionary = _current_weapon()
	var action: String = str(weapon.get("action", "melee"))
	if action == "da" or action == "melee":
		return
	if is_reloading:
		close_reload()
	if cock_timer > 0.0:
		return
	if action == "sa" and is_cocked:
		return
	if action == "lever" and is_cocked and not chamber_spent:
		return
	if _state_int("ammo") <= 0 and not chamber_spent:
		dry_fired.emit()
		return
	cock_timer = float(weapon.get("cock_time", 0.22))
	_lever_ejected = false


## R: первое нажатие открывает барабан/окно, каждое следующее вставляет 1 патрон.
func try_reload() -> void:
	if player == null or player.is_dead:
		return
	var weapon: Dictionary = _current_weapon()
	if weapon.is_empty():
		return
	if is_reloading:
		# Второе [R] досылает в первый пустой слот, но если досыпать некуда — барабан
		# закрывается: полный ствол и пустой резерв не держат игрока в меню перезарядки.
		var chambers: Array = weapon_state.get("chambers", [])
		var target_idx: int = -1
		for index in range(chambers.size()):
			if str(chambers[index]) == "empty":
				target_idx = index
				break
		if target_idx == -1:
			close_reload()
			return
		var ammo_type: String = str(weapon.get("ammo_type", "none"))
		if Global.get_total_reserve(ammo_type) <= 0:
			close_reload()
			return
		try_load_slot(target_idx, false)
		return
	_open_reload(weapon)


## Закрывает барабан/окно подачи: каморы подводятся под боёк.
func close_reload() -> void:
	if not is_reloading:
		return
	is_reloading = false
	insert_timer = 0.0
	_auto_close_pending = false
	weapon_state["cylinder_open"] = false

	var weapon: Dictionary = _current_weapon()
	if str(weapon.get("ui_shape", "")) == "cylinder":
		var chambers: Array = weapon_state.get("chambers", [])
		# Камора 0 (12 часов) всегда стреляет первой, дальше 1..5 по часовой стрелке.
		for index in range(chambers.size()):
			if Global.is_live_chamber(str(chambers[index])):
				weapon_state["cylinder_idx"] = index
				break
	if str(weapon.get("action", "melee")) == "da":
		_set_cocked(true)
	player.is_reloading = false
	# Курсор прячется только когда модальных окон нет: иначе UI останется без мыши.
	if not Global.ui_modal_open:
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	ammo_updated.emit(weapon_state)


## ЛКМ: закрывает перезарядку, иначе стреляет (с упором в стену стрельбы нет).
func try_fire() -> void:
	if player == null or player.is_dead or player.is_rolling:
		return
	var weapon: Dictionary = _current_weapon()
	if weapon.is_empty():
		return
	if is_reloading:
		close_reload()
		return
	var action: String = str(weapon.get("action", "melee"))
	# Кулаками бьют вплотную к стене: упор ствола блокирует только огнестрел.
	if player.wall_blocked and action != "melee":
		dry_fired.emit()
		return
	if cock_timer > 0.0:
		return

	if action == "melee":
		_try_melee(weapon)
		return
	if action == "da":
		if da_cooldown_timer > 0.0 or da_pull_timer > 0.0:
			return
		if _state_int("ammo") <= 0:
			dry_fired.emit()
			return
		# Тугой самовзвод Lightning: курок досылается за trigger_pull_time.
		da_pull_timer = float(weapon.get("trigger_pull_time", 0.095))
		return

	if not is_cocked:
		dry_fired.emit()
		return
	if _state_int("ammo") <= 0:
		_set_cocked(false)
		dry_fired.emit()
		return
	_shoot(weapon)

# ==================== СМЕНА СТВОЛА ====================

## Ставит ствол из слота, сбрасывает его тайминги и отдаёт параметры герою.
func _equip(slot: int, announce: bool) -> void:
	weapon_index = slot
	var weapon_id: String = get_active_weapon_id()
	var definition: Dictionary = Global.get_weapon_definition(weapon_id)
	# Состояние ствола помнится по id: смена [1-4] не теряет заряженные спецпатроны.
	if _weapon_states.has(weapon_id):
		weapon_state = _weapon_states[weapon_id]
	else:
		weapon_state = Global.create_weapon_state(weapon_id)
		_weapon_states[weapon_id] = weapon_state
	_sync_chamber_spent_from_state()
	_set_cocked(bool(weapon_state.get("cocked", true)))
	cock_timer = 0.0
	da_pull_timer = 0.0
	da_cooldown_timer = 0.0
	insert_timer = 0.0
	_auto_close_pending = false
	is_reloading = false
	player.is_reloading = false
	player.set_weapon_definition(definition)
	player.bloom = minf(player.bloom, 0.06)
	if announce:
		weapon_changed.emit(weapon_id)
	ammo_updated.emit(weapon_state)


func _set_cocked(value: bool) -> void:
	is_cocked = value
	weapon_state["cocked"] = value


## Стреляная гильза живёт и в узле, и в сохранённом состоянии ствола.
func _set_chamber_spent(value: bool) -> void:
	chamber_spent = value
	weapon_state["chamber_spent"] = value


## Возврат к стволу: гильза, которую он ждал выброса, тоже помнится по id.
func _sync_chamber_spent_from_state() -> void:
	chamber_spent = bool(weapon_state.get("chamber_spent", false))


## Целое поле состояния ствола (ammo, spent, cylinder_idx).
func _state_int(key: String) -> int:
	return int(weapon_state.get(key, 0))


func _current_weapon() -> Dictionary:
	return Global.get_weapon_definition(get_active_weapon_id())


## Менеджер эффектов из группы "vfx": спавн гильз не должен зависеть от пути узла.
func _vfx() -> VfxManager:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(VFX_GROUP) as VfxManager

# ==================== ПЕРЕЗАРЯДКА ====================

## Открывает барабан/окно подачи и вытряхивает стреляные гильзы (sim.js: openReload).
func _open_reload(weapon: Dictionary) -> void:
	if player.is_dead or player.is_rolling:
		return
	if str(weapon.get("action", "melee")) == "melee":
		return
	var capacity: int = int(weapon.get("capacity", 0))
	if capacity <= 0:
		return
	# Барабан открывается в любом состоянии: даже полный ствол и пустой резерв
	# не мешают игроку вынуть патроны и пересобрать очередь.

	da_pull_timer = 0.0
	cock_timer = 0.0
	insert_timer = 0.0
	_auto_close_pending = false
	is_reloading = true
	player.is_reloading = true

	if str(weapon.get("ui_shape", "")) == "cylinder":
		_eject_spent_chambers()
		weapon_state["cylinder_open"] = true
		if str(weapon.get("action", "")) == "sa":
			_set_cocked(false)
	# Системный курсор нужен для кликов по каморам: свой прицел в этот момент молчит.
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	ammo_updated.emit(weapon_state)


## Стреляные гильзы покидают каморы — они становятся пустыми под вставку.
func _eject_spent_chambers() -> void:
	var chambers: Array = weapon_state.get("chambers", [])
	var ejected: int = 0
	for index in range(chambers.size()):
		if str(chambers[index]) != "spent":
			continue
		chambers[index] = "empty"
		ejected += 1
	Global.sync_weapon_counts(weapon_state)
	if ejected <= 0 or player == null:
		return

	var eject_angle: float = player.aim_angle + PI * REVOLVER_EJECT_ANGLE
	var vfx: VfxManager = _vfx()
	for _index in range(ejected):
		if vfx != null:
			vfx.spawn_shell(player.global_position, eject_angle)
		shell_ejected.emit(player.global_position, eject_angle)


## Вставляет патрон в конкретный слот: [R] и клик идут через этот же API.
func try_load_slot(slot_index: int, is_manual: bool) -> bool:
	if not is_reloading or insert_timer > 0.0:
		return false
	var weapon: Dictionary = _current_weapon()
	var ammo_type: String = str(weapon.get("ammo_type", "revolver"))
	var ammo_kind: String = get_selected_ammo_kind()
	if Global.get_ammo_count(ammo_type, ammo_kind) <= 0:
		# Пустой резерв: барабан остаётся открытым, игрок вправе разрядить остальное.
		dry_fired.emit()
		return false
	var chambers: Array = weapon_state.get("chambers", [])
	if chambers.is_empty():
		return false

	var actual_idx: int = -1
	if str(weapon.get("ui_shape", "")) == "cylinder":
		if slot_index < 0 or slot_index >= chambers.size():
			return false
		if str(chambers[slot_index]) != "empty":
			return false
		actual_idx = slot_index
	else:
		# Трубчатый магазин подаётся очередью: патрон встаёт в первую дыру слева.
		for index in range(chambers.size()):
			if str(chambers[index]) != "empty":
				continue
			actual_idx = index
			break
		if actual_idx == -1:
			return false

	if not Global.take_ammo_round(ammo_type, ammo_kind):
		dry_fired.emit()
		return false
	chambers[actual_idx] = ammo_kind
	Global.sync_weapon_counts(weapon_state)

	# Ручная вставка кликом короче шага [R]: игрок успевает пересобрать очередь.
	_insert_duration = float(weapon.get("reload_one_time", 0.22))
	if is_manual:
		_insert_duration *= MANUAL_RELOAD_SPEED_MULT
	insert_timer = _insert_duration
	# Полный барабан/магазин закрывается сам, как только патрон сел на место.
	if _state_int("ammo") >= int(weapon.get("capacity", 0)):
		_auto_close_pending = true
	slot_changed.emit(actual_idx, true)
	ammo_updated.emit(weapon_state)
	return true


## Вынимает патрон из слота обратно в резерв: тип патрона сохраняется.
func try_unload_slot(slot_index: int) -> bool:
	if not is_reloading or insert_timer > 0.0:
		return false
	var chambers: Array = weapon_state.get("chambers", [])
	if slot_index < 0 or slot_index >= chambers.size():
		return false
	if not Global.is_live_chamber(str(chambers[slot_index])):
		return false
	var weapon: Dictionary = _current_weapon()
	var ammo_type: String = str(weapon.get("ammo_type", "revolver"))
	Global.add_ammo_rounds(ammo_type, 1, _chamber_kind(str(chambers[slot_index])))

	if str(weapon.get("ui_shape", "")) == "cylinder":
		chambers[slot_index] = "empty"
	else:
		# FIFO: живая очередь сдвигается влево, а дыра уезжает в конец трубы.
		for index in range(slot_index, chambers.size() - 1):
			chambers[index] = chambers[index + 1]
		chambers[chambers.size() - 1] = "empty"

	Global.sync_weapon_counts(weapon_state)
	_auto_close_pending = false
	_insert_duration = float(weapon.get("reload_one_time", 0.22)) * UNLOAD_TIME_MULT
	insert_timer = _insert_duration
	slot_changed.emit(slot_index, false)
	ammo_updated.emit(weapon_state)
	return true


## Высыпает все живые патроны из барабана/трубы обратно в резерв.
func try_unload_all() -> bool:
	if not is_reloading or insert_timer > 0.0:
		return false
	var chambers: Array = weapon_state.get("chambers", [])
	if chambers.is_empty():
		return false
	var weapon: Dictionary = _current_weapon()
	var ammo_type: String = str(weapon.get("ammo_type", "revolver"))
	var unloaded: int = 0
	for index in range(chambers.size()):
		var value: String = str(chambers[index])
		if not Global.is_live_chamber(value):
			continue
		Global.add_ammo_rounds(ammo_type, 1, _chamber_kind(value))
		chambers[index] = "empty"
		unloaded += 1
	if unloaded <= 0:
		return false
	Global.sync_weapon_counts(weapon_state)
	_auto_close_pending = false
	_insert_duration = float(weapon.get("reload_one_time", 0.22)) * UNLOAD_TIME_MULT
	insert_timer = _insert_duration
	slot_changed.emit(-1, false)
	ammo_updated.emit(weapon_state)
	return true


## Тип патрона для резерва: старые "live" из сейва считаются обычными.
func _chamber_kind(value: String) -> String:
	if value == "live":
		return Global.AMMO_KIND_STANDARD
	return value


## Тип боеприпаса активного ствола ("revolver" / "rifle"); кулаки дают "none".
func _active_ammo_type() -> String:
	return str(_current_weapon().get("ammo_type", "none"))

# ==================== ВЫСТРЕЛ ====================

## Выстрел: пуля из дула с текущим разбросом, отдача и блум (sim.js: executeShot).
func _shoot(weapon: Dictionary) -> void:
	if not _consume_round(weapon):
		return
	var spread: float = maxf(0.0, player.current_spread)
	var angle: float = player.aim_angle + randf_range(-spread, spread)
	var muzzle_pos: Vector2 = player.get_muzzle_position()
	_spawn_bullet(weapon, muzzle_pos, angle)
	player.apply_recoil(float(weapon.get("recoil_kick", 0.24)))
	player.add_bloom(float(weapon.get("bloom_per_shot", 0.07)), float(weapon.get("max_spread", 0.30)))
	# Отдача уходит в камеру и вспышку дула: выстрел чувствуется телом, а не только HUD.
	player.trigger_muzzle_flash()
	player.shake_camera(
		float(weapon.get("recoil_push", 10.0))
		* SHAKE_PER_PUSH
		* Global.phys_recoil
		* Global.get_slowmo_handling_mult()
	)
	var vfx: VfxManager = _vfx()
	if vfx != null:
		vfx.spawn_muzzle_vfx(muzzle_pos, angle, str(weapon.get("id", "walker")))
	shot_fired.emit(muzzle_pos, angle)
	# Выстрел слышно всей улице: бандиты идут на звук, даже не видя героя.
	_alert_bandits(muzzle_pos)
	# Мирные в зале и у дверей реагируют на выстрел паникой.
	_alert_saloon_npcs(muzzle_pos)


## Тратит патрон: камора барабана помечается стреляной, ствол снимается со взвода.
func _consume_round(weapon: Dictionary) -> bool:
	var action: String = str(weapon.get("action", "melee"))

	if str(weapon.get("ui_shape", "")) == "cylinder":
		var chambers: Array = weapon_state.get("chambers", [])
		if chambers.is_empty():
			return false
		var fired_index: int = -1
		var start: int = _state_int("cylinder_idx")
		for step in range(chambers.size()):
			var index: int = (start + step) % chambers.size()
			if Global.is_live_chamber(str(chambers[index])):
				fired_index = index
				break
		if fired_index == -1:
			return false
		# Тип патрона уходит в last_fired_ammo_kind: на нём построят эффекты попадания.
		last_fired_ammo_kind = _chamber_kind(str(chambers[fired_index]))
		chambers[fired_index] = "spent"
		weapon_state["cylinder_idx"] = (fired_index + 1) % chambers.size()
		Global.sync_weapon_counts(weapon_state)
	else:
		var chambers_tube: Array = weapon_state.get("chambers", [])
		# Труба подаёт патроны очередью: стреляет голова, дыра уезжает в хвост.
		if chambers_tube.is_empty() or not Global.is_live_chamber(str(chambers_tube[0])):
			return false
		last_fired_ammo_kind = _chamber_kind(str(chambers_tube[0]))
		for index in range(chambers_tube.size() - 1):
			chambers_tube[index] = chambers_tube[index + 1]
		chambers_tube[chambers_tube.size() - 1] = "empty"
		Global.sync_weapon_counts(weapon_state)

	match action:
		"sa":
			_set_cocked(false)
		"lever":
			_set_cocked(false)
			_set_chamber_spent(true)
		"da":
			da_cooldown_timer = float(weapon.get("da_cooldown", 0.40))
	ammo_updated.emit(weapon_state)
	return true


## Спавнит пулю в том же дереве, где живёт герой.
func _spawn_bullet(weapon: Dictionary, muzzle_pos: Vector2, angle: float) -> void:
	var bullet: Bullet = BULLET_SCENE.instantiate() as Bullet
	if bullet == null:
		return
	bullet.direction = Vector2.RIGHT.rotated(angle)
	bullet.speed = float(weapon.get("bullet_speed", 1900.0))
	bullet.damage = int(weapon.get("damage", 10))
	bullet.shooter = player
	# Точка и пробитие нужны пуле, чтобы спорить с укрытием цели по геометрии.
	bullet.origin_pos = muzzle_pos
	bullet.penetration = int(weapon.get("penetration", 0))
	# Тип отстрелянного патрона уходит в пулю: на нём построены трассер и баллистика.
	# Старые «live» из сейва считаются обычными патронами.
	var kind: String = last_fired_ammo_kind
	if kind.is_empty() or kind == "live":
		kind = Global.AMMO_KIND_STANDARD
	bullet.ammo_kind = kind
	# Укрытие игнорируется только при стрельбе поверх кромки (ПКМ): ствол выходит за него,
	# а в обычном приседе пуля обязана цеплять собственное укрытие, иначе оно бесполезно.
	bullet.ignore_body = player.active_cover_body if player.is_focusing else null

	var host: Node = get_tree().current_scene if is_inside_tree() else null
	if host == null:
		bullet.queue_free()
		return
	host.add_child(bullet)
	bullet.global_position = muzzle_pos


## Оповещает бандитов о выстреле: те, кто слышит, уходят на звук в поиск.
func _alert_bandits(shot_pos: Vector2) -> void:
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group(BANDIT_GROUP):
		if node == null or not node.has_method("on_hear_shot"):
			continue
		node.call("on_hear_shot", shot_pos)


## Оповещает мирных о выстреле в салуне или рядом с ним: гости приседают или убегают.
func _alert_saloon_npcs(muzzle_pos: Vector2) -> void:
	if not is_inside_tree():
		return
	var scene: Node = get_tree().current_scene
	var in_saloon: bool = Global.is_inside_saloon_interior(muzzle_pos, scene)
	if not in_saloon and muzzle_pos.distance_to(SALOON_CENTER) > SALOON_CENTER_RADIUS:
		return
	for node in get_tree().get_nodes_in_group(SALOON_NPC_GROUP):
		var npc: Node2D = node as Node2D
		if npc == null or not npc.has_method("on_saloon_gunfire"):
			continue
		if npc.global_position.distance_to(muzzle_pos) > SALOON_ALERT_RADIUS:
			continue
		npc.call("on_saloon_gunfire", muzzle_pos)


## Кулаки: секторный удар от центра героя и только в боксёрской стойке (зажата ПКМ).
## Живой бандит приоритетнее утвари, а мирные NPC не задеваются вовсе: цели ищутся
## по группам "bandits" и "shootable_props", а не физическим лучом из дула.
func _try_melee(weapon: Dictionary) -> void:
	if player == null:
		return
	# Без зажатой ПКМ кулаки не машут впустую: удар живёт только в боксёрской стойке.
	if not player.is_focusing:
		return
	if da_cooldown_timer > 0.0:
		return
	da_cooldown_timer = float(weapon.get("melee_cooldown", 0.34))

	# Руки чередуются: удар читается по анимации, а не только по урону.
	player.trigger_punch(_next_punch_hand)
	_next_punch_hand = -_next_punch_hand

	# Удар считается от центра героя: в упор дуло уже внутри чужого коллайдера.
	var center: Vector2 = player.global_position
	var aim_dir: Vector2 = Vector2.RIGHT.rotated(player.aim_angle)
	var target: Node2D = _find_melee_bandit(center, aim_dir)
	if target == null:
		target = _find_melee_prop(center, aim_dir)
	if target != null:
		# Точку удара запоминаем до урона: добитая цель может исчезнуть из мира.
		var target_pos: Vector2 = target.global_position
		target.call("take_damage", int(weapon.get("damage", 26)), aim_dir)
		_trigger_hitmarker()
		player.shake_camera(MELEE_SHAKE)
		var bandit: Bandit = target as Bandit
		if bandit != null and bandit.state != Bandit.State.DEAD:
			# Живого бандита отбрасывает ударом: драка в зале чувствуется телом.
			bandit.velocity += aim_dir * MELEE_KNOCKBACK
		var vfx: VfxManager = _vfx()
		if vfx != null:
			vfx.spawn_dust_puff(target_pos)

	player.apply_recoil(float(weapon.get("recoil_kick", 0.16)))
	shot_fired.emit(player.get_muzzle_position(), player.aim_angle)


## Ближайший живой бандит в конусе удара: проверка идёт по позициям тел, а не по лучу.
func _find_melee_bandit(center: Vector2, aim_dir: Vector2) -> Node2D:
	if not is_inside_tree():
		return null
	var best: Bandit = null
	var best_dist: float = MELEE_HIT_RADIUS
	for node in get_tree().get_nodes_in_group(BANDIT_GROUP):
		var raw: Variant = node
		if raw == null or not is_instance_valid(raw):
			continue
		var bandit: Bandit = raw as Bandit
		if bandit == null or bandit.state == Bandit.State.DEAD:
			continue
		if bandit.is_queued_for_deletion():
			continue
		var to_target: Vector2 = bandit.global_position - center
		var dist: float = to_target.length()
		if dist > best_dist:
			continue
		# Вплотную конус не нужен: враг буквально в лицо, удар не должен промахиваться.
		if dist >= MELEE_CLOSE_DIST and to_target.normalized().dot(aim_dir) < MELEE_CONE_COS:
			continue
		if _melee_wall_between(center, bandit.global_position):
			continue
		best = bandit
		best_dist = dist
	return best


## Ближайшая целая утварь в конусе удара: разбитая уже без слоя и без урона.
func _find_melee_prop(center: Vector2, aim_dir: Vector2) -> Node2D:
	if not is_inside_tree():
		return null
	var best: Node2D = null
	var best_dist: float = MELEE_HIT_RADIUS
	for node in get_tree().get_nodes_in_group(SHOOTABLE_PROP_GROUP):
		var raw: Variant = node
		if raw == null or not is_instance_valid(raw):
			continue
		var prop: Node2D = raw as Node2D
		if prop == null or not prop.has_method("take_damage"):
			continue
		if prop.is_queued_for_deletion():
			continue
		var body: CollisionObject2D = raw as CollisionObject2D
		if body == null or body.collision_layer == 0:
			continue
		var to_target: Vector2 = prop.global_position - center
		var dist: float = to_target.length()
		if dist > best_dist:
			continue
		if dist >= MELEE_CLOSE_DIST and to_target.normalized().dot(aim_dir) < MELEE_CONE_COS:
			continue
		if _melee_wall_between(center, prop.global_position):
			continue
		best = prop
		best_dist = dist
	return best


## Высокая стена между кулаком и целью: сквозь камень удар не проходит.
func _melee_wall_between(from: Vector2, to: Vector2) -> bool:
	if player == null:
		return true
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to)
	query.collision_mask = MELEE_WALL_MASK
	query.exclude = [player.get_rid()]
	query.collide_with_areas = false
	var hit: Dictionary = player.get_world_2d().direct_space_state.intersect_ray(query)
	return not hit.is_empty()


## Хитмаркер прицела: попадание кулаком читается так же, как попадание пулей.
func _trigger_hitmarker() -> void:
	if not is_inside_tree():
		return
	var crosshair: Crosshair = get_tree().get_first_node_in_group(CROSSHAIR_GROUP) as Crosshair
	if crosshair == null:
		return
	crosshair.trigger_hitmarker(false)

# ==================== ТАЙМИНГИ ====================

## Взвод курка: в конце таймера гильза выброшена, оружие снова готово к бою.
func _tick_cock(delta: float) -> void:
	if cock_timer <= 0.0:
		return
	var weapon: Dictionary = _current_weapon()
	var cock_time: float = maxf(0.01, float(weapon.get("cock_time", 0.22)))
	cock_timer = maxf(0.0, cock_timer - delta)
	_eject_lever_casing(weapon, cock_time)
	if cock_timer > 0.0:
		return
	_set_chamber_spent(false)
	_lever_ejected = false
	if _state_int("ammo") > 0:
		_set_cocked(true)
	ammo_updated.emit(weapon_state)


## Winchester выбрасывает гильзу на середине хода скобы — это и есть его «звон».
func _eject_lever_casing(weapon: Dictionary, cock_time: float) -> void:
	if player == null or _lever_ejected or not chamber_spent:
		return
	if str(weapon.get("action", "melee")) != "lever":
		return
	if cock_timer > cock_time * 0.5:
		return
	_lever_ejected = true
	var eject_angle: float = player.aim_angle + PI * LEVER_EJECT_ANGLE
	var vfx: VfxManager = _vfx()
	if vfx != null:
		vfx.spawn_shell(player.global_position, eject_angle)
	shell_ejected.emit(player.global_position, eject_angle)


## Двойное действие: тяга спуска уводит ствол и завершается выстрелом.
func _tick_double_action(delta: float) -> void:
	if da_cooldown_timer > 0.0:
		da_cooldown_timer = maxf(0.0, da_cooldown_timer - delta)
	if da_pull_timer <= 0.0:
		return

	var weapon: Dictionary = _current_weapon()
	da_pull_timer = maxf(0.0, da_pull_timer - delta)
	# Дрожь тугого самовзвода живёт в aim_vel — её тут же подхватывает разброс.
	player.aim_vel += sin(_time * 47.0) * float(weapon.get("trigger_tug", 0.048)) * 52.0 * delta
	if da_pull_timer > 0.0:
		return
	if player.wall_blocked or player.is_rolling or player.is_dead:
		return
	if _state_int("ammo") <= 0:
		return
	_shoot(weapon)


## Дотлевает анимация вставки патрона и, если ствол полон, закрывает барабан.
func _tick_insert(delta: float) -> void:
	if insert_timer <= 0.0:
		return
	insert_timer = maxf(0.0, insert_timer - delta)
	if insert_timer > 0.0:
		return
	if _auto_close_pending:
		close_reload()

