extends CanvasLayer
class_name OptionsDrawer

## Decoupled Options Drawer:
## - Master Prioritize Performance toggle & Subtle Animations switch
## - Glitch Trigger Mode (OFF / TOUCH_ONLY / CONTINUOUS) + 4 independent math glitch toggles
## - 16 Theme Slots (8 Factory + 8 User-Editable Dual-Color slots)
## - Explicit Language Picker (10 Supported + Arabic WIP) with live Endonym + Motto preview
## - Toggle for AgentObserver Performance & Telemetry HUD

signal closed()
signal locale_selected(code: String)

const LANG_PREVIEWS_PATH: String = "res://data/language_previews.json"

var _backdrop: ColorRect
var _panel: PanelContainer
var _perf_check: CheckButton
var _anim_check: CheckButton
var _debug_check: CheckButton
var _glitch_mode_opt: OptionButton
var _glitch_checks: Dictionary = {}

var _theme_list: VBoxContainer
var _theme_desc_label: Label
var _custom_editor_box: VBoxContainer
var _primary_picker: ColorPickerButton
var _secondary_picker: ColorPickerButton

var _lang_preview_title: Label
var _lang_preview_body: Label
var _lang_buttons: Dictionary = {}
var _lang_data: Dictionary = {}


func _ready() -> void:
    layer = 20
    visible = false
    _load_language_previews()
    _build_ui()

    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null:
        tm.theme_changed.connect(_refresh_state)
        tm.display_settings_changed.connect(_refresh_state)
    _refresh_state()


func open_drawer() -> void:
    _refresh_state()
    visible = true


func close_drawer() -> void:
    visible = false
    closed.emit()


func _load_language_previews() -> void:
    if not FileAccess.file_exists(LANG_PREVIEWS_PATH):
        return
    var f: FileAccess = FileAccess.open(LANG_PREVIEWS_PATH, FileAccess.READ)
    if f == null:
        return
    var parsed: Variant = JSON.parse_string(f.get_as_text())
    if parsed is Dictionary:
        _lang_data = parsed


