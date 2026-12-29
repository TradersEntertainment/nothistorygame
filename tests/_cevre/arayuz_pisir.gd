extends Node
## Arayüz süsü pişirme: Tripo modeli (arac/arayuz_coz_ham.py ile açılmış) → önden, düz izdüşümle, saydam zeminli kare (arac/arayuz_tema.py bunları dokuz parçaya böler).
## Oyunun projesinde ilk kare gelmiyor (açılış yükü); boş küçük projede açılır: C:/oyun/arac/arayuz_pisir.sh
## yon=sag: ışık sağ üstten (kare aynalanınca yine sol üst olur → simetrik kenarlar). cevir=osm_tus: 90 derece yatır.
## Kullanım: ... arayuz_pisir.tscn -- girdi=D:/oyun_gecici/arayuz/ac cikti=D:/oyun_gecici/arayuz/ham boy=2048 [yalniz=osm_kapak,biz_tus] [iki_yuz=1] [arka=osm_tus]
var ayar := {"girdi": "D:/oyun_gecici/arayuz/ac", "cikti": "D:/oyun_gecici/arayuz/ham", "boy": "2048", "yalniz": "", "iki_yuz": "0", "arka": "", "maden": "0.8", "msaa": "8", "gok": "1", "golge": "1", "yon": "sol", "cevir": "", "sis": "0.5", "isik": "0.66"}

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		if p.size() == 2: ayar[p[0]] = p[1]
	DirAccess.make_dir_recursive_absolute(ayar.cikti)
	var secili: PackedStringArray = ayar.yalniz.split(",", false)
	for d in DirAccess.get_files_at(ayar.girdi):
		if d.get_extension() != "konum": continue
		var ad := d.get_basename()
		if not secili.is_empty() and not ad in secili: continue
		await _pisir(ad)
	get_tree().quit()

func _kopru(v: SubViewport) -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.0, .97, .9), Color(.62, .6, .58), Color(.16, .15, .15)]); g.offsets = PackedFloat32Array([0, .5, 1])
	var t := GradientTexture2D.new(); t.gradient = g; t.width = 256; t.height = 128; t.fill_from = Vector2(.2, 0) if ayar.yon == "sol" else Vector2(.8, 0); t.fill_to = Vector2(.6, 1) if ayar.yon == "sol" else Vector2(.4, 1)
	var pm := PanoramaSkyMaterial.new(); pm.panorama = t
	var s := Sky.new(); s.sky_material = pm
	if ayar.gok == "1": e.sky = s
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(1, .98, .95); e.ambient_light_energy = float(ayar.sis)
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if ayar.gok == "1" else Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var w := WorldEnvironment.new(); w.environment = e; v.add_child(w)
	var i := DirectionalLight3D.new(); i.light_energy = float(ayar.isik); i.light_color = Color(1, .97, .92); i.shadow_enabled = ayar.golge == "1"; i.directional_shadow_max_distance = 20; i.shadow_blur = 2.0
	i.rotation_degrees = Vector3(-38, -36 if ayar.yon == "sol" else 36, 0); v.add_child(i)

func _kutu(n: Node, x: Transform3D, k: Array) -> void:
	if n is Node3D: x = x * (n as Node3D).transform
	if n is MeshInstance3D and n.mesh:
		var a: AABB = x * n.mesh.get_aabb()
		k[0] = a if k.is_empty() or k[0] == null else k[0].merge(a)
	for c in n.get_children(): _kutu(c, x, k)

func _iz(n: String) -> void: print("IZ ", Time.get_ticks_msec(), " ", n)

func _dok(yol: String) -> ImageTexture:
	for u in [".jpg", ".png", ".webp"]:
		if FileAccess.file_exists(yol + u): yol += u; break
	var g := Image.load_from_file(yol); if g == null: return null
	g.generate_mipmaps(); return ImageTexture.create_from_image(g)

func _ag(ad: String) -> MeshInstance3D:
	var y: String = ayar.girdi + "/" + ad
	var d := []; d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = bytes_to_var(FileAccess.get_file_as_bytes(y + ".konum"))
	d[Mesh.ARRAY_NORMAL] = bytes_to_var(FileAccess.get_file_as_bytes(y + ".normal"))
	d[Mesh.ARRAY_TEX_UV] = bytes_to_var(FileAccess.get_file_as_bytes(y + ".uv"))
	if d[Mesh.ARRAY_VERTEX] == null: return null
	_iz("dizi")
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	var mt := StandardMaterial3D.new(); mt.albedo_texture = _dok(y + "_renk"); mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var o := _dok(y + "_orm")
	if o:
		mt.roughness_texture = o; mt.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mt.metallic = float(ayar.maden); mt.metallic_texture = o; mt.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	var m := MeshInstance3D.new(); m.mesh = am; m.material_override = mt; return m

func _pisir(ad: String) -> void:
	var m := _ag(ad)
	if m == null: print("PISIR HATA ", ad); return
	_iz("ag")
	var k := [null]; _kutu(m, Transform3D.IDENTITY, k)
	var kutu: AABB = k[0]; var b := kutu.size
	# en ince eksen bize baksın
	var don := Vector3.ZERO
	if b.x < b.z and b.x < b.y: don.y = -90
	elif b.y < b.z and b.y < b.x: don.x = 90
	if ad in ayar.arka.split(",", false): don.y += 180
	var v := SubViewport.new(); v.own_world_3d = true; v.transparent_bg = true; v.msaa_3d = Viewport.MSAA_8X if ayar.msaa == "8" else Viewport.MSAA_DISABLED
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v); _kopru(v)
	var kok := Node3D.new(); v.add_child(kok); kok.rotation_degrees = don
	if ad in ayar.cevir.split(",", false): kok.basis = Basis(Vector3.BACK, PI / 2) * kok.basis
	m.position = -kutu.get_center(); kok.add_child(m)
	k = [null]; _kutu(kok, Transform3D.IDENTITY, k); b = k[0].size
	var ol := float(ayar.boy) / maxf(b.x, b.y) / 1.03
	v.size = Vector2i(int(b.x * 1.03 * ol), int(b.y * 1.03 * ol))
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.keep_aspect = Camera3D.KEEP_HEIGHT; c.size = b.y * 1.03
	c.position = Vector3(0, 0, 5); c.far = 12; v.add_child(c); c.current = true
	_iz("kuruldu")
	for y in (2 if ayar.iki_yuz == "1" else 1):
		if y == 1: kok.rotation_degrees.y += 180
		for i in 4:
			await RenderingServer.frame_post_draw; _iz("çizim %d" % i)
		_iz("kare")
		v.get_texture().get_image().save_png("%s/%s%s%s.png" % [ayar.cikti, ad, "_arka" if y == 1 else "", "_sag" if ayar.yon == "sag" else ""])
		if ayar.iki_yuz != "1" and ayar.yon == "sol":
			v.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
			for i in 3: await RenderingServer.frame_post_draw
			v.get_texture().get_image().save_png("%s/%s_renk.png" % [ayar.cikti, ad])
	print("PISIR ", ad, " boyut ", b, " kare ", v.size)
	v.queue_free(); await get_tree().process_frame
