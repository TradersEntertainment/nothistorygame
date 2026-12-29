extends RefCounted
## ADIM top_atis: nişan al, ateşle, gülleyi izle. İsabet edene dek sürer; "iska_yardim" ıskadan sonra usta nişanı kendisi düzeltir.
## Ayarlar: asama (isabette gediğin aşaması), dolu, doldur: "yamak", bak: {"care": {"birak": "yarim"}}, sözler.
##   kay [yön, yükseklik]: nişan, tam barutun çözümünden bu kadar kaymış başlar (ilk atışta küçük: ilk tık isabettir)
##   vur [x, y]: bu atışın nişan noktası (gediğin ortasından x, dünya y)   yaricap: isabet halkası   guc: vuruşun büyüklüğü (ses, sarsıntı, toz, taş)
##   yara {sn, goz, goz2, bak, gorus}: isabetten sonra kameranın açılan yarada kaldığı süre (gerçek sn) ve yolu (surun vurulan yerine göre)

var d: Demo
var a: Dictionary
var t: Top
var _iy := 0.0
var _ie := 0.0
var _nisanda := false
var _yolu := {}
var _gicir := 0.0
var _hedef0 := Vector3.ZERO      # sahanın olağan nişan noktası (atış bitince geri konur)
var _guc := 1.0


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
	_guc = a.get("guc", 1.0)
	_hedef0 = d.saha.hedef
	if a.has("vur"):
		d.saha.hedef = Vector3(_hedef0.x + float(a["vur"][0]), a["vur"][1], _hedef0.z)
	t.a["yaricap"] = float(a.get("yaricap", t.a["yaricap"]))
	var ky: Array = a.get("kay", [0.0, 0.0])
	_iy = t.hedef_yon() + float(ky[0])      # tam barutun çözümü + kayma (yarım barutta namlunun ayrıca kalkması gerekir)
	_ie = float(t.a["tasarim_acisi"]) + float(ky[1])
	if not d.yikim.indi.is_connected(_indi):
		d.yikim.indi.connect(_indi)
	while true:
		await _nisan(iska >= int(a["iska_yardim"]))
		if await _ates():
			break
		iska += 1
		await _yeniden(iska)
	d.durum["isabet"] = int(d.durum.get("isabet", 0)) + 1
	d.yikim.indi.disconnect(_indi)
	d.saha.hedef = _hedef0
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
	var dur_sn := float(a.get("durgun", 12.0))
	d.gos.yardim("D_NISAN_USTA" if yardim else "D_YRD_NISAN", Vector3.INF, dur_sn)
	var bos := 0.0      # el sürülmeden geçen süre
	var dedi := false
	var iste := false
	d.kare_sonra(a["ad"] + "_nisan", 1.4)
	Film.belki(d, a["ad"] + "_nisan")
	while true:
		await d.kare_bekle()
		sn += d.dt
		bos = 0.0 if d.girdi.bakis.length() > 0.5 or d.girdi.yon.length() > 0.1 else bos + d.dt
		_yolu = t.yol(d.yikim.kalan_simdi)
		d.nisangah.goster(_yolu, d.saha.hedef, t)
		d.istek = {"nisan": c, "simdi": Vector2(_iy, _ie), "ates": true}
		if bos > dur_sn:      # bekleyene usta seslenir (büyük ipucu gosterge.gd'den gelir); çok beklerse nişanı da düzeltir
			if not dedi:
				dedi = true
				d.soz.de([a.get("durgun_soz", ["SPK_URBAN", "D9_URBAN_AGAIN"])])
			if bos > dur_sn + 9.0 and _nisanda:
				_nisanda = false
				_iy = c.x
				_ie = c.y
				d.gos.ipucu(Tanim.s("D_NISAN_USTA"))
				d.gos.yardim("D_NISAN_USTA", Vector3.INF, dur_sn)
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
var _hv := Vector3.ZERO      # güllenin vurduğu andaki hızı
const YARA := {"sn": 3.2, "goz": [5.0, 1.0, 19.0], "goz2": [3.0, 0.5, 15.0], "bak": [0.0, 0.0, 0.0], "gorus": 58.0}


