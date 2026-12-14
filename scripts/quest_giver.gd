class_name QuestGiver
extends Node2D
## QuestGiver — квестодатель салуна: старый пианист, который открывает дорогу в лагерь
## бандитов. Узел сам рисует фигуру и знак квеста, а диалог отдаёт оверлею через
## группу "ui_overlay": квестодатель не знает ни одного пути к UI.

# ==================== КОНСТАНТЫ ====================
const GROUP_INTERACTABLES: StringName = &"interactables"
const GROUP_PLAYER: StringName = &"player"
const GROUP_UI_OVERLAY: StringName = &"ui_overlay"
const INTERACT_KEY: Key = KEY_E
## Стадии квеста: 0 — не взят, 1 — активен, 2 — цель достигнута, 3 — закрыт.
const STAGE_NOT_TAKEN: int = 0
const STAGE_ACTIVE: int = 1
const STAGE_CLEARED: int = 2
const STAGE_DONE: int = 3
## Вектор полуденного солнца, отступ и сплющивание контактной тени.
const SUN_DIRECTION: Vector2 = Vector2(0.58, 0.82)
const SHADOW_OFFSET: float = 9.0
const SHADOW_RADIUS: float = 14.0
const SHADOW_SQUASH: float = 0.62
const SHADOW_ALPHA: float = 0.3
## Пропорции фигуры пожилого пианиста, px: корпус, голова, поля и тулья цилиндра.
const TORSO_SIZE: Vector2 = Vector2(18.0, 24.0)
const HEAD_RADIUS: float = 7.0
const BRIM_SIZE: Vector2 = Vector2(20.0, 4.0)
const CROWN_SIZE: Vector2 = Vector2(10.0, 10.0)
const OUTLINE_STEP: float = 1.5
## Знак квеста висит выше шляпы, подпись — ниже ног.
const MARK_OFFSET: Vector2 = Vector2(0.0, -52.0)
const MARK_FONT_SIZE: int = 20
const CAPTION_OFFSET_Y: float = 26.0
## Кегль и подложка подписи "[E] Поговорить".
const CAPTION_FONT_SIZE: int = 12
const CAPTION_PADDING: Vector2 = Vector2(5.0, 3.0)
## Знак готовой к сдаче цели: серый вопросительный знак вместо жёлтого восклицания.
const READY_MARK: String = "?"
const OFFER_MARK: String = "!"

# ==================== ЭКСПОРТ ====================
## Имя квестодателя в шапке диалога.
@export var npc_name: String = "Старый Эли (Пианист)"
## id квеста в Global.quests.
@export var quest_id: String = "quest_piano_camp"
## Радиус, в котором герой может заговорить с NPC, px.
@export var interact_radius: float = 76.0

# ==================== СОСТОЯНИЕ ====================
## Герой рядом: подсказка и знак квеста рисуются только вблизи.
var _player_near: bool = false


func _ready() -> void:
	add_to_group(GROUP_INTERACTABLES)
	z_index = 9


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
	if overlay == null or not overlay.has_method("open_quest_dialogue"):
		return
	overlay.call("open_quest_dialogue", quest_id, npc_name)
	get_viewport().set_input_as_handled()



## Пианист: сюртук, латунный жилет, цилиндр, знак квеста над головой и подпись вблизи.
func _draw() -> void:
	var outline: Color = Global.PAL["outline"]
	_draw_contact_shadow(outline)

	var cloth: Array = Global.PAL["cloth"]
	var brass: Array = Global.PAL["brass"]
	var torso: Rect2 = Rect2(Vector2(-TORSO_SIZE.x * 0.5, -TORSO_SIZE.y), TORSO_SIZE)
	draw_rect(torso.grow(OUTLINE_STEP), outline)
	draw_rect(torso, cloth[1])
	# Латунный жилет читается как «человек при деньгах», а не как бандит в плаще.
	var vest: Rect2 = Rect2(
		torso.position + Vector2(3.0, 5.0),
		Vector2(TORSO_SIZE.x - 6.0, TORSO_SIZE.y - 7.0)
	)
	draw_rect(vest, brass[3])
	draw_rect(Rect2(vest.position, Vector2(2.0, vest.size.y)), brass[2])

	var head_center: Vector2 = Vector2(0.0, torso.position.y - HEAD_RADIUS * 0.5)
	_draw_head(head_center, outline)
	_draw_top_hat(head_center, outline)
	_draw_quest_mark(outline)
	if _player_near:
		_draw_caption(outline)

