extends RefCounted
## ADIM sogut: namlu kor gibi; E basılı tutulunca yağ dökülür. Yağ dökerken surdan gülle gelir: halkadan çık (namlu boyunca kayarak dökmeyi
## sürdürebilirsin) ya da vuruşu göze al. Süre dolmadan ibre yeşile inmezse namlu çatlar. Kimse ölmez, kimse takılmaz.
## Ayarlar: sure (kesintisiz dökme sn), sinir (toplam sn), geri (bırakınca yeniden ısınma sn), gulle_sn, gulle_say (kaç gülle gelir), ucus, halka, kayit.

const YAKIN := 3.3        # testiyi eline alma uzaklığı (namlu ekseninden)
const UZAN := 2.06        # dökerken göz namlu eksenine en çok bu kadar yaklaşır (kirişe basıp uzanır)
const UZAN_EN := 0.85     # en çok bu kadar uzanır: daha uzaktan yağ namluya yetmez
const YUKSEL := 0.36
const ESIK := 0.16

var d: Demo
var a: Dictionary
var t: Top
var _isi := 1.0
var _g_t := -1.0        # karşı güllenin havadaki süresi
var _g_yer := Vector3.ZERO
var _g_bas := Vector3.ZERO
var _g_mi: MeshInstance3D
var _g_say := 0
var _buhar := 0.0
var _ciz := 0.0
var _sars := 0.0
var _sin := 0.0          # 0 ayakta … 1 yere sinmiş


func hazirla(p: Demo, ad: Dictionary) -> void:
	p.durum[ad["kayit"]] = "yetismedi" if p.kopru.param("care", "bant") != "soguttu" else "soguttu"
	p.top.catlak(1.0 if p.durum[ad["kayit"]] == "yetismedi" else 0.78)
	p.oyuncu.isinla(p.saha.nokta("testi"), p.top.catlak_yeri())


func kos(p: Demo, ad: Dictionary) -> void:
	d = p
	a = ad
	t = d.top
	d.oyuncu.serbest()
	d.oyuncu.kilit = false
	d.gos.arti = true
	t.siperlik(false)
	Yamak.izle(d)
	var kz := d.create_tween()      # tunç kızarır
	kz.tween_method(t.kor, 0.0, 1.0, 1.8)
	kz.parallel().tween_method(d.dokme.isima, 0.0, 1.0, 1.8)
	d.gos.hedef(Tanim.s("UI_OBJ20O_COOL2"))
	d.soz.de(a.get("bas_soz", []))
	var n := d.saha.nokta("testi")
	var kalan: float = a["sinir"]
	var dok := 0.0
	var doktu := false
	var gecen := 0.0
	_g_mi = t.gulle.duplicate() as MeshInstance3D
	_g_mi.scale = Vector3.ONE * 0.62
	_g_mi.visible = false
	d.add_child(_g_mi)
	_g_mi.top_level = true
	while kalan > 0.0 and _isi > ESIK:
		await d.kare_bekle()
		gecen += d.dt
		if doktu or gecen > 3.5:      # süre ilk damlayla (ya da birkaç saniye sonra) işler
			kalan -= d.dt
		_sars -= d.dt
		var u := _uzak(d.oyuncu.yer)
		var yakin := u < YAKIN
		var tut := d.oyuncu.el.tutulan == "testi"
		var don := _donuk()
		var olur := tut and don and u < UZAN + UZAN_EN and _sars <= 0.0
		var bas := olur and d.girdi.yap_basili()
		if yakin and d.oyuncu.el.tutulan == "" and _sars <= 0.0:
			d.oyuncu.el.al("testi")
			d.ses.cal("al", -9.0)
		elif not yakin and tut:
			d.el_birak()
		d.oyuncu.el.egim = move_toward(d.oyuncu.el.egim, 1.0 if bas else 0.0, d.dt * 3.6)
		_uzanis(u, d.oyuncu.el.egim)
		_buhar -= d.dt
		var ag := d.oyuncu.el.agiz()
		var v: Dictionary = d.dokme.vurus(ag, -d.oyuncu.kam.global_transform.basis.z) if bas and d.oyuncu.el.egim > 0.8 else {}
		if not v.is_empty():
			if not doktu:
				doktu = true
				d.kare_sonra("sogut_yag", 1.2)
			dok += d.dt
			_isi -= d.dt / float(a["sure"]) * (1.0 - ESIK)
			_dok(ag, v)
		else:
			_isi = minf(1.0, _isi + d.dt / float(a["geri"]) * (1.0 - ESIK) * 0.8)
			if _buhar <= 0.0:      # dökmezken de namlu tüter
				_buhar = 0.22
				d.dokme.buhar(t.pivot.global_transform * t.yuzey(randf_range(-0.8, 0.8), randf_range(-4.3, -1.2), 0.15), 0.7, 0.22)
		t.kuru(d.dt * 0.10)
		if gecen > 1.8:
			t.kor(0.30 + 0.70 * _isi)
			d.dokme.isima(0.25 + 0.75 * _isi)
		_gulle(dok)
		d.gos.isi = _isi
		d.gos.isi_yazi = Tanim.s("D_NAMLU_KIZGIN") % int(ceil(kalan))
		var yan := _yan(d.oyuncu.yer)
		d.gos.isaret = n + Vector3(0, 1.2, 0) if not yakin else yan if not olur else Vector3.INF
		d.gos.ipucu("" if bas or not yakin else Tanim.s("UI_PROMPT20O_COOL" if olur else "D_TESTI_TUT"))
		d.istek = {"git": n, "yakin": 0.5, "bak": yan, "basili": yakin}
		if _g_t >= 0.0:
			d.istek["kac"] = _g_yer
			d.istek["kac_r"] = float(a["halka"])
	_topla()
	if _isi <= ESIK:
		d.durum[a["kayit"]] = "soguttu"
		t.yagli(1.0)
		d.gos.buyuk(Tanim.s("D_YETISTIN"), Color("8df0a4"), 1.2)
		await d.bekle(0.7)      # birden soğuyan tunç yine de sızlar: çatlak ince kalır, bant şakasını herkes görür
	await _catla()


