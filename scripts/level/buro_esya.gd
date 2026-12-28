extends RefCounted
## ASCI 45: Büronun küçük eşyası. Düz levha panolar, kutu kiosk, düz koltuk sıraları, kutu raflar ve boş kâğıtlar yerine:
## basılı kâğıt atlası (buro_kagit.webp), yağlıboya portreler (buro_portre.webp) ve Ofis kitiyle toplanmış tek ağlı eşyalar.
## Etkileşim, çarpışma ve yazı düğümleri Bureau'nundur. class_name YOK: preload ile kullanılır.

const Ofis := preload("res://scripts/level/ofis.gd")
const Koridor := preload("res://scripts/level/buro_koridor.gd")
const ATLAS := "res://assets/art/desen/buro_kagit.webp"
const PORTRE := "res://assets/art/desen/buro_portre.webp"
const OLCEK := 1152.0            # atlasta 1 metre kaç piksel
const CEVIZ := Color("4a2c1c")
const CEVIZ_K := Color("33201a")
const PIRINC := Color("b58a3e")
const PIRINC_K := Color("8a6427")
const KROM := Color("c2c6ca")
const KAGIT := {"gazete": Rect2(6, 6, 540, 675), "sema": Rect2(554, 6, 864, 576), "a3": Rect2(1426, 6, 277, 392), "b2": Rect2(1711, 6, 300, 392), "d1": Rect2(6, 689, 288, 392), "d3": Rect2(302, 689, 277, 369), "a1": Rect2(587, 689, 297, 367), "a2": Rect2(892, 689, 253, 345), "b1": Rect2(1153, 689, 277, 345), "d2": Rect2(1438, 689, 322, 345), "b3": Rect2(1768, 689, 253, 324), "red": Rect2(6, 1089, 234, 324), "c2": Rect2(248, 1089, 225, 307), "kantin": Rect2(481, 1089, 207, 297), "c1": Rect2(696, 1089, 225, 284), "c4": Rect2(929, 1089, 225, 284), "takvim": Rect2(1162, 1089, 198, 270), "s1": Rect2(1368, 1089, 189, 267), "s2": Rect2(1565, 1089, 189, 267), "s3": Rect2(1762, 1089, 189, 267), "c3": Rect2(6, 1421, 225, 261), "fis": Rect2(239, 1421, 135, 198), "a4": Rect2(382, 1421, 576, 162), "b5": Rect2(966, 1421, 230, 162), "numara": Rect2(1204, 1421, 324, 153), "b4": Rect2(6, 1690, 693, 138), "etiket": Rect2(707, 1690, 180, 117), "d4": Rect2(895, 1690, 806, 115), "mantar": Rect2(6, 1836, 540, 200)}
static var _kagit_m: StandardMaterial3D
static var _portre_m: StandardMaterial3D
static var _isik_m: StandardMaterial3D


static func acik() -> bool:
	return Koridor.acik() and ResourceLoader.exists(ATLAS)


static func _t(p: Vector3, yaw := 0.0, egim := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_euler(egim * (PI / 180.0)), p)


## Yerel +Y'yi öne (+Z) çeviren dönüş: torna parçalarını duvara ya da ön yüze oturtur
static func _one(p: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, PI * 0.5), p)


static func _doku(yol: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(yol)
	m.roughness = 0.95
	m.metallic_specular = 0.12
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


static func kagit_mal() -> StandardMaterial3D:
	if _kagit_m == null:
		_kagit_m = _doku(ATLAS)
	return _kagit_m


static func isik_mal() -> StandardMaterial3D:
	if _isik_m == null:
		_isik_m = StandardMaterial3D.new()
		_isik_m.vertex_color_use_as_albedo = true
		_isik_m.vertex_color_is_srgb = true
		_isik_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _isik_m


static func olcu(ad: String) -> Vector2:
	return (KAGIT[ad] as Rect2).size / OLCEK


static func _bas() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _bitir(b: Node3D, st: SurfaceTool, ad: String, m: Material, golge := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.set_meta("birlesik", true)
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(mi)
	return mi


## Basılı yaprak: xf yerelinde yüzü +Z, ortası merkezde. kiv: serbest alt köşenin öne kıvrılması (m); bomb: ortası öne kabarık
static func sayfa(st: SurfaceTool, xf: Transform3D, ad: String, s := Vector2.ZERO, kiv := 0.0, bomb := 0.0, yan := 1.0) -> void:
	var r: Rect2 = KAGIT[ad]
	if s == Vector2.ZERO:
		s = r.size / OLCEK
	var N := 5 if kiv > 0.0 or bomb > 0.0 else 1
	var M := 7 if kiv > 0.0 or bomb > 0.0 else 1
	var ag: Array = []
	for j in M + 1:
		var sat: Array = []
		for i in N + 1:
			var u := float(i) / N
			var v := float(j) / M
			var k := pow(maxf(0.0, (v - 0.45) / 0.55), 2.0) * (0.35 + 0.65 * pow(clampf(0.5 + yan * (u - 0.5), 0.0, 1.0), 1.6))
			var z := kiv * k + bomb * sin(PI * u) * (0.6 + 0.4 * sin(PI * v))
			sat.append([xf * Vector3((u - 0.5) * s.x, (0.5 - v) * s.y, z), (r.position + Vector2(u, v) * r.size) / 2048.0])
		ag.append(sat)
	for j in M:
		for i in N:
			var q: Array = [ag[j][i], ag[j][i + 1], ag[j + 1][i + 1], ag[j + 1][i]]
			var n: Vector3 = ((q[2][0] as Vector3) - q[0][0]).cross((q[1][0] as Vector3) - q[0][0]).normalized()
			if n.dot(xf.basis.z) < 0.0:
				n = -n
			for e: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(n)
				st.set_uv(q[e][1])
				st.add_vertex(q[e][0])


## Raptiye: yuvarlak başlı
static func _raptiye(o: Ofis, xf: Transform3D, renk: Color) -> void:
	o.torna(xf * _one(Vector3.ZERO), [[0.0, 0.0], [0.004, 0.0], [0.004, 0.007], [0.0095, 0.009], [0.0105, 0.014], [0.0065, 0.019], [0.0, 0.0205]], renk, 12, "parlak")


# ---------------------------------------------------------------- duvar panosu

## Mantar pano: ceviz pervaz, köşe pirinci, üstünde pirinç başlık levhası, gölgeli iğneli kâğıtlar.
## p: duvar yüzü (ortası); kagitlar: [ad, x, y, eğim°, iğne rengi]; ipler: iğneler arasında kırmızı iplik
static func pano(b: Node3D, p: Vector3, yaw: float, kagitlar: Array, ipler := false, serit := false) -> void:
	var t := _t(p, yaw)
	var o := Ofis.new()
	o.agac = true
	var st := _bas()
	var W := 0.98
	var H := 0.74
	o.golge_x(t * _one(Vector3(0, -0.02, 0.003)), W, H, 0.42, 0.06)
	var r: Rect2 = KAGIT["mantar"]
	for q in 4:      # mantar yüzey: dört çeyrek, ortada aynalı (dikiş görünmez)
		var ex := -1.0 if q % 2 == 0 else 1.0
		var ey := -1.0 if q < 2 else 1.0
		for e: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
			st.set_normal(t.basis.z)
			st.set_uv((r.position + Vector2(e[0], e[1]) * r.size) / 2048.0)
			st.add_vertex(t * Vector3(ex * float(e[0]) * (W * 0.5 - 0.02), ey * float(e[1]) * (H * 0.5 - 0.02), 0.014))
	for s: float in [-1.0, 1.0]:
		o.kutu(t * _t(Vector3(s * (W * 0.5 - 0.022), 0, 0.016)), Vector3(0.05, H, 0.04), 0.012, CEVIZ)
		o.kutu(t * _t(Vector3(0, s * (H * 0.5 - 0.022), 0.0165)), Vector3(W - 0.02, 0.05, 0.04), 0.012, CEVIZ.lightened(0.04))
		for sy: float in [-1.0, 1.0]:
			o.torna(t * _one(Vector3(s * (W * 0.5 - 0.022), sy * (H * 0.5 - 0.022), 0.036)), [[0.0, 0.0], [0.011, 0.0], [0.009, 0.004], [0.0, 0.005]], PIRINC, 12, "metal")
	o.kutu(t * _t(Vector3(0, H * 0.5 - 0.015, 0.04)), Vector3(0.52, 0.088, 0.012), 0.005, Color("d8c48a"), "parlak")
	o.kutu(t * _t(Vector3(0, H * 0.5 - 0.015, 0.0455)), Vector3(0.50, 0.070, 0.005), 0.002, Color("efe4bf"))
	var igne: Array = []
	for k in kagitlar.size():
		var q: Array = kagitlar[k]
		var s := olcu(q[0])
		var x := t * _t(Vector3(q[1], q[2], 0.0165 + k * 0.0012)) * Transform3D(Basis(Vector3.BACK, deg_to_rad(q[3])), Vector3.ZERO)
		o.golge_x(x * _one(Vector3(0.006, -0.010, -0.0012)), s.x - 0.02, s.y - 0.02, 0.40, 0.018)
		sayfa(st, x, q[0], Vector2.ZERO, 0.020 + 0.012 * float(k % 3), 0.0, 1.0 if k % 2 == 0 else -1.0)
		var uc: Array = [0.0] if s.x < 0.45 else [-0.45, 0.45]
		for ux: float in uc:
			_raptiye(o, x * _t(Vector3(ux * s.x, s.y * 0.5 - 0.022, 0.001)), q[4])
		igne.append(x * Vector3(0, s.y * 0.5 - 0.022, 0.017))
	if ipler:
		for k in igne.size() - 1:
			var a: Vector3 = igne[k]
			var c: Vector3 = igne[k + 1]
			var once := a
			for i in range(1, 9):
				var f := i / 8.0
				var n := a.lerp(c, f) + Vector3(0, -0.035 * sin(PI * f), 0) + t.basis.z * 0.004
				o.boru(once, n, 0.0016, Color("b0262a"), "mat", 5)
				once = n
	if serit:
		o.kutu(t * _t(Vector3(0, -0.23, 0.022)), Vector3(0.80, 0.095, 0.010), 0.004, Color("d8c48a"), "parlak")
		o.kutu(t * _t(Vector3(0, -0.23, 0.0265)), Vector3(0.78, 0.078, 0.005), 0.002, Color("efe4bf"))
	o.kur(b)
	_bitir(b, st, "PanoKagit", kagit_mal())


## Panoların içeriği: hangi kâğıt nerede
const PANO := {
	"bur_noticeA": [["a1", -0.30, 0.085, 2.0, Color("b8323a")], ["a4", -0.13, -0.225, -1.2, Color("2f6f4a")], ["a2", -0.03, 0.10, -3.0, Color("2f5fa8")], ["a3", 0.27, 0.065, 2.5, Color("c9a02a")]],
	"bur_noticeB": [["b1", -0.30, 0.09, -2.5, Color("b8323a")], ["b4", -0.10, -0.235, 1.0, Color("2f5fa8")], ["b2", 0.0, 0.065, 1.5, Color("c9a02a")], ["b3", 0.29, 0.10, 3.0, Color("2f6f4a")], ["b5", 0.33, -0.17, -5.0, Color("b8323a")]],
	"bur_noticeC": [["c1", -0.335, 0.10, 3.0, Color("b8323a")], ["c2", -0.11, 0.085, -2.5, Color("b8323a")], ["c3", 0.115, 0.115, 2.0, Color("b8323a")], ["c4", 0.335, 0.095, -3.0, Color("b8323a")]],
	"bur_noticeD": [["d1", -0.31, 0.055, -1.5, Color("2f5fa8")], ["d4", -0.03, -0.255, 0.6, Color("b8323a")], ["d2", -0.01, 0.095, 2.0, Color("2f6f4a")], ["d3", 0.30, 0.075, -3.0, Color("c9a02a")]],
}


# ---------------------------------------------------------------- portreler

## Eski müdürlerin yağlıboya portresi: oymalı yaldız çerçeve, tuval, isim levhası. p: duvar yüzü; i: atlastaki sıra (0–3)
## yol verilirse atlas yerine o tek resim (i 0) kullanılır; kat: boy çarpanı
static func portre(b: Node3D, p: Vector3, yaw: float, i: int, yol := PORTRE, kat := 1.0) -> void:
	if not ResourceLoader.exists(yol):
		return
	var t := _t(p, yaw, Vector3(3.0, 0, 0)) * Transform3D(Basis.from_scale(Vector3.ONE * kat), Vector3.ZERO)      # tablo hafif öne yatık asılır
	var o := Ofis.new()
	var W := 0.40
	var H := 0.52
	var y1 := Color("b98f3e")
	var y2 := Color("8a6426")
	o.golge_x(t * _one(Vector3(0, -0.03, 0.004)), W + 0.10, H + 0.10, 0.5, 0.07)
	for s: float in [-1.0, 1.0]:
		o.kutu(t * _t(Vector3(s * (W * 0.5 + 0.034), 0, 0.028)), Vector3(0.062, H + 0.13, 0.036), 0.016, y1, "metal")
		o.kutu(t * _t(Vector3(0, s * (H * 0.5 + 0.034), 0.028)), Vector3(W + 0.13, 0.062, 0.036), 0.016, y1, "metal")
		o.kutu(t * _t(Vector3(s * (W * 0.5 + 0.002), 0, 0.030)), Vector3(0.016, H + 0.02, 0.022), 0.006, y2, "metal")
		o.kutu(t * _t(Vector3(0, s * (H * 0.5 + 0.002), 0.030)), Vector3(W + 0.02, 0.016, 0.022), 0.006, y2, "metal")
		for sy: float in [-1.0, 1.0]:      # köşe gülleri
			var k := Vector3(s * (W * 0.5 + 0.036), sy * (H * 0.5 + 0.036), 0.044)
			o.torna(t * _one(k), [[0.0, 0.0], [0.040, 0.0], [0.036, 0.008], [0.022, 0.006], [0.018, 0.016], [0.0, 0.020]], y1.lightened(0.08), 10, "metal")
		for f in 7:      # pervaz boncukları
			o.torna(t * _one(Vector3(s * (W * 0.5 + 0.036), (f - 3) * 0.066, 0.045)), [[0.010, 0.0], [0.007, 0.006], [0.0, 0.008]], y2, 8, "metal")
			if f > 0 and f < 6:
				o.torna(t * _one(Vector3((f - 3) * 0.066, s * (H * 0.5 + 0.036), 0.045)), [[0.010, 0.0], [0.007, 0.006], [0.0, 0.008]], y2, 8, "metal")
	o.kutu(t * _t(Vector3(0, -H * 0.5 - 0.036, 0.052)), Vector3(0.24, 0.048, 0.008), 0.003, Color("d2b064"), "metal")
	o.kur(b)
	var m: StandardMaterial3D = _portre_m if yol == PORTRE else null
	if m == null:
		m = _doku(yol)
		m.roughness = 0.55
		m.metallic_specular = 0.35
		if yol == PORTRE:
			_portre_m = m
	var st := _bas()
	var en := 0.25 if yol == PORTRE else 1.0
	var u := i * en
	for e: Array in [[0, 1], [1, 1], [1, 0], [0, 1], [1, 0], [0, 0]]:
		st.set_normal(t.basis.z.normalized())
		st.set_uv(Vector2(u + float(e[0]) * en, 1.0 - float(e[1])))
		st.add_vertex(t * Vector3((float(e[0]) - 0.5) * W, (float(e[1]) - 0.5) * H, 0.024))
	_bitir(b, st, "Portre", m)


# ---------------------------------------------------------------- sıra numarası makinesi

## 1970'lerin emaye numaratörü: ağır ayak, krem gövde, krom kuşak, kırmızı başlık, basma düğmesi, sarkan fiş. Önü yaw yönü
static func sira_makinesi(b: Node3D, p: Vector3, yaw: float) -> void:
	var t := _t(p, yaw)
	var o := Ofis.new()
	var st := _bas()
	var krem := Color("d6cba8")
	var kir := Color("a8261f")
	o.golge(p, yaw, 0.42, 0.42, 0.6, 0.16)
	o.kutu(t * _t(Vector3(0, 0.045, 0)), Vector3(0.46, 0.09, 0.46), 0.03, Color("2c2d30"))
	o.kutu(t * _t(Vector3(0, 0.575, -0.01)), Vector3(0.38, 1.00, 0.34), 0.055, krem, "parlak")
	for y: float in [0.115, 1.055]:
		o.kutu(t * _t(Vector3(0, y, -0.01)), Vector3(0.396, 0.026, 0.356), 0.012, KROM, "metal")
	o.kutu(t * _t(Vector3(0, 0.42, 0.161)), Vector3(0.30, 0.46, 0.010), 0.004, krem.darkened(0.10), "parlak")      # servis kapağı
	for s: float in [-1.0, 1.0]:
		for y: float in [0.22, 0.62]:
			o.torna(t * _one(Vector3(s * 0.128, y, 0.166)), [[0.0, 0.0], [0.007, 0.0], [0.006, 0.003], [0.0, 0.004]], KROM, 10, "metal")
	o.torna(t * _one(Vector3(0.105, 0.42, 0.166)), [[0.0, 0.0], [0.013, 0.0], [0.012, 0.007], [0.0, 0.008]], KROM, 14, "metal")      # kilit
	sayfa(st, t * _t(Vector3(0, 0.50, 0.1672)), "numara", Vector2(0.262, 0.124))
	# fiş ağzı ve sarkan fiş
	o.kutu(t * _t(Vector3(0, 0.925, 0.166)), Vector3(0.16, 0.055, 0.030), 0.010, KROM, "metal")
	o.kutu(t * _t(Vector3(0, 0.920, 0.1805)), Vector3(0.124, 0.014, 0.006), 0.002, Color("141416"))
	sayfa(st, t * _t(Vector3(0, 0.845, 0.190), 0.0, Vector3(-9, 0, 0)), "fis", Vector2(0.104, 0.153), 0.035, 0.0)
	# eğik basma yüzü: kırmızı düğme, krom halka, küçük kırmızı ışık
	var e := t * _t(Vector3(0, 1.105, 0.075), 0.0, Vector3(-52, 0, 0))
	o.kutu(e, Vector3(0.32, 0.17, 0.10), 0.022, Color("3a3d40"))
	var d := e * _one(Vector3(0, 0.0, 0.050))
	o.torna(d, [[0.066, 0.0], [0.066, 0.008], [0.056, 0.013], [0.050, 0.010]], KROM, 26, "metal")
	o.torna(d, [[0.049, 0.004], [0.049, 0.020], [0.040, 0.028], [0.0, 0.031]], Color("c22b22"), 26, "parlak")
	for s: float in [-1.0, 1.0]:
		o.torna(e * _one(Vector3(s * 0.112, 0.0, 0.050)), [[0.012, 0.0], [0.010, 0.006], [0.0, 0.009]], Color("e8b04a") if s < 0.0 else Color("6a7a5a"), 14, "parlak")
		o.boru(t * Vector3(s * 0.145, 1.05, -0.10), t * Vector3(s * 0.145, 1.36, -0.10), 0.017, KROM, "metal", 12)
	# başlık
	o.kutu(t * _t(Vector3(0, 1.47, 0.0)), Vector3(0.50, 0.28, 0.42), 0.055, kir, "parlak")
	o.kutu(t * _t(Vector3(0, 1.47, 0.0)), Vector3(0.512, 0.030, 0.432), 0.010, kir.darkened(0.25), "parlak")
	o.kutu(t * _t(Vector3(0, 1.47, 0.206)), Vector3(0.43, 0.19, 0.016), 0.006, KROM, "metal")
	o.kutu(t * _t(Vector3(0, 1.47, 0.211)), Vector3(0.405, 0.165, 0.012), 0.004, kir.darkened(0.12), "parlak")
	o.kur(b)
	# yere atılmış fişler
	for q: Array in [[0.34, 0.30, 20.0], [-0.16, 0.44, -50.0], [0.12, 0.58, 110.0], [-0.42, 0.22, 74.0], [0.46, 0.66, 160.0]]:
		yer_kagidi(st, t * Vector3(q[0], 0.0, q[1]), "fis", q[2], Vector2(0.09, 0.132), int(q[2]))
	_bitir(b, st, "SiraKagit", kagit_mal())


## Yerde ya da tezgâhta yatan kâğıt: ucu kalkık. y: taban
static func yer_kagidi(st: SurfaceTool, p: Vector3, ad: String, yaw: float, s := Vector2.ZERO, no := 0) -> void:
	sayfa(st, _t(p + Vector3(0, 0.0035 + 0.0012 * (no % 7), 0), yaw) * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), ad, s, 0.012 + 0.006 * (no % 4), 0.0, 1.0 if no % 2 == 0 else -1.0)


## Buruşturulmuş kâğıt topu
static func buruk(o: Ofis, p: Vector3, r: float, no: int, renk := Color("e6dcc0")) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = no * 131 + 7
	var s := o._al("mat")
	var g: Array = []
	for j in 6:
		var sat: Array = []
		for i in 9:
			var a := TAU * i / 9.0 + rng.randf_range(-0.2, 0.2)
			var f := PI * j / 5.0
			var rr := r * rng.randf_range(0.74, 1.12)
			sat.append(p + Vector3(cos(a) * sin(f) * rr, r * 0.86 - cos(f) * rr * 0.86, sin(a) * sin(f) * rr))
		g.append(sat)
	for j in 5:
		for i in 9:
			var k := (i + 1) % 9
			for u: Array in [[g[j][i], g[j][k], g[j + 1][k]], [g[j][i], g[j + 1][k], g[j + 1][i]]]:
				var n: Vector3 = ((u[1] as Vector3) - u[0]).cross((u[2] as Vector3) - u[0]).normalized()
				if n.dot(((u[0] as Vector3) + u[1] + u[2]) / 3.0 - p - Vector3(0, r * 0.86, 0)) < 0.0:
					n = -n
				o._ucgen(s, u, [n, n, n], renk.darkened(0.12 * absf(n.x)))


# ---------------------------------------------------------------- bekleme salonu koltukları

static var _kova_ag := {}

## Kalıplanmış plastik kova koltuk. Oturan +z'ye bakar, oturma yüzeyi y=0, sırt -z'de. der: oturak derinliği
static func kova(der: float, renk: Color) -> ArrayMesh:
	var an := "%.2f%s" % [der, renk.to_html()]
	if _kova_ag.has(an):
		return _kova_ag[an]
	var h := der * 0.5
	var kes := [Vector2(h + 0.012, -0.040), Vector2(h, -0.012), Vector2(h - 0.045, 0.004), Vector2(0.02, -0.010), Vector2(-h + 0.08, -0.004), Vector2(-h + 0.005, 0.034),
		Vector2(-h - 0.028, 0.105), Vector2(-h - 0.045, 0.21), Vector2(-h - 0.062, 0.315), Vector2(-h - 0.085, 0.372), Vector2(-h - 0.112, 0.385)]
	var eg := Curve2D.new()
	for i in kes.size():
		var tg := Vector2.ZERO
		if i > 0 and i < kes.size() - 1:
			tg = (kes[i + 1] - kes[i - 1]) / 6.0
		eg.add_point(kes[i], -tg, tg)
	var M := 26
	var N := 12
	var L := eg.get_baked_length()
	var ust: Array = []
	var alt: Array = []
	for j in M + 1:
		var f := float(j) / M
		var c := eg.sample_baked(L * f, true)
		var c1 := eg.sample_baked(minf(L, L * f + 0.004), true) - eg.sample_baked(maxf(0.0, L * f - 0.004), true)
		c1 = c1.normalized()
		var n := Vector2(c1.y, -c1.x)      # oturandan yana
		if n.y < 0.0 and f < 0.4:
			n = -n
		var w := lerpf(0.232, 0.196, smoothstep(0.30, 0.52, f)) + 0.018 * smoothstep(0.55, 0.8, f)
		var uc := maxf(maxf(0.0, 1.0 - f / 0.10), maxf(0.0, (f - 0.84) / 0.16))
		w *= lerpf(0.76, 1.0, sqrt(maxf(0.0, 1.0 - uc * uc)))
		var su: Array = []
		var sa: Array = []
		for i in N + 1:
			var u := -1.0 + 2.0 * i / N
			var kv := 0.040 * pow(absf(u), 2.8) * (1.0 - 0.6 * uc) - 0.010 * smoothstep(0.90, 1.0, absf(u))
			var q := Vector3(u * w, c.y + n.y * kv, c.x + n.x * kv)
			su.append(q)
			sa.append(q - Vector3(0, n.y, n.x) * 0.009)
		ust.append(su)
		alt.append(sa)
	var st := _bas()
	for yz in 2:
		var g: Array = ust if yz == 0 else alt
		for j in M:
			for i in N:
				var q := [g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]]
				for e: int in ([0, 3, 2, 0, 2, 1] if yz == 0 else [0, 1, 2, 0, 2, 3]):
					st.set_smooth_group(yz)
					st.set_color(renk if yz == 0 else renk.darkened(0.18))
					st.add_vertex(q[e])
	var kn: Array = []      # kenar halkası
	for i in N + 1:
		kn.append([ust[0][i], alt[0][i]])
	for j in range(1, M + 1):
		kn.append([ust[j][N], alt[j][N]])
	for i in range(N - 1, -1, -1):
		kn.append([ust[M][i], alt[M][i]])
	for j in range(M - 1, -1, -1):
		kn.append([ust[j][0], alt[j][0]])
	for k in kn.size() - 1:
		var q := [kn[k][0], kn[k + 1][0], kn[k + 1][1], kn[k][1]]
		for e: int in [0, 1, 2, 0, 2, 3]:
			st.set_smooth_group(2)
			st.set_color(renk.lightened(0.10))
			st.add_vertex(q[e])
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.42
	m.metallic_specular = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	_kova_ag[an] = st.commit()
	return _kova_ag[an]


