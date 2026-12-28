extends RefCounted
## ŞEHİR-3 yardımcıları (IstSehir'in eser kurucuları; catalog() yok, modül taramasına girmez):
##   palace(): Blakherna Sarayı (Tekfur Sarayı dili: üç katlı, taş-tuğla şeritli cephe, kemerli pencere sıraları,
##             zemin katta kemerli revak, üst katta balkon, kiremit kırma çatı, yan kuleler, şehir yanında avlu).
## Yerel düzen: sur iç yüzü z ≈ +2 (dış +z), saray gövdesi z −26…−16, avlu z −26…−44 (şehre bakar).

const Bekle := preload("res://scripts/veri/bekle.gd")

const BitkiKit := preload("res://scripts/level/bitki_kit.gd")
const SURDOKU := preload("res://scripts/world/ist/sur_doku.gd")
const STONE := Color("d8c8a8")
const BRICK := Color("9a5040")
const TILE := Color("a4553a")
const DARK := Color("221c18")
const LIT := Color("ffc070")

# ---------------------------------------------------------------- ESER PALETİ (ÇEVRE-4; kalite notu 21)
## Bütün eserlerin TEK paleti. Eser kurucularının (parça dosyaları, eski dünyanın Ayasofya kabuğu) renkleri kurulumdan
## sonra palet() ile bu tonlara indirilir: oyuncak doygunluğu gider, eserler evlerle aynı palete iner.
##   ton            renk      HSV doygunluk / parlaklık   kullanım
const P_TUGLA := Color("8e5646")      # 0,51 / 0,56   Bizans tuğlası: mat kiremit-kızıl (geniş harç derzi dokuda)
const P_TUGLA_K := Color("74483b")    # 0,49 / 0,45   koyu tuğla (payanda, kemer kaşı, yıkık duvar)
const P_KIREMIT := Color("94594a")    # 0,50 / 0,58   çatı kiremidi (soluk)
const P_KURSUN := Color("7a838b")     # 0,12 / 0,55   kurşun kubbe ve çatı: mavi-gri
const P_MERMER := Color("ddd4c2")     # 0,12 / 0,87   Prokonnesos mermeri: sıcak kırık beyaz
const P_TAS := Color("c2b59a")        # 0,21 / 0,76   kireçtaşı: gri-krem
const P_TAS_K := Color("a3977f")      # 0,22 / 0,64   koyu taş (söve, kaide, moloz)
const P_DOSEME := Color("c3b8a0")     # 0,18 / 0,76   meydan/avlu döşemesi: her meydanda aynı sıcak gri-krem
const P_PORFIR := Color("5c3836")     # 0,41 / 0,36   porfir: koyu erguvan-kahve (macenta değil)
const P_AHSAP := Color("6a4a30")      # 0,55 / 0,42   ahşap
const P_ALTIN := Color("b49650")      # 0,56 / 0,71   yaldız (haç, başlık)
const P_YESIL := Color("5d7046")      # 0,37 / 0,44   ot, sarmaşık, yosun
const DOYGUNLUK_EN := 0.55            # hiçbir eser rengi bunu aşmaz (bayrak, tente dâhil)

## Renk → paletteki karşılığı (ton ailesi korunur, doygunluk/parlaklık sınırlanır, ton palete çekilir)
static func ton(c: Color) -> Color:
	var h := c.h
	var s := c.s
	var v := c.v
	if s < 0.07:
		# nötr: açıklar sıcak kırık beyaza (nane-beyaz/camgöbeği beyaz gider), koyular olduğu gibi
		if v > 0.62:
			return Color.from_hsv(0.11, 0.10, minf(v, 0.84), c.a)
		return c
	if h < 0.105 or h > 0.965:
		# kızıl-turuncu-kahve: tuğla, kiremit, bayrak, ahşap
		var hh := 0.03 if h < 0.5 else 0.0
		if h < 0.105:
			hh = lerpf(h, 0.035, 0.6)
		var s2 := minf(s, 0.53)
		var v2 := minf(v, 0.70)
		if s > 0.45 and v > 0.45:
			v2 = minf(v2 * 0.93, 0.62)        # parlak turuncu tuğla / düz kırmızı çatı → mat
		return Color.from_hsv(hh, s2, v2, c.a)
	if h < 0.17:
		# krem-sarı-altın: taş, mermer, yaldız
		var s3 := minf(s, 0.24) if v > 0.7 else minf(s, DOYGUNLUK_EN)
		return Color.from_hsv(lerpf(h, 0.11, 0.5), s3, minf(v, 0.84), c.a)
	if h < 0.46:
		# yeşil: bitki, yosun
		return Color.from_hsv(lerpf(h, 0.25, 0.3), minf(s, 0.42), minf(v, 0.60), c.a)
	if h < 0.72:
		# mavi: kurşun kubbe (gök mavisi kubbe → mavi-gri), mavi boya
		if s < 0.6 or v > 0.6 or v < 0.4:
			# koyu lacivert kubbe (Khora, Pammakaristos) de kurşun: alt sınır yüksek (toon gölgede siyaha kaçmasın)
			return Color.from_hsv(0.58, minf(s, 0.08), clampf(v * 0.78, 0.44, 0.50), c.a)
		return Color.from_hsv(h, minf(s, 0.40), minf(v, 0.55), c.a)
	# mor-macenta: porfir
	return Color.from_hsv(0.99, minf(s, 0.42), minf(v, 0.42), c.a)


static var _palet_mat := {}
static var _palet_tex := {}

