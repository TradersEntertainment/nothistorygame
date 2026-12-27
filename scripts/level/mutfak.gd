extends RefCounted
## ASCI 44: ordugâh mutfağının (ve ordugâh tabelalarıyla çitinin) parçaları. class_name YOK: preload ile kullanılır.
## Eskisi kutu ve prizma tente, köşeli dokusuz fıçı ve çuval, düz levha tabela, kutu kümes ve çıta çitti (KUTU YASAĞI;
## sahibi: "aşçı sahnesinin görüntüsü kötü"). Burada: dikişli sarkan branda, dokulu ağaç direkler, gergi ipleri, hazır
## dokulu modeller (GModel, EsyaModel) ve köşe boyalı ekmek, soğan, lahana, şalgam (hepsi 1453'te var; patates, domates,
## mısır yok). GDERI_MUTFAK0=1: eskisi (CampDay'in kendi yolu).

const DUZ := [Vector3(1, 0, 0), Vector3(0, 1, 0)]
const YATIK := [Vector3(1, 0, 0), Vector3(0, 0, -1)]      # dik modellenmiş kâğıt, kart: yazısı yukarı yere serilir

static var _bez: Texture2D
static var _bez_mat := {}


static func acik() -> bool:
	return GModel.acik() and not OS.has_environment("GDERI_MUTFAK0")


## Eşya modeli: tabanı pos'ta, boy (m) kutusuna oturur. opts: EsyaModel.kur'unkiler
static func esya(parent: Node3D, ad: String, pos: Vector3, boy: Vector3, yaw := 0.0, opts := {}) -> Node3D:
	if not EsyaModel.var_mi(ad):
		return null
	var o := {"e": DUZ, "k": Vector3(1, 1, 1)}
	if opts.has("ana"):
		o.erase("e")
	o.merge(opts, true)
	var n := EsyaModel.kur(ad, AABB(Vector3(-boy.x * 0.5, 0, -boy.z * 0.5), boy), o)
	parent.add_child(n)
	n.position = pos
	n.rotation_degrees = opts.get("egim", Vector3.ZERO) + Vector3(0, yaw, 0)
	return n


## Ağzı açık su fıçısı (ASCI 44: on kenarlı düz silindir + mavi diskti): çemberli, karınlı fıçı, ağzında su. Çarpışması kendinden.
static func su_ficisi(parent: Node3D, pos: Vector3, r := 0.48, h := 1.02) -> void:
	kati(parent, Vector3(r * 1.7, h, r * 1.7), pos + Vector3(0, h * 0.5, 0))
	var mi := MeshInstance3D.new()
	mi.name = "Su_Ficisi"
	mi.mesh = Props.fici_ag(r, h, Color("6f5034"))
	mi.material_override = Props.fici_mat()
	mi.position = pos + Vector3(0, h * 0.5, 0)
	parent.add_child(mi)
	fici_suyu(parent, pos + Vector3(0, h - 0.02, 0), r * 0.86)


## Fıçının suyu: koyu, kıpırtılı yüz; ağzın gölgesi kenarda koyulaşır, güneş yanında derinleşir (düz yeşil bir daireydi; 29'da denendi)
static func fici_suyu(parent: Node3D, p: Vector3, r: float) -> MeshInstance3D:
	const S := 28
	const YOL := [0.0, 0.45, 0.7, 0.88, 1.0]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for h in YOL.size():
		for k in S + 1:
			var a := TAU * k / S
			var golge := smoothstep(0.35, 1.0, float(YOL[h])) * (0.62 + 0.3 * cos(a - 0.7))
			st.set_color(Color("3f5a5c").lerp(Color("0b1112"), clampf(golge, 0.0, 1.0)))
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(cos(a), sin(a)) * r * float(YOL[h]) * 1.6)
			st.add_vertex(Vector3(cos(a), 0, sin(a)) * r * float(YOL[h]))
	for h in YOL.size() - 1:
		for k in S:
			var q := h * (S + 1) + k
			for i: int in [q, q + S + 1, q + 1, q + 1, q + S + 1, q + S + 2]:
				st.add_index(i)
	st.generate_tangents()
	if _su_mat == null:
		var nz := FastNoiseLite.new()
		nz.frequency = 0.035
		nz.fractal_octaves = 2
		var doku := NoiseTexture2D.new()
		doku.width = 128
		doku.height = 128
		doku.seamless = true
		doku.as_normal_map = true
		doku.bump_strength = 5.0
		doku.noise = nz
		_su_mat = StandardMaterial3D.new()
		_su_mat.vertex_color_use_as_albedo = true
		_su_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_su_mat.roughness = 0.14
		_su_mat.metallic_specular = 0.45
		_su_mat.normal_enabled = true
		_su_mat.normal_scale = 0.5
		_su_mat.normal_texture = doku
	var su := MeshInstance3D.new()
	su.name = "Su"
	su.mesh = st.commit()
	su.material_override = _su_mat.duplicate()
	su.position = p
	su.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(su)
	var kipir := func() -> void:
		su.create_tween().set_loops().tween_property(su.material_override, "uv1_offset", Vector3(1, 1, 0), 14.0).from(Vector3.ZERO)
	if su.is_inside_tree():
		kipir.call()
	else:
		su.tree_entered.connect(kipir, CONNECT_ONE_SHOT)
	return su


static var _su_mat: StandardMaterial3D


## Çemberli ağaç kova/tekne, içi dolu (harç, kireç, kum): su_ficisi'nin çarpışmasız ve küçük hâli
static func kova(parent: Node3D, pos: Vector3, r: float, h: float, dolgu: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Kova"
	mi.mesh = Props.fici_ag(r, h, Color("6f5034"))
	mi.material_override = Props.fici_mat()
	mi.position = pos + Vector3(0, h * 0.5, 0)
	parent.add_child(mi)
	preload("res://scripts/level/moloz.gd").dolgu(parent, pos + Vector3(0, h - 0.07, 0), r * 0.84, 0.05, dolgu, 0)


## Tekerlekli kuşatma perdesi (mantlet): boyları ayrı dik kalaslar, arkada iki kuşak, kızak kirişleri, çapraz payandalar, kütük
## tekerler. Önü −z, arkası +z; m'nin yerelinde y 0 = zemin. delik: atış mazgallı (iki kalas ortadan kesik). Çarpışması çağıranın.
static func manto(m: Node3D, w := 2.4, h := 2.0, delik := false, tohum := 1) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 7100 + tohum
	var ks: Array = []
	var n := int(round(w / 0.3))
	var pw := w / n
	for k in n:
		var x := -w * 0.5 + (k + 0.5) * pw
		var hk := h + rn.randf_range(-0.05, 0.1)
		var c := Color("6a4a2c").darkened(rn.randf() * 0.16).lightened(rn.randf() * 0.05)
		var eg := Vector3(0, 0, rn.randf_range(-0.5, 0.5))
		if delik and (k == 1 or k == n - 2):
			ks.append([kalas_xf(Vector3(pw * 0.965, 1.28, 0.07), Vector3(x, 0.2 + 0.64, 0), eg), c])
			ks.append([kalas_xf(Vector3(pw * 0.965, hk - 1.48, 0.07), Vector3(x, 0.2 + 1.48 + (hk - 1.48) * 0.5, 0), eg), c])
		else:
			ks.append([kalas_xf(Vector3(pw * 0.965, hk, 0.07), Vector3(x, 0.2 + hk * 0.5, 0), eg), c])
	for y: float in [0.55, 0.2 + h * 0.86]:
		ks.append([kalas_xf(Vector3(w * 1.03, 0.15, 0.07), Vector3(0, y, 0.07)), Color("553c26")])
	kalaslar(m, ks)
	var ds: Array = []
	for s: float in [-1.0, 1.0]:
		var x := s * (w * 0.5 - 0.2)
		ds.append([Vector3(x, 0.3, -0.12), Vector3(x, 0.3, 1.0), 0.05])
		ds.append([Vector3(x, 0.32, 0.92), Vector3(x, 0.2 + h * 0.84, 0.1), 0.042])
		ds.append([Vector3(s * (w * 0.5 + 0.02), 0.24, 0.55), Vector3(s * (w * 0.5 + 0.12), 0.24, 0.55), 0.24])      # kütük teker
	ds.append([Vector3(-w * 0.5 - 0.17, 0.24, 0.55), Vector3(w * 0.5 + 0.17, 0.24, 0.55), 0.038])
	direkler(m, ds, Color("5e452e"), 40 + tohum)


## Toprak dolu hasır küfe: ağzına dek toprak (ASCI 44: toprak kulpun üstünde küp küp asılı duruyordu; küfe boş görünüyordu).
## boy: küfenin kulpuyla ölçüsü; ağız boyun %58'inde. col: içindekinin rengi (kum da olur)
static func toprak_kufe(parent: Node3D, pos: Vector3, boy := Vector3(0.62, 0.5, 0.62), yaw := 0.0, col := Color("5a4630"), tohum := 3) -> void:
	if esya(parent, "esya_sepet", pos, boy, yaw) == null:
		Props.cyl(parent, boy.x * 0.42, boy.y * 0.6, pos + Vector3(0, boy.y * 0.3, 0), Color("8a6a3a"), Vector3.ZERO, 14, boy.x * 0.46)
	preload("res://scripts/level/moloz.gd").dolgu(parent, pos + Vector3(0, boy.y * 0.5, 0), boy.x * 0.43, boy.y * 0.12, col, 14, tohum)


## Görünmez katı kutu (modelin çarpışması)
static func kati(parent: Node3D, boy: Vector3, merkez: Vector3, yaw := 0.0) -> StaticBody3D:
	var b := Props.solid(parent, boy, merkez, Color.WHITE)
	b.get_child(0).visible = false
	b.rotation_degrees.y = yaw
	b.set_meta("no_climb", true)
	return b


## Yerden gelen çeşit (0–3): aynı model yan yana gelince boyu, rengi ve eskiliği ayrılır (oylama: "fıçılar ve sandıklar aynı kopya")
static func _cesit(p: Vector3) -> int:
	return absi(roundi(p.x * 7.0) * 3 + roundi(p.z * 5.0)) % 4


## Tahta sandık (düz kutu yerine; demir köşebentli model). pos: tabanın ortası, boy: ölçü (m). Döner: kapağının yüksekliği (üstüne
## konacak eşya buradan başlar). yigin: üstüne sandık binecek sıra; boyları oynamaz, hepsi tam boy.y (üstteki havada ya da
## alttakine gömülü kalıyordu)
static func sandik(parent: Node3D, pos: Vector3, boy: Vector3, yaw := 0.0, renk := Color(0.8, 0.7, 0.58), yigin := false) -> float:
	var c := _cesit(pos)
	var h := boy.y * (1.0 if yigin else ([1.0, 0.9, 1.08, 0.95][c] as float))
	if esya(parent, "seri/sandik", pos, Vector3(boy.x, h, boy.z * ([1.0, 1.06, 0.94, 0.9][c] as float)), yaw, {"doygunluk": [0.3, 0.12, 0.42, 0.2][c],
			"ton": renk * ([Color(1, 1, 1), Color(0.78, 0.8, 0.8), Color(1.08, 0.94, 0.8), Color(0.66, 0.6, 0.55)][c] as Color)}) == null:
		h = boy.y
		Props.box(parent, boy, pos + Vector3(0, boy.y * 0.5, 0), Color("6a4a2c"), Vector3(0, yaw, 0))
	kati(parent, Vector3(boy.x, h, boy.z), pos + Vector3(0, h * 0.5, 0), yaw)
	return pos.y + h


## Ağzı bağlı çuval / bohça (düz top yerine). pos: taban, boy: ölçü (m)
static func cuval(parent: Node3D, pos: Vector3, boy: Vector3, yaw := 0.0, renk := Color(0.95, 0.88, 0.74)) -> void:
	var ic: Color = [Color("c79a55"), Color("d8c79c"), Color("a8743a"), Color("c79a55")][_cesit(pos)]      # buğday, pirinç, mercimek
	if esya(parent, "esya_barut_torbasi", pos, boy, yaw, {"doygunluk": 0.45, "ton": renk, "ic": ic}) == null:
		Props.ball(parent, boy.x * 0.5, pos + Vector3(0, boy.y * 0.5, 0), Color("b8a27a"), Vector3(1.0, boy.y / boy.x, 1.0), 9)
	kati(parent, Vector3(boy.x * 0.8, boy.y, boy.z * 0.8), pos + Vector3(0, boy.y * 0.5, 0), yaw)


static func fici(parent: Node3D, pos: Vector3, yaw := 0.0, k := 1.0) -> void:
	var c := _cesit(pos)
	esya(parent, "esya_fici", pos, Vector3(0.7, 0.95, 0.7) * k * ([Vector3(1, 1, 1), Vector3(0.9, 1.05, 0.9), Vector3(1.04, 0.86, 1.04), Vector3(0.86, 0.92, 0.86)][c] as Vector3), yaw + c * 47.0,
		{"doygunluk": [1.0, 0.45, 0.8, 0.6][c], "ton": [Color(1, 1, 1), Color(0.86, 0.86, 0.84), Color(1.05, 0.88, 0.72), Color(0.62, 0.56, 0.5)][c]})
	kati(parent, Vector3(0.6, 0.95, 0.6) * k, pos + Vector3(0, 0.475 * k, 0), yaw)


## Tek ağın çok kopyası. xf: birim kutudan (−0,5…0,5; boyu Y'de) yere
static func coklu(parent: Node3D, ad: String, xf: Array, opts := {}) -> void:
	if xf.is_empty() or not EsyaModel.var_mi(ad):
		return
	var o := {"k": Vector3(1, 1, 1)}      # opts.duz: modelin eksenleri olduğu gibi; yoksa uzun ekseni Y'ye
	if opts.get("duz", false):
		o["e"] = DUZ
	else:
		o["ana"] = "y"
	o.merge(opts)
	o.erase("duz")
	var n := EsyaModel.kur(ad, AABB(Vector3.ONE * -0.5, Vector3.ONE), o)
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var t := Transform3D.IDENTITY
		var q: Node = mi
		while q != null and q != n:
			t = (q as Node3D).transform * t
			q = q.get_parent()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mi.mesh
		mm.instance_count = xf.size()
		for i in xf.size():
			mm.set_instance_transform(i, (xf[i] as Transform3D) * t)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mi.material_override if mi.material_override else mi.get_active_material(0)
		parent.add_child(mmi)
	n.free()


## a'dan b'ye uzanan, r yarıçaplı direğin birim kutu dönüşümü (coklu için)
static func direk(a: Vector3, b: Vector3, r: float, don := 0.0) -> Transform3D:
	var y := b - a
	var h := y.length()
	y /= h
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.UP).normalized()
	var z := x.cross(y)
	return Transform3D(Basis(x, y, z) * Basis(Vector3.UP, don) * Basis.from_scale(Vector3(r * 2.0, h, r * 2.0)), (a + b) * 0.5)


static var _damar: Texture2D
static var _damar_mat: StandardMaterial3D


## Boyuna lifli ağaç: lifler, uçlara doğru kaybolan çatlaklar, lifin çevresinden dolandığı budaklar. (Çatlaklar gürültünün eş yükselti
## çizgisiydi: direkte harita kıyısı gibi dolanan ince siyah çizgiler ve bulutlu lekeler görünüyordu)
static func _damar_doku() -> Image:
	const W := 256
	const H := 512
	var nz := FastNoiseLite.new()
	nz.seed = 88
	nz.fractal_octaves = 4
	nz.frequency = 0.03
	var kaba := nz.get_seamless_image(W, 8)       # geniş kuşaklar
	nz.seed = 31
	nz.frequency = 0.16
	var lif := nz.get_seamless_image(W, 16)       # ince lifler
	var veri: Array = []
	for im: Image in [kaba, lif]:      # boyuna uzat; üstüne ve altına karşı uçtan birer satır eklenir (dikişte yatay çizgi olmasın)
		im.convert(Image.FORMAT_L8)
		var s := im.get_height()
		var g := Image.create(W, s + 2, false, Image.FORMAT_L8)
		g.blit_rect(im, Rect2i(0, s - 1, W, 1), Vector2i(0, 0))
		g.blit_rect(im, Rect2i(0, 0, W, s), Vector2i(0, 1))
		g.blit_rect(im, Rect2i(0, 0, W, 1), Vector2i(0, s + 1))
		g.resize(W, H / s * (s + 2), Image.INTERPOLATE_CUBIC)
		veri.append(g.get_region(Rect2i(0, H / s, W, H)).get_data())
	var a: PackedByteArray = veri[0]
	var b: PackedByteArray = veri[1]
	for i in a.size():
		a[i] = 184 + ((int(a[i]) - 128) * 3 + (int(b[i]) - 128) * 4) / 11
	var rn := RandomNumberGenerator.new()
	rn.seed = 1453
	# Çatlaklar: boyuna, incecik, uçlara doğru kaybolur
	for k in 30:
		var u0 := rn.randf() * W
		var v0 := rn.randi() % H
		var boy := rn.randi_range(40, 230)
		var koyu := rn.randf_range(22.0, 62.0)
		var f := rn.randf() * TAU
		for j in boy:
			var t := float(j) / boy
			var u := u0 + 1.6 * sin(t * 4.0 + f) + 0.7 * sin(t * 13.0 + f * 2.0)
			var y := ((v0 + j) % H) * W
			var d := koyu * sin(t * PI)
			var ui := floori(u)
			var fr := u - ui
			var p := y + posmod(ui, W)
			var q := y + posmod(ui + 1, W)
			a[p] = maxi(int(a[p]) - int(d * (1.0 - fr)), 0)
			a[q] = maxi(int(a[q]) - int(d * fr), 0)
			var r := y + posmod(ui + 2, W)
			a[r] = mini(int(a[r]) + int(d * 0.22), 255)      # çatlağın aydınlık dudağı
	# Budaklar: lif çevresinden dolanır, ortası halkalı koyu göz
	var asil := a.duplicate()
	for bd: Array in [[38, 70, 7.0], [150, 205, 9.0], [92, 330, 6.0], [214, 440, 8.0]]:
		var R: float = bd[2]
		for dv in range(-64, 65):
			for du in range(-34, 35):
				var e := sqrt(du * du + dv * dv * 0.3)
				var g := exp(-(du * du) / (R * R * 3.2) - (dv * dv) / (R * R * 13.0))
				var y := posmod(int(bd[1]) + dv, H) * W
				var kay := du * (1.0 - 0.78 * g)
				var ki := floori(kay)
				var fr := kay - ki
				var v := lerpf(asil[y + posmod(int(bd[0]) + ki, W)], asil[y + posmod(int(bd[0]) + ki + 1, W)], fr) - 16.0 * g
				if e < R:
					var ic := 128.0 + 13.0 * cos(e * 2.1) - 34.0 * (1.0 - e / R)
					v = lerpf(ic, v, smoothstep(R * 0.72, R, e))
					v -= 22.0 * exp(-pow(e - R * 0.86, 2.0) * 0.9)
				a[y + posmod(int(bd[0]) + du, W)] = clampi(int(v), 0, 255)
	return Image.create_from_data(W, H, false, Image.FORMAT_L8, a)


## Ağaç damarı (boyuna çizgiler)
static func damar_mat() -> StandardMaterial3D:
	if _damar_mat:
		return _damar_mat
	var im := _damar_doku()
	im.generate_mipmaps()
	_damar = ImageTexture.create_from_image(im)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _damar
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	_damar_mat = m
	return m


## Kesik ağzın dokusu: lifler merkezin çevresinde döner, yıl halkası olur (düz okununca kesitte sünen dikey çizgiler vardı).
## an: açı, r: merkezden uzaklık (m); v açıyla gidip geri gelir, dikişte kırılmaz
static func _alin_uv(an: float, r: float, kay: float) -> Vector2:
	return Vector2(r / 0.42 + kay, absf(an / PI - 1.0) * 0.1 + kay * 0.37)


## Yontulmuş ağaç direkler, tek ağ. liste: [[a, b, yarıçap], …] (parent'ın yerelinde); hafif eğri, budaklı, uçları kesik.
## Dördüncü değer: b ucunda baltayla yontulmuş sivrinin boyu (kazık çit); beşinci: bu direğin rengi (null: renk); altıncı true:
## gemi direği (a güvertede: ziftli dip, ip sargıları, ip aşınması, koçboynuzu)
static func direkler(parent: Node3D, liste: Array, renk := Color("8a6844"), tohum := 1) -> MeshInstance3D:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_direk_or(st, liste, 0, liste.size(), renk, rn)
	var mi := MeshInstance3D.new()
	mi.name = "Direkler"
	mi.set_meta("birlesik", true)
	mi.mesh = st.commit()
	mi.material_override = damar_mat()
	mi.set_meta("no_bake", true)
	parent.add_child(mi)
	return mi


## Aynı direkler parça parça (uzun liste; iş parçacığında da olur): [bas, son) arasının ağ dizileri. rn parçalar arasında kaldığı
## yerden sürer: parçaların toplamı direkler() ile birebir aynıdır
static func direk_dizileri(liste: Array, bas: int, son: int, renk: Color, rn: RandomNumberGenerator) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_direk_or(st, liste, bas, son, renk, rn)
	return st.commit_to_arrays()


