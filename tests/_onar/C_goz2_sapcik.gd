extends Node3D
## İkinci göz (C): doku işçide üretilirken sahne duraklatılır ya da oyundan çıkılır
func _ready() -> void:
	var s := Soldier.new(Color("b3262d"), "stand", "bork")
	add_child(s)
	await get_tree().process_frame
	s.equip("spear")
	var tx := Blades._mizrak_mat(false).albedo_texture
	print("SAPCIK doku sinifi=%s" % tx.get_class())
	if "--dur" in OS.get_cmdline_user_args():
		get_tree().paused = true
		process_mode = Node.PROCESS_MODE_ALWAYS
		for i in 200:
			await get_tree().process_frame
		print("SAPCIK duraklatmada bekleyen is=%s" % str(tx.get_image() != null))
	get_tree().quit()
