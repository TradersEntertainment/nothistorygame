class_name Demo
extends Node3D
## DEMO KÖKÜ: tanımı okur, parçaları kurar, perde arkasında ısıtır, "Başla" tıkını bekler, akışı koşar. Demoya özel hiçbir sayı ya da yazı
## burada değildir: hepsi TANIM dosyasındadır (?tanim=<ad> ile başka demo açılır).


static var o: Demo

var tanim := {}
var kopru: Kopru
var girdi: Girdi
var saha: Saha
var yikim: Yikim
var top: Top
var efekt: Efekt
var ses: Ses
var gos: Gosterge
var soz: Soz
var oyuncu: Oyuncu
var nisangah: Nisangah
var dokme: Dokme
var akis: Akis
var bot: Bot
var olcer: Olcer
var kalite: Kalite
var sayac: Sayac
var kisiler := {}
var kalabalik: Kalabalik
var engeller: Array = []     # [Vector2 merkez, Vector2 yarı boy, dönüş] (dünya x-z)
var durum := {}              # seçimlerin ve sonuçların kaydı ("care", "isabet")
var istek := {}              # adımın oyuncudan şu an istediği (Bot okur)
var dt := 0.0                # bu karenin oyun süresi (ağır çekimde küçülür)


signal kare_oldu             # her karede bir kez, bottan sonra, herkesten önce; durdurulunca susar (adımlar buna bağlı yürür)

func _process(x: float) -> void:
	dt = x
	kare_oldu.emit()


func _ekle(n: Node, ad: String) -> Node:
	n.name = ad
	add_child(n)
	return n


func _ready() -> void:
	o = self
	process_priority = -100
	var bas := Time.get_ticks_msec()
	kopru = _ekle(Kopru.new(), "Kopru")
	tanim = Tanim.oku("res://tanim/%s.json" % kopru.param("tanim", "urbanin_topu"))
	Tanim.dil = kopru.dil()
	Tanim.metin_yukle(["res://tanim/metin_oyun.json", "res://tanim/metin_demo.json"])
	if FileAccess.file_exists("ses_%s.pck" % Tanim.dil):
		ProjectSettings.load_resource_pack("ses_%s.pck" % Tanim.dil)
	await _adim(0.05, "saha")
	saha = _ekle(Saha.new(), "Saha")
	saha.kur(tanim)
	var pr: Array = tanim["saha"]["parca"]
	for i in pr.size():
		saha.parca(pr[i])
		await _adim(lerpf(0.05, 0.38, (i + 1.0) / pr.size()), "saha")
	yikim = _ekle(Yikim.new(), "Yikim")
	yikim.kur(saha)
	await _adim(0.44, "saha")
	efekt = _ekle(Efekt.new(), "Efekt")
	efekt.kur(saha)
	top = _ekle(Top.new(), "Top")
	top.kur(tanim["top"], saha)
	dokme = Dokme.new()
	add_child(dokme)
	dokme.kur(top)
	_engeller()
	await _adim(0.50, "kisi")
	kalabalik = _ekle(Kalabalik.new(), "Kalabalik")
	kalabalik.kur(tanim.get("kalabalik", []), saha, self)
	for k: Dictionary in tanim["kisiler"]:
		var n := Figuran.new()
		_ekle(n, k["ad"])
		n.kur(k, saha)
		kisiler[k["ad"]] = n
		await _adim(0.50 + 0.02 * kisiler.size(), "kisi")
	ses = _ekle(Ses.new(), "Ses")
	ses.kur()
	ses.dokum = kopru.param("dokum") != ""
	for s in Ses.efektler():
		ses.yukle(s)
	await _adim(0.62, "ses")
	var mz := {}
	for a: Dictionary in tanim["adimlar"]:
		for k: String in ["muzik", "muzik_son"]:
			if a.has(k):
				mz[a[k]] = true
	ses.hazirla(mz.keys(), ["savas_uzak"], tanim["sozler"])
	await _adim(0.66, "ses")
	girdi = _ekle(Girdi.new(), "Girdi")
	kopru.kilit_degisti.connect(func(v: bool) -> void: girdi.kilitsiz = not v)
	oyuncu = _ekle(Oyuncu.new(), "Oyuncu")
	oyuncu.kur(tanim["oyuncu"], saha, girdi, efekt, ses)
	oyuncu.engeller = engeller
	for q: Dictionary in tanim["saha"].get("esyalar", []):
		oyuncu.el.yere(q, saha)
	nisangah = _ekle(Nisangah.new(), "Nisangah")
	nisangah.kur()
	gos = _ekle(Gosterge.new(), "Gosterge")
	gos.kur()
	soz = _ekle(Soz.new(), "Soz")
	soz.kur(tanim["konusanlar"], gos, ses, girdi)
	soz.basladi.connect(_konusuyor)
	olcer = _ekle(Olcer.new(), "Olcer")
	olcer.dokum = kopru.param("dokum") != ""
	kalite = _ekle(Kalite.new(), "Kalite")
	kalite.kur(self)
	akis = _ekle(Akis.new(), "Akis")
	akis.adim_basladi.connect(func(ad: String) -> void: olcer.bas(ad))
	sayac = _ekle(Sayac.new(), "Sayac")
	sayac.kur(self)
	akis.adim_basladi.connect(func(ad: String) -> void: KareGonder.seri(self, ad))
	if kopru.param("bot") == "1":
		bot = _ekle(Bot.new(), "Bot")
		bot.kur(self)
	oyuncu.isinla(saha.nokta("oyuncu"), saha.nokta("urban") + Vector3(0, 1.5, 0))
	var kur_ms := Time.get_ticks_msec() - bas
	gos.visible = false
	await Isit.kos(self, func(x: float) -> void: kopru.ilerle(0.66 + 0.34 * x, "isit"))
	gos.visible = true
	await _yazi_isit()
	await Isit.durul(self)
	print("OLC KURULUS %d ms (motor acilisindan %d ms) dil=%s" % [kur_ms, Time.get_ticks_msec(), Tanim.dil])
	kopru.baslat.connect(_oyna, CONNECT_ONE_SHOT)
	kopru.hazir()


