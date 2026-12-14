class_name LocationPortal
extends Node2D
## LocationPortal — дорожный указатель на границе арены: пока флаг мира закрыт, путь
## перекрыт баррикадой, после открытия герой уходит в другую сцену через затемнение.
## Портал не держит ссылок на сцены и UI: переход идёт через Global.

# ==================== КОНСТАНТЫ ====================
const GROUP_INTERACTABLES: StringName = &"interactables"
const GROUP_PLAYER: StringName = &"player"
const GROUP_VFX: StringName = &"vfx"
const INTERACT_KEY: Key = KEY_E
## Вектор полуденного солнца, отступ и сплющивание контактной тени.
const SUN_DIRECTION: Vector2 = Vector2(0.58, 0.82)
const SHADOW_OFFSET: float = 8.0
const SHADOW_ALPHA: float = 0.28
const OUTLINE_WIDTH: float = 2.0
## Указатель: общий габарит 64x88, столб и доска, px.
const SIGN_SIZE: Vector2 = Vector2(64.0, 88.0)
const POST_SIZE: Vector2 = Vector2(10.0, 60.0)
const BOARD_SIZE: Vector2 = Vector2(64.0, 26.0)
const BOARD_TOP: float = -70.0
## Баррикада закрытого пути: две перекладины и их наклон, px.
const BEAM_SIZE: Vector2 = Vector2(76.0, 9.0)
const BEAM_SPREAD: float = 22.0
## Ореол открытого пути: число колец, шаг и толщина, px.
const GLOW_RINGS: int = 3
const GLOW_STEP: float = 7.0
const GLOW_RADIUS: float = 16.0
const GLOW_WIDTH: float = 2.0
const GLOW_ALPHA: float = 0.35
## Подпись под указателем: кегль, отступ и подложка.
const CAPTION_FONT_SIZE: int = 12
const CAPTION_GAP: float = 16.0
const CAPTION_PADDING: Vector2 = Vector2(6.0, 3.0)
const LOCKED_PREFIX: String = "[ЗАКРЫТО] "
const OPEN_PREFIX: String = "[E] "
## Флаг восточной дороги: его же открывают контракты SUPPLY и BOUNTY с лагерем.
const FLAG_CAMP_ROAD: String = "camp_road_unlocked"

# ==================== ЭКСПОРТ ====================
## Название направления в подписи открытого портала.
@export var portal_title: String = "Восточная дорога: Лагерь бандитов"
## Сцена, в которую ведёт портал.
@export var target_scene: String = "res://scenes/BanditCamp.tscn"
## Имя Marker2D в целевой сцене для появления героя.
@export var target_spawn_name: String = "SpawnFromTown"
## Флаг мира, открывающий путь; пустая строка — путь открыт всегда.
@export var required_flag: String = "camp_road_unlocked"
## Подсказка закрытого пути.
@export var locked_hint: String = "Дорога закрыта: поговорите с пианистом в салуне"
## Радиус взаимодействия, px.
@export var interact_radius: float = 84.0

# ==================== СОСТОЯНИЕ ====================
## Герой рядом: подпись рисуется только вблизи.
var _player_near: bool = false


func _ready() -> void:
	add_to_group(GROUP_INTERACTABLES)
	z_index = 4


func _process(_delta: float) -> void:
	var player: Node2D = get_tree().get_first_node_in_group(GROUP_PLAYER) as Node2D
	_player_near = (
		player != null
		and global_position.distance_to(player.global_position) <= interact_radius
	)
	queue_redraw()

# ==================== ПУБЛИЧНЫЙ API ====================

## Открыт ли путь: пустой флаг означает всегда доступный портал.
## Восточная дорога открывается и контрактом SUPPLY/BOUNTY, даже без квеста пианиста.
func is_unlocked() -> bool:
	return (
		required_flag.is_empty()
		or Global.has_flag(required_flag)
		or (required_flag == FLAG_CAMP_ROAD and Global.has_active_camp_contract())
	)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or Global.ui_modal_open:
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	var code: Key = key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
	if code != INTERACT_KEY:
		return
	if is_unlocked():
		Global.travel_to_scene(target_scene, target_spawn_name)
		get_viewport().set_input_as_handled()
		return
	_spawn_locked_hint()
	# Клавиша [E] больше никому не достаётся: рядом не должен сработать второй объект.
	get_viewport().set_input_as_handled()


## Указатель: закрытый путь перечёркнут баррикадой, открытый светится тёплым золотом.
func _draw() -> void:
	var outline: Color = Global.PAL["outline"]
	_draw_contact_shadow(outline)
	if is_unlocked():
		_draw_open_sign(outline)
	else:
		_draw_locked_barricade(outline)
	if _player_near:
		_draw_caption(outline)

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Тень по солнцу: указатель стоит на земле, а не парит над дорогой.
func _draw_contact_shadow(outline: Color) -> void:
	var shadow: Color = Color(outline.r, outline.g, outline.b, SHADOW_ALPHA)
	draw_set_transform(
		SUN_DIRECTION * SHADOW_OFFSET,
		0.0,
		Vector2(1.0, 0.55)
	)
	draw_circle(Vector2.ZERO, SIGN_SIZE.x * 0.4, shadow)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Открытый путь: столб, доска с наконечником и золотистый ореол по краям.
