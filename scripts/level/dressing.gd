class_name Dressing
extends RefCounted
## Sokak ve manzara dolgusu (kullanıcı isteği: "boş alan olmasın, gerçekçi olsun").
## Yüzlerce küçük parça (sandık, fıçı, küp, sepet, araba, kuyu, odun, saksı, sundurma...) tek tek
## MeshInstance yerine bölge bölge TEK bir ağ örgüsünde birleştirilir (köşe renkli, toon, dış hatlı):
## birkaç çizim çağrısı, binlerce parça.
##
## Kullanım:
##   var d := Dressing.new(seed)
##   d.at(pos, yaw).barrel(Vector3.ZERO)       # yerel çerçeve: +z duvardan dışarı / yüzün baktığı yön
##   d.build(parent)
## Ya da otomatik: Dressing.auto(level, {rect, reserved, style, ...}) — fizik ışınlarıyla duvar diplerini ve
## açık meydanları bulur, stile göre (byz, galata, camp) kümeler yerleştirir, yürüyen halk ekler.

const CHUNK := 24.0
const Mutfak := preload("res://scripts/level/mutfak.gd")
const AgIs := preload("res://scripts/level/ag_is.gd")
const CEPHE := preload("res://scripts/level/cephe.gd")
var chunk := CHUNK         # uzak manzarada (sur uzantısı, ordugâh ateşleri) büyük parçalar: az çizim çağrısı

var rng := RandomNumberGenerator.new()
var _frame := Transform3D.IDENTITY
var _cati := {}      # hücre → [[dönüşüm, boyut, renk]…]: kiremit çatılar
var _chunks := {}          # "x|z|glow" -> {v, n, c}
var _shapes: Array = []    # [Transform3D, Vector3 boyut]
var _yalaklar: Array = []  # ASCI 44: hayvan yalakları (Mutfak.yalak)
var _yalaklar2: Array = [] # [dönüşüm, boyut]: at bağının oyma kütüğü
var _isler: Array = []      # [dönüşüm, Callable(düğüm)]
var _ocaklar: Array = []
var _babalar: Array = []    # [dönüşüm]: taş iskele babaları
var _sepetler: Array = []   # [dönüşüm, meyve rengi]
var _amforalar: Array = []  # [dönüşüm, kil rengi]
var _kandiller: Array = []  # duvar kandillerinin fitil uçları [yer, hep yanık mı]: gece alev, gündüz sönük (Flame.GECE_ALEV)
var _kalas := {}           # hücre → [[dönüşüm, renk]…]: damarlı kalaslar
var _sepet := {}           # hücre → [dönüşüm…]: hasır siper sepetleri
var _kumeli := {}          # "ad|hücre" → [ad, seçenek, [dönüşüm…]]: eşya modeli toplu çizilir
var _direk := {}           # hücre → yontma direkler
var _nodes: Array = []     # hazır modeller (Kit): [tür, Transform3D, veri] — build()'de sahneye eklenir
const CAMASIR := preload("res://scripts/level/camasir.gd")
static var _prims := {}    # ilkel ağ örgüleri (üçgen listesi): anahtar -> [köşeler, normaller]
static var _mat: StandardMaterial3D
static var _glow_mat: StandardMaterial3D


var kagni := false       # G26b: ordugâh yerleşimi (style "camp"): öküz arabası `kagni2`, at kazığı `ordugah_at_kazigi2`
var _sessiz := false     # G26: parça bir G-modelle değişti; ilkel çizilmez ama rastgele sayı sırası aynı akar
var _wide_wall := true   # otomatik yerleşimde: şu anki duvar sarmaşık/süs taşıyacak kadar geniş mi

func _init(seed := 1) -> void:
	rng.seed = seed


## Yerel çerçeveyi ayarlar: sonraki parçalar bu konuma ve dönüşe göre yerleşir.
func at(pos: Vector3, yaw := 0.0) -> Dressing:
	_frame = Transform3D(Basis(Vector3.UP, yaw), pos)
	return self


# ---------------------------------------------------------------- ilkel parçalar

static func _prim(key: String) -> Array:
	if _prims.has(key):
		return _prims[key]
	var m: Mesh
	var parts := key.split(":")
	if parts[0] == "camasir":
		_prims[key] = CAMASIR.dizi(int(parts[1]), int(parts[2]))
		return _prims[key]
	if parts[0] == "tente":
		_prims[key] = _tente_dizi(int(parts[1]))
		return _prims[key]
	if parts[0] == "yaprak":
		_prims[key] = Props.YAPRAK.dizi(int(parts[1]), int(parts[2]), int(parts[3]))
		return _prims[key]
	match parts[0]:
		"box":
			var b := BoxMesh.new()
			b.size = Vector3.ONE
			m = b
		"cyl":
			var c := CylinderMesh.new()
			c.bottom_radius = 1.0
			c.top_radius = float(parts[2])
			c.height = 1.0
			c.radial_segments = int(parts[1])
			c.rings = 1
			m = c
		"ball":
			var s := SphereMesh.new()
			s.radius = 1.0
			s.height = 2.0
			s.radial_segments = int(parts[1])
			s.rings = maxi(3, int(parts[1]) / 2)
			m = s
		"prism":
			var p := PrismMesh.new()
			p.size = Vector3.ONE
			m = p
	var arr := m.surface_get_arrays(0)
	var sv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var sn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	if idx.is_empty():
		v = sv
		n = sn
	else:
		v.resize(idx.size())
		n.resize(idx.size())
		for i in idx.size():
			v[i] = sv[idx[i]]
			n[i] = sn[idx[i]]
	_prims[key] = [v, n]
	return _prims[key]


## Tente bezi (birim en, 1,26 m derin): duvarda +0,16, önde −0,16; ortası sarkık, ön eteği yuvarlak dilimli. tek: çift/tek yollar
static func _tente_dizi(tek: int) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var yer := func(x: float, z: float) -> Vector3:
		var u := x * 2.0
		return Vector3(x, 0.155 - 0.31 * z - sin(z * PI) * 0.055 - (1.0 - u * u) * 0.05 * z + sin(x * 34.0) * 0.006 * z, z * 1.26)
	var uc := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		var nn := (b - a).cross(c - a).normalized()
		if nn.y < 0.0 or (absf(nn.y) < 0.2 and nn.z < 0.0):
			nn = -nn
		var ters := (b - a).cross(c - a).dot(nn) > 0.0
		v.append_array(PackedVector3Array([a, c, b, a, b, c] if ters else [a, b, c, a, c, b]))
		for k in 3:
			n.append(nn)
		for k in 3:
			n.append(-nn)
	for i in range(tek, 10, 2):
		var x0 := -0.5 + i * 0.1
		for h in 2:
			var a0 := x0 + h * 0.05
			var a1 := a0 + 0.05
			for j in 6:
				var z0 := j / 6.0
				var z1 := (j + 1) / 6.0
				uc.call(yer.call(a0, z0), yer.call(a1, z0), yer.call(a1, z1))
				uc.call(yer.call(a0, z0), yer.call(a1, z1), yer.call(a0, z1))
		for k in 6:                                   # ön etek: yarım yuvarlak dilim
			var t0 := k / 6.0
			var t1 := (k + 1) / 6.0
			var p0: Vector3 = yer.call(x0 + t0 * 0.1, 1.0)
			var p1: Vector3 = yer.call(x0 + t1 * 0.1, 1.0)
			var q0 := p0 + Vector3(0, -0.06 - 0.1 * sin(t0 * PI), 0.012)
			var q1 := p1 + Vector3(0, -0.06 - 0.1 * sin(t1 * PI), 0.012)
			uc.call(p0, p1, q1)
			uc.call(p0, q1, q0)
	return [v, n]


func _add(key: String, local: Transform3D, color: Color, glow := false) -> void:
	if _sessiz:
		return
	var prim := _prim(key)
	var xf := _frame * local
	var nb := Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO)
	var bs := xf.basis.get_scale()
	var duvar := DOKU and not glow and key == "box" and bs.y >= 2.6 and maxf(bs.x, bs.z) >= 3.0 and minf(bs.x, bs.z) >= 0.8
	var hc := chunk * 4.0 if glow and chunk >= 100.0 else chunk      # uzak ışık noktaları: gölgesiz, lambasız; iri parça görüntüyü değiştirmez
	var ck := "%d|%d|%s|%s" % [floori(xf.origin.x / hc), floori(xf.origin.z / hc), glow, duvar]
	if not _chunks.has(ck):
		_chunks[ck] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "glow": glow, "duvar": duvar}
	var c: Dictionary = _chunks[ck]
	var verts: PackedVector3Array = prim[0]
	c["v"].append_array(xf * verts)
	c["n"].append_array(nb * (prim[1] as PackedVector3Array))
	var cols := PackedColorArray()
	cols.resize(verts.size())
	cols.fill(color)
	c["c"].append_array(cols)


static func _xf(pos: Vector3, size: Vector3, rot_deg := Vector3.ZERO) -> Transform3D:
	var r := rot_deg * (PI / 180.0)
	return Transform3D(Basis.from_euler(r) * Basis.from_scale(size), pos)


func box(size: Vector3, pos: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	_add("box", _xf(pos, size, rot), color)


func cyl(r: float, h: float, pos: Vector3, color: Color, rot := Vector3.ZERO, seg := 8, top := 1.0) -> void:
	# ASCI 44: ince ağaç direk ve sırık (beşgen, dümdüz çubuk) yontma direk olur: damarlı, hafif eğri, budaklı (Mutfak.direkler)
	if seg <= 7 and top == 1.0 and h >= 0.8 and r >= 0.024 and r <= 0.1 and color.h > 0.03 and color.h < 0.13 and color.s > 0.2 and Mutfak.acik():
		if not _sessiz:
			var xf := _frame * _xf(pos, Vector3.ONE, rot)
			var hk := Vector2i(floori(xf.origin.x / 24.0), floori(xf.origin.z / 24.0))
			if not _direk.has(hk):
				_direk[hk] = []
			var alt := 0.12 if absf(xf.basis.y.normalized().y) > 0.95 else 0.0      # dik direğin dibi yere girer
			_direk[hk].append([xf * Vector3(0, -h * 0.5 - alt, 0), xf * Vector3(0, h * 0.5, 0), r, 0.0, color.lightened(0.08)])
		return
	seg = Props.yuvarla(r * maxf(1.0, top), seg)
	_add("cyl:%d:%.2f" % [seg, top], _xf(pos, Vector3(r, h, r), rot), color)


func ball(r: float, pos: Vector3, color: Color, scl := Vector3.ONE, seg := 8) -> void:
	if Props.YAPRAK.mi(r, color, scl):          # ASCI 44: düz yeşil top değil yaprak öbeği
		var t: int = Props.YAPRAK.tur(r)
		var ce := posmod(hash(Vector3i(pos * 10.0)), 3)
		_add("ball:6", _xf(pos, scl * r * 0.74), color.darkened(0.62))
		_add("yaprak:%d:0:%d" % [t, ce], _xf(pos, scl * r), color.lightened(0.05))
		_add("yaprak:%d:1:%d" % [t, ce], _xf(pos, scl * r), color.darkened(0.26))
		return
	seg = mini(maxi(seg, 16), Props.yuvarla(r, seg))
	_add("ball:%d" % seg, _xf(pos, scl * r), color)


func prism(size: Vector3, pos: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	if rot.x == 0.0 and rot.z == 0.0 and Props.cati_mu(size, color):
		if not _sessiz:
			var xf := _frame * _xf(pos, Vector3.ONE, rot)
			var hk := Vector2i(floori(xf.origin.x / 24.0), floori(xf.origin.z / 24.0))
			if not _cati.has(hk):
				_cati[hk] = []
			_cati[hk].append([xf, size, color])
		return
	_add("prism", _xf(pos, size, rot), color)


func glow(size: Vector3, pos: Vector3, color: Color) -> void:
	_add("box", _xf(pos, size), color, true)


## Kandil alevleri: ışıklı kutucuk değil fitilde küçük alev ve halesi. Sokaktakiler gün doğunca söner (gündüz yanan sokak
## kandili olmaz); ikonun önündeki gece gündüz yanar.
func _kandil_yak(root: Node3D) -> void:
	for hep: bool in [false, true]:
		var al: Array = []
		var ha: Array = []
		for k: Array in _kandiller:
			if k[1] == hep:
				var p: Vector3 = k[0]
				al.append(Transform3D(Basis.from_scale(Vector3(0.055, 0.12, 0.055)), p))
				ha.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.55), p + Vector3(0, 0.05, 0)))
		if al.is_empty():
			continue
		var n := Node3D.new()
		n.name = "KandilAlevi"
		root.add_child(n)
		if not hep:
			n.add_to_group(Flame.GECE_ALEV)
			n.visible = Flame._day < 0.5
		Flame.scatter_flames(n, al, 1.5)
		Flame.scatter_glows(n, ha, 0.5)


## Çarpışma kutusu (yerel çerçevede). Eşya işlevleri p'yi kendileri ekler: eskiden p'siz veriliyordu; kaydırılarak
## konan eşyanın (at sırası, güvercinli bank, mızrak sehpası, saman, kızak yolundaki sandıklar) kutusu başka yerde
## kalıyor, eşyanın içinden yürünüyordu.
func solid(size: Vector3, pos: Vector3, yaw_deg := 0.0) -> void:
	_shapes.append([_frame * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), pos), size])


## Bir hücrenin kiremit çatıları tek ağda (saf hesap: iş parçacığında örülür): [yüzey dizileri, yürüme yüzü (çatı başına 8 üçgen)]
static func _cati_hucre(l: Array) -> Array:
	var cv := PackedVector3Array()
	var cn := PackedVector3Array()
	var cu := PackedVector2Array()
	var cc := PackedColorArray()
	var cy := PackedVector3Array()
	for o: Array in l:
		var d := Props.cati_dizi(o[1], Props.cati_renk(o[2]))
		var xf: Transform3D = o[0]
		cv.append_array(xf * (d[0] as PackedVector3Array))
		cn.append_array(Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO) * (d[1] as PackedVector3Array))
		cu.append_array(d[2])
		cc.append_array(d[3])
		cy.append_array(xf * Props.cati_sade(o[1]))
	var ca := []
	ca.resize(Mesh.ARRAY_MAX)
	ca[Mesh.ARRAY_VERTEX] = cv
	ca[Mesh.ARRAY_NORMAL] = cn
	ca[Mesh.ARRAY_TEX_UV] = cu
	ca[Mesh.ARRAY_COLOR] = cc
	return [ca, cy]


