extends RefCounted
## Sokakta kıvrılmış uyuyan köpek / kedi ve yerde yemlenen güvercinler (iki top ve bir kutuydu: çuval gibi duruyordu).
## Tek ağ, köşe renkli; canli_kit'in halka tüpü ve kıl dokulu malzemesiyle.

const CK := preload("res://scripts/world/ist/canli_kit.gd")

static var _ag := {}

const KOPEK_DON := [[Color("b58a58"), Color("e2cda6"), Color("7c5a38")], [Color("4a4038"), Color("b98a58"), Color("352d28")],
	[Color("cbbfa8"), Color("efe8da"), Color("8d7c66")]]
const KEDI_DON := [[Color("cf8740"), Color("f0dcbc"), Color("a35c24")], [Color("77706a"), Color("d8d2c8"), Color("46403c")]]


## Halka: tüp yatay düzlemde gider; dik yarıçap (dy), yatay yarıçap (en)
static func _h(c: Vector3, dy: float, en: float, k: Color) -> Array:
	return [c, dy, en, en, k]


static func _cember(a: float, r: float, y: float) -> Vector3:
	return Vector3(cos(a) * r, y, sin(a) * r)


static func ag(kopek := true, cesit := 0) -> ArrayMesh:
	var don: Array = KOPEK_DON if kopek else KEDI_DON
	var ci := absi(cesit) % don.size()
	var key := "%s%d" % [kopek, ci]
	if _ag.has(key):
		return _ag[key]
	var ana: Color = don[ci][0]
	var acik: Color = don[ci][1]
	var koyu: Color = don[ci][2]
	var acc := CK.Acc.new()
	var yan := Vector3.UP
	# Gövde: kalçadan boyna 235° yay. [yay oranı, dik, en]
	var prof := [[0.0, 0.070, 0.062], [0.06, 0.106, 0.100], [0.16, 0.134, 0.124], [0.31, 0.110, 0.100], [0.46, 0.098, 0.092], [0.62, 0.126, 0.112],
		[0.76, 0.130, 0.112], [0.90, 0.098, 0.086], [1.0, 0.080, 0.068]]
	var n := 26
	var r := 0.172
	var hal: Array = []
	for i in n + 1:
		var t := float(i) / n
		var j := 0
		while j < prof.size() - 2 and float(prof[j + 1][0]) < t:
			j += 1
		var u := smoothstep(0.0, 1.0, (t - float(prof[j][0])) / (float(prof[j + 1][0]) - float(prof[j][0])))
		var dy := lerpf(prof[j][1], prof[j + 1][1], u)
		var en := lerpf(prof[j][2], prof[j + 1][2], u)
		var k := ana.lerp(koyu, 0.16 + 0.10 * sin(t * 9.0))
		if not kopek and i % 3 == 0:
			k = koyu      # tekir çizgisi
		elif kopek and t > 0.86:
			k = ana.lerp(acik, 0.25)
		hal.append(_h(_cember(deg_to_rad(-15.0 + 235.0 * t), r, dy * 0.93), dy, en, k))
	CK._tube(acc, hal, 20, true, true, 1.0, [], 0.018, yan)
	if kopek:      # sırtı koyu eyer, karnı açık; alaca köpekte iri kahve benek
		for i in acc.v.size():
			var p := acc.v[i]
			var ny := acc.n[i].y
			var c := acc.c[i].lerp(koyu, 0.46 * smoothstep(0.30, 0.95, ny)).lerp(acik, 0.55 * smoothstep(-0.05, -0.7, ny))
			if ci == 2:
				c = c.lerp(Color("7a4f2e"), 0.85 * smoothstep(0.10, 0.24, sin(p.x * 13.0 + 0.6) * sin(p.z * 11.0 + 1.9) + 0.2 * sin(p.y * 24.0)))
			acc.c[i] = c
	# But ve dizden kıvrık arka ayak (halkanın iç yanında, burna doğru)
	CK._ell(acc, _cember(deg_to_rad(8.0), 0.205, 0.105), Vector3(0.082, 0.098, 0.125), ana.lerp(koyu, 0.10), 12, Basis(Vector3.UP, deg_to_rad(-8.0)))
	var ark := [Vector3(0.235, 0.045, 0.075), Vector3(0.245, 0.034, -0.02), Vector3(0.225, 0.029, -0.105), Vector3(0.190, 0.026, -0.165), Vector3(0.150, 0.024, -0.195)]
	var ah: Array = []
	for i in ark.size():
		ah.append(_h(ark[i], [0.040, 0.030, 0.024, 0.024, 0.021][i], [0.040, 0.030, 0.024, 0.028, 0.024][i], ana if i < 3 else acik))
	CK._tube(acc, ah, 9, true, true, 1.0, [], 0.0, yan)
	# Katlanmış ön ayaklar (çenenin altında)
	for s in 2:
		var o := Vector3(0.0, 0.0, -0.045 * s)
		var on := [Vector3(-0.125, 0.052, -0.165), Vector3(-0.055, 0.032, -0.212), Vector3(0.020, 0.027, -0.222), Vector3(0.080, 0.025, -0.205)]
		var oh: Array = []
		for i in on.size():
			oh.append(_h((on[i] as Vector3) + o * (0.4 + 0.2 * i), [0.040, 0.028, 0.023, 0.022][i], [0.036, 0.027, 0.022, 0.026][i], ana if i < 2 else acik))
		CK._tube(acc, oh, 9, true, true, 1.0, [], 0.0, yan)
	# Kuyruk: kalçadan dışarıdan dolanıp burnun önüne gelir
	var kh: Array = []
	for i in 13:
		var t := float(i) / 12.0
		var a := deg_to_rad(-18.0 - 92.0 * t)
		var kal := lerpf(0.030, 0.007, t) * (1.0 + (0.55 if kopek else 0.12) * sin(PI * minf(t * 1.15, 1.0)))
		var kr := ana.lerp(koyu, 0.35) if kopek else (koyu if i % 3 == 0 else ana)
		kh.append(_h(_cember(a, lerpf(0.215, 0.318, smoothstep(0.0, 0.45, t)), maxf(kal * 0.92, lerpf(0.075, 0.0, smoothstep(0.0, 0.5, t)))), kal, kal, kr if t < 0.90 else kr.lerp(acik, 0.6)))
	CK._tube(acc, kh, 9, true, true, 1.0, [], 0.03, yan)
	# Boyun ve baş: ön ayakların üstünde, burun kuyruğa dönük
	var b0 := _cember(deg_to_rad(220.0), r, 0.085)
	var kafa := Vector3(-0.050, 0.114, -0.180)
	var ileri := Vector3(0.93, -0.16, -0.30).normalized()
	CK._tube(acc, [_h(b0, 0.080, 0.068, ana), _h(b0.lerp(kafa, 0.5) + Vector3(0, 0.012, 0), 0.070, 0.062, ana.lerp(acik, 0.12)), _h(kafa, 0.060, 0.056, ana)], 12, false, false, 1.0, [], 0.0, yan)
	var kb := Basis.looking_at(-ileri, Vector3.UP)      # +Z = burun yönü
	CK._ell(acc, kafa, Vector3(0.058, 0.055, 0.070), ana, 14, kb)
	var bu := 0.105 if kopek else 0.052
	var agiz: Array = []
	for i in 5:
		var t := float(i) / 4.0
		var g := lerpf(0.042, 0.021 if kopek else 0.026, smoothstep(0.0, 0.8, t))
		agiz.append(_h(kafa + kb * Vector3(0, -0.014 - 0.006 * t, 0.034 + bu * t), g * 0.92, g, ana.lerp(koyu if kopek and ci != 1 else acik, 0.55 * t)))
	CK._tube(acc, agiz, 10, false, true, 1.0, [], 0.0, yan)
	CK._ell(acc, kafa + kb * Vector3(0, -0.006, 0.042 + bu), Vector3(0.012, 0.010, 0.010) * (1.0 if kopek else 0.6), Color("1c1614") if kopek else Color("b0695c"), 8, kb)
	for s: float in [-1.0, 1.0]:
		# kapalı göz: ince koyu çizgi
		var gz := kafa + kb * Vector3(s * 0.036, 0.013, 0.044)
		CK._ell(acc, gz, Vector3(0.0035, 0.0035, 0.013), Color("241a16"), 6, kb * Basis(Vector3.UP, s * 0.62) * Basis(Vector3.RIGHT, 0.25))
		# kulak: köpekte yana düşük, kedide dik üçgen
		if kopek:
			var k0 := kafa + kb * Vector3(s * 0.036, 0.045, -0.018)
			var k1 := kafa + kb * Vector3(s * 0.066, 0.034, -0.012)
			var k2 := kafa + kb * Vector3(s * 0.074, -0.004, 0.006)
			CK._tube(acc, [_rg(k0, 0.010, 0.024, koyu), _rg(k1, 0.009, 0.027, koyu), _rg(k2, 0.005, 0.012, koyu.darkened(0.15))], 8, true, true, 1.0, [], 0.0, kb.x * s)
		else:
			var k0 := kafa + kb * Vector3(s * 0.034, 0.038, -0.008)
			var k1 := kafa + kb * Vector3(s * 0.045, 0.082, -0.012)
			CK._tube(acc, [_rg(k0, 0.022, 0.010, ana), _rg(k0.lerp(k1, 0.6), 0.011, 0.006, ana), _rg(k1, 0.002, 0.002, koyu)], 8, false, true, 1.0, [], 0.0, kb.x)
	var m := acc.mesh()
	_ag[key] = m
	return m


