class_name IstHalicKit
extends RefCounted
## Haliç parçası ortak yardımcıları: katı kutu, basamak, MultiMesh sırası, ahşap/taş ayrıntıları.
## Kural: görünen kütle katıdır (Props.solid); küçük süs çarpışmasızdır. İnsan ölçüleri k'den bağımsızdır.

const Mutfak := preload("res://scripts/level/mutfak.gd")
const STONE := Color("c4b494")
const STONE_D := Color("a99a7c")
const BRICK := Color("9a5a40")
const PLASTER := [Color("e8c890"), Color("d89a78"), Color("efe0c4"), Color("c8a0a0"), Color("b8c4c0"), Color("e0b070")]
const TIMBER := Color("6a4a2c")
const TIMBER_D := Color("4e3822")
const TILE := Color("b4573a")
const TILE_D := Color("96462f")
const IRON := Color("3a3d42")
const WATER := Color("3f6f86")
const SHUTTER := [Color("3a6a5a"), Color("3a5a8a"), Color("6a3a2a"), Color("5a6a3a")]
const STEP_RISE := 0.26
## lod>=1 iken merdivenler tek rampa olur (çarpışma lod 0'da anlamlı; lod>=1'de IstHalic.build çarpışmayı da atar)
static var lod := 0


## Katı kutu + doku. pos kutunun ORTASI.
static func blk(p: Node3D, size: Vector3, pos: Vector3, col: Color, pat := "", rot := Vector3.ZERO) -> StaticBody3D:
	if size.y >= 2.5 and rot == Vector3.ZERO and p.has_meta("oturt") and absf(pos.y - size.y * 0.5) < 0.03:
		# yamaca oturan yapının yan kütlesi (çan kulesi, haç kolu): ana gövde gibi toprağın altına iner, alt kenarı havada kalmaz
		size.y += TEMEL
		pos.y -= TEMEL * 0.5
	var b := Props.solid(p, size, pos, col, rot)
	if pat != "":
		Props.set_pattern(b, col, pat)
	return b


## Tabanı y0'da, x0..x1 / z0..z1 aralığında katı kutu (tabandan üste)
static func slab(p: Node3D, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, col: Color, pat := "") -> StaticBody3D:
	return blk(p, Vector3(absf(x1 - x0), y1 - y0, absf(z1 - z0)), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), col, pat)


## Kapalı basamaklı merdiven: base = ilk basamağın ön alt köşesi ortası (zemin), dir = yatay yön, h toplam yükseklik.
## Her basamak yerden başlayan dolu blok (altı boş değil). Basamak yüksekliği <= 0,26 m.
static func stair(p: Node3D, base: Vector3, dir: Vector3, h: float, width: float, col: Color, pat := "ashlar") -> Array:
	var n := int(ceil(h / STEP_RISE))
	var rise := h / n
	var run := 0.34
	var d := dir.normalized()
	if lod >= 1:
		var a := base
		var b := base + d * (run * n) + Vector3(0, h, 0)
		Props.ramp(p, a, b, width, col)
		return [a, b]
	var ang := atan2(d.x, d.z)
	for i in n:
		var top := rise * (i + 1)
		var c := base + d * (run * (i + 0.5)) + Vector3(0, top * 0.5, 0)
		blk(p, Vector3(width, top, run), c, col, pat, Vector3(0, rad_to_deg(ang), 0))
	return [base, base + d * (run * n) + Vector3(0, h, 0)]


## MultiMesh sırası: tek mesh, çok dönüşüm (çarpışmasız süs)
static func multi(p: Node3D, mesh: Mesh, xf: Array, col: Color, pat := "") -> MultiMeshInstance3D:
	if xf.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Props.mat(col, 0.0, false, pat)
	p.add_child(mi)
	return mi


