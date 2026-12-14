class_name TacticalReloadOverlay
extends Control
## TacticalReloadOverlay — компактный барабан револьвера или срез трубы Winchester внизу
## экрана: игрок в реальном времени пересобирает очередь выстрелов, а центр боя остаётся
## полностью открытым. Работает без паузы и без Global.ui_modal_open — мир идёт своим ходом.
## Вся геометрия и хитбоксы масштабируются единым коэффициентом s = Global.ui_scale.

# ==================== КОНСТАНТЫ ====================
## Базовые габариты при ui_scale = 1.0: вся геометрия и хитбоксы умножаются на s = Global.ui_scale.
## Барабан револьвера: корпус, каморы и радиус их расстановки, px.
const DRUM_RADIUS: float = 64.0
const CHAMBER_RADIUS: float = 14.0
const CHAMBER_RING_RADIUS: float = 39.0
## Допуск попадания мышью по каморе и по телу барабана, px.
const CHAMBER_CATCH: float = 3.0
const DRUM_CATCH: float = 6.0
## Радиус центральной оси-экстрактора: клик по ней высыпает все патроны.
const HUB_RADIUS: float = 15.0
## Габариты среза трубчатого магазина Winchester, px.
const TUBE_SIZE: Vector2 = Vector2(320.0, 82.0)
const TUBE_MARGIN: float = 9.0
const TUBE_CELL_GAP: float = 4.0
const TUBE_HEADER_HEIGHT: float = 18.0
const TUBE_CELL_INSET: float = 8.0
const TUBE_BUTTON_SIZE: Vector2 = Vector2(92.0, 14.0)
## Панель выбора патронов слева от виджета: три компактные карточки, px.
const PANEL_WIDTH: float = 122.0
const PANEL_GAP: float = 10.0
const PANEL_PADDING: float = 5.0
const PANEL_HEADER_HEIGHT: float = 11.0
const PANEL_CARD_HEIGHT: float = 18.0
const PANEL_CARD_GAP: float = 3.0
## Нижняя кромка виджета: полоска прогресса и короткая подсказка живут под корпусом, px.
const BOTTOM_MARGIN: float = 14.0
const PROGRESS_SIZE: Vector2 = Vector2(224.0, 5.0)
const PROGRESS_GAP: float = 8.0
const HINT_GAP: float = 6.0
## Подложка строки подсказки: отступы от текста по бокам, сверху и снизу, px.
const HINT_PLATE_PADDING: float = 6.0
const HINT_PLATE_TOP: float = 10.0
const HINT_PLATE_BOTTOM: float = 4.0
## Нижне-левая боевая панель CombatHUD: её ширина 360 * s + 12, виджет её не задевает.
const COMBAT_PANEL_WIDTH: float = 360.0
const COMBAT_PANEL_CLEARANCE: float = 12.0
const EDGE_CLEARANCE: float = 8.0
## Сколько живёт вспышка слота после вставки/выемки, сек.
const FLASH_TIME: float = 0.18
## Кегли подписей при s = 1.0: дальше они умножаются на масштаб интерфейса.
const FONT_SIZE_TINY: int = 11
const FONT_SIZE_SMALL: int = 12
const FONT_SIZE_HINT: int = 13
## Ниже этого кегля теги патронов и цифры слотов не читаются.
const FONT_SIZE_MIN: int = 9
## Цвета сняты с Global.PAL литералами: палитра грузится в рантайме и в const не входит.
const COLOR_FRAME: Color = Color(0.0784314, 0.0588235, 0.0470588)          # outline #140f0c
const COLOR_DRUM_FILL: Color = Color(0.1058824, 0.1137255, 0.1254902, 0.94)
const COLOR_DRUM_RIM: Color = Color(0.3098039, 0.3098039, 0.2941176)
const COLOR_CELL_FILL: Color = Color(0.1411765, 0.1568627, 0.1725490, 0.94)
const COLOR_CARD_SELECTED: Color = Color(0.1725490, 0.1568627, 0.1215686, 0.96)
const COLOR_CHAMBER_HOLE: Color = Color(0.0431373, 0.0431373, 0.0470588)
const COLOR_BRASS: Color = Color(0.8392157, 0.6823529, 0.3215686)          # brass[1]
const COLOR_BRASS_DIM: Color = Color(0.6784314, 0.5098039, 0.1960784)      # brass[2]
const COLOR_TEXT: Color = Color(0.7294118, 0.7137255, 0.6745098)           # steelLight[1]
const COLOR_TEXT_DIM: Color = Color(0.5450980, 0.5333333, 0.5019608)       # steelLight[2]
const COLOR_SPENT: Color = Color(0.4705882, 0.3372549, 0.1137255)          # brass[3]
const COLOR_UNLOAD: Color = Color(0.7882353, 0.1411765, 0.1098039)         # blood[0]
const COLOR_FLASH: Color = Color(0.9803922, 0.9019608, 0.7215686)
const COLOR_HINT_PLATE: Color = Color(0.0392157, 0.0313726, 0.0235294, 0.72)
## Типы патронов: гильза, пуля и краткий тег — одни и те же во всех видах.
const COLOR_CASE_STANDARD: Color = Color(0.8392157, 0.6823529, 0.3215686)
const COLOR_BULLET_STANDARD: Color = Color(0.7215686, 0.7058824, 0.6784314)
const COLOR_CASE_AP: Color = Color(0.4392157, 0.4705882, 0.5098039)
const COLOR_BULLET_AP: Color = Color(0.4196078, 0.7843137, 0.8784314)
const COLOR_CASE_INCENDIARY: Color = Color(0.6784314, 0.5098039, 0.1960784)
const COLOR_BULLET_INCENDIARY: Color = Color(0.9098039, 0.3215686, 0.1411765)
## Подписи и теги типов патронов: панель выбора, каморы и ячейки трубы читают их.
const AMMO_LABELS: Dictionary = {
	"standard": "ОБЫЧНЫЕ",
	"ap": "БРОНЕБОЙ",
	"incendiary": "ЗАЖИГАТ.",
}
const AMMO_TAGS: Dictionary = {
	"standard": "STD",
	"ap": "AP",
	"incendiary": "ЗАЖ",
}
## Готовые строки интерфейса: подсказка, шапка трубы и панели.
const HINT_TEXT: String = "[R] +1/Закр. • [ЛКМ] Слот • [ПКМ/Esc] Закр."
const PANEL_TITLE: String = "ПАТРОНЫ"
const TUBE_TITLE: String = "ТРУБА — ОЧЕРЕДЬ FIFO"
const TUBE_UNLOAD_TEXT: String = "СБРОСИТЬ ВСЕ"
const TUBE_NEXT_TEXT: String = "СЛЕД. ВЫСТРЕЛ"
const HUB_HINT: String = "СБРОС"
const NEXT_FIRE_TEXT: String = "СЛЕД."

