extends Node
## G34b: bölümde bir dünya noktasına bakan tek kare (AYAKKAYMA satırının yerini görmek için) ve çevresindeki kişilerin
## ayak/zemin tanısı (AYAKTANI). Isınma çizimsiz (oyun zamanı), sonra kamera noktaya 4 m'den bakar, 3 kare çizip kaydeder.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1200x800 --fixed-fps 30 \
##     res://tests/_ayak34b/bak.tscn -- --bolum=26 --nokta=2.9,-3.5,31.5 --bekle=20 --cikti=/yol/k.jpg [--aci=40] [--oto]

var bolum := "26"
var nokta := Vector3.ZERO
var bekle := 20.0
var cikti := "/tmp/bak.jpg"
var aci := 40.0
var uzak := 4.0
var ch: Node3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bolum="):
			bolum = a.trim_prefix("--bolum=")
		elif a.begins_with("--nokta="):
			var p := a.trim_prefix("--nokta=").split(",")
			nokta = Vector3(float(p[0]), float(p[1]), float(p[2]))
		elif a.begins_with("--bekle="):
			bekle = float(a.trim_prefix("--bekle="))
		elif a.begins_with("--cikti="):
			cikti = a.trim_prefix("--cikti=")
		elif a.begins_with("--aci="):
			aci = float(a.trim_prefix("--aci="))
		elif a.begins_with("--uzak="):
			uzak = float(a.trim_prefix("--uzak="))
		elif a == "--oto":
			GameState.autotest = true
	_surus.call_deferred()


func _surus() -> void:
	var sc := load("res://scenes/chapter%s.tscn" % bolum) as PackedScene
	ch = sc.instantiate() as Node3D
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	RenderingServer.render_loop_enabled = false
	var cam := Camera3D.new()
	cam.far = 600.0
	cam.fov = 50.0
	ch.add_child(cam)
	var r := deg_to_rad(aci)
	cam.global_position = nokta + Vector3(sin(r) * uzak, 1.6, cos(r) * uzak)
	cam.look_at(nokta + Vector3(0, 0.6, 0))
	await get_tree().create_timer(bekle, true, false, true).timeout
	cam.make_current()
	cam.global_position = nokta + Vector3(sin(r) * uzak, 1.6, cos(r) * uzak)
	cam.look_at(nokta + Vector3(0, 0.6, 0))
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cikti, 0.9)
	for n in get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers"):
		var k := n as Node3D
		if k == null or k.global_position.distance_to(nokta) > 3.0:
			continue
		var g = k.get_node_or_null("GDeri")
		if g != null and g.get("model") != null:
			preload("res://scripts/npc/ayak_denet.gd")._tani_yaz(g, k)
	print("BAK_BITTI")
	get_tree().quit()
