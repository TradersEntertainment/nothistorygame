extends RefCounted
## ASCI 44: 2026 ofisinin eşyası. Eskiden masa, koltuk, ekran, dolap düz kutuydu. Burada her parça kenarı yuvarlatılmış ağ
## (kutu) ya da çevrilmiş kesit (torna); hepsi tek ağda, köşe renkli toplanır. class_name YOK: preload ile kullanılır.
##   var of := Ofis.new();  of.masa(p);  of.koltuk(p, yaw, renk);  …;  of.kur(ebeveyn)
## 28 Aralık (yükleme): bir kutunun ağını betikte örmek ~1 ms, bir cadde 8 bin kutu (Bölüm 15'in ortasında tek karede 9,6 sn donma). kutu, torna,
## golge… artık yalnız İŞ LİSTESİNE yazar; ağ kur()'da örülür. Aynı liste daha önce örülmüşse ağ diskten hazır gelir (user://ist_onbellek/ofis/,
## adı listenin ve ören kodun özeti). İlk kez örülen büyük liste işlemci çekirdeklerine bölünür. Aynı köşeler tek köşe olur (index): görüntü
## birebir aynı, ekran kartının işi 4-5 kat az. Yüzeye dışarıdan doğrudan yazan (_al) olursa o yığın kayda girmez, eskisi gibi örülür.

const D := "res://assets/textures/ofis/"

const Bekle := preload("res://scripts/veri/bekle.gd")
const KodImza := preload("res://scripts/veri/kod_imza.gd")
const Buda := preload("res://scripts/veri/onbellek_buda.gd")
const DIR := "user://ist_onbellek/ofis/"
const BOL_EN_AZ := 60          # bu kadar iş varsa çekirdeklere bölünür
const YAZ_US := 6000           # örmesi bundan uzun süren yığın diske yazılır

var _st := {}
var _is: Array = []            # [iş, agac, [değerler]]
var _elle := false             # yüzeye dışarıdan yazıldı
static var _mal := {}
static var say := {"oku": 0, "or": 0, "oku_us": 0, "or_us": 0, "tutmayan": 0, "elle": 0, "elle_us": 0}      # ölçüm
static var _tuz := ""


## Dışarıdan doğrudan yüzeye yazacak olan için: bekleyen işler örülür, yığın kayda girmez
func _al(tur: String) -> SurfaceTool:
	if not _is.is_empty():
		# Bekleyen işler damar ayarını değiştirir; çağıran kendi ayarını (_ag) almış olabilir
		var ayar := [_ax, _ao, _kay, _tor, _ters]
		_or(_is)
		_is = []
		_ax = ayar[0]
		_ao = ayar[1]
		_kay = ayar[2]
		_tor = ayar[3]
		_ters = ayar[4]
	_elle = true
	return _yuzey(tur)


func _yuzey(tur: String) -> SurfaceTool:
	if not _st.has(tur):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[tur] = s
	return _st[tur]


## Cilalı pirinç, bakır, krom: koyu döşeme, açık tavan ve lamba şeridi yüzeyde bakışla döner. Kendi ışımaz: ton renge
## çarpılır, odanın ışığı neyse o kadar parlar (metalik malzemenin yansıtacağı ortam yok, düz sarı boya gibi duruyordu)
const METAL_KOD := """shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
void fragment() {
	vec3 mt = pow(COLOR.rgb, vec3(1.18));      // Compatibility çizicide köşe rengi olduğu gibi kullanılır (sRGB çevrimi pirinci kahverengi yapıyordu)
	vec3 mn = normalize(NORMAL);
	vec3 mr = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, mn), 0.0)).xyz);
	float mk = mix(0.34, 0.74, smoothstep(-0.80, -0.04, mr.y));
	mk *= 1.0 - 0.45 * smoothstep(0.10, 0.01, abs(mr.y + 0.10));
	mk += (0.62 + 0.30 * sin(atan(mr.x, mr.z) * 2.0 + 0.6)) * smoothstep(0.26, 0.40, mr.y) * smoothstep(0.74, 0.54, mr.y);
	mk += 0.30 * smoothstep(0.72, 1.0, mr.y);
	float mf = pow(1.0 - clamp(dot(mn, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = min(mix(mt * mk, vec3(dot(mt, vec3(0.35))) + mt * 0.4, mf * 0.45), vec3(0.95));
	ROUGHNESS = 0.26;
	SPECULAR = 0.72;
}
"""


static func malzeme(tur: String) -> Material:
	if tur == "metal" and not _mal.has(tur):
		var sm := ShaderMaterial.new()
		sm.shader = Shader.new()
		sm.shader.code = METAL_KOD
		_mal[tur] = sm
	if not _mal.has(tur):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = {"mat": 0.82, "parlak": 0.32, "cam": 0.08, "golge": 1.0, "ahsap": 0.42}[tur]
		m.metallic_specular = {"mat": 0.35, "parlak": 0.6, "cam": 0.7, "golge": 0.0, "ahsap": 0.45}[tur]
		if tur == "ahsap":      # cilalı ağaç: damar dokusu köşe rengiyle çarpılır, damar parçanın uzun ekseni boyunca (UV: _damar)
			m.albedo_texture = Props.agac_doku()
			m.albedo_color = Color(1.14, 1.14, 1.14)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if tur == "cam":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		elif tur == "golge":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.render_priority = -1
		_mal[tur] = m
	return _mal[tur]