static func _direk_or(st: SurfaceTool, liste: Array, bas: int, son: int, renk: Color, rn: RandomNumberGenerator) -> void:
	var SEG := 10
	var n := 0
	for sira in range(bas, son):
		var l: Array = liste[sira]
		var a: Vector3 = l[0]
		var b: Vector3 = l[1]
		var r: float = l[2]
		var y := (b - a).normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.UP).normalized()
		var z := x.cross(y)
		var uz := a.distance_to(b)
		var hal := clampi(roundi(uz / 0.35), 3, 20)
		var egri := (x * rn.randf_range(-1, 1) + z * rn.randf_range(-1, 1)) * r * 0.35
		var don := rn.randf() * TAU
		var ton: Color = (l[4] if l.size() > 4 and l[4] != null else renk).lightened(rn.randf_range(0.0, 0.12)).darkened(rn.randf_range(0.0, 0.14))
		if l.size() > 5 and l[5]:
			n = _gemi_diregi(st, n, a, b, r, ton, rn.randf() * TAU)
			continue
		var budak := rn.randi_range(1, hal - 1)
		var kazik: bool = l.size() > 3 and float(l[3]) > 0.0
		for j in hal + 1:
			var t := float(j) / hal
			var m := a.lerp(b, t) + egri * sin(t * PI)
			var rr := r * (1.06 - 0.12 * t) * (1.0 + rn.randf_range(-0.035, 0.035) + (0.07 if j == budak else 0.0))
			for i in SEG + 1:
				var an := TAU * i / SEG
				var v := x * cos(an + don) + z * sin(an + don)
				var kb := 0.2 if j == budak and i % SEG in [2, 3] else 0.0
				if kazik:      # soyulmamış kabuk: boyuna koyu şeritler, arada çıplak odun
					kb = maxf(kb, 0.34 * smoothstep(-0.25, 0.35, sin(float(i % SEG) * 1.9 + don * 5.0) + 0.7 * sin(t * 5.0 + float(i % SEG) * 0.9 + don * 9.0)))
				st.set_color(ton.darkened(kb))
				st.set_uv(Vector2(float(i) / SEG + don, t * uz / 1.3 + don))
				st.set_normal(v)
				st.add_vertex(m + v * rr)
		for j in hal:
			for i in SEG:
				var q := n + j * (SEG + 1) + i
				for k: int in [q, q + 1, q + SEG + 1, q + 1, q + SEG + 2, q + SEG + 1]:
					st.add_index(k)
		n += (hal + 1) * (SEG + 1)
		for uc in 2:      # kesik ağız: açık renk öz odun
			var m := a if uc == 0 else b
			var rr := r * (1.06 if uc == 0 else 0.94)
			var nn := -y if uc == 0 else y
			var siv: float = l[3] if uc == 1 and l.size() > 3 else 0.0
			if siv > 0.0:
				n += _balta_ucu(st, n, m, x, y, z, rr, siv, ton, rn)
				continue
			if l.size() > 4 and l[4] != null:      # odun: ağızda koyu kabuk halkası, içi açık öz odun (düz gri kesitler taş yığını sanılıyordu)
				var oz := ton.lerp(Color("cda878"), 0.66)
				for hk in 2:
					for i in SEG + 1:
						var an := TAU * i / SEG
						st.set_color(ton.darkened(0.12) if hk == 0 else oz)
						st.set_uv(_alin_uv(an, rr * (1.0 if hk == 0 else 0.86), don))
						st.set_normal(nn)
						st.add_vertex(m + (x * cos(an + don) + z * sin(an + don)) * rr * (1.0 if hk == 0 else 0.86))
				for i in SEG:
					st.set_color(oz.darkened(0.2))
					st.set_uv(_alin_uv(TAU * (i + 0.5) / SEG, 0.0, don))
					st.set_normal(nn)
					st.add_vertex(m)
				var ic := n + SEG + 1
				for i in SEG:
					var uclu := [ic + i, n + i, n + i + 1, ic + i, n + i + 1, ic + i + 1, ic + SEG + 1 + i, ic + i, ic + i + 1]
					if uc == 0:
						uclu.reverse()
					for k: int in uclu:
						st.add_index(k)
				n += SEG * 3 + 2
				continue
			for i in SEG + 1:
				var an := TAU * i / SEG
				st.set_color(ton.lightened(0.25))
				st.set_uv(_alin_uv(an, rr, don))
				st.set_normal(nn)
				st.add_vertex(m + (x * cos(an + don) + z * sin(an + don)) * rr)
			for i in SEG:
				st.set_color(ton.darkened(0.08))
				st.set_uv(_alin_uv(TAU * (i + 0.5) / SEG, 0.0, don))
				st.set_normal(nn)
				st.add_vertex(m)
			for i in SEG:
				var o := n + SEG + 1 + i
				for k: int in ([o, n + i + 1, n + i] if uc == 0 else [o, n + i, n + i + 1]):
					st.add_index(k)
			n += SEG * 2 + 1


## Gemi direği: tek kütük. Dibi ve ip sargılarının çevresi ziftli, güvertede elin ve ipin değdiği kuşak aşınıp açılmış, boyunca ip
## sargıları, dipte ahşap yaka, kıç yanında koçboynuzuna sarılı çeki ipi. Döner: toplam köşe sayısı
static func _gemi_diregi(st: SurfaceTool, n: int, a: Vector3, b: Vector3, r: float, ton: Color, don: float) -> int:
	const SEG := 14
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.UP).normalized()
	var z := x.cross(y)
	var uz := a.distance_to(b)
	var sargi: Array = [0.66, 2.2]
	var q := 4.2
	while q < uz * 0.86:
		sargi.append(q)
		q += 1.9
	var cap := func(s: float) -> float: return r * (1.06 - 0.12 * s / uz)
	var halka := func(m: Vector3, rr: float, nr: float, ny: float, renk: Color, uv: Callable, kay := 0.0) -> void:
		for i in SEG + 1:
			var an := TAU * i / SEG
			var v := x * cos(an) + z * sin(an)
			st.set_color(renk)
			st.set_uv(uv.call(i))
			st.set_normal((v * nr + y * ny).normalized())
			st.add_vertex(m + v * rr + y * (kay * i / SEG))
	var orgu := func(ilk: int, sira: int) -> void:
		for j in sira - 1:
			for i in SEG:
				var p := ilk + j * (SEG + 1) + i
				for k: int in [p, p + 1, p + SEG + 1, p + 1, p + SEG + 2, p + SEG + 1]:
					st.add_index(k)
	# Gövde: insan boyuna dek sık halka (zift ve aşınma lekesi köşe renginde)
	var ilk := n
	var sira := 0
	var s := 0.0
	var zift := Color("1b1511")
	var acik := ton.lightened(0.24)
	while true:
		var rr: float = cap.call(s) * (1.0 + 0.012 * sin(s * 3.1 + don) + 0.05 * exp(-s * 5.0))
		for i in SEG + 1:
			var an := TAU * (i % SEG) / SEG
			var v := x * cos(an) + z * sin(an)
			var zf := 1.0 - smoothstep(0.42, 0.56, s - 0.08 * sin(an * 3.0 + don) - 0.06 * sin(an * 7.0 + don * 3.0))
			for w: float in sargi:
				zf = maxf(zf, 0.9 * (1.0 - smoothstep(0.08, 0.24 + 0.06 * sin(an * 5.0 + w * 7.0), absf(s - w))))
				if s < w and sin(an * 5.0 + w * 3.0 + don) > 0.35:      # aşağı akmış zift
					zf = maxf(zf, 0.72 * (1.0 - smoothstep(0.1, 0.5 + 0.18 * sin(an * 4.0 + w), w - s)))
			var asinma := smoothstep(0.8, 1.05, s) * (1.0 - smoothstep(1.55, 1.95, s)) * (0.62 + 0.38 * sin(an * 2.0 + don))
			var c := ton.darkened(0.07 + 0.07 * sin(s * 1.7 + an + don)).lerp(acik, asinma * 0.75).lerp(zift, zf * 0.9)
			st.set_color(c)
			st.set_uv(Vector2(float(i) / SEG + don + s * 0.05, s / 1.3 + don))
			st.set_normal(v)
			st.add_vertex(a + y * s + v * rr)
		sira += 1
		if s >= uz:
			break
		s = minf(s + (0.09 if s < 3.4 else 0.4), uz)
	orgu.call(ilk, sira)
	n += sira * (SEG + 1)
	# Tepe kesiği
	halka.call(b, cap.call(uz), 0.0, 1.0, ton.lightened(0.15), func(i: int) -> Vector2: return Vector2(0.5 + cos(TAU * i / SEG) * 0.05, 0.5 + sin(TAU * i / SEG) * 0.05))
	st.set_color(ton)
	st.set_uv(Vector2(0.5, 0.5))
	st.set_normal(y)
	st.add_vertex(b)
	for i in SEG:
		for k: int in [n + SEG + 1, n + i, n + i + 1]:
			st.add_index(k)
	n += SEG + 2
	# Dipteki yaka: güverteye oturan tahta bilezik
	ilk = n
	for p: Array in [[0.0, 1.62, 1.0, 0.0], [0.29, 1.56, 1.0, 0.25], [0.31, 1.46, 0.3, 1.0], [0.315, 1.02, 0.1, 1.0]]:
		halka.call(a + y * float(p[0]), r * float(p[1]), p[2], p[3], ton.darkened(0.38), func(i: int) -> Vector2: return Vector2(float(p[0]) + float(p[1]) * 0.1, float(i) / SEG))
	orgu.call(ilk, 4)
	n += 4 * (SEG + 1)
	# İp sargıları: sarmal, tur tur kabarık
	var ip := Color("75654a")
	for w: float in sargi:
		var tur := 7 if w < 3.4 else 4
		var ri := clampf(r * 0.1, 0.007, 0.02)
		ilk = n
		for j in tur * 4 + 1:
			var kb := sin(PI * j / 4.0)
			kb *= kb
			var h := w + (j / 4.0 - tur * 0.5) * 2.0 * ri
			halka.call(a + y * h, cap.call(h) + ri * (0.1 + 1.8 * kb), 0.35 + kb, cos(PI * 0.5 * j) * 0.0 + sin(PI * j / 2.0) * -0.8, ip.darkened(0.5 - 0.42 * kb),
				func(i: int) -> Vector2: return Vector2(j * 0.035 + i * 0.02, TAU * r * i / SEG / 0.5), 2.0 * ri)
		orgu.call(ilk, tur * 4 + 1)
		n += (tur * 4 + 1) * (SEG + 1)
	# Koçboynuzu (kıç yanında) ve ona sekiz çizerek sarılmış çeki ipi; ipin öbür ucu direk boyunca yukarı çıkar
	var k := clampf(r / 0.14, 0.5, 1.5)
	var dis := -z      # y yukarıysa +z (kıç)
	var yan := x
	var kr: float = cap.call(1.22)
	var o := a + y * 1.22 + dis * (kr + 0.035 * k)
	var hl: Array = []
	for sx: float in [-1.0, 1.0]:
		hl.append([o, o + yan * sx * 0.09 * k + dis * 0.012 * k, 0.026 * k, 0.022 * k, ton.darkened(0.3)])
		hl.append([o + yan * sx * 0.09 * k + dis * 0.012 * k, o + yan * sx * 0.17 * k + dis * 0.035 * k, 0.022 * k, 0.009 * k, ton.darkened(0.25)])
	hl.append([o - dis * 0.05 * k, o + dis * 0.012 * k, 0.034 * k, 0.03 * k, ton.darkened(0.34)])
	var ri2 := 0.008 * maxf(k, 0.8)
	for t in 3:
		var onc := Vector3.INF
		for m in 13:
			var e := TAU * m / 12.0
			var pt := o + dis * (0.03 * k + t * ri2 * 1.3 + 0.006 * absf(cos(e))) + yan * sin(e) * (0.075 + 0.006 * t) * k + y * sin(e * 2.0) * (0.045 + 0.005 * t) * k
			if onc != Vector3.INF:
				hl.append([onc, pt, ri2, ri2, ip.darkened(0.06 * t)])
			onc = pt
	var ust: float = minf(uz * 0.93, uz - 0.2)
	hl.append([o + dis * 0.03 * k, a + y * 2.0 + dis * (cap.call(2.0) + 0.03 * k), ri2, ri2, ip.darkened(0.1)])
	hl.append([a + y * 2.0 + dis * (cap.call(2.0) + 0.03 * k), a + y * ust + dis * (cap.call(ust) + 0.01), ri2, ri2, ip.darkened(0.14)])
	hl.append([o + yan * 0.057 * k + dis * 0.04 * k - y * 0.045 * k, o + yan * 0.06 * k - y * 0.42 + dis * 0.012, ri2, ri2 * 0.9, ip])      # sarkan uç
	for g: Array in hl:
		var ga: Vector3 = g[0]
		var gb: Vector3 = g[1]
		var gy := (gb - ga).normalized()
		var gx := gy.cross(Vector3.FORWARD if absf(gy.z) < 0.9 else Vector3.UP).normalized()
		var gz := gx.cross(gy)
		for u in 2:
			for i in 7:
				var v := gx * cos(TAU * i / 6.0) + gz * sin(TAU * i / 6.0)
				st.set_color(g[4])
				st.set_uv(Vector2(i / 12.0, u * ga.distance_to(gb) / 0.6))
				st.set_normal(v)
				st.add_vertex((ga if u == 0 else gb) + v * float(g[2 + u]))
		for i in 6:
			for t: int in [n + i, n + i + 1, n + i + 7, n + i + 1, n + i + 8, n + i + 7]:
				st.add_index(t)
		n += 14
	return n


## Baltayla yontulmuş kazık ucu (oylama 3: "çizgi film kalemi gibi düz ve parlak"): her biri ayrı yükseklikte başlayan 5-6 düz balta
## yüzü, aralarında kalan kabuk, kararmış ve kırık küt uç. Köşeler paylaşılmaz (yüzler keskin). Eklenen köşe sayısını döndürür
static func _balta_ucu(st: SurfaceTool, n0: int, m: Vector3, x: Vector3, y: Vector3, z: Vector3, r: float, siv: float, ton: Color, rn: RandomNumberGenerator) -> int:
	const SEG := 14
	const KAT: Array[float] = [-0.22, 0.0, 0.16, 0.34, 0.54, 0.76, 0.93, 1.0]
	const SON := 7
	# Yüzler: açı, başladığı kat, uçta kalan yarıçap; rengi kat kat (yağmur gören uç kararır)
	var adet := rn.randi_range(5, 6)
	var a0 := rn.randf() * TAU
	var aci := PackedFloat64Array()
	var kat0 := PackedFloat64Array()
	var kalan := PackedFloat64Array()
	var boya: Array[PackedColorArray] = []
	var karart := PackedFloat64Array()
	for h: float in KAT:
		karart.append(0.22 * smoothstep(0.55, 1.0, h))
	for k in adet:
		aci.append(a0 + TAU * k / adet + rn.randf_range(-0.22, 0.22))
		kat0.append(rn.randf_range(-0.2, 0.3))
		kalan.append(r * rn.randf_range(0.1, 0.24))
		var renk := ton.lerp(Color("9a7f5c"), rn.randf_range(0.18, 0.42)).darkened(rn.randf_range(0.0, 0.26))
		var rk := PackedColorArray()
		for kr: float in karart:
			rk.append(renk.darkened(kr))
		boya.append(rk)
	var kabuk := ton.darkened(0.3)
	var kabuk_k := PackedColorArray()
	for kr: float in karart:
		kabuk_k.append(kabuk.darkened(kr))
	var egik := rn.randf() * TAU
	# Köşeler: konum ve onu kesen yüz (−1: kabuk)
	var g := PackedVector3Array()
	g.resize(SEG * (SON + 1))
	var kes := PackedInt32Array()
	kes.resize(SEG * (SON + 1))
	for i in SEG:
		var an := TAU * i / SEG
		var yan := x * cos(an) + z * sin(an)
		var kos := PackedFloat64Array()
		for k in adet:
			kos.append(cos(an - aci[k]))
		for j in SON + 1:
			var h := KAT[j]
			var en := r * (1.015 if h < 0.0 else 1.0)
			var kim := -1
			for k in adet:
				var c := kos[k]
				var k0 := kat0[k]
				if c < 0.2 or h <= k0:
					continue
				var d := lerpf(r, kalan[k], (h - k0) / (1.0 - k0)) / c
				if d < en:
					en = d
					kim = k
			var ust := h * siv - (0.05 * siv * (1.0 + cos(an - egik)) if j == SON else 0.0)      # uç eğri kırılmış
			g[j * SEG + i] = m + yan * en + y * ust
			kes[j * SEG + i] = kim
	var n := n0
	for j in SON:
		for i in SEG:
			var i1 := (i + 1) % SEG
			var alt := j * SEG
			for uc in 2:
				# [0, 1, 2] ve [1, 3, 2]: 0-1 bu katın, 2-3 üst katın köşeleri
				var ia := alt + (i if uc == 0 else i1)
				var ib := (alt + i1) if uc == 0 else (alt + SEG + i1)
				var ic := alt + SEG + i
				var pa := g[ia]
				var pb := g[ib]
				var pc := g[ic]
				var nr := (pc - pa).cross(pb - pa)
				var orta := (pa + pb + pc) / 3.0 - m
				var dis := orta - y * orta.dot(y)
				if nr.length_squared() < 1e-12:
					nr = dis
				nr = nr.normalized() * (1.0 if nr.dot(dis) >= 0.0 else -1.0)
				var say := 0
				var kim := -1
				for q in [ia, ib, ic] as Array[int]:
					if kes[q] >= 0:
						say += 1
						kim = kes[q]
				var rk: PackedColorArray = kabuk_k if say < 2 else boya[kim]
				var kay := float(kim) * 0.37
				var jb := j if uc == 0 else j + 1
				var u0 := float(i) / SEG * 1.3 + kay
				var u1 := float(i + 1) / SEG * 1.3 + kay
				st.set_normal(nr)
				st.set_color(rk[j])
				st.set_uv(Vector2(u0 if uc == 0 else u1, KAT[j] * siv / 0.5))
				st.add_vertex(pa)
				st.set_color(rk[jb])
				st.set_uv(Vector2(u1, KAT[jb] * siv / 0.5))
				st.add_vertex(pb)
				st.set_color(rk[j + 1])
				st.set_uv(Vector2(u0, KAT[j + 1] * siv / 0.5))
				st.add_vertex(pc)
				st.add_index(n)
				st.add_index(n + 1)
				st.add_index(n + 2)
				n += 3
	var tepe := SON * SEG      # kırık küt tepe
	var orta2 := Vector3.ZERO
	for i in SEG:
		orta2 += g[tepe + i] / SEG
	st.set_color(kabuk)
	st.set_uv(Vector2(0.5, 0.5))
	st.set_normal(y)
	for i in SEG:
		for v: Vector3 in [orta2 + y * 0.01, g[tepe + i], g[tepe + (i + 1) % SEG]]:
			st.add_vertex(v)
			st.add_index(n)
			n += 1
	return n - n0


## Odun istifi: kabuklu kütükler altıgen dizilir, kesik ağızları ±z'ye bakar; uzun istifin iki ucunda kazık. Tabanı parent'ın
## y = 0'ı, boy: en (x), yükseklik, kütük boyu (z). Tek ağ. (Hazır model kil külçesi gibi okunuyordu.)
static func odun_istifi(parent: Node3D, boy: Vector3, tohum := 1) -> MeshInstance3D:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum + 700
	var l: Array = []
	var r := clampf(boy.y / 8.5, 0.06, 0.1)
	var kabuk := [Color("6f5b45"), Color("7c6750"), Color("5f4d3b"), Color("86735a")]
	var y := r
	var s := 0
	while y + r < boy.y:
		var pay := r * float(s % 2) + s * r * (0.0 if boy.x > 1.5 else 0.9)
		var x := -boy.x * 0.5 + r + pay
		while x < boy.x * 0.5 - r * 0.6 - pay + 0.001:
			var u := boy.z * 0.5 * rn.randf_range(0.88, 1.04)
			var k := rn.randf_range(-0.05, 0.05)
			var e := rn.randf_range(-0.02, 0.02)
			l.append([Vector3(x + e, y + rn.randf_range(-0.008, 0.008), -u + k), Vector3(x - e, y, u + k), r * rn.randf_range(0.86, 1.02), 0.0, kabuk[rn.randi() % 4]])
			x += r * 2.02
		y += r * 1.76
		s += 1
	if boy.x > 1.5:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-0.3, 0.3]:
				l.append([Vector3(sx * (boy.x * 0.5 + 0.045), -0.1, sz * boy.z), Vector3(sx * (boy.x * 0.5 + 0.07), boy.y + 0.12, sz * boy.z), 0.034])
	return direkler(parent, l, Color("6f5b45"), tohum)


# ---------------------------------------------------------------- tente

## Kaba keten dokusu (bir karo 0,9 m: kumaşın eni; kenarında çift dikiş). Bir kez, kodla.
static func bez_doku() -> Texture2D:
	if _bez:
		return _bez
	var n := 256
	var nz := FastNoiseLite.new()
	nz.seed = 1453
	nz.frequency = 0.02
	var leke := nz.get_seamless_image(n, n)
	leke.convert(Image.FORMAT_L8)
	var ld := leke.get_data()
	var d := PackedByteArray()
	d.resize(n * n)
	for y in n:
		for x in n:
			var w := 214 + (10 if (x / 2 + y / 2) % 2 == 0 else -8) + (((x * 73) ^ (y * 151)) % 13) - 6
			if (x * 31 + 7) % 23 < 2:
				w -= 8                                  # kalın iplik
			w += (int(ld[y * n + x]) - 128) / 7
			if x < 3 or x > n - 4:
				w -= 46                                 # iki enin bindiği yer
			elif (x == 7 or x == n - 8) and y % 10 < 6:
				w -= 60                                 # dikiş
			elif x < 12 or x > n - 13:
				w += 10
			d[y * n + x] = clampi(w, 0, 255)
	var im := Image.create_from_data(n, n, false, Image.FORMAT_L8, d)
	im.generate_mipmaps()
	_bez = ImageTexture.create_from_image(im)
	return _bez


