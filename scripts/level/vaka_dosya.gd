extends RefCounted
## 14: Nihat'ın elinde açılan vaka dosyası (Tolga'nın fotoğrafı ve bıraktığı izler), tanığın sicil dosyası ve fotoğrafları


## Tolga'nın vesikalığı: konuşma kartının stüdyosundan bir kare (karartma altında çekilir). Çekilemezse null
static func vesikalik(hud: Hud) -> Texture2D:
	if GameState.autotest or DisplayServer.get_name() == "headless" or hud._studio == null:
		return null
	var s := hud._studio
	var kutu := s.box
	s.box = null
	if not s.show_for("SPK_TOLGA"):
		s.box = kutu
		return null
	for i in 12:
		await hud.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := s.get_texture().get_image()
	s.stop()
	s.box = kutu
	return ImageTexture.create_from_image(im) if im != null and not im.is_empty() else null


## Beyaz kenarlı fotoğraf (+z yüzü)
static func foto(ust: Node3D, tex: Texture2D, yer: Vector3, en: float, boy: float, don := 0.0) -> void:
	var k := Node3D.new()
	k.position = yer
	k.rotation_degrees.z = don
	ust.add_child(k)
	Props.box(k, Vector3(en + 0.010, boy + 0.014, 0.0008), Vector3(0, -0.002, 0), Color("f7f4ec"))
	var q := MeshInstance3D.new()
	var m := QuadMesh.new()
	m.size = Vector2(en, boy)
	q.mesh = m
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = tex
	mt.roughness = 0.6
	q.material_override = mt
	q.position.z = 0.0008
	k.add_child(q)


## Açık dosya: solda Tolga, sağda delil torbası: koli bandı, leblebi, kırmızımsı iplik
static func acik(tex: Texture2D) -> Node3D:
	var n := Node3D.new()
	var krt := Color("c9a45a")
	for s: float in [-1.0, 1.0]:
		var y := Node3D.new()
		y.rotation_degrees.y = -s * 9.0
		y.position = Vector3(s * 0.105, 0, 0.008)
		n.add_child(y)
		Props.box(y, Vector3(0.212, 0.29, 0.002), Vector3.ZERO, krt)
		Props.box(y, Vector3(0.196, 0.272, 0.0012), Vector3(0, 0, 0.0018), Color("f4eed8"))
		if s < 0.0:
			Props.label(y, "1453-T", Vector3(0, 0.116, 0.0032), 40, Color("a8242a"), Vector3.ZERO, 0.075)
			if tex != null:
				foto(y, tex, Vector3(0, 0.028, 0.0032), 0.118, 0.118, 3.0)
			Props.box(y, Vector3(0.010, 0.036, 0.0016), Vector3(0.050, 0.094, 0.0052), Color("9aa0a8"))      # ataş (dosya adını örtmez)
			for k in 3:
				Props.box(y, Vector3(0.15 - 0.03 * (k % 2), 0.0035, 0.0003), Vector3(-0.012, -0.066 - k * 0.018, 0.0027), Color("7d8088"))
		else:
			for k in 4:
				Props.box(y, Vector3(0.15 - 0.022 * (k % 3), 0.0035, 0.0003), Vector3(-0.008, 0.108 - k * 0.018, 0.0027), Color("7d8088"))
			Props.box(y, Vector3(0.13, 0.034, 0.0008), Vector3(-0.004, 0.008, 0.003), Color("a87840"), Vector3(0, 0, -7))      # koli bandı
			for p: Vector2 in [Vector2(-0.052, -0.052), Vector2(-0.034, -0.062), Vector2(-0.044, -0.074)]:
				Props.ball(y, 0.0085, Vector3(p.x, p.y, 0.005), Color("d9a95c"), Vector3(1, 0.9, 0.6), 10)      # leblebi
			for k in 7:      # fesin püskülünden iplik: kırmızımsı
				Props.box(y, Vector3(0.0022, 0.052, 0.0008), Vector3(0.028 + k * 0.004, -0.074, 0.003), Color("9c2830"), Vector3(0, 0, (k - 3) * 6.0))
	Props.strip_outlines(n)
	return n


