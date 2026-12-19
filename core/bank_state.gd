class_name BankState
extends Resource

## Modular pattern bank (Bank A or Bank B): 2-8 steps, 1/4..7T subdivisions, Voice/Visual flags.

enum Subdivision {
	QUARTER = 1,
	EIGHTH = 2,
	TRIPLET = 3,
	SIXTEENTH = 4,
	QUINTUPLET = 5,
	SEXTUPLET = 6,
	SEPTUPLET = 7
}

enum VoiceSlot {
	OFF = 0,
	SOUND_A = 1,
	SOUND_B = 2
}

const SUBDIVISION_LABELS: Dictionary = {
	Subdivision.QUARTER: "1/4",
	Subdivision.EIGHTH: "1/8",
	Subdivision.TRIPLET: "1/8T",
	Subdivision.SIXTEENTH: "1/16",
	Subdivision.QUINTUPLET: "5T",
	Subdivision.SEXTUPLET: "6T",
	Subdivision.SEPTUPLET: "7T"
}

@export var bank_id: String = "A"
@export var enabled: bool = true
@export_range(2, 8) var step_count: int = 4
@export var subdivision: Subdivision = Subdivision.QUARTER
@export var steps: Array[Dictionary] = []


func _init(
	p_bank_id: String = "A",
	p_enabled: bool = true,
	p_step_count: int = 4,
	p_subdivision: Subdivision = Subdivision.QUARTER
) -> void:
	bank_id = p_bank_id
	enabled = p_enabled
	subdivision = p_subdivision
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
	var next_val: int = (int(subdivision) % 7) + 1
	subdivision = next_val as Subdivision


func get_ticks_per_step() -> int:
	return int(TickEngine.PPQ / int(subdivision))


func get_subdivision_label() -> String:
	return String(SUBDIVISION_LABELS.get(subdivision, "1/4"))