static func bez_mat(isik_gecir := true) -> StandardMaterial3D:
	if _bez_mat.has(isik_gecir):
		return _bez_mat[isik_gecir]
	var m := StandardMaterial3D.new()
	m.albedo_texture = bez_doku()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if isik_gecir:
		m.backlight_enabled = true               # gündüz güneş bezden sızar
		m.backlight = Color(0.2, 0.17, 0.12)
	_bez_mat[isik_gecir] = m
	return m


## Beşik çatılı branda: dört ağaç direk, kirişler, sırt kirişi; kumaş kirişler arasında sarkar, kenarında dilimli saçak.
## size: direklerin arası (x, z). is_: isin toplandığı yerler (kazanların üstü, tentenin yerelinde Vector2)
static func tente(parent: Node3D, pos: Vector3, size: Vector2, renk := Color("c9b894"), serit := Color("8a2b22"), isler: Array = [], kazikli := true) -> Node3D:
	var kok := Node3D.new()
	kok.name = "Tente"
	kok.position = pos
	parent.add_child(kok)
	var px := size.x * 0.5
	var pz := size.y * 0.5
	var Y_K := 3.02          # yan kiriş
	var Y_S := 4.0           # sırt
	var ag: Array = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			ag.append([Vector3(sx * px, -0.15, sz * pz), Vector3(sx * px, Y_K + 0.1, sz * pz), 0.085])
			kati(parent, Vector3(0.18, 3.0, 0.18), pos + Vector3(sx * px, 1.5, sz * pz))
			# köşe bağı: direkle kirişin birleştiği yerde ip sargısı
			Stage.rope_wrap(kok, Vector3(sx * px, Y_K - 0.1, sz * pz), 0.095, 0.0, 0.16, 4.0, 0.016, Color("a08256"))
		ag.append([Vector3(sx * px, Y_K, -pz - 0.22), Vector3(sx * px, Y_K, pz + 0.22), 0.06])
		ag.append([Vector3(sx * px, Y_K, 0), Vector3(sx * px, Y_S, 0), 0.055])
		ag.append([Vector3(-px - 0.28, Y_K + 0.1, sx * pz), Vector3(px + 0.28, Y_K + 0.1, sx * pz), 0.055])
	ag.append([Vector3(-px - 0.3, Y_S, 0), Vector3(px + 0.3, Y_S, 0), 0.06])
	direkler(kok, ag, Color("94714a"), 17)
	# Kumaş
	var nz := FastNoiseLite.new()
	nz.seed = 77
	nz.frequency = 0.55
	var hx := px + 0.32
	var hz := pz + 0.34
	var y_of := func(x: float, z: float) -> float:
		var s := absf(z) / pz
		var y := lerpf(Y_S + 0.07, Y_K + 0.17, minf(s, 1.0))
		if s <= 1.0:
			var ic := 1.0 - pow(absf(x) / hx, 4.0) * 0.55
			y -= 0.17 * sin(PI * s) * ic
		else:
			y -= (s - 1.0) * pz * 0.75
		return y + nz.get_noise_2d(x * 1.7, z * 1.7) * 0.03
	var NX := 40
	var NZ := 28
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in NZ + 1:
		var z := lerpf(-hz, hz, float(j) / NZ)
		for i in NX + 1:
			var x := lerpf(-hx, hx, float(i) / NX)
			var s := absf(z) / hz
			var c := renk
			# güneşte solmuş sırt, kenarda su lekesi, kazan üstünde is
			c = c.lerp(renk.lightened(0.14), clampf(1.0 - s * 2.2, 0.0, 1.0) * 0.6)
			var lk := nz.get_noise_2d(x * 2.6 + 40.0, z * 2.6)
			c = c.darkened(clampf(lk, 0.0, 1.0) * 0.32 + 0.12 * smoothstep(0.78, 0.95, s + lk * 0.1))
			for q: Vector2 in isler:
				var u := 1.0 - Vector2(x - q.x, (z - q.y) * 0.8).length() / 1.3
				if u > 0.0:
					c = c.lerp(Color("3a3028"), u * u * 0.62)
			st.set_color(c)
			st.set_uv(Vector2(x / 0.9, z / 0.9 + s * 0.12))
			st.add_vertex(Vector3(x, y_of.call(x, z), z))
	for j in NZ:
		for i in NX:
			var a := j * (NX + 1) + i
			for k: int in [a, a + NX + 1, a + 1, a + 1, a + NX + 1, a + NX + 2]:
				st.add_index(k)
	st.generate_normals()
	_ag(kok, st, bez_mat(), "TenteBez")
	# Saçak: dört kenarda dilimli kırmızı şerit, altında ince ham bez biyesi, her dilimde baklava
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tabani := 0
	for kenar in 4:
		var uz := hx * 2.0 if kenar < 2 else hz * 2.0
		var dilim := maxi(4, roundi(uz / 0.44))
		var ns := dilim * 8
		var yon := 1.0 if kenar % 2 == 0 else -1.0
		for i in ns + 1:
			var u := float(i) / ns
			var o := lerpf(-uz * 0.5, uz * 0.5, u)
			var x := o if kenar < 2 else hx * yon
			var z := hz * yon if kenar < 2 else o
			var dis := Vector3(0, 0, yon) if kenar < 2 else Vector3(yon, 0, 0)
			var yt: float = y_of.call(x, z)
			var f := fposmod(u * dilim, 1.0) * 2.0 - 1.0
			var boy := 0.2 + 0.12 * sqrt(maxf(0.0, 1.0 - f * f))
			var sal := dis * (0.02 + 0.018 * sin(o * 5.1 + kenar))
			for r in 4:
				var h: float = [0.0, 0.035, boy - 0.028, boy][r]
				var c := serit.darkened(0.12 * absf(nz.get_noise_1d(o * 6.0)) + 0.1 * float(r == 0))
				if r == 3:
					c = renk.lightened(0.1)
				st.set_color(c)
				st.set_uv(Vector2(o / 0.9, h / 0.9))
				st.add_vertex(Vector3(x, yt - h, z) + dis * 0.012 + sal * (h / 0.3))
		for i in ns:
			for r in 3:
				var a := tabani + i * 4 + r
				for k: int in [a, a + 4, a + 1, a + 1, a + 4, a + 5]:
					st.add_index(k)
		tabani += (ns + 1) * 4
		for g in dilim:
			var o := lerpf(-uz * 0.5, uz * 0.5, (g + 0.5) / dilim)
			var x := o if kenar < 2 else hx * yon
			var z := hz * yon if kenar < 2 else o
			var dis := Vector3(0, 0, yon) if kenar < 2 else Vector3(yon, 0, 0)
			var yan := Vector3(1, 0, 0) if kenar < 2 else Vector3(0, 0, 1)
			var m := Vector3(x, y_of.call(x, z) - 0.155, z) + dis * 0.04
			for v: Vector3 in [m + Vector3.UP * 0.062, m + yan * 0.045, m - Vector3.UP * 0.062, m - yan * 0.045]:
				st.set_color(Color("d8b45a"))
				st.set_uv(Vector2(0.5, 0.5))
				st.add_vertex(v)
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.add_index(tabani + k)
			tabani += 4
	st.generate_normals()
	_ag(kok, st, bez_mat(), "TenteSacak")
	# Gergi ipleri ve kazıkları (gemide yok: kazıklı false)
	if not kazikli:
		return kok
	var kz: Array = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var kaz := Vector3(sx * (px + 1.05), 0, sz * (pz + 0.95))
			kz.append(direk(kaz + Vector3(sx * 0.1, 0.34, sz * 0.09), kaz + Vector3(-sx * 0.05, -0.12, -sz * 0.04), 0.035, sx))
			Stage.rope(kok, Vector3(sx * px, Y_K + 0.08, sz * pz), kaz + Vector3(sx * 0.07, 0.24, sz * 0.06), 0.05, 0.012, Color("b09468"))
	coklu(kok, "esya/el/esya_kazik", kz)
	return kok


static func _ag(parent: Node3D, st: SurfaceTool, m: Material, ad: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = st.commit()
	mi.material_override = m
	mi.set_meta("no_bake", true)
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------- tabela, çit

## İki ağaç direğe çakılmış iki tahta: yazı iki yüzde de okunur (direk yazının önünden geçmez)
## asma > 0: direksiz, o yükseklikteki kirişten iki iple sarkar; asma < 0: kirişin üstüne dikilir (tentenin alnına; ayaklı levha mutfağın önünü kapatıyordu)
static func tabela(parent: Node3D, pos: Vector3, text: String, rot := 0.0, asma := 0.0) -> void:
	var kok := Node3D.new()
	kok.name = "Tabela"
	kok.position = pos
	kok.rotation_degrees.y = rot
	parent.add_child(kok)
	var en := 0.99
	var dr: Array = []
	for s: float in [-1.0, 1.0]:
		if asma > 0.0:
			Stage.rope(kok, Vector3(s * 0.8, 1.72, 0.032), Vector3(s * 0.74, asma + 0.05, 0.0), 0.0, 0.012, Color("a08256"))
			Stage.rope(kok, Vector3(s * 0.8, 1.72, -0.032), Vector3(s * 0.74, asma + 0.05, 0.0), 0.0, 0.012, Color("a08256"))
			Stage.rope_wrap(kok, Vector3(s * 0.74, asma, 0), 0.07, 0.0, 0.05, 2.0, 0.012, Color("a08256"))
			continue
		if asma < 0.0:      # tezgâh gölgeliğinin ön kirişine bağlı iki kısa dikme (levha tentenin üstünde)
			dr.append([Vector3(s * 0.8, 1.44, -0.05), Vector3(s * 0.81, 2.26 + s * 0.04, -0.05), 0.035])
			Stage.rope_wrap(kok, Vector3(s * 0.8, 1.5, -0.03), 0.06, 0.0, 0.07, 2.5, 0.011, Color("a08256"))
			continue
		dr.append([Vector3(s * en, -0.12, 0), Vector3(s * (en + 0.02), 2.36 + s * 0.05, 0), 0.05])
		kati(kok, Vector3(0.14, 2.2, 0.14), Vector3(s * en, 1.1, 0))
		Stage.rope_wrap(kok, Vector3(s * (en + 0.012), 1.86, 0), 0.056, 0.0, 0.07, 2.5, 0.012, Color("a08256"))
	if not dr.is_empty():
		direkler(kok, dr, Color("7a5a3a"), hash(text))
	for k in 2:
		esya(kok, "esya_kalas", Vector3(0, 1.70 + k * 0.212, 0), Vector3(2.0, 0.292, 0.044 + k * 0.007), 180.0 * k, {"ana": "", "ton": Color(0.74, 0.58, 0.45)})
	for yuz: float in [0.0, 180.0]:
		var n := Vector3(0, 0, 0.036) if yuz == 0.0 else Vector3(0, 0, -0.036)
		# Koyu tahtaya kireç boyayla elle yazı (gündüz de gece ateş ışığında da okunur); eskisi kalın tırnaklı matbaa harfiydi
		if preload("res://scripts/level/el_yazi.gd").yaz(kok, text, Vector3(0, 1.955, 0) + n, 1.56, 0.25, Color("f3e4bd"), Vector3(0, yuz, 0), Color("a8452a")) == null:
			Props.label(kok, text, Vector3(0, 1.955, 0) + n, 36, Color("f3e4bd"), Vector3(0, yuz, 0), 1.5)


## Kabuklu dallardan çit: kazıklar ve iki sıra eğri dal
static func cit(parent: Node3D, r: Rect2, adim := 1.5) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 919
	var kz: Array = []
	var dl: Array = []
	var ks := [Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)]
	for e in 4:
		var a: Vector2 = ks[e]
		var b: Vector2 = ks[(e + 1) % 4]
		var n := maxi(1, roundi(a.distance_to(b) / adim))
		for i in n:
			var p := a.lerp(b, float(i) / n)
			var q := a.lerp(b, float(i + 1) / n)
			kz.append(direk(Vector3(p.x, 0.86 + rn.randf_range(-0.06, 0.08), p.y), Vector3(p.x + rn.randf_range(-0.04, 0.04), -0.15, p.y), 0.045, rn.randf() * TAU))
			var yan := Vector3((b - a).normalized().x, 0, (b - a).normalized().y)
			var dis := Vector3(-yan.z, 0, yan.x)
			for h: float in [0.27, 0.6]:
				var o := dis * (0.05 if i % 2 == 0 else -0.05)
				dl.append([Vector3(p.x, h + rn.randf_range(-0.05, 0.05), p.y) - yan * 0.14 + o, Vector3(q.x, h + rn.randf_range(-0.05, 0.05), q.y) + yan * 0.14 + o,
					rn.randf_range(0.026, 0.036)])
	coklu(parent, "esya/el/esya_kazik", kz)
	direkler(parent, dl, Color("7a6248"), 31)


# ---------------------------------------------------------------- erzak (köşe boyalı torna)

class Boya:
	static var _erzak_mat: StandardMaterial3D


	## Köşe boyalı, mat: ocak ışığında beyaza patlamaz (CharKit.vc_mat'ın kenar ışığı ve parlaklığı yok)
	static func erzak_mat() -> StandardMaterial3D:
		if _erzak_mat == null:
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
			m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			m.roughness = 1.0
			_erzak_mat = m
		return _erzak_mat

	var st := SurfaceTool.new()
	var n := 0
	var nz := FastNoiseLite.new()
	## Yürüme yüzü (WorldWalk): aynı gövdelerin 8 kenarlı, en çok 5 sıralı kaba biçimi. Tek tezgâhın malı 42 bin üçgen çarpışmaydı,
	## 43o'da otuz kadar tezgâh 1,2 milyon ediyordu; somunun kabarcığına kadar çarpışmaya gerek yok
	var sade := PackedVector3Array()
	var _sade_n := 0

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		nz.seed = 5
		nz.frequency = 1.0

	## profil: (yarıçap, y) noktaları alttan üste; renk(t 0–1, açı, gürültü) → Color; sis: yarıçap oynaması
	func torna(xf: Transform3D, profil: Array, renk: Callable, seg := 18, sis := 0.0, dilim := 0) -> void:
		var m := profil.size()
		for j in m:
			var p: Vector2 = profil[j]
			for i in seg + 1:
				var a := TAU * i / seg
				var g := nz.get_noise_3d(cos(a) * 3.0 + xf.origin.x * 9.0, p.y * 40.0, sin(a) * 3.0 + xf.origin.z * 9.0)
				var r := p.x * (1.0 + g * sis)
				if dilim > 0:
					r *= 1.0 + 0.035 * cos(a * dilim)
				st.set_color(renk.call(float(j) / (m - 1), a, g))
				st.add_vertex(xf * Vector3(cos(a) * r, p.y, sin(a) * r))
		for j in m - 1:
			for i in seg:
				var a := n + j * (seg + 1) + i
				for k: int in [a, a + 1, a + seg + 1, a + 1, a + seg + 2, a + seg + 1]:
					st.add_index(k)
		n += m * (seg + 1)
		_sade_n += m * (seg + 1)
		_sade_ekle(xf, profil)


	## Eğri yaprak yüzü: f(u −1…1, v 0–1) → yer, renk(u, v, satır, sütun) → Color. İnce ikinci kat iç yüzdür (ışık arkadan da doğru).
	## Yürüme yüzüne girmez: gövdesi torna ile çizilir
	func yaprak_yuz(xf: Transform3D, us: Array, nv: int, orta: Vector3, f: Callable, renk: Callable) -> void:
		var m := us.size()
		for kat in 2:
			for j in nv + 1:
				for i in m:
					var q: Vector3 = f.call(float(us[i]), float(j) / nv)
					var c: Color = renk.call(float(us[i]), float(j) / nv, j, i)
					st.set_color(c.lightened(0.12) if kat == 1 else c)
					st.add_vertex(xf * (q - (q - orta).normalized() * 0.002 * kat))
			for j in nv:
				for i in m - 1:
					var a := n + j * m + i
					var uc: Array = [a, a + 1, a + m, a + 1, a + m + 1, a + m]
					if kat == 1:
						uc = [a, a + m, a + 1, a + 1, a + m, a + m + 1]
					for k: int in uc:
						st.add_index(k)
			n += m * (nv + 1)
			_sade_n += m * (nv + 1)


	func _sade_ekle(xf: Transform3D, profil: Array) -> void:
		var m := profil.size()
		var en := 0
		for j in m:
			if (profil[j] as Vector2).x > (profil[en] as Vector2).x:
				en = j
		var onceki := -1
		for j: int in [0, en / 2, en, (en + m - 1) / 2, m - 1]:
			if j == onceki:
				continue
			if onceki >= 0:
				var p: Vector2 = profil[onceki]
				var q: Vector2 = profil[j]
				for i in 8:
					var a := Vector2.from_angle(TAU * i / 8.0) * 1.04      # sekizgen dairenin ortalamasında
					var b := Vector2.from_angle(TAU * (i + 1) / 8.0) * 1.04
					var pa := xf * Vector3(a.x * p.x, p.y, a.y * p.x)
					var qb := xf * Vector3(b.x * q.x, q.y, b.y * q.x)
					if p.x > 0.0:
						sade.append_array([pa, xf * Vector3(b.x * p.x, p.y, b.y * p.x), qb])
					if q.x > 0.0:
						sade.append_array([pa, qb, xf * Vector3(a.x * q.x, q.y, a.y * q.x)])
			onceki = j

	func kur(parent: Node3D, ad := "Erzak") -> MeshInstance3D:
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.name = ad
		mi.mesh = st.commit()
		mi.material_override = erzak_mat()
		mi.set_meta("no_bake", true)
		if n > 0 and _sade_n == n and mi.mesh != null:
			mi.mesh.set_meta("yuru_yuz", sade)
		parent.add_child(mi)
		return mi


static func _xf(p: Vector3, yaw := 0.0, k := 1.0, egim := Vector3.ZERO) -> Transform3D:
	return Transform3D((Basis(Vector3.UP, yaw) * Basis.from_euler(egim)).scaled(Vector3.ONE * k), p)


static func _yay(rx: float, h: float, us := 1.0, adet := 11) -> Array:
	var o: Array = []
	for i in adet:
		var a := -PI * 0.5 + PI * i / (adet - 1)
		o.append(Vector2(rx * pow(maxf(cos(a), 0.0), us), h * 0.5 + h * 0.5 * sin(a)))
	return o


## Somun: unlu, üstü çapraz kesik
static func somun(b: Boya, p: Vector3, yaw := 0.0, k := 1.0) -> void:
	b.torna(_xf(p, yaw, k), _yay(0.145, 0.115, 0.72, 23), func(t: float, a: float, g: float) -> Color:
		var c := Color("a87038").lerp(Color("6e3a16"), clampf(smoothstep(0.4, 0.85, t) * (0.7 + g * 1.4), 0.0, 1.0))
		c = c.lerp(Color("bfa071"), smoothstep(0.5, 0.25, t) * 0.5 + maxf(0.0, g) * 0.35)
		var kes := minf(absf(sin(a)), absf(cos(a))) * cos(t * PI * 0.5) * 3.0
		return c.lerp(Color("c9ae7c"), smoothstep(0.2, 0.06, kes) * smoothstep(0.6, 0.68, t)), 48, 0.05)


## Pide: yassı, parmak çukurlu, yer yer kızarmış
static func pide(b: Boya, p: Vector3, yaw := 0.0, k := 1.0) -> void:
	b.torna(_xf(p, yaw, k), [Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.172, 0.006), Vector2(0.178, 0.015), Vector2(0.172, 0.026), Vector2(0.158, 0.031), Vector2(0.142, 0.029),
		Vector2(0.126, 0.022), Vector2(0.108, 0.026), Vector2(0.09, 0.029), Vector2(0.072, 0.022), Vector2(0.054, 0.027), Vector2(0.036, 0.022), Vector2(0.018, 0.026), Vector2(0.004, 0.024)],
		func(t: float, a: float, g: float) -> Color:
		var hal := 0.5 + 0.5 * cos(a * roundf(lerpf(16.0, 3.0, clampf((t - 0.4) / 0.6, 0.0, 1.0))) + t * 20.0)
		var c := Color("b98a50").lerp(Color("70401c"), clampf(0.15 + g * 1.5 + 0.55 * hal * smoothstep(0.35, 0.5, t), 0.0, 1.0))
		return c.lerp(Color("b89a68"), 0.8 * smoothstep(0.3, 0.1, t)), 48, 0.03)


static func sogan(b: Boya, p: Vector3, yaw := 0.0, k := 1.0, egim := Vector3.ZERO) -> void:
	b.torna(_xf(p, yaw, k, egim), [Vector2(0.0, 0.0), Vector2(0.012, 0.002), Vector2(0.034, 0.012), Vector2(0.046, 0.032), Vector2(0.044, 0.05), Vector2(0.03, 0.066), Vector2(0.013, 0.077),
		Vector2(0.007, 0.092), Vector2(0.009, 0.104), Vector2(0.002, 0.108)], func(t: float, a: float, g: float) -> Color:
		var c := Color("7c3f14").lerp(Color("a8662a"), 0.5 + 0.5 * sin(a * 5.0 + g * 4.0))
		return c.lerp(Color("a88a58"), smoothstep(0.68, 0.95, t) * 0.8).darkened(0.3 * smoothstep(0.12, 0.0, t)), 16, 0.02)


