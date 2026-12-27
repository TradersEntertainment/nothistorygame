class_name Horn
## Haliç'in iç ucu, Mayıs 1453 (Bölüm 18 ve 18b): Osmanlı kıyısı z < 0'da, su 0'dan wall_z'ye, karşıda Haliç surları
## ve ardında Blakherna yamacına tırmanan şehir. Her iki bölüm aynı coğrafyayı iki yandan görür.
##   · Osmanlı kıyısı: kumsal, çalışma alanının ardında tepelere yayılan ordugâh, ağaçlar; kıyı boyunca fıçı yığınları,
##     kalas istifleri, halat, marangoz tezgâhları, arabalar, çalışan ve bekleyen askerler; demirli kadırgalar, kayıklar
##   · Haliç surları: taş gövde, mazgallar, kuleler (wall_gap aralığı bölümün kendi sur parçasına bırakılır)
##   · şehir: evler, kiliseler, serviler, Blakherna sarayı (tuğla-taş bantlı), Kariye'nin kubbesi
## work: Osmanlı kıyısında düz kalacak oynanış alanı (x, z); boşsa yok.
## Tek harita (world := true): yalnız bölümün çevresi (x ±WORLD_E) kurulur; uzak şehir, karşı kıyının ötesi, Haliç'in
## devamı World1453'ten gelir (bölüm World1453.build'i ayrıca çağırır). shore := false: Osmanlı kıyısı kurulmaz (karşı
## kıyı uzaktadır, dünyanınkidir); no_city: karşıda şehir suru yok (31o Eyüp: karşı kıyı da surların dışı).

const WOOD := Color("7a5634")
const STONE := Color("cdbd9e")
const COATS := [Color("b3262d"), Color("2f5fa8"), Color("3a6b3a"), Color("8a6a4a"), Color("6a4a3a"), Color("c98a3a")]
const WORLD_E := 220.0
const DOGU_ERIR := 120.0      # Horn.build(…, bolge): arazi bu x'ten kenara dek dünyanın kuzey kıyısına döner
const DON := preload("res://scripts/level/donanma.gd")


## Çalışma alanının zemin rengi (çiğnenmiş toprak); çayır isteyen bölüm build'den önce değiştirir, sonra geri koyar
const IS_YERI := Color("6e5e42")
static var is_yeri := IS_YERI
static var kiyi_egri := Callable()      # x → su çizgisinin karaya kayması (≤ 0): koylar. Verilmezse kıyı düz (bölüm kendi kumsalını örter)
static var yamac_yumusak := 0.0      # kıyı arazisinin köşe yumuşaklığı (LowPoly.terrain yumusak)

