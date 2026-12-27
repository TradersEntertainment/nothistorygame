extends RefCounted
## P7 kıyası: yeni ordugâh uzak ağı
const HIZLI := preload("res://scripts/world/ist/hizli_pisir.gd")

## host altındaki görünür ağları (MeshInstance3D ve MultiMesh örnekleri) st'ye köşe renkli üçgen olarak ekler
static func pisir(n: Node, xf: Transform3D, kap: HIZLI, onb: Dictionary) -> int:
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
			var nb := cx.basis.inverse().transposed()
			for si in mi.mesh.get_surface_count():
				cnt += kap.ekle(HIZLI.acik(mi.mesh, si, onb), cx, nb, _renk(mi.get_active_material(si)), true) / 3
		elif c is MultiMeshInstance3D and (c as MultiMeshInstance3D).multimesh != null:
			var mm := (c as MultiMeshInstance3D).multimesh
			if mm.mesh == null:
				continue
			var mcol := _renk((c as MultiMeshInstance3D).material_override if (c as MultiMeshInstance3D).material_override else mm.mesh.surface_get_material(0))
			for k in mm.instance_count:
				var ic := mm.get_instance_color(k) if mm.use_colors else Color.WHITE
				var ox := cx * mm.get_instance_transform(k)
				var nb := ox.basis.inverse().transposed()
				for si in mm.mesh.get_surface_count():
					cnt += kap.ekle(HIZLI.acik(mm.mesh, si, onb), ox, nb, mcol * ic, true) / 3
		if c is Node3D and not (c is GeometryInstance3D):
			cnt += pisir(c, cx, kap, onb)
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
