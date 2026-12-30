class_name CityHouses
extends RefCounted
## Dünyanın şehir evleri: Kit.house (Quaternius Medieval Village: sıvalı / düzensiz tuğla duvarlar, kemerli pencereler,
## kepenkler, balkonlar, oluklu kiremit çatı) ile kurulan birkaç örnek ev bir kez pişirilir ve MultiMesh ile sokak
## kenarlarına çoğaltılır. Üç katman (bir ev ~20 bin üçgen: binlercesi tam ayrıntıda çizilemez):
##   · Yakın: dokulu tam model (malzemeye göre birleşik yüzeyler), 60 m'lik hücrelerde örnek başına bir MultiMesh;
##     hücre ortası NEAR metreden uzaksa gizli.
##   · Orta: aynı evin kutulardan sade kopyası (~500 üçgen, köşe renkli, tek yüzey); NEAR…MID.
##   · Uzak: sade kutu (gövde + beşik çatı), 400 m'lik hücrelerde, her uzaklıkta görünür (yakında modelin içinde
##     kalır). Çarpışma (WorldWalk) bu kutulardan alınır: gövde + çatı tek kutu, saçak basamak olmaz.
## Ev yerel çerçevesi (CityPlan): yerel x sokaktan dışarı (derinlik), yerel z sokak boyunca (cephe), taban ortası.

const NEAR := 55.0
const MID := 260.0
const CELL := 60.0
const CELL_FAR := 400.0
const FH := 3.12                 # Kit.house kat yüksekliği
const PLINTH := 4.0              # yamaçta evin altındaki taş kaide (yerel y −4 … 0)
## Örnekler: [bölme (2 m), derinlik (2 m), kat, zemin kat tuğla, sıva boyası, balkon olasılığı, tohum]
const VARIANTS := [
	[2, 3, 2, true, Color("f0e2c8"), 0.3, 11],
	[3, 3, 2, false, Color("e8c890"), 0.4, 12],
	[3, 4, 3, true, Color("f4eee2"), 0.5, 13],
	[4, 3, 2, true, Color("f0cfc0"), 0.3, 14],
	[2, 3, 1, false, Color("ece0cc"), 0.0, 15],
	[4, 4, 3, true, Color("f0dca8"), 0.5, 16],
	[5, 4, 2, false, Color("f2e6d0"), 0.4, 17],
]
## Sokak türüne göre örnekler (CityPlan.MESE, ROAD, LANE)
const BY_KIND := [[2, 3, 5, 6], [1, 2, 3, 5], [0, 1, 4, 3, 0]]
const FAR_COLS := [Color("cdb898"), Color("c8a878"), Color("d0c4ae"), Color("c8a898"), Color("c4b49a"), Color("ccb080"), Color("cebca0")]
const KodImza := preload("res://scripts/veri/kod_imza.gd")
const CACHE_DIR := "user://house_cache"
const YAN := 100                 # örnek numarasına eklenir: aynı ev, damı yan dönük (alınlığı sokağa bakar)

