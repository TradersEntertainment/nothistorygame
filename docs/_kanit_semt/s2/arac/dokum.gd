extends Node
## Yer verisi için döküm (salt okur). grup=v2: IstSehir'in eserleri (kimlik, yer, dönüş, yarıçap); öteki gruplar: bölümün düğüm listesi
##   -- grup=v2|39o|… out=DOSYA [bekle=4] [enaz=0.6]
var a := {"grup": "v2", "out": "", "bekle": "4", "enaz": "0.6"}


func _ready() -> void:
	for s: String in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			a[kv[0]] = kv[1]
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.autotest = false
	_kos.call_deferred()


func _kos() -> void:
	var f := FileAccess.open(a.out, FileAccess.WRITE)
	if a.grup == "v2":
		var kok := Node3D.new()
		get_tree().root.add_child(kok)
		IstSehir.on_pisirme = false
		IstDunya.build(kok, false, Vector3(-900, 40, -900))
		await get_tree().process_frame
		for it: Dictionary in IstSehir.active.items:
			var p: Vector3 = it["pos"]
			var g := IstGeo.real(p.x, p.z)
			f.store_line("%s|%.0f|%.0f|%.2f|%.1f|%.1f|%s" % [it["id"], g.x, g.y, p.y, rad_to_deg(float(it["yaw"])), float(it["r"]), str(it.get("k", it.get("olcek", "")))])
	else:
		if a.grup == "4b":
			GameState.chapter_outcomes[2] = "2.3"
		var ch := (load("res://scenes/chapter%s.tscn" % ("4" if a.grup == "4b" else a.grup)) as PackedScene).instantiate() as Node3D
		get_tree().root.add_child(ch)
		get_tree().current_scene = ch
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < int(float(a.bekle) * 1000.0):
			await get_tree().process_frame
		for n in ch.find_children("*", "VisualInstance3D", true, false):
			if not n is GeometryInstance3D:
				continue
			var k: AABB = (n as VisualInstance3D).global_transform * (n as VisualInstance3D).get_aabb()
			if k.size.length() < float(a.enaz):
				continue
			var c := k.get_center()
			f.store_line("%s|%s|%.1f,%.1f,%.1f|%.1f,%.1f,%.1f|%d" % [n.get_class(), ch.get_path_to(n), c.x, c.y, c.z, k.size.x, k.size.y, k.size.z, (n as GeometryInstance3D).layers])
	f.close()
	print("DOKUM BITTI ", a.out)
	get_tree().quit(0)
