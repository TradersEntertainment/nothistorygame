extends RefCounted
## NAMLU ÇEMBERİ: dökme namluya (ya da tomruğa, fıçıya) geçirilen dövme demir çember: yassı şerit, uçları bindirilip iki perçinle
## tutturulmuş. Yanında iki çemberin arasını dolduran sıkı ip sargısı da var.
##   const NamluCember := preload("res://scripts/level/namlu_cember.gd")
##   var h := NamluCember.halka(pivot, -2.0, 0.62)      # ekseni `ust`un z'si boyunca; dönen düğüm kaydırılabilir, büyütülebilir
##   NamluCember.sargi(pivot, -1.9, -1.6, 0.61, 0.60)
## Ayar: z (yeri) · r (namlunun oradaki yarıçapı) · y (eksenin yüksekliği) · en (şeridin eni) · kalin

const DEMIR := Color("37332f")
const SARGI := Color("b89a6a")
const DILIM := 48
const SARGI_DILIM := 28


## Düğümün kendi ekseni Y'dir (yere yatık durur); z ekseni boyunca geçsin diye 90° çevrilip verilir
static func halka(ust: Node3D, z: float, r: float, y := 0.0, en := 0.085, kalin := 0.016) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_serit(st, r, en, kalin, 0.0, TAU, DILIM)
	_serit(st, r + kalin * 0.8, en * 0.96, kalin * 0.9, -0.13, 0.13, 6)      # binen uç
	for a: float in [-0.07, 0.07]:
		_percin(st, Vector3(sin(a), 0, cos(a)) * (r + kalin * 1.68), Vector3(sin(a), 0, cos(a)), en * 0.17)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Demir_Cember"
	mi.mesh = st.commit()
	mi.material_override = Props.mat(DEMIR)
	ust.add_child(mi)
	mi.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y, z))
	return mi


## z0'dan z1'e yan yana dolanan tek ip (r0, r1: namlunun iki uçtaki yarıçapı, ip: ipin yarıçapı)
static func sargi(ust: Node3D, z0: float, z1: float, r0: float, r1: float, y := 0.0, ip := 0.018) -> MeshInstance3D:
	var tur := maxi(1, roundi(absf(z1 - z0) / (ip * 2.0)))
	var yol: Array = []
	for i in tur * SARGI_DILIM + 1:
		var t := float(i) / (tur * SARGI_DILIM)
		var a := t * tur * TAU
		yol.append(Vector3(0, y, lerpf(z0, z1, t)) + Vector3(sin(a), cos(a), 0) * (lerpf(r0, r1, t) + ip * 0.6))
	var mi := MeshInstance3D.new()
	mi.name = "Ip_Sargi"
	mi.set_meta("no_walk", true)
	mi.mesh = Stage.rope_mesh(yol, ip, SARGI)
	mi.material_override = Stage.rope_material()
	ust.add_child(mi)
	return mi


## Dört yüzlü şerit: iç yüzü yüzeyin biraz içinde (araya ışık girmesin), kenarları dövmeden hafif yalpalı
static func _serit(st: SurfaceTool, r: float, en: float, kalin: float, a0: float, a1: float, n: int) -> void:
	var tam := a1 - a0 > TAU - 0.01
	var kesit := func(i: int) -> Array:
		var a := lerpf(a0, a1, float(i) / n)
		var yon := Vector3(sin(a), 0, cos(a))
		var ya := 0.0025 * sin(a * 7.0) + 0.0015 * sin(a * 17.0 + 1.0)
		var o := Vector3.UP * (en * 0.5 + ya)
		var ic := yon * (r - 0.045)      # dökme namlu tam yuvarlak değil: düz yanlarında araya ışık girmesin
		var dis := yon * (r + kalin + ya * 0.5)
		return [ic - o, dis - o, dis + o, ic + o]
	for i in n:
		var p: Array = kesit.call(i)
		var q: Array = kesit.call(i + 1)
		for k in 4:
			st.set_smooth_group(k)
			var m := (k + 1) % 4
			for v: Vector3 in [p[k], q[m], q[k], p[k], p[m], q[m]]:
				st.add_vertex(v)
	if not tam:
		st.set_smooth_group(8)
		var b: Array = kesit.call(0)
		var s: Array = kesit.call(n)
		for v: Vector3 in [b[0], b[2], b[1], b[0], b[3], b[2], s[0], s[1], s[2], s[0], s[2], s[3]]:
			st.add_vertex(v)


static func _percin(st: SurfaceTool, o: Vector3, yon: Vector3, r: float) -> void:
	var x := Vector3.UP
	var z := yon.cross(x)
	st.set_smooth_group(9)
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		var p := o + (x * cos(a) + z * sin(a)) * r
		var q := o + (x * cos(b) + z * sin(b)) * r
		for v: Vector3 in [q, p, o + yon * r * 0.7]:
			st.add_vertex(v)
