extends Node
## Omuz yükü kesitinin eski/yeni eşitliği ve süresi (GDeri._ortak_ucgen + _kesit): bassiz.sh res://tests/_cevre/ortakyuk_dene.tscn

const GD := preload("res://scripts/npc/g_deri.gd")


func _ready() -> void:
	var aglar: Array[Mesh] = []
	for boy: Vector3 in [Vector3(0.09, 0.09, 4.0), Vector3(0.4, 0.08, 3.0), Vector3(0.05, 0.05, 2.0)]:
		var b := BoxMesh.new()
		b.size = boy
		b.subdivide_depth = 12
		aglar.append(b)
	var c := CylinderMesh.new()
	c.top_radius = 0.04
	c.bottom_radius = 0.05
	c.height = 5.0
	aglar.append(c)
	var pl := PlaneMesh.new()
	pl.size = Vector2(60, 60)
	pl.subdivide_width = 98
	pl.subdivide_depth = 98
	aglar.append(pl)
	var sp := SphereMesh.new()
	sp.radius = 1.4
	aglar.append(sp)
	# gerçek eşya modelleri
	for yol: String in OS.get_environment("ORY_GLB").split(";", false):
		if ResourceLoader.exists(yol):
			for mi: MeshInstance3D in (load(yol) as PackedScene).instantiate().find_children("*", "MeshInstance3D", true, false):
				aglar.append(mi.mesh)
	var r := RandomNumberGenerator.new()
	r.seed = 28
	var fark := 0
	var dolu := 0
	var te := 0
	var ty := 0
	var n := 0
	for m in aglar:
		var yz := m.get_faces()
		if yz.size() > 60000:
			print("ORY atlandi ", yz.size())
			continue
		for i in 60:
			var B := Basis.from_euler(Vector3(r.randf_range(-0.5, 0.5), r.randf_range(-3.1, 3.1) if i % 2 else r.randf_range(-0.3, 0.3), r.randf_range(-0.4, 0.4)))
			if m is CylinderMesh:
				B = B * Basis(Vector3.RIGHT, PI * 0.5)
			var M := Transform3D(B.scaled(Vector3.ONE * r.randf_range(0.7, 1.3)), Vector3(r.randf_range(-0.1, 0.3), r.randf_range(-0.2, 0.3), r.randf_range(-0.8, 0.8)))
			for yassi: bool in [false, true]:
				var t := Time.get_ticks_usec()
				var e: Array = []
				for z0: float in [0.27, 0.34, 0.2, 0.42, 0.12]:
					e.append(GD._kesit(yz, M, z0, yassi))
				te += Time.get_ticks_usec() - t
				t = Time.get_ticks_usec()
				var y: Array = []
				var yk := GD._ortak_ucgen(m, M)
				for z0: float in [0.27, 0.34, 0.2, 0.42, 0.12]:
					y.append(GD._kesit(yk, Transform3D.IDENTITY, z0, yassi))
				ty += Time.get_ticks_usec() - t
				n += 1
				for k in 5:
					dolu += int((e[k] as Rect2).size != Vector2.ZERO)
					fark += int(e[k] != y[k])
	print("ORY ag=%d deneme=%d dolu_kesit=%d FARK=%d eski %.2f ms yeni %.2f ms" % [aglar.size(), n, dolu, fark, te / 1000.0 / n, ty / 1000.0 / n])
	print("AUTOTEST PASS" if fark == 0 and dolu > 50 else "AUTOTEST FAIL")
	get_tree().quit()