## Koltuk sırası: çelik taşıyıcı kiriş, döküm ayaklar, koltuk bağlantıları. yerler: koltukların [konum, yaw, derinlik, renk]
static func koltuk_sirasi(b: Node3D, x: float, z0: float, z1: float, ayak: Array, yerler: Array) -> void:
	var o := Ofis.new()
	var ck := Color("3c4248")
	o.kutu(_t(Vector3(x, 0.345, (z0 + z1) * 0.5)), Vector3(0.07, 0.07, absf(z1 - z0)), 0.012, ck, "parlak")
	for s: float in [z0, z1]:
		o.kutu(_t(Vector3(x, 0.345, s)), Vector3(0.078, 0.078, 0.02), 0.008, Color("1c1e20"))
	for az: float in ayak:
		o.golge(Vector3(x, 0, az), 0.0, 0.50, 0.06, 0.5, 0.10)
		for s: float in [-1.0, 1.0]:
			o.boru(Vector3(x, 0.33, az), Vector3(x + s * 0.21, 0.030, az), 0.021, KROM.darkened(0.15), "metal", 12)
			o.torna(_t(Vector3(x + s * 0.215, 0, az)), [[0.0, 0.0], [0.036, 0.0], [0.034, 0.014], [0.020, 0.034], [0.0, 0.036]], Color("1c1e20"), 14)
		o.kutu(_t(Vector3(x, 0.325, az)), Vector3(0.10, 0.05, 0.06), 0.014, KROM.darkened(0.15), "metal")
	for y: Array in yerler:
		var q: Vector3 = y[0]
		o.kutu(_t(Vector3(x, 0.405, q.z)), Vector3(0.22, 0.05, 0.16), 0.014, ck)
	o.kur(b)
	var grup := {}
	for y: Array in yerler:
		var ag := kova(y[2], y[3])
		if not grup.has(ag):
			grup[ag] = []
		grup[ag].append(_t(y[0], y[1]))
	for ag: ArrayMesh in grup:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ag
		mm.instance_count = (grup[ag] as Array).size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, grup[ag][i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "KovaKoltuk"
		mi.multimesh = mm
		b.add_child(mi)


# ---------------------------------------------------------------- itiraz kutusu

static func itiraz(b: Node3D, p: Vector3, yaw: float) -> void:
	var t := _t(p, yaw)
	var o := Ofis.new()
	var st := _bas()
	var c := Color("4f6158")
	o.golge(p, yaw, 0.70, 0.55, 0.6, 0.16)
	for s: float in [-1.0, 1.0]:
		for sz: float in [-0.2, 0.2]:
			o.kutu(t * _t(Vector3(s * 0.29, 0.05, sz)), Vector3(0.05, 0.10, 0.05), 0.012, Color("24282a"))
	o.kutu(t * _t(Vector3(0, 0.60, 0)), Vector3(0.70, 1.04, 0.52), 0.035, c, "parlak")
	o.kutu(t * _t(Vector3(0, 0.115, 0)), Vector3(0.72, 0.05, 0.54), 0.016, c.darkened(0.3), "parlak")
	o.kutu(t * _t(Vector3(0, 1.135, 0.005), 0.0, Vector3(-3, 0, 0)), Vector3(0.75, 0.055, 0.57), 0.024, c.darkened(0.18), "parlak")
	o.kutu(t * _t(Vector3(0, 0.40, 0.262)), Vector3(0.56, 0.46, 0.014), 0.006, c.lightened(0.05), "parlak")      # boşaltma kapağı
	for y: float in [0.27, 0.53]:
		o.boru(t * Vector3(-0.292, y - 0.045, 0.268), t * Vector3(-0.292, y + 0.045, 0.268), 0.012, PIRINC, "metal", 12)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			o.torna(t * _one(Vector3(s * 0.322, 0.20 + k * 0.20, 0.258)), [[0.009, 0.0], [0.007, 0.004], [0.0, 0.006]], c.lightened(0.15), 10, "parlak")
	# yarık: pirinç ağız, kapakçığı kâğıtlardan kapanmamış
	o.kutu(t * _t(Vector3(0, 0.985, 0.262)), Vector3(0.48, 0.095, 0.020), 0.008, PIRINC, "metal")
	o.kutu(t * _t(Vector3(0, 0.978, 0.2715)), Vector3(0.42, 0.050, 0.006), 0.002, Color("101213"))
	o.kutu(t * _t(Vector3(0, 1.034, 0.300), 0.0, Vector3(-62, 0, 0)), Vector3(0.43, 0.056, 0.008), 0.003, PIRINC.lightened(0.08), "metal")
	for k in 6:
		var s := Vector2(0.17, 0.15)      # kısa taşar: uzun kâğıt yazıyı kapatıyordu
		sayfa(st, t * _t(Vector3(-0.15 + k * 0.058, 0.968 - 0.010 * (k % 3), 0.298 + 0.010 * (k % 2)), -14.0 + k * 6.0, Vector3(-68.0 + 9.0 * (k % 3), 0, 0)), "s%d" % (k % 3 + 1), s, 0.05, 0.0, 1.0 if k % 2 == 0 else -1.0)
	o.kutu(t * _t(Vector3(0, 0.735, 0.262)), Vector3(0.54, 0.185, 0.012), 0.005, PIRINC, "metal")
	o.kutu(t * _t(Vector3(0, 0.735, 0.2665)), Vector3(0.52, 0.165, 0.008), 0.003, Color("efe6cc"))
	# asma kilit
	o.kutu(t * _t(Vector3(0.21, 0.385, 0.285)), Vector3(0.060, 0.055, 0.024), 0.009, PIRINC, "metal")
	var on := t * Vector3(0.193, 0.41, 0.285)
	for i in range(1, 8):
		var a := PI - PI * i / 7.0
		var q := t * Vector3(0.21 + cos(a) * 0.017, 0.425 + sin(a) * 0.020, 0.285)
		o.boru(on, q, 0.0045, KROM, "metal", 8)
		on = q
	o.torna(t * _one(Vector3(0.21, 0.382, 0.297)), [[0.007, 0.0], [0.0, 0.001]], Color("1a1410"), 10)
	# kapağın üstündeki yığın ve yere dökülenler
	var rng := RandomNumberGenerator.new()
	rng.seed = 1923
	for k in 9:
		yer_kagidi(st, t * Vector3(-0.12 + rng.randf_range(-0.06, 0.06), 1.166 + k * 0.004, rng.randf_range(-0.05, 0.05)), "s%d" % (k % 3 + 1), rng.randf_range(-24, 24) + yaw, Vector2.ZERO, k)
	for k in 17:
		var u := rng.randf_range(-0.72, 0.72)
		yer_kagidi(st, t * Vector3(u, 0.001 * k, rng.randf_range(0.36, 1.0) - absf(u) * 0.2), "s%d" % (k % 3 + 1), rng.randf() * 360.0, Vector2.ZERO, k)
	for k in 6:
		buruk(o, t * Vector3(rng.randf_range(-0.7, 0.7), 0.0, rng.randf_range(0.45, 1.1)), 0.042, k)
	o.kur(b)
	_bitir(b, st, "ItirazKagit", kagit_mal())


# ---------------------------------------------------------------- çay ocağı

static func cay_tezgahi(b: Node3D, x: float, y: float) -> void:
	var o := Ofis.new()
	for i in 4:
		o.cay(Vector3(x + 0.02 * (i % 2), y, -5.30 - 0.15 * i), 40.0 + i * 25.0)
	# bakır tepsi, içinde boş bardaklar
	o.torna(_t(Vector3(x + 0.18, y, -5.98)), [[0.0, 0.0], [0.156, 0.0], [0.172, 0.018], [0.168, 0.018], [0.150, 0.004], [0.0, 0.004]], Color("bc6e3c"), 40, "metal")
	for k in 5:
		var a := k * TAU / 5.0
		var q := Vector3(x + 0.18 + cos(a) * 0.09, y + 0.004, -5.98 + sin(a) * 0.09)
		o.torna(_t(q), [[0.0, 0.002], [0.0205, 0.002], [0.0255, 0.020], [0.0185, 0.042], [0.025, 0.072], [0.0275, 0.086]], Color(0.92, 0.96, 1.0, 0.30), 14, "cam")
	# porselen şekerlik, kesme şekerler
	var s := _t(Vector3(x - 0.12, y, -6.12))
	o.torna(s, [[0.0, 0.0], [0.040, 0.0], [0.044, 0.006], [0.068, 0.030], [0.074, 0.055], [0.070, 0.078], [0.066, 0.078], [0.066, 0.060], [0.0, 0.058]], Color("eee8da"), 24, "parlak")
	o.torna(s, [[0.0755, 0.050], [0.0765, 0.054], [0.0755, 0.058]], Color("3f6aa8"), 24, "parlak")
	for k in 9:
		o.kutu(_t(Vector3(x - 0.12 + 0.028 * cos(k * 2.4) * (1.0 if k < 6 else 0.4), y + 0.068 + 0.011 * (k / 5), -6.12 + 0.028 * sin(k * 2.4)), k * 37.0, Vector3(k * 11.0, 0, 0)), Vector3(0.017, 0.012, 0.017), 0.002, Color("fbf8f0"))
	o.kur(b)


## Arka duvar: teneke çay kutuları (konsollu raf), kara tahta fiyat levhası, takvim. x: duvarın iç yüzü
static func cay_duvari(b: Node3D, x: float) -> void:
	var o := Ofis.new()
	o.agac = true
	var st := _bas()
	var t := _t(Vector3(x, 0, 0), -90.0)      # yerel +z odaya (−x), yerel x = dünya z
	var ry := 1.25
	var rz := -3.9
	o.kutu(t * _t(Vector3(rz, ry, 0.13)), Vector3(2.4, 0.035, 0.27), 0.008, CEVIZ.lightened(0.12))
	for s: float in [-0.95, 0.0, 0.95]:      # döküm konsollar
		o.kutu(t * _t(Vector3(rz + s, ry - 0.10, 0.012)), Vector3(0.03, 0.18, 0.02), 0.006, Color("2b2623"))
		o.boru(t * Vector3(rz + s, ry - 0.17, 0.02), t * Vector3(rz + s, ry - 0.022, 0.20), 0.009, Color("2b2623"), "mat", 8)
	var kr := [Color("a8332a"), Color("2f5f86"), Color("c79a2c"), Color("3d6f45"), Color("8a4a6a"), Color("c8b890")]
	for i in 6:      # teneke kutular: silme, kapak, topuz, sarı etiket
		var q := t * _t(Vector3(rz + 0.98 - 0.385 * i, ry + 0.018, 0.13), i * 17.0)
		var c: Color = kr[i]
		var hy := 0.17 + 0.03 * (i % 3)
		o.torna(q, [[0.0, 0.0], [0.068, 0.0], [0.071, 0.004], [0.071, hy - 0.004], [0.068, hy], [0.073, hy + 0.002], [0.073, hy + 0.030], [0.066, hy + 0.040], [0.012, hy + 0.044], [0.010, hy + 0.050], [0.016, hy + 0.058], [0.010, hy + 0.066], [0.0, hy + 0.067]], c, 24, "parlak")
		for yy: float in [0.018, hy - 0.020]:
			o.torna(q, [[0.0712, yy], [0.0722, yy + 0.003], [0.0712, yy + 0.006]], Color("d8b45a"), 24, "parlak")
		o.torna(q, [[0.0716, hy * 0.32], [0.0720, hy * 0.33], [0.0720, hy * 0.72], [0.0716, hy * 0.73]], Color("ecdcae"), 24)
		o.torna(q, [[0.0722, hy * 0.46], [0.0726, hy * 0.47], [0.0726, hy * 0.58], [0.0722, hy * 0.59]], c.darkened(0.3), 24)
	# kara tahta: pervazlı, tebeşirlikli
	var kz := -4.6
	o.kutu(t * _t(Vector3(kz, 2.10, 0.022)), Vector3(1.92, 0.82, 0.024), 0.006, Color("26352d"))
	for s: float in [-1.0, 1.0]:
		o.kutu(t * _t(Vector3(kz + s * 0.965, 2.10, 0.03)), Vector3(0.055, 0.90, 0.05), 0.014, CEVIZ.lightened(0.06))
		o.kutu(t * _t(Vector3(kz, 2.10 + s * 0.42, 0.031)), Vector3(1.97, 0.055, 0.05), 0.014, CEVIZ.lightened(0.10))
	o.kutu(t * _t(Vector3(kz, 1.668, 0.075)), Vector3(1.2, 0.018, 0.07), 0.006, CEVIZ.lightened(0.10))
	for k in 4:
		o.boru(t * Vector3(kz - 0.32 + k * 0.17, 1.683, 0.078), t * Vector3(kz - 0.26 + k * 0.17, 1.683, 0.086), 0.006, [Color("f2efe6"), Color("e8c84a"), Color("f2efe6"), Color("d86a5a")][k], "mat", 8)
	# takvim ve kantin listesi
	sayfa(st, t * _t(Vector3(-6.1, 1.74, 0.012)), "takvim", Vector2(0.30, 0.41), 0.03)
	o.golge_x(t * _one(Vector3(-6.1, 1.73, 0.004)), 0.29, 0.40, 0.4, 0.03)
	_raptiye(o, t * _t(Vector3(-6.1, 1.93, 0.012)), Color("c8a24a"))
	sayfa(st, t * _t(Vector3(-2.75, 1.86, 0.012)), "kantin", Vector2(0.30, 0.43), 0.03)
	o.golge_x(t * _one(Vector3(-2.75, 1.85, 0.004)), 0.29, 0.42, 0.4, 0.03)
	_raptiye(o, t * _t(Vector3(-2.75, 2.06, 0.012)), Color("b8323a"))
	o.kur(b)
	_bitir(b, st, "CayKagit", kagit_mal())


# ---------------------------------------------------------------- kayıp zaman bürosu

## Tezgâh zili: pirinç kubbe, basma topuzu, ahşap taban
static func zil(b: Node3D, p: Vector3) -> void:
	var o := Ofis.new()
	o.torna(_t(p), [[0.0, 0.0], [0.078, 0.0], [0.080, 0.006], [0.074, 0.016], [0.0, 0.018]], CEVIZ, 26, "parlak")
	o.torna(_t(p), [[0.066, 0.020], [0.067, 0.024], [0.062, 0.042], [0.048, 0.060], [0.028, 0.071], [0.008, 0.074], [0.006, 0.076], [0.006, 0.088], [0.013, 0.091], [0.014, 0.097], [0.008, 0.102], [0.0, 0.103]], Color("d0a24a"), 28, "parlak")
	o.kur(b)


## Sabri'nin gazetesi: iki yapraklı, ortası kırık. Yerelde ön yüzü -x (eski kutunun ekseni)
static func gazete(mi: MeshInstance3D) -> void:
	var st := _bas()
	for s: float in [-1.0, 1.0]:
		var x := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)
		sayfa(st, x * _t(Vector3(0, 0, 0.004)) if s < 0.0 else x * _t(Vector3(0, 0, -0.004), 180.0), "gazete", Vector2(0.40, 0.50), 0.02, 0.022 * -s)
	mi.mesh = st.commit()
	mi.material_override = kagit_mal()


## Elde okunan katlı gazete: üst üste üç yaprak, ortası hafif çukur, iki yüzü baskılı (başlık, manşet, resim, sütunlar).
## Kitteki gazete koyu gri bir levhaydı; okuyan adam tablet tutuyor gibi duruyordu. Yazılar mürekkep çizgisi: okunur söz yok
static func gazete_el(n: Node3D, tohum := 1) -> void:
	var o := Ofis.new()
	var b := 0.55
	var kg := Color("e4dcc8")
	for k in 3:
		o.kutu(Transform3D(Basis(Vector3.BACK, 0.014 * (k - 1)), Vector3(0.002 * (k - 1), 0.002 * (1 - k), 0.0034 * (k - 1))), Vector3(0.40, 0.29, 0.0026), 0.0011, kg.darkened(0.06 * absf(k - 1.0)), "mat", Vector2(b, 0.0), 8)
	var rn := RandomNumberGenerator.new()
	rn.seed = 53 + tohum
	var s := o._al("mat")
	var mur := Color("3a3733")
	for y: float in [-1.0, 1.0]:
		var bas := func(x0: float, x1: float, y0: float, y1: float, c: Color) -> void:
			var N := maxi(1, ceili((x1 - x0) / 0.05))
			for i in N:
				var q: Array = []
				var m: Array = []
				for w: Vector2 in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
					var x := lerpf(x0, x1, w.x / N)
					q.append(Vector3(x * y, lerpf(y0, y1, w.y), b * x * x + y * 0.0062))
					m.append(Vector3(-2.0 * b * x * y, 0, 1).normalized() * y)
				o._ucgen(s, [q[0], q[1], q[2]], [m[0], m[1], m[2]], c)
				o._ucgen(s, [q[0], q[2], q[3]], [m[0], m[2], m[3]], c)
		var satir := func(x0: float, x1: float, yy: float, kal: float, c: Color) -> void:      # kelime kelime kesik satır
			var x := x0
			while x < x1 - kal:
				var w := minf(kal * rn.randf_range(1.6, 5.0), x1 - x)
				bas.call(x, x + w, yy, yy + kal, c)
				x += w + kal * 0.7
		if y > 0.0:
			bas.call(-0.186, -0.070, 0.098, 0.134, Color("a8322a"))
			satir.call(-0.178, -0.078, 0.108, 0.016, kg)
			satir.call(-0.058, 0.186, 0.114, 0.014, mur)
			satir.call(-0.058, 0.120, 0.099, 0.005, mur.lightened(0.2))
		else:
			satir.call(-0.186, 0.186, 0.116, 0.011, mur)
		bas.call(-0.186, 0.186, 0.0915, 0.0930, mur)
		satir.call(-0.186, 0.186, 0.066, 0.016, mur)
		var rx := -0.186 if y > 0.0 else 0.0
		bas.call(rx, rx + 0.180, -0.050, 0.052, Color("8d887c"))      # resim: gök, ufuk, iki koyu kütle
		bas.call(rx + 0.004, rx + 0.176, -0.046, -0.012, Color("56524a"))
		bas.call(rx + 0.030, rx + 0.062, -0.040, 0.026, Color("2f2d2a"))
		bas.call(rx + 0.096, rx + 0.150, -0.034, 0.010, Color("3d3a35"))
		for k in 4:
			var x0 := -0.186 + k * 0.0945
			var ust := 0.052
			if x0 >= rx - 0.02 and x0 < rx + 0.16:
				ust = -0.058
			var yy := ust
			while yy > -0.134:
				bas.call(x0, x0 + 0.0865 * (1.0 if rn.randf() < 0.8 else rn.randf_range(0.4, 0.8)), yy, yy + 0.0030, mur.lightened(0.28))
				yy -= 0.0072
	o.kur(n)


## Çelik arşiv rafı ve kolileri: delikli köşebent dikmeler, kıvrık kenarlı raflar, çapraz gergi; bantlı, etiketli koliler.
## x: rafın ortası (önü -x). zcs: rafların z ortaları
static func kayip_raflar(b: Node3D, x: float, zcs: Array, etiket: Dictionary) -> void:
	var o := Ofis.new()
	var st := _bas()
	var c := Color("5f6c70")
	for u in zcs.size():
		var zc: float = zcs[u]
		o.golge(Vector3(x, 0, zc), 0.0, 0.46, 1.96, 0.5, 0.14)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var q := Vector3(x + sx * 0.215, 1.03, zc + sz * 0.985)
				o.kutu(_t(q), Vector3(0.006, 2.06, 0.042), 0.002, c, "parlak")
				o.kutu(_t(q + Vector3(-sx * 0.018, 0, sz * 0.020)), Vector3(0.040, 2.06, 0.006), 0.002, c.darkened(0.12), "parlak")
				if sx < 0.0:
					for k in 20:
						o.torna(_t(q + Vector3(-0.0034, -0.96 + k * 0.10, 0)) * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO), [[0.007, 0.0], [0.0, 0.0002]], Color("20262a"), 8)
		for s: float in [-1.0, 1.0]:      # arkada çapraz gergi
			o.boru(Vector3(x + 0.22, 0.20, zc - s * 0.96), Vector3(x + 0.22, 1.90, zc + s * 0.96), 0.006, c.darkened(0.2), "parlak", 6)
		for l in 4:
			var by := 0.16 + 0.60 * l if l < 3 else 1.98
			by = [0.10, 0.70, 1.30, 1.90][l]
			o.kutu(_t(Vector3(x, by, zc)), Vector3(0.44, 0.012, 1.95), 0.004, c.lightened(0.06), "parlak")
			for sx: float in [-1.0, 1.0]:
				o.kutu(_t(Vector3(x + sx * 0.217, by - 0.012, zc)), Vector3(0.008, 0.040, 1.95), 0.003, c, "parlak")
			var z := zc - 0.86
			var j := 0
			while z < zc + 0.62:
				var no := u * 13 + l * 5 + j * 3
				var w := 0.40 + 0.05 * (no % 4)
				if l == 3:
					w += 0.06
				if z + w > zc + 0.95:
					break
				var h := 0.24 + 0.045 * (no % 5) if l < 3 else 0.20 + 0.03 * (no % 3)
				var key := "%d_%d_%d" % [u, l, j]
				if no % 7 == 4 and not etiket.has(key):
					_raf_esyasi(o, Vector3(x - 0.02, by + 0.006, z + w * 0.5), no)
				else:
					koli(o, st, Vector3(x - 0.01, by + 0.006, z + w * 0.5), Vector3(0.36, h, w - 0.03), no, etiket.get(key, ""), b)
				z += w + 0.03
				j += 1
	o.kur(b)
	_bitir(b, st, "KoliEtiket", kagit_mal())


## Mukavva koli: kapak birleşimi, bant, köşe ezikleri; önü -x. yil: iri yazı (yoksa BULUNDU etiketi)
static func koli(o: Ofis, st: SurfaceTool, p: Vector3, s: Vector3, no: int, yil := "", b: Node3D = null) -> void:
	var c: Color = [Color("a37b50"), Color("b08a5e"), Color("94704a"), Color("a88460")][no % 4]
	var t := _t(p, -3.0 + 2.0 * (no % 4))
	o.kutu(t * _t(Vector3(0, s.y * 0.5, 0)), s, 0.006, c)
	for e: float in [-1.0, 1.0]:      # üst kanatlar: ortada ince aralık
		o.kutu(t * _t(Vector3(e * s.x * 0.25, s.y + 0.002, 0), 0.0, Vector3(0, 0, e * (1.5 + no % 3))), Vector3(s.x * 0.5 - 0.003, 0.005, s.z + 0.002), 0.002, c.lightened(0.07))
	o.kutu(t * _t(Vector3(0, s.y + 0.0062, 0)), Vector3(0.052, 0.002, s.z + 0.006), 0.0008, Color("c9b27c"), "parlak")
	o.kutu(t * _t(Vector3(0, s.y - 0.035, s.z * 0.5 + 0.0012)), Vector3(0.052, 0.075, 0.002), 0.0008, Color("c9b27c"), "parlak")
	o.kutu(t * _t(Vector3(-s.x * 0.5 - 0.0008, s.y * 0.5, s.z * 0.5 - 0.012)), Vector3(0.002, s.y - 0.01, 0.018), 0.0007, c.darkened(0.12))
	var on := t * _t(Vector3(-s.x * 0.5 - 0.003, s.y * 0.5, 0), -90.0)
	if yil != "" and b != null:
		o.kutu(on * _t(Vector3(0, 0.0, 0.0005)), Vector3(s.z * 0.80, 0.105, 0.003), 0.001, Color("ece2c4"))
		var lb := Props.label(b, yil, on * Vector3(0, 0.0, 0.004), 18, Color("2a1a0a"), Vector3(0, -90.0 - 3.0 + 2.0 * (no % 4), 0), s.z * 0.72)
		lb.name = "KoliYil"
	else:
		sayfa(st, on * _t(Vector3(0.05 if no % 2 == 0 else -0.06, 0.01, 0.001)) * Transform3D(Basis(Vector3.BACK, deg_to_rad(-6.0 + 4.0 * (no % 4))), Vector3.ZERO), "etiket", Vector2(0.155, 0.101))


## Koliler arasında açıkta duran buluntular: çalar saat, kum saati, kitaplar, top mermisi
static func _raf_esyasi(o: Ofis, p: Vector3, no: int) -> void:
	match no % 4:
		0:      # ikiz çanlı çalar saat
			var t := _t(p + Vector3(-0.05, 0.095, 0), -90.0)
			o.torna(t * _one(Vector3(0, 0, -0.03)), [[0.0, 0.0], [0.070, 0.0], [0.076, 0.010], [0.076, 0.050], [0.068, 0.058], [0.066, 0.052]], Color("a8332a"), 28, "parlak")
			o.torna(t * _one(Vector3(0, 0, 0.018)), [[0.066, 0.0], [0.0, 0.0005]], Color("f4eeda"), 28)
			for k in 12:
				var a := TAU * k / 12.0
				o.kutu(t * Transform3D(Basis(Vector3.BACK, a), Vector3(-sin(a) * 0.056, cos(a) * 0.056, 0.0195)), Vector3(0.003, 0.010, 0.001), 0.0004, Color("1c1a18"))
			o.kutu(t * Transform3D(Basis(Vector3.BACK, 0.7), Vector3(-0.012, 0.014, 0.021)), Vector3(0.005, 0.040, 0.001), 0.0004, Color("1c1a18"))
			o.kutu(t * Transform3D(Basis(Vector3.BACK, -1.4), Vector3(0.024, 0.004, 0.022)), Vector3(0.004, 0.052, 0.001), 0.0004, Color("1c1a18"))
			for e: float in [-1.0, 1.0]:
				o.torna(t * Transform3D(Basis(Vector3.BACK, -e * 0.6), Vector3(e * 0.042, 0.078, 0)), [[0.030, 0.0], [0.028, 0.012], [0.016, 0.022], [0.0, 0.026]], PIRINC, 18, "metal")
				o.boru(t * Vector3(e * 0.040, -0.062, 0), t * Vector3(e * 0.055, -0.094, 0), 0.007, PIRINC, "metal", 8)
		1:      # ciltli defterler
			for k in 5:
				o.kutu(_t(p + Vector3(-0.02, 0.022 + k * 0.040, 0), -4.0 + k * 5.0), Vector3(0.24, 0.036, 0.32), 0.006, [Color("6a2a26"), Color("2f4a3a"), Color("7a5a2a"), Color("34405a"), Color("5a3a28")][k])
				o.kutu(_t(p + Vector3(-0.026, 0.022 + k * 0.040, 0), -4.0 + k * 5.0), Vector3(0.236, 0.028, 0.326), 0.003, Color("e6dabb"))
		2:      # kum saati
			for y: float in [0.0, 0.235]:
				o.torna(_t(p + Vector3(0, y, 0)), [[0.0, 0.0], [0.085, 0.0], [0.088, 0.008], [0.080, 0.022], [0.0, 0.022]], CEVIZ.lightened(0.1), 22, "parlak")
			for k in 3:
				var a := TAU * k / 3.0
				o.boru(p + Vector3(cos(a) * 0.070, 0.02, sin(a) * 0.070), p + Vector3(cos(a) * 0.070, 0.237, sin(a) * 0.070), 0.007, CEVIZ.lightened(0.1), "parlak", 8)
			o.torna(_t(p), [[0.0, 0.024], [0.046, 0.026], [0.044, 0.050], [0.012, 0.088], [0.0, 0.090]], Color("d8b46a"), 18)
			o.torna(_t(p), [[0.050, 0.023], [0.054, 0.050], [0.040, 0.092], [0.007, 0.126], [0.040, 0.162], [0.054, 0.206], [0.050, 0.234]], Color(0.85, 0.95, 1.0, 0.28), 20, "cam")
		_:      # taş gülle
			o.torna(_t(p), [[0.0, 0.0], [0.05, 0.010], [0.092, 0.045], [0.110, 0.105], [0.096, 0.160], [0.058, 0.200], [0.0, 0.215]], Color("8f8a7e"), 22)


