class_name MekanDoku
extends RefCounted
## G26b (DÜZELTME 18): iç mekânların dokulu duvar, zemin ve tavanı (paket dokuları assets/models/g/mekan2/doku/, dikişsiz
## 1024 px). BoxMesh'in 3 × 2 atlas UV'si ve Props.mat'ın dünya üç düzlemli desenleri bu dokuları döşeyemez: burada tek
## yüzlü dörtgen ağlar kurulur, UV metreyle (u = yatay m / karo, v = dikey m / karo_v). Malzeme toon, kontursuz,
## doku tekrarlı, mip'li; (ad, ton, iki yüz) başına önbellekli. Mevcut çarpışma kutuları yerinde kalır, ağları gizlenir.
##
## Karo ölçüleri (DÜZELTME 18): kilim 2 m, ahşap döşeme 1,5, arşiv zemini 2, arşiv duvarı 2, Büro karosu 1 (kare 0,25),
## otağ kumaşı = beş kemerli pano dizisi (6 m × duvar boyu), Büro duvarı = duvar boyu (altı yeşil lambri, dikeyde tek).

const YOL := "res://assets/models/g/mekan2/doku/%s.jpg"
const KARO := {"kilim": 2.0, "ahsap_doseme": 1.5, "arsiv_zemin": 2.0, "arsiv_duvar": 2.0, "buro_karo_1977": 1.0,
	"otag_kumas": 6.0, "otag_tavan": 2.5, "buro_duvar_1977": 2.6}

static var _mat := {}


## Malzeme (önbellekli). ton: albedo çarpanı (oda ışığına ve eski renge yaklaştırma). iki_yuz: arkası da çizilir.
static func mat(ad: String, ton := Color.WHITE, iki_yuz := false) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [ad, ton.to_html(), iki_yuz]
	if _mat.has(key):
		return _mat[key]
	var m := StandardMaterial3D.new()
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	m.albedo_color = ton
	var p := YOL % ad
	if ResourceLoader.exists(p):
		m.albedo_texture = load(p)
	m.texture_repeat = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if iki_yuz:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat[key] = m
	return m


static func var_mi(ad: String) -> bool:
	return GModel.dosya_var(YOL % ad)


static func _mi(parent: Node3D, st: SurfaceTool, m: Material, ad: String) -> MeshInstance3D:
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "Doku_" + ad
	mi.mesh = st.commit()
	mi.material_override = m
	mi.set_meta("mekan_doku", ad)
	mi.set_meta("no_bake", true)        # Props.bake_static UV'yi atar (doku tek renge iner): birleşmez
	parent.add_child(mi)
	return mi


## Var olan bir ağa (kutu, silindir) paket dokusunu giydirir; birleştirmeye girmez (UV'si korunur)
static func giydir(mi: GeometryInstance3D, ad: String, ton := Color.WHITE) -> GeometryInstance3D:
	if mi == null:
		return mi
	mi.material_override = mat(ad, ton)
	mi.set_meta("no_bake", true)
	return mi


## Dikey duvar dörtgeni: a → b (yerel x/z), y0 … y1. Yüz, a→b'ye göre SOLA (iç) bakar (iki_yuz ile her iki yana).
## u0: başlangıç u'su (bitişik duvarlarda desen kesintisiz akar). karo_v ≤ 0: dikeyde tek karo (duvar boyu).
## v_ust/v_alt ≥ 0: dokunun yalnız bu dikey dilimi (v_ust üstte) duvar boyuna (Büro duvarının lambri/krem dilimleri).
static func duvar(parent: Node3D, a: Vector3, b: Vector3, y0: float, y1: float, ad: String, ton := Color.WHITE,
		karo := -1.0, karo_v := 0.0, u0 := 0.0, iki_yuz := false, v_ust := -1.0, v_alt := -1.0) -> MeshInstance3D:
	var k: float = karo if karo > 0.0 else float(KARO.get(ad, 2.0))
	var kv: float = karo_v if karo_v > 0.0 else (y1 - y0)
	var L := Vector2(b.x - a.x, b.z - a.z).length()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p0 := Vector3(a.x, y0, a.z)
	var p1 := Vector3(b.x, y0, b.z)
	var p2 := Vector3(b.x, y1, b.z)
	var p3 := Vector3(a.x, y1, a.z)
	var u1 := u0 + L / k
	var vt := (y1 - y0) / kv
	var vu := 0.0
	if v_ust >= 0.0 and v_alt >= 0.0:
		vu = v_ust
		vt = v_alt
	for v: Array in [[p0, Vector2(u0, vt)], [p2, Vector2(u1, vu)], [p1, Vector2(u1, vt)], [p0, Vector2(u0, vt)], [p3, Vector2(u0, vu)], [p2, Vector2(u1, vu)]]:
		st.set_uv(v[1])
		st.add_vertex(v[0])
	return _mi(parent, st, mat(ad, ton, iki_yuz), ad)


