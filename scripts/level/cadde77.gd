extends RefCounted
## 1977 · Kurtuluş'ta mahalle caddesi (Bölüm 15). Cepheler, dükkânlar, gazete kulübesi, Çınaraltı Kahvesi ve Emniyet Sigorta'nın
## içi. Eskiden düz kutulardı (pencere levha, araba kutu, kulübe dört tahta) ve üç esnafın modeli olmadığı için bütün sahne eski kukla
## insanlarla açılıyordu. Cephe parçaları düğün avlusuyla ortak (dugun.gd).

const D := preload("res://scripts/level/dugun.gd")
const Ofis := preload("res://scripts/level/ofis.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Koridor := preload("res://scripts/level/buro_koridor.gd")
const CEVIZ := Color("5f3c22")
const CEVIZ_K := Color("422818")
const MERMER := Color("dcd8ce")


static func _t(p: Vector3, yaw := 0.0, egim := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_euler(egim), p)


# ---------------------------------------------------------------- zemin

static var _yol_mat := {}

static func yol_mat(tur: int) -> ShaderMaterial:
	if not _yol_mat.has(tur):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/level/cadde77_yol.gdshader")
		m.set_shader_parameter("tur", tur)
		m.set_shader_parameter("siva", Dressing.siva_doku())
		_yol_mat[tur] = m
	return _yol_mat[tur]


static func _duzlem(ata: Node3D, c: Vector3, s: Vector2, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Zemin"
	var pm := PlaneMesh.new()
	pm.size = s
	mi.mesh = pm
	mi.position = c
	mi.material_override = m
	mi.set_meta("no_bake", true)
	ata.add_child(mi)


## Parke taşı yol, karo kaldırım, taş bordür, su gideri
static func zemin(ata: Node3D) -> void:
	Mutfak.kati(ata, Vector3(90, 0.2, 30), Vector3(0, -0.1, 0))
	_duzlem(ata, Vector3.ZERO, Vector2(90, 6.0), yol_mat(0))
	for z: float in [-1.0, 1.0]:
		_duzlem(ata, Vector3(0, 0.012, z * 4.15), Vector2(90, 2.3), yol_mat(1))
		var o := Ofis.new()
		for i in 75:
			o.kutu(_t(Vector3(-44.4 + i * 1.2, 0.02, z * 3.02)), Vector3(1.185, 0.1, 0.17), 0.022, Color("a39c8e").darkened(0.05 * ((i * 7) % 4)))
		for x: float in [-27.0, -14.5, 1.0, 13.0, 27.5]:
			o.kutu(_t(Vector3(x, 0.004, z * 2.72)), Vector3(0.6, 0.012, 0.36), 0.003, Color("34363a"))
			for k in 8:
				o.kutu(_t(Vector3(x - 0.245 + k * 0.07, 0.011, z * 2.72)), Vector3(0.026, 0.004, 0.28), 0.001, Color("101114"))
		o.kur(ata)


# ---------------------------------------------------------------- apartman

static func _duvar(ata: Node3D, boy: Vector3, p: Vector3, renk: Color, ic := false) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Siva"
	var bm := BoxMesh.new()
	bm.size = boy
	mi.mesh = bm
	mi.position = p
	mi.material_override = D.duvar_mat(renk, ic)
	mi.set_meta("no_bake", true)
	ata.add_child(mi)


## Tek apartman: yerel x0..x1, yüzü +z. acik: zemin katta boş aralıklar [a, b] (dükkân); dolu: penceresiz aralıklar (afiş)
static func apartman(yan: Node3D, x0: float, x1: float, kat: int, boya: Color, dogr: Color, r: RandomNumberGenerator, acik: Array = [], dolu: Array = [], uzak := false) -> void:
	var o := Ofis.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := x1 - x0
	var xc := (x0 + x1) * 0.5
	var h := kat * 3.0 + 0.5 + r.randf() * 0.7
	var acik_tum := acik.size() == 1 and float(acik[0][0]) <= x0 + 0.01 and float(acik[0][1]) >= x1 - 0.01
	# duvarlar: üst katlar tek parça, zemin kat dükkân boşluklarının arasında
	_duvar(yan, Vector3(w, h - 3.0, 7.0), Vector3(xc, 3.0 + (h - 3.0) * 0.5, -3.5), boya)
	var bas := x0
	for a: Array in acik + [[x1, x1]]:
		if float(a[0]) - bas > 0.02:
			_duvar(yan, Vector3(float(a[0]) - bas, 3.0, 7.0), Vector3((bas + float(a[0])) * 0.5, 1.5, -3.5), boya)
			o.kutu(_t(Vector3((bas + float(a[0])) * 0.5, 0.36, 0.03)), Vector3(float(a[0]) - bas, 0.72, 0.1), 0.012, Color("8f8778").lerp(boya, 0.25))
			o.kutu(_t(Vector3((bas + float(a[0])) * 0.5, 0.74, 0.05)), Vector3(float(a[0]) - bas, 0.06, 0.14), 0.012, Color("a9a08e"))
			Mutfak.kati(yan, Vector3(float(a[0]) - bas, 3.0, 7.0), Vector3((bas + float(a[0])) * 0.5, 1.5, -3.5))
		bas = float(a[1])
	for k in range(1, kat):
		o.kutu(_t(Vector3(xc, 3.0 * k + (0.06 if k > 1 else 0.12), 0.03)), Vector3(w - 0.02, 0.16 if k > 1 else 0.24, 0.12), 0.02, boya.lightened(0.2))
	o.kutu(_t(Vector3(xc, h - 0.02, 0.2)), Vector3(w + 0.06, 0.16, 0.62), 0.03, boya.lightened(0.24))
	o.kutu(_t(Vector3(xc, h - 0.18, 0.12)), Vector3(w, 0.16, 0.4), 0.03, boya.darkened(0.1))
	# köşe taşları
	if not uzak:
		for k in int((h - 3.4) / 0.62):
			for s: float in [-1.0, 1.0]:
				var tw := 0.34 if k % 2 == 0 else 0.24
				o.kutu(_t(Vector3((x0 if s < 0.0 else x1) - s * tw * 0.5, 3.5 + k * 0.62, 0.015)), Vector3(tw, 0.56, 0.05), 0.012, boya.lightened(0.14))
		var bx := x0 + 0.55
		if not acik_tum:
			o.boru(Vector3(bx, 0.12, 0.14), Vector3(bx, h - 0.3, 0.14), 0.045, Color("8a9094"), "mat", 9)
			for k in kat:
				o.kutu(_t(Vector3(bx, 3.6 + k * 2.4, 0.09)), Vector3(0.14, 0.05, 0.16), 0.008, D.DEMIR)
	# anten, baca
	var ax := xc + r.randf_range(-w * 0.3, w * 0.3)
	o.boru(Vector3(ax, h, -1.0), Vector3(ax, h + 2.2, -1.0), 0.02, Color("9aa0a4"), "parlak", 6)
	for k in 6:
		o.boru(Vector3(ax - 0.5 + k * 0.05, h + 2.1, -1.5 + k * 0.22), Vector3(ax + 0.5 - k * 0.05, h + 2.1, -1.5 + k * 0.22), 0.008, Color("b4babe"), "parlak", 4)
	o.boru(Vector3(ax, h + 2.1, -1.55), Vector3(ax, h + 2.1, -0.35), 0.01, Color("b4babe"), "parlak", 4)
	var cx := xc - signf(ax - xc + 0.01) * w * 0.25
	o.kutu(_t(Vector3(cx, h + 0.55, -1.4)), Vector3(0.6, 1.3, 0.6), 0.02, Color("a0604a"))
	o.kutu(_t(Vector3(cx, h + 1.24, -1.4)), Vector3(0.74, 0.12, 0.74), 0.02, Color("8a8274"))
	# pencereler
	var n := maxi(1, int(w / 2.9))
	var ad := w / n
	var bk := n / 2
	var kapi := -1
	for i in n:
		var x := x0 + ad * (i + 0.5)
		if _bos(x, 0.95, acik) and _bos(x, 0.95, dolu):
			kapi = i if kapi < 0 or i == bk else kapi
	for k in kat:
		for i in n:
			var x := x0 + ad * (i + 0.5)
			if k == 0:
				if not _bos(x, 0.95, acik) or not _bos(x, 0.85, dolu):
					continue
				if i == kapi:
					D._kapi(o, st, x, r)
					continue
				D._pencere(o, st, x, 1.72, 1.2, 1.45, false, r, dogr)
				for q in 8:
					o.boru(Vector3(x - 0.54 + q * 0.154, 0.98, 0.18), Vector3(x - 0.54 + q * 0.154, 2.46, 0.18), 0.0085, D.DEMIR, "parlak", 4)
				for yy: float in [1.04, 1.72, 2.4]:
					o.boru(Vector3(x - 0.62, yy, 0.18), Vector3(x + 0.62, yy, 0.18), 0.011, D.DEMIR, "parlak", 4)
			elif i == bk and n > 1 and not uzak and (k + int(x0)) % 2 == 0:
				D._balkon(o, st, x, k * 3.0 + 0.2, false, r, [D.DEMIR, Color("35506a"), Color("3d5a48")][absi(int(x0)) % 3])
				if r.randf() < 0.6:
					D.camasir(yan, Vector3(x - 1.15, k * 3.0 + 2.25, 0.9), Vector3(x + 1.15, k * 3.0 + 2.25, 0.9), r)
			else:
				var pw := 1.15 if r.randf() < 0.75 else 0.95
				D._pencere(o, st, x, k * 3.0 + 1.75, pw, 1.5, false, r, dogr)
				if uzak:
					continue
				var c := r.randf()
				if c < 0.3:
					_panjur(o, x, k * 3.0 + 1.75, pw, [Color("4d6b58"), Color("6b4a34"), Color("5a6f7c")][absi(int(x0 * 3.0)) % 3])
				elif c < 0.52:
					for q in 2:
						D.saksi(o, Vector3(x - 0.24 + q * 0.48, k * 3.0 + 0.98, 0.13), 0.62, r)
	o.kur(yan)
	var mi := MeshInstance3D.new()
	mi.name = "Camlar"
	mi.mesh = st.commit()
	mi.material_override = D._pencere_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_bake", true)
	yan.add_child(mi)


static func _bos(x: float, yari: float, ara: Array) -> bool:
	for a: Array in ara:
		if x + yari > float(a[0]) and x - yari < float(a[1]):
			return false
	return true


## Açık ahşap panjur: iki kanat, çıtaları eğik
static func _panjur(o: Ofis, x: float, y: float, w: float, renk: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var c := x + s * (w * 0.5 + 0.4)
		for e: float in [-1.0, 1.0]:
			o.kutu(_t(Vector3(c + e * 0.255, y, 0.075)), Vector3(0.06, 1.5, 0.045), 0.008, renk)
			o.kutu(_t(Vector3(c, y + e * 0.72, 0.075)), Vector3(0.56, 0.07, 0.045), 0.008, renk)
		o.kutu(_t(Vector3(c, y, 0.075)), Vector3(0.5, 0.06, 0.045), 0.008, renk)
		for k in 18:
			var yy := y - 0.64 + k * 0.0755
			o.kutu(_t(Vector3(c, yy, 0.07), 0.0, Vector3(0.6, 0, 0)), Vector3(0.46, 0.058, 0.012), 0.003, renk.darkened(0.08))


# ---------------------------------------------------------------- dükkân

## Çizgili tente: dalgalı saçak, iki demir kol. Yerel x ortası c, w en, y üst kenar, d çıkıntı
static func tente(ata: Node3D, c: Vector3, w: float, d: float, dus: float, r1: Color, r2: Color) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(w / 0.3)
	n += 1 - n % 2
	for i in n:
		var renk := r1 if i % 2 == 0 else r2
		var a := c.x - w * 0.5 + i * w / n
		var b := a + w / n
		var once := Vector2(0, 0)
		for k in 8:
			var t := (k + 1) / 8.0
			var u := Vector2(d * t, -dus * t - 0.05 * sin(t * PI))
			var q := [Vector3(a, c.y + once.y, c.z + once.x), Vector3(b, c.y + once.y, c.z + once.x), Vector3(b, c.y + u.y, c.z + u.x), Vector3(a, c.y + u.y, c.z + u.x)]
			for j in [0, 1, 2, 0, 2, 3]:
				s.set_color(renk)
				s.add_vertex(q[j])
			once = u
		# dilimli saçak
		var m := (a + b) * 0.5
		var y0 := c.y - dus
		var z0 := c.z + d
		for k in 8:
			var a0 := PI * k / 8.0
			var a1 := PI * (k + 1) / 8.0
			var v := [Vector3(m, y0 - 0.1, z0 + 0.015), Vector3(m - cos(a0) * w / n * 0.5, y0 - 0.1 - sin(a0) * 0.09, z0 + 0.02), Vector3(m - cos(a1) * w / n * 0.5, y0 - 0.1 - sin(a1) * 0.09, z0 + 0.02)]
			for p: Vector3 in v:
				s.set_color(renk)
				s.add_vertex(p)
		for p: Vector3 in [Vector3(a, y0, z0), Vector3(b, y0, z0), Vector3(b, y0 - 0.1, z0 + 0.02), Vector3(a, y0, z0), Vector3(b, y0 - 0.1, z0 + 0.02), Vector3(a, y0 - 0.1, z0 + 0.02)]:
			s.set_color(renk)
			s.add_vertex(p)
	s.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Tente"
	mi.mesh = s.commit()
	var m2 := StandardMaterial3D.new()
	m2.vertex_color_use_as_albedo = true
	m2.vertex_color_is_srgb = true
	m2.cull_mode = BaseMaterial3D.CULL_DISABLED
	m2.roughness = 0.95
	m2.backlight_enabled = true
	m2.backlight = Color(0.3, 0.27, 0.22)
	mi.material_override = m2
	mi.set_meta("birlesik", true)
	mi.set_meta("no_bake", true)
	ata.add_child(mi)
	var o := Ofis.new()
	o.boru(Vector3(c.x - w * 0.5, c.y - dus, c.z + d), Vector3(c.x + w * 0.5, c.y - dus, c.z + d), 0.016, D.DEMIR, "parlak", 6)
	for e: float in [-1.0, 1.0]:
		o.boru(Vector3(c.x + e * (w * 0.5 - 0.06), c.y - dus - 0.32, c.z), Vector3(c.x + e * (w * 0.5 - 0.06), c.y - dus, c.z + d), 0.012, D.DEMIR, "parlak", 6)
	o.kur(ata)


## Tabela: çerçeveli sac pano, üstünde yazı
static func tabela(ata: Node3D, o: Ofis, c: Vector3, s: Vector2, zemin_: Color, cer: Color, yazi: String, punto: int, renk: Color) -> void:
	o.kutu(_t(c), Vector3(s.x, s.y, 0.07), 0.012, zemin_)
	for e: float in [-1.0, 1.0]:
		o.kutu(_t(c + Vector3(0, e * (s.y * 0.5 - 0.02), 0.03)), Vector3(s.x + 0.04, 0.05, 0.06), 0.012, cer)
		o.kutu(_t(c + Vector3(e * (s.x * 0.5 - 0.005), 0, 0.03)), Vector3(0.05, s.y, 0.06), 0.012, cer)
	Props.label(ata, yazi, c + Vector3(0, 0, 0.045), punto, renk, Vector3.ZERO, s.x * 0.92)


## Dükkân önü ve sığ içi (yerel x ortası lx). tur: "bakkal" | "berber" | "terzi"
static func dukkan(yan: Node3D, lx: float, w: float, yazi: String, renk: Color, tur: String, r: RandomNumberGenerator) -> void:
	var o := Ofis.new()
	o.agac = true
	var ic := Color("d9cfb6") if tur != "berber" else Color("bcd0cc")
	var der := 1.7
	# içi: yan ve arka duvarlar, tavan, döşeme
	_duvar(yan, Vector3(w, 3.0, 0.1), Vector3(lx, 1.5, -der - 0.05), ic, true)
	for e: float in [-1.0, 1.0]:
		_duvar(yan, Vector3(0.06, 3.0, der), Vector3(lx + e * (w * 0.5 - 0.03), 1.5, -der * 0.5), ic.darkened(0.08), true)
	o.kutu(_t(Vector3(lx, 2.96, -der * 0.5)), Vector3(w, 0.08, der), 0.01, Color("d8d0bc"))
	o.kutu(_t(Vector3(lx, 0.03, -der * 0.5)), Vector3(w, 0.06, der), 0.01, Color("8a6a4a"))
	# doğrama
	var dk := renk.darkened(0.25)
	var kx := lx + w * 0.5 - 0.62      # kapı sağda
	for x: float in [lx - w * 0.5 + 0.06, kx - 0.5, lx + w * 0.5 - 0.06]:
		o.kutu(_t(Vector3(x, 1.3, 0.0)), Vector3(0.12, 2.6, 0.16), 0.018, dk)
	o.kutu(_t(Vector3(lx, 2.52, 0.0)), Vector3(w, 0.14, 0.16), 0.018, dk)
	var vx0 := lx - w * 0.5 + 0.12
	var vx1 := kx - 0.56
	var vm := (vx0 + vx1) * 0.5
	var vw := vx1 - vx0
	o.kutu(_t(Vector3(vm, 0.32, 0.0)), Vector3(vw, 0.64, 0.12), 0.015, dk)
	for k in 3:
		o.kutu(_t(Vector3(vx0 + (k + 0.5) * vw / 3.0, 0.33, 0.055)), Vector3(vw / 3.0 - 0.14, 0.4, 0.03), 0.014, renk)
	o.kutu(_t(Vector3(vm, 0.67, 0.02)), Vector3(vw, 0.05, 0.2), 0.014, MERMER)
	o.kutu(_t(Vector3(vm, 1.55, 0.0)), Vector3(0.05, 1.75, 0.07), 0.01, dk)
	o.kutu(_t(Vector3(vm, 1.57, 0.0)), Vector3(vw, 1.78, 0.008), 0.002, Color(0.8, 0.9, 0.94, 0.13), "cam")
	# kapı: alt panel, cam, kol; kapı açılmaz, kartı da öyle der
	for e: float in [-1.0, 1.0]:
		o.kutu(_t(Vector3(kx + e * 0.42, 1.22, -0.02)), Vector3(0.09, 2.4, 0.055), 0.012, renk)
	for q: Array in [[0.22, 0.42], [2.38, 0.1], [1.0, 0.08]]:
		o.kutu(_t(Vector3(kx, float(q[0]), -0.02)), Vector3(0.78, float(q[1]), 0.055), 0.012, renk)
	o.kutu(_t(Vector3(kx, 1.4, -0.02)), Vector3(0.76, 1.9, 0.008), 0.002, Color(0.8, 0.9, 0.94, 0.15), "cam")
	o.boru(Vector3(kx - 0.36, 1.0, 0.05), Vector3(kx - 0.36, 1.26, 0.05), 0.011, Color("c8a24a"), "parlak", 8)
	o.kutu(_t(Vector3(kx + 0.05, 1.62, 0.0)), Vector3(0.24, 0.13, 0.006), 0.002, Color("f2ead2"))
	Props.label(yan, {"bakkal": "HEMEN DÖNERİM", "berber": "YEMEKTEYİM"}.get(tur, "KAPALI"), Vector3(kx + 0.05, 1.62, 0.006), 18, Color("a8262a"), Vector3.ZERO, 0.21)
	tabela(yan, o, Vector3(lx, 2.86, 0.1), Vector2(w + 0.1, 0.5), renk, Color("e8d9b0"), yazi, 26, Color("f8f1dc"))
	match tur:
		"bakkal":
			for e: float in [-0.95, 0.95]:
				if Mutfak.esya(yan, "mekan2/dukkan_rafi_1977", Vector3(lx + e, 0.06, -der + 0.32), Vector3(0.55, 2.1, 1.75), -90.0) == null:
					o.dolap(Vector3(lx + e, 0.06, -der + 0.3), 0.0, CEVIZ)
			# vitrin önü: pirinç, bulgur çuvalları, gazoz kasası, elma sandığı
			for k in 3:
				Mutfak.cuval(yan, Vector3(vx0 + 0.3 + k * 0.5, 0.06, -0.5), Vector3(0.42, 0.6, 0.4), k * 40.0)
			_kasa(o, Vector3(vm + 0.75, 0.68, -0.32), r)
			_meyve(o, Vector3(lx - w * 0.5 + 0.45, 0.0, 0.42), Color("c03a2c"), r)
			_meyve(o, Vector3(lx - w * 0.5 + 1.15, 0.0, 0.42), Color("d98a2a"), r)
		"berber":
			# aynalar, tezgâh, şişeler, berber koltuğu, dönen direk
			o.kutu(_t(Vector3(lx - 0.35, 0.9, -der + 0.2)), Vector3(w - 1.2, 0.05, 0.36), 0.012, MERMER, "parlak")
			for e: float in [-1.0, 0.0, 1.0]:
				o.cerceve(Vector3(lx - 0.35 + e * 0.85, 1.6, -der + 0.05), 0.0, 0.66, 0.9, Color("b8ccd2"), Color("c8a24a"))
			for k in 9:
				o.torna(_t(Vector3(lx - 1.3 + k * 0.22, 0.925, -der + 0.16)), [[0.0, 0.0], [0.028, 0.0], [0.03, 0.1], [0.012, 0.13], [0.014, 0.17], [0.0, 0.17]], [Color("4a8a9a"), Color("b86a2a"), Color("e8e0cc"), Color("7a3a5a")][k % 4], 12, "parlak")
			_berber_koltugu(o, Vector3(lx - 0.5, 0.06, -0.75))
			var by := Vector3(lx - w * 0.5 - 0.22, 1.75, 0.16)
			o.torna(_t(by), [[0.0, -0.42], [0.075, -0.42], [0.085, -0.36], [0.06, -0.34], [0.06, 0.34], [0.085, 0.36], [0.075, 0.42], [0.03, 0.47], [0.0, 0.48]], Color("f2ede2"), 18, "parlak")
			for k in 26:
				var a := k * 0.55
				o.kutu(Transform3D(Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.BACK, 0.6), by + Vector3(cos(a) * 0.06, -0.31 + k * 0.0245, sin(a) * 0.06)), Vector3(0.045, 0.03, 0.006), 0.002, Color("c0282e") if k % 2 == 0 else Color("2a4f8a"))
		"terzi":
			for y in 4:
				o.kutu(_t(Vector3(lx - 0.35, 0.75 + y * 0.52, -der + 0.2)), Vector3(w - 1.2, 0.03, 0.4), 0.008, CEVIZ)
				for k in 8:
					var top := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(lx - 1.35 + k * 0.29, 0.86 + y * 0.52, -der + 0.02))
					o.torna(top, [[0.0, 0.0], [0.095, 0.0], [0.1, 0.01], [0.1, 0.37], [0.095, 0.38], [0.03, 0.375], [0.0, 0.375]], Color.from_hsv(fmod(k * 0.137 + y * 0.31, 1.0), 0.42, 0.62), 14)
			_manken(o, Vector3(vm - 0.55, 0.06, -0.55), Color("3a4458"))
			_manken(o, Vector3(vm + 0.45, 0.06, -0.55), Color("7a5a3a"))
	o.kur(yan)
	var l := OmniLight3D.new()
	l.position = Vector3(lx - 0.2, 2.5, -0.75)
	l.light_color = Color("ffe6bc")
	l.light_energy = 0.9
	l.omni_range = 2.6
	yan.add_child(l)
	Mutfak.kati(yan, Vector3(w, 3.0, 0.3), Vector3(lx, 1.5, -0.12))


## Ağaç kasada gazoz şişeleri
static func _kasa(o: Ofis, p: Vector3, r: RandomNumberGenerator) -> void:
	o.kutu(_t(p + Vector3(0, 0.015, 0)), Vector3(0.46, 0.03, 0.32), 0.004, Color("a87a48"))
	for e: float in [-1.0, 1.0]:
		o.kutu(_t(p + Vector3(0, 0.1, e * 0.155)), Vector3(0.46, 0.14, 0.014), 0.003, Color("b88a54"))
		o.kutu(_t(p + Vector3(e * 0.225, 0.1, 0)), Vector3(0.014, 0.14, 0.3), 0.003, Color("a87a48"))
	for i in 12:
		D._gazoz(o, p + Vector3(-0.165 + (i % 4) * 0.11, 0.03, -0.1 + (i / 4) * 0.1), [Color("2f7a44"), Color("c7a35a"), Color("7a3a1c")][r.randi() % 3])


## Eğik meyve sandığı (kaldırımda, sehpa üstünde)
static func _meyve(o: Ofis, p: Vector3, renk: Color, r: RandomNumberGenerator) -> void:
	for sx: float in [-1.0, 1.0]:
		o.kutu(_t(p + Vector3(sx * 0.24, 0.26, -0.14)), Vector3(0.04, 0.52, 0.04), 0.006, CEVIZ_K)
		o.kutu(_t(p + Vector3(sx * 0.24, 0.17, 0.16)), Vector3(0.04, 0.34, 0.04), 0.006, CEVIZ_K)
	var t := _t(p + Vector3(0, 0.45, 0), 0.0, Vector3(0.52, 0, 0))
	o.kutu(t, Vector3(0.58, 0.02, 0.44), 0.004, Color("b88a54"))
	for e: float in [-1.0, 1.0]:
		o.kutu(t * _t(Vector3(0, 0.06, e * 0.215)), Vector3(0.58, 0.12, 0.016), 0.004, Color("c09460"))
		o.kutu(t * _t(Vector3(e * 0.285, 0.06, 0)), Vector3(0.016, 0.12, 0.42), 0.004, Color("b08450"))
	for i in 35:
		var c := t * Vector3(-0.225 + (i % 7) * 0.075 + r.randf_range(-0.008, 0.008), 0.058 + (0.014 if (i / 7) % 2 == 0 else 0.0), -0.155 + (i / 7) * 0.077)
		o.torna(Transform3D(Basis(Vector3(r.randf() - 0.5, 1, r.randf() - 0.5).normalized().cross(Vector3.RIGHT).normalized(), r.randf() * 0.5), c), [[0.0, -0.034], [0.022, -0.031], [0.038, -0.006], [0.034, 0.02], [0.014, 0.034], [0.0, 0.028]], renk.lerp(Color("e0b040"), r.randf() * 0.35), 9)


static func _berber_koltugu(o: Ofis, p: Vector3) -> void:
	var kr := Color("c4c8cc")
	o.torna(_t(p), [[0.0, 0.0], [0.27, 0.0], [0.28, 0.03], [0.08, 0.07], [0.06, 0.38], [0.0, 0.38]], kr, 22, "parlak")
	o.kutu(_t(p + Vector3(0, 0.46, 0)), Vector3(0.52, 0.13, 0.5), 0.05, Color("8a2b2a"), "parlak")
	o.kutu(_t(p + Vector3(0, 0.86, 0.24), 0.0, Vector3(0.16, 0, 0)), Vector3(0.48, 0.66, 0.1), 0.045, Color("8a2b2a"), "parlak")
	o.kutu(_t(p + Vector3(0, 1.28, 0.31)), Vector3(0.24, 0.14, 0.08), 0.035, Color("8a2b2a"), "parlak")
	for e: float in [-1.0, 1.0]:
		o.kutu(_t(p + Vector3(e * 0.31, 0.7, 0)), Vector3(0.08, 0.05, 0.42), 0.02, Color("efe9da"))
		o.boru(p + Vector3(e * 0.31, 0.44, -0.12), p + Vector3(e * 0.31, 0.68, -0.12), 0.015, kr, "parlak", 7)
	o.kutu(_t(p + Vector3(0, 0.2, -0.42)), Vector3(0.36, 0.03, 0.16), 0.01, kr, "parlak")


## Terzi mankeni: ceketli gövde, tahta ayak
static func _manken(o: Ofis, p: Vector3, renk: Color) -> void:
	o.torna(_t(p), [[0.0, 0.0], [0.17, 0.0], [0.16, 0.03], [0.03, 0.06], [0.022, 0.82], [0.0, 0.82]], CEVIZ_K, 14)
	var g := Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.62)), p)
	o.torna(g, [[0.0, 0.74], [0.2, 0.74], [0.205, 0.8], [0.165, 1.02], [0.2, 1.24], [0.225, 1.38], [0.19, 1.47], [0.07, 1.52], [0.05, 1.6], [0.0, 1.6]], renk, 22)
	for e: float in [-1.0, 1.0]:
		o.boru(p + Vector3(e * 0.2, 1.4, 0), p + Vector3(e * 0.27, 0.98, 0.03), 0.052, renk, "mat", 10)
		o.kutu(Transform3D(Basis(Vector3.BACK, e * 0.34), p + Vector3(e * 0.055, 1.3, 0.128)), Vector3(0.05, 0.3, 0.012), 0.004, renk.lightened(0.1))
	o.kutu(_t(p + Vector3(0, 1.36, 0.122)), Vector3(0.07, 0.2, 0.01), 0.003, Color("f0ece0"))
	o.kutu(_t(p + Vector3(0, 1.3, 0.13)), Vector3(0.03, 0.22, 0.008), 0.003, Color("8a2b22"))
	o.torna(_t(p + Vector3(0, 1.6, 0)), [[0.0, 0.0], [0.05, 0.0], [0.04, 0.03], [0.0, 0.045]], CEVIZ, 12)


