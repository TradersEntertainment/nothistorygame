extends Node3D
## YÜZ PANOSU: kadro modellerinin yüzü oyunun kendi malzemesi ve ışığıyla, istenen pozlarda (ağız A/O/E, göz kapalı…) yakından.
## bash C:/oyun/arac/yuz_pano.sh <etiket> --kim=a,b | hepsi | yamali  [--poz=-,A,O,E,K] [--ac=0;25] [--boy=230] [--sutun=2] [--sayfa=24]
## Pozlar: "-" dinlenme, A O E ünlüler (LipSync.POZ), K gözler kapalı, k kaş vurgusu, Y göz yarı kapalı, < > v bebek ekranda sola, sağa, aşağı. Çıktı: kare/hareket/<etiket>_NN.jpg
const Yuz := preload("res://scripts/npc/g_deri_yuz.gd")
const SES := {"-": Vector3.ZERO, "k": Vector3.ZERO, "K": Vector3.ZERO, "Y": Vector3.ZERO, "<": Vector3.ZERO, ">": Vector3.ZERO, "v": Vector3.ZERO, "A": Vector3(1.0, 0.0, 0.25), "O": Vector3(0.70, 0.80, 0.0),
	"E": Vector3(0.68, 0.0, 0.80)}
const GRUP := 6      # aynı anda kurulan kişi
var _a := {}
var cam: Camera3D


func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			_a[s.substr(2, i - 2)] = s.substr(i + 1)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("2c3238")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d8d4cc")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-34, 28, 0)
	g.light_energy = 1.0
	add_child(g)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.fov = 15.0
	add_child(cam)
	cam.current = true
	(load("res://scripts/level/isik.gd") as GDScript).call("kur", get_tree().root)
	_cek.call_deferred()


func _liste() -> Array:
	var k := String(_a.get("kim", "hepsi"))
	var h: Array = Yuz.Veri.M.keys()
	h.sort()
	if k == "hepsi":
		return h
	if k == "yamali":
		return h.filter(func(a): return Yuz.Yama.Veri.ACI.has(a))
	if k == "yamasiz":
		return h.filter(func(a): return not Yuz.Yama.Veri.ACI.has(a))
	return Array(k.split(","))


func _cek() -> void:
	var out := String(_a.get("out", "C:/oyun/kare/hareket"))
	DirAccess.make_dir_recursive_absolute(out)
	var pz := String(_a.get("poz", "-,A,O,E")).split(",")
	var acl := String(_a.get("ac", "0")).split(";")
	var B := int(_a.get("boy", "230"))
	var sut := int(_a.get("sutun", "2"))
	var sayfa := int(_a.get("sayfa", "20"))
	var ad := _liste()
	var kart: Array = []
	var no := 0
	var gen := B * pz.size() * acl.size()
	for b in range(0, ad.size(), GRUP):
		var ks: Array = []
		for j in range(b, mini(b + GRUP, ad.size())):
			var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "mustache": false, "seed": j * 7 + 3})
			p.set_meta("gderi_model", ad[j])
			p.set_meta("no_chat", true)
			p.position = Vector3((j - b) * 3.0, 0, 0)
			add_child(p)
			ks.append(p)
		for t in 100:
			await get_tree().create_timer(0.1).timeout
			if ks.all(func(p): return p.get_node_or_null("GDeri") and p.get_node("GDeri").skel != null):
				break
		await get_tree().create_timer(0.5).timeout
		for j in ks.size():
			var im := await _kisi(ks[j], str(ad[b + j]), pz, acl, B)
			if im == null:
				print("YUZPANO YOK ", ad[b + j])
				continue
			kart.append(im)
		for p in ks:
			p.queue_free()
		while kart.size() >= sayfa or (b + GRUP >= ad.size() and not kart.is_empty()):
			var n := mini(sayfa, kart.size())
			var o := Image.create(gen * sut + 6 * (sut - 1), (B + 2) * ceili(n / float(sut)), false, Image.FORMAT_RGB8)
			for i in n:
				o.blit_rect(kart[i], Rect2i(0, 0, gen, B), Vector2i((i % sut) * (gen + 6), (i / sut) * (B + 2)))
			o.save_jpg("%s/%s_%02d.jpg" % [out, String(_a.get("et", "pano")), no], 0.92)
			no += 1
			kart = kart.slice(n)
	print("YUZPANO BITTI ", ad.size(), " model ", no, " sayfa")
	OS.kill(OS.get_process_id())


