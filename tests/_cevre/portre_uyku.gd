extends Node
## Stüdyo portresi uyku denemesi (Person._portre_uyur): kart açık → kapanır → 2,5 sn → aynı kişi yine konuşur. Uyuyor mu, uyanıyor mu, kare aynı mı.
##   bash C:/oyun/arac/sahne_kare.sh portre_uyku portre_uyku.tscn

func _ready() -> void:
	var st := PortraitStudio.new()
	add_child(st)
	var gor := TextureRect.new()
	gor.texture = st.get_texture()
	gor.size = Vector2(800, 800)
	add_child(gor)
	await get_tree().process_frame
	for kim: String in ["SPK_TOLGA", "SPK_NIHAT"]:
		for tur in 2:
			st.show_for(kim)
			var n: Node3D = st.get("_cur")
			for i in 90:
				await get_tree().process_frame
			var gd := n.get_node_or_null("GDeri")
			var im := get_viewport().get_texture().get_image()
			DirAccess.make_dir_recursive_absolute("C:/oyun/kare/gece28/HIZ")
			im.save_jpg("C:/oyun/kare/gece28/HIZ/portre_%s_%d.jpg" % [kim, tur], 0.9)
			var k0: int = gd.get("_kare") if gd else -1
			for i in 20:
				await get_tree().process_frame
			var k1: int = gd.get("_kare") if gd else -1
			st.stop()
			await get_tree().create_timer(2.5).timeout
			var k2: int = gd.get("_kare") if gd else -1
			for i in 20:
				await get_tree().process_frame
			var k3: int = gd.get("_kare") if gd else -1
			print("PORTREUYKU %s tur=%d acikken_kare=%d kapaliyken_kare=%d kip=%d %s" % [kim, tur, k1 - k0, k3 - k2, n.process_mode, "PASS" if k1 - k0 == 20 and k3 == k2 else "FAIL"])
	get_tree().quit()
