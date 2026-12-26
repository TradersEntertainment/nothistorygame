extends RefCounted
## Donanma ustası: ayrıntılı demirli kadırga, gemi feneri, küçük kayık ve bunları tek çizimde çoğaltan filo.
## 17, 17o ve 19'daki demirli gemiler güvertesiz boş gövdeydi, fenerleri havada parlayan küreydi, kıyı kayıkları kutuydu.
## class_name YOK: preload kullan.

const Gemi := preload("res://scripts/level/gemi.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")


# ---------------------------------------------------------------- ağ parçaları

## Uzun kenarları pahlı kiriş (boyu xf'in z ekseninde); ag: Gemi.Ag
static func kutu(ag, xf: Transform3D, boy: Vector3, renk: Color, pah := 0.012) -> void:
	var a := boy.x * 0.5
	var b := boy.y * 0.5
	var p := minf(pah, minf(a, b) * 0.6)
	var l := [Vector2(-a + p, b), Vector2(a - p, b), Vector2(a, b - p), Vector2(a, -b + p), Vector2(a - p, -b), Vector2(-a + p, -b), Vector2(-a, -b + p), Vector2(-a, b - p)]
	var z := boy.z * 0.5
	for i in 8:
		var q: Vector2 = l[i]
		var r: Vector2 = l[(i + 1) % 8]
		var d := (r - q).normalized()
		var nn := (xf.basis * Vector3(-d.y, d.x, 0)).normalized()
		var pr := i % 2 == 1
		ag.dort(xf * Vector3(q.x, q.y, -z), xf * Vector3(r.x, r.y, -z), xf * Vector3(r.x, r.y, z), xf * Vector3(q.x, q.y, z), nn, renk.lightened(0.1) if pr else renk, Vector2(q.distance_to(r) * 1.4, boy.z / 1.3))
	for s: float in [-1.0, 1.0]:
		var nn := (xf.basis * Vector3(0, 0, s)).normalized()
		for t: Array in [[0, 1, 2, 7], [7, 2, 3, 6], [6, 3, 4, 5]]:
			var k: Array = []
			for i: int in t:
				k.append(xf * Vector3((l[i] as Vector2).x, (l[i] as Vector2).y, s * z))
			ag.dort(k[0], k[1], k[2], k[3], nn, renk.darkened(0.12), Vector2(0.2, 0.05))


## Döndürülmüş biçim: profil [Vector2(yarıçap, y), …] aşağıdan yukarı
static func torna(ag, xf: Transform3D, profil: Array, renk: Color, seg := 10, renkler: Array = []) -> void:
	for j in profil.size() - 1:
		var p: Vector2 = profil[j]
		var q: Vector2 = profil[j + 1]
		var e := q - p
		if e.length() < 0.0001:
			continue
		var ny := -e.x / e.length()
		var nr := e.y / e.length()
		var ilk: int = ag.v.size()
		for r in 2:
			var pr: Vector2 = p if r == 0 else q
			for i in seg + 1:
				var an := TAU * i / seg
				ag.v.append(xf * Vector3(sin(an) * pr.x, pr.y, cos(an) * pr.x))
				ag.n.append((xf.basis * Vector3(sin(an) * nr, ny, cos(an) * nr)).normalized())
				ag.c.append(renkler[j + r] if renkler.size() > j + r else renk)
				ag.u.append(Vector2(float(i) / seg, pr.y))
		ag.izgara(ilk, 2, seg + 1, true)


## a'dan b'ye silindir (sırık, halat, mil)
static func silindir(ag, a: Vector3, b: Vector3, r0: float, r1: float, renk: Color, seg := 8) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.UP).normalized()
	var z := x.cross(y)
	var ilk: int = ag.v.size()
	for j in 2:
		for i in seg + 1:
			var an := TAU * i / seg
			var d := x * cos(an) + z * sin(an)
			ag.v.append((a if j == 0 else b) + d * (r0 if j == 0 else r1))
			ag.n.append(d)
			ag.c.append(renk)
			ag.u.append(Vector2(float(i) / seg * 0.6, j * a.distance_to(b) / 1.3))
	ag.izgara(ilk, 2, seg + 1, false)      # ön yüz dışarı (tersti: ışık alttan vuruyor gibiydi)
	for s in 2:
		var m := a if s == 0 else b
		var nn := -y if s == 0 else y
		var rr := r0 if s == 0 else r1
		if rr < 0.02:
			continue
		for i in range(0, seg, 2):
			var q: Array = [m]
			for k in 3:
				var an := TAU * (i + k) / seg
				q.append(m + (x * cos(an) + z * sin(an)) * rr)
			ag.dort(q[0], q[1], q[2], q[3], nn, renk.darkened(0.2), Vector2(0.1, 0.1))


## Sarkan halat (a'dan b'ye, ortası sarkik kadar aşağıda)
static func halat(ag, a: Vector3, b: Vector3, sarkik: float, r: float, renk: Color, parca := 8) -> void:
	var o := a
	for k in range(1, parca + 1):
		var t := float(k) / parca
		var p := a.lerp(b, t) - Vector3(0, sarkik * 4.0 * t * (1.0 - t), 0)
		silindir(ag, o, p, r, r, renk, 6)
		o = p


# ---------------------------------------------------------------- fener

static var _demir_ag: ArrayMesh
static var _cam_ag: ArrayMesh
static var _demir_m: StandardMaterial3D
static var _cam_m: Dictionary = {}


static func demir_mat() -> StandardMaterial3D:
	if _demir_m == null:
		_demir_m = StandardMaterial3D.new()
		_demir_m.vertex_color_use_as_albedo = true
		_demir_m.vertex_color_is_srgb = true
		_demir_m.roughness = 0.55
		_demir_m.metallic = 0.35
		_demir_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _demir_m


static func _cam_mat(yanik: bool) -> StandardMaterial3D:
	if not _cam_m.has(yanik):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if yanik:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		else:
			m.albedo_color = Color(0.36, 0.33, 0.3)
			m.roughness = 0.3
		_cam_m[yanik] = m
	return _cam_m[yanik]


## Gemi feneri: demir taban, altı çubuklu kafes, boynuz levhanın ardında yanan yağ kandili, bacalı külah, halka.
## pos: tabanın altı; r: gövde yarıçapı (0,14 iyi); hale: çevresindeki ışık bulutu (0: yok)
static func fener(parent: Node3D, pos: Vector3, r := 0.14, yanik := true, hale := 1.0) -> Node3D:
	if _demir_ag == null:
		var ag := Gemi.Ag.new()
		var I := Transform3D.IDENTITY
		var dm := Color("3a3530")
		torna(ag, I, [Vector2(0.0, 0.0), Vector2(1.12, 0.0), Vector2(1.16, 0.12), Vector2(1.0, 0.24), Vector2(0.9, 0.3)], dm, 12)
		torna(ag, I, [Vector2(0.92, 2.5), Vector2(1.24, 2.46), Vector2(1.2, 2.6), Vector2(0.62, 3.06), Vector2(0.36, 3.14), Vector2(0.36, 3.42), Vector2(0.5, 3.46), Vector2(0.3, 3.66), Vector2(0.06, 3.74)], dm.lightened(0.05), 12)
		for i in 6:
			var an := TAU * i / 6.0
			var d := Vector3(sin(an), 0, cos(an)) * 0.98
			silindir(ag, d + Vector3(0, 0.2, 0), d + Vector3(0, 2.5, 0), 0.055, 0.055, dm.darkened(0.15), 6)
		torna(ag, I, [Vector2(1.0, 1.3), Vector2(1.05, 1.34), Vector2(1.05, 1.42), Vector2(1.0, 1.46)], dm.darkened(0.1), 12)
		var o := Vector3(0, 4.0, 0)
		for i in 8:
			var a0 := TAU * i / 8.0
			var a1 := TAU * (i + 1) / 8.0
			silindir(ag, o + Vector3(cos(a0), sin(a0), 0) * 0.3, o + Vector3(cos(a1), sin(a1), 0) * 0.3, 0.05, 0.05, dm, 5)
		_demir_ag = ag.bitir()
		var cg := Gemi.Ag.new()
		var pr: Array = []
		var rk: Array = []
		for k in 9:
			var t := k / 8.0
			pr.append(Vector2(0.9, lerpf(0.26, 2.5, t)))
			var s := exp(-pow((t - 0.36) / 0.3, 2.0))
			rk.append(Color("b8541a").lerp(Color("ffd98a"), s))
		torna(cg, I, pr, Color.WHITE, 12, rk)
		_cam_ag = cg.bitir()
	var g := Node3D.new()
	g.name = "Fener"
	g.set_meta("asili_fener", true)      # Night.mesaleler gündüz söndürür
	g.position = pos
	parent.add_child(g)
	var d1 := MeshInstance3D.new()
	d1.name = "Demir"
	d1.mesh = _demir_ag
	d1.material_override = demir_mat()
	d1.scale = Vector3.ONE * r
	g.add_child(d1)
	var c1 := MeshInstance3D.new()
	c1.name = "Cam"
	c1.mesh = _cam_ag
	c1.material_override = _cam_mat(yanik)
	c1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c1.scale = Vector3.ONE * r
	g.add_child(c1)
	if yanik and hale > 0.0:
		Flame.tongue(g, Vector3(0, r * 0.62, 0), r * 0.55, r * 1.3, 1.5)
		Flame.glow(g, Vector3(0, r * 1.2, 0), r * 7.0 * hale, 0.45)
	for m: Node in g.get_children():
		m.set_meta("no_walk", true)
	return g


# ---------------------------------------------------------------- kadırga

## 17/17o donanmasının gövdesi (18 m × 3,4 m); kıç +z
const KADIRGA_KS := [
	{"z": -9.0, "w": 0.06, "top": 2.3, "bottom": 1.4},
	{"z": -6.0, "w": 1.3, "top": 1.9, "bottom": 0.3},
	{"z": 0.0, "w": 1.7, "top": 1.85, "bottom": 0.2},
	{"z": 5.0, "w": 1.4, "top": 2.0, "bottom": 0.3},
	{"z": 7.0, "w": 0.8, "top": 2.7, "bottom": 0.42},
]
const KADIRGA_GUVERTE := 1.32


## Demirli kadırga: güverte tahtaları, orta geçit, on çift oturak, içeri alınmış kürekler, sarılı yelken, çarmıh, kıçta
## çizgili bez tente, mahmuz, demir halatı. opt: renk, bant, tente, serit, kurek (true), tohum, direk (9.0)
static func kadirga(g: Node3D, opt := {}) -> void:
	var ks: Array = opt.get("ks", KADIRGA_KS)
	var dy: float = opt.get("dy", KADIRGA_GUVERTE)
	var th := int(opt.get("tohum", 1))
	var rn := RandomNumberGenerator.new()
	rn.seed = 7100 + th
	var renk: Color = opt.get("renk", Color("3a2a1c"))
	g.add_child(LowPoly.hull(ks, renk, opt.get("bant", Color("7e2420")), 1.78))
	var ag := Gemi.Ag.new()
	var tahta := Color("8a6b46")
	# Güverte: boyuna tahtalar, gövdenin içine göre kesilir
	for k in range(-6, 7):
		var x := k * 0.25
		var a := INF
		var b := -INF
		var zz := -7.6
		while zz <= 6.4:
			if Gemi.en(ks, dy, zz) - 0.08 >= absf(x) + 0.1:
				a = minf(a, zz)
				b = maxf(b, zz)
			zz += 0.1
		if b - a < 0.4:
			continue
		var p := a
		while p < b - 0.02:
			var boy := minf(rn.randf_range(2.6, 4.6), b - p)
			if b - p - boy < 0.8:
				boy = b - p
			var cc := tahta.darkened(rn.randf_range(0.02, 0.24))
			ag.dort(Vector3(x - 0.12, dy, p), Vector3(x + 0.12, dy, p), Vector3(x + 0.12, dy, p + boy - 0.015), Vector3(x - 0.12, dy, p + boy - 0.015), Vector3.UP, cc, Vector2(0.24, boy / 1.3))
			p += boy
	# Orta geçit (corsia): baştan kıça iki yanı tahtalı yürüme yolu
	kutu(ag, Transform3D(Basis(), Vector3(0, dy + 0.26, -1.0)), Vector3(0.56, 0.07, 9.4), tahta.lightened(0.06))
	for sx: float in [-1.0, 1.0]:
		kutu(ag, Transform3D(Basis(), Vector3(sx * 0.26, dy + 0.12, -1.0)), Vector3(0.05, 0.24, 9.4), tahta.darkened(0.25))
	# Oturaklar ve ayak basamakları
	for i in 10:
		var z := -5.4 + i * 0.95
		var e := Gemi.en(ks, dy + 0.4, z) - 0.1
		for sx: float in [-1.0, 1.0]:
			var ic := 0.32
			var bx := Basis(Vector3.UP, sx * PI * 0.5 + sx * 0.12)
			kutu(ag, Transform3D(bx, Vector3(sx * (ic + e) * 0.5, dy + 0.4, z)), Vector3(0.24, 0.06, e - ic + 0.1), tahta.darkened(rn.randf_range(0.0, 0.2)), 0.015)
			kutu(ag, Transform3D(Basis(), Vector3(sx * (ic + (e - ic) * 0.5), dy + 0.2, z)), Vector3(0.05, 0.38, 0.2), tahta.darkened(0.3))
	# Küpeştede ıskarmozlar
	for i in 10:
		var z := -5.1 + i * 0.95
		var k3 := Gemi.kesit_al(ks, z)
		for sx: float in [-1.0, 1.0]:
			silindir(ag, Vector3(sx * k3.x, k3.y - 0.05, z), Vector3(sx * k3.x, k3.y + 0.16, z), 0.022, 0.018, renk.lightened(0.18), 6)
	# Mahmuz: başta ileri uzanan, ucu demirli burun
	silindir(ag, Vector3(0, 1.75, -8.4), Vector3(0, 2.05, -11.0), 0.13, 0.06, renk.lightened(0.1), 8)
	silindir(ag, Vector3(0, 2.04, -10.9), Vector3(0, 2.1, -11.35), 0.075, 0.02, Color("4a4642"), 8)
	# Kıç köşkünün döşemesi ve parmaklığı
	kutu(ag, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, dy + 0.52, 5.4)), Vector3(2.0, 0.07, 2.05), tahta.lightened(0.04))
	# Dümen ve yekesi
	# (gövdeye menteşeli: üstte ince boyun, suda genişleyen iki tahtalı pala, demir kuşaklar; suda sallanan tek düz tahtaydı)
	kutu(ag, Transform3D(Basis(), Vector3(0, 1.9, 7.2)), Vector3(0.1, 1.5, 0.3), renk.lightened(0.05))
	kutu(ag, Transform3D(Basis(Vector3.RIGHT, 0.05), Vector3(0, 0.5, 7.24)), Vector3(0.11, 1.6, 0.36), renk.lightened(0.02))
	kutu(ag, Transform3D(Basis(Vector3.RIGHT, -0.09), Vector3(0, 0.36, 7.52)), Vector3(0.09, 1.3, 0.28), renk.lightened(0.08))
	for dy2: float in [0.05, 0.75, 1.55, 2.3]:
		kutu(ag, Transform3D(Basis(), Vector3(0, dy2, 7.2 if dy2 > 1.0 else 7.3)), Vector3(0.14, 0.06, 0.42 if dy2 > 1.0 else 0.62), Color("3a3733"), 0.01)
	silindir(ag, Vector3(0, 2.58, 7.25), Vector3(0, 2.7, 6.1), 0.045, 0.032, tahta.darkened(0.2), 7)
	# Çapa halatı: başüstünden suya
	halat(ag, Vector3(0.35, 2.05, -7.9), Vector3(1.3, -0.1, -13.6), 0.35, 0.035, Color("8a7a5c"), 8)
	# Roda edilmiş halat, su fıçısı yerine kıçta sandık
	for k in 4:
		torna(ag, Transform3D(Basis(), Vector3(-0.55, dy + 0.02 + k * 0.05, -6.2)), [Vector2(0.2, 0.0), Vector2(0.26, 0.01), Vector2(0.27, 0.04), Vector2(0.2, 0.05)], Color("9a8a68").darkened(k * 0.04), 12)
	Gemi._koy(g, ag, Gemi._iki_yuz(), "Donanim")
	# İçeri alınmış kürekler: sapı orta geçidin üstünde, boyuna gerili halata bağlı, palası küpeştenin dışında yukarıda
	if opt.get("kurek", true):
		var l: Array = []
		for i in 10:
			var z := -5.1 + i * 0.95
			var k3 := Gemi.kesit_al(ks, z)
			for sx: float in [-1.0, 1.0]:
				var ic := Vector3(sx * 0.2, dy + 0.335, z + 0.05)
				var el := Vector3(sx * k3.x, k3.y + 0.1, z + 0.02)
				var yon := (el - ic).normalized()
				l.append([ic, el + yon * rn.randf_range(1.75, 2.0) + Vector3(0, 0.12 + 0.1 * sin(i * 2.1 + sx), 0.2)])
		Gemi.kurekler(g, l)
		var bag := Gemi.Ag.new()
		for sx: float in [-1.0, 1.0]:
			halat(bag, Vector3(sx * 0.225, dy + 0.385, -5.45), Vector3(sx * 0.225, dy + 0.385, 3.6), 0.0, 0.013, Color("75654a"), 3)
			for q: Array in l:
				if signf((q[0] as Vector3).x) == sx:
					var yon := ((q[1] as Vector3) - (q[0] as Vector3)).normalized()
					var bx := yon.cross(Vector3.BACK).normalized()
					torna(bag, Transform3D(Basis(bx, yon, bx.cross(yon)), (q[0] as Vector3) + yon * 0.03), [Vector2(0.036, -0.03), Vector2(0.052, -0.022), Vector2(0.044, 0.0), Vector2(0.052, 0.022), Vector2(0.036, 0.03)], Color("75654a"), 7)
		Gemi._koy(g, bag, Gemi._iki_yuz(), "KurekHalati")
	Gemi.latin_takim(g, ks, Vector3(0, dy, -1.5), float(opt.get("direk", 9.0)), {"acik": opt.get("acik", false), "bayrak": opt.get("bayrak"), "hilal": opt.get("hilal", true)})
	# Kıç tentesi: kasnaklı, çizgili bez tonoz, saçakları sarkar
	var bez: Color = opt.get("tente", Color("8c2a28"))
	var serit: Color = opt.get("serit", Color("c8a860"))
	var bz := Gemi.Ag.new()
	var Z0 := 4.1
	var Z1 := 6.7
	var NZ := 10
	var NA := 14
	for r in NZ + 1:
		var t := float(r) / NZ
		var z := lerpf(Z0, Z1, t)
		var w := lerpf(1.28, 0.86, t * t)
		var sark := 0.05 * absf(sin(t * PI * 3.0))
		for s in NA + 1:
			var an := PI * s / NA
			var uc := s == 0 or s == NA
			var y := dy + 1.55 + sin(an) * 0.85 - sark - (0.22 + 0.05 * sin(r * 2.6) if uc else 0.0)
			bz.v.append(Vector3(-cos(an) * w, y, z))
			bz.n.append(Vector3(-cos(an) * 0.85, sin(an) * w, 0).normalized())
			var cc := serit if r % 5 == 0 else bez
			if s <= 1 or s >= NA - 1:
				cc = serit
			bz.c.append(cc.darkened(0.05 + 0.12 * absf(sin(t * PI * 3.0))))
			bz.u.append(Vector2(s * 0.2, t * 2.8))
	bz.izgara(0, NZ + 1, NA + 1, true)
	Gemi._koy(g, bz, Mutfak.bez_mat(), "Tente")
	var kas := Gemi.Ag.new()
	for z: float in [Z0 + 0.05, (Z0 + Z1) * 0.5, Z1 - 0.05]:
		var t := (z - Z0) / (Z1 - Z0)
		var w := lerpf(1.28, 0.86, t * t) - 0.03
		for sx: float in [-1.0, 1.0]:
			silindir(kas, Vector3(sx * w * 0.97, dy + 0.4, z), Vector3(sx * w, dy + 1.56, z), 0.028, 0.026, Color("5a4028"), 6)
	Gemi._koy(g, kas, Gemi._iki_yuz(), "Kasnak")


# ---------------------------------------------------------------- küçük kayık

const KAYIK_KS := [
	{"z": -2.35, "w": 0.05, "top": 0.92, "bottom": 0.34},
	{"z": -1.35, "w": 0.55, "top": 0.72, "bottom": -0.08},
	{"z": 0.2, "w": 0.76, "top": 0.64, "bottom": -0.16},
	{"z": 1.6, "w": 0.6, "top": 0.72, "bottom": -0.08},
	{"z": 2.15, "w": 0.4, "top": 0.86, "bottom": 0.16},
]


