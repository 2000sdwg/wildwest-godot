class_name WhiskeyServeView
extends VBoxContainer
## WhiskeyServeView — окно подачи авторского виски: мини-портрет гостя, его фраза-зацепка,
## десять вариантов напитка (чистый виски и девять добавок) и живой блокнот бармена.
## После дегустации виджет перестраивается в экран реакции, чтобы игрок успел прочитать
## намёк при промахе и новую запись блокнота. Портрет рисуется процедурно в _draw(),
## палитра задана литералами Color(r, g, b, a): Global.PAL грузится в рантайме.

# ==================== СИГНАЛЫ ====================
## Игрок выбрал напиток: "" — чистый виски, иначе id ингредиента.
signal serve_requested(ingredient_id: String)
## Игрок прочитал реакцию гостя и закрывает окно.
signal finish_closed()

# ==================== КОНСТАНТЫ ====================
## Колонки сетки напитков и отступы внутри виджета.
const GRID_COLUMNS: int = 2
const GRID_H_SEPARATION: int = 8
const GRID_V_SEPARATION: int = 6
const COLUMN_SEPARATION: int = 10
const HEADER_SEPARATION: int = 10
## Кегли окна: заголовок гостя крупнее подсказок, вердикт — самый заметный.
const FONT_SIZE_HEADER: int = 17
const FONT_SIZE_HINT: int = 13
const FONT_SIZE_NOTE: int = 12
const FONT_SIZE_BUTTON: int = 12
const FONT_SIZE_VERDICT: int = 18
const FONT_SIZE_RESULT: int = 14
## Подписи окна: кнопка чистого виски, шаблон кнопки добавки и строка блокнота.
const PLAIN_BUTTON_TEXT: String = "Чистый виски (без добавок)\nБазовый вкус • ∞"
const INGREDIENT_BUTTON_TEXT: String = "«%s» (%s) — x%d\n%s"
const TRAIT_LIST_FORMAT: String = "[%s]"
const TRAIT_SEPARATOR: String = " + "
const TRAITS_UNKNOWN_TEXT: String = "[Свойства: ???]"
const HEADER_FORMAT: String = "Гость: %s"
const HINT_QUOTE_FORMAT: String = "«%s»"
const NOTES_FORMAT: String = "Блокнот — Любит: %s | Не выносит: %s"
const NOTE_UNKNOWN_TEXT: String = "???"
const VERDICT_PERFECT: String = "ИДЕАЛЬНО! +$%d"
const VERDICT_GOOD: String = "ХОРОШО • +$%d"
const VERDICT_MISS: String = "ПРОВАЛ! +$%d"
const SERVED_FORMAT: String = "Подано: «%s»"
const DISCOVERED_FORMAT: String = "Записано в блокнот: %s"
const CONTINUE_BUTTON_TEXT: String = "Продолжить [E / Пробел / Esc]"
## Качество подачи: 2 — идеально, 1 — хорошо, 0 — провал.
const QUALITY_PERFECT: int = 2
const QUALITY_GOOD: int = 1
## Цвета литералами: палитра Global грузится в рантайме и в const не входит.
const COLOR_HEADER: Color = Color(0.9490196, 0.8549020, 0.5686275, 1.0)
const COLOR_HINT: Color = Color(0.9490196, 0.8980392, 0.7843137, 1.0)
const COLOR_NOTE: Color = Color(0.8392157, 0.6823529, 0.3215686, 1.0)
const COLOR_GOLD: Color = Color(0.9764706, 0.8549020, 0.4274510, 1.0)
const COLOR_TEXT: Color = Color(0.7294118, 0.7137255, 0.6745098, 1.0)
const COLOR_PERFECT: Color = Color(0.7254902, 0.8431373, 0.4745098, 1.0)
const COLOR_GOOD: Color = Color(0.8392157, 0.6823529, 0.3215686, 1.0)
const COLOR_MISS: Color = Color(0.7882353, 0.1411765, 0.1098039, 1.0)
const COLOR_BUTTON_FILL: Color = Color(0.18, 0.13, 0.09, 1.0)
const COLOR_BUTTON_FILL_HOVER: Color = Color(0.26, 0.19, 0.12, 1.0)
const COLOR_BUTTON_FILL_PRESSED: Color = Color(0.13, 0.09, 0.06, 1.0)
const COLOR_BUTTON_FILL_DISABLED: Color = Color(0.11, 0.088, 0.07, 1.0)
const COLOR_BUTTON_BORDER: Color = Color(0.6784314, 0.5098039, 0.1960784, 1.0)
const COLOR_BUTTON_BORDER_DISABLED: Color = Color(0.35, 0.29, 0.18, 1.0)
const COLOR_BUTTON_TEXT: Color = Color(0.9490196, 0.8549020, 0.5686275, 1.0)
const COLOR_BUTTON_TEXT_HOVER: Color = Color(1.0, 0.96, 0.82, 1.0)
const COLOR_BUTTON_TEXT_DISABLED: Color = Color(0.45, 0.42, 0.38, 1.0)

