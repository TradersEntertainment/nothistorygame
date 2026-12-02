extends "res://tests/_yuz31/konusma.gd"
## G31b sahibe 10 kare (DÜZELTME: G31'in sahip_01..10'unun aynısı, yeni hâliyle). Oyun içi (pencereli xvfb), gerçek replik
## sesi, 1600×900 tam boy: her konuşma karesi 6 tam boy oyun görüntüsü (3×2 ızgara, küçültmesiz). Giustiniani/Tolga/Niko
## eşlemeyle (YENISI) giustiniani2/tolga2/niko2 giyer; model adı SAHIP satırında (kare etiketi kanıt montajında, DÜZELTME 14).
## Kullanım: GDERI_GECE0=1 xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 res://tests/_yuz31/sahip.tscn --
##   --cikti=/mutlak/yol [--sira=01,02,...]   (gündüz: GDERI_GECE0=1 — portre kartının penceresi gece sanılmasın; gece karesi: --gece)

const BOY := Vector2i(1600, 900)
## [no, ad, konuşan, replik, kişi]
const SAHIP := [
	["01", "konusma_hikmet", "SPK_HIKMET", "D1_H_04"],
	["02", "konusma_fatih", "SPK_FATIH", "D12_END_12_4_3"],
	["03", "konusma_giustiniani", "SPK_GIUST", "D26_G_HURT"],
	["04", "konusma_tolga", "SPK_TOLGA", "D31O_T_TOP"],
	["05", "kizgin_giustiniani", "SPK_GIUST", "D26_G_WAVE1"],
	["06", "mutlu_fatih", "SPK_FATIH", "D12_END_12_2_1"],
	["07", "uzgun_imparator", "SPK_EMPEROR", "D25_K_2"],
]
var sira: Array = []
var gece := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cikti="):
			cikti = a.substr(8)
		elif a.begins_with("--sira="):
			sira = Array(a.substr(7).split(","))
		elif a == "--gece":
			gece = true
	DirAccess.make_dir_recursive_absolute(cikti)
	get_viewport().size = BOY
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.32, 0.36, 0.42) if not gece else Color(0.04, 0.05, 0.09)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.82)
	# gündüz: ortam ≥ 0,9 (GDeri gece dolgusu açılmasın — g_deri.gd _gece); gece: karanlık sahne, dolgu açık
	e.ambient_light_energy = 0.95 if not gece else 0.15
	env.environment = e
	add_child(env)
	var isik := DirectionalLight3D.new()
	isik.rotation = Vector3(-0.6, 0.4, 0.0)
	isik.light_energy = 1.0 if not gece else 0.12
	add_child(isik)
	var zemin := StaticBody3D.new()
	var sekil := CollisionShape3D.new()
	sekil.shape = BoxShape3D.new()
	(sekil.shape as BoxShape3D).size = Vector3(20, 1, 20)
	zemin.add_child(sekil)
	zemin.position.y = -0.5
	add_child(zemin)
	kam = Camera3D.new()
	kam.fov = 30.0
	add_child(kam)
	kam.current = true
	hud = Hud.new()
	add_child(hud)
	await get_tree().process_frame
	hud._fade.color = Color(0, 0, 0, 0)
	hud._crosshair.color = Color(1, 1, 1, 0)     # ekran ortası nişangâh noktası yüzün üstüne düşüyordu (kanıtta karışmasın)
	await get_tree().create_timer(0.5).timeout
	for s in SAHIP:
		if sira.is_empty() or s[0] in sira:
			await _sahip(s)
	if sira.is_empty() or "08" in sira:
		await _sahip_kirp()
	print("SAHIP BITTI")
	get_tree().quit()


func _kisi(spk: String) -> Node3D:
	# Tolga'nın kartı fesli kılıkla (konusma.gd gibi); öteki sahnelerde fes süsü yok
	hud.fez.visible = spk == "SPK_TOLGA"
	var n: Node3D
	if spk == "SPK_HIKMET":
		n = Hikmet.new()
	elif spk == "SPK_TOLGA":
		n = Person.new({"face": "tolga", "hat": "fez", "coat": Color("23262d"), "pants": Color("23262d")})
	else:
		n = Person.new({"coat": Color("5a4a3a"), "pants": Color("2a2a2a")})
	n.set_meta("spk", spk)
	add_child(n)
	n.position = Vector3.ZERO
	return n


