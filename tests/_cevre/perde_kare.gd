extends Node
## Yükleme ekranının karesi (oyuncunun gördüğü hâliyle): sahne_kare.sh perde perde_kare.tscn 30o 26 …
## Çıktı: C:/oyun/kare/perde/<bölüm>.jpg
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("C:/oyun/kare/perde")
	for b: String in OS.get_cmdline_user_args():
		var p := LoadingScreen.new("res://scenes/chapter%s.tscn" % b)
		add_child(p)
		await get_tree().create_timer(2.5).timeout
		await RenderingServer.frame_post_draw
		var h := get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/perde/%s.jpg" % b, 0.92)
		print("PERDEKARE %s kapak=%s hata=%d" % [b, p._cover != null, h])
		p.queue_free()
		await get_tree().process_frame
	get_tree().quit()