func kur(ebeveyn: Node3D) -> void:
	var ag := _aglar()
	for tur: String in ag:
		var mi := MeshInstance3D.new()
		mi.name = "Ofis_" + tur
		mi.set_meta("birlesik", true)      # birleşik ağ: görüş denetimi üçgenlerine bakar
		var m := ArrayMesh.new()
		if not (ag[tur] as Array).is_empty():
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ag[tur])
		mi.mesh = m
		mi.material_override = malzeme(tur)
		if tur in ["cam", "golge"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ebeveyn.add_child(mi)


# ---------------------------------------------------------------- iş listesi, kayıt

## {tür: yüzey dizileri}: kayıttan ya da örerek. Yığın boşalır
func _aglar() -> Dictionary:
	var l := _is
	var elle := _elle
	_is = []
	_elle = false
	var t0 := Time.get_ticks_usec()
	var yol := ""
	if not elle and not l.is_empty() and not OS.has_environment("OFIS_KAYIT0"):
		yol = DIR + _anahtar(l)
		var v: Variant = null
		var f := FileAccess.open_compressed(KodImza.oku_yolu(yol), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		if f:
			v = f.get_var(false)
		if v is Dictionary and not (v as Dictionary).is_empty():
			say["oku"] += 1
			say["oku_us"] += Time.get_ticks_usec() - t0
			if OS.has_environment("OFIS_SINA"):
				_sina(l, v)
			return v
	var ag := {}
	if elle or l.size() < BOL_EN_AZ or not OS.get_thread_caller_id() == OS.get_main_thread_id() or OS.has_environment("OFIS_TEK"):
		_or(l)
		ag = _topla()
	else:
		ag = _bolerek(l)
	var us := Time.get_ticks_usec() - t0
	say["or"] += 1
	say["or_us"] += us
	if elle:      # kayda giremeyen yığın (dışarıdan yazılan)
		say["elle"] += 1
		say["elle_us"] += us
	if yol != "" and us > YAZ_US:
		DirAccess.make_dir_recursive_absolute(DIR)
		load("res://scripts/world/ist/sokak.gd").arka_yaz(yol, ag)
		Buda.iste(DIR.trim_suffix("/"), "^[0-9a-f]{8}_[0-9a-f]{32}\\.bin$", func() -> Array: return [_tuz])
	return ag


static func _anahtar(l: Array) -> String:
	if _tuz == "":
		_tuz = KodImza.al("ofis_ag", ["res://scripts/level/ofis.gd"]).md5_text().left(8) + "_"
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(var_to_bytes(l))
	return _tuz + h.finish().hex_encode() + ".bin"


func _topla() -> Dictionary:
	var ag := {}
	for tur: String in _st:
		var s := _st[tur] as SurfaceTool
		s.index()
		ag[tur] = s.commit_to_arrays()
	_st.clear()
	return ag


## Liste sırası korunarak parçalara bölünür, her parça ayrı çekirdekte örülür, sonra uç uca eklenir (saydam yüzeyin çizim sırası değişmez)
func _bolerek(l: Array) -> Dictionary:
	var n := clampi(l.size() / 24, 2, maxi(2, OS.get_processor_count() - 1))
	var par: Array = []
	par.resize(n)
	var kendi: GDScript = get_script()
	Bekle.obek(WorkerThreadPool.add_group_task(func(i: int) -> void:
		var o: RefCounted = kendi.new()
		o._or(l.slice(l.size() * i / n, l.size() * (i + 1) / n))
		par[i] = o._topla(), n, -1, true, "ofis_or"))
	var turler: Array = []      # ilk görülme sırası: tek parçada örülenle aynı
	for a: Dictionary in par:
		for tur: String in a:
			if not tur in turler:
				turler.append(tur)
	var ag := {}
	var ote: Array = []      # ayrı dizi: öbür çekirdekler par'dan okurken yazılmaz
	ote.resize(n)
	Bekle.obek(WorkerThreadPool.add_group_task(func(i: int) -> void:
		ote[i] = _otele(par, i), n, -1, true, "ofis_or"))
	for tur: String in turler:
		var d: Array = []
		for a: Dictionary in ote:
			if not a.has(tur):
				continue
			if d.is_empty():
				d = a[tur]
				continue
			for k in Mesh.ARRAY_MAX:
				if a[tur][k] != null:
					var x: Variant = d[k]
					d[k] = null
					x.append_array(a[tur][k])
					d[k] = x
		ag[tur] = d
	return ag


## i'inci parçanın köşe sıraları, kendinden önceki parçaların köşe sayısı kadar ötelenir
static func _otele(par: Array, i: int) -> Dictionary:
	var c := {}
	for tur: String in par[i]:
		var on := 0
		for k in i:
			if (par[k] as Dictionary).has(tur):
				on += (par[k][tur][Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var d: Array = (par[i][tur] as Array).duplicate()
		var ix: PackedInt32Array = d[Mesh.ARRAY_INDEX]
		if on > 0:
			for q in ix.size():
				ix[q] += on
			d[Mesh.ARRAY_INDEX] = ix
		c[tur] = d
	return c


## OFIS_SINA=1: kayıttan gelen, tek parçada örülenle karşılaştırılır
func _sina(l: Array, v: Dictionary) -> void:
	var o: RefCounted = (get_script() as GDScript).new()
	o._or(l)
	var a: Dictionary = {}
	for tur: String in o._st:
		a[tur] = _acik((o._st[tur] as SurfaceTool).commit_to_arrays())
	var ayni := a.keys() == v.keys()
	for tur: String in a:
		ayni = ayni and v.has(tur) and var_to_bytes(_acik(v[tur])) == var_to_bytes(a[tur])
	if not ayni:
		say["tutmayan"] += 1
		print("OFISKAYIT TUTMADI is=%d turler=%s / %s" % [l.size(), a.keys(), v.keys()])


## Sıralı yüzeyi köşe köşe açar: üçgen üçgen karşılaştırmak için
static func _acik(d: Array) -> Array:
	var ix: Variant = d[Mesh.ARRAY_INDEX]
	if ix == null or (ix as PackedInt32Array).is_empty():
		return [d[Mesh.ARRAY_VERTEX], d[Mesh.ARRAY_NORMAL], d[Mesh.ARRAY_COLOR], d[Mesh.ARRAY_TEX_UV]]
	var r: Array = []
	for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
		if d[k] == null:
			r.append(null)
			continue
		var y: Variant = d[k].duplicate()
		y.resize((ix as PackedInt32Array).size())
		for q in (ix as PackedInt32Array).size():
			y[q] = d[k][ix[q]]
		r.append(y)
	return r


func _or(l: Array) -> void:
	if l.is_empty():
		return
	var a := agac
	for e: Array in l:
		agac = e[1]
		var d: Array = e[2]
		match e[0]:
			"kutu":
				_kutu(d[0], d[1], d[2], d[3], d[4], d[5], d[6])
			"torna":
				_torna(d[0], d[1], d[2], d[3], d[4])
			"kabuk":
				_kabuk(d[0], d[1], d[2], d[3], d[4], d[5], d[6])
			"golge":
				_golge(d[0], d[1], d[2], d[3], d[4], d[5])
			"golge_x":
				_golge_x(d[0], d[1], d[2], d[3], d[4])
			"tuslar":
				_tuslar(d[0])
			"tuslar2":
				_tuslar2(d[0])
			"yazi":
				_yazi(d[0])
			"yaprak":
				_yaprak(d[0], d[1], d[2])
			"dort":
				_ax = Vector3.ZERO
				_dort(d[0], d[1], d[2], d[3], d[4])
			"pahli":
				_pahli(d[0], d[1], d[2], d[3], d[4], d[5], d[6])
	agac = a


# ---------------------------------------------------------------- temel ağlar

## Ağaç damarı: agac = true yapılan yığında ceviz, meşe renkli parçalar "ahsap" malzemesine geçer (plastik gibi düz kahverengiydi).
## Yalnız mobilya kuran işlevlerde açılır; şapka, çanta gibi kahverengi eşya etkilenmez
var agac := false
var _ax := Vector3.ZERO          # damarın yönü (parçanın uzun ekseni); sıfırsa UV yazılmaz
var _ao := Vector3.ZERO
var _kay := Vector2.ZERO         # parçadan parçaya değişen başlangıç: yan yana iki tahta aynı damarı taşımaz
var _tor := false
var _ters := Transform3D.IDENTITY


static func agac_renk(c: Color) -> bool:
	var t := c.h * 360.0
	return t >= 14.0 and t <= 36.0 and c.s >= 0.15 and c.s <= 0.75 and c.v >= 0.12 and c.v <= 0.66


func _ag(tur: String, renk: Color, xf: Transform3D, boy: Vector3, donuk := false) -> String:
	_ax = Vector3.ZERO
	if tur != "ahsap":
		if not agac or not tur in ["mat", "parlak"] or boy[boy.max_axis_index()] < 0.10 or not agac_renk(renk):
			return tur
	_ax = xf.basis[1 if donuk else boy.max_axis_index()].normalized()
	_ao = xf.origin
	_kay = Vector2(fposmod(_ao.dot(Vector3(3.17, 5.71, 2.39)), 1.0), fposmod(_ao.dot(Vector3(7.13, 2.93, 4.47)), 1.0))
	_tor = donuk
	if donuk:
		_ters = xf.affine_inverse()
	return "ahsap"


func _damar(p: Array, n: Vector3) -> Array:
	var r: Array = []
	if _tor:
		var ilk := INF
		for q: Vector3 in p:
			var y := _ters * q
			var a := atan2(y.z, y.x)
			a = a if ilk == INF else ilk + wrapf(a - ilk, -PI, PI)
			if ilk == INF:
				ilk = a
			r.append(Vector2((q - _ao).dot(_ax) * 0.32 + _kay.x, a * 0.14 + _kay.y))
		return r
	var c := n.cross(_ax)
	var u := _ax
	var k := 0.32
	if c.length() < 0.35:      # uç kesiti: enine damar
		u = n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		c = n.cross(u)
		k = 2.6
	c = c.normalized()
	for q: Vector3 in p:
		r.append(Vector2((q - _ao).dot(u) * k + _kay.x, (q - _ao).dot(c) * 2.6 + _kay.y))
	return r


func _ucgen(s: SurfaceTool, p: Array, n: Array, c: Color) -> void:
	# ön yüz saat yönü: köşe sırası normale göre düzeltilir
	var g: Vector3 = ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0])
	if g.length_squared() < 1e-14:
		return
	var ters := g.dot((n[0] as Vector3) + n[1] + n[2]) > 0.0
	var uv: Array = [] if _ax == Vector3.ZERO else _damar(p, ((n[0] as Vector3) + n[1] + n[2]).normalized())
	for i: int in ([0, 2, 1] if ters else [0, 1, 2]):
		if not uv.is_empty():
			s.set_uv(uv[i])
		s.set_color(c)
		s.set_normal(n[i])
		s.add_vertex(p[i])


## Tek dörtgen: p dört köşe, n dört normal, ikisi de t'nin yerelinde
func dort(tur: String, t: Transform3D, p: Array, n: Array, c: Color) -> void:
	_is.append(["dort", agac, [tur, t, p.duplicate(), n.duplicate(), c]])


func _dort(tur: String, t: Transform3D, p: Array, n: Array, c: Color) -> void:
	var s := _yuzey(tur)
	var v: Array = []
	var m: Array = []
	for k in 4:
		v.append(t * (p[k] as Vector3))
		m.append((t.basis * (n[k] as Vector3)).normalized())
	_ucgen(s, [v[0], v[1], v[2]], [m[0], m[1], m[2]], c)
	_ucgen(s, [v[0], v[2], v[3]], [m[0], m[2], m[3]], c)


## Önü pahlı levha, arka yüzü yok (yüzlerce kez tekrarlanan çekmece yüzü için az üçgen). Yerelde +Z'ye bakar
func pahli(t: Transform3D, w: float, h: float, d: float, r: float, c: Color, tur := "mat") -> void:
	_is.append(["pahli", agac, [t, w, h, d, r, c, tur]])


func _pahli(t: Transform3D, w: float, h: float, d: float, r: float, c: Color, tur: String) -> void:
	tur = _ag(tur, c, t, Vector3(w, h, d))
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
		_dort(tur, t, [a[i], a[j], a[j] + e, a[i] + e], [n, n, n, n], c)
		_dort(tur, t, [a[i] + e, a[j] + e, ic[j], ic[i]], [eg, eg, eg, eg], c.lightened(0.06))
	var z := Vector3.BACK
	_dort(tur, t, ic, [z, z, z, z], c)
	_ax = Vector3.ZERO


## Kenarı yuvarlatılmış kutu. bukum: x² ile z'ye (sırtlık, ekran), y² ile z'ye eğrilik; bol: eğrilik için ara kesit sayısı
func kutu(xf: Transform3D, boy: Vector3, r: float, renk: Color, tur := "mat", bukum := Vector2.ZERO, bol := 1) -> void:
	_is.append(["kutu", agac, [xf, boy, r, renk, tur, bukum, bol]])


func _kutu(xf: Transform3D, boy: Vector3, r: float, renk: Color, tur: String, bukum: Vector2, bol: int) -> void:
	tur = _ag(tur, renk, xf, boy)
	var s := _yuzey(tur)
	var h := boy * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.98)
	var ic := h - Vector3.ONE * r
	var ks: Array = []
	for e in 3:
		var l: Array = [-h[e]]
		for i in bol + 1:
			l.append(lerpf(-ic[e], ic[e], float(i) / bol))
		l.append(h[e])
		ks.append(l)
	var nb := xf.basis.orthonormalized()
	for e in 3:
		var u := (e + 1) % 3
		var v := (e + 2) % 3
		for yon: float in [-1.0, 1.0]:
			for i in (ks[u] as Array).size() - 1:
				for j in (ks[v] as Array).size() - 1:
					var ps: Array = []
					var ns: Array = []
					for q: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
						var p := Vector3.ZERO
						p[e] = h[e] * yon
						p[u] = ks[u][q[0]]
						p[v] = ks[v][q[1]]
						var c := p.clamp(-ic, ic)
						var n := (p - c).normalized()
						var w := c + n * r
						n = (n - Vector3(2.0 * bukum.x * w.x, 2.0 * bukum.y * w.y, 0.0) * n.z).normalized()
						w.z += bukum.x * w.x * w.x + bukum.y * w.y * w.y
						ps.append(xf * w)
						ns.append(nb * n)
					_ucgen(s, [ps[0], ps[1], ps[2]], [ns[0], ns[1], ns[2]], renk)
					_ucgen(s, [ps[0], ps[2], ps[3]], [ns[0], ns[2], ns[3]], renk)
	_ax = Vector3.ZERO


## Çevrilmiş kesit: prof = [[yarıçap, y], …] aşağıdan yukarı (dış yüz)
func torna(xf: Transform3D, prof: Array, renk: Color, n := 14, tur := "mat") -> void:
	_is.append(["torna", agac, [xf, prof.duplicate(true), renk, n, tur]])


func _torna(xf: Transform3D, prof: Array, renk: Color, n: int, tur: String) -> void:
	tur = _ag(tur, renk, xf, Vector3(0, float(prof[-1][1]) - float(prof[0][1]), 0), true)
	var s := _yuzey(tur)
	var nb := xf.basis.orthonormalized()
	# Kesitin yön vektörleri: 40 dereceden az kırılan komşu dilimler yumuşak geçer (bardak, çan, çaydanlık kuşak kuşaktı)
	var yon: Array = []
	for k in prof.size() - 1:
		yon.append(Vector2(float(prof[k + 1][1]) - float(prof[k][1]), float(prof[k][0]) - float(prof[k + 1][0])).normalized())
	for k in prof.size() - 1:
		var a: Array = prof[k]
		var b: Array = prof[k + 1]
		var eg: Vector2 = yon[k]
		if eg.length() < 0.5:
			continue
		var ea := eg
		var eb := eg
		if k > 0 and eg.dot(yon[k - 1]) > 0.766:
			ea = (eg + (yon[k - 1] as Vector2)).normalized()
		if k < yon.size() - 1 and eg.dot(yon[k + 1]) > 0.766:
			eb = (eg + (yon[k + 1] as Vector2)).normalized()
		for i in n:
			var t0 := TAU * i / n
			var t1 := TAU * (i + 1) / n
			var d0 := Vector3(cos(t0), 0, sin(t0))
			var d1 := Vector3(cos(t1), 0, sin(t1))
			var n0 := nb * (d0 * ea.x + Vector3.UP * ea.y)
			var n1 := nb * (d1 * ea.x + Vector3.UP * ea.y)
			var n2 := nb * (d1 * eb.x + Vector3.UP * eb.y)
			var n3 := nb * (d0 * eb.x + Vector3.UP * eb.y)
			var p0 := xf * (d0 * float(a[0]) + Vector3.UP * float(a[1]))
			var p1 := xf * (d1 * float(a[0]) + Vector3.UP * float(a[1]))
			var p2 := xf * (d1 * float(b[0]) + Vector3.UP * float(b[1]))
			var p3 := xf * (d0 * float(b[0]) + Vector3.UP * float(b[1]))
			_ucgen(s, [p0, p1, p2], [n0, n1, n2], renk)
			_ucgen(s, [p0, p2, p3], [n0, n2, n3], renk)
	_ax = Vector3.ZERO


## İki nokta arası boru
func boru(a: Vector3, b: Vector3, r: float, renk: Color, tur := "mat", n := 8) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	torna(Transform3D(Basis(x, y, x.cross(y)), a), [[0.0, 0.0], [r, 0.0], [r, a.distance_to(b)], [0.0, a.distance_to(b)]], renk, n, tur)


## Izgara yüzey: f(u, v) → nokta; v çevreyi dolanıyorsa sar. ters: içe bakan yüz (kapüşonun astarı)
func kabuk(xf: Transform3D, f: Callable, nu: int, nv: int, renk: Callable, sar := true, ters := false, tur := "parlak") -> void:
	var p: Array = []
	for i in nu + 1:
		var s: Array = []
		for j in nv + 1:
			s.append(xf * (f.call(float(i) / nu, float(j) / nv) as Vector3))
		p.append(s)
	var c := PackedColorArray()
	for i in nu:
		for j in nv:
			c.append(renk.call((i + 0.5) / nu, (j + 0.5) / nv))
	_is.append(["kabuk", agac, [p, c, nu, nv, sar, ters, tur]])


func _kabuk(p: Array, renkler: PackedColorArray, nu: int, nv: int, sar: bool, ters: bool, tur: String) -> void:
	var nr: Array = []
	for i in nu + 1:
		var s: Array = []
		for j in nv + 1:
			var a: Vector3 = p[mini(i + 1, nu)][j] - p[maxi(i - 1, 0)][j]
			var sag := (1 if j == nv else j + 1) if sar else mini(j + 1, nv)
			var sol := (nv - 1 if j == 0 else j - 1) if sar else maxi(j - 1, 0)
			var b: Vector3 = p[i][sag] - p[i][sol]
			s.append(b.cross(a).normalized() * (-1.0 if ters else 1.0))
		nr.append(s)
	var st := _yuzey(tur)
	for i in nu:
		for j in nv:
			var c := renkler[i * nv + j]
			_ucgen(st, [p[i][j], p[i][j + 1], p[i + 1][j + 1]], [nr[i][j], nr[i][j + 1], nr[i + 1][j + 1]], c)
			_ucgen(st, [p[i][j], p[i + 1][j + 1], p[i + 1][j]], [nr[i][j], nr[i + 1][j + 1], nr[i + 1][j]], c)


func _yer(p: Vector3, yaw := 0.0, egim := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_euler(egim * (PI / 180.0)), p)


## Değme gölgesi: eşyanın altında, kenarı yumuşak koyuluk (içeride güneş gölgesi yok, eşya havada duruyordu)
func golge(p: Vector3, yaw: float, en: float, boy: float, koyu := 0.42, yumusak := 0.22) -> void:
	_is.append(["golge", agac, [p, yaw, en, boy, koyu, yumusak]])


func _golge(p: Vector3, yaw: float, en: float, boy: float, koyu: float, yumusak: float) -> void:
	var s := _yuzey("golge")
	var t := _yer(p + Vector3(0, 0.0065, 0), yaw)
	var xs := [-en * 0.5 - yumusak, -en * 0.5 + yumusak * 0.4, en * 0.5 - yumusak * 0.4, en * 0.5 + yumusak]
	var zs := [-boy * 0.5 - yumusak, -boy * 0.5 + yumusak * 0.4, boy * 0.5 - yumusak * 0.4, boy * 0.5 + yumusak]
	for i in 3:
		for j in 3:
			var q := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]
			# köşe karelerinde köşegen içeriden dışarıya: solma yuvarlak görünsün
			var sr: Array = [0, 1, 2, 0, 2, 3] if (i == j or i == 1 or j == 1) else [1, 2, 3, 1, 3, 0]
			for k in 2:
				var c: Array = [q[sr[k * 3]], q[sr[k * 3 + 1]], q[sr[k * 3 + 2]]]
				var v: Array = c.map(func(o: Array) -> Vector3: return t * Vector3(xs[o[0]], 0, zs[o[1]]))
				var ters: bool = ((v[1] as Vector3) - v[0]).cross((v[2] as Vector3) - v[0]).y > 0.0
				for m: int in ([0, 2, 1] if ters else [0, 1, 2]):
					var ic: bool = c[m][0] in [1, 2] and c[m][1] in [1, 2]
					s.set_color(Color(0.02, 0.025, 0.04, koyu if ic else 0.0))
					s.set_normal(Vector3.UP)
					s.add_vertex(v[m])


