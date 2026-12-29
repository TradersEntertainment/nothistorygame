class_name Props
## Low-poly sahne parçaları üretmek için yardımcı fonksiyonlar.
## Oyunun görselleri harici model kullanmadan bu basit şekillerden kurulur:
## düz renkler, az köşe, hafif abartı ("bütçe estetiği", GDD §12.1).

const SahneAc := preload("res://scripts/level/sahne_ac.gd")
static var _materials: Dictionary = {}
static var _noise_cache: Dictionary = {}
static var _outline: StandardMaterial3D
## Karakter kurulurken (Person, Soldier) aynı ölçülü ilkel mesh'ler paylaşılır: kalabalıkta her gövde onlarca küre ve
## silindiri yeniden üretiyordu (kişi başına ~30 ms, şehre girerken her karede bir kişi: takılma). Paylaşılan mesh
## sonradan değiştirilmemeli; o yüzden yalnız karakter kurulumunda açılır (share_meshes), sahne kodunda kapalıdır.
static var share_meshes := false
const YAPRAK := preload("res://scripts/level/yaprak.gd")
static var _mesh_cache: Dictionary = {}


static func _shared(key: String, make: Callable) -> Mesh:
	if not share_meshes:
		return make.call()
	var m: Mesh = _mesh_cache.get(key)
	if m == null:
		m = make.call()
		_mesh_cache[key] = m
	return m

## Dış hatlar (ters kabuk yöntemi). Performans için kapatılabilir.
static var KONTUR_ESKI := OS.get_environment("KONTUR") == "1"
## Kara dış hat KAPALI (0.99.144): doğru ışıkta lacivert bir şerit gibi duruyordu; kişilerde ve Blender'dan gelen yerlerde de yok.
## KONTUR=1: eski görünüş.
static var outlines := KONTUR_ESKI
const OUTLINE_COLOR := Color("141821")
const OUTLINE_WIDTH := 0.012


## Düz renkli, çizgi film gölgeli malzeme.
## pattern: "" (düz), "concrete" (beton), "wall" (boyalı duvar), "wood" (ahşap).
static func mat(color: Color, emission := 0.0, transparent := false, pattern := "", outline := true) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s|%s" % [color.to_html(), emission, transparent, pattern, outline]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = 0.9
	m.metallic_specular = 0.2
	m.rim_enabled = true
	m.rim = 0.2
	m.rim_tint = 0.6
	if pattern != "":
		m.set_meta("desen", pattern)      # adım sesi zemini buradan da tanır (ses/zemin_ses.gd)
		m.albedo_texture = _pattern_tex(pattern) if pattern in PAINTED else (kalas_doku() if pattern == "wood" and _agac_acik else _noise(pattern))
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		match pattern:
			"wood":
				m.uv1_scale = Vector3.ONE * 0.6 if _agac_acik else Vector3(0.35, 2.5, 0.35)
				if _agac_acik:
					m.albedo_color = Color(minf(color.r * 1.12, 1.0), minf(color.g * 1.12, 1.0), minf(color.b * 1.12, 1.0), color.a)
					m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			"concrete":
				m.uv1_scale = Vector3(0.3, 0.3, 0.3)
			"cobble":
				m.uv1_scale = Vector3(0.4, 0.4, 0.4)
				m.set_meta("kaldirim", 1)      # isik.gd: ton dalgası, derz toprağı ve otu, saman (kaldirim.gd)
			"flagstone":
				m.uv1_scale = Vector3(0.3, 0.3, 0.3)
			"ashlar":
				m.uv1_scale = Vector3(0.55, 0.55, 0.55)
			"ashlar_far":
				m.uv1_scale = Vector3(0.4, 0.4, 0.4)
			"tiles":
				m.uv1_scale = Vector3(0.9, 0.9, 0.9)
			"plaster":
				m.uv1_scale = Vector3(0.45, 0.45, 0.45)
			"marble":
				m.uv1_scale = Vector3(0.3, 0.3, 0.3)
			"brick":
				m.uv1_scale = Vector3(0.22, 0.22, 0.22)
			"rubble":
				m.uv1_scale = Vector3(0.3, 0.3, 0.3)
			"tekfur":
				m.uv1_scale = Vector3(0.14, 0.14, 0.14)
			_:
				m.uv1_scale = Vector3(0.5, 0.5, 0.5)
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	elif outlines and outline:
		m.next_pass = _outline_mat()
	_materials[key] = m
	return m


## AHŞAP DAMARI (ASCI 44): oyunun kirişi, direği, kalası düz boya kutuydu. Ahşap renkli, uzun parçalar parçanın uzun kenarı
## boyunca giden damarla boyanır: yöndeş gürültü o eksende uzatılır (yerel üç düzlem), her yüzde damar doğru yöne gider.
## AGAC0=1: eski düz renk. Kişi kurulumunda (share_meshes) uygulanmaz.
static var _agac_acik := not OS.has_environment("AGAC0")
static var _agac_tex: ImageTexture = null
const AGAC_OLCEK := [Vector3(0.32, 2.6, 2.6), Vector3(2.6, 0.32, 2.6), Vector3(2.6, 2.6, 0.32)]


static func agac_doku() -> ImageTexture:
	if _agac_tex:
		return _agac_tex
	var nz := FastNoiseLite.new()
	nz.seed = 144
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.frequency = 0.024
	nz.fractal_octaves = 4
	nz.fractal_gain = 0.55
	var a := nz.get_seamless_image(256, 256)
	nz.seed = 145
	nz.frequency = 0.016
	nz.fractal_octaves = 2
	var b := nz.get_seamless_image(256, 256)
	a.convert(Image.FORMAT_L8)
	b.convert(Image.FORMAT_L8)
	var da := a.get_data()
	var db := b.get_data()
	for i in da.size():
		var v := 214.0 + (float(da[i]) - 128.0) * 0.42
		var c := absf(float(db[i]) - 128.0)       # ikinci gürültünün eş yükselti çizgisi: ince çatlak ve yıl halkası
		if c < 7.0:
			v -= (7.0 - c) * 9.0
		da[i] = clampi(int(v), 90, 255)
	a = Image.create_from_data(256, 256, false, Image.FORMAT_L8, da)
	a.generate_mipmaps()
	_agac_tex = ImageTexture.create_from_image(a)
	return _agac_tex


static var _kalas_tex: ImageTexture = null


## ASCI 44: "wood" deseni (278 yerde: iskele, döşeme, kapı, tezgâh) neredeyse düz boyaydı. Sekiz kalaslık doku: her kalasın kendi
## tonu, lif boyunca damar, aralarda ince derz, birkaç ek yeri. Doku karesi 1,67 m (kalas 21 cm), damar u boyunca
static func kalas_doku() -> ImageTexture:
	if _kalas_tex:
		return _kalas_tex
	var en := 256
	var boy := 256
	var dg := agac_doku().get_image()
	if dg.is_compressed():
		dg.decompress()
	dg.clear_mipmaps()
	dg.convert(Image.FORMAT_L8)
	var dd := dg.get_data()
	var rng := RandomNumberGenerator.new()
	rng.seed = 278
	var ton := PackedFloat32Array()
	var kay := PackedInt32Array()
	var ek := PackedInt32Array()
	for k in 8:
		ton.append(rng.randf_range(-15.0, 11.0))
		kay.append(rng.randi() % 256)
		ek.append(rng.randi() % 256)
	var d := PackedByteArray()
	d.resize(en * boy)
	for y in boy:
		var k := y / 32
		var iy := y % 32
		for x in en:
			# damar: lif yönünde (u) uzatılmış ağaç dokusu; kalastan kalasa kayık
			var g := float(dd[((y * 3 + kay[k]) & 255) * 256 + ((x / 2 + kay[k] * 7) & 127) * 2]) - 214.0
			var v := 216.0 + ton[k] + g * 0.8
			if iy == 0:
				v -= 62.0
			elif iy == 1 or iy == 31:
				v -= 20.0
			if x == ek[k]:
				v -= 44.0
			d[y * en + x] = clampi(int(v), 70, 255)
	var img := Image.create_from_data(en, boy, false, Image.FORMAT_L8, d)
	img.generate_mipmaps()
	_kalas_tex = ImageTexture.create_from_image(img)
	return _kalas_tex


## Bu ölçü ve renk ahşap bir parça mı: uzun ekseni (0, 1, 2), değilse -1. Kutu: geniş zemin, toprak; silindir: çanak, küp değil
static func _agac_eksen(size: Vector3, c: Color, silindir: bool) -> int:
	if not _agac_acik or share_meshes or c.a < 1.0 or c.s < 0.26 or c.s > 0.7 or c.v < 0.16 or c.v > 0.7:
		return -1
	var h := c.h * 360.0
	if h < 13.0 or h > 43.0:
		return -1
	var u := size.max_axis_index()
	var orta := size[size.min_axis_index()] if silindir else size.x + size.y + size.z - size[u] - size[size.min_axis_index()]
	if size[u] < 0.3 or (silindir and (u != 1 or size.y < size.x * 1.5)) or (not silindir and orta > 2.4 and (size[u] < orta * 4.0 or size[u] > 20.0)):
		return -1
	return u


static func agac_mat(color: Color, eksen: int, outline := true) -> StandardMaterial3D:
	var key := "agac|%s|%d|%s" % [color.to_html(), eksen, outline and outlines]
	if _materials.has(key):
		return _materials[key]
	var m := mat(color, 0.0, false, "", outline).duplicate() as StandardMaterial3D
	m.albedo_color = Color(minf(color.r * 1.17, 1.0), minf(color.g * 1.17, 1.0), minf(color.b * 1.17, 1.0))
	m.albedo_texture = agac_doku()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.uv1_triplanar = true
	m.uv1_scale = AGAC_OLCEK[eksen]
	m.set_meta("agac", eksen)
	_materials[key] = m
	return m


