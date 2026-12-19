class_name SequencerStrip
extends Control

## Dynamic 2-8 step interlocking hexagonal sequencer editor for Bank A and Bank B.

@export var chain_router: ChainRouter

var _selected_bank_id: String = "A"
var _visual_edit_mode: bool = false

var _step_hexes: Array[HexButton] = []
var _btn_minus: HexButton
var _btn_plus: HexButton
var _btn_sub: HexButton
var _btn_vis_mode: HexButton
var _btn_bank_b_toggle: HexButton
var _header_label: Label


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    if chain_router == null:
        chain_router = get_node_or_null("../ChainRouter") as ChainRouter

    _build_controls()

    if chain_router != null:
        chain_router.step_fired.connect(_on_step_fired)
        chain_router.pattern_changed.connect(_refresh_all)
    LocaleManager.locale_changed.connect(func(_code: String) -> void: _refresh_all())

    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null:
        tm.theme_changed.connect(_refresh_all)
        tm.display_settings_changed.connect(_refresh_all)

    resized.connect(_layout_all)
    _rebuild_steps()
    _refresh_all()


func show_bank(bank_id: String) -> void:
    _selected_bank_id = bank_id
    visible = true
    _rebuild_steps()
    _refresh_all()


func _build_controls() -> void:
    _header_label = Label.new()
    _header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _header_label.add_theme_font_override("font", LocaleManager.get_ui_font())
    _header_label.add_theme_font_size_override("font_size", 15)
    _header_label.add_theme_color_override("font_color", Color(0.25, 1.0, 0.45, 0.9))
    _header_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_header_label)

    _btn_minus = _create_ctrl_hex("-1", "STEP", 34.0)
    _btn_minus.pressed.connect(_on_steps_minus)

    _btn_plus = _create_ctrl_hex("+1", "STEP", 34.0)
    _btn_plus.pressed.connect(_on_steps_plus)

    _btn_sub = _create_ctrl_hex("1/4", "SUB", 38.0)
    _btn_sub.pressed.connect(_on_cycle_sub)

    _btn_vis_mode = _create_ctrl_hex("VOICE", "TAP", 38.0)
    _btn_vis_mode.pressed.connect(_on_toggle_vis_mode)

    _btn_bank_b_toggle = _create_ctrl_hex("OFF", "CHAIN", 36.0)
    _btn_bank_b_toggle.pressed.connect(_on_toggle_bank_b)


func _create_ctrl_hex(p_text: String, s_text: String, r: float) -> HexButton:
    var btn: HexButton = HexButton.new()
    btn.radius = r
    btn.primary_text = p_text
    btn.secondary_text = s_text
    btn.primary_font_size = 14
    btn.secondary_font_size = 10
    add_child(btn)
    return btn


func _rebuild_steps() -> void:
    for btn: HexButton in _step_hexes:
        btn.queue_free()
    _step_hexes.clear()

    if chain_router == null:
        return
    var bank: BankState = chain_router.get_bank(_selected_bank_id)
    for i: int in range(bank.step_count):
        var cell: HexButton = HexButton.new()
        cell.radius = 40.0
        cell.primary_font_size = 18
        cell.secondary_font_size = 11
        var step_idx: int = i
        cell.pressed.connect(func() -> void: _on_step_left_tap(step_idx))
        cell.right_clicked.connect(func() -> void: _on_step_right_click(step_idx))
        add_child(cell)
        _step_hexes.append(cell)

    _layout_all()


func _layout_all() -> void:
    var w: float = maxf(size.x, 720.0)
    var cx: float = w * 0.5

    _header_label.position = Vector2(0.0, 12.0)
    _header_label.size = Vector2(w, 26.0)

    var ctrl_y: float = 88.0
    var is_bank_b: bool = (_selected_bank_id == "B")
    _btn_bank_b_toggle.visible = is_bank_b

    if is_bank_b:
        var xs: Array[float] = [-190.0, -98.0, 0.0, 98.0, 190.0]
        _btn_minus.center_pos = Vector2(cx + xs[0], ctrl_y)
        _btn_plus.center_pos = Vector2(cx + xs[1], ctrl_y)
        _btn_sub.center_pos = Vector2(cx + xs[2], ctrl_y)
        _btn_vis_mode.center_pos = Vector2(cx + xs[3], ctrl_y)
        _btn_bank_b_toggle.center_pos = Vector2(cx + xs[4], ctrl_y)
    else:
        var xs: Array[float] = [-144.0, -48.0, 48.0, 144.0]
        _btn_minus.center_pos = Vector2(cx + xs[0], ctrl_y)
        _btn_plus.center_pos = Vector2(cx + xs[1], ctrl_y)
        _btn_sub.center_pos = Vector2(cx + xs[2], ctrl_y)
        _btn_vis_mode.center_pos = Vector2(cx + xs[3], ctrl_y)

    var count: int = _step_hexes.size()
    if count == 0:
        return
    var step_r: float = 40.0
    var synapse_gap: float = 14.0
    var edge_dist: float = HexButton.apothem(step_r) * 2.0 + synapse_gap
    var dx: float = edge_dist * cos(deg_to_rad(30.0))
    var dy: float = edge_dist * sin(deg_to_rad(30.0))
    var total_span: float = float(count - 1) * dx
    var start_x: float = cx - total_span * 0.5
    var base_y: float = 232.0

    for i: int in range(count):
        var y_off: float = -dy * 0.5 if (i % 2 == 0) else dy * 0.5
        _step_hexes[i].radius = step_r
        _step_hexes[i].center_pos = Vector2(start_x + float(i) * dx, base_y + y_off)


