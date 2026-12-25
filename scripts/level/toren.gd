extends RefCounted
## BÖLÜM 27, AHİTNAME TÖRENİ: Galata Kulesi'nin önündeki meydan. Kulenin moloz taşı, dökük sıvalı evler, dükkân gölgeliği, asma,
## çamaşır, saksı; masada divit, mühür, mum, teslim edilen anahtar destesi; her biri kendi işinde halk. class_name YOK: preload ile.

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Ofis := preload("res://scripts/level/ofis.gd")
const TAS := preload("res://scripts/level/tas_siva.gdshader")
const AgacKume := preload("res://scripts/level/agac_kume.gd")
const El := preload("res://scripts/level/el_sabit.gd")

static var _m := {}


static func _mat(renk: Color, siva: Color, sivali: bool, kule: Vector3, tohum: float, dokuk := 0.0) -> ShaderMaterial:
	var key := "%s|%s|%s|%s|%.2f|%.2f" % [renk.to_html(), siva.to_html(), sivali, kule, tohum, dokuk]
	if not _m.has(key):
		var m := ShaderMaterial.new()
		m.shader = TAS
		m.set_shader_parameter("renk", renk)
		m.set_shader_parameter("siva_renk", siva)
		m.set_shader_parameter("siva_var", 1.0 if sivali else 0.0)
		m.set_shader_parameter("kule_m", kule)
		m.set_shader_parameter("ts_tohum", tohum)
		m.set_shader_parameter("dokuk", dokuk)
		m.set_shader_parameter("doku", Dressing.siva_doku())
		_m[key] = m
	return _m[key]


## Kulenin ve surun taşı ile meydan evlerinin sıvası. Taşlar bir metreye varan tek tip bloktu, evler düz beyaz levhaydı.
static func giydir(galata: Node3D, kule: Vector3) -> void:
	var moloz := Props._pattern_tex("rubble")
	var sva := Props._pattern_tex("plaster")
	var i := 0
	for b in galata.get_children():
		var mi: MeshInstance3D = b as MeshInstance3D
		if mi == null and b is StaticBody3D and b.get_child_count() > 0:
			mi = b.get_child(0) as MeshInstance3D
		if mi == null or not mi.visible:
			continue
		var eski := mi.material_override as StandardMaterial3D
		if eski == null:
			continue
		var c: Vector3 = (b as Node3D).position
		var uz := Vector2(c.x - kule.x, c.z - kule.z).length()
		var kut := mi.mesh as BoxMesh      # cephesiz köşe evlerinin de duvarı (düz beyaz kalıyordu)
		if (b.has_meta("facade") or (kut != null and eski.albedo_texture == sva and kut.size.y > 3.0)) and uz < 34.0:
			i += 1
			# Her evin sıvası ve altından çıkanı ayrı: kireç, aşı boyası, boz; altında moloz taş ya da tuğla. Çoğu ev bakımlı
			var sv := eski.albedo_color.lerp([Color("d9c6a4"), Color("d2a878"), Color("d8d2c4"), Color("cfa08a"), Color("dcc890")][i % 5], 0.62)
			mi.material_override = _mat([Color("a89a86"), Color("b98d70"), Color("a39a8c"), Color("b09a7c")][i % 4], sv, true, Vector3.ZERO, float(i % 7) * 1.37, [-0.02, -0.16, -0.09, -0.20, -0.05][i % 5])
		elif eski.albedo_texture == moloz and uz < 13.0:
			if uz > 3.4 and uz < 4.6 and b is StaticBody3D:
				mi.material_override = _mat(Color("a59b8a"), Color.WHITE, false, Vector3(kule.x, kule.z, 4.2), 0.0)
			elif uz >= 4.6:
				mi.material_override = _mat(Color("a8a08e"), Color.WHITE, false, Vector3.ZERO, 3.0)


