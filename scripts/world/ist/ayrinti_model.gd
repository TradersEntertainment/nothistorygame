extends RefCounted
## Şehir eşyasının (Ayrinti) gerçek modelli hâli. class_name YOK: preload ile kullanılır.
## Öğeler kutu ve silindirdendi (düz sarı "balya", mavi top kazan, levha çamaşır, kırmızı disk tekerlek). Aynı yerde, aynı
## ölçüde ve AYNI çarpışmayla hazır dokulu modeller, damarlı direkler ve pahlı kalaslar durur. Yalnız yakın katman (lod 0);
## orta ve uzak katman ilkel gövdeden pişer. Şablon tür başına bir kez kurulur, sonra kopyalanır (ağlar paylaşılır).
## AYRINTI0=1: eskisi

const L := preload("res://scripts/world/ist/ayrinti_lib.gd")
const M := preload("res://scripts/level/mutfak.gd")
const CAMASIR := preload("res://scripts/level/camasir.gd")
const MOLOZ := preload("res://scripts/level/moloz.gd")
const TAS_OGE := preload("res://scripts/world/ist/ayrinti_tas.gd")

const SERI := {"doygunluk": 0.34, "ton": Color(0.82, 0.75, 0.66)}      # çok boyalı "seri" modelleri çevreye uyar
const AGAC := Color("7d5f40")
const AGAC_K := Color("5e452e")
const TAHTA := Color("8f6f4a")

static var _sablon := {}
static var _kapali := OS.has_environment("AYRINTI0")

## Türün kaç ayrı şablonu var (yere göre seçilir; olmayan: 1)
const CESIT := {"tezgah": 5, "tente": 4, "boya_kazani": 3, "camasir_ipi": 3, "saksi": 3, "sepet": 2, "cuval": 2, "testi": 2,
	"kalkan_askisi": 2, "cit": 3}


static func acik() -> bool:
	return not _kapali and M.acik()


## root: ilkel gövdesi kurulmuş öğe. Model varsa ilkel görüntüyü siler (çarpışma kalır), modeli koyar.
static func giydir(id: String, root: Node3D) -> bool:
	if not acik():
		return false
	var n := int(CESIT.get(id, 1))
	var c := 0
	if n > 1:
		var h := root.get_parent() as Node3D
		var p := h.position if h else Vector3.ZERO
		c = posmod(hash(Vector2i(roundi(p.x * 10.0), roundi(p.z * 10.0))), n)
	var s := ornek(id, c)
	if s == null:
		return false
	for ch in root.get_children():
		if ch is StaticBody3D:
			for g in ch.get_children():
				if g is GeometryInstance3D:
					ch.remove_child(g)
					g.free()
		else:
			root.remove_child(ch)
			ch.free()
	root.add_child(s)
	return true


const AgIs := preload("res://scripts/level/ag_is.gd")

## Türün kopyası (yoksa null)
static func ornek(id: String, c := 0) -> Node3D:
	var key := "%s|%d" % [id, c]
	if not _sablon.has(key):
		var h := Node3D.new()
		h.name = "Model_" + id
		h.set_meta("gmodel", "ayrinti_" + id)
		h.set_meta("no_bake", true)
		var oldu := _kur(id, h, c)
		AgIs.bitir()      # kalıp çoğaltılıyor: ağları yerine konmuş olmalı (arkada örülen ağ kopyaya geçmez)
		if not oldu or h.get_child_count() == 0:
			h.free()
			h = null
		_sablon[key] = h
	var s: Node3D = _sablon[key]
	return s.duplicate() as Node3D if s != null else null


# ---------------------------------------------------------------- yardımcılar

static func _ad(ad: String) -> String:
	if ad.begins_with("esya"):
		return ad
	return GModel.yol(ad).trim_prefix("res://assets/models/g/").trim_suffix(".glb")


## Modeli kutuya oturt (taban pos'ta). Modelin yatay uzun ekseni kutunun uzun eksenine çevrilir (o.don: false kapatır)
static func _e(h: Node3D, ad: String, boy: Vector3, pos := Vector3.ZERO, yaw := 0.0, o := {}) -> Node3D:
	var a := _ad(ad)
	if a == "" or not EsyaModel.var_mi(a):
		return null
	var op := o.duplicate()
	if op.get("don", true) and not op.has("ana") and not op.has("egim"):
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for q in EsyaModel._koseler(a):
			lo = lo.min(q)
			hi = hi.max(q)
		var sz := hi - lo
		if (sz.x > sz.z * 1.08) != (boy.x > boy.z) and absf(boy.x - boy.z) > 0.05 and absf(sz.x - sz.z) > 0.08 * maxf(sz.x, sz.z):
			boy = Vector3(boy.z, boy.y, boy.x)
			yaw += 90.0
	op.erase("don")
	return M.esya(h, a, pos, boy, yaw, op)


## Orantısı bozulmadan: yalnız k ekseni ölçüye oturur
static func _o(h: Node3D, ad: String, k: Vector3, olcu: float, pos := Vector3.ZERO, yaw := 0.0, o := {}) -> Node3D:
	var op := o.duplicate()
	op["k"] = k
	op["don"] = false
	return _e(h, ad, Vector3.ONE * olcu, pos, yaw, op)


static func _alt(h: Node3D, pos: Vector3, yaw := 0.0, k := Vector3.ONE) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = yaw
	n.scale = k
	h.add_child(n)
	return n


static func _k(l: Array, boy: Vector3, pos: Vector3, renk := TAHTA, egim: Variant = Vector3.ZERO) -> void:
	var t := posmod(hash(Vector3i(pos * 100.0)), 13) / 13.0
	l.append([M.kalas_xf(boy, pos, egim), renk.darkened(t * 0.16).lightened((1.0 - t) * 0.05)])


static func _ip(d: Array, a: Vector3, b: Vector3, r := 0.009) -> void:
	d.append([a, b, r, 0.0, Color("b39a68")])


## Sarkık ip: a'dan b'ye 6 parça
static func _ip_sark(d: Array, a: Vector3, b: Vector3, sark: float, r := 0.007) -> void:
	var o := a
	for i in 6:
		var t := (i + 1) / 6.0
		var q := a.lerp(b, t) - Vector3(0, sark * 4.0 * t * (1.0 - t), 0)
		_ip(d, o, q, r)
		o = q


## Kesik koni sepet (gabyon) ve içindeki toprak
static func _gabyon(h: Node3D, l: Array) -> void:
	var xs: Array = []
	for g: Array in l:      # [yer, yarıçap, boy]
		xs.append(Transform3D(Basis.from_scale(Vector3(g[1], g[2], g[1])), g[0]))
	M.sepetler(h, xs)
	for i in l.size():
		MOLOZ.dolgu(h, l[i][0] + Vector3(0, float(l[i][2]) * 0.93, 0), float(l[i][1]) * 0.94, float(l[i][1]) * 0.3, Color("5f4a33"), 8, 3 + i)


## Örme çit: çakılmış kazıklar, aralarına bir önden bir arkadan geçirilmiş dallar. en: x boyunca, merkezde; tek ağ
static func cit_ag(en: float, boy: float, tohum := 1) -> Mesh:
	var key := "%.1f|%.1f|%d" % [en, boy, tohum]
	if _cit.has(key):
		return _cit[key]
	var rn := RandomNumberGenerator.new()
	rn.seed = 900 + tohum
	var d: Array = []
	var n := maxi(2, roundi(en / 0.52))
	for i in n + 1:
		var x := -en * 0.5 + en * i / n
		var b := boy * rn.randf_range(0.94, 1.12)
		d.append([Vector3(x, -0.12, 0), Vector3(x + rn.randf_range(-0.03, 0.03), b, rn.randf_range(-0.03, 0.03)), rn.randf_range(0.026, 0.036), 0.07,
			Color("6d543a").darkened(rn.randf() * 0.2)])
	var sira := maxi(4, roundi(boy / 0.105))
	for j in sira:
		var y := 0.1 + (boy * 0.9 - 0.1) * j / (sira - 1)
		var o := Vector3(-en * 0.5 - rn.randf_range(0.02, 0.09), y + rn.randf_range(-0.02, 0.02), 0.03 if j % 2 else -0.03)
		var c := Color("7c6345").lerp(Color("574330"), rn.randf()).lerp(Color("8f8470"), rn.randf() * 0.35)
		var r := rn.randf_range(0.011, 0.018)
		for i in n:
			var s := 1.0 if (i + j) % 2 == 0 else -1.0
			var q := Vector3(-en * 0.5 + en * (i + 0.5) / n, y + rn.randf_range(-0.02, 0.02), s * 0.045)
			d.append([o, q, r, 0.0, c])
			o = q
		d.append([o, Vector3(en * 0.5 + rn.randf_range(0.02, 0.09), y, 0.0), r, 0.0, c])
	var t := Node3D.new()
	var mi := M.direkler(t, d, Color("6d543a"), tohum)
	AgIs.bitir()
	_cit[key] = mi.mesh
	t.free()
	return _cit[key]

