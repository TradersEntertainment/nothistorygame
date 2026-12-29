extends RefCounted
## ADIM geri_sar: kare geri akar. Taşlar yerine döner, gülle gedikten namluya uçar, gece gündüze sarar, duman namluya çekilir; demo başladığı
## namluda biter. Boşluk geçer. Ayarlar: tas_sn, ucus_sn, son [kamera x,y,z, bakış x,y,z] (topun yereli)

const Don := preload("res://kod/adim/don.gd")

var d: Demo
var _hiz := 0.0
var _kat: CanvasLayer


func kos(p: Demo, a: Dictionary) -> void:
	d = p
	var g: GeceSavasi = await GeceSavasi.al(d)
	var sv := g.savrulma
	var T: float = sv.a["don"]
	var o := d.oyuncu
	d.istek = {}
	d.gos.ipucu("")
	d.gos.arti = false
	sv.gor(true)
	_serit()
	d.ses.muzik("", 0.3)
	d.ses.cal("geri", 1.0)
	d.soz.de(a.get("soz", []))      # denetçi "geri sarıyoruz" derken sahne zaten akmaya başlar
	d.kare_sonra("geri_tas", 0.55)
	# taşlar, oklar, Tolga: geriye
	var bas := o._son_durus
	var dur := Don.durus(sv, Vector2.ZERO)
	var s := {"u": 0.0}
	o.kamera(func(_x: float) -> Transform3D: return bas.interpolate_with(dur, smoothstep(0.0, 1.0, s["u"])), 0.001)
	var gec := false
	while float(s["u"]) < 1.0 and not gec:
		await d.kare_bekle()
		s["u"] = minf(1.0, float(s["u"]) + d.dt / float(a["tas_sn"]))
		_hiz = float(s["u"])
		sv.yaz(T * (1.0 - pow(float(s["u"]), 1.7)))
		gec = d.girdi.basildi("gec")
	# gülle geriye: kamera onun ardında, sur küçülür, namlu büyür
	sv.gor(false)
	var ag := d.top.agiz()
	var p1 := ag.origin
	var p0 := Tanim.v3(sv.a["patlama"])
	var gm := d.top.gulle
	gm.visible = true
	gm.top_level = true
	var r := {"u": 0.0, "k": dur.origin, "gece": true}
	var yer := func(w: float) -> Vector3: return p0.lerp(p1, w) + Vector3(0, sin(w * PI) * 9.0, 0)
	o.fov = 72.0
	d.kare_sonra("geri_gulle", 0.7)
	o.kamera(func(_x: float) -> Transform3D:
		var u: float = r["u"]
		var w := u * u * (3.0 - 2.0 * u)
		var b: Vector3 = yer.call(w)
		var ard: Vector3 = yer.call(maxf(0.0, w - 0.02)) + Vector3(0.55, 0.75, -1.5)
		return Transform3D(Basis.IDENTITY, ard).looking_at(b.lerp(p1, 0.10), Vector3.UP), 0.12)
	while float(r["u"]) < 1.0 and not gec:
		await d.kare_bekle()
		r["u"] = minf(1.0, float(r["u"]) + d.dt / float(a["ucus_sn"]))
		var u: float = r["u"]
		gm.global_position = yer.call(u * u * (3.0 - 2.0 * u))
		gm.rotate_x(-d.dt * 9.0)
		if r["gece"]:
			NoktaIsik.koy("gulle", gm.global_position + Vector3(0.6, 1.4, -2.0), 8.0, Color(1.0, 0.72, 0.45), 1.8, 0.0, true)
		if r["gece"] and u > 0.42:
			r["gece"] = false
			_gunduz(g)
		gec = d.girdi.basildi("gec")
	if r["gece"]:
		_gunduz(g)
	gm.top_level = false
	gm.visible = false
	# duman ve alev namluya çekilir
	var ile := -ag.basis.z
	for i in 14:
		var q := p1 + ile * randf_range(3.0, 9.0) + Vector3(randf_range(-2.4, 2.4), randf_range(-0.6, 2.6), 0)
		d.efekt.puf(q, (p1 - q) * 2.6, randf_range(3.0, 5.0), 0.5, 0.75, Efekt.DUMAN * randf_range(0.8, 0.95), 0.75, 0.0, 0.0, 1.8, 0.0)
	d.ses.cal("top", -8.0, 1.5)
	d.efekt.sarsinti(0.35)
	var n: Array = a["son"]
	var c0 := d.saha.top_yeri + Vector3(n[0], n[1], n[2])
	var c1 := d.saha.top_yeri + Vector3(n[3], n[4], n[5])
	var z := {"t": 0.0}
	o.fov = float(a.get("son_gorus", 46.0))
	o.kamera(func(x: float) -> Transform3D:
		z["t"] += x
		return Transform3D(Basis.IDENTITY, c0.lerp(c1, 0.10 * (1.0 - exp(-float(z["t"]) * 0.25)))).looking_at(c1, Vector3.UP), 0.55)
	d.kare_sonra("geri_namlu", 1.0)
	var t := 0.0
	while t < 1.5:
		await d.kare_bekle()
		t += d.dt
		_hiz = maxf(0.0, 1.0 - t * 1.6)
	_kat.queue_free()
	d.soz.sus()
	d.durum["bitis_hazir"] = true


