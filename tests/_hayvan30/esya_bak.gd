extends Node3D
## G30: katalog modellerini (boyunduruk, araba, kağnı, kızak) ham hâliyle yan ve üstten çeker; kutu ve yön bilgisi
##   xvfb-run ... res://tests/_hayvan30/esya_bak.tscn -- kareler=DİZİN adlar=a,b
func _ready() -> void:
	KumOva.kur(self)
	var dir := "docs/_kanit_hayvan30/kare/esya"
	var adlar := "edirne_okuz_boyunduruk,okuz_arabasi,kagni2,ordugah_su_arabasi"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kareler="):
			dir = a.substr(8)
		elif a.begins_with("adlar="):
			adlar = a.substr(6)
	DirAccess.make_dir_recursive_absolute(dir)
	var kam := Camera3D.new()
	kam.fov = 40.0
	add_child(kam)
	kam.make_current()
	for ad in adlar.split(","):
		var h := Node3D.new()
		add_child(h)
		var m := GModel.kur(h, ad, {"uyum": "olcek", "olcek": 2.0, "on": "-z"}, 0)
		var ab := GModel.kutu(ad)
		print("ESYABAK ad=%s kutu=%s" % [ad, ab])
		for v in [["yan", Vector3(5, 1.2, 0)], ["on", Vector3(0, 1.2, 5)], ["ust", Vector3(0.01, 6, 0)]]:
			kam.global_position = v[1]
			kam.look_at(Vector3(0, 0.6, 0))
			for k in 5:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [dir, ad, v[0]])
		h.queue_free()
		await get_tree().process_frame
	get_tree().quit()
