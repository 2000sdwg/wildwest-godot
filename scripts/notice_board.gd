class_name NoticeBoard
extends Node2D
## NoticeBoard — городская доска объявлений у входа в салун: единственное место, где
## берут повторяемую охоту за головами (поставки выдаёт живой поставщик в баре). Узел
## рисует щит сам, а окно отдаёт оверлею через группу "ui_overlay": путей к UI нет.

# ==================== КОНСТАНТЫ ====================
const GROUP_INTERACTABLES: StringName = &"interactables"
const GROUP_PLAYER: StringName = &"player"
const GROUP_UI_OVERLAY: StringName = &"ui_overlay"
const INTERACT_KEY: Key = KEY_E
## Вектор полуденного солнца, отступ, радиус и сплющивание контактной тени.
const SUN_DIRECTION: Vector2 = Vector2(0.58, 0.82)
const SHADOW_OFFSET: float = 8.0
const SHADOW_RADIUS: float = 22.0
const SHADOW_SQUASH: float = 0.55
const SHADOW_ALPHA: float = 0.28
## Щит 54x44 на двух столбах, козырёк сверху и три листка объявлений, px.
const BOARD_SIZE: Vector2 = Vector2(54.0, 44.0)
const BOARD_TOP: float = -84.0
const POST_SIZE: Vector2 = Vector2(7.0, 62.0)
const POST_INSET: float = 22.0
const CANOPY_SIZE: Vector2 = Vector2(62.0, 9.0)
const CANOPY_TOP: float = -92.0
const SHEET_COUNT: int = 3
const SHEET_SIZE: Vector2 = Vector2(12.0, 14.0)
const SHEET_Y: float = -76.0
const SHEET_STEP: float = 12.0
const OUTLINE_WIDTH: float = 2.0
## Знак готового контракта и подпись взаимодействия.
const READY_MARK_TEXT: String = "!"
const READY_MARK_OFFSET: Vector2 = Vector2(0.0, -110.0)
const READY_MARK_FONT_SIZE: int = 18
const CAPTION_TEXT: String = "[E] Доска объявлений"
const CAPTION_FONT_SIZE: int = 12
const CAPTION_OFFSET_Y: float = 22.0
const CAPTION_PADDING: Vector2 = Vector2(5.0, 3.0)

# ==================== ЭКСПОРТ ====================
## Радиус взаимодействия, px.
@export var interact_radius: float = 82.0

# ==================== СОСТОЯНИЕ ====================
## Герой рядом: подпись рисуется только вблизи.
var _player_near: bool = false


func _ready() -> void:
	add_to_group(GROUP_INTERACTABLES)
	z_index = 6


func _process(_delta: float) -> void:
	var player: Node2D = get_tree().get_first_node_in_group(GROUP_PLAYER) as Node2D
	_player_near = (
		player != null
		and global_position.distance_to(player.global_position) <= interact_radius
	)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or Global.ui_modal_open:
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	var code: Key = key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
	if code != INTERACT_KEY:
		return
	var overlay: Node = get_tree().get_first_node_in_group(GROUP_UI_OVERLAY)
	if overlay != null and overlay.has_method("open_notice_board"):
		overlay.call("open_notice_board")
	# Клавиша [E] больше никому не достаётся: рядом не должен сработать второй объект.
	get_viewport().set_input_as_handled()


## Щит на столбах: тёплое дерево, козырёк и бежевые листки объявлений.
func _draw() -> void:
	var outline: Color = Global.PAL["outline"]
	_draw_contact_shadow(outline)
	_draw_board(outline)
	if _has_ready_contract():
		_draw_ready_mark(outline)
	if _player_near:
		_draw_caption(outline)

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Есть ли на доске контракт, готовый к сдаче: тогда над щитом горит восклицание.
## Поставки SUPPLY сдаются поставщику в салуне, поэтому доска на них не реагирует.
func _has_ready_contract() -> bool:
	var quest: Dictionary = Global.get_active_quest(Global.QuestBranch.BOUNTY)
	if quest.is_empty():
		return false
	return int(quest.get("stage", 0)) == Global.QUEST_STAGE_CLEARED


