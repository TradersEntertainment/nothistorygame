extends Node
## G27 Faz B dövüş kareleri: arena (scenes/arena.tscn, --autotest botu üç dalga oynar) yüklenir; her ARALIK sn'de oyuncunun
## gerçek bakışından bir kare ve en yakın modelli düellocunun yakın planı (silah eli) alınır.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/_karakter/dovus_kare.tscn --
##   --autotest --gderi=1 kareler=<dizin> [sayi=12] [aralik=4]
## Satır: DOVUSKARE i=.. duellocu=<model> esya=<kılıç/kalkan> el_kabza=..

var _dir := ""
var _kam: Camera3D


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	_dir = _arg("kareler", "docs/_kanit_aa27/kare/fazb")
	DirAccess.make_dir_recursive_absolute(_dir)
	var arena := (load("res://scenes/arena.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(arena)
	(func(): get_tree().current_scene = arena).call_deferred()
	_kam = Camera3D.new()
	_kam.fov = 38.0
	add_child(_kam)
	var sayi := int(_arg("sayi", "12"))
	var aralik := float(_arg("aralik", "4"))
	await get_tree().create_timer(3.0).timeout
	for i in sayi:
		await get_tree().create_timer(aralik).timeout
		var asil := get_viewport().get_camera_3d()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/dovus_%02d_oyuncu.png" % [_dir, i])
		var d := _en_yakin(asil)
		if d == null:
			continue
		var g = d.body.get_node_or_null("GDeri")
		var el: Vector3 = d.body.rig.elbow_r.global_position
		if g and g.giyili():
			var av: Array = g.avuc("r")
			el = ((av[0] as Vector3) + (av[1] as Vector3)) * 0.5
		var olcu := "-"
		if g and g.giyili():
			for z: Dictionary in g._zincir:
				if z["tur"] == "kol" and z["yan"] == "r" and z.has("kv_P"):
					var ap: Vector3 = g.skel.global_transform * g.skel.get_bone_global_pose((z["kv_b"] as Dictionary)["avuc_i"]).origin
					olcu = "%.3f" % (ap.distance_to(z["kv_P"]) - float(z["kv_r"]))
		print("DOVUSKARE i=%d duellocu=%s el_kabza=%s durum=%s" % [i, str(g.ad) if g and g.giyili() else "bebek", olcu, str(d.get("state"))])
		var yon := (d.global_basis.z + d.global_basis.x * 0.8).normalized()
		_kam.global_position = el + yon * 1.1 + Vector3(0, 0.35, 0)
		_kam.look_at(el)
		_kam.current = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/dovus_%02d_yakin.png" % [_dir, i])
		if asil:
			asil.current = true
	get_tree().quit()


func _en_yakin(kam: Camera3D) -> Node3D:
	var en: Node3D = null
	var en_d := 1e9
	for n in get_tree().root.find_children("*", "", true, false):
		if n is Duelist and (n as Node3D).is_visible_in_tree() and n.body and n.body.rig:
			var dd := (n as Node3D).global_position.distance_to(kam.global_position if kam else Vector3.ZERO)
			if dd < en_d:
				en_d = dd
				en = n
	return en
