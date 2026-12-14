class_name BeerPourMinigame
extends Control
## BeerPourMinigame — мини-игра налива пива с физикой пены и инерцией крана.
## Три диаметра посуды наполняются с разной скоростью, но пена оседает по одному
## закону; отпущенный кран ещё немного доливает по инерции. Вся графика — процедурная
## в _draw(), палитра задана литералами Color(r, g, b, a): Global.PAL грузится в рантайме.

# ==================== СИГНАЛЫ ====================
## Итог налива: 2 — идеально, 1 — хорошо, 0 — промах или перелив.
signal finished(quality: int)

# ==================== КОНСТАНТЫ ====================
## Три диаметра посуды: высота одинаковая, отличаются ширина и площадь сечения.
## Больший area_factor — медленнее наполнение: 0.65 наливается ~1.54x, 1.45 — ~0.69x.
const GLASS_PRESETS: Array[Dictionary] = [
	{
		"id": "narrow",
		"name": "Узкий стакан",
		"width": 76.0,
		"height": 200.0,
		"area_factor": 0.65,
	},
	{
		"id": "medium",
		"name": "Средняя кружка",
		"width": 114.0,
		"height": 200.0,
		"area_factor": 1.00,
	},
	{
		"id": "wide",
		"name": "Широкая кружка",
		"width": 156.0,
		"height": 200.0,
		"area_factor": 1.45,
	},
]
## Пресет по умолчанию: до первого заказа в виджете стоит средняя кружка.
const PRESET_DEFAULT_INDEX: int = 1
## Наполнение: базовая скорость, доли жидкости и пены в прибавке высоты.
const BASE_POUR_RATE: float = 0.42
const LIQUID_SHARE: float = 0.52
const FOAM_SHARE: float = 0.85
## Оседание пены: единая скорость для всех трёх диаметров и доля жидкости из осевшей пены.
const FOAM_SETTLE_RATE: float = 0.11
const FOAM_TO_LIQUID_RATIO: float = 0.32
## Инерция струи: разгон открытого крана и спад после отпускания (~0.35 сек долива).
const STREAM_FLOW_UP: float = 7.5
const STREAM_FLOW_DOWN: float = 2.8
const FLOW_EPSILON: float = 0.001
## Целевая линия жидкости и допуски оценки.
const TARGET_LINE: float = 0.78
const PERFECT_ERR: float = 0.055
const PERFECT_FOAM: float = 0.14
const GOOD_ERR: float = 0.13
const GOOD_FOAM: float = 0.22
const MIN_SERVE_LEVEL: float = 0.05
## Качество налива: 2 — идеально, 1 — хорошо, 0 — промах или перелив.
const QUALITY_PERFECT: int = 2
const QUALITY_GOOD: int = 1
const QUALITY_MISS: int = 0
## Длительность короткого фидбека до сигнала finished, сек.
const SERVE_RESOLVE_TIME: float = 0.50
const OVERFLOW_RESOLVE_TIME: float = 0.65
## Подписи результата и живая подсказка под заголовком.
const STATUS_PERFECT: String = "ИДЕАЛЬНЫЙ НАЛИВ!"
const STATUS_GOOD: String = "ХОРОШО НАЛИТО"
const STATUS_MISS: String = "НЕДОЛИВ / МНОГО ПЕНЫ"
const STATUS_OVERFLOW: String = "ПЕРЕЛИВ! (ПРОМАХ)"
const HINT_TEXT: String = "Держи [ЛКМ / Пробел] для налива • Дай пене осесть до пунктира"
const TITLE_FORMAT: String = "Посуда: %s"
## Габариты виджета: стакан высотой 200 px, полка и кран занимают остальное.
const WIDGET_MIN_SIZE: Vector2 = Vector2(420.0, 290.0)
const SHELF_HEIGHT: float = 18.0
const SHELF_GAP: float = 4.0
const WALL_THICKNESS: float = 7.0
const BASE_THICKNESS: float = 12.0
const GLASS_OUTLINE_WIDTH: float = 2.0
const GLASS_HANDLE_MIN_WIDTH: float = 100.0
const GLASS_HANDLE_RADIUS: float = 17.0
const GLASS_HANDLE_WIDTH: float = 5.0
## Пунктир цели: длина штриха, просвет и внешние риски зоны «Идеально», px.
const TARGET_DASH: float = 9.0
const TARGET_GAP: float = 6.0
const TARGET_TICK: float = 5.0
## Струя: ширина на минимуме и максимуме потока, px.
const STREAM_MIN_WIDTH: float = 2.0
const STREAM_MAX_WIDTH: float = 7.0
## Пена: шаг пузырьковой кромки и радиус пузыря, px.
const FOAM_BUMP_PERIOD: float = 7.0
const FOAM_BUMP_RADIUS: float = 4.5
const LIQUID_BANDS: int = 6
const BUBBLE_COUNT: int = 7
const SPLASH_COUNT: int = 5
const DRIP_COUNT: int = 5
## Кран: труба подачи, корпус, носик и рычаг, px и радианы.
const TAP_PIPE_SIZE: Vector2 = Vector2(84.0, 7.0)
const TAP_BODY_SIZE: Vector2 = Vector2(14.0, 22.0)
const TAP_NOZZLE_SIZE: Vector2 = Vector2(8.0, 4.0)
const TAP_LEVER_LENGTH: float = 18.0
const TAP_LEVER_WIDTH: float = 4.0
const TAP_LEVER_CLOSED_ANGLE: float = -0.65
const TAP_LEVER_OPEN_ANGLE: float = 0.20
## Перелив: шапка пены над кромкой и пределы длины потёков, px.
const OVERFLOW_CAP_HEIGHT: float = 10.0
const OVERFLOW_DRIP_MIN: float = 8.0
const OVERFLOW_DRIP_MAX: float = 26.0
## Кегли и базовые линии текста сверху виджета.
const FONT_SIZE_TITLE: int = 14
const FONT_SIZE_HINT: int = 11
const TITLE_BASELINE: float = 14.0
const STATUS_BASELINE: float = 28.0
## Цвета литералами: палитра Global грузится в рантайме и в const не входит.
const COLOR_BACKGROUND: Color = Color(0.0784314, 0.0588235, 0.0470588, 0.96)
const COLOR_SHELF: Color = Color(0.3529412, 0.2352941, 0.1254902, 1.0)
const COLOR_SHELF_LIGHT: Color = Color(0.5607843, 0.3882353, 0.2431373, 1.0)
const COLOR_SHELF_DARK: Color = Color(0.1490196, 0.0901961, 0.0509804, 1.0)
const COLOR_BRASS: Color = Color(0.8392157, 0.6823529, 0.3215686, 1.0)
const COLOR_BRASS_LIGHT: Color = Color(0.9490196, 0.8549020, 0.5686275, 1.0)
const COLOR_BRASS_DARK: Color = Color(0.4627451, 0.3372549, 0.1137255, 1.0)
const COLOR_OUTLINE: Color = Color(0.0784314, 0.0588235, 0.0470588, 1.0)
const COLOR_GLASS_TINT: Color = Color(0.72, 0.83, 0.85, 0.22)
const COLOR_GLASS_CAVITY: Color = Color(0.72, 0.83, 0.85, 0.08)
const COLOR_GLASS_RIM: Color = Color(0.72, 0.83, 0.85, 0.55)
const COLOR_GLASS_WALL: Color = Color(0.72, 0.83, 0.85, 0.35)
const COLOR_GLASS_HIGHLIGHT: Color = Color(1.0, 1.0, 1.0, 0.16)
const COLOR_GLASS_HIGHLIGHT_CORE: Color = Color(1.0, 1.0, 1.0, 0.28)
const COLOR_BEER_TOP: Color = Color(0.9725490, 0.7882353, 0.3176471, 0.96)
const COLOR_BEER_BOTTOM: Color = Color(0.6509804, 0.3960784, 0.0784314, 0.96)
const COLOR_BEER_BUBBLE: Color = Color(0.9882353, 0.8980392, 0.6078431, 0.55)
const COLOR_STREAM: Color = Color(0.9607843, 0.7215686, 0.2235294, 0.92)
const COLOR_STREAM_CORE: Color = Color(0.9960784, 0.8823529, 0.5058824, 0.85)
const COLOR_STREAM_SPLASH: Color = Color(0.9960784, 0.9215686, 0.6705882, 0.8)
const COLOR_FOAM: Color = Color(0.9803922, 0.9450980, 0.8274510, 1.0)
const COLOR_FOAM_SHADE: Color = Color(0.8705882, 0.8078431, 0.6509804, 1.0)
const COLOR_FOAM_RIM: Color = Color(0.9176471, 0.8745098, 0.7529412, 1.0)
const COLOR_TARGET: Color = Color(0.9490196, 0.8549020, 0.5686275, 0.95)
const COLOR_TEXT: Color = Color(0.7294118, 0.7137255, 0.6745098, 1.0)
const COLOR_TEXT_DIM: Color = Color(0.5450980, 0.5333333, 0.5019608, 1.0)
const COLOR_PERFECT: Color = Color(0.5568627, 0.6313725, 0.3921569, 1.0)
const COLOR_GOOD: Color = Color(0.8392157, 0.6823529, 0.3215686, 1.0)
const COLOR_MISS: Color = Color(0.7882353, 0.1411765, 0.1098039, 1.0)

