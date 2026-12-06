extends Node
## G30b: boyunduruk GLB'sinin ağ dağılımı (model birimi): z dilimlerinde y aralığı, koyu (zincir) üçgenler.
## godot --headless --path . res://tests/_hayvan30b/yoke_probe.tscn

func _ready() -> void:
	var ps := load("res://assets/models/g/edirne/edirne_okuz_boyunduruk.glb") as PackedScene
	var inst := ps.instantiate() as Node3D
	for c in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var xf := HayvanModel.zincir_xf(mi, inst)
		print("MI ", mi.name, " surf=", mi.mesh.get_surface_count(), " xf=", xf, " aabb=", mi.get_aabb())
		var arr := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var mat := mi.get_active_material(0) as BaseMaterial3D
		var im: Image = mat.albedo_texture.get_image().duplicate() if mat and mat.albedo_texture else null
		if im and im.is_compressed():
			im.decompress()
		print("V=", v.size(), " T=", ix.size() / 3)
		# z dilimleri
		for zi in 20:
			var z0 := -0.5 + zi * 0.05
			var ylo := INF
			var yhi := -INF
			var n := 0
			var dark := 0
			for t in range(0, ix.size(), 3):
				var cc := (xf * v[ix[t]] + xf * v[ix[t + 1]] + xf * v[ix[t + 2]]) / 3.0
				if cc.z < z0 or cc.z >= z0 + 0.05:
					continue
				n += 1
				ylo = minf(ylo, cc.y)
				yhi = maxf(yhi, cc.y)
				if im:
					var u: Vector2 = uv[ix[t]]
					var px := im.get_pixel(clampi(int(fposmod(u.x, 1.0) * im.get_width()), 0, im.get_width() - 1), clampi(int(fposmod(u.y, 1.0) * im.get_height()), 0, im.get_height() - 1))
					if px.get_luminance() < 0.2 and px.s < 0.35:
						dark += 1
			print("Z %.2f..%.2f n=%d y=%.3f..%.3f koyu=%d" % [z0, z0 + 0.05, n, ylo, yhi, dark])
		# y dilimleri merkezde (|z| < 0.08)
		for yi in 14:
			var y0 := -0.32 + yi * 0.05
			var n := 0
			var zlo := INF
			var zhi := -INF
			for t in range(0, ix.size(), 3):
				var cc := (xf * v[ix[t]] + xf * v[ix[t + 1]] + xf * v[ix[t + 2]]) / 3.0
				if cc.y < y0 or cc.y >= y0 + 0.05 or absf(cc.z) > 0.12:
					continue
				n += 1
				zlo = minf(zlo, cc.z)
				zhi = maxf(zhi, cc.z)
			print("YMERKEZ %.2f..%.2f n=%d z=%.3f..%.3f" % [y0, y0 + 0.05, n, zlo, zhi])
		# yanlarda (|z| > 0.12) y dilimleri
		for yi in 14:
			var y0 := -0.32 + yi * 0.05
			var n := 0
			var zlo := INF
			var zhi := -INF
			var xlo := INF
			var xhi := -INF
			for t in range(0, ix.size(), 3):
				var cc := (xf * v[ix[t]] + xf * v[ix[t + 1]] + xf * v[ix[t + 2]]) / 3.0
				if cc.y < y0 or cc.y >= y0 + 0.05 or cc.z < 0.12:
					continue
				n += 1
				zlo = minf(zlo, cc.z)
				zhi = maxf(zhi, cc.z)
				xlo = minf(xlo, cc.x)
				xhi = maxf(xhi, cc.x)
			print("YSAG %.2f..%.2f n=%d z=%.3f..%.3f x=%.3f..%.3f" % [y0, y0 + 0.05, n, zlo, zhi, xlo, xhi])
	inst.free()
	get_tree().quit()
