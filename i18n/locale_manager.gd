extends Node

## Offline two-tier localization manager (Autoload: LocaleManager).
## Separates launch-ready locales from experimental WIP test cases (starting with Arabic).

signal locale_changed(locale_code: String)

const TRANSLATIONS_PATH: String = "res://i18n/translations.json"
const SETTINGS_PATH: String = "user://settings.cfg"
const DEFAULT_LOCALE: String = "en"

const TIER_SUPPORTED: String = "supported"
const TIER_EXPERIMENTAL: String = "experimental"

const LOCALE_REGISTRY: Array[Dictionary] = [
    { "code": "en", "name": "English", "native": "English", "tier": TIER_SUPPORTED, "rtl": false },
    { "code": "es", "name": "Spanish", "native": "Espanol (ES)", "tier": TIER_SUPPORTED, "rtl": false },
    { "code": "es-419", "name": "Spanish (LatAm)", "native": "Espanol (LatAm)", "tier": TIER_SUPPORTED, "rtl": false },
    { "code": "pt-BR", "name": "Portuguese (BR)", "native": "Portugues (BR)", "tier": TIER_SUPPORTED, "rtl": false },
    { "code": "de", "name": "German", "native": "Deutsch", "tier": TIER_SUPPORTED, "rtl": false },
    { "code": "fr", "name": "French", "native": "Francais", "tier": TIER_SUPPORTED, "rtl": false },
    { "code": "ja", "name": "Japanese", "native": "日本語", "tier": TIER_SUPPORTED, "rtl": false },
    { "code": "ko", "name": "Korean", "native": "한국어", "tier": TIER_SUPPORTED, "rtl": false },
    { "code": "zh-Hans", "name": "Mandarin (Simplified)", "native": "简体中文", "tier": TIER_SUPPORTED, "rtl": false },
    { "code": "la", "name": "Latin", "native": "Latina", "tier": TIER_SUPPORTED, "rtl": false },
    { "code": "ar", "name": "Arabic (WIP)", "native": "العربية", "tier": TIER_EXPERIMENTAL, "rtl": true }
]

var current_locale: String = DEFAULT_LOCALE
var _tables: Dictionary = {}


func _ready() -> void:
    load_translations()
    _load_saved_locale()


func load_translations() -> void:
    _tables.clear()
    if not FileAccess.file_exists(TRANSLATIONS_PATH):
        return
    var raw: String = FileAccess.get_file_as_string(TRANSLATIONS_PATH)
    var parsed: Variant = JSON.parse_string(raw)
    if parsed is Dictionary:
        _tables = parsed


func t(key: String, fallback: String = "") -> String:
    var active_table: Variant = _tables.get(current_locale, null)
    if active_table is Dictionary and active_table.has(key):
        var val: String = String(active_table[key])
        if not val.is_empty():
            return val

    var en_table: Variant = _tables.get(DEFAULT_LOCALE, null)
    if en_table is Dictionary and en_table.has(key):
        return String(en_table[key])

    return fallback if not fallback.is_empty() else key


func set_locale(code: String) -> void:
    if not has_locale(code):
        code = DEFAULT_LOCALE
    if current_locale == code:
        return
    current_locale = code
    _save_locale(code)
    locale_changed.emit(current_locale)


func cycle_locale() -> String:
    var idx: int = 0
    for i: int in range(LOCALE_REGISTRY.size()):
        if String(LOCALE_REGISTRY[i]["code"]) == current_locale:
            idx = i
            break
    var next_idx: int = (idx + 1) % LOCALE_REGISTRY.size()
    var next_code: String = String(LOCALE_REGISTRY[next_idx]["code"])
    set_locale(next_code)
    return next_code


func has_locale(code: String) -> bool:
    for entry: Dictionary in LOCALE_REGISTRY:
        if String(entry["code"]) == code:
            return true
    return false


func get_locale_meta(code: String = "") -> Dictionary:
    var target: String = current_locale if code.is_empty() else code
    for entry: Dictionary in LOCALE_REGISTRY:
        if String(entry["code"]) == target:
            return entry
    return LOCALE_REGISTRY[0]


func get_supported_locales() -> Array[Dictionary]:
    var out: Array[Dictionary] = []
    for entry: Dictionary in LOCALE_REGISTRY:
        if String(entry["tier"]) == TIER_SUPPORTED:
            out.append(entry)
    return out


func get_experimental_locales() -> Array[Dictionary]:
    var out: Array[Dictionary] = []
    for entry: Dictionary in LOCALE_REGISTRY:
        if String(entry["tier"]) == TIER_EXPERIMENTAL:
            out.append(entry)
    return out


func is_experimental(code: String = "") -> bool:
    return String(get_locale_meta(code).get("tier", TIER_SUPPORTED)) == TIER_EXPERIMENTAL


func is_rtl(code: String = "") -> bool:
    return bool(get_locale_meta(code).get("rtl", false))


func _load_saved_locale() -> void:
    var cfg: ConfigFile = ConfigFile.new()
    if cfg.load(SETTINGS_PATH) == OK:
        var saved: String = String(cfg.get_value("i18n", "locale", DEFAULT_LOCALE))
        if has_locale(saved):
            current_locale = saved


func _save_locale(code: String) -> void:
    var cfg: ConfigFile = ConfigFile.new()
    cfg.load(SETTINGS_PATH)
    cfg.set_value("i18n", "locale", code)
    cfg.save(SETTINGS_PATH)

var _ui_font: Font = null


func get_ui_font() -> Font:
    if _ui_font != null:
        return _ui_font
    var loaded: Array[Font] = []
    var dir: DirAccess = DirAccess.open("res://fonts")
    if dir != null:
        dir.list_dir_begin()
        var fname: String = dir.get_next()
        while not fname.is_empty():
            if not dir.current_is_dir():
                var lower: String = fname.to_lower()
                if lower.ends_with(".ttf") or lower.ends_with(".otf"):
                    var res: Resource = load("res://fonts/" + fname)
                    if res is Font:
                        loaded.append(res as Font)
            fname = dir.get_next()
        dir.list_dir_end()
    if loaded.is_empty():
        _ui_font = ThemeDB.fallback_font
        return _ui_font
    var primary: Font = loaded[0]
    if primary is FontFile:
        var ff: FontFile = primary.duplicate() as FontFile
        var chain: Array[Font] = []
        for i: int in range(1, loaded.size()):
            chain.append(loaded[i])
        if ThemeDB.fallback_font != null:
            chain.append(ThemeDB.fallback_font)
        ff.fallbacks = chain
        _ui_font = ff
    else:
        _ui_font = primary
    return _ui_font
