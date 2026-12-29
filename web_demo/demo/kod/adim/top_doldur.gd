extends RefCounted
## ADIM top_doldur: topu doldurmak. "sira" sırayla girenler (barut, tapa, gulle, tokmak); "yamak" listesindekileri yamaklar sürer (kod/yamak.gd)
## ve oyuncu onları beklemez: o sırada kendi parçasını alıp getirir. Ağza varınca kamera namlunun önüne geçer, parça ellerle içeri girer;
## sonra tokmak yamaktan alınır, ritimle bastırılır; kamera topun arkasına süzülür. Sayılar tanım "top"tan.

const AL_YAZI := {"barut": "UI_CREW_TAKE_POWDER", "tapa": "UI_CREW_TAKE_POWDER", "gulle": "UI_CREW_TAKE_BALL"}
const SATIR := ["UI_GUN_POWDER", "UI_GUN_WAD", "UI_GUN_BALL", "UI_GUN_RAM", "UI_GUN_AIM", "UI_GUN_FIRE"]
const SIRA_NO := {"barut": 0, "tapa": 1, "gulle": 2, "tokmak": 3}
const ON_KAM := Vector3(0.42, 2.12, -6.02)      # topun yerelinde: namlunun önü, siperliğin içi
const ON_BAK := Vector3(0.02, 1.46, -4.50)

var d: Demo
var a: Dictionary
var t: Top
var _yamakta := 0            # yamakların bitirmediği iş sayısı
var _kay := Vector3.ZERO     # ağızdaki kameranın itişle ileri gitmesi
var _it := 0.0


func hazirla(p: Demo, _ad: Dictionary) -> void:
	p.oyuncu.isinla(p.saha.yer(Vector3(2.5, 0, -2.2)), p.saha.nokta("gulle"))


func kos(p: Demo, ad: Dictionary) -> void:
	d = p
	a = ad
	t = d.top
	if a.has("yer") and d.oyuncu._f.is_valid():      # önceki adım filmle bitti: parçanın yakınında başlar
		d.oyuncu.isinla(d.saha.nokta(a["yer"]), d.saha.nokta(a["sira"].filter(func(m: String) -> bool: return not m in a.get("yamak", []))[0]))
	d.oyuncu.serbest(0.35)
	d.gos.arti = true
	t.siperlik(false)
	d.soz.de(a.get("bas_soz", []))
	var tw := d.create_tween()      # doldurmada namlu düze iner
	tw.tween_method(func(e: float) -> void: t.aci = e; t.yaz(), t.aci, 0.0, 0.8)
	var y: Array = a.get("yamak", [])
	_yamaklar(a["sira"].filter(func(m: String) -> bool: return m in y))
	for m: String in a["sira"]:
		if m in y:
			continue
		d.gos.liste("UI_GUN_TITLE", SATIR, SIRA_NO[m])
		if m == "tokmak":
			await _tokmakla()
		else:
			await _tasi(m)
	d.gos.liste("UI_GUN_TITLE", SATIR, 4)
	d.gos.hedef(Tanim.s("UI_CREW_GO_AIM"))
	await Yamak.nisana(d)


func _yamaklar(ler: Array) -> void:
	ler = ler.filter(func(m: String) -> bool: return not m in Yamak.bitmis)
	Yamak.bitmis = []
	_yamakta = ler.size()
	for m: String in ler:
		await Yamak.sur(d, m)
		_yamakta -= 1


# ------------------------------------------------------------------ al, getir, namluya sür
func _tasi(m: String) -> void:
	await _al(m)
	# ağza götür: tuş gerekmez, varınca başlar
	var n := d.saha.nokta("agiz_yani")
	d.gos.hedef(Tanim.s("UI_CREW_LOAD"))
	d.gos.yardim("D_NAMLUYA")
	d.gos.ipucu("")
	while true:
		await d.kare_bekle()
		d.gos.isaret = t.agiz().origin + Vector3(0, 1.35, 0.15)      # namlunun ağzı, üstündeki tahta kapı değil
		d.istek = {"git": n, "yakin": 0.9}
		if Vector2(d.oyuncu.yer.x - n.x, d.oyuncu.yer.z - n.z).length() < 1.7:
			break
	if _yamakta > 0:      # yamak daha sürüyor: tahta kapıya değil, onun işine bakar
		d.oyuncu.kamera(func(_dt: float) -> Transform3D: return Transform3D(Basis.IDENTITY, t.position + Vector3(2.75, 2.10, -5.75)).looking_at(t.position + Vector3(0.0, 1.32, -4.75), Vector3.UP), 0.45)
	while _yamakta > 0:
		await d.kare_bekle()
	d.istek = {}
	d.gos.isaret = Vector3.INF
	d.oyuncu.agir = false
	await _agza_gir(m)