func _gulle_kam(dt: float) -> Transform3D:
	var v: Vector3 = _yolu["v"]
	var on := v.normalized()
	var son: Vector3 = _yolu["yer"]
	if _vurdu < 0.0:
		var ist := _p - on * 6.5 + Vector3(1.6, 1.7, 0)
		ist.z = maxf(ist.z, son.z + (14.0 if _yolu["isabet"] or _yolu["tur"] in ["sur", "ic"] else 6.0))
		var hb := _p + on * 4.0
		if _yolu["tur"] == "asti":      # surların üstünden aşan gülle: kamera hendeğin önünde alçalır, güllenin sur ardında kayboluşunu izler
			ist.z = maxf(ist.z, 52.0)
			ist.y = minf(ist.y, lerpf(5.0, 18.0, smoothstep(56.0, 104.0, ist.z)))
			hb = hb if hb.z > -2.0 else Vector3(hb.x, 12.0, -2.0)
		_gk = _gk.lerp(ist, 1.0 - exp(-14.0 * dt))
		_gb = _gb.lerp(hb, 1.0 - exp(-16.0 * dt))
	else:
		var g := dt / maxf(Engine.time_scale, 0.05)
		_vurdu += g
		if _yolu["isabet"]:      # yarada kalır: geri açılıp yana kayar, toz açıldıkça sokulur
			var y: Dictionary = a.get("yara", YARA)
			var m := Vector3(_hedef0.x, _hedef0.y, d.saha.sur["dis_z"][1])
			var u := smoothstep(0.25, 1.0, _vurdu / float(y["sn"]))
			_gk = _gk.lerp(m + Tanim.v3(y["goz"]).lerp(Tanim.v3(y["goz2"]), u), 1.0 - exp(-2.4 * g))
			_gb = _gb.lerp(m + Tanim.v3(y["bak"]), 1.0 - exp(-3.0 * g))
		elif _yolu["tur"] == "asti":
			_gk = _gk.lerp(Vector3(son.x * 0.6 + 2.0, 4.4, 47.0), 1.0 - exp(-1.2 * g))
			_gb = _gb.lerp(Vector3(son.x, 13.0, -4.0), 1.0 - exp(-4.0 * g))
		else:      # ıskada seken güllenin ardından gider
			var ist := _p + Vector3(2.6, 2.4, 9.0)
			ist.z = maxf(ist.z, float(d.saha.sur["dis_z"][1]) + 13.0)
			ist.y = maxf(ist.y, d.saha.zemin_y(ist.x, ist.z) + 1.8)
			_gk = _gk.lerp(ist, 1.0 - exp(-1.5 * g))
			_gb = _gb.lerp(_p + Vector3(0, 0.6, 0), 1.0 - exp(-5.0 * g))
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
	var sn := 0.0
	while f < float(k["fitil"]):
		await d.kare_bekle()
		f += d.dt
		if f - sn > 0.05:
			sn = f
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
	# ayakta duran duvara iner: halkanın üstü önceki gediğe denk gelirse gülle boşluğu değil altındaki taşı bulur
	var son := Vector3.ZERO
	if _yolu["isabet"]:
		var yr: Vector3 = _yolu["yer"]
		son.y = minf(0.0, d.yikim.kalan_simdi(yr.x) - 0.5 - yr.y)
		_yolu["yer"] = yr + son
	_hv = v + Vector3(0, -float(k["yercekimi"]) * sure, 0)
	var x := 0.16
	var gecti := false
	while x < sure:
		x = minf(sure, x + d.dt)
		_p = t.konum(_yolu["p"], v, x) + son * smoothstep(0.7, 1.0, x / sure)
		t.gulle.global_position = _p
		t.gulle.rotate_x(-9.0 * d.dt)
		if not gecti and x > sure * 0.45:
			gecti = true
			d.ses.cal("gulle_gec", -2.0)
			d.saha.set_.zemin("gedik")      # sur dibinin ince zemin haritası
			d.kare(a["ad"] + "_gulle")
		await d.kare_bekle()
	return await _varis()