## Kıyı kayığı (4,5 m; başı -z): kaplama tahtalı gövde, dip tahtaları, üç oturak, içine yatırılmış iki kürek, roda halat, kova.
## opt: kurek (true), esya (true), tohum
static func kayik(parent: Node3D, pos: Vector3, yaw := 0.0, k := 1.0, renk := Color("5a4028"), bant := Color("7a5a34"), opt := {}) -> Node3D:
	var g := Node3D.new()
	g.name = "Kayik"
	g.position = pos
	g.rotation.y = yaw
	g.scale = Vector3.ONE * k
	parent.add_child(g)
	kayik_ic(g, renk, bant, opt)
	return g


static func kayik_ic(g: Node3D, renk: Color, bant: Color, opt := {}) -> void:
	var ks: Array = KAYIK_KS
	var th := int(opt.get("tohum", 1))
	g.add_child(LowPoly.hull(ks, renk, bant, 0.55))
	var ag := Gemi.Ag.new()
	var ta := renk.lightened(0.16)
	for x: float in [-0.3, -0.1, 0.1, 0.3]:
		kutu(ag, Transform3D(Basis(), Vector3(x, 0.09, 0.1)), Vector3(0.185, 0.03, 2.6 - absf(x) * 1.6), ta.darkened(0.12 + 0.08 * sin(x * 30.0 + th)))
	for z: float in [-1.0, 0.25, 1.4]:
		var oy := float(opt.get("oturak_y", 0.44)) if z == 0.25 else 0.44      # kürekçinin oturağı: üstü tabanından 0,32 m yukarıda
		var e := Gemi.en(ks, oy, z) - 0.02
		kutu(ag, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, oy, z)), Vector3(0.24, 0.045, e * 2.0), ta.darkened(0.05 * absf(z)))
		kutu(ag, Transform3D(Basis(), Vector3(0, (oy + 0.08) * 0.5, z)), Vector3(0.05, oy - 0.12, 0.16), ta.darkened(0.3))
	for sx: float in [-1.0, 1.0]:
		var k3 := Gemi.kesit_al(ks, 0.6)
		silindir(ag, Vector3(sx * k3.x, k3.y - 0.04, 0.6), Vector3(sx * k3.x, k3.y + 0.13, 0.6), 0.02, 0.016, ta.darkened(0.2), 6)
	if opt.get("esya", true):
		for j in 3:
			torna(ag, Transform3D(Basis(), Vector3(0.08, 0.12 + j * 0.045, -1.45)), [Vector2(0.13, 0.0), Vector2(0.18, 0.008), Vector2(0.19, 0.035), Vector2(0.13, 0.045)], Color("a08e68").darkened(j * 0.05), 12)
		torna(ag, Transform3D(Basis(Vector3(0, 0, 1), 0.12), Vector3(-0.28, 0.11, 0.75)), [Vector2(0.0, 0.01), Vector2(0.105, 0.01), Vector2(0.13, 0.24), Vector2(0.115, 0.24), Vector2(0.095, 0.03)], ta.darkened(0.15), 10)
	Gemi._koy(g, ag, Gemi._iki_yuz(), "KayikIci")
	if opt.get("kurek", true):
		Gemi.kurekler(g, [[Vector3(-0.22, 0.52, 1.75), Vector3(-0.3, 0.6, -1.35)], [Vector3(0.3, 0.52, 1.6), Vector3(0.2, 0.6, -1.5)]], 0.028, Color("9a7a50"))


# ---------------------------------------------------------------- filo

## Örnek gemiyi (yap: Callable(Node3D)) bir kez kurar, her parçasını yerler'deki [Transform3D] sayısınca örnekli tek çizime
## çevirir: N ayrıntılı gemi, bir geminin çizim sayısı. Işık, çarpışma ve betikli düğümler kopyalanmaz.
## kalip: verilirse örnek yalnız ilk istekte kurulur, sonraki filolar aynı ağları paylaşır
static var _kalip := {}

static func filo(parent: Node3D, yerler: Array, yap: Callable, ad := "Filo", kalip := "") -> Node3D:
	var kok := Node3D.new()
	kok.name = ad
	parent.add_child(kok)
	if yerler.is_empty():
		return kok
	var parca: Array = []
	if kalip != "" and _kalip.has(kalip):
		parca = _kalip[kalip]
	else:
		parca = _parcala(kok, yap)
		if kalip != "":
			_kalip[kalip] = parca
	for q: Array in parca:
		var ic: Array = q[2]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = q[0]
		mm.instance_count = ic.size() * yerler.size()
		var k := 0
		for y: Transform3D in yerler:
			for i in ic.size():
				mm.set_instance_transform(k, y * (ic[i] as Transform3D))
				mm.set_instance_color(k, q[3][i])
				k += 1
		var mi := MultiMeshInstance3D.new()
		mi.name = q[4]
		mi.multimesh = mm
		mi.material_override = q[1]
		mi.cast_shadow = q[5]
		mi.set_meta("no_walk", true)
		mi.set_meta("birlesik", true)
		kok.add_child(mi)
	return kok


## Gemi gövdelerinin görünmez katısı (filo ve gemi_kume'nin ağları no_walk: içlerinden yürünüyordu). Gemi başına gövdeyi
## izleyen üç kutu [boy, orta] (geminin yerelinde); direk ve kürekler yok. yer'lerin ölçeği boya işlenir (gövde ölçeklenmez).
const KATI := {
	"kadirga": [[Vector3(3.2, 1.5, 11.0), Vector3(0, 0.95, -0.5)], [Vector3(1.5, 1.5, 3.4), Vector3(0, 1.35, -7.5)], [Vector3(2.2, 2.1, 2.4), Vector3(0, 1.45, 6.1)]],
	"kayik": [[Vector3(1.35, 0.8, 2.9), Vector3(0, 0.3, 0.1)], [Vector3(0.7, 0.75, 0.9), Vector3(0, 0.45, -1.75)], [Vector3(0.9, 0.6, 0.5), Vector3(0, 0.5, 1.8)]],
}

static func gemi_katisi(parent: Node3D, yerler: Array, tur: String) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = "GemiKati"
	for y: Transform3D in yerler:
		var k := y.basis.get_scale()
		var d := y.basis.orthonormalized()
		for q: Array in KATI[tur]:
			var sh := BoxShape3D.new()
			sh.size = (q[0] as Vector3) * k
			var cs := CollisionShape3D.new()
			cs.shape = sh
			cs.transform = Transform3D(d, y * (q[1] as Vector3))
			b.add_child(cs)
	parent.add_child(b)
	return b


## Örneği kurup parçalarına ayırır: [ağ, malzeme, [Transform3D], [Color], ad, gölge]
static func _parcala(kok: Node3D, yap: Callable) -> Array:
	var son: Array = []
	var or_ := Node3D.new()
	kok.add_child(or_)
	yap.call(or_)
	var ters := or_.global_transform.affine_inverse()
	for n: Node in or_.find_children("*", "GeometryInstance3D", true, false):
		var ag: Mesh = null
		var ic: Array = []
		var renk: Array = []
		var yerel := ters * (n as Node3D).global_transform
		if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh:
			var mm0 := (n as MultiMeshInstance3D).multimesh
			ag = mm0.mesh
			var say := mm0.instance_count if mm0.visible_instance_count < 0 else mm0.visible_instance_count
			for i in say:
				ic.append(yerel * mm0.get_instance_transform(i))
				renk.append(mm0.get_instance_color(i) if mm0.use_colors else Color.WHITE)
		elif n is MeshInstance3D:
			ag = (n as MeshInstance3D).mesh
			ic.append(yerel)
			renk.append(Color.WHITE)
		if ag == null or not (n as Node3D).visible:
			continue
		var mal: Material = (n as GeometryInstance3D).material_override
		if mal == null and n is MeshInstance3D and (n as MeshInstance3D).get_surface_override_material_count() > 0:
			mal = (n as MeshInstance3D).get_surface_override_material(0)
		son.append([ag, mal, ic, renk, String(n.name), (n as GeometryInstance3D).cast_shadow])
	kok.remove_child(or_)
	or_.free()
	return son


## Hazır gemi türleri (uzak filolar, limanlar): "osm" demirli kadırga, "osm2" öteki renk, "osm_yelken" yelkeni açık,
## "venedik_yelken", "koka" (haçlı kare yelkenli yüksek bordalı Ceneviz gemisi), "kayik", "kayik_kurek" (kürekleri suda)
static func gemiler(parent: Node3D, yerler: Array, tur: String) -> Node3D:
	return filo(parent, yerler, func(g: Node3D) -> void: _tur(g, tur), "Gemi_" + tur, tur)


## Gövdenin üçte birinden çoğu suyun (yerel y 0) altında: kıç 0,7 m, baş 1,2 m havada duruyor, nef suya değmeden asılı görünüyordu
const KOKA_KS := [
	{"z": -10.4, "w": 0.35, "top": 5.6, "bottom": -0.1},
	{"z": -8.6, "w": 1.9, "top": 4.7, "bottom": -1.3},
	{"z": -4.5, "w": 2.9, "top": 3.5, "bottom": -1.9},
	{"z": 1.0, "w": 3.1, "top": 3.2, "bottom": -2.0},
	{"z": 6.0, "w": 2.8, "top": 3.9, "bottom": -1.8},
	{"z": 9.6, "w": 2.0, "top": 5.6, "bottom": -1.1},
]


static func _tur(g: Node3D, tur: String) -> void:
	match tur:
		"osm":
			kadirga(g, {"tohum": 3, "bayrak": Color("b3262d")})
		"osm2":
			kadirga(g, {"tohum": 8, "renk": Color("46321f"), "bant": Color("2f4f58"), "tente": Color("3a5a4a"), "bayrak": Color("b3262d")})
		"osm_yelken":
			kadirga(g, {"tohum": 5, "acik": true, "bayrak": Color("c8262f")})
		"venedik_yelken":
			kadirga(g, {"tohum": 6, "acik": true, "renk": Color("4a3a2a"), "bant": Color("a08038"), "tente": Color("7a2a2a"), "serit": Color("d8c8a0"), "bayrak": Color("7a2a2a"), "hilal": false})
		"koka":
			nao(g, KOKA_KS, 2.4, {"renk": Color("4a3524"), "bant": Color("8a6a34"), "bant_y": 2.9, "direk": 0.8, "acik": true, "kasara": true})
			su_izi(g, INF)
		"koka_demirli", "koka_venedik":      # zincirin ardında, iskelede yatan nef: yelkenleri sarılı, direğinde sancağı
			var vn := tur == "koka_venedik"
			nao(g, KOKA_KS, 2.4, {"renk": Color("503826") if vn else Color("43301f"), "bant": Color("a8842e") if vn else Color("8a2a24"), "bant_y": 2.9, "direk": 0.8, "kasara": true})
			su_izi(g, INF)
			var ds := Vector3(0, 18.7, -1.4)
			if vn:
				venedik_sancagi(g, ds, Vector3.BACK, 2.6, 1.5)
			else:
				preload("res://scripts/world/ist/kumas.gd").bayrak(g, ds, Vector3.BACK, 2.6, 1.5, Color("ece6d8"), [[0.0, 0.41, 1.0, 0.59, Color("b02028")], [0.42, 0.0, 0.56, 1.0, Color("b02028")]], 16, "Sancak", 0.0, false)
		"kayik":
			kayik_ic(g, Color("5a4028"), Color("7a5a34"), {"tohum": 4})
			su_izi(g, INF)
		"kayik_kurek":
			kayik_ic(g, Color("4a3422"), Color("6a4a2c"), {"tohum": 9, "kurek": false, "oturak_y": 0.4})
			su_izi(g, INF)
			Gemi.kurekler(g, [[Vector3(-0.2, 0.95, 0.78), Vector3(-2.2, 0.0, 0.2)], [Vector3(0.2, 0.95, 0.78), Vector3(2.2, 0.0, 0.2)]], 0.03, Color("9a7a50"))


## Aynı güvertede özdeş kopya olmasın (hepsi tek "osm_isci" modeliydi)
const TAYFA_MODEL := ["osmanli_isci", "azap3a", "azap3c", "deveci", "azap3b"]
const LATIN_MODEL := ["venedik_denizci", "latin_halk_1", "balikci", "latin_halk_2"]


## HIZ: gizli duran geminin tayfası (gemi: görünürlüğü sonradan açılacak kök) görünene dek işlenmez: kişiler görünmezken de her
## karede canlandırılıyordu. Kurulup yerleşsinler diye ilk 2 saniye işlenirler; gemi görünür olunca aynı anda uyanırlar.
## Yalnız kişiler durur (gemi düğümü ve çarpışması durmaz).
static func gizli_tayfa_uyut(gemi: Node3D) -> void:
	await gemi.get_tree().create_timer(2.0, false).timeout
	if not is_instance_valid(gemi) or not gemi.is_inside_tree():
		return
	var kisiler := gemi.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is Person or n is Soldier)
	var ayar := func() -> void:
		var mod := Node.PROCESS_MODE_INHERIT if gemi.is_visible_in_tree() else Node.PROCESS_MODE_DISABLED
		for k in kisiler:
			if is_instance_valid(k) and gemi.is_ancestor_of(k):
				(k as Node).process_mode = mod
	ayar.call()
	gemi.visibility_changed.connect(ayar)


## Yan yana oturan gemiciler ayrı ayrı adamlar olsun: sıra numarasına göre model (kurulurken, ağaca girmeden çağrılır)
static func tayfa(p: Node, i: int, latin := false) -> void:
	var l: Array = LATIN_MODEL if latin else TAYFA_MODEL
	p.set_meta("gderi_model", l[posmod(i, l.size())])


# ---------------------------------------------------------------- ada

## Ege adası: kireçtaşı yarlı, makili tepe; kıyısında açık kum/kaya şeridi ve köpük (dokuz kenarlı koniydi).
## r: yarıçap, h: tepe boyu; su düzeyi y 0
static func ada(parent: Node3D, pos: Vector3, r: float, h: float, tohum: int) -> Node3D:
	var g := Node3D.new()
	g.name = "Ada"
	g.position = pos
	parent.add_child(g)
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 1.6 / r
	nz.fractal_octaves = 4
	var uz := 1.0 + 0.5 * absf(sin(tohum * 1.7))
	var aci := tohum * 0.9
	var hf := func(x: float, z: float) -> float:
		var u := (x * cos(aci) + z * sin(aci)) / (r * uz)
		var v := (-x * sin(aci) + z * cos(aci)) / r
		var d := sqrt(u * u + v * v) + nz.get_noise_2d(x, z) * 0.32
		var ic := 1.0 - d
		if ic < 0.0:
			return maxf(ic * 14.0, -5.0)
		var yar := smoothstep(0.0, 0.09, ic) * (0.16 + 0.12 * nz.get_noise_2d(x * 2.0 + 90.0, z * 2.0))
		var tepe := pow(smoothstep(0.02, 0.95, ic), 1.15) * (0.75 + 0.5 * nz.get_noise_2d(x * 1.4 - 50.0, z * 1.4))
		return h * (yar + tepe) + nz.get_noise_2d(x * 6.0, z * 6.0) * 1.1
	var cf := func(x: float, z: float, y: float, dik: float) -> Color:
		var n := nz.get_noise_2d(x * 4.0 + 30.0, z * 4.0)
		var c := Color("6d7446").lerp(Color("9a8f60"), clampf(0.5 + n * 1.4, 0.0, 1.0))
		c = c.lerp(Color("4c5a34"), smoothstep(0.1, 0.4, nz.get_noise_2d(x * 2.2, z * 2.2 + 70.0)))
		c = c.lerp(Color("c2b496").darkened(0.12 * absf(n)), smoothstep(0.12, 0.34, dik))
		if y < 1.4:
			c = Color("cbbd98").lerp(Color("8f866e"), clampf(0.5 + n * 2.0, 0.0, 1.0))
		return c.darkened(0.45) if y < 0.25 else c
	var R := r * uz * 1.35
	var N := 56
	g.add_child(LowPoly.terrain(-R, R, -R, R, N, N, hf, cf))
	# Maki ve tek tük çam: yassı yeşil öbekler
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum * 31 + 5
	var yer: Array = []
	for k in 900:
		var x := rn.randf_range(-R, R)
		var z := rn.randf_range(-R, R)
		var y: float = hf.call(x, z)
		if y < 2.2 or nz.get_noise_2d(x * 2.2, z * 2.2 + 70.0) < rn.randf_range(-0.25, 0.25):
			continue
		var bo := rn.randf_range(1.1, 2.8)
		yer.append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3(bo * 1.3, bo, bo * 1.2)), Vector3(x, y - bo * 0.08, z)))
		if yer.size() >= 260:
			break
	# Yaprak kümeli çalılar ve sırtlarda rüzgâra yatmış fıstık çamları (köşeli yassı yeşil disklerdi, kaya üstünde "mantar")
	if not yer.is_empty():
		var rk: Array = []
		for i in yer.size():
			rk.append(Color.WHITE.darkened(rn.randf_range(0.0, 0.3)))
		var cam: Array = []
		for i in range(0, yer.size(), 14):
			var x: Transform3D = yer[i]
			cam.append(Transform3D(Basis(Vector3(0.6, 0, 0.8).normalized(), rn.randf_range(0.05, 0.16)) * Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * rn.randf_range(0.7, 1.15)), x.origin))
		for t: Array in [["cali", 0.95, yer, rk], ["cam", 6.0, cam, []]]:
			var mi: MultiMeshInstance3D = Scenery.scatter(g, Scenery.AgacKume.ag(t[0], t[1]), t[2], t[3])
			mi.name = "Maki" if t[0] == "cali" else "Cam"
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kiyi_kopugu(g, hf, R, 0.42)
	return g


# ---------------------------------------------------------------- gece ışığının sudaki yolu

const ISIK_YOLU_SH := """shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 renk : source_color = vec3(1.0, 0.62, 0.26);
uniform float guc = 0.6;
uniform float dalga = 0.16;
varying float boy;
varying float solma;
float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	// Her örnek bir ışık: konumu ışığın yeri, y ölçeği sudan yüksekliği. Şerit ışıkla göz arasında, ışığın sudaki aynasının çevresinde
	vec3 L = MODEL_MATRIX[3].xyz;
	float h = length(MODEL_MATRIX[1].xyz);
	float su = L.y - h;
	vec3 C = INV_VIEW_MATRIX[3].xyz;
	float hc = max(C.y - su, 0.4);
	vec2 yon = L.xz - C.xz;
	float D = max(length(yon), 0.1);
	yon /= D;
	float ayna = D * hc / (h + hc);
	float x0 = ayna * 0.4;
	float x1 = min(ayna * 3.2, D * 0.97);
	float x = x0 * pow(x1 / max(x0, 0.01), UV.y);      // perspektifte eşit aralık
	float en = 0.16 + 0.011 * x;
	vec3 w = vec3(C.x, 0.0, C.z) + vec3(yon.x, 0.0, yon.y) * x + vec3(-yon.y, 0.0, yon.x) * (UV.x * 2.0 - 1.0) * en * 1.8;
	float t = TIME;
	float dl = sin(w.x * 0.13 + t * 1.1) * 0.5 + sin(w.z * 0.19 - t * 0.8) * 0.35 + sin((w.x + w.z) * 0.06 + t * 0.5) * 0.6 + sin((w.x - w.z) * 0.31 + t * 1.7) * 0.15;
	w.y = su + dl * dalga * mix(0.12, 1.0, smoothstep(5.0, 28.0, x)) + 0.05 + min(x * 0.002, 0.4);
	boy = log(max(x, 0.1)) * 11.0 + L.x * 0.37 + L.z * 0.21;
	solma = exp(-D * 0.0022) * smoothstep(3.0, 12.0, D);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	float u = UV.x * 2.0 - 1.0;
	float kay = (n2(vec2(boy * 0.8, TIME * 0.9)) - 0.5) * 1.1;
	float govde = exp(-pow((u - kay) * 2.3, 2.0));
	float kirik = smoothstep(0.38, 0.7, n2(vec2(u * 0.9, boy * 1.9 - TIME * 1.3)));
	float uc = smoothstep(0.0, 0.3, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y));
	ALBEDO = renk * govde * kirik * uc * guc * solma;
}
"""

## Kıyıdaki ateşlerin, meşalelerin sudaki kırık ışık yolu (gece deniz düz lacivert levhaydı). Işık kaynağı eklemez; hepsi tek çizim.
## yerler: ışıkların yerleri (kok yereli), su_y: denizin kok yerelindeki yüksekliği
static func isik_yolu(kok: Node3D, yerler: Array, su_y: float, guc := 0.6, dalga := 0.16, renk := Color(1.0, 0.62, 0.26)) -> Node3D:
	var mi := MultiMeshInstance3D.new()
	mi.name = "IsikYolu"
	mi.set_meta("no_walk", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kok.add_child(mi)
	if yerler.is_empty():
		return mi
	var ag := Gemi.Ag.new()
	for i in 15:
		for k in 2:
			ag.v.append(Vector3(k - 0.5, 0.0, i / 14.0))
			ag.n.append(Vector3.UP)
			ag.c.append(Color.WHITE)
			ag.u.append(Vector2(k, i / 14.0))
	ag.izgara(0, 15, 2, false)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ag.bitir()
	mm.instance_count = yerler.size()
	var kutu := AABB(yerler[0], Vector3.ZERO)
	for i in yerler.size():
		var p: Vector3 = yerler[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.0, maxf(p.y - su_y, 0.3), 1.0)), p))
		kutu = kutu.expand(p)
	mi.multimesh = mm
	mi.custom_aabb = kutu.grow(300.0)
	var sh := Shader.new()
	sh.code = ISIK_YOLU_SH
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("renk", renk)
	m.set_shader_parameter("guc", guc)
	m.set_shader_parameter("dalga", dalga)
	mi.material_override = m
	return mi


