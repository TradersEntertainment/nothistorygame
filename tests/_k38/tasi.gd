extends Node3D
## G38 B: bölümlerin oyuncunun kamerasına taktığı eşyalar (taşınan yük, alet), oyuncunun kendi kamerasından. Bölüm betiği
## ağaca girmeden kurulur, yalnız eşyayı kuran işlevi çağrılır (sonrasındaki görev satırları hata verip düşer: zararsız).
## is=<ad,ad|hep>  cik=<jpg>  sut=4 gen=480  t=<sn>   GDERI_ESYA380=1: önce
const IS := {
	"22o_cekic": ["22o", "_hammer_show", [true], {}],
	"22o_deri": ["22o", "_take", ["hide"], {}],
	"32o_cekic": ["32o", "_swing_hammer", [], {}],
	"32o_demet": ["32o", "_pick", ["bundle"], {}],
	"32o_toprak": ["32o", "_pick", ["earth"], {}],
	"32o_mesale": ["32o", "_pick", ["torch"], {}],
	"34o_tokmak": ["34o", "_break_mould", [], {}],
	"stage_tokmak": ["", "hammer", [], {}],
	"28o_kazik": ["28o", "_pick", ["stake"], {}],
	"28o_kutuk": ["28o", "_pick", ["log"], {}],
	"19_halat": ["19", "_take_sheet", [], {}],
	"17o_kova": ["17o", "_on_interact", ["buckets"], {"phase": "fire"}],
	"21_mum": ["21", "_give_candle", [], {}],
	"21o_kazma": ["21o", "_give_pick", [], {}],
	"21o_direk": ["21o", "_on_interact", ["supports"], {"phase": "dig", "need_support": true}],
	"22_fici": ["22", "_take", [], {"phase": "barrels", "barrels_left": 3}],
	"25_tepsi": ["25", "_give_tray", [], {}],
	"26o_su": ["26o", "_pick", ["water"], {}],
	"26o_bos": ["26o", "_empty_bucket", [], {}],
	"26o_merdiven": ["26o", "_pick_ladder", [], {}],
	"29_su": ["29", "_pick", [], {}],
	"30_sirik": ["30", "_pole_show", [0.4], {}],
	"30o_yarali": ["30o", "_omuz_yarali", [], {}],
	"31o_ip": ["31o", "ip", [], {}],
	"31o_hasir": ["31o", "_on_interact", ["mats"], {"phase": "mats"}],
	"31o_cocuk": ["31o", "_arms_child", [true], {}],
	"33o_sise": ["33o", "sise", [], {}],
	"33o_kagit": ["33o", "_damga_kagit", [], {}],
	"35o_kalas": ["35o", "_omuz_kalas", [], {}],
	"35o_demet": ["35o", "_kucak_demet", [], {}],
	"37o_zil": ["37o", "_give_cymbal", [], {}],
	"37o_kalkan": ["37o", "_hasir_kalkan", [], {}],
	"37o_kalas": ["37o", "_omuz_kalas", [], {}],
	"38o_kum": ["38o", "_kum_kovasi", [], {}],
	"39o_sancak": ["39o", "sancak", [], {}],
	"39o_tezkire": ["39o", "_tezkire_goster", [], {}],
	"43o_pranga": ["43o", "_pranga", [], {}],
	"0_kalkan": ["0", "_yuk_kur", [], {}],
	"36b_mesale": ["36b", "_take_torch", [], {}],
	"43o_kumanda": ["43o", "_hold_remote", [true], {}],
	"tufek_barut": ["", "tufek", [0.42], {}],
	"tufek_harbi": ["", "tufek", [2.0], {}],
	"tirman_el": ["", "tirman", [], {}],
	"talim_egri": ["", "talim", ["kilij"], {}],
	"talim_duz": ["", "talim", ["spathion"], {}],
}


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = false
	GameState.flags["has_kaftan"] = _arg("kaftan") == "1"
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("9fc2e0")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d8e2ee")
	e.ambient_light_energy = 0.45
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var yer := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(400, 0.2, 40)
	cs.shape = bs
	yer.add_child(cs)
	yer.position = Vector3(0, -0.1, 0)
	add_child(yer)
	Props.box(self, Vector3(400, 0.2, 40), Vector3(0, -0.1, 0), Color("6f7a5a"))
	Props.box(self, Vector3(400, 3, 0.3), Vector3(0, 1.5, -10), Color("7a6a58"))
	var liste: Array = IS.keys() if _arg("is", "hep") == "hep" else Array(_arg("is").split(","))
	var sut := int(_arg("sut", "4"))
	var gen := int(_arg("gen", "480"))
	var yuk := gen * 9 / 16
	var atl := Image.create(gen * sut, (yuk + 16) * ((liste.size() + sut - 1) / sut), false, Image.FORMAT_RGB8)
	for i in liste.size():
		var t: Array = IS[liste[i]]
		get_viewport().disable_3d = true
		var hud := Hud.new()
		add_child(hud)
		hud.fade_to(0.0, 0.01)
		var p := Player.new()
		add_child(p)
		p.global_position = Vector3(i * 6.0 - 60.0, 0.1, 0)
		await get_tree().create_timer(0.4).timeout
		p.camera.current = true
		p.camera.rotation.x = deg_to_rad(float(_arg("egim", "-8")))
		var s: Object = null
		if t[0] == "":
			await _arac(t, p, hud)
		else:
			s = load("res://scripts/chapter%s.gd" % t[0]).new()
			s.set("player", p)
			s.set("hud", hud)
			for k: String in t[3]:
				s.set(k, t[3][k])
			if liste[i] in ["30o_yarali", "31o_cocuk"]:
				await _govde(s, liste[i], p)
			if t[1] in ["ip", "sise", "sancak"]:
				_ozel(s, t[1], p)
			elif s.has_method(t[1]):
				s.callv(t[1], t[2])
			else:
				print("TASI YOK ", liste[i])
		if liste[i] == "28o_kazik":
			s.call("_stake_hold", 0.0)
			await get_tree().create_timer(0.6).timeout
			s.call("_stake_hold", 0.0)
		if liste[i] == "37o_kalkan" and s.get("_shield") != null:
			(s.get("_shield") as Node3D).visible = true
			(s.get("_shield") as Node3D).position = Vector3(-0.1, 0.18, -0.55)
			(s.get("_shield") as Node3D).rotation.x = deg_to_rad(-112.0)
		await get_tree().create_timer(float(_arg("t", "0.05" if t[0] == "" else "1.0"))).timeout
		get_viewport().disable_3d = false
		for k in 2:
			await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		if _arg("tek") != "":
			im.save_jpg(_arg("tek") + "/" + liste[i] + ".jpg", 0.9)
		im.resize(gen, yuk, Image.INTERPOLATE_LANCZOS)
		atl.blit_rect(im, Rect2i(0, 0, gen, yuk), Vector2i((i % sut) * gen, (i / sut) * (yuk + 16)))
		get_viewport().disable_3d = true
		print("TASI ", liste[i])
		p.queue_free()
		hud.queue_free()
		await get_tree().process_frame
	atl.save_jpg(_arg("cik", "/tmp/tasi.jpg"), 0.9)
	get_tree().quit()


