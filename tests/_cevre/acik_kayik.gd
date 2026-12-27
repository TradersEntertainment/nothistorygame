extends Node3D
## Kayık yolu mantık denemesi: bash C:/oyun/arac/bassiz.sh res://tests/_cevre/acik_kayik.tscn
## Sonuna "onarim" yazılırsa yalnız ikinci bölüm koşar (kayıt, düşme, iki kayık, bedel, katı), "devriye" yazılırsa üçüncüsü (devriye, gerçek tuş),
## "el" yazılırsa ellerin küreğin sapında kalışı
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
	var sec := OS.get_cmdline_user_args()
	if "onarim" in sec or "devriye" in sec or "el" in sec:
		Engine.time_scale = 6.0
		var k2 := kayik_yap("k", false)      # sahneye ÖNCE eklenen kendi kayığı
		var c2 := kayik_yap("c", true)
		k2.iskeleye_koy("Bati")
		c2.iskeleye_koy("Bati")
		await sn(0.4)
		if "onarim" in sec:
			await onarim(k2, c2)
		if "devriye" in sec:
			await devriye_dene(k2, c2)
		if "el" in sec:
			await el_dene(k2)
		print("SONUC tamam=%d hata=%d" % [ok, kotu])
		get_tree().quit()
		return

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
	kiyi_dene()
	var v := Kayik.ortam_v2()
	print("V2 su %.2f, zincir parçası %d, ilk %s" % [v.su_y, v.zincir.size(), v.zincir[0] if v.zincir.size() else "yok"])
	de("yeni dünya: zincir suda", v.zincir.size() > 0 and v.der((v.zincir[0][0].x + v.zincir[-1][1].x) * 0.5, (v.zincir[0][0].z + v.zincir[-1][1].z) * 0.5) > 0.5)
	print("SONUC tamam=%d hata=%d" % [ok, kotu])
	get_tree().quit()


# ================================================================ onarılan kusurlar

## WorldWalk'ın yerine: yalnız son bastığı yer
class SahteYuru:
	extends Node
	var done := true
	var _land := Vector3(-999, 0, 0)
	var _land_body: Node3D


## Yutulmayan tetik olaylarını sayar (eldeki eşya onlarla kullanılıyor)
class TetikSay:
	extends Node
	var n := 0

	func _unhandled_input(ev: InputEvent) -> void:
		n += int(ev is InputEventJoypadMotion)


func kayik_yap(ad: String, kayikci: bool) -> Kayik:
	var k: Kayik = Kayik.new()
	k.ortam = o
	k.oyuncu = pl
	k.hud = hud
	k.kayikci = kayikci
	k.girdi_disari = {"yok": true}
	add_child(k)
	bagla_olay(k, ad)
	return k


func e_bas(k: Kayik) -> void:
	k.girdi_disari = {"e": true}
	await sn(0.15)
	k.girdi_disari = {"yok": true}


