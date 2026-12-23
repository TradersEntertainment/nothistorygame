extends Node
## batarya_kare.tscn -- out=<dizin> : dev topun mevzisi, sekiz kare (B40). 20o'yu (kuyruk…aksam) ya da 32o'yu (gece) kurar, arayüzü gizler.
## Ortam: YALNIZ=kuyruk,siper · BOLUM=20o|32o (varsayılan 20o: ilk yedi; 32o: gece) · yerler topun köküne göre, metre.
## `EK` içindekiler yalnız adıyla istenince çekilir (kendi denetimim: bakış yakın, ters yön, ordugâh yanı).
const KARE := {
	"kuyruk": [Vector3(3.2, 1.65, 7.5), Vector3(0, 1.6, -4.0), false],
	"agiz": [Vector3(-3.0, 1.65, -4.9), Vector3(0, 1.6, -4.62), false],
	"siper": [Vector3(4.5, 1.65, -2.0), Vector3(3.2, 1.9, -6.4), false],
	"depo": [Vector3(-1.2, 1.65, 6.0), Vector3(-3.5, 0.5, 0.4), false],
	"boydan": [Vector3(15.0, 6.5, 3.0), Vector3(0, 3.0, -5.5), true],
	"kapak": [Vector3(9.0, 3.0, 7.0), Vector3(-1.0, 1.8, -8.0), false],
	"aksam": [Vector3(3.2, 1.65, 7.5), Vector3(0, 1.6, -4.0), false],
	"gece": [Vector3(15.0, 6.5, 3.0), Vector3(0, 3.0, -5.5), true],
}
const EK := {
	"cit": [Vector3(1.0, 1.65, 6.0), Vector3(-1.5, 1.0, 13.0), false],
	"disi": [Vector3(6.0, 1.65, -14.0), Vector3(0, 2.0, -6.0), false],
	"disi_acik": [Vector3(-7.0, 1.65, -13.0), Vector3(0, 2.0, -6.0), true],
	"tahta": [Vector3(4.6, 1.65, 5.2), Vector3(6.3, 1.7, 3.0), false],
	"komsu": [Vector3(-14.0, 1.65, 0.0), Vector3(-45.0, 1.5, 0.0), false],
	"gulle": [Vector3(2.9, 1.65, 1.4), Vector3(4.8, 0.3, -0.6), false],
	"zemin": [Vector3(1.9, 1.65, 6.6), Vector3(0.6, 0.0, 3.4), false],
	"ust": [Vector3(0.0, 22.0, 6.0), Vector3(0, 0.0, 1.0), false],
	"solsiper": [Vector3(-4.2, 1.65, -1.6), Vector3(-6.0, 1.4, -6.6), false],
	"bocurgat": [Vector3(3.4, 1.65, 0.6), Vector3(0.0, 1.6, -3.2), true],
	"sagyan": [Vector3(9.0, 1.65, 5.0), Vector3(3.5, 1.4, -6.0), false],
}


func _ready() -> void:
	var out := "user://batarya_kare"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	seed(1453)
	var bolum := OS.get_environment("BOLUM") if OS.has_environment("BOLUM") else "20o"
	var yalniz := OS.get_environment("YALNIZ")
	var liste: Array = (Array(yalniz.split(",")) if yalniz != "" else
		(["gece"] if bolum == "32o" else ["kuyruk", "agiz", "siper", "depo", "boydan", "kapak", "aksam"]))
	var b: Node3D = (load("res://scenes/chapter%s.tscn" % bolum) as PackedScene).instantiate()
	add_child(b)
	get_viewport().disable_3d = true          # ısınma kareleri çizilmez (yazılım çizicisinde dakikalar sürüyordu); çekilen kareler tam çizilir
	for i in 30:
		await get_tree().process_frame
	if b.player != null:
		b.player.visible = false
		b.player.process_mode = Node.PROCESS_MODE_DISABLED
	var g: Node3D = b.gun
	var kok := Transform3D(Basis.IDENTITY, g.global_position)
	var ekran := g.get_node_or_null("Screen") as Node3D
	var cam := Camera3D.new()
	cam.fov = 72.0
	cam.far = 4000.0
	add_child(cam)
	var sirali := liste.duplicate()
	sirali.sort_custom(func(x: String, y: String) -> bool: return (x == "aksam") < (y == "aksam"))      # akşam göğü değiştirir: en sona
	if bolum == "32o":
		b._make_night(0.01)
		for i in 12:
			await get_tree().process_frame
	get_viewport().disable_3d = false
	for k: String in sirali:
		var v: Array = KARE.get(k, EK.get(k, []))
		if v.is_empty():
			continue
		if k == "aksam":
			b._dusk()
		if ekran != null:
			ekran.rotation.x = deg_to_rad(78.0) if v[2] else 0.0
		cam.global_position = kok * (v[0] as Vector3)
		cam.look_at(kok * (v[1] as Vector3))
		for i in 6:
			for c in b.find_children("*", "CanvasLayer", true, false) + get_tree().root.find_children("*", "CanvasLayer", false, false):
				(c as CanvasLayer).visible = false
			cam.make_current()
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.92)
		for gu: String in OS.get_environment("GUNES").split(";", false):          # güneş açısı denemesi: GUNES="-36,-60;-32,80" → kuyruk_-36_-60.jpg
			var ac := gu.split_floats(",")
			var es: Vector3 = b.walls.moon.rotation_degrees
			b.walls.moon.rotation_degrees = Vector3(ac[0], ac[1], 0)
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [out, k, gu.replace(",", "_")], 0.92)
			b.walls.moon.rotation_degrees = es
		if OS.has_environment("BAK"):
			_bak(cam, b, OS.get_environment("BAK").split_floats(","))
		print("KARE ", k, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" ucgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()


## BAK=x0,y0,x1,y1[,en çok uzaklık] : kare içindeki bölgeye düşen düğümler (kusurun sahibi kim?)
func _bak(cam: Camera3D, b: Node, r: PackedFloat64Array) -> void:
	var kutu := Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1])
	var uz := r[4] if r.size() > 4 else 200.0
	for n in b.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var yer: Array = []
		if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
			var mm := (g as MultiMeshInstance3D).multimesh
			var c := mm.mesh.get_aabb().get_center() if mm.mesh != null else Vector3.ZERO
			for i in mm.instance_count:
				yer.append(g.global_transform * (mm.get_instance_transform(i) * c))
		else:
			yer.append(g.global_transform * g.get_aabb().get_center())
		var say := 0
		var en := 1e9
		for p: Vector3 in yer:
			if not cam.is_position_behind(p) and kutu.has_point(cam.unproject_position(p)) and cam.global_position.distance_to(p) < uz:
				say += 1
				en = minf(en, cam.global_position.distance_to(p))
		if say > 0:
			var m: Mesh = null
			if g is MeshInstance3D:
				m = (g as MeshInstance3D).mesh
			elif g is MultiMeshInstance3D:
				m = (g as MultiMeshInstance3D).multimesh.mesh
			print("BAK %6.1f m x%d %s %s %s" % [en, say, g.get_class(), b.get_path_to(g), m.get_aabb().size if m != null else Vector3.ZERO])