func _draw_open_sign(outline: Color) -> void:
	var wood: Array = Global.PAL["woodWarm"]
	var brass: Array = Global.PAL["brass"]
	_draw_glow(brass)

	var post: Rect2 = Rect2(Vector2(-POST_SIZE.x * 0.5, 0.0), POST_SIZE)
	draw_rect(post.grow(OUTLINE_WIDTH), outline)
	draw_rect(post, wood[2])

	var board: Rect2 = Rect2(Vector2(-BOARD_SIZE.x * 0.5, BOARD_TOP), BOARD_SIZE)
	draw_rect(board.grow(OUTLINE_WIDTH), outline)
	draw_rect(board, wood[1])
	# Наконечник-стрелка: направление дороги читается с первого взгляда.
	draw_rect(
		Rect2(Vector2(board.end.x - 3.0, board.position.y + 3.0), Vector2(12.0, BOARD_SIZE.y - 6.0)),
		brass[3]
	)
	draw_rect(
		Rect2(Vector2(board.position.x + 6.0, board.position.y + BOARD_SIZE.y * 0.45),
			Vector2(BOARD_SIZE.x - 18.0, 3.0)),
		brass[1]
	)


## Закрытый путь: перечёркнутая деревянная баррикада красноватого тона.
func _draw_locked_barricade(outline: Color) -> void:
	var barn_red: Array = Global.PAL["barnRed"]
	var wood: Array = Global.PAL["woodWarm"]
	var post: Rect2 = Rect2(Vector2(-POST_SIZE.x * 0.5, 0.0), POST_SIZE)
	draw_rect(post.grow(OUTLINE_WIDTH), outline)
	draw_rect(post, wood[3])

	for index in range(2):
		var beam: Rect2 = Rect2(
			Vector2(-BEAM_SIZE.x * 0.5, BOARD_TOP + 6.0 + float(index) * BEAM_SPREAD),
			BEAM_SIZE
		)
		draw_rect(beam.grow(OUTLINE_WIDTH), outline)
		draw_rect(beam, barn_red[1 + index])
	# Крест-накрест: баррикада перекрывает дорогу, а не просто стоит рядом.
	var cross: Vector2 = Vector2(0.0, BOARD_TOP + BEAM_SPREAD * 0.5 + 6.0)
	draw_line(
		cross + Vector2(-BEAM_SIZE.x * 0.5, -BEAM_SPREAD * 0.5),
		cross + Vector2(BEAM_SIZE.x * 0.5, BEAM_SPREAD * 0.5),
		barn_red[0],
		5.0
	)


## Тёплое золотистое свечение указателя: путь открыт, и это видно издалека.
func _draw_glow(brass: Array) -> void:
	var glow_color: Color = brass[0]
	for index in range(GLOW_RINGS):
		glow_color.a = GLOW_ALPHA * (1.0 - float(index) / float(GLOW_RINGS))
		var radius: float = GLOW_RADIUS + GLOW_STEP * float(index)
		draw_arc(
			Vector2(0.0, BOARD_TOP + BOARD_SIZE.y * 0.5),
			radius,
			0.0,
			TAU,
			24,
			glow_color,
			GLOW_WIDTH,
			true
		)


## Подпись: закрытый путь объясняет, что делать, открытый — куда он ведёт.
func _draw_caption(outline: Color) -> void:
	var brass: Array = Global.PAL["brass"]
	var blood: Array = Global.PAL["blood"]
	var text: String = LOCKED_PREFIX + locked_hint
	if is_unlocked():
		text = OPEN_PREFIX + portal_title
	var color: Color = brass[0] if is_unlocked() else blood[0]
	var font: Font = ThemeDB.fallback_font
	var text_size: Vector2 = font.get_string_size(
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		CAPTION_FONT_SIZE
	)
	var origin: Vector2 = Vector2(-text_size.x * 0.5, POST_SIZE.y + CAPTION_GAP + text_size.y)
	var plate: Rect2 = Rect2(origin - CAPTION_PADDING, text_size + CAPTION_PADDING * 2.0)
	draw_rect(plate, Color(outline.r, outline.g, outline.b, 0.78))
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_FONT_SIZE, color)


## Подсказка закрытого пути всплывает над порталом: игрок видит причину отказа.
func _spawn_locked_hint() -> void:
	var vfx: VfxManager = get_tree().get_first_node_in_group(GROUP_VFX) as VfxManager
	if vfx == null:
		return
	vfx.spawn_float_text(
		global_position + Vector2(0.0, -32.0),
		locked_hint,
		Global.PAL["blood"][0]
	)
