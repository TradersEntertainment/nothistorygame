extends RefCounted
## BAYRAK DALGASI: donuk bayrak modelini rüzgârda dalgalandırır. Sırık modelin y ekseninde, kumaş +x yönünde olmalı.
##   const BayrakDalga := preload("res://scripts/level/bayrak_dalga.gd")
##   BayrakDalga.kur(bayrak)                                  # bayrak: modelin kökü ya da onu taşıyan düğüm
##   BayrakDalga.kur(bayrak, {"genlik": 0.10, "hiz": 7.0})    # sert rüzgâr
## Ayar: direk (m, sırık payı) · boy (m, kumaş; verilmezse ağın kutusundan) · genlik (m) · hiz

const GOLGE := preload("res://scripts/level/bayrak_dalga.gdshader")


static func kur(kok: Node, ayar := {}) -> void:
	if kok == null:
		return
	var liste := kok.find_children("*", "MeshInstance3D", true, false)
	if kok is MeshInstance3D:
		liste.append(kok)
	for g: MeshInstance3D in liste:
		if g.mesh == null:
			continue
		var direk := float(ayar.get("direk", 0.03))
		for i in g.mesh.get_surface_count():
			var e := g.get_active_material(i) as BaseMaterial3D
			if e == null:
				continue
			var m := ShaderMaterial.new()
			m.shader = GOLGE
			m.set_shader_parameter("doku", e.albedo_texture)
			m.set_shader_parameter("renk", e.albedo_color)
			m.set_shader_parameter("puruz", e.roughness)
			m.set_shader_parameter("direk", direk)
			m.set_shader_parameter("boy", float(ayar.get("boy", maxf(0.1, g.mesh.get_aabb().end.x - direk))))
			m.set_shader_parameter("genlik", float(ayar.get("genlik", 0.06)))
			m.set_shader_parameter("hiz", float(ayar.get("hiz", 5.0)))
			if g.material_override != null:
				g.material_override = m
				break
			g.set_surface_override_material(i, m)
		g.extra_cull_margin = maxf(g.extra_cull_margin, 0.3)