# ---------------------------------------------------------------- gazete kulübesi

## k: tezgâhın yol tarafındaki ayak noktası; yüzü −z (dünya)
static func kulube(ata: Node3D, k: Vector3) -> void:
	var n := Node3D.new()
	n.position = k
	n.rotation.y = PI
	ata.add_child(n)
	var o := Ofis.new()
	o.agac = true
	var y := Color("3f6b4c")
	var yk := Color("2c4c37")
	# gövde: dört köşe dikmesi, aynalı alt paneller, lambri arka ve yanlar
	for sx: float in [-1.0, 1.0]:
		for z: float in [0.02, -1.22]:
			o.kutu(_t(Vector3(sx * 1.13, 1.2, z)), Vector3(0.1, 2.4, 0.1), 0.014, yk)
		for i in 8:
			o.kutu(_t(Vector3(sx * 1.13, 1.2, -0.07 - i * 0.155)), Vector3(0.05, 2.36, 0.148), 0.008, y.darkened(0.05 * (i % 2)))
	for i in 15:
		o.kutu(_t(Vector3(-1.05 + i * 0.15, 1.2, -1.22)), Vector3(0.143, 2.36, 0.04), 0.008, y.darkened(0.05 * (i % 2)))
	o.kutu(_t(Vector3(0, 0.46, 0.0)), Vector3(2.2, 0.92, 0.07), 0.01, yk)
	for i in 3:
		o.kutu(_t(Vector3(-0.72 + i * 0.72, 0.47, 0.035)), Vector3(0.6, 0.66, 0.04), 0.016, y)
		o.kutu(_t(Vector3(-0.72 + i * 0.72, 0.47, 0.05)), Vector3(0.46, 0.52, 0.03), 0.014, y.lightened(0.07))
	o.kutu(_t(Vector3(0, 0.935, -0.1)), Vector3(2.36, 0.05, 0.66), 0.014, CEVIZ)
	# saçaklı çatı: hafif eğik sac, ahşap alınlık
	o.kutu(_t(Vector3(0, 2.44, -0.5), 0.0, Vector3(0.05, 0, 0)), Vector3(2.66, 0.05, 2.1), 0.014, Color("6f7a72"))
	for i in 13:
		o.boru(Vector3(-1.26 + i * 0.21, 2.425, 0.55), Vector3(-1.26 + i * 0.21, 2.53, -1.54), 0.014, Color("7d8880"), "mat", 6)
	tabela(n, o, Vector3(0, 2.2, 0.1), Vector2(2.3, 0.36), Color("f0e8d2"), yk, "GAZETE · DERGİ · PİYANGO", 26, Color("1d4a2a"))
	# iç raf ve sigara/kibrit kutuları
	for yy: float in [1.35, 1.68]:
		o.kutu(_t(Vector3(0, yy, -1.08)), Vector3(2.0, 0.025, 0.22), 0.006, CEVIZ)
		for i in 16:
			o.kutu(_t(Vector3(-0.93 + i * 0.124, yy + 0.062, -1.08)), Vector3(0.088, 0.1, 0.05), 0.004, [Color("c0322c"), Color("f0ead8"), Color("2f5a92"), Color("d8a83a"), Color("4a7a52")][(i * 3 + int(yy * 10.0)) % 5])
	# iplerde mandallı dergiler; dış yanlarda dergi askıları
	o.boru(Vector3(-1.1, 1.98, 0.06), Vector3(1.1, 1.98, 0.06), 0.004, Color("d8d4c8"), "mat", 5)
	for i in 6:
		_dergi(o, _t(Vector3([-0.98, -0.72, -0.46, 0.46, 0.72, 0.98][i], 1.81, 0.075)), i)
	for sx: float in [-1.0, 1.0]:
		for i in 6:
			_dergi(o, _t(Vector3(sx * 1.175, 1.72 - (i / 3) * 0.42, -0.28 - (i % 3) * 0.32), sx * PI * 0.5), i + 7 + int(sx))
	# tezgâhta gazete desteleri
	var ad := [["GÜNDÜZ", Color("b3262d")], ["AKŞAM POSTASI", Color("1d2330")], ["TOP", Color("2f5fa8")]]
	for i in 3:
		var p := Vector3(0.7 - i * 0.7, 0.96, 0.0)
		for j in 9:
			o.kutu(_t(p + Vector3(0, 0.005 + j * 0.0095, 0), sin(j * 2.3 + i) * 0.035), Vector3(0.46, 0.008, 0.32), 0.003, Color("ebe5d4").darkened(0.03 * (j % 3)))
		var ust := 0.0915
		o.kutu(_t(p + Vector3(0, ust, -0.105)), Vector3(0.42, 0.001, 0.07), 0.0004, ad[i][1])
		o.kutu(_t(p + Vector3(-0.11, ust, 0.04)), Vector3(0.18, 0.001, 0.15), 0.0004, Color("7d7a72"))
		for q in 9:
			o.kutu(_t(p + Vector3(0.105, ust, -0.045 + q * 0.021)), Vector3(0.2 if q % 4 != 3 else 0.12, 0.001, 0.007), 0.0003, Color("8f8a7e"))
		Props.label(n, ad[i][0], p + Vector3(0, ust + 0.003, -0.105), 20, Color("f6f0e0"), Vector3(-90, 0, 0), 0.38)
	o.kur(n)
	Mutfak.kati(n, Vector3(2.4, 2.4, 0.5), Vector3(0, 1.2, 0.0))
	for sx: float in [-1.0, 1.0]:
		Mutfak.kati(n, Vector3(0.12, 2.4, 1.3), Vector3(sx * 1.13, 1.2, -0.6))
	Mutfak.kati(n, Vector3(2.2, 2.4, 0.12), Vector3(0, 1.2, -1.22))


