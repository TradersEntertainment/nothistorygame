extends RefCounted
## Uzaktan kurt uluması (35o gece konağı). Oyunda kurt sesi yoktu, "Kurt!" denirken kısık bir gürültü çalıyordu. Ses dosyası
## yok: ilk istekte kodla örülür ve saklanır. Uluma, ağır yükselip uzun tutulan ve sonunda düşen tek bir gırtlak sesidir:
## temel ses 300-520 Hz, birkaç üst sesi, hafif titremesi, soluğu ve vadinin yankısı vardır.

const HZ := 16000
static var _ses: AudioStreamWAV


static func akis() -> AudioStreamWAV:
	if _ses:
		return _ses
	var sure := 3.6
	var n := int(sure * HZ)
	var ham := PackedFloat32Array()
	ham.resize(n)
	var f1 := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3535
	var soluk := 0.0
	for i in n:
		var t := float(i) / HZ
		if t > 2.7:
			break
		# perde: 0,45 sn'de yükselir, tutulur, son 0,7 sn'de düşer
		var hz := lerpf(290.0, 505.0, smoothstep(0.0, 0.45, t)) - 28.0 * smoothstep(0.5, 1.9, t) - 190.0 * smoothstep(1.95, 2.7, t)
		hz *= 1.0 + 0.007 * sin(t * TAU * 5.1) * smoothstep(0.6, 1.2, t)
		f1 += hz / HZ
		var g := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(2.05, 2.7, t))
		soluk = lerpf(soluk, rng.randf_range(-1.0, 1.0), 0.18)
		var a := f1 * TAU
		ham[i] = g * (0.72 * sin(a) + 0.24 * sin(a * 2.0 + 0.4) + 0.09 * sin(a * 3.0 + 1.1) + 0.03 * sin(a * 4.0) + 0.07 * soluk)
	# vadi yankısı: üç gecikme, her biri daha boğuk
	for y: Array in [[0.19, 0.34], [0.37, 0.24], [0.61, 0.15]]:
		var d := int(float(y[0]) * HZ)
		var bog := 0.0
		for i in range(n - 1, d - 1, -1):
			bog = lerpf(bog, ham[i - d], 0.45)
			ham[i] += bog * float(y[1])
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in n:
		b.encode_s16(i * 2, int(clampf(ham[i] * 0.62, -1.0, 1.0) * 32000.0))
	_ses = AudioStreamWAV.new()
	_ses.format = AudioStreamWAV.FORMAT_16_BITS
	_ses.mix_rate = HZ
	_ses.data = b
	return _ses


## Ulumayı verilen yerden çalar
static func ulu(parent: Node3D, yer: Vector3, db := 0.0, perde := 1.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = akis()
	p.volume_db = db
	p.pitch_scale = perde
	p.unit_size = 14.0
	p.max_distance = 160.0
	p.bus = "SFX"
	parent.add_child(p)
	p.global_position = yer
	p.finished.connect(p.queue_free)
	p.play()