## Birleşik ağ örgülerini ve çarpışmayı sahneye ekler.
func build(parent: Node3D) -> Node3D:
	AgIs.ac()      # direk, tezgâh, çatı ağları yan yana örülür; dönmeden hepsi yerindedir
	var root := Node3D.new()
	root.name = "Dressing"
	root.set_meta("yigin", get_instance_id())     # EsyaFizik: bu yığının kayıtları
	root.set_meta("dressing", true)     # aynı ebeveynde ikinci Dressing'in adı "@Node3D@…" olur: tanıma işaretle
	parent.add_child(root)
	LoadingScreen.nabiz("giydir_bas")
	for k in _chunks:
		LoadingScreen.nabiz("giydir_ag")
		var c: Dictionary = _chunks[k]
		if (c["v"] as PackedVector3Array).is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = c["v"]
		arr[Mesh.ARRAY_NORMAL] = c["n"]
		arr[Mesh.ARRAY_COLOR] = c["c"]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.material_override = _glow_material() if c["glow"] else (duvar_mat() if c.get("duvar", false) else _material())
		if c["glow"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	if not _shapes.is_empty():
		var body := StaticBody3D.new()
		root.add_child(body)
		for s in _shapes:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = s[1]
			cs.shape = bs
			cs.transform = s[0]
			body.add_child(cs)
	for hk: Vector2i in _cati:      # kiremit çatılar: hücre başına tek ağ
		LoadingScreen.nabiz("giydir_cati")
		var ci := MeshInstance3D.new()
		ci.material_override = Props.cati_mat()
		root.add_child(ci)
		AgIs.ver(_cati_hucre.bind(_cati[hk]), func(d: Array) -> void:
			var cm := AgIs.ag(d[0])
			cm.set_meta("yuru_yuz", d[1])
			AgIs.tak(ci, cm))
	for y: Transform3D in _yalaklar:
		LoadingScreen.nabiz("giydir_yalak")
		Mutfak.yalak(root, y, not kagni)
	for kk: Vector2i in _kalas:
		LoadingScreen.nabiz("giydir_kalas")
		Mutfak.kalaslar(root, _kalas[kk])
	for sk: Vector2i in _sepet:
		LoadingScreen.nabiz("giydir_sepet")
		Mutfak.sepetler(root, _sepet[sk])
	for k: String in _kumeli:
		LoadingScreen.nabiz("giydir_kume")
		Mutfak.coklu(root, _kumeli[k][0], _kumeli[k][2], _kumeli[k][1])
	for hk: Vector2i in _direk:
		LoadingScreen.nabiz("giydir_direk")
		Mutfak.direkler(root, _direk[hk], Color("6e5238"), hash(hk)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for o: Transform3D in _ocaklar:
		LoadingScreen.nabiz("giydir_ocak")
		Mutfak.ocak(root, o)
	for y: Array in _yalaklar2:
		Mutfak.yalak(root, y[0], false, y[1])
	LoadingScreen.nabiz("giydir_kiyi")
	if not (_babalar.is_empty() and _sepetler.is_empty()):
		var kiyi: GDScript = load("res://scripts/level/donanma.gd")
		kiyi.baba_toplu(root, _babalar)
		kiyi.sepet_toplu(root, _sepetler)
	if not _amforalar.is_empty():
		load("res://scripts/level/amfora.gd").toplu(root, _amforalar)
	LoadingScreen.nabiz("giydir_kandil")
	_kandil_yak(root)
	for i: Array in _isler:      # Mutfak'ın hazır parçaları (gölgelik, zırh askısı, bileği): kendi düğümünde kurulur
		var ik := Node3D.new()
		ik.transform = i[0]
		root.add_child(ik)
		(i[1] as Callable).call(ik)
		LoadingScreen.nabiz("dressing_is")      # pazar tezgâhları, birleşik ağlar: Haliç açılışının en uzun nabızsız aralığı
	var props: Array = []
	var crowd: Array = []
	for n in _nodes:
		var xf: Transform3D = n[1]
		match String(n[0]):
			"crowd":
				crowd.append([xf, n[2]])
			"prop":
				props.append([n[2], xf])
			"horse":
				Kit.horse(root, xf.origin, xf.basis.get_euler().y, n[2][0], n[2][1], true, n[2][2] if n[2].size() > 2 else Color(0, 0, 0, 0))
			"food":
				Kit.food(root, n[2], xf.origin, xf.basis.get_euler().y)
			"gmodel":
				# G26: G-model kabuğu (çarpışma bu Dressing'in kutularında)
				var gd: Array = n[2]
				GModel.koy(root, String(gd[0]), xf.origin, rad_to_deg(xf.basis.get_euler().y), gd[1])
			"kumas":
				# TUR-12: banner_pole kumaşı (rüzgârda dalgalanan bayrak; çarpışmasız)
				preload("res://scripts/world/ist/kumas.gd").bayrak(root, xf.origin, xf.basis.x, n[2][1], n[2][2], n[2][0], n[2][3], 7 if n[2].size() < 5 else 14, "Bayrak", 0.0, false, false, n[2].size() > 4)
	if not props.is_empty():
		Kit.batch(root, props)
	if not crowd.is_empty():
		Crowd.place(root, crowd, true, true)
	AgIs.kapat()
	preload("res://scripts/world/uzak_obek.gd").yaz_hepsi(root)      # aynı eşyanın uzaktaki öbekleri birlikte çizilir (görüntü aynı)
	_chunks.clear()
	_shapes.clear()
	_nodes.clear()
	return root


## G26: G-model kabuğu ister (yerel p, dönüş derece). Bayrak kapalı ya da model yoksa false (çağıran ilkelini çizer).
func gmodel(ad: String, p: Vector3, yaw_deg: float, hedef: Dictionary) -> bool:
	if not GModel.acik() or not GModel.var_mi(ad):
		return false
	_nodes.append(["gmodel", _frame * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), p), [ad, hedef]])
	return true


## Hazır eşya modeli (Kit, Fantasy Props MegaKit): yerel p'ye, dönüş (derece) ve ölçekle. Toplu çizilir.
func model(name: String, p: Vector3, yaw_deg := 0.0, scl := Vector3.ONE) -> void:
	_nodes.append(["prop", _frame * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)) * Basis.from_scale(scl), p), name])


## Eşya modeli (EsyaModel): tabanın ortası p'de, boy tam ölçü; hücre başına tek çizim. Model yoksa false (ilkel çizilir)
func esya_c(ad: String, p: Vector3, boy: Vector3, b := Basis.IDENTITY, opts := {}) -> bool:
	if not Mutfak.acik() or not EsyaModel.var_mi(ad):
		return false
	if _sessiz:
		return true
	var xf := _frame * Transform3D(b * Basis.from_scale(boy), p + b * Vector3(0, boy.y * 0.5, 0))
	var k := "%s|%d|%d|%s" % [ad, floori(xf.origin.x / 24.0), floori(xf.origin.z / 24.0), opts]
	if not _kumeli.has(k):
		_kumeli[k] = [ad, opts, []]
	(_kumeli[k][2] as Array).append(xf)
	return true


## Hazır yiyecek modeli (Kit, yoksa renkli top): yerel p'ye.
func food(name: String, p: Vector3, fallback: Color, yaw := 0.0) -> void:
	if Kit.has_food():
		_nodes.append(["food", _frame * Transform3D(Basis(Vector3.UP, yaw), p), name])
	else:
		ball(0.08, p + Vector3(0, 0.08, 0), fallback)


static func _material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		_mat.specular_mode = BaseMaterial3D.SPECULAR_TOON
		_mat.roughness = 0.9
		_mat.metallic_specular = 0.2
		_mat.rim_enabled = true
		_mat.rim = 0.2
		_mat.rim_tint = 0.6
		if DOKU:
			_dokula(_mat, siva_doku(), 0.4, 1.1)
		if Props.outlines:
			_mat.next_pass = Props._outline_mat()
	return _mat


## ASCI 44: küçük süslerin ve uzak şehrin ortak malzemesi dümdüz boyaydı (18'de surun ardındaki kırmızı kule pembe kutu gibi).
## Ortak malzemeye hafif yıpranma dokusu (leke, akıntı, ince tane), büyük gövdelere ve uzak kabuklara taş-tuğla sırası.
## Işık ve renk ortalaması aynı kalır. DUZBOYA=1: eskisi
static var DOKU := not OS.has_environment("DUZBOYA")
static var _duvar: StandardMaterial3D = null
static var _siva_tex: ImageTexture = null
static var _sira_tex: ImageTexture = null


static func _dokula(m: StandardMaterial3D, tex: Texture2D, olcek: float, parlak: float) -> void:
	m.albedo_texture = tex
	m.albedo_color = Color(parlak, parlak, parlak)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	m.uv1_scale = Vector3.ONE * olcek
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


## Büyük gövdeler (ev, kule, sur kütlesi) ve pişmiş uzak kabuklar: aynı malzeme, taş-tuğla sıralı doku (sıra yüksekliği 0,42 m)
static func duvar_mat() -> StandardMaterial3D:
	if not DOKU:
		return _material()
	if _duvar == null or (_duvar.next_pass != null) != Props.outlines:
		_duvar = _material().duplicate() as StandardMaterial3D
		_dokula(_duvar, sira_doku(), 0.3, 1.16)
	return _duvar


static func _gurultu(tohum: int, sik: float, okt: int, boy: int) -> PackedByteArray:
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.frequency = sik
	nz.fractal_octaves = okt
	nz.fractal_gain = 0.58
	var g := nz.get_seamless_image(boy, boy)
	g.convert(Image.FORMAT_L8)
	return g.get_data()


static func siva_doku() -> ImageTexture:
	if _siva_tex:
		return _siva_tex
	var a := _gurultu(701, 0.012, 5, 256)
	var b := _gurultu(702, 0.09, 3, 256)
	for i in a.size():
		a[i] = clampi(int(214.0 + (float(a[i]) - 128.0) * 0.4 + (float(b[i]) - 128.0) * 0.16), 120, 255)
	_siva_tex = _doku_yap(a, 256)
	return _siva_tex


static func sira_doku() -> ImageTexture:
	if _sira_tex:
		return _sira_tex
	var n := 256
	var a := _gurultu(703, 0.014, 5, n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	# 8 sıra × 6 taş; her taşın kendi tonu, derzler koyu ve hafif oynak
	var ton := PackedFloat32Array()
	for i in 48:
		ton.append(rng.randf_range(-17.0, 13.0))
	var sh := n / 8
	for y in n:
		var r := y / sh
		var iy := y % sh
		for x in n:
			var i := y * n + x
			var g := float(a[i]) - 128.0
			var xx := fposmod(float(x) + (0.5 if r % 2 == 1 else 0.0) * 42.67 + g * 0.04, float(n))
			var tn := int(xx / 42.67) % 6
			var ix := fmod(xx, 42.67)
			var v := 212.0 + ton[r * 6 + tn] + g * 0.36
			if iy < 2 or ix < 1.8:
				v -= 46.0
			elif iy == 2 or iy == sh - 1:
				v += 8.0
			a[i] = clampi(int(v), 90, 255)
	_sira_tex = _doku_yap(a, n)
	return _sira_tex


static func _doku_yap(d: PackedByteArray, n: int) -> ImageTexture:
	var g := Image.create_from_data(n, n, false, Image.FORMAT_L8, d)
	g.generate_mipmaps()
	return ImageTexture.create_from_image(g)


static func _glow_material() -> StandardMaterial3D:
	if _glow_mat == null:
		_glow_mat = StandardMaterial3D.new()
		_glow_mat.vertex_color_use_as_albedo = true
		_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _glow_mat


# ---------------------------------------------------------------- renkler

const WOOD := [Color("8a6440"), Color("7a5432"), Color("9a7248"), Color("6b4a2e")]
const CLAY := [Color("b8683a"), Color("c87a4a"), Color("a85a32"), Color("d0905a")]
## Kışlık al elma, ayva, sarı elma, mor havuç, yeşil elma, soğan (portakal turuncusu yok: Nisan 1453)
const FRUIT := [Color("b03a28"), Color("cda43a"), Color("d0b84c"), Color("5e2a44"), Color("8fae52"), Color("a8662e")]
## Kumaşlar bitki boyasıyla boyanır (kök boya, çivit, cehri, ceviz kabuğu): soluk ve organik tonlar
const CLOTH := [Color("94382c"), Color("3e5478"), Color("b8963e"), Color("55663e"), Color("d8cfb8"), Color("5e3f5a"), Color("a8643e")]
const STONE := [Color("a8a090"), Color("989080"), Color("b8b0a0"), Color("8a8478")]


func _pick(a: Array) -> Color:
	return a[rng.randi() % a.size()]


# ---------------------------------------------------------------- parça kütüphanesi (yerel koordinat)

func crate(p: Vector3, s := 0.6, yaw := 0.0) -> void:
	if Kit.has_props():
		var k := s / 1.12
		model("Crate_Wooden", p + Vector3(0, 0.0524 * k, 0), yaw + rng.randf_range(-4, 4), Vector3.ONE * k)
		EsyaFizik.kaydet_mm("Crate_Wooden", _nodes[-1][1], "sandik", get_instance_id())     # uyuyan dekor: tekmede/çarpınca gövdeye döner
		return
	var w := _pick(WOOD)
	box(Vector3(s, s, s), p + Vector3(0, s / 2.0, 0), w, Vector3(0, yaw, 0))
	for k in 2:
		box(Vector3(s + 0.02, 0.06, s + 0.02), p + Vector3(0, 0.08 + k * (s - 0.16), 0), w.darkened(0.25), Vector3(0, yaw, 0))


## Üstteki sandık ilk (ortadaki) sandığın tam üstüne oturur (eskiden sabit 0,62 m'deydi; alttakiler kayınca havada
## kalıyordu); çarpışma kutusu da sabit 1,4 m değil, yığının kendi kaplamı (küçük yığında görünmez duvar kalmasın).
## Yerdekiler ilkinin sağına ve soluna, değmeden dizilir (rastgele konunca ortalama 25 cm iç içe giriyorlardı).
func crates(p: Vector3) -> void:
	var n := rng.randi_range(2, 4)
	var hk := 0.831 if Kit.has_props() else 1.0      # modelin yüksekliği / s (0,931 m / 1,12; eskiden 1,13: üst sandık havada kalıyordu)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var top := 0.0
	var s0 := 0.0
	var en := 0.82 if Kit.has_props() else 1.0      # modelin eni / s
	var taraf := 0.0
	for i in n:
		var s := rng.randf_range(0.45, 0.7)
		var q := p + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(0.0, 0.4))
		if i == 0:
			q = p + Vector3(0, 0, 0.2)
			s0 = s
		elif i == n - 1 and n > 2:
			s = minf(s, s0)
			q = p + Vector3(0, s0 * hk, 0.2)
		else:
			taraf = -taraf if taraf != 0.0 else (1.0 if q.x >= p.x else -1.0)
			q.x = p.x + taraf * ((s0 + s) * 0.5 * en * 1.12 + 0.03)
			q.z = p.z + 0.2 + (q.z - p.z - 0.2) * 0.5
		crate(q, s, rng.randf_range(-15, 15))
		var r := s * 0.5
		lo = Vector2(minf(lo.x, q.x - r), minf(lo.y, q.z - r))
		hi = Vector2(maxf(hi.x, q.x + r), maxf(hi.y, q.z + r))
		top = maxf(top, q.y - p.y + s * hk)
	var c := (lo + hi) * 0.5
	solid(Vector3(hi.x - lo.x, top, hi.y - lo.y) * Vector3(0.92, 1.0, 0.92), Vector3(c.x, p.y + top * 0.5, c.y))


func barrel(p: Vector3, tip := false) -> void:
	if Kit.has_props() and not tip:
		model("Barrel_Apples" if rng.randf() < 0.25 else "Barrel", p, rng.randf_range(0, 360), Vector3.ONE * 0.92)
		EsyaFizik.kaydet_mm(_nodes[-1][2], _nodes[-1][1], "fici", get_instance_id())     # uyuyan dekor: tekmede/çarpınca gövdeye döner
		return
	var w := _pick(WOOD)
	var rot := Vector3(90, rng.randf_range(0, 180), 0) if tip else Vector3.ZERO
	var c := p + (Vector3(0, 0.3, 0) if tip else Vector3(0, 0.42, 0))
	cyl(0.3, 0.84, c, w, rot, 10, 1.0)
	for k in [-0.26, 0.26]:
		var off := Basis.from_euler(rot * (PI / 180.0)) * Vector3(0, k, 0)
		cyl(0.315, 0.06, c + off, Color("3a3634"), rot, 10, 1.0)
	EsyaFizik.kaydet_engel(_frame * Transform3D(Basis.from_euler(rot * (PI / 180.0)), c), Vector3(0.6, 0.84, 0.6), get_instance_id())     # yığın açılınca kendi kutusu


