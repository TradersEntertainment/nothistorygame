class_name HornWorld
extends Node3D
## Tek haritanın (World1453) kara surları kuşağı dışında kalan her şeyi: SiegeField'in içinde, dünya koordinatında.
##   · Su: Haliç (iç kolu surların dışında +z'ye uzanır), Boğaz (burnun ötesi), Marmara (surların güney ucu ve şehrin
##     güney kıyısı). Su yalnız su olan yerlere döşenir (kara surlarının hendeği kuru kalır).
##   · Şehir kıyı surları: Haliç boyunca (kuleler, Petrion kapısı, ağızda Eugenius kulesi), Marmara boyunca, burunda.
##   · Şehrin doğu yarısı (z −560…−1700): evler, kiliseler, serviler, Ayasofya, Hipodrom ve dikilitaş, Konstantin
##     sütunu, Büyük Saray'ın teraslı kalıntıları. Gece pencereler.
##   · Kuzey kıyı: Galata (GalataView: sur, evler, kule), Kasımpaşa sırtları, Pınarlar Vadisi'nde karaya çekilmiş
##     Osmanlı kadırgaları ve kızak yolu, kıyı boyunca çadırlar ve ateşler.
##   · Zincir (ağızda yüzen kütükler) ve ardında Haliç'teki Hıristiyan gemileri; Boğaz'ın ve Marmara'nın karşı kıyıları.
##   · Blakherna (bölge Blakherna değilse uzak siluet): tek yüksek sur, kuleler, Tekfur Sarayı.
##   · Uzak siluet (Landmarks1453.skyline): pusu delen düz renkli anıt kütleleri; suda kayıklar, yelkenliler, devriye
##     kadırgaları ve martılar (_water_life); Diplokionion'da demirli Osmanlı donanması; Khalkedon köyü.
##   · Tarih: Pınarlar Vadisi'ndeki kadırgalar ve kızak yolu 22 Nisan'dan önceki sayfalarda yok (Landmarks1453).
## Uzak görünüm; oynanış alanı değil. Bölgenin keep dikdörtgenlerine bir şey koymaz.

const BolumSirasi := preload("res://scripts/bolum_sirasi.gd")
const DON := preload("res://scripts/level/donanma.gd")
const YakinKur := preload("res://scripts/level/yakin_kur.gd")
const STONE := Color("cdbd9e")
const NEF_DUZ := Transform3D(Vector3(-1.2, 0, 0), Vector3(0, 1.2, 0), Vector3(0, 0, -1.2), Vector3.ZERO)      # nefin başı -z, sade ağınki +z
const KAYIK_DUZ := Transform3D(Vector3(-1.2, 0, 0), Vector3(0, 1.2, 0), Vector3(0, 0, -1.2), Vector3(0, 0.05, 0))      # PI dönük, 1,2 ölçek
const DARK_ARCH := Color("3a3034")     # kemer açıklıkları, pencereler (uzaktan karanlık iç)

var region_name := ""
var keep: Array = []
var keep_own: Array = []      # bölümün geçtiği yerler (SiegeField.keep_own); keep, öteki bölgelerin yapılarını da kapsar
var night := true                  # gündüz bölgelerinde pencereler yanmaz (Galata)
var _night: Array[Node3D] = []
var _day: Array[Node3D] = []
var rng := RandomNumberGenerator.new()
## Uçuş (WorldFlight): Dressing ağıyla kurulan kıyı surlarının kaba kutuları [Transform3D, boyut]
var flight_boxes: Array = []
var _ates: Array = []              # surdaki gece ateşleri: sudaki ışık yolları (DON.isik_yolu)
var _wall_men: Array = []          # kıyı surlarının ve Blakherna'nın savunanları (Garrison.far_men)


## Kıyı kareye girmiyor (SiegeField.kadraj): ufuktaki su durur, kıyılar ve şehirler kurulmaz
var yalniz_su := false

func build() -> void:
	rng.seed = 145321
	_zincir_kesimi = region_name == "horn_chain"
	var t := Time.get_ticks_msec()
	var prof := func(label: String) -> void:
		LoadingScreen.nabiz("horn." + label)      # 0.99.128: bölüm ortası kurulumda pencere canlı (kapsam dışında tek if)
		if OS.get_environment("WORLD_PROF") != "":
			print("PROF horn.", label, " ", Time.get_ticks_msec() - t, "ms")
		t = Time.get_ticks_msec()
	_marmara_yamaci()      # en önce: kiyi_surf bunu okur
	_water()
	_kiyi_seridi()
	prof.call("water")
	if yalniz_su:
		return
	_north_shore()
	prof.call("north_shore")
	_kuzey_etegi()
	prof.call("kuzey_etegi")
	_city_east()
	prof.call("city_east")
	_vlaherna()
	prof.call("vlaherna")
	_horn_walls()
	LoadingScreen.nabiz("horn.horn_walls")
	_horn_shore()
	prof.call("horn_walls")
	_marmara_walls()
	prof.call("marmara_walls")
	_chain()
	_night.append(DON.isik_yolu(self, _ates, World1453.SEA_Y, 0.6, _dalga))
	prof.call("chain")
	if region_name != "blachernae":
		_blachernae()
	LoadingScreen.nabiz("horn.blachernae")
	_far_shores()
	prof.call("far_shores")
	_monuments()
	prof.call("monuments")
	_water_life()
	_skyline = Landmarks1453.skyline(self, _free, region_name, keep)
	prof.call("water_life+skyline")
	if not _wall_men.is_empty():
		var root := Node3D.new()
		root.name = "WallMen"
		add_child(root)
		Garrison.far_men(root, _wall_men, Garrison.COATS)
		prof.call("wall_men")
	CityPlan.doseme_bitir()
	_ev_cevresi_kur()


func set_mode(mode: String) -> void:
	for n in _night:
		n.visible = mode != "day"
	for n in _day:
		n.visible = mode != "night"


## Bölgenin kenar kuşağı (dünya x, z; level/kenar_kusagi.gd ve kızak yamacı yazar): bölümün kendi arazisi, dünya oraya bir şey
## koymaz (koyunca kuşağın altında kalıyordu)
static var kusak := Rect2()
static var kusak_sahibi := 0

func _free(x: float, z: float, margin := 4.0) -> bool:
	if kusak.has_point(Vector2(x, z)) and is_instance_id_valid(kusak_sahibi):
		return false
	for r in keep:
		if (r as Rect2).grow(margin).has_point(Vector2(x, z)):
			return false
	return true


# ---------------------------------------------------------------- su

func _plane(x0: float, x1: float, z0: float, z1: float, sub := 0) -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(x1 - x0, z1 - z0)
	if sub > 0:
		pm.subdivide_width = int((x1 - x0) / sub)
		pm.subdivide_depth = int((z1 - z0) / sub)
	m.mesh = pm
	m.position = Vector3((x0 + x1) * 0.5, -1.6, (z0 + z1) * 0.5)
	if _water_mat == null:
		_water_mat = ShaderMaterial.new()
		_water_mat.shader = load("res://assets/shaders/water.gdshader")
		_water_mat.set_shader_parameter("foam_width", 0.0)
		_water_mat.set_shader_parameter("wave_height", _dalga)
	m.material_override = _water_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


var _water_mat: ShaderMaterial
var _dalga := 0.35      # Haliç suyunun dalga boyu; kıyı köpüğü de bunu izler
## Bölümün kurduğu düz kıyı (bölge yerelinde; Horn.build yazar): altında su yok. Zemini sudan 0,3 m yüksek, dalga tepesi
## uzakta 0,45 m: ordugâhın ortasında çadırların dibinde mavi göletler beliriyordu
static var kuru := Rect2()
static var kuru_sahibi := 0      # kıyıyı kuran düğüm: bölüm kapandıysa kesik geçersiz


## Vlaherna Sarayı'nın sura bakan yanı (18b surundan 30 m): saray ve kule damlarında sıra sıra kiremit, köşelerde sarmaşık;
## sur ile saray arasında avlu bahçesi: taş yol, bostan tarhları, meyve ağaçları, moloz duvar, kuyu. Eskiden çıplak topraktı
func _vlaherna() -> void:
	if region_name != "horn_bridge":
		return
	var c: Vector3 = World1453.LANDMARKS["blachernae_palace"]
	var g: Vector2 = Landmarks1453._ground(c, 15.0)
	var o := Vector3(c.x, lerpf(g.x, g.y, 0.6), c.z)
	var KOSK := load("res://scripts/level/saray_kosk.gd")
	KOSK.kirma_cati(self, Vector3(27.8, 4.2, 15.8), o + Vector3(0, 18.4, 0), Color("a8583c"), 18, 1.7)
	KOSK.kirma_cati(self, Vector3(9.4, 3.0, 9.4), o + Vector3(-9.0, 28.3, -9.0), Color("a8583c"), 19, 1.7)
	KOSK.sarmasik(self, o + Vector3(-13.06, 0.2, 6.4), Vector3.LEFT, 1.3, 8.6, 21)
	KOSK.sarmasik(self, o + Vector3(-13.06, 0.2, -11.5), Vector3.LEFT, 2.2, 7.0, 22)
	var surf := func(x: float, z: float) -> float: return World1453.surface_h(x, z)
	var rn := RandomNumberGenerator.new()
	rn.seed = 1812
	var nz := FastNoiseLite.new()
	nz.seed = 18
	nz.frequency = 0.06
	# Çayır: toprağın üstünü örten, kenarı yere batan ince katman; yol ve tarh çevresinde toprağa döner
	var B := Rect2(-695.5, -100.0, 58.0, 84.0)
	var ag := DON.Gemi.Ag.new()
	var nx := int(B.size.x / 1.4)
	var nzs := int(B.size.y / 1.4)
	for i in nzs + 1:
		for k in nx + 1:
			var x := B.position.x + B.size.x * k / nx
			var z := B.position.y + B.size.y * i / nzs
			var kn := minf(minf(x - B.position.x, B.end.x - x), minf(z - B.position.y, B.end.y - z))
			var gur := nz.get_noise_2d(x, z)
			var ot := clampf(0.6 + 1.3 * gur, 0.0, 1.0) * smoothstep(1.0, 7.0, kn)
			ag.v.append(Vector3(x, float(surf.call(x, z)) + lerpf(-0.25, 0.06, smoothstep(0.0, 4.0, kn + 3.0 * gur)) + 0.05 * nz.get_noise_2d(x * 9.0, z * 9.0), z))
			ag.n.append(Vector3(0.25 * nz.get_noise_2d(x * 13.0, z * 13.0), 1.0, 0.25 * nz.get_noise_2d(z * 13.0, x * 13.0)).normalized())
			ag.c.append(Color("c9b48a").lerp(Color("8aa052").lerp(Color("b4b068"), clampf(0.5 + nz.get_noise_2d(x * 4.0, z * 4.0), 0.0, 1.0)), ot).darkened(0.12 * absf(nz.get_noise_2d(x * 17.0, z * 17.0))))
			ag.u.append(Vector2(x, z))
	ag.izgara(0, nzs + 1, nx + 1, true)
	var cm: MeshInstance3D = DON.Gemi._koy(self, ag, DON.kiyi_mat(), "SarayBahcesi")
	cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cm.set_meta("no_walk", true)
	# Kapıdan sura, sur dibinden bahçeye taş yol (parça parça, her parça kendi yerinin yüksekliğinde)
	for k in 4:
		KOSK.tas_yol(self, [Rect2(-693.4 + k * 2.4, -73.0, 2.4, 2.0)], float(surf.call(-692.2 + k * 2.4, -72.0)) + 0.1, Color("a89a80"), 30 + k)
	for k in 12:
		KOSK.tas_yol(self, [Rect2(-693.4, -71.0 + k * 3.0, 1.9, 3.0)], float(surf.call(-692.4, -69.5 + k * 3.0)) + 0.1, Color("a89a80"), 40 + k)
	var bitki := {"cali": [], "servi": [], "cinar": [], "defne": [], "incir": []}
	var koy := func(tur: String, x: float, z: float, boy: float) -> void:
		if CityPlan.on_street(x, z, 0.7):
			return
		(bitki[tur] as Array).append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3(1.0, rn.randf_range(0.9, 1.12), 1.0) * boy), Vector3(x, float(surf.call(x, z)) - 0.1, z)))
	# Bostan: kabartılmış toprak tarhlar, üstünde sıra sıra marul, lahana, soğan
	var ta := DON.Gemi.Ag.new()
	for i in 3:
		for k in 4:
			var x := -687.6 + i * 6.4
			var z := -56.5 + k * 2.1
			var y: float = surf.call(x, z)
			if CityPlan.on_street(x, z, 3.3):
				continue
			DON.kutu(ta, Transform3D(Basis(Vector3.UP, rn.randf_range(-0.02, 0.02)), Vector3(x, y + 0.08, z)), Vector3(5.4, 0.34, 1.15), Color("4e3d29").darkened(rn.randf() * 0.12), 0.12)
			for m in 9:
				for yan: float in [-0.28, 0.28]:
					koy.call("cali", x - 2.3 + m * 0.575 + rn.randf_range(-0.05, 0.05), z + yan, rn.randf_range(0.26, 0.4) if (i + k) % 3 != 0 else rn.randf_range(0.45, 0.6))
					var son: Transform3D = (bitki["cali"] as Array)[-1]
					son.origin.y = y + 0.2
					(bitki["cali"] as Array)[-1] = son
	# Bahçe duvarı: bostanın iki yanında moloz, tepesi inişli çıkışlı, kapı yeri açık
	for kn: Array in [[Vector2(-690.6, -47.2), Vector2(-664.0, -47.2)], [Vector2(-664.0, -47.2), Vector2(-664.0, -59.2)]]:
		var a0: Vector2 = kn[0]
		var a1: Vector2 = kn[1]
		var n := int(a0.distance_to(a1) / 1.7)
		var yo := a1 - a0
		for j in n:
			if j == 3:
				continue
			var m := a0.lerp(a1, (j + 0.5) / n)
			if CityPlan.on_street(m.x, m.y, 0.9):
				continue
			var bh := 1.15 + 0.35 * CityHouses.pay(m, 9.0)
			DON.kutu(ta, Transform3D(Basis(Vector3.UP, atan2(-yo.y, yo.x)), Vector3(m.x, float(surf.call(m.x, m.y)) + bh * 0.5 - 0.5, m.y)), Vector3(yo.length() / n + 0.05, bh + 1.0, 0.45), Color("8a8170").lerp(Color("6f6a55"), CityHouses.pay(m, 10.0)), 0.08)
	var tm: MeshInstance3D = DON.Gemi._koy(self, ta, DON.kiyi_mat(), "BahceTarhi")
	tm.set_meta("no_walk", true)
	# Ağaçlar: bostanın ardında meyvelik, duvar diplerinde servi ve defne
	for i in 5:
		for k in 4:
			var x := -687.0 + i * 8.4 + rn.randf_range(-1.2, 1.2)
			var z := -41.0 + k * 6.2 + rn.randf_range(-1.0, 1.0)
			koy.call(["incir", "cinar", "defne"][(i * 2 + k) % 3], x, z, rn.randf_range(3.2, 5.0))
	for q: Vector2 in [Vector2(-678.5, -59.2), Vector2(-673.0, -58.8), Vector2(-662.0, -44.0), Vector2(-690.0, -96.5), Vector2(-686.5, -97.5)]:
		koy.call("servi", q.x, q.y, rn.randf_range(7.5, 10.5))
	for i in 46:
		var x := rn.randf_range(B.position.x + 3.0, B.end.x - 3.0)
		var z := rn.randf_range(-44.0, B.end.y - 3.0) if i % 3 > 0 else rn.randf_range(-98.0, -86.0)
		koy.call("cali", x, z, rn.randf_range(0.5, 1.3))
	DON.bitkiler(self, bitki, 500.0)
	var d := Dressing.new(1899)
	d.at(Vector3(-685.4, surf.call(-685.4, -62.4) + 0.05, -62.4), 0.3).well(Vector3.ZERO)
	var kaide := (o.y + 0.25) if g.y - g.x > 0.6 else maxf(o.y, float(surf.call(-682.0, -66.0)))      # sarayın taş kaidesinin üstü
	d.at(Vector3(-681.9, kaide, -68.95), PI * 0.5).bench(Vector3.ZERO)      # pencerenin altında
	d.at(Vector3(-681.46, kaide, -76.9), -PI * 0.5)      # küpler duvara yaslı, aralıklı (iç içe geçmişlerdi, arkalarında duvar yoktu)
	for i in 3:
		d.amphora(Vector3(-0.6 + i * 0.58, 0, [0.02, 0.1, 0.05][i]), -12.0 - [0.0, 2.5, 1.0][i])
	d.at(Vector3(-689.0, surf.call(-689.0, -80.4) + 0.05, -80.4), 0.4).firewood(Vector3.ZERO)
	d.build(self)


## Gece yaprağın yeşili söner, mavileşir (ay ışığında fosforlu yeşil duruyordu). `night` bayrağına bakılmaz: 38o ve 29 gece
## ortamıyla kurulup gündüze döner; göğün gerçek rengi izlenir, şafakta çalılar da yavaşça yeşerir
var _yaprak: Array = []      # [MultiMesh, gündüz renkleri]
var _yaprak_gece := 0.0

func _gece_yapragi() -> void:
	var t := Timer.new()
	t.name = "GeceYapragi"
	t.wait_time = 0.4
	t.autostart = true
	t.timeout.connect(_yaprak_bak)
	add_child(t)


func _yaprak_bak() -> void:
	var e := get_viewport().find_world_3d().environment
	var gok := e.sky.sky_material as ProceduralSkyMaterial if e and e.sky else null
	if gok == null:
		return
	var g := 1.0 - smoothstep(0.1, 0.3, gok.sky_top_color.get_luminance())
	if absf(g - _yaprak_gece) < (0.001 if g == 0.0 or g == 1.0 else 0.06):
		return
	_yaprak_gece = g
	if _yaprak.is_empty():
		for c in get_children():
			if c is MultiMeshInstance3D and String(c.name).begins_with("Kiyi_") and (c as MultiMeshInstance3D).multimesh.use_colors:
				var mm := (c as MultiMeshInstance3D).multimesh
				var r := PackedColorArray()
				for i in mm.instance_count:
					r.append(mm.get_instance_color(i))
				_yaprak.append([mm, r])
	for y: Array in _yaprak:
		var r: PackedColorArray = y[1]
		for i in r.size():
			(y[0] as MultiMesh).set_instance_color(i, r[i].lerp(r[i].lerp(Color.WHITE * 0.95, 0.5) * Color(0.78, 0.68, 0.8), g))


## Haliç'in suyu 4 m ızgara; kuru dikdörtgen ızgara çizgilerinden kesilir (parçalar aynı köşelerde buluşur, dalgada dikiş açılmaz)
func _halic_suyu() -> void:
	var x0 := -1000.0
	var z0 := -1700.0
	var w := World1453.HORN_S_X - x0
	var h := 560.0 - z0
	var nx := int(w / 4.0) + 1
	var nz := int(h / 4.0) + 1
	var sx := w / nx
	var sz := h / nz
	var i0 := 0
	var i1 := 0
	var j0 := 0
	var j1 := 0
	if kuru.size != Vector2.ZERO and is_instance_id_valid(kuru_sahibi):
		var k: Rect2 = World1453.world_rect(World1453.region(region_name), kuru)
		i0 = clampi(ceili((k.position.x - x0) / sx), 0, nx)
		i1 = clampi(floori((k.end.x - x0) / sx), 0, nx)
		j0 = clampi(ceili((k.position.y - z0) / sz), 0, nz)
		j1 = clampi(floori((k.end.y - z0) / sz), 0, nz)
		kuru = Rect2()
		_dalga = 0.16      # düz kıyı sudan 0,26 m yüksek; uzaktaki dalga tepesi (1,6 × 0,35) onu aşıp askerleri göl içinde bırakıyordu
	# Blakherna'dan kuzeye ova suya 16 m içeride giriyor: su levhasının kenarı kıyıdan uzakta, kuru çukurun üstünde asılı bitiyordu
	var kz := ceili((4.6 - z0) / sz)
	if j1 <= kz:
		_plane(World1453.HORN_S_X, World1453.HORN_S_X + 20.0, z0 + kz * sz, 560.0)
		var km := (get_child(get_child_count() - 1) as MeshInstance3D).mesh as PlaneMesh
		km.subdivide_width = 4
		km.subdivide_depth = nz - kz - 1
	if i1 <= i0 or j1 <= j0:
		_plane(x0, World1453.HORN_S_X, z0, 560.0, 4)
		return
	for p: Array in [[0, nx, 0, j0], [0, nx, j1, nz], [0, i0, j0, j1], [i1, nx, j0, j1]]:
		var a: int = p[1] - p[0]
		var b: int = p[3] - p[2]
		if a <= 0 or b <= 0:
			continue
		_plane(x0 + p[0] * sx, x0 + p[1] * sx, z0 + p[2] * sz, z0 + p[3] * sz)
		var pm := (get_child(get_child_count() - 1) as MeshInstance3D).mesh as PlaneMesh
		pm.subdivide_width = a - 1
		pm.subdivide_depth = b - 1


func _water() -> void:
	# Haliç (kuzey kıyının toprağı suyun üstüne biner)
	_halic_suyu()
	# Boğaz ve burnun ötesi: akıntı güneye (dünya +x), suda uzun köpük izleri
	_plane(-3200.0, 3600.0, -4200.0, -1700.0)
	var bm := (_water_mat as ShaderMaterial).duplicate() as ShaderMaterial
	var fw := global_transform.basis * Vector3(0.6, 0.0, 0.0) if is_inside_tree() else Vector3(0.6, 0.0, 0.0)
	bm.set_shader_parameter("flow", Vector2(fw.x, fw.z))
	bm.set_shader_parameter("streaks", 0.25)
	(get_child(get_child_count() - 1) as MeshInstance3D).material_override = bm
	# Marmara: şehrin güney kıyısı (şehir zemini suyun üstünde) ve surların güney ucunun ötesi
	_plane(-560.0, 3600.0, -1700.0, -12.0)
	_plane(700.0, 3600.0, -12.0, 1600.0)


# ---------------------------------------------------------------- kuzey kıyı

## raw: bölgenin düz alanlarını yok say (bölgenin kendi arazisi kenarında dünyayla buluşsun diye)
static func north_h(x: float, z: float, raw := false) -> float:
	if not raw:
		for r in SiegeField.flat_rects:
			if (r as Rect2).has_point(Vector2(x, z)):
				return SiegeField.flat_y - SiegeField.flat_sink()
	var shore := World1453.horn_n_x(z)
	if z < World1453.TIP.z + 40.0:
		shore = minf(shore, World1453.HORN_N_X - (World1453.TIP.z + 40.0 - z) * 0.8)
	var d := shore - x                          # kıyıdan içeri (+)
	var h := 2.0 + 42.0 * smoothstep(10.0, 520.0, d) * (0.65 + 0.35 * sin(z * 0.0042 + 0.7))
	# Pınarlar Vadisi: sırtlar arasında çukur
	h *= 1.0 - 0.65 * exp(-pow((z + 900.0) / 130.0, 2.0))
	# Galata tepesi
	var g: Vector3 = World1453.LANDMARKS["galata_center"]
	h += 26.0 * exp(-(pow((x - g.x) / 170.0, 2.0) + pow((z - g.z) / 150.0, 2.0)))
	# Kıyı: suya iner; kuzeyde (Boğaz) arazinin kesiği de kıyı eğimiyle denize iner (15 m'lik düz bir duvardı)
	var y := lerpf(-4.0, h, smoothstep(-6.0, 14.0, d) * smoothstep(-2100.0, -2030.0, z))
	if z > UC_Z0:
		y = maxf(y, _uc_yatak(x, z))
	return y if raw else SiegeField.flat_mix(y, x, z, SiegeField.flat_y)


## Haliç'in ucu: yatak z 470–550'de karaya yükselir (Kâğıthane ve Alibeyköy derelerinin getirdiği düzlük, iki dere yatağı
## oyuk). Eskiden su z 560'ta bıçakla kesiliyor, ötesinde 4 m derin kuru bir hendek dünyanın sonuna uzanıyordu
const UC_Z0 := 470.0
const UC_DERE := [Vector2(-752.0, 9.0), Vector2(-716.0, 7.0)]      # [orta x, salınım]

static func uc_dere_x(k: int, z: float) -> float:
	return (UC_DERE[k] as Vector2).x + (UC_DERE[k] as Vector2).y * sin(z * 0.021 + k * 2.0) - (10.0 if k == 0 else -4.0) * smoothstep(560.0, 900.0, z)


static func _uc_yatak(_x: float, z: float) -> float:
	return lerpf(-4.0, 0.15 + 2.6 * smoothstep(560.0, 900.0, z), smoothstep(UC_Z0, 552.0, z))


## Haliç'in ucundaki sazlığın ağı: [imza, parçalar (Mesh), kutu]. Yerleri aynıysa sonraki bölüm onu yeniden örmez (saplar tek tek
## hesaplanır, her Haliç bölümünün açılışında yinelenirdi)
static var _saz: Array = []
const SAZ_MENZIL := 420.0      # m: bundan uzakta çizilmez
const SAZ_PARCA := 32          # 4 bin sapın örgüsü saniyeler sürer: parça parça örülür


