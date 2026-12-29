class_name Gezgin
extends RefCounted
## GEZGİN (?gor=…): oyunu koşmadan istenen bakışların karesini alır; görüntü işinde hızlı bakmak için.
##   ?gor=urban:3,1.7,9,4.9,1.4,6.6;sur:0,2,-90,0,6,-118[&asama=3][&kor=1][&catlak=1][&bant=3]
##   ad!ates: top ateşlenir, çeyrek saniye sonrası çekilir · ad!duman: atıştan sonraki asılı duman · ad!vurus: sura vuruş (&asama=…, &an=vuruştan kaç sn sonra)
##   ad!klip=yamak1/tokmak_it/0.5/-1.5/-5.6/0: o kişi o klibin o evresinde, topun yerelindeki x, z'de, y dönüşü (derece) ile donar (birden çok: ~ ile)
##   ad!olay:isabet: kalabalığa o olay gider (ates, gulle, isabet, karsi_gulle, ok), 0,9 sn sonrası · ad*6: aynı bakıştan 0,35 sn arayla 6 kare (hareket bakmak için)
##   ?gor=kosu&kosu=8: tanımdaki "kosucular"ın ilk bölüğü koşar, kamera arkalarında; 8 kare
##   ad: göz x,y,z, bakılan x,y,z[, görüş açısı]; topun yerinden ölçülür. ad@testi: elinde o eşya; ad@testi+: eğik