func _varis() -> bool:
	var yer: Vector3 = _yolu["yer"]
	_vurdu = 0.0
	var isabet: bool = _yolu["isabet"]
	print("OLC ATIS %s %s yer=(%.1f, %.1f, %.1f) yon=%.1f aci=%.1f barut=%.2f" % [a["ad"], "isabet" if isabet else "iska", yer.x, yer.y, yer.z, t.yon, t.aci, t.barut])
	if isabet:
		await _isabet(yer)
	else:
		await _iska(yer)
	d.efekt.yavas_bitir()
	await d.gos.perde(1.0, 0.16)
	t.gulle.visible = false
	d.saha.set_.zemin("yakin")
	d.oyuncu.fov = 0.0
	return isabet


## Taş gülle duvarda patlamaz: ufalanır. Duvar çatlar, dökülür (yikim.gd); kamera açılan yarada kalır, sonra döner. Her atışın gücü ayrıdır
func _isabet(yer: Vector3) -> void:
	var y: Dictionary = a.get("yara", YARA)
	var kl := pow(_guc, -0.35)      # büyük vuruş daha pes
	t.gulle.visible = false
	d.efekt.yavas(0.30, 0.55 + 0.25 * _guc)
	d.efekt.sur_vur(yer, _guc)
	d.yikim.vur(int(a["asama"]), yer, _guc)
	d.kare(a["ad"] + "_isabet")
	Film.belki(d, a["ad"] + "_isabet")
	d.ses.cal("gulle_duvar", 3.0, 0.95 * kl)
	d.ses.cal("top_uzak", -4.0 + 3.0 * _guc, 0.8 * kl)
	if _guc > 1.2:
		d.ses.cal("gumbur", -4.0 + 3.0 * _guc, 0.8 * kl)
	d.oyuncu.fov = y.get("gorus", 58.0)
	await d.bekle_gercek(0.22)
	d.gos.buyuk(Tanim.s("UI_CREW_HIT"), Gosterge.ALTIN, 1.2)
	d.ses.cal("cokme", 0.0 + 1.5 * _guc, 0.98 * kl)
	d.kalabalik.olay("sarsil")      # surdakiler kaçışır
	d.kare_sonra(a["ad"] + "_yikim", 0.5)
	await d.bekle_gercek(0.45)
	d.ses.cal("bagir", -9.0, 1.0)
	await d.bekle_gercek(0.55)
	d.ses.cal("bagir", -12.0, 0.92)
	if _guc > 1.5:      # koca parça yere indi: toz dalgası yamaçtan aşağı, kameraya doğru yürür, sonra rüzgâr açar
		d.ses.cal("cokme", 2.0, 0.8)
		d.efekt.sarsinti(0.5)
	d.efekt.cokme_tozu(Vector3(d.yikim.position.x, d.saha.ova_y + 0.4, yer.z + 1.5), 3.0 + 2.2 * _guc, _guc * 0.8)
	d.kare_sonra(a["ad"] + "_gedik", maxf(0.1, float(y["sn"]) - 1.6))
	await d.bekle_gercek(maxf(0.2, float(y["sn"]) - 2.4))
	d.ses.cal("nara", -3.0 + 2.0 * _guc, 1.0)      # ordu haykırır: yara göründü
	d.kalabalik.olay("isabet")
	await d.bekle_gercek(1.18)
	for i in 12:      # son taş yere inmeden kamera dönmez (en çok 1,2 sn)
		if d.yikim.dindi():
			break
		await d.bekle_gercek(0.1)


## Kopan öbek yere vurdu (yikim.gd bildirir): moloz sesi ve küçük sarsıntı; sık gelenler birleşir
var _indi_son := 0
func _indi(yer: Vector3, boy: float) -> void:
	d.efekt.sarsinti(0.05 * boy * _guc)
	var an := Time.get_ticks_msec()
	if an - _indi_son > 150:
		_indi_son = an
		d.ses.cal("toprak_cok" if boy > 1.15 else "moloz", -5.0 + 3.0 * minf(boy, 1.4), 1.0, yer)