# ==================== СОСТОЯНИЕ ====================
## Выбранный на заказ пресет посуды: словарь из GLASS_PRESETS.
var _preset: Dictionary = {}
## Высота пива нормирована: 0.0 — пусто, 1.0 — кромка.
var _liquid_level: float = 0.0
## Высота пены над жидкостью в тех же единицах.
var _foam_height: float = 0.0
## Текущий поток крана 0.0..1.0: разгон и спад дают инерцию долива.
var _stream_flow: float = 0.0
## Кран открыт: зажата ЛКМ по стакану или Пробел.
var _tap_open: bool = false
## ЛКМ зажата внутри виджета: страховка от «залипшего» крана.
var _mouse_holding: bool = false
## Перелив уже случился: заказ закрыт промахом, кран заблокирован.
var _overflowed: bool = false
## Идёт фидбек: кран заблокирован, тикает только таймер до finished.
var _resolving: bool = false
## Зафиксированное качество налива для сигнала finished.
var _result_quality: int = QUALITY_MISS
## Остаток фидбека до сигнала finished, сек.
var _resolve_timer: float = 0.0
## Текст статуса на время фидбека: пусто — сверху живёт подсказка.
var _status_text: String = ""
## Внутренние часы анимации: пузырьки, кромка пены, рычаг и потёки.
var _time: float = 0.0