## Dergi kapağı: başlık bandı, güneşli/portreli basit resim, alt yazı çizgileri
static func _dergi(o: Ofis, t: Transform3D, i: int) -> void:
	var z: Color = [Color("e8c23a"), Color("c23a34"), Color("3a74a8"), Color("efe6d0"), Color("4a8a5a"), Color("d87a3a"), Color("8a4a7a")][posmod(i, 7)]
	var b: Color = [Color("b3262d"), Color("f4ecd8"), Color("f0c83a"), Color("2a4f8a"), Color("f4ecd8"), Color("2a2a30"), Color("f0d8a0")][posmod(i, 7)]
	o.kutu(t, Vector3(0.215, 0.29, 0.005), 0.002, Color("f2ecdc"))
	o.kutu(t * _t(Vector3(0, -0.012, 0.003)), Vector3(0.2, 0.235, 0.002), 0.0008, z)
	o.kutu(t * _t(Vector3(0, 0.118, 0.004)), Vector3(0.2, 0.042, 0.002), 0.0008, b)
	var y := t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.01, 0.0, 0.0042))
	if i % 2 == 0:      # portre: saç, yüz, omuz
		o.torna(y * Transform3D(Basis.from_scale(Vector3(1.0, 1, 1.15)), Vector3(0, 0, -0.012)), [[0.056, 0.0], [0.0, 0.0008]], Color("3a2418"), 16)
		o.torna(y * Transform3D(Basis.from_scale(Vector3(0.8, 1, 1.05)), Vector3(0, 0.0006, -0.004)), [[0.045, 0.0], [0.0, 0.0008]], Color("e8b48a"), 16)
		o.kutu(t * _t(Vector3(0.01, -0.1, 0.0045)), Vector3(0.12, 0.055, 0.002), 0.0008, b.darkened(0.2))
	else:
		o.torna(y * Transform3D(Basis(), Vector3(0.04, 0, -0.035)), [[0.028, 0.0], [0.0, 0.0008]], Color("f4e6b0"), 16)
		o.kutu(t * _t(Vector3(-0.005, -0.075, 0.0045)), Vector3(0.18, 0.07, 0.002), 0.0008, z.darkened(0.35))
		o.kutu(t * _t(Vector3(0.03, -0.03, 0.0043), 0.0, Vector3(0, 0, 0.7)), Vector3(0.07, 0.07, 0.002), 0.0008, z.darkened(0.5))
	for e: float in [-0.07, 0.07]:
		o.kutu(t * _t(Vector3(e, 0.15, 0.004)), Vector3(0.012, 0.045, 0.012), 0.003, Color("c89a60"))