## "esya_sepet"in içini doldurur (en × boy: sepetin ölçüsü; ağız kenarı boyun 0,42'sinde, üstü kulptur). Mallar dibe oturur,
## ortası tepeleme; eskiden kulp boyuna göre konuyor, ağzın bir karış üstünde duruyordu. tur: 0 soğan, 1 lahana
static func sepet_dolu(b: Boya, p: Vector3, en: float, boy: float, tur := 0) -> void:
	var ks := en / 0.5
	var ys := boy / 0.34
	if tur == 1:
		for k in 5:
			var a := k * TAU / 4.0 + 0.5
			lahana(b, p + (Vector3(cos(a) * 0.115 * ks, 0.045 * ys, sin(a) * 0.115 * ks) if k < 4 else Vector3(0.01, 0.125 * ys, 0.0)), k * 1.9, 0.78 * ks)
		return
	for q: Array in [[8, 0.155, 0.075, 0.3], [6, 0.092, 0.098, 1.0], [1, 0.0, 0.125, 0.0]]:
		for k in int(q[0]):
			var a := k * TAU / float(q[0]) + float(q[3]) + 0.12 * sin(k * 5.0)
			var o := Vector3(cos(a) * float(q[1]) * ks, (float(q[2]) + 0.008 * sin(k * 7.0)) * ys, sin(a) * float(q[1]) * ks)
			sogan(b, p + o, a, 1.04 * ks, Vector3(0.75 * sin(a + 0.6), 0, -0.75 * cos(a + 0.6)) if q[0] > 1 else Vector3(0.3, 0, 0.2))


## Baş lahana: açık yeşil sıkı göbek, çevresine sarılmış ak damarlı dış yapraklar; kenarları dışa kıvrık (eskisi pürtüklü koyu
## yeşil bir toptu, brokoli sanılıyordu; brokoli 1453'te burada yok)
static func lahana(b: Boya, p: Vector3, yaw := 0.0, k := 1.0) -> void:
	var xf := _xf(p, yaw, k)
	b.torna(xf, _yay(0.104, 0.176, 0.8, 11), func(t: float, a: float, g: float) -> Color:
		var dam := smoothstep(0.55, 1.0, cos(a * 5.0 + 1.4 * sin(t * 5.0)))
		return Color("9db56c").lerp(Color("d3dcae"), clampf(0.25 + dam * 0.55 + g * 0.5, 0.0, 1.0)).darkened(0.35 * smoothstep(0.35, 0.0, t)), 20, 0.02)
	for i in 6:
		var ya := i * 2.39996 + 0.4
		var acik_y := 0.05 if i >= 4 else 0.016      # son iki yaprak gevşek, dışa düşük
		var ust := 0.15 if i >= 4 else 0.62 - 0.09 * i
		var dal := 0.004 + 0.0035 * (i % 3)
		b.yaprak_yuz(xf, [-1.0, -0.72, -0.36, -0.07, 0.07, 0.36, 0.72, 1.0], 7, Vector3(0, 0.09, 0), func(u: float, v: float) -> Vector3:
			var f := lerpf(-1.42, ust - 0.22 * u * u, v)
			var a := ya + u * 1.02 * (0.42 + 0.58 * sin(minf(v * 1.7, 1.0) * PI * 0.5)) * (1.0 - 0.35 * smoothstep(0.6, 1.0, v))
			var kiv := maxf(absf(u * u * u) * smoothstep(0.15, 0.6, v), smoothstep(0.62, 1.0, v))
			var dis := dal + kiv * acik_y + 0.004 * kiv * sin(u * 8.0 + i * 1.7 + v * 5.0) - 0.0025 * float(absf(u) < 0.1)
			var r := 0.104 * pow(maxf(cos(f), 0.0), 0.8) + dis
			return Vector3(cos(a) * r, 0.088 + 0.088 * sin(f) + dis * 0.35 * sin(f) - 0.012 * float(i >= 4) * smoothstep(0.6, 1.0, v), sin(a) * r),
			func(u: float, v: float, j: int, s: int) -> Color:
			var c := Color("7d9c5c").lerp(Color("5f8450"), clampf(0.25 * i / 5.0 + 0.5 * absf(u) + 0.25 * v, 0.0, 1.0))
			c = c.lerp(Color("b5c78c"), 0.34 * float((j + mini(s, 7 - s)) % 2))      # yan damarlar: çapraz açık sıralar
			if absf(u) < 0.1:
				c = Color("dfe3c6").lerp(c, 0.65 * v)
			return c.lerp(Color("c9d2a4"), 0.5 * smoothstep(0.3, 0.0, v)).darkened(0.22 * smoothstep(0.4, 0.0, v)))


static func salgam(b: Boya, p: Vector3, yaw := 0.0, k := 1.0, egim := Vector3.ZERO) -> void:
	b.torna(_xf(p, yaw, k, egim), [Vector2(0.0, -0.03), Vector2(0.006, -0.008), Vector2(0.03, 0.008), Vector2(0.05, 0.032), Vector2(0.052, 0.052), Vector2(0.036, 0.074), Vector2(0.012, 0.08), Vector2(0.002, 0.08)],
		func(t: float, _a: float, g: float) -> Color:
		return Color("b8ab92").lerp(Color("5e1c3c"), smoothstep(0.5, 0.72, t + g * 0.18)), 14, 0.04)
	for i in 4:      # yaprak sapları
		b.torna(_xf(p + (Basis(Vector3.UP, yaw) * Basis.from_euler(egim)) * Vector3(0, 0.075 * k, 0), yaw + (i - 1.5) * 0.35, k, egim + Vector3(0.12 * (i % 2), 0, 0)),
			[Vector2(0.005, 0), Vector2(0.004, 0.06), Vector2(0.018, 0.1), Vector2(0.014, 0.15), Vector2(0.001, 0.18)],
			func(t: float, _a: float, g: float) -> Color: return Color("6f8040").lerp(Color("2e4a1c"), smoothstep(0.2, 0.6, t + g * 0.2)), 5)


static func patlican(b: Boya, p: Vector3, yaw := 0.0, k := 1.0) -> void:
	b.torna(_xf(p + Vector3(0, 0.036 * k, 0), yaw, k, Vector3(PI * 0.5, 0, 0)), [Vector2(0.002, -0.1), Vector2(0.024, -0.095), Vector2(0.038, -0.07), Vector2(0.038, -0.03), Vector2(0.03, 0.02), Vector2(0.023, 0.06),
		Vector2(0.024, 0.066), Vector2(0.012, 0.078), Vector2(0.006, 0.1), Vector2(0.002, 0.102)], func(t: float, a: float, g: float) -> Color:
		return Color("1c0f26").lerp(Color("4a2c58"), clampf(0.3 + 0.4 * cos(a * 2.0) + g * 0.4, 0.0, 1.0)) if t < 0.62 else Color("3e5a26"), 14, 0.02)


## Kepekli tane öbeği (çuval ağzı, sepet dibi)
static func tane(b: Boya, p: Vector3, r: float, h: float, c0: Color, c1: Color) -> void:
	b.torna(_xf(p), [Vector2(r, 0.0), Vector2(r * 0.85, h * 0.4), Vector2(r * 0.6, h * 0.75), Vector2(r * 0.3, h * 0.95), Vector2(0.0, h)],
		func(_t: float, a: float, g: float) -> Color: return c0.lerp(c1, clampf(0.5 + g * 1.4 + 0.25 * sin(a * 23.0), 0.0, 1.0)), 24, 0.06)


## Yere dökülmüş tahıl: alçak öbek, üstünde ve çevresinde tek tek seçilen taneler (tek ağ). r: öbeğin yarıçapı
static func tane_dokuntu(parent: Node3D, p: Vector3, r: float, h: float, renk: Color, tohum := 1) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 0.9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var yuk := func(x: float, z: float) -> float:
		var a := atan2(z, x)
		var u := Vector2(x, z).length() / (r * (1.0 + 0.32 * nz.get_noise_2d(cos(a) * 2.0, sin(a) * 2.0) + 0.16 * sin(a * 3.0 + tohum)))
		return h * (1.0 - smoothstep(0.0, 1.0, u)) * (1.0 + 0.3 * nz.get_noise_2d(x * 14.0, z * 14.0)) - 0.006 * smoothstep(0.85, 1.05, u)
	const N := 28
	for j in 9:
		for i in N + 1:
			var a := TAU * i / N
			var u := r * 1.35 * pow(j / 8.0, 0.8)
			var x := cos(a) * u
			var z := sin(a) * u
			var y: float = yuk.call(x, z)
			st.set_color(renk.darkened(rn.randf_range(0.06, 0.3)))
			st.set_normal(Vector3(y - float(yuk.call(x + 0.02, z)), 0.02, y - float(yuk.call(x, z + 0.02))).normalized())
			st.add_vertex(Vector3(x, y, z))
	for j in 8:
		for i in N:
			var q := j * (N + 1) + i
			for v: int in [q, q + 1, q + N + 1, q + 1, q + N + 2, q + N + 1]:
				st.add_index(v)
	var n := 9 * (N + 1)
	for k in 620:      # taneler: iki ucu sivri, 8–11 mm; dışa doğru seyrelir
		var a := rn.randf() * TAU
		var u := r * (sqrt(rn.randf()) * 1.05 if k < 430 else 0.8 + 1.1 * rn.randf() * rn.randf())
		var o := Vector3(cos(a) * u, 0, sin(a) * u)
		o.y = maxf(float(yuk.call(o.x, o.z)), 0.0) + 0.002
		var b := Basis(Vector3.UP, rn.randf() * TAU) * Basis(Vector3.RIGHT, rn.randf_range(-0.5, 0.5))
		var L := rn.randf_range(0.0045, 0.0065)
		var c := renk.lightened(rn.randf() * 0.22).darkened(rn.randf() * 0.25)
		var ks: Array = [b * Vector3(0, 0, -L), b * Vector3(L * 0.42, 0, 0), b * Vector3(0, 0, L), b * Vector3(-L * 0.42, 0, 0), b * Vector3(0, L * 0.5, 0)]
		for v: Vector3 in ks:
			st.set_color(c)
			st.set_normal((v.normalized() + Vector3.UP * 0.7).normalized())
			st.add_vertex(o + v)
		for v: int in [0, 1, 4, 1, 2, 4, 2, 3, 4, 3, 0, 4]:
			st.add_index(n + v)
		n += 5
	var mi := MeshInstance3D.new()
	mi.name = "Tahil"
	mi.mesh = st.commit()
	mi.material_override = koyu_iki_yuz()
	mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 45.0
	mi.set_meta("no_walk", true)
	mi.set_meta("no_bake", true)
	parent.add_child(mi)


static var _iki_yuz_m: StandardMaterial3D
static func koyu_iki_yuz() -> StandardMaterial3D:
	if _iki_yuz_m == null:
		_iki_yuz_m = Boya.erzak_mat().duplicate() as StandardMaterial3D
		_iki_yuz_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _iki_yuz_m


## Tavana asılı soğan hevengi (örgü ip çevresinde sarmal)
static func heveng(b: Boya, parent: Node3D, ust: Vector3, boy := 0.75) -> void:
	Stage.rope(parent, ust, ust + Vector3(0, -boy, 0), 0.0, 0.01, Color("c0a468"))
	var n := int(boy / 0.045)
	for i in n:
		var a := i * 2.4
		sogan(b, ust + Vector3(cos(a) * 0.045, -0.14 - i * (boy - 0.12) / n, sin(a) * 0.045), a, 0.85, Vector3(0.5 * sin(a), 0, -0.5 * cos(a)))


# ---------------------------------------------------------------- pazar

static func elma(b: Boya, p: Vector3, yaw := 0.0, k := 1.0, tur := 0) -> void:
	var r: Array = [[Color("7c2a1c"), Color("9a9440")], [Color("a98a34"), Color("7f8a3c")], [Color("7a3226"), Color("a9683c")]][tur]      # elma, ayva, nar
	var pr: Array = [Vector2(0.0, 0.006), Vector2(0.018, 0.0), Vector2(0.034, 0.012), Vector2(0.041, 0.034), Vector2(0.038, 0.055), Vector2(0.024, 0.068), Vector2(0.008, 0.062), Vector2(0.003, 0.063), Vector2(0.003, 0.082), Vector2(0.0, 0.083)]
	if tur == 1:
		pr = [Vector2(0.0, 0.004), Vector2(0.022, 0.0), Vector2(0.043, 0.018), Vector2(0.046, 0.04), Vector2(0.034, 0.066), Vector2(0.016, 0.084), Vector2(0.01, 0.092), Vector2(0.003, 0.09), Vector2(0.003, 0.1), Vector2(0.0, 0.101)]
	elif tur == 2:
		pr = [Vector2(0.0, 0.002), Vector2(0.026, 0.0), Vector2(0.047, 0.022), Vector2(0.049, 0.048), Vector2(0.034, 0.074), Vector2(0.012, 0.084), Vector2(0.01, 0.09), Vector2(0.018, 0.106), Vector2(0.006, 0.094), Vector2(0.0, 0.092)]
	var xf := _xf(p, yaw, k, Vector3(0.35 * sin(yaw * 3.0), 0, 0.35 * cos(yaw * 5.0)))
	b.torna(xf, pr, func(t: float, a: float, g: float) -> Color:
		var u := 0.35 + 0.45 * cos(a) + g * 0.9
		if tur == 0:      # elma: yeşil sarı üstünde kırmızı çizgi çizgi al (düz kırmızı top domates sanılıyordu)
			u = 0.62 - 0.55 * cos(a + 0.6) + 0.3 * sin(a * 9.0 + g * 5.0) + g * 0.4 + 0.5 * smoothstep(0.42, 0.62, t)
		return (r[0] as Color).lerp(r[1], clampf(u, 0.0, 1.0)).darkened(0.3 * smoothstep(0.18, 0.0, t) + 0.5 * smoothstep(0.72, 0.8, t)), 20, 0.02)
	if tur == 2:      # narın tacı: dışa açılan altı sivri diş
		for i in 6:
			b.torna(xf * Transform3D(Basis(Vector3.UP, i * TAU / 6.0) * Basis(Vector3.BACK, -0.42) * Basis.from_scale(Vector3(0.45, 1.0, 1.0)), Vector3(0, 0.082, 0) + Basis(Vector3.UP, i * TAU / 6.0) * Vector3(0.009, 0, 0)),
				[Vector2(0.007, 0.0), Vector2(0.0065, 0.012), Vector2(0.0, 0.03)], func(t: float, _a: float, _g: float) -> Color: return Color("8a4a2c").lerp(Color("5a3a20"), t), 6)
		return
	# Sap ve tek yaprak
	var ust := 0.06 if tur == 0 else 0.088
	b.torna(xf * Transform3D(Basis(Vector3.BACK, 0.28), Vector3(0, ust, 0)), [Vector2(0.0032, 0.0), Vector2(0.0024, 0.018), Vector2(0.0034, 0.034), Vector2(0.0, 0.036)],
		func(_t: float, _a: float, _g: float) -> Color: return Color("4a341e"), 5)
	b.torna(xf * Transform3D(Basis(Vector3.UP, yaw * 2.0) * Basis(Vector3.BACK, -1.15) * Basis.from_scale(Vector3(0.1, 1.0, 1.0)), Vector3(0, ust + 0.02, 0)),
		[Vector2(0.001, 0.0), Vector2(0.011, 0.014), Vector2(0.014, 0.028), Vector2(0.008, 0.045), Vector2(0.0, 0.058)],
		func(_t: float, _a: float, g: float) -> Color: return Color("4c6a2c").lerp(Color("75893f"), clampf(0.4 + g, 0.0, 1.0)), 8)


## Ortadan ayrılmış nar: kesiği yukarı (egim), beyaz zarın arasında koyu kırmızı taneler
static func nar_yarim(b: Boya, p: Vector3, yaw := 0.0, k := 1.0, egim := Vector3.ZERO) -> void:
	var xf := _xf(p, yaw, k, egim)
	b.torna(xf, [Vector2(0.0, 0.0), Vector2(0.024, 0.002), Vector2(0.043, 0.02), Vector2(0.048, 0.045), Vector2(0.0445, 0.047), Vector2(0.041, 0.038), Vector2(0.0, 0.034)],
		func(t: float, _a: float, g: float) -> Color: return Color("7a3226").lerp(Color("a9683c"), clampf(0.4 + g, 0.0, 1.0)) if t < 0.55 else Color("e2cfa0"), 20, 0.04)
	for i in 34:      # taneler: ayçiçeği dizilişi, zar çizgilerinde boşluk
		var u := sqrt((i + 0.5) / 34.0) * 0.038
		var a := i * 2.39996
		if absf(sin(a * 1.5)) < 0.16 and u > 0.012:
			continue
		b.torna(xf * Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * u, 0.035, sin(a) * u)), [Vector2(0.0036, 0.0), Vector2(0.0042, 0.005), Vector2(0.0025, 0.0095), Vector2(0.0, 0.0105)],
			func(t: float, _a: float, g: float) -> Color: return Color("5e0c14").lerp(Color("a82a30"), clampf(t * 0.8 + g, 0.0, 1.0)), 6)


## Mor ve sarı havuç (turuncusu 17. yüzyıl işi)
static func havuc(b: Boya, p: Vector3, yaw := 0.0, k := 1.0, sari := false) -> void:
	var c0 := Color("b08a34") if sari else Color("4e2136")
	var bs := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5)
	b.torna(Transform3D(bs.scaled(Vector3.ONE * k), p + Vector3(0, 0.017 * k, 0)), [Vector2(0.0, -0.1), Vector2(0.006, -0.085), Vector2(0.013, -0.03), Vector2(0.018, 0.04), Vector2(0.017, 0.062), Vector2(0.006, 0.07), Vector2(0.0, 0.071)],
		func(_t: float, _a: float, g: float) -> Color: return c0.lerp(c0.lightened(0.25), clampf(0.4 + g, 0.0, 1.0)), 9, 0.03)
	for i in 3:
		b.torna(Transform3D((bs * Basis(Vector3.FORWARD, (i - 1) * 0.3)).scaled(Vector3.ONE * k), p + Vector3(0, 0.017 * k, 0) + bs.y * 0.068 * k), [Vector2(0.003, 0.0), Vector2(0.003, 0.05), Vector2(0.012, 0.08), Vector2(0.009, 0.12), Vector2(0.0, 0.14)],
			func(t: float, _a: float, g: float) -> Color: return Color("6d7f3a").lerp(Color("36521f"), clampf(t + g, 0.0, 1.0)), 5)


static func pirasa(b: Boya, p: Vector3, yaw := 0.0, k := 1.0) -> void:
	var bs := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5)
	b.torna(Transform3D(bs.scaled(Vector3.ONE * k), p + Vector3(0, 0.02 * k, 0)), [Vector2(0.004, -0.24), Vector2(0.019, -0.235), Vector2(0.017, -0.2), Vector2(0.016, -0.05), Vector2(0.018, 0.02)],
		func(t: float, _a: float, g: float) -> Color: return Color("cbc7ac").lerp(Color("6f8644"), smoothstep(0.55, 1.0, t + g * 0.1)).darkened(0.25 * smoothstep(0.2, 0.0, t)), 9)
	for i in 3:
		var y := bs * Basis(Vector3.FORWARD, (i - 1) * 0.2) * Basis.from_scale(Vector3(1.0, 1.0, 0.25))
		b.torna(Transform3D(y.scaled(Vector3.ONE * k), p + Vector3(0, (0.02 + i * 0.006) * k, 0)), [Vector2(0.012, 0.0), Vector2(0.024, 0.08), Vector2(0.024, 0.18), Vector2(0.014, 0.26), Vector2(0.0, 0.3)],
			func(t: float, _a: float, g: float) -> Color: return Color("5f7a3c").lerp(Color("2f4a26"), clampf(t * 1.2 + g * 0.5, 0.0, 1.0)), 7)


## Yan yatmış balık: sırtı koyu, karnı gümüş
static func balik(b: Boya, p: Vector3, yaw := 0.0, k := 1.0) -> void:
	var bs := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5)
	var yassi := func(sx: float, sz: float) -> Transform3D:
		return Transform3D((bs * Basis.from_scale(Vector3(sx, 1.0, sz))).scaled(Vector3.ONE * k), p + Vector3(0, 0.02 * k, 0))
	b.torna(yassi.call(1.0, 0.46), [Vector2(0.0, -0.17), Vector2(0.012, -0.162), Vector2(0.027, -0.135), Vector2(0.037, -0.1), Vector2(0.041, -0.05), Vector2(0.038, 0.01), Vector2(0.028, 0.07), Vector2(0.014, 0.12), Vector2(0.008, 0.14), Vector2(0.009, 0.15)],
		func(t: float, a: float, g: float) -> Color:
			var s := cos(a)      # +1 sırt, −1 karın
			var c := Color("9aa3a2").lerp(Color("263a46"), smoothstep(0.1, 0.65, s + g * 0.3)).lerp(Color("c9c6b8"), smoothstep(-0.2, -0.75, s))
			c = c.darkened(0.35 * smoothstep(0.03, 0.0, absf(t - 0.33)))                                     # solungaç
			return Color("14181a") if t > 0.1 and t < 0.25 and absf(s - 0.3) < 0.14 else c, 20, 0.01)
	b.torna(yassi.call(1.0, 0.1) * Transform3D(Basis(), Vector3(0, 0.145, 0)), [Vector2(0.008, 0.0), Vector2(0.024, 0.022), Vector2(0.044, 0.05), Vector2(0.03, 0.045), Vector2(0.0, 0.028)],
		func(t: float, _a: float, _g: float) -> Color: return Color("4a5658").lerp(Color("2e3a40"), t), 10)
	b.torna(yassi.call(0.4, 0.08) * Transform3D(Basis(), Vector3(0.1, -0.04, 0)), [Vector2(0.0, 0.0), Vector2(0.03, 0.02), Vector2(0.022, 0.07), Vector2(0.0, 0.09)],
		func(_t: float, _a: float, _g: float) -> Color: return Color("3a464a"), 8)


