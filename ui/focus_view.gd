class_name FocusView
extends Control

## Phase 4 Focus Mode overlay: pure visual split-screen polygon stage (DIV 1-8).
## Driven directly by the sequencer beat pattern (muted steps stay silent visually,
## Sound A triggers strong accents, Sound B triggers standard pulses, VIS/Blackout respected).
## Polygons (3-8 sides) sit with a horizontal flat top edge and animate their lines clockwise
## starting from the top-left corner with BPM-scaled phosphor afterglow.

signal closed()

const MAX_SIDES: int = 8
const INTRO_DRAW_SEC: float = 0.24
const MIN_DECAY_SEC: float = 0.045

@export var tick_engine: TickEngine
@export var chain_router: ChainRouter

var _bg_color: Color = Color(0.015, 0.025, 0.02, 1.0)
var _active_bank_id: String = "A"

var _header_label: Label
var _btn_play: HexButton
var _btn_close: HexButton

var _bank_states: Dictionary = {}


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(false)

	if tick_engine == null:
		tick_engine = get_node_or_null("../TickEngine") as TickEngine
	if chain_router == null:
		chain_router = get_node_or_null("../ChainRouter") as ChainRouter

	_init_bank_states()
	_build_ui()
	_connect_signals()
	resized.connect(_layout_ui)
	_layout_ui()
	_sync_theme()
	_refresh_labels()


func _init_bank_states() -> void:
	_bank_states.clear()
	for bank_id: String in ["A", "B"]:
		var edges: Array[Dictionary] = []
		var v_glows: Array[float] = []
		for _i: int in range(MAX_SIDES):
			edges.append({
				"progress": 1.0,
				"draw_dur": 0.08,
				"glow": 0.0,
				"hold": 0.0,
				"decay": 0.14,
				"strong": false
			})
			v_glows.append(0.0)
		_bank_states[bank_id] = {
			"sides": 1,
			"intro_progress": 0.0,
			"step_idx": 0,
			"fill_glow": 0.0,
			"fill_hold": 0.0,
			"fill_decay": 0.14,
			"fill_strong": false,
			"edges": edges,
			"vertex_glows": v_glows
		}


func open_focus() -> void:
	visible = true
	_active_bank_id = "A"
	_reset_visual_states(true)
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

	# Note: Background is painted inside _draw() so polygons render ABOVE it (never covered by a child ColorRect).
	_header_label = Label.new()
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_label.add_theme_font_override("font", ui_font)
	_header_label.add_theme_font_size_override("font_size", 18)
	_header_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_header_label)

	_btn_close = _make_hex_btn("CLOSE", "FOCUS", 56.0)
	_btn_close.show_inner_ring = true
	_btn_close.pressed.connect(close_focus)

	_btn_play = _make_hex_btn("PLAY", "60 BPM", 62.0)
	_btn_play.show_inner_ring = true
	_btn_play.pressed.connect(_on_play_pressed)


func _make_hex_btn(p_text: String, s_text: String, r: float) -> HexButton:
	var b: HexButton = HexButton.new()
	b.radius = r
	b.primary_text = p_text
	b.secondary_text = s_text
	b.primary_font_size = 17
	b.secondary_font_size = 11
	add_child(b)
	return b


func _connect_signals() -> void:
	if tick_engine != null:
		tick_engine.tempo_changed.connect(func(_b: float) -> void: _refresh_labels())
		tick_engine.playback_changed.connect(_on_playback_changed)
	if chain_router != null:
		chain_router.subdivision_fired.connect(_on_subdivision_fired)
		chain_router.pattern_changed.connect(_on_pattern_changed)
	LocaleManager.locale_changed.connect(func(_c: String) -> void: _refresh_labels())
	var tm: Node = get_node_or_null("/root/ThemeManager")
	if tm != null:
		tm.theme_changed.connect(_sync_theme)
		tm.display_settings_changed.connect(_sync_theme)