# ==================== СОСТОЯНИЕ ====================
## Типаж гостя, для которого собран виджет: ключ реестра Global.PATRON_ARCHETYPES.
var _archetype_id: String = ""
## Показан экран реакции гостя: Esc и [E] ведут себя как «Продолжить».
var _showing_result: bool = false


func _init() -> void:
	add_theme_constant_override("separation", COLUMN_SEPARATION)
	focus_mode = Control.FOCUS_NONE

# ==================== ПУБЛИЧНЫЙ API ====================

## Перестраивает виджет в режим выбора напитка для данного архетипа гостя.
func setup_for_guest(archetype_id: String) -> void:
	_archetype_id = archetype_id if Global.PATRON_ARCHETYPES.has(archetype_id) else "cowboy"
	_showing_result = false
	_clear_children()
	_add_guest_header()
	_add_drink_grid()
	visible = true


## Перестраивает виджет в режим дегустации: вердикт, реплика гостя и запись блокнота.
func show_result(result: Dictionary) -> void:
	_showing_result = true
	_clear_children()

	var quality: int = int(result.get("quality", QUALITY_GOOD))
	var earned: int = int(result.get("earned", 0))
	var verdict_label: Label = _make_label(FONT_SIZE_VERDICT, _verdict_color(quality))
	verdict_label.name = "Verdict"
	verdict_label.text = _verdict_text(quality, earned)
	verdict_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(verdict_label)

	var served_label: Label = _make_label(FONT_SIZE_RESULT, COLOR_TEXT)
	served_label.name = "Served"
	served_label.text = SERVED_FORMAT % String(result.get("drink_name", ""))
	served_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(served_label)

	var reaction_label: Label = _make_label(FONT_SIZE_HINT, COLOR_HINT)
	reaction_label.name = "Reaction"
	reaction_label.text = String(result.get("reaction", ""))
	reaction_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(reaction_label)

	# Новая запись блокнота: золотая строка, её игрок читает до закрытия окна.
	var discovered: String = String(result.get("discovered", ""))
	if not discovered.is_empty():
		var note_label: Label = _make_label(FONT_SIZE_NOTE, COLOR_GOLD)
		note_label.name = "Discovered"
		note_label.text = DISCOVERED_FORMAT % discovered
		note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(note_label)

	var continue_button: Button = _make_text_button(CONTINUE_BUTTON_TEXT)
	continue_button.name = "Continue"
	continue_button.pressed.connect(_on_continue_pressed)
	add_child(continue_button)


## true, пока показан экран реакции гостя: оверлей по нему решает судьбу [E] и [Esc].
func is_showing_result() -> bool:
	return _showing_result

# ==================== ЭКРАН ВЫБОРА ====================

