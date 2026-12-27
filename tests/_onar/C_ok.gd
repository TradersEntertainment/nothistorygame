extends Node3D
## C ekibi: 37o kalkana saplanan ok: kalıbın kopyası eski kuruluşla aynı mı; üç okun süresi

func _doku(n: Node) -> Array:
	var out: Array = []
	for c in n.find_children("*", "Node3D", true, false):
		if c.is_queued_for_deletion():
			continue
		var a: Array = [str(n.get_path_to(c)), (c as Node3D).transform, (c as Node3D).visible]
		if c is MeshInstance3D:
			var m := c as MeshInstance3D
			a.append_array([m.mesh.get_rid() if m.mesh else null, m.cast_shadow, m.material_override, m.material_overlay, m.get_surface_override_material_count()])
			for i in m.get_surface_override_material_count():
				a.append(m.get_surface_override_material(i))
		out.append(a)
	return out


func _ready() -> void:
	var b = load("res://scripts/chapter37o.gd").new()      # ağaca girmez: yalnız iki işlevi
	var kalkan := Node3D.new()
	add_child(kalkan)
	var g := Node3D.new()
	g.name = "GModel"
	kalkan.add_child(g)
	b.set("_shield", kalkan)
	b.call("_ok_kalip_kur")
	var t0 := Time.get_ticks_usec()
	b.call("_stick_arrows")
	print("OK yeni 3 ok %.2f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	t0 = Time.get_ticks_usec()
	var eski: Array = []
	for k in 3:
		var ok := Node3D.new()
		kalkan.add_child(ok)
		Props.cyl(ok, 0.008, 0.68, Vector3.ZERO, Color("6a4a2c"))
		EsyaModel.alet(ok, "esya_ok", 0.0)
		for m in ok.find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eski.append(ok)
	print("OK eski 3 ok %.2f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	await get_tree().process_frame
	var e := _doku(eski[0])
	for k in range(1, 4):
		var y := kalkan.get_child(k)
		print("OK kopya %d ayni=%s gorunur=%s meta=%s" % [k, str(_doku(y) == e), str((y as Node3D).visible), str(y.get_meta("esya_ad", "-"))])
	print("OK ornek ", e)
	b.free()
	get_tree().quit()