# ---------------------------------------------------------------- kahvehane

## Mermer tablalı, döküm ayaklı kahve masası
static func kahve_masasi(o: Ofis, p: Vector3) -> void:
	o.torna(_t(p), [[0.0, 0.0], [0.06, 0.0], [0.05, 0.05], [0.026, 0.1], [0.024, 0.6], [0.05, 0.68], [0.0, 0.7]], Color("2f3236"), 14, "parlak")
	for k in 3:
		var a := k * TAU / 3.0 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		o.boru(p + Vector3(0, 0.12, 0) + d * 0.02, p + d * 0.27 + Vector3(0, 0.02, 0), 0.018, Color("2f3236"), "parlak", 8)
	o.torna(_t(p), [[0.0, 0.7], [0.34, 0.7], [0.36, 0.71], [0.36, 0.73], [0.345, 0.742], [0.0, 0.742]], MERMER, 30, "parlak")


static func tavla(o: Ofis, p: Vector3) -> void:
	var g := Color("6a3a1e")
	o.kutu(_t(p + Vector3(0, 0.01, 0)), Vector3(0.5, 0.02, 0.38), 0.004, Color("d8bd86"))
	for e: float in [-1.0, 1.0]:
		o.kutu(_t(p + Vector3(0, 0.022, e * 0.185)), Vector3(0.5, 0.044, 0.018), 0.004, g)
		o.kutu(_t(p + Vector3(e * 0.243, 0.022, 0)), Vector3(0.018, 0.044, 0.38), 0.004, g)
	o.kutu(_t(p + Vector3(0, 0.022, 0)), Vector3(0.02, 0.04, 0.36), 0.004, g)
	for k in 12:
		var x := (-0.215 + (k % 6) * 0.036) if k < 6 else (0.034 + (k % 6) * 0.036)
		for e: float in [-1.0, 1.0]:
			o.torna(Transform3D(Basis.from_scale(Vector3(0.016, 1.0, 0.075)), p + Vector3(x, 0.0205, e * 0.1)), [[1.0, 0.0], [0.0, 0.0008]], Color("7a2a20") if k % 2 == 0 else Color("2a2420"), 4)
	for k in 14:
		var x := (-0.215 + (k * 5 % 6) * 0.036) if k % 2 == 0 else (0.034 + (k * 5 % 6) * 0.036)
		o.torna(_t(p + Vector3(x, 0.021, (0.155 if k % 4 < 2 else -0.155) * (1.0 - 0.22 * (k / 5)))), [[0.0, 0.0], [0.0165, 0.0], [0.0175, 0.004], [0.0165, 0.008], [0.0, 0.007]], Color("efe8d8") if k % 4 < 2 else Color("241c18"), 14, "parlak")


