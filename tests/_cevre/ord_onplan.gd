extends Node3D
func _ready() -> void:
	printerr("OP basladi %d ms" % Time.get_ticks_msec())
	var gy := func(x: float, z: float) -> float: return 0.1 * sin(x * 0.3) + 0.05 * z * 0.1
	var on := load("res://scripts/level/on_plan.gd")
	var t := Time.get_ticks_msec()
	var say := func(ad: String, n: Node) -> void:
		var tri := 0
		var bb := AABB()
		var ilk := true
		for c in n.find_children("*", "MeshInstance3D", true, false):
			var m := c as MeshInstance3D
			if m.mesh:
				for s in m.mesh.get_surface_count():
					var a: Array = m.mesh.surface_get_arrays(s)
					var ix = a[Mesh.ARRAY_INDEX]
					tri += (ix.size() if ix != null and ix.size() > 0 else a[Mesh.ARRAY_VERTEX].size()) / 3
				var b: AABB = m.global_transform * m.get_aabb()
				bb = b if ilk else bb.merge(b)
				ilk = false
		printerr("OP %s ms=%d tri=%d dugum=%d aabb=%s" % [ad, Time.get_ticks_msec() - t, tri, n.find_children("*", "", true, false).size(), bb])
		t = Time.get_ticks_msec()
	var h := Node3D.new()
	add_child(h)
	on.patika(h, [Vector2(0, 0), Vector2(3, 6), Vector2(1, 14)], gy, 3)
	say.call("patika", h)
	say.call("mola", on.mola(self, Vector2(5, 0), 0.4, gy, 5, 2))
	say.call("cadir", on.cadir_yeri(self, Vector2(10, 0), 0.4, gy, 3))
	say.call("yuk", on.yuk(self, Vector2(15, 0), 0.4, gy, 4))
	say.call("yuk2", on.yuk(self, Vector2(15, 5), 0.4, gy, 9))
	var k := Node3D.new()
	add_child(k)
	load("res://scripts/level/mutfak.gd").ates_basi(k, Vector3(0, 0, 20), PI * 0.5, 5, 3, Callable())
	say.call("ates_basi", k)
	k = Node3D.new()
	add_child(k)
	load("res://scripts/level/sini.gd").kur(k, Vector3.ZERO)
	say.call("sini", k)
	k = Node3D.new()
	add_child(k)
	load("res://scripts/level/mutfak.gd").tabela(k, Vector3(0, 0.52, 0), "MUTFAK", 90.0, 2.5)
	say.call("tabela", k)
	k = Node3D.new()
	add_child(k)
	load("res://scripts/level/kutuk.gd").kur(k, [[Vector3(-0.7, 0.2, 0), Vector3(0.7, 0.2, 0), 0.165], [Vector3(2, 0, 0), Vector3(2, 0.5, 0), 0.24]], 3)
	_yon(k, "kutuk")
	k = Node3D.new()
	add_child(k)
	load("res://scripts/level/sini.gd").kur(k, Vector3.ZERO)
	_yon(k, "sini")
	k = Node3D.new()
	add_child(k)
	load("res://scripts/level/yatak.gd").kur(k, Vector3.ZERO, 0.0, Vector2(0.85, 1.5))
	_yon(k, "yatak")
	say.call("yatak", k)
	k = Node3D.new()
	add_child(k)
	load("res://scripts/level/rahle.gd").kur(k, Vector3.ZERO, 0.0, 0.72)
	_yon(k, "rahle")
	say.call("rahle", k)
	load("res://scripts/level/rahle.gd")._sayfa_mat().albedo_texture.get_image().save_png("C:/oyun/kare/ajan/ordugah/t_sayfa.png")
	(load("res://scripts/level/yatak.gd")._mats as Array).map(func(m: Variant) -> void:
		if m != null:
			(m as StandardMaterial3D).albedo_texture.get_image().save_png("C:/oyun/kare/ajan/ordugah/t_yatak.png"))
	load("res://scripts/level/kutuk.gd").kabuk().albedo_texture.get_image().save_png("C:/oyun/kare/ajan/ordugah/t_kabuk.png")
	load("res://scripts/level/kutuk.gd").kabuk().normal_texture.get_image().save_png("C:/oyun/kare/ajan/ordugah/t_kabukn.png")
	load("res://scripts/level/sini.gd").malzeme().normal_texture.get_image().save_png("C:/oyun/kare/ajan/ordugah/t_sinin.png")
	get_tree().quit()


## Yüzü dışarı bakan üçgen oranı ve köşe normali uyumu
func _yon(n: Node, ad: String) -> void:
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var m := (c as MeshInstance3D).mesh
		for s in m.get_surface_count():
			var a: Array = m.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var ix = a[Mesh.ARRAY_INDEX]
			if ix == null or ix.size() == 0 or nn.is_empty():
				continue
			var iyi := 0
			var yuk := 0
			for t in ix.size() / 3:
				var g := (v[ix[t * 3 + 2]] - v[ix[t * 3]]).cross(v[ix[t * 3 + 1]] - v[ix[t * 3]])
				if g.dot(nn[ix[t * 3]] + nn[ix[t * 3 + 1]] + nn[ix[t * 3 + 2]]) >= 0.0:
					iyi += 1
				if g.y > 0.0:
					yuk += 1
			printerr("YON %s %s yuzey%d uyum=%.2f yukari=%.2f tri=%d" % [ad, c.name, s, iyi / (ix.size() / 3.0), yuk / (ix.size() / 3.0), ix.size() / 3])