static var _cit := {}


static func cit(h: Node3D, en: float, boy: float, tohum := 1) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Cit"
	mi.mesh = cit_ag(en, boy, tohum)
	mi.material_override = M.damar_mat()
	mi.material_override.set_meta("bake_uv", true)      # World1453.bake damar dokusunu korur
	h.add_child(mi)
	return mi


## Çizim toplama: kok altındaki model kopyaları (gmodel metalı düğümler) az sayıda çizime iner. Köşe renkli ortak malzemeli
## ağlar (direk, mal, çit) malzeme başına tek ağda, dokulu modeller ağ başına bir MultiMesh'te, kalaslar tek MultiMesh'te.
## Kaynak düğümler silinir. golge: gölge atsın mı
static func topla(kok: Node3D, hedef: Node3D, golge: bool) -> void:
	var ag := {}        # malzeme → SurfaceTool
	var mm := {}        # anahtar → [mesh, malzemeler, dönüşümler, renkler, gölge]
	var ortak := [M.damar_mat(), M.Boya.erzak_mat()]
	var giden: Array = []
	for g in kok.find_children("*", "Node3D", true, false):
		if not g.has_meta("gmodel") or not String(g.get_meta("gmodel")).begins_with("ayrinti_"):
			continue
		giden.append(g)
		var taban := _yerel(g as Node3D, kok)
		for c in g.find_children("*", "GeometryInstance3D", true, false):
			var gi := c as GeometryInstance3D
			if not gi.visible:
				continue
			var t := taban * _yerel(gi, g)
			var gl := golge and gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if gi is MeshInstance3D and (gi as MeshInstance3D).mesh:
				var mi := gi as MeshInstance3D
				if mi.material_override in ortak and mi.mesh is ArrayMesh:
					var st: SurfaceTool = ag.get(mi.material_override)
					if st == null:
						st = SurfaceTool.new()
						st.begin(Mesh.PRIMITIVE_TRIANGLES)
						ag[mi.material_override] = st
					for si in mi.mesh.get_surface_count():
						st.append_from(mi.mesh, si, t)
					continue
				var ms: Array = []
				var key := "%d|%d" % [mi.mesh.get_instance_id(), int(gl)]
				for si in mi.mesh.get_surface_count():
					var m := mi.get_active_material(si)
					ms.append(m)
					key += "|%d" % (m.get_instance_id() if m else 0)
				if not mm.has(key):
					mm[key] = [mi.mesh, ms, [], [], gl]
				mm[key][2].append(t)
			elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh:
				var q := (gi as MultiMeshInstance3D).multimesh
				if q.mesh == null:
					continue
				var m := gi.material_override if gi.material_override else q.mesh.surface_get_material(0)
				var key := "%d|%d|%d|%d" % [q.mesh.get_instance_id(), m.get_instance_id() if m else 0, int(gl), int(q.use_colors)]
				if not mm.has(key):
					mm[key] = [q.mesh, [m], [], [], gl]
				var xs: Array = gi.get_meta("xforms") if gi.has_meta("xforms") else []
				for i in q.instance_count:
					mm[key][2].append(t * (xs[i] as Transform3D if i < xs.size() else q.get_instance_transform(i)))
					if q.use_colors:
						mm[key][3].append(q.get_instance_color(i))
	for g: Node in giden:
		if is_instance_valid(g):
			g.free()
	for m: Material in ag:
		var mi := MeshInstance3D.new()
		mi.mesh = (ag[m] as SurfaceTool).commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("no_walk", true)
		hedef.add_child(mi)
	for key: String in mm:
		var e: Array = mm[key]
		var xs: Array = e[2]
		var gi: GeometryInstance3D
		if xs.size() == 1 and (e[3] as Array).is_empty():
			var mi := MeshInstance3D.new()
			mi.mesh = e[0]
			mi.transform = xs[0]
			gi = mi
		else:
			var q := MultiMesh.new()
			q.transform_format = MultiMesh.TRANSFORM_3D
			q.use_colors = not (e[3] as Array).is_empty()
			q.mesh = e[0]
			q.instance_count = xs.size()
			for i in xs.size():
				q.set_instance_transform(i, xs[i])
				if q.use_colors:
					q.set_instance_color(i, e[3][i])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = q
			gi = mmi
		if (e[1] as Array).size() == 1:
			gi.material_override = e[1][0]
		elif gi is MeshInstance3D:
			(gi as MeshInstance3D).mesh = _malzemeli(e[0], e[1])
		else:
			(gi as MultiMeshInstance3D).multimesh.mesh = _malzemeli(e[0], e[1])
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e[4] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.set_meta("no_walk", true)
		gi.set_meta("birlik_yok", true)
		hedef.add_child(gi)


static var _mm_ag := {}

## Çok yüzeyli ağın malzemeleri yüzeyine yazılmış kopyası (MultiMesh yüzey başına geçersiz kılma bilmez)
static func _malzemeli(m: Mesh, mats: Array) -> Mesh:
	var key := str(m.get_instance_id())
	for x: Material in mats:
		key += "|%d" % (x.get_instance_id() if x else 0)
	if not _mm_ag.has(key):
		var k := m.duplicate() as Mesh
		if k is ArrayMesh:
			for si in mats.size():
				(k as ArrayMesh).surface_set_material(si, mats[si])
		_mm_ag[key] = k
	return _mm_ag[key]


