extends Node3D
## Yol karşılaşmalarının mantık denemesi (bassiz.sh res://tests/_cevre/acik_karsilasma.tscn): sesler, süzgeç, torba, sayaç,
## görünmeden belirme, her olayın kurulması / sonucu / kaldırılması, düğüm sızıntısı, istem, süre.

const KR := preload("res://scripts/acikdunya/karsilasma.gd")
const OL := preload("res://scripts/acikdunya/karsilasma_olay.gd")
var pl: Player
var hud: Hud
var k: Node3D
var hata := 0
var son := {}
var odul := {}


## Çıktı dosyaya da yazılır: süre dolup süreç kesilirse ekrana basılanlar tamponda kaybolur
var _gunluk: FileAccess

func _yaz(t: String) -> void:
	print(t)
	if _gunluk:
		_gunluk.store_line(t)
		_gunluk.flush()


func _bak(iyi: bool, ne: String) -> void:
	if not iyi:
		hata += 1
	_yaz(("tamam  " if iyi else "KALDI  ") + ne)


func _kutu(boy: Vector3, yer: Vector3) -> void:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = boy
	s.shape = x
	b.add_child(s)
	b.position = yer
	add_child(b)


func _sn(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	seed(7)
	DirAccess.make_dir_recursive_absolute("D:/oyun_gecici/karsilasma")
	_gunluk = FileAccess.open("D:/oyun_gecici/karsilasma/deneme_%s.txt" % ("_".join(OS.get_cmdline_user_args()) if not OS.get_cmdline_user_args().is_empty() else "hepsi"), FileAccess.WRITE)
	# Süre dolmadan kendisi kapanır (bassiz.sh kesince çıktı kaybolur). Bağımsız değişken: denenecek olaylar (yoksa hepsi) ya da "mantik"
	var bas := Time.get_ticks_msec()
	get_tree().create_timer(1.0, true, false, true).timeout.connect(_bekci.bind(bas))
	_yaz("basladi %d ms" % bas)
	_kutu(Vector3(600, 1, 600), Vector3(0, -0.5, 0))
	hud = Hud.new()
	add_child(hud)
	pl = Player.new()
	pl.position = Vector3(0, 0.05, 0)
	add_child(pl)
	pl.hand_style = "tolga"
	GameState.bag = ["phone", "chickpeas"] as Array[String]
	k = KR.kur(self, {"yer": "BYZ", "donem": "siege", "bolum": "9", "gece": false})
	k.test_on = true
	k.set_process(false)
	k.bitti.connect(func(a: String, s: String) -> void: son[a] = s)
	k.odul.connect(func(a: String, t: String, n: int) -> void: odul[a] = "%s %d" % [t, n])
	await _sn(0.5)
	_sesler()
	_suzgec()
	_torba()
	var arg := OS.get_cmdline_user_args()
	if arg.is_empty() or "mantik" in arg:
		await _saat()
		await _omur()
		await _gece_eli()
	if arg.is_empty() or "esya" in arg:
		await _esya_dene()
	if not "mantik" in arg and not "esya" in arg:
		await _olaylar()
	if not "esya" in arg:
		await _sure()
	_yaz("SONUC hata=%d" % hata)
	get_tree().quit()


func _bekci(bas: int) -> void:
	if Time.get_ticks_msec() > 222000:
		_yaz("BEKCI: süre doldu (olay %s), SONUC hata=%d" % [k.canli(), hata])
		get_tree().quit()
		return
	get_tree().create_timer(1.0, true, false, true).timeout.connect(_bekci.bind(bas))


func _sesler() -> void:
	var m := FileAccess.get_file_as_string("res://scripts/acikdunya/karsilasma_olay.gd")
	var re := RegEx.create_from_string("\"((?:DST|CL_BARK|NPC_CROWD|D6A|D31O)_[A-Z0-9_]+(?:%d)?)\"")
	var yok: Array = []
	var n := 0
	for e in re.search_all(m):
		var a := e.get_string(1)
		for x: String in ([a] if not a.ends_with("%d") else range(1, 4 if "FEZ" in a else 5).map(func(i: int) -> String: return a % i)):
			n += 1
			for d in ["tr", "en"]:
				if not ResourceLoader.exists("res://assets/audio/voice/%s/%s.mp3" % [d, x]):
					yok.append(d + "/" + x)
	_bak(yok.is_empty() and n > 25, "sesler: %d söz anahtarı, eksik %s" % [n, yok])
	for a in ["UI_CH11_HELP", "UI_PROMPT6_GOAT", "UI_C21_LEB", "UI_PROMPT_TALK_TO", "MG_HAG_AKCE", "UI_STREET_FISHER", "SPK_HERALD"]:
		if tr(a) == a:
			_bak(false, "yazı yok: " + a)


func _suzgec() -> void:
	var g := func(y: String, d: String, gece: bool, b := "9") -> Array:
		k.ayarla({"yer": y, "donem": d, "gece": gece, "bolum": b})
		return k.uygunlar()
	_yaz("  sehir gunduz %s" % [g.call("BYZ", "siege", false)])
	_yaz("  sehir gece   %s" % [g.call("BYZ", "siege", true)])
	_yaz("  galata       %s" % [g.call("GAL", "siege", false)])
	_yaz("  ordugah      %s" % [g.call("CAMP", "siege", false)])
	_yaz("  ordugah gece %s" % [g.call("CAMP", "siege", true)])
	_yaz("  fetih 31o    %s" % [g.call("BYZ", "conq", false, "31o")])
	_yaz("  edirne       %s" % [g.call("CAMP", "pre", false, "33o")])
	_bak(not "dervis" in g.call("BYZ", "siege", false) and "dervis" in g.call("CAMP", "siege", false), "derviş yalnız ordugâhta")
	_bak(not "top" in g.call("BYZ", "conq", false) and not "satici" in g.call("BYZ", "conq", false), "fetihten sonra top ve satıcı şakası yok")
	_bak(not "cocuk" in g.call("BYZ", "siege", true) and "devriye" in g.call("BYZ", "siege", true), "gece çocuk yok, devriye var")
	k.ayarla({"yer": "BYZ", "donem": "siege", "gece": false, "bolum": "25"})
	k._bag_t = -9999
	_bak(k._kapali(), "gizlilik bölümünde (25) kapalı")
	k.ayarla({"gizli": false})
	_bak(not k._kapali(), "gizli=false (yolda) ise 25'te açık")
	k.ayar.erase("gizli")
	k.ayarla({"bolum": "9"})
	k._bag_t = -9999
	_bak(not k._kapali(), "bölüm 9'da açık")
	_bak(not "tellal" in g.call("BYZ", "conq", false, "39o") and "tellal" in g.call("BYZ", "conq", false, "31o"), "tellal 39o'da yok, 31o'da var")
	# Ayar verilmezse yer, dönem ve gece bölümden bulunur
	for a in ["yer", "donem", "gece"]:
		k.ayar.erase(a)
	var bul := func(b: String) -> String:
		k.ayarla({"bolum": b})
		k._bag_t = -9999
		var c: Dictionary = k._baglam()
		return "%s %s %s" % [c["yer"], c["donem"], "gece" if c["gece"] else "gunduz"]
	_bak(bul.call("17o") == "CAMP siege gece", "ayarsız 17o: " + bul.call("17o"))
	_bak(bul.call("24") == "BYZ siege gunduz", "ayarsız 24: " + bul.call("24"))
	_bak(bul.call("31o") == "BYZ conq gunduz", "ayarsız 31o: " + bul.call("31o"))
	_bak(k._donem("siege", k._vakit("38o", true)) == "conq" and k._donem("siege", k._vakit("38o", false)) == "siege", "38o bitince fetih, başında kuşatma")
	k.ayarla({"yer": "BYZ", "donem": "siege", "gece": false, "bolum": "9"})
	k._bag_t = -9999


func _torba() -> void:
	GameState.flags.erase("karsilasma")
	k._bag_t = -9999
	var u: int = k.uygunlar().size()
	var sira: Array = []
	var ardisik := 0
	for i in u * 3:
		var a: String = k._sec()
		if a == "":
			_bak(false, "torba boş döndü (%d. seçim)" % i)
			return
		var d: Dictionary = k._defter()
		d["gorulen"].append(a)
		if not sira.is_empty() and OL.TABLO[sira[-1]]["tur"] == OL.TABLO[a]["tur"]:
			ardisik += 1
		d["son"] = a
		sira.append(a)
	var tekil := {}
	for a in sira.slice(0, u):
		tekil[a] = true
	var pes := 0
	for i in range(1, sira.size()):
		pes += int(sira[i] == sira[i - 1])
	_bak(tekil.size() == u, "torba: ilk %d olayın hepsi ayrı" % u)
	_bak(pes == 0, "aynı olay art arda gelmiyor (3 tur, %d olay; aynı tür art arda %d)" % [sira.size(), ardisik])
	GameState.flags.erase("karsilasma")


func _saat() -> void:
	pl.velocity = Vector3.ZERO
	for i in 1000:
		k._dusun(0.2)
	_bak(k._sayac == 0.0 and k.canli() == "", "oyuncu 200 sn duruyor: sayaç işlemiyor, olay yok")
	var sureler: Array = []
	var kotu := 0
	for tur in 12:
		k.temizle()
		k._yeni_aralik()
		var t := 0.0
		while k.canli() == "" and t < 200.0:
			pl.velocity = Vector3(0, 0, -3.2)
			var d := KR.DUSUN if k._aday == "" else KR.ARAMA
			k._dusun(d)
			t += d
		sureler.append(roundi(t))
		if k.canli() != "":
			var p: Vector3 = k.olay().kok.global_position
			var m := p.distance_to(pl.global_position)
			if m < KR.ACIK_UZAK - 1.0 and k.gorunur(p):
				kotu += 1
			if m < KR.YAKIN - 1.0:
				kotu += 1
	var en_az: int = sureler.min()
	var en_cok: int = sureler.max()
	_bak(en_az >= 40 and en_cok <= 100, "yürürken olay aralığı (sn): %s" % [sureler])
	_bak(kotu == 0, "hiçbir olay oyuncunun gözü önünde belirmiyor")
	k.temizle()
	pl.velocity = Vector3.ZERO
	await _sn(0.3)


func _hazir_bekle() -> void:
	while k.olay() and not k.olay().hazir:
		await get_tree().process_frame


## Kurulan olay oyuncu yaklaşmadan silinmesin; yanından geçilen ve sapılan olay silinsin
func _omur() -> void:
	k.set_process(true)
	pl.global_position = Vector3(0, 0.05, 0)
	pl.face(Vector3(0, 1.0, -50))
	_kutu(Vector3(80, 8, 1), Vector3(0, 4, -28))
	var duvar := get_child(get_child_count() - 1)
	await _sn(0.3)
	GameState.flags.erase("karsilasma")
	k._baslat("araba", {"p": Vector3(0, 0, -50), "hat": PackedVector3Array()})
	await _hazir_bekle()
	await _sn(3.0)
	_bak(k.canli() == "araba" and not "araba" in k._defter()["gorulen"], "köşenin arkasında 50 m'de kurulan olay 3 sn sonra duruyor, görülmüş sayılmıyor")
	pl.global_position = Vector3(0, 0.05, -14)      # 36 m: yaklaştı, duvar yüzünden görmedi
	await _sn(0.6)
	var durdu: bool = k.canli() == "araba"
	pl.global_position = Vector3(0, 0.05, 4)
	await _sn(0.8)
	_bak(durdu and k.canli() == "" and k._sayac > k._aralik * 0.6, "yaklaşıp dönünce kalkıyor; görülmeyen olaydan sonra bekleme kısa (%.0f/%.0f)" % [k._sayac, k._aralik])
	duvar.queue_free()
	pl.global_position = Vector3(0, 0.05, 0)
	pl.face(Vector3(0, 1.6, 50))
	k._yeni_aralik()
	await _sn(0.3)
	k._baslat("hamal", {"p": Vector3(0, 0, -60), "hat": PackedVector3Array()})
	await _hazir_bekle()
	await _sn(2.0)
	var o = k.olay()
	_bak(o != null, "açıkta 60 m'de: oyuncu arkasını dönünce silinmiyor")
	if o:
		o.yuru = 46.0
		await _sn(0.6)
		_bak(k.canli() == "", "45 sn yürüyüp yaklaşmadıysa (başka yol) kalkıyor")
	pl.face(Vector3(0, 1.0, -40))
	await _sn(0.2)
	k._baslat("hamal", {"p": Vector3(0, 0, -40), "hat": PackedVector3Array()})
	for i in 200:
		await get_tree().process_frame
	_bak(k.olay() == null or not k.olay().hazir, "oyuncu bakarken 40 m'de belirmiyor")
	await _sn(4.0)
	_bak(k.canli() == "", "hep bakıyorsa vazgeçiliyor")
	pl.global_position = Vector3(0, 0.05, 0)
	k.temizle()


## Gece devriyesinin önündekinin eli boş değil: yeniçeride alevli meşale, Bizans askerinde fener
func _gece_eli() -> void:
	for y in ["CAMP", "BYZ"]:
		k.ayarla({"yer": y, "donem": "siege", "gece": true})
		k.cagir("devriye", Vector3(0, 0, -32))
		await _hazir_bekle()
		var er: Array = k.olay().v["er"]
		var uc: Node = er[0].find_child("TorchTip" if y == "CAMP" else "Fanari", true, false)
		_bak(uc != null and uc.get_child_count() > 0 and er[1].find_child("Spear*", true, false) != null, "gece devriyesi %s: öndekinde %s, ikincide mızrak" % [y, uc.name if uc else "YOK"])
	# Arabanın sahibi kolları gerçekten tutuyor mu: omuzdan sapa kol boyu yetiyor mu, elinin kemiği sapa ne kadar yakın
	for y in ["CAMP", "BYZ"]:
		k.ayarla({"yer": y, "donem": "siege", "gece": false})
		k.cagir("araba", Vector3(0, 0, -20))
		await _hazir_bekle()
		await _sn(1.2)
		var v: Dictionary = k.olay().v
		var acik: float = Stage.grip(v["sahip"], v["araba"], OL.ARABA_KOL, {"eksen": Vector3(0.86, -0.5, 0), "r": 0.034})
		var el := []
		for sk: Skeleton3D in v["sahip"].find_children("*", "Skeleton3D", true, false):
			for b in sk.get_bone_count():
				if sk.get_bone_name(b).to_lower().contains("hand") and not sk.get_bone_name(b).to_lower().contains("thumb"):
					var w: Vector3 = sk.global_transform * sk.get_bone_global_pose(b).origin
					el.append("%s %.2f" % [sk.get_bone_name(b), minf(w.distance_to(v["araba"].to_global(OL.ARABA_KOL[0])), w.distance_to(v["araba"].to_global(OL.ARABA_KOL[1])))])
		_bak(acik < 0.02, "araba %s: kolun yetmediği %.3f m, sap yerden %.2f m, el kemiği sapa %s" % [y, acik, v["araba"].to_global(OL.ARABA_KOL[0]).y, el])
	# Dam: üstü düz, boş; ama çevresi boşluk
	_kutu(Vector3(9, 3, 9), Vector3(40, 1.5, 0))
	var dam := get_child(get_child_count() - 1)
	await _sn(0.2)
	_bak(not k._uygun_yer(Vector3(40, 0, 0), 2.8).is_finite() and k._uygun_yer(Vector3(-20, 0, 0), 2.8).is_finite(), "3 m yüksek damın üstüne kurulmuyor, düz yere kuruluyor")
	dam.queue_free()
	k.temizle()
	k.ayarla({"yer": "BYZ", "donem": "siege", "gece": false})


## Oyuncu eşyayı gerçekten eline alıp gösterir (Player._use_held): Tolga'nın "omuz silker" sözü çıkmamalı
func _esya_dene() -> void:
	k.set_process(true)
	var sozler: Array = []
	hud.line_shown.connect(func(a: String) -> void: sozler.append(a))
	GameState.bag = ["phone", "chickpeas", "cube", "selfie"] as Array[String]
	GameState.chapter_outcomes = {4: "4a.1", 6: "6b.1"}
	for du: Array in [["cocuk", "chickpeas", 0.6], ["dervis", "chickpeas", 0.75], ["dervis", "cube", 0.75], ["balikci", "cube", 1.0]]:
		k.ayarla({"yer": "CAMP" if du[0] == "dervis" else "BYZ"})
		var sayfa := GameState.lore.size()
		k.cagir(du[0], Vector3(0, 0, -8))
		await _hazir_bekle()
		_yanina(Vector3(0, 0, -8), 1.9)
		pl.select_item(GameState.bag.find(du[1]) + 1)
		var gt := 0.0
		pl.face(Vector3(0, du[2], -7.9))
		await _sn(1.0)
		while (hud.street_busy() or not k.olay().sozler.is_empty()) and gt < 30.0:
			await _sn(0.3)
			gt += 0.3
		pl.face(Vector3(0, du[2], -7.9))
		await _sn(0.3)
		sozler.clear()
		var hedef := pl.focus_id
		var elde := pl.held_item()
		await pl._use_held()
		await _sn(6.0)
		_bak(hedef.ends_with(":krs") and elde == du[1] and not "ITEM_SHOW_PERSON" in sozler and not sozler.is_empty(), "%s'e %s: hedef=%s elde=%s sozler=%s sonuç=%s yeni sayfa=%d işleyici=%s" % [du[0], du[1], hedef, elde, sozler,
			son.get(du[0], "-"), GameState.lore.size() - sayfa, pl.item_handler.is_valid()])
		k.temizle()
	_bak(not pl.item_handler.is_valid(), "eşya işleyicisi eski hâlinde")
	_yaz("  sayfalar %s · leblebi avucu %d" % [GameState.lore.keys(), GameState.charge("chickpeas")])
	_bak(Quests.who("dervish:krs") == "dervish" and Quests.who("fishmonger:krs") == "fishmonger", "selfie ve yan görev kişisini kimlikten tanıyor")
	# Araya girme: eksik avuç dolar, doluysa akçe
	var o = OL.Olay.new()
	o.ad = "satici"
	o.c = {"tolga": true, "yer": "BYZ", "bolum": "9"}
	var once := GameState.charge("chickpeas")
	var kese := int(GameState.flags.get("kese", 0))
	k.ver(o, "ikram", 1)
	_bak(GameState.charge("chickpeas") == once + 1 and int(GameState.flags.get("kese", 0)) == kese, "ikram: leblebi %d → %d" % [once, GameState.charge("chickpeas")])


## Olayı kurar, oyuncuyu yaklaştırır, gerekeni yapar, sonucu ve kaldırılmasını denetler
func _olaylar() -> void:
	k.set_process(true)
	GameState.flags["kese"] = 0
	var plan := {"keci": "yardim", "araba": "yardim", "satici": "yardim", "devriye": "gecti", "top": "yardim", "cocuk": "yardim",
		"balikci": "konustu", "dervis": "yardim", "kedi": "yardim", "hamal": "yardim", "hattat": "yardim", "tellal": "gecti", "ulak": "gecti"}
	Engine.time_scale = 6.0
	var secili := Array(OS.get_cmdline_user_args())
	for ad: String in OL.TABLO:
		if not secili.is_empty() and not ad in secili:
			continue
		_yaz("  %s basliyor %d ms" % [ad, Time.get_ticks_msec()])
		var t: Dictionary = OL.TABLO[ad]
		var yer: String = "CAMP" if "CAMP" in t["yer"] and ad in ["dervis", "hattat", "ulak"] else "BYZ"
		k.ayarla({"yer": yer, "donem": "conq" if ad == "tellal" else "siege", "gece": false, "bolum": "31o" if ad == "tellal" else "9"})
		pl.global_position = Vector3(0, 0.05, 0)
		pl.velocity = Vector3.ZERO
		pl.rotation = Vector3.ZERO
		await _sn(0.2)
		var once := get_tree().get_node_count()
		var eski := {}
		for n in get_tree().root.find_children("*", "", true, false):
			eski[n.get_instance_id()] = true
		var t0 := Time.get_ticks_msec()
		if not k.cagir(ad, Vector3(0, 0, -32) if ad != "ulak" else Vector3(0, 0, -56)):
			_bak(false, ad + ": kurulamadı")
			continue
		while k.olay() and not k.olay().hazir:
			await get_tree().process_frame
		var o = k.olay()
		if o == null:
			_bak(false, ad + ": hazır olmadan kalktı")
			continue
		var kur_ms := Time.get_ticks_msec() - t0
		await _oyna(ad, o)
		var bek := 0.0
		while not o.bitti and bek < 60.0:
			await _sn(0.5)
			bek += 0.5
		var dendi: Array = o.dendi.duplicate()
		var kisi: int = o.govde.size()
		var yuk := 0.0
		for n in o.govde:
			if is_instance_valid(n) and not n is Horse:
				yuk = maxf(yuk, absf((n as Node3D).global_position.y))
		await _sn(4.0)
		dendi = o.dendi.duplicate() if o.dendi.size() > dendi.size() else dendi
		# Uzaklaş: görünmeden kalkmalı
		pl.global_position = Vector3(0, 0.05, 120)
		await _sn(1.5)
		var kalkti: bool = k.canli() == ""
		await _sn(0.3)
		var kalan := get_tree().get_node_count() - once
		_bak(son.get(ad, "") == plan[ad] and kalkti and k.get_child_count() == 0 and yuk < 0.25,
			"%-8s sonuç=%s karşılık=%s kişi=%d kurulum=%d ms yerden en çok %.2f m kalkti=%s kalan düğüm=%d söz=%s" % [ad, son.get(ad, "-"), odul.get(ad, "-"), kisi, kur_ms, yuk, kalkti, kalan, dendi])
		if kalan > 3:      # kalan düğümler kimin: karşılaşmanın mı, ekranın mı
			for n in get_tree().root.find_children("*", "", true, false):
				if not eski.has(n.get_instance_id()) and eski.has(n.get_parent().get_instance_id()):
					_yaz("    kalan: %s (%s) +%d" % [get_tree().root.get_path_to(n), n.get_class(), n.find_children("*", "", true, false).size()])
		k.temizle()
	Engine.time_scale = 1.0
	if not secili.is_empty():
		return
	_bak(int(GameState.flags["kese"]) == 3 + 4 + 2 + 2 + 2, "kese: %d akçe" % int(GameState.flags["kese"]))
	_bak("kid" in (Quests.state().get("chickpeas", []) as Array) and "dervish" in (Quests.state().get("chickpeas", []) as Array), "leblebi yan görevi ilerledi: %s, kalan avuç %d" % [Quests.state().get("chickpeas", []), GameState.charge("chickpeas")])
	k.ayarla({"yer": "BYZ", "donem": "siege", "gece": false, "bolum": "9"})


func _yanina(p: Vector3, uz := 1.6) -> void:
	pl.global_position = Vector3(p.x, 0.05, p.z + uz)
	pl.velocity = Vector3.ZERO


func _oyna(ad: String, o) -> void:
	var p: Vector3 = o.kok.global_position
	match ad:
		"keci":
			_yanina(o.v["keci"].global_position, 5.0)
			await _sn(1.0)
			k._etkilesim("keci:krs")
		"araba":
			_yanina(p, 1.7)
			o.v["deneme"] = true
		"satici", "balikci":
			var kim := "konus:krs" if ad == "satici" else "fishmonger:krs"
			_yanina(p, 2.0)
			await _istem_bak(ad, kim, p + Vector3(0, 1.0, 0))
			await _bos(o)
			k._etkilesim(kim)
		"dervis":
			_yanina(p, 2.0)
			await _sn(0.6)
			k._etkilesim("dervish:krs")
			await _sn(1.0)
			await _bos(o)
			k._etkilesim("dervish:krs")
		"top":
			_yanina(p, 6.0)
			while o.v.get("alan_testi") == null and o.t < 40.0:
				await _sn(0.2)
			k._etkilesim("testi:krs")
		"cocuk":
			_yanina(p, 2.0)
			await _istem_bak(ad, "cocuk:krs", p + Vector3(0, 0.6, 0.2))
			await _bos(o)
			k._etkilesim("cocuk:krs")
		"kedi":
			_yanina(p, 5.0)
			await _sn(1.0)
			_yanina(o.v["kedi"].global_position, 1.2)
			await _sn(0.5)
			_bak(o.faz == "pesinde", "kedi peşe takıldı")
			_yanina(p, 2.2)
		"hamal":
			_yanina(p, 2.0)
			await _sn(1.0)
			k._etkilesim("topla:krs")
		"hattat":
			_yanina(p, 2.2)
			await _sn(1.0)
			GameState.flags["calligraphy"] = true
		"devriye", "tellal":
			_yanina(p, 12.0)
		"ulak":
			_yanina(p, 20.0)


func _bos(o) -> void:
	var t := 0.0
	while (hud.street_busy() or not o.sozler.is_empty()) and t < 40.0:
		await _sn(0.3)
		t += 0.3


## Oyuncu gerçekten bakınca odak ve istem geliyor mu; başka yere bakınca istem siliniyor mu
func _istem_bak(ad: String, kimlik: String, p: Vector3) -> void:
	pl.face(p)
	await _sn(0.9)
	_bak(pl.focus_id == kimlik and hud.prompt_text() != "", "%s: odak=%s istem=«%s»" % [ad, pl.focus_id, hud.prompt_text()])
	pl.face(pl.global_position + Vector3(0, 1.6, 8))
	await _sn(0.9)
	_bak(hud.prompt_text() == "", "%s: başka yere bakınca istem siliniyor" % ad)
	pl.face(p)


func _sure() -> void:
	pl.global_position = Vector3(0, 0.05, 0)
	k.temizle()
	k.set_process(false)
	var olc := func(f: Callable, n: int) -> float:
		var t := Time.get_ticks_usec()
		for i in n:
			f.call()
		return float(Time.get_ticks_usec() - t) / n
	pl.velocity = Vector3.ZERO
	var bos: float = olc.call(func() -> void: k._process(0.016), 3000)
	k.cagir("devriye", Vector3(0, 0, -32))
	while not k.olay().hazir:
		k._process(0.016)
	var d: float = olc.call(func() -> void: k._process(0.001), 600)
	k.cagir("kedi", Vector3(0, 0, -8))
	while not k.olay().hazir:
		k._process(0.016)
	var c: float = olc.call(func() -> void: k._process(0.001), 600)
	k.temizle()
	var y: float = olc.call(func() -> void: k._yer_bul(OL.TABLO["keci"]), 400)
	_bak(bos < 20.0 and d < 300.0 and c < 300.0 and y < 300.0, "süre (kare başına us): duran oyuncu %.1f, devriye %.0f, kedi %.0f; yer arama adımı %.0f" % [bos, d, c, y])