func _cerceve(n: Node3D, yan := 0.25) -> void:
	var bas: Vector3 = (n.get("rig") as Rig).head.global_position
	var ileri := n.global_basis.z
	# yüz ekranın yarısı (dikey): fov 30°, uzaklık ≈ 0,8 m; altyazı kutusu çeneye binmesin diye yüz hafif yukarıda
	var hedef := bas + Vector3(0, 0.005, 0)
	kam.global_position = hedef + (ileri.rotated(Vector3.UP, yan)) * 0.8
	kam.look_at(hedef, Vector3.UP)


func _yaz(kareler: Array, ad: String, etiket: String) -> void:
	var sayfa := Image.create(BOY.x * 3, BOY.y * 2, false, Image.FORMAT_RGB8)
	for i in kareler.size():
		sayfa.blit_rect(kareler[i], Rect2i(Vector2i.ZERO, BOY), Vector2i(BOY.x * (i % 3), BOY.y * (i / 3)))
	sayfa.save_jpg(cikti.path_join(("gece_" if gece else "") + ad + ".jpg"), 0.88)
	print("SAHIP %s %s" % [ad, etiket])


func _sahip(s: Array) -> void:
	var n := _kisi(s[2])
	await get_tree().create_timer(1.0).timeout
	var g = n.get_node_or_null("GDeri")
	if g == null or g.model == null:
		print("SAHIP %s HATA model yok" % s[1])
		n.queue_free()
		return
	_cerceve(n)
	await get_tree().create_timer(0.3).timeout
	hud.say(s[2], s[3])
	n.set("talking", true)
	await get_tree().create_timer(0.5).timeout
	var kareler: Array = []
	var agz: Array = []
	for i in 6:
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		kareler.append(im)
		agz.append("%.2f" % float(g._yuz.w["agiz_ac"] if g._yuz else -1.0))
		await get_tree().create_timer(0.17).timeout
	var ort := 0.0
	for x in agz:
		ort += float(x) / 6.0
	var acik: float = float(Yuz.Veri.M.get(str(g.ad), {}).get("acik", 0.0))
	_yaz(kareler, "sahip_%s_%s" % [s[0], s[1]], "model=%s anahtar=%s agiz=[%s] ort=%.2f tam_acik=%.2f%% konusma_ort=%.2f%% ses=%s lipsync=%.2f" % [
		str(g.ad), s[3], ",".join(agz), ort, acik, ort * acik, str(hud.simdiki.get("ses", false)), LipSync.level()])
	while hud.line_open:
		Input.action_press("advance")
		await get_tree().process_frame
		Input.action_release("advance")
		await get_tree().process_frame
	n.set("talking", false)
	n.queue_free()
	await get_tree().process_frame


## 08: göz kırpma — Giustiniani (giustiniani2; G31b'de Fatih'in kapağı örtü ölçütünü geçmedi, kırpması kapalı):
## açık | yarı | kapalı, önden ve 3/4 (oyundaki goz_kirp pozu)
func _sahip_kirp() -> void:
	var n := _kisi("SPK_GIUST")
	await get_tree().create_timer(1.0).timeout
	var g = n.get_node_or_null("GDeri")
	if g == null or g._yuz == null:
		print("SAHIP 08 HATA")
		return
	var y = g._yuz
	var kareler: Array = []
	for yan in [0.0, 0.8]:
		_cerceve(n, yan)
		for k in [0.0, 0.5, 1.0]:
			# Rig'in kırpmasını dondur: ağırlık elle (oyundaki goz_kirp pozu)
			y.var_mi = false        # oyun güncellemesi durur, poz elle
			for x in y.IFADE:
				y.w[x] = 0.0
			y.w["goz_kirp"] = k
			y._uygula()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			kareler.append(im)
	_yaz(kareler, "sahip_08_goz_kirpma", "model=%s açık|yarı|kapalı (önden, 3/4)" % str(g.ad))
	n.queue_free()