## Meydanın batı yanı dükkânlı, asmalı; üst katlarda çamaşır; kapı önlerinde saksı ve sıra. batı/doğu: cephe yüzünün x'i
static func sokak(ata: Node3D, kule: Vector3) -> void:
	var d := Dressing.new(2706)
	var bx := kule.x - 12.2 + 0.03
	var dx := kule.x + 12.2 - 0.03
	var z0 := kule.z + 8.0
	# Batı 1. ev: manav gölgeliği ve tezgâhı, yanında küfe ile fıçı
	d.at(Vector3(bx, 0, z0 - 0.4), PI * 0.5)
	d.stall(Vector3(0.2, 0, 0.35), Color("8a3a2c"))
	d.barrel(Vector3(-1.75, 0, 0.5))
	d.sack(Vector3(1.75, 0, 0.55))
	d.basket(Vector3(1.65, 0, 1.15), Color("7d9450"))
	# Batı 2. ev: kapının üstüne sarılmış asma, altında sıra ve saksılar
	d.at(Vector3(bx, 0, z0 - 5.4), PI * 0.5)
	d.bench(Vector3(-0.9, 0, 0.55))
	d.pots(Vector3(1.7, 0, 0.1))
	AgacKume.asma_cardagi(ata, Vector3(bx + 1.15, 0, z0 - 5.4), Vector2(2.1, 4.2), 2.62, Color("5e4630"), 27, 150)
	# Batı 3. ev: su küpleri, saksı
	d.at(Vector3(bx, 0, z0 - 10.8), PI * 0.5)
	d.amphorae(Vector3(-1.5, 0, 0.5))
	d.pots(Vector3(1.4, 0, 0.1))
	# Doğu evleri (merdivenin arkasında)
	d.at(Vector3(dx, 0, z0 - 10.8), -PI * 0.5)
	d.pots(Vector3(-1.5, 0, 0.1))
	d.firewood(Vector3(1.4, 0, 0.45))
	# Üst kat pencerelerinin önünde duvara gerili çamaşır ipi
	d.at(Vector3.ZERO, 0.0)
	for q: Array in [[bx, z0 - 5.4, 1.0, 5.55], [bx, z0 - 10.8, 1.0, 4.75], [dx, z0 - 0.2, -1.0, 5.3], [dx, z0 - 5.4, -1.0, 4.9]]:
		var x: float = float(q[0]) + float(q[2]) * 0.42
		var y: float = q[3]
		for s: float in [-1.0, 1.0]:      # ipi taşıyan demir çubuk
			d.cyl(0.018, 0.5, Vector3(float(q[0]) + float(q[2]) * 0.22, y, float(q[1]) + s * 1.9), Color("3a3632"), Vector3(0, 0, 90), 5)
		d.laundry(Vector3(x, y, float(q[1]) - 1.9), Vector3(x, y - 0.03, float(q[1]) + 1.9))
	# Törenin sancağı: paşanın arkasında, taş kaideye oturmuş gönder
	d.at(kule + Vector3(-3.7, 0, 5.0), 0.0)
	d.cyl(0.24, 0.32, Vector3(0, 0.16, 0), Color("8d8474"), Vector3.ZERO, 10, 0.8)
	d.sancak(Vector3(0, 0.1, 0), 4.6, 1.5, 1.05, Color("a5202a"))
	d.build(ata)


