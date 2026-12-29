class_name Scenery

const UZAK := preload("res://scripts/level/uzak_anit.gd")
const AgacKume := preload("res://scripts/level/agac_kume.gd")
const UzakObek := preload("res://scripts/world/uzak_obek.gd")
const BitkiKit := preload("res://scripts/level/bitki_kit.gd")
const Sokak := preload("res://scripts/world/ist/sokak.gd")
## Derin, dolu manzara için yardımcılar: yüzlerce çadır, ağaç, uzak insan, duman sütunu ve ufuk.
## Tekrarlayan nesneler MultiMesh ile çizilir (tek çizim çağrısı), yani yüzlerce tane ucuzdur.
## Hiçbir haritada ufuk boş kalmasın (kullanıcı isteği).


## Birkaç ilkel parçayı tek bir köşe renkli ağ örgüsünde birleştirir. parts: [[Mesh, Transform3D, Color], ...]
static func merged(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in parts:
		var mesh: Mesh = part[0]
		var xf: Transform3D = part[1]
		var col: Color = part[2]
		var arrays := mesh.surface_get_arrays(0)
		# yük altında yarım yüklenmiş kaynakta yüzey dizisi boş gelebilir (QA: tam136, tam139)
		if arrays.size() <= Mesh.ARRAY_VERTEX or not (arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			for i in verts.size():
				idx.append(i)
		for i in idx:
			st.set_color(col)
			st.set_normal((xf.basis * norms[i]).normalized())
			st.add_vertex(xf * verts[i])
	return st.commit()


static func _vc_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m


## MultiMesh: aynı ağ örgüsünü verilen dönüşümler ve renk çarpanlarıyla çoğaltır.
## Açıkken scatter çarpışma kurmaz (kimsenin yürümediği alan: SiegeField.kadraj)
static var katisiz := false

static func scatter(parent: Node3D, mesh: Mesh, xforms: Array, colors: Array = [], material: Material = null, solid := 0.0, hull := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	# WorldWalk örnekleri buradan okur (başsız sunucuda MultiMesh dönüşümleri saklanmıyor)
	mi.set_meta("xforms", xforms)
	if mesh != null and mesh.has_meta("bitki_kit"):
		# BİTKİ: kit ağacı kendi (rüzgârlı, sRGB köşe renkli) malzemesiyle çizilir
		mi.material_override = mesh.surface_get_material(0)
	elif material:
		mi.material_override = material
	else:
		var mat := _vc_mat()
		if mm.use_colors:
			# Örnek rengi köşe rengiyle çarpılır: gövde tonları çeşitlenir
			mat.vertex_color_use_as_albedo = true
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	UzakObek.yaz_uzak(mi)      # aynı ocağın, molozun, otun onlarca kümesi uzaktan birkaç çizim (görüntü aynı)
	if katisiz:
		return mi
	if solid > 0.0:
		solidify(mi, mesh.get_aabb(), xforms, solid, hull)
	elif mesh != null and mesh.has_meta("govde"):
		_govde_katisi(mi, mesh.get_meta("govde"), xforms)
	return mi


## Ağaç gövdeleri katı (içlerinden yürünüyordu; WorldWalk gölgelendiricili ağacı atlar): hepsi tek gövdede, düğümsüz şekiller
static func _govde_katisi(mi: MultiMeshInstance3D, olcu: Vector2, xforms: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "Govde"
	body.set_meta("proxy", true)
	var sekil := {}
	for xf: Transform3D in xforms:
		var s := xf.basis.get_scale()
		var k := Vector2i(maxi(roundi(s.x * 10.0), 1), maxi(roundi(s.y * 10.0), 1))
		if not sekil.has(k):
			var cy := CylinderShape3D.new()
			cy.radius = olcu.x * k.x * 0.1
			cy.height = olcu.y * k.y * 0.1
			sekil[k] = cy
		var o := body.create_shape_owner(body)
		body.shape_owner_add_shape(o, sekil[k])
		body.shape_owner_set_transform(o, Transform3D(Basis.IDENTITY, xf.origin + Vector3(0, olcu.y * s.y * 0.5, 0)))
	mi.add_child(body)


## Çoğaltılmış nesnelerin (çadır, köşk, araba, sandık, at) her birine ağın kutusu kadar çarpışma kutusu: içinden
## yürünmesin. shrink: yataydaki daraltma (kutu, yuvarlak/eğik biçimlerin köşelerinde görünmez duvar olmasın).
## hull: kutu yerine ağın dışbükey kabuğu (yuvarlak ve sivri çadır: kutu tabanın ortasında içine yürütüyor,
## köşelerinde ve eğik çatının üstünde görünmez duvar oluyordu).
static func solidify(mi: MultiMeshInstance3D, ab: AABB, xforms: Array, shrink := 0.85, hull := false) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Solid"
	body.set_meta("proxy", true)      # yaklaşık biçim: üstü zemin sayılmaz (Dressing üstüne eşya koymasın)
	mi.add_child(body)
	LoadingScreen.nabiz("solidify")
	if _sekil_sonra:
		for i in xforms.size():
			body.add_child(CollisionShape3D.new())
	else:
		_sekiller(body, mi, ab, xforms, shrink, hull)
	return body


## Açıkken solidify şekilleri kurmaz, yalnız yerlerini açar: çadırın çarpışması az sonra modelin kabuğundan gelecek (_model_katisi);
## iki kez kabuk kurulmasın. Model gelmezse çağıran _sekiller'i kendi çağırır
static var _sekil_sonra := false

static func _sekiller(body: StaticBody3D, mi: MultiMeshInstance3D, ab: AABB, xforms: Array, shrink: float, hull: bool) -> void:
	var pts := PackedVector3Array()
	if hull and mi.multimesh and mi.multimesh.mesh:
		pts = _kabuk(mi.multimesh.mesh)
	for i in xforms.size():
		LoadingScreen.nabiz("solidify")
		var t: Transform3D = xforms[i]
		var sc := t.basis.get_scale()
		var cs := body.get_child(i) as CollisionShape3D if i < body.get_child_count() else CollisionShape3D.new()
		if not pts.is_empty():
			# Örneğin ölçeği noktalara işlenir (çarpışma şekli ölçeklenmez)
			var cps := ConvexPolygonShape3D.new()
			cps.points = Transform3D(Basis.from_scale(Vector3(sc.x * shrink, sc.y, sc.z * shrink)), Vector3.ZERO) * pts
			cs.shape = cps
			cs.transform = Transform3D(t.basis.orthonormalized(), t.origin)
		else:
			var bs := BoxShape3D.new()
			bs.size = Vector3(ab.size.x * shrink * sc.x, ab.size.y * sc.y, ab.size.z * shrink * sc.z)
			cs.shape = bs
			cs.transform = Transform3D(t.basis.orthonormalized(), t * ab.get_center())
		if cs.get_parent() == null:
			body.add_child(cs)


## Ağın dışbükey kabuğu (sadeleştirilmiş). Hesap ağ başına ~55 ms ve yalnız üçgenlerine bağlı; aynı çadır her alayda,
## renkte yeniden kuruluyordu (43o'nun açılışında 57 kez, 7 ayrı biçim). Aynı üçgenler: aynı noktalar, bir kez. Sonuç diskte de
## durur (Sokak.onbellek_*; anahtar: üçgenlerin md5'i, motor ve oyun sürümü): ikinci açılışta hiç hesaplanmaz.
static var _kabuklar := {}        # ağın kimliği ya da üçgenlerinin md5'i → noktalar
static var _kabuk_disk := {}
static var _kabuk_acildi := false
static var _kabuk_yazilacak := false

static func _kabuk(mesh: Mesh) -> PackedVector3Array:
	var kim := [mesh.get_instance_id(), mesh.get_surface_count()]
	if _kabuklar.has(kim):
		return _kabuklar[kim]
	if not _kabuk_acildi:
		_kabuk_acildi = true
		var eski: Variant = Sokak.onbellek_oku("kabuk", _kabuk_imza())
		_kabuk_disk = eski if eski is Dictionary else {}
	var f := mesh.get_faces()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	if not f.is_empty():
		ctx.update(f.to_byte_array())
	var k := ctx.finish()
	if not _kabuk_disk.has(k):
		var cvx := mesh.create_convex_shape(true, true) as ConvexPolygonShape3D
		_kabuk_disk[k] = cvx.points if cvx else PackedVector3Array()
		if not _kabuk_yazilacak:      # açılış bitince, arka iş parçacığında, bir kez
			_kabuk_yazilacak = true
			_kabuk_yaz.call_deferred()
	_kabuklar[kim] = _kabuk_disk[k]
	return _kabuklar[kim]


static func _kabuk_imza() -> String:
	return Sokak.onbellek_imza(["kabuk", 1])


static func _kabuk_yaz() -> void:
	_kabuk_yazilacak = false
	Sokak.onbellek_yaz("kabuk", _kabuk_imza(), _kabuk_disk, true)


static func _cyl(r: float, h: float, top := -1.0, seg := 10) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if top < 0.0 else top
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c


static func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 8
	s.rings = 5
	return s


static func _boxm(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func _t(pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot).scaled(scl), pos)


# ---------------------------------------------------------------- hazır modeller

## Yuvarlak ordugâh çadırı (1 m yarıçap): gövde, koni tepe, bant, tepe direği.
static func tent_mesh(band := Color("8a2b22")) -> ArrayMesh:
	return merged([
		[_cyl(1.0, 1.4), _t(Vector3(0, 0.7, 0)), Color.WHITE],
		[_cyl(1.05, 1.3, 0.05), _t(Vector3(0, 2.05, 0)), Color(0.9, 0.9, 0.88)],
		[_cyl(1.01, 0.18), _t(Vector3(0, 1.3, 0)), band],
		[_cyl(0.03, 0.8, -1.0, 4), _t(Vector3(0, 3.0, 0)), Color("4a3020")],
		[_ball(0.06), _t(Vector3(0, 3.42, 0)), Color("b8963e")],
		[_boxm(Vector3(0.9, 1.2, 0.05)), _t(Vector3(0, 0.6, 1.0)), Color("2a2018")],
	])


## Sivri tepeli yüksek çadır (ağa çadırı): dar gövde, uzun külah, tepede alem.
static func tall_tent_mesh(band := Color("8a2b22")) -> ArrayMesh:
	return merged([
		[_cyl(0.85, 1.5), _t(Vector3(0, 0.75, 0)), Color.WHITE],
		[_cyl(0.92, 2.1, 0.02), _t(Vector3(0, 2.55, 0)), Color(0.92, 0.9, 0.86)],
		[_cyl(0.86, 0.14), _t(Vector3(0, 1.45, 0)), band],
		[_cyl(0.87, 0.1), _t(Vector3(0, 0.4, 0)), band],
		[_ball(0.08), _t(Vector3(0, 3.7, 0)), Color("d8b040")],
		[_boxm(Vector3(0.7, 1.1, 0.05)), _t(Vector3(0, 0.55, 0.85)), Color("2a2018")],
	])


## Uzun sırtlı çadır (asker koğuşu): üçgen kesitli, iki ucunda direk.
static func ridge_tent_mesh(band := Color("8a2b22")) -> ArrayMesh:
	var pr := PrismMesh.new()
	pr.size = Vector3(1.8, 1.4, 2.8)
	return merged([
		[pr, _t(Vector3(0, 0.7, 0)), Color.WHITE],
		[_boxm(Vector3(1.82, 0.12, 2.82)), _t(Vector3(0, 0.12, 0)), band],
		[_cyl(0.03, 1.8, -1.0, 4), _t(Vector3(0, 0.9, 1.45)), Color("4a3020")],
		[_cyl(0.03, 1.8, -1.0, 4), _t(Vector3(0, 0.9, -1.45)), Color("4a3020")],
		[_boxm(Vector3(0.6, 0.9, 0.04)), _t(Vector3(0, 0.45, 1.41)), Color("2a2018")],
	])


## Büyük çizgili köşk çadırı (paşa çadırı).
static func pavilion_mesh() -> ArrayMesh:
	return merged([
		[_boxm(Vector3(6.0, 2.6, 4.0)), _t(Vector3(0, 1.3, 0)), Color.WHITE],
		[_cyl(3.8, 1.8, 0.2, 4), _t(Vector3(0, 3.5, 0), Vector3(0, PI / 4.0, 0), Vector3(1.1, 1, 0.78)), Color(0.85, 0.2, 0.2)],
		[_boxm(Vector3(6.05, 0.3, 4.05)), _t(Vector3(0, 2.3, 0)), Color("d8b040")],
	])


## Servi ağacı. BİTKİ (4. tur): ortak kitten (dikey fırça dokulu, tepesi eğik; düz koni değil), boy ~7 m.
static func cypress_mesh() -> ArrayMesh:
	return AgacKume.ag("servi", 7.0) if AgacKume.acik() else BitkiKit.agac_boy("servi", 1, 7.0)


## Sokak servisi: ince, mızrak gibi (Akdeniz servisi), ~6,5 m. BİTKİ: ortak kitten.
static func cypress_slim_mesh() -> ArrayMesh:
	return AgacKume.ag("servi", 6.5) if AgacKume.acik() else BitkiKit.agac_boy("servi", 1, 6.5)


## Yuvarlak ağaç (çınar). BİTKİ: ortak kitten (dallı gövde, birbirine geçen öbekler), boy ~6,5 m.
static func plane_tree_mesh() -> ArrayMesh:
	return AgacKume.ag("cinar", 6.5) if AgacKume.acik() else BitkiKit.agac_boy("cinar", 1, 6.5)


## Uzak insan silueti (asker ya da ordugâh halkı): gövde, baş, börk.
static func figure_mesh() -> ArrayMesh:
	return merged([
		[_cyl(0.22, 1.1, 0.16, 6), _t(Vector3(0, 0.75, 0)), Color.WHITE],
		[_ball(0.14), _t(Vector3(0, 1.45, 0)), Color("e0b08a")],
		[_cyl(0.1, 0.3, 0.07, 5), _t(Vector3(0, 1.68, 0)), Color("f0ece0")],
		[_cyl(0.08, 0.5, -1.0, 4), _t(Vector3(-0.07, 0.25, 0)), Color("2a2a30")],
		[_cyl(0.08, 0.5, -1.0, 4), _t(Vector3(0.07, 0.25, 0)), Color("2a2a30")],
	])


## At (basit).
static func horse_mesh() -> ArrayMesh:
	# CANLI (kalite notu 32): canli_kit atı (orta katman, açık post; örnek rengi boyar). Kutu parça yok.
	return preload("res://scripts/world/ist/canli_kit.gd").mesh("at", 1, {"renk": Color(0.92, 0.9, 0.86), "poz": "dur"})


## At sırası: yakında gerçek at modeli (dokulu, eyerli, gölgeli), ortada sadesi, uzakta köşe renkli hafif ağ. Oyuncu ordugâhın
## içine kadar yürüyebiliyor; hafif ağ birkaç metreden kırık kâğıt gibi duruyordu.
const AT_YAKIN := 32.0
const AT_ORTA := 105.0

static func _at_sirasi(parent: Node3D, xf: Array, renk: Array, solid: bool, gece := false) -> void:
	if xf.is_empty():
		return
	var uzak := scatter(parent, horse_mesh(), xf, renk, null, 0.8 if solid else 0.0)
	if not HayvanModel.var_mi("at"):
		return
	# Üç katman aynı kutuyu kullanır: uzaklık kutunun ortasından ölçülür (yoksa sınırda bir don bir an hiç çizilmez)
	var kutu := AABB((xf[0] as Transform3D).origin, Vector3.ZERO)
	for t: Transform3D in xf:
		kutu = kutu.expand(t.origin)
	kutu = AABB(kutu.position - Vector3(1.8, 0.8, 1.8), kutu.size + Vector3(3.6, 3.4, 3.6))
	var boy := {}      # don -> dönüşümler (malzeme dona göre: eyer ve koşum kendi renginde kalır)
	for i in xf.size():
		var c: Color = renk[i]
		c.v = minf(c.v, 0.78)
		boy.get_or_add(c, []).append(xf[i])
	for c: Color in boy:
		hayvan_katman(parent, "at", "dur", boy[c], Kit.at_malzemesi(c, gece), kutu, uzak)


## Duran hayvanların yakın ve orta katmanı (gerçek modelden pişmiş, dokulu ağ); uzak: aynı hayvanların hafif ağı, katmanlar
## kurulabildiyse yalnız AT_ORTA'dan ötede çizilir. kutu: üçünün ortak sınırı (parent yereli). Çarpışma eklemez.
static func hayvan_katman(parent: Node3D, tur: String, poz: String, xf: Array, malz: Material, kutu: AABB, uzak: GeometryInstance3D) -> void:
	if not HayvanModel.var_mi(tur):
		return
	LoadingScreen.nabiz("hayvan_katman")
	var H := float(preload("res://scripts/world/ist/canli_kit.gd").tanim(tur).get("H", 1.6))
	var tam: ArrayMesh = load("res://scripts/level/ova_yolu.gd")._tam_ag(tur, H, poz)
	var orta: ArrayMesh = load("res://scripts/npc/hayvan_pisir.gd").ag(tur, H, poz, 0)
	if tam == null or orta == null or tam.get_surface_count() == 0 or orta.get_surface_count() == 0:
		return
	if uzak is MultiMeshInstance3D:
		uzak.custom_aabb = kutu
	uzak.visibility_range_begin = AT_ORTA
	uzak.visibility_range_begin_margin = 3.0
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tam if k == 0 else orta
		mm.instance_count = xf.size()
		for i in xf.size():
			mm.set_instance_transform(i, xf[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "HayvanYakin" if k == 0 else "HayvanOrta"
		mi.multimesh = mm
		mi.material_override = malz
		mi.custom_aabb = kutu
		mi.set_meta("no_walk", true)      # çarpışma uzak ağın düğümünde
		mi.set_meta("no_bake", true)
		mi.visibility_range_begin = 0.0 if k == 0 else AT_YAKIN
		mi.visibility_range_begin_margin = 0.0 if k == 0 else 2.0
		mi.visibility_range_end = AT_YAKIN if k == 0 else AT_ORTA
		mi.visibility_range_end_margin = 2.0 if k == 0 else 3.0
		parent.add_child(mi)


## Uzaktaki kule ya da ev (ufuk dolgusu).
## Birim uzak ev (taban ±0,5, duvar üstü y 1): taş zemin kat, sıvalı ve az çıkmalı üst kat, kapı, kepenkli pencereler, saçaklı kırma
## kiremit çatı, baca. ASCI 44: uzaktaki bütün köy ve mahalleler ak küp + dört dilimli koniydi. Pencereler duvar ızgarasının
## gözleridir (üstüne konmuş levha değil: uzakta titremez). Renkler doğrusal; örnek rengi hepsini çarpar.
static var _ev_agi: ArrayMesh
static func house_mesh() -> ArrayMesh:
	if _ev_agi != null:
		return _ev_agi
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dort := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, renk: Color) -> void:
		# a sol alt, b sağ alt, c sağ üst, d sol üst (dışarıdan bakınca)
		var n := (b - a).cross(d - a).normalized()
		for v: Vector3 in [a, c, b, a, d, c]:
			st.set_color(renk)
			st.set_normal(n)
			st.add_vertex(v)
	var siva := Color(0.56, 0.5, 0.41)
	var tas := Color(0.34, 0.31, 0.26)
	var ahsap := Color(0.13, 0.085, 0.055)
	var cam := Color(0.035, 0.035, 0.04)
	var kepenk := Color(0.16, 0.11, 0.07)
	# sıra: [alt y, üst y, [x sınırları], [renkler]]; aynı renkli komşu gözler tek dörtgen (kuşatma sahnesinde 2600 ev var)
	var P := [-0.5, -0.36, -0.3, -0.2, -0.14, 0.14, 0.2, 0.3, 0.36, 0.5]
	var pr := [siva, kepenk, cam, kepenk, siva, kepenk, cam, kepenk, siva]
	for yuz in 4:
		var bs := Basis(Vector3.UP, yuz * PI * 0.5)
		var on := yuz % 2 == 0
		var ust_z := 0.535 if on else 0.5
		var sira: Array = [[0.0, 0.42, [-0.5, -0.07, 0.07, 0.5], [tas, ahsap, tas]] if yuz == 0 else [0.0, 0.42, [-0.5, 0.5], [tas.darkened(0.05 * yuz)]],
			[0.42, 0.46, [-0.5, 0.5], [ahsap]], [0.46, 0.58, [-0.5, 0.5], [siva]],
			[0.58, 0.84, P, pr] if on else [0.58, 0.84, [-0.5, -0.07, 0.07, 0.5], [siva, cam, siva]], [0.84, 1.0, [-0.5, 0.5], [siva]]]
		for j in sira.size():
			var r: Array = sira[j]
			var za := ust_z if j >= 2 else 0.5
			var zb := ust_z if j >= 1 else 0.5
			for i in (r[3] as Array).size():
				dort.call(bs * Vector3(r[2][i], r[0], za), bs * Vector3(r[2][i + 1], r[0], za), bs * Vector3(r[2][i + 1], r[1], zb), bs * Vector3(r[2][i], r[1], zb), r[3][i])
	# yandaki çıkma boşluğu (üst katın 3,5 cm'lik yan yüzü)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var k: Array = [Vector3(0.5 * sx, 0.46, 0.5 * sz), Vector3(0.5 * sx, 0.46, 0.535 * sz), Vector3(0.5 * sx, 1.0, 0.535 * sz), Vector3(0.5 * sx, 1.0, 0.5 * sz)]
			if sx * sz > 0.0:
				k = [k[1], k[0], k[3], k[2]]
			dort.call(k[0], k[1], k[2], k[3], siva.darkened(0.1))
	# kırma çatı: saçak, iki kiremit kuşağı, mahya
	var kir := Color(0.36, 0.125, 0.075)
	var e := 0.6
	var h0 := 0.97
	var ort := 0.34
	var hm := 1.17
	var mh := 0.17
	var ht := 1.34
	var alt := [Vector3(-e, h0, e), Vector3(e, h0, e), Vector3(e, h0, -e), Vector3(-e, h0, -e)]
	var orta := [Vector3(-ort - 0.04, hm, ort - 0.04), Vector3(ort + 0.04, hm, ort - 0.04), Vector3(ort + 0.04, hm, -ort + 0.04), Vector3(-ort - 0.04, hm, -ort + 0.04)]
	var tep := [Vector3(-mh, ht, 0.0), Vector3(mh, ht, 0.0), Vector3(mh, ht, 0.0), Vector3(-mh, ht, 0.0)]
	for k in 4:
		var q := (k + 1) % 4
		dort.call(alt[k], alt[q], orta[q], orta[k], kir.darkened(0.12 if k % 2 == 0 else 0.22))
		dort.call(orta[k], orta[q], tep[q], tep[k], kir.lightened(0.03 if k % 2 == 0 else 0.0))
		var ic0: Vector3 = alt[k] * Vector3(0.8, 1.0, 0.8)
		var ic1: Vector3 = alt[q] * Vector3(0.8, 1.0, 0.8)
		dort.call(ic0, ic1, alt[q], alt[k], ahsap)
	for k in 4:
		var bb := Basis(Vector3.UP, k * PI * 0.5)
		var o := Vector3(0.24, 0, -0.12)
		dort.call(o + bb * Vector3(-0.045, 1.1, 0.045), o + bb * Vector3(0.045, 1.1, 0.045), o + bb * Vector3(0.045, 1.42, 0.045), o + bb * Vector3(-0.045, 1.42, 0.045), tas)
	dort.call(Vector3(0.195, 1.42, -0.075), Vector3(0.285, 1.42, -0.075), Vector3(0.285, 1.42, -0.165), Vector3(0.195, 1.42, -0.165), cam)
	_ev_agi = st.commit()      # ~100 üçgen
	return _ev_agi


# ---------------------------------------------------------------- sahne parçaları

## G26: ordugâh çadırlarının G-model karşılıkları (sıra: yuvarlak, sivri, sırtlı, paşa köşkü). [model, ön yüz, hedef ayak
## (birim örnek ölçeğinde x, z m), boy üst sınırı (m), tipik örnek ölçeği]. Ölçüm: docs/_kanit_mekan26/olcum.md.
## G26b (DÜZELTME 8): sırık demetli `cadir_can` yerine asker çadırı `asker_cadiri2` (gerçek ölçü 4 m; tipik örnek ölçeği
## 4 / 2,16 = 1,85, çeşit çarpanı [0,85; 1,15]).
const CAMP_MODEL := [
	["asker_cadiri2", "+x", Vector2(2.16, 2.16), 4.0, 1.85],
	["cadir_koni", "-z", Vector2(1.9, 1.9), 4.2, 2.25],
	["cadir_subay", "-z", Vector2(1.8, 2.8), 3.0, 2.25],
	["ordugah_cadir_buyuk", "+x", Vector2(6.4, 4.2), 5.6, 1.0],
]

## G26: çoğaltılmış eski çadırın yerine model (çarpışma ve WorldWalk örnekleri eski çoklu ağdan: o ağ yerinde kalır, yalnız
## çizilmez). Model yalnız oynanan alanlara (avoid dikdörtgenleri) YAKIN_M içindeki çadırlarda; uzaktakiler bugünkü ağla
## (KARAR 9: uzak katman bugünkü siluet; kuşatma ovasının binlerce çadırı modelle 9 M üçgen ekliyordu). Model ağı tipik
## ölçekte pişer (dış hat o ölçeğe göre), örnek dönüşümü o ölçeğe bölünür.
const YAKIN_M := 140.0

static func _camp_model(parent: Node3D, eski: MultiMeshInstance3D, spec: Array, xforms: Array, cols: Array, avoid: Array, mesh: Mesh) -> void:
	if eski == null or xforms.is_empty() or not GModel.acik() or not GModel.var_mi(String(spec[0])):
		return
	var s0: float = spec[4]
	var hedef := {"ayak": (spec[2] as Vector2) * s0, "boy": float(spec[3]) * s0, "on": String(spec[1]), "kat": "kumas"}
	var gercek := GModel.gercek_var(String(spec[0]))
	if gercek:
		hedef = GModel.gercek_hedef(String(spec[0]), {"on": String(spec[1]), "kat": "kumas"})
	var xs: Array = []
	var uzak: Array = []
	var uzak_m: Array = []       # uzaktakilerin model dönüşümü (oyuncu yaklaşınca: cadir_yakin.gd)
	var uzak_c: Array = []
	var hepsi: Array = []
	for i in xforms.size():
		var xf: Transform3D = xforms[i]
		var sc := xf.basis.get_scale()
		var u := (sc.x + sc.z) * 0.5 / s0
		# G26b (G26 denetimi "meydan: diz boyu minyatür çadır"): örnek ölçeği 1,5–3 → tipik ölçeğe göre 0,67…1,33; küçük uçta
		# koni ve subay çadırı da diz boyuna iniyordu. Her türde çeşit çarpanı [0,85; 1,15] (yerleşim ve rng aynı)
		u = clampf(u, 0.85, 1.15)
		var mxf := Transform3D(Basis(Vector3.UP, xf.basis.get_euler().y + PI).scaled(Vector3(u, u * clampf(sc.y / maxf(sc.x, 1e-3), 0.9, 1.1), u)), xf.origin + Vector3(0, 0.1, 0))
		hepsi.append(mxf)
		if _yakin(xf.origin, avoid):
			xs.append(mxf)
			continue
		uzak_m.append([mxf, uzak.size(), xf])
		uzak.append(xf)
		if not cols.is_empty():
			uzak_c.append(cols[i])
	_model_katisi(eski, GModel.pismis_ag(String(spec[0]), hedef), hepsi)
	if xs.is_empty():
		if not uzak_m.is_empty() and cadir_yakin_kur(parent):
			load("res://scripts/level/cadir_yakin.gd").al(parent).ekle(String(spec[0]), hedef, eski, uzak_m)
		return
	# G26b (DÜZELTME 9): aynı türden yan yana çok çadır → iki bez tonu (dönüş zaten rastgele)
	var xs_a: Array = []
	var xs_b: Array = []
	for i in xs.size():
		(xs_a if i % 2 == 0 else xs_b).append(xs[i])
	var out := GModel.coklu(parent, String(spec[0]), hedef, xs_a, false)
	if out.is_empty():
		return
	var hb := hedef.duplicate()
	hb["ton"] = Color(0.9, 0.86, 0.78)
	GModel.coklu(parent, String(spec[0]), hb, xs_b, false)
	eski.multimesh.visible_instance_count = 0
	if not uzak.is_empty():
		# uzaktakiler bugünkü ağla, çarpışmasız ve WorldWalk dışı (çarpışma/örnek kaydı yukarıdaki eski ağda)
		var umi := scatter(parent, mesh, uzak, uzak_c, eski.material_override if cols.is_empty() else null)
		umi.set_meta("no_walk", true)
		umi.remove_meta("xforms")
		if cadir_yakin_kur(parent):
			load("res://scripts/level/cadir_yakin.gd").al(parent).ekle(String(spec[0]), hedef, umi, uzak_m)


static func cadir_yakin_kur(parent: Node3D) -> bool:
	return parent != null and DisplayServer.get_name() != "headless"


## Modele çevrilen çadırların çarpışması görünen modelin kabuğundan, görünen ölçekte: eski ağın kabuğu (yarıçap 3 m'ye
## varıyor) kırpılmış modelden (en çok 2,3 m) büyüktü, büyük çadırların çevresinde görünmez duvar kalıyordu.
static func _model_katisi(eski: MultiMeshInstance3D, aglar: Array, xfs: Array) -> void:
	var body := eski.get_node_or_null("Solid") as StaticBody3D
	if body == null or aglar.is_empty() or body.get_child_count() != xfs.size():
		return
	var pts := PackedVector3Array()
	for m: Mesh in aglar:
		pts.append_array(_kabuk(m))
	if pts.size() < 4:
		return
	for i in xfs.size():
		LoadingScreen.nabiz("solidify")
		var t: Transform3D = xfs[i]
		var cps := ConvexPolygonShape3D.new()
		cps.points = Transform3D(Basis.from_scale(t.basis.get_scale() * Vector3(0.97, 1.0, 0.97)), Vector3.ZERO) * pts
		var cs := body.get_child(i) as CollisionShape3D
		cs.shape = cps
		cs.transform = Transform3D(t.basis.orthonormalized(), t.origin)
	eski.set_meta("no_walk", true)      # her çadırın kendi katısı var: WorldWalk eski ağın ölçüsünde ikinci kutu koymasın


static func _yakin(p: Vector3, avoid: Array) -> bool:
	for r: Rect2 in avoid:
		var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.z, r.position.y, r.end.y))
		if q.distance_to(Vector2(p.x, p.z)) < YAKIN_M:
			return true
	return false


## Çadırların kapladığı yerler: parent başına hücre sözlüğü. Aynı parent'a kurulan katmanlar birbirini görür; başka bir
## kurucu kendi çadırını önceden cadir_kaydet ile yazarsa dolgu ordugâhı onun üstüne gelmez.
const CADIR_HUCRE := 8.0

static func cadir_kaydet(parent: Node, p: Vector3, r: float) -> void:
	if not parent.has_meta("cadir_defteri"):
		parent.set_meta("cadir_defteri", {})
	var df: Dictionary = parent.get_meta("cadir_defteri")
	var k := Vector2i(floori(p.x / CADIR_HUCRE), floori(p.z / CADIR_HUCRE))
	if not df.has(k):
		df[k] = []
	(df[k] as Array).append(Vector3(p.x, p.z, r))


## Yamaçtaki çadırın eteği aşağı yanda havada kalıyor, altından içi görünüyordu: çadır eteğinin değdiği en alçak zemine oturur.
## Döner: çadırın dibi (y); yer ETEK_DIK'ten dikse INF (oraya çadır kurulmaz)
const ETEK_DIK := 1.0      # m: ortası ile eteğinin en alçak yeri arasında en çok
static func cadir_zemini(height: Callable, p: Vector3, r: float) -> float:
	var y: float = height.call(p.x, p.z)
	var en := y
	for o: Vector2 in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		en = minf(en, float(height.call(p.x + o.x, p.z + o.y)))
	return INF if y - en > ETEK_DIK else en


## p'deki r yarıçaplı şey kayıtlı bir çadıra değiyor mu
static func cadir_degiyor(parent: Node, p: Vector3, r: float, pay := 0.4) -> bool:
	if not parent.has_meta("cadir_defteri"):
		return false
	var df: Dictionary = parent.get_meta("cadir_defteri")
	var k := Vector2i(floori(p.x / CADIR_HUCRE), floori(p.z / CADIR_HUCRE))
	for i in range(-1, 2):
		for j in range(-1, 2):
			for c: Vector3 in df.get(k + Vector2i(i, j), []):
				if Vector2(c.x - p.x, c.y - p.z).length() < c.z + r + pay:
					return true
	return false


## Çadıra değiyorsa yakınında boş yer arar (yasak: avoid ve gizle dikdörtgenleri). Yer yoksa Vector3.INF
static func cadir_disina(parent: Node, p: Vector3, r: float, yasak: Array, rn: RandomNumberGenerator, pay := 0.4) -> Vector3:
	if not cadir_degiyor(parent, p, r, pay):
		return p
	for k in 14:
		var a := rn.randf() * TAU
		var q := p + Vector3(sin(a), 0, cos(a)) * (r + rn.randf_range(1.0, 3.0) + k * 0.6)
		if not _blocked(q, yasak) and not cadir_degiyor(parent, q, r, pay):
			return q
	return Vector3.INF


## Ordugâh: halka biçiminde yüzlerce çadır, köşkler, ağaçlar, uzak askerler, atlar ve duman sütunları.
## avoid: Rect2 listesi (x, z) — oynanan alan ve yollar boş kalır.
## solid false: çarpışmasız (uzak dolgu; yürünmeyen yerler: yüklemeyi yavaşlatmaz)
## havuz: aynı parent'a kurulan birkaç ordugâhın uzak siluetleri birlikte (Crowd.place'in havuz'u; sonunda Crowd.uzak_kur)
static func camp(parent: Node3D, center: Vector3, r0: float, r1: float, count: int, avoid: Array, height: Callable, seed := 1453, night := false, solid := true, havuz = null) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	# G26b: eski dünyanın (SiegeField) ordugâhında bölümün düz alanı (SiegeField.flat_rects = keep, dünya ekseni; ordugâh
	# SiegeField'ın alt düğümünde aynı eksende) çadırsız kalır
	var gizle: Array = SiegeField.flat_rects if parent.get_parent() is SiegeField else []
	# Bitki boyası tonları (kök boya, çivit, cehri): soluk, organik; düz plastik renk yok
	var bands := [Color("7a3a2e"), Color("3e4c68"), Color("56603e"), Color("9a7442")]
	var groups: Array = [[], [], [], []]
	var gcols: Array = [[], [], [], []]
	# Yer değiştirme zarı ayrı: asıl sıra (çadırların eski yerleri, renkleri, boyları) aynı kalır
	var rk := RandomNumberGenerator.new()
	rk.seed = seed * 31 + 7
	var yasak: Array = avoid + gizle
	# Paşa köşkleri zar kullanmaz: yerleri önce deftere girer ki çadırlar onların içine düşmesin
	var kosk: Array = []
	for i in 8:
		var ka := TAU * i / 8.0 + 0.3
		var kp := center + Vector3(sin(ka) * (r1 * 0.7), 0, cos(ka) * (r1 * 0.7))
		if _blocked(kp, avoid) or _blocked(kp, gizle):
			continue
		kp = cadir_disina(parent, kp, 3.8, yasak, rk)
		if kp != Vector3.INF:
			cadir_kaydet(parent, kp, 3.8)
			kosk.append([kp, ka])
	var tries := 0
	var placed := 0
	while placed < count and tries < count * 8:
		tries += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf_range(r0 * r0, r1 * r1))
		var p := center + Vector3(sin(a) * r, 0, cos(a) * r)
		if _blocked(p, avoid):
			continue
		p.y = height.call(p.x, p.z) - 0.1
		var s := rng.randf_range(1.5, 3.0)
		var g := rng.randi() % 4
		var xf := _t(p, Vector3(0, rng.randf() * TAU, 0), Vector3(s, s * rng.randf_range(0.9, 1.1), s))
		var col: Color = [Color("d4c8aa"), Color("cbbd9c"), Color("bcad8c"), Color("ddd1b6"), Color("a8987a")][rng.randi() % 5]
		placed += 1
		# G26b: bölümün düz alanına düşen çadır kurulmaz: zeminin altında kalıp yalnız tepesi görünüyordu (CampDay pazarında
		# "diz boyu minyatür çadır", G26 denetimi). Rastgele sayılar çekildikten sonra: rng ve öteki çadırlar aynı
		if _blocked(p, gizle):
			continue
		# Birbirine bakılmadan saçılınca çift çadırlar oluyordu (biri ötekinin içinde): değen çadır yakındaki boş yere geçer
		var tur: int = (groups[g].size() * 7 + g) % 5
		var cr: float = maxf(s * (1.05 if tur < 3 else (0.92 if tur == 3 else 1.45)), 2.1)
		var yer := cadir_disina(parent, p, cr, yasak, rk)
		if yer == Vector3.INF:
			continue
		yer.y = (cadir_zemini(height, yer, cr * 0.9) if solid else float(height.call(yer.x, yer.z))) - 0.1      # yürünmeyen uzak dolguda etek görünmez
		if yer.y == INF:
			continue
		xf.origin = yer
		cadir_kaydet(parent, xf.origin, cr)
		groups[g].append(xf)
		gcols[g].append(col)
	for g in 4:
		if groups[g].is_empty():
			continue
		# Aynı grupta üç biçim: yuvarlak çadır, sivri tepeli yüksek çadır, uzun sırtlı çadır
		var by_kind: Array = [[[], []], [[], []], [[], []]]
		for i in groups[g].size():
			var k: int = (i * 7 + g) % 5
			k = 0 if k < 3 else (1 if k == 3 else 2)
			by_kind[k][0].append(groups[g][i])
			by_kind[k][1].append(gcols[g][i])
		var meshes := [tent_mesh(bands[g]), tall_tent_mesh(bands[g]), ridge_tent_mesh(bands[g])]
		for k in 3:
			if not by_kind[k][0].is_empty():
				_sekil_sonra = solid and GModel.acik() and GModel.var_mi(String(CAMP_MODEL[k][0]))
				var smi := scatter(parent, meshes[k], by_kind[k][0], by_kind[k][1], null, 0.97 if solid else 0.0, solid)
				_sekil_sonra = false
				_camp_model(parent, smi, CAMP_MODEL[k], by_kind[k][0], by_kind[k][1], avoid, meshes[k])
				var govde := smi.get_node_or_null("Solid") as StaticBody3D
				if govde != null and govde.get_child_count() > 0 and (govde.get_child(0) as CollisionShape3D).shape == null:
					_sekiller(govde, smi, (meshes[k] as Mesh).get_aabb(), by_kind[k][0], 0.97, solid)      # model gelmedi
	# Paşa köşkleri
	var pav: Array = []
	for kk: Array in kosk:
		var p: Vector3 = kk[0]
		p.y = cadir_zemini(height, p, 3.0) - 0.1
		if p.y == INF:
			continue
		pav.append(_t(p, Vector3(0, float(kk[1]), 0)))
	if not pav.is_empty():
		var pmesh := pavilion_mesh()
		var pmi := scatter(parent, pmesh, pav, [], null, 0.85)
		_camp_model(parent, pmi, CAMP_MODEL[3], pav, [], avoid, pmesh)
	# Sancak direkleri ve tuğlar
	for i in 18:
		var a := rng.randf() * TAU
		var r := rng.randf_range(r0, r1)
		var p := center + Vector3(sin(a) * r, 0, cos(a) * r)
		# ASCI 44: çadırlardaki kural sancak, tuğ, köşk, at ve dumanda yoktu: bölümün düz alanında iki metre toprağa gömülü
		# tuğun yalnız püskülü yerde duruyordu
		if _blocked(p, avoid) or _blocked(p, gizle):
			continue
		p = cadir_disina(parent, p, 0.3, yasak, rk, 0.2)      # direk çadırın içinden çıkmasın
		if p == Vector3.INF:
			continue
		p.y = height.call(p.x, p.z)
		# G26: sancak ve tuğ G-modeli (dönüşümlü; çarpışmasız, bugünkü gibi)
		# G26b: `sancak2` (kırmızı / yeşil) ve at kuyruklu tuğ, gerçek ölçüde; sıra kırmızı, tuğ, yeşil (yan yana iki özdeş yok)
		if i % 3 == 1:
			preload("res://scripts/level/tug.gd").koy(parent, p, 3.1, float(i) * 0.8, i / 3 % 2)
			continue
		var smod := "sancak2"
		var shd := GModel.gercek_hedef(smod, {"kat": "kumas", "golge": false})
		if i % 3 == 2:
			shd["kirmizi"] = Color("2f6a3a")
		if GModel.koy(parent, smod, p, float(i) * 47.0, shd) != null:
			continue
		Props.cyl(parent, 0.07, 7.0, p + Vector3(0, 3.5, 0), Color("5a4028"), Vector3.ZERO, 5)
		preload("res://scripts/world/ist/kumas.gd").bayrak(parent, p + Vector3(0, 6.85, 0.06), Vector3.BACK, 1.8, 1.2, [Color("b3262d"), Color("2f5fa8"), Color("3a6b3a")][i % 3], [], 8, "Sancak")
	# Uzak askerler ve ordugâh halkı: küçük kümeler hâlinde, kimse boş dikilmez (_halk_kumesi)
	var figs: Array = []
	for i in count:
		var a := rng.randf() * TAU
		var r := rng.randf_range(r0 * 0.85, r1)
		var p := center + Vector3(sin(a) * r, 0, cos(a) * r)
		if _blocked(p, avoid):
			continue
		var kume: Array = []
		var n := rng.randi_range(1, 3)
		for k in n:
			var q := p + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2))
			q.y = height.call(q.x, q.z)
			var c: Color = [Color("b3262d"), Color("2f5fa8"), Color("7a5a3a"), Color("3a6b3a"), Color("c98a3a"), Color("8a6a4a")][rng.randi() % 6]
			kume.append([_t(q, Vector3(0, rng.randf() * TAU, 0)), {"side": "O", "coat": c, "hat": "bork", "arm": ""} if k == 0 else {"side": "C", "coat": c, "hat": "turban"}])
		if _blocked(p, gizle):
			continue
		var hp := cadir_disina(parent, p, 1.2, yasak, rk, 0.1)      # küme çadırın içinde oturmasın
		if hp == Vector3.INF:
			continue
		figs.append_array(kume if HALK0 else _halk_kumesi(hp, n, height, seed * 7919 + i))
	var halk := Crowd.place(parent, figs, true, solid, havuz)
	if not HALK0:
		# Oyuncunun gezdiği yere yakın kümeler arada bir döner, birbirine bakar (uzaktakinin dönüşü görünmez)
		Crowd.idle_vary(halk.filter(func(m: MultiMeshInstance3D) -> bool:
			var o: Vector3 = m.multimesh.get_instance_transform(0).origin if m.multimesh.instance_count > 0 else Vector3.INF
			return Vector2(o.x - center.x, o.z - center.z).length() < 75.0), {"max_mm": 1, "turn": 0.35})
	# At sıraları
	for line in 5:
		var horses: Array = []
		var hcols: Array = []
		var a := rng.randf() * TAU
		var r := rng.randf_range(r0 * 1.2, r1 * 0.9)
		var base := center + Vector3(sin(a) * r, 0, cos(a) * r)
		if _blocked(base, avoid):
			continue
		# At sırası çadırların içinden geçiyorsa sıra bütünüyle yana kayar
		for t in 24:
			var aday := base + Vector3(sin(a), 0, cos(a)) * (1.5 * ceilf(t * 0.5) * (1.0 if t % 2 == 0 else -1.0))
			var bos := true
			for k in 8:
				var q := aday + Vector3(cos(a) * k * 1.3, 0, -sin(a) * k * 1.3)
				if _blocked(q, avoid) or cadir_degiyor(parent, q, 1.2, 0.1):
					bos = false
					break
			if bos:
				base = aday
				break
		for k in 8:
			var q := base + Vector3(cos(a) * k * 1.3, 0, -sin(a) * k * 1.3)
			if _blocked(q, gizle):
				rng.randi()      # sıra aynı kalsın
				continue
			# yamaçta gövde ön ve arka ayağın bastığı yere göre yatar (arka ayaklar havada kalmasın)
			var ileri := Vector3(sin(a), 0, cos(a)) * 0.6
			var on: float = height.call(q.x + ileri.x, q.z + ileri.z)
			var ar: float = height.call(q.x - ileri.x, q.z - ileri.z)
			q.y = (on + ar) * 0.5
			horses.append(_t(q, Vector3(-atan2(on - ar, 1.2), a, 0)))      # sıraya dik, yan yana (burun kuyruğa diziliyor, iç içe giriyorlardı)
			hcols.append([Color("6a4a2c"), Color("3a2a1e"), Color("c8b8a0"), Color("8a6a4a")][rng.randi() % 4])
		_at_sirasi(parent, horses, hcols, solid, night)
	# Duman sütunları (ocaklar)
	for i in 10:
		var a := rng.randf() * TAU
		var r := rng.randf_range(r0, r1 * 0.8)
		var p := center + Vector3(sin(a) * r, 0, cos(a) * r)
		if _blocked(p, avoid) or _blocked(p, gizle):
			continue
		p.y = height.call(p.x, p.z)
		smoke_column(parent, p, night)