static func build(parent: Node3D, wall_z: float, work: Rect2, wall_gap := Vector2.ZERO, seed := 18, world := false, no_city := false, with_shore := true, bolge := "", kusak := "") -> void:
	var E := WORLD_E if world else 700.0
	var dunya_xf := World1453.region(bolge)
	var kusak_kit: GDScript = load("res://scripts/level/kenar_kusagi.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var koy := kiyi_egri
	var kx := int(E / 10.0) if not koy.is_valid() else int(E / 2.5)      # koyların kıvrımı on metrelik ızgarada kayboluyordu
	var kn := (40 if not world else 22) if not koy.is_valid() else 72
	var shore := func(x: float, z: float) -> float:
		var hills := 0.35 + smoothstep(-8.0, -120.0, z) * (12.0 + 7.0 * sin(x * 0.012 + 0.4) + 4.0 * cos(x * 0.027 + z * 0.013))
		hills += smoothstep(-160.0, -460.0, z) * 24.0
		hills = lerpf(hills, -1.2, clampf((z + 6.0 - (minf(float(koy.call(x)), 0.0) if koy.is_valid() else 0.0)) / 6.0, 0.0, 1.0))      # kumsal suya iner
		# Doğu kenarı dünyanın gerçek kıyısına erir: kesimin ucu denizde 12 m'lik bir yardı, kıyı yolu 7 m'lik duvara dayanıyordu
		if bolge != "" and x > DOGU_ERIR:
			var wp := dunya_xf * Vector3(x, 0, z)
			hills = lerpf(hills, float(kusak_kit.dunya_y(wp.x, wp.z)) - dunya_xf.origin.y, smoothstep(DOGU_ERIR, E - 8.0, x))
		if work.size == Vector2.ZERO:
			return hills
		var d := maxf(maxf(work.position.x - x, x - work.end.x), maxf(work.position.y - z, z - work.end.y))
		return lerpf(0.29, hills, smoothstep(0.0, 24.0, d))
	var byz := func(x: float, z: float) -> float:
		return 0.6 + smoothstep(wall_z + 8.0, wall_z + 170.0, z) * (20.0 + 6.0 * sin(x * 0.01 + 1.0)) + smoothstep(wall_z + 200.0, wall_z + 520.0, z) * 16.0
	# --- Su (tek haritada dünyanın Haliç suyu; aynı gölgelendirici, dalgalar dünya koordinatında sürer)
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	var wl := wall_z + 14.0
	pm.size = Vector2(E * 2.0, wl)
	pm.subdivide_width = int(E * 0.37)
	pm.subdivide_depth = int(wl / 5.0)
	w.mesh = pm
	var sh := ShaderMaterial.new()
	sh.shader = load("res://assets/shaders/water.gdshader")
	w.material_override = sh
	w.position = Vector3(0, 0.03 if world else 0.0, wl * 0.5 - 10.0)
	w.name = "Water"
	if not world:
		parent.add_child(w)
	else:
		w.free()
		if with_shore:
			HornWorld.kuru = Rect2(-E + 6.0, -E + 6.0, E * 2.0 - 12.0, E - 16.0)      # kıyının altında su yok (z −10'a dek)
			if bolge != "":
				HornWorld.kuru.size.x = DOGU_ERIR + E - 6.0      # doğuda kıyı içeri çekilir: orası su
			HornWorld.kuru_sahibi = parent.get_instance_id()
	# --- Arazi: Osmanlı kıyısı ve karşı yamaç
	var scf := func(x: float, z: float, y: float, steep: float) -> Color:
		var g := Color("5e7040").lerp(Color("8a8050"), clampf(0.5 + 0.5 * sin(x * 0.037 + z * 0.029), 0.0, 1.0) * 0.5)
		g = g.darkened(clampf(steep * 0.6, 0.0, 0.3))
		if y < 0.6 and z > -8.0:
			g = Color("9a8660")                     # kumsal
		if work.size != Vector2.ZERO:
			# Çalışma alanı çiğnenmiş toprak; kenarında çimene karışır
			var d := maxf(maxf(work.position.x - x, x - work.end.x), maxf(work.position.y - z, z - work.end.y))
			g = is_yeri.lerp(g, smoothstep(-4.0, 22.0, d))
		return g.lerp(Color("8a9a98"), smoothstep(-240.0, -520.0, z) * 0.5)    # uzak tepeler havaya karışır
	var shore_side := not world or with_shore
	load("res://scripts/level/zemin.gd").yore("kiyi", parent, {"su_y": 0.0, "ipucu_guc": 0.35})      # ZEMİN: yöre paleti, kıyı bantları
	var zm: GDScript = load("res://scripts/level/zemin.gd")
	zm._cikista(parent, func() -> void: zm.ayarla({"ipucu_guc": 1.0}))      # yöre değişince sıfırlanmıyor: sıradaki bölüme kalıyordu
	if shore_side:
		var arazi := LowPoly.terrain(-E, E, -E if world else -520.0, 0.5, kx, kn, shore, scf, yamac_yumusak)
		if world:      # dünya ortak malzemenin kıyı bandını siler
			arazi.material_override = load("res://scripts/level/kiyi_zemin.gd").kur(parent, {"su_y": 0.0, "ipucu_guc": 0.35})
		parent.add_child(LowPoly.solid(arazi))
		# Kesimin batı ve kuzey kenarı da dünyanın sırtlarına bağlanır (uçurum ve dibinde su vardı). kusak: bolge verilmeyen bölümde bölgenin adı
		var kb := bolge if bolge != "" else kusak
		if world and kb != "":
			for t: MeshInstance3D in load("res://scripts/level/kenar_kusagi.gd").kur(parent, kb, Rect2(-E, -E, E * 2.0, E - 8.0), shore, scf, 5.0,
					{"bati": 8.0, "dogu": 34.0, "arka": 46.0} if kb == "eyup" else {}):      # Eyüp güney kıyıda; batısı surun dibi: dar
				t.material_override = arazi.material_override
	var bcf := func(x: float, z: float, y: float, steep: float) -> Color:
		# Şehir zemini: toprak sokaklar, arada bostan ve bahçe lekeleri
		return Color("8e7c5c").lerp(Color("6a7446"), clampf(0.5 + 0.5 * sin(x * 0.05 - z * 0.04), 0.0, 1.0) * 0.4).darkened(clampf(steep * 0.5, 0.0, 0.25))
	if not world:
		parent.add_child(LowPoly.terrain(-700.0, 700.0, wall_z + 2.0, wall_z + 560.0, 56, 28, byz, bcf))
	if not no_city:
		_sea_wall(parent, wall_z, wall_gap, rng, E)
	if not world:
		_city(parent, wall_z, byz, rng)
	if shore_side:
		# Çadırlar, ağaçlar, eşyalar görünen kıyı arazisine oturur (ızgara köşeleri arasında analitik yükseklik sapar)
		var sz0 := -E if world else -520.0
		var snx := kx
		var snz := kn
		var surf := func(x: float, z: float) -> float:
			return LowPoly.surface_y(x, z, -E, E, sz0, 0.5, snx, snz, shore)
		_ottoman_shore(parent, work, surf, rng, world, bolge)


## Haliç surları: su kenarından yükselen tek sur, mazgallar, 45 m arayla kuleler.
static func _sea_wall(parent: Node3D, wall_z: float, gap: Vector2, rng: RandomNumberGenerator, E := 700.0) -> void:
	var h := 9.6
	var DZ := load("res://scripts/world/ist/deniz_set.gd")
	# TAŞIMA 11: tek haritada (E ≤ 250: bölüm kesiminin en çok 220 m yanı) deniz suru kalemi; `--eskisur` eskisi
	if E <= 250.0 and not DZ.eski_mi(DZ.sahne_bolumu(parent)):
		_sea_wall_yeni(parent, wall_z, gap, rng, E, h)
		return
	var d := Dressing.new(181)
	d.chunk = 160.0
	var merl: Array = []
	for seg in [[-E, gap.x], [gap.y, E]]:
		var a: float = seg[0]
		var b: float = seg[1]
		if b - a < 1.0:
			continue
		var cx := (a + b) * 0.5
		Props.set_pattern(Props.box(parent, Vector3(b - a, h + 1.0, 3.0), Vector3(cx, (h - 1.0) * 0.5, wall_z + 1.5), Color.WHITE), STONE, "ashlar")
		Props.box(parent, Vector3(b - a, 1.2, 3.2), Vector3(cx, -0.1, wall_z + 1.5), STONE.darkened(0.35))   # su çizgisinde yosun
		var x := a + 1.0
		while x < b - 0.5:
			merl.append(Transform3D(Basis.from_scale(Vector3(1.2, 1.1, 0.6)), Vector3(x, h + 0.55, wall_z + 0.3)))
			x += 2.5
	var tx := -E + rng.randf_range(0.0, 20.0)
	while tx < E:
		if tx < gap.x - 6.0 or tx > gap.y + 6.0:
			var th := rng.randf_range(14.0, 17.0)
			var t := Props.box(parent, Vector3(7.0, th + 1.0, 7.0), Vector3(tx, (th - 1.0) * 0.5, wall_z + 1.2), Color.WHITE)
			Props.set_pattern(t, STONE.darkened(0.04), "ashlar")
			d.box(Vector3(7.8, 0.5, 7.8), Vector3(tx, th + 0.25, wall_z + 1.2), STONE.darkened(0.12))
			for k in 8:
				d.box(Vector3(1.1, 1.0, 1.0), Vector3(tx - 3.3 + (k % 4) * 2.2, th + 1.0, wall_z + 1.2 + (-3.3 if k < 4 else 3.3)), STONE.darkened(0.08))
			for k in 2:
				d.box(Vector3(0.7, 1.2, 0.1), Vector3(tx - 1.5 + k * 3.0, h + 2.0, wall_z - 2.33), Color("1c1814"))
			if rng.randf() < 0.5:
				d.box(Vector3(0.1, 3.0, 0.1), Vector3(tx, th + 2.3, wall_z + 1.2), Color("3a2a1e"))
				d.box(Vector3(1.6, 1.0, 0.03), Vector3(tx + 0.8, th + 3.3, wall_z + 1.2), Color("d8b040") if rng.randf() < 0.5 else Color("8a1a2a"))
		tx += 45.0 + rng.randf_range(-4.0, 4.0)
	Scenery.scatter(parent, Scenery._boxm(Vector3.ONE), merl, [], Props.mat(STONE.darkened(0.08)))
	# Surun üstünde savunanlar (uzak siluet)
	var men: Array = []
	var x2 := -minf(500.0, E)
	while x2 < minf(500.0, E):
		if x2 < gap.x - 4.0 or x2 > gap.y + 4.0:
			men.append(Transform3D(Basis(Vector3.UP, PI), Vector3(x2, h, wall_z + 1.0)))
		x2 += rng.randf_range(10.0, 26.0)
	Garrison.far_men(parent, men, Garrison.COATS)
	d.build(parent)


## TAŞIMA 11: Haliç surunun devamı deniz suru kalemiyle (scripts/world/ist/deniz_set.gd): gövde (su altına inen yosunlu kaide),
## korkuluk + harpuştalı dişler (eski dizi: a + 1, 2,5 m adım), kuleler eskisinin yerinde ve boyunda (aynı rng dizisi; teras
## mazgallı, ok yarıklı), sancak kumaş. Katı: parça başına bir kutu, kuleye birer kutu (WorldWalk bölümün parçasına bakmaz; 38o'da
## surun içinden suya çıkılıyordu). Deniz −z, gövde wall_z…+3.
static func _sea_wall_yeni(parent: Node3D, wall_z: float, gap: Vector2, rng: RandomNumberGenerator, E: float, h: float) -> void:
	var DZ := load("res://scripts/world/ist/deniz_set.gd")
	var gor := Node3D.new()
	gor.name = "HornDenizSur"
	parent.add_child(gor)
	var g := {"zf": wall_z, "s": -1.0, "T": 3.0, "H": h, "dip": -3.0, "su": 0.0, "lod": 0, "tohum": 181,
		"kz": wall_z, "PT": 0.6, "PH": 0.5, "yol": h}
	var kuleler: Array = []
	var tx := -E + rng.randf_range(0.0, 20.0)
	while tx < E:
		if tx < gap.x - 6.0 or tx > gap.y + 6.0:
			var th := rng.randf_range(14.0, 17.0)
			var bayrak := rng.randf() < 0.5
			var renk := Color.WHITE
			if bayrak:
				renk = Color("a88a3a") if rng.randf() < 0.5 else Color("6e2a2e")
			kuleler.append([tx, th, bayrak, renk])
		tx += 45.0 + rng.randf_range(-4.0, 4.0)
	for seg in [[-E, gap.x], [gap.y, E]]:
		var a: float = seg[0]
		var b: float = seg[1]
		if b - a < 1.0:
			continue
		var bos: Array = []
		for kt: Array in kuleler:
			bos.append(Vector2(float(kt[0]) - 3.5, float(kt[0]) + 3.5))
		var gl := g.duplicate()
		gl["lod"] = 1
		# oyuncuya yakın (bölüm kesiminin 80 m'si) yakın katman, ötesi orta
		var yk0 := maxf(a, gap.x - 80.0) if b <= gap.x + 0.01 else a
		var yk1 := b if b <= gap.x + 0.01 else minf(b, gap.y + 80.0)
		if b <= gap.x + 0.01:
			if yk0 > a:
				DZ.govde(gor, a, yk0, gl, [], "HornSurOrta")
			DZ.govde(gor, yk0, b, g, [], "HornSurYakin")
		else:
			DZ.govde(gor, a, yk1, g, [], "HornSurYakin")
			if yk1 < b:
				DZ.govde(gor, yk1, b, gl, [], "HornSurOrta")
		DON.Mutfak.kati(gor, Vector3(b - a, h + 3.0, 3.0), Vector3((a + b) * 0.5, (h - 3.0) * 0.5, wall_z + 1.5))
		DZ.korkuluk(gor, a, b, g, bos)
		DZ.disler(gor, DZ.dis_dizisi(a + 1.0, 2.5, b - 0.5, 1.2, bos), 1.2, 0.6, g, 1811 + int(a))
	for i in kuleler.size():
		var kt: Array = kuleler[i]
		var kx: float = kt[0]
		var th2: float = kt[1]
		var yakin := absf(kx - (gap.x + gap.y) * 0.5) < 90.0
		DON.Mutfak.kati(gor, Vector3(7.0, th2 + 3.0, 7.0), Vector3(kx, (th2 - 3.0) * 0.5, wall_z + 1.2))
		DZ.kule(gor, {"cx": kx, "w": 7.0, "zi": wall_z + 1.2 + 3.5, "zo": wall_z + 1.2 - 3.5, "HT": th2, "yb": h, "pah": 0.45,
			"bat": 0.2, "tohum": 1830 + i * 7, "yarik": 2}, g if yakin else gl_of(g))
		if kt[2]:
			var top := Vector3(kx, th2 + SurKuleH, wall_z + 1.2)
			Props.cyl(gor, 0.06, 3.0, top + Vector3(0, 1.5, 0), Color("3a2a1e"), Vector3.ZERO, 6)
			preload("res://scripts/world/ist/kumas.gd").bayrak(parent, top + Vector3(0, 2.9, 0), Vector3.RIGHT, 1.6, 1.0, kt[3], [], 6)
	DZ.bitir(gor, "HornDenizBirlesik")
	# Surun üstünde savunanlar (uzak siluet): korkuluğun ardında
	var men: Array = []
	var x2 := -minf(500.0, E)
	while x2 < minf(500.0, E):
		if x2 < gap.x - 4.0 or x2 > gap.y + 4.0:
			var ic := false
			for kt2: Array in kuleler:
				ic = ic or absf(x2 - float(kt2[0])) < 3.8
			if not ic:
				men.append(Transform3D(Basis(Vector3.UP, PI), Vector3(x2, h, wall_z + 1.0)))
		x2 += rng.randf_range(10.0, 26.0)
	Garrison.far_men(parent, men, Garrison.COATS)


const SurKuleH := 1.2


static func gl_of(g: Dictionary) -> Dictionary:
	var gl := g.duplicate()
	gl["lod"] = 1
	return gl


## Surun ardında şehir: Blakherna yamacı.
static func _city(parent: Node3D, wall_z: float, hf: Callable, rng: RandomNumberGenerator) -> void:
	var hx: Array = []
	var hc: Array = []
	var wd := Dressing.new(184)
	wd.chunk = 160.0
	for i in 1300:
		# İlk 560 ev sura yakın sık mahalleler; kalanı yamaca yayılır
		var x := rng.randf_range(-330.0, 330.0) if i < 560 else rng.randf_range(-680.0, 680.0)
		var z := wall_z + 12.0 + (rng.randf() * 130.0 if i < 560 else 60.0 + pow(rng.randf(), 1.3) * 420.0)
		var near := z < wall_z + 70.0
		# Sura yakın evler alçak (surun ardında kalır, çatıları görünür); uzaktakiler yamaçta yükselir
		var s := Vector3(rng.randf_range(5.0, 10.0), rng.randf_range(4.5, 7.5) if near else rng.randf_range(4.5, 10.0), rng.randf_range(5.0, 9.0))
		var yaw := rng.randf_range(-0.2, 0.2)
		var y: float = hf.call(x, z)
		hx.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(s), Vector3(x, y - 0.4, z)))      # önce ölçek sonra dönüş: köşe dik kalır, pencere yüzeyde
		hc.append([Color("d8c4a4"), Color("c8a888"), Color("b89a80"), Color("d0b890"), Color("c89a78"), Color("b8b0a0")][i % 6])
		if near:
			# Suya bakan cephede pencereler ve kapı
			wd.at(Vector3(x, y - 0.4, z), yaw)
			var nw := int(s.x / 2.2)
			for k in nw:
				for f in (2 if s.y > 6.0 else 1):
					wd.box(Vector3(0.7, 1.0, 0.08), Vector3(-s.x * 0.5 + (k + 0.5) * s.x / nw, 2.4 + f * 2.6, -s.z * 0.5 - 0.03), Color("3a2a20"))
			wd.box(Vector3(1.1, 2.0, 0.08), Vector3(rng.randf_range(-s.x * 0.3, s.x * 0.3), 1.4, -s.z * 0.5 - 0.03), Color("5a3a22"))
	Scenery.scatter(parent, Scenery.house_mesh(), hx, hc)
	wd.build(parent)
	var kd := Dressing.new(563)
	kd.chunk = 160.0
	for i in 12:
		var p := Vector3(rng.randf_range(-560.0, 560.0), 0, wall_z + rng.randf_range(40.0, 380.0))
		p.y = hf.call(p.x, p.z) - 0.3
		var r := rng.randf_range(5.0, 8.0)
		Scenery.UZAK.kilise(kd, p, r, PI * 0.5 + 0.16 * sin(p.x))
	kd.build(parent)
	# Blakherna sarayı (Tekfur Sarayı gibi: tuğla-taş bantlı üç katlı cephe, kemerli pencereler) ve Kariye'nin kubbesi
	var bp := Vector3(-90.0, 0, wall_z + 70.0)
	bp.y = hf.call(bp.x, bp.z) - 0.5
	Props.set_pattern(Props.box(parent, Vector3(28.0, 20.0, 14.0), bp + Vector3(0, 10.0, 0), Color.WHITE), Color("c89a78"), "tekfur")
	for k in 6:
		for f in 2:
			Props.box(parent, Vector3(1.6, 2.6, 0.2), bp + Vector3(-10.0 + k * 4.0, 8.0 + f * 6.0, -7.05), Color("2a2018"))
	Props.box(parent, Vector3(29.0, 0.8, 15.0), bp + Vector3(0, 20.2, 0), Color("a86a4a"))
	for k in 12:
		Props.box(parent, Vector3(1.2, 1.2, 1.2), bp + Vector3(-13.5 + k * 2.45, 21.2, -7.0), Color("b8906a"))
	var cp := Vector3(70.0, 0, wall_z + 150.0)
	cp.y = hf.call(cp.x, cp.z) - 0.3
	Props.box(parent, Vector3(22.0, 12.0, 18.0), cp + Vector3(0, 6.0, 0), Color("c08068"))
	Props.cyl(parent, 5.5, 4.0, cp + Vector3(0, 14.0, 0), Color("c8a890"), Vector3.ZERO, 14)
	Props.ball(parent, 5.7, cp + Vector3(0, 16.0, 0), Color("7a8898"), Vector3(1, 0.7, 1), 14)
	var cyp: Array = []
	for i in 300:
		var x := rng.randf_range(-680.0, 680.0)
		var z := wall_z + rng.randf_range(8.0, 480.0)
		var sc := rng.randf_range(0.9, 1.5)
		cyp.append(Scenery._t(Vector3(x, hf.call(x, z) - 0.1, z), Vector3.ZERO, Vector3(sc, sc * 1.2, sc)))
	Scenery.scatter(parent, Scenery.cypress_mesh(), cyp, [])