func barrels(p: Vector3) -> void:
	for i in rng.randi_range(2, 3):
		barrel(p + Vector3(-0.4 + i * 0.66, 0, rng.randf_range(0.0, 0.3)))
	if rng.randf() < 0.4:
		barrel(p + Vector3(0.2, 0, 1.0), true)
		solid(Vector3(0.85, 0.6, 0.85), p + Vector3(0.2, 0.3, 1.0))
	solid(Vector3(1.8, 0.9, 0.9), p + Vector3(0.2, 0.45, 0.35))


func amphora(p: Vector3, tilt := 0.0) -> void:
	var c := _pick(CLAY)
	var rot := Vector3(tilt, 0, 0)
	if Mutfak.acik():      # (toplar ve çubuklardı) çarktan çıkma, kulplu, ayağı üstünde duran amfora
		if not _sessiz:
			var kk := 0.94 + 0.14 * fposmod(p.x * 3.7 + p.z * 1.9, 1.0)
			_amforalar.append([_frame * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(tilt)) * Basis(Vector3.UP, p.x * 5.0 + p.z * 3.0) * Basis.from_scale(Vector3(kk, kk * 1.04, kk)), p), c])
		return
	ball(0.22, p + Vector3(0, 0.42, 0), c, Vector3(1, 1.5, 1))
	cyl(0.08, 0.26, p + Vector3(0, 0.86, 0), c, rot, 7, 0.8)
	cyl(0.11, 0.05, p + Vector3(0, 0.99, 0), c.darkened(0.1), rot, 7)
	for s in [-1, 1]:
		box(Vector3(0.03, 0.2, 0.05), p + Vector3(s * 0.12, 0.84, 0), c.darkened(0.1), Vector3(0, 0, s * 25))


func amphorae(p: Vector3) -> void:
	for i in rng.randi_range(2, 4):
		var dz := rng.randf_range(0.0, 0.25)
		amphora(p + Vector3(-0.5 + i * 0.42, 0, dz), -11.0 - dz * 26.0)      # sivri dip kendi başına durmaz: duvara (−z) yaslı
	solid(Vector3(1.6, 0.9, 0.6), p + Vector3(0.1, 0.45, 0.15))


## Hazır sebze kasası düz renkliydi, biri turuncu havuç doluydu (turuncusu 17. yüzyıl işi): yerine elma ya da soğan sepeti
func _kasa(ad: String, p: Vector3, yaw_deg: float) -> void:
	if not Mutfak.acik():
		model(ad, p, yaw_deg)
	elif not _sessiz:
		_sepetler.append([_frame * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), p), FRUIT[0] if ad == "FarmCrate_Apple" else FRUIT[5]])


func basket(p: Vector3, fill := Color.TRANSPARENT) -> void:
	if Kit.has_props() and fill.a == 0.0 and rng.randf() < 0.5:
		var elma := rng.randf() < 0.6
		_kasa("FarmCrate_Apple" if elma else "FarmCrate_Carrot", p, rng.randf_range(-20, 20))
		return
	var f := fill if fill.a > 0.0 else _pick(FRUIT)
	if Mutfak.acik():      # örgü sepet, içinde saplı meyveler (silindir ve toplardı): build()'de toplu çizilir
		for k in 6:
			rng.randf()      # rastgele sıra eskisi gibi
		if not _sessiz:
			_sepetler.append([_frame * Transform3D(Basis(Vector3.UP, p.x * 3.0 + p.z), p), f])
		return
	cyl(0.28, 0.3, p + Vector3(0, 0.15, 0), Color("b8904a"), Vector3.ZERO, 9, 1.15)
	cyl(0.33, 0.04, p + Vector3(0, 0.3, 0), Color("9a7438"), Vector3.ZERO, 9)
	for k in 6:
		var a := k * TAU / 6.0 + rng.randf()
		ball(0.08, p + Vector3(cos(a) * 0.15, 0.33 + (k % 2) * 0.04, sin(a) * 0.15), f)
	ball(0.08, p + Vector3(0, 0.4, 0), f.lightened(0.1))


func sack(p: Vector3) -> void:
	if Kit.has_props():
		model("Bag", p, rng.randf_range(0, 360), Vector3.ONE * rng.randf_range(0.8, 0.95))
		return
	var c := Color("c8b48a").darkened(rng.randf_range(0.0, 0.2))
	ball(0.3, p + Vector3(0, 0.3, 0), c, Vector3(1, 1.1, 0.85))
	cyl(0.1, 0.14, p + Vector3(0, 0.66, 0), c, Vector3.ZERO, 6, 0.6)
	cyl(0.07, 0.04, p + Vector3(0, 0.6, 0), Color("5a4028"), Vector3.ZERO, 6)


func sacks(p: Vector3) -> void:
	for i in rng.randi_range(2, 4):
		sack(p + Vector3(-0.5 + i * 0.45, 0, rng.randf_range(0.0, 0.3)))
	solid(Vector3(1.6, 0.8, 0.8), p + Vector3(0.2, 0.4, 0.3))


func bench(p: Vector3) -> void:
	if Kit.has_props():
		model("Bench", p + Vector3(0, 0, 0.25), 0.0, Vector3(1.6 / 2.78, 0.9, 0.85))
		solid(Vector3(1.6, 0.5, 0.45), p + Vector3(0, 0.25, 0.25))
		return
	var w := _pick(WOOD)
	box(Vector3(1.6, 0.08, 0.4), p + Vector3(0, 0.45, 0.25), w)
	for s in [-0.65, 0.65]:
		box(Vector3(0.08, 0.45, 0.35), p + Vector3(s, 0.22, 0.25), w.darkened(0.2))
	solid(Vector3(1.6, 0.5, 0.45), p + Vector3(0, 0.25, 0.25))


func cart(p: Vector3) -> void:
	if Kit.has_props() and rng.randf() < 0.5:
		# Seyyar satıcı arabası (tenteli), üstünde meyve kasaları
		model("Stall_Cart_Empty#" + _pick(CLOTH).to_html(false), p, 90.0)
		for k in 2:
			_kasa(["FarmCrate_Apple", "FarmCrate_Carrot"][rng.randi() % 2], p + Vector3(0, 0.95, -0.45 + k * 0.8), 90.0 + rng.randf_range(-6, 6))
		solid(Vector3(1.2, 1.1, 3.0), p + Vector3(0, 0.55, 0))
		return
	var w := _pick(WOOD)
	# G26b: ordugâhta `kagni2` gerçek ölçüde (×0,85: 2,1 × 1,1 × 3,8 m, ok +z; eski arabanın boyu); ilkel araba ve yükü sessiz
	# (rng sırası aynı akar), çarpışma kutusu tekerlekleri de kapsar
	var gk := kagni and gmodel("kagni2", p + Vector3(0, 0, 0.85), 0.0, GModel.gercek_hedef("kagni2", {"kat": "ahsap", "carpan": 0.85}))
	_sessiz = gk
	# TUR-13: öküz arabası (kutu kasa + çubuk bacak yerine): tahta döşemeli kasa, parmaklıklı yanlar, iki gerçek tekerlek
	# (yuvarlak ispit, 8 parmak, göbek), dingil ve takozlar, öne uzanıp ucu yere inen ok ve ucunda yerde duran boyunduruk.
	# Kasanın üstü (yük düzlemi) eskisi gibi y 0,76; çarpışma kutusu ve rng sırası aynı.
	var wk := w.darkened(0.15)
	for i in 5:
		box(Vector3(0.225, 0.06, 2.0), p + Vector3(-0.48 + i * 0.24, 0.73, 0), w if i % 2 == 0 else w.darkened(0.06))
	for sz in [-0.9, 0.9]:
		box(Vector3(1.24, 0.1, 0.1), p + Vector3(0, 0.65, sz), wk)          # kasa altı kirişleri (enine)
	for s in [-0.6, 0.6]:
		box(Vector3(0.08, 0.1, 2.06), p + Vector3(s, 0.66, 0), wk)            # boyuna kiriş (kasa kenarı)
		box(Vector3(0.06, 0.06, 2.0), p + Vector3(s, 1.08, 0), wk)            # üst parmaklık kalası
		for k in 7:
			cyl(0.024, 0.32, p + Vector3(s, 0.92, -0.93 + k * 0.31), w.darkened(0.1), Vector3.ZERO, 5)
	box(Vector3(1.2, 0.3, 0.05), p + Vector3(0, 0.91, -0.99), wk)            # arka tahta
	# dingil ve takozları (kasa altında, tekerlek göbeklerine)
	cyl(0.05, 1.56, p + Vector3(0, 0.45, -0.2), Color("4a3a2a"), Vector3(0, 0, 90), 6)
	for s in [-0.42, 0.42]:
		box(Vector3(0.12, 0.16, 0.16), p + Vector3(s, 0.54, -0.2), wk)
	# tekerlekler: yarıçap 0,45 (alt ucu zeminde), 12 parça ispit, 8 parmak, göbek, demir çember
	var R := 0.45
	for s in [-1.0, 1.0]:
		var c := p + Vector3(s * 0.74, R, -0.2)
		for k in 12:
			var a := TAU * k / 12.0
			box(Vector3(0.07, 0.07, 2.0 * PI * (R - 0.035) / 12.0 * 1.06), c + Vector3(0, cos(a), sin(a)) * (R - 0.035), w.darkened(0.3), Vector3(rad_to_deg(a), 0, 0))
			box(Vector3(0.075, 0.016, 2.0 * PI * R / 12.0 * 1.04), c + Vector3(0, cos(a), sin(a)) * (R - 0.004), Color("3a3634"), Vector3(rad_to_deg(a), 0, 0))
		for k in 8:
			var a := TAU * (k + 0.5) / 8.0
			box(Vector3(0.035, R - 0.1, 0.035), c + Vector3(0, cos(a), sin(a)) * (R * 0.5 + 0.02), w.darkened(0.2), Vector3(rad_to_deg(a), 0, 0))
		cyl(0.085, 0.16, c, w.darkened(0.35), Vector3(0, 0, 90), 8)
		cyl(0.03, 0.2, c + Vector3(s * 0.02, 0, 0), Color("3a3634"), Vector3(0, 0, 90), 6)
	# ok (ön traversin ortasından) ucu yerde; ucunda yerde yatan boyunduruk ve iki kavisli boyun yayı
	var ok_bas := p + Vector3(0, 0.66, 1.05)
	var ok_uc := p + Vector3(0, 0.06, 2.75)
	var ok_d := ok_uc - ok_bas
	var ok_a := rad_to_deg(atan2(-ok_d.y, ok_d.z))
	box(Vector3(1.24, 0.08, 0.08), p + Vector3(0, 0.66, 1.02), wk)              # ön travers (okun bağlandığı)
	box(Vector3(0.09, 0.09, ok_d.length()), (ok_bas + ok_uc) * 0.5, wk, Vector3(ok_a, 0, 0))
	# G30b (KUTU YASAĞI): yerdeki boyunduruk yuvarlak kiriş (yere yatık), boyun yayları yuvarlak çubuk parçaları
	cyl(0.05, 1.3, ok_uc + Vector3(0, 0.0, 0.08), wk.darkened(0.1), Vector3(0, 0, 90), 7)
	for s in [-0.36, 0.36]:
		for k in 4:
			var a := PI * (k + 0.5) / 4.0
			cyl(0.018, 0.14, ok_uc + Vector3(s + cos(a) * 0.17, 0.045 + sin(a) * 0.17, 0.08), wk.darkened(0.2), Vector3(0, 0, rad_to_deg(a)), 5)
	var load := rng.randi() % 3
	if load == 2 and Mutfak.acik():      # kabuklu odun istifi (döşemede aralıklı duran üç altıgen prizmaydı)
		if not gk:
			var th := int(absf(p.x) * 7.0 + absf(p.z) * 3.0) + 5
			_isler.append([_frame * Transform3D(Basis(), p + Vector3(0, 0.76, 0)), func(n: Node3D) -> void: Mutfak.odun_istifi(n, Vector3(1.06, 0.42, 1.5), th)])
		load = 3
	for k in (3 if load < 3 else 0):
		match load:
			0:
				sack(p + Vector3(-0.3 + k * 0.3, 0.76, -0.4 + (k % 2) * 0.6))
			1:
				var kr := _pick(WOOD)
				var ky := p + Vector3(-0.3 + k * 0.3, 0.76, -0.4 + (k % 2) * 0.6)
				if Kit.has_props():
					if not gk:
						model("Crate_Wooden", ky + Vector3(0, 0.019, 0), k * 7.0 - 5.0, Vector3.ONE * 0.36)
				else:
					box(Vector3(0.4, 0.4, 0.4), ky + Vector3(0, 0.2, 0), kr)
			_:
				cyl(0.12, 1.0, p + Vector3(-0.3 + k * 0.3, 0.9, 0), Color("8a6440"), Vector3(90, 0, 0), 6)
	_sessiz = false
	solid(Vector3(2.0 if gk else 1.4, 1.1, 2.2), p + Vector3(0, 0.55, 0))
	# Öne uzanıp yere inen ok ve ucundaki boyunduruk (kağnı modelinde boyunduruk yok): içlerinden yürünmesin
	solid(Vector3(0.24, 0.66, 0.85), p + Vector3(0, 0.33, 1.52))
	solid(Vector3(0.24, 0.36, 0.8), p + Vector3(0, 0.18, 2.34))
	if not gk:
		solid(Vector3(1.35, 0.26, 0.28), p + Vector3(0, 0.13, 2.83))


func well(p: Vector3) -> void:
	_pick(STONE)      # rastgele sıra aynı kalsın
	# ASCI 44: düz silindir bilezik yerine şaşırtmalı üç sıra kesme taş, aşınmış bilezik, çıkrık, ip ve kova.
	# Kendi rastgelesi: çağıranın dizilimi değişmesin
	var r := RandomNumberGenerator.new()
	r.seed = hash(p.snapped(Vector3.ONE * 0.01))
	# Ağız: 44b avlusuyla ortak parça (şaşırtmalı kutu taşlar, içinde siyah disk vardı): kaba yontu taş, ip oluğu, yosun, içi derin
	_isler.append([_frame * Transform3D(Basis(), p), load("res://scripts/level/kuyu_agzi.gd").kur.bind(4401 + posmod(hash(p.snapped(Vector3.ONE * 0.01)), 3), {"R": 0.92, "r": 0.7, "h": 0.87})])
	for sx: float in [-0.8, 0.8]:
		box(Vector3(0.13, 1.75, 0.13), p + Vector3(sx, 1.72, 0), Color("6b4a2e").darkened(r.randf() * 0.12))
		for sz: float in [-1.0, 1.0]:
			box(Vector3(0.07, 0.62, 0.07), p + Vector3(sx, 2.42, sz * 0.24), Color("5e4128"), Vector3(sz * 42.0, 0, 0))
	# çıkrık: tambur, sarılı ip, çevirme kolu
	cyl(0.045, 1.9, p + Vector3(0.05, 1.95, 0), Color("4a3220"), Vector3(0, 0, 90), 12)
	cyl(0.1, 0.9, p + Vector3(0, 1.95, 0), Color("6e4e30"), Vector3(0, 0, 90), 14)
	for k in 9:
		cyl(0.116, 0.034, p + Vector3(0.02 + k * 0.034, 1.95, 0), Color("a08a62").darkened(0.12 * (k % 2)), Vector3(0, 0, 90), 14)
	box(Vector3(0.05, 0.36, 0.05), p + Vector3(1.0, 1.8, 0.0), Color("4a3220"))
	cyl(0.025, 0.24, p + Vector3(1.12, 1.64, 0), Color("6b4a2e"), Vector3(0, 0, 90), 10)
	cyl(0.012, 0.74, p + Vector3(0.18, 1.56, 0.11), Color("a08a62"), Vector3.ZERO, 8)
	# kova: ip ucunda, bilezik üstünde
	cyl(0.15, 0.26, p + Vector3(0.18, 1.0, 0.11), Color("6b4a2e"), Vector3.ZERO, 16, 1.12)
	cyl(0.146, 0.012, p + Vector3(0.18, 1.12, 0.11), Color("2a3a42"), Vector3.ZERO, 16)
	for y: float in [0.92, 1.07]:
		cyl(0.162, 0.022, p + Vector3(0.18, y, 0.11), Color("3a3532"), Vector3.ZERO, 16)
	for sx: float in [-1.0, 1.0]:
		cyl(0.007, 0.2, p + Vector3(0.18 + sx * 0.075, 1.19, 0.11), Color("3a3532"), Vector3(0, 0, sx * 48.0), 6)
	# çatı: iki eğimli yüz, kiremit sıraları
	box(Vector3(1.95, 0.1, 0.1), p + Vector3(0, 2.6, 0), Color("5e4128"))
	for sz: float in [-1.0, 1.0]:
		box(Vector3(2.05, 0.04, 0.8), p + Vector3(0, 2.76, sz * 0.33), Color("5e4128"), Vector3(sz * 34.0, 0, 0))
		for k in 13:
			cyl(0.085, 0.84, p + Vector3(-0.98 + k * 0.163, 2.81, sz * 0.34), Color("94614a").lerp(Color("70503f"), r.randf()), Vector3(sz * 34.0 + 90.0, 0, 0), 8)
	cyl(0.09, 2.1, p + Vector3(0, 3.03, 0), Color("7d5342"), Vector3(0, 0, 90), 10)
	solid(Vector3(1.9, 1.0, 1.9), p + Vector3(0, 0.5, 0))


