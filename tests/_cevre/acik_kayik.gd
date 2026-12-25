extends Node3D
## Kayık yolu mantık denemesi: bash C:/oyun/arac/bassiz.sh res://tests/_cevre/acik_kayik.tscn
## Kıyı z=0'da, su +z'ye derinleşir; iki iskele (Batı x=-30, Doğu x=60), zincir x=20'de z 60–100 arası.
const Kayik := preload("res://scripts/acikdunya/kayik_yol.gd")

var o: Kayik.Ortam
var pl: Player
var hud: Hud
var ok := 0
var kotu := 0
var olay: Array = []


static func der(_x: float, z: float) -> float:
	return clampf(z * 0.3, -0.8, 4.0)


func de(ad: String, sonuc: bool, ek := "") -> void:
	ok += int(sonuc)
	kotu += int(not sonuc)
	print("%s %s %s" % ["TAMAM" if sonuc else "HATA ", ad, ek])


## Kayığın kendi süresiyle bekler (kayık bir karede en çok 0,1 sn ilerler: bilgisayar yavaşlayınca sonuç değişmesin)
func sn(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.1)


func kadar(kosul: Callable, en_cok: float) -> bool:
	var t := 0.0
	while t < en_cok:
		if kosul.call():
			return true
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.1)
	return kosul.call()


func bagla_olay(k: Kayik, ad: String) -> void:
	k.bindi.connect(func() -> void: olay.append(ad + ":bindi"))
	k.indi.connect(func(n: String, _p: Vector3) -> void: olay.append(ad + ":indi " + n))
	k.baglandi.connect(func(n: String) -> void: olay.append(ad + ":baglandi " + n))
	k.cozuldu.connect(func(n: String) -> void: olay.append(ad + ":cozuldu " + n))
	k.yola_cikti.connect(func(a: String, b: String) -> void: olay.append(ad + ":yola " + a + ">" + b))
	k.vardi.connect(func(n: String) -> void: olay.append(ad + ":vardi " + n))
	k.suya_dustu.connect(func() -> void: olay.append(ad + ":suya"))
	k.kayiga_cikti.connect(func() -> void: olay.append(ad + ":geri"))
	k.karaya_oturdu.connect(func() -> void: olay.append(ad + ":oturdu"))
	k.zincire_dayandi.connect(func() -> void: olay.append(ad + ":zincir"))
	k.devriye.connect(func(n: String, _g: Node3D) -> void: olay.append(ad + ":devriye " + n))


func zemin() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for zi in 40:
		var a := -20.0 + zi * 1.0
		for t: Vector3 in [Vector3(-90, 0, a), Vector3(120, 0, a), Vector3(120, 0, a + 1), Vector3(-90, 0, a), Vector3(120, 0, a + 1), Vector3(-90, 0, a + 1)]:
			st.add_vertex(Vector3(t.x, -der(t.x, t.z), t.z))
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = st.commit().create_trimesh_shape()
	(cs.shape as ConcavePolygonShape3D).backface_collision = true
	sb.add_child(cs)
	add_child(sb)