func _sync_theme() -> void:
	var tm: Node = get_node_or_null("/root/ThemeManager")
	var p: Color = tm.get_primary_color() if tm != null else Color(0.20, 1.0, 0.40, 1.0)
	var s: Color = tm.get_secondary_color() if tm != null else Color(0.20, 1.0, 0.40, 1.0)
	_bg_color = Color(
		p.r * 0.022 + s.r * 0.012,
		p.g * 0.022 + s.g * 0.012,
		p.b * 0.022 + s.b * 0.012,
		1.0
	)
	if _header_label != null:
		var hc: Color = p.lightened(0.18)
		hc.a = 0.90
		_header_label.add_theme_color_override("font_color", hc)
	queue_redraw()


func _layout_ui() -> void:
	var w: float = maxf(size.x, 720.0)
	var h: float = maxf(size.y, 1280.0)
	var cx: float = w * 0.5

	_header_label.position = Vector2(0.0, 34.0)
	_header_label.size = Vector2(w, 28.0)

	_btn_close.center_pos = Vector2(w - 78.0, 82.0)
	_btn_play.center_pos = Vector2(cx, h - 88.0)
	queue_redraw()


func _refresh_labels() -> void:
	var bpm_int: int = int(round(tick_engine.bpm)) if tick_engine != null else 60
	var running: bool = tick_engine.is_running() if tick_engine != null else false

	_btn_close.primary_text = LocaleManager.t("close", "CLOSE")
	_btn_close.secondary_text = LocaleManager.t("focus", "FOCUS")

	_btn_play.primary_text = LocaleManager.t("stop", "STOP") if running else LocaleManager.t("play", "PLAY")
	_btn_play.secondary_text = "%d %s" % [bpm_int, LocaleManager.t("bpm", "BPM")]
	_btn_play.is_selected = running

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


func _reset_visual_states(replay_intro: bool) -> void:
	for k: String in ["A", "B"]:
		var st: Dictionary = _bank_states[k]
		var bank: BankState = chain_router.get_bank(k) if chain_router != null else null
		var cur_sides: int = clampi(bank.subdivision, 1, MAX_SIDES) if bank != null else 1
		st["sides"] = cur_sides
		st["intro_progress"] = 0.0 if replay_intro else 1.0
		st["step_idx"] = 0
		st["fill_glow"] = 0.0
		st["fill_hold"] = 0.0
		st["fill_strong"] = false
		var edges: Array = st["edges"]
		var v_glows: Array = st["vertex_glows"]
		for i: int in range(MAX_SIDES):
			var e: Dictionary = edges[i]
			e["progress"] = 1.0
			e["glow"] = 0.0
			e["hold"] = 0.0
			e["strong"] = false
			v_glows[i] = 0.0


func _on_pattern_changed() -> void:
	if chain_router != null:
		for k: String in ["A", "B"]:
			var bank: BankState = chain_router.get_bank(k)
			var st: Dictionary = _bank_states[k]
			var new_sides: int = clampi(bank.subdivision, 1, MAX_SIDES)
			if int(st["sides"]) != new_sides:
				st["sides"] = new_sides
				st["intro_progress"] = 0.0
				if visible:
					set_process(true)
	_refresh_labels()
	queue_redraw()


func _on_playback_changed(running: bool) -> void:
	if not running:
		_reset_visual_states(false)
		queue_redraw()
		set_process(false)
	_refresh_labels()


func _on_play_pressed() -> void:
	if tick_engine != null:
		tick_engine.toggle()