## Yatay zemin (ya da tavan: asagi = true → yüz aşağı bakar) dikdörtgeni: merkez c (yerel), boyut s (x, z), açı (derece).
static func zemin(parent: Node3D, c: Vector3, s: Vector2, ad: String, ton := Color.WHITE, karo := -1.0, aci := 0.0,
		asagi := false) -> MeshInstance3D:
	var k: float = karo if karo > 0.0 else float(KARO.get(ad, 2.0))
	var bs := Basis(Vector3.UP, deg_to_rad(aci))
	var hx := s.x * 0.5
	var hz := s.y * 0.5
	var q := [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sira := [0, 2, 1, 0, 3, 2] if asagi else [0, 1, 2, 0, 2, 3]
	for i: int in sira:
		var w: Vector3 = q[i]
		st.set_uv(Vector2((w.x + hx) / k, (w.z + hz) / k))
		st.add_vertex(c + bs * w)
	return _mi(parent, st, mat(ad, ton), ad)


## KİLİM (yere serili, bütün): dokunun bordürü dört kenarı da dolaşır (köşede gönye), kısa iki ucunda düğümlü saçak, 8 mm
## kalınlık. Eskiden kısa uçlarda desen makasla kesilmiş gibi bitiyordu. boy.x uzun kenar (yerel X), boy.y en; yaw derece.
static func kilim(parent: Node3D, c: Vector3, boy: Vector2, yaw := 0.0, ton := Color.WHITE, sacak := true) -> Node3D:
	var kok := Node3D.new()
	kok.name = "Kilim"
	kok.position = c
	kok.rotation_degrees.y = yaw
	kok.set_meta("no_bake", true)
	parent.add_child(kok)
	var L := boy.x
	var W := boy.y
	var kb := 0.122                      # bordürün dokudaki payı
	var b := kb * W
	var hx := L * 0.5
	var hz := W * 0.5
	var y := 0.008
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)      # yan yüz üst yüzün ışığını eğmesin
	var ucg := func(p: Array, uv: Array) -> void:      # üstten bakınca saat yönü
		for i in 3:
			st.set_uv(uv[i])
			st.add_vertex(p[i])
	var govde := func(x: float, z: float) -> Vector2: return Vector2((x + hx) / W, (z + hz) / W)
	var dik := func(x0: float, z0: float, x1: float, z1: float) -> void:
		var q := [Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)]
		for s: Array in [[0, 1, 2], [0, 2, 3]]:
			ucg.call([q[s[0]], q[s[1]], q[s[2]]], [govde.call(q[s[0]].x, q[s[0]].z), govde.call(q[s[1]].x, q[s[1]].z), govde.call(q[s[2]].x, q[s[2]].z)])
	dik.call(-hx + b, -hz, hx - b, hz)
	for s: float in [-1.0, 1.0]:
		# uç bordürü: dokunun bordür şeridi enine döner
		var d0 := Vector3(s * hx, y, -hz)
		var d1 := Vector3(s * hx, y, hz)
		var i0 := Vector3(s * (hx - b), y, -hz + b)
		var i1 := Vector3(s * (hx - b), y, hz - b)
		var u := [Vector2(0, 0), Vector2(1, 0), Vector2(1.0 - kb, kb), Vector2(kb, kb)]      # d0, d1, i1, i0
		var q := [d0, d1, i1, i0]
		for t: Array in ([[0, 1, 2], [0, 2, 3]] if s > 0.0 else [[0, 2, 1], [0, 3, 2]]):
			ucg.call([q[t[0]], q[t[1]], q[t[2]]], [u[t[0]], u[t[1]], u[t[2]]])
		# köşe: uzun bordür gönyeye kadar sürer
		for z: float in [-1.0, 1.0]:
			var k0 := Vector3(s * hx, y, z * hz)
			var k1 := Vector3(s * (hx - b), y, z * hz)
			var k2 := Vector3(s * (hx - b), y, z * (hz - b))
			var g := [k0, k1, k2] if s * z > 0.0 else [k0, k2, k1]
			ucg.call(g, [govde.call(g[0].x, g[0].z), govde.call(g[1].x, g[1].z), govde.call(g[2].x, g[2].z)])
	# kalınlık: dört yan
	var ko := [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	for i in 4:
		var a: Vector3 = ko[i]
		var e: Vector3 = ko[(i + 1) % 4]
		var ust := Vector3(0, y, 0)
		var ben := Vector2(0.3, 0.004)
		ucg.call([a, e + ust, a + ust], [ben, ben, ben])
		ucg.call([a, e, e + ust], [ben, ben, ben])
	_mi(kok, st, mat("kilim", ton), "kilim")
	if not sacak:
		return kok
	# saçak: çözgü ipleri küçük düğümlerle demet demet
	var sa := SurfaceTool.new()
	sa.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rn := RandomNumberGenerator.new()
	rn.seed = int(absf(c.x * 31.0 + c.z * 17.0)) + 5
	var adet := int(W / 0.026)
	for s: float in [-1.0, 1.0]:
		for i in adet:
			var z := -hz + (i + 0.5) * W / adet
			var kr := Color("d9c9a2").darkened(rn.randf_range(0.0, 0.22))
			var uz := rn.randf_range(0.055, 0.085)
			var sap := rn.randf_range(-0.022, 0.022)
			var p := [Vector3(s * hx, 0.006, z - 0.010), Vector3(s * hx, 0.006, z + 0.010), Vector3(s * (hx + 0.018), 0.008, z + 0.004), Vector3(s * (hx + 0.018), 0.008, z - 0.004),
				Vector3(s * (hx + uz), 0.003, z + sap + 0.011), Vector3(s * (hx + uz), 0.003, z + sap - 0.009)]
			for t: Array in [[0, 1, 2], [0, 2, 3], [3, 2, 4], [3, 4, 5]]:
				for k: int in (t if s < 0.0 else [t[0], t[2], t[1]]):
					sa.set_color(kr if k < 4 else kr.darkened(0.12))
					sa.set_normal(Vector3.UP)
					sa.add_vertex(p[k])
	var sm := StandardMaterial3D.new()
	sm.vertex_color_use_as_albedo = true
	sm.vertex_color_is_srgb = true
	sm.albedo_color = ton
	sm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	sm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	sm.roughness = 1.0
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "Kilim_Sacak"
	mi.mesh = sa.commit()
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_bake", true)
	kok.add_child(mi)
	return kok


## Yuvarlak duvar (silindir halkası, içe bakar): yarıçap r, y0 … y1, n parça; [a0, a1] açı aralığı (radyan; kapı aralığı
## dışarıda kalır). u yay uzunluğu / karo, dikeyde tek karo.
static func halka(parent: Node3D, r: float, y0: float, y1: float, n: int, ad: String, ton := Color.WHITE, a0 := 0.0,
		a1 := TAU, karo := -1.0) -> MeshInstance3D:
	var k: float = karo if karo > 0.0 else float(KARO.get(ad, 2.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var t0 := a0 + (a1 - a0) * i / n
		var t1 := a0 + (a1 - a0) * (i + 1) / n
		var q0 := Vector3(sin(t0) * r, 0, cos(t0) * r)
		var q1 := Vector3(sin(t1) * r, 0, cos(t1) * r)
		var u0 := r * (t0 - a0) / k
		var u1 := r * (t1 - a0) / k
		# içe bakar: q0 → q1 açı arttıkça saat yönünün tersi; içten bakan yüz için sıra (alt0, üst1, alt1)
		for v: Array in [[q0 + Vector3(0, y0, 0), Vector2(u0, 1)], [q1 + Vector3(0, y1, 0), Vector2(u1, 0)], [q1 + Vector3(0, y0, 0), Vector2(u1, 1)],
				[q0 + Vector3(0, y0, 0), Vector2(u0, 1)], [q0 + Vector3(0, y1, 0), Vector2(u0, 0)], [q1 + Vector3(0, y1, 0), Vector2(u1, 0)]]:
			st.set_uv(v[1])
			st.add_vertex(v[0])
	return _mi(parent, st, mat(ad, ton, true), ad)


## Koni tavan (altından görünür): taban yarıçapı r0 (y0'da) → tepe yarıçapı r1 (y1'de), n parça. u = çevre boyunca tekrar
## (karo m), v = eğik boy / karo.
static func koni(parent: Node3D, r0: float, r1: float, y0: float, y1: float, n: int, ad: String, ton := Color.WHITE,
		karo := -1.0) -> MeshInstance3D:
	var k: float = karo if karo > 0.0 else float(KARO.get(ad, 2.0))
	var eg := Vector2(r0 - r1, y1 - y0).length()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cevre := TAU * r0
	var tekrar := maxf(1.0, roundf(cevre / k))
	for i in n:
		var t0 := TAU * i / n
		var t1 := TAU * (i + 1) / n
		var a := Vector3(sin(t0) * r0, y0, cos(t0) * r0)
		var b := Vector3(sin(t1) * r0, y0, cos(t1) * r0)
		var c := Vector3(sin(t0) * r1, y1, cos(t0) * r1)
		var d := Vector3(sin(t1) * r1, y1, cos(t1) * r1)
		var u0 := tekrar * i / n
		var u1 := tekrar * (i + 1) / n
		var vb := eg / k
		for v: Array in [[a, Vector2(u0, vb)], [b, Vector2(u1, vb)], [d, Vector2(u1, 0)], [a, Vector2(u0, vb)], [d, Vector2(u1, 0)], [c, Vector2(u0, 0)]]:
			st.set_uv(v[1])
			st.add_vertex(v[0])
	return _mi(parent, st, mat(ad, ton, true), ad)


## Kutunun görünen ağını gizler (çarpışma yerinde): Props.solid / Props.box dönüşü
static func gizle(n: Node) -> void:
	if n == null:
		return
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).visible = false
	for c in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).visible = false


## Yontma taşın gözenekli yüzü (sıva deseni taşa giyilince dökük sıva lekeleri taşı karton gibi gösteriyordu)
static var _tas_doku: NoiseTexture2D
static var _tas_mat := {}

static func tas_mat(c: Color, kose := false) -> StandardMaterial3D:
	var key := "%s|%s" % [c.to_html(), kose]
	if _tas_mat.has(key):
		return _tas_mat[key]
	if _tas_doku == null:
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.frequency = 0.016
		fn.fractal_octaves = 6
		fn.fractal_gain = 0.62
		var g := Gradient.new()
		g.set_color(0, Color(0.66, 0.63, 0.60))
		g.set_color(1, Color(1, 1, 1))
		g.add_point(0.34, Color(0.83, 0.81, 0.78))
		g.add_point(0.52, Color(0.92, 0.91, 0.89))
		_tas_doku = NoiseTexture2D.new()
		_tas_doku.width = 512
		_tas_doku.height = 512
		_tas_doku.seamless = true
		_tas_doku.generate_mipmaps = true
		_tas_doku.noise = fn
		_tas_doku.color_ramp = g
	var m := Props.mat(c, 0.0, false, "concrete", false).duplicate() as StandardMaterial3D
	m.albedo_texture = _tas_doku
	m.uv1_scale = Vector3.ONE * 1.15
	m.vertex_color_use_as_albedo = kose
	m.vertex_color_is_srgb = kose
	_tas_mat[key] = m
	return m


## Duvarın kendi taşı, derzsiz: köşe taşı, söve ve temel duvarla aynı ocaktan çıksın (bulutlu gürültü dokusuyla duvardan kopuk
## kutular gibi duruyordu). Pişmiş duvar deseninin taş içlerinden, kenarı yumuşak yamalarla dikişsiz örülür; ölçeği duvarınki.
const YONTMA_YER := [Vector2i(74, 374), Vector2i(180, 380), Vector2i(222, 200), Vector2i(360, 372), Vector2i(500, 384), Vector2i(44, 552), Vector2i(196, 556), Vector2i(300, 24)]
static var _yontma_doku: Texture2D
static var _yontma := {}


## ton: 1 duvar kadar açık. kose: ton ağın köşe renginden (tek ağda çok taş)
static func yontma_mat(ton := 1.0, kose := false) -> StandardMaterial3D:
	var k := -1 if kose else roundi(clampf(ton, 0.6, 1.1) * 14.0)
	if _yontma.has(k):
		return _yontma[k]
	if _yontma_doku == null:
		_yontma_doku = _yontma_or()
	var t := 1.0 if kose else k / 14.0
	var m := Props.mat(Color(minf(1.0, t), minf(1.0, 0.957 * t), minf(1.0, 0.894 * t)), 0.0, false, "concrete", false).duplicate() as StandardMaterial3D
	m.albedo_texture = _yontma_doku
	m.uv1_scale = Vector3.ONE * 1.1
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.vertex_color_use_as_albedo = kose
	m.vertex_color_is_srgb = kose
	_yontma[k] = m
	return m


static func _yontma_or() -> Texture2D:
	var src: Image = Props._pattern_tex("ashlar").get_image()
	if src == null:
		return Props._pattern_tex("ashlar")      # görüntüsüz koşu
	src = src.duplicate()
	if src.is_compressed():
		src.decompress()
	src.clear_mipmaps()
	src.convert(Image.FORMAT_RGBA8)
	if src.get_width() != 1024:
		src.resize(1024, 1024)
	var b := Vector2i(128, 124)
	var mas := Image.create(b.x, b.y, false, Image.FORMAT_RGBA8)
	for y in b.y:
		for x in b.x:
			var u := minf(minf(x, b.x - 1 - x), minf(y, b.y - 1 - y)) / 26.0
			mas.set_pixel(x, y, Color(1, 1, 1, smoothstep(0.0, 1.0, u)))
	var rn := RandomNumberGenerator.new()
	rn.seed = 1453
	var d := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	for tur in 2:
		for j in 6:
			for i in 6:
				var ya := src.get_region(Rect2i(YONTMA_YER[rn.randi() % YONTMA_YER.size()], b))
				if rn.randf() < 0.5:
					ya.flip_x()
				var p := Vector2i(i * 86 + rn.randi_range(-12, 12) + 40 * (j % 2), j * 86 + rn.randi_range(-12, 12))
				for ox: int in [-512, 0, 512]:
					for oy: int in [-512, 0, 512]:
						var q := p + Vector2i(ox, oy)
						if q.x < 512 and q.y < 512 and q.x + b.x > 0 and q.y + b.y > 0:
							if tur == 0:
								d.blit_rect(ya, Rect2i(Vector2i.ZERO, b), q)
							else:
								d.blend_rect_mask(ya, mas, Rect2i(Vector2i.ZERO, b), q)
	d.convert(Image.FORMAT_RGB8)
	d.generate_mipmaps()
	return ImageTexture.create_from_image(d)


## Yontma taş dizisi tek ağda: l = [[boy, yer, ton, dönüş°], …]; harc: her taşın çevresinde derz payı (m, 0: yok), harcın yüzü
## taşın yüzünden geride kalır
const HARC := Color("716b62")
static func yontma(parent: Node3D, l: Array, harc := 0.012, geri := 0.012) -> MeshInstance3D:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ag: Array = load("res://scripts/level/moloz.gd").taslar(true)
	for i in l.size():
		var s: Array = l[i]
		var don: Basis = Basis.from_euler((s[3] as Vector3) * PI / 180.0) if s.size() > 3 else Basis.IDENTITY
		for tur in (2 if harc > 0.0 else 1):
			var boy: Vector3 = s[0]
			var yer: Vector3 = s[1]
			if tur == 1:
				boy += Vector3(harc * 2.0, harc * 2.0, 0.0)
				yer -= don * Vector3(0, 0, geri)
			var a: Array = (ag[(i * 3 + int(boy.x * 50.0)) % 4] as Mesh).surface_get_arrays(0)
			var b := don * Basis.from_scale(boy)
			var bn := don * Basis.from_scale(Vector3(1.0 / boy.x, 1.0 / boy.y, 1.0 / boy.z))
			var t: float = s[2]
			var r := Color(minf(1.0, t), minf(1.0, 0.957 * t), minf(1.0, 0.894 * t)) if tur == 0 else HARC.lightened(0.2)
			for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
				v.append(b * p + yer)
				c.append(r)
			for p: Vector3 in a[Mesh.ARRAY_NORMAL]:
				n.append((bn * p).normalized())
	var dz := []
	dz.resize(Mesh.ARRAY_MAX)
	dz[Mesh.ARRAY_VERTEX] = v
	dz[Mesh.ARRAY_NORMAL] = n
	dz[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dz)
	var mi := MeshInstance3D.new()
	mi.name = "Yontma"
	mi.mesh = m
	mi.material_override = yontma_mat(1.0, true)
	parent.add_child(mi)
	return mi


## Devşirme mermeri eskitir: dibi topraklı, başlığın altı kirli, yağmur izli; rengi bin yıllık mermer (gölgede kâğıt gibi parlıyordu)
static func eskit(mi: MeshInstance3D) -> void:
	var a := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ust := mi.mesh.get_aabb().end.y
	var k := mi.position.x * 3.1 + mi.position.z * 5.3
	var c := PackedColorArray()
	c.resize(v.size())
	for i in v.size():
		var an := atan2(v[i].z, v[i].x)
		var d := lerpf(0.52, 1.0, smoothstep(0.0, 0.55, v[i].y + 0.06 * sin(an * 3.0 + k)))
		d *= 1.0 - 0.20 * smoothstep(0.25, 0.9, sin(an * 4.0 + k) * 0.6 + sin(an * 9.0 + k * 2.0) * 0.4)
		if ust > 1.5:
			d *= lerpf(1.0, 0.78, smoothstep(0.50, 0.20, ust - v[i].y) * smoothstep(0.10, 0.18, ust - v[i].y))
		c[i] = Color(d, d * 0.985, d * 0.95)
	a[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mi.mesh = m
	mi.material_override = tas_mat(Color("b3a792"), true)
