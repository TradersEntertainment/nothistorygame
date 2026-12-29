class_name Ses
extends Node
## SES: efekt havuzu, müzik döngüsü, konuşma. Tarayıcıda "Sample" kipi: veriyolu efekti yok, ses düzeyi çalgıdan. Ana ses -3 dB.
## cal("top", 3.0, 1.0) · cal("gulle_yer", 0, 1, yer): yer verilirse uzaklığa göre kısılır ve sağa sola oturur · muzik("bekle")

const HAVUZ := 14
const MUZIK_DB := -13.0
const ORTAM_DB := -20.0

var _aile := {}
var _sozler := {}
var _tut: Array = []
var _p: Array[AudioStreamPlayer] = []
var _p3: Array[AudioStreamPlayer3D] = []
var _m: Array[AudioStreamPlayer] = []
var _mi := 0
var _mad := ""
var _ortam: AudioStreamPlayer
var _soz: AudioStreamPlayer
var _kis := 0.0


func kur() -> void:
	AudioServer.set_bus_volume_db(0, -3.0)
	for i in HAVUZ:
		var a := AudioStreamPlayer.new()
		add_child(a)
		_p.append(a)
	for i in 8:
		var a := AudioStreamPlayer3D.new()
		a.unit_size = 12.0
		a.max_distance = 400.0
		a.attenuation_filter_cutoff_hz = 20500.0
		add_child(a)
		_p3.append(a)
	for i in 2:
		var a := AudioStreamPlayer.new()
		a.volume_db = -60.0
		add_child(a)
		_m.append(a)
	_soz = AudioStreamPlayer.new()
	add_child(_soz)
	_ortam = AudioStreamPlayer.new()
	add_child(_ortam)


## Efektleri önceden açar (oyun sırasında dosya açılmasın)
func yukle(ad: String) -> void:
	var l: Array[AudioStream] = []
	for i in range(1, 6):
		var y := "res://ses/efekt/%s_%d.ogg" % [ad, i]
		if not ResourceLoader.exists(y):
			break
		l.append(load(y))
		_ac(l[-1])
	_aile[ad] = l


## Tarayıcı kipinde ses ilk çalındığı an açılır (oyun 100-400 ms donar): perde arkasında önceden açtırılır
func _ac(s: AudioStream) -> void:
	if OS.has_feature("web") and s.can_be_sampled() and not AudioServer.is_stream_registered_as_sample(s):
		AudioServer.register_stream_as_sample(s)


## Müzikler, ortam sesi ve bu demonun sözleri de önceden açılır
func hazirla(muzikler: Array, ortamlar: Array, sozler: Array) -> void:
	for m: String in muzikler:
		var s := load("res://ses/muzik/%s.mp3" % m) as AudioStreamMP3
		s.loop = true
		_ac(s)
		_tut.append(s)      # tutulmazsa kayıt silinir, ilk çalışta yeniden açılır
	for m: String in ortamlar:
		var s := load("res://ses/efekt/%s_1.ogg" % m) as AudioStreamOggVorbis
		s.loop = true
		_ac(s)
		_tut.append(s)
	for k: String in sozler:
		var b := FileAccess.get_file_as_bytes("res://ses/%s/%s.mp3" % [Tanim.dil, k])
		if b.is_empty():
			print("HATA söz sesi yok ", k)
			continue
		var s := AudioStreamMP3.new()
		s.data = b
		_ac(s)
		_sozler[k] = s


static func efektler() -> PackedStringArray:
	var ad := {}
	for f in ResourceLoader.list_directory("res://ses/efekt"):
		var i := f.rfind("_")
		if i > 0:
			ad[f.substr(0, i)] = true
	return PackedStringArray(ad.keys())


func cal(ad: String, db := -6.0, perde := 1.0, yer := Vector3.INF) -> void:
	if not _aile.has(ad):
		yukle(ad)
	var l: Array = _aile[ad]
	if l.is_empty():
		return
	var s: AudioStream = l[randi() % l.size()]
	var pr := perde * randf_range(0.96, 1.04)
	if yer != Vector3.INF:
		for a in _p3:
			if not a.playing:
				a.stream = s
				a.volume_db = db
				a.pitch_scale = pr
				a.global_position = yer
				a.play()
				return
		return
	var en: AudioStreamPlayer = _p[0]
	for a in _p:
		if not a.playing:
			en = a
			break
	en.stream = s
	en.volume_db = db
	en.pitch_scale = pr
	en.play()


func ortam(ad: String, db := ORTAM_DB) -> void:
	var s := load("res://ses/efekt/%s_1.ogg" % ad) as AudioStreamOggVorbis
	s.loop = true
	_ortam.stream = s
	_ortam.volume_db = db
	_ortam.play()


func muzik(ad: String, gecis := 1.6) -> void:
	if ad == _mad:
		return
	_mad = ad
	var eski := _m[_mi]
	_mi = 1 - _mi
	var y := _m[_mi]
	var s := load("res://ses/muzik/%s.mp3" % ad) as AudioStreamMP3
	s.loop = true
	y.stream = s
	y.volume_db = -40.0
	y.play()
	var t := create_tween().set_ignore_time_scale(true).set_parallel(true)
	t.tween_property(y, "volume_db", MUZIK_DB, gecis)
	if eski.playing:
		t.tween_property(eski, "volume_db", -50.0, gecis)
		t.chain().tween_callback(eski.stop)


## Büyük gürültüde müzik bir an çekilir
func kis(db: float, sn: float) -> void:
	var y := _m[_mi]
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(y, "volume_db", MUZIK_DB + db, 0.05)
	t.tween_interval(sn * 0.4)
	t.tween_property(y, "volume_db", MUZIK_DB, sn * 0.6)


## Konuşma: ses_<dil>.pck içindeki ham mp3. Dönüş: süre (sn), yoksa 0
func soz(anahtar: String) -> float:
	var s: AudioStreamMP3 = _sozler.get(anahtar)
	if s == null:
		return 0.0
	_soz.stream = s
	_soz.volume_db = 1.0
	_soz.play()
	return s.get_length()


func soz_sus() -> void:
	_soz.stop()
