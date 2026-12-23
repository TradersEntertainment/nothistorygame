extends Node3D
## lab.tscn : kalıcı ışık tezgâhı (yalnız deneme). /root/is/lab/komut.json okur: {"no":n,"kare":[..],"out":"..","env":{özellik:değer},"mal":{ad:{uniform:değer}},"cek":"kod dosyası",...}
const KR := preload("res://tests/_cevre/garaj_kare2.gd")
var g: Garage
var h: Node3D
var c: Camera3D
var tg: Node = null
var son := -1.0

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	g = Garage.new()
	g.outside = OS.get_environment("DISARI") == "1"
	add_child(g)
	print("LAB garaj ", Time.get_ticks_msec() - t0)
	h = Hikmet.new()
	h.position = Vector3(-0.55, 0, 0.35)
	h.rotation.y = 0.25
	add_child(h)
	c = Camera3D.new()
	c.fov = 72.0
	add_child(c)
	c.make_current()
	g._flicker_t = 1e9
	g.fluoro_light.light_energy = 1.3
	g.fluoro_tube.material_override = Props.mat(Color("e8f4ff"), 2.5)
	for i in 3:
		await get_tree().process_frame
	print("LAB ilk kareler ", Time.get_ticks_msec() - t0)
	tg = (load("res://scripts/npc/temas_golge.gd") as GDScript).new()
	add_child(tg)
	for n in h.find_children("*", "", true, false):
		if n.get_script() != null and (n.get_script() as Script).resource_path.ends_with("g_deri.gd"):
			tg.ekle(n)
	for l in g.find_children("*", "Light3D", true, false):
		if (l is OmniLight3D or l is SpotLight3D) and not (l as Light3D).shadow_enabled and (l as Light3D).light_cull_mask & 1:
			tg.lambalar.append(l)
	get_viewport().set("disable_3d", true)
	Engine.max_fps = 3
	print("LAB HAZIR ", Time.get_ticks_msec() - t0)
	while true:
		await get_tree().create_timer(0.25).timeout
		if not FileAccess.file_exists("/root/is/lab/komut.json"):
			continue
		var j = JSON.parse_string(FileAccess.get_file_as_string("/root/is/lab/komut.json"))
		if not j is Dictionary or float(j.get("no", 0)) == son:
			continue
		son = float(j.no)
		if j.get("bit", false):
			get_tree().quit()
			return
		get_viewport().set("disable_3d", false)
		Engine.max_fps = 0
		await _is(j)
		get_viewport().set("disable_3d", true)
		Engine.max_fps = 3
		print("LAB BITTI ", int(son))

func _deg(v):
	if v is Array:
		if v.size() == 2: return Vector2(v[0], v[1])
		if v.size() == 3: return Vector3(v[0], v[1], v[2])
		if v.size() == 4: return Color(v[0], v[1], v[2], v[3])
	return v

func _is(j: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	var we := g.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment
	for k: String in j.get("env", {}):
		var v = _deg(j.env[k])
		if v is Vector3 and we.environment.get(k) is Color: v = Color(v.x, v.y, v.z)
		we.environment.set(k, v)
	if j.has("betik"):      # serbest GDScript: static func uygula(g, h, we, c)
		var s := GDScript.new()
		s.source_code = FileAccess.get_file_as_string(j.betik)
		s.reload()
		s.call("uygula", g, h, we, c)
	var by: Array = j.get("boy", [960, 540])
	get_window().size = Vector2i(by[0], by[1])
	DirAccess.make_dir_recursive_absolute(j.out)
	for k: String in j.kare:
		h.visible = k in ["hikmet", "oyuncu", "yuz", "ac_b"] and not j.get("kisisiz", false)
		c.global_position = KR.K[k][0]
		c.look_at(KR.K[k][1])
		for i in 3:
			await get_tree().process_frame
			for q in 3:
				g.rings[q].transform.basis = Basis(KR.POZLAR[q][0], KR.POZLAR[q][1])
			for id in g.items:
				for m in (g.items[id]["node"] as Node3D).find_children("*", "MeshInstance3D", true, false):
					tg.esya.aday(m, c.global_position)
			await get_tree().physics_frame
			for q in 2:
				tg.guncelle(0.25)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [j.out, k], 0.93)
		print("LAB KARE ", k, " ", Time.get_ticks_msec() - t0)
