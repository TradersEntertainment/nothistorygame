extends RefCounted
## ADIM secim: iki yol; seçilen ad tanımdaki "kayit" alanına yazılır, sonraki adımlar ona bakar. Yolun "is"i: sar (E basılı, elle yapılır) ya da boş.

const SAR_SN := 3.3       # bandın sarılma süresi (E basılı)

var d: Demo
var t: Top


func hazirla(p: Demo, ad: Dictionary) -> void:
	if p.durum.get(ad["kayit"]) != "yetismedi":
		return
	var c := p.kopru.param("care", "bant")
	p.durum[ad["kayit"]] = c
	if c == "bant":
		p.top.bant_sar(3)


func kos(p: Demo, a: Dictionary) -> void:
	d = p
	t = d.top
	var adlar: Array = a["yollar"].keys()
	var ler: Array = []
	for k: String in adlar:
		ler.append(Tanim.s(a["yollar"][k]["yazi"]).trim_prefix("(").trim_suffix(")"))
	d.gos.hedef("")
	d.gos.arti = false
	var u: Figuran = d.kisiler.get("urban")
	if u:      # usta çatlağın başında bekler (adım değişince yerine dönmesin)
		u.yuru(d.saha.nokta("catlak_usta"), true)
		u.bak(t.catlak_yeri())
	d.oyuncu.kamera(func(_dt: float) -> Transform3D: return t.catlak_bakis(1.0), 0.5)
	(d.gos._sec.get_parent() as MarginContainer).add_theme_constant_override("margin_bottom", 40)      # kartlar altta ve sağda: çatlak, rulo ve solda duran usta görünür
	(d.gos._sec.get_parent() as MarginContainer).add_theme_constant_override("margin_left", 330)
	d.gos.secim(ler)
	d.gos.ipucu(Tanim.s("D_SEC"))
	d.soz.yukari(true)      # altta kartlar var
	d.oyuncu.fov = 60.0
	d.oyuncu.el.al("bant")      # rulo cepten çıkar: şaka seçimden önce görünür
	d.kare_sonra("secim", 0.7)
	var i := 0
	var birik := 0.0
	var sn := 0.0
	while true:
		await d.kare_bekle()
		sn += d.dt
		birik += d.girdi.bakis.x
		if absf(birik) > 90.0:
			i = clampi(i + (1 if birik > 0.0 else -1), 0, adlar.size() - 1)
			birik = 0.0
			d.gos.secili(i)
		if absf(d.girdi.yon.x) > 0.5:
			i = adlar.size() - 1 if d.girdi.yon.x > 0.0 else 0
			d.gos.secili(i)
		d.istek = {"sec": adlar, "secili": i}
		if d.girdi.basildi("sec1"):
			i = 0
			break
		if d.girdi.basildi("sec2"):
			i = 1
			break
		if sn > 0.4 and d.girdi.yap():
			break
	d.istek = {}
	d.soz.yukari(false)
	d.gos.secim([])
	d.gos.ipucu("")
	d.ses.cal("sec", -6.0)
	var ad: String = adlar[i]
	var y: Dictionary = a["yollar"][ad]
	var saglam: bool = d.durum.get(a["kayit"]) == "soguttu"      # iyi soğutulmuş tunç bantsız da dayanır
	d.durum[a["kayit"]] = "soguttu" if saglam and ad == "birak" else ad
	print("OLC SECIM ", ad)
	d.soz.sus()
	d.soz.de(y.get("once_soz", []))
	if y.get("is", "") == "sar":
		await _sar()
		d.soz.sus()
		d.soz.de(y.get("soz", []))
		await _usta_dinler()
	else:
		d.oyuncu.el.cek()
		if not saglam:
			d.soz.de(y.get("soz", []))
		else:
			d.soz.de(y.get("iyi_soz", y.get("soz", [])))
		Yamak.hazir(d, true)
		var y2 := Yamak.kisi(d, Yamak.KIM["barut"])
		if y2:
			y2.isinla(d.saha.yer(Yamak.ON))
			y2.bak(t.agiz().origin, true)
		await d.bekle(0.8)
	await _barut()
	d.oyuncu.fov = 0.0


