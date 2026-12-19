class_name HexButton
extends Control

## Procedural flat-top hexagon button using _draw() and exact polygon hit-testing.
## Dual-color theme aware, event-driven glitch emitter, zero _process() polling.

signal pressed()
signal right_clicked()
signal dragged_y(delta_y: float)
signal scrolled(direction: int)

const SQRT3: float = 1.7320508075688772
const DRAG_SLOP_PX: float = 18.0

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

var use_theme_colors: bool = true:
    set(value):
        use_theme_colors = value
        queue_redraw()

var line_color: Color = Color(0.20, 1.0, 0.40, 0.92):
    set(value):
        line_color = value
        queue_redraw()

var accent_color: Color = Color(0.20, 1.0, 0.40, 0.92):
    set(value):
        accent_color = value
        queue_redraw()

var fill_color: Color = Color(0.02, 0.04, 0.05, 0.82)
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
var _active_touch_id: int = -1


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_STOP
    mouse_entered.connect(_on_mouse_entered)
    mouse_exited.connect(_on_mouse_exited)

    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null:
        tm.theme_changed.connect(_on_theme_changed)
        tm.display_settings_changed.connect(_on_theme_changed)
        _on_theme_changed()

    _update_geometry()


func _on_theme_changed() -> void:
    if not use_theme_colors:
        return
    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm == null:
        return
    var p: Color = tm.get_primary_color()
    var s: Color = tm.get_secondary_color()
    p.a = 0.92
    s.a = 0.92
    line_color = p
    accent_color = s
    fill_color = Color(p.r * 0.04 + s.r * 0.03, p.g * 0.04 + s.g * 0.03, p.b * 0.04 + s.b * 0.03, 0.82)
    queue_redraw()


static func apothem(r: float) -> float:
    return r * SQRT3 * 0.5


func trigger_pulse(intensity: float = 1.0, duration: float = 0.22) -> void:
    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null and tm.prioritize_performance:
        _pulse_alpha = 0.0
        queue_redraw()
        return

    if _pulse_tween != null and _pulse_tween.is_valid():
        _pulse_tween.kill()
    _pulse_alpha = clampf(intensity, 0.0, 1.0)
    queue_redraw()
    _pulse_tween = create_tween()
    _pulse_tween.tween_method(_set_pulse_alpha, _pulse_alpha, 0.0, duration).set_ease(Tween.EASE_OUT)


func _set_pulse_alpha(val: float) -> void:
    _pulse_alpha = val
    queue_redraw()


func _emit_touch_glitch(intensity: float = 0.85) -> void:
    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null:
        tm.trigger_touch_glitch(intensity)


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
    if event is InputEventScreenTouch:
        var st: InputEventScreenTouch = event as InputEventScreenTouch
        if st.pressed and _active_touch_id == -1:
            _active_touch_id = st.index
            _is_dragging = true
            _drag_accum = 0.0
            _drag_consumed = false
            _emit_touch_glitch(0.75)
            accept_event()
        elif not st.pressed and st.index == _active_touch_id:
            _active_touch_id = -1
            _is_dragging = false
            if not _drag_consumed:
                pressed.emit()
            _drag_consumed = false
            accept_event()
        return

    if event is InputEventScreenDrag:
        var sd: InputEventScreenDrag = event as InputEventScreenDrag
        if sd.index == _active_touch_id and _is_dragging and enable_vertical_drag:
            _drag_accum += sd.relative.y
            if absf(_drag_accum) > DRAG_SLOP_PX:
                _drag_consumed = true
            if _drag_consumed:
                dragged_y.emit(sd.relative.y)
                accept_event()
        return

    if event is InputEventMouseButton:
        var mb: InputEventMouseButton = event as InputEventMouseButton
        if mb.button_index == MOUSE_BUTTON_LEFT:
            if mb.pressed:
                _is_dragging = true
                _drag_accum = 0.0
                _drag_consumed = false
                _emit_touch_glitch(0.75)
                accept_event()
            elif _is_dragging:
                _is_dragging = false
                if not _drag_consumed:
                    pressed.emit()
                _drag_consumed = false
                accept_event()
        elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
            _emit_touch_glitch(0.95)
            right_clicked.emit()
            accept_event()
        elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
            _emit_touch_glitch(0.45)
            scrolled.emit(1)
            accept_event()
        elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
            _emit_touch_glitch(0.45)
            scrolled.emit(-1)
            accept_event()
    elif event is InputEventMouseMotion and _is_dragging and enable_vertical_drag:
        var mm: InputEventMouseMotion = event as InputEventMouseMotion
        _drag_accum += mm.relative.y
        if absf(_drag_accum) > DRAG_SLOP_PX:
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
    var active_mix: float = clampf((1.0 if is_selected else 0.0) * 0.65 + _pulse_alpha * 0.85, 0.0, 1.0)
    var stroke: Color = line_color.lerp(accent_color, active_mix)
    stroke.a *= alpha_mult
    if _is_hovered or is_selected:
        stroke = stroke.lightened(0.22)
        stroke.a = 1.0

    draw_colored_polygon(_vertices, fill_color)
    if _pulse_alpha > 0.01:
        var flash_col: Color = line_color.lerp(accent_color, 0.75)
        draw_colored_polygon(_vertices, Color(flash_col.r, flash_col.g, flash_col.b, 0.36 * _pulse_alpha))
    elif is_selected:
        var sel_col: Color = line_color.lerp(accent_color, 0.5)
        draw_colored_polygon(_vertices, Color(sel_col.r, sel_col.g, sel_col.b, 0.16))

    var w: float = line_width + (1.2 if is_selected else 0.0) + (_pulse_alpha * 1.8)
    draw_polyline(_closed_vertices, stroke, w, true)

    if show_inner_ring:
        var inner_col: Color = accent_color.lerp(line_color, 0.25)
        inner_col.a = (0.78 if is_selected else 0.58) * alpha_mult
        draw_polyline(_inner_closed, inner_col, 1.5, true)

    var font: Font = LocaleManager.get_ui_font()
    if font == null:
        return

    var c: Vector2 = Vector2(radius, radius)
    var text_col: Color = stroke.lightened(0.22)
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
        var sub_col: Color = accent_color.lightened(0.18)
        sub_col.a = 0.85 * alpha_mult
        draw_string(
            font,
            Vector2(0.0, c.y + float(secondary_font_size) + 6.0),
            secondary_text,
            HORIZONTAL_ALIGNMENT_CENTER,
            size.x,
            secondary_font_size,
            sub_col
        )
