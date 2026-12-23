extends Node3D
## Çalışma sahnesi (teslim edilmez): tek ozel_* kurucusunu şehir kurmadan, gerçek arazide gösterir
## -- ozel=ozel_ayasofya kare=<json> out=<klasör> [isik=gunduz] [kutu=1]
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
var A := "/tmp/claude-0/s/977169568003/scratchpad/is_c_ara/"

func _ready() -> void:
	var arg := {}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() == 2 else "1"
	var gun := DirectionalLight3D.new()
	gun.rotation_degrees = Vector3(-46, 130, 0)
	gun.shadow_enabled = true
	gun.directional_shadow_max_distance = 120.0
	add_child(gun)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("6fa8dc")
	add_child(we)
	var kar: Array = JSON.parse_string(FileAccess.get_file_as_string(arg["kare"]))
	var x0 := 1e9; var x1 := -1e9; var z0 := 1e9; var z1 := -1e9
	for k: Dictionary in kar:
		var p := Vector2(k["x"], k["z"])
		x0 = minf(x0, p.x - 70); x1 = maxf(x1, p.x + 70); z0 = minf(z0, p.y - 70); z1 = maxf(z1, p.y + 70)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := x0
	while x < x1:
		var z := z0
		while z < z1:
			var q := [Vector3(x, IstGeo.h(x, z), z), Vector3(x + 2, IstGeo.h(x + 2, z), z), Vector3(x + 2, IstGeo.h(x + 2, z + 2), z + 2), Vector3(x, IstGeo.h(x, z + 2), z + 2)]
			for i in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[i])
			z += 2
		x += 2
	st.generate_normals()
	var zm := MeshInstance3D.new()
	zm.mesh = st.commit()
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("7d745c")
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	zm.material_override = sm
	add_child(zm)
	if arg.has("kutu"):
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color("b3a88c")
		for f in ["ev.json", "duvar.json"]:
			for b: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(A + f)):
				if not b.has("k"): continue
				var o := Vector3(b["o"][0], b["o"][1], b["o"][2])
				if o.x < x0 or o.x > x1 or o.z < z0 or o.z > z1: continue
				var m := MeshInstance3D.new()
				var bb := BoxMesh.new()
				bb.size = Vector3(b["k"][0], b["k"][1], b["k"][2])
				m.mesh = bb
				m.material_override = bm
				var X := Vector3(b["x"][0], b["x"][1], b["x"][2])
				var Z := Vector3(b["z"][0], b["z"][1], b["z"][2])
				m.transform = Transform3D(Basis(X, Z.cross(X), Z), o)
				add_child(m)
	var t0 := Time.get_ticks_msec()
	for ad: String in String(arg["ozel"]).split(","):
		var kok := Node3D.new()
		kok.name = ad
		add_child(kok)
		var b: GDScript = load("res://scripts/world/ist/semt/%s.gd" % ad)
		b.kur(kok, "")
		var uc := 0
		var dg := 0
		for g in kok.find_children("*", "MeshInstance3D", true, false):
			var m := (g as MeshInstance3D).mesh as ArrayMesh
			if m != null and m.get_surface_count() > 0:
				uc += m.surface_get_array_index_len(0) / 3
				dg += 1
		print("CVITRIN %s ms=%d ag=%d ucgen=%d mm=%d" % [ad, Time.get_ticks_msec() - t0, dg, uc, kok.find_children("*", "MultiMeshInstance3D", true, false).size()])
	var isik := String(arg.get("isik", "gunduz"))
	Kit.isik(isik, we.environment, gun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.far = 900
	DirAccess.make_dir_recursive_absolute(arg["out"])
	for k: Dictionary in kar:
		cam.fov = float(k.get("fov", 70))
		cam.position = Vector3(k["x"], IstGeo.h(k["x"], k["z"]) + float(k["goz"]), k["z"])
		cam.rotation_degrees = Vector3(float(k["egim"]), -float(k["yon"]), 0)
		for i in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [arg["out"], k["ad"]], 0.9)
		print("KARE %s cizim=%d ucgen=%d" % [k["ad"], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit(0)
