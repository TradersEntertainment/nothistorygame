extends RefCounted
## Mini harita ve büyük harita, bölümün kendi açılışında: C:/oyun/kare/ajan/acikdunya/harita_<bölüm>_mini|buyuk.jpg
##   bash C:/oyun/arac/kapak.sh 24 --bekle=1 --kodbekle=9999 '--kod=load("res://tests/_cevre/harita_kare.gd").new().bas(ch)'

func bas(ch: Node, cik := true) -> void:
	var ag := Engine.get_main_loop() as SceneTree
	var ad := (ch.get_script() as Script).resource_path.get_file().get_basename().trim_prefix("chapter")
	var t := Time.get_ticks_msec()
	var gor := 0      # mini harita görüneli kaç yarım saniye oldu
	while Time.get_ticks_msec() - t < 240000 and gor < 30 and not (gor > 0 and not MapView.sokaklar().is_empty()):
		await ag.create_timer(0.5).timeout
		gor += 1 if ch.hud.minimap.visible else 0
	await ag.create_timer(1.5).timeout
	var u := MapView.sokaklar()
	print("HARITA %s mini=%s v2=%s sokak=%s yer=%s" % [ad, ch.hud.minimap.visible, MapView.v2, u, MapView.to_world(MapView.field(ag), ch.player.global_position) if MapView.field(ag) else null])
	await _yaz(ag, ad + "_mini")
	ch.hud.open_world_map()
	await ag.create_timer(1.0, true).timeout
	await _yaz(ag, ad + "_buyuk")
	if cik:
		ag.quit()


func _yaz(ag: SceneTree, ad: String) -> void:
	await RenderingServer.frame_post_draw
	ag.root.get_texture().get_image().save_jpg("C:/oyun/kare/ajan/acikdunya/harita_%s.jpg" % ad, 0.9)
