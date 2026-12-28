class_name IstSurlarAyrinti
extends RefCounted
## Nisan 1453 izleri (yalnız lod 0): top oyukları, dibe düşen taşlar, kazık-fıçı-toprak onarımı (stauroma), iskele,
## sur üstü nöbetçi barınakları, mancınık, taş gülle yığınları, sancaklar, sarmaşık ve ot.

const C_WOOD := Color("7a5634")
const C_DARK := Color("2e2a25")
const C_SOOT := Color("5e584e")
const C_CHIP := Color("a89c86")


static func build(root: Node3D, lay: Dictionary, o: Dictionary) -> void:
	var d: Dictionary = lay["d"]
	var L: float = lay["L"]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(lay["rng_seed"]) + 77
	var dmg: float = float(o.get("hasar", 1.0))
	var stone: Color = o.get("tas", Color("cdbd9e"))
	var zi1: float = d["zi1"]
	var zo1: float = d["zo1"]
	var zo0: float = d["zo0"]
	var HW: float = d["HW"]
	var OH: float = d["OH"]
	var itx: Array = lay["itx"]
	var otx: Array = lay["otx"]
	var gw: float = lay["gw"]
	# Her öğenin kendi rasgele üreteci (ŞEHİR-3: IstSurlar.pencere ile pencere pencere kurulurken aynı sonuç)
	var sd := int(lay["rng_seed"]) + 77
	# TUR-7: dış kademe (dy): dış surun ova yüzündeki her şey (döküntü, çalı, iskele) terasın gerçek zemininde
	var dy := float(d.get("dis_dy", 0.0))
	# TUR-7: gedik aralıkları (oyulan sur): yüz ayrıntısı (oyuk, sarmaşık, çalı) gediğin boşluğunda kalmasın
	var gcut: Array = []
	for gx in o.get("gedik", []):
		gcut.append([float(gx) - IstSurlar.GEDIK_W * 0.5 - 2.5, float(gx) + IstSurlar.GEDIK_W * 0.5 + 2.5])
	var gedikte := func(x: float) -> bool:
		for c: Array in gcut:
			if x > float(c[0]) and x < float(c[1]):
				return true
		return false
	# ---- top oyukları (dış yüzlerde): TUR-7 tek ağ: düzensiz oyuk (koyu iç, kırık açık kenar, dökülmüş blok izleri),
	# incelen çatlaklar; dibinde dökülmüş taş (yerde). Baklava levha + çubuk yok.
	var iz := IstSurlar.KULE.Ag.new()
	var dok: Array = []
	var hits := int(round(L / 9.0 * dmg)) if bool(o.get("gulle_izi", true)) else 0
	for i in hits:
		rng = _rr(sd, 1, i)
		var on_outer := i % 2 == 0
		var x := rng.randf_range(-L * 0.5 + 3.0, L * 0.5 - 3.0)
		if gw > 0.0 and absf(x) < gw * 0.5 + 1.6:
			continue
		if not IstSurlar._ic(x) or gedikte.call(x):
			continue
		if on_outer:
			if o.has("poterna") and absf(float(o["poterna"]) - x) < 2.6:
				continue      # kapı kemerinin üstüne binen oyuk havada duruyordu
			if _near_tower(otx, x, float(d["OTW"]) * 0.5 + 1.2):
				continue
			var yy := rng.randf_range(maxf(1.4, dy + 2.0), OH - 1.0)
			_oyuk(iz, Vector3(x, yy, zo1), rng.randf_range(0.35, 0.7), rng)
			for j in 5:
				var sc := rng.randf_range(0.14, 0.32)
				dok.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())).scaled(Vector3(sc * 1.2, sc * 0.7, sc)),
					Vector3(x + rng.randf_range(-1.6, 1.6), dy + sc * 0.2, zo1 + rng.randf_range(0.3, 1.8))))
		else:
			var ok := true
			for tw in itx:
				if absf(float(tw["x"]) - x) < float(tw["w"]) * 0.5 + 1.2:
					ok = false
			if ok:
				_oyuk(iz, Vector3(x, rng.randf_range(OH + 0.6, HW - 1.0), zi1), rng.randf_range(0.4, 0.8), rng)
	iz.mesh_ekle(root, _iz_mat(), "Tas_GulleIzi", false)
	if dok.size() > 0:
		Scenery.scatter(root, IstSurlar.KULE.kaya_mesh(), dok, [], load("res://scripts/world/ist/sur_gorunus.gd").kaya_tas_mat())
	# ---- stauroma: dış sur tepesinde tahta perde, toprak dolu fıçılar (korkuluk üstünde) ve kazıklar
	var n_st := 2 + int(dmg * 2.0)
	for i in n_st:
		rng = _rr(sd, 2, i)
		var x := rng.randf_range(-L * 0.5 + 8.0, L * 0.5 - 8.0)
		if gw > 0.0 and absf(x) < gw * 0.5 + 3.0:
			continue
		if _near_tower(otx, x, float(d["OTW"]) * 0.5 + 4.5) or not IstSurlar._ic(x):
			continue
		# TUR-7: gediğin yanında kurulmaz (gedik onarımı kendi parçalarını kurar; fıçılar açıkta kalıyordu)
		var gyakin := false
		for gx in o.get("gedik", []):
			if absf(x - float(gx)) < IstSurlar.GEDIK_W * 0.5 + 6.0:
				gyakin = true
		if gyakin:
			continue
		_stauroma(root, x, zo1 - IstSurlar.PARAPET_T, OH, rng)
	# ---- iskele (dış sur yüzünde): direkler, kirişler, tahta
	if otx.size() > 0:
		var sx: float = float(otx[0]) + 7.5
		if absf(sx) < L * 0.5 - 4.0 and IstSurlar._ic(sx):
			if not gedikte.call(sx):
				_scaffold(root, sx, zo1 + 0.15, OH * 0.7, dy)
	# ---- nöbetçi barınağı, taş gülle yığını ve sancak: iç kule tepelerinde
	for i in itx.size():
		rng = _rr(sd, 3, i)
		var tw: Dictionary = itx[i]
		var cx: float = tw["x"]
		if not IstSurlar._ic(cx):
			continue
		var w: float = tw["w"]
		var z0: float = -float(d["T"]) * 0.5 - 0.1
		var z1: float = float(d["T"]) * 0.5 + float(tw["p"]) + 0.15
		var HT: float = d["HT"]
		match i % 4:
			0:
				_hut(root, cx - w * 0.2, HT, (z0 + z1) * 0.5, rng)
				_flag(root, cx + w * 0.3, HT, z0 + 1.1, Color("8a1c1c"), Color("d9a82a"))
			1:
				_balls(root, cx, HT, z1 - 1.3, 4, rng)
				_mangonel(root, cx - 1.0, HT, (z0 + z1) * 0.5 - 0.4)
			2:
				_flag(root, cx, HT, z0 + 1.1, Color("1c3a8a"), Color("e8e0d0"))
				_balls(root, cx + w * 0.25, HT, z1 - 1.3, 3, rng)
			_:
				_hut(root, cx + w * 0.15, HT, (z0 + z1) * 0.5, rng)
	# ---- dış kule tepelerinde fıçı ve gülle
	for j in otx.size():
		rng = _rr(sd, 4, j)
		var ox: float = otx[j]
		if not IstSurlar._ic(ox):
			continue
		# gediğin yıktığı kule kurulmuyor (IstSurlar._run_ic'teki koşulun aynısı): fıçısı ve güllesi havada kalıyordu (22, 18)
		var yikik := false
		for gx in o.get("gedik", []):
			if absf(float(gx) - ox) < float(o.get("gedik_w", IstSurlar.GEDIK_W)) * 0.5 + float(d["OTW"]) * 0.5 + 1.0:
				yikik = true
		if yikik:
			continue
		if j % 2 == 0:
			_balls(root, ox + 0.5, d["OTH"], zo0 + 1.2, 3, rng)
		else:
			_barrel(root, Vector3(ox - 0.7, float(d["OTH"]), zo0 + float(d["OT"]) + 0.8), 0.9, true)
	# ---- sarmaşık YOK (TUR-7 ikinci geçiş): duvar yüzüne yapışık yaprak örtüsü uzaktan yeşil dama/kutu okunuyordu ("havada
	# duran kare yeşillikler"). Sur yüzünde bitki yalnız dipte (oturtma eteğinin ot / çalı öbekleri) kalır.
	_beden(root, lay, sd, stone)
	payandalar(root, lay, stone, 0)
	# ---- teras bitkisi (TUR-7): ince yapraklı ot tutamı ve seyrek alçak çalı (oturtma kitinin ağları; yuvarlak/altıgen
	# küre "nilüfer yaprağı" değil). Tozlu, solgun: sur ve zeminle aynı palet.
	var otlar: Array = []
	var calilar: Array = []
	rng = _rr(sd, 6, 0)
	for i in int(L * 0.5):
		var bz: float = rng.randf_range(float(d["zo1"]) + 0.8, float(d["zm0"]) - 2.2)
		var bx := rng.randf_range(-L * 0.5 + 2.0, L * 0.5 - 2.0)
		if gw > 0.0 and absf(bx) < gw * 0.5 + 2.0 or gedikte.call(bx):
			continue
		if not IstSurlar._ic(bx):
			continue
		var s := rng.randf_range(0.8, 1.5)
		var bas := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.7, 1.1), s))
		if i % 5 == 0:
			calilar.append(Transform3D(bas.scaled(Vector3(0.75, 0.6, 0.75)), Vector3(bx, dy - 0.06, bz)))
		else:
			otlar.append(Transform3D(bas, Vector3(bx, dy - 0.02, bz)))
			for k in 2:
				var s2 := s * rng.randf_range(0.5, 0.8)
				otlar.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s2, s2, s2)), Vector3(bx + rng.randf_range(-0.7, 0.7), dy - 0.02, bz + rng.randf_range(-0.6, 0.6))))
	var OTA := load("res://scripts/world/ist/sur_oturtma_ag.gd")
	if otlar.size() > 0:
		Scenery.scatter(root, OTA.ot_mesh(), otlar, [], _ot_mat())
	if calilar.size() > 0:
		Scenery.scatter(root, OTA.cali_mesh(), calilar, [], _ot_mat())


