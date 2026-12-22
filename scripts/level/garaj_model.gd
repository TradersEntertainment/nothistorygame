extends RefCounted
## DENEME: Blender'da kodla modellenmiş garaj (devir/blender/garaj). Eski ilkel görünüş gizlenir, çarpışma aynı kalır.
static var ACIK := OS.get_environment("CEVRE3D") == "1"
const MM := preload("res://scripts/level/mekan_model.gd")
const GI_GUC := 2.4


static func _yukle(ad: String) -> Node3D:
	return MM.sahne("garaj", ad, MM.malzeme("garaj", ad, float(OS.get_environment("GI")) if OS.has_environment("GI") else GI_GUC))


static func _gizle(n: Node, kalan: Array) -> void:
	for c in n.get_children():
		if c in kalan:
			continue
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = c.get_child_count() > 0 and false
		_gizle(c, kalan)


static func giydir(g: Garage) -> void:
	preload("res://scripts/npc/kisi_isik.gd").mekan(g, 0.74)
	var kalan: Array = [g.fluoro_tube, g.frame_inner, g._core, g._beacon_ball] + g._needles
	for n in g.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.material_override is ShaderMaterial or mi.has_meta("kalsin"):
			kalan.append(mi)
	var pano := g.get_meta("alet_panosu", null) as Node
	if pano:
		kalan.append(pano)
	_gizle(g, kalan)
	for ad in ["zemin", "duvar", "duvar_sag", "tavan", "esya_sol", "esya_sag", "makine"] + (["duvar_on_acik"] if g.outside else ["duvar_on_kapali"]):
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
	for i in (3 if g.outside else 7):
		var kn := _yukle("kapi") if i == 0 else g.get_node("Kanat0").duplicate() as Node3D
		kn.name = "Kanat%d" % i
		kn.position = Vector3(0, (1.875 if g.outside else 0.25) + i * 0.345, Garage.D / 2 - 0.02)
		if i == 0:      # sac tek yüzlü: sokaktan da görünsün
			for mi: MeshInstance3D in kn.find_children("*", "MeshInstance3D", true, false):
				if mi.material_override is BaseMaterial3D:
					(mi.material_override as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
		g.add_child(kn)
	for l in g.find_children("*", "Label3D", true, false):
		if (l as Label3D).text in ["1453?", "t = ?", "E = mc² (?)"]:
			(l as Label3D).position.x += 0.035
			(l as Label3D).pixel_size *= 0.55
	# Yerdeki kişi gölgesi tırtıklıydı: tek gölgeli lamba bütün gölge atlası çeyreğini alır, küp eşlem + yumuşak kenar
	g.fluoro_light.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
	g.fluoro_light.shadow_blur = 1.6
	g.get_viewport().positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
	# Toz zerresi yakında altıgen parça gibi görünüyordu: yumuşak nokta, kameranın dibinde söner
	for p in g.find_children("*", "CPUParticles3D", true, false):
		if (p as CPUParticles3D).amount == 140:
			var q := QuadMesh.new()
			q.size = Vector2(0.011, 0.011)
			var tm := Vfx._soft_mat(Color(1.0, 0.95, 0.85, 0.5))
			tm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
			tm.distance_fade_min_distance = 0.7
			tm.distance_fade_max_distance = 1.6
			q.material = tm
			(p as CPUParticles3D).mesh = q
	for l in g.find_children("*", "WorldEnvironment", true, false):
		var e := (l as WorldEnvironment).environment
		e.ambient_light_energy = float(OS.get_environment("ORTAM")) if OS.has_environment("ORTAM") else 0.27
		e.ambient_light_color = Color("8a8c98")
		var pn := MM.KOK + "garaj/yansima.exr"
		if ResourceLoader.exists(pn):
			var ps := PanoramaSkyMaterial.new()
			ps.panorama = load(pn)
			var sk := Sky.new()
			sk.sky_material = ps
			sk.radiance_size = Sky.RADIANCE_SIZE_256
			e.sky = sk
			e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