## ASCI 44 (sahibi: "sağda solda dimdik duran asker olmamalı, doğal olmalı; etrafıyla sohbet etmeli ya da gökyüzünü
## izlemeli"). Ordugâh halkı eskiden rastgele yöne bakan boş duruşlu kişilerdi. Şimdi her küme bir iştedir: karşılıklı sohbet,
## birinin gösterdiği göğe bakanlar, yerde halka olup oturanlar. Kişi türü ile duruş eşlidir: hücre başına ağ türü sayısı
## eskisi kadar (12), çizim artmaz. GDERI_HALK0=1: eskisi
static var HALK0 := OS.has_environment("GDERI_HALK0")
const _H_KIRMIZI := {"side": "O", "coat": Color("b3262d"), "hat": "bork", "arm": ""}
const _H_MAVI := {"side": "O", "coat": Color("2f5fa8"), "hat": "bork", "arm": ""}
const _H_YESIL := {"side": "O", "coat": Color("3a6b3a"), "hat": "bork", "arm": ""}
const _H_AZAP := {"side": "O", "coat": Color("8a6a4a"), "hat": "turban", "arm": ""}
const _H_ISCI := {"side": "C", "coat": Color("7a5a3a"), "hat": "turban", "tip": "osm_isci"}
const _H_ESNAF := {"side": "C", "coat": Color("c98a3a"), "hat": "turban", "tip": "osm_esnaf"}
## [düzen, [tür, duruş]…]; düzen: "yuz" ortaya dönük halka, "yan" yan yana aynı yöne
const HALK_TEK := [["yan", [_H_KIRMIZI, "sit_ground"]], ["yan", [_H_ISCI, "goge_bak"]], ["yan", [_H_AZAP, "goge_siper"]], ["yan", [_H_AZAP, "sit_ground"]]]
const HALK_IKI := [["yuz", [_H_KIRMIZI, "sohbet_el"], [_H_ISCI, "sohbet_dinle"]], ["yuz", [_H_ESNAF, "sohbet_iki_el"], [_H_MAVI, "sohbet_gul"]],
	["yuz", [_H_AZAP, "sohbet_el"], [_H_KIRMIZI, "sohbet_dinle"]], ["yuz", [_H_KIRMIZI, "sit_ground"], [_H_AZAP, "sit_ground"]],
	["yan", [_H_YESIL, "goge_isaret"], [_H_ISCI, "goge_bak"]]]