static func _outline_mat() -> StandardMaterial3D:
	if _outline == null:
		_outline = StandardMaterial3D.new()
		_outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_outline.albedo_color = OUTLINE_COLOR
		_outline.cull_mode = BaseMaterial3D.CULL_FRONT
		_outline.grow = true
		_outline.grow_amount = OUTLINE_WIDTH
		# Dış çizgi gölge haritasına çizilmez: derinlik yazmayan malzeme gölge ve derinlik geçişine girmez. Gölgede
		# yalnızca gövdenin 1,2 cm büyütülmüş bir kopyasıydı (gölge dokusunun bir pikselinden küçük), ama her gölge
		# diliminde her nesne için ikinci bir çizimdi.
		_outline.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return _outline


## Elle "boyanan" (kodla çizilen) dokular: renkleri kendi içindedir, malzeme rengi onları hafifçe boyar.
##   cobble  Arnavut kaldırımı (Voronoi taşlar, harç çizgileri)
##   flagstone  Büyük kesme taş döşeme (Mese, forumlar): şaşırtmalı dikdörtgen plakalar
##   ashlar  Bizans duvarı: kesme taş sıraları ve kırmızı tuğla bantlar (opus mixtum)
##   tiles   Kiremit sıraları
##   plaster Eski sıva: lekeler, dökülmüş yerlerden görünen tuğla
##   marble  Damarlı mermer
const PAINTED := ["cobble", "flagstone", "ashlar", "ashlar_far", "tiles", "plaster", "marble", "brick", "rubble", "tekfur"]


## ASCI 44: desenler 256 px'lik, açılışta piksel piksel çizilen kaba resimlerdi (tuğlası oyuncak tuğla, ~0,5 sn). Artık aynı ölçek ve
## ortalama renkte, yükseklikten gölgelenmiş 1024 px pişmiş dokular (arac/desen_pisir.py). DESEN0=1 ya da dosya yoksa eskisi çizilir.
const DESEN_YOL := "res://assets/textures/desen/%s.png"
static var _desen_eski := OS.has_environment("DESEN0")


static func _pattern_tex(kind: String) -> Texture2D:
	if _noise_cache.has(kind):
		return _noise_cache[kind]
	if not _desen_eski and ResourceLoader.exists(DESEN_YOL % kind):
		var pt := load(DESEN_YOL % kind) as Texture2D
		if pt:
			_noise_cache[kind] = pt
			return pt
	if kind == "ashlar_far":
		# Uzaktan bakılan surlar: aynı taş-tuğla dizisi, zıtlığı yarıya inmiş (çizgili kumaş gibi okunmasın)
		var src := _pattern_tex("ashlar").get_image()
		src.decompress()
		var far := Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGB8)
		var mean := Color(0.60, 0.55, 0.48)
		for y in src.get_height():
			for x in src.get_width():
				far.set_pixel(x, y, src.get_pixel(x, y).lerp(mean, 0.55))
		far.generate_mipmaps()
		var ft := ImageTexture.create_from_image(far)
		_noise_cache[kind] = ft
		return ft
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var fn := FastNoiseLite.new()
	fn.seed = 7
	fn.frequency = 0.04
	match kind:
		"flagstone":
			# Dört sıra plaka; her sırada plaka boyları değişir, sıralar kaydırılır (döşeme ızgarası gibi okunmasın)
			var rows := 4
			var rh := 64                         # 256 / 4
			var cuts: Array = []
			var tints: Array = []
			for r in rows:
				var xs: Array = [0]
				var x0 := rng.randi_range(0, 60)
				var x := x0
				while x < n + x0:
					x += rng.randi_range(70, 130)
					xs.append(mini(x - x0, n))
				xs[xs.size() - 1] = n
				cuts.append([xs, x0])
				var ts: Array = []
				for k in xs.size():
					ts.append(rng.randf_range(0.8, 1.0))
				tints.append(ts)
			for y in n:
				var r := floori(float(y) / rh)
				var xs: Array = cuts[r][0]
				var x0: int = cuts[r][1]
				for x in n:
					var px := posmod(x - x0, n)
					var k := 0
					while k < xs.size() - 1 and px >= int(xs[k + 1]):
						k += 1
					var edge := mini(px - int(xs[k]), int(xs[mini(k + 1, xs.size() - 1)]) - px)
					var ey := mini(y - r * rh, (r + 1) * rh - 1 - y)
					var c := Color(0.80, 0.76, 0.68) * float(tints[r][k])
					c = c * (1.0 - 0.1 * clampf(1.0 - minf(edge, ey) / 10.0, 0.0, 1.0))
					if edge < 2 or ey < 2:
						c = Color(0.42, 0.39, 0.34)
					c = c * (0.93 + fn.get_noise_2d(x * 2.0, y * 2.0) * 0.1)
					img.set_pixel(x, y, c)
		"cobble":
			var g := 8
			var cell := float(n) / g
			var seeds: Array = []
			var tints: Array = []
			for j in g:
				for i in g:
					seeds.append(Vector2((i + rng.randf_range(0.2, 0.8)) * cell, (j + rng.randf_range(0.2, 0.8)) * cell))
					tints.append(rng.randf_range(0.78, 1.0))
			for y in n:
				for x in n:
					var p := Vector2(x, y)
					var d1 := 1e9
					var d2 := 1e9
					var best := 0
					var cx := int(x / cell)
					var cy := int(y / cell)
					for oy in range(-1, 2):
						for ox in range(-1, 2):
							var ix := posmod(cx + ox, g)
							var iy := posmod(cy + oy, g)
							var sp: Vector2 = seeds[iy * g + ix] + Vector2((cx + ox - ix) * cell, (cy + oy - iy) * cell)
							var d := p.distance_to(sp)
							if d < d1:
								d2 = d1
								d1 = d
								best = iy * g + ix
							elif d < d2:
								d2 = d
					var t: float = tints[best]
					var shade := 1.0 - clampf(d1 / cell, 0.0, 1.0) * 0.18
					var c := Color(0.74, 0.70, 0.62) * t * shade
					if d2 - d1 < 2.6:
						c = Color(0.36, 0.33, 0.28)
					c = c * (0.94 + fn.get_noise_2d(x * 3.0, y * 3.0) * 0.08)
					img.set_pixel(x, y, c)
		"ashlar":
			# Theodosius surları (opus mixtum): altı sıra yıpranmış kireçtaşı blok, araya dört sıra kalın harçlı ince
			# tuğla bandı. Tuğla sönük kiremit rengi, harç neredeyse tuğla kalınlığında: bant uzaktan pembemsi-gri okunur.
			# Taşlar blok blok ton değiştirir; yüzeyde yağmur izi (dikey koyu akıntı), is ve kararma lekeleri vardır.
			# (Eskiden yarı yarıya parlak krem taş ve canlı kırmızı tuğlaydı: modern bir yapı gibi çizgili duruyordu.)
			var streak := FastNoiseLite.new()
			streak.seed = 23
			streak.frequency = 0.02
			for y in n:
				var stone := y < 180
				var row := int(y / 30) if stone else int((y - 180) / 19)
				var ry := y % 30 if stone else (y - 180) % 19
				var off := (row * 37) % 71 if stone else (row % 2) * 22
				for x in n:
					var bw := 58 + (row * 13) % 17 if stone else 44
					var bx := posmod(x + off, bw)
					var bid := int(posmod(x + off, n) / bw) + row * 7
					rng.seed = bid * 131 + (0 if stone else 999)
					var tint := rng.randf_range(0.78, 1.04)
					var c: Color
					if stone:
						c = Color(0.66, 0.62, 0.54) * tint
						if rng.randf() < 0.18:
							c = Color(0.60, 0.55, 0.46) * tint        # kumtaşı: biraz daha sarımsı-koyu
					else:
						c = Color(0.50, 0.32, 0.25) * tint
					var mortar := ry < (3 if stone else 6) or bx < (3 if stone else 2)
					if mortar:
						c = Color(0.58, 0.55, 0.49)
					# Yıpranma: blok içi pürüz, dikey yağmur izleri, geniş is/kararma lekeleri
					c = c * (0.9 + fn.get_noise_2d(x * 2.0, y * 2.0) * 0.12)
					var rain := streak.get_noise_2d(x * 4.0, y * 0.25)
					if rain > 0.25:
						c = c * (1.0 - (rain - 0.25) * 0.55)
					var grime := fn.get_noise_2d(x * 0.6 + 300.0, y * 0.6)
					if grime > 0.2:
						c = c.lerp(Color(0.28, 0.26, 0.24), (grime - 0.2) * 0.6)
					img.set_pixel(x, y, c)
		"tiles":
			for y in n:
				var row := int(y / 32)
				var ry := float(y % 32) / 32.0
				for x in n:
					var off := (row % 2) * 16
					var tx := float(posmod(x + off, 32)) / 32.0
					rng.seed = row * 17 + int(posmod(x + off, n) / 32)
					var tint := rng.randf_range(0.82, 1.0)
					var curve := sin(tx * PI)
					var c := Color(0.72, 0.36, 0.22) * tint * (0.7 + 0.3 * curve)
					if ry > 0.85:
						c = c * 0.55
					img.set_pixel(x, y, c)
		"plaster":
			for y in n:
				for x in n:
					var v := fn.get_noise_2d(x, y)
					var c := Color(1, 1, 1) * (0.9 + v * 0.1)
					var chip := fn.get_noise_2d(x * 1.4 + 400.0, y * 1.4)
					if chip > 0.55:
						# Dökülen sıvanın altından tuğla
						var brick := posmod(x + (int(y / 10) % 2) * 12, 24) < 2 or y % 10 < 2
						c = Color(0.78, 0.74, 0.66) if brick else Color(0.74, 0.44, 0.34)
					elif chip > 0.5:
						c = c * 0.86
					img.set_pixel(x, y, c)
		"brick":
			# Bizans tuğlası (Ayasofya): kalın açık harçlı, tonu değişen kızıl tuğla sıraları, arada taş kuşak
			for y in n:
				var band := y >= 224
				var row := int(y / 14)
				var ry := y % 14
				var off := (row % 2) * 20
				for x in n:
					var bx := posmod(x + off, 40)
					rng.seed = int(posmod(x + off, n) / 40) * 31 + row * 7
					var tint := rng.randf_range(0.8, 1.05)
					var c := Color(0.72, 0.30, 0.20) * tint
					if rng.randf() < 0.15:
						c = Color(0.82, 0.46, 0.32) * tint
					if band:
						c = Color(0.86, 0.80, 0.70) * (0.95 + 0.05 * tint)
						if y % 16 < 2 or posmod(x, 64) < 2:
							c = Color(0.74, 0.70, 0.62)
					elif ry < 4 or bx < 2:
						c = Color(0.86, 0.78, 0.66)
					c = c * (0.93 + fn.get_noise_2d(x * 2.0, y * 2.0) * 0.1)
					img.set_pixel(x, y, c)
		"rubble":
			# Ceneviz işi kaba yonu taş (Galata Kulesi): düzensiz boyda gri-bej bloklar, koyu derz
			var row_y := 0
			var r := 0
			while row_y < n:
				var h := 18 + (r * 7) % 13
				var x0 := -((r * 29) % 50)
				while x0 < n:
					rng.seed = r * 977 + x0
					var w := rng.randi_range(26, 60)
					var tint := rng.randf_range(0.78, 1.0)
					var warm := rng.randf_range(-0.04, 0.05)
					for y in range(row_y, mini(row_y + h, n)):
						for x in range(maxi(x0, 0), mini(x0 + w, n)):
							var c := Color(0.80 + warm, 0.78, 0.72 - warm) * tint
							if y - row_y < 2 or x - x0 < 2:
								c = Color(0.46, 0.44, 0.40)
							c = c * (0.92 + fn.get_noise_2d(x * 2.5, y * 2.5) * 0.12)
							img.set_pixel(x, y, c)
					x0 += w
				row_y += h
				r += 1
		"tekfur":
			# Tekfur Sarayı cephesi: kızıl tuğla ve beyaz mermerden dama/elmas desen, üstte tuğla kuşak
			for y in n:
				for x in n:
					var c: Color
					if y < 64:
						var row := int(y / 8)
						var bx := posmod(x + (row % 2) * 12, 24)
						c = Color(0.70, 0.30, 0.20) if (y % 8 >= 2 and bx >= 2) else Color(0.86, 0.80, 0.70)
					else:
						var cx := int(x / 32)
						var cy := int((y - 64) / 32)
						var lx := posmod(x, 32) - 16
						var ly := posmod(y - 64, 32) - 16
						var diamond := absi(lx) + absi(ly) < 12
						var white := (cx + cy) % 2 == 0
						if diamond:
							white = not white
						c = Color(0.93, 0.90, 0.84) if white else Color(0.68, 0.28, 0.19)
						if absi(absi(lx) + absi(ly) - 12) < 1 or posmod(x, 32) == 0 or posmod(y - 64, 32) == 0:
							c = Color(0.80, 0.74, 0.64)
					c = c * (0.93 + fn.get_noise_2d(x * 2.0, y * 2.0) * 0.1)
					img.set_pixel(x, y, c)
		"marble":
			for y in n:
				for x in n:
					var v := absf(sin((x + fn.get_noise_2d(x, y) * 60.0) * 0.05))
					var c := Color(0.96, 0.94, 0.9) * (0.88 + 0.12 * v)
					if v < 0.06:
						c = Color(0.72, 0.72, 0.74)
					img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_noise_cache[kind] = tex
	return tex