func _ready() -> void:
	Engine.time_scale = 4.0
	zemin()
	o = Kayik.Ortam.new()
	o.derinlik = der
	o.zincir = [[Vector3(20, 0, 60), Vector3(20, 0, 100)]]
	hud = Hud.new()
	add_child(hud)
	pl = Player.new()
	pl.hand_style = "tolga"
	add_child(pl)
	pl.global_position = Vector3(-30, 0.8, 0)
	Kayik.iskele_kur(self, o, "Bati", Vector3(-30, 0.78, -1.5), Vector3(0, 0, 1), 11.0)
	Kayik.iskele_kur(self, o, "Dogu", Vector3(60, 0.78, -1.5), Vector3(0, 0, 1), 11.0)
	de("iki iskele, ikişer yer", o.iskeleler["Bati"].size() == 2 and o.iskeleler["Dogu"].size() == 2, str(o.iskeleler["Bati"][0]["yer"]))
	de("bağlama yeri suda", o.der(o.iskeleler["Bati"][0]["yer"].x, o.iskeleler["Bati"][0]["yer"].z) > 1.0)

	var k: Kayik = Kayik.new()
	k.ortam = o
	k.oyuncu = pl
	k.hud = hud
	k.girdi_disari = {"yok": true}
	add_child(k)
	bagla_olay(k, "k")
	await get_tree().process_frame
	de("iskeleye koy", k.iskeleye_koy("Bati") and k.bagli)
	var yer0: Vector3 = k.tekne.global_position
	var adim: Vector3 = k._yer["cikis"]
	pl.global_position = adim
	await sn(0.6)
	de("oyuncu iskelede duruyor", absf(pl.global_position.y - 0.78) < 0.1, "y %.2f" % pl.global_position.y)

	# --- biniş, çözme, düz gidiş
	await k.bin_()
	de("bindi", k.durum == "suruyor" and pl.pinned and not pl.frozen, str(olay))
	await sn(0.5)
	de("bağlıyken yerinde", k.tekne.global_position.distance_to(yer0) < 0.2)
	k.girdi_disari = {"ileri": true}
	await sn(12.0)
	de("W: çözüldü, düz gidiyor", "k:cozuldu Bati" in olay and k.hiz > 2.2 and k.hiz < 4.0, "hız %.2f uzak %.1f" % [k.hiz, k.tekne.global_position.distance_to(yer0)])
	var tutan := 0
	var bakilan := 0
	for i in 60:
		await get_tree().process_frame
		bakilan += 1
		tutan += int(pl.free_hold != Vector3.INF and pl._both_r != Vector3.INF)
	de("iki el bütün çekiş boyunca sapta", tutan == bakilan, "%d/%d kare, %s" % [tutan, bakilan, pl.free_hold])

	# --- ritim: sol sağ sol sağ, 0,6 sn arayla
	var yon := 0
	var y0: float = k._yaw
	for i in 26:
		k.girdi_disari = {"sol" if yon == 0 else "sag": true}
		await sn(0.12)
		k.girdi_disari = {"yok": true}
		await sn(0.48)
		yon = 1 - yon
	de("ritim hızlandırır", k.seri >= 5 and k.hiz > 4.2 and k.hiz < 6.5, "seri %d hız %.2f sapma %.2f" % [k.seri, k.hiz, wrapf(k._yaw - y0, -PI, PI)])
	# --- dönüş: A basılı = burun sola (+yaw)
	k.koy(Vector3(-30, 0, 60), PI)
	await sn(0.2)
	y0 = k._yaw
	var py := pl.rotation.y
	k.girdi_disari = {"sol": true}
	await sn(2.5)
	var d1 := wrapf(k._yaw - y0, -PI, PI)
	de("A basılı sola döner", d1 > 0.5, "%.2f rad, oyuncu birlikte %.2f" % [d1, wrapf(pl.rotation.y - py, -PI, PI)])
	y0 = k._yaw
	k.girdi_disari = {"sag": true}
	await sn(3.0)
	de("D basılı sağa döner", wrapf(k._yaw - y0, -PI, PI) < -0.5, "%.2f" % wrapf(k._yaw - y0, -PI, PI))
	k.koy(Vector3(-30, 0, 60), PI)
	k.hiz = 4.0
	k.girdi_disari = {"sol": true, "sag": true}
	await sn(2.5)
	de("ikisi birden fren", k.hiz < 0.8, "%.2f" % k.hiz)
	k.koy(Vector3(-30, 0, 60), PI)
	k.girdi_disari = {"geri": true}
	await sn(5.0)
	de("S geri, ağır", k.hiz < -0.5 and k.hiz > -3.2, "%.2f" % k.hiz)

	# --- akıntı
	k.koy(Vector3(-30, 0, 60), PI)
	o.akinti = func(_p: Vector3) -> Vector3: return Vector3(0.5, 0, 0)
	k.girdi_disari = {"yok": true}
	await sn(0.5)
	var ax: float = k.tekne.global_position.x
	var at: float = k._t
	await sn(4.0)
	var kay: float = k.tekne.global_position.x - ax
	de("akıntı sürükler", kay > 0.3 and absf(kay - 0.5 * (k._t - at)) < 0.1, "%.2f m, %.2f sn" % [kay, k._t - at])
	o.akinti = Callable()

	# --- zincir
	olay.clear()
	k.koy(Vector3(10, 0, 80), -PI * 0.5)
	k.hiz = 3.0
	k.girdi_disari = {"ileri": true}
	await sn(9.0)
	de("zincir geçirmez", k.tekne.global_position.x < 18.0 and "k:zincir" in olay, "x %.2f" % k.tekne.global_position.x)
	o.zincir_acik = true
	await sn(5.0)
	de("zincir açıkken geçer", k.tekne.global_position.x > 21.0, "x %.2f" % k.tekne.global_position.x)
	o.zincir_acik = false

	# --- sığlık ve kıyıya çıkma
	olay.clear()
	k.koy(Vector3(0, 0, 14), 0.0)
	await sn(11.0)
	de("sığlıkta durur", "k:oturdu" in olay and k.tekne.global_position.z > 2.0 and absf(k.hiz) < 0.3, "z %.2f" % k.tekne.global_position.z)
	k.girdi_disari = {"yok": true}
	await sn(0.4)
	de("kıyı noktası bulundu", k._kara_nokta != Vector3.INF, str(k._kara_nokta))
	k.girdi_disari = {"e": true}
	await kadar(func() -> bool: return k.durum == "bos", 4.0)
	k.girdi_disari = {"yok": true}
	await sn(0.6)
	de("kıyıya çıktı", k.durum == "bos" and not pl.pinned and pl.global_position.y > -0.1 and "k:indi kiyi" in olay, "%s karada %s" % [pl.global_position.snapped(Vector3.ONE * 0.01), k.karada])
	await sn(1.5)
	de("kimse yokken fizik kapalı", not k.is_physics_processing())
	pl.global_position = Vector3(80, 0.9, -8)
	await sn(1.2)
	de("uzakta tümü kapalı", not k.is_processing())
	var kayit: Dictionary = k.durum_al()

	# --- kumdan geri binme, iskeleye yanaşma, bağlama, çıkma
	pl.global_position = Vector3(0, 0.6, 0)
	await sn(0.8)
	await k.bin_()
	await sn(1.0)
	de("kumdan itilip açıldı", k.durum == "suruyor" and not k.karada, "z %.2f" % k.tekne.global_position.z)
	olay.clear()
	k.koy((o.iskeleler["Bati"][0]["yer"] as Vector3) + Vector3(2.0, 0, 3.0), 0.4)
	de("yanaşma önerildi", await kadar(func() -> bool: return not k._yakin_yer.is_empty(), 4.0))
	k.girdi_disari = {"e": true}
	await sn(0.1)
	k.girdi_disari = {"yok": true}
	var yanasti := await kadar(func() -> bool: return k.iskelede == "Bati", 6.0)
	de("yanaştı, bağlı değil", yanasti and not k.bagli)
	await sn(0.2)
	k.girdi_disari = {"e": true}
	await sn(1.3)
	de("E basılı bağladı", k.bagli and "k:baglandi Bati" in olay)
	k.girdi_disari = {"yok": true}
	await sn(0.2)
	k.girdi_disari = {"e": true}
	await kadar(func() -> bool: return k.durum == "bos", 4.0)
	k.girdi_disari = {"yok": true}
	await sn(0.4)
	de("iskeleye çıktı", "k:indi Bati" in olay and absf(pl.global_position.y - 0.78) < 0.15, "y %.2f" % pl.global_position.y)

	# --- kayıt
	k.durum_ver(kayit)
	de("kayıttan yerine döndü", k.karada and absf(k.tekne.global_position.x - float(kayit["x"])) < 0.05, str(kayit))
	de("kayıt JSON'a girer", JSON.parse_string(JSON.stringify(kayit)) is Dictionary)

	# --- otomatik sürüş
	k.iskeleye_koy("Bati")
	pl.global_position = k._yer["cikis"]
	await sn(0.3)
	await k.bin_()
	k.girdi_disari = {}
	olay.clear()
	de("oto yol bulundu", k.oto_git("Dogu"))
	Engine.time_scale = 8.0
	var vard := await kadar(func() -> bool: return k.bagli and k.iskelede == "Dogu", 110.0)
	Engine.time_scale = 4.0
	de("oto: Doğu'ya sürüp bağladı", vard, "%s %s %s" % [k.tekne.global_position.snapped(Vector3.ONE * 0.1), k.iskelede, olay])
	k.girdi_disari = {"yok": true}
	await k.in_()

	# --- kayıkçı
	var c: Kayik = Kayik.new()
	c.ortam = o
	c.oyuncu = pl
	c.hud = hud
	c.kayikci = true
	c.girdi_disari = {"yok": true}
	add_child(c)
	bagla_olay(c, "c")
	c.iskeleye_koy("Bati")
	olay.clear()
	pl.global_position = o.iskeleler["Dogu"][0]["cikis"]
	Engine.time_scale = 8.0
	de("çağrılınca gelir", c.cagir("Dogu"))
	de("geldi", await kadar(func() -> bool: return c.iskelede == "Dogu", 90.0), "%s" % [olay])
	var soruldu := [""]
	c.ucret = func(h: String) -> bool:
		soruldu[0] = h
		return true
	pl.global_position = c._yer["cikis"]
	olay.clear()
	await c.bin_()
	de("ücret soruldu, yola çıktı", soruldu[0] == "Bati" and await kadar(func() -> bool: return "c:yola Dogu>Bati" in olay, 3.0), "%s" % [olay])
	de("yolcu taşınıyor", await kadar(func() -> bool: return c.hiz > 2.5, 30.0) and pl.global_position.distance_to(c.tekne.global_position) < 2.5, "hız %.2f" % c.hiz)
	c.girdi_disari = {"iki": true}
	await sn(0.2)
	c.girdi_disari = {"yok": true}
	de("ayağa kalktı", c.ayakta and not pl.seated)
	await sn(5.0)
	de("durgun suda dengede", c.ayakta and absf(c.denge) < 0.5, "denge %.2f" % c.denge)
	c.girdi_disari = {"sag": true}
	de("uzun yaslanınca düştü", await kadar(func() -> bool: return c.durum == "suda", 9.0) and pl.floating, "%s" % [olay])
	c.girdi_disari = {"yok": true}
	await sn(0.3)
	pl.look_at(Vector3(c.tekne.global_position.x, pl.global_position.y, c.tekne.global_position.z))
	c.girdi_disari = {"y": -1.0}
	await kadar(func() -> bool: return c._kayiga_uzak() < 1.2, 8.0)
	c.girdi_disari = {"e": true}
	de("kayığa geri çıktı", await kadar(func() -> bool: return c.durum == "yolcu", 5.0), "%s" % [olay])
	c.girdi_disari = {"yok": true}
	de("Batı'ya vardı", await kadar(func() -> bool: return c.iskelede == "Bati", 90.0), "%s" % [olay])
	await sn(0.3)
	c.girdi_disari = {"e": true}
	await kadar(func() -> bool: return c.durum == "bos", 4.0)
	c.girdi_disari = {"yok": true}
	de("yolcu indi", c.durum == "bos" and "c:indi Bati" in olay and not pl.pinned)
	o.zincir.append([Vector3(10, 0, -5), Vector3(10, 0, 300)])
	de("zincir araya girince götürmez", not c.gotur("Dogu") and c.iskelede == "Bati")
	o.zincir.pop_back()

	# --- suya düşüp kıyıya yürüyerek çıkma
	Engine.time_scale = 4.0
	await k.bin_()
	k.koy(Vector3(0, 0, 9), 0.0)
	await sn(0.2)
	olay.clear()
	k.suya_dus(1.0)
	await kadar(func() -> bool: return k.durum == "suda", 3.0)
	pl.rotation.y = 0.0
	k.girdi_disari = {"y": -1.0}
	de("yüzüp kıyıya çıktı", await kadar(func() -> bool: return k.durum == "bos", 12.0) and "k:indi su" in olay and not pl.floating and pl.global_position.y > -0.1, "%s" % [pl.global_position.snapped(Vector3.ONE * 0.01)])
	k.girdi_disari = {"yok": true}

	# --- devriye
	var g := Kayik.devriye_kur(self, o, [Vector3(-60, 0, 90), Vector3(-60, 0, 190), Vector3(-120, 0, 140)], {"tayfa": false})
	o.yasak = func(p: Vector3) -> bool: return p.z > 40.0
	var gk := [""]
	o.karar = func(_g: Node3D) -> String:
		gk[0] = "soruldu"
		return "gec"
	k.koy(Vector3(-45, 0, 90), PI)
	k.durum_ver(k.durum_al().merged({"icinde": true}, true))
	olay.clear()
	k.girdi_disari = {"yok": true}
	var gp := g.global_position
	de("devriye gördü, seslendi", await kadar(func() -> bool: return "k:devriye seslendi" in olay, 25.0), "%s" % [olay])
	de("devriye karar verdi", await kadar(func() -> bool: return "k:devriye gec" in olay, 60.0) and gk[0] == "soruldu", "%s uzaklık %.1f" % [olay, g.global_position.distance_to(k.tekne.global_position)])
	de("kadırga yürüdü", g.global_position.distance_to(gp) > 1.0)
	# Kadırga sığlığa giremez: z < 30 sığ olunca kayığa yanaşamaz, vazgeçer
	o.derinlik = func(_x: float, z: float) -> float: return 0.8 if z < 30.0 else 4.0
	var dv: Dictionary = o.devriyeler[-1]
	dv["t"] = 0.0
	dv["suphe"] = 1.0
	dv["hal"] = "geliyor"
	g.global_position = Vector3(-45, 0, 62)
	o.yasak = func(_p: Vector3) -> bool: return true
	k.koy(Vector3(-45, 0, 9), PI)
	olay.clear()
	de("kadırga sığlığa giremez, vazgeçer", await kadar(func() -> bool: return "k:devriye kacti" in olay, 70.0) and (g.global_position - g.global_transform.basis.z * 12.0).z > 29.0, "%s burun z %.1f" % [olay, (g.global_position - g.global_transform.basis.z * 12.0).z])
	o.derinlik = der
	o.yasak = Callable()

	# --- süre
	var N := 400
	k.girdi_disari = {"ileri": true}
	k.koy(Vector3(-30, 0, 60), PI)
	await sn(1.0)
	var t0 := Time.get_ticks_usec()
	for i in N:
		k._process(0.016)
	var t1 := Time.get_ticks_usec()
	for i in N:
		k._engel()
	var t2 := Time.get_ticks_usec()
	for i in N:
		k._eller()
	var t3 := Time.get_ticks_usec()
	print("SURE kare %.3f ms, engel %.3f ms, eller %.3f ms (devriye kadırgası dahil)" % [(t1 - t0) / 1000.0 / N, (t2 - t1) / 1000.0 / N, (t3 - t2) / 1000.0 / N])

	# --- gerçek dünya
	var e := Kayik.ortam_eski()
	var hal := Vector3(-815, 0, -900)
	print("ESKI su %.2f, Haliç ortası derinlik %.2f, rıhtım içi %.2f, akıntı %s, zincir %s" % [e.su_y, e.der(hal.x, hal.z), e.der(-640, -900), e.akis(hal), e.zincir])
	de("eski dünya: Haliç su, kent kara", e.der(hal.x, hal.z) > 1.0 and e.der(-640, -900) < 0.35)
	var v := Kayik.ortam_v2()
	print("V2 su %.2f, zincir parçası %d, ilk %s" % [v.su_y, v.zincir.size(), v.zincir[0] if v.zincir.size() else "yok"])
	de("yeni dünya: zincir suda", v.zincir.size() > 0 and v.der((v.zincir[0][0].x + v.zincir[-1][1].x) * 0.5, (v.zincir[0][0].z + v.zincir[-1][1].z) * 0.5) > 0.5)
	print("SONUC tamam=%d hata=%d" % [ok, kotu])
	get_tree().quit()
