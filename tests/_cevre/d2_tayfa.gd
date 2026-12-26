extends Node3D
## 39o'nun yolları: tayfanın her kapıya kaç saniyede vardığı, doğuş yerlerinin zemini, itişme ve taşıma noktaları (başsız)
const B := preload("res://scripts/chapter39o.gd")


func _ready() -> void:
	var c := Petrion.new()
	add_child(c)
	for i in 60:
		await get_tree().physics_frame
	for p: Vector3 in [B.UZAK_UC, B.DENIZ_UC, B.UZAK_UC + Vector3(0.6, 0.1, 0), B.UZAK_UC + Vector3(-0.5, 0.25, -0.9), Vector3(1.1, 0, 7.7), Vector3(1.1, 0, 6.8), Vector3(1.7, 0, -67.0), Vector3(2.7, 0, -69.9), Vector3(1.7, 0, -69.9)]:
		print("D2 ZEMIN ", p, " y=", Unclip.floor_y(self, p, 1.2, 1.8))
	for idx: int in Petrion.LISTED:
		var d := c.door_pos(idx)
		var g := d + Vector3(-signf(d.x) * 0.6, 0, 0)
		for uc: Vector3 in [B.UZAK_UC, Vector3(1.1, 0, 7.7)]:
			var u := 0.0
			var a := uc
			for q: Vector3 in c.street_path(uc, g):
				u += Vector2(q.x - a.x, q.z - a.z).length()
				a = q
			print("D2 KAPI %d z=%.0f uc=%.0f yol=%.0f m sure=%.1f sn" % [idx, d.z, uc.z, u, u / 3.6])
	for p: Vector3 in [Vector3(-2.75, 0, -47.75), Vector3(-2.75, 0, -44.25), Vector3(-3.55, 0, -44.05), Vector3(-1.2, 0, -38.7), Vector3(-1.7, 0, -31.4), Vector3(0.9, 0, -13.0), Vector3(-0.5, 0, -14.4), Vector3(0.8, 0, -5.0), Vector3(-1.4, 0, -31.0), c.guard_spot(4)]:
		print("D2 YER ", p, " dolu=", RectNav.inside(p, c.nav, 0.3), " zemin=", Unclip.floor_y(self, p, 1.2, 1.8))
	var say := 0
	for m in c.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (m as MultiMeshInstance3D).multimesh
		if mm and mm.mesh is CylinderMesh and absf((mm.mesh as CylinderMesh).height - 4.02) < 0.02:
			say += 1
			var xs: Array = m.get_meta("xforms", [])
			var ev := xs.filter(func(t: Transform3D) -> bool: return t.origin.x < 0.0 and absf(t.origin.z + 34.0) < 4.0)
			print("D2 KIREMIT ornek=", mm.instance_count, " yanan ev=", ev.size())
	for k in c.get_children():
		var mi := k as MeshInstance3D
		if mi and absf(mi.position.z + 34.0) < 0.3 and mi.position.x < -4.5 and mi.position.y > 6.7 and mi.position.y < 7.3:
			print("D2 CATI ", mi.name, " ", mi.position, " ", mi.mesh.get_class())
		if mi and mi.position.distance_to(Vector3(-4.6, 4.1, -36)) < 0.06:
			print("D2 DIREK ", mi.position)
	get_tree().quit()