## sl: Mutfak.direkler listesi. 420 m'den yakına hiç gelinmeyen bölümde (ordugâh, zincir, Galata…) hiç örülmez: orada tek sapı
## çizilmiyordu, açılışta 3 milyon köşe boşuna hesaplanıyordu. Bölüm sazlığın yanındaysa (Eyüp, Blakherna) baştan, değilse yaklaşınca
func _saz_koy(sl: Array) -> void:
	var imza := hash(sl)
	if _saz.size() == 3 and _saz[0] == imza:
		for m: Mesh in _saz[1]:
			_saz_dugum(m, _saz[2])
		return
	var kutu := AABB(sl[0][0], Vector3.ZERO)
	for s: Array in sl:
		kutu = kutu.expand(s[0]).expand(s[1])
	var rn := RandomNumberGenerator.new()
	rn.seed = 5603
	var aglar: Array = []
	var hesap := func(i: int) -> Array:
		return (load("res://scripts/level/kiyi.gd") as GDScript).call("sap_dizileri", sl, sl.size() * i / SAZ_PARCA, sl.size() * (i + 1) / SAZ_PARCA, rn)
	var koy := func(_i: int, d: Array) -> void:
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
		aglar.append(m)
		_saz_dugum(m, kutu)
		if aglar.size() == SAZ_PARCA:
			_saz = [imza, aglar, kutu]
	if YakinKur.yakin(kutu, SAZ_MENZIL, keep):
		YakinKur.hemen(SAZ_PARCA, hesap, koy, "horn.saz")
	else:
		YakinKur.ekle(self, kutu, SAZ_MENZIL, SAZ_PARCA, hesap, koy)


## Her parça bütün sazlığın kutusunu taşır: hepsi aynı uzaklıkta, tek ağ gibi birlikte görünür ve kaybolur
func _saz_dugum(m: Mesh, kutu: AABB) -> void:
	var sm := MeshInstance3D.new()
	sm.name = "HalicSazi"
	sm.mesh = m
	sm.custom_aabb = kutu
	sm.material_override = DON.Mutfak.damar_mat()
	sm.visibility_range_end = SAZ_MENZIL
	sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ad: String in ["birlesik", "no_bake", "no_walk"]:
		sm.set_meta(ad, true)
	add_child(sm)


## Haliç'in ucundaki düzlüğün ova yanı (x −700 … −675: ovanın arazisi orada hâlâ hendeğe iniyordu), iki dere ve sazlık
func _halic_ucu() -> void:
	var yz := func(x: float, z: float) -> float:
		var y := maxf(north_surf(minf(x, World1453.HORN_S_X), z), SiegeField.surf(maxf(x, World1453.HORN_S_X + 0.01), z))
		return y
	var kes := func(x: float, z: float) -> bool:
		return not _free(x, z, 3.0)
	# Ova yanındaki şerit: köşeleri ovanın ızgarasıyla aynı (x −700, −675; z 24 m arayla)
	var ilk := -1
	for j in range(18, 37):
		var z := 36.0 + 24.0 * j
		var bos := j < 36 and not bool(kes.call(-700.0, z)) and not bool(kes.call(-675.0, z)) and not bool(kes.call(-688.0, z + 24.0))
		if bos and ilk < 0:
			ilk = j
		elif not bos and ilk >= 0:
			add_child(LowPoly.terrain(-700.0, -675.0, 36.0 + 24.0 * ilk, z, 1, j - ilk, func(x: float, pz: float) -> float:
				return (north_surf(-700.0, pz) if x < -690.0 else SiegeField.surf(-675.0, pz)) + (0.02 if x < -690.0 else 0.0),
				func(x: float, pz: float, _y: float, _s: float) -> Color: return Color("5e6a3e").lerp(Color("7a7048"), 0.25 + 0.25 * sin(x * 0.011 + pz * 0.007))))
			ilk = -1
	# Dereler: sığ yatak (çamurlu kıyı) ve üstünde akan su; Haliç'e karışır
	var rn := RandomNumberGenerator.new()
	rn.seed = 5602
	var ag := DON.Gemi.Ag.new()
	var su := SurfaceTool.new()
	su.begin(Mesh.PRIMITIVE_TRIANGLES)
	var var_su := false
	var saz: Array = []
	var bitki := {"cali": [], "defne": [], "incir": []}
	for k in 2:
		var onceki: Array = []
		var z := 512.0
		while z <= 896.0:
			var x := uc_dere_x(k, z)
			if bool(kes.call(x, z)):
				onceki = []
				z += 4.0
				continue
			var yar := lerpf(4.6, 1.7, smoothstep(520.0, 700.0, z)) + 0.5 * sin(z * 0.13 + k)
			var sy := maxf(World1453.SEA_Y + 0.02, float(yz.call(x, z)) + 0.05)
			var sat: Array = []
			for q: Array in [[-1.9, 0.02, "5e6a3e"], [-1.35, 0.16, "6b5f42"], [-1.0, 0.03, "4a4030"], [1.0, 0.03, "4a4030"], [1.35, 0.16, "6b5f42"], [1.9, 0.02, "5e6a3e"]]:
				var px := x + float(q[0]) * yar
				sat.append([Vector3(px, maxf(float(yz.call(px, z)), sy - 0.05) + float(q[1]) if absf(float(q[0])) < 1.6 else float(yz.call(px, z)) - 0.03, z), Color(q[2])])
			var ilk_v: int = ag.v.size()
			for q: Array in sat:
				ag.v.append(q[0])
				ag.n.append(Vector3.UP)
				ag.c.append(q[1])
				ag.u.append(Vector2((q[0] as Vector3).x, z))
			var s2 := [Vector3(x - yar, sy + 0.05, z), Vector3(x + yar, sy + 0.05, z)]
			if not onceki.is_empty():
				ag.izgara(ilk_v - 6, 2, 6, true)
				for v: Vector3 in [onceki[0], onceki[1], s2[0], onceki[1], s2[1], s2[0]]:
					su.set_normal(Vector3.UP)
					su.set_uv(Vector2(v.x, v.z) * 0.1)
					su.add_vertex(v)
				var_su = true
			onceki = s2
			# Kıyıda saz öbekleri, seyrek söğüt boyu defne
			for m in 2:
				var e := -1.0 if m == 0 else 1.0
				if rn.randf() < 0.75 * (1.0 - 0.7 * smoothstep(560.0, 800.0, z)):
					saz.append(Vector2(x + e * yar * rn.randf_range(1.05, 1.5), z + rn.randf_range(-2.0, 2.0)))
				if rn.randf() < 0.1:
					var bx := x + e * yar * rn.randf_range(2.0, 3.4)
					bitki["defne" if rn.randf() < 0.7 else "incir"].append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * rn.randf_range(2.2, 4.4)), Vector3(bx, float(yz.call(bx, z)) - 0.15, z)))
			z += 4.0
	# Haliç'in sığ ucunda sazlık kuşağı
	for i in 190:
		var x := rn.randf_range(-790.0, -688.0)
		var z := rn.randf_range(512.0, 566.0)
		var y := float(yz.call(x, z))
		if y < World1453.SEA_Y - 0.5 or y > 0.8 or bool(kes.call(x, z)) or (absf(x - uc_dere_x(0, z)) < 5.0 or absf(x - uc_dere_x(1, z)) < 4.0):
			continue
		saz.append(Vector2(x, z))
	if not saz.is_empty():
		var sl: Array = []
		for o: Vector2 in saz:
			var ob := o + Vector2(rn.randf_range(-0.4, 0.4), rn.randf_range(-0.4, 0.4))
			for j in rn.randi_range(7, 12):
				var p := ob + Vector2.from_angle(rn.randf() * TAU) * 0.75 * sqrt(rn.randf())
				var y := float(yz.call(p.x, p.y)) - 0.15
				var h := rn.randf_range(1.3, 2.5)
				var eg := Vector3(rn.randf_range(-0.16, 0.2), 0, rn.randf_range(-0.16, 0.16)) * h
				var u := Vector3(p.x, y + h, p.y) + eg
				sl.append([Vector3(p.x, y, p.y), u, rn.randf_range(0.011, 0.019), 0.05, Color("8a8a4c").lerp(Color("a89a5e"), rn.randf())])
				if j % 3 == 0:
					sl.append([u - Vector3(0, 0.02, 0), u + Vector3(0, 0.2, 0) + eg * 0.05, 0.034, 0.03, Color("6a4a2e")])
		LoadingScreen.nabiz("horn.saz_yer")
		_saz_koy(sl)
	DON.bitkiler(self, bitki, 700.0)
	if var_su:
		var ym: MeshInstance3D = DON.Gemi._koy(self, ag, DON.kiyi_mat(), "DereYatagi")
		ym.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ym.set_meta("no_walk", true)
		var mi := MeshInstance3D.new()
		mi.name = "Dere"
		mi.mesh = su.commit()
		mi.material_override = _water_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("no_walk", true)
		add_child(mi)


## Görünen arazinin yüzeyi (kuzey kıyı 40 m, doğu şehri 30 m, Asya 80 m ızgara): yapılar, çadırlar, ağaçlar, gemiler
## buna oturur (analitik yükseklik ızgara köşeleri arasında görünenden metrelerce sapabiliyordu)
static func north_surf(x: float, z: float) -> float:
	return _kaba(0, x, z)


static func dogu_kaba(x: float, z: float) -> float:
	return _kaba(1, x, z)


## Kaba arazilerin köşeleri: kuzey kıyı, doğu şehri, Asya, Haliç yamacının iki şeridi [x0, x1, z0, z1, nx, nz] (LowPoly.Izgara).
## Kurucular aynı köşeleri yüz binlerce kez soruyordu; düz alanlar değişince (SiegeField.yer_surum) hepsi yenilenir. Saklanan köşeler
## kilitsizdir: iş parçacığı her soruyu kendisi hesaplar
const KABA := [[-2600.0, -700.0, -2100.0, 900.0, 48, 75], [-760.0, 760.0, -1780.0, -700.0, 52, 36], [-3000.0, 1800.0, -3700.0, -2050.0, 60, 40],
	[-760.0, SERIT_X, -700.0, -3.0, 2, 28], [SERIT_X, World1453.HORN_S_X, -700.0, -3.0, 1, 28]]
static var _iz: Array[LowPoly.Izgara] = [null, null, null, null, null]
static var _iz_surum := -1

static func _kaba(n: int, x: float, z: float) -> float:
	var ana := OS.get_thread_caller_id() == OS.get_main_thread_id()
	if ana:
		if _iz_surum != SiegeField.yer_surum:
			_iz_surum = SiegeField.yer_surum
			_iz = [null, null, null, null, null]
		if _iz[n] != null:
			return _iz[n].y(x, z)
	var o: Array = KABA[n]
	var h: Callable = [north_h, _dogu_h, asia_h, SiegeField.city_ground, SiegeField.city_ground][n]
	if not ana:
		return LowPoly.surface_y(x, z, o[0], o[1], o[2], o[3], o[4], o[5], h)
	_iz[n] = LowPoly.Izgara.new(o[0], o[1], o[2], o[3], o[4], o[5], h)
	return _iz[n].y(x, z)


static func east_surf(x: float, z: float) -> float:
	var y := dogu_kaba(x, z)
	return _zincir_y(x, z, y) if _zincir_kesimi and ZINCIR.has_point(Vector2(x, z)) else y


## Zincir rıhtımının arkası (17, 19, 19o, 29, 29o): 30 m'lik iri kareler rıhtımla şehir tepesi arasında tek düz eğim çiziyor,
## toprak rıhtımın yarısını ve deniz kapısının altını (0,9 m) örtüyordu. Bu dikdörtgende arazi 1 m karelidir: surun önü suyun
## altında, surun ardı kapının eşiğinden başlayıp şehre yükselir. Kenarları iri arazinin köşeleridir (dikiş yok)
const ZINCIR := Rect2(-760.0, -1720.0, 4.0 * 1520.0 / 52.0, 240.0)
static var _zincir_kesimi := false


static func _zincir_y(x: float, z: float, kaba: float) -> float:
	var sur := World1453.HORN_S_X + 5.2      # surun ortası (yerel z −5,2)
	var y := minf(kaba, World1453.SEA_Y - 2.0)
	if x >= sur:
		var t := clampf((x - sur - 3.4) / (ZINCIR.end.x - sur - 3.4), 0.0, 1.0)
		y = lerpf(World1453.SEA_Y + 0.6, dogu_kaba(ZINCIR.end.x, z), t)
	return lerpf(kaba, y, smoothstep(0.0, 24.0, minf(z - ZINCIR.position.y, ZINCIR.end.y - z)))


## Doğu şehrinin zemini. Haliç kıyısının bitişiyle burun arasında sur çapraz gider; o surun denize bakan yanı eskiden şehir
## yüksekliğinde kalıp surun önünde çıplak toprak bir piramit yapıyordu: artık suya iner
static func _dogu_h(x: float, z: float) -> float:
	var h := World1453.city_ground(x, z)
	var a := Vector2(World1453.HORN_S_X, World1453.SHORE_END_Z)
	var y := (Vector2(World1453.TIP.x, World1453.TIP.z) - a).normalized()
	var d := (Vector2(x, z) - a).dot(Vector2(y.y, -y.x))
	return _hipo().zemin(x, z, lerpf(h, minf(h, -4.0), smoothstep(0.0, 14.0, d)))


static var _hipo_betik: GDScript

static func _hipo() -> GDScript:
	if _hipo_betik == null:
		_hipo_betik = load("res://scripts/world/hipodrom1453.gd")
	return _hipo_betik


static func asia_surf(x: float, z: float) -> float:
	return _kaba(2, x, z)


## Galata bölgesinde (10G, 13, 27) sur çemberinin batıdaki ilk dış dilimi rıhtım surunun köşesine bağlanır: eskiden kulesi batı
## kapısının tam önünde duruyor, çember ile rıhtım suru arasında açıklık kalıyordu
func _galata_ucu() -> Dictionary:
	if region_name != "galata":
		return {}
	var p := World1453.region("galata") * Vector3(-45.4, 0, 0.6)
	return {3: Vector2(p.x, p.z)}


## Karaya çekili kadırga (1,25 ölçek): başı kumda, kıçı sığ suda, omurgası zeminin eğimine yatar. Eskiden dümdüz, su yüzünün yarım
## metre üstünde duruyordu; kimi havada, kiminin burnu yamaca gömülüydü. Yamaç dikse gemi suya doğru kaydırılır.
static func _cekili_kadirga(x: float, z: float, yaw: float) -> Transform3D:
	const K := 1.25
	const SU := World1453.SEA_Y - 0.55      # yüzen kısmın omurgası suyun bu kadar altında
	var b := Basis(Vector3.UP, yaw)
	var o := Vector3(x, 0, z)
	var yb := 0.0
	var yk := 0.0
	var egim := 0.0
	for i in 14:
		var bas := o + b * Vector3(0, 0, -6.0 * K)
		var kic := o + b * Vector3(0, 0, 5.0 * K)
		yb = maxf(north_surf(bas.x, bas.z), SU)
		yk = maxf(north_surf(kic.x, kic.z), SU)
		egim = atan2(yb - yk, 11.0 * K)
		if egim < deg_to_rad(6.0):
			break
		o.x += 1.5
	b = b * Basis(Vector3.RIGHT, clampf(egim, 0.0, deg_to_rad(7.0)))
	o.y = lerpf(yk, yb, 5.0 / 11.0) - 0.25 * K - 0.1      # karinanın altı yerelde ~0,25: kuma hafif gömülü
	var kal := 0.0
	for q: Vector2 in [Vector2(-9.0, 1.4), Vector2(-7.5, 0.85), Vector2(-6.0, 0.3), Vector2(-4.0, 0.27), Vector2(-2.0, 0.23), Vector2(0.0, 0.2), Vector2(2.5, 0.25), Vector2(5.0, 0.3)]:
		var p := o + b * (Vector3(0, q.y, q.x) * K)
		kal = maxf(kal, north_surf(p.x, p.z) - p.y - 0.35)
	o.y += kal
	return Transform3D(b.scaled(Vector3.ONE * K), o)


## Kızak yolu: Diplokionion'daki donanmanın yanındaki kıyıdan (Boğaz) Galata surunun ardındaki sırtı aşıp Pınarlar Vadisi'ne
## iner. Son bölümü Bölüm 2'nin kendi kurduğu kavisle aynı noktalardan geçer (Slipway.ASIRMA); 2'de orayı bölüm döşer
const KIZAK_YOL := [Vector2(-1040.0, -1846.0), Vector2(-1062.0, -1838.0), Vector2(-1112.0, -1800.0), Vector2(-1182.0, -1742.0), Vector2(-1252.0, -1670.0), Vector2(-1306.0, -1590.0),
	Vector2(-1336.0, -1500.0), Vector2(-1346.0, -1410.0), Vector2(-1336.0, -1320.0), Vector2(-1304.0, -1244.0), Vector2(-1248.0, -1190.0), Vector2(-1192.0, -1148.0),
	Vector2(-1158.0, -1112.0)]

func _asirma_yolu() -> PackedVector2Array:
	var n: Array = KIZAK_YOL.duplicate()
	var as_: Array = load("res://scripts/level/slipway.gd").ASIRMA
	for k in range(0, as_.size() - 2 if region_name != "slipway" else 2):
		var q: Vector2 = as_[k]
		n.append(Vector2(World1453.SLIP_TOP.x - q.y, World1453.SLIP_TOP.z + q.x))
	if region_name != "slipway":      # vadiden Haliç kıyısına
		n.append_array([Vector2(-1040.0, -927.0), Vector2(-1000.0, -925.0), Vector2(-960.0, -925.0), Vector2(-940.0, -925.0)])
	else:
		n.append(Vector2(-1125.0, -1060.0))
	var out := PackedVector2Array()
	for i in range(1, n.size() - 2):
		var m := maxi(2, int((n[i] as Vector2).distance_to(n[i + 1]) / 6.0))
		for j in m:
			out.append((n[i] as Vector2).cubic_interpolate(n[i + 1], n[i - 1], n[i + 2], float(j) / m))
	out.append(n[n.size() - 2])
	return out


static func _yola_yakin(yol: PackedVector2Array, x: float, z: float, pay: float) -> bool:
	for i in range(0, yol.size(), 1):
		if absf(yol[i].x - x) < pay + 4.0 and absf(yol[i].y - z) < pay + 4.0 and yol[i].distance_to(Vector2(x, z)) < pay + 2.0:
			return true
	return false


## Yolun kendisi: çiğnenmiş toprak şerit, üstünde enine yağlı kütükler (arası 4,4 m)
func _kizak_yolu(yol: PackedVector2Array) -> void:
	if yol.size() < 2:
		return
	var rn := RandomNumberGenerator.new()
	rn.seed = 2204
	var kut: Array = []
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var onceki: Array = []
	var artan := 0.0
	var dolu := false
	for i in yol.size():
		var p := yol[i]
		if not _free(p.x, p.y, 3.0):
			onceki = []
			continue
		var t := (yol[mini(i + 1, yol.size() - 1)] - yol[maxi(i - 1, 0)]).normalized()
		var n := Vector2(-t.y, t.x)
		var sat: Array = []
		for q: float in [-4.4, -3.0, -1.2, 1.2, 3.0, 4.4]:
			var v := p + n * (q + 0.5 * sin(i * 1.3 + q * 2.0) * float(absf(q) > 2.0))
			var kenar := absf(q) > 4.0
			sat.append([Vector3(v.x, north_surf(v.x, v.y) + (-0.06 if kenar else 0.07), v.y), Color("66683e") if kenar else Color("77664a").darkened(0.12 * absf(sin(i * 0.9 + q)))])
		if not onceki.is_empty():
			for q in 5:
				for v: Array in [onceki[q], sat[q], onceki[q + 1], onceki[q + 1], sat[q], sat[q + 1]]:
					st.set_color(v[1])
					st.set_normal(Vector3.UP)
					st.add_vertex(v[0])
			dolu = true
			var o: Vector2 = yol[i - 1]
			var L := o.distance_to(p)
			while artan < L:
				var m := o.lerp(p, artan / L)
				var nn := n.rotated(rn.randf_range(-0.05, 0.05)) * rn.randf_range(2.4, 2.8)
				var u := m - nn
				var w := m + nn
				kut.append([Vector3(u.x, north_surf(u.x, u.y) + 0.16, u.y), Vector3(w.x, north_surf(w.x, w.y) + 0.16, w.y), rn.randf_range(0.17, 0.22), false, Color("6a4a2c").darkened(rn.randf_range(0.0, 0.22))])
				artan += 4.4
			artan -= L
		onceki = sat
	if not dolu:
		return
	var mi := MeshInstance3D.new()
	mi.name = "KizakIzi"
	mi.mesh = st.commit()
	mi.material_override = Nature.ground_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	add_child(mi)
	var km: MeshInstance3D = DON.Mutfak.direkler(self, kut, Color("6a4a2c"), 1453)
	km.name = "KizakKutugu"
	km.set_meta("no_walk", true)
	km.visibility_range_end = 900.0


func _north_shore() -> void:
	var hf := func(x: float, z: float) -> float: return north_surf(x, z)
	var cf := func(x: float, z: float, y: float, steep: float) -> Color:
		var c := Color("5e6a3e").lerp(Color("7a7048"), clampf(0.5 + 0.5 * sin(x * 0.011 + z * 0.007), 0.0, 1.0) * 0.5)
		if y < 0.4:
			c = Color("8a7a58")
		return c.darkened(clampf(steep * 0.5, 0.0, 0.25))
	# x −700'e kadar: kara surları ovasının arazisiyle birleşir (Haliç'in ucunun kuzeyinde boşluk kalmasın)
	add_child(LowPoly.terrain(-2600.0, -700.0, -2100.0, 900.0, 48, 75, hf, cf))
	LoadingScreen.nabiz("horn.kuzey_arazi")
	_halic_ucu()
	LoadingScreen.nabiz("horn.kuzey")      # bu adım tek parçaydı: 17, 18 ve Haliç bölümlerinin açılışında perde saniyelerce donuyordu
	var fleet := Landmarks1453.fleet_in_horn(self)
	var asirma := _asirma_yolu() if fleet or region_name == "slipway" else PackedVector2Array()      # 2'de (22 Nisan) yol döşeli, gemiler üstünde
	# Galata (Ceneviz kasabası): sur, evler, kule
	var tw: Vector3 = World1453.LANDMARKS["galata_tower"]
	var gc: Vector3 = World1453.LANDMARKS["galata_center"]
	var top := World1453.galata_top(tw)
	# Evler kutu değil, şehrin ve Galata bölümünün Kit evleri (CityHouses: yakın tam model, orta sade, uzak kutu)
	var gnd := Dressing.new(333)
	gnd.chunk = 240.0
	GalataView.build(self, hf, Vector2(tw.x, tw.z), top, Vector2(gc.x, gc.z), 150.0, -1.6, 1453, night, keep,
		func(list: Array) -> void: CityHouses.build(self, list, func(px: float, pz: float) -> float: return north_surf(px, pz), _free, gnd),
		_deniz_bolge(), _galata_ucu())
	LoadingScreen.nabiz("horn.kuzey")
	_night.append(gnd.build(self))
	LoadingScreen.nabiz("horn.kuzey")
	# Osmanlı yakası: çadırlar, ateşler (Galata'nın çevresi boş)
	var d := Dressing.new(331)
	d.chunk = 240.0
	var nd := Dressing.new(332)
	nd.chunk = 240.0
	var cad: Array = []
	var cadr: Array = []
	for i in 420:
		var z := rng.randf_range(-1250.0, 760.0)
		var shore := World1453.horn_n_x(z)
		var x := shore - rng.randf_range(40.0, 900.0)
		if Vector2(x - gc.x, z - gc.z).length() < 230.0 or not _free(x, z) or _yola_yakin(asirma, x, z, 9.0):
			continue
		var y := north_surf(x, z)
		var c: Color = [Color("e8dcc0"), Color("d8c8a0"), Color("c8262f"), Color("e0d4b8")][i % 4]
		# Osmanlı çadırı: saçaklı, kuşaklı, gergi ipli tek ağ (üst üste iki düz silindirdi)
		cad.append(Transform3D(Basis(Vector3.UP, fposmod(i * 2.39996, TAU)).scaled(Vector3.ONE * (0.92 + 0.2 * fposmod(i * 0.618, 1.0))), Vector3(x, y - 0.05, z)))
		cadr.append(c)
		if i % 3 == 0:
			nd.glow(Vector3(1.0, 1.2, 1.0), Vector3(x + 4.0, y + 0.8, z), Color("ffa040"))
	DON.cadirlar(self, cad, cadr)
	LoadingScreen.nabiz("horn.kuzey")
	# Pınarlar Vadisi: kıyıya çekilmiş kadırgalar (kızak yolundan gelenler) ve kızak yolu; 22 Nisan'dan önce yoklar
	var sp: Vector3 = World1453.LANDMARKS["springs"]
	var kad := [[], []]
	for i in 34:
		var z := sp.z - 170.0 + i * 10.0
		var x := World1453.HORN_N_X + rng.randf_range(-6.0, 18.0)
		if not _free(x - 8.0, z, 12.0):
			continue          # bölgenin (Bölüm 2'nin kızağı) içi
		var yaw := deg_to_rad(rng.randf_range(-8.0, 8.0))      # rastgele sıra her tarihte aynı kalsın: önce çekilir
		if not fleet:
			continue
		kad[i % 2].append(_cekili_kadirga(x - 8.0, z, PI * 0.5 + yaw))
	for k in 2:
		DON.gemiler(self, kad[k], ["osm", "osm2"][k])      # iki kutu, bir çubuktu
		DON.gemi_katisi(self, kad[k], "kadirga")
		LoadingScreen.nabiz("horn.kuzey")
	_kizak_yolu(asirma)
	LoadingScreen.nabiz("horn.kuzey")
	d.build(self)
	_night.append(nd.build(self))
	# Kuzey kıyıda ağaçlar ve serviler (kızak yolunun üstü boş)
	var bos: Array = [Rect2(gc.x - 220.0, gc.z - 220.0, 440.0, 440.0)]
	for p: Vector2 in asirma:
		if p.y > -1215.0:
			bos.append(Rect2(p.x - 5.5, p.y - 5.5, 11.0, 11.0))
	Scenery.trees(self, Vector3(-1500.0, 0, -300.0), 120.0, 900.0, 160, bos, hf, 3321, 0.5)


