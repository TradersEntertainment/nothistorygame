extends "res://tests/_g37/durus.gd"
## Yandan (profil) sıra: kip=yan yürür, kip=yandur durur. kare=<dizin>, bas=<sn>, adet, ara (sn)
var _n := 0

func _ready() -> void:
	super()
	get_window().size = Vector2i(1600, 560)
	var c := get_viewport().get_camera_3d()
	c.fov = 14.0
	c.position = Vector3(0, 0.98, 14.0)
	c.rotation = Vector3(deg_to_rad(-1.0), 0, 0)
	for e: Dictionary in _k:
		(e["k"] as Node3D).rotation.y = PI / 2
		e["x"] = float(e["x"]) * 0.86
		(e["k"] as Node3D).position.x = e["x"]
	for n in get_children():
		if n is DirectionalLight3D:
			(n as DirectionalLight3D).light_energy = 0.75
		if n is WorldEnvironment:
			var v := (n as WorldEnvironment).environment
			v.background_color = Color(0.30, 0.34, 0.38)
			v.ambient_light_energy = 0.28

func _process(dt: float) -> void:
	var kip := str(_arg["kip"])
	_t += dt
	if kip == "yan" and _t > 2.0:
		for e: Dictionary in _k:
			(e["k"] as Node3D).position.x += float(_arg["hiz"]) * dt
		get_viewport().get_camera_3d().position.x += float(_arg["hiz"]) * dt
	var bas := float(_arg.get("bas", "6"))
	var ara := float(_arg.get("ara", "0.2"))
	if _t >= bas + _n * ara:
		_n += 1
		var n := _n
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [_arg["kare"], kip, n], 0.92)
		if n >= int(_arg.get("adet", "6")):
			get_tree().quit()