static func _tex_serit(img: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.s > 0.12 and c.h > 0.46 and c.h < 0.72:
				# mavi/lacivert (kurşun dokusu): mavi-gri, toon gölgede siyaha kaçmayacak açıklıkta
				img.set_pixel(x, y, Color.from_hsv(0.58, 0.08, clampf(c.v * 1.5, 0.42, 0.62), c.a))
			elif c.s > 0.12:
				var hh := c.h
				if hh < 0.105 or hh > 0.965:
					hh = lerpf(hh if hh < 0.5 else hh - 1.0, 0.035, 0.5)
					if hh < 0.0:
						hh += 1.0
				img.set_pixel(x, y, Color.from_hsv(hh, minf(c.s, 0.46) * 0.92, c.v * (0.84 if hh < 0.12 or hh > 0.9 else 0.95)))
			else:
				# nötr pikseller sıcak gri-krem (nane-beyaz / camgöbeği gölge gitsin)
				img.set_pixel(x, y, Color(c.r * 0.97, c.g * 0.94, c.b * 0.86, c.a))


## Desen dokusunun paletli kopyası (dokular kendi rengini taşır: parlak turuncu tuğla dokusu da indirilir)
static func _tex_of(t: Texture2D) -> Texture2D:
	if t == null or not (t is ImageTexture) or DisplayServer.get_name() == "headless":
		return t
	var key := t.get_rid()
	if _palet_tex.has(key):
		return _palet_tex[key]
	var img := t.get_image()
	if img == null:
		_palet_tex[key] = t
		return t
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	# Piksel döngüsü şeritlere bölünür, iş parçacıklarında yürür (açık dünya P7: şehir kurulumunun saniyelerini alıyordu); sonuç aynı
	var w := img.get_width()
	var hgt := img.get_height()
	const SERIT := 16
	var parca: Array = []
	for y in range(0, hgt, SERIT):
		parca.append(img.get_region(Rect2i(0, y, w, mini(SERIT, hgt - y))))
	var is_no := WorkerThreadPool.add_group_task(func(i: int) -> void: _tex_serit(parca[i]), parca.size(), -1, true, "eser_doku")
	while not WorkerThreadPool.is_group_task_completed(is_no):
		Bekle.bosalt()
		OS.delay_usec(100)
	Bekle.obek(is_no)
	for i in parca.size():
		var pi: Image = parca[i]
		img.blit_rect(pi, Rect2i(0, 0, w, pi.get_height()), Vector2i(0, i * SERIT))
	img.generate_mipmaps()
	var nt := ImageTexture.create_from_image(img)
	_palet_tex[key] = nt
	return nt


static func _mat_of(m: Material) -> Material:
	if not (m is StandardMaterial3D):
		return m
	var sm := m as StandardMaterial3D
	if sm.vertex_color_use_as_albedo or sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return m
	var key := sm.get_instance_id()
	if _palet_mat.has(key):
		return _palet_mat[key]
	var c := sm.albedo_color
	var nc := ton(c)
	if sm.albedo_texture != null and (sm.albedo_texture == Props._pattern_tex("flagstone") or sm.albedo_texture == Props._pattern_tex("cobble")):
		# döşeme: her meydanda aynı sıcak gri-krem (kalite notu 28)
		nc = P_DOSEME.lerp(nc, 0.25)
	var nt := _tex_of(sm.albedo_texture) if sm.albedo_texture != null else null
	if nt != null and nc.s > 0.2:
		# desen dokusu rengini kendisi taşır: kızıl renk × kızıl doku çarpımı doygunluğu yeniden yükseltiyordu
		# (Galata Kulesi külahı, Studios çatısı koyu kırmızı kalıyordu): renk ağırlıklı olarak açıklık verir
		nc = Color.from_hsv(nc.h, nc.s * 0.35, minf(nc.v * 1.12, 0.88), nc.a)
	if nc.is_equal_approx(c) and nt == sm.albedo_texture:
		_palet_mat[key] = m
		return m
	var d := sm.duplicate() as StandardMaterial3D
	d.albedo_color = nc
	if nt != null:
		d.albedo_texture = nt
	if sm.emission_enabled and not sm.emission.is_equal_approx(LIT):
		d.emission = ton(sm.emission)
	if nc.h > 0.46 and nc.h < 0.72 and nc.s < 0.12:
		# kurşun: mat (parlak toon yansıması gök rengini alıp kubbeyi açık maviye çeviriyordu)
		d.metallic = 0.0
		d.metallic_specular = 0.12
		d.roughness = 1.0
		d.rim_enabled = false
	_palet_mat[key] = d
	return d


static var _palet_ag := {}

## Köşe renkli ağ (parçanın kendi pişirmesi, ör. Galata): köşe renkleri palete indirilmiş kopya (ağ başına önbellek)
static func _ag_of(m: Mesh) -> Mesh:
	if not (m is ArrayMesh):
		return m
	var key := m.get_rid()
	if _palet_ag.has(key):
		return _palet_ag[key]
	var am := ArrayMesh.new()
	var renk := {}
	for si in m.get_surface_count():
		var arr := m.surface_get_arrays(si)
		var cols = arr[Mesh.ARRAY_COLOR]
		if cols is PackedColorArray and (cols as PackedColorArray).size() > 0:
			var pc := cols as PackedColorArray
			# art arda köşeler çoğunlukla aynı renk (yüz, blok): sözlüğe yalnız renk değişince bakılır (açık dünya P7: kurulum süresi)
			var son := pc[0]
			var yeni: Color = renk.get_or_add(son, ton(son))
			for i in pc.size():
				var c := pc[i]
				if c != son:
					son = c
					if not renk.has(c):
						renk[c] = ton(c)
					yeni = renk[c]
				pc[i] = yeni
			arr[Mesh.ARRAY_COLOR] = pc
		am.add_surface_from_arrays(m.surface_get_primitive_type(si), arr)
		am.surface_set_material(si, m.surface_get_material(si))
	_palet_ag[key] = am
	return am


static func _vc_mat(m: Material) -> Material:
	if not (m is StandardMaterial3D) or (m as StandardMaterial3D).albedo_texture == null:
		return m
	var key := m.get_instance_id()
	if _palet_mat.has(key):
		return _palet_mat[key]
	var nt := _tex_of((m as StandardMaterial3D).albedo_texture)
	var d: Material = m
	if nt != (m as StandardMaterial3D).albedo_texture:
		d = m.duplicate()
		(d as StandardMaterial3D).albedo_texture = nt
	_palet_mat[key] = d
	return d


## Bir eserin kurulu katmanını palete indirir (pişirmeden önce). Köşe renkli ağların köşe renkleri de indirilir.
static func palet(n: Node) -> int:
	var k := 0
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		var gi := c as GeometryInstance3D
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
			var am0 := gi.material_override if gi.material_override != null else (gi as MeshInstance3D).get_active_material(0)
			if am0 is BaseMaterial3D and (am0 as BaseMaterial3D).vertex_color_use_as_albedo:
				var mi0 := gi as MeshInstance3D
				mi0.mesh = _ag_of(mi0.mesh)
				# köşe renkli ağın desen dokusu da (kiremit/tuğla dokusu kendi rengini taşır)
				if gi.material_override != null:
					gi.material_override = _vc_mat(gi.material_override)
				else:
					for si in mi0.mesh.get_surface_count():
						var smv := mi0.get_active_material(si)
						if smv != null and _vc_mat(smv) != smv:
							mi0.set_surface_override_material(si, _vc_mat(smv))
				k += 1
				continue
		if gi.material_override != null:
			var nm := _mat_of(gi.material_override)
			if nm != gi.material_override:
				gi.material_override = nm
				k += 1
			continue
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
			var mi := gi as MeshInstance3D
			for si in mi.mesh.get_surface_count():
				var om := mi.get_surface_override_material(si)
				var sm := om if om != null else mi.mesh.surface_get_material(si)
				if sm == null:
					continue
				var nm2 := _mat_of(sm)
				if nm2 != sm:
					mi.set_surface_override_material(si, nm2)
					k += 1
	return k


static func _sol(n: Node3D, size: Vector3, pos: Vector3, col: Color, pat: String, lod: int) -> void:
	if lod == 0:
		var b := Props.solid(n, size, pos, Color.WHITE)
		Props.set_pattern(b, col, pat)
	else:
		Props.box(n, size, pos, col)


## Görünmez çarpışma kutusu (yalnız yakın katman): v2 şehrinde eserin ağını katılaştıran başka bir şey yok. Hepsi tek gövdede.
static func _kat(n: Node3D, lod: int, boy: Vector3, yer: Vector3, yaw := 0.0) -> void:
	if lod != 0:
		return
	var b := n.get_node_or_null("EserCarp") as StaticBody3D
	if b == null:
		b = StaticBody3D.new()
		b.name = "EserCarp"
		n.add_child(b)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = boy
	cs.shape = bs
	cs.position = yer
	cs.rotation_degrees.y = yaw
	b.add_child(cs)


## Geçidin kemeri: iki ayağın arasında, üzengi noktasından (c) yukarı r yarıçaplı gerçek yay; önü arkası dolu, altı açık.
## ust: dolgunun bittiği yükseklik (c'den), d: kalınlık (z boyunca). Kilit taşlı tuğla kaş iki yüzde de var.
static func _gecit_kemeri(n: Node3D, lod: int, c: Vector3, r: float, ust: float, d: float, renk: Color) -> void:
	var ag := IstSurlar.KULE.Ag.new()
	var N := 14 if lod == 0 else 8
	for i in N:
		var a0 := PI * i / N
		var a1 := PI * (i + 1) / N
		var p0 := Vector3(cos(a0) * r, sin(a0) * r, 0)
		var p1 := Vector3(cos(a1) * r, sin(a1) * r, 0)
		for s: float in [-1.0, 1.0]:
			var f := Vector3(0, 0, s * d * 0.5)
			ag.quad(c + p0 + f, c + p1 + f, c + Vector3(p1.x, ust, 0) + f, c + Vector3(p0.x, ust, 0) + f, Vector3(0, 0, s), renk)
			var k := 1.0 + 0.36 / r          # kaş taşları
			var g := Vector3(0, 0, s * (d * 0.5 + 0.05))
			var kas := (P_TUGLA_K if i % 2 == 0 else renk.darkened(0.08))
			ag.quad(c + p0 + g, c + p1 + g, c + p1 * k + g, c + p0 * k + g, Vector3(0, 0, s), kas)
			ag.quad(c + p0 * k + g, c + p1 * k + g, c + p1 * k + f, c + p0 * k + f, p0 + p1, kas.darkened(0.15))
		var h := Vector3(0, 0, d * 0.5 + 0.05)
		ag.quad(c + p0 - h, c + p1 - h, c + p1 + h, c + p0 + h, -(p0 + p1), renk.darkened(0.22))
	ag.mesh_ekle(n, load("res://scripts/level/moloz.gd").tas_mat(), "GecitKemeri")


## Kemerli açıklık (cephede): koyu dikdörtgen + yarım daire tepe + tuğla kemer çerçevesi. nz: cephenin dış normali (±x ya da ±z)
static func _arch(n: Node3D, c: Vector3, w: float, h: float, nrm: Vector3, lit: bool, gece: bool, lod: int) -> void:
	var along_x := absf(nrm.z) > 0.5
	var off := nrm * 0.03
	var rot := Vector3(90, 0, 0) if along_x else Vector3(0, 0, 90)
	var dsz := Vector3(w, h - w * 0.5, 0.06) if along_x else Vector3(0.06, h - w * 0.5, w)
	var col := DARK
	var em := 0.0
	if lit:
		col = LIT
		em = 2.2 if gece else 0.35
	var body := c + Vector3(0, (h - w * 0.5) * 0.5, 0) + off
	var mi := Props.box(n, dsz, body, col)
	if lit:
		mi.material_override = Props.mat(LIT, em, false, "", false)
	if lod <= 1:
		var top := Props.cyl(n, w * 0.5, 0.06, c + Vector3(0, h - w * 0.5, 0) + off, col, rot, 10)
		if lit:
			top.material_override = Props.mat(LIT, em, false, "", false)
		# tuğla kemer (dış yay) ve eşik
		Props.cyl(n, w * 0.5 + 0.28, 0.04, c + Vector3(0, h - w * 0.5, 0) + nrm * 0.015, BRICK, rot, 10)
		var sill := Vector3(w + 0.4, 0.18, 0.3) if along_x else Vector3(0.3, 0.18, w + 0.4)
		Props.box(n, sill, c + Vector3(0, -0.09, 0) + nrm * 0.12, STONE.lightened(0.1))


static var _oda: ShaderMaterial

## Zemin kat açıklıklarının ardındaki oda (tek düzlem, ek ağ yok): kalın duvarın yanağı, iki renk badanalı arka duvar, niş, döşeme, kirişli
## tavan, masa ve asılı kandil. UV: açıklığın yereli (m; x ortadan, y eşikten), renk: r güç, g kandilin yeri, b niş (1: içeri açılmış kapı).
## (Eskiden yalnız bulanık turuncu bir lekeydi: içeride mekân yoktu.)
static func _oda_mat() -> ShaderMaterial:
	if _oda == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 l;
varying vec3 nn;
void vertex() {
	l = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX;
	nn = NORMAL;
}
float kemer(vec2 q) { return step(abs(q.x), 1.2) * step(0.0, q.y) * (q.y < 2.2 ? 1.0 : step(length(vec2(q.x, q.y - 2.2)), 1.2)); }
void fragment() {
	vec3 L = normalize(l);
	vec3 n = normalize(nn);
	vec3 rd = vec3(-dot(L, vec3(n.z, 0.0, -n.x)), -L.y, max(dot(L, n), 0.06));
	vec3 ro = vec3(UV, 0.0);
	float tit = 0.92 + 0.08 * sin(TIME * 3.1 + COLOR.g * 40.0 + sin(TIME * 7.3));
	float guc = COLOR.r * tit;
	vec3 lp = vec3((COLOR.g - 0.5) * 2.4, 1.95, 1.9);
	vec3 col;
	if (kemer(ro.xy + rd.xy / rd.z * 0.42) < 0.5) {
		float d = 0.0;      // yanağın neresi: dışa yakın karanlık, içe yakın kandil vurur
		for (int i = 1; i < 6; i++) { d += kemer(ro.xy + rd.xy / rd.z * 0.42 * float(i) / 6.0); }
		col = vec3(0.50, 0.38, 0.25) * (0.03 + guc * 0.34 * d / 5.0);
	} else {
		float tx = ((rd.x > 0.0 ? 1.95 : -1.95) - ro.x) / (abs(rd.x) < 1e-4 ? 1e-4 : rd.x);
		float ty = ((rd.y > 0.0 ? 3.6 : 0.0) - ro.y) / (abs(rd.y) < 1e-4 ? 1e-4 : rd.y);
		float tz = 3.8 / rd.z;
		float m = min(tx, min(ty, tz));
		vec3 h = ro + rd * m;
		vec3 N = vec3(0.0, 0.0, -1.0);
		vec3 badana = h.y < 1.05 ? vec3(0.40, 0.14, 0.09) : vec3(0.66, 0.52, 0.35);
		badana = mix(badana, vec3(0.80, 0.62, 0.30), smoothstep(0.045, 0.03, abs(h.y - 1.05)));
		col = badana;
		if (m == tz) {
			vec2 q = vec2(h.x - (COLOR.b - 0.5) * 1.6, h.y);
			float nis = step(abs(q.x), 0.40) * step(1.2, q.y) * (q.y < 1.95 ? 1.0 : step(length(vec2(q.x, q.y - 1.95)), 0.40));
			col = mix(col, vec3(0.20, 0.12, 0.08), nis);
		} else if (m == ty) {
			N = vec3(0.0, rd.y > 0.0 ? -1.0 : 1.0, 0.0);
			if (rd.y > 0.0) { col = mix(vec3(0.30, 0.19, 0.11), vec3(0.13, 0.08, 0.05), step(0.5, fract(h.z / 0.55))); }
			else {
				vec2 k = floor(vec2(h.x, h.z) / 0.42);
				col = mix(vec3(0.50, 0.38, 0.26), vec3(0.30, 0.17, 0.12), mod(k.x + k.y, 2.0));
				col *= 0.6 + 0.4 * smoothstep(0.0, 0.03, min(fract(h.x / 0.42), fract(h.z / 0.42)));
			}
		} else { N = vec3(-sign(rd.x), 0.0, 0.0); }
		float tm = 2.7 / rd.z;      // duvar dibindeki örtülü masa
		vec3 g = ro + rd * tm;
		float mx = (0.5 - COLOR.g) * 2.2;
		if (tm < m && g.y < 0.82 && abs(g.x - mx) < 0.75) { m = tm; h = g; N = vec3(0.0, 0.0, -1.0); col = g.y > 0.72 ? vec3(0.62, 0.50, 0.36) : vec3(0.34, 0.10, 0.09) * (0.75 + 0.25 * sin(g.x * 34.0)); }
		if (COLOR.b > 0.95 && rd.x < 0.0) {      // içeri açılmış kanat
			float tk = (-1.14 - ro.x) / rd.x;
			vec3 a = ro + rd * tk;
			if (tk > 0.0 && tk < m && a.z > 0.3 && a.z < 1.5 && a.y < 2.9) { m = tk; h = a; N = vec3(1.0, 0.0, 0.0); col = vec3(0.42, 0.27, 0.16) * (0.7 + 0.3 * step(0.06, fract(a.z / 0.295))); if (abs(a.y - 0.45) < 0.045 || abs(a.y - 1.95) < 0.045) { col = vec3(0.12); } }
		}
		vec3 d = lp - h;
		float d2 = dot(d, d);
		col *= vec3(1.0, 0.66, 0.36) * guc * (0.07 + 1.55 * max(dot(N, d) / sqrt(d2), 0.0) / (0.45 + d2));
		float tz2 = lp.z / rd.z;      // kandilin zinciri
		vec3 z = ro + rd * tz2;
		if (tz2 < m && abs(z.x - lp.x) < 0.012 && z.y > lp.y) { col *= 0.2; }
		float tl = dot(lp - ro, rd);
		vec3 e = lp - ro - rd * tl;
		if (tl < m) { col += guc * (vec3(1.0, 0.80, 0.45) * exp(-dot(e, e) / 0.004) + vec3(1.0, 0.52, 0.18) * exp(-dot(e, e) / 0.12) * 0.16); }
	}
	ALBEDO = col + vec3(0.010, 0.008, 0.010);
}
"""
		_oda = ShaderMaterial.new()
		_oda.shader = sh
	return _oda


## Sarayın kabartması (yalnız lod 0, tek ağ): köşelerde iki yöne dönüşümlü taşan yontma taş, pencerelerin çevresinde duvardan
## taşan taş-tuğla dönüşümlü kemer ve söve, zemin katta sütun başlıklarından kalkan kemerli revak. Eskiden desen düz duvar
## kâğıdı gibi, sütunlar kemersiz ve başlıksız duvarın önünde boşta duruyordu.
static func _zemin_kat(n: Node3D, z0: float, z1: float, gece: bool) -> void:
	var ag := IstSurlar.KULE.Ag.new()
	var ic := SurfaceTool.new()
	ic.begin(Mesh.PRIMITIVE_TRIANGLES)
	var demir := Color("35332f")
	var tas := Color("b3a58a")
	var R := 1.2
	var Y0 := 1.0
	var ym := Y0 + 3.4 - R
	var ust := func(dx: float) -> float: return ym + sqrt(maxf(R * R - dx * dx, 0.0))
	for side: float in [1.0, -1.0]:
		var zf := z1 if side > 0.0 else z0
		var nrm := Vector3(0, 0, side)
		var tur: Array = ["izgara", "izgara", "aralik", "izgara", "kapi", "izgara"] if side > 0.0 else ["izgara", "kapi", "izgara", "aralik", "izgara", "izgara"]
		for k in 6:
			var x := -10.0 + k * 4.0
			var t: String = tur[k]
			var guc: float = ([0.45, 0.9, 1.0, 0.3, 0.0, 0.65][k] if side > 0.0 else [0.3, 0.0, 0.7, 1.0, 0.4, 0.8][k]) * (1.0 if gece else 0.16)
			if t != "kapi":      # açıklığın ardındaki oda: gölgelendirici duvarı, döşemeyi, kandili göz açısına göre çizer (_oda_mat)
				var o := Vector3(x, Y0 + 1.6, zf + side * 0.066)
				var cev: Array = [Vector3(x - R, Y0, o.z), Vector3(x + R, Y0, o.z)]
				for q in 13:
					cev.append(Vector3(x + cos(PI * q / 12.0) * R, ym + sin(PI * q / 12.0) * R, o.z))
				var kc := Color(guc, 0.5 + [0.3, -0.25, 0.1, -0.35, 0.0, 0.2][k], 1.0 if t == "aralik" else [0.2, 0.7, 0.0, 0.5, 0.0, 0.35][k])
				for q in cev.size():
					for p: Vector3 in [o, cev[q], cev[(q + 1) % cev.size()]]:
						ic.set_color(kc)
						ic.set_normal(nrm)
						ic.set_uv(Vector2((p.x - x) * side, p.y - Y0))
						ic.add_vertex(p)
			if t == "izgara":      # dövme demir parmaklık: dik çubuklar, üç yatay kuşak
				for q in 7:
					var dx := -0.99 + q * 0.33
					ag.kutu(Vector3(x + dx, Y0, zf + side * 0.12), Vector3.RIGHT, nrm, 0.042, float(ust.call(dx)) - Y0, 0.034, demir.lightened(0.05 * (q % 2)))
				for y: float in [Y0 + 0.5, Y0 + 1.35, Y0 + 2.2]:
					ag.kutu(Vector3(x, y, zf + side * 0.11), Vector3.RIGHT, nrm, R * 2.0, 0.055, 0.05, demir.darkened(0.15))
				continue
			for s: float in [-1.0, 1.0]:      # iki kanat: dörder kalas, iki demir kuşak, halka; "aralik"ta bir kanat içeri açık (_oda_mat çizer; dışa açılınca basamağın üstünde boşta duruyordu)
				if t == "aralik" and s * side < 0.0:
					continue
				var mente := Vector3(x + s * R, 0, zf + side * 0.09)
				var ey := Vector3(-s, 0, 0)      # menteşeden kanadın ucuna
				var yz := ey.cross(Vector3.UP).normalized()
				if yz.z * side < 0.0:
					yz = -yz
				for q in 4:
					var d0 := q * 0.295 + 0.012
					var d1 := (q + 1) * 0.295 - 0.006
					var h0: float = ust.call(R - d0)
					var h1: float = ust.call(R - d1)
					var renk := Color("5a4029").darkened([0.0, 0.16, 0.06, 0.22][(q + k) % 4])
					var a0 := mente + ey * d0 + Vector3(0, Y0 + 0.02, 0)
					var a1 := mente + ey * d1 + Vector3(0, Y0 + 0.02, 0)
					var u0 := mente + ey * d0 + Vector3(0, h0 - 0.02, 0)
					var u1 := mente + ey * d1 + Vector3(0, h1 - 0.02, 0)
					var f := yz * 0.06
					ag.quad(a0 + f, a1 + f, u1 + f, u0 + f, yz, renk)
					ag.quad(a0, a1, u1, u0, -yz, renk.darkened(0.3))
					ag.quad(a0, u0, u0 + f, a0 + f, -ey, renk.darkened(0.35))
					ag.quad(a1, u1, u1 + f, a1 + f, ey, renk.darkened(0.25))
					ag.quad(u0, u1, u1 + f, u0 + f, Vector3.UP, renk.darkened(0.2))
				for y: float in [Y0 + 0.45, Y0 + 1.95]:
					ag.kutu(mente + ey * 0.55 + Vector3(0, y, 0) + yz * 0.06, ey, yz, 1.06, 0.085, 0.022, demir)
					for q in 4:
						ag.kutu(mente + ey * (0.14 + q * 0.27) + Vector3(0, y + 0.022, 0) + yz * 0.08, ey, yz, 0.045, 0.045, 0.018, demir.lightened(0.14))
				ag.kutu(mente + ey * 1.03 + Vector3(0, Y0 + 1.12, 0) + yz * 0.06, ey, yz, 0.1, 0.16, 0.03, demir.lightened(0.1))
			for j in 5:      # eşiğe çıkan basamaklar (kemerin tabanı yerden 1 m yukarıda)
				var d0 := 0.0 if j == 0 else 0.36 + (j - 1) * 0.29
				ag.kutu(Vector3(x, 0, zf + side * d0), Vector3.RIGHT, nrm, 2.3, 0.98 - j * 0.2, 0.36 if j == 0 else 0.29, tas.darkened(0.06 + 0.07 * (j % 3)))
	ag.mesh_ekle(n, load("res://scripts/level/moloz.gd").kirik_mat(), "SarayZeminKat")      # yontma izli taş (düz boya mor gri kutu gibiydi)
	var mi := MeshInstance3D.new()
	mi.name = "SarayIcIsik"
	mi.mesh = ic.commit()
	mi.material_override = _oda_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	n.add_child(mi)


static func _kabartma(n: Node3D, W: float, H: float, z0: float, z1: float, zc: float) -> void:
	var ag := IstSurlar.KULE.Ag.new()
	var tas := Color("b3a58a")
	var tugla := Color("8a5240")
	var blok := func(m: Vector3, b: Vector3, c: Color) -> void:
		ag.kutu(m - Vector3(0, b.y * 0.5, b.z * 0.5), Vector3.RIGHT, Vector3.BACK, b.x, b.y, b.z, c, true)
	var i := 0
	# köşe taşları: gövde ve iki yan kule
	var kose: Array = []
	for sx: float in [-1.0, 1.0]:
		for z: float in [z0, z1]:
			kose.append([Vector2(sx * W * 0.5, z), Vector2(sx, 1.0 if z == z1 else -1.0), H - 0.4])
		for ex: float in [-1.0, 1.0]:
			for ez: float in [-1.0, 1.0]:
				kose.append([Vector2(sx * (W * 0.5 + 2.4) + ex * 2.7, zc + 1.0 + ez * 2.7), Vector2(ex, ez), 19.9])
	for k: Array in kose:
		var y := 0.0
		while y + 0.6 < float(k[2]):
			var uz := i % 2 == 0
			var b := Vector3(0.95 if uz else 0.5, 0.56, 0.5 if uz else 0.95)
			var o: Vector2 = k[0]
			var d: Vector2 = k[1]
			blok.call(Vector3(o.x - d.x * (b.x * 0.5 - 0.07), y + 0.3, o.y - d.y * (b.z * 0.5 - 0.07)), b, tas.darkened(0.05 * (i % 4)))
			y += 0.6
			i += 1
	# kemer halkası: duvar yüzünden (nrm) taşan dönüşümlü taşlar + söveler. c: açıklığın taban ortası, r: iç yarıçap
	var halka := func(c: Vector3, r: float, h: float, nrm: Vector3, kal: float, on: float) -> void:
		var t := Vector3(absf(nrm.z), 0, absf(nrm.x))
		var m := c + Vector3(0, h - r, 0)
		var adim := 11
		for q in adim:
			var a0 := PI * q / adim + 0.012
			var a1 := PI * (q + 1) / adim - 0.012
			var renk := (tas if q % 2 == 0 else tugla).darkened(0.04 * (q % 3))
			var p: Array = []
			for u: Array in [[a0, r], [a1, r], [a1, r + kal], [a0, r + kal]]:
				p.append(m + t * cos(u[0]) * float(u[1]) + Vector3(0, sin(u[0]) * float(u[1]), 0))
			var f := nrm * on
			ag.quad(p[0] + f, p[1] + f, p[2] + f, p[3] + f, nrm, renk)
			ag.quad(p[0], p[1], p[1] + f, p[0] + f, m - (p[0] + p[1]) * 0.5, renk.darkened(0.25))
			ag.quad(p[3], p[2], p[2] + f, p[3] + f, (p[2] + p[3]) * 0.5 - m, renk)
		if h - r > 0.2:
			for s: float in [-1.0, 1.0]:
				var y := 0.0
				while y < h - r - 0.05:
					var hh := minf(0.34, h - r - y)
					var o := c + t * s * (r + kal * 0.5) + Vector3(0, y, 0)
					ag.kutu(o, t, nrm, kal + (0.1 if i % 2 == 0 else 0.0), hh - 0.02, on, tas.darkened(0.05 * (i % 3)))
					y += 0.34
					i += 1
	for side: float in [1.0, -1.0]:
		var zf := z1 if side > 0.0 else z0
		var nrm := Vector3(0, 0, side)
		for k in 6:
			var x := -10.0 + k * 4.0
			halka.call(Vector3(x, 6.4, zf), 0.75, 2.8, nrm, 0.3, 0.2)
			halka.call(Vector3(x, 11.6, zf), 0.75, 2.8, nrm, 0.3, 0.2)
			# revak kemeri: iki sütun arası; başlıktan (y 3,3) kalkar, üstü kat silmesine dek örülü
			var on := 0.62
			var R := 1.62
			var ym := 3.34
			var f := nrm * on
			for q in 12:
				var a0 := PI * q / 12.0
				var a1 := PI * (q + 1) / 12.0
				var p0 := Vector3(x + cos(a0) * R, ym + sin(a0) * R, zf)
				var p1 := Vector3(x + cos(a1) * R, ym + sin(a1) * R, zf)
				ag.quad(p0, p1, p1 + f, p0 + f, Vector3(x, ym, zf) - p0, tas.darkened(0.3))
				ag.quad(p0 + f, p1 + f, Vector3(p1.x, 5.22, zf) + f, Vector3(p0.x, 5.22, zf) + f, nrm, tas.darkened(0.08 + 0.03 * (q % 3)))
			for s: float in [-1.0, 1.0]:
				ag.quad(Vector3(x + s * R, ym, zf) + f, Vector3(x + s * 2.0, ym, zf) + f, Vector3(x + s * 2.0, 5.22, zf) + f, Vector3(x + s * R, 5.22, zf) + f, nrm, tas.darkened(0.1))
				ag.quad(Vector3(x + s * R, ym, zf), Vector3(x + s * 2.0, ym, zf), Vector3(x + s * 2.0, ym, zf) + f, Vector3(x + s * R, ym, zf) + f, Vector3.DOWN, tas.darkened(0.35))
			halka.call(Vector3(x, ym, zf) + f, R, R, nrm, 0.3, 0.05)
		ag.quad(Vector3(-12.0, 5.22, zf), Vector3(12.0, 5.22, zf), Vector3(12.0, 5.22, zf + side * 0.62), Vector3(-12.0, 5.22, zf + side * 0.62), Vector3.UP, tas)
		for s: float in [-1.0, 1.0]:
			ag.quad(Vector3(s * 12.0, 3.34, zf), Vector3(s * 12.0, 5.22, zf), Vector3(s * 12.0, 5.22, zf + side * 0.62), Vector3(s * 12.0, 3.34, zf + side * 0.62), Vector3(s, 0, 0), tas.darkened(0.12))
		for k in 7:      # sütun kaidesi, bilezik, genişleyen başlık
			var o := Vector3(-12.0 + k * 4.0, 0, zf + side * 0.35)
			blok.call(o + Vector3(0, 0.12, 0), Vector3(0.84, 0.24, 0.84), tas.darkened(0.1))
			blok.call(o + Vector3(0, 0.29, 0), Vector3(0.7, 0.12, 0.7), tas)
			blok.call(o + Vector3(0, 2.92, 0), Vector3(0.62, 0.1, 0.62), tas)
			for q in 4:
				var a := Vector3.BACK.rotated(Vector3.UP, PI * 0.5 * q)
				var t := Vector3.RIGHT.rotated(Vector3.UP, PI * 0.5 * q)
				ag.quad_auto(o + a * 0.28 - t * 0.28 + Vector3(0, 2.96, 0), o + a * 0.28 + t * 0.28 + Vector3(0, 2.96, 0), o + a * 0.45 + t * 0.45 + Vector3(0, 3.22, 0), o + a * 0.45 - t * 0.45 + Vector3(0, 3.22, 0), a, tas.darkened(0.06))
			blok.call(o + Vector3(0, 3.28, 0), Vector3(0.96, 0.13, 0.96), tas.lightened(0.05))
	for sx: float in [-1.0, 1.0]:
		for k in 2:
			for row in 2:
				halka.call(Vector3(sx * W * 0.5, 6.4 + row * 5.2, zc - 2.4 + k * 4.8), 0.7, 2.6, Vector3(sx, 0, 0), 0.28, 0.2)
			halka.call(Vector3(sx * (W * 0.5 + 2.4), 6.0 + k * 6.0, zc + 1.0 + 2.7), 0.5, 2.0, Vector3(0, 0, 1), 0.26, 0.2)
			halka.call(Vector3(sx * (W * 0.5 + 2.4) + sx * 2.7, 6.0 + k * 6.0, zc + 1.0), 0.5, 2.0, Vector3(sx, 0, 0), 0.26, 0.2)
	# Tuğla hatıllar: taş sıraların arasında üçer ince tuğla sırası (duvardan 2,5 cm taşar); pencere kemerlerinin üstünde tuğla-taş
	# baklava friz. Eskiden bütün yüz tek bir baklava dokusuyla kaplıydı: yakından düz duvar kâğıdı.
	var yuzler: Array = []      # [sol alt köşe, yatay yön, en, dış normal, yükseklik]
	var kut := func(cx: float, cz: float, w: float, d: float, h: float) -> void:
		yuzler.append([Vector3(cx - w * 0.5, 0, cz + d * 0.5), Vector3.RIGHT, w, Vector3.BACK, h])
		yuzler.append([Vector3(cx - w * 0.5, 0, cz - d * 0.5), Vector3.RIGHT, w, Vector3.FORWARD, h])
		yuzler.append([Vector3(cx + w * 0.5, 0, cz - d * 0.5), Vector3.BACK, d, Vector3.RIGHT, h])
		yuzler.append([Vector3(cx - w * 0.5, 0, cz - d * 0.5), Vector3.BACK, d, Vector3.LEFT, h])
	kut.call(0.0, zc, W, z1 - z0, H)
	kut.call(-(W * 0.5 + 2.4), zc + 1.0, 5.4, 5.4, 20.0)
	kut.call(W * 0.5 + 2.4, zc + 1.0, 5.4, 5.4, 20.0)
	for yz: Array in yuzler:
		var o: Vector3 = yz[0]
		var t: Vector3 = yz[1]
		var w: float = yz[2]
		var nrm: Vector3 = yz[3]
		var y := 0.95
		var sira := 0
		while y < float(yz[4]) - 0.6:
			for q in 3:
				var yy := y + q * 0.115
				var a := o + Vector3(0, yy, 0) + nrm * 0.025
				var u := Vector3(0, 0.075, 0)
				var renk := tugla.darkened(0.05 * ((q + sira) % 4))
				ag.quad(a, a + t * w, a + t * w + u, a + u, nrm, renk)
				ag.quad(a + u, a + t * w + u, a + t * w + u - nrm * 0.03, a + u - nrm * 0.03, Vector3.UP, renk.lightened(0.1))
			y += 1.3
			sira += 1
		for fy: float in ([9.98, 15.12] if w > 6.0 else [10.3, 16.6]):
			if fy > float(yz[4]) - 0.5:
				continue
			var adet := maxi(3, int((w - 1.1) / 0.62))
			var adim := (w - 1.1) / adet
			for q in adet:
				var m := o + t * (0.55 + (q + 0.5) * adim) + Vector3(0, fy, 0) + nrm * 0.03
				var tepe := m + nrm * 0.075
				var ks := [m - t * adim * 0.46, m + Vector3(0, 0.27, 0), m + t * adim * 0.46, m - Vector3(0, 0.27, 0)]
				for e in 4:
					var p0: Vector3 = ks[e]
					var p1: Vector3 = ks[(e + 1) % 4]
					ag.tri(p0, p1, tepe, nrm + ((p0 + p1) * 0.5 - m) * 1.6, (tugla if q % 2 == 0 else tas.lightened(0.08)).darkened(0.07 * e))
			for s: float in [-0.36, 0.3]:      # frizi çerçeveleyen iki silme
				ag.kutu(o + t * w * 0.5 + Vector3(0, fy + s, 0), t, nrm, w + 0.1, 0.075, 0.09, tas.darkened(0.06))
	ag.mesh_ekle(n, load("res://scripts/level/moloz.gd").kirik_mat(), "SarayKabartma")


static func palace(n: Node3D, lod: int, gece: bool) -> void:
	var z0 := -26.0
	var z1 := -16.0
	var W := 26.0
	var H := 16.0
	var zc := (z0 + z1) * 0.5
	# Gövde (üç kat) ve kat şeritleri (tuğla), saçak silmesi
	_sol(n, Vector3(W, H, z1 - z0), Vector3(0, H * 0.5, zc), STONE, "ashlar", lod)
	for y: float in [5.2, 10.4]:
		Props.box(n, Vector3(W + 0.12, 0.45, z1 - z0 + 0.12), Vector3(0, y, zc), BRICK)
	Props.box(n, Vector3(W + 0.6, 0.5, z1 - z0 + 0.6), Vector3(0, H - 0.1, zc), STONE.darkened(0.08))
	if lod <= 1:
		# taş-tuğla şeritler (her katta iki ince tuğla bandı)
		for y: float in [2.0, 7.6, 12.8]:
			Props.box(n, Vector3(W + 0.08, 0.22, z1 - z0 + 0.08), Vector3(0, y, zc), BRICK.lightened(0.06))
	# Kırma çatı (kiremit) + mahya
	Props.prism(n, Vector3(z1 - z0 + 1.0, 3.6, W + 1.0), Vector3(0, H + 0.15 + 1.8, zc), TILE, Vector3(0, 90, 0))
	Props.box(n, Vector3(W + 1.0, 0.25, 0.35), Vector3(0, H + 3.85, zc), TILE.darkened(0.25))
	for sx: float in [-1.0, 1.0]:
		# kalkan uçlarında küçük kırma (çatı yüzü kapalı)
		Props.prism(n, Vector3(z1 - z0 + 1.0, 3.6, 1.2), Vector3(sx * (W * 0.5 + 0.3), H + 0.15 + 1.8, zc), TILE.darkened(0.08), Vector3(0, 90, 0))
	if lod <= 1:
		# Kiremit sıraları (çatı yüzünde ince çizgiler)
		for k in 7:
			var t := (k + 0.5) / 7.0
			var yy := H + 0.15 + 3.6 * (1.0 - t)
			var dz := (z1 - z0 + 1.0) * 0.5 * t
			for sd: float in [-1.0, 1.0]:
				Props.box(n, Vector3(W + 0.9, 0.08, 0.12), Vector3(0, yy + 0.06, zc + sd * dz), TILE.darkened(0.18))
	# Cepheler: uzun yüzlerde (z1 sur yanı, z0 avlu yanı) zemin katta kemerli revak, üst iki katta kemerli pencereler
	for side: float in [1.0, -1.0]:
		var zf := z1 if side > 0.0 else z0
		var nrm := Vector3(0, 0, side)
		for k in 6:
			var x := -10.0 + k * 4.0
			var lit := gece and (k + int(side)) % 3 != 0
			if lod <= 1:
				_arch(n, Vector3(x, 1.0, zf), 2.4, 3.4, nrm, false, gece, lod)
			_arch(n, Vector3(x, 6.4, zf), 1.5, 2.8, nrm, lit, gece, lod)
			_arch(n, Vector3(x, 11.6, zf), 1.5, 2.8, nrm, gece and not lit, gece, lod)
		if lod == 0:
			# revak sütunları (kemerlerin arası)
			for k in 7:
				Props.cyl(n, 0.28, 3.0, Vector3(-12.0 + k * 4.0, 1.5, zf + side * 0.35), Color("e6dccb"), Vector3.ZERO, 8)
	# Kısa yüzler: katta iki pencere
	for sx: float in [-1.0, 1.0]:
		for k in 2:
			for row in 2:
				_arch(n, Vector3(sx * W * 0.5, 6.4 + row * 5.2, zc - 2.4 + k * 4.8), 1.4, 2.6, Vector3(sx, 0, 0), gece and (k + row) % 2 == 0, gece, lod)
	# Balkon (üst kat, avlu yanı; Tekfur Sarayı'nın doğu balkonu): döşeme, konsollar, korkuluk
	var bz := z0 - 0.9
	_sol(n, Vector3(9.0, 0.3, 1.8), Vector3(0, 10.35, bz), STONE.lightened(0.05), "flagstone", lod)
	for k in 4:
		Props.box(n, Vector3(0.35, 0.9, 1.6), Vector3(-3.6 + k * 2.4, 9.75, bz + 0.1), STONE.darkened(0.12))
	if lod <= 1:
		Props.box(n, Vector3(9.0, 0.12, 0.12), Vector3(0, 11.5, bz - 0.84), Color("6a4a30"))
		for k in 13:
			Props.box(n, Vector3(0.06, 1.0, 0.06), Vector3(-4.4 + k * 0.733, 11.0, bz - 0.84), Color("6a4a30"))
		for sx: float in [-4.45, 4.45]:
			Props.box(n, Vector3(0.12, 0.12, 1.7), Vector3(sx, 11.5, bz), Color("6a4a30"))
	# Yan kuleler: şeritli gövde, mazgallı teras, piramit külah
	for sx: float in [-1.0, 1.0]:
		var ox := sx * (W * 0.5 + 2.4)
		_sol(n, Vector3(5.4, 20.0, 5.4), Vector3(ox, 10.0, zc + 1.0), STONE.darkened(0.03), "ashlar", lod)
		for y: float in [4.0, 9.0, 14.0, 19.0]:
			Props.box(n, Vector3(5.52, 0.45, 5.52), Vector3(ox, y, zc + 1.0), BRICK)
		Props.box(n, Vector3(6.0, 0.4, 6.0), Vector3(ox, 20.2, zc + 1.0), STONE.darkened(0.1))
		Props.prism(n, Vector3(5.6, 3.2, 5.6), Vector3(ox, 20.4 + 1.6, zc + 1.0), TILE.darkened(0.1))
		for k in 2:
			_arch(n, Vector3(ox, 6.0 + k * 6.0, zc + 1.0 + 2.7), 1.0, 2.0, Vector3(0, 0, 1), false, gece, lod)
			_arch(n, Vector3(ox + sx * 2.7, 6.0 + k * 6.0, zc + 1.0), 1.0, 2.0, Vector3(sx, 0, 0), gece and k == 1, gece, lod)
		if lod == 0:
			for k in 4:
				for sd: float in [-1.0, 1.0]:
					Props.box(n, Vector3(0.7, 0.8, 0.5), Vector3(ox - 1.9 + k * 1.27, 20.8, zc + 1.0 + sd * 2.75), STONE.darkened(0.06))
	if lod == 0:
		_kabartma(n, W, H, z0, z1, zc)
		_zemin_kat(n, z0, z1, gece)
	# Altın haç (çatı ortası) ve imparatorluk sancağı
	if lod <= 1:
		Props.cyl(n, 0.12, 2.2, Vector3(0, H + 4.9, zc), Color("d8b040"), Vector3.ZERO, 6)
		Props.box(n, Vector3(1.2, 0.14, 0.14), Vector3(0, H + 5.4, zc), Color("d8b040"))
		for sx: float in [-1.0, 1.0]:
			Props.cyl(n, 0.07, 4.0, Vector3(sx * (W * 0.5 + 2.4), 23.6 + 2.0, zc + 1.0), Color("6a4a30"), Vector3.ZERO, 5)
			Props.box(n, Vector3(0.05, 1.3, 2.0), Vector3(sx * (W * 0.5 + 2.4), 26.6, zc + 2.0), Color("8a1c24"))
	# Avlu (şehir yanı): döşeli zemin, alçak duvar, kapı, kuyu, iki servi
	var a0 := -44.0
	Props.box(n, Vector3(W + 6.0, 0.1, z0 - a0), Vector3(0, 0.05, (z0 + a0) * 0.5), Color("bfb39a")).set_meta("no_walk", true)
	if lod == 0:
		var fl := n.get_child(n.get_child_count() - 1)
		Props.set_pattern(fl, Color("c8bba0"), "flagstone")
	var aw := 3.4
	for sx: float in [-1.0, 1.0]:
		# yan duvar kulenin arka yüzüne (z −22,7) dayanır; gövdenin hizasında bitince kuleyle arasında 3,3 m açıklık kalıyordu
		_sol(n, Vector3(0.8, 4.0, -22.6 - a0), Vector3(sx * (W * 0.5 + 3.0), 2.0, (-22.6 + a0) * 0.5), STONE.darkened(0.06), "ashlar", lod)
		var seg := (W + 6.0) * 0.5 - aw * 0.5
		_sol(n, Vector3(seg, 4.0, 0.8), Vector3(sx * (aw * 0.5 + seg * 0.5), 2.0, a0), STONE.darkened(0.06), "ashlar", lod)
		Props.box(n, Vector3(seg + 0.2, 0.3, 1.0), Vector3(sx * (aw * 0.5 + seg * 0.5), 4.15, a0), BRICK)
	# kapı kemeri (üstten geçiş: başlık 4,6 m'de)
	Props.box(n, Vector3(aw + 1.6, 1.0, 1.0), Vector3(0, 4.9, a0), STONE.darkened(0.1))
	for sx: float in [-1.0, 1.0]:
		_sol(n, Vector3(0.8, 4.4, 1.0), Vector3(sx * (aw * 0.5 + 0.4), 2.2, a0), STONE.darkened(0.1), "ashlar", lod)
	if lod == 0:
		IstHalicKit.kuyu_bilezigi(n, Vector3(-6.0, 0.05, -35.0), 1.0, 0.85, STONE.darkened(0.15))
	else:
		Props.cyl(n, 1.0, 0.9, Vector3(-6.0, 0.45, -35.0), STONE.darkened(0.15), Vector3.ZERO, 10)
	if lod <= 1:
		Props.box(n, Vector3(0.12, 1.6, 0.12), Vector3(-6.8, 1.2, -35.0), Color("5a3a20"))
		Props.box(n, Vector3(0.12, 1.6, 0.12), Vector3(-5.2, 1.2, -35.0), Color("5a3a20"))
		Props.box(n, Vector3(1.8, 0.12, 0.12), Vector3(-6.0, 2.0, -35.0), Color("5a3a20"))
		for p: Vector3 in [Vector3(9.0, 0, -31.0), Vector3(-10.0, 0, -40.5), Vector3(10.0, 0, -40.5)]:
			Props.cyl(n, 0.18, 1.6, p + Vector3(0, 0.8, 0), Color("5a3a20"), Vector3.ZERO, 5)
			Props.cyl(n, 0.9, 6.0, p + Vector3(0, 4.4, 0), Color("2f4a2a"), Vector3.ZERO, 7, 0.05)
	# (kapılar _zemin_kat'ta, kemerlerin içinde: eskiden ortadaki sütunun tam arkasında düz bir levhaydı)


# ---------------------------------------------------------------- uzak sur katmanı (kalite notu 11)

## Uzak sur ağının malzemesi: köşe rengi (kireçtaşı krem / tuğla) + dikey yüzlerde dünya yüksekliğine bağlı tuğla
## şeritleri (Theodosius surlarının taş-tuğla şeridi: ~1,9 m'de bir 0,45 m'lik beş sıra tuğla) ve ince taş sırası
## çizgileri; yatay yüzler (yürüme yolu, kule terası) düz taş. Işık oyunun toon diliyle (gece ay ışığında da taş rengi).
static var _sur_uzak_mat: ShaderMaterial

static func sur_uzak_mat(tur := 0) -> ShaderMaterial:
	# SUR-4: uzak katman yakınla AYNI sur taşı gölgelendiricisi (sur_doku.gd: blok sıraları + ince tuğla hatılı;
	# eski düz şerit gölgelendiricisi uzaktan "çizgili kutu"/kereste okunuyordu). Köşe rengi pişmiş ağda.
	return SURDOKU.mat(tur, Color.WHITE, false)


## Pişmiş uzak sur ağına mazgal dişleri: yerel eksene hizalı, yukarı bakan geniş üst yüzlerin (sur yürüme yolu,
## kule terası; y > ymin) dış kenarları boyunca 2,1 m'de bir diş (1,0 × 1,1 × 0,7). st'ye xf ile eklenir.
static func mazgal(st: SurfaceTool, m: Mesh, xf: Transform3D, ymin: float) -> int:
	if m == null:
		return 0
	var seen := {}
	var n := 0
	var col := Color("cbbd9e")
	for si in m.get_surface_count():
		var arr := m.surface_get_arrays(si)
		# yük altında yarım yüklenmiş kaynakta yüzey dizisi boş gelebilir (QA: tam136, tam139)
		if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ia = arr[Mesh.ARRAY_INDEX]
		var idx: PackedInt32Array = ia if ia is PackedInt32Array else PackedInt32Array()
		var cnt := idx.size() if idx.size() > 0 else vs.size()
		for t in range(0, cnt - 2, 3):
			var a: Vector3 = vs[idx[t] if idx.size() > 0 else t]
			var b: Vector3 = vs[idx[t + 1] if idx.size() > 0 else t + 1]
			var c: Vector3 = vs[idx[t + 2] if idx.size() > 0 else t + 2]
			if absf(a.y - b.y) > 0.05 or absf(a.y - c.y) > 0.05 or a.y < ymin:
				continue
			var lo := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.z, minf(b.z, c.z)))
			var hi := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.z, maxf(b.z, c.z)))
			var sz := hi - lo
			var area := absf((b - a).cross(c - a).y) * 0.5
			# eksene hizalı dikdörtgenin yarısı (üçgen alanı ≈ kutunun yarısı)
			if sz.x < 1.6 or sz.y < 1.6 or absf(area - sz.x * sz.y * 0.5) > sz.x * sz.y * 0.05:
				continue
			var key := "%d|%d|%d|%d|%d" % [roundi(lo.x * 4), roundi(lo.y * 4), roundi(hi.x * 4), roundi(hi.y * 4), roundi(a.y * 4)]
			if seen.has(key):
				continue
			seen[key] = true
			var y := a.y
			var kare := minf(sz.x, sz.y) > 3.5 and maxf(sz.x, sz.y) < minf(sz.x, sz.y) * 1.8
			# uzun kenarlar (kule terasında dört kenar)
			var edges: Array = []
			if sz.x >= sz.y or kare:
				edges.append([Vector2(lo.x, lo.y + 0.35), Vector2(hi.x, lo.y + 0.35)])
				edges.append([Vector2(lo.x, hi.y - 0.35), Vector2(hi.x, hi.y - 0.35)])
			if sz.y > sz.x or kare:
				edges.append([Vector2(lo.x + 0.35, lo.y), Vector2(lo.x + 0.35, hi.y)])
				edges.append([Vector2(hi.x - 0.35, lo.y), Vector2(hi.x - 0.35, hi.y)])
			for e: Array in edges:
				var p0: Vector2 = e[0]
				var p1: Vector2 = e[1]
				var L := p0.distance_to(p1)
				var k := maxi(int(L / 2.1), 1)
				var bas := Basis(Vector3.UP, 0.0 if absf(p1.y - p0.y) < 0.01 else PI * 0.5)
				for i in k:
					var q := p0.lerp(p1, (i + 0.5) / k)
					IstSehir._box_st(st, xf * Vector3(q.x, y, q.y), xf.basis * bas, Vector3(1.0, 1.1, 0.7), col)
					n += 1
	return n


# ---------------------------------------------------------------- manastır avlusu (Khora, Pammakaristos)

## Kilisenin çevresinde manastır külliyesi: avlu duvarı (kapılı, kiremit başlıklı), avluyu çeviren keşiş hücreleri
## sırası (revaklı, kiremit çatılı), trapeza (yemekhane), çan yerine simandron çerçevesi, şadırvan/kuyu, servi ve
## meyve ağaçları, döşeli yollar. hx, hz: avlunun yarı eni/boyu (yerel; kilise ortada). Kapı +z (batı cephesi) yanında.
static func manastir(n: Node3D, lod: int, hx: float, hz: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var wall := STONE.darkened(0.08)
	var t := 0.8
	var wh := 3.6
	var gate := 3.6
	# avlu zemini: çakıl-toprak + döşeli yollar
	# (ÇEVRE-4: kalın levha; arazi avlu içinde levhanın üstüne çıkıp avluyu yeşile boğuyordu)
	var zem := Props.box(n, Vector3(hx * 2.0, 0.9, hz * 2.0), Vector3(0, 0.17 - 0.45, 0), Color("b9ab8c"))
	zem.set_meta("no_walk", true)
	if lod == 0:
		Props.set_pattern(zem, Color("bfb194"), "cobble")
	Props.box(n, Vector3(3.0, 0.1, hz - 6.0), Vector3(0, 0.2, hz * 0.5 + 3.0), Color("cfc2a8")).set_meta("no_walk", true)
	# temel: yamaçta avlu duvarının dibi arazinin en alçak yerine iner (köşede duvarın altı boş kalıyordu)
	var yer := IstHalicKit.arazi(n)
	var dip := 0.6
	if yer.is_valid():
		for i in 13:
			var u := i / 6.0 - 1.0
			for q: Vector2 in [Vector2(-hx, hz * u), Vector2(hx, hz * u), Vector2(hx * u, -hz), Vector2(hx * u, hz)]:
				dip = maxf(dip, 0.4 - float(yer.call(q.x * 1.02, q.y * 1.02)))
	dip = minf(dip, 9.0)
	# duvarlar (kapı +z ortada)
	for sx: float in [-1.0, 1.0]:
		_sol(n, Vector3(t, wh + dip, hz * 2.0), Vector3(sx * hx, (wh - dip) * 0.5, 0), wall, "ashlar", lod)
		Props.box(n, Vector3(t + 0.3, 0.3, hz * 2.0 + 0.3), Vector3(sx * hx, wh + 0.15, 0), TILE)
		var seg := hx - gate * 0.5
		_sol(n, Vector3(seg, wh + dip, t), Vector3(sx * (gate * 0.5 + seg * 0.5), (wh - dip) * 0.5, hz), wall, "ashlar", lod)
		Props.box(n, Vector3(seg + 0.3, 0.3, t + 0.3), Vector3(sx * (gate * 0.5 + seg * 0.5), wh + 0.15, hz), TILE)
	# arka duvar bütün: yemekhane ona yaslı (eskiden ortada, yemekhanenin sırtına açılan bir kapı boşluğu vardı)
	_sol(n, Vector3(hx * 2.0, wh + dip, t), Vector3(0, (wh - dip) * 0.5, -hz), wall, "ashlar", lod)
	Props.box(n, Vector3(hx * 2.0 + 0.3, 0.3, t + 0.3), Vector3(0, wh + 0.15, -hz), TILE)
	_kat(n, lod, Vector3(hx * 2.0, 0.9, hz * 2.0), Vector3(0, 0.17 - 0.45, 0))          # avlu döşemesi (üstü 0,17)
	# ana kapı: kemerli kapı yapısı, üstte küçük kiremit çatı
	for sx: float in [-1.0, 1.0]:
		_sol(n, Vector3(1.0, 5.0 + dip, 1.6), Vector3(sx * (gate * 0.5 + 0.5), 2.5 - dip * 0.5, hz), wall.darkened(0.05), "ashlar", lod)
	Props.box(n, Vector3(gate + 2.0, 1.0, 1.6), Vector3(0, 5.0, hz), wall.darkened(0.05))
	Props.prism(n, Vector3(gate + 2.6, 1.3, 2.2), Vector3(0, 6.15, hz), TILE)
	if lod <= 1:
		_gecit_kemeri(n, lod, Vector3(0, 2.7, hz), gate * 0.5, 1.85, 1.6, wall.darkened(0.05))      # (geçidi dolduran koyu disk yerine)
		Props.box(n, Vector3(0.1, 1.2, 0.1), Vector3(0, 7.3, hz), Color("d8b040"))
		Props.box(n, Vector3(0.7, 0.1, 0.1), Vector3(0, 7.55, hz), Color("d8b040"))
	# keşiş hücreleri: iki yan duvar boyunca revaklı sıra (iç yüz), kiremit eğik çatı
	var cw := 4.2
	for sx: float in [-1.0, 1.0]:
		var x := sx * (hx - t * 0.5 - cw * 0.5)
		var L := hz * 2.0 - 10.0
		_sol(n, Vector3(cw, 4.4, L), Vector3(x, 2.2, -1.0), STONE.lightened(0.04), "plaster", lod)
		Props.prism(n, Vector3(cw + 1.2, 1.6, L + 0.6), Vector3(x, 4.4 + 0.8, -1.0), TILE.darkened(0.05))
		if lod <= 1:
			var nk := int(L / 3.6)
			for k in nk:
				var z := -1.0 - L * 0.5 + (k + 0.5) * L / nk
				Props.box(n, Vector3(0.06, 1.9, 0.9), Vector3(x - sx * (cw * 0.5 + 0.03), 0.95, z), Color("3a2a1c"))
				Props.box(n, Vector3(0.06, 0.7, 0.6), Vector3(x - sx * (cw * 0.5 + 0.03), 3.0, z + 0.9), Color("221c18"))
	# trapeza (yemekhane): arka duvara yaslı uzun yapı, apsisli
	var tz := -hz + t * 0.5 + 3.0
	_sol(n, Vector3(hx * 1.1, 6.0, 6.0), Vector3(0, 3.0, tz), STONE, "ashlar", lod)
	Props.prism(n, Vector3(6.6, 2.2, hx * 1.1 + 0.6), Vector3(0, 6.0 + 1.1, tz), TILE, Vector3(0, 90, 0))
	Props.box(n, Vector3(hx * 1.1 + 0.1, 0.35, 6.1), Vector3(0, 3.2, tz), BRICK)
	if lod <= 1:
		for k in 5:
			_arch(n, Vector3(-hx * 0.44 + k * hx * 0.22, 2.4, tz + 3.0), 1.0, 2.0, Vector3(0, 0, 1), false, false, lod)
	# simandron çerçevesi (çan yerine tahta), kuyu/şadırvan
	var sx2 := hx * 0.55
	var sz2 := hz * 0.55
	for dx: float in [-0.9, 0.9]:
		Props.box(n, Vector3(0.22, 3.2, 0.22), Vector3(sx2 + dx, 1.6, sz2), Color("5a3a20"))
	Props.box(n, Vector3(2.2, 0.22, 0.22), Vector3(sx2, 3.2, sz2), Color("5a3a20"))
	Props.box(n, Vector3(1.5, 0.3, 0.12), Vector3(sx2, 2.5, sz2), Color("8a6a40"))
	for dx: float in [-0.9, 0.9]:
		_kat(n, lod, Vector3(0.24, 3.2, 0.24), Vector3(sx2 + dx, 1.6, sz2))
		Props.box(n, Vector3(0.05, 0.62, 0.05), Vector3(sx2 + dx * 0.72, 2.88, sz2), Color("8a7a5a"))      # tahtayı taşıyan ipler
	IstHalicKit.kuyu_bilezigi(n, Vector3(-sx2, 0, sz2), 1.1, 0.8, STONE.darkened(0.12))
	Props.cyl(n, 1.3, 0.25, Vector3(-sx2, 3.0, sz2), TILE, Vector3.ZERO, 8, 0.2)
	for dx: float in [-1.0, 1.0]:
		Props.box(n, Vector3(0.14, 2.6, 0.14), Vector3(-sx2 + dx, 1.7, sz2), Color("5a3a20"))
	# ağaçlar: serviler duvar boyu, meyve ağaçları (badem, dut) bahçede
	for k in 8:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * hx * 0.7, 0, sin(a) * hz * 0.7)
		if absf(p.x) < 13.0 and absf(p.z) < 13.0:
			continue
		if absf(p.x) > hx - t - cw - 1.2:
			continue
		var cyp := k % 2 == 0
		# BİTKİ: ortak kit (servi; badem ya da dut); eski: silindir + koni/top
		if cyp:
			BitkiKit.ornek(n, "servi", p, 7.9, mini(lod, 2), a)
		else:
			BitkiKit.ornek(n, "badem" if k % 3 == 0 else "dut", p, 4.6, mini(lod, 2), a)


# ---------------------------------------------------------------- Ayasofya meydanı (oyun alanı; Augustaion'un batısı)

## Oyun alanının zemini boş çayır kalmasın: sıcak gri-krem kireçtaşı döşeme (düzensiz derzli desen), kenar taşı, köşelerde
## çınarlar, bir kenarda mumcu/ikona tezgâhları, bir köşede çeşme, taş sekiler. Orta alan (bölümlerin oynanışı) boş.
## Yerel: merkez (0,0), sx × sz dünya ekseninde.
static func meydan(n: Node3D, lod: int, sx: float, sz: float) -> void:
	var tas := P_DOSEME
	# kalın levha (ÇEVRE-4): ince levhanın üstüne arazi çıkıp meydanı çimene boğuyordu
	var f := Props.box(n, Vector3(sx, 0.9, sz), Vector3(0, 0.17 - 0.45, 0), tas if lod == 0 else tas.darkened(0.3))
	f.set_meta("no_walk", true)
	if lod == 0:
		Props.set_pattern(f, tas, "flagstone")
	if lod >= 2:
		return
	var g := 0.17          # döşemenin üstü: eşyalar ona basar (arazinin değil)
	_kat(n, lod, Vector3(sx, 0.9, sz), Vector3(0, g - 0.45, 0))
	for s: float in [-1.0, 1.0]:
		Props.box(n, Vector3(sx + 0.4, 0.22, 0.4), Vector3(0, 0.11, s * (sz * 0.5 + 0.2)), tas.darkened(0.15))
		Props.box(n, Vector3(0.4, 0.22, sz), Vector3(s * (sx * 0.5 + 0.2), 0.11, 0), tas.darkened(0.15))
	# köşe çınarları (gövde + iri taç)
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var p := Vector3(c.x * (sx * 0.5 - 3.0), g, c.y * (sz * 0.5 - 3.0))
		Props.cyl(n, 1.3, 0.5, p + Vector3(0, 0.25, 0), tas.darkened(0.2), Vector3.ZERO, 10)
		for q in 2:
			_kat(n, lod, Vector3(2.2, 0.5, 2.2), p + Vector3(0, 0.25, 0), q * 45.0)
		_kat(n, lod, Vector3(0.7, 3.0, 0.7), p + Vector3(0, 1.9, 0))
		# BİTKİ: ortak kit çınarı (eski: silindir + iri top); kaidesi ve gövdesi katı, tacı değil
		BitkiKit.ornek(n, "cinar", p + Vector3(0, 0.45, 0), 10.0, lod, c.x * 1.3 + c.y * 0.7)
	# çeşme (kuzeybatı köşesine yakın): kemerli taş gövde, kurna
	var cp := Vector3(-sx * 0.5 + 9.0, g, -sz * 0.5 + 2.2)
	_kat(n, lod, Vector3(4.0, 3.2, 1.6), cp + Vector3(0, 1.6, 0))
	_kat(n, lod, Vector3(2.4, 0.6, 1.0), cp + Vector3(0, 0.3, 1.2))
	Props.box(n, Vector3(4.0, 3.2, 1.6), cp + Vector3(0, 1.6, 0), Color("ddd2bc"))
	Props.prism(n, Vector3(4.4, 1.0, 2.0), cp + Vector3(0, 3.7, 0), TILE)
	_arch(n, cp + Vector3(0, 0.6, 0.8), 1.6, 2.1, Vector3(0, 0, 1), false, false, lod)      # nişi (eskiden tam bir tekerlekti)
	Props.cyl(n, 0.05, 0.3, cp + Vector3(0, 1.15, 0.95), Color("6a5a3a"), Vector3(90, 0, 0), 8)      # tunç lüle
	Props.box(n, Vector3(2.4, 0.6, 1.0), cp + Vector3(0, 0.3, 1.2), Color("bdb19a"))
	# mumcu ve ikona tezgâhları (güney kenarı): tezgâh, tente, mal
	for k in 4:
		var tp := Vector3(-sx * 0.5 + 8.0 + k * 9.0, g, sz * 0.5 - 2.0)
		_kat(n, lod, Vector3(3.0, 0.9, 1.2), tp + Vector3(0, 0.45, 0))
		Props.box(n, Vector3(3.0, 0.9, 1.2), tp + Vector3(0, 0.45, 0), Color("8a6244"))
		Props.box(n, Vector3(3.4, 0.08, 2.2), tp + Vector3(0, 2.5, -0.3), [Color("b84a3a"), Color("e8d8a8"), Color("3a6a8a"), Color("c89a3a")][k], Vector3(-12, 0, 0))
		for sx2: float in [-1.6, 1.6]:
			Props.box(n, Vector3(0.1, 2.64, 0.1), tp + Vector3(sx2, 1.32, 0.5), Color("5a4030"))
			Props.box(n, Vector3(0.1, 2.3, 0.1), tp + Vector3(sx2, 1.15, -1.3), Color("5a4030"))
		for j in 5:
			if k % 2 == 0:
				Props.cyl(n, 0.05, 0.35, tp + Vector3(-1.2 + j * 0.6, 1.08, 0.0), Color("f2e6c0"), Vector3.ZERO, 5)
			else:
				Props.box(n, Vector3(0.4, 0.5, 0.05), tp + Vector3(-1.2 + j * 0.6, 1.15, 0.2), Color("c8a040"), Vector3(-15, 0, 0))
	# taş sekiler (kuzey kenarı)
	for k in 3:
		Props.box(n, Vector3(3.0, 0.45, 0.6), Vector3(-6.0 + k * 9.0, g + 0.225, -sz * 0.5 + 1.2), Color("d4c9b2"))
		_kat(n, lod, Vector3(3.0, 0.45, 0.6), Vector3(-6.0 + k * 9.0, g + 0.225, -sz * 0.5 + 1.2))


# ---------------------------------------------------------------- Ayasofya'nın dört yanı (ÇEVRE-4; kalite notu 13, 20)

## Ayasofya'nın yerel çerçevesinde (holder yaw'ı Ayasofya'nınki): +z batı (narteks, atrium), −z doğu (apsis), +x güney
## (Augustaion, patrikhane, Khalke), −x kuzey (Aya İrini). Gövde |x| < 28, −37 < z < 36.
##   döşeme   : her yanda sıcak gri-krem taş döşeme (P_DOSEME), komşu eserlerin ve oyun alanının çekirdeği hariç
##   atrium   : batı avlusu; üç yanı revaklı (mermer sütun + kiremit sundurma), ortada phiale (şadırvan) ve baldaken,
##              batıda propylon kapısı; avlu içi döşeli
##   vaftizhane (güneybatı köşesi, sekizgen, kurşun kubbe), skeuophylakion (kuzeydoğu, yuvarlak, konik kurşun çatı)
##   patrikhane (güney yanı, iki katlı, revaklı), Khalke'ye uzanan revak (güneydoğu), kuzeyde Aya İrini'ye bağlanan
##   avlu duvarı (kapılı, kiremit başlıklı), çınar ve serviler, mumcu/ikona tezgâhları, taş sekiler, kuşatma yığınları
## yh: Callable(x, z) → yerel zemin yüksekliği; bos: [[Vector2 merkez, yarıçap]] döşenmeyecek çekirdekler.
static func aya_cevre(n: Node3D, lod: int, yh: Callable, bos: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	# --- döşeme ---
	var T := 6.0 if lod == 0 else (12.0 if lod == 1 else 24.0)
	var R := 66.0
	var i0 := int(-R / T)
	# (x, z)'de basılan yer: döşeli hücrede levhanın üstü, döşenmeyen yerde arazi
	var taban := func(x: float, z: float) -> float:
		var h := Vector2(roundf(x / 6.0), roundf(z / 6.0)) * 6.0
		if h.length() > R:
			return float(yh.call(x, z)) + 0.02
		for b: Array in bos:
			if h.distance_to(b[0]) < float(b[1]):
				return float(yh.call(x, z)) + 0.02
		var y := float(yh.call(h.x, h.y))
		for o: Vector2 in [Vector2(-3, -3), Vector2(3, -3), Vector2(-3, 3), Vector2(3, 3)]:
			y = maxf(y, float(yh.call(h.x + o.x, h.y + o.y)))
		return y + 0.17
	for i in range(i0, -i0 + 1):
		for j in range(i0, -i0 + 1):
			var c := Vector2(i * T, j * T)
			if c.length() > R:
				continue
			if absf(c.x) < 22.0 - T * 0.5 and c.y > -31.0 + T * 0.5 and c.y < 30.0 - T * 0.5:
				continue          # gövdenin altı
			var dis := false
			for b: Array in bos:
				if c.distance_to(b[0]) < float(b[1]):
					dis = true
					break
			if dis:
				continue
			# eğimde levha araziye gömülmesin: dört köşe ve ortanın en yükseği
			var y := float(yh.call(c.x, c.y))
			for o: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				y = maxf(y, float(yh.call(c.x + o.x * T * 0.5, c.y + o.y * T * 0.5)))
			# uzak katman düz renk: dokunun ortalaması kadar koyu (düz yatay yüz toon ışıkta bembeyaz görünüyordu)
			var dc := P_DOSEME if lod == 0 else P_DOSEME.darkened(0.3)
			var f := Props.box(n, Vector3(T + 0.02, 1.2, T + 0.02), Vector3(c.x, y + 0.17 - 0.6, c.y), dc.darkened(rng.randf() * 0.05))
			f.set_meta("no_walk", true)
			if lod == 0:
				Props.set_pattern(f, P_DOSEME, "flagstone")
				_kat(n, lod, Vector3(T, 1.2, T), Vector3(c.x, y + 0.17 - 0.6, c.y))
	if lod >= 2:
		# uzak: atrium ve ek yapılar kütle olarak
		Props.box(n, Vector3(46.0, 6.0, 4.0), Vector3(0, 3.0, 63.0), P_TAS)
		for sx: float in [-1.0, 1.0]:
			Props.box(n, Vector3(4.0, 6.0, 28.0), Vector3(sx * 21.0, 3.0, 50.0), P_TAS)
		Props.box(n, Vector3(11.0, 10.0, 38.0), Vector3(36.0, 5.0, -5.0), P_TAS)
		Props.cyl(n, 7.0, 9.0, Vector3(-36.0, 4.5, -30.0), P_TUGLA, Vector3.ZERO, 10)
		Props.cyl(n, 6.0, 8.0, Vector3(36.0, 4.0, 30.0), P_TUGLA, Vector3.ZERO, 8)
		return
	var y0 := float(yh.call(0.0, 50.0)) + 0.13
	# --- atrium (batı avlusu) ---
	var ax := 22.0           # yarı en
	var az0 := 37.0          # narteks önü
	var az1 := 63.0          # batı ucu
	_revak(n, lod, Vector3(-ax, y0, az0 + 1.0), Vector3(-ax, y0, az1), -1.0, rng)    # kuzey kanadı (iç yüz +x)
	_revak(n, lod, Vector3(ax, y0, az0 + 1.0), Vector3(ax, y0, az1), 1.0, rng)       # güney kanadı
	_revak(n, lod, Vector3(-ax, y0, az1), Vector3(-3.5, y0, az1), -1.0, rng)         # batı kanadı (iki yarı, ortada propylon)
	_revak(n, lod, Vector3(3.5, y0, az1), Vector3(ax, y0, az1), -1.0, rng)
	# propylon: iki ayak + kemer + kiremit alınlık
	for sx: float in [-1.0, 1.0]:
		_sol(n, Vector3(2.0, 7.5, 3.0), Vector3(sx * 3.5, y0 + 3.75, az1 + 0.4), P_TAS, "ashlar", lod)
	Props.box(n, Vector3(9.0, 1.6, 3.2), Vector3(0, y0 + 8.3, az1 + 0.4), P_TAS_K)
	Props.prism(n, Vector3(9.6, 2.2, 3.6), Vector3(0, y0 + 10.2, az1 + 0.4), P_KIREMIT)
	if lod == 0:
		_gecit_kemeri(n, lod, Vector3(0, y0 + 4.9, az1 + 0.4), 2.5, 2.62, 3.0, P_TAS)      # (geçidin üst yarısını dolduran diskler yerine)
	# phiale: sekizgen havuz + baldaken (dört sütun, kurşun kubbecik)
	var pc := Vector3(0, y0, (az0 + az1) * 0.5 + 1.0)
	var havuz := Props.cyl(n, 3.2, 0.8, pc + Vector3(0, 0.4, 0), P_MERMER.darkened(0.06), Vector3.ZERO, 8)
	if lod == 0:
		Props.make_solid(havuz, 0.97)
	Props.cyl(n, 2.7, 0.1, pc + Vector3(0, 0.78, 0), Color("4f6670"), Vector3.ZERO, 8)
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		Props.cyl(n, 0.22, 4.2, pc + Vector3(cos(a) * 2.6, 2.1, sin(a) * 2.6), P_MERMER, Vector3.ZERO, 8)
		_kat(n, lod, Vector3(0.38, 4.2, 0.38), pc + Vector3(cos(a) * 2.6, 2.1, sin(a) * 2.6))
	Props.cyl(n, 3.0, 0.45, pc + Vector3(0, 4.42, 0), P_MERMER.darkened(0.04), Vector3.ZERO, 8)
	IstHalicKit.kubbe(n, pc + Vector3(0, 4.64, 0), 2.6, 1.8, P_KURSUN, 16)
	Props.cyl(n, 0.6, 1.4, pc + Vector3(0, 1.5, 0), P_MERMER, Vector3.ZERO, 8)
	# avlu içi: servi ve çınar, sekiler
	for p: Vector2 in [Vector2(-13, 44), Vector2(13, 44), Vector2(-13, 57), Vector2(13, 57)]:
		_servi(n, Vector3(p.x, y0, p.y), 7.5)
	# --- vaftizhane (güneybatı köşesi) ---
	var vb := Vector3(35.0, float(yh.call(35.0, 30.0)) + 0.13, 30.0)
	_sekizgen(n, lod, vb, 6.2, 8.0, 3.8, P_TUGLA, "brick")
	# --- skeuophylakion (kuzeydoğu, yuvarlak) ---
	var sk := Vector3(-37.0, float(yh.call(-37.0, -30.0)) + 0.13, -30.0)
	var skb := Props.cyl(n, 7.0, 10.0, sk + Vector3(0, 5.0, 0), P_TUGLA, Vector3.ZERO, 14)
	Props.make_solid(skb, 0.95)
	if lod == 0:
		Props.set_pattern(skb, P_TUGLA, "brick")
		for k in 8:
			var a2 := TAU * k / 8.0
			var w2 := Vector3(cos(a2) * 7.02, 6.6, sin(a2) * 7.02)
			Props.box(n, Vector3(0.9, 1.8, 0.9), sk + w2, DARK, Vector3(0, -rad_to_deg(a2), 0))
		for yy: float in [3.2, 9.8]:
			Props.cyl(n, 7.12, 0.35, sk + Vector3(0, yy, 0), P_TAS, Vector3.ZERO, 14)
	Props.cyl(n, 7.6, 4.0, sk + Vector3(0, 12.0, 0), P_KURSUN, Vector3.ZERO, 14, 0.4)
	# --- patrikhane (güney yanı): iki katlı, zemin katı revaklı, kiremit çatı ---
	var px := 37.5
	var pz0 := -24.0
	var pz1 := 12.0
	var py := float(yh.call(px, (pz0 + pz1) * 0.5)) + 0.13
	_sol(n, Vector3(9.0, 9.0, pz1 - pz0), Vector3(px + 1.5, py + 4.5, (pz0 + pz1) * 0.5), P_TAS, "plaster", lod)
	Props.box(n, Vector3(9.2, 0.35, pz1 - pz0 + 0.2), Vector3(px + 1.5, py + 4.6, (pz0 + pz1) * 0.5), P_TUGLA)
	Props.prism(n, Vector3(10.2, 2.6, pz1 - pz0 + 1.0), Vector3(px + 1.5, py + 10.3, (pz0 + pz1) * 0.5), P_KIREMIT)      # mahya uzun kenar boyunca
	for k in 9:
		var z := pz0 + 2.0 + k * (pz1 - pz0 - 4.0) / 8.0
		_arch(n, Vector3(px - 3.0, py + 0.6, z), 2.2, 3.4, Vector3(-1, 0, 0), false, false, lod)
		_arch(n, Vector3(px - 3.0, py + 5.6, z), 1.2, 2.2, Vector3(-1, 0, 0), false, false, lod)
		_arch(n, Vector3(px + 6.0, py + 5.6, z), 1.2, 2.2, Vector3(1, 0, 0), false, false, lod)
	# --- Khalke'ye uzanan revak (güneydoğu) ---
	_revak(n, lod, Vector3(29.0, float(yh.call(29.0, -30.0)) + 0.13, -30.0), Vector3(45.0, float(yh.call(45.0, -34.0)) + 0.13, -34.0), 1.0, rng)
	# --- kuzey avlu duvarı (Aya İrini'ye bağlanır), kapılı ---
	var duvar := [[Vector2(-28.0, 30.0), Vector2(-54.0, 30.0)], [Vector2(-54.0, 30.0), Vector2(-54.0, 4.0)], [Vector2(-54.0, -6.0), Vector2(-54.0, -20.0)],
		[Vector2(-28.0, -38.0), Vector2(-46.0, -46.0)]]
	for dv: Array in duvar:
		_avlu_duvar(n, lod, dv[0], dv[1], yh)
	# kapı ayakları (−54, −1)
	for sz: float in [4.0, -6.0]:
		var gy := float(yh.call(-54.0, sz)) + 0.13
		_sol(n, Vector3(1.4, 4.4, 1.4), Vector3(-54.0, gy + 2.2, sz), P_TAS_K, "ashlar", lod)
	# --- ağaçlar, tezgâhlar, sekiler, kuşatma yığınları (döşemenin boş kalmaması) ---
	var agac := [Vector2(-40, 40), Vector2(-46, 18), Vector2(-40, -12), Vector2(-20, -52), Vector2(8, -50), Vector2(48, 22),
		Vector2(26, 50), Vector2(-30, 55), Vector2(52, -14), Vector2(-56, -38)]
	for k in agac.size():
		var p2: Vector2 = agac[k]
		var gy2 := float(taban.call(p2.x, p2.y)) - 0.04
		_kat(n, lod, Vector3(0.5, 3.0, 0.5) if k % 3 == 0 else Vector3(0.75, 3.0, 0.75), Vector3(p2.x, gy2 + 1.5, p2.y))
		if k % 3 == 0:
			_servi(n, Vector3(p2.x, gy2, p2.y), 8.0)
		else:
			_cinar(n, Vector3(p2.x, gy2, p2.y), lod)
	if lod == 0:
		var tz := [Vector2(-30, 42), Vector2(-34, 47), Vector2(-26, 70), Vector2(30, 70), Vector2(44, 40), Vector2(20, -48)]
		for k in tz.size():
			var q: Vector2 = tz[k]
			_tezgah(n, Vector3(q.x, float(taban.call(q.x, q.y)), q.y), k)
			_kat(n, lod, Vector3(3.0, 0.9, 1.2), Vector3(q.x, float(taban.call(q.x, q.y)) + 0.45, q.y))
		for q2: Vector2 in [Vector2(-34, 20), Vector2(-34, -2), Vector2(30, -40), Vector2(0, -46)]:
			var sy := Vector3(q2.x, float(taban.call(q2.x, q2.y)) + 0.225, q2.y)
			Props.box(n, Vector3(3.0, 0.45, 0.6), sy, P_TAS.lightened(0.05))
			_kat(n, lod, Vector3(3.0, 0.45, 0.6), sy)
		# kuşatma: sura taşınacak taş ve kereste yığınları, fıçılar (güneydoğu köşesi)
		for k in 3:
			var sp := Vector3(14.0 + k * 3.2, float(taban.call(14.0 + k * 3.2, -48.0)), -48.0)
			_kat(n, lod, Vector3(1.4, 1.35, 1.0), sp + Vector3(0, 0.67, 0))
			for j in 3:
				Props.box(n, Vector3(1.2 - j * 0.25, 0.45, 0.8), sp + Vector3(rng.randf_range(-0.3, 0.3), 0.22 + j * 0.45, rng.randf_range(-0.2, 0.2)), Color("857a66").darkened(j * 0.05), Vector3(0, rng.randf_range(-25, 25), 0))
		for k in 4:
			var fv := Props.cyl(n, 0.4, 1.0, Vector3(-8.0 + k * 0.9, float(taban.call(-8.0 + k * 0.9, -46.0)) + 0.5, -46.0), P_AHSAP, Vector3.ZERO, 8)
			Props.make_solid(fv, 0.95)


## Revak: a→b boyunca mermer sütun dizisi (3,2 m'de bir), arşitrav, arka duvar ve kiremit sundurma. ic: revakın içe
## (avluya) bakan yönü, a→b'nin solu (+1) ya da sağı (−1).
static func _revak(n: Node3D, lod: int, a: Vector3, b: Vector3, ic: float, rng: RandomNumberGenerator) -> void:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var L := d.length()
	if L < 2.0:
		return
	d /= L
	var yan := Vector3(-d.z, 0, d.x) * ic          # avluya doğru
	var yaw := atan2(d.x, d.z)
	var yd := rad_to_deg(yaw)
	var dz := 4.2                                   # revak derinliği
	var hh := 4.6
	var m := (a + b) * 0.5
	# arka duvar (dış yüz): taş, tepede tuğla şerit
	_sol_rot(n, Vector3(0.8, hh + 1.45, L), m + Vector3(0, (hh + 1.45) * 0.5, 0) - yan * 0.4, yd, lod)      # sundurmanın altına değer (30–47 cm ışık sızıyordu)
	Props.box(n, Vector3(0.82, 0.4, L + 0.1), m + Vector3(0, hh + 0.9, 0) - yan * 0.4, P_TUGLA, Vector3(0, yd, 0))
	# sütunlar + arşitrav
	var k := maxi(2, int(L / 3.2))
	for i in k + 1:
		var p := a + d * (L * i / k) + yan * dz
		if lod == 0 or i % 2 == 0:
			Props.cyl(n, 0.28, hh - 0.4, p + Vector3(0, (hh - 0.4) * 0.5 + 0.2, 0), P_MERMER.darkened(0.1 + rng.randf() * 0.06), Vector3.ZERO, 8)
			if lod == 0:
				_kat(n, lod, Vector3(0.5, hh, 0.5), p + Vector3(0, hh * 0.5, 0), yd)
				Props.box(n, Vector3(0.75, 0.3, 0.75), p + Vector3(0, hh - 0.05, 0), P_MERMER)
				Props.box(n, Vector3(0.7, 0.25, 0.7), p + Vector3(0, 0.12, 0), P_TAS_K)
	Props.box(n, Vector3(0.6, 0.5, L + 0.4), m + yan * dz + Vector3(0, hh + 0.35, 0), P_MERMER.darkened(0.05), Vector3(0, yd, 0))
	# sundurma (tek eğimli kiremit çatı): arka duvar tepesinden sütun sırasına
	var rr := Props.box(n, Vector3(dz + 1.6, 0.22, L + 0.6), m + yan * (dz * 0.5 - 0.2) + Vector3(0, hh + 1.0, 0), P_KIREMIT)
	rr.basis = Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), atan2(0.9, dz) * ic)
	if lod == 0:
		Props.set_pattern(rr, P_KIREMIT, "tiles")
		# revak tabanı (bir basamak yüksek döşeme)
		var tb := Props.box(n, Vector3(dz + 0.6, 0.25, L), m + yan * (dz * 0.5) + Vector3(0, 0.12, 0), P_MERMER.darkened(0.12), Vector3(0, yd, 0))
		tb.set_meta("no_walk", true)
		_kat(n, lod, Vector3(dz + 0.6, 0.25, L), m + yan * (dz * 0.5) + Vector3(0, 0.12, 0), yd)


## Sekizgen kubbeli yapı (vaftizhane): gövde, kasnak, kurşun kubbe, kapı ve pencereler
static func _sekizgen(n: Node3D, lod: int, c: Vector3, r: float, h: float, kr: float, col: Color, pat: String) -> void:
	var g := Props.cyl(n, r, h, c + Vector3(0, h * 0.5, 0), col, Vector3.ZERO, 8)
	Props.make_solid(g, 0.95)
	if lod == 0:
		Props.set_pattern(g, col, pat)
		for k in 8:
			var a := TAU * (k + 0.5) / 8.0
			var w := Vector3(cos(a), 0, sin(a)) * (r * 0.93 + 0.03)
			Props.box(n, Vector3(0.9, 2.0, 0.9), c + w + Vector3(0, h * 0.62, 0), DARK, Vector3(0, -rad_to_deg(a), 0))
		Props.cyl(n, r + 0.12, 0.35, c + Vector3(0, h * 0.35, 0), P_TAS, Vector3.ZERO, 8)
	Props.cyl(n, r + 0.3, 0.5, c + Vector3(0, h + 0.25, 0), P_TAS_K, Vector3.ZERO, 8)
	Props.cyl(n, kr * 1.05, kr * 0.7, c + Vector3(0, h + 0.5 + kr * 0.35, 0), col, Vector3.ZERO, 12)
	Props.ball(n, kr, c + Vector3(0, h + 0.5 + kr * 0.7, 0), P_KURSUN, Vector3(1.0, 0.75, 1.0), 12)
	Props.box(n, Vector3(2.0, 2.8, 0.3), c + Vector3(0, 1.4, r * 0.95), DARK)
	for s: float in [-0.48, 0.48]:          # kapalı iki ahşap kanat (kara levha açık kapı sanılıyordu)
		Props.set_pattern(Props.box(n, Vector3(0.92, 2.7, 0.1), c + Vector3(s, 1.35, r * 0.95 + 0.17), Color("5f4c38")), Color("5f4c38"), "wood")


static func _avlu_duvar(n: Node3D, lod: int, a: Vector2, b: Vector2, yh: Callable) -> void:
	var L := a.distance_to(b)
	var k := maxi(1, int(L / 8.0))
	var d := (b - a) / L
	var yaw := rad_to_deg(atan2(d.x, d.y))
	for i in k:
		var m := a.lerp(b, (i + 0.5) / k)
		var y := float(yh.call(m.x, m.y)) + 0.13
		var w := _sol_rot(n, Vector3(0.8, 3.4, L / k + 0.05), Vector3(m.x, y + 1.7, m.y), yaw, lod)
		Props.box(n, Vector3(1.1, 0.3, L / k + 0.3), Vector3(m.x, y + 3.55, m.y), P_KIREMIT, Vector3(0, yaw, 0))
		w.set_meta("no_walk", false)


static func _sol_rot(n: Node3D, size: Vector3, pos: Vector3, yaw: float, lod: int) -> Node3D:
	if lod == 0:
		var b := Props.solid(n, size, pos, Color.WHITE, Vector3(0, yaw, 0))
		Props.set_pattern(b, P_TAS.darkened(0.05), "ashlar")
		return b
	return Props.box(n, size, pos, P_TAS.darkened(0.05), Vector3(0, yaw, 0))


static func _servi(n: Node3D, p: Vector3, h: float) -> void:
	# BİTKİ: ortak kit servisi (dikey fırça dokulu, tepesi eğik); boy eskisiyle aynı (1,2 + h)
	BitkiKit.ornek(n, "servi", p, 1.2 + h, 0, fposmod(p.x * 0.37 + p.z * 0.11, TAU))


static func _cinar(n: Node3D, p: Vector3, lod: int) -> void:
	# BİTKİ: ortak kit çınarı (dallı gövde, birbirine geçen öbekler); boy eskisiyle aynı (~10,4 m)
	BitkiKit.ornek(n, "cinar", p, 10.5, mini(lod, 2), fposmod(p.x * 0.29 + p.z * 0.17, TAU))


## Mumcu / ikona / ekmek tezgâhı: tezgâh, tente (soluk), mal
static func _tezgah(n: Node3D, p: Vector3, k: int) -> void:
	var tente: Color = [Color("9a5a48"), Color("c8b890"), Color("5a6a78"), Color("a08850")][k % 4]
	Props.box(n, Vector3(3.0, 0.9, 1.2), p + Vector3(0, 0.45, 0), P_AHSAP)
	Props.box(n, Vector3(3.4, 0.08, 2.2), p + Vector3(0, 2.5, -0.3), tente, Vector3(-12, 0, 0))
	for sx: float in [-1.6, 1.6]:
		Props.box(n, Vector3(0.1, 2.64, 0.1), p + Vector3(sx, 1.32, 0.5), Color("5a4030"))
		Props.box(n, Vector3(0.1, 2.3, 0.1), p + Vector3(sx, 1.15, -1.3), Color("5a4030"))
	for j in 5:
		if k % 2 == 0:
			Props.cyl(n, 0.05, 0.35, p + Vector3(-1.2 + j * 0.6, 1.08, 0.0), Color("e8dcc0"), Vector3.ZERO, 5)
		else:
			Props.box(n, Vector3(0.4, 0.5, 0.05), p + Vector3(-1.2 + j * 0.6, 1.15, 0.2), P_ALTIN, Vector3(-15, 0, 0))
