extends RefCounted
## SAVAŞ ALANI: günlerdir dövülen kuşatma toprağının ortak parçaları (class_name YOK; preload ile). Topun çevresi, siper
## ardı ve hendek kıyısı temiz çayır gibi duruyordu (kör eleştirmen: 20o seyir alanı 5/5, batarya 4,5/4). Hepsi tek ağ ya
## da MultiMesh; kişi, gölge ve efekt kısmaz.
##   isik(walls)                       barut ve toz sinmiş kuru gün ışığı (make_day'den SONRA)
##   zemin(kok, topun x-z'si, tohum)   çiğnenmiş toprak, çamur, ağız önünde barut isi, teker izi
##   cukurlar / enkaz / pus            gülle çukurları, kırık kalas + taş serpintisi, yerde sürünen duman

const Zemin := preload("res://scripts/level/zemin.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")


## walls: SurSetSahne / LandWalls (env, moon). guc 0…1
static func isik(walls: Node, guc := 1.0) -> void:
	var we := walls.get("env") as WorldEnvironment
	var gun := walls.get("moon") as DirectionalLight3D
	if we == null or we.environment == null or gun == null:
		return
	var e := we.environment
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	sm.sky_top_color = sm.sky_top_color.lerp(Color("6487ad"), guc)
	sm.sky_horizon_color = sm.sky_horizon_color.lerp(Color("dccfb6"), guc)
	sm.ground_horizon_color = sm.ground_horizon_color.lerp(Color("a89474"), guc)
	e.ambient_light_color = e.ambient_light_color.lerp(Color("c6bfb4"), guc)
	e.ambient_light_energy = lerpf(e.ambient_light_energy, 0.74, guc)
	e.fog_light_color = e.fog_light_color.lerp(Color("cfc0a4"), guc)
	e.fog_density = lerpf(e.fog_density, 0.0046, guc)
	gun.light_color = gun.light_color.lerp(Color("ffe6bc"), guc)
	gun.light_energy = lerpf(gun.light_energy, 1.32, guc)
	gun.rotation_degrees = Vector3(lerpf(gun.rotation_degrees.x, -34.0, guc), gun.rotation_degrees.y, 0)


## Topun çevresi: günlerdir çiğnenen toprak. c: topun x-z'si, namlu -z'ye bakar. Maske bölümün kendi maskesidir (bir çizim
## bile eklemez).
static func zemin(kok: Node, c: Vector2, tohum := 7, yari := Vector2(24, 22)) -> void:
	var a: Dictionary = Zemin._sahne_al(Zemin._kok(kok), Rect2(c - Vector2(60, 60), Vector2(120, 120)))
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	# Çiğnenmiş alan: ortası çıplak, kenarı ota düzensiz karışır
	for i in 260:
		var u := Vector2(rng.randfn(0.0, 0.46), rng.randfn(0.0, 0.46))
		var g := clampf(1.25 - u.length() * 0.75, 0.25, 1.0)
		Zemin.asinma_daire(a, c + u * yari + Vector2(0, 5), rng.randf_range(1.6, 4.6), Zemin.YOL, g * rng.randf_range(0.7, 1.0))
	# Çamur: insan ve kova gidip gelen yerler, küçük küçük
	for i in 230:
		var p := c + Vector2(rng.randfn(0.0, 9.5), rng.randfn(4.0, 7.5))
		Zemin.asinma_daire(a, p, rng.randf_range(0.6, 2.5), Zemin.CAMUR, rng.randf_range(0.45, 0.92))
	# Arabaların ve kızağın getirdiği derin teker izleri: ordugâhtan topa, topun iki yanından
	for yol: Array in [[Vector2(-3.5, 46), Vector2(-4.6, 28), Vector2(-6.4, 14), Vector2(-7.0, 1)], [Vector2(15, 44), Vector2(9.5, 26), Vector2(7.4, 13), Vector2(8.2, -1)],
			[Vector2(-20, 19), Vector2(-7, 17.5), Vector2(6, 18.4), Vector2(22, 17)]]:
		for k in yol.size() - 1:
			var p0: Vector2 = c + yol[k]
			var p1: Vector2 = c + yol[k + 1]
			var yan := (p1 - p0).normalized().orthogonal() * 0.72
			for s: float in [-1.0, 1.0]:
				Zemin.asinma_cizgi(a, p0 + yan * s, p1 + yan * s, 0.34, Zemin.CAMUR, 0.8)
	# Barut isi: ağzın önünde yelpaze, kuyruğun dibinde falya isi
	for i in 26:
		var u := rng.randf()
		Zemin.asinma_daire(a, c + Vector2(rng.randfn(0.0, 0.8 + u * 2.6), -6.5 - u * 7.0), rng.randf_range(0.7, 2.0), Zemin.IS, (1.0 - u * 0.6) * rng.randf_range(0.4, 0.85))
	Zemin.asinma_daire(a, c + Vector2(0.4, 5.6), 1.3, Zemin.IS, 0.45)
	Zemin.asinma_uygula(a)


## Gülle çukurları: [[Vector3 yer, yarıçap], …]; tek çizim
static func cukurlar(parent: Node3D, liste: Array, tohum := 3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var xf: Array = []
	for l: Array in liste:
		var r: float = l[1]
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, r * 0.95, r)), l[0]))
	var mi := Scenery.scatter(parent, Mutfak.cukur_ag(), xf, [], Mutfak.cukur_mat())
	mi.set_meta("no_walk", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Kırık kalas, kıymık ve taş serpintisi. yerler: [[Vector3 orta, yarıçap, kalas sayısı, taş sayısı], …]
static func enkaz(parent: Node3D, yerler: Array, tohum := 5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var kl: Array = []
	var ts: Array = []
	for y: Array in yerler:
		var o: Vector3 = y[0]
		for i in int(y[2]):
			var a := rng.randf() * TAU
			var q := o + Vector3(cos(a), 0, sin(a)) * float(y[1]) * sqrt(rng.randf())
			var uz := rng.randf_range(0.25, 1.5)
			var en := rng.randf_range(0.05, 0.17)
			var ka := rng.randf_range(0.025, 0.06)
			var eg := rng.randf_range(-9.0, 9.0)
			q.y += ka * 0.5 + absf(sin(deg_to_rad(eg))) * uz * 0.5 - 0.012
			kl.append([Mutfak.kalas_xf(Vector3(uz, ka, en), q, Vector3(0, rng.randf() * 360.0, eg)), Color("6e5236").darkened(rng.randf() * 0.4)])
		for i in int(y[3]):
			var a := rng.randf() * TAU
			ts.append([o + Vector3(cos(a), 0, sin(a)) * float(y[1]) * sqrt(rng.randf()), 0.035 + 0.14 * pow(rng.randf(), 2.2), false])
	if not kl.is_empty():
		var m := Mutfak.kalaslar(parent, kl)
		m.set_meta("no_walk", true)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not ts.is_empty():
		Moloz.serp(parent, ts, rng, "Tas_Savas")


## Yerde sürünen barut dumanı ve toz: kutu içinde ağır ağır yelle kayan büyük, soluk puflar. Tek parçacık düğümü.
static func pus(parent: Node3D, orta: Vector3, yari: Vector3, adet := 12, renk := Color(0.86, 0.8, 0.7, 0.2), boy := 3.2, yel := Vector3(0.9, 0.05, 0.25)) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "BarutPusu"
	p.position = orta
	p.amount = adet
	p.lifetime = 16.0
	p.preprocess = 16.0
	p.randomness = 0.6
	p.mesh = Vfx.duman(boy, Color.WHITE)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = yari
	p.direction = yel.normalized()
	p.spread = 14.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = yel.length() * 0.6
	p.initial_velocity_max = yel.length() * 1.3
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.7
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.7, 1.0])
	g.colors = PackedColorArray([Color(renk, 0.0), renk, Color(renk, renk.a * 0.8), Color(renk, 0.0)])
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_to_group("barut_pusu")
	parent.add_child(p)
	return p


## Işıksız malzeme günün saatini bilmez: akşam ve gece dumanı o saatin rengine çeker (yoksa gece ak ak parlar)
static func pus_renk(tree: SceneTree, renk: Color) -> void:
	for p in tree.get_nodes_in_group("barut_pusu"):
		(p as CPUParticles3D).color = renk


## Gece: taşçı çekici, er küreği bırakmış, işin başında oturuyor
static func gece(tree: SceneTree) -> void:
	pus_renk(tree, Color(0.17, 0.2, 0.32, 0.8))
	for n in tree.get_nodes_in_group("topcu_isci"):
		if n is Person:
			(n as Person).set_activity("sit_ground")
		elif n is Soldier:
			(n as Soldier).rig.activity = "sit_ground"


## Hendek dolgusu, dibi ve kıyısı ovanın kendi toprağıyla (Zemin): taş yığını dokusu eğimde mermer damarı gibi uzuyor, kıyı
## açık gri kalas gibi duruyordu. Yalnız malzeme değişir. kok: sur sahnesi
static func hendek(kok: Node) -> void:
	for e: Array in [["HendekToprak", Color("7a6a50")], ["HendekRampa", Color("9a8562")], ["Toprak_HendekKiyi", Color("655a42")]]:
		for m in kok.find_children(e[0], "MeshInstance3D", true, false):
			Zemin.kutu_zemin(m, e[1], "kusatma", {"c_kaya": Color("574a3a")})      # dik yüz açık kaya rengine dönüp beyaz akıntı gibi duruyordu
	# Surlar arası (peribolos), teras ve sur dibi etekleri: uzak arazi malzemesi yakından bulanık kum lekesiydi
	var em: Material = load("res://scripts/world/ist/sur_oturtma_ag.gd").etek_malzeme()
	for m: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
		if m.material_override == em:
			# Sur dibi eteğinin köşe rengi teras zemininden açık: iki etek arasında kalan zemin düz kenarlı koyu bir yama gibi
			# duruyordu. Eteğin ipucu aynı tona indirilir
			var etek := String(m.name).begins_with("SurDibiEtek")
			Zemin.kutu_zemin(m, Color("aca489") if etek else Color("cfc09c"), "kusatma", {"c_kaya": Color("6a5c48")})
	# Hendek dibindeki birikintiler düz gri çokgen levhaydı: kenarı çamura karışan, göğü az yansıtan su
	for m: MultiMeshInstance3D in kok.find_children("*", "MultiMeshInstance3D", true, false):
		var sm := m.material_override as StandardMaterial3D
		if sm and (sm.albedo_color.is_equal_approx(Color("4a4a3e")) or sm.albedo_color.is_equal_approx(Color("4e4a3c"))):
			m.material_override = _birikinti()
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Sur yolunun şehre bakan yanı: kazık ve çift sıra sırık korkuluk (bıçak gibi kesilen kenar), yer yer kopmuş. bos: [[x0, x1], …]
## korkuluksuz yerler (merdiven başı, kule gövdesi). Tek ağ; çarpışması çağıranın.
static func tirabzan(parent: Node3D, x0: float, x1: float, y: float, z: float, bos: Array, tohum := 30) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var l: Array = []
	var once := Vector3.INF
	var x := x0
	while x <= x1:
		var acik := false
		for b: Array in bos:
			acik = acik or (x > float(b[0]) and x < float(b[1]))
		if acik:
			once = Vector3.INF
			x += 0.5
			continue
		var p := Vector3(x + rng.randf_range(-0.08, 0.08), y, z + rng.randf_range(-0.02, 0.02))
		var tepe := p + Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(0.98, 1.1), rng.randf_range(-0.05, 0.04))
		l.append([p - Vector3(0, 0.05, 0), tepe, 0.05])
		if once != Vector3.INF:
			var kopuk := rng.randf() < 0.13
			l.append([once - Vector3(0.12, 0.12, -0.05), (Vector3(p.x - 0.35, y + 0.05, z + 0.3) if kopuk else tepe - Vector3(-0.12, 0.1, -0.05)), 0.036])
			if not kopuk:
				l.append([once - Vector3(0.1, 0.55, -0.05), tepe - Vector3(-0.1, 0.58, -0.05), 0.032])
		once = tepe
		x += 2.0
	Mutfak.direkler(parent, l, Color("6a5138"), tohum).set_meta("no_walk", true)


