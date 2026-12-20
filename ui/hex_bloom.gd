class_name HexBloom
extends Control

## Synaptic Hexagon UI controller: center hex collapses (R=160 -> R=76) and springs
## 6 option petals (R=68) outward along edge normals with an exact 18px synapse gap.

@export var tick_engine: TickEngine
@export var click_player: ClickPlayer
@export var chain_router: ChainRouter
@export var sequencer_strip: SequencerStrip
<<<<<<< Updated upstream
=======
@export var options_drawer: OptionsDrawer
@export var agent_observer: AgentObserver
@export var focus_view: FocusView
@export var background_rect: ColorRect
>>>>>>> Stashed changes

const COLLAPSED_RADIUS: float = 160.0
const EXPANDED_CENTER_RADIUS: float = 76.0
const PETAL_RADIUS: float = 68.0
const SYNAPSE_GAP: float = 18.0
const PETAL_ANGLES_DEG: Array[float] = [270.0, 330.0, 30.0, 90.0, 150.0, 210.0]

enum DrawerMode { NONE, BPM, BANK_A, BANK_B, VOICES }

var _is_expanded: bool = false
var _drawer_mode: DrawerMode = DrawerMode.NONE
var _bloom_tween: Tween
var _drag_bpm_accum: float = 0.0

var _status_label: Label
var _center_hex: HexButton
var _petals: Array[HexButton] = []

var _petal_bpm: HexButton
var _petal_bank_a: HexButton
var _petal_bank_b: HexButton
var _petal_play: HexButton
var _petal_voices: HexButton
var _petal_focus: HexButton

var _bpm_drawer: Control
var _bpm_buttons: Array[HexButton] = []

var _voices_drawer: Control
var _btn_voice_a: HexButton
var _btn_voice_b: HexButton


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	if tick_engine == null:
		tick_engine = get_node_or_null("../TickEngine") as TickEngine
	if click_player == null:
		click_player = get_node_or_null("../ClickPlayer") as ClickPlayer
	if chain_router == null:
		chain_router = get_node_or_null("../ChainRouter") as ChainRouter
	if sequencer_strip == null:
		sequencer_strip = get_node_or_null("../SequencerStrip") as SequencerStrip
<<<<<<< Updated upstream
=======
	if options_drawer == null:
		options_drawer = get_node_or_null("../OptionsDrawer") as OptionsDrawer
	if agent_observer == null:
		agent_observer = get_node_or_null("../AgentObserver") as AgentObserver
	if focus_view == null:
		focus_view = get_node_or_null("../FocusView") as FocusView
	if background_rect == null:
		background_rect = get_node_or_null("../Background") as ColorRect
>>>>>>> Stashed changes

	_build_ui()
	_connect_engine_signals()
	resized.connect(_layout_static)
	_layout_static()
	_refresh_labels()

	if sequencer_strip != null:
		sequencer_strip.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_SPACE:
			if tick_engine != null:
				tick_engine.toggle()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	_status_label = Label.new()
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 16)
	_status_label.add_theme_color_override("font_color", Color(0.22, 0.95, 0.42, 0.85))
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_status_label)

	_center_hex = HexButton.new()
	_center_hex.radius = COLLAPSED_RADIUS
	_center_hex.line_width = 2.8
	_center_hex.primary_font_size = 34
	_center_hex.secondary_font_size = 14
	_center_hex.show_inner_ring = true
	_center_hex.pressed.connect(_toggle_bloom)
	_center_hex.right_clicked.connect(_on_play_pressed)
	add_child(_center_hex)

	_petal_bpm = _make_petal("90", "BPM / TAP")
	_petal_bpm.enable_vertical_drag = true
	_petal_bpm.pressed.connect(_on_bpm_petal_pressed)
	_petal_bpm.dragged_y.connect(_on_bpm_dragged)
	_petal_bpm.scrolled.connect(_on_bpm_scrolled)

	_petal_bank_a = _make_petal("BANK A", "4 @ 1/4")
	_petal_bank_a.pressed.connect(_on_bank_a_pressed)

	_petal_bank_b = _make_petal("BANK B", "OFF")
	_petal_bank_b.pressed.connect(_on_bank_b_pressed)

	_petal_play = _make_petal("PLAY", "START")
	_petal_play.pressed.connect(_on_play_pressed)

	_petal_voices = _make_petal("VOICES", "WOOD/HAT")
	_petal_voices.pressed.connect(_on_voices_pressed)

	_petal_focus = _make_petal("FOCUS", "STAGE")
	_petal_focus.pressed.connect(_on_focus_pressed)

	_petals = [
		_petal_bpm,
		_petal_bank_a,
		_petal_bank_b,
		_petal_play,
		_petal_voices,
		_petal_focus
	]

	for petal: HexButton in _petals:
		petal.visible = false
		petal.modulate.a = 0.0

	_build_bpm_drawer()
	_build_voices_drawer()