static func _yerel(n: Node3D, top: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var q: Node = n
	while q != null and q != top:
		if q is Node3D:
			t = (q as Node3D).transform * t
		q = q.get_parent()
	return t


static func _masa(h: Node3D, boy: Vector3) -> void:
	var l: Array = []
	var n := maxi(3, roundi(boy.z / 0.2))
	for i in n:
		_k(l, Vector3(boy.x, 0.045, boy.z / n * 0.97), Vector3(0, boy.y - 0.022, -boy.z * 0.5 + (i + 0.5) * boy.z / n), TAHTA, Vector3(0, 0, (i % 3 - 1) * 0.25))
	var d: Array = []
	for sx: float in [-1.0, 1.0]:
		var x := sx * (boy.x * 0.5 - 0.22)
		for sz: float in [-1.0, 1.0]:
			d.append([Vector3(x + sx * 0.05, -0.02, sz * (boy.z * 0.5 - 0.04)), Vector3(x, boy.y - 0.05, sz * (boy.z * 0.5 - 0.14)), 0.034])
		d.append([Vector3(x, boy.y - 0.07, -boy.z * 0.48), Vector3(x, boy.y - 0.07, boy.z * 0.48), 0.03])
		d.append([Vector3(x, 0.24, -boy.z * 0.42), Vector3(x, 0.24, boy.z * 0.42), 0.024])
	d.append([Vector3(-boy.x * 0.5 + 0.2, 0.24, 0), Vector3(boy.x * 0.5 - 0.2, 0.24, 0), 0.026])
	M.kalaslar(h, l)
	M.direkler(h, d, AGAC, 21)


static func _cuval(h: Node3D, boy: Vector3, pos: Vector3, yaw := 0.0, renk := Color(0.95, 0.88, 0.74)) -> void:
	_e(h, "esya_barut_torbasi", boy, pos, yaw, {"doygunluk": 0.45, "ton": renk, "don": false})


static func _sandik(h: Node3D, boy: Vector3, pos := Vector3.ZERO, yaw := 0.0) -> void:
	_e(h, "sandik", boy, pos, yaw, {"doygunluk": 0.3, "ton": Color(0.8, 0.7, 0.58)})


static func _merdiven(h: Node3D, bot: Vector3, top: Vector3, en: float, basamak: int, r: float) -> void:
	var d: Array = []
	for sx: float in [-1.0, 1.0]:
		d.append([bot + Vector3(sx * en * 0.5, -0.04, 0), top + Vector3(sx * en * 0.46, 0.12, 0), r])
	for i in basamak:
		var p := bot.lerp(top, (i + 0.5) / basamak)
		d.append([p + Vector3(-en * 0.5 - 0.05, 0, 0.0), p + Vector3(en * 0.5 + 0.05, 0.0, 0.0), r * 0.62])
	M.direkler(h, d, AGAC, 31)


# ---------------------------------------------------------------- öğeler

static func _kur(id: String, h: Node3D, c: int) -> bool:
	match id:
		"tezgah", "kase_tezgahi":
			var kucuk := id == "kase_tezgahi"
			_masa(h, Vector3(1.4, 0.8, 0.6) if kucuk else Vector3(2.0, 0.86, 0.8))
			var b := M.Boya.new()
			var u := _alt(h, Vector3(0, 0.8 if kucuk else 0.86, 0), 0.0, Vector3.ONE * (0.64 if kucuk else 0.9))
			var tur: String = "kap" if kucuk else ["meyve", "sebze", "ekmek", "kap", "balik"][c]
			M.mal(b, u, Vector3.ZERO, tur, 1.0, 60 + c)
			b.kur(u, "Mal")
		"tente":
			M.golgelik(h, Vector3.ZERO, Vector2(2.8, 2.2), [Color("8a3426"), Color("a87a34"), Color("4a5c74"), Color("6a7050")][c], -1.0, 70 + c)
		"amfora":
			_e(h, "esya/el/esya_testi", Vector3(0.42, 0.95, 0.42))
		"pithos":
			_e(h, "esya_toprak_comlek", Vector3(0.92, 1.25, 0.92))
		"fici":
			_e(h, "esya_fici", Vector3(0.62, 0.85, 0.62))
		"sepet":
			_e(h, "esya_sepet", Vector3(0.55, 0.42, 0.55), Vector3.ZERO, 40.0 * c)
			var b := M.Boya.new()
			for i in 9:
				var a := i * 2.4
				var r := 0.05 * sqrt(float(i))
				var p := Vector3(cos(a) * r, 0.17 - r * 0.2, sin(a) * r)
				if c == 0:
					M.sogan(b, p, a, 1.1, Vector3(0.6 * sin(a), 0, -0.6 * cos(a)))
				else:
					M.elma(b, p, a, 1.05, 0)
			b.kur(h, "SepetIci")
		"cuval":
			_cuval(h, Vector3(0.52, 0.7, 0.44), Vector3.ZERO, 60.0 * c, [Color(0.95, 0.88, 0.74), Color(0.8, 0.7, 0.55)][c])
		"kayik":
			_e(h, "kayik", Vector3(1.6, 0.95, 4.2), Vector3(0, 0.02, 0), 0.0, SERI)
			_e(h, "esya_kayik_kuregi", Vector3(0.12, 0.08, 2.4), Vector3(0.95, 0.02, 0.2), 6.0)
		"kurek":
			_o(h, "esya_kayik_kuregi", Vector3(0, 1, 0), 2.0, Vector3.ZERO, 0.0, {"ana": "y"})
		"camasir_ipi":
			var d: Array = []
			for sx: float in [-1.7, 1.7]:
				d.append([Vector3(sx, -0.1, 0), Vector3(sx * 1.01, 2.15, 0), 0.045])
				_ip(d, Vector3(sx, 1.98, 0), Vector3(sx * 1.0 + signf(sx) * 0.55, 0.0, 0.0))
			_ip_sark(d, Vector3(-1.7, 2.0, 0), Vector3(1.7, 2.0, 0), 0.09)
			M.direkler(h, d, AGAC, 41 + c)
			var l: Array = [[[-1.15, 0.72, 0.8, "d9cfb8", 0], [-0.35, 0.5, 0.75, "6d7f93", 1], [0.4, 0.6, 0.85, "b5a68a", 2], [1.1, 0.6, 0.72, "8f4a3a", 0]],
				[[-1.0, 0.95, 0.95, "d6ccb4", 3], [0.05, 0.6, 0.78, "8a7a58", 0], [0.95, 0.55, 0.82, "c4b392", 2]],
				[[-1.2, 0.5, 0.62, "b98f4a", 1], [-0.5, 0.68, 0.8, "cfc5ac", 0], [0.45, 0.95, 0.9, "a5b0a8", 3], [1.25, 0.42, 0.55, "e0d8c4", 1]]][c]
			for o: Array in l:
				var x: float = o[0]
				var t := (x + 1.7) / 3.4
				CAMASIR.asili(h, Vector3(x, 2.0 - 0.36 * t * (1.0 - t), 0), o[1], o[2], Color(o[3]), o[4])
		"kumes":
			_e(h, "kulube", Vector3(1.4, 1.25, 1.0), Vector3.ZERO, 0.0, SERI)
		"guvercinlik":
			M.direkler(h, [[Vector3(0, -0.1, 0), Vector3(0, 1.95, 0), 0.09], [Vector3(-0.4, 1.55, 0), Vector3(-0.05, 1.2, 0), 0.03], [Vector3(0.4, 1.9, 0), Vector3(0.04, 1.35, 0), 0.03], [Vector3(-0.4, 1.9, 0), Vector3(-0.04, 1.35, 0), 0.03]], AGAC_K, 5)
			_e(h, "kulube", Vector3(1.0, 1.0, 1.0), Vector3(0, 1.86, 0), 0.0, SERI)
		"ari_kovani":
			_e(h, "tas_grubu_gri", Vector3(0.7, 0.16, 0.6), Vector3(0, -0.03, 0))
			var xs := [Transform3D(Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(0.25, 0.6, 0.25)), Vector3(0, 0.7, 0))]
			M.sepetler(h, xs)
		"yalak":
			M.yalak(h, Transform3D.IDENTITY, true, Vector3(1.6, 0.58, 0.55))
		"kuyu":
			_e(h, "kuyu", Vector3(1.4, 2.1, 1.25), Vector3.ZERO, 0.0, SERI)
			_e(h, "esya/el/esya_kova", Vector3(0.3, 0.36, 0.3), Vector3(0.8, 0, 0.5), 30.0)
		"su_dolabi":
			var d: Array = []
			for sx: float in [-0.9, 0.9]:
				d.append([Vector3(sx, -0.1, -0.38), Vector3(sx, 1.5, 0), 0.06])
				d.append([Vector3(sx, -0.1, 0.38), Vector3(sx, 1.5, 0), 0.06])
				d.append([Vector3(sx, 0.4, -0.3), Vector3(sx, 0.4, 0.3), 0.035])
			d.append([Vector3(-1.02, 1.42, 0), Vector3(1.02, 1.42, 0), 0.055])
			for sx: float in [-0.2, 0.2]:
				for i in 12:      # iki çember, sekiz kol
					var a := i * TAU / 12.0
					var b := (i + 1) * TAU / 12.0
					d.append([Vector3(sx, 1.42 + sin(a) * 0.95, cos(a) * 0.95), Vector3(sx, 1.42 + sin(b) * 0.95, cos(b) * 0.95), 0.028])
				for i in 4:
					var a := i * PI / 4.0
					var u := Vector3(0, sin(a), cos(a)) * 0.95
					d.append([Vector3(sx, 1.42, 0) - u, Vector3(sx, 1.42, 0) + u, 0.026])
			M.direkler(h, d, AGAC, 51)
			for i in 8:
				var a := (i + 0.5) * TAU / 8.0
				_e(h, "esya_toprak_comlek", Vector3(0.2, 0.22, 0.2), Vector3(0, 1.31 + sin(a) * 0.97, cos(a) * 0.97), 0.0)
			M.yalak(h, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), true, Vector3(1.6, 0.36, 0.6))
		"el_arabasi":
			_e(h, "el_arabasi", Vector3(1.7, 0.85, 0.75), Vector3.ZERO, 0.0, {"doygunluk": 0.5, "ton": Color(0.9, 0.84, 0.76)})
		"kagni":
			_o(h, "kagni2", Vector3(1, 0, 0), 3.4, Vector3(0.5, 0, 0))
		"esek_semeri":
			_cuval(h, Vector3(0.5, 0.72, 0.5), Vector3(-0.29, 0, 0), 20.0)
			_cuval(h, Vector3(0.5, 0.68, 0.5), Vector3(0.29, 0, 0.03), 110.0, Color(0.82, 0.72, 0.56))
			_e(h, "esya/el/esya_halat_kangali", Vector3(0.36, 0.36, 0.1), Vector3(0.0, 0.62, 0.05), 0.0, {"egim": Vector3(-78, 0, 0)})
		"odun_yigini":
			M.odun_istifi(h, Vector3(2.0, 1.12, 0.92), 3)
		"tas_yigini":
			_e(h, "sur_gedik_molozu", Vector3(1.8, 0.9, 1.5), Vector3(0, -0.03, 0))
		"iskele":
			var l: Array = []
			for i in 20:
				_k(l, Vector3(0.285, 0.07, 1.62 + 0.05 * (i % 3)), Vector3(-2.85 + i * 0.3, 0.8, 0), Color("85735a"))
			M.kalaslar(h, l)
			var d: Array = []
			for i in 5:
				for sz: float in [-0.7, 0.7]:
					var x := -2.7 + i * 1.35
					d.append([Vector3(x, -0.9, sz), Vector3(x, 1.2 if i in [0, 4] and sz > 0 else 0.76, sz), 0.09])
			for sz: float in [-0.62, 0.62]:
				d.append([Vector3(-3.0, 0.7, sz), Vector3(3.0, 0.7, sz), 0.06])
			M.direkler(h, d, Color("5a4a38"), 8)
			_cuval(h, Vector3(0.6, 0.4, 0.42), Vector3(-1.0, 0.83, -0.3), 10.0)
			_e(h, "esya/el/esya_halat_kangali", Vector3(0.46, 0.46, 0.12), Vector3(1.9, 0.84, 0.35), 0.0, {"egim": Vector3(-90, 0, 0)})
		"merdiven":
			_merdiven(h, Vector3(0, 0, 0.5), Vector3(0, 3.0, -0.4), 0.5, 10, 0.034)
		"kusatma_merdiveni":
			_merdiven(h, Vector3(0, 0, 1.4), Vector3(0, 5.0, -0.5), 0.8, 14, 0.05)
		"sandik_yigini":
			_sandik(h, Vector3(0.92, 0.5, 0.92), Vector3(0, 0, 0.5))
			_sandik(h, Vector3(0.94, 0.5, 0.94), Vector3(0, 0, -0.5), 90.0)
			_sandik(h, Vector3(0.9, 0.5, 0.9), Vector3(0, 0.5, -0.5), 4.0)
		"firin":
			_e(h, "firin", Vector3(2.0, 2.0, 1.7), Vector3.ZERO, 0.0, {"doygunluk": 0.45, "ton": Color(0.86, 0.78, 0.7), "don": false})
		"tandir":
			_e(h, "ordugah_seyyar_firin", Vector3(1.05, 0.9, 1.05), Vector3.ZERO, 0.0, {"doygunluk": 0.6})
		"sarap_fici":
			_e(h, "esya_fici", Vector3(0.84, 1.15, 0.84), Vector3(0.575, 0.62, 0), 0.0, {"egim": Vector3(0, 0, 90)})
			var d: Array = []
			for sx: float in [-0.36, 0.36]:
				d.append([Vector3(sx, 0.02, -0.42), Vector3(sx, 0.42, 0.34), 0.045])
				d.append([Vector3(sx, 0.02, 0.42), Vector3(sx, 0.42, -0.34), 0.045])
			d.append([Vector3(-0.5, 0.21, 0), Vector3(0.5, 0.21, 0), 0.04])
			M.direkler(h, d, AGAC_K, 61)
		"uzum_teknesi":
			M.yalak(h, Transform3D.IDENTITY, false, Vector3(1.8, 0.66, 1.3))
		"ikona_nisi":
			_e(h, "ikona_nisi", Vector3(0.85, 2.0, 0.6), Vector3.ZERO, 0.0, {"doygunluk": 0.5, "ton": Color(0.88, 0.82, 0.74), "don": false})
		"kandil":
			var d: Array = [[Vector3(-0.3, -0.1, 0), Vector3(-0.3, 2.4, 0), 0.04], [Vector3(-0.36, 2.3, 0), Vector3(0.12, 2.32, 0), 0.024], [Vector3(-0.3, 1.95, 0), Vector3(-0.05, 2.3, 0), 0.02]]
			_ip(d, Vector3(0, 2.31, 0), Vector3(0, 1.86, 0), 0.006)
			M.direkler(h, d, AGAC_K, 71)
			_o(h, "esya_fener", Vector3(0, 1, 0), 0.42, Vector3(0, 1.45, 0))
		"direk_fener":
			var d: Array = [[Vector3(0, -0.1, 0), Vector3(0, 2.7, 0), 0.055], [Vector3(-0.1, 2.52, 0), Vector3(0.72, 2.56, 0), 0.028], [Vector3(0.0, 2.1, 0), Vector3(0.42, 2.53, 0), 0.022]]
			_ip(d, Vector3(0.6, 2.55, 0), Vector3(0.6, 2.4, 0), 0.007)
			M.direkler(h, d, AGAC_K, 72)
			_o(h, "esya_fener", Vector3(0, 1, 0), 0.46, Vector3(0.6, 1.95, 0))
		"mum_sehpasi":
			_o(h, "arsiv_samdan", Vector3(0, 1, 0), 1.2)
		"cit":
			cit(h, 3.0, 1.15, c + 1)
		"bahce_kapisi":
			var d: Array = []
			for sx: float in [-0.75, 0.75]:
				d.append([Vector3(sx, -0.12, 0), Vector3(sx, 1.85, 0), 0.06])
			d.append([Vector3(-0.85, 1.78, 0), Vector3(0.85, 1.8, 0), 0.05])
			M.direkler(h, d, AGAC_K, 81)
			var l: Array = []
			for i in 6:
				_k(l, Vector3(0.21, 1.25 + 0.05 * (i % 2), 0.035), Vector3(-0.56 + i * 0.224, 0.75, 0.0))
			for y: float in [0.4, 1.1]:
				_k(l, Vector3(1.36, 0.1, 0.035), Vector3(0, y, 0.035), Color("6a4f34"))
			_k(l, Vector3(1.42, 0.09, 0.03), Vector3(0, 0.75, 0.037), Color("6a4f34"), Vector3(0, 0, 28))
			M.kalaslar(h, l)
		"asma_cardagi":
			_e(h, "edirne_asma_cardagi", Vector3(3.0, 2.6, 3.0), Vector3.ZERO, 0.0, {"doygunluk": 0.8})
		"saksi":
			_e(h, "esya_toprak_comlek", Vector3(0.4, 0.34, 0.4))
			if c < 2:      # çiçeklerin altı boş kalmasın: çömleğin ağzını dolduran yaprak
				_e(h, "ortu_kekik_calisi", Vector3(0.44, 0.3, 0.44), Vector3(0, 0.25, 0), 80.0, {"doygunluk": 0.75})
			_e(h, ["ortu_yabani_gul", "ortu_papatya_kumesi", "ortu_kekik_calisi"][c], Vector3(0.5, 0.45, 0.5), Vector3(0, 0.27, 0), 30.0, {"doygunluk": 0.75})
		"cop":
			_e(h, "ortu_dal_yigini", Vector3(1.1, 0.28, 0.8), Vector3(0, -0.02, 0), 20.0, {"doygunluk": 0.6})
			_e(h, "esya_sepet", Vector3(0.4, 0.3, 0.4), Vector3(0.3, 0.14, 0.1), 0.0, {"egim": Vector3(0, 40, 75)})
			_e(h, "esya_toprak_comlek", Vector3(0.28, 0.24, 0.28), Vector3(-0.25, 0.1, 0.25), 0.0, {"egim": Vector3(70, 30, 0)})
		"mancinik":
			_e(h, "mancinik", Vector3(3.0, 3.6, 6.4), Vector3.ZERO, 0.0, {"doygunluk": 0.7})
		"gulle_yigini":
			_e(h, "gulle_yigini2", Vector3(1.25, 0.8, 1.25))
		"ok_sandigi":
			_e(h, "esya_ok_sandigi", Vector3(1.0, 0.6, 0.5))
		"kalkan_askisi":
			var d: Array = []
			for sx: float in [-0.78, 0.78]:
				d.append([Vector3(sx, -0.1, -0.05), Vector3(sx, 1.85, -0.05), 0.05])
				d.append([Vector3(sx, -0.02, -0.5), Vector3(sx, 1.25, -0.07), 0.034])
			for y: float in [1.66, 0.55]:
				d.append([Vector3(-0.92, y, -0.03), Vector3(0.92, y, -0.03), 0.036])
			M.direkler(h, d, AGAC, 91)
			for i in 3:
				var ad := "silah_bizans_kalkan" if (i + c) % 3 != 1 else "silah_kalkan"
				var p := Vector3(-0.52 + i * 0.52, 0.66, 0.06)
				var b: Vector3 = Vector3(0.44, 0.9, 0.12) if ad == "silah_bizans_kalkan" else Vector3(0.52, 0.52, 0.12)
				if ad == "silah_kalkan":
					p.y = 0.95
				_kalkan(h, ad, b, p)
		"mizraklik":
			var d: Array = []
			for sx: float in [-0.48, 0.48]:
				d.append([Vector3(sx, -0.06, -0.26), Vector3(sx, 1.25, -0.2), 0.045])
				d.append([Vector3(sx, -0.02, 0.26), Vector3(sx, 0.9, -0.16), 0.034])
			for q: Array in [[1.12, -0.15], [0.35, 0.0]]:
				d.append([Vector3(-0.56, q[0], q[1]), Vector3(0.56, q[0], q[1]), 0.032])
			for i in 5:
				var x := -0.38 + i * 0.19
				d.append([Vector3(x, 0.0, 0.14), Vector3(x + 0.03, 2.05, -0.2 - (i % 2) * 0.03), 0.016, 0.0, Color("9a7a50")])
				d.append([Vector3(x + 0.03, 2.03, -0.197 - (i % 2) * 0.03), Vector3(x + 0.033, 2.1, -0.21 - (i % 2) * 0.03), 0.026, 0.24, Color("7d8088")])
			M.direkler(h, d, AGAC, 92)
		"nobetci_kulubesi":
			_kulube_acik(h, 1.9, 2.1, 1.9)
		"sundurma":
			_sundurma(h)
		"barikat":
			_e(h, "sur_stockade", Vector3(3.4, 1.7, 1.1), Vector3.ZERO, 0.0, {"doygunluk": 0.6})
		"fici_toprak":
			_gabyon(h, [[Vector3(-1.1, 0, 0.1), 0.42, 1.0], [Vector3(-0.35, 0, -0.05), 0.42, 1.05], [Vector3(0.42, 0, 0.06), 0.42, 0.98], [Vector3(1.15, 0, -0.04), 0.42, 1.04]])
			for i in 4:
				_e(h, "esya/el/esya_kum_torbasi", Vector3(0.72, 0.3, 0.42), Vector3(-1.05 + i * 0.7, 1.05, 0.02), 90.0 + i * 7.0, {"don": false})
		"top":
			_e(h, "sahi_top", Vector3(1.4, 1.3, 3.6), Vector3.ZERO, 0.0, {"doygunluk": 0.6})
		"kazan_yag":
			return M.kazan(h, Vector3.ZERO, 0.92, 20.0, {"ayak": 0.36, "icerik": Color("5e3a14"), "doygunluk": 0.3, "ton": Color(0.46, 0.43, 0.41)}) != null
		"kazan":
			return M.kazan(h, Vector3.ZERO, 0.84, 20.0, {"ayak": 0.34}) != null
		"boya_kazani":
			return M.kazan(h, Vector3.ZERO, 0.95, 20.0, {"ayak": 0.24, "ates": false, "icerik": Color(["2c4468", "7a2a24", "8a6a24"][c])}) != null
		"okcu_siperi":
			M.manto(h, 1.4, 1.6, true, 3)
		"hendek_kazigi":
			var d: Array = []
			var rn := RandomNumberGenerator.new()
			rn.seed = 4
			for i in 11:
				var x := -1.4 + i * 0.28
				var z := -0.35 + (i % 3) * 0.35
				d.append([Vector3(x, -0.15, z), Vector3(x + rn.randf_range(-0.1, 0.1), rn.randf_range(0.8, 1.05), z + 0.55), 0.045, 0.16])
			M.direkler(h, d, AGAC, 93)
		"gabyon":
			_gabyon(h, [[Vector3.ZERO, 0.32, 0.88]])
		"yer_yatagi":
			load("res://scripts/level/yatak.gd").kur(h, Vector3.ZERO, 0.0, Vector2(0.85, 1.9))
		"kamp_atesi":
			M.sur_ocagi(h, 0.5)
		"mangal":
			_e(h, "otag_ici_mangal", Vector3(0.62, 0.62, 0.62))
		"mesale_diregi":
			M.direkler(h, [[Vector3(0, -0.12, 0), Vector3(0, 1.95, 0), 0.04], [Vector3(0, 1.9, 0), Vector3(0, 2.18, 0), 0.062, 0.0, Color("3a2c20")]], AGAC_K, 94)
			_e(h, "ortu_tas_obegi_1", Vector3(0.5, 0.16, 0.5), Vector3(0, -0.02, 0))
			var x: Array = []
			for i in 5:
				var a := i * 2.4
				x.append(Transform3D(Basis.from_scale(Vector3(0.12, 0.3 - i * 0.035, 0.12)), Vector3(cos(a) * 0.025 * i * 0.6, 2.14, sin(a) * 0.025 * i * 0.6)))
			Flame.scatter_flames(h, x, 1.3)
		"saman_balyasi":      # 1453'te balya makinesi yok: iple bağlı ot demetleri
			for i in 3:
				_e(h, "esya/el/esya_cali_demeti", Vector3(0.34, 1.0, 0.32), Vector3(0.5, 0.17 if i < 2 else 0.42, [-0.16, 0.17, 0.0][i]), 0.0,
					{"egim": Vector3(0, [2, -4, 5][i], 90), "doygunluk": 0.75, "ton": Color(1.35, 1.1, 0.62)})
		"saman_yigini":
			_e(h, "saman_yigini2", Vector3(2.7, 2.1, 2.7), Vector3(0, -0.05, 0), 0.0, {"ton": Color(0.88, 0.76, 0.5)})
		"ot_demeti":
			_e(h, "esya/el/esya_cali_demeti", Vector3(0.42, 0.75, 0.42), Vector3.ZERO, 0.0, {"doygunluk": 0.75, "ton": Color(1.3, 1.12, 0.62)})
		"yun_balyasi":
			_cuval(h, Vector3(0.95, 0.8, 0.75), Vector3.ZERO, 10.0, Color(1.05, 1.0, 0.9))
		"demir_ocagi":
			_e(h, "edirne_korukler", Vector3(1.8, 1.4, 1.4), Vector3.ZERO, 0.0, {"doygunluk": 0.5})
		"ors":
			_e(h, "edirne_ors_tezgahi", Vector3(0.75, 0.85, 0.7), Vector3.ZERO, 0.0, {"doygunluk": 0.55})
		"soguma_teknesi":
			M.yalak(h, Transform3D.IDENTITY, false, Vector3(1.0, 0.62, 0.6))
		"dokuma_tezgahi":
			var d: Array = []
			for sx: float in [-0.7, 0.7]:
				d.append([Vector3(sx, -0.02, -0.5), Vector3(sx, 1.92, -0.5), 0.05])
				d.append([Vector3(sx, -0.02, 0.5), Vector3(sx, 1.05, 0.5), 0.05])
				d.append([Vector3(sx, 0.9, -0.55), Vector3(sx, 0.9, 0.55), 0.04])
				d.append([Vector3(sx, 0.18, -0.5), Vector3(sx, 0.18, 0.5), 0.034])
			d.append([Vector3(-0.8, 1.85, -0.5), Vector3(0.8, 1.85, -0.5), 0.055])
			d.append([Vector3(-0.8, 1.0, 0.5), Vector3(0.8, 1.0, 0.5), 0.055])
			d.append([Vector3(-0.74, 1.3, -0.12), Vector3(0.74, 1.3, -0.12), 0.03])
			for i in 26:
				_ip(d, Vector3(-0.62 + i * 0.05, 1.84, -0.47), Vector3(-0.62 + i * 0.05, 1.05, 0.46), 0.0035)
			M.direkler(h, d, AGAC, 95)
			CAMASIR.asili(h, Vector3(0, 1.05, 0.55), 1.24, 0.6, Color("8a3a2c"), 3)
		"boya_askisi":
			var d: Array = []
			for sx: float in [-1.5, 1.5]:
				d.append([Vector3(sx, -0.1, 0), Vector3(sx, 2.45, 0), 0.055])
				d.append([Vector3(sx, -0.02, 0.5), Vector3(sx, 1.4, 0), 0.034])
			d.append([Vector3(-1.72, 2.32, 0), Vector3(1.72, 2.32, 0), 0.04])
			M.direkler(h, d, AGAC, 96)
			var r := ["5a3558", "3a5474", "8f3a2a", "b0803a", "5c6a42"]
			for i in 5:
				CAMASIR.asili(h, Vector3(-1.2 + i * 0.6, 2.35, 0), 0.54, 1.35 + (i % 2) * 0.35, Color(r[i]), 3 if i % 2 else 1)
		"kumas_topu":
			var r := [Color(0.95, 0.55, 0.45), Color(0.5, 0.62, 0.82), Color(0.95, 0.82, 0.5), Color(0.62, 0.7, 0.5), Color(0.9, 0.86, 0.76)]
			_k_serili(h, Vector3(1.05, 0.1, 0.62))
			for i in 6:
				_e(h, "esya/el/esya_hasir_rulo", Vector3(0.17, 0.92, 0.17), Vector3(0.46, 0.185 + 0.16 * float(i / 3), -0.19 + (i % 3) * 0.19 + (0.04 if i > 2 else 0.0)), 0.0,
					{"egim": Vector3(0, 0, 90), "doygunluk": 0.25, "ton": r[i % 5]})
		"deri_gerdirme":
			var d: Array = []
			for sx: float in [-0.65, 0.65]:
				d.append([Vector3(sx, -0.08, 0), Vector3(sx, 1.85, 0), 0.045])
			for y: float in [0.3, 1.72]:
				d.append([Vector3(-0.78, y, 0), Vector3(0.78, y, 0), 0.036])
			for i in 5:
				_ip(d, Vector3(-0.42 + i * 0.21, 1.72, 0), Vector3(-0.38 + i * 0.19, 1.5, 0), 0.005)
				_ip(d, Vector3(-0.42 + i * 0.21, 0.3, 0), Vector3(-0.3 + i * 0.15, 0.62, 0), 0.005)
			M.direkler(h, d, AGAC, 97)
			CAMASIR.asili(h, Vector3(0, 1.52, 0), 0.92, 0.98, Color("a5845c"), 3)
		"balik_kasasi", "balik_sepeti_yuk":
			var b := M.Boya.new()
			if id == "balik_kasasi":
				var l: Array = []
				for s: float in [-1.0, 1.0]:
					_k(l, Vector3(0.7, 0.26, 0.03), Vector3(0, 0.15, s * 0.235))
					_k(l, Vector3(0.03, 0.26, 0.46), Vector3(s * 0.335, 0.15, 0))
				for i in 3:
					_k(l, Vector3(0.66, 0.025, 0.15), Vector3(0, 0.12, -0.155 + i * 0.155))
				M.kalaslar(h, l)
				for i in 10:
					M.balik(b, Vector3(-0.24 + (i % 5) * 0.12, 0.15 + 0.035 * float(i / 5), 0.0), (0.12 if i % 2 else PI - 0.15), 1.05)
			else:
				for s: float in [-0.24, 0.24]:
					_e(h, "esya_sepet", Vector3(0.46, 0.5, 0.46), Vector3(s, 0, 0), s * 200.0)
					for i in 6:
						M.balik(b, Vector3(s - 0.09 + (i % 3) * 0.09, 0.27 + 0.03 * float(i / 3), 0.0), 0.2 * (i - 2), 0.8)
			b.kur(h, "Balik")
		"halat_rulo":
			for i in 3:
				_e(h, "esya/el/esya_halat_kangali", Vector3(0.78 - i * 0.04, 0.82 - i * 0.04, 0.16), Vector3(0, 0.1 + i * 0.12, 0.4), 0.0, {"egim": Vector3(-90, i * 50, 0)})
		"palamar_babasi":
			_e(h, "esya/el/esya_kutuk", Vector3(0.3, 0.66, 0.3), Vector3(0, -0.06, 0))
			_e(h, "esya/el/esya_halat_kangali", Vector3(0.5, 0.5, 0.12), Vector3(0, 0.3, 0.25), 0.0, {"egim": Vector3(-90, 0, 0)})
		"yelken_bezi":
			for i in 3:
				_e(h, "esya/el/esya_hasir_rulo", Vector3(0.36, 1.3, 0.34), Vector3(0.65, [0.18, 0.18, 0.46][i], [-0.2, 0.2, 0.0][i]), 0.0, {"egim": Vector3(0, [2, -3, 1][i], 90), "doygunluk": 0.3, "ton": Color(1.05, 1.02, 0.92)})
		"masa":
			_masa(h, Vector3(1.6, 0.8, 0.8))
			_e(h, "esya/el/esya_testi", Vector3(0.17, 0.3, 0.17), Vector3(0.4, 0.8, 0.1))
			_e(h, "esya/el/esya_corba_kasesi", Vector3(0.2, 0.09, 0.2), Vector3(-0.2, 0.8, 0.12))
		"tabure", "kutuk":
			_e(h, "edirne_kutuk_tabure", Vector3(0.42, 0.45, 0.42) if id == "tabure" else Vector3(0.5, 0.45, 0.5))
		"bank":
			var l: Array = []
			for i in 2:
				_k(l, Vector3(1.6, 0.05, 0.215), Vector3(0, 0.455, -0.11 + i * 0.225))
			for i in 2:
				_k(l, Vector3(1.6, 0.15, 0.035), Vector3(0, 0.68 + i * 0.17, -0.21 - i * 0.015), TAHTA, Vector3(-5, 0, 0))
			M.kalaslar(h, l)
			var d: Array = []
			for sx: float in [-0.65, 0.65]:
				d.append([Vector3(sx, -0.03, 0.19), Vector3(sx, 0.43, 0.17), 0.04])
				d.append([Vector3(sx, -0.03, -0.2), Vector3(sx, 0.95, -0.25), 0.04])
				d.append([Vector3(sx, 0.4, -0.24), Vector3(sx, 0.4, 0.22), 0.03])
			M.direkler(h, d, AGAC, 98)
		"sandik":
			_sandik(h, Vector3(0.9, 0.55, 0.58))
		"kutuk_kutugu":
			_e(h, "edirne_kutuk_tabure", Vector3(0.66, 0.5, 0.66))
			_e(h, "esya_balta", Vector3(0.09, 0.72, 0.24), Vector3(0.08, 0.42, 0.05), 0.0, {"ana": "y", "egim": Vector3(196, 25, 14)})
			_e(h, "ortu_dal_yigini", Vector3(0.7, 0.16, 0.5), Vector3(0.45, -0.01, 0.35), 40.0, {"doygunluk": 0.6})
		"kazma_kurek":
			_o(h, "esya_kazma", Vector3(0, 1, 0), 1.45, Vector3(-0.22, 0, 0.14), 0.0, {"ana": "y", "egim": Vector3(-7, 0, -3)})
			preload("res://scripts/level/tahta_kurek.gd").kur(h, Vector3(0.24, 0, 0.14), 0.0, Vector3(-7, 0, 4), 1.5)
		"tugla_yigini":
			_tugla(h, Vector3(0.3, 0.05, 0.3), 4, 14, 3, [Color("a0644a"), Color("8c5440"), Color("b07a5a")])      # Bizans tuğlası: kare, ince
		"kiremit_yigini":
			_tugla(h, Vector3(0.34, 0.035, 0.2), 4, 16, 3, [Color("a45a3c"), Color("8e4a34"), Color("b26c4a")])
		"harc_teknesi":
			M.yalak(h, Transform3D.IDENTITY, false, Vector3(1.2, 0.42, 0.8))
			MOLOZ.dolgu(h, Vector3(0, 0.3, 0), 0.3, 0.1, Color("b9b2a2"), 6, 4)
		"yapi_iskelesi":
			_iskele(h)
		"cikrik_vinc":
			_o(h, "edirne_vinc", Vector3(0, 1, 0), 3.4, Vector3.ZERO, 0.0, {"doygunluk": 0.6})
			_e(h, "esya_tas", Vector3(0.7, 0.5, 0.6), Vector3(0.0, 0.0, 1.0), 20.0)
		"testi":
			_e(h, "esya/el/esya_testi", Vector3(0.3, 0.52, 0.3), Vector3(-0.28, 0, 0), 30.0 + 90.0 * c)
			_e(h, "esya_toprak_comlek", Vector3(0.36, 0.34, 0.36), Vector3(0.12, 0, 0.08), 70.0)
			if c == 0:
				_e(h, "esya/el/esya_testi", Vector3(0.2, 0.34, 0.2), Vector3(0.42, 0, -0.1), 160.0)
			else:
				_e(h, "esya_toprak_comlek", Vector3(0.24, 0.24, 0.24), Vector3(0.44, 0, -0.06), 10.0)
		"tas_havuz":
			_e(h, "edirne_fiskiye", Vector3(2.4, 1.5, 2.4))
		"cesme":
			_e(h, "cesme", Vector3(1.7, 2.2, 0.95), Vector3.ZERO, 0.0, {"doygunluk": 0.4, "don": false})
		"can_cercevesi":
			var d: Array = []
			for sx: float in [-0.8, 0.8]:
				d.append([Vector3(sx, -0.1, 0), Vector3(sx, 2.65, 0), 0.085])
				d.append([Vector3(sx, -0.02, 0.5), Vector3(sx, 1.9, 0.03), 0.05])
				d.append([Vector3(sx, -0.02, -0.5), Vector3(sx, 1.9, -0.03), 0.05])
				d.append([Vector3(sx, 1.95, 0), Vector3(sx * 0.4, 2.55, 0), 0.045])
			d.append([Vector3(-1.05, 2.6, 0), Vector3(1.05, 2.6, 0), 0.085])
			_ip(d, Vector3(0.0, 1.45, 0), Vector3(0.0, 0.9, 0.02), 0.012)
			M.direkler(h, d, AGAC_K, 99)
			var b := M.Boya.new()
			b.torna(Transform3D(Basis.IDENTITY, Vector3(0, 1.62, 0)), [Vector2(0.33, 0.0), Vector2(0.36, 0.02), Vector2(0.35, 0.07), Vector2(0.28, 0.18), Vector2(0.24, 0.36),
				Vector2(0.22, 0.5), Vector2(0.17, 0.62), Vector2(0.07, 0.68), Vector2(0.06, 0.92), Vector2(0.0, 0.92)],
				func(t: float, _a: float, g: float) -> Color: return Color("7a5c2c").lerp(Color("a8874a"), clampf(0.4 + g + t * 0.3, 0.0, 1.0)), 24, 0.01)
			b.kur(h, "Can")
			M.kalaslar(h, [[M.kalas_xf(Vector3(2.3, 0.05, 0.5), Vector3(0, 2.86, 0.2), Vector3(32, 0, 0)), Color("6a4f34")],
				[M.kalas_xf(Vector3(2.3, 0.05, 0.5), Vector3(0, 2.86, -0.2), Vector3(-32, 0, 0)), Color("5e452e")]])
		"buhurdan":
			var d: Array = []
			for i in 3:
				var a := i * TAU / 3.0
				d.append([Vector3(cos(a) * 0.24, 0, sin(a) * 0.24), Vector3(cos(a) * -0.03, 1.25, sin(a) * -0.03), 0.018])
			M.direkler(h, d, Color("5a4a34"), 11)
			_o(h, "esya/el/esya_buhurdan", Vector3(0, 1, 0), 0.75, Vector3(0, 0.4, 0))
		"bostan_sirasi":
			var b := M.Boya.new()
			for i in 18:
				var x := -1.35 + (i % 9) * 0.34
				M.lahana(b, Vector3(x, 0.04, -0.26 + 0.52 * float(i / 9)), i * 1.3, 1.0 + 0.25 * (i % 3))
			b.kur(h, "Lahana")
			for z: float in [-0.26, 0.26]:
				for i in 5:
					MOLOZ.dolgu(h, Vector3(-1.2 + i * 0.6, 0.0, z), 0.32, 0.08, Color("574232"), 3, 9 + i)
		"cali":
			_e(h, "ortu_cali_1", Vector3(1.4, 0.95, 1.4), Vector3(0, -0.03, 0), 0.0, {"doygunluk": 0.6, "ton": Color(0.78, 0.78, 0.66)})
		"cicek_tarhasi":
			for i in 5:
				_e(h, ["ortu_papatya_kumesi", "ortu_gelincik_kumesi", "ortu_kekik_calisi"][i % 3], Vector3(0.6, 0.42, 0.6), Vector3(-0.75 + i * 0.38, -0.01, 0.22 if i % 2 else -0.2), i * 70.0, {"doygunluk": 0.8})
		"agac_govde_kutugu":
			_e(h, "esya/el/esya_kutuk", Vector3(0.66, 3.0, 0.62), Vector3(1.5, 0.3, 0), 0.0, {"egim": Vector3(0, 0, 90)})
		"kuru_ot_yigini":
			_e(h, "ortu_dal_yigini", Vector3(1.3, 0.5, 1.0), Vector3(0, -0.02, 0), 0.0, {"doygunluk": 0.6})
			_e(h, "ortu_kuru_ot_tutami", Vector3(0.7, 0.6, 0.7), Vector3(0.35, 0, 0.2))
			_e(h, "ortu_devedikeni", Vector3(0.4, 0.75, 0.4), Vector3(-0.4, 0, -0.2), 0.0, {"doygunluk": 0.6})
		"tahta_yigini":
			_e(h, "ordugah_kalas_yigini", Vector3(2.0, 0.8, 0.8), Vector3.ZERO, 0.0, {"doygunluk": 0.6})
		"baglama_kazigi":
			var d: Array = []
			for sx: float in [-0.7, 0.7]:
				d.append([Vector3(sx, -0.12, 0), Vector3(sx, 1.3, 0), 0.065])
			d.append([Vector3(-0.9, 1.02, 0.05), Vector3(0.9, 1.04, 0.05), 0.045])
			_ip(d, Vector3(-0.2, 1.08, 0.08), Vector3(-0.22, 0.6, 0.1), 0.011)
			M.direkler(h, d, AGAC, 12)
		"su_kovasi":
			_e(h, "esya/el/esya_kova", Vector3(0.42, 0.45, 0.42))
		"toprak_yigini":
			_e(h, "lagim_toprak_yigini", Vector3(1.8, 0.7, 1.4), Vector3(0, -0.03, 0), 0.0, {"doygunluk": 0.6})
		"cuval_yigini":
			for i in 5:
				_cuval(h, Vector3(0.52, 0.56, 0.48), [Vector3(-0.45, 0, 0.1), Vector3(0.05, 0, -0.12), Vector3(0.5, 0, 0.12), Vector3(-0.2, 0.42, 0.0), Vector3(0.28, 0.42, 0.02)][i], i * 67.0,
					[Color(0.95, 0.88, 0.74), Color(0.82, 0.72, 0.56), Color(0.9, 0.8, 0.64)][i % 3])
		"tulum_yigini":
			for i in 3:
				_cuval(h, Vector3(0.5, 0.42, 0.44), [Vector3(-0.27, 0, 0.1), Vector3(0.26, 0, 0.04), Vector3(0.0, 0.06, -0.28)][i], i * 80.0 + 15.0, Color(0.56, 0.4, 0.28))
		"firin_kuregi":
			M.direkler(h, [[Vector3(0, 0, 0.12), Vector3(0, 1.8, -0.02), 0.02]], AGAC, 13)
			M.kalaslar(h, [[M.kalas_xf(Vector3(0.28, 0.46, 0.022), Vector3(0, 1.98, -0.035), Vector3(-4, 0, 0)), TAHTA]])
		"tas_oturak":
			_e(h, "edirne_tas_seki", Vector3(1.25, 0.5, 0.52))
		_:
			return TAS_OGE.kur_oge(id, h)
	return true