## Aynı yumuşak koyuluk herhangi bir yüzde (duvardaki pano, kâğıt): xf yerelinde yüzey XZ düzlemi, normal +Y
func golge_x(xf: Transform3D, en: float, boy: float, koyu := 0.42, yumusak := 0.05) -> void:
	_is.append(["golge_x", agac, [xf, en, boy, koyu, yumusak]])


func _golge_x(xf: Transform3D, en: float, boy: float, koyu: float, yumusak: float) -> void:
	var s := _yuzey("golge")
	var ic := minf(yumusak * 0.4, minf(en, boy) * 0.45)
	var xs := [-en * 0.5 - yumusak, -en * 0.5 + ic, en * 0.5 - ic, en * 0.5 + yumusak]
	var zs := [-boy * 0.5 - yumusak, -boy * 0.5 + ic, boy * 0.5 - ic, boy * 0.5 + yumusak]
	var n := xf.basis.y.normalized()
	for i in 3:
		for j in 3:
			var q := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]
			var sr: Array = [0, 1, 2, 0, 2, 3] if (i == j or i == 1 or j == 1) else [1, 2, 3, 1, 3, 0]
			for k in 2:
				var c: Array = [q[sr[k * 3]], q[sr[k * 3 + 1]], q[sr[k * 3 + 2]]]
				var v: Array = c.map(func(o: Array) -> Vector3: return xf * Vector3(xs[o[0]], 0, zs[o[1]]))
				var ters: bool = ((v[1] as Vector3) - v[0]).cross((v[2] as Vector3) - v[0]).dot(n) > 0.0
				for m: int in ([0, 2, 1] if ters else [0, 1, 2]):
					s.set_color(Color(0.02, 0.025, 0.04, koyu if (c[m][0] in [1, 2] and c[m][1] in [1, 2]) else 0.0))
					s.set_normal(n)
					s.add_vertex(v[m])


