extends Node
## Ses kaydı (EFEKT): bölümü kurcalayan botla (--uslu --hiz=1) oynatır, oyunun GERÇEK karışımını ekransız kaydeder.
##   bash C:/oyun/arac/ses_kaydi.sh 17 [bas_sn] [sn]   → D:/oyun_gecici/efekt_kayit/<bolum>_{hep,soz,efekt}.wav ve _gunluk.txt
## Kanallar: hep = Master, soz = Voice, efekt = SFX. Günlük: SES an ad dosya dB uzaklık · SAYAC çalan, düşen, kesilen, birleşen, yok.

const YOLLAR := {"hep": "Master", "soz": "Voice", "efekt": "SFX", "muzik": "Music"}

const SON_AN := 218.0      # bassiz.sh 240 sn'de keser: kayıt ondan önce yazılır

var bas := 6.0
var sn := 90.0
var cikti := ""
var surucu := false
var _kay := {}
var _g: FileAccess
var _once := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if surucu:
		return
	var r: Node = load("res://tests/_cevre/ses_kaydi.gd").new()
	r.surucu = true
	r.name = "SesKaydi"
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--kbas": r.bas = float(v)
			"--ksn": r.sn = float(v)
			"--kcikti": r.cikti = v
	get_tree().root.add_child.call_deferred(r)
	r.kos.call_deferred()
	add_child(load("res://tests/_cevre/kurcala.tscn").instantiate())


func kos() -> void:
	_g = FileAccess.open(cikti + "_gunluk.txt", FileAccess.WRITE)
	while get_tree().get_nodes_in_group("persons").is_empty() or get_viewport().get_camera_3d() == null:      # bölüm kurulana dek
		await get_tree().create_timer(0.5, true, false, true).timeout
	var ac := Time.get_ticks_msec() / 1000.0
	while Time.get_ticks_msec() / 1000.0 < ac + bas:
		await get_tree().create_timer(0.25, true, false, true).timeout
	for ad: String in YOLLAR:
		var e := AudioEffectRecord.new()
		e.format = AudioStreamWAV.FORMAT_16_BITS
		var i := AudioServer.get_bus_index(YOLLAR[ad])
		AudioServer.add_bus_effect(i, e)
		e.set_recording_active(true)
		_kay[ad] = e
	var t0 := Time.get_ticks_msec()
	var saat := AudioStreamPlayer.new()      # ses saati: dolu makinede ekransız ses sürücüsü duvar saatinden yavaş akar
	saat.stream = AudioStreamGenerator.new()
	add_child(saat)
	saat.play()
	for yol in ["Voice", "SFX", "Music", "Master"]:      # susan veri yolu kaydı durdurur: duyulmayan 30 Hz (-50 dB) hepsini açık tutar
		var u := AudioStreamPlayer.new()
		u.stream = _ugultu()
		u.volume_db = -50.0
		u.bus = yol
		add_child(u)
		u.play()
	_once = Audio.sayac.duplicate()
	Audio.efekt_caldi.connect(func(ad: String, dosya: String, yer: Variant, db: float) -> void:
		var kam := get_viewport().get_camera_3d()
		var u := -1.0
		if kam != null and yer != null:
			if yer is Vector3:
				u = kam.global_position.distance_to(yer)
			elif is_instance_valid(yer) and (yer as Node).is_inside_tree():
				u = kam.global_position.distance_to((yer as Node3D).global_position)
		_g.store_line("SES %.2f %s %s %.1f %.1f" % [saat.get_playback_position(), ad, dosya, db, u]))
	while Time.get_ticks_msec() < t0 + sn * 1000.0 and Time.get_ticks_msec() < SON_AN * 1000.0:
		await get_tree().create_timer(0.25, true, false, true).timeout
	_yaz()
	get_tree().quit()


## Bot bölümü erken bitirip oyunu kapatırsa eldeki kayıt yine yazılır.
func _exit_tree() -> void:
	if surucu:
		_yaz()


func _yaz() -> void:
	if _kay.is_empty():
		return
	for ad: String in _kay:
		var e: AudioEffectRecord = _kay[ad]
		e.set_recording_active(false)
		var k := e.get_recording()
		if k != null:
			k.save_to_wav(cikti + "_" + ad + ".wav")
	_kay.clear()
	var s := "SAYAC"
	for k: String in Audio.sayac:
		s += " %s=%d" % [k, int(Audio.sayac[k]) - int(_once.get(k, 0))]
	_g.store_line(s)
	_g.close()
	print("SES_KAYDI bitti ", cikti, " ", s)


func _ugultu() -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 44100
	var b := PackedByteArray()
	b.resize(2940)
	for i in 1470:
		b.encode_s16(i * 2, int(30000.0 * sin(TAU * i / 1470.0)))
	w.data = b
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = 1470
	return w