## Cam fanuslu müze kaidesi: mermer taban ve başlık silmesi, kadife yastık, telefon, pirinç levha. p: zemin
static func fanus(b: Node3D, p: Vector3) -> void:
	var o := Ofis.new()
	o.agac = true
	var mr := Color("d9d3c4")
	o.golge(p, 0.0, 0.56, 0.56, 0.6, 0.18)
	for q: Array in [[0.05, 0.66, 0.10], [0.125, 0.60, 0.05], [0.875, 0.60, 0.05], [0.945, 0.67, 0.09]]:
		o.kutu(_t(p + Vector3(0, q[0], 0)), Vector3(q[1], q[2], q[1]), 0.016, mr.darkened(0.04), "parlak")
	o.kutu(_t(p + Vector3(0, 0.50, 0)), Vector3(0.50, 0.72, 0.50), 0.010, mr, "parlak")
	for k in 4:      # yüzlerde gömme pano çerçevesi
		var f := _t(p + Vector3(0, 0.50, 0), k * 90.0)
		for s: float in [-1.0, 1.0]:
			o.kutu(f * _t(Vector3(s * 0.205, 0, 0.252)), Vector3(0.016, 0.62, 0.014), 0.005, mr.darkened(0.10), "parlak")
			o.kutu(f * _t(Vector3(0, s * 0.302, 0.252)), Vector3(0.426, 0.016, 0.014), 0.005, mr.darkened(0.10), "parlak")
	var on := _t(p + Vector3(0, 0.60, 0), -90.0)
	o.kutu(on * _t(Vector3(0, 0.0, 0.256)), Vector3(0.38, 0.115, 0.012), 0.004, PIRINC, "metal")
	o.kutu(on * _t(Vector3(0, 0.0, 0.2605)), Vector3(0.36, 0.097, 0.008), 0.003, Color("e2c98a"), "parlak")
	var u := p + Vector3(0, 0.99, 0)
	o.torna(_t(u), [[0.0, 0.0], [0.232, 0.0], [0.238, 0.010], [0.228, 0.030], [0.0, 0.032]], CEVIZ, 34, "parlak")
	o.torna(_t(u), [[0.216, 0.032], [0.222, 0.036], [0.216, 0.046], [0.208, 0.046]], PIRINC, 34, "metal")
	o.kutu(_t(u + Vector3(0, 0.060, 0), 45.0), Vector3(0.23, 0.055, 0.23), 0.027, Color("6a1420"), "mat", Vector2.ZERO, 2)
	for k in 4:      # yastığın köşe püskülleri
		var a := k * PI * 0.5
		o.torna(_t(u + Vector3(cos(a) * 0.158, 0.046, sin(a) * 0.158)), [[0.0, 0.0], [0.009, 0.002], [0.007, 0.016], [0.010, 0.020], [0.0, 0.030]], PIRINC, 10, "metal")
	# telefon: geriye yaslı (yüzü -x, girişe)
	var t := _t(u + Vector3(0.0, 0.165, 0), -90.0, Vector3(-16, 0, 0)).scaled_local(Vector3.ONE * 1.45)
	o.kutu(t, Vector3(0.050, 0.114, 0.021), 0.0095, Color("2c3a5c"), "parlak")
	o.kutu(t * _t(Vector3(0, 0.006, 0.0085)), Vector3(0.044, 0.094, 0.008), 0.0035, Color("8a97ab"), "parlak")
	o.kutu(t * _t(Vector3(0, 0.029, 0.0115)), Vector3(0.036, 0.034, 0.004), 0.0018, Color("1c2430"), "parlak")
	o.kutu(t * _t(Vector3(0, -0.001, 0.012)), Vector3(0.020, 0.008, 0.004), 0.0018, Color("dfe4ea"), "parlak")
	for r in 4:
		for k in 3:
			o.kutu(t * _t(Vector3((k - 1) * 0.0135, -0.0125 - r * 0.0095, 0.012)), Vector3(0.0112, 0.0068, 0.004), 0.0018, Color("e6eaee"), "parlak")
	o.boru(t * Vector3(0.017, 0.050, -0.002), t * Vector3(0.017, 0.064, -0.002), 0.0045, Color("2c3a5c"), "parlak", 10)
	# cam fanus
	o.torna(_t(u), [[0.205, 0.040], [0.206, 0.250], [0.200, 0.305], [0.178, 0.360], [0.140, 0.405], [0.090, 0.436], [0.040, 0.450], [0.0, 0.453]], Color(0.84, 0.95, 1.0, 0.13), 36, "cam")
	o.torna(_t(u + Vector3(0, 0.452, 0)), [[0.0, 0.0], [0.013, 0.0], [0.009, 0.008], [0.018, 0.022], [0.016, 0.034], [0.0, 0.042]], PIRINC, 16, "metal")
	o.kur(b)
	# ekran: yeşil ışıklı, yılan oyunu
	var st := _bas()
	var ek := t * _t(Vector3(0, 0.029, 0.0142))
	var kare := func(x0: float, y0: float, x1: float, y1: float, renk: Color, z: float) -> void:
		for e: Array in [[0, 1], [1, 1], [1, 0], [0, 1], [1, 0], [0, 0]]:
			st.set_color(renk)
			st.add_vertex(ek * Vector3(x1 if e[0] == 1 else x0, y1 if e[1] == 1 else y0, z))
	kare.call(-0.0155, -0.0135, 0.0155, 0.0135, Color("a8d85a"), 0.0)
	for g: Array in [[-6, 3], [-5, 3], [-4, 3], [-3, 3], [-2, 3], [-2, 2], [-2, 1], [-2, 0], [-1, 0], [0, 0], [1, 0], [2, 0], [2, 1], [2, 2], [5, -3]]:
		kare.call(g[0] * 0.0021 - 0.0009, g[1] * 0.0028 - 0.0012, g[0] * 0.0021 + 0.0009, g[1] * 0.0028 + 0.0012, Color("26380e"), 0.0004)
	_bitir(b, st, "TelefonEkran", isik_mal())


## Kart levha (duvarda ya da eşyanın önünde): pirinç kenarlı fildişi; yazısını Bureau koyar
static func kart(b: Node3D, p: Vector3, yaw: float, en: float, boy := 0.10) -> void:
	var o := Ofis.new()
	var t := _t(p, yaw)
	o.kutu(t, Vector3(en, boy, 0.010), 0.004, PIRINC, "metal")
	o.kutu(t * _t(Vector3(0, 0, 0.004)), Vector3(en - 0.018, boy - 0.018, 0.007), 0.003, Color("efe6cc"))
	o.kur(b)


## Tahta sandık (sandal ve kafes kaidesi): çıtalı yüzler, demir köşe. p: zemin
static func sandik(o: Ofis, p: Vector3, s: Vector3, renk := Color("7a5534")) -> void:
	o.golge(p, 0.0, s.x, s.z, 0.55, 0.14)
	o.kutu(_t(p + Vector3(0, s.y * 0.5, 0)), s - Vector3(0.03, 0.02, 0.03), 0.004, renk.darkened(0.35))
	var n := 3
	for i in n:
		var y := s.y * (i + 0.5) / n
		var c := renk.darkened(0.10 * (i % 2))
		for e: float in [-1.0, 1.0]:
			o.kutu(_t(p + Vector3(0, y, e * (s.z * 0.5 - 0.010))), Vector3(s.x, s.y / n - 0.012, 0.018), 0.004, c)
			o.kutu(_t(p + Vector3(e * (s.x * 0.5 - 0.010), y, 0)), Vector3(0.018, s.y / n - 0.012, s.z - 0.02), 0.004, c.darkened(0.05))
	for ex: float in [-1.0, 1.0]:
		for ez: float in [-1.0, 1.0]:
			o.kutu(_t(p + Vector3(ex * (s.x * 0.5 - 0.004), s.y * 0.5, ez * (s.z * 0.5 - 0.030))), Vector3(0.022, s.y, 0.055), 0.004, renk.lightened(0.08))
			o.kutu(_t(p + Vector3(ex * (s.x * 0.5 - 0.030), s.y * 0.5, ez * (s.z * 0.5 - 0.004))), Vector3(0.055, s.y, 0.022), 0.004, renk.lightened(0.05))
			for y: float in [0.05, s.y - 0.05]:
				o.torna(_t(p + Vector3(ex * (s.x * 0.5 + 0.007), y, ez * (s.z * 0.5 - 0.030))) * Transform3D(Basis(Vector3.BACK, -ex * PI * 0.5), Vector3.ZERO), [[0.006, 0.0], [0.0, 0.003]], Color("2a2624"), 8, "parlak")
	for i in 4:
		o.kutu(_t(p + Vector3(0, s.y + 0.006, -s.z * 0.5 + s.z * (i + 0.5) / 4.0)), Vector3(s.x + 0.03, 0.018, s.z / 4.0 - 0.006), 0.004, renk.lightened(0.04 * (i % 2)))


## Roma sandaleti, içinde beyaz spor çorabı (kadife altlıkta). p: sandığın üstü
static func sandalet(b: Node3D, p: Vector3) -> void:
	var o := Ofis.new()
	sandik(o, Vector3(p.x, 0, p.z), Vector3(0.70, 0.50, 0.50))
	var u := p + Vector3(0, 0.017, 0)
	o.kutu(_t(u + Vector3(0, 0.012, 0)), Vector3(0.52, 0.024, 0.36), 0.010, Color("5a1a22"))
	var t := _t(u + Vector3(-0.02, 0.026, 0), -62.0)      # burnu öne, girişe
	var dr := Color("7a4a26")
	for k in 9:      # taban: ayak biçimli, dilim dilim
		var f := k / 8.0
		var z := lerpf(-0.125, 0.135, f)
		var w := 0.074 + 0.026 * sin(PI * clampf((f - 0.35) / 0.65, 0.0, 1.0)) - 0.030 * smoothstep(0.88, 1.0, f) - 0.016 * (1.0 - smoothstep(0.0, 0.12, f))
		o.kutu(t * _t(Vector3(0.006 * sin(f * 3.0), 0.009, z)), Vector3(w, 0.018, 0.040), 0.006, dr.darkened(0.2))
	# çorap: burun, taban, topuk, konç (lastiği iki şeritli)
	var ck := Color("f2f0ea")
	for q: Array in [[Vector3(0.004, 0.046, 0.085), Vector3(0.044, 0.030, 0.058)], [Vector3(0, 0.050, 0.020), Vector3(0.040, 0.034, 0.070)], [Vector3(0, 0.050, -0.060), Vector3(0.036, 0.036, 0.055)]]:
		o.torna(t * Transform3D(Basis.from_scale(q[1]), q[0]), [[0.0, -1.0], [0.5, -0.87], [0.87, -0.5], [1.0, 0.0], [0.87, 0.5], [0.5, 0.87], [0.0, 1.0]], ck, 18)
	o.torna(t * _t(Vector3(0, 0.050, -0.066), 0.0, Vector3(4, 0, 0)), [[0.036, 0.0], [0.037, 0.050], [0.034, 0.090], [0.038, 0.135], [0.040, 0.170], [0.041, 0.176], [0.036, 0.176], [0.030, 0.120]], ck, 20)
	for y: float in [0.146, 0.160]:
		o.torna(t * _t(Vector3(0, 0.050 + y, -0.066 + y * 0.07)), [[0.0395, 0.0], [0.0408, 0.003], [0.0398, 0.007]], Color("b8323a"), 20)
	# deri kayışlar
	for q: Array in [[0.095, 0.050, 0.038], [0.055, 0.046, 0.044], [0.015, 0.044, 0.048], [-0.030, 0.043, 0.048]]:
		var on := Vector3.ZERO
		for i in 11:
			var a := PI * i / 10.0
			var v := t * Vector3(cos(a) * float(q[1]), 0.020 + sin(a) * (float(q[2]) + 0.022), q[0])
			if i > 0:
				o.boru(on, v, 0.0062, dr, "mat", 7)
			on = v
	o.boru(t * Vector3(0, 0.083, 0.098), t * Vector3(0, 0.094, -0.030), 0.0062, dr, "mat", 7)
	for y: float in [0.105, 0.135]:
		o.torna(t * _t(Vector3(0, y, -0.064)), [[0.0385, 0.0], [0.0425, 0.003], [0.0425, 0.010], [0.0385, 0.013]], dr, 20)
	o.torna(t * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.042, 0.141, -0.064)), [[0.009, 0.0], [0.008, 0.004], [0.0, 0.005]], PIRINC, 12, "metal")
	o.kur(b)


## Tel kafes: sandık üstünde, saman yataklı, içinde tavuk. p: zemin
static func kafes(b: Node3D, p: Vector3) -> void:
	var o := Ofis.new()
	o.agac = true
	var s := Vector3(0.90, 0.50, 0.62)
	sandik(o, p, s, Color("6e4c30"))
	var y0 := s.y + 0.016
	var W := 0.72
	var D := 0.50
	var H := 0.52
	var tl := Color("8a8f90")
	o.kutu(_t(p + Vector3(0, y0 + 0.018, 0)), Vector3(W + 0.03, 0.036, D + 0.03), 0.010, Color("5a4632"))
	for y: float in [0.05, 0.22, H - 0.02]:
		for e: float in [-1.0, 1.0]:
			o.boru(p + Vector3(-W * 0.5, y0 + y, e * D * 0.5), p + Vector3(W * 0.5, y0 + y, e * D * 0.5), 0.0045, tl, "parlak", 6)
			o.boru(p + Vector3(e * W * 0.5, y0 + y, -D * 0.5), p + Vector3(e * W * 0.5, y0 + y, D * 0.5), 0.0045, tl, "parlak", 6)
	for i in 15:
		var x := -W * 0.5 + W * i / 14.0
		for e: float in [-1.0, 1.0]:
			if e < 0.0 or absf(x + 0.0) > 0.0:
				o.boru(p + Vector3(x, y0 + 0.03, e * D * 0.5), p + Vector3(x, y0 + H - 0.02, e * D * 0.5), 0.0026, tl, "parlak", 5)
		var on := p + Vector3(x, y0 + H - 0.02, -D * 0.5)      # kubbeli üst
		for k in range(1, 9):
			var f := k / 8.0
			var n := p + Vector3(x, y0 + H - 0.02 + 0.11 * sin(PI * f), lerpf(-D * 0.5, D * 0.5, f))
			o.boru(on, n, 0.0026, tl, "parlak", 5)
			on = n
	for i in range(1, 10):
		var z := -D * 0.5 + D * i / 10.0
		for e: float in [-1.0, 1.0]:
			o.boru(p + Vector3(e * W * 0.5, y0 + 0.03, z), p + Vector3(e * W * 0.5, y0 + H - 0.02 + 0.11 * sin(PI * i / 10.0), z), 0.0026, tl, "parlak", 5)
	var tp := p + Vector3(0, y0 + H + 0.09, 0)      # taşıma halkası
	var once := tp + Vector3(-0.05, 0, 0)
	for k in range(1, 9):
		var a := PI - PI * k / 8.0
		var q := tp + Vector3(cos(a) * 0.05, sin(a) * 0.055, 0)
		o.boru(once, q, 0.0055, PIRINC, "metal", 8)
		once = q
	var rng := RandomNumberGenerator.new()
	rng.seed = 1204
	for k in 90:      # saman
		var c := p + Vector3(rng.randf_range(-0.31, 0.31), y0 + 0.040 + rng.randf() * 0.018, rng.randf_range(-0.20, 0.20))
		var a := rng.randf() * TAU
		o.boru(c, c + Vector3(cos(a) * 0.075, rng.randf_range(-0.008, 0.020), sin(a) * 0.075), 0.0026, Color("d8b660").darkened(rng.randf() * 0.3), "mat", 4)
	o.kutu(_t(p + Vector3(0.25, y0 + 0.062, 0.14)), Vector3(0.12, 0.04, 0.08), 0.014, Color("8a5a3a"))      # yemlik
	o.kur(b)
	GModel.koy(b, "tavuk", p + Vector3(-0.03, y0 + 0.045, 0), 200.0, {"boy": 0.36})


## Şemsiyelik: döküm ayaklı pirinç kova, içinde kapalı şemsiye ve baston. p: zemin
static func semsiyelik(b: Node3D, p: Vector3) -> void:
	var o := Ofis.new()
	o.golge(p, 0.0, 0.24, 0.24, 0.55, 0.12)
	o.torna(_t(p), [[0.0, 0.0], [0.135, 0.0], [0.140, 0.018], [0.118, 0.030], [0.122, 0.40], [0.132, 0.414], [0.134, 0.426], [0.124, 0.430], [0.114, 0.424], [0.112, 0.05], [0.0, 0.045]], Color("9a7434"), 26, "parlak")
	for y: float in [0.12, 0.32]:
		o.torna(_t(p + Vector3(0, y, 0)), [[0.120, 0.0], [0.126, 0.006], [0.120, 0.012]], PIRINC.lightened(0.1), 26, "metal")
	var t := _t(p + Vector3(0.03, 0.05, 0.0), 30.0, Vector3(0, 0, -5))
	o.boru(t * Vector3(0, 0, 0), t * Vector3(0, 0.96, 0), 0.0075, Color("23201e"), "parlak", 10)
	for k in 8:      # sarılı bez: sekiz kat
		var a := TAU * k / 8.0
		var on := t * Vector3(cos(a) * 0.006, 0.05, sin(a) * 0.006)
		for i in range(1, 9):
			var f := i / 8.0
			var r := 0.030 * sin(PI * clampf(f * 0.92 + 0.05, 0.0, 1.0))
			var q := t * Vector3(cos(a + f * 1.3) * r, 0.05 + f * 0.70, sin(a + f * 1.3) * r)
			o.boru(on, q, 0.006 + 0.010 * sin(PI * f), Color("2c2e48").darkened(0.14 * (k % 2)), "mat", 6)
			on = q
	o.torna(t * _t(Vector3(0, 0.44, 0)), [[0.036, 0.0], [0.043, 0.004], [0.043, 0.016], [0.036, 0.020]], Color("1a1b2a"), 16)
	var on2 := t * Vector3(0, 0.94, 0)
	for i in range(1, 11):      # kıvrık sap
		var a := PI * i / 10.0 * 1.12
		var q := t * Vector3(0.045 - cos(a) * 0.045, 0.95 + sin(a) * 0.050, 0)
		o.boru(on2, q, 0.0125, Color("8a5a30"), "parlak", 12)
		on2 = q
	o.boru(p + Vector3(-0.04, 0.05, 0.03), p + Vector3(-0.10, 0.90, 0.06), 0.011, Color("6a4426"), "parlak", 10)
	o.torna(_t(p + Vector3(-0.1012, 0.90, 0.0607)), [[0.012, 0.0], [0.022, 0.010], [0.025, 0.026], [0.016, 0.042], [0.0, 0.047]], PIRINC, 16, "metal")
	o.kur(b)


# ---------------------------------------------------------------- koridor

## Ofisin koridora bakan yüzü: yeni odanın duvarları tek yüzlü, koridordan bakınca oda duvarsız görünüyordu
static func ofis_dis_yuz(b: Node3D, en: float, tavan: float) -> void:
	var m := Koridor._malzeme(b, 0)
	for q: Array in [[Vector3(en * 0.5 - 0.78, tavan, 0.02), Vector3(-(en * 0.5 + 0.78) * 0.5, tavan * 0.5, -0.214)],
		[Vector3(en * 0.5 - 0.78, tavan, 0.02), Vector3((en * 0.5 + 0.78) * 0.5, tavan * 0.5, -0.214)],
		[Vector3(1.56, tavan - 2.38, 0.02), Vector3(0, 2.38 + (tavan - 2.38) * 0.5, -0.214)]]:
		var mi := MeshInstance3D.new()
		mi.name = "OfisDis"
		var bm := BoxMesh.new()
		bm.size = q[0]
		mi.mesh = bm
		mi.position = q[1]
		mi.material_override = m
		mi.set_meta("model", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)


## Duvar aplikleri: pirinç rozet, kıvrık kol, buzlu cam lale. liste: [yön (±1), z]
static func aplikler(b: Node3D, liste: Array, x: float, y: float) -> void:
	var o := Ofis.new()
	var st := _bas()
	for q: Array in liste:
		var e: float = q[0]
		var t := _t(Vector3(e * x, y, q[1]), -90.0 * e)
		o.torna(t * _one(Vector3.ZERO), [[0.0, 0.0], [0.058, 0.0], [0.054, 0.010], [0.034, 0.018], [0.016, 0.030], [0.0, 0.032]], PIRINC, 22, "metal")
		var on := t * Vector3(0, 0, 0.02)
		for i in range(1, 9):
			var a := PI * 0.5 * i / 8.0
			var n := t * Vector3(0, -0.055 * sin(a * 2.0) * 0.6 + 0.02 * (1.0 - cos(a)), 0.02 + 0.095 * sin(a))
			o.boru(on, n, 0.0075, PIRINC, "metal", 9)
			on = n
		var u := t * _t(Vector3(0, 0.020, 0.115))
		o.torna(u, [[0.0, -0.012], [0.026, -0.008], [0.030, 0.004], [0.024, 0.016], [0.0, 0.018]], PIRINC, 18, "metal")
		var pr := [[0.024, 0.014], [0.044, 0.034], [0.056, 0.066], [0.058, 0.098], [0.066, 0.124], [0.072, 0.134]]
		for k in pr.size() - 1:
			for i in 18:
				for v: Array in [[k, i], [k + 1, i + 1], [k, i + 1], [k, i], [k + 1, i], [k + 1, i + 1]]:
					var a := TAU * (int(v[1]) % 18) / 18.0
					var w: Array = pr[v[0]]
					var dal := 1.0 + 0.05 * sin(a * 6.0) * smoothstep(0.08, 0.134, float(w[1]))
					st.set_color(Color("ffe2a8").lerp(Color("f0a850"), clampf(float(w[1]) / 0.16, 0.0, 1.0)))
					st.add_vertex(u * Vector3(cos(a) * float(w[0]) * dal, w[1], sin(a) * float(w[0]) * dal))
	o.kur(b)
	var m := isik_mal().duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bitir(b, st, "AplikCam", m)


## Koridor hoparlörü: gri kutu ve pirinç koni. p: duvar yüzü
static func hoparlor(b: Node3D, p: Vector3, yaw: float) -> void:
	var o := Ofis.new()
	var t := _t(p, yaw)
	o.kutu(t * _t(Vector3(0, 0, 0.03)), Vector3(0.30, 0.30, 0.06), 0.018, Color("4a4f52"), "parlak")
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			o.torna(t * _one(Vector3(sx * 0.125, sy * 0.125, 0.060)), [[0.010, 0.0], [0.0, 0.004]], KROM, 10, "metal")
	var h := t * _t(Vector3(0, 0, 0.06), 0.0, Vector3(8, 0, 0)) * _one(Vector3.ZERO)
	var pk := PIRINC.lightened(0.05)
	o.torna(h, [[0.0, 0.0], [0.050, 0.0], [0.050, 0.055], [0.036, 0.075], [0.042, 0.140], [0.062, 0.210], [0.102, 0.280], [0.165, 0.335], [0.172, 0.340]], pk, 30, "parlak")
	o.torna(h, [[0.172, 0.340], [0.166, 0.346], [0.098, 0.288], [0.056, 0.215], [0.030, 0.130], [0.0, 0.120]], pk.darkened(0.35), 30, "parlak")
	o.torna(h, [[0.0, 0.130], [0.026, 0.130], [0.030, 0.190], [0.016, 0.230], [0.0, 0.238]], Color("3a3a3e"), 16, "parlak")
	o.boru(t * Vector3(0.10, 0.15, 0.02), t * Vector3(0.10, 0.52, 0.012), 0.006, Color("1c1c1e"), "mat", 6)
	o.kur(b)


## Alarm lambası (çakar): pirinç kaide, kırmızı cam kubbe, tel kafes. p: duvar yüzü, yaw: baktığı yan. Dönen, YANAN camı verir
## (gizli başlar; alarmda görünür yapılır). katman: Nihat'ın odasında duvar lambasını almak için odanın kendi ışık katmanı da
## verilir (yalnız 1. katmandayken orada kapkara bir delik gibi duruyordu).
static func cakar(b: Node3D, p: Vector3, yaw: float, katman := 1) -> MeshInstance3D:
	var k := Node3D.new()
	k.name = "Cakar"
	k.transform = _t(p, yaw)
	b.add_child(k)
	var o := Ofis.new()
	o.kutu(_t(Vector3(0, 0, 0.012)), Vector3(0.24, 0.24, 0.024), 0.010, PIRINC_K, "parlak")
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			o.torna(_one(Vector3(sx * 0.100, sy * 0.100, 0.024)), [[0.009, 0.0], [0.007, 0.003], [0.0, 0.004]], KROM, 10, "parlak")
	o.torna(_one(Vector3(0, 0, 0.024)), [[0.108, 0.0], [0.108, 0.012], [0.099, 0.022], [0.090, 0.022]], PIRINC, 28, "parlak")
	var yay := [[0.090, 0.0], [0.090, 0.034], [0.082, 0.072], [0.061, 0.104], [0.032, 0.122], [0.0, 0.127]]
	o.torna(_one(Vector3(0, 0, 0.034)), yay, Color("7a1e18"), 28, "parlak")
	for i in 6:      # tel kafes: altı dilme, bir kuşak
		var a := TAU * i / 6.0 + PI / 6.0
		var yon := Vector3(cos(a), sin(a), 0)
		for j in yay.size() - 1:
			o.boru(yon * (float(yay[j][0]) + 0.011) + Vector3(0, 0, 0.034 + float(yay[j][1]) * 1.09), yon * (float(yay[j + 1][0]) + 0.011 * signf(yay[j + 1][0])) + Vector3(0, 0, 0.034 + float(yay[j + 1][1]) * 1.09), 0.0036, KROM, "parlak", 6)
	for i in 24:
		var a := TAU * i / 24.0
		var c := TAU * (i + 1) / 24.0
		o.boru(Vector3(cos(a), sin(a), 0) * 0.097 + Vector3(0, 0, 0.100), Vector3(cos(c), sin(c), 0) * 0.097 + Vector3(0, 0, 0.100), 0.0036, KROM, "parlak", 6)
	o.kur(k)
	var yanan := Props.ball(k, 0.0935, Vector3(0, 0, 0.036), Color("ff2a1a"), Vector3(1, 1, 1.38), 20, 3.0, false)
	yanan.name = "AlarmBeacon"
	yanan.visible = false
	for m: Node in k.get_children():
		if m is VisualInstance3D:
			(m as VisualInstance3D).layers = katman
	return yanan


## Bankacı lambası: pirinç ayak, eğik boyun, yeşil cam başlık (altı sıcak yanar), zincirli anahtar. p: masanın üstü, önü +z
static func banka_lambasi(b: Node3D, p: Vector3, yaw := 0.0) -> void:
	var o := Ofis.new()
	var t := _t(p, yaw)
	o.torna(t, [[0.0, 0.0], [0.074, 0.0], [0.074, 0.008], [0.062, 0.016], [0.030, 0.021], [0.014, 0.034], [0.010, 0.050], [0.0, 0.050]], PIRINC, 28, "parlak")
	o.boru(t * Vector3(0, 0.045, 0), t * Vector3(0, 0.235, 0), 0.0068, PIRINC, "parlak", 12)
	o.torna(t * _t(Vector3(0, 0.120, 0)), [[0.007, 0.0], [0.012, 0.007], [0.012, 0.015], [0.007, 0.022]], PIRINC, 16, "parlak")
	var cam := Color("1f7a4c")
	var f := func(u: float, v: float) -> Vector3:      # başlık: x boyunca oluk, altı açık
		var a := lerpf(-0.10, PI + 0.10, v)
		return Vector3((u - 0.5) * 0.235, 0.228 + sin(a) * 0.047, 0.014 + cos(a) * 0.066)
	o.kabuk(t, f, 4, 16, func(_u: float, _v: float) -> Color: return cam, false, true, "parlak")      # dış yüz yeşil, astarı sütlü
	o.kabuk(t * Transform3D(Basis.from_scale(Vector3(0.985, 0.985, 0.97)), Vector3.ZERO), f, 2, 16, func(_u: float, _v: float) -> Color: return Color("f3ecd2"), false, false, "parlak")
	for s: float in [-1.0, 1.0]:      # yan kapaklar
		o.kutu(t * _t(Vector3(s * 0.118, 0.246, 0.014)), Vector3(0.006, 0.046, 0.100), 0.0025, cam.darkened(0.25), "parlak")
	o.boru(t * Vector3(0.060, 0.236, 0.046), t * Vector3(0.060, 0.150, 0.046), 0.0014, PIRINC, "parlak", 6)
	o.torna(t * _t(Vector3(0.060, 0.140, 0.046)), [[0.0, 0.0], [0.005, 0.003], [0.005, 0.009], [0.0, 0.012]], PIRINC, 10, "parlak")
	o.kur(b)
	var ampul := Props.ball(b, 0.018, t * Vector3(0, 0.236, 0.014), Color("ffdf9a"), Vector3(4.6, 0.9, 1.0), 12, 2.2, false)
	ampul.rotation.y = deg_to_rad(yaw)


