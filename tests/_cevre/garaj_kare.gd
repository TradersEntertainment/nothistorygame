extends Node3D
## Garajı tek başına kurar ve karelerini alır. --out=… --dis=1
func _ready() -> void:
	var o := "C:/oyun/kare/garaj/"
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	var g := Garage.new()
	g.outside = true
	add_child(g)
	var c := Camera3D.new()
	c.fov = 72.0
	add_child(c)
	c.current = true
	await get_tree().create_timer(1.5).timeout
	for n: Array in [["on", Vector3(0, 1.6, 2.5), Vector3(0, 1.3, -3)], ["sol", Vector3(1.2, 1.6, 1.6), Vector3(-3.9, 1.3, -0.6)], ["sag", Vector3(-1.4, 1.6, 1.4), Vector3(3.9, 1.3, -0.8)],
			["arka", Vector3(0.6, 1.6, -1.0), Vector3(-0.4, 1.2, 3)], ["panel", Vector3(0.75, 1.55, 0.35), Vector3(1.75, 0.95, -1.3)], ["tezgah", Vector3(-2.2, 1.6, 0.5), Vector3(-3.8, 0.9, -0.6)]]:
		c.position = n[1]
		c.look_at(n[2])
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(o + n[0] + ".jpg", 0.93)
	get_tree().quit()