# ---------------------------------------------------------------- eşyalar (y 0 = zemin; önü +z)

const METAL := Color("c4c8cc")
const KOYU := Color("2b2d33")
const MESE := Color("c9a878")

## Çalışma masası: meşe tabla, metal ayak, üç çekmeceli keson, arkada kumaş bölme
func masa(p: Vector3, bolme := Color("6f8296"), en := 1.6, der := 0.8) -> void:
	golge(p, 0.0, en - 0.1, der - 0.05, 0.4, 0.3)
	golge(p + Vector3(-en * 0.5 + 0.36, 0.001, -0.04), 0.0, 0.4, 0.54, 0.5, 0.07)
	kutu(_yer(p + Vector3(0, 0.732, 0)), Vector3(en, 0.034, der), 0.012, MESE)
	for sx: float in [-1.0, 1.0]:
		var x := sx * (en * 0.5 - 0.09)
		kutu(_yer(p + Vector3(x, 0.018, 0)), Vector3(0.06, 0.036, der - 0.06), 0.012, METAL, "parlak")
		kutu(_yer(p + Vector3(x, 0.37, -0.02)), Vector3(0.05, 0.69, 0.09), 0.014, METAL, "parlak")
	kutu(_yer(p + Vector3(0, 0.67, -0.12)), Vector3(en - 0.22, 0.05, 0.04), 0.01, METAL, "parlak")
	var kx := p + Vector3(-en * 0.5 + 0.36, 0, -0.04)
	kutu(_yer(kx + Vector3(0, 0.33, 0)), Vector3(0.4, 0.56, 0.54), 0.012, Color("eceae6"))
	for k in 3:
		kutu(_yer(kx + Vector3(0, 0.145 + k * 0.185, 0.275)), Vector3(0.385, 0.172, 0.018), 0.007, Color("f6f4f0"))
		kutu(_yer(kx + Vector3(0, 0.2 + k * 0.185, 0.289)), Vector3(0.12, 0.012, 0.014), 0.005, Color("8a8e94"), "parlak")
	for sx: float in [-0.15, 0.15]:
		for sz: float in [-0.2, 0.2]:
			torna(_yer(kx + Vector3(sx, 0, sz)), [[0.0, 0.0], [0.024, 0.008], [0.024, 0.045], [0.0, 0.05]], KOYU, 8)
	kutu(_yer(p + Vector3(0, 0.93, -der * 0.5 - 0.03)), Vector3(en + 0.06, 0.52, 0.04), 0.018, bolme)
	for sx: float in [-0.5, 0.5]:
		kutu(_yer(p + Vector3(sx, 0.72, -der * 0.5 - 0.01)), Vector3(0.05, 0.1, 0.07), 0.01, METAL, "parlak")


