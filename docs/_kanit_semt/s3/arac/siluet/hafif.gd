extends Node3D
## Hafif sınama: yalnız siluet + gök (kos.sh -s …/hafif.tscn): kesim=sur|eski out=KLASÖR isik=gunduz,aksam,gece kamera=DOSYA en=960 kare=ad,ad
const Gun := preload("res://scripts/world/ist/ist3d_gun.gd")
const SIL := "res://scripts/world/ist/semt/ozel_siluet.gd"
var ay := {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		ay[kv[0]] = kv[1] if kv.size() == 2 else ""
	var en := int(ay.get("en", "960"))
	get_window().size = Vector2i(en, en * 9 / 16)
	RenderingServer.render_loop_enabled = false
	_calis.call_deferred()


func _calis() -> void:
	var kesim := String(ay["kesim"])
	var cam := Camera3D.new()
	cam.far = 4000.0
	add_child(cam)
	cam.current = true
	var gun := Night.environment(self, 0.006)
	gun.shadow_enabled = false
	var we: WorldEnvironment = find_children("*", "WorldEnvironment", true, false)[0]
	var xf := Transform3D.IDENTITY
	var zemin := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	zemin.mesh = pm
	var mt := StandardMaterial3D.new()
	mt.roughness = 1.0
	zemin.material_override = mt
	add_child(zemin)
	if kesim == "sur":
		var s: RefCounted = SurSet.yeni("mesoteikhion")
		xf = s.a.xf * Transform3D(Basis.IDENTITY, -s.ofs)
		pm.size = Vector2(900, 86)
		zemin.position = Vector3(0, -0.55, -49.5)
		mt.albedo_color = Color("6c6a45")
		load(SIL).call("sur", self, xf)
	else:
		pm.size = Vector2(6000, 6000)
		zemin.position.y = -0.2
		mt.albedo_color = Color("7d7a55")
		load(SIL).call("eski", self, func(_x: float, _z: float, _p: float) -> bool: return true, "camp", [])
	var K: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ay["kamera"]))
	DirAccess.make_dir_recursive_absolute(ay["out"])
	var sec := String(ay.get("kare", "")).split(",", false)
	for kip: String in String(ay.get("isik", "gunduz")).split(","):
		Gun.ortama(kip, we, gun)
		if kip == "gunduz":
			gun.rotation_degrees = Vector3(-46, 130, 0)
		we.environment.adjustment_enabled = true
		gun.global_basis = xf.basis.orthonormalized().inverse() * gun.global_basis
		for k: String in K[kesim]:
			if not sec.is_empty() and not k in sec:
				continue
			var q: Dictionary = K[kesim][k]
			cam.fov = float(q.get("fov", 65.0))
			cam.global_position = Vector3(q["goz"][0], q["goz"][1], q["goz"][2])
			cam.look_at(Vector3(q["bak"][0], q["bak"][1], q["bak"][2]))
			await get_tree().create_timer(0.5).timeout
			for i in 16:
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.save_jpg(String(ay["out"]).path_join("h_%s_%s_%s.jpg" % [kesim, k, kip]), 0.9)
			RenderingServer.render_loop_enabled = false
			print("HAFIF %s %s cizim=%d ucgen=%d pus=%s %.4f" % [k, kip, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), we.environment.fog_light_color.to_html(false), we.environment.fog_density])
	get_tree().quit(0)
