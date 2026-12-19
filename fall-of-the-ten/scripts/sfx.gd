class_name Sfx
extends RefCounted
## Procedurally generated sound effects (no audio asset files needed).

static var cache := {}

static func warm() -> void:
	for n in ["hit", "swing", "crack", "boom", "ui", "tick", "magic", "drone", "wind", "roar"]:
		get_stream(n)

static func get_stream(n: String) -> AudioStreamWAV:
	if cache.has(n):
		return cache[n]
	var s: AudioStreamWAV
	match n:
		"hit":
			s = _make(0.18, func(t: float, _d: float) -> float:
				return (randf() * 2.0 - 1.0) * exp(-t * 26.0) * 0.8 + sin(t * TAU * 110.0) * exp(-t * 18.0) * 0.6)
		"swing":
			s = _make(0.2, func(t: float, d: float) -> float:
				return (randf() * 2.0 - 1.0) * sin(t / d * PI) * 0.35)
		"crack":
			s = _make(0.35, func(t: float, _d: float) -> float:
				return (randf() * 2.0 - 1.0) * exp(-t * 55.0) + sin(t * TAU * 70.0) * exp(-t * 11.0) * 0.8)
		"boom":
			s = _make(1.3, func(t: float, _d: float) -> float:
				return sin(TAU * (62.0 - 25.0 * t) * t) * exp(-t * 2.6) + (randf() * 2.0 - 1.0) * exp(-t * 9.0) * 0.5)
		"roar":
			s = _make(1.6, func(t: float, d: float) -> float:
				var env: float = sin(t / d * PI)
				return (sin(TAU * 48.0 * t + sin(TAU * 7.0 * t) * 3.0) * 0.5 + (randf() * 2.0 - 1.0) * 0.35) * env)
		"ui":
			s = _make(0.12, func(t: float, _d: float) -> float:
				return sin(TAU * 660.0 * t) * exp(-t * 20.0) * 0.4)
		"tick":
			s = _make(0.07, func(t: float, _d: float) -> float:
				return sin(TAU * 1100.0 * t) * exp(-t * 50.0) * 0.4)
		"magic":
			s = _make(1.0, func(t: float, d: float) -> float:
				return sin(TAU * (260.0 + 900.0 * t) * t) * sin(t / d * PI) * 0.45)
		"drone":
			s = _make(4.0, func(t: float, _d: float) -> float:
				return sin(TAU * 55.0 * t) * 0.4 + sin(TAU * 82.5 * t) * 0.25 + sin(TAU * 110.0 * t + sin(TAU * 0.25 * t) * 2.0) * 0.1, true)
		"wind":
			var st := [0.0]
			s = _make(3.0, func(_t: float, _d: float) -> float:
				st[0] = st[0] * 0.93 + (randf() * 2.0 - 1.0) * 0.07
				return st[0] * 3.2, true)
		_:
			s = _make(0.05, func(_t: float, _d: float) -> float: return 0.0)
	cache[n] = s
	return s

static func _make(dur: float, f: Callable, loop := false, rate := 11025) -> AudioStreamWAV:
	var n := int(dur * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var v: float = clampf(f.call(t, dur), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = data
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = n
	return s
