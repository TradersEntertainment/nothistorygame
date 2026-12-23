extends Node3D
## vitrin.tscn -- out=<jpg> ad=Kagni_0_k0,… [en=sütun] [glb=res://…] : parçalar düz zeminde, 18B ışığında
const H := preload("res://scripts/world/ist/halic3d.gd")
func _ready() -> void:
	var A := {}
	for a in OS.get_cmdline_user_args():
		A[a.get_slice("=", 0)] = a.trim_prefix(a.get_slice("=", 0) + "=")
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	add_child(we)
	var g := DirectionalLight3D.new()
	add_child(g)
	H.isik(we, g)
	H._malzeme_isik(g)
	var ag := {}
	for yol: String in String(A.get("glb", H.R + "ordu/esya.glb")).split(","):
		if yol.contains("/ordu/"):
			H.P._ac(yol.get_file().get_basename(), "kumas" if yol.contains("cadir") else "esya")
			ag.merge(H.P._ag)
		else:
			ag.merge(H._glb(yol))
	var en := int(A.get("en", "6"))
	var ara := float(A.get("ara", "3"))
	var L: PackedStringArray = String(A["ad"]).split(",") if A.has("ad") else PackedStringArray(ag.keys())
	for i in L.size():
		var mi := MeshInstance3D.new()
		mi.mesh = ag.get(L[i])
		mi.position = Vector3((i % en - (en - 1) * 0.5) * ara, 0, (i / en) * ara)
		mi.rotation.y = 0.5
		add_child(mi)
		print("VITRIN ", i, " ", L[i], " ", mi.mesh.get_aabb().size if mi.mesh else null)
	var pl := MeshInstance3D.new()
	pl.mesh = PlaneMesh.new()
	(pl.mesh as PlaneMesh).size = Vector2(80, 80)
	pl.material_override = Props.mat(Color("8a8272"))
	add_child(pl)
	var c := Camera3D.new()
	c.fov = float(A.get("fov", "40"))
	add_child(c)
	var sat := ceili(float(L.size()) / en)
	var oz := maxf(en * ara * 0.62, sat * ara) * 1.1
	c.look_at_from_position(Vector3(0, oz * 0.6, -oz), Vector3(0, 0.3, (sat - 1) * ara * 0.5), Vector3.UP)
	c.make_current()
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(A["out"], 0.92)
	get_tree().quit()