## Ahşap kasalı lambalı radyo; döner: kadran ışığının yeri
static func radyo(o: Ofis, p: Vector3) -> void:
	o.kutu(_t(p + Vector3(0, 0.17, 0)), Vector3(0.62, 0.34, 0.24), 0.045, Color("6e3d1f"), "parlak")
	o.kutu(_t(p + Vector3(-0.1, 0.19, 0.118)), Vector3(0.34, 0.24, 0.012), 0.02, Color("cdb98c"))
	for k in 11:
		o.kutu(_t(p + Vector3(-0.25 + k * 0.03, 0.19, 0.126)), Vector3(0.006, 0.22, 0.006), 0.002, Color("a08a5c"))
	o.kutu(_t(p + Vector3(0.19, 0.24, 0.12)), Vector3(0.17, 0.085, 0.01), 0.008, Color("f6e2a4"), "parlak")
	for k in 9:
		o.kutu(_t(p + Vector3(0.12 + k * 0.0175, 0.25, 0.1262)), Vector3(0.002, 0.035 if k % 2 == 0 else 0.022, 0.001), 0.0004, Color("5a3a1e"))
	o.kutu(_t(p + Vector3(0.165, 0.24, 0.1265)), Vector3(0.003, 0.075, 0.001), 0.0004, Color("c0282e"))
	for k in 2:
		o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(0.14 + k * 0.1, 0.1, 0.118)), [[0.0, 0.0], [0.03, 0.0], [0.028, 0.022], [0.0, 0.025]], Color("d8c49a"), 16, "parlak")
	for e: float in [-0.24, 0.24]:
		o.torna(_t(p + Vector3(e, -0.012, 0.03)), [[0.0, 0.0], [0.018, 0.0], [0.018, 0.02], [0.0, 0.02]], Color("2a2018"), 10)