static var _meshes := {}         # örnek → [tam, orta]
static var _far := {}            # yan (dam yan dönük) mı → uzak ağ
static var _far_mat: ShaderMaterial
static var _mid_mat: ShaderMaterial
## Uzak ve orta evlerin boyası (düz beyaz sıva ve düz kırmızı çatıydı, geceleyin parlıyordu): akmış, yer yer dökülmüş
## sıva (altından tuğla), sıra sıra oluklu kiremit, uzak evde pencere sıraları; geceleyin tek tük yanan pencere.
## Köşe renginin alfası parçayı söyler: 1 sıva, 0.8 çatı, 0.6 pencere, 0.4 düz (ahşap, taş).
const BOYA := """shader_type spatial;
render_mode diffuse_toon, specular_disabled;
uniform float gece = 0.0;
uniform float uzak = 0.0;
varying vec3 wp;
varying vec3 wn;
varying vec3 kok;
float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float gur(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	kok = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(1.9));
	float tur = COLOR.a;
	float ev = h1(floor(kok.xz * 3.0));
	float ev2 = h1(floor(kok.zx * 3.0) + 17.0);      // evden eve ayrı sıva, taş ev, eski/yeni dam (sokak tek kalıptan çıkmış gibiydi)
	float ev3 = h1(floor(kok.xz * 2.0) + 43.0);
	vec3 isik = vec3(0.0);
	vec2 yat = normalize(wn.xz + vec2(1e-4, 0.0));
	float u = dot(wp.xz, vec2(-yat.y, yat.x));
	float y = wp.y - kok.y;
	float ince = clamp(1.6 - fwidth(u) * 9.0, 0.0, 1.0);
	if (tur > 0.7 && tur < 0.9) {
		float ol = abs(sin(u * 3.14159 / 0.3));
		float sira = fract(wp.y / 0.22);
		c *= mix(0.86, 0.62 + 0.42 * ol, ince);
		c *= mix(1.0, smoothstep(0.0, 0.22, sira) * 0.35 + 0.68, ince);
		c *= 0.72 + 0.5 * h1(vec2(floor(u / 0.6), floor(wp.y / 0.44))) * ince + 0.25 * (1.0 - ince);
		c *= 0.7 + 0.5 * gur(vec2(u * 0.35, wp.y * 0.5) + kok.xz);
		c *= ev3 > 0.78 ? vec3(0.52, 0.72, 0.86) : (ev3 > 0.5 ? vec3(0.74, 0.8, 0.8) : (ev3 > 0.25 ? vec3(1.12, 1.18, 1.1) : vec3(1.0)));
		// Güneş vuran damlar tek ve çiğ kırmızıydı: yıllanmış kiremit (solmuş turuncu, esmer), her yedi evden birinde boz tahta örtü
		float lm = dot(c, vec3(0.42, 0.44, 0.14));
		c = mix(vec3(1.2, 1.0, 0.78) * lm, c, 0.6);
		if (h1(floor(kok.zx * 2.0) + 71.0) < 0.14) {
			c = lm * vec3(1.3, 1.16, 0.92) * (0.8 + 0.4 * h1(vec2(floor(u / 0.24), floor(wp.y / 0.5))) * ince);
		}
		c = mix(c, vec3(0.10, 0.11, 0.05), (ev3 > 0.5 ? 0.6 : 0.35) * smoothstep(0.55, 0.85, gur(vec2(u, wp.y * 1.4) * 0.6 + kok.zx)));
	} else if (tur > 0.9) {
		c *= 0.66 + 0.22 * ev;
		c *= ev2 < 0.2 ? vec3(1.02, 0.8, 0.5) : (ev2 < 0.36 ? vec3(1.04, 0.72, 0.6) : (ev2 < 0.5 ? vec3(0.8, 0.86, 0.86) : (ev2 < 0.62 ? vec3(0.86, 0.72, 0.56) : vec3(1.0))));
		float ak = gur(vec2(u * 1.7, y * 0.22) + kok.xz);
		float leke = gur(vec2(u, y) * 0.55 + kok.zx * 1.7);
		c *= 0.62 + 0.38 * ak + 0.22 * leke;
		c *= mix(0.72, 1.0, smoothstep(-0.2, 1.3, y));
		float dok = smoothstep(0.70, 0.76, gur(vec2(u, y) * 0.8 + kok.xz * 2.3) * 0.75 + 0.25 * gur(vec2(u, y) * 4.0));
		float der = max(step(0.86, fract(wp.y / 0.11)), step(0.92, fract(u / 0.3 + 0.5 * floor(wp.y / 0.11))));
		vec3 tug = mix(vec3(0.21, 0.09, 0.055), vec3(0.30, 0.24, 0.18), der * ince * 0.7);
		if (ev2 > 0.84) {      // sıvasız ev: moloz taş, araları tuğla kuşak
			vec2 tg = vec2(u / 0.62 + 0.5 * mod(floor(wp.y / 0.34), 2.0), wp.y / 0.34);
			float drz = max(step(0.9, fract(tg.x)), step(0.86, fract(tg.y))) * ince;
			tug = mix(vec3(0.34, 0.31, 0.25) * (0.7 + 0.6 * h1(floor(tg))), vec3(0.2, 0.17, 0.13), drz);
			tug = mix(tug, vec3(0.27, 0.11, 0.07), step(0.84, fract(wp.y / 1.9)));
			dok = 1.0;
		}
		c = mix(c, tug * (0.75 + 0.4 * ak), dok);
		if (uzak > 0.5 && abs(wn.y) < 0.3) {
			vec2 g = vec2(u / 2.1, y / 3.12);
			vec2 i = floor(g), f = fract(g);
			float p = step(0.36, f.x) * step(f.x, 0.66) * step(0.32, f.y) * step(f.y, 0.74) * step(0.0, y);
			c = mix(c, vec3(0.02, 0.016, 0.012), p * 0.92);
			isik = vec3(1.0, 0.52, 0.17) * p * step(0.90, h1(i + floor(kok.xz))) * gece * 0.8;
		}
	} else if (tur > 0.5) {
		c *= 0.5;
		isik = vec3(1.0, 0.52, 0.17) * step(0.86, h1(floor(vec2(u / 2.0, wp.y / 3.12)) + floor(kok.xz))) * gece * 0.85;
	} else {
		c *= 0.62 + 0.45 * gur(vec2(u, wp.y) * 1.3 + kok.xz);
	}
	ALBEDO = c;
	EMISSION = isik;
	ROUGHNESS = 1.0;
}
"""