## Usta sözünü bitirirken kamera ağza döner: yamak barutu gözünün önünde sürer. Sıradaki doldurma tapadan başlar.
func _barut() -> void:
	var y := Yamak.kisi(d, Yamak.KIM["barut"])
	if y == null:
		return
	t.siperlik(false)
	var sn := {"t": 0.0}
	d.oyuncu.kamera(func(dt: float) -> Transform3D:
		sn["t"] += dt
		return Transform3D(Basis.IDENTITY, t.position + Vector3(3.15, 2.20, -5.85 + 0.12 * float(sn["t"]))).looking_at(t.position + Vector3(0.0, 1.28, -4.55), Vector3.UP), 0.6)
	d.gos.liste("UI_GUN_TITLE", ["UI_GUN_POWDER", "UI_GUN_WAD", "UI_GUN_BALL", "UI_GUN_RAM", "UI_GUN_AIM", "UI_GUN_FIRE"], 0)
	var bek := 0.0
	while (y.yuruyor() or bek < 0.45) and bek < 2.5:
		await d.kare_bekle()
		bek += d.dt
	d.kare_sonra("yamak_barut", 0.5)
	await Yamak.vur(d, y, "barut", 1)
	Yamak.bitmis = ["barut"]
	y.yuru(d.saha.yer(Yamak.BEKLE[y.ad]), true)
	y.bak(t.agiz().origin)
	d.gos.liste("UI_GUN_TITLE", ["UI_GUN_POWDER", "UI_GUN_WAD", "UI_GUN_BALL", "UI_GUN_RAM", "UI_GUN_AIM", "UI_GUN_FIRE"], 1)
	await d.bekle(0.35)
	Yamak.one(d, "tapa")


## Koli bandını elle sarar (E basılı). Rulo namlunun çevresinde döner: oyuncudan yanda el taşır, arkada öbür yamak alıp alttan geri verir.
## Şerit rulodan namluya gergindir, sardıkça yüzeye oturur.
func _sar() -> void:
	d.gos.ipucu(Tanim.s("D_SAR"))
	var u: Figuran = d.kisiler.get("urban")
	if u:      # yer açar, uzaktan izler
		u.yuru(d.saha.nokta("usta_geri"))
		u.bak(t.catlak_yeri())
	var el := d.oyuncu.el
	var x := 0.0
	var hiz := 0.35
	var son := -1
	var piv := t.pivot.global_transform
	var bz := {"z": t.bant_yeri(0.0).y}
	d.oyuncu.kamera(func(dt: float) -> Transform3D:      # namlunun yanında, bandın o an sarıldığı yere bakar
		bz["z"] = lerpf(bz["z"], t.bant_yeri(x).y, 1.0 - exp(-6.0 * dt))
		var g := piv * Vector3(1.86, 0.62, float(bz["z"]) * 0.55 - 1.45)
		return Transform3D(Basis.IDENTITY, g).looking_at(piv * Vector3(0.62, 0.36, bz["z"]), Vector3.UP), 0.4)
	el.dunya = piv * _rulo(x)
	while x < 1.0:
		await d.kare_bekle()
		d.istek = {"basili": true}
		if d.girdi.yap_basili():
			hiz = move_toward(hiz, 1.35, d.dt * 0.75)
			x = minf(1.0, x + d.dt / SAR_SN * hiz * (1.9 if el._sakli else 0.62))      # elin göründüğü yanda ağır, arkada çabuk
		else:
			hiz = 0.35
		d.gos.ilerleme = x
		var r := _rulo(x)
		el.dunya = piv * r
		_ele_al(r)
		t.bant_oran(x, _serit_ucu(r, x))
		var k := int(x * float(Top.BANT["dolam"]))
		if k != son:
			son = k
			d.ses.cal("bant", -3.0, 0.9 + 0.35 * x)
			if k == 5:
				d.kare("bant_sarma")
	d.istek = {}
	t.bant_oran(1.0)
	d.gos.ilerleme = -1.0
	d.gos.ipucu("")
	el.sakla(false)
	el.cek()
	d.ses.cal("al", -2.0, 0.8)      # son şeridi avcuyla yapıştırır
	d.efekt.sarsinti(0.18)
	d.kare_sonra("bant_bitti", 0.25)


