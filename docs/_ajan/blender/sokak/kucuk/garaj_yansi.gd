extends Node3D
## Küçük projede: açık kepenkten görünen tamirhanenin düz (ortografik) görüntüsü → ıslak zemindeki yansıma dokusu (yn_garaj). out=<dosya.png>
func _ready() -> void:
	var out := "/root/is/yn_garaj.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	var g := Garage.new()
	g.outside = true
	add_child(g)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 2.5
	add_child(c)
	c.global_position = Vector3(0, 1.25, 3.6)
	c.make_current()
	for i in 8:
		await get_tree().process_frame
	for n in g.find_children("*", "", true, false):
		if n.name == "Sokak" or n.name == "Yagmur":
			n.visible = false
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
