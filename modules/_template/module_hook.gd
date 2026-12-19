class_name PracticeModuleHook
extends Node

## Blueprint for Phase 2 plug-in modules (Guided Drills, 24-Fret Syllabus, Transient Radar).
## Never modify core/ files--subscribe to TickEngine and ChainRouter signals from here.

@export var tick_engine: TickEngine
@export var chain_router: ChainRouter


func _ready() -> void:
	if tick_engine != null:
		tick_engine.pulse.connect(_on_raw_pulse)
		tick_engine.tempo_changed.connect(_on_tempo_changed)
	if chain_router != null:
		chain_router.step_fired.connect(_on_step_fired)


func apply_two_and_four_preset() -> void:
	if tick_engine == null or chain_router == null:
		return
	tick_engine.bpm = 45.0
	chain_router.bank_b.enabled = false
	chain_router.bank_a.subdivision = BankState.Subdivision.QUARTER
	chain_router.bank_a.resize_steps(4)
	chain_router.bank_a.steps = [
		{ "voice": BankState.VoiceSlot.OFF, "visual": true },
		{ "voice": BankState.VoiceSlot.SOUND_B, "visual": true },
		{ "voice": BankState.VoiceSlot.OFF, "visual": true },
		{ "voice": BankState.VoiceSlot.SOUND_B, "visual": true }
	]
	chain_router.pattern_changed.emit()


func _on_raw_pulse(_ppq_tick: int) -> void:
	pass


func _on_step_fired(_bank_id: String, _step_idx: int, _voice: int, _show_visual: bool, _phase: String) -> void:
	pass


func _on_tempo_changed(_new_bpm: float) -> void:
	pass