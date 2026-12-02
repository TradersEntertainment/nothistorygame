extends SceneTree
## G26: G-model ilk yükleme maliyetinin dökümü (Props.model / kopuk temizliği / nokta bulutu). Kullanım:
##   godot --headless --path . -s tests/_mekan26/yuk_olc.gd -- adlar=a,b
func _initialize() -> void:
	var adlar: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("adlar="):
			adlar = Array(a.substr(6).split(",", false))
	var top := [0.0, 0.0, 0.0]
	for ad: String in adlar:
		var p := GModel.yol(ad)
		var t0 := Time.get_ticks_usec()
		var tmp := Node3D.new()
		var inst := Props.model(tmp, p.trim_prefix("res://assets/models/").trim_suffix(".glb"), Vector3.ZERO)
		var t1 := Time.get_ticks_usec()
		var nk := 0
		for c in inst.find_children("*", "MeshInstance3D", true, false):
			GModel._kopuk_temizle(ad, (c as MeshInstance3D).mesh)
			nk += 1
		var t2 := Time.get_ticks_usec()
		var nn := 0
		for c in inst.find_children("*", "MeshInstance3D", true, false):
			var m := (c as MeshInstance3D).mesh
			for si in m.get_surface_count():
				nn += (m.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var t3 := Time.get_ticks_usec()
		tmp.free()
		print("YUKOLC ad=%s model_ms=%.1f kopuk_ms=%.1f nokta_ms=%.1f kosegen=%d" % [ad, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0, nn])
		top[0] += (t1 - t0) / 1000.0
		top[1] += (t2 - t1) / 1000.0
		top[2] += (t3 - t2) / 1000.0
	print("YUKOLC toplam model_ms=%.0f kopuk_ms=%.0f nokta_ms=%.0f" % top)
	quit()