## o: kahvenin ön yüzünün orta noktası (dünya). İç 6 × 3,6 m
static func kahve(ata: Node3D, c: Vector3, r: RandomNumberGenerator) -> void:
	var o := Ofis.new()
	o.agac = true
	var n := Node3D.new()
	n.position = c
	ata.add_child(n)
	var bej := Color("d9c79c")
	_duvar(n, Vector3(6.0, 3.0, 0.2), Vector3(0, 1.5, -3.7), bej, true)
	for e: float in [-1.0, 1.0]:
		_duvar(n, Vector3(0.12, 3.0, 3.6), Vector3(e * 2.94, 1.5, -1.8), bej, true)
	Mutfak.kati(n, Vector3(6.0, 3.0, 0.2), Vector3(0, 1.5, -3.7))
	o.kutu(_t(Vector3(0, 2.97, -1.8)), Vector3(6.0, 0.06, 3.6), 0.01, Color("c9b48c"))
	for k in 5:
		o.kutu(_t(Vector3(0, 2.9, -0.35 - k * 0.75)), Vector3(5.9, 0.12, 0.11), 0.014, CEVIZ_K)
	# karo döşeme: dama
	for i in 20:
		for j in 12:
			o.kutu(_t(Vector3(-2.85 + i * 0.3, 0.014, -0.15 - j * 0.3)), Vector3(0.294, 0.016, 0.294), 0.002, (Color("a8432f") if (i + j) % 2 == 0 else Color("d9cba8")).darkened(r.randf() * 0.08), "parlak")
	# lambri
	for k in 38:
		o.kutu(_t(Vector3(-2.8 + k * 0.1515, 0.55, -3.58)), Vector3(0.146, 1.06, 0.03), 0.008, CEVIZ.darkened(0.06 * (k % 3)))
	o.kutu(_t(Vector3(0, 1.1, -3.56)), Vector3(5.8, 0.06, 0.07), 0.014, CEVIZ_K)
	for e: float in [-1.0, 1.0]:
		for k in 22:
			o.kutu(_t(Vector3(e * 2.865, 0.55, -3.5 + k * 0.158)), Vector3(0.03, 1.06, 0.152), 0.008, CEVIZ.darkened(0.06 * (k % 3)))
		o.kutu(_t(Vector3(e * 2.85, 1.1, -1.85)), Vector3(0.06, 0.06, 3.46), 0.014, CEVIZ_K)
		# ön ayaklar
		o.kutu(_t(Vector3(e * 2.86, 1.5, 0.02)), Vector3(0.26, 3.0, 0.24), 0.02, Color("5a3b26"))
	o.kutu(_t(Vector3(0, 2.86, 0.02)), Vector3(5.8, 0.28, 0.2), 0.02, Color("5a3b26"))
	# ocak: mermer tezgâh, semaver, bardak tepsisi, arkada raf
	o.kutu(_t(Vector3(1.6, 0.45, -3.2)), Vector3(2.0, 0.9, 0.56), 0.012, CEVIZ_K)
	for k in 3:
		o.kutu(_t(Vector3(0.97 + k * 0.63, 0.46, -2.915)), Vector3(0.54, 0.7, 0.03), 0.014, CEVIZ)
	o.kutu(_t(Vector3(1.6, 0.92, -3.19)), Vector3(2.1, 0.05, 0.64), 0.014, MERMER, "parlak")
	Mutfak.kati(n, Vector3(2.0, 0.95, 0.6), Vector3(1.6, 0.475, -3.2))
	Mutfak.esya(n, "mekan2/semaver_1977", Vector3(1.05, 0.945, -3.25), Vector3(0.44, 0.72, 0.44), 160.0)
	for k in 8:
		o.cay(Vector3(1.55 + (k % 4) * 0.14, 0.945, -3.12 - (k / 4) * 0.16), k * 52.0)
	o.torna(_t(Vector3(2.35, 0.945, -3.2)), [[0.0, 0.0], [0.09, 0.0], [0.11, 0.1], [0.1, 0.16], [0.045, 0.19], [0.02, 0.215], [0.0, 0.22]], Color("e9e4d8"), 18, "parlak")
	for yy: float in [1.55, 1.95]:
		o.kutu(_t(Vector3(1.6, yy, -3.46)), Vector3(1.8, 0.03, 0.22), 0.008, CEVIZ)
		for k in 14:
			o.torna(_t(Vector3(0.8 + k * 0.123, yy + 0.015, -3.45)), [[0.0, 0.0], [0.02, 0.0], [0.024, 0.02], [0.017, 0.045], [0.026, 0.09], [0.0, 0.085]], Color("cfe0e0"), 10, "parlak")
	# radyo rafı
	o.kutu(_t(Vector3(-1.5, 1.86, -3.44)), Vector3(1.0, 0.04, 0.28), 0.01, CEVIZ_K)
	for e: float in [-0.36, 0.36]:
		o.kutu(_t(Vector3(-1.5 + e, 1.76, -3.5)), Vector3(0.03, 0.18, 0.14), 0.008, CEVIZ_K)
	radyo(o, Vector3(-1.5, 1.892, -3.42))
	# duvar takvimi, resimler, ayna, saat
	o.cerceve(Vector3(-0.35, 1.85, -3.585), 0.0, 0.46, 0.62, Color("f4f0e4"), CEVIZ_K)
	Props.label(n, "1977", Vector3(-0.35, 2.02, -3.55), 40, Color("b3262d"), Vector3.ZERO, 0.38)
	Props.label(n, "TEMMUZ", Vector3(-0.35, 1.925, -3.55), 16, Color("2a2a2a"), Vector3.ZERO, 0.3)
	for k in 31:      # Temmuz 1977: ayın biri cuma; hafta pazartesi başlar, pazarlar kırmızı
		var g := k + 4
		o.kutu(_t(Vector3(-0.5 + (g % 7) * 0.05, 1.86 - (g / 7) * 0.055, -3.552)), Vector3(0.026, 0.026, 0.002), 0.001, Color("b3262d") if g % 7 == 6 else Color("3a3a40"))
	o.saat(Vector3(0.35, 2.3, -3.59), 0.0, 0.17, 9, 25)
	o.cerceve(Vector3(-2.84, 1.8, -2.4), 90.0, 0.7, 0.5, Color("8fb2b8"), Color("8a6a34"))
	o.cerceve(Vector3(-2.84, 1.8, -1.3), 90.0, 0.5, 0.62, Color("e8d2a0"), Color("8a6a34"))
	var r1 := _t(Vector3(-2.832, 1.8, -2.4), PI * 0.5)
	o.kutu(r1 * _t(Vector3(0, -0.11, 0)), Vector3(0.64, 0.22, 0.004), 0.001, Color("3f7f92"))
	for k in 5:
		o.kutu(r1 * _t(Vector3(-0.22 + k * 0.11, -0.06 - 0.032 * (k % 3), 0.0022)), Vector3(0.10, 0.006, 0.002), 0.001, Color("a8d0d6"))
	o.torna(r1 * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.19, 0.12, 0.0)), [[0.045, 0.0], [0.045, 0.003], [0.0, 0.003]], Color("f2c868"), 24)
	o.kutu(r1 * _t(Vector3(-0.08, -0.030, 0.003)), Vector3(0.17, 0.034, 0.004), 0.002, Color("7a3a28"))
	o.kutu(r1 * _t(Vector3(-0.08, 0.075, 0.003)), Vector3(0.008, 0.18, 0.004), 0.002, Color("5a4030"))
	for k in 8:
		o.kutu(r1 * _t(Vector3(-0.068 + (0.075 - k * 0.0094) * 0.5, 0.004 + k * 0.019, 0.003)), Vector3(0.075 - k * 0.0094, 0.0195, 0.003), 0.001, Color("f4efe2"))
	var r2 := _t(Vector3(-2.832, 1.8, -1.3), PI * 0.5)
	o.kutu(r2 * _t(Vector3(0, -0.18, 0)), Vector3(0.44, 0.20, 0.004), 0.001, Color("7f9a52"))
	o.kutu(r2 * _t(Vector3(0.05, -0.045, 0.002)), Vector3(0.20, 0.13, 0.004), 0.002, Color("f2e8d4"))
	for k in 5:
		o.kutu(r2 * _t(Vector3(0.05, 0.026 + k * 0.014, 0.003)), Vector3(0.24 - k * 0.045, 0.0145, 0.004), 0.001, Color("a8502e"))
	o.kutu(r2 * _t(Vector3(0.05, -0.075, 0.005)), Vector3(0.036, 0.070, 0.003), 0.001, Color("5a3a26"))
	for k: float in [-0.012, 0.112]:
		o.kutu(r2 * _t(Vector3(k, -0.040, 0.005)), Vector3(0.030, 0.034, 0.003), 0.001, Color("5a7a92"))
	o.kutu(r2 * _t(Vector3(-0.14, -0.075, 0.002)), Vector3(0.012, 0.18, 0.004), 0.002, Color("5a4030"))
	for k in 6:
		o.torna(r2 * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.14 + 0.030 * cos(k * 1.1), 0.045 + 0.034 * sin(k * 1.7), 0.002 + k * 0.0004)), [[0.036, 0.0], [0.034, 0.002], [0.0, 0.002]], Color("4f7a3e").lightened(0.05 * (k % 3)), 12)
	# masalar, sandalyeler
	for tp: Vector3 in [Vector3(-1.6, 0, -1.8), Vector3(0.6, 0, -1.6), Vector3(-1.8, 0, 0.9), Vector3(1.4, 0, 0.9)]:
		kahve_masasi(o, tp)
		Mutfak.kati(n, Vector3(0.6, 0.74, 0.6), tp + Vector3(0, 0.37, 0))
		for k in 2:
			o.cay(tp + Vector3(-0.2 + k * 0.42, 0.742, 0.2 - k * 0.38), k * 126.0)
	for q: Array in [[Vector3(-2.25, 0, -1.85), PI * 0.5], [Vector3(-1.0, 0, -1.9), -PI * 0.55], [Vector3(2.15, 0, 0.95), -PI * 0.5], [Vector3(1.3, 0, -1.5), -PI * 0.5]]:
		sandalye(n, q[0], q[1])
	tavla(o, Vector3(-1.8, 0.743, 0.9))
	# sarkan lamba
	for x: float in [-1.4, 1.2]:
		o.boru(Vector3(x, 2.95, -1.8), Vector3(x, 2.4, -1.8), 0.006, Color("2a2a2a"), "mat", 5)
		o.torna(_t(Vector3(x, 2.18, -1.8)), [[0.2, 0.0], [0.19, 0.03], [0.06, 0.16], [0.03, 0.22], [0.0, 0.22]], Color("2f6a4a"), 24, "parlak")
		o.torna(_t(Vector3(x, 2.18, -1.8)), [[0.0, 0.12], [0.055, 0.155], [0.185, 0.026], [0.2, 0.0]], Color("f4ecd4"), 24)
	tabela(n, o, Vector3(0, 3.36, 0.12), Vector2(5.8, 0.62), Color("2f5fa8"), Color("e8d9b0"), "ÇINARALTI KAHVESİ", 44, Color("f8f1dc"))
	o.kur(n)
	tente(n, Vector3(0, 2.98, 0.14), 5.9, 1.35, 0.42, Color("b8332e"), Color("f0e8d4"))
	var l := OmniLight3D.new()
	l.position = Vector3(0, 2.1, -1.8)
	l.light_color = Color("ffd8a0")
	l.light_energy = 1.3
	l.omni_range = 5.0
	ata.add_child(l)
	l.position += c


## Ahşap sandalye (hazır model; oturağı p'de), yaw: oturanın baktığı yön
static func sandalye(ata: Node3D, p: Vector3, yaw: float) -> void:
	if Mutfak.esya(ata, "mekan2/tahta_sandalye_1977", p, Vector3(0.44, 0.9, 0.48), rad_to_deg(yaw) - 90.0) == null:
		D.sandalye(ata, p, yaw)


# ---------------------------------------------------------------- acente