## Kayıt masası: ceviz, pano yüzlü, pirinç kulplu; yazıcı -z tarafında oturur, ön yüz +z (yaw)
static func kayit_masasi(b: Node3D, p: Vector3, yaw: float, w: float) -> void:
	var o := Ofis.new()
	o.agac = true
	var t := _t(p - Vector3(0, 0.045, 0), yaw)      # tabla 75,5 cm (80 cm'de oturanın kolları tablaya giriyordu); baza yere gömülür
	var c := Color("5c3822")
	o.golge(p, yaw, w, 0.50, 0.55, 0.16)
	o.kutu(t * _t(Vector3(0, 0.780, 0)), Vector3(w + 0.06, 0.040, 0.56), 0.014, c.lightened(0.05), "parlak")
	o.kutu(t * _t(Vector3(0, 0.745, 0.0)), Vector3(w + 0.01, 0.030, 0.51), 0.008, c.darkened(0.2))
	o.kutu(t * _t(Vector3(0, 0.385, 0.225)), Vector3(w - 0.02, 0.70, 0.030), 0.006, c.darkened(0.12))
	for s: float in [-1.0, 1.0]:
		o.kutu(t * _t(Vector3(s * (w * 0.5 - 0.02), 0.385, 0)), Vector3(0.036, 0.70, 0.48), 0.008, c)
		o.kutu(t * _t(Vector3(s * (w * 0.5 - 0.035), 0.385, 0.240)), Vector3(0.075, 0.70, 0.030), 0.010, c.lightened(0.04))
		for y: Array in [[0.075, 0.10], [0.690, 0.08]]:
			o.kutu(t * _t(Vector3(0, y[0], 0.240)), Vector3(w - 0.12, y[1], 0.028), 0.010, c.lightened(0.02))
		o.kutu(t * _t(Vector3(s * w * 0.225, 0.385, 0.243)), Vector3(w * 0.40, 0.46, 0.018), 0.012, c.lightened(0.06))
	o.kutu(t * _t(Vector3(0, 0.025, 0)), Vector3(w + 0.02, 0.05, 0.53), 0.012, c.darkened(0.35))
	o.kutu(t * _t(Vector3(0, 0.60, 0.257)), Vector3(0.72, 0.185, 0.012), 0.004, PIRINC, "metal")
	o.kutu(t * _t(Vector3(0, 0.60, 0.2615)), Vector3(0.698, 0.163, 0.008), 0.003, Color("24382f"))
	o.kur(b)


## Çay ve evrak arabası: krom boru iskelet, korkuluklu iki raf, lastik tekerler; üstte semaver ve bardaklar, altta simit,
## dosyalar. Tutamaklar y 0.98, z ±0.46 (Zeki'nin elleri oraya göre)
static func araba(c: Node3D) -> void:
	var o := Ofis.new()
	o.agac = true
	var kr := KROM
	for sx: float in [-0.24, 0.24]:
		for sz: float in [-0.44, 0.44]:
			o.boru(Vector3(sx, 0.13, sz), Vector3(sx, 0.94, sz), 0.014, kr, "parlak", 12)
			o.torna(_t(Vector3(sx, 0.935, sz)), [[0.014, 0.0], [0.018, 0.010], [0.012, 0.022], [0.0, 0.026]], kr, 12, "parlak")
			# teker: çatal, lastik, göbek
			o.boru(Vector3(sx, 0.13, sz), Vector3(sx, 0.105, sz), 0.018, Color("55585c"), "parlak", 10)
			for e: float in [-1.0, 1.0]:
				o.kutu(_t(Vector3(sx + e * 0.021, 0.085, sz)), Vector3(0.005, 0.075, 0.028), 0.002, Color("6a6e72"), "parlak")
			var x := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(sx + 0.015, 0.058, sz))
			o.torna(x, [[0.0, 0.0], [0.040, 0.0], [0.055, 0.004], [0.058, 0.015], [0.055, 0.026], [0.040, 0.030], [0.0, 0.030]], Color("1d1d20"), 22)
			o.torna(x, [[0.026, -0.002], [0.026, 0.032]], kr, 14, "parlak")
	for y: float in [0.27, 0.775]:
		o.kutu(_t(Vector3(0, y, 0)), Vector3(0.50, 0.026, 0.90), 0.010, Color("8a5c38"), "parlak")
		for sx: float in [-0.24, 0.24]:
			o.boru(Vector3(sx, y + 0.085, -0.44), Vector3(sx, y + 0.085, 0.44), 0.008, kr, "parlak", 8)
	for sz: float in [-0.46, 0.46]:
		o.boru(Vector3(-0.24, 0.94, sz * 0.957), Vector3(-0.24, 0.98, sz), 0.012, kr, "parlak", 10)
		o.boru(Vector3(0.24, 0.94, sz * 0.957), Vector3(0.24, 0.98, sz), 0.012, kr, "parlak", 10)
		o.boru(Vector3(-0.25, 0.98, sz), Vector3(0.25, 0.98, sz), 0.015, Color("2a1a14"), "mat", 12)
	for g in 5:
		o.cay(Vector3(-0.15 + (g % 3) * 0.13, 0.788, -0.33 + (g / 3) * 0.12), g * 40.0)
	# alt raf: simit tepsisi
	o.torna(_t(Vector3(-0.02, 0.284, -0.23)), [[0.0, 0.0], [0.170, 0.0], [0.182, 0.020], [0.178, 0.020], [0.165, 0.004], [0.0, 0.004]], Color("b8743a"), 28, "parlak")
	for k in 9:
		var a := k * TAU / 5.0
		var m := _t(Vector3(-0.02 + cos(a) * (0.085 if k < 5 else 0.05), 0.303 + 0.026 * (k / 5), -0.23 + sin(a) * (0.085 if k < 5 else 0.05)), k * 50.0, Vector3(4 * (k % 3), 0, 3 * (k % 2)))
		var on := m * Vector3(0.052, 0, 0)
		for i in range(1, 13):
			var b := TAU * i / 12.0
			var q := m * Vector3(cos(b) * 0.052, 0, sin(b) * 0.052)
			o.boru(on, q, 0.0135, Color("b06a2c").darkened(0.10 * (k % 3)), "mat", 7)
			on = q
	o.kur(c)
	Koridor.dosyalar(c, [[Vector3(0.09, 0.284, 0.20), 0.22, 0.22, 0.30, 41], [Vector3(-0.14, 0.284, 0.22), 0.13, 0.20, 0.28, 42]])
	if GModel.koy(c, "semaver_1977", Vector3(0.0, 0.783, 0.16), 90.0, {"on": "-x", "boy": 0.40, "kat": "metal"}) == null:
		var s := Ofis.new()
		s.torna(_t(Vector3(0, 0.788, 0.16)), [[0.0, 0.0], [0.07, 0.0], [0.05, 0.03], [0.10, 0.09], [0.11, 0.18], [0.08, 0.25], [0.03, 0.27], [0.03, 0.33], [0.0, 0.34]], PIRINC, 24, "metal")
		s.kur(c)


## Sırtlığında ceket asılı sandalye: ceket askısız, omuzları sırtlığa geçmiş
static func ceket(b: Node3D, p: Vector3, yaw: float, renk: Color) -> void:
	var st := _bas()
	Koridor._giysi(st, {"yer": p, "yaw": yaw, "renk": renk, "sus": renk.darkened(0.3), "boy": 0.60, "etek": 0.215, "kol": 0.44, "faz": 1.3})
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	m.metallic_specular = 0.2
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bitir(b, st, "Ceket", m, true)


## Teşkilat şeması: pervazlı büyük levha. p: duvar yüzü
static func sema(b: Node3D, p: Vector3, yaw: float) -> void:
	var o := Ofis.new()
	o.agac = true
	var st := _bas()
	var t := _t(p, yaw)
	o.golge_x(t * _one(Vector3(0, -0.02, 0.004)), 1.60, 1.10, 0.45, 0.07)
	for s: float in [-1.0, 1.0]:
		o.kutu(t * _t(Vector3(s * 0.775, 0, 0.022)), Vector3(0.06, 1.12, 0.044), 0.014, CEVIZ)
		o.kutu(t * _t(Vector3(0, s * 0.525, 0.0225)), Vector3(1.60, 0.06, 0.044), 0.014, CEVIZ.lightened(0.04))
	sayfa(st, t * _t(Vector3(0, 0, 0.016)), "sema", Vector2(1.52, 1.013))
	o.kur(b)
	_bitir(b, st, "Sema", kagit_mal())


## Yönetmelik levhaları: kabartma pirinç plakalar, vidalı. yerler: [z, y, renk]
static func yonetmelik(b: Node3D, x: float, yerler: Array) -> void:
	var o := Ofis.new()
	o.agac = true
	var orta := Vector3.ZERO
	for q: Array in yerler:
		var t := _t(Vector3(x, q[1], q[0]), -90.0)
		orta += Vector3(0, q[1], q[0]) / yerler.size()
		var c: Color = q[2]
		o.kutu(t * _t(Vector3(0, 0, 0.012)), Vector3(0.74, 0.37, 0.018), 0.007, c.darkened(0.25), "parlak")
		o.kutu(t * _t(Vector3(0, 0, 0.018)), Vector3(0.70, 0.33, 0.014), 0.005, c, "parlak")
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				o.torna(t * _one(Vector3(sx * 0.325, sy * 0.142, 0.025)), [[0.010, 0.0], [0.008, 0.004], [0.0, 0.005]], c.lightened(0.25), 10, "parlak")
		for k in 3:      # kazınmış madde satırları
			o.kutu(t * _t(Vector3(-0.02 * k, -0.045 - k * 0.032, 0.0252)), Vector3(0.50 - 0.09 * k, 0.007, 0.001), 0.0004, c.darkened(0.62))
	var g := _t(Vector3(x, orta.y, orta.z), -90.0)
	for s: float in [-1.0, 1.0]:      # ahşap zemin levhasının pervazı
		o.kutu(g * _t(Vector3(s * 2.06, 0, 0.012)), Vector3(0.07, 1.90, 0.05), 0.016, CEVIZ.lightened(0.05))
		o.kutu(g * _t(Vector3(0, s * 0.93, 0.0125)), Vector3(4.19, 0.07, 0.05), 0.016, CEVIZ.lightened(0.08))
	o.kur(b)


## Koyu zeminli, pirinç kenarlı yazı levhası (yazısını Bureau koyar)
static func levha(b: Node3D, p: Vector3, yaw: float, en: float, boy: float, renk := Color("24382f")) -> void:
	var o := Ofis.new()
	var t := _t(p, yaw)
	o.golge_x(t * _one(Vector3(0, -0.015, -0.0025)), en, boy, 0.4, 0.05)      # duvara 1,5 mm (yapışıkken titriyordu)
	o.kutu(t * _t(Vector3(0, 0, 0.004)), Vector3(en, boy, 0.022), 0.008, PIRINC, "metal")
	o.kutu(t * _t(Vector3(0, 0, 0.010)), Vector3(en - 0.04, boy - 0.04, 0.018), 0.005, renk, "parlak")
	o.kur(b)


## Pirinç direkler arasında sarkan kadife kordon. a, c: direklerin yerdeki yeri
static func kordon(b: Node3D, a: Vector3, c: Vector3) -> void:
	var o := Ofis.new()
	for p: Vector3 in [a, c]:
		o.golge(p, 0.0, 0.22, 0.22, 0.5, 0.10)
		o.torna(_t(p), [[0.0, 0.0], [0.150, 0.0], [0.155, 0.010], [0.140, 0.026], [0.060, 0.044], [0.030, 0.060], [0.024, 0.090], [0.024, 0.830], [0.036, 0.842], [0.036, 0.866], [0.024, 0.878], [0.022, 0.920], [0.034, 0.934], [0.050, 0.965], [0.048, 0.990], [0.030, 1.012], [0.0, 1.020]], PIRINC.lightened(0.08), 26, "metal")
	var y := Vector3(0, 0.854, 0)
	var d := (c - a).normalized()
	var on := a + y + d * 0.04
	var son := c + y - d * 0.04
	var a0 := on
	for i in range(1, 25):
		var f := i / 24.0
		var q := a0.lerp(son, f) + Vector3(0, -0.24 * (1.0 - pow(2.0 * f - 1.0, 2.0)), 0)
		o.boru(on, q, 0.021, Color("8e1826"), "mat", 12)
		on = q
	for q: Vector3 in [a0, son]:      # pirinç uçluk
		o.torna(_t(q + Vector3(0, -0.026, 0)), [[0.0, 0.0], [0.024, 0.004], [0.027, 0.026], [0.024, 0.048], [0.0, 0.052]], PIRINC, 14, "metal")
	o.kur(b)


## Saha asansörünün pirinç kanadı: art deko kabartma, iki yüzünde. kanat: 0,06 x 2,6 x 0,95'lik levhanın düğümü
static func asansor_kanadi(kanat: Node3D, dis: float) -> void:
	var o := Ofis.new()
	var a := Color("a67c32")
	var c := Color("cda656")
	var k := Color("6e5020")
	for e: float in [-1.0, 1.0]:
		var t := _t(Vector3(e * 0.030, 0, 0), 90.0 * e)
		var d := dis * -e      # kanadın dış kenarı bu yüzde hangi yanda
		for s: float in [-1.0, 1.0]:
			o.kutu(t * _t(Vector3(s * 0.435, 0, 0.004)), Vector3(0.050, 2.56, 0.016), 0.005, c, "parlak")
			o.kutu(t * _t(Vector3(0, s * 1.255, 0.004)), Vector3(0.90, 0.050, 0.016), 0.005, c, "parlak")
			o.kutu(t * _t(Vector3(s * 0.385, 0.12, 0.002)), Vector3(0.012, 2.10, 0.010), 0.003, k, "parlak")
		o.kutu(t * _t(Vector3(0, -1.08, 0.003)), Vector3(0.80, 0.26, 0.012), 0.005, a.darkened(0.12), "parlak")      # tekmelik
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.17, -0.99]:
				o.torna(t * _one(Vector3(sx * 0.36, sy, 0.008)), [[0.010, 0.0], [0.008, 0.004], [0.0, 0.005]], k, 10, "parlak")
		# iki kanat birleşince tamamlanan güneş: ışınlar iç kenardan yayılır
		var m := Vector3(-d * 0.405, 0.10, 0.003)
		for i in 13:
			var ac := -PI * 0.5 + PI * i / 12.0
			var u := 0.70 if i % 2 == 0 else 0.56
			var yon := Vector3(d * cos(ac), sin(ac), 0)
			var son := m + yon * u
			son.x = clampf(son.x, -0.37, 0.37)
			var bas := m + yon * 0.21
			o.boru(t * bas, t * son, 0.0085 if i % 2 == 0 else 0.005, c if i % 2 == 0 else k, "parlak", 7)
		for r: float in [0.20, 0.155, 0.09]:
			var on := m + Vector3(0, -r, 0)
			for i in range(1, 13):
				var ac := -PI * 0.5 + PI * i / 12.0
				var q := m + Vector3(d * cos(ac) * r, sin(ac) * r, 0)
				o.boru(t * on, t * q, 0.007, c, "parlak", 7)
				on = q
		for i in 5:      # alt ve üst yatay basamaklar
			o.kutu(t * _t(Vector3(d * 0.03 * i, 1.13 - i * 0.045, 0.002)), Vector3(0.72 - 0.06 * i, 0.012, 0.010), 0.003, c if i % 2 == 0 else k, "parlak")
			o.kutu(t * _t(Vector3(d * 0.03 * i, -0.86 + i * 0.045, 0.002)), Vector3(0.72 - 0.06 * i, 0.012, 0.010), 0.003, c if i % 2 == 0 else k, "parlak")
	o.kur(kanat)


## Asansörün tarih paneli: pirinç gövde, vidalar, kol yatağı ve kırmızı topuzlu kol. p: duvar yüzü, önü +x
static func tarih_paneli(b: Node3D, cark: Node3D, p: Vector3) -> void:
	var o := Ofis.new()
	o.agac = true
	var t := _t(p, 90.0)
	o.golge_x(t * _one(Vector3(0, -0.02, 0.003)), 0.50, 0.68, 0.5, 0.06)
	o.kutu(t * _t(Vector3(0, 0, 0.036)), Vector3(0.50, 0.68, 0.072), 0.022, PIRINC, "metal")
	o.kutu(t * _t(Vector3(0, 0, 0.070)), Vector3(0.45, 0.63, 0.014), 0.006, PIRINC.lightened(0.10), "metal")
	o.kutu(t * _t(Vector3(0, 0.23, 0.077)), Vector3(0.40, 0.15, 0.016), 0.006, Color("5a4220"), "parlak")
	o.kutu(t * _t(Vector3(0, 0.23, 0.0815)), Vector3(0.375, 0.125, 0.014), 0.004, Color("15181a"), "parlak")
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			o.torna(t * _one(Vector3(sx * 0.205, sy * 0.295, 0.076)), [[0.010, 0.0], [0.008, 0.004], [0.0, 0.005]], PIRINC.darkened(0.3), 10, "metal")
	o.kutu(t * _t(Vector3(-0.16, -0.17, 0.079)), Vector3(0.030, 0.20, 0.010), 0.004, Color("15181a"))      # kol yarığı
	o.boru(t * Vector3(-0.16, -0.23, 0.078), t * Vector3(-0.16, -0.145, 0.135), 0.0095, KROM, "metal", 12)
	o.torna(t * _t(Vector3(-0.16, -0.165, 0.137)), [[0.0, 0.0], [0.018, 0.004], [0.030, 0.020], [0.031, 0.034], [0.020, 0.052], [0.0, 0.058]], Color("a8262f"), 18, "parlak")
	o.kur(b)
	var w := Ofis.new()      # çark: kendi ekseninde (+x) döner
	var x := Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3.ZERO)
	var on := Vector3(0.012, 0.115, 0)
	for i in range(1, 29):
		var a := TAU * i / 28.0
		var q := Vector3(0.012, cos(a) * 0.115, sin(a) * 0.115)
		w.boru(on, q, 0.0115, Color("4a2c1c"), "parlak", 10)
		on = q
	for i in 5:
		var a := TAU * i / 5.0
		w.boru(Vector3(0.008, 0, 0), Vector3(0.012, cos(a) * 0.110, sin(a) * 0.110), 0.0075, PIRINC, "metal", 8)
	w.torna(x, [[0.0, -0.020], [0.030, -0.018], [0.030, 0.012], [0.022, 0.024], [0.0, 0.028]], PIRINC, 20, "metal")
	w.torna(x * _t(Vector3(-0.0, 0.0, 0.0)), [[0.0, 0.028], [0.007, 0.028], [0.006, 0.034], [0.0, 0.036]], KROM, 10, "metal")
	w.boru(Vector3(0.012, 0.100, 0), Vector3(0.052, 0.100, 0), 0.010, Color("e8d8b0"), "parlak", 12)
	w.kur(cark)


## Başdenetçi masasının yüzü: yan aynalar, tablalı pervazlar, süpürgelik (gövde katıları Bureau'nun)
static func basdenetci(dr: Node3D) -> void:
	var o := Ofis.new()
	o.agac = true
	var c := Color("5c3822")
	o.golge(Vector3(0, 0, 0), 0.0, 2.3, 1.05, 0.55, 0.2)
	o.kutu(_t(Vector3(0, 0.842, 0)), Vector3(2.44, 0.012, 1.14), 0.005, c.lightened(0.10), "parlak")
	for s: float in [-1.0, 1.0]:
		o.kutu(_t(Vector3(0, 0.795, s * 0.555)), Vector3(2.44, 0.075, 0.030), 0.014, c.lightened(0.05), "parlak")
		o.kutu(_t(Vector3(s * 1.205, 0.795, 0)), Vector3(0.030, 0.075, 1.12), 0.014, c.lightened(0.05), "parlak")
		o.kutu(_t(Vector3(s * 1.125, 0.385, 0.02)), Vector3(0.040, 0.77, 0.98), 0.008, c)
		o.kutu(_t(Vector3(s * 1.150, 0.40, 0.02)), Vector3(0.016, 0.48, 0.72), 0.008, c.lightened(0.07))
		o.kutu(_t(Vector3(s * 1.118, 0.385, 0.556)), Vector3(0.075, 0.70, 0.026), 0.009, c.lightened(0.05))
		o.kutu(_t(Vector3(s * 0.845, 0.40, 0.556)), Vector3(0.40, 0.46, 0.022), 0.012, c.lightened(0.08))
		o.kutu(_t(Vector3(s * 0.845, 0.40, 0.566)), Vector3(0.31, 0.37, 0.014), 0.008, c.lightened(0.02))
	o.kutu(_t(Vector3(0, 0.05, 0.545)), Vector3(2.36, 0.10, 0.060), 0.014, c.darkened(0.35))
	o.kur(dr)


## Selfie çubuğu: iç içe geçen krom borular, köpük sap, boş telefon kıskacı. a: yerdeki uç, c: duvara dayanan uç
static func selfie(b: Node3D, a: Vector3, c: Vector3) -> void:
	var o := Ofis.new()
	var ic := Color("1d1e22")
	o.boru(a, a.lerp(c, 0.22), 0.017, ic, "mat", 14)
	for q: Array in [[0.22, 0.44, 0.0110], [0.44, 0.64, 0.0092], [0.64, 0.82, 0.0076], [0.82, 0.95, 0.0060]]:
		o.boru(a.lerp(c, q[0]), a.lerp(c, q[1]), q[2], KROM, "metal", 12)
	var d := (c - a).normalized()
	var yan := d.cross(Vector3.UP).normalized()
	var on := yan.cross(d).normalized()
	var t := Transform3D(Basis(yan, d, on), a.lerp(c, 0.95))
	if t.basis.determinant() < 0.0:
		t.basis = Basis(-yan, d, on)
	o.kutu(t * _t(Vector3(0, 0.012, 0)), Vector3(0.022, 0.030, 0.022), 0.006, ic)
	o.kutu(t * _t(Vector3(0, 0.050, 0.004)), Vector3(0.030, 0.076, 0.010), 0.004, ic)
	for y: float in [0.012, 0.092]:
		o.kutu(t * _t(Vector3(0, y, 0.016)), Vector3(0.036, 0.010, 0.030), 0.004, Color("c8323a"))
	o.torna(Transform3D(t.basis, a.lerp(c, 0.13)) * _one(Vector3(0, 0, 0.012)), [[0.008, 0.0], [0.007, 0.007], [0.0, 0.008]], Color("c8323a"), 12, "parlak")
	o.kur(b)


## Lastik damga ve ıstampa
static func damga(b: Node3D, p: Vector3) -> void:
	var o := Ofis.new()
	o.kutu(_t(p + Vector3(0.0, 0.010, 0.10), 8.0), Vector3(0.09, 0.020, 0.13), 0.006, Color("2a2c30"), "parlak")
	o.kutu(_t(p + Vector3(0.0, 0.019, 0.10), 8.0), Vector3(0.072, 0.006, 0.112), 0.002, Color("3a2a5a"))
	o.kutu(_t(p + Vector3(0, 0.010, -0.03), -14.0), Vector3(0.060, 0.020, 0.032), 0.004, Color("5a3a22"))
	o.torna(_t(p + Vector3(0, 0.018, -0.03)), [[0.012, 0.0], [0.009, 0.012], [0.011, 0.030], [0.019, 0.050], [0.018, 0.066], [0.0, 0.076]], Color("3a2015"), 16, "parlak")
	o.kur(b)


const BRONZ := Color("9a6a32")

## Elde tutulan iri bronz damga: kök sapın ortasında, yazılı yüz +z (yazısını Bureau koyar)
static func bronz_damga(b: Node3D) -> void:
	var o := Ofis.new()
	_bronz(o, Transform3D.IDENTITY)
	o.kur(b)


static func _bronz(o: Ofis, t: Transform3D) -> void:
	o.torna(t, [[0.0, -0.052], [0.024, -0.052], [0.021, -0.046], [0.013, -0.036], [0.0115, -0.010], [0.0125, 0.015], [0.019, 0.032], [0.020, 0.044], [0.012, 0.055], [0.0, 0.058]], BRONZ, 24, "metal")
	o.kutu(t * _t(Vector3(0, -0.078, 0)), Vector3(0.150, 0.054, 0.062), 0.007, BRONZ, "metal")
	for s: float in [-1.0, 1.0]:
		o.kutu(t * _t(Vector3(0, -0.078, s * 0.0315)), Vector3(0.136, 0.040, 0.005), 0.002, Color("3a2412"), "parlak")
	o.kutu(t * _t(Vector3(0, -0.109, 0)), Vector3(0.144, 0.010, 0.056), 0.003, Color("3a2036"))


## Buluntu etiketlerinin masadaki yeri (x, z); sıra: RED damgası, delgeç, zımba, mesai kartı, klavye, çay bardağı, kupa
const BULUNTU := [Vector2(-0.51, 0.245), Vector2(-0.17, 0.245), Vector2(0.17, 0.245), Vector2(0.51, 0.245), Vector2(-0.34, -0.035), Vector2(0.17, -0.035), Vector2(0.51, -0.035)]