static func _rg(c: Vector3, rx: float, ry: float, k: Color) -> Array:
	return [c, rx, ry, ry, k]


## Yere konur: boy 1 = 57 cm'lik halka (orta boy köpek); kedi 0,62
static func kur(parent: Node3D, kopek := true, cesit := 0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Uyuyan_Kopek" if kopek else "Uyuyan_Kedi"
	mi.mesh = ag(kopek, cesit)
	mi.material_override = CK.mat()
	mi.scale = Vector3.ONE * ((1.08 + 0.05 * (absi(cesit) % 4)) if kopek else 0.66)
	mi.rotation.y = float(absi(cesit) % 12) * TAU / 12.0
	mi.visibility_range_end = 60.0
	parent.add_child(mi)
	_yerles(mi)
	return mi


## Hayvan düz yerde yatar: kaldırımın kenar taşına yarım binmesin diye evden dışarı doğru ilk düz yere kayar, yüksekliği
## katı zeminden alır; düz yer yoksa görünmez.
static func _yerles(mi: MeshInstance3D) -> void:
	if not mi.is_inside_tree():
		mi.tree_entered.connect(func() -> void: _yerles(mi), CONNECT_ONE_SHOT)
		return
	for i in 3:
		await mi.get_tree().physics_frame
		if not is_instance_valid(mi) or not mi.is_inside_tree():
			return
	var uzay := mi.get_world_3d().direct_space_state
	var o := mi.global_position
	var dis := (mi.get_parent() as Node3D).global_basis.z.normalized()
	for k in 9:
		var c := o + dis * (0.12 * k)
		var enaz := INF
		var encok := -INF
		for j in 7:
			var q := c + (Vector3.ZERO if j == 6 else Vector3(cos(j * TAU / 6.0), 0, sin(j * TAU / 6.0)) * 0.3 * mi.scale.x)
			var h := uzay.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.7, 0), q - Vector3(0, 0.7, 0)))
			var y: float = h["position"].y if not h.is_empty() else INF
			enaz = minf(enaz, y)
			encok = maxf(encok, y)
		if encok < INF and encok - enaz < 0.03:
			mi.global_position = Vector3(c.x, (enaz + encok) * 0.5, c.z)
			return
	mi.visible = false


## Yemlenen güvercinler: tek ağ. yerler: Array[Vector3] (kökün yereli)
static func guvercinler(parent: Node3D, yerler: Array, tohum := 1) -> MeshInstance3D:
	var acc := CK.Acc.new()
	for i in yerler.size():
		var b := Basis(Vector3.UP, (tohum * 1.7 + i * 2.399))
		acc.add(CK.birikim("guvercin", 0 if yerler.size() < 5 else 1, {"poz": "otla" if (i + tohum) % 3 == 0 else "dur", "tohum": tohum + i}), Transform3D(b.scaled(Vector3.ONE * 0.42), yerler[i]))
	var mi := MeshInstance3D.new()
	mi.name = "Guvercinler"
	mi.mesh = acc.mesh()
	mi.material_override = CK.mat()
	mi.visibility_range_end = 60.0
	parent.add_child(mi)
	return mi
