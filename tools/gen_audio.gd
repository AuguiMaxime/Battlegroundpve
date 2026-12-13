extends SceneTree
## Génère les effets sonores du jeu par synthèse (aucun fichier externe).
##   godot --headless --path . -s tools/gen_audio.gd

const RATE := 32000
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 7
	_save("click", _tone(0.05, 900, 600, 0.35, 40))
	_save("place", _mix([_noise(0.12, 0.5, 900, 35), _tone(0.16, 170, 80, 0.8, 18)]))
	_save("buy", _seq([[880, 0.0], [1320, 0.07]], 0.22, 0.4))
	_save("sell", _seq([[1320, 0.0], [1050, 0.06], [1760, 0.12]], 0.2, 0.35))
	_save("refresh", _sweep_noise(0.28, 600, 5000, 0.45))
	_save("freeze", _seq([[2100, 0.0], [2650, 0.05], [3150, 0.1], [3900, 0.15]], 0.3, 0.2))
	_save("upgrade", _seq([[392, 0.0], [523, 0.09], [659, 0.18], [784, 0.27]], 0.5, 0.35))
	_save("power", _mix([_tone(0.5, 220, 880, 0.35, 5), _sweep_noise(0.5, 400, 3000, 0.25)]))
	_save("spell", _mix([_tone(0.45, 700, 1500, 0.25, 7), _tone(0.45, 1050, 2250, 0.18, 7)]))
	_save("fusion", _mix([_seq([[523, 0.0], [659, 0.08], [784, 0.16], [1047, 0.24], [1319, 0.32]], 0.7, 0.32), _noise(0.5, 0.2, 5000, 6)]))
	_save("error", _seq([[200, 0.0], [150, 0.1]], 0.18, 0.5))
	_save("buff", _tone(0.25, 600, 1200, 0.3, 10))
	_save("heal", _seq([[784, 0.0], [988, 0.07]], 0.3, 0.25))
	_save("hit", _mix([_noise(0.14, 0.9, 2200, 30), _tone(0.16, 190, 60, 0.9, 20)]))
	_save("hit_big", _mix([_noise(0.35, 1.0, 1400, 12), _tone(0.4, 130, 35, 1.0, 9)]))
	_save("shot", _mix([_noise(0.22, 1.0, 6000, 26), _tone(0.1, 320, 70, 0.7, 30)]))
	_save("thunder", _mix([_noise(0.9, 1.0, 1500, 5), _noise(0.12, 0.9, 9000, 35), _tone(0.7, 70, 35, 0.6, 5)]))
	_save("wave", _mix([_sweep_noise(0.5, 3000, 300, 0.7), _tone(0.5, 260, 60, 0.6, 7)]))
	_save("explosion", _mix([_noise(0.8, 1.0, 1000, 6), _tone(0.6, 95, 28, 1.0, 6)]))
	_save("death", _mix([_tone(0.45, 260, 55, 0.5, 8), _noise(0.4, 0.4, 900, 9)]))
	_save("shield", _seq([[1568, 0.0], [2093, 0.02]], 0.35, 0.35))
	_save("summon", _mix([_tone(0.35, 140, 420, 0.45, 8), _noise(0.25, 0.2, 2500, 12)]))
	_save("victory", _seq([[523, 0.0], [659, 0.14], [784, 0.28], [1047, 0.42], [784, 0.56], [1047, 0.7]], 1.0, 0.35))
	_save("defeat", _seq([[392, 0.0], [349, 0.22], [311, 0.44], [196, 0.66]], 1.0, 0.4))
	quit()


func _buf(sec: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(sec * RATE))
	return b


func _tone(sec: float, f0: float, f1: float, vol: float, decay: float) -> PackedFloat32Array:
	var b := _buf(sec)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph += TAU * lerpf(f0, f1, t / sec) / RATE
		b[i] = (sin(ph) + 0.25 * sin(ph * 2.0)) * vol * exp(-decay * t) * minf(1.0, t * 400.0)
	return b


func _noise(sec: float, vol: float, cutoff: float, decay: float) -> PackedFloat32Array:
	var b := _buf(sec)
	var a := 1.0 - exp(-TAU * cutoff / RATE)
	var y := 0.0
	for i in b.size():
		y += a * (rng.randf_range(-1, 1) - y)
		b[i] = y * vol * 1.8 * exp(-decay * float(i) / RATE)
	return b


func _sweep_noise(sec: float, c0: float, c1: float, vol: float) -> PackedFloat32Array:
	var b := _buf(sec)
	var y := 0.0
	for i in b.size():
		var t := float(i) / b.size()
		y += (1.0 - exp(-TAU * lerpf(c0, c1, t) / RATE)) * (rng.randf_range(-1, 1) - y)
		b[i] = y * vol * 1.6 * sin(PI * t)
	return b


func _seq(notes: Array, len_sec: float, vol: float) -> PackedFloat32Array:
	var parts := []
	for n: Array in notes:
		var pad := _buf(n[1])
		pad.append_array(_tone(len_sec, n[0], n[0], vol, 5.0 / len_sec))
		parts.append(pad)
	return _mix(parts)


func _mix(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for p: PackedFloat32Array in parts:
		if p.size() > out.size():
			out.resize(p.size())
		for i in p.size():
			out[i] += p[i]
	return out


func _save(sound: String, b: PackedFloat32Array) -> void:
	var peak := 0.001
	for v in b:
		peak = maxf(peak, absf(v))
	var gain := minf(1.0, 0.89 / peak)
	var bytes := PackedByteArray()
	bytes.resize(b.size() * 2)
	for i in b.size():
		var fade := minf(1.0, (b.size() - i) / 300.0)
		bytes.encode_s16(i * 2, int(b[i] * gain * fade * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	w.save_to_wav("res://assets/audio/%s.wav" % sound)