## Osmanlı kıyısı: ordugâh tepelerde, kıyı boyunca köprü malzemesi ve çalışanlar, demirli kadırgalar ve kayıklar.
static func _ottoman_shore(parent: Node3D, work: Rect2, hf: Callable, rng: RandomNumberGenerator, world := false, bolge := "") -> void:
	var avoid := [Rect2(-800.0, -70.0, 1600.0, 1200.0)]      # kıyı şeridi ve su: çadır da ağaç da yok
	if work.size != Vector2.ZERO:
		avoid.append(work.grow(26.0))
	var E := WORLD_E if world else 700.0
	# Kıyı yolu (acikdunya/halic_yolu.gd) ve doğuda suya dönen yer: çadır, ağaç, çalı, eşya konmaz
	var yolda := func(_q: Vector2) -> bool: return false
	if bolge == "horn_bridge":
		var Yol = load("res://scripts/acikdunya/halic_yolu.gd")
		yolda = func(q: Vector2) -> bool: return q.x > 40.0 and absf(q.y - (float(Yol.eksen_x(-90.0 - q.x)) + 762.0)) < 6.5
		for lx in range(60, int(E) + 8, 8):
			avoid.append(Rect2(lx - 5.0, float(Yol.eksen_x(-90.0 - lx)) + 762.0 - 6.0, 10.0, 12.0))
		avoid.append_array([Rect2(180.0, -105.0, 60.0, 60.0), Rect2(196.0, -150.0, 60.0, 60.0)])
	var kiyida := func(x_: float, z_: float) -> float:
		if bolge != "" and x_ > DOGU_ERIR:
			while z_ > -200.0 and float(hf.call(x_, z_)) < 0.75:
				z_ -= 3.0
		return z_
	if world:
		# Bölümün çevresi: yakın ordugâh ve ağaçlar (ötesi dünyanın kuzey kıyısı)
		Scenery.camp(parent, Vector3(0, 0, -150), 0.0, 150.0, 260, avoid, hf, 18301, false)
		Scenery.trees(parent, Vector3(0, 0, -150), 40.0, 170.0, 90, avoid, hf, 18305)
	else:
		var uzak := {}      # üç ordugâhın siluetleri birlikte (Crowd.uzak_kur)
		Scenery.camp(parent, Vector3(0, 0, -300), 0.0, 260.0, 900, avoid, hf, 18301, false, true, uzak)
		for sx: float in [-1.0, 1.0]:
			Scenery.camp(parent, Vector3(sx * 400.0, 0, -240), 0.0, 210.0, 380, avoid, hf, 18302 + int(sx), false, true, uzak)
		Crowd.uzak_kur(parent, uzak)
		Scenery.trees(parent, Vector3(0, 0, -260), 40.0, 300.0, 260, avoid, hf, 18305)
		for sx: float in [-1.0, 1.0]:
			Scenery.trees(parent, Vector3(sx * 470.0, 0, -200), 20.0, 220.0, 150, avoid, hf, 18306 + int(sx))
	_yamac_ortusu(parent, work, hf, E, yolda)
	# Kıyı boyunca: fıçı dağları, kalas istifleri, halat, tezgâh, araba, çadır; askerler ve işçiler
	var d := Dressing.new(183)
	d.chunk = 160.0
	var men: Array = []
	var fici: Array = []
	var kalas: Array = []
	var x := -minf(420.0, E - 10.0)
	while x < minf(420.0, E - 10.0):
		x += rng.randf_range(9.0, 18.0)
		var z := rng.randf_range(-40.0, -12.0)
		z = kiyida.call(x, z)
		if work.size != Vector2.ZERO and work.grow(6.0).has_point(Vector2(x, z)):
			continue
		var p := Vector3(x, hf.call(x, z), z)
		var kind := rng.randi() % 6
		var don := rng.randf() * TAU
		d.at(p, don)
		var yer := Transform3D(Basis(Vector3.UP, don), p)
		match kind:
			0, 1:
				# Fıçı dağı: yatık fıçılar, üç kat
				for k in 12:
					rng.randf()      # rastgele sıra eskisi gibi kalsın
				for eng: Array in fici_dagi(fici, yer, [4, 1, 3, 0, 2, 5][int(absf(x) * 0.7) % 6], int(absf(x))):
					d.solid(eng[0], eng[1])      # içinden yürünüyordu (18 kendi istiflerini katılaştırıyor)
			2:
				for i in 7:
					for m in 2:
						kalas.append([yer, Vector3(3.6 - 0.15 * ((i + m) % 3), 0.08, 0.25), Vector3(-0.14 + m * 0.28, 0.1 + i * 0.11, 0.06 * sin(i * 2.0 + m)), Color("9a7248").darkened(((i + m) % 3) * 0.07), Vector3(0, 90, 0)])
				d.solid(Vector3(0.56, 0.84, 3.6), Vector3(0, 0.42, 0))
				Stage.rope_coil(parent, yer * Vector3(1.2, 0, 0.8), 0.28, 3.0, 0.03)
			3:
				# Fıçı arabası: iki tekerlek, üstünde dikili fıçılar, oku yerde
				if not d.gmodel("kagni2", Vector3(0, 0, 0.85), 0.0, GModel.gercek_hedef("kagni2", {"kat": "ahsap", "carpan": 0.85})):
					d.box(Vector3(1.6, 0.14, 2.6), Vector3(0, 0.75, 0), WOOD)
					for sx: float in [-0.95, 0.95]:
						d.cyl(0.6, 0.12, Vector3(sx, 0.6, 0), Color("4a3020"), Vector3(0, 0, 90), 10)
				for k in 3:
					fici.append(yer * Transform3D(Basis(Vector3.UP, k * 2.0), Vector3(1.75 - k * 0.12, 0.6, -1.0 + k * 0.95)))
			4:
				# Marangoz tezgâhı: üç kalas tabla, dört eğik ayak, üstünde yontulan tahta
				d.solid(Vector3(2.3, 0.86, 0.9), Vector3(0, 0.43, 0))
				for m in 3:
					kalas.append([yer, Vector3(2.3, 0.07, 0.28), Vector3(0.02 * m, 0.8, -0.3 + m * 0.3), WOOD.darkened(0.06 * m)])
				for k in 4:
					var ax := -0.9 + (k % 2) * 1.8
					var az := -0.32 + (k / 2) * 0.64
					kalas.append([yer, Vector3(0.09, 0.84, 0.09), Vector3(ax * 1.05, 0.39, az * 1.15), WOOD.darkened(0.3), Vector3(rad_to_deg(-az * 0.24), 0, ax * 6.0)])
				kalas.append([yer, Vector3(1.9, 0.045, 0.24), Vector3(0.2, 0.86, 0.1), Color("b8905a"), Vector3(0, 5, 0)])
			_:
				d.hay(Vector3.ZERO)
		for k in rng.randi_range(1, 3):
			var q := p + Vector3(rng.randf_range(-2.5, 2.5), 0, rng.randf_range(1.2, 2.5))
			q.y = hf.call(q.x, q.z)
			men.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU), q), COATS[rng.randi() % COATS.size()]])
	d.build(parent)
	_yigin(parent, fici, kalas)
	figures(parent, men)
	# Kıyıya yakın çadırlar
	for i in 16:
		var p := Vector3(rng.randf_range(-minf(360.0, E - 10.0), minf(360.0, E - 10.0)), 0, rng.randf_range(-60.0, -44.0))
		if work.size != Vector2.ZERO and work.grow(10.0).has_point(Vector2(p.x, p.z)):
			continue
		p.z = kiyida.call(p.x, p.z)
		if yolda.call(Vector2(p.x, p.z)):
			# Kıyı yolunun üstüne düşen çadır yolun 10 m kenarına çekilir
			var yz := float(load("res://scripts/acikdunya/halic_yolu.gd").eksen_x(-90.0 - p.x)) + 762.0
			p.z = yz + (10.0 if p.x < DOGU_ERIR else -10.0)
		p.y = hf.call(p.x, p.z) - 0.1
		var yc := rng.randf_range(2.0, 2.8)
		var dik := _cadir_seti(parent, p, yc, hf, i)
		if dik > 0.0:
			p.y = dik
		var t := Night.tent(parent, p, yc, Color("e0d4b8"), [Color("8a2b22"), Color("2f5fa8"), Color("3a6b3a")][i % 3])
		t.rotation.y = rng.randf() * TAU
		if dik > 0.0:
			t.rotation.y = (t.rotation.y - PI) * 0.18      # yamaçta kapı aşağı, denize bakar
	# Demirli kadırgalar (kıçları kıyıya) ve Haliç'te kayıklar
	var kad := [[], []]
	for i in 9:
		var gx := 70.0 + i * 26.0 + rng.randf_range(-4.0, 4.0)
		var gz := 13.0 + rng.randf_range(-1.5, 1.5)
		kad[i % 2].append(_kadirga_xf(Vector3(gx, 0, gz), rng.randf_range(-0.08, 0.08)))
	for i in 5:
		var gx := -90.0 - i * 30.0 + rng.randf_range(-4.0, 4.0)
		var gz := 12.0 + rng.randf_range(-1.5, 1.5)
		kad[i % 2].append(_kadirga_xf(Vector3(gx, 0, gz), rng.randf_range(-0.08, 0.08)))
	DON.gemiler(parent, kad[0], "osm_suda")
	DON.gemiler(parent, kad[1], "osm2_suda")
	var kay: Array = []
	for i in 10:
		var bx := rng.randf_range(-70.0, 70.0)
		if absf(bx) < 12.0:
			bx = signf(bx if bx != 0.0 else 1.0) * rng.randf_range(12.0, 40.0)
		var bz := rng.randf_range(4.0, 12.0)
		kay.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(bx, 0, bz)))
	kayiklar(parent, kay)


