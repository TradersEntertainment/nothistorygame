class_name Blades
extends RefCounted
## Kılıç ve kalkan modelleri. Kabza orijinde, namlu +Y yönünde (el onu tutar).
##   kilij: Osmanlı kılıcı (ucu kıvrık, yelmanlı) · spathion: Bizans düz kılıcı (haç balçak) · shield: yuvarlak kalkan

const STEEL := Color("c9ced6")


static func kilij(parent: Node3D) -> Node3D:
	var s := Node3D.new()
	parent.add_child(s)
	Props.cyl(s, 0.022, 0.16, Vector3(0, -0.02, 0), Color("3a2418"), Vector3.ZERO, 6)
	Props.ball(s, 0.03, Vector3(0, -0.11, 0), Color("c8a040"), Vector3(1, 0.8, 1), 6)
	Props.box(s, Vector3(0.16, 0.025, 0.04), Vector3(0, 0.07, 0), Color("c8a040"))
	# Kıvrık namlu: uca doğru öne eğilen dilimler, son dilim yelman (genişler). Her dilim kendi doğrultusunda
	# (eğrinin gittiği yana) yatar, ortası dilimin ortasındadır; uçlar hafif bindirilir (yandan bakınca kesintisiz yay;
	# önceden dilimler ters yana yatıyordu: namlu şimşek gibi zikzak görünüyordu)
	var y := 0.08
	var z := 0.0
	for i in 6:
		var h := 0.13
		var a := 3.0 + i * 3.2
		var r := deg_to_rad(a)
		Props.box(s, Vector3(0.012, h * 1.06, 0.045 if i < 5 else 0.06), Vector3(0, y + h * 0.5 * cos(r), z + h * 0.5 * sin(r)),
			STEEL, Vector3(a, 0, 0))
		y += h * cos(r)
		z += h * sin(r)
	return s


## Türk yayı (kısa, kasanları öne kıvrık): kabza orijinde, kollar ±Y, kiriş -Z yanında (okçuya dönük), uçlar kirişe
## oturur. Parçalar `b`nin içine eklenir (çağıran "Bow" düğümünü kendisi kurar). Dilimler eğrinin teğetine yatar; eskiden
## açı teğetin üç katıydı (yay taraklı görünüyordu), kiriş uçlardan 11 cm taşıyordu, kollar kirişten uzağa bükülüyordu.
static func bow_parts(b: Node3D, wood := Color("5a3a22")) -> void:
	var pts: Array[Vector2] = [Vector2(-0.46, -0.055), Vector2(-0.41, -0.085), Vector2(-0.3, -0.065), Vector2(-0.15, -0.022),
		Vector2(0.0, 0.0), Vector2(0.15, -0.022), Vector2(0.3, -0.065), Vector2(0.41, -0.085), Vector2(0.46, -0.055)]
	for i in pts.size() - 1:
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[i + 1]
		var d := q - p
		var grip := i == 3 or i == 4
		Props.box(b, Vector3(0.034 if grip else 0.026, d.length() * 1.1, 0.034 if grip else 0.024), Vector3(0, (p.x + q.x) * 0.5, (p.y + q.y) * 0.5),
			wood.darkened(0.15) if grip else wood, Vector3(rad_to_deg(atan2(d.y, d.x)), 0, 0))
	Props.box(b, Vector3(0.042, 0.1, 0.042), Vector3(0, 0, -0.004), Color("3a2418"))
	Props.box(b, Vector3(0.006, 0.92, 0.006), Vector3(0, 0, -0.055), Color("e8e0cc"))


static func spathion(parent: Node3D) -> Node3D:
	var s := Node3D.new()
	parent.add_child(s)
	Props.cyl(s, 0.022, 0.15, Vector3(0, -0.02, 0), Color("4a2e1c"), Vector3.ZERO, 6)
	Props.ball(s, 0.035, Vector3(0, -0.11, 0), Color("b8b0a0"), Vector3.ONE, 6)
	Props.box(s, Vector3(0.24, 0.03, 0.04), Vector3(0, 0.07, 0), Color("b8b0a0"))
	Props.box(s, Vector3(0.012, 0.74, 0.05), Vector3(0, 0.45, 0), STEEL)
	Props.box(s, Vector3(0.012, 0.08, 0.03), Vector3(0, 0.85, 0), STEEL, Vector3(0, 0, 0))
	return s


static func shield(parent: Node3D, color: Color, boss := Color("c8a040")) -> Node3D:
	var s := Node3D.new()
	parent.add_child(s)
	Props.cyl(s, 0.3, 0.04, Vector3.ZERO, color, Vector3(90, 0, 0), 14)
	Props.cyl(s, 0.31, 0.02, Vector3(0, 0, -0.005), color.darkened(0.35), Vector3(90, 0, 0), 14)
	Props.ball(s, 0.07, Vector3(0, 0, 0.03), boss, Vector3(1, 1, 0.6), 8)
	return s


