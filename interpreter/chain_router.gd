class_name ChainRouter
extends Node

## Routes Bank A -> Bank B mixed-meter patterns and evaluates Audible/Visual/Blackout windows.

signal step_fired(bank_id: String, step_idx: int, voice: int, show_visual: bool, phase: String)
signal subdivision_fired(bank_id: String, step_idx: int, sub_idx: int, sub_count: int, voice: int, show_visual: bool, phase: String)
signal pattern_changed()
signal blackout_changed(audible_bars: int, visual_bars: int, blackout_bars: int)

const BLACKOUT_PRESETS: Array[Vector3i] = [
	Vector3i(4, 0, 0),
	Vector3i(3, 0, 1),
	Vector3i(3, 1, 1),
	Vector3i(2, 1, 1),
	Vector3i(2, 0, 2)
]

@export var tick_engine: TickEngine
@export var click_player: ClickPlayer

var bank_a: BankState
var bank_b: BankState

var audible_bars: int = 4
var visual_bars: int = 0
var blackout_bars: int = 0

var _blackout_preset_idx: int = 0
var _active_bank: BankState
var _current_step: int = 0
var _ticks_until_next: int = 0
var _bar_count: int = 0


func _ready() -> void:
	if tick_engine == null:
		tick_engine = get_node_or_null("../TickEngine") as TickEngine
	if click_player == null:
		click_player = get_node_or_null("../ClickPlayer") as ClickPlayer

	bank_a = BankState.new("A", true, 4, BankState.Subdivision.QUARTER)
	bank_b = BankState.new("B", false, 3, BankState.Subdivision.EIGHTH)
	_active_bank = bank_a

	if tick_engine != null:
		tick_engine.pulse.connect(_on_pulse)
		tick_engine.playback_changed.connect(_on_playback_changed)


func get_bank(bank_id: String) -> BankState:
	return bank_b if bank_id == "B" else bank_a


func get_current_phase() -> String:
	var cycle_len: int = audible_bars + visual_bars + blackout_bars
	if cycle_len <= 0:
		return "audible"
	var pos: int = _bar_count % cycle_len
	if pos < audible_bars:
		return "audible"
	elif pos < audible_bars + visual_bars:
		return "visual"
	return "blackout"


func get_blackout_ratio_text() -> String:
	return "%d:%d:%d" % [audible_bars, visual_bars, blackout_bars]


func cycle_blackout_preset() -> void:
	_blackout_preset_idx = (_blackout_preset_idx + 1) % BLACKOUT_PRESETS.size()
	var preset: Vector3i = BLACKOUT_PRESETS[_blackout_preset_idx]
	audible_bars = preset.x
	visual_bars = preset.y
	blackout_bars = preset.z
	_bar_count = 0
	blackout_changed.emit(audible_bars, visual_bars, blackout_bars)
	pattern_changed.emit()


func set_bank_steps(bank_id: String, new_count: int) -> void:
	var bank: BankState = get_bank(bank_id)
	bank.resize_steps(new_count)
	pattern_changed.emit()


func cycle_bank_subdivision(bank_id: String) -> void:
	var bank: BankState = get_bank(bank_id)
	bank.cycle_subdivision()
	pattern_changed.emit()


func cycle_step_voice(bank_id: String, step_idx: int) -> void:
	var bank: BankState = get_bank(bank_id)
	bank.cycle_step_voice(step_idx)
	pattern_changed.emit()


func toggle_step_visual(bank_id: String, step_idx: int) -> void:
	var bank: BankState = get_bank(bank_id)
	bank.toggle_step_visual(step_idx)
	pattern_changed.emit()


func toggle_bank_b_enabled() -> void:
	bank_b.enabled = not bank_b.enabled
	pattern_changed.emit()


func _on_playback_changed(running: bool) -> void:
	if running:
		_active_bank = bank_a
		_current_step = 0
		_ticks_until_next = 0
		_bar_count = 0


func _on_pulse(ppq_tick: int) -> void:
	if ppq_tick == 0:
<<<<<<< Updated upstream
		_fire_current_step()
		_ticks_until_next = _active_bank.get_ticks_per_step()
=======
		_beat_tick = 0
		_fire_current_step(false, 0)
>>>>>>> Stashed changes
		return

	_ticks_until_next -= 1
	if _ticks_until_next <= 0:
		_advance_step()
<<<<<<< Updated upstream
		_fire_current_step()
		_ticks_until_next = _active_bank.get_ticks_per_step()
=======
		_fire_current_step(false, 0)
	else:
		var sub_idx: int = _get_subdivision_index(_active_bank, _beat_tick)
		if sub_idx > 0:
			_fire_current_step(true, sub_idx)


func _get_subdivision_index(bank: BankState, beat_tick: int) -> int:
	var div: int = clampi(bank.subdivision, BankState.MIN_DIVISIONS, BankState.MAX_DIVISIONS)
	if beat_tick == 0:
		return 0
	for s: int in range(1, div):
		if beat_tick == int(round(float(s * TickEngine.PPQ) / float(div))):
			return s
	return -1
>>>>>>> Stashed changes


func _advance_step() -> void:
	_current_step += 1
	if _current_step >= _active_bank.step_count:
		_current_step = 0
		if _active_bank == bank_a and bank_b.enabled:
			_active_bank = bank_b
		else:
			_active_bank = bank_a
			_bar_count += 1


<<<<<<< Updated upstream
func _fire_current_step() -> void:
=======
func _fire_current_step(is_subdivision: bool = false, sub_idx: int = 0) -> void:
>>>>>>> Stashed changes
	if _active_bank.steps.is_empty():
		return
	if _current_step >= _active_bank.steps.size():
		_current_step = 0

	var step: Dictionary = _active_bank.steps[_current_step]
	var voice: int = int(step.get("voice", BankState.VoiceSlot.OFF))
	var visual_enabled: bool = bool(step.get("visual", true))
	var phase: String = get_current_phase()

	if voice != BankState.VoiceSlot.OFF and phase == "audible" and click_player != null:
		click_player.play_slot(voice)

	var show_visual: bool = visual_enabled and (phase != "blackout")
<<<<<<< Updated upstream
	step_fired.emit(_active_bank.bank_id, _current_step, voice, show_visual, phase)
=======
	var emitted_voice: int = BankState.VoiceSlot.SOUND_B if is_subdivision else voice
	var div_count: int = clampi(_active_bank.subdivision, BankState.MIN_DIVISIONS, BankState.MAX_DIVISIONS)
	subdivision_fired.emit(_active_bank.bank_id, _current_step, sub_idx, div_count, emitted_voice, show_visual, phase)
	step_fired.emit(_active_bank.bank_id, _current_step, emitted_voice, show_visual, phase)
>>>>>>> Stashed changes
