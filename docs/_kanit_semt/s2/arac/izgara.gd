extends Node
## Şehrin yerleşim ızgarası (salt okur): doluluk, kot, sokaklar, evler, eserler → JSON + ham dosyalar. Arsa dizimi (arac/arsa.py) bunu okur.
##   -- out=KLASÖR


func _ready() -> void:
	_kos.call_deferred()


func _kos() -> void:
	var out := ""
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
	var kok := Node3D.new()
	get_tree().root.add_child(kok)
	IstSehir.on_pisirme = false
	IstDunya.build(kok, false, Vector3(-900, 40, -900))
	await get_tree().process_frame
	var sk: Object = IstSehir.sokak
	var n: int = sk.nx * sk.nz
	var h := PackedFloat32Array()
	h.resize(n)
	var su := PackedByteArray()
	su.resize(n)
	for j in sk.nz:
		for i in sk.nx:
			var c: Vector2 = sk.cell_c(i, j)
			h[j * sk.nx + i] = IstGeo.h(c.x, c.y)
			su[j * sk.nx + i] = 1 if IstGeo.su(c.x, c.y) else 0
	var J := {"x0": sk.x0, "z0": sk.z0, "nx": sk.nx, "nz": sk.nz, "G": sk.G, "sokak": [], "ev": [], "eser": [], "meydan": [], "avlu": []}
	for s: Dictionary in sk.streets:
		var L: Array = []
		for p: Vector2 in s["pts"]:
			L.append([snappedf(p.x, 0.01), snappedf(p.y, 0.01)])
		J.sokak.append({"w": s["w"], "tur": s["tur"], "ad": s["ad"], "pts": L})
	for e: Dictionary in sk.houses:
		var d: Vector3 = IstEvler.dims(e["v"])
		J.ev.append([snappedf(e["c"].x, 0.01), snappedf(e["c"].y, 0.01), snappedf(e["yaw"], 0.001), e["v"], snappedf(d.x, 0.01), snappedf(d.z, 0.01), e.get("tip", "")])
	for it: Dictionary in IstSehir.active.items:
		var p: Vector3 = it["pos"]
		J.eser.append([it["id"], snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001), snappedf(it["yaw"], 0.0001), it["r"]])
	for m: Dictionary in sk.meydan:
		J.meydan.append([m["c"].x, m["c"].y, m["yaw"]])
	for m: Dictionary in sk.avlu:
		J.avlu.append([m["c"].x, m["c"].y, m["u"].x, m["u"].y, m["v"].x, m["v"].y, m["hx"], m["hz"]])
	var f := FileAccess.open(out + "/izgara.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(J))
	f.close()
	for q: Array in [["occ.bin", sk.occ], ["h.bin", h.to_byte_array()], ["su.bin", su], ["rid.bin", sk.rid.to_byte_array()]]:
		f = FileAccess.open(out + "/" + q[0], FileAccess.WRITE)
		f.store_buffer(q[1])
		f.close()
	print("IZGARA BITTI %dx%d sokak=%d ev=%d eser=%d" % [sk.nx, sk.nz, J.sokak.size(), J.ev.size(), J.eser.size()])
	get_tree().quit(0)