static func _kalkan(h: Node3D, ad: String, b: Vector3, p: Vector3) -> void:
	# kalkanın ince ekseni z'ye, uzun ekseni y'ye
	_e(h, ad, b, p, 0.0, {"don": false, "ana": "y"})


static func _k_serili(h: Node3D, b: Vector3) -> void:
	var l: Array = []
	for i in 3:
		_k(l, Vector3(b.x, 0.04, b.z / 3.2), Vector3(0, b.y - 0.02, -b.z / 3.0 + i * b.z / 3.0))
	for sx: float in [-0.35, 0.35]:
		_k(l, Vector3(0.08, b.y - 0.04, b.z), Vector3(sx, (b.y - 0.04) * 0.5, 0), Color("6a4f34"))
	M.kalaslar(h, l)


static func _tugla(h: Node3D, t: Vector3, nx: int, ny: int, nz: int, renk: Array) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 77
	var l: Array = []
	for j in ny:
		for i in nx:
			for k in nz:
				if j > ny * 0.6 and rn.randf() < float(j) / ny - 0.45:
					continue
				var p := Vector3((i - (nx - 1) * 0.5) * (t.x + 0.012), (j + 0.5) * (t.y + 0.004), (k - (nz - 1) * 0.5) * (t.z + 0.012))
				p += Vector3(rn.randf_range(-0.012, 0.012), 0, rn.randf_range(-0.012, 0.012))
				l.append([M.kalas_xf(t, p, Vector3(0, rn.randf_range(-3, 3), 0)), (renk[rn.randi() % renk.size()] as Color).darkened(rn.randf() * 0.15)])
	M.kalaslar(h, l)


