extends Node3D
## 1. adım: v2 verisini döker (başsız). godot --headless --path . res://docs/_kanit_semt/s3/arac/siluet/dok.tscn -- out=KLASÖR
##   veri.json   : evler, büyük eserler, ağaç/bostan yamaları, sokaklar, sur kesimlerinin yerel → v2 dönüşümü, eski dünya noktaları
##   h.f32       : IstGeo.h ızgarası (dünya metresi), eski_h.f32: World1453.surface_h ızgarası
const AD := 8.0                                  # ızgara adımı (v2 metresi)
const R := Rect2(-2000.0, -1500.0, 2400.0, 2200.0)
const ER := Rect2(-1300.0, -1800.0, 2200.0, 2400.0)


func _ready() -> void:
	var out := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	IstSehir.on_pisirme = false
	IstDunya.sehir_bagla = false
	var t0 := Time.get_ticks_msec()
	IstSehir.v2 = true
	IstSehir.enabled = true
	var s := IstSehir.new()
	add_child(s)
	IstSehir.active = s
	s._place_v2()
	s._hatlar_v2()
	s._sehir_dokusu_v2()
	print("DOK sehir_ms=%d ev=%d yer=%d" % [Time.get_ticks_msec() - t0, IstSehir.sokak.houses.size(), s.items.size()])
	var v := {"adim": AD, "r": [R.position.x, R.position.y, R.size.x, R.size.y], "er": [ER.position.x, ER.position.y, ER.size.x, ER.size.y]}
	var ev := []
	for h: Dictionary in IstSehir.sokak.houses:
		var c: Vector2 = h["c"]
		var o: Vector2 = h["on"]
		var d := IstEvler.dims(int(h["v"]))
		ev.append([snappedf(c.x, 0.01), snappedf(c.y, 0.01), snappedf(float(h["yaw"]), 0.0001), snappedf(d.x, 0.01), snappedf(d.y, 0.01), snappedf(d.z, 0.01),
			int(h["sira"]), String(h["tip"]), snappedf(IstGeo.h(o.x, o.y), 0.01), int(h["v"])])
	v["ev"] = ev
	var es := []
	for it: Dictionary in s.items:
		var p: Vector3 = it["pos"]
		es.append([String(it["id"]), snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01), float(it["yaw"]), float(it.get("k", 1.0)), float(it["r"]),
			String((it["data"] as Dictionary).get("tur", "")), str((it["data"] as Dictionary).get("gercek_olcu", ""))])
	v["eser"] = es
	var dk := []
	for q: Dictionary in IstSehir.sokak.doku:
		dk.append([String(q["tur"]), (q["c"] as Vector2).x, (q["c"] as Vector2).y, (q["alan"] as Vector2).x, (q["alan"] as Vector2).y, float(q["yaw"])])
	v["doku"] = dk
	var st := []
	for q: Dictionary in IstSehir.sokak.streets:
		var pl := []
		for p: Vector2 in q["pts"]:
			pl.append([snappedf(p.x, 0.1), snappedf(p.y, 0.1)])
		st.append([String(q["tur"]), float(q["w"]), pl])
	v["sokak"] = st
	var hat := {}
	for ad in ["kara_suru", "blakherna_suru", "marmara_suru", "halic_suru", "galata_suru", "bozdogan", "mese", "lykos"]:
		var pl := []
		for p: Vector2 in IstGeo.yol(ad):
			pl.append([p.x, p.y])
		hat[ad] = pl
	v["hat"] = hat
	var ks := {}
	for id in ["mesoteikhion", "romanos", "pempton", "kharisios", "rhegion", "pege"]:
		var su := SurSet.yeni(id)
		var x: Transform3D = su.a.xf * Transform3D(Basis.IDENTITY, -su.ofs)        # çerçeve → v2
		ks[id] = {"b": [x.basis.x.x, x.basis.x.y, x.basis.x.z, x.basis.y.x, x.basis.y.y, x.basis.y.z, x.basis.z.x, x.basis.z.y, x.basis.z.z],
			"o": [x.origin.x, x.origin.y, x.origin.z], "ofs": [su.ofs.x, su.ofs.y, su.ofs.z], "d": str(su.d), "L": float(su.a.L),
			"dis_yol_y": 0.0 if is_nan(su.dis_yol_y()) else su.dis_yol_y()}
	v["kesim"] = ks
	var nx := int(R.size.x / AD) + 1
	var nz := int(R.size.y / AD) + 1
	var ha := PackedFloat32Array()
	var ma := PackedByteArray()
	for j in nz:
		for i in nx:
			var x := R.position.x + i * AD
			var z := R.position.y + j * AD
			ha.append(IstGeo.h(x, z))
			var t := String(IstGeo.mahalle(x, z).get("tur", ""))
			var b := (128 if IstGeo.su(x, z) else 0) | (64 if IstGeo.sehir_ici(x, z) else 0) | (32 if IstGeo.galata_ici(x, z) else 0)
			ma.append(b | (["", "carsi", "konut", "liman", "bostan", "seyrek", "harabe", "sur_dibi", "saray", "manastir"].find(t) + 1))
	FileAccess.open(out.path_join("h.f32"), FileAccess.WRITE).store_buffer(ha.to_byte_array())
	FileAccess.open(out.path_join("mah.u8"), FileAccess.WRITE).store_buffer(ma)
	v["nx"] = nx
	v["nz"] = nz
	# eski dünya
	var enx := int(ER.size.x / AD) + 1
	var enz := int(ER.size.y / AD) + 1
	var eh := PackedFloat32Array()
	for j in enz:
		for i in enx:
			eh.append(World1453.surface_h(ER.position.x + i * AD, ER.position.y + j * AD))
	FileAccess.open(out.path_join("eski_h.f32"), FileAccess.WRITE).store_buffer(eh.to_byte_array())
	v["enx"] = enx
	v["enz"] = enz
	v["capa"] = CityGeo.ANCHORS.map(func(a: Array) -> Array: return [a[0], a[1].x, a[1].y, a[2].x, a[2].y])
	var bol := {}
	for id: String in World1453.REGIONS:
		var x: Transform3D = World1453.region(id)
		bol[id] = [x.origin.x, x.origin.y, x.origin.z, x.basis.get_euler().y]
	v["bolge"] = bol
	var lm := {}
	for id: String in World1453.LANDMARKS:
		var p: Vector3 = World1453.LANDMARKS[id]
		lm[id] = [p.x, World1453.surface_h(p.x, p.z), p.z]
	v["isaret"] = lm
	FileAccess.open(out.path_join("veri.json"), FileAccess.WRITE).store_string(JSON.stringify(v))
	print("DOK BITTI ms=%d" % (Time.get_ticks_msec() - t0))
	get_tree().quit(0)