# ==================== ЭКСПОРТ ====================
## Контроллер оружия героя: источник камор, резерва и операций со слотами.
var weapon_controller: WeaponController = null
## Герой, чей ствол перезаряжается: смерть и перекат закрывают виджет.
var player: Player = null

# ==================== СЛУЖЕБНОЕ ====================
## Позиция курсора внутри виджета: подсветка камор, карточек и кнопок.
var _hover_pos: Vector2 = Vector2(-1000.0, -1000.0)
## Остаток вспышки каждого слота, сек: затухает за FLASH_TIME.
var _slot_flash: Array[float] = []


func _ready() -> void:
	# Клавиатура боя остаётся у героя: WASD, [R], [Space] и [Shift] виджет не перехватывает.
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _process(delta: float) -> void:
	var active: bool = _is_active()
	visible = active
	mouse_filter = Control.MOUSE_FILTER_STOP if active else Control.MOUSE_FILTER_IGNORE
	if not active:
		return
	_bind_controller()
	_decay_flashes(delta)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not _is_active():
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		_hover_pos = motion.position
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_RIGHT:
		weapon_controller.close_reload()
		accept_event()
		return
	if button.button_index != MOUSE_BUTTON_LEFT:
		return

	var pos: Vector2 = button.position
	var ammo_type: String = _ammo_type()
	# 1. Панель спецпатронов: карточка меняет тип, клик по её рамке просто гасим.
	if Global.has_any_special_ammo(ammo_type):
		var card_index: int = _ammo_card_at(pos)
		if card_index != -1:
			var kind: String = Global.AMMO_KINDS[card_index]
			if Global.get_ammo_count(ammo_type, kind) > 0:
				weapon_controller.set_selected_ammo_kind(kind)
			accept_event()
			return
		if _ammo_panel_rect().has_point(pos):
			accept_event()
			return
	# 2. Ось барабана / кнопка «СБРОСИТЬ ВСЕ»: все живые патроны уходят в резерв.
	if _hit_unload_all(pos):
		if _has_live_rounds():
			weapon_controller.try_unload_all()
		accept_event()
		return
	# 3. Слоты: живой патрон вынимается, пустой заряжается выбранным типом.
	var slot_index: int = _slot_at(pos)
	if slot_index != -1:
		if Global.is_live_chamber(_slot_state(slot_index)):
			weapon_controller.try_unload_slot(slot_index)
		else:
			weapon_controller.try_load_slot(slot_index, true)
		accept_event()
		return
	# 4. Промах на пару пикселей внутри корпуса: барабан не закрываем, выстрела нет.
	if _hit_body(pos):
		accept_event()
		return
	# 5. Клик мимо виджета закрывает перезарядку: событие съедено, оружие не стреляет.
	weapon_controller.close_reload()
	accept_event()

# ==================== СОСТОЯНИЕ И СИГНАЛЫ ====================

