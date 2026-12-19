extends Node

## Decoupled Theme, Low-CPU Glitch FX, and Performance Mode store.
## Manages 8 factory presets + 8 user-customizable dual-color slots.

signal theme_changed
signal display_settings_changed
signal glitch_impulse(intensity: float, active_mask: Dictionary)

enum GlitchTriggerMode {
    OFF = 0,
    TOUCH_ONLY = 1,
    PERIODIC = 2,
    CONTINUOUS = 3
}

const FACTORY_THEMES_PATH: String = "res://data/themes.json"
const USER_THEMES_PATH: String = "user://themes.json"
const SETTINGS_PATH: String = "user://settings.cfg"

const CUSTOM_SLOT_COUNT: int = 8
const PRIME_PERIODS: Array[int] = [2, 3, 5, 7, 11, 13, 17]
const PROBABILITY_OPTIONS: Array[int] = [25, 33, 50, 67, 75, 100]

var factory_presets: Array[Dictionary] = []
var custom_presets: Array[Dictionary] = []

var active_slot: int = 0

var prioritize_performance: bool = false
var subtle_animations: bool = true

var glitch_mode: int = GlitchTriggerMode.TOUCH_ONLY
var periodic_seconds: int = 5
var periodic_chance_pct: int = 50

var glitch_scanline_sweep: bool = true
var glitch_radiation_glow: bool = true
var glitch_chromatic_split: bool = true
var glitch_vector_jitter: bool = false

var debug_hud_enabled: bool = false

var _periodic_timer: Timer
var _periodic_accum: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
    _rng.randomize()
    _load_factory_presets()
    _load_or_init_custom_presets()
    _load_settings()

    _periodic_timer = Timer.new()
    _periodic_timer.wait_time = 0.5
    _periodic_timer.one_shot = false
    _periodic_timer.timeout.connect(_on_periodic_half_sec_tick)
    add_child(_periodic_timer)
    _sync_periodic_timer()


func _sync_periodic_timer() -> void:
    if _periodic_timer == null:
        return
    var should_run: bool = (
        not prioritize_performance
        and glitch_mode == GlitchTriggerMode.PERIODIC
        and get_active_glitch_count() > 0
    )
    if should_run:
        if _periodic_timer.is_stopped():
            _periodic_accum = 0.0
            _periodic_timer.start()
    else:
        _periodic_timer.stop()
        _periodic_accum = 0.0


func _on_periodic_half_sec_tick() -> void:
    _periodic_accum += 0.5
    if _periodic_accum + 0.001 < float(periodic_seconds):
        return
    _periodic_accum = 0.0

    var mask: Dictionary = {
        "scanline": glitch_scanline_sweep and (_rng.randi_range(1, 100) <= periodic_chance_pct),
        "radiation": glitch_radiation_glow and (_rng.randi_range(1, 100) <= periodic_chance_pct),
        "chromatic": glitch_chromatic_split and (_rng.randi_range(1, 100) <= periodic_chance_pct),
        "jitter": glitch_vector_jitter and (_rng.randi_range(1, 100) <= periodic_chance_pct)
    }
    if mask["scanline"] or mask["radiation"] or mask["chromatic"] or mask["jitter"]:
        glitch_impulse.emit(0.9, mask)


func _get_full_enabled_mask() -> Dictionary:
    return {
        "scanline": glitch_scanline_sweep,
        "radiation": glitch_radiation_glow,
        "chromatic": glitch_chromatic_split,
        "jitter": glitch_vector_jitter
    }


func _load_factory_presets() -> void:
    factory_presets.clear()
    if FileAccess.file_exists(FACTORY_THEMES_PATH):
        var f: FileAccess = FileAccess.open(FACTORY_THEMES_PATH, FileAccess.READ)
        if f != null:
            var parsed: Variant = JSON.parse_string(f.get_as_text())
            if parsed is Dictionary and parsed.has("factory_presets"):
                for item: Variant in parsed["factory_presets"]:
                    if item is Dictionary:
                        factory_presets.append(item)
    if factory_presets.is_empty():
        factory_presets.append({
            "id": "cathode_cadence",
            "title": "Cathode Cadence",
            "description": "Pure monochrome phosphor. Zero color split, maximum pocket.",
            "primary_hex": "#33FF66",
            "secondary_hex": "#33FF66",
            "crt_strength": 0.65,
            "glitch_strength": 0.35,
            "pulse_strength": 0.80
        })