func trough(p: Vector3) -> void:
	var s := _pick(STONE)
	if Mutfak.acik():
		_yalaklar.append(_frame * Transform3D(Basis(), p + Vector3(0, 0, 0.3)))      # ASCI 44: oyma kütük / taş tekne
	else:
		box(Vector3(1.8, 0.5, 0.6), p + Vector3(0, 0.25, 0.3), s)
		box(Vector3(1.6, 0.02, 0.44), p + Vector3(0, 0.46, 0.3), Color("4a7a9a"))
	solid(Vector3(1.8, 0.5, 0.6), p + Vector3(0, 0.25, 0.3))


func firewood(p: Vector3) -> void:
	# G26b (G26 denetimi "turuncu mercan kütük"): dokunun turuncusu soldurulur, odun tonuna çekilir
	if Mutfak.acik():      # kabuklu, kesik ağızlı gerçek kütük istifi (hazır model kil külçesi gibi okunuyordu)
		var th := posmod(hash(Vector3i((p * 10.0).round())), 5)
		var derin := 0.95 if kagni else 0.44      # sokakta kısa yarılmış odun, duvara dayalı (0,95 m'lik yığın kaldırımdan yola taşıyor, ucu boşta duruyordu)
		_isler.append([_frame * Transform3D(Basis(), p + Vector3(0, 0, derin * 0.5 + 0.03 if not kagni else 0.3)), func(n: Node3D) -> void: Mutfak.odun_istifi(n, Vector3(1.15, 0.72, derin), th)])
		_sessiz = true
	else:
		_sessiz = gmodel("ordugah_odun_yigini", p + Vector3(0, 0, 0.3), 0.0, {"ayak": Vector2(1.15, 0.95), "boy": 0.75, "kat": "ahsap",
			"doygunluk": 0.35, "ton": Color(0.78, 0.68, 0.58)})
	for row in 3:
		for k in 5 - row:
			cyl(0.1, 1.1, p + Vector3(-0.4 + k * 0.2 + row * 0.1, 0.1 + row * 0.18, 0.3), Color("7a5a3a").darkened(rng.randf() * 0.2), Vector3(90, rng.randf_range(-6, 6), 0), 6)
	box(Vector3(0.9, 0.06, 0.06), p + Vector3(0, 0.3, 0.86), Color("6b4a2e"))
	_sessiz = false
	if Mutfak.acik() and not kagni:
		solid(Vector3(1.15, 0.6, 0.48), p + Vector3(0, 0.3, 0.25))
	else:
		solid(Vector3(1.1, 0.6, 1.1), p + Vector3(0, 0.3, 0.3))


func pot_plant(p: Vector3, big := false) -> void:
	var s := 1.6 if big else 1.0
	# toprak çömlekte gerçek çiçek (yaban gülü, papatya, kekik); model yoksa eski top yığını
	var onceki := _sessiz
	var sec := posmod(hash(Vector3i((p * 10.0).round())), 12)
	var yol: String = GModel.yol(["ortu_yabani_gul", "ortu_papatya_kumesi", "ortu_kekik_calisi"][sec % 3]).trim_prefix("res://assets/models/g/").trim_suffix(".glb")
	if esya_c("esya_toprak_comlek", p, Vector3(0.4, 0.33, 0.4) * s) and esya_c(yol, p + Vector3(0, 0.26 * s, 0), Vector3(0.52, 0.46, 0.52) * s, Basis(Vector3.UP, sec * 0.52), {"doygunluk": 0.75}):
		if sec % 3 < 2:      # çiçeklerin altı boş kalmasın: çömleğin ağzını dolduran yaprak
			esya_c(GModel.yol("ortu_kekik_calisi").trim_prefix("res://assets/models/g/").trim_suffix(".glb"), p + Vector3(0, 0.24 * s, 0), Vector3(0.44, 0.3, 0.44) * s, Basis.IDENTITY, {"doygunluk": 0.75})
		_sessiz = true
	cyl(0.16 * s, 0.28 * s, p + Vector3(0, 0.14 * s, 0), _pick(CLAY), Vector3.ZERO, 8, 1.25)
	ball(0.22 * s, p + Vector3(0, 0.38 * s, 0), Color("4a7a3a").darkened(rng.randf() * 0.2), Vector3(1, 0.9, 1))
	if rng.randf() < 0.6:
		var fc: Color = [Color("d83a4a"), Color("f0d040"), Color("f0f0f0"), Color("c86ad8")][rng.randi() % 4]
		for k in 3:
			ball(0.05 * s, p + Vector3(-0.1 + k * 0.1, 0.52 * s, 0.1 * s), fc)
	_sessiz = onceki


func pots(p: Vector3) -> void:
	for i in rng.randi_range(2, 3):
		pot_plant(p + Vector3(-0.4 + i * 0.45, 0, 0.2), i == 0)


## Duvara yaslı sundurma (tente): iki direk, eğimli bez.
func awning(width: float, height: float, color: Color) -> void:
	# ASCI 44: düz levha ve asılı kutucuklardı; sarkan, kenarı dilimli bez (iki tonlu yollu)
	for y in 2:
		_add("tente:%d" % y, _xf(Vector3(0, height, 0), Vector3(width, 1.0, 1.0)), color if y == 0 else color.darkened(0.16))
	cyl(0.028, width + 0.12, Vector3(0, height + 0.17, 0.03), Color("5a3a22"), Vector3(0, 0, 90), 6)
	cyl(0.028, width + 0.12, Vector3(0, height - 0.17, 1.22), Color("5a3a22"), Vector3(0, 0, 90), 6)
	for s in [-1, 1]:
		cyl(0.035, height - 0.15, Vector3(s * (width / 2.0 - 0.1), (height - 0.15) / 2.0, 1.2), Color("5a3a22"), Vector3.ZERO, 5)


## Asma çardağı: p dipte orta; w enine (x), l uzunluk (z), h tavan. Direkler, kafes, eğri gövde, yaprak örtüsü, salkımlar. (Çarpışmasız)
func asma(p: Vector3, w: float, l: float, h: float, direk := true) -> void:
	var ag := Color("6a4a30")
	if direk:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				cyl(0.05, h, p + Vector3(sx * w * 0.5, h * 0.5, sz * l * 0.46), ag, Vector3.ZERO, 6)
	for sx: float in [-1.0, 1.0]:
		cyl(0.045, l, p + Vector3(sx * w * 0.5, h, 0), ag.darkened(0.1), Vector3(90, 0, 0), 6)
	for k in int(l / 0.45) + 1:
		cyl(0.028, w + 0.3, p + Vector3(0, h + 0.06, -l * 0.5 + 0.1 + k * 0.45), ag.lightened(0.05), Vector3(0, 0, 90), 6)
	var g := p + Vector3(-w * 0.42, 0, -l * 0.4)
	for k in 5:                                    # burulan gövde
		cyl(0.055 - k * 0.006, h * 0.24, g + Vector3(sin(k * 1.7) * 0.05, h * (0.1 + 0.2 * k), cos(k * 1.3) * 0.05), Color("5a4434"), Vector3(sin(k * 2.1) * 12.0, k * 40.0, cos(k * 1.9) * 12.0), 8, 0.85)
	for k in int(w * l * 8.0):
		var q := p + Vector3(rng.randf_range(-0.55, 0.55) * w, h + rng.randf_range(0.03, 0.16), rng.randf_range(-0.52, 0.52) * l)
		if rng.randf() < 0.22:
			q = p + Vector3((0.5 if rng.randf() < 0.5 else -0.5) * w, h - rng.randf_range(0.05, 0.4), rng.randf_range(-0.5, 0.5) * l)
		ball(rng.randf_range(0.17, 0.27), q, Color("4e7434").lightened(rng.randf() * 0.12).darkened(rng.randf() * 0.12), Vector3(1.15, 0.6, 1.15), 6)
	for k in int(w * l * 1.6):
		var q := p + Vector3(rng.randf_range(-0.42, 0.42) * w, h - 0.04, rng.randf_range(-0.42, 0.42) * l)
		for t in 9:
			var u := t / 9.0
			ball(0.024, q + Vector3(rng.randf_range(-0.045, 0.045) * (1.0 - u), -u * 0.17, rng.randf_range(-0.045, 0.045) * (1.0 - u)), Color("54284e").lightened(rng.randf() * 0.1), Vector3.ONE, 5)


## Duvarda sarmaşık.
func ivy(width: float, height: float) -> void:
	for k in int(width * height * 5.0):
		var q := Vector3(rng.randf_range(-width / 2.0, width / 2.0), rng.randf_range(0.2, height) * sqrt(rng.randf()), 0.04)
		ball(rng.randf_range(0.12, 0.24), q, Color("3a6a2e").lightened(rng.randf() * 0.15), Vector3(1, 1, 0.3), 6)


## Duvar kandili (15. yy): duvardan çıkan dövme demir kol, ucundaki kancadan üç zincirle asılı bronz yağ kandili,
## fitilde küçük alev. Cam kutulu fener değil.
func wall_lantern(h := 2.5) -> void:
	var iron := Color("26221e")
	box(Vector3(0.035, 0.035, 0.52), Vector3(0, h + 0.32, 0.26), iron)
	box(Vector3(0.03, 0.3, 0.03), Vector3(0, h + 0.2, 0.1), iron, Vector3(-48, 0, 0))
	ball(0.03, Vector3(0, h + 0.3, 0.52), iron, Vector3(1, 1.4, 1), 5)
	for k in 3:
		var a := k * TAU / 3.0
		cyl(0.005, 0.3, Vector3(cos(a) * 0.045, h + 0.14, 0.52 + sin(a) * 0.045), iron, Vector3(sin(a) * -10, 0, cos(a) * 10), 3)
	ball(0.1, Vector3(0, h - 0.04, 0.52), Color("a8783a"), Vector3(1, 0.42, 1), 8)
	cyl(0.1, 0.02, Vector3(0, h - 0.015, 0.52), Color("8a5e2a"), Vector3.ZERO, 8)
	ball(0.025, Vector3(0, h - 0.1, 0.52), Color("8a5e2a"), Vector3.ONE, 5)
	cyl(0.012, 0.03, Vector3(0, h + 0.005, 0.52), Color("3a3028"), Vector3.ZERO, 5)      # fitil
	if not _sessiz:
		_kandiller.append([_frame * Vector3(0, h + 0.01, 0.52), false])


const STALL_TOP := 0.95   # Stall_Empty tezgâh yüzeyi (m); render ile ayarlandı

## Pazar tezgâhı: masa, mallar, dört direk, tente.
func stall(p: Vector3, color: Color) -> void:
	var w := _pick(WOOD)
	if Mutfak.acik() and GModel.var_mi("ordugah_tezgah") and EsyaModel.var_mi("esya_sepet"):
		var tur: String = ["meyve", "sebze", "ekmek", "balik", "kap"][rng.randi() % 5]
		var tohum := rng.randi() % 1000
		_isler.append([_frame * Transform3D(Basis(), p + Vector3(0, 0, 0.5)), Mutfak.tezgah_kur.bind(color, tur, tohum)])
		solid(Vector3(2.0, 1.0, 1.0), p + Vector3(0, 0.5, 0.5))
		return
	if Kit.has_props():
		# Hazır tezgâh (tenteli, raflı), üstünde mallar
		model("Stall_Empty#" + color.to_html(false), p + Vector3(0, 0, 0.5), 0.0, Vector3(1.1, 1.0, 1.05))
		for k in 3:
			var q := p + Vector3(-0.6 + k * 0.6, STALL_TOP, 0.62)
			match k:
				0:
					model("FarmCrate_Apple", q, rng.randf_range(-8, 8), Vector3.ONE * 0.75)
				1:
					for f in 5:
						food(Kit.FRUIT[rng.randi() % Kit.FRUIT.size()], q + Vector3(-0.2 + f * 0.1, 0, rng.randf_range(-0.1, 0.1)), _pick(FRUIT), rng.randf() * TAU)
				2:
					model("FarmCrate_Carrot", q, rng.randf_range(-8, 8), Vector3.ONE * 0.75)
		solid(Vector3(2.0, 1.0, 1.0), p + Vector3(0, 0.5, 0.5))
		return
	box(Vector3(2.0, 0.85, 0.9), p + Vector3(0, 0.42, 0.5), w)
	for k in 8:
		var kind := k % 3
		var q := p + Vector3(-0.8 + k * 0.23, 0.9, 0.5 + ((k % 2) - 0.5) * 0.3)
		if kind == 0:
			basket(q - Vector3(0, 0.04, 0))
		elif kind == 1:
			food(Kit.FRUIT[rng.randi() % Kit.FRUIT.size()], q, _pick(FRUIT), rng.randf() * TAU)
		else:
			box(Vector3(0.18, 0.12, 0.18), q + Vector3(0, 0.06, 0), _pick(CLOTH))
	for c in 4:
		cyl(0.04, 2.3, p + Vector3(-0.95 + (c % 2) * 1.9, 1.15, 0.05 + (c / 2) * 1.0), Color("4a3020"), Vector3.ZERO, 5)
	box(Vector3(2.3, 0.05, 1.5), p + Vector3(0, 2.3, 0.55), color, Vector3(-10, 0, 0))
	solid(Vector3(2.0, 1.0, 1.0), p + Vector3(0, 0.5, 0.5))


func rubble(p: Vector3) -> void:
	for k in rng.randi_range(4, 8):
		var q := p + Vector3(rng.randf_range(-0.7, 0.7), 0.1, rng.randf_range(0.0, 0.7))
		ball(rng.randf_range(0.12, 0.3), q, _pick(STONE), Vector3(1, rng.randf_range(0.5, 0.9), 1.2), 6)
	solid(Vector3(1.4, 0.5, 1.0), p + Vector3(0, 0.25, 0.35))


## Halat kangalı: gerçek sarım, bükümlü ip dokusu (üst üste dört düz silindirdi)
func rope_coil(p: Vector3) -> void:
	if Mutfak.acik():
		if not _sessiz:
			_isler.append([_frame * Transform3D(Basis(Vector3.UP, p.x * 2.0), p), func(n: Node3D) -> void:
				load("res://scripts/level/donanma.gd").kangal(n, Vector3.ZERO, 0.29, 4, 0.032)])
		return
	for k in 4:
		cyl(0.3 - k * 0.04, 0.06, p + Vector3(0, 0.03 + k * 0.06, 0), Color("c8a868").darkened(k * 0.05), Vector3.ZERO, 10)


