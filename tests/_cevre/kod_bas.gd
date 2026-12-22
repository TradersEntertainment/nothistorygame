extends RefCounted
## DENEME: Blender'da kodla çizilen baş, oyundaki kişinin Tripo başının yerine (yalnız kare denemesi)

const YUZ_K := ["Head", "Jaw", "Agiz_R", "Agiz_L", "Kas_R", "Kas_L", "Kapak_R", "Kapak_L", "DudakUst", "DudakAlt", "NeckTwist02"]

## Tripo başının üçgenleri çıkar, Blender'da kodla çizilen baş Head kemiğine takılır (yalnız deneme karesi)
static func tak(kisi: Node3D, ad_bas: String) -> void:
	var model := kisi.find_children("GDeriModel", "", true, false)
	if model.is_empty():
		print("KODBAS model yok")
		return
	var kok := model[0] as Node3D
	var sk := kok.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var gd = null
	for g in load("res://scripts/npc/g_deri.gd")._hepsi:
		if is_instance_valid(g) and g.kisi == kisi:
			gd = g
	var bx := sk.get_bone_global_rest(sk.find_bone("Head")).origin
	for n in kok.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.skin == null:
			continue
		var yb := {}
		for b in mi.skin.get_bind_count():
			var ad := String(mi.skin.get_bind_name(b))
			if ad == "" and mi.skin.get_bind_bone(b) >= 0:
				ad = sk.get_bone_name(mi.skin.get_bind_bone(b))
			if ad in YUZ_K:
				yb[b] = true
		var yeni := ArrayMesh.new()
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var nv := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var bp := bo.size() / nv
			var am_ = mi.get_active_material(s)
			var tx: Texture2D = (am_ as BaseMaterial3D).albedo_texture if am_ is BaseMaterial3D else (am_.get_shader_parameter("texture_albedo") if am_ is ShaderMaterial else null)
			if tx == null and am_ is ShaderMaterial:
				for pr in (am_ as ShaderMaterial).shader.get_shader_uniform_list():
					var vv_ = am_.get_shader_parameter(pr["name"])
					if vv_ is Texture2D and tx == null:
						tx = vv_
			var im_t: Image = tx.get_image() if tx else null
			if im_t and im_t.is_compressed():
				im_t.decompress()
			var pay := PackedFloat32Array()
			pay.resize(nv)
			for v in nv:
				var t := 0.0
				for k in bp:
					if yb.has(bo[v * bp + k]):
						t += we[v * bp + k]
				var vp: Vector3 = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[v]
				if vp.y > bx.y - 0.038 and im_t != null and Vector2(vp.x - bx.x, vp.z - bx.z).length() < 0.075:
					var uv: Vector2 = (a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[v]
					var cc := im_t.get_pixel(clampi(int(fposmod(uv.x, 1.0) * im_t.get_width()), 0, im_t.get_width() - 1), clampi(int(fposmod(uv.y, 1.0) * im_t.get_height()), 0, im_t.get_height() - 1))
					if cc.r > 0.42 and cc.r - cc.b > 0.14 and cc.r > cc.g * 1.12:
						t = 1.0      # Tripo boynunun kütüğü (yakanın içinde)
				pay[v] = t
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var y := PackedInt32Array()
			for t in ix.size() / 3:
				if pay[ix[t * 3]] > 0.55 and pay[ix[t * 3 + 1]] > 0.55 and pay[ix[t * 3 + 2]] > 0.55:
					continue
				y.append_array([ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]])
			print("KODBAS yuzey ", s, " ucgen ", ix.size() / 3, " -> ", y.size() / 3)
			if y.is_empty():
				continue
			a[Mesh.ARRAY_INDEX] = y
			var f: int = (mi.mesh as ArrayMesh).surface_get_format(s) if mi.mesh is ArrayMesh else 0
			yeni.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, f & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			yeni.surface_set_material(yeni.get_surface_count() - 1, mi.mesh.surface_get_material(s))
			if mi.get_surface_override_material(s):
				yeni.surface_set_material(yeni.get_surface_count() - 1, mi.get_surface_override_material(s))
		mi.mesh = yeni
	# Kodla çizilen baş aynı iskelete derilenir (oyun_bagla.py: adlı bağ); ağız ve göz kapağı biçim anahtarlarıyla
	var tmi: MeshInstance3D = null
	for n in kok.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).skin != null:
			tmi = n
	var bas: Node3D = yukle_yol("/root/is/blender/hikmet/oyun/%s_bas_d.glb" % ad_bas)
	# Oyunun yetişkin başı küçültmesi (oran bas_k): baş kemiği çevresinde
	var hr := sk.get_bone_global_rest(sk.find_bone("Head")).origin
	var olc := Transform3D(Basis().scaled(Vector3.ONE * (float(gd._bas_k) if gd else 1.0)), hr) * Transform3D(Basis(), -hr)
	var bsk := bas.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for n in bas.find_children("*", "MeshInstance3D", true, false):
		var mi2 := n as MeshInstance3D
		# Bağlar oyunun iskeletindeki aynı adlı kemiklere, dinlenme pozundan
		var yk := Skin.new()
		for b in mi2.skin.get_bind_count():
			var ad := String(mi2.skin.get_bind_name(b))
			if ad == "":
				ad = bsk.get_bone_name(mi2.skin.get_bind_bone(b))
			var bi := sk.find_bone(ad)
			yk.add_named_bind(ad, (sk.get_bone_global_rest(bi) if bi >= 0 else Transform3D.IDENTITY).affine_inverse() * olc)
		mi2.skin = yk
		mi2.get_parent().remove_child(mi2)
		mi2.owner = null
		tmi.get_parent().add_child(mi2)
		mi2.transform = tmi.transform
		mi2.skeleton = mi2.get_path_to(sk)
		for si in mi2.mesh.get_surface_count():
			var m := mi2.mesh.surface_get_material(si) as StandardMaterial3D
			m.disable_receive_shadows = true
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
			m.rim_enabled = true
			m.rim = 0.15
			m.rim_tint = 0.6
			m.emission_enabled = true
			m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			m.emission = Color.BLACK
			m.emission_texture = m.albedo_texture
			m.emission_energy_multiplier = 0.16
		kisi.set_meta("kod_yuz", (kisi.get_meta("kod_yuz", []) as Array) + [mi2])
	print("KODBAS derilendi")