## Yamaçtaki çadırın altına düzlenmiş toprak set (alt ucu havada duruyordu): çevresi yamacı izler, etek her yanda toprağa girer
## (dikdörtgen set yokuş aşağı yanda boşta kalıyor, altı kara görünüyordu). Döner: setin üstü (çadırın tabanı); yer düzse 0
static func _cadir_seti(parent: Node3D, p: Vector3, r: float, hf: Callable, tohum: int) -> float:
	const YON := 32
	const HALKA := 6
	var R := r + 0.7
	var az := INF
	var cok := -INF
	for k in YON:
		var q := Vector2(p.x, p.z) + Vector2.from_angle(TAU * k / YON) * (r + 0.4)
		var y: float = hf.call(q.x, q.y)
		az = minf(az, y)
		cok = maxf(cok, y)
	if cok - az < 0.45:
		return 0.0
	var ust := lerpf(az, cok, 0.72)
	var nz := FastNoiseLite.new()
	nz.seed = 1800 + tohum
	nz.frequency = 0.45
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.add_vertex(Vector3(0, 0, 0))
	for k in YON:
		var d := Vector2.from_angle(TAU * k / YON)
		# Eteğin yamaca değdiği yer (52 derecelik dökme toprak)
		var s := 0.35
		while s < 9.0 and ust - s * 1.28 > float(hf.call(p.x + d.x * (R + s), p.z + d.y * (R + s))):
			s += 0.35
		s *= 1.0 + 0.16 * nz.get_noise_2d(d.x * 5.0, d.y * 5.0)
		var son: float = float(hf.call(p.x + d.x * (R + s), p.z + d.y * (R + s))) - ust - 0.35
		for h in HALKA + 1:
			var u := float(h) / HALKA      # 0: düzlüğün kenarı, 1: toprağın içinde
			var ra := R + s * u
			var y := minf(son, -0.3) * lerpf(u * u * (3.0 - 2.0 * u), u, 0.6) + nz.get_noise_2d(d.x * ra * 2.0 + 40.0, d.y * ra * 2.0) * 0.22 * sin(PI * u)
			st.add_vertex(Vector3(d.x * ra, y, d.y * ra))
	for k in YON:
		var a := 1 + k * (HALKA + 1)
		var b := 1 + ((k + 1) % YON) * (HALKA + 1)
		for q: int in [0, a, b]:
			st.add_index(q)
		for h in HALKA:
			for q: int in [a + h, a + h + 1, b + h + 1, a + h, b + h + 1, b + h]:
				st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Cadir_Seti"
	mi.mesh = st.commit()
	mi.material_override = load("res://scripts/level/moloz.gd").toprak_mat(Color("8a7450"))
	mi.position = Vector3(p.x, ust, p.z)
	parent.add_child(LowPoly.solid(mi))
	return ust - 0.03