func _topla() -> void:
	d.gos.isi = -1.0
	d.gos.ipucu("")
	d.gos.uyari("")
	d.gos.isaret = Vector3.INF
	d.nisangah.yer_halka(Vector3.ZERO, 0.0, 0.0)
	d.dokme.golge(Vector3.ZERO, 0.0, 0.0)
	_g_mi.queue_free()
	d.el_birak()
	d.istek = {}
	d.soz.sus()
	var tw := d.create_tween()
	tw.tween_property(d.oyuncu, "uzan", Vector3.ZERO, 0.3)


## Oyuncunun namlu eksenine uzaklığı (topun yerelinde z −4,6 … 2,6 arası parça)
func _uzak(p: Vector3) -> float:
	var y := p - t.position
	var z := clampf(y.z, -4.6, 2.6)
	return Vector2(y.x, y.z - z).length()


## Oyuncu namluya dönük mü (yağ arkaya dökülmez)
func _donuk() -> bool:
	var y := d.oyuncu.yer - t.position
	var b := -d.oyuncu.kam.global_transform.basis.z
	return b.x * -signf(y.x) > 0.35 and absf(y.x) > 1.0


## Dökerken kirişe basıp namlunun üstüne uzanır; gülle inerken yere siner
func _uzanis(u: float, e: float) -> void:
	var k := smoothstep(0.0, 1.0, e)
	var hedef := Vector3(-signf(d.oyuncu.yer.x - t.position.x) * clampf(u - UZAN, 0.0, UZAN_EN), YUKSEL, 0) * k
	_sin = move_toward(_sin, 1.0 if _g_t > float(a["ucus"]) - 0.42 else 0.0, d.dt * (5.0 if _g_t >= 0.0 else 1.6))
	hedef.y -= 0.72 * smoothstep(0.0, 1.0, _sin)
	d.oyuncu.uzan = d.oyuncu.uzan.lerp(hedef, 1.0 - exp(-11.0 * d.dt))