## {"agiz_ac": 1.0, ...}: biçim ağırlıkları
static func bicim(kisi: Node3D, w: Dictionary) -> void:
	for mi: MeshInstance3D in kisi.get_meta("kod_yuz", []):
		for i in mi.get_blend_shape_count():
			mi.set_blend_shape_value(i, float(w.get(String((mi.mesh as ArrayMesh).get_blend_shape_name(i)), 0.0)))


## Şimdiki karakter, odanın ışık kurallarıyla: gölge alır, yumuşak gölgelenir, dokudan kabartma (kip 2)
static func uydur(kisi: Node3D, kip: int) -> void:
	var model := kisi.find_children("GDeriModel", "", true, false)
	if model.is_empty():
		print("KARMAT model yok")
		return
	var say := 0
	for n in model[0].find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var o := mi.get_active_material(s)
			var a0 := float(OS.get_environment("KARALB")) if OS.has_environment("KARALB") else 0.74
			if o is ShaderMaterial and "render_mode" in (o as ShaderMaterial).shader.code:
				var sm := o as ShaderMaterial
				var Y = load("res://scripts/npc/g_deri_yuz.gd")
				var ad := "kar%d" % kip
				if not Y._uzak_sh.has(ad):
					var kod: String = Y._UZAK_KOD
					kod = kod.replace("diffuse_toon, specular_toon, shadows_disabled", "diffuse_lambert_wrap, specular_schlick_ggx" + ("" if kip >= 2 else ", shadows_disabled"))
					if kip >= 2:
						kod = kod.replace("void fragment() {", "uniform sampler2D kabart : hint_normal, filter_linear_mipmap, repeat_enable;\nvoid fragment() {\n\tNORMAL_MAP = texture(kabart, UV).rgb;\n\tNORMAL_MAP_DEPTH = 0.7;")
					var ns := Shader.new()
					ns.code = kod
					Y._uzak_sh[ad] = ns
				sm.shader = Y._uzak_sh[ad]
				var alb: Color = sm.get_shader_parameter("albedo")
				sm.set_shader_parameter("albedo", Color(alb.r * a0, alb.g * a0, alb.b * a0, alb.a))
				sm.set_shader_parameter("roughness", 0.62)
				sm.set_shader_parameter("specular", 0.38)
				sm.set_shader_parameter("rim", 0.07)
				if kip >= 2:
					sm.set_shader_parameter("kabart", kabart(sm.get_shader_parameter("texture_albedo")))
				say += 1
				continue
			if not o is BaseMaterial3D:
				print("KARMAT ", mi.name, " ", o)
				continue
			var m := (o as BaseMaterial3D).duplicate() as BaseMaterial3D
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
			m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
			m.disable_receive_shadows = false
			m.roughness = 0.62
			m.metallic_specular = 0.38
			m.rim = 0.07
			m.next_pass = null
			var a := float(OS.get_environment("KARALB")) if OS.has_environment("KARALB") else 0.74
			m.albedo_color = Color(m.albedo_color.r * a, m.albedo_color.g * a, m.albedo_color.b * a, m.albedo_color.a)
			if kip >= 2 and m.albedo_texture != null:
				m.normal_enabled = true
				m.normal_scale = 0.7
				m.normal_texture = kabart(m.albedo_texture)
			mi.set_surface_override_material(s, m)
			say += 1
	print("KARMAT uygulandi ", say)


## Dokunun açık-koyusundan kabartma (kumaş dokusu, kırışık)
static func kabart(t: Texture2D) -> Texture2D:
	var im := t.get_image()
	if im.is_compressed():
		im.decompress()
	im.clear_mipmaps()
	im.convert(Image.FORMAT_L8)
	im.convert(Image.FORMAT_RGBA8)
	im.bump_map_to_normal_map(2.2)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


const GI_GUC := 2.4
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
