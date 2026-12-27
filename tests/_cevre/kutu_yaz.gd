extends Node3D
func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--m="):
			for m in s.trim_prefix("--m=").split(","):
				var b := GModel.kutu(m)
				print("KUTU %s boy=%s yer=%s" % [m, b.size.snapped(Vector3.ONE * 0.01), b.position.snapped(Vector3.ONE * 0.01)])
	get_tree().quit()