## Arkeoloğun katlanır masası: makas ayak, bez örtü, kazı ızgarası gibi gerilmiş ip, içinde numaralı büro buluntuları. p: zemin; önü +z
static func buluntu_masasi(b: Node3D, p: Vector3) -> void:
	var o := Ofis.new()
	o.agac = true
	var t := _t(p)
	var tahta := Color("8a6238")
	o.golge(p, 0.0, 1.40, 0.42, 0.42, 0.24)
	for k in 4:
		o.kutu(t * _t(Vector3(0, 0.744, -0.225 + k * 0.15)), Vector3(1.60, 0.026, 0.145), 0.005, tahta.darkened(0.05 * (k % 2)), "parlak")
	for s: float in [-0.64, 0.64]:
		for e: float in [-1.0, 1.0]:      # makas ayak: iki lata ortada pimli
			var boy := Vector3(0, 0.728, e * 0.46)
			var orta := Vector3(s + e * 0.012, 0.366, 0.0)
			o.kutu(t * Transform3D(Basis(Vector3.RIGHT, atan2(boy.z, boy.y)), orta), Vector3(0.022, boy.length(), 0.042), 0.005, tahta.darkened(0.12), "parlak")
		o.kutu(t * _t(Vector3(s, 0.722, 0)), Vector3(0.05, 0.022, 0.54), 0.005, tahta.darkened(0.18), "parlak")
		o.torna(t * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s + 0.028, 0.366, 0)), [[0.0, 0.0], [0.010, 0.0], [0.010, 0.056], [0.0, 0.056]], PIRINC, 12, "metal")
	o.boru(t * Vector3(-0.64, 0.16, 0.13), t * Vector3(0.64, 0.16, 0.13), 0.011, tahta.darkened(0.15), "parlak", 10)
	o.kutu(t * _t(Vector3(0, 0.7585, 0)), Vector3(1.50, 0.004, 0.56), 0.0015, Color("c9b98f"))
	# ip ızgara ve kazıkları
	var ip := Color("efe9d8")
	var y := 0.7665
	for x: float in [-0.70, -0.34, 0.0, 0.34, 0.70]:
		if absf(x) > 0.5 or x >= 0.0:
			o.boru(t * Vector3(x, y, -0.255), t * Vector3(x, y, 0.262), 0.0013, ip, "mat", 5)
		else:      # klavyenin altından geçmez
			o.boru(t * Vector3(x, y, 0.0), t * Vector3(x, y, 0.262), 0.0013, ip, "mat", 5)
		for z: float in [-0.255, 0.262]:
			o.torna(t * _t(Vector3(x, 0.760, z)), [[0.0, 0.0], [0.0045, 0.0], [0.004, 0.018], [0.006, 0.020], [0.0, 0.024]], tahta.lightened(0.2), 8)
	for z: float in [-0.255, 0.0, 0.262]:
		o.boru(t * Vector3(-0.70, y, z), t * Vector3(0.70, y, z), 0.0013, ip, "mat", 5)
	for q: Vector2 in BULUNTU:
		o.kutu(t * _t(Vector3(q.x, 0.7625, q.y), 0.0), Vector3(0.064, 0.003, 0.026), 0.001, Color("f3ecd8"))
	var u := 0.7605
	# RED damgası ıstampasının üstünde
	o.kutu(t * _t(Vector3(-0.51, u + 0.006, 0.120)), Vector3(0.190, 0.012, 0.105), 0.005, Color("2a2c30"), "parlak")
	o.kutu(t * _t(Vector3(-0.51, u + 0.0125, 0.120)), Vector3(0.172, 0.004, 0.088), 0.0015, Color("5a1622"))
	_bronz(o, t * _t(Vector3(-0.51, u + 0.1275, 0.120)))
	# delgeç: taban, iki zımba yuvası, geriye menteşeli kol
	var d := t * _t(Vector3(-0.17, u, 0.120), 12.0)
	o.kutu(d * _t(Vector3(0, 0.007, 0)), Vector3(0.118, 0.014, 0.100), 0.004, Color("23262b"), "parlak")
	for s: float in [-0.040, 0.040]:
		o.torna(d * _t(Vector3(s, 0.012, 0.022)), [[0.0, 0.0], [0.011, 0.0], [0.011, 0.020], [0.005, 0.021], [0.005, 0.034], [0.0, 0.034]], KROM, 14, "metal")
		o.kutu(d * _t(Vector3(s * 1.28, 0.026, -0.030)), Vector3(0.006, 0.038, 0.036), 0.002, Color("4a4e55"), "parlak")
	o.kutu(d * _t(Vector3(0, 0.053, 0.004), 0.0, Vector3(-12, 0, 0)), Vector3(0.104, 0.010, 0.106), 0.004, Color("8a2420"), "parlak")
	# zımba: taban, örs, geniş çene
	var z2 := t * _t(Vector3(0.17, u, 0.120), 62.0)
	o.kutu(z2 * _t(Vector3(0, 0.006, 0)), Vector3(0.044, 0.012, 0.170), 0.004, Color("23262b"), "parlak")
	o.kutu(z2 * _t(Vector3(0, 0.0135, 0.066)), Vector3(0.024, 0.004, 0.020), 0.0015, KROM, "metal")
	o.kutu(z2 * _t(Vector3(0, 0.037, 0.0), 0.0, Vector3(-8, 0, 0)), Vector3(0.030, 0.016, 0.160), 0.004, KROM, "metal")
	o.kutu(z2 * _t(Vector3(0, 0.052, 0.002), 0.0, Vector3(-8, 0, 0)), Vector3(0.038, 0.018, 0.164), 0.007, Color("2f5a4a"), "parlak")
	o.torna(z2 * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.021, 0.026, -0.072)), [[0.0, 0.0], [0.013, 0.0], [0.013, 0.042], [0.0, 0.042]], Color("4a4e55"), 14, "parlak")
	# mesai kartı: giriş saati basılı, çıkış hanesi boş
	var mk := t * _t(Vector3(0.51, u, 0.115), -14.0)
	o.kutu(mk * _t(Vector3(0, 0.0012, 0)), Vector3(0.096, 0.0024, 0.196), 0.001, Color("efe2b4"))
	o.kutu(mk * _t(Vector3(0, 0.0024, -0.080)), Vector3(0.086, 0.001, 0.018), 0.0003, Color("8a2420"))
	for k in 6:
		var kz := -0.056 + k * 0.026
		o.kutu(mk * _t(Vector3(0, 0.0024, kz)), Vector3(0.086, 0.0008, 0.0010), 0.0003, Color("7a6a48"))
		o.kutu(mk * _t(Vector3(-0.022, 0.0025, kz + 0.012)), Vector3(0.030, 0.0008, 0.0055), 0.0003, Color("3a3f6a"))
	o.kutu(mk * _t(Vector3(0.002, 0.0024, 0.012)), Vector3(0.0010, 0.0008, 0.150), 0.0003, Color("7a6a48"))
	# arka sıra: tozlu klavye, ince belli, kupa
	o.klavye(t * Vector3(-0.38, u, -0.135), 0.0)
	o.cay(t * Vector3(0.17, u, -0.130), 20.0)
	o.kupa(t * Vector3(0.50, u, -0.130), 25.0, Color("dfe3e4"))
	o.kur(b)


## Kâğıt sıkışmış fotokopi makinesi: kapağı aralık, camından ışık sızar, ağzında buruşuk yaprak, yanık uyarı lambası. Önü yaw yönü
static func fotokopi(b: Node3D, p: Vector3, yaw: float) -> void:
	var o := Ofis.new()
	o.yazici(p, yaw)
	var t := _t(p, yaw)
	for k in 5:      # ağızda körüklenmiş yaprak
		var e := 26.0 if k % 2 == 0 else -34.0
		o.kutu(t * _t(Vector3(-0.06 + 0.004 * k, 0.895 + 0.010 * (k % 2), 0.262 + k * 0.024), 3.0 * sin(k * 2.0), Vector3(e, 0, 2.0 * cos(k * 1.7))), Vector3(0.205, 0.0024, 0.031), 0.001, Color("f3efe4"))
	o.kur(b)
	var st := _bas()
	var isik := func(m: Vector3, w: float, h: float, renk: Color) -> void:
		for e: Array in [[-1, 1], [1, 1], [1, -1], [-1, 1], [1, -1], [-1, -1]]:
			st.set_color(renk)
			st.add_vertex(t * (m + Vector3(e[0] * w, e[1] * h, 0.0)))
	isik.call(Vector3(0, 1.0315, 0.2505), 0.265, 0.0022, Color("c8ffd8"))      # kapağın altından sızan ışık
	isik.call(Vector3(-0.24, 0.985, 0.2512), 0.010, 0.010, Color("ff3a20"))      # KÂĞIT SIKIŞTI
	_bitir(b, st, "FotokopiIsik", isik_mal())


## On iki buçukta kalmış duvar saati (yüzü +z)
static func durmus_saat(b: Node3D, p: Vector3) -> void:
	var o := Ofis.new()
	o.saat(p, 0.0, 0.24, 12, 30)
	o.kur(b)


## Açık defterin iki sayfasına el yazısı satırlar ve düşen elma şeması (yerelde yüz +z)
static func el_yazisi(b: Node3D) -> void:
	var o := Ofis.new()
	var m := Color("3a3030")
	for s: float in [-1.0, 1.0]:
		for k in 6:
			var y := 0.062 - k * 0.018
			var x0 := (-0.112 if s < 0.0 else 0.022)
			if s < 0.0 and k > 2:
				break
			for j in 5:      # kelimeler
				var w := 0.011 + 0.006 * absf(sin(k * 3.1 + j * 1.7))
				o.kutu(_t(Vector3(x0 + w * 0.5, y + 0.0008 * sin(j * 2.3 + k), 0.0066), 0.0, Vector3(0, 0, 1.5 * sin(j + k * 2.0))), Vector3(w, 0.0022, 0.0006), 0.0002, m)
				x0 += w + 0.005
	o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.068, -0.010, 0.0062)), [[0.0085, 0.0], [0.0100, 0.0006], [0.0085, 0.0008]], m, 20)
	o.boru(Vector3(-0.068, -0.022, 0.0066), Vector3(-0.068, -0.060, 0.0066), 0.0006, m, "mat", 5)
	for s: float in [-1.0, 1.0]:
		o.boru(Vector3(-0.068, -0.060, 0.0066), Vector3(-0.068 + s * 0.006, -0.052, 0.0066), 0.0006, m, "mat", 5)
	o.boru(Vector3(-0.100, -0.066, 0.0066), Vector3(-0.034, -0.066, 0.0066), 0.0006, m, "mat", 5)
	o.kur(b)


## Saksı bitkisi
static func bitki(b: Node3D, p: Vector3, boy: float, tohum: int) -> void:
	var o := Ofis.new()
	o.golge(p, 0.0, 0.30, 0.30, 0.5, 0.14)
	o.bitki(p, boy, tohum)
	o.kur(b)


## Çıtalı ahşap bekleme bankı: döküm ayaklar, yuvarlatılmış çıtalar. p: oturak ortasının yerdeki izi, yaw: baktığı yön (+z)
static func bank(b: Node3D, p: Vector3, yaw: float, boy: float) -> void:
	var o := Ofis.new()
	o.agac = true
	var t := _t(p, yaw)
	var c := Color("7d5432")
	var d := Color("26282b")
	o.golge(p, yaw, boy, 0.46, 0.55, 0.16)
	for i in 5:
		o.kutu(t * _t(Vector3(0, 0.432, 0.215 - i * 0.100), 0.0, Vector3(-4.0 + 2.0 * i, 0, 0)), Vector3(boy, 0.026, 0.084), 0.010, c.darkened(0.07 * (i % 2)), "parlak")
	for i in 3:
		o.kutu(t * _t(Vector3(0, 0.575 + i * 0.125, -0.262 - i * 0.022), 0.0, Vector3(-10, 0, 0)), Vector3(boy, 0.096, 0.024), 0.010, c.darkened(0.07 * ((i + 1) % 2)), "parlak")
	var n := 3 if boy > 2.0 else 2
	for k in n:
		var x := lerpf(-boy * 0.5 + 0.16, boy * 0.5 - 0.16, float(k) / (n - 1))
		o.kutu(t * _t(Vector3(x, 0.405, 0.01)), Vector3(0.040, 0.026, 0.49), 0.008, d)
		o.boru(t * Vector3(x, 0.40, 0.19), t * Vector3(x, 0.015, 0.235), 0.017, d, "mat", 10)
		o.boru(t * Vector3(x, 0.40, -0.20), t * Vector3(x, 0.015, -0.265), 0.017, d, "mat", 10)
		o.boru(t * Vector3(x, 0.40, -0.215), t * Vector3(x, 0.87, -0.322), 0.015, d, "mat", 10)
		o.boru(t * Vector3(x, 0.17, 0.215), t * Vector3(x, 0.17, -0.24), 0.010, d, "mat", 8)
		for z: float in [0.235, -0.265]:
			o.torna(t * _t(Vector3(x, 0, z)), [[0.0, 0.0], [0.030, 0.0], [0.028, 0.012], [0.016, 0.022]], d, 12)
		for i in 5:
			o.torna(t * _t(Vector3(x, 0.4455, 0.215 - i * 0.100)), [[0.007, 0.0], [0.005, 0.0025], [0.0, 0.003]], KROM, 8, "metal")
	o.kur(b)


## Duvar numaratörü: siyah emaye gövde, krom çerçeve, geriye gömük cam (yazısını bölüm koyar)
static func numarator(b: Node3D, p: Vector3, yaw: float, en: float, boy: float) -> void:
	var o := Ofis.new()
	var t := _t(p, yaw)
	o.golge_x(t * _one(Vector3(0, -0.03, 0.003)), en, boy, 0.5, 0.08)
	o.kutu(t * _t(Vector3(0, 0, 0.055)), Vector3(en, boy, 0.11), 0.028, Color("202227"), "parlak")
	o.kutu(t * _t(Vector3(0, 0, 0.108)), Vector3(en - 0.07, boy - 0.07, 0.014), 0.006, KROM.darkened(0.2), "metal")
	o.kutu(t * _t(Vector3(0, 0, 0.112)), Vector3(en - 0.10, boy - 0.10, 0.014), 0.004, Color("0b0c0e"), "parlak")
	for s: float in [-1.0, 1.0]:
		o.torna(t * _one(Vector3(s * (en * 0.5 - 0.018), 0, 0.106)), [[0.008, 0.0], [0.0, 0.004]], KROM, 10, "metal")
	o.boru(t * Vector3(en * 0.5 - 0.10, boy * 0.5 - 0.01, 0.03), t * Vector3(en * 0.5 - 0.10, boy * 0.5 + 0.40, 0.012), 0.007, Color("18181a"), "mat", 7)
	o.kur(b)


# ---------------------------------------------------------------- garaj (Bölüm 5)

static var _kilim_m: StandardMaterial3D

## Dokuma kilim, uçları saçaklı, hafif dalgalı. Yerelde y 0 = zemin
static func kilim(b: Node3D, en: float, boy: float) -> void:
	if _kilim_m == null:
		_kilim_m = _doku("res://assets/art/desen/kilim_garaj.webp")
		_kilim_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_kilim_m.alpha_scissor_threshold = 0.45
		_kilim_m.roughness = 1.0
	var o := Ofis.new()
	o.golge(Vector3.ZERO, 0.0, en - 0.06, boy, 0.42, 0.05)
	o.kur(b)
	var st := _bas()
	var N := 26
	var M := 18
	var yer := func(u: float, v: float) -> Vector3:
		var kenar := smoothstep(0.0, 0.10, minf(minf(u, 1.0 - u), minf(v, 1.0 - v)))
		return Vector3((u - 0.5) * en, 0.012 + 0.006 * kenar * (1.0 + sin(u * 9.0 + v * 4.0)) + 0.016 * exp(-pow((u - 0.72 + 0.2 * v) / 0.035, 2.0)) * kenar, (v - 0.5) * boy)
	for j in M:
		for i in N:
			for e: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var u := float(i + int(e[0])) / N
				var v := float(j + int(e[1])) / M
				st.set_smooth_group(0)
				st.set_uv(Vector2(u, v))
				st.add_vertex(yer.call(u, v))
	st.generate_normals()
	_bitir(b, st, "Kilim", _kilim_m)


## Bodrum kapağı: demir çemberli kalaslar, menteşeler, halka kulp. 1,1 x 0,9 m, yerelde y 0 = zemin
## kanat verilirse tahtalar, menteşe kolları ve halka ayrı düğüme yazılır; düğüm menteşe çizgisine (x -0,505) oturur, z ekseninde açılır
static func bodrum_kapagi(b: Node3D, kanat: Node3D = null) -> void:
	var o := Ofis.new()
	o.agac = true
	var kn := o
	if kanat != null:
		kn = Ofis.new()
		kn.agac = true
	var c := Color("5a4230")
	o.kutu(_t(Vector3(0, 0.006, 0)), Vector3(1.10, 0.012, 0.92), 0.004, Color("131214"))
	for i in 6:
		kn.kutu(_t(Vector3(-0.417 + i * 0.167, 0.012, 0)), Vector3(0.159, 0.018, 0.80), 0.005, c.darkened(0.10 * ((i * 2) % 3)))
	for s: float in [-1.0, 1.0]:
		o.kutu(_t(Vector3(0, 0.011, s * 0.435)), Vector3(1.10, 0.020, 0.045), 0.006, c.darkened(0.35))
		o.kutu(_t(Vector3(s * 0.527, 0.011, 0)), Vector3(0.045, 0.020, 0.83), 0.006, c.darkened(0.35))
		kn.kutu(_t(Vector3(-0.06, 0.023, s * 0.27)), Vector3(0.84, 0.006, 0.055), 0.002, Color("33363a"), "parlak")
		o.boru(Vector3(-0.505, 0.024, s * 0.27 - 0.04), Vector3(-0.505, 0.024, s * 0.27 + 0.04), 0.011, Color("33363a"), "parlak", 10)
		for k in 6:
			kn.torna(_t(Vector3(-0.42 + k * 0.145, 0.026, s * 0.27)), [[0.010, 0.0], [0.007, 0.004], [0.0, 0.005]], Color("4a4e54"), 10, "parlak")
	kn.torna(_t(Vector3(0.36, 0.021, 0)), [[0.058, 0.0], [0.058, 0.003], [0.0, 0.004]], Color("2a2c30"), 20, "parlak")
	var on := Vector3(0.36 + 0.044, 0.030, 0)
	for i in range(1, 19):
		var a := TAU * i / 18.0
		var q := Vector3(0.36 + cos(a) * 0.044, 0.030, sin(a) * 0.044)
		kn.boru(on, q, 0.0065, Color("8d949e"), "parlak", 8)
		on = q
	o.kur(b)
	if kanat != null:
		kanat.position = Vector3(-0.505, 0.012, 0)
		var ic := Node3D.new()
		ic.position = Vector3(0.505, -0.012, 0)
		kanat.add_child(ic)
		kn.kur(ic)


## El telsizi (Tolga'nınkinin eşi): lastik kılıflı gövde, hoparlör yarıkları, ayar düğmesi, teleskopik anten. Yüzü +z, tabanı y 0
static func telsiz(b: Node3D) -> void:
	var o := Ofis.new()
	var g := Color("3d444c")
	o.golge(Vector3.ZERO, 0.0, 0.10, 0.05, 0.5, 0.03)
	o.kutu(_t(Vector3(0, 0.095, 0)), Vector3(0.105, 0.19, 0.050), 0.014, g)
	o.kutu(_t(Vector3(0, 0.097, 0.004)), Vector3(0.090, 0.172, 0.050), 0.010, Color("7d8794"), "parlak")
	o.kutu(_t(Vector3(0, 0.150, 0.0285)), Vector3(0.062, 0.036, 0.004), 0.002, Color("1a1d22"), "parlak")
	for k in 6:
		o.kutu(_t(Vector3(0, 0.108 - k * 0.011, 0.0290)), Vector3(0.056, 0.0045, 0.002), 0.0008, Color("23272d"))
	for k in 3:
		o.torna(_one(Vector3(-0.024 + k * 0.024, 0.032, 0.0285)), [[0.007, 0.0], [0.006, 0.004], [0.0, 0.005]], [Color("c8323a"), Color("2b2f3a"), Color("2b2f3a")][k], 12, "parlak")
	o.kutu(_t(Vector3(-0.054, 0.115, 0)), Vector3(0.008, 0.050, 0.022), 0.003, Color("23272d"))
	o.torna(_t(Vector3(-0.022, 0.190, 0)), [[0.0, 0.0], [0.013, 0.0], [0.012, 0.014], [0.0, 0.016]], Color("23272d"), 14)
	o.torna(_t(Vector3(0.032, 0.186, 0)), [[0.0, 0.0], [0.011, 0.0], [0.009, 0.022], [0.006, 0.026]], Color("23272d"), 14)
	for q: Array in [[0.20, 0.27, 0.0042], [0.27, 0.34, 0.0032], [0.34, 0.40, 0.0023]]:
		o.boru(Vector3(0.032, q[0], 0), Vector3(0.032, q[1], 0), q[2], KROM, "metal", 8)
	o.torna(_t(Vector3(0.032, 0.40, 0)), [[0.0, 0.0], [0.005, 0.003], [0.0, 0.008]], KROM, 10, "metal")
	o.kur(b)
	var st := _bas()
	for e: Array in [[0, 1], [1, 1], [1, 0], [0, 1], [1, 0], [0, 0]]:
		st.set_color(Color("6ff2c8"))
		st.add_vertex(Vector3(-0.026 + 0.052 * e[0], 0.137 + 0.026 * e[1], 0.0312))
	_bitir(b, st, "TelsizEkran", isik_mal())


## Yuvarlak teneke kurabiye kutusu (içinde dikiş malzemesi çıkar)
static func kurabiye(b: Node3D, p: Vector3) -> void:
	var o := Ofis.new()
	var m := Color("2f5fa8")
	o.golge(p, 0.0, 0.18, 0.18, 0.5, 0.05)
	o.torna(_t(p), [[0.0, 0.0], [0.116, 0.0], [0.119, 0.004], [0.119, 0.072], [0.124, 0.074], [0.124, 0.098], [0.119, 0.104], [0.100, 0.106], [0.096, 0.103], [0.0, 0.103]], m, 34, "parlak")
	for q: Array in [[0.1196, 0.012, 0.020], [0.1246, 0.082, 0.090]]:
		o.torna(_t(p), [[q[0], q[1]], [q[0] + 0.0006, (q[1] + q[2]) * 0.5], [q[0], q[2]]], Color("d8b45a"), 34, "parlak")
	o.torna(_t(p), [[0.074, 0.1034], [0.0, 0.1038]], Color("e8dcc0"), 30, "parlak")
	for k in 8:      # kapakta kurabiye resmi: halka halka
		var a := TAU * k / 8.0
		o.torna(_t(p + Vector3(cos(a) * 0.046, 0.1036, sin(a) * 0.046)), [[0.015, 0.0], [0.013, 0.0014], [0.0, 0.002]], Color("b8803c").darkened(0.12 * (k % 2)), 14)
	o.torna(_t(p + Vector3(0, 0.1036, 0)), [[0.019, 0.0], [0.016, 0.0016], [0.0, 0.0024]], Color("a06a2e"), 16)
	o.kur(b)


## Ev terliği (tek): taban, kumaş saya, tüylü kenar. Burnu yerel +z
static func terlik(b: Node3D, p: Vector3, yaw: float) -> void:
	var o := Ofis.new()
	var t := _t(p, yaw)
	var c := Color("6b4a3a")
	o.golge(p, yaw, 0.09, 0.25, 0.5, 0.04)
	for k in 10:
		var f := k / 9.0
		var w := 0.076 + 0.024 * sin(PI * clampf((f - 0.3) / 0.7, 0.0, 1.0)) - 0.034 * smoothstep(0.86, 1.0, f) - 0.018 * (1.0 - smoothstep(0.0, 0.14, f))
		o.kutu(t * _t(Vector3(0, 0.010, lerpf(-0.120, 0.125, f))), Vector3(w, 0.020, 0.036), 0.008, Color("2e2622"))
		o.kutu(t * _t(Vector3(0, 0.021, lerpf(-0.116, 0.118, f))), Vector3(w - 0.010, 0.008, 0.034), 0.003, Color("a58a68"))
	for k in 6:      # saya: yay yay
		var z := lerpf(0.005, 0.118, k / 5.0)
		var r := 0.050 - 0.014 * smoothstep(0.6, 1.0, k / 5.0)
		var h := 0.052 - 0.026 * (k / 5.0)
		var on := t * Vector3(r, 0.018, z)
		for i in range(1, 11):
			var a := PI * i / 10.0
			var q := t * Vector3(cos(a) * r, 0.018 + sin(a) * h, z)
			o.boru(on, q, 0.0135 if k > 0 else 0.0155, c if k > 0 else Color("cdb48c"), "mat", 7)
			on = q
	o.kur(b)


# ---------------------------------------------------------------- bölümlerin tek tük eşyaları

## Büro'nun tarlaya açılan saha kapısı: çelik kasa, perçinler, büronun asansöründeki pirinç kanatlar, ızgara eşik, kafesli lamba
static func saha_kapisi(b: Node3D) -> void:
	var o := Ofis.new()
	var c := Color("5d666e")
	o.golge(Vector3.ZERO, 0.0, 1.5, 0.5, 0.55, 0.3)
	o.kutu(_t(Vector3(0, 0.03, 0)), Vector3(1.62, 0.06, 0.62), 0.016, Color("3c4146"), "parlak")
	for i in 11:
		o.kutu(_t(Vector3(-0.60 + i * 0.12, 0.062, 0)), Vector3(0.022, 0.010, 0.50), 0.003, KROM.darkened(0.25), "metal")
	for s: float in [-1.0, 1.0]:
		o.kutu(_t(Vector3(s * 0.65, 1.24, 0)), Vector3(0.19, 2.42, 0.26), 0.022, c, "parlak")
		o.kutu(_t(Vector3(s * 0.56, 1.24, 0)), Vector3(0.05, 2.36, 0.17), 0.010, c.darkened(0.35))
		for e: float in [-1.0, 1.0]:
			for k in 9:
				o.torna(_t(Vector3(s * 0.66, 0.24 + k * 0.26, e * 0.130), 0.0 if e > 0.0 else 180.0) * _one(Vector3.ZERO), [[0.016, 0.0], [0.013, 0.007], [0.0, 0.010]], c.lightened(0.12), 12, "parlak")
	o.kutu(_t(Vector3(0, 2.50, 0)), Vector3(1.50, 0.24, 0.28), 0.024, c, "parlak")
	o.kutu(_t(Vector3(0, 2.36, 0)), Vector3(1.14, 0.05, 0.17), 0.010, c.darkened(0.35))
	for e: float in [-1.0, 1.0]:      # lentoda pirinç kadran: saat gibi, ibresi 1453'te
		var t := _t(Vector3(0, 2.50, e * 0.14), 0.0 if e > 0.0 else 180.0)
		o.kutu(t, Vector3(0.62, 0.15, 0.014), 0.006, PIRINC, "metal")
		o.kutu(t * _t(Vector3(0, 0, 0.004)), Vector3(0.58, 0.115, 0.012), 0.004, Color("16191b"), "parlak")
	o.torna(_t(Vector3(0, 2.62, 0)), [[0.0, 0.0], [0.060, 0.0], [0.056, 0.022], [0.040, 0.028]], Color("33383c"), 18, "parlak")
	o.torna(_t(Vector3(0, 2.645, 0)), [[0.036, 0.0], [0.040, 0.040], [0.030, 0.080], [0.0, 0.094]], Color("bfe0ff"), 18, "parlak")
	for k in 6:
		var a := TAU * k / 6.0
		o.boru(Vector3(cos(a) * 0.050, 2.64, sin(a) * 0.050), Vector3(cos(a) * 0.026, 2.745, sin(a) * 0.026), 0.0038, Color("33383c"), "parlak", 6)
	o.torna(_t(Vector3(0, 2.740, 0)), [[0.0, 0.0], [0.028, 0.0], [0.024, 0.008], [0.0, 0.010]], Color("33383c"), 14, "parlak")
	o.kur(b)
	for s: float in [-1.0, 1.0]:      # kanatlar: asansördekinin aynısı, kasaya göre dar
		var k := Node3D.new()
		k.position = Vector3(s * 0.268, 1.205, 0)
		k.rotation.y = PI * 0.5
		k.scale = Vector3(1.0, 2.28 / 2.6, 0.535 / 0.95)
		b.add_child(k)
		var g := Ofis.new()
		g.kutu(Transform3D.IDENTITY, Vector3(0.06, 2.6, 0.95), 0.006, Color("8f6c2c"), "parlak")
		g.kur(k)
		asansor_kanadi(k, -s)


## Üç ayaklı tahta tabure (oturak tepesi h)
static func tabure(b: Node3D, p: Vector3, h := 0.42) -> void:
	var o := Ofis.new()
	o.agac = true
	var c := Color("7a5030")
	o.golge(p, 0.0, 0.30, 0.30, 0.5, 0.12)
	o.torna(_t(p + Vector3(0, h - 0.038, 0)), [[0.0, 0.0], [0.172, 0.0], [0.184, 0.010], [0.186, 0.026], [0.176, 0.036], [0.120, 0.034], [0.0, 0.030]], c, 28, "parlak")
	for k in 4:
		var a := TAU * k / 4.0 + 0.5
		var u := Vector3(cos(a), 0, sin(a))
		o.boru(p + u * 0.120 + Vector3(0, h - 0.036, 0), p + u * 0.178, 0.0165, c.darkened(0.12), "mat", 10)
		var u2 := Vector3(cos(a + TAU / 4.0), 0, sin(a + TAU / 4.0))
		o.boru(p + u * 0.158 + Vector3(0, h * 0.34, 0), p + u2 * 0.158 + Vector3(0, h * 0.34, 0), 0.009, c.darkened(0.2), "mat", 8)
	o.kur(b)


