extends Node
## İki motor sürümünü aynı koşulda ölçer: bölümü açar, ısınmayı bekler, sonra SN saniye boyunca yalnız kare süresini yazar (kare çekmez, denetim koşmaz).
##   … res://tests/_cevre/motor_hiz.tscn -- bolum=32o sn=40
class Olcer extends Node:
	var isin := 25.0
	var sn := 40.0
	var t := -1.0
	var son := 0
	var top_t := 0.0
	var l: PackedFloat32Array = []
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _process(_d: float) -> void:
		var s := Time.get_ticks_usec()
		var ms := (s - son) / 1000.0
		son = s
		var bs := get_tree().current_scene
		if bs == null or not ("player" in bs) or bs.player == null or get_viewport().get_camera_3d() == null:
			return
		Engine.max_fps = 0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		if t < 0.0:
			t = 0.0
			print("MOTORHIZ basladi")
			return
		t += ms / 1000.0
		if t < isin:
			return
		l.append(ms)
		top_t += ms / 1000.0
		if top_t < sn:
			return
		l.sort()
		var n := l.size()
		print("MOTORHIZ %s kare=%d ort_fps=%.1f orta_ms=%.2f y95_ms=%.2f y99_ms=%.2f en_uzun_ms=%.1f cizim=%d ucgen=%d dugum=%d boy=%s olcek=%.2f" % [Engine.get_version_info()["string"], n, n / top_t, l[n / 2], l[int(n * 0.95)], l[int(n * 0.99)], l[n - 1],
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), get_viewport().size, get_viewport().scaling_3d_scale])
		get_tree().quit()

func _ready() -> void:
	var g := Olcer.new()
	var b := "32o"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("bolum="):
			b = a.substr(6)
		elif a.begins_with("sn="):
			g.sn = float(a.substr(3))
	get_tree().root.add_child.call_deferred(g)
	get_tree().change_scene_to_file.call_deferred("res://scenes/chapter%s.tscn" % b)