## Kuşatma gecesi sur yolu (y yürüyüş katı, z0 şehir yanı, z1 korkuluğun iç yüzü): siperin dibinde atılacak taş yığınları, ok
## demetleri, taş sepetleri; şehir yanında oturan yaralı ile yorgun nöbetçi, su veren kişi. orta: oyuncunun durduğu x. Yolun
## ortası (z0 + 1,2 … z1 − 0,9) boş kalır.
static func sur_yolu(parent: Node3D, y: float, z0: float, z1: float, orta := 0.0) -> void:
	var k := Node3D.new()
	k.name = "SurYolu"
	k.set_meta("no_bake", true)
	k.position = Vector3(orta, y, 0)
	parent.add_child(k)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3030
	var ts: Array = []
	for o: Array in [[-1.7, 0.62, 34], [9.2, 0.6, 30], [-9.6, 0.62, 34], [16.0, 0.6, 26]]:      # üst üste yığılmış atma taşı
		for i in int(o[2]):
			var r := float(o[1]) * sqrt(rng.randf())
			var a := rng.randf() * TAU
			ts.append([Vector3(float(o[0]) + cos(a) * r * 1.2, 0.3 * maxf(0.0, 1.0 - r / 0.55) * rng.randf_range(0.6, 1.0), z1 - 0.42 + sin(a) * r * 0.55), rng.randf_range(0.13, 0.26), false])
		Mutfak.kati(k, Vector3(1.1, 0.5, 0.6), Vector3(float(o[0]), 0.25, z1 - 0.4), 0.0)
	Moloz.serp(k, ts, rng, "Tas_Atma", Color(0.62, 0.54, 0.45))      # tozlu taş: ay ışığında buz gibi mavi beyaz parlıyordu
	Mutfak.sepetler(k, [Transform3D(Basis.from_scale(Vector3(0.27, 0.42, 0.27)), Vector3(2.75, 0.21, z1 - 0.36)),
		Transform3D(Basis(Vector3.UP, 1.0) * Basis.from_scale(Vector3(0.25, 0.38, 0.25)), Vector3(3.35, 0.19, z1 - 0.3)),
		Transform3D(Basis.from_scale(Vector3(0.27, 0.42, 0.27)), Vector3(-6.6, 0.21, z1 - 0.34)),
		Transform3D(Basis.from_euler(Vector3(1.5, 0.7, 0)) * Basis.from_scale(Vector3(0.25, 0.44, 0.25)), Vector3(11.6, 0.24, z0 + 0.75))])
	# Sepetlere dik konmuş, duvara yaslanmış ok demetleri
	for d: Array in [[Vector3(2.75, 0.5, z1 - 0.36), 0.1], [Vector3(3.35, 0.46, z1 - 0.3), -0.12], [Vector3(-6.6, 0.5, z1 - 0.34), 0.08]]:
		var b: Node3D = load("res://scripts/level/battle_extras.gd").arrow_bundle(k)
		b.position = d[0]
		b.basis = Basis(Vector3.BACK, float(d[1])) * Basis(Vector3.RIGHT, PI * 0.5)
	# Şehir yanı: oturan yaralı, ona su veren, az ötede sızmış nöbetçi
	_er(k, Color("7a2a24"), "helm", Vector3(3.6, 0, z0 + 0.72), 0.25, "sit_ground")
	_er(k, Color("5a6a7a"), "helm", Vector3(8.0, 0, z0 + 0.72), -0.3, "sit_ground")
	var su := _er(k, Color("5a2a6a"), "helm", Vector3(4.75, 0, z0 + 1.0), -PI * 0.5 + 0.2, "")
	su.set_meta("no_talk", true)
	su.give_tool("bucket")
	lekeler(k, [[Vector3(3.8, 0, z0 + 1.3), 0.34], [Vector3(3.2, 0, z0 + 1.0), 0.2]], Color(0.17, 0.07, 0.05, 0.7), 8)
	enkaz(k, [[Vector3(-1.5, 0, z1 - 1.0), 0.7, 2, 8], [Vector3(9.4, 0, z0 + 0.7), 0.8, 4, 9], [Vector3(-13.5, 0, z0 + 0.8), 0.9, 4, 10]], 31)


## Oyuncunun hemen önündeki savaş artığı: oturan yaralı, başında duran arkadaşı, dökülmüş taş ve tahta, saplanmış ok, kan izi.
## o: ortası (kökün yereli, zemin), yaw: +x'in baktığı yön
static func yakin_artik(parent: Node3D, o: Vector3, yaw := 0.0, tohum := 20) -> void:
	var k := Node3D.new()
	k.name = "YakinArtik"
	k.set_meta("no_bake", true)
	k.position = o
	k.rotation.y = yaw
	parent.add_child(k)
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	# Yaralı kule duvarına yaslı oturur, arkadaşı yanına çömelmiş (kovayla boş duran adam merdivenin ardında kalıyordu)
	_er(k, Color("7a2a24"), "helm", Vector3(0.35, 0, 1.25), -PI * 0.5 + 0.25, "sit_ground").set_meta("no_talk", true)
	_er(k, Color("5a6a7a"), "helm", Vector3(-0.3, 0, 0.55), 0.6, "crouch").set_meta("no_talk", true)
	lekeler(k, [[Vector3(-0.15, 0, 1.35), 0.42], [Vector3(0.2, 0, 0.35), 0.24], [Vector3(-1.4, 0, 0.5), 0.3]], Color(0.17, 0.07, 0.05, 0.75), tohum)
	enkaz(k, [[Vector3(-1.5, 0, 0.1), 1.0, 5, 20], [Vector3(3.6, 0, -0.2), 1.2, 4, 24], [Vector3(0.4, 0, 0.8), 1.6, 3, 16]], tohum)
	var ts: Array = []
	for i in 26:
		ts.append([Vector3(rng.randf_range(-3.4, 4.6), 0, -1.1 + 1.0 * pow(rng.randf(), 1.6)), 0.1 + 0.34 * pow(rng.randf(), 1.8), rng.randf() < 0.3])
	Moloz.serp(k, ts, rng, "Tas_Yakin")
	Mutfak.kalkan(k, Vector3(-0.95, 0.0, 0.75), Vector3(0.2, 0, -1), 1.42)      # düşmüş kalkan, içine iki ok saplı
	saplanmis(k, [Vector3(3.0, 0, 0.7), Vector3(3.3, 0, 0.45), Vector3(3.12, 0, 0.98), Vector3(3.55, 0, 0.8), Vector3(-2.7, 0, 0.7), Vector3(-2.45, 0, 0.4), Vector3(0.2, 0, 1.05)], Vector3(0.1, 0, -0.75), tohum)
	load("res://scripts/level/assault.gd").ok_tarlasi(k, [Vector3(-1.06, 0.075, 1.0), Vector3(-0.9, 0.07, 1.16)], Vector3(0.1, 0, -0.75), tohum + 3, 0.0, 0.0, Vector2(0.05, 0.09))


## Yere saplanmış oklar: noktalar (zemin), yel: uçuşun yatay yönü (duruş ve kırıklar assault.gd ok_tarlasi)
static func saplanmis(parent: Node3D, noktalar: Array, yel: Vector3, tohum := 5) -> void:
	load("res://scripts/level/assault.gd").ok_tarlasi(parent, noktalar, yel, tohum)


## Kuşatılan surun dibi (dış yüz z1, zemin y): itilip düşmüş, kırılmış merdivenler, surdan atılmış taş öbekleri, örme siperler,
## saplanmış ok tarlası, yanan kiriş yığını. bos: dokunulmayacak x'ler (dayalı merdivenlerin önü).
static func sur_dibi(parent: Node3D, y: float, z1: float, x0: float, x1: float, bos: Array, tohum := 31) -> void:
	var k := Node3D.new()
	k.name = "SurDibi"
	k.set_meta("no_bake", true)
	k.position = Vector3(0, y, 0)
	parent.add_child(k)
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var acik := func(x: float) -> bool:
		for b: float in bos:
			if absf(x - b) < 1.5:
				return false
		return true
	var ts: Array = []
	for i in 13:
		var c := Vector3(rng.randf_range(x0, x1), 0, z1 + rng.randf_range(0.9, 3.2))
		for j in rng.randi_range(6, 16):
			var r := 1.3 * sqrt(rng.randf())
			var a := rng.randf() * TAU
			ts.append([c + Vector3(cos(a) * r * 1.4, 0, sin(a) * r * 0.7), 0.1 + 0.42 * pow(rng.randf(), 1.7), rng.randf() < 0.18])
	Moloz.serp(k, ts, rng, "Tas_SurDibi")
	# Düşmüş merdivenler: iki sırık, basamaklar; biri ortadan kırık
	var dl: Array = []
	for m: Array in [[Vector3(-8.2, 0.1, z1 + 6.4), 0.5, 6.4, false], [Vector3(1.2, 0.1, z1 + 5.0), -0.95, 3.6, true], [Vector3(10.2, 0.1, z1 + 7.6), 1.15, 5.6, false], [Vector3(-17.5, 0.1, z1 + 5.4), -0.4, 5.2, true]]:
		var yon := Vector3(cos(float(m[1])), 0, sin(float(m[1])))
		var yan := yon.cross(Vector3.UP) * 0.24
		var o: Vector3 = m[0]
		var uz: float = m[2]
		dl.append([o - yan, o - yan + yon * uz, 0.045])
		dl.append([o + yan, o + yan + yon * (uz * (0.62 if m[3] else 1.0)) + Vector3(0, 0.03, 0), 0.045])
		var s := 0.3
		while s < uz * (0.6 if m[3] else 0.97):
			if rng.randf() > 0.14:
				dl.append([o - yan * 1.15 + yon * s + Vector3(0, 0.05, 0), o + yan * 1.15 + yon * (s + rng.randf_range(-0.05, 0.05)) + Vector3(0, 0.05, 0), 0.024])
			s += 0.36
	Mutfak.direkler(k, dl, Color("6a5138"), tohum).set_meta("no_walk", true)
	var Siper: GDScript = load("res://scripts/level/siper.gd")
	for c: Array in [[-7.6, 11.5, 0.12], [2.4, 13.0, -0.1], [10.4, 12.0, 0.2]]:
		var s: MeshInstance3D = Siper.cit(k, Vector3(float(c[0]), 0, z1 + float(c[1])), 2.3, 1.8, int(absf(float(c[0]))))
		s.rotation.y += PI + float(c[2])
		Mutfak.kati(k, Vector3(2.2, 1.7, 0.4), Vector3(float(c[0]), 0.85, z1 + float(c[1])), rad_to_deg(float(c[2])))
	var np: Array = []
	for q: Vector2 in load("res://scripts/level/assault.gd").kumele(Rect2(x0, z1 + 2.0, x1 - x0, 13.0), 46, rng, 7):
		if acik.call(q.x):
			np.append(Vector3(q.x, 0, q.y))
	saplanmis(k, np, Vector3(0, 0, 0.55), tohum)
	enkaz(k, [[Vector3(-8, 0, z1 + 4.0), 2.4, 8, 14], [Vector3(1.5, 0, z1 + 6.0), 2.2, 7, 12], [Vector3(10, 0, z1 + 5.0), 2.4, 8, 14]], tohum)
	# Yanan yığın: yerdeki tek sıcak odak
	var o2 := Vector3(-0.8, 0, z1 + 9.0)
	var kl: Array = []
	for i in 7:
		var a := TAU * i / 7.0 + rng.randf_range(-0.3, 0.3)
		var dis := o2 + Vector3(cos(a), -0.05, sin(a)) * rng.randf_range(0.7, 1.0)
		var tepe := o2 + Vector3(cos(a) * -0.15, rng.randf_range(0.5, 0.9), sin(a) * -0.15)
		var bx := (tepe - dis).normalized()
		var bz := bx.cross(Vector3.UP).normalized()
		kl.append([Mutfak.kalas_xf(Vector3(dis.distance_to(tepe) * 1.15, 0.1, 0.12), (dis + tepe) * 0.5, Basis(bx, bz.cross(bx), bz)), Color("1e1712")])
	Mutfak.kalaslar(k, kl).set_meta("no_walk", true)
	Mutfak.kati(k, Vector3(1.3, 0.9, 1.3), o2 + Vector3(0, 0.45, 0))
	var f := Vfx.fire(k, o2 + Vector3(0, 0.2, 0), 1.0, Vector3(0.3, 0, 0))
	var l := f.get_meta("light") as OmniLight3D
	l.omni_range = 15.0
	l.omni_attenuation = 1.2
	l.position = Vector3(0, 1.7, 0)