## Sur onarım iskelesi: yuvarlak direkler, ip bağları, aralıklı kalas güverteler, çapraz payandalar
static func _iskele(h: Node3D) -> void:
	var d: Array = []
	for sx: float in [-1.4, 0.0, 1.4]:
		for sz: float in [-0.7, 0.7]:
			d.append([Vector3(sx, -0.12, sz), Vector3(sx + 0.03 * sz, 4.55 if sx != 0.0 else 3.4, sz), 0.062])
	for y: float in [1.5, 3.1]:
		for sz: float in [-0.78, 0.78]:
			d.append([Vector3(-1.7, y, sz), Vector3(1.7, y, sz), 0.05])
			d.append([Vector3(-1.62, y + 1.05, sz), Vector3(1.62, y + 1.05, sz), 0.036])
			d.append([Vector3(-1.62, y + 0.6, sz), Vector3(1.62, y + 0.6, sz), 0.03])
		for sx: float in [-1.4, 0.0, 1.4]:
			d.append([Vector3(sx + 0.08, y + 0.04, -0.95), Vector3(sx + 0.08, y + 0.04, 0.95), 0.042])
	for sz: float in [-0.78, 0.78]:
		d.append([Vector3(-1.4, 0.0, sz), Vector3(1.4, 1.6, sz), 0.036])
		d.append([Vector3(1.4, 1.6, sz), Vector3(-1.4, 3.2, sz), 0.036])
	for y: float in [1.5, 3.1]:      # ip sargısı
		for sx: float in [-1.4, 1.4]:
			for sz: float in [-0.7, 0.7]:
				for i in 3:
					_ip(d, Vector3(sx - 0.085, y - 0.05 + i * 0.035, sz + 0.09), Vector3(sx + 0.085, y - 0.02 + i * 0.035, sz + 0.09), 0.012)
	M.direkler(h, d, AGAC, 17)
	var l: Array = []
	for y: float in [1.6, 3.2]:
		for i in 6:
			_k(l, Vector3(3.0 + 0.16 * (i % 3), 0.05, 0.24), Vector3(0.05 * (i % 2), y + 0.022, -0.66 + i * 0.264), TAHTA)
	M.kalaslar(h, l)
	_sandik(h, Vector3(0.6, 0.5, 0.9), Vector3(-2.5, 0, 0))
	_sandik(h, Vector3(0.6, 0.5, 0.9), Vector3(-1.95, 0, 0))
	_sandik(h, Vector3(0.58, 0.5, 0.88), Vector3(-1.95, 0.5, 0), 3.0)
	_e(h, "esya_tas", Vector3(0.4, 0.3, 0.34), Vector3(0.6, 3.25, 0.2), 20.0)
	_e(h, "esya/el/esya_kova", Vector3(0.3, 0.34, 0.3), Vector3(-0.5, 3.25, -0.3))