## Dokular için gürültü: albedo rengiyle çarpılır, bu yüzden 0.75..1.0 arasında kalır.
static func _noise(kind: String) -> NoiseTexture2D:
	if _noise_cache.has(kind):
		return _noise_cache[kind]
	var n := FastNoiseLite.new()
	var g := Gradient.new()
	match kind:
		"concrete":
			n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			n.frequency = 0.035
			n.fractal_octaves = 5
			g.set_color(0, Color(0.72, 0.72, 0.74))
			g.set_color(1, Color(1, 1, 1))
		"wood":
			n.noise_type = FastNoiseLite.TYPE_PERLIN
			n.frequency = 0.05
			n.fractal_octaves = 2
			n.frequency = 0.02
			g.set_color(0, Color(0.88, 0.85, 0.82))
			g.set_color(1, Color(1, 1, 1))
		_:
			n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			n.frequency = 0.02
			n.fractal_octaves = 3
			g.set_color(0, Color(0.86, 0.86, 0.88))
			g.set_color(1, Color(1, 1, 1))
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = n
	t.color_ramp = g
	_noise_cache[kind] = t
	return t


## Bir mesh'in malzemesini desenli hâle getirir (Props.solid ile kurulan zemin, duvar gibi).
static func set_pattern(mesh_owner: Node, color: Color, pattern: String) -> void:
	var mi: MeshInstance3D = mesh_owner if mesh_owner is MeshInstance3D else mesh_owner.get_child(0)
	mi.material_override = mat(color, 0.0, false, pattern)


## Bir düğümün altındaki bütün parçalardan dış hatları kaldırır (kameraya çok yakın
## nesnelerde dış hat devasa siyah lekelere dönüşür: birinci şahıs el gibi).
static func strip_outlines(node: Node) -> void:
	for c in node.get_children():
		if c is MeshInstance3D:
			var m := (c as MeshInstance3D).material_override as StandardMaterial3D
			if m and m.next_pass:
				var e := m.emission_energy_multiplier if m.emission_enabled else 0.0
				(c as MeshInstance3D).material_override = mat(m.albedo_color, e, false, "", false)
		strip_outlines(c)


## Duvara asılan düz resim (SVG ya da PNG). size: metre cinsinden genişlik.
static func picture(parent: Node3D, path: String, width: float, pos: Vector3, rot_deg := Vector3.ZERO) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.texture = load(path)
	sp.pixel_size = width / float(sp.texture.get_width())
	sp.position = pos
	sp.rotation_degrees = rot_deg
	sp.shaded = true
	sp.double_sided = false
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(sp)
	return sp


static func _place(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, rot_deg := Vector3.ZERO, emission := 0.0) -> MeshInstance3D:
	LoadingScreen.pump()        # bölüm kurulurken pencere donmasın (yükleme perdesi açıksa)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	# Çok küçük parçalarda (gözlük, tuş) dış hat şekli boğar: kapatılır.
	var small := mesh.get_aabb().size[mesh.get_aabb().size.max_axis_index()] < 0.1
	var ax := _agac_eksen(mesh.get_aabb().size, color, mesh is CylinderMesh) if emission <= 0.0 and (mesh is BoxMesh or mesh is CylinderMesh) else -1
	mi.material_override = agac_mat(color, ax, not small) if ax >= 0 else mat(color, emission, color.a < 1.0, "", not small)
	# Küçük parçalar (düğme, göz, bıyık, kulp, mum) gölge atmaz: gölgeleri görünmez ama gölge haritasına her
	# dilimde yeniden çizilirler (yüksek kalitede nesne başına 4 kez). En uzun kenarı 30 cm'den kısa olanlar.
	if mesh.get_aabb().size[mesh.get_aabb().size.max_axis_index()] < 0.3:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot_deg := Vector3.ZERO, emission := 0.0) -> MeshInstance3D:
	var m := _shared("b%s" % size, func():
		var bm := BoxMesh.new()
		bm.size = size
		return bm)
	return _place(parent, m, pos, color, rot_deg, emission)


## YUVARLAK (ASCI 44): ortak silindir/küre/halka 8-10 kenarlıydı; eşyalar köşeli görünüyordu. Yakından bakılan ölçüde
## (yarıçap 2 cm – 1,3 m) varsayılan kenar sayısı yükselir; bilerek az kenarlı (≤7) biçimlere ve kulelere dokunulmaz.
static func yuvarla(r: float, seg: int) -> int:
	if _yuvarlak0 or seg < 8 or seg > 16 or r < 0.02 or r > 1.3:
		return seg
	return maxi(seg, 12 if r < 0.06 else (18 if r < 0.35 else 28))


static var _yuvarlak0 := OS.has_environment("YUVARLAK0")


static func cyl(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, rot_deg := Vector3.ZERO, segments := 8, top_radius := -1.0, emission := 0.0) -> MeshInstance3D:
	if fici_mi(radius, height, color, segments, top_radius, emission):
		var fi := _place(parent, fici_ag(radius, height, color), pos, color, rot_deg)
		fi.material_override = fici_mat()
		return fi
	segments = yuvarla(maxf(radius, top_radius), segments)
	var m := _shared("c%.4f|%.4f|%.4f|%d" % [radius, top_radius, height, segments], func():
		var c := CylinderMesh.new()
		c.bottom_radius = radius
		c.top_radius = radius if top_radius < 0.0 else top_radius
		c.height = height
		c.radial_segments = segments
		c.rings = 1
		return c)
	return _place(parent, m, pos, color, rot_deg, emission)


## FIÇI (ASCI 44): barut ve erzak fıçıları oyunun her yerinde düz silindirdi. Fıçı ölçüsündeki ahşap renkli silindir aynı yerde
## tahtaları, karnı, demir çemberleri ve gömme kapağı olan ağla çizilir (en geniş yarıçap ve boy aynı). FICI0=1: eskisi
static var _fici_acik := not OS.has_environment("FICI0")
static var _fici_m: StandardMaterial3D = null


static func fici_mi(r: float, h: float, c: Color, seg: int, ust: float, emission: float) -> bool:
	if not _fici_acik or share_meshes or emission > 0.0 or c.a < 1.0 or seg < 8:
		return false
	if r < 0.28 or r > 0.5 or h < 0.55 or h > 1.05 or h / r < 1.75 or h / r > 3.0 or (ust >= 0.0 and absf(ust - r) > r * 0.12):
		return false
	var t := c.h * 360.0
	return t >= 14.0 and t <= 34.6 and c.s >= 0.15 and c.s <= 0.72 and c.v >= 0.14 and c.v <= 0.62


