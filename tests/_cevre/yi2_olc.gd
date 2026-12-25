extends Node
## Geçici ölçüm (yeni İstanbul 2): ordugâh ve şehir öğelerinin yerleri (kare noktaları için)

func _ready() -> void:
	var S := IstSehir
	S.v2 = true
	var s: IstSehir = S.new()
	var cand: Array = []
	var aw := IstGeo.w2(0, 0)
	cand.append({"id": "ayasofya", "w": aw, "w0": aw, "r": 40.0 * 1.5 * 0.8, "sabit": true, "prio": 3, "tur": "anit"})
	var mr := S._meydan_rect()
	cand.append({"id": "oyun_meydan", "w": mr.get_center(), "w0": mr.get_center(), "r": mr.size.length() * 0.42, "sabit": true, "prio": 3, "tur": ""})
	for e: Dictionary in S.catalog_all():
		var id := String(e["id"])
		var mod := String(e["mod"])
		if mod in S.MOD_SKIP2 or id in S.HAT_IDS or mod.begins_with("ordugah") or mod.begins_with("gemiler") or mod.begins_with("hayat"):
			continue
		var pl := s._place2_of(e)
		if pl.is_empty():
			continue
		pl["id"] = id
		pl["e"] = e
		pl["tur"] = String((e["data"] as Dictionary).get("tur", ""))
		pl["w"] = Vector2((pl["pos"] as Vector3).x, (pl["pos"] as Vector3).z)
		if S.MANASTIR.has(id):
			pl["r"] = (S.MANASTIR[id] as Vector2).length() + 1.0
		pl["prio"] = 3 if id in S.SABIT_UNLU else (2 if (id in S.UNLU or (e["data"] as Dictionary).get("gorev", false) or pl["tur"] == "kapi") else 1)
		cand.append(pl)
	s._hat_dizi(cand)
	s._coz_cakisma(cand)
	for pl: Dictionary in cand:
		var w: Vector2 = pl["w"]
		print("SEH %s %.1f,%.1f yaw=%.3f k=%.3f h=%.2f man=%s" % [pl["id"], w.x, w.y, float(pl.get("yaw", 0.0)), float(pl.get("k", 0.0)), IstGeo.h(w.x, w.y), S.MANASTIR.get(pl["id"], "")])
	print("MEYDAN ", mr, " AYA ", aw)
	IstOrdugah.tarih = 424
	for it: Dictionary in IstOrdugah.plan():
		var p: Vector2 = it["pos"]
		if String(it["id"]).begins_with("kizak"):
			continue
		print("ORD %s %.1f,%.1f yaw=%.3f h=%.2f r=%.1f %s" % [it["id"], p.x, p.y, float(it["yaw"]), IstGeo.h(p.x, p.y), float(it.get("r", 0.0)), String(it.get("ad", ""))])
	for t in ["karaka", "kog", "kadirga", "sandal", "balikci"]:
		print("GEMI %s ucgen=%d %s" % [t, IstGemilerMesh.ucgen(t, "venedik", 0), IstGemilerMesh.mesh(t, "venedik", 0).get_aabb()])
	s.free()
	get_tree().quit()
