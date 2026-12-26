extends Node3D
## KUMBELGE: .kum v1 gidiş-dönüş ve belirlenim.
##  1. altın belge (tests/_kum/altin.kum: 15 kaydın hepsi + 4 nokta + 2 tetik) okunup yazılınca bayt bayt aynı;
##  2. kurulan ağacın karması iki kurulumda aynı;
##  3. tohumlu rastgele 200 varlıklık belge: yaz → oku → yaz aynı (yuvarlanmamış girdiyle);
##  4. eksik ada başvuru KUMREF hatası verir (nokta ve tetik); bilinmeyen kayıt raporlanır ve belgede kalır; goc uygulanır.
## Kasıtlı hata satırları (KUMREF, KUMBELGE hata) beklenir; sonuç yalnız KUMBELGE PASS/FAIL satırıyla değerlendirilir.
##   godot --headless --path . res://tests/_kum/belge_gidisdonus.tscn

const ALTIN := "res://tests/_cevre/_kum_altin.kum"

var _ok := true


func _ready() -> void:
	var g := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	g.add_child(cs)
	add_child(g)
	_calis.call_deferred()


func _bak(kosul: bool, ad: String) -> void:
	print("KUMBELGE %s %s" % ["ok" if kosul else "FAIL", ad])
	if not kosul:
		_ok = false