## Iska: yere düşen gülle toprağı yarar, sekerek gider, sura varınca durur
func _iska(yer: Vector3) -> void:
	var tur: String = _yolu["tur"]
	d.efekt.yavas(0.7, 0.8)
	_p = yer
	if tur == "asti":
		t.gulle.visible = false
		_asti(yer)
	elif tur == "sur" or tur == "ic":
		t.gulle.visible = false
		d.efekt.sur_vur(yer, 0.6)
		d.ses.cal("gulle_duvar", 0.0)
	else:
		d.efekt.yer_yar(yer, _hv, 1.5)
		d.ses.cal("gulle_yer", 3.0)
	var kisa := yer.z - (_hedef0.z + 1.3)
	var kisa_mi: bool = kisa > 1.0
	if tur == "ic" or tur == "asti":
		d.gos.buyuk(Tanim.s("UI_CREW_LONG") % int(_yolu.get("fazla", absf(kisa))), Color("ffb070"), 2.0)
	elif kisa_mi:
		d.gos.buyuk(Tanim.s("UI_CREW_SHORT") % int(kisa), Color("ffb070"), 2.0)
	else:
		d.gos.buyuk(Tanim.s("UI_CREW_WIDE") % int(absf(float(_yolu["sapma"]))), Color("ffb070"), 2.0)
	d.kare(a["ad"] + "_iska")
	Film.belki(d, a["ad"] + "_iska")
	d.kare_sonra(a["ad"] + "_iska2", 0.6)
	var v := Vector3(_hv.x, clampf(-_hv.y * 0.55, 2.5, 6.0), _hv.z) * 0.62
	var gs := 0.0
	var r := 0.38
	while gs < 2.1:
		await d.kare_bekle()
		gs += d.dt / maxf(Engine.time_scale, 0.05)
		if not kisa_mi or tur == "ic" or tur == "sur":
			continue
		v.y -= float(d.tanim["top"]["yercekimi"]) * d.dt
		_p += v * d.dt
		if _p.z < float(d.saha.sur["dis_z"][1]) + r and v.z < 0.0:      # surun dibine tok diye vurur, geri yuvarlanır
			_p.z = float(d.saha.sur["dis_z"][1]) + r
			v = Vector3(v.x * 0.3, minf(v.y, 0.0), -v.z * 0.12)
			d.efekt.uzak_vurus(_p)
			d.ses.cal("gulle_duvar", -8.0, 1.1)
		var z := d.saha.zemin_y(_p.x, _p.z) + r
		if _p.y < z:
			_p.y = z
			if v.y < -1.2:
				d.efekt.yer_yar(_p - Vector3(0, r, 0), v, clampf(v.length() / 40.0, 0.35, 1.1))
				d.ses.cal("gulle_yer", -4.0)
				v = Vector3(v.x * 0.62, -v.y * 0.42, v.z * 0.62)
			else:
				v = Vector3(v.x, 0.0, v.z) * exp(-1.6 * d.dt)
		t.gulle.global_position = _p
		t.gulle.rotate_x(v.z * d.dt / r)
	d.soz.bekle = false
	if kisa_mi and tur == "hendek":      # "Hendeğe düştü" yalnız hendeğe düşende
		d.soz.de([a["kisa_soz"]])


## Surların ardına düştü: yeri görünmez, sesi gecikmeli gelir, iç surun üstünden toz kalkar
func _asti(yer: Vector3) -> void:
	await d.bekle_gercek(0.35)
	d.ses.cal("gulle_yer", 1.0, 0.75)
	d.ses.cal("cokme", -10.0, 1.1)
	d.efekt.sarsinti(0.25)
	var p := Vector3(yer.x, float(d.saha.sur["ic_h"]) + 1.5, float(d.saha.sur["ic_z"][0]) - 9.0)
	for i in 9:
		d.efekt.puf(p + Vector3(randf_range(-2.5, 2.5), randf_range(-1.0, 1.0), 0), Vector3(randf_range(-1.0, 1.0), randf_range(4.5, 11.0), 0), randf_range(2.0, 3.0), randf_range(5.0, 8.0), randf_range(2.4, 3.8), Efekt.TOZ * randf_range(0.76, 0.95), 0.72, 0.0, i * 0.05, 1.3, 0.0, 0.5)


## Iskadan sonra: yamaklar topu gözünün önünde doldurur (kısa film, kod/yamak.gd), kamera nişan yerine süzülür
func _yeniden(_n: int) -> void:
	await Yamak.doldur(d, ["gulle"])
	await Yamak.nisana(d, 1.1)


# ------------------------------------------------------------------ yamaklar doldurur, oyuncu topun arkasına geçer
func _yamak_dolduruyor() -> void:
	d.gos.hedef("")
	await Yamak.doldur(d, ["barut", "gulle"])
	await Yamak.nisana(d, 1.1)