## Виджет живёт, только пока открыт барабан и нет модального окна: пауза не нужна.
func _is_active() -> bool:
	if Global.ui_modal_open:
		return false
	if weapon_controller == null or not is_instance_valid(weapon_controller):
		return false
	if not weapon_controller.is_reloading:
		return false
	# Герой погиб или ушёл в перекат — контроллер уже закрывает барабан.
	if player != null and is_instance_valid(player) and (player.is_dead or player.is_rolling):
		return false
	return true


## Подписка на сигнал слотов: вспышка появляется ровно там, где изменился патрон.
func _bind_controller() -> void:
	var ctrl: WeaponController = weapon_controller
	if ctrl == null or not is_instance_valid(ctrl):
		return
	if ctrl.slot_changed.is_connected(_on_slot_changed):
		return
	ctrl.slot_changed.connect(_on_slot_changed)


func _on_slot_changed(slot_index: int, _was_insert: bool) -> void:
	var count: int = _slot_count()
	if count <= 0:
		return
	if _slot_flash.size() != count:
		_slot_flash.resize(count)
		_slot_flash.fill(0.0)
	if slot_index < 0:
		# «Высыпать всё»: вспыхивают все слоты сразу.
		for index in range(count):
			_slot_flash[index] = FLASH_TIME
		return
	if slot_index < count:
		_slot_flash[slot_index] = FLASH_TIME


func _decay_flashes(delta: float) -> void:
	for index in range(_slot_flash.size()):
		if _slot_flash[index] <= 0.0:
			continue
		_slot_flash[index] = maxf(0.0, _slot_flash[index] - delta)

# ==================== ДАННЫЕ СТВОЛА ====================

## Форма ствола в интерфейсе: "cylinder" (револьвер) или "tube" (Winchester).
func _ui_shape() -> String:
	if weapon_controller == null or not is_instance_valid(weapon_controller):
		return ""
	var weapon: Dictionary = Global.get_weapon_definition(weapon_controller.get_active_weapon_id())
	return str(weapon.get("ui_shape", ""))


## Тип боеприпаса активного ствола: по нему читаются обычный и спецпатроны.
func _ammo_type() -> String:
	if weapon_controller == null or not is_instance_valid(weapon_controller):
		return "none"
	var weapon: Dictionary = Global.get_weapon_definition(weapon_controller.get_active_weapon_id())
	return str(weapon.get("ammo_type", "none"))


func _slot_count() -> int:
	return _slots().size()


func _slots() -> Array:
	if weapon_controller == null or not is_instance_valid(weapon_controller):
		return []
	var weapon_state: Dictionary = weapon_controller.get_weapon_state()
	return weapon_state.get("chambers", [])


func _slot_state(slot_index: int) -> String:
	var slots: Array = _slots()
	if slot_index < 0 or slot_index >= slots.size():
		return "empty"
	return str(slots[slot_index])


func _has_live_rounds() -> bool:
	var slots: Array = _slots()
	for slot in slots:
		if Global.is_live_chamber(str(slot)):
			return true
	return false

# ==================== ГЕОМЕТРИЯ ====================

## Масштаб виджета: единый коэффициент для отрисовки и хитбоксов в _gui_input.
func _scale() -> float:
	return clampf(Global.ui_scale, Global.UI_SCALE_MIN, Global.UI_SCALE_MAX)


## Кегль подписи пропорционально масштабу: ниже FONT_SIZE_MIN текст не читается.
func _font_size(base_size: int) -> int:
	return maxi(FONT_SIZE_MIN, int(round(float(base_size) * _scale())))


## Нижняя кромка виджета: от неё вверх строится весь блок.
func _bottom_edge() -> float:
	return size.y - BOTTOM_MARGIN * _scale()


## Высота нижней полосы под корпусом: прогресс вставки и короткая подсказка, px.
func _footer_height() -> float:
	var s: float = _scale()
	return (PROGRESS_GAP + PROGRESS_SIZE.y + HINT_GAP + HINT_PLATE_TOP + HINT_PLATE_BOTTOM) * s


## Половина высоты корпуса: на неё центр виджета поднимается над нижней полосой.
func _body_half_height() -> float:
	var s: float = _scale()
	if _ui_shape() == "cylinder":
		return DRUM_RADIUS * s
	return TUBE_SIZE.y * 0.5 * s


## Половина ширины корпуса: от неё считается свободная нижняя центральная зона.
func _body_half_width() -> float:
	var s: float = _scale()
	if _ui_shape() == "cylinder":
		return DRUM_RADIUS * s
	return TUBE_SIZE.x * 0.5 * s


## Видна ли панель спецпатронов: она расширяет блок влево и требует большего отступа.
func _ammo_panel_visible() -> bool:
	return Global.has_any_special_ammo(_ammo_type())