func fish_basket(p: Vector3) -> void:
	if Mutfak.acik():      # örgü sepette yan yana balıklar (düz kutuydu)
		for k in (3 if Kit.has_food() else 5):
			rng.randf()      # rastgele sıra eskisi gibi
		if not _sessiz:
			_isler.append([_frame * Transform3D(Basis(), p), load("res://scripts/level/donanma.gd").balik_sepeti.bind(Vector3.ZERO, int(absf(p.x) * 7.0) + 1)])
		return
	box(Vector3(0.7, 0.25, 0.5), p + Vector3(0, 0.12, 0), Color("b8904a"))
	if Kit.has_food():
		for k in 3:
			food("Fish", p + Vector3(-0.1 + k * 0.1, 0.25, -0.12 + k * 0.12), Color.WHITE, rng.randf_range(-0.3, 0.3))
		return
	for k in 5:
		ball(0.07, p + Vector3(-0.25 + k * 0.12, 0.27, rng.randf_range(-0.1, 0.1)), Color("a8b8c8"), Vector3(2.2, 0.8, 1))


## Balıkçı ağı yığını: gözenekli ağ kıvrımları, mantarlar (yassı toplardı)
func net(p: Vector3) -> void:
	if Mutfak.acik():
		var th := 1
		for k in 20:
			th += int(rng.randf() * 3.0)      # rastgele sıra eskisi gibi (20 çekiliş)
		if not _sessiz:
			_isler.append([_frame * Transform3D(Basis(), p + Vector3(0, 0, 0.25)), load("res://scripts/level/donanma.gd").ag_yigini.bind(Vector3.ZERO, Vector3(1.35, 0.34, 0.95), th)])
		return
	for k in 6:
		ball(0.35, p + Vector3(rng.randf_range(-0.4, 0.4), 0.08, rng.randf_range(0.0, 0.5)), Color("8a7a5a"), Vector3(1.2, 0.25, 1.0), 6)
	for k in 4:
		ball(0.05, p + Vector3(rng.randf_range(-0.4, 0.4), 0.15, rng.randf_range(0.0, 0.5)), Color("e8702a"))


## İskele babası: yontma taş, boynunda dolanmış halat (iki düz silindirdi; dökme demir baba o yılda yok)
func bollard(p: Vector3) -> void:
	if Mutfak.acik():
		var a := p.z * 1.7 + p.x
		if not _sessiz:
			_babalar.append(_frame * Transform3D(Basis(Vector3.UP, a), p))
		return
	cyl(0.2, 0.6, p + Vector3(0, 0.3, 0), Color("4a4040"), Vector3.ZERO, 8)
	cyl(0.26, 0.08, p + Vector3(0, 0.62, 0), Color("3a3232"), Vector3.ZERO, 8)


## Dövme demir çapa (üç kutuydu): yay kollar, tırnaklar, ağaç çipo, halka
func anchor(p: Vector3) -> void:
	if Mutfak.acik():
		if not _sessiz:
			_isler.append([_frame * Transform3D(Basis(), p + Vector3(0, -0.03, 0.4)), func(n: Node3D) -> void:
				var kiyi: GDScript = load("res://scripts/level/donanma.gd")
				var ag: RefCounted = kiyi.Gemi.Ag.new()
				kiyi.capa(ag, Transform3D.IDENTITY, 0.86)
				kiyi.Gemi._koy(n, ag, kiyi.Gemi._iki_yuz(), "Capa")])
		return
	var c := Color("3a3a3e")
	box(Vector3(0.1, 1.3, 0.1), p + Vector3(0, 0.1, 0.4), c, Vector3(-80, 0, 0))
	box(Vector3(0.9, 0.1, 0.1), p + Vector3(0, 0.1, 1.0), c)
	for s in [-1, 1]:
		box(Vector3(0.1, 0.4, 0.1), p + Vector3(s * 0.45, 0.2, 1.0), c, Vector3(0, 0, s * -30))
	cyl(0.14, 0.05, p + Vector3(0, 0.12, -0.25), c, Vector3(90, 0, 0), 8)


func spear_rack(p: Vector3) -> void:
	var w := _pick(WOOD)
	if Mutfak.acik():
		for s: float in [-0.7, 0.7]:
			cyl(0.045, 1.2, p + Vector3(s, 0.6, 0.3), w, Vector3.ZERO, 5)
		for y: float in [0.42, 1.1]:
			cyl(0.036, 1.6, p + Vector3(0, y, 0.3), w, Vector3(0, 0, 90), 5)
	else:
		for s in [-0.7, 0.7]:
			box(Vector3(0.08, 1.2, 0.08), p + Vector3(s, 0.6, 0.3), w)
		box(Vector3(1.5, 0.08, 0.08), p + Vector3(0, 1.1, 0.3), w)
	for k in 6:
		var x := -0.55 + k * 0.22
		if esya_c("silah_mizrak", p + Vector3(x, 0, 0.4), Vector3(0.075, 2.3 + 0.08 * (k % 3), 0.075), Basis(Vector3.RIGHT, -0.14)):
			continue
		cyl(0.02, 2.2, p + Vector3(x, 1.1, 0.22), Color("8a6a40"), Vector3(-8, 0, 0), 4)
		prism(Vector3(0.06, 0.18, 0.02), p + Vector3(x, 2.25, 0.07), Color("c8c8d0"))
	solid(Vector3(1.6, 1.2, 0.5), p + Vector3(0, 0.6, 0.3))


## Bizans kalkanları (yaprak biçimli, 0,95 m): alçak sırığa yaslanır, uçları yerde. Modelin önü +X. sirik false: duvara yaslı.
func shields_biz(p: Vector3, n := 4, sirik := true) -> void:
	if sirik:
		for sx: float in [-1.0, 1.0]:
			var x := sx * (0.26 * (n - 1) + 0.42)
			for sz: float in [-1.0, 1.0]:
				cyl(0.028, 0.98, p + Vector3(x, 0.44, sz * 0.15), Color("5a4028"), Vector3(-sz * 20.0, 0, 0), 7)
		cyl(0.026, 0.52 * (n - 1) + 1.05, p + Vector3(0, 0.78, 0), Color("6a4a2e"), Vector3(0, 0, 90), 7)
	for k in n:
		var q := p + Vector3((k - (n - 1) * 0.5) * 0.52, 0.0, 0.36 + 0.03 * (k % 2))
		if not esya_c("silah/silah_bizans_kalkan", q, Vector3(0.32, 0.95, 0.62), Basis(Vector3.UP, 0.12 * sin(k * 2.3)) * Basis(Vector3.RIGHT, -0.3) * Basis(Vector3.UP, -PI * 0.5), {"duz": true}):
			cyl(0.36, 0.06, q + Vector3(0, 0.38, -0.1), Color("6a2a24"), Vector3(75, 0, 0), 14)


## Osmanlı kalkanları: sirik true ise arkalarında çatal ayaklı sırık (kalkan tek başına eğik durmaz); false: duvara yaslı
func shields(p: Vector3, sirik := true) -> void:
	if sirik:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				cyl(0.028, 0.74, p + Vector3(0.13 + sx * 1.0, 0.33, -0.03 + sz * 0.12), Color("5a4028"), Vector3(-sz * 20.0, 0, 0), 7)
		cyl(0.026, 2.2, p + Vector3(0.13, 0.58, -0.03), Color("6a4a2e"), Vector3(0, 0, 90), 7)
		solid(Vector3(2.15, 0.75, 0.55), p + Vector3(0.13, 0.375, 0.1))
	for k in 4:
		# ASCI 44: boyalı düz disk yerine yayaya dayalı söğüt örgü, tunç göbekli kalkan
		if esya_c("silah/silah_kalkan_osm2", p + Vector3(-0.5 + k * 0.42, 0.0, 0.2 + 0.05 * (k % 2)), Vector3(0.15, 0.7, 0.7), Basis(Vector3.RIGHT, -0.28) * Basis(Vector3.UP, -PI * 0.5), {"duz": true, "ton": [Color(0.72, 0.5, 0.46), Color(0.6, 0.56, 0.5)][k % 2]}):
			continue
		var c: Color = [Color("b3262d"), Color("2f5fa8"), Color("3a6b3a"), Color("d8b040")][k]
		cyl(0.36, 0.06, p + Vector3(-0.5 + k * 0.34, 0.38, 0.12), c, Vector3(75, 0, 0), 12)
		cyl(0.1, 0.08, p + Vector3(-0.5 + k * 0.34, 0.4, 0.16), Color("c8a040"), Vector3(75, 0, 0), 8)


## Ot yığını (kır yığını): balya yok (1453); ortasında sırık, yayvan dip, sivri tepe; yanında yem çuvalları.
func hay(p: Vector3) -> void:
	var c := Color("b8a060").lerp(Color("a89458"), rng.randf())
	# G26b: saman yığını `saman_yigini2` gerçek ölçüde (≈1,4 m çap, 0,55 m; neon sarı eski yığının yerine); kutu da onun boyunda
	var gm2 := gmodel("saman_yigini2", p + Vector3(0, 0, 0.45), fposmod(p.x * 37.0 + p.z * 53.0, 360.0), GModel.gercek_hedef("saman_yigini2", {"kat": "bitki", "carpan": 1.15, "ton": Scenery.SAMAN_TON}))
	_sessiz = gm2
	cyl(0.7, 0.55, p + Vector3(0, 0.27, 0.45), c, Vector3.ZERO, 10, 0.86)
	cyl(0.6, 0.75, p + Vector3(0, 0.9, 0.45), c.lightened(0.06), Vector3.ZERO, 10, 0.1)
	cyl(0.025, 0.5, p + Vector3(0, 1.45, 0.45), Color("5a4028"), Vector3.ZERO, 4)
	ball(0.35, p + Vector3(0.55, 0.06, 0.8), c.darkened(0.1), Vector3(1.3, 0.25, 1.0), 6)
	_sessiz = false
	if rng.randf() < 0.6:
		sack(p + Vector3(0.85, 0, 0.1))
	if gm2:
		solid(Vector3(1.3, 0.5, 1.3), p + Vector3(0, 0.25, 0.45))
	else:
		solid(Vector3(1.4, 1.2, 1.4), p + Vector3(0, 0.6, 0.45))


## Cephane sandıkları: demir bantlı, kapaklı; yanında gülle yığını ve ok demeti.
func chests(p: Vector3) -> void:
	for i in rng.randi_range(1, 2):
		var q := p + Vector3(-0.35 + i * 0.8, 0, 0.35)
		var w: Color = _pick(WOOD).darkened(0.15)
		if esya_c("esya_ok_sandigi", q, Vector3(0.72, 0.5, 0.47), Basis(Vector3.UP, 0.12 - 0.2 * i), {"duz": true}):
			continue
		box(Vector3(0.7, 0.45, 0.45), q + Vector3(0, 0.225, 0), w)
		box(Vector3(0.72, 0.06, 0.47), q + Vector3(0, 0.47, 0), w.darkened(0.25))
		for sx in [-0.24, 0.24]:
			box(Vector3(0.04, 0.47, 0.47), q + Vector3(sx, 0.235, 0), Color("3a3634"))
	for k in 4:
		if not esya_c("esya_gulle", p + Vector3(-0.8 + (k % 3) * 0.24, (k / 3) * 0.2, 0.9 + (k / 3) * 0.12), Vector3.ONE * 0.24, Basis(Vector3.UP, k * 1.3)):
			ball(0.12, p + Vector3(-0.8 + (k % 3) * 0.24, 0.12 + (k / 3) * 0.2, 0.9 + (k / 3) * 0.12), Color("3a3a3c"), Vector3.ONE, 6)
	for k in 6:
		cyl(0.012, 0.8, p + Vector3(1.05 + k * 0.025, 0.4, 0.85), Color("8a6a40"), Vector3(0, 0, 10 - k * 4), 3)
	solid(Vector3(2.2, 0.6, 1.1), p + Vector3(0.2, 0.3, 0.55))


## Zırh sehpası: direk ve omuz çıtası; zincir zırh gömleği, sivri miğfer (tolga); yanında kalkan.
func armor_stand(p: Vector3) -> void:
	if Mutfak.acik() and GModel.var_mi("silah_kalkan"):
		_isler.append([_frame * Transform3D(Basis(), p), Mutfak.zirh_askisi.bind(rng.randi_range(1, 2), rng.randi() % 1000)])
		solid(Vector3(2.2, 1.8, 0.8), p + Vector3(0.25, 0.9, 0.4))
		return
	for k in rng.randi_range(1, 2):
		var q := p + Vector3(k * 0.9, 0, 0.35)
		cyl(0.035, 1.55, q + Vector3(0, 0.78, 0), Color("4a3020"), Vector3.ZERO, 5)
		box(Vector3(0.62, 0.05, 0.05), q + Vector3(0, 1.36, 0), Color("4a3020"))
		cyl(0.2, 0.6, q + Vector3(0, 1.06, 0), Color("6e7074"), Vector3.ZERO, 8, 0.85)
		cyl(0.23, 0.14, q + Vector3(0, 0.72, 0), Color("5e6064"), Vector3.ZERO, 8)
		cyl(0.14, 0.3, q + Vector3(0, 1.67, 0), Color("8a8c90"), Vector3.ZERO, 8, 0.05)
		cyl(0.145, 0.05, q + Vector3(0, 1.53, 0), Color("b8963e"), Vector3.ZERO, 8)
	cyl(0.34, 0.05, p + Vector3(-0.55, 0.36, 0.5), _pick(CLOTH).darkened(0.2), Vector3(78, 0, 0), 10)
	ball(0.07, p + Vector3(-0.55, 0.37, 0.54), Color("b8963e"), Vector3(1, 1, 0.5), 6)
	solid(Vector3(2.2, 1.8, 0.8), p + Vector3(0.25, 0.9, 0.4))


## At bağlama hattı: iki kazık arasında gergin ip, ipe bağlı atlar, önlerinde yem ve su teknesi.
func picket(p: Vector3) -> void:
	var n := rng.randi_range(2, 3)
	var span := n * 1.1 + 0.8
	var x0 := -span / 2.0
	for sx in [x0, -x0]:
		# G26b: ordugâhta halkalı at kazığı `ordugah_at_kazigi2` (gerçek 1,3 m)
		if kagni and gmodel("ordugah_at_kazigi2", p + Vector3(sx, 0, 1.2), 90.0, GModel.gercek_hedef("ordugah_at_kazigi2", {"kat": "ahsap"})):
			continue
		cyl(0.06, 1.3, p + Vector3(sx, 0.65, 1.2), Color("5a3a22"), Vector3.ZERO, 5)
	cyl(0.015, span, p + Vector3(0, 1.15, 1.2), Color("8a7a5a"), Vector3(0, 0, 90), 3)
	var cols := [Color("6a4028"), Color("3a2a1e"), Color("c8b8a0"), Color("8a5a38"), Color("2a2622")]
	for k in n:
		horse(p + Vector3(x0 + 0.4 + k * 1.1 + 0.15, 0, -0.2), cols[rng.randi() % cols.size()])
	if Mutfak.acik():
		_yalaklar2.append([_frame * Transform3D(Basis(), p + Vector3(0, 0, 1.75)), Vector3(span * 0.7, 0.38, 0.44)])
	else:
		box(Vector3(span * 0.7, 0.3, 0.4), p + Vector3(0, 0.15, 1.75), Color("6b4a2e"))
		box(Vector3(span * 0.66, 0.02, 0.32), p + Vector3(0, 0.29, 1.75), Color("4a6a78"))
	if not Mutfak.acik() or not gmodel("saman_yigini2", p + Vector3(x0 - 0.5, 0, 1.6), 30.0, {"ayak": Vector2(1.0, 0.9), "boy": 0.4, "kat": "saman"}):
		ball(0.35, p + Vector3(x0 - 0.5, 0.1, 1.6), Color("a89050"), Vector3(1.2, 0.35, 1.0), 6)
	solid(Vector3(span + 0.4, 1.3, 0.9), p + Vector3(0, 0.65, 1.55))      # yalak, ip ve kazıklar