static func yaprak(b: Boya, p: Vector3, yaw := 0.0, k := 1.0) -> void:
	var y := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, 1.0, 0.07))
	b.torna(Transform3D(y.scaled(Vector3.ONE * k), p + Vector3(0, 0.006 * k, 0)), [Vector2(0.004, -0.14), Vector2(0.05, -0.09), Vector2(0.075, -0.02), Vector2(0.065, 0.05), Vector2(0.03, 0.11), Vector2(0.0, 0.14)],
		func(_t: float, a: float, g: float) -> Color: return Color("3f5c28").lerp(Color("7d9450"), clampf(0.3 + g + 0.5 * smoothstep(0.92, 1.0, absf(sin(a))), 0.0, 1.0)), 12, 0.1)


## Pazar gölgeliği: dört ağaç dikme, öne yükselen sarkık çizgili bez, iki kenarda dilimli saçak. on: tezgâhın önü (z yönü)
static func golgelik(parent: Node3D, pos: Vector3, size: Vector2, renk: Color, on := -1.0, tohum := 1) -> Node3D:
	var kok := Node3D.new()
	kok.name = "Golgelik"
	kok.position = pos
	parent.add_child(kok)
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var ON := 2.5
	var ARKA := 2.12
	var ag: Array = []
	for s: float in [-1.0, 1.0]:
		ag.append([Vector3(s * hx, -0.12, on * hz), Vector3(s * hx, ON + 0.1, on * hz), 0.046])
		ag.append([Vector3(s * hx, -0.12, -on * hz), Vector3(s * hx, ARKA + 0.1, -on * hz), 0.046])
		ag.append([Vector3(s * hx, ON - 0.02, on * (hz + 0.14)), Vector3(s * hx, ARKA - 0.02, -on * (hz + 0.14)), 0.03])
		ag.append([Vector3(-hx - 0.16, ON if s > 0.0 else ARKA, s * on * hz), Vector3(hx + 0.16, ON if s > 0.0 else ARKA, s * on * hz), 0.034])
		Stage.rope_wrap(kok, Vector3(s * hx, ON - 0.02, on * hz), 0.054, 0.0, 0.09, 3.0, 0.011, Color("a08256"))
		for z: float in [-hz, hz]:      # direklerin içinden yürünmez
			kati(kok, Vector3(0.12, 2.4, 0.12), Vector3(s * hx, 1.2, z))
	direkler(kok, ag, Color("7d5f40"), tohum)
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 0.8
	var ux := hx + 0.2
	var uz := hz + 0.2
	var ham := Color("c4b592")
	var y_of := func(x: float, z: float) -> float:
		var t := (z * on + uz) / (2.0 * uz)
		return lerpf(ARKA, ON, t) + 0.05 - 0.11 * sin(PI * clampf(t, 0.0, 1.0)) * (1.0 - pow(absf(x) / ux, 4.0) * 0.6) + nz.get_noise_2d(x * 2.0, z * 2.0) * 0.03
	var serit := maxi(5, roundi(ux * 2.0 / 0.32)) | 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	var kose := func(x: float, y: float, z: float, c: Color) -> void:
		st.set_color(c)
		st.set_uv(Vector2(x / 0.9, (z + y) / 0.9))
		st.add_vertex(Vector3(x, y, z))
	for i in serit:      # her şerit kendi köşeleriyle: kenarı keskin
		var x0 := lerpf(-ux, ux, float(i) / serit)
		var x1 := lerpf(-ux, ux, float(i + 1) / serit)
		var c := renk if i % 2 == 0 else ham
		for j in 13:
			var z := lerpf(-uz, uz, j / 12.0)
			for q in 4:
				var x := lerpf(x0, x1, q / 3.0)
				var lk := nz.get_noise_2d(x * 3.0 + 9.0, z * 3.0)
				kose.call(x, y_of.call(x, z), z, c.darkened(clampf(lk, 0.0, 1.0) * 0.28).lerp(ham, 0.12 + 0.1 * maxf(0.0, -lk)))
		for j in 12:
			for q in 3:
				var a := n + j * 4 + q
				for k: int in [a, a + 4, a + 1, a + 1, a + 4, a + 5]:
					st.add_index(k)
		n += 52
		for yon: float in [-1.0, 1.0]:      # saçak dilimi
			var z := uz * yon
			for q in 9:
				var x := lerpf(x0, x1, q / 8.0)
				var f := q / 4.0 - 1.0
				var y: float = y_of.call(x, z)
				var sal := 0.02 * sin(x * 7.0 + yon)
				kose.call(x, y, z, c.darkened(0.12))
				kose.call(x, y - 0.1 - 0.09 * sqrt(maxf(0.0, 1.0 - f * f)), z + yon * (0.015 + sal), c)
			for q in 8:
				var a := n + q * 2
				for k: int in [a, a + 2, a + 1, a + 1, a + 2, a + 3]:
					st.add_index(k)
			n += 18
	st.generate_normals()
	_ag(kok, st, bez_mat(), "GolgelikBez")
	return kok


## Tezgâhın malı. o: tezgâh üstünün ortası; en 2,1 × 0,8 m; on: müşterinin yanı (z yönü)
static func mal(b: Boya, parent: Node3D, o: Vector3, tur: String, on := -1.0, tohum := 1) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var yer := func(x: float, z: float, y := 0.0) -> Vector3: return o + Vector3(x, y, -z * on)      # z > 0: satıcıya doğru
	match tur:
		"meyve":      # kışlık elma, ayva, nar öbekleri; arkada kuru üzüm, incir, ceviz sepetleri
			for t in 3:
				var mx := -0.72 + t * 0.72
				for kat in 3:
					var ns := 4 - kat
					for i in ns:
						for j in ns:
							var ad: Vector3 = yer.call(mx + (i - (ns - 1) * 0.5) * 0.092 + rn.randf_range(-0.006, 0.006), -0.14 + (j - (ns - 1) * 0.5) * 0.092, kat * 0.058)
							elma(b, ad, rn.randf() * TAU, rn.randf_range(0.94, 1.08), t)
			for t in 3:
				var sp: Vector3 = yer.call(-0.7 + t * 0.7, 0.26)
				esya(parent, "esya_sepet", sp, Vector3(0.34, 0.2, 0.34), rn.randf() * 360.0)
				tane(b, sp + Vector3(0, 0.12, 0), 0.13, 0.07, [Color("4a2230"), Color("8a6a42"), Color("8e6638")][t], [Color("2a141c"), Color("5e4226"), Color("5a3c1e")][t])
		"sebze":
			for i in 3:
				lahana(b, yer.call(-0.86 + i * 0.24, 0.18), rn.randf() * TAU, rn.randf_range(0.9, 1.05))
			lahana(b, yer.call(-0.62, 0.16, 0.15), 1.0, 0.85)
			for i in 11:
				pirasa(b, yer.call(-0.84 + (i % 6) * 0.052, -0.17, 0.03 * float(i / 6)), (0.0 if on > 0.0 else PI) + rn.randf_range(-0.07, 0.07), rn.randf_range(0.9, 1.05))
			for i in 16:
				havuc(b, yer.call(-0.26 + (i % 8) * 0.045, -0.2, 0.03 * float(i / 8)), (0.0 if on < 0.0 else PI) + rn.randf_range(-0.12, 0.12), rn.randf_range(0.95, 1.2), i % 5 == 0)
			for i in 9:
				salgam(b, yer.call(0.24 + (i % 3) * 0.11, -0.24 + (i / 3) * 0.14, 0.05), rn.randf() * TAU, 1.0, Vector3(1.35, 0, 0))
			var sp: Vector3 = yer.call(0.8, -0.06)
			esya(parent, "esya_sepet", sp, Vector3(0.44, 0.24, 0.44), 30.0)
			for i in 14:
				var a := i * 2.4
				var rr := 0.04 * sqrt(float(i))
				sogan(b, sp + Vector3(cos(a) * rr, 0.2 - rr * 0.3, sin(a) * rr), a, 1.0, Vector3(0.6 * sin(a), 0, -0.6 * cos(a)))
		"ekmek":
			for i in 5:
				for j in 2:
					somun(b, yer.call(-0.82 + i * 0.3, -0.18 + j * 0.27), rn.randf() * TAU, rn.randf_range(0.88, 1.0))
			for i in 4:
				somun(b, yer.call(-0.67 + i * 0.3, -0.05, 0.085), rn.randf() * TAU, 0.92)
			for i in 9:
				pide(b, yer.call(0.76 + rn.randf_range(-0.015, 0.015), -0.05 + rn.randf_range(-0.015, 0.015), i * 0.024), rn.randf() * TAU, 0.95)
		"balik":
			for i in 26:
				yaprak(b, yer.call(-0.9 + (i % 9) * 0.225 + rn.randf_range(-0.03, 0.03), -0.26 + (i / 9) * 0.25, 0.002 * (i % 3)), rn.randf() * TAU, rn.randf_range(1.0, 1.25))
			for i in 9:
				balik(b, yer.call(-0.84 + i * 0.115, -0.16, 0.016 + 0.008 * (i % 2)), (0.0 if on < 0.0 else PI) + 0.35 + rn.randf_range(-0.06, 0.06), rn.randf_range(0.95, 1.1))
			for i in 7:
				balik(b, yer.call(0.3 + i * 0.105, -0.14, 0.016 + 0.008 * (i % 2)), (0.0 if on < 0.0 else PI) + 0.3 + rn.randf_range(-0.06, 0.06), rn.randf_range(1.2, 1.35))
			for i in 9:
				balik(b, yer.call(-0.8 + i * 0.085, 0.22, 0.016 + 0.006 * (i % 2)), (0.0 if on < 0.0 else PI) - 0.3 + rn.randf_range(-0.08, 0.08), 0.7)
			esya(parent, "esya/el/esya_testi", yer.call(0.75, 0.22), Vector3(0.18, 0.3, 0.18), 40.0)
		"kap":
			esya(parent, "esya/el/esya_testi", yer.call(-0.85, 0.12), Vector3(0.26, 0.46, 0.26), 20.0)
			esya(parent, "esya/el/esya_testi", yer.call(-0.56, 0.2), Vector3(0.22, 0.38, 0.22), 160.0)
			esya(parent, "esya/el/esya_testi", yer.call(-0.72, -0.18), Vector3(0.16, 0.27, 0.16), 80.0)
			for i in 3:
				esya(parent, "esya_toprak_comlek", yer.call(-0.3 + i * 0.27, 0.18), Vector3(0.27, 0.27, 0.27) * (1.0 - 0.1 * i), i * 70.0)
			for t in 3:
				kase_kule(b, yer.call(-0.44 + t * 0.23, -0.2), 5 - t, rn)
			for i in 5:
				esya(parent, "esya/el/esya_tahta_kasik", yer.call(0.32 + i * 0.05, -0.2), Vector3(0.24, 0.028, 0.052), 82.0 + rn.randf_range(-8, 8), {"ana": ""})
			esya(parent, "esya_kazan", yer.call(0.78, 0.02), Vector3(0.42, 0.32, 0.42), 15.0)


## Pazar tezgâhı bütünü: sehpalı masa, yollu gölgelik, malı ve dibindeki sepet (Dressing.stall; müşteri +z yanında)
static func tezgah_kur(k: Node3D, renk: Color, tur: String, tohum := 1) -> void:
	GModel.koy(k, "ordugah_tezgah", Vector3.ZERO, 90.0, GModel.gercek_hedef("ordugah_tezgah", {"kat": "ahsap", "carpan": 1.1, "doku": "res://assets/textures/ordugah/tezgah_mutfak.res" if tur == "ekmek" else ""}))
	golgelik(k, Vector3(0, 0, -0.1), Vector2(2.4, 1.7), renk, 1.0, tohum)
	var y := GModel.yuzey_y("ordugah_tezgah", GModel.gercek_hedef("ordugah_tezgah", {"kat": "ahsap", "carpan": 1.1}), 0.0, 0.0, 3.0)
	var b := Boya.new()
	mal(b, k, Vector3(0, 0.86 if y == -INF else y - GModel.GOMME + 0.004, 0), tur, 1.0, tohum)
	dip(b, k, Vector3(1.4 if tohum % 2 else -1.4, 0, 0.3), tur, tohum + 3)
	b.kur(k, "TezgahMali")


static var _orgu_mat: StandardMaterial3D
## Zincir örgü dokusu: kaydırılmış halka sıraları (dokusu bir kez üretilir)
static func orgu_mat() -> StandardMaterial3D:
	if _orgu_mat == null:
		var im := Image.create(64, 64, true, Image.FORMAT_RGB8)
		for y in 64:
			for x in 64:
				var en := 0.0
				for q: Vector2 in [Vector2(16, 16), Vector2(48, 16), Vector2(0, 48), Vector2(32, 48), Vector2(64, 48)]:
					for s: float in [-64.0, 0.0, 64.0]:
						var d := Vector2(x + 0.5 - q.x, (y + 0.5 - q.y + s) * 0.86)
						var h := absf(d.length() - 17.0)
						en = maxf(en, (1.0 - smoothstep(2.5, 6.5, h)) * (0.72 - 0.28 * d.y / 17.0))
				im.set_pixel(x, y, Color(0.26, 0.24, 0.22).lerp(Color(0.74, 0.71, 0.66), clampf(en, 0.0, 1.0)))
		im.generate_mipmaps()
		_orgu_mat = StandardMaterial3D.new()
		_orgu_mat.albedo_texture = ImageTexture.create_from_image(im)
		_orgu_mat.vertex_color_use_as_albedo = true
		_orgu_mat.vertex_color_is_srgb = true
		_orgu_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_orgu_mat.roughness = 0.68      # 0,55 göğün mavisini topluyordu: benekli mavi tişört gibiydi
		_orgu_mat.metallic_specular = 0.4
		_orgu_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _orgu_mat


## Zincir zırh gömleği: omuz çıtasına giydirilmiş; omuzdan sarkar, etek ucu dalgalı, yarım kollu, belinde kemer. o: ayak dibi
static func zirh_gomlek(k: Node3D, o: Vector3, yaw: float, tohum := 1) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bs := Transform3D(Basis(Vector3.UP, yaw), o)
	var n := 0
	var SEG := 42
	# [y, yarı en, yarı derinlik, kat dalgası, renk]
	var gov: Array = [[0.62 - 0.07 * float(tohum % 2), 0.262, 0.172, 0.03, 0], [0.74, 0.248, 0.16, 0.026, 0], [0.88, 0.228, 0.142, 0.015, 0], [0.985, 0.205, 0.128, 0.003, 0], [0.988, 0.214, 0.137, 0.0, 1], [1.032, 0.214, 0.137, 0.0, 1],
		[1.035, 0.205, 0.128, 0.003, 0], [1.14, 0.222, 0.136, 0.005, 0], [1.26, 0.24, 0.13, 0.004, 0], [1.34, 0.236, 0.108, 0.0, 0], [1.385, 0.19, 0.082, 0.0, 0], [1.415, 0.115, 0.07, 0.0, 0], [1.43, 0.085, 0.068, 0.0, 0]]
	var faz := rn.randf() * TAU
	for g: Array in gov:
		for i in SEG + 1:
			var a := TAU * i / SEG
			var d: float = g[3] * (sin(a * 7.0 + faz) + 0.5 * sin(a * 4.0 + faz * 2.0))
			# kat aralarında gölge, etekte ve koltuk altında pas ve yağ karası
			var kir := 0.34 * smoothstep(0.004, -0.03, d) + 0.16 * smoothstep(0.8, 0.56, float(g[0])) + 0.12 * maxf(0.0, sin(a * 3.0 + g[0] * 9.0 + faz))
			st.set_color(Color("4a2c1a") if g[4] == 1 else [Color(0.86, 0.83, 0.77), Color(0.78, 0.71, 0.62)][tohum % 2].darkened(kir))
			st.set_uv(Vector2(i / float(SEG) * 74.0, -g[0] * 58.0))
			st.add_vertex(bs * Vector3(cos(a) * (g[1] + d), g[0] + (0.02 * sin(a * 5.0 + faz) + 0.012 * sin(a * 11.0) if g[0] < 0.65 else 0.0), sin(a) * (g[2] + d)))
	for j in gov.size() - 1:
		for i in SEG:
			var a := j * (SEG + 1) + i
			for q: int in [a, a + SEG + 1, a + 1, a + 1, a + SEG + 1, a + SEG + 2]:
				st.add_index(q)
	n = gov.size() * (SEG + 1)
	for s: float in [-1.0, 1.0]:      # yarım kollar: omuzdan aşağı sarkar
		var p0 := Vector3(s * 0.175, 1.325, 0)
		var p1 := Vector3(s * 0.315, 1.0, 0.025)      # ağır örgü aşağı sarkar
		var y := (p1 - p0).normalized()
		var z := Vector3.BACK
		var x := y.cross(z).normalized()
		for j in 5:
			var t := j / 4.0
			var r := lerpf(0.082, 0.098, t)
			for i in 15:
				var a := TAU * i / 14.0
				var dl := 0.013 * sin(a * 4.0 + faz) * t
				st.set_color([Color(0.86, 0.83, 0.77), Color(0.78, 0.71, 0.62)][tohum % 2].darkened(0.3 * smoothstep(0.004, -0.012, dl) + 0.1 * t))
				st.set_uv(Vector2(i / 14.0 * 28.0, t * 20.0))
				st.add_vertex(bs * (p0.lerp(p1, t) + x * cos(a) * (r + dl) + z * sin(a) * (r * 0.86 + dl)))
		for j in 4:
			for i in 14:
				var a := n + j * 15 + i
				for q: int in [a, a + 15, a + 1, a + 1, a + 15, a + 16]:
					st.add_index(q)
		n += 75
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "ZirhGomlek"
	mi.mesh = st.commit()
	mi.material_override = orgu_mat()
	mi.set_meta("no_bake", true)
	k.add_child(mi)


## Zırh askısı: haç ayaklı direk, omuz çıtasında zincir gömlek, tepesinde sivri miğfer; yanda dayalı kalkan ve kılıç (Dressing.armor_stand)
static func zirh_askisi(k: Node3D, adet := 1, tohum := 1) -> void:
	var SI := preload("res://scripts/level/siper.gd")
	var l: Array = []
	for i in adet:
		var o := Vector3(i * 0.95, 0, 0.35)
		var yaw := [0.18, -0.24][i % 2] as float
		var bs := Basis(Vector3.UP, yaw)
		l.append([o + Vector3(0, 0.03, 0), o + Vector3(0, 1.56, 0), 0.032])
		l.append([o + bs * Vector3(-0.21, 1.355, 0), o + bs * Vector3(0.21, 1.355, 0), 0.024])
		for q: Array in [[Vector3(-0.32, 0.035, 0), Vector3(0.32, 0.035, 0)], [Vector3(0, 0.055, -0.3), Vector3(0, 0.055, 0.3)]]:
			l.append([o + bs * q[0], o + bs * q[1], 0.032])
		zirh_gomlek(k, o, yaw, tohum + i)
		SI.migfer(k, o + Vector3(0, 1.58, 0), Vector3(0, rad_to_deg(yaw) + 180.0, 0), false)
	direkler(k, l, Color("6e5238"), tohum)
	# Kalkan direğin ayağına dayalı, kılıç kabzası yukarıda gömleğin yanına yaslı (ikisi de dayanaksız dik duruyordu)
	kalkan(k, Vector3(0.05, 0, 0.72), Vector3(0.12, 0, 1), 0.36, 0.62)
	coklu(k, "silah/silah_kilic", [_yasli_kilic(Vector3(-0.27, 0.93, 0.38), Vector3(-0.42, 0.0, 0.62))])


## Kabzası a'da (üstte), ucu b'de (yerde) yaslı duran kılıç
static func _yasli_kilic(a: Vector3, b: Vector3) -> Transform3D:
	return direk(a, b, 0.5) * Transform3D(Basis.from_scale(Vector3(0.17, 1.0, 0.045)), Vector3.ZERO)


## Konmuş modelin en üst noktası, parent'ının yerelinde (masanın üstüne eşya koymak için)
static func ust_y(g: Node3D) -> float:
	var h := -INF
	for n in g.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var q: Node = n
		while q != null and q != g:
			t = (q as Node3D).transform * t
			q = q.get_parent()
		h = maxf(h, (g.transform * t * (n as MeshInstance3D).get_aabb()).end.y)
	return h


