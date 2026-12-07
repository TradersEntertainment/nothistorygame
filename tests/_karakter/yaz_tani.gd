extends Node3D
## Yazan şehzade tanısı: dört yandan + üstten kare; etek içi (arka yüz) eflatun astar ile hangi kara bölge arka yüz.
## Ayrıca elleri, defteri, kalem ucunu basar.
var kok: Node3D
var kam: Camera3D
const CIKTI := "/root/is/m17/yaz/"

func _ready() -> void:
	calistir.call_deferred()

func _cek(ad: String) -> void:
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(CIKTI + ad + ".png")

func _astar(p: Node3D, renk: Color) -> void:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_front;\nuniform vec4 r : source_color;\nvoid fragment(){ ALBEDO = r.rgb; }\n"
	for m in p.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi.has_meta("gderi") or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var a := mi.get_active_material(i)
			if a is BaseMaterial3D:
				var d := (a as BaseMaterial3D).duplicate() as BaseMaterial3D
				d.cull_mode = BaseMaterial3D.CULL_BACK
				var s := ShaderMaterial.new()
				s.shader = sh
				s.set_shader_parameter("r", renk)
				s.next_pass = d.next_pass
				d.next_pass = s
				mi.set_surface_override_material(i, d)

func calistir() -> void:
	await get_tree().process_frame
	GameState.autotest = true
	kok = Node3D.new()
	add_child(kok)
	KumOva.kur(kok)
	var p := Person.new({"face": "fatih", "child": true, "coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "turban",
		"robe": Color("c8323a"), "hair": Color("2a1e14"), "skin": Color("e0b08a")})
	p.set_meta("spk", "SPK_SEHZADE")
	p.set_meta("okuma_kitabi", "kirmizi")
	kok.add_child(p)
	p.position = Vector3.ZERO
	var etk := OS.get_environment("YAZ_ETK")
	if etk == "":
		etk = "write"
	for i in 30:
		await get_tree().process_frame
	p.set_activity("sit_ground")
	for i in 30:
		await get_tree().process_frame
	p.set_activity(etk)
	kam = Camera3D.new()
	kam.fov = 40.0
	kok.add_child(kam)
	for i in 90:
		await get_tree().process_frame
	var g = p.get_node_or_null("GDeri")
	print("YAZ gderi=%s giyili=%s" % [str(g != null), str(g.giyili() if g else false)])
	if g:
		print("YAZ el_r=%s el_l=%s" % [str(g.el_konumu("r")), str(g.el_konumu("l"))])
	for n in p.find_children("*", "Node3D", true, false):
		if n.name in ["Kalem", "Kamis"] or str(n.name).begins_with("Book") or n.has_meta("gd_okuma"):
			print("YAZ esya %s pos=%s" % [n.name, str((n as Node3D).global_position)])
	if g:
		var gx: Transform3D = g.skel.global_transform
		for z: Dictionary in g._zincir:
			if z["tur"] == "bacak":
				print("YAZ diz %s %s" % [z["yan"], str(gx * g.skel.get_bone_global_pose(z["kem"][1]).origin)])
				print("YAZ uyluk %s %s" % [z["yan"], str(gx * g.skel.get_bone_global_pose(z["kem"][0]).origin)])
		for nn in ["leg_l", "leg_r", "knee_l", "knee_r"]:
			var nd = p.rig.get(nn)
			if nd is Node3D:
				print("YAZ bebek %s %s" % [nn, str((nd as Node3D).global_position)])
		for nm in ["L_Foot", "R_Foot", "L_Thigh", "R_Thigh"]:
			var bi: int = g.skel.find_bone(nm)
			if bi >= 0:
				print("YAZ model %s %s" % [nm, str(gx * g.skel.get_bone_global_pose(bi).origin)])
		print("YAZ govde_z=%s govde_x=%s ad=%s" % [str(p.rig.body.global_basis.z), str(p.rig.body.global_basis.x), g.ad])
	var mrk := Vector3(0, 0.45, 0)
	var ileri: Vector3 = p.global_basis.z
	var sag: Vector3 = -p.global_basis.x
	var bakis := {"on": ileri, "arka": -ileri, "sag": sag, "sol": -sag, "sol_arka": (-sag - ileri).normalized()}
	for ad in bakis:
		var y: Vector3 = bakis[ad]
		kam.look_at_from_position(mrk + y * 1.5 + Vector3(0, 0.35, 0), mrk, Vector3.UP)
		await _cek("a_" + ad)
	kam.look_at_from_position(mrk + Vector3(0, 1.6, 0.01), mrk, Vector3.UP)
	await _cek("a_ust")
	_astar(p, Color(1, 0, 1))
	for ad in ["on", "sol_arka"]:
		var y: Vector3 = bakis[ad]
		kam.look_at_from_position(mrk + y * 1.5 + Vector3(0, 0.35, 0), mrk, Vector3.UP)
		await _cek("b_astar_" + ad)
	for m in p.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi.has_meta("gderi") or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var a := mi.get_active_material(i)
			if a is BaseMaterial3D:
				var d := (a as BaseMaterial3D).duplicate() as BaseMaterial3D
				d.albedo_texture = null
				d.next_pass = null
				mi.set_surface_override_material(i, d)
	kam.look_at_from_position(mrk + ileri * 1.5 + Vector3(0, 0.35, 0), mrk, Vector3.UP)
	await _cek("c_dokusuz_on")
	get_tree().quit()
