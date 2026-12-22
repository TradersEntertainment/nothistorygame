extends RefCounted
## DENEME: Blender'da kodla modellenmiş garaj (devir/blender/garaj). Eski ilkel görünüş gizlenir, çarpışma aynı kalır.
static var ACIK := OS.get_environment("CEVRE3D") == "1"
const KOK := "/root/is/blender/garaj/out/"
const GI_GUC := 2.4

static func _yukle(ad: String) -> Node3D:
	return yukle_yol(KOK + ad + ".glb", KOK + ad + "_gi.exr")


static func yukle_yol(yol: String, gi := "") -> Node3D:
	var d := GLTFDocument.new()
	var st := GLTFState.new()
	if not FileAccess.file_exists(yol) or d.append_from_file(yol, st) != OK:
		push_error("model yok: " + yol)
		return null
	var n := d.generate_scene(st) as Node3D
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m == null:
				continue
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			for p in ["albedo_texture", "normal_texture", "roughness_texture", "metallic_texture"]:
				m.set(p, _mip(m.get(p)))
			if m.roughness_texture != null:
				m.ao_enabled = true
				m.ao_texture = m.roughness_texture
				m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
				m.ao_light_affect = 0.35
			if gi != "" and m.albedo_texture != null and FileAccess.file_exists(gi) and not m.emission_enabled:
				var im := Image.load_from_file(gi)
				im.convert(Image.FORMAT_RGBH)
				im.generate_mipmaps()
				m.emission_enabled = true
				m.emission = Color.BLACK
				m.emission_texture = ImageTexture.create_from_image(im)
				m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
				m.emission_energy_multiplier = float(OS.get_environment("GI")) if OS.has_environment("GI") else GI_GUC
	return n


static var _mt := {}
static func _mip(t: Texture2D) -> Texture2D:
	if t == null:
		return null
	if not _mt.has(t):
		var im := t.get_image()
		if not im.has_mipmaps():
			im.generate_mipmaps()
		_mt[t] = ImageTexture.create_from_image(im)
	return _mt[t]


static func _gizle(n: Node, kalan: Array) -> void:
	for c in n.get_children():
		if c in kalan:
			continue
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = c.get_child_count() > 0 and false
		_gizle(c, kalan)


static func giydir(g: Garage) -> void:
	var kalan: Array = [g.fluoro_tube, g.frame_inner, g._core, g._beacon_ball] + g._needles
	for n in g.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.material_override is ShaderMaterial or mi.has_meta("kalsin"):
			kalan.append(mi)
	var pano := g.get_meta("alet_panosu", null) as Node
	if pano:
		kalan.append(pano)
	_gizle(g, kalan)
	for ad in ["zemin", "duvar", "duvar_sag", "tavan", "esya_sol", "esya_sag", "makine"] + ([] if g.outside else ["duvar_on_kapali"]):
		var m := _yukle(ad)
		if m:
			m.name = "M_" + ad
			g.add_child(m)
			if ad == "duvar_sag":
				Mirror.hide_from_reflection(m)
	for i in 3:
		var h := _yukle("halka%d" % i)
		if h:
			g.rings[i].add_child(h)
	var k := _yukle("kol")
	if k:
		g.lever.add_child(k)
	for i in (2 if g.outside else 6):
		var kn := _yukle("kapi") if i == 0 else g.get_node("Kanat0").duplicate() as Node3D
		kn.name = "Kanat%d" % i
		kn.position = Vector3(0, (1.88 if g.outside else 0.25) + i * 0.36, Garage.D / 2 - 0.02)
		g.add_child(kn)
	for l in g.find_children("*", "Label3D", true, false):
		if (l as Label3D).text in ["1453?", "t = ?", "E = mc² (?)"]:
			(l as Label3D).position.x += 0.035
			(l as Label3D).pixel_size *= 0.55
	for l in g.find_children("*", "WorldEnvironment", true, false):
		var e := (l as WorldEnvironment).environment
		e.ambient_light_energy = float(OS.get_environment("ORTAM")) if OS.has_environment("ORTAM") else 0.27
		e.ambient_light_color = Color("8a8c98")
		var pn := KOK + "yansima.exr"
		if FileAccess.file_exists(pn):
			var im := Image.load_from_file(pn)
			im.convert(Image.FORMAT_RGBH)
			var ps := PanoramaSkyMaterial.new()
			ps.panorama = ImageTexture.create_from_image(im)
			var sk := Sky.new()
			sk.sky_material = ps
			sk.radiance_size = Sky.RADIANCE_SIZE_256
			e.sky = sk
			e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