## Yığının başına varınca E (biraz uzaktayken sırtı dönükse alınmaz)
func _al(m: String) -> void:
	var n := d.saha.nokta(m)
	var yz := Tanim.s(AL_YAZI[m])
	d.gos.hedef(yz)
	while true:
		await d.kare_bekle()
		var f := Vector2(n.x - d.oyuncu.yer.x, n.z - d.oyuncu.yer.z)
		var b := -d.oyuncu.kam.global_transform.basis.z
		var olur := f.length() < 1.7 or f.length() < 2.6 and Vector2(b.x, b.z).normalized().dot(f.normalized()) > 0.2      # dibindeyken nereye baksa alır
		d.gos.isaret = n + Vector3(0, 1.0, 0)
		d.gos.arti_dolu = olur
		d.gos.ipucu("[E]  " + yz if olur else "")
		d.istek = {"git": n, "yakin": 1.9, "bak": n + Vector3(0, 0.5, 0), "yap": olur}
		if olur and d.girdi.yap():
			break
	d.gos.ipucu("")
	d.gos.arti_dolu = false
	d.oyuncu.el.al(m)
	d.oyuncu.agir = m == "gulle"
	d.ses.cal("al", -7.5)
	if m == "gulle":
		d.ses.cal("agir_otur", -12.0, 1.1)
		d.ses.cal("zorlan", -12.0)
	d.kare_sonra("doldur_" + m, 0.8)


func _kam(dt: float) -> Transform3D:
	_kay = _kay.lerp(Vector3.ZERO, 1.0 - exp(-5.0 * dt)) if _it <= 0.0 else _kay
	var g := t.position + ON_KAM + _kay
	return Transform3D(Basis.IDENTITY, g).looking_at(t.position + ON_BAK + _kay * 0.4, Vector3.UP)