func duvar(boy: Vector3, yer: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = boy
	b.add_child(cs)
	add_child(b)
	b.global_position = yer
	return b


## Eski dünyanın şehir kıyısı: derinlik görünen toprağı bilir, iskele surun dibine değil rıhtımın önüne kurulur
func kiyi_dene() -> void:
	var eski := SiegeField.world_on
	SiegeField.world_on = true      # dünya kurulu sayılsın: kıyının suya inişi yalnız o zaman hesaplanır
	var g := Kayik.ortam_eski(World1453.region("galata"))
	var l: Array = []
	for x: float in [-80.0, -34.0, 0.0, 30.0]:
		l.append(snappedf(Kayik.kiyi_bul(g, Vector3(x, 0, 60), Vector3(0, 0, 1), 700.0).z, 0.1))
	de("şehir kıyısı surun önünde", l.max() < 206.0 and l.min() > 140.0, "kıyı z %s (sur 213)" % [l])
	for z: float in [-1285.0, -900.0, -500.0]:
		var satir := ""
		for x in range(-790, -699, 6):
			satir += " %d:%.1f" % [x, HornWorld.kiyi_surf(x, z)]
		print("KIYI z %d%s" % [z, satir])
	var t0 := Time.get_ticks_usec()
	for i in 1000:
		g.der(-34.0 + (i % 40) * 0.1, 185.0)
	print("DERINLIK kıyıda %.4f ms" % ((Time.get_ticks_usec() - t0) / 1000000.0))
	SiegeField.world_on = eski


func onarim(k: Kayik, c: Kayik) -> void:
	kiyi_dene()
	if "kiyi" in OS.get_cmdline_user_args():
		print("SONUC tamam=%d hata=%d" % [ok, kotu])
		get_tree().quit()
		return
	var ww := SahteYuru.new()
	add_child(ww)
	ww.add_to_group("world_walk")

	# --- 6: başka kayıktayken binilmez, kendi kayığıyla yanaşan müşteri sayılmaz
	pl.global_position = k._yer["cikis"]
	await sn(0.3)
	await k.bin_()
	await c.bin_()
	de("6a kendi kayığındayken kayıkçıya binilmez", k.durum == "suruyor" and c.durum == "bos", "%s %s" % [k.durum, c.durum])
	k.koy((o.iskeleler["Dogu"][0]["cikis"] as Vector3) + Vector3(3.0, 0, 1.0), PI)
	olay.clear()
	await sn(6.0)
	de("6b yanaşan oyuncuya kayıkçı koşmaz", c._yol.is_empty() and c.iskelede == "Bati", str(olay))

	# --- 9b: bağlarken kürek tuşu
	k.koy((o.iskeleler["Dogu"][0]["yer"] as Vector3) + Vector3(0.6, 0, 1.0), PI)
	await kadar(func() -> bool: return not k._yakin_yer.is_empty(), 3.0)
	await e_bas(k)
	await kadar(func() -> bool: return k.iskelede == "Dogu", 6.0)
	k.girdi_disari = {"e": true}
	await sn(0.4)
	var yari := k._bag_p
	k.girdi_disari = {"e": true, "sol": true}
	await sn(0.3)
	k.girdi_disari = {"yok": true}
	await sn(0.3)
	de("9b yarıda kalan bağlama çubuğu kalkar", yari > 0.2 and k._bag_p == 0.0 and not hud._red_box.visible, "yarı %.2f" % yari)
	k.iskeleye_koy("Dogu")
	await k.in_()
	de("8 indiği iskele son bastığı yer", ww._land.distance_to(o.iskeleler["Dogu"][0]["cikis"]) < 4.0 and ww._land.x > 40.0, str(ww._land.snapped(Vector3.ONE * 0.1)))
	k.iskeleye_koy("Bati")

	# --- 5: bedel yalnız yol açıkken
	var bedel := [0]
	c.ucret = func(_h: String) -> bool:
		bedel[0] += 1
		return true
	o.zincir.append([Vector3(10, 0, -5), Vector3(10, 0, 300)])
	pl.global_position = c._yer["cikis"]
	await sn(0.3)
	hud.set_qte("")
	await c.bin_()
	await sn(0.4)
	de("5a yol kapalıyken bedel alınmaz, söylenir", bedel[0] == 0 and c.iskelede == "Bati" and hud._qte.visible, "bedel %d yazı %s" % [bedel[0], hud._qte_ham])
	await sn(0.3)
	await e_bas(c)
	await kadar(func() -> bool: return c.durum == "bos", 4.0)
	de("5b oturulan yerden inilir", c.durum == "bos")
	o.zincir.pop_back()

	# --- 1: yolda kayıt
	olay.clear()
	Engine.time_scale = 8.0
	await c.bin_()
	de("1a bedel bir kez, yola çıktı", await kadar(func() -> bool: return "c:yola Bati>Dogu" in olay, 3.0) and bedel[0] == 1, "bedel %d" % bedel[0])
	await kadar(func() -> bool: return c.tekne.global_position.x > 5.0, 60.0)
	var kayit: Dictionary = JSON.parse_string(JSON.stringify(c.durum_al()))
	c.koy(Vector3(-50, 0, 40), 0.0)
	await sn(0.5)
	olay.clear()
	c.durum_ver(kayit)
	de("1b yüklenince yolcu yerinde", c.durum == "yolcu" and c._hedef == "Dogu" and absf(c.tekne.global_position.x - float(kayit["x"])) < 0.2, str(kayit))
	# --- 2: yanaşırken düşüp geri çıkma
	c._kalk(true)
	de("2a yanaşmaya başladı", await kadar(func() -> bool: return c._yol.is_empty() and not c._suzme.is_empty() and c._hedef == "Dogu", 60.0))
	c.suya_dus(1.0)
	await kadar(func() -> bool: return c.durum == "suda", 4.0)
	await c.kayiga_cik()
	de("2b geri çıkınca yanaşma sürer, vardı", await kadar(func() -> bool: return c.iskelede == "Dogu" and c.bagli and "c:vardi Dogu" in olay, 12.0) and c.durum == "yolcu", str(olay))
	de("1c yüklemede ikinci bedel yok", bedel[0] == 1 and not c._odendi and not "c:yola Bati>Dogu" in olay)

	# --- 9a: yana yaslanmışken inme
	c._kalk(true)
	c.denge = 0.5
	c.girdi_disari = {"sag": true}
	await sn(0.3)
	var on_: float = pl._balance
	c.girdi_disari = {"yok": true}
	await c.in_()
	await sn(0.3)
	de("9a inince kollar iner", on_ != INF and pl._balance == INF and not c.ayakta, "önce %.2f" % on_)

	# --- 7: katının çevresinden
	var dv7 := duvar(Vector3(4, 4, 80), Vector3(35, 0, 20))      # z −20…60; zincir x 20'de 60…100: ikisinin arasından
	await get_tree().physics_frame
	await get_tree().physics_frame
	var t0 := Time.get_ticks_usec()
	var r: Array = c._rota(c._cikis_noktasi(), c._acik_nokta(o.iskeleler["Bati"][0]))
	var t1 := Time.get_ticks_usec()
	print("YOL %d köşe, %.1f ms: %s" % [r.size(), (t1 - t0) / 1000.0, r.map(func(p: Vector3) -> Vector3: return p.round())])
	pl.global_position = c._yer["cikis"]
	await sn(0.3)
	olay.clear()
	await c.bin_()
	var icinden := [INF]
	var vardi := await kadar(func() -> bool:
		var q: Vector3 = c.tekne.global_position - Vector3(35, 0, 20)
		icinden[0] = minf(icinden[0], Vector2(maxf(absf(q.x) - 2.0, 0.0), maxf(absf(q.z) - 40.0, 0.0)).length())
		return c.iskelede == "Bati", 160.0)
	de("7a kayıkçı katıyı dolaşır", vardi and icinden[0] > 0.8, "en yakın %.1f m, %s" % [icinden[0], olay])
	# yola çıktıktan sonra önüne gemi girer, sonra çekilir
	dv7.global_position = Vector3(35, 40, 20)
	await sn(0.2)
	c.gotur("Dogu")
	await kadar(func() -> bool: return c.tekne.global_position.x > 0.0, 60.0)
	dv7.global_position = Vector3(35, 0, 20)
	icinden[0] = INF
	vardi = await kadar(func() -> bool:
		var q: Vector3 = c.tekne.global_position - Vector3(35, 0, 20)
		icinden[0] = minf(icinden[0], Vector2(maxf(absf(q.x) - 2.0, 0.0), maxf(absf(q.z) - 40.0, 0.0)).length())
		return c.iskelede == "Dogu", 160.0)
	de("7b yolda önüne gireni dolaşır", vardi and icinden[0] > 0.6, "en yakın %.1f m" % icinden[0])
	dv7.queue_free()
	t0 = Time.get_ticks_usec()
	r = c._rota(c._cikis_noktasi(), c._acik_nokta(o.iskeleler["Bati"][0]))
	t1 = Time.get_ticks_usec()
	print("YOL düz %d köşe, %.1f ms" % [r.size(), (t1 - t0) / 1000.0])
	o.zincir.append([Vector3(10, 0, -5), Vector3(10, 0, 300)])
	t0 = Time.get_ticks_usec()
	r = c._rota(c._cikis_noktasi(), c._acik_nokta(o.iskeleler["Bati"][0]))
	t1 = Time.get_ticks_usec()
	de("7c yol yoksa boş", r.is_empty() and c._neden == "zincir", "%.1f ms" % ((t1 - t0) / 1000.0))
	o.zincir.pop_back()
	await c.in_()
	c.koy(Vector3(-30, 0, 100))


func devriye_dene(k: Kayik, c: Kayik) -> void:
	# --- 3, 4: iki kayık, devriye; kayıkçı durur, "don" denince geri götürür
	c.iskeleye_koy("Dogu")
	k.iskeleye_koy("Bati")
	pl.global_position = c._yer["cikis"]
	await sn(0.3)
	await c.bin_()
	Engine.time_scale = 6.0
	var g := Kayik.devriye_kur(self, o, [Vector3(0, 0, 42), Vector3(-4, 0, 42)], {"tayfa": false, "hiz": 0.3})
	var dv: Dictionary = o.devriyeler[-1]
	var cevap := ["don"]
	o.karar = func(_g: Node3D) -> String: return cevap[0]
	hud.set_qte("")
	k._uyan()
	await kadar(func() -> bool: return c.tekne.global_position.x < 30.0, 60.0)
	o.yasak = func(p: Vector3) -> bool: return p.x < 40.0
	de("3 ikinci kayıktaki oyuncu görülür", await kadar(func() -> bool: return "c:devriye gordu" in olay, 30.0), "şüphe %.2f uzaklık %.0f %s" % [dv["suphe"], g.global_position.distance_to(c.tekne.global_position), olay])
	de("4a seslendi", await kadar(func() -> bool: return "c:devriye seslendi" in olay, 30.0))
	var menzil := 0.0
	for n in g.find_children("*", "AudioStreamPlayer3D", true, false):
		menzil = maxf(menzil, (n as AudioStreamPlayer3D).max_distance)
	var uz := g.global_position.distance_to(c.tekne.global_position)
	de("4b sesi ulaşır, yazısı çıkar", menzil > uz * 1.5 and hud._qte.visible, "menzil %.0f uzaklık %.0f yazı %s" % [menzil, uz, hud._qte_ham])
	de("kayıkçı kürekleri bırakır", await kadar(func() -> bool: return absf(c.hiz) < 0.1, 12.0))
	de("don: biniş iskelesine döner", await kadar(func() -> bool: return "c:devriye don" in olay and c._hedef == "Dogu", 40.0), "%s uzaklık %.0f" % [olay, g.global_position.distance_to(c.tekne.global_position)])
	de("don: vardı, sorgu kapandı", await kadar(func() -> bool: return c.iskelede == "Dogu", 60.0) and "c:devriye kacti" in olay and not "c:devriye yakaladi" in olay, str(olay))
	await c.in_()

	# --- 10: yanı başında kaçış süresi; "yakala" kararı
	await k.bin_()
	k.koy(Vector3(-20, 0, 60), PI)
	k.girdi_disari = {"ileri": true}
	o.yasak = func(_p: Vector3) -> bool: return true
	dv["suphe"] = 1.0
	dv["hal"] = "gezi"
	dv["t"] = 0.0
	g.global_position = Vector3(-20, 0, 105)
	olay.clear()
	await kadar(func() -> bool: return "k:devriye seslendi" in olay, 5.0)
	k.koy(Vector3(-20, 0, 50), PI)
	var kacis := [0.0]
	var son_t := [k._t]
	await kadar(func() -> bool:
		if absf(k.hiz) >= 0.7:
			kacis[0] += k._t - son_t[0]
		son_t[0] = k._t
		g.global_position = k.tekne.global_position + Vector3(18, 0, 0)      # hep yanı başında
		return "k:devriye yakaladi" in olay, 40.0)
	de("10 kaçma süresi 7 sn", "k:devriye yakaladi" in olay and absf(kacis[0] - 7.0) < 1.2, "%.1f sn %s" % [kacis[0], olay])
	cevap[0] = "yakala"
	k.girdi_disari = {"yok": true}
	k.hiz = 0.0
	dv["t"] = 0.0
	dv["suphe"] = 1.0
	olay.clear()
	de("karar yakala", await kadar(func() -> bool: return "k:devriye yakaladi" in olay, 60.0), str(olay))
	o.yasak = Callable()

	# --- gerçek tuş ve kol
	Engine.time_scale = 4.0
	Kayik._bilir.clear()
	k.koy(Vector3(-20, 0, 60), PI)
	k._ogren = 8.0
	k.girdi_disari = {}
	await sn(0.4)
	var satir := k._istem_ad
	Input.action_press("move_forward")
	await sn(4.0)
	var duz := k.hiz
	Input.action_release("move_forward")
	de("gerçek tuş: W yürütür, satır çekilir", duz > 1.0 and satir == "kurek" and k._istem_ad == "", "hız %.2f satır %s>%s" % [duz, satir, k._istem_ad])
	var y0: float = k._yaw
	Input.action_press("move_left")
	await sn(2.5)
	Input.action_release("move_left")
	de("gerçek tuş: A basılı sola", wrapf(k._yaw - y0, -PI, PI) > 0.4, "%.2f" % wrapf(k._yaw - y0, -PI, PI))
	var say := TetikSay.new()
	add_child(say)
	var kol := GameState.pad
	GameState.pad = true
	await sn(1.5)
	y0 = k._yaw
	var m := InputEventJoypadMotion.new()
	m.axis = JOY_AXIS_TRIGGER_RIGHT
	m.axis_value = 1.0
	Input.parse_input_event(m)
	await sn(2.5)
	var don := wrapf(k._yaw - y0, -PI, PI)
	var yutuldu := say.n == 0
	m = m.duplicate()
	m.axis_value = 0.0
	Input.parse_input_event(m)
	await sn(0.3)
	GameState.pad = kol
	de("kol: RT sağ kürek, eşya kullanılmaz", don < -0.4 and yutuldu, "%.2f rad, kaçan olay %d" % [don, say.n])


## Yumruğun ortasının sap ekseninden ekranda görünen sapması (göz doğrusuna dik uzaklık, m); el sapta değilse -1
func sapma(k: Kayik) -> float:
	if pl._both_r == Vector3.INF:
		return -1.0
	var ters := pl.camera.global_transform.affine_inverse()
	var en := 0.0
	for i in 2:
		var g: OarGrip = k._kavrama[i]
		var el: Node3D = pl.free_hand if i == 0 else pl.hand
		var y := el.transform * Player.YUMRUK
		var h := ters * g.handle_point
		var n := y.normalized().cross((ters * g.lock_point - h).normalized())
		if n.length() > 0.05:
			en = maxf(en, absf(h.dot(n.normalized())))
	return en


## Eller çekişte küreğin sapından ayrılmaz. "yumuşak": Player'ın kendi takibi (düzeltmeden önceki hâl), karşılaştırma için
func el_dene(k: Kayik) -> void:
	Engine.time_scale = 1.0
	k.iskeleye_koy("Bati")
	pl.global_position = k._yer["cikis"]
	await sn(0.3)
	await k.bin_()
	k.koy(Vector3(-20, 0, 70), PI)
	for g: Dictionary in [{"ileri": true}, {"sol": true}, {"geri": true}]:
		k.girdi_disari = g
		await sn(1.5)
		var en := [0.0, 0.0]
		for yeni in 2:
			var t := 0.0
			var kare := 0
			while t < 3.5:
				if yeni == 0:
					k._tut_w = 0.0
				await get_tree().process_frame
				t += minf(get_process_delta_time(), 0.1)
				kare += int(t > 0.6 and sapma(k) >= 0.0)
				if t > 0.6:
					en[yeni] = maxf(en[yeni], sapma(k))
			de("eller sapta %s %s" % [g.keys()[0], ["(yumuşak)", "(yeni)"][yeni]], yeni == 0 or (kare > 10 and en[1] < 0.03), "en çok %.1f cm, %d kare" % [en[yeni] * 100.0, kare])