## Ordugâhın ardındaki yamaç dümdüz, tek renk bir perdeydi: öbek öbek kuru çalı, defne ve yerden çıkan kaya. Kendi rastgele
## sırası var (çadırların ve askerlerin yeri değişmez).
static func _yamac_ortusu(parent: Node3D, work: Rect2, hf: Callable, E: float, yolda: Callable) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 1907
	var bitki := {"cali": [], "defne": []}
	var tas: Array = []
	for o in 74:
		var c := Vector2(rn.randf_range(-E + 12.0, E - 12.0), rn.randf_range(-minf(205.0, E - 10.0), -52.0))
		var gen := rn.randf_range(2.0, 7.5)
		for k in rn.randi_range(4, 11):
			var q := c + Vector2.from_angle(rn.randf() * TAU) * gen * sqrt(rn.randf()) * Vector2(1.7, 0.8)      # eşyükseltiye yatık öbek
			if work.size != Vector2.ZERO and work.grow(7.0).has_point(q):
				continue
			var y: float = hf.call(q.x, q.y)
			var r := rn.randf()
			if r < 0.72:
				(bitki["cali"] as Array).append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3(1.25, rn.randf_range(0.7, 1.05), 1.25) * rn.randf_range(0.4, 1.15)), Vector3(q.x, y - 0.06, q.y)))
			elif r < 0.78:
				(bitki["defne"] as Array).append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * rn.randf_range(1.5, 2.6)), Vector3(q.x, y - 0.1, q.y)))
			else:
				tas.append([Vector3(q.x, y - 0.12, q.y), rn.randf_range(0.3, 0.95), false])
	var uygun := func(o: Vector3) -> bool: return o.y > 0.35 and not yolda.call(Vector2(o.x, o.z))      # rastgele sıra bozulmadan sonradan elenir
	for k: String in bitki:
		bitki[k] = (bitki[k] as Array).filter(func(t: Transform3D) -> bool: return uygun.call(t.origin))
	tas = tas.filter(func(t: Array) -> bool: return uygun.call(t[0]))
	DON.bitkiler(parent, bitki, 520.0, [Color(1.2, 1.1, 0.72), Color(1.05, 1.05, 0.78), Color(1.32, 1.12, 0.66), Color(0.95, 1.05, 0.8)])
	preload("res://scripts/level/moloz.gd").serp(parent, tas, rn, "YamacKayasi")