func _init() -> void:
	custom_minimum_size = WIDGET_MIN_SIZE
	focus_mode = Control.FOCUS_NONE
	# Виджет сам ловит ЛКМ по стакану: клик уходит в кран, а не в сцену.
	mouse_filter = Control.MOUSE_FILTER_STOP
	_preset = GLASS_PRESETS[PRESET_DEFAULT_INDEX]


func _process(delta: float) -> void:
	_time += delta
	# Фидбек: кран уже заблокирован, тикает только таймер до сигнала finished.
	if _resolving:
		_resolve_timer -= delta
		if _resolve_timer <= 0.0:
			_finish_resolve()
			return
		queue_redraw()
		return
	_tap_open = _is_tap_held()
	_update_stream(delta)
	_update_fill(delta)
	_update_settle(delta)
	_check_overflow()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	# Зажатие внутри стакана открывает кран, отпускание — закрывает.
	_mouse_holding = button.pressed
	accept_event()

# ==================== ПУБЛИЧНЫЙ API ====================

## Новый заказ: физика сброшена, посуда выбрана случайно, процесс включён.
func start_order() -> void:
	_reset_physics()
	_preset = GLASS_PRESETS[randi() % GLASS_PRESETS.size()]
	_time = 0.0
	set_process(true)
	queue_redraw()


## Отмена по [Esc]: процесс стоит, стакан пуст — недолив не остаётся висеть.
func stop_and_reset() -> void:
	set_process(false)
	_reset_physics()
	queue_redraw()


## Подача стакана: оценка фиксируется, короткий фидбек и сигнал finished.
func try_serve() -> void:
	if not can_serve():
		return
	var err: float = absf(_liquid_level - TARGET_LINE)
	if err <= PERFECT_ERR and _foam_height <= PERFECT_FOAM:
		_result_quality = QUALITY_PERFECT
		_status_text = STATUS_PERFECT
	elif err <= GOOD_ERR and _foam_height <= GOOD_FOAM:
		_result_quality = QUALITY_GOOD
		_status_text = STATUS_GOOD
	else:
		_result_quality = QUALITY_MISS
		_status_text = STATUS_MISS
	# Стакан подан — кран сразу закрыт: струя не замирает в воздухе на время фидбека.
	_tap_open = false
	_stream_flow = 0.0
	_resolving = true
	_resolve_timer = SERVE_RESOLVE_TIME
	set_process(true)
	queue_redraw()


## Можно ли подать: в стакане что-то есть и оценка уже не идёт.
func can_serve() -> bool:
	return not _resolving and (_liquid_level + _foam_height) > MIN_SERVE_LEVEL

# ==================== ФИЗИКА НАЛИВА ====================

## Фидбек закончился: процесс гаснет, итог уходит в заказ гостя.
func _finish_resolve() -> void:
	_resolving = false
	set_process(false)
	finished.emit(_result_quality)


