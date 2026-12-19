class_name ClickPlayer
extends Node

## Pre-bakes short 44.1 kHz 16-bit mono PCM AudioStreamWAV click voices once at startup.

enum Voice {
	WOODBLOCK = 0,
	RIMSHOT = 1,
	HIHAT = 2,
	SINE_BEEP = 3,
	SUB_THUMP = 4
}

const SAMPLE_RATE: int = 44100
const VOICE_NAMES: Array[String] = ["WOOD", "RIM", "HAT", "BEEP", "SUB"]

@export var sound_a_voice: Voice = Voice.WOODBLOCK
@export var sound_b_voice: Voice = Voice.HIHAT
@export var pool_size: int = 6

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0


func _ready() -> void:
	_bake_all_voices()
	for i: int in range(maxi(pool_size, 4)):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "VoicePlayer_%d" % i
		add_child(player)
		_pool.append(player)


func play_slot(voice_slot: int, volume_offset_db: float = 0.0) -> void:
	match voice_slot:
		BankState.VoiceSlot.SOUND_A:
			_trigger_voice(sound_a_voice, 0.0 + volume_offset_db)
		BankState.VoiceSlot.SOUND_B:
			_trigger_voice(sound_b_voice, -3.5 + volume_offset_db)


func preview_voice(voice: Voice) -> void:
	_trigger_voice(voice, -1.0)


func cycle_sound_a() -> Voice:
	sound_a_voice = ((int(sound_a_voice) + 1) % VOICE_NAMES.size()) as Voice
	preview_voice(sound_a_voice)
	return sound_a_voice


func cycle_sound_b() -> Voice:
	sound_b_voice = ((int(sound_b_voice) + 1) % VOICE_NAMES.size()) as Voice
	preview_voice(sound_b_voice)
	return sound_b_voice


func get_voice_name(voice: Voice) -> String:
	return VOICE_NAMES[clampi(int(voice), 0, VOICE_NAMES.size() - 1)]


func _trigger_voice(voice: Voice, volume_db: float) -> void:
	var wav: AudioStreamWAV = _streams.get(voice, null)
	if wav == null or _pool.is_empty():
		return
	var player: AudioStreamPlayer = _pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _pool.size()
	player.stream = wav
	player.volume_db = volume_db
	player.play()


func _bake_all_voices() -> void:
	_streams[Voice.WOODBLOCK] = _bake_woodblock()
	_streams[Voice.RIMSHOT] = _bake_rimshot()
	_streams[Voice.HIHAT] = _bake_hihat()
	_streams[Voice.SINE_BEEP] = _bake_sine_beep()
	_streams[Voice.SUB_THUMP] = _bake_sub_thump()


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples.size() * 2)
	for i: int in range(samples.size()):
		var s16: int = clampi(int(round(samples[i] * 32767.0)), -32768, 32767)
		data.encode_s16(i * 2, s16)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _bake_woodblock() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.055)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(count)
	var phase1: float = 0.0
	var phase2: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(t / 0.0015, 1.0) * exp(-t * 68.0)
		var pitch_drop: float = 1.0 + 0.14 * exp(-t * 280.0)
		phase1 += (TAU * 920.0 * pitch_drop) / float(SAMPLE_RATE)
		phase2 += (TAU * 1380.0 * pitch_drop) / float(SAMPLE_RATE)
		buf[i] = (sin(phase1) * 0.72 + sin(phase2) * 0.28) * env * 0.85
	return _make_wav(buf)


func _bake_rimshot() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.050)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4201
	var prev_noise: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var body_env: float = exp(-t * 75.0)
		var crack_env: float = exp(-t * 260.0)
		var body: float = sin(TAU * 460.0 * t) * 0.55 + sin(TAU * 1720.0 * t) * 0.45
		var raw_n: float = rng.randf_range(-1.0, 1.0)
		var hp_n: float = raw_n - prev_noise * 0.7
		prev_noise = raw_n
		buf[i] = clampf((body * body_env * 0.65 + hp_n * crack_env * 0.75) * 0.85, -1.0, 1.0)
	return _make_wav(buf)


func _bake_hihat() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.045)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9001
	var prev1: float = 0.0
	var prev2: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(t / 0.001, 1.0) * exp(-t * 95.0)
		var raw_n: float = rng.randf_range(-1.0, 1.0)
		var hp: float = raw_n - 1.2 * prev1 + 0.35 * prev2
		prev2 = prev1
		prev1 = raw_n
		buf[i] = clampf(hp * env * 0.52, -1.0, 1.0)
	return _make_wav(buf)


func _bake_sine_beep() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.060)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(t / 0.002, 1.0) * exp(-t * 50.0)
		buf[i] = sin(TAU * 1046.5 * t) * env * 0.72
	return _make_wav(buf)


func _bake_sub_thump() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.110)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(t / 0.002, 1.0) * exp(-t * 28.0)
		var freq: float = 55.0 + 135.0 * exp(-t * 55.0)
		phase += (TAU * freq) / float(SAMPLE_RATE)
		buf[i] = sin(phase) * env * 0.92
	return _make_wav(buf)