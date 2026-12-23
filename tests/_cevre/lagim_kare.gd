extends Node3D
## F3 lağım kare aracı: bölümün KENDİ kurulumunu (betiği türeterek, yalnız akışı durdurup) açar, oyunun kendi işlevleriyle
## o ana getirir, kendi kamerasından 1600×900 kare alır. Bölüm kodunda kanca yoktur.
##   godot --path . tests/_cevre/lagim_kare.tscn -- out=<dizin> [yalniz=tunel,yuz] [ek=1]
## Yedi ölçü karesi: giris tunel yuz karsi masa (10L) · osmanli (21o) · sorgu (21). ek=1: ara bakışlar (puanlanmaz).

const GOZ := 1.62
var out := "/tmp/lagim_kare"
var yalniz: PackedStringArray = []
var ek := false
var liste := false             # liste=1: kadrajdaki ağların dökümü (ad, üçgen)
var kam: Camera3D
var bol: Node3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
		elif a.begins_with("yalniz="):
			yalniz = a.trim_prefix("yalniz=").split(",", false)
		elif a == "ek=1":
			ek = true
		elif a == "liste=1":
			liste = true
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(1600, 900)
	get_viewport().scaling_3d_scale = 0.2
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	kam = Camera3D.new()
	kam.fov = 72.0
	kam.near = 0.05
	add_child(kam)
	if not "chickpeas" in GameState.bag:
		GameState.bag.append("chickpeas")
	GameState.chapter_outcomes[9] = "9.7"
	if _ister(["giris", "tunel", "yuz", "catlak", "karsi", "masa", "giris_geri", "karsi_yan"]):
		await _on_l()
	if _ister(["osmanli", "osm_giris", "osm_yuz", "osm_baskin"]):
		await _yirmibir_o()
	if _ister(["sorgu", "karsi_lagim", "lagim_acik", "sorgu_masa"]):
		await _yirmibir()
	get_tree().quit()


const OLCU := ["giris", "tunel", "yuz", "karsi", "masa", "osmanli", "sorgu"]

func _ister(l: Array) -> bool:
	for k: String in l:
		if _bu(k):
			return true
	return false


func _bu(k: String) -> bool:
	if not yalniz.is_empty():
		return k in yalniz
	return ek or k in OLCU


func _ac(yol: String) -> void:
	if bol:
		bol.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	var s := GDScript.new()
	s.source_code = "extends \"%s\"\nfunc _run() -> void:\n\tpass\nfunc _run_shots() -> void:\n\tpass\n" % yol
	s.reload()
	bol = s.new()
	add_child(bol)
	for i in 12:
		await get_tree().process_frame
	bol.hud.visible = false
	bol.hud.set_fade(0.0)
	bol.player.frozen = true
	bol.player.visible = false          # kendi kollarımız kadrajda yok; mum oyuncuyla gezmeyi sürdürür
	kam.make_current()


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kare(ad: String, p: Vector3, b: Vector3, kok := Vector3.ZERO) -> void:
	if not _bu(ad):
		return
	kam.global_position = kok + p
	kam.look_at(kok + b)
	kam.make_current()
	get_viewport().scaling_3d_scale = 0.2          # bekleme kareleri küçük çizilir (yazılım çizicisi yavaş)
	await _bekle(24)
	get_viewport().scaling_3d_scale = 1.0
	await _bekle(3)
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_png("%s/%s.png" % [out, ad])
	if liste:
		_dok(ad)
	print("KARE %s sn=%.0f cizim=%d ucgen=%d nesne=%d" % [ad, Time.get_ticks_msec() * 0.001, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])


func _dok(ad: String) -> void:
	var say := {}
	for n: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree():
			continue
		var kutu := n.global_transform * n.get_aabb()
		var ic := true
		for d: Plane in kam.get_frustum():
			if d.distance_to(kutu.get_support(-d.normal)) > 0.0:
				ic = false
				break
		if not ic:
			continue
		var u := 0
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			for i in (n as MeshInstance3D).mesh.get_surface_count():
				var m := (n as MeshInstance3D).mesh
				if m is ArrayMesh:
					var ix := (m as ArrayMesh).surface_get_array_index_len(i)
					u += (ix if ix > 0 else (m as ArrayMesh).surface_get_array_len(i)) / 3
		var y := str(bol.get_path_to(n)) if bol.is_ancestor_of(n) else str(n.get_path())
		say[y] = u
	var l := say.keys()
	l.sort_custom(func(a, b): return say[a] > say[b])
	print("LISTE ", ad, " ", l.size())
	for y: String in l.slice(0, 60):
		print("  ", say[y], " ", y)


# ---------------------------------------------------------------- 10L