## Центр виджета: внизу экрана и правее нижне-левой боевой панели CombatHUD.
## s = Global.ui_scale применяется здесь и во всех производных прямоугольниках,
## поэтому отрисовка и хиты мыши совпадают один в один.
func _center() -> Vector2:
	var s: float = _scale()
	var extent: float = _body_half_width()
	if _ammo_panel_visible():
		extent += (PANEL_GAP + PANEL_WIDTH) * s
	var combat_limit: float = (COMBAT_PANEL_WIDTH + COMBAT_PANEL_CLEARANCE) * s
	var clear_x: float = combat_limit + extent + EDGE_CLEARANCE * s
	return Vector2(
		maxf(size.x * 0.56, clear_x),
		_bottom_edge() - _footer_height() - _body_half_height()
	)


## Нижняя грань корпуса: под ней живут полоска прогресса и строка подсказки.
func _body_bottom() -> float:
	return _center().y + _body_half_height()


func _body_left() -> float:
	if _ui_shape() == "cylinder":
		return _center().x - DRUM_RADIUS * _scale()
	return _tube_rect().position.x


## Центр каморы: индекс 0 на 12 часах, дальше по часовой стрелке.
func _chamber_center(index: int, count: int) -> Vector2:
	var angle: float = -PI * 0.5 + float(index) * TAU / float(maxi(1, count))
	return _center() + Vector2(cos(angle), sin(angle)) * CHAMBER_RING_RADIUS * _scale()


func _tube_rect() -> Rect2:
	var scaled_size: Vector2 = TUBE_SIZE * _scale()
	return Rect2(_center() - scaled_size * 0.5, scaled_size)


func _tube_cell_rect(index: int) -> Rect2:
	var s: float = _scale()
	var count: int = maxi(1, _slot_count())
	var frame: Rect2 = _tube_rect()
	var margin: float = TUBE_MARGIN * s
	var gap: float = TUBE_CELL_GAP * s
	var inner_width: float = frame.size.x - margin * 2.0
	var cell_width: float = (inner_width - gap * float(count - 1)) / float(count)
	var top: float = frame.position.y + (TUBE_HEADER_HEIGHT + 4.0) * s
	var cell_height: float = maxf(6.0 * s, frame.end.y - TUBE_CELL_INSET * s - top)
	return Rect2(
		Vector2(frame.position.x + margin + (cell_width + gap) * float(index), top),
		Vector2(cell_width, cell_height)
	)


func _tube_button_rect() -> Rect2:
	var s: float = _scale()
	var frame: Rect2 = _tube_rect()
	var button_size: Vector2 = TUBE_BUTTON_SIZE * s
	return Rect2(
		Vector2(
			frame.end.x - TUBE_MARGIN * s - button_size.x,
			frame.position.y + (TUBE_HEADER_HEIGHT * s - button_size.y) * 0.5
		),
		button_size
	)


## Панель выбора патронов: слева от корпуса, по центру его высоты.
func _ammo_panel_rect() -> Rect2:
	var s: float = _scale()
	var cards: int = Global.AMMO_KINDS.size()
	var padding: float = PANEL_PADDING * s
	var card_height: float = PANEL_CARD_HEIGHT * s
	var panel_height: float = (
		padding * 2.0
		+ PANEL_HEADER_HEIGHT * s
		+ float(cards) * card_height
		+ float(maxi(0, cards - 1)) * PANEL_CARD_GAP * s
	)
	var panel_width: float = PANEL_WIDTH * s
	return Rect2(
		Vector2(
			_body_left() - PANEL_GAP * s - panel_width,
			_center().y - panel_height * 0.5
		),
		Vector2(panel_width, panel_height)
	)


func _ammo_card_rect(index: int) -> Rect2:
	var s: float = _scale()
	var panel: Rect2 = _ammo_panel_rect()
	var padding: float = PANEL_PADDING * s
	var top: float = (
		panel.position.y
		+ padding
		+ PANEL_HEADER_HEIGHT * s
		+ (PANEL_CARD_HEIGHT + PANEL_CARD_GAP) * s * float(index)
	)
	return Rect2(
		Vector2(panel.position.x + padding, top),
		Vector2(panel.size.x - padding * 2.0, PANEL_CARD_HEIGHT * s)
	)


func _ammo_card_at(pos: Vector2) -> int:
	for index in range(Global.AMMO_KINDS.size()):
		if _ammo_card_rect(index).has_point(pos):
			return index
	return -1


func _slot_at(pos: Vector2) -> int:
	var count: int = _slot_count()
	if count <= 0:
		return -1
	var s: float = _scale()
	if _ui_shape() == "cylinder":
		var catch_radius: float = (CHAMBER_RADIUS + CHAMBER_CATCH) * s
		for index in range(count):
			if pos.distance_to(_chamber_center(index, count)) <= catch_radius:
				return index
		return -1
	for index in range(count):
		if _tube_cell_rect(index).has_point(pos):
			return index
	return -1