## Кран открыт, пока зажата ЛКМ по стакану или Пробел.
func _is_tap_held() -> bool:
	# Страховка: отпускание ЛКМ вне виджета не должно оставить кран открытым.
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_mouse_holding = false
	if _mouse_holding:
		return true
	return Input.is_physical_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_SPACE)


## Инерция струи: кран открывается быстро, а закрывается с доливом ~0.35 сек.
func _update_stream(delta: float) -> void:
	if _tap_open:
		_stream_flow = move_toward(_stream_flow, 1.0, delta * STREAM_FLOW_UP)
		return
	_stream_flow = move_toward(_stream_flow, 0.0, delta * STREAM_FLOW_DOWN)


## Наполнение: узкая посуда набирается быстрее, широкая — медленнее.
func _update_fill(delta: float) -> void:
	if _stream_flow <= FLOW_EPSILON:
		return
	var area_factor: float = maxf(float(_preset.get("area_factor", 1.0)), 0.01)
	var dh: float = (BASE_POUR_RATE * _stream_flow / area_factor) * delta
	_liquid_level += dh * LIQUID_SHARE
	_foam_height += dh * FOAM_SHARE


## Оседание пены: одинаковый закон для всех трёх диаметров, не зависит от area_factor.
func _update_settle(delta: float) -> void:
	if _foam_height <= 0.0:
		return
	var settled: float = minf(_foam_height, FOAM_SETTLE_RATE * delta)
	_foam_height -= settled
	_liquid_level += settled * FOAM_TO_LIQUID_RATIO


## Перелив: пена и пиво дошли до кромки — заказ сразу закрывается промахом.
func _check_overflow() -> void:
	if _overflowed or _resolving:
		return
	if _liquid_level + _foam_height < 1.0:
		return
	_overflowed = true
	_resolving = true
	_result_quality = QUALITY_MISS
	_resolve_timer = OVERFLOW_RESOLVE_TIME
	_status_text = STATUS_OVERFLOW
	# Кран закрывается сам: пена уже лезет через край, дальше только фидбек.
	_tap_open = false
	_stream_flow = 0.0


## Полный сброс физики: пустой стакан, закрытый кран, нет фидбека.
func _reset_physics() -> void:
	_liquid_level = 0.0
	_foam_height = 0.0
	_stream_flow = 0.0
	_tap_open = false
	_mouse_holding = false
	_overflowed = false
	_resolving = false
	_result_quality = QUALITY_MISS
	_resolve_timer = 0.0
	_status_text = ""

# ==================== ГЕОМЕТРИЯ ====================

## Число из пресета посуды: словарь хранит Variant, наружу отдаём float.
func _preset_float(key: String, fallback: float) -> float:
	return float(_preset.get(key, fallback))


func _glass_width() -> float:
	return maxf(_preset_float("width", 114.0), 40.0)


func _glass_height() -> float:
	return maxf(_preset_float("height", 200.0), 60.0)


## Стакан стоит на полке: низ привязан к нижней кромке виджета.
func _glass_rect() -> Rect2:
	var glass_w: float = _glass_width()
	var glass_h: float = _glass_height()
	var bottom: float = size.y - SHELF_HEIGHT - SHELF_GAP
	var left: float = (size.x - glass_w) * 0.5
	return Rect2(Vector2(left, bottom - glass_h), Vector2(glass_w, glass_h))


## Внутренняя полость: толстые стенки по бокам, массивное дно и кромка сверху.
func _inner_rect(glass: Rect2) -> Rect2:
	return Rect2(
		glass.position + Vector2(WALL_THICKNESS, WALL_THICKNESS),
		Vector2(glass.size.x - WALL_THICKNESS * 2.0, glass.size.y - WALL_THICKNESS - BASE_THICKNESS)
	)


## Верх видимой колонки пива и пены: туда бьёт струя.
func _surface_y(inner: Rect2) -> float:
	var fill: float = clampf(_liquid_level + _foam_height, 0.0, 1.0)
	return inner.end.y - inner.size.y * fill


## Носик крана: из него бьёт струя, он висит ровно над центром стакана.
func _tap_nozzle_rect(glass: Rect2) -> Rect2:
	var center_x: float = glass.position.x + glass.size.x * 0.5
	return Rect2(
		Vector2(center_x - TAP_NOZZLE_SIZE.x * 0.5, glass.position.y - TAP_NOZZLE_SIZE.y - 1.0),
		TAP_NOZZLE_SIZE
	)


