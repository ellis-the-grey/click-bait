class_name BankState
extends Resource

## Modular pattern bank (Bank A or Bank B): 2-8 beats, 1-8 divisions per beat, Voice/Visual flags.

enum VoiceSlot {
	OFF = 0,
	SOUND_A = 1,
	SOUND_B = 2
}

const MIN_DIVISIONS: int = 1
const MAX_DIVISIONS: int = 8

@export var bank_id: String = "A"
@export var enabled: bool = true
@export_range(2, 8) var step_count: int = 4
@export_range(1, 8) var subdivision: int = 1
@export var steps: Array[Dictionary] = []


func _init(
	p_bank_id: String = "A",
	p_enabled: bool = true,
	p_step_count: int = 4,
	p_subdivision: int = 1
) -> void:
	bank_id = p_bank_id
	enabled = p_enabled
	subdivision = clampi(p_subdivision, MIN_DIVISIONS, MAX_DIVISIONS)
	resize_steps(p_step_count)


func resize_steps(new_count: int) -> void:
	step_count = clampi(new_count, 2, 8)
	while steps.size() < step_count:
		var idx: int = steps.size()
		var default_voice: int = VoiceSlot.SOUND_A if idx == 0 else VoiceSlot.SOUND_B
		steps.append({ "voice": default_voice, "visual": true })
	if steps.size() > step_count:
		steps.resize(step_count)


func cycle_step_voice(idx: int) -> void:
	if idx < 0 or idx >= steps.size():
		return
	var current: int = int(steps[idx].get("voice", VoiceSlot.OFF))
	steps[idx]["voice"] = (current + 1) % 3


func toggle_step_visual(idx: int) -> void:
	if idx < 0 or idx >= steps.size():
		return
	steps[idx]["visual"] = not bool(steps[idx].get("visual", true))


func cycle_subdivision() -> void:
	subdivision = (clampi(subdivision, MIN_DIVISIONS, MAX_DIVISIONS) % MAX_DIVISIONS) + 1


func is_subdivision_tick(beat_tick: int) -> bool:
	var div: int = clampi(subdivision, MIN_DIVISIONS, MAX_DIVISIONS)
	if beat_tick == 0:
		return true
	for s: int in range(1, div):
		if beat_tick == int(round(float(s * TickEngine.PPQ) / float(div))):
			return true
	return false


func get_ticks_per_step() -> int:
	return TickEngine.PPQ


func get_division_text() -> String:
	return str(clampi(subdivision, MIN_DIVISIONS, MAX_DIVISIONS))


func get_subdivision_label() -> String:
	return "DIV %d" % clampi(subdivision, MIN_DIVISIONS, MAX_DIVISIONS)
