extends RefCounted
## ADIM don: kendi doldurduğun topun güllesi gediğe düşer, Tolga savrulur ve KARE DONAR. Ses kesilir, künye çıkar, oyuncu fareyle çevresine bakar.
## Afiş ve "Kareyi kaydet" de bu karedir (Kopru.kare_tut). Sahne: tanım "gece_savasi" → "savrulma" (kod/savrulma.gd).
## Ayarlar: soz, kunye [ad, alt], muzik_son, sinir [yan°, yukarı°, aşağı°]. Boşluk konuşmayı geçer.

var d: Demo
var sv: Savrulma
var _yon := Vector2.ZERO       # farenin çevirdiği açı (rad)
var _gor := Vector2.ZERO
var _t := 0.0
var _akis := 0.0


func kos(p: Demo, a: Dictionary) -> void:
	d = p
	var g: GeceSavasi = await GeceSavasi.al(d)
	sv = g.savrulma
	var T: float = sv.a["don"]
	g.savas(false)
	if not g.bolukler[0].visible:      # doğrudan bu adımdan başlandı
		g.dizil()
	g.hepsi("gizle")
	g.oklar.temizle()
	d.efekt.temizle()
	d.gos.hedef("")
	d.gos.ipucu("")
	d.gos.isaret = Vector3.INF
	d.gos.arti = false
	d.soz.sus()
	d.istek = {}
	d.oyuncu.kilit = true
	sv.gor(true)
	sv.yaz(0.0)
	d.oyuncu.fov = sv.a["kamera"]["gorus"]
	d.oyuncu._fov = d.oyuncu.fov
	d.oyuncu.kamera(_kamera, 0.001)
	var bz := _beyaz()
	d.gos.perde(0.0, 0.05)
	d.ses.cal("patlama", 4.0)
	d.ses.cal("top", 0.0, 0.8)
	d.efekt.sarsinti(1.0)
	# çeyrek saniyelik patlama bir saniyeye yayılır, sonra durur
	var sn := 1.05
	var t := 0.0
	d.kare_sonra("don_a", 0.10)
	d.kare_sonra("don_b", 0.35)
	while t < sn:
		await d.kare_bekle()
		t += d.dt / maxf(Engine.time_scale, 0.05)
		var u := clampf(t / sn, 0.0, 1.0)
		sv.yaz(T * (1.0 - pow(1.0 - u, 2.4)))
		(bz.get_child(0) as ColorRect).color.a = maxf(0.0, 0.9 - t * 4.5)
	bz.queue_free()
	sv.yaz(T)
	d.ses.sus()
	d.efekt.sars = 0.0
	d.ses.cal("cinlama", -13.0)
	d.durum["don"] = true
	d.soz.yukari(true)      # künye sol altta, konuşma sol üstte, ipucu en altta: üst üste binmez
	d.gos.ipucu_alt(34)
	var k := _kunye(a["kunye"])
	await d.bekle_gercek(0.45)
	await _afis()
	d.kare("don_kare")
	d.gos.ipucu(Tanim.s("D_DON_BAK"))
	if a.has("muzik_son"):
		d.ses.muzik(a["muzik_son"], 2.5)
	d.soz.de(a["soz"])
	d.kare_sonra("don_soz", 1.5)
	var son := 0.0
	while d.soz.suruyor() or son < 0.35:
		await d.kare_bekle()
		son = 0.0 if d.soz.suruyor() else son + d.dt
		if _yon.length() > 0.5:
			d.gos.ipucu("")
	d.gos.ipucu("")
	d.gos.sol_ek = 0.0
	d.gos.ipucu_alt()
	d.soz.yukari(false)
	k.queue_free()


## Afiş karesi: künyeli, konuşma kartsız
func _afis() -> void:
	await d.kopru.kare_tut()


func _kamera(x: float) -> Transform3D:
	var q: Dictionary = sv.a["kamera"]
	var s: Array = q["sinir"]
	var f := deg_to_rad(float(d.oyuncu.a["fare"]))
	_yon.x = clampf(_yon.x - d.girdi.bakis.x * f, -deg_to_rad(s[0]), deg_to_rad(s[0]))
	_yon.y = clampf(_yon.y - d.girdi.bakis.y * f, -deg_to_rad(s[2]), deg_to_rad(s[1]))
	_gor = _gor.lerp(_yon, 1.0 - exp(-7.0 * x))
	_t += x
	_akis = 0.13 * (1.0 - exp(-_t * 0.14))      # hiç dokunmayan da çevreden ağır ağır dolaşır
	return durus(sv, _gor + Vector2(_akis, 0.0))


## Tolga'nın çevresindeki bakış: açı (yan, yukarı). Toprağın içine girmez
static func durus(s: Savrulma, ac: Vector2) -> Transform3D:
	var q: Dictionary = s.a["kamera"]
	var b := Tanim.v3(q["bak"])
	var v := Tanim.v3(q["goz"]) - b
	var yan := Vector3.UP.cross(v).normalized()
	v = Basis(Vector3.UP, ac.x) * (Basis(yan, ac.y) * v)
	var p := b + v
	p.y = maxf(p.y, s.saha.zemin_y(p.x, p.z) + 0.34)
	p.x = clampf(p.x, -6.5, 6.5)
	return Transform3D(Basis.IDENTITY, p).looking_at(b, Vector3.UP)


func _beyaz() -> CanvasLayer:
	var c := CanvasLayer.new()
	c.layer = 3
	d.add_child(c)
	var r := ColorRect.new()
	r.color = Color(1.0, 0.93, 0.80, 0.9)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(r)
	return c


func _kunye(k: Array) -> CanvasLayer:
	var c := CanvasLayer.new()
	c.layer = 1
	d.add_child(c)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 54
	v.anchor_bottom = 0.95
	v.alignment = BoxContainer.ALIGNMENT_END
	v.add_theme_constant_override("separation", 0)
	c.add_child(v)
	for q: Array in [[k[0], 104, Gosterge.ALTIN, d.gos.baslik, 18], [k[1], 27, Gosterge.KREM, d.gos.kalin, 9]]:
		var l := d.gos.etiket(Tanim.s(q[0]), q[1], q[2], q[3])
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.95))
		l.add_theme_constant_override("outline_size", q[4])
		v.add_child(l)
		d.gos.sol_ek = maxf(d.gos.sol_ek, 54.0 + l.get_minimum_size().x)
	v.modulate.a = 0.0
	v.position.x = -80.0
	var t := d.create_tween().set_parallel(true)
	t.tween_property(v, "modulate:a", 1.0, 0.12)
	t.tween_property(v, "offset_left", 54.0, 0.28).from(-60.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return c