## Bileği taşı tezgâhı: tahta çatkıda dönen taş çark, kolu, altında su teknesi; yanında örs ve kılıçlar.
func grindstone(p: Vector3) -> void:
	var w: Color = _pick(WOOD)
	if Mutfak.acik() and EsyaModel.var_mi("silah/silah_kilic"):      # (şart katalogda olmayan bir ada bakıyordu: hep eski kutu tezgâh çiziliyordu)
		_isler.append([_frame * Transform3D(Basis(), p), Mutfak.bilegi])
		solid(Vector3(2.4, 0.9, 0.9), p + Vector3(0.3, 0.45, 0.1))
		return
	for sz in [-0.18, 0.18]:
		box(Vector3(0.9, 0.08, 0.08), p + Vector3(0, 0.55, sz), w)
		for sx in [-0.38, 0.38]:
			box(Vector3(0.07, 0.6, 0.07), p + Vector3(sx, 0.28, sz), w.darkened(0.2))
	cyl(0.34, 0.12, p + Vector3(0, 0.75, 0), Color("9a9488"), Vector3(90, 0, 0), 12)
	cyl(0.03, 0.5, p + Vector3(0, 0.75, 0), Color("3a3634"), Vector3(90, 0, 0), 5)
	box(Vector3(0.04, 0.3, 0.04), p + Vector3(0.12, 0.62, 0.3), Color("3a3634"), Vector3(0, 0, 30))
	box(Vector3(0.5, 0.18, 0.3), p + Vector3(0, 0.3, 0), Color("6b4a2e"))
	# Örs: kütük üstünde
	cyl(0.2, 0.5, p + Vector3(1.1, 0.25, 0.1), Color("6b4a2e"), Vector3.ZERO, 8)
	box(Vector3(0.36, 0.14, 0.16), p + Vector3(1.1, 0.57, 0.1), Color("3a3a3c"))
	prism(Vector3(0.16, 0.16, 0.14), p + Vector3(1.34, 0.57, 0.1), Color("3a3a3c"), Vector3(0, 0, -90))
	for k in 3:
		box(Vector3(0.05, 0.9, 0.012), p + Vector3(-0.8 + k * 0.1, 0.45, 0.35), Color("b8bcc4"), Vector3(0, 0, 12))
	solid(Vector3(2.4, 0.9, 0.9), p + Vector3(0.3, 0.45, 0.1))


## Gündüz ocağı: taş halka, kül, odunlar, üç ayak ve kazan.
func hearth(p: Vector3) -> void:
	var yeni := Mutfak.acik() and EsyaModel.var_mi("esya_tas")
	if yeni:
		_ocaklar.append(_frame * Transform3D(Basis(), p))      # ASCI 44: kırık taş, kütük, ayaklı kazan (eski: kutu sırık, silindir teneke)
		_sessiz = true
	for k in 9:
		var a := k * TAU / 9.0
		ball(0.14, p + Vector3(cos(a) * 0.55, 0.08, sin(a) * 0.55), _pick(STONE), Vector3(1, 0.7, 1), 6)
	cyl(0.45, 0.03, p + Vector3(0, 0.02, 0), Color("3a3230"), Vector3.ZERO, 10)
	for k in 3:
		cyl(0.06, 0.7, p + Vector3(0, 0.1, 0), Color("4a3020"), Vector3(90, k * 60, 0), 5)
		var a2 := k * TAU / 3.0
		box(Vector3(0.05, 1.5, 0.05), p + Vector3(cos(a2) * 0.4, 0.7, sin(a2) * 0.4), Color("3a2a1a"), Vector3(sin(a2) * -15, 0, cos(a2) * 15))
	cyl(0.25, 0.3, p + Vector3(0, 0.75, 0), Color("2a2624"), Vector3.ZERO, 10, 0.9)
	if yeni:
		_sessiz = false
	# Ocak, sacayağı ve kazanıyla katı (eskiden yalnız taş halka katıydı: üstüne çıkılıp sacayağının içinden geçiliyordu)
	solid(Vector3(1.2, 1.5, 1.2), p + Vector3(0, 0.75, 0))


func banner_pole(p: Vector3, color: Color) -> void:
	if color.s < 0.35 and Mutfak.acik():      # bej, boş bayrak ("teslim bayrağı"): al ya da yeşil sancak
		color = Color("8e2a22") if int(absf(_frame.origin.x * 3.0)) % 2 == 0 else Color("3c5a34")
	cyl(0.05, 4.2, p + Vector3(0, 2.1, 0), Color("5a3a22"), Vector3.ZERO, 5)
	solid(Vector3(0.12, 4.2, 0.12), p + Vector3(0, 2.1, 0))
	ball(0.08, p + Vector3(0, 4.25, 0), Color("d8b040"))
	# TUR-12: ince çift yüzlü, dalgalanan bayrak; alt kuşak kumaşın yaması (eski: 3 cm'lik kutu + kutu şerit, birleşik
	# parçaya pişiyordu). Kumaş kendi gölgelendiricisiyle ayrı düğüm: build()'de kurulur
	kumas(p + Vector3(0, 4.15, 0), 0.92, 1.3, color, [[0.0, 0.81, 1.0, 0.88, color.darkened(0.3)]])


## TUR-12: rüzgârda dalgalanan bayrak kumaşı (ince, çift yüzlü; çarpışmasız). ust: direk ekseninde üst köşe (yerel);
## L boy, H yükseklik; yamalar [u0, v0, u1, v1, renk]. build()'de kendi gölgelendiricisiyle ayrı düğüm olarak kurulur.
func kumas(ust: Vector3, L: float, H: float, color: Color, yamalar: Array = []) -> void:
	_nodes.append(["kumas", _frame * Transform3D(Basis.IDENTITY, ust), [color, L, H, yamalar]])


## Bölük sancağı: direk, yaldızlı topuz, rüzgârda dalgalanan şeritli kumaş (eski: birleşik ağa pişen düz karton kutu)
func sancak(p: Vector3, boy: float, L: float, H: float, color: Color) -> void:
	cyl(0.05, boy, p + Vector3(0, boy * 0.5, 0), Color("5c4129"), Vector3.ZERO, 6)
	ball(0.12, p + Vector3(0, boy + 0.1, 0), Color("c8a040"))
	cyl(0.035, 0.3, p + Vector3(0, boy + 0.32, 0), Color("c8a040"), Vector3.ZERO, 5, 0.1)
	var beyaz := color.v > 0.8 and color.s < 0.2      # beyaz sancak al kenarlı ve al şeritli (düz beyaz: teslim bayrağı gibi)
	# Kenar suyu ve ortada yana dönük tek hilal gölgelendiricide çizilir (oylama 3: iki benek ile şerit uzaktan gülen surat gibiydi)
	_nodes.append(["kumas", _frame * Transform3D(Basis.IDENTITY, p + Vector3(0, boy - 0.12, 0)), [Color("e6dfcc") if beyaz else color, L, H, [], true]])


## Damarlı, pahlı kalas (box ile aynı ölçüler: tam boy, merkez, derece). Kapalıysa düz kutu
func kalas(size: Vector3, pos: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	if not Mutfak.acik():
		box(size, pos, color, rot)
		return
	var xf := _frame * Mutfak.kalas_xf(size, pos, rot)
	var k := Vector2i(floori(xf.origin.x / 40.0), floori(xf.origin.z / 40.0))
	if not _kalas.has(k):
		_kalas[k] = []
	(_kalas[k] as Array).append([xf, color])


## Hasır siper sepeti (gabion); r yarıçap, h boy. Kapalıysa false
func sepet(p: Vector3, r: float, h: float, koyu := 0.0) -> bool:
	if not Mutfak.acik():
		return false
	var xf := _frame * Transform3D(Basis(Vector3.UP, fposmod(p.x * 2.7 + p.z * 1.9, TAU)) * Basis.from_scale(Vector3(r, h * (1.0 - koyu * 0.4), r)), p)
	var k := Vector2i(floori(xf.origin.x / 40.0), floori(xf.origin.z / 40.0))
	if not _sepet.has(k):
		_sepet[k] = []
	(_sepet[k] as Array).append(xf)
	return true


## Yerde yatan köpek ya da kedi.
func sleeping_animal(p: Vector3, dog := true) -> void:
	if Mutfak.acik():      # (iki top ve bir kutuydu: sokakta çuval gibi duruyordu)
		if not _sessiz:
			var ces := int(absf(p.x) * 977.0)
			_isler.append([_frame * Transform3D(Basis(), p), func(n: Node3D) -> void: load("res://scripts/level/uyuyan.gd").kur(n, dog, ces)])
		return
	var c := Color("a87a4a") if dog else Color("d8843a")
	var s := 1.0 if dog else 0.6
	ball(0.25 * s, p + Vector3(0, 0.15 * s, 0), c, Vector3(1.4, 0.7, 0.9))
	ball(0.13 * s, p + Vector3(0.3 * s, 0.12 * s, 0.1 * s), c.darkened(0.1))
	box(Vector3(0.05, 0.05, 0.3) * s, p + Vector3(-0.3 * s, 0.06, 0.15 * s), c, Vector3(0, 40, 0))


func pigeons(p: Vector3) -> void:
	var yer: Array = []
	for k in rng.randi_range(3, 6):
		var q := p + Vector3(rng.randf_range(-1.2, 1.2), 0.08, rng.randf_range(-1.2, 1.2))
		yer.append(Vector3(q.x, p.y, q.z))
		if Mutfak.acik():      # (ikişer toptu) kanatlı, kuyruklu güvercinler
			continue
		ball(0.09, q, Color("8a8f9a"), Vector3(1.0, 0.8, 1.4), 6)
		ball(0.05, q + Vector3(0, 0.08, 0.1), Color("5a6070"), Vector3.ONE, 5)
	if Mutfak.acik() and not _sessiz:
		var th := int(absf(_frame.origin.x * 7.0 + _frame.origin.z * 13.0))
		_isler.append([_frame, func(n: Node3D) -> void: load("res://scripts/level/uyuyan.gd").guvercinler(n, yer, th)])


func table_food(p: Vector3) -> void:
	var w := _pick(WOOD)
	if Kit.has_props():
		model("Table_Large", p, 0.0, Vector3(1.4 / 2.85, 0.78 / 0.81, 0.8 / 1.1))
		model("Mug", p + Vector3(0.45, 0.78, 0.25), rng.randf_range(0, 360))
	else:
		box(Vector3(1.4, 0.06, 0.8), p + Vector3(0, 0.75, 0), w)
		for s in [Vector2(-0.6, -0.3), Vector2(0.6, -0.3), Vector2(-0.6, 0.3), Vector2(0.6, 0.3)]:
			box(Vector3(0.06, 0.75, 0.06), p + Vector3(s.x, 0.37, s.y), w.darkened(0.2))
	var dishes := ["Bread", "Fish", "ChickenLeg", "Apple", "Bread", "Apple", "Bread_Slice"]      # patlıcan ve portakal yok (Nisan 1453)
	for k in 4:
		if Kit.has_food():
			food("Plate", p + Vector3(-0.45 + k * 0.3, 0.78, 0.0), Color.WHITE)
			food(dishes[rng.randi() % dishes.size()], p + Vector3(-0.45 + k * 0.3, 0.8, 0.0), Color.WHITE, rng.randf() * TAU)
		else:
			cyl(0.12, 0.04, p + Vector3(-0.45 + k * 0.3, 0.8, 0.0), Color("d8d0c0"), Vector3.ZERO, 8)
			ball(0.07, p + Vector3(-0.45 + k * 0.3, 0.84, 0.0), _pick(FRUIT))
	cyl(0.1, 0.3, p + Vector3(0.1, 0.93, 0.25), _pick(CLAY), Vector3.ZERO, 7, 0.6)
	for s in [-1, 1]:
		box(Vector3(1.2, 0.06, 0.3), p + Vector3(0, 0.45, s * 0.65), w)
	solid(Vector3(1.4, 0.8, 1.6), p + Vector3(0, 0.4, 0))


## Çamaşır ipi: a'dan b'ye (yerel), üstünde birkaç renkli çamaşır.
func laundry(a: Vector3, b: Vector3) -> void:
	var mid := (a + b) * 0.5
	var d := b - a
	var len := d.length()
	var yaw := atan2(d.x, d.z)
	_add("cyl:4:1.00", Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2.0), mid).scaled_local(Vector3(0.01, len, 0.01)), Color("3a3a3a"))
	var n := int(len / 0.8)
	for k in n:
		var t := (k + 0.5) / n
		var q := a.lerp(b, t) + Vector3(0, -0.35 - sin(t * PI) * 0.15, 0)
		# ASCI 44: düz levhaydı; ipten sarkan gömlek, bez, şalvar
		_add("camasir:%d:%d" % [[0, 1, 2, 1][k % 4], k % 3], Transform3D(Basis(Vector3.UP, yaw + PI / 2.0), q + Vector3(0, 0.34, 0)).scaled_local(Vector3(0.62, 0.72, 1.0)), _pick(CLOTH))


## Oturan ya da ayakta duran insan: gerçek asker modelinin donmuş kopyası (Crowd; build()'de toplu yerleşir).
## hat: beyaz (varsayılan) börk, başka renk sarık.
func figure(p: Vector3, coat: Color, sitting := false, hat := Color("f0ece0"), yaw := 0.0, poz := "") -> void:
	_nodes.append(["crowd", _frame * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p),
		{"side": "O", "coat": coat, "hat": "bork" if hat.is_equal_approx(Color("f0ece0")) else "turban", "arm": "",
		"pose": "sit_ground" if sitting else poz}])


## Kazığa bağlı at: gövde, boyun, baş, bacaklar, kuyruk; yanında kazık ve yem torbası.
func horse(p: Vector3, color: Color) -> void:
	if Kit.has_horse():
		# Hazır model (Quaternius, iskeletli, boşta döngüsü); kazık ve yem torbası bizden
		_nodes.append(["horse", _frame * Transform3D(Basis.IDENTITY, p), ["Idle", Color.WHITE.lerp(color, 0.45), color]])
		cyl(0.06, 1.2, p + Vector3(0.8, 0.6, 1.4), Color("5a3a22"), Vector3.ZERO, 5)
		# Atın içinden yürünmez: Kit.horse atın kendi çarpışma kutusunu kurar (atla birlikte eğime oturur). Burada ikinci, sabit
		# bir kutu vardı: zemine oturan at onun içinde kalıyordu (0.99.141 bölüm 2, VISAUDIT icice)
		return
	box(Vector3(0.5, 0.6, 1.5), p + Vector3(0, 1.3, 0), color)
	box(Vector3(0.3, 0.7, 0.35), p + Vector3(0, 1.75, 0.8), color, Vector3(-35, 0, 0))
	box(Vector3(0.25, 0.3, 0.55), p + Vector3(0, 2.05, 1.05), color)
	box(Vector3(0.08, 0.5, 0.3), p + Vector3(0, 1.85, 0.62), color.darkened(0.4), Vector3(-35, 0, 0))
	box(Vector3(0.1, 0.6, 0.1), p + Vector3(0, 1.2, -0.8), color.darkened(0.4), Vector3(20, 0, 0))
	for q in [Vector3(-0.18, 0.5, 0.55), Vector3(0.18, 0.5, 0.55), Vector3(-0.18, 0.5, -0.55), Vector3(0.18, 0.5, -0.55)]:
		cyl(0.07, 1.0, p + q, color.darkened(0.15), Vector3.ZERO, 5)
	box(Vector3(0.52, 0.12, 0.6), p + Vector3(0, 1.62, 0.1), _pick(CLOTH))
	cyl(0.06, 1.2, p + Vector3(0.8, 0.6, 1.4), Color("5a3a22"), Vector3.ZERO, 5)
	solid(Vector3(0.6, 1.6, 2.2), p + Vector3(0, 0.8, 0.2))