func _on_subdivision_fired(
	bank_id: String,
	step_idx: int,
	sub_idx: int,
	sub_count: int,
	voice: int,
	show_visual: bool,
	_phase: String
) -> void:
	if not visible:
		return
	var st: Dictionary = _bank_states.get(bank_id, {})
	if st.is_empty():
		return

	_active_bank_id = bank_id

	# Respect sequencer visual flag and blackout phase
	if not show_visual:
		return

	st["step_idx"] = step_idx

	# Whatever is silenced in the beat pattern stays silent visually in Focus Mode
	if voice == BankState.VoiceSlot.OFF:
		queue_redraw()
		return

	var sides: int = clampi(sub_count, 1, MAX_SIDES)
	var edge_idx: int = clampi(sub_idx, 0, sides - 1)
	var is_strong: bool = (sub_idx == 0) and (voice == BankState.VoiceSlot.SOUND_A)

	var bpm_val: float = tick_engine.bpm if tick_engine != null else 60.0
	var beat_dur: float = 60.0 / maxf(bpm_val, 1.0)
	var sub_dur: float = beat_dur / float(sides)

	# Fraction-of-a-second animated line draw + BPM-scaled phosphor hold & decay
	var draw_dur: float = clampf(beat_dur * 0.36, 0.055, 0.22) if sides == 1 else clampf(sub_dur * 0.34, 0.042, 0.16)
	var hold_sec: float = sub_dur * 0.44
	var decay_sec: float = maxf(sub_dur * 0.52, MIN_DECAY_SEC)

	var edges: Array = st["edges"]
	var edge: Dictionary = edges[edge_idx]
	edge["progress"] = 0.0
	edge["draw_dur"] = draw_dur
	edge["glow"] = 1.0 if is_strong else 0.82
	edge["hold"] = hold_sec
	edge["decay"] = decay_sec
	edge["strong"] = is_strong

	var v_glows: Array = st["vertex_glows"]
	v_glows[edge_idx] = 1.0 if is_strong else 0.78

	st["fill_glow"] = maxf(float(st["fill_glow"]), 0.95 if is_strong else 0.42)
	st["fill_hold"] = hold_sec * 0.75
	st["fill_decay"] = decay_sec
	st["fill_strong"] = is_strong

	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		set_process(false)
		return

	var any_active: bool = false
	for k: String in ["A", "B"]:
		var st: Dictionary = _bank_states[k]
		var sides: int = clampi(int(st["sides"]), 1, MAX_SIDES)

		# Wireframe intro sketch-in
		var intro: float = float(st["intro_progress"])
		if intro < 1.0:
			intro = minf(1.0, intro + delta / INTRO_DRAW_SEC)
			st["intro_progress"] = intro
			any_active = true

		# Interior polygon glow hold & BPM-scaled decay
		var fg: float = float(st["fill_glow"])
		if fg > 0.002:
			var fh: float = float(st["fill_hold"])
			if fh > 0.0:
				st["fill_hold"] = maxf(0.0, fh - delta)
			else:
				var fd: float = maxf(float(st["fill_decay"]), MIN_DECAY_SEC)
				st["fill_glow"] = maxf(0.0, fg - delta / fd)
			any_active = true

		# Per-edge animated draw progress & afterglow decay
		var edges: Array = st["edges"]
		var v_glows: Array = st["vertex_glows"]
		for i: int in range(sides):
			var e: Dictionary = edges[i]
			var prog: float = float(e["progress"])
			if prog < 1.0:
				var d_dur: float = maxf(float(e["draw_dur"]), 0.02)
				var prev_prog: float = prog
				prog = minf(1.0, prog + delta / d_dur)
				e["progress"] = prog
				# Softly bloom destination corner when the beam reaches it
				if sides >= 2 and prev_prog < 0.90 and prog >= 0.90:
					var next_v: int = (i + 1) % sides
					v_glows[next_v] = maxf(float(v_glows[next_v]), 0.55)
				any_active = true

			var eg: float = float(e["glow"])
			if eg > 0.002:
				var eh: float = float(e["hold"])
				if eh > 0.0:
					e["hold"] = maxf(0.0, eh - delta)
				else:
					var ed: float = maxf(float(e["decay"]), MIN_DECAY_SEC)
					e["glow"] = maxf(0.0, eg - delta / ed)
				any_active = true

		for i: int in range(sides):
			var vg: float = float(v_glows[i])
			if vg > 0.002:
				v_glows[i] = maxf(0.0, vg - delta * 4.5)
				any_active = true

	queue_redraw()
	if not any_active:
		set_process(false)


func _ease_out_cubic(t: float) -> float:
	var c: float = clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - c, 3.0)