## Тень по солнцу: доска стоит на земле, а не парит над дорогой.
func _draw_contact_shadow(outline: Color) -> void:
	var shadow: Color = Color(outline.r, outline.g, outline.b, SHADOW_ALPHA)
	draw_set_transform(SUN_DIRECTION * SHADOW_OFFSET, 0.0, Vector2(1.0, SHADOW_SQUASH))
	draw_circle(Vector2.ZERO, SHADOW_RADIUS, shadow)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Столбы, щит, козырёк и листки: силуэт доски читается с другого конца улицы.
func _draw_board(outline: Color) -> void:
	var wood: Array = Global.PAL["woodWarm"]
	var pale: Array = Global.PAL["woodPale"]
	var post_top: float = BOARD_TOP + BOARD_SIZE.y * 0.5
	var post_height: float = -post_top
	var left_post: Rect2 = Rect2(Vector2(-POST_INSET, post_top), Vector2(POST_SIZE.x, post_height))
	var right_post: Rect2 = Rect2(
		Vector2(POST_INSET - POST_SIZE.x, post_top),
		Vector2(POST_SIZE.x, post_height)
	)
	var posts: Array[Rect2] = [left_post, right_post]
	for post: Rect2 in posts:
		draw_rect(post.grow(OUTLINE_WIDTH * 0.5), outline)
		draw_rect(post, wood[3])

	var board: Rect2 = Rect2(Vector2(-BOARD_SIZE.x * 0.5, BOARD_TOP), BOARD_SIZE)
	draw_rect(board.grow(OUTLINE_WIDTH), outline)
	draw_rect(board, wood[1])
	# Светлая кромка сверху: доска не сливается с тёмным деревом столбов.
	draw_rect(
		Rect2(board.position + Vector2(1.0, 1.0), Vector2(board.size.x - 2.0, 2.0)),
		wood[0]
	)

	var canopy: Rect2 = Rect2(Vector2(-CANOPY_SIZE.x * 0.5, CANOPY_TOP), CANOPY_SIZE)
	draw_rect(canopy.grow(OUTLINE_WIDTH * 0.5), outline)
	draw_rect(canopy, wood[2])

	for index in range(SHEET_COUNT):
		var sheet: Rect2 = Rect2(
			Vector2(-SHEET_STEP * 1.5 + SHEET_STEP * float(index), SHEET_Y),
			SHEET_SIZE
		)
		draw_rect(sheet.grow(1.0), wood[4])
		draw_rect(sheet, pale[0])
		# Строка объявления: листок читается бумагой, а не бежевым квадратом.
		draw_rect(
			Rect2(sheet.position + Vector2(1.0, 3.0), Vector2(sheet.size.x - 2.0, 1.5)),
			pale[2]
		)


## Жёлтый маркер готового контракта: над щитом, чтобы его видно было с дороги.
func _draw_ready_mark(outline: Color) -> void:
	var brass: Array = Global.PAL["brass"]
	_draw_centered_label(
		READY_MARK_TEXT,
		READY_MARK_OFFSET,
		READY_MARK_FONT_SIZE,
		brass[1],
		outline
	)


## Подпись взаимодействия: игрок видит, что доска живая, а не декорация.
func _draw_caption(outline: Color) -> void:
	var brass: Array = Global.PAL["brass"]
	_draw_centered_label(
		CAPTION_TEXT,
		Vector2(0.0, CAPTION_OFFSET_Y),
		CAPTION_FONT_SIZE,
		brass[0],
		outline
	)


## Текст по центру с тёмной подложкой: Node2D не имеет темы, шрифт берётся у движка.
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
	var plate: Rect2 = Rect2(origin - CAPTION_PADDING, text_size + CAPTION_PADDING * 2.0)
	draw_rect(plate, Color(outline.r, outline.g, outline.b, 0.78))
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