# ---------------------------------------------------------------- teknenin suya oturması

const SU_IZI_SH := """shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled, diffuse_lambert;
uniform float su_y = 0.0;
uniform float kendi = 0.0;      // 1: su, teknenin kendi kökünün yüksekliğinde (örnekli filolar)
uniform float dalga = 0.2;
varying vec2 yer;
varying float uzak;
float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	// Tekne yalpalasa da iz suyun üstünde kalır: yükseklik deniz gölgelendiricisinin dalgasından
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME;
	float dl = sin(w.x * 0.13 + t * 1.1) * 0.5 + sin(w.z * 0.19 - t * 0.8) * 0.35 + sin((w.x + w.z) * 0.06 + t * 0.5) * 0.6 + sin((w.x - w.z) * 0.31 + t * 1.7) * 0.15;
	uzak = length(w.xz - INV_VIEW_MATRIX[3].xz);
	w.y = mix(su_y, MODEL_MATRIX[3].y, kendi) + dl * dalga * mix(0.12, 1.0, smoothstep(5.0, 28.0, uzak)) + 0.03 + min(uzak * 0.0015, 0.22);
	mat4 ters = inverse(MODEL_MATRIX);
	VERTEX = (ters * vec4(w, 1.0)).xyz;
	NORMAL = normalize((ters * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	yer = w.xz;
}
void fragment() {
	float v = UV.y;
	float n = n2(yer * 1.5 + vec2(TIME * 0.13, -TIME * 0.09)) * 0.55 + n2(yer * 4.3 - vec2(TIME * 0.21, 0.0)) * 0.45;
	// Gövdenin koyu yansıması: dalgalarla yarılır, dışa doğru söner
	float koyu = pow(clamp(1.0 - v, 0.0, 1.0), 1.5) * (0.42 + 0.5 * n) * 0.62;
	// Su çizgisinde kırık köpük: kimi yerde ince, kimi yerde yok
	float en = 0.05 + 0.13 * n2(yer * 0.7 + 4.0);
	float kop = (1.0 - smoothstep(en * 0.4, en, v)) * smoothstep(0.4, 0.62, n) * 0.85;
	ALPHA = max(koyu, kop);
	ALBEDO = mix(vec3(0.025, 0.05, 0.06), vec3(0.80, 0.86, 0.88), kop / max(ALPHA, 0.001) * step(0.001, kop));
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
"""
static var _iz_mat := {}
static var _iz_ag := {}

## Yüzen tekne suya oturur: gövdenin su çizgisini saran koyu yansıma ve kırık köpük (gövde denize yapıştırılmış gibi duruyordu).
## tekne: kökü su çizgisinde duran düğüm; gövdesi LowPoly.hull ile kurulmuş olmalı (değilse bir şey yapmaz). su_y: denizin dünya y'si;
## INF ise teknenin kendi kökü (örnekli filoda her teknenin yeri ayrı)
static func su_izi(tekne: Node3D, su_y := 0.0, dalga := 0.2) -> void:
	if tekne.has_node("SuIzi"):
		return
	var gv: MeshInstance3D = null
	for c in tekne.get_children():
		if c is MeshInstance3D and c.has_meta("govde_ks"):
			gv = c
			break
	if gv == null or gv.mesh == null:
		return
	var key := gv.mesh.get_instance_id()
	if not _iz_ag.has(key):
		_iz_ag[key] = _su_izi_ag(gv.mesh)
	if _iz_ag[key] == null:
		return
	var mk := "%.2f|%.2f" % [su_y, dalga]
	if not _iz_mat.has(mk):
		var sh := Shader.new()
		sh.code = SU_IZI_SH
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("su_y", su_y if is_finite(su_y) else 0.0)
		m.set_shader_parameter("kendi", 0.0 if is_finite(su_y) else 1.0)
		m.set_shader_parameter("dalga", dalga)
		_iz_mat[mk] = m
	var mi := MeshInstance3D.new()
	mi.name = "SuIzi"
	mi.mesh = _iz_ag[key]
	mi.material_override = _iz_mat[mk]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.0
	mi.visibility_range_end = 260.0
	mi.set_meta("no_walk", true)
	tekne.add_child(mi)


## Gövde ağının y = 0 düzlemini kestiği çevre ve dışına taşan kuşak (UV.y: 0 gövdede, 1 dışta)
static func _su_izi_ag(ag0: Mesh) -> ArrayMesh:
	var ar := ag0.surface_get_arrays(0)
	var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
	var zmin := INF
	var zmax := -INF
	var ust := 0.0
	var nok := PackedVector2Array()      # (z, |x|)
	for t in range(0, ix.size(), 3):
		for e in 3:
			var a := v[ix[t + e]]
			var b := v[ix[t + (e + 1) % 3]]
			if (a.y > 0.0) == (b.y > 0.0):
				continue
			var p := a.lerp(b, a.y / (a.y - b.y))
			nok.append(Vector2(p.z, absf(p.x)))
			zmin = minf(zmin, p.z)
			zmax = maxf(zmax, p.z)
	if nok.size() < 8 or zmax - zmin < 1.0:
		return null
	for p in v:
		ust = maxf(ust, p.y)
	var M := clampi(int((zmax - zmin) / 0.6), 10, 40)
	var en := PackedFloat32Array()
	en.resize(M + 1)
	var adim := (zmax - zmin) / M
	for p in nok:
		var i := clampi(roundi((p.x - zmin) / adim), 0, M)
		en[i] = maxf(en[i], p.y)
	for i in range(1, M):      # boş kalan dilim komşularından
		if en[i] <= 0.0:
			en[i] = (en[i - 1] + en[i + 1]) * 0.5
	var cev: Array = []
	for i in M + 1:
		cev.append(Vector2(en[i] if i > 0 and i < M else minf(en[i], 0.06), zmin + adim * i))
	for i in range(M, -1, -1):
		var q: Vector2 = cev[i]
		cev.append(Vector2(-q.x, q.y))
	var tas := clampf(0.8 + 0.4 * ust, 1.0, 2.8)
	var g := Gemi.Ag.new()
	var K := cev.size()
	var yol := 0.0
	for i in K + 1:
		var p: Vector2 = cev[i % K]
		var o: Vector2 = cev[(i - 1 + K) % K]
		var s: Vector2 = cev[(i + 1) % K]
		var yn := (s - o).normalized()
		var dis := Vector2(yn.y, -yn.x)
		if i > 0:
			yol += p.distance_to(o)
		for k in 5:
			var d: Vector2 = p + dis * float([-0.25, 0.0, tas * 0.2, tas * 0.5, tas][k])
			g.v.append(Vector3(d.x, 0.0, d.y))
			g.n.append(Vector3.UP)
			g.c.append(Color.WHITE)
			g.u.append(Vector2(yol, [0.0, 0.0, 0.2, 0.5, 1.0][k]))
	g.izgara(0, K + 1, 5, false)
	return g.bitir()


## Haliç zincirinin kütük hattı: kaba yontulmuş, ıslanmış koyu kütükler (boyları, eğimleri ayrı), her birinde iki demir kuşak,
## üstlerinden geçen iri baklalı zincir, aralarda suya sarkar. secim: hangi kütükler (sıra → bool); düz pembe silindirlerdi.
static func zincir_hatti(parent: Node3D, a: Vector3, b: Vector3, n: int, secim: Callable, ad := "ZincirHatti") -> Node3D:
	var g := Node3D.new()
	g.name = ad
	parent.add_child(g)
	var yon := (b - a).normalized()
	var kut: Array = []
	var ag := Gemi.Ag.new()
	var xf: Array = []
	var onceki := Vector3.INF
	var sayac := 0
	for k in n:
		var kim := fposmod(sin(k * 12.9898) * 43758.5453, 1.0)      # sıradan bağımsız: ayrı kurulan parçalar birbirini tutar
		var kim2 := fposmod(sin(k * 78.233 + 4.0) * 12543.123, 1.0)
		if not bool(secim.call(k)):
			onceki = Vector3.INF
			continue
		var p := a.lerp(b, (k + 0.5) / n) + Vector3(0, 0.06 * (kim - 0.5), 0)
		var d := yon.rotated(Vector3.UP, 0.09 * (kim2 - 0.5)).rotated(yon.cross(Vector3.UP), 0.03 * (kim - 0.5))
		var L := 2.45 + 0.25 * kim2
		var r := 0.41 + 0.08 * kim
		kut.append([p - d * L, p + d * L, r, 0.0, Color("54402c").lerp(Color("6b5a45"), kim2).darkened(0.12 * kim)])
		for s: float in [-1.0, 1.0]:      # demir kuşak ve üstünde halka
			var m := p + d * s * (1.55 + 0.2 * kim)
			silindir(ag, m - d * 0.07, m + d * 0.07, r * 1.1, r * 1.09, Color("4a3a30").lerp(Color("6e4630"), kim2 * 0.7), 14)
			silindir(ag, m - d * 0.045, m + d * 0.045, r * 1.13, r * 1.13, Color("3a322c"), 14)
			silindir(ag, m + Vector3(0, r * 1.05, 0), m + Vector3(0, r * 1.05 + 0.17, 0), 0.05, 0.05, Color("3a322c"), 6)
		var ust := Vector3(0, r * 1.09 + 0.05, 0)
		var yol: Array = [p - d * (L - 0.1) + ust, p - d * 1.5 + ust, p + d * 1.5 + ust, p + d * (L - 0.1) + ust]
		if onceki != Vector3.INF:
			var or_ := (onceki + (yol[0] as Vector3)) * 0.5
			yol.push_front(Vector3(or_.x, p.y - 0.02, or_.z))
			yol.push_front(onceki)
		onceki = yol[-1]
		for q in yol.size() - 1:
			var q0: Vector3 = yol[q]
			var q1: Vector3 = yol[q + 1]
			var z := (q1 - q0).normalized()
			var x := Vector3.UP.cross(z).normalized()
			var y := z.cross(x)
			var ns := maxi(1, int(round(q0.distance_to(q1) / 0.44)))
			for j in ns:
				var bs := Basis(x, y, z) if sayac % 2 == 0 else Basis(y, -x, z)
				xf.append(Transform3D(bs * Basis.from_scale(Vector3(1.0, 1.35, 1.65)), q0.lerp(q1, (j + 0.5) / ns)))
				sayac += 1
	if kut.is_empty():
		return g
	Mutfak.direkler(g, kut, Color("5a4632"), 371).name = "Kutukler"
	var ku: MeshInstance3D = Gemi._koy(g, ag, demir_mat(), "KutukKusagi")
	ku.visibility_range_end = 260.0
	var t := TorusMesh.new()
	t.inner_radius = 0.1
	t.outer_radius = 0.19
	t.rings = 9
	t.ring_segments = 5
	var rk: Array = []
	for i in xf.size():
		rk.append(Color("4a423b").lerp(Color("6b4a36"), fposmod(i * 0.618, 1.0) * 0.6))
	var mi: MultiMeshInstance3D = Scenery.scatter(g, t, xf, rk, demir_mat())
	mi.name = "Baklalar"
	mi.visibility_range_end = 180.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	ku.set_meta("no_walk", true)
	return g


## Kıyı köpüğü: hf'nin suyu kestiği yerde kara çevresini dolaşan, dışa doğru sönen beyaz şerit
static func kiyi_kopugu(g: Node3D, hf: Callable, R: float, y: float) -> void:
	var ag := Gemi.Ag.new()
	var N := 120
	for i in N + 1:
		var an := TAU * (i % N) / N
		var d := Vector3(sin(an), 0, cos(an))
		var lo := 0.0
		var rr := R
		while rr > lo:
			if float(hf.call(d.x * rr, d.z * rr)) > 0.1:
				break
			rr -= R * 0.01
		var gen := 2.6 + 1.6 * sin(an * 9.0) + 1.1 * sin(an * 23.0 + 1.0)
		for k in 3:
			ag.v.append(d * (rr + [-1.6, 0.6, 1.2 + gen][k]) + Vector3(0, y, 0))
			ag.n.append(Vector3.UP)
			ag.c.append(Color(0.95, 0.98, 1.0, [0.75, 0.6, 0.0][k]))
			ag.u.append(Vector2(k, i))
	ag.izgara(0, N + 1, 3, false)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	var mi: MeshInstance3D = Gemi._koy(g, ag, m, "Kopuk")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- iskele, çuval, işaret feneri

## Ahşap iskele: enine kalaslar, altta iki boyuna kiriş, yan yana kazıklar, kazık başları, çapraz payandalar, bir babaya
## sarılı halat. c: üst yüzeyin ortası, w: en (x), L: boy (z), kz: kazık çiftlerinin yerel z'leri. Çarpışması çağıranın.
static func iskele(parent: Node3D, c: Vector3, w: float, L: float, kz: Array, tohum := 1, renk := Color("8a6440")) -> Node3D:
	var g := Node3D.new()
	g.name = "Iskele"
	g.position = c
	parent.add_child(g)
	var rn := RandomNumberGenerator.new()
	rn.seed = 400 + tohum
	var l: Array = []
	var z := -L * 0.5
	while z < L * 0.5 - 0.05:
		var en := minf(rn.randf_range(0.2, 0.27), L * 0.5 - z)
		l.append([Vector3(w + rn.randf_range(-0.05, 0.09), 0.055, en - 0.014), Vector3(rn.randf_range(-0.03, 0.03), -0.028 + rn.randf_range(-0.004, 0.004), z + en * 0.5), renk.darkened(rn.randf_range(0.0, 0.26)), Vector3(0, rn.randf_range(-0.6, 0.6), 0)])
		z += en
	Mutfak.kalaslar(g, l)
	var ag := Gemi.Ag.new()
	for sx: float in [-1.0, 1.0]:
		kutu(ag, Transform3D(Basis(), Vector3(sx * w * 0.36, -0.16, 0)), Vector3(0.13, 0.2, L - 0.1), renk.darkened(0.35))
	var d: Array = []
	for k in kz.size():
		var kzz: float = kz[k]
		for sx: float in [-1.0, 1.0]:
			var x := sx * (w * 0.5 + 0.02)
			d.append([Vector3(x + rn.randf_range(-0.06, 0.06), -2.6, kzz + rn.randf_range(-0.05, 0.05)), Vector3(x, 0.28 + rn.randf_range(-0.06, 0.12), kzz), rn.randf_range(0.095, 0.12)])
		kutu(ag, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -0.34, kzz)), Vector3(0.12, 0.16, w + 0.3), renk.darkened(0.42))
		kutu(ag, Transform3D(Basis(Vector3(0, 0, 1), 0.62) * Basis(Vector3.UP, PI * 0.5), Vector3(0, -0.95, kzz + 0.1)), Vector3(0.07, 0.11, w * 1.12), renk.darkened(0.48))
	Gemi._koy(g, ag, Gemi._iki_yuz(), "IskeleAlti")
	Mutfak.direkler(g, d, renk.darkened(0.42), tohum)
	return g


static var _cuval: ArrayMesh

## Yün ve pamuk çuvalları (Barbaro: gemileri top güllesine karşı bunlarla kapladılar): dolgun, boğumlu, ipten asılı balyalar,
## tek çizim. l: [[yer, ölçek, koyuluk], …]
static func yun_cuvallari(parent: Node3D, l: Array) -> void:
	if _cuval == null:
		var ag := Gemi.Ag.new()
		var V := 16
		var U := 18
		for r in V + 1:
			for s in U + 1:
				var fi := PI * r / V
				var an := TAU * s / U
				var sy := cos(fi)
				var sr := pow(sin(fi), 0.55)
				var kb := 1.0 + 0.05 * sin(an * 5.0 + sy * 6.0) + 0.04 * sin(an * 9.0 - sy * 11.0)
				var bag := 1.0 - 0.16 * exp(-pow((absf(sy) - 0.42) / 0.07, 2.0))
				var p := Vector3(sin(an) * sr * 0.4 * kb * bag, sy * 0.62, cos(an) * sr * 0.5 * kb * bag)
				var ip := absf(absf(sy) - 0.42) < 0.05
				ag.v.append(p)
				ag.n.append(Vector3(p.x / 0.16, p.y / 0.7, p.z / 0.25).normalized())
				ag.c.append(Color("7a6a4a") if ip else Color("e6dcc4").darkened(0.1 + 0.1 * sin(an * 5.0 + sy * 6.0 + 2.0) + 0.12 * maxf(0.0, -sy)))
				ag.u.append(Vector2(float(s) / U * 2.4, float(r) / V * 1.6))
		ag.izgara(0, V + 1, U + 1, false)
		silindir(ag, Vector3(-0.1, 0.5, 0.12), Vector3(-0.42, 1.05, 0.1), 0.022, 0.022, Color("7a6a4a"), 5)
		silindir(ag, Vector3(-0.1, 0.5, -0.12), Vector3(-0.42, 1.05, -0.1), 0.022, 0.022, Color("7a6a4a"), 5)
		_cuval = ag.bitir()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _cuval
	mm.instance_count = l.size()
	for i in l.size():
		var p: Vector3 = l[i][0]
		var b := Basis(Vector3.UP, (0.0 if p.x > 0.0 else PI) + 0.12 * sin(i * 2.3)).scaled(Vector3.ONE * float(l[i][1]))
		mm.set_instance_transform(i, Transform3D(b, p))
		mm.set_instance_color(i, Color.WHITE.darkened(float(l[i][2])))
	var mi := MultiMeshInstance3D.new()
	mi.name = "YunCuvallari"
	mi.multimesh = mm
	mi.material_override = Mutfak.bez_mat(false)
	parent.add_child(mi)


## Kulede yakılan işaret ateşi: büyük kafesli fener, içinde yağ alevi ve uzaktan seçilen hale (parlayan küreydi)
static func isaret_feneri(parent: Node3D) -> void:
	fener(parent, Vector3(0, -0.9, 0), 0.5, true, 0.0)
	Flame.add(parent, Vector3(0, -0.55, 0), 0.9, 1.5, 3.4)
	Flame.glow(parent, Vector3(0, 0.1, 0), 7.5, 0.8)


# ---------------------------------------------------------------- rıhtım babası, kapı kanadı

static var _baba: ArrayMesh
static var _tas_m: StandardMaterial3D


## Rıhtım babası: yere gömülü devşirme mermer sütun parçası, halat aşındırmış boynu (düz demir silindirdi). Çarpışması çağıranın.
static func baba(parent: Node3D, pos: Vector3, r := 0.2, h := 0.72) -> void:
	if _baba == null:
		var ag := Gemi.Ag.new()
		torna(ag, Transform3D.IDENTITY, [Vector2(1.18, -0.2), Vector2(1.16, 0.06), Vector2(1.0, 0.1), Vector2(0.97, 0.4), Vector2(0.86, 0.5), Vector2(0.85, 0.62), Vector2(0.98, 0.72), Vector2(1.12, 0.8), Vector2(1.12, 0.93), Vector2(0.98, 1.0), Vector2(0.0, 1.02)],
			Color.WHITE, 16, [Color("8f897c"), Color("a39c8d"), Color("b7b0a0"), Color("b0a998"), Color("948c7c"), Color("8c8474"), Color("aaa393"), Color("bcb5a5"), Color("b3ac9b"), Color("a8a192"), Color("a29b8c")])
		for i in ag.v.size():
			var q: Vector3 = ag.v[i]
			var k := 1.0 + 0.025 * sin(q.x * 5.0 + q.y * 9.0) + 0.02 * sin(q.z * 11.0 - q.y * 6.0)
			ag.v[i] = Vector3(q.x * k, q.y, q.z * k)
		var top := {}      # aşınmış taş: keskin halkalar yumuşasın (aynı yerdeki yüzlerin normali ortalanır)
		for i in ag.v.size():
			var a := Vector3i((ag.v[i] as Vector3) * Vector3(60, 60, 60))
			top[a] = (top.get(a, Vector3.ZERO) as Vector3) + ag.n[i]
		for i in ag.v.size():
			ag.n[i] = (ag.n[i] * 0.35 + (top[Vector3i((ag.v[i] as Vector3) * Vector3(60, 60, 60))] as Vector3).normalized()).normalized()
		_baba = ag.bitir()
		_tas_m = StandardMaterial3D.new()
		_tas_m.vertex_color_use_as_albedo = true
		_tas_m.vertex_color_is_srgb = true
		_tas_m.roughness = 0.9
		var nz := FastNoiseLite.new()
		nz.frequency = 0.05
		nz.fractal_octaves = 4
		var im := nz.get_seamless_image(128, 128)
		im.convert(Image.FORMAT_RGB8)
		for y in 128:
			for x in 128:
				var v := 0.72 + 0.28 * im.get_pixel(x, y).r
				im.set_pixel(x, y, Color(v, v, v))
		im.generate_mipmaps()
		_tas_m.albedo_texture = ImageTexture.create_from_image(im)
	var mi := MeshInstance3D.new()
	mi.name = "Baba"
	mi.mesh = _baba
	mi.material_override = _tas_m
	mi.position = pos
	mi.scale = Vector3(r, h, r)
	parent.add_child(mi)