## Eski demir anahtar: halka baş, bilezikli gövde, dişli pala. g: gövdenin yönü (yer düzleminde), ucu ileride
static func _anahtar(o: Ofis, p: Vector3, yaw: float, boy: float, renk: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	var f := b * Vector3(0, 0, 1)
	var y := b * Vector3(1, 0, 0)
	var r := boy * 0.036
	var bas := p + f * boy * 0.13
	for i in 10:
		var a0 := TAU * i / 10.0
		var a1 := TAU * (i + 1) / 10.0
		o.boru(p + (f * cos(a0) + y * sin(a0) * 0.82) * boy * 0.13, p + (f * cos(a1) + y * sin(a1) * 0.82) * boy * 0.13, r * 0.85, renk, "metal", 6)
	o.boru(bas, p + f * boy, r, renk, "metal", 8)
	for t: float in [0.20, 0.27]:
		o.boru(p + f * boy * t, p + f * boy * (t + 0.03), r * 1.55, renk, "metal", 8)
	for k in 3:
		o.kutu(Transform3D(b, p + f * boy * (0.80 + k * 0.066) + y * boy * (0.075 if k != 1 else 0.06)), Vector3(boy * (0.12 if k != 1 else 0.09), r * 1.1, boy * 0.042), r * 0.25, renk, "metal")


## Masanın üstü (o: örtünün üst yüzünün ortası): divit ile hokka, kamış kalem, mühür, mum ve kırmızı balmumu, kadife yastıkta
## halkaya dizili anahtarlar. Masanın iki ucunda birer iskemle.
static func masa(ata: Node3D, o: Vector3) -> void:
	var k := Ofis.new()
	var PIR := Color("c49a4a")
	# Hokka: boğumlu pirinç, ağzında mürekkep, içinde kamış kalem; yanında açık divit (kalem kutusu) ve içinde iki kalem
	var hp := o + Vector3(-0.50, 0, 0.12)
	k.torna(Transform3D(Basis.IDENTITY, hp), [[0.036, 0.0], [0.038, 0.006], [0.030, 0.012], [0.041, 0.030], [0.042, 0.044], [0.026, 0.060], [0.024, 0.066], [0.031, 0.072], [0.030, 0.076], [0.021, 0.075], [0.020, 0.062]], PIR, 22, "metal")
	k.torna(Transform3D(Basis.IDENTITY, hp + Vector3(0, 0.060, 0)), [[0.021, 0.0], [0.001, 0.001]], Color("0d0c10"), 16, "parlak")
	k.boru(hp + Vector3(0.004, 0.030, 0), hp + Vector3(0.060, 0.215, -0.045), 0.0042, Color("a9854c"), "mat", 7)
	var dv := Basis(Vector3.UP, 0.42)
	var dp := o + Vector3(-0.645, 0, 0.17)
	k.kutu(Transform3D(dv, dp + Vector3(0, 0.014, 0)), Vector3(0.050, 0.028, 0.235), 0.010, PIR.darkened(0.12), "metal")
	k.kutu(Transform3D(dv, dp + Vector3(0, 0.0285, 0)), Vector3(0.036, 0.003, 0.215), 0.001, Color("2a1a12"))
	for q: float in [-0.009, 0.008]:
		k.boru(dp + dv * Vector3(q, 0.032, -0.09), dp + dv * Vector3(q * 0.4, 0.032, 0.10), 0.0038, Color("8f6a38") if q < 0.0 else Color("b8935a"), "mat", 7)
	# Şamdan: balmumu eritmek için; mumun tepesi erimiş, fitili kara
	var sp := o + Vector3(-0.655, 0, -0.24)
	k.torna(Transform3D(Basis.IDENTITY, sp), [[0.062, 0.0], [0.064, 0.008], [0.040, 0.020], [0.014, 0.034], [0.011, 0.060], [0.020, 0.072], [0.011, 0.084], [0.012, 0.120], [0.034, 0.134], [0.035, 0.140], [0.014, 0.138]], PIR, 24, "metal")
	k.torna(Transform3D(Basis.IDENTITY, sp + Vector3(0, 0.136, 0)), [[0.013, 0.0], [0.0128, 0.105], [0.0105, 0.112], [0.004, 0.106]], Color("e9dcb6"), 16)
	for q: Array in [[0.4, 0.045], [2.3, 0.070], [4.4, 0.032]]:
		var u := Vector3(cos(q[0]), 0, sin(q[0])) * 0.0125
		k.boru(sp + u + Vector3(0, 0.244, 0), sp + u + Vector3(0, 0.244 - float(q[1]), 0), 0.0028, Color("efe4c4"), "mat", 6)
	k.boru(sp + Vector3(0, 0.240, 0), sp + Vector3(0.003, 0.262, 0), 0.0013, Color("1a1512"), "mat", 5)
	# Mühür: pirinç taban, armut biçimi ağaç sap; yanında erimiş balmumu çubuğu ve damlası
	var mp := o + Vector3(-0.42, 0, -0.16)
	k.torna(Transform3D(Basis.IDENTITY, mp), [[0.026, 0.0], [0.027, 0.012], [0.018, 0.018], [0.012, 0.024]], Color("c49a4a"), 18, "metal")
	k.torna(Transform3D(Basis.IDENTITY, mp), [[0.011, 0.022], [0.013, 0.036], [0.020, 0.060], [0.021, 0.074], [0.013, 0.088], [0.001, 0.092]], Color("5a3420"), 18, "parlak")
	k.boru(o + Vector3(-0.56, 0.008, -0.06), o + Vector3(-0.47, 0.008, -0.02), 0.0075, Color("a3201c"), "parlak", 8)
	k.torna(Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.8)), o + Vector3(-0.455, 0.0005, -0.01)), [[0.016, 0.0], [0.013, 0.003], [0.001, 0.004]], Color("9c1c1a"), 12, "parlak")
	# Yastık ve anahtar destesi
	var y := o + Vector3(0.52, 0.0, -0.02)
	var yb := Basis(Vector3.UP, deg_to_rad(-14.0))
	k.kutu(Transform3D(yb, y + Vector3(0, 0.028, 0)), Vector3(0.36, 0.056, 0.30), 0.026, Color("2f5138"), "mat")
	for e: Array in [[Vector3(-0.172, 0.028, -0.142), Vector3(0.172, 0.028, -0.142)], [Vector3(0.172, 0.028, -0.142), Vector3(0.172, 0.028, 0.142)],
			[Vector3(0.172, 0.028, 0.142), Vector3(-0.172, 0.028, 0.142)], [Vector3(-0.172, 0.028, 0.142), Vector3(-0.172, 0.028, -0.142)]]:
		k.boru(y + yb * ((e[0] as Vector3) * Vector3(1.035, 1, 1.04)), y + yb * ((e[1] as Vector3) * Vector3(1.035, 1, 1.04)), 0.0055, Color("c9a24a"), "mat", 6)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var q := y + yb * Vector3(sx * 0.182, 0.026, sz * 0.152)
			k.torna(Transform3D(yb * Basis(Vector3(sz, 0, -sx).normalized(), 1.35), q), [[0.004, 0.0], [0.011, 0.008], [0.008, 0.016], [0.014, 0.05], [0.001, 0.051]], Color("c9a24a"), 8)
	var ust := y + Vector3(-0.02, 0.064, -0.075)
	var demir := Color("a39c92")
	for i in 16:
		var a0 := TAU * i / 16.0
		var a1 := TAU * (i + 1) / 16.0
		k.boru(ust + Vector3(cos(a0), 0, sin(a0)) * 0.048, ust + Vector3(cos(a1), 0, sin(a1)) * 0.048, 0.0042, demir, "metal", 6)
	for q: Array in [[0.05, 0.0, 0.215, demir], [0.52, 0.004, 0.185, Color("b0a08c")], [-0.42, 0.003, 0.20, Color("8f8a86")], [1.02, 0.007, 0.15, Color("d8ac58")]]:
		var yo := Basis(Vector3.UP, float(q[0])) * Vector3(0, 0, 1)
		_anahtar(k, ust + yo * 0.046 + Vector3(0, float(q[1]) + 0.003, 0), float(q[0]), float(q[2]), q[3])
	k.kur(ata)
	var isk := Ofis.new()
	isk.agac = true
	for q: Array in [[Vector3(-1.45, -o.y, 0.62), 24.0], [Vector3(0.75, -o.y, -0.98), -12.0]]:
		var ip: Vector3 = o + (q[0] as Vector3)
		var ib := Basis(Vector3.UP, deg_to_rad(q[1]))
		isk.kutu(Transform3D(ib, ip + Vector3(0, 0.445, 0)), Vector3(0.40, 0.042, 0.30), 0.012, Color("7a5434"), "ahsap")
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				isk.boru(ip + ib * Vector3(sx * 0.185, 0.0, sz * 0.135), ip + ib * Vector3(sx * 0.135, 0.43, sz * 0.095), 0.019, Color("6a4628"), "ahsap", 8)
			isk.boru(ip + ib * Vector3(sx * 0.166, 0.16, -0.12), ip + ib * Vector3(sx * 0.166, 0.16, 0.12), 0.012, Color("6a4628"), "ahsap", 6)
		isk.boru(ip + ib * Vector3(-0.166, 0.16, 0), ip + ib * Vector3(0.166, 0.16, 0), 0.012, Color("6a4628"), "ahsap", 6)
		Mutfak.kati(ata, Vector3(0.4, 0.46, 0.3), ip + Vector3(0, 0.23, 0), float(q[1]))
	isk.kur(ata)