func _hit_unload_all(pos: Vector2) -> bool:
	if _ui_shape() == "cylinder":
		return pos.distance_to(_center()) <= HUB_RADIUS * _scale()
	return _tube_button_rect().has_point(pos)


func _hit_body(pos: Vector2) -> bool:
	if _ui_shape() == "cylinder":
		return pos.distance_to(_center()) <= (DRUM_RADIUS + DRUM_CATCH) * _scale()
	return _tube_rect().has_point(pos)

# ==================== ОТРИСОВКА ====================

func _draw() -> void:
	if not _is_active():
		return
	var font: Font = get_theme_default_font()
	if _ui_shape() == "cylinder":
		_draw_drum(font)
	else:
		_draw_tube(font)
	if _ammo_panel_visible():
		_draw_ammo_panel(font)
	_draw_progress()
	_draw_hint(font)


## Барабан револьвера: стальной корпус, каморы по кругу и центральная ось-экстрактор.
func _draw_drum(font: Font) -> void:
	var s: float = _scale()
	var center: Vector2 = _center()
	var radius: float = DRUM_RADIUS * s
	draw_circle(center, radius, COLOR_FRAME)
	draw_circle(center, radius - 3.0 * s, COLOR_DRUM_FILL)
	draw_arc(center, radius - 5.0 * s, 0.0, TAU, 48, COLOR_DRUM_RIM, 2.0 * s)

	var count: int = maxi(1, _slot_count())
	for index in range(count):
		var dir: Vector2 = Vector2.from_angle(-PI * 0.5 + float(index) * TAU / float(count))
		# Насечка на внешнем кольце делит барабан на шесть позиций.
		draw_line(
			center + dir * (radius - 9.0 * s),
			center + dir * (radius - 3.0 * s),
			COLOR_DRUM_RIM,
			3.0 * s
		)
	for index in range(count):
		_draw_drum_chamber(font, index, count)
	for index in range(count):
		var dir: Vector2 = Vector2.from_angle(-PI * 0.5 + float(index) * TAU / float(count))
		_draw_centered_text(
			font,
			center + dir * (radius - 13.0 * s),
			str(index + 1),
			FONT_SIZE_TINY,
			COLOR_BRASS_DIM
		)
	_draw_hub(font)
	_draw_next_fire_pointer(font)


## Одна камора: гильза с кольцом типа патрона, капсюль и краткий тег.
func _draw_drum_chamber(font: Font, index: int, count: int) -> void:
	var s: float = _scale()
	var pos: Vector2 = _chamber_center(index, count)
	var chamber_radius: float = CHAMBER_RADIUS * s
	var state: String = _slot_state(index)
	var live: bool = Global.is_live_chamber(state)
	var hovered: bool = _hover_pos.distance_to(pos) <= (CHAMBER_RADIUS + CHAMBER_CATCH) * s

	draw_circle(pos, chamber_radius, COLOR_FRAME)
	draw_circle(pos, chamber_radius - 2.0 * s, COLOR_CHAMBER_HOLE)
	if live:
		var kind: String = _normalized_kind(state)
		draw_circle(pos, chamber_radius - 3.0 * s, _case_color(kind))
		draw_circle(pos, chamber_radius - 7.0 * s, COLOR_CHAMBER_HOLE)
		draw_arc(pos, chamber_radius - 7.0 * s, 0.0, TAU, 20, _bullet_color(kind), 1.5 * s)
		_draw_centered_text(
			font,
			pos,
			str(AMMO_TAGS.get(kind, "")),
			FONT_SIZE_TINY,
			_bullet_color(kind)
		)
	elif state == "spent":
		# Стреляная гильза: тусклая латунь без тега, её вытряхнут при открытии барабана.
		draw_circle(pos, chamber_radius - 4.0 * s, COLOR_SPENT)
	if hovered:
		# Заполненная камора подсвечивается красным («вынуть»), пустая — латунью.
		draw_arc(
			pos,
			chamber_radius + 2.0 * s,
			0.0,
			TAU,
			28,
			COLOR_UNLOAD if live else COLOR_BRASS,
			2.0 * s
		)
	_draw_flash_arc(pos, index, chamber_radius + 4.0 * s)


## Центральная ось-экстрактор: клик по ней высыпает все патроны (подсказка «СБРОС»).
func _draw_hub(font: Font) -> void:
	var s: float = _scale()
	var center: Vector2 = _center()
	var hub_radius: float = HUB_RADIUS * s
	var hovered: bool = _hover_pos.distance_to(center) <= hub_radius
	draw_circle(center, hub_radius, COLOR_FRAME)
	draw_circle(center, hub_radius - 3.0 * s, COLOR_DRUM_RIM)
	draw_circle(center, hub_radius - 7.0 * s, COLOR_DRUM_FILL)
	if not hovered:
		return
	draw_arc(center, hub_radius + 2.0 * s, 0.0, TAU, 28, COLOR_UNLOAD, 2.0 * s)
	_draw_centered_text(font, center, HUB_HINT, FONT_SIZE_TINY, COLOR_UNLOAD)


