extends RefCounted
## KIZAK YOLU (y3): Tophane kıyısından tepeyi aşıp Kasımpaşa'ya inen yağlı kütük yolu. F1'in yolu (döşeme, ray, yağ) yerinde kalır; üstüne kabuklu
## enine tomruklar, iki yanına yarma, kesik kütük, budanmış dal, tırmanan kadırga, öküz takımı ve çıkrık gelir. İki yanda koru, yolda açıklık.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kz := preload("res://scripts/world/ist/semt/s2_kuzey.gd")
const SEMT := "Kasımpaşa"
const PARCA := ["kadirga_0", "kadirga_1", "fusta_0", "rumeli_kalas", "rumeli_tambur", "rumeli_tambur_ayak", "galata_yuk_a", "kutuk_a", "cinar_a", "dut_a", "ihlamur_a", "defne_cali_a", "cali_a", "ot_kuru_a", "ot_a_a", "esya_kiris_a", "esya_cali_a"]
const YOL := [Vector2(78, -684), Vector2(71, -708), Vector2(43, -732), Vector2(16, -756), Vector2(-12, -780), Vector2(-39, -804), Vector2(-67, -828), Vector2(-94, -852), Vector2(-110, -878), Vector2(-126, -904), Vector2(-143, -931),
	Vector2(-159, -957), Vector2(-166, -976), Vector2(-173, -996), Vector2(-181, -1015), Vector2(-188, -1035), Vector2(-216, -1028), Vector2(-244, -1021), Vector2(-272, -1014), Vector2(-300, -1007), Vector2(-316, -978), Vector2(-331, -949),
	Vector2(-347, -920), Vector2(-363, -891), Vector2(-378, -862), Vector2(-392, -836)]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var yol := PackedVector2Array(YOL)
	var daire: Array = []
	for p: Vector2 in YOL:
		daire.append([p.x, p.y, 34.0])
	Kz.karsi_temizle(ebeveyn, daire)
	var d := Kz.diz(SEMT, 23)
	var var_ := Diz.Kur.tarih_uygun("kizak")
	if var_:
		_yol(ebeveyn, d, yol)
		var r := Ray.new()
		r.name = "RayKapat"
		ebeveyn.add_child(r)
	# koru: yolun iki yanında 9–38 m; açıklıkta kesik kütükler
	var agac := ["dut", "dut", "cinar", "ihlamur", "dut"]
	var L := Diz.new("", 1)._uz(YOL)
	var n := 0
	for i in 900:
		if n >= 210:
			break
		var u: float = d.r.randf_range(30.0, L - 90.0)
		var a: Vector2 = d._nokta(YOL, u)
		var yan := (1.0 if d.r.randf() < 0.5 else -1.0) * (9.0 + 30.0 * pow(d.r.randf(), 1.3))
		var b: Vector2 = d._nokta(YOL, u + 1.0)
		var t := (b - a).normalized()
		var p := a + Vector2(t.y, -t.x) * yan
		if Kz.su(p.x, p.y) or Kz.h(p.x, p.y) < 2.6 or Kz.gur(p.x, p.y, 60.0) < -0.35 or (p.x > -260.0 and p.x < -20.0 and p.y > -820.0):
			continue
		var uz := INF
		for k in YOL.size() - 1:
			uz = minf(uz, Geometry2D.get_closest_point_to_segment(p, YOL[k], YOL[k + 1]).distance_to(p))
		if uz < 8.5:
			continue
		n += 1
		if uz < 15.0 and var_:
			d.bitki("kutuk", p.x, p.y, {"olcek": d.r.randf_range(0.8, 1.3)})
			continue
		var ad: String = agac[d.r.randi() % agac.size()]
		d.bitki(ad, p.x, p.y, {"olcek": 0.62 if ad == "cinar" else (0.8 if ad == "ihlamur" else 1.2)})
		if d.r.randf() < 0.4:
			d.serp(["defne_cali", "cali", "ot_kuru", "ot_a"], p.x, p.y, 5.0, 4, 1.4)
	d.bitir(ebeveyn)


