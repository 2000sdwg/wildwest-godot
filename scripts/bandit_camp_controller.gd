class_name BanditCampController
extends Node
## BanditCampController — режиссёр квестовой арены: следит за стадией квеста пианиста и
## закрывает её, как только в лагере не остаётся живых бандитов. Связь со сценой —
## только через группы "bandits", "player" и "vfx".

# ==================== КОНСТАНТЫ ====================
const QUEST_ID: String = "quest_piano_camp"
const STAGE_ACTIVE: int = 1
const STAGE_CLEARED: int = 2
const GROUP_BANDITS: StringName = &"bandits"
const GROUP_PLAYER: StringName = &"player"
const GROUP_VFX: StringName = &"vfx"
## Пауза перед первой проверкой: группа бандитов должна успеть наполниться.
const ARM_DELAY: float = 0.5
## Сообщение о зачистке основного квеста и его отступ над героем, px.
const CLEAR_TEXT: String = "ЛАГЕРЬ ЗАЧИЩЕН! ВЕРНИТЕСЬ К ПИАНИСТУ В САЛУН"
const CLEAR_TEXT_OFFSET: Vector2 = Vector2(0.0, -84.0)
## Сообщение о сдаче контракта: поставку несём поставщику в салун, голову — на доску.
const SUPPLY_CLEAR_TEXT: String = "ГРУЗ ОТБИТ! ВЕРНИТЕСЬ К ПОСТАВЩИКУ В САЛУН"
const BOUNTY_CLEAR_TEXT: String = "ЦЕЛЬ УСТРАНЕНА! ВЕРНИТЕСЬ НА ДОСКУ ОБЪЯВЛЕНИЙ"
const CONTRACT_TEXT_OFFSET: Vector2 = Vector2(0.0, -112.0)
## Контракт на виски усиливает охрану обоза: здоровье и два винчестера.
const SUPPLY_WHISKEY_ID: String = "supply_whiskey"
const WHISKEY_HP_BONUS: int = 25
const WHISKEY_RIFLE_COUNT: int = 2
const WHISKEY_RIFLE_ID: String = "winchester"
## Заказ Оружейника закрывается той же зачисткой: порох и чертежи отбиты.
const GUNSMITH_CLEAR_TEXT: String = "ПОРОХ И ЧЕРТЕЖИ ОТБИТЫ! ВЕРНИТЕСЬ К ОРУЖЕЙНИКУ"
## Главарь лагеря: титул и прибавка здоровья к обычному бандиту.
const BOSS_TITLE: String = "Главарь лагеря"
const CAMP_BOSS_HP_BONUS: int = 55

# ==================== ТАРА С ИНГРЕДИЕНТАМИ В ЛАГЕРЕ ====================
## Маски проверки точек: стены (слой 1) и низкие укрытия (слой 2) лагеря.
const WALL_MASK: int = 1
const LOW_COVER_MASK: int = 2
## Три ящика в открытой зоне арены: вне стен, скал и столов-укрытий.
const CAMP_CRATE_SPOTS: Array[Vector2] = [
	Vector2(520.0, 520.0),
	Vector2(960.0, 280.0),
	Vector2(1460.0, 700.0),
]
## Два кактуса у западной и восточной обочины арены.
const CAMP_CACTUS_SPOTS: Array[Vector2] = [
	Vector2(520.0, 720.0),
	Vector2(1520.0, 380.0),
]
## Сдвиг от бандита и кольцо обхода: занятую точку заменяет ближайшая свободная.
const BANDIT_FALLBACK_SHIFT: Vector2 = Vector2(44.0, 36.0)
const CAMP_FALLBACK_OFFSETS: Array[Vector2] = [
	Vector2(0.0, 0.0),
	Vector2(0.0, -56.0),
	Vector2(0.0, 56.0),
	Vector2(-56.0, 0.0),
	Vector2(56.0, 0.0),
	Vector2(-56.0, -56.0),
	Vector2(56.0, 56.0),
]
## Минимальная дистанция между двумя точками тары, px.
const CAMP_SPOT_SPACING: float = 26.0