static var _otm: StandardMaterial3D


## Teras otu: köşe rengi × tozlu çarpan (ot kuru, çalı solgun zeytin; fosforlu yeşil değil)
static func _ot_mat() -> StandardMaterial3D:
	if _otm == null:
		_otm = StandardMaterial3D.new()
		_otm.vertex_color_use_as_albedo = true
		_otm.albedo_color = Color(0.86, 0.82, 0.70)
		_otm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_otm.roughness = 1.0
		_otm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return _otm


static func _rr(sd: int, kind: int, i: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sd * 131 + kind * 7919 + i * 104729
	return r


static func _near_tower(otx: Array, x: float, r: float) -> bool:
	for t in otx:
		if absf(float(t) - x) < r:
			return true
	return false


static var _iz_m: ShaderMaterial


static func _iz_mat() -> ShaderMaterial:
	if _iz_m == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode depth_draw_never, specular_disabled;
varying vec2 l;
varying float s;
varying vec3 yon;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float gn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
// oyuğun merkezden uzaklığı (1: kenar); kenar yönle ve taş sırasıyla değişir
float uzak(vec2 p) {
	float R = 0.47 + (gn(normalize(p + vec2(0.0001)) * 1.5 + s) - 0.5) * 0.24;      // yayvan, ezik daire (kollu biçim yıldız gibi okunuyordu)
	return length(p * vec2(0.9, 1.08)) / R + (gn(p * 6.3 + s * 1.7) - 0.5) * 0.22;
}
// derinlik: kırık kırık basamaklı çanak
float derin(vec2 p) {
	float t = 1.0 - smoothstep(0.12, 1.0, uzak(p));
	float k = gn(p * 8.5 + s * 2.3);
	return 0.5 * mix(t, floor(t * 3.0 + k) / 3.0, 0.4) * (0.82 + 0.36 * k);
}
void vertex() {
	l = COLOR.rg * 2.0 - 1.0;
	s = floor(COLOR.b * 60.0) * 1.37;
	vec3 goz = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	yon = VERTEX - goz;
}
void fragment() {
	vec3 d = normalize(yon);
	vec2 kay = d.xy / max(-d.z, 0.24);
	vec2 p = l;
	float z = 0.0;
	if (uzak(l) < 1.05) {      // yalnız oyuğun içinde: bakış ışını çanağın dibine dek yürür
		for (int i = 0; i < 10; i++) {
			if (derin(p) <= z) { break; }
			z += 0.05;
			p = l + kay * z;
		}
		// son adımı ikiye bölerek yüzeye oturt (eğik bakışta raf raf çizgiler kalıyordu)
		float az = max(z - 0.05, 0.0);
		float cz = z;
		for (int i = 0; i < 4; i++) {
			z = (az + cz) * 0.5;
			if (derin(l + kay * z) <= z) { cz = z; } else { az = z; }
		}
		p = l + kay * z;
	}
	float q = uzak(l);
	float ic = smoothstep(1.02, 0.94, q);
	float dr = derin(p);
	vec2 e = vec2(0.035, 0.0);
	vec3 n = normalize(vec3((derin(p + e.xy) - derin(p - e.xy)) / 0.07, (derin(p + e.yx) - derin(p - e.yx)) / 0.07, 0.8));
	float b = gn(p * 11.0 + s) * 0.6 + gn(p * 23.0 + s) * 0.4;
	// taze kırık taş → içte harçlı moloz çekirdek; dip gölgede
	vec3 c = mix(vec3(0.42, 0.37, 0.30), vec3(0.25, 0.205, 0.16), smoothstep(0.05, 0.4, dr)) * (0.68 + 0.64 * b);
	c *= 1.0 - 0.5 * smoothstep(0.08, 0.46, max(dr, z));      // dibi seçilir: gece kapkara leke kalıyordu
	c *= 1.0 - 0.45 * smoothstep(0.1, 0.9, n.y * -1.0) * ic;      // üst dudağın altı
	// kopmuş yüz: oyuğun çevresinde ince, düzensiz sıyrık
	float syr = smoothstep(1.62, 1.02, q + (gn(l * 9.0 + s) - 0.5) * 0.9) * (1.0 - ic);
	vec3 cs = vec3(0.36, 0.325, 0.27) * (0.75 + 0.5 * b);      // yeni kopmuş açık taş
	// çatlaklar
	float ct = 0.0;
	for (int k = 0; k < 5; k++) {
		float a = (float(k) + h21(vec2(s, float(k)))) * 1.2566;
		vec2 r = vec2(cos(a) * l.x + sin(a) * l.y, -sin(a) * l.x + cos(a) * l.y);
		r.y += (gn(vec2(r.x * 5.0 + s, float(k) * 7.0)) - 0.5) * 0.3 * smoothstep(0.2, 0.9, r.x);
		float boy = 0.62 + 0.36 * h21(vec2(float(k), s + 3.0));
		float w = 0.024 * (1.0 - smoothstep(0.3, boy, r.x));
		ct = max(ct, (1.0 - smoothstep(w * 0.45, w + 0.002, abs(r.y))) * step(0.25, r.x) * step(r.x, boy));
	}
	ct *= 1.0 - ic;
	ALBEDO = mix(mix(cs, vec3(0.03, 0.026, 0.022), ct), c, ic);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(mix(vec3(0.0, 0.0, 1.0), n, ic), 0.0)).xyz);
	ROUGHNESS = 1.0;
	ALPHA = max(max(ic, syr * 0.6), ct * 0.9) * (1.0 - smoothstep(0.93, 1.0, max(abs(l.x), abs(l.y))));
}
"""
		_iz_m = ShaderMaterial.new()
		_iz_m.shader = sh
	return _iz_m


## Gülle oyuğu (+z'ye bakan duvar yüzü): tek dörtgen, derinliği gölgelendiricide (bakışla kayan çanak, kırık basamaklar, harçlı
## çekirdek, sıyrık, çatlak). Eski hali düz çokgen halkalardı: surda hep aynı yıldız çıkartması gibi okunuyordu.
## Köşe rengi: r,g yerel köşe, b tohum.
static func _oyuk(ag, p: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	var t := rng.randf()
	for k in (2 if rng.randf() < 0.35 else 1):      # arada iki gülle yan yana
		var h := r * 2.5 * (1.0 if k == 0 else rng.randf_range(0.5, 0.75))
		var o := p + Vector3(0, 0, 0.012 + 0.004 * k)
		if k == 1:
			o += Vector3(r * rng.randf_range(1.0, 1.6) * (1.0 if rng.randf() < 0.5 else -1.0), r * rng.randf_range(-0.7, 0.7), 0)
			t = fposmod(t + 0.37, 1.0)
		for v: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
			ag.st.set_color(Color(v.x, v.y, t))
			ag.st.set_normal(Vector3.BACK)
			ag.st.add_vertex(o + Vector3((v.x * 2.0 - 1.0) * h, (v.y * 2.0 - 1.0) * h, 0))
		ag.n += 2


static func _barrel(root: Node3D, p: Vector3, daralt := 0.9, esya := false) -> void:
	# TUR-7: toprak dolu eski fıçı: yıpranmış gri-kahve tahta (güneşte turuncu kutu/silindir okunmasın); çarpışma aynı
	# TUR-10 (Bölüm 25 an_06, "büyük ve köşeli"): 10 köşeli düz silindir (çap 0,84 m) + 3 ayrı çember silindiri yerine tek
	# ağ: karınlı (uç çapı 0,54, karın 0,66 m, boy 0,92), 12 dilim, tahta tahta ton, demir çemberler, gömme kapak.
	# Çarpışma ESKİ silindirin dışbükey kabuğu (aynı; görünen ağ sonra değişir). Çizim: 4 düğüm → 1.
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(p.x * 131.0 + p.z * 17.0))
	var b := Props.cyl(root, 0.42, 0.95, p + Vector3(0, 0.475, 0), Color("665846"), Vector3.ZERO, 10, 0.38)
	var govde := Props.make_solid(b, daralt)
	b.mesh = _fici_ag()
	b.material_override = _fici_mat()
	b.rotation_degrees = Vector3(rng.randf_range(-2.5, 2.5), rng.randf_range(0.0, 360.0), rng.randf_range(-2.5, 2.5))
	if esya:
		EsyaFizik.kaydet_dugum(b, govde, "fici")      # dekor fıçısı (gedik barikatınınkiler değil): tekmede gövdeye döner


static var _fici: ArrayMesh
static var _fici_m: StandardMaterial3D


static func _fici_mat() -> StandardMaterial3D:
	if _fici_m == null:
		_fici_m = Props.mat(Color.WHITE).duplicate() as StandardMaterial3D
		_fici_m.vertex_color_use_as_albedo = true
	return _fici_m


## Fıçı ağı (merkez orijinde, boy 0,92; yerden 0,475 m'de duran eski silindirle aynı taban: −0,475)
static func _fici_ag() -> ArrayMesh:
	if _fici != null:
		return _fici
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 20      # 12 dilim ağızda ve karında köşeli okunuyordu (26'nın ilk karesi)
	var y0 := -0.475
	var H := 0.92
	var halkalar: Array = []     # [y, r, renk çarpanı (çember koyu)]
	# bütçe: 12 dilim × 6 bant + kapak ≈ 180 üçgen (eski 4 silindir: 160)
	var ys := [0.0, 0.05, 0.085, 0.27, 0.31, 0.5, 0.69, 0.73, 0.915, 0.95, 1.0]
	for t: float in ys:
		var r := 0.27 + 0.06 * sin(t * PI)          # karın
		var cember := (t >= 0.049 and t <= 0.086) or (t >= 0.914 and t <= 0.951) or (t > 0.26 and t < 0.32) or (t > 0.68 and t < 0.74)
		halkalar.append([y0 + t * H, r + (0.006 if cember else 0.0), cember])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	var tahta: Array = []
	for i in N:
		tahta.append(rng.randf_range(0.78, 1.08))
	# köşe rengi pişiricide DOĞRUSAL okunur (vertex_color_is_srgb kapalı): "6a5a46" sRGB yazılınca gece soluk lila-beyaz
	# okunuyordu (Bölüm 25 an_04). Yıllanmış koyu tahta ve demir, doğrusal değer
	var ahsap := Color(0.33, 0.26, 0.18)
	var demir := Color(0.1, 0.095, 0.09)
	for i in N:
		var a0 := TAU * i / N
		var a1 := TAU * (i + 1) / N
		for k in halkalar.size() - 1:
			var A: Array = halkalar[k]
			var B: Array = halkalar[k + 1]
			var cem: bool = A[2] and B[2] and float(B[0]) - float(A[0]) < 0.05      # yalnız dar bantlar çember
			var c: Color = demir if cem else ahsap * float(tahta[i])
			c.a = 1.0
			var p00 := Vector3(cos(a0) * A[1], A[0], sin(a0) * A[1])
			var p01 := Vector3(cos(a1) * A[1], A[0], sin(a1) * A[1])
			var p10 := Vector3(cos(a0) * B[1], B[0], sin(a0) * B[1])
			var p11 := Vector3(cos(a1) * B[1], B[0], sin(a1) * B[1])
			var nm := Vector3(cos((a0 + a1) * 0.5), (float(A[1]) - float(B[1])) / maxf(float(B[0]) - float(A[0]), 0.01), sin((a0 + a1) * 0.5)).normalized()
			# Yuvarlak gövde: köşe normali (iki yandan ortalama); her tahtanın kenarı derz gibi koyu
			var n0 := Vector3(cos(a0), nm.y, sin(a0)).normalized()
			var n1 := Vector3(cos(a1), nm.y, sin(a1)).normalized()
			var kc := c if cem else c * 0.72
			kc.a = 1.0
			for u: Array in [[p00, n0, kc], [p11, n1, c], [p10, n0, kc], [p00, n0, kc], [p01, n1, c], [p11, n1, c]]:
				st.set_color(u[2])
				st.set_normal(u[1])
				st.add_vertex(u[0])
	# gömme kapak (üst; 3 cm içeride), koyu tahta
	var yk := y0 + H - 0.03
	var rk := 0.255
	var kap := ahsap * 0.82
	kap.a = 1.0
	for i in N:
		var a0 := TAU * i / N
		var a1 := TAU * (i + 1) / N
		_ftri(st, Vector3(0, yk, 0), Vector3(cos(a1) * rk, yk, sin(a1) * rk), Vector3(cos(a0) * rk, yk, sin(a0) * rk), Vector3.UP, kap)
		# kapak ile ağız arasındaki iç bilezik
		var r2 := 0.27
		var q := [Vector3(cos(a0) * rk, yk, sin(a0) * rk), Vector3(cos(a1) * rk, yk, sin(a1) * rk),
			Vector3(cos(a1) * r2, y0 + H, sin(a1) * r2), Vector3(cos(a0) * r2, y0 + H, sin(a0) * r2)]
		var nb := -Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))
		_ftri(st, q[0], q[2], q[1], nb + Vector3.UP * 0.3, kap)
		_ftri(st, q[0], q[3], q[2], nb + Vector3.UP * 0.3, kap)
	_fici = st.commit()
	return _fici


## Üçgen; sarım istenen dış normale göre (Godot: ön yüz saat yönünde; KULE.Ag.tri ile aynı kural)
static func _ftri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, nrm: Vector3, col: Color) -> void:
	var cr := (b - a).cross(c - a)
	if cr.length_squared() < 1e-12:
		return
	if cr.dot(nrm) > 0.0:
		var t := b
		b = c
		c = t
	var nn := nrm.normalized()
	for v: Vector3 in [a, b, c]:
		st.set_color(col)
		st.set_normal(nn)
		st.add_vertex(v)


## Stauroma: dış sur yolunda toprak dolu fıçılar ve kazıklar. z: dış korkuluğun İÇ yüzü, y: sur yolu zemini.
## TUR-11 (Bölüm 25 an_04: "fıçılar korkuluğun ÜSTÜNDE duruyor, insan boyunda dev"): fıçılar korkuluğun üstünde (y = OH + 1,2,
## göz hizasında) duruyordu. Artık sur yolunun zemininde, korkuluğa yaslı (karın korkuluğa 4–6 cm değer), gerçek ölçek (boy
## 0,92, karın çapı 0,66 m). Çarpışma görünen karına daraltılmış (yarıçap ≈ 0,29): iç kenarı korkuluktan 0,57 m, sur yolu
## ortası (0,3 m'lik oyuncu kapsülü) serbest. Korkuluk üstündeki toprak yığını ve kalas (fıçısız havada kalıyordu) kaldırıldı;
## kazıklar fıçıların arasında, dibi sur yolunda, tepesi korkuluğa dayalı.
static func _stauroma(root: Node3D, x: float, z: float, y: float, rng: RandomNumberGenerator) -> void:
	for i in 4:
		_barrel(root, Vector3(x + i * 0.8 - 1.2 + rng.randf_range(-0.05, 0.05), y, z - 0.28 + rng.randf_range(-0.015, 0.015)), 0.7, true)
	var bz := z - 0.42
	var tz := z + 0.03
	var th := IstSurlar.PARAPET_H + 0.24
	var ln := Vector2(tz - bz, th).length()
	var aci := rad_to_deg(atan2(tz - bz, th))
	for i in 3:
		var sx := x - 0.8 + i * 0.8 + rng.randf_range(-0.03, 0.03)
		var k := Props.cyl(root, 0.055, ln, Vector3(sx, y + th * 0.5, (bz + tz) * 0.5), C_WOOD.darkened(0.2), Vector3(aci, 0.0, rng.randf_range(-3.0, 3.0)), 5, 0.035)
		k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _scaffold(root: Node3D, x: float, z: float, h: float, dy := 0.0) -> void:
	# direkler ve döşeme katı (içinden geçiliyordu); merdivenden döşemeye çıkılır
	for sx: float in [-1.0, 1.0]:
		for dz: float in [0.1, 1.3]:
			_kati(root, Vector3(0.14, h + 1.4 - dy, 0.14), Vector3(x + sx, (h + 1.3 + dy) * 0.5, z + dz))
	_kati(root, Vector3(2.5, 0.12, 1.24), Vector3(x, h * 0.8 + 0.035, z + 0.7))
	if dy >= -0.5:
		Kayit.tarifli(root, BEN, "_merdiven", [h * 0.86 + 0.1, rad_to_deg(atan2(0.9, h * 0.86)), Vector3(x, -0.1, z + 2.35)])
	if AYR.acik():
		# yuvarlak direkler, çapraz bağlar, aralıklı kalas döşeme, sağlam merdiven (kutu direk ve çıtaydı)
		var ds: Array = []
		for sx: float in [-1.0, 1.0]:
			for dz: float in [0.1, 1.3]:
				ds.append([Vector3(x + sx, dy - 0.15, z + dz), Vector3(x + sx, h + 1.35, z + dz), 0.065])
			for lvl: float in [0.4, 0.8, 1.0]:
				ds.append([Vector3(x + sx, h * lvl, z + 0.02), Vector3(x + sx, h * lvl, z + 1.42), 0.05])
			ds.append([Vector3(x + sx * 1.06, dy + 0.3, z + 0.1), Vector3(x + sx * 1.06, h * 0.8, z + 1.3), 0.035])
		for lvl: float in [0.4, 0.8, 1.0]:
			for dz: float in [0.1, 1.3]:
				ds.append([Vector3(x - 1.18, h * lvl - 0.07, z + dz + 0.06), Vector3(x + 1.18, h * lvl - 0.07, z + dz + 0.06), 0.045])
		ds.append([Vector3(x - 1.0, dy + 0.4, z + 1.38), Vector3(x + 1.0, h * 0.78, z + 1.38), 0.035])
		ds.append([Vector3(x - 1.0, h + 1.05, z + 1.36), Vector3(x + 1.0, h + 1.05, z + 1.36), 0.035])
		var g := Node3D.new()
		g.name = "Iskele"
		g.set_meta("no_walk", true)
		root.add_child(g)
		MUT.direkler(g, ds, C_WOOD, int(absf(x)) + 3)
		var kl: Array = []
		for pz in 5:
			kl.append([MUT.kalas_xf(Vector3(2.5 + 0.12 * (pz % 3), 0.05, 0.22), Vector3(x + 0.04 * (pz % 2), h * 0.8 + 0.07, z + 0.2 + pz * 0.245)), C_WOOD.lightened(0.06).darkened(0.07 * ((pz * 2) % 3))])
		MUT.kalaslar(g, kl)
		return
	# TUR-7: direkler terasın zeminine iner (dış kademe dy < 0 iken havada başlıyordu)
	for sx in [-1.0, 1.0]:
		for dz in [0.0, 1.2]:
			Props.cyl(root, 0.07, h + 1.4 - dy, Vector3(x + sx * 1.0, (h + 1.4 + dy) * 0.5, z + dz + 0.1), C_WOOD, Vector3.ZERO, 5)
	for lvl in [0.4, 0.8, 1.0]:
		Props.box(root, Vector3(2.2, 0.08, 0.1), Vector3(x, h * lvl, z + 0.1), C_WOOD.darkened(0.1))
		Props.box(root, Vector3(2.2, 0.08, 0.1), Vector3(x, h * lvl, z + 1.3), C_WOOD.darkened(0.1))
	for pz in 5:
		Props.box(root, Vector3(2.2, 0.06, 0.22), Vector3(x, h * 0.8 + 0.08, z + 0.2 + pz * 0.24), C_WOOD.lightened(0.05))


const AYR := preload("res://scripts/world/ist/ayrinti_model.gd")      # gerçek modelli eşya (altıgen gülle, kutu mancınık yerine)
const MUT := preload("res://scripts/level/mutfak.gd")

## Yontma taş gülle yüzeyi: taşçı kaleminin izleri, gözenek, leke (düz, boyalı top gibi duruyorlardı). Doku güllenin kendisine bağlı
static var _gulle_m: StandardMaterial3D
static func _gulle_mat() -> StandardMaterial3D:
	if _gulle_m == null:
		_gulle_m = load("res://scripts/level/karadan_kit.gd").yontma_mat(true).duplicate()
		_gulle_m.vertex_color_use_as_albedo = false
		_gulle_m.albedo_color = Color("9e9686")
		_gulle_m.uv1_scale = Vector3.ONE * 1.5
		_gulle_m.normal_scale = 1.25
	return _gulle_m


## Taş gülleler (yerleri verilen; tek çoklu ağ)
static func _gulleler(root: Node3D, yer: Array, r: float) -> void:
	var xs: Array = []
	for i in yer.size():
		xs.append(Transform3D(Basis.from_euler(Vector3(i * 1.7, i * 2.3, i * 0.9)) * Basis.from_scale(Vector3.ONE * r * 2.0), yer[i]))
	var g := Node3D.new()
	g.name = "Tas_Gulle"
	g.set_meta("no_walk", true)
	root.add_child(g)
	MUT.coklu(g, "esya_gulle", xs, {"duz": true, "doygunluk": 0.6})
	for c in g.get_children():
		if c is MultiMeshInstance3D:
			(c as MultiMeshInstance3D).material_override = _gulle_mat()


static func _model_var() -> bool:
	return AYR.acik() and EsyaModel.var_mi("esya_gulle")


# Kayda (KURULU KAYIT) kurucusuyla giren parçalar: betikli ya da hazır modelli
const Kayit := preload("res://scripts/level/kurulu_kayit.gd")
const BEN := "res://scripts/world/ist/surlar_ayrinti.gd"
const MUT_YOL := "res://scripts/level/mutfak.gd"


static func _merdiven(root: Node3D, boy: float, egim: float, yer: Vector3) -> Node3D:
	var lm := Ladder.new(boy, egim, C_WOOD)
	lm.position = yer
	root.add_child(lm)
	return lm


static func _kulube(root: Node3D, yer: Vector3) -> Node3D:
	var kl := AYR.ornek("nobetci_kulubesi") if AYR.acik() else null
	if kl != null:
		kl.position = yer
		kl.rotation.y = PI      # açık yüzü sur yoluna (−z)
		root.add_child(kl)
	return kl


static func _mancinik(root: Node3D, yer: Vector3) -> Node3D:
	var mk := Node3D.new()
	mk.position = yer
	mk.set_meta("no_walk", true)
	root.add_child(mk)
	if AYR._e(mk, "mancinik", Vector3(1.7, 2.2, 3.6), Vector3.ZERO, 0.0, {"doygunluk": 0.6}) == null:
		mk.free()
		return null
	return mk


static func _hut(root: Node3D, x: float, y: float, z: float, rng: RandomNumberGenerator) -> void:
	if Kayit.tarifli(root, BEN, "_kulube", [Vector3(x, y, z)]) != null:
		var kt := Props.cyl(root, 0.95, 1.9, Vector3(x, y + 0.95, z), C_WOOD, Vector3.ZERO, 10)
		Props.make_solid(kt, 0.9)
		kt.visible = false
		return
	# SUR-5: yuvarlak nöbetçi barınağı (kutu değil): taş dipli ahşap gövde, konik saz/kiremit çatı, karanlık kapı boşluğu
	var r := 0.95
	Props.cyl(root, r + 0.06, 0.5, Vector3(x, y + 0.25, z), Color("8a7f6c"), Vector3.ZERO, 10)
	var body := Props.cyl(root, r, 1.4, Vector3(x, y + 1.2, z), C_WOOD.lightened(0.05), Vector3.ZERO, 10)
	Props.set_pattern(body, C_WOOD.lightened(0.05), "wood")
	Props.make_solid(body, 0.9)
	var roof := Props.cyl(root, r + 0.35, 1.1, Vector3(x, y + 1.9 + 0.55, z), Color("6e5446"), Vector3.ZERO, 10, 0.05)
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var kp := Props.box(root, Vector3(0.62, 1.15, 0.05), Vector3(x, y + 0.98, z - r + 0.02), Color("15120f"))
	kp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _balls(root: Node3D, x: float, y: float, z: float, n: int, rng: RandomNumberGenerator) -> void:
	# taş gülle piramidi: n tabanlı üçgen dizilim (her sıra bir üstte), katı taban
	var r := 0.22
	var base := Props.solid(root, Vector3(n * r * 2.2 + 0.2, 0.12, n * r * 2.2 * 0.8 + 0.2), Vector3(x, y + 0.06, z), Color("8a7a60"))
	var yy := y + 0.12 + r
	if _model_var():
		# taban: iki kiriş üstünde kalaslar (parlak düz levhaydı); gülleler taş dokulu, iki sıra derin istif
		(base.get_child(0) as Node3D).visible = false
		var en := n * r * 2.2 + 0.2
		var kl: Array = []
		for k in 5:
			kl.append([MUT.kalas_xf(Vector3(en, 0.05, 0.2), Vector3(x, y + 0.095, z - 0.42 + k * 0.21)), C_WOOD.darkened(0.06 * ((k * 3) % 4))])
		for sx: float in [-0.36, 0.36]:
			kl.append([MUT.kalas_xf(Vector3(0.12, 0.07, 1.1), Vector3(x + sx * en, y + 0.035, z)), C_WOOD.darkened(0.25)])
		var kn := Node3D.new()
		kn.set_meta("no_walk", true)
		root.add_child(kn)
		MUT.kalaslar(kn, kl)
		var yer: Array = []
		for row in n:
			for sira in 2:
				var cnt := n - row
				if row == n - 1 and sira == 1:
					continue
				for i in cnt:
					yer.append(Vector3(x + (i - (cnt - 1) * 0.5) * r * 2.02, yy + row * r * 1.62, z + (sira - 0.5) * r * 2.02 * (1.0 if row < n - 1 else 0.0)))
		_gulleler(root, yer, r)
		return
	for row in n:
		var cnt := n - row
		for i in cnt:
			var bx := x + (i - (cnt - 1) * 0.5) * r * 2.1
			Props.ball(root, r, Vector3(bx, yy + row * r * 1.7, z), Color("6e6a62").lightened(rng.randf_range(0.0, 0.1)), Vector3.ONE, 7)


static func _flag(root: Node3D, x: float, y: float, z: float, c1: Color, c2: Color) -> void:
	Props.cyl(root, 0.05, 3.6, Vector3(x, y + 1.8, z), C_WOOD.darkened(0.2), Vector3.ZERO, 5)
	Props.cyl(root, 0.09, 0.14, Vector3(x, y + 3.65, z), Color("d9a82a"), Vector3.ZERO, 6)
	# TUR-12: ince çift yüzlü, rüzgârda dalgalanan bayrak (eski: 3 cm'lik kutu + kutu yama); direk kenarı sabit
	preload("res://scripts/world/ist/kumas.gd").bayrak(root, Vector3(x, y + 3.5, z), Vector3.BACK, 1.65, 1.0, c1, [[0.18, 0.33, 0.48, 0.67, c2]])


static func _mangonel(root: Node3D, x: float, y: float, z: float) -> void:
	# Alçak, gerili mancınık: iki ayak, eksen, uzun kol ve ağırlık sandığı (çatı üstü)
	_kati(root, Vector3(1.6, 1.7, 3.3), Vector3(x, y + 0.85, z))
	if AYR.acik() and Kayit.tarifli(root, BEN, "_mancinik", [Vector3(x, y, z)]) != null:
		return
	var w := C_WOOD.darkened(0.1)
	for sx in [-1.0, 1.0]:
		Props.box(root, Vector3(0.16, 1.9, 0.16), Vector3(x + sx * 0.8, y + 0.95, z - 0.45), w, Vector3(0, 0, -sx * 14.0))
		Props.box(root, Vector3(0.16, 1.9, 0.16), Vector3(x + sx * 0.8, y + 0.95, z + 0.45), w, Vector3(0, 0, -sx * 14.0))
		Props.box(root, Vector3(0.14, 0.14, 1.1), Vector3(x + sx * 0.55, y + 0.15, z), w)
	Props.cyl(root, 0.06, 1.8, Vector3(x, y + 1.82, z), Color("3a3634"), Vector3(0, 0, 90), 6)
	Props.box(root, Vector3(0.12, 0.14, 3.2), Vector3(x, y + 1.9, z), w.lightened(0.05), Vector3(24, 0, 0))
	Props.box(root, Vector3(0.7, 0.55, 0.6), Vector3(x, y + 0.95, z - 1.45), w.darkened(0.1))



## SUR-5 (B): beden ayrıntısı ve sur üstü savunma eşyası.
##   iç sur ova yüzünde su oluğu (çıkıntılı taş oluk + altında is/yosun akıntısı), şehir yüzünde payanda (şevli taş
##   destek), ova yüzünde örülmüş eski kapı izi (tuğla kemer + farklı tonda dolgu taşı);
##   yürüme yolunda korkuluğa yaslı ok sepetleri, taş yığınları (düzensiz kaya), kazanlar (yuvarlak; zift/su), kalas
##   istifi. Görünüm yalnız (çarpışmasız: yürüme yolunu kesmez).
## Payandalar (şehir yüzü): şevli taş destekler. Yakın ve orta katmanda aynı; katı (içinden yürünüyor, yaklaşınca birden
## beliriyorlardı).
static func payandalar(root: Node3D, lay: Dictionary, stone: Color, lod: int) -> void:
	var KULE = IstSurlar.KULE
	var d: Dictionary = lay["d"]
	var itx: Array = lay["itx"]
	var gw: float = lay["gw"]
	var zi0: float = d["zi0"]
	var tas = KULE.Ag.new()
	var var_mi := false
	for i in range(0, itx.size() - 1, 2):
		var xa: float = float(itx[i]["x"]) + float(itx[i]["w"]) * 0.5
		var xb: float = float(itx[i + 1]["x"]) - float(itx[i + 1]["w"]) * 0.5
		var xm := (xa + xb) * 0.5
		if xb - xa < 10.0 or (gw > 0.0 and absf(xm) < gw * 0.5 + 6.0) or not IstSurlar._ic(xm):
			continue
		if lay.has("in_x0") and xm > float(lay["in_x0"]) - 1.2 and xm < float(lay["in_x1"]) + 2.6:
			xm = float(lay["in_x1"]) + 2.8 if float(lay["in_x1"]) + 3.9 < xb else float(lay["in_x0"]) - 1.4      # merdivenin içinde kalmasın
		var pb := 1.6
		var ph := float(d["HW"]) * 0.72
		var dip := -0.8                       # yamaçta altı boş kalmasın
		var a0 := Vector3(xm - 0.9, dip, zi0)
		var a1 := Vector3(xm + 0.9, dip, zi0)
		var f0 := Vector3(xm - 0.9, dip, zi0 - pb)
		var f1 := Vector3(xm + 0.9, dip, zi0 - pb)
		var t0 := Vector3(xm - 0.8, ph, zi0 - 0.25)
		var t1 := Vector3(xm + 0.8, ph, zi0 - 0.25)
		var u0 := Vector3(xm - 0.8, ph, zi0)
		var u1 := Vector3(xm + 0.8, ph, zi0)
		tas.quad_auto(f0, f1, t1, t0, Vector3(0, 0.3, -1))
		tas.quad_auto(a0, f0, t0, u0, Vector3.LEFT)
		tas.quad_auto(a1, f1, t1, u1, Vector3.RIGHT)
		tas.quad(t0, t1, u1, u0, Vector3.UP)
		var_mi = true
		var body := StaticBody3D.new()
		body.name = "PayandaKati"
		var cs := CollisionShape3D.new()
		var hull := ConvexPolygonShape3D.new()
		hull.points = PackedVector3Array([a0, a1, f0, f1, t0, t1, u0, u1])
		cs.shape = hull
		body.add_child(cs)
		body.set_meta("no_climb", true)
		root.add_child(body)
	if var_mi:
		tas.mesh_ekle(root, KULE._tas_mat(stone, lod), "Payanda")


static func _kati(root: Node3D, boy: Vector3, yer: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = boy
	cs.shape = bs
	body.add_child(cs)
	body.position = yer
	root.add_child(body)


static func _beden(root: Node3D, lay: Dictionary, sd: int, stone: Color) -> void:
	var KULE = IstSurlar.KULE
	var d: Dictionary = lay["d"]
	var L: float = lay["L"]
	var zi0: float = d["zi0"]
	var zi1: float = d["zi1"]
	var HW: float = d["HW"]
	var itx: Array = lay["itx"]
	var gw: float = lay["gw"]
	var tas = KULE.Ag.new()
	var koyu = KULE.Ag.new()
	var tug = KULE.Ag.new()
	var kemer = KULE.Ag.new()
	var dolgu = KULE.Ag.new()
	var kaya: Array = []
	for i in range(itx.size() - 1):
		var xa: float = float(itx[i]["x"]) + float(itx[i]["w"]) * 0.5
		var xb: float = float(itx[i + 1]["x"]) - float(itx[i + 1]["w"]) * 0.5
		if xb - xa < 10.0:
			continue
		var xm := (xa + xb) * 0.5
		if gw > 0.0 and absf(xm) < gw * 0.5 + 6.0:
			continue
		var rng := _rr(sd, 9, i)
		# su olukları (iki tane)
		for k in 2:
			var ox := lerpf(xa, xb, 0.3 + 0.4 * k) + rng.randf_range(-1.0, 1.0)
			if IstSurlar._ic(ox):
				tas.kutu(Vector3(ox, HW - 0.55, zi1), Vector3.RIGHT, Vector3.BACK, 0.34, 0.26, 0.7)
				koyu.quad(Vector3(ox - 0.08, HW - 0.42, zi1 + 0.71), Vector3(ox + 0.08, HW - 0.42, zi1 + 0.71), Vector3(ox + 0.08, HW - 0.3, zi1 + 0.71), Vector3(ox - 0.08, HW - 0.3, zi1 + 0.71), Vector3.BACK)
				# akıntı izi (koyu ince şerit, aşağı doğru incelir)
				var y := HW - 0.6
				var w := 0.22
				while y > 1.0 and w > 0.04:
					koyu.quad(Vector3(ox - w, y - 1.2, zi1 + 0.012), Vector3(ox + w, y - 1.2, zi1 + 0.012), Vector3(ox + w * 1.1, y, zi1 + 0.012), Vector3(ox - w * 1.1, y, zi1 + 0.012), Vector3.BACK)
					y -= 1.2
					w *= 0.78
		# örülmüş eski kapı izi (ova yüzü, dipte)
		if i % 3 == 1 and IstSurlar._ic(xm):
			var bx := xm + rng.randf_range(-3.0, 3.0)
			var r := 1.3
			var hy := 2.0
			dolgu.quad(Vector3(bx - r, 0.0, zi1 + 0.02), Vector3(bx + r, 0.0, zi1 + 0.02), Vector3(bx + r, hy, zi1 + 0.02), Vector3(bx - r, hy, zi1 + 0.02), Vector3.BACK)
			for k in 8:
				var a := PI * float(k) / 8.0
				var b := PI * float(k + 1) / 8.0
				dolgu.tri(Vector3(bx, hy, zi1 + 0.02), Vector3(bx + cos(a) * r, hy + sin(a) * r, zi1 + 0.02), Vector3(bx + cos(b) * r, hy + sin(b) * r, zi1 + 0.02), Vector3.BACK)
			# TUR-14: kemer 9 iri tuğla kutusu (Props tuğla: parlak turuncu toon) değil, Romanos kemerinin kalemi (kesme taş kama
			# + üçer tuğla demeti, harç yatağı; sur taşı gölgelendiricisi), dış tuğla halkasız (küçük kapı)
			IstSurlarKapi.arch_ag(kemer, bx, hy - 0.12, r + 0.02, zi1, 1.0, IstSurlarKapi.C_BRICK, 0.08, 11, false)
			tas.kutu(Vector3(bx - r - 0.2, 0.0, zi1), Vector3.RIGHT, Vector3.BACK, 0.4, hy, 0.08)
			tas.kutu(Vector3(bx + r + 0.2, 0.0, zi1), Vector3.RIGHT, Vector3.BACK, 0.4, hy, 0.08)
		# sur üstü savunma eşyası (dış korkuluğa yaslı)
		var zp := zi1 - 0.45 - 0.45
		var ex := lerpf(xa, xb, rng.randf_range(0.2, 0.8))
		if not IstSurlar._ic(ex):
			continue
		match (i + sd) % 4:
			0:
				# taş yığını (düzensiz kaya)
				for k in 9:
					var sc := rng.randf_range(0.22, 0.42)
					kaya.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())).scaled(Vector3(sc, sc * 0.8, sc)), Vector3(ex + rng.randf_range(-0.6, 0.6), HW + sc * 0.35 + (0.25 if k > 5 else 0.0), zp + rng.randf_range(-0.3, 0.3))))
			1:
				# kazan (yuvarlak, demir) üç ayaklı ocak üstünde
				var kz := Kayit.tarifli(root, MUT_YOL, "kazan", [Vector3(ex, HW, zp), 0.84, ex * 40.0, {"ayak": 0.34, "ates": false, "icerik": Color("1d1712"), "ton": Color(0.62, 0.58, 0.55), "doygunluk": 0.4}])
				if kz != null:
					kz.set_meta("no_walk", true)
					continue
				Props.ball(root, 0.42, Vector3(ex, HW + 0.62, zp), Color("2e2c2a"), Vector3(1.0, 0.7, 1.0), 10)
				Props.cyl(root, 0.44, 0.06, Vector3(ex, HW + 0.86, zp), Color("3a3634"), Vector3.ZERO, 10)
				for k in 3:
					var a := TAU * k / 3.0
					Props.cyl(root, 0.03, 0.7, Vector3(ex + cos(a) * 0.3, HW + 0.33, zp + sin(a) * 0.3), Color("2a2622"), Vector3(sin(a) * 12.0, 0, -cos(a) * 12.0), 4)
				for k in 4:
					Props.ball(root, 0.12, Vector3(ex + rng.randf_range(-0.25, 0.25), HW + 0.08, zp + rng.randf_range(-0.25, 0.25)), Color("3a2a1c"), Vector3(1.6, 0.5, 0.6), 5)
			2:
				# ok sepetleri (yuvarlak hasır) ve içinde oklar
				for k in 2:
					var bxp := ex + k * 0.7
					var sp := Kayit.tarifli(root, MUT_YOL, "esya", ["esya_sepet", Vector3(bxp, HW, zp), Vector3(0.52, 0.72, 0.52), k * 50.0, {"doygunluk": 0.7}])
					if sp == null:
						Props.cyl(root, 0.22, 0.75, Vector3(bxp, HW + 0.375, zp), Color("8a6a40"), Vector3.ZERO, 8, 0.26)
					else:
						sp.set_meta("no_walk", true)
					for m in 5:
						Props.cyl(root, 0.012, 0.85, Vector3(bxp + rng.randf_range(-0.12, 0.12), HW + 0.95, zp + rng.randf_range(-0.12, 0.12)), Color("6a5a3a"), Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-8, 8)), 3)
			_:
				# taş gülle yığını (yuvarlak)
				if _model_var():
					var yer: Array = []
					for k in 11:      # 3 × 2 + 2 × 2 + 1
						var kat := 0 if k < 6 else (1 if k < 10 else 2)
						var j := k if kat == 0 else k - 6
						var kol := 3 if kat == 0 else 2
						yer.append(Vector3(ex + ((j % kol) - (kol - 1) * 0.5) * 0.41, HW + 0.2 + kat * 0.31, zp - 0.02 + ((j / kol) - 0.5) * 0.41) if kat < 2 else Vector3(ex, HW + 0.82, zp - 0.02))
					_gulleler(root, yer, 0.2)
					continue
				for k in 7:
					var row := 0 if k < 4 else (1 if k < 6 else 2)
					Props.ball(root, 0.2, Vector3(ex + (k - (1.5 if row == 0 else (4.5 if row == 1 else 6.0))) * 0.4 + row * 0.0, HW + 0.2 + row * 0.33, zp), Color("6e6a62"), Vector3.ONE, 7)
	if kaya.size() > 0:
		Scenery.scatter(root, KULE.kaya_mesh(), kaya, [], load("res://scripts/world/ist/sur_gorunus.gd").kaya_tas_mat())      # taş üstünde duvar örgüsü yok (TUR-7)
	tas.mesh_ekle(root, KULE._tas_mat(stone, 0), "BedenTas")
	dolgu.mesh_ekle(root, KULE._tas_mat(stone.darkened(0.22), 0), "OrulmusKapi")
	koyu.mesh_ekle(root, Props.mat(Color("2a2620")), "BedenAkinti", false)
	tug.mesh_ekle(root, Props.mat(Color("7a4a3a"), 0.0, false, "brick"), "BedenTugla")
	var kmi: MeshInstance3D = kemer.mesh_ekle(root, IstSurlarKapi.kemer_mat(), "Tas_OrulmusKapiKemer")
	if kmi != null:
		kmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