## Латунный клин у внешнего кольца: камора, которая выстрелит следующей.
func _draw_next_fire_pointer(font: Font) -> void:
	var count: int = _slot_count()
	if count <= 0:
		return
	var next_index: int = -1
	for index in range(count):
		if Global.is_live_chamber(_slot_state(index)):
			next_index = index
			break
	if next_index == -1:
		return
	var s: float = _scale()
	var radius: float = DRUM_RADIUS * s
	var center: Vector2 = _center()
	var dir: Vector2 = (_chamber_center(next_index, count) - center).normalized()
	var side: Vector2 = dir.orthogonal()
	var tip: Vector2 = center + dir * (radius + 2.0 * s)
	var base: Vector2 = center + dir * (radius + 10.0 * s)
	draw_colored_polygon(
		PackedVector2Array([tip, base + side * 5.0 * s, base - side * 5.0 * s]),
		COLOR_BRASS
	)
	var label_pos: Vector2 = center + dir * (radius + 22.0 * s)
	_draw_centered_text(font, label_pos, NEXT_FIRE_TEXT, FONT_SIZE_SMALL, COLOR_BRASS)


## Труба Winchester: срез магазина с ячейками очереди и шапкой «СБРОСИТЬ ВСЕ».
func _draw_tube(font: Font) -> void:
	var s: float = _scale()
	var frame: Rect2 = _tube_rect()
	var margin: float = TUBE_MARGIN * s
	draw_rect(frame, COLOR_FRAME)
	draw_rect(frame.grow(-2.0 * s), COLOR_DRUM_FILL)
	var header_line: float = frame.position.y + TUBE_HEADER_HEIGHT * s
	draw_line(
		Vector2(frame.position.x + margin, header_line),
		Vector2(frame.end.x - margin, header_line),
		COLOR_BRASS_DIM,
		maxf(1.0, 1.0 * s)
	)
	_draw_text(
		font,
		Vector2(frame.position.x + margin, header_line - 5.0 * s),
		TUBE_TITLE,
		FONT_SIZE_SMALL,
		COLOR_TEXT_DIM
	)
	_draw_unload_button(font)
	_draw_tube_next_marker(font)

	var count: int = _slot_count()
	for index in range(count):
		_draw_tube_cell(font, index)


## Указатель очереди: следующий выстрел всегда из левого слота трубы.
func _draw_tube_next_marker(font: Font) -> void:
	var s: float = _scale()
	var frame: Rect2 = _tube_rect()
	var baseline: float = frame.position.y - 4.0 * s
	var tip: Vector2 = Vector2(frame.position.x + 2.0 * s, baseline - 4.0 * s)
	draw_colored_polygon(
		PackedVector2Array([
			tip,
			tip + Vector2(6.0 * s, -4.0 * s),
			tip + Vector2(6.0 * s, 4.0 * s),
		]),
		COLOR_BRASS
	)
	_draw_text(
		font,
		Vector2(frame.position.x + 10.0 * s, baseline),
		TUBE_NEXT_TEXT,
		FONT_SIZE_SMALL,
		COLOR_BRASS
	)


## Кнопка «СБРОСИТЬ ВСЕ» в шапке трубы: возвращает все патроны в резерв.
func _draw_unload_button(font: Font) -> void:
	var s: float = _scale()
	var rect: Rect2 = _tube_button_rect()
	var hovered: bool = rect.has_point(_hover_pos)
	draw_rect(rect, COLOR_FRAME)
	draw_rect(rect.grow(-1.0 * s), COLOR_DRUM_RIM if hovered else COLOR_CARD_SELECTED)
	draw_rect(rect, COLOR_UNLOAD if hovered else COLOR_BRASS_DIM, false, maxf(1.0, 1.0 * s))
	_draw_centered_text(
		font,
		rect.get_center(),
		TUBE_UNLOAD_TEXT,
		FONT_SIZE_TINY,
		COLOR_UNLOAD if hovered else COLOR_TEXT
	)


