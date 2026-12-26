extends Node
## Bölüm sonu şemalarını dörder dörder yan yana gösterir: kutular birbirine ya da kenara biniyor mu?
## kapak.sh içinden (kapak arayüzü gizlediği için kareyi kendisi yazar):
## --kod='load("res://tests/_cevre/sema_bak.gd").ac(ch, ["3", "4", "6", "11"], "C:/oyun/kare/kapak/sema.jpg")'


static func ac(ch: Node, bolumler: Array, yol: String) -> void:
	var kat := CanvasLayer.new()
	kat.layer = 120
	ch.get_tree().root.add_child(kat)
	for i in bolumler.size():
		var b: Object = load("res://scripts/chapter%s.gd" % bolumler[i]).new()
		var c: Flowchart = b.call("_make_chart")
		for n in c.nodes:
			c.taken[n["id"]] = true
		var h := Control.new()
		h.size = Vector2(1280, 720)
		h.scale = Vector2(0.5, 0.5)
		h.position = Vector2(i % 2 * 640, i / 2 * 360)
		kat.add_child(h)
		h.add_child(c)
		if b is Node:
			(b as Node).free()
	for i in 200:
		kat.visible = true
		await ch.get_tree().process_frame
	await RenderingServer.frame_post_draw
	ch.get_viewport().get_texture().get_image().save_jpg(yol, 0.92)
	print("SEMA ", yol)
	kat.free()


## Nihat'ın güç çubuğu şemada ve beyaz kartta gizleniyor mu?
static func cubuk(ch: Node) -> void:
	var g: Node = ch.get("player").get("powers")
	var hud: Node = ch.get("hud")
	if g:
		var kutu: Control = (g.get("_bar") as Control).get_parent().get_parent()
		print("CUBUK oyunda=", kutu.visible)
		var c: Flowchart = ch.call("_make_chart")
		hud.add_child(c)
		await ch.get_tree().create_timer(0.5).timeout
		print("CUBUK semada=", kutu.visible)
		c.free()
		var f: ColorRect = hud.get("_fade")
		var a := f.color.a
		f.color.a = 1.0
		await ch.get_tree().process_frame
		await ch.get_tree().process_frame
		print("CUBUK kartta=", kutu.visible)
		f.color.a = a
		await ch.get_tree().process_frame
		await ch.get_tree().process_frame
		print("CUBUK sonra=", kutu.visible)
	else:
		print("CUBUK guc yok")