## Kamera ağzın önüne geçer; parça iki elle ağza oturur, itilir, içeride yuvarlanıp gider
func _agza_gir(m: String) -> void:
	_kay = Vector3.ZERO
	d.oyuncu.kamera(_kam, 0.55)
	d.gos.arti = false
	d.ses.cal("savur", -14.0, 0.8)
	var el := d.oyuncu.el
	var e := el.esya(m)
	var ag := t.agiz()
	var alt := Vector3(0, -0.20, 0) if m == "gulle" else Vector3(0, -0.26, 0)
	var p0 := e.global_position
	var yol := [ag * (alt + Vector3(0.05, 0.02, -0.62)), ag * (alt + Vector3(0, 0, 0.10)), ag * (alt + Vector3(0, 0, 0.62))]
	var u := 0.0
	while u < 1.0:      # taşırken kamera döner
		await d.kare_bekle()
		u = minf(1.0, u + d.dt / 0.55)
		el.dunya = Transform3D(_yatay(), p0.lerp(yol[0], smoothstep(0.0, 1.0, u)))
	d.kare("doldur_agiz")
	d.ses.cal("zorlan", -7.0)
	u = 0.0
	_it = 1.0
	while u < 1.0:      # iter: el de baş da öne gider
		await d.kare_bekle()
		u = minf(1.0, u + d.dt / 0.62)
		var k := smoothstep(0.0, 1.0, u)
		_kay = Vector3(-0.10, -0.06, 0.38) * k
		el.dunya = Transform3D(_yatay() * Basis(Vector3.RIGHT, -k * 1.6 if m == "gulle" else 0.0), (yol[0] as Vector3).lerp(yol[1], minf(1.0, k * 2.0)) if k < 0.5 else (yol[1] as Vector3).lerp(yol[2], k * 2.0 - 1.0))
	# elden çıkar: içeri yuvarlanır
	var kopya := e.duplicate() as Node3D
	d.add_child(kopya)
	kopya.global_transform = e.global_transform
	el.cek()
	_it = 0.0
	d.ses.cal("yuvarlan" if m == "gulle" else "harbi", -4.0, 1.0)
	var tw := d.create_tween()
	tw.tween_property(kopya, "global_position", ag * (alt + Vector3(0, -0.02, 2.9)), 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if m == "gulle":
		tw.parallel().tween_property(kopya, "rotation:x", kopya.rotation.x + 6.0, 0.62)
	tw.tween_callback(kopya.queue_free)
	await d.bekle(0.42)
	d.ses.cal("agir_otur" if m == "gulle" else "harbi", -3.0, 0.8)
	d.efekt.sarsinti(0.25)


## Kameranın yönü, eğimi olmadan (eşya düz durur)
func _yatay() -> Basis:
	return Basis(Vector3.UP, d.oyuncu.kam.global_rotation.y)


# ------------------------------------------------------------------ tokmak ritmi
## Yamak tokmağını uzatır; oyuncu iki eliyle sapından tutar, işaret yeşildeyken bastırır. Her iyi vuruşta gülle biraz daha oturur.
func _tokmakla() -> void:
	var k: Dictionary = d.tanim["top"]
	var el := d.oyuncu.el
	d.gos.hedef(Tanim.s("UI_CREW_RAM"))
	var y := Yamak.kisi(d, "yamak1")
	var ag := t.agiz()
	var bas := Transform3D(Basis(Vector3(0, 1, 0), deg_to_rad(160.0)) * Basis(Vector3.RIGHT, -0.9), (y.position if y else ag.origin) + Vector3(0.45, 1.5, 0.25))
	if y:      # tokmak elden ele geçer: yamağın elindeki kalkar
		y.oyna("dur", 0.1)
		y._is = "dur"
	while el._iniyor:
		await d.kare_bekle()
	el.al("tokmak", false)
	el.dunya = bas
	el._gor = 1.0
	d.ses.cal("al", -5.0)
	_kay = Vector3.ZERO
	d.oyuncu.kamera(_kam, 0.3)
	d.gos.arti = false
	d.gos.ritim = 0.0
	d.gos.ritim_iyi = 0
	d.gos.ritim_kac = int(k["tokmak_iyi"])
	d.gos.ritim_alan = Tanim.v2(k["tokmak_alan"])
	d.gos.ipucu("[E]  " + Tanim.s("D_TOKMAK_TUS"))
	d.gos.yardim("D_TOKMAK_TUS")
	d.kare_sonra("doldur_ritim", 0.9)
	var faz := 0.0
	var iyi := 0
	var bek := 0.25
	var gel := 0.0
	var vur := 0.0           # 0 geride, 1 dipte
	var v := 0.0             # vuruşun hızı
	var hedef := 0.0
	var otur := 0.0
	while iyi < int(k["tokmak_iyi"]) or vur > 0.15:
		await d.kare_bekle()
		gel = minf(1.0, gel + d.dt / 0.32)
		faz = fmod(faz + d.dt * float(k["tokmak_hiz"]), 1.0)
		bek -= d.dt
		# itiş çabuk ve sert, geri çekiş yavaş; işaret yeşile gelirken tokmak kendiliğinden azıcık geri gelir (vuruşa hazırlanır)
		if hedef > 0.0:
			v = move_toward(v, 11.0, d.dt * 70.0)
			vur += v * d.dt
			if vur >= hedef:
				vur = hedef
				if hedef > 0.6:
					_vurdu(iyi, ag)
					otur += 0.07
				hedef = 0.0
				v = 0.0
		else:
			vur = move_toward(vur, 0.0, d.dt * 2.6)
		var ger := smoothstep(0.0, d.gos.ritim_alan.x, faz) * (1.0 - smoothstep(d.gos.ritim_alan.y, 1.0, faz)) if iyi < int(k["tokmak_iyi"]) else 0.0
		var ic_z := 0.66 + otur + vur * 0.42 - ger * 0.12
		_kay = Vector3(-0.05, -0.05, 0.24) * vur + Vector3(0, 0, -0.05) * ger
		_it = 1.0
		var dur := ag * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.05), Vector3(0.0, -0.16, ic_z - 1.10))
		el.dunya = bas.interpolate_with(dur, smoothstep(0.0, 1.0, gel)) if gel < 1.0 else dur
		d.gos.ritim = faz if iyi < int(k["tokmak_iyi"]) else -1.0
		var ic: bool = faz > d.gos.ritim_alan.x and faz < d.gos.ritim_alan.y
		d.istek = {"ritim": ic and bek <= 0.0 and iyi < int(k["tokmak_iyi"])}
		if bek <= 0.0 and iyi < int(k["tokmak_iyi"]) and d.girdi.yap():
			bek = 0.30
			hedef = 1.0 if ic else 0.45
			if ic:
				iyi += 1
				d.gos.ritim_iyi = iyi
				d.gos.buyuk(Tanim.s("UI_CREW_GOOD"), Color("8df0a4"), 0.6)
			else:
				d.ses.cal("demir_kucuk", -8.0, 0.8)
				d.gos.buyuk(Tanim.s("UI_CREW_EARLY" if faz <= d.gos.ritim_alan.x else "UI_CREW_LATE"), Color("ff9a78"), 0.6)
	d.istek = {}
	d.gos.ritim = -1.0
	d.gos.ipucu("")
	el.dunya = null
	el.birak()
	if y:
		y._is = "tokmak_dur"
		y.oyna("tokmak_dur", 0.1)


func _vurdu(iyi: int, ag: Transform3D) -> void:
	d.ses.cal("harbi", 1.0, 0.86 + 0.05 * iyi)
	d.ses.cal("agir_otur", -8.0, 0.8)
	d.ses.cal("zorlan", -13.0, 1.0)
	d.efekt.sarsinti(0.42)
	d.efekt.fov(3.0, 0.22)
	d.efekt.toz(ag * Vector3(0.1, -0.35, -0.10), 0.55)      # ağızdan barut tozu solur