## Kapı kanadı (menteşesi kökte, sx yönüne uzanır; dış yüzü -z): dik kalaslar, arkada kuşak kirişleri ve çapraz payanda,
## önde üç dövme demir kuşak, iri başlı çiviler, halka.
static func kapi_kanadi(k: Node3D, w: float, h: float, sx: float, renk := Color("5a3e26"), halka_y := -1.0) -> void:
	var l: Array = []
	var n := maxi(4, roundi(w / 0.24))
	for i in n:
		var en := w / n
		l.append([Vector3(en - 0.012, h - 0.03 * (i % 2), 0.09), Vector3(sx * (i + 0.5) * en, h * 0.5, 0), renk.darkened(0.06 * ((i * 7) % 4))])
	for y: float in [0.18, 0.5, 0.82]:
		l.append([Vector3(w - 0.08, 0.16, 0.07), Vector3(sx * w * 0.5, h * y, 0.08), renk.darkened(0.2)])
	Mutfak.kalaslar(k, l)
	var ag := Gemi.Ag.new()
	var dm := Color("3b3836")
	for y: float in [0.15, 0.5, 0.85]:
		kutu(ag, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sx * w * 0.5, h * y, -0.055)), Vector3(0.022, 0.12, w * 0.98), dm, 0.005)
		for i in n:
			torna(ag, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(sx * (i + 0.5) * w / n, h * y, -0.066)), [Vector2(0.036, 0.0), Vector2(0.028, 0.018), Vector2(0.0, 0.03)], dm.lightened(0.08), 8)
	var o := Vector3(sx * (w - 0.2), h * 0.36 if halka_y < 0.0 else halka_y, -0.075)
	for i in 10:
		var a0 := TAU * i / 10.0
		var a1 := TAU * (i + 1) / 10.0
		silindir(ag, o + Vector3(sin(a0), cos(a0), 0) * 0.1, o + Vector3(sin(a1), cos(a1), 0) * 0.1, 0.014, 0.014, dm.lightened(0.05), 6)
	Gemi._koy(k, ag, demir_mat(), "KanatDemiri")


## Venedik sancağı: kırmızı üstünde altın kenarlı, altın kuşaklı bez (kutu levhaydı)
static func venedik_sancagi(parent: Node3D, ust: Vector3, yon: Vector3, L := 1.7, H := 1.05) -> void:
	var al := Color("c89a34")
	preload("res://scripts/world/ist/kumas.gd").bayrak(parent, ust, yon, L, H, Color("9a1f24"),
		[[0.0, 0.0, 1.0, 0.1, al], [0.0, 0.9, 1.0, 1.0, al], [0.0, 0.0, 0.07, 1.0, al], [0.34, 0.3, 0.6, 0.7, al], [0.28, 0.44, 0.7, 0.56, al]], 20, "Sancak", 0.0, false)


# ---------------------------------------------------------------- gece ışıkları (sur dibi, su)