func _build_ui() -> void:
    _backdrop = ColorRect.new()
    _backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
    _backdrop.color = Color(0.0, 0.0, 0.0, 0.78)
    _backdrop.gui_input.connect(_on_backdrop_input)
    add_child(_backdrop)

    var margin: MarginContainer = MarginContainer.new()
    margin.set_anchors_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 20)
    margin.add_theme_constant_override("margin_right", 20)
    margin.add_theme_constant_override("margin_top", 28)
    margin.add_theme_constant_override("margin_bottom", 28)
    add_child(margin)

    _panel = PanelContainer.new()
    margin.add_child(_panel)

    var root_vbox: VBoxContainer = VBoxContainer.new()
    root_vbox.add_theme_constant_override("separation", 10)
    _panel.add_child(root_vbox)

    # Header bar
    var header: HBoxContainer = HBoxContainer.new()
    root_vbox.add_child(header)

    var title_lbl: Label = Label.new()
    title_lbl.text = "OPTIONS // DISPLAY, FX & LOCALE"
    title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title_lbl)

    var close_btn: Button = Button.new()
    close_btn.text = "CLOSE [X]"
    close_btn.pressed.connect(close_drawer)
    header.add_child(close_btn)

    root_vbox.add_child(HSeparator.new())

    var scroll: ScrollContainer = ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    root_vbox.add_child(scroll)

    var body: VBoxContainer = VBoxContainer.new()
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    body.add_theme_constant_override("separation", 12)
    scroll.add_child(body)

    # --- SECTION 1: PERFORMANCE & DEBUG OVERLAY ---
    var perf_hdr: Label = Label.new()
    perf_hdr.text = "1. PERFORMANCE & DIAGNOSTICS"
    body.add_child(perf_hdr)

    _perf_check = CheckButton.new()
    _perf_check.text = "Prioritize Performance (Disable All Shaders, Glitches & Pulses)"
    _perf_check.toggled.connect(_on_perf_toggled)
    body.add_child(_perf_check)

    _anim_check = CheckButton.new()
    _anim_check.text = "Subtle Hex Beat Pulses"
    _anim_check.toggled.connect(_on_anim_toggled)
    body.add_child(_anim_check)

    _debug_check = CheckButton.new()
    _debug_check.text = "Show AgentObserver Performance & Telemetry HUD"
    _debug_check.toggled.connect(_on_debug_toggled)
    body.add_child(_debug_check)

    body.add_child(HSeparator.new())

    # --- SECTION 2: LOW-CPU MATH GLITCH FX ---
    var glitch_hdr: Label = Label.new()
    glitch_hdr.text = "2. GLITCH FX ENGINE (LOW-CPU MATH)"
    body.add_child(glitch_hdr)

    var mode_row: HBoxContainer = HBoxContainer.new()
    body.add_child(mode_row)

    var mode_lbl: Label = Label.new()
    mode_lbl.text = "Trigger Mode: "
    mode_row.add_child(mode_lbl)

    _glitch_mode_opt = OptionButton.new()
    _glitch_mode_opt.add_item("Off", 0)
    _glitch_mode_opt.add_item("On Touch / Tap Only (Recommended)", 1)
    _glitch_mode_opt.add_item("Continuous During Use", 2)
    _glitch_mode_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _glitch_mode_opt.item_selected.connect(_on_glitch_mode_selected)
    mode_row.add_child(_glitch_mode_opt)

    var glitch_defs: Array[Array] = [
        ["scanline", "Scanline Sweep (Animated CRT raster beam)"],
        ["radiation", "Phosphor Radiation (Radial background glow)"],
        ["chromatic", "Chromatic Split (Primary/Secondary edge offset)"],
        ["jitter", "Vector Jitter (Horizontal scanline micro-tear)"]
    ]
    for entry: Array in glitch_defs:
        var key: String = String(entry[0])
        var cb: CheckButton = CheckButton.new()
        cb.text = String(entry[1])
        cb.toggled.connect(_on_glitch_type_toggled.bind(key))
        body.add_child(cb)
        _glitch_checks[key] = cb

    body.add_child(HSeparator.new())

    # --- SECTION 3: 16 DUAL-COLOR THEME SLOTS ---
    var theme_hdr: Label = Label.new()
    theme_hdr.text = "3. DUAL-COLOR THEMES (8 PRESETS + 8 CUSTOM)"
    body.add_child(theme_hdr)

    _theme_desc_label = Label.new()
    _theme_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.add_child(_theme_desc_label)

    _theme_list = VBoxContainer.new()
    _theme_list.add_theme_constant_override("separation", 4)
    body.add_child(_theme_list)

    _custom_editor_box = VBoxContainer.new()
    _custom_editor_box.visible = false
    _custom_editor_box.add_theme_constant_override("separation", 6)
    body.add_child(_custom_editor_box)

    var color_row: HBoxContainer = HBoxContainer.new()
    color_row.add_theme_constant_override("separation", 12)
    _custom_editor_box.add_child(color_row)

    var p_lbl: Label = Label.new()
    p_lbl.text = "Primary:"
    color_row.add_child(p_lbl)

    _primary_picker = ColorPickerButton.new()
    _primary_picker.custom_minimum_size = Vector2(72, 32)
    _primary_picker.edit_alpha = false
    _primary_picker.color_changed.connect(_on_custom_primary_changed)
    color_row.add_child(_primary_picker)

    var s_lbl: Label = Label.new()
    s_lbl.text = "Secondary:"
    color_row.add_child(s_lbl)

    _secondary_picker = ColorPickerButton.new()
    _secondary_picker.custom_minimum_size = Vector2(72, 32)
    _secondary_picker.edit_alpha = false
    _secondary_picker.color_changed.connect(_on_custom_secondary_changed)
    color_row.add_child(_secondary_picker)

    body.add_child(HSeparator.new())

    # --- SECTION 4: LANGUAGES & SCRIPT PREVIEW ---
    var lang_hdr: Label = Label.new()
    lang_hdr.text = "4. LANGUAGE & SCRIPT PREVIEW"
    body.add_child(lang_hdr)

    var preview_box: PanelContainer = PanelContainer.new()
    body.add_child(preview_box)

    var preview_vbox: VBoxContainer = VBoxContainer.new()
    preview_vbox.add_theme_constant_override("separation", 4)
    preview_box.add_child(preview_vbox)

    _lang_preview_title = Label.new()
    preview_vbox.add_child(_lang_preview_title)

    _lang_preview_body = Label.new()
    _lang_preview_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    preview_vbox.add_child(_lang_preview_body)

    var sup_lbl: Label = Label.new()
    sup_lbl.text = "Supported Languages:"
    body.add_child(sup_lbl)

    var sup_grid: GridContainer = GridContainer.new()
    sup_grid.columns = 2
    sup_grid.add_theme_constant_override("h_separation", 8)
    sup_grid.add_theme_constant_override("v_separation", 6)
    body.add_child(sup_grid)

    var supported_list: Array = _lang_data.get("supported", [])
    for item: Variant in supported_list:
        if item is Dictionary:
            var btn: Button = _make_lang_button(item)
            sup_grid.add_child(btn)

    var wip_lbl: Label = Label.new()
    wip_lbl.text = "In Development (WIP):"
    body.add_child(wip_lbl)

    var wip_box: VBoxContainer = VBoxContainer.new()
    body.add_child(wip_box)

    var wip_list: Array = _lang_data.get("in_development", [])
    for item: Variant in wip_list:
        if item is Dictionary:
            var btn: Button = _make_lang_button(item)
            wip_box.add_child(btn)


