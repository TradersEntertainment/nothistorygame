extends "res://tests/_yuz31/konusma.gd"
## G31b sahibe 10 kare (DÜZELTME: G31'in sahip_01..10'unun aynısı, yeni hâliyle). Oyun içi (pencereli xvfb), gerçek replik
## sesi, 1600×900 tam boy: her konuşma karesi 6 tam boy oyun görüntüsü (3×2 ızgara, küçültmesiz). Giustiniani/Tolga/Niko
## eşlemeyle (YENISI) giustiniani2/tolga2/niko2 giyer; model adı SAHIP satırında (kare etiketi kanıt montajında, DÜZELTME 14).
## Kullanım: GDERI_GECE0=1 xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 res://tests/_yuz31/sahip.tscn --
##   --cikti=/mutlak/yol [--sira=01,02,...,dy]   (gündüz: GDERI_GECE0=1 — portre kartının penceresi gece sanılmasın; gece karesi: --gece)
## G31c: konuşma ölçüsü yalnız SESLİ karelerden (LipSync > 0,05; DÜZELTME 7): satır boyunca her kare, etkin çene açıklığı
##   (agiz_ac/o/e × model konuşma çarpanı, 1'e kırpılmış, toplam çene sınırıyla) × tam açık % → konusma_sesli=%.
##   "dy": duygu karşılaştırması — 3 kişi (tolga2, giustiniani2, fatih) × kızgın / mutlu / üzgün, AYNI replik (etiketsiz
##   D20_G_STAGE_8; duygu Rig.mood ile, oyunun ifade seçim kodu aynı), oyun içi 1600×900, 3×3 sayfa.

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
var _sesli: Array = []      # sesli karelerde etkin çene açıklığı (tam açığın oranı)


## G31c (DÜZELTME 7): bu kare sesliyse (LipSync > 0,05) etkin çene açıklığı (oyundaki _uygula ile aynı: ağırlık × konuşma
## çarpanı, 1'e kırpılır; çene dönmeleri toplanır ve tam açıkla sınırlı) tam açığın oranı olarak
func _sesli_olc(g) -> void:
	var y = g._yuz
	if y == null or LipSync.level() <= 0.05:
		return
	var k: float = y.konusma
	var j := minf(float(y.w["agiz_ac"]) * k, 1.0) * 0.30 + minf(float(y.w["agiz_o"]) * k, 1.0) * 0.14 + minf(float(y.w["agiz_e"]) * k, 1.0) * 0.08
	_sesli.append(minf(j / 0.30, 1.0))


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
	if sira.is_empty() or "dy" in sira:
		await _duygu()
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
		if i == 0:
			_sesli = []
		_sesli_olc(g)
		await get_tree().create_timer(0.17).timeout
	# satırın kalanında da (en çok 4 sn) sesli kareler
	var t0 := Time.get_ticks_msec()
	while hud.line_open and Time.get_ticks_msec() - t0 < 4000:
		_sesli_olc(g)
		await get_tree().process_frame
	var ort := 0.0
	for x in agz:
		ort += float(x) / 6.0
	var acik: float = float(Yuz.Veri.M.get(str(g.ad), {}).get("acik", 0.0))
	var so := 0.0
	for x in _sesli:
		so += float(x) / maxf(_sesli.size(), 1)
	_yaz(kareler, "sahip_%s_%s" % [s[0], s[1]], "model=%s anahtar=%s agiz=[%s] ort=%.2f tam_acik=%.2f%% konusma_ort=%.2f%% konusma_sesli=%.2f%% sesli_kare=%d konusma_carpan=%.2f ses=%s" % [
		str(g.ad), s[3], ",".join(agz), ort, acik, ort * acik, so * acik, _sesli.size(), float(g._yuz.konusma) if g._yuz else 0.0,
		str(hud.simdiki.get("ses", false))])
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


## G31c (madde 6): sahibin "ortama göre surat ifadesi" isteği — 3 kişi × kızgın / mutlu / üzgün, aynı (etiketsiz) replik.
## Duygu Rig.mood ile (oyunda hud.say'in Rig.mood_of'u yazar; burada aynı alan elle), ifade seçim kodu (g_deri_yuz.gd) aynı.
func _duygu() -> void:
	var kisiler := [["SPK_TOLGA", "tolga2"], ["SPK_GIUST", "giustiniani2"], ["SPK_FATIH", "fatih"]]
	var kareler: Array = []
	var etiket := []
	for kk in kisiler:
		for md in ["angry", "happy", "sad"]:
			var n := _kisi(kk[0])
			await get_tree().create_timer(1.0).timeout
			var g = n.get_node_or_null("GDeri")
			if g == null or g.model == null:
				print("SAHIP dy HATA model yok %s" % kk[0])
				n.queue_free()
				continue
			_cerceve(n)
			hud.say(kk[0], "D20_G_STAGE_8")
			n.set("talking", true)
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 900:
				(n.get("rig") as Rig).mood = md
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			kareler.append(im)
			var ws := PackedStringArray()
			for x in ["gulumse", "uzgun", "kas_cat", "kas_kalk"]:
				ws.append("%s=%.2f" % [x, float(g._yuz.w[x])])
			etiket.append("%s:%s(%s)" % [str(g.ad), md, ",".join(ws)])
			while hud.line_open:
				Input.action_press("advance")
				await get_tree().process_frame
				Input.action_release("advance")
				await get_tree().process_frame
			n.set("talking", false)
			n.queue_free()
			await get_tree().process_frame
	var sayfa := Image.create(BOY.x * 3, BOY.y * 3, false, Image.FORMAT_RGB8)
	for i in kareler.size():
		sayfa.blit_rect(kareler[i], Rect2i(Vector2i.ZERO, BOY), Vector2i(BOY.x * (i % 3), BOY.y * (i / 3)))
	sayfa.save_jpg(cikti.path_join(("gece_" if gece else "") + "duygu_karsilastirma.jpg"), 0.88)
	print("SAHIP duygu_karsilastirma satir=kisi sutun=kizgin|mutlu|uzgun anahtar=D20_G_STAGE_8 %s" % " ".join(etiket))