## Корпус крана: латунный цилиндр над носиком.
func _tap_body_rect(glass: Rect2) -> Rect2:
	var nozzle: Rect2 = _tap_nozzle_rect(glass)
	var center_x: float = glass.position.x + glass.size.x * 0.5
	return Rect2(
		Vector2(center_x - TAP_BODY_SIZE.x * 0.5, nozzle.position.y - TAP_BODY_SIZE.y),
		TAP_BODY_SIZE
	)


## Труба подачи: горизонтальная латунная штанга над корпусом крана.
func _tap_pipe_rect(glass: Rect2) -> Rect2:
	var body: Rect2 = _tap_body_rect(glass)
	var center_x: float = glass.position.x + glass.size.x * 0.5
	return Rect2(
		Vector2(center_x - TAP_PIPE_SIZE.x * 0.5, body.position.y - TAP_PIPE_SIZE.y + 1.0),
		TAP_PIPE_SIZE
	)


## Ось рычага: он отклоняется вниз, когда кран открыт.
func _tap_lever_pivot(glass: Rect2) -> Vector2:
	var body: Rect2 = _tap_body_rect(glass)
	return Vector2(body.get_center().x, body.position.y + body.size.y * 0.45)

# ==================== ОТРИСОВКА ====================

func _draw() -> void:
	var glass: Rect2 = _glass_rect()
	var inner: Rect2 = _inner_rect(glass)
	_draw_backdrop(glass)
	_draw_tap(glass)
	_draw_stream(glass, inner)
	_draw_glass_body(glass, inner)
	_draw_target_line(glass, inner)
	_draw_glass_walls(glass, inner)
	_draw_overflow(glass)
	_draw_texts()


## Фон: тёмная барная доска, деревянная полка снизу и тень под посудой.
func _draw_backdrop(glass: Rect2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_BACKGROUND)
	var shelf: Rect2 = Rect2(Vector2(0.0, size.y - SHELF_HEIGHT), Vector2(size.x, SHELF_HEIGHT))
	draw_rect(shelf, COLOR_SHELF)
	draw_rect(Rect2(shelf.position, Vector2(shelf.size.x, 2.0)), COLOR_SHELF_LIGHT)
	draw_rect(
		Rect2(shelf.position + Vector2(0.0, shelf.size.y - 3.0), Vector2(shelf.size.x, 3.0)),
		COLOR_SHELF_DARK
	)
	# Вертикальные стыки досок: фон читается как барная полка, а не как плашка.
	var seam_step: float = maxf(size.x / 4.0, 60.0)
	var seam_x: float = seam_step
	while seam_x < size.x:
		draw_line(
			Vector2(seam_x, shelf.position.y + 2.0),
			Vector2(seam_x, shelf.end.y - 3.0),
			COLOR_SHELF_DARK,
			1.0
		)
		seam_x += seam_step
	# Латунный прут перед полкой: тёплая линия под стаканом.
	draw_line(
		Vector2(0.0, shelf.position.y - 2.0),
		Vector2(size.x, shelf.position.y - 2.0),
		COLOR_BRASS_DARK,
		2.0
	)
	# Контактная тень под стаканом: посуда стоит на полке, а не парит над ней.
	draw_set_transform(Vector2(glass.get_center().x, shelf.position.y), 0.0, Vector2(1.0, 0.26))
	draw_circle(Vector2.ZERO, glass.size.x * 0.52, Color(0.0, 0.0, 0.0, 0.34))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Латунный кран: труба, корпус, носик и рычаг, который идёт вниз при наливе.