## Yere serili halı (otag_ici_buyuk_hali): model yamuk ve kalın (taban eni 5 m'de 1,4 m yüksek duruyordu), 2 cm'ye basılır
static func hali(parent: Node3D, pos: Vector3, yaw: float, ayak: Vector2, ek := {}) -> Node3D:
	var o := {"uyum": "ayak", "ayak": ayak, "kat": "kumas", "gomme": 0.0, "doygunluk": 0.72}
	o.merge(ek, true)
	var g := GModel.koy(parent, "otag_ici_buyuk_hali", pos, yaw, o)
	if g:
		var h := 0.0
		for n in g.find_children("*", "MeshInstance3D", true, false):
			var t := Transform3D.IDENTITY
			var q: Node = n
			while q != null and q != g:
				t = (q as Node3D).transform * t
				q = q.get_parent()
			h = maxf(h, (t * (n as MeshInstance3D).get_aabb()).end.y)
		g.scale = Vector3(1.0, 0.02 / maxf(h, 0.001), 1.0)
	return g


## Yere oturup arkasına yaslanan kalkan (modelin göbeği +X): p yerdeki kenarı, disari göbeğin baktığı yön, egim geriye yatış
static func kalkan(k: Node3D, p: Vector3, disari: Vector3, egim: float, boy := 0.62) -> void:
	disari.y = 0.0
	var n := disari.normalized() * cos(egim) + Vector3.UP * sin(egim)
	var yn := Vector3.UP * cos(egim) - disari.normalized() * sin(egim)
	coklu(k, "silah/silah_kalkan", [Transform3D(Basis(n, yn, n.cross(yn)) * Basis.from_scale(Vector3(boy * 0.5, boy, boy)), p + yn * boy * 0.49 + n * 0.05)], {"duz": true})


## Bileği çarkı ve örs: ağaç sehpada kumtaşı çark, altında su yalağı, demir kol; yanında kütük üstünde örs, bilenecek kılıçlar (Dressing.grindstone)
static func bilegi(k: Node3D) -> void:
	var l: Array = []
	for sz: float in [-0.17, 0.17]:
		l.append([Vector3(-0.5, 0.6, sz), Vector3(0.5, 0.6, sz), 0.036])
		for sx: float in [-1.0, 1.0]:
			l.append([Vector3(sx * 0.46, -0.03, sz * 1.45), Vector3(sx * 0.36, 0.63, sz), 0.034])
	for sx: float in [-1.0, 1.0]:
		l.append([Vector3(sx * 0.42, 0.24, -0.26), Vector3(sx * 0.42, 0.24, 0.26), 0.026])
	l.append([Vector3(0, 0.66, -0.29), Vector3(0, 0.66, 0.34), 0.017, false, Color("4a4644")])
	l.append([Vector3(0, 0.66, 0.33), Vector3(0.12, 0.48, 0.33), 0.013, false, Color("4a4644")])
	l.append([Vector3(0.12, 0.48, 0.32), Vector3(0.12, 0.48, 0.46), 0.018, false, Color("8a6a48")])
	direkler(k, l, Color("6e5238"), 9)
	var b := Boya.new()
	b.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.66, 0)), [Vector2(0.0, -0.055), Vector2(0.3, -0.055), Vector2(0.325, -0.045), Vector2(0.328, 0.0), Vector2(0.325, 0.045), Vector2(0.3, 0.055), Vector2(0.0, 0.055)],
		func(t: float, _a: float, g: float) -> Color: return Color("9c9078").lerp(Color("6e6656"), clampf(0.35 + g * 0.9 + 0.35 * float(absf(t - 0.5) < 0.2), 0.0, 1.0)), 40, 0.012)
	b.kur(k, "BilegiTasi")
	kalaslar(k, [[Vector3(0.62, 0.02, 0.2), Vector3(0, 0.25, 0), Color("6b4a2e")], [Vector3(0.62, 0.13, 0.022), Vector3(0, 0.31, 0.1), Color("7a5838")], [Vector3(0.62, 0.13, 0.022), Vector3(0, 0.31, -0.1), Color("745234")],
		[Vector3(0.022, 0.13, 0.2), Vector3(-0.31, 0.31, 0), Color("6b4a2e")], [Vector3(0.022, 0.13, 0.2), Vector3(0.31, 0.31, 0), Color("6b4a2e")]])
	if GModel.koy(k, "edirne_ors_tezgahi", Vector3(1.15, 0, 0.1), 20.0, {"boy": 0.86, "kat": "metal"}) == null:
		coklu(k, "esya/el/esya_kutuk", [direk(Vector3(1.1, 0, 0.1), Vector3(1.1, 0.5, 0.1), 0.2)])
	var kil: Array = []
	for i in 3:
		kil.append(_yasli_kilic(Vector3(-0.76 + i * 0.15, 0.92, 0.17), Vector3(-0.78 + i * 0.16, 0.0, 0.42 - 0.03 * i)))
	coklu(k, "silah/silah_kilic", kil)
	l = [[Vector3(-0.9, -0.03, 0.2), Vector3(-0.9, 0.72, 0.2), 0.026], [Vector3(-0.32, -0.03, 0.2), Vector3(-0.32, 0.72, 0.2), 0.026], [Vector3(-0.96, 0.68, 0.2), Vector3(-0.26, 0.68, 0.2), 0.022]]
	direkler(k, l, Color("6e5238"), 14)


## Tezgâh ayağının dibi: ağzı açık çuval, sepet, testi (müşterinin yanında, yolun dışında)
static func dip(b: Boya, parent: Node3D, p: Vector3, tur: String, tohum := 1) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	if tur in ["meyve", "ekmek"]:
		var k := 0.86
		esya(parent, "esya_barut_torbasi", p, Vector3(0.54, 0.66, 0.5) * k, rn.randf() * 360.0, {"ton": Color(0.86, 0.74, 0.56)})
		tane(b, p + Vector3(0, 0.62 * k, 0), 0.165 * k, 0.07, Color("8e6638") if tur == "meyve" else Color("b89a66"), Color("5a3c1e") if tur == "meyve" else Color("8a6a3c"))
	elif tur == "sebze":
		esya(parent, "esya_sepet", p, Vector3(0.5, 0.34, 0.5), 20.0)
		for i in 4:
			lahana(b, p + Vector3(cos(i * 2.1) * 0.1 * float(i > 0), 0.24 + 0.05 * float(i == 0), sin(i * 2.1) * 0.1 * float(i > 0)), i, 0.85)
	elif tur == "balik":
		esya(parent, "esya_kova", p, Vector3(0.36, 0.42, 0.36), 60.0)
	else:
		esya(parent, "esya/el/esya_testi", p, Vector3(0.36, 0.62, 0.36), 120.0)


## ASCI 44: beş tezgâhın düz renkli levha tentesi, üstünde sıra sıra dizili hazır meyvesi vardı ve hiçbirinin satıcısı
## yoktu. Şimdi sarkık çizgili gölgelik, öbek öbek mal (Nisan: kışlık elma, ayva, nar, kuru yemiş, pırasa, lahana; portakal
## ve turuncu havuç yok), tezgâhın arkasında satıcı, önünde pazarlık eden müşteri.
## parent'ın yereli ordugâhın yereli (tezgâhlar z 17, müşteri −z yanında). tezgah: masaları da kurar (Bölüm 8y)
static func pazar(parent: Node3D, renk: Array, tezgah := false) -> void:
	var b := Boya.new()
	var tur := ["meyve", "sebze", "ekmek", "balik", "kap"]
	var kisi: Array = []
	var SATICI := [["osm_esnaf", "sohbet_iki_el", "c98a3a"], ["osm_isci", "sohbet_dinle", "7a5a3a"], ["osm_esnaf", "sohbet_el", "6a7a4a"], ["osm_isci", "sohbet_el", "8a6a4a"], ["osm_esnaf", "sohbet_dinle", "7a4a3a"]]
	for i in 5:
		var p := Vector3(-8.0 + i * 4.0, 0, 17.0)
		if tezgah:
			GModel.koy(parent, "ordugah_tezgah", p, 90.0, GModel.gercek_hedef("ordugah_tezgah", {"kat": "ahsap", "carpan": 1.2, "doku": "res://assets/textures/ordugah/tezgah_mutfak.res" if tur[i] == "ekmek" else ""}))
		golgelik(parent, p + Vector3(0, 0, 0.2), Vector2(2.5, 1.75), renk[i], -1.0, 70 + i)
		mal(b, parent, p + Vector3(0, 0.9, 0), tur[i], -1.0, 60 + i)
		dip(b, parent, p + Vector3(1.5 if i % 2 else -1.5, 0, -0.35), tur[i], 80 + i)
		var s: Array = SATICI[i]
		kisi.append([Transform3D(Basis(Vector3.UP, PI + [0.25, -0.2, 0.1, -0.25, 0.3][i]), p + Vector3([0.25, -0.3, 0.1, 0.35, -0.2][i], 0, 1.0)),
			{"side": "C", "coat": Color(s[2]), "hat": "turban", "tip": s[0], "arm": "", "pose": s[1]}])
	# Müşteriler: satıcıya dönük (keçinin koştuğu alanın dışında)
	for q: Array in [[-7.6, 0.2, "O", "b3262d", "bork", "sohbet_dinle"], [0.35, -0.25, "O", "2f5fa8", "bork", "sohbet_el"], [-0.4, 0.45, "C", "7a5a3a", "turban", "sohbet_dinle"], [7.7, 0.15, "C", "7a5a3a", "turban", "sohbet_iki_el"]]:
		var sp := {"side": q[2], "coat": Color(q[3]), "hat": q[4], "arm": "", "pose": q[5]}
		if q[2] == "C":
			sp["tip"] = "osm_isci"
		kisi.append([Transform3D(Basis(Vector3.UP, q[1]), Vector3(q[0], 0, 15.95)), sp])
	b.kur(parent, "PazarMal")
	Crowd.idle_vary(Crowd.place(parent, kisi, false, false), {"max_mm": 2, "turn": 0.3})
	Crowd.yumusak(parent, kisi)


## Gece örtülmüş mal: tezgâhın üstünü kaplayan bez, altındaki öbekler belli, kenarları sarkar, iki ip geçirilmiş.
## o: tezgâh üstünün ortası, size: (x, z)
static func ortu(parent: Node3D, o: Vector3, size: Vector2, renk := Color("a89a7c"), tohum := 1) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var tep: Array = []
	for i in 6:
		tep.append([Vector2(rn.randf_range(-0.36, 0.36) * size.x, (i + 0.5) / 6.0 * size.y * 0.84 - size.y * 0.42), rn.randf_range(0.12, 0.3), rn.randf_range(0.16, 0.26)])
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 1.6
	var sark := 0.24
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var N := 26
	var M := 40
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in M + 1:
		for i in N + 1:
			var u := (float(i) / N * 2.0 - 1.0) * (hx + sark)
			var v := (float(j) / M * 2.0 - 1.0) * (hz + sark)
			var p := Vector2(clampf(u, -hx - 0.02, hx + 0.02), clampf(v, -hz - 0.02, hz + 0.02))
			var tas := Vector2(u, v).distance_to(p)
			var y := 0.0
			for t: Array in tep:
				var d := (p - (t[0] as Vector2)).length() / (float(t[2]) * 1.7)
				y = maxf(y, float(t[1]) * pow(maxf(0.0, 1.0 - d * d * 0.55), 1.4))
			y = y * smoothstep(0.0, 0.16, minf(hx - absf(p.x), hz - absf(p.y)) + 0.04) + 0.012 + 0.012 * nz.get_noise_2d(p.x * 3.0, p.y * 3.0)
			var kiv := 0.03 * sin((u if absf(v) > hz else v) * 17.0 + tohum) * clampf(tas / sark, 0.0, 1.0)
			var q := p + (p.normalized() * 0.0 + Vector2(signf(u) if absf(u) > hx else 0.0, signf(v) if absf(v) > hz else 0.0)) * (0.02 + kiv)
			st.set_color(renk.lightened(0.06 * nz.get_noise_2d(u, v)).darkened(0.16 * clampf(tas / sark, 0.0, 1.0)))
			st.set_uv(Vector2(u, v) / 0.9)
			st.add_vertex(o + Vector3(q.x, y - tas * 0.96, q.y))
	for j in M:
		for i in N:
			var q := j * (N + 1) + i
			for k: int in [q, q + 1, q + N + 1, q + 1, q + N + 2, q + N + 1]:
				st.add_index(k)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Ortu"
	mi.mesh = st.commit()
	mi.material_override = bez_mat(false)
	mi.set_meta("no_bake", true)
	parent.add_child(mi)


## Masa örtüsü: üstü düz, dört yandan sark metre dökülür, etekleri kıvrımlı, ucunda şerit. o: masa üstünün ortası, size: (x, z)
static func masa_ortusu(parent: Node3D, o: Vector3, size: Vector2, sark: float, renk: Color, serit: Color) -> MeshInstance3D:
	var hx := size.x * 0.5 + 0.012
	var hz := size.y * 0.5 + 0.012
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Çevre noktaları (köşeler yuvarlak), her birinden aşağı dört sıra
	var cev: Array = []
	var kose := 0.05
	for q: Array in [[hx, hz, 0.0], [-hx, hz, PI * 0.5], [-hx, -hz, PI], [hx, -hz, PI * 1.5]]:
		var m := Vector2(float(q[0]) - signf(q[0]) * kose, float(q[1]) - signf(q[1]) * kose)
		for k in 5:
			var a: float = float(q[2]) + PI * 0.5 * k / 4.0
			cev.append([m + Vector2(cos(a), sin(a)) * kose, Vector2(cos(a), sin(a))])
	var nok: Array = []
	for i in cev.size():
		var a: Array = cev[i]
		var b: Array = cev[(i + 1) % cev.size()]
		var uz := (a[0] as Vector2).distance_to(b[0])
		var n := maxi(1, int(uz / 0.05))
		for k in n:
			var t := float(k) / n
			nok.append([(a[0] as Vector2).lerp(b[0], t), (a[1] as Vector2).slerp(b[1], t) if uz < 0.1 else a[1]])
	var sat := [0.0, 0.12, 0.45, 0.82, 0.88, 1.0]
	var yol := 0.0
	for i in nok.size() + 1:
		var p: Vector2 = nok[i % nok.size()][0]
		var d: Vector2 = nok[i % nok.size()][1]
		if i > 0:
			yol += p.distance_to(nok[i - 1][0])
		for j in sat.size():
			var f: float = sat[j]
			var kiv := (0.014 + 0.026 * sin(yol * 23.0) + 0.012 * sin(yol * 9.0 + 1.0)) * smoothstep(0.0, 0.7, f)
			var c := p + d * maxf(0.0, kiv + 0.012 * f)
			st.set_color((serit if j == 4 else renk).darkened(0.12 * f))
			st.set_uv(Vector2(yol, f * sark) / 0.9)
			st.add_vertex(o + Vector3(c.x, -f * sark - 0.006 * (1.0 - cos(minf(1.0, f * 8.0) * PI * 0.5)), c.y))
	var S := sat.size()
	for i in nok.size():
		for j in S - 1:
			var q := i * S + j
			for k: int in [q, q + S, q + 1, q + S, q + S + 1, q + 1]:
				st.add_index(k)
	var orta := (nok.size() + 1) * S
	st.set_color(renk)
	st.set_uv(Vector2.ZERO)
	st.add_vertex(o + Vector3(0, 0.002, 0))
	for i in nok.size():
		var p: Vector2 = nok[i][0]
		st.set_color(renk)
		st.set_uv(p / 0.9)
		st.add_vertex(o + Vector3(p.x, 0.001, p.y))
	for i in nok.size():
		for k: int in [orta, orta + 1 + (i + 1) % nok.size(), orta + 1 + i]:
			st.add_index(k)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = bez_mat(false)
	mi.set_meta("no_bake", true)
	parent.add_child(mi)
	return mi


## Ateşin taş halkası: iki ayrı kaya biçimi, her biri başka boyda, yatıklıkta ve gömüklükte; ateşe bakanları daha isli, arada bir
## boşluk ve kenara kaymış küçük taşlar (aynı taş dokuz kez diziliyordu). İki çizim.
static func ocak_taslari(kok: Node3D, r: float, n: int, tohum := 1) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum * 57 + 11
	var kaya: Array = [[], []]
	var renk: Array = [[], []]
	var bos := rn.randi() % n
	for i in n + 5:
		var halka := i < n
		var a := TAU * i / n + rn.randf_range(-0.16, 0.16) if halka else rn.randf() * TAU
		var b := r * (rn.randf_range(0.36, 0.66) if halka else rn.randf_range(0.14, 0.26))
		if i == bos:
			b *= 0.5
		var boy := Vector3(b * rn.randf_range(0.85, 1.35), b * rn.randf_range(0.6, 0.95), b * rn.randf_range(0.75, 1.1))
		var u := r * (rn.randf_range(0.98, 1.12) if halka else rn.randf_range(1.3, 1.75))
		var t := Transform3D(Basis.from_euler(Vector3(rn.randf_range(-0.35, 0.35), -a + rn.randf_range(-0.5, 0.5), rn.randf_range(-0.35, 0.35))) * Basis.from_scale(boy),
			Vector3(cos(a) * u, boy.y * rn.randf_range(0.02, 0.2), sin(a) * u))      # yarıya yakını toprağın içinde
		var k := i % 2
		kaya[k].append(t)
		renk[k].append(Color("7a7164").lerp(Color("6f5c4a"), rn.randf()).darkened(rn.randf_range(0.18, 0.55) if halka else rn.randf_range(0.0, 0.25)))
	for k in 2:
		Scenery.scatter(kok, Nature.rock((tohum + k * 2) % 4), kaya[k], renk[k], Nature.rock_material())


## Ocak: kırık taş halka, kül, çatılmış kütükler, üstünde ayaklı küçük bakır kazan (yarıçap 0,6 m)
static func ocak(parent: Node3D, xf: Transform3D) -> void:
	var kok := Node3D.new()
	kok.name = "Ocak"
	kok.transform = xf
	parent.add_child(kok)
	ocak_taslari(kok, 0.56, 10, int(absf(xf.origin.x * 3.0 + xf.origin.z * 7.0)) + 2)
	var od: Array = []
	for i in 5:
		var a := TAU * i / 5.0 + 0.5
		var u := Vector3(cos(a), 0, sin(a)) * 0.44
		od.append(direk(u + Vector3(0, 0.04, 0), Vector3(-u.x * 0.12, 0.17, -u.z * 0.12), 0.056, i * 1.1))
	yanan_odun(kok, od)
	if kazan(kok, Vector3.ZERO, 0.72, 35.0, {"ates": false, "ayak": 0.26}) == null:
		GModel.koy(kok, "kazan", Vector3.ZERO, 35.0, {"boy": 0.82, "kat": "metal"})
	koz_yatagi(kok, 0.0, 0.3, int(absf(xf.origin.x * 5.0 + xf.origin.z * 3.0)) + 1)
	ates_kume(kok, 0.05, 0.36, 0.55)


## Sur yolundaki yağ kazanının ocağı (kazansız): kırık taş halka, çatılmış odun, alev kümesi. r: halkanın yarıçapı
static func sur_ocagi(kok: Node3D, r := 0.5) -> void:
	ocak_taslari(kok, r, 9, 3)
	var od: Array = []
	for i in 5:
		var a := TAU * i / 5.0 + 0.5
		var u := Vector3(cos(a), 0, sin(a)) * r * 0.8
		od.append(direk(u + Vector3(0, 0.05, 0), Vector3(-u.x * 0.12, 0.16, -u.z * 0.12), 0.056, i * 1.1))
	yanan_odun(kok, od)
	koz_yatagi(kok, 0.0, r * 0.6, 7)
	ates_kume(kok, 0.05, r * 0.66, 0.58)


## Devrilebilen yağ kazanı (kök kazanın ortası): dövme kazan modeli, koyu kaynar yağ, yontma devirme kolu. cap: çap
static func yag_kazani(pot: Node3D, cap: float) -> void:
	var h := cap * 0.74
	esya(pot, "esya_kazan", Vector3(0, -h * 0.5, 0), Vector3(cap, h, cap), 0.0, {"doygunluk": 0.25, "ton": Color(0.42, 0.4, 0.39)})
	var yag := Props.cyl(pot, cap * 0.41, 0.015, Vector3(0, h * 0.4, 0), Color("7a4a16"), Vector3.ZERO, 22)
	yag.material_override = Props.mat(Color("8a5418"), 0.35, false, "", false)
	direkler(pot, [[Vector3(0, h * 0.45, -cap * 0.4), Vector3(0, h * 0.45 + 0.36, -cap * 0.4 - 0.98), 0.03]], Color("6a4a2c"), 9)


## Kazan altı ateşi: tek tek duran ince diller (mum dizisi gibiydi) yerine iç içe geçen geniş, boyları ayrı alevler.
## y: dip, r: ateşin yarıçapı, h: en uzun dilin boyu
static func ates_kume(kok: Node3D, y: float, r: float, h: float, energy := 1.4) -> void:
	# Oylama 2: on ince dil "düz, sivri sarı şeritler" gibi yan yana duruyordu. Geniş, birbirine karışan altı alev: ortada iki
	# gövde, çevresinde alçak dört yalım. Ocak başına yine tek çizim.
	var xf: Array = []
	for i in 6:
		var a := i * 2.399 + 0.5
		var u := 0.12 + 0.16 * i if i < 2 else 0.62 + 0.12 * (i % 3)
		var boy: float = h * ([1.12, 0.84][i] if i < 2 else 0.42 + 0.13 * ((i * 2) % 3))
		var en: float = r * ([1.75, 1.45][i] if i < 2 else 1.0 + 0.12 * (i % 2))
		xf.append(Transform3D(Basis.from_scale(Vector3(minf(en, boy * 1.15), boy, minf(en, boy * 1.15))), Vector3(cos(a) * u * r, y, sin(a) * u * r)))
	Flame.scatter_flames(kok, xf, energy)