func _make_petal(p_text: String, s_text: String) -> HexButton:
	var p: HexButton = HexButton.new()
	p.radius = PETAL_RADIUS
	p.primary_text = p_text
	p.secondary_text = s_text
	p.primary_font_size = 18
	p.secondary_font_size = 11
	add_child(p)
	return p


func _build_bpm_drawer() -> void:
	_bpm_drawer = Control.new()
	_bpm_drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bpm_drawer.visible = false
	add_child(_bpm_drawer)

	var specs: Array[Array] = [
		["-5", "BPM", -5.0],
		["-1", "BPM", -1.0],
		["TAP", "TEMPO", 0.0],
		["+1", "BPM", 1.0],
		["+5", "BPM", 5.0]
	]
	for item: Array in specs:
		var b: HexButton = HexButton.new()
		b.radius = 46.0 if item[0] == "TAP" else 38.0
		b.primary_text = String(item[0])
		b.secondary_text = String(item[1])
		b.primary_font_size = 17
		b.secondary_font_size = 10
		var delta_bpm: float = float(item[2])
		if is_zero_approx(delta_bpm):
			b.show_inner_ring = true
			b.pressed.connect(_on_tap_tempo)
		else:
			b.pressed.connect(func() -> void: _nudge_bpm(delta_bpm))
		_bpm_drawer.add_child(b)
		_bpm_buttons.append(b)


func _build_voices_drawer() -> void:
	_voices_drawer = Control.new()
	_voices_drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_voices_drawer.visible = false
	add_child(_voices_drawer)

	_btn_voice_a = HexButton.new()
	_btn_voice_a.radius = 62.0
	_btn_voice_a.primary_font_size = 18
	_btn_voice_a.secondary_font_size = 12
	_btn_voice_a.show_inner_ring = true
	_btn_voice_a.pressed.connect(_on_cycle_voice_a)
	_voices_drawer.add_child(_btn_voice_a)

	_btn_voice_b = HexButton.new()
	_btn_voice_b.radius = 62.0
	_btn_voice_b.primary_font_size = 18
	_btn_voice_b.secondary_font_size = 12
	_btn_voice_b.pressed.connect(_on_cycle_voice_b)
	_voices_drawer.add_child(_btn_voice_b)


func _connect_engine_signals() -> void:
	if tick_engine != null:
		tick_engine.tempo_changed.connect(func(_new_bpm: float) -> void: _refresh_labels())
		tick_engine.playback_changed.connect(func(_running: bool) -> void: _refresh_labels())
	if chain_router != null:
		chain_router.step_fired.connect(_on_step_fired)
		chain_router.pattern_changed.connect(_refresh_labels)


func _get_bloom_center() -> Vector2:
	var w: float = maxf(size.x, 720.0)
	var h: float = maxf(size.y, 1280.0)
	var cy: float = minf(h * 0.36, 440.0) if _is_expanded else h * 0.46
	return Vector2(w * 0.5, cy)


func _get_petal_target(index: int, origin: Vector2) -> Vector2:
	var dist: float = HexButton.apothem(EXPANDED_CENTER_RADIUS) + HexButton.apothem(PETAL_RADIUS) + SYNAPSE_GAP
	var rad: float = deg_to_rad(PETAL_ANGLES_DEG[index])
	return origin + Vector2(cos(rad), sin(rad)) * dist


func _layout_static() -> void:
	var w: float = maxf(size.x, 720.0)
	var h: float = maxf(size.y, 1280.0)
	var cx: float = w * 0.5

	_status_label.position = Vector2(0.0, 38.0)
	_status_label.size = Vector2(w, 28.0)

	var origin: Vector2 = _get_bloom_center()
	_center_hex.center_pos = origin
	if _is_expanded:
		for i: int in range(_petals.size()):
			_petals[i].center_pos = _get_petal_target(i, origin)
	else:
		for petal: HexButton in _petals:
			petal.center_pos = origin

	var drawer_y: float = maxf(h - 260.0, 820.0)
	var bpm_xs: Array[float] = [-206.0, -110.0, 0.0, 110.0, 206.0]
	for i: int in range(_bpm_buttons.size()):
		_bpm_buttons[i].center_pos = Vector2(cx + bpm_xs[i], drawer_y)

	_btn_voice_a.center_pos = Vector2(cx - 96.0, drawer_y)
	_btn_voice_b.center_pos = Vector2(cx + 96.0, drawer_y)