static func _bak(p: Node3D, yer: Vector3, hedef: Vector3) -> void:
	p.look_at_from_position(yer, Vector3(hedef.x, yer.y, hedef.z), Vector3.UP)
	p.rotate_y(PI)


static func _poz(p: Node3D, a: String) -> void:
	if p.get("rig") == null:
		p.ready.connect(func() -> void: _poz(p, a), CONNECT_ONE_SHOT)
		return
	p.rig.activity = a


## Masanın önündeki döşeme: sabah yıkanmış taşların kurumamış lekesi ve kovası, yem küfesinden dökülen saman, arpaya inmiş
## güvercinler (yaklaşınca havalanır). Ön orta boş ve düzdü
static func zemin(ata: Node3D, c: Vector3) -> void:
	for q: Array in [[Vector3(1.55, 0.010, 3.05), Vector2(2.3, 1.35), 0.35, 1.7], [Vector3(-2.35, 0.010, 2.55), Vector2(1.3, 0.8), -0.5, 4.2]]:
		var mi := MeshInstance3D.new()
		mi.name = "IslakLeke"
		var pm := PlaneMesh.new()
		pm.size = q[1]
		mi.mesh = pm
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/level/islak_leke.gdshader")
		m.set_shader_parameter("doku", Dressing.siva_doku())
		m.set_shader_parameter("to", q[3])
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = c + (q[0] as Vector3)
		mi.rotation.y = q[2]
		ata.add_child(mi)
	Mutfak.kova(ata, c + Vector3(2.62, 0, 2.62), 0.15, 0.27, Color("5f7476"))
	var IZ := preload("res://scripts/level/zemin_iz.gd")
	IZ.saman(ata, [[c + Vector3(-0.95, 0, 3.25), 0.55, 46], [c + Vector3(-1.75, 0, 3.75), 0.42, 22], [c + Vector3(-0.2, 0, 2.55), 0.5, 14], [c + Vector3(0.7, 0, 4.2), 0.7, 10]], 27)
	Mutfak.tane_dokuntu(ata, c + Vector3(0.15, 0.0, 2.05), 0.34, 0.06, Color("c79a55"), 27)
	preload("res://scripts/level/kus_suru.gd").kur(ata, [c + Vector3(-0.12, 0, 2.22), c + Vector3(0.32, 0, 1.86), c + Vector3(0.62, 0, 2.30), c + Vector3(-0.42, 0, 1.78), c + Vector3(1.02, 0, 1.72), c + Vector3(0.12, 0, 2.62)], {"ur": 2.2, "seed": 27})


