extends RefCounted
static func uygula(g, h, we, c) -> void:
	var MM = load("res://scripts/level/mekan_model.gd")
	var GM = load("res://scripts/level/garaj_model.gd")
	var P: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/root/is/lab/p.json"))
	var e: Environment = we.environment
	if not e.has_meta("kendi_tonu"):
		e.set_meta("kendi_tonu", true)
	e.tonemap_mode = int(P.get("ton", 4))
	e.tonemap_exposure = P.get("poz", 1.0)
	e.tonemap_white = P.get("beyaz", 8.0)
	e.adjustment_enabled = true
	e.adjustment_contrast = P.get("kontrast", 1.12)
	e.adjustment_saturation = P.get("doygun", 1.1)
	e.adjustment_brightness = P.get("parlak", 1.0)
	e.adjustment_color_correction = null
	e.glow_enabled = true
	e.glow_intensity = P.get("glow", 0.5)
	e.glow_bloom = P.get("bloom", 0.0)
	e.glow_hdr_threshold = P.get("esik", 1.0)
	e.glow_blend_mode = int(P.get("glowkip", 0))
	for i in 7: e.set_glow_level(i, float(P.get("gl", [0, 0.4, 0.8, 1.0, 0.8, 0.5, 0])[i]))
	e.ambient_light_energy = P.get("ortam", 0.3)
	MM.tazele(e)
	for mi in g.find_children("*", "MeshInstance3D", true, false):
		var m = mi.material_override
		if m is ShaderMaterial:
			var ad := String(mi.name).trim_prefix("M_")
			if ad.begins_with("Kanat"): ad = "kepenk"
			var d: Dictionary = {}
			d.merge(P.get("hepsi", {}) if m.get_shader_parameter("is3") != null else {}, true)
			d.merge(P.get(ad, {}), true)
			for k in d:
				var v = d[k]
				if v is Array: v = Vector3(v[0], v[1], v[2])
				m.set_shader_parameter(k, v)