## Tekerlekli koltuk (oturak üstü 0,48 m)
func koltuk(p: Vector3, yaw: float, renk := KOYU, kolcak := true) -> void:
	golge(p + Vector3(0, 0.002, 0), yaw, 0.42, 0.42, 0.42, 0.24)
	var t := _yer(p, yaw)
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		var u := Vector3(cos(a), 0, sin(a))
		boru(t * Vector3(0, 0.115, 0), t * (u * 0.29 + Vector3(0, 0.075, 0)), 0.019, METAL, "parlak", 8)
		var tek := t * (u * 0.29 + Vector3(0, 0.029, 0))
		var yan := (t.basis * u).cross(Vector3.UP).normalized()
		for s: float in [-1.0, 1.0]:
			boru(tek + yan * s * 0.006, tek + yan * s * 0.024, 0.029, KOYU, "mat", 12)
	torna(t, [[0.0, 0.085], [0.045, 0.09], [0.045, 0.15], [0.028, 0.16], [0.028, 0.29], [0.02, 0.29], [0.02, 0.4], [0.0, 0.4]], Color("6a6e74"), 12, "parlak")
	kutu(t * _yer(Vector3(0, 0.395, 0.0)), Vector3(0.22, 0.03, 0.26), 0.012, KOYU)
	kutu(t * _yer(Vector3(0, 0.442, 0.01)), Vector3(0.5, 0.085, 0.48), 0.04, renk, "mat", Vector2.ZERO, 2)
	# sırtlık: iki yanı öne kıvrık, bel yastıklı; oturak altından çelik kolla
	boru(t * Vector3(0, 0.39, -0.1), t * Vector3(0, 0.42, -0.29), 0.018, METAL, "parlak")
	boru(t * Vector3(0, 0.42, -0.29), t * Vector3(0, 0.74, -0.315), 0.018, METAL, "parlak")
	kutu(t * _yer(Vector3(0, 0.79, -0.28), 0.0, Vector3(-7, 0, 0)), Vector3(0.46, 0.52, 0.055), 0.026, renk, "mat", Vector2(0.75, 0.0), 6)
	if kolcak:
		for s: float in [-1.0, 1.0]:
			boru(t * Vector3(s * 0.2, 0.4, -0.02), t * Vector3(s * 0.285, 0.43, -0.02), 0.014, KOYU)
			boru(t * Vector3(s * 0.285, 0.43, -0.02), t * Vector3(s * 0.285, 0.655, -0.03), 0.014, KOYU)
			kutu(t * _yer(Vector3(s * 0.285, 0.67, 0.0)), Vector3(0.06, 0.028, 0.25), 0.013, KOYU)


static var _ekran_mat: StandardMaterial3D

