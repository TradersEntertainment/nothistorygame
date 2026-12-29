extends RefCounted
## ADIM top_atis: nişan al, ateşle, gülleyi izle. İsabet edene dek sürer; "iska_yardim" ıskadan sonra usta nişanı kendisi düzeltir.
## Ayarlar: asama (isabette gediğin aşaması), dolu, doldur: "yamak", bas_aci [yön, yükseklik], bak: {"care": {"birak": "yarim"}}, sözler.

var d: Demo
var a: Dictionary
var t: Top
var _iy := 0.0
var _ie := 0.0
var _nisanda := false
var _yolu := {}
var _gicir := 0.0


func hazirla(p: Demo, ad: Dictionary) -> void:
	p.yikim.kur_asama(ad["asama"])
	p.durum["isabet"] = int(p.durum.get("isabet", 0)) + 1
	p.oyuncu.isinla(p.saha.nokta("nisan"), p.saha.hedef)


func kos(p: Demo, ad: Dictionary) -> void:
	d = p
	a = ad
	t = d.top
	t.barut = 1.0
	for k: String in a.get("bak", {}):
		if a["bak"][k].get(d.durum.get(k, "")) == "yarim":
			t.barut = d.tanim["top"]["yari_barut"]
	d.soz.de(a.get("bas_soz", []))
	d.herkes_yerine()      # ateş ederken ağzın önünde kimse kalmaz
	t.sogu(7.0)
	if a.get("doldur", "") == "yamak":
		await _yamak_dolduruyor()
	var iska := 0
	_iy = a["bas_aci"][0]
	_ie = a["bas_aci"][1]
	if not a.get("dolu", false):
		_iy = t.yon
		_ie = maxf(t.aci, 0.0)
	while true:
		await _nisan(iska >= int(a["iska_yardim"]))
		if await _ates():
			break
		iska += 1
		await _yeniden(iska)
	d.durum["isabet"] = int(d.durum.get("isabet", 0)) + 1
	d.oyuncu.isinla(d.saha.nokta("nisan"), t.position + Vector3(2.6, 1.5, -8.0))
	d.oyuncu.serbest(0.001)
	await d.gos.perde(0.0, 0.3)
	d.efekt.duman_kalinti(t.agiz())
	d.ses.cal("sevinc", 0.0)
	for k: String in d.kisiler:
		(d.kisiler[k] as Figuran).yap("sevin", 5.0)
	d.kalabalik.olay("isabet")
	d.soz.bekle = false
	d.soz.de([a["isabet_soz"]])
	d.kare_sonra(a["ad"] + "_sevinc", 1.2)
	if a.get("son", false):
		await d.bekle(1.0)
		await d.soz.bitsin()


# ------------------------------------------------------------------ nişan
func _kam(dt: float) -> Transform3D:
	var k: Dictionary = d.tanim["top"]
	if _nisanda:
		_iy = clampf(_iy - d.girdi.bakis.x * float(k["fare_yon"]) - d.girdi.yon.x * float(k["tus_yon"]) * dt, -float(k["yon_sinir"]), float(k["yon_sinir"]))
		_ie = clampf(_ie - d.girdi.bakis.y * float(k["fare_aci"]) + d.girdi.yon.y * float(k["tus_aci"]) * dt, k["aci"][0], k["aci"][1])
	var hizli := 1.0 - exp(-6.5 * dt)      # tonlarca tunç: isteğin arkasından gelir
	var on := Vector2(t.yon, t.aci)
	t.yon = lerpf(t.yon, _iy, hizli)
	t.aci = lerpf(t.aci, _ie, hizli)
	t.yaz()
	_gicir += on.distance_to(Vector2(t.yon, t.aci))
	if _gicir > 2.6:
		_gicir = 0.0
		d.ses.cal("gicir", -15.0, 0.8)
	var b := Basis(Vector3.UP, deg_to_rad(t.yon))
	return Transform3D(b * Basis(Vector3.RIGHT, deg_to_rad(t.aci * 0.5 + 0.4)), t.position + b * Vector3(k["nisan_yan"], k["nisan_yuk"], k["nisan_geri"]))


