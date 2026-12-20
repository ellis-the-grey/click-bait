class_name FocusView
extends Control

## Phase 4 Focus Mode overlay: split-screen dynamic polygons (DIV 1-8) with
## horizontal flat-top orientation, clockwise top-left start, BPM-scaled decay,
## and STRONG / VIS ON-OFF stage toggles.

signal closed()

@export var tick_engine: TickEngine
@export var chain_router: ChainRouter

var _strong_only: bool = false
var _vis_enabled: bool = true

var _bg_rect: ColorRect
var _header_label: Label
var _btn_play: HexButton
var _btn_strong: HexButton
var _btn_vis: HexButton
var _btn_close: HexButton

# Per-bank runtime visual state: A and B
var _bank_states: Dictionary = {
	"A": {
		"active_sub": -1,
		"glow": 0.0,
		"hold_rem": 0.0,
		"decay_dur": 0.15,
		"is_strong": false,
		"step_idx": 0
	},
	"B": {
		"active_sub": -1,
		"glow": 0.0,
		"hold_rem": 0.0,
		"decay_dur": 0.15,
		"is_strong": false,
		"step_idx": 0
	}
}


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(false)

	if tick_engine == null:
		tick_engine = get_node_or_null("../TickEngine") as TickEngine
	if chain_router == null:
		chain_router = get_node_or_null("../ChainRouter") as ChainRouter

	_build_ui()
	_connect_signals()
	resized.connect(_layout_ui)
	_layout_ui()
	_sync_theme()
	_refresh_labels()


func open_focus() -> void:
	visible = true
	_reset_glow_states()
	_sync_theme()
	_refresh_labels()
	_layout_ui()
	queue_redraw()
	set_process(true)


func close_focus() -> void:
	visible = false
	set_process(false)
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if key.pressed and not key.echo:
			if key.keycode == KEY_ESCAPE:
				close_focus()
				get_viewport().set_input_as_handled()
			elif key.keycode == KEY_SPACE and tick_engine != null:
				tick_engine.toggle()
				get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var ui_font: Font = LocaleManager.get_ui_font()

	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_rect.color = Color(0.015, 0.025, 0.02, 0.96)
	add_child(_bg_rect)

	_header_label = Label.new()
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_label.add_theme_font_override("font", ui_font)
	_header_label.add_theme_font_size_override("font_size", 18)
	_header_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_header_label)

	_btn_close = _make_hex_btn("EXIT", "FOCUS", 54.0)
	_btn_close.show_inner_ring = true
	_btn_close.pressed.connect(close_focus)

	_btn_play = _make_hex_btn("PLAY", "START", 58.0)
	_btn_play.pressed.connect(_on_play_pressed)

	_btn_strong = _make_hex_btn("STRONG", "ALL", 54.0)
	_btn_strong.pressed.connect(_on_strong_pressed)

	_btn_vis = _make_hex_btn("VIS", "ON", 54.0)
	_btn_vis.is_selected = true
	_btn_vis.pressed.connect(_on_vis_pressed)


func _make_hex_btn(p_text: String, s_text: String, r: float) -> HexButton:
	var b: HexButton = HexButton.new()
	b.radius = r
	b.primary_text = p_text
	b.secondary_text = s_text
	b.primary_font_size = 16
	b.secondary_font_size = 11
	add_child(b)
	return b


func _connect_signals() -> void:
	if tick_engine != null:
		tick_engine.tempo_changed.connect(func(_b: float) -> void: _refresh_labels())
		tick_engine.playback_changed.connect(_on_playback_changed)
	if chain_router != null:
		chain_router.subdivision_fired.connect(_on_subdivision_fired)
		chain_router.pattern_changed.connect(func() -> void:
			_refresh_labels()
			queue_redraw()
		)
	LocaleManager.locale_changed.connect(func(_c: String) -> void: _refresh_labels())
	var tm: Node = get_node_or_null("/root/ThemeManager")
	if tm != null:
		tm.theme_changed.connect(_sync_theme)
		tm.display_settings_changed.connect(_sync_theme)


