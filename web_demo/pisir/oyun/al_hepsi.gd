extends RefCounted
## PİŞİRME GİRİŞİ: arac/kapak.sh <bölüm> --kod=C:/oyun/web/pisir/oyun/al_hepsi.gd --kodbekle=640 ile açılır; işleri sırayla koşar, oyunu kapatır.
## Ortam: PISIR_TANIM (tanım dosyası), PISIR_IS ("set,yikim,gece,kisi"), PISIR_KISI (yalnız bu kişiler).

const KLASOR := "C:/oyun/web/pisir/"

var o


func kos(ch: Node, _pl: Node) -> void:
	var tree := ch.get_tree()
	var t0 := Time.get_ticks_msec()
	var ty := OS.get_environment("PISIR_TANIM")
	if ty == "":
		ty = KLASOR + "tanim/urbanin_topu.json"
	var isler := OS.get_environment("PISIR_IS")
	if isler == "":
		isler = "set,yikim,gece,kisi"
	var O: GDScript = load(KLASOR + "oyun/ortak.gd")
	while (ch.get("gun") == null or ch.get("yikim") == null or ch.get("sur_er") == null or ch.get("urban") == null or (ch.get("crew") as Array).size() < 4) and Time.get_ticks_msec() - t0 < 120000:
		await tree.process_frame
	print("PISIR basladi t=%d is=%s" % [Time.get_ticks_msec(), isler])
	for i in 90:
		await tree.process_frame
	o = O.new()
	o.kur(ch, O.json_oku(ty))
	var set_ = (load(KLASOR + "oyun/al_set.gd") as GDScript).new()
	var yik = (load(KLASOR + "oyun/al_yikim.gd") as GDScript).new()
	var kis = (load(KLASOR + "oyun/al_kisi.gd") as GDScript).new()
	o.set_ = set_
	set_.o = o
	set_.capalar()
	if "set" in isler:
		await o.adim("set", func() -> void: set_.al(o), 40.0)
		ch.get_tree().paused = false
	if "yikim" in isler:
		await o.adim("yikim", func() -> void: yik.al(o), 40.0)
	if "gece" in isler:
		await o.adim("gece", func() -> void: yik.gece(o), 40.0)
	if "kisi" in isler:
		var k := {}
		if OS.get_environment("PISIR_KISI") != "":
			k["yalniz"] = Array(OS.get_environment("PISIR_KISI").split(","))
		await o.adim("kisi", func() -> void: kis.al(o, k), 60.0)
	print("PISIR BITTI %d ms" % (Time.get_ticks_msec() - t0))
	tree.quit()
