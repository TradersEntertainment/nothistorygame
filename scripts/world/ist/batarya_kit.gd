extends RefCounted
## class_name YOK (preload ile). Urban'ın dev topunun MEVZİSİ, Blender'da kodla modellendi (docs/_ajan/blender/batarya): zemin, kalas döşeme,
## örme sepetler, toprak set, siperlik ve kaldırma düzeni, barut deposu, gülleler, geri çit, meşaleler; ayrıca uzak düzey ve komşu bataryalar.
## Yalnız GÖRÜNÜŞ: çarpışma kutuları ve düğüm sözleşmesi (Carriage, Pivot, Pivot/Muzzle, Screen) land_walls.gd'de durur.
## Aynı atlası kullanan parçalar yüklenirken tek ağa birleşir (atlas başına tek çizim). Yerleşim: batarya_yer.gd (Blender betiği yazar;
## yer gölgesi aynı listeden pişti, elle değiştirme). Topun kökü ateşte 77 cm geri kayar, mevzi kaymaz: kap kökten bağımsızdır.
const ISIK := preload("res://scripts/world/ist/dis_isik.gd")
const TAS := preload("res://scripts/world/ist/tas_kit.gd")
const YER := preload("res://scripts/world/ist/batarya_yer.gd")
const YOL := "res://assets/models/g/batarya/"
const YAZI := "res://assets/fonts/firca_tahta.ttf"      # tahtanın fırça yazısı (firca_yazi.py)
const UZAK := 78.0                   # m: bundan ötede uzak düzey
const MENTESE := Vector3(0, 4.3, -6.5)
const MAKARA := Vector3(4.25, 5.825, -7.854)        # halatın ön makaradan ayrıldığı nokta (sağ)
const HALKA := Vector3(3.50, -3.72, -0.150)         # siperlik yerelinde kaldırma halkası (sağ)
const BOCURGAT := Vector3(4.25, 1.16, -6.03)
const TAMBUR_R := 0.104
const HALAT_N := 6                   # hareketli halatın parça sayısı (yan başına; her parça ~0,5–0,9 m, doku uzamasın)
const YER_ALAN := Vector4(-17.0, -15.0, 34.0, 34.0)
static var _mal := {}
static var _ag := {}
static var _yer_kod := {}


static func var_mi() -> bool:
	return OS.get_environment("BATARYA0") != "1" and ResourceLoader.exists(YOL + "bat_iskele.glb") and ResourceLoader.exists(YOL + "bat_yer.glb") and ResourceLoader.exists(YOL + "bat_sepet.glb") and ResourceLoader.exists(YOL + "bat_sepet_renk.webp")


static func malzeme(kume: String) -> Material:
	if kume == "mevzi_esya":
		return TAS.malzeme(kume)
	if not _mal.has(kume):
		_mal[kume] = ISIK.malzeme(load(YOL + kume + "_renk.webp"), load(YOL + kume + "_orm.webp"), load(YOL + kume + "_normal.jpg"))
	return _mal[kume]


static func ag(kume: String, parca: String) -> Mesh:
	if kume == "mevzi_esya":
		return TAS.ag(kume, parca)
	if not _ag.has(kume):
		var d := {}
		if not ResourceLoader.exists(YOL + kume + ".glb"):
			_ag[kume] = d
			return null
		var s: Node = (load(YOL + kume + ".glb") as PackedScene).instantiate()
		for n in ([s] + s.find_children("*", "MeshInstance3D", true, false)):
			if n is MeshInstance3D:
				d[String(n.name)] = (n as MeshInstance3D).mesh
		s.free()
		_ag[kume] = d
	return (_ag[kume] as Dictionary).get(parca)