func _draw() -> void:
	# Paint opaque backdrop first so FocusView completely covers HexBloom/SequencerStrip
	# while keeping all vector polygons drawn right on top of it at 100% brightness.
	draw_rect(Rect2(Vector2.ZERO, size), _bg_color, true)

	if chain_router == null:
		return

	var tm: Node = get_node_or_null("/root/ThemeManager")
	var primary_col: Color = tm.get_primary_color() if tm != null else Color(0.20, 1.0, 0.40, 1.0)
	var secondary_col: Color = tm.get_secondary_color() if tm != null else Color(0.20, 1.0, 0.40, 1.0)
	var perf_mode: bool = tm != null and tm.prioritize_performance

	var w: float = maxf(size.x, 720.0)
	var h: float = maxf(size.y, 1280.0)
	var top_pad: float = 148.0
	var bot_pad: float = 172.0
	var usable_h: float = maxf(h - top_pad - bot_pad, 360.0)

	var ba: BankState = chain_router.bank_a
	var bb: BankState = chain_router.bank_b

	if not bb.enabled:
		var center_a: Vector2 = Vector2(w * 0.5, top_pad + usable_h * 0.5)
		var rad_a: float = minf(w * 0.37, usable_h * 0.39)
		_draw_bank_polygon("A", ba, center_a, rad_a, primary_col, secondary_col, perf_mode)
	else:
		var half_h: float = usable_h * 0.5
		var div_y: float = top_pad + half_h
		# removal of these for ui simplicity
		# var div_col: Color = primary_col
		# div_col.a = 0.28
		# draw_line(Vector2(56.0, div_y), Vector2(w - 56.0, div_y), div_col, 2.0, true)

		var rad_split: float = minf(w * 0.32, half_h * 0.68)
		var center_a: Vector2 = Vector2(w * 0.5, top_pad + half_h * 0.5)
		var center_b: Vector2 = Vector2(w * 0.5, div_y + half_h * 0.5)
		_draw_bank_polygon("A", ba, center_a, rad_split, primary_col, secondary_col, perf_mode)
		_draw_bank_polygon("B", bb, center_b, rad_split, primary_col, secondary_col, perf_mode)


func _draw_bank_polygon(
	bank_id: String,
	bank: BankState,
	center: Vector2,
	radius: float,
	primary_col: Color,
	secondary_col: Color,
	perf_mode: bool
) -> void:
	var sides: int = clampi(bank.subdivision, 1, MAX_SIDES)
	var st: Dictionary = _bank_states[bank_id]
	var intro: float = _ease_out_cubic(float(st["intro_progress"]))
	var fill_glow: float = float(st["fill_glow"])
	var fill_strong: bool = bool(st["fill_strong"])
	var step_idx: int = int(st["step_idx"])
	var edges: Array = st["edges"]
	var v_glows: Array = st["vertex_glows"]

	var is_bank_focus: bool = (not chain_router.bank_b.enabled) or (_active_bank_id == bank_id)
	var rest_stroke: Color = primary_col
	rest_stroke.a = 0.50 if is_bank_focus else 0.30

	var inner_guide: Color = secondary_col.lerp(primary_col, 0.5)
	inner_guide.a = 0.14 if is_bank_focus else 0.08

	var fill_tint: Color = secondary_col if fill_strong else primary_col

	if sides == 1:
		_draw_circle_mode(center, radius, intro, rest_stroke, inner_guide, primary_col, secondary_col, fill_tint, fill_glow, edges[0], float(v_glows[0]), perf_mode)
	elif sides == 2:
		_draw_binode_mode(center, radius, intro, rest_stroke, inner_guide, primary_col, secondary_col, fill_tint, fill_glow, edges, v_glows, perf_mode)
	else:
		_draw_polygon_mode(sides, center, radius, intro, rest_stroke, inner_guide, primary_col, secondary_col, fill_tint, fill_glow, edges, v_glows, perf_mode)

