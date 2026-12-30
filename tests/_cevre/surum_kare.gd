extends Node
## Bir bölümü açar, SN saniye sonra oyuncunun gözünden tek kare çeker (iki motor sürümünü yan yana koymak için).
##   … res://tests/_cevre/surum_kare.tscn -- bolum=32o cikti=C:/oyun/kare/s48/32o.jpg
class Ceken extends Node:
	var cikti := ""
	var t := 0.0
	var bitti := false
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _process(d: float) -> void:
		var bs := get_tree().current_scene
		if bitti or bs == null or get_viewport().get_camera_3d() == null:
			return
		t += minf(d, 0.1)      # yükleme takılması süreden yenmez: iki sürüm aynı ana yakın çeker
		if t < 9.0:
			return
		bitti = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cikti)
		print("SURUMKARE tamam")
		get_tree().quit()

func _ready() -> void:
	var g := Ceken.new()
	var b := "32o"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("bolum="):
			b = a.substr(6)
		elif a.begins_with("cikti="):
			g.cikti = a.substr(6)
	seed(7)
	get_tree().root.add_child.call_deferred(g)
	get_tree().change_scene_to_file.call_deferred("res://scenes/chapter%s.tscn" % b)
