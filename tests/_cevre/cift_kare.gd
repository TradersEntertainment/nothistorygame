extends Node
## 32o'da iki demeti birden taşırken oyuncunun gözünden kare; sonda ok yemiş gibi üstteki düşürülür.
##   sahne_kare.sh cift cift_kare.tscn --autotest=cift bolum=32o kareler=C:/oyun/kare/cift
class Gozcu extends Node:
	var yer := ""
	var i := 0
	var kare := 0
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _cek() -> void:
		kare += 1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/t_%02d.jpg" % [yer, kare])
	func _process(_dt: float) -> void:
		var b := get_tree().current_scene
		if b == null or not "_cift" in b or i > 0 or b.phase != "ditch" or b.carrying != "bundle" or b.bundles > 3 or b._vwarn >= 0.0:
			return
		i = 1
		Engine.time_scale = 0.02      # botun atmasını bekletir
		var p: Node3D = b.player
		await _kac(10)
		if b.carrying == "":      # bot tam o sırada attıysa yenisini al
			b._on_interact("pile")
		p.global_position = b.PILE + Vector3(0, 0.05, 2.8)
		p.face(b.PILE + Vector3(0, 0.6, 0))
		await _kac(6)
		print("CIFTKARE elde=%s istem=%s" % [b.carrying, b.hud.prompt_text()])
		await _cek()
		b._on_interact("pile")
		print("CIFTKARE cift=%s hiz=%.2f" % [b._cift, p.speed_mult])
		await _kac(6)
		await _cek()
		p.global_position = b.PILE + Vector3(4.0, 0.05, -5.0)
		p.face(Vector3(p.global_position.x, p.global_position.y + 1.5, b.EDGE_Z))
		await _kac(8)
		await _cek()
		b._cift_dusur()
		print("CIFTKARE dustu hiz=%.2f elde=%s" % [p.speed_mult, b.carrying])
		await _kac(4)
		await _cek()
		p.face(p.global_position - p.global_transform.basis.z * 1.4 + Vector3(0, 0.2, 0))
		await _kac(8)
		await _cek()
		get_tree().quit()
	func _kac(n: int) -> void:
		for k in n:
			await get_tree().process_frame

func _ready() -> void:
	var g := Gozcu.new()
	for s in OS.get_cmdline_user_args():
		if s.begins_with("kareler="):
			g.yer = s.substr(8)
	DirAccess.make_dir_recursive_absolute(g.yer)
	get_tree().root.add_child.call_deferred(g)
	get_tree().change_scene_to_file.call_deferred("res://scenes/chapter32o.tscn")
