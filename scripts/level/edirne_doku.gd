extends RefCounted
## G32: Edirne Eski Sarayı'nın dokulu, kontursuz kabukları (köşk duvarı, sütun, saçak, kiremit çatı, boyalı tavan, kafesli
## pencere, revzen, çini kuşağı, havuz dibi, taş yol). Modeli olmayan yapı parçaları için (G32 DÜZELTME 3: "dokulu
## prosedürel kabul"). class_name YOK: const EdirneDoku = preload("res://scripts/level/edirne_doku.gd").
##   - Yüzey malzemeleri oyunun doku kitaplığından: Props.mat(renk, 0, false, desen, false) (dünya üç düzlemli sıva, ahşap,
##     kesme taş, mermer, kiremit; dış hat YOK) ve MekanDoku (ahşap döşeme, kilim).
##   - Kitaplıkta karşılığı olmayan desenler (boyalı tavan, kafes, revzen, İznik kuşağı, havuz dibi) burada bir kez üretilir
##     (Image; küçük, tekrarlı; ImageTexture önbellekte). Kafes ve revzen alfa makaslı tek düzlem (çıta kutuları yerine).
##   - Düzlemler (dörtgen ağ) UV'si metreyle: doku karo boyunda tekrarlanır; gölge atmaz (duvarın kendisi atar).

static var _tex := {}
static var _mat := {}


## Kitaplık deseniyle kontursuz malzeme (Props.mat önbelleğini paylaşır)
static func kabuk(renk: Color, desen: String) -> StandardMaterial3D:
	return Props.mat(renk, 0.0, false, desen, false)


## Kutu (görünen; dokulu, kontursuz). Çarpışma gerekiyorsa çağıran ayrıca Props.solid'in ağını gizler ya da bunu kullanır.
static func kutu(parent: Node3D, size: Vector3, pos: Vector3, renk: Color, desen: String, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var m := Props.box(parent, size, pos, renk, rot_deg)
	m.material_override = kabuk(renk, desen)
	return m


## Katı kutu: çarpışmalı, görünen ağı dokulu ve kontursuz (Props.solid'in kendi ağı)
static func kati(parent: Node3D, size: Vector3, pos: Vector3, renk: Color, desen: String) -> StaticBody3D:
	var b := Props.solid(parent, size, pos, renk)
	for c in b.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).material_override = kabuk(renk, desen)
	return b