## Ekran yüzü: resmin 2×2 panosundan biri (0 tablo, 1 gösterge, 2 posta, 3 kilit ekranı)
func yuz(ebeveyn: Node3D, xf: Transform3D, en: float, boy: float, pano: int) -> void:
	if _ekran_mat == null:
		_ekran_mat = StandardMaterial3D.new()
		_ekran_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ekran_mat.albedo_texture = load(D + "ofis_ekran.png")
		_ekran_mat.albedo_color = Color(0.86, 0.86, 0.86)
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o := Vector2((pano % 2) * 0.5, (pano / 2) * 0.5)
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		s.set_normal(Vector3.BACK)
		s.set_uv(o + q * 0.5 * 0.998)
		s.add_vertex(Vector3((q.x - 0.5) * en, (0.5 - q.y) * boy, 0))
	var mi := MeshInstance3D.new()
	mi.name = "Ofis_ekran"
	mi.mesh = s.commit()
	mi.material_override = _ekran_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ebeveyn.add_child(mi)
	mi.transform = xf


func ekran(ebeveyn: Node3D, p: Vector3, yaw: float, pano: int) -> void:
	var t := _yer(p, yaw)
	torna(t, [[0.0, 0.0], [0.115, 0.0], [0.115, 0.008], [0.03, 0.014], [0.0, 0.014]], Color("9a9ea4"), 22, "parlak")
	kutu(t * _yer(Vector3(0, 0.12, -0.02)), Vector3(0.045, 0.23, 0.018), 0.007, Color("9a9ea4"), "parlak")
	kutu(t * _yer(Vector3(0, 0.27, -0.005)), Vector3(0.2, 0.14, 0.03), 0.012, KOYU)
	kutu(t * _yer(Vector3(0, 0.285, 0.018)), Vector3(0.62, 0.365, 0.018), 0.006, Color("17181c"))
	yuz(ebeveyn, t * _yer(Vector3(0, 0.288, 0.0282)), 0.6, 0.338, pano)


## Klavye (tuşları tek tek) ve fare
func klavye(p: Vector3, yaw := 0.0) -> void:
	var t := _yer(p, yaw)
	kutu(t * _yer(Vector3(0, 0.008, 0)), Vector3(0.44, 0.014, 0.14), 0.005, Color("34363c"))
	_is.append(["tuslar", agac, [t]])
	torna(Transform3D(t.basis * Basis.from_scale(Vector3(0.032, 0.03, 0.054)), t * Vector3(0.31, 0.0, 0.02)), [[1.0, 0.0], [0.98, 0.3], [0.85, 0.62], [0.6, 0.86], [0.3, 0.97], [0.0, 1.0]], KOYU, 14)


func _tuslar(t: Transform3D) -> void:
	var s := _yuzey("mat")
	for r in 5:
		var x := -0.21
		while x < 0.205:
			var w := 0.105 if r == 4 and absf(x + 0.075) < 0.012 else 0.0185
			var c := t * Vector3(x + w * 0.5, 0.015, -0.052 + r * 0.0255)
			_tus(s, t.basis, c, Vector3(w * 0.46, 0.006, 0.0105), Color("50535b") if r > 0 else Color("454850"))
			x += w + 0.0025


func _tus(s: SurfaceTool, b: Basis, c: Vector3, h: Vector3, renk: Color) -> void:
	var u: Array = []
	var a: Array = []
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		u.append(c + b * Vector3(q.x * h.x * 0.86, h.y, q.y * h.z * 0.84))
		a.append(c + b * Vector3(q.x * h.x, 0, q.y * h.z))
	var up := b.y
	_ucgen(s, [u[0], u[1], u[2]], [up, up, up], renk)
	_ucgen(s, [u[0], u[2], u[3]], [up, up, up], renk)
	for i in 4:
		var j := (i + 1) % 4
		var n: Vector3 = ((u[i] as Vector3) + (u[j] as Vector3)) * 0.5 - c
		n = (n - up * n.dot(up)).normalized()
		_ucgen(s, [a[i], a[j], u[j]], [n, n, n], renk.darkened(0.25))
		_ucgen(s, [a[i], u[j], u[i]], [n, n, n], renk.darkened(0.25))


## Kulplu kupa (içi boş, içinde kahve)
func kupa(p: Vector3, yaw: float, renk: Color) -> void:
	var t := _yer(p, yaw)
	torna(t, [[0.0, 0.0], [0.034, 0.0], [0.039, 0.006], [0.04, 0.094], [0.038, 0.097], [0.036, 0.094], [0.036, 0.078]], renk, 18, "parlak")
	torna(t, [[0.036, 0.079], [0.0, 0.079]], Color("3a2416"), 18, "parlak")
	var on := Vector3.ZERO
	for i in 8:
		var a := lerpf(-PI * 0.5, PI * 0.5, i / 7.0)
		var q := t * Vector3(0.038 + cos(a) * 0.026, 0.049 + sin(a) * 0.029, 0)
		if i > 0:
			boru(on, q, 0.0052, renk, "parlak", 7)
		on = q


## İnce belli çay bardağı, tabağı ve kaşığıyla
func cay(p: Vector3, yaw := 0.0) -> void:
	var t := _yer(p, yaw)
	torna(t, [[0.0, 0.001], [0.03, 0.001], [0.052, 0.009], [0.054, 0.012], [0.03, 0.006], [0.0, 0.006]], Color("f2eee6"), 20, "parlak")
	# Çay camın içini doldurur: üstüne beyazımsı cam kabuk konunca pembe plastik gibi duruyordu. Kabuk yalnız çayın üstünde ve dipte
	torna(t, [[0.0, 0.0125], [0.0205, 0.0125], [0.0248, 0.024], [0.0225, 0.034]], Color("6e1a08"), 20, "parlak")
	torna(t, [[0.0225, 0.034], [0.0178, 0.045], [0.0198, 0.056]], Color("8a260c"), 20, "parlak")
	torna(t, [[0.0198, 0.056], [0.0238, 0.071], [0.0236, 0.072], [0.0, 0.0715]], Color("a8380f"), 20, "parlak")
	torna(t, [[0.0, 0.0065], [0.0215, 0.0065], [0.0225, 0.009], [0.0208, 0.0125]], Color("e6e2dc"), 20, "parlak")
	torna(t, [[0.0240, 0.071], [0.0272, 0.0885], [0.0266, 0.0892], [0.0232, 0.072]], Color(0.94, 0.97, 1.0, 0.34), 20, "cam")
	boru(t * Vector3(0.036, 0.013, -0.045), t * Vector3(0.036, 0.016, 0.03), 0.0022, METAL, "parlak", 6)
	torna(t * Transform3D(Basis.from_scale(Vector3(0.009, 0.003, 0.014)), Vector3(0.036, 0.012, -0.052)), [[0.0, -1.0], [0.8, -0.5], [1.0, 0.0], [0.8, 0.5], [0.0, 1.0]], METAL, 10, "parlak")


## Kâğıt: ucu hafif kalkık yaprak
func kagit(p: Vector3, yaw: float, renk := Color("f6f3ec"), yazi := true) -> void:
	var t := _yer(p, yaw)
	kutu(t, Vector3(0.21, 0.0022, 0.297), 0.001, renk)
	if not yazi:
		return
	_is.append(["yazi", agac, [t]])