# ==================== СЛУЖЕБНОЕ ====================
## Остаток паузы до включения проверок: без него пустая группа засчитала бы зачистку.
var _arm_timer: float = ARM_DELAY


func _ready() -> void:
	# Охрана виски усиливается до первого кадра: сцена уже собрала группу "bandits".
	_reinforce_supply_contract()
	# Главарь выбирается здесь же: бейдж и лишнее здоровье нужны до первого выстрела.
	_promote_camp_boss()
	# Тара с ингредиентами: редкий дроп лагеря и кактусы в открытой зоне.
	call_deferred("_spawn_camp_ingredient_props")


func _process(delta: float) -> void:
	if _arm_timer > 0.0:
		_arm_timer = maxf(0.0, _arm_timer - delta)
		return
	if _alive_bandits() > 0:
		return
	_resolve_cleared_quests()

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Зачистка лагеря закрывает всё, что вело сюда: сюжет, поставки, охоту и заказ Оружейника.
func _resolve_cleared_quests() -> void:
	var main_done: bool = false
	if Global.get_quest_stage(QUEST_ID) == STAGE_ACTIVE:
		Global.set_quest_stage(QUEST_ID, STAGE_CLEARED)
		main_done = true
	var gunsmith_done: bool = false
	if Global.get_quest_stage(Global.QUEST_ID_GUNSMITH) == STAGE_ACTIVE:
		Global.set_quest_stage(Global.QUEST_ID_GUNSMITH, STAGE_CLEARED)
		gunsmith_done = true
	var supply_done: bool = false
	var bounty_done: bool = false
	for branch: int in [Global.QuestBranch.SUPPLY, Global.QuestBranch.BOUNTY]:
		var quest: Dictionary = Global.get_active_quest(branch)
		if quest.is_empty() or int(quest.get("stage", 0)) != STAGE_ACTIVE:
			continue
		if String(quest.get("location_mode", "")) != "camp":
			continue
		Global.mark_branch_ready_to_turn_in(branch)
		if branch == Global.QuestBranch.SUPPLY:
			supply_done = true
		else:
			bounty_done = true
	# Отдельные строки: поставку ждёт поставщик в салуне, голову — доска объявлений.
	if supply_done:
		_announce_text(SUPPLY_CLEAR_TEXT, CONTRACT_TEXT_OFFSET)
	if bounty_done:
		_announce_text(BOUNTY_CLEAR_TEXT, CONTRACT_TEXT_OFFSET)
	if gunsmith_done:
		_announce_text(GUNSMITH_CLEAR_TEXT, CONTRACT_TEXT_OFFSET)
	if main_done:
		_announce_text(CLEAR_TEXT, CLEAR_TEXT_OFFSET)


## Контракт на виски: охрана обоза крепче и вооружена дальнобойными винтовками.
func _reinforce_supply_contract() -> void:
	var quest: Dictionary = Global.get_active_quest(Global.QuestBranch.SUPPLY)
	if quest.is_empty() or String(quest.get("id", "")) != SUPPLY_WHISKEY_ID:
		return
	if int(quest.get("stage", 0)) != STAGE_ACTIVE:
		return
	var rifles: int = 0
	for node in get_tree().get_nodes_in_group(GROUP_BANDITS):
		var bandit: Bandit = node as Bandit
		if bandit == null or bandit.is_queued_for_deletion():
			continue
		bandit.max_hp += WHISKEY_HP_BONUS
		bandit.hp = bandit.max_hp
		if rifles >= WHISKEY_RIFLE_COUNT:
			continue
		bandit.weapon_id = WHISKEY_RIFLE_ID
		rifles += 1


## Главарь лагеря — самый дальний от входа бандит: он держит глубину арены.
## Если босс уже отмечен в сцене, повторной прибавки здоровья не будет.
func _promote_camp_boss() -> void:
	var boss: Bandit = null
	for node in get_tree().get_nodes_in_group(GROUP_BANDITS):
		var raw: Variant = node
		if raw == null or not is_instance_valid(raw):
			continue
		var bandit: Bandit = raw as Bandit
		if bandit == null or bandit.is_queued_for_deletion():
			continue
		if bandit.state == Bandit.State.DEAD or bandit.is_boss:
			continue
		if boss == null or bandit.global_position.x > boss.global_position.x:
			boss = bandit
	if boss == null:
		return
	boss.promote_to_boss(BOSS_TITLE, CAMP_BOSS_HP_BONUS)