const ISIK_SH := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float su = 0.0;      // 0: duvardaki ışık havuzu, 1: sudaki yansıma
uniform vec3 renk = vec3(1.0, 0.47, 0.15);
uniform float guc = 1.0;     // şafakta söner
uniform vec4 kara = vec4(0.0);      // w 1: xy yönünde z'den berisi kıyıdır, yansıma kuma taşmaz
varying vec2 b;
varying vec3 w;
varying float uzak;
float h21(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	b = UV;
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	uzak = 1.0;
	if (su > 0.5) {
		// Yansıma ışığın dibinden bakana doğru uzanır; en parlak yeri ışığın yüksekliğiyle gözünkinin oranında
		vec3 o = MODEL_MATRIX[3].xyz;
		vec3 k = INV_VIEW_MATRIX[3].xyz;
		float h = length(MODEL_MATRIX[1].xyz);
		vec2 y = k.xz - o.xz;
		float D = max(length(y), 0.1);
		y /= D;
		float t0 = clamp(h / (h + max(k.y - o.y, 0.6)), 0.3, 0.9);
		float t = mix(0.42, 1.3, UV.y) * t0;
		float en = 0.5 + 0.022 * D * t;
		w = vec3(o.x, o.y, o.z) + vec3(y.x, 0.0, y.y) * D * t + vec3(-y.y, 0.0, y.x) * (UV.x - 0.5) * 2.0 * en;
		uzak = smoothstep(6.0, 16.0, D);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	}
}
void fragment() {
	float tit = 0.86 + 0.14 * sin(TIME * 7.0 + floor(w.x) * 2.1) * sin(TIME * 4.3 + 1.0);
	if (su > 0.5) {
		float g = 1.0 - abs(b.x - 0.5) * 2.0;
		float s = smoothstep(0.0, 0.35, b.y) * (1.0 - smoothstep(0.55, 1.0, b.y));
		float kir = smoothstep(0.42, 0.72, n2(vec2(w.x * 0.9 + w.z * 0.6, w.z * 1.4 - w.x * 0.9) * 1.3 + vec2(TIME * 0.7, -TIME * 1.1)) * 0.65 + n2(w.xz * 4.0 + TIME) * 0.35);
		float suda = kara.w > 0.5 ? smoothstep(0.0, 0.9, dot(w.xz, kara.xy) - kara.z) : 1.0;
		ALBEDO = renk * g * g * s * kir * tit * uzak * 0.85 * guc * suda;
	} else {
		vec2 q = (b - vec2(0.5, 0.56)) * 2.0;
		float m = length(q * vec2(1.0, q.y > 0.0 ? 1.25 : 0.85));
		float f = pow(max(1.0 - m, 0.0), 2.0);
		float tas = 0.62 + 0.5 * n2(vec2(w.x + w.z, w.y) * vec2(1.6, 3.1)) * (0.7 + 0.6 * n2(vec2(w.x + w.z, w.y) * 9.0));
		tas *= mix(0.6, 1.0, smoothstep(0.0, 0.16, fract(w.y / 0.42)));
		ALBEDO = renk * f * tas * tit * 0.62 * guc;
	}
}
"""
static var _isik_m := {}

static func _isik_mat(su: float) -> ShaderMaterial:
	if not _isik_m.has(su):
		var sh := Shader.new()
		sh.code = ISIK_SH
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("su", su)
		_isik_m[su] = m
	return _isik_m[su]


## Sur fenerlerinin taşa ve suya düşen ışığının gücü (1 gece; şafakta azalır). Ortak malzemede durur: sonradan kurulan fenerler
## (açık dünyada gündüz yüklenen parça) son değeri kullanır, sönmüş ışıkları yeniden yakmaz. sahne: değer bu sahneye ait;
## sahne ağaçtan çıkınca geceye (1) döner
static var _isik_guc := 1.0
static var _isik_sahne := 0

static func isik_gucu(v: float) -> void:
	_isik_guc = v
	# Kısan bölüm kapanınca sıradaki geceye kısık ışık kalmasın
	var ag := Engine.get_main_loop() as SceneTree
	var s := ag.current_scene if ag else null
	if s and s.get_instance_id() != _isik_sahne:
		_isik_sahne = s.get_instance_id()
		s.tree_exiting.connect(func() -> void: _isik_guc = 1.0, CONNECT_ONE_SHOT)
	_isik_yaz(v)


static func _isik_yaz(v: float) -> void:
	for su: float in [0.0, 1.0]:
		_isik_mat(su)
	for m: ShaderMaterial in _isik_m.values():
		m.set_shader_parameter("guc", v)


## Sur yüzünde demir kola asılı fenerler: arkasındaki taşa sıcak ışık düşer, önündeki suda kırık yansıması uzar (ışık düğümü
## yok). yerler: [[duvar yüzündeki nokta, dışarı yön, havuz yarıçapı, (yarı en), (yüzün şevi: metrede dışa kaçış)]…];
## su_y: suyun yüzü (yansıma istenmezse NAN)
static func sur_fenerleri(parent: Node3D, yerler: Array, su_y := NAN) -> void:
	_isik_yaz(_isik_guc)
	var kol = Gemi.Ag.new()
	var dm := Color("35322f")
	var hv: Array = []
	var ys: Array = []
	for y: Array in yerler:
		var p: Vector3 = y[0]
		var d := (y[1] as Vector3).normalized()
		var r: float = y[2]
		silindir(kol, p - d * 0.1 + Vector3(0, 0.33, 0), p + d * 0.62 + Vector3(0, 0.36, 0), 0.026, 0.019, dm, 7)
		silindir(kol, p - d * 0.1 + Vector3(0, -0.1, 0), p + d * 0.42 + Vector3(0, 0.33, 0), 0.018, 0.018, dm, 6)
		silindir(kol, p + d * 0.55 + Vector3(0, 0.36, 0), p + d * 0.55 + Vector3(0, 0.27, 0), 0.01, 0.01, dm, 5)
		fener(parent, p + d * 0.55 + Vector3(0, -0.34, 0), 0.14, true, 1.0)
		var x := Vector3.UP.cross(d)
		var rx: float = y[3] if y.size() > 3 else r
		var sev: float = y[4] if y.size() > 4 else 0.0
		hv.append(Transform3D(Basis(x * rx * 2.0, (Vector3.UP - d * sev) * r * 2.0, d), p + d * 0.07))
		if not is_nan(su_y):
			ys.append(Transform3D(Basis(Vector3.RIGHT, Vector3.UP * (p.y - su_y), Vector3.BACK), Vector3(p.x, su_y + 0.16, p.z) + d * 0.5))
	Gemi._koy(parent, kol, demir_mat(), "FenerKollari")
	_isik_yuzleri(parent, hv, 0.0, "FenerIsigi")
	_isik_yuzleri(parent, ys, 1.0, "FenerYansimasi")


## Gemi fenerleri ve kıyı ateşlerinin sudaki kırık yansıması (ışık düğümü yok). yerler: parent uzayında ışık noktaları;
## kara: (yön x, yön z, eşik, 1): bakan kıyıdaysa yansıma kumsala taşmasın (dünya uzayı)
static func fener_yansimasi(parent: Node3D, yerler: Array, su_y: float, kara := Vector4.ZERO) -> void:
	if kara.w > 0.5 and not _isik_m.has(kara):
		var km := _isik_mat(1.0).duplicate() as ShaderMaterial
		km.set_shader_parameter("kara", kara)
		_isik_m[kara] = km
	_isik_yaz(_isik_guc)
	var ys: Array = []
	for p: Vector3 in yerler:
		ys.append(Transform3D(Basis(Vector3.RIGHT, Vector3.UP * maxf(0.4, p.y - su_y), Vector3.BACK), Vector3(p.x, su_y + 0.16, p.z)))
	_isik_yuzleri(parent, ys, 1.0, "FenerYansimasi", _isik_m[kara] if kara.w > 0.5 else null)


static func _isik_yuzleri(parent: Node3D, yer: Array, su: float, ad: String, malzeme: Material = null) -> void:
	if yer.is_empty():
		return
	var qm := QuadMesh.new()
	if su > 0.5:
		qm.subdivide_depth = 10
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = qm
	mm.instance_count = yer.size()
	for i in mm.instance_count:
		mm.set_instance_transform(i, yer[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = ad
	mi.multimesh = mm
	mi.material_override = malzeme if malzeme else _isik_mat(su)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 120.0
	mi.set_meta("no_walk", true)
	mi.set_meta("soft", true)
	parent.add_child(mi)


# ---------------------------------------------------------------- fıçı köprü (18, 18b)

## Yan yatmış çemberli büyük fıçı (boyu z'de)
static func fici_yatik(parent: Node3D, pos: Vector3, r: float, h: float, renk := Color("7a5634"), eksen := Vector3(90, 0, 0)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Fici"
	mi.mesh = fici_ince(absi(int(pos.x * 7.0 + pos.y * 11.0 + pos.z * 5.0)) % 2, r, h, renk)
	mi.material_override = Props.fici_mat()
	mi.position = pos
	mi.rotation_degrees = eksen
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	return mi


static var _bag: ArrayMesh

## Köprü bağı: iki fıçıya üçer tur dolanan kenevir halat, aralarında çift kat gergi, ortasında boğma sargısı ve sarkan uçlar.
## Kökü bağın düzleminde (fıçılar x ±1,3, y 0,15)
static func kopru_bagi(parent: Node3D) -> void:
	if _bag == null:
		var ag := Gemi.Ag.new()
		var k0 := Color("a88a56")
		var k1 := Color("8a6e40")
		for sx: float in [-1.3, 1.3]:
			for t in 3:
				var o := Vector3(sx, 0.15, (t - 1) * 0.062)
				for i in 22:
					var a0 := TAU * i / 22.0
					var a1 := TAU * (i + 1) / 22.0
					silindir(ag, o + Vector3(sin(a0), cos(a0), 0) * 0.572, o + Vector3(sin(a1), cos(a1), 0) * 0.572, 0.029, 0.029, k0 if i % 2 == 0 else k1, 7)
		for z: float in [-0.036, 0.036]:
			var on := Vector3(-1.3, 0.728, z)
			for i in 26:
				var t := (i + 1) / 26.0
				var p := Vector3(lerpf(-1.3, 1.3, t), 0.728 - 0.1 * sin(t * PI), z * (1.0 - 0.55 * exp(-pow((t - 0.5) / 0.1, 2.0))))
				silindir(ag, on, p, 0.029, 0.029, k0 if i % 2 == 0 else k1, 7)
				on = p
		for i in 7:
			var x := (i - 3) * 0.05
			for s in 10:
				var a0 := TAU * s / 10.0
				var a1 := TAU * (s + 1) / 10.0
				silindir(ag, Vector3(x, 0.628 + cos(a0) * 0.062, sin(a0) * 0.066), Vector3(x + 0.005, 0.628 + cos(a1) * 0.062, sin(a1) * 0.066), 0.024, 0.024, k1 if s % 2 == 0 else k0, 6)
		halat(ag, Vector3(0.14, 0.6, 0.05), Vector3(0.3, 0.3, 0.16), -0.05, 0.022, k0, 5)
		halat(ag, Vector3(-0.14, 0.6, -0.05), Vector3(-0.24, 0.34, -0.14), -0.05, 0.022, k1, 5)
		_bag = ag.bitir()
	var mi := MeshInstance3D.new()
	mi.name = "Bag"
	mi.mesh = _bag
	mi.material_override = Gemi._iki_yuz()
	mi.set_meta("no_walk", true)
	parent.add_child(mi)


## Köprü döşemesi: üst yüzü y'de, boyları ve renkleri ayrı kalaslar, altında üç boyuna kiriş
static func kopru_doseme(parent: Node3D, y: float, L: float, tohum := 1) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 1800 + tohum
	var l: Array = []
	var n := roundi(L / 0.33)
	for k in n:
		var en := L / n
		l.append([Vector3(4.2 + rn.randf_range(-0.07, 0.1), 0.08, en - 0.014), Vector3(rn.randf_range(-0.03, 0.03), y - 0.04 + rn.randf_range(-0.004, 0.003), -L * 0.5 + (k + 0.5) * en), Color("9a7248").darkened(rn.randf_range(0.0, 0.24)), Vector3(0, rn.randf_range(-0.5, 0.5), 0)])
	for x: float in [-1.75, 0.0, 1.75]:
		l.append([Vector3(L, 0.14, 0.13), Vector3(x, y - 0.15, 0), Color("6a4c2e").darkened(0.06 * absf(x)), Vector3(0, 90, 0)])
	Mutfak.kalaslar(parent, l)


## Köprü/iskele korkuluğu (x düzleminde, boyu z'de L): yuvarlak dikmeler, elle yontulmuş küpeşte sırığı, ortada sarkan halat
static func korkuluk(parent: Node3D, pos: Vector3, L: float, h := 0.92, tohum := 1, renk := Color("6a4a2c")) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 77 + tohum
	var g := Node3D.new()
	g.name = "Korkuluk"
	g.position = pos
	parent.add_child(g)
	var d: Array = []
	var n := maxi(2, roundi(L / 1.5) + 1)
	var ag := Gemi.Ag.new()
	var on := Vector3.ZERO
	for i in n:
		var z := lerpf(-L * 0.5 + 0.06, L * 0.5 - 0.06, float(i) / (n - 1))
		var tepe := Vector3(rn.randf_range(-0.02, 0.02), h + rn.randf_range(0.03, 0.09), z)
		d.append([Vector3(0, -0.22, z), tepe, 0.052])
		if i > 0:
			d.append([on + Vector3(0.045, -0.09, 0), tepe + Vector3(0.045, -0.09, 0), 0.036])
			halat(ag, on * Vector3(1, 0, 1) + Vector3(0, h * 0.5, 0), Vector3(tepe.x, h * 0.5, z), 0.055, 0.017, Color("9a8054"), 6)
		for t in 3:
			for s in 8:
				var a0 := TAU * s / 8.0
				var a1 := TAU * (s + 1) / 8.0
				silindir(ag, Vector3(sin(a0) * 0.062, h - 0.09 + (t - 1) * 0.032, z + cos(a0) * 0.062), Vector3(sin(a1) * 0.062, h - 0.09 + (t - 1) * 0.032, z + cos(a1) * 0.062), 0.014, 0.014, Color("9a8054").darkened(0.08 * t), 5)
		on = tepe
	Mutfak.direkler(g, d, renk, tohum)
	Gemi._koy(g, ag, Gemi._iki_yuz(), "KorkulukHalat")


# ---------------------------------------------------------------- liman (halic_liman, city_panorama)

## Güverteyi ag'a boyuna tahta olarak ekler (ayrı çizim yok); ks'nin y'deki genişliğine göre kırpılır
static func guverte_ag(ag, ks: Array, y: float, z0: float, z1: float, renk: Color, tohum := 1, pw := 0.26) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 5200 + tohum
	var gen := 0.0
	for j in 13:
		gen = maxf(gen, Gemi.en(ks, y, lerpf(z0, z1, j / 12.0)))
	var n := int(ceil(gen / pw))
	for k in range(-n, n + 1):
		var x := k * pw
		var a := INF
		var b := -INF
		var zz := z0
		while zz <= z1:
			if Gemi.en(ks, y, zz) - 0.08 >= absf(x) + pw * 0.4:
				a = minf(a, zz)
				b = maxf(b, zz)
			zz += 0.15
		if b - a < 0.4:
			continue
		var p := a
		while p < b - 0.02:
			var boy := minf(rn.randf_range(2.6, 4.8), b - p)
			if b - p - boy < 0.8:
				boy = b - p
			ag.dort(Vector3(x - pw * 0.485, y, p), Vector3(x + pw * 0.485, y, p), Vector3(x + pw * 0.485, y, p + boy - 0.015), Vector3(x - pw * 0.485, y, p + boy - 0.015), Vector3.UP, renk.darkened(rn.randf_range(0.0, 0.22)), Vector2(0.24, boy / 1.3))
			p += boy


## Çıkrıklı liman vinci: iki dikme çifti arasında insanların içinde yürüyerek döndürdüğü çark (iki kasnak, basamak tahtaları,
## sekiz kol), üstünde kalas çatı, denize uzanan çatal kol, makara, sarılı halat ve ucunda ağ içinde balya. o: tabanın üstü;
## dikmeler x ±1,8, z ±1,2, boy 6 (onları ve çarpışmalarını çağıran kurar); deniz -z
static func vinc(p: Node3D, o: Vector3, tahta := Color("7a5a38")) -> void:
	var ag := Gemi.Ag.new()
	var koyu := tahta.darkened(0.3)
	var t := func(b: Basis, v: Vector3) -> Transform3D: return Transform3D(b, o + v)
	var enine := Basis(Vector3.UP, PI * 0.5)
	# Dikmeleri bağlayan kirişler, ayak payandaları
	for z: float in [-1.2, 1.2]:
		kutu(ag, t.call(enine, Vector3(0, 5.9, z)), Vector3(0.3, 0.3, 4.3), koyu, 0.02)
		kutu(ag, t.call(enine, Vector3(0, 0.12, z)), Vector3(0.3, 0.24, 4.6), koyu, 0.02)
	for x: float in [-1.8, 1.8]:
		kutu(ag, t.call(Basis(), Vector3(x, 5.62, 0)), Vector3(0.26, 0.28, 3.1), koyu, 0.02)
		kutu(ag, t.call(Basis(), Vector3(x, 2.66, 0)), Vector3(0.24, 0.26, 2.6), koyu, 0.02)
		for z: float in [-1.0, 1.0]:
			kutu(ag, t.call(Basis(Vector3.RIGHT, z * 0.86), Vector3(x + signf(x) * 0.02, 1.25, z * 0.62)), Vector3(0.14, 0.16, 2.5), tahta, 0.012)
	# Çark: mil, iki kasnak, basamak tahtaları, kollar
	var c := o + Vector3(0, 2.9, 0)
	silindir(ag, c - Vector3(2.0, 0, 0), c + Vector3(2.0, 0, 0), 0.17, 0.17, koyu, 12)
	var N := 28
	for i in N:
		var a0 := TAU * i / N
		var a1 := TAU * (i + 0.5) / N
		var d := Vector3(0, cos(a0), sin(a0))
		var b := Basis(Vector3.RIGHT, a0)
		for x: float in [-0.95, 0.95]:
			kutu(ag, Transform3D(Basis(Vector3.RIGHT, a1) * Basis(), c + Vector3(x, cos(a1) * 2.08, sin(a1) * 2.08)), Vector3(0.1, 0.26, TAU * 2.12 / N + 0.02), tahta.darkened(0.05 * (i % 3)), 0.008)
		kutu(ag, Transform3D(b * enine, c + d * 1.98), Vector3(0.3, 0.04, 1.86), tahta.lightened(0.05 * (i % 2)), 0.006)
	for i in 4:
		var b := Basis(Vector3.RIGHT, TAU * i / 8.0 + 0.2)
		for x: float in [-0.95, 0.95]:
			kutu(ag, Transform3D(b, c + Vector3(x + signf(x) * 0.1 * float(i % 2), 0, 0)), Vector3(0.12, 0.13, 4.1), koyu.lightened(0.06), 0.01)
	# Çatı: iki eğik kalas örtü ve mahyası
	for s: float in [-1.0, 1.0]:
		var b := Basis(Vector3.RIGHT, s * 0.62)
		for i in 15:
			kutu(ag, t.call(b, Vector3(-2.24 + i * 0.32, 6.62, s * 0.98)), Vector3(0.3, 0.045, 2.5 + 0.06 * sin(i * 2.3)), Color("6e5a42").darkened(0.05 * ((i * 5) % 4)), 0.006)
	kutu(ag, t.call(enine, Vector3(0, 7.36, 0)), Vector3(0.24, 0.1, 5.0), koyu, 0.012)
	# Kol (jib): iki kiriş uçta birleşir, altında payanda, ucunda demir yataklı makara
	var kok := o + Vector3(0, 5.75, 0.9)
	var uc := o + Vector3(0, 6.75, -6.3)
	for x: float in [-1.0, 1.0]:
		silindir(ag, kok + Vector3(x * 0.8, 0, 0), uc + Vector3(x * 0.13, 0, 0), 0.15, 0.1, koyu, 9)
		silindir(ag, o + Vector3(x * 1.7, 3.6, -1.25), uc.lerp(kok, 0.4) + Vector3(x * 0.42, -0.05, 0), 0.1, 0.09, tahta, 8)
	for k: float in [0.2, 0.45, 0.7]:
		silindir(ag, kok.lerp(uc, k) - Vector3(lerpf(0.84, 0.13, k), 0, 0), kok.lerp(uc, k) + Vector3(lerpf(0.84, 0.13, k), 0, 0), 0.05, 0.05, koyu, 7)
	var mk := uc + Vector3(0, -0.05, 0.1)
	torna(ag, Transform3D(Basis(Vector3(0, 0, 1), -PI * 0.5), mk - Vector3(0.05, 0, 0)), [Vector2(0.0, 0.0), Vector2(0.24, 0.0), Vector2(0.24, 0.02), Vector2(0.19, 0.05), Vector2(0.24, 0.08), Vector2(0.24, 0.1), Vector2(0.0, 0.1)], Color("4a4038"), 14)
	silindir(ag, mk - Vector3(0.2, 0, 0), mk + Vector3(0.2, 0, 0), 0.035, 0.035, Color("3a3836"), 7)
	# Halat: mile sarılı kangal, makaraya, oradan yüke
	var ip := Color("b49c6c")
	for i in 6:
		torna(ag, Transform3D(Basis(Vector3(0, 0, 1), -PI * 0.5), c + Vector3(-0.3 + i * 0.075, 0, 0)), [Vector2(0.17, 0.0), Vector2(0.225, 0.015), Vector2(0.225, 0.055), Vector2(0.17, 0.07)], ip.darkened(0.08 * (i % 2)), 12)
	halat(ag, c + Vector3(-0.05, 0.22, 0), mk + Vector3(0, 0.23, 0.05), 0.12, 0.026, ip, 8)
	var yk := mk + Vector3(0, -4.3, -0.23)
	silindir(ag, mk + Vector3(0, 0, -0.23), yk + Vector3(0, 0.95, 0), 0.026, 0.026, ip, 7)
	for i in 4:
		var a := TAU * i / 4.0 + 0.5
		silindir(ag, yk + Vector3(0, 0.95, 0), yk + Vector3(cos(a) * 0.44, 0.3, sin(a) * 0.44), 0.02, 0.02, ip, 6)
		silindir(ag, yk + Vector3(cos(a) * 0.44, 0.3, sin(a) * 0.44), yk + Vector3(cos(a) * 0.2, -0.42, sin(a) * 0.2), 0.02, 0.02, ip, 6)
	# Yük: ağın içinde üst üste iki balya
	for i in 2:
		kutu(ag, Transform3D(Basis(Vector3.UP, 0.3 + i * 0.5), yk + Vector3(0, -0.18 + i * 0.4, 0)), Vector3(0.62, 0.38, 0.74), Color("cbb88c").darkened(0.12 * i), 0.09)
	Gemi._koy(p, ag, Gemi._iki_yuz(), "Vinc")


## Rıhtıma bağlı ticaret gemisi (nao; ~19 m, boyu z'de): güverteli, ambar kapaklı, iki direkli (serende sarılı kare yelken, kıçta
## latin), çarmıhlı, yüklü. Çarpışması çağıranın. ks gerçek ölçüde.
static func nao(g: Node3D, ks: Array, dy: float, opt := {}) -> void:
	var renk: Color = opt.get("renk", Color("5a3a22"))
	var z0: float = ks[0]["z"]
	var z1: float = ks[ks.size() - 1]["z"]
	var L := z1 - z0
	g.add_child(LowPoly.hull(ks, renk, opt.get("bant", Color("a8842e")), float(opt.get("bant_y", dy * 0.76))))
	var ag := Gemi.Ag.new()
	var ta := Color("96754c")
	guverte_ag(ag, ks, dy, z0 + L * 0.04, z1 - L * 0.03, ta, int(L))
	# Ambar ağzı: çerçeve ve kapak tahtaları; yanında açık kalan kısım karanlık
	var az := z0 + L * 0.62
	for s: float in [-1.0, 1.0]:
		kutu(ag, Transform3D(Basis(), Vector3(s * 0.95, dy + 0.13, az)), Vector3(0.12, 0.28, 2.3), renk.lightened(0.12))
		kutu(ag, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, dy + 0.13, az + s * 1.12)), Vector3(0.12, 0.28, 1.9), renk.lightened(0.08))
	for i in 7:
		kutu(ag, Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.02 * sin(i * 3.0)), Vector3(0, dy + 0.3, az - 0.95 + i * 0.32)), Vector3(0.3, 0.05, 2.0), ta.darkened(0.06 * (i % 3)))
	# Başta ırgat (halat tamburu) ve kolları
	var iz := z0 + L * 0.17
	silindir(ag, Vector3(-0.8, dy + 0.6, iz), Vector3(0.8, dy + 0.6, iz), 0.16, 0.16, renk.lightened(0.15), 10)
	for s: float in [-1.0, 1.0]:
		kutu(ag, Transform3D(Basis(), Vector3(s * 0.85, dy + 0.38, iz)), Vector3(0.12, 0.8, 0.34), renk.lightened(0.05))
		silindir(ag, Vector3(s * 0.45, dy + 0.35, iz - 0.4), Vector3(s * 0.45, dy + 0.95, iz + 0.5), 0.03, 0.03, ta, 6)
	# Kıç ve baş kasaraları: yükseltilmiş güverte, ön yüzü kapılı perde, kenarında parmaklık
	if opt.get("kasara", false):
		for k: Array in [[z0 + L * 0.03, z0 + L * 0.17, 1.9, 1.0], [z1 - L * 0.24, z1 - L * 0.02, 1.7, -1.0]]:
			var ky := dy + float(k[2])
			guverte_ag(ag, ks, ky, k[0], k[1], ta.lightened(0.05), int(L) + int(k[3]))
			var pz: float = k[1] if float(k[3]) > 0.0 else k[0]
			var ew := Gemi.en(ks, dy + 0.9, pz) - 0.06
			var nn := maxi(4, int(ew * 2.0 / 0.3))
			for i in nn:
				kutu(ag, Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(-ew + (i + 0.5) * ew * 2.0 / nn, dy + float(k[2]) * 0.5, pz)), Vector3(float(k[2]), ew * 2.0 / nn - 0.01, 0.06), renk.lightened(0.08 + 0.05 * (i % 3)))
			for i in 7:
				silindir(ag, Vector3(lerpf(-ew, ew, i / 6.0), ky, pz), Vector3(lerpf(-ew, ew, i / 6.0), ky + 0.75, pz), 0.05, 0.05, renk.lightened(0.15), 6)
			silindir(ag, Vector3(-ew, ky + 0.75, pz), Vector3(ew, ky + 0.75, pz), 0.06, 0.06, renk.lightened(0.18), 7)
	Gemi._koy(g, ag, Gemi._iki_yuz(), "NaoDonanim")
	# Direkler, serenler, sarılı yelkenler
	var bz := z0 + L * 0.45
	var kz := z0 + L * 0.8
	var h := L * float(opt.get("direk", 0.72))
	Mutfak.direkler(g, [[Vector3(0, dy - 0.2, bz), Vector3(0, dy + h, bz), 0.03 + h * 0.013, 0.0, null, true], [Vector3(-h * 0.3, dy + h * 0.72, bz - 0.25), Vector3(0.02, dy + h * 0.72, bz - 0.25), 0.075], [Vector3(h * 0.3, dy + h * 0.72, bz - 0.25), Vector3(-0.02, dy + h * 0.72, bz - 0.25), 0.075]], Color("5f442c"), int(L))
	if opt.get("acik", false):
		var yl := Gemi.yelken(g, h * 0.54, h * 0.52, Color("a8302a"), Color("e2d8bc"), int(L))      # haçlı kare yelken, karnı rüzgârla başa doğru
		yl.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(1, 1, h * 0.12)), Vector3(0, dy + h * 0.45, bz - 0.32))
	else:
		Gemi.sarili(g, Vector3(-h * 0.27, dy + h * 0.705, bz - 0.3), Vector3(h * 0.27, dy + h * 0.705, bz - 0.3), 0.022 * h, Color("c4b797"), int(L))
	Gemi.latin_takim(g, ks, Vector3(0, dy, kz), h * 0.62, {"acik": false})
	var car: Array = []
	for s: float in [-1.0, 1.0]:
		var alt: Array = []
		for k in 4:
			var q := Gemi.kesit_al(ks, bz + 0.3 + k * 0.5)
			alt.append(Vector3(s * (q.x + 0.06), q.y + 0.03, bz + 0.3 + k * 0.5))
		car.append([Vector3(0, dy + h * 0.9, bz), alt])
		car.append([Vector3(0, dy + h * 0.97, bz), [Vector3(s * h * 0.29, dy + h * 0.73, bz - 0.25)]])
	car.append([Vector3(0, dy + h * 0.93, bz), [Vector3(0, float(ks[0]["top"]) + 0.1, z0 + 0.2)]])
	Gemi.carmih(g, car, 0.02)


static func kayik_liman(p: Node3D, pos: Vector3, yaw: float, k: float, renk: Color) -> void:
	kayik(p, pos, yaw, k, renk, Color("3f5f86"), {"tohum": int(pos.x * 3.0 + pos.z)})


static var _ag_mat: StandardMaterial3D

## Kuruyan balık ağı: iki direk arasındaki sırıktan sarkan, gözenekli, kıvrımlı ağ; alt kenarında mantar şamandıralar.
## a, b: sırığın uçları; boy: sarkma
static func balik_agi(parent: Node3D, a: Vector3, b: Vector3, boy: float, tohum := 1) -> void:
	if _ag_mat == null:
		var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var u := posmod(x + y, 16)
				var v := posmod(x - y, 16)
				var ip := u < 2 or v < 2
				im.set_pixel(x, y, Color(1, 1, 1, 1.0 if ip else 0.0))
		im.generate_mipmaps()
		_ag_mat = StandardMaterial3D.new()
		_ag_mat.albedo_texture = ImageTexture.create_from_image(im)
		_ag_mat.vertex_color_use_as_albedo = true
		_ag_mat.vertex_color_is_srgb = true
		_ag_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_ag_mat.alpha_scissor_threshold = 0.32
		_ag_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_ag_mat.roughness = 1.0
	var ag := Gemi.Ag.new()
	var L := a.distance_to(b)
	var x := (b - a).normalized()
	var n := x.cross(Vector3.UP).normalized()
	var NS := maxi(8, int(L / 0.25))
	var NR := 7
	for r in NR + 1:
		var t := float(r) / NR
		for s in NS + 1:
			var u := float(s) / NS
			var sark := boy * (0.82 + 0.18 * sin(u * 19.0 + tohum)) * t
			var kiv := n * (0.1 * sin(u * L * 4.2 + tohum) * (0.35 + 0.65 * t) + 0.05 * sin(u * L * 9.0))
			ag.v.append(a.lerp(b, u) - Vector3(0, sark + 0.05, 0) + kiv)
			ag.n.append((n + x * 0.35 * cos(u * L * 4.2 + tohum)).normalized())
			ag.c.append(Color("7c6a48").darkened(0.25 * t))
			ag.u.append(Vector2(u * L / 0.42, sark / 0.42))
	ag.izgara(0, NR + 1, NS + 1, false)
	Gemi._koy(parent, ag, _ag_mat, "BalikAgi")
	var m := Gemi.Ag.new()
	silindir(m, a - x * 0.3, b + x * 0.3, 0.035, 0.03, Color("6e5236"), 7)
	for i in int(L / 0.7):
		var u := (i + 0.5) * 0.7 / L
		var y := boy * (0.82 + 0.18 * sin(u * 19.0 + tohum))
		var q := a.lerp(b, u) - Vector3(0, y + 0.05, 0) + n * 0.1 * sin(u * L * 4.2 + tohum)
		torna(m, Transform3D(Basis(x, Vector3.UP, n), q), [Vector2(0.0, -0.045), Vector2(0.05, -0.03), Vector2(0.055, 0.03), Vector2(0.0, 0.045)], Color("a8855a"), 8)
	Gemi._koy(parent, m, Gemi._iki_yuz(), "AgSirigi")


## Kumda çürümüş tekne: omurga, eğri kaburgalar (kimi kırık), birkaç kaplama tahtası. boyu z'de L
static func batik(parent: Node3D, pos: Vector3, yaw: float, L := 6.0, tohum := 1) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation = Vector3(0, yaw, 0.12)
	parent.add_child(g)
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var ag := Gemi.Ag.new()
	var r := Color("5c4c3a")
	kutu(ag, Transform3D(Basis(), Vector3(0, 0.02, 0)), Vector3(0.18, 0.2, L), r.darkened(0.2))
	var n := int(L / 0.62)
	for i in n:
		var z := -L * 0.5 + 0.3 + i * 0.62
		var gen := 1.25 * sqrt(clampf(1.0 - pow(z / (L * 0.56), 2.0), 0.05, 1.0))
		for s: float in [-1.0, 1.0]:
			var kes := rn.randf_range(0.45, 1.0)
			var on := Vector3(0, 0.08, z)
			for k in range(1, 7):
				var t := k / 6.0
				if t > kes:
					break
				var q := Vector3(s * gen * sin(t * PI * 0.5), 0.08 + 1.05 * pow(t, 2.0), z + 0.02 * sin(k * 2.0))
				silindir(ag, on, q, 0.06, 0.055, r.darkened(0.08 * (i % 3)), 6)
				on = q
	for k in 3:
		var t := 0.35 + k * 0.17
		for s: float in [-1.0, 1.0]:
			if rn.randf() < 0.35:
				continue
			var boy := rn.randf_range(L * 0.3, L * 0.7)
			kutu(ag, Transform3D(Basis(Vector3(0, 0, 1), s * (0.3 + t)) , Vector3(s * 1.3 * sin(t * PI * 0.5), 0.08 + 1.05 * t * t, rn.randf_range(-0.6, 0.6))), Vector3(0.2, 0.035, boy), r.lightened(0.08 * k))
	Gemi._koy(g, ag, Gemi._iki_yuz(), "Batik")


static var _bakla: ArrayMesh

## Liman zinciri baklası: ovalimsi dövme demir halka (0,8 × 0,42 m), boyu z'de
static func bakla_ag() -> ArrayMesh:
	if _bakla == null:
		var ag := Gemi.Ag.new()
		var N := 14
		for i in N:
			var a0 := TAU * i / N
			var a1 := TAU * (i + 1) / N
			silindir(ag, Vector3(cos(a0) * 0.17, 0, sin(a0) * 0.2 + signf(sin(a0)) * 0.16), Vector3(cos(a1) * 0.17, 0, sin(a1) * 0.2 + signf(sin(a1)) * 0.16), 0.055, 0.055, Color("3c3936"), 7)
		_bakla = ag.bitir()
	return _bakla


## Kendi gövdesi (ks) olan kayığın içi: y'de dip tahtaları, l'deki [z, y] yerlerde altı takozlu oturaklar
static func kayik_ici_ks(g: Node3D, ks: Array, y: float, l: Array, renk := Color("8a6a4a"), tohum := 1) -> void:
	var ag := Gemi.Ag.new()
	var z0: float = ks[0]["z"]
	var z1: float = ks[ks.size() - 1]["z"]
	guverte_ag(ag, ks, y, z0 + 0.3, z1 - 0.12, renk, tohum, 0.19)
	for o: Array in l:
		var e := Gemi.en(ks, o[1], o[0]) - 0.02
		kutu(ag, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, float(o[1]) - 0.025, o[0])), Vector3(0.27, 0.05, e * 2.0), renk.darkened(0.22), 0.01)
		for x: float in [-0.42, 0.42]:
			kutu(ag, Transform3D(Basis(), Vector3(x * e * 1.4, (y + float(o[1]) - 0.05) * 0.5, o[0])), Vector3(0.05, float(o[1]) - 0.05 - y, 0.2), renk.darkened(0.38), 0.006)
	Gemi._koy(g, ag, Gemi._iki_yuz(), "KayikIci")


## Islak balık ağı yığını: koyu ip kütlesi, üstünde gözenekli ağ kıvrımları, mantar şamandıralar; sarkit: küpeşteden suya inen uç
static func ag_yigini(g: Node3D, pos: Vector3, boy: Vector3, tohum := 1, sarkit: Array = []) -> void:
	if _ag_mat == null:
		var ge := Node3D.new()      # ağ malzemesi bir kez kurulsun
		balik_agi(ge, Vector3.ZERO, Vector3(1, 0, 0), 0.5)
		ge.free()
	var kut := Gemi.Ag.new()
	var ag := Gemi.Ag.new()
	var V := 7
	var U := 20
	for kat in 2:
		var h := kut if kat == 0 else ag
		for r in V + 1:
			for s in U + 1:
				var t := float(r) / V
				var an := TAU * s / U
				var kiv := 1.0 + 0.16 * sin(an * 3.0 + tohum + t * 4.0) + 0.09 * sin(an * 7.0 - t * 9.0)
				var yr := cos(t * PI * 0.5)
				var p := Vector3(cos(an) * boy.x * 0.5 * kiv * yr, boy.y * (sin(t * PI * 0.5) * (0.85 + 0.15 * sin(an * 4.0 + t * 7.0))), sin(an) * boy.z * 0.5 * kiv * yr) * (1.0 + 0.05 * kat)
				h.v.append(pos + p)
				h.n.append(Vector3(cos(an) * yr, 0.35 + t, sin(an) * yr).normalized())
				h.c.append(Color("24241c").lightened(0.05 * sin(an * 5.0 + t * 8.0) + 0.05) if kat == 0 else Color("6f6a50").darkened(0.15 * sin(an * 6.0)))
				h.u.append(Vector2(an / TAU * 6.0, t * 2.2))
		h.izgara(0, V + 1, U + 1, false)
	for i in 6:
		var an := i * 1.13 + tohum
		var q := pos + Vector3(cos(an) * boy.x * 0.36, boy.y * (0.62 + 0.2 * sin(i * 2.0)), sin(an) * boy.z * 0.36)
		torna(kut, Transform3D(Basis.from_euler(Vector3(an, i, 0.4)), q), [Vector2(0.0, -0.05), Vector2(0.05, -0.035), Vector2(0.056, 0.03), Vector2(0.0, 0.05)], Color("b88d58"), 9)
	if sarkit.size() == 2:
		var a: Vector3 = sarkit[0]
		var b: Vector3 = sarkit[1]
		var i0: int = ag.v.size()
		for r in 9:
			var t := r / 8.0
			var o := pos.lerp(a, minf(t * 2.0, 1.0)) if t < 0.5 else a.lerp(b, (t - 0.5) * 2.0)
			for s in 9:
				var w := (s / 8.0 - 0.5) * boy.z * 0.9
				ag.v.append(o + Vector3(0.03 * sin(s * 2.3 + r), 0.05 + 0.03 * sin(s * 1.7 + r * 1.1), w * (1.0 + 0.1 * sin(r * 1.3))))
				ag.n.append((Vector3.UP + Vector3(signf(b.x - pos.x), 0, 0.3 * sin(s * 2.3))).normalized())
				ag.c.append(Color("6f6a50").darkened(0.2 * t))
				ag.u.append(Vector2(w / 0.42, t * 3.0))
		ag.izgara(i0, 9, 9, false)
	Gemi._koy(g, kut, Gemi._iki_yuz(), "AgKutlesi")
	Gemi._koy(g, ag, _ag_mat, "AgYigini")


# ---------------------------------------------------------------- gülle suya düşünce

const SU_SUTUNU := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;
uniform float t = 0.0;
uniform float boy = 5.0;
varying float yy;
float h21(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float n2(vec2 p, float per) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = h21(vec2(mod(i.x, per), i.y)), b = h21(vec2(mod(i.x + 1.0, per), i.y));
	float c = h21(vec2(mod(i.x, per), i.y + 1.0)), d = h21(vec2(mod(i.x + 1.0, per), i.y + 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
void vertex() {
	// UV.x aci, UV.y yukseklik; UV2.x kabuk (0 ic: ince uzun, 1 dis: genis tac)
	float k = UV2.x;
	float cik = 1.0 - pow(1.0 - clamp(t / 0.3, 0.0, 1.0), 2.2);
	float in_ = 1.0 - pow(clamp((t - 0.3) / 0.7, 0.0, 1.0), 1.7);
	float jet = 0.5 + 0.5 * n2(vec2(UV.x * 7.0, k * 5.0 + 1.0), 7.0) + 0.35 * n2(vec2(UV.x * 17.0, k * 3.0), 17.0);
	float H = boy * mix(1.0, 0.42, k) * cik * in_ * jet;
	float r = boy * mix(0.05, 0.13, k) * (1.0 + 1.3 * t) * (1.0 + UV.y * UV.y * mix(0.25, 1.5, k) * (0.4 + t));
	r *= 0.86 + 0.28 * n2(vec2(UV.x * 5.0, UV.y * 3.0 - t * 2.0), 5.0);
	float a = UV.x * 6.2831853;
	VERTEX = vec3(cos(a) * r, UV.y * H, sin(a) * r);
	NORMAL = normalize(vec3(cos(a), 0.7, sin(a)));
	yy = UV.y;
}
void fragment() {
	float n = n2(vec2(UV.x * 14.0, UV.y * 5.0 - t * 5.0), 14.0) * 0.6 + n2(vec2(UV.x * 34.0, UV.y * 13.0 - t * 11.0), 34.0) * 0.4;
	float kes = mix(0.12, 0.72, yy) + smoothstep(0.35, 1.0, t) * 0.5;
	// köpük kırık beyaz: gündüz ışığında bembeyaz parlıyor, yakında buz duvarı gibi duruyordu
	ALPHA = smoothstep(kes - 0.18, kes + 0.22, n + 0.1) * 0.7 * (1.0 - smoothstep(0.8, 1.0, t));
	ALBEDO = mix(vec3(0.42, 0.52, 0.57), vec3(0.74, 0.78, 0.8), n);
	ROUGHNESS = 1.0;
}
"""
static var _su_ag: ArrayMesh
static var _su_sh: Shader