func _yazi(t: Transform3D) -> void:
	var s := _yuzey("mat")
	for k in 9:
		var w := 0.15 - 0.05 * float((k * 7) % 3) * 0.5
		var z := -0.115 + k * 0.024
		var y := 0.0014
		var h := 0.0035 if k > 0 else 0.007
		var c := Color("8a909a") if k > 0 else Color("3a4a6a")
		var q := [t * Vector3(-0.08, y, z - h), t * Vector3(-0.08 + w, y, z - h), t * Vector3(-0.08 + w, y, z + h), t * Vector3(-0.08, y, z + h)]
		_ucgen(s, [q[0], q[1], q[2]], [Vector3.UP, Vector3.UP, Vector3.UP], c)
		_ucgen(s, [q[0], q[2], q[3]], [Vector3.UP, Vector3.UP, Vector3.UP], c)


## Kalemlik
func kalemlik(p: Vector3) -> void:
	torna(_yer(p), [[0.0, 0.0], [0.036, 0.0], [0.038, 0.003], [0.038, 0.1], [0.035, 0.1], [0.034, 0.02], [0.0, 0.02]], KOYU, 16)
	for k in 5:
		var a := TAU * k / 5.0 + 0.4
		var d := p + Vector3(cos(a) * 0.012, 0.015, sin(a) * 0.012)
		var u := p + Vector3(cos(a) * 0.038, 0.155 + (k % 3) * 0.012, sin(a) * 0.038)
		boru(d, u, 0.0042, [Color("d8a020"), Color("2f5fa8"), Color("b3262d"), Color("2b2d33"), Color("3a7a4a")][k], "parlak", 7)


## Salon bitkisi: kavisli geniş yapraklar, saksıda toprak
func bitki(p: Vector3, boy: float, tohum: int) -> void:
	golge(p, 0.0, 0.34, 0.34, 0.5, 0.2)
	torna(_yer(p), [[0.0, 0.0], [0.15, 0.0], [0.165, 0.02], [0.205, 0.4], [0.21, 0.43], [0.195, 0.43], [0.19, 0.38]], Color("d9d4ca"), 22)
	torna(_yer(p), [[0.19, 0.385], [0.0, 0.395]], Color("3a2a1e"), 18)
	_is.append(["yaprak", agac, [p, boy, tohum]])