func _nisan(yardim: bool) -> void:
	d.el_birak()
	d.gos.arti = false
	d.gos.isaret = Vector3.INF
	d.gos.liste("UI_GUN_TITLE", ["UI_GUN_POWDER", "UI_GUN_WAD", "UI_GUN_BALL", "UI_GUN_RAM", "UI_GUN_AIM", "UI_GUN_FIRE"], 4)
	d.gos.hedef(Tanim.s("D_NISAN_YARIM") if t.barut < 0.99 else Tanim.s("D_NISAN_HEDEF") % int(a["asama"]))
	t.siperlik(true)
	d.oyuncu.kamera(_kam, 0.45)
	d.oyuncu.fov = d.tanim["top"]["nisan_gorus"]
	var c := t.cozum()
	if yardim:      # usta nişanı düzeltir: oyuncuya yalnız ateş kalır
		_nisanda = false
		_iy = c.x
		_ie = c.y
		d.gos.ipucu(Tanim.s("D_NISAN_USTA"))
	else:
		_nisanda = true
		d.gos.ipucu(Tanim.s("D_NISAN_TUS"))
	var sn := 0.0
	var iste := false
	d.kare_sonra(a["ad"] + "_nisan", 1.4)
	while true:
		await d.kare_bekle()
		sn += d.dt
		_yolu = t.yol(d.yikim.kalan_simdi)
		d.gos.isaret = d.saha.hedef + Vector3(0, 7.5, 0)
		d.nisangah.goster(_yolu, d.saha.hedef, t)
		d.istek = {"nisan": c, "simdi": Vector2(_iy, _ie), "ates": true}
		iste = iste or sn > 0.5 and d.girdi.yap()
		if iste and (d.agiz_bos() or sn > 5.0):      # tuş unutulmaz: ağzın önündeki çekilir çekilmez ateşlenir
			break
	d.istek = {}
	_nisanda = false
	_iy = t.yon
	_ie = t.aci
	d.nisangah.gizle()
	d.gos.ipucu("")
	d.gos.liste("", [], -1)


# ------------------------------------------------------------------ ateş ve gülle
var _gk := Vector3.ZERO      # gülle kamerasının yeri
var _gb := Vector3.ZERO      # baktığı nokta
var _p := Vector3.ZERO
var _vurdu := -1.0


func _gulle_kam(dt: float) -> Transform3D:
	var v: Vector3 = _yolu["v"]
	var on := v.normalized()
	var son: Vector3 = _yolu["yer"]
	if _vurdu < 0.0:
		var ist := _p - on * 6.5 + Vector3(1.6, 1.7, 0)
		ist.z = maxf(ist.z, son.z + 17.0)
		_gk = _gk.lerp(ist, 1.0 - exp(-14.0 * dt))
		_gb = _gb.lerp(_p + on * 4.0, 1.0 - exp(-16.0 * dt))
	else:
		_vurdu += dt
		_gk += Vector3(0.35, 0.22, 1.5 * exp(-_vurdu * 1.2)) * dt
		_gb = _gb.lerp(Vector3(lerpf(son.x, d.saha.hedef.x, 0.5) if _yolu["isabet"] else son.x, son.y + (0.6 if _yolu["isabet"] else 1.0), son.z), 1.0 - exp(-5.0 * dt))
	return Transform3D(Basis.IDENTITY, _gk).looking_at(_gb, Vector3.UP)