## [Transform3D, kaftan rengi] listesi → her renk bir MultiMesh (uzak askerler). Mızraklılar nöbette; ötekiler ikişer
## ikişer konuşur (biri anlatır, yanındaki kolunu bağlamış ya da ellerini ardına almış dinler): hepsi aynı duruşta tek sıraydı
const DURUS := [["bork", "spear", ""], ["bork", "", "arms_folded"], ["turban", "", "sohbet_el"], ["bork", "spear", ""], ["bork", "", "hands_behind"], ["turban", "", "sohbet_dinle"]]
static func figures(parent: Node3D, list: Array, solid := false) -> void:
	var items: Array = []
	for i in list.size():
		var xf: Transform3D = list[i][0]
		var d: Array = DURUS[i % 6]
		var es := i + 1 if i % 3 == 1 else (i - 1 if i % 3 == 2 else -1)      # konuştuğu kişi
		var don := 0.22 * sin(i * 2.9)
		if es >= 0 and es < list.size():
			var y: Vector3 = (list[es][0] as Transform3D).origin - xf.origin
			if Vector2(y.x, y.z).length() < 3.0:
				xf.basis = Basis(Vector3.UP, atan2(y.x, y.z))
		xf.basis = Basis(Vector3.UP, don) * xf.basis * Basis.from_scale(Vector3.ONE * (1.0 + 0.045 * sin(i * 1.7)))
		xf.origin += Vector3(0.2 * sin(i * 4.3), 0, 0.2 * cos(i * 3.1))
		items.append([xf, {"side": "O", "coat": list[i][1], "hat": d[0], "arm": d[1], "pose": d[2]}])
	Crowd.place(parent, items, true, solid, null, "saf")      # çiftleri yukarıda kendisi kurar, mızraklılar nöbette


