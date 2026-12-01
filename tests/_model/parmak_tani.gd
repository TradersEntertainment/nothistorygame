extends Node3D
## Tanı: Tripo v3.0 mixamo iskeletinin ölçüsü, el ve parmak eksenleri; silah modellerinin boyu ve uzun ekseni.
func _ready() -> void:
	var glb := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("glb="): glb = a.substr(4)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_file(glb, st)
	var n: Node3D = doc.generate_scene(st)
	add_child(n)
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	var p: Node = sk
	var yol := []
	while p != null:
		yol.append("%s s=%s" % [p.name, str((p as Node3D).scale) if p is Node3D else "-"])
		p = p.get_parent()
	print("TANI yol ", yol)
	var ab := AABB()
	var ilk := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		ab = b if ilk else ab.merge(b)
		ilk = false
	print("TANI govde aabb ", ab)
	for ad in ["RightHand", "RightHandIndex1", "RightHandMiddle1", "RightHandPinky1", "RightHandThumb1", "RightHandMiddle2", "RightHandMiddle4", "RightForeArm", "Head", "Hips"]:
		var i := sk.find_bone("mixamorig_" + ad)
		if i < 0: i = sk.find_bone("mixamorig:" + ad)
		var g := sk.global_transform * sk.get_bone_global_rest(i)
		print("TANI ", ad, " o=", g.origin, " x=", g.basis.x.normalized(), " y=", g.basis.y.normalized(), " z=", g.basis.z.normalized(), " olcek=", g.basis.get_scale())
	for s in ["spathion", "yatagan", "mizrak", "teber", "kalkan", "bizans_kalkan", "yay", "sadak"]:
		var ps = load("res://assets/models/g/silah/silah_%s.glb" % s)
		if ps == null: continue
		var w: Node3D = ps.instantiate()
		add_child(w)
		var wb := AABB()
		var wi := true
		for mi in w.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			wb = b if wi else wb.merge(b)
			wi = false
		print("TANI silah ", s, " aabb ", wb)
	get_tree().quit()