## Yeniçeriler: dış ikisi mızraklı nöbetçi, iç ikisinden biri elleri arkada kalabalığa, öbürü eli kuşağında masaya bakar
static func askerler(ata: Node3D, c: Vector3) -> void:
	for q: Array in [[Vector3(-2.75, 0, -1.75), Color("b3262d"), "mizrak", Vector3(-1.4, 0, 9)], [Vector3(-1.95, 0, -2.25), Color("3a6b3a"), "arka", Vector3(-3.5, 0, 6)],
			[Vector3(2.35, 0, -2.0), Color("2f5fa8"), "", Vector3(0.2, 0, -0.6)], [Vector3(3.35, 0, -1.55), Color("b3262d"), "mizrak", Vector3(2.4, 0, 9)]]:
		var g := Soldier.new(q[1], "stand", "bork")
		ata.add_child(g)
		_bak(g, c + (q[0] as Vector3), c + (q[3] as Vector3))
		if q[2] == "mizrak":
			g.equip("spear")
			var dik := func() -> void:      # nöbette mızrak tam dik (4° öne, 3° dışa yatıktı; kadrajda ucu duvara giriyor gibiydi)
				for m: Node in g.find_children("Spear", "Node3D", true, false):
					m.set_meta("tam_dik", true)
			if g.is_node_ready():
				dik.call()
			else:
				g.ready.connect(dik, CONNECT_ONE_SHOT)
		elif q[2] == "arka":
			_poz(g, "hands_behind")