func _refresh_all() -> void:
    if chain_router == null:
        return
    var bank: BankState = chain_router.get_bank(_selected_bank_id)
    if _step_hexes.size() != bank.step_count:
        _rebuild_steps()

    var tm: Node = get_node_or_null("/root/ThemeManager")
    var primary_col: Color = tm.get_primary_color() if tm != null else Color(0.20, 1.0, 0.40, 0.92)
    var secondary_col: Color = tm.get_secondary_color() if tm != null else Color(0.45, 1.0, 0.55, 1.0)

    var hdr_col: Color = primary_col.lightened(0.15)
    hdr_col.a = 0.90
    _header_label.add_theme_color_override("font_color", hdr_col)

    var status: String = LocaleManager.t("active", "ACTIVE") if bank.enabled else LocaleManager.t("bypassed", "BYPASSED")
    _header_label.text = "%s %s  |  %d %s  @  %s  (%s)" % [
        LocaleManager.t("bank", "BANK"),
        bank.bank_id,
        bank.step_count,
        LocaleManager.t("steps", "STEPS"),
        bank.get_subdivision_label(),
        status
    ]

    var step_tag: String = LocaleManager.t("step", "STEP")
    _btn_minus.secondary_text = step_tag
    _btn_plus.secondary_text = step_tag

    _btn_sub.primary_text = bank.get_subdivision_label()
    _btn_sub.secondary_text = LocaleManager.t("sub", "SUB")

    _btn_vis_mode.primary_text = LocaleManager.t("vis", "VIS") if _visual_edit_mode else LocaleManager.t("voice", "VOICE")
    _btn_vis_mode.secondary_text = LocaleManager.t("tap", "TAP")
    _btn_vis_mode.is_selected = _visual_edit_mode
    _btn_vis_mode.show_inner_ring = _visual_edit_mode

    _btn_bank_b_toggle.primary_text = LocaleManager.t("on", "ON") if chain_router.bank_b.enabled else LocaleManager.t("off", "OFF")
    _btn_bank_b_toggle.secondary_text = LocaleManager.t("chain", "CHAIN")
    _btn_bank_b_toggle.is_selected = chain_router.bank_b.enabled
    _btn_bank_b_toggle.is_dimmed = not chain_router.bank_b.enabled

    for i: int in range(_step_hexes.size()):
        var step: Dictionary = bank.steps[i]
        var voice: int = int(step.get("voice", BankState.VoiceSlot.OFF))
        var vis_on: bool = bool(step.get("visual", true))
        var cell: HexButton = _step_hexes[i]

        cell.primary_text = str(i + 1)
        cell.show_inner_ring = vis_on
        cell.is_dimmed = (voice == BankState.VoiceSlot.OFF)

        match voice:
            BankState.VoiceSlot.OFF:
                cell.secondary_text = "---"
                var off_col: Color = primary_col.darkened(0.45)
                off_col.a = 0.72
                cell.line_color = off_col
                cell.accent_color = secondary_col.darkened(0.45)
            BankState.VoiceSlot.SOUND_A:
                cell.secondary_text = LocaleManager.t("snd_a", "SND A")
                var snd_a_col: Color = secondary_col.lightened(0.12)
                snd_a_col.a = 1.0
                cell.line_color = snd_a_col
                cell.accent_color = primary_col
            BankState.VoiceSlot.SOUND_B:
                cell.secondary_text = LocaleManager.t("snd_b", "SND B")
                var snd_b_col: Color = primary_col
                snd_b_col.a = 0.92
                cell.line_color = snd_b_col
                cell.accent_color = secondary_col


func _on_step_left_tap(step_idx: int) -> void:
    if chain_router == null:
        return
    if _visual_edit_mode:
        chain_router.toggle_step_visual(_selected_bank_id, step_idx)
    else:
        chain_router.cycle_step_voice(_selected_bank_id, step_idx)


func _on_step_right_click(step_idx: int) -> void:
    if chain_router != null:
        chain_router.toggle_step_visual(_selected_bank_id, step_idx)


func _on_steps_minus() -> void:
    if chain_router == null:
        return
    var bank: BankState = chain_router.get_bank(_selected_bank_id)
    chain_router.set_bank_steps(_selected_bank_id, bank.step_count - 1)


func _on_steps_plus() -> void:
    if chain_router == null:
        return
    var bank: BankState = chain_router.get_bank(_selected_bank_id)
    chain_router.set_bank_steps(_selected_bank_id, bank.step_count + 1)


func _on_cycle_sub() -> void:
    if chain_router != null:
        chain_router.cycle_bank_subdivision(_selected_bank_id)


func _on_toggle_vis_mode() -> void:
    _visual_edit_mode = not _visual_edit_mode
    _refresh_all()


func _on_toggle_bank_b() -> void:
    if chain_router != null:
        chain_router.toggle_bank_b_enabled()


func _on_step_fired(bank_id: String, step_idx: int, voice: int, show_visual: bool, _phase: String) -> void:
    if not visible or not show_visual or bank_id != _selected_bank_id:
        return
    if step_idx >= 0 and step_idx < _step_hexes.size():
        var intensity: float = 1.0 if voice == BankState.VoiceSlot.SOUND_A else 0.72
        _step_hexes[step_idx].trigger_pulse(intensity, 0.24)