# ==================== СЛУЖЕБНЫЕ МЕТОДЫ ====================

## Тень по солнцу: фигура стоит на полу, а не парит над ним.
func _draw_contact_shadow(outline: Color) -> void:
	var shadow: Color = Color(outline.r, outline.g, outline.b, SHADOW_ALPHA)
	draw_set_transform(SUN_DIRECTION * SHADOW_OFFSET, 0.0, Vector2(1.0, SHADOW_SQUASH))
	draw_circle(Vector2.ZERO, SHADOW_RADIUS, shadow)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Голова с седыми усами: пожилой пианист читается даже в тёмном углу зала.
func _draw_head(head_center: Vector2, outline: Color) -> void:
	var skin: Array = Global.PAL["skin"]
	draw_circle(head_center, HEAD_RADIUS + OUTLINE_STEP, outline)
	draw_circle(head_center, HEAD_RADIUS, skin[1])
	draw_rect(Rect2(head_center + Vector2(-5.0, 2.5), Vector2(10.0, 2.0)), skin[0])
	# Глаза-пиксели: лицо повёрнуто к герою, а не в пустоту.
	draw_rect(Rect2(head_center + Vector2(-4.0, -2.0), Vector2(2.0, 2.0)), outline)
	draw_rect(Rect2(head_center + Vector2(2.0, -2.0), Vector2(2.0, 2.0)), outline)


## Цилиндр: широкие поля и высокая тулья — силуэт музыканта из салуна.
func _draw_top_hat(head_center: Vector2, outline: Color) -> void:
	var leather: Array = Global.PAL["leather"]
	var brim_top: float = head_center.y - HEAD_RADIUS - BRIM_SIZE.y * 0.5
	var brim: Rect2 = Rect2(Vector2(head_center.x - BRIM_SIZE.x * 0.5, brim_top), BRIM_SIZE)
	draw_rect(brim.grow(1.0), outline)
	draw_rect(brim, leather[2])
	var crown: Rect2 = Rect2(
		Vector2(head_center.x - CROWN_SIZE.x * 0.5, brim_top - CROWN_SIZE.y),
		CROWN_SIZE
	)
	draw_rect(crown.grow(1.0), outline)
	draw_rect(crown, leather[3])
	draw_rect(Rect2(crown.position, Vector2(crown.size.x, 2.5)), leather[1])


## Знак квеста: жёлтое восклицание ждёт задания, серый вопрос — сдачи.
func _draw_quest_mark(outline: Color) -> void:
	var stage: int = Global.get_quest_stage(quest_id)
	if stage == STAGE_DONE:
		return
	var brass: Array = Global.PAL["brass"]
	var steel: Array = Global.PAL["steelLight"]
	var mark_color: Color = steel[2] if stage == STAGE_ACTIVE else brass[0]
	var text: String = READY_MARK if stage == STAGE_ACTIVE else OFFER_MARK
	_draw_centered_text(text, MARK_OFFSET, MARK_FONT_SIZE, mark_color, outline)


## Подпись "[E] Поговорить": тёмная плашка держит текст читаемым на любом полу.
func _draw_caption(outline: Color) -> void:
	var brass: Array = Global.PAL["brass"]
	var caption: String = "[E] Поговорить"
	_draw_centered_text(caption, Vector2(0.0, CAPTION_OFFSET_Y), CAPTION_FONT_SIZE, brass[0], outline)


## Текст по центру с тёмной подложкой: Node2D не имеет темы, шрифт берётся у движка.
func _draw_centered_text(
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
