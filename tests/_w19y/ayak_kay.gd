extends Node3D
## W19Y: yerdeki ayağın dünya yatay kayması (cm/adım), modelli kişi düz zeminde sabit hızla giderken (katman 1, GDeri son pozu).
## tests/_karakter/ayak_kayma.gd ölçütü (temas: ayak bileği kemiği o ayağın en alçak yüksekliğinin 1,5 cm içinde, >= 3 kare);
## adım başına temas boyunca ilk temas noktasından en uzak yatay sapma. v=0: 6 sn boşta, iki ayağın toplam yatay gezintisi.
## godot --headless --fixed-fps 60 --path . res://tests/_w19y/ayak_kay.tscn -- [model=a,b] [hizlar=0,0.8,1.6,2.4,3.5] [kaydir=N]
## AYAKKAY_AYRINTI=1: temas başına satır (AYAKKAY_TEMAS: süre, kilitli kare, kayma)
## Ayrıca "emilen" kayma: katman 1 ayak kilidinin (g_deri _ayak_kilit) temas boyunca animasyon ayağı ile kilit noktası arasında
## tuttuğu yatay fark (_kilit_ek, cm/adım; kalkışta 0,12 sn'de havada söner): klibin oynatma hızı yürüme hızına uymadıkça büyür.
## Çıktı: AYAKKAY <model> v=<v> anim=<..> hiz=<..> gecis=<walk<->run sayısı> temas=<n> med=<cm> p90=<cm> max=<cm> emilen med/p90/max

var _kam: Camera3D


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var modeller: Array = ["fatih", "nihat2", "asker_yeniceri", "theodoros", "hikmet", "osm_ulema", "biz_kadin2", "biz_erkek4", "sipahi", "azap"]
	var hizlar: Array = [0.0, 0.8, 1.6, 2.4, 3.5]
	var satir0 := 0       # kaydir=N: kişilerin yeri (ve GDeri'nin yerden tohumlanan evreleri) N sıra kayar: tekrarlı ölçü
	for a in OS.get_cmdline_user_args():
		if a.begins_with("model="):
			modeller = Array(a.substr(6).split(","))
		elif a.begins_with("hizlar="):
			hizlar = Array(a.substr(7).split_floats(","))
		elif a.begins_with("kaydir="):
			satir0 = int(a.substr(7))
	_kam = Camera3D.new()
	add_child(_kam)
	_kam.current = true
	var satir := satir0
	for m in modeller:
		for v in hizlar:
			var p := Person.new({"coat": Color("6a4a2a")})
			p.set_meta("gderi_model", m)
			p.set_meta("no_chat", true)
			add_child(p)
			p.position = Vector3(-20.0, 0, -30.0 + satir * 3.0)
			p.rotation.y = PI / 2.0
			satir += 1
			await _yurut(p, str(m), float(v))
			p.queue_free()
			await get_tree().process_frame
	print("AYAKKAY BITTI")
	get_tree().quit(0)


