class_name Ses
extends Node
## SES: efekt havuzu, müzik döngüsü, konuşma. Tarayıcıda "Sample" kipi: veriyolu efekti yok, ses düzeyi çalgıdan. Ana ses -3 dB.
## cal("top", 3.0, 1.0) · cal("gulle_yer", 0, 1, yer): yer verilirse uzaklığa göre kısılır ve sağa sola oturur · muzik("bekle")

const HAVUZ := 14
const MUZIK_DB := -13.0
const ORTAM_DB := -20.0

var _aile := {}
var _sozler := {}
var _duzey := {}          # söz → dB: kayıtların güç farkı çalarken dengelenir (alet/soz_duzey.py yazar)
var _tut: Array = []
var _p: Array[AudioStreamPlayer] = []
var _p3: Array[AudioStreamPlayer3D] = []
var _m: Array[AudioStreamPlayer] = []
var _mi := 0
var _mad := ""
var _ortam: AudioStreamPlayer
var _soz: AudioStreamPlayer
var _kis := 0.0
var dokum := false        # ?dokum=1: her sesin anı, dosyası ve düzeyi yazılır; alet/karisim.py bundan karışımı kurup tepe ve söz payını ölçer


func _yaz(tur: String, s: AudioStream, ad: String, db: float, perde := 1.0) -> void:
	if dokum:
		print("OLC SES %d %s %s %.1f %.3f" % [Time.get_ticks_msec(), tur, s.resource_path.get_file() if s != null and s.resource_path != "" else ad, db, perde])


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
	if FileAccess.file_exists("res://tanim/soz_duzey.json"):
		_duzey = Tanim.oku("res://tanim/soz_duzey.json")
	for m: String in muzikler:
		var s := _muzik_ac(m)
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


## Müzik dosyası ogg ya da mp3 olabilir
static func _muzik_ac(ad: String) -> AudioStream:
	var y := "res://ses/muzik/%s." % ad
	var s: AudioStream = load(y + ("ogg" if ResourceLoader.exists(y + "ogg") else "mp3"))
	s.set("loop", true)
	return s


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
				var km := get_viewport().get_camera_3d()
				_yaz("efekt", s, ad, minf(db - 20.0 * log(maxf(0.1, km.global_position.distance_to(yer) / a.unit_size)) / log(10.0), 3.0) if km else db, pr)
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
	_yaz("efekt", s, ad, db, pr)


func ortam(ad: String, db := ORTAM_DB) -> void:
	var s := load("res://ses/efekt/%s_1.ogg" % ad) as AudioStreamOggVorbis
	s.loop = true
	_ortam.stream = s
	_ortam.volume_db = db
	_ortam.play()
	_yaz("ortam", s, ad, db)


func muzik(ad: String, gecis := 1.6) -> void:
	if ad == _mad:
		return
	_mad = ad
	_yaz("muzik", _muzik_ac(ad) if ad != "" else null, "-", MUZIK_DB, gecis)
	var eski := _m[_mi]
	if ad == "":      # yalnız susar
		if eski.playing:
			var t2 := create_tween().set_ignore_time_scale(true)
			t2.tween_property(eski, "volume_db", -50.0, gecis)
			t2.tween_callback(eski.stop)
		return
	_mi = 1 - _mi
	var y := _m[_mi]
	y.stream = _muzik_ac(ad)
	y.volume_db = -40.0
	y.play()
	var t := create_tween().set_ignore_time_scale(true).set_parallel(true)
	t.tween_property(y, "volume_db", MUZIK_DB, gecis)
	if eski.playing:
		t.tween_property(eski, "volume_db", -50.0, gecis)
		t.chain().tween_callback(eski.stop)


## Büyük gürültüde müzik bir an çekilir
func kis(db: float, sn: float) -> void:
	_yaz("kis", null, "-", db, sn)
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
	_soz.volume_db = 1.0 + float((_duzey.get(Tanim.dil, {}) as Dictionary).get(anahtar, 0.0))
	_soz.play()
	_yaz("soz", null, anahtar, _soz.volume_db)
	return s.get_length()


## Bütün sesler birden kesilir (donan kare); müzik sonra yeniden istenir
func sus() -> void:
	for a: Node in _p + _p3 + _m + [_ortam]:
		a.call("stop")
	_yaz("sus", null, "-", 0.0)
	_mad = ""


func soz_sus() -> void:
	if _soz.playing:
		_yaz("soz_sus", null, "-", 0.0)
	_soz.stop()