func _sync_theme() -> void:
	var tm: Node = get_node_or_null("/root/ThemeManager")
	var p: Color = tm.get_primary_color() if tm != null else Color(0.20, 1.0, 0.40, 1.0)
	var s: Color = tm.get_secondary_color() if tm != null else Color(0.20, 1.0, 0.40, 1.0)
	if _bg_rect != null:
		_bg_rect.color = Color(p.r * 0.02 + s.r * 0.01, p.g * 0.02 + s.g * 0.01, p.b * 0.02 + s.b * 0.01, 0.97)
	if _header_label != null:
		var hc: Color = p.lightened(0.15)
		hc.a = 0.88
		_header_label.add_theme_color_override("font_color", hc)
	queue_redraw()


func _layout_ui() -> void:
	var w: float = maxf(size.x, 720.0)
	var h: float = maxf(size.y, 1280.0)
	var cx: float = w * 0.5

	_header_label.position = Vector2(0.0, 32.0)
	_header_label.size = Vector2(w, 26.0)

	_btn_close.center_pos = Vector2(w - 76.0, 78.0)

	var dock_y: float = h - 86.0
	_btn_strong.center_pos = Vector2(cx - 148.0, dock_y)
	_btn_play.center_pos = Vector2(cx, dock_y)
	_btn_vis.center_pos = Vector2(cx + 148.0, dock_y)
	queue_redraw()


func _refresh_labels() -> void:
	var bpm_int: int = int(round(tick_engine.bpm)) if tick_engine != null else 60
	var running: bool = tick_engine.is_running() if tick_engine != null else false

	_btn_close.primary_text = LocaleManager.t("close", "EXIT")
	_btn_close.secondary_text = LocaleManager.t("focus", "FOCUS")

	_btn_play.primary_text = LocaleManager.t("stop", "STOP") if running else LocaleManager.t("play", "PLAY")
	_btn_play.secondary_text = "%d %s" % [bpm_int, LocaleManager.t("bpm", "BPM")]
	_btn_play.is_selected = running

	_btn_strong.primary_text = LocaleManager.t("strong", "STRONG")
	_btn_strong.secondary_text = LocaleManager.t("downbeat", "DOWNBEAT") if _strong_only else LocaleManager.t("all", "ALL")
	_btn_strong.is_selected = _strong_only

	_btn_vis.primary_text = LocaleManager.t("vis", "VIS")
	_btn_vis.secondary_text = LocaleManager.t("on", "ON") if _vis_enabled else LocaleManager.t("off", "OFF")
	_btn_vis.is_selected = _vis_enabled
	_btn_vis.is_dimmed = not _vis_enabled

	if chain_router != null:
		var ba: BankState = chain_router.bank_a
		var bb: BankState = chain_router.bank_b
		var summary: String = "A:%d(%s)" % [ba.step_count, ba.get_subdivision_label()]
		if bb.enabled:
			summary += "  |  B:%d(%s)" % [bb.step_count, bb.get_subdivision_label()]
		_header_label.text = "%s  //  %s  //  %d %s" % [
			LocaleManager.t("focus", "FOCUS"),
			summary,
			bpm_int,
			LocaleManager.t("bpm", "BPM")
		]


func _reset_glow_states() -> void:
	for k: String in ["A", "B"]:
		var st: Dictionary = _bank_states[k]
		st["active_sub"] = -1
		st["glow"] = 0.0
		st["hold_rem"] = 0.0


func _on_playback_changed(running: bool) -> void:
	if not running:
		_reset_glow_states()
		queue_redraw()
	_refresh_labels()


func _on_play_pressed() -> void:
	if tick_engine != null:
		tick_engine.toggle()


func _on_strong_pressed() -> void:
	_strong_only = not _strong_only
	_btn_strong.trigger_pulse(0.85, 0.16)
	_refresh_labels()
	queue_redraw()


func _on_vis_pressed() -> void:
	_vis_enabled = not _vis_enabled
	_btn_vis.trigger_pulse(0.85, 0.16)
	_refresh_labels()
	queue_redraw()