# ---------------------------------------------------------------- şehrin doğu yarısı

func _city_east() -> void:
	var hf := func(x: float, z: float) -> float: return _dogu_h(x, z)
	var ccf := func(x: float, z: float, y: float, steep: float) -> Color:
		var c := Color("7a7050").lerp(Color("5a6a40"), clampf(0.5 + 0.5 * sin(x * 0.05 - z * 0.04), 0.0, 1.0) * 0.6)
		if x < World1453.HORN_S_X:
			c = Color("42572e").lerp(Color("4f5c30"), 0.5 + 0.5 * sin(z * 0.05))      # surun dışındaki yamaç otlu (köşeler 30 m arayla: kıyının kum rengi bütün yamacı boyuyordu)
		elif y < -0.6:
			c = Color("66623f")
		return c.darkened(clampf(steep * 0.5, 0.0, 0.25))
	if _zincir_kesimi:
		var zr := ZINCIR
		var kx := 1520.0 / 52.0
		add_child(LowPoly.terrain(zr.end.x, 760.0, -1780.0, -700.0, 48, 36, hf, ccf))
		add_child(LowPoly.terrain(-760.0, zr.end.x, -1780.0, zr.position.y, 4, 2, hf, ccf))
		add_child(LowPoly.terrain(-760.0, zr.end.x, zr.end.y, -700.0, 4, 26, hf, ccf))
		var ince := func(x: float, z: float) -> float: return east_surf(x, z)
		add_child(LowPoly.terrain(-760.0, -760.0 + kx * 2.0, zr.position.y, zr.end.y, 2, 46, ince, ccf))
		add_child(LowPoly.terrain(-760.0 + kx * 2.0, zr.end.x, zr.position.y, zr.end.y, 58, 46, ince, ccf))
	else:
		add_child(LowPoly.terrain(-760.0, 760.0, -1780.0, -700.0, 52, 36, hf, ccf))
	LoadingScreen.nabiz("horn.city.arazi")
	# Sokaklar ve meydanlar (CityPlan): döşeme bütün şehir için burada; evler sokak kenarında, cephesi sokağa bakar
	var tp := Time.get_ticks_msec()
	var sub := func(label: String) -> void:
		LoadingScreen.nabiz("horn.city." + label)      # 0.99.128 (kapsam dışında tek if)
		if OS.get_environment("WORLD_PROF") != "":
			print("PROF horn.city.", label, " ", Time.get_ticks_msec() - tp, "ms")
		tp = Time.get_ticks_msec()
	CityPlan.graph()
	sub.call("plan")
	CityPlan.build_paving(self, _free)
	sub.call("paving")
	var surf := func(px: float, pz: float) -> float: return east_surf(px, pz)
	var nd := Dressing.new(341)
	nd.chunk = 240.0
	CityHouses.build(self, CityPlan.houses_in(-INF, -700.0), surf, _free, nd)
	_night.append(nd.build(self))
	_ev_cevresi(CityPlan.houses_in(-INF, -700.0))
	sub.call("houses")
	# Kiliseler (sokakların, evlerin ve anıtların dışında: blokların içi): haç planlı, kasnaklı kubbe, apsis, kiremit
	# beşik çatılar (eskiden kutu + silindir + top: havadan "küp küp"); birleşik ağ
	var cd := Dressing.new(344)
	cd.chunk = 240.0
	var placed := 0
	for i in 90:
		var x := rng.randf_range(-650.0, 600.0)
		var z := rng.randf_range(-1650.0, -700.0)
		var r := rng.randf_range(5.0, 8.5)
		if placed >= 22 or not World1453.in_city(x, z, 30.0) or not _free(x, z, 12.0) or CityPlan.blocked(x, z, r * 1.6):
			continue
		placed += 1
		_church(cd, Vector3(x, east_surf(x, z) - 0.3, z), r)
	cd.build(self)
	LoadingScreen.nabiz("horn.city.kilise")
	# Tarihî yapılar (Landmarks1453): Aya İrini, Augustaion, forumlar, manastırlar, limanlar, Altınkapı...
	Landmarks1453.build(self, _free, region_name, keep_own)
	LoadingScreen.nabiz("horn.city.anit")
	_iskele_gemileri()
	sub.call("landmarks")
	# Mese'nin revakları
	_porticoes()
	sub.call("porticoes")
	# Ayasofya, Hipodrom ve dikilitaş, Konstantin sütunu, Büyük Saray terasları
	var ay2: Vector3 = World1453.LANDMARKS["ayasofya"]
	if _free(ay2.x, ay2.z, 60.0):
		# Yerdeki Ayasofya'nın kendisi (ByzCity.aya_exterior, bölümlerin Ayasofya'sı; World1453.far_aya): eskiden ayrı, iki
		# kat büyük, koyu kızıl bir model (Scenery.hagia_merged). Uzakta uzak siluet (Landmarks1453.skyline) yerini alır.
		var fa := World1453.far_aya(self)
		(fa.get_node("FarAyasofyaLo") as GeometryInstance3D).visibility_range_end = Landmarks1453.SK_NEAR + 60.0
	var d := Dressing.new(342)
	d.chunk = 240.0
	# İstanbul 1453 (IstSehir): yeni parçası yerleşen eski yapı boş bir Dressing'e kurulur (çizilmez; çifte yapı yok)
	var d_ist := d
	var ist_old := IstSehir.replaced(region_name)
	# Hipodrom ve Büyük Saray'ın terasları (hipodrom1453.gd): eskiden kuzey-güney doğrultusunda düz kutulardı; doğu duvarı
	# Marmara surunun dışında asılı, kuzey ucu toprağa gömülüydü
	if not ("hippodrome" in ist_old) and _free(_hipo().nokta(52.0, 0.0).x, _hipo().nokta(52.0, 0.0).z, 40.0):
		_hipo().kur(self)
	if not ("great_palace" in ist_old):
		_hipo().saray_kur(self, _free)
	d = Dressing.new(0) if "forum_constantine" in ist_old else d_ist
	var col: Vector3 = World1453.LANDMARKS["column"]
	if region_name != "byz_aya":            # Ayasofya parçası kendi sütununu kurar (ev:column)
		# Yerdeki Konstantin Sütunu'nun biçimi (ByzCity.COLUMN: kaide, porfir gövde, altın halkalar)
		ByzCity.column_parts(func(kind: String, sz: Vector3, at: Vector3, c: Color, _solid: bool) -> void:
			var q := Vector3(col.x, east_surf(col.x, col.z), col.z) + at
			if kind == "box":
				d.box(sz, q, c)
			else:
				d.cyl(sz.x, sz.y, q, c, Vector3.ZERO, 12))
	d = d_ist
	d.build(self)
	LoadingScreen.nabiz("horn.city.hipodrom")
	# Serviler ve çınarlar: blokların içindeki bahçelerde (sokaklara, evlere değmez)
	var cyp: Array = []
	var pln: Array = []
	for i in 1600:
		var x := rng.randf_range(-700.0, 700.0)
		var z := rng.randf_range(-1700.0, -700.0)
		var big := i % 5 == 0
		if not World1453.in_city(x, z, 16.0) or not _free(x, z) or CityPlan.blocked(x, z, 4.5 if big else 1.5):
			continue
		var t := Scenery._t(Vector3(x, east_surf(x, z) - 0.2, z), Vector3(0, rng.randf() * TAU, 0), Vector3.ONE * rng.randf_range(0.9, 1.5))
		if big:
			pln.append(t)
		else:
			cyp.append(t)
	Scenery.scatter(self, Scenery.plane_tree_mesh(), pln)
	Scenery.scatter(self, Scenery.cypress_mesh(), cyp)


## Mahalle kilisesi (kapalı Yunan haçı planı, Bizans orta dönemi): kare naos, haç kollarının kiremit beşik çatıları,
## ortada pencereli kasnak ve kurşun kubbe, doğuda apsis, batıda alçak narteks, yanlarda kemerli pencereler. Yönü yerinden
## (rastgele sıra tüketmez). r: eski kutunun ölçüsü (5–8,5 m).
func _church(d: Dressing, p: Vector3, r: float) -> void:
	var yaw := fposmod(p.x * 0.37 + p.z * 0.11, 1.0) * 0.6 - 0.3
	d.at(p, yaw)
	var w := r * 2.0
	var L := r * 2.4
	var h := r * 1.15
	var col := Color("b87060").lerp(Color("c8906a"), fposmod(p.x * 0.013 - p.z * 0.007, 1.0))
	var tile := Landmarks1453.TILE
	d.box(Vector3(w, h, L), Vector3(0, h * 0.5, 0), col)
	d.box(Vector3(w + 0.12, 0.3, L + 0.12), Vector3(0, h * 0.6, 0), Landmarks1453.LIGHT)
	d.prism(Vector3(w * 0.5, r * 0.45, L + 0.5), Vector3(0, h + r * 0.225, 0), tile)
	d.prism(Vector3(w * 0.5, r * 0.45, w + 0.5), Vector3(0, h + r * 0.225, 0), tile.darkened(0.06), Vector3(0, 90, 0))
	Landmarks1453._dome(d, Vector3(0, h + r * 0.35, 0), r * 0.42, r * 0.5)
	Landmarks1453._apse(d, Vector3(0, 0, -L * 0.5), r * 0.42, h * 0.75, col.darkened(0.05))
	d.box(Vector3(w * 0.9, h * 0.62, r * 0.7), Vector3(0, h * 0.31, L * 0.5 + r * 0.35), col.lightened(0.05))
	d.prism(Vector3(w * 0.94, r * 0.3, r * 0.8), Vector3(0, h * 0.62 + r * 0.15, L * 0.5 + r * 0.35), tile, Vector3(0, 90, 0))
	for sx: float in [-1.0, 1.0]:
		for k in 3:
			var zz := -L * 0.3 + k * L * 0.3
			d.box(Vector3(0.15, r * 0.4, r * 0.18), Vector3(sx * (w * 0.5 + 0.02), h * 0.55, zz), DARK_ARCH)
	d.at(Vector3.ZERO)


## Mese'nin Philadelphion'un doğusundaki kesimi revaklı: iki yanda sütun dizisi ve üstünde düz çatı (kavşaklarda
## ve meydanlarda açık)
func _porticoes() -> void:
	var g := CityPlan.graph()
	var nodes: PackedVector3Array = g["nodes"]
	var edges: Array = g["edges"]
	var d := Dressing.new(343)
	d.chunk = 240.0
	for ei in edges.size():
		if not CityPlan.portico(ei):
			continue
		var a: Vector3 = nodes[(edges[ei] as Vector2i).x]
		var b: Vector3 = nodes[(edges[ei] as Vector2i).y]
		var dir := Vector2(b.x - a.x, b.z - a.z)
		var len := dir.length()
		dir /= len
		var n := dir.orthogonal()
		var hw: float = (g["width"] as PackedFloat32Array)[ei] * 0.5
		var yaw := rad_to_deg(atan2(dir.x, dir.y))
		for side: float in [-1.0, 1.0]:
			var t := 2.25
			var run: Array = []
			while t < len:
				var q := Vector2(a.x, a.z) + dir * t
				var cq := q + n * side * (hw + 0.6)
				var open := not _free(cq.x, cq.y, 2.0) or CityPlan.on_plaza(cq.x, cq.y, 1.0) or CityPlan.on_side_street(cq.x, cq.y, 1.2)
				if not open:
					var y := World1453.surface_h(cq.x, cq.y)
					d.box(Vector3(0.8, 0.4, 0.8), Vector3(cq.x, y + 0.1, cq.y), Color("b8b0a0"), Vector3(0, yaw, 0))
					d.cyl(0.26, 4.4, Vector3(cq.x, y + 2.3, cq.y), Color("cfc8b8"), Vector3.ZERO, 8)
					d.box(Vector3(0.75, 0.35, 0.75), Vector3(cq.x, y + 4.55, cq.y), Color("b8b0a0"), Vector3(0, yaw, 0))
					run.append(Vector3(cq.x, y, cq.y))
				if open or t + 4.5 >= len:
					_portico_roof(d, run, n * side, yaw)
					run = []
				t += 4.5
	d.build(self)


func _portico_roof(d: Dressing, run: Array, out: Vector2, yaw: float) -> void:
	if run.size() < 2:
		return
	var p0: Vector3 = run[0]
	var p1: Vector3 = run[run.size() - 1]
	var y := -INF
	for p: Vector3 in run:
		y = maxf(y, p.y)
	var m := (p0 + p1) * 0.5 + Vector3(out.x, 0, out.y) * 1.9
	d.box(Vector3(4.4, 0.45, p0.distance_to(p1) + 1.2), Vector3(m.x, y + 4.8, m.z), Color("b06048"), Vector3(0, yaw, 0))


# ---------------------------------------------------------------- kıyı surları

## Haliç surunun dışındaki yamacın zemini, z −700 … −3 (doğusunda aynı şerit _city_east'in arazisinde): şehir arazisi x −700'de
## bitiyordu; rıhtım, yamaç ve merdiven yalnız görüntüydü, dışarı çıkan içinden geçip suyun dibine düşüyordu. Köşeleri doğu
## arazisinin sütunlarıyla (−760, −730,8, −701,5) ve şehir arazisinin satırlarıyla aynı: dikişte basamak olmaz. Bölümün
## kendi kıyısını kurduğu yerde (keep) satırlar atlanır.
const SERIT_X := -760.0 + 2.0 * 1520.0 / 52.0

func _kiyi_seridi() -> void:
	const N := 28
	var dz := (700.0 - 3.0) / N
	var renk := func(_x: float, z: float, _y: float, steep: float) -> Color:      # doğudaki otlu yamaçla aynı
		return Color("42572e").lerp(Color("4f5c30"), 0.5 + 0.5 * sin(z * 0.05)).darkened(clampf(steep * 0.5, 0.0, 0.25))
	var ilk := -1
	for j in N + 1:
		var bos := j < N
		if bos:
			var r := Rect2(-760.0, -700.0 + j * dz, 60.0, dz)
			for k: Rect2 in keep:
				bos = bos and not k.intersects(r)
		if bos and ilk < 0:
			ilk = j
		elif not bos and ilk >= 0:
			var z0 := -700.0 + ilk * dz
			var z1 := -700.0 + j * dz
			add_child(LowPoly.terrain(-760.0, SERIT_X, z0, z1, 2, j - ilk, SiegeField.city_ground, renk))
			add_child(LowPoly.terrain(SERIT_X, World1453.HORN_S_X, z0, z1, 1, j - ilk, SiegeField.city_ground, renk))
			ilk = -1


## Kapının geçidi: yarı eni; kapı diliminin (iki ayak ve geçit) yarı boyu; kapının yanındaki kulelerin kapıya uzaklığı
const KAPI_HW := 2.6
const KAPI_YAN := 6.0
const KAPI_KULE := 10.2


## Haliç surunun kapıları (dünya). Sur, kıyı kaplaması ve patikalar aynı listeyi kullanır
static func halic_kapilari() -> Array:
	var out: Array = [World1453.LANDMARKS["petrion_gate"]]
	for gz: float in World1453.HORN_GATE_Z:
		out.append(Vector3(World1453.HORN_S_X, 0.0, gz))
	return out


## Kule yerleri (surun başından uzaklık): tower_step aralıkla; her kapının iki yanında birer kule, kapıya yakın düşen aradaki
## kuleler kurulmaz (Amalfi kapısının açıklığında kule dikiliyordu). kt: kapıların uzaklıkları
static func sur_kuleleri(len: float, tower_step: float, kt: Array) -> Array:
	var out: Array = []
	var t := tower_step * 0.5
	while t < len:
		var yakin := false
		for g: float in kt:
			yakin = yakin or absf(t - g) < KAPI_KULE + 9.5
		if not yakin:
			out.append(t)
		t += tower_step
	for g: float in kt:
		out.append_array([g - KAPI_KULE, g + KAPI_KULE])
	out.sort()
	return out


## Haliç kıyısının ve şehrin görünen zemini: surun dışındaki kıyı şeridi (_kiyi_seridi) ve Marmara yamacı dahil
static func kiyi_surf(x: float, z: float) -> float:
	var y := _kiyi_kaba(x, z)
	return y if _my_y.is_empty() else maxf(y, _yamac_y(x, z))


# Marmara surunun denize inen yamacı. Şehrin arazisi 30 m karelidir ve sur ona çapraz gider: surun dışında, dibinden denize
# testere dişi gibi sivri toprak tepeler ve aralarında surun temelini açıkta bırakan çukurlar duruyordu. Üstüne 4 m aralı,
# bütün dişleri örten düzgün bir yamaç serilir; kapıların önü boş kalır.
const MY_A := Vector2(700.0, -14.0)          # Marmara surunun güney ucu (sur buradan TIP'e gider)
const MY_ADIM := 4.0
const MY_W := [1.0, 4.0, 7.5, 11.5, 16.0, 21.0, 27.0, 34.0, 42.0]
static var _my_y := PackedFloat32Array()     # köşe yükseklikleri (istasyon × MY_W); boş: kurulmadı

static func _my_yon() -> Vector2:
	return (Vector2(World1453.TIP.x, World1453.TIP.z + 4.0) - MY_A).normalized()


static func _my_nok(t: float, w: float) -> Vector2:
	var d := _my_yon()
	return MY_A + d * t + Vector2(-d.y, d.x) * w


static func _yamac_y(x: float, z: float) -> float:
	var d := _my_yon()
	var q := Vector2(x, z) - MY_A
	var t := q.dot(d) / MY_ADIM
	var w := q.dot(Vector2(-d.y, d.x))
	var m := MY_W.size()
	var n := _my_y.size() / m
	if t < 0.0 or t >= n - 1 or w < float(MY_W[0]) or w >= float(MY_W[m - 1]):
		return -INF
	var i := int(t)
	var k := 0
	while w > float(MY_W[k + 1]):
		k += 1
	var u := t - i
	var v := (w - float(MY_W[k])) / (float(MY_W[k + 1]) - float(MY_W[k]))
	return lerpf(lerpf(_my_y[i * m + k], _my_y[i * m + m + k], u), lerpf(_my_y[i * m + k + 1], _my_y[i * m + m + k + 1], u), v)


## Yamacı hesaplar ve kurar
func _marmara_yamaci() -> void:
	_my_y = PackedFloat32Array()
	var L := MY_A.distance_to(Vector2(World1453.TIP.x, World1453.TIP.z + 4.0))
	var kapi: Array = World1453.MARMARA_GATES.map(func(g: float) -> float: return L * g)      # MY_A'dan uzaklık
	var n := int(L / MY_ADIM) + 1
	var m := MY_W.size()
	# Surun dibindeki dişlerin tepesi (zarf) ve yamacın payı: kapıda ve bölümün kendi alanında 0
	var e := PackedFloat32Array()
	var f := PackedFloat32Array()
	for i in n:
		var t := i * MY_ADIM
		var p := _my_nok(t, 2.0)
		var q := _my_nok(t, 8.0)
		e.append(maxf(_kiyi_kaba(p.x, p.y), _kiyi_kaba(q.x, q.y)))
		var o := _my_nok(t, 22.0)
		var pay := smoothstep(0.0, 24.0, minf(t, L - t))
		if not _free(o.x, o.y, 26.0):
			pay = 0.0
		for g: float in kapi:
			pay = minf(pay, smoothstep(7.0, 26.0, absf(t - g)))
		pay = minf(pay, smoothstep(20.0, 40.0, absf(t - float(kapi[2]))))      # Kontoskalion: kapıdan rıhtıma geniş ağız
		f.append(pay)
	for i in range(1, n):
		f[i] = minf(f[i], f[i - 1] + 0.2)
	for i in range(n - 2, -1, -1):
		f[i] = minf(f[i], f[i + 1] + 0.2)
	var zarf := PackedFloat32Array()
	for i in n:
		var b := -INF
		for k in range(maxi(i - 4, 0), mini(i + 5, n)):
			b = maxf(b, e[k])
		zarf.append(b)
	var y := PackedFloat32Array()
	for i in n:
		var top := 0.0
		var say := 0
		for k in range(maxi(i - 4, 0), mini(i + 5, n)):
			top += zarf[k]
			say += 1
		var tepe := maxf(top / say, 0.6)
		var en := clampf(1.7 * (tepe + 2.6), 13.0, 40.0)
		# limanlarda (Theodosius bostanı, Kontoskalion rıhtımı) yamaç sura yakın biter
		var ld := minf(absf(i * MY_ADIM - float(kapi[1])), absf(i * MY_ADIM - float(kapi[2])))
		en = lerpf(minf(en, 18.0), en, smoothstep(54.0, 90.0, ld))
		for k in m:
			var w := float(MY_W[k])
			var o := _my_nok(i * MY_ADIM, w)
			var kaba := _kiyi_kaba(o.x, o.y) if w < 36.0 else -4.0
			var u := clampf(w / en, 0.0, 1.0)
			var pr := lerpf(World1453.SEA_Y - 1.6, tepe, pow(1.0 - u, 1.35)) + 0.45 * sin(i * 0.83 + k * 2.1) * u * (1.0 - u) * 4.0
			y.append(lerpf(kaba - 0.6, maxf(pr, kaba + 0.08), f[i]))
	_my_y = y
	# Ağ: 240 m'lik parçalar; arazi malzemesi, şehir yamacının renkleri
	var rn := RandomNumberGenerator.new()
	rn.seed = 3627
	var bitki := {"cali": [], "defne": [], "incir": []}
	var parca := int(240.0 / MY_ADIM)
	var i0 := 0
	while i0 < n - 1:
		var i1 := mini(i0 + parca, n - 1)
		var ag := DON.Gemi.Ag.new()
		var dolu := false
		for i in range(i0, i1 + 1):
			dolu = dolu or f[i] > 0.0
			for k in m:
				var o := _my_nok(i * MY_ADIM, MY_W[k])
				var yy := y[i * m + k]
				var ia := maxi(i - 1, 0)
				var ib := mini(i + 1, n - 1)
				var ka := maxi(k - 1, 0)
				var kb := mini(k + 1, m - 1)
				var d := _my_yon()
				var gt := (y[ib * m + k] - y[ia * m + k]) / ((ib - ia) * MY_ADIM)
				var gw := (y[i * m + kb] - y[i * m + ka]) / (float(MY_W[kb]) - float(MY_W[ka]))
				var g2 := d * gt + Vector2(-d.y, d.x) * gw
				ag.v.append(Vector3(o.x, yy, o.y))
				ag.n.append(Vector3(-g2.x, 1.0, -g2.y).normalized())
				var c := Color("7a7050").lerp(Color("5a6a40"), clampf(0.5 + 0.5 * sin(o.x * 0.05 - o.y * 0.04), 0.0, 1.0) * 0.6)
				c = c.lerp(Color("8a7a58"), 1.0 - smoothstep(-1.4, 0.7, yy + 0.4 * sin(i * 0.9)))
				ag.c.append(c)
				ag.u.append(o)
				if f[i] >= 0.99 and yy > 0.6 and k > 0 and k < m - 2 and rn.randf() < 0.075:
					var yer := o + d * rn.randf_range(-1.6, 1.6)
					var tur: String = ["cali", "cali", "cali", "defne", "incir"][rn.randi() % 5]
					var by := rn.randf_range(0.7, 1.5) if tur == "cali" else rn.randf_range(2.0, 3.8)
					bitki[tur].append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * by), Vector3(yer.x, _yamac_y(yer.x, yer.y) - 0.12, yer.y)))
		if dolu:
			ag.izgara(0, i1 - i0 + 1, m, true)
			var mi: MeshInstance3D = DON.Gemi._koy(self, ag, Nature.ground_material(), "MarmaraYamaci")
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("terrain", true)
		i0 = i1
	DON.bitkiler(self, bitki, 700.0)


static func _kiyi_kaba(x: float, z: float) -> float:
	if z < -700.0:
		return east_surf(x, z)
	if x < World1453.HORN_S_X and z <= -3.0:
		if x < SERIT_X:
			return _kaba(3, x, z)
		return _kaba(4, x, z)
	return SiegeField.city_surf(x, z)


