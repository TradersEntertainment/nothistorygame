extends Node3D
## Çalışma sondası (teslim edilmez): kendi semtlerimdeki mahalle öğeleri ve çarpışma kutuları
const O := preload("res://scripts/world/ist/semt/ozel_ayasofya.gd")
func _ready() -> void:
	IstSehir.on_pisirme = false
	var dunya := IstDunya.build(self, false, Vector3(0, 40, 0))
	for t in 5:
		await get_tree().process_frame
	var m := IstMahalleDoku.aktif
	var adlar := ["Ayasofya çevresi", "Ayasofya meydanı", "Augustaion", "Milion ve Khalke", "Akropolis bahçeleri", "Mangana", "Arkadianai", "Hodegon ve Ahırkapı", "Chalkoprateia"]
	var tl := {}
	for ck: Vector2i in m._cells:
		for o: Dictionary in m._cells[ck]["oge"]:
			var c: Vector2 = o["c"]
			var ad := String(IstGeo.mahalle(c.x, c.y).get("ad", ""))
			if ad in adlar:
				print("OGE ", ad, " | ", o["tur"], " c=", c.snapped(Vector2(0.1, 0.1)), " yaw=", snappedf(float(o.get("yaw", 0.0)), 0.01), " alan=", o.get("alan", ""), " yama=", o.get("yama", ""))
				tl[o["tur"]] = o
	for t: String in tl:
		var h := Node3D.new()
		add_child(h)
		m._oge_kur(h, tl[t], 0)
		for cs: CollisionShape3D in h.find_children("*", "CollisionShape3D", true, false):
			var x := IstMahalleDoku._yerel(cs, h)
			print("CARP ", t, " o=", x.origin.snapped(Vector3.ONE * 0.01), " yaw=", snappedf(rad_to_deg(x.basis.get_euler().y), 1.0), " ", cs.shape.get_class(), " ", (cs.shape as BoxShape3D).size.snapped(Vector3.ONE * 0.01) if cs.shape is BoxShape3D else "")
	get_tree().quit()