## Nöbetçi barakası: dört direk, üç yanda tahta perde, tahta kiremit (padavra) kaplı beşik çatı, ızgara döşeme
static func _kulube_acik(h: Node3D, en: float, boy: float, der: float) -> void:
	var d: Array = []
	var hx := en * 0.5 - 0.05
	var hz := der * 0.5 - 0.05
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			d.append([Vector3(sx * hx, -0.1, sz * hz), Vector3(sx * hx, boy, sz * hz), 0.062])
		d.append([Vector3(sx * hx, boy, -hz - 0.2), Vector3(sx * hx, boy, hz + 0.2), 0.05])
		d.append([Vector3(0, boy + 0.55, sx * (hz + 0.2)), Vector3(-hx - 0.2, boy - 0.05, sx * (hz + 0.2)), 0.036])
		d.append([Vector3(0, boy + 0.55, sx * (hz + 0.2)), Vector3(hx + 0.2, boy - 0.05, sx * (hz + 0.2)), 0.036])
	d.append([Vector3(0, boy + 0.55, -hz - 0.3), Vector3(0, boy + 0.55, hz + 0.3), 0.045])
	M.direkler(h, d, AGAC_K, 19)
	var l: Array = []
	var n := 9
	for i in n:
		var t := -hx + (i + 0.5) * 2.0 * hx / n
		var kh := 1.02 + 0.05 * (i % 3)
		_k(l, Vector3(2.0 * hx / n * 0.96, kh, 0.035), Vector3(t, 0.98 + kh * 0.5, -hz - 0.04))
		for sx: float in [-1.0, 1.0]:
			_k(l, Vector3(0.035, kh, 2.0 * hz / n * 0.96), Vector3(sx * (hx + 0.04), 0.98 + kh * 0.5, -hz + (i + 0.5) * 2.0 * hz / n))
		_k(l, Vector3(en, 0.045, 2.0 * hz / n * 0.95), Vector3(0, 0.08, -hz + (i + 0.5) * 2.0 * hz / n), Color("7a6044"))
	_cati(l, Vector3(0, boy, 0), hx + 0.24, 0.58, hz + 0.32)
	M.kalaslar(h, l)
	_e(h, "edirne_kutuk_tabure", Vector3(0.4, 0.42, 0.4), Vector3(0.1, 0.1, -0.3))