## Güllenin suda kaldırdığı sütun: dağınık fışkıran iç sütun ve dışa açılan taç, damla ve halkalar (parlak düz silindirdi).
## p: su yüzü (dünya); boy: metre
static func su_sutunu(parent: Node3D, p: Vector3, boy := 5.0) -> void:
	if _su_ag == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k: float in [0.0, 0.35, 1.0]:
			for i in 28:
				for j in 9:
					for q: Vector2 in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
						st.set_uv(Vector2(q.x / 28.0, q.y / 9.0))
						st.set_uv2(Vector2(k, 0))
						st.set_normal(Vector3.UP)
						st.add_vertex(Vector3(cos(q.x / 28.0 * TAU), q.y / 9.0, sin(q.x / 28.0 * TAU)))
		_su_ag = st.commit()
		_su_sh = Shader.new()
		_su_sh.code = SU_SUTUNU
	var m := ShaderMaterial.new()
	m.shader = _su_sh
	m.set_shader_parameter("boy", boy)
	var mi := MeshInstance3D.new()
	mi.name = "SuSutunu"
	mi.mesh = _su_ag
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = boy
	parent.add_child(mi)
	mi.global_position = p
	mi.rotation.y = randf() * TAU
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("t", v), 0.0, 1.0, 1.0 + boy * 0.13)
	tw.tween_callback(mi.queue_free)
	Vfx.splash(parent, parent.to_local(p) if parent.is_inside_tree() else p, clampf(boy * 0.3, 0.8, 2.2))
	Vfx.water_ring(parent, p, p.y, boy * 0.12, boy * 0.75, 1.8, 0.6)
	Vfx.water_ring(parent, p, p.y, boy * 0.08, boy * 0.45, 1.3, 0.5)


# ---------------------------------------------------------------- kumsal