## Saray ile sur arası (Blakherna, gece): çiğnenmiş patikalar, ay ışığında seçilen ot, çalı öbekleri ve birkaç servi; sur yolundan
## aşağı bakınca düz karanlık bir lekeydi. Yalnız görünüş. z: surun iç yüzü (şehir −z'de), cephe: sarayın önü (z);
## merdiven: [ayağı, başı, eni]: patika ayağından başlar, üstünde ot bitmez
static func saray_onu(parent: Node3D, z: float, cephe: float, merdiven: Array) -> void:
	var ma := Vector2(merdiven[0].x, merdiven[0].z)
	var mu := Vector2(merdiven[1].x, merdiven[1].z)
	var ayak := ma + (ma - mu).normalized() * 0.9
	var k := Node3D.new()
	k.name = "SarayOnu"
	k.set_meta("no_bake", true)
	parent.add_child(k)
	var nz := Moloz._nz(303, 0.06)
	# [eni, noktalar]: surun dibi boyunca, merdivenden saray kapısına, kapıdan iki yana
	var yollar: Array = [[1.5, [Vector2(-58, z - 5.2), Vector2(-34, z - 4.4), ayak + Vector2(-1.2, -0.4), Vector2(-8, z - 8.6), Vector2(0, z - 6.6), Vector2(18, z - 5.0), Vector2(38, z - 5.8), Vector2(58, z - 4.6)]],
		[1.9, [ayak, Vector2(-9, z - 10.6), Vector2(-3.0, cephe + 3.4), Vector2(0, cephe + 0.6)]],
		[1.3, [Vector2(0, cephe + 2.2), Vector2(9, cephe + 3.0), Vector2(20, cephe + 1.4), Vector2(30, cephe - 5.0), Vector2(37, cephe - 20.0)]],
		[1.2, [Vector2(-4, cephe + 3.4), Vector2(-15, cephe + 2.2), Vector2(-25, cephe - 2.0), Vector2(-33, cephe - 18.0)]]]
	var hat: Array = []
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for y: Array in yollar:
		var c := Curve2D.new()
		var l: Array = y[1]
		for i in l.size():
			var t: Vector2 = ((l[mini(i + 1, l.size() - 1)] as Vector2) - (l[maxi(i - 1, 0)] as Vector2)) * 0.18
			c.add_point(l[i], -t, t)
		var uz := c.get_baked_length()
		var adet := int(uz / 0.8)
		for i in adet + 1:
			var p := c.sample_baked(uz * i / adet)
			var ileri := (c.sample_baked(minf(uz, uz * i / adet + 0.4)) - c.sample_baked(maxf(0.0, uz * i / adet - 0.4))).normalized()
			var yan := Vector2(-ileri.y, ileri.x)
			var en: float = float(y[0]) * (0.8 + 0.9 * absf(nz.get_noise_2d(p.x * 3.0, p.y * 3.0)))
			hat.append([p, en])
			for q: float in [-1.0, -0.74, 0.0, 0.74, 1.0]:
				var v := p + yan * (q * en + nz.get_noise_2d(p.x * 6.0 + q * 9.0, p.y * 6.0) * 0.5)
				var r := Color("8a7757").darkened(0.12 + 0.3 * absf(nz.get_noise_2d(v.x * 8.0, v.y * 8.0)) + (0.0 if absf(q) > 0.1 else 0.06))
				r.a = (0.0 if absf(q) > 0.9 else 0.9) * smoothstep(0.0, 2.5, minf(uz * i / adet, uz - uz * i / adet) + 0.4)
				st.set_color(r)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(v.x, 0.035, v.y))
		for i in adet:
			for q in 4:
				var a := n + i * 5 + q
				for t: int in [a, a + 5, a + 1, a + 1, a + 5, a + 6]:
					st.add_index(t)
		n += (adet + 1) * 5
	var mi := MeshInstance3D.new()
	mi.name = "Patika"
	mi.mesh = st.commit()
	var m: StandardMaterial3D = Nature._soft(false).duplicate()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	k.add_child(mi)
	var bos := func(x: float, zz: float, pay: float) -> bool:
		if absf(x) < 19.5 and zz < cephe + 1.2 + pay and zz > cephe - 30.0:
			return false      # sarayın kendisi
		if Geometry2D.get_closest_point_to_segment(Vector2(x, zz), ma, mu).distance_to(Vector2(x, zz)) < float(merdiven[2]) * 0.5 + 0.4 + pay:
			return false      # taş merdiven
		for h: Array in hat:
			if (h[0] as Vector2).distance_squared_to(Vector2(x, zz)) < pow(float(h[1]) * 0.7 + pay, 2.0):
				return false
		return true
	var rng := RandomNumberGenerator.new()
	rng.seed = 1204
	var ot: Array = []
	var ot_r: Array = []
	for i in 5200:
		var x := rng.randf_range(-56.0, 56.0)
		var zz := rng.randf_range(cephe - 26.0, z - 0.7)
		if nz.get_noise_2d(x * 1.6, zz * 1.6) + rng.randf_range(-0.35, 0.35) < 0.02 or not bos.call(x, zz, 0.0):
			continue
		var s := rng.randf_range(0.35, 0.95)
		ot.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s * 1.25, s * rng.randf_range(0.7, 1.1), s * 1.25)), Vector3(x, 0, zz)))
		ot_r.append(Color("98a068").lerp(Color("cfc28c"), rng.randf()))
	var om := Scenery.scatter(k, Nature.tuft(), ot, ot_r, Nature.grass_material())
	om.set_meta("no_walk", true)
	var ca: Array = []
	var ca_r: Array = []
	for i in 90:
		var c := Vector2(rng.randf_range(-52.0, 52.0), rng.randf_range(cephe - 24.0, z - 2.5))
		if not bos.call(c.x, c.y, 1.3):
			continue
		for q in rng.randi_range(1, 3):
			var v := c + Vector2(rng.randf_range(-1.1, 1.1), rng.randf_range(-0.9, 0.9)) * float(q > 0)
			if bos.call(v.x, v.y, 0.7):
				ca.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.55, 1.05)), Vector3(v.x, 0, v.y)))
				ca_r.append(Color(1.42, 1.28, 1.2).darkened(rng.randf() * 0.25))
	Scenery.scatter(k, Scenery.AgacKume.ag("cali", 1.3), ca, ca_r).set_meta("no_walk", true)
	var se: Array = []
	for s: Array in [[-23.5, 1.5, 1.0], [-26.0, -3.6, 0.82], [23.0, 2.2, 0.92], [27.2, -6.0, 1.08], [-38.0, 3.0, 0.9], [41.0, 1.0, 1.0]]:
		se.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * float(s[2])), Vector3(float(s[0]), 0, cephe + float(s[1]))))
	Scenery.scatter(k, Scenery.AgacKume.ag("servi", 7.0), se, []).set_meta("no_walk", true)
	# Patikanın kıyısına itilmiş taşlar (kenarı bulanık bir lekeydi)
	var ts: Array = []
	for i in hat.size() - 1:
		var p: Vector2 = hat[i][0]
		var d := (hat[i + 1][0] as Vector2) - p
		if d.length() > 2.0:
			continue
		for q in rng.randi_range(0, 3):
			var v := p + d.normalized().orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0) * float(hat[i][1]) * rng.randf_range(0.8, 1.15) + d * rng.randf()
			ts.append([Vector3(v.x, 0, v.y), 0.05 + 0.17 * pow(rng.randf(), 2.0), rng.randf() < 0.2])
	Moloz.serp(k, ts, rng, "Tas_Patika", Color(0.8, 0.76, 0.7))
	_kapi_onu(k, cephe)


## Saray kapısının önü: iki mızraklı nöbetçi, mangal, boşaltılan erzak kağnısı ve hamalı, duvar dibinde sandık ve çuvallar (bomboştu)
static func _kapi_onu(k: Node3D, cephe: float) -> void:
	for q: Array in [[Vector3(-3.75, 0, cephe + 1.85), 0.2, "5a2a24"], [Vector3(-0.3, 0, cephe + 1.8), -0.25, "3a4a5a"]]:
		var s := _er(k, Color(String(q[2])), "helm", q[0], q[1], "")
		s.set_meta("no_talk", true)
		s.equip("spear")
		s.add_to_group("kapi_nobet")      # gece hücumunda yerlerini iş başındaki figürler alır (blachernae._avlu_yasat)
	Mutfak.demir_mangal(k, Vector3(1.0, 0, cephe + 2.1), 5, 0.9)
	var a := Node3D.new()
	a.name = "ErzakKagnisi"
	a.position = Vector3(6.0, 0, cephe + 5.4)
	a.rotation.y = 2.0
	k.add_child(a)
	GModel.koy(a, "kagni2", Vector3(0, 0, 0.85), 0.0, GModel.gercek_hedef("kagni2", {"kat": "ahsap", "carpan": 0.85}))
	Mutfak.kati(a, Vector3(1.7, 1.3, 2.5), Vector3(0, 0.65, 0))
	for i in 4:
		Mutfak.cuval(a, Vector3([-0.28, 0.3, 0.02, 0.25][i], 0.78, [-0.55, -0.35, 0.35, 0.75][i]), Vector3(0.56, 0.5, 0.46), i * 70.0)
	var h := Person.new({"coat": Color("6a5638"), "pants": Color("3a2e22"), "hat": "", "beard": true, "n": 951})
	h.set_meta("gderi_tip", "osm_isci")      # çuvalcı türsüzdü, eski bebekte kalıyordu
	h.position = Vector3(3.9, 0, cephe + 5.0)
	h.rotation.y = -2.75
	h.set_meta("no_talk", true)
	k.add_child(h)
	h.carry("sack")
	Mutfak.sandik(k, Vector3(2.05, 0, cephe + 0.75), Vector3(0.85, 0.52, 0.55), 6.0)
	Mutfak.sandik(k, Vector3(2.15, 0.52, cephe + 0.72), Vector3(0.6, 0.38, 0.42), -9.0)
	for q: Array in [[Vector3(1.3, 0, cephe + 0.95), 20.0], [Vector3(-6.1, 0, cephe + 0.8), 75.0], [Vector3(-5.5, 0, cephe + 1.0), 130.0]]:
		Mutfak.cuval(k, q[0], Vector3(0.52, 0.66, 0.46), float(q[1]))
	Mutfak.esya(k, "esya/el/esya_testi", Vector3(-6.75, 0, cephe + 0.8), Vector3(0.26, 0.46, 0.26), 60.0)


## Kuşatma setinin ordu yanında nöbet: basamağa çıkmış, sırtın üstünden sura bakan okçular, çömelmiş biri, seti onaran kazıcılar
## (set boydan boya sahipsizdi). xs: dünya x'leri; yerler setin kendi ağından alınır (siege_field "kusatma_seti")
static func set_nobeti(parent: Node3D, xs: Array) -> void:
	var nok: Array = []
	for i in xs.size():
		nok.append([])
	for n: Node in parent.get_tree().get_nodes_in_group("kusatma_seti"):
		var m := n as MeshInstance3D
		if m == null or m.mesh == null or not m.mesh.has_meta("izgara"):
			continue
		for p: Vector3 in m.mesh.get_meta("izgara"):
			var g := m.global_transform * p
			for i in xs.size():
				if absf(g.x - float(xs[i])) < 0.3:
					(nok[i] as Array).append(g)
	for i in xs.size():
		if (nok[i] as Array).is_empty():
			continue
		var tepe := Vector3(0, -INF, 0)
		var dip := INF
		for g: Vector3 in nok[i]:
			dip = minf(dip, g.y)
			if g.y > tepe.y:
				tepe = g
		var kaz := i % 4 == 2
		var ist := dip + 0.12 if kaz else maxf(dip, tepe.y - 1.02)
		var yer := tepe
		for g: Vector3 in nok[i]:
			if g.z > tepe.z and (absf(g.y - ist) < absf(yer.y - ist) or yer == tepe):
				yer = g
		if yer == tepe:
			continue
		var s := _er(parent, [Color("8a3a2a"), Color("3a5a8a"), Color("6a5a3a"), Color("4a6a3a")][i % 4], ["azap", "bork", "azap", "turban"][i % 4],
			parent.to_local(yer - Vector3(0, 0.05, 0)), PI + [0.25, -0.3, 0.1, 0.0][i % 4], ["", "", "dig", "crouch"][i % 4])
		s.set_meta("no_talk", true)
		if kaz:
			s.give_tool("shovel")
		elif i % 4 != 3:
			s.equip("bow")