## Silindir (sütun, dikme): dokulu, kontursuz
static func silindir(parent: Node3D, r: float, h: float, pos: Vector3, renk: Color, desen: String, seg := 12, r_ust := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = r if r_ust < 0.0 else r_ust
	cm.height = h
	cm.radial_segments = seg
	cm.rings = 1
	mi.mesh = cm
	mi.position = pos
	mi.material_override = kabuk(renk, desen)
	parent.add_child(mi)
	return mi


## Kiremit çatı (beşik): Props.prism, kiremit deseni, kontursuz
static func cati(parent: Node3D, size: Vector3, pos: Vector3, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var r := Props.prism(parent, size, pos, Color("a84a32"), rot_deg)
	r.material_override = kabuk(Color("b05a3e"), "tiles")
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return r


# ------------------------------------------------------------------ düzlemler

## Dörtgen düzlem: merkez c, eksenler (u yönü, v yönü; uzunlukları düzlemin kenar boyları), yüz u × v'ye doğru bakar
## (ön yüz). karo: dokunun bir tekrarının metre boyu (u, v); ≤ 0 → tek karo kenar boyunca.
static func duzlem(parent: Node3D, c: Vector3, u: Vector3, v: Vector3, m: Material, karo := Vector2(-1, -1), ad := "Duzlem") -> MeshInstance3D:
	var lu := u.length()
	var lv := v.length()
	var tu := lu / karo.x if karo.x > 0.0 else 1.0
	var tv := lv / karo.y if karo.y > 0.0 else 1.0
	var hu := u * 0.5
	var hv := v * 0.5
	var p := [c - hu - hv, c + hu - hv, c + hu + hv, c - hu + hv]
	var uv := [Vector2(0, tv), Vector2(tu, tv), Vector2(tu, 0), Vector2(0, 0)]
	var n := u.cross(v).normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(n)
	# Godot'da ön yüz saat yönünde sarılır (önden bakınca): 0, 2, 1 ve 0, 3, 2
	for i: int in [0, 2, 1, 0, 3, 2]:
		st.set_uv(uv[i])
		st.add_vertex(p[i])
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_bake", true)
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	return mi


## Üretilen dokunun malzemesi (toon, kontursuz). alfa: makas (kafes, revzen); isik: öz ışıma (cam).
static func mat(tur: String, ton := Color.WHITE, alfa := false, isik := 0.0, iki_yuz := false) -> StandardMaterial3D:
	var key := "%s|%s|%s|%.2f|%s" % [tur, ton.to_html(), alfa, isik, iki_yuz]
	if _mat.has(key):
		return _mat[key]
	var m := StandardMaterial3D.new()
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	m.albedo_color = ton
	m.albedo_texture = doku(tur)
	m.texture_repeat = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if alfa:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
	if isik > 0.0:
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission = Color.WHITE
		m.emission_energy_multiplier = isik
	if iki_yuz:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat[key] = m
	return m


# ------------------------------------------------------------------ üretilen dokular

static func doku(tur: String) -> Texture2D:
	if _tex.has(tur):
		return _tex[tur]
	var img: Image
	match tur:
		"kafes":
			img = _kafes()
		"cam":
			img = _cam()
		"revzen":
			img = _revzen()
		"cini":
			img = _cini()
		"cini_bordur":
			img = _cini_bordur()
		"koz":
			img = _koz()
		"tavan":
			img = _tavan()
		"madalyon":
			img = _madalyon()
		"havuz_dibi":
			img = _havuz_dibi()
		_:
			img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
			img.fill(Color(0.8, 0.8, 0.8))
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_tex[tur] = t
	return t


static func _gurultu(seed_: int, frekans: float) -> FastNoiseLite:
	var f := FastNoiseLite.new()
	f.seed = seed_
	f.frequency = frekans
	return f


## Kafes (bir karo = iki çapraz göz): koyu ceviz çıtalar 45° çapraz, aralar boş (alfa 0); çıtaların kenarı koyu, ortası
## damarlı. 128 px; karo 0,24 m.
static func _kafes() -> Image:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var fn := _gurultu(32, 0.09)
	var w := 0.085            # çıta yarı eni (karo payı)
	for y in n:
		for x in n:
			var u := (x + 0.5) / n
			var v := (y + 0.5) / n
			# iki yöndeki çapraz çizgiler: u + v ve u − v tam sayıya yakın
			var a := absf(fposmod(u + v, 0.5) - 0.25)
			var b := absf(fposmod(u - v, 0.5) - 0.25)
			var d := 0.25 - maxf(a, b)       # en yakın çıta merkezine uzaklık
			if d > w:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var kenar := smoothstep(w * 0.55, w, d)
			var dam := fn.get_noise_2d(x * 1.0, y * 4.0) * 0.5 + 0.5
			var col := Color("5a3a22").lerp(Color("744c2e"), dam * 0.7).darkened(kenar * 0.45)
			# kesişmelerde küçük pirinç çivi, altında koyu halkası (a ve b çıtanın ortasında 0,25'tir)
			var civi := Vector2(0.25 - a, 0.25 - b).length()
			if civi < 0.021:
				col = Color("b89050").lightened(0.25 * (1.0 - civi / 0.021))
			elif civi < 0.03:
				col = Color("2e1c10")
			img.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0))
	return img


## Pencere camı (kafesin ardında): gökten aşağıya sıcaklaşan açık mavi, hafif dalgalı el yapımı cam. 64 px.
static func _cam() -> Image:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var fn := _gurultu(14, 0.12)
	for y in n:
		for x in n:
			var t := float(y) / n
			var col := Color("dbe8f2").lerp(Color("eae4d2"), t * 0.8)
			col = col.lightened(fn.get_noise_2d(x, y * 0.4) * 0.06)
			img.set_pixel(x, y, col)
	return img