func _on_subdivision_fired(
	bank_id: String,
	step_idx: int,
	sub_idx: int,
	sub_count: int,
	voice: int,
	show_visual: bool,
	_phase: String
) -> void:
	if not visible or not show_visual or not _vis_enabled:
		return
	if voice == BankState.VoiceSlot.OFF:
		return

	var is_strong: bool = (sub_idx == 0) and (voice == BankState.VoiceSlot.SOUND_A)
	if _strong_only and not is_strong:
		return

	var bpm_val: float = tick_engine.bpm if tick_engine != null else 60.0
	var beat_dur: float = 60.0 / maxf(bpm_val, 1.0)
	var sub_dur: float = beat_dur / float(maxi(sub_count, 1))
	var hold_sec: float = sub_dur * 0.48
	var decay_sec: float = maxf(sub_dur * 0.50, 0.045)

	var st: Dictionary = _bank_states.get(bank_id, {})
	if st.is_empty():
		return
	st["active_sub"] = sub_idx
	st["step_idx"] = step_idx
	st["glow"] = 1.0 if is_strong else 0.78
	st["hold_rem"] = hold_sec
	st["decay_dur"] = decay_sec
	st["is_strong"] = is_strong
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	var dirty: bool = false
	for k: String in ["A", "B"]:
		var st: Dictionary = _bank_states[k]
		var g: float = float(st["glow"])
		if g > 0.001:
			var hold: float = float(st["hold_rem"])
			if hold > 0.0:
				st["hold_rem"] = maxf(0.0, hold - delta)
			else:
				var dur: float = maxf(float(st["decay_dur"]), 0.045)
				g = maxf(0.0, g - (delta / dur))
				st["glow"] = g
				if g <= 0.001:
					st["active_sub"] = -1
			dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	if chain_router == null:
		return

	var tm: Node = get_node_or_null("/root/ThemeManager")
	var primary_col: Color = tm.get_primary_color() if tm != null else Color(0.20, 1.0, 0.40, 1.0)
	var secondary_col: Color = tm.get_secondary_color() if tm != null else Color(0.20, 1.0, 0.40, 1.0)

	var w: float = maxf(size.x, 720.0)
	var h: float = maxf(size.y, 1280.0)
	var top_pad: float = 136.0
	var bot_pad: float = 168.0
	var usable_h: float = maxf(h - top_pad - bot_pad, 320.0)

	var ba: BankState = chain_router.bank_a
	var bb: BankState = chain_router.bank_b

	if not bb.enabled:
		var center_a: Vector2 = Vector2(w * 0.5, top_pad + usable_h * 0.5)
		var rad_a: float = minf(w * 0.36, usable_h * 0.38)
		_draw_bank_polygon("A", ba, center_a, rad_a, primary_col, secondary_col)
	else:
		var half_h: float = usable_h * 0.5
		var div_y: float = top_pad + half_h
		var div_col: Color = primary_col
		div_col.a = 0.28
		draw_line(Vector2(48.0, div_y), Vector2(w - 48.0, div_y), div_col, 2.0)

		var rad_split: float = minf(w * 0.31, half_h * 0.66)
		var center_a: Vector2 = Vector2(w * 0.5, top_pad + half_h * 0.5)
		var center_b: Vector2 = Vector2(w * 0.5, div_y + half_h * 0.5)
		_draw_bank_polygon("A", ba, center_a, rad_split, primary_col, secondary_col)
		_draw_bank_polygon("B", bb, center_b, rad_split, primary_col, secondary_col)


