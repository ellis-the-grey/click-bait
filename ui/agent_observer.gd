extends CanvasLayer
class_name AgentObserver

## Lightweight, decoupled Performance & Agent Telemetry HUD.
## Sits on layer 15 (below OptionsDrawer at 20) and ignores all mouse/touch input.

const REFRESH_INTERVAL_SEC: float = 0.25

var _panel: PanelContainer
var _perf_label: Label
var _agent_label: Label
var _accum: float = 0.0
var _last_agent_status: String = "IDLE // Branch: main | Ready"


func _ready() -> void:
    layer = 15
    _build_ui()

    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null:
        tm.display_settings_changed.connect(_sync_visibility)
        tm.theme_changed.connect(_sync_visibility)
        _sync_visibility()
    else:
        visible = false
        set_process(false)


func _build_ui() -> void:
    _panel = PanelContainer.new()
    _panel.anchor_left = 0.02
    _panel.anchor_top = 0.085
    _panel.anchor_right = 0.98
    _panel.offset_bottom = 148.0
    _panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_panel)

    var vbox: VBoxContainer = VBoxContainer.new()
    vbox.add_theme_constant_override("separation", 2)
    vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _panel.add_child(vbox)

    _perf_label = Label.new()
    _perf_label.add_theme_font_size_override("font_size", 12)
    _perf_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    vbox.add_child(_perf_label)

    _agent_label = Label.new()
    _agent_label.add_theme_font_size_override("font_size", 11)
    _agent_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _agent_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    vbox.add_child(_agent_label)


func _sync_visibility() -> void:
    var tm: Node = get_node_or_null("/root/ThemeManager")
    var enabled: bool = tm != null and tm.debug_hud_enabled
    visible = enabled
    set_process(enabled)
    if enabled:
        _sync_colors(tm)
        _refresh_metrics()


func _sync_colors(tm: Node) -> void:
    if tm == null:
        return
    var p: Color = tm.get_primary_color().lightened(0.20)
    var s: Color = tm.get_secondary_color().lightened(0.20)
    if _perf_label != null:
        _perf_label.add_theme_color_override("font_color", p)
    if _agent_label != null:
        _agent_label.add_theme_color_override("font_color", s)


func set_agent_snapshot(status_text: String) -> void:
    _last_agent_status = status_text
    if visible and _agent_label != null:
        _agent_label.text = "NAVI: " + _last_agent_status


func _process(delta: float) -> void:
    _accum += delta
    if _accum >= REFRESH_INTERVAL_SEC:
        _accum = 0.0
        _refresh_metrics()


func _refresh_metrics() -> void:
    var fps: float = Engine.get_frames_per_second()
    var frame_ms: float = 1000.0 / maxf(fps, 1.0)
    var static_mem_mb: float = float(OS.get_static_memory_usage()) / 1048576.0

    var mode_tag: String = "STANDARD"
    var fps_cap: int = Engine.max_fps
    var fx_count: int = 0
    var theme_title: String = "Cathode Cadence"

    var tm: Node = get_node_or_null("/root/ThemeManager")
    if tm != null:
        mode_tag = "PERF_LOCK" if tm.prioritize_performance else "FX_ACTIVE"
        fps_cap = tm.get_effective_fps_cap()
        fx_count = tm.get_active_glitch_count()
        theme_title = String(tm.get_preset().get("title", theme_title))

    _perf_label.text = "PERF [%s] | %.0f/%.d FPS (%.2f ms) | Mem: %.1f MB | Glitches: %d | Theme: %s" % [
        mode_tag,
        fps, fps_cap, frame_ms,
        static_mem_mb,
        fx_count,
        theme_title
    ]
    _agent_label.text = "NAVI: " + _last_agent_status