static func box_mesh(s: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = s
	return m


static func cyl_mesh(r: float, h: float, seg := 8) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return m


## Mazgal sırası: x0..x1 arası, z'de sabit, üst yüzeyin y'sinde (mazgal yüksekliği 1,0 m'ye kadar siper gibi)
static func merlons(p: Node3D, x0: float, x1: float, z: float, y: float, col: Color, step := 1.6) -> void:
	var xf: Array = []
	var x := x0 + 0.4
	while x < x1 - 0.3:
		xf.append(Transform3D(Basis.IDENTITY, Vector3(x, y + 0.45, z)))
		x += step
	multi(p, box_mesh(Vector3(0.8, 0.9, 0.5)), xf, col, "ashlar")


## Yatay tuğla/taş bant (görsel, ince; yüzeyden 2 cm taşar)
static func band(p: Node3D, x0: float, x1: float, y: float, z: float, thick: float, col := BRICK, h := 0.3) -> void:
	Props.box(p, Vector3(absf(x1 - x0), h, 0.04), Vector3((x0 + x1) * 0.5, y, z), col)


## Ahşap fıçı (çarpışmalı değil; kümeler için küçük katı taban yok)
static func barrel(p: Node3D, pos: Vector3) -> void:
	Props.cyl(p, 0.34, 0.9, pos + Vector3(0, 0.45, 0), TIMBER, Vector3.ZERO, 8, 0.3)
	Props.cyl(p, 0.355, 0.05, pos + Vector3(0, 0.25, 0), IRON, Vector3.ZERO, 8)
	Props.cyl(p, 0.355, 0.05, pos + Vector3(0, 0.65, 0), IRON, Vector3.ZERO, 8)


## Fıçı yığını: n x m taban, üst üste (katı: tek kutu hacmi; sandık gibi tırmanılır)
static func barrel_stack(p: Node3D, pos: Vector3, nx: int, nz: int, layers: int) -> void:
	var w := nx * 0.72
	var d := nz * 0.72
	var hh := 0.9 * layers
	var b := blk(p, Vector3(w, hh - 0.02, d), pos + Vector3(0, (hh - 0.02) * 0.5, 0), TIMBER_D)
	b.name = "FicStack"
	(b.get_child(0) as Node3D).visible = false
	var xf: Array = []      # çemberli gerçek fıçılar tek örnekli çizim (düz silindirlerin ortasında koyu bir kutu duruyordu)
	for l in layers:
		for i in nx:
			for j in nz:
				var o := Vector3((i + 0.5) * 0.72 - w * 0.5, 0.9 * l, (j + 0.5) * 0.72 - d * 0.5)
				xf.append(Transform3D(Basis(Vector3.UP, (i * 3 + j * 5 + l * 7) * 1.3).scaled(Vector3(0.86, 0.75, 0.86)), pos + o + Vector3(0, 0.45, 0)))
	Horn._yigin(p, xf, [])


## Balya yığını (kumaş, yün): katı blok + şerit görünümü
static func bale_stack(p: Node3D, pos: Vector3, nx: int, nz: int, layers: int, col := Color("d8c9a0")) -> void:
	var w := nx * 1.0
	var d := nz * 0.6
	var hh := 0.5 * layers
	var b := blk(p, Vector3(w, hh, d), pos + Vector3(0, hh * 0.5, 0), col)
	(b.get_child(0) as Node3D).visible = false
	preload("res://scripts/level/donanma.gd").balya_yigini(p, pos, nx, nz, layers, col)


## Sandık yığını (tırmanma basamağı): kademeli, her kademe 0,5 m
static func crate_steps(p: Node3D, base: Vector3, dir: Vector3, n: int) -> Array:
	var d := dir.normalized()
	var ang := rad_to_deg(atan2(d.x, d.z))
	var kl: Array = []
	for i in n:
		var h := 0.5 * (i + 1)
		var b := blk(p, Vector3(1.3, h, 1.0), base + d * (1.0 * i + 0.5) + Vector3(0, h * 0.5, 0), Color("8a6a40") if i % 2 == 0 else Color("7a5a38"), "wood", Vector3(0, ang, 0))
		(b.get_child(0) as Node3D).visible = false
		var yer := Transform3D(Basis(Vector3.UP, deg_to_rad(ang)), base + d * (1.0 * i + 0.5))
		for k in i + 1:
			_kasa(kl, yer * Transform3D(Basis(Vector3.UP, 0.03 * sin(i * 3.0 + k * 5.0)), Vector3(0, 0.5 * k, 0)), Color("8a6a40").darkened(0.07 * ((i + k) % 3)))
	Mutfak.kalaslar(p, kl)
	return [base - d * 0.4, base + d * (n - 0.5) + Vector3(0, 0.5 * n, 0)]


## Kalas çakma yük sandığı (1,3 × 0,5 × 1,0): yanlarda aralıklı tahtalar, köşelerde çıta, üstte kapak
static func _kasa(kl: Array, yer: Transform3D, c: Color) -> void:
	var ek := func(boy: Vector3, k: Vector3, renk: Color) -> void: kl.append([yer * Mutfak.kalas_xf(boy, k), renk])
	for s: float in [-1.0, 1.0]:
		for q in 3:
			ek.call(Vector3(1.27, 0.148, 0.03), Vector3(0, 0.085 + q * 0.158, s * 0.475), c.darkened(0.05 * ((q + int(s)) % 3)))
			ek.call(Vector3(0.03, 0.148, 0.92), Vector3(s * 0.62, 0.085 + q * 0.158, 0), c.darkened(0.06 * ((q + 1) % 3)))
		for t: float in [-1.0, 1.0]:
			ek.call(Vector3(0.075, 0.47, 0.03), Vector3(s * 0.595, 0.24, t * 0.5), c.darkened(0.24))
	for q in 5:
		ek.call(Vector3(1.3, 0.03, 0.188), Vector3(0.006 * (q % 2), 0.483, -0.394 + q * 0.197), c.lightened(0.05).darkened(0.05 * ((q * 2) % 3)))


## Kemerli kapı çerçevesi görseli (cephe düzleminde, +z'ye bakan): açıklık w x h, y0 tabanda
static func arch_front(p: Node3D, cx: float, y0: float, z: float, w: float, h: float, col: Color) -> void:
	Props.box(p, Vector3(0.35, h, 0.1), Vector3(cx - w * 0.5 - 0.17, y0 + h * 0.5, z), col)
	Props.box(p, Vector3(0.35, h, 0.1), Vector3(cx + w * 0.5 + 0.17, y0 + h * 0.5, z), col)
	Props.box(p, Vector3(w + 0.7, 0.4, 0.1), Vector3(cx, y0 + h + 0.2, z), col)
	# Lentonun üstünde hafifletme kemeri: dokuz kama taşı, içi geride koyu dolgu (tam bir teker levhaydı)
	var a := w * 0.5 + 0.05
	var b := w * 0.28
	var yk := y0 + h + 0.4
	var xf: Array = []
	for i in 9:
		var t := PI * (i + 0.5) / 9.0
		var nrm := Vector2(cos(t) * b, sin(t) * a).normalized()
		var en := Vector2(sin(t) * a, cos(t) * b).length() * PI / 9.0
		xf.append(Transform3D(Basis(Vector3(-nrm.y, nrm.x, 0) * (en + 0.03), Vector3(nrm.x, nrm.y, 0) * 0.28, Vector3(0, 0, -0.12)), Vector3(cx + cos(t) * a, yk + sin(t) * b, z)))
	multi(p, box_mesh(Vector3.ONE), xf, col)
	var ic := PackedVector2Array([Vector2(-a, 0)])
	for i in 9:
		var t := PI - PI * i / 8.0
		ic.append(Vector2(cos(t) * a, sin(t) * b))
	for yon: float in [-1.0, 1.0]:
		levha(p, ic, Vector3(cx, yk, z + yon * 0.025), yon, col.darkened(0.22))


## Düz çokgen levha (xy düzleminde, dışbükey, köşeler saat yönünde ya da tersi), yalnız yon·z yüzü görünür; çarpışmasız
static func levha(p: Node3D, kose: PackedVector2Array, yer: Vector3, yon: float, col: Color, pat := "") -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3(0, 0, yon))
	for i in range(1, kose.size() - 1):
		var u := [kose[0], kose[i], kose[i + 1]]
		var saat: bool = ((u[1] as Vector2) - u[0]).cross((u[2] as Vector2) - u[0]) < 0.0       # +z'den bakınca saat yönü = ön yüz
		if saat != (yon > 0.0):
			u = [u[0], u[2], u[1]]
		for q: Vector2 in u:
			st.set_uv(q * 0.5)
			st.add_vertex(Vector3(q.x, q.y, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = yer
	mi.material_override = Props.mat(col, 0.0, false, pat)
	p.add_child(mi)
	return mi


## Kare kule külahı: dört yüzlü piramit, tabanı kulenin kenarlarına koşut (Props.prism beşik çatıydı, 45° dönüktü). yer: taban ortası
static func kulah(p: Node3D, en: float, h: float, yer: Vector3, col: Color) -> MeshInstance3D:
	var m := Props.cyl(p, en * 0.5 * sqrt(2.0), h, yer + Vector3(0, h * 0.5, 0), col, Vector3(0, 45, 0), 4, 0.0)
	Props.make_solid(m, 0.9)
	return m


## Zeminin (karada toprak, denizde dip) p'nin tabanına göre yüksekliği; sahneye bağlı olmayan parçada 0
static func dip(p: Node3D, x: float, z: float) -> float:
	var t := Transform3D.IDENTITY
	var q: Node = p
	while q is Node3D:
		t = (q as Node3D).transform * t
		if q.has_meta("ist_id"):
			var w := t * Vector3(x, 0, z)
			return IstGeo.h(w.x, w.z) - w.y
		q = q.get_parent()
	return 0.0


## p'nin tabanının dünya yüksekliği (sahneye bağlı olmayan parçada kendi içindeki yüksekliği)
static func kot(p: Node3D) -> float:
	var y := 0.0
	var q: Node = p
	while q is Node3D:
		y += (q as Node3D).position.y
		if q.has_meta("ist_id"):
			break
		q = q.get_parent()
	return y


## Kuyu bileziği: içi boş taş halka, dibinde koyu su (dolu silindirdi: kuyunun ağzı yoktu). yer: zemin; r dış yarıçap, h yükseklik
static func kuyu_bilezigi(p: Node3D, yer: Vector3, r: float, h: float, col: Color, pat := "ashlar") -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ri := r * 0.7
	var n := 20
	for i in n:
		var a := Vector2.from_angle(i * TAU / n)
		var b := Vector2.from_angle((i + 1) * TAU / n)
		var u0 := i * TAU / n * r * 0.5
		var u1 := (i + 1) * TAU / n * r * 0.5
		for q: Array in [
				[Vector3(a.x * r, 0, a.y * r), Vector3(b.x * r, 0, b.y * r), Vector3(b.x * r, h, b.y * r), Vector3(a.x * r, h, a.y * r), 1.0],
				[Vector3(a.x * r, h, a.y * r), Vector3(b.x * r, h, b.y * r), Vector3(b.x * ri, h, b.y * ri), Vector3(a.x * ri, h, a.y * ri), 0.0],
				[Vector3(a.x * ri, h, a.y * ri), Vector3(b.x * ri, h, b.y * ri), Vector3(b.x * ri, 0.06, b.y * ri), Vector3(a.x * ri, 0.06, a.y * ri), -1.0]]:
			var m := (a + b).normalized() * float(q[4])
			var nr := Vector3(m.x, 0, m.y) if float(q[4]) != 0.0 else Vector3.UP
			for e: Array in [[0, u0, 0.0], [1, u1, 0.0], [2, u1, 0.45], [0, u0, 0.0], [2, u1, 0.45], [3, u0, 0.45]]:
				st.set_normal(nr)
				st.set_uv(Vector2(e[1], e[2]))
				st.add_vertex(q[e[0]])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = yer
	mi.material_override = Props.mat(col, 0.0, false, pat)
	p.add_child(mi)
	Props.cyl(p, ri, 0.05, yer + Vector3(0, 0.06, 0), Color("141a1c"), Vector3.ZERO, 20)
	# çarpışma: dolu silindir (ağza girilmez)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = h
	cs.shape = sh
	body.position = yer + Vector3(0, h * 0.5, 0)
	body.add_child(cs)
	p.add_child(body)


## Sokak meşalesi: direk, demir sepet; alev yalnız gece (gündüz kurulan sahnede sönük durur, açık dünyanın gün akışı yakar)
static func sokak_mesalesi(p: Node3D, yer: Vector3, h := 2.8) -> void:
	Props.cyl(p, 0.06, h, yer + Vector3(0, h * 0.5, 0), TIMBER_D, Vector3.ZERO, 6)
	Props.cyl(p, 0.09, 0.22, yer + Vector3(0, h + 0.06, 0), IRON, Vector3.ZERO, 8, 0.17)
	gece_alevi(p, yer + Vector3(0, h + 0.12, 0), 0.18, 0.3)


## Duvar meşalesi: duvardan dışa eğik sap, demir kelepçe ve sepet; alev yalnız gece. yuz: duvar yüzünde alevin hizası,
## dz: dışarı yön (±1, yerel z)
static func duvar_mesalesi(p: Node3D, yuz: Vector3, dz: float, w := 0.2, h := 0.34) -> void:
	var e := deg_to_rad(22.0)
	var uc := yuz + Vector3(0, 0, 0.26 * dz)
	Props.cyl(p, 0.03, 0.62, uc - Vector3(0, cos(e), sin(e) * dz) * 0.31, TIMBER_D, Vector3(22.0 * dz, 0, 0), 6)
	Props.cyl(p, 0.055, 0.16, uc + Vector3(0, 0.02, 0), IRON, Vector3(22.0 * dz, 0, 0), 8, 0.095)
	Props.cyl(p, 0.022, 0.2, yuz + Vector3(0, -0.3, 0.06 * dz), IRON, Vector3(90, 0, 0), 6)
	gece_alevi(p, uc + Vector3(0, 0.08, 0), w, h)


## Gece yanan alev: gündüz kurulursa gizli kurulur
static func gece_alevi(p: Node3D, yer: Vector3, w: float, h: float) -> void:
	var f := Flame.add(p, yer, w, h)
	f.set_meta("gece_alevi", true)
	f.visible = GModel.gece


## Yamaçtaki mahalle (şehir v2): bu noktadaki arazinin, mahalle tabanına göre yüksekliği. Yalnız yerleştirenin "ist_teras" imi koyduğu
## tutucunun altında; eski dünyada ve tek başına kurulan parçada zemin düzdür: 0
static func zem(n: Node, x: float, z: float) -> float:
	var q := n
	while q != null:
		if q is Node3D and q.has_meta("ist_teras"):
			var h := q as Node3D
			var w := h.transform * Vector3(x, 0, z)
			return IstGeo.h(w.x, w.z) - h.position.y
		q = q.get_parent()
	return 0.0


## (x, z) noktasındaki arazinin üstünde duran alt düğüm: içine konan yapı kendi yerinin zeminine oturur (yatay yerler değişmez)
static func oturt(p: Node3D, x: float, z: float) -> Node3D:
	var y := zem(p, x, z)
	if absf(y) < 0.005:
		return p
	var n := Node3D.new()
	n.name = "Oturt"
	n.set_meta("oturt", true)
	n.position.y = y
	p.add_child(n)
	return n


## Parçanın yerelinde arazi yüksekliği (teraslanmamış parçalar için): şehir kurucusunun koyduğu yerden okunur; şehir dışında
## geçersiz döner
static func arazi(h: Node) -> Callable:
	var q := h
	while q != null and not (q is Node3D and q.has_meta("ist_id")):
		q = q.get_parent()
	if q == null:
		return Callable()
	var x := (q as Node3D).transform
	return func(a: float, b: float) -> float:
		var w := x * Vector3(a, 0, b)
		return IstGeo.h(w.x, w.z) - x.origin.y


## Yarım küre kubbe: yalnız üst yarı (sütunlu, altı açık örtüde bütün kürenin alt yarısı tas gibi sarkıyordu)
static func kubbe(p: Node3D, c: Vector3, r: float, h: float, col: Color, seg := 12) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = h
	sm.is_hemisphere = true
	sm.radial_segments = seg
	sm.rings = maxi(4, seg / 2)
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.position = c
	mi.material_override = Props.mat(col)
	p.add_child(mi)
	return mi


## Uzak katman: listedeki her yapıya bir gövde ve bir beşik çatı. yapilar: [x, z, en (x), boy (z), saçak, mahya payı, renk, mahya z boyunca]
static func uzak(p: Node3D, yapilar: Array) -> void:
	for y: Array in yapilar:
		var o := oturt(p, y[0], y[1])
		var h: float = y[4]
		Props.box(o, Vector3(y[2], h + TEMEL, y[3]), Vector3(y[0], (h - TEMEL) * 0.5, y[1]), y[6])
		if float(y[5]) <= 0.0:
			continue
		var boyuna: bool = y[7] if y.size() > 7 else false
		var c := Props.prism(o, Vector3((float(y[2]) if boyuna else float(y[3])) + 0.8, y[5], (float(y[3]) if boyuna else float(y[2])) + 0.8),
			Vector3(y[0], h + float(y[5]) * 0.5, y[1]), TILE, Vector3(0, 0 if boyuna else 90, 0))
		c.set_meta("cati", true)


## Yapının altına inen temel (m): yamaçta kenarı boşta kalmasın
const TEMEL := 1.6


## Beşik çatı: katı üçgen prizma (çatıda durulur, içine düşülmez) + üstünde kiremit görseli (2 cm pay).
static func gable_roof(p: Node3D, cx: float, y: float, cz: float, w: float, l: float, rise: float, col := TILE, along_z := true,
		duvar := Color("dccfb0"), doku := "plaster", sacak := 0.4) -> void:
	var holder := StaticBody3D.new()
	holder.position = Vector3(cx, y, cz)
	p.add_child(holder)
	if not along_z:
		holder.rotation.y = PI * 0.5
		var t := w
		w = l
		l = t
	var cs := CollisionShape3D.new()
	var conv := ConvexPolygonShape3D.new()
	conv.points = PackedVector3Array([Vector3(-w * 0.5, 0, -l * 0.5), Vector3(w * 0.5, 0, -l * 0.5), Vector3(0, rise, -l * 0.5),
		Vector3(-w * 0.5, 0, l * 0.5), Vector3(w * 0.5, 0, l * 0.5), Vector3(0, rise, l * 0.5)])
	cs.shape = conv
	holder.add_child(cs)
	var ang := atan2(rise, w * 0.5)
	var slope := sqrt(rise * rise + (w * 0.5) * (w * 0.5))
	for s in [-1.0, 1.0]:
		var nrm := Vector3(s * sin(ang), cos(ang), 0)
		var c := Vector3(s * w * 0.25, rise * 0.5, 0) + nrm * 0.08
		var pl := Props.box(holder, Vector3(slope + 0.3, 0.12, l + 0.5), c, col, Vector3(0, 0, -s * rad_to_deg(ang)))
		pl.name = "Tile"
		pl.set_meta("cati", true)      # orta katman ayıklaması çatıyı bundan tanır (ikinci eğimin adı "Tile2" oluyor)
	var rows := int(slope / 0.55)
	var xf: Array = []
	for s in [-1.0, 1.0]:
		var nrm2 := Vector3(s * sin(ang), cos(ang), 0)
		for i in rows:
			var t2 := (i + 0.5) / rows
			var pos := Vector3(s * w * 0.5 * (1.0 - t2), rise * t2, 0) + nrm2 * 0.16
			xf.append(Transform3D(Basis.from_euler(Vector3(0, 0, -s * ang)), pos))
	multi(holder, box_mesh(Vector3(0.1, 0.05, l + 0.55)), xf, TILE_D)
	Props.box(holder, Vector3(0.3, 0.16, l + 0.6), Vector3(0, rise + 0.06, 0), TILE_D).set_meta("cati", true)
	# Alınlık: iki uçta duvarın üçgeni (açıktı, çatının içi görünüyordu); duvar yüzü saçaktan `sacak` kadar içeride
	var yb := w * 0.5 - sacak
	var ya := rise * sacak / (w * 0.5)
	for s: float in [-1.0, 1.0]:
		levha(holder, PackedVector2Array([Vector2(-yb, 0), Vector2(-yb, ya), Vector2(0, rise), Vector2(yb, ya), Vector2(yb, 0)]),
			Vector3(0, 0, s * (l * 0.5 - sacak + 0.01)), s, duvar, doku).set_meta("cati", true)


## Pencere: cephede koyu pano + çerçeve + kepenk (+z yüzüne bakar). Çarpışmasız.
static func window(p: Node3D, pos: Vector3, w := 0.6, h := 0.9, shutter := Color("3a5a8a"), dir_z := 1.0) -> void:
	Props.box(p, Vector3(w, h, 0.05), pos + Vector3(0, 0, dir_z * 0.02), Color("1d1a18"))
	Props.box(p, Vector3(w + 0.2, 0.08, 0.07), pos + Vector3(0, h * 0.5 + 0.04, dir_z * 0.03), Color("5e4e3e"))
	Props.box(p, Vector3(w + 0.2, 0.08, 0.07), pos + Vector3(0, -h * 0.5 - 0.04, dir_z * 0.03), Color("5e4e3e"))
	for s in [-1.0, 1.0]:
		Props.box(p, Vector3(w * 0.45, h, 0.04), pos + Vector3(s * (w * 0.5 + w * 0.2), 0, dir_z * 0.04), shutter)


## Kapı: ahşap kanat + çivi şeritleri + taş söve (cepheye yapışık). h = 2,2.
static func door(p: Node3D, pos: Vector3, dir_z := 1.0, w := 1.2, h := 2.2, col := Color("5a3a22")) -> void:
	Props.box(p, Vector3(w, h, 0.08), pos + Vector3(0, h * 0.5, dir_z * 0.03), col)
	for i in 3:
		Props.box(p, Vector3(w, 0.07, 0.1), pos + Vector3(0, 0.45 + i * 0.7, dir_z * 0.04), IRON)
	Props.box(p, Vector3(w + 0.5, 0.25, 0.14), pos + Vector3(0, h + 0.12, dir_z * 0.04), STONE_D)
	Props.box(p, Vector3(0.25, h, 0.14), pos + Vector3(-w * 0.5 - 0.12, h * 0.5, dir_z * 0.04), STONE_D)
	Props.box(p, Vector3(0.25, h, 0.14), pos + Vector3(w * 0.5 + 0.12, h * 0.5, dir_z * 0.04), STONE_D)


## Su yüzeyi + deniz tabanı (altında yürünür taban: suya düşen çıkabilir). x0..x1, z0..z1, su yüzeyi y=0
static func sea(p: Node3D, x0: float, x1: float, z0: float, z1: float, depth := 1.6) -> void:
	preload("res://scripts/level/donanma.gd").liman_suyu(p, Vector2(absf(x1 - x0), absf(z1 - z0)), Vector3((x0 + x1) * 0.5, -0.35, (z0 + z1) * 0.5))
	slab(p, x0, x1, z0, z1, -depth - 0.5, -depth, Color("6a6a5a"), "cobble")


## Ahşap iskele tahtası + direk sırası: x0..x1 (uzunluk boyunca), z sabit; yükseklik y, genişlik w (>= 1,6)
static func jetty(p: Node3D, z0: float, z1: float, x: float, y: float, w: float, col := Color("7a5a38")) -> void:
	var b := blk(p, Vector3(w, 0.18, absf(z1 - z0)), Vector3(x, y - 0.09, (z0 + z1) * 0.5), col, "wood")
	b.name = "Jetty"
	(b.get_child(0) as Node3D).visible = false
	b.set_meta("ground", true)      # duran kişi tahtaya basar (görünmez katı sayılmıyor, altındaki kıyıya iniyordu)
	var n := int(absf(z1 - z0) / 2.4) + 1
	var kz: Array = []
	for i in n:
		kz.append(-absf(z1 - z0) * 0.5 + 0.12 + i * 2.4)
	# Kalas döşeme, kirişler, kazıklar, payandalar (tek parça levha ve altı köşe çubuklardı)
	preload("res://scripts/level/donanma.gd").iskele(p, Vector3(x, y, (z0 + z1) * 0.5), w, absf(z1 - z0), kz, int(absf(x)) + 1, col)
	# kenar halat/korkuluk yok (iskele yaya yolu açık); bağlama babaları
	for i in range(0, n, 2):
		var z2 := minf(z0, z1) + i * 2.4
		Props.cyl(p, 0.11, 0.4, Vector3(x + (w * 0.5 - 0.15), y + 0.2, z2), TIMBER_D, Vector3.ZERO, 6)
		Props.cyl(p, 0.11, 0.4, Vector3(x - (w * 0.5 - 0.15), y + 0.2, z2), TIMBER_D, Vector3.ZERO, 6)