func _wall_run(a: Vector3, b: Vector3, h: float, tower_step: float, d: Dressing, merl: Array, nd: Dressing, gates: Array = [], kapi_kapali := false) -> void:
	# Kendi rastgelesi: parça ve kule sayısı değişince sonraki kurucuların (kayalık, evler) dizilişi kaymasın
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150 + int(absf(a.x) + absf(a.z) + absf(b.z))
	var kati: Array = []          # yakın katmanın (tek ağ, no_walk) çarpışma kutuları: [Transform3D, boy]
	var dir := (b - a)
	var len := dir.length()
	dir /= len
	var yaw := rad_to_deg(atan2(dir.x, dir.z))
	var side := Vector3(dir.z, 0, -dir.x)
	# Oynanış alanının kenarında parçalar kısalır (8 m): ucu alana giren 40 m'lik parça bölümün kendi surunun arkasından
	# geçip kapısını kapatıyordu (her yer yürünür)
	# Kapı noktası kesim yeridir: açıklık tam kapının yerinde (eskiden 40 m'lik parçanın ortasında açılıyor, şehirden gelen
	# yol düz duvara çıkıyordu), kalan duvar normal bölünür
	var cuts: Array = []
	var kt: Array = []
	for g: Vector3 in gates:
		kt.append((g - a).dot(dir))
	kt.sort()
	var dilim: Array = []
	var t0 := 0.0
	for g: float in kt:
		dilim.append(Vector2(t0, g - KAPI_YAN))
		t0 = g + KAPI_YAN
	dilim.append(Vector2(t0, len))
	for dl: Vector2 in dilim:
		var n := maxi(1, int(ceil((dl.y - dl.x) / 40.0)))
		for k in n:
			var q0 := a + dir * lerpf(dl.x, dl.y, float(k) / n)
			var q1 := a + dir * lerpf(dl.x, dl.y, float(k + 1) / n)
			if _free(q0.x, q0.z, 6.0) and _free(q1.x, q1.z, 6.0):
				cuts.append([q0, q1])
			else:
				var m := int(ceil(q0.distance_to(q1) / 8.0))
				for j in m:
					cuts.append([q0.lerp(q1, float(j) / m), q0.lerp(q1, float(j + 1) / m)])
	# Kapılar
	var kapilar: Array = []
	for g: float in kt:
		var g0 := a + dir * (g - KAPI_YAN)
		var g1 := a + dir * (g + KAPI_YAN)
		var gm := (g0 + g1) * 0.5
		if _free(gm.x, gm.z, 6.0) and _free(g0.x, g0.z, 2.0) and _free(g1.x, g1.z, 2.0):
			kapilar.append([g0, g1])
			_kapi_kur(gm, dir, side, _wall_top(gm, side, h), kati, nd, kapi_kapali)
	# Bölümün suruyla bu sur arasında 14 m'ye varan boşluk kalıyordu (kuşatılmış şehrin suru açık, evler görünüyordu):
	# sınıra kadar bir ek parça ve birleştikleri yerde kule
	var ekler: Array = _sur_ekleri(a, dir, len, cuts + kapilar)
	var asil := cuts.size()
	for e: Array in ekler:
		cuts.append([a + dir * float(e[0]), a + dir * float(e[1])])
	for k in cuts.size():
		var p0: Vector3 = cuts[k][0]
		var p1: Vector3 = cuts[k][1]
		var mid := (p0 + p1) * 0.5
		if k >= asil:
			if _deniz_yakin(mid):
				var he := _wall_top(mid, side, h)
				load(DENIZ_YOL).uzak_parca(_deniz_ag_al(mid), p0, p1, 3.0, he, -3.0, side)
				var sn: Vector3 = a + dir * float(ekler[k - asil][2])
				load(DENIZ_YOL).uzak_kule(_deniz_ag_al(mid), sn + side * 1.0, 8.0, he + 4.5, -3.0, deg_to_rad(yaw))
				_ek_kule.append(sn.z)
				_duvar_katisi(kati, mid, side, deg_to_rad(yaw), p0.distance_to(p1), he)
				_kule_katisi(kati, sn + side * 1.0, deg_to_rad(yaw), he + 4.5)
			continue
		if not _free(mid.x, mid.z, 6.0) or not _free(p0.x, p0.z, 2.0) or not _free(p1.x, p1.z, 2.0):
			continue
		var seg := p0.distance_to(p1) + 0.4
		# Sur kıyıdan, şehrin kenarının üstüne yükselir (şehir zemini kıyının 10 m içinde 10–20 m yüksekte: eskiden 9 m'lik
		# sur yamacın içinde kalıyor, Galata'dan kıyı çıplak yeşil bir yamaç görünüyordu)
		var hh := _wall_top(mid, side, h)
		if _deniz_yakin(mid):
			# TAŞIMA 11: deniz suru kaleminin uzak katmanı (kutu gövde, saçılmış kutu diş,
			# kırmızı şerit yok). Savunanlar eskisi gibi; gövdesi _sur_katisi (her bölümde: ağ no_walk olduğu için surun içinden
			# yürünüyordu; uçuş kutusu yalnız 7 ve 11'de okunuyordu).
			var u0 := p0 - dir * 0.2
			var u1 := p1 + dir * 0.2
			load(DENIZ_YOL).uzak_parca(_deniz_ag_al(mid), u0, u1, 3.0, hh, -3.0, side)
			_duvar_katisi(kati, mid, side, deg_to_rad(yaw), seg, hh)
			flight_boxes.append([Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), mid + Vector3(0, (hh - 3.0) * 0.5, 0)), Vector3(3.0, hh + 3.0, seg)])
			var face0 := atan2(side.x, side.z)
			var nm0 := int(seg / 4.5)
			for m in nm0:
				if rng.randf() < 0.75:
					var mp0 := p0.lerp(p1, (m + rng.randf_range(0.2, 0.8)) / nm0) + Vector3(0, hh, 0) - side * 0.4
					_wall_men.append(Transform3D(Basis(Vector3.UP, face0 + rng.randf_range(-0.3, 0.3)), mp0))
			if k % 2 == 0:
				nd.glow(Vector3(0.35, 0.5, 0.35), mid + Vector3(0, hh + 1.3, 0) + side * 0.9, Color("ffb040"))
				_ates.append(mid + Vector3(0, hh + 1.3, 0) + side * 0.9)
			continue
		d.box(Vector3(3.0, hh + 3.0, seg), mid + Vector3(0, (hh - 3.0) * 0.5, 0), STONE.darkened(0.1 + 0.04 * (k % 3)), Vector3(0, yaw, 0))
		# Tuğla hatıllar (dış yüzde iki kırmızı bant)
		for bh: float in [hh * 0.45, hh * 0.75]:
			d.box(Vector3(0.2, 0.7, seg), mid + Vector3(0, bh, 0) + side * 1.52, Color("9a4e36"), Vector3(0, yaw, 0))
		flight_boxes.append([Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), mid + Vector3(0, (hh - 3.0) * 0.5, 0)), Vector3(3.0, hh + 3.0, seg)])
		# Savunanlar (dışa, suya bakar) ve gece nöbet ateşleri
		var face := atan2(side.x, side.z)
		var nm := int(seg / 4.5)
		for m in nm:
			if rng.randf() < 0.75:
				var mp := p0.lerp(p1, (m + rng.randf_range(0.2, 0.8)) / nm) + Vector3(0, hh, 0) - side * 0.4
				_wall_men.append(Transform3D(Basis(Vector3.UP, face + rng.randf_range(-0.3, 0.3)), mp))
		if k % 2 == 0:
			nd.glow(Vector3(0.35, 0.5, 0.35), mid + Vector3(0, hh + 1.3, 0) + side * 0.9, Color("ffb040"))
		for m in int(seg / 3.5):
			merl.append(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_scale(Vector3(1.2, 1.0, 1.0)), p0.lerp(p1, (m + 0.5) / int(seg / 3.5)) + Vector3(0, hh + 1.5, 0) + side * 1.2))
	for t: float in sur_kuleleri(len, tower_step, kt):
		var p := a + dir * t
		var th := _wall_top(p, side, h) + rng.randf_range(3.0, 6.0)
		if not _free(p.x, p.z, 6.0):
			continue
		if _deniz_yakin(p):
			load(DENIZ_YOL).uzak_kule(_deniz_ag_al(p), p + side * 1.0, 8.0, th, -3.0, deg_to_rad(yaw))
			_kule_katisi(kati, p + side * 1.0, deg_to_rad(yaw), th)
			if rng.randf() < 0.5:
				nd.glow(Vector3(0.4, 0.6, 0.4), p + Vector3(0, th + 1.5, 0), Color("ffb040"))
				_ates.append(p + Vector3(0, th + 1.5, 0))
			continue
		d.box(Vector3(8.0, th + 3.0, 8.0), p + Vector3(0, (th - 3.0) * 0.5, 0) + side * 1.0, STONE.darkened(0.18), Vector3(0, yaw, 0))
		for q in 4:
			d.box(Vector3(1.4, 1.3, 1.4), p + side * 1.0 + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3((q % 2 - 0.5) * 6.6, th + 1.0, (q / 2 - 0.5) * 6.6), STONE.darkened(0.14), Vector3(0, yaw, 0))
		d.box(Vector3(8.4, 0.5, 8.4), p + Vector3(0, th + 0.2, 0) + side * 1.0, Color("9a5040"), Vector3(0, yaw, 0))
		if rng.randf() < 0.5:
			nd.glow(Vector3(0.4, 0.6, 0.4), p + Vector3(0, th + 1.0, 0), Color("ffb040"))
	_deniz_kur("DenizSurUzak_%d" % int(absf(a.x) + absf(a.z)))
	_kati_kur("SurKati_%d" % int(absf(a.x) + absf(a.z)), kati)


## Yakın katmanın duvar parçası: gövde ve deniz yanındaki korkuluk
static func _duvar_katisi(kati: Array, mid: Vector3, side: Vector3, yaw: float, seg: float, hh: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	kati.append([Transform3D(b, mid + Vector3(0, (hh - 3.0) * 0.5, 0)), Vector3(3.0, hh + 3.0, seg)])
	kati.append([Transform3D(b, mid + side * 1.25 + Vector3(0, hh + 0.7, 0)), Vector3(0.5, 1.8, seg)])
	kati.append([Transform3D(b, mid + side * 1.4 + Vector3(0, -1.15, 0)), Vector3(0.9, 3.7, seg)])      # 0,35 m taşan kaide (uzak_parca, −3 … 0,7): dibinden yüzen içine giriyordu


static func _kule_katisi(kati: Array, p: Vector3, yaw: float, th: float) -> void:
	kati.append([Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, (th + 1.1 - 3.0) * 0.5, 0)), Vector3(8.2, th + 1.1 + 3.0, 8.2)])
	kati.append([Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, -1.15, 0)), Vector3(8.6, 3.7, 8.6)])      # kaidesi


## Çarpışma kutuları (HornWorld yereli) tek gövdede. Görünen ağ no_walk olan her şey için (WorldWalk onları atlar)
func _kati_kur(ad: String, kutular: Array, yuzler := PackedVector3Array()) -> void:
	if kutular.is_empty() and yuzler.is_empty():
		return
	var body := StaticBody3D.new()
	body.name = ad
	body.set_meta("wall", true)          # görünmez değil: ağı ayrı çiziliyor (Unclip, hud)
	body.set_meta("ground", true)
	for k: Array in kutular:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = k[1]
		cs.shape = bs
		cs.transform = k[0]
		body.add_child(cs)
	if not yuzler.is_empty():
		var cp := ConcavePolygonShape3D.new()
		cp.backface_collision = true
		cp.set_faces(yuzler)
		var cy := CollisionShape3D.new()
		cy.shape = cp
		body.add_child(cy)
	add_child(body)


## Kıyı surunun kapısı (12 m'lik dilim): iki ayak, 5,2 m enli geçit, yuvarlak kemer (tuğla ve taş sıralı), üstte silme,
## korkuluk ve dişler; geçidin iki yanına yaslı açık duran demir kuşaklı iki kanat, eşikten geçen taş döşeme, iki nöbetçi.
## Kemerin tepesi geçidin en yüksek zemininden 5,1 m yukarıda, sur kemerin en az 2,2 m üstünde (eskiden kemer sur boyunun
## sabit oranıydı: beş kapıda zeminin altında kalıyordu). g: kapının ortası; hh: yandaki surun tepesi
## kapali: kuşatmada denize bakan kapı (Marmara) kapalıdır; yalnız sağ kanattaki küçük kapı aralık (kapi_kanat.gd)
func _kapi_kur(g: Vector3, dir: Vector3, side: Vector3, hh: float, kati: Array, nd: Dressing, kapali := false) -> void:
	var zl := INF
	var zh := -INF
	for i in 5:
		for j in 5:
			var q := g + dir * lerpf(-KAPI_HW, KAPI_HW, i / 4.0) + side * lerpf(-1.7, 1.7, j / 4.0)
			var y := kiyi_surf(q.x, q.z)
			zl = minf(zl, y)
			zh = maxf(zh, y)
	const T := 1.7
	var R := KAPI_HW
	var W := KAPI_YAN
	var uz := zh + 2.5                          # üzengi
	var tepe := maxf(hh, uz + R + 2.2)
	var dip := minf(zl - 3.0, -3.0)
	var P := func(u: float, y: float, w: float) -> Vector3: return Vector3(g.x, 0, g.z) + dir * u + side * w + Vector3(0, y, 0)
	var ag = load("res://scripts/world/ist/sur_kule.gd").Ag.new()
	for s: float in [-1.0, 1.0]:
		var n := side * s
		# ayaklar, geçidin yan yüzleri, dilimin uçları
		for e: float in [-1.0, 1.0]:
			ag.quad(P.call(e * R, dip, s * T), P.call(e * W, dip, s * T), P.call(e * W, tepe, s * T), P.call(e * R, tepe, s * T), n)
			if s > 0.0:
				ag.quad(P.call(e * R, dip, -T), P.call(e * R, dip, T), P.call(e * R, uz, T), P.call(e * R, uz, -T), dir * -e, Color(0.86, 0.84, 0.8))
				ag.quad(P.call(e * W, dip, -T), P.call(e * W, dip, T), P.call(e * W, tepe, T), P.call(e * W, tepe, -T), dir * e)
		# kemerin üstü, kemer karnı ve taş/tuğla sıralı kemer halkası
		for i in 10:
			var a0 := PI * i / 10.0
			var a1 := PI * (i + 1) / 10.0
			var u0 := R * cos(a0)
			var u1 := R * cos(a1)
			var y0 := uz + R * sin(a0)
			var y1 := uz + R * sin(a1)
			ag.quad(P.call(u0, y0, s * T), P.call(u1, y1, s * T), P.call(u1, tepe, s * T), P.call(u0, tepe, s * T), n)
			if s > 0.0:
				ag.quad(P.call(u0, y0, -T), P.call(u0, y0, T), P.call(u1, y1, T), P.call(u1, y1, -T), (dir * -cos((a0 + a1) * 0.5) + Vector3(0, -sin((a0 + a1) * 0.5), 0)).normalized(), Color(0.8, 0.78, 0.74))
		var nk := 17
		for i in nk:
			var a0 := PI * (i + 0.04) / nk
			var a1 := PI * (i + 0.96) / nk
			var col := Color(0.74, 0.46, 0.36) if i % 2 == 1 else Color(1.0, 0.98, 0.94)
			var c0: Vector3 = P.call(R * cos(a0), uz + R * sin(a0), s * (T + 0.09))
			var c1: Vector3 = P.call(R * cos(a1), uz + R * sin(a1), s * (T + 0.09))
			var c2: Vector3 = P.call((R + 0.6) * cos(a1), uz + (R + 0.6) * sin(a1), s * (T + 0.09))
			var c3: Vector3 = P.call((R + 0.6) * cos(a0), uz + (R + 0.6) * sin(a0), s * (T + 0.09))
			var ic := n * -0.12
			ag.quad(c0, c1, c2, c3, n, col)
			ag.quad(c2, c3, c3 + ic, c2 + ic, (c2 + c3) * 0.5 - P.call(0.0, uz, s * (T + 0.09)), col)
			ag.quad(c0, c1, c1 + ic, c0 + ic, P.call(0.0, uz, s * (T + 0.09)) - (c0 + c1) * 0.5, col)
		# üzengi taşları ve silme
		for e: float in [-1.0, 1.0]:
			ag.kutu(P.call(e * (R + 0.28), uz - 0.3, s * T), dir, n, 0.75, 0.3, 0.14, Color(1.0, 0.98, 0.94), true)
		ag.kutu(P.call(0.0, uz + R + 1.05, s * T), dir, n, W * 2.0, 0.28, 0.16, Color(1.0, 0.98, 0.94), true)
	# üst yüz, korkuluk ve dişler (deniz yanında)
	ag.quad(P.call(-W, tepe, -T), P.call(W, tepe, -T), P.call(W, tepe, T), P.call(-W, tepe, T), Vector3.UP)
	ag.kutu(P.call(0.0, tepe, T - 0.5), dir, side, W * 2.0, 1.0, 0.5)
	for i in 5:
		ag.kutu(P.call(-W + 1.2 + i * 2.4, tepe + 1.0, T - 0.5), dir, side, 1.2, 0.66, 0.5)
	# eşikten geçen taş döşeme: zeminin üstüne yatar
	for i in 3:
		for j in 6:
			var u0 := lerpf(-R, R, i / 3.0)
			var u1 := lerpf(-R, R, (i + 1) / 3.0)
			var w0 := lerpf(-T - 0.8, T + 0.8, j / 6.0)
			var w1 := lerpf(-T - 0.8, T + 0.8, (j + 1) / 6.0)
			var q: Array = []
			for k: Vector2 in [Vector2(u0, w0), Vector2(u1, w0), Vector2(u1, w1), Vector2(u0, w1)]:
				var v: Vector3 = P.call(k.x, 0.0, k.y)
				q.append(Vector3(v.x, kiyi_surf(v.x, v.z) + 0.07, v.z))
			ag.quad(q[0], q[1], q[2], q[3], Vector3.UP, Color(0.72, 0.7, 0.66) if (i + j) % 2 == 0 else Color(0.8, 0.77, 0.72))
	if kapali:      # kemerin içi (üzenginin üstü) taş alınlık: kapalı kanatlar düz bir lentoya dayanır
		for s: float in [-1.0, 1.0]:
			for i in 10:
				var a0 := PI * i / 10.0
				var a1 := PI * (i + 1) / 10.0
				ag.quad(P.call(R * cos(a0), uz - 0.3, s * 0.3), P.call(R * cos(a1), uz - 0.3, s * 0.3), P.call(R * cos(a1), uz + R * sin(a1), s * 0.3), P.call(R * cos(a0), uz + R * sin(a0), s * 0.3), side * s, Color(0.9, 0.87, 0.82))
		ag.quad(P.call(-R, uz - 0.3, -0.3), P.call(R, uz - 0.3, -0.3), P.call(R, uz - 0.3, 0.3), P.call(-R, uz - 0.3, 0.3), Vector3.DOWN, Color(0.7, 0.67, 0.62))
	var mi: MeshInstance3D = ag.mesh_ekle(self, load("res://scripts/world/ist/sur_doku.gd").mat(1, Color("c9b89a"), false), "SurKapisi")
	if mi:
		mi.set_meta("no_walk", true)
	if kapali:
		var ey := kiyi_surf(g.x, g.z)
		for e: float in [-0.5, 0.5]:      # eşik: geçidin en yüksek yeri (kanadın dibi toprağa girmesin)
			var qe: Vector3 = P.call(e * R, 0.0, 0.0)
			ey = maxf(ey, kiyi_surf(qe.x, qe.z))
		load("res://scripts/world/ist/kapi_kanat.gd").kur(self, P.call(0.0, ey + 0.08, 0.0), atan2(-side.x, -side.z), R * 2.0, uz - 0.3 - ey - 0.08, true, 0, g.x)
	# Kanatlar: geçidin yanlarına yaslı açık durur (dikey kalaslar, demir kuşaklar, halka)
	var ka := DON.Gemi.Ag.new()
	var en := 2.35
	for e: float in [-1.0, 1.0]:
		# nöbetçi: kapının şehir yanında, kanadın dışında
		var np: Vector3 = P.call(e * (R + 1.3), 0.0, -T - 0.9)
		_wall_men.append(Transform3D(Basis(Vector3.UP, atan2(-side.x, -side.z)), Vector3(np.x, kiyi_surf(np.x, np.z), np.z)))
		if kapali:
			continue
		var men: Vector3 = P.call(e * (R - 0.12), 0.0, 1.0)
		var kx := (-side).lerp(dir * -e, 0.16).normalized()        # menteşeden uca
		var kz := kx.cross(Vector3.UP).normalized()
		var bas := Basis(kx, Vector3.UP, kz)
		var ya := INF
		for i in 4:
			var q := men + kx * en * i / 3.0
			ya = minf(ya, kiyi_surf(q.x, q.z))
		ya += 0.06
		var yb := uz - 0.05
		for i in 5:
			DON.kutu(ka, Transform3D(bas, Vector3(men.x, (ya + yb) * 0.5, men.z) + kx * (en * (i + 0.5) / 5.0)), Vector3(en / 5.0 - 0.02, yb - ya, 0.09),
				Color(Color("6b4a2e").darkened(0.12 * ((i * 3) % 4) / 3.0), 0.0), 0.015)
		for f: float in [0.14, 0.5, 0.86]:
			DON.kutu(ka, Transform3D(bas, Vector3(men.x, lerpf(ya, yb, f), men.z) + kx * en * 0.5), Vector3(en - 0.06, 0.13, 0.13), Color(Color("2b2826"), 0.0), 0.02)
		kati.append([Transform3D(bas, Vector3(men.x, (ya + yb) * 0.5, men.z) + kx * en * 0.5), Vector3(en, yb - ya, 0.14)])
	var km: MeshInstance3D = null if kapali else DON.Gemi._koy(self, ka, DON.kiyi_mat(), "KapiKanadi")
	if km:
		km.set_meta("no_walk", true)
	nd.glow(Vector3(0.3, 0.45, 0.3), P.call(R + 0.9, uz + 0.2, -T - 0.25), Color("ffb040"))
	# Katı: ayaklar ve kemerin üstü
	var yb2 := Basis(Vector3.UP, atan2(dir.x, dir.z))
	for e: float in [-1.0, 1.0]:
		kati.append([Transform3D(yb2, P.call(e * (R + W) * 0.5, (dip + tepe) * 0.5, 0.0)), Vector3(T * 2.0, tepe - dip, W - R)])
	var ka0 := uz + R * 0.82
	kati.append([Transform3D(yb2, P.call(0.0, (ka0 + tepe) * 0.5, 0.0)), Vector3(T * 2.0, tepe - ka0, R * 2.0)])
	kati.append([Transform3D(yb2, P.call(0.0, tepe + 0.8, T - 0.25)), Vector3(0.5, 1.6, W * 2.0)])


## Surun bölüm sınırındaki ekleri: [[t0, t1, sınır t'si]…] (a'dan uzaklık). Sınır: koşunun keep'e girdiği ya da çıktığı yer;
## ek, sınırdan kurulan ilk parçaya kadardır.
var _ek_kule: Array = []      # sınır kulelerinin z'si: yan kapı bunların dibinde açılmaz
func _sur_ekleri(a: Vector3, dir: Vector3, len: float, cuts: Array) -> Array:
	var out: Array = []
	if keep.is_empty():
		return out
	var kurulan: Array = []
	for c: Array in cuts:
		var p0: Vector3 = c[0]
		var p1: Vector3 = c[1]
		var mid := (p0 + p1) * 0.5
		if _free(mid.x, mid.z, 6.0) and _free(p0.x, p0.z, 2.0) and _free(p1.x, p1.z, 2.0):
			kurulan.append(Vector2(a.distance_to(p0), a.distance_to(p1)))
	var onceki := _free(a.x, a.z, 0.0)
	for i in range(1, int(len) + 1):
		var q := a + dir * float(i)
		var simdi := _free(q.x, q.z, 0.0)
		if simdi != onceki:
			var lo := float(i) - 1.0
			var hi := float(i)
			for _j in 7:
				var o := (lo + hi) * 0.5
				var w := a + dir * o
				if _free(w.x, w.z, 0.0) == onceki:
					lo = o
				else:
					hi = o
			var en := INF
			for u: Vector2 in kurulan:
				var ara := u.x - hi if simdi else hi - u.y
				if ara > -0.01:
					en = minf(en, ara)
			if en > 0.3 and en < 16.0:
				out.append([hi, hi + en, hi] if simdi else [hi - en, hi, hi])
		onceki = simdi
	return out


## TAŞIMA 11: kıyı suru deniz suru kaleminin uzak katmanıyla (deniz_set.uzak_parca, uzak_kule; sur_doku tur 1). Eskiden yalnız
## bölümün 250 m yakını böyleydi; ötesi düz kutulardı ve dişleri surun 1 m üstünde havada duruyordu. Oyuncu artık her yere
## yürüdüğü için bütün kıyı böyle. `--eskisur` (ya da `--eskisur=<bölüm>`) eskisini kurar.
const DENIZ_YOL := "res://scripts/world/ist/deniz_set.gd"
var _deniz_ag = null
var _deniz_eski := -1
## TUR 15: koşunun ağı 240 m'lik parçalara bölünür (eski kutuların Dressing parça boyu): kadraj
## dışı ve görünürlük mesafesinin (DENIZ_GORUNUR) ötesi çizilmez. Anahtar: parça hücresi (Vector2i) → Ag
const DENIZ_PARCA := 240.0
const DENIZ_GORUNUR := 2600.0      # sur 1200 m'de göz önünde yok oluyordu
var _deniz_parca := {}