## Üç ayaklı küçük sehpa, dantel örtü, ince belli çay(lar). bos: bardaklar boş
static func cay_sehpasi(b: Node3D, p: Vector3, iki := false) -> void:
	var o := Ofis.new()
	o.agac = true
	var c := Color("6b4428")
	o.golge(p, 0.0, 0.34, 0.34, 0.5, 0.12)
	o.torna(_t(p + Vector3(0, 0.540, 0)), [[0.0, 0.0], [0.190, 0.0], [0.202, 0.008], [0.204, 0.018], [0.194, 0.026], [0.0, 0.025]], c, 32, "parlak")
	o.torna(_t(p), [[0.020, 0.10], [0.030, 0.14], [0.022, 0.20], [0.034, 0.30], [0.024, 0.40], [0.030, 0.50], [0.060, 0.540]], c.darkened(0.12), 18, "parlak")
	for k in 3:
		var a := TAU * k / 3.0 + 0.3
		var u := Vector3(cos(a), 0, sin(a))
		o.boru(p + Vector3(0, 0.17, 0), p + u * 0.10 + Vector3(0, 0.085, 0), 0.016, c.darkened(0.18), "mat", 10)
		o.boru(p + u * 0.10 + Vector3(0, 0.085, 0), p + u * 0.175 + Vector3(0, 0.012, 0), 0.014, c.darkened(0.18), "mat", 10)
	var y := 0.5655
	o.torna(_t(p + Vector3(0, y, 0)), [[0.150, 0.0], [0.148, 0.0014], [0.0, 0.0016]], Color("f0eadb"), 32)
	for k in 20:      # dantel dişleri
		var a := TAU * k / 20.0
		o.torna(_t(p + Vector3(cos(a) * 0.150, y, sin(a) * 0.150)), [[0.016, 0.0], [0.014, 0.0013], [0.0, 0.0014]], Color("f0eadb"), 10)
	var ys: Array = [Vector3.ZERO] if not iki else [Vector3(-0.055, 0, -0.04), Vector3(0.060, 0, 0.045)]
	for q: Vector3 in ys:
		if iki:      # içilmiş: boş bardak, tabakta kaşık
			var t := _t(p + q + Vector3(0, y + 0.002, 0))
			o.torna(t, [[0.0, 0.0], [0.030, 0.0], [0.052, 0.008], [0.055, 0.012], [0.050, 0.011], [0.026, 0.005], [0.0, 0.004]], Color("f4f0e6"), 26, "parlak")
			o.torna(t, [[0.0, 0.006], [0.0205, 0.006], [0.0255, 0.024], [0.0185, 0.046], [0.025, 0.076], [0.0275, 0.090]], Color(0.92, 0.96, 1.0, 0.30), 18, "cam")
			o.torna(t, [[0.0, 0.007], [0.018, 0.0075], [0.020, 0.012], [0.0, 0.0122]], Color("7a2c12"), 16, "parlak")
			o.boru(t * Vector3(0.030, 0.013, -0.02), t * Vector3(0.042, 0.014, 0.045), 0.0022, KROM, "metal", 6)
		else:
			o.cay(p + q + Vector3(0, y + 0.002, 0), 30.0)
	o.kur(b)


## Karton dosya: sırtlı kapak, sekme, içinden taşan kâğıtlar (etiketini bölüm yazar). p: alt yüzün ortası
static func dosya(b: Node3D, p: Vector3, yaw: float, en := 0.36, boy := 0.26, renk := Color("cdb27a")) -> void:
	var o := Ofis.new()
	var t := _t(p, yaw)
	o.golge(p + Vector3(0, -0.005, 0), yaw, en, boy, 0.45, 0.03)
	o.kutu(t * _t(Vector3(0, 0.0015, 0)), Vector3(en, 0.003, boy), 0.001, renk.darkened(0.12))
	for k in 5:
		o.kutu(t * _t(Vector3(0.006 * (k % 3) - 0.004, 0.0045 + k * 0.0022, 0.004 * (k % 2)), 1.6 * ((k * 2) % 5) - 3.0), Vector3(en - 0.018, 0.0016, boy - 0.022), 0.0006, Color("f1ebd8").darkened(0.05 * (k % 2)))
	o.kutu(t * _t(Vector3(0, 0.0165, 0), 0.0, Vector3(0.9, 0, 0)), Vector3(en, 0.0032, boy), 0.0012, renk)
	o.kutu(t * _t(Vector3(en * 0.28, 0.0025, -boy * 0.5 - 0.010)), Vector3(0.090, 0.003, 0.026), 0.0012, renk.darkened(0.05))
	o.kutu(t * _t(Vector3(-en * 0.5 + 0.002, 0.009, 0)), Vector3(0.006, 0.016, boy), 0.002, renk.darkened(0.18))
	o.kutu(t * _t(Vector3(-en * 0.5 + 0.045, 0.0190, 0)), Vector3(0.010, 0.0014, boy + 0.002), 0.0005, Color("9a2a2a"))      # bağ şeridi
	o.kur(b)


## Tezgâh altından çekilmiş çekmece: açık kutu, içinde eski kâğıtlar ve sararmış zarf. p: ortası; yüzü +x
static func cekmece(b: Node3D, p: Vector3) -> void:
	var o := Ofis.new()
	o.agac = true
	var c := Color("7a5030")
	o.kutu(_t(p + Vector3(0, -0.060, 0)), Vector3(0.48, 0.012, 0.46), 0.003, c.darkened(0.3))
	for s: float in [-1.0, 1.0]:
		o.kutu(_t(p + Vector3(0, 0, s * 0.236)), Vector3(0.48, 0.13, 0.014), 0.004, c.darkened(0.1))
	o.kutu(_t(p + Vector3(-0.236, 0, 0)), Vector3(0.014, 0.13, 0.46), 0.004, c.darkened(0.15))
	o.kutu(_t(p + Vector3(0.250, 0, 0)), Vector3(0.024, 0.16, 0.52), 0.007, c, "parlak")
	o.torna(Transform3D(Basis(Vector3.BACK, -PI * 0.5), p + Vector3(0.262, 0, 0)), [[0.010, 0.0], [0.008, 0.010], [0.018, 0.018], [0.017, 0.028], [0.0, 0.032]], PIRINC, 18, "metal")
	for k in 7:
		o.kutu(_t(p + Vector3(0.01 * (k % 3) - 0.02, -0.050 + k * 0.0032, 0.012 * (k % 2)), 5.0 * ((k * 3) % 5) - 10.0), Vector3(0.29, 0.0022, 0.21), 0.0008, [Color("e6d8b0"), Color("efe6cc"), Color("dccb9c")][k % 3])
	var z := _t(p + Vector3(0.02, -0.024, 0.0), 82.0, Vector3(2, 0, 0))      # zarf: arka yüzü, üçgen kapak, kırmızı mühür
	o.kutu(z, Vector3(0.30, 0.007, 0.20), 0.002, Color("e2cd92"))
	for s: float in [-1.0, 1.0]:
		o.boru(z * Vector3(s * 0.146, 0.0042, -0.096), z * Vector3(0, 0.0046, 0.012), 0.0012, Color("a88a4c"), "mat", 5)
		o.boru(z * Vector3(s * 0.146, 0.0042, 0.096), z * Vector3(s * 0.02, 0.0044, 0.0), 0.0009, Color("b89a5c"), "mat", 5)
	o.torna(z * _t(Vector3(0, 0.003, 0.010)), [[0.017, 0.0], [0.015, 0.004], [0.010, 0.0035], [0.0, 0.004]], Color("a02420"), 14, "parlak")
	o.kur(b)


## Ağzı kıvrık çul çuval, içi tepeleme leblebi; dibine dökülmüş taneler. p: zemin
## Kumaşa basılacak damga: yazı bir kez küçük tuvale çizilir, çulun gölgelendiricisi ipliklerin üstüne soluk boya olarak basar
static func _damga(b: Node3D, yazi: String) -> Texture2D:
	if TranslationServer.get_locale().begins_with("en") and Props.LABEL_EN.has(yazi):
		yazi = Props.LABEL_EN[yazi]
	var sv := SubViewport.new()
	sv.name = "Damga"
	sv.size = Vector2i(768, 240)
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	var zem := ColorRect.new()
	zem.color = Color.BLACK
	zem.size = Vector2(768, 240)
	sv.add_child(zem)
	var l := Label.new()
	l.text = yazi
	l.size = Vector2(768, 240)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var fo: Font = Props.sign_font()
	var bo := 170
	while bo > 40 and fo.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, bo).x > 730.0:
		bo -= 6
	l.add_theme_font_override("font", fo)
	l.add_theme_font_size_override("font_size", bo)
	l.add_theme_color_override("font_color", Color.WHITE)
	sv.add_child(l)
	b.add_child(sv)
	return sv.get_texture()


static func leblebi_cuvali(b: Node3D, p: Vector3) -> void:
	var o := Ofis.new()
	o.golge(p, 0.0, 0.62, 0.62, 0.6, 0.26)
	o.kur(b)
	var m := ShaderMaterial.new()      # sık çul dokuma, dikiş, yama, kir (hasır dokusu iri ekose kumaş gibi duruyordu)
	m.shader = preload("res://scripts/level/cul.gdshader")
	m.set_shader_parameter("doku", Dressing.siva_doku())
	var st := _bas()
	const N := 96
	# kesit: dipte yayvan, belde şiş, boyunda büzgülü; ağız dışa katlanıp gövdeye değer. Yumuşak eğriden sık örneklenir (gövde köşeliydi)
	var kb := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.24, 0.0), Vector2(0.365, 0.012), Vector2(0.415, 0.060), Vector2(0.436, 0.150), Vector2(0.434, 0.260), Vector2(0.420, 0.370),
		Vector2(0.396, 0.480), Vector2(0.370, 0.580), Vector2(0.356, 0.660), Vector2(0.362, 0.722), Vector2(0.386, 0.748), Vector2(0.408, 0.736), Vector2(0.417, 0.700), Vector2(0.415, 0.655), Vector2(0.404, 0.632), Vector2(0.376, 0.640)])
	var pr := PackedVector2Array([Vector2.ZERO])
	for k in kb.size() - 1:
		var bol := 1 if k == 0 else 4
		for q in range(1, bol + 1):
			pr.append(kb[k].cubic_interpolate(kb[k + 1], kb[maxi(k - 1, 0)], kb[mini(k + 2, kb.size() - 1)], float(q) / bol))
	var kat0 := 1 + 4 * 9      # bu sıradan sonrası dışa katlanan ağız
	var gur := FastNoiseLite.new()
	gur.seed = 16
	gur.frequency = 1.0
	gur.fractal_octaves = 2
	var nk := func(j: int, i: int) -> Vector3:
		var a := TAU * (i % N) / N
		var r: float = pr[j].x
		var y: float = pr[j].y
		var f := smoothstep(0.02, 0.22, y) if j < kat0 else 1.0
		var c := cos(a)
		var d := sin(a)
		# iri yığılma, dikey kumaş kırışığı, boyna doğru sıklaşan büzgü
		var kv := 0.020 * gur.get_noise_3d(c * 1.3, y * 2.2, d * 1.3) + 0.0135 * gur.get_noise_3d(c * 5.0 + 9.0, y * 3.4 + c * 1.4, d * 5.0)
		kv += 0.0062 * sin(a * 21.0 + 3.0 * gur.get_noise_2d(c * 2.0, d * 2.0 + y * 2.0)) * smoothstep(0.38, 0.62, y)
		kv += 0.0050 * gur.get_noise_3d(c * 11.0, y * 15.0, d * 11.0 + 4.0)
		var sark := 0.0
		if j >= kat0:      # katlanan ağzın eteği düz çember değil
			sark = 0.030 * gur.get_noise_2d(c * 2.6 + 3.0, d * 2.6) * smoothstep(0.748, 0.640, y)
		var yy := y + sark + 0.016 * sin(a * 2.0 + 0.7) * smoothstep(0.45, 0.72, y) + 0.008 * gur.get_noise_2d(c * 3.0, d * 3.0 + 7.0) * smoothstep(0.5, 0.7, y)
		var rr := r + kv * f * minf(1.0, r * 4.0)
		return p + Vector3(c * rr * 1.03, yy, d * rr * 0.98)
	var yol := PackedFloat32Array([0.0])      # kesit boyunca uzunluk (doku metreyle döşenir)
	for j in range(1, pr.size()):
		yol.append(yol[j - 1] + pr[j].distance_to(pr[j - 1]))
	var yazi_y := 0.0
	for j in pr.size():
		if pr[j].y < 0.375 and j < kat0:
			yazi_y = yol[j]
	m.set_shader_parameter("yazi", _damga(b, "LEBLEBİ"))
	m.set_shader_parameter("yazi_y", yazi_y)
	var kose := PackedVector3Array()
	for j in pr.size():
		for i in N + 1:
			kose.append(nk.call(j, i))
	for j in pr.size():
		var y: float = pr[j].y
		for i in N + 1:
			var a := TAU * i / N
			st.set_uv(Vector2(a * 0.42, yol[j]))
			var ic_k := 0.62 if j < kat0 and y > 0.60 else 1.0      # katlanan ağzın altı gölgede
			var k := (0.95 + 0.05 * sin(a * 21.0) * smoothstep(0.38, 0.62, y)) * lerpf(0.70, 1.0, smoothstep(0.0, 0.12, y)) * lerpf(1.0, ic_k, smoothstep(0.58, 0.66, y))
			st.set_color(Color(k, k, k))
			st.set_smooth_group(0)
			st.add_vertex(kose[j * (N + 1) + i])
	for j in pr.size() - 1:
		for i in N:
			var e := j * (N + 1) + i
			for q: int in [e, e + N + 1, e + N + 2, e, e + N + 2, e + 1]:
				st.add_index(q)
	st.generate_normals()
	_bitir(b, st, "LeblebiCuval", m, true)
	# taneler: tek ağın çok kopyası
	var t := Ofis.new()
	t.torna(Transform3D.IDENTITY, [[0.0, -0.94], [0.40, -0.86], [0.76, -0.60], [0.97, -0.16], [0.97, 0.22], [0.80, 0.58], [0.50, 0.82], [0.22, 0.93], [0.10, 1.05], [0.0, 1.08]], Color.WHITE, 12)
	var ag: ArrayMesh = (t._al("mat") as SurfaceTool).commit()
	var gm := StandardMaterial3D.new()
	gm.vertex_color_use_as_albedo = true
	gm.vertex_color_is_srgb = true
	gm.roughness = 0.85
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	var xf: Array = []
	for k in 620:
		var r := 0.345 * sqrt((k + 0.5) / 620.0)
		var a := k * 2.39996
		xf.append(Vector3(cos(a) * r, 0.690 + 0.135 * (1.0 - pow(r / 0.345, 2.0)) + rng.randf_range(-0.006, 0.006), sin(a) * r))
	var yerde0 := xf.size()
	for q: Array in [[0.62, 0.50, 0.075, 34], [1.75, 0.53, 0.060, 24], [2.35, 0.66, 0.050, 15], [-0.35, 0.55, 0.055, 17], [1.15, 0.86, 0.060, 11]]:      # öbek öbek dökülmüş; öbeğin ortası iki kat
		for k in int(q[3]):
			var ro := float(q[2]) * sqrt(rng.randf()) * (1.0 + 0.9 * float(rng.randf() < 0.25))
			var ao := rng.randf() * TAU
			var kat := 0.019 if ro < float(q[2]) * 0.42 and rng.randf() < 0.5 else 0.0
			xf.append(Vector3(cos(q[0]) * float(q[1]) + cos(ao) * ro, 0.0095 + kat, sin(q[0]) * float(q[1]) + sin(ao) * ro))
	for k in 26:      # tek tük yuvarlananlar
		var r := 0.50 + 0.80 * pow(rng.randf(), 1.6)
		var a := rng.randf_range(-0.9, 2.9)
		xf.append(Vector3(cos(a) * r, 0.0095, sin(a) * r))
	# yerdekilerin temas gölgesi: tek çok kopyalı yumuşak leke
	var gst := _bas()
	for i in 12:
		for w: Array in [[0.0, 0.0, 0.62], [1.0, float(i), 0.0], [1.0, float(i + 1), 0.0]]:
			gst.set_color(Color(0, 0, 0, w[2]))
			gst.set_normal(Vector3.UP)
			gst.add_vertex(Vector3(cos(TAU * float(w[1]) / 12.0), 0, sin(TAU * float(w[1]) / 12.0)) * float(w[0]))
	var gmm := MultiMesh.new()
	gmm.transform_format = MultiMesh.TRANSFORM_3D
	gmm.mesh = gst.commit()
	gmm.instance_count = xf.size() - yerde0
	for k in xf.size() - yerde0:
		var q: Vector3 = xf[yerde0 + k]
		gmm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(0.021, 1, 0.017)), p + Vector3(q.x - 0.004, 0.0035, q.z - 0.004)))
	var gmi := MultiMeshInstance3D.new()
	gmi.name = "LeblebiGolge"
	gmi.multimesh = gmm
	gmi.material_override = Ofis.malzeme("golge")
	gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(gmi)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = ag
	mm.instance_count = xf.size()
	for k in xf.size():
		var bs := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3.ONE * rng.randf_range(0.0088, 0.0118))
		mm.set_instance_transform(k, Transform3D(bs, p + (xf[k] as Vector3)))
		mm.set_instance_color(k, Color("cf9f55").lerp(Color("a8702f"), rng.randf() * 0.85))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Leblebiler"
	mi.multimesh = mm
	mi.material_override = gm
	b.add_child(mi)
	var ic := Ofis.new()      # tanelerin altındaki dolgu
	ic.torna(_t(p), [[0.350, 0.655], [0.330, 0.690], [0.230, 0.752], [0.110, 0.800], [0.0, 0.814]], Color("a97c40"), 28)
	ic.kur(b)


## Galata ahidnamesi: masada açılmış parşömen; iki ucu rulo, kenarı dalgalı, ipli balmumu mühür. Yerelde yazı yüzü +Y
static func ahidname(b: Node3D, en := 0.60, boy := 0.84) -> void:
	var m := _doku("res://assets/art/desen/ahidname.webp")
	var st := _bas()
	var N := 12
	var M := 30
	var yer := func(u: float, v: float) -> Vector3:
		var z := (v - 0.5) * boy
		var y := 0.0035 + 0.0045 * (1.0 + sin(v * 13.0 + u * 3.0)) * smoothstep(0.0, 0.2, v) * smoothstep(0.0, 0.2, 1.0 - v) + 0.010 * pow(absf(u - 0.5) * 2.0, 5.0)
		return Vector3((u - 0.5) * en, y, z)
	for j in M:
		for i in N:
			for e: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var u := float(i + int(e[0])) / N
				var v := float(j + int(e[1])) / M
				st.set_smooth_group(0)
				st.set_uv(Vector2(u, v))
				st.add_vertex(yer.call(u, v))
	st.generate_normals()
	_bitir(b, st, "Ahidname", m)
	var o := Ofis.new()
	for s: float in [-1.0, 1.0]:      # kıvrılan uçlar: sarmal
		var c := Vector3(0, 0.031, s * (boy * 0.5 - 0.004))
		var g: Array = []
		for i in 23:
			var a := -PI * 0.5 + i * 0.40
			var r := 0.030 - 0.0009 * i
			g.append(c + Vector3(0, sin(a) * r, s * cos(a) * r))
		var sk := o._al("mat")
		for i in 22:
			var n: Vector3 = ((g[i] as Vector3) - c).normalized()
			var n2: Vector3 = ((g[i + 1] as Vector3) - c).normalized()
			var x := Vector3(en * 0.5 + 0.004, 0, 0)
			var rk := Color("e3cf9c").darkened(0.10 * absf(sin(i * 0.7)))
			o._ucgen(sk, [g[i] - x, g[i] + x, g[i + 1] + x], [n, n, n2], rk)
			o._ucgen(sk, [g[i] - x, g[i + 1] + x, g[i + 1] - x], [n, n2, n2], rk)
			o._ucgen(sk, [g[i] - x, g[i] + x, g[i + 1] + x], [-n, -n, -n2], rk.darkened(0.2))
			o._ucgen(sk, [g[i] - x, g[i + 1] + x, g[i + 1] - x], [-n, -n2, -n2], rk.darkened(0.2))
	var q := Vector3(en * 0.5 - 0.12, 0.0085, boy * 0.5 - 0.10)      # mühür: taşmış balmumu, basılı halka, kaytan
	for k in 9:
		var a := TAU * k / 9.0
		o.torna(_t(q + Vector3(cos(a) * 0.028, 0, sin(a) * 0.028)), [[0.014 + 0.004 * (k % 3), 0.0], [0.011 + 0.003 * (k % 3), 0.006], [0.0, 0.008]], Color("a3231c"), 12, "parlak")
	o.torna(_t(q), [[0.036, 0.0], [0.035, 0.009], [0.030, 0.011], [0.027, 0.0075], [0.012, 0.0075], [0.008, 0.010], [0.0, 0.011]], Color("b02a20"), 26, "parlak")
	for e: float in [-1.0, 1.0]:
		o.boru(q + Vector3(0, 0.003, 0.02), q + Vector3(e * 0.03, -0.001, 0.125), 0.0035, Color("8a2228") if e < 0.0 else Color("c9a24a"), "mat", 6)
	o.kur(b)


## Duvardaki beyaz pano: alüminyum çerçeve, kalem oluğu, kalemler (yazısını bölüm koyar). Yerelde yüzü +z, ortası merkez
static func beyaz_pano(b: Node3D, en: float, boy: float) -> void:
	var o := Ofis.new()
	o.golge_x(_one(Vector3(0, -0.03, -0.028)), en, boy, 0.4, 0.08)
	o.kutu(_t(Vector3.ZERO), Vector3(en, boy, 0.050), 0.004, Color("f1f1ec"), "parlak")
	for s: float in [-1.0, 1.0]:
		o.kutu(_t(Vector3(s * (en * 0.5), 0, 0.004)), Vector3(0.036, boy + 0.036, 0.066), 0.010, KROM, "metal")
		o.kutu(_t(Vector3(0, s * (boy * 0.5), 0.0045)), Vector3(en + 0.036, 0.036, 0.066), 0.010, KROM, "metal")
	o.kutu(_t(Vector3(0, -boy * 0.5 - 0.012, 0.062)), Vector3(en * 0.55, 0.014, 0.070), 0.005, KROM.darkened(0.1), "metal")
	for k in 3:
		o.boru(Vector3(-0.22 + k * 0.16, -boy * 0.5 + 0.005, 0.066), Vector3(-0.10 + k * 0.16, -boy * 0.5 + 0.005, 0.074), 0.009, [Color("202226"), Color("b8262a"), Color("2450a0")][k], "parlak", 12)
	o.kutu(_t(Vector3(0.36, -boy * 0.5 + 0.014, 0.066)), Vector3(0.12, 0.034, 0.045), 0.008, Color("3a4a5a"))
	o.kur(b)


## Fötr şapka: oval, kenarı kalkık siper, kurdele, ortası çökük ve önü çimdikli tepe. Yerelde y 0 taban, önü +z
static func fotr(b: Node3D, renk := Color("4a4038"), kurdele := Color("1f1b18")) -> void:
	var st := _bas()
	var N := 48
	# [yarıçap, yükseklik, renk (0 keçe, 1 kurdele)]
	var pr := [[0.090, 0.012, 0], [0.155, 0.004, 0], [0.168, 0.012, 0], [0.171, 0.019, 0], [0.166, 0.021, 0], [0.150, 0.012, 0], [0.098, 0.016, 0], [0.0945, 0.018, 1], [0.0925, 0.046, 1], [0.0905, 0.047, 0],
		[0.086, 0.085, 0], [0.078, 0.112, 0], [0.066, 0.122, 0], [0.048, 0.119, 0], [0.026, 0.108, 0], [0.0, 0.104, 0]]
	var nk := func(j: int, i: int) -> Vector3:
		var a := TAU * (i % N) / N
		var r: float = pr[j][0]
		var y: float = pr[j][1]
		var ta: float = (smoothstep(0.05, 0.115, y) if j >= 6 else 0.0)
		var x := cos(a) * r
		var z := sin(a) * r * 1.17
		if j >= 1 and j <= 5:      # siper: yanlar kalkık, ön eğik
			y += 0.022 * pow(absf(cos(a)), 3.0) * smoothstep(0.10, 0.168, r) - 0.010 * maxf(sin(a), 0.0) * smoothstep(0.10, 0.168, r)
		x *= 1.0 - 0.30 * ta * smoothstep(0.25, 1.0, sin(a))      # önde çimdik
		y += 0.010 * ta * sin(a) * smoothstep(0.02, 0.07, r)
		return Vector3(x, y, z)
	for j in pr.size() - 1:
		for i in N:
			for e: Array in [[j, i], [j + 1, i], [j + 1, i + 1], [j, i], [j + 1, i + 1], [j, i + 1]]:
				st.set_smooth_group(0)
				st.set_color(kurdele if int(pr[j][2]) == 1 else renk)
				st.add_vertex(nk.call(e[0], e[1]))
	st.generate_normals()
	_bitir(b, st, "Fotr", Koridor._kumas_mal())
	var o := Ofis.new()
	o.kutu(_t(Vector3(0.093, 0.032, 0.0), 90.0), Vector3(0.034, 0.024, 0.008), 0.004, kurdele.lightened(0.05))      # yan fiyonk
	_yuvarlak_golge(o, Vector3(0, -0.003, 0), Vector2(0.150, 0.176), 0.05)
	o.kur(b)
	# Kendi yuvarlak lekesi var: siperin yanları kalkık olduğundan temas_esya izi dar sanıp altına dikdörtgen leke koyuyordu
	for c in b.get_children():
		if c is MeshInstance3D:
			c.set_meta("is_golgesiz", true)


## Yuvarlak eşyanın altında yumuşak, dibinde koyu, dışa doğru sönen leke. r: yarı en ve yarı boy; yum: sönme payı
static func _yuvarlak_golge(o: Ofis, p: Vector3, r: Vector2, yum: float, koyu := 0.40) -> void:
	var s := o._al("golge")
	const N := 40
	var hal := [[0.0, koyu], [-yum * 0.4, koyu], [yum * 0.3, koyu * 0.35], [yum, 0.0]]      # [kenara uzaklık, koyuluk]; ilki orta
	var nk := func(h: int, i: int) -> Vector3:
		var a := TAU * (i % N) / N
		return p if h == 0 else p + Vector3(cos(a) * (r.x + hal[h][0]), 0, sin(a) * (r.y + hal[h][0]))
	for h in 3:
		for i in N:
			for e: Array in ([[0, i], [1, i], [1, i + 1]] if h == 0 else [[h, i], [h + 1, i], [h + 1, i + 1], [h, i], [h + 1, i + 1], [h, i + 1]]):
				s.set_color(Color(0.02, 0.025, 0.04, hal[e[0]][1]))
				s.set_normal(Vector3.UP)
				s.add_vertex(nk.call(e[0], e[1]))