static func _yol(e: Node3D, d: RefCounted, yol: PackedVector2Array) -> void:
	Kz.boya(e, "KizakZemin", Rect2(-402, -1050, 495, 385), func(x: float, z: float) -> Array:
		var g := Kz.gur(x, z, 9.0)
		var a := Kz.serit(x, z, yol, 4.6 + 1.6 * g, 5.5)
		if a <= 0.0:
			return [Color.BLACK, 0.0]
		var yag := Kz.serit(x, z, yol, 0.8, 1.4)                # don yağı ve çiğnenmiş çamur: ortada koyu şerit
		return [Color("6b563b").lerp(Color("8a7350"), 0.5 + 0.5 * Kz.gur(x, z, 3.0)).lerp(Color("30261b"), yag * (0.62 + 0.2 * g)), a * 0.95], {"bol": 4, "ciplak": 0.9})
	var tom: Array = []
	var L: float = d._uz(YOL)
	# tomrukların altında iki sıra yontma kiriş (F1'in turuncu güvertesi ve rayı yerine; katıları yerinde)
	var ray: Array = []
	var u := 2.6
	while u < L - 6.0:
		var a: Vector2 = d._nokta(YOL, u - 2.6)
		var b: Vector2 = d._nokta(YOL, u + 2.6)
		var t := (b - a).normalized()
		for sd: float in [-1.4, 1.4]:
			var pa := a + Vector2(t.y, -t.x) * sd
			var pb := b + Vector2(t.y, -t.x) * sd
			var va := Vector3(pa.x, Kz.h(pa.x, pa.y), pa.y)
			var vb := Vector3(pb.x, Kz.h(pb.x, pb.y), pb.y)
			var ex := (vb - va).normalized()
			var ez := ex.cross(Vector3.UP).normalized()
			ray.append(Transform3D(Basis(ex, ez.cross(ex), ez), (va + vb) * 0.5 - Vector3.UP * 0.05))
		u += 5.2
	Kz.yay(e, "KizakKiris", [Kz.kiris(5.6, 0.32, 0.26)], ray, {"uz2": 420.0})
	u = 1.0
	while u < L - 6.0:
		var a: Vector2 = d._nokta(YOL, u)
		var b: Vector2 = d._nokta(YOL, u + 0.6)
		var t := (b - a).normalized()
		var bs := Basis(Vector3.UP, atan2(-t.x, -t.y) + d.r.randf_range(-0.05, 0.05))
		var eg := Kz.h(a.x + t.y * 2.2, a.y - t.x * 2.2) - Kz.h(a.x - t.y * 2.2, a.y + t.x * 2.2)
		var yan: float = d.r.randf_range(-0.25, 0.25)
		tom.append(Transform3D(bs * Basis(Vector3.BACK, atan2(eg, 4.4) * (-1.0 if bs.x.dot(Vector3(-t.y, 0, t.x)) > 0 else 1.0)) * Basis(Vector3.RIGHT, d.r.randf() * TAU), Vector3(a.x + t.y * yan, Kz.h(a.x, a.y) + 0.34, a.y - t.x * yan)))
		u += d.r.randf_range(1.15, 1.45)
	Kz.yay(e, "KizakTomruk", [Kz.tomruk(5.4, 0.17, 9), Kz.tomruk(5.4, 0.17, 5)], tom, {"uz": 45.0, "uz2": 900.0})
	# kıyıdaki yığınlar ve tepedeki malzeme
	var yig: Array = []
	for y: Array in [[56, -696, 40, 7, 5], [88, -704, 130, 6, 4], [-8, -764, 40, 6, 4], [-60, -838, 40, 6, 3], [-108, -902, 60, 5, 3], [-176, -968, 70, 7, 4], [-158, -1008, 70, 6, 4], [-250, -1008, 5, 6, 4], [-336, -918, 60, 6, 4]]:
		Kz.yigin(yig, y[0], y[1], y[2], y[3], y[4], 0.17)
	Kz.yay(e, "KizakYigin", [Kz.tomruk(5.4, 0.17, 9), Kz.tomruk(5.4, 0.17, 5)], yig, {"uz": 45.0, "uz2": 420.0})
	# yolda tırmanan gemiler: F1'in gövdesi (−166, −976) tepede; biri kıyıdan yeni çıkmış, biri iniyor
	Kz.gemi(e, [["kalyata", "osmanli", -166, -976, Diz.yon(Vector2(-159, -957), Vector2(-173, -996)), 0.0], ["kalyata", "osmanli", 27, -746, Diz.yon(Vector2(43, -732), Vector2(16, -756)), 0.0], ["fusta", "osmanli_yesil", -80, -839.5, Diz.yon(Vector2(-67, -828), Vector2(-94, -852)), 0.0],
		["kalyata", "osmanli", -323.5, -963.5, Diz.yon(Vector2(-316, -978), Vector2(-331, -949)), 0.0], ["fusta", "osmanli_yesil", 84, -676, 200.0, 2.0]])
	# öküz takımları: geminin önünde ikişerli dört çift
	var ok: Array = []
	for t: Array in [[Vector2(10, -761.3), Vector2(-39, -804), 5], [Vector2(-94, -852), Vector2(-110, -878), 4], [Vector2(-331, -949), Vector2(-347, -920), 2]]:
		var y: Vector2 = ((t[1] as Vector2) - (t[0] as Vector2)).normalized()
		for i in t[2]:
			for s: float in [-0.75, 0.75]:
				var p: Vector2 = t[0] + y * (i * 3.4) + Vector2(y.y, -y.x) * (s + 3.4)
				ok.append([p.x, p.y, Diz.yon(t[0], t[1])])
	Kz.hayvan(e, "okuz", ok, {"poz": "yuru", "adim": 0.3, "takim": ["boyunduruk"]})
	for p: Array in [[48, -742, 310], [-105, -885, 330], [-196, -1040, 80], [-352, -900, 25]]:
		d.koy("rumeli_tambur_ayak", p[0], p[1], p[2])
		d.koy("rumeli_tambur", p[0], p[1], p[2], {"dy": 1.1})
	d.koy("galata_yuk_a", 62.0, -688.0, 30.0)
	d.koy("galata_yuk_a", -172.0, -1012.0, 100.0)
	for i in 70:                                             # yarma, budanmış dal, kabuk
		var uu: float = d.r.randf_range(4.0, L - 20.0)
		var a: Vector2 = d._nokta(YOL, uu)
		var t: Vector2 = (d._nokta(YOL, uu + 1.0) - a).normalized()
		var p: Vector2 = a + Vector2(t.y, -t.x) * (1.0 if i % 2 == 0 else -1.0) * d.r.randf_range(3.6, 6.5)
		d.koy(["rumeli_kalas", "esya_kiris_a", "esya_cali_a", "esya_kiris_a"][i % 4], p.x, p.y, d.r.randf() * 360.0, {"egik": true, "dy": 0.02})


## F1'in kızağı (düz turuncu kutu güverte ve ray) kit tomruklarının içinden çıkıyordu: çizimi kapanır, katısı kalır. Tepedeki gemi
## aynı yerinde F1'in kendi ayrıntılı kalyata ağıyla durur (_yol, ilk satır).
## Ordugâh akışı parçaları yaklaştıkça kurar; her yeni parça bir kare sonra kapatılır.
class Ray extends Node:
	func _ready() -> void:
		var w := Kz.dunya(self)
		if w == null:
			return
		await get_tree().process_frame
		for y in w.find_children("*", "IstOrdugahYonetici", true, false):
			for h in y.get_children():
				_bak(h)
			y.child_entered_tree.connect(_bak)

	func _bak(h: Node) -> void:
		if not String(h.name).begins_with("kizak_"):
			return
		await get_tree().process_frame
		if is_instance_valid(h):
			for m in h.get_children():
				if m is VisualInstance3D and (String(m.name).begins_with("ray") or String(m.name).begins_with("guverte") or String(m.name).begins_with("yag")):
					(m as VisualInstance3D).layers = 0