## Ateş başı: ateşin çevresi boş kalmasın. Oturma kütükleri, kilimler, odun yığını, testi, kâseler, köz kenarında bakır kap;
## bağdaş kurmuş iki kişi konuşur, ayaktaki anlatır ya da göğe bakar. acik: kimsenin oturmadığı yön (rad, x→z; oyuncunun
## yolu). kisi: 0 = yalnız eşya
static func ates_basi(parent: Node3D, p: Vector3, acik_yon: float, tohum := 1, kisi := 3, h := Callable()) -> void:
	if not acik() or not EsyaModel.var_mi("esya/el/esya_kutuk"):
		return
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum * 131 + 7
	var arka := acik_yon + PI
	var yer := func(a: float, r: float, y := 0.0) -> Vector3:
		var q := p + Vector3(cos(a) * r, 0, sin(a) * r)
		return Vector3(q.x, (float(h.call(q.x, q.z)) if h.is_valid() else p.y) + y, q.z)
	var kut: Array = []
	for s: float in [-1.0, 1.0]:      # iki kütük, ateşe yan
		var a: float = arka + s * 1.32
		var t := Vector3(-sin(a), 0, cos(a)).rotated(Vector3.UP, rn.randf_range(-0.14, 0.14))
		var c: Vector3 = yer.call(a, 1.62, 0.15)
		kut.append([c - t * 0.72, c + t * 0.72, 0.165])
	preload("res://scripts/level/kutuk.gd").kur(parent, kut, tohum)
	kut = []
	for i in 6:      # odun yığını: üç, iki, bir
		var kat := 0 if i < 3 else (1 if i < 5 else 2)
		var sira := i - [0, 3, 5][kat] as int
		var c: Vector3 = yer.call(arka + 0.72, 2.35, 0.075 + kat * 0.125)
		var t := Vector3(cos(arka + 0.5), 0, sin(arka + 0.5))
		var yan := Vector3(-t.z, 0, t.x) * ((sira - (2 - kat) * 0.5) * 0.155)
		kut.append(direk(c + yan - t * 0.36 + t * rn.randf_range(-0.05, 0.05), c + yan + t * 0.36, 0.07, rn.randf() * 3.0))
	coklu(parent, "esya/el/esya_kutuk", kut)
	for i in 2:
		var a: float = arka + [-0.42, 0.46][i]
		GModel.koy(parent, "ordugah_kilim_yatak", yer.call(a, 1.7, 0.012), -rad_to_deg(a) + 90.0 + rn.randf_range(-8, 8), {"ayak": Vector2(1.5, 0.85), "kat": "kumas"})
	esya(parent, "esya/el/esya_testi", yer.call(arka + 0.03, 1.72), Vector3(0.22, 0.38, 0.22), rn.randf() * 360.0)
	esya(parent, "esya_kazan", yer.call(arka - 0.95, 0.74), Vector3(0.34, 0.26, 0.34), rn.randf() * 360.0)
	for i in 2:
		esya(parent, "esya/el/esya_corba_kasesi", yer.call(arka + [-0.12, 0.17][i], 1.12), Vector3(0.17, 0.075, 0.17), rn.randf() * 360.0)
	if kisi <= 0:
		return
	var tur: Array = [Scenery._H_KIRMIZI, Scenery._H_AZAP, Scenery._H_MAVI, Scenery._H_ISCI, Scenery._H_YESIL]
	var l: Array = []
	for i in mini(kisi, 3):
		# Ayaktaki, kütüğün ucunun dışında ve yanda: kütüğün içinden çıkmasın, alevi örtmesin (kör oylama 3)
		var a: float = arka + [-0.42, 0.46, -2.05][i]
		var q: Vector3 = yer.call(a, [1.7, 1.7, 2.05][i])      # oturanın uzattığı el alevin içine giriyordu
		var sp: Dictionary = (tur[(tohum + i * 2) % tur.size()] as Dictionary).duplicate()
		sp["pose"] = "sit_ground" if i < 2 else ["sohbet_iki_el", "goge_bak", "sohbet_iki_el", "goge_isaret"][tohum % 4]      # "sohbet_el" tek başına boş yumruk gibi duruyordu
		l.append([Transform3D(Basis(Vector3.UP, atan2(p.x - q.x, p.z - q.z) + [0.4, -0.4, 0.2][i]), q), sp])
	Crowd.idle_vary(Crowd.place(parent, l, false, false), {"max_mm": 2, "turn": 0.25})
	Crowd.yumusak(parent, l)


## Silah çatması: altı mızrak tepede bağlı, dibinde dayalı kalkanlar ve bir bohça (bölüğün dinlenirken çattığı silah)
static func catma(parent: Node3D, p: Vector3, tohum := 1) -> void:
	if not EsyaModel.var_mi("silah/silah_mizrak"):
		return
	var k := Node3D.new()
	k.name = "Catma"
	k.position = p
	k.rotation.y = tohum * 1.3
	parent.add_child(k)
	var xf: Array = []
	for i in 6:
		var a := TAU * i / 6.0
		var alt := Vector3(cos(a) * 0.62, 0.0, sin(a) * 0.62)
		var bag := Vector3(cos(a + 2.7) * 0.045, 1.62, sin(a + 2.7) * 0.045)
		var u := (bag - alt).normalized()
		xf.append(direk(alt, alt + u * 2.35, 0.045, i * 1.0))
	coklu(k, "silah/silah_mizrak", xf)
	Stage.rope_wrap(k, Vector3(0, 1.58, 0), 0.085, 0.0, 0.1, 4.0, 0.011, Color("a08256"))
	for i in 2:
		var a := TAU * (i * 2 + 0.5) / 6.0
		kalkan(k, Vector3(cos(a) * 0.74, 0, sin(a) * 0.74), Vector3(cos(a), 0, sin(a)), 0.36)
	esya(k, "esya_barut_torbasi", Vector3(0.05, 0, 0.1), Vector3(0.4, 0.3, 0.34), 40.0, {"ton": Color(0.8, 0.7, 0.55)})
	kati(k, Vector3(1.1, 1.8, 1.1), Vector3(0, 0.9, 0), 0.0)


static var _koz_odun := {}


## Ateşteki kütükler (xf: direk(dış uç, ateşteki uç, r)): dış ucu kabuklu, ateşe giren ucu kömürleşmiş, çatlağından kor görünen.
static func yanan_odun(kok: Node3D, xf: Array, yanik := true) -> void:
	var once := kok.get_child_count()
	coklu(kok, "esya/el/esya_kutuk", xf, {"ton": Color(0.92, 0.84, 0.76)})
	for i in range(once, kok.get_child_count()):
		var mi := kok.get_child(i) as MultiMeshInstance3D
		if mi == null:
			continue
		if not _koz_odun.has(yanik):
			var t := (xf[0] as Transform3D).affine_inverse() * mi.multimesh.get_instance_transform(0)
			var m := ShaderMaterial.new()
			m.shader = preload("res://scripts/level/koz_odun.gdshader")
			m.set_shader_parameter("boy_ekseni", Vector4(t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y))
			m.set_shader_parameter("kor", 1.0 if yanik else 0.0)
			_koz_odun[yanik] = m
		# Kömür katı: aynı ağ, kıl payı kalın (material_overlay eşdüzlem kalıp görünmüyordu)
		var kat := MultiMeshInstance3D.new()
		var mm := mi.multimesh.duplicate() as MultiMesh
		for j in xf.size():
			var t0 := (xf[j] as Transform3D).affine_inverse() * mi.multimesh.get_instance_transform(j)
			mm.set_instance_transform(j, (xf[j] as Transform3D) * Transform3D(Basis.from_scale(Vector3(1.05, 1.012, 1.05)), Vector3.ZERO) * t0)
		kat.multimesh = mm
		kat.material_override = _koz_odun[yanik]
		kat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kat.set_meta("no_bake", true)
		kok.add_child(kat)


## Yer ocağı: çevresinde yarı gömülü taşlar, ortada köz (yanan: alev; sönmüş: kül ve yarı yanmış odun). Eskiden siyah disk ve çapraz kalaslardı
static func yer_ocagi(kok: Node3D, r: float, tohum := 1, yanik := true) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum + 40
	ocak_taslari(kok, r * 1.06, int(9.0 + r * 5.0), tohum)
	koz_yatagi(kok, 0.0, r * 0.8, tohum, not yanik)
	var od: Array = []
	for i in 4:
		var a := i * TAU / 4.0 + rn.randf_range(-0.35, 0.35)
		var u := Vector3(cos(a), 0, sin(a))
		od.append(direk(u * r * 1.02 + Vector3(0, 0.05, 0), -u * r * 0.08 + Vector3(0, r * 0.3, 0), r * rn.randf_range(0.1, 0.135), rn.randf() * 3.0))
	yanan_odun(kok, od, yanik)
	if yanik:
		ates_kume(kok, 0.05, r * 0.62, r * 1.7, 1.4)


## Köz yatağı: kül lekesi, kararmış kömürler, aralarında kızaran közler (düz turuncu küre ya da disk yerine)
## sik: kömür sayısının katı (dolu mangal: 3)
static var _kul_mat: StandardMaterial3D


static func koz_yatagi(kok: Node3D, y: float, r: float, tohum := 1, sonmus := false, sik := 1.0) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var kul := MeshInstance3D.new()
	kul.mesh = Nature.detail_mesh("ash")
	if _kul_mat == null:      # ateşin dibinde kül is karası ve kahverengidir (gece ay ışığında ak mavi kâğıt gibi parlıyordu)
		_kul_mat = Nature._soft(false).duplicate() as StandardMaterial3D
		_kul_mat.albedo_color = Color(0.60, 0.51, 0.43)
	kul.material_override = _kul_mat
	kul.scale = Vector3(r * 3.1, 1.0, r * 3.1)
	kul.position.y = y + 0.012
	kul.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kul.visible = sik <= 1.0      # dolu mangalda kül görünmez
	kok.add_child(kul)
	for t in (1 if sonmus else 2):      # 0 kömür, 1 köz
		var n: int = roundi([16, 13][t] * sik)
		var xs: Array = []
		var cs: Array = []
		for i in n:
			var a := rn.randf() * TAU
			var q: float = sqrt(rn.randf()) * r * [1.05, 0.85][t]
			var k: float = r * rn.randf_range(0.2, 0.34) * [1.0, 0.8][t]
			var yy: float = y + 0.02 + 0.13 * r * maxf(0.0, 1.0 - q / r) + [0.0, 0.03 * r][t]
			xs.append(Transform3D(Basis.from_euler(Vector3(rn.randf() * TAU, rn.randf() * TAU, rn.randf() * TAU)) * Basis.from_scale(Vector3(k * 1.3, k * 0.8, k)), Vector3(cos(a) * q, yy, sin(a) * q)))
			cs.append(Color("171311").lerp(Color("3a322b"), rn.randf()) if t == 0 else Color("ff5a14").lerp(Color("a82408"), rn.randf()))
		var mi := Scenery.scatter(kok, Nature.rock(t), xs, cs, Nature.rock_material() if t == 0 else koz_mat())
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Nöbetçi mangalı: üç ayaklı dövme demir tekne, içinde köz ve alçak alev, gölgesiz sıcak ışık (gece sur yolu). Işığı döndürür
static func demir_mangal(parent: Node3D, p: Vector3, tohum := 1, enerji := 1.3) -> OmniLight3D:
	var k := Node3D.new()
	k.name = "Mangal"
	k.position = p
	k.rotation.y = tohum * 0.9
	parent.add_child(k)
	var b := Boya.new()
	b.torna(Transform3D(Basis.IDENTITY, Vector3(0, 0.42, 0)), [Vector2(0.0, 0.0), Vector2(0.12, 0.008), Vector2(0.2, 0.045), Vector2(0.245, 0.11), Vector2(0.262, 0.17), Vector2(0.275, 0.176), Vector2(0.275, 0.19), Vector2(0.255, 0.19),
		Vector2(0.235, 0.115), Vector2(0.19, 0.06), Vector2(0.0, 0.03)],
		func(t: float, _a: float, g: float) -> Color: return Color("2c2725").lerp(Color("5a4a40"), clampf(0.25 + g * 0.8 + 0.3 * float(t > 0.45 and t < 0.62), 0.0, 1.0)), 28, 0.004)
	b.kur(k, "MangalTeknesi")
	var l: Array = []
	for i in 3:
		var a := TAU * i / 3.0
		var u := Vector3(cos(a), 0, sin(a))
		l.append([u * 0.31 + Vector3(0, -0.02, 0), u * 0.235 + Vector3(0, 0.56, 0), 0.014, false, Color("2e2926")])
		var u2 := Vector3(cos(a + TAU / 3.0), 0, sin(a + TAU / 3.0))
		l.append([u * 0.288 + Vector3(0, 0.16, 0), u2 * 0.288 + Vector3(0, 0.16, 0), 0.008, false, Color("2e2926")])
	direkler(k, l, Color("2e2926"), tohum)
	# Teknenin dibi kor: ortası kızıl, kenara doğru kararan bombeli yüz (dibi gök rengi görünen boş tas gibiydi)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for h in 6:
		for i in 21:
			var u := h / 5.0
			var a := TAU * (i % 20) / 20.0
			var par := 0.5 + 0.5 * sin(a * 3.0 + u * 9.0 + tohum) * cos(a * 5.0 - u * 7.0)
			st.set_color(Color("240b06").lerp(Color("d8420c"), clampf((1.0 - u * 0.85) * (0.35 + 0.65 * par), 0.0, 1.0)))
			st.add_vertex(Vector3(cos(a) * u * 0.24, 0.545 - 0.03 * u * u, sin(a) * u * 0.24))
	for h in 5:
		for i in 20:
			var q := h * 21 + i
			for t: int in [q, q + 1, q + 22, q, q + 22, q + 21]:
				st.add_index(t)
	var kor := MeshInstance3D.new()
	kor.mesh = st.commit()
	kor.material_override = koz_mat()
	kor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.add_child(kor)
	koz_yatagi(k, 0.515, 0.205, tohum, false, 3.0)
	ates_kume(k, 0.55, 0.15, 0.3, 1.3)
	kati(k, Vector3(0.5, 0.65, 0.5), Vector3(0, 0.32, 0))
	var li := OmniLight3D.new()
	li.light_color = Color("ff9a50")
	li.light_energy = enerji
	li.omni_range = 5.5
	li.omni_attenuation = 1.3
	li.shadow_enabled = false
	li.position = Vector3(0, 1.0, 0)
	k.add_child(li)
	return li


static var _koz_mat: StandardMaterial3D
static func koz_mat() -> StandardMaterial3D:
	if _koz_mat == null:
		_koz_mat = StandardMaterial3D.new()
		_koz_mat.vertex_color_use_as_albedo = true
		_koz_mat.vertex_color_is_srgb = true
		_koz_mat.albedo_color = Color(1.25, 1.1, 1.0)
		_koz_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _koz_mat


## Toprak kâse: halka dip, dışa açılan karın, sırlı ağız. ters: yıkanmış, ağzı aşağı (p = değdiği yüzey)
static func kase(b: Boya, p: Vector3, yaw: float, k := 1.0, ters := false, ton := 0) -> void:
	var c: Color = [Color("a4603c"), Color("94542f"), Color("b0714a"), Color("865238")][ton % 4]
	var xf := _xf(p, yaw, k)
	if ters:
		xf = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * k) * Basis(Vector3.RIGHT, PI), p + Vector3(0, 0.07 * k, 0))
	b.torna(xf, [Vector2(0.0, 0.004), Vector2(0.03, 0.004), Vector2(0.033, 0.0), Vector2(0.04, 0.0), Vector2(0.041, 0.009), Vector2(0.056, 0.014), Vector2(0.075, 0.028),
			Vector2(0.087, 0.048), Vector2(0.092, 0.066), Vector2(0.09, 0.07), Vector2(0.086, 0.068), Vector2(0.08, 0.048), Vector2(0.066, 0.028), Vector2(0.04, 0.016), Vector2(0.0, 0.014)],
			func(t: float, _a: float, g: float) -> Color:
				var o := c.darkened(0.12 + 0.18 * absf(g))
				if t > 0.5 and t < 0.76:
					o = o.lerp(Color("5d3420"), 0.55)      # sırlı ağız
				elif t >= 0.76:
					o = Color("c9a56e").darkened(0.14 + 0.3 * (t - 0.76) / 0.24 + 0.1 * absf(g))
				elif t > 0.1 and t < 0.24:
					o = o.darkened(0.22)      # dip halkası
				return o, 26, 0.012)


## Üst üste kâseler (iç içe oturur, hafif kaçık)
static func kase_kule(b: Boya, p: Vector3, adet: int, rn: RandomNumberGenerator, k := 1.0, ters := false) -> void:
	for i in adet:
		kase(b, p + Vector3(rn.randf_range(-0.005, 0.005), i * 0.021 * k, rn.randf_range(-0.005, 0.005)), rn.randf() * TAU, k * rn.randf_range(0.97, 1.02), ters, rn.randi() % 4)


## Hayvan yalağı: oyma ağaç kütük (ordugâh) ya da taş tekne (şehir). xf: tabanın ortası, uzunluk x ekseni (1,8 × 0,6 × 0,5 m)
static func yalak(parent: Node3D, xf: Transform3D, tas := false, boyut := Vector3(1.8, 0.5, 0.6)) -> void:
	var L := boyut.x * 0.5
	var R := boyut.z * 0.5
	var H := boyut.y
	var t := minf(0.075, R * 0.27)
	var us := 0.42 if tas else 0.9
	var taban := 0.0 if tas else 0.09
	var nz := FastNoiseLite.new()
	nz.seed = 3
	nz.frequency = 2.2
	var kes := func(r: float, dip: float) -> Array:
		var o: Array = []
		for i in 15:
			var a := PI * i / 14.0
			o.append(Vector2(-r * signf(cos(a)) * pow(absf(cos(a)), us), H - (H - dip) * pow(sin(a), us)))
		return o
	var dis: Array = kes.call(R, taban)
	var ic: Array = kes.call(R - t, taban + minf(0.1, H * 0.2))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := [0]
	var ton := Color("a39a88") if tas else Color("7c5e40")
	var ko := func(p: Vector3, koyu: float) -> void:
		var g := nz.get_noise_3dv(p * 2.0)
		var q := p + p.normalized() * g * (0.02 if tas else 0.012)
		st.set_color(ton.darkened(clampf(koyu + g * 0.25 + 0.25 * smoothstep(0.2, 0.0, p.y), 0.0, 0.8)))
		st.set_uv(Vector2((p.z + p.y) * 1.2, p.x / 1.3))
		st.add_vertex(q)
	var serit := func(pr: Array, x0: float, x1: float, koyu: float) -> void:
		var N := 8
		for j in N + 1:
			for v: Vector2 in pr:
				ko.call(Vector3(lerpf(x0, x1, float(j) / N), v.y, v.x), koyu)
		for j in N:
			for i in pr.size() - 1:
				var a: int = n[0] + j * pr.size() + i
				for k: int in [a, a + pr.size(), a + 1, a + 1, a + pr.size(), a + pr.size() + 1]:
					st.add_index(k)
		n[0] += (N + 1) * pr.size()
	var yelpaze := func(pr: Array, x: float, koyu: float) -> void:
		ko.call(Vector3(x, H, 0), koyu)
		for v: Vector2 in pr:
			ko.call(Vector3(x, v.y, v.x), koyu)
		for i in pr.size() - 1:
			for k: int in [n[0], n[0] + i + 1, n[0] + i + 2]:
				st.add_index(k)
		n[0] += pr.size() + 1
	serit.call(dis, -L, L, 0.05)
	serit.call(ic, -L + 0.12, L - 0.12, 0.35)
	serit.call([dis[0], ic[0]], -L + 0.12, L - 0.12, -0.05)
	serit.call([ic[14], dis[14]], -L + 0.12, L - 0.12, -0.05)
	for s: float in [-1.0, 1.0]:
		serit.call([dis[0], dis[14]], s * (L - 0.12), s * L, -0.05)
		yelpaze.call(dis, s * L, 0.0)
		yelpaze.call(ic, s * (L - 0.12), 0.35)
	st.generate_normals()
	var kok := Node3D.new()
	kok.name = "Yalak"
	kok.transform = xf
	parent.add_child(kok)
	if _yalak_mat.is_empty():
		for m0: StandardMaterial3D in [damar_mat(), Nature.rock_material()]:
			var m := m0.duplicate() as StandardMaterial3D
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			_yalak_mat.append(m)
		var su := StandardMaterial3D.new()
		su.albedo_color = Color("2f3d36")
		su.roughness = 0.06
		su.metallic_specular = 0.7
		su.cull_mode = BaseMaterial3D.CULL_DISABLED
		_yalak_mat.append(su)
	_ag(kok, st, _yalak_mat[1 if tas else 0], "Govde")
	var sy := H - minf(0.085, H * 0.2)
	var sw := (R - t) * 0.98
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3(-L + 0.12, sy, -sw), Vector3(L - 0.12, sy, -sw), Vector3(L - 0.12, sy, sw), Vector3(-L + 0.12, sy, sw)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
	for k: int in [0, 1, 2, 0, 2, 3]:
		st.add_index(k)
	_ag(kok, st, _yalak_mat[2], "Su")
	if not tas:      # altında iki takoz kütük
		direkler(kok, [[Vector3(-L * 0.62, 0.05, -R - 0.05), Vector3(-L * 0.62, 0.05, R + 0.05), 0.07], [Vector3(L * 0.62, 0.05, -R - 0.05), Vector3(L * 0.62, 0.05, R + 0.05), 0.07]], Color("6b4f36"), 5)