## Kadırga: uzun alçak gövde (baş +z, suya), direk ve sarılı yelken, iki yanda kürek sırası, kıçta köşk, sancak.
static func galley(parent: Node3D, p: Vector3, yaw: float, lantern := false) -> Node3D:
	var g := Node3D.new()
	g.transform = _kadirga_xf(p, yaw)
	parent.add_child(g)
	DON.gemiler(g, [Transform3D.IDENTITY], "osm_suda" if int(absf(p.x * 3.0 + p.z)) % 2 == 0 else "osm2_suda")
	if lantern:
		for f: Array in FENERLER:
			DON.fener(g, f[0], f[1])
	return g


const FENERLER := [[Vector3(0, 3.3, 7.0), 0.17], [Vector3(0.3, 7.6, -1.5), 0.12]]      # kıç feneri köşkün arkasında, ikincisi direkte


## Demirli filo: galley (fenerli) ve rowboat'un görünüşü, gövdeler ve fenerlerin demiriyle camı ortak çizimde (her gemi parça
## parça ayrı çiziliyordu). kad: [[yer, yön]…], kay: [[yer, yön]…]. Ekran dışı elemesi sürsün diye filo x'te iki öbektir.
## Alev ve hale tek tek kalır (evreleri yerlerinden gelir).
static func demirli_filo(parent: Node3D, kad: Array, kay: Array) -> void:
	var govde := {}      # "tür|öbek" → [Transform3D]
	var orta := 0.0
	for k: Array in kad:
		orta += (k[0] as Vector3).x / kad.size()
	var fen := {}        # "ad|öbek" → [örnek parça, [Transform3D]]
	for k: Array in kad:
		var p: Vector3 = k[0]
		var ob := 0 if p.x < orta else 1
		var key := "%s|%d" % ["osm_suda" if int(absf(p.x * 3.0 + p.z)) % 2 == 0 else "osm2_suda", ob]
		if not govde.has(key):
			govde[key] = []
		(govde[key] as Array).append(_kadirga_xf(p, k[1]))
		var g := Node3D.new()
		g.transform = _kadirga_xf(p, k[1])
		parent.add_child(g)
		for f: Array in FENERLER:
			var fn: Node3D = DON.fener(g, f[0], f[1])
			for ad: String in ["Demir", "Cam"]:
				var m: MeshInstance3D = fn.get_node(ad)
				var fk := "%s|%d" % [ad, ob]
				if not fen.has(fk):
					fen[fk] = [m.mesh, m.material_override, m.cast_shadow, []]
				(fen[fk][3] as Array).append(g.transform * fn.transform * m.transform)
				m.free()
	for key: String in govde:
		DON.gemiler(parent, govde[key], key.get_slice("|", 0))
	for fk: String in fen:
		var q: Array = fen[fk]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = q[0]
		mm.instance_count = (q[3] as Array).size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, q[3][i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "Fener" + fk.get_slice("|", 0)
		mi.multimesh = mm
		mi.material_override = q[1]
		mi.cast_shadow = q[2]
		mi.set_meta("no_walk", true)
		parent.add_child(mi)
	var ky: Array = []
	for k: Array in kay:
		var g := Node3D.new()
		g.position = k[0]
		g.rotation.y = k[1]
		parent.add_child(g)
		ky.append(g.transform)
		_kurekci(g, [Transform3D.IDENTITY])
	DON.gemiler(parent, ky, "kayik_kurek")


## Kadırganın yeri: başı suya (+z), kıçı kıyıya
static func _kadirga_xf(p: Vector3, yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw + PI).scaled(Vector3.ONE * 1.22), p + Vector3(0, -0.65, 0))      # karina yerelde 0,2: 0,4 m su çeker (6 cm çekiyordu)