static func fici_mat() -> StandardMaterial3D:
	if _fici_m == null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = agac_doku()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.uv1_triplanar = true
		m.uv1_world_triplanar = false
		m.uv1_scale = AGAC_OLCEK[1]
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_TOON
		m.roughness = 0.85
		m.metallic_specular = 0.25
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_fici_m = m
	return _fici_m


static func fici_ag(r: float, h: float, renk: Color) -> ArrayMesh:
	var key := "fici|%.3f|%.3f|%s" % [r, h, renk.to_html()]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uc := func(a: Vector3, b: Vector3, c: Vector3, n: Vector3, k: Color) -> void:
		var ters := (b - a).cross(c - a).dot(n) > 0.0      # Godot: saat yönü ön yüz
		for p: Vector3 in ([a, c, b] if ters else [a, b, c]):
			st.set_color(k)
			st.set_normal(n)
			st.add_vertex(p)
	var dort := func(a: Vector3, b: Vector3, c: Vector3, e: Vector3, n: Vector3, k: Color) -> void:
		uc.call(a, b, c, n, k)
		uc.call(a, c, e, n, k)
	var yar := func(v: float) -> float:                     # v −1..1: karın şişkin, uçlar dar
		return r * (0.985 - 0.115 * v * v)
	var ah := Color("5c4834") if renk.v < 0.24 else renk        # kömür gibi siyah barut fıçısı: is tutmuş meşe
	var N := 15
	var dilim := [-1.0, -0.62, -0.2, 0.2, 0.62, 1.0]
	for i in N:
		var a0 := TAU * i / N
		var a1 := TAU * (i + 1) / N
		var am := (a0 + a1) * 0.5
		var ton := ah.darkened(rng.randf() * 0.2).lightened(rng.randf() * 0.07)
		for j in 5:
			var v0: float = dilim[j]
			var v1: float = dilim[j + 1]
			for y in 2:                                      # tahta: ortası bombeli, iki kenarı derzde 6 mm içeride
				var p0 := a0 if y == 0 else am
				var p1 := am if y == 0 else a1
				var r0a: float = yar.call(v0) * (0.978 if y == 0 else 1.0)
				var r0b: float = yar.call(v0) * (1.0 if y == 0 else 0.978)
				var r1a: float = yar.call(v1) * (0.978 if y == 0 else 1.0)
				var r1b: float = yar.call(v1) * (1.0 if y == 0 else 0.978)
				var q := (p0 + p1) * 0.5
				dort.call(Vector3(cos(p0) * r0a, v0 * h * 0.5, sin(p0) * r0a), Vector3(cos(p1) * r0b, v0 * h * 0.5, sin(p1) * r0b),
					Vector3(cos(p1) * r1b, v1 * h * 0.5, sin(p1) * r1b), Vector3(cos(p0) * r1a, v1 * h * 0.5, sin(p0) * r1a),
					Vector3(cos(q), 0.1 * (v0 + v1), sin(q)).normalized(), ton.darkened(0.1 if j == 0 else 0.0))
		# ağız kalınlığı ve iç yüz (kapak 4 cm gömme)
		for s: float in [-1.0, 1.0]:
			var ro: float = yar.call(1.0) * 0.99
			var ri := ro - 0.028
			var yy := s * h * 0.5
			dort.call(Vector3(cos(a0) * ro, yy, sin(a0) * ro), Vector3(cos(a1) * ro, yy, sin(a1) * ro), Vector3(cos(a1) * ri, yy, sin(a1) * ri),
				Vector3(cos(a0) * ri, yy, sin(a0) * ri), Vector3(0, s, 0), ton.lightened(0.06))
			dort.call(Vector3(cos(a0) * ri, yy, sin(a0) * ri), Vector3(cos(a1) * ri, yy, sin(a1) * ri), Vector3(cos(a1) * ri, yy - s * 0.04, sin(a1) * ri),
				Vector3(cos(a0) * ri, yy - s * 0.04, sin(a0) * ri), -Vector3(cos(am), 0, sin(am)), ton.darkened(0.45))
	# kapak tahtaları
	for s: float in [-1.0, 1.0]:
		var rk: float = yar.call(1.0) * 0.99 - 0.026
		var kn := 5
		for k in kn:
			var x0 := lerpf(-rk, rk, float(k) / kn) + 0.004
			var x1 := lerpf(-rk, rk, float(k + 1) / kn) - 0.004
			var tk := ah.darkened(0.06 + rng.randf() * 0.2)
			var z0 := sqrt(maxf(rk * rk - x0 * x0, 0.0))
			var z1 := sqrt(maxf(rk * rk - x1 * x1, 0.0))
			var xm := (x0 + x1) * 0.5
			var zm := sqrt(maxf(rk * rk - xm * xm, 0.0))
			var ky := s * (h * 0.5 - 0.04)
			dort.call(Vector3(x0, ky, -z0), Vector3(xm, ky, -zm), Vector3(xm, ky, zm), Vector3(x0, ky, z0), Vector3(0, s, 0), tk)
			dort.call(Vector3(xm, ky, -zm), Vector3(x1, ky, -z1), Vector3(x1, ky, z1), Vector3(xm, ky, zm), Vector3(0, s, 0), tk)
	# demir çemberler
	for v: float in [-0.9, -0.42, 0.42, 0.9]:
		var bh := 0.045 / h * 2.0
		var dm := Color("4a4644").darkened(rng.randf() * 0.2)
		var M := 24
		for i in M:
			var a0 := TAU * i / M
			var a1 := TAU * (i + 1) / M
			var va := v - bh * 0.5
			var vb := v + bh * 0.5
			var ra: float = yar.call(va) + 0.007
			var rb: float = yar.call(vb) + 0.007
			var n := Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))
			dort.call(Vector3(cos(a0) * ra, va * h * 0.5, sin(a0) * ra), Vector3(cos(a1) * ra, va * h * 0.5, sin(a1) * ra),
				Vector3(cos(a1) * rb, vb * h * 0.5, sin(a1) * rb), Vector3(cos(a0) * rb, vb * h * 0.5, sin(a0) * rb), n, dm)
			for e: float in [va, vb]:
				var re: float = yar.call(e) + 0.007
				var ri2 := re - 0.02
				dort.call(Vector3(cos(a0) * re, e * h * 0.5, sin(a0) * re), Vector3(cos(a1) * re, e * h * 0.5, sin(a1) * re),
					Vector3(cos(a1) * ri2, e * h * 0.5, sin(a1) * ri2), Vector3(cos(a0) * ri2, e * h * 0.5, sin(a0) * ri2), Vector3(0, signf(e - v), 0), dm.darkened(0.2))
	var am2 := st.commit()
	_mesh_cache[key] = am2
	return am2


## TOPRAK YIĞINI (ASCI 44): kazılmış toprak, set, gübre öbeği oyunda yassıltılmış pürüzsüz toptu. Toprak renkli, yassı ve büyük
## toplar aynı ölçüde topaklı, taneli yığın ağıyla çizilir (sınır kutusu aynı ± %6). TOPRAK0=1: eskisi
static var _toprak_acik := not OS.has_environment("TOPRAK0")
static var _toprak_tex: ImageTexture = null


static func _toprak_mi(radius: float, scl: Vector3, c: Color, emission: float) -> bool:
	if not _toprak_acik or share_meshes or emission > 0.0 or c.a < 1.0:
		return false
	var en := maxf(absf(scl.x), absf(scl.z))
	var h := c.h * 360.0
	return radius * en >= 0.55 and absf(scl.y) <= en * 0.62 and h >= 10.0 and h <= 46.0 and c.s >= 0.16 and c.s <= 0.68 and c.v >= 0.14 and c.v <= 0.62


static func toprak_mat(color: Color) -> StandardMaterial3D:
	var key := "toprak|" + color.to_html()
	if _materials.has(key):
		return _materials[key]
	if _toprak_tex == null:
		var a := FastNoiseLite.new()
		a.seed = 340
		a.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		a.frequency = 0.02
		a.fractal_octaves = 5
		a.fractal_gain = 0.6
		var b := FastNoiseLite.new()
		b.seed = 341
		b.noise_type = FastNoiseLite.TYPE_CELLULAR
		b.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_DIV
		b.frequency = 0.06
		var ia := a.get_seamless_image(256, 256)
		var ib := b.get_seamless_image(256, 256)
		ia.convert(Image.FORMAT_L8)
		ib.convert(Image.FORMAT_L8)
		var da := ia.get_data()
		var db := ib.get_data()
		for i in da.size():
			da[i] = clampi(int(196.0 + (float(da[i]) - 128.0) * 0.62 + (float(db[i]) - 128.0) * 0.16), 60, 255)
		ia = Image.create_from_data(256, 256, false, Image.FORMAT_L8, da)
		ia.generate_mipmaps()
		_toprak_tex = ImageTexture.create_from_image(ia)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(minf(color.r * 1.26, 1.0), minf(color.g * 1.26, 1.0), minf(color.b * 1.26, 1.0))
	m.albedo_texture = _toprak_tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.75
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	_materials[key] = m
	return m