const HALK_UC := [["yuz", [_H_KIRMIZI, "sohbet_el"], [_H_ISCI, "sohbet_dinle"], [_H_MAVI, "sohbet_gul"]],
	["yuz", [_H_ESNAF, "sohbet_iki_el"], [_H_KIRMIZI, "sohbet_dinle"], [_H_MAVI, "sohbet_gul"]],
	["yuz", [_H_KIRMIZI, "sit_ground"], [_H_ISCI, "sit_ground"], [_H_AZAP, "sit_ground"]],
	["yan", [_H_YESIL, "goge_isaret"], [_H_ISCI, "goge_bak"], [_H_AZAP, "goge_siper"]]]


## Ateş başındakiler: çoğu bağdaş kurmuş, biri ayakta anlatır, biri dinler, biri göğe bakar. liste: [Transform3D (ateşe dönük), …]
const HALKA := [[_H_KIRMIZI, "sit_ground"], [_H_AZAP, "sit_ground"], [_H_MAVI, "sohbet_el"], [_H_YESIL, "sit_ground"],
	[_H_KIRMIZI, "sohbet_dinle"], [_H_ISCI, "sit_ground"], [_H_AZAP, "sit_ground"], [_H_ISCI, "goge_bak"]]


static func ates_halkasi(liste: Array) -> Array:
	var out: Array = []
	for i in liste.size():
		var h: Array = HALKA[(i * 3 + i / 8) % HALKA.size()]
		var sp: Dictionary = (h[0] as Dictionary).duplicate()
		sp["pose"] = h[1]
		out.append([liste[i][0], sp])
	return out


