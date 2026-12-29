class_name Flame
extends RefCounted
## Alev ve ışık halesi (assets/shaders/flame.gdshader): koni/küre yerine kameraya dönen, yumuşak kenarlı, titreyen alev
## ve sıcak hale. Meşale, kamp ateşi, kandil ve fener, ordugâhın uzak ateşleri bununla çizilir.
##   Flame.add(parent, pos, w, h)          tek alev (dibi pos'ta) + halesi
##   Flame.glow(parent, pos, size)         yalnız hale (uzak kandil, pencere ışığı)
##   Flame.scatter_flames(parent, xforms)  çoklu ağ alev (dönüşüm: dip noktası, ölçek x=en, y=boy)
##   Flame.scatter_glows(parent, xforms)   çoklu ağ hale (ölçek = çap)

const SHADER := preload("res://scripts/level/alev.gdshader")
const Gok := preload("res://scripts/level/gok.gd")
const AtesSesi := preload("res://scripts/ses/ates_sesi.gd")
const OkToplu := preload("res://scripts/level/ok_toplu.gd")

static var _mats := {}
static var _flame_mesh: QuadMesh
static var _glow_mesh: QuadMesh


## kind: "flame" / "glow"; sonuna "_vc" eklenirse parçacığın rengi (renk eğrisi) alevi boyar ve sönümler
static func mat(kind := "flame", energy := 1.6, core := Color("fff0a8"), edge := Color("ff6a14")) -> ShaderMaterial:
	var key := "%s|%.2f|%s|%s" % [kind, energy, core.to_html(), edge.to_html()]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("mode", 0 if kind.begins_with("flame") else 1)
	m.set_shader_parameter("use_color", kind.ends_with("_vc"))
	m.set_shader_parameter("energy", energy)
	m.set_shader_parameter("core_color", core)
	m.set_shader_parameter("edge_color", edge)
	m.set_shader_parameter("flicker", 0.28 if kind.begins_with("flame") else 0.18)
	m.set_shader_parameter("day", _day)
	_mats[key] = m
	return m


static var _day := 0.0
const GECE_ALEV := "gece_alev"      # bu kümedeki düğümler yalnız gece görünür (update_day)

## Gün ışığı (0 gece, 1 gündüz): sahnenin gökyüzünün tepe renginden. Duran haleler gündüz söner: gün ışığında ateşin
## halesi görünmez, parlak gökte saydam turuncu bir leke olurdu. GameState her 0,3 sn çağırır (şafak geçişini izler).
static func update_day(vp: Viewport) -> void:
	var env: Environment = null
	var cam := vp.get_camera_3d()
	if cam and cam.environment:
		env = cam.environment
	elif vp.world_3d:
		env = vp.world_3d.environment if vp.world_3d.environment else vp.world_3d.fallback_environment
	Gok.guncelle(vp, env)
	var d := 0.0
	if env and env.background_mode == Environment.BG_SKY and env.sky:
		var sm := env.sky.sky_material as ProceduralSkyMaterial
		# Gece lacivert (≈0,18), akşam (≈0,35), şafak ve gündüz mavi (≈0,47–0,5)
		# Açık dünyanın gölgelendirici göğü kendi gündüz payını yazar (gun_akisi: gun_payi)
		d = smoothstep(0.3, 0.46, sm.sky_top_color.get_luminance() * sm.sky_energy_multiplier) if sm else float(env.get_meta("gun_payi", 1.0))
	# Sokak kandilleri, kule ateşleri (GECE_ALEV kümesi) gündüz sönük: şafakta söner, akşam yanar
	for n in vp.get_tree().get_nodes_in_group(GECE_ALEV):
		if (n as Node3D).visible != (d < 0.5):
			(n as Node3D).visible = d < 0.5
	if absf(d - _day) < 0.02:
		return
	_day = d
	for m: ShaderMaterial in _mats.values():
		m.set_shader_parameter("day", d)


## Dibi orijinde, 1 × 1 (ölçekle boyutlanır)
static func flame_mesh() -> QuadMesh:
	if _flame_mesh == null:
		_flame_mesh = QuadMesh.new()
		_flame_mesh.size = Vector2(1, 1)
		_flame_mesh.center_offset = Vector3(0, 0.5, 0)
	return _flame_mesh


static func glow_mesh() -> QuadMesh:
	if _glow_mesh == null:
		_glow_mesh = QuadMesh.new()
		_glow_mesh.size = Vector2(1, 1)
	return _glow_mesh