static func _ekle(kok: Node3D, m: Mesh, mal: Material, ad: String, golge := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = m
	mi.material_override = mal
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kok.add_child(mi)
	return mi


## [[parça, dönüşüm], …] → tek ağ
static func _birlestir(kume: String, liste: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in liste:
		var m := ag(kume, q[0])
		if m == null:
			push_warning("batarya_kit: parça yok %s/%s" % [kume, q[0]])
			continue
		st.append_from(m, 0, q[1])
		if String(q[0]).begins_with("Sancak"):
			st.append_from(_ters(m), 0, q[1])        # bezin arka yüzü (malzeme arka yüzü çizmez)
	return st.commit()


## Aynı ağın içi dışına çevrilmişi
static func _ters(m: Mesh) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in n.size():
		n[i] = -n[i]
	for t in range(0, ix.size(), 3):
		var g := ix[t]
		ix[t] = ix[t + 1]
		ix[t + 1] = g
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = ix
	var o := ArrayMesh.new()
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return o


static func _xf(q: Array) -> Transform3D:
	var b := Basis.from_euler(Vector3(q[6], q[5], q[7]) * PI / 180.0) * Basis.from_scale(Vector3.ONE * float(q[8]))
	return Transform3D(b, Vector3(q[2], q[3], q[4]))


## Mevziyi kurar. `g` topun kökü, `ekran` Screen düğümü. `kapi`: arkası açık (28o), yan duvar z 3,3'te biter. `yan`: yan sepet sıraları var mı.
static func kur(g: Node3D, ekran: Node3D, isiklar: Array, kapi := false, yan := true) -> Node3D:
	var kok := Kok.new()
	kok.name = "Batarya"
	kok.top_level = true
	kok.ekran = ekran
	g.add_child(kok)
	var yakin := Node3D.new()
	yakin.name = "Yakin"
	kok.add_child(yakin)
	# --- atlas atlas birleşik eşya
	var kumeler := {}
	for q: Array in YER.ESYA:
		if q[4] > 11.2 or (absf(q[2]) > 12.6 and ((kapi and q[4] > 3.4) or not yan)):
			continue            # geri çit build_great_gun'da; kapılı mevzide yan duvarın arkası açık
		(kumeler.get_or_add(q[0], []) as Array).append([q[1], _xf(q)])
	for k: String in kumeler:
		if k != "mevzi_esya" and not ResourceLoader.exists(YOL + k + ".glb"):
			continue
		_ekle(yakin, _birlestir(k, kumeler[k]), malzeme(k), "Esya_" + k)
	_ekle(yakin, ag("bat_iskele", "Iskele"), malzeme("bat_iskele"), "Iskele")
	var dos: Array = [["DosemeKenar", Transform3D.IDENTITY], ["DosemeOrta", Transform3D.IDENTITY]]
	_ekle(yakin, _birlestir("bat_doseme", dos), malzeme("bat_doseme"), "Doseme", false)
	kok.siper = _ekle(yakin, ag("bat_siperlik", "Siperlik"), malzeme("bat_siperlik"), "Siperlik")
	kok.halat = _coklu(yakin, "HalatBoy")
	kok.dugum = _coklu(yakin, "HalatDugum")
	kok.tambur = _coklu(yakin, "Bocurgat")
	_zemin(yakin)
	for n in yakin.get_children():
		(n as GeometryInstance3D).visibility_range_end = UZAK
		(n as GeometryInstance3D).visibility_range_end_margin = 4.0
	# --- uzak düzey
	if ag("bat_uzak", "UzakMevzi") != null:
		var uz := Node3D.new()
		uz.name = "Uzak"
		kok.add_child(uz)
		_ekle(uz, ag("bat_uzak", "UzakMevzi"), malzeme("bat_uzak"), "UzakMevzi")
		kok.siper_uzak = _ekle(uz, ag("bat_uzak", "UzakSiperlik"), malzeme("bat_uzak"), "UzakSiperlik")
		_ekle(uz, ag("bat_yer", "Yer"), yer_malzeme(true), "UzakYer", false)
		for n in uz.get_children():
			(n as GeometryInstance3D).visibility_range_begin = UZAK
			(n as GeometryInstance3D).visibility_range_begin_margin = 4.0
	for i in 2:
		kok.mesale(YER.MESALE[i], isiklar)
	kok.isiklar = isiklar
	kok.guncelle(true)
	return kok


## Geri çit, sancaklar, seyirci hattının meşaleleri (oyuncunun mevzide olduğu bölümler: build_great_gun)
static func cit(g: Node3D) -> bool:
	var kok := g.get_node_or_null("Batarya") as Kok
	if kok == null:
		return false
	var l: Array = []
	for q: Array in YER.ESYA:
		if q[4] > 11.2:
			l.append([q[1], _xf(q)])
	var mi := _ekle(kok.get_node("Yakin"), _birlestir("bat_depo", l), malzeme("bat_depo"), "Cit")
	mi.visibility_range_end = UZAK
	for i in range(2, YER.MESALE.size()):
		kok.mesale(YER.MESALE[i], kok.isiklar)
	return true


## Arkası açık mevzide (28o) iki yanın kazıklı halat çiti: x ±12,3, z 3,4 … 11,6
static func yan_cit(g: Node3D) -> bool:
	var kok := g.get_node_or_null("Batarya") as Kok
	if kok == null:
		return false
	var l: Array = []
	for sx: float in [-12.3, 12.3]:
		for i in 5:
			l.append([["CitKazikA", "CitKazikC", "CitKazikB"][i % 3], Transform3D(Basis(Vector3.UP, i * 1.3 + sx), Vector3(sx, 0, 3.4 + i * 2.05))])
		for i in 4:
			l.append(["CitIpA" if i % 2 == 0 else "CitIpB", Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis.from_scale(Vector3(2.05 / 2.75, 1, 1)), Vector3(sx, 0, 3.4 + i * 2.05))])
	_ekle(kok.get_node("Yakin"), _birlestir("bat_depo", l), malzeme("bat_depo"), "YanCit").visibility_range_end = UZAK
	return true


## Ordugâhın ateşleri kısılırken (32o, "Sükût!") mevzinin meşaleleri de kısılır
static func mesale_kis(g: Node3D, oran: float, sure: float) -> void:
	var kok := g.get_node_or_null("Batarya") as Kok
	if kok != null:
		kok.create_tween().tween_method(kok.kis, kok.kisik, oran, sure)


static func _coklu(kok: Node3D, parca: String) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ag("bat_iskele", parca)
	mm.instance_count = 2 * HALAT_N if parca == "HalatBoy" else 2
	var mi := MultiMeshInstance3D.new()
	mi.name = parca
	mi.multimesh = mm
	mi.material_override = malzeme("bat_iskele")
	mi.custom_aabb = AABB(Vector3(-6, -1, -12), Vector3(12, 8, 8))
	kok.add_child(mi)
	return mi


# ---------------------------------------------------------------- zemin

## İç bölge opak, dış halka saydam kenarla ovaya karışır (iki çizim)
static func _zemin(kok: Node3D) -> void:
	var a := ag("bat_yer", "Yer").surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var ic := PackedInt32Array()
	var dis := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		var en := 99.0
		for k in 3:
			var p := v[ix[t + k]]
			en = minf(en, minf(minf(p.x - YER_ALAN.x, YER_ALAN.x + YER_ALAN.z - p.x), minf(p.z - YER_ALAN.y, YER_ALAN.y + YER_ALAN.w - p.z)))
		var h: PackedInt32Array = ic if en > 3.4 else dis
		h.append(ix[t])
		h.append(ix[t + 1])
		h.append(ix[t + 2])
		if en > 3.4:
			ic = h
		else:
			dis = h
	for q: Array in [[ic, false], [dis, true]]:
		if (q[0] as PackedInt32Array).is_empty():
			continue
		a[Mesh.ARRAY_INDEX] = q[0]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_ekle(kok, m, yer_malzeme(q[1]), "YerKenar" if q[1] else "Yer", false)


## Yer malzemesi: dis_isik ışığı + dört katman (çiğnenmiş, çamur, kuru ot, toprak) + pişmiş maske ve iz kabartması
static func yer_malzeme(kenar: bool, duz := false) -> ShaderMaterial:
	var ad := "yer%d%d" % [int(kenar), int(duz)]
	if not _mal.has(ad):
		var m: ShaderMaterial = ISIK.malzeme(null, null, null)
		if not _yer_kod.has(kenar):
			var k := ISIK.KOD
			k = k.replace("uniform vec3 ton = vec3(1.0);", KOD_YER_UST + "uniform vec3 ton = vec3(1.0);")
			k = k.replace("void fragment() {", KOD_YER + "void fragment() {\n\tvec3 yo; vec3 yr; vec3 yn; float yk; yer(yo, yr, yn, yk);")
			k = k.replace("vec3 o = texture(orm, UV).rgb;", "vec3 o = yo;")
			k = k.replace("vec3 a0 = texture(renk, UV).rgb * ton * mix(vec3(1.0), COLOR.rgb, kose);", "vec3 a0 = yr * ton;")
			k = k.replace("vec3 nm = texture(kabart, UV).rgb;", "vec3 nm = yn;")
			if kenar:
				k = k.replace("ALBEDO = a0;", "ALBEDO = a0;\n\tALPHA = yk;")
			var s := Shader.new()
			s.code = k
			_yer_kod[kenar] = s
		m.shader = _yer_kod[kenar]
		m.set_shader_parameter("katman", load(YOL + "bat_yer_kat.webp"))
		m.set_shader_parameter("katman_n", load(YOL + "bat_yer_katn.jpg"))
		m.set_shader_parameter("maske", _tek_renk(Color(1.0, 0.0, 0.18, 0.0)) if duz else load(YOL + "bat_yer_maske.png"))
		m.set_shader_parameter("iz", _tek_renk(Color(0.502, 0.502, 0.5)) if duz else load(YOL + "bat_yer_iz.jpg"))
		m.set_shader_parameter("alan", YER_ALAN)
		_mal[ad] = m
	return _mal[ad]


static func _tek_renk(r: Color) -> ImageTexture:
	var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	im.fill(r)
	return ImageTexture.create_from_image(im)


## Kuşatma hattının toprak seti (siege_field._trench'in düz prizması yerine): x boyunca, sırtı dalgalı, uçları sönen yığın.
## `m` orta hat, `boy` x boyu; ova düzeyinde (y 0) oturur.
static func toprak_set(ebeveyn: Node3D, m: Vector3, boy: float) -> void:
	var g := FastNoiseLite.new()
	g.seed = 1453
	g.frequency = 0.13
	var kes := [-3.1, -2.2, -1.35, -0.55, 0.25, 1.1, 2.1, 3.0]
	var yuk := [-0.08, 0.42, 1.12, 1.58, 1.60, 1.10, 0.40, -0.08]
	var x0 := m.x - boy * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var say := 0
	var x := 0.0
	while true:
		var wx := x0 + x
		var uc := smoothstep(-0.2, 3.4, minf(x, boy - x) + g.get_noise_2d(wx * 1.7, 50.0) * 0.8)
		for k in kes.size():
			var z: float = kes[k] * (0.55 + 0.45 * uc) + g.get_noise_2d(wx, 9.0 + k * 3.0) * 0.55
			var y: float = maxf(yuk[k], 0.0) * uc * (1.0 + g.get_noise_2d(wx * 0.8, 77.0) * 0.55) + g.get_noise_2d(wx * 2.3, z * 2.3) * 0.22 * uc
			st.add_vertex(Vector3(wx, m.y + (y if yuk[k] > 0.0 else -0.08), m.z + z))
		say += 1
		if x >= boy:
			break
		x = minf(x + (0.85 if absf(wx - 9.0) < 90.0 else 4.0), boy)
	var n := kes.size()
	for i in say - 1:
		for k in n - 1:
			var a := i * n + k
			for q: int in [a, a + n, a + 1, a + 1, a + n, a + n + 1]:
				st.add_index(q)
	st.generate_normals()
	_ekle(ebeveyn, st.commit(), yer_malzeme(false, true), "ToprakSet", absf(m.x) - boy * 0.5 < 90.0)


## Uzak ateşlerin ve topların dumanı: düz küreler yerine gürültüden dokulu yumuşak öbekler (hız, ömür ve renk aynı)
static func duman_giydir(kok: Node) -> void:
	if not var_mi() or not ResourceLoader.exists(YOL + "bat_duman.webp"):
		return
	for n in kok.find_children("*", "CPUParticles3D", true, false):
		var p := n as CPUParticles3D
		var s := p.mesh as SphereMesh
		if s == null or not (s.material is StandardMaterial3D):
			continue
		var m := StandardMaterial3D.new()
		m.albedo_color = (s.material as StandardMaterial3D).albedo_color
		m.albedo_texture = load(YOL + "bat_duman.webp")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.particles_anim_h_frames = 2
		m.particles_anim_v_frames = 2
		m.particles_anim_loop = false
		var q := QuadMesh.new()
		q.size = Vector2.ONE * s.radius * 3.4
		q.material = m
		p.mesh = q
		p.anim_offset_min = 0.0
		p.anim_offset_max = 0.99
		p.angle_min = -40.0
		p.angle_max = 40.0
		var r := Gradient.new()
		r.set_color(0, Color(1, 1, 1, 0))
		r.set_color(1, Color(1, 1, 1, 0))
		r.add_point(0.12, Color(1, 1, 1, 1))
		r.add_point(0.55, Color(1, 1, 1, 0.75))
		p.color_ramp = r


const KOD_YER_UST := """uniform sampler2DArray katman : source_color, filter_linear_mipmap_anisotropic, repeat_enable;      // 0 çiğnenmiş, 1 çamur, 2 kuru ot, 3 toprak; A yükseklik
uniform sampler2DArray katman_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D maske : filter_linear_mipmap_anisotropic, repeat_disable;     // R kuytu, G çamur, B saman, A is
uniform sampler2D iz : filter_linear_mipmap_anisotropic, repeat_disable;        // R,G eğim (x, z), B yükseklik
uniform vec4 alan;
varying vec3 yp;
varying vec3 yny;
void vertex() { yp = VERTEX; yny = NORMAL; }
"""
const KOD_YER := """float leke(vec2 p, float kt) { return clamp((textureLod(katman, vec3(p, kt), 5.0).a - 0.47) * 4.2 + 0.5, 0.0, 1.0); }
void ornek(vec2 p, float k, float w, out vec4 c, out vec2 n) {
	const mat2 D = mat2(vec2(0.7986, 0.6018), vec2(-0.6018, 0.7986));
	vec2 q = D * p;
	vec3 u1 = vec3(p / 2.1, k), u2 = vec3(q / 2.7 + 0.37, k);
	c = mix(texture(katman, u1), texture(katman, u2), w);
	vec2 n1 = texture(katman_n, u1).rg * 2.0 - 1.0;
	vec2 n2 = texture(katman_n, u2).rg * 2.0 - 1.0;
	n2 = vec2(D[0][0] * n2.x - D[0][1] * n2.y, -D[1][0] * n2.x + D[1][1] * n2.y);
	n = mix(n1, n2, w);
}
void yer(out vec3 o, out vec3 r, out vec3 n, out float al) {
	vec2 u = (yp.xz - alan.xy) / alan.zw;
	vec2 p = yp.xz - yny.xz * yp.y * 1.15;       // dik yamaçta doku uzamasın: yükseklik yamaç boyunca açılır
	vec4 m = texture(maske, u);
	vec3 z = texture(iz, u).rgb;
	float l1 = leke(p / 9.7, 0.0), l2 = leke(p / 4.3 + 0.21, 2.0), l3 = leke(p / 23.0 + 0.6, 1.0);
	float w = smoothstep(0.35, 0.65, leke(p / 6.1 + 0.77, 3.0));
	vec4 c, t; vec2 nn, tn;
	ornek(p, 0.0, w, c, nn);
	c.rgb *= mix(vec3(1.0), vec3(1.16, 1.12, 1.04), l1);
	// toprak yamaları ve setin yamacı
	float yam = smoothstep(0.90, 0.72, yny.y);
	ornek(p, 3.0, w, t, tn);
	float k = smoothstep(0.40, 0.60, max(yam, (l2 - 0.42) * 1.3) + (t.a - c.a) * 0.5);
	c = mix(c, t * vec4(0.98, 0.98, 0.96, 1.0), k); nn = mix(nn, tn * 1.15, k);
	// kuru ot, saman: maske + setin sırtı
	ornek(p, 2.0, 1.0 - w, t, tn);
	k = smoothstep(0.34, 0.66, max(m.b, smoothstep(0.5, 1.3, yp.y) * (l2 * 1.1 - 0.1)) * 0.95 + (t.a - 0.5) * 0.55);
	c = mix(c, t * vec4(1.12, 1.08, 0.98, 1.0), k * 0.86); nn = mix(nn, tn, k * 0.86);
	// çamur ve iz dibi
	ornek(p, 1.0, w, t, tn);
	float cm = m.g;
	k = smoothstep(0.30, 0.70, cm * 1.02 + (0.5 - c.a) * 0.45);
	c.rgb = mix(c.rgb, t.rgb * 1.30, k * 0.88); nn = mix(nn, tn * 0.8, k * 0.85);
	float islak = smoothstep(0.70, 0.95, cm + (0.5 - z.b) * 0.5);
	c.rgb *= 1.0 - 0.34 * islak;
	// is, barut, kül
	k = clamp(m.a * 1.12 + (c.a - 0.55) * 0.5 * step(0.03, m.a), 0.0, 1.0);
	c.rgb = mix(c.rgb, vec3(0.105, 0.098, 0.092) * (0.7 + 0.6 * c.a), k * 0.88);
	// yükseklik: iz dibi koyu, sırtı tozlu açık
	c.rgb *= 0.80 + 0.40 * smoothstep(0.18, 0.82, z.b);
	c.rgb *= 0.90 + 0.20 * l3;
	vec2 e = nn * mix(0.95, 0.4, islak) + vec2(z.r, 1.0 - z.g) * 2.0 - vec2(1.0);
	n = vec3(clamp(e, vec2(-0.93), vec2(0.93)) * 0.5 + 0.5, 1.0);
	float kut = clamp(m.r * 1.06, 0.0, 1.0);
	o = vec3(mix(0.16, 1.0, kut) * mix(0.62, 1.0, smoothstep(0.15, 0.62, c.a)), mix(0.94, 0.30, islak), 0.0);
	r = c.rgb * mix(0.62, 1.0, kut);
	vec2 q = yp.xz;
	float dk = min(min(q.x - alan.x, alan.x + alan.z - q.x), min(q.y - alan.y, alan.y + alan.w - q.y));
	al = smoothstep(0.12, 0.95, dk / 3.4 + (l3 - 0.5) * 0.55 + (l1 - 0.5) * 0.35 + (c.a - 0.5) * 0.55 - 0.05);
	al = max(al, smoothstep(0.03, 0.22, yp.y)) * smoothstep(0.0, 0.6, dk);
}
"""


# ---------------------------------------------------------------- namlu ve kızak kancası, komşu bataryalar, tahta

## Dökümhanenin dev namlusu ve kızağı (assets/models/g/top/dev_namlu, dev_kizak) İKİSİ de geldiyse giydirilir; gelmediyse eski
## ilkel top görünür. Kızağın sıfırı topun kökü (yer), namlununki Pivot'tur (0; 1,6; 0). Düğüm adları ve çarpışma değişmez.
## UZAK'tan ötede dökümhanenin uzak kademesi (dev_top_k1, aynı atlaslar) çizilir.
static func top_giydir(kizak: Node3D, pivot: Node3D) -> bool:
	if not (TAS.var_mi("dev_namlu") and TAS.var_mi("dev_kizak")):
		return false
	var k1 := ResourceLoader.exists(TAS.YOL + "dev_top_k1.glb")
	for q: Array in [[kizak, "dev_kizak"], [pivot, "dev_namlu"]]:
		for n in (q[0] as Node3D).find_children("*", "MeshInstance3D", true, false):
			(n as MeshInstance3D).visible = false
		var s: Node3D = (load(TAS.YOL + q[1] + ".glb") as PackedScene).instantiate()
		for n in s.get_children():
			if String(n.name).begins_with("dev_gulle"):       # yedek gülleler mevzinin yatağında kullanılır (GULLE)
				s.remove_child(n)
				n.free()
		TAS.giydir(s, q[1])
		(q[0] as Node3D).add_child(s)
		if k1:
			for n in ([s] + s.find_children("*", "MeshInstance3D", true, false)):
				if n is MeshInstance3D:
					(n as MeshInstance3D).visibility_range_end = UZAK
					(n as MeshInstance3D).visibility_range_end_margin = 4.0
			var u := TAS.ag("dev_top_k1", q[1] + "_k1")
			var mi := _ekle(q[0], u, TAS.malzeme(q[1]), q[1] + "_k1")
			mi.visibility_range_begin = UZAK
			mi.visibility_range_begin_margin = 4.0
	return true


## Komşu batarya (siege_field._batteries): iri topta B, küçükte A ve C dönüşümlü
static func komsu(ebeveyn: Node3D, xf: Transform3D, iri: bool, sira: int) -> MeshInstance3D:
	var mi := _ekle(ebeveyn, ag("bat_uzak", "KomsuB" if iri else ("KomsuA" if sira % 2 == 0 else "KomsuC")), malzeme("bat_uzak"), "Komsu%d" % sira)
	mi.transform = xf
	return mi


## Oyuncunun tokmak sehpası: cannon_crew'un ince direklerini gizler, yerine yontma sehpa koyar (tokmak ve alma yeri ona dokunmaz).
## Mevzinin yerleşimindeki sehpa zaten doğru yerdeyse yalnız eski direkler gizlenir.
static func sehpa_tak(ekip: Node) -> void:
	var t: Node3D = ekip.get("_rammer_prop")
	if not var_mi() or t == null or t.get_index() == 0:
		return
	var st := t.get_parent().get_child(t.get_index() - 1) as Node3D
	if st == null or st.get_child_count() != 3 or Vector2(st.global_position.x - t.global_position.x, st.global_position.z - t.global_position.z).length() > 0.05:
		return
	st.visible = false


static func tahta(ebeveyn: Node3D) -> bool:
	if not var_mi():
		return false
	_ekle(ebeveyn, ag("bat_depo", "Tahta"), malzeme("bat_depo"), "Tahta")
	return true


## Tahtanın yazısı fırçayla yazılmış harflerle: metin, yer ve en aynı; yalnız yazı tipi ve kireç beyazı
static func tahta_yazi(l: Label3D, en: float) -> void:
	if not var_mi() or not ResourceLoader.exists(YAZI):
		return
	var f: Font = load(YAZI)
	l.font = f
	l.font_size = 96
	l.modulate = Color("e6dfcc")
	var w := f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	l.pixel_size = minf(en / maxf(w, 1.0), 0.0024)


## Atış çentiği: tek fırça darbesi (eski kutunun yeri, boyu ve eğimi). false: yazı tipi yok, eski kutu çizilsin
static func cizik(ebeveyn: Node3D, yer: Vector3, isabet: bool) -> bool:
	if not var_mi() or not ResourceLoader.exists(YAZI):
		return false
	var l := Label3D.new()
	l.text = "I"
	l.font = load(YAZI)
	l.font_size = 128
	l.pixel_size = 0.34 / (0.72 * 128.0)
	l.modulate = Color("c2402c") if isabet else Color("e6dfcc")
	l.outline_size = 0
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.double_sided = false
	l.position = yer + Vector3(0, 0, 0.004)
	l.rotation_degrees = Vector3(0, 0, 8)
	ebeveyn.add_child(l)
	return true


# ---------------------------------------------------------------- canlı kap

## Mevzinin kabı: topun köküyle birlikte kurulur ama geri tepmeyi izlemez; halatı ve bocurgatı Screen'in açısına bağlar;
## göğün rengi değişince ortam ışığını tazeler; meşaleleri akşam ve gece yakar.
class Kok extends Node3D:
	var ekran: Node3D
	var siper: MeshInstance3D
	var siper_uzak: MeshInstance3D
	var halat: MultiMeshInstance3D
	var dugum: MultiMeshInstance3D
	var tambur: MultiMeshInstance3D
	var isiklar: Array = []
	var _aci := -9.0
	var _boy0 := 0.0
	var _imza := 0
	var _say := 0
	var _alev: Array[Node3D] = []
	var _isik: Array[OmniLight3D] = []
	var _gun := -1.0
	var kisik := 1.0                   # meşalelerin kısılması (1 tam, 0 sönük)

	func _ready() -> void:
		var g := get_parent() as Node3D
		global_transform = g.global_transform

	func _process(_d: float) -> void:
		guncelle(false)

	func guncelle(hepsi: bool) -> void:
		var g := get_parent() as Node3D
		if is_inside_tree():
			# yer yalnız gerçekten taşınınca izlenir (sahne kurulurken ova kayması); 77 cm'lik geri tepme mevziyi oynatmaz
			if global_position.distance_to(g.global_position) > 1.5 or global_basis.z.dot(g.global_basis.z) < 0.999:
				global_transform = g.global_transform
			_say += 1
			if _say % 6 == 1 or hepsi:
				_ortam()
		if ekran != null and absf(ekran.rotation.x - _aci) > 0.0002:
			_aci = ekran.rotation.x
			_kur()

	func _kur() -> void:
		var s := Transform3D(Basis(Vector3.RIGHT, _aci), MENTESE)
		siper.transform = s
		if siper_uzak != null:
			siper_uzak.transform = s
		for i in 2:
			var yan := Vector3(1.0 if i == 0 else -1.0, 1, 1)
			var p := MAKARA * yan
			var h := s * (HALKA * yan)
			var v := h - p
			var boy := v.length()
			if _boy0 == 0.0:
				_boy0 = boy
			var y := -v / boy
			var x := y.cross(Vector3.BACK).normalized()
			var b := Basis(x, y, x.cross(y))
			for k in HALAT_N:
				halat.multimesh.set_instance_transform(i * HALAT_N + k, Transform3D(Basis(b.x, b.y * boy / HALAT_N, b.z), p + v * (float(k) / HALAT_N)))
			dugum.multimesh.set_instance_transform(i, Transform3D(b, h))
			tambur.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, (boy - _boy0) / TAMBUR_R), BOCURGAT * yan))

	func _ortam() -> void:
		var env: Environment = null
		var w := get_world_3d()
		var kam := get_viewport().get_camera_3d()
		if kam != null and kam.environment != null:
			env = kam.environment
		elif w != null:
			env = w.environment if w.environment != null else w.fallback_environment
		if env == null:
			return
		var ust := env.ambient_light_color
		var uf := ust
		if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			ust = (env.sky.sky_material as ProceduralSkyMaterial).sky_top_color
			uf = (env.sky.sky_material as ProceduralSkyMaterial).sky_horizon_color
		var im := hash([env.get_instance_id(), ust, uf, env.ambient_light_energy, env.tonemap_exposure, env.glow_enabled, env.adjustment_enabled])
		if im == _imza:
			return
		_imza = im
		var golge := false
		for l in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			golge = golge or ((l as DirectionalLight3D).shadow_enabled and (l as DirectionalLight3D).is_visible_in_tree())
		ISIK.ortam(env, Color("94805e"), golge)
		_gun = smoothstep(0.30, 0.46, ust.get_luminance())
		kis(kisik)

	func kis(oran: float) -> void:
		kisik = oran
		for a in _alev:
			a.visible = _gun < 0.6 and kisik > 0.12
			a.scale = Vector3.ONE * lerpf(0.55, 1.0, kisik)
		for l in _isik:
			l.set_meta("base", 2.1 * (1.0 - _gun) * kisik)
			l.light_energy = 2.1 * (1.0 - _gun) * kisik

	func mesale(yer: Vector3, liste: Array) -> void:
		var a := Node3D.new()
		a.position = yer + Vector3(0, 2.14, 0)
		add_child(a)
		Flame.add(a, Vector3.ZERO, 0.26, 0.52, 1.1)
		_alev.append(a)
		var l := OmniLight3D.new()
		l.position = yer + Vector3(0, 2.62, 0)
		l.light_color = Color("ff9a40")
		l.omni_range = 9.5
		l.set_meta("base", 0.0)
		l.light_energy = 0.0
		add_child(l)
		_isik.append(l)
		liste.append(l)
		_imza = 0