## Bölümsüz aletler: tokmak, el topu, tırmanan eller, talim kılıcı
func _arac(t: Array, p: Player, hud: Hud) -> void:
	match t[1]:
		"hammer":
			Stage.hammer_swings(p, 1)
		"tufek":
			var h := Handgun.new()
			add_child(h)
			h.begin(p, hud)
			await get_tree().create_timer(0.3).timeout
			h.set_process(false)
			h.state = "ram" if t[2][0] > 1.0 else "powder"
			h.ram_phase = 0.3
			h._rt = 0.0
			for k in 90:
				h._rt = minf(h._rt, t[2][0])
				h._load_anim(1.0 / 60.0)
			h._load_anim(0.0)
		"tirman":
			var tr := Traversal.new(p)
			tr._show_hands(true)
			tr._pose_hands(0.6, 0.0)
		"talim":
			var d = load("res://scripts/combat/duel.gd").new()
			d.player = p
			d.blade = t[2][0]
			d.wooden = true
			d._build_sword()


## Omuzda ve kucakta taşınan kişiler: bölümdeki gibi kurulup modeli giydirilir
func _govde(s: Object, ad: String, p: Player) -> void:
	var k: Node3D
	if ad == "30o_yarali":
		k = Soldier.new(Color("b3262d"), "stand", "azap")
		s.set("wounded", k)
	else:
		k = Person.new({"coat": Color("6a5a7a"), "pants": Color("3a3028"), "child": true, "hair": Color("3a2a1e")})
		k.set_meta("gderi_tip", "osm_cocuk")
		s.set("child", k)
	add_child(k)
	k.global_position = p.global_position + Vector3(0, 0, -3)
	await get_tree().create_timer(2.0).timeout
	k.visible = false


## Bölümde bir akışın ortasında kurulan eşyalar
func _ozel(s: Object, ad: String, p: Player) -> void:
	match ad:
		"ip":
			var c := Node3D.new()
			p.camera.add_child(c)
			c.position = Vector3(-0.3, -0.58, -0.62)
			for k in 4:
				Props.ring(c, 0.18, 0.24, Vector3(0, k * 0.06, 0), Color("b89a6a"))
			EsyaModel.k38(c, "esya_halat", {"e": EsyaModel._DUZ_E, "k": Vector3(1, 0, 0)})
			s.set("_coil", c)
			p.free_hold = Vector3(-0.3, -0.46, -0.58)
			s.call("_ip_tut")
		"sise":
			var b: Node3D = s.call("_sise", p.camera)
			b.position = Vector3(-0.23, -0.27, -0.52) if EsyaModel.K38 else Vector3(-0.28, -0.44, -0.55)
			b.rotation = Vector3(-0.15, 0, 0.12) if EsyaModel.K38 else b.rotation
			p.free_hold = Vector3(-0.28, -0.4, -0.55)
			s.call("_sise_tut", b)
		"sancak":
			var f := Node3D.new()
			f.position = Vector3(-0.36, -0.6, -0.55)
			p.camera.add_child(f)
			p.free_hold = Vector3(-0.33, -0.48, -0.52)
			s.set("_flag_bundle", f)
			s.call("_refresh_bundle")