## Шапка гостя: мини-портрет типажа слева, имя, фраза-зацепка и блокнот справа.
func _add_guest_header() -> void:
	var header: HBoxContainer = HBoxContainer.new()
	header.name = "GuestHeader"
	header.add_theme_constant_override("separation", HEADER_SEPARATION)
	add_child(header)

	var badge: ArchetypeBadge = ArchetypeBadge.new()
	badge.name = "GuestBadge"
	badge.archetype_id = _archetype_id
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	header.add_child(badge)

	var info: VBoxContainer = VBoxContainer.new()
	info.name = "GuestInfo"
	info.add_theme_constant_override("separation", 3)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(info)

	var arch: Dictionary = _archetype()
	var name_label: Label = _make_label(FONT_SIZE_HEADER, COLOR_HEADER)
	name_label.name = "GuestName"
	name_label.text = HEADER_FORMAT % String(arch.get("name", _archetype_id))
	info.add_child(name_label)

	var hint_label: Label = _make_label(FONT_SIZE_HINT, COLOR_HINT)
	hint_label.name = "GuestHint"
	hint_label.text = HINT_QUOTE_FORMAT % String(arch.get("hint", ""))
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(hint_label)

	var note_label: Label = _make_label(FONT_SIZE_NOTE, COLOR_NOTE)
	note_label.name = "GuestNotes"
	note_label.text = _notes_text()
	note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(note_label)


## Сетка напитков: чистый виски всегда активен, девять добавок — по остатку на полке.
func _add_drink_grid() -> void:
	var grid: GridContainer = GridContainer.new()
	grid.name = "DrinkGrid"
	grid.columns = GRID_COLUMNS
	grid.add_theme_constant_override("h_separation", GRID_H_SEPARATION)
	grid.add_theme_constant_override("v_separation", GRID_V_SEPARATION)
	add_child(grid)

	var plain_button: Button = _make_text_button(PLAIN_BUTTON_TEXT)
	plain_button.name = "Drink_plain"
	plain_button.pressed.connect(_on_drink_pressed.bind(""))
	grid.add_child(plain_button)

	for ingredient_id: String in Global.WHISKEY_INGREDIENT_ORDER:
		var button: Button = _make_text_button(_drink_button_text(ingredient_id))
		button.name = "Drink_%s" % ingredient_id
		if Global.get_ingredient_count(ingredient_id) <= 0:
			# Пустая полка: кнопка гаснет, чтобы игрок не искал призрачную добавку.
			button.disabled = true
			grid.add_child(button)
			continue
		button.pressed.connect(_on_drink_pressed.bind(ingredient_id))
		grid.add_child(button)


## Текст кнопки добавки: абсурдное название, остаток на полке и открытые свойства.
func _drink_button_text(ingredient_id: String) -> String:
	var ing: Dictionary = _ingredient(ingredient_id)
	var drink_name: String = String(ing.get("drink_name", ""))
	var ing_name: String = String(ing.get("name", ingredient_id))
	var count: int = Global.get_ingredient_count(ingredient_id)
	return INGREDIENT_BUTTON_TEXT % [drink_name, ing_name, count, _traits_line(ingredient_id)]


## Открытые свойства ингредиента одной строкой; неоткрытые остаются загадкой.
func _traits_line(ingredient_id: String) -> String:
	var opened: Array[String] = Global.get_ingredient_discovered_traits(ingredient_id)
	if opened.is_empty():
		return TRAITS_UNKNOWN_TEXT
	var labels: PackedStringArray = PackedStringArray()
	for trait_id: String in opened:
		labels.append(_trait_label(trait_id))
	return TRAIT_LIST_FORMAT % TRAIT_SEPARATOR.join(labels)


## Строка блокнота по архетипу: открытые вкусы подписаны, закрытые — «???».
func _notes_text() -> String:
	var notes: Dictionary = Global.get_archetype_notes(_archetype_id)
	return NOTES_FORMAT % [
		_note_label_for("likes", String(notes.get("likes", ""))),
		_note_label_for("hates", String(notes.get("hates", ""))),
	]