## Живые бандиты лагеря: трупы остаются в группе, но в счёт не идут.
func _alive_bandits() -> int:
	var count: int = 0
	for node in get_tree().get_nodes_in_group(GROUP_BANDITS):
		var bandit: Bandit = node as Bandit
		if bandit == null or bandit.is_queued_for_deletion():
			continue
		if bandit.state == Bandit.State.DEAD:
			continue
		count += 1
	return count


## Тара лагеря: три ящика с редким дропом и два кактуса в открытой зоне арены.
## Каждая точка проверяется физикой, чтобы ящик не родился в скале или в столе.
func _spawn_camp_ingredient_props() -> void:
	if not is_inside_tree():
		return
	# Запрос точек смотрит на уже собранные стены и укрытия: ждём кадр физики.
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var used: Array[Vector2] = []
	for index in range(CAMP_CRATE_SPOTS.size()):
		var crate_spot: Vector2 = _free_camp_spot(CAMP_CRATE_SPOTS[index], used)
		used.append(crate_spot)
		var crate: IngredientCrate = IngredientCrate.new()
		crate.name = "CampIngredientCrate%d" % (index + 1)
		crate.prop_kind = "crate"
		crate.is_camp_loot = true
		crate.position = crate_spot
		scene.call_deferred("add_child", crate)
	for index in range(CAMP_CACTUS_SPOTS.size()):
		var cactus_spot: Vector2 = _free_camp_spot(CAMP_CACTUS_SPOTS[index], used)
		used.append(cactus_spot)
		var cactus: IngredientCrate = IngredientCrate.new()
		cactus.name = "CampIngredientCactus%d" % (index + 1)
		cactus.prop_kind = "cactus"
		cactus.is_camp_loot = true
		cactus.position = cactus_spot
		scene.call_deferred("add_child", cactus)


## Свободна ли точка: не занята другой тарой и не пересекает стену или укрытие.
func _is_camp_spot_free(spot_pos: Vector2, used: Array[Vector2]) -> bool:
	for taken in used:
		if spot_pos.distance_to(taken) < CAMP_SPOT_SPACING:
			return false
	if not is_inside_tree():
		return false
	var world: World2D = get_viewport().find_world_2d()
	if world == null:
		return true
	var query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	query.position = spot_pos
	query.collision_mask = WALL_MASK | LOW_COVER_MASK
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hits: Array[Dictionary] = world.direct_space_state.intersect_point(query, 1)
	return hits.is_empty()


## Занятую точку заменяет ближайшая свободная у бандита: сдвиг плюс кольцо обхода.
func _free_camp_spot(preferred: Vector2, used: Array[Vector2]) -> Vector2:
	if _is_camp_spot_free(preferred, used):
		return preferred
	for entry in get_tree().get_nodes_in_group(GROUP_BANDITS):
		var raw: Variant = entry
		if not is_instance_valid(raw):
			continue
		var bandit: Bandit = raw as Bandit
		if bandit == null or bandit.is_queued_for_deletion():
			continue
		for offset in CAMP_FALLBACK_OFFSETS:
			var candidate: Vector2 = bandit.global_position + BANDIT_FALLBACK_SHIFT + offset
			if _is_camp_spot_free(candidate, used):
				return candidate
	return preferred


## Сообщение о зачистке всплывает у героя: игрок сразу знает, куда возвращаться.
func _announce_text(text: String, offset: Vector2) -> void:
	if not is_inside_tree():
		return
	var vfx: VfxManager = get_tree().get_first_node_in_group(GROUP_VFX) as VfxManager
	if vfx == null:
		return
	var anchor: Vector2 = offset
	var player: Node2D = get_tree().get_first_node_in_group(GROUP_PLAYER) as Node2D
	if player != null:
		anchor += player.global_position
	else:
		var camera: Camera2D = get_viewport().get_camera_2d()
		if camera != null:
			anchor += camera.global_position
	vfx.spawn_float_text(anchor, text, Global.PAL["brass"][0])