## Emniyet Sigorta (dünya koordinatı: x 6..14, z −11..−5). Masa ve oturma yerleri sahnenin sabitleriyle
static func acente(ata: Node3D, ferit: Vector3, ziyaret: Vector3, masa_t: Vector3, sand_t: Vector3, r: RandomNumberGenerator) -> void:
	var o := Ofis.new()
	o.agac = true
	var c := Vector3(10.0, 0, -8.0)
	if MekanDoku.var_mi("ahsap_doseme"):
		MekanDoku.zemin(ata, c + Vector3(0, 0.014, 0), Vector2(8.0, 6.0), "ahsap_doseme", Color(0.86, 0.8, 0.74))
	else:
		o.kutu(_t(c + Vector3(0, 0.005, 0)), Vector3(8.0, 0.02, 6.0), 0.004, Color("8a7a60"))
	var dv := Color("dfd3b2")
	_duvar(ata, Vector3(8.0, 3.0, 0.2), c + Vector3(0, 1.5, -3.1), dv, true)
	Mutfak.kati(ata, Vector3(8.0, 3.2, 0.2), c + Vector3(0, 1.6, -3.1))
	for e: float in [-1.0, 1.0]:
		_duvar(ata, Vector3(0.2, 3.0, 6.0), c + Vector3(e * 4.07, 1.5, 0), dv, true)
		Mutfak.kati(ata, Vector3(0.2, 3.2, 6.0), c + Vector3(e * 4.1, 1.6, 0))
	o.kutu(_t(c + Vector3(0, 2.955, 0)), Vector3(8.0, 0.06, 6.0), 0.01, Color("ece4d0"))
	# yeşil yağlı boya bel hizası, süpürgelik, kartonpiyer (resmî daire kuşağı)
	var yb := Color("7f9a86")
	o.kutu(_t(c + Vector3(0, 0.62, -2.992)), Vector3(8.0, 1.24, 0.012), 0.003, yb)
	o.kutu(_t(c + Vector3(0, 1.25, -2.985)), Vector3(8.0, 0.035, 0.03), 0.008, Color("4a5a4e"))
	o.kutu(_t(c + Vector3(0, 0.06, -2.98)), Vector3(8.0, 0.12, 0.03), 0.008, CEVIZ_K)
	o.kutu(_t(c + Vector3(0, 2.88, -2.95)), Vector3(8.0, 0.1, 0.1), 0.03, Color("f2ecdc"))
	for e: float in [-1.0, 1.0]:
		o.kutu(_t(c + Vector3(e * 3.964, 0.62, 0)), Vector3(0.012, 1.24, 6.0), 0.003, yb)
		o.kutu(_t(c + Vector3(e * 3.955, 1.25, 0)), Vector3(0.03, 0.035, 6.0), 0.008, Color("4a5a4e"))
		o.kutu(_t(c + Vector3(e * 3.95, 0.06, 0)), Vector3(0.03, 0.12, 6.0), 0.008, CEVIZ_K)
		o.kutu(_t(c + Vector3(e * 3.92, 2.88, 0)), Vector3(0.1, 0.1, 6.0), 0.03, Color("f2ecdc"))
	# vitrin: iki geniş cam, ortada açık kapı; ceviz doğrama
	var fz := -5.0
	for seg: Array in [[6.0, 6.6], [9.0, 9.4], [10.6, 11.0], [13.4, 14.0]]:
		var w: float = seg[1] - seg[0]
		o.kutu(_t(Vector3((seg[0] + seg[1]) * 0.5, 1.5, fz)), Vector3(w, 3.0, 0.2), 0.02, CEVIZ)
		o.kutu(_t(Vector3((seg[0] + seg[1]) * 0.5, 1.45, fz + 0.1)), Vector3(w - 0.16, 2.2, 0.03), 0.012, CEVIZ.lightened(0.07))
		Mutfak.kati(ata, Vector3(w, 3.2, 0.2), Vector3((seg[0] + seg[1]) * 0.5, 1.6, fz))
	o.kutu(_t(Vector3(10.0, 2.65, fz)), Vector3(1.2, 0.7, 0.2), 0.02, CEVIZ)
	Mutfak.kati(ata, Vector3(1.2, 0.9, 0.2), Vector3(10.0, 2.75, fz))
	# açık kapı kanadı: içeri dayalı
	var kk := _t(Vector3(10.6, 0, fz - 0.12), PI * 0.5 + 0.12)
	for q: Array in [[Vector3(0.06, 1.13, 0), Vector3(0.1, 2.22, 0.045)], [Vector3(1.06, 1.13, 0), Vector3(0.1, 2.22, 0.045)], [Vector3(0.56, 0.25, 0), Vector3(0.94, 0.46, 0.045)], [Vector3(0.56, 2.18, 0), Vector3(0.94, 0.12, 0.045)]]:
		o.kutu(kk * _t(q[0]), q[1], 0.01, CEVIZ_K)
	o.kutu(kk * _t(Vector3(0.56, 1.3, 0)), Vector3(0.94, 1.66, 0.008), 0.002, Color(0.8, 0.9, 0.94, 0.15), "cam")
	for wx: Array in [[6.6, 9.0], [11.0, 13.4]]:
		var mx: float = (wx[0] + wx[1]) * 0.5
		var ww: float = wx[1] - wx[0]
		o.kutu(_t(Vector3(mx, 0.45, fz)), Vector3(ww, 0.9, 0.2), 0.02, CEVIZ)
		for k in 3:
			o.kutu(_t(Vector3(wx[0] + (k + 0.5) * ww / 3.0, 0.45, fz + 0.1)), Vector3(ww / 3.0 - 0.16, 0.6, 0.03), 0.014, CEVIZ.lightened(0.07))
		o.kutu(_t(Vector3(mx, 0.92, fz)), Vector3(ww + 0.04, 0.05, 0.28), 0.014, MERMER)
		o.kutu(_t(Vector3(mx, 2.65, fz)), Vector3(ww, 0.7, 0.2), 0.02, CEVIZ)
		o.kutu(_t(Vector3(mx, 1.6, fz)), Vector3(ww, 1.36, 0.01), 0.003, Color(0.8, 0.9, 0.94, 0.13), "cam")
		Mutfak.kati(ata, Vector3(ww, 3.2, 0.2), Vector3(mx, 1.6, fz))
		Props.label(ata, "YANGIN · KAZA · HAYAT", Vector3(mx, 1.95, fz + 0.012), 24, Color("1d2a4a"), Vector3.ZERO, ww * 0.85)
		Props.label(ata, "NAKLİYAT · OTOMOBİL", Vector3(mx, 1.7, fz + 0.012), 20, Color("8a2b22"), Vector3.ZERO, ww * 0.7)
	tabela(ata, o, Vector3(10.0, 3.6, fz + 0.16), Vector2(7.7, 0.78), Color("1d2a4a"), Color("d8ac50"), "EMNİYET SİGORTA · ACENTE", 44, Color("ffd060"))
	Props.label(ata, "Kuruluş 1977", Vector3(12.9, 3.32, fz + 0.215), 16, Color("f4f1ea"), Vector3.ZERO, 0.9)
	# Ferit Bey'in makam masası: aynalı ön yüz, çekmeceler, deri sümen, telefon, isimlik, çay, kül tablası, evrak
	var fd := Vector3(ferit.x, 0, ferit.z + 0.8)
	makam_masasi(o, fd, PI, 1.9)
	Mutfak.kati(ata, Vector3(1.9, 0.8, 0.85), fd + Vector3(0, 0.4, 0))
	o.kutu(_t(fd + Vector3(0, 0.803, -0.08)), Vector3(0.62, 0.008, 0.42), 0.003, Color("3a5a44"))
	o.kagit(fd + Vector3(0.02, 0.81, -0.06), 183.0)
	telefon(o, fd + Vector3(0.66, 0.8, -0.05), PI - 0.3)
	o.torna(_t(fd + Vector3(-0.52, 0.8, 0.12)), [[0.0, 0.004], [0.05, 0.004], [0.075, 0.03], [0.07, 0.034], [0.046, 0.012], [0.0, 0.01]], Color("7fa8bc"), 20, "parlak")
	Mutfak.esya(ata, "buro/buro_evrak_yigini", fd + Vector3(-0.72, 0.8, -0.14), Vector3(0.3, 0.2, 0.24), 12.0)
	o.kutu(_t(fd + Vector3(0.08, 0.838, 0.33), 0.0, Vector3(-0.35, 0, 0)), Vector3(0.36, 0.085, 0.02), 0.006, Color("c49a45"), "parlak")
	Props.label(ata, "FERİT BEY · MÜDÜR", fd + Vector3(0.08, 0.84, 0.345), 14, Color("2a2a2a"), Vector3(-20, 0, 0), 0.33)
	o.cay(fd + Vector3(0.36, 0.8, 0.1), 0.6)
	o.kalemlik(fd + Vector3(-0.38, 0.8, -0.28))
	koltuk77(o, Vector3(ferit.x, 0, ferit.z - 0.21), 0.0)
	sandalye(ata, Vector3(ziyaret.x, 0, ziyaret.z + 0.15), PI)
	sandalye(ata, Vector3(ziyaret.x - 1.25, 0, ziyaret.z - 0.2), PI - 0.7)
	# Tolga'nın boş masası (batı duvarı) ve kâtibin masası (doğu duvarı)
	var cd := Vector3(13.25, 0, -7.6)
	for q: Array in [[masa_t, PI * 0.5], [cd, -PI * 0.5]]:
		makam_masasi(o, q[0], float(q[1]) + PI, 1.35)
		Mutfak.kati(ata, Vector3(0.8, 0.8, 1.35), (q[0] as Vector3) + Vector3(0, 0.4, 0))
	Koridor.daktilo(ata, masa_t + Vector3(0.04, 0.8, 0.1), PI * 0.5)
	Koridor.daktilo(ata, cd + Vector3(-0.04, 0.8, 0.0), -PI * 0.5)
	o.kagit(masa_t + Vector3(0.06, 0.803, -0.38), 96.0)
	o.kagit(cd + Vector3(-0.05, 0.803, 0.42), -98.0)
	Mutfak.esya(ata, "buro/buro_evrak_yigini", cd + Vector3(0.1, 0.8, -0.46), Vector3(0.24, 0.18, 0.3), 80.0)
	sandalye(ata, Vector3(sand_t.x + 0.15, 0, sand_t.z), -PI * 0.5)
	sandalye(ata, Vector3(cd.x - 0.72, 0, cd.z), PI * 0.5)
	# çelik dosya dolapları (hazır model), üstünde tozlu klasörler; saksı, portmanto, sıra
	for k in 3:
		if Mutfak.esya(ata, "buro/buro_dosya_dolabi", c + Vector3(-3.4 + k * 0.66, 0, -2.66), Vector3(0.62, 1.42, 0.58)) == null:
			o.dolap(c + Vector3(-3.4 + k * 0.9, 0, -2.7), 0.0, Color("8a9a8c"))
	Mutfak.kati(ata, Vector3(2.0, 1.4, 0.6), c + Vector3(-2.74, 0.7, -2.68))
	for k in 5:
		o.kutu(_t(c + Vector3(-3.5 + k * 0.075, 1.58, -2.66), 0.0, Vector3(0, 0, 0.02 * (k % 3))), Vector3(0.065, 0.31, 0.26), 0.006, [Color("3a4f6a"), Color("7a3a30"), Color("3a5a44")][k % 3])
	Mutfak.esya(ata, "buro/buro_saksi", c + Vector3(3.45, 0, 2.35), Vector3(0.6, 1.25, 0.6))
	var cr := c + Vector3(3.5, 0, -2.45)
	o.torna(_t(cr), [[0.0, 0.0], [0.23, 0.0], [0.24, 0.03], [0.05, 0.06], [0.026, 0.1], [0.024, 1.72], [0.045, 1.76], [0.0, 1.8]], CEVIZ_K, 18)
	for k in 4:
		var a := k * PI * 0.5 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		o.boru(cr + Vector3(0, 1.62, 0), cr + d * 0.13 + Vector3(0, 1.66, 0), 0.011, CEVIZ_K, "mat", 7)
		o.boru(cr + d * 0.13 + Vector3(0, 1.66, 0), cr + d * 0.155 + Vector3(0, 1.75, 0), 0.011, CEVIZ_K, "mat", 7)
	var sp := cr + Vector3(cos(0.4) * 0.15, 1.74, sin(0.4) * 0.15)
	o.torna(Transform3D(Basis(Vector3.BACK, -0.22) * Basis.from_scale(Vector3(1, 1, 1.12)), sp), [[0.0, 0.0], [0.09, 0.0], [0.16, 0.008], [0.165, 0.016], [0.098, 0.012], [0.094, 0.05], [0.086, 0.11], [0.05, 0.128], [0.0, 0.112]], Color("4c4a46"), 26)
	# duvarlar: takvim, şirket afişi, çerçeveler, saat
	o.cerceve(c + Vector3(1.75, 1.95, -2.985), 0.0, 0.52, 0.7, Color("f6f1e4"), Color("8a6a34"))
	Props.label(ata, "1977", c + Vector3(1.75, 2.18, -2.95), 40, Color("b3262d"), Vector3.ZERO, 0.4)
	Props.label(ata, "TEMMUZ", c + Vector3(1.75, 2.02, -2.95), 18, Color("2a2a2a"), Vector3.ZERO, 0.32)
	for k in 31:      # Temmuz 1977: ayın biri cuma; hafta pazartesi başlar, pazarlar kırmızı
		var g := k + 4
		o.kutu(_t(c + Vector3(1.57 + (g % 7) * 0.06, 1.92 - (g / 7) * 0.055, -2.952)), Vector3(0.03, 0.03, 0.002), 0.001, Color("b3262d") if g % 7 == 6 else Color("3a3a40"))
	o.cerceve(c + Vector3(0, 2.15, -2.985), 0.0, 1.15, 0.86, Color("1d2a4a"), Color("c49a45"))
	Props.label(ata, "EMNİYET\nSİGORTA", c + Vector3(0, 2.25, -2.95), 30, Color("ffd060"), Vector3.ZERO, 0.9)
	Props.label(ata, "Yarınınız emniyette", c + Vector3(0, 1.86, -2.95), 16, Color("f4f1ea"), Vector3.ZERO, 0.9)
	o.cerceve(c + Vector3(-1.35, 2.0, -2.985), 0.0, 0.5, 0.38, Color("efe6cc"), CEVIZ_K)
	for k in 5:
		o.kutu(_t(c + Vector3(-1.35, 2.09 - k * 0.04, -2.952)), Vector3(0.34 - 0.08 * (k % 2), 0.012, 0.002), 0.001, Color("6a5a40"))
	o.saat(c + Vector3(-3.965, 2.3, -1.0), 90.0, 0.2, 9, 40)
	o.cerceve(c + Vector3(3.965, 1.95, 0.9), -90.0, 0.62, 0.86, Color("c8d4c0"), CEVIZ_K)
	Props.label(ata, "YANGINA\nKARŞI\nTEDBİR", c + Vector3(3.93, 1.98, 0.9), 26, Color("b3262d"), Vector3(0, -90, 0), 0.5)
	# tavan lambası: opal küre
	o.boru(c + Vector3(1.6, 2.94, -0.4), c + Vector3(1.6, 2.66, -0.4), 0.01, Color("c49a45"), "parlak", 6)
	var kure := []
	for k in 13:
		var a := -PI * 0.5 + PI * k / 12.0
		kure.append([cos(a) * 0.15, sin(a) * 0.15])
	var kb := Node3D.new()      # içinden ışık çıkan küre gölge atmaz
	ata.add_child(kb)
	var ko := Ofis.new()
	ko.torna(_t(c + Vector3(1.6, 2.52, -0.4)), kure, Color("fff6e0"), 28, "parlak")
	ko.kur(kb)
	for q in kb.find_children("*", "MeshInstance3D", true, false):
		(q as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.torna(_t(c + Vector3(1.6, 2.64, -0.4)), [[0.0, 0.0], [0.07, 0.0], [0.07, 0.03], [0.02, 0.05], [0.0, 0.05]], Color("c49a45"), 18, "parlak")
	o.kur(ata)


## Ceviz makam masası. yaw: ön yüzün (ziyaretçiye bakan) yönü −z
static func makam_masasi(o: Ofis, p: Vector3, yaw: float, w: float) -> void:
	var t := _t(p, yaw)
	o.golge(p + Vector3(0, 0.012, 0), rad_to_deg(yaw), w, 0.8, 0.45, 0.2)
	o.kutu(t * _t(Vector3(0, 0.775, 0)), Vector3(w, 0.05, 0.84), 0.016, CEVIZ, "parlak")
	o.kutu(t * _t(Vector3(0, 0.735, 0)), Vector3(w - 0.06, 0.04, 0.78), 0.01, CEVIZ_K)
	for e: float in [-1.0, 1.0]:
		o.kutu(t * _t(Vector3(e * (w * 0.5 - 0.24), 0.385, 0)), Vector3(0.4, 0.67, 0.74), 0.012, CEVIZ)
		for k in 3:
			o.kutu(t * _t(Vector3(e * (w * 0.5 - 0.24), 0.17 + k * 0.21, 0.372)), Vector3(0.34, 0.185, 0.02), 0.008, CEVIZ.lightened(0.06))
			o.torna(t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(e * (w * 0.5 - 0.24), 0.17 + k * 0.21, 0.38)), [[0.0, 0.0], [0.012, 0.0], [0.016, 0.014], [0.0, 0.022]], Color("c8a24a"), 12, "parlak")
		o.kutu(t * _t(Vector3(e * (w * 0.5 - 0.24), 0.025, 0)), Vector3(0.42, 0.05, 0.76), 0.012, CEVIZ_K)
	o.kutu(t * _t(Vector3(0, 0.45, -0.34)), Vector3(w - 0.86, 0.52, 0.03), 0.01, CEVIZ_K)
	var n := maxi(2, int(w / 0.5))
	for k in n:
		o.kutu(t * _t(Vector3(-w * 0.5 + (k + 0.5) * w / n, 0.4, -0.375)), Vector3(w / n - 0.12, 0.5, 0.025), 0.014, CEVIZ.lightened(0.05))