static func kos(d: Demo, liste: String) -> void:
	d.oyuncu.set_process(false)
	d.gos.visible = false
	d.yikim.kur_asama(int(d.kopru.param("asama", "0")))
	if d.kopru.param("hal") != "":      # &hal=gece · &kok=dunya: yerler topa göre değil, dünyaya göre
		d.saha.hal(d.kopru.param("hal"))
	if d.kopru.param("zemin") != "":
		d.saha.set_.zemin(d.kopru.param("zemin"))
	if d.kopru.param("sahne") != "":      # &sahne=gece: bölükler dizili · &sahne=don: donan kare (&pay=0..1) · &gizle=ova,ordu: üçgen ayıklamak için
		var g: GeceSavasi = await GeceSavasi.al(d)
		g.dizil()
		if d.kopru.param("sahne") == "don":
			g.hepsi("gizle")
			g.savrulma.gor(true)
			if d.kopru.param("klip") != "":
				g.savrulma.kisi.oyna(d.kopru.param("klip"), 0.0)
				g.savrulma.kisi.yon = deg_to_rad(float(d.kopru.param("yon", "0")))
			g.savrulma.yaz(float(g.a["savrulma"]["don"]) * float(d.kopru.param("pay", "1")))
	var dz := d.kopru.param("dizi").split(",", false)      # &dizi=azap:comel@0.5,azap:kos@0.2: figürler yan yana, klibin o anında (x, z=100)
	for i in dz.size():
		var kl := dz[i].get_slice(":", 1)
		var x := (i - (dz.size() - 1) * 0.5) * 1.5
		var k = Figuran.topluluk(d.saha, dz[i].get_slice(":", 0), "dizi", 12).ekle(Vector3(x, d.saha.zemin_y(x, 100.0), 100.0), float(d.kopru.param("yon", "0.5")), kl.get_slice("@", 0))
		k.faz = float(kl.get_slice("@", 1))
		k.hiz = 0.0
		if d.kopru.param("egim") != "":      # &egim=0.22: koşu klibine ileri eğim
			Figuran.F.egim(Figuran.F.al("res://pismis/kisi/%s.res" % dz[i].get_slice(":", 0)), kl.get_slice("@", 0), float(d.kopru.param("egim")))
	for ad: String in d.kopru.param("gizle").split(",", false):
		if d.saha.set_.parca.has(ad):
			d.saha.goster(ad, false)
		elif ad == "kisi":
			for n in d.saha.get_children():
				if n.name.begins_with("Topluluk"):
					n.process_mode = Node.PROCESS_MODE_DISABLED
					n.visible = false
		elif ad == "golge":
			d.saha.gunes.shadow_enabled = false
	var kok := Vector3.ZERO if d.kopru.param("kok") == "dunya" else d.top.position
	d.top.kor(float(d.kopru.param("kor", "0")))
	d.top.catlak(float(d.kopru.param("catlak", "0")))
	d.top.bant_sar(int(d.kopru.param("bant", "0")))
	d.dokme.isima(float(d.kopru.param("kor", "0")))
	d.saha.set_.siperlik(float(d.kopru.param("siper", "0")))      # &siper=1: siperlik kalkık (1 = 78 derece)
	var pz := _poz()
	if d.kopru.param("kosu") != "":
		await _kosu(d, int(d.kopru.param("kosu")))
		return
	if liste == "yuk":
		await _yuk(d)
		return
	if liste == "carp":
		_carp(d)
		return
	for b in liste.split(";", false):
		var ad := b.get_slice(":", 0)
		var film := int(ad.get_slice("*", 1).get_slice("!", 0)) if ad.contains("*") else 1
		var olay := ad.get_slice("!", 1).get_slice("*", 0) if ad.contains("!") else ""
		ad = ad.get_slice("*", 0).get_slice("!", 0)
		if ad.contains("@"):      # ad@testi: elinde testi · ad@testi+: testi eğik
			var e := ad.get_slice("@", 1)
			d.oyuncu.el.al(e.trim_suffix("+"))
			d.oyuncu.el.egim = 1.0 if e.ends_with("+") else 0.0
		else:
			d.el_birak()
		var p := b.get_slice(":", 1).split_floats(",")
		var k := d.oyuncu.kam
		k.global_transform = Transform3D(Basis.IDENTITY, kok + Vector3(p[0], p[1], p[2])).looking_at(kok + Vector3(p[3], p[4], p[5]), Vector3.UP)
		k.fov = p[6] if p.size() > 6 else 60.0
		if d.oyuncu.el.tutulan != "":
			var el := d.oyuncu.el
			if pz.has(el.tutulan + "@"):      # dünyada duran eşya: topun ağzına göre [x, y, z, dönüş x, y, z]
				var q: Array = pz[el.tutulan + "@"]
				el.dunya = d.top.agiz() * Transform3D(Basis.from_euler(Vector3(q[3], q[4], q[5]) * (PI / 180.0)), Vector3(q[0], q[1], q[2]))
			for i in 30:
				el.yuruyus(0.0, 0.03)
			if el.tutulan == "testi" and el.egim > 0.5:
				_dok(d)
		match olay:
			"ates":
				d.top.siperlik(true, 0.01)
				await d.bekle_gercek(0.4)
				d.efekt.top_ates(d.top.agiz(), 1.0)
				await d.bekle_gercek(0.22)
			"duman":
				d.efekt.duman_kalinti(d.top.agiz())
				await d.bekle_gercek(1.6)
			"vurus":
				d.efekt.sur_vur(d.saha.hedef + Vector3(0, 0, 1.3), 2.0)
				d.yikim.vur(int(d.kopru.param("asama", "0")) + 1, d.saha.hedef)
				d.efekt.cokme_tozu(Vector3(d.yikim.position.x, d.saha.ova_y, 17.0), 7.0, 1.0)
				await d.bekle_gercek(float(d.kopru.param("an", "1.3")))
			"":
				await d.bekle_gercek(0.6)
			_:
				if olay.begins_with("klip="):
					_klip(d, olay.trim_prefix("klip="))
					await d.bekle_gercek(0.6)
				else:
					d.kalabalik.olay(olay)
					await d.bekle_gercek(0.9 if film == 1 else 0.1)
		print("OLC GOR %s cizim=%d ucgen=%d" % [b.get_slice(":", 0), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
		if d.kopru.param("dokum") == "kisi":
			Olcer.kisiler(d.saha)
		if d.kopru.param("say") != "":
			await _dokum(d, b.get_slice(":", 0))
		for i in film:
			await KareGonder.cek(d, ad.replace("@", "_").replace("+", "2") + (str(i) if film > 1 else ""))
			if film > 1:
				if olay != "":
					print("OLC OLAY %s %d %s" % [olay, i, d.kalabalik.ozet()])
				await d.bekle_gercek(0.35)
	_son(d)


static func _son(d: Demo) -> void:
	print("OLC BITTI")
	if not OS.has_feature("web"):
		d.get_tree().quit()


## ?gor=yuk: kalabalığın kare payı. Üç bakışta: açık, donmuş (betiği koşmaz, çizilir), gizli; ortanca kare süresi (ms) ve betiğin kare başına süresi (µs)
static func _yuk(d: Demo) -> void:
	var tp: Array = Figuran._toplu.values().filter(func(t) -> bool: return is_instance_valid(t))
	var kisi := 0
	for t in tp:
		kisi += t.kisiler.size()
	var ortanca := func() -> float:
		var en := INF      # makinede başka iş varken de sınansın: 6 öbeğin en iyi ortancası
		for b in 6:
			var l := []
			var son := Time.get_ticks_usec()
			for i in 50:
				await d.get_tree().process_frame
				var an := Time.get_ticks_usec()
				l.append(an - son)
				son = an
			l.sort()
			en = minf(en, l[25] / 1000.0)
		return en
	for b: Array in [["bas", Vector3(2.9, 1.66, 10.4), Vector3(0, 1.2, -8)], ["orta", Vector3(-6, 1.66, 3), Vector3(-12, 1, -6)], ["sur", Vector3(-9, 9, -88), Vector3(-9, 5, -118)]]:
		d.oyuncu.kam.global_transform = Transform3D(Basis.IDENTITY, d.top.position + b[1]).looking_at(d.top.position + b[2], Vector3.UP)
		await d.bekle_gercek(0.8)
		var hep: float = await ortanca.call()
		var ciz := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		for t in tp:
			t.set_process(false)
		d.kalabalik.set_process(false)
		var us := [INF, INF]
		for b2 in 6:
			var u2 := [0, 0]
			for i in 24:
				await d.get_tree().process_frame
				var a := Time.get_ticks_usec()
				for t in tp:
					t._process(0.016)
				var c := Time.get_ticks_usec()
				d.kalabalik._process(0.016)
				u2[0] += c - a
				u2[1] += Time.get_ticks_usec() - c
			us = [minf(us[0], u2[0] / 24.0), minf(us[1], u2[1] / 24.0)]
		if d.kopru.param("ayri") != "":      # &ayri=1: hangi küme, hangi topluluk
			var hepsi: Array = d.kalabalik._kume
			var o := ""
			for q: Dictionary in hepsi:
				d.kalabalik._kume = [q]
				var a := Time.get_ticks_usec()
				for i in 200:
					d.kalabalik._process(0.0005)
				o += "%s(%d)=%.0f " % [q["d"]["ad"], q["l"].size(), (Time.get_ticks_usec() - a) / 200.0]
			d.kalabalik._kume = hepsi
			print("OLC YUK kume us: ", o)
			o = ""
			for t in tp:
				var sy: int = t.seyrek
				t.seyrek = 1
				var a := Time.get_ticks_usec()
				for i in 100:
					t._process(0.0005)
				o += "%s(%d/%d)=%.0f " % [t.name.trim_prefix("Topluluk_"), t.gorunen, t.kisiler.size(), (Time.get_ticks_usec() - a) / 100.0]
				t.seyrek = sy
			print("OLC YUK topluluk us (seyreksiz): ", o)
		var don: float = await ortanca.call()
		for t in tp:
			t.visible = false
		var giz: float = await ortanca.call()
		var ciz2 := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		for t in tp:
			t.visible = true
			t.set_process(true)
		d.kalabalik.set_process(true)
		print("OLC YUK %s kisi=%d topluluk=%d hep=%.1f donuk=%.1f gizli=%.1f ms, topluluk=%d kalabalik=%d us, cizim=%d gizliyken=%d" % [b[0], kisi, tp.size(), hep, don, giz, us[0], us[1], ciz, ciz2])
	_son(d)


## ?gor=carp: oyuncu yakındaki her kişinin üstüne 12 yönden yürütülür; ayağı kişiye en çok ne kadar yaklaştı, öbür yana geçebildi mi
static func _carp(d: Demo) -> void:
	for a: String in Figuran._toplu:
		var tp = Figuran._toplu[a]
		if not is_instance_valid(tp) or tp.seyrek > 1:
			continue
		for k in tp.kisiler:
			var az := 9.0
			var gecen := 0
			for i in 12:
				var y := Vector3(sin(i * TAU / 12.0), 0, cos(i * TAU / 12.0))
				var p: Vector3 = k.yer - y * 2.0
				for j in 70:
					p = d.oyuncu._it(p, y * 0.06)
					az = minf(az, Vector2(p.x - k.yer.x, p.z - k.yer.z).length())
				if (p - k.yer).dot(y) > 0.7:
					gecen += 1
			print("OLC CARP %s (%.1f %.1f) enyakin=%.2f gecen=%d/12" % [a, k.yer.x - d.top.position.x, k.yer.z - d.top.position.z, az, gecen])
	_son(d)


static func _klip(d: Demo, l: String) -> void:
	for q in l.split("~", false):
		var a := q.split("/")
		var f: Figuran = d.kisiler[a[0]]
		f.set_process(false)
		f.k.oyna(a[1], 0.0, 0.0, true)
		f.k.faz = float(a[2])
		f.k.yer = d.saha.yer(Vector3(float(a[3]), 0, float(a[4])))
		f.k.yon = deg_to_rad(float(a[5]))


## Yağ da aksın diye bir süre her karede döker
static func _dok(d: Demo) -> void:
	var sn := 0.0
	while sn < 1.3:
		await d.kare_bekle()
		sn += d.dt
		var ag := d.oyuncu.el.agiz()
		var v := d.dokme.vurus(ag, -d.oyuncu.kam.global_transform.basis.z)
		if not v.is_empty():
			d.dokme.dok(ag, v, d.dt)
			d.top.islat(v["z"], d.dt)
			if randf() < d.dt * 11.0:
				d.dokme.buhar(d.top.pivot.global_transform * d.top.yuzey(v["aci"] + randf_range(-0.25, 0.55), v["z"] + randf_range(-0.34, 0.34), 0.14), 0.95, 0.40)


## Tutuş denemesi: sayfanın yanındaki poz.json (varsa) El.TUT'un üstüne yazılır; yeniden yapım gerekmez.
##   {"testi": {"yer": [x,y,z], "sag": {"n": […], "k": -60}}, "tokmak@": [x,y,z, dönüş…]}
static func _poz() -> Dictionary:
	if not OS.has_feature("web") or d_yok():
		return {}
	var y: Variant = JavaScriptBridge.eval("(function(){try{var x=new XMLHttpRequest();x.open('GET','poz.json?'+Date.now(),false);x.send();return x.status==200?x.responseText:''}catch(e){return ''}})()", true)
	var j: Variant = JSON.parse_string(str(y)) if str(y) != "" else null
	if not j is Dictionary:
		return {}
	for k: String in j:
		if El.TUT.has(k):
			_yaz(El.TUT[k], j[k])
	return j


static func d_yok() -> bool:
	return Demo.o.kopru.param("poz") != "1"


static func _yaz(h: Dictionary, k: Dictionary) -> void:
	for a: String in k:
		var v: Variant = k[a]
		if v is Dictionary and h.get(a) is Dictionary:
			_yaz(h[a], v)
		elif v is Array and v.size() == 3:
			h[a] = Tanim.v3(v)
		elif v is Dictionary:
			h[a] = {}
			_yaz(h[a], v)
		else:
			h[a] = v


## Koşan bölüğe arkadan ve yandan bakış
static func _kosu(d: Demo, n: int) -> void:
	var ks := Kosucu.new()
	d.add_child(ks)
	ks.kur((d.tanim["kosucular"] as Array)[0], d.saha)
	ks.dizil()
	var yer := [Vector3(2.5, 0, 119.0)]
	ks.oyuncu = func() -> Vector3: return yer[0]
	var k := d.oyuncu.kam
	k.fov = 70.0
	for i in n:
		if i == 1:
			ks.kos()
		if i == n - 2:
			ks.sin(yer[0] + Vector3(0, 0, -6), 7.0)
		if i == n - 1:
			ks.geri()
		var bit := Time.get_ticks_msec() + 900
		while Time.get_ticks_msec() < bit:
			if i > 0:
				yer[0].z -= 5.0 * d.get_process_delta_time()
			yer[0].y = d.saha.zemin_y(yer[0].x, yer[0].z)
			k.global_transform = Transform3D(Basis.IDENTITY, yer[0] + Vector3(0, 1.66, 0)).looking_at(yer[0] + Vector3(-1.5 if i % 2 else 3.0, 1.2, -9.0), Vector3.UP)
			await d.get_tree().process_frame
		print("OLC KOSU %d ilk=%.2f cizim=%d ucgen=%d" % [i, ks.ilk(), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
		await KareGonder.cek(d, "kosu%d" % i)
	_son(d)


## ?say=1: bu bakışta üçgen ve çizim kimden geliyor. Her öbek sırayla gizlenir, aradaki fark yazılır (gölge geçişleri dahil).
## ?say=batarya,Kalabalik: adı yazılan öbeğin çocukları da tek tek sayılır
static func _dokum(d: Demo, ad: String) -> void:
	var l: Array[Node3D] = []
	for n: Node in d.get_children() + d.saha.get_children() + d.oyuncu.kam.get_children():
		if n is Node3D and n != d.saha and n != d.oyuncu and not n is Camera3D and not n is Light3D and (n as Node3D).visible:
			l.append(n)
	for q: Node3D in l.duplicate():
		if str(q.name).to_lower() in d.kopru.param("say").to_lower().split(","):
			for c: Node in q.get_children():
				if c is Node3D and (c as Node3D).visible:
					l.append(c)
	var hep := await _sayi(d)
	var s: Array = []
	for n in l:
		n.visible = false
		var x := await _sayi(d)
		n.visible = true
		if hep[0] - x[0] > 1500 or hep[1] - x[1] > 1:
			s.append([hep[0] - x[0], hep[1] - x[1], n.name])
	s.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("OLC SAY %s hepsi=%d/%d  %s" % [ad, hep[0], hep[1], "  ".join(s.map(func(a: Array) -> String: return "%s:%d/%d" % [a[2], a[0], a[1]]))])


static func _sayi(d: Demo) -> Array:
	for i in 3:
		await d.get_tree().process_frame
	await RenderingServer.frame_post_draw
	return [int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))]
