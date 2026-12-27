extends Node3D
## bassiz.sh denemesi: suya_otur.gd — bütün hazır gemi türleri suda mı, havadaki gövde kendiliğinden batıyor mu
const SO := preload("res://scripts/level/suya_otur.gd")
const DON := preload("res://scripts/level/donanma.gd")
var hata := 0


func de(ad: String, ok: bool, ek := "") -> void:
	hata += 0 if ok else 1
	print("SUYA %s %s %s" % ["tamam" if ok else "HATA", ad, ek])


func _ready() -> void:
	for tur in ["kayik", "kayik_kurek", "koka", "koka_demirli", "koka_venedik"]:
		var g := Node3D.new()
		add_child(g)
		DON._tur(g, tur)
		var o := SO.olc(g)
		de("tur " + tur, float(o["pay"]) >= 0.16, str(o))
		de("iz " + tur, g.has_node("SuIzi"))
	for tur in ["osm", "venedik_yelken"]:      # bu örneklerin kökü omurgada: bölüm 0,4 m indirip koyar
		var g := Node3D.new()
		add_child(g)
		DON._tur(g, tur)
		g.position.y = -0.4
		de("tur " + tur, float(SO.olc(g, 0.0)["alt"]) < -0.15, str(SO.olc(g, 0.0)))
	var fl := DON.gemiler(self, [Transform3D(Basis.from_scale(Vector3.ONE * 1.35), Vector3(60, -2.0, 0)), Transform3D(Basis(), Vector3(80, -2.0, 0))], "osm_suda")
	var iz: MultiMeshInstance3D = fl.get_node("SuIzleri").get_child(0)
	var kutu := iz.multimesh.mesh.get_aabb()
	de("kadırga izi", absf(kutu.position.y - DON.KADIRGA_SU) < 0.01 and kutu.size.z > 10.0 and iz.multimesh.instance_count == 2, str(kutu))
	var kd := SO.kur(self, Vector3(100, -2.0, 0), {"tur": "osm"})
	de("tek satır kadırga", absf(float(SO.denetle(kd, -2.0)[0][1]) + DON.KADIRGA_SU) < 0.1, str(SO.denetle(kd, -2.0)))
	# havada duran gövde
	var ks := [{"z": -5.0, "w": 0.1, "top": 2.6, "bottom": 1.2}, {"z": -3.0, "w": 1.2, "top": 2.2, "bottom": 0.4}, {"z": 0.0, "w": 1.6, "top": 2.0, "bottom": 0.2},
		{"z": 3.0, "w": 1.3, "top": 2.2, "bottom": 0.4}, {"z": 4.6, "w": 0.6, "top": 2.8, "bottom": 1.0}]
	var yap := func(g: Node3D) -> void: g.add_child(LowPoly.hull(ks, Color("4a3020"), Color("9a7628"), 1.5))
	var t := SO.kur(self, Vector3(20, -3.0, 5), {"yap": yap, "olcek": 1.4})
	de("havadaki kök suda", absf(t.position.y + 3.0) < 0.06, str(t.position))
	var d := SO.denetle(t, -3.0)
	de("havadaki batar", float(d[0][2]) > 0.25, str(d))
	de("çarpışma", t.has_node("TekneKati") and t.has_node("TekneSesi") and t.has_node("SuIzi"))
	var e := Node3D.new()
	e.position = Vector3(40, 0, 0)
	add_child(e)
	yap.call(e)
	SO.otur(e, {"su_y": -1.0, "salinim": 0.0})
	de("elde tekne iner", float(SO.denetle(e, -1.0)[0][2]) > 0.25, str(SO.denetle(e, -1.0)))
	# kesit: küpeşte aynı, karina suda
	var k2 := SO.kesit(ks)
	de("kesit", float(k2[2]["bottom"]) < -0.8 and float(k2[2]["top"]) == 2.0, str(k2))
	de("kesit derin olana dokunmaz", SO.kesit(DON.KOKA_KS) == DON.KOKA_KS)
	var y0 := t.position.y
	await get_tree().create_timer(1.2).timeout
	de("salınım", absf(t.position.y - y0) > 0.002, "%.3f" % (t.position.y - y0))
	print("SUYA BITTI hata=", hata)
	get_tree().quit()
