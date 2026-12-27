extends Node3D
## Konuşan kişinin elleri: sert_dene.tscn -- --out=<jpg> [--kim=fatih] : sekiz anlık konuşma karesi, altta önden/yandan yüz ve etek
func _ready() -> void:
	var out := "C:/oyun/kare/sert.jpg"
	var kim := "fatih"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--kim="): kim = a.substr(6)
	GameState.autotest = true
	seed(11)
	KumOva.kur(self)
	var cam := Camera3D.new()
	cam.fov = 28
	add_child(cam)
	cam.current = true
	var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "seed": 3})
	p.set_meta("gderi_model", kim)
	p.set_meta("no_chat", true)
	add_child(p)
	await _bekle(25)
	p.talking = true
	var k: Array = []
	for i in 8:
		await _bekle(24)
		k.append(await _cek(cam, Vector3(0.7, 1.35, 3.4), Vector3(0, 1.12, 0)))
	p.talking = false
	await _bekle(40)
	for v: Array in [[Vector3(0, 1.62, 1.1), Vector3(0, 1.6, 0)], [Vector3(1.1, 1.62, 0.1), Vector3(0, 1.6, 0)], [Vector3(0.6, 0.7, 2.4), Vector3(0, 0.5, 0)], [Vector3(-2.0, 0.7, 1.2), Vector3(0, 0.5, 0)]]:
		k.append(await _cek(cam, v[0], v[1]))
	var o := Image.create(2240, 1680, false, Image.FORMAT_RGB8)
	for i in k.size():
		o.blit_rect(k[i], Rect2i(0, 0, 560, 560), Vector2i(i % 4, i / 4) * 560)
	o.save_jpg(out, 0.92)
	print("SERT tamam")
	OS.kill(OS.get_process_id())


func _cek(cam: Camera3D, a: Vector3, b: Vector3) -> Image:
	cam.look_at_from_position(a, b)
	await _bekle(2)
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im = im.get_region(Rect2i(im.get_width() / 2 - im.get_height() / 2, 0, im.get_height(), im.get_height()))
	im.resize(560, 560)
	im.convert(Image.FORMAT_RGB8)
	return im


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().process_frame