func _dok(ag: Vector3, v: Dictionary) -> void:
	_ciz -= d.dt
	d.dokme.dok(ag, v, d.dt)
	t.islat(v["z"], d.dt * 0.85)
	if _buhar <= 0.0:
		_buhar = 0.085
		var z: float = v["z"] + randf_range(-0.34, 0.34)
		d.dokme.buhar(t.pivot.global_transform * t.yuzey(v["aci"] + signf(v["aci"]) * randf_range(-0.25, 0.55), z, 0.14), 0.95, 0.40)
	if _ciz <= 0.0:
		_ciz = 0.95
		d.ses.cal("cizir", -6.0)
		d.ses.cal("yag", -12.0)


## Namlunun oyuncuya bakan yanı (göz hizasında, kızgın yerde)
func _yan(p: Vector3) -> Vector3:
	var y: Vector3 = t.pivot.global_transform.affine_inverse() * (p + Vector3(0, d.top.mil.y, 0))
	return t.pivot.global_transform * Vector3(signf(y.x) * 0.95, 0.25, clampf(y.z, -4.0, -1.0))


# ------------------------------------------------------------------ surdan gelen gülle
func _gulle(dok: float) -> void:
	var ucus: float = a["ucus"]
	if _g_t < 0.0:
		if _g_say < int(a.get("gulle_say", 1)) and dok >= float(a["gulle_sn"]) + _g_say * 4.4:
			_g_say += 1
			_g_t = 0.0
			_g_yer = d.oyuncu.yer
			_g_bas = Vector3(d.saha.hedef.x + 28.0 * (1.0 if _g_say % 2 else -1.0), float(d.saha.sur["dis_h"]) + 1.0, float(d.saha.sur["dis_z"][0]))
			d.ses.cal("top_uzak", 3.0, 1.0)
			d.ses.cal("vizil", -5.0, 0.80)
			d.ses.cal("bagir", -3.0, 1.0)
			d.efekt.puf(_g_bas + Vector3(0, 0.5, 3), Vector3(0, 1.0, 6.0), 1.5, 8.0, 3.2, Efekt.DUMAN, 0.8, 1.2)
			d.gos.uyari(Tanim.s("UI_20O_KARSI"))
			Yamak.sin(d, _g_yer, ucus)
			d.kare_sonra("sogut_halka", 1.1)
		return
	var on := _g_t
	_g_t += d.dt
	var u := clampf(_g_t / ucus, 0.0, 1.0)
	d.nisangah.yer_halka(_g_yer, a["halka"], u)
	d.dokme.golge(_g_yer, lerpf(0.5, 1.5, u * u), 0.15 + 0.60 * u * u)      # düşenin gölgesi büyür ve koyulur
	var p := _g_bas.lerp(_g_yer, u)
	p.y += sin(u * PI) * 26.0
	_g_mi.visible = true
	_g_mi.global_position = p
	_g_mi.rotate_x(d.dt * 7.0)
	if u > 0.62:
		d.efekt.iz(p, (_g_yer - _g_bas) / ucus)
	if u > 0.45 and on <= ucus * 0.45:
		d.ses.cal("bagir", -6.0, 1.08)
	if u > 0.62 and on <= ucus * 0.62:
		d.ses.cal("gulle_gec", 2.0, 0.78)
	if u < 1.0:
		return
	_g_t = -1.0
	_g_mi.visible = false
	d.nisangah.yer_halka(Vector3.ZERO, 0.0, 0.0)
	d.dokme.golge(Vector3.ZERO, 0.0, 0.0)
	d.gos.uyari("")
	_dustu()