func _draw_bank_polygon(
	bank_id: String,
	bank: BankState,
	center: Vector2,
	radius: float,
	primary_col: Color,
	secondary_col: Color
) -> void:
	var sides: int = clampi(bank.subdivision, 1, 8)
	var st: Dictionary = _bank_states[bank_id]
	var glow: float = float(st["glow"]) if _vis_enabled else 0.0
	var active_sub: int = int(st["active_sub"]) if _vis_enabled else -1
	var is_strong: bool = bool(st["is_strong"])
	var step_idx: int = int(st["step_idx"])

	var base_stroke: Color = primary_col
	base_stroke.a = 0.95 if _vis_enabled else 0.55
	var active_col: Color = secondary_col.lightened(0.22) if is_strong else primary_col.lightened(0.25)
	active_col.a = 1.0

	var pts: PackedVector2Array = _compute_vertices(sides, center, radius)

	if sides == 1:
		# DIV 1: Circle
		if glow > 0.01:
			draw_circle(center, radius, Color(active_col.r, active_col.g, active_col.b, 0.24 * glow))
		var ring_col: Color = base_stroke.lerp(active_col, glow)
		draw_arc(center, radius, 0.0, TAU, 72, ring_col, 3.0 + glow * 2.5, true)
		if active_sub == 0 and glow > 0.01:
			draw_circle(center + Vector2(0.0, -radius), 10.0 + glow * 5.0, active_col)
	elif sides == 2:
		# DIV 2: Bi-node ring (12 o'clock and 6 o'clock nodes)
		if glow > 0.01:
			draw_circle(center, radius, Color(active_col.r, active_col.g, active_col.b, 0.18 * glow))
		var ring_col: Color = base_stroke.lerp(active_col, glow * 0.6)
		draw_arc(center, radius, 0.0, TAU, 72, ring_col, 2.6, true)
		var top_pt: Vector2 = pts[0]
		var bot_pt: Vector2 = pts[1]
		var chord_col: Color = base_stroke
		chord_col.a = 0.30
		draw_line(top_pt, bot_pt, chord_col, 1.5, true)
		for i: int in range(2):
			var is_hit: bool = (i == active_sub and glow > 0.01)
			var node_r: float = (13.0 + glow * 6.0) if is_hit else 8.0
			var node_col: Color = active_col if is_hit else base_stroke
			draw_circle(pts[i], node_r, node_col)
	else:
		# DIV 3..8: Flat-top regular polygon, clockwise from top-left vertex
		if glow > 0.01:
			draw_colored_polygon(pts, Color(active_col.r, active_col.g, active_col.b, 0.22 * glow))
		var closed: PackedVector2Array = pts.duplicate()
		closed.append(pts[0])
		var poly_col: Color = base_stroke.lerp(active_col, glow * 0.55)
		draw_polyline(closed, poly_col, 5.0 + glow * 1.4, true)

		# Highlight active edge (from active_sub to next clockwise vertex) + vertex node
		if active_sub >= 0 and active_sub < sides and glow > 0.01:
			var p0: Vector2 = pts[active_sub]
			var p1: Vector2 = pts[(active_sub + 1) % sides]
			var edge_col: Color = active_col
			edge_col.a = clampf(glow * 1.15, 0.0, 1.0)
			draw_line(p0, p1, edge_col, 4.5 + glow * 2.5, true)

		for i: int in range(sides):
			var is_hit: bool = (i == active_sub and glow > 0.01)
			var v_rad: float = (11.0 + glow * 5.0) if is_hit else 6.0
			var v_col: Color = active_col if is_hit else base_stroke
			draw_circle(pts[i], v_rad, v_col)

	# Center label: Bank ID + Beat/Step + DIV
	var font: Font = LocaleManager.get_ui_font()
	if font != null:
		var lbl_col: Color = base_stroke.lightened(0.20)
		var bank_title: String = "%s %s" % [LocaleManager.t("bank", "BANK"), bank_id]
		var sub_line: String = "%s %d/%d  |  %s" % [
			LocaleManager.t("step", "STEP"),
			step_idx + 1,
			bank.step_count,
			bank.get_subdivision_label()
		]
		draw_string(font, Vector2(center.x - 160.0, center.y - 6.0), bank_title, HORIZONTAL_ALIGNMENT_CENTER, 320.0, 22, lbl_col)
		var sub_col: Color = secondary_col.lightened(0.15)
		sub_col.a = 0.85 if _vis_enabled else 0.45
		draw_string(font, Vector2(center.x - 160.0, center.y + 18.0), sub_line, HORIZONTAL_ALIGNMENT_CENTER, 320.0, 14, sub_col)


func _compute_vertices(sides: int, center: Vector2, radius: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	if sides == 1:
		pts.append(center + Vector2(0.0, -radius))
		return pts
	if sides == 2:
		pts.append(center + Vector2(0.0, -radius))
		pts.append(center + Vector2(0.0, radius))
		return pts

	pts.resize(sides)
	for i: int in range(sides):
		# Horizontal flat edge on top, index 0 = top-left vertex, advancing clockwise
		var angle: float = -PI * 0.5 - (PI / float(sides)) + float(i) * (TAU / float(sides))
		pts[i] = center + Vector2(cos(angle), sin(angle)) * radius
	return pts