## Havada savrulan tek yaprak: iki eksende kıvrık, elle yazılmış satırlar. Yerelde yüzü +Y; k: tohum
static var _ucan := {}
static func ucan_kagit(b: Node3D, renk: Color, k: int) -> void:
	var an := k % 6
	if not _ucan.has(an):
		var st := _bas()
		var N := 8
		var M := 10
		var yer := func(u: float, v: float) -> Vector3:
			var y := 0.030 * sin(PI * u + an) + 0.022 * sin(PI * 1.4 * v + an * 1.7) + 0.030 * pow(maxf(0.0, u + v - 1.35), 1.5)
			return Vector3((u - 0.5) * 0.148, y, (v - 0.5) * 0.205)
		for j in M:
			for i in N:
				for e: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					st.set_smooth_group(0)
					st.set_color(Color.WHITE)
					st.add_vertex(yer.call(float(i + int(e[0])) / N, float(j + int(e[1])) / M))
		for r in 9:      # yazı satırları: kâğıdın eğrisini izler
			var v0 := 0.12 + r * 0.085
			var son := 0.62 + 0.26 * fmod(r * 0.618 + an * 0.3, 1.0)
			for i in 12:
				if (i * 3 + r * 5 + an) % 7 == 0:
					continue
				var u0 := lerpf(0.10, son, i / 12.0)
				var u1 := lerpf(0.10, son, (i + 0.86) / 12.0)
				for e: Array in [[u0, v0], [u1, v0], [u1, v0 + 0.016], [u0, v0], [u1, v0 + 0.016], [u0, v0 + 0.016]]:
					st.set_smooth_group(0)
					st.set_color(Color(0.22, 0.24, 0.34))
					st.add_vertex((yer.call(e[0], e[1]) as Vector3) + Vector3(0, 0.0012, 0))
		st.generate_normals()
		_ucan[an] = st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "UcanKagit"
	mi.mesh = _ucan[an]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = renk
	m.roughness = 0.95
	m.metallic_specular = 0.12
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	b.add_child(mi)


const HALI := """shader_type spatial;
render_mode diffuse_burley, specular_disabled;
// Makam halısı: bordo hav, altın bordür, damla palmet; hav yönü dalgalı, kenarı saçaklı
uniform vec2 boyut = vec2(1.4, 3.7);
varying vec2 yp;
float h2(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float g2(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { yp = VERTEX.xz; }
void fragment() {
	float uz = clamp(1.0 - length(fwidth(yp)) * 220.0, 0.0, 1.0);
	vec2 e2 = boyut * 0.5 - abs(yp); float e = min(e2.x, e2.y);
	vec3 bor = vec3(0.175, 0.012, 0.018), alt = vec3(0.44, 0.27, 0.075), koyu = vec3(0.070, 0.006, 0.012);
	vec3 c = bor;
	// damla kafes: iki sinüs ağı, ortada altı yapraklı palmet
	vec2 q = yp / vec2(0.36, 0.52); q.x += 0.5 * mod(floor(q.y), 2.0); vec2 f = fract(q) - 0.5;
	float ag = abs(abs(f.x) - 0.5 * cos(f.y * 3.1416) * 0.98);
	c = mix(c, alt * 0.55, smoothstep(0.030, 0.016, ag));
	float a = atan(f.x, f.y + 0.10), r = length((f + vec2(0.0, 0.10)) * vec2(1.0, 1.35));
	float pal = 0.085 + 0.100 * pow(abs(cos(a * 2.5)), 0.7) * step(-0.10, f.y + 0.02);
	c = mix(c, alt * 0.75, smoothstep(pal + 0.010, pal - 0.010, r));
	c = mix(c, bor * 0.7, smoothstep(0.045, 0.030, r));
	// bordür: koyu zemin, zencirek, iki altın çizgi
	float bd = step(e, 0.17);
	vec3 kb = koyu;
	float uzn = e2.x < e2.y ? yp.y : yp.x;
	float zn = abs(e - 0.095 + 0.026 * sin(uzn * 38.0)); float zn2 = abs(e - 0.095 - 0.026 * sin(uzn * 38.0));
	kb = mix(kb, alt * 0.85, smoothstep(0.0085, 0.0050, min(zn, zn2)));
	kb = mix(kb, alt, step(abs(e - 0.160), 0.008) + step(abs(e - 0.030), 0.010));
	c = mix(c, kb, bd);
	float hav = g2(yp * vec2(300.0, 170.0)) * 0.6 + g2(yp * vec2(90.0, 70.0)) * 0.4;
	c *= mix(0.95, 0.62 + 0.76 * hav, uz);
	c *= 0.80 + 0.40 * g2(yp * vec2(2.2, 1.1) + 4.0);      // basılmış hav
	c *= mix(1.0, 0.86, smoothstep(0.45, 0.0, abs(yp.x)));
	ALBEDO = c; ROUGHNESS = 1.0;
	float ken = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = c * ken * 0.05;
}
"""
## Müdür kapısının önündeki makam halısı. c: ortası (zemin), s: en (x) ve boy (z)
static func makam_halisi(b: Node3D, c: Vector3, s: Vector2) -> void:
	var o := Ofis.new()
	o.golge(c, 0.0, s.x, s.y, 0.45, 0.05)
	for z: float in [-1.0, 1.0]:      # kısa kenarlarda saçak
		var n := int(s.x / 0.017)
		for k in n:
			var x := -s.x * 0.5 + (k + 0.5) * s.x / n
			o.boru(c + Vector3(x, 0.010, z * s.y * 0.5), c + Vector3(x + 0.007 * sin(k * 2.3), 0.003, z * (s.y * 0.5 + 0.052 + 0.007 * sin(k * 1.7))), 0.0030, Color("d8c48e"), "mat", 4)
	o.kur(b)
	var mi := MeshInstance3D.new()
	mi.name = "MakamHalisi"
	var bm := BoxMesh.new()
	bm.size = Vector3(s.x, 0.014, s.y)
	mi.mesh = bm
	mi.position = c + Vector3(0, 0.007, 0)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = HALI
	m.set_shader_parameter("boyut", s)
	mi.material_override = m
	mi.set_meta("no_bake", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(mi)


# ---------------------------------------------------------------- arşiv odası

const CELIK := Color("5f726a")
const SIRA := 7      # dolapta üst üste çekmece

static func _dort(o: Ofis, tur: String, t: Transform3D, p: Array, n: Array, c: Color) -> void:
	var s: SurfaceTool = o._al(tur)
	var v: Array = []
	var m: Array = []
	for k in 4:
		v.append(t * (p[k] as Vector3))
		m.append((t.basis * (n[k] as Vector3)).normalized())
	o._ucgen(s, [v[0], v[1], v[2]], [m[0], m[1], m[2]], c)
	o._ucgen(s, [v[0], v[2], v[3]], [m[0], m[2], m[3]], c)


## Önü pahlı levha, arka yüzü yok (yüzlerce kez tekrarlanan çekmece yüzü için az üçgen). Yerelde +Z'ye bakar
static func _pahli(o: Ofis, t: Transform3D, w: float, h: float, d: float, r: float, c: Color, tur := "mat") -> void:
	tur = o._ag(tur, c, t, Vector3(w, h, d))
	var a: Array = [Vector3(-w, -h, 0) * 0.5, Vector3(w, -h, 0) * 0.5, Vector3(w, h, 0) * 0.5, Vector3(-w, h, 0) * 0.5]
	var ic: Array = []
	for q: Vector3 in a:
		ic.append(Vector3(q.x - signf(q.x) * r, q.y - signf(q.y) * r, d))
	var yon: Array = [Vector3.DOWN, Vector3.RIGHT, Vector3.UP, Vector3.LEFT]
	for i in 4:
		var j := (i + 1) % 4
		var n: Vector3 = yon[i]
		var e := Vector3(0, 0, d - r)
		var eg := (n + Vector3.BACK).normalized()
		_dort(o, tur, t, [a[i], a[j], a[j] + e, a[i] + e], [n, n, n, n], c)
		_dort(o, tur, t, [a[i] + e, a[j] + e, ic[j], ic[i]], [eg, eg, eg, eg], c.lightened(0.06))
	var z := Vector3.BACK
	_dort(o, tur, t, ic, [z, z, z, z], c)
	o._ax = Vector3.ZERO


## Kartoteks çekmecesinin yüzü: boyalı sac, pirinç etiket yuvası ve kart, çukur pirinç kulp
static func _cekmece_yuzu(o: Ofis, t: Transform3D, w: float, h: float, c := CELIK) -> void:
	_pahli(o, t, w, h, 0.016, 0.005, c, "parlak")
	_pahli(o, t * _t(Vector3(0, 0, 0.0158)), w - 0.055, h - 0.055, 0.005, 0.004, c.lightened(0.05), "parlak")
	var e := t * _t(Vector3(0, h * 0.20, 0.0206))
	_pahli(o, e, 0.158, 0.078, 0.006, 0.003, PIRINC, "metal")
	_pahli(o, e * _t(Vector3(0, 0, 0.0058)), 0.134, 0.054, 0.0012, 0.0005, Color("ece3c8"))
	var z := Vector3.BACK
	for k in 3:
		var y := 0.013 - k * 0.013
		var u := [0.046, 0.034, 0.041][k] as float
		_dort(o, "mat", e, [Vector3(-0.052, y - 0.0016, 0.0076), Vector3(-0.052 + u * 2.0, y - 0.0016, 0.0076), Vector3(-0.052 + u * 2.0, y + 0.0016, 0.0076), Vector3(-0.052, y + 0.0016, 0.0076)],
			[z, z, z, z], Color("4a4238"))
	var g := t * _t(Vector3(0, -h * 0.20, 0.0206))
	var once: Array = []
	for k in 6:
		var a := PI * 0.5 * k / 5.0
		var y := -0.017 + 0.036 * cos(a)
		var zz := 0.030 * sin(a)
		var n := Vector3(0, cos(a) * 0.030, sin(a) * 0.036).normalized()
		if k > 0:
			_dort(o, "metal", g, [Vector3(-0.062, y, zz), Vector3(0.062, y, zz), Vector3(0.062, once[0], once[1]), Vector3(-0.062, once[0], once[1])], [n, n, once[2], once[2]], PIRINC)
			for s: float in [-1.0, 1.0]:
				var x := Vector3.RIGHT * s
				_dort(o, "metal", g, [Vector3(s * 0.062, y, zz), Vector3(s * 0.062, once[0], once[1]), Vector3(s * 0.062, once[0], 0), Vector3(s * 0.062, y, 0)], [x, x, x, x], PIRINC.darkened(0.12))
		once = [y, zz, n]
	var alt := Vector3.DOWN
	_dort(o, "mat", g, [Vector3(-0.062, -0.017, 0), Vector3(0.062, -0.017, 0), Vector3(0.062, -0.017, 0.030), Vector3(-0.062, -0.017, 0.030)], [alt, alt, alt, alt], Color("1c1812"))


## Dolabın çekmece ızgarası: sıra sayısı, sütun genişliği, sıra yüksekliği
static func _izgara(boy: Vector3) -> Array:
	var n := maxi(1, roundi(boy.z / 0.46))
	return [n, boy.z / n, (boy.y - 0.19) / SIRA]


## k. sütun, r. sıradaki çekmecenin yeri (yüzü e yönünde: +1 doğu, -1 batı)
static func cekmece_yeri(boy: Vector3, yer: Vector3, e: float, k: int, r: int) -> Transform3D:
	var z: Array = _izgara(boy)
	return _t(Vector3(yer.x + e * boy.x * 0.5, 0.12 + float(z[2]) * (r + 0.5), yer.z - boy.z * 0.5 + float(z[1]) * (k + 0.5)), 90.0 * e)


## Çelik kartoteks dolabı: koyu gövde, süpürgelik, taç, iki yanda pano; yüzlerde MultiMesh çekmeceler.
## yuzler: çekmeceli yönler (+1 doğu, -1 batı). atla: [yön, sütun, sıra] boş bırakılacaklar (ayrı çizilen çekmeceler)
static func cekmece_duvari(b: Node3D, boy: Vector3, yer: Vector3, yuzler: Array, atla := []) -> void:
	var o := Ofis.new()
	var dip := Vector3(yer.x, 0, yer.z)
	o.golge(dip, 0.0, boy.x + 0.02, boy.z, 0.6, 0.16)
	o.kutu(_t(dip + Vector3(0, boy.y * 0.5, 0)), boy - Vector3(0.004, 0.02, 0.004), 0.010, Color("232d2a"))
	o.kutu(_t(dip + Vector3(0, 0.05, 0)), Vector3(boy.x + 0.012, 0.10, boy.z + 0.012), 0.010, Color("1c2422"))
	o.kutu(_t(dip + Vector3(0, boy.y - 0.030, 0)), Vector3(boy.x + 0.060, 0.050, boy.z + 0.060), 0.014, CELIK.darkened(0.10), "parlak")
	o.kutu(_t(dip + Vector3(0, boy.y - 0.062, 0)), Vector3(boy.x + 0.036, 0.020, boy.z + 0.036), 0.007, CELIK.darkened(0.25), "parlak")
	for s: float in [-1.0, 1.0]:
		var t := _t(dip + Vector3(0, boy.y * 0.5 + 0.02, s * (boy.z * 0.5 - 0.003)), 0.0 if s > 0.0 else 180.0)
		_pahli(o, t, boy.x - 0.01, boy.y - 0.19, 0.012, 0.004, CELIK.darkened(0.14), "parlak")
		for q in 2:
			_pahli(o, t * _t(Vector3(0, (q - 0.5) * (boy.y - 0.24) * 0.5, 0.0118)), boy.x - 0.10, (boy.y - 0.36) * 0.5, 0.006, 0.005, CELIK.darkened(0.08), "parlak")
	o.kur(b)
	var z: Array = _izgara(boy)
	var y := Ofis.new()
	_cekmece_yuzu(y, Transform3D.IDENTITY, float(z[1]) - 0.014, float(z[2]) - 0.014)
	var gec := Node3D.new()
	y.kur(gec)
	var xf: Array = []
	for e: float in yuzler:
		for k in int(z[0]):
			for r in SIRA:
				if not atla.has([e, k, r]):
					xf.append(cekmece_yeri(boy, yer, e, k, r))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	var ton: Array = []
	for i in xf.size():
		ton.append(Color.WHITE.darkened(rng.randf() * 0.16) * Color(1.0, 1.0 - rng.randf() * 0.03, 1.0 - rng.randf() * 0.06))
	for c in gec.get_children():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = (c as MeshInstance3D).mesh
		mm.instance_count = xf.size()
		for i in xf.size():
			mm.set_instance_transform(i, xf[i])
			mm.set_instance_color(i, ton[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "Cekmeceler"
		mi.multimesh = mm
		mi.material_override = (c as MeshInstance3D).material_override
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
	gec.free()


## d kadar çekilmiş çekmece: tekne, içinde sekmeli dosyalar. t: dolap yüzündeki yeri (cekmece_yeri)
static func acik_cekmece(o: Ofis, t: Transform3D, w: float, h: float, d: float, dosyali := true) -> void:
	_cekmece_yuzu(o, t * _t(Vector3(0, 0, d)), w - 0.014, h - 0.014)
	var sac := CELIK.darkened(0.30)
	_pahli(o, t * _t(Vector3(0, 0, d), 180.0), w - 0.014, h - 0.014, 0.002, 0.001, sac)      # yüzün arkası
	o.kutu(t * _t(Vector3(0, -h * 0.5 + 0.034, d * 0.5)), Vector3(w - 0.05, 0.008, d), 0.003, sac)
	for s: float in [-1.0, 1.0]:
		o.kutu(t * _t(Vector3(s * (w * 0.5 - 0.028), -0.030, d * 0.5)), Vector3(0.008, h - 0.13, d), 0.003, sac)
	if not dosyali:
		return
	var renkler: Array = [Color("d8bf86"), Color("cfae72"), Color("dcc99a"), Color("a8c0a0"), Color("c98a72"), Color("8fb0c4")]
	var n := int(d / 0.021)
	for k in n:
		var c: Color = renkler[[0, 1, 2, 0, 3, 1, 4, 2, 0, 5][(k * 7) % 10]]
		var yy := -h * 0.5 + 0.040 + (h - 0.12) * 0.5 + 0.006 * sin(k * 2.7)
		var f := t * _t(Vector3(0.003 * sin(k * 1.9), yy, 0.012 + k * 0.021), 0.0, Vector3(4.0 * sin(k * 1.3) - 5.0, 0, 0))
		o.kutu(f, Vector3(w - 0.075, h - 0.12, 0.0036), 0.0015, c)
		o.kutu(f * _t(Vector3((float((k * 3) % 5) - 2.0) * 0.068, (h - 0.12) * 0.5 + 0.007, 0)), Vector3(0.058, 0.020, 0.0030), 0.0014, c.lightened(0.18))


## Arşivin arşivi: çekmecenin içinde, yüzü yukarı bakan küçük bir kartoteks (onun içinde daha küçüğü). d: kayan düğüm
static func arsivin_arsivi(d: Node3D, w: float, h: float) -> void:
	var o := Ofis.new()
	var t := _t(Vector3(-0.42 - 0.02, 0, 0), 90.0)
	acik_cekmece(o, t, w, h, 0.42, false)
	var u := t * _t(Vector3(0, -0.055, 0.21), 0.0, Vector3(-90, 0, 0))      # küçük dolap sırtüstü: çekmeceleri yukarı bakar
	o.kutu(u * _t(Vector3(0, 0, -0.035)), Vector3(0.34, 0.33, 0.11), 0.008, Color("26312d"))
	var k := Transform3D(Basis.from_scale(Vector3.ONE * 0.44), Vector3.ZERO)
	for r in 2:
		for s: float in [-1.0, 1.0]:
			if r == 1 and s > 0.0:
				continue
			_cekmece_yuzu(o, u * _t(Vector3(s * 0.082, 0.078 - r * 0.156, 0.020)) * k, 0.355, 0.335, CELIK.lightened(0.08))
	var v := u * _t(Vector3(0.082, -0.078, 0.046))      # bir göz çekilmiş: içinde bir dolap daha
	o.kutu(v * _t(Vector3(0, 0, -0.012)), Vector3(0.150, 0.142, 0.030), 0.004, CELIK.darkened(0.2))
	for r in 2:
		for s: float in [-1.0, 1.0]:
			_cekmece_yuzu(o, v * _t(Vector3(s * 0.035, 0.033 - r * 0.066, 0.003)) * Transform3D(Basis.from_scale(Vector3.ONE * 0.19), Vector3.ZERO), 0.340, 0.320, CELIK.lightened(0.14))
	o.kur(d)


## Raylı arşiv merdiveni (kayan düğümün altında): ceviz yanlar, yuvarlak basamaklar, sahanlık, pirinç kancalar, tekerler
static func arsiv_merdiveni(rig: Node3D) -> void:
	var o := Ofis.new()
	o.agac = true
	var eg := Basis(Vector3.BACK, deg_to_rad(6.0))
	for s: float in [-0.33, 0.33]:
		o.kutu(Transform3D(eg, Vector3(-0.14, 1.37, s)), Vector3(0.066, 2.66, 0.030), 0.010, CEVIZ, "parlak")
		o.boru(Vector3(-0.272, 2.640, s), Vector3(-0.300, 2.745, s), 0.011, PIRINC, "metal", 10)
		o.boru(Vector3(-0.300, 2.745, s), Vector3(-0.665, 2.782, s), 0.011, PIRINC, "metal", 10)
		o.boru(Vector3(-0.665, 2.782, s), Vector3(-0.700, 2.735, s), 0.011, PIRINC, "metal", 10)
		o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.002, 0.052, s)), [[0.0, -0.014], [0.034, -0.014], [0.040, -0.008], [0.040, 0.008], [0.034, 0.014], [0.0, 0.014]], Color("1d1d1f"), 20, "parlak")
		o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.002, 0.052, s)), [[0.0, -0.022], [0.012, -0.022], [0.012, 0.022], [0.0, 0.022]], PIRINC, 14, "metal")
		o.boru(Vector3(0.300, 1.262, s * 0.92), Vector3(-0.075, 0.780, s * 0.98), 0.011, PIRINC, "metal", 10)      # sahanlık payandası
	for k in 5:
		var ry := 0.4 + k * 0.5
		o.boru(Vector3(-ry * 0.105, ry, -0.33), Vector3(-ry * 0.105, ry, 0.33), 0.018, CEVIZ.lightened(0.10), "parlak", 12)
	o.kutu(_t(Vector3(0.03, 1.279, 0)), Vector3(0.62, 0.042, 0.70), 0.012, CEVIZ.lightened(0.06), "parlak")
	for k in 4:
		o.kutu(_t(Vector3(-0.17 + k * 0.135, 1.3005, 0)), Vector3(0.030, 0.003, 0.62), 0.001, Color("1f1a17"))      # kaymaz şerit
	o.kur(rig)


## Odanın sabit parçaları: pirinç üst ray ve ayakları, yer rayı, demir çıkış kapısı, dosyanın durduğu kürsü
static func arsiv_sabit(b: Node3D, kursu: Vector3) -> void:
	var o := Ofis.new()
	o.agac = true
	o.boru(Vector3(-6.755, 2.75, -23.40), Vector3(-6.755, 2.75, -14.20), 0.017, PIRINC, "metal", 14)
	for k in 9:
		var z := -23.2 + k * 1.10
		o.boru(Vector3(-6.80, 2.75, z), Vector3(-6.755, 2.75, z), 0.011, PIRINC_K, "metal", 10)
		o.torna(_t(Vector3(-6.782, 2.75, z)) * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3.ZERO), [[0.0, 0.0], [0.032, 0.0], [0.030, 0.006], [0.0, 0.008]], PIRINC, 16, "metal")
	o.kutu(_t(Vector3(-6.1, 0.010, -18.8)), Vector3(0.052, 0.020, 9.0), 0.006, KROM.darkened(0.25), "metal")
	# demir kapı: perçinli, itme kollu
	var t := _t(Vector3(-10.990, 0, -18.5), 90.0)
	var ds := Color("2f4640")
	for s: float in [-1.0, 1.0]:
		o.kutu(t * _t(Vector3(s * 0.575, 1.11, 0.030)), Vector3(0.090, 2.22, 0.070), 0.012, ds.darkened(0.35), "parlak")
	o.kutu(t * _t(Vector3(0, 2.245, 0.030)), Vector3(1.24, 0.090, 0.070), 0.012, ds.darkened(0.35), "parlak")
	_pahli(o, t * _t(Vector3(0, 1.10, 0.0)), 1.06, 2.18, 0.040, 0.008, ds, "mat")
	for yy: float in [0.52, 1.72]:
		_pahli(o, t * _t(Vector3(0, yy, 0.0395)), 0.86, 0.80, 0.008, 0.007, ds.lightened(0.05), "mat")
	for k in 7:
		for s: float in [-1.0, 1.0]:
			o.torna(t * _one(Vector3(s * 0.492, 0.16 + k * 0.315, 0.0395)), [[0.011, 0.0], [0.008, 0.006], [0.0, 0.008]], ds.lightened(0.16), 10, "parlak")
	for s: float in [-0.36, 0.36]:
		o.kutu(t * _t(Vector3(s, 1.10, 0.066)), Vector3(0.050, 0.090, 0.060), 0.012, KROM.darkened(0.3), "metal")
	o.boru(t * Vector3(-0.42, 1.10, 0.095), t * Vector3(0.42, 1.10, 0.095), 0.016, KROM, "metal", 14)
	# tabelanın kasası
	o.kutu(t * _t(Vector3(0, 2.60, 0.012)), Vector3(1.16, 0.36, 0.030), 0.010, Color("1a1a1c"), "parlak")
	# kürsü
	var p := _t(Vector3(kursu.x, 0, kursu.z))
	o.golge(kursu, 0.0, 0.46, 0.42, 0.6, 0.18)
	o.kutu(p * _t(Vector3(0, 0.035, 0)), Vector3(0.48, 0.070, 0.44), 0.016, CEVIZ_K, "parlak")
	o.kutu(p * _t(Vector3(0, 0.090, 0)), Vector3(0.40, 0.045, 0.36), 0.018, CEVIZ, "parlak")
	o.kutu(p * _t(Vector3(0, 0.630, 0)), Vector3(0.29, 1.06, 0.26), 0.022, CEVIZ_K, "parlak")
	for k in 4:
		var y := p * _t(Vector3.ZERO, k * 90.0) * _t(Vector3(0, 0.62, 0.1295 if k % 2 == 0 else 0.1445))
		_pahli(o, y, 0.195 if k % 2 == 0 else 0.165, 0.86, 0.010, 0.009, CEVIZ, "parlak")
		_pahli(o, y * _t(Vector3(0, 0, 0.0098)), 0.125 if k % 2 == 0 else 0.095, 0.79, 0.006, 0.006, CEVIZ.lightened(0.07), "parlak")
	o.kutu(p * _t(Vector3(0, 1.170, 0)), Vector3(0.37, 0.040, 0.34), 0.016, CEVIZ, "parlak")
	o.kutu(p * _t(Vector3(0, 1.202, 0)), Vector3(0.50, 0.030, 0.42), 0.012, CEVIZ_K, "parlak")
	o.kutu(p * _t(Vector3(0, 1.238, 0)), Vector3(0.66, 0.044, 0.54), 0.014, CEVIZ.lightened(0.05), "parlak")
	o.kutu(p * _t(Vector3(0, 1.2595, 0)), Vector3(0.54, 0.003, 0.42), 0.001, Color("23453a"))      # çuha
	# kırmızı bantlı dosya
	var f := p * _t(Vector3(0, 0, 0), 4.0)
	o.kutu(f * _t(Vector3(0, 1.2640, 0)), Vector3(0.310, 0.005, 0.230), 0.002, Color("c4ad78"))
	for k in 6:
		o.kutu(f * _t(Vector3(0.002 * sin(k * 2.1), 1.2690 + k * 0.0042, 0.002 * cos(k * 1.7)), 0.8 * sin(k * 3.1)), Vector3(0.292, 0.0036, 0.212), 0.001, Color("efe7d2").darkened(0.04 * (k % 2)))
	o.kutu(f * _t(Vector3(0, 1.2960, 0)), Vector3(0.310, 0.005, 0.230), 0.002, Color("d9c593"))
	o.kutu(f * _t(Vector3(-0.055, 1.2805, 0)), Vector3(0.040, 0.0375, 0.2345), 0.002, Color("b0202a"), "parlak")
	o.torna(f * _t(Vector3(-0.055, 1.2990, 0.055)), [[0.026, 0.0], [0.028, 0.003], [0.022, 0.006], [0.018, 0.0045], [0.0, 0.0045]], Color("8a1420"), 20, "parlak")
	o.kur(b)


# ---------------------------------------------------------------- müdür kapısı, şikâyet tezgâhı

