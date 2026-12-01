extends SceneTree
## Kadro modelinin kemik ağacını, dinlenme konumlarını ve animasyonlarını yazar (G25 ölçüm).
## godot --headless -s tests/_karakter/model_olc.gd -- model=tolga
func _init() -> void:
	var ad := "tolga"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("model="):
			ad = a.substr(6)
	var ps := load("res://assets/models/g/kadro/%s.glb" % ad) as PackedScene
	var root := ps.instantiate()
	get_root().add_child(root)
	_dump(root, 0)
	var sk := root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for i in sk.get_bone_count():
		var g := sk.get_bone_global_rest(i)
		print("%2d %-16s par=%-14s pos=(%.3f %.3f %.3f) loc=%s" % [i, sk.get_bone_name(i), sk.get_bone_name(sk.get_bone_parent(i)) if sk.get_bone_parent(i) >= 0 else "-", g.origin.x, g.origin.y, g.origin.z, str(sk.get_bone_rest(i).basis.get_euler() * 57.3)])
	var ap := root.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for n in ap.get_animation_list():
		var an := ap.get_animation(n)
		print("ANIM ", n, " len=", an.length, " loop=", an.loop_mode, " tracks=", an.get_track_count(), " t0=", an.track_get_path(0))
	quit()

func _dump(n: Node, d: int) -> void:
	var extra := ""
	if n is Node3D:
		extra = " xf=" + str((n as Node3D).transform)
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		extra += " aabb=" + str(mi.get_aabb()) + " skin=" + str(mi.skin != null) + " surf=" + str(mi.mesh.get_surface_count())
		var m := mi.mesh.surface_get_material(0)
		extra += " mat=" + (m.get_class() if m else "null")
	print("  ".repeat(d), n.name, " <", n.get_class(), ">", extra)
	for c in n.get_children():
		_dump(c, d + 1)