func _ates() -> bool:
	var k: Dictionary = d.tanim["top"]
	_yolu = t.yol(d.yikim.kalan_simdi)
	# fitil
	d.soz.sus()
	d.soz.bekle = true
	d.gos.isaret = Vector3.INF
	d.gos.buyuk(Tanim.s("UI_GUN_FIRE"), Gosterge.ALTIN, 0.7)
	d.ses.cal("fitil", -6.0)
	d.kalabalik.olay("gulle")      # surun o yerindekiler kaçışır: gülle kimsenin üstüne düşmez
	var f := 0.0
	var son := 0.0
	while f < float(k["fitil"]):
		await d.kare_bekle()
		f += d.dt
		if f - son > 0.05:
			son = f
			d.efekt.kivilcim(t.pivot.global_transform * Vector3(0, 0.95, 3.6), 2)
	# patlama
	d.ses.cal("top", 3.0, lerpf(1.10, 1.0, t.barut))
	d.ses.cal("gumbur", 0.0, 0.9)
	d.ses.kis(-12.0, 2.6)
	d.kalabalik.olay("ates")
	d.efekt.top_ates(t.agiz(), lerpf(0.6, 1.0, inverse_lerp(0.5, 1.0, t.barut)))
	t.tep()
	d.kare(a["ad"] + "_ates")
	d.kare_sonra(a["ad"] + "_ates2", 0.12)
	d.gos.hedef("")
	await d.bekle_gercek(0.34)      # alevi ve dumanı görecek kadar; gülle bu arada yoldadır
	# gülle kamerası
	d.oyuncu.fov = d.tanim["top"]["gulle_gorus"]
	_vurdu = -1.0
	var sure: float = _yolu["t"]
	var v: Vector3 = _yolu["v"]
	_p = t.konum(_yolu["p"], v, 0.16)
	var yn := v.normalized()
	_gk = _p + yn * 1.0 + Vector3(2.4, 2.6, 0)
	_gb = _p + yn * 14.0
	d.oyuncu.kamera(_gulle_kam, 0.12)
	d.efekt.yavas(0.5, sure / 0.5 + 0.2)
	t.gulle.visible = true
	var x := 0.16
	var iz := 0.0
	var gecti := false
	while x < sure:
		x = minf(sure, x + d.dt)
		_p = t.konum(_yolu["p"], v, x)
		t.gulle.global_position = _p
		t.gulle.rotate_x(-9.0 * d.dt)
		iz += d.dt
		if iz > 0.03:
			iz = 0.0
			d.efekt.iz(_p - yn * 0.4, v)
		if not gecti and x > sure * 0.45:
			gecti = true
			d.ses.cal("gulle_gec", -2.0)
			d.saha.set_.zemin("gedik")      # sur dibinin ince zemin haritası
			d.kare(a["ad"] + "_gulle")
		await d.kare_bekle()
	t.gulle.visible = false
	return await _varis()


func _varis() -> bool:
	var yer: Vector3 = _yolu["yer"]
	_vurdu = 0.0
	var isabet: bool = _yolu["isabet"]
	print("OLC ATIS %s %s yer=(%.1f, %.1f, %.1f) yon=%.1f aci=%.1f barut=%.2f" % [a["ad"], "isabet" if isabet else "iska", yer.x, yer.y, yer.z, t.yon, t.aci, t.barut])
	if isabet:
		d.efekt.yavas(0.32, 0.75)
		d.efekt.sur_vur(yer, 1.0)
		d.ses.cal("gulle_duvar", 3.0, 0.92)
		d.ses.cal("top_uzak", -2.0, 0.8)
		d.yikim.vur(int(a["asama"]), yer)
		d.gos.buyuk(Tanim.s("UI_CREW_HIT"), Gosterge.ALTIN, 1.7)
		d.kare(a["ad"] + "_isabet")
		await d.bekle_gercek(0.22)
		d.ses.cal("cokme", 1.0, 0.95)
		d.efekt.cokme_tozu(Vector3(d.yikim.position.x, d.saha.ova_y, yer.z), 4.0 + 1.5 * int(a["asama"]), 0.5 * int(a["asama"]))
		await d.bekle_gercek(0.45)
		d.efekt.sarsinti(0.35)
		d.ses.cal("moloz", -3.0)
		d.kare_sonra(a["ad"] + "_gedik", 1.2)
		await d.bekle_gercek(2.3)
	else:
		if _yolu["tur"] == "sur" or _yolu["tur"] == "ic":
			d.efekt.sur_vur(yer, 0.6)
			d.ses.cal("gulle_duvar", 0.0)
		else:
			d.efekt.yer_vur(yer, 1.5)
			d.ses.cal("gulle_yer", 3.0)
		var sap: float = _yolu["sapma"]
		var kisa := yer.z - (d.saha.hedef.z + 1.3)
		var kisa_mi: bool = kisa > 1.0
		if _yolu["tur"] == "ic":
			d.gos.buyuk(Tanim.s("UI_CREW_LONG") % int(absf(kisa)), Color("ffb070"), 2.0)
		elif kisa_mi:
			d.gos.buyuk(Tanim.s("UI_CREW_SHORT") % int(kisa), Color("ffb070"), 2.0)
		else:
			d.gos.buyuk(Tanim.s("UI_CREW_WIDE") % int(absf(sap)), Color("ffb070"), 2.0)
		d.kare(a["ad"] + "_iska")
		await d.bekle_gercek(1.7)
		d.soz.bekle = false
		if kisa_mi:      # "Hendeğe düştü" yalnız kısa düşende
			d.soz.de([a["kisa_soz"]])
	d.efekt.yavas_bitir()
	await d.gos.perde(1.0, 0.16)
	d.saha.set_.zemin("yakin")
	d.oyuncu.fov = 0.0
	return isabet