# Clean center bank + step readout
	var font: Font = LocaleManager.get_ui_font()
	if font != null:
		var lbl_col: Color = primary_col.lightened(0.22)
		lbl_col.a = 0.90 if is_bank_focus else 0.52
		var bank_title: String = "%s %s" % [LocaleManager.t("bank", "BANK"), bank_id]
		var sub_line: String = "%s %d/%d  |  %s" % [
			LocaleManager.t("step", "STEP"),
			clampi(step_idx + 1, 1, bank.step_count),
			bank.step_count,
			bank.get_subdivision_label()
		]
		draw_string(font, Vector2(center.x - 240.0, center.y - 10.0), bank_title, HORIZONTAL_ALIGNMENT_CENTER, 480.0, 38, lbl_col)
		var sub_col: Color = secondary_col.lightened(0.18)
		sub_col.a = 0.80 if is_bank_focus else 0.45
		draw_string(font, Vector2(center.x - 240.0, center.y + 30.0), sub_line, HORIZONTAL_ALIGNMENT_CENTER, 480.0, 26, sub_col)

func _draw_circle_mode(
	center: Vector2,
	radius: float,
	intro: float,
	rest_stroke: Color,
	inner_guide: Color,
	primary_col: Color,
	secondary_col: Color,
	fill_tint: Color,
	fill_glow: float,
	edge: Dictionary,
	v_glow: float,
	perf_mode: bool
) -> void:
	# Subtle idle fill + BPM-scaled pulse wash
	draw_circle(center, radius, Color(primary_col.r, primary_col.g, primary_col.b, 0.045))
	if fill_glow > 0.005:
		draw_circle(center, radius, Color(fill_tint.r, fill_tint.g, fill_tint.b, 0.22 * fill_glow))

	# Resting circle wireframe with intro sketch-in from 12 o'clock clockwise
	var start_a: float = -PI * 0.5
	var intro_span: float = TAU * intro
	if intro_span > 0.01:
		var segs: int = maxi(int(ceil(intro * 72.0)), 12)
		draw_arc(center, radius, start_a, start_a + intro_span, segs, rest_stroke, 2.8, true)
		draw_arc(center, radius * 0.86, start_a, start_a + intro_span, segs, inner_guide, 1.3, true)
		if intro < 0.995:
			var tip_a: float = start_a + intro_span
			var tip_pt: Vector2 = center + Vector2(cos(tip_a), sin(tip_a)) * radius
			draw_circle(tip_pt, 4.5, rest_stroke.lightened(0.4))

	# Active animated sweep arc clockwise from 12 o'clock
	var g: float = float(edge["glow"])
	if g > 0.005:
		var eased_p: float = _ease_out_cubic(float(edge["progress"]))
		var span: float = TAU * eased_p
		var beam_col: Color = secondary_col.lightened(0.22) if bool(edge["strong"]) else primary_col.lightened(0.25)
		if span > 0.01:
			var segs: int = maxi(int(ceil(eased_p * 72.0)), 10)
			if not perf_mode:
				var halo: Color = Color(beam_col.r, beam_col.g, beam_col.b, 0.28 * g)
				draw_arc(center, radius, start_a, start_a + span, segs, halo, 10.0 + g * 4.0, true)
			var core: Color = Color(beam_col.r, beam_col.g, beam_col.b, clampf(g * 1.15, 0.0, 1.0))
			draw_arc(center, radius, start_a, start_a + span, segs, core, 4.0 + g * 2.2, true)
			if eased_p < 0.995:
				var tip_a: float = start_a + span
				var tip_pt: Vector2 = center + Vector2(cos(tip_a), sin(tip_a)) * radius
				draw_circle(tip_pt, 7.5 + g * 3.0, Color(beam_col.r, beam_col.g, beam_col.b, 0.45 * g))
				draw_circle(tip_pt, 3.6, Color(1.0, 1.0, 1.0, 0.92 * g))

	# Top 12 o'clock node
	var top_pt: Vector2 = center + Vector2(0.0, -radius)
	var node_col: Color = (secondary_col if bool(edge["strong"]) else primary_col).lightened(0.28)
	if v_glow > 0.01 and not perf_mode:
		draw_circle(top_pt, 12.0 + v_glow * 7.0, Color(node_col.r, node_col.g, node_col.b, 0.30 * v_glow))
	draw_circle(top_pt, 6.0 + v_glow * 5.0, rest_stroke.lerp(node_col, v_glow))


