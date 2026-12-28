extends Node3D
## KİŞİ KURMA SÜRESİ (yayın motorunda): sokak hayatının 46 kişisi tek tek kurulur; bebek (Person._ready), kukla ağının birleştirilmesi, modelin
## giyilmesi (GDeri._kur), ışık bağlama (isik.gd) ve ilk çizim ayrı ayrı ms. Kullanım: bash arac/kisi_kur_olc.sh
const CityLife_ := preload("res://scripts/world/city_life.gd")
const CharKit_ := preload("res://scripts/npc/char_kit.gd")
var _t0 := 0


func _ready() -> void:
	var c := Camera3D.new()
	c.position = Vector3(0, 1.7, 6)
	add_child(c)
	c.current = true
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-45, 30, 0)
	add_child(l)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_kos()


func _kare() -> float:      # bu kareden sonrakine: ms
	var t := Time.get_ticks_usec()
	await get_tree().process_frame
	return (Time.get_ticks_usec() - t) / 1000.0


func _kos() -> void:
	for i in 60:
		await get_tree().process_frame
	var cl = CityLife_.new()
	cl._rng.seed = 5
	cl._make_agents()
	var isik: Node = load("res://scripts/level/isik.gd").ornek
	var top := [0.0, 0.0, 0.0, 0.0, 0.0]
	var n := 0
	for ag in cl.agents:
		var gorunmez := OS.get_cmdline_user_args().has("--gizli")
		var b0: int = CharKit_.bake_us
		var t := Time.get_ticks_usec()
		var b: Node3D = cl._patrol_body(ag, ag.idx) if ag.kind == "patrol" else cl._civ_body(ag, ag.idx)
		b.visible = not gorunmez
		b.position = Vector3((n % 9) - 4.0, 0, -(n / 9) * 1.2)
		add_child(b)
		var kur := (Time.get_ticks_usec() - t) / 1000.0
		var bake: float = (CharKit_.bake_us - b0) / 1000.0
		var g := b.get_node_or_null("GDeri")
		var i0: float = isik.sayac["ms"] if isik else 0.0
		var dn := b.find_children("*", "", true, false).size()
		t = Time.get_ticks_usec()
		if g != null and not gorunmez:
			g._kur()
		var giy := (Time.get_ticks_usec() - t) / 1000.0
		await get_tree().process_frame
		var ilk := await _kare()
		var iki := await _kare()
		var iss: float = (isik.sayac["ms"] if isik else 0.0) - i0
		for k in 8:
			await get_tree().process_frame
		print("KUR %-7s %-22s dugum %4d->%4d bebek %5.1f (birlestirme %5.1f) giydir %6.1f isik %5.1f ilk kare %6.1f ikinci %5.1f" % [ag.role, str(g.ad) if g else "-", dn, b.find_children("*", "", true, false).size(), kur, bake, giy, iss, ilk, iki])
		n += 1
		top[0] += kur
		top[1] += bake
		top[2] += giy
		top[3] += iss
		top[4] += ilk
	print("KUR ortalama: bebek %.1f (birlestirme %.1f) giydir %.1f isik %.1f ilk kare %.1f ms, %d kisi" % [top[0] / n, top[1] / n, top[2] / n, top[3] / n, top[4] / n, n])
	var ad_: Dictionary = load("res://scripts/npc/g_deri.gd").adimlar
	var al := ad_.keys()
	al.sort_custom(func(a: String, b: String) -> bool: return ad_[a][0] > ad_[b][0])
	for k: String in al:
		print("KUR adim %-14s kisi basi %6.2f ms  en uzun %6.1f ms  %d kez" % [k, ad_[k][0] / 1000.0 / n, ad_[k][1] / 1000.0, ad_[k][2]])
	for k in ["torso", "face", "arm", "leg", "hair", "dugum", "dugum_ag"]:
		var kok := Node3D.new()
		add_child(kok)
		var q := Time.get_ticks_usec()
		for i in 40:
			var o := Node3D.new()
			kok.add_child(o)
			match k:
				"torso": CharKit_.torso(o, Color(0.3, 0.01 * i, 0.4), Color(0.7, 0.5, 0.4))
				"face":
					var ey := Node3D.new(); var br := Node3D.new(); o.add_child(ey); o.add_child(br)
					CharKit_.face(o, ey, br, Color(0.7, 0.5, 0.01 * i), Color(0.1, 0.1, 0.1), 0.2, 1.0, CharKit_.random_face(i))
				"arm": CharKit_.arm(o, Color(0.3, 0.01 * i, 0.4), Color(0.7, 0.5, 0.4))
				"leg": CharKit_.leg(o, Color(0.3, 0.01 * i, 0.4), Color(0.7, 0.5, 0.4))
				"hair": CharKit_.hair(o, Color(0.3, 0.01 * i, 0.4), "short", Vector3.ONE)
				"dugum":
					for j in 10: o.add_child(Node3D.new())
				"dugum_ag":
					for j in 10: o.add_child(MeshInstance3D.new())
		print("KUR parca %s: %.2f ms" % [k, (Time.get_ticks_usec() - q) / 40000.0])
		kok.queue_free()
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("KUR_KARE") if OS.has_environment("KUR_KARE") else "C:/oyun/log/kisi_kur.jpg")
	print("KUR bitti")
	get_tree().quit()