## Ev cephesi (yerel: duvar yüzeyi z=0, kök cephe ortasının dibi): üst kat kepenkli pencereler, kat kirişi,
## isteğe bağlı kemerli kapı ve basamak, zemin katta parmaklıklı küçük pencere.
func house_face(width: float, h: float, door: bool, shutter := Color("3a6a5a"), floor_h := 3.0, up := 0.0) -> void:
	# ASCI 44: pencere ve kapı düz levhaydı; ortak cephe takımı (cephe.gd). Dizilimin rastgelesi (rng) eskisiyle aynı sırada çekilir
	var r := RandomNumberGenerator.new()
	r.seed = hash([snappedf(width, 0.01), snappedf(h, 0.01), _frame.origin.snapped(Vector3.ONE * 0.01)])
	var agac := Color("5e422a").lerp(Color("6e5236"), r.randf())
	var kepenk := shutter.lerp(Color("6a5a46"), 0.35)
	box(Vector3(width + up * 2.0, 0.16, 0.14 + up), Vector3(0, floor_h, 0.07 + up * 0.5), Color("4a3020"))
	if up > 0.1:
		for k in int(width / 0.55):
			box(Vector3(0.12, 0.14, up + 0.12), Vector3(-width * 0.5 + 0.28 + k * 0.55, floor_h - 0.14, up * 0.5), agac.darkened(r.randf() * 0.2))
	var n := maxi(1, int(width / 1.7))
	var floors := maxi(1, int((h - floor_h) / 2.6))
	for f in floors:
		var y := floor_h + 1.3 + f * 2.6
		if y + 0.6 > h:
			break
		for k in n:
			var x := -width / 2.0 + (k + 0.5) * width / n
			CEPHE.pencere(self, r, x, y, 0.62, 0.95, agac, kepenk, r.randf_range(12.0, 60.0) if rng.randf() < 0.55 else 0.0, CEPHE.TAS, up)
			if rng.randf() < 0.3:
				pot_plant(Vector3(x + 0.2, y - 0.49, 0.1 + up))
	if door:
		var dx := rng.randf_range(-width * 0.25, width * 0.25)
		CEPHE.kapi(self, r, dx, 1.0, 1.9, Color("5a3a22"))
		CEPHE.subasman(self, r, -width * 0.5 + 0.05, width * 0.5 - 0.05, 0.46, CEPHE.TAS, Vector2(dx - 0.78, dx + 0.78))
		var wx := dx + (1.4 if dx < 0.0 else -1.4)
		if absf(wx) < width / 2.0 - 0.4:
			box(Vector3(0.5, 0.55, 0.05), Vector3(wx, 1.9, 0.004), Color("1e1a18"))
			box(Vector3(0.7, 0.1, 0.12), Vector3(wx, 2.22, 0.04), CEPHE.TAS)
			box(Vector3(0.7, 0.08, 0.14), Vector3(wx, 1.59, 0.05), CEPHE.TAS.lightened(0.05))
			for k in 3:
				cyl(0.012, 0.55, Vector3(wx - 0.15 + k * 0.15, 1.9, 0.05), Color("3a3532"), Vector3.ZERO, 6)


## Yüksek, boş duvarın üst kısmına süs (yerel: duvar yüzeyi z=0).
func wall_decor(style: String) -> void:
	var r := rng.randf()
	if r < 0.25:
		# Uzun sancak / kilim
		var c := _pick(CLOTH)
		box(Vector3(0.9, 2.4, 0.04), Vector3(0, 3.6, 0.05), c)
		box(Vector3(0.9, 0.18, 0.05), Vector3(0, 2.45, 0.06), c.darkened(0.3))
		box(Vector3(1.1, 0.06, 0.08), Vector3(0, 4.82, 0.08), Color("5a3a22"))
	elif r < 0.45:
		at_offset(Vector3(rng.randf_range(-0.6, 0.6), 0, 0))
		ivy(rng.randf_range(1.4, 2.6), rng.randf_range(3.0, 5.0))
	elif r < 0.65:
		# Kepenkli küçük pencere
		var y := rng.randf_range(3.2, 4.4)
		box(Vector3(0.7, 0.9, 0.05), Vector3(0, y, 0.02), Color("1e1a18"))
		box(Vector3(0.9, 0.08, 0.14), Vector3(0, y - 0.5, 0.06), Color("d8d0bc"))
		var sc: Color = [Color("3a6a5a"), Color("3a5a8a"), Color("6a3a2a")][rng.randi() % 3]
		for sd in [-1, 1]:
			box(Vector3(0.36, 0.9, 0.04), Vector3(sd * 0.55, y, 0.1), sc, Vector3(0, sd * 60, 0))
		if rng.randf() < 0.6:
			pot_plant(Vector3(0.15, y - 0.46, 0.1))
	elif r < 0.8 and style == "byz":
		# İkon nişi: kemerli oyuk, altın zeminli ikon, küçük kandil
		box(Vector3(0.7, 0.9, 0.08), Vector3(0, 2.2, 0.02), Color("5a4a3a"))
		cyl(0.35, 0.08, Vector3(0, 2.65, 0.02), Color("5a4a3a"), Vector3(90, 0, 0), 10)
		box(Vector3(0.5, 0.6, 0.04), Vector3(0, 2.2, 0.07), Color("d8b040"))
		ball(0.12, Vector3(0, 2.3, 0.1), Color("e0b08a"))
		cyl(0.05, 0.05, Vector3(0, 1.72, 0.15), Color("a8783a"), Vector3.ZERO, 8, 1.3)
		box(Vector3(0.02, 0.02, 0.14), Vector3(0, 1.69, 0.08), Color("26221e"))
		_kandiller.append([_frame * Vector3(0, 1.74, 0.15), true])
	else:
		wall_lantern(rng.randf_range(2.6, 3.0))


# ---------------------------------------------------------------- kümeler (stile göre)

## Duvar dibi kümesi: yerel çerçevenin kökü duvarın dibinde, +z sokağa doğru.
func edge_cluster(style: String) -> void:
	var opts: Array = EDGE[style] if EDGE.has(style) else EDGE["byz"]
	_run(opts)
	# Duvarda küçük süs: fener ya da sarmaşık (sokak ışığı ve yeşillik)
	var r2 := rng.randf()
	if style != "camp":
		if r2 < 0.22:
			wall_lantern(rng.randf_range(2.3, 2.7))
		elif r2 < 0.4 and _wide_wall:
			at_offset(Vector3(rng.randf_range(-1.2, 1.2), 0, 0))
			ivy(rng.randf_range(0.8, 1.6), rng.randf_range(1.8, 3.2))
	if rng.randf() < 0.12:
		sleeping_animal(Vector3(rng.randf_range(-1.0, 1.0), 0, 1.2), style != "galata")


## Açık alan kümesi (meydan ortası): yerel kök merkez.
func open_cluster(style: String) -> void:
	var opts: Array = OPEN[style] if OPEN.has(style) else OPEN["byz"]
	_run(opts)


## [[ağırlık, "kümeadı"], ...] listesinden ağırlıklı seçip çalıştırır.
func _run(opts: Array) -> void:
	var total := 0.0
	for o in opts:
		total += float(o[0])
	var r := rng.randf() * total
	for o in opts:
		r -= float(o[0])
		if r <= 0.0:
			call("_c_" + str(o[1]))
			return


const EDGE := {
	"byz": [[3, "amphorae"], [3, "pots"], [3, "crates"], [2, "barrels"], [2, "bench"], [2, "sacks"], [1, "firewood"], [2, "baskets"], [1, "rubble"], [1, "trough"]],
	"galata": [[4, "barrels"], [3, "crates"], [2, "sacks"], [2, "amphorae"], [2, "fish"], [2, "pots"], [2, "bench"], [2, "awning_crates"], [1, "firewood"]],
	"camp": [[3, "sacks"], [2, "barrels"], [2, "crates"], [3, "chests"], [2, "spears"], [2, "hay"], [2, "firewood"], [1, "shields"], [2, "armor_stand"]],
}
const OPEN := {
	"byz": [[2, "well"], [3, "cart"], [2, "table"], [3, "pigeons_bench"], [2, "trough_pots"]],
	"galata": [[3, "cart"], [3, "barrel_pile"], [2, "net_anchor"], [2, "pigeons"]],
	"camp": [[4, "hearth"], [2, "cart"], [1, "banner_hay"], [1, "table"], [2, "armory"], [3, "picket"], [2, "grindstone"]],
}


func _c_amphorae() -> void: amphorae(Vector3.ZERO)
func _c_pots() -> void: pots(Vector3.ZERO)
func _c_crates() -> void: crates(Vector3.ZERO)
func _c_barrels() -> void: barrels(Vector3.ZERO)
func _c_bench() -> void: bench(Vector3.ZERO)
func _c_sacks() -> void: sacks(Vector3.ZERO)
func _c_firewood() -> void: firewood(Vector3.ZERO)
func _c_rubble() -> void: rubble(Vector3.ZERO)
func _c_trough() -> void: trough(Vector3.ZERO)
func _c_spears() -> void: spear_rack(Vector3.ZERO)
func _c_hay() -> void: hay(Vector3.ZERO)
func _c_chests() -> void: chests(Vector3.ZERO)
func _c_armor_stand() -> void: armor_stand(Vector3.ZERO)
func _c_picket() -> void: picket(Vector3.ZERO)
func _c_grindstone() -> void: grindstone(Vector3.ZERO)
## Bir semtte tek kuyu: 50 m içinde kuyu varsa yalnız yalak konur (9 m arayla ikinci kuyu çıkabiliyordu; rastgele sıra aynı kalır)
var _kuyu_yer: Array[Vector3] = []
func _c_well() -> void:
	for q in _kuyu_yer:
		if q.distance_to(_frame.origin) < 50.0:
			trough(Vector3.ZERO)
			return
	_kuyu_yer.append(_frame.origin)
	well(Vector3.ZERO)
func _c_cart() -> void: cart(Vector3.ZERO)
func _c_table() -> void: table_food(Vector3.ZERO)
func _c_pigeons() -> void: pigeons(Vector3.ZERO)


func _c_baskets() -> void:
	basket(Vector3(-0.3, 0, 0.3))
	basket(Vector3(0.35, 0, 0.35))
	amphora(Vector3(0.9, 0, 0.15), -14.0)
	solid(Vector3(1.8, 0.8, 0.7), Vector3(0.2, 0.4, 0.3))


func _c_fish() -> void:
	fish_basket(Vector3(0, 0, 0.4))
	rope_coil(Vector3(0.8, 0, 0.4))
	solid(Vector3(1.8, 0.4, 0.8), Vector3(0.3, 0.2, 0.4))


func _c_awning_crates() -> void:
	awning(2.2, 2.4, _pick(CLOTH))
	crates(Vector3(0, 0, 0.1))


func _c_shields() -> void:
	shields(Vector3.ZERO, false)
	solid(Vector3(1.95, 0.8, 0.4), Vector3(0.13, 0.4, 0.15))


func _c_pigeons_bench() -> void:
	pigeons(Vector3.ZERO)
	bench(Vector3(0, 0, 1.4))


func _c_trough_pots() -> void:
	trough(Vector3.ZERO)
	pots(Vector3(0, 0, 1.0))


func _c_barrel_pile() -> void:
	barrels(Vector3.ZERO)
	crates(Vector3(0, 0, 1.2))


func _c_net_anchor() -> void:
	net(Vector3.ZERO)
	anchor(Vector3(1.4, 0, 0))


func _c_hearth() -> void:
	hearth(Vector3.ZERO)
	var coats := [Color("b3262d"), Color("2f5fa8"), Color("3a6b3a"), Color("c98a3a"), Color("8a2b22")]
	for k in rng.randi_range(2, 4):
		var a := k * TAU / 4.0 + rng.randf_range(-0.3, 0.3)
		figure(Vector3(cos(a) * 1.3, 0, sin(a) * 1.3), coats[rng.randi() % coats.size()], true, Color("f0ece0"), rad_to_deg(-a) - 90.0)
	at_offset(Vector3(2.2, 0, 0.4))
	sacks(Vector3.ZERO)


func _c_horses() -> void:
	var cols := [Color("6a4028"), Color("3a2a1e"), Color("c8b8a0"), Color("8a5a38"), Color("2a2622")]
	for k in rng.randi_range(1, 3):
		horse(Vector3(k * 1.3, 0, rng.randf_range(-0.3, 0.3)), cols[rng.randi() % cols.size()])
	if not Mutfak.acik() or not gmodel("saman_yigini2", Vector3(-1.0, 0, 0.6), 40.0, {"ayak": Vector2(1.0, 0.9), "boy": 0.4, "kat": "saman"}):      # ASCI 44: saman küpü yerine yem yığını
		box(Vector3(0.4, 0.3, 0.4), Vector3(-1.0, 0.15, 0.6), Color("d8b860"))


func _c_guards() -> void:
	var coats := [Color("b3262d"), Color("2f5fa8"), Color("3a6b3a")]
	# ASCI 44: silahlığın başındakiler rastgele yöne bakıp dikilmez, halka olup söyleşir (biri anlatır, öteki dinler, üçüncü güler)
	var n := rng.randi_range(2, 3)
	for k in n:
		var z := rng.randf_range(-0.3, 0.3)
		var coat: Color = coats[rng.randi() % coats.size()]
		var don := rng.randf_range(0, 360)
		if Scenery.HALK0:
			figure(Vector3(k * 0.8, 0, z), coat, false, Color("f0ece0"), don)
			continue
		var a := TAU * k / n + 0.4 + z * 0.4
		figure(Vector3(0.7, 0, 0) + Vector3(sin(a), 0, cos(a)) * (0.5 if n == 2 else 0.62), coat, false, Color("f0ece0"),
			rad_to_deg(a) + 180.0 + (don - 180.0) * 0.06, ["sohbet_el", "sohbet_dinle", "sohbet_gul"][k])
	spear_rack(Vector3(0, 0, -1.0))


func _c_banner_hay() -> void:
	banner_pole(Vector3.ZERO, _pick(CLOTH))
	hay(Vector3(1.2, 0, 0))


func _c_armory() -> void:
	spear_rack(Vector3.ZERO)
	shields(Vector3(0, 0, 0.8))
	if Kit.has_props():
		# Demirci köşesi: örs, bileği taşı, kılıç sehpası
		model("Anvil_Log", Vector3(1.6, 0, 0.6), rng.randf_range(0, 360))
		model("Whetstone", Vector3(-1.8, 0, 0.5), rng.randf_range(-30, 30), Vector3.ONE * 0.9)
		model("WeaponStand", Vector3(0.2, 0, 1.9), 180.0 + rng.randf_range(-10, 10))
		solid(Vector3(1.0, 1.1, 1.0), Vector3(1.6, 0.55, 0.6))
		solid(Vector3(1.1, 1.1, 0.9), Vector3(-1.8, 0.55, 0.5))
		solid(Vector3(1.4, 1.1, 1.0), Vector3(0.2, 0.55, 1.9))


## Çerçeveyi yerel bir kaydırmayla ötele (küme içi parça yerleştirmek için).
func at_offset(off: Vector3) -> void:
	_frame = _frame * Transform3D(Basis.IDENTITY, off)


# ---------------------------------------------------------------- otomatik yerleşim