func _draw_binode_mode(
	center: Vector2,
	radius: float,
	intro: float,
	rest_stroke: Color,
	inner_guide: Color,
	primary_col: Color,
	secondary_col: Color,
	fill_tint: Color,
	fill_glow: float,
	edges: Array,
	v_glows: Array,
	perf_mode: bool
) -> void:
	draw_circle(center, radius, Color(primary_col.r, primary_col.g, primary_col.b, 0.045))
	if fill_glow > 0.005:
		draw_circle(center, radius, Color(fill_tint.r, fill_tint.g, fill_tint.b, 0.20 * fill_glow))

	var start_a: float = -PI * 0.5
	var intro_span: float = TAU * intro
	if intro_span > 0.01:
		var segs: int = maxi(int(ceil(intro * 72.0)), 12)
		draw_arc(center, radius, start_a, start_a + intro_span, segs, rest_stroke, 2.8, true)
		draw_arc(center, radius * 0.86, start_a, start_a + intro_span, segs, inner_guide, 1.2, true)

	var top_pt: Vector2 = center + Vector2(0.0, -radius)
	var bot_pt: Vector2 = center + Vector2(0.0, radius)
	var chord_col: Color = rest_stroke
	chord_col.a *= 0.42
	draw_line(top_pt, top_pt.lerp(bot_pt, intro), chord_col, 1.6, true)

	# Half 0: 12 o'clock -> 6 o'clock (clockwise right arc); Half 1: 6 o'clock -> 12 o'clock (clockwise left arc)
	for i: int in range(2):
		var e: Dictionary = edges[i]
		var g: float = float(e["glow"])
		if g <= 0.005:
			continue
		var eased_p: float = _ease_out_cubic(float(e["progress"]))
		var half_start: float = -PI * 0.5 + float(i) * PI
		var span: float = PI * eased_p
		var beam_col: Color = secondary_col.lightened(0.22) if bool(e["strong"]) else primary_col.lightened(0.25)
		if span > 0.01:
			var segs: int = maxi(int(ceil(eased_p * 36.0)), 8)
			if not perf_mode:
				draw_arc(center, radius, half_start, half_start + span, segs, Color(beam_col.r, beam_col.g, beam_col.b, 0.28 * g), 10.0 + g * 4.0, true)
			draw_arc(center, radius, half_start, half_start + span, segs, Color(beam_col.r, beam_col.g, beam_col.b, clampf(g * 1.15, 0.0, 1.0)), 4.0 + g * 2.2, true)
			if eased_p < 0.995:
				var tip_a: float = half_start + span
				var tip_pt: Vector2 = center + Vector2(cos(tip_a), sin(tip_a)) * radius
				draw_circle(tip_pt, 7.0 + g * 3.0, Color(beam_col.r, beam_col.g, beam_col.b, 0.45 * g))
				draw_circle(tip_pt, 3.4, Color(1.0, 1.0, 1.0, 0.92 * g))

	var node_pts: Array[Vector2] = [top_pt, bot_pt]
	for i: int in range(2):
		var vg: float = float(v_glows[i])
		var ncol: Color = secondary_col.lightened(0.25) if (i == 0 and bool(edges[0]["strong"])) else primary_col.lightened(0.25)
		if vg > 0.01 and not perf_mode:
			draw_circle(node_pts[i], 13.0 + vg * 7.0, Color(ncol.r, ncol.g, ncol.b, 0.30 * vg))
		draw_circle(node_pts[i], 7.0 + vg * 5.0, rest_stroke.lerp(ncol, vg))