## Hendek iç duvarının dibine yığılmış döküntü: gediğin iki yanında dudağa dek çıkan geniş moloz yamacı, uzakta duvar dibinde
## irili ufaklı koniler; gediğin önünde yıkılmış alçak ön duvarın iki ucuna yaslanan yığınlar. Yoksa hendeğin iç yüzü boydan boya
## cetvelle çizilmiş karanlık bir bant, rampanın üst yarısı da kutu gibi kesik duruyordu. Tek ağ, kendi çarpışmasıyla;
## yüksekliği SurSet.zemin_y de bilir (dokuntu_y). ts: taş serpmesine eklenir.
static func _dokuntu(kok: Node3D, sur, rng: RandomNumberGenerator, ts: Array) -> void:
	var zh: float = sur.hendek_z0()
	var dudak: float = sur.teras_y()
	var dip: float = sur.hendek_dip_y()
	var MD := dudak - dip
	var nz := Moloz._nz(91, 0.11)
	var ADIM := 0.6
	var X0 := -42.0
	var n := int(84.0 / ADIM)
	var koni: Array = []
	var cx := X0
	while cx < 42.0:
		var kh := MD * rng.randf_range(0.12, 0.42)
		koni.append([cx, kh, kh * rng.randf_range(1.8, 2.8) + 2.8])
		cx += rng.randf_range(3.0, 7.0)
	var hs := PackedFloat32Array()
	for i in n + 1:
		var x := X0 + i * ADIM
		var h := 1.55 + 1.5 * nz.get_noise_2d(x * 2.0, 3.0) + 0.5 * nz.get_noise_2d(x * 7.0, 15.0)      # duvar dibi hiçbir yerde cetvel gibi bitmesin
		for k: Array in koni:
			h = maxf(h, float(k[1]) * (1.0 - smoothstep(0.0, 1.0, absf(x - float(k[0])) / float(k[2]))))
		h = maxf(h, MD * 1.02 - maxf(0.0, absf(x) - 8.3) * 0.74 + nz.get_noise_2d(x * 3.0, 40.0) * 1.5 * smoothstep(7.4, 10.0, absf(x)))
		hs.append(minf(h, MD))
	var boy := func(h: float) -> float: return h * 0.95 + 0.5
	var y_al := func(x: float, z: float) -> float:
		var fi := (x - X0) / ADIM
		if fi < 0.0 or fi >= float(n) or z < zh:
			return -INF
		var i := int(fi)
		var h := lerpf(hs[i], hs[i + 1], fi - i)
		var t := (z - zh) / float(boy.call(h))
		return dip + h * pow(1.0 - t, 1.15) if t < 1.0 else -INF
	sur.dokuntu_y = y_al
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var SIRA := 11
	for i in n + 1:
		var x := X0 + i * ADIM
		var h := hs[i]
		var ust := h > MD - 0.5
		for j in SIRA + 2:
			var p: Vector3
			var oluk := 0.0
			if j < 2:      # dudağın üstüne taşan kısım: kapak taşının düz çizgisini örter
				p = Vector3(x, dudak - 0.12 if j == 0 else dudak + 0.27 + nz.get_noise_2d(x * 9.0, 7.0) * 0.12, zh - (1.5 if j == 0 else 0.75)) if ust else Vector3(x, dip + h, zh - 0.05)
			else:
				var t := float(j - 2) / (SIRA - 1)
				p = Vector3(x + nz.get_noise_2d(x * 8.0, t * 60.0) * 0.4, dip - 0.18 + (h + 0.18) * pow(1.0 - t, 1.15), zh - 0.05 + float(boy.call(h)) * t)
				p.y += (nz.get_noise_2d(x * 12.0, p.z * 12.0) * 0.55 + nz.get_noise_2d(x * 4.0, p.z * 4.0) * 0.5) * sin(t * PI) * clampf(h / 2.0, 0.2, 1.0)
				p.z += nz.get_noise_2d(x * 5.0, 80.0) * 0.8 * t
				# yağmurun ve kayan taşın açtığı oluklar: yamaç tek kalıptan çıkmış düz koni gibi inmesin
				oluk = 1.0 - minf(1.0, absf(nz.get_noise_2d(x * 6.5 + t * 5.0, 200.0 + t * 7.0)) * 3.2)
				p.y -= oluk * 0.5 * sin(t * PI) * clampf(h / 2.0, 0.15, 1.0)
				# basamak basamak akmış moloz (yamaç pürüzsüz koni gibi iniyordu)
				var bf := fposmod(p.y - dip, 0.85) / 0.85
				p.y += (smoothstep(0.22, 0.78, bf) - bf) * 0.68 * sin(t * PI) * clampf(h / 2.0, 0.2, 1.0)
				if ust and j == 2:
					p.y = dudak + 0.19
			var ton := clampf(0.86 - 0.3 * oluk + 0.45 * nz.get_noise_2d(p.x * 6.0, p.z * 6.0 + 300.0), 0.5, 1.08)
			st.set_color(Color(ton, ton, ton))
			st.add_vertex(p)
	var en := SIRA + 2
	for i in n:
		for j in en - 1:
			var a := i * en + j
			for q: int in [a, a + en, a + en + 1, a, a + en + 1, a + 1]:
				st.add_index(q)
	# yıkık ön duvar uçlarına yaslanan yığınlar
	var taban := (n + 1) * en
	for g: Dictionary in sur.gecisler():
		if String(g["tur"]) != "dolgu" or absf(float(g["x"])) > 3.0:
			continue
		for s: float in [-1.0, 1.0]:
			var xe: float = float(g["x"]) + s * (float(g["en"]) + 0.6) * 0.5
			for u in 8:
				for k in 23:
					var a := TAU * k / 22.0
					var r := u / 7.0
					var v := Vector3(cos(a) * r * (3.6 if cos(a) * s > 0.0 else 2.1), 0, sin(a) * r * (1.9 if sin(a) > 0.0 else 2.4))
					v *= 1.0 + 0.35 * r * nz.get_noise_2d(cos(a) * 14.0 + s * 30.0, sin(a) * 14.0)
					v.y = 1.7 * pow(maxf(cos(r * PI * 0.5), 0.0), 0.8) + (nz.get_noise_2d(v.x * 9.0 + s * 50.0, v.z * 9.0) * 0.5 + nz.get_noise_2d(v.x * 26.0, v.z * 26.0 + s * 9.0) * 0.3) * (1.0 - r) - 0.12 * r      # tepesi basık (sivri külahtı)
					v += Vector3(xe + s * 0.35, dudak, zh - 1.35)
					if v.z > zh:      # dudaktan taşan etek yamaca iner (hendeğin üstünde sivri bir saçak gibi asılı kalıyordu)
						v.y = minf(v.y, maxf(y_al.call(v.x, v.z), dip) - 0.06)
					var ton := clampf(0.86 + 0.5 * nz.get_noise_2d(v.x * 6.0, v.z * 6.0 + 300.0), 0.55, 1.08)
					st.set_color(Color(ton, ton, ton))
					st.add_vertex(v)
			for u in 7:
				for k in 22:
					var a := taban + u * 23 + k
					for q: int in [a, a + 23, a + 24, a, a + 24, a + 1]:
						st.add_index(q)
			taban += 8 * 23
			for i in 40:
				var a := rng.randf() * TAU
				var r := sqrt(rng.randf()) * 0.95
				ts.append([Vector3(xe + s * 0.35 + cos(a) * r * 2.2, dudak + 1.7 * pow(cos(r * PI * 0.5), 0.8) - 0.12, zh - 1.35 + sin(a) * r * 1.3), 0.12 + 0.62 * pow(rng.randf(), 1.8), rng.randf() < 0.2])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Toprak_HendekDokuntu"
	mi.mesh = st.commit()
	Zemin.kutu_zemin(mi, Color("634c36"), "kusatma", {"c_kaya": Color("574a3a")})
	mi.set_meta("no_walk", true)
	kok.add_child(mi)
	var govde := StaticBody3D.new()
	govde.name = "Toprak_HendekDokuntu_Carp"
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(mi.mesh.get_faces())
	cs.shape = sh
	govde.add_child(cs)
	kok.add_child(govde)
	for i in 210:      # yamacın taşları: iriler dibe yuvarlanmış
		var x := rng.randf_range(-30.0, 30.0) if i % 3 else rng.randf_range(5.0, 14.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		var oy := floorf(x / 2.9)      # eşit aralıklı konfeti değil: oluklarda ve dipte öbek öbek
		x = lerpf(x, (oy + 0.5) * 2.9 + nz.get_noise_2d(oy * 31.0, 5.0) * 2.4, 0.7)
		var h := hs[clampi(int((x - X0) / ADIM), 0, n)]
		var t := pow(rng.randf(), 0.6)
		var z := zh + float(boy.call(h)) * t * 1.08
		var y: float = maxf(y_al.call(x, z), dip)
		ts.append([Vector3(x, y - 0.03, z), rng.randf_range(0.06, 0.2) + 0.6 * t * pow(rng.randf(), 2.4), rng.randf() < 0.22])


## Yamacın iri yıkıntısı: surdan kopmuş, yarısı gömülü duvar parçaları (sıra taş + tuğla hatıl), topraktan çıkan hatıl kirişleri;
## moloz ayağından ovaya saçılan taş ve çamurlu geçiş (yığın düz zeminde bıçakla kesilmiş gibi bitiyordu).
## dolu: hendek dolgusunun üstü yol (askerler koşar): ortası boş kalır.
static func _yikinti(kok: Node3D, sur, yy: Callable, dolu: bool, rng: RandomNumberGenerator, ts: Array, kl: Array) -> void:
	var zh: float = sur.hendek_z0()
	# [x, hendek dudağından uzaklık, ölçek, yaw, arkaya yatış, yana yatış, yüzeyin üstünde kalan]
	var pr: Array = [[-7.6, 3.6, 1.15, 0.5, -0.95, 0.22, 0.12], [9.4, 3.0, 1.3, -0.35, -0.7, -0.3, 0.1], [-12.4, 2.6, 0.95, 0.9, -1.2, 0.1, 0.1],
		[13.4, 3.4, 1.05, -0.8, -1.05, 0.35, 0.08], [7.0, 6.4, 0.9, 0.2, -1.25, 0.4, 0.05], [-9.8, 6.8, 1.0, -0.5, -0.5, 0.5, 0.0], [-5.6, 0.9, 0.8, 1.1, -0.8, -0.2, 0.1]]
	if not dolu:
		pr.append_array([[-3.2, 7.6, 1.0, 0.35, -1.1, 0.15, 0.06], [3.7, 5.2, 0.85, -0.6, -0.75, 0.3, 0.08], [2.6, 12.0, 1.2, 0.8, -1.15, -0.2, 0.0],
			[-5.4, 13.2, 1.05, -0.3, -0.85, -0.35, 0.05], [6.6, 14.6, 1.1, 0.5, -1.3, 0.2, 0.02], [-9.6, 15.4, 0.9, 1.3, -0.95, 0.3, 0.05]])
	# Rampanın ön yüzünü bölen iri sur parçaları: yüzü ovaya dönük, çoğu gömülü (yolun iki yanında, aynı üç ağdan)
	pr.append_array([[-3.7, 1.6, 1.45, 0.14, -0.62, 0.1, -0.12], [3.9, -2.6, 1.35, -0.22, -0.5, -0.16, -0.16]])
	if not dolu:
		pr.append_array([[4.3, 8.6, 1.55, -0.16, -0.66, 0.12, -0.14], [-4.0, 5.0, 1.3, 0.3, -0.72, -0.2, -0.1], [-3.3, 10.6, 1.2, -0.25, -0.8, 0.24, -0.08]])
	var xf: Array = []
	for d: Array in pr:
		var p := Vector3(float(d[0]), 0, zh + float(d[1]))
		p.y = yy.call(p.x, p.z) + float(d[6])
		var k: float = d[2]
		var tur := Moloz.parca_turu(xf.size())
		# Duruşları da ayrı: kimi yan devrilmiş, kimi baş aşağı saplanmış
		var don: float = [0.0, 0.0, 0.5, 1.35, 0.0, -0.3, 2.9, 0.0, -1.2][xf.size() % 9]
		xf.append(Transform3D(Basis(Vector3.UP, float(d[3])) * Basis(Vector3.RIGHT, float(d[4])) * Basis(Vector3.BACK, float(d[5]) + don) * Basis.from_scale(Vector3.ONE * k), p))
		Mutfak.kati(kok, Vector3(minf(1.7, float(Moloz.PARCA[tur][1]) * 0.75), 0.7, 0.9) * k, p, rad_to_deg(float(d[3])))
		for i in 9:      # dibinde kendi kırıkları
			var a := rng.randf() * TAU
			var q := p + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.9, 1.9) * k
			q.y = yy.call(q.x, q.z)
			if absf(q.y - p.y) < 1.4:
				ts.append([q, rng.randf_range(0.12, 0.42), rng.randf() < 0.4])
	Moloz.parcalar(kok, xf)
	for d: Array in ([[-8.6, 2.2, 3.9, 0.7, 0.42], [6.2, 3.4, 4.4, -0.35, 0.3], [11.4, 2.4, 3.4, 2.2, 0.5], [-11.0, 5.0, 3.6, 2.7, 0.16], [8.4, 8.6, 3.8, 0.9, 0.1]] if dolu else
			[[-8.6, 2.2, 3.9, 0.7, 0.42], [6.2, 3.4, 4.4, -0.35, 0.3], [11.4, 2.4, 3.4, 2.2, 0.5], [-11.0, 5.0, 3.6, 2.7, 0.16], [8.4, 8.6, 3.8, 0.9, 0.1],
			[-2.2, 10.2, 4.2, 0.4, 0.14], [1.2, 6.8, 3.2, 2.5, 0.34], [-6.8, 9.8, 3.5, 1.5, 0.22], [4.6, 11.0, 4.0, 1.9, 0.06]]):
		var yon := Vector3(cos(float(d[3])), float(d[4]), sin(float(d[3]))).normalized()
		var dip := Vector3(float(d[0]), 0, zh + float(d[1]))
		dip.y = yy.call(dip.x, dip.z) - 0.35
		var uz: float = d[2]
		var bz := yon.cross(Vector3.UP).normalized()
		kl.append([Mutfak.kalas_xf(Vector3(uz, rng.randf_range(0.17, 0.23), rng.randf_range(0.2, 0.26)), dip + yon * uz * 0.42, Basis(yon, bz.cross(yon), bz)), Color("463524").darkened(rng.randf() * 0.4)])
	# Moloz ayağı: yığın yüksekliği sıfırlanan çizginin iki yanı
	var kab := func(x: float, z: float) -> float: return float(yy.call(x, z)) - float(sur._taban(z))
	var icte := func(x: float, z: float, uzak: float) -> float:      # yığına uzaklık (yoksa INF)
		var s := 0.5
		while s <= uzak:
			if float(kab.call(x - signf(x) * s, z - s * 0.6)) > 0.12 or float(kab.call(x, z - s)) > 0.12:
				return s
			s += 0.5
		return INF
	var n := 0
	for i in 2600:
		if n >= 260:
			break
		var x := rng.randf_range(-19.0, 19.0)
		var z := rng.randf_range(zh + 1.0, sur.hendek_z1() + 6.0)
		if (dolu and absf(x) < 5.5) or float(kab.call(x, z)) > 0.05:
			continue
		var u: float = icte.call(x, z, 4.5)
		if u > 4.5 or rng.randf() < u / 5.5:
			continue
		n += 1
		ts.append([Vector3(x, yy.call(x, z), z), (0.07 + 0.42 * pow(rng.randf(), 2.4)) * lerpf(1.0, 0.6, u / 4.5), rng.randf() < 0.25])
	Nature.ground_detail(kok, Rect2(-18.0, zh + 1.5, 36.0, 24.0), "camp_mud", 1.3, 77, yy, func(x: float, z: float) -> bool:
		if dolu and absf(x) < 5.0:
			return false
		var k: float = kab.call(x, z)
		return k < 0.32 if k > 0.03 else float(icte.call(x, z, 1.5)) <= 1.5)


