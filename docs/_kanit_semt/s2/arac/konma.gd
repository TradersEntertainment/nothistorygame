extends Node
## Eserlerin konma noktalarını (dünya ve eserin yereli) yazar: yeni gövde konma kapağının altında ya da üstünde kalmasın.
##   godot --headless --path . res://docs/_kanit_semt/s2/arac/konma.tscn -- out=/yol/konma.json
func _ready() -> void:
	_kos.call_deferred()


func _kos() -> void:
	var kok := Node3D.new()
	get_tree().root.add_child(kok)
	var dunya := IstDunya.build(kok)
	dunya.process_mode = Node.PROCESS_MODE_DISABLED
	var s := IstSehir.active
	var o := {}
	for it: Dictionary in s.items:
		if it.has("perch"):
			var h: Node3D = it["holder"]
			var p: Vector3 = it["perch"]
			var y := h.global_transform.affine_inverse() * (s.global_transform * p)
			o[String(it["id"])] = {"dunya": [p.x, p.y, p.z], "yerel": [y.x, y.y, y.z], "gm": it.has("gm_hedef")}
	var out := "user://konma.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	FileAccess.open(out, FileAccess.WRITE).store_string(JSON.stringify(o, " "))
	print("KONMA yazildi ", o.size())
	get_tree().quit()