func _load_or_init_custom_presets() -> void:
    custom_presets.clear()
    if FileAccess.file_exists(USER_THEMES_PATH):
        var f: FileAccess = FileAccess.open(USER_THEMES_PATH, FileAccess.READ)
        if f != null:
            var parsed: Variant = JSON.parse_string(f.get_as_text())
            if parsed is Dictionary and parsed.has("custom_presets"):
                for item: Variant in parsed["custom_presets"]:
                    if item is Dictionary:
                        custom_presets.append(item)

    while custom_presets.size() < CUSTOM_SLOT_COUNT:
        var idx: int = custom_presets.size() + 1
        custom_presets.append({
            "id": "custom_%d" % idx,
            "title": "Custom %d" % idx,
            "description": "User-defined dual-color vector preset.",
            "primary_hex": "#33FF66",
            "secondary_hex": "#00F0FF",
            "crt_strength": 0.60,
            "glitch_strength": 0.50,
            "pulse_strength": 0.85
        })


func save_custom_presets() -> void:
    var f: FileAccess = FileAccess.open(USER_THEMES_PATH, FileAccess.WRITE)
    if f != null:
        f.store_string(JSON.stringify({"custom_presets": custom_presets}, "\t") + "\n")


func _load_settings() -> void:
    var cfg: ConfigFile = ConfigFile.new()
    if cfg.load(SETTINGS_PATH) != OK:
        return
    active_slot = clampi(int(cfg.get_value("display", "active_slot", 0)), 0, get_total_slot_count() - 1)
    prioritize_performance = bool(cfg.get_value("display", "prioritize_performance", false))
    subtle_animations = bool(cfg.get_value("display", "subtle_animations", true))
    glitch_mode = clampi(int(cfg.get_value("display", "glitch_mode", GlitchTriggerMode.TOUCH_ONLY)), 0, 3)

    var loaded_sec: int = int(cfg.get_value("display", "periodic_seconds", 5))
    periodic_seconds = loaded_sec if PRIME_PERIODS.has(loaded_sec) else 5

    var loaded_pct: int = int(cfg.get_value("display", "periodic_chance_pct", 50))
    periodic_chance_pct = loaded_pct if PROBABILITY_OPTIONS.has(loaded_pct) else 50

    glitch_scanline_sweep = bool(cfg.get_value("display", "glitch_scanline_sweep", true))
    glitch_radiation_glow = bool(cfg.get_value("display", "glitch_radiation_glow", true))
    glitch_chromatic_split = bool(cfg.get_value("display", "glitch_chromatic_split", true))
    glitch_vector_jitter = bool(cfg.get_value("display", "glitch_vector_jitter", false))
    debug_hud_enabled = bool(cfg.get_value("debug", "debug_hud_enabled", false))


func save_settings() -> void:
    var cfg: ConfigFile = ConfigFile.new()
    cfg.load(SETTINGS_PATH)
    cfg.set_value("display", "active_slot", active_slot)
    cfg.set_value("display", "prioritize_performance", prioritize_performance)
    cfg.set_value("display", "subtle_animations", subtle_animations)
    cfg.set_value("display", "glitch_mode", glitch_mode)
    cfg.set_value("display", "periodic_seconds", periodic_seconds)
    cfg.set_value("display", "periodic_chance_pct", periodic_chance_pct)
    cfg.set_value("display", "glitch_scanline_sweep", glitch_scanline_sweep)
    cfg.set_value("display", "glitch_radiation_glow", glitch_radiation_glow)
    cfg.set_value("display", "glitch_chromatic_split", glitch_chromatic_split)
    cfg.set_value("display", "glitch_vector_jitter", glitch_vector_jitter)
    cfg.set_value("debug", "debug_hud_enabled", debug_hud_enabled)
    cfg.save(SETTINGS_PATH)


func get_total_slot_count() -> int:
    return factory_presets.size() + custom_presets.size()