## Gedikten hendeğe inen moloz yolunun üstü: yarısı gömülü kalaslar, devrilmiş toprak sepetleri, saplanmış oklar, dudakta
## ve sur dibinde dökülmüş iri taşlar. ates: gediğin yanında yanan kiriş yığını (gece odağı; gölgesiz tek ışık).
static func rampa(walls: Node3D, ates := false, tohum := 22) -> void:
	var sur = walls.get("sur")
	if sur == null or sur.eski_mi or (sur._moloz as Array).is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var kok := Node3D.new()
	kok.name = "RampaDokuntusu"
	walls.add_child(kok)
	var zs: float = sur.dis_sur_z1()
	var zh: float = sur.hendek_z0()
	# 22o'da hendek dolgusu gece kurulur: sur.dolgu_y onu baştan var sayar (kalas ve sepetler hendeğin üstünde havada kalıyordu)
	var dolu := float(walls.get("dolgu")) > 0.5 if walls.get("dolgu") != null else true
	var yy := func(x: float, z: float) -> float:
		var y: float = maxf(sur._moloz_ust(x, z), sur._taban(z))
		if dolu:
			return maxf(y, sur.dolgu_y(x, z))
		return maxf(y, sur.dokuntu_y.call(x, z)) if sur.dokuntu_y.is_valid() else y
	var yer := func(z0: float, z1: float, x0: float, x1: float) -> Vector3:
		var x := rng.randf_range(x0, x1) * (1.0 if rng.randf() < 0.5 else -1.0)
		var z := rng.randf_range(z0, z1)
		if absf(z - zh) < 0.8:
			z = zh + 1.2
		return Vector3(x, yy.call(x, z), z)
	var ts: Array = []
	_dokuntu(kok, sur, rng, ts)
	var kl: Array = []
	_yikinti(kok, sur, yy, dolu, rng, ts, kl)
	for i in 15:
		var p: Vector3 = yer.call(zs + 1.0, zh + 10.0, 1.2, 4.4)
		var yon := Vector3(cos(rng.randf() * TAU), 0, sin(rng.randf() * TAU)).normalized()
		var uz := rng.randf_range(0.7, 2.6)
		var u := p + yon * uz * 0.5
		var v := p - yon * uz * 0.5
		if (u.z - zh) * (v.z - zh) < 0.0:
			continue
		u.y = yy.call(u.x, u.z) + rng.randf_range(-0.03, 0.05)
		v.y = yy.call(v.x, v.z) + rng.randf_range(-0.16, 0.03)
		if absf(u.y - v.y) > uz * 0.75:
			continue
		var bx := (u - v).normalized()
		var bz := bx.cross(Vector3.UP).normalized()
		kl.append([Mutfak.kalas_xf(Vector3(uz, rng.randf_range(0.04, 0.09), rng.randf_range(0.1, 0.22)), (u + v) * 0.5 + Vector3(0, 0.03, 0),
			Basis(bx, bz.cross(bx), bz)), Color("5e4830").darkened(rng.randf() * 0.45)])
	# Dudakta ve dış surun dibinde dökülmüş iri taşlar: üst rampayla alt rampanın birleştiği çizgi molozla örtülür
	for i in 46:
		var x := rng.randf_range(1.3, 5.6) * (1.0 if rng.randf() < 0.5 else -1.0)
		var z := zh + (rng.randf_range(-1.3, -0.1) if i % 3 else rng.randf_range(0.5, 1.8))
		if z < zh - 0.85 and not sur._gecis_onunde(x, 0.0):
			z = zh - 0.5      # alçak ön duvarın içine girmesin
		ts.append([Vector3(x, yy.call(x, z), z), rng.randf_range(0.16, 0.62), rng.randf() < 0.25])
	for i in 40:
		var x := rng.randf_range(4.0, 12.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		var z := zs + 0.35 + 2.6 * pow(rng.randf(), 1.8)
		ts.append([Vector3(x, yy.call(x, z), z), 0.1 + 0.55 * pow(rng.randf(), 1.7), rng.randf() < 0.3])
	Moloz.serp(kok, ts, rng, "Tas_Rampa", Color(0.74, 0.66, 0.56))      # tozlu: beyaz taşlar yamaçta kâğıt gibi parlıyordu
	var sp: Array = []
	for i in 6:
		var p: Vector3 = yer.call(zs + 2.0, zh + 8.0, 1.6, 4.2)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(1.2, 1.5))
		sp.append(Transform3D(b * Basis.from_scale(Vector3(0.3, 0.52, 0.3)), p + Vector3(0, 0.2, 0)))
	Mutfak.sepetler(kok, sp)
	var ok: Array = []
	for i in 7:      # surdan ovaya: birkaç öbek, birkaçı tek
		var o: Vector3 = yer.call(zs + 1.5, zh + 9.0, 0.3, 4.4)
		for j in [6, 1, 4, 2, 7, 1, 3][i]:
			var q := o + Vector3(rng.randfn(0.0, 0.34), 0, rng.randfn(0.0, 0.6)) * float(j > 0)
			if absf(q.z - zh) > 0.8 and q.z > zs + 0.8:
				q.y = yy.call(q.x, q.z)
				ok.append(q)
	saplanmis(kok, ok, Vector3(0, 0, 1), 16)
	if ates:
		var o := Vector3(-3.1, 0, zs + 1.1)
		o.y = yy.call(o.x, o.z)
		for i in 7:
			var a := TAU * i / 7.0 + rng.randf_range(-0.3, 0.3)
			var dis := o + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.8, 1.1)
			dis.y = yy.call(dis.x, dis.z) - 0.05
			var tepe := o + Vector3(cos(a) * -0.15, rng.randf_range(0.6, 1.0), sin(a) * -0.15)
			var bx := (tepe - dis).normalized()
			var bz := bx.cross(Vector3.UP).normalized()
			kl.append([Mutfak.kalas_xf(Vector3(dis.distance_to(tepe) * 1.15, 0.1, 0.13), (dis + tepe) * 0.5, Basis(bx, bz.cross(bx), bz)), Color("1e1712")])
		var f := Vfx.fire(kok, o + Vector3(0, 0.25, 0), 1.25, Vector3(0.35, 0, 0.1))
		var l := f.get_meta("light") as OmniLight3D
		l.omni_range = 17.0
		l.omni_attenuation = 1.35
		l.position = Vector3(0.6, 1.9, 1.6)
		# Ateşin ışığında çalışanlar: gediğe toprak ve taş çeken iki er, iki kazıcı, siperlenmiş gözcü (yamaç ıssızdı; yol ortası |x| < 2,6 boş)
		for q: Array in [[Vector3(-4.7, 0, zs + 3.4), 2.4, "dig", "8a6a4a", "azap"], [Vector3(3.7, 0, zs + 2.7), -2.6, "dig", "6a3a2a", "azap"], [Vector3(-3.9, 0, zs + 6.2), PI - 0.3, "", "5a6a3a", "turban"],
				[Vector3(4.2, 0, zs + 5.4), PI + 0.35, "", "8a3a2a", "azap"], [Vector3(3.1, 0, zs + 1.2), PI, "crouch", "3a5a8a", "bork"]]:
			var p: Vector3 = q[0]
			if absf(p.z - zh) < 0.8:
				p.z = zh - 0.9
			p.y = yy.call(p.x, p.z) - 0.03
			if q[2] == "":
				var h := Person.new({"coat": Color(String(q[3])), "pants": Color("4a3a2a"), "hat": q[4], "mustache": true, "n": 740 + int(p.x)})
				h.set_meta("no_talk", true)
				h.set_meta("gderi_tip", "osm_asker")
				h.position = p
				h.rotation.y = q[1]
				kok.add_child(h)
				h.carry("earth")
				continue
			var s := _er(kok, Color(String(q[3])), q[4], p, q[1], q[2])
			s.set_meta("no_talk", true)
			if q[2] == "dig":
				s.give_tool("shovel")
	if not kl.is_empty():
		Mutfak.kalaslar(kok, kl).set_meta("no_walk", true)


static var _su: ShaderMaterial
static func _birikinti() -> ShaderMaterial:
	if _su == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode depth_draw_never, specular_disabled;
varying float ust;
varying vec2 l;
varying vec2 w;
float h21(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float gn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	l = VERTEX.xz;
	ust = NORMAL.y;      // ağ yassı bir silindir: yalnız üst yüzü su
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	float r = length(l) * 2.0;
	float n = gn(w * 0.9) * 0.6 + gn(w * 2.7) * 0.4;
	float k = smoothstep(0.92, 0.55, r + (n - 0.5) * 0.6);
	float ic = smoothstep(0.62, 0.35, r + (n - 0.5) * 0.6);
	vec3 camur = vec3(0.085, 0.066, 0.046);
	vec3 su = vec3(0.046, 0.046, 0.042);
	ALBEDO = mix(camur, su, ic);
	// Göğün solgun yansıması elle: motorun yansıması gece bembeyaz bir levha gibi patlıyordu
	float yat = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO += vec3(0.10, 0.12, 0.15) * yat * ic;
	ROUGHNESS = 0.9;
	SPECULAR = 0.0;
	ALPHA = k * mix(0.75, 0.93, ic) * step(0.5, ust);
}
"""
		_su = ShaderMaterial.new()
		_su.shader = sh
	return _su


## Havada savrulan tek toprak keseği ya da taş (beş köşeli düz top değil: Moloz'un kırık taş ağı). Çağıran uçurur, siler.
static func kesek(parent: Node3D, r: float, renk := Color("5a4630")) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Moloz.taslar()[randi() % 4]
	var m: StandardMaterial3D = _kesek_mat.get(renk)
	if m == null:
		m = Moloz.tas_mat().duplicate()
		m.albedo_color = renk
		_kesek_mat[renk] = m
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.basis = Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, 0)).scaled(Vector3(1.0, 0.8, 0.9) * r * 2.0)
	return mi


## Gece ışıklı Bizans penceresi: alçı kafese oturmuş küçük yuvarlak camlar, arkada mum ışığı (düz beyaz levha gibi parlıyordu).
## Desen dünya konumundan: birleşik ağda UV istemez.
static var _cam: ShaderMaterial
static func gece_cami() -> ShaderMaterial:
	if _cam == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 wp;
varying vec3 wn;
float h21(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	// Alçı kafes 5 cm kalın, camlar arkasında: göz yana kaydıkça deliğin yan yüzü görünür
	vec3 V = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	bool yan = abs(wn.x) > 0.6;
	float vn = max(abs(dot(V, wn)), 0.3);
	vec2 p = vec2(yan ? wp.z : wp.x, wp.y);
	vec2 kay = -vec2(yan ? V.z : V.x, V.y) / vn * 0.05;
	vec2 u = p / 0.17;
	u.x += 0.5 * mod(floor(u.y), 2.0);
	vec2 c = floor(u);
	vec2 f = (fract(u) - 0.5) * 0.17;
	float r = length(f);
	float ra = length(f + kay);
	float w = fwidth(u.x) * 0.17 + 0.002;
	float on = 1.0 - smoothstep(0.068 - w, 0.068 + w, r);
	float cam = on * (1.0 - smoothstep(0.066 - w, 0.066 + w, ra));
	float t = h21(c);
	float t2 = h21(c + 17.0);
	// İçerideki kandil: pencereden pencereye başka yerde, başka güçte
	vec2 pn = vec2(floor(p.x / 4.0), floor((p.y - 5.4) / 5.2));
	float hp = h21(pn + 3.0);
	vec2 kd = p - vec2(pn.x * 4.0 + 2.0 + (hp - 0.5) * 0.9, 5.4 + pn.y * 5.2 + 1.9 + 0.7 * h21(pn + 9.0));
	float isik = (0.16 + 0.95 * exp(-dot(kd, kd) / 0.55)) * (0.5 + 0.5 * h21(pn + 31.0));
	isik *= 0.93 + 0.07 * sin(TIME * 2.3 + hp * 40.0 + sin(TIME * 5.1 + hp * 9.0));
	vec3 renk = mix(vec3(0.60, 0.24, 0.06), vec3(1.0, 0.68, 0.30), t);
	renk = mix(renk, vec3(0.34, 0.42, 0.17), step(0.86, t2));
	renk = mix(renk, vec3(0.42, 0.10, 0.06), step(t2, 0.07));
	renk *= mix(1.0, 0.16, step(0.92, t)) * (0.72 + 0.28 * smoothstep(0.066, 0.0, ra));      // isli, kırık camlar
	float gur = 0.8 + 0.4 * h21(floor(p * 60.0));
	vec3 alci = vec3(0.105, 0.075, 0.062) * gur + vec3(0.05, 0.022, 0.006) * isik * smoothstep(0.085, 0.066, r);
	vec3 yanak = vec3(0.55, 0.27, 0.10) * isik * (0.35 + 0.65 * smoothstep(0.0, 0.05, ra - 0.066));
	vec3 yakin = mix(alci, mix(yanak, renk * isik * 1.15, on > 0.0 ? clamp(cam / max(on, 0.001), 0.0, 1.0) : 0.0), on);
	float uzak = clamp(fwidth(u.x) * 1.6 - 0.35, 0.0, 1.0);
	ALBEDO = mix(yakin, vec3(0.46, 0.24, 0.09) * isik + vec3(0.03, 0.02, 0.018), uzak);
}
"""
		_cam = ShaderMaterial.new()
		_cam.shader = sh
	return _cam