## Kollu, deri oturaklı makam koltuğu (oturak tepesi 0,45), yaw: baktığı yön +z
static func koltuk77(o: Ofis, p: Vector3, yaw: float) -> void:
	var t := _t(p, yaw)
	var dr := Color("5a2f26")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			o.boru(t * Vector3(sx * 0.25, 0, sz * 0.22), t * Vector3(sx * 0.24, 0.4, sz * 0.2), 0.022, CEVIZ_K, "mat", 9)
		o.boru(t * Vector3(sx * 0.27, 0.4, 0.2), t * Vector3(sx * 0.28, 0.66, 0.17), 0.018, CEVIZ_K, "mat", 8)
		o.kutu(t * _t(Vector3(sx * 0.285, 0.68, -0.02)), Vector3(0.06, 0.035, 0.44), 0.014, CEVIZ_K)
	o.kutu(t * _t(Vector3(0, 0.385, 0)), Vector3(0.54, 0.05, 0.5), 0.014, CEVIZ_K)
	o.kutu(t * _t(Vector3(0, 0.425, 0)), Vector3(0.5, 0.07, 0.46), 0.03, dr, "parlak")
	o.kutu(t * _t(Vector3(0, 0.82, -0.27), 0.0, Vector3(-0.13, 0, 0)), Vector3(0.52, 0.62, 0.05), 0.02, CEVIZ_K)
	o.kutu(t * _t(Vector3(0, 0.83, -0.24), 0.0, Vector3(-0.13, 0, 0)), Vector3(0.43, 0.5, 0.06), 0.03, dr, "parlak")


## Kadranlı siyah telefon
static func telefon(o: Ofis, p: Vector3, yaw: float) -> void:
	var t := _t(p, yaw)
	var s := Color("17181b")
	o.kutu(t * _t(Vector3(0, 0.03, 0)), Vector3(0.2, 0.06, 0.2), 0.025, s, "parlak")
	o.kutu(t * _t(Vector3(0, 0.075, -0.03)), Vector3(0.13, 0.07, 0.1), 0.03, s, "parlak")
	var k := t * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.068, 0.06))
	o.torna(k, [[0.0, 0.0], [0.052, 0.0], [0.05, 0.008], [0.0, 0.009]], Color("c8ccd0"), 24, "parlak")
	for i in 10:
		var a := i * TAU / 12.0 + 0.6
		o.torna(k * Transform3D(Basis(), Vector3(cos(a) * 0.036, 0.0092, sin(a) * 0.036)), [[0.0075, 0.0], [0.0, 0.0004]], Color("f4efe0"), 10)
	o.torna(k * Transform3D(Basis(), Vector3(0, 0.0095, 0)), [[0.018, 0.0], [0.0, 0.001]], Color("f0ead8"), 14)
	o.boru(t * Vector3(-0.1, 0.125, -0.035), t * Vector3(0.1, 0.125, -0.035), 0.013, s, "parlak", 10)
	for e: float in [-1.0, 1.0]:
		o.torna(t * _t(Vector3(e * 0.105, 0.092, -0.035)), [[0.0, 0.0], [0.03, 0.0], [0.032, 0.016], [0.018, 0.04], [0.0, 0.046]], s, 16, "parlak")


# ---------------------------------------------------------------- araba

## Yetmişlerin yerli sedanı (hazır model), boyası renge çekilir. yaw 0: burnu +x
static func araba(ata: Node3D, p: Vector3, yaw: float, renk: Color, boy := Vector3(4.2, 1.42, 1.66), engel := true) -> Node3D:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = yaw
	ata.add_child(n)
	Mutfak.esya(n, "istanbul2026/istanbul2026_eski_otomobil", Vector3.ZERO, boy, 0.0, {"doygunluk": 0.0, "ton": renk})
	var o := Ofis.new()
	o.golge(Vector3(0, 0.004, 0), 0.0, boy.x * 0.9, boy.z * 0.85, 0.6, 0.3)
	o.kur(n)
	if engel:
		Mutfak.kati(n, Vector3(boy.x, 1.4, boy.z), Vector3(0, 0.7, 0))
	return n