## Русское название свойства из записи блокнота: пустая запись — ещё не открыто.
func _note_label_for(note_kind: String, ingredient_id: String) -> String:
	if ingredient_id.is_empty():
		return NOTE_UNKNOWN_TEXT
	var arch: Dictionary = _archetype()
	return _trait_label(String(arch.get(note_kind, "")))

# ==================== ОБРАБОТЧИКИ ====================

## Нажатие на напиток: наружу уходит только id добавки, остальное решает заказ гостя.
func _on_drink_pressed(ingredient_id: String) -> void:
	get_viewport().set_input_as_handled()
	serve_requested.emit(ingredient_id)


## Экран реакции прочитан: оверлей закрывает окно и снимает модальный блок.
func _on_continue_pressed() -> void:
	get_viewport().set_input_as_handled()
	finish_closed.emit()

# ==================== ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ====================

## Строка реестра архетипа: неизвестный ключ даёт пустой словарь вместо падения.
func _archetype() -> Dictionary:
	var raw: Variant = Global.PATRON_ARCHETYPES.get(_archetype_id, null)
	if raw is Dictionary:
		return raw
	return {}


## Строка реестра ингредиента: тем же правилом, что и архетип.
func _ingredient(ingredient_id: String) -> Dictionary:
	var raw: Variant = Global.WHISKEY_INGREDIENTS.get(ingredient_id, null)
	if raw is Dictionary:
		return raw
	return {}


## Русское название свойства: незнакомый ключ остаётся как есть, но не ломает подпись.
func _trait_label(trait_id: String) -> String:
	if trait_id.is_empty():
		return NOTE_UNKNOWN_TEXT
	var raw: Variant = Global.WHISKEY_TRAIT_LABELS.get(trait_id, null)
	if raw is String:
		return String(raw)
	return trait_id


## Вердикт по качеству подачи: зелёный идеал, латунное «хорошо», кровавый провал.
func _verdict_text(quality: int, earned: int) -> String:
	if quality >= QUALITY_PERFECT:
		return VERDICT_PERFECT % earned
	if quality >= QUALITY_GOOD:
		return VERDICT_GOOD % earned
	return VERDICT_MISS % earned


func _verdict_color(quality: int) -> Color:
	if quality >= QUALITY_PERFECT:
		return COLOR_PERFECT
	if quality >= QUALITY_GOOD:
		return COLOR_GOOD
	return COLOR_MISS


## Убирает все дочерние узлы: режим выбора и режим реакции переиспользуют один виджет.
func _clear_children() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()


## Подпись окна: шрифт и цвет задаются темой, файлы шрифтов проекту не нужны.
func _make_label(font_size: int, font_color: Color) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", font_color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## Кнопка напитка: деревянная плашка в латунной рамке, две строки текста с переносом.
func _make_text_button(caption: String) -> Button:
	var button: Button = Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", FONT_SIZE_BUTTON)
	button.add_theme_color_override("font_color", COLOR_BUTTON_TEXT)
	button.add_theme_color_override("font_hover_color", COLOR_BUTTON_TEXT_HOVER)
	button.add_theme_color_override("font_disabled_color", COLOR_BUTTON_TEXT_DISABLED)
	button.add_theme_stylebox_override(
		"normal",
		_make_button_style(COLOR_BUTTON_FILL, COLOR_BUTTON_BORDER)
	)
	button.add_theme_stylebox_override(
		"hover",
		_make_button_style(COLOR_BUTTON_FILL_HOVER, COLOR_BUTTON_BORDER)
	)
	button.add_theme_stylebox_override(
		"pressed",
		_make_button_style(COLOR_BUTTON_FILL_PRESSED, COLOR_BUTTON_BORDER)
	)
	button.add_theme_stylebox_override(
		"disabled",
		_make_button_style(COLOR_BUTTON_FILL_DISABLED, COLOR_BUTTON_BORDER_DISABLED)
	)
	return button


func _make_button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0
	return style

# ==================== ВНУТРЕННИЕ КЛАССЫ ====================