## yon: yan yana duranların baktığı yön (INF: rastgele)
static func _halk_kumesi(p: Vector3, n: int, height: Callable, tohum: int, yon := INF) -> Array:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var liste: Array = [HALK_TEK, HALK_IKI, HALK_UC][clampi(n, 1, 3) - 1]
	var d: Array = liste[rn.randi() % liste.size()]
	var don := rn.randf() * TAU
	if yon != INF and d[0] == "yan":
		don = yon
	var out: Array = []
	for k in n:
		var kisi: Array = d[1 + k]
		var otur: bool = kisi[1] == "sit_ground"
		var q := p
		var yaw := don
		if d[0] == "yuz":
			var a := don + TAU * k / n + rn.randf_range(-0.2, 0.2)
			var r := (0.72 if otur else 0.5) + (0.12 if n == 3 else 0.0) + rn.randf_range(-0.05, 0.1)
			q += Vector3(sin(a), 0, cos(a)) * r
			yaw = a + PI + rn.randf_range(-0.22, 0.22)
		else:
			q += Vector3(cos(don), 0, -sin(don)) * (k - (n - 1) * 0.5) * 0.85 + Vector3(sin(don), 0, cos(don)) * rn.randf_range(-0.25, 0.25)
			yaw += rn.randf_range(-0.25, 0.25)
		q.y = height.call(q.x, q.z)
		var sp: Dictionary = (kisi[0] as Dictionary).duplicate()
		sp["pose"] = kisi[1]
		out.append([_t(q, Vector3(0, yaw, 0), Vector3.ONE * rn.randf_range(0.95, 1.04)), sp])
	return out