## Одна ячейка очереди: патрон лежит носом влево, цифра сверху, тег снизу.
func _draw_tube_cell(font: Font, index: int) -> void:
	var s: float = _scale()
	var cell: Rect2 = _tube_cell_rect(index)
	var state: String = _slot_state(index)
	var live: bool = Global.is_live_chamber(state)
	var hovered: bool = cell.has_point(_hover_pos)

	draw_rect(cell, COLOR_FRAME)
	var inner: Rect2 = cell.grow(-2.0 * s)
	draw_rect(inner, COLOR_CELL_FILL)
	var bullet_size: Vector2 = Vector2(6.0 * s, 12.0 * s)
	if live:
		var kind: String = _normalized_kind(state)
		var bullet_rect: Rect2 = Rect2(
			Vector2(inner.position.x + 3.0 * s, inner.get_center().y - bullet_size.y * 0.5),
			bullet_size
		)
		var case_rect: Rect2 = Rect2(
			Vector2(bullet_rect.end.x, bullet_rect.position.y),
			Vector2(maxf(0.0, inner.size.x - 14.0 * s), bullet_size.y)
		)
		draw_rect(case_rect, _case_color(kind))
		draw_rect(bullet_rect, _bullet_color(kind))
		# Капсюль в хвосте гильзы: патрон читается как настоящий, а не как полоска.
		draw_circle(
			Vector2(case_rect.end.x - 3.0 * s, case_rect.get_center().y),
			maxf(1.5, 2.0 * s),
			COLOR_CHAMBER_HOLE
		)
		_draw_centered_text(
			font,
			Vector2(inner.get_center().x, inner.end.y - 6.0 * s),
			str(AMMO_TAGS.get(kind, "")),
			FONT_SIZE_TINY,
			_bullet_color(kind)
		)
	elif state == "spent":
		draw_rect(inner.grow(-3.0 * s), COLOR_SPENT)
	_draw_centered_text(
		font,
		Vector2(inner.get_center().x, inner.position.y + 6.0 * s),
		str(index + 1),
		FONT_SIZE_TINY,
		COLOR_BRASS_DIM
	)
	if hovered:
		draw_rect(cell, COLOR_UNLOAD if live else COLOR_BRASS, false, 2.0 * s)
	_draw_flash_border(inner, index)


## Панель выбора типа патрона: три карточки с остатком и латунной рамкой выбора.
func _draw_ammo_panel(font: Font) -> void:
	var s: float = _scale()
	var panel: Rect2 = _ammo_panel_rect()
	draw_rect(panel, COLOR_FRAME)
	draw_rect(panel.grow(-2.0 * s), COLOR_CELL_FILL)
	_draw_text(
		font,
		Vector2(
			panel.position.x + PANEL_PADDING * s,
			panel.position.y + (PANEL_PADDING + PANEL_HEADER_HEIGHT) * s - 2.0 * s
		),
		PANEL_TITLE,
		FONT_SIZE_TINY,
		COLOR_TEXT_DIM
	)
	var ammo_type: String = _ammo_type()
	var selected: String = weapon_controller.get_selected_ammo_kind()
	for index in range(Global.AMMO_KINDS.size()):
		var kind: String = Global.AMMO_KINDS[index]
		_draw_ammo_card(
			font,
			index,
			kind,
			Global.get_ammo_count(ammo_type, kind),
			kind == selected
		)


## Карточка типа патрона: миниатюра, подпись и остаток «xN» в одну компактную строку.
func _draw_ammo_card(
	font: Font,
	index: int,
	kind: String,
	count: int,
	is_selected: bool
) -> void:
	var s: float = _scale()
	var card: Rect2 = _ammo_card_rect(index)
	var empty: bool = count <= 0
	var alpha: float = 0.45 if empty else 1.0
	draw_rect(card, COLOR_FRAME)
	draw_rect(card.grow(-1.0 * s), COLOR_CARD_SELECTED if is_selected else COLOR_DRUM_FILL)
	draw_rect(
		card,
		COLOR_BRASS if is_selected else COLOR_DRUM_RIM,
		false,
		2.0 * s if is_selected else maxf(1.0, 1.0 * s)
	)

	# Миниатюра патрона: гильза и пуля тех же цветов, что в каморах и трубе.
	var case_rect: Rect2 = Rect2(
		Vector2(card.position.x + 5.0 * s, card.position.y + 3.0 * s),
		Vector2(9.0 * s, 12.0 * s)
	)
	draw_rect(case_rect, _with_alpha(_case_color(kind), alpha))
	draw_rect(
		Rect2(
			Vector2(case_rect.position.x - 3.0 * s, case_rect.position.y + 3.0 * s),
			Vector2(4.0 * s, 6.0 * s)
		),
		_with_alpha(_bullet_color(kind), alpha)
	)
	# Подпись и остаток сидят на одной линии по центру карточки: карточка низкая.
	var baseline_y: float = card.get_center().y + float(_font_size(FONT_SIZE_TINY)) * 0.34
	_draw_text(
		font,
		Vector2(card.position.x + 18.0 * s, baseline_y),
		str(AMMO_LABELS.get(kind, kind)),
		FONT_SIZE_TINY,
		_with_alpha(COLOR_TEXT, alpha)
	)
	var count_text: String = "x%d" % count
	var count_width: float = font.get_string_size(
		count_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		_font_size(FONT_SIZE_TINY)
	).x
	_draw_text(
		font,
		Vector2(card.end.x - 5.0 * s - count_width, baseline_y),
		count_text,
		FONT_SIZE_TINY,
		_with_alpha(COLOR_BRASS if not empty else COLOR_TEXT_DIM, alpha)
	)