static var _torba: Array = []
static var _torba_mat: StandardMaterial3D

## Toprak torbası: 64 × 36 × 20 cm, yatık; altı yükle basık, bir ucu iple boğulmuş büzgülü ağız, öteki ucu dikişli. Boyu x, tabanı y 0
static func torba_ag(v: int) -> ArrayMesh:
	while _torba.size() < 2:
		var i0 := _torba.size()
		var nz := Moloz._nz(640 + i0 * 7, 2.4)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# [x, yarı en, yarı boy]: dikiş → gövde → boğaz (ip) → büzgü
		var kes := [[-0.31, 0.135, 0.012], [-0.295, 0.158, 0.045], [-0.24, 0.176, 0.082], [-0.13, 0.184, 0.1], [0.0, 0.182, 0.104], [0.11, 0.17, 0.099], [0.185, 0.135, 0.082], [0.232, 0.076, 0.055],
			[0.25, 0.034, 0.032], [0.252, 0.044, 0.042], [0.274, 0.044, 0.042], [0.276, 0.034, 0.032], [0.3, 0.058, 0.044], [0.328, 0.082, 0.05]]
		const M := 18
		for i in kes.size():
			var ip := i in [9, 10]
			for j in M:
				var a := TAU * j / M
				var y := signf(sin(a)) * pow(absf(sin(a)), 0.8) * float(kes[i][2])
				var z := signf(cos(a)) * pow(absf(cos(a)), 0.75) * float(kes[i][1])
				if y < 0.0:
					y *= 0.6
				var p := Vector3(kes[i][0], y, z)
				if i > 1 and i < 8:      # dolgunun yumruları, bezin çöküğü
					p += Vector3(0, y, z).normalized() * 0.03 * nz.get_noise_3dv(p * 1.6)
					p.y -= 0.018 * exp(-pow((p.x - 0.03 + 0.12 * i0) / 0.07, 2.0)) * maxf(sin(a), 0.0)
				elif i > 11:      # büzgü kıvrımları
					p.y *= 1.0 + 0.3 * sin(a * 6.0)
					p.z *= 1.0 + 0.3 * sin(a * 6.0)
				var ton := lerpf(0.5, 1.0, smoothstep(-0.05, 0.05, y)) * (1.0 + 0.5 * nz.get_noise_3dv(p * 2.2 + Vector3(5, 0, 0)))
				if i in [7, 12]:      # bez boğazda kat kat toplanır
					ton *= 0.82 + 0.18 * sin(a * 9.0)
				st.set_color(Color("4a3a28") if ip else Color(ton, ton * 0.97, ton * 0.92))
				st.add_vertex(p + Vector3(0, 0.062, 0))
		for i in kes.size() - 1:
			for j in M:
				var a := i * M + j
				var b := i * M + (j + 1) % M
				for q: int in [a, b, a + M, b, b + M, a + M]:
					st.add_index(q)
		var n := kes.size() * M
		for uc: Array in [[-0.312, 0, 0.7], [0.302, (kes.size() - 1) * M, 0.25]]:      # dikişli uç ve büzgünün içi
			st.set_color(Color(uc[2], float(uc[2]) * 0.95, float(uc[2]) * 0.88))
			st.add_vertex(Vector3(uc[0], 0.062, 0))
			for j in M:
				var a: int = int(uc[1]) + j
				var b: int = int(uc[1]) + (j + 1) % M
				for q: int in ([n, b, a] if uc[1] == 0 else [n, a, b]):
					st.add_index(q)
			n += 1
		st.generate_normals()
		_torba.append(st.commit())
	return _torba[v % 2]


## xf: torba dönüşümleri (gerçek boy). İki ağ, iki çizim; toprağa bulanmış kaba kenevir bezi
static func torbalar(parent: Node3D, xf: Array) -> void:
	if _torba_mat == null:
		_torba_mat = StandardMaterial3D.new()
		_torba_mat.vertex_color_use_as_albedo = true
		_torba_mat.vertex_color_is_srgb = true
		_torba_mat.roughness = 1.0
		_torba_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_torba_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		_torba_mat.albedo_texture = Mutfak.bez_doku()
		_torba_mat.uv1_triplanar = true
		_torba_mat.uv1_scale = Vector3.ONE * 2.4
	var rn := RandomNumberGenerator.new()
	rn.seed = 64
	for v in 2:
		var t: Array = []
		var r: Array = []
		for i in range(v, xf.size(), 2):
			t.append(xf[i])
			r.append((Color("9a8460") if i % 3 else Color("857a66")).darkened(rn.randf() * 0.35))
		if not t.is_empty():
			var mm := Scenery.scatter(parent, torba_ag(v), t, r, _torba_mat)
			mm.name = "ToprakTorbasi%d" % v
			mm.set_meta("no_walk", true)
			mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## kok altındaki parlak düz pencere ağlarına gece camı takar
static func pencereler(kok: Node) -> void:
	for m: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
		var sm := m.get_active_material(0) as StandardMaterial3D
		if sm and sm.emission_enabled and sm.emission_energy_multiplier > 1.0 and sm.emission.r > 0.7 and m.mesh.get_surface_count() == 1:
			m.material_override = gece_cami()


static var _kesek_mat := {}
static var _kagit_ag: ArrayMesh


## Uçuşan yazılı kâğıt: kenarları kıvrık yaprak, üstünde satırlar (düz ince kutuydu). Tek ağ paylaşılır.
static func kagit(parent: Node3D, pos: Vector3, derece: Vector3) -> MeshInstance3D:
	if _kagit_ag == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var yy := func(u: float, v: float) -> float: return 0.018 * pow(absf(u), 3.0) + 0.012 * maxf(v, 0.0) * maxf(u, 0.0) + 0.003
		var n := 8
		for j in n:
			for i in n:
				for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var u := (i + e.x) / float(n) * 2.0 - 1.0
					var v := (j + e.y) / float(n) * 2.0 - 1.0
					st.set_color(Color("efe9d8"))
					st.add_vertex(Vector3(u * 0.105, yy.call(u, v), v * 0.145))
		for k in 11:      # yazı satırları
			var v0 := -0.78 + k * 0.15
			var son := 0.72 if k % 4 != 3 else 0.1
			for i in 6:
				var a := lerpf(-0.74, son, i / 6.0)
				var b := lerpf(-0.74, son, (i + 1) / 6.0)
				for e: Vector2 in [Vector2(a, v0), Vector2(b, v0), Vector2(b, v0 + 0.045), Vector2(a, v0), Vector2(b, v0 + 0.045), Vector2(a, v0 + 0.045)]:
					st.set_color(Color("6a6660"))
					st.add_vertex(Vector3(e.x * 0.105, float(yy.call(e.x, e.y)) + 0.0012, e.y * 0.145))
		st.generate_normals()
		_kagit_ag = st.commit()
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.95
		_kagit_ag.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.mesh = _kagit_ag
	mi.position = pos
	mi.rotation_degrees = derece
	parent.add_child(mi)
	return mi


static func _model(k: Node3D, ad: String, p: Vector3, yaw: float, ayak: Vector2, boy: float, kat := "ahsap", kati := Vector3.ZERO, ton := Color(0.74, 0.74, 0.7), doy := 0.72) -> void:
	GModel.koy(k, ad, p, yaw, {"uyum": "ayak", "ayak": ayak, "boy": boy, "kat": kat, "ton": ton, "doygunluk": doy})
	if kati != Vector3.ZERO:
		Mutfak.kati(k, kati, p + Vector3(0, kati.y * 0.5, 0), yaw)


static func _er(k: Node3D, coat: Color, hat: String, p: Vector3, yaw: float, is_: String) -> Soldier:
	var s := Soldier.new(coat, "stand", hat)
	s.position = p
	s.rotation.y = yaw
	k.add_child(s)
	s.rig.activity = is_
	return s


## Büyük topun çevresindeki iş yeri (topun yereli, namlu -z): gülle yontan taşçı, su arabası, kalas ve saman yığını, devrik
## sepet, boş sepete toprak atan er, sepet duvarının dibine çökmüş yorgun topçular, çit ardında kazan başı. Oyuncunun
## doldurma ve nişan yolu (|x| < 6) boş kalır.
static func topcu_yeri(top: Node3D) -> Node3D:
	var k := Node3D.new()
	k.name = "TopcuYeri"
	k.set_meta("no_bake", true)
	top.get_parent().add_child(k)
	k.transform = top.transform
	cukurlar(k, [[Vector3(7.2, 0.0, 9.2), 1.0], [Vector3(-8.6, 0, 9.6), 1.15], [Vector3(-5.5, 0, 15.8), 0.9], [Vector3(16, 0, 9), 1.7], [Vector3(-16, 0, 3), 1.6],
		[Vector3(13.5, 0, -10), 2.0], [Vector3(-12, 0, -12), 1.8], [Vector3(3, 0, -13), 1.5]])
	enkaz(k, [[Vector3(7.2, 0, 9.2), 1.9, 5, 22], [Vector3(-8.6, 0, 9.6), 2.0, 6, 20], [Vector3(6.4, 0, -4.6), 1.6, 8, 14], [Vector3(-5.8, 0, -4.4), 1.5, 6, 12],
		[Vector3(0, 0, 9.8), 4.2, 7, 12], [Vector3(9.0, 0, 1.8), 1.5, 2, 46], [Vector3(-9, 0, -1.5), 1.4, 5, 8]])
	pus(k, Vector3(0, 0.9, -14), Vector3(26, 0.7, 5), 16)
	pus(k, Vector3(-4, 0.5, 4), Vector3(12, 0.4, 8), 9, Color(0.84, 0.78, 0.68, 0.10), 1.7)
	_model(k, "ordugah_kalas_yigini", Vector3(9.7, 0, -3.2), 84.0, Vector2(2.6, 2.1), 1.2, "ahsap", Vector3(2.4, 1.1, 1.9))
	(load("res://scripts/level/ova_yolu.gd") as GDScript).call("su_kagnisi", k, Vector3(-9.4, 0, 3.4), -0.9)      # hazır su arabasının tekeri köşeliydi
	_model(k, "ordugah_saman_yigini", Vector3(-9.6, 0, 7.2), 10.0, Vector2(1.8, 1.7), 1.1, "bitki", Vector3(1.4, 0.9, 1.3), Color(0.7, 0.7, 0.72), 0.5)
	# Taşçı: iki takozun üstünde yontulan gülle, yerde yonga, yanında bitmiş gülleler
	Mutfak.kalaslar(k, [[Mutfak.kalas_xf(Vector3(0.95, 0.24, 0.24), Vector3(9.0, 0.12, 1.55), Vector3(0, 8, 0)), Color("6a5034")],
		[Mutfak.kalas_xf(Vector3(0.95, 0.24, 0.24), Vector3(9.04, 0.12, 2.0), Vector3(0, -5, 0)), Color("5c462e")]])
	for g: Array in [[Vector3(9.0, 0.53, 1.78), 0.34], [Vector3(10.2, 0.34, 0.5), 0.34], [Vector3(10.5, 0.33, 1.2), 0.33], [Vector3(9.9, 0.3, -0.3), 0.3]]:
		EsyaModel.gulle(Props.ball(k, g[1], g[0], Color("7a766c"), Vector3.ONE, 10))
	var usta := Person.new({"coat": Color("7a6a52"), "pants": Color("4a3c2c"), "hat": "turban", "mustache": true, "beard": true, "hair": Color("6a6258"), "apron": Color("5a4230")})
	usta.position = Vector3(9.0, 0, 2.62)
	usta.rotation.y = PI
	k.add_child(usta)
	usta.set_activity("hammer")
	usta.give_tool("hammer")
	usta.add_to_group("topcu_isci")
	# Devrik sepet, dökülen toprağı; yanındaki boş sepeti dolduran er
	Mutfak.sepetler(k, [Transform3D(Basis.from_euler(Vector3(deg_to_rad(88.0), deg_to_rad(62.0), 0)) * Basis.from_scale(Vector3(0.6, 1.3, 0.6)), Vector3(8.7, 0.52, 6.0))])
	Moloz.dolgu(k, Vector3(10.1, 0, 6.6), 0.95, 0.42, Color("5e4a34"), 26, 11)
	Mutfak.kati(k, Vector3(1.4, 1.0, 1.2), Vector3(9.2, 0.5, 6.2), 30.0)
	var kaz := _er(k, Color("8a6a4a"), "turban", Vector3(11.0, 0, 7.4), -PI * 0.75, "dig")
	kaz.give_tool("shovel")
	kaz.add_to_group("topcu_isci")
	# Yorgun topçular: sepet duvarının dibinde oturan, uyuklayan
	_er(k, Color("6a4a3a"), "turban", Vector3(-10.1, 0, 0.6), PI * 0.5 + 0.25, "sit_ground")
	_er(k, Color("3a6b3a"), "azap", Vector3(-10.0, 0, -0.7), PI * 0.5 - 0.3, "sit_ground")
	# Çitin ardı: topçuların kazanı, başında üç kişi
	Mutfak.kazan(k, Vector3(6.2, 0, 19.5), 0.9)
	_er(k, Color("8a6a4a"), "azap", Vector3(5.0, 0, 20.1), PI * 0.5 + 0.4, "sit_ground")
	_er(k, Color("2f5fa8"), "turban", Vector3(7.4, 0, 20.3), -PI * 0.5 - 0.5, "sit_ground")
	var asci := _er(k, Color("6a5040"), "turban", Vector3(6.3, 0, 18.55), 0.0, "stir")
	asci.give_tool("ladle")
	_model(k, "ordugah_odun_yigini", Vector3(8.8, 0, 21.0), 30.0, Vector2(1.6, 1.4), 0.9)
	return k