## cfg: rect (Rect2 x,z), reserved ([Rect2]), style ("byz" | "galata" | "camp"), seed, edge_gap (m),
## open_gap (m), open_clear (m, açık alan sayılması için dört yönde boşluk), walkers (adet), y_max (zemin üst sınırı),
## people (Person yapılandırmaları: rastgele seçilir),
## yaya_yok ([Rect2], rect ile aynı yerel): tören/sahne alanları; yürüyen halk orada doğmaz, içinden geçmez (YAYA-1).
## Yalnız YÜRÜYENLERİ süzer: süs eşyası, tohum sırası ve öteki yürüyenlerin yeri/görünüşü değişmez.
static func auto(level: Node3D, cfg: Dictionary) -> void:
	var d := Dressing.new(int(cfg.get("seed", 7)))
	level.set_meta("_dressing", d)   # await sırasında nesne yaşasın
	LoadingScreen.is_basladi(d)      # bölüm ortası perdesi süs ve yürüyen halk yerleşmeden kalkmasın
	d._auto_run(level, cfg)


func _auto_run(level: Node3D, cfg: Dictionary) -> void:
	var tree := level.get_tree()
	await tree.physics_frame
	await tree.physics_frame
	if not is_instance_valid(level):
		return
	var t0 := Time.get_ticks_msec()
	var space := level.get_world_3d().direct_space_state
	var rect: Rect2 = cfg.get("rect", Rect2(-30, -30, 60, 60))
	var reserved: Array = cfg.get("reserved", [])
	var style: String = cfg.get("style", "byz")
	kagni = style == "camp"
	var edge_gap: float = cfg.get("edge_gap", 3.2)
	var open_gap: float = cfg.get("open_gap", 9.0)
	var open_clear: float = cfg.get("open_clear", 4.0)
	var y_max: float = cfg.get("y_max", 2.0)
	# G22: "kok": level'in global konumu (yalnız öteleme) taramaya eklenir; rect, reserved, y_max level'in yerelinde. Kökeni
	# kaymış grupta (ByzCity.saray_kok) ışınlar doğru yere atılır, süs ve yürüyenler level'in yereline konur.
	var o: Vector3 = level.global_transform.origin if bool(cfg.get("kok", false)) else Vector3.ZERO
	var placed: Array[Vector3] = []
	var nodes: Array[Vector3] = []    # yürüyüş noktaları
	var persons := tree.get_nodes_in_group("persons")
	var step := 1.0
	var z := rect.position.y
	while z <= rect.end.y:
		LoadingScreen.nabiz("giydir_tara")      # yükleme örtüsü canlı kalsın (kare olarak bölünmez: fizik adımı araya girmez)
		var x := rect.position.x
		while x <= rect.end.x:
			var g := _ground(space, Vector3(x, 0, z) + o, y_max + o.y, o.y - 3.0)
			x += step
			if g.is_empty():
				continue
			var p: Vector3 = g["pos"]
			if _in(reserved, p - o, 0.0) or not _free(space, p):
				continue
			# Yürüyüş noktası: gerçek zemin (altında başka zemin yok: masa, tezgâh, sandık üstü değil)
			if int(round(p.x - o.x)) % 4 == 0 and int(round(p.z - o.z)) % 4 == 0 and _ray(space, p + Vector3(0, -0.05, 0), p + Vector3(0, -1.5, 0)).is_empty() \
					and _roomy(space, p, 0.5) and _genis_zemin(space, p, 0.6):
				nodes.append(p)
			# Duvar dibi mi?
			for k in 4:
				var dir := [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK][k] as Vector3
				var h1 := _wall_ray(space, p + Vector3(0, 0.6, 0), p + Vector3(0, 0.6, 0) + dir * 0.9)
				if h1.is_empty() or (h1["normal"] as Vector3).dot(dir) > -0.8 or not _visible_wall(h1["collider"]):
					continue
				var h2 := _wall_ray(space, p + Vector3(0, 2.2, 0), p + Vector3(0, 2.2, 0) + dir * 1.1)
				if h2.is_empty():
					continue
				var wall_p: Vector3 = h1["position"]
				wall_p.y = p.y
				if _near(placed, wall_p, edge_gap):
					continue
				# Karşı tarafta en az 2.6 m geçit kalsın; etkileşim alanı ve karakterlerin dibine konmasın
				if not _ray(space, p + Vector3(0, 0.6, 0), p + Vector3(0, 0.6, 0) - dir * 2.6).is_empty():
					continue
				if _near_interact(space, wall_p - dir * 0.8, 1.6) or _near_nodes(persons, wall_p, 1.8):
					continue
				if rng.randf() > float(cfg.get("edge_chance", 0.7)):
					placed.append(wall_p)
					continue
				var n: Vector3 = h1["normal"]
				# Sarmaşık ve duvar süsü yalnız geniş, düz duvara: dar sütun ya da kapı yanında havada asılı kalmasın
				_wide_wall = _wall_span(space, p, dir, h1["collider"])
				at(wall_p - o + n * 0.02, atan2(n.x, n.z))
				edge_cluster(style)
				# Yüksek ve boş (üstü de çarpışmalı) duvar: üst kısma süs
				var h3 := _wall_ray(space, p + Vector3(0, 4.0, 0), p + Vector3(0, 4.0, 0) + dir * 1.3)
				if _wide_wall and not h3.is_empty() and h3["collider"] == h1["collider"] and not (h1["collider"] as Node).has_meta("facade") and rng.randf() < 0.75:
					at(wall_p - o + n * 0.02 + Vector3(0, 0, 0), atan2(n.x, n.z))
					at_offset(Vector3(rng.randf_range(-1.5, 1.5), 0, 0))
					wall_decor(style)
				placed.append(wall_p)
				break
		z += step
	# Açık alanlar
	var opens: Array[Vector3] = []
	z = rect.position.y + 1.5
	while z <= rect.end.y:
		LoadingScreen.nabiz("giydir_ara")
		var x := rect.position.x + 1.5
		while x <= rect.end.x:
			var g := _ground(space, Vector3(x, 0, z) + o, y_max + o.y, o.y - 3.0)
			x += 3.0
			if g.is_empty():
				continue
			var p: Vector3 = g["pos"]
			if _in(reserved, p - o, 1.5) or not _free(space, p) or _near(placed, p, open_gap * 0.5) or _near(opens, p, open_gap):
				continue
			var clear := true
			for k in 8:
				var a := k * TAU / 8.0
				if not _ray(space, p + Vector3(0, 0.6, 0), p + Vector3(0, 0.6, 0) + Vector3(cos(a), 0, sin(a)) * open_clear).is_empty():
					clear = false
					break
			if not clear or _near_interact(space, p, 3.0) or _near_nodes(persons, p, 3.0):
				continue
			if rng.randf() > float(cfg.get("open_chance", 0.6)):
				opens.append(p)
				continue
			at(p - o, rng.randf() * TAU)
			open_cluster(style)
			opens.append(p)
		z += 3.0
	var t1 := Time.get_ticks_msec()
	build(level)
	if OS.is_debug_build() and "--dress-debug" in OS.get_cmdline_user_args():
		print("DRESS %s edges=%d opens=%d nodes=%d scan=%dms build=%dms" % [style, placed.size(), opens.size(), nodes.size(), t1 - t0, Time.get_ticks_msec() - t1])
	# Yürüyen halk
	var count: int = int(round(float(cfg.get("walkers", 0)) * GameState.crowd()))
	var looks: Array = cfg.get("people", [])
	# YAYA-1: yasak alanlar dünya koordinatında (Walker global konumla çalışır); geçerli düğümler alanların dışındakiler.
	# `--yaya-eski` (tests/_cevre/yaya_kontrol): anahtar yok sayılır (önce/sonra ölçümü)
	var yasak: Array = []
	if not "--yaya-eski" in OS.get_cmdline_user_args():
		for r: Rect2 in cfg.get("yaya_yok", []):
			yasak.append(Rect2(r.position + Vector2(o.x, o.z), r.size))
	var acik: Array[Vector3] = nodes
	if not yasak.is_empty():
		acik = nodes.filter(func(q: Vector3) -> bool: return not _in(yasak, q, 0.0))
	if count > 0 and nodes.size() > 4 and not looks.is_empty():
		await tree.physics_frame
		space = level.get_world_3d().direct_space_state
		var used: Array[Vector3] = []
		var konan: Array[Vector3] = []      # yasak alandan taşınanlar dahil gerçek başlangıçlar
		for i in count:
			# Başlangıç noktaları birbirinden en az 1.2 m uzakta (iki kişi aynı yerde doğup iç içe durmasın)
			var start: Vector3 = nodes[rng.randi() % nodes.size()]
			for tries in 10:
				var close := false
				for u in used:
					if u.distance_to(start) < 1.2:
						close = true
						break
				if not close:
					break
				start = nodes[rng.randi() % nodes.size()]
			used.append(start)
			if not yasak.is_empty():
				# Zar aynı düğümler üstünde atılır (tohum sırası ve ötekilerin yeri değişmesin); yasak alana düşen (ya da öyle
				# taşınmış birinin üstüne gelen), kimsenin başlamadığı en yakın açık düğüme taşınır
				if _in(yasak, start, 0.0) or _near(konan, start, 1.2):
					start = _yakin_acik(acik, start, konan + used)
				konan.append(start)
			var w := Walker.new()
			w.nodes = acik
			w.yasak = yasak
			w.seed_value = rng.randi()
			w.space_owner = level
			var look: Dictionary = looks[rng.randi() % looks.size()]
			var pr := Person.new(look)
			pr.set_meta("gderi_tip", {"byz": "biz_sivil", "camp": "osm_asker", "galata": "latin_sivil"}.get(str(cfg.get("style", "")), ""))      # G25b: kadro modeli tipi
			pr.position = start - o
			pr.set_meta("walker", true)
			level.add_child(pr)
			if rng.randf() < 0.3:
				pr.carry(["crate", "basket", "sack"][rng.randi() % 3])
			w.person = pr
			level.add_child(w)
	LoadingScreen.is_bitti(self)


## p'ye en yakın, dolu noktalardan 1,2 m uzak açık düğüm (yoksa p'nin kendisi)
static func _yakin_acik(acik: Array[Vector3], p: Vector3, dolu: Array) -> Vector3:
	var en := p
	var bd := INF
	for q in acik:
		var d := q.distance_squared_to(p)
		if d < bd and not _near(dolu, q, 1.2):
			bd = d
			en = q
	return en


static func _in(rects: Array, p: Vector3, pad: float) -> bool:
	for r in rects:
		if (r as Rect2).grow(pad).has_point(Vector2(p.x, p.z)):
			return true
	return false


static func _near(list: Array, p: Vector3, d: float) -> bool:
	for q in list:
		if (q as Vector3).distance_to(p) < d:
			return true
	return false


static func _near_nodes(nodes: Array, p: Vector3, d: float) -> bool:
	for n in nodes:
		if n is Node3D and (n as Node3D).global_position.distance_to(p) < d:
			return true
	return false


static func _ray(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, mask := 1) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mask)
	return space.intersect_ray(q)


## Duvar ışını: görünmez bir sınıra çarparsa arkasına bakar; hemen arkasında (0.5 m) görünür bir duvar varsa
## çarpma noktası sınırın önü, çarpılan cisim o duvar olur (evin önündeki görünmez sınır eşyaları engellemesin).
## Duvar, noktanın iki yanında 2.2 m ve 1-4.5 m yükseklikte aynı gövdeyle kesintisiz sürüyor mu (kapı, pencere
## boşluğu, sütun değil).
static func _wall_span(space: PhysicsDirectSpaceState3D, p: Vector3, dir: Vector3, collider: Object) -> bool:
	var side := dir.cross(Vector3.UP).normalized()
	for off in [-2.2, -1.1, 0.0, 1.1, 2.2]:
		for y in [1.0, 2.6, 4.2]:
			var a := p + side * float(off) + Vector3(0, y, 0)
			var h := _wall_ray(space, a, a + dir * 1.4)
			if h.is_empty() or h["collider"] != collider:
				return false
	return true


static func _wall_ray(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	var h := space.intersect_ray(q)
	if h.is_empty() or not _invisible(h["collider"]):
		return h
	q.exclude = [(h["collider"] as CollisionObject3D).get_rid()]
	q.to = b + (b - a).normalized() * 0.5
	var h2 := space.intersect_ray(q)
	if h2.is_empty() or (h2["position"] as Vector3).distance_to(h["position"]) > 0.5:
		return h
	h2["position"] = h["position"]
	return h2


## Zemin: yukarıdan aşağı ışın; üst yüzü y_max'ın altında, düz bir yüzey.
static func _ground(space: PhysicsDirectSpaceState3D, p: Vector3, y_max: float, y_min := -3.0) -> Dictionary:
	var h := _ray(space, Vector3(p.x, y_max + 0.5, p.z), Vector3(p.x, y_min, p.z))
	if h.is_empty() or (h["normal"] as Vector3).y < 0.9 or _invisible(h["collider"]):
		return {}
	return {"pos": h["position"]}


## Görünmez sınır duvarı mı (tepesi zemin sanılmasın)?
static func _invisible(c: Object) -> bool:
	if not (c is StaticBody3D) or (c as Node).has_meta("wall"):
		return false
	# Çoğaltılmış nesnenin yaklaşık çarpışma kutusu (Scenery.solidify): kutunun düz üstü görünen biçimin üstü değildir
	# (yığının, kalabalığın, çadırın üstüne araba ve çuval konuyor, havada kalıyordu)
	if (c as Node).has_meta("proxy"):
		return true
	for ch in (c as Node).get_children():
		if ch is MeshInstance3D:
			return not (ch as MeshInstance3D).visible
	return false


## Nokta bir katı cismin içinde değil ve üstünde 2.4 m'ye kadar tavan yok.
## Yürüyüş noktası duvara yapışık olmasın (kişi orada durunca omzu evin içinde kalıyordu): dört yönde r kadar boşluk.
## Yürüyüş noktasının dört yanında r kadar aynı düzde zemin var mı. Dar bir duvarın tepesi (Galata'nın 0,5 m'lik bahçe
## duvarı, y 2,4) yürüyüş noktası sayılıyordu; o noktaya giden yürüyen, zemini bulamayınca hedefin yüksekliğine çıkıp
## havada yürüyordu (27, VISAUDIT float (14,3; 2,4; −26,3)).
static func _genis_zemin(space: PhysicsDirectSpaceState3D, p: Vector3, r: float) -> bool:
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var h := _ray(space, p + d * r + Vector3(0, 0.5, 0), p + d * r + Vector3(0, -0.5, 0))
		if h.is_empty() or absf((h["position"] as Vector3).y - p.y) > 0.3 or (h["normal"] as Vector3).y < 0.9:
			return false
	return true


static func _roomy(space: PhysicsDirectSpaceState3D, p: Vector3, r: float) -> bool:
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		if not _ray(space, p + Vector3(0, 0.6, 0), p + Vector3(0, 0.6, 0) + d * r).is_empty():
			return false
	return true


static func _free(space: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p + Vector3(0, 0.9, 0)
	q.collision_mask = 1
	if not space.intersect_point(q, 1).is_empty():
		return false
	return _ray(space, p + Vector3(0, 2.4, 0), p + Vector3(0, 0.3, 0)).is_empty()


static func _near_interact(space: PhysicsDirectSpaceState3D, p: Vector3, r: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.0, 0))
	q.collision_mask = 2
	q.collide_with_areas = true
	return not space.intersect_shape(q, 1).is_empty()


## Görünür bir duvar mı (görünmez sınırların önüne eşya konmaz)?
static func _visible_wall(c: Object) -> bool:
	if not (c is StaticBody3D):
		return false
	if (c as Node).has_meta("wall"):
		return true
	for ch in (c as Node).get_children():
		if ch is MeshInstance3D:
			return (ch as MeshInstance3D).visible
	return false