func _draw_tap(glass: Rect2) -> void:
	var pipe: Rect2 = _tap_pipe_rect(glass)
	var body: Rect2 = _tap_body_rect(glass)
	var nozzle: Rect2 = _tap_nozzle_rect(glass)
	draw_rect(pipe.grow(1.5), COLOR_OUTLINE)
	draw_rect(body.grow(1.5), COLOR_OUTLINE)
	draw_rect(nozzle.grow(1.0), COLOR_OUTLINE)
	draw_rect(pipe, COLOR_BRASS_DARK)
	draw_rect(
		Rect2(pipe.position + Vector2(1.0, 1.0), Vector2(pipe.size.x - 2.0, 3.0)),
		COLOR_BRASS
	)
	draw_rect(body, COLOR_BRASS_DARK)
	draw_rect(
		Rect2(body.position + Vector2(2.0, 1.0), Vector2(4.0, body.size.y - 2.0)),
		COLOR_BRASS
	)
	draw_rect(nozzle, COLOR_BRASS_DARK)
	draw_rect(
		Rect2(nozzle.position + Vector2(1.0, 0.0), Vector2(2.0, nozzle.size.y)),
		COLOR_BRASS_LIGHT
	)
	# Болты фланца на трубе подачи: мелкая латунная фурнитура.
	draw_circle(pipe.position + Vector2(8.0, pipe.size.y * 0.5), 2.0, COLOR_BRASS_LIGHT)
	draw_circle(
		Vector2(pipe.end.x - 8.0, pipe.position.y + pipe.size.y * 0.5),
		2.0,
		COLOR_BRASS_LIGHT
	)
	# Рычаг: чем сильнее поток, тем ниже он отклонён — открытый кран виден сразу.
	var pivot: Vector2 = _tap_lever_pivot(glass)
	var angle: float = lerpf(TAP_LEVER_CLOSED_ANGLE, TAP_LEVER_OPEN_ANGLE, clampf(_stream_flow, 0.0, 1.0))
	var tip: Vector2 = pivot + Vector2.RIGHT.rotated(angle) * TAP_LEVER_LENGTH
	draw_line(pivot, tip, COLOR_OUTLINE, TAP_LEVER_WIDTH + 2.0)
	draw_line(pivot, tip, COLOR_BRASS, TAP_LEVER_WIDTH)
	draw_circle(tip, TAP_LEVER_WIDTH * 0.9 + 1.0, COLOR_OUTLINE)
	draw_circle(tip, TAP_LEVER_WIDTH * 0.9, COLOR_BRASS_LIGHT)