static func _boya(uzak: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = BOYA
	m.shader = sh
	m.set_shader_parameter("uzak", 1.0 if uzak else 0.0)
	m.set_shader_parameter("gece", _gece)
	return m


static var _gece := 0.0

## Gece/gündüz: yanan pencereler (SiegeField.set_night çağırır)
static func gece(on: bool) -> void:
	_gece = 1.0 if on else 0.0
	for m: ShaderMaterial in [_far_mat, _mid_mat]:
		if m:
			m.set_shader_parameter("gece", _gece)


static func _a(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)

static var _salt := ""


## Örneğin taban boyutu: Vector3(derinlik, gövde yüksekliği, cephe)
static func size(v: int) -> Vector3:
	var d: Array = VARIANTS[v]
	return Vector3(int(d[1]) * 2.0, int(d[2]) * FH, int(d[0]) * 2.0)


## Çatı dahil toplam yükseklik
static func height(v: int) -> float:
	var d: Array = VARIANTS[v]
	return int(d[2]) * FH + 2.2 + int(d[1]) * 0.3


## Evden eve değişen pay (0…1): evin yerinden, her açılışta aynı
static func pay(c: Vector2, k: float) -> float:
	return fposmod(sin(c.x * 12.9898 + c.y * 78.233 + k * 37.719) * 43758.5453, 1.0)


## Evin boy çarpanı (sokaklar aynı boyda, aynı kalıptan evlerin dizisiydi) ve damın yönü: tabanı kare olan örneklerin yarısı
## yan döner, alınlığı sokağa bakar
static func boy(c: Vector2) -> float:
	return lerpf(0.8, 1.24, pay(c, 1.0))


## Yalnız DAM döner (bütün ev dönünce kapı ve balkonlar bitişikteki komşunun duvarına bakıyor, sokağa sağır duvar geliyordu)
static func yan_dam(h: Dictionary) -> bool:
	var s := size(int(h.get("v", 0)))
	return absf(s.x - s.z) < 0.1 and pay(h["c"], 2.0) < 0.5


## Damın yönü (baca gibi damdan çıkan şeyler için)
static func dam_yonu(h: Dictionary) -> float:
	return float(h["yaw"]) + (PI * 0.5 if yan_dam(h) else 0.0)


## Evler: list CityPlan.houses_in kayıtları. surf: görünen yüzey (x, z → y). free(x, z, pay): bölümün alanı dışı mı.
## nd: gece ışıkları (cephede fener).
static func build(parent: Node3D, list: Array, surf: Callable, free: Callable, nd: Dressing) -> void:
	if IstSehir.houses(parent, list, surf, free, nd):      # İstanbul 1453: mektup bölümünün ev dili (scripts/world/ist)
		return
	var sf: Node = parent
	while sf != null and not (sf is SiegeField):
		sf = sf.get_parent()
	if sf:
		gece(bool(sf.get("night_build")))
	var near := {}            # Vector3i(hücre x, hücre z, örnek; damı yan dönükse + YAN) → [Transform3D]
	var far := {}             # Vector3i(hücre x, hücre z, dam yan mı) → [[Transform3D], [Color]]
	var i := 0
	for h: Dictionary in list:
		var c: Vector2 = h["c"]
		var v: int = h.get("v", 0)
		var s := size(v)
		var r := maxf(s.x, s.z) * 0.5
		if not free.call(c.x, c.y, r + 2.0):
			continue
		var yaw := float(h["yaw"])
		var yan := yan_dam(h)
		var by := boy(c)
		var st := LowPoly.seat(c.x, c.y, r * 0.85, r * 0.85, surf)
		var floor_y := st.x + 0.35 + st.y - 0.12          # döşeme: en yüksek köşenin hemen altı (kaide aşağıda)
		var b := Basis(Vector3.UP, yaw)
		var nk := Vector3i(floori(c.x / CELL), floori(c.y / CELL), v + (YAN if yan else 0))
		if not near.has(nk):
			near[nk] = []
		near[nk].append(Transform3D(b * Basis.from_scale(Vector3(1.0, by, 1.0)), Vector3(c.x, floor_y, c.y)))
		var fk := Vector3i(floori(c.x / CELL_FAR), floori(c.y / CELL_FAR), int(yan))
		if not far.has(fk):
			far[fk] = [[], []]
		far[fk][0].append(Transform3D(b * Basis.from_scale(Vector3(s.x, s.y * by, s.z)), Vector3(c.x, floor_y, c.y)))
		far[fk][1].append(FAR_COLS[v % FAR_COLS.size()])
		if i % 4 == 0:
			var away: Vector2 = h["away"]
			var f := c - away * (s.x * 0.5 + 0.08)
			nd.at(Vector3(f.x, floor_y + 2.3 * by, f.y), float(h["yaw"])).glow(Vector3(0.1, 0.45, 0.32), Vector3.ZERO, Color("ffc870"))
		i += 1
	nd.at(Vector3.ZERO)
	for fk: Vector3i in far:
		# Malzeme ağın kendi yüzeyinde (far_mesh): material_override'da gölgelendirici görünce WorldWalk örnekleri atlıyor,
		# evlerin hiçbirine çarpışma kutusu kurulmuyordu (içlerinden yürünüyordu)
		_layer(parent, far_mesh(fk.z == 1), far[fk][0], far[fk][1], null)
	if not Kit.has_village():
		return
	for nk: Vector3i in near:
		var ms := meshes(nk.z)
		var a := _layer(parent, ms[0], near[nk], [], null)
		a.visibility_range_end = NEAR
		a.set_meta("no_walk", true)             # çarpışma uzak katmanın kutularından
		var m := _layer(parent, ms[1], near[nk], [], _mid_material())
		m.visibility_range_begin = NEAR
		m.visibility_range_end = MID
		m.set_meta("no_walk", true)


## Bir hücrenin MultiMesh'i: düğüm hücrenin ortasında (görünürlük uzaklığı oradan ölçülür), örnekler ona göre.
## "xforms" metası (WorldWalk) düğüme göre.
static func _layer(parent: Node3D, m: Mesh, xfs: Array, cols: Array, mat: Material) -> MultiMeshInstance3D:
	var c := Vector3.ZERO
	for x: Transform3D in xfs:
		c += x.origin
	c /= xfs.size()
	var local: Array = []
	for x: Transform3D in xfs:
		local.append(Transform3D(x.basis, x.origin - c))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not cols.is_empty()
	mm.mesh = m
	mm.instance_count = local.size()
	for k in local.size():
		mm.set_instance_transform(k, local[k])
		if mm.use_colors:
			mm.set_instance_color(k, cols[k])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = c
	mi.set_meta("xforms", local)
	if mat:
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Uzak ev: birim boyutlu; gövde (y −0,6…1, yamaçta kaide) yanlardan %8 içeride (yakında modelin duvarlarının
## içinde kalır, titreşmez), sokağa paralel mahyalı beşik çatı (y 1…1,3). Örnek rengi gövdeyi boyar. Sınır kutusu
## evin tam tabanı: WorldWalk çarpışması evle aynı genişlikte.
static func far_mesh(yan := false) -> ArrayMesh:
	if not _far.has(yan):
		var d := Vector3(0, PI * 0.5, 0) if yan else Vector3.ZERO
		var roof := PrismMesh.new()
		roof.size = Vector3(1.0, 0.3, 1.0)
		var alin := PrismMesh.new()
		alin.size = Vector3(0.86, 0.256, 0.984)
		var m := Scenery.merged([
			[Scenery._boxm(Vector3(0.92, 1.6, 0.92)), Scenery._t(Vector3(0, 0.2, 0)), Color.WHITE],
			[roof, Scenery._t(Vector3(0, 1.15, 0), d, Vector3(0.96, 1, 0.98)), Color(0.72, 0.36, 0.26, 0.8)],
			[alin, Scenery._t(Vector3(0, 1.128, 0), d), Color(0.96, 0.95, 0.93)],      # alın duvarı sıva renginde
			[Scenery._boxm(Vector3(1.0, 0.02, 1.0)), Scenery._t(Vector3(0, -0.59, 0)), Color(0.5, 0.45, 0.4, 0.4)],
		])
		if m.get_surface_count() > 0:
			m.surface_set_material(0, _far_material())
		_far[yan] = m
	return _far[yan]


static func _far_material() -> Material:
	if _far_mat == null:
		_far_mat = _boya(true)
	return _far_mat


static func _mid_material() -> Material:
	if _mid_mat == null:
		_mid_mat = _boya(false)
	return _mid_mat


## Örneğin ağları: [tam (dokulu), orta (köşe renkli LOD)]; bellekte ve diskte önbellek. v + YAN: damı yan dönük örnek
static func meshes(v: int) -> Array:
	if _meshes.has(v):
		return _meshes[v]
	var out: Array = []
	for k in 2:
		var path := KodImza.oku_yolu(_cache_path(v, k))
		if FileAccess.file_exists(path):
			var m := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
			if m:
				out.append(m)
	if out.size() < 2:
		out = _bake(v)
		DirAccess.make_dir_recursive_absolute(CACHE_DIR)
		for k in 2:
			ResourceSaver.save(out[k], _cache_path(v, k), ResourceSaver.FLAG_COMPRESS)
	_meshes[v] = out
	return out


static func _cache_path(v: int, k: int) -> String:
	if _salt == "":
		var parts := ""
		for f in ["res://scripts/level/kit.gd", "res://scripts/world/city_houses.gd"]:
			parts += FileAccess.get_md5(f if FileAccess.file_exists(f) else f + "c")      # dağıtılan sürümde betik ikili (.gdc)
		_salt = parts.md5_text()
	return CACHE_DIR.path_join(("house%d_%d" % [v, k] + _salt).md5_text() + ".res")


## Kit.house sahne dışında kurulur; görünür parçaları malzeme adına göre birleşik yüzeylere toplanır (saydam cam,
## sarmaşık ve küçük metal süsler atılır). Cephe yerel −x'e (sokağa), boyu yerel z'ye döner; altına taş kaide.
static func _bake(ornek: int) -> Array:
	var v := ornek % YAN
	var yan := ornek >= YAN
	var d: Array = VARIANTS[v]
	var rng := RandomNumberGenerator.new()
	rng.seed = d[6]
	var holder := Node3D.new()
	var depth := int(d[1]) * 2.0
	var root := Kit.house(holder, Vector3(0, 0, depth * 0.5), 0.0, d[0], d[2], rng,
		{"depth": d[1], "brick": d[3], "tint": d[4], "balcony": d[5], "vine": 0.0})
	var turn := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)
	var groups := {}            # ad → [SurfaceTool, malzeme]
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := turn * _rel(mi, holder)
		if yan and _damda(mi, root):
			xf = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO) * xf       # taban kare: dam yerinde döner
		for si in mi.mesh.get_surface_count():
			var m := mi.get_active_material(si) as BaseMaterial3D
			if m == null or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var nm := m.resource_name.replace("_Wear", "")
			if nm.contains("Metal") or nm.contains("Glass") or nm.contains("Vine"):
				continue
			if not groups.has(nm):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				groups[nm] = [st, m]
			(groups[nm][0] as SurfaceTool).append_from(mi.mesh, si, xf)
	holder.free()
	var im := ImporterMesh.new()
	for nm: String in groups:
		var st: SurfaceTool = groups[nm][0]
		st.index()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, groups[nm][1], nm)
	# Taş kaide (yamaçta evin altı): dünyaya göre desenli kesme taş
	var s := size(v)
	var pst := SurfaceTool.new()
	pst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bm := BoxMesh.new()
	bm.size = Vector3(s.x + 0.3, PLINTH, s.z + 0.3)
	pst.append_from(bm, 0, Transform3D(Basis.IDENTITY, Vector3(0, -PLINTH * 0.5 + 0.02, 0)))
	pst.index()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, pst.commit_to_arrays(), [], {}, Props.mat(Color("b8aa90"), 0.0, false, "ashlar"), "Plinth")
	im.generate_lods(25.0, 60.0, [])
	return [im.get_mesh(), _mid(v, yan)]


