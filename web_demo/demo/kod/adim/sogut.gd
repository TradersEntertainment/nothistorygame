extends RefCounted
## ADIM sogut: namlu kor gibi; E basılı tutulunca yağ dökülür. Yağ dökerken surdan gülle gelir: halkadan çık (namlu boyunca kayarak dökmeyi
## sürdürebilirsin) ya da vuruşu göze al. Süre dolmadan ibre yeşile inmezse namlu çatlar. Kimse ölmez, kimse takılmaz.
## Ayarlar: sure (kesintisiz dökme sn), sinir (toplam sn), geri (bırakınca yeniden ısınma sn), gulle_sn, ucus, halka, kayit.

const YAKIN := 3.3        # testiyi eline alma uzaklığı (namlu ekseninden)
const ERIM := 1.15        # yağ testiden en çok bu kadar öteye gider: namluya sokulmak gerekir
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
var _tik := 0.0
var _sars := 0.0


func hazirla(p: Demo, ad: Dictionary) -> void:
	p.durum[ad["kayit"]] = "yetismedi" if p.kopru.param("care", "bant") != "soguttu" else "soguttu"
	if p.durum[ad["kayit"]] == "yetismedi":
		p.top.catlak(1.0)


func kos(p: Demo, ad: Dictionary) -> void:
	d = p
	a = ad
	t = d.top
	d.oyuncu.serbest()
	d.oyuncu.kilit = false
	d.gos.arti = true
	t.siperlik(false)
	# önceki söz biterken tunç kızarır; süre "Yağ!" sözüyle başlar
	var kz := d.create_tween()
	kz.tween_method(t.kor, 0.0, 1.0, 2.2)
	d.gos.isaret = d.saha.nokta("testi") + Vector3(0, 1.9, 0)
	var bk := 0.0
	while bk < 2.2 or d.soz.suruyor() and bk < 5.0:
		await d.kare_bekle()
		bk += d.dt
		d.istek = {"git": d.saha.nokta("testi"), "yakin": 0.5, "bak": t.catlak_yeri()}
		_buhar -= d.dt
		if _buhar <= 0.0:
			_buhar = 0.25
			d.efekt.buhar(t.pivot.global_transform * Vector3(randf_range(-0.5, 0.5), 1.0, randf_range(-4.2, -1.0)), 0.8)
	d.gos.hedef(Tanim.s("UI_OBJ20O_COOL2"))
	d.soz.sus()
	d.soz.de(a.get("bas_soz", []))
	var n := d.saha.nokta("testi")
	var kalan: float = a["sinir"]
	var dok := 0.0
	var doktu := false
	_g_mi = t.gulle.duplicate() as MeshInstance3D
	_g_mi.scale = Vector3.ONE * 0.42
	_g_mi.visible = false
	d.add_child(_g_mi)
	_g_mi.top_level = true
	while kalan > 0.0 and _isi > ESIK:
		await d.kare_bekle()
		kalan -= d.dt
		_sars -= d.dt
		var u := _uzak(d.oyuncu.yer)
		var yakin := u < YAKIN
		var yer := _dokulen() if d.oyuncu.el.tutulan == "testi" else Vector3.INF
		var bas := yer != Vector3.INF and d.girdi.yap_basili() and _sars <= 0.0
		if yakin and d.oyuncu.el.tutulan == "" and _sars <= 0.0:
			d.oyuncu.el.al("testi")
			d.ses.cal("al", -9.0)
		elif not yakin and d.oyuncu.el.tutulan == "testi":
			d.el_birak()
		d.oyuncu.el.egim = move_toward(d.oyuncu.el.egim, 1.0 if bas else 0.0, d.dt * 4.0)
		if bas:
			if not doktu:
				doktu = true
				d.kare_sonra("sogut_yag", 1.2)
			dok += d.dt
			_isi -= d.dt / float(a["sure"]) * (1.0 - ESIK)
			_dok(yer)
		else:
			_isi = minf(1.0, _isi + d.dt / float(a["geri"]) * (1.0 - ESIK) * 0.8)
		t.kor(_isi)
		_gulle(dok)
		d.gos.isi = _isi
		d.gos.isi_yazi = Tanim.s("D_NAMLU_KIZGIN") % int(ceil(kalan))
		var yan := _yan(d.oyuncu.yer)
		d.gos.isaret = n + Vector3(0, 1.9, 0) if not yakin else yan if yer == Vector3.INF else Vector3.INF
		d.gos.ipucu("" if bas or not yakin else Tanim.s("UI_PROMPT20O_COOL" if yer != Vector3.INF else "D_TESTI_TUT"))
		d.istek = {"git": n, "yakin": 0.5, "bak": yan, "basili": yakin}
		if _g_t >= 0.0:
			d.istek["kac"] = _g_yer
			d.istek["kac_r"] = float(a["halka"])
	d.gos.isi = -1.0
	d.gos.ipucu("")
	d.gos.uyari("")
	d.gos.isaret = Vector3.INF
	d.nisangah.yer_halka(Vector3.ZERO, 0.0, 0.0)
	_g_mi.queue_free()
	d.el_birak()
	d.istek = {}
	d.soz.sus()
	if _isi <= ESIK:
		d.durum[a["kayit"]] = "soguttu"
		t.yagli(1.0)
		var tw := d.create_tween()
		tw.tween_method(t.kor, _isi, 0.0, 1.5)
		d.soz.de(a["bitti_soz"])
		await d.bekle(1.2)
		return
	await _catla()


## Oyuncunun namlu eksenine uzaklığı (topun yerelinde z −4,6 … 2,6 arası parça)
func _uzak(p: Vector3) -> float:
	var y := p - t.position
	var z := clampf(y.z, -4.6, 2.6)
	return Vector2(y.x, y.z - z).length()


func _dok(h: Vector3) -> void:
	_buhar -= d.dt
	_ciz -= d.dt
	_tik -= d.dt
	d.efekt.akit((d.oyuncu.el.esya("testi") as Node3D).global_transform * El.TESTI_AGZI, h)
	if _buhar <= 0.0:
		_buhar = 0.10
		d.efekt.buhar(h + Vector3(randf_range(-0.3, 0.3), 0.05, randf_range(-0.7, 0.7)), 1.0)
	if _ciz <= 0.0:
		_ciz = 0.95
		d.ses.cal("cizir", -6.0)
		d.ses.cal("yag", -12.0)
	if _tik <= 0.0:
		_tik = 0.55
		d.ses.cal("demir_kucuk", -19.0, 1.3)


## Namlunun oyuncuya bakan yanı (göz hizasında, en yakın yer)
func _yan(p: Vector3) -> Vector3:
	var y: Vector3 = t.pivot.global_transform.affine_inverse() * (p + Vector3(0, d.top.mil.y, 0))
	return t.pivot.global_transform * Vector3(signf(y.x) * 1.03, 0.0, clampf(y.z, -4.2, 2.6))


## Yağın değdiği yer: testinin ağzından AŞAĞI, namlunun oyuncuya bakan yanı (yarıçap 1,04 m). Yağ yukarı ve uzağa akmaz:
## namlu erimde değilse ya da oyuncu başka yana bakıyorsa INF döner
func _dokulen() -> Vector3:
	var ters := t.pivot.global_transform.affine_inverse()
	var kam := d.oyuncu.kam.global_transform
	var ag := ters * ((d.oyuncu.el.esya("testi") as Node3D).global_transform * El.TESTI_AGZI)
	var goz := ters * kam.origin
	var bak := ters.basis * -kam.basis.z
	var yan := signf(goz.x)
	var h := clampf(ag.y - 0.16, -0.45, 0.95)
	var x := sqrt(1.04 * 1.04 - h * h) * yan
	if bak.x * yan > -0.25 or (ag.x - x) * yan > ERIM:
		return Vector3.INF
	var sol := ters.basis * -kam.basis.x      # yağ testinin soluna düşer ki el ve testi önünü kapatmasın
	var z := goz.z + clampf(bak.z * absf(goz.x - x) / absf(bak.x), -1.0, 1.0) + sol.z * 0.32
	return t.pivot.global_transform * Vector3(x, h, clampf(z, -4.4, 2.8))


# ------------------------------------------------------------------ surdan gelen gülle
func _gulle(dok: float) -> void:
	var ucus: float = a["ucus"]
	if _g_t < 0.0:
		if dok >= float(a["gulle_sn"]) + _g_say * 4.6:
			_g_say += 1
			_g_t = 0.0
			_g_yer = d.oyuncu.yer
			_g_bas = Vector3(d.saha.hedef.x + 28.0 * (1.0 if _g_say % 2 else -1.0), float(d.saha.sur["dis_h"]) + 1.0, float(d.saha.sur["dis_z"][0]))
			d.ses.cal("top_uzak", 1.0, 1.1)
			d.efekt.puf(_g_bas + Vector3(0, 0.5, 3), Vector3(0, 1.0, 6.0), 1.5, 8.0, 3.2, Efekt.DUMAN, 0.8, 1.2)
			d.gos.uyari(Tanim.s("UI_20O_KARSI"))
			d.kare_sonra("sogut_halka", 1.1)
		return
	_g_t += d.dt
	var u := clampf(_g_t / ucus, 0.0, 1.0)
	d.nisangah.yer_halka(_g_yer, a["halka"], u)
	var p := _g_bas.lerp(_g_yer, u)
	p.y += sin(u * PI) * 26.0
	_g_mi.visible = true
	_g_mi.global_position = p
	if u > 0.45 and _g_t - d.dt <= ucus * 0.45:
		d.ses.cal("gulle_gec", -1.0)
	if u < 1.0:
		return
	_g_t = -1.0
	_g_mi.visible = false
	d.nisangah.yer_halka(Vector3.ZERO, 0.0, 0.0)
	d.gos.uyari("")
	var m := d.oyuncu.yer.distance_to(_g_yer)
	d.efekt.yer_vur(_g_yer, 0.8)
	d.efekt.sarsinti(clampf(0.85 - m / 16.0, 0.15, 0.75))
	d.ses.cal("gulle_yer", 4.0, 0.9)
	d.ses.cal("tahta", -4.0)
	d.kare("sogut_dustu")
	print("OLC KARSI GULLE uzak=%.1f %s" % [m, "vurdu" if m < float(a["halka"]) else "bos"])
	if m < float(a["halka"]):      # yere sermez: sarsar, elindeki düşer, zaman yer
		var k := d.oyuncu.yer - _g_yer
		k.y = 0.0
		k = k.normalized() if k.length() > 0.2 else Vector3(1, 0, 0.6).normalized()
		d.oyuncu.it(k * 9.0)
		d.efekt.kenar_vur(Color("d03018"), 0.75, 0.9)
		d.gos.buyuk(Tanim.s("D_VURULDUN"), Color("ff9a78"), 1.5)
		d.el_birak()
		_sars = 1.3
		_isi = minf(1.0, _isi + 0.12)


# ------------------------------------------------------------------ yetişmedi: kıl payı çatlak
func _catla() -> void:
	d.durum[a["kayit"]] = "yetismedi"
	var p := t.catlak_yeri()
	var kam := func(_dt: float) -> Transform3D:
		var c := t.catlak_yeri()
		return Transform3D(Basis.IDENTITY, c + Vector3(2.3, 0.75, 1.1)).looking_at(c + Vector3(0, -0.05, -0.55), Vector3.UP)
	d.oyuncu.kamera(kam, 0.35)
	d.gos.arti = false
	await d.bekle(0.35)
	d.ses.cal("demir", 3.0, 1.24)
	d.ses.cal("demir", -2.0, 0.6)
	d.efekt.sarsinti(0.45)
	d.efekt.yavas(0.4, 0.5)
	for i in 5:
		d.efekt.buhar(p + Vector3(0, 0, -i * 0.35), 0.9)
	d.efekt.kivilcim(p, 8)
	var tw := d.create_tween()
	tw.tween_method(t.catlak, 0.05, 1.0, 0.5)
	tw.parallel().tween_method(t.kor, _isi, 0.10, 3.2)      # çatlayınca tunç kararır: kor gibi duran namluya bant sarılmaz
	d.gos.buyuk(Tanim.s("D_CATLADI"), Color("ff8a5a"), 2.0)
	d.kare_sonra("sogut_catlak", 0.6)
	d.soz.de(a["catlak_soz"])
	await d.bekle(0.6)
	await d.soz.bitsin()