## Струя пива: янтарный столб от носика до поверхности и брызги в точке удара.
func _draw_stream(glass: Rect2, inner: Rect2) -> void:
	if _stream_flow <= 0.01:
		return
	var nozzle: Rect2 = _tap_nozzle_rect(glass)
	var start: Vector2 = Vector2(nozzle.get_center().x, nozzle.end.y)
	var end: Vector2 = Vector2(start.x, maxf(_surface_y(inner), glass.position.y + 2.0))
	if end.y <= start.y + 1.0:
		return
	var width: float = lerpf(STREAM_MIN_WIDTH, STREAM_MAX_WIDTH, clampf(_stream_flow, 0.0, 1.0))
	draw_rect(
		Rect2(Vector2(start.x - width * 0.5, start.y), Vector2(width, end.y - start.y)),
		COLOR_STREAM
	)
	draw_rect(
		Rect2(
			Vector2(start.x - maxf(width * 0.16, 0.5), start.y),
			Vector2(maxf(width * 0.32, 1.0), end.y - start.y)
		),
		COLOR_STREAM_CORE
	)
	# Брызги: короткие искры врозь от точки удара, живут в своём такте.
	for i in range(SPLASH_COUNT):
		var phase: float = fposmod(_time * 6.0 + float(i) * 0.37, 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var offset: Vector2 = Vector2(side * (2.0 + phase * 8.0), -phase * 7.0)
		draw_circle(end + offset, maxf(1.6 - phase * 1.2, 0.6), COLOR_STREAM_SPLASH)


## Прозрачный стакан: тонировка, полость, золотое пиво и плотная пена.
func _draw_glass_body(glass: Rect2, inner: Rect2) -> void:
	draw_rect(glass, COLOR_GLASS_TINT)
	draw_rect(inner, COLOR_GLASS_CAVITY)
	_draw_beer(inner)
	_draw_foam(inner)


## Золотое пиво: тёплый янтарный градиент снизу вверх и редкие пузырьки.
func _draw_beer(inner: Rect2) -> void:
	var level: float = clampf(_liquid_level, 0.0, 1.0)
	if level <= 0.001:
		return
	var top_y: float = inner.end.y - inner.size.y * level
	var height: float = inner.end.y - top_y
	for i in range(LIQUID_BANDS):
		var t0: float = float(i) / float(LIQUID_BANDS)
		var t1: float = float(i + 1) / float(LIQUID_BANDS)
		var band: Rect2 = Rect2(
			Vector2(inner.position.x, top_y + height * t0),
			Vector2(inner.size.x, height * (t1 - t0) + 0.5)
		)
		draw_rect(band, COLOR_BEER_TOP.lerp(COLOR_BEER_BOTTOM, (t0 + t1) * 0.5))
	# Пузырьки поднимаются к поверхности: пиво живёт, а не лежит заливкой.
	for i in range(BUBBLE_COUNT):
		var phase: float = fposmod(_time * (0.16 + float(i) * 0.02) + float(i) * 0.19, 1.0)
		var bubble_y: float = inner.end.y - height * phase
		if bubble_y < top_y + 2.0:
			continue
		var column: float = fposmod(float(i) * 0.37 + 0.13, 1.0)
		var bubble_x: float = inner.position.x + inner.size.x * column
		draw_circle(Vector2(bubble_x, bubble_y), 1.4 + float(i % 2) * 0.6, COLOR_BEER_BUBBLE)


## Плотная кремовая пена прямо поверх жидкости, с неровной пузырьковой кромкой.
func _draw_foam(inner: Rect2) -> void:
	var foam: float = clampf(_foam_height, 0.0, 1.0)
	if foam <= 0.0:
		return
	var liquid: float = clampf(_liquid_level, 0.0, 1.0)
	var bottom_y: float = inner.end.y - inner.size.y * liquid
	var top_y: float = maxf(bottom_y - inner.size.y * foam, inner.position.y)
	if bottom_y - top_y <= 0.5:
		return
	draw_rect(
		Rect2(Vector2(inner.position.x, top_y), Vector2(inner.size.x, bottom_y - top_y)),
		COLOR_FOAM
	)
	# Кромка пены: шапка пузырей с мягким покачиванием, у кромки пузыри мельче.
	var space_above: float = maxf(top_y - inner.position.y, 0.0)
	var bump_scale: float = clampf(space_above / (FOAM_BUMP_RADIUS * 2.0), 0.35, 1.0)
	var step: float = FOAM_BUMP_PERIOD
	var bump_x: float = inner.position.x + step * 0.5
	while bump_x < inner.end.x:
		var wobble: float = sin(_time * 2.4 + bump_x * 0.22) * 1.2
		var radius: float = maxf((FOAM_BUMP_RADIUS + wobble) * bump_scale, 1.2)
		var circle_y: float = top_y + radius * 0.25
		draw_circle(Vector2(bump_x, circle_y), radius, COLOR_FOAM)
		draw_circle(
			Vector2(bump_x - radius * 0.2, circle_y + radius * 0.35),
			radius * 0.35,
			COLOR_FOAM_SHADE
		)
		bump_x += step
	# Граница пены и пива: светлая кремовая полоска, пена не растворяется в янтаре.
	draw_rect(
		Rect2(Vector2(inner.position.x, bottom_y - 2.0), Vector2(inner.size.x, 2.0)),
		COLOR_FOAM_RIM
	)


## Пунктир цели поперёк стакана и внешние риски зоны «Идеально» на стенках.
func _draw_target_line(glass: Rect2, inner: Rect2) -> void:
	var target_y: float = inner.end.y - inner.size.y * TARGET_LINE
	var dash_x: float = inner.position.x
	while dash_x < inner.end.x:
		var dash_end: float = minf(dash_x + TARGET_DASH, inner.end.x)
		draw_line(Vector2(dash_x, target_y), Vector2(dash_end, target_y), COLOR_TARGET, 2.0)
		dash_x += TARGET_DASH + TARGET_GAP
	var zone: float = inner.size.y * PERFECT_ERR
	var tick_left: float = glass.position.x - TARGET_TICK - 2.0
	var tick_right: float = glass.end.x + 2.0
	var signs: Array[float] = [-1.0, 1.0]
	for sign_y: float in signs:
		var tick_y: float = target_y + zone * sign_y
		draw_line(
			Vector2(tick_left, tick_y),
			Vector2(tick_left + TARGET_TICK, tick_y),
			COLOR_TARGET,
			2.0
		)
		draw_line(
			Vector2(tick_right, tick_y),
			Vector2(tick_right + TARGET_TICK, tick_y),
			COLOR_TARGET,
			2.0
		)


## Стенки, дно, кромка, блик и ручка кружки — силуэт посуды поверх жидкости.
func _draw_glass_walls(glass: Rect2, inner: Rect2) -> void:
	draw_rect(Rect2(glass.position, Vector2(WALL_THICKNESS, glass.size.y)), COLOR_GLASS_WALL)
	draw_rect(
		Rect2(Vector2(glass.end.x - WALL_THICKNESS, glass.position.y), Vector2(WALL_THICKNESS, glass.size.y)),
		COLOR_GLASS_WALL
	)
	draw_rect(
		Rect2(Vector2(glass.position.x, inner.end.y), Vector2(glass.size.x, glass.end.y - inner.end.y)),
		COLOR_GLASS_WALL
	)
	draw_rect(Rect2(glass.position, Vector2(glass.size.x, WALL_THICKNESS)), COLOR_GLASS_RIM)
	draw_rect(inner, COLOR_GLASS_RIM, false, 1.5)
	draw_rect(glass, COLOR_OUTLINE, false, GLASS_OUTLINE_WIDTH)
	# Вертикальный блик на стекле: слева, чтобы столб пива читался объёмным.
	var shine: Rect2 = Rect2(
		Vector2(glass.position.x + WALL_THICKNESS + 4.0, glass.position.y + 12.0),
		Vector2(3.0, maxf(glass.size.y - 30.0, 8.0))
	)
	draw_rect(shine, COLOR_GLASS_HIGHLIGHT)
	draw_rect(
		Rect2(shine.position + Vector2(3.5, 0.0), Vector2(1.5, shine.size.y * 0.6)),
		COLOR_GLASS_HIGHLIGHT_CORE
	)
	# Ручка кружки: только у средней и широкой посуды, у узкого стакана её нет.
	if glass.size.x < GLASS_HANDLE_MIN_WIDTH:
		return
	var handle_center: Vector2 = Vector2(glass.end.x, glass.position.y + glass.size.y * 0.42)
	draw_arc(
		handle_center,
		GLASS_HANDLE_RADIUS,
		-PI * 0.5,
		PI * 0.5,
		24,
		COLOR_OUTLINE,
		GLASS_HANDLE_WIDTH + 3.0,
		true
	)
	draw_arc(
		handle_center,
		GLASS_HANDLE_RADIUS,
		-PI * 0.5,
		PI * 0.5,
		24,
		COLOR_GLASS_RIM,
		GLASS_HANDLE_WIDTH,
		true
	)


## Перелив: шапка пены лезет через кромку и стекает по внешним стенкам.
func _draw_overflow(glass: Rect2) -> void:
	if not _overflowed:
		return
	var cap_top: float = glass.position.y - OVERFLOW_CAP_HEIGHT
	var cap: Rect2 = Rect2(
		Vector2(glass.position.x - 4.0, cap_top),
		Vector2(glass.size.x + 8.0, OVERFLOW_CAP_HEIGHT + 4.0)
	)
	draw_rect(cap, COLOR_FOAM)
	# Пузыри шапки: над кромкой пена выглядит живой и вот-вот стечёт.
	var step: float = FOAM_BUMP_PERIOD
	var bump_x: float = cap.position.x + step * 0.5
	while bump_x < cap.end.x:
		var radius: float = FOAM_BUMP_RADIUS * (0.8 + 0.3 * sin(_time * 3.0 + bump_x * 0.3))
		draw_circle(Vector2(bump_x, cap_top + 1.0), radius, COLOR_FOAM)
		bump_x += step
	# Потёки: каждая капля живёт в своём такте и ползёт вниз по стеклу.
	for i in range(DRIP_COUNT):
		var phase: float = fposmod(_time * 0.75 + float(i) * 0.23, 1.0)
		var drop_len: float = lerpf(OVERFLOW_DRIP_MIN, OVERFLOW_DRIP_MAX, phase)
		var on_right: bool = i % 2 == 0
		var drip_x: float = glass.end.x - 4.0 if on_right else glass.position.x + 4.0
		var drip_top: float = glass.position.y + 2.0
		draw_rect(
			Rect2(Vector2(drip_x - 2.0, drip_top), Vector2(4.0, drop_len)),
			COLOR_FOAM
		)
		draw_circle(Vector2(drip_x, drip_top + drop_len), 2.6, COLOR_FOAM)
		draw_circle(Vector2(drip_x - 0.6, drip_top + drop_len - 0.6), 1.2, COLOR_FOAM_RIM)


## Верх виджета: название посуды и живой статус или подсказка.
func _draw_texts() -> void:
	var font: Font = get_theme_default_font()
	if font == null:
		return
	var title: String = TITLE_FORMAT % String(_preset.get("name", ""))
	_draw_centered_text(font, title, TITLE_BASELINE, FONT_SIZE_TITLE, COLOR_TEXT)
	var status: String = _status_text if not _status_text.is_empty() else HINT_TEXT
	_draw_centered_text(font, status, STATUS_BASELINE, FONT_SIZE_HINT, _status_color())


## Цвет статуса: зелёный за идеал, латунь за «хорошо», кровь за промах и перелив.
func _status_color() -> Color:
	if _status_text.is_empty():
		return COLOR_TEXT_DIM
	if _result_quality >= QUALITY_PERFECT:
		return COLOR_PERFECT
	if _result_quality >= QUALITY_GOOD:
		return COLOR_GOOD
	return COLOR_MISS


func _draw_centered_text(font: Font, text: String, baseline: float, font_size: int, color: Color) -> void:
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var origin: Vector2 = Vector2((size.x - text_size.x) * 0.5, baseline)
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