## Dosyayı elde açar; sn sonra kendiliğinden iner. Yürümek serbest
static func goster(player: Player, tex: Texture2D, sn := 6.0) -> void:
	if GameState.autotest:
		return
	var n := acik(tex)
	player.hold_model(n)
	n.position = Vector3(0.0, -0.42, -0.50)
	n.rotation_degrees.x = -14.0
	Audio.sfx("newspaper", -12.0, 1.2)
	var tw := n.create_tween()
	tw.tween_property(n, "position", Vector3(0.0, -0.085, -0.50), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(sn)
	tw.tween_property(n, "position", Vector3(0.0, -0.46, -0.50), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if player._prop_item == n:
			player._prop_item = null
		n.queue_free())


## Tanığın sicili: vaka dosyasının yanına düşen ayrı dosya (gri-mavi)
static func sicil_kur(b: Node3D, id: String) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(-0.04, 0.838, 4.32)
	n.rotation_degrees.y = -7.0
	b.add_child(n)
	Props.box(n, Vector3(0.33, 0.022, 0.25), Vector3.ZERO, Color("6d8296"))
	Props.box(n, Vector3(0.31, 0.012, 0.235), Vector3(0.004, 0.0, 0.012), Color("f4eed8"))
	Props.box(n, Vector3(0.21, 0.002, 0.07), Vector3(0, 0.012, 0.0), Color("f4eed8"))
	Props.label(n, n.tr("UI_CH14_SICIL_AD"), Vector3(0, 0.0135, 0.0), 30, Color("22303e"), Vector3(-90, 0, 0), 0.19)
	Props.strip_outlines(n)
	Props.interactable(n, id, Vector3(0.45, 0.3, 0.4), Vector3(0, 0.1, 0))
	return n


## Sicil kartına dosyadaki son üç fotoğraf (fotoğrafsız sayfa atlanır; hiç yoksa kart sayılarla kalır)
static func fotograflar(hud: Hud) -> void:
	Hud.foto_bekle()
	var yol: Array[String] = []
	var d: Dictionary = GameState.flags.get("dossier", {})
	for k: Variant in d:
		var y: String = (d[k] as Dictionary).get("photo", "")
		if y != "" and FileAccess.file_exists(y):
			yol.append(y)
	if yol.is_empty():
		return
	var sira := HBoxContainer.new()
	sira.alignment = BoxContainer.ALIGNMENT_CENTER
	sira.add_theme_constant_override("separation", 18)
	for y: String in yol.slice(maxi(0, yol.size() - 3)):
		var im := Image.load_from_file(y)
		if im == null or im.is_empty():
			continue
		var c := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("f4f1ea")
		sb.set_content_margin_all(9)
		sb.content_margin_bottom = 26
		c.add_theme_stylebox_override("panel", sb)
		var t := TextureRect.new()
		t.texture = ImageTexture.create_from_image(im)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.custom_minimum_size = Vector2(250, 158)
		c.add_child(t)
		sira.add_child(c)
	hud._card.add_child(sira)
	hud._card.move_child(sira, 1)


## Büro kimliği (öneri raporu): Tolga'nın aday denetçi kartı, masanın üstünde
static func aday_karti(b: Node3D, tex: Texture2D, yer: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = yer
	n.rotation_degrees = Vector3(-90, 5, 0)
	b.add_child(n)
	Props.box(n, Vector3(0.20, 0.13, 0.004), Vector3.ZERO, Color("f2ead8"))
	Props.box(n, Vector3(0.20, 0.028, 0.001), Vector3(0, 0.051, 0.0024), Color("2a4a8a"))
	Props.label(n, "ZAMAN BÜROSU", Vector3(0, 0.051, 0.0032), 32, Color("f2ead8"), Vector3.ZERO, 0.13)
	if tex != null:
		foto(n, tex, Vector3(-0.060, -0.014, 0.0028), 0.058, 0.066)
	Props.label(n, "TOLGA", Vector3(0.035, 0.004, 0.0028), 36, Color("2a2a30"), Vector3.ZERO, 0.075)
	Props.label(n, n.tr("UI_CH14_ADAY"), Vector3(0.035, -0.022, 0.0028), 26, Color("5a5a64"), Vector3.ZERO, 0.10)
	Props.strip_outlines(n)
	return n