func _draw_polygon_mode(
	sides: int,
	center: Vector2,
	radius: float,
	intro: float,
	rest_stroke: Color,
	inner_guide: Color,
	primary_col: Color,
	secondary_col: Color,
	fill_tint: Color,
	fill_glow: float,
	edges: Array,
	v_glows: Array,
	perf_mode: bool
) -> void:
	var pts: PackedVector2Array = _compute_vertices(sides, center, radius)
	var inner_pts: PackedVector2Array = _compute_vertices(sides, center, radius * 0.86)

	# Subtle idle tint + BPM-scaled interior flash
	draw_colored_polygon(pts, Color(primary_col.r, primary_col.g, primary_col.b, 0.045 * intro))
	if fill_glow > 0.005:
		draw_colored_polygon(pts, Color(fill_tint.r, fill_tint.g, fill_tint.b, 0.22 * fill_glow))

	# Inner concentric guide wireframe
	if intro >= 0.995:
		var inner_closed: PackedVector2Array = inner_pts.duplicate()
		inner_closed.append(inner_pts[0])
		draw_polyline(inner_closed, inner_guide, 1.3, true)

	# Resting outer polygon wireframe (with clockwise sketch-in from top-left vertex on open/morph)
	if intro >= 0.995:
		var closed: PackedVector2Array = pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, rest_stroke, 2.8, true)
	else:
		var total_f: float = intro * float(sides)
		var full_segs: int = int(floor(total_f))
		var partial: float = total_f - float(full_segs)
		for i: int in range(mini(full_segs, sides)):
			draw_line(pts[i], pts[(i + 1) % sides], rest_stroke, 2.8, true)
		if full_segs < sides and partial > 0.005:
			var p0: Vector2 = pts[full_segs]
			var p1: Vector2 = pts[(full_segs + 1) % sides]
			var tip: Vector2 = p0.lerp(p1, partial)
			draw_line(p0, tip, rest_stroke.lightened(0.25), 3.0, true)
			draw_circle(tip, 4.5, rest_stroke.lightened(0.45))

	# Active animated edges (each takes a fraction of a second to sketch clockwise, then fades with BPM)
	for i: int in range(sides):
		var e: Dictionary = edges[i]
		var g: float = float(e["glow"])
		if g <= 0.005:
			continue
		var eased_p: float = _ease_out_cubic(float(e["progress"]))
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[(i + 1) % sides]
		var tip: Vector2 = p0.lerp(p1, eased_p)
		var beam_col: Color = secondary_col.lightened(0.22) if bool(e["strong"]) else primary_col.lightened(0.25)

		if not perf_mode:
			var halo: Color = Color(beam_col.r, beam_col.g, beam_col.b, 0.30 * g)
			draw_line(p0, tip, halo, 10.0 + g * 4.0, true)
		var core: Color = Color(beam_col.r, beam_col.g, beam_col.b, clampf(g * 1.15, 0.0, 1.0))
		draw_line(p0, tip, core, 4.2 + g * 2.4, true)

		# Bright leading spark dot while the line is actively drawing
		if eased_p < 0.995:
			draw_circle(tip, 7.0 + g * 3.0, Color(beam_col.r, beam_col.g, beam_col.b, 0.48 * g))
			draw_circle(tip, 3.5, Color(1.0, 1.0, 1.0, 0.95 * g))

	# Corner vertices
	for i: int in range(sides):
		if intro < 0.995 and float(i) > intro * float(sides):
			continue
		var vg: float = float(v_glows[i])
		var is_strong_v: bool = (i == 0 and bool(edges[0]["strong"]))
		var v_col: Color = secondary_col.lightened(0.25) if is_strong_v else primary_col.lightened(0.25)
		if vg > 0.01 and not perf_mode:
			draw_circle(pts[i], 11.0 + vg * 6.0, Color(v_col.r, v_col.g, v_col.b, 0.30 * vg))
		draw_circle(pts[i], 5.5 + vg * 5.0, rest_stroke.lerp(v_col, vg))


func _compute_vertices(sides: int, center: Vector2, radius: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	pts.resize(sides)
	for i: int in range(sides):
		# Horizontal flat edge on top, index 0 = top-left vertex, advancing clockwise
		var angle: float = -PI * 0.5 - (PI / float(sides)) + float(i) * (TAU / float(sides))
		pts[i] = center + Vector2(cos(angle), sin(angle)) * radius
	return pts