## Padavra beşik çatı: her yamaçta dört sıra kısa tahta. mahya z boyunca; w: yarı en, yuk: mahya yüksekliği, uz: yarı boy
static func _cati(l: Array, o: Vector3, w: float, yuk: float, uz: float) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 5
	var a := atan2(yuk, w)
	var boyu := sqrt(w * w + yuk * yuk)
	var sira := 5
	for s: float in [-1.0, 1.0]:
		for j in sira:
			var t := (j + 0.5) / sira      # mahyadan saçağa
			var n := roundi(uz * 2.0 / 0.2)
			for i in n:
				var z := -uz + (i + 0.5) * uz * 2.0 / n
				var p := o + Vector3(s * w * t, yuk * (1.0 - t) + 0.05 + 0.012 * j * 0.0, z)
				var e := Vector3(rn.randf_range(-1.5, 1.5), 0, -s * rad_to_deg(a) + s * 4.0)
				l.append([M.kalas_xf(Vector3(boyu / sira * 1.32, 0.028, uz * 2.0 / n * rn.randf_range(0.9, 0.98)), p + Vector3(0, rn.randf_range(0.0, 0.012), 0), e),
					Color("7a6a56").darkened(rn.randf() * 0.25).lerp(Color("8a7a5c"), rn.randf() * 0.4)])
	for i in 4:
		l.append([M.kalas_xf(Vector3(0.16, 0.05, uz * 0.52), o + Vector3(0, yuk + 0.09, -uz * 0.75 + i * uz * 0.5)), Color("5e4c38")])