func is_custom_slot(slot_idx: int = -1) -> bool:
    var idx: int = active_slot if slot_idx < 0 else slot_idx
    return idx >= factory_presets.size()


func get_preset(slot_idx: int = -1) -> Dictionary:
    var idx: int = active_slot if slot_idx < 0 else slot_idx
    if idx >= 0 and idx < factory_presets.size():
        return factory_presets[idx]
    var c_idx: int = idx - factory_presets.size()
    if c_idx >= 0 and c_idx < custom_presets.size():
        return custom_presets[c_idx]
    return factory_presets[0]


func select_slot(slot_idx: int) -> void:
    active_slot = clampi(slot_idx, 0, get_total_slot_count() - 1)
    save_settings()
    theme_changed.emit()


func update_custom_slot(custom_idx: int, patch: Dictionary) -> void:
    if custom_idx < 0 or custom_idx >= custom_presets.size():
        return
    for k: Variant in patch.keys():
        custom_presets[custom_idx][k] = patch[k]
    save_custom_presets()
    if active_slot == factory_presets.size() + custom_idx:
        theme_changed.emit()


func get_primary_color() -> Color:
    return Color.html(String(get_preset().get("primary_hex", "#33FF66")))


func get_secondary_color() -> Color:
    return Color.html(String(get_preset().get("secondary_hex", "#33FF66")))


func get_crt_strength() -> float:
    return 0.0 if prioritize_performance else float(get_preset().get("crt_strength", 0.65))


func get_glitch_strength() -> float:
    if prioritize_performance or glitch_mode == GlitchTriggerMode.OFF:
        return 0.0
    return float(get_preset().get("glitch_strength", 0.40))


func get_pulse_strength() -> float:
    if prioritize_performance or not subtle_animations:
        return 0.0
    return float(get_preset().get("pulse_strength", 0.80))


func get_active_glitch_count() -> int:
    if prioritize_performance or glitch_mode == GlitchTriggerMode.OFF:
        return 0
    var count: int = 0
    if glitch_scanline_sweep:
        count += 1
    if glitch_radiation_glow:
        count += 1
    if glitch_chromatic_split:
        count += 1
    if glitch_vector_jitter:
        count += 1
    return count


func set_prioritize_performance(enabled: bool) -> void:
    prioritize_performance = enabled
    _sync_periodic_timer()
    save_settings()
    display_settings_changed.emit()


func set_subtle_animations(enabled: bool) -> void:
    subtle_animations = enabled
    save_settings()
    display_settings_changed.emit()


func set_glitch_mode(mode: int) -> void:
    glitch_mode = clampi(mode, 0, 3)
    _sync_periodic_timer()
    save_settings()
    display_settings_changed.emit()


func set_periodic_seconds(sec: int) -> void:
    if PRIME_PERIODS.has(sec):
        periodic_seconds = sec
        _periodic_accum = 0.0
        save_settings()
        display_settings_changed.emit()


func set_periodic_chance_pct(pct: int) -> void:
    if PROBABILITY_OPTIONS.has(pct):
        periodic_chance_pct = pct
        save_settings()
        display_settings_changed.emit()


func toggle_glitch_type(glitch_key: String) -> void:
    match glitch_key:
        "scanline":
            glitch_scanline_sweep = not glitch_scanline_sweep
        "radiation":
            glitch_radiation_glow = not glitch_radiation_glow
        "chromatic":
            glitch_chromatic_split = not glitch_chromatic_split
        "jitter":
            glitch_vector_jitter = not glitch_vector_jitter
    _sync_periodic_timer()
    save_settings()
    display_settings_changed.emit()


func set_debug_hud_enabled(enabled: bool) -> void:
    debug_hud_enabled = enabled
    save_settings()
    display_settings_changed.emit()


func trigger_touch_glitch(intensity: float = 1.0) -> void:
    if prioritize_performance:
        return
    if glitch_mode != GlitchTriggerMode.TOUCH_ONLY and glitch_mode != GlitchTriggerMode.CONTINUOUS:
        return
    if get_active_glitch_count() == 0:
        return
    glitch_impulse.emit(clampf(intensity, 0.0, 1.5), _get_full_enabled_mask())
