extends RefCounted
## ADIM gece: ekran kararır, tarih yazılır; o sırada perde arkasında gece kurulur ve bir kez çizilir (sonra takılma olmaz). Denetçinin sözü kararırken
## başlar, kart onu beklemez: söz gecenin açılışında sürer (kara ekran kısa kalır).
## Ayarlar: baslik, alt (metin anahtarları), soz, sure (en az, sn). E ya da Boşluk geçer.

func kos(d: Demo, a: Dictionary) -> void:
	d.oyuncu.kilit = true
	d.gos.arti = false
	d.gos.hedef("")
	d.gos.ipucu("")
	d.gos.isaret = Vector3.INF
	d.istek = {}
	d.ses.kis(-10.0, 1.2)
	d.soz.sus()
	d.soz.de(a.get("soz", []))
	await d.gos.perde(1.0, 0.6)
	var k := _kart(d, a)
	var gec := {"t": 0.0, "evet": false}
	var sy := func() -> void:
		gec["t"] += d.dt
		if d.girdi.basildi("gec") or d.girdi.yap():
			gec["evet"] = true
	d.kare_oldu.connect(sy)
	d.kare_sonra("gece_kart", 1.2)
	var bas := Time.get_ticks_msec()
	var g: GeceSavasi = await GeceSavasi.al(d)
	await _isit(d, g)
	print("OLC GECE KURULDU %d ms" % (Time.get_ticks_msec() - bas))
	while float(gec["t"]) < float(a["sure"]) and not gec["evet"]:
		await d.kare_bekle()
	d.kare_oldu.disconnect(sy)
	var tw := d.create_tween()
	tw.tween_property(k.get_child(0), "modulate:a", 0.0, 0.3)
	await tw.finished
	k.queue_free()


## Tarih yazısı: perdenin üstünde kendi katmanında
func _kart(d: Demo, a: Dictionary) -> CanvasLayer:
	var c := CanvasLayer.new()
	c.layer = 1
	d.add_child(c)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.anchor_bottom = 0.86
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	v.modulate.a = 0.0
	c.add_child(v)
	var l := d.gos.etiket(Tanim.s(a["baslik"]), 76, Gosterge.KREM, d.gos.baslik)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var cz := ColorRect.new()
	cz.color = Gosterge.PIRINC
	cz.custom_minimum_size = Vector2(260, 2)
	cz.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(cz)
	var l2 := d.gos.etiket(Tanim.s(a["alt"]), 30, Color(Gosterge.KREM, 0.75), d.gos.yazi)
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l2)
	d.create_tween().tween_property(v, "modulate:a", 1.0, 0.5)
	return c


## Perde arkasında: gecenin bakışları birer kez çizilir
func _isit(d: Demo, g: GeceSavasi) -> void:
	g.dizil()
	g.savrulma.gor(true)
	g.savrulma.yaz(float(g.a["savrulma"]["don"]))
	g.bizim_salvo(6, 1.0)
	d.efekt.yer_vur(Vector3(2, -2, 60), 1.0)
	d.efekt.alev(Vector3(2, 0, 60), 4.0, 3.0)
	for q: Array in g.a["isit"]:
		var x := Transform3D(Basis.IDENTITY, Tanim.v3(q[0])).looking_at(Tanim.v3(q[1]), Vector3.UP)
		d.oyuncu.kamera(func(_x: float) -> Transform3D: return x, 0.001)
		for i in 3:
			await d.get_tree().process_frame
	d.efekt.temizle()
	g.savrulma.gor(false)
	g.oklar.temizle()
