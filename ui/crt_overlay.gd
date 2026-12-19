extends CanvasLayer
class_name CRTOverlay

## Full-screen CRT & 4-glitch post-process layer driven by ThemeManager.
## Zero CPU polling when idle, in Periodic wait, or when Prioritize Performance is ON.

const DECAY_RATE: float = 5.5

var _rect: ColorRect
var _mat: ShaderMaterial
var _impulse: float = 0.0


func _ready() -> void:
    layer = 10
    _rect = ColorRect.new()
    _rect.name = "CRTShaderRect"
    _rect.set_anchors_preset(Control.PRESET_FULL_RECT)
    _rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

    var shader: Shader = load("res://shaders/crt_phosphor.gdshader")
    _mat = ShaderMaterial.new()
    _mat.shader = shader
    _rect.material = _mat
    add_child(_rect)

    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null:
        tm.theme_changed.connect(_sync_from_theme_manager)
        tm.display_settings_changed.connect(_sync_from_theme_manager)
        tm.glitch_impulse.connect(_on_glitch_impulse)
        _sync_from_theme_manager()
    else:
        set_process(false)


func _apply_mask(tm: Node, mask: Dictionary) -> void:
    if mask.is_empty():
        _mat.set_shader_parameter("enable_scanline", tm.glitch_scanline_sweep)
        _mat.set_shader_parameter("enable_radiation", tm.glitch_radiation_glow)
        _mat.set_shader_parameter("enable_chromatic", tm.glitch_chromatic_split)
        _mat.set_shader_parameter("enable_jitter", tm.glitch_vector_jitter)
    else:
        _mat.set_shader_parameter("enable_scanline", bool(mask.get("scanline", false)))
        _mat.set_shader_parameter("enable_radiation", bool(mask.get("radiation", false)))
        _mat.set_shader_parameter("enable_chromatic", bool(mask.get("chromatic", false)))
        _mat.set_shader_parameter("enable_jitter", bool(mask.get("jitter", false)))


func _sync_from_theme_manager() -> void:
    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm == null or _mat == null:
        return

    if tm.prioritize_performance:
        _rect.visible = false
        _impulse = 0.0
        set_process(false)
        return

    _rect.visible = true
    _mat.set_shader_parameter("primary_color", tm.get_primary_color())
    _mat.set_shader_parameter("secondary_color", tm.get_secondary_color())
    _mat.set_shader_parameter("crt_strength", tm.get_crt_strength())
    _mat.set_shader_parameter("glitch_strength", tm.get_glitch_strength())
    _mat.set_shader_parameter("pulse_strength", tm.get_pulse_strength())
    _apply_mask(tm, {})

    if tm.glitch_mode == tm.GlitchTriggerMode.CONTINUOUS and tm.get_active_glitch_count() > 0:
        _impulse = 0.65
        _mat.set_shader_parameter("active_impulse", _impulse)
        set_process(false)
    elif _impulse <= 0.001:
        _impulse = 0.0
        _mat.set_shader_parameter("active_impulse", 0.0)
        set_process(false)


func _on_glitch_impulse(intensity: float, active_mask: Dictionary) -> void:
    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm == null or tm.prioritize_performance:
        return
    if tm.glitch_mode == tm.GlitchTriggerMode.OFF:
        return
    _apply_mask(tm, active_mask)
    _impulse = maxf(_impulse, intensity)
    _mat.set_shader_parameter("active_impulse", _impulse)
    set_process(true)


func _process(delta: float) -> void:
    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null and tm.glitch_mode == tm.GlitchTriggerMode.CONTINUOUS:
        _apply_mask(tm, {})
        _impulse = 0.65
        _mat.set_shader_parameter("active_impulse", _impulse)
        set_process(false)
        return

    _impulse = maxf(0.0, _impulse - DECAY_RATE * delta)
    _mat.set_shader_parameter("active_impulse", _impulse)
    if _impulse <= 0.001:
        _impulse = 0.0
        set_process(false)