## Geceden gündüze: meşaleler söner, sur eski hâline döner, herkes topun başında
func _gunduz(g: GeceSavasi) -> void:
	NoktaIsik.kaldir("gulle")
	g.mesale.gor(false)
	g.hepsi("gizle")
	g.oklar.temizle()
	g.gunduzu_gizle(false)
	d.efekt.temizle()
	d.efekt.gece(false)
	d.saha.hal("gunduz")
	d.saha.set_.zemin("yakin")
	d.yikim.kur_asama(0)
	d.top.kor(0.0)
	d.top.catlak(0.0)      # zaman geri aktı: çatlak da bant da yok
	d.top.bant_sar(0)
	d.top.siperlik(true, 0.01)      # demo namlunun açık siperinde başlamıştı
	for k: String in d.kisiler:
		var f: Figuran = d.kisiler[k]
		f.isinla(d.saha.nokta(k))
		f.bak(d.saha.nokta("top"), true)
	d.ses.ortam("savas_uzak")


## Geri sarma şeritleri: ekranda kayan ince yatay bozulmalar (yeni gölgelendirici yok)
func _serit() -> void:
	_kat = CanvasLayer.new()
	_kat.layer = 1
	d.add_child(_kat)
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kat.add_child(c)
	c.draw.connect(func() -> void:
		var b := c.size
		var t := Time.get_ticks_msec() * 0.001
		var g := clampf(_hiz * 1.6, 0.0, 1.0)
		if g < 0.02:
			return
		for i in 5:
			var y := fposmod(t * (0.35 + i * 0.13) + i * 0.27, 1.2) * b.y - 40.0
			var h := 10.0 + 26.0 * fposmod(sin(i * 9.7) * 7.0, 1.0)
			c.draw_rect(Rect2(0, y, b.x, h), Color(1, 1, 1, 0.055 * g))
			for j in 7:
				var x := fposmod(sin(i * 37.0 + j * 11.3 + floor(t * 24.0) * 3.1) * 431.0, 1.0) * b.x
				c.draw_rect(Rect2(x, y + h * fposmod(j * 0.37, 1.0), 40.0 + 130.0 * fposmod(j * 0.61 + t * 3.0, 1.0), 2.0), Color(1, 1, 1, 0.42 * g))
		for y in range(0, int(b.y), 4):
			c.draw_rect(Rect2(0, y, b.x, 1.0), Color(0, 0, 0, 0.13 * g))
		var o := Vector2(b.x - 128.0, 58.0)
		for k in 2:      # geri sarma işareti
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(k * 30.0, 0), o + Vector2(k * 30.0 + 28.0, -18), o + Vector2(k * 30.0 + 28.0, 18)]), Color(1, 1, 1, 0.9 * g)))
	d.kare_oldu.connect(c.queue_redraw)