## Iskadan sonra: yamaklar doldururken nişan yerinde beklenir (oyuncu yeniden doldurmaz, tempo düşmesin)
func _yeniden(_n: int) -> void:
	d.oyuncu.kamera(_kam, 0.001)
	d.gos.perde(0.0, 0.25)
	d.gos.ipucu(Tanim.s("D_YAMAK_DOLDURUR"))
	for i in 3:
		await d.bekle(0.55)
		d.ses.cal("harbi", -7.0, 0.95, t.agiz().origin)
	await d.bekle(0.3)


# ------------------------------------------------------------------ yamaklar doldurur, oyuncu topun arkasına geçer
func _yamak_dolduruyor() -> void:
	var y1: Figuran = d.kisiler.get("yamak1")
	var y2: Figuran = d.kisiler.get("yamak2")
	d.oyuncu.serbest()
	d.gos.arti = true
	d.gos.hedef(Tanim.s("UI_CREW_GO_AIM"))
	t.siperlik(false)
	for q: Array in [[y1, "agiz_sol"], [y2, "agiz_sag"]]:
		if q[0]: (q[0] as Figuran).yuru(d.saha.nokta(q[1]), true)
	var n := d.saha.nokta("nisan")
	var sn := 0.0
	var vur := 0
	var cekil := false
	while true:
		await d.kare_bekle()
		sn += d.dt
		var ak := d.oyuncu.yer.distance_to(n)
		d.gos.isaret = n + Vector3(0, 1.2, 0)
		if sn > 3.4 + vur * 0.8 and vur < 3:
			vur += 1
			d.ses.cal("harbi", -5.0, 0.95, t.agiz().origin)
			for k: Figuran in [y1, y2]:
				if k and not k.yuruyor():
					k.bak(t.agiz().origin)
					k.sur()
		if not cekil and sn > 5.7:      # nişandan önce ağzın önünden çekilirler
			cekil = true
			d.herkes_yerine()
		var hazir := sn > 6.6 and not d.soz.suruyor() or sn > 10.0
		d.gos.ipucu("[E]  " + Tanim.s("UI_GUN_AIM") if ak < 2.2 and hazir else Tanim.s("D_YAMAK_DOLDURUR") if ak < 2.2 else "")
		d.istek = {"git": n, "bak": d.saha.hedef, "yakin": 1.2, "yap": hazir}
		if ak < 2.2 and hazir and d.girdi.yap():
			break
	d.herkes_yerine()
	d.gos.ipucu("")
	d.ses.cal("sec", -10.0)