## Тонкая полоска прогресса вставки/выемки: видно, когда патрон сядет на место.
func _draw_progress() -> void:
	if weapon_controller == null or not is_instance_valid(weapon_controller):
		return
	var progress: float = weapon_controller.get_insert_progress()
	if progress <= 0.0:
		return
	var s: float = _scale()
	var bar_size: Vector2 = PROGRESS_SIZE * s
	var top: float = _body_bottom() + PROGRESS_GAP * s
	var rect: Rect2 = Rect2(Vector2(_center().x - bar_size.x * 0.5, top), bar_size)
	draw_rect(rect, COLOR_FRAME)
	draw_rect(rect.grow(-1.0 * s), COLOR_CHAMBER_HOLE)
	var filled: float = (bar_size.x - 2.0 * s) * clampf(progress, 0.0, 1.0)
	if filled <= 0.0:
		return
	draw_rect(
		Rect2(rect.position + Vector2.ONE * s, Vector2(filled, bar_size.y - 2.0 * s)),
		COLOR_BRASS
	)


## Короткая строка подсказки под виджетом: её нижняя кромка прижата к краю экрана.
func _draw_hint(font: Font) -> void:
	var s: float = _scale()
	var font_size: int = _font_size(FONT_SIZE_HINT)
	var baseline: float = size.y - (BOTTOM_MARGIN + HINT_PLATE_BOTTOM) * s
	var text_size: Vector2 = font.get_string_size(
		HINT_TEXT,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size
	)
	var left: float = _center().x - text_size.x * 0.5
	# Тёмная подложка под строкой: бой за спиной не должен съедать читаемость подсказки.
	draw_rect(
		Rect2(
			Vector2(left - HINT_PLATE_PADDING * s, baseline - HINT_PLATE_TOP * s),
			Vector2(
				text_size.x + HINT_PLATE_PADDING * 2.0 * s,
				(HINT_PLATE_TOP + HINT_PLATE_BOTTOM) * s
			)
		),
		COLOR_HINT_PLATE
	)
	draw_string(
		font,
		Vector2(left, baseline),
		HINT_TEXT,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		COLOR_TEXT
	)

# ==================== ТЕКСТ ====================

## Текст с левым краем на baseline: шапки трубы и панели.
func _draw_text(font: Font, baseline: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size(font_size), color)


## Текст по центру точки: цифры слотов, теги патронов и подписи кнопок.
func _draw_centered_text(
	font: Font,
	center_pos: Vector2,
	text: String,
	font_size: int,
	color: Color
) -> void:
	var scaled_size: int = _font_size(font_size)
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, scaled_size)
	# Асцент шрифта примерно 0.36 кегля: так подпись садится по центру точки, не по baseline.
	var baseline: Vector2 = Vector2(
		center_pos.x - text_size.x * 0.5,
		center_pos.y + float(scaled_size) * 0.36
	)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, scaled_size, color)

# ==================== ВСПЫШКИ И ЦВЕТА ====================

func _draw_flash_arc(pos: Vector2, index: int, radius: float) -> void:
	if index < 0 or index >= _slot_flash.size():
		return
	var left: float = _slot_flash[index]
	if left <= 0.0:
		return
	var alpha: float = clampf(left / FLASH_TIME, 0.0, 1.0) * 0.85
	draw_arc(
		pos,
		radius,
		0.0,
		TAU,
		28,
		Color(COLOR_FLASH.r, COLOR_FLASH.g, COLOR_FLASH.b, alpha),
		2.0 * _scale()
	)


func _draw_flash_border(rect: Rect2, index: int) -> void:
	if index < 0 or index >= _slot_flash.size():
		return
	var left: float = _slot_flash[index]
	if left <= 0.0:
		return
	var alpha: float = clampf(left / FLASH_TIME, 0.0, 1.0) * 0.9
	draw_rect(
		rect,
		Color(COLOR_FLASH.r, COLOR_FLASH.g, COLOR_FLASH.b, alpha),
		false,
		2.0 * _scale()
	)


## Старые патроны из сейва помечены "live": в интерфейсе это обычный тип.
func _normalized_kind(value: String) -> String:
	if value == "live":
		return Global.AMMO_KIND_STANDARD
	return value


func _case_color(kind: String) -> Color:
	if kind == Global.AMMO_KIND_AP:
		return COLOR_CASE_AP
	if kind == Global.AMMO_KIND_INCENDIARY:
		return COLOR_CASE_INCENDIARY
	return COLOR_CASE_STANDARD


func _bullet_color(kind: String) -> Color:
	if kind == Global.AMMO_KIND_AP:
		return COLOR_BULLET_AP
	if kind == Global.AMMO_KIND_INCENDIARY:
		return COLOR_BULLET_INCENDIARY
	return COLOR_BULLET_STANDARD


## Приглушение карточки с нулевым остатком: цвет остаётся узнаваемым.
func _with_alpha(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * alpha)