## `--eskisur` (ya da `--eskisur=<bölüm>`) istendi mi (sahnenin bölüm adıyla; bir kez bakılır)
func _deniz_eski_mi() -> bool:
	if _deniz_eski < 0:
		var bolum := ""
		var sc := get_tree().current_scene if is_inside_tree() else null
		if sc != null:
			bolum = sc.scene_file_path.get_file().get_basename().trim_prefix("chapter")
		_deniz_eski = 1 if SurSet.eski_istendi(bolum) else 0
	return _deniz_eski == 1


## Surlar yeni kalemde mi (eski istenmedi)
func _deniz_bolge() -> bool:
	return not _deniz_eski_mi()


func _deniz_yakin(_p: Vector3) -> bool:
	if _deniz_eski_mi():
		return false
	if _deniz_ag == null:
		_deniz_ag = load("res://scripts/world/ist/sur_kule.gd").Ag.new()
	return true


## Uzak katmanın ağı: p'nin parça ağı
func _deniz_ag_al(p: Vector3):
	if not _deniz_bolge():
		return _deniz_ag
	var key := Vector2i(floori(p.x / DENIZ_PARCA), floori(p.z / DENIZ_PARCA))
	if not _deniz_parca.has(key):
		_deniz_parca[key] = load("res://scripts/world/ist/sur_kule.gd").Ag.new()
	return _deniz_parca[key]


func _deniz_kur(ad: String) -> void:
	if not _deniz_parca.is_empty():
		var mat: Material = load("res://scripts/world/ist/sur_doku.gd").mat(1, Color("c9b89a"), false)
		var top := 0
		for key: Vector2i in _deniz_parca:
			var ag = _deniz_parca[key]
			var pm: MeshInstance3D = ag.mesh_ekle(self, mat, "%s_%d_%d" % [ad, key.x, key.y])
			if pm:
				pm.set_meta("no_walk", true)
				pm.visibility_range_end = DENIZ_GORUNUR
			top += int(ag.n)
		print("DENIZSET hornworld %s bolge=%s ucgen=%d parca=%d" % [ad, region_name, top, _deniz_parca.size()])
		_deniz_parca = {}
		_deniz_ag = null
		return
	if _deniz_ag == null:
		return
	var mi: MeshInstance3D = _deniz_ag.mesh_ekle(self, load("res://scripts/world/ist/sur_doku.gd").mat(1, Color("c9b89a"), false), ad)
	if mi:
		mi.set_meta("no_walk", true)
		mi.visibility_range_end = DENIZ_GORUNUR
	print("DENIZSET hornworld %s bolge=%s ucgen=%d" % [ad, region_name, _deniz_ag.n])
	_deniz_ag = null


## Kıyı surunun tepesi: iki yandaki görünen zeminin 5 m üstü (en az h); bölümün kendi sur parçasının yanında (keep) eski
## yüksekliğe iner (bölümün suruyla birleşsin)
func _wall_top(p: Vector3, side: Vector3, h: float) -> float:
	var gy := maxf(World1453.surface_h(p.x + side.x * 12.0, p.z + side.z * 12.0), World1453.surface_h(p.x - side.x * 12.0, p.z - side.z * 12.0))
	var top := maxf(h, gy + 5.0)
	if not _my_y.is_empty():
		top = maxf(top, _yamac_y(p.x + side.x * 2.0, p.z + side.z * 2.0) + 7.0)
	var kd := INF
	for r: Rect2 in keep:
		var dx := maxf(maxf(r.position.x - p.x, 0.0), p.x - r.end.x)
		var dz := maxf(maxf(r.position.y - p.z, 0.0), p.z - r.end.y)
		kd = minf(kd, Vector2(dx, dz).length())
	# Kenara inerken yamacın altında kalmasın (38o: sur 10 m'ye iniyor, zemin 14 m'deydi; sur gömülüyor, şehir açık kalıyordu)
	var yer := maxf(World1453.surface_h(p.x + side.x * 2.0, p.z + side.z * 2.0), World1453.surface_h(p.x - side.x * 2.0, p.z - side.z * 2.0))
	return maxf(lerpf(h, top, smoothstep(10.0, 70.0, kd)), yer + 4.5)


func _horn_walls() -> void:
	var d := Dressing.new(351)
	d.chunk = 240.0
	var nd := Dressing.new(352)
	nd.chunk = 240.0
	var merl: Array = []
	var a := Vector3(World1453.HORN_S_X, 0.0, World1453.HORN_IN_Z)
	var e: Vector3 = World1453.LANDMARKS["eugenius"]
	var b := Vector3(World1453.HORN_S_X, 0.0, World1453.SHORE_END_Z)
	_wall_run(a, b, 10.0, 44.0, d, merl, nd, halic_kapilari())
	# Eugenius kulesi (zincirin şehir ucu) ve burna dönen sur
	if _free(e.x, e.z, 8.0) and _deniz_bolge():
		# TUR 15: yuvarlak kule deniz suru kaleminin uzak katmanıyla (eski silindirin ölçüsü: r 7, tepe 21)
		_deniz_ag = load("res://scripts/world/ist/sur_kule.gd").Ag.new()
		load(DENIZ_YOL).uzak_yuvarlak_kule(_deniz_ag, Vector3(e.x, 0.0, e.z), 7.0, 21.0, -3.0)
		_deniz_kur("DenizKuleEugenius")
		var ek: Array = []
		for k in 4:      # yuvarlak gövde: dönük dört kutu
			ek.append([Transform3D(Basis(Vector3.UP, PI * k / 8.0), Vector3(e.x, 9.6, e.z)), Vector3(12.9, 25.2, 5.4)])
			ek.append([Transform3D(Basis(Vector3.UP, PI * k / 8.0 + PI * 0.5), Vector3(e.x, 9.6, e.z)), Vector3(12.9, 25.2, 5.4)])
		_kati_kur("SurKati_Eugenius", ek)
	elif _free(e.x, e.z, 8.0):
		d.cyl(7.0, 22.0, Vector3(e.x, 10.0, e.z), STONE.darkened(0.2), Vector3.ZERO, 14)
		d.cyl(7.4, 0.6, Vector3(e.x, 21.3, e.z), Color("9a5040"), Vector3.ZERO, 14)
	_wall_run(b, World1453.TIP, 9.0, 60.0, d, merl, nd)
	d.build(self)
	_night.append(nd.build(self))
	Scenery.scatter(self, Scenery._boxm(Vector3.ONE), merl, [], Props.mat(STONE.darkened(0.2), 0.0, false, "ashlar"))


## Haliç kıyısı (surun dışı): su çizgisinde alçak taş rıhtım ve rıhtım yolu (bağlama babaları, fıçı, sandık, balya, ağ, balıkçı
## barakaları, çekili kayıklar, suya inen basamaklar), üstünde toprak ve kaya yamaç (çalı, servi, incir, bostan sekileri,
## surdaki kapılara tırmanan patikalar ve taş merdivenler; Landmarks1453.shore_mesh); aralıklarla ahşap iskeleler, üstlerinde
## fıçı, sandık, çuval, ağ; iskelelere bağlı kayıklar ve balıkçı tekneleri. Uzakta çizilmez (900 m): kara surları ve ordugâh
## bölgelerine yük olmaz.
const KIYI_BATI := -200.0        # rıhtımın batı ucu (z)

func _horn_shore() -> void:
	# Kıyı kaplaması ve süsleri zeminin üstünde görünüş (no_walk): yürünen yüzey arazinin kendisi. Bölümlerin kendi kayıklarına
	# binilen sayfalar (Haliç kıyısı: 38o, 18, 18b, 31o, zincir) bölgenin 500 m'si içinde su kenarına iskele, eşya, baraka ve
	# kayık konmaz (kayıktaki adam iskeleye basıyordu: VISAUDIT float)
	var d := Dressing.new(353)
	d.chunk = 240.0
	var ro := World1453.region(region_name).origin if World1453.REGIONS.has(region_name) else Vector3(INF, 0, INF)
	var boating := region_name in ["horn_wall_o", "horn_bridge", "eyup", "horn_chain", "petrion"]
	var boats := {"row": [], "fisher": []}
	var bitki := {"cali": [], "servi": [], "cinar": [], "kaya": []}
	boats.merge(bitki)      # diziler ortak: shore_mesh doldurur
	var vis := kiyi_surf
	var sfree := func(x: float, z: float) -> bool:
		return _free(x, z, 12.0)
	var qfree := func(x: float, z: float) -> bool:
		return _free(x, z, 12.0) and not (boating and Vector2(-750.0 - ro.x, z - ro.z).length() < 500.0)
	# Kıyı suru: kule ve kapı açıklıklarının z'si (yan kapılar ve eşya bunlardan uzak durur; _wall_run ile aynı bölme)
	var avoid: Array = []
	var gates: Array = []
	var kt: Array = []
	for g: Vector3 in halic_kapilari():
		gates.append(g.z)
		kt.append(World1453.HORN_IN_Z - g.z)
		avoid.append_array([g.z - 14.0, g.z, g.z + 14.0])
	kt.sort()
	for wt: float in sur_kuleleri(absf(World1453.SHORE_END_Z - World1453.HORN_IN_Z), 44.0, kt):
		avoid.append(World1453.HORN_IN_Z - wt)
	# İskele konumları (Venedik, Amalfi, Ceneviz iskelelerinin ve kapıların yanı hariç)
	var piers: Array = []
	var pz := -380.0
	while pz > World1453.SHORE_END_Z + 30.0:
		var near := false
		for q: float in [-900.0, -1180.0, -1450.0]:
			near = near or absf(pz - q) < 45.0
		if boating and Vector2(-750.0 - ro.x, pz - ro.z).length() < 500.0:
			near = true
		if not near and _free(-750.0, pz, 30.0):
			piers.append(pz)
		pz -= 115.0
	avoid.append_array(piers)
	avoid.append_array(_ek_kule)
	# Rıhtım ve yamaç: 15 m'lik dilimler, 240 m'lik parça başına tek ağ
	var z_top := -320.0
	var nseg := int((z_top - (World1453.SHORE_END_Z + 20.0)) / Landmarks1453.SH_STEP)
	var by_chunk := {}
	for j in nseg:
		var qk := int(floorf((z_top - Landmarks1453.SH_STEP * (j + 0.5)) / 240.0))
		if not by_chunk.has(qk):
			by_chunk[qk] = []
		(by_chunk[qk] as Array).append(j)
	var cache := {}
	var parcalar: Array = []          # [segmentler, z_top, önbellek]
	for qk: int in by_chunk:
		parcalar.append([by_chunk[qk], z_top, cache])
	# Batıdaki kapının (z −260) önü: z_top değişmesin diye (segment tohumları) ayrı parça
	parcalar.append([range(int((KIYI_BATI - z_top) / Landmarks1453.SH_STEP)), KIYI_BATI, {}])
	for pr: Array in parcalar:
		# Yürünen yüzler ve barakalar katı: kaplama arazinin 0,6 m üstünde, rıhtım 2,4 m'ye kadar; hepsi no_walk ağda
		boats["yuz"] = []
		boats["kutu"] = []
		var qm := MeshInstance3D.new()
		qm.name = "QuayStone"
		qm.mesh = Landmarks1453.shore_mesh(pr[0], pr[1], World1453.SEA_Y, vis, sfree, qfree, avoid, piers, gates, pr[2], boats)
		qm.material_override = DON.kiyi_mat()          # taş örgüsü, ot ve toprak; dış çizgisiz (ince üst yüzlerde ters yüz kabuğu leke yapar)
		qm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		qm.visibility_range_end = 900.0
		qm.set_meta("no_walk", true)
		add_child(qm)
		_kati_kur("KiyiKati", boats["kutu"], PackedVector3Array(boats["yuz"]))
	# İskeleler: rıhtımın önünden suya uzanır
	var pi := 0
	var dk: Array = []
	for pz2: float in piers:
		var xw := Landmarks1453.shore_xw(pz2, World1453.SEA_Y, vis)
		if is_inf(xw) or xw < -758.0:
			continue
		var y := World1453.SEA_Y + 1.1
		d.box(Vector3(34.0, 0.4, 3.7), Vector3(xw - 15.0, y - 0.025, pz2), Color("4f3823"))
		_doseme(dk, Vector3(xw - 15.0, y + 0.2, pz2), 34.0, 4.12, int(pz2))      # enine kalaslar (düz levhaydı)
		for j in 6:
			for sz: float in [-1.0, 1.0]:
				d.cyl(0.22, 4.0, Vector3(xw - 1.0 - j * 5.8, y - 1.6, pz2 + sz * 1.8), Color("4a3422"), Vector3.ZERO, 5)
		d.at(Vector3(xw - 9.0, y + 0.22, pz2 + 0.8))
		match pi % 4:
			0:
				d.barrels(Vector3.ZERO)
			1:
				d.crates(Vector3.ZERO)
			2:
				d.sacks(Vector3.ZERO)
			_:
				d.net(Vector3.ZERO)
		d.at(Vector3(xw - 24.0, y + 0.22, pz2 - 0.9))
		d.fish_basket(Vector3.ZERO)
		d.at(Vector3.ZERO)
		boats["row" if pi % 2 == 0 else "fisher"].append(Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.1 * (pi % 3)), Vector3(xw - 20.0, World1453.SEA_Y, pz2 + 4.6)))
		if pi % 3 == 0:
			boats["row"].append(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(xw - 26.0, World1453.SEA_Y, pz2 - 4.4)))
		pi += 1
	var root := d.build(self)
	for mi in root.find_children("*", "MeshInstance3D", false, false):
		(mi as MeshInstance3D).visibility_range_end = 900.0
	if not dk.is_empty():
		var km := DON.Mutfak.kalaslar(self, dk)
		km.name = "IskeleKalas"
		km.visibility_range_end = 900.0
		km.set_meta("no_walk", true)
	if boating:
		var ilk := (boats["row"] as Array).size()
		var ilk2 := (boats["fisher"] as Array).size()
		_rihtim_canli(vis, sfree, qfree, z_top, cache, boats)
		# Rıhtımın dibindeki ve üstüne çekili kayıklar (oyuncunun yanına gelebildikleri) katı
		var yk: Array = []
		for t: Transform3D in (boats["row"] as Array).slice(ilk) + (boats["fisher"] as Array).slice(ilk2):
			yk.append(t * KAYIK_DUZ)
		if not yk.is_empty():
			DON.gemi_katisi(self, yk, "kayik")
	var yamac := {"cali": [], "servi": [], "cinar": [], "defne": [], "incir": []}
	_ciplak_yamac(vis, yamac)
	if region_name == "slipway":
		_karsi_yamac(vis, yamac, z_top, cache, avoid)
	DON.bitkiler(self, bitki)
	if not (bitki["kaya"] as Array).is_empty():
		var kr := RandomNumberGenerator.new()
		kr.seed = 6151
		preload("res://scripts/level/moloz.gd").serp(self, bitki["kaya"], kr, "SetKayasi")
		for c in get_children():
			if c is MultiMeshInstance3D and String(c.name).begins_with("SetKayasi"):
				(c as MultiMeshInstance3D).visibility_range_end = 700.0
				var km := (c as MultiMeshInstance3D).multimesh
				for i in km.instance_count:
					km.set_instance_color(i, km.get_instance_color(i) * Color(0.72, 0.68, 0.58))
	_gece_yapragi()
	DON.bitkiler(self, yamac, 900.0, [Color(1.26, 1.24, 1.05), Color(1.12, 1.2, 0.98), Color(1.3, 1.18, 0.88), Color(1.0, 1.1, 1.0), Color(1.2, 1.26, 1.1)])
	for kind: String in ["row", "fisher"]:
		if not (boats[kind] as Array).is_empty():
			DON.gemi_kume(self, boats[kind], "kayik", KAYIK_DUZ, Landmarks1453.ship_mesh(kind), Landmarks1453.ship_material(), 160.0, 900.0, 160.0, "MooredBoats", keep)


const DUMAN_SH := """
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;
varying float yuk;
varying float gen;
varying float toh;
float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float gur(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	toh = fract(o.x * 0.371 + o.z * 0.713);
	vec3 k = INV_VIEW_MATRIX[3].xyz - o;
	k = normalize(vec3(k.x, 0.0, k.z) + vec3(1e-4, 0.0, 0.0));
	vec3 sag = cross(vec3(0.0, 1.0, 0.0), k);
	yuk = 1.0 - UV.y;
	gen = mix(0.3, 2.3, yuk);
	vec3 p = o + sag * (UV.x - 0.5) * 2.0 * gen + vec3(0.0, yuk * (8.0 + 5.0 * toh), 0.0);
	p += vec3(0.55, 0.0, 0.83) * yuk * yuk * (4.0 + 3.0 * toh);          // rüzgâr eğer
	p += sag * sin(TIME * 0.6 + yuk * 5.0 + toh * 40.0) * 0.45 * yuk;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
void fragment() {
	vec2 q = vec2((UV.x - 0.5) * gen, yuk * 7.0 - TIME * 0.42 + toh * 30.0);
	float n = gur(q * 1.1) * 0.55 + gur(q * 2.6 + 9.0) * 0.3 + gur(q * 5.8) * 0.15;
	float kenar = 1.0 - smoothstep(0.35, 1.0, abs(UV.x - 0.5) * 2.0 + (n - 0.5) * 0.9);
	ALBEDO = vec3(0.74, 0.73, 0.72);
	ROUGHNESS = 1.0;
	ALPHA = clamp(kenar * smoothstep(0.24, 0.62, n) * pow(1.0 - yuk, 1.25) * smoothstep(0.0, 0.05, yuk) * 0.62, 0.0, 1.0);
}
"""

## Haliç yamacındaki evlerin çevresi (sahibi: "aynı kırmızı çatılı kutunun dizisi"): kiminin taş bacası tüter, ardında boş
## yer olanın taş duvarlı bahçesi ve ağacı vardır. Tek ağ, tek duman kümesi.
func _ev_cevresi(list: Array) -> void:
	var kutu: Array = []
	_ev_is = [WorkerThreadPool.add_task(func() -> void: kutu.append(_ev_cevresi_hesap(list)), true, "ev_cevresi"), kutu]


var _ev_is: Array = []      # süren iş: [görev, [sonuç]] (build'in sonunda _ev_cevresi_kur)

## Duvar, baca ve ağaç yerleri: iş parçacığında (düğüme ve saklanan köşelere dokunmaz). [ağ, bitkiler, katı kutular, dumanlar]
func _ev_cevresi_hesap(list: Array) -> Array:
	var iz := LowPoly.Izgara.new(-760.0, 760.0, -1780.0, -700.0, 52, 36, _dogu_h)
	var surf := func(px: float, pz: float) -> float:
		var y := iz.y(px, pz)
		return _zincir_y(px, pz, y) if _zincir_kesimi and ZINCIR.has_point(Vector2(px, pz)) else y
	var ag := DON.Gemi.Ag.new()
	var bitki := {"servi": [], "cinar": [], "incir": [], "defne": []}
	var duvar: Array = []
	var dum: Array = []
	for h: Dictionary in list:
		var c: Vector2 = h["c"]
		if c.x > -500.0:
			continue
		var s := CityHouses.size(int(h.get("v", 0)))
		var r := maxf(s.x, s.z) * 0.5
		if not _free(c.x, c.y, r + 2.0):
			continue
		var st := LowPoly.seat(c.x, c.y, r * 0.85, r * 0.85, surf)
		var ey := st.x + 0.35 + st.y - 0.12
		var by := CityHouses.boy(c)
		if CityHouses.pay(c, 4.0) < 0.42:      # baca: damdan çıkan taş gövde, üstünde kapak taşı
			var b := Basis(Vector3.UP, CityHouses.dam_yonu(h))
			var bt := Vector3(c.x, ey, c.y) + b * Vector3(-s.x * 0.16, 0, -s.z * 0.22)
			var y0 := ey + s.y * by
			var ust := y0 + (2.2 + s.x * 0.15) * by * 0.72 + 1.1
			DON.kutu(ag, Transform3D(b, Vector3(bt.x, (y0 + ust) * 0.5, bt.z)), Vector3(0.62, ust - y0, 0.5), Color("8f8472").darkened(0.2 * CityHouses.pay(c, 5.0)), 0.05)
			DON.kutu(ag, Transform3D(b, Vector3(bt.x, ust + 0.05, bt.z)), Vector3(0.8, 0.13, 0.68), Color("a0553c"), 0.03)
			if CityHouses.pay(c, 6.0) < 0.5:
				dum.append(Transform3D(Basis(), Vector3(bt.x, ust + 0.1, bt.z)))
		var away: Vector2 = h["away"]
		var yan := Vector2(-away.y, away.x)
		var g := c + away * (s.x * 0.5 + 2.8)
		if CityPlan.blocked(g.x, g.y, 1.5) or not _free(g.x, g.y, 6.0) or not World1453.in_city(g.x, g.y, 8.0):
			continue
		var p := CityHouses.pay(c, 7.0)
		var tur: String = "servi" if p < 0.34 else ("incir" if p < 0.62 else ("cinar" if p < 0.8 else "defne"))
		var olcu: float = {"servi": 7.5, "incir": 3.6, "cinar": 6.0, "defne": 3.2}[tur] * lerpf(0.75, 1.2, CityHouses.pay(c, 8.0))
		var gy: float = surf.call(g.x, g.y)
		(bitki[tur] as Array).append(Transform3D(Basis(Vector3.UP, p * 40.0).scaled(Vector3.ONE * olcu), Vector3(g.x, gy - 0.15, g.y)))
		# Bahçe duvarı: evin arka köşelerinden çıkıp arkada birleşen moloz duvar, tepesi inişli çıkışlı
		var o1 := c + away * s.x * 0.5
		var der := 5.2
		var uc: Array = [o1 - yan * s.z * 0.46, o1 - yan * s.z * 0.46 + away * der, o1 + yan * s.z * 0.46 + away * der, o1 + yan * s.z * 0.46]
		for k in 3:
			var a0: Vector2 = uc[k]
			var a1: Vector2 = uc[k + 1]
			var n := maxi(1, int(a0.distance_to(a1) / 1.8))
			var ka := -1          # katı kutunun ilk parçası; atlanan parçada (sokağa gelen) kutu da kesilir
			for j in n + 1:
				var m := a0.lerp(a1, (j + 0.5) / n)
				var yok := j == n or (k == 1 and CityPlan.blocked(m.x, m.y, 0.3))
				if yok and ka >= 0:
					var p0 := a0.lerp(a1, float(ka) / n)
					var p1 := a0.lerp(a1, float(j) / n)
					var g0: float = surf.call(p0.x, p0.y)
					var g1: float = surf.call(p1.x, p1.y)
					var L := p0.distance_to(p1)
					duvar.append([Transform3D(Basis(Vector3.UP, atan2(-(p1 - p0).y, (p1 - p0).x)) * Basis(Vector3.BACK, atan2(g1 - g0, L)),
						Vector3((p0.x + p1.x) * 0.5, (g0 + g1) * 0.5 + 0.55, (p0.y + p1.y) * 0.5)), Vector3(L, 1.7, 0.42)])
					ka = -1
				if yok:
					continue
				if ka < 0:
					ka = j
				var by0: float = surf.call(m.x, m.y)
				var bh := 1.25 + 0.35 * CityHouses.pay(m, 9.0)
				var yo := a1 - a0
				DON.kutu(ag, Transform3D(Basis(Vector3.UP, atan2(-yo.y, yo.x)), Vector3(m.x, by0 + bh * 0.5 - 0.5, m.y)), Vector3(a0.distance_to(a1) / n + 0.05, bh + 1.0, 0.42),
					Color("8a8170").lerp(Color("6f6a55"), CityHouses.pay(m, 10.0)), 0.07)
	return [ag, bitki, duvar, dum]


func _ev_cevresi_kur() -> void:
	if _ev_is.is_empty():
		return
	CityPlan._gorev_bekle(_ev_is[0])
	var s: Array = _ev_is[1][0]
	_ev_is = []
	var ag: DON.Gemi.Ag = s[0]
	var bitki: Dictionary = s[1]
	var dum: Array = s[3]
	_kati_kur("BahceDuvariKati", s[2])
	if not ag.i.is_empty():
		var mi: MeshInstance3D = DON.Gemi._koy(self, ag, DON.kiyi_mat(), "EvBahceDuvari")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 700.0
		mi.set_meta("no_walk", true)
	DON.bitkiler(self, bitki, 800.0)
	if dum.is_empty():
		return
	var qm := QuadMesh.new()
	qm.subdivide_depth = 9
	var sh := Shader.new()
	sh.code = DUMAN_SH
	var sm := ShaderMaterial.new()
	sm.shader = sh
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = qm
	mm.instance_count = dum.size()
	for i in dum.size():
		mm.set_instance_transform(i, dum[i])
	var di := MultiMeshInstance3D.new()
	di.name = "BacaDumani"
	di.multimesh = mm
	di.material_override = sm
	di.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	di.extra_cull_margin = 20.0
	di.set_meta("no_walk", true)
	di.set_meta("soft", true)
	add_child(di)


## Bölümün önünden geçtiği kıyıda (boating) büyük iskeleler ve rıhtım yükü kurulmuyor: rıhtım yüzlerce metre cetvelle çekilmiş
## koyu bir şerit kalıyordu. Kadırganın yoluna girmeyen kıyı işleri (rıhtımın en çok 9 m önü): ayrı ayrı yontulmuş kapak
## taşları (kimi düşmüş), kısa iskele, bağlı ve karaya çekili kayık, kurutulan ağ, yük, kıyıya yığılmış kaya
func _rihtim_canli(vis: Callable, sfree: Callable, qfree: Callable, z_top: float, cache: Dictionary, boats: Dictionary) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 5511
	var sy: float = World1453.SEA_Y
	var kenar := func(z: float) -> Vector3:
		var t := (z_top - z) / Landmarks1453.SH_STEP
		var a := Landmarks1453.shore_line(int(floorf(t)), z_top, sy, vis, cache)
		var b := Landmarks1453.shore_line(int(floorf(t)) + 1, z_top, sy, vis, cache)
		if not bool(a.ok) or not bool(b.ok) or not bool(sfree.call(-715.0, z)):
			return Vector3.INF
		return Vector3(lerpf(a.xf, b.xf, fposmod(t, 1.0)), lerpf(a.yq, b.yq, fposmod(t, 1.0)), z)
	var ag := DON.Gemi.Ag.new()
	var tas: Array = []
	var baba: Array = []
	var d := Dressing.new(357)
	d.chunk = 160.0
	var son := World1453.SHORE_END_Z + 24.0
	var z := z_top - 2.0
	while z > son:
		var L := rn.randf_range(0.7, 1.5)
		var e: Vector3 = kenar.call(z - L * 0.5)
		if e != Vector3.INF and not bool(qfree.call(e.x, e.z)) and rn.randf() > 0.1:
			var cr := Color("a79c84").lerp(Color("7d7768"), rn.randf()).darkened(rn.randf_range(0.0, 0.18))
			DON.kutu(ag, Transform3D(Basis.from_euler(Vector3(rn.randf_range(-0.03, 0.03), rn.randf_range(-0.05, 0.05), rn.randf_range(-0.05, 0.05))),
				e + Vector3(0.22 + rn.randf_range(-0.12, 0.1), 0.03 + rn.randf_range(-0.05, 0.06), 0)), Vector3(rn.randf_range(0.55, 0.85), 0.36, L - 0.04), cr, 0.05)
		z -= L
	z = z_top - 6.0
	var sira := 0
	while z > son:
		z -= rn.randf_range(7.0, 13.0)
		var e: Vector3 = kenar.call(z)
		if e == Vector3.INF or bool(qfree.call(e.x, e.z)):
			continue
		sira += 1
		match [0, 3, 1, 2, 4, 0, 3, 5, 1, 4, 2, 3][sira % 12]:
			0:      # rıhtıma bağlı kayık
				var ky := e.x - rn.randf_range(1.5, 2.1)
				(boats["row" if rn.randf() < 0.6 else "fisher"] as Array).append(Transform3D(Basis(Vector3.UP, (PI if rn.randf() < 0.5 else 0.0) + rn.randf_range(-0.16, 0.16)), Vector3(ky, sy, z)))
				baba.append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU), e + Vector3(0.75, 0.12, 2.6)))
				DON.halat(ag, e + Vector3(0.72, 0.6, 2.6), Vector3(ky + 0.2, sy + 0.75, z + 1.7), 0.12, 0.03, Color("a88f62"), 6)
			1:      # kısa ahşap iskele, yanında kayık
				var bo := rn.randf_range(5.5, 8.0)
				var tut := Node3D.new()
				tut.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(e.x - bo * 0.5 + 0.7, e.y + 0.1, z))
				add_child(tut)
				DON.iskele(tut, Vector3.ZERO, 1.9, bo, [-bo * 0.5 + 0.5, 0.0, bo * 0.5 - 1.4], 60 + sira)
				DON.Mutfak.kati(tut, Vector3(1.9, 0.2, bo), Vector3(0, -0.1, 0))      # üstüne basılır (içinden suya düşülüyordu)
				for q in tut.find_children("*", "GeometryInstance3D", true, false):
					(q as GeometryInstance3D).visibility_range_end = 480.0
					q.set_meta("no_walk", true)
				(boats["row"] as Array).append(Transform3D(Basis(Vector3.UP, PI * 0.5 + rn.randf_range(-0.12, 0.12)), Vector3(e.x - bo * 0.6, sy, z + 2.0)))
			2:      # çökmüş rıhtım: suya yığılmış iri taşlar
				for k in 40:      # yığının eteği yayvan, irileri dipte; yarısı suya gömülü
					var u := pow(rn.randf(), 0.7)
					var yz := 1.0 - minf(1.0, absf(rn.randfn(0.0, 0.42)))
					tas.append([Vector3(e.x + 0.5 - u * 3.8, lerpf(sy - 0.55, lerpf(sy + 0.55, sy - 0.5, u), yz), z + (1.0 - yz) * (4.2 if k % 2 == 0 else -4.2) + rn.randf_range(-0.5, 0.5)), rn.randf_range(0.3, 0.95) * lerpf(0.75, 1.1, u), false])
			3:      # kıyı taşı ve yük
				for k in 9:
					tas.append([Vector3(e.x - rn.randf_range(0.1, 1.5), sy + rn.randf_range(-0.3, 0.12), z + rn.randfn(0.0, 3.4)), rn.randf_range(0.35, 1.1), false])
				d.at(e + Vector3(2.0, 0.05, 0), rn.randf() * TAU)
				[d.barrels, d.crates, d.sacks][sira % 3].call(Vector3.ZERO)
				d.at(Vector3.ZERO)
			4:      # kurutulan balık ağı: iki sırık arasında
				var a0 := e + Vector3(1.9, 2.35, -2.4)
				var a1 := e + Vector3(2.2, 2.2, 2.4)
				for q: Vector3 in [a0, a1]:
					DON.silindir(ag, q - Vector3(0, 2.5, 0), q + Vector3(0, 0.15, 0), 0.07, 0.055, Color("5e452e"), 7)
				DON.balik_agi(self, a0, a1, 1.7, sira)
				d.at(e + Vector3(1.6, 0.05, 3.4), 0.4)
				d.fish_basket(Vector3.ZERO)
				d.at(Vector3.ZERO)
			_:      # karaya çekili kayık, yan yatmış
				(boats["row"] as Array).append(Transform3D(Basis(Vector3.UP, rn.randf_range(-0.2, 0.2)) * Basis(Vector3.BACK, 0.34), e + Vector3(2.0, 0.28, 0)))
	if ag.i.is_empty():
		return
	var mi: MeshInstance3D = DON.Gemi._koy(self, ag, DON.Gemi._iki_yuz(), "RihtimKapakTasi")
	mi.visibility_range_end = 600.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	DON.baba_toplu(self, baba)
	if not tas.is_empty():
		preload("res://scripts/level/moloz.gd").serp(self, tas, rn, "RihtimKayasi")
		for c in get_children():      # suyun ıslattığı, yosunlu koyu taş (kireç gibi bembeyazdı)
			if c is MultiMeshInstance3D and String(c.name).begins_with("RihtimKayasi"):
				var mm := (c as MultiMeshInstance3D).multimesh
				for i in mm.instance_count:
					var yk := smoothstep(sy - 0.2, sy + 1.3, mm.get_instance_transform(i).origin.y)
					mm.set_instance_color(i, mm.get_instance_color(i) * Color("4a4a3c").lerp(Color("9a907c"), yk))
	d.build(self)


## 2'de denizden bakılan karşı kıyı: surla su arası yüzlerce metre tek renk, bomboş şeritti. Öbek öbek ağaç (çınar, incir,
## sıra servi) ve rıhtım yolunun gerisinde balıkçı kulübeleri; kapıların, kulelerin ve iskelelerin önü açık kalır.
func _karsi_yamac(vis: Callable, bitki: Dictionary, z_top: float, cache: Dictionary, acik: Array) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 2453
	var bos := func(z: float, pay: float) -> bool:
		for q: float in acik:
			if absf(q - z) < pay:
				return false
		return true
	var xf: Array = []
	var z := z_top - 6.0
	while z > World1453.SHORE_END_Z + 30.0:
		z -= rn.randf_range(9.0, 26.0)
		var a := Landmarks1453.shore_line(int((z_top - z) / Landmarks1453.SH_STEP), z_top, World1453.SEA_Y, vis, cache)
		if not bool(a.ok) or not _free(-715.0, z, 14.0):
			continue
		var x0: float = float(a.xb) + 3.5
		var x1: float = World1453.HORN_S_X - 5.0
		if x1 - x0 < 4.0:
			continue
		var tur := rn.randf()
		if tur < 0.26 and bool(bos.call(z, 7.0)):      # kulübe: kapısı rıhtım yoluna bakar
			var hz: float = z
			var hx: float = float(a.xb) + 2.6
			var alt := INF
			for q: Vector2 in [Vector2(-1.9, -2.2), Vector2(1.9, -2.2), Vector2(-1.9, 2.2), Vector2(1.9, 2.2)]:
				alt = minf(alt, float(vis.call(hx + q.x, hz + q.y)))
			xf.append(Transform3D(Basis(Vector3.UP, rn.randf_range(-0.12, 0.12)).scaled(Vector3(1.15, 1.25, 1.3) * rn.randf_range(0.95, 1.35)), Vector3(hx, maxf(alt + 0.45, float(a.yq) - 0.1), hz)))
		var n := rn.randi_range(1, 4)
		for k in n:
			var q := Vector3(lerpf(x0, x1, sqrt(rn.randf())), 0, z + rn.randf_range(-6.0, 6.0))
			if not bool(bos.call(q.z, 4.5)):
				continue
			q.y = float(vis.call(q.x, q.z)) + 0.35
			var boy := rn.randf_range(6.0, 9.5) if tur < 0.62 else (rn.randf_range(7.5, 11.5) if tur < 0.8 else rn.randf_range(3.2, 5.2))
			var cins := "cinar" if tur < 0.62 else ("servi" if tur < 0.8 else "incir")
			(bitki[cins] as Array).append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * boy), q))
	if xf.is_empty():
		return
	var k := MeshKit.new()
	var kr := RandomNumberGenerator.new()
	kr.seed = 79
	Landmarks1453._sh_hut(k, Vector3.ZERO, kr)
	for i in k.c.size():
		k.c[i] = k.c[i].srgb_to_linear().lightened(0.12)
	var km := ArrayMesh.new()
	km.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Landmarks1453.front_faces(k.arrays()))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = km
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "KarsiKulubeler"
	mi.multimesh = mm
	mi.material_override = DON.kiyi_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 900.0
	mi.set_meta("no_walk", true)
	add_child(mi)


## İskele döşemesi: x boyunca uzanan iskelenin enine kalasları. c: üst yüzün 2,5 cm altı
static func _doseme(l: Array, c: Vector3, L: float, w: float, tohum: int) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 900 + absi(tohum)
	var x := -L * 0.5
	while x < L * 0.5 - 0.1:
		var en := minf(rn.randf_range(0.36, 0.5), L * 0.5 - x)
		l.append([Vector3(en - 0.025, 0.06, w + rn.randf_range(-0.12, 0.14)), c + Vector3(x + en * 0.5, rn.randf_range(-0.006, 0.006), rn.randf_range(-0.04, 0.04)), Color("8a6843").darkened(rn.randf_range(0.0, 0.3))])
		x += en


## Bölümün oynanış alanının iki ucunda rıhtım kaplaması biter, surun dibinde çıplak toprak yamaç kalırdı (Haliç'ten kum
## piramidi gibi görünüyordu): sık çalı, yer yer incir, su kıyısında düşük kaya
func _ciplak_yamac(vis: Callable, bitki: Dictionary) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 7431
	var tas: Array = []
	_yamac_etegi(vis)
	var z := -330.0
	while z > World1453.SHORE_END_Z - 40.0:
		z -= 2.4
		if _free(-715.0, z, 20.0):
			continue
		var x := World1453.HORN_S_X - 2.6
		var bas := x
		while x > World1453.HORN_S_X - 34.0:
			var q := Vector3(x + rn.randf_range(-0.9, 0.9), 0, z + rn.randf_range(-1.0, 1.0))
			q.y = vis.call(q.x, q.z)
			if not _free(q.x, q.z, 0.8) and q.y < World1453.SEA_Y + 1.3:
				x -= 2.6             # oynanış alanının içinde yalnız kenardan taşan tümsek örtülür; bölümün rıhtımına dokunma
				continue
			if q.y < World1453.SEA_Y + 0.25:
				for k in 4:      # su çizgisinde öbek öbek kaya (tek sıra seyrek taştı: kenar cetvelle çizilmiş gibi okunuyordu)
					var t := Vector3(q.x + rn.randf_range(-1.6, 2.6), 0, q.z + rn.randf_range(-1.2, 1.2))
					t.y = vis.call(t.x, t.z)
					if t.y > World1453.SEA_Y - 1.0 and t.y < World1453.SEA_Y + 1.0:
						tas.append([t - Vector3(0, 0.12, 0), rn.randf_range(0.35, 1.0) * (1.7 if k == 0 and rn.randf() < 0.45 else 1.0), false])
				break
			var r := rn.randf()
			var kiyi := clampf((q.y - World1453.SEA_Y) / 5.0, 0.25, 1.0)      # suya yaklaştıkça bodurlaşır
			if r < 0.05 and bas - x > 4.0:
				(bitki["incir"] as Array).append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * rn.randf_range(2.8, 4.4)), q - Vector3(0, 0.2, 0)))
			elif r < 0.17:
				(bitki["defne"] as Array).append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3(1.0, 1.0, 1.0) * rn.randf_range(1.8, 3.6) * kiyi), q - Vector3(0, 0.15, 0)))
			elif r < 0.74:
				(bitki["cali"] as Array).append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3(1.0, rn.randf_range(0.95, 1.35), 1.0) * rn.randf_range(0.7, 2.1) * lerpf(0.6, 1.0, kiyi)), q - Vector3(0, 0.12, 0)))
				if rn.randf() < 0.6:      # dibinde küçük filiz
					var f := q + Vector3(rn.randf_range(-1.3, 1.3), 0, rn.randf_range(-1.3, 1.3))
					f.y = vis.call(f.x, f.z)
					if f.y > World1453.SEA_Y + 0.4:
						(bitki["cali"] as Array).append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * rn.randf_range(0.35, 0.8)), f - Vector3(0, 0.06, 0)))
			elif r < 0.8:
				tas.append([q - Vector3(0, 0.12, 0), rn.randf_range(0.4, 1.1), false])
			x -= 2.6
	if not tas.is_empty():
		preload("res://scripts/level/moloz.gd").serp(self, tas, rn, "KiyiKaya")


## Haliç'in kuzey yakası 40 m'lik ızgaranın çıplak, tek renk perdesiydi; kıyısı suya cetvelle çizilmiş gibi giriyordu (29'da
## ordunun durduğu yamaç, 38o ve 39o'da karşı yaka). Bölgenin karşısına düşen kesimde: girintili çakıl kıyı, köpük, su
## çizgisinde kaya, yamaçta öbek öbek çalı, defne, incir. Ordunun ve Sultan'ın yolunun (sea_battle.shore) üstü boş kalır.
func _kuzey_etegi() -> void:
	if not region_name in ["horn_chain", "petrion", "horn_wall_o", "horn_bridge", "springs"]:
		return
	var o := World1453.to_world(region_name, Vector3.ZERO)
	var ordu := Rect2(-972.0, -1582.0, 72.0, 122.0) if region_name == "horn_chain" else Rect2()
	var gc: Vector3 = World1453.LANDMARKS["galata_center"]
	var rn := RandomNumberGenerator.new()
	rn.seed = 9137
	var nz := FastNoiseLite.new()
	nz.seed = 91
	nz.frequency = 0.05
	const S := [-3.4, -1.3, -0.2, 0.8, 2.0, 3.6, 5.6, 8.4]
	const YUK := [0.0, 0.08, 0.13, 0.16, 0.17, 0.15, 0.1, -0.3]
	const RENK := [Color("2a2a22"), Color("3a362a"), Color("4c4536"), Color("75694f"), Color("7f7355"), Color("726c46"), Color("646839"), Color("5e6636")]
	var ag := DON.Gemi.Ag.new()
	var kg := DON.Gemi.Ag.new()
	var tas: Array = []
	var bitki := {"cali": [], "defne": [], "incir": []}
	var dizi := 0
	var kenar := {}      # z → su çizgisinin x'i (balıkçı barınağı buna yaslanır)
	# Ordunun önünde Sultan'ın denize indiği yol ile balıkçı barınaklarının önü taşsız, çalısız kalır
	var acik_yer := func(qz: float) -> bool:
		var yx := qz - o.z
		return absf(yx - 68.0) < 11.0 or (yx > 2.0 and yx < 58.0) or (yx > 84.0 and yx < 116.0)
	var z := o.z + 380.0
	while z > o.z - 380.0:
		z -= 2.0
		# Su çizgisi: kabaca bul, ikiye bölerek kesinleştir
		var a := World1453.horn_n_x(z) + 30.0
		var b := INF
		var k0 := 0
		while k0 < 14:
			if north_surf(a, z) > World1453.SEA_Y:
				b = a
				break
			a -= 4.0
			k0 += 1
		if b == INF or k0 == 0 or not _free(b, z, 14.0):
			dizi = 0
			continue
		a = b + 4.0
		for t in 5:
			var m := (a + b) * 0.5
			if north_surf(m, z) > World1453.SEA_Y:
				b = m
			else:
				a = m
		var girinti := 1.9 * nz.get_noise_2d(z, 0.0) + 0.8 * nz.get_noise_2d(z * 4.0, 7.0)
		kenar[int(z)] = b - girinti
		# Islak çakılın ve otun genişliği yer yer açılıp daralır (kıyıya koşut tek kalın şeritti)
		var genis := 1.0 + 0.75 * nz.get_noise_2d(z * 1.4, 140.0) + 0.25 * nz.get_noise_2d(z * 6.0, 160.0)
		var ys: Array = []
		for k in S.size():
			var x: float = b - float(S[k]) * (genis if k > 2 else 1.0) - girinti - 0.5 * nz.get_noise_2d(z * 7.0, k * 9.0)
			var sade := 0.3 if ordu.has_point(Vector2(x, z)) else 1.0
			var y := north_surf(x, z) + float(YUK[k]) * (sade if YUK[k] > 0.0 else 1.0) + 0.14 * sade * nz.get_noise_2d(x * 14.0, z * 14.0)
			ys.append(y)
			ag.v.append(Vector3(x, y, z))
			ag.n.append(Vector3.UP)
			# Üst sütunlar yamacın kendi rengine karışır (koyu şerit açık çayıra testere dişi gibi dayanıyordu)
			var cim := Color("5e6a3e").lerp(Color("7a7048"), clampf(0.5 + 0.5 * sin(x * 0.011 + z * 0.007), 0.0, 1.0) * 0.5) * (1.0 + 0.16 * maxf(0.0, k - 5.0))
			var ot := clampf([0.0, 0.0, 0.0, 0.22, 0.62, 0.92, 1.0, 1.0][k] + 0.3 * nz.get_noise_2d(x * 5.0, z * 5.0), 0.0, 1.0) if k > 2 else 0.0
			ag.c.append((RENK[k] as Color).srgb_to_linear().lerp(cim, ot).darkened(0.12 + 0.12 * nz.get_noise_2d(x * 8.0, z * 11.0)))
			if k > 3:
				ag.c[-1].a = [0.96, 0.84, 0.68, 0.51][k - 4]      # kuru ota karışır, kenarı seyrelir (KIYI)
			ag.u.append(Vector2(x, z))
			if k < 5:
				kg.v.append(Vector3(x, y, z))
				kg.n.append(Vector3.UP)
				kg.c.append(Color.WHITE)
				kg.u.append(Vector2(k, dizi))
		var i0: int = ag.v.size() - S.size()
		for k in S.size():
			var q0: Vector3 = ag.v[i0 + maxi(k - 1, 0)]
			var q1: Vector3 = ag.v[i0 + mini(k + 1, S.size() - 1)]
			ag.n[i0 + k] = Vector3((q1.y - q0.y) / maxf(0.4, q0.x - q1.x) + 0.3 * nz.get_noise_2d(z * 16.0, k * 31.0), 1.0, 0.3 * nz.get_noise_2d(k * 31.0, z * 16.0)).normalized()
		dizi += 1
		if dizi > 1:
			ag.izgara(i0 - S.size(), 2, S.size(), false)
			kg.izgara(kg.v.size() - 10, 2, 5, false)
		# Su çizgisinde öbek öbek kaya
		if nz.get_noise_2d(z * 2.2, 55.0) > 0.12 and not (ordu.has_area() and bool(acik_yer.call(z))):
			for k in 3:
				var tx := b - girinti + rn.randf_range(-1.8, 2.6)
				var tz := z + rn.randf_range(-1.0, 1.0)
				tas.append([Vector3(tx, north_surf(tx, tz) - 0.1, tz), rn.randf_range(0.3, 0.95) * (1.6 if k == 0 and rn.randf() < 0.3 else 1.0), false])
	if ag.i.is_empty():
		return
	# Yamaç: öbekler kıyıya yakın sık, tepeye doğru seyrek
	for i in 190:
		var cz := o.z + rn.randf_range(-370.0, 370.0)
		var ic := 9.0 + 260.0 * pow(rn.randf(), 1.6)
		var cx := World1453.horn_n_x(cz) - ic
		if Vector2(cx - gc.x, cz - gc.z).length() < 165.0:
			continue
		var gen := rn.randf_range(2.5, 9.0)
		for k in rn.randi_range(4, 10):
			var q := Vector2(cx, cz) + Vector2.from_angle(rn.randf() * TAU) * gen * sqrt(rn.randf()) * Vector2(0.8, 1.7)
			if ordu.has_point(q) or not _free(q.x, q.y, 6.0):
				continue
			var y := north_surf(q.x, q.y)
			if y < World1453.SEA_Y + 0.7:
				continue
			var r := rn.randf()
			var d := Basis(Vector3.UP, rn.randf() * TAU)
			if r < 0.66:
				(bitki["cali"] as Array).append(Transform3D(d.scaled(Vector3(1.0, rn.randf_range(0.85, 1.25), 1.0) * rn.randf_range(0.6, 1.9)), Vector3(q.x, y - 0.12, q.y)))
			elif r < 0.84:
				(bitki["defne"] as Array).append(Transform3D(d.scaled(Vector3.ONE * rn.randf_range(1.6, 3.4)), Vector3(q.x, y - 0.15, q.y)))
			elif r < 0.89:
				(bitki["incir"] as Array).append(Transform3D(d.scaled(Vector3.ONE * rn.randf_range(2.6, 4.4)), Vector3(q.x, y - 0.2, q.y)))
			else:
				tas.append([Vector3(q.x, y - 0.12, q.y), rn.randf_range(0.35, 1.2), false])
	if ordu.has_area():
		# Ordunun önündeki yamaç: seyrek, diz boyu çalı ve taş (otuz metre çıplak, tek renk yokuştu)
		for i in 60:
			var qz := o.z + rn.randf_range(-10.0, 170.0)
			if bool(acik_yer.call(qz)) or not kenar.has(int(qz)):
				continue
			var qx: float = float(kenar[int(qz)]) - rn.randf_range(6.0, 27.0)
			var qy := north_surf(qx, qz)
			if rn.randf() < 0.7:
				(bitki["cali"] as Array).append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * rn.randf_range(0.35, 0.95)), Vector3(qx, qy - 0.1, qz)))
			else:
				tas.append([Vector3(qx, qy - 0.12, qz), rn.randf_range(0.3, 0.9), false])
		_balikci_barinagi(o.z, kenar, tas)
	DON.bitkiler(self, bitki, 700.0)
	preload("res://scripts/level/moloz.gd").serp(self, tas, rn, "KuzeyKayasi")
	var km: ShaderMaterial = DON.kopuk_mat(World1453.SEA_Y, _dalga)
	var ki: MeshInstance3D = DON.Gemi._koy(self, kg, km, "KuzeyKopugu")
	ki.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ki.set_meta("no_walk", true)
	var su_yeri := func() -> void:
		if is_instance_valid(self) and is_inside_tree():
			km.set_shader_parameter("su_y", to_global(Vector3(0, World1453.SEA_Y, 0)).y)
	su_yeri.call_deferred()
	var mi: MeshInstance3D = DON.Gemi._koy(self, ag, DON.kiyi_mat(), "KuzeyEtegi")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)


