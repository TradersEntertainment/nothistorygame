extends Node
## Yüzme kareleri, öbür bölümler (kapak_aday --tur ya da --kod ile): 18'de suya düşüp kıyıya yüzüş, 17'de yüzen denizciler
var ch: Node
var pl: Player


static func basla(c: Node, p: Player, is_: String) -> void:
	var n: Node = (load("res://tests/_cevre/yuzme_tur.gd") as GDScript).new()
	n.set("ch", c)
	n.set("pl", p)
	c.add_child(n)
	n.call(is_)


## Bölüm 2'nin iki yüzme yolu gerçek hızda (yuzme_oyna.gd)
func b2() -> void:
	var o: Node = (load("res://tests/_cevre/yuzme_oyna.gd") as GDScript).new()
	o.set("ch", ch)
	o.set("pl", pl)
	ch.add_child(o)


func b18() -> void:
	var hud: Hud = ch.get("hud")
	hud.set_fade(0.0)
	pl.frozen = false
	pl.pinned = false
	pl.show_remote(true)
	pl.global_position = Vector3(6.0, -0.6, 13.0)
	await _dizi("b18", 24, 0.16)


func b17() -> void:
	var hud: Hud = ch.get("hud")
	hud.set_fade(0.0)
	hud.visible = false
	var b = ch.get("bureau")
	if is_instance_valid(b):
		b.queue_free()
		ch.set("bureau", null)
	await get_tree().process_frame
	ch.call("_build_horn")
	pl.pinned = true
	pl.show_remote(false)
	ch.set("boat_d", float(ch.get("_total")) - 24.0)
	ch.set("coco_d", ch.get("_total"))
	ch.set("phase", "guns")
	await get_tree().create_timer(0.6, false).timeout
	ch.set("phase", "hit")
	ch.call("_coco_hit_fx")
	await get_tree().create_timer(1.0, false).timeout
	ch.call("_spawn_swimmers")
	pl.pinned = false
	var bt: Node3D = ch.get("boat")
	pl.global_position = bt.to_global(Vector3(-0.9, 0.9, -2.4))
	var sw: Node3D = ch.get("swimmers")[0]["node"]
	pl.face(sw.global_position + Vector3(0, 1.2, 0))
	pl.frozen = true
	await get_tree().create_timer(1.0, false).timeout
	pl.face(sw.global_position + Vector3(0, 1.2, 0))
	await _dizi("b17", 8, 0.2)
	var s2: Node3D = ch.get("swimmers")[2]["node"]
	pl.face(s2.global_position + Vector3(0, 1.2, 0))
	await _dizi("b17b", 8, 0.2)


func _dizi(ad: String, n: int, ara: float) -> void:
	var st := ceili(n / 4.0)
	var lv := Image.create_empty(1920, 270 * st, false, Image.FORMAT_RGB8)
	Engine.time_scale = 0.35
	for i in n:
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		if i % 4 == 2:
			im.save_jpg("C:/oyun/kare/kapak/yz_%s_%02d.jpg" % [ad, i], 0.92)
		im.resize(480, 270, Image.INTERPOLATE_BILINEAR)
		lv.blit_rect(im, Rect2i(0, 0, 480, 270), Vector2i((i % 4) * 480, (i / 4) * 270))
		await get_tree().create_timer(ara, false).timeout
	Engine.time_scale = 1.0
	lv.save_jpg("C:/oyun/kare/kapak/yz_%s.jpg" % ad, 0.92)
	print("KAPAK yuzme_tur ", ad)