## Hikmet Amca'nın babadan kalma çiftesi (av tüfeği): dipçik orijinde, iki namlu +Y yönünde. Boy ~1.1 m.
static func shotgun(parent: Node3D) -> Node3D:
	var s := Node3D.new()
	parent.add_child(s)
	var wood := Color("7a4a26")
	var metal := Color("3a3c42")
	Props.box(s, Vector3(0.05, 0.34, 0.12), Vector3(0, 0.17, -0.01), wood, Vector3(-6, 0, 0))    # dipçik
	Props.box(s, Vector3(0.045, 0.14, 0.06), Vector3(0, 0.39, 0.03), wood.darkened(0.15))      # kabza
	Props.box(s, Vector3(0.06, 0.12, 0.07), Vector3(0, 0.51, 0.045), metal.lightened(0.2))     # kilit
	Props.box(s, Vector3(0.012, 0.06, 0.05), Vector3(0, 0.46, -0.02), metal)                   # tetik korkuluğu
	for sx: float in [-0.013, 0.013]:
		Props.cyl(s, 0.013, 0.6, Vector3(sx, 0.87, 0.06), metal, Vector3.ZERO, 6)            # iki namlu
	Props.box(s, Vector3(0.04, 0.22, 0.03), Vector3(0, 0.68, 0.035), wood)                     # ön kundak
	return s


## Mızrak (sahibi: "mızrak sapları eski, kara çizgili"): konik ahşap sap, demir yüksük, elmas kesitli yaprak uç, dip
## sivrisi. Dış çizgi yok, ahşap damarlı, demir metal (yeni modellerle tek görsel dil). Ağlar ve malzemeler bir kez kurulur,
## bütün askerler paylaşır. Sap +Y boyunca `alt` y'den başlar, `boy` uzunluğunda; alt yarıçap `r` (Kavrama "spear"
## tutuş yarıçapı aynı kalır: parmaklar sapa oturur), uca doğru %25 incelir. Uç sapın üstünde.
static var _mz: Dictionary = {}


static func mizrak(parent: Node3D, alt: float, boy: float, r: float) -> void:
	var anahtar := "%.3f|%.3f" % [boy, r]
	if not _mz.has(anahtar):
		_mz[anahtar] = _mizrak_ag(boy, r)
	var ag: Array = _mz[anahtar]
	for i in ag.size():
		var mi := MeshInstance3D.new()
		mi.mesh = ag[i][0]
		mi.position = Vector3(0, alt + float(ag[i][1]), 0)
		parent.add_child(mi)


static func _mizrak_mat(metal: bool) -> StandardMaterial3D:
	var k := "metal" if metal else "ahsap"
	if _mz.has(k):
		return _mz[k]
	var m := StandardMaterial3D.new()
	if metal:
		# Dövme demir: ortam yansıması az olan sahnelerde tam metal kapkara okunuyordu; yarı metal, açık çelik grisi
		m.albedo_color = Color("aeb3ba")
		m.metallic = 0.55
		m.roughness = 0.42
	else:
		# Dişbudak sap: sıcak açık kahve, boyuna damar (gürültü dokusu boyuna uzatılmış; çarpanla koyulaşır)
		m.albedo_color = Color("b48a5a")
		m.albedo_texture = Props._noise("wood")
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(1.2, 0.18, 1.2)
		m.roughness = 0.7
	_mz[k] = m
	return m


## [[ağ, y], ...]: sap (orta y), yüksük, uç (taban y), dip sivrisi
static func _mizrak_ag(boy: float, r: float) -> Array:
	var ahsap := _mizrak_mat(false)
	var demir := _mizrak_mat(true)
	var sap := CylinderMesh.new()
	sap.top_radius = r * 0.75
	sap.bottom_radius = r
	sap.height = boy
	sap.radial_segments = 10
	sap.rings = 1
	sap.material = ahsap
	var yuksuk := CylinderMesh.new()
	yuksuk.top_radius = r * 0.95
	yuksuk.bottom_radius = r * 1.2
	yuksuk.height = 0.12
	yuksuk.radial_segments = 10
	yuksuk.rings = 1
	yuksuk.material = demir
	var dip := CylinderMesh.new()
	dip.top_radius = r * 1.05
	dip.bottom_radius = 0.003
	dip.height = 0.09
	dip.radial_segments = 8
	dip.rings = 1
	dip.material = demir
	# Yaprak uç: taban (0), en geniş yer (h1, ±w), sivri uç (H); kesit elmas (ortada sırt ±t, kenarlar keskin)
	var H := 0.32
	var h1 := 0.09
	var w := 0.042
	var t := 0.011
	var B := Vector3(0, 0, 0)
	var T := Vector3(0, H, 0)
	var L := Vector3(-w, h1, 0)
	var R := Vector3(w, h1, 0)
	var F := Vector3(0, h1, t)
	var K := Vector3(0, h1, -t)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var orta := Vector3(0, h1, 0)
	for tri: Array in [[B, F, L], [B, R, F], [B, K, R], [B, L, K], [T, L, F], [T, F, R], [T, R, K], [T, K, L]]:
		# Yüz normali dışa (ucun ekseninden uzağa): sarım yönünden bağımsız
		var a: Vector3 = tri[0]
		var b: Vector3 = tri[1]
		var c: Vector3 = tri[2]
		var n := (b - a).cross(c - a).normalized()
		if n.dot((a + b + c) / 3.0 - orta) < 0.0:
			n = -n
		for v: Vector3 in tri:
			st.set_normal(n)
			st.add_vertex(v)
	var uc := st.commit()
	var demir2 := demir.duplicate() as StandardMaterial3D
	demir2.cull_mode = BaseMaterial3D.CULL_DISABLED
	uc.surface_set_material(0, demir2)
	return [[sap, boy * 0.5], [yuksuk, boy - 0.02], [uc, boy + 0.03], [dip, -0.04]]
