class_name Isit
extends RefCounted
## ISITMA: perde arkasında her görüntü bir kez çizilir ki ilk ateşte donmasın. İki basamak:
##   1) Gölgelendiriciler oyun inerken kabukta koşut derlenir (kabuk/derle.js + derleme.json.gz); burada bitmesi beklenir, çubuk ilerler.
##   2) Demonun gezdiği bakışlar, efektler, eldeki eşyalar, gediğin bütün aşamaları bir kez çizilir (dokular ekran kartına gider).
## Demoda tek ışık hâli var: güneş + gölge (patlama ışığı ortamla yapılır, bak: Efekt.isik). Nokta ışık eklenirse hali() listesine girer.
## Gölgelendirici, ışık ya da motor değişince: bash alet/kaydet.sh (listeyi yeniler).
## ?dokum=1 kare sürelerini, ?dokum=2 her görüntünün ayrı ayrı derleme süresini yazar.

const HAL := ["gunes"]
static var _betik: Array = []      # adım betikleri burada açılır ve tutulur: "Başla" denince ya da adım değişince dosya açılıp derlenmesin

static func kos(d: Demo, bildir: Callable) -> void:
	var bas := Time.get_ticks_msec()
	for a: Dictionary in d.tanim["adimlar"]:
		var y := "res://kod/adim/%s.gd" % a["tur"]
		if ResourceLoader.exists(y):
			_betik.append(load(y))
	var t := d.top
	var e := d.efekt
	var kam := d.oyuncu.kam
	var ust := func(p: Vector3) -> Array: return [p + Vector3(0, 1.66, 0), t.position + Vector3(0, 1.2, 0)]
	var gor := [
		ust.call(d.saha.nokta("oyuncu")),
		ust.call(d.saha.nokta("agiz_yani")),
		[d.saha.nokta("nisan") + Vector3(0, 2.4, 3), t.position + Vector3(0, 1.5, -2)],
		[t.position + Vector3(4, 2.5, -6), t.position + Vector3(0, 2, 30)],
		[t.position + Vector3(2.6, 2.3, -4.6), t.position + Vector3(0.9, 1.6, -2.2)],      # çatlak, bant: ordugâha doğru
		[t.position + Vector3(0.4, 2.1, -6.0), t.position + Vector3(0, 1.5, -4.4)],          # ağzın önü
		[t.position + Vector3(-2.5, 2.1, -5.8), t.position + Vector3(0.1, 1.3, -4.4)],
		[t.position + Vector3(2.3, 1.7, -2.0), t.position + Vector3(0, 1.6, -2.4)],
		[Vector3(d.saha.hedef.x + 3, 4, float(d.saha.sur["dis_z"][1]) + 16.0), d.saha.hedef],
	]
	d.oyuncu.set_process(false)
	var n := 0
	var enuz := 0
	while d.kopru.derleme() < 1.0:
		bildir.call(d.kopru.derleme() * 0.7)
		await d.get_tree().process_frame
	var bek := Time.get_ticks_msec() - bas
	for el: String in El.TUT:      # eldeki eşyalar ve kollar
		d.oyuncu.el.esya(el).visible = true
	d.oyuncu.el._sag.visible = true
	d.oyuncu.el._sol.visible = true
	t.bant_sar(3)
	t.gulle.visible = true
	if d.kopru.param("dokum") == "2":
		await _tek_tek(d)
	for hal in HAL.size():
		for g: Array in gor:
			kam.global_transform = Transform3D(Basis.IDENTITY, g[0]).looking_at(g[1], Vector3.UP)
			t.gulle.global_position = g[0].lerp(g[1], 0.5)
			var p: Vector3 = g[0].lerp(g[1], 0.35)
			e.puf(p, Vector3.ZERO, 1.0, 2.0, 9.0, Color.WHITE)
			e.alev(p, 1.0, 9.0)
			e.kirik(p, Vector3.ZERO, 0.3, Color.WHITE, 9.0)
			d.dokme.buhar(p, 1.0)
			d.dokme.isima(1.0)
			d.dokme.golge(p + Vector3(0, -0.4, 0), 1.0, 0.5)
			d.dokme.dok(p, {"yer": p, "aci": 1.0, "z": -2.4, "sure": 0.3, "hiz": Vector3(0.5, 0, 0)}, 0.5)
			d.nisangah.goster(t.yol(d.yikim.kalan_simdi), d.saha.hedef, t)
			d.nisangah.yer_halka(p, 2.0, 0.5)
			d.yikim.hepsi()
			for k in 2:
				var x := Time.get_ticks_msec()
				await d.get_tree().process_frame
				await RenderingServer.frame_post_draw
				enuz = maxi(enuz, Time.get_ticks_msec() - x)
				if d.kopru.param("dokum") == "1":
					print("OLC ISIT hal=%d bakis=%d kare=%d %d ms" % [hal, gor.find(g), k, Time.get_ticks_msec() - x])
			n += 1
			bildir.call(0.7 + 0.3 * n / float(gor.size() * HAL.size()))
	d.dokme.isima(0.0)
	d.dokme.golge(Vector3.ZERO, 0.0, 0.0)
	d.yikim.kur_asama(0)
	t.bant_sar(0)
	t.gulle.visible = false
	d.nisangah.gizle()
	d.nisangah.yer_halka(Vector3.ZERO, 0.0, 0.0)
	d.oyuncu.el.birak()
	e.temizle()
	d.oyuncu.set_process(true)
	print("OLC ISITMA %d ms (derleme beklendi %d ms), en uzun kare %d ms" % [Time.get_ticks_msec() - bas, bek, enuz])


## Ekran kartı da yetişsin: çizim komutları tarayıcıda sıraya girer, "bitti" dendikten sonra birkaç yüz ms daha sürebilir ve ilk hamlede
## takılma olarak görünürdü (ölçüldü: 200 ms). Üst üste 6 kısa kare gelene dek (en çok 2 sn) perde inik beklenir.
static func durul(d: Demo) -> void:
	var bas := Time.get_ticks_msec()
	var iyi := 0
	while iyi < 6 and Time.get_ticks_msec() - bas < 2000:
		var x := Time.get_ticks_msec()
		await d.get_tree().process_frame
		await RenderingServer.frame_post_draw
		d.kopru.ekran_bekle()
		iyi = iyi + 1 if Time.get_ticks_msec() - x < 34 else 0
	print("OLC DURULMA %d ms" % (Time.get_ticks_msec() - bas))


## Hangi görüntü ne kadar derleniyor: hepsi gizlenir, teker teker açılır
static func _tek_tek(d: Demo) -> void:
	var l: Array[Node] = d.find_children("*", "GeometryInstance3D", true, false)
	var gor := {}
	for n: GeometryInstance3D in l:
		gor[n] = n.visible
		n.visible = false
	d.oyuncu.kam.global_transform = Transform3D(Basis.IDENTITY, d.saha.nokta("nisan") + Vector3(0, 9, 14)).looking_at(d.top.position + Vector3(0, 1.5, -20), Vector3.UP)
	for n: GeometryInstance3D in [null] + l:
		if n:
			n.visible = true
		var x := Time.get_ticks_msec()
		await d.get_tree().process_frame
		await RenderingServer.frame_post_draw
		x = Time.get_ticks_msec() - x
		if x > 40:
			print("OLC DERLE %d ms %s" % [x, str(n.get_path()) if n else "gok"])
	for n: GeometryInstance3D in l:
		n.visible = gor[n]