## Rulonun namlu yerelindeki duruşu: şeridin biraz önünde, yüzeyden bir karış dışarıda; ekseni namluya koşut
func _rulo(x: float) -> Transform3D:
	var b := t.bant_yeri(x)
	var ac := b.x + 0.34
	return Transform3D(Basis(Vector3(0, 0, 1), -ac) * Basis(Vector3.RIGHT, PI * 0.5), t.yuzey(ac, b.y, 0.155))


func _serit_ucu(r: Transform3D, _x: float) -> Vector3:
	var ic := Vector3(-r.origin.x, -r.origin.y, 0).normalized()
	return r.origin + ic * 0.080


## Rulo oyuncudan yandayken el onu tutar; namlunun arkasındayken el öne döner, bekler
func _ele_al(r: Transform3D) -> void:
	var ac := fposmod(atan2(r.origin.x, r.origin.y), TAU)
	d.oyuncu.el.sakla(ac > 2.25 or ac < 0.25)


func _bakarak(u: Figuran, p: Vector3, sn: float) -> void:
	var g := 0.0
	while g < sn:
		await d.kare_bekle()
		u.bak(p)
		g += d.dt


## Usta gelir: bandı parmağıyla vurur, kulağını dayayıp dinler
func _usta_dinler() -> void:
	var u: Figuran = d.kisiler.get("urban")
	var y1 := t.position + Vector3(2.98, 2.05, -5.0)
	var bak := t.position + Vector3(1.05, 1.50, -2.25)
	var sn := {"t": 0.0}
	d.oyuncu.kamera(func(dt: float) -> Transform3D:
		sn["t"] += dt
		return Transform3D(Basis.IDENTITY, y1 + Vector3(-0.10, 0, 0.16) * float(sn["t"])).looking_at(bak, Vector3.UP), 0.5)
	d.oyuncu.fov = 0.0
	Yamak.hazir(d, true)
	Yamak.one(d, "barut")
	if u == null:
		await d.soz.bitsin()
		return
	var yer := d.saha.nokta("usta_vur")
	var bant := t.pivot.global_transform * Vector3(0, 0, -2.35)
	var kon := u._kon      # konuşma jesti iş yaparken araya girmesin; yüzü bantta kalsın
	u._kon = []
	if u.position.distance_to(yer) > 0.3:
		u.yuru(yer, true)
	var bek := 0.0
	while (u.yuruyor() or bek < 0.45) and bek < 3.0:
		await d.kare_bekle()
		u.bak(bant)
		bek += d.dt
	for i in 3:      # öne eğilir, avcuyla bandın üstüne vurur (klipte üç vuruş var)
		u._simdi = "tikla"
		if i == 0:
			u.k.oyna("tikla", 0.16, 1.0, true)
		await _bakarak(u, bant, 0.34)
		d.ses.cal("tunc", -7.0, 1.7 + i * 0.05, t.catlak_yeri())
		d.ses.cal("demir_kucuk", -5.0, 0.9, t.catlak_yeri())
		if i == 1:
			d.kare("bant_usta")
		await _bakarak(u, bant, 0.13)
	u.oyna("kulak", 0.32)      # kulağını tunca verir, dinler
	await _bakarak(u, bant, 1.1)
	d.kare("bant_dinler")
	u._kon = kon
	u.bak(d.oyuncu.kam.global_position)
	u.oyna("anlat", 0.3)
	await d.bekle(0.6)
	u.yerine(d.saha.nokta("top"))