static func _blocked(p: Vector3, avoid: Array) -> bool:
	for rect in avoid:
		if (rect as Rect2).has_point(Vector2(p.x, p.z)):
			return true
	return false


## İnce, yükselen duman sütunu (uzaktan görünen ocak dumanı).
static func smoke_column(parent: Node3D, pos: Vector3, night := false) -> void:
	var p := CPUParticles3D.new()
	p.position = pos + Vector3(0, 1.0, 0)
	# Sütun aralıksız, topaklar yumuşak (41o suru: 12 yarı saydam küre gökte tek tek duran baloncuk gibiydi)
	p.amount = 26
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.mesh = Vfx.duman(0.78, Color(0.18, 0.19, 0.25, 0.34) if night else Color(0.98, 0.96, 0.93, 0.42))
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -12.0
	p.angular_velocity_max = 12.0
	p.color_ramp = Vfx._grad([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0.0)])
	p.direction = Vector3.UP
	p.spread = 6.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0.25, 0.1, 0)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 2.6
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.4))
	sc.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = sc
	p.add_to_group("scenery_smoke")
	parent.add_child(p)
	p.add_child(DumanUykusu.new())


## HIZ (43o denetimi): CPUParticles3D yalnız gizliyken durur; kadraj dışındaki 75-80 ordugâh sütunu her karede işlemcide
## yürüyordu. Sütun hiçbir görüntüde yokken durur, görününce kaldığı yerden sürer (sütun hep dolu). İlk karelerde hep işlenir:
## `preprocess` ilk işlenen karede çalışır, o kareden önce durdurulan sütun dönünce boş görünürdü. Kutu dumanın bütün yolunu alır
## (7 sn'de 12 m yükselir, rüzgârla 6 m kayar, topak 3 m; dünya yönünde kaydığı için dört yana eşit).
class DumanUykusu extends VisibleOnScreenNotifier3D:
	var _n := 0

	func _init() -> void:
		aabb = AABB(Vector3(-13.0, -4.0, -13.0), Vector3(26.0, 26.0, 26.0))
		process_mode = Node.PROCESS_MODE_PAUSABLE      # ana düğüm durunca bu durmaz

	func _ready() -> void:
		if DisplayServer.get_name() == "headless":      # başsız sunucu görünürlük bildirmez
			set_process(false)
			return
		screen_entered.connect(_uyan)
		screen_exited.connect(_uyu)
		visibility_changed.connect(func() -> void:
			_uyan()
			_n = 0
			set_process(true))

	func _process(_delta: float) -> void:
		if not is_visible_in_tree():
			return
		_n += 1
		if _n > 4:
			set_process(false)
			if not is_on_screen():
				_uyu()

	func _uyan() -> void:
		get_parent().process_mode = Node.PROCESS_MODE_INHERIT

	func _uyu() -> void:
		if _n > 4:
			get_parent().process_mode = Node.PROCESS_MODE_DISABLED