## Halk ve Ceneviz ileri gelenleri: e üç ileri gelen, h on kişi (bölüm kurar, burada yer ve iş alırlar)
static func halk(ata: Node3D, c: Vector3, e: Array, h: Array, masa_ust: float) -> void:
	var el := El.new()
	el.name = "ElSabit"
	ata.add_child(el)
	# İleri gelenlerden biri masanın ucunda fermana eğilmiş okuyor; öbür ikisi aralarında konuşuyor
	_bak(e[0], c + Vector3(-1.16, 0, -0.62), c + Vector3(0.2, 0, -0.60))
	var ok: Node3D = e[0]
	var egil := func() -> void:
		if not is_instance_valid(ok) or ok.get("rig") == null:
			return
		var tw := ok.create_tween().set_loops()
		tw.tween_property(ok.rig, "bel_egim", 0.62, 1.4).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(9.0)
		tw.tween_property(ok.rig, "bel_egim", 0.20, 1.5).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(3.5)
	Crowd.sonra(ata, 0.6, egil)
	var egik := func() -> bool: return is_instance_valid(ok) and ok.get("rig") != null and float(ok.rig.bel_egim) > 0.42
	el.dayan(ok, "l", c + Vector3(-0.66, masa_ust, -0.34), Vector3(1.0, 0, 0.25), 0.12)
	el.dayan(ok, "r", c + Vector3(-0.30, masa_ust + 0.012, -0.74), Vector3(1.0, 0, 0.1), 0.5, egik)
	_bak(e[1], c + Vector3(2.55, 0, 0.75), c + Vector3(3.5, 0, 0.35))
	_poz(e[1], "sohbet_dinle")
	_bak(e[2], c + Vector3(3.45, 0, 0.45), c + Vector3(2.5, 0, 0.8))
	_poz(e[2], "sohbet_el")
	# 0 ile 2 tartışıyor (biri iki elini açmış)
	_bak(h[0], c + Vector3(-2.75, 0, 1.05), c + Vector3(-3.55, 0, 1.45))
	_poz(h[0], "sohbet_iki_el")
	_bak(h[2], c + Vector3(-3.55, 0, 1.50), c + Vector3(-2.7, 0, 1.0))
	_poz(h[2], "sohbet_el")
	# 1: çocuğunun elini tutan anne (çocuk koridor yanında)
	_bak(h[1], c + Vector3(3.55, 0, 1.85), c + Vector3(-0.4, 0, -1.4))
	var cc := Person.new({"coat": Color("a8763e"), "pants": Color("4a4034"), "child": true, "hair": Color("4a3020"), "skin": Color("ecc4a0"), "n": 141})
	cc.set_meta("gderi_tip", "biz_cocuk")
	cc.set_meta("no_talk", true)
	cc.set_meta("no_chat", true)
	ata.add_child(cc)
	_bak(cc, h[1].position + h[1].transform.basis.x.normalized() * 0.46 + h[1].transform.basis.z.normalized() * 0.08, c + Vector3(-0.2, 0, -1.4))
	el.el_ele(h[1], "r", cc, "l")
	# 3: gemici kuleye bakıyor; 4: hamal sandığıyla durmuş; 5: sepetli kadın
	_bak(h[3], c + Vector3(4.55, 0, 0.95), c + Vector3(0.5, 0, -6.0))
	_poz(h[3], "goge_bak")
	_bak(h[4], c + Vector3(-4.55, 0, 0.15), c + Vector3(-0.6, 0, -1.0))
	(h[4] as Person).carry("crate")
	_bak(h[5], c + Vector3(4.95, 0, 2.25), c + Vector3(0.0, 0, -1.2))
	(h[5] as Person).carry("basket")
	# 6: tüccar elleri arkada; 7: değneğine dayanan yaşlı; 8: kollarını kavuşturmuş tek kişi; 9: yanındakinin kulağına söyleyen kadın
	_bak(h[6], c + Vector3(-3.55, 0, 3.55), c + Vector3(-0.4, 0, -1.4))
	_poz(h[6], "hands_behind")
	_bak(h[7], c + Vector3(3.05, 0, 3.85), c + Vector3(-0.3, 0, -1.4))
	(h[7] as Person).equip("staff")
	_bak(h[8], c + Vector3(-2.45, 0, 4.35), c + Vector3(-0.2, 0, -1.4))
	_poz(h[8], "arms_folded")
	_bak(h[9], c + Vector3(-3.15, 0, 4.75), c + Vector3(-2.0, 0, 3.6))
	_poz(h[9], "sohbet_dinle")