func _yurut(n: Node3D, ad: String, v: float) -> void:
	for i in 30:
		await get_tree().process_frame
	var g = n.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		print("AYAKKAY %s v=%.1f model yok" % [ad, v])
		return
	var iz: Array = [PackedVector3Array(), PackedVector3Array()]
	var ek_iz: Array = [PackedFloat32Array(), PackedFloat32Array()]
	var t := 0.0
	var dt := 1.0 / 60.0
	var sure := 6.0 if v <= 0.0 else 4.0
	var anims := {}
	var hizlar: Array = []
	var gecis := 0
	var onceki := ""
	var k1 := 0
	var say := 0
	while t < sure + 1.0:
		n.position.x += v * dt
		_kam.global_position = n.global_position + Vector3(0, 1.5, 5.0)
		await get_tree().process_frame
		t += dt
		if t < 1.0:
			continue
		say += 1
		if g.katman() == 1:
			k1 += 1
		var an: String = g._anim
		anims[an] = int(anims.get(an, 0)) + 1
		if onceki != "" and an != onceki and (an in ["walk", "run"]) and (onceki in ["walk", "run"]):
			gecis += 1
		onceki = an
		hizlar.append(g.ap.speed_scale)
		iz[0].append(g.ayak_konumu("l"))
		iz[1].append(g.ayak_konumu("r"))
		var sk_olc: float = (g.skel as Skeleton3D).global_transform.basis.get_scale().x
		for f in 2:
			var e: Vector3 = g._kilit_ek[f]
			ek_iz[f].append(Vector2(e.x, e.z).length() * sk_olc if g._kilit[f] != Vector3.INF else -1.0)
	var kaymalar: Array = []
	var emilen: Array = []
	for f in 2:
		var e: PackedFloat32Array = ek_iz[f]
		var en := -1.0
		for i in e.size() + 1:
			if i < e.size() and e[i] >= 0.0:
				en = maxf(en, e[i])
			elif en >= 0.0:
				emilen.append(en)
				en = -1.0
	emilen.sort()
	if v <= 0.0:
		# Boşta: her ayağın başlangıç yerinden en uzak yatay sapması
		for f in 2:
			var a: PackedVector3Array = iz[f]
			var en := 0.0
			for i in range(1, a.size()):
				en = maxf(en, Vector2(a[i].x - a[0].x, a[i].z - a[0].z).length())
			kaymalar.append(en)
	else:
		for f in 2:
			var a: PackedVector3Array = iz[f]
			var miny := 1e9
			for p in a:
				miny = minf(miny, p.y)
			var bas := -1
			for i in a.size() + 1:
				var yerde := i < a.size() and a[i].y < miny + 0.015
				if yerde and bas < 0:
					bas = i
				elif not yerde and bas >= 0:
					# Ölçüm penceresinin başında ya da sonunda kesik temas sayılmaz
					if i - bas >= 3 and bas > 0 and i < a.size():
						var p0 := a[bas]
						var kay := 0.0
						for j in range(bas, i):
							kay = maxf(kay, Vector2(a[j].x - p0.x, a[j].z - p0.z).length())
						kaymalar.append(kay)
						if OS.has_environment("AYAKKAY_AYRINTI"):
							var kilitli := 0
							for j in range(bas, i):
								kilitli += 1 if (ek_iz[f] as PackedFloat32Array)[j] >= 0.0 else 0
							print("AYAKKAY_TEMAS %s v=%.1f ayak=%d t=%.3f kare=%d kilitli=%d kayma=%.1f cm" % [ad, v, f, 1.0 + bas * dt, i - bas, kilitli, kay * 100.0])
					bas = -1
	kaymalar.sort()
	hizlar.sort()
	var med := 0.0
	var p90 := 0.0
	var mx := 0.0
	if not kaymalar.is_empty():
		med = kaymalar[kaymalar.size() / 2]
		p90 = kaymalar[int(kaymalar.size() * 0.9)]
		mx = kaymalar[kaymalar.size() - 1]
	var an_s := ""
	for k in anims:
		an_s += "%s:%d," % [k, anims[k]]
	var em := [0.0, 0.0, 0.0]
	if not emilen.is_empty():
		em = [emilen[emilen.size() / 2], emilen[int(emilen.size() * 0.9)], emilen[emilen.size() - 1]]
	print("AYAKKAY %s v=%.1f anim=%s hiz=%.2f-%.2f gecis=%d k1=%d/%d temas=%d med=%.1f p90=%.1f max=%.1f emilen=%d %.1f/%.1f/%.1f" % [ad, v,
		an_s.trim_suffix(","), hizlar[0] if not hizlar.is_empty() else 0.0, hizlar[hizlar.size() - 1] if not hizlar.is_empty() else 0.0,
		gecis, k1, say, kaymalar.size(), med * 100.0, p90 * 100.0, mx * 100.0, emilen.size(), em[0] * 100.0, em[1] * 100.0, em[2] * 100.0])