## Ağaç kümeleri (servi ve çınar) bir halka üzerinde.
static func trees(parent: Node3D, center: Vector3, r0: float, r1: float, count: int, avoid: Array, height: Callable, seed := 7, en_alt := -INF) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var cyp: Array = []
	var pla: Array = []
	var tries := 0
	var atilan := 0
	while cyp.size() + pla.size() + atilan < count and tries < count * 6:
		tries += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf_range(r0 * r0, r1 * r1))
		var p := center + Vector3(sin(a) * r, 0, cos(a) * r)
		if _blocked(p, avoid):
			continue
		p.y = height.call(p.x, p.z) - 0.1
		if p.y < en_alt:
			continue      # suyun içi: serviler Haliç'in ortasında duruyordu (38o)
		var s := rng.randf_range(0.8, 1.4)
		var xf := _t(p, Vector3(0, rng.randf() * TAU, 0), Vector3(s, s * rng.randf_range(0.9, 1.3), s))
		var servi := rng.randf() < 0.6
		if cadir_degiyor(parent, p, 0.3, 0.0):
			atilan += 1      # gövdesi bir çadırın içinden çıkan ağaç dikilmez; sayılır ki öbürlerinin yeri değişmesin
		elif servi:
			cyp.append(xf)
		else:
			pla.append(xf)
	if not cyp.is_empty():
		scatter(parent, cypress_mesh(), cyp, [])
	if not pla.is_empty():
		scatter(parent, plane_tree_mesh(), pla, [])