static func _inst(parent: Node3D, mesh: Mesh, m: Material, pos: Vector3, scale: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.scale = scale
	# Kamera yönüne dönen dörtgen: sınır kutusu dönüşü kapsasın (yandan bakınca kırpılmasın)
	mi.extra_cull_margin = maxf(scale.x, scale.y)
	parent.add_child(mi)
	return mi


## Tek alev: dibi pos'ta, en w, boy h; içinde daha küçük sıcak çekirdek alev ve çevresinde hale
static func add(parent: Node3D, pos: Vector3, w := 0.5, h := 0.9, glow_size := -1.0) -> Node3D:
	var f := Node3D.new()
	f.position = pos
	parent.add_child(f)
	var gs := glow_size if glow_size > 0.0 else maxf(w, h) * 2.6
	var parca: Array = [[mat("flame", 1.5), Vector3.ZERO, Vector3(w, h, w)],
		[mat("flame", 1.2, Color("fffbe0"), Color("ffb040")), Vector3(0, 0.01, 0), Vector3(w * 0.55, h * 0.6, w * 0.55)],
		[mat("glow", 0.55, Color("ffd890"), Color("ff7a20")), Vector3(0, h * 0.4, 0), Vector3.ONE * gs]]
	# Hücumda uçuşan yüzlerce yanan ok: gövdeleri ve alevleri birlikte çizilir (ok_toplu.gd)
	if not (parent is MeshInstance3D and OkToplu.yak(parent, pos, parca.map(func(p: Array) -> Array: return [p[0], Transform3D(Basis.from_scale(p[2]), p[1])]))):
		for i in 3:
			_inst(f, flame_mesh() if i < 2 else glow_mesh(), parca[i][0], parca[i][1], parca[i][2])
	f.set_meta("flame", true)
	AtesSesi.kaydet(f, [[Vector3(0, h * 0.3, 0), h]])
	return f


## Mum ya da kandil alevi: dibi fitilin ucunda (parlak küçük toplar alev sanılıyordu). boy: alevin metresi
static func mum(parent: Node3D, dip: Vector3, boy := 0.07) -> Node3D:
	var f := Node3D.new()
	f.position = dip
	parent.add_child(f)
	_inst(f, flame_mesh(), mat("flame", 1.6), Vector3.ZERO, Vector3(boy * 0.46, boy, boy * 0.46))
	_inst(f, flame_mesh(), mat("flame", 1.3, Color("fffbe0"), Color("ffb040")), Vector3(0, boy * 0.05, 0), Vector3(boy * 0.24, boy * 0.58, boy * 0.24))
	_inst(f, glow_mesh(), mat("glow", 0.5, Color("ffd890"), Color("ff7a20")), Vector3(0, boy * 0.45, 0), Vector3.ONE * boy * 4.5)
	f.set_meta("flame", true)
	return f


## Eski "alev konisi"nin yerine (Props.cyl ile aynı ölçüler: yarıçap, boy, gövdenin ortası): o boyda alev ve halesi
static func blaze(parent: Node3D, radius: float, height: float, center: Vector3) -> Node3D:
	return add(parent, center - Vector3(0, height * 0.5, 0), radius * 2.2, height * 1.3, maxf(radius * 2.0, height) * 1.6)


## Tek alev dili (halesiz): ateşin yanlarındaki küçük diller
static func tongue(parent: Node3D, pos: Vector3, w: float, h: float, energy := 1.4) -> MeshInstance3D:
	return _inst(parent, flame_mesh(), mat("flame", energy), pos, Vector3(w, h, w))


static func glow(parent: Node3D, pos: Vector3, size := 0.8, energy := 0.9, core := Color("ffe0a0"), edge := Color("ff8a28")) -> MeshInstance3D:
	return _inst(parent, glow_mesh(), mat("glow", energy, core, edge), pos, Vector3.ONE * size)


## Akşamın pembe göğü yarı gündüz sayılır, haleler solar: ufuktaki büyük ateşin halesi hep yansın diye kendi malzemesini alır
static func sonmez(m: GeometryInstance3D) -> GeometryInstance3D:
	var k := m.material_override.duplicate() as ShaderMaterial
	k.set_shader_parameter("day", 0.0)
	m.material_override = k
	return m


static func _scatter(parent: Node3D, mesh: Mesh, m: Material, xforms: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	var ab := AABB()
	for i in xforms.size():
		var x: Transform3D = xforms[i]
		mm.set_instance_transform(i, x)
		var s := x.basis.get_scale()
		var r := maxf(s.x, s.y)
		var b := AABB(x.origin - Vector3(r, r, r), Vector3(r, r, r) * 2.0)
		ab = b if i == 0 else ab.merge(b)
	mm.custom_aabb = ab
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("xforms", xforms)
	parent.add_child(mi)
	return mi


static func scatter_flames(parent: Node3D, xforms: Array, energy := 1.5) -> MultiMeshInstance3D:
	var mi := _scatter(parent, flame_mesh(), mat("flame", energy), xforms)
	AtesSesi.kaydet(mi, xforms.map(func(x: Transform3D) -> Array: return [x.origin, x.basis.y.length()]))
	return mi


static func scatter_glows(parent: Node3D, xforms: Array, energy := 0.9, core := Color("ffe0a0"), edge := Color("ff8a28")) -> MultiMeshInstance3D:
	return _scatter(parent, glow_mesh(), mat("glow", energy, core, edge), xforms)


## Dressing.glow ile kurulan ateşler (ışıyan turuncu kutular: ordugâhın ve surların uzak ateşleri, nöbet ateşleri) alev
## ve haleye çevrilir. Kutular Dressing'in ışıyan yüzeylerinde 36 köşelik bloklar hâlinde durur; rengi ateş olanlar
## (FIRE_COLS) ağdan çıkarılır, yerlerine aynı düğümün altında tek çoklu ağ alev kurulur (gece/gündüz görünürlüğü
## düğümünkü; hale ayrı bir çizim olurdu, uzak ateşte alevin kendi parıltısı yeter). Pencere ışıkları (ffc870) kutu kalır. Döndürür: çevrilen ateş sayısı.
const FIRE_COLS := ["ffa030", "ffa040", "ffb040", "ffb050"]
const FIRE_CORE := "ffd070"         # ordugâh ateşinin çekirdek kutusu: alevin kendi çekirdeği var, atılır


static func from_glow_boxes(root: Node) -> int:
	var gm := Dressing._glow_material()
	var n := 0
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.material_override != gm or mi.mesh == null or mi.mesh.get_surface_count() != 1:
			continue
		var arr := mi.mesh.surface_get_arrays(0)
		# yük altında yarım yüklenmiş kaynakta yüzey dizisi boş gelebilir (QA: tam136, tam139)
		if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		if v.size() % 36 != 0 or col.size() != v.size():
			continue
		var keep_v := PackedVector3Array()
		var keep_n := PackedVector3Array()
		var keep_c := PackedColorArray()
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var flames: Array = []
		for b in range(0, v.size(), 36):
			var hx := col[b].to_html(false)
			if not (hx in FIRE_COLS or hx == FIRE_CORE):
				keep_v.append_array(v.slice(b, b + 36))
				keep_n.append_array(nrm.slice(b, b + 36))
				keep_c.append_array(col.slice(b, b + 36))
				continue
			if hx == FIRE_CORE:
				continue
			var lo := v[b]
			var hi := v[b]
			for k in range(b, b + 36):
				lo = Vector3(minf(lo.x, v[k].x), minf(lo.y, v[k].y), minf(lo.z, v[k].z))
				hi = Vector3(maxf(hi.x, v[k].x), maxf(hi.y, v[k].y), maxf(hi.z, v[k].z))
			var sz := hi - lo
			var w := maxf(sz.x, sz.z) * 1.35
			var h := sz.y * 1.7
			var base := Vector3((lo.x + hi.x) * 0.5, lo.y - sz.y * 0.1, (lo.z + hi.z) * 0.5)
			flames.append(Transform3D(Basis().scaled(Vector3(w, h, w)), base))
			flames.append(Transform3D(Basis().scaled(Vector3(w * 0.6, h * 0.65, w * 0.6)), base + Vector3(w * 0.22, 0.0, w * 0.12)))
		if flames.is_empty():
			continue
		n += flames.size() / 2
		var holder := mi.get_parent() as Node3D
		if keep_v.is_empty():
			mi.queue_free()
		else:
			var na := []
			na.resize(Mesh.ARRAY_MAX)
			na[Mesh.ARRAY_VERTEX] = keep_v
			na[Mesh.ARRAY_NORMAL] = keep_n
			na[Mesh.ARRAY_COLOR] = keep_c
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
			mi.mesh = am
		var fl: Array = holder.get_meta("flame_xf", [])
		fl.append_array(flames)
		holder.set_meta("flame_xf", fl)
	# Her Dressing kökü için tek alev çoklu ağı (eski parça başına bir çizimin yerine)
	for c in root.find_children("*", "Node3D", true, false):
		if not c.has_meta("flame_xf"):
			continue
		var f := scatter_flames(c as Node3D, c.get_meta("flame_xf"), 1.6)
		f.name = "GlowFlames"
		f.set_meta("soft", true)
		c.remove_meta("flame_xf")
	return n


## Parçacık ağı: malzemesi yüzeyde (CPUParticles3D mesh'in malzemesini kullanır)
static func particle_mesh(kind := "flame", energy := 1.6) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	if kind == "flame":
		q.center_offset = Vector3(0, 0.5, 0)
	q.material = mat(kind + "_vc", energy)
	return q
