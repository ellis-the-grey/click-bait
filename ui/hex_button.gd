class_name HexButton
extends Control

## Procedural flat-top hexagon button using _draw() and exact polygon hit-testing.
## Zero textures, zero _process() polling; redraws only on state change or beat pulse.

signal pressed()
signal right_clicked()
signal dragged_y(delta_y: float)
signal scrolled(direction: int)

const SQRT3: float = 1.7320508075688772

var radius: float = 64.0:
	set(value):
		radius = maxf(value, 8.0)
		_update_geometry()

var center_pos: Vector2 = Vector2.ZERO:
	set(value):
		center_pos = value
		position = center_pos - Vector2(radius, radius)

var primary_text: String = "":
	set(value):
		if primary_text != value:
			primary_text = value
			queue_redraw()

var secondary_text: String = "":
	set(value):
		if secondary_text != value:
			secondary_text = value
			queue_redraw()

var show_inner_ring: bool = false:
	set(value):
		if show_inner_ring != value:
			show_inner_ring = value
			queue_redraw()

var is_selected: bool = false:
	set(value):
		if is_selected != value:
			is_selected = value
			queue_redraw()

var is_dimmed: bool = false:
	set(value):
		if is_dimmed != value:
			is_dimmed = value
			queue_redraw()

var line_color: Color = Color(0.20, 1.0, 0.40, 0.92):
	set(value):
		line_color = value
		queue_redraw()

var fill_color: Color = Color(0.02, 0.08, 0.035, 0.78)
var line_width: float = 2.2
var primary_font_size: int = 18
var secondary_font_size: int = 12
var enable_vertical_drag: bool = false

var _vertices: PackedVector2Array = PackedVector2Array()
var _closed_vertices: PackedVector2Array = PackedVector2Array()
var _inner_closed: PackedVector2Array = PackedVector2Array()
var _pulse_alpha: float = 0.0
var _pulse_tween: Tween
var _is_hovered: bool = false
var _is_dragging: bool = false
var _drag_accum: float = 0.0
var _drag_consumed: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_update_geometry()


static func apothem(r: float) -> float:
	return r * SQRT3 * 0.5


func trigger_pulse(intensity: float = 1.0, duration: float = 0.22) -> void:
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_pulse_alpha = clampf(intensity, 0.0, 1.0)
	queue_redraw()
	_pulse_tween = create_tween()
	_pulse_tween.tween_method(_set_pulse_alpha, _pulse_alpha, 0.0, duration).set_ease(Tween.EASE_OUT)


func _set_pulse_alpha(val: float) -> void:
	_pulse_alpha = val
	queue_redraw()


func _update_geometry() -> void:
	var diameter: float = radius * 2.0
	custom_minimum_size = Vector2(diameter, diameter)
	size = Vector2(diameter, diameter)
	position = center_pos - Vector2(radius, radius)

	var c: Vector2 = Vector2(radius, radius)
	_vertices.resize(6)
	_closed_vertices.resize(7)
	_inner_closed.resize(7)

	var inner_r: float = radius * 0.78
	for i: int in range(6):
		var angle: float = deg_to_rad(float(i) * 60.0)
		var dir: Vector2 = Vector2(cos(angle), sin(angle))
		_vertices[i] = c + dir * radius
		_closed_vertices[i] = _vertices[i]
		_inner_closed[i] = c + dir * inner_r
	_closed_vertices[6] = _vertices[0]
	_inner_closed[6] = _inner_closed[0]
	queue_redraw()


func _has_point(point: Vector2) -> bool:
	if _vertices.size() < 6:
		return false
	return Geometry2D.is_point_in_polygon(point, _vertices)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_is_dragging = true
				_drag_accum = 0.0
				_drag_consumed = false
				accept_event()
			elif _is_dragging:
				_is_dragging = false
				if not _drag_consumed:
					pressed.emit()
				_drag_consumed = false
				accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			right_clicked.emit()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			scrolled.emit(1)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			scrolled.emit(-1)
			accept_event()
	elif event is InputEventMouseMotion and _is_dragging and enable_vertical_drag:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_drag_accum += mm.relative.y
		if absf(_drag_accum) > 6.0:
			_drag_consumed = true
		if _drag_consumed:
			dragged_y.emit(mm.relative.y)
			accept_event()


func _on_mouse_entered() -> void:
	_is_hovered = true
	queue_redraw()


func _on_mouse_exited() -> void:
	_is_hovered = false
	queue_redraw()


func _draw() -> void:
	if _vertices.size() < 6:
		return

	var alpha_mult: float = 0.42 if is_dimmed else 1.0
	var stroke: Color = line_color
	stroke.a *= alpha_mult
	if _is_hovered or is_selected:
		stroke = stroke.lightened(0.28)
		stroke.a = 1.0

	draw_colored_polygon(_vertices, fill_color)
	if _pulse_alpha > 0.01:
		var flash: Color = Color(line_color.r, line_color.g, line_color.b, 0.36 * _pulse_alpha)
		draw_colored_polygon(_vertices, flash)
	elif is_selected:
		draw_colored_polygon(_vertices, Color(line_color.r, line_color.g, line_color.b, 0.14))

	var w: float = line_width + (1.2 if is_selected else 0.0) + (_pulse_alpha * 1.8)
	draw_polyline(_closed_vertices, stroke, w, true)

	if show_inner_ring:
		var inner_col: Color = stroke
		inner_col.a *= 0.65
		draw_polyline(_inner_closed, inner_col, 1.4, true)

	var font: Font = LocaleManager.get_ui_font()
	if font == null:
		return

	var c: Vector2 = Vector2(radius, radius)
	var text_col: Color = stroke.lightened(0.25)
	if secondary_text.is_empty():
		if not primary_text.is_empty():
			draw_string(
				font,
				Vector2(0.0, c.y + float(primary_font_size) * 0.35),
				primary_text,
				HORIZONTAL_ALIGNMENT_CENTER,
				size.x,
				primary_font_size,
				text_col
			)
	else:
		draw_string(
			font,
			Vector2(0.0, c.y - 3.0),
			primary_text,
			HORIZONTAL_ALIGNMENT_CENTER,
			size.x,
			primary_font_size,
			text_col
		)
		var sub_col: Color = text_col
		sub_col.a *= 0.80
		draw_string(
			font,
			Vector2(0.0, c.y + float(secondary_font_size) + 6.0),
			secondary_text,
			HORIZONTAL_ALIGNMENT_CENTER,
			size.x,
			secondary_font_size,
			sub_col
		)