func _kisi(p: Node3D, ad: String, pz: PackedStringArray, acl: PackedStringArray, B: int) -> Image:
	var g = p.get_node_or_null("GDeri")
	if g == null or g.skel == null or g._yuz == null:
		return null
	var y = g._yuz
	var sk: Skeleton3D = g.skel
	# Kamera uzaktayken seyreltilen duruş, kamera gelince oturur: önce bak, sonra dondur (her öbeğin ilki kadraj dışında kalıyordu)
	cam.global_position = p.global_position + Vector3(0, 1.6, 0) + p.global_basis.z * 1.5
	cam.look_at(p.global_position + Vector3(0, 1.5, 0))
	await get_tree().create_timer(0.35).timeout
	g.set_process(false)          # duruş donsun: yüzü pano sürer
	p.set_process(false)
	p.set_physics_process(false)
	for i in 3:
		await get_tree().process_frame      # kemikler ve kök son yerine otursun
	y.var_mi = false
	var o := Image.create(B * pz.size() * acl.size(), B, false, Image.FORMAT_RGB8)
	var n := 0
	var ilk := true
	if _a.has("sinif"):      # sınıf boyası: diş yeşil, cep mavi, dudak rulosu kırmızı, arka yüzler sarı/koyu
		for m: ShaderMaterial in y._uzak_malz:
			var sh := Shader.new()
			var kd: String = m.shader.code
			sh.code = kd.substr(0, kd.rfind("}")) + SINIF + "}"
			m.shader = sh
	for ac in ([acl[0]] + Array(acl)):      # ilk açı iki kez kurulur: ilk kurulumda kamera yeni gelmiştir, kişi hâlâ yerine oturuyordur
		var gt := sk.global_transform
		var kas: Vector3 = gt * ((sk.get_bone_global_pose(y._ki["Kas_R"]).origin + sk.get_bone_global_pose(y._ki["Kas_L"]).origin) * 0.5)
		var agz: Vector3 = gt * ((sk.get_bone_global_pose(y._ki["Agiz_R"]).origin + sk.get_bone_global_pose(y._ki["Agiz_L"]).origin) * 0.5)
		var ipd: float = float(Yuz.Veri.M[ad]["ipd"]) * gt.basis.get_scale().x
		var bas: Vector3 = gt * sk.get_bone_global_pose(sk.find_bone("Head")).origin
		var yuk: Vector3 = (gt.basis * (y._hinv.inverse() * Vector3.UP)).normalized()
		if y._bas_i >= 0:
			yuk = (gt.basis * sk.get_bone_global_pose(y._bas_i).basis * sk.get_bone_global_rest(y._bas_i).basis.inverse() * Vector3.UP).normalized()
		var on: Vector3 = (kas + agz) * 0.5 - bas
		on = (on - yuk * on.dot(yuk)).normalized().rotated(yuk, deg_to_rad(float(ac)))
		var mer := kas.lerp(agz, 0.55)
		var ol := maxf(kas.distance_to(agz) * 1.05, ipd * 1.5)
		if String(_a.get("yer", "yuz")) == "goz":      # yalnız gözler (kapak denetimi)
			mer = kas - yuk * ipd * 0.35
			ol = ipd * 1.15
		var uz := ol / tan(deg_to_rad(cam.fov * 0.5))
		cam.global_position = mer + on * uz
		cam.look_at(mer, yuk)
		if ilk:
			ilk = false
			for i in 6:
				await get_tree().process_frame
			continue
		for z: String in pz:
			_poz(y, z)
			for i in 2:
				await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var h := im.get_height()
			im = im.get_region(Rect2i((im.get_width() - h) / 2, 0, h, h))
			im.resize(B, B, Image.INTERPOLATE_LANCZOS)
			o.blit_rect(im, Rect2i(0, 0, B, B), Vector2i(n * B, 0))
			n += 1
	print("YUZPANO %d %s" % [p.get_index(), ad])
	return o


const SINIF := """
	{
		float sa = COLOR.a * 255.0;
		vec3 sr = vec3(-1.0);
		if (sa > 251.5 && sa < 252.5) sr = vec3(0.0, 1.0, 0.0);
		else if (sa > 252.5 && sa < 253.5) sr = vec3(0.0, 0.2, 1.0);
		else if (sa > 253.5 && sa < 254.5) sr = vec3(1.0, 0.0, 0.0);
		if (!FRONT_FACING) sr = sr.x < 0.0 ? vec3(1.0, 1.0, 0.0) : sr * 0.35;
		if (sr.x >= 0.0) { ALBEDO = vec3(0.0); EMISSION = sr; SPECULAR = 0.0; RIM = 0.0; }
	}
"""


## Pozu oyunun kendi yazıcısıyla kurar (süzgeçsiz)
func _poz(y, z: String) -> void:
	var s: Vector3 = SES[z]
	for k in Yuz.TUM_IFADE:
		y.w[k] = 0.0
	y.w["kas_kalk"] = Yuz.VUR_KAS if z == "k" else 0.0
	y.w["agiz_ac"] = s.x * y.cene_a / maxf(y.konusma, 0.01)
	y.w["agiz_o"] = s.y * y.kose_o
	y.w["agiz_e"] = s.z * y.kose_e
	if y._yama:
		y._yama_w.fill(0.0)
		if z in ["A", "O", "E"]:
			y._yama_w[{"A": Yuz.Yama.A_, "O": Yuz.Yama.O_, "E": Yuz.Yama.E_}[z]] = 1.0
		y._yama_acik = Yuz.Yama.cene_payi(y._yama_w, y._yama_cene)
		Yuz.Yama.yaz(y._yama, y._yama_w, 0.0)
	if y.has_method("goz_zorla"):
		y.goz_zorla({"K": 1.0, "Y": 0.5}.get(z, 0.0))
		if y.kirp:
			y.kirp._koy(y.kirp.zorla)
			if y.kirp.zorla > 0.0:
				y.kirp._yaz_simdi()
			if y.kirp.goz:
				y.kirp.goz.zorla = {"<": Vector2(-0.42, 0.0), ">": Vector2(0.42, 0.0), "v": Vector2(0.2, -0.28)}.get(z, Vector2.ZERO)
				y.kirp._goz_dt = 0.1
				y.kirp._goz_uzak = 1.0
				y.kirp._yaz_simdi()
	y._uygula()
	y._uzak_yaz()
	if not y._uzak_malz.is_empty():
		y._uzak_yaz_simdi()
