class_name TickEngine
extends Node

## Monotonic 420-PPQ master clock (zero UI dependencies, zero idle CPU).
## 420 = LCM(1, 2, 3, 4, 5, 6, 7):
##   1/4 = 420 | 1/8 = 210 | 1/8T = 140 | 1/16 = 105 | 5T = 84 | 6T = 70 | 7T = 60

signal pulse(ppq_tick: int)
signal tempo_changed(new_bpm: float)
signal playback_changed(is_running: bool)

const PPQ: int = 420
const MIN_BPM: float = 20.0
const MAX_BPM: float = 300.0
const TAP_TIMEOUT_SEC: float = 2.5
const MAX_TAPS: int = 4

<<<<<<< Updated upstream
@export_range(20.0, 300.0, 0.5) var bpm: float = 90.0:
=======
var default_bpm: float = 60.0

@export_range(1.0, 420.0, 0.5) var bpm: float = default_bpm:
>>>>>>> Stashed changes
	set(value):
		var clamped: float = clampf(value, MIN_BPM, MAX_BPM)
		if is_equal_approx(bpm, clamped):
			return
		if _is_running:
			var now_usec: int = Time.get_ticks_usec()
			var elapsed_sec: float = float(now_usec - _anchor_usec) / 1000000.0
			_anchor_tick_f += elapsed_sec * ((bpm / 60.0) * float(PPQ))
			_anchor_usec = now_usec
		bpm = clamped
		tempo_changed.emit(bpm)

var _is_running: bool = false
var _anchor_usec: int = 0
var _anchor_tick_f: float = 0.0
var _last_emitted_tick: int = 0
var _tap_times: Array[float] = []


func _ready() -> void:
	set_process(false)


func is_running() -> bool:
	return _is_running


func start() -> void:
	if _is_running:
		return
	_is_running = true
	_anchor_usec = Time.get_ticks_usec()
	_anchor_tick_f = 0.0
	_last_emitted_tick = 0
	set_process(true)
	playback_changed.emit(true)
	pulse.emit(0)


func stop() -> void:
	if not _is_running:
		return
	_is_running = false
	set_process(false)
	playback_changed.emit(false)


func toggle() -> void:
	if _is_running:
		stop()
	else:
		start()


func register_tap() -> void:
	var now_sec: float = float(Time.get_ticks_usec()) / 1000000.0
	if not _tap_times.is_empty() and (now_sec - _tap_times[-1]) > TAP_TIMEOUT_SEC:
		_tap_times.clear()
	_tap_times.append(now_sec)
	if _tap_times.size() > MAX_TAPS:
		_tap_times.pop_front()
	if _tap_times.size() >= 2:
		var span: float = _tap_times[-1] - _tap_times[0]
		if span > 0.05:
			var avg_interval: float = span / float(_tap_times.size() - 1)
			bpm = roundf(60.0 / avg_interval)


func _process(_delta: float) -> void:
	var now_usec: int = Time.get_ticks_usec()
	var elapsed_sec: float = float(now_usec - _anchor_usec) / 1000000.0
	var ticks_per_sec: float = (bpm / 60.0) * float(PPQ)
	var target_tick: int = int(floor(_anchor_tick_f + elapsed_sec * ticks_per_sec))

	if target_tick - _last_emitted_tick > PPQ * 4:
		_anchor_usec = now_usec
		_anchor_tick_f = float(_last_emitted_tick)
		return

	while _last_emitted_tick < target_tick:
		_last_emitted_tick += 1
		pulse.emit(_last_emitted_tick)