func _dustu() -> void:
	var m := d.oyuncu.yer.distance_to(_g_yer)
	d.efekt.yer_vur(_g_yer, 1.25)
	for i in 26:      # toprak, çamur ve kıymık yağar
		d.efekt.kirik(_g_yer + Vector3(randf_range(-0.5, 0.5), 0.2, randf_range(-0.5, 0.5)), Vector3(randf_range(-4.5, 4.5), randf_range(5.0, 11.0), randf_range(-4.5, 4.5)), randf_range(0.06, 0.24),
			Color(0.42, 0.31, 0.21) * randf_range(0.75, 1.25) if i % 4 else Color(0.80, 0.60, 0.38), 2.2)
	d.efekt.sarsinti(clampf(1.05 - m / 16.0, 0.25, 0.95))
	d.efekt.kenar_vur(Color("4a3826"), clampf(0.75 - m * 0.06, 0.15, 0.7), 1.1)      # toz yüzüne gelir
	d.efekt.fov(5.0, 0.35)
	d.ses.cal("gulle_yer", 5.0, 0.82)
	d.ses.cal("toprak_cok", -1.0)
	d.ses.cal("tahta", -2.0)
	if d.kalabalik.get_method_argument_count("olay") > 1:
		d.kalabalik.call("olay", "karsi_gulle", _g_yer)
	d.kare("sogut_dustu")
	d.kare_sonra("sogut_dustu2", 0.3)
	print("OLC KARSI GULLE uzak=%.1f %s" % [m, "vurdu" if m < float(a["halka"]) else "bos"])
	if m < float(a["halka"]):      # yere sermez: sarsar, elindeki düşer, zaman yer
		var k := d.oyuncu.yer - _g_yer
		k.y = 0.0
		k = k.normalized() if k.length() > 0.2 else Vector3(1, 0, 0.6).normalized()
		d.oyuncu.it(k * 9.0)
		d.efekt.kenar_vur(Color("d03018"), 0.75, 0.9)
		d.gos.buyuk(Tanim.s("D_VURULDUN"), Color("ff9a78"), 1.5)
		d.el_birak()
		_sars = 1.2
		_isi = minf(1.0, _isi + 0.12)


func _gorur(p: Vector3) -> bool:
	var k := d.oyuncu.kam.global_transform
	return ((p - k.origin) * Vector3(1, 0, 1)).normalized().dot((-k.basis.z * Vector3(1, 0, 1)).normalized()) > 0.45


# ------------------------------------------------------------------ yetişmedi: kıl payı çatlak
func _catla() -> void:
	var ince: bool = d.durum.get(a["kayit"]) == "soguttu"
	if not ince:
		d.durum[a["kayit"]] = "yetismedi"
	var p := t.catlak_yeri()
	var sn := {"t": 0.0}
	var kam := func(dt: float) -> Transform3D:
		sn["t"] += dt
		return t.catlak_bakis(float(sn["t"]) / 2.6)
	d.oyuncu.kamera(kam, 0.35)
	d.oyuncu.fov = 60.0
	d.gos.arti = false
	var u: Figuran = d.kisiler.get("urban")
	if u:      # usta sesi duyar, koşup gelir (uzaksa ve kimse görmüyorsa yarı yoldan başlar)
		var yak := d.saha.yer(Vector3(3.0, 0, -0.3))
		var uzak := u.position.distance_to(yak) > 1.5 and not (_gorur(u.position) and u.position.distance_to(d.oyuncu.yer) < 7.0)
		await d.bekle(0.16)      # kamera çatlağa dönerken
		if uzak:
			u.isinla(yak)
			u.bak(d.saha.nokta("catlak_usta"), true)
		u.yuru(d.saha.nokta("catlak_usta"), true)
		u.bak(p)
	await d.bekle(0.18)
	d.ses.cal("tunc", 2.0, 1.35)
	d.ses.cal("demir", 0.0, 0.6)
	d.efekt.sarsinti(0.45)
	d.efekt.yavas(0.4, 0.5)
	for i in 6:
		d.dokme.buhar(p + Vector3(0.05, 0.1, 0.6 - i * 0.25), 0.8, 0.5)
	d.efekt.kivilcim(p, 8)
	var tw := d.create_tween()
	tw.tween_method(t.catlak, 0.05, 0.78 if ince else 1.0, 0.5)
	tw.parallel().tween_method(t.kor, 0.30 + 0.70 * _isi, 0.10, 2.4)      # çatlayınca tunç kararır: kor gibi duran namluya bant sarılmaz
	tw.parallel().tween_method(d.dokme.isima, 0.6, 0.0, 2.0)
	if not ince:
		d.gos.buyuk(Tanim.s("D_CATLADI"), Color("ff8a5a"), 1.8)
	d.kare_sonra("sogut_catlak", 0.6)
	d.soz.de(a["catlak_soz"])
	await d.bekle(1.6)