func _make_lang_button(entry: Dictionary) -> Button:
    var code: String = String(entry.get("code", "en"))
    var endonym: String = String(entry.get("endonym", code))
    var btn: Button = Button.new()
    btn.text = endonym
    btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    btn.toggle_mode = true
    btn.pressed.connect(_on_language_picked.bind(entry))
    _lang_buttons[code] = btn
    return btn


func _refresh_state() -> void:
    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null:
        _perf_check.set_pressed_no_signal(tm.prioritize_performance)
        _anim_check.set_pressed_no_signal(tm.subtle_animations)
        _debug_check.set_pressed_no_signal(tm.debug_hud_enabled)
        _glitch_mode_opt.select(tm.glitch_mode)

        var fx_disabled: bool = tm.prioritize_performance or tm.glitch_mode == tm.GlitchTriggerMode.OFF
        _anim_check.disabled = tm.prioritize_performance
        _glitch_mode_opt.disabled = tm.prioritize_performance

        (_glitch_checks["scanline"] as CheckButton).set_pressed_no_signal(tm.glitch_scanline_sweep)
        (_glitch_checks["radiation"] as CheckButton).set_pressed_no_signal(tm.glitch_radiation_glow)
        (_glitch_checks["chromatic"] as CheckButton).set_pressed_no_signal(tm.glitch_chromatic_split)
        (_glitch_checks["jitter"] as CheckButton).set_pressed_no_signal(tm.glitch_vector_jitter)

        for cb: Variant in _glitch_checks.values():
            if cb is CheckButton:
                (cb as CheckButton).disabled = fx_disabled

        _rebuild_theme_buttons(tm)

    var active_code: String = _get_active_locale_code()
    _update_language_preview_for_code(active_code)