func _calis() -> void:
	# 1. Altın belge
	var f := FileAccess.open(ALTIN, FileAccess.READ)
	var ham := f.get_as_text() if f else ""
	var b := KumBelge.coz(ham)
	_bak(b.hatalar.is_empty(), "altin_hatasiz hatalar=%d" % b.hatalar.size())
	var kayitlar := {}
	for v: Dictionary in b.varliklar:
		kayitlar[v["kayit"]] = true
	_bak(kayitlar.size() == 15 and b.noktalar.size() == 4 and b.tetikler.size() == 2,
		"altin_icerik kayit=%d nokta=%d tetik=%d" % [kayitlar.size(), b.noktalar.size(), b.tetikler.size()])
	var yaz := b.metin()
	_bak(yaz == ham, "altin_bayt_ayni bayt=%d" % ham.length())
	if yaz != ham:
		print(_ilk_fark(ham, yaz))
	# Dosyaya yazıp geri okuma (FileAccess yolu)
	var yol := "user://kum/_test_%d.kum" % OS.get_process_id()
	b.yaz(yol)
	var b2 := KumBelge.oku(yol)
	_bak(b2.metin() == ham, "dosya_gidisdonus")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(yol))

	# 2. İki kurulumun karması
	var s1 := KumSahne.new()
	add_child(s1)
	s1.kur(b)
	await get_tree().process_frame
	var k1 := s1.karma()
	var say1 := s1.get_node("Varliklar").get_child_count()
	s1.free()
	var s2 := KumSahne.new()
	add_child(s2)
	s2.kur(KumBelge.coz(ham))
	await get_tree().process_frame
	var k2 := s2.karma()
	_bak(k1 == k2 and say1 == b.varliklar.size(), "karma_ayni %s varlik=%d" % [k1.substr(0, 12), say1])
	# Adlı nokta ve tetik arayüzü
	var xf := s2.nokta("baslangic")
	_bak(xf.origin.is_equal_approx(b.noktalar[0]["konum"]), "nokta_baslangic")
	var gelen: Array = []
	s2.tetik("kapi_onu").connect(func(n: Node3D) -> void: gelen.append(n))
	var p := Node3D.new()
	p.add_to_group("persons")
	add_child(p)
	var t0: Dictionary = b.tetikler[0]
	p.global_position = (t0["konum"] as Vector3) + Vector3(0, 0.5, 0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_bak(gelen.size() == 1 and gelen[0] == p, "tetik_girdi n=%d" % gelen.size())
	p.free()

	# 4. Eksik ad başvurusu
	var e0 := KumSahne.eksik_sayisi
	s2.nokta("boyle_bir_nokta_yok")
	s2.tetik("boyle_bir_tetik_yok")
	_bak(KumSahne.eksik_sayisi == e0 + 2, "kumref_eksik")
	s2.free()
	# Bilinmeyen kayıt: hata satırı, belgede kalır, kurulmaz; goc uygulanır
	var bb := KumBelge.new()
	bb.goc = {"eski_cadir": "cadir"}
	bb.varliklar.append({"kimlik": "v0001", "kayit": "boyle_kayit_yok", "konum": Vector3.ZERO, "yaw": 0.0, "olcek": 1.0, "tohum": 0, "ayar": {}})
	bb.varliklar.append({"kimlik": "v0002", "kayit": "eski_cadir", "konum": Vector3(20, 0, 0), "yaw": 0.0, "olcek": 1.0, "tohum": 0, "ayar": {}})
	var bc := KumBelge.coz(bb.metin())
	_bak(bc.hatalar.size() == 1 and String(bc.hatalar[0]).contains("boyle_kayit_yok"), "bilinmeyen_kayit_raporlandi")
	_bak(bc.metin().contains("boyle_kayit_yok"), "bilinmeyen_kayit_belgede_kaldi")
	_bak(String(bc.varliklar[1]["kayit"]) == "cadir", "goc_uygulandi")
	var s3 := KumSahne.new()
	add_child(s3)
	s3.kur(bc)
	_bak(s3.eksik_kayitlar == ["v0001"] and s3.varlik_dugum("v0002") != null, "bilinmeyen_kurulmadi")
	s3.free()

	# 3. Rastgele 200 varlık (yuvarlanmamış girdi)
	var r := RandomNumberGenerator.new()
	r.seed = 1453
	var kim: Array = []
	for k: Dictionary in KumKatalog.kayitlar():
		kim.append(k["kimlik"])
	var rb := KumBelge.new()
	for i in 200:
		var kk := String(kim[r.randi() % kim.size()])
		var ay := {}
		if r.randf() < 0.5:
			ay = {"tur": ["a", "b", "ç"][r.randi() % 3], "sayi": r.randf_range(-5, 5), "acik": r.randf() < 0.5,
				"liste": [r.randf(), r.randi() % 9], "ic": {"z": -0.0, "a": r.randf_range(-1, 1)}}
		rb.varlik_ekle(kk, Vector3(r.randf_range(-400, 400), r.randf_range(-0.0004, 0.0004), r.randf_range(-400, 400)),
			r.randf_range(-720, 720), r.randf_range(0.5, 2.0), r.randi() % 100000, ay)
		if bool(KumKatalog.kayit(kk).get("cizgi", false)):
			(rb.varliklar.back() as Dictionary)["uc"] = Vector3(r.randf_range(-400, 400), 0, r.randf_range(-400, 400))
	for i in 6:
		rb.noktalar.append({"ad": "n%d \"tırnak\"" % i, "tur": KumBelge.NOKTA_TURLERI[i % 4], "konum": Vector3(r.randf(), r.randf(), r.randf()), "yaw": r.randf_range(0, 360)})
	rb.tetikler.append({"ad": "t0", "konum": Vector3(r.randf(), 0, r.randf()), "boyut": Vector3(3.33333, 2.0, 1.0004), "yaw": -0.0001})
	var m1 := rb.metin()
	var rb2 := KumBelge.coz(m1)
	var m2 := rb2.metin()
	var m3 := KumBelge.coz(m2).metin()
	_bak(m1 == m2 and m2 == m3 and rb2.varliklar.size() == 200 and rb2.hatalar.is_empty(), "rastgele_200 bayt=%d" % m1.length())
	if m1 != m2:
		print(_ilk_fark(m1, m2))
	_bak(not m1.contains("-0.000") and not m1.contains("e-") and not m1.contains("Vector3"), "sayi_bicimi")

	print("KUMBELGE %s" % ("PASS" if _ok else "FAIL"))
	get_tree().quit(0 if _ok else 1)


func _ilk_fark(a: String, b: String) -> String:
	var la := a.split("\n")
	var lb := b.split("\n")
	for i in mini(la.size(), lb.size()):
		if la[i] != lb[i]:
			return "KUMBELGE fark satir=%d\n  beklenen: %s\n  yazilan : %s" % [i + 1, la[i], lb[i]]
	return "KUMBELGE fark: satır sayısı %d / %d" % [la.size(), lb.size()]