func _toggle_bloom() -> void:
	_is_expanded = not _is_expanded
	if _bloom_tween != null and _bloom_tween.is_valid():
		_bloom_tween.kill()

	var target_origin: Vector2 = _get_bloom_center()
	_bloom_tween = create_tween().set_parallel(true)

	if _is_expanded:
		_center_hex.primary_font_size = 22
		_center_hex.secondary_font_size = 11
		_bloom_tween.tween_property(_center_hex, "radius", EXPANDED_CENTER_RADIUS, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_bloom_tween.tween_property(_center_hex, "center_pos", target_origin, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

		for i: int in range(_petals.size()):
			var p: HexButton = _petals[i]
			p.visible = true
			p.radius = 16.0
			p.center_pos = target_origin
			p.modulate.a = 0.0
			var dest: Vector2 = _get_petal_target(i, target_origin)
			_bloom_tween.tween_property(p, "center_pos", dest, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_bloom_tween.tween_property(p, "radius", PETAL_RADIUS, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_bloom_tween.tween_property(p, "modulate:a", 1.0, 0.20)

		_set_drawer(DrawerMode.BANK_A)
	else:
		_set_drawer(DrawerMode.NONE)
		_center_hex.primary_font_size = 34
		_center_hex.secondary_font_size = 14
		_bloom_tween.tween_property(_center_hex, "radius", COLLAPSED_RADIUS, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_bloom_tween.tween_property(_center_hex, "center_pos", target_origin, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

		for p: HexButton in _petals:
			_bloom_tween.tween_property(p, "center_pos", target_origin, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_bloom_tween.tween_property(p, "radius", 16.0, 0.20)
			_bloom_tween.tween_property(p, "modulate:a", 0.0, 0.18)

		_bloom_tween.chain().tween_callback(_hide_petals_if_collapsed)

	_refresh_labels()


func _hide_petals_if_collapsed() -> void:
	if not _is_expanded:
		for p: HexButton in _petals:
			p.visible = false


func _set_drawer(mode: DrawerMode) -> void:
	_drawer_mode = mode
	_bpm_drawer.visible = (mode == DrawerMode.BPM)
	_voices_drawer.visible = (mode == DrawerMode.VOICES)
	if sequencer_strip != null:
		if mode == DrawerMode.BANK_A:
			sequencer_strip.show_bank("A")
		elif mode == DrawerMode.BANK_B:
			sequencer_strip.show_bank("B")
		else:
			sequencer_strip.visible = false

	_petal_bpm.is_selected = (mode == DrawerMode.BPM)
	_petal_bank_a.is_selected = (mode == DrawerMode.BANK_A)
	_petal_bank_b.is_selected = (mode == DrawerMode.BANK_B)
	_petal_voices.is_selected = (mode == DrawerMode.VOICES)


func _refresh_labels() -> void:
	var bpm_int: int = int(round(tick_engine.bpm)) if tick_engine != null else 90
	var running: bool = tick_engine.is_running() if tick_engine != null else false

	if _is_expanded:
		_center_hex.primary_text = str(bpm_int)
		_center_hex.secondary_text = "CLOSE"
	else:
		_center_hex.primary_text = "%d BPM" % bpm_int
		_center_hex.secondary_text = "RUNNING · TAP MENU" if running else "STOPPED · TAP MENU"

	_petal_bpm.primary_text = str(bpm_int)
	_petal_bpm.secondary_text = "BPM · DRAG"

	_petal_play.primary_text = "STOP" if running else "PLAY"
	_petal_play.secondary_text = "ACTIVE" if running else "IDLE"
	_petal_play.is_selected = running

	if chain_router != null:
		var ba: BankState = chain_router.bank_a
		var bb: BankState = chain_router.bank_b
		_petal_bank_a.primary_text = "BANK A"
		_petal_bank_a.secondary_text = "%d @ %s" % [ba.step_count, ba.get_subdivision_label()]

		_petal_bank_b.primary_text = "BANK B"
		_petal_bank_b.secondary_text = ("%d @ %s" % [bb.step_count, bb.get_subdivision_label()]) if bb.enabled else "OFF"
		_petal_bank_b.is_dimmed = not bb.enabled and (_drawer_mode != DrawerMode.BANK_B)

<<<<<<< Updated upstream
		_petal_blackout.primary_text = chain_router.get_blackout_ratio_text()
		var phase_tag: String = chain_router.get_current_phase().left(3).to_upper()
		_petal_blackout.secondary_text = "WIN · %s" % phase_tag
=======
		var phase_tag: String = _phase_label(chain_router.get_current_phase())
		_petal_focus.primary_text = LocaleManager.t("focus", "FOCUS")
		_petal_focus.secondary_text = "%s - %s" % [chain_router.get_blackout_ratio_text(), phase_tag]
>>>>>>> Stashed changes

		var meter_summary: String = "A:%d(%s)" % [ba.step_count, ba.get_subdivision_label()]
		if bb.enabled:
			meter_summary += " + B:%d(%s)" % [bb.step_count, bb.get_subdivision_label()]
		_status_label.text = "EL TIEMPO  |  %s  |  %s" % [meter_summary, phase_tag]

	if click_player != null:
		var va: String = click_player.get_voice_name(click_player.sound_a_voice)
		var vb: String = click_player.get_voice_name(click_player.sound_b_voice)
		_petal_voices.primary_text = "VOICES"
		_petal_voices.secondary_text = "%s / %s" % [va, vb]
		_btn_voice_a.primary_text = va
		_btn_voice_a.secondary_text = "SOUND A"
		_btn_voice_b.primary_text = vb
		_btn_voice_b.secondary_text = "SOUND B"


func _on_bpm_petal_pressed() -> void:
	if _drawer_mode == DrawerMode.BPM:
		_on_tap_tempo()
	else:
		_set_drawer(DrawerMode.BPM)


func _on_bpm_dragged(delta_y: float) -> void:
	if tick_engine == null:
		return
	_drag_bpm_accum -= delta_y * 0.35
	if absf(_drag_bpm_accum) >= 1.0:
		var steps: float = floorf(_drag_bpm_accum) if _drag_bpm_accum > 0.0 else ceilf(_drag_bpm_accum)
		_drag_bpm_accum -= steps
		tick_engine.bpm += steps


func _on_bpm_scrolled(direction: int) -> void:
	_nudge_bpm(float(direction))


func _nudge_bpm(amount: float) -> void:
	if tick_engine != null:
		tick_engine.bpm += amount


func _on_tap_tempo() -> void:
	if tick_engine != null:
		tick_engine.register_tap()
		_petal_bpm.trigger_pulse(0.9, 0.16)


func _on_bank_a_pressed() -> void:
	_set_drawer(DrawerMode.BANK_A)


func _on_bank_b_pressed() -> void:
	_set_drawer(DrawerMode.BANK_B)
	_refresh_labels()


func _on_play_pressed() -> void:
	if tick_engine != null:
		tick_engine.toggle()


func _on_voices_pressed() -> void:
	_set_drawer(DrawerMode.VOICES)


func _on_focus_pressed() -> void:
	_petal_focus.trigger_pulse(0.9, 0.16)
	if focus_view != null:
		focus_view.open_focus()


func _on_cycle_voice_a() -> void:
	if click_player != null:
		click_player.cycle_sound_a()
		_btn_voice_a.trigger_pulse(0.9, 0.16)
		_refresh_labels()


func _on_cycle_voice_b() -> void:
	if click_player != null:
		click_player.cycle_sound_b()
		_btn_voice_b.trigger_pulse(0.9, 0.16)
		_refresh_labels()


func _on_step_fired(bank_id: String, step_idx: int, voice: int, show_visual: bool, phase: String) -> void:
<<<<<<< Updated upstream
	var phase_tag: String = phase.left(3).to_upper()
	_petal_blackout.secondary_text = "WIN · %s" % phase_tag
=======
	var phase_tag: String = _phase_label(phase)
	_petal_focus.secondary_text = "%s - %s" % [chain_router.get_blackout_ratio_text(), phase_tag]

	if agent_observer != null:
		var bpm_val: float = tick_engine.bpm if tick_engine != null else 90.0
		agent_observer.set_agent_snapshot("Bank %s | Step %d | Phase %s | %.1f BPM" % [bank_id, step_idx + 1, phase_tag, bpm_val])
>>>>>>> Stashed changes

	if not show_visual:
		return

	var intensity: float = 1.0 if voice == BankState.VoiceSlot.SOUND_A else 0.65
	_center_hex.trigger_pulse(intensity, 0.22)
	if not _is_expanded:
		_center_hex.secondary_text = "%s · STEP %d  [%s]" % [bank_id, step_idx + 1, phase_tag]
	else:
		if bank_id == "A":
			_petal_bank_a.trigger_pulse(intensity * 0.75, 0.18)
		else:
			_petal_bank_b.trigger_pulse(intensity * 0.75, 0.18)