## Diplokionion kıyısındaki balıkçı barınağı: iki tahta kulübe, kısa iskele, bağlı ve karaya çekili kayıklar, kurutulan ağ,
## fıçı, sepet, odun. oz: bölge başlangıcının z'si; kenar: z → su çizgisinin x'i. Kara −x yönünde
func _balikci_barinagi(oz: float, kenar: Dictionary, tas: Array) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 4177
	var sy: float = World1453.SEA_Y
	# yx: kıyı boyunca (bölge x'i), ic: su çizgisinden içeri; dönen nokta zeminin üstünde
	var yer := func(yx: float, ic: float) -> Vector3:
		var qz := oz + yx
		var kx: float = kenar.get(int(qz), kenar.get(int(qz) - 1, INF))
		if kx == INF:
			return Vector3.INF
		return Vector3(kx - ic, north_surf(kx - ic, qz), qz)
	for yx: float in [4.0, 14.0, 20.0, 26.0, 34.0, 40.0, 45.0, 101.0, 106.0, 112.0]:
		if yer.call(yx, 0.0) == Vector3.INF:
			return
	var kap := Node3D.new()
	kap.name = "BalikciBarinagi"
	add_child(kap)
	# Kulübeler: kapısı (−x yüzü) kıyı yoluna bakar
	for h: Array in [[13.0, 10.5, 2.9, 77], [4.5, 13.0, 3.5, 78], [109.0, 12.0, 3.2, 81]]:
		var kr := RandomNumberGenerator.new()
		kr.seed = int(h[3])
		var k := MeshKit.new()
		Landmarks1453._sh_hut(k, Vector3.ZERO, kr)
		for i in k.c.size():
			k.c[i] = k.c[i].srgb_to_linear()
		var km := ArrayMesh.new()
		km.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Landmarks1453.front_faces(k.arrays()))
		var ku := MeshInstance3D.new()
		ku.name = "BalikciKulubesi"
		ku.mesh = km
		ku.material_override = DON.kiyi_mat()
		var p: Vector3 = yer.call(h[0], h[1])
		var alt := p.y
		for q: Vector2 in [Vector2(-1.9, -1.9), Vector2(1.9, -1.9), Vector2(-1.9, 1.9), Vector2(1.9, 1.9)]:
			alt = minf(alt, north_surf(p.x + q.x, p.z + q.y))
			tas.append([Vector3(p.x + q.x, north_surf(p.x + q.x, p.z + q.y) - 0.1, p.z + q.y), 0.55, false])      # temel taşı
		ku.transform = Transform3D(Basis(Vector3.UP, h[2]), Vector3(p.x, lerpf(alt, p.y, 0.55), p.z))
		kap.add_child(ku)
	# İskele: karadan suya; ucu gemilerin yolundan uzak
	var ik: Vector3 = yer.call(26.0, 1.4)
	var bo := 10.0
	var tut := Node3D.new()
	tut.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(ik.x + bo * 0.5, sy + 0.62, ik.z))
	kap.add_child(tut)
	DON.iskele(tut, Vector3.ZERO, 1.9, bo, [-bo * 0.5 + 0.5, -1.4, 1.6, bo * 0.5 - 1.2], 91)
	# Kayıklar: ikisi iskeleye bağlı, dördü başı karada, hafif yan yatmış
	var ag := DON.Gemi.Ag.new()
	for b: Array in [[4.6, 1.9, 1.45], [7.4, -1.95, 1.7]]:
		var bp := Vector3(ik.x + float(b[0]), sy, ik.z + float(b[1]))
		DON.kayik(kap, bp, float(b[2]), 1.0, Color("5a4028"), Color("7a5a34") if float(b[1]) > 0.0 else Color("6a3a2c"), {"tohum": int(b[0])})
		DON.halat(ag, bp + Vector3(0, 0.5, 0), Vector3(ik.x + float(b[0]) - 0.6, sy + 0.7, ik.z + signf(float(b[1])) * 0.95), 0.1, 0.025, Color("a88f62"), 6)
	for b: Array in [[19.5, 2.2, 1.35, 0.2], [33.5, 2.6, 1.75, -0.22], [101.0, 2.3, 1.5, 0.2], [105.0, 2.9, 1.8, -0.18]]:
		var bp: Vector3 = yer.call(b[0], b[1])
		var on: Vector3 = yer.call(b[0], float(b[1]) + 1.9)
		var ar: Vector3 = yer.call(b[0], float(b[1]) - 1.9)
		var kk: Node3D = DON.kayik(kap, Vector3(bp.x, maxf(bp.y, (on.y + ar.y) * 0.5) + 0.16, bp.z), 0.0, 1.0, [Color("5a4028"), Color("4a3a2a")][int(b[0]) % 2], [Color("7a5a34"), Color("3f5a5e")][int(b[0]) % 2], {"tohum": int(b[0])})
		# başı (−z) karaya: önce kıyıya dön, sonra eğime uy, sonra yana yat
		kk.basis = Basis(Vector3.BACK, -atan2(on.y - ar.y, 3.8)) * Basis(Vector3.UP, float(b[2])) * Basis(Vector3.BACK, float(b[3]))
	# Kurutulan ağlar
	for a: Array in [[38.5, 7.0, 44.0, 7.8, 5], [111.5, 6.0, 115.0, 6.6, 8]]:
		var a0: Vector3 = yer.call(a[0], a[1])
		var a1: Vector3 = yer.call(a[2], a[3])
		for q: Vector3 in [a0, a1]:
			DON.silindir(ag, q - Vector3(0, 0.4, 0), q + Vector3(0.05, 2.45, 0), 0.07, 0.055, Color("5e452e"), 7)
		DON.balik_agi(kap, a0 + Vector3(0, 2.3, 0), a1 + Vector3(0, 2.3, 0), 1.7, int(a[4]))
	DON.Gemi._koy(kap, ag, DON.Gemi._iki_yuz(), "BarinakIpi")
	var d := Dressing.new(9141)
	d.at(yer.call(22.4, 3.6) as Vector3, 0.4)
	d.barrels(Vector3.ZERO)
	d.at(yer.call(29.6, 3.2) as Vector3, 1.1)
	d.fish_basket(Vector3.ZERO)
	d.at(yer.call(30.6, 3.9) as Vector3, 2.3)
	d.fish_basket(Vector3.ZERO)
	d.at(yer.call(16.6, 9.0) as Vector3, 0.3)
	d.firewood(Vector3.ZERO)
	d.at(yer.call(98.0, 5.0) as Vector3, 0.9)
	d.fish_basket(Vector3.ZERO)
	d.at(Vector3.ZERO)
	d.build(kap)
	for q in kap.find_children("*", "GeometryInstance3D", true, false):
		(q as GeometryInstance3D).visibility_range_end = 520.0
		q.set_meta("no_walk", true)


## Çıplak yamacın suya inen eteği: otuz metrelik düz yüz suya cetvelle çizilmiş gibi giriyordu. Su çizgisini izleyen, kenarı
## girintili şerit: suyun altında koyu çamur, üstünde ıslak çakıl, yukarıda ota karışan toprak (üst kenarı zeminin altına dalar)
func _yamac_etegi(vis: Callable) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = 77
	nz.frequency = 0.09
	# Son altı sütun yamacı surun dibine dek örter (rıhtım kaplamasının bittiği yerde açık sarı arazi cetvel çizgisiyle başlıyordu)
	const S := [-3.2, -1.2, -0.2, 0.7, 1.8, 3.4, 5.4, 7.6, 0.2, 0.4, 0.6, 0.8, 1.0]
	const YUK := [0.0, 0.1, 0.16, 0.2, 0.2, 0.18, 0.18, 0.2, 0.22, 0.24, 0.26, 0.28, 0.3]
	const RENK := [Color("2a2a22"), Color("3a362a"), Color("4a4334"), Color("6e6550"), Color("7a7058"), Color("66643f"), Color("5f6538"), Color("61683a"), Color("66693c"), Color("6c6a40"), Color("686a3c"), Color("6e6a44"), Color("756e4c")]
	var ag := DON.Gemi.Ag.new()
	var dizi := 0          # peş peşe satır sayısı
	var z := -330.0
	while z > World1453.SHORE_END_Z - 40.0:
		z -= 1.6
		var xs := INF
		var son_x := World1453.HORN_S_X - 1.55
		if not _free(-715.0, z, 20.0):
			var x := World1453.HORN_S_X - 2.6
			if float(vis.call(x, z)) <= World1453.SEA_Y + 0.3:      # surun dibi su, burun açıkta: karanın iç kıyısından başla (altındaki açık renk arazi çıplak kalıyordu)
				while x > World1453.HORN_S_X - 40.0 and float(vis.call(x, z)) <= World1453.SEA_Y:
					x -= 1.6
				son_x = minf(x + 2.0, son_x)
			if float(vis.call(x, z)) > World1453.SEA_Y:
				while x > World1453.HORN_S_X - 60.0:
					x -= 0.8
					if float(vis.call(x, z)) < World1453.SEA_Y:
						xs = x + 0.4
						break
		if xs == INF:
			dizi = 0
			continue
		for k in S.size():
			var x: float = minf(xs + float(S[mini(k, 7)]) + 1.3 * nz.get_noise_2d(z * 2.0, 0.0) + 0.7 * nz.get_noise_2d(z * 6.0, k * 9.0), son_x - (12 - k) * 0.02)
			if k > 7:
				x = lerpf(minf(xs + 7.6 + 1.3 * nz.get_noise_2d(z * 2.0, 0.0) + 0.7 * nz.get_noise_2d(z * 6.0, 63.0), son_x - 0.1), son_x, float(S[k]))
			var y: float = float(vis.call(x, z)) + float(YUK[k]) + 0.16 * nz.get_noise_2d(x * 9.0, z * 9.0)
			ag.v.append(Vector3(x, y, z))
			ag.n.append(Vector3.UP)
			ag.c.append((RENK[k] as Color).srgb_to_linear().darkened(0.12 + 0.12 * nz.get_noise_2d(x * 5.0, z * 7.0)))
			ag.u.append(Vector2(x, z))
		dizi += 1
		if dizi > 1:
			var i0: int = ag.v.size() - S.size() * 2
			ag.izgara(i0, 2, S.size(), true)
	if ag.i.is_empty():
		return
	# Normaller: yüzlerden (şerit eğimli)
	for i in ag.v.size():
		var p: Vector3 = ag.v[i]
		var dx := float(vis.call(p.x + 0.8, p.z)) - float(vis.call(p.x - 0.8, p.z))
		var dz := float(vis.call(p.x, p.z + 0.8)) - float(vis.call(p.x, p.z - 0.8))
		ag.n[i] = Vector3(-dx / 1.6 + 0.3 * nz.get_noise_2d(p.x * 11.0, p.z * 11.0), 1.0, -dz / 1.6 + 0.3 * nz.get_noise_2d(p.z * 11.0, p.x * 11.0)).normalized()
	# Eteğin suya değdiği yerde köpük (deniz toprağı düz çizgiyle kesiyordu): eteğin alt beş sütunu, köpük malzemesiyle
	var kg := DON.Gemi.Ag.new()
	var son := -99.0
	for r in int(ag.v.size() / float(S.size())):
		for k in 5:
			kg.v.append(ag.v[r * S.size() + k])
			kg.n.append(Vector3.UP)
			kg.c.append(Color.WHITE)
			kg.u.append(Vector2(k, r))
		var zr: float = (ag.v[r * S.size()] as Vector3).z
		if absf(zr - son) < 2.0:
			kg.izgara((r - 1) * 5, 2, 5, true)
		son = zr
	var km: ShaderMaterial = DON.kopuk_mat(World1453.SEA_Y, _dalga)
	var ki: MeshInstance3D = DON.Gemi._koy(self, kg, km, "YamacKopugu")
	ki.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ki.set_meta("no_walk", true)
	var su_yeri := func() -> void:
		if is_instance_valid(self) and is_inside_tree():
			km.set_shader_parameter("su_y", to_global(Vector3(0, World1453.SEA_Y, 0)).y)
	su_yeri.call_deferred()
	var mi: MeshInstance3D = DON.Gemi._koy(self, ag, DON.kiyi_mat(), "YamacEtegi")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)


## Venedik, Amalfi ve Ceneviz iskeleleri: som ahşap kutu gövdenin üstüne kalas döşeme, yanlarına yatay kütükler, üstüne yük;
## yanında yatan nefler yakında gerçek gemi (Landmarks1453'ün sade ağı 430 m'den ötede kalır)
func _iskele_gemileri() -> void:
	for n: Node in get_children():
		if n is MultiMeshInstance3D and String(n.name).begins_with("QuayShips"):
			var mm := (n as MultiMeshInstance3D).multimesh
			var yer: Array = []
			for i in mm.instance_count:
				yer.append((n as Node3D).transform * mm.get_instance_transform(i))
			var vn: bool = mm.mesh != Landmarks1453.ship_mesh("carrack_genoa")
			DON.gemi_kume(self, yer, "koka_venedik" if vn else "koka_demirli", NEF_DUZ, mm.mesh, Landmarks1453.ship_material(), 430.0, 1400.0, 130.0, "RihtimNef", keep)
			n.queue_free()
			LoadingScreen.nabiz("horn.city.rihtim_gemi")
	var l: Array = []
	var fic: Array = []
	for ad: String in ["quay_venice", "quay_amalfi", "quay_genoa"]:
		var p: Vector3 = World1453.LANDMARKS[ad]
		if not _free(p.x, p.z, 26.0):
			continue
		var c := Vector3(World1453.HORN_S_X - 32.0, World1453.SEA_Y + 1.6, p.z + 16.0)
		_doseme(l, c + Vector3(0, 0.035, 0), 40.1, 6.3, int(p.z))
		for k in 5:
			for sz: float in [-1.0, 1.0]:
				for j in 5:
					l.append([Vector3(8.06, 0.36, 0.2), c + Vector3(-16.0 + j * 8.0 + 0.4 * (k % 2), -0.24 - k * 0.38, sz * 3.04), Color("5e452c").darkened(0.05 * ((j + k * 2) % 4) + (0.22 if k > 2 else 0.0))])
			l.append([Vector3(0.2, 0.36, 6.1), c + Vector3(-20.04, -0.24 - k * 0.38, 0), Color("5a4129").darkened(0.05 * (k % 3) + (0.22 if k > 2 else 0.0))])
		for k in 7:
			fic.append(Transform3D(Basis(Vector3.UP, k * 1.9), c + Vector3(-9.0 + (k % 4) * 0.78, 0.55, -1.9 + (k / 4) * 0.8)))
		DON.balya_yigini(self, c + Vector3(4.5, 0.06, 1.6), 3, 2, 2, Color("b8a47c"))
		LoadingScreen.nabiz("horn.city.rihtim")
	if not l.is_empty():
		var km := DON.Mutfak.kalaslar(self, l)
		km.name = "RihtimKalas"
		km.visibility_range_end = 900.0
		km.set_meta("no_walk", true)
		load("res://scripts/level/horn.gd")._yigin(self, fic, [])


func _marmara_walls() -> void:
	var d := Dressing.new(361)
	d.chunk = 240.0
	var nd := Dressing.new(362)
	nd.chunk = 240.0
	var merl: Array = []
	var ma := Vector3(700.0, 0.0, -14.0)
	var mb := World1453.TIP + Vector3(0, 0, 4.0)
	var mg: Array = []
	for f: float in World1453.MARMARA_GATES:
		mg.append(ma.lerp(mb, f))
	# Burundan güneye: _wall_run'ın dış yanı (yürüyüş yönünün sağı) denize baksın. Ters yönde kurulunca dişler, savunanlar
	# ve kulelerin çıkıntısı şehre bakıyordu
	_wall_run(mb, ma, 9.0, 58.0, d, merl, nd, mg, load("res://scripts/world/ist/eski_kapi.gd").kusatma_mi(IstBaglama.sahne_bolumu(), region_name))
	# Kıyı kayalıkları: surun dışında, su çizgisinde (eskiden sur boyunca toprağın altındaydı)
	var side := Vector3(-(mb - ma).z, 0, (mb - ma).x).normalized()
	for i in 60:
		var t := rng.randf()
		var p := ma.lerp(mb, t)
		var w := 4.0
		while w < 40.0 and kiyi_surf(p.x + side.x * w, p.z + side.z * w) > World1453.SEA_Y:
			w += 1.0
		d.ball(rng.randf_range(1.5, 3.5), p + side * (w + rng.randf_range(-1.0, 7.0)) + Vector3(0, -1.4, 0), Color("6a6458"), Vector3(1.4, 0.6, 1.0), 6)
	d.build(self)
	_night.append(nd.build(self))
	Scenery.scatter(self, Scenery._boxm(Vector3.ONE), merl, [], Props.mat(STONE.darkened(0.15), 0.0, false, "ashlar"))


# ---------------------------------------------------------------- zincir ve gemiler

func _chain() -> void:
	var d := Dressing.new(371)
	d.chunk = 240.0
	var a: Vector3 = World1453.LANDMARKS["chain_s"]
	var b: Vector3 = World1453.LANDMARKS["chain_n"]
	DON.zincir_hatti(self, Vector3(a.x, -1.35, a.z), Vector3(b.x, -1.35, b.z), int(a.distance_to(b) / 6.0), func(_k: int) -> bool: return true)
	# Zincirin ardında (Haliç'in içinde) Venedik ve Ceneviz gemileri (29 Mayıs'ta kaçtılar: 31o'da yoklar)
	var ships := Landmarks1453.italian_ships(self)
	var by := {"carrack_genoa": [], "carrack_venice": []}
	# Gemiler iç içe geçmesin: 3 sütun x 3 sıra ızgara (sütunlar 60 m, sıralar 52 m arayla, kayma en çok 5 m): her gemi
	# komşusundan en az 46 m (iki gemi boyu) uzakta. Ortak rastgele dizi eskisi kadar (9) tüketilir: sonraki yapılar değişmez.
	for i in 9:
		rng.randf()
	var cr := RandomNumberGenerator.new()
	cr.seed = 1453371
	var n_sh := 0
	for i in 9:
		var p := Vector3(-885.0 + (i % 3) * 60.0 + cr.randf_range(-5.0, 5.0), -1.6, a.z + 46.0 + (i / 3) * 52.0 + cr.randf_range(-3.0, 3.0))
		if not ships or not _free(p.x, p.z, 14.0):
			continue
		by["carrack_genoa" if n_sh % 2 == 0 else "carrack_venice"].append(Transform3D(Basis(Vector3.UP, PI + (n_sh % 3 - 1) * 0.15), p))
		n_sh += 1
	d.build(self)
	for kind: String in by:
		if not (by[kind] as Array).is_empty():
			# Yakında gerçek nef (sarılı yelken, çarmıh, kasara, sancak), uzakta sade ağ
			DON.gemi_kume(self, by[kind], "koka_venedik" if kind == "carrack_venice" else "koka_demirli", NEF_DUZ, Landmarks1453.ship_mesh(kind), Landmarks1453.ship_material(), 430.0, 1400.0, 130.0, "ChainShips", keep)


# ---------------------------------------------------------------- Blakherna (uzak siluet)

func _blachernae() -> void:
	var bp: Vector3 = World1453.LANDMARKS["blachernae"]
	# Zemin: Theodosius surlarının bittiği yerden Haliç'e (ova ile şehir arasındaki boşluk kalmasın)
	# (bölümün kendi zemini gibi: içeride arnavut kaldırımı avlu, dışarıda toprak yamaç; eskiden düz gri levha)
	Props.set_pattern(Props.box(self, Vector3(124.0, 0.6, 46.0), Vector3(-640.0, -0.3, 14.0), Color.WHITE), Color("4e4a36"), "dirt")
	# Sur, kuleler, mazgallar ve Tekfur Sarayı: bölümün (30, 30o) kendi kabuğu, aynı ölçü ve desenle (Blachernae.shell_parts,
	# bölümün Props kurucusu sahne dışında, sonra World1453.bake ile tek ağa); eskiden ayrı kutular: 16 m sur, altı kule,
	# pencerisiz saray kütlesi. Işıklı pencereler gece yanar (ayrı ışık ağı).
	var o := World1453.to_world("blachernae", Vector3.ZERO)
	var tb := Blachernae.new()
	tb.in_world = false
	var bn := Dressing.new(362)
	bn.chunk = 400.0
	var emit := func(kind: String, size: Vector3, pos: Vector3, col: Color, pat: String, solid: bool, tag: String) -> void:
		if kind == "glass":
			bn.glow(size, o + pos, col)
		elif kind == "merl":
			Props.set_pattern(Props.box(tb, size, pos, Color.WHITE), col, pat)
		else:
			tb._emit(kind, size, pos, col, pat, solid, tag)
	# Yeni kalemde sur, kuleler ve saray _blak_yeni'de: kabuktan yalnız ışıklı pencereler kalıyor, gece sarayın yerinde havada asılı
	# on iki ışık levhası görünüyordu. Eski kalemde kabuğun kendisi görünür
	tb.eski = not SiegeField.yeni_kalem_on
	if tb.eski:
		for part: String in ["wall", "palace", "join"]:
			Blachernae.shell_parts(emit, part)
		World1453.bake(tb.find_children("*", "MeshInstance3D", true, false), tb, Transform3D(Basis.IDENTITY, o), self, "FarBlachernae")
	tb.free()
	# G23 (ek yeri): kara surları yeni kalemle kurulunca Blakherna suru da şehirdeki Blakherna kalemiyle (blak_set; bölüm
	# 30/30o'nun yeni görünüşüyle aynı). Kabuğun katı parçaları yeni sette gizli olduğundan FarBlachernae'ye sur ve köşe
	# kuleleri girmiyordu: kuzey uçta kara surları boşluğa bitiyordu. Çarpışma kabuğun ölçüsünde (sur, iki köşe kulesi).
	if SiegeField.yeni_kalem_on:
		_blak_yeni(o)
	_night.append(bn.build(self))
	# Blakherna surunun Haliç'e inen kısmı (köşeden kıyı suruna)
	var w2 := Props.box(self, Vector3(4.0, 14.0, World1453.HORN_IN_Z + 2.0), Vector3(World1453.HORN_S_X + 2.0, 6.0, World1453.HORN_IN_Z * 0.5), Color.WHITE)
	Props.set_pattern(w2, STONE.darkened(0.1), "ashlar")
	# Surun üstünde savunanlar (ovaya bakar)
	var x := -698.0
	while x < -582.0:
		if rng.randf() < 0.8:
			_wall_men.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(x, Blachernae.WALK_Y, 0.6)))
		x += rng.randf_range(2.8, 4.2)


func _blak_yeni(o: Vector3) -> void:
	var BLAK := load(Blachernae.BLAK_YOL)
	var n := Node3D.new()
	n.name = "FarBlakSur"
	n.position = o
	n.set_meta("no_walk", true)
	add_child(n)
	BLAK.sur(n, -60.0, 60.0, 0, {"tohum_L": 120.0})
	BLAK.korkuluk_dis(n, -60.0, 60.0, 0, 120 * 13)
	var zc := (Blachernae.WALL_Z0 + Blachernae.WALL_Z1) * 0.5
	for i in 2:
		var tx: float = [62.0, -62.0][i]
		BLAK.kule(n, {"cx": tx, "w": 9.0, "zb": zc - 4.5, "zf": zc + 4.5, "zi1": Blachernae.WALL_Z1, "yf": Blachernae.WALK_Y + 0.03,
			"HT": Blachernae.WALL_H + 7.0, "yc": Blachernae.WALL_H + 6.5, "tur": 1, "tohum": 1451 + i * 17, "hasar": 0.5,
			"kapi_z0": Blachernae.WALL_Z0 + 0.4, "kapi_z1": Blachernae.WALL_Z1 - 0.4, "cati": false, "yazit": false,
			"tas": Blachernae.C_STONE}, 0)
	load("res://scripts/world/ist/sur_doku.gd").uygula(n, 0)
	BLAK.birlestir(n, "FarBlakBirlesik")
	# Tekfur Sarayı: bölüm 30'un sarayının sade basamağı, aynı yerde
	var saray := Node3D.new()
	saray.name = "FarBlakSaray"
	n.add_child(saray)
	load(Blachernae.ESER_YOL).palace(saray, 1, night)
	load("res://scripts/world/ist/gorsel_dil.gd").uyumla(saray)
	BLAK.birlestir(saray, "FarBlakSarayBirlesik", 2.0)
	preload("res://scripts/level/savas_alani.gd").pencereler(saray)
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		(c as Node).set_meta("no_walk", true)
	var body := StaticBody3D.new()
	body.name = "FarBlakCarp"
	n.add_child(body)
	# Sur ve köşe kuleleri suyun dibine dek katı (kutu zeminde bitiyordu: Haliç'ten gelen yüzücü duvarın altından içeri geçiyordu)
	var kok := 5.0
	var parca := [[Vector3(120.0, Blachernae.WALL_H + kok, Blachernae.WALL_Z1 - Blachernae.WALL_Z0), Vector3(0.0, (Blachernae.WALL_H - kok) * 0.5, zc)],
		[Vector3(9.0, Blachernae.WALL_H + 7.0 + kok, 9.0), Vector3(62.0, (Blachernae.WALL_H + 7.0 - kok) * 0.5, zc)],
		[Vector3(9.0, Blachernae.WALL_H + 7.0 + kok, 9.0), Vector3(-62.0, (Blachernae.WALL_H + 7.0 - kok) * 0.5, zc)],
		[Vector3(26.0, 16.0, 10.0), Vector3(0.0, 8.0, -21.0)], [Vector3(5.0, 20.0, 5.0), Vector3(-14.4, 10.0, -20.0)], [Vector3(5.0, 20.0, 5.0), Vector3(14.4, 10.0, -20.0)]]
	for pr: Array in parca:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = pr[0]
		cs.shape = bs
		cs.position = pr[1]
		body.add_child(cs)


# ---------------------------------------------------------------- karşı kıyılar

