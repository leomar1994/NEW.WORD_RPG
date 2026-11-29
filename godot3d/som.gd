extends Node
# Efeitos sonoros gerados por código (sem arquivos de áudio). Uso: som.tocar("golpe")

const TX := 22050
var cache := {}
var vozes: Array = []
var fogo: AudioStreamPlayer = null

func _ready() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		vozes.append(p)
	fogo = AudioStreamPlayer.new()
	fogo.stream = _fogo_loop()
	fogo.volume_db = -60.0
	add_child(fogo)
	fogo.play()

func _wav(dados: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(dados.size() * 2)
	for i in dados.size():
		var v := int(clampf(dados[i], -1.0, 1.0) * 32000.0)
		b.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = TX
	w.stereo = false
	w.data = b
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = dados.size()
	return w

func _gerar(nome: String) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	match nome:
		"golpe", "errou":
			var n := int(TX * (0.2 if nome == "golpe" else 0.14))
			var lp := 0.0
			for i in n:
				var t := float(i) / n
				var env := sin(t * PI) * (1.0 - t * 0.3)
				var a := 0.15 + 0.6 * sin(t * PI)
				lp += (rng.randf_range(-1, 1) - lp) * a
				d.append(lp * env * (0.7 if nome == "golpe" else 0.35))
		"acerto":
			var n := int(TX * 0.22)
			for i in n:
				var t := float(i) / n
				var env := pow(1.0 - t, 2.5)
				var f := 140.0 - 70.0 * t
				d.append((sin(TAU * f * float(i) / TX) * 0.8 + rng.randf_range(-1, 1) * 0.5 * (1.0 - t)) * env)
		"dano":
			var n := int(TX * 0.3)
			for i in n:
				var t := float(i) / n
				var env := pow(1.0 - t, 2.0)
				var f := 110.0 - 50.0 * t
				d.append((sin(TAU * f * float(i) / TX) * 0.9 + rng.randf_range(-1, 1) * 0.3) * env)
		"bloqueio":
			var n := int(TX * 0.45)
			for i in n:
				var t := float(i) / n
				var env := pow(1.0 - t, 3.0)
				var s := sin(TAU * 820.0 * float(i) / TX) + 0.7 * sin(TAU * 1330.0 * float(i) / TX) + 0.5 * sin(TAU * 2110.0 * float(i) / TX)
				d.append(s * 0.3 * env + rng.randf_range(-1, 1) * 0.3 * pow(1.0 - t, 12.0))
		"pocao":
			var n := int(TX * 0.5)
			for i in n:
				var t := float(i) / n
				var env := sin(t * PI)
				var bolha := sin(TAU * (6.0 + 6.0 * t) * t)
				var f := 380.0 + 500.0 * fmod(t * 4.0, 1.0)
				d.append(sin(TAU * f * float(i) / TX) * 0.35 * env * maxf(0.0, bolha))
		"nivel":
			var notas := [523.25, 659.25, 783.99, 1046.5]
			var n := int(TX * 0.9)
			for i in n:
				var t := float(i) / TX
				var v := 0.0
				for k in notas.size():
					var t0 := 0.12 * k
					if t >= t0:
						var tt := t - t0
						v += sin(TAU * notas[k] * tt) * exp(-tt * 4.5) * 0.3
				d.append(v)
		"morte":
			var n := int(TX * 0.7)
			for i in n:
				var t := float(i) / n
				var env := pow(1.0 - t, 1.5)
				var f := 220.0 * (1.0 - 0.7 * t)
				d.append((sin(TAU * f * float(i) / TX) * 0.5 + sin(TAU * f * 0.5 * float(i) / TX) * 0.4) * env)
		"monstro":
			var n := int(TX * 0.35)
			for i in n:
				var t := float(i) / n
				var env := sin(t * PI)
				var f := 95.0 + 12.0 * sin(TAU * 18.0 * t)
				var saw := fmod(f * float(i) / TX, 1.0) * 2.0 - 1.0
				d.append(saw * 0.45 * env + rng.randf_range(-1, 1) * 0.12 * env)
		"moeda":
			var n := int(TX * 0.25)
			for i in n:
				var t := float(i) / TX
				var v := sin(TAU * 1568.0 * t) * exp(-t * 18.0) + sin(TAU * 2093.0 * maxf(0.0, t - 0.06)) * exp(-maxf(0.0, t - 0.06) * 14.0) * (1.0 if t > 0.06 else 0.0)
				d.append(v * 0.35)
	return d

func _fogo_loop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var n := TX * 3
	var d := PackedFloat32Array()
	var lp := 0.0
	var estalo := 0.0
	for i in n:
		lp += (rng.randf_range(-1, 1) - lp) * 0.06
		if rng.randf() < 0.0012:
			estalo = rng.randf_range(0.4, 1.0)
		estalo *= 0.992
		d.append(lp * 0.35 + rng.randf_range(-1, 1) * estalo * 0.35)
	# emenda suave do fim com o começo
	var xf := 400
	for i in xf:
		var k := float(i) / xf
		d[n - xf + i] = d[n - xf + i] * (1.0 - k) + d[i] * k
	return _wav(d, true)

func tocar(nome: String, vol_db := 0.0) -> void:
	if not cache.has(nome):
		cache[nome] = _wav(_gerar(nome))
	for p in vozes:
		var ap: AudioStreamPlayer = p
		if not ap.playing:
			ap.stream = cache[nome]
			ap.volume_db = vol_db
			ap.pitch_scale = randf_range(0.93, 1.07)
			ap.play()
			return

# volume da fogueira conforme a distância do herói (em tiles)
func fogo_dist(d: float) -> void:
	if fogo == null:
		return
	var v := clampf(1.0 - d / 12.0, 0.0, 1.0)
	fogo.volume_db = -50.0 + 36.0 * v if v > 0.01 else -80.0