func _rebuild_theme_buttons(tm: Node) -> void:
    for child: Node in _theme_list.get_children():
        child.queue_free()

    var total: int = tm.get_total_slot_count()
    for i: int in range(total):
        var p: Dictionary = tm.get_preset(i)
        var prefix: String = "[F%d] " % (i + 1) if i < 8 else "[C%d] " % (i - 7)
        var btn: Button = Button.new()
        btn.text = prefix + String(p.get("title", "Slot %d" % i))
        btn.toggle_mode = true
        btn.button_pressed = (i == tm.active_slot)
        btn.pressed.connect(_on_theme_slot_pressed.bind(i))
        _theme_list.add_child(btn)

    var active_preset: Dictionary = tm.get_preset()
    _theme_desc_label.text = "%s — %s" % [
        String(active_preset.get("title", "")),
        String(active_preset.get("description", ""))
    ]

    var is_custom: bool = tm.is_custom_slot()
    _custom_editor_box.visible = is_custom
    if is_custom:
        _primary_picker.color = tm.get_primary_color()
        _secondary_picker.color = tm.get_secondary_color()


func _get_active_locale_code() -> String:
    var lm: Node = get_node_or_null("/root/LocaleManager")
    if lm != null and "current_locale" in lm:
        return String(lm.current_locale)
    return TranslationServer.get_locale()


func _update_language_preview_for_code(code: String) -> void:
    var matched: Dictionary = {}
    for group_key: String in ["supported", "in_development"]:
        for item: Variant in _lang_data.get(group_key, []):
            if item is Dictionary and String(item.get("code", "")) == code:
                matched = item
                break
        if not matched.is_empty():
            break

    if matched.is_empty():
        var sup: Array = _lang_data.get("supported", [])
        if not sup.is_empty() and sup[0] is Dictionary:
            matched = sup[0]

    var sel_code: String = String(matched.get("code", "en"))
    for k: Variant in _lang_buttons.keys():
        var btn: Button = _lang_buttons[k]
        btn.set_pressed_no_signal(String(k) == sel_code)

    _lang_preview_title.text = "%s [%s]" % [
        String(matched.get("endonym", sel_code)),
        sel_code
    ]
    _lang_preview_body.text = String(matched.get("sample", ""))
    if bool(matched.get("rtl", false)):
        _lang_preview_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    else:
        _lang_preview_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _on_backdrop_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
        close_drawer()
    elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
        close_drawer()


func _on_perf_toggled(pressed: bool) -> void:
    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null:
        tm.set_prioritize_performance(pressed)


func _on_anim_toggled(pressed: bool) -> void:
    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null:
        tm.set_subtle_animations(pressed)


func _on_debug_toggled(pressed: bool) -> void:
    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null:
        tm.set_debug_hud_enabled(pressed)


func _on_glitch_mode_selected(index: int) -> void:
    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null:
        tm.set_glitch_mode(index)


func _on_glitch_type_toggled(_pressed: bool, glitch_key: String) -> void:
    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null:
        tm.toggle_glitch_type(glitch_key)


func _on_theme_slot_pressed(slot_idx: int) -> void:
    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null:
        tm.select_slot(slot_idx)
        tm.trigger_touch_glitch(1.0)


func _on_custom_primary_changed(col: Color) -> void:
    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null and tm.is_custom_slot():
        tm.update_custom_slot(tm.active_slot - 8, {"primary_hex": "#" + col.to_html(false)})


func _on_custom_secondary_changed(col: Color) -> void:
    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null and tm.is_custom_slot():
        tm.update_custom_slot(tm.active_slot - 8, {"secondary_hex": "#" + col.to_html(false)})


func _on_language_picked(entry: Dictionary) -> void:
    var code: String = String(entry.get("code", "en"))
    _update_language_preview_for_code(code)

    var lm: Node = get_node_or_null("/root/LocaleManager")
    if lm != null and lm.has_method("set_locale"):
        lm.set_locale(code)
    else:
        TranslationServer.set_locale(code)

    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null:
        tm.trigger_touch_glitch(0.8)
    locale_selected.emit(code)