func _adim(x: float, ad: String) -> void:
	kopru.ilerle(x, ad)
	await get_tree().process_frame


func _oyna() -> void:
	(_ekle(Cevre.new(), "Cevre") as Cevre).kur(self, tanim.get("cevre", {}))
	ses.ortam("savas_uzak")
	kalite.acik = kopru.param("bot") != "1"
	print("OLC BASLADI ekran=%s olcek=%.2f" % [str(DisplayServer.window_get_size()), get_viewport().scaling_3d_scale])
	if kopru.param("gor") != "":
		await Gezgin.kos(self, kopru.param("gor"))
		return
	await akis.kos(self, kopru.param("adim", tanim["basla"]["adim"]))
	olcer.toplam()
	sayac.dur()
	kalite.acik = false
	gos.hedef("")
	gos.arti = false
	if not durum.has("bitis_hazir"):      # geri sarma kamerayı namluda bıraktıysa kart onun üstüne gelir
		await gos.perde(1.0, 0.25)
		_bitis_kamerasi()
		await gos.perde(0.0, 0.4)
		await bekle(1.2)
	kare("bitis")
	await bekle(0.6)
	kopru.bitti(sayac.tutanak(tanim["bitis"]["tutanak"]))
	print("OLC BITTI")
	if not OS.has_feature("web") and KareGonder.acik():      # tarayıcı dışı deneme kendini kapatır
		await bekle_gercek(0.5)
		get_tree().quit()


## Yazılar, portreler ve paneller de perde arkasında bir kez çizilir (harfler ilk çizimde dokuya işlenir, oyun başında takılmasın)
func _yazi_isit() -> void:
	var h := "ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZQWX abcçdefgğhıijklmnoöprsştuüvyzqwx 0123456789 .,:;!?'\"()[]/%·…→-–"
	gos.hedef(h)
	gos.ipucu(h)
	gos.uyari(h)
	gos.buyuk(h, Gosterge.ALTIN, 0.05)
	gos.liste("UI_GUN_TITLE", ["UI_GUN_POWDER", "UI_GUN_AIM"], 1)
	gos.isi = 0.5
	gos.isi_yazi = h
	gos.isaret = saha.hedef
	soz.isit(h)
	for i in 3:
		await get_tree().process_frame
	soz.sus()
	gos.hedef("")
	gos.ipucu("")
	gos.uyari("")
	gos.liste("", [], -1)
	gos.isi = -1.0
	gos.isaret = Vector3.INF


