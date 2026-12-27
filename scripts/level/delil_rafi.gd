extends RefCounted
## Bölüm 13, Büro deposu: el konulan makinenin alçak ağır yük rafı, tezgâhla duvar arasındaki iki kanatlı geçiş kapısı ve
## makinenin üç delil etiketi (depoda da, garaja dönünce de aynı yerlerinde). Yer: Bureau.delil_yeri. class_name YOK: preload ile.

const DOSEME := 0.26                                   # raf tablası (makinenin tabanı)
const MAKINE := Vector3(5.55, DOSEME, -12.0)
const OLCEK := 0.7
const KAPI_X := 3.4
const KAPI_KUZEY := -10.62
const KAPI_GUNEY := -12.17
const CELIK := Color("41586f")
const KIRIS := Color("c8702c")
const ETIKETLER := [["panel", Vector3(0.02, 0.62, 0.215), 3.0], ["", Vector3(-1.38, 1.02, -0.05), -5.0], ["", Vector3(1.38, 1.42, -0.05), 4.0]]


## Alçak raf: dört dikme, iki yanda çapraz bağ, önde ve arkada kiriş, tahta tabla
static func raf(b: Node3D) -> void:
	var n := Node3D.new()
	n.name = "DelilRafi"
	b.add_child(n)
	var x0 := 4.72
	var x1 := 6.34
	var z0 := -10.60
	var z1 := -13.12
	for z: float in [z0, z1]:
		for x: float in [x0, x1]:
			Props.box(n, Vector3(0.07, 2.0, 0.07), Vector3(x, 1.0, z), CELIK)
			Props.box(n, Vector3(0.14, 0.012, 0.14), Vector3(x, 0.006, z), Color("2a3440"))
		var boy := x1 - x0
		for k in 2:
			var y0 := 0.42 + k * 0.78
			var u := Vector2(boy, 0.72 * (1.0 if k == 0 else -1.0))
			Props.box(n, Vector3(u.length(), 0.035, 0.02), Vector3((x0 + x1) * 0.5, y0 + 0.36, z), CELIK, Vector3(0, 0, rad_to_deg(u.angle())))
	for x: float in [x0, x1]:
		Props.box(n, Vector3(0.05, 0.13, z0 - z1), Vector3(x, DOSEME - 0.085, (z0 + z1) * 0.5), KIRIS)
	for k in 9:      # tabla tahtaları
		var z := lerpf(z1 + 0.14, z0 - 0.14, k / 8.0)
		Props.box(n, Vector3(x1 - x0 + 0.04, 0.03, 0.265), Vector3((x0 + x1) * 0.5, DOSEME - 0.016, z), Color("8a6a44").darkened(0.06 * (k % 3)))
	var lv := Vector3(x0 - 0.032, DOSEME - 0.085, -11.86)
	Props.box(n, Vector3(0.012, 0.15, 1.1), lv, Color("efe9d8"))
	Props.label(n, "DELİL RAFI", lv + Vector3(-0.009, 0, 0), 40, Color("a8182a"), Vector3(0, -90, 0), 0.9)
	Props.strip_outlines(n)
	var kt := Props.solid(b, Vector3(1.5, 1.6, 2.5), Vector3(5.62, 0.8, -11.86), Color.WHITE)
	kt.get_child(0).visible = false


## İki kanat, bel hizasında; ikisi de içeri açılır. acik: baştan açık (Nihat açık bıraktı)
static func kapi(b: Node3D, acik: bool) -> Array[Node3D]:
	var l: Array[Node3D] = []
	var en := (KAPI_KUZEY - KAPI_GUNEY) * 0.5 - 0.01
	for k in 2:
		var s := -1.0 if k == 0 else 1.0
		var m := Node3D.new()
		m.position = Vector3(KAPI_X, 0, KAPI_KUZEY if k == 0 else KAPI_GUNEY)
		b.add_child(m)
		var g := Props.solid(m, Vector3(0.05, 0.9, en), Vector3(0, 0.58, s * en * 0.5), Color("7a4f30"))
		Props.set_pattern(g, Color("7a4f30"), "wood")
		Props.box(m, Vector3(0.075, 0.05, en), Vector3(0, 1.05, s * en * 0.5), Color("5a3820"))
		Props.box(m, Vector3(0.062, 0.5, en - 0.22), Vector3(0, 0.58, s * en * 0.5), Color("6b4429"))
		for y: float in [0.3, 0.86]:
			Props.cyl(m, 0.018, 0.09, Vector3(0, y, s * 0.012), Color("c49a45"), Vector3.ZERO, 8)
		if k == 1:
			Props.box(m, Vector3(0.012, 0.15, 0.5), Vector3(-0.037, 0.62, s * en * 0.5), Color("efe9d8"))
			Props.label(m, "GÖREVLİ OLMAYAN\nGİREMEZ", Vector3(-0.045, 0.62, s * en * 0.5), 24, Color("a8182a"), Vector3(0, -90, 0), 0.44)
		Props.strip_outlines(m)
		if acik:
			m.rotation.y = s * deg_to_rad(86.0)
		l.append(m)
	return l


## Kilit atar, kanatlar içeri savrulup durur
static func kapi_ac(l: Array[Node3D], sure := 0.9) -> void:
	for k in l.size():
		var m := l[k]
		var tw := m.create_tween()
		tw.tween_property(m, "rotation:y", (-1.0 if k == 0 else 1.0) * deg_to_rad(90.0), sure).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Audio.sfx_at("door_metal", l[0], -8.0)
	Audio.sfx_at("wood_creak", l[1], -8.0)


## Üç etiket: panelin yüzünde ve iki sütunda. kok: makinenin tabanı, panel: kontrol paneli düğümü
static func etiketle(kok: Node3D, panel: Node3D) -> void:
	for e: Array in ETIKETLER:
		var ust := panel if e[0] == "panel" else kok
		var p: Vector3 = e[1]
		Props.box(ust, Vector3(0.30, 0.19, 0.004), p, Color("f4f1ea"), Vector3(0, 0, e[2]))
		Props.label(ust, "1453-T", p + Vector3(0, 0, 0.004), 44, Color("a8182a"), Vector3(0, 0, e[2]), 0.24)


## Garajdaki makine depodan geri geldi: etiketleri üstünde (13'ün ve 16'nın dönüşü)
static func garaja(g: Garage) -> void:
	var n := Node3D.new()
	n.name = "DelilEtiketi"
	n.position = Garage.PLATFORM_POS
	g.add_child(n)
	etiketle(n, g.panel_node)