func _yaprak(p: Vector3, boy: float, tohum: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var s := _yuzey("mat")
	for k in 22:
		var a := k * 2.39996 + rng.randf_range(-0.25, 0.25)
		var L := boy * rng.randf_range(0.55, 1.0) * (0.75 + 0.35 * (1.0 - k / 22.0))
		var dik := deg_to_rad(lerpf(82.0, 48.0, k / 22.0) + rng.randf_range(-6, 6))
		var renk := Color("3c6e38").lerp(Color("6a9a4c"), rng.randf())
		var u := Vector3(cos(a), 0, sin(a))
		var yan := u.cross(Vector3.UP).normalized()
		var q := p + Vector3(0, 0.39, 0) + u * 0.04
		var dir := dik
		var on: Array = []
		for i in 9:
			var f := i / 8.0
			var w := L * 0.105 * (0.16 if f < 0.32 else sin(PI * clampf((f - 0.3) / 0.7, 0.03, 0.995)))
			var yon := u * cos(dir) + Vector3.UP * sin(dir)
			var nn := (Vector3.UP * cos(dir) - u * sin(dir)).normalized()
			var kes := [q - yan * w + nn * w * 0.35, q, q + yan * w + nn * w * 0.35, nn]
			if i > 0:
				for j in 2:
					var n0 := (nn + yan * (0.35 if j == 0 else -0.35)).normalized()
					var c := renk.darkened(0.16 if j == 0 else 0.0)
					for yz: float in [1.0, -1.0]:
						var m := n0 * yz
						_ucgen(s, [on[j], on[j + 1], kes[j + 1]], [m, m, m], c)
						_ucgen(s, [on[j], kes[j + 1], kes[j]], [m, m, m], c)
			on = kes
			q += yon * L / 8.0
			dir -= deg_to_rad(9.0 + 5.0 * f)


## Dosya dolabı (önü +x tarafına bakar: yaw 90)
func dolap(p: Vector3, yaw: float, renk := Color("dfe0de")) -> void:
	golge(p, yaw, 0.88, 0.5, 0.5, 0.16)
	var t := _yer(p, yaw)
	kutu(t * _yer(Vector3(0, 0.68, 0)), Vector3(0.88, 1.28, 0.46), 0.012, renk)
	kutu(t * _yer(Vector3(0, 0.025, -0.01)), Vector3(0.84, 0.05, 0.4), 0.005, KOYU)
	for k in 3:
		var y := 0.265 + k * 0.415
		kutu(t * _yer(Vector3(0, y, 0.236)), Vector3(0.85, 0.4, 0.02), 0.008, renk.lightened(0.25))
		kutu(t * _yer(Vector3(0, y + 0.13, 0.252)), Vector3(0.18, 0.016, 0.02), 0.007, Color("8a8e94"), "parlak")
		kutu(t * _yer(Vector3(0, y + 0.045, 0.248)), Vector3(0.11, 0.045, 0.006), 0.002, Color("f8f6f0"))


## Su sebili
func sebil(p: Vector3, yaw: float) -> void:
	golge(p, yaw, 0.32, 0.34, 0.5, 0.14)
	var t := _yer(p, yaw)
	kutu(t * _yer(Vector3(0, 0.5, 0)), Vector3(0.32, 1.0, 0.33), 0.03, Color("f0f0ee"), "parlak")
	kutu(t * _yer(Vector3(0, 0.78, 0.155)), Vector3(0.24, 0.24, 0.03), 0.01, Color("4a4e56"))
	for k in 2:
		boru(t * Vector3(-0.055 + k * 0.11, 0.83, 0.17), t * Vector3(-0.055 + k * 0.11, 0.8, 0.215), 0.012, [Color("2f6fc0"), Color("c03a30")][k], "parlak", 10)
	kutu(t * _yer(Vector3(0, 0.675, 0.19)), Vector3(0.22, 0.016, 0.09), 0.006, Color("8a8e94"))
	torna(t, [[0.05, 1.0], [0.06, 1.03], [0.13, 1.09], [0.135, 1.12], [0.128, 1.15], [0.135, 1.18], [0.135, 1.26], [0.128, 1.28], [0.135, 1.3], [0.13, 1.38], [0.1, 1.41], [0.0, 1.41]], Color(0.45, 0.72, 0.92, 0.55), 22, "cam")
	for k in 4:
		torna(t * _yer(Vector3(0.195, 0.72 + k * 0.03, 0.02)), [[0.0, 0.0], [0.024, 0.0], [0.034, 0.075], [0.031, 0.075]], Color("f8f8f6"), 12)


## Ayaklı yazıcı
func yazici(p: Vector3, yaw: float) -> void:
	golge(p, yaw, 0.58, 0.58, 0.5, 0.16)
	var t := _yer(p, yaw)
	kutu(t * _yer(Vector3(0, 0.38, 0)), Vector3(0.6, 0.7, 0.58), 0.02, Color("e4e4e2"))
	for k in 2:
		kutu(t * _yer(Vector3(0, 0.2 + k * 0.23, 0.293)), Vector3(0.56, 0.2, 0.018), 0.007, Color("f0f0ee"))
		kutu(t * _yer(Vector3(0, 0.26 + k * 0.23, 0.303)), Vector3(0.2, 0.022, 0.012), 0.005, Color("5a5e66"))
	for sx: float in [-0.24, 0.24]:
		for sz: float in [-0.22, 0.22]:
			torna(_yer(t * Vector3(sx, 0, sz)), [[0.0, 0.0], [0.028, 0.004], [0.028, 0.04], [0.0, 0.05]], KOYU, 8)
	kutu(t * _yer(Vector3(0, 0.8, -0.03)), Vector3(0.6, 0.13, 0.5), 0.02, Color("4e525a"))
	kutu(t * _yer(Vector3(0, 0.955, -0.02)), Vector3(0.6, 0.15, 0.54), 0.02, Color("eaeae8"))
	kutu(t * _yer(Vector3(0, 1.055, -0.04)), Vector3(0.56, 0.05, 0.48), 0.02, Color("4e525a"))
	kutu(t * _yer(Vector3(0.18, 1.06, 0.27), 0.0, Vector3(38, 0, 0)), Vector3(0.2, 0.012, 0.12), 0.005, Color("22252c"))
	for k in 3:
		kagit(t * Vector3(-0.05 + k * 0.012, 0.874 + k * 0.003, 0.12 + k * 0.02), rad_to_deg(t.basis.get_euler().y) + 90.0, Color("f8f6f0"), k == 2)


## Duvar saati: 09:05
func saat(p: Vector3, yaw := 0.0, r := 0.2, sa := 9, dk := 5) -> void:
	var t := _yer(p, yaw) * Transform3D(Basis.from_euler(Vector3(PI * 0.5, 0, 0)), Vector3.ZERO)
	torna(t, [[r, 0.0], [r * 1.08, 0.01], [r * 1.08, 0.035], [r * 1.0, 0.045], [r * 0.96, 0.03]], KOYU, 36, "parlak")
	torna(t, [[r * 0.98, 0.026], [0.0, 0.026]], Color("fbfaf6"), 36)
	var d := _yer(p, yaw)
	for k in 12:
		var a := TAU * k / 12.0
		var u := Vector3(sin(a), cos(a), 0)
		kutu(d * Transform3D(Basis(Vector3.BACK, -a), u * r * 0.85 + Vector3(0, 0, 0.028)), Vector3(0.008 if k % 3 else 0.014, r * 0.12, 0.003), 0.001, Color("2b2d33"))
	for q: Array in [[TAU * (sa % 12 + dk / 60.0) / 12.0, r * 0.5, 0.014], [TAU * dk / 60.0, r * 0.78, 0.009]]:
		var u := Vector3(sin(q[0]), cos(q[0]), 0)
		kutu(d * Transform3D(Basis(Vector3.BACK, -float(q[0])), u * float(q[1]) * 0.42 + Vector3(0, 0, 0.034)), Vector3(q[2], q[1], 0.004), 0.0015, Color("17181c"))
	torna(t, [[0.012, 0.03], [0.012, 0.042], [0.0, 0.043]], Color("b3262d"), 12)


## Çerçeveli pano (yüzü +z)
func cerceve(p: Vector3, yaw: float, en: float, boy: float, renk := Color("faf8f2"), cer := KOYU) -> void:
	var t := _yer(p, yaw)
	kutu(t, Vector3(en, boy, 0.012), 0.003, renk)
	for s: float in [-1.0, 1.0]:
		kutu(t * _yer(Vector3(s * en * 0.5, 0, 0.004)), Vector3(0.028, boy + 0.028, 0.026), 0.007, cer)
		kutu(t * _yer(Vector3(0, s * boy * 0.5, 0.004)), Vector3(en + 0.028, 0.028, 0.026), 0.007, cer)


## Dizüstü bilgisayar
func dizustu(ebeveyn: Node3D, p: Vector3, yaw: float, pano: int) -> void:
	var t := _yer(p, yaw)
	kutu(t * _yer(Vector3(0, 0.009, 0)), Vector3(0.34, 0.016, 0.235), 0.007, Color("a8acb2"), "parlak")
	_is.append(["tuslar2", agac, [t]])
	kutu(t * _yer(Vector3(0, 0.0175, 0.07)), Vector3(0.11, 0.0015, 0.065), 0.0005, Color("989ca2"), "parlak")
	var k2 := t * _yer(Vector3(0, 0.018, -0.115), 0.0, Vector3(-14, 0, 0))
	kutu(k2 * _yer(Vector3(0, 0.112, 0)), Vector3(0.34, 0.225, 0.009), 0.004, Color("a8acb2"), "parlak")
	yuz(ebeveyn, k2 * _yer(Vector3(0, 0.114, 0.0052)), 0.315, 0.195, pano)


func _tuslar2(t: Transform3D) -> void:
	var s := _yuzey("mat")
	for r in 5:
		for k in 13:
			_tus(s, t.basis, t * Vector3(-0.139 + k * 0.0232, 0.0165, -0.075 + r * 0.021), Vector3(0.0096, 0.0018, 0.0088), Color("2b2d33"))


# ---------------------------------------------------------------- yüzeyler

static func _doku(ad: String, olcek: Vector2, isiksiz := false, piril := 0.9, ton := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = ton
	m.albedo_texture = load(D + ad)
	m.uv1_scale = Vector3(olcek.x, olcek.y, 1)
	m.roughness = piril
	m.metallic_specular = 0.25
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if isiksiz:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func _levha(ebeveyn: Node3D, ad: String, en: float, boy: float, xf: Transform3D, m: Material) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(en, boy)
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ebeveyn.add_child(mi)
	mi.transform = xf


static func hali(ebeveyn: Node3D, o: Vector3, en: float, boy: float) -> void:
	_levha(ebeveyn, "Ofis_hali", en, boy, Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0, 0)), o + Vector3(0, 0.004, 0)), _doku("ofis_hali.png", Vector2(en, boy), false, 1.0))


static func tavan(ebeveyn: Node3D, o: Vector3, en: float, boy: float) -> void:
	_levha(ebeveyn, "Ofis_tavan", en, boy, Transform3D(Basis.from_euler(Vector3(PI * 0.5, 0, 0)), o), _doku("ofis_tavan.png", Vector2(en / 0.6, boy / 0.6), false, 1.0, Color(0.93, 1.0, 1.1)))


static func manzara(ebeveyn: Node3D, p: Vector3, en: float, boy: float) -> void:
	var ad := "ofis_bogaz.webp" if ResourceLoader.exists(D + "ofis_bogaz.webp") else "ofis_manzara.png"
	_levha(ebeveyn, "Ofis_manzara", en, boy, Transform3D(Basis.IDENTITY, p), _doku(ad, Vector2.ONE, true))