## Topaklı top ağı: gürültüyle itilmiş küre (dikişsiz: köşe yeri yalnız doğrultudan). tohum: 0..3 çeşit
static func _toprak_ag(radius: float, tohum: int) -> ArrayMesh:
	var key := "toprak|%.3f|%d" % [radius, tohum]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var nz := FastNoiseLite.new()
	nz.seed = 900 + tohum
	nz.frequency = 1.0
	nz.fractal_octaves = 3
	nz.fractal_gain = 0.55
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 30
	sm.rings = 16
	var arr := sm.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var yer := func(d: Vector3) -> Vector3:
		return d * radius * (0.95 + 0.2 * nz.get_noise_3dv(d * 1.5) + 0.075 * nz.get_noise_3dv(d * 5.0 + Vector3(9, 4, 2)))
	for i in vs.size():
		var d := vs[i].normalized()
		var t := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var b := d.cross(t)
		var p0: Vector3 = yer.call(d)
		var n: Vector3 = ((yer.call((d + t * 0.06).normalized()) as Vector3) - p0).cross((yer.call((d + b * 0.06).normalized()) as Vector3) - p0).normalized()
		vs[i] = p0
		ns[i] = n if n.dot(d) > 0.0 else -n
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TANGENT] = null
	arr[Mesh.ARRAY_TEX_UV] = null
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_mesh_cache[key] = am
	return am


## cevir: false ise ölçüsü ve rengi toprak yığınına ya da yaprak kümesine benzese de düz küre kalır
static func ball(parent: Node3D, radius: float, pos: Vector3, color: Color, scale := Vector3.ONE, segments := 10, emission := 0.0, cevir := true) -> MeshInstance3D:
	if cevir and _toprak_mi(radius, scale, color, emission):
		var ty := _place(parent, _toprak_ag(radius, posmod(hash(Vector3i(pos * 10.0)), 4)), pos, color)
		ty.material_override = toprak_mat(color)
		ty.scale = scale
		return ty
	if cevir and emission <= 0.0 and not share_meshes and YAPRAK.mi(radius, color, scale):
		var yp := _place(parent, YAPRAK.ag(radius, posmod(hash(Vector3i(pos * 10.0)), 3)), pos, color)
		yp.material_override = YAPRAK.mat(color)
		yp.scale = scale
		return yp
	segments = yuvarla(radius, segments)
	var m := _shared("s%.4f|%d" % [radius, segments], func():
		var sm := SphereMesh.new()
		sm.radius = radius
		sm.height = radius * 2.0
		sm.radial_segments = segments
		sm.rings = maxi(4, segments / 2)
		return sm)
	var mi := _place(parent, m, pos, color, Vector3.ZERO, emission)
	mi.scale = scale
	return mi


## KİREMİT ÇATI (ASCI 44): beşik çatılar düz turuncu üçgendi. Kiremit renkli büyük prizma: eğim yüzlerinde aşağı inen oluklu
## kiremit dokusu, mahya sırası, saçakta tek tek kiremit uçları, tuğla dokulu kalkan. Biçim ve ölçü PrismMesh ile aynı. DESEN0=1: eskisi
const CatiAg := preload("res://scripts/level/cati_ag.gd")
const AgIs := preload("res://scripts/level/ag_is.gd")
const KIREMIT_M := 1.11
static var _cati_mat: StandardMaterial3D = null


static func cati_mu(size: Vector3, c: Color) -> bool:
	return not _desen_eski and size.x >= 2.4 and size.z >= 2.4 and size.y >= 0.8 and size.y <= 6.0 and c.h > 0.004 and c.h < 0.062 \
		and c.s > 0.4 and c.s < 0.76 and c.v > 0.4 and c.v < 0.86 and c.a >= 1.0


## Dokunun ortalamasına göre köşe rengi (malzemenin 1,5 çarpanıyla birlikte)
static func cati_renk(c: Color) -> Color:
	return Color(clampf(c.r / 0.552 / 1.5, 0.0, 1.0), clampf(c.g / 0.275 / 1.5, 0.0, 1.0), clampf(c.b / 0.167 / 1.5, 0.0, 1.0))


static func cati_mat() -> StandardMaterial3D:
	if _cati_mat == null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _pattern_tex("tiles")
		m.albedo_color = Color(1.5, 1.5, 1.5)
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_TOON
		m.roughness = 0.85
		m.metallic_specular = 0.2
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_cati_mat = m
	return _cati_mat


## [köşe, normal, uv, renk] dizileri; renk: köşe rengi (cati_renk'ten geçmiş)
static func cati_dizi(size: Vector3, renk: Color) -> Array:
	return CatiAg.dizi(size, renk, KIREMIT_M, _duz_kiremit)


static var _duz_kiremit := OS.has_environment("KIREMIT0")


## Çatının yürüme yüzü (WorldWalk): aynı ölçüde beşik çatı, üçgenleri 8 (kabartmalı kiremitle tek çatı 46-71 bin üçgen
## çarpışmaydı). Eğimler kiremit sırtlarının ortalaması kadar (KIREMIT_SIRT) dışarıda: ayak kiremide gömülmez.
const KIREMIT_SIRT := 0.04

static func cati_sade(size: Vector3) -> PackedVector3Array:
	var h := size * 0.5
	var n := Vector2(size.y, h.x).normalized() * KIREMIT_SIRT      # sağ eğimin dışa payı (x, y)
	var tepe := h.y + KIREMIT_SIRT * Vector2(h.x, size.y).length() / h.x
	var out := PackedVector3Array()
	for sx: float in [-1.0, 1.0]:
		var e := Vector3(sx * (h.x + n.x), -h.y + n.y, h.z)
		out.append_array([Vector3(0, tepe, -h.z), Vector3(0, tepe, h.z), e, Vector3(0, tepe, -h.z), e, Vector3(e.x, e.y, -h.z)])
	for sz: float in [-1.0, 1.0]:
		out.append_array([Vector3(-h.x, -h.y, sz * h.z), Vector3(h.x, -h.y, sz * h.z), Vector3(0, tepe, sz * h.z)])
	out.append_array([Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, -h.y, h.z),
		Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, h.z), Vector3(-h.x, -h.y, h.z)])
	return out


static func cati_ag(size: Vector3, renk: Color) -> ArrayMesh:
	var d := cati_dizi(size, cati_renk(renk))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = d[0]
	arr[Mesh.ARRAY_NORMAL] = d[1]
	arr[Mesh.ARRAY_TEX_UV] = d[2]
	arr[Mesh.ARRAY_COLOR] = d[3]
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.set_meta("yuru_yuz", cati_sade(size))
	return am