## Tanımdaki kutular (topun yerelinde [x, z, yarı en, yarı boy]): oyuncu, yamaklar ve bot bunların çevresinden dolanır
func _engeller() -> void:
	for e: Array in tanim["saha"]["engeller"]:
		engeller.append([Vector2(saha.top_yeri.x + e[0], saha.top_yeri.z + e[1]), Vector2(e[2], e[3]), 0.0])
	var g: Array = tanim["saha"]["gezinme"]
	Yol.kur(engeller, Rect2(saha.top_yeri.x + g[0], saha.top_yeri.z + g[2], g[1] - g[0], g[3] - g[2]))


func _konusuyor(kim: String, sn: float) -> void:
	for k: Dictionary in tanim["kisiler"]:
		if k.get("konusan", "") == kim and kisiler.has(k["ad"]):
			(kisiler[k["ad"]] as Figuran).konus(sn)
		if k.get("konusan", "") == kim and kisiler.has(k["ad"]) and not (kisiler[k["ad"]] as Figuran).yuruyor():
			(kisiler[k["ad"]] as Figuran).bak(oyuncu.kam.global_position)


func herkes_yerine() -> void:
	for k: String in kisiler:
		(kisiler[k] as Figuran).yerine(saha.nokta("top"))


## Bitiş görüntüsü: açılan gediğin önünde ağır ağır yaklaşan kamera (kart bunun üstüne gelir, "kareyi kaydet" bunu alır)
## Topun ağzının önünde (4 m) görevli kimse yok mu
func agiz_bos() -> bool:
	for k: String in kisiler:
		if (kisiler[k] as Node3D).global_position.distance_to(top.agiz().origin * Vector3(1, 0, 1) + Vector3(0, top.position.y, 0)) < 4.0:
			return false
	return true


func _bitis_kamerasi() -> void:
	var b: Dictionary = tanim["bitis"]["kamera"]
	var g := saha.hedef + Tanim.v3(b["goz"])
	var k := saha.hedef + Tanim.v3(b["bak"])
	var s := {"t": 0.0}      # sözlük: iç işlev sayıyı burada tutar
	oyuncu.kamera(func(x: float) -> Transform3D:
		s["t"] += x
		var u: float = 1.0 - exp(-float(s["t"]) * 0.09)
		return Transform3D(Basis.IDENTITY, g.lerp(k, u * 0.35)).looking_at(k, Vector3.UP), 0.001)
	oyuncu.fov = b["gorus"]
	efekt.cokme_tozu(Vector3(yikim.position.x, saha.ova_y, float(saha.sur["dis_z"][1]) + 1.0), 9.0, 0.6)


func el_birak() -> void:
	oyuncu.el.egim = 0.0
	if oyuncu.el.tutulan != "":
		oyuncu.el.birak()


# ------------------------------------------------------------------ bekleme ve kare
func kare_bekle() -> void:
	await kare_oldu


## Oyun süresiyle bekler (durdurulunca ve ağır çekimde uzar)
func bekle(sn: float) -> void:
	await get_tree().create_timer(sn, false).timeout


## Gerçek süreyle bekler (ağır çekim uzatmaz; durdurma uzatır)
func bekle_gercek(sn: float) -> void:
	await get_tree().create_timer(sn, false, false, true).timeout


func kare(ad: String) -> void:
	if KareGonder.acik():
		KareGonder.cek(self, ad)
		_seri(ad)


## ?seri=ad/0.15/8: o kareden sonra 0,15 sn arayla 8 kare daha (hareketli işe bakmak için)
func _seri(ad: String) -> void:
	for x in kopru.param("seri").split(";", false):
		var q := x.split("/")
		if q.size() < 3 or q[0] != ad:
			continue
		for i in int(q[2]):
			await bekle(float(q[1]))
			KareGonder.cek(self, "%s_%02d" % [ad, i + 1])


func kare_sonra(ad: String, sn: float) -> void:
	if KareGonder.acik():
		await bekle_gercek(sn)
		kare(ad)