## Alçak sundurma: arkası tahta perde, öne eğik tahta örtü, altında sandıklar (çıkış basamağı)
static func _sundurma(h: Node3D) -> void:
	var d: Array = []
	for sx: float in [-1.35, 0.0, 1.35]:
		if sx != 0.0:
			d.append([Vector3(sx, -0.1, 1.0), Vector3(sx, 2.24, 1.0), 0.066])
			d.append([Vector3(sx, 1.75, 1.0), Vector3(sx * 0.7, 2.22, 1.0), 0.036])
		d.append([Vector3(sx, -0.1, -1.0), Vector3(sx, 2.72, -1.0), 0.066])
		d.append([Vector3(sx, 2.76, -1.15), Vector3(sx, 2.2, 1.25), 0.042])
	d.append([Vector3(-1.55, 2.24, 1.0), Vector3(1.55, 2.24, 1.0), 0.055])
	d.append([Vector3(-1.55, 2.72, -1.0), Vector3(1.55, 2.72, -1.0), 0.055])
	M.direkler(h, d, AGAC_K, 23)
	var l: Array = []
	for i in 14:
		var x := -1.42 + i * 0.2185
		_k(l, Vector3(0.21, 2.66 + 0.06 * (i % 3), 0.035), Vector3(x, 1.33, -1.1))
	for j in 3:
		for i in 13:
			var x := -1.5 + (i + 0.5) * 3.0 / 13.0
			_k(l, Vector3(0.222, 0.03, 0.95), Vector3(x, 2.75 - j * 0.185, -0.85 + j * 0.8), Color("7a6a56"), Vector3(13.2 - 2.0, 0, 0))
	M.kalaslar(h, l)
	_sandik(h, Vector3(1.4, 0.5, 0.6), Vector3(-0.2, 0, -0.6))
	_sandik(h, Vector3(0.7, 0.5, 0.7), Vector3(1.0, 0, -0.65))
	_sandik(h, Vector3(0.68, 0.5, 0.68), Vector3(1.0, 0.5, -0.65), 4.0)