static var _yalak_mat: Array = []


## Hasır siper sepeti (gabion): dikey kazıkların arasına dolanan dal örgüsü, ağzında kabarık toprak ve taşlar. Birim ağ
## (yarıçap 1, boy 1; taban y = 0). Eskisi üç çemberli düz silindirdi: uzaktan kum torbası yığını gibi duruyordu.
static var _sepet_ag: ArrayMesh
static func sepet_ag() -> ArrayMesh:
	if _sepet_ag:
		return _sepet_ag
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rn := RandomNumberGenerator.new()
	rn.seed = 14
	var KAZIK := 10      # çift olmalı: örgü dalgası dikişte birleşsin
	var SEG := KAZIK * 4
	var SIRA := 17
	var n := 0
	var ton: Array = []
	for j in SIRA:
		ton.append(Color("7a6a4e").lerp(Color("54452f"), rn.randf()).lightened(rn.randf_range(0.0, 0.07)))      # kurumuş, boz dal (meşale ışığında turuncu plastikti)
	for j in SIRA:      # her sıra kendi yuvarlak dalı: alt ve üst kenarı içeride (oyuk gölgesi), ortası dışarıda
		for h in 3:
			for i in SEG + 1:
				var a := TAU * i / SEG
				var orgu := cos(a * KAZIK * 0.5 + PI * (j % 2)) * 0.036
				var r := 0.95 + orgu + (0.022 if h == 1 else -0.016) + 0.05 * sin(PI * (j + h * 0.5) / SIRA)
				var d := Vector3(cos(a), 0, sin(a))
				st.set_color((ton[j] as Color).darkened(0.0 if h == 1 else 0.26).darkened(0.18 if orgu < -0.02 else 0.0))
				st.set_normal((d + Vector3(0, (h - 1) * 0.7, 0)).normalized())
				st.add_vertex(d * r + Vector3(0, (j + h * 0.5) / SIRA * 0.96, 0))
		for h in 2:
			for i in SEG:
				var p := n + h * (SEG + 1) + i
				for k: int in [p, p + 1, p + SEG + 1, p + 1, p + SEG + 2, p + SEG + 1]:
					st.add_index(k)
		n += 3 * (SEG + 1)
	for i in 17:      # içindeki toprak, dalların arasından koyu görünür (yakından bakınca küfenin içi boştu, arkası görünüyordu)
		var a := TAU * i / 16.0
		var d := Vector3(cos(a), 0, sin(a))
		for y: float in [0.0, 0.96]:
			st.set_color(Color("33281b").lerp(Color("4a3b28"), y))
			st.set_normal(d)
			st.add_vertex(d * 0.895 + Vector3(0, y, 0))
	for i in 16:
		var p := n + i * 2
		for k: int in [p, p + 2, p + 1, p + 2, p + 3, p + 1]:
			st.add_index(k)
	n += 34
	for k in KAZIK:      # kazıklar dipten ağzın üstüne, dallar bir önünden bir ardından geçer (yalnız uçları vardı, havada duruyordu)
		var a := TAU * k / KAZIK
		var c := Vector3(cos(a), 0, sin(a)) * 0.965
		var ust := rn.randf_range(1.02, 1.1)
		for h in 2:
			for i in 5:
				var b := TAU * i / 5.0
				var d := Vector3(cos(b), 0, sin(b))
				st.set_color(Color("5f4c34").lightened(0.16 * h))
				st.set_normal(d)
				st.add_vertex(c + d * (0.046 if h == 0 else 0.036) + Vector3(0, ust * h, 0))
		for i in 5:
			var p := n + i
			var q := n + (i + 1) % 5
			for v: int in [p, q, p + 5, q, q + 5, p + 5]:
				st.add_index(v)
		for v: int in [n + 5, n + 6, n + 7, n + 5, n + 7, n + 8, n + 5, n + 8, n + 9]:
			st.add_index(v)
		n += 10
	# toprak: yumuşak, topaklı tümsek (sivri çadır tepeleri gibiydi)
	var nz := FastNoiseLite.new()
	nz.seed = 15
	nz.frequency = 1.0
	var boy := func(x: float, z: float) -> float:
		return 0.93 + 0.2 * (1.0 - minf(x * x + z * z, 1.0)) + 0.07 * nz.get_noise_2d(x * 1.6, z * 1.6) + 0.022 * nz.get_noise_2d(x * 6.5 + 9.0, z * 6.5)
	for j in 8:
		for i in 23:
			var a := TAU * i / 22.0
			var r: float = [0.965, 0.88, 0.76, 0.62, 0.47, 0.31, 0.15, 0.0][j]
			var x := cos(a) * r
			var z := sin(a) * r
			var y: float = boy.call(x, z)
			st.set_color(Color("6a573d").lerp(Color("4b3b28"), clampf(0.45 + nz.get_noise_2d(x * 5.0 + 3.0, z * 5.0) * 1.1, 0.0, 1.0)))
			st.set_normal(Vector3(y - float(boy.call(x + 0.05, z)), 0.05, y - float(boy.call(x, z + 0.05))).normalized())
			st.add_vertex(Vector3(x, y, z))
	for j in 7:
		for i in 22:
			var p := n + j * 23 + i
			for v: int in [p, p + 1, p + 23, p + 1, p + 24, p + 23]:
				st.add_index(v)
	_sepet_ag = st.commit()
	return _sepet_ag


## xf: [Transform3D, …] (ölçek: yarıçap, boy, yarıçap)
static func sepetler(parent: Node3D, xf: Array) -> void:
	if xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sepet_ag()
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Boya.erzak_mat()
	mi.set_meta("xforms", xf)
	parent.add_child(mi)


## Gülle çukuru: dışa savrulmuş toprağın kabarık, dişli dudağı; ortası koyu ve taze toprak; kenarı ovaya karışır (saydam).
## Birim yarıçap, dudak ~0,17 m. Eskisi düz gri çokgen kapaktı.
static var _cukur_ag: ArrayMesh
static var _cukur_mat: StandardMaterial3D
static func cukur_ag() -> ArrayMesh:
	if _cukur_ag:
		return _cukur_ag
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nz := FastNoiseLite.new()
	nz.seed = 9
	nz.frequency = 1.6
	var hal := [[1.45, 0.012, 0.0, "6d5b41"], [1.12, 0.03, 0.75, "6d5b41"], [0.92, 0.12, 1.0, "77634a"], [0.78, 0.17, 1.0, "705c42"], [0.62, 0.1, 1.0, "52422f"],
		[0.42, 0.035, 1.0, "3f3326"], [0.2, 0.02, 1.0, "382d22"], [0.0, 0.018, 1.0, "382d22"]]
	var SEG := 22
	for h: Array in hal:
		for i in SEG + 1:
			var a := TAU * i / SEG
			var d := Vector3(cos(a), 0, sin(a))
			var g := nz.get_noise_2d(d.x * 1.4 + float(h[0]), d.z * 1.4)
			var r: float = float(h[0]) * (1.0 + 0.3 * g)
			var c := Color(String(h[3])).lightened(0.12 * nz.get_noise_2d(d.x * 5.0, d.z * 5.0 + r * 4.0))
			c.a = h[2]
			st.set_color(c)
			st.add_vertex(d * r + Vector3(0, float(h[1]) * (1.0 + 1.1 * nz.get_noise_2d(d.x * 3.0 + 4.0, d.z * 3.0)), 0))
	for j in hal.size() - 1:
		for i in SEG:
			var p := j * (SEG + 1) + i
			for v: int in [p, p + 1, p + SEG + 1, p + 1, p + SEG + 2, p + SEG + 1]:
				st.add_index(v)
	st.generate_normals()
	_cukur_ag = st.commit()
	return _cukur_ag


static func cukur_mat() -> StandardMaterial3D:
	if _cukur_mat == null:
		_cukur_mat = Boya.erzak_mat().duplicate()
		_cukur_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cukur_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		# Topaklı toprak: taneli doku ve kabartı (düz köşe rengi kum tepesi gibi duruyordu)
		_cukur_mat.albedo_texture = load("res://scripts/level/nature.gd")._kaya_doku()
		_cukur_mat.uv1_triplanar = true
		_cukur_mat.uv1_scale = Vector3.ONE * 0.9
		var nt := NoiseTexture2D.new()
		nt.width = 256
		nt.height = 256
		nt.seamless = true
		nt.as_normal_map = true
		nt.bump_strength = 14.0
		var fn := FastNoiseLite.new()
		fn.seed = 5
		fn.frequency = 0.035
		fn.fractal_octaves = 5
		nt.noise = fn
		_cukur_mat.normal_enabled = true
		_cukur_mat.normal_texture = nt
		_cukur_mat.normal_scale = 1.3
		_cukur_mat.roughness = 1.0
	return _cukur_mat


## Ocağın üstünde pişen kazan (oylama 1: eski "kazan" modeli köşeli, mor lekeli ve boştu): yuvarlak bakır kazan, demir
## sacayağı, ağzına yakın çorba (içinde nohut, soğan, ot), altında çatılı odun, kor ve alev. cap: kazanın çapı (m).
## opts: icerik (Color; saydamsa boş), ates (bool), ayak (sacayağı boyu)
static func kazan(parent: Node3D, pos: Vector3, cap: float, yaw := 0.0, opts := {}) -> Node3D:
	if not acik() or not EsyaModel.var_mi("esya_kazan"):
		return null
	var kok := Node3D.new()
	kok.name = "Kazan"
	kok.position = pos
	kok.rotation_degrees.y = yaw
	parent.add_child(kok)
	var lh: float = opts.get("ayak", 0.3)
	var r := cap * 0.5
	var h := cap * 0.74
	esya(kok, "esya_kazan", Vector3(0, lh, 0), Vector3(cap, h, cap), 0.0, {"doygunluk": opts.get("doygunluk", 0.82), "ton": opts.get("ton", Color(1.0, 0.9, 0.82))})
	var demir := Color("3a3532")
	var ay: Array = []
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		ay.append([d * r * 0.98 + Vector3(0, -0.02, 0), d * r * 0.72 + Vector3(0, lh + h * 0.12, 0), 0.02])
	direkler(kok, ay, demir, 5)
	var hal := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r * 0.7
	tm.outer_radius = r * 0.7 + 0.035
	tm.rings = 28
	tm.ring_segments = 8
	hal.mesh = tm
	hal.position.y = lh + h * 0.08
	hal.material_override = Props.mat(demir, 0.0, false, "", false)
	kok.add_child(hal)
	var ic: Color = opts.get("icerik", Color("a8763a"))
	if ic.a > 0.5:
		corba(kok, Vector3(0, lh + h * 0.86, 0), r * 0.8, ic, int(absf(pos.x * 7.0 + pos.z * 3.0)))
	if opts.get("ates", true):
		var od: Array = []
		for i in 6:
			var a := TAU * i / 6.0 + 0.7
			var u := Vector3(cos(a), 0, sin(a)) * r * (1.02 if i % 2 == 0 else 0.86)
			od.append(direk(u + Vector3(0, 0.05, 0), Vector3(-u.x * 0.15, 0.1 + 0.03 * (i % 3), -u.z * 0.15), 0.045, i * 1.1))
		yanan_odun(kok, od)
		koz_yatagi(kok, 0.0, r * 0.72, int(absf(pos.x * 5.0 + pos.z * 3.0)) + 1)
		ates_kume(kok, 0.06, r * 0.92, lh * 1.75, 1.15)      # kazanın dibini yalayan alevler
	return kok


## Kaynayan çorba yüzeyi: kenarı koyu, ortası kabarcıklı; üstünde yüzen nohut, soğan ve ot
static func corba(parent: Node3D, pos: Vector3, r: float, renk: Color, tohum := 1) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 3.2 / maxf(r, 0.1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 7:
		for i in 25:
			var a := TAU * i / 24.0
			var k := j / 6.0
			var g := nz.get_noise_2d(cos(a) * r * k, sin(a) * r * k)
			st.set_color(renk.lightened(0.16 * maxf(g, 0.0)).darkened(0.35 * smoothstep(0.75, 1.0, k) + 0.2 * maxf(-g, 0.0)))
			st.set_normal(Vector3(-g * 0.5, 1, g * 0.4).normalized())
			st.add_vertex(Vector3(cos(a) * r * k, 0.012 * g * r * 2.0, sin(a) * r * k))
	for j in 6:
		for i in 24:
			var p := j * 25 + i
			for v: int in [p, p + 25, p + 1, p + 1, p + 25, p + 26]:
				st.add_index(v)
	var y := MeshInstance3D.new()
	y.mesh = st.commit()
	y.position = pos
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.55      # 0,28 / 0,55: güneşe karşı bakınca bütün çorba süt gibi bembeyaz parlıyordu
	m.metallic_specular = 0.25
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	y.material_override = m
	parent.add_child(y)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var tane := SphereMesh.new()
	tane.radius = 0.5
	tane.height = 1.0
	tane.radial_segments = 8
	tane.rings = 5
	mm.mesh = tane
	mm.instance_count = 26
	for i in 26:
		var a := rn.randf() * TAU
		var q := sqrt(rn.randf()) * r * 0.86
		var b := rn.randf_range(0.05, 0.085) * clampf(r * 2.0, 0.35, 1.2)
		var t := i % 4
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rn.randf() * TAU) * Basis.from_scale(Vector3(b, b * [0.7, 0.3, 0.22, 0.6][t], b * [1.0, 1.5, 0.5, 1.1][t])), pos + Vector3(cos(a) * q, 0.004, sin(a) * q)))
		mm.set_instance_color(i, [Color("d9b56a"), Color("e6d3b0"), Color("5f7a32"), Color("a8522c")][t].darkened(rn.randf() * 0.25))
	var ti := MultiMeshInstance3D.new()
	ti.multimesh = mm
	var mt := m.duplicate() as StandardMaterial3D
	mt.roughness = 0.6
	ti.material_override = mt
	parent.add_child(ti)


## Kalas (oylama 1: "kızak ve kalaslar düz renkli kutu, damar, pah, kir yok"): kenarı pahlı, damarlı ağaç; her çağrı tek
## çoklu ağ. l: [[Vector3 ölçü, Vector3 yer, Color, Vector3 derece ya da Basis], …] ya da [Transform3D (birim kutu), Color]
static var _kalas_ag: ArrayMesh
static var _kalas_mat: ShaderMaterial
static func kalas_ag() -> ArrayMesh:
	if _kalas_ag:
		return _kalas_ag
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var E := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var n := [0]
	var kose := func(p: Vector3, yuz: int, nn: Vector3, kenar: float) -> void:
		st.set_normal(nn)
		st.set_uv2(Vector2(yuz, kenar))
		st.add_vertex(p * 0.5)
	var dortgen := func(ps: Array, ys: Array, nn: Vector3, kenar: float) -> void:
		for i in 4:
			kose.call(ps[i], ys[i], nn, kenar)
		# Yüz yönü: normalin tersinden bakınca saat yönü (Godot ön yüzü)
		var ters: bool = ((ps[1] - ps[0]) as Vector3).cross(ps[2] - ps[0]).dot(nn) > 0.0
		for k: int in ([0, 2, 1, 0, 3, 2] if ters else [0, 1, 2, 0, 2, 3]):
			st.add_index(n[0] + k)
		n[0] += 4
	for a in 3:
		var u: Vector3 = E[(a + 1) % 3]
		var v: Vector3 = E[(a + 2) % 3]
		for s: float in [-1.0, 1.0]:
			var f: Vector3 = E[a] * s
			dortgen.call([f - u - v, f + u - v, f + u + v, f - u + v], [a, a, a, a], f, 0.0)
	for a in 3:      # 12 kenar pahı: a ekseni boyunca, b ve c yüzleri arasında
		var b := (a + 1) % 3
		var c := (a + 2) % 3
		for sb: float in [-1.0, 1.0]:
			for sc: float in [-1.0, 1.0]:
				var q: Vector3 = E[b] * sb + E[c] * sc
				var nn := q.normalized()
				# Köşe konumu aynı; hangi yüze ait olduğu (içeri çekilme) gölgelendiricide ayrılır
				var i0: int = n[0]
				for y: Array in [[-1.0, b], [1.0, b], [1.0, c], [-1.0, c]]:
					kose.call(E[a] * float(y[0]) + q, y[1], nn, 1.0)
				var p0: Vector3 = E[a] * -1.0 + E[b] * sb
				var p1: Vector3 = E[a] + E[b] * sb
				var p2: Vector3 = E[a] + E[c] * sc
				var ters: bool = (p1 - p0).cross(p2 - p0).dot(nn) > 0.0
				for k: int in ([0, 2, 1, 0, 3, 2] if ters else [0, 1, 2, 0, 2, 3]):
					st.add_index(i0 + k)
				n[0] += 4
	_kalas_ag = st.commit()
	return _kalas_ag


static func kalaslar(parent: Node3D, l: Array) -> MultiMeshInstance3D:
	if l.is_empty():
		return null
	if _kalas_mat == null:
		_kalas_mat = ShaderMaterial.new()
		_kalas_mat.shader = preload("res://scripts/level/kalas.gdshader")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = kalas_ag()
	mm.instance_count = l.size()
	var xs: Array = []
	for i in l.size():
		var o: Array = l[i]
		var xf: Transform3D = o[0] if o[0] is Transform3D else kalas_xf(o[0], o[1], o[3] if o.size() > 3 else Vector3.ZERO)
		xs.append(xf)
		mm.set_instance_transform(i, xf)
		mm.set_instance_color(i, (o[1] if o[0] is Transform3D else o[2]) as Color)
	var mi := MultiMeshInstance3D.new()
	mi.name = "Kalaslar"
	mi.multimesh = mm
	mi.material_override = _kalas_mat
	mi.set_meta("xforms", xs)
	mi.set_meta("no_bake", true)
	parent.add_child(mi)
	return mi


## Ölçü ve yerden birim kutunun dönüşümü: uzun eksen yerel x olur (damar onun boyunca)
static func kalas_xf(boy: Vector3, pos: Vector3, egim: Variant = Vector3.ZERO) -> Transform3D:
	var b: Basis = egim if egim is Basis else Basis.from_euler((egim as Vector3) * (PI / 180.0))
	var e := boy.max_axis_index()
	var x: Vector3 = b[e] * boy[e]
	var y: Vector3 = b[(e + 1) % 3] * boy[(e + 1) % 3]
	var z: Vector3 = b[(e + 2) % 3] * boy[(e + 2) % 3]
	return Transform3D(Basis(x, y, z), pos)


## Siperin toprak seti: yığma toprağın dalgalı sırtı, dibinde çiğnenmiş ve ovaya karışan şerit (oylama 1: düz kahverengi
## prizma ve gri levhaydı). x ekseni boyunca l metre; ön yüzü -z; tepe ~1,9 m, z -5,6 … +2,8
static func toprak_set(l: float, tohum: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 0.35
	var pr := [[-5.8, 0.015, 0.0, "5c4d38"], [-4.9, 0.03, 0.9, "54452f"], [-3.6, 0.02, 1.0, "44372a"], [-2.5, 0.06, 1.0, "4a3c2c"], [-1.7, 0.55, 1.0, "66543c"],
		[-0.9, 1.35, 1.0, "725f45"], [-0.2, 1.8, 1.0, "7b684c"], [0.4, 1.78, 1.0, "75634a"], [1.2, 1.05, 1.0, "6b5a41"], [2.0, 0.35, 1.0, "655640"], [2.9, 0.012, 0.0, "655640"]]
	var nx := maxi(3, int(l / 1.1))
	for i in nx + 1:
		var x := -l * 0.5 + l * i / float(nx)
		var uc := smoothstep(0.0, 2.6, minf(x + l * 0.5, l * 0.5 - x))      # uçlar alçalıp biter
		for q: Array in pr:
			var z: float = q[0]
			var g := nz.get_noise_2d(x, z * 1.4)
			var g2 := nz.get_noise_2d(x * 4.0 + 50.0, z * 4.0)
			var y: float = q[1]
			if y > 0.1:
				y = maxf(0.02, y * (0.25 + 0.75 * uc) * (1.0 + 0.32 * g) + 0.12 * g2)
			var c := Color(String(q[3])).lightened(maxf(0.0, 0.22 * g2)).darkened(maxf(0.0, -0.25 * g2))
			if y > 1.0:
				c = c.lerp(Color("7f7a4c"), 0.35 * maxf(0.0, g + 0.2))      # sırtta tutunan ot
			c.a = q[2]
			st.set_color(c)
			st.add_vertex(Vector3(x + 0.25 * g2, y, z + 0.4 * g))
	var w := pr.size()
	for i in nx:
		for j in w - 1:
			var p := i * w + j
			for v: int in [p, p + w, p + 1, p + 1, p + w, p + w + 1]:
				st.add_index(v)
	st.generate_normals()
	return st.commit()
