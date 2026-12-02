extends Node3D
## G31 ifade sayfası (oyun motorunda, pencereli: xvfb-run): model başına nötr + 9 ifade (+ alay), önden ve 3/4, yakın (yüz
## ekranın yarısı). Malzeme oyundakiyle aynı ayarlar (toon, kenar ışığı). Çıktı: <cikti>/<ad>.png ve montaj sayfaları.
## Kullanım: xvfb-run godot --path . res://tests/_yuz31/ifade_sayfa.tscn -- --model=a,b --cikti=/mutlak/yol [--montaj=ad]

const Yuz := preload("res://scripts/npc/g_deri_yuz.gd")
const KADRO := "res://assets/models/g/kadro/"
const SIRA := ["notr", "agiz_ac", "agiz_o", "agiz_e", "gulumse", "uzgun", "kas_kalk", "kas_cat", "goz_kirp", "alay"]
const KARE := 256

class SahteG:
	var skel: Skeleton3D
	var kisi: Node3D
	var rig = null
	var ad := ""

var kam: Camera3D


func _ready() -> void:
	var adlar: Array = []
	var cikti := ""
	var montaj := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--model="):
			adlar = Array(a.substr(8).split(","))
		elif a.begins_with("--cikti="):
			cikti = a.substr(8)
		elif a.begins_with("--montaj="):
			montaj = a.substr(9)
	if adlar.is_empty():
		for k in Yuz.Veri.M:
			adlar.append(k)
		adlar.sort()
	DirAccess.make_dir_recursive_absolute(cikti)
	get_viewport().size = Vector2i(KARE, KARE)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.18, 0.2, 0.24)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.78)
	e.ambient_light_energy = 0.6
	env.environment = e
	add_child(env)
	var isik := DirectionalLight3D.new()
	isik.rotation = Vector3(-0.5, 0.9, 0.0)
	isik.light_energy = 1.1
	add_child(isik)
	kam = Camera3D.new()
	kam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(kam)
	kam.current = true
	var sayfalar: Array = []
	for ad in adlar:
		var im: Image = await _model(str(ad))
		if im:
			im.save_png(cikti.path_join(str(ad) + ".png"))
			sayfalar.append(im)
			print("IFADESAYFA model=%s" % ad)
	if montaj != "" and not sayfalar.is_empty():
		# montaj: modeller alt alta (en çok 12 model/sayfa)
		var k := 0
		var no := 0
		while k < sayfalar.size():
			var parca := sayfalar.slice(k, k + 12)
			var w: int = (parca[0] as Image).get_width()
			var h: int = (parca[0] as Image).get_height()
			var mt := Image.create(w, h * parca.size(), false, Image.FORMAT_RGB8)
			for i in parca.size():
				mt.blit_rect(parca[i], Rect2i(0, 0, w, h), Vector2i(0, h * i))
			mt.save_png(cikti.path_join("%s_%02d.png" % [montaj, no]))
			k += 12
			no += 1
	get_tree().quit()


func _model(ad: String) -> Image:
	var ps := load(KADRO + ad + ".glb") as PackedScene
	if ps == null:
		return null
	var m := ps.instantiate() as Node3D
	add_child(m)
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mm := (mi.get_active_material(i) as BaseMaterial3D).duplicate() as BaseMaterial3D
			mm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			mm.specular_mode = BaseMaterial3D.SPECULAR_TOON
			mm.roughness = 0.9
			mm.cull_mode = BaseMaterial3D.CULL_DISABLED
			mm.rim_enabled = true
			mm.rim = 0.22
			mm.rim_tint = 0.5
			mi.set_surface_override_material(i, mm)
	var ap := m.find_children("*", "AnimationPlayer", true, false)
	if not ap.is_empty():
		(ap[0] as AnimationPlayer).stop()
	var g := SahteG.new()
	g.skel = sk
	g.kisi = m
	g.ad = ad
	var y = Yuz.new()
	if not y.kur(g):
		m.queue_free()
		return null
	var gx := sk.global_transform
	var kas := (gx * sk.get_bone_global_rest(sk.find_bone("Kas_R")).origin + gx * sk.get_bone_global_rest(sk.find_bone("Kas_L")).origin) * 0.5
	var agz := (gx * sk.get_bone_global_rest(sk.find_bone("Agiz_R")).origin + gx * sk.get_bone_global_rest(sk.find_bone("Agiz_L")).origin) * 0.5
	var mer := (kas + agz) * 0.5 + Vector3(0, -0.005, 0)
	# yüz (kaş–çene ≈ 2,3 ipd) karenin yarısı
	var olc := sk.global_transform.basis.get_scale().y
	kam.size = float(Yuz.Veri.M[ad]["ipd"]) * olc * 4.6
	var sayfa := Image.create(KARE * SIRA.size(), KARE * 2, false, Image.FORMAT_RGB8)
	for sat in 2:
		var aci := 0.0 if sat == 0 else deg_to_rad(35.0)
		var yon := Vector3(cos(aci), 0.0, sin(aci))
		kam.global_position = mer + yon * 1.0
		kam.look_at(mer, Vector3.UP)
		for s in SIRA.size():
			for k in Yuz.IFADE:
				y.w[k] = 0.0
			if SIRA[s] != "notr":
				y.w[SIRA[s]] = 1.0
			y._uygula()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			sayfa.blit_rect(im, Rect2i(0, 0, KARE, KARE), Vector2i(KARE * s, KARE * sat))
	m.queue_free()
	await get_tree().process_frame
	return sayfa