## Revzen: yuvarlak renkli cam (sekiz dilim: kırmızı, lacivert, sarı, yeşil), kurşun çizgiler, altın çerçeve; dışı boş.
static func _revzen() -> Image:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var renk := [Color("c84a3a"), Color("2e62b0"), Color("e8c040"), Color("3aa86a")]
	for y in n:
		for x in n:
			var p := Vector2((x + 0.5) / n - 0.5, (y + 0.5) / n - 0.5) * 2.0
			var r := p.length()
			if r > 1.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var col: Color
			if r > 0.86:
				col = Color("c49a45").darkened(0.15 if r > 0.95 else 0.0)
			elif r > 0.82 or r < 0.2 and r > 0.16:
				col = Color("3a3430")
			elif r <= 0.16:
				col = Color("f0d890")
			else:
				var a := fposmod(atan2(p.y, p.x) + TAU, TAU)
				var dilim := int(floor(a / (TAU / 8.0)))
				var ic := fposmod(a, TAU / 8.0) / (TAU / 8.0)
				if ic < 0.05 or ic > 0.95:
					col = Color("3a3430")
				else:
					col = (renk[dilim % 4] as Color).lightened(0.25 * (1.0 - r))
			img.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0))
	return img


## Çini kuşağı (1444, Edirne işi: mavi-beyaz ve firuze; mercan kırmızısı çinide yüz yıl sonra çıkar): bir çini (0,3 m) beyaz
## sırlı zeminde lacivert baklava, içinde firuze, ortada beyaz göbek ve lacivert benek;
## köşelerde çeyrek lale motifi (yan yana gelince dört yapraklı çiçek). Üstte firuze bordür payı yok (ayrı şerit).
static func _cini() -> Image:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var fn := _gurultu(1453, 0.2)
	for y in n:
		for x in n:
			var p := Vector2((x + 0.5) / n - 0.5, (y + 0.5) / n - 0.5)
			var d := absf(p.x) + absf(p.y)                 # baklava uzaklığı
			var col := Color("f2f3ee").darkened(fn.get_noise_2d(x, y) * 0.03 + 0.02)
			if d < 0.36 and d > 0.30:
				col = Color("1f3e8e")
			elif d <= 0.30 and d > 0.17:
				col = Color("2a9a9a")
			elif d <= 0.17 and d > 0.12:
				col = Color("1f3e8e")
			elif d <= 0.12:
				col = Color("1f3e8e") if p.length() < 0.036 else Color("eef0ec")
			# köşe çeyrek motifleri (lacivert yaprak)
			var q := Vector2(0.5 - absf(p.x), 0.5 - absf(p.y))
			if q.length() < 0.13:
				col = Color("1f3e8e") if q.length() > 0.06 else Color("35aaa6")
			# derz
			if absf(p.x) > 0.485 or absf(p.y) > 0.485:
				col = Color("c8c8c0")
			img.set_pixel(x, y, col)
	return img


## Çini kuşağının üst bordürü: firuze zeminde beyaz rumi kıvrımları, alt ve üstte lacivert ince çizgi. 128 × 32 px
## (karo 0,32 × 0,08 m).
static func _cini_bordur() -> Image:
	var w := 128
	var h := 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u := (x + 0.5) / w
			var v := (y + 0.5) / h
			var col := Color("2a9a9a")
			if v < 0.12 or v > 0.88:
				col = Color("1f3e8e")
			else:
				# dalga (rumi): sinüs çizgisi ve yaprak noktaları
				var dy := absf(v - (0.5 + 0.22 * sin(u * TAU * 2.0)))
				if dy < 0.07:
					col = Color("f2f3ee")
				elif Vector2((fposmod(u, 0.25) - 0.125) * 4.0, (v - 0.5) * 1.0).length() < 0.11:
					col = Color("1f3e8e")
			img.set_pixel(x, y, col)
	return img