## Parça damın mı (çatı, alın duvarı, baca)
static func _damda(n: Node, root: Node) -> bool:
	while n.get_parent() != root and n.get_parent() != null:
		n = n.get_parent()
	return String(n.name) == "Alin" or n.scene_file_path.get_file().begins_with("Roof") or n.scene_file_path.contains("Chimney")


## Orta katman: aynı evin kutulardan sade kopyası (~500 üçgen, köşe renkli): kaide, tuğla zemin kat, sıvalı üst
## katlar, kat hatılları, köşe taşları, cephede pencere ve kepenk, kapı, sokağa paralel kiremit çatı, baca. Uzak
## kutuyu (far_mesh) içine alır.
static func _mid(v: int, yan := false) -> ArrayMesh:
	var d: Array = VARIANTS[v]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d[6]) + 100
	var s := size(v)
	var D := s.x
	var H := s.y
	var W := s.z
	var bays: int = d[0]
	var floors: int = d[2]
	var plaster: Color = Color("e6dcc8") * (d[4] as Color)
	var brick := Color("a08a78") if d[3] else plaster.darkened(0.06)
	var wood := _a(Color("6a4a30"), 0.4)
	var kusak := _a(Color("9c6248"), 0.4)
	var stone := _a(Color("b8ae9c"), 0.4)
	var dark := _a(Color("2a2420"), 0.6)
	var parts: Array = []
	var box := func(sz: Vector3, p: Vector3, c: Color) -> void:
		parts.append([Scenery._boxm(sz), Scenery._t(p), c])
	box.call(Vector3(D + 0.3, PLINTH, W + 0.3), Vector3(0, -PLINTH * 0.5 + 0.02, 0), _a(Color("a89a84"), 0.4))
	box.call(Vector3(D, FH, W), Vector3(0, FH * 0.5, 0), brick)
	if floors > 1:
		box.call(Vector3(D, H - FH, W), Vector3(0, FH + (H - FH) * 0.5, 0), plaster)
	for f in floors:
		box.call(Vector3(D + 0.08, 0.2, W + 0.08), Vector3(0, (f + 1) * FH - 0.1, 0), kusak)
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			box.call(Vector3(0.36, H, 0.36), Vector3(cx * (D * 0.5 - 0.1), H * 0.5, cz * (W * 0.5 - 0.1)), stone)
	var door := rng.randi_range(0, bays - 1)
	for f in floors:
		for b in bays:
			var z := -W * 0.5 + 1.0 + b * 2.0
			var y := f * FH
			if f == 0 and b == door:
				box.call(Vector3(0.1, 2.2, 1.1), Vector3(-D * 0.5 - 0.03, y + 1.1, z), _a(wood.darkened(0.2), 0.4))
				continue
			if f == 0 and rng.randf() > 0.4:
				continue
			box.call(Vector3(0.1, 1.3, 0.75), Vector3(-D * 0.5 - 0.03, y + 1.6, z), dark)
			box.call(Vector3(0.1, 1.3, 0.3), Vector3(-D * 0.5 - 0.06, y + 1.6, z - 0.58), wood)
			box.call(Vector3(0.1, 1.3, 0.3), Vector3(-D * 0.5 - 0.06, y + 1.6, z + 0.58), wood)
			box.call(Vector3(0.1, 1.2, 0.7), Vector3(D * 0.5 + 0.03, y + 1.6, z), dark)
	var rise := 2.2 + int(d[1]) * 0.3
	var roof := PrismMesh.new()
	roof.size = Vector3(D + 0.7, rise, W + 0.7)
	var don := Vector3(0, PI * 0.5, 0) if yan else Vector3.ZERO
	parts.append([roof, Scenery._t(Vector3(0, H + rise * 0.5, 0), don), _a(Color("b05a3c"), 0.8)])
	var alin := PrismMesh.new()
	alin.size = Vector3(D - 0.1, rise * 0.86, W + 0.74)
	parts.append([alin, Scenery._t(Vector3(0, H + rise * 0.43, 0), don), plaster])
	if rng.randf() < 0.6:
		var bp := Vector3(D * 0.2, H + rise * 0.6, W * 0.25)
		box.call(Vector3(0.7, 1.6, 0.7), Vector3(bp.z, bp.y, -bp.x) if yan else bp, _a(Color("9a8070"), 0.4))
	return Scenery.merged(parts)


static func _rel(n: Node3D, top: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != top:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf
