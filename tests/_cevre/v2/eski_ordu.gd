extends RefCounted
## P7 kıyası: ordugâh uzak ağının 25 Aralık öncesi pişirmesi

## host altındaki görünür ağları (MeshInstance3D ve MultiMesh örnekleri) st'ye köşe renkli üçgen olarak ekler
static func pisir(n: Node, xf: Transform3D, st: SurfaceTool) -> int:
	var cnt := 0
	for c in n.get_children():
		LoadingScreen.nabiz("ordugah")
		if c is Node3D and not (c as Node3D).visible:
			continue
		var cx := xf * ((c as Node3D).transform if c is Node3D else Transform3D.IDENTITY)
		if c is GeometryInstance3D and _parlak((c as GeometryInstance3D).material_override):
			continue
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var mi := c as MeshInstance3D
			if _parlak(mi.get_active_material(0)):
				continue
			for si in mi.mesh.get_surface_count():
				cnt += _ekle(st, mi.mesh, si, cx, _renk(mi.get_active_material(si)), false)
		elif c is MultiMeshInstance3D and (c as MultiMeshInstance3D).multimesh != null:
			var mm := (c as MultiMeshInstance3D).multimesh
			if mm.mesh == null:
				continue
			var mcol := _renk((c as MultiMeshInstance3D).material_override if (c as MultiMeshInstance3D).material_override else mm.mesh.surface_get_material(0))
			for k in mm.instance_count:
				var ic := mm.get_instance_color(k) if mm.use_colors else Color.WHITE
				for si in mm.mesh.get_surface_count():
					cnt += _ekle(st, mm.mesh, si, cx * mm.get_instance_transform(k), mcol * ic, true)
		if c is Node3D and not (c is GeometryInstance3D):
			cnt += pisir(c, cx, st)
	return cnt


## alev, ışık, saydam: pişmiş uzak ağa girmez
static func _parlak(m: Material) -> bool:
	if m is ShaderMaterial:
		return true
	if m is BaseMaterial3D:
		var bm := m as BaseMaterial3D
		return (bm.emission_enabled and bm.emission_energy_multiplier > 0.5) or (bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and bm.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR)
	return false


static func _renk(m: Material) -> Color:
	if m is BaseMaterial3D:
		var bm := m as BaseMaterial3D
		if bm.vertex_color_use_as_albedo:
			return Color.WHITE
		return bm.albedo_color * World1453._avg(bm.albedo_texture)
	return Color(0.8, 0.75, 0.65)


static func _ekle(st: SurfaceTool, m: Mesh, si: int, xf: Transform3D, col: Color, _mm: bool) -> int:
	var arr := m.surface_get_arrays(si)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns = arr[Mesh.ARRAY_NORMAL]
	var cs = arr[Mesh.ARRAY_COLOR]
	var ia = arr[Mesh.ARRAY_INDEX]
	var idx: PackedInt32Array = ia if ia is PackedInt32Array else PackedInt32Array()
	var cnt := idx.size() if idx.size() > 0 else vs.size()
	var nb := xf.basis.inverse().transposed()
	var hasn: bool = ns is PackedVector3Array and (ns as PackedVector3Array).size() == vs.size()
	var hasc: bool = cs is PackedColorArray and (cs as PackedColorArray).size() == vs.size()
	for k in cnt:
		if (k & 4095) == 0:
			LoadingScreen.nabiz("ordugah_ekle")
		var i: int = idx[k] if idx.size() > 0 else k
		var c := col
		if hasc:
			c = col * (cs as PackedColorArray)[i]
		st.set_color(Color(c.r, c.g, c.b, 1.0))
		st.set_normal((nb * ((ns as PackedVector3Array)[i] if hasn else Vector3.UP)).normalized())
		st.add_vertex(xf * vs[i])
	return cnt / 3