## Mangal közü: kömür parçaları arasında kızgın turuncu çatlaklar (öz ışımalı malzemeyle; mangalın ağzına oturan disk).
static func _koz() -> Image:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var fn := _gurultu(451, 0.07)
	fn.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	fn.noise_type = FastNoiseLite.TYPE_CELLULAR
	var fk := _gurultu(452, 0.05)
	for y in n:
		for x in n:
			var p := Vector2((x + 0.5) / n - 0.5, (y + 0.5) / n - 0.5) * 2.0
			if p.length() > 1.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var cell := fn.get_noise_2d(x, y) * 0.5 + 0.5
			var kiz := smoothstep(0.25, 0.05, cell)                  # parça kenarları (çatlak)
			var sic := fk.get_noise_2d(x, y) * 0.5 + 0.5
			var col := Color("2a2220").lerp(Color("4a3428"), sic * 0.6)
			col = col.lerp(Color("ff7a1a").lerp(Color("ffd060"), sic), kiz * (0.55 + 0.45 * sic))
			img.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0))
	return img


## Boyalı ahşap tavan (kalem işi): lacivert zeminde altın sekiz köşeli yıldızlar ızgarası, aralarında küçük beyaz çiçekler,
## ahşap tahta derzleri hafifçe görünür. Bir karo = 0,6 m (bir yıldız). 128 px.
static func _tavan() -> Image:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var fn := _gurultu(1444, 0.05)
	for y in n:
		for x in n:
			var p := Vector2((x + 0.5) / n - 0.5, (y + 0.5) / n - 0.5)
			var col := Color("1c2a4e").lightened(fn.get_noise_2d(x * 0.5, y * 3.0) * 0.05)
			# tahta derzi (karo başına iki tahta)
			if fposmod(y, 64) < 1:
				col = col.darkened(0.25)
			# sekiz köşeli yıldız: iki kare (biri 45°) birleşimi
			var a := maxf(absf(p.x), absf(p.y))
			var b := (absf(p.x) + absf(p.y)) * 0.7071
			var s := minf(a, b)
			if s < 0.14:
				col = Color("d8b040") if s > 0.04 else Color("a8262f")
			elif s < 0.155:
				col = Color("8a6a2a")
			# köşelerde (yıldızların arasında) küçük beyaz çiçek
			var q := Vector2(0.5 - absf(p.x), 0.5 - absf(p.y))
			if q.length() < 0.045:
				col = Color("e8e2d0")
			img.set_pixel(x, y, col)
	return img


## Tavan madalyonu (kütüphane): altın ve kırmızı halkalar, ortada rozet; dışı boş. 160 px; düzlem 1,5 m.
static func _madalyon() -> Image:
	var n := 160
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2((x + 0.5) / n - 0.5, (y + 0.5) / n - 0.5) * 2.0
			var r := p.length()
			var a := atan2(p.y, p.x)
			var col := Color(0, 0, 0, 0)
			if r < 0.96 and r > 0.83:
				col = Color("d8b040")
			elif r <= 0.83 and r > 0.55:
				# dilimli bordür: lacivert zeminde altın dilimler
				col = Color("d8b040") if fposmod(a * 16.0 / TAU, 1.0) < 0.35 and r > 0.62 and r < 0.76 else Color("22346a")
			elif r <= 0.55 and r > 0.4:
				col = Color("a8262f")
			elif r <= 0.4 and r > 0.33:
				col = Color("d8b040")
			elif r <= 0.33:
				var pet := 0.2 + 0.1 * cos(a * 8.0)
				col = Color("d8b040") if r < pet else Color("22346a")
			img.set_pixel(x, y, col)
	return img


## Havuz dibi: mermer plakalar (karo 1 m, dört plaka), suyun altında yosunlu yeşilimsi gri; derzlerde koyu çizgi.
static func _havuz_dibi() -> Image:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var fn := _gurultu(7, 0.06)
	var fd := _gurultu(19, 0.18)
	for y in n:
		for x in n:
			var col := Color("8a9c94").lerp(Color("6a8478"), fn.get_noise_2d(x, y) * 0.5 + 0.5)
			col = col.lightened(fd.get_noise_2d(x * 2.0, y) * 0.06)
			if fposmod(x, 64) < 2 or fposmod(y, 64) < 2:
				col = col.darkened(0.3)
			img.set_pixel(x, y, col)
	return img
