extends Node3D
## Boşta duruş stüdyosu: kadrodan kişiler eli boş, oyundaki gibi durur; önden, yandan ve elden kare.
## res://tests/_cevre/durus_kare.tscn -- --out=<klasör> --kim=a,b,… [--an=4,9] [--esya=spear,torch,…] [--is=sit,…]
var out := ""
var kim: PackedStringArray = []
var esya: PackedStringArray = []
var isler: PackedStringArray = []
var an: PackedStringArray = ["5"]
var on := "d"
var cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--kim="): kim = a.substr(6).split(",")
		elif a.begins_with("--an="): an = a.substr(5).split(",")
		elif a.begins_with("--esya="): esya = a.substr(7).split(",")
		elif a.begins_with("--is="): isler = a.substr(5).split(",")
		elif a.begins_with("--on="): on = a.substr(5)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("2c3238")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c8d0dc")
	e.ambient_light_energy = 0.4
	we.environment = e
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-42, 34, 0)
	g.light_energy = 1.25
	g.shadow_enabled = true
	add_child(g)
	Props.solid(self, Vector3(40, 0.2, 40), Vector3(0, -0.1, 0), Color("a89c88"))
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	for k in kim.size():
		var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "mustache": true, "seed": k * 7 + 3})
		p.set_meta("gderi_model", kim[k])
		p.name = "k%d_%s" % [k, kim[k]]
		p.position = _yer(k)
		p.set_meta("no_chat", true)
		add_child(p)
		if k < esya.size() and esya[k] != "":
			if esya[k].begins_with("t:"):
				p.give_tool(esya[k].substr(2))
			elif esya[k] in ["crate", "basket", "sack"]:
				p.carry(esya[k])
			else:
				p.equip(esya[k])
		if k < isler.size() and isler[k] != "":
			p.set_activity(isler[k])
	_cek.call_deferred()


func _yer(k: int) -> Vector3:
	return Vector3((k - (kim.size() - 1) * 0.5) * 1.15, 0, 0)


func _kaydet(ad: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, ad], 0.92)
	print("DURUSKARE ", ad)


func _cek() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var t := 0.0
	var en := kim.size() * 1.15
	for s in an:
		while t < s.to_float():
			await get_tree().process_frame
			t += get_process_delta_time()
		cam.fov = 26.0
		var d := en / (2.0 * tan(deg_to_rad(13.0)) * 16.0 / 9.0) + 0.3
		cam.look_at_from_position(Vector3(0, 1.3, d), Vector3(0, 1.0, 0))
		await _kaydet("%s_%s_on" % [on, s])
		# yandan: her kişiyi ayrı, aynı karede yan yana görmek için kamera eğik
		cam.look_at_from_position(Vector3(d * 0.72, 1.4, d * 0.72), Vector3(0, 1.0, 0))
		await _kaydet("%s_%s_capraz" % [on, s])
	for k in kim.size():
		cam.fov = 30.0
		var p := get_node("k%d_%s" % [k, kim[k]]) as Node3D
		var f := p.global_basis.z.rotated(Vector3.UP, 0.3)
		cam.look_at_from_position(p.position + f * 2.7 + Vector3(0, 1.4, 0), p.position + Vector3(0, 1.0, 0))
		await _kaydet("%s_y%d" % [on, k])
	get_tree().quit()