func _on_l() -> void:
	await _ac("res://scripts/chapter10l.gd")
	bol.phase = "free"
	bol.player.global_position = Vector3(-0.2, 0.1, 2.7)
	await _kare("giris", Vector3(-0.2, GOZ, 2.55), Vector3(1.6, 1.1, -1.5))
	await _kare("giris_geri", Vector3(0.1, GOZ, -1.6), Vector3(0.0, 1.9, 3.0))
	# Oyundaki sıra: iki kazı, bir destek (destekler 0, 2, 4)
	for i in 4:
		bol._add_segment(i + 1, false)
		bol._progress += 1
		if bol._progress % 2 == 0:
			bol._add_support(bol._progress)
	bol._face.position.z = -(bol._progress + 1) * bol.SEG - 0.2
	bol.dragan.position = Vector3(0.8, 0, bol._face.position.z + 2.8)
	bol.dragan.look_target = null
	bol.dragan.rotation.y = PI * 0.86
	bol._candle = 9.0
	bol.player.global_position = Vector3(0, 0.1, -1.0)
	await _kare("tunel", Vector3(0, GOZ, -1.0), Vector3(0, 1.2, -9.0))
	bol.dragan.position.z += 0.9
	bol.player.global_position = Vector3(0, 0.1, bol._face.position.z + 0.2 + 1.6)
	await _kare("yuz", Vector3(0, GOZ, bol._face.position.z + 0.2 + 1.6), Vector3(0, 1.15, bol._face.position.z))
	bol._unsupported = 2
	if _bu("catlak"):
		await _bekle(40)
	await _kare("catlak", Vector3(0, GOZ, bol._face.position.z + 0.2 + 1.9), Vector3(0.1, 1.5, bol._face.position.z))
	bol._unsupported = 0
	for i in 2:
		bol._add_segment(bol._progress + 1, false)
		bol._progress += 1
	bol._add_support(6)
	bol._face.visible = false
	bol._face.position.y = -20.0
	bol._face.position.z = -(bol._progress + 1) * bol.SEG - 0.2
	bol.dragan.position = Vector3(0.8, 0, bol._face.position.z + 2.8)
	bol.dragan.look_target = null
	bol.grant.visible = true
	bol.player.global_position = Vector3(0, 0.1, -12.6)
	bol.grant.look_target = bol.player
	if bol.has_method("_karsi_ac"):
		bol._karsi_ac()
	await _kare("karsi", Vector3(0, GOZ, -12.6), Vector3(0, 1.4, -17.0))
	await _kare("karsi_yan", Vector3(-1.6, GOZ, -14.4), Vector3(1.6, 1.0, -17.4))
	bol.dragan.position = Vector3(1.3, 0, -14.3)
	bol.dragan.rotation.y = PI
	bol.dragan.look_target = bol.grant
	bol.grant.look_target = bol.dragan
	bol._spread()
	await _kare("masa", Vector3(0, GOZ, -12.6), Vector3(0, 0.8, -13.5))


# ---------------------------------------------------------------- 21o

func _yirmibir_o() -> void:
	await _ac("res://scripts/chapter21o.gd")
	bol.player.global_position = Vector3(0.3, 0.05, 2.0)
	await _kare("osm_giris", Vector3(0.3, GOZ, 2.0), bol.zaganos.global_position + Vector3(0, 1.5, 0))
	bol.zaganos.visible = false
	Engine.time_scale = 6.0
	for i in 4:
		bol.dug += 1
		bol._place_face()
		bol._place_crew()
		await get_tree().create_timer(1.6).timeout
		if bol.dug % 2 == 0:
			bol._support(bol.dug - 1)
			await get_tree().create_timer(1.6).timeout
	Engine.time_scale = 1.0
	bol.player.global_position = Vector3(0, 0.05, -4.0)
	await _kare("osmanli", Vector3(0, GOZ, -4.0), Vector3(0.9, 1.4, -9.0))
	var fz: float = bol.face.position.z
	bol.player.global_position = Vector3(-0.2, 0.05, fz + 2.6)
	await _kare("osm_yuz", Vector3(-0.2, GOZ, fz + 2.6), Vector3(0.1, 1.2, fz))
	if bol.get("_lk") and _ister(["osm_baskin"]):
		bol._lk.gedik_ac(bol)
		await _kare("osm_baskin", Vector3(0.5, GOZ, -6.6), Vector3(-1.1, 1.0, -8.7))


# ---------------------------------------------------------------- 21

func _yirmibir() -> void:
	await _ac("res://scripts/chapter21.gd")
	var t: Vector3 = bol.TUN
	var e: Environment = bol.walls.env.environment
	e.ambient_light_color = Color("5a3a24")
	e.ambient_light_energy = 0.12
	bol.walls.moon.light_energy = 0.0
	bol.phase = "tunnel"
	if bol.get("_lk"):
		bol._lk.yer_alti(bol)
	bol.player.global_position = t + Vector3(0, 0.05, 1.5)
	bol.grant.global_position = t + Vector3(0.5, 0, -0.7)
	bol.grant.look_target = bol.player
	bol._give_candle()
	await _kare("karsi_lagim", Vector3(0, GOZ, 1.5), Vector3(0, 1.2, -16.0), t)
	if bol.get("_lk") and _ister(["lagim_acik"]):
		bol._face.visible = false
		bol._lk.agiz_kur(bol, bol._face.global_position, true)
		bol.player.global_position = t + Vector3(-0.3, 0.05, -15.2)
		bol.miner.visible = true
		bol.miner.global_position = t + Vector3(0.2, 0, -17.4)
		await _kare("lagim_acik", Vector3(-0.3, GOZ, -14.6), Vector3(0.2, 1.2, -20.0), t)
	bol._drop_candle()
	bol._build_capture_room()
	for l in bol._tunnel_lights:
		(l as OmniLight3D).light_energy = 0.0
	var c: Vector3 = bol.CAP
	bol.player.global_position = c + Vector3(-0.4, 0.05, 1.0)
	bol.grant.visible = true
	bol.grant.global_position = c + Vector3(0.5, 0, 1.3)
	bol.grant.look_target = bol.kasim
	await get_tree().create_timer(0.4).timeout
	bol._bind_kasim()
	bol.kasim.look_target = bol.player
	await _kare("sorgu", Vector3(2.6, GOZ, 2.4), Vector3(-0.6, 1.1, -1.0), c)
	await _kare("sorgu_masa", Vector3(1.4, GOZ, 1.9), Vector3(1.6, 0.8, 0.4), c)
