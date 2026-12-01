extends Node
## G27 kalibrasyon aracı: eşya/silah GLB'sinin uzun ekseni boyunca dilim profili (dilim başına köşe sayısı, kesitin
## eksenden en büyük yarıçapı ve kesit merkezi). Kabza (dar, balçak ile topuz arası), namlu ve uç bulmak için.
## godot --headless --path . res://tests/_model/silah_profil.tscn -- adlar=silah_kilic,silah_mizrak [dilim=40]
## Satır: PROFIL ad eksen=<x|y|z> boy=<birim> ; DILIM ad i t=<-0.5..0.5> n=.. r=.. merkez=(..)
func _ready() -> void:
	var adlar: Array = []
	var dilim := 40
	for a in OS.get_cmdline_user_args():
		if a.begins_with("adlar="):
			adlar = Array(a.substr(6).split(","))
		elif a.begins_with("dilim="):
			dilim = int(a.substr(6))
	for ad in adlar:
		var yol := "res://assets/models/g/silah/%s.glb" % ad
		if not ResourceLoader.exists(yol):
			yol = "res://assets/models/g/esya/%s.glb" % ad
		var n := (load(yol) as PackedScene).instantiate() as Node3D
		add_child(n)
		var pts := PackedVector3Array()
		for c in n.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			var xf := n.global_transform.affine_inverse() * mi.global_transform
			for si in mi.mesh.get_surface_count():
				for v: Vector3 in mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
					pts.append(xf * v)
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for p in pts:
			lo = lo.min(p)
			hi = hi.max(p)
		var size := hi - lo
		var e := 0 if size.x >= size.y and size.x >= size.z else (1 if size.y >= size.z else 2)
		print("PROFIL %s eksen=%s boy=%.3f kutu=%s..%s" % [ad, "xyz"[e], size[e], str(lo.snapped(Vector3.ONE * 0.001)), str(hi.snapped(Vector3.ONE * 0.001))])
		var say: Array = []
		var top: Array = []
		for i in dilim:
			say.append(0)
			top.append(Vector3.ZERO)
		for p in pts:
			var i := clampi(int((p[e] - lo[e]) / size[e] * dilim), 0, dilim - 1)
			say[i] += 1
			top[i] += p
		for i in dilim:
			var m: Vector3 = top[i] / maxf(say[i], 1)
			var r := 0.0
			var ra := Vector2.ZERO
			for p in pts:
				if clampi(int((p[e] - lo[e]) / size[e] * dilim), 0, dilim - 1) == i:
					var d := p - m
					d[e] = 0.0
					r = maxf(r, d.length())
			print("DILIM %s %02d t=%+.3f n=%d r=%.3f merkez=%s" % [ad, i, lo[e] + (i + 0.5) / dilim * size[e], say[i], r, str(m.snapped(Vector3.ONE * 0.001))])
		n.queue_free()
	get_tree().quit()