# ---------------------------------------------------------------- yere sinmiş leke, tehlike işareti

static var _leke_doku: ImageTexture
static var _leke_mat: StandardMaterial3D
static var _isaret_mat: StandardMaterial3D


## Kuru kan ve is lekesi: kenarı düzensiz, toprağa karışan (eskiden kenarı keskin koyu çokgen kapaklardı). liste:
## [[Vector3 ebeveyn yereli, yarıçap], …]; hepsi tek çizim
static func lekeler(parent: Node3D, liste: Array, renk := Color(0.17, 0.07, 0.05, 0.8), tohum := 4) -> void:
	if liste.is_empty():
		return
	if _leke_mat == null:
		var n := 96
		var nz := FastNoiseLite.new()
		nz.seed = 31
		nz.frequency = 0.045
		nz.fractal_octaves = 4
		var im := Image.create(n, n, true, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var q := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE
				var g := nz.get_noise_2d(x, y)
				var a := 1.0 - smoothstep(0.42, 0.72, q.length() + g * 0.55)
				var v := clampf(0.92 + g * 0.5, 0.0, 1.0)
				im.set_pixel(x, y, Color(v, v, v, a * clampf(0.8 + g * 0.9, 0.0, 1.0) * (1.0 - smoothstep(0.88, 1.0, q.length()))))
		im.generate_mipmaps()
		_leke_doku = ImageTexture.create_from_image(im)
		_leke_mat = StandardMaterial3D.new()
		_leke_mat.albedo_texture = _leke_doku
		_leke_mat.vertex_color_use_as_albedo = true
		_leke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_leke_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_leke_mat.roughness = 0.75
		_leke_mat.metallic_specular = 0.25
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var xf: Array = []
	var rk: Array = []
	for l: Array in liste:
		var r: float = float(l[1]) * 1.5
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, 1.0, r * rng.randf_range(0.7, 1.0))), (l[0] as Vector3) + Vector3(0, 0.018 + rng.randf() * 0.006, 0)))
		rk.append(renk.lightened(rng.randf() * 0.06))
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	var mi := Scenery.scatter(parent, pm, xf, rk, _leke_mat)
	mi.set_meta("no_walk", true)
	mi.set_meta("no_bake", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Ok ya da taş düşecek yer: toprağın üstünde yumuşak kızıl halka (gece keskin kenarlı siyah kapak gibi okunuyordu).
## Çağıran siler.
static func isaret(parent: Node3D, pos: Vector3, r: float) -> MeshInstance3D:
	if _isaret_mat == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.5, 0.78, 0.88, 1.0])
		g.colors = PackedColorArray([Color(1, 0.25, 0.1, 0.16), Color(1, 0.25, 0.1, 0.24), Color(1, 0.42, 0.2, 0.85), Color(1, 0.3, 0.12, 0.4), Color(1, 0.2, 0.1, 0.0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_isaret_mat = StandardMaterial3D.new()
		_isaret_mat.albedo_texture = t
		_isaret_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_isaret_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_isaret_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * r * 2.4
	mi.mesh = pm
	mi.material_override = _isaret_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	mi.position = pos + Vector3(0, 0.045, 0)
	parent.add_child(mi)
	return mi


## Siperle hendek arasındaki yürüyüşün iki yanı (32o'da Hasan'ın ateşinden 26o'nun hendek kıyısına, eski (20, 101) → (6, 52)):
## dinlenen iki azap, kırık kalkan ve mızrak yığını, sıra bekleyen saka, çalı demeti ile kırık merdiven. Yol ortası boş kalır.
## o: ova kaydırması
static func siper_onu(parent: Node3D, o: Vector3) -> void:
	var k := Node3D.new()
	k.name = "SiperOnu"
	k.set_meta("no_bake", true)
	k.position = o
	parent.add_child(k)
	var rng := RandomNumberGenerator.new()
	rng.seed = 326
	# Dinlenen iki azap: kalkanları yanlarında, ortada testi ve ekmek torbası
	var d := Vector3(21.6, 0, 82.6)
	_er(k, Color("3a6b3a"), "azap", d + Vector3(0.1, 0, -0.75), -PI * 0.5 + 0.35, "sit_ground")
	_er(k, Color("8a6a4a"), "azap", d + Vector3(0.35, 0, 0.7), -PI * 0.5 - 0.45, "sit_ground")
	Mutfak.esya(k, "esya/el/esya_testi", d + Vector3(-0.5, 0, 0.05), Vector3(0.22, 0.38, 0.22), 30.0)
	Mutfak.cuval(k, d + Vector3(1.05, 0, 0.0), Vector3(0.5, 0.42, 0.44), 25.0)
	Mutfak.kalkan(k, d + Vector3(1.0, 0.0, 0.32), Vector3(-0.4, 0, 1.0), 0.5)
	Mutfak.catma(k, d + Vector3(1.9, 0, -0.9), 3)
	# Kırık kalkan ve mızrak yığını: onarılacaklar üst üste atılmış; ikisi sandığa dayalı, ikisi ters dönmüş, biri kenarda
	# (dokuz eş kubbe üst üste, turuncu bir kurabiye yığını gibi okunuyordu)
	var y := Vector3(10.0, -0.06, 80.4)
	Mutfak.sandik(k, y + Vector3(0.15, 0, -0.35), Vector3(0.95, 0.5, 0.55), 18.0)
	var xf: Array = []
	var duz: Array = [[-0.12, 0.27, 0.06, 1.75, 0.42], [0.42, 0.24, 0.1, 1.35, 0.5], [-0.72, 0.05, 0.42, 0.4, 1.42], [0.62, 0.06, 0.72, 2.4, -1.34], [-0.42, 0.13, 0.62, 2.0, -1.12], [-1.35, 0.05, -0.3, 3.3, 1.46]]
	for i in duz.size():
		var q: Array = duz[i]
		var a := float(q[3])
		var eg := float(q[4])
		var dis := Vector3(cos(a), 0, sin(a))
		var n := dis * cos(eg) + Vector3.UP * sin(eg)
		var yn := (Vector3.UP * cos(eg) - dis * sin(eg)).normalized()
		xf.append(Transform3D(Basis(n, yn, n.cross(yn)) * Basis(Vector3.RIGHT, i * 1.1) * Basis.from_scale(Vector3(0.2, 0.62, 0.62)), y + Vector3(q[0], q[1], q[2])))
	Mutfak.coklu(k, "silah/silah_kalkan", xf.slice(0, 3), {"duz": true, "ton": Color(0.62, 0.56, 0.5), "doygunluk": 0.55})
	Mutfak.coklu(k, "silah/silah_kalkan", xf.slice(3), {"duz": true, "ton": Color(0.5, 0.42, 0.36), "doygunluk": 0.8})
	var cb: Array = []
	for i in 7:
		var a := rng.randf_range(-0.5, 0.5) + (0.3 if i % 2 else 2.4)
		var yon := Vector3(cos(a), 0, sin(a))
		var m := y + Vector3(rng.randf_range(-0.7, 0.7), 0.05 + 0.055 * i, rng.randf_range(-0.6, 0.6))
		cb.append([m - yon * rng.randf_range(0.5, 1.2), m + yon * rng.randf_range(0.5, 1.1) + Vector3(0, rng.randf_range(-0.03, 0.08), 0), 0.019, 0.0, Color("7a5c3c").darkened(rng.randf() * 0.3)])
	# Kırık merdiven: iki dikme, basamaklarının yarısı kopuk; üstünde çalı demetleri
	var c := Vector3(3.6, 0.07, 68.0)
	var yon := Vector3(cos(0.45), 0, sin(0.45))
	var yan := yon.cross(Vector3.UP) * 0.26
	cb.append([c - yan - yon * 2.2, c - yan + yon * 2.3, 0.045])
	cb.append([c + yan - yon * 2.2, c + yan + yon * 0.7 + Vector3(0, 0.05, 0), 0.045])
	for i in 9:
		if i not in [3, 6, 8]:
			var s := -1.95 + i * 0.4
			cb.append([c - yan * 1.12 + yon * s + Vector3(0, 0.05, 0), c + yan * 1.12 + yon * (s + rng.randf_range(-0.05, 0.05)) + Vector3(0, 0.05, 0), 0.024])
	_on_yer(k, cb)
	Mutfak.direkler(k, cb, Color("6a5138"), 32).set_meta("no_walk", true)
	for q: Array in [[Vector3(-1.4, 0.24, -1.0), 20.0], [Vector3(-0.7, 0.24, -1.35), 65.0], [Vector3(-1.05, 0.62, -1.15), 40.0]]:
		Mutfak.esya(k, "esya/el/esya_cali_demeti", c + (q[0] as Vector3) - Vector3(0, 0.07, 0), Vector3(0.55, 1.5, 0.5), float(q[1]), {"egim": Vector3(0, 0, 90)})
	# Sıra bekleyen saka: iki su fıçısı, elinde kova; topun gerisinde (namlunun önünde, setin dibinde kalıyordu)
	var s := Vector3(8.2, 0, 86.5)
	Mutfak.su_ficisi(k, s + Vector3(0.75, 0, -0.3), 0.36, 0.85)
	Mutfak.su_ficisi(k, s + Vector3(0.95, 0, 0.5), 0.33, 0.78)
	var su := _er(k, Color("2f5fa8"), "turban", s, 1.75, "")      # fıçıya dönük (arkası fıçıya, eli boşa duruyordu)
	su.give_tool("bucket")
	_er(k, Color("8a3a2a"), "azap", s + Vector3(-0.95, 0, -0.85), 0.75, "")      # sıradaki susuzlar
	_er(k, Color("6a5a3a"), "azap", s + Vector3(-0.35, 0, 1.75), 2.5, "sit_ground")
	lekeler(k, [[s + Vector3(0.5, 0, 0.1), 0.8], [s + Vector3(-0.3, 0, -0.5), 0.4]], Color(0.1, 0.075, 0.05, 0.6), 9)
	enkaz(k, [[Vector3(10.0, 0, 80.4), 1.5, 3, 8], [Vector3(3.6, 0, 68.0), 1.8, 3, 9], [Vector3(14.0, 0, 90.0), 1.6, 2, 8], [Vector3(19.0, 0, 76.6), 1.7, 3, 10], [Vector3(6.6, 0, 74.6), 1.8, 3, 9]], 32)
	var ok: Array = []
	for q: Vector2 in load("res://scripts/level/assault.gd").kumele(Rect2(2.0, 54.0, 20.0, 24.0), 26, rng, 6):
		var yx := lerpf(6.0, 20.0, (q.y - 52.0) / 49.0)      # yolun ekseni
		if absf(q.x - yx) > 1.3 and Vector2(q.x - s.x, q.y - s.z).length() > 1.6:
			ok.append(Vector3(q.x, 0, q.y))
	saplanmis(k, ok, Vector3(0, 0, 1), 326)


## Yolun önündeki boş toprağa savaş artığı: araba izi, yere bırakılmış yük (torbalar, halat, kırık merdiven), yaralının sedyesi,
## sepetlerin ardında nefeslenen iki er. cb: siper_onu'nun direk listesi (sırıklar aynı çizime girer)
static func _on_yer(k: Node3D, cb: Array) -> void:
	load("res://scripts/level/ova_yolu.gd").iz(k, [Vector2(24, 98.5), Vector2(13.2, 88.4), Vector2(5.4, 82.6), Vector2(-2.0, 71.0)], func(_x: float, _z: float) -> float: return 0.0, 14)
	# Yük: üst üste torba, halat kangalı, ortadan kırılmış hücum merdiveni
	var y := Vector3(9.1, 0, 82.5)
	var tb: Array = []
	for q: Array in [[-0.36, 0.0, 0.0, 0.15], [0.3, 0.0, 0.06, -0.1], [-0.05, 0.0, 0.42, 0.3], [-0.04, 0.17, 0.12, 0.05], [0.95, 0.0, 0.5, 1.9], [-1.15, 0.0, 0.55, -0.7]]:
		tb.append(Transform3D(Basis(Vector3.UP, float(q[3])), y + Vector3(q[0], float(q[1]) - 0.02, q[2])))
	Mutfak.esya(k, "esya/el/esya_halat_kangali", y + Vector3(0.75, 0.08, -0.55), Vector3(0.64, 0.66, 0.15), 0.0, {"egim": Vector3(-90, 30, 0)})
	var m := Vector3(10.7, 0.06, 83.9)
	var e := Vector3(cos(0.32), 0, -sin(0.32))
	var n := Vector3(e.z, 0, -e.x) * 0.24
	cb.append([m - n - e * 1.9, m - n + e * 1.5, 0.042])
	cb.append([m + n - e * 1.9, m + n + e * 0.35 + Vector3(0, 0.03, 0), 0.042])
	cb.append([m + n + e * 0.45 + n * 0.5, m + n * 2.4 + e * 1.35, 0.04])      # kırılıp yana savrulmuş dikme
	for i in 8:
		if i not in [5, 7]:
			var s := -1.7 + i * 0.4
			cb.append([m - n * 1.15 + e * s + Vector3(0, 0.045, 0), m + n * (1.15 if i < 5 else 0.1) + e * (s + 0.03 * (i % 3)) + Vector3(0, 0.045 if i < 5 else -0.03, 0), 0.022])
	# Sedye: iki sırık arasında bez, üstünde yatan yaralı, başında ve ayağında çömelmiş iki taşıyıcı
	var st := Vector3(6.3, 0, 82.0)
	var d := Vector3(0.94, 0, 0.34).normalized()
	var yn := Vector3(-d.z, 0, d.x) * 0.27
	for s: float in [-1.0, 1.0]:
		cb.append([st + yn * s - d * 1.25 + Vector3(0, 0.15, 0), st + yn * s + d * 1.25 + Vector3(0, 0.15, 0), 0.024, 0.0, Color("8a6c48")])
	var bez := SurfaceTool.new()
	bez.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		for j in 7:
			var v := j / 3.0 - 1.0
			bez.set_color(Color("a89878").darkened(0.12 * absf(sin(i * 1.7 + j))).lerp(Color("5a2018"), 0.55 * exp(-pow(i - 5.0, 2.0) * 0.6 - pow(v - 0.3, 2.0) * 5.0)))
			bez.add_vertex(st + yn * v + d * lerpf(-0.92, 0.92, i / 8.0) + Vector3(0, 0.165 - 0.07 * (1.0 - v * v), 0))
	for i in 8:
		for j in 6:
			var a := i * 7 + j
			for q: int in [a, a + 1, a + 7, a + 1, a + 8, a + 7]:
				bez.add_index(q)
	bez.generate_normals()
	var bm := MeshInstance3D.new()
	bm.name = "SedyeBezi"
	bm.mesh = bez.commit()
	bm.material_override = Mutfak.bez_mat(false).duplicate()
	(bm.material_override as StandardMaterial3D).vertex_color_use_as_albedo = true
	(bm.material_override as StandardMaterial3D).vertex_color_is_srgb = true
	(bm.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.set_meta("no_walk", true)
	k.add_child(bm)
	var yarali := _er(k, Color("8a3a2a"), "", st - d * 0.84 + Vector3(0, 0.24, 0), atan2(-d.x, -d.z), "dead")
	yarali.rotation.x = -PI * 0.5
	yarali.set_meta("no_talk", true)
	for s: float in [-1.0, 1.0]:
		_er(k, Color("5a6a3a") if s < 0.0 else Color("8a6a4a"), "azap", st + d * 1.62 * s, atan2(-d.x * s, -d.z * s), "crouch").set_meta("no_talk", true)
	# Üç toprak sepetinin ardında iki er: biri gözcü, biri sırtını dayamış
	var g := Vector3(7.7, 0, 89.4)
	var dr = load("res://scripts/level/dressing.gd").new(77)
	for i in 3:
		load("res://scripts/level/siege_field.gd").gabion(dr, g + Vector3((i - 1) * 1.12, 0, 0.12 * (i % 2)), 0.5, 1.12, 0.08 * i)
	dr.build(k)
	Mutfak.kati(k, Vector3(3.3, 1.1, 1.0), g + Vector3(0, 0.55, 0))
	for q: Array in [[1.75, 0.0, 0.25, 1.4], [1.95, 0.0, 0.85, 0.4], [-1.95, 0.0, 0.4, -1.2]]:
		tb.append(Transform3D(Basis(Vector3.UP, float(q[3])), g + Vector3(q[0], float(q[1]) - 0.02, q[2])))
	_er(k, Color("8a6a4a"), "azap", g + Vector3(-0.55, 0, 1.0), PI - 0.2, "crouch").set_meta("no_talk", true)
	_er(k, Color("3a6b3a"), "azap", g + Vector3(0.75, 0, 0.92), 0.35, "sit_ground").set_meta("no_talk", true)
	torbalar(k, tb)
	lekeler(k, [[st + Vector3(0.5, 0, 0.5), 0.3], [st + Vector3(-2.4, 0, -1.4), 0.2]], Color(0.17, 0.07, 0.05, 0.7), 11)


static var _isi_mat: ShaderMaterial

## Gece surun yüzüne vuran ateş ışığı: gövdenin önünde toplamalı, titreyen leke. Taş sıralarını izler (tek ağ, gölgesiz; surun ağı
## büyük olduğundan gerçek ışık sekizi geçince seçilmiyordu). merkez: [Vector3 yer, yarıçap, güç]; yüz z'si yerden gelir
static func sur_isi(parent: Node3D, merkez: Array, y0: float, y1: float) -> void:
	if _isi_mat == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
varying vec3 wp;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float s = COLOR.g * 20.0;
	float f = 0.76 + 0.14 * sin(TIME * 6.3 + s) + 0.1 * sin(TIME * 11.7 + s * 2.3);
	float r = floor(wp.y / 0.35);
	float tas = mix(1.0, 0.55 + 0.75 * h21(vec2(floor(wp.x / 0.62 + h21(vec2(r, 2.0))), r)), 0.7);
	tas *= mix(1.0, smoothstep(0.0, 0.16, fract(wp.y / 0.35)), 0.45);
	ALBEDO = vec3(1.0, 0.45, 0.15) * COLOR.a * f * tas;
}
"""
		_isi_mat = ShaderMaterial.new()
		_isi_mat.shader = sh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for c: Array in merkez:
		var o: Vector3 = c[0]
		var R: float = c[1]
		for j in 9:
			var y := lerpf(y0, y1, j / 8.0)
			for i in 15:
				var x := lerpf(-R, R, i / 14.0)
				var u := Vector2(x / R, (y - o.y) / (R * 0.95)).length()
				var g := pow(maxf(0.0, 1.0 - u), 1.6) * float(c[2])
				st.set_color(Color(1, fposmod(o.x * 0.137, 1.0), 0, clampf(g, 0.0, 1.0)))
				st.add_vertex(Vector3(o.x + x, y, o.z))
		for j in 8:
			for i in 14:
				var a := n + j * 15 + i
				for q: int in [a, a + 1, a + 15, a + 1, a + 16, a + 15]:
					st.add_index(q)
		n += 9 * 15
	var mi := MeshInstance3D.new()
	mi.name = "SurIsi"
	mi.mesh = st.commit()
	mi.material_override = _isi_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	mi.set_meta("no_bake", true)
	parent.add_child(mi)


## Gündüz pusunu inceltir, göğün patlayan beyazını kısar: sur ile ordu tek bej şeride karışıyordu (Look bir kare sonra yazar: çağıran bekler)
static func pus_ac(walls: Node, k := 0.5) -> void:
	var we := walls.get("env") as WorldEnvironment
	if we == null or we.environment == null:
		return
	we.environment.fog_density *= k
	var sm := we.environment.sky.sky_material as ProceduralSkyMaterial
	if sm and sm.sky_cover != null:
		sm.sky_cover_modulate = Color(sm.sky_cover_modulate.r * 0.8, sm.sky_cover_modulate.g * 0.81, sm.sky_cover_modulate.b * 0.84, sm.sky_cover_modulate.a)


## Hücumun geçtiği ova: binlerce ayağın çiğnediği çamur yollar (sıralardan hendeğe), gülle çukurları, kırık kalas ve taş.
## y: ova düzeyi; alan: Rect2 (x, z), hendek -z yanında; kac: Callable(Vector3) -> bool (true: oraya bir şey koyma)
static func hucum(parent: Node3D, y: float, alan: Rect2, tohum := 9, kac := Callable()) -> void:
	var a: Dictionary = Zemin._sahne_al(Zemin._kok(parent), alan.grow(12.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	for i in int(alan.size.x / 3.2):
		var x := alan.position.x + rng.randf() * alan.size.x
		var p := Vector2(x, alan.end.y)
		while p.y > alan.position.y:
			var q := p + Vector2(rng.randf_range(-1.1, 1.1), -rng.randf_range(1.0, 2.2))
			Zemin.asinma_cizgi(a, p, q, rng.randf_range(0.5, 1.5), Zemin.CAMUR, rng.randf_range(0.4, 0.85))
			p = q
	for i in int(alan.get_area() / 7.0):
		var k := rng.randf()
		Zemin.asinma_daire(a, alan.position + Vector2(rng.randf(), k * k) * alan.size, rng.randf_range(0.5, 2.2), Zemin.CAMUR if i % 3 else Zemin.YOL, rng.randf_range(0.4, 0.9))
	var ck: Array = []
	var en: Array = []
	for i in int(alan.get_area() / 60.0):
		var p := Vector3(alan.position.x + rng.randf() * alan.size.x, y, alan.position.y + rng.randf() * alan.size.y)
		if kac.is_valid() and bool(kac.call(p)):
			continue
		if i % 3 == 0:
			var r := rng.randf_range(0.6, 1.5)
			ck.append([p, r])
			Zemin.asinma_daire(a, Vector2(p.x, p.z), r * 1.5, Zemin.IS, 0.45)
			en.append([p, r * 1.9, 3, 9])
		else:
			en.append([p, rng.randf_range(1.0, 2.6), rng.randi_range(1, 5), rng.randi_range(2, 7)])
	Zemin.asinma_uygula(a)
	cukurlar(parent, ck, tohum)
	enkaz(parent, en, tohum)


## Sur yolunda haftaların izi: atılmaya hazır taş yığınları (dişlerin dibinde), saplı ve kırık oklar, kopmuş taş kırığı,
## tahta parçası, is ve kuru kan. Yalnız görünüş; yolun ortası boş kalır. x0..x1 boyunca, z0 iç kenar, z1 dış kenar.
static func yuruyus_izi(parent: Node3D, y: float, x0: float, x1: float, z0: float, z1: float, bos := [], tohum := 11) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var acik := func(x: float, pay: float) -> bool:
		for b: float in bos:
			if absf(x - b) < pay:
				return false
		return true
	var leke: Array = []
	var en: Array = []
	var ok: Array = []
	var yigin: Array = []
	var n := int((x1 - x0) / 2.4)
	for i in n:
		var x := lerpf(x0, x1, (i + rng.randf_range(0.2, 0.8)) / n)
		leke.append([Vector3(x, y + 0.012, rng.randf_range(z0 + 0.5, z1 - 0.6)), rng.randf_range(0.18, 0.6)])
		en.append([Vector3(x, y, z1 - rng.randf_range(0.15, 0.5)), 0.5, 0 if i % 3 else 1, rng.randi_range(3, 7)])
		if i % 2 == 0:
			en.append([Vector3(x + 0.8, y, z0 + 0.45), 0.4, 0, rng.randi_range(2, 5)])
		if i % 4 == 1 and acik.call(x, 1.6):
			for q: Vector3 in [Vector3(-0.27, 0, 0), Vector3.ZERO, Vector3(0.27, 0, 0), Vector3(-0.13, 0, -0.24), Vector3(0.14, 0, -0.23), Vector3(-0.13, 0.21, -0.1), Vector3(0.13, 0.21, -0.1)]:
				yigin.append(Vector3(x, y + 0.125, z1 - 0.32) + q)
		for k in rng.randi_range(0, 2):      # ovadan dik inen oklar: temren taş arasına girmiş, ya da yerde yatan
			var p := Vector3(x + rng.randf_range(-1.2, 1.2), y, rng.randf_range(z0 + 0.4, z1 - 0.5))
			ok.append(p + Vector3(0, 0.012, 0))
	lekeler(parent, leke, Color(0.1, 0.075, 0.06, 0.6), tohum)
	enkaz(parent, en, tohum)
	if not ok.is_empty():
		Assault.ok_tarlasi(parent, ok, Vector3(0, 0, -1), tohum, 0.14, 0.6, Vector2(0.03, 0.07))
	if not yigin.is_empty():
		load("res://scripts/world/ist/surlar_ayrinti.gd")._gulleler(parent, yigin, 0.13)