## Bir fıçı istifi (yer: tabanı; fıçılar yerel z boyunca yatar, x boyunca dizilir). Her yığın aynı üç kattı. tur:
## 0 dört-üç-iki, 1 küçük piramit ve yanında iki dikili, 2 yarısı alınmış istif ve önüne yuvarlanmış fıçı, 3 dikili iki sıra ve
## üstüne konanlar, 4 beş-dört-üç, 5 iki kat ve ucunda dikili fıçı. Döner: [[engel boyu, yeri (yerel)]…]
static func fici_dagi(fici: Array, yer: Transform3D, tur: int, t := 0) -> Array:
	var yat := func(p: Vector3, i: int, don := 0.0) -> void:
		fici.append(yer * Transform3D(Basis(Vector3.UP, don) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, i * 1.7 + t), p + Vector3(0, 0, 0.05 * sin(i * 2.3 + t))))
	var dik := func(p: Vector3, i: int) -> void:
		fici.append(yer * Transform3D(Basis(Vector3.UP, i * 2.1 + t), p + Vector3(0.03 * sin(i * 3.0 + t), 0.6, 0.03 * cos(i * 2.0))))
	var kat := func(n: Array, x0: float) -> void:
		for r in n.size():
			for k: int in n[r]:
				yat.call(Vector3(x0 + k * 0.82 + r * 0.41, 0.41 + r * 0.7, 0), k + r * 5)
	match posmod(tur, 6):
		0:
			kat.call([4, 3, 2], -1.2)
			return [[Vector3(3.4, 2.0, 1.2), Vector3(0, 0.7, 0)]]
		1:
			kat.call([3, 2, 1], -1.5)
			dik.call(Vector3(1.4, 0, -0.3), 1)
			dik.call(Vector3(1.55, 0, 0.6), 2)
			return [[Vector3(2.5, 1.7, 1.2), Vector3(-0.7, 0.85, 0)], [Vector3(0.9, 1.2, 1.7), Vector3(1.47, 0.6, 0.15)]]
		2:
			kat.call([4, 2], -1.2)
			yat.call(Vector3(0.75, 0.41, 1.55), 3, 0.55)
			return [[Vector3(3.4, 1.5, 1.2), Vector3(0, 0.75, 0)], [Vector3(1.2, 0.8, 1.2), Vector3(0.75, 0.4, 1.55)]]
		3:
			for i in 8:
				if i != 7:
					dik.call(Vector3(-1.27 + (i % 4) * 0.86, 0, -0.43 + (i / 4) * 0.86), i)
			dik.call(Vector3(-1.27, 1.2, -0.43), 9)
			dik.call(Vector3(-0.41, 1.2, -0.43), 10)
			dik.call(Vector3(-1.27, 1.2, 0.43), 11)
			return [[Vector3(3.4, 1.2, 1.7), Vector3(0, 0.6, 0)], [Vector3(1.7, 2.4, 1.7), Vector3(-0.85, 1.2, 0)]]
		4:
			kat.call([5, 4, 3], -1.6)
			return [[Vector3(4.2, 2.0, 1.2), Vector3(0, 0.7, 0)]]
	kat.call([4, 3], -1.45)
	dik.call(Vector3(1.75, 0, 0.1), 4)
	return [[Vector3(3.9, 1.5, 1.2), Vector3(0.1, 0.75, 0)]]


## Kıyı istifleri: çemberli gerçek fıçılar tek örnekli çizim, kalaslar tek ağ. kalas: [yer, boy, konum, renk, egim]
static func _yigin(parent: Node3D, fici: Array, kalas: Array) -> void:
	if not fici.is_empty():
		# Hepsi aynı modelin kopyasıydı, kapağı köşeliydi: iki ayrı ince fıçı (tıkaçlı ve kuşak tahtalı), beş ton
		var ayri := [[], []]
		for i in fici.size():
			(ayri[(i * 5 + i / 3) % 2] as Array).append(i)
		for tur in 2:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = DON.fici_ince(tur, 0.41, 1.2, WOOD)
			mm.instance_count = (ayri[tur] as Array).size()
			for n in mm.instance_count:
				var i: int = ayri[tur][n]
				mm.set_instance_transform(n, fici[i])
				mm.set_instance_color(n, [Color.WHITE, Color(0.9, 0.86, 0.8), Color(1.0, 0.9, 0.76), Color(0.7, 0.66, 0.62), Color(0.82, 0.8, 0.78)][(i * 7 + i / 5) % 5])      # yeni, eski, katranlı
			var mi := MultiMeshInstance3D.new()
			mi.name = "FiciDagi"
			mi.multimesh = mm
			mi.material_override = Props.fici_mat()
			parent.add_child(mi)
	var l: Array = []
	for k: Array in kalas:
		var yer: Transform3D = k[0]
		var eg: Vector3 = k[4] if k.size() > 4 else Vector3.ZERO
		l.append([k[1], yer * (k[2] as Vector3), k[3], yer.basis * Basis.from_euler(eg * (PI / 180.0))])
	if not l.is_empty():
		preload("res://scripts/level/mutfak.gd").kalaslar(parent, l)


## Küçük kayık: gövde, iki kürek, bir kürekçi.
static func rowboat(parent: Node3D, p: Vector3, yaw: float) -> Node3D:
	var g := Node3D.new()
	g.position = p
	g.rotation.y = yaw
	parent.add_child(g)
	kayiklar(g, [Transform3D.IDENTITY])
	return g


## Kürekçisi oturağında, kürekleri suda kayıklar (gövde + iki kutu kürek, içinde ayakta mızraklı asker vardı)
static func kayiklar(parent: Node3D, yerler: Array) -> void:
	DON.gemiler(parent, yerler, "kayik_kurek")
	_kurekci(parent, yerler)


static func _kurekci(parent: Node3D, yerler: Array) -> void:
	var items: Array = []
	for i in yerler.size():
		items.append([(yerler[i] as Transform3D) * Transform3D(Basis(), Vector3(0, 0.105, 0.16)), {"side": "O", "coat": COATS[i % COATS.size()], "hat": "turban", "arm": "", "pose": "row", "model": ["azap3a", "azap3c"][i % 2]}])
	Crowd.place(parent, items, true)
