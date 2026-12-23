extends Node3D
## (yalnız çalışma kopyası) bölgenin sokak verisini json'a döker
func _ready() -> void:
	_kos.call_deferred()
func _v(p: Vector2) -> Array: return [snappedf(p.x, 0.01), snappedf(p.y, 0.01)]
func _kos() -> void:
	var d := IstDunya.build(self)
	d.process_mode = Node.PROCESS_MODE_DISABLED
	var s := IstSehir.active
	var sk = IstSehir.sokak
	var R := Rect2(-1790, -900, 600, 860)
	var o := {"R": [R.position.x, R.position.y, R.size.x, R.size.y]}
	var occ := []; var hh := []; var mah := {}; var mi := []; var adlar := []
	var nx := int(R.size.x / 2.0); var nz := int(R.size.y / 2.0)
	for j in nz:
		for i in nx:
			var x := R.position.x + (i + 0.5) * 2.0; var z := R.position.y + (j + 0.5) * 2.0
			occ.append(sk.cell(x, z)); hh.append(snappedf(IstGeo.h(x, z), 0.01))
			var ad := String(IstGeo.mahalle(x, z)["ad"])
			if not ad in adlar: adlar.append(ad)
			mi.append(adlar.find(ad))
	o["nx"] = nx; o["nz"] = nz; o["occ"] = occ; o["h"] = hh; o["mah"] = mi; o["adlar"] = adlar
	var ev := []
	for h: Dictionary in sk.houses:
		if R.has_point(h["c"]):
			var dm := IstEvler.dims(int(h["v"]))
			ev.append({"c": _v(h["c"]), "yaw": h["yaw"], "dm": [dm.x, dm.y, dm.z], "tip": h["tip"], "on": _v(h["on"])})
	o["ev"] = ev
	for ad: String in ["doku", "oge", "avlu", "meydan"]:
		var l := []
		var i := -1
		for h: Dictionary in sk.get(ad):
			i += 1
			if not R.has_point(h["c"]): continue
			var q := {"i": i}
			for k in h: q[k] = _v(h[k]) if h[k] is Vector2 else h[k]
			l.append(q)
		o[ad] = l
	var st := []
	for h: Dictionary in sk.streets:
		var pts := []; var ic := false
		for p: Vector2 in h["pts"]:
			pts.append(_v(p)); ic = ic or R.has_point(p)
		if ic: st.append({"w": h["w"], "tur": h["tur"], "ad": h.get("ad", ""), "pts": pts})
	o["yol"] = st
	var dd := IstMahalleDoku.aktif
	var ag := []
	for ck: Vector2i in dd._duvar_cells:
		for bx: Array in dd._duvar_cells[ck]["boxes"]:
			var t: Transform3D = bx[0]
			if R.has_point(Vector2(t.origin.x, t.origin.z)) and (bx[1] as Vector3).is_equal_approx(Vector3(0.45, 2.2, 0.45)):
				ag.append([snappedf(t.origin.x, 0.01), snappedf(t.origin.z, 0.01)])
	o["agac"] = ag
	var it2 := []
	for it: Dictionary in s.items:
		var p: Vector3 = it["pos"]
		if R.has_point(Vector2(p.x, p.z)):
			it2.append({"id": it["id"], "p": [p.x, p.y, p.z], "yaw": it.get("yaw", 0.0), "r": it["r"], "mod": it.get("mod", "")})
	o["item"] = it2
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(o)); f.close()
	print("DOK ev=%d doku=%d oge=%d avlu=%d yol=%d agac=%d item=%d" % [ev.size(), o["doku"].size(), o["oge"].size(), o["avlu"].size(), st.size(), ag.size(), it2.size()])
	print("LYKOS ", IstGeo.Y_LYKOS)
	print("KARA ", IstGeo.Y_KARA)
	print("HUB ", preload("res://scripts/world/ist/sur_set_hub.gd").hub_v2())
	get_tree().quit()
