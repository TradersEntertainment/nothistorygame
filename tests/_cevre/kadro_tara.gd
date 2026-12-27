extends Node3D
## KADRO TARAMASI: kişi modelleri oyundaki malzeme ve ışıkla, aynı yerden: önden, arkadan, etek (ön, yan, arka), yaka, yandan baş, ense. Kişi başına 4x2 sayfa.
## bash C:/oyun/arac/kadro_tara.sh <etiket> --kim=a,b|hepsi [--haric=fatih,tolga] [--boy=480] → <out>/<ad>.jpg
const GRUP := 5      # aynı anda kurulan kişi
## Görünüş: [dönüş (derece, 0 = önden, 90 = kişinin solu), bakılan yükseklik, kadraj yüksekliği]; yükseklikler: "b" boyun oranı, "k" kafa kemiğinden metre
const GOR := [[14.0, "b", 0.53, 1.14], [166.0, "b", 0.53, 1.14], [10.0, "k", 0.0, 0.62], [92.0, "k", 0.02, 0.56],
	[18.0, "b", 0.27, 0.62], [98.0, "b", 0.27, 0.62], [172.0, "b", 0.27, 0.62], [158.0, "k", 0.0, 0.56]]
var _a := {}
var cam: Camera3D


func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			_a[s.substr(2, i - 2)] = s.substr(i + 1)
	GameState.autotest = true
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("6f8f98")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d8d4cc")
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	add_child(we)
	for y: Array in [[Vector3(-34, 30, 0), 1.0, true], [Vector3(-30, 205, 0), 0.75, false]]:      # önde güneş, arkada gölgesiz dolgu (sırt da okunsun)
		var g := DirectionalLight3D.new()
		g.rotation_degrees = y[0]
		g.light_energy = y[1]
		g.shadow_enabled = y[2]
		add_child(g)
	Props.solid(self, Vector3(60, 0.2, 30), Vector3(8, -0.1, 0), Color("8a8478"))
	cam = Camera3D.new()
	cam.near = 0.05
	cam.fov = 18.0
	add_child(cam)
	cam.current = true
	(load("res://scripts/level/isik.gd") as GDScript).call("kur", get_tree().root)
	_cek.call_deferred()


func _liste() -> Array:
	var k := String(_a.get("kim", "hepsi"))
	if k != "hepsi":
		return Array(k.split(","))
	var h := {}
	for f in DirAccess.get_files_at("res://assets/models/g/kadro"):
		if f.ends_with(".glb") or f.ends_with(".glb.import"):
			h[f.get_slice(".", 0)] = true
	var hr := String(_a.get("haric", "fatih,tolga,nihat")).split(",")
	var o := h.keys().filter(func(a): return not Array(hr).any(func(x): return String(a).begins_with(x)))
	o.sort()
	return o


func _cek() -> void:
	var out := String(_a.get("out", "D:/oyun_gecici/KADRO/tara"))
	DirAccess.make_dir_recursive_absolute(out)
	var B := int(_a.get("boy", "480"))
	var ad := _liste()
	for b in range(0, ad.size(), GRUP):
		var ks: Array = []
		for j in range(b, mini(b + GRUP, ad.size())):
			var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "mustache": false, "seed": 3})
			p.set_meta("gderi_model", ad[j])
			p.set_meta("no_chat", true)
			p.position = Vector3((j - b) * 4.0, 0, 0)
			add_child(p)
			ks.append(p)
		for t in 150:
			await get_tree().create_timer(0.1).timeout
			if ks.all(func(p): return p.get_node_or_null("GDeri") and p.get_node("GDeri").skel != null):
				break
		await get_tree().create_timer(0.6).timeout
		for j in ks.size():
			var ok := await _kisi(ks[j], out.path_join(String(ad[b + j]) + ".jpg"), B)
			print("KADROTARA ", ad[b + j], "" if ok else " YOK")
		for p in ks:
			p.queue_free()
		await get_tree().process_frame
	print("KADROTARA BITTI ", ad.size())
	OS.kill(OS.get_process_id())


func _kisi(p: Node3D, yol: String, B: int) -> bool:
	var g = p.get_node_or_null("GDeri")
	if g == null or g.skel == null:
		return false
	var sk: Skeleton3D = g.skel
	var bi := sk.find_bone("Head")
	cam.global_position = p.global_position + Vector3(0, 1.4, 0) + p.global_basis.z * 2.5
	cam.look_at(p.global_position + Vector3(0, 1.0, 0))
	await get_tree().create_timer(0.35).timeout
	g.set_process(false)
	p.set_process(false)
	p.set_physics_process(false)
	for i in 3:
		await get_tree().process_frame
	var bas: Vector3 = sk.global_transform * sk.get_bone_global_pose(bi).origin
	var kafa := bas.y - p.global_position.y
	var o := Image.create(B * 4, B * 2, false, Image.FORMAT_RGB8)
	for i in GOR.size():
		var v: Array = GOR[i]
		var boyu := kafa * 1.16                       # kafa kemiğinden boya kaba oran
		var m := Vector3(p.global_position.x, p.global_position.y + boyu * float(v[2]), p.global_position.z) if v[1] == "b" else bas + Vector3(0, 0.02 + float(v[2]), 0)
		var yk: float = boyu * float(v[3]) if v[1] == "b" else float(v[3])
		var d := yk * 0.5 / tan(deg_to_rad(cam.fov * 0.5))
		var y := p.global_basis.z.rotated(Vector3.UP, deg_to_rad(float(v[0])))
		cam.look_at_from_position(m + y * d + Vector3(0, d * 0.06, 0), m)
		for t in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im = im.get_region(Rect2i((im.get_width() - im.get_height()) / 2, 0, im.get_height(), im.get_height()))
		im.resize(B, B, Image.INTERPOLATE_LANCZOS)
		im.convert(Image.FORMAT_RGB8)
		o.blit_rect(im, Rect2i(0, 0, B, B), Vector2i(i % 4, i / 4) * B)
	o.save_jpg(yol, 0.93)
	return true