const KOPUK_SH := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;
float h21(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
uniform float su_y = 0.0;
uniform float dalga = 0.35;
varying float derin;      // o noktada suyun derinliği (m); 0: suyun ucu
varying vec2 yer;
void vertex() {
	// Suyun yüzü water.gdshader ile aynı dalgada: köpük her an gerçekten suyun toprağa değdiği çizgide durur
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = w.xz;
	float d = sin(p.x * 0.13 + TIME * 1.1) * 0.5 + sin(p.y * 0.19 - TIME * 0.8) * 0.35 + sin((p.x + p.y) * 0.06 + TIME * 0.5) * 0.6 + sin((p.x - p.y) * 0.31 + TIME * 1.7) * 0.15;
	float su = su_y + d * dalga * mix(0.12, 1.0, smoothstep(5.0, 28.0, length(p - INV_VIEW_MATRIX[3].xz)));
	derin = su - w.y;
	VERTEX.y += max(derin, 0.0) + 0.028;
	yer = p;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	// dil: ucu ileri geri giden ince su; ardında dantel gibi dağılan köpük, sığda toprağı gösteren bulanık su
	float d = derin + 0.022 + 0.026 * sin(TIME * 0.8 + yer.x * 0.21) + 0.012 * sin(TIME * 1.3 + yer.x * 0.63) + 0.03 * (n2(yer * 0.9 + vec2(TIME * 0.05, 0.0)) - 0.5);
	float n = n2(yer * vec2(2.6, 3.4) + vec2(TIME * 0.1, -TIME * 0.2)) * 0.6 + n2(yer * vec2(7.3, 8.6) - vec2(0.0, TIME * 0.3)) * 0.4;
	float ic = smoothstep(0.0, 0.006, d);
	float uc = ic * (1.0 - smoothstep(0.012, 0.04, d));
	float dantel = ic * (1.0 - smoothstep(0.03, 0.2, d)) * smoothstep(0.46, 0.6, n);
	float cizgi = smoothstep(0.17, 0.2, d) * (1.0 - smoothstep(0.21, 0.27, d)) * smoothstep(0.5, 0.64, n) * 0.6;
	float kopuk = clamp(uc * (0.45 + 0.55 * smoothstep(0.35, 0.6, n)) + dantel * 0.8 + cizgi, 0.0, 0.9);
	float sig = ic * (1.0 - smoothstep(0.02, 0.34, d)) * 0.62;
	ALPHA = max(kopuk, sig);
	ALBEDO = mix(vec3(0.20, 0.21, 0.165), vec3(0.84, 0.89, 0.91), kopuk / max(ALPHA, 0.001) * step(0.001, kopuk));
	ROUGHNESS = 1.0;
}
"""
static var _kopuk_s: Shader

## Kıyı köpüğünün malzemesi: toprağın üstüne serilen şeride verilir, köpük suyun değdiği çizgiyi kendisi bulur (su_y dünya y'si)
static func kopuk_mat(su_y: float, dalga: float) -> ShaderMaterial:
	if _kopuk_s == null:
		_kopuk_s = Shader.new()
		_kopuk_s.code = KOPUK_SH
	var km := ShaderMaterial.new()
	km.shader = _kopuk_s
	km.set_shader_parameter("su_y", su_y)
	km.set_shader_parameter("dalga", dalga)
	return km


## Suya inen kumsal (düz levha yerine): kuru topraktan ıslak kuma koyulaşan, kıvrımlı kenarlı yatık yüzey; kıyıda ileri geri
## giden köpük. Kıyı x boyunca, su +z yönünde. z_su: su çizgisinin ortalama yeri, su_y: su yüzü, kuru: üstteki toprak rengi.
## egri(x): su çizgisine eklenen kayma (burun, koy). Döndürür: yüzeyin yüksekliği (x, z → y, parent uzayı)
static func kumsal(parent: Node3D, x0: float, x1: float, z0: float, z_su: float, su_y: float, kuru: Color, tohum := 1, islak := Color("3b3226"), egri := Callable(), dalga := 0.35) -> Callable:
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 0.05
	var su := func(x: float) -> float: return z_su + 0.9 * nz.get_noise_2d(x, 0.0) + 0.3 * nz.get_noise_2d(x * 4.0, 50.0) + (float(egri.call(x)) if egri.is_valid() else 0.0)
	var hf := func(x: float, z: float) -> float:
		var s: float = su.call(x)
		var t := (z - z0) / maxf(s - z0, 0.1)
		var y := lerpf(0.025, su_y, pow(clampf(t, 0.0, 1.0), 1.25)) if t < 1.0 else su_y - (z - s) * 0.24
		return y + 0.02 * nz.get_noise_2d(x * 9.0, z * 9.0) * clampf(t * 2.0, 0.0, 1.0)
	var cf := func(x: float, z: float, _y: float, _s: float) -> Color:
		var s: float = su.call(x)
		var c := kuru.lerp(kuru.lerp(Color("8a7a5c"), 0.3), smoothstep(z0, lerpf(z0, s, 0.4), z))
		c = c.lerp(islak, smoothstep(lerpf(z0, s, 0.35), s - 0.15, z + 0.35 * nz.get_noise_2d(x * 6.0, z * 6.0)))
		return c.darkened(0.06 + 0.06 * nz.get_noise_2d(x * 11.0, z * 11.0))
	var nx := clampi(int((x1 - x0) / 0.9), 8, 260)
	parent.add_child(LowPoly.terrain(x0, x1, z0, z_su + 3.6, nx, 12, hf, cf))
	var km := kopuk_mat(su_y + (parent.global_position.y if parent.is_inside_tree() else 0.0), dalga)
	var ag := Gemi.Ag.new()
	var n := nx
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		var s: float = su.call(x)
		for k in 9:
			var v := k / 8.0
			var kz := s - 1.0 + v * 3.6
			ag.v.append(Vector3(x, float(hf.call(x, kz)), kz))
			ag.n.append(Vector3.UP)
			ag.c.append(Color.WHITE)
			ag.u.append(Vector2(x, v))
	ag.izgara(0, n + 1, 9, false)
	var mi: MeshInstance3D = Gemi._koy(parent, ag, km, "KiyiKopugu")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	return hf


# ---------------------------------------------------------------- taş rıhtım ve yamaç boyası

## Haliç'in güney kıyısındaki rıhtım ve sur altı yamacı (Landmarks1453.shore_mesh): 15 m'lik düz renkli yüzlerdi, kayıktan
## bakınca karton gibi duruyordu. Köşe rengi kalır; dik yüzler kesme taş örgüsü ve yosun, yatık yüzler ot, toprak, çakıl
## alır; suyun kenarındaki beyaz şerit gelip giden köpüğe döner.
const KIYI := """shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;
uniform sampler2DArray zemin_renk : filter_linear_mipmap_anisotropic, repeat_enable;      // zeminin el boyaması dokusu (1 kuru ot, 2 toprak, 4 çakıl)
uniform float zemin_var = 0.0;
varying vec3 wp;
varying vec3 wn;
varying float vy;
float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float gur(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
vec3 zem(vec2 g, float kat, vec3 ort, float olcek, float k) {      // dokunun rengi değil oranı: boya paletten gelir
	vec3 a = texture(zemin_renk, vec3(g / olcek, kat)).rgb;
	vec3 b = texture(zemin_renk, vec3(vec2(g.x * 0.8 - g.y * 0.6, g.x * 0.6 + g.y * 0.8) / (olcek * 1.37) + 0.29, kat)).rgb;
	return pow(clamp(mix(a, b, k) / ort, vec3(0.25), vec3(2.0)), vec3(2.0));
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vy = VERTEX.y;
}
void fragment() {
	vec3 c = COLOR.rgb;
	float px = length(fwidth(wp));
	float yakin = clamp(1.5 - px * 7.0, 0.0, 1.0);
	float ay = abs(wn.y);
	// Saydamlığı 0,5–1 arası köşeler: eteğin üst kenarı. Kuru ota döner ve öbek öbek seyrelir (yamaca çizgi gibi dayanıyordu)
	float sey = COLOR.a > 0.5 ? clamp((1.0 - COLOR.a) * 2.0, 0.0, 1.0) : 0.0;
	if (sey > 0.02 && gur(wp.xz * 1.1) * 0.45 + gur(wp.xz * 3.7 + 9.0) * 0.35 + gur(wp.xz * 11.0) * 0.2 < sey * 0.86 - 0.06) { discard; }
	if (COLOR.a < 0.5) {      // ahşap (kıyı kulübesi): tahta boyunca ince damar, güneş yanığı
		vec2 yd = normalize(wn.xz + vec2(1e-4, 0.0));
		vec2 ag = ay < 0.42 ? vec2(dot(wp.xz, vec2(-yd.y, yd.x)), wp.y) : wp.zx;
		float dm = gur(vec2(ag.x * 1.3, ag.y * 34.0)) * 0.6 + gur(vec2(ag.x * 3.1, ag.y * 85.0)) * 0.4;
		c *= mix(1.0, 0.66 + 0.62 * dm, yakin) * (0.84 + 0.3 * gur(ag * 1.7 + 5.0));
	} else if (min(c.r, min(c.g, c.b)) > 0.62 && ay > 0.9) {
		float d = gur(wp.xz * 0.9 + vec2(TIME * 0.12, -TIME * 0.07)) * 0.6 + gur(wp.xz * 2.7 - vec2(TIME * 0.2, 0.0)) * 0.4;
		if (d < 0.5 + 0.09 * sin(TIME * 0.9 + wp.z * 0.21)) { discard; }
		c = vec3(0.62, 0.68, 0.70);
	} else if (ay < 0.42) {
		vec2 y = normalize(wn.xz + vec2(1e-4, 0.0));
		float u = dot(wp.xz, vec2(-y.y, y.x));
		// elle yontulmuş taş: sıralar hafif dalgalı, taş boyu sıradan sıraya değişir (cetvelle çizilmiş siyah derz oyuncak tuğla gibiydi)
		float hy = wp.y + (gur(vec2(u * 0.8, wp.y * 0.9)) - 0.5) * 0.09;
		float sr = floor(hy / 0.42);
		float en = 0.62 + 0.55 * h1(vec2(sr, 9.0));
		float uu = (u + (gur(vec2(u * 1.7, wp.y * 2.6) + 9.0) - 0.5) * 0.1) / en + 0.5 * mod(sr, 2.0) + 0.25 * h1(vec2(sr, 3.0));
		vec2 ic = vec2(fract(uu) * en, fract(hy / 0.42) * 0.42);
		float kn = min(min(ic.x, en - ic.x), min(ic.y, 0.42 - ic.y));
		float t = h1(vec2(floor(uu), sr));
		c *= mix(1.0, 0.74 + 0.42 * t, yakin) * (0.78 + 0.4 * gur(vec2(u, wp.y) * 2.6));
		c *= mix(1.0, 0.8 + 0.4 * (gur(vec2(u, wp.y) * 13.0) * 0.6 + gur(vec2(u, wp.y) * 37.0) * 0.4), yakin);
		c *= mix(0.92, mix(0.6, 1.0, smoothstep(0.004, 0.04, kn + 0.022 * (gur(vec2(u, wp.y) * 9.0) - 0.4))), yakin);
		c = mix(c, vec3(0.055, 0.075, 0.03), 0.42 * smoothstep(0.52, 0.8, gur(vec2(u * 0.8, wp.y * 0.5) + 7.0)));
		// koyu istinat ve rıhtım taşı gölgede kapkara levha gibi duruyordu (arkasındaki sur açık): koyu renk yukarı çekilir
		c *= mix(1.75, 1.0, smoothstep(0.12, 0.42, dot(COLOR.rgb, vec3(0.3, 0.59, 0.11))));
	} else {
		float iri = gur(wp.xz * 0.16 + 3.0);
		float orta = gur(wp.xz * 0.75);
		float ufak = gur(wp.xz * 3.1) * 0.6 + gur(wp.xz * 8.3) * 0.4;
		float ot = smoothstep(0.42, 0.62, iri * 0.55 + orta * 0.45);
		vec3 toprak = mix(vec3(0.17, 0.125, 0.075), vec3(0.27, 0.22, 0.145), orta);
		vec3 cim = mix(vec3(0.085, 0.115, 0.035), vec3(0.20, 0.20, 0.075), ufak);
		c = mix(c, mix(toprak, cim, ot), 0.62);
		c *= mix(1.0, mix(0.62 + 0.72 * ufak, 0.86 + 0.28 * ufak, zemin_var), 0.35 + 0.65 * yakin);
		// yakından kamuflaj lekesi gibi duran gri düz benekler yerine zeminin kendi toprak, kuru ot ve çakıl dokusu
		if (zemin_var > 0.5) {
			float kr = smoothstep(0.41, 0.59, gur(wp.xz * 0.23 + 5.0));
			float ck = smoothstep(0.56, 0.72, gur(wp.xz * 0.42 + 11.0)) * (1.0 - ot);
			// dik yamaçta doku yamaç boyunca açılır (yukarıdan serilince uzayıp bulanık çizgiler oluyordu)
			vec2 g = wp.xz - normalize(wn.xz + vec2(1e-5, 0.0)) * vy * sqrt((1.0 - ay) / (1.0 + ay));
			vec3 dt = mix(zem(g, 2.0, vec3(0.532, 0.375, 0.223), 3.5, kr), zem(g, 1.0, vec3(0.643, 0.534, 0.246), 3.0, kr), ot);
			vec3 dc = zem(g, 4.0, vec3(0.573, 0.533, 0.479), 2.2, kr);
			c = mix(c, vec3(0.25, 0.225, 0.18), ck * 0.45) * mix(vec3(1.0), mix(dt, dc, ck), 0.8);
		} else {
			c = mix(c, vec3(0.36, 0.33, 0.27), yakin * 0.7 * step(0.80, gur(wp.xz * 5.2 + 11.0)) * (1.0 - ot));
		}
		// Uzaktan (yarım kilometre) ince doku ortalamaya iner, yamaç tek renk levha kalıyordu: kuru ot açıklığı, fundalık, tarla
		float uz = smoothstep(240.0, 480.0, length(wp - CAMERA_POSITION_WORLD));
		if (uz > 0.0) {
			float ac = smoothstep(0.46, 0.66, gur(wp.xz * vec2(0.075, 0.03) + 2.0) * 0.65 + gur(wp.xz * vec2(0.21, 0.08)) * 0.35);
			float fu = smoothstep(0.54, 0.7, gur(wp.xz * vec2(0.16, 0.07) + 31.0));
			c = mix(c, vec3(0.44, 0.38, 0.22), uz * ac * 0.62);
			c *= 1.0 - uz * fu * 0.5;
		}
		c = mix(c, vec3(0.40, 0.355, 0.19) * (0.72 + 0.5 * ufak), smoothstep(0.0, 0.7, sey) * 0.75);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
"""
static var _kiyi_m: ShaderMaterial

static func kiyi_mat() -> ShaderMaterial:
	if _kiyi_m == null:
		var sh := Shader.new()
		sh.code = KIYI
		_kiyi_m = ShaderMaterial.new()
		_kiyi_m.shader = sh
		const ZR := "res://assets/textures/zemin_el/zemin_renk.jpg"
		if ResourceLoader.exists(ZR):
			_kiyi_m.set_shader_parameter("zemin_renk", load(ZR))
			_kiyi_m.set_shader_parameter("zemin_var", 1.0)
	return _kiyi_m


## Yaprak kümeli çalı, servi, incir: yer {"cali": [Transform3D], "servi": [...], "cinar": [...]} (ölçek 1 = bir metre boy)
## "defne" ve "incir" kitten gelir; renkler verilirse örnek renkleri ondan seçilir (güneş arkadan gelen yamaçta açık tonlar)
static func bitkiler(parent: Node3D, yer: Dictionary, uzak := 900.0, renkler: Array = []) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 41
	for t: Array in [["cali", 1.2], ["servi", 7.0], ["cinar", 6.5], ["defne", 4.2], ["incir", 5.0]]:
		var l: Array = yer.get(t[0], [])
		if l.is_empty():
			continue
		var xf: Array = []
		var rk: Array = []
		for x: Transform3D in l:
			xf.append(Transform3D(x.basis.scaled(Vector3.ONE / float(t[1])), x.origin))
			rk.append(Color.WHITE.darkened(rn.randf_range(0.0, 0.28)))
			if not renkler.is_empty():
				rk[-1] = (renkler[rn.randi() % renkler.size()] as Color) * rn.randf_range(0.88, 1.06) * (0.62 if t[0] == "incir" else 1.0)      # incirin yaprağı kitte zaten açık
		var kit: Dictionary = preload("res://scripts/level/bitki_kit.gd").TUR
		var ag_: ArrayMesh = Scenery.AgacKume.kit_ag(t[0], kit[t[0]], 1) if t[0] in ["defne", "incir"] else Scenery.AgacKume.ag(t[0], t[1])
		var mi: MultiMeshInstance3D = Scenery.scatter(parent, ag_, xf, rk)
		mi.name = "Kiyi_" + String(t[0])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = uzak
		mi.set_meta("no_walk", true)


# ---------------------------------------------------------------- liman yükü (halic_kit)

static var _balya_m: Material

## Balya yığını (yün, kumaş): bezine sarılı, urganla boğulmuş, urganların arasında kabaran denkler. pos: yığının taban ortası;
## nx × 1,0 m, nz × 0,6 m, kat × 0,5 m. Tek ağ; çarpışması çağıranın
static func balya_yigini(parent: Node3D, pos: Vector3, nx: int, nz: int, kat: int, renk: Color) -> void:
	var ag := Gemi.Ag.new()
	var rn := RandomNumberGenerator.new()
	rn.seed = 911 + nx * 7 + nz * 3 + kat + int(absf(pos.x) * 10.0)
	for l in kat:
		for i in nx:
			for j in nz:
				var o := Vector3((i + 0.5) - nx * 0.5, 0.5 * l + 0.25, (j + 0.5) * 0.6 - nz * 0.3)
				_balya(ag, Transform3D(Basis.from_euler(Vector3(0, rn.randf_range(-0.05, 0.05), rn.randf_range(-0.02, 0.02))), o), Vector3(0.485, 0.25, 0.29) * rn.randf_range(0.97, 1.02), renk.darkened(rn.randf() * 0.16), rn)
	if _balya_m == null:
		var m := Gemi._iki_yuz().duplicate() as Material
		m.next_pass = null
		_balya_m = m
	var mi: MeshInstance3D = Gemi._koy(parent, ag, _balya_m, "Balya")
	mi.position = pos


static func _balya(ag: Gemi.Ag, xf: Transform3D, r: Vector3, renk: Color, rn: RandomNumberGenerator) -> void:
	var ilk := ag.v.size()
	var su := 21      # x boyunca halka
	var sv := 17      # çevre
	var fz := rn.randf() * TAU
	for i in su:
		var t := -1.0 + 2.0 * i / (su - 1)
		var uc := pow(maxf(1.0 - pow(absf(t), 7.0), 0.0), 0.32)      # uçlar yastık gibi yuvarlanır
		var bog := 0.0
		for b: float in [-0.52, 0.0, 0.52]:
			bog = maxf(bog, exp(-pow((t - b) / 0.05, 2.0)))
		for k in sv:
			var a := TAU * k / (sv - 1)
			var c := cos(a)
			var s := sin(a)
			var q := pow(pow(absf(c), 5.0) + pow(absf(s), 5.0), -0.2)      # köşeleri yumuşak dörtgen kesit
			var kir := 0.018 * sin(t * 23.0 + fz + 2.0 * sin(a * 3.0)) * (1.0 - bog) + 0.012 * sin(a * 9.0 + t * 7.0 + fz)
			var y := (1.0 - 0.07 * bog + kir) * uc * q
			var p := Vector3(t * r.x, s * y * r.y, c * y * r.z)
			var nn := Vector3(signf(t) * pow(absf(t), 9.0) * 1.4, s * absf(s) / r.y * r.z, c * absf(c)).normalized()
			ag.v.append(xf * p)
			ag.n.append((xf.basis * nn).normalized())
			ag.c.append(renk.darkened(0.42 * bog + clampf(-kir * 9.0, 0.0, 0.22) + 0.12 * float(s < -0.5)))
			ag.u.append(Vector2(t, a))
	ag.izgara(ilk, su, sv, false)      # yüz yönü tersti: balya ışık görmüyor, gri taş gibi duruyordu
	for b: float in [-0.52, 0.0, 0.52]:
		var on := Vector3.INF
		for k in 21:
			var a := TAU * k / 20.0
			var q := pow(pow(absf(cos(a)), 5.0) + pow(absf(sin(a)), 5.0), -0.2) * 0.955
			var p := xf * Vector3(b * r.x, sin(a) * q * r.y, cos(a) * q * r.z)
			if on != Vector3.INF:
				silindir(ag, on, p, 0.013, 0.013, Color("8a6e40") if k % 2 == 0 else Color("a58a58"), 5)
			on = p


## Liman ağızlarındaki su: water.gdshader'ın durgun hâli (düz mavi saydam levhaydı)
static func liman_suyu(parent: Node3D, boy: Vector2, pos: Vector3) -> MeshInstance3D:
	var w := MeshInstance3D.new()
	w.name = "LimanSuyu"
	var pm := PlaneMesh.new()
	pm.size = boy
	pm.subdivide_width = clampi(int(boy.x / 3.0), 1, 60)
	pm.subdivide_depth = clampi(int(boy.y / 3.0), 1, 40)
	w.mesh = pm
	if _liman_su == null:
		_liman_su = ShaderMaterial.new()
		_liman_su.shader = load("res://assets/shaders/water.gdshader")
		_liman_su.set_shader_parameter("wave_height", 0.07)
		_liman_su.set_shader_parameter("shore_z", 1.0e6)
	w.material_override = _liman_su
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.position = pos
	parent.add_child(w)
	return w


static var _liman_su: ShaderMaterial


# ---------------------------------------------------------------- ordugâh ateşi (uzak ve orta uzaklık)

static var _ates_ag: ArrayMesh

## Dağınık ordugâh ateşleri (havada duran parlak kürelerdi): taş halka, çatılmış yanık odunlar, üstünde alev ve sıcak ışıma.
## xs: [Transform3D (tabanı yerde), …]; üç çizim, ışık yok
static func atesler(parent: Node3D, xs: Array) -> void:
	if xs.is_empty():
		return
	if _ates_ag == null:
		var ag := Gemi.Ag.new()
		var rn := RandomNumberGenerator.new()
		rn.seed = 77
		for i in 9:
			var a := TAU * i / 9.0 + rn.randf_range(-0.12, 0.12)
			var r := rn.randf_range(0.1, 0.15)
			torna(ag, Transform3D(Basis(Vector3.UP, a * 2.3).scaled(Vector3(1.25, 0.8, 1.0)), Vector3(cos(a) * 0.52, 0.0, sin(a) * 0.52)), [Vector2(r * 0.95, -0.05), Vector2(r, r * 0.4), Vector2(r * 0.72, r * 1.05), Vector2(0.0, r * 1.25)], Color("5a5650").darkened(rn.randf() * 0.35), 6)
		for i in 6:
			var a := TAU * i / 6.0 + rn.randf_range(-0.2, 0.2)
			var d := Vector3(cos(a), 0, sin(a))
			silindir(ag, d * 0.42 + Vector3(0, 0.03, 0), d * -0.05 + Vector3(0, rn.randf_range(0.3, 0.4), 0), 0.05, 0.035, Color("2c2018").darkened(rn.randf() * 0.4), 6)
		_ates_ag = ag.bitir()
	var mi: MultiMeshInstance3D = Scenery.scatter(parent, _ates_ag, xs, [], Gemi._iki_yuz())
	mi.name = "AtesYeri"
	mi.visibility_range_end = 130.0
	mi.set_meta("no_walk", true)
	var al: Array = []
	for x: Transform3D in xs:
		var k := x.basis.get_scale().x
		al.append(Transform3D(Basis.from_scale(Vector3.ONE * k * 0.9), x.origin + Vector3(0, 0.08, 0)))
	Flame.scatter_glows(parent, al, 0.75)
	Flame.scatter_flames(parent, al, 1.5)


static var _cadir: ArrayMesh

## Uzak ordugâh çadırı: dik etek, saçaklı ve içe çökük külah, kuşak, aralık kapı, sekiz gergi ipi, direk ucu.
## Taban orijinde, yarıçap 2,4 m; rengi örnek rengiyle çarpılır (yan yana iki düz silindirdi)
static func cadir_ag() -> ArrayMesh:
	if _cadir:
		return _cadir
	var ag := Gemi.Ag.new()
	var ak := Color(1, 1, 1)
	var ku := Color(0.66, 0.24, 0.2)
	torna(ag, Transform3D.IDENTITY, [Vector2(2.46, -0.3), Vector2(2.42, 0.22), Vector2(2.36, 1.22), Vector2(2.36, 1.5), Vector2(2.66, 1.42), Vector2(2.6, 1.6), Vector2(1.72, 2.12), Vector2(0.98, 2.82), Vector2(0.42, 3.62), Vector2(0.09, 4.2)],
		ak, 16, [Color(0.62, 0.57, 0.5), ak, ku, Color(0.6, 0.57, 0.52), ku, Color(0.95, 0.94, 0.92), Color(0.9, 0.89, 0.87), Color(0.84, 0.83, 0.8), Color(0.78, 0.75, 0.7)])
	silindir(ag, Vector3(0, 4.1, 0), Vector3(0, 4.85, 0), 0.05, 0.035, Color(0.36, 0.26, 0.18), 5)
	torna(ag, Transform3D(Basis(), Vector3(0, 4.8, 0)), [Vector2(0.0, 0.0), Vector2(0.11, 0.09), Vector2(0.05, 0.22), Vector2(0.0, 0.42)], Color(0.85, 0.66, 0.26), 6)
	# Aralık kapı: karanlık iç, iki yana toplanmış perde
	ag.dort(Vector3(-0.42, -0.1, 2.44), Vector3(0.42, -0.1, 2.44), Vector3(0.12, 1.32, 2.405), Vector3(-0.12, 1.32, 2.405), Vector3.BACK, Color(0.1, 0.08, 0.06))
	for sx: float in [-1.0, 1.0]:
		silindir(ag, Vector3(sx * 0.47, -0.1, 2.42), Vector3(sx * 0.13, 1.36, 2.43), 0.1, 0.05, Color(0.8, 0.77, 0.7), 5)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var d := Vector3(sin(a), 0, cos(a))
		silindir(ag, d * 2.62 + Vector3(0, 1.5, 0), d * 3.9 + Vector3(0, -0.15, 0), 0.022, 0.022, Color(0.5, 0.43, 0.32), 3)
		silindir(ag, d * 3.95 + Vector3(0, 0.2, 0), d * 3.85 + Vector3(0, -0.3, 0), 0.05, 0.04, Color(0.34, 0.25, 0.17), 4)
	_cadir = ag.bitir()
	return _cadir


## Çadır kümeleri: xs [Transform3D], renkler [Color]; bölge bölge çoklu ağ (görünmeyen kesit çizilmez)
static func cadirlar(parent: Node3D, xs: Array, renkler: Array, hucre := 260.0) -> void:
	var gr := {}
	for i in xs.size():
		var o: Vector3 = (xs[i] as Transform3D).origin
		var k := Vector2i(floori(o.x / hucre), floori(o.z / hucre))
		if not gr.has(k):
			gr[k] = [[], []]
		gr[k][0].append(xs[i])
		gr[k][1].append(renkler[i])
	for k: Vector2i in gr:
		Scenery.scatter(parent, cadir_ag(), gr[k][0], gr[k][1]).name = "Cadirlar"


## Rıhtım amforası: sivri dipli gövde, dar boyun, iki kulp, mantar tıpa (top ve kutuydu). ag'a ekler; egim: yaslanma (derece)
static func amfora(ag, p: Vector3, yaw := 0.0, k := 1.0, renk := Color("b5794c"), egim := 0.0) -> void:
	var xf := Transform3D((Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, deg_to_rad(egim))).scaled(Vector3.ONE * k), p)
	torna(ag, xf, [Vector2(0.035, 0.0), Vector2(0.06, 0.05), Vector2(0.15, 0.22), Vector2(0.205, 0.42), Vector2(0.21, 0.56), Vector2(0.17, 0.68), Vector2(0.085, 0.77), Vector2(0.066, 0.9), Vector2(0.092, 0.95), Vector2(0.092, 0.985), Vector2(0.05, 0.99)],
		renk, 14, [renk.darkened(0.3), renk.darkened(0.2), renk.darkened(0.07), renk, renk.lightened(0.06), renk.lightened(0.03), renk, renk.darkened(0.05), renk.lightened(0.08), renk.darkened(0.1)])
	torna(ag, xf, [Vector2(0.052, 0.96), Vector2(0.05, 1.005), Vector2(0.0, 1.012)], Color("8a6a46"), 10)
	for sx: float in [-1.0, 1.0]:
		var y := [Vector3(sx * 0.07, 0.915, 0), Vector3(sx * 0.15, 0.9, 0), Vector3(sx * 0.175, 0.8, 0), Vector3(sx * 0.145, 0.69, 0)]
		for i in 3:
			silindir(ag, xf * (y[i] as Vector3), xf * (y[i + 1] as Vector3), 0.021 * k, 0.021 * k, renk.darkened(0.06), 6)


## Yol boyunca hortum (dal, ip): renkler yol noktalarına sırayla dağılır
static func hortum(ag, yol: Array, r: float, renkler: Array, seg := 6, kapali := false) -> void:
	var i0: int = ag.v.size()
	var n := yol.size()
	for i in n:
		var p: Vector3 = yol[i]
		var o: Vector3 = yol[i - 1] if i > 0 else (yol[n - 2] if kapali else p)
		var s: Vector3 = yol[i + 1] if i < n - 1 else (yol[1] if kapali else p)
		var on := (s - o).normalized()
		var ya := on.cross(Vector3.UP if absf(on.y) < 0.9 else Vector3.RIGHT).normalized()
		var us := ya.cross(on)
		var c: Color = renkler[i % renkler.size()]
		for k in seg + 1:
			var a := TAU * k / seg
			var nn := ya * cos(a) + us * sin(a)
			ag.v.append(p + nn * r)
			ag.n.append(nn)
			ag.c.append(c.darkened(0.22) if nn.y < -0.3 else c)
			ag.u.append(Vector2.ZERO)
	ag.izgara(i0, n, seg + 1, false)


static var _sepet_ag: ArrayMesh
static var _meyve_ag: ArrayMesh
static var _sarim_ag: ArrayMesh

## Söğüt örgüsü sepet (boy 0,3, ağız yarıçapı 0,31): on yedi dikme, aralarından bir önden bir arkadan geçen tek sarmal
## dal, burma ağız, iki kulp
static func sepet_ag() -> ArrayMesh:
	if _sepet_ag != null:
		return _sepet_ag
	var ag := Gemi.Ag.new()
	const H := 0.3
	const D := 17
	var rr := func(y: float) -> float: return lerpf(0.215, 0.305, pow(clampf(y / H, 0.0, 1.0), 0.75))
	var dal := [Color("9c7748"), Color("a8834f"), Color("94703f"), Color("8a673a"), Color("a27c4a"), Color("7f5d34"), Color("9a7546")]
	var yol: Array = []
	var tur := 9
	for i in tur * 34 + 1:
		var a := i / 34.0 * TAU
		var y := 0.018 + (H - 0.03) * i / (tur * 34.0)
		var r: float = float(rr.call(y)) + 0.0105 * cos(a * D * 0.5)
		yol.append(Vector3(cos(a) * r, y, sin(a) * r))
	hortum(ag, yol, 0.0162, dal, 6)
	for k in D:      # dikmeler
		var a := TAU * k / D
		var l: Array = []
		for j in 4:
			var y := j / 3.0 * H
			l.append(Vector3(cos(a) * float(rr.call(y)), y, sin(a) * float(rr.call(y))))
		hortum(ag, l, 0.0085, [Color("6f5130")], 5)
	for f in 2:      # burma ağız
		var l: Array = []
		for i in 52:
			var a := TAU * i / 51.0
			var b := a * 12.0 + f * PI
			l.append(Vector3(cos(a), 0, sin(a)) * (0.305 + 0.013 * cos(b)) + Vector3(0, H + 0.013 * sin(b), 0))
		hortum(ag, l, 0.0135, [Color("8d6a3c"), Color("a07a46")], 6)
	for sx: float in [-1.0, 1.0]:      # kulplar
		for f in 2:
			var l: Array = []
			for i in 11:
				var t := i / 10.0
				l.append(Vector3(sx * (0.31 + 0.03 * sin(t * PI) + 0.008 * cos(t * 14.0 + f * PI)), H - 0.02 + 0.1 * sin(t * PI), lerpf(-0.09, 0.09, t) + 0.008 * sin(t * 14.0 + f * PI)))
			hortum(ag, l, 0.0095, [Color("8a673a"), Color("9c7748")], 5)
	# İç astar ve taban: dalların arasından öte taraf görünmesin
	torna(ag, Transform3D.IDENTITY, [Vector2(0.0, 0.012), Vector2(0.2, 0.012), Vector2(0.255, 0.12), Vector2(0.289, H)], Color("4a3520"), D)
	_sepet_ag = ag.bitir()
	return _sepet_ag


## Sepetin içindeki on üç meyve: yumuşak yüzlü, sapı çukurunda (renk: örnek rengi)
static func meyve_ag() -> ArrayMesh:
	if _meyve_ag != null:
		return _meyve_ag
	var ag := Gemi.Ag.new()
	var pr := [Vector2(0.0, -0.86), Vector2(0.4, -0.88), Vector2(0.78, -0.58), Vector2(0.98, -0.08), Vector2(0.95, 0.36), Vector2(0.72, 0.7), Vector2(0.4, 0.84), Vector2(0.16, 0.76), Vector2(0.0, 0.62)]
	var yer: Array = []
	for k in 8:
		yer.append(Vector3(cos(k * TAU / 8.0) * 0.195, 0.268 + 0.012 * sin(k * 2.0), sin(k * TAU / 8.0) * 0.195))
	for k in 4:
		yer.append(Vector3(cos(k * TAU / 4.0 + 0.4) * 0.088, 0.322 + 0.01 * sin(k * 3.0), sin(k * TAU / 4.0 + 0.4) * 0.088))
	yer.append(Vector3(0.01, 0.385, 0.0))
	for k in yer.size():
		var b := Basis.from_euler(Vector3(0.9 * sin(k * 2.3), k * 1.7, 0.9 * cos(k * 3.1)))
		var r := 0.074 + 0.006 * sin(k * 1.9)
		var ton := Color.WHITE.darkened(0.1 + 0.1 * sin(k * 2.7))
		var i0: int = ag.v.size()
		for j in pr.size():
			var o: Vector2 = pr[maxi(j - 1, 0)]
			var s: Vector2 = pr[mini(j + 1, pr.size() - 1)]
			var tg := (s - o).normalized()
			for m in 13:
				var a := TAU * m / 12.0
				var q: Vector2 = pr[j]
				ag.v.append((yer[k] as Vector3) + b * Vector3(cos(a) * q.x, q.y, sin(a) * q.x) * r)
				ag.n.append(b * Vector3(cos(a) * tg.y, -tg.x, sin(a) * tg.y).normalized())
				ag.c.append(ton.darkened(0.3 if j > 6 or j < 1 else 0.06 * absf(sin(m * 1.3 + k))))
				ag.u.append(Vector2.ZERO)
		ag.izgara(i0, pr.size(), 13, false)
		silindir(ag, (yer[k] as Vector3) + b * Vector3(0, 0.6, 0) * r, (yer[k] as Vector3) + b * Vector3(0.12, 1.15, 0.05) * r, 0.005, 0.004, Color("4a3624"), 5)
	_meyve_ag = ag.bitir()
	return _meyve_ag


## Dressing'in toplu sepetleri: [[dönüşüm, meyve rengi], …]
static func sepet_toplu(parent: Node3D, l: Array) -> void:
	if l.is_empty():
		return
	var xs: Array = []
	var rk: Array = []
	for e: Array in l:
		xs.append(e[0])
		rk.append((e[1] as Color).darkened(0.12))
	for m: ArrayMesh in [sepet_ag(), meyve_ag()]:
		var mi: MultiMeshInstance3D = Scenery.scatter(parent, m, xs, [] if m == _sepet_ag else rk, Gemi._iki_yuz())
		mi.name = "OrguSepet" if m == _sepet_ag else "SepetMeyve"
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.visibility_range_end = 110.0


## Üst üste sarılmış halat kangalı (kat: sarım katı; her katta dış ve iç halka), ucu yere sarkıp uzar. Tek katlı sarmal
## yerde yassı paspas gibi duruyordu
static func kangal(parent: Node3D, p: Vector3, r := 0.5, kat := 4, kal := 0.05, renk := Color("b89a6a"), yon := 0.0) -> MeshInstance3D:
	var yol: Array = []
	var N := 20
	for j in kat:
		for i in N * 2:
			var t := float(i) / N      # 0..2: önce bir halka, sonra öteki
			var ic := smoothstep(0.86, 1.14, t)
			if j % 2 == 1:
				ic = 1.0 - ic
			var a := yon + (j * 2 + t) * TAU
			var rr := r - ic * kal * 1.95 + 0.3 * kal * sin(a * 2.0 + j * 1.9) + 0.2 * kal * sin(a * 5.0 + j)
			yol.append(p + Vector3(cos(a) * rr, kal * (1.0 + 1.72 * j) + 0.22 * kal * sin(a * 3.0 + j * 2.3), sin(a) * rr))
	var b := Basis(Vector3.UP, -yon)
	for q: Vector3 in [Vector3(r + kal * 1.2, kal * (1.72 * kat - 1.2), r * 0.42), Vector3(r + kal * 2.3, kal * 0.95 * kat, r * 0.7), Vector3(r + kal * 3.2, kal, r * 1.05), Vector3(r * 1.12 + kal * 2.0, kal, r * 1.6), Vector3(r * 0.8, kal, r * 2.15), Vector3(r * 0.65, kal, r * 2.7)]:
		yol.append(p + b * q)
	var mi := MeshInstance3D.new()
	mi.name = "Kangal"
	mi.set_meta("no_walk", true)
	mi.mesh = Stage.rope_mesh(yol, kal, renk)
	mi.material_override = Stage.rope_material()
	parent.add_child(mi)
	return mi


## Yakından bakılan fıçı: 22 tahta, yuvarlak kapak (Props.fici_ag'ın kapağı köşeli, tahtası kabaydı). tur: 0 düz kapak ve
## yanında tıkaç, 1 kapağında kuşak tahtası, 2 ağzı açık, içi katran
static var _fici_ince := {}
static func fici_ince(tur: int, r := 0.41, h := 1.2, renk := Color("6b4a2e")) -> ArrayMesh:
	var key := "%d|%.3f|%.3f|%s" % [tur, r, h, renk.to_html()]
	if _fici_ince.has(key):
		return _fici_ince[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + tur
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dort := func(p: Array, n: Array, k: Color) -> void:
		for u: Array in [[0, 1, 2], [0, 2, 3]]:
			var ters: bool = ((p[u[1]] as Vector3) - p[u[0]]).cross((p[u[2]] as Vector3) - p[u[0]]).dot(n[u[0]]) > 0.0
			for i: int in ([u[0], u[2], u[1]] if ters else u):
				st.set_color(k)
				st.set_normal(n[i])
				st.add_vertex(p[i])
	var yar := func(v: float) -> float: return r * (0.985 - 0.115 * v * v)
	var hal := func(a: float, rr: float, y: float) -> Vector3: return Vector3(cos(a) * rr, y, sin(a) * rr)
	const N := 22
	var dv := [-1.0, -0.66, -0.33, 0.0, 0.33, 0.66, 1.0]
	var pay := [0.0, 0.07, 0.93, 1.0]
	var dr := [0.976, 1.0, 1.0, 0.976]
	for i in N:
		var ton := renk.darkened(rng.randf() * 0.24).lightened(rng.randf() * 0.08)
		for j in 6:
			for y in 3:
				var p: Array = []
				var n: Array = []
				for k: Array in [[y, j], [y + 1, j], [y + 1, j + 1], [y, j + 1]]:
					var a := TAU * (i + float(pay[k[0]])) / N
					var v: float = dv[k[1]]
					p.append(hal.call(a, float(yar.call(v)) * float(dr[k[0]]), v * h * 0.5))
					n.append(Vector3(cos(a), 0.2 * v, sin(a)).normalized())
				dort.call(p, n, ton.darkened(0.42 if y != 1 else (0.1 if j == 0 else 0.0)))
		var a0 := TAU * i / N
		var a1 := TAU * (i + 1) / N
		var am := (a0 + a1) * 0.5
		for s: float in [-1.0, 1.0]:
			var ro: float = float(yar.call(1.0)) * 0.99
			var ri := ro - 0.026
			var yy := s * h * 0.5
			var de := 0.3 if tur == 2 and s > 0.0 else 0.045
			var yk := [Vector3(0, s, 0), Vector3(0, s, 0), Vector3(0, s, 0), Vector3(0, s, 0)]
			dort.call([hal.call(a0, ro, yy), hal.call(a1, ro, yy), hal.call(a1, ri, yy), hal.call(a0, ri, yy)], yk, ton.lightened(0.08))
			var ice := -Vector3(cos(am), 0, sin(am))
			dort.call([hal.call(a0, ri, yy), hal.call(a1, ri, yy), hal.call(a1, ri, yy - s * de), hal.call(a0, ri, yy - s * de)], [ice, ice, ice, ice], ton.darkened(0.45))
	var rk: float = float(yar.call(1.0)) * 0.99 - 0.024
	for s: float in [-1.0, 1.0]:
		var acik := tur == 2 and s > 0.0
		var ky := s * (h * 0.5 - (0.3 if acik else 0.045))
		var ust := [Vector3(0, s, 0), Vector3(0, s, 0), Vector3(0, s, 0), Vector3(0, s, 0)]
		for k in 6:
			var tk := Color("14110f") if acik else renk.darkened(0.05 + rng.randf() * 0.22)
			for m in 7:      # 0 ve 6: tahtanın derze inen koyu kenarı
				var x0: float = -rk + 2.0 * rk * (k + [0.0, 0.03, 0.22, 0.41, 0.59, 0.78, 0.97][m]) / 6.0
				var x1: float = -rk + 2.0 * rk * (k + [0.03, 0.22, 0.41, 0.59, 0.78, 0.97, 1.0][m]) / 6.0
				var z0 := sqrt(maxf(rk * rk - x0 * x0, 0.0))
				var z1 := sqrt(maxf(rk * rk - x1 * x1, 0.0))
				dort.call([Vector3(x0, ky, -z0), Vector3(x1, ky, -z1), Vector3(x1, ky, z1), Vector3(x0, ky, z0)], ust, tk if acik else tk.darkened(0.55 if m in [0, 6] else 0.0))
	var dm := Color("4a4644")
	for v: float in [-0.93, -0.72, -0.36, 0.36, 0.72, 0.93]:
		var bh := (0.05 if absf(v) > 0.8 else 0.036) / h
		var dk := dm.darkened(rng.randf() * 0.25).lerp(Color("5e4436"), rng.randf() * 0.4)
		for i in 28:
			var a0 := TAU * i / 28.0
			var a1 := TAU * (i + 1) / 28.0
			var n0 := Vector3(cos(a0), 0, sin(a0))
			var n1 := Vector3(cos(a1), 0, sin(a1))
			var ra: float = float(yar.call(v - bh)) + 0.007
			var rb: float = float(yar.call(v + bh)) + 0.007
			var ya := (v - bh) * h * 0.5
			var yb := (v + bh) * h * 0.5
			dort.call([hal.call(a0, ra, ya), hal.call(a1, ra, ya), hal.call(a1, rb, yb), hal.call(a0, rb, yb)], [n0, n1, n1, n0], dk)
			dort.call([hal.call(a0, rb, yb), hal.call(a1, rb, yb), hal.call(a1, rb - 0.02, yb), hal.call(a0, rb - 0.02, yb)], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], dk.lightened(0.1))
			dort.call([hal.call(a0, ra, ya), hal.call(a1, ra, ya), hal.call(a1, ra - 0.02, ya), hal.call(a0, ra - 0.02, ya)], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], dk.darkened(0.3))
	if tur == 1:      # kapağı tutan kuşak tahtası (iki ucu çemberin altında)
		for s: float in [-1.0, 1.0]:
			var y0 := s * (h * 0.5 - 0.045)
			var y1 := s * (h * 0.5 - 0.014)
			var L := rk * 0.97
			var tk := renk.lightened(0.05)
			dort.call([Vector3(-L, y1, -0.05), Vector3(L, y1, -0.05), Vector3(L, y1, 0.05), Vector3(-L, y1, 0.05)], [Vector3(0, s, 0), Vector3(0, s, 0), Vector3(0, s, 0), Vector3(0, s, 0)], tk)
			for z: float in [-0.05, 0.05]:
				var nz := Vector3(0, 0, signf(z))
				dort.call([Vector3(-L, y0, z), Vector3(L, y0, z), Vector3(L, y1, z), Vector3(-L, y1, z)], [nz, nz, nz, nz], tk.darkened(0.3))
	else:      # karnında ahşap tıkaç
		for i in 10:
			var a0 := TAU * i / 10.0
			var a1 := TAU * (i + 1) / 10.0
			var x := r + 0.012
			var c0 := Vector3(0, cos(a0) * 0.032, sin(a0) * 0.032)
			var c1 := Vector3(0, cos(a1) * 0.032, sin(a1) * 0.032)
			dort.call([Vector3(x, 0, 0), Vector3(x, 0, 0) + c0, Vector3(x, 0, 0) + c1, Vector3(x, 0, 0)], [Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT], Color("b08a58"))
			dort.call([Vector3(r - 0.02, 0, 0) + c0, Vector3(r - 0.02, 0, 0) + c1, Vector3(x, 0, 0) + c1, Vector3(x, 0, 0) + c0], [c0.normalized(), c1.normalized(), c1.normalized(), c0.normalized()], Color("8a683e"))
	var m2 := st.commit()
	_fici_ince[key] = m2
	return m2


## Dövme demir çapa, yere yatık: gövde yerel +z boyunca (1,7 m), kollar +z ucunda x yönünde, ağaç çiposu halka ucunda dik
static func capa(ag, xf: Transform3D, k := 1.0) -> void:
	var c := Color("3d3b3a")
	xf = xf * Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO)
	kutu(ag, xf * Transform3D(Basis(Vector3.RIGHT, -0.055), Vector3(0, 0.11, 0)), Vector3(0.075, 0.075, 1.7), c, 0.014)
	var on := Vector3.INF
	for i in 11:      # yay kollar
		var t := -1.0 + i * 0.2
		var p := Vector3(t * 0.56, 0.07, 0.85 - 0.3 * t * t)
		if on != Vector3.INF:
			var kal := 0.044 - 0.016 * absf(t)
			silindir(ag, xf * on, xf * p, kal * k, kal * k, c.lightened(0.04 * (i % 2)), 8)
		on = p
	for sx: float in [-1.0, 1.0]:      # tırnaklar
		kutu(ag, xf * Transform3D(Basis(Vector3.UP, sx * 0.75), Vector3(sx * 0.52, 0.07, 0.6)), Vector3(0.2, 0.026, 0.24), c.darkened(0.1), 0.01)
		silindir(ag, xf * Vector3(0, 0.155, -0.7), xf * Vector3(sx * 0.62, 0.13, -0.7), 0.062 * k, 0.04 * k, Color("6a4c30"), 9)      # çipo
		silindir(ag, xf * Vector3(sx * 0.2, 0.152, -0.7), xf * Vector3(sx * 0.235, 0.151, -0.7), 0.068 * k, 0.068 * k, c, 9)
	on = Vector3.INF
	for i in 13:      # halka
		var a := TAU * i / 12.0
		var p := Vector3(0.1 * cos(a), 0.15 + 0.03 * sin(a), -0.93 + 0.1 * sin(a))
		if on != Vector3.INF:
			silindir(ag, xf * on, xf * p, 0.014 * k, 0.014 * k, c, 6)
		on = p


## Dressing'in toplu iskele babaları: yontma taş, boynunda dolanmış halat ve yere sarkan ucu
static func baba_toplu(parent: Node3D, xs: Array) -> void:
	if xs.is_empty():
		return
	if _baba == null:
		var ge := Node3D.new()      # taşın ağı ve malzemesi bir kez kurulsun
		baba(ge, Vector3.ZERO)
		ge.free()
	if _sarim_ag == null:
		var yol: Array = []
		for i in 43:
			var a := i / 42.0 * TAU * 3.0
			yol.append(Vector3(cos(a) * 0.197, 0.355 + 0.1 * i / 42.0, sin(a) * 0.197))
		yol.append_array([Vector3(0.23, 0.38, 0.06), Vector3(0.245, 0.24, 0.1), Vector3(0.27, 0.1, 0.14), Vector3(0.34, 0.03, 0.21), Vector3(0.47, 0.025, 0.3), Vector3(0.62, 0.025, 0.3), Vector3(0.75, 0.025, 0.22)])
		_sarim_ag = Stage.rope_mesh(yol, 0.026, Color("b89a6a"))
	var tas: Array = []
	for x: Transform3D in xs:
		tas.append(x * Transform3D(Basis.from_scale(Vector3(0.21, 0.72, 0.21)), Vector3.ZERO))
	for i in 2:
		var mi: MultiMeshInstance3D = Scenery.scatter(parent, _baba if i == 0 else _sarim_ag, tas if i == 0 else xs, tas.map(func(_x: Transform3D) -> Color: return Color(0.68, 0.63, 0.54)) if i == 0 else [], _tas_m if i == 0 else Stage.rope_material())
		mi.name = "Babalar" if i == 0 else "BabaHalati"
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.visibility_range_end = 420.0 if i == 0 else 90.0


## Balık sepeti: örgü sepet, içinde yan yana yatık balıklar
static func balik_sepeti(parent: Node3D, p: Vector3, tohum := 1) -> void:
	var se: MeshInstance3D = MeshInstance3D.new()
	se.name = "BalikSepeti"
	se.mesh = sepet_ag()
	se.material_override = Gemi._iki_yuz()
	se.transform = Transform3D(Basis(Vector3.UP, tohum * 0.65).scaled(Vector3(1.05, 0.8, 1.05)), p)
	parent.add_child(se)
	var ot := Gemi.Ag.new()      # balıkların altındaki ıslak yosun
	torna(ot, Transform3D(Basis(), p), [Vector2(0.27, 0.1), Vector2(0.25, 0.145), Vector2(0.12, 0.165), Vector2(0.0, 0.17)], Color("39412a"), 13)
	Gemi._koy(parent, ot, Gemi._iki_yuz(), "Yosun")
	var b: RefCounted = Mutfak.Boya.new()
	for i in 12:
		Mutfak.balik(b, p + Vector3(-0.15 + (i % 4) * 0.1 + 0.02 * sin(i * 2.7), 0.18 + 0.026 * (i / 4), 0.045 * sin(i * 4.1)), PI * 0.5 + 0.45 * sin(i * 1.9 + tohum), 0.72)
	b.kur(parent, "SepetBalik")


# ---------------------------------------------------------------- kovadan savrulan su

const SAVUR := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
uniform vec3 nereden;
uniform vec3 nereye;
uniform float t = 0.0;
uniform float gun = 1.0;
varying float sol;
void vertex() {
	// COLOR.rgb: varış sapması (0..1), COLOR.a: gecikme; UV: dörtgenin köşesi; UV2: (yarıçap, uzama)
	float k = clamp(t * 1.55 - COLOR.a * 0.55, 0.0, 1.0);
	vec3 son = nereye + (COLOR.rgb - 0.5) * vec3(1.3, 0.7, 1.3);
	vec3 orta = (nereden + son) * 0.5 + vec3(0.0, 1.1 + (COLOR.g - 0.5) * 0.5, 0.0);
	vec3 p = mix(mix(nereden, orta, k), mix(orta, son, k), k);
	vec3 hiz = normalize(mix(orta - nereden, son - orta, k) + vec3(0.0001));
	vec3 bak = normalize(CAMERA_POSITION_WORLD - p);
	vec3 yan = normalize(cross(hiz, bak));
	float r = UV2.x * mix(0.55, 1.35, k);
	p += yan * (UV.x - 0.5) * 2.0 * r + hiz * (UV.y - 0.5) * 2.0 * r * UV2.y;
	VERTEX = p;
	sol = smoothstep(0.0, 0.06, k) * (1.0 - smoothstep(0.9, 1.0, k));
}
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float d = dot(q, q);
	float par = smoothstep(0.35, 0.0, length(q - vec2(-0.3, 0.25)));
	vec3 c = mix(vec3(0.17, 0.22, 0.30), vec3(0.72, 0.82, 0.88), gun);
	ALBEDO = c + vec3(mix(0.16, 0.35, gun)) * par;
	ALPHA = sol * (1.0 - smoothstep(0.35, 1.0, d)) * mix(0.38, 0.8, COLOR.b);
}
"""

static var _savur_ag: ArrayMesh
static var _savur_sh: Shader

## Kovadan savrulan su: iri dilin ardında uzayan yüz damla, yayı çizip ateşe düşer (açık mavi yedi toptu). Tek çizim
static func su_savur(parent: Node3D, nereden: Vector3, nereye: Vector3, sure := 0.6) -> void:
	if _savur_ag == null:
		var rn := RandomNumberGenerator.new()
		rn.seed = 17
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 110:
			var iri := i < 26
			var c := Color(rn.randfn(0.5, 0.14 if iri else 0.24), rn.randf(), rn.randf(), rn.randf_range(0.0, 0.45) if iri else rn.randf())
			var b := Vector2(rn.randf_range(0.07, 0.12), rn.randf_range(1.8, 3.0)) if iri else Vector2(rn.randf_range(0.012, 0.035), rn.randf_range(1.4, 4.0))
			for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_color(c)
				st.set_uv(q)
				st.set_uv2(b)
				st.add_vertex(Vector3.ZERO)
		_savur_ag = st.commit()
		_savur_sh = Shader.new()
		_savur_sh.code = SAVUR.replace("VERTEX = p;", "VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;")
	var m := ShaderMaterial.new()
	m.shader = _savur_sh
	m.set_shader_parameter("nereden", nereden)
	m.set_shader_parameter("nereye", nereye)
	m.set_shader_parameter("gun", Flame._day)
	var mi := MeshInstance3D.new()
	mi.name = "SavrulanSu"
	mi.mesh = _savur_ag
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	mi.custom_aabb = mi.global_transform.affine_inverse() * AABB(nereden, Vector3.ZERO).expand(nereye).grow(2.5)
	var tw := mi.create_tween()
	tw.tween_method(func(t: float) -> void: m.set_shader_parameter("t", t), 0.0, 1.0, sure)
	tw.tween_callback(mi.queue_free)


## Demirli nefler suda belli belirsiz inip kalkar (öbek öbek, ayrı sürede; 5 cm)
static func _salin(g: Node3D, sure: float) -> void:
	var y := g.position.y
	var kur := func() -> void:
		var tw := g.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		tw.tween_property(g, "position:y", y + 0.05, sure)
		tw.tween_property(g, "position:y", y - 0.05, sure)
	if g.is_inside_tree():
		kur.call()
	else:
		g.tree_entered.connect(kur, CONNECT_ONE_SHOT)


## Uzak gemi kümeleri, iki basamaklı: yakında gerçek gemi (gemiler), uzakta sade ağ. hucre: küme boyu (m)
static func gemi_kume(parent: Node3D, yerler: Array, tur: String, duzelt: Transform3D, uzak_ag: Mesh, uzak_mat: Material, yakin := 430.0, uzak := 1400.0, hucre := 130.0, ad := "Gemiler") -> void:
	var gr := {}
	for x: Transform3D in yerler:
		var k := Vector2i(floori(x.origin.x / hucre), floori(x.origin.z / hucre))
		if not gr.has(k):
			gr[k] = []
		gr[k].append(x)
	for k: Vector2i in gr:
		var y: Array = []
		for x: Transform3D in gr[k]:
			y.append(x * duzelt)
		var g := gemiler(parent, y, tur)
		for c: Node in g.get_children():
			(c as GeometryInstance3D).visibility_range_end = yakin
		if tur.begins_with("koka"):
			_salin(g, 2.6 + 0.3 * (absi(k.x * 3 + k.y) % 4))
		var u := Scenery.scatter(parent, uzak_ag, gr[k], [], uzak_mat)
		u.name = ad
		u.visibility_range_begin = yakin
		u.visibility_range_end = uzak
		u.set_meta("no_walk", true)
