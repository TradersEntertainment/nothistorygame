extends Node
## BİLDİRİM + TOP LİSTESİ + UZUN ŞEMA: üç bildirim top listesi açıkken, sonra altı alt satırlı akış şeması.
##   ET=bildirim SURE=300 bash C:/oyun/arac/kapak.sh 34o --adet=0 --bekle=2 --kodbekle=9999 '--kod=load("res://tests/_cevre/bildirim_dene.gd").new().basla(ch, pl)'
func basla(ch: Node, _pl: Node3D) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ch.get_tree().root.add_child(self)
	DirAccess.make_dir_recursive_absolute("C:/oyun/kare/bildirim")
	ch.drill.visible = true
	ch.drill.active = true
	ch.drill.queue_redraw()
	for y in ["Nişancıbaşı topu sana bıraktı.", "Kolonya kalfaya verildi: çatlağın üstünde, tuncu siliyor.", "Yan iş: üç gülle taşı."]:
		ch.hud._toast(y, Color("ffd070"), 6.0)
	await get_tree().create_timer(1.5).timeout
	await _cek("liste")
	var f := Flowchart.new()
	f.nodes = [{"id": "a", "pos": Vector2(0.5, 0.15), "key": "Başlangıç"}, {"id": "b", "pos": Vector2(0.35, 0.45), "key": "Yol bir"},
		{"id": "c", "pos": Vector2(0.65, 0.45), "key": "Yol iki"}, {"id": "d", "pos": Vector2(0.5, 0.8), "key": "Son"}]
	f.edges = [["a", "b"], ["a", "c"], ["b", "d"], ["c", "d"]]
	f.footer_lines = ["Karne: 8/10", "Geri dönüş: iki", "Sayılar: 3 merdiven, 12 taş", "bu oyunda, daha önce görüldü, kilitli", "[Enter] Devam   [R] Yeniden", "altıncı satır"]
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ch.hud.add_child(f)
	await get_tree().create_timer(2.5).timeout
	await _cek("sema")
	print("BILDIRIM bitti")
	get_tree().quit()

func _cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/bildirim/%s.jpg" % ad, 0.92)
