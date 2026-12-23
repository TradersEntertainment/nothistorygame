extends Node3D
## v2'deki tekil eserlerin gerçek yeri, dönüşü, ölçeği ve kutusu (başsız): … res://docs/_kanit_semt/s3/arac/eser_dok.tscn -- out=DOSYA.json
func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.global_position = Vector3(-1200, 60, 150)
	IstSehir.on_pisirme = false
	var d := IstDunya.build(self, false, cam.global_position)
	d.izle = cam
	await get_tree().process_frame
	var s := IstSehir.active
	var o := {}
	for it: Dictionary in s.items:
		var h := it["holder"] as Node3D
		var x := h.global_transform
		var r := IstGeo.real(x.origin.x, x.origin.z)
		var q := {"e": snappedf(r.x, 0.1), "n": snappedf(r.y, 0.1), "y": snappedf(x.origin.y, 0.01), "donus": snappedf(rad_to_deg(x.basis.get_euler().y), 0.1), "olcek": snappedf(x.basis.get_scale().x, 0.001),
			"r": it.get("r", 0.0), "mod": String(it.get("mod", "")), "k": (it.get("data", {}) as Dictionary).get("k", 0.0)}
		if r.x < 0.0 and not String(it["id"]).begins_with("mese_") and not it.has("hat"):
			s._build(it, 1)
			var kutu := AABB()
			var bos := true
			var tepe := it["have"][1] as Node3D
			if tepe != null:
				for g: Node in tepe.find_children("*", "VisualInstance3D", true, false):
					var a := (x.affine_inverse() * (g as Node3D).global_transform) * (g as VisualInstance3D).get_aabb()
					kutu = a if bos else kutu.merge(a)
					bos = false
			q["kutu"] = [snappedf(kutu.position.x, 0.1), snappedf(kutu.position.y, 0.1), snappedf(kutu.position.z, 0.1), snappedf(kutu.end.x, 0.1), snappedf(kutu.end.y, 0.1), snappedf(kutu.end.z, 0.1)]
		o[String(it["id"])] = q
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			FileAccess.open(a.trim_prefix("out="), FileAccess.WRITE).store_string(JSON.stringify(o, "", false))
	print("ESERDOK BITTI %d" % o.size())
	get_tree().quit()