## Uzak tepeler: ufku kapatan büyük, alçak, çok köşeli tepeler.
static func hills(parent: Node3D, center: Vector3, radius: float, count: int, color: Color, seed := 3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in count:
		var a := TAU * i / count + rng.randf_range(-0.1, 0.1)
		var r := radius + rng.randf_range(-20.0, 30.0)
		var size := rng.randf_range(40.0, 75.0)
		var p := center + Vector3(sin(a) * r, -size * 0.55, cos(a) * r)
		Props.ball(parent, size, p, color.darkened(rng.randf_range(0.0, 0.15)), Vector3(1.5, 0.5, 1.1), 10)


## Konstantinopolis silueti: kuleli kara surları, arkasında evler, kubbeler, serviler.
## along_x: surlar x ekseni boyunca uzanır (z = line); length metre.
static func city_walls(parent: Node3D, line_z: float, length: float, facing := 1.0, seed := 1204, with_aya := true, city := true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var stone := Color("b8a888")
	var tower := Color("a89878")
	# Dış sur (alçak), iç sur (yüksek), hendek
	Props.box(parent, Vector3(length, 0.3, 10), Vector3(0, 0.1, line_z - facing * 8.0), Color("5a6a4a"))
	Props.set_pattern(Props.box(parent, Vector3(length, 7.0, 3.0), Vector3(0, 3.5, line_z), Color.WHITE), stone, "ashlar_far")
	Props.set_pattern(Props.box(parent, Vector3(length, 13.0, 4.0), Vector3(0, 6.5, line_z + facing * 9.0), Color.WHITE), stone.darkened(0.05), "ashlar_far")
	var x := -length * 0.5
	# Mazgallar: iki surun tepesinde dişler (siluet "kumaş" değil, sur gibi okunsun)
	var merl: Array = []
	var mx := -length * 0.5
	while mx < length * 0.5:
		merl.append(_t(Vector3(mx, 7.45, line_z), Vector3.ZERO, Vector3(1.1, 0.9, 3.1)))
		merl.append(_t(Vector3(mx + 0.9, 13.45, line_z + facing * 9.0), Vector3.ZERO, Vector3(1.2, 0.9, 4.1)))
		mx += 2.2
	scatter(parent, _boxm(Vector3.ONE), merl, [], Props.mat(stone.darkened(0.08)))
	while x < length * 0.5:
		var h := rng.randf_range(16.0, 20.0)
		var tz := line_z + facing * 9.0
		Props.set_pattern(Props.box(parent, Vector3(7.0, h, 7.0), Vector3(x, h * 0.5, tz), Color.WHITE), tower, "ashlar_far")
		# Kule tepesi: taşan korkuluk ve dört köşede diş, bazılarında ahşap külah
		Props.box(parent, Vector3(7.8, 0.6, 7.8), Vector3(x, h + 0.3, tz), tower.darkened(0.12))
		for k in 4:
			Props.box(parent, Vector3(1.3, 1.1, 1.3), Vector3(x + (k % 2 - 0.5) * 6.2, h + 1.15, tz + (k / 2 - 0.5) * 6.2), tower.darkened(0.08))
		if rng.randf() < 0.35:
			Props.prism(parent, Vector3(6.6, 3.2, 6.6), Vector3(x, h + 2.2, tz), Color("7a4a32"))
		Props.box(parent, Vector3(0.2, 0.6, 7.1), Vector3(x, h * 0.4, tz), Color("8a4a36"))
		# Dipte yosun/kir: sur yere otursun
		Props.box(parent, Vector3(7.1, 1.4, 7.1), Vector3(x, 0.7, tz), tower.darkened(0.25))
		x += rng.randf_range(20.0, 26.0)
	# Surların ardında şehir: evler, kiliseler, kubbeler, serviler (CityPanorama kendi şehrini kurar: city = false)
	if not city:
		return
	var hx: Array = []
	var hc: Array = []
	for i in 160:
		var p := Vector3(rng.randf_range(-length * 0.5, length * 0.5), 0, line_z + facing * rng.randf_range(18.0, 90.0))
		var s := Vector3(rng.randf_range(5.0, 10.0), rng.randf_range(5.0, 12.0) + absf(p.z - line_z) * 0.08, rng.randf_range(5.0, 10.0))
		hx.append(Transform3D(Basis(Vector3.UP, rng.randf() * 0.4) * Basis.from_scale(s), p))
		hc.append([Color("e8d8c0"), Color("d8c0a0"), Color("c8a888"), Color("e0ccb0")][i % 4])
	scatter(parent, house_mesh(), hx, hc)
	var kd := Dressing.new(541)
	kd.chunk = 160.0
	for i in 5:
		var p := Vector3(-length * 0.35 + i * length * 0.18, 0, line_z + facing * rng.randf_range(35.0, 70.0))
		if i == 2:
			if with_aya:
				hagia_sophia(parent, p, 1.0)
			continue
		# Kilise: gövde, pencereli kasnak, kurşun kubbe
		var r := rng.randf_range(5.0, 8.0)
		UZAK.kilise(kd, p, r, 0.06 * i)
	kd.build(parent)
	var cyp: Array = []
	for i in 120:
		var p := Vector3(rng.randf_range(-length * 0.5, length * 0.5), 0, line_z + facing * rng.randf_range(16.0, 95.0))
		var sc := rng.randf_range(0.9, 1.5)
		cyp.append(_t(p, Vector3.ZERO, Vector3(sc, sc * 1.2, sc)))
	scatter(parent, cypress_mesh(), cyp, [])


## Ayasofya silueti (uzak manzara): kare gövde, payandalar, pencereli kasnak, büyük kurşun kubbe,
## doğu-batıda iki yarım kubbe ve onların eteğinde küçük yarım kubbeler. s: ölçek (1 = gerçek boyutun kabası).
## cross: kubbede haç (1453 fethine kadar). detail: yakından bakılacaksa (Nihat uçarak gelir) kasnak pencereleri,
## payanda kemerleri, batıda avlu (atrium) ve üstüne konulabilen çarpışmalı gövde/kubbe.
## Uzak siluette (detail kapalı) kurşun kubbeli gerçek model kurulur (UzakAnit); model yoksa eski kütle.
static func hagia_sophia(parent: Node3D, p: Vector3, s := 1.0, cross := true, detail := false, yaw := 0.0) -> void:
	if not detail and UZAK.ayasofya(parent, p, s, cross, yaw) != null:
		return
	var wall := Color("9a3e2a")  # Ayasofya'nın kızıl tuğlası (uzakta pusla açılır, koyu seçildi)
	var lead := Color("4a5a70")
	if detail:
		wall = Color("c89478")   # yakından: pembe-okr sıva (uzak siluetteki koyu tuğla pusu delmek içindi)
	if cross:
		Props.box(parent, Vector3(0.7, 5.0, 0.7) * s, p + Vector3(0, 53.5, 0) * s, Color("d9b24a"), Vector3.ZERO, 0.3)
		Props.box(parent, Vector3(3.2, 0.6, 0.6) * s, p + Vector3(0, 54.6, 0) * s, Color("d9b24a"), Vector3.ZERO, 0.3)
	if detail:
		_hagia_detail(parent, p, s, wall, lead)
	Props.box(parent, Vector3(70, 26, 76) * s, p + Vector3(0, 13, 0) * s, wall)
	for k in 4:
		Props.box(parent, Vector3(10, 34, 10) * s, p + Vector3((k % 2 - 0.5) * 60, 17, (k / 2 - 0.5) * 26) * s, wall.darkened(0.06))
	Props.cyl(parent, 17.0 * s, 7.0 * s, p + Vector3(0, 37, 0) * s, wall.lightened(0.05), Vector3.ZERO, 20)
	# Kasnaktaki pencere dizisi
	Props.cyl(parent, 17.1 * s, 2.2 * s, p + Vector3(0, 37.5, 0) * s, Color("3a3438"), Vector3.ZERO, 20)
	Props.ball(parent, 17.5 * s, p + Vector3(0, 40.5, 0) * s, lead, Vector3(1, 0.62, 1), 20)
	for side in [-1, 1]:
		Props.ball(parent, 16.0 * s, p + Vector3(0, 30, side * 17) * s, lead, Vector3(1, 0.55, 1), 16)
		for q in [-1, 1]:
			Props.ball(parent, 7.0 * s, p + Vector3(q * 11, 25, side * 30) * s, lead, Vector3(1, 0.55, 1), 12)


## Ayasofya silueti tek birleşik ağda (Dressing: 13 ayrı düğüm ve dış çizgileri ~26 çizimdi, şimdi 2). Biçim ve renk
## hagia_sophia ile aynı (uzak, ayrıntısız); tek haritanın şehri (HornWorld) bunu kullanır.
static func hagia_merged(parent: Node3D, p: Vector3, s := 1.0, cross := true) -> Node3D:
	var wall := Color("9a3e2a")
	var lead := Color("4a5a70")
	var d := Dressing.new(537)
	d.chunk = 4000.0
	if cross:
		d.box(Vector3(0.7, 5.0, 0.7) * s, p + Vector3(0, 53.5, 0) * s, Color("d9b24a"))
		d.box(Vector3(3.2, 0.6, 0.6) * s, p + Vector3(0, 54.6, 0) * s, Color("d9b24a"))
	d.box(Vector3(70, 26, 76) * s, p + Vector3(0, 13, 0) * s, wall)
	for k in 4:
		d.box(Vector3(10, 34, 10) * s, p + Vector3((k % 2 - 0.5) * 60, 17, (k / 2 - 0.5) * 26) * s, wall.darkened(0.06))
	d.cyl(17.0 * s, 7.0 * s, p + Vector3(0, 37, 0) * s, wall.lightened(0.05), Vector3.ZERO, 20)
	d.cyl(17.1 * s, 2.2 * s, p + Vector3(0, 37.5, 0) * s, Color("3a3438"), Vector3.ZERO, 20)
	d.ball(17.5 * s, p + Vector3(0, 40.5, 0) * s, lead, Vector3(1, 0.62, 1), 20)
	for side in [-1, 1]:
		d.ball(16.0 * s, p + Vector3(0, 30, side * 17) * s, lead, Vector3(1, 0.55, 1), 16)
		for q in [-1, 1]:
			d.ball(7.0 * s, p + Vector3(q * 11, 25, side * 30) * s, lead, Vector3(1, 0.55, 1), 12)
	return d.build(parent)

static func _hagia_detail(parent: Node3D, p: Vector3, s: float, wall: Color, lead: Color) -> void:
	# Kasnakta 40 pencere, aralarında payanda
	for k in 40:
		var a := TAU * k / 40.0
		var d := Vector3(cos(a), 0, sin(a))
		Props.box(parent, Vector3(0.25, 2.6, 1.4) * s, p + (d * 17.15 + Vector3(0, 37.6, 0)) * s, Color("2a2228"), Vector3(0, rad_to_deg(-a), 0))
		if k % 2 == 0:
			Props.box(parent, Vector3(1.6, 3.6, 0.8) * s, p + (d * 17.6 + Vector3(0, 36.2, 0)) * s, wall.darkened(0.05), Vector3(0, rad_to_deg(-a) + 90.0, 0))
	# Gövdede iki sıra kemerli pencere, köşe payandalarında kemer
	for side in [-1, 1]:
		for i in 9:
			var x := -28.0 + i * 7.0
			for row in [8.0, 18.0]:
				Props.box(parent, Vector3(2.4, 4.2, 0.3) * s, p + Vector3(x, row, side * 38.05) * s, Color("2a2228"))
				Props.ball(parent, 1.2 * s, p + Vector3(x, row + 2.1, side * 38.05) * s, Color("2a2228"), Vector3(1, 1, 0.25), 8)
		Props.box(parent, Vector3(71, 1.0, 1.2) * s, p + Vector3(0, 26.5, side * 38.2) * s, Color("d8c8a8"))
	# Batı avlusu (atrium): revaklı dörtgen, ortada şadırvan
	var at := p + Vector3(0, 0, -62) * s
	for side in [-1, 1]:
		Props.box(parent, Vector3(3, 8, 44) * s, at + Vector3(side * 26, 4, 0) * s, wall.lightened(0.08))
		for i in 8:
			Props.cyl(parent, 0.5 * s, 7.0 * s, at + Vector3(side * 23.5, 3.5, -19 + i * 5.4) * s, Color("e8e0d0"), Vector3.ZERO, 8)
	Props.box(parent, Vector3(55, 8, 3) * s, at + Vector3(0, 4, -22) * s, wall.lightened(0.08))
	var fl := Props.box(parent, Vector3(50, 0.3, 44) * s, at + Vector3(0, 0.15, 0) * s, Color("d8ccb4"))
	fl.material_override = Props.mat(Color("d8ccb4"), 0.0, false, "", false)
	Props.cyl(parent, 3.0 * s, 1.2 * s, at + Vector3(0, 0.6, 0) * s, Color("e8e0d0"), Vector3.ZERO, 12)
	hagia_body(parent, p, s)


## Çarpışma: gövde çatısı ve kubbe (Nihat üstüne konar); kubbe küresi kasnak kenarında görünen kubbeye yakın
static func hagia_body(parent: Node3D, p: Vector3, s := 1.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = p
	parent.add_child(body)
	for spec in [[Vector3(70, 26, 76), Vector3(0, 13, 0)], [Vector3(10, 34, 10), Vector3(-30, 17, -13)], [Vector3(10, 34, 10), Vector3(30, 17, -13)],
			[Vector3(10, 34, 10), Vector3(-30, 17, 13)], [Vector3(10, 34, 10), Vector3(30, 17, 13)],
			[Vector3(28, 8, 22), Vector3(0, 30, -18)], [Vector3(28, 8, 22), Vector3(0, 30, 18)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = spec[0] * s
		cs.shape = bs
		cs.position = spec[1] * s
		body.add_child(cs)
	var dcs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 21.15 * s
	dcs.shape = sph
	dcs.position = Vector3(0, 30.2, 0) * s
	body.add_child(dcs)
	var drum := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 17.2 * s
	cy.height = 14.0 * s
	drum.shape = cy
	drum.position = Vector3(0, 33, 0) * s
	body.add_child(drum)
	return body


## Yakın zemin ayrıntısı: çimen öbekleri, taşlar, kuru çalı (çarpışmasız; oynanışı engellemez).
## uygun(x, z) -> bool verilirse uymayan yere KAYA konmaz (ot kalır: içinden yürünür, zemin çıplak görünmesin); üretilip
## sonra elendiği için öbürlerinin yeri değişmez
static func ground_detail(parent: Node3D, area: Rect2, count: int, height: Callable, grass := Color("5a8a3a"), seed := 21, uygun := Callable()) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var tx: Array = []
	var tc: Array = []
	var rocks: Array = [[], [], []]
	for i in count:
		var p := Vector3(rng.randf_range(area.position.x, area.end.x), 0, rng.randf_range(area.position.y, area.end.y))
		p.y = height.call(p.x, p.z)
		if rng.randf() < 0.88:
			# Rüzgârda salınan çimen öbeği (Nature.tuft): koyu zeytin - saman arası tonlar
			var s := rng.randf_range(0.7, 1.5)
			tx.append(_t(p, Vector3(0, rng.randf() * TAU, 0), Vector3(s, s * rng.randf_range(0.8, 1.3), s)))
			# ZEMİN: oyuncak yeşili yok; Nisan sonu solgun bahar yeşili ↔ sarımsı kuru ot (grass yalnız tonu hafif kaydırır)
			var gz := Color("76844f").lerp(Color(grass.r, grass.g, grass.b).darkened(0.1), 0.2)
			tc.append(gz.lerp(Color("aa9e6a"), rng.randf() * 0.6))
		else:
			# Köşeli kaya, yarısı toprağa gömülü
			var s := rng.randf_range(0.25, 0.9)
			var v := rng.randi() % 3
			(rocks[v] as Array).append([_t(p + Vector3(0, -(0.1 + 0.16 * fposmod(p.x * 7.3, 1.0)) * s, 0), Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2)), Vector3(s * rng.randf_range(0.9, 1.5), s, s * rng.randf_range(0.9, 1.4))),
				Color("8e8878").lerp(Color("b4aa98"), rng.randf())])
	if uygun.is_valid():
		for v in 3:
			rocks[v] = (rocks[v] as Array).filter(func(q: Array) -> bool: return uygun.call((q[0] as Transform3D).origin.x, (q[0] as Transform3D).origin.z))
	# 32 m'lik karelere bölünür: Godot görünme uzaklığını düğümün ortasından ölçer; tek parçayken geniş alanların kenarında
	# ayağın dibinde bile çimen yoktu, ortadan 70 m uzaklaşınca da hepsi birden siliniyordu
	var kare := {}
	for i in tx.size():
		var o: Vector3 = (tx[i] as Transform3D).origin
		var h := Vector2i(floori(o.x / 32.0), floori(o.z / 32.0))
		if not kare.has(h):
			kare[h] = [[], []]
		kare[h][0].append(tx[i])
		kare[h][1].append(tc[i])
	for h: Vector2i in kare:
		var gi := scatter(parent, Nature.tuft(), kare[h][0], kare[h][1], Nature.grass_material())
		gi.visibility_range_end = 70.0
		gi.set_meta("soft", true)      # çimen: içinden yürünür
	for v in 3:
		var xs: Array = []
		var cs: Array = []
		for r in rocks[v]:
			xs.append(r[0])
			cs.append(r[1])
		if not xs.is_empty():
			var ri := scatter(parent, Nature.rock(v), xs, cs, Nature.rock_material(), 0.92, true)      # kaya katı
			ri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## G26b: `saman_yigini2` dokusu oyunun ışığında kirli beyaz (çakıl yığını gibi) okunuyordu: kuru ot sarısına çekilir
const SAMAN_TON := Color(1.0, 0.86, 0.6)


## Ordugâh eşyası: ot yığınları, sandıklar, el arabaları, çuval yığınları (çarpışmasız dekor).
## Ot, 15. yüzyılda balya değil yığındır: ortasında sırık, üstü sivri, dibi yayvan (kır yığını).
static func camp_clutter(parent: Node3D, spots: Array, seed := 5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var hay := merged([[_cyl(0.95, 0.7, 0.8, 10), _t(Vector3(0, 0.35, 0)), Color("b8a060")],
		[_cyl(0.8, 0.9, 0.08, 10), _t(Vector3(0, 1.15, 0)), Color("c4aa66")],
		[_cyl(0.03, 0.6, -1.0, 4), _t(Vector3(0, 1.8, 0)), Color("5a4028")],
		[_ball(0.3), _t(Vector3(0.9, 0.12, 0.3), Vector3.ZERO, Vector3(1.4, 0.35, 1.0)), Color("a89050")],
		[_ball(0.28), _t(Vector3(-0.6, 0.22, 0.85), Vector3.ZERO, Vector3(1.0, 0.8, 0.8)), Color("b8a888")],
		[_ball(0.26), _t(Vector3(-0.15, 0.2, 1.0), Vector3.ZERO, Vector3(1.0, 0.8, 0.8)), Color("a89878")]])
	var crate := merged([[_boxm(Vector3(0.8, 0.7, 0.8)), _t(Vector3(0, 0.35, 0)), Color("8a6440")],
		[_boxm(Vector3(0.82, 0.08, 0.82)), _t(Vector3(0, 0.55, 0)), Color("5a3a24")]])
	var cart := merged([[_boxm(Vector3(1.4, 0.4, 2.2)), _t(Vector3(0, 0.8, 0)), Color("7a5a38")],
		[_cyl(0.5, 0.1, -1.0, 10), _t(Vector3(0.75, 0.5, 0), Vector3(0, 0, PI / 2.0)), Color("4a3020")],
		[_cyl(0.5, 0.1, -1.0, 10), _t(Vector3(-0.75, 0.5, 0), Vector3(0, 0, PI / 2.0)), Color("4a3020")],
		[_boxm(Vector3(0.08, 0.08, 1.6)), _t(Vector3(0, 0.7, 1.8)), Color("5a4028")]])
	# Cephane sandığı: demir bantlı, kapaklı; yanında gülle yığını
	var chest := merged([[_boxm(Vector3(1.1, 0.6, 0.7)), _t(Vector3(0, 0.3, 0)), Color("6a4a2e")],
		[_boxm(Vector3(1.12, 0.07, 0.72)), _t(Vector3(0, 0.62, 0)), Color("4a3220")],
		[_boxm(Vector3(0.06, 0.62, 0.72)), _t(Vector3(-0.35, 0.31, 0)), Color("3a3634")],
		[_boxm(Vector3(0.06, 0.62, 0.72)), _t(Vector3(0.35, 0.31, 0)), Color("3a3634")],
		[_ball(0.16), _t(Vector3(0.95, 0.16, 0.2)), Color("3a3a3c")],
		[_ball(0.16), _t(Vector3(1.25, 0.16, 0.25)), Color("3a3a3c")],
		[_ball(0.16), _t(Vector3(1.1, 0.16, -0.05)), Color("3a3a3c")],
		[_ball(0.16), _t(Vector3(1.1, 0.42, 0.13)), Color("3a3a3c")]])
	# Yeniçeri kazanı: taş ocak, bakır kazan, altında odun ve kül
	var kazan := merged([[_cyl(0.75, 0.25, 0.7, 10), _t(Vector3(0, 0.12, 0)), Color("7a746a")],
		[_cyl(0.55, 0.05, -1.0, 10), _t(Vector3(0, 0.26, 0)), Color("2a2422")],
		[_cyl(0.5, 0.55, 0.62, 12), _t(Vector3(0, 0.6, 0)), Color("9a5a32")],
		[_cyl(0.64, 0.06, -1.0, 12), _t(Vector3(0, 0.9, 0)), Color("7a4426")],
		[_cyl(0.06, 1.1, -1.0, 5), _t(Vector3(0.9, 0.12, 0.2), Vector3(0, 0.3, PI / 2.0)), Color("4a3020")],
		[_cyl(0.06, 1.0, -1.0, 5), _t(Vector3(0.85, 0.12, -0.25), Vector3(0, -0.2, PI / 2.0)), Color("5a3a22")]])
	# [ağ, örnekler, daraltma, kabuk]: araba, sandık ve kazan kendi biçimiyle katı (kutu tekerleğin ve kasanın
	# kenarını dışarıda bırakıyordu, içlerine yüründü); ot yığınının yanındaki çuvallar alçak, kutu yeter
	var sets := [[hay, [], 0.8, false], [crate, [], 0.97, false], [cart, [], 0.97, true], [chest, [], 0.97, true], [kazan, [], 0.97, true]]
	var konan: Array = []      # ASCI 44: iki eşya üst üste düşmesin (ot yığınının üstüne oturmuş, altı yanan kazan)
	for p0 in spots:
		var p: Vector3 = p0
		var k := rng.randi() % 5
		for e: Vector3 in konan:
			var d := Vector2(p.x - e.x, p.z - e.z)
			if d.length() < 2.3:
				d = (d.normalized() if d.length() > 0.05 else Vector2(1, 0)) * 2.3
				p = Vector3(e.x + d.x, p.y, e.z + d.y)
		konan.append(p)
		(sets[k][1] as Array).append(_t(p, Vector3(0, rng.randf() * TAU, 0)))
	# G26b (G26 denetimi "ordugâh: kutu araba, sarı koni ot yığını, kutu sandık"): G-modeller gerçek ölçüde (`saman_yigini2`,
	# `sandik`, `kagni2` ×0,85, `kazan`); ilkel ağın çarpışması ve yürüyüş kaydı yerinde, görünüşü kapanır (eski ağ yedek)
	var gm := [["saman_yigini2", GModel.gercek_hedef("saman_yigini2", {"carpan": 1.15, "ton": SAMAN_TON}), Vector3.ZERO, "bitki"],
		["sandik", {"uyum": "ayak", "ayak": Vector2(0.8, 0.8), "boy": 0.75, "doygunluk": 0.3, "ton": Color(0.85, 0.75, 0.62)}, Vector3.ZERO, "ahsap"],
		["kagni2", GModel.gercek_hedef("kagni2", {"carpan": 0.85}), Vector3(0, 0, 0.75), "ahsap"],
		["sandik", {"uyum": "ayak", "ayak": Vector2(1.1, 0.7), "boy": 0.65, "doygunluk": 0.3, "ton": Color(0.85, 0.75, 0.62)}, Vector3.ZERO, "ahsap"],
		["kazan", {"uyum": "ayak", "ayak": Vector2(1.4, 1.4), "boy": 1.0}, Vector3.ZERO, "metal"]]
	for i in sets.size():
		var st: Array = sets[i]
		if (st[1] as Array).is_empty():
			continue
		var g: Array = gm[i]
		var gx: Array = []
		var MU = load("res://scripts/level/mutfak.gd")
		for xf: Transform3D in st[1]:
			# Yakındaki kazanlar sacayaklı bakır kazan ve gerçek alev: "kazan" modelinin sarı katlanmış kâğıt gibi alevi yakından sırıtıyordu
			if i == 4 and Vector2(xf.origin.x, xf.origin.z).length() < 34.0 and MU.kazan(parent, xf.origin, 1.0, rad_to_deg(xf.basis.get_euler().y), {"ayak": 0.34}) != null:
				continue
			gx.append(xf * Transform3D(Basis.IDENTITY, g[2]))
		var gh: Dictionary = (g[1] as Dictionary).duplicate()
		gh["kat"] = g[3]
		var var_gm := gx.is_empty() or not GModel.coklu(parent, String(g[0]), gh, gx, false).is_empty()
		# ot yığını alçak (0,55 m) ve dar: çarpışma kutusu ona göre daralır
		var mi := scatter(parent, st[0], st[1], [], null, 0.6 if var_gm and i == 0 else st[2], st[3])
		if var_gm:
			mi.multimesh.visible_instance_count = 0


## Gündüz dumanlarını geceye uygun koyu tona çevirir (CampDay.make_night).
static func darken_smoke(tree: SceneTree) -> void:
	for n in tree.get_nodes_in_group("scenery_smoke"):
		var p := n as CPUParticles3D
		var m := (p.mesh as PrimitiveMesh).material as StandardMaterial3D
		m.albedo_color = Color(0.16, 0.17, 0.22, 0.35)