## Мини-портрет гостя 48x48: шляпа и воротник типажа. Портрет процедурный, поэтому
## окно виски не зависит от спрайтов и сцен, а типаж читается с первого взгляда.
class ArchetypeBadge:
	extends Control

	## Габариты значка и геометрия фигуры внутри него, px.
	const BADGE_SIZE: Vector2 = Vector2(48.0, 48.0)
	const CENTER_X: float = 24.0
	const HEAD_CENTER: Vector2 = Vector2(24.0, 25.0)
	const HEAD_RADIUS: float = 8.0
	const HEAD_OUTLINE: float = 1.5
	const TORSO_TOP: float = 32.0
	const TORSO_SIZE: Vector2 = Vector2(20.0, 14.0)
	const BRIM_Y: float = 17.0
	const BRIM_HEIGHT: float = 3.5
	const BRIM_HALF_WIDTH: float = 14.0
	const CROWN_WIDTH: float = 10.0
	const HAT_BAND_HEIGHT: float = 1.5
	const EYE_SIZE: float = 2.0
	## Цвета литералами: палитра Global грузится в рантайме и в const не входит.
	const COLOR_BACKDROP: Color = Color(0.1098039, 0.0823529, 0.0627451, 1.0)
	const COLOR_FRAME: Color = Color(0.6784314, 0.5098039, 0.1960784, 1.0)

	## Ключ типажа: "cowboy", "miner", "dandy" или "gunslinger".
	var archetype_id: String = "cowboy"

	func _init() -> void:
		custom_minimum_size = BADGE_SIZE
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var outline: Color = Global.PAL["outline"]
		draw_rect(Rect2(Vector2.ZERO, BADGE_SIZE), COLOR_BACKDROP)
		draw_rect(Rect2(Vector2.ZERO, BADGE_SIZE), COLOR_FRAME, false, 1.5)
		_draw_torso(outline)
		_draw_head(outline)
		_draw_neckwear(outline)
		_draw_hat(outline)

	## Корпус и воротник: жилет ковбоя, роба шахтёра, наряд денди и плащ стрелка.
	func _draw_torso(outline: Color) -> void:
		var body_color: Color = Global.PAL["leather"][2]
		var edge_color: Color = Global.PAL["leather"][0]
		if archetype_id == "miner":
			body_color = Global.PAL["steelDark"][3]
			edge_color = Global.PAL["steelDark"][1]
		elif archetype_id == "dandy":
			body_color = Global.PAL["woodPale"][0]
			edge_color = Global.PAL["woodPale"][2]
		elif archetype_id == "gunslinger":
			body_color = Global.PAL["cloth"][1]
			edge_color = Global.PAL["cloth"][0]
		var torso: Rect2 = Rect2(
			Vector2(CENTER_X - TORSO_SIZE.x * 0.5, TORSO_TOP),
			TORSO_SIZE
		)
		draw_rect(torso.grow(1.0), outline)
		draw_rect(torso, body_color)
		# Светлая кромка слева: фигура не сливается с тёмной подложкой значка.
		draw_rect(
			Rect2(torso.position + Vector2(1.5, 1.5), Vector2(3.0, torso.size.y - 3.0)),
			edge_color
		)
		if archetype_id != "dandy":
			return
		# Золотая жилетная полоска: денди узнаётся по нарядному воротнику.
		draw_rect(
			Rect2(
				torso.position + Vector2(2.0, torso.size.y * 0.45),
				Vector2(torso.size.x - 4.0, 2.0)
			),
			Global.PAL["brass"][0]
		)

	## Голова и два пиксельных глаза: портрет смотрит прямо на игрока.
	func _draw_head(outline: Color) -> void:
		var skin: Color = Global.PAL["skin"][1]
		if archetype_id == "dandy":
			skin = Global.PAL["skin"][0]
		draw_circle(HEAD_CENTER, HEAD_RADIUS + HEAD_OUTLINE, outline)
		draw_circle(HEAD_CENTER, HEAD_RADIUS, skin)
		var eyes_y: float = HEAD_CENTER.y - EYE_SIZE * 0.5
		draw_rect(Rect2(Vector2(CENTER_X - 4.0, eyes_y), Vector2(EYE_SIZE, EYE_SIZE)), outline)
		draw_rect(Rect2(Vector2(CENTER_X + 2.0, eyes_y), Vector2(EYE_SIZE, EYE_SIZE)), outline)

	## Борода шахтёра и красный платок стрелка: типаж читается без шляпы.
	func _draw_neckwear(outline: Color) -> void:
		if archetype_id == "miner":
			draw_rect(
				Rect2(
					Vector2(CENTER_X - 5.5, HEAD_CENTER.y + 3.0),
					Vector2(11.0, 4.0)
				),
				Global.PAL["stone"][4]
			)
			return
		if archetype_id != "gunslinger":
			return
		var kerchief: Rect2 = Rect2(Vector2(CENTER_X - 6.0, TORSO_TOP + 1.0), Vector2(12.0, 5.0))
		draw_rect(kerchief.grow(1.0), outline)
		draw_rect(kerchief, Global.PAL["barnRed"][0])

	## Шляпа типажа: пыльные поля, плоская кепка, высокий цилиндр или чёрный силуэт.
	func _draw_hat(outline: Color) -> void:
		if archetype_id == "miner":
			_draw_flat_cap(outline)
			return
		if archetype_id == "dandy":
			_draw_top_hat(outline)
			return
		if archetype_id == "gunslinger":
			_draw_gunslinger_hat(outline)
			return
		_draw_cowboy_hat(outline)

	## Ковбой: широкие пыльные поля и низкая тулья дорожной шляпы.
	func _draw_cowboy_hat(outline: Color) -> void:
		var dirt: Array = Global.PAL["dirt"]
		_draw_hat_shapes(outline, dirt[3], dirt[4], 6.5, Color(0.0, 0.0, 0.0, 0.0))

	## Стрелок: чёрная шляпа с красной лентой.
	func _draw_gunslinger_hat(outline: Color) -> void:
		var cloth: Array = Global.PAL["cloth"]
		var barn_red: Array = Global.PAL["barnRed"]
		_draw_hat_shapes(outline, cloth[4], cloth[4], 7.5, barn_red[0])

	## Денди: высокий чёрный цилиндр с латунной лентой.
	func _draw_top_hat(outline: Color) -> void:
		var cloth: Array = Global.PAL["cloth"]
		_draw_hat_shapes(outline, cloth[4], cloth[4], 12.0, Global.PAL["brass"][1])

	## Шахтёр: плоская кепка вдвое ниже обычной тульи.
	func _draw_flat_cap(outline: Color) -> void:
		var stone: Array = Global.PAL["stone"]
		_draw_hat_shapes(outline, stone[3], stone[2], 3.5, Color(0.0, 0.0, 0.0, 0.0))

	## Общий силуэт шляпы: поля, тулья и лента внизу тульи.
	func _draw_hat_shapes(
		outline: Color,
		brim_color: Color,
		crown_color: Color,
		crown_height: float,
		band_color: Color
	) -> void:
		var brim: Rect2 = Rect2(
			Vector2(CENTER_X - BRIM_HALF_WIDTH, BRIM_Y),
			Vector2(BRIM_HALF_WIDTH * 2.0, BRIM_HEIGHT)
		)
		var crown: Rect2 = Rect2(
			Vector2(CENTER_X - CROWN_WIDTH * 0.5, BRIM_Y - crown_height),
			Vector2(CROWN_WIDTH, crown_height)
		)
		draw_rect(brim.grow(1.0), outline)
		draw_rect(brim, brim_color)
		draw_rect(crown.grow(1.0), outline)
		draw_rect(crown, crown_color)
		if band_color.a <= 0.0:
			return
		draw_rect(
			Rect2(
				Vector2(crown.position.x, crown.end.y - HAT_BAND_HEIGHT),
				Vector2(crown.size.x, HAT_BAND_HEIGHT)
			),
			band_color
		)