func _far_shores() -> void:
	var d := Dressing.new(391)
	d.chunk = 400.0
	# Boğaz'ın Asya yakası (Khrysopolis/Üsküdar, Khalkedon): kıyı burnun ~400 m karşısında; Marmara'nın güney kıyısı, Adalar
	var af := func(x: float, z: float) -> float: return asia_h(x, z)
	var acf := func(x: float, z: float, y: float, steep: float) -> Color:
		var c := Color("6a7a4a").lerp(Color("7e7a52"), clampf(0.5 + 0.5 * sin(x * 0.007 + z * 0.005), 0.0, 1.0) * 0.5)
		if y < 0.6:
			c = Color("8a7a58")
		return c.darkened(clampf(steep * 0.5, 0.0, 0.25))
	add_child(LowPoly.terrain(-3000.0, 1800.0, -3700.0, -2050.0, 60, 40, af, acf))
	for p: Vector3 in [Vector3(2600.0, 0, -1300.0), Vector3(3100.0, 0, -500.0), Vector3(2900.0, 0, -2100.0)]:
		d.ball(160.0, p + Vector3(0, -120.0, 0), Color("6a7a5a").lerp(Color("8a9aa0"), 0.45), Vector3(1.3, 0.8, 1.0), 10)
	d.build(self)
	# Diplokionion (Beşiktaş): Osmanlı donanması Avrupa kıyısının önünde demirli (Nisan ortasından; 7–12 Nisan sayfalarında
	# henüz yok). Kadırgalar gelişigüzel iki üç sıra, başları akıntıya.
	var si := Landmarks1453.siege_index(self)
	if si < 0 or si >= BolumSirasi.ORDER.find(41):
		var fr := RandomNumberGenerator.new()
		fr.seed = 1452
		var gx: Array = []
		for i in 120:
			if gx.size() >= 18:
				break
			var z := fr.randf_range(-2060.0, -1840.0)
			var shore := World1453.HORN_N_X - (World1453.TIP.z + 40.0 - z) * 0.8
			var x := shore + fr.randf_range(35.0, 120.0)
			if north_surf(x, z) > World1453.SEA_Y - 1.5 or not _free(x, z, 30.0) or z < World1453.asia_z(x) + 40.0:
				continue
			var ok := true
			for t: Transform3D in gx:
				# Kadırga 30 m, başı akıntıya (x boyunca): baş-kıç aralığı bir gemi boyu, yan yana en az 34 m (eskiden 16 m: iç içe)
				var dx := absf(t.origin.x - x)
				var dz := absf(t.origin.z - z)
				if (dx < 62.0 and dz < 14.0) or (dx < 36.0 and dz < 34.0):
					ok = false
			if ok:
				gx.append(Transform3D(Basis(Vector3.UP, deg_to_rad(90.0 + fr.randf_range(-12.0, 12.0))), Vector3(x, World1453.SEA_Y, z)))
		if not gx.is_empty():
			var fm := Scenery.scatter(self, Landmarks1453.ship_mesh("galley_ott"), gx, [], Landmarks1453.ship_material())
			fm.name = "Diplokionion"
			fm.visibility_range_end = 1600.0


## Asya yakası: kıyıdan içeri yükselen tepeler, Üsküdar sırtı
## Asya kıyısı: Boğaz'ın batı (kuzey) ucunda geri çekilir; Avrupa kıyısının tam karşısında 10–40 m'lik bir hendek kalıyordu
static func asia_kiyi(x: float) -> float:
	return minf(World1453.asia_z(x), -2120.0 + 18.0 * sin(x * 0.006) - 230.0 * smoothstep(-1080.0, -1420.0, x))


static func asia_h(x: float, z: float) -> float:
	var d := asia_kiyi(x) - z                 # kıyıdan içeri (+)
	var h := 3.0 + 48.0 * smoothstep(20.0, 700.0, d) * (0.7 + 0.3 * sin(x * 0.005 + 1.1))
	var u: Vector3 = World1453.LANDMARKS["uskudar"]
	h += 10.0 * exp(-(pow((x - u.x) / 160.0, 2.0) + pow((z - u.z) / 120.0, 2.0)))
	return lerpf(-4.0, h, smoothstep(-6.0, 14.0, d))


## Bozdoğan Kemeri'nin tepesi: iki tepe arasındaki en yüksek zeminin üstünde (uzak siluet de bunu kullanır)
static func aqueduct_top() -> float:
	var a: Vector3 = World1453.LANDMARKS["aqueduct_a"]
	var b: Vector3 = World1453.LANDMARKS["aqueduct_b"]
	var gmax := -INF
	var gmin := INF
	for k in 9:
		var gp := a.lerp(b, k / 8.0)
		gmax = maxf(gmax, east_surf(gp.x, gp.z))
		gmin = minf(gmin, east_surf(gp.x, gp.z))
	return gmax + 6.0 + maxf(0.0, 14.0 - (gmax - gmin))


## Uçarak varılan anıtlar (Props ilkelleri: uçuşta katı olur): Havariyun Kilisesi, Bozdoğan Kemeri, Kız Kulesi, Üsküdar
func _monuments() -> void:
	var wall := Color("c89478")
	var lead := Color("7a8594")
	var md := Dressing.new(394)
	md.chunk = 4000.0
	# Havariyun: haç planlı, beş kubbeli (eskiden iki kutu + beş silindir ve top). Haç kolları kiremit beşik çatılı, iki sıra
	# kemerli pencere ve tuğla hatıllı; beş kubbe pencereli kasnaklı (Landmarks1453._dome), doğu kolunun ucunda apsis,
	# batı kolunun önünde narteks; orta kubbede altın haç
	# İstanbul 1453 (IstSehir): yeni Havariyun yerleşince eskisi boş Dressing'e kurulur (çizilmez)
	var md_ist := md
	if "apostles" in IstSehir.replaced(region_name):
		md = Dressing.new(0)
	var ap: Vector3 = World1453.LANDMARKS["apostles"]
	if _free(ap.x, ap.z, 30.0):
		var g := east_surf(ap.x, ap.z) - 0.5
		md.at(Vector3(ap.x, g, ap.z))
		for arm: Vector3 in [Vector3(46, 14, 14), Vector3(14, 14, 46)]:
			md.box(arm, Vector3(0, 7, 0), wall)
			for bh: float in [4.6, 9.6]:
				md.box(arm + Vector3(0.15, -arm.y + 0.4, 0.15), Vector3(0, bh, 0), Landmarks1453.LIGHT)
		md.prism(Vector3(14.6, 4.0, 46.6), Vector3(0, 16.0, 0), Landmarks1453.TILE)
		md.prism(Vector3(14.6, 4.0, 46.6), Vector3(0, 16.0, 0), Landmarks1453.TILE.darkened(0.06), Vector3(0, 90, 0))
		for o: Vector3 in [Vector3.ZERO, Vector3(16, 0, 0), Vector3(-16, 0, 0), Vector3(0, 0, 16), Vector3(0, 0, -16)]:
			var r := 6.0 if o == Vector3.ZERO else 4.8
			Landmarks1453._dome(md, o + Vector3(0, 15.0, 0), r, 4.0, 0.62, o == Vector3.ZERO)
		# Kemerli pencereler: her kolun iki yanında ve ucunda
		for ax in 4:
			var dir := Basis(Vector3.UP, ax * PI * 0.5)
			for k in 3:
				for row: float in [3.4, 8.6]:
					var wp := dir * Vector3(-4.2 + k * 4.2, row, 23.05)
					md.box((dir * Vector3(1.4, 2.6, 0.2)).abs(), wp, DARK_ARCH)
				var sp := dir * Vector3(7.05, 8.6, 11.0 + k * 4.0)
				md.box((dir * Vector3(0.2, 2.6, 1.4)).abs(), sp, DARK_ARCH)
				md.box((dir * Vector3(0.2, 2.6, 1.4)).abs(), dir * Vector3(-7.05, 8.6, 11.0 + k * 4.0), DARK_ARCH)
		Landmarks1453._apse(md, Vector3(23.0, 0, 0), 5.0, 11.0, wall.darkened(0.05))
		md.box(Vector3(6.0, 9.0, 22.0), Vector3(-26.0, 4.5, 0), wall.lightened(0.05))
		md.prism(Vector3(6.4, 2.2, 22.4), Vector3(-26.0, 10.1, 0), Landmarks1453.TILE)
		md.at(Vector3.ZERO)
	md = md_ist
	# Bozdoğan Kemeri: iki katlı kemer dizisi (eskiden kutu ayaklar ve iki düz kuşak). Her gözde iki ayak arasında yarım
	# daire kemer (kemer taşları), üstünde dolgu; alt kat yüksek, üst kat basık; tepede su kanalı ve kapak taşları.
	var a: Vector3 = World1453.LANDMARKS["aqueduct_a"]
	var b: Vector3 = World1453.LANDMARKS["aqueduct_b"]
	var n := int(a.distance_to(b) / 9.0)
	var yaw := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
	var bas := Basis(Vector3.UP, deg_to_rad(yaw))
	var ac := Color("b89a78")
	# Kemerin tepesi iki tepe arasındaki en yüksek zeminin 20 m üstü (eskiden mutlak 20 m: zemin 18–22 m, kemer toprağa
	# gömülüydü); kat hizaları da buna göre
	var top := aqueduct_top()
	var belt := top - 9.0
	var span := a.distance_to(b) / n
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		if not _free(p.x, p.z, 6.0):
			continue
		var g := east_surf(p.x, p.z)
		md.box(Vector3(3.2, top - g + 2.0, 3.0), Vector3(p.x, (top + g) * 0.5 - 1.0, p.z), ac, Vector3(0, yaw, 0))
		if k == n:
			continue
		var q := a.lerp(b, (k + 0.5) / n)
		if not _free(q.x, q.z, 6.0):
			continue
		var gq := east_surf(q.x, q.z)
		var rr := (span - 3.0) * 0.5
		# Alt kat kemeri (üzengisi zeminin 0,55'inde), üst kat kemeri (11 m'den), aralarında dolgu ve kuşak
		for lv: Vector2 in [Vector2(lerpf(gq, belt, 0.55), belt), Vector2(belt + 4.2, top - 0.8)]:
			var spring := lv.x
			for v in 7:
				var aa := PI * (v + 0.5) / 7.0
				var vp := Vector3(q.x, spring + sin(aa) * rr, q.z) + bas * Vector3(0, 0, cos(aa) * rr)
				md.box(Vector3(3.0, 0.9, 1.1), vp, ac.darkened(0.06), Vector3(rad_to_deg(aa) - 90.0, yaw, 0))
			var fill_lo := spring + rr * 0.75
			if lv.y > fill_lo:
				md.box(Vector3(2.9, lv.y - fill_lo, span - 3.0), Vector3(q.x, (lv.y + fill_lo) * 0.5, q.z), ac.darkened(0.03), Vector3(0, yaw, 0))
	var mid := (a + b) * 0.5
	for lvl: float in [belt, top - 0.5]:
		md.box(Vector3(3.4, 1.0 if lvl < top - 2.0 else 1.6, a.distance_to(b) + 3.0), Vector3(mid.x, lvl, mid.z), Color("a88a68"), Vector3(0, yaw, 0))
	md.box(Vector3(3.6, 0.4, a.distance_to(b) + 3.2), Vector3(mid.x, top + 0.5, mid.z), Color("c8b090"), Vector3(0, yaw, 0))
	for sx: float in [-1.0, 1.0]:
		md.box(Vector3(0.5, 0.8, a.distance_to(b) + 3.0), Vector3(mid.x, top + 0.9, mid.z) + bas * Vector3(sx * 1.4, 0, 0), Color("b8a080"), Vector3(0, yaw, 0))
	md.build(self)
	# Kız Kulesi (Damalis): adacık, Bizans burcu (Komnenos dönemi kare kule, mazgallı; kubbeli köşk Osmanlı'dır)
	var dm: Vector3 = World1453.LANDMARKS["damalis"]
	Props.ball(self, 9.0, dm + Vector3(0, -3.0, 0), Color("8a8270"), Vector3(1.3, 0.6, 1.0), 10)
	Props.box(self, Vector3(12, 3, 9), dm + Vector3(0, 0.5, 0), STONE.darkened(0.1))
	Props.box(self, Vector3(5, 16, 5), dm + Vector3(0, 9.0, 0), STONE)
	Props.box(self, Vector3(5.8, 0.8, 5.8), dm + Vector3(0, 17.2, 0), STONE.darkened(0.12))
	for q in 4:
		Props.box(self, Vector3(1.3, 1.3, 1.3), dm + Vector3((q % 2 - 0.5) * 4.4, 18.2, (q / 2 - 0.5) * 4.4), STONE.darkened(0.08))
	# Üsküdar: sırtta evler ve kubbeli kilise
	var u: Vector3 = World1453.LANDMARKS["uskudar"]
	var hl: Array = []
	for i in 160:
		var x := u.x + rng.randf_range(-170.0, 170.0)
		var z := u.z + rng.randf_range(-120.0, 110.0)
		var hyaw := rng.randf_range(-PI, PI)
		var v := rng.randi() % CityHouses.VARIANTS.size()
		if z > World1453.asia_z(x) - 10.0 or Vector2(x - u.x, z - u.z).length() < 16.0:
			continue
		hl.append({"c": Vector2(x, z), "yaw": hyaw, "v": v, "away": Vector2(cos(hyaw), -sin(hyaw))})
	var und := Dressing.new(392)
	CityHouses.build(self, hl, func(px: float, pz: float) -> float:
		return _kaba(2, px, pz), _free, und)
	_night.append(und.build(self))
	# Üsküdar 1453'te Osmanlı köyü: tek küçük mescit (kare taş gövde, kurşun kubbe, kısa minare)
	var ug := asia_surf(u.x, u.z)
	var mw := Color("cbbb9e")
	Props.box(self, Vector3(12, 8, 12), Vector3(u.x, ug + 3.0, u.z), mw)
	Props.cyl(self, 4.4, 1.4, Vector3(u.x, ug + 7.7, u.z), mw.darkened(0.05), Vector3.ZERO, 8)
	Props.ball(self, 4.8, Vector3(u.x, ug + 8.4, u.z), lead, Vector3(1, 0.62, 1), 12)
	var mn := Vector3(u.x + 7.4, ug, u.z - 4.6)
	Props.cyl(self, 0.9, 13.0, mn + Vector3(0, 5.5, 0), mw.lightened(0.05), Vector3.ZERO, 8)
	Props.cyl(self, 1.35, 0.5, mn + Vector3(0, 10.4, 0), mw.darkened(0.1), Vector3.ZERO, 8)
	Props.cyl(self, 1.0, 3.2, mn + Vector3(0, 13.6, 0), lead, Vector3.ZERO, 8, 0.02)
	# Khalkedon (Kadıköy): Üsküdar'ın güneyinde, Marmara'ya bakan kıyıda bir köy daha (Asya yakası ufukta bitmesin)
	var kr := RandomNumberGenerator.new()
	kr.seed = 4531
	var kc := Vector2(380.0, -2300.0)
	# Yalnız uzak katman (CityHouses'un sade kutuları, tek çoklu ağ): köy hep 1 km'den uzakta görülür; tam katmanlar
	# hücre ve örnek başına ayrı düğümdü (~60 çizim)
	var kx: Array = []
	var kcol: Array = []
	var knd := Dressing.new(393)
	knd.chunk = 4000.0
	for i in 130:
		var x := kc.x + kr.randf_range(-190.0, 190.0)
		var z := kc.y + kr.randf_range(-110.0, 110.0)
		var hyaw := kr.randf_range(-PI, PI)
		var v := kr.randi() % CityHouses.VARIANTS.size()
		if z > World1453.asia_z(x) - 14.0 or not _free(x, z, 10.0):
			continue
		var hs := CityHouses.size(v)
		var st := LowPoly.seat(x, z, hs.x * 0.4, hs.z * 0.4, func(px: float, pz: float) -> float: return asia_surf(px, pz))
		var fy := st.x + 0.35 + st.y - 0.12
		kx.append(Transform3D(Basis(Vector3.UP, hyaw) * Basis.from_scale(hs), Vector3(x, fy, z)))
		kcol.append(CityHouses.FAR_COLS[v % CityHouses.FAR_COLS.size()])
		if i % 4 == 0:
			knd.glow(Vector3(0.5, 0.7, 0.5), Vector3(x, fy + 2.3, z), Color("ffc870"))
	if not kx.is_empty():
		var km := Scenery.scatter(self, CityHouses.far_mesh(), kx, kcol, CityHouses._far_material())
		km.name = "Khalkedon"
		km.material_override = null          # malzeme ağın yüzeyinde: gölgelendirici override'ı görünce WorldWalk evleri katı saymaz
	_night.append(knd.build(self))
	var kcy: Array = []
	for i in 70:
		var x := kc.x + kr.randf_range(-230.0, 230.0)
		var z := kc.y + kr.randf_range(-150.0, 120.0)
		if z > World1453.asia_z(x) - 8.0:
			continue
		var sc := kr.randf_range(0.9, 1.4)
		kcy.append(Scenery._t(Vector3(x, asia_surf(x, z) - 0.2, z), Vector3.ZERO, Vector3(sc, sc * 1.2, sc)))
	Scenery.scatter(self, Scenery.cypress_mesh(), kcy)


# ---------------------------------------------------------------- uzak siluet ve suda hayat

var _skyline: MeshInstance3D
var _sync_t := 0.0


func _process(delta: float) -> void:
	_sync_t -= delta
	if _sync_t > 0.0 or _skyline == null:
		return
	_sync_t = 0.5
	_harbor_haze()
	Landmarks1453.skyline_sync(get_world_3d().environment if get_world_3d() else null)
	# Yıkık şehir sahnesi (26, 31o: FallenCity) kendi ufkunu ve Ayasofya'sını kurar: siluet ikinci bir Ayasofya olmasın
	var sc := get_tree().current_scene
	var fallen := false
	if sc:
		for c in sc.get_children():
			if c is FallenCity and (c as Node3D).visible:
				fallen = true
	_skyline.visible = not fallen


## Liman bölgelerinde gündüz pus sınırı (Look'un "fog_cap"ı: geniş manzaralar için): Haliç'in karşı kıyısı, Ayasofya ve
## şehrin yamacı süt beyazı bir perdenin ardında kalmasın. Gece (koyu pus) sınır kalkar.
const HARBOR := ["galata", "horn_chain", "springs", "slipway", "horn_wall_o", "petrion", "horn_bridge", "eyup"]
const HARBOR_FOG := 0.0011
var _we: WorldEnvironment


func _harbor_haze() -> void:
	if not region_name in HARBOR:
		return
	if _we == null or not is_instance_valid(_we):
		var sc := get_tree().current_scene
		var found: Array[Node] = []      # (sahne değişirken boş: "else []" türlü diziye atanamıyor, hata veriyordu)
		if sc:
			found = sc.find_children("*", "WorldEnvironment", true, false)
		if found.is_empty():
			return
		_we = found[0]
	var e := _we.environment
	if e == null:
		return
	var day := e.fog_light_color.get_luminance() >= 0.25
	if day and not _we.has_meta("fog_cap"):
		_we.set_meta("fog_cap", HARBOR_FOG)
		_we.set_meta("fog_cap_horn", true)
		Look.refresh(_we)
	elif not day and _we.has_meta("fog_cap_horn"):
		_we.remove_meta("fog_cap")
		_we.remove_meta("fog_cap_horn")
		Look.refresh(_we)


## Su hayatı: Haliç'te kayıklar ve yelkenli balıkçı tekneleri, Boğaz ağzında iki Osmanlı devriye kadırgası, gündüz
## martı sürüleri. Hepsi gölgelendiricide devinir (elips rotası, sallanma; işlemcide kare işi yok), uzakta çizilmez.
## Deniz savaşı sayfaları (29, 29o, 38o) kendi gemilerini kurar: orada yok. Rotalar bölümün alanından 80 m uzak.
const BOAT_SHADER := """
shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_back;
void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	float a = cd.w + cd.z * TIME;
	vec3 tg = vec3(-sin(a) * cd.x, 0.0, cos(a) * cd.y) * sign(cd.z);
	float yaw = atan(tg.x, tg.z);
	vec3 v = VERTEX;
	v.y += v.x * sin(TIME * 1.1 + cd.w * 3.0) * 0.05 + sin(TIME * 1.3 + cd.w * 5.0) * 0.12;
	float c = cos(yaw);
	float s = sin(yaw);
	VERTEX = vec3(c * v.x + s * v.z, v.y, -s * v.x + c * v.z) + vec3(cos(a) * cd.x, 0.0, sin(a) * cd.y);
	NORMAL = vec3(c * NORMAL.x + s * NORMAL.z, NORMAL.y, -s * NORMAL.x + c * NORMAL.z);
}
void fragment() {
	ALBEDO = COLOR.rgb;
}
"""
static var _boat_mat: ShaderMaterial


func _water_life() -> void:
	var ch := CityLife.chapter_of(self)
	if ch in ["29", "29o", "38o"]:
		return
	var root := Node3D.new()
	root.name = "WaterLife"
	root.set_meta("no_walk", true)
	root.set_meta("soft", true)
	add_child(root)
	if _boat_mat == null:
		var sh := Shader.new()
		sh.code = BOAT_SHADER
		_boat_mat = ShaderMaterial.new()
		_boat_mat.shader = sh
	# [tür, merkez (x, z), yön (derece), yarı eksenler (enine, boyuna), hız m/sn]
	# Haliç'in rotaları zincirin (z −1480) ve zincirin ardındaki gemilerin (z −1460…−1316) içinde değil, onların gerisinde
	var routes := [
		["row", Vector2(-805.0, -1200.0), 0.0, Vector2(20.0, 90.0), 1.4],
		["sail", Vector2(-812.0, -990.0), 0.0, Vector2(28.0, 130.0), 2.2],
		["row", Vector2(-800.0, -760.0), 0.0, Vector2(18.0, 90.0), 1.3],
		["sail", Vector2(-810.0, -560.0), 0.0, Vector2(26.0, 120.0), 2.0],
		["row", Vector2(-795.0, -330.0), 0.0, Vector2(16.0, 90.0), 1.2],
		["sail", Vector2(-120.0, -1500.0), 40.0, Vector2(40.0, 170.0), 2.4],
		["row", Vector2(-240.0, -1440.0), 40.0, Vector2(18.0, 70.0), 1.3],
		["galley", Vector2(-600.0, -1880.0), 90.0, Vector2(45.0, 240.0), 2.6],
		["galley", Vector2(-250.0, -1950.0), 75.0, Vector2(40.0, 240.0), 2.4],
	]
	var wr := RandomNumberGenerator.new()
	wr.seed = 1453529
	var lists := {"row": [], "sail": [], "galley": []}
	var cnt := 0
	for r: Array in routes:
		var kind: String = r[0]
		if night and kind != "row":
			continue          # gece yalnız kayıklar (balıkçılar, nöbetçi kayığı)
		var c: Vector2 = r[1]
		var b := Basis(Vector3.UP, deg_to_rad(r[2]))
		var ax: Vector2 = r[3]
		var ok := true
		for q in 12:
			var a := TAU * q / 12.0
			var p := Vector3(c.x, 0, c.y) + b * Vector3(cos(a) * ax.x, 0, sin(a) * ax.y)
			if not World1453.is_water(p.x, p.z) or not _free(p.x, p.z, 80.0) or World1453.surface_h(p.x, p.z) > World1453.SEA_Y - 1.0:
				ok = false
				break
		if not ok:
			continue
		var per := TAU * sqrt((ax.x * ax.x + ax.y * ax.y) * 0.5)
		var w := TAU * float(r[4]) / per * (1.0 if cnt % 2 == 0 else -1.0)
		lists[kind].append([Transform3D(b, Vector3(c.x, World1453.SEA_Y, c.y)), Color(ax.x, ax.y, w, wr.randf() * TAU)])
		cnt += 1
	for kind: String in lists:
		var items: Array = lists[kind]
		if items.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true          # gl_compatibility: örnek rengi yoksa COLOR siyah gelir
		mm.mesh = Landmarks1453.ship_mesh({"row": "row_w", "sail": "fisher_w", "galley": "galley_ott_w"}[kind])
		mm.instance_count = items.size()
		for i in items.size():
			mm.set_instance_transform(i, items[i][0])
			mm.set_instance_custom_data(i, items[i][1])
			mm.set_instance_color(i, Color.WHITE)
		var mi := MultiMeshInstance3D.new()
		mi.name = "Boats_" + kind
		mi.set_meta("soft", true)             # uçuşta katı olmasın (örneklerin yeri gölgelendiricide)
		mi.multimesh = mm
		mi.material_override = _boat_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lo := Vector3(INF, -2.0, INF)
		var hi := Vector3(-INF, 22.0, -INF)
		for it: Array in items:
			var o: Vector3 = (it[0] as Transform3D).origin
			var rr: float = maxf((it[1] as Color).r, (it[1] as Color).g) + 15.0
			lo = Vector3(minf(lo.x, o.x - rr), lo.y, minf(lo.z, o.z - rr))
			hi = Vector3(maxf(hi.x, o.x + rr), hi.y, maxf(hi.z, o.z + rr))
		mi.custom_aabb = AABB(lo, hi - lo)
		mi.visibility_range_end = 1400.0
		root.add_child(mi)
	if not night:
		var tw: Vector3 = World1453.LANDMARKS["galata_tower"]
		for g: Array in [[Vector3(-800.0, World1453.SEA_Y, -1460.0), 12, 60.0, 24.0], [Vector3(-320.0, World1453.SEA_Y, -1380.0), 9, 45.0, 20.0],
				[Vector3(tw.x, World1453.galata_top(tw) - 30.0, tw.z), 7, 22.0, 36.0], [Vector3(-810.0, World1453.SEA_Y, -820.0), 8, 50.0, 22.0]]:
			Gulls.flock_mm(root, g[0], g[1], g[2], g[3], 40 + root.get_child_count())
