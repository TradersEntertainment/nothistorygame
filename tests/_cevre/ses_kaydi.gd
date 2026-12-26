extends Node
## Ses kaydı (EFEKT): bölümü kurcalayan botla (--uslu --hiz=1) oynatır, oyunun GERÇEK karışımını ekransız kaydeder.
##   bash C:/oyun/arac/ses_kaydi.sh 17 [bas_sn] [sn]   → D:/oyun_gecici/efekt_kayit/<bolum>_{hep,soz,efekt}.wav ve _gunluk.txt
## Kanallar: hep = Master, soz = Voice, efekt = SFX. Günlük: SES an ad dosya dB uzaklık · SAYAC çalan, düşen, kesilen, birleşen, yok.

const YOLLAR := {"hep": "Master", "soz": "Voice", "efekt": "SFX"}

var bas := 45.0
var sn := 90.0
var cikti := ""
var surucu := false
var _kay := {}
var _g: FileAccess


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
	await get_tree().create_timer(bas, true, false, true).timeout
	for ad: String in YOLLAR:
		var e := AudioEffectRecord.new()
		e.format = AudioStreamWAV.FORMAT_16_BITS
		var i := AudioServer.get_bus_index(YOLLAR[ad])
		AudioServer.add_bus_effect(i, e)
		e.set_recording_active(true)
		_kay[ad] = e
	var t0 := Time.get_ticks_msec()
	var once: Dictionary = Audio.sayac.duplicate()
	Audio.efekt_caldi.connect(func(ad: String, dosya: String, yer: Variant, db: float) -> void:
		var kam := get_viewport().get_camera_3d()
		var u := -1.0
		if kam != null and yer != null:
			if yer is Vector3:
				u = kam.global_position.distance_to(yer)
			elif is_instance_valid(yer) and (yer as Node).is_inside_tree():
				u = kam.global_position.distance_to((yer as Node3D).global_position)
		_g.store_line("SES %.2f %s %s %.1f %.1f" % [(Time.get_ticks_msec() - t0) / 1000.0, ad, dosya, db, u]))
	await get_tree().create_timer(sn, true, false, true).timeout
	for ad: String in _kay:
		var e: AudioEffectRecord = _kay[ad]
		e.set_recording_active(false)
		e.get_recording().save_to_wav(cikti + "_" + ad + ".wav")
	var s := "SAYAC"
	for k: String in Audio.sayac:
		s += " %s=%d" % [k, int(Audio.sayac[k]) - int(once.get(k, 0))]
	_g.store_line(s)
	_g.close()
	print("SES_KAYDI bitti ", cikti, " ", s)
	get_tree().quit()