## Müdür kapısı: tablalı çift kanat ceviz, oluklu sütunceler, silmeli taç, pirinç tekmelik ve çekme kollar, tepede kum saati
## arması. p: kapının dibi (duvar yüzü), kapı yaw yönüne bakar; geniş 1,9, yüksek 3 m. İsim levhası alınlıkta (y 2,51)
static func mudur_kapisi(b: Node3D, p: Vector3, yaw: float) -> void:
	var o := Ofis.new()
	o.agac = true
	var t := _t(p, yaw) * Transform3D(Basis.from_scale(Vector3(0.92, 0.90, 1.0)), Vector3.ZERO)      # niş 2,0 m geniş, açıklık 2,72 m yüksek
	var k1 := Color("8a5638")
	var k2 := Color("9c6644")
	var k3 := Color("5c3826")
	o.kutu(t * _t(Vector3(0, 1.32, 0.004)), Vector3(1.86, 2.64, 0.012), 0.003, Color("0d0806"))      # kanatların arkası, derz karanlığı
	for s: float in [-1.0, 1.0]:
		var c := t * _t(Vector3(s * 0.448, 1.305, 0.0))
		_pahli(o, c * _t(Vector3(0, 0, 0.010)), 0.880, 2.590, 0.040, 0.006, k1, "ahsap")
		for q: Array in [[-0.800, 0.600], [-0.325, 0.215], [0.545, 1.310]]:      # alt, orta, üst tabla: çukur silme, kabarık göbek
			var y := c * _t(Vector3(0, q[0], 0.0495))
			var h: float = q[1]
			_pahli(o, y, 0.660, h + 0.050, 0.012, 0.011, k3, "ahsap")
			_pahli(o, y * _t(Vector3(0, 0, 0.004)), 0.600, h - 0.010, 0.013, 0.012, k2, "ahsap")
			_pahli(o, y * _t(Vector3(0, 0, 0.0165)), 0.500, h - 0.110, 0.011, 0.010, k2.lightened(0.06), "ahsap")
		_pahli(o, c * _t(Vector3(0, -1.200, 0.0495)), 0.820, 0.150, 0.004, 0.003, PIRINC, "metal")
		for v: float in [-0.38, -0.13, 0.13, 0.38]:
			for w: float in [-0.055, 0.055]:
				o.torna(c * _one(Vector3(v, -1.200 + w, 0.053)), [[0.006, 0.0], [0.0045, 0.0025], [0.0, 0.003]], PIRINC_K, 8, "metal")
		# çekme kol: sırt levhası, iki ayak, boğumlu kol
		var e := c * _t(Vector3(-s * 0.372, -0.130, 0.0495))
		_pahli(o, e, 0.066, 0.420, 0.005, 0.004, PIRINC, "metal")
		for w: float in [-0.135, 0.135]:
			o.boru(e * Vector3(0, w, 0.004), e * Vector3(0, w, 0.052), 0.0095, PIRINC, "metal", 12)
		o.torna(e * _t(Vector3(0, -0.165, 0.054)), [[0.0, 0.0], [0.011, 0.004], [0.013, 0.012], [0.009, 0.024], [0.011, 0.045], [0.015, 0.100], [0.0175, 0.165], [0.015, 0.230], [0.011, 0.285], [0.009, 0.306], [0.013, 0.318], [0.011, 0.326], [0.0, 0.330]], PIRINC, 18, "metal")
		# sütunce: kaide, oluklu gövde, başlık
		var g := t * _t(Vector3(s * 0.985, 0, 0))
		o.kutu(g * _t(Vector3(0, 0.130, 0.050)), Vector3(0.190, 0.260, 0.110), 0.014, k3, "ahsap")
		o.kutu(g * _t(Vector3(0, 0.275, 0.045)), Vector3(0.172, 0.036, 0.098), 0.014, k1, "ahsap")
		o.kutu(g * _t(Vector3(0, 1.420, 0.036)), Vector3(0.150, 2.280, 0.078), 0.010, k1, "ahsap")
		for v in 3:
			_pahli(o, g * _t(Vector3((v - 1) * 0.042, 1.420, 0.0745)), 0.028, 2.140, 0.010, 0.009, k2, "ahsap")
		o.kutu(g * _t(Vector3(0, 2.575, 0.045)), Vector3(0.172, 0.030, 0.098), 0.012, k2, "ahsap")
		o.kutu(g * _t(Vector3(0, 2.620, 0.052)), Vector3(0.200, 0.062, 0.116), 0.018, k1, "ahsap")
	# alınlık ve taç
	o.kutu(t * _t(Vector3(0, 2.790, 0.040)), Vector3(2.150, 0.280, 0.080), 0.010, k1, "ahsap")
	_pahli(o, t * _t(Vector3(0, 2.790, 0.0795)), 0.940, 0.200, 0.010, 0.008, k3, "ahsap")
	_pahli(o, t * _t(Vector3(0, 2.790, 0.0890)), 0.880, 0.150, 0.006, 0.004, PIRINC, "metal")
	for s: float in [-1.0, 1.0]:
		_pahli(o, t * _t(Vector3(s * 0.780, 2.790, 0.0795)), 0.500, 0.180, 0.012, 0.011, k2, "ahsap")
		o.torna(t * _one(Vector3(s * 0.780, 2.790, 0.0905)), [[0.052, 0.0], [0.056, 0.006], [0.044, 0.012], [0.030, 0.006], [0.018, 0.014], [0.0, 0.018]], PIRINC, 24, "metal")
	for q: Array in [[2.944, 0.030, 2.190, 0.100], [2.972, 0.030, 2.250, 0.135], [3.004, 0.036, 2.330, 0.180]]:
		o.kutu(t * _t(Vector3(0, q[0], float(q[3]) * 0.5)), Vector3(q[2], q[1], q[3]), 0.012, k2 if q[1] < 0.034 else k1, "ahsap")
	for v in 27:      # diş sırası
		o.kutu(t * _t(Vector3((v - 13) * 0.0805, 2.912, 0.088)), Vector3(0.040, 0.034, 0.026), 0.004, k2, "ahsap")
	# eşik
	o.kutu(t * _t(Vector3(0, 0.006, 0.060)), Vector3(1.800, 0.012, 0.140), 0.004, PIRINC_K, "metal")
	o.kur(b)


## Paradoks Şikâyet Masası'nın kocaman düğmesi (p: tezgâh üstü) ve kâğıt şişi (q)
static func sikayet_dugmesi(b: Node3D, p: Vector3, q: Vector3) -> void:
	var o := Ofis.new()
	o.golge(p, 0.0, 0.40, 0.40, 0.5, 0.05)
	o.torna(_t(p), [[0.0, 0.0], [0.205, 0.0], [0.212, 0.008], [0.206, 0.030], [0.186, 0.046], [0.166, 0.048], [0.166, 0.040], [0.0, 0.040]], Color("25262a"), 44, "parlak")
	o.torna(_t(p), [[0.186, 0.0455], [0.184, 0.054], [0.172, 0.058], [0.160, 0.054], [0.159, 0.040]], PIRINC, 44, "metal")
	for k in 8:
		var a := TAU * k / 8.0
		o.torna(_t(p + Vector3(cos(a) * 0.196, 0.034, sin(a) * 0.196)), [[0.006, 0.0], [0.005, 0.005], [0.0, 0.006]], KROM, 8, "metal")
	o.torna(_t(q), [[0.0, 0.0], [0.058, 0.0], [0.064, 0.006], [0.060, 0.018], [0.030, 0.026], [0.0, 0.028]], CEVIZ, 24, "parlak")
	o.torna(_t(q + Vector3(0, 0.026, 0)), [[0.010, 0.0], [0.0035, 0.008], [0.0030, 0.225], [0.0, 0.250]], KROM, 10, "metal")
	o.kur(b)
	# kırmızı kubbe: içten hafif yanar
	var kb := Ofis.new()
	kb.torna(_t(p + Vector3(0, 0.040, 0)), [[0.152, 0.0], [0.154, 0.030], [0.147, 0.050], [0.126, 0.067], [0.092, 0.079], [0.050, 0.086], [0.0, 0.088]], Color("d02a22"), 44, "parlak")
	var gec := Node3D.new()
	kb.kur(gec)
	var mi := MeshInstance3D.new()
	mi.name = "SikayetDugmesi"
	mi.mesh = (gec.get_child(0) as MeshInstance3D).mesh
	gec.free()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("c4201a")
	m.roughness = 0.22
	m.emission_enabled = true
	m.emission = Color("d02a22")
	m.emission_energy_multiplier = 0.40
	mi.material_override = m
	b.add_child(mi)
	var st := _bas()
	for k in 14:
		var y := 0.032 + k * 0.0075
		yer_kagidi(st, q + Vector3(0.012 * sin(k * 2.1), y, 0.012 * cos(k * 1.3)), "s%d" % (k % 3 + 1), k * 47.0, Vector2.ZERO, k)
	_bitir(b, st, "Sikayetler", kagit_mal())


# ---------------------------------------------------------------- asma tabela, askı borusu, duvar rafı

## Emaye tabela: pirinç çerçeve, köşe vidaları, iki baklalı zincir (tavan > 0 ise). p: levhanın ortası; ön yüz p'den 2,4 cm önde.
## Yazıyı çağıran yazar (ön yüzden 3 cm ötede)
static func tabela(b: Node3D, p: Vector3, yaw: float, en: float, boy: float, renk: Color, tavan := 0.0) -> void:
	var o := Ofis.new()
	var t := _t(p, yaw)
	o.kutu(t, Vector3(en, boy, 0.030), 0.010, PIRINC_K, "metal")
	for s: float in [-1.0, 1.0]:
		var y := t if s > 0.0 else t * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		_pahli(o, y * _t(Vector3(0, 0, 0.0145)), en - 0.030, boy - 0.030, 0.006, 0.005, PIRINC, "metal")
		_pahli(o, y * _t(Vector3(0, 0, 0.0190)), en - 0.064, boy - 0.064, 0.004, 0.003, renk, "parlak")
		for v: float in [-1.0, 1.0]:
			for w: float in [-1.0, 1.0]:
				o.torna(y * _one(Vector3(v * (en * 0.5 - 0.052), w * (boy * 0.5 - 0.052), 0.0228)), [[0.0085, 0.0], [0.006, 0.003], [0.0, 0.004]], KROM, 8, "metal")
	if tavan > 0.0:
		for s: float in [-1.0, 1.0]:
			zincir(b, t * Vector3(s * en * 0.38, boy * 0.5 - 0.004, 0.0), tavan, t.basis)
	o.kur(b)


## Askı borusu: a-c arası krom boru, uçları topuzlu, tavandan inen üç taşıyıcı
static func aski_borusu(b: Node3D, a: Vector3, c: Vector3, tavan: float) -> void:
	var o := Ofis.new()
	o.boru(a, c, 0.0165, KROM, "metal", 16)
	var yn := (c - a).normalized()
	for s in 2:
		var u := a if s == 0 else c
		var d := -yn if s == 0 else yn
		var bz := Basis(Vector3.UP.cross(d).normalized(), d, Vector3.UP.cross(d).normalized().cross(d))
		o.torna(Transform3D(bz, u - d * 0.004), [[0.0165, 0.0], [0.026, 0.006], [0.030, 0.018], [0.026, 0.032], [0.014, 0.042], [0.0, 0.045]], PIRINC, 18, "metal")
	for f: float in [0.06, 0.5, 0.94]:
		var q := a.lerp(c, f)
		o.boru(q + Vector3(0, 0.014, 0), Vector3(q.x, tavan - 0.010, q.z), 0.0095, KROM, "metal", 12)
		o.torna(_t(q - Vector3(0, 0.024, 0)), [[0.0, 0.0], [0.016, 0.003], [0.024, 0.014], [0.024, 0.034], [0.016, 0.046], [0.010, 0.050]], PIRINC_K, 16, "metal")
		o.torna(Transform3D(Basis(Vector3.RIGHT, PI), Vector3(q.x, tavan, q.z)), [[0.046, 0.0], [0.044, 0.008], [0.020, 0.018], [0.011, 0.040]], PIRINC_K, 18, "metal")
	o.kur(b)


## Duvar rafı: ceviz tahta, pirinç kenar, dökme konsollar. p: tahtanın ortası, duvar yaw yönünün tersinde
static func duvar_rafi(b: Node3D, p: Vector3, yaw: float, en: float, derin: float) -> void:
	var o := Ofis.new()
	o.agac = true
	var t := _t(p, yaw)
	o.kutu(t, Vector3(en, 0.036, derin), 0.010, CEVIZ, "parlak")
	o.kutu(t * _t(Vector3(0, 0, derin * 0.5 + 0.002)), Vector3(en - 0.02, 0.014, 0.008), 0.003, PIRINC, "metal")
	var n := maxi(2, int(en / 1.1) + 1)
	for k in n:
		var x := lerpf(-en * 0.5 + 0.22, en * 0.5 - 0.22, float(k) / (n - 1))
		var z0 := -derin * 0.5 + 0.012
		o.kutu(t * _t(Vector3(x, -0.140, z0)), Vector3(0.034, 0.240, 0.022), 0.006, CEVIZ_K, "parlak")
		o.kutu(t * _t(Vector3(x, -0.030, 0.0)), Vector3(0.034, 0.022, derin - 0.05), 0.006, CEVIZ_K, "parlak")
		var ev := Vector3(x, -0.235, z0 + 0.012)
		for i in 7:      # kıvrımlı destek
			var g := PI * 0.5 * (i + 1) / 7.0
			var sn := Vector3(x, -0.235 + 0.195 * sin(g), z0 + 0.012 + (derin - 0.10) * (1.0 - cos(g)))
			o.boru(t * ev, t * sn, 0.011, CEVIZ_K, "parlak", 10)
			ev = sn
	o.kur(b)


## Tavandan asılı ekranın kasası: ön yüz yaw yönünde (karanlık cam), arkada havalandırma yarıkları, kapak vidaları, kablo ve askı zincirleri
static func ekran_kasasi(b: Node3D, p: Vector3, yaw: float, en: float, boy: float, tavan: float) -> void:
	var o := Ofis.new()
	var t := _t(p, yaw)
	var s1 := Color("4a4e55")
	o.kutu(t, Vector3(en, boy, 0.060), 0.014, s1, "parlak")
	_pahli(o, t * _t(Vector3(0, 0, 0.0295)), en - 0.010, boy - 0.010, 0.010, 0.008, Color("30343a"), "parlak")
	o.kutu(t * _t(Vector3(0, 0, 0.0385)), Vector3(en - 0.070, boy - 0.070, 0.004), 0.001, Color("0c0d0f"), "parlak")
	var r := t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.0295))
	_pahli(o, r, en - 0.080, boy - 0.080, 0.016, 0.012, Color("585d65"), "parlak")
	for e: float in [-1.0, 1.0]:
		for k in 7:      # yarıklar
			o.kutu(r * _t(Vector3(e * en * 0.27, (k - 3) * 0.048, 0.0155)), Vector3(en * 0.34, 0.017, 0.004), 0.0015, Color("14161a"))
			o.kutu(r * _t(Vector3(e * en * 0.27, (k - 3) * 0.048 + 0.012, 0.0185)), Vector3(en * 0.34, 0.006, 0.007), 0.002, Color("6a7078"), "parlak")
		for w: float in [-1.0, 1.0]:
			o.torna(r * _one(Vector3(e * (en * 0.5 - 0.065), w * (boy * 0.5 - 0.065), 0.0155)), [[0.012, 0.0], [0.009, 0.005], [0.0, 0.006]], KROM, 10, "metal")
	_pahli(o, r * _t(Vector3(0, 0.10, 0.0155)), 0.20, 0.090, 0.003, 0.002, PIRINC, "metal")
	for q in 3:
		o.kutu(r * _t(Vector3(0, 0.122 - q * 0.020, 0.0190)), Vector3(0.150 - 0.030 * (q % 2), 0.006, 0.001), 0.0004, Color("3a2a14"))
	# besleme kablosu: kasadan tavana sarkarak çıkar
	var a := r * Vector3(0.0, -0.10, 0.018)
	o.torna(r * _one(Vector3(0.0, -0.10, 0.0150)), [[0.026, 0.0], [0.024, 0.014], [0.012, 0.022], [0.0, 0.022]], Color("1a1c20"), 14, "parlak")
	var on := a
	for k in 14:
		var f := (k + 1) / 14.0
		var u := r * Vector3(0.10 * f + 0.05 * sin(f * PI), lerpf(-0.10, tavan - p.y, f), 0.018 + 0.075 * sin(minf(f * 2.2, 1.0) * PI * 0.5) * (1.0 - f * 0.6))
		o.boru(on, u, 0.0065, Color("17181b"), "mat", 8)
		on = u
	o.kur(b)
	zincir(b, t * Vector3(-en * 0.38, boy * 0.5 - 0.004, 0), tavan, t.basis)
	zincir(b, t * Vector3(en * 0.38, boy * 0.5 - 0.004, 0), tavan, t.basis)


## İki baklalı askı zinciri: a'dan tavana
static func zincir(b: Node3D, a: Vector3, tavan: float, yon := Basis.IDENTITY) -> void:
	var o := Ofis.new()
	o.torna(_t(a), [[0.016, 0.0], [0.014, 0.010], [0.006, 0.016], [0.0, 0.018]], KROM, 10, "metal")
	var n := maxi(2, int((tavan - a.y - 0.030) / 0.034))
	var h := (tavan - a.y - 0.030) / n
	for k in n:      # baklalar birbirine dik geçer
		var c := a + Vector3(0, 0.012 + h * (k + 0.5), 0)
		var yn := (yon * (Vector3.RIGHT if k % 2 else Vector3.BACK)).normalized() * 0.0085
		var up := Vector3(0, h * 0.62, 0)
		o.boru(c - up + yn * 0.4, c - up * 0.7 + yn, 0.0026, KROM, "metal", 6)
		o.boru(c - up * 0.7 + yn, c + up * 0.7 + yn, 0.0026, KROM, "metal", 6)
		o.boru(c + up * 0.7 + yn, c + up + yn * 0.4, 0.0026, KROM, "metal", 6)
		o.boru(c - up + yn * 0.4, c - up - yn * 0.4, 0.0026, KROM, "metal", 6)
		o.boru(c - up - yn * 0.4, c - up * 0.7 - yn, 0.0026, KROM, "metal", 6)
		o.boru(c - up * 0.7 - yn, c + up * 0.7 - yn, 0.0026, KROM, "metal", 6)
		o.boru(c + up * 0.7 - yn, c + up - yn * 0.4, 0.0026, KROM, "metal", 6)
		o.boru(c + up - yn * 0.4, c + up + yn * 0.4, 0.0026, KROM, "metal", 6)
	o.torna(Transform3D(Basis(Vector3.RIGHT, PI), Vector3(a.x, tavan, a.z)), [[0.030, 0.0], [0.028, 0.008], [0.012, 0.016], [0.008, 0.030], [0.0, 0.034]], KROM, 14, "metal")
	o.kur(b)


## Koridorun asma saatleri (eskiden düz, kadransız yuvarlak levhalardı). kök: saatin ortası; iki yüzünden de okunur; çubuğu
## Bureau asar (y 0,10'dan tavana). 0 güneş, 1 su, 2 kum (dönen parça), 4 atom saati
static func asma_saat(r: Node3D, i: int) -> void:
	var o := Ofis.new()
	var tas := Color("c9b48a")
	var pr := Color("c79a45")
	var dik := Basis(Vector3.RIGHT, PI * 0.5)      # torna ekseni koridor boyunca (z)
	match i:
		0:      # dikey güneş saati: taş kurs, pirinç çember, gölge çubuğunun dibinden yayılan saat çizgileri
			o.torna(Transform3D(dik, Vector3.ZERO), [[0.0, -0.028], [0.262, -0.028], [0.275, -0.018], [0.275, 0.018], [0.262, 0.028], [0.0, 0.028]], tas, 40)
			o.torna(Transform3D(dik, Vector3.ZERO), [[0.268, -0.034], [0.290, -0.026], [0.290, 0.026], [0.268, 0.034]], pr, 40, "parlak")
			for y: float in [-1.0, 1.0]:
				var z := y * 0.0295
				var kok := Vector3(0, 0.115, z)
				for k in 13:
					var a := -PI * 0.5 + (k - 6) * 0.232      # saat 6 aşağı; sabah solda, akşam sağda
					var u := Vector3(cos(a), sin(a), 0)
					var uz := 0.245 if absf(k - 6.0) > 3.0 else 0.325
					uz = minf(uz, _kurs(kok, u, 0.243))
					var t := Transform3D(Basis(Vector3.BACK, a), kok + u * (0.05 + uz) * 0.5)
					o.kutu(t, Vector3(uz - 0.05, 0.009 if k % 3 == 0 else 0.0045, 0.004), 0.001, Color("4a3420"))
					o.kutu(Transform3D(Basis(Vector3.BACK, a), kok + u * (uz + 0.012)), Vector3(0.016, 0.022 if k % 3 == 0 else 0.012, 0.005), 0.001, Color("7a2a1c") if k % 3 == 0 else Color("4a3420"))
				o.torna(Transform3D(Basis(Vector3.RIGHT, y * PI * 0.5), kok), [[0.030, 0.0], [0.030, 0.006], [0.014, 0.014], [0.0, 0.015]], pr, 18, "parlak")
				o.boru(kok, kok + Vector3(0, -0.085, y * 0.12), 0.0065, pr, "parlak", 8)      # gölge çubuğu
				o.boru(kok + Vector3(0, -0.150, 0), kok + Vector3(0, -0.085, y * 0.12), 0.0045, pr, "parlak", 8)
			o.kutu(_t(Vector3(0, 0.288, 0)), Vector3(0.05, 0.03, 0.05), 0.008, pr, "parlak")
		1:      # su saati: üstte damlatan tunç kâse, altta ölçekli cam kap ve şamandırası
			var tn := Color("a8743c")
			o.torna(_t(Vector3(0, 0.085, 0)), [[0.0, 0.0], [0.17, 0.0], [0.175, 0.008], [0.17, 0.018], [0.0, 0.018]], tn, 32, "parlak")
			o.torna(_t(Vector3(0, -0.30, 0)), [[0.0, 0.0], [0.16, 0.0], [0.17, 0.010], [0.16, 0.026], [0.13, 0.034], [0.0, 0.034]], tn, 32, "parlak")
			for k in 3:
				var a := TAU * k / 3.0 + 0.5
				var q := Vector3(cos(a) * 0.150, 0, sin(a) * 0.150)
				o.boru(q + Vector3(0, -0.28, 0), q + Vector3(0, 0.09, 0), 0.008, tn, "parlak", 8)
			o.torna(_t(Vector3(0, -0.055, 0)), [[0.0, -0.030], [0.012, -0.030], [0.016, -0.006], [0.060, 0.010], [0.105, 0.045], [0.125, 0.095], [0.132, 0.095], [0.118, 0.100], [0.095, 0.060], [0.0, 0.040]], tn.lightened(0.1), 32, "parlak")
			o.torna(_t(Vector3(0, -0.265, 0)), [[0.0, 0.002], [0.088, 0.002], [0.088, 0.092], [0.0, 0.092]], Color("3f86a8"), 28, "parlak")
			o.torna(_t(Vector3(0, -0.265, 0)), [[0.092, 0.0], [0.092, 0.155], [0.095, 0.157], [0.098, 0.155], [0.098, 0.0]], Color(0.85, 0.95, 1.0, 0.28), 28, "cam")
			o.torna(_t(Vector3(0.045, -0.173, 0.0)), [[0.0, -0.006], [0.020, -0.004], [0.022, 0.006], [0.0, 0.012]], Color("b8482a"), 14, "parlak")
			o.boru(Vector3(0.045, -0.165, 0), Vector3(0.045, -0.095, 0), 0.003, pr, "parlak", 6)
			for s: float in [-1.0, 1.0]:
				o.kutu(_t(Vector3(0, -0.185, s * 0.101)), Vector3(0.030, 0.150, 0.004), 0.001, Color("efe6cc"))
				for k in 7:
					o.kutu(_t(Vector3(-0.004 if k % 3 else 0.0, -0.250 + k * 0.0215, s * 0.1035)), Vector3(0.024 if k % 3 == 0 else 0.013, 0.0035, 0.002), 0.0005, Color("3a2a1c"))
		2:      # kum saati: iki ağaç tabla, üç sütun, camın içinde kum
			var ag := Color("6a4226")
			for s: float in [-1.0, 1.0]:
				o.torna(_t(Vector3(0, s * 0.235 - 0.014, 0)), [[0.0, 0.0], [0.135, 0.0], [0.145, 0.008], [0.145, 0.020], [0.135, 0.028], [0.0, 0.028]], ag, 28, "parlak")
				o.torna(_t(Vector3(0, s * 0.205 - 0.008, 0)), [[0.0, 0.0], [0.108, 0.0], [0.108, 0.016], [0.0, 0.016]], pr, 28, "parlak")
			for k in 3:
				var a := TAU * k / 3.0
				o.boru(Vector3(cos(a) * 0.122, -0.225, sin(a) * 0.122), Vector3(cos(a) * 0.122, 0.225, sin(a) * 0.122), 0.0095, ag.lightened(0.12), "parlak", 10)
			var kes: Array = [[0.060, -0.198], [0.088, -0.180], [0.098, -0.140], [0.088, -0.090], [0.055, -0.045], [0.018, -0.012], [0.011, 0.0], [0.018, 0.012], [0.055, 0.045], [0.088, 0.090], [0.098, 0.140], [0.088, 0.180], [0.060, 0.198]]
			o.torna(Transform3D.IDENTITY, kes, Color(0.86, 0.95, 1.0, 0.24), 28, "cam")
			var kum := Color("e0b868")
			o.torna(Transform3D.IDENTITY, [[0.0, -0.196], [0.058, -0.196], [0.084, -0.178], [0.093, -0.140], [0.070, -0.122], [0.0, -0.090]], kum, 24)
			o.torna(Transform3D.IDENTITY, [[0.0, 0.004], [0.009, 0.004], [0.016, 0.014], [0.050, 0.046], [0.066, 0.066], [0.0, 0.056]], kum, 24)
			o.boru(Vector3(0, -0.10, 0), Vector3(0, 0.006, 0), 0.0028, kum, "mat", 6)
		4:      # atom saati: ışıyan çekirdeğin çevresinde üç yörünge
			for k in 3:
				var bs := Basis(Vector3.BACK, PI / 3.0 * k) * Basis(Vector3.RIGHT, 1.18)
				var on := bs * Vector3(0.255, 0, 0)
				for j in range(1, 37):
					var a := TAU * j / 36.0
					var q := bs * Vector3(cos(a) * 0.255, 0, sin(a) * 0.255)
					o.boru(on, q, 0.0065, [pr, Color("5f8fd0"), Color("c8ccd4")][k], "parlak", 8)
					on = q
			o.boru(Vector3(0, 0.03, 0), Vector3(0, 0.12, 0), 0.008, Color("8b939a"), "parlak", 8)
			for k in 7:      # çekirdek: proton ve nötronlar
				var q := Vector3.ZERO if k == 6 else Vector3([1, -1, 0, 0, 0, 0][k], [0, 0, 1, -1, 0, 0][k], [0, 0, 0, 0, 1, -1][k]) * 0.030
				o.torna(_t(q), [[0.0, -0.030], [0.017, -0.025], [0.027, -0.013], [0.030, 0.0], [0.027, 0.013], [0.017, 0.025], [0.0, 0.030]], Color("d8482e") if k % 2 else Color("6ab8e8"), 14, "parlak")
	o.kur(r)


## Kursun içinde kalan en uzun ışın: kök noktasından u yönünde yarıçapı r olan çembere uzaklık
static func _kurs(k: Vector3, u: Vector3, r: float) -> float:
	var b := k.x * u.x + k.y * u.y
	return -b + sqrt(maxf(0.0, b * b - (k.x * k.x + k.y * k.y - r * r)))


## Necmi'nin elindeki ince belli: tabak kökte; kaşık ayrı düğüm (Bureau döndürür)
static func necmi_bardak(k: Node3D) -> Node3D:
	var o := Ofis.new()
	o.torna(Transform3D.IDENTITY, [[0.0, 0.001], [0.03, 0.001], [0.052, 0.009], [0.054, 0.012], [0.03, 0.006], [0.0, 0.006]], Color("f2eee6"), 24, "parlak")
	o.torna(Transform3D.IDENTITY, [[0.0, 0.0125], [0.0205, 0.0125], [0.0248, 0.024], [0.0225, 0.034], [0.0178, 0.045], [0.0198, 0.056], [0.0236, 0.070], [0.0, 0.070]], Color("8a260c"), 24, "parlak")
	o.torna(Transform3D.IDENTITY, [[0.0, 0.0065], [0.0215, 0.0065], [0.0225, 0.009], [0.0208, 0.0125]], Color("e6e2dc"), 20, "parlak")
	o.torna(Transform3D.IDENTITY, [[0.0238, 0.070], [0.0272, 0.0885], [0.0266, 0.0892], [0.0230, 0.071]], Color(0.94, 0.97, 1.0, 0.34), 24, "cam")
	o.kur(k)
	var ks := Node3D.new()
	ks.name = "Kasik"
	k.add_child(ks)
	var c := Ofis.new()
	c.boru(Vector3(0, 0.030, 0), Vector3(-0.022, 0.135, 0.0), 0.0022, Color("c8ccd2"), "parlak", 6)
	c.kur(ks)
	return ks