static func prism(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	if cati_mu(size, color):
		var cm := _shared("cati%s|%s" % [size, color.to_html()], func(): return cati_ag(size, color))
		var ci := _place(parent, cm, pos, color, rot_deg)
		ci.material_override = cati_mat()
		return ci
	var m := _shared("p%s" % size, func():
		var pm := PrismMesh.new()
		pm.size = size
		return pm)
	return _place(parent, m, pos, color, rot_deg)


static func ring(parent: Node3D, inner: float, outer: float, pos: Vector3, color: Color, rot_deg := Vector3.ZERO, emission := 0.0) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 16 if _yuvarlak0 else clampi(int(24.0 + outer * 48.0), 28, 72)
	m.ring_segments = 6 if _yuvarlak0 else 12
	return _place(parent, m, pos, color, rot_deg, emission)


## Bayrak hilali: bayrak YZ düzleminde (X'te ince) durur. Beyaz disk, üstünü bayrak renginde biraz kaydırılmış disk örter;
## iki yüzde de görünür. (TorusMesh kullanılmaz: dümdüz yatan bir halka olarak görünüyordu.)
static func crescent(parent: Node3D, pos: Vector3, r: float, flag_col: Color, thick := 0.04) -> void:
	for sx: float in [1.0, -1.0]:
		var x := sx * (thick * 0.5 + 0.004)
		cyl(parent, r, 0.008, pos + Vector3(x, 0, 0), Color("f4f1ea"), Vector3(0, 0, 90), 16)
		cyl(parent, r * 0.82, 0.01, pos + Vector3(x * 1.3, r * 0.08, -r * 0.32), flag_col, Vector3(0, 0, 90), 16)


## max_width > 0 ise yazı, ölçülen genişliği bu değeri (metre) aşmayacak şekilde küçültülür.
## Dünyadaki tabela ve yazılar Türkçe yazılır; oyun İngilizceyken buradaki karşılıkları görünür.
## (Yunanca, İtalyanca tabelalar ve sayılar olduğu gibi kalır.)
const LABEL_EN := {
	"Kırmızımsı.": "Reddish.",
	"BUGÜN · 7 ATIŞ": "TODAY · 7 SHOTS",
	"ŞU ANKİ NUMARA": "NOW SERVING",
	"KARA SURLARI RESTORASYONU\nMesoteichion'da taşların arasından 573 yıllık bir bant çıktı": "LAND WALLS RESTORATION\n573-year-old tape found between the stones at the Mesoteichion",
	"SAÇAK KAFE · Yağmurda kapımız açık": "EAVES CAFÉ · Open when it rains",
	"SAKABAŞI ÇEŞMESİ\n1453\n'Fesli bir saka yaptırdı' derler": "WATER-BEARER'S FOUNTAIN\n1453\n'Built by a water carrier in a fez,' they say",
	"SAKABAŞI ÇEŞMESİ · 1453": "WATER-BEARER'S FOUNTAIN · 1453",
	"29 MAYIS\n1453": "29 MAY\n1453", "7 DİL · 1 TERCÜMAN": "7 LANGUAGES · 1 INTERPRETER",
	"7/24 · VİDADAN ZAMANA HER ŞEY": "24/7 · EVERYTHING FROM SCREWS TO TIME", "BAŞDENETÇİ": "CHIEF INSPECTOR",
	"DENETÇİ N. ZAMANOĞLU": "INSPECTOR N. ZAMANOĞLU", "DERGÂH-I ÂLÎ": "THE SUBLIME PORTE", "DÖKÜMHANE": "FOUNDRY",
	"DÜNYANIN EN İYİ SİGORTACISI": "WORLD'S BEST INSURANCE AGENT", "FRENK CASUSU": "FRANKISH SPY", "GÜNDEM": "AGENDA",
	"HATIRA GÜLLE": "SOUVENIR CANNONBALL", "Her dönem · Her beden · İade yok": "Every era · Every size · No refunds",
	"HİKMET & NİHAT · ZAMAN TAMİR SERVİSİ": "HİKMET & NİHAT · TIME REPAIR SERVICE", "HİKMET TAMİR": "HİKMET REPAIRS",
	"KOSTÜM DEPOSU": "COSTUME STORAGE", "KURULUŞ BELGESİ": "CHARTER", "Kurucu:": "Founder:", "LEBLEBİ": "ROASTED CHICKPEAS",
	"MÜHÜR ÇANTASI": "SEAL CASE", "NÖBETÇİ HIRDAVAT": "ALL-NIGHT HARDWARE", "OTAĞ →": "IMPERIAL TENT →",
	"PATENT\nBEKLEMEDE": "PATENT\nPENDING", "SAHA ÇIKIŞI": "FIELD EXIT", "SERVİS 14:53": "SHUTTLE 14:53",
	"SIRA: 1453": "QUEUE: 1453", "Size zaman ayırıyoruz": "We make time for you",
	"VERESİYE DEFTERİ 1981'DEN BERİ AÇIKTIR": "TAB OPEN SINCE 1981", "ZAMAN BÜROSU": "TIME BUREAU",
	"ZAMAN BÜROSU\nSAHA KAPISI": "TIME BUREAU\nFIELD GATE", "ZAMAN MAKİNESİ PARÇASI SORMAYINIZ": "DO NOT ASK FOR TIME MACHINE PARTS",
	"ZAMANATÖR 3000": "CHRONO-MATIC 3000", "ZAMANATÖR 3001": "CHRONO-MATIC 3001", "PAZARTESİ TOPLANTISI · Q2 RİSK": "MONDAY MEETING · Q2 RISK",
	"HEDEF YIL": "TARGET YEAR", "GÜÇ": "POWER", "FAZ": "PHASE", "DEVİR": "RPM", "ZAMANATÖR 3000 · MOD. 7": "CHRONO-MATIC 3000 · MOD. 7",
	"YÜKSEK\nGERİLİM": "HIGH\nVOLTAGE", "HİKMET AMCA": "HİKMET", "TARİH": "DATE", "KURUCU": "FOUNDER", "MÖ 776": "776 BC", "MS 79": "AD 79",
	"1453 · Topkapı önü": "1453 · Before the Topkapı Gate", "Otağ-ı Hümayun": "The Imperial Tent", "Hiçbir yıl": "No year at all",
	"DELİL RAFI": "EVIDENCE SHELF", "GÖREVLİ OLMAYAN\nGİREMEZ": "AUTHORISED\nSTAFF ONLY", "Z-0 · TESPİT": "Z-0 · RECORDER",
	"VAKA 1453-T": "CASE 1453-T", "VAKA 1977-T": "CASE 1977-T", "KAPANDI": "CLOSED", "1204-K\nHAÇLILAR": "1204-K\nCRUSADERS",
	"Kuruluş: 1453": "Est. 1453", "Kuruluş 1977": "Est. 1977", "ŞEHNÂME": "SHAHNAMEH", "TEMMUZ": "JULY",
	"YANGIN · KAZA · HAYAT": "FIRE · ACCIDENT · LIFE", "NAKLİYAT · OTOMOBİL": "CARGO · MOTOR", "FERİT BEY · MÜDÜR": "FERİT BEY · MANAGER",
	"Yarınınız emniyette": "Your tomorrow is safe", "YANGINA\nKARŞI\nTEDBİR": "FIRE\nSAFETY\nFIRST",
	"SICAK\nSİMİT": "HOT\nSİMİT", "TOP PARÇALARI": "CANNON PARTS",
	"ΚΑΪΚΙ · KAYIK": "ΚΑΪΚΙ · BOAT", "ΛΟΓΟΘΕΤΗΣ · ΜΙΣΑΦΙΡ ΙΖΝΙ": "ΛΟΓΟΘΕΤΗΣ · VISITOR PERMIT",
}


static func label(parent: Node3D, text: String, pos: Vector3, size := 48, color := Color.WHITE, rot_deg := Vector3.ZERO, max_width := 0.0) -> Label3D:
	if TranslationServer.get_locale().begins_with("en") and LABEL_EN.has(text):
		text = LABEL_EN[text]
	var l := Label3D.new()
	l.text = text
	# Tabela yazısı: kalın yazı tipi (ince harfler uzaktan kayboluyordu), iki kat çözünürlükte çizilir
	# (aynı dünya boyutu, keskin kenar), mipmap'li süzme (uzakta titremez)
	l.font = sign_font()
	l.font_size = size * 2
	l.pixel_size = 0.002
	l.modulate = color
	l.outline_size = 0
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.position = pos
	l.rotation_degrees = rot_deg
	l.double_sided = false
	parent.add_child(l)
	if max_width > 0.0:
		# max_width tabelanın genişliğidir: sığmıyorsa küçült, çok küçük kalıyorsa (tabelada boşlukta
		# kaybolan yazı) tabelayı dolduracak kadar büyüt (en çok 1,5 kat)
		var w := text_width(text, l.font_size, l.pixel_size)
		if w > max_width:
			l.pixel_size *= max_width / w
		elif w < max_width * 0.6 and text.split("\n").size() == 1:
			l.pixel_size *= minf(max_width * 0.8 / maxf(w, 0.001), 1.5)
	return l


## Uzaktaki küçük parçaları çizme, küçük parçalara gölge düşürtme (v0.99.101). Kullanıcı: "gemileri karadan yürütme
## kısmında aşırı kastı, başka yerlerde de". Bölüm 2'de kare başına ~10.900 çizim çağrısı, 8,4 milyon üçgen: sahnenin
## 3.300 küçük parçası (kızak makaraları, askerlerin düğmeleri...) güneş gölgesine de ayrıca çiziliyordu ve hiçbirinde
## görünme mesafesi yoktu. En büyük boyutu `small` altındaki mesh gölge düşürmez ve `small_range` ötesinde çizilmez;
## `mid` altındaki `mid_range` ötesinde çizilmez. Karakterlerin (Person, Soldier, Hikmet) gölgesine dokunmaz (gölgesiz
## karakter havada durur gibi görünür), yalnız uzakta çizilmezler; oyuncuya hiç dokunmaz. Mesafesi önceden ayarlanmış
## mesh'e de dokunmaz. Sahne kurulunca bir kez (Hud).
static func cull_small(root: Node, q := 2) -> int:
	var k := 1.6 if q >= 3 else (1.0 if q >= 1 else 0.75)
	var small := 0.3
	var mid := 1.0
	var small_range := 40.0 * k
	var mid_range := 90.0 * k
	var changed := 0
	var st: Array = [[root, false]]
	while st.size() > 0:
		var e: Array = st.pop_back()
		var n: Node = e[0]
		var ch: bool = e[1]
		if n is CharacterBody3D or n is Camera3D or n.has_meta("no_cull"):
			continue
		if n is Person or n is Soldier or n is Hikmet:
			ch = true
		for c in n.get_children():
			st.append([c, ch])
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or mi.visibility_range_end > 0.0 or not mi.is_inside_tree():
			continue
		var sz := mi.mesh.get_aabb().size * mi.global_transform.basis.get_scale()
		var d := maxf(absf(sz.x), maxf(absf(sz.y), absf(sz.z)))
		if ch:
			# Karakter parçası: gölgesine dokunulmaz; göz, düğme gibi çok küçükler 25 m, gerisi 160 m ötede çizilmez
			# (surlardaki yüzlerce askerin her biri ~35 parça)
			mi.visibility_range_end = (25.0 if d < 0.12 else 160.0) * k
			changed += 1
		elif d < small:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = small_range
			changed += 1
		elif d < mid:
			mi.visibility_range_end = mid_range
			changed += 1
		elif d < 3.0:          # çadır, araba, çit parçası: 200 m ötesi birkaç piksel
			mi.visibility_range_end = 200.0 * k
			changed += 1
		elif d < 8.0:          # ev, kule gövdesi: 400 m (sis ve ufuk silueti zaten daha büyük parçalarla)
			mi.visibility_range_end = 400.0 * k
			changed += 1
	return changed


## Durağan, uzak dekoru tek ağ örgüsünde birleştirir (v0.99.101): Bölüm 2'nin karşı kıyısı (150 ev, surun her 3 m'deki
## dişi, kiliseler, Ayasofya, selviler) ~800 ayrı mesh'ti, her biri ayrı çizim çağrısı. Mesh'ler malzeme ayarlarına göre
## (desen, dış hat, gölge) gruplanır; her parçanın rengi köşe rengine yazılır (grup başına tek malzeme, dış hat korunur).
## Yarı saydam, ışıyan ve gizli mesh'lere dokunmaz. nodes: birleştirilecek düğümler (alt ağaçlarıyla); hepsi `root`
## altında ve ağaçta olmalı. Döndürür: birleştirilen mesh sayısı.
static func bake_static(root: Node3D, nodes: Array) -> int:
	var groups := {}
	var okunan := {}
	var victims: Array = []
	var inv := root.global_transform.affine_inverse()
	var st: Array = nodes.duplicate()
	while st.size() > 0:
		LoadingScreen.nabiz("props_bake")
		var n: Node = st.pop_back()
		# Karakterler (canlandırılır), dönen/hareket eden işaretliler ve çarpışması mesh'in altında olanlar birleşmez
		if n.has_meta("no_bake") or n is Person or n is Soldier or n is Hikmet or n is CharacterBody3D:
			continue
		st.append_array(n.get_children())
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.is_visible_in_tree() or mi.mesh.get_surface_count() != 1 or mi.get_child_count() > 0:
			continue
		var mat := mi.material_override as StandardMaterial3D
		if mat == null:
			mat = mi.get_active_material(0) as StandardMaterial3D      # yüzey üstü malzeme (doygunluk, ton) düşmesin: 2'nin turuncu sandıkları
		if mat == null or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or mat.emission_enabled:
			continue
		# Ahşap damarı parçanın ekseniyle gider: birleşik ağda o eksene en yakın kök ekseni
		var olcek := mat.uv1_scale
		if mat.has_meta("agac"):
			var yon := (inv * mi.global_transform).basis[int(mat.get_meta("agac"))].abs()
			var ek := yon.max_axis_index()
			if ek != int(mat.get_meta("agac")):
				olcek = AGAC_OLCEK[ek]      # malzeme kopyası çıkarılmaz (parça başına ~1 ms): öbeğin kendi kopyası bu ölçeği alır
		var kendi := mat.vertex_color_use_as_albedo and mat.albedo_texture != null and not mat.uv1_world_triplanar      # kiremit çatı, fıçı (ASCI 44)
		var key := "%s|%s|%s|%d|%s|%s|%s" % [mat.albedo_texture, mat.next_pass, olcek, mi.cast_shadow, mat.diffuse_mode, mat.shading_mode, mat.albedo_color if kendi else ""]
		if not groups.has(key):
			var m2 := mat.duplicate() as StandardMaterial3D
			if not kendi:
				m2.albedo_color = Color.WHITE
				if mat.albedo_texture != null and not mat.uv1_triplanar:
					m2.vertex_color_is_srgb = true
			m2.vertex_color_use_as_albedo = true
			m2.uv1_scale = olcek
			groups[key] = [m2, [], mi.cast_shadow, true]
		var xf := inv * mi.global_transform
		if not okunan.has(mi.mesh):      # ekran kartından geri okunur: ortak ağ (aynı kutu, silindir) bir kez
			okunan[mi.mesh] = mi.mesh.surface_get_arrays(0)
		var arr: Array = okunan[mi.mesh]
		var is_ := [xf, arr, mat.albedo_color, kendi, mat.albedo_texture != null and not mat.uv1_triplanar]
		(groups[key][1] as Array).append(is_)
		# Parçalara bölünebilir mi: bütün üyelerin yüzeyi aynı biçimde (normalli; UV hepsinde var ya da hiçbirinde yok)
		var ilk: Array = groups[key][1][0]
		if arr[Mesh.ARRAY_NORMAL] == null or kendi != ilk[3] or is_[4] != ilk[4] or (kendi and arr[Mesh.ARRAY_TEX_UV] == null):
			groups[key][3] = false
		victims.append(mi)
	AgIs.ac()
	for k in groups:
		var g: Array = groups[k]
		var out := MeshInstance3D.new()
		out.name = "Baked"
		LoadingScreen.nabiz("props_bake")
		var koy := func(d: Array) -> void: out.mesh = AgIs.ag(d)
		if g[3]:
			AgIs.ver_parcali(_pisir_bol(g[1]).map(func(p: Array) -> Callable: return _pisir_hizli.bind(p)), koy)
		else:
			AgIs.ver(_pisir_dizi.bind(g[1]), koy)
		out.material_override = g[0]
		out.cast_shadow = g[2]
		# WorldWalk birleşik ağdan çarpışma kurmasın: parçalar tek tek oyun alanının içinde kaldığı için atlanıyordu,
		# birleşince 200 m'yi aşan tek ağ oyun alanında görünmez duvarlar oldu (Bölüm 2: yüzerek kıyıya çıkılamadı)
		out.set_meta("no_walk", true)
		root.add_child(out)
	AgIs.kapat()
	for v in victims:
		(v as Node).get_parent().remove_child(v)
		(v as Node).queue_free()
	return victims.size()


## İşleri köşe sayısı yakın öbeklere böler (sıra korunur)
static func _pisir_bol(isler: Array) -> Array:
	const OBEK := 24000
	var o: Array = [[]]
	var n := 0
	for i: Array in isler:
		var arr: Array = i[1]
		if n > OBEK:
			o.append([])
			n = 0
		(o[-1] as Array).append(i)
		n += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if arr[Mesh.ARRAY_INDEX] != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return o


## _pisir_dizi'nin aynısı, yüzeyleri aynı biçimde olan öbek için: köşe başına bir hesap, dizinleri açmayı motor yapar
static func _pisir_hizli(isler: Array) -> Array:
	var o: Array = []
	o.resize(Mesh.ARRAY_MAX)
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var U := PackedVector2Array()
	var uvli: bool = isler[0][3] or isler[0][4]
	for i: Array in isler:
		var xf: Transform3D = i[0]
		var arr: Array = i[1]
		var boya: Color = i[2]
		var kendi: bool = i[3]
		var d: Array = []
		d.resize(Mesh.ARRAY_MAX)
		d[Mesh.ARRAY_VERTEX] = xf * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var nb := xf.basis.inverse().transposed()
		var n := (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()      # kopya şart: aynı ağı kullanan parçalar (öteki iş parçacıkları da) bu diziyi okuyor
		for j in n.size():
			n[j] = (nb * n[j]).normalized()
		d[Mesh.ARRAY_NORMAL] = n
		var c := PackedColorArray()
		if arr[Mesh.ARRAY_COLOR] == null:
			c.resize(n.size())
			c.fill(Color.WHITE if kendi else boya * Color.WHITE)
		else:
			c = arr[Mesh.ARRAY_COLOR]
			if not kendi:
				c = c.duplicate()
				for j in c.size():
					c[j] = boya * c[j]
		d[Mesh.ARRAY_COLOR] = c
		if uvli:
			var u := PackedVector2Array()
			if arr[Mesh.ARRAY_TEX_UV] == null:
				u.resize(n.size())
			else:
				u = arr[Mesh.ARRAY_TEX_UV]
			d[Mesh.ARRAY_TEX_UV] = u
		if arr[Mesh.ARRAY_INDEX] != null and not (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			d[Mesh.ARRAY_INDEX] = arr[Mesh.ARRAY_INDEX]
			var st := SurfaceTool.new()
			st.create_from_arrays(d)
			st.deindex()
			d = st.commit_to_arrays()
		V.append_array(d[Mesh.ARRAY_VERTEX])
		N.append_array(d[Mesh.ARRAY_NORMAL])
		C.append_array(d[Mesh.ARRAY_COLOR])
		if uvli:
			U.append_array(d[Mesh.ARRAY_TEX_UV])
	o[Mesh.ARRAY_VERTEX] = V
	o[Mesh.ARRAY_NORMAL] = N
	o[Mesh.ARRAY_COLOR] = C
	if uvli:
		o[Mesh.ARRAY_TEX_UV] = U
	return o


## bake_static'in bir grubu (saf hesap: iş parçacığında örülür). isler: [dönüşüm, yüzey dizileri, boya, kendi rengi mi, UV gerekir mi]
static func _pisir_dizi(isler: Array) -> Array:
	var s2 := SurfaceTool.new()
	s2.begin(Mesh.PRIMITIVE_TRIANGLES)
	for o: Array in isler:
		var xf: Transform3D = o[0]
		var arr: Array = o[1]
		var boya: Color = o[2]
		var kendi: bool = o[3]
		var uvli: bool = o[4]
		var verts: PackedVector3Array = xf * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var nb := xf.basis.inverse().transposed()
		var bos := PackedVector3Array()
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else bos
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var sirali := idx.size() > 0
		var nn := norms.size()
		var nc := cols.size()
		var nu := uvs.size()
		for j in (idx.size() if sirali else verts.size()):
			var i := idx[j] if sirali else j
			if kendi:
				s2.set_color(cols[i] if nc > i else Color.WHITE)
				if nu > i:
					s2.set_uv(uvs[i])
			else:
				s2.set_color(boya * (cols[i] if nc > i else Color.WHITE))
				# Dokulu model (sandık, kova, testi): UV düşünce bütün yüzey tek pikselin rengini alıyordu (2'de mor sandıklar)
				if uvli:
					s2.set_uv(uvs[i] if nu > i else Vector2.ZERO)
			if nn > i:
				s2.set_normal((nb * norms[i]).normalized())
			s2.add_vertex(verts[i])
	return s2.commit_to_arrays()


static var _sign_font: Font


static func sign_font() -> Font:
	if _sign_font == null:
		# Kalın slab (Alfa Slab One): uzaktan okunur. Yunanca harfler ve oklar onda yok: yedek yazı tipleri
		if ResourceLoader.exists("res://assets/fonts/title.ttf"):
			var f: Font = (load("res://assets/fonts/title.ttf") as Font).duplicate()
			var fb: Array[Font] = []
			if ResourceLoader.exists("res://assets/fonts/ui_bold.ttf"):
				fb.append(load("res://assets/fonts/ui_bold.ttf"))
			fb.append(ThemeDB.fallback_font)
			f.fallbacks = fb
			_sign_font = f
		else:
			_sign_font = ThemeDB.fallback_font
	return _sign_font


## Label3D yazısının dünya birimindeki genişliği (varsayılan font ile ölçülür).
static func text_width(text: String, size: int, pixel_size: float) -> float:
	var font := sign_font()
	var widest := 0.0
	for line in text.split("\n"):
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	return widest * pixel_size


## Duvar, zemin gibi çarpışmalı statik kutu.
## Görünmez örtücü (occlusion culling): arkasında tamamen kalan nesneler çizilmez. Kutu her yandan inset kadar
## küçültülür: yüzeye yaslı (meşale, merdiven, üstte duran asker) hiçbir şey yanlışlıkla gizlenmesin. Kalın, büyük
## duvarlar için (surlar); ince ya da delikli yapılarda kullanılmaz.
static func occluder(parent: Node3D, size: Vector3, pos: Vector3, inset := 0.35) -> OccluderInstance3D:
	var s := size - Vector3.ONE * inset * 2.0
	if s.x <= 0.2 or s.y <= 0.2 or s.z <= 0.2:
		return null
	var o := OccluderInstance3D.new()
	var b := BoxOccluder3D.new()
	b.size = s
	o.occluder = b
	o.position = pos
	parent.add_child(o)
	return o


static func solid(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot_deg := Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees = rot_deg
	parent.add_child(body)
	box(body, size, Vector3.ZERO, color)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	return body


static var _kabuk_nokta := {}      # make_solid: [ağın kimliği, yüzey sayısı] → kabuk noktaları


## Görünen bir parçayı olduğu gibi katı yapar: ağın dışbükey kabuğu (dönüşü ve eşit olmayan ölçeği dahil) aynı
## ebeveyne çarpışma gövdesi olarak eklenir (silindir sütun, eğik kapı kanadı, basık basamak). shrink < 1 kabuğu
## yatayda daraltır (yuvarlak nesnenin kenarında görünmez duvar olmasın).
static func make_solid(mi: MeshInstance3D, shrink := 1.0) -> StaticBody3D:
	var parent := mi.get_parent() as Node3D
	var kim := [mi.mesh.get_instance_id(), mi.mesh.get_surface_count()]      # ortak ağın (silindir, küre) kabuğu bir kez çıkarılır
	if not _kabuk_nokta.has(kim):
		_kabuk_nokta[kim] = (mi.mesh.create_convex_shape(true, false) as ConvexPolygonShape3D).points
	var c := mi.mesh.get_aabb().get_center()
	var pts := PackedVector3Array()
	for p: Vector3 in _kabuk_nokta[kim]:
		var q := p if shrink == 1.0 else Vector3(c.x + (p.x - c.x) * shrink, p.y, c.z + (p.z - c.z) * shrink)
		pts.append(mi.transform * q)
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	body.set_meta("esya", mi.get_instance_id())      # görünen eşyanın çarpışması (Stage._dolas): kendi ağı yok, eşya yanında
	parent.add_child(body)
	return body


## Kutu gövdenin katısını elips izli dik kabuklarla değiştirir (kubbe, kule, yuvarlak çatı): boş köşelerde görünmez duvar kalmaz.
## elipsler: [[orta (govde.position ile aynı çerçevede), x yarıçapı, z yarıçapı], …]; y0..y1: katının altı ve üstü; x_en_az: soldan kesim
static func elips_kati(govde: StaticBody3D, elipsler: Array, y0: float, y1: float, x_en_az := -INF) -> void:
	for c in govde.get_children():
		if c is CollisionShape3D:
			(c as CollisionShape3D).disabled = true
	for e: Array in elipsler:
		var pts := PackedVector3Array()
		for i in 24:
			var o := TAU * i / 24.0
			var p: Vector3 = (e[0] as Vector3) + Vector3(cos(o) * float(e[1]), 0, sin(o) * float(e[2]))
			for y: float in [y0, y1]:
				pts.append(Vector3(maxf(p.x, x_en_az), y, p.z) - govde.position)
		var kab := ConvexPolygonShape3D.new()
		kab.points = pts
		var cs := CollisionShape3D.new()
		cs.shape = kab
		govde.add_child(cs)


## .glb dekor modelini (Props.model) katı yapar: görünmez kutu, modelin sınır kutusu kadar; yatayda shrink ile
## daraltılır (fıçı, kazan gibi yuvarlak nesnelerin köşesinde görünmez duvar olmasın).
static func solid_model(inst: Node3D, shrink := 0.85) -> StaticBody3D:
	if inst == null:
		return null
	var ab := AABB()
	var first := true
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var xf := Transform3D()
		var q: Node = mi
		while q != null and q != inst:
			if q is Node3D:
				xf = (q as Node3D).transform * xf
			q = q.get_parent()
		var b := xf * mi.get_aabb()
		ab = b if first else ab.merge(b)
		first = false
	if first:
		return null
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(ab.size.x * shrink, ab.size.y, ab.size.z * shrink)
	cs.shape = bs
	cs.position = ab.get_center()
	body.add_child(cs)
	body.set_meta("no_climb", true)
	body.set_meta("esya", inst.get_instance_id())
	inst.add_child(body)
	return body


## Oyuncunun bakıp E ile etkileşebileceği bir alan (çarpışma katmanı 2).
static func interactable(parent: Node3D, id: String, size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Interact_" + id
	body.add_to_group("interact_govde")      # HIZ 44: Person._crowd_talk sahneyi taramasın
	body.collision_layer = 2
	body.collision_mask = 0
	body.position = pos
	body.set_meta("interact_id", id)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	parent.add_child(body)
	if id.begins_with("mg:") or id.begins_with("yi:"):      # yan oyun: eli doluya, kovalanana, süreli iştekine açılmaz
		load("res://scripts/acikdunya/yan_is_kapi.gd").kur(body)
	return body


## Kişinin üstündeki ya da dibindeki kutu KONUŞMA değil İŞ ise (al, ver, kaldır, taşı, sar, çöz, yardım et): söz sürerken de E işi
## yapar, istemi görünür, söz tıkla geçer (soran: TusSahibi). Düz `interactable` kişide konuşma sayılır: söz sürerken istemi
## saklanır, E sözü geçer (41o'da "Tahta kılıcını al" derken E dersi kesiyor, kılıç gelmiyordu).
## Aynı kutu bazen iş bazen konuşmaysa `kosul` verilir: doğru döndüğü sürece iştir.
##   Props.is_kutusu(kisi, "kova", Vector3(1, 2, 1), Vector3(0, 1, 0))
##   Props.is_kutusu(cavus, "cavus", boy, yer, func() -> bool: return phase == "al")
static func is_kutusu(parent: Node3D, id: String, size: Vector3, pos: Vector3, kosul := Callable()) -> StaticBody3D:
	return is_yap(interactable(parent, id, size, pos), kosul)


## Hakkı ya da eşyası SINIRLI iş (39o'da tezkire göstermek, leblebi vermek): konuşmayı E ile geçen oyuncu alışkanlıkla hakkını
## yakmasın. `kisi`nin kendi sözü sürerken konuşma sayılır (istem saklı, E sözü geçer), sözü bitince iştir; başkasının sözü (telsiz)
## engel olmaz.
##   Props.is_kutusu(kisi, "ver", boy, yer, Props.sinirli_is(kisi))
static func sinirli_is(kisi: Node3D, kosul := Callable()) -> Callable:
	return func() -> bool:
		if not is_instance_valid(kisi) or not kisi.is_inside_tree() or (kosul.is_valid() and not bool(kosul.call())):
			return false
		var hud := kisi.get_tree().get_first_node_in_group("hud") as Hud
		return hud == null or not hud.tus.sozu_suruyor(kisi)


## Kurulmuş kutuyu iş kutusu yapar
static func is_yap(kutu: StaticBody3D, kosul := Callable()) -> StaticBody3D:
	kutu.set_meta("is_kutusu", kosul if kosul.is_valid() else true)
	return kutu


## Kutu şu an iş mi
static func is_mi(kutu: Object) -> bool:
	var v: Variant = kutu.get_meta("is_kutusu", false)
	if v is Callable:
		return (v as Callable).is_valid() and bool((v as Callable).call())
	return bool(v)


## Kimi'nin .glb dekor modeli (assets/models/NAME.glb): malzemeleri oyunun toon + kontur üslubuna çevrilir.
## Dosya yoksa null döner; çağıran yine de çalışır.
static func model(parent: Node3D, name: String, pos: Vector3, rot_y := 0.0, scale := 1.0) -> Node3D:
	if name == "barrel" and GModel.acik():
		# Eski fıçı on köşeli, pembe kapaklı bir silindirdi: çemberli ağaç fıçı modeli (aynı ölçü)
		var f: Node3D = load("res://scripts/level/mutfak.gd").esya(parent, "esya_fici", pos, Vector3(0.82, 0.95, 0.82) * scale, rot_y)
		if f != null:
			return f
	var path := "res://assets/models/%s.glb" % name
	if not GModel.dosya_var(path):
		return null
	var inst := SahneAc.ornek(path)
	inst.position = pos
	inst.rotation_degrees.y = rot_y
	inst.scale = Vector3.ONE * scale
	parent.add_child(inst)
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i) as BaseMaterial3D
			if src == null:
				mi.set_surface_override_material(i, mat(Color("8a8a8a")))
				continue
			var m := src.duplicate() as BaseMaterial3D
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			m.specular_mode = BaseMaterial3D.SPECULAR_TOON
			m.roughness = 0.9
			m.metallic = 0.0
			if outlines and not m.emission_enabled:
				m.next_pass = _outline_mat()
			mi.set_surface_override_material(i, m)
	return inst


## Oyuncu girince bir kez çağrılan görünmez alan (tırmanış tepeleri gibi).
static func trigger(parent: Node3D, pos: Vector3, size: Vector3, callback: Callable) -> Area3D:
	var a := Area3D.new()
	a.position = pos
	a.collision_mask = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	a.add_child(cs)
	parent.add_child(a)
	var fired := [false]
	a.body_entered.connect(func(b: Node3D):
		if not fired[0] and b is Player:
			fired[0] = true
			callback.call())
	return a


## Eğimli yürünebilir rampa: a'dan b'ye (parent'ın yereli, yüzey ortası), genişlik w. Dünya koordinatı sanılıyordu: yeri kaymış
## bir düğümün rampası sahnenin ortasına kuruluyordu (38o'da kapının ardındaki sokağın basamakları denizin içindeydi)
static func ramp(parent: Node3D, a: Vector3, b: Vector3, w: float, color: Color) -> StaticBody3D:
	var mid := (a + b) * 0.5
	var body := solid(parent, Vector3(w, 0.2, a.distance_to(b) + 0.1), mid - Vector3(0, 0.1, 0), color)
	body.transform = Transform3D(Basis.looking_at(b - a, Vector3.UP), mid - Vector3(0, 0.1, 0))
	# Dönüş fizik sunucusuna hemen işlensin: dönüşüm bildirimi kare sonunda gelir; o kareye kadar rampa düz bir
	# kutu (üstü rampanın ortasının yüksekliğinde) sanılıyordu
	if body.is_inside_tree():
		PhysicsServer3D.body_set_state(body.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, body.global_transform)
	return body
