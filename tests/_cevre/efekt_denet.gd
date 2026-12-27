extends Node3D
## Ses efekti denetimi (EFEKT). Ne yapar: betiklerde çağrılan her ses adı tabloda ve diskte var mı, havuz ses düşürüyor mu, aynı ses üst üste
## biniyor mu, uzak top geç ve uzak kayıtla mı geliyor. Nasıl koşulur: bash C:/oyun/arac/bassiz.sh res://tests/_cevre/efekt_denet.tscn
## Ayarlar: yok; çıktı "EFEKT_DENET gecti=N kaldi=M" satırı ve kalanların listesi.

const Tablo := preload("res://scripts/ses/efekt_tablo.gd")
var gecti := 0
var kaldi := 0


func _bak(ne: String, ok: bool, ek: Variant = "") -> void:
	if ok:
		gecti += 1
	else:
		kaldi += 1
		print("KALDI ", ne, " ", ek)


func _var(ad: String) -> bool:
	return ResourceLoader.exists(Audio.SFX_DIR + ad + ".ogg") or ResourceLoader.exists(Audio.SFX_DIR + ad + "_1.ogg")


func _ready() -> void:
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	for a: String in Tablo.AILE:
		_bak("dosya " + a, _var(a))
	for e: String in Tablo.ESKI:
		_bak("eski " + e, Tablo.AILE.has(Tablo.ESKI[e][0]))
	for i: String in Tablo.IS:
		_bak("is " + i, Tablo.AILE.has(Tablo.IS[i][0]))
	for v: String in Audio.STINGERS:
		for p: Array in Audio.STINGERS[v]:
			_bak("vurgu " + v, Tablo.AILE.has(p[0]), p)
	var adlar := {}
	_tara("res://scripts", adlar)
	for ad: String in adlar:
		if ad.ends_with("_"):      # sonu kodda eklenen ad ("footstep_" + zemin)
			continue
		_bak("cagrilan " + ad, _var(Tablo.coz(ad)[0]), adlar[ad])
	print("cagrilan ad: ", adlar.size())
	# havuz: aynı anda 40 ayrı ses; önemliler çalar, önemsizler yer verir
	await get_tree().create_timer(0.3).timeout
	var once: Dictionary = Audio.sayac.duplicate()
	var hepsi: Array = Tablo.AILE.keys()
	for i in 40:
		Audio.sfx(hepsi[i], -40.0)
	var onemli := Audio.efekt("kilic", null, -30.0)
	_bak("dolu havuzda onemli ses calar", onemli != null and onemli.playing)
	print("havuz 40 ses: ", _fark(once))
	await get_tree().create_timer(3.0).timeout
	once = Audio.sayac.duplicate()
	for i in 6:
		Audio.sfx("cuval", -30.0)
	var f := _fark(once)
	_bak("ayni an ayni ses binmez", f["calan"] == 1 and f["birlesen"] == 5, f)
	await get_tree().create_timer(0.1).timeout
	once = Audio.sayac.duplicate()
	Audio.sfx("cuval", -30.0)
	_bak("100 ms sonra yeniden calar", _fark(once)["calan"] == 1)
	# konumlu: izler, uzakta susar
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(0, 0, -5)
	var p := Audio.efekt("davul", n) as AudioStreamPlayer3D
	_bak("konumlu calar", p != null and p.playing)
	n.position = Vector3(3, 0, -5)
	await get_tree().process_frame
	await get_tree().process_frame
	_bak("kaynagi izler", p != null and p.global_position.distance_to(n.position) < 0.01, p.global_position if p else null)
	n.free()
	await get_tree().process_frame
	_bak("kaynak silinince ses surer", p != null and p.playing)
	once = Audio.sayac.duplicate()
	Audio.sfx_at("kumas", Vector3(0, 0, -60))
	_bak("menzil disinda yer tutmaz", _fark(once)["calan"] == 0)
	var duy := []
	Audio.efekt_caldi.connect(func(ad: String, d: String, _y: Variant, _db: float) -> void: duy.append([ad, d, Time.get_ticks_msec()]))
	var t0 := Time.get_ticks_msec()
	Audio.sfx_at("top", Vector3(0, 0, -340))
	Audio.sfx_at("top", Vector3(0, 0, -10))
	await get_tree().create_timer(1.6).timeout
	_bak("yakin top hemen", duy.size() == 2 and duy[0][1] == "top", duy)
	_bak("uzak top 1 sn sonra, uzak kayitla", duy.size() == 2 and duy[1][1] == "top_uzak" and absf(duy[1][2] - t0 - 1000.0) < 120.0, [duy, t0])
	# eski ad aynı yükseklikte yeni kaydı çalar
	var c := Tablo.coz("land_thud", 1.0)
	_bak("eski ad cevrilir", c[0] == "esya_koy" and absf(float(c[1]) + 26.8 - 23.3) < 3.0, c)
	Audio.stinger("parry")
	Audio.stinger("banner")
	await get_tree().create_timer(1.2).timeout
	print("sayac ", Audio.sayac)
	print("EFEKT_DENET gecti=%d kaldi=%d" % [gecti, kaldi])
	get_tree().quit()


func _fark(o: Dictionary) -> Dictionary:
	var r := {}
	for k: String in o:
		r[k] = Audio.sayac[k] - o[k]
	return r


func _tara(yol: String, adlar: Dictionary) -> void:
	var rx := RegEx.create_from_string("(?:sfx|sfx_at|efekt|_uzak_ses|ses_at)(?:\\.bind)?\\((?:[A-Za-z_]+, )?&?\"([a-z_0-9]+)\"(?: if [^\"]+ else \"([a-z_0-9]+)\")?")
	for d in DirAccess.get_directories_at(yol):
		_tara(yol + "/" + d, adlar)
	for f in DirAccess.get_files_at(yol):
		if not f.ends_with(".gd"):
			continue
		for m in rx.search_all(FileAccess.get_file_as_string(yol + "/" + f)):
			for i in [1, 2]:
				if m.get_string(i) != "" and not adlar.has(m.get_string(i)):
					adlar[m.get_string(i)] = f
