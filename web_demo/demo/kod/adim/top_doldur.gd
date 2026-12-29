extends RefCounted
## ADIM top_doldur: oyuncu malzemeyi alır, namluya sürer, tokmakla ritim tutturur, topun arkasına geçer. "sira": barut, tapa, gulle, tokmak;
## "yamak": listesindeki parçayı yamak taşır. Sayılar oyunun combat/cannon_crew.gd'sinden (tanım "top").

const AL_YAZI := {"barut": "UI_CREW_TAKE_POWDER", "gulle": "UI_CREW_TAKE_BALL", "tokmak": "UI_CREW_TAKE_RAMMER"}
const SATIR := ["UI_GUN_POWDER", "UI_GUN_WAD", "UI_GUN_BALL", "UI_GUN_RAM", "UI_GUN_AIM", "UI_GUN_FIRE"]
const SIRA_NO := {"barut": 0, "tapa": 1, "gulle": 2, "tokmak": 3}

var d: Demo
var a: Dictionary
var t: Top
var _yamak_bitti := true
var _yamak_sira := false
var _agiz_yer := Vector3.ZERO


func hazirla(p: Demo, _ad: Dictionary) -> void:
	p.oyuncu.isinla(p.saha.nokta("nisan"), p.saha.hedef)


func kos(p: Demo, ad: Dictionary) -> void:
	d = p
	a = ad
	t = d.top
	d.oyuncu.serbest()
	d.gos.arti = true
	t.siperlik(false)
	d.soz.de(a.get("bas_soz", []))
	var tw := d.create_tween()      # doldurmada namlu düze iner
	tw.tween_method(func(e: float) -> void: t.aci = e; t.yaz(), t.aci, 0.0, 1.4)
	for m: String in a.get("yamak", []):
		_yamak_bitti = false
		_yamak(m)
	for m: String in a["sira"]:
		d.gos.liste("UI_GUN_TITLE", SATIR, SIRA_NO[m])
		if m in a.get("yamak", []):
			_yamak_sira = true
			continue
		await _tasi(m)
	await _nisana_git()


## Oyuncu: git, al, namluya götür, sür
func _tasi(m: String) -> void:
	var n := d.saha.nokta(m)
	_agiz_yer = d.saha.nokta("agiz_yani")
	if n.x < t.position.x:      # malzeme hangi yandaysa namlunun o yanından sürülür
		_agiz_yer.x = 2.0 * t.position.x - _agiz_yer.x
	await _var(n, 2.3, AL_YAZI[m])
	d.oyuncu.el.al(m)
	d.oyuncu.agir = m == "gulle"
	d.ses.cal("al", -7.5)
	if m == "gulle":
		d.ses.cal("agir_otur", -12.0, 1.1)
	d.kare_sonra("doldur_" + m, 0.8)
	await _var(_agiz_yer, 1.9, "UI_CREW_RAM" if m == "tokmak" else "UI_CREW_LOAD")
	while _yamak_sira and not _yamak_bitti:      # sıra yamakta: o sürerken beklenir
		await d.kare_bekle()
	d.oyuncu.agir = false
	if m == "tokmak":
		await _tokmakla()
		return
	# eldeki parça namluya kayar
	var e := d.oyuncu.el.esya(m)
	var g := e.global_transform
	var kopya := e.duplicate() as Node3D
	d.add_child(kopya)
	kopya.global_transform = g
	kopya.visible = true
	d.el_birak()
	var ag := t.agiz()
	var tw := d.create_tween()
	tw.tween_property(kopya, "global_position", ag.origin - ag.basis.z * 0.5, 0.32).set_trans(Tween.TRANS_SINE)
	tw.tween_property(kopya, "global_position", ag.origin + ag.basis.z * 1.8, 0.35)
	await tw.finished
	kopya.queue_free()
	d.ses.cal("agir_otur" if m == "gulle" else "harbi", -5.0 if m == "gulle" else -9.0)
	if m == "gulle":
		d.efekt.sarsinti(0.22)
	d.efekt.toz(ag.origin - ag.basis.z * 0.3, 0.7)
	d.gos.buyuk(Tanim.s(SATIR[SIRA_NO[m]]), Gosterge.ALTIN, 0.8)


## Bir yere varıp E'ye basılmasını bekler
func _var(n: Vector3, yakin: float, yazi: String) -> void:
	while true:
		await d.kare_bekle()
		var u := Vector2(d.oyuncu.yer.x - n.x, d.oyuncu.yer.z - n.z).length()
		var var_mi := u < yakin
		d.gos.hedef(Tanim.s(yazi))
		d.gos.isaret = n + Vector3(0, 1.3, 0)
		d.gos.arti_dolu = var_mi
		d.gos.ipucu("[E]  " + Tanim.s(yazi) if var_mi else "")
		d.istek = {"git": n, "yakin": yakin * 0.75, "yap": true}
		if var_mi and d.girdi.yap():
			break
	d.gos.ipucu("")
	d.gos.isaret = Vector3.INF
	d.gos.arti_dolu = false


## Yamak tapayı baştan gidip alır, namlunun yanında bekler; barut girince kendi aletiyle sürer
func _yamak(_m: String) -> void:
	var k: Figuran = d.kisiler.get("yamak1")
	if k == null:
		_yamak_bitti = true
		return
	k.yuru(d.saha.nokta("tapa_yani"), true)
	await k.vardi
	k.bak(d.saha.nokta("tapa"))
	await d.bekle(0.6)
	d.ses.cal("al", -14.0, 0.9, k.position)
	k.yuru(d.saha.nokta("agiz_bek"), true)
	await k.vardi
	k.bak(t.agiz().origin)
	while not _yamak_sira:
		await d.kare_bekle()
	k.yuru(d.saha.nokta("agiz_sol"), true)
	await k.vardi
	k.bak(t.agiz().origin)
	await d.bekle(0.2)
	k.sur()
	for i in 2:
		await d.bekle(0.8)
		d.ses.cal("harbi", -9.0, 1.05, t.agiz().origin)
		d.efekt.toz(t.agiz().origin, 0.6)
	_yamak_bitti = true
	await d.bekle(0.8)
	k.yuru(d.saha.nokta("yamak1"))
	k.bak(d.saha.nokta("top"))


# ------------------------------------------------------------------ tokmak ritmi
var _it := 0.0

func _tokmakla() -> void:
	var k: Dictionary = d.tanim["top"]
	d.gos.hedef(Tanim.s("UI_CREW_RAM"))
	d.el_birak()
	var tok := d.oyuncu.el.esya("tokmak").duplicate() as Node3D
	t.pivot.add_child(tok)
	tok.visible = true
	tok.rotation = Vector3.ZERO
	tok.scale = Vector3.ONE      # boyu El.TUT ölçeğinden
	_it = 0.0
	var ag := t.agiz()
	var kam := func(_dt: float) -> Transform3D:
		var x := t.agiz()
		var g := x.origin + Vector3(2.25, 0.55, -1.25)
		return Transform3D(Basis.IDENTITY, g + Vector3(0, 0, _it * 0.10)).looking_at(x.origin + Vector3(-0.35, -0.12, -0.35 + _it * 0.15), Vector3.UP)
	d.oyuncu.kamera(kam, 0.5)
	d.gos.arti = false
	d.gos.ritim = 0.0
	d.gos.ritim_iyi = 0
	d.gos.ritim_kac = int(k["tokmak_iyi"])
	d.gos.ritim_alan = Tanim.v2(k["tokmak_alan"])
	d.gos.ipucu("[E]  " + Tanim.s("D_TOKMAK_TUS"))
	d.kare_sonra("doldur_ritim", 1.0)
	var faz := 0.0
	var iyi := 0
	var bek := 0.4
	while iyi < int(k["tokmak_iyi"]):
		await d.kare_bekle()
		faz = fmod(faz + d.dt * float(k["tokmak_hiz"]), 1.0)
		bek -= d.dt
		_it = maxf(0.0, _it - d.dt * 3.4)
		# tokmağın başı namlunun içinde, sapı dışarıda: her iyi vuruşta içeri oturur
		tok.position = Vector3(0, 0, Top.AGIZ.z - 0.35 + smoothstep(0.0, 1.0, _it) * 0.95)
		d.gos.ritim = faz
		var ic: bool = faz > d.gos.ritim_alan.x and faz < d.gos.ritim_alan.y
		d.istek = {"ritim": ic and bek <= 0.0}
		if bek <= 0.0 and d.girdi.yap():
			bek = 0.15
			_it = 1.0 if ic else 0.35
			if ic:
				iyi += 1
				d.gos.ritim_iyi = iyi
				d.ses.cal("harbi", -1.0, 0.92 + 0.05 * iyi)
				d.efekt.sarsinti(0.30)
				d.efekt.toz(ag.origin - ag.basis.z * 0.2, 0.8)
				d.gos.buyuk(Tanim.s("UI_CREW_GOOD"), Color("8df0a4"), 0.7)
			else:
				d.ses.cal("demir_kucuk", -8.0, 0.8)
				d.gos.buyuk(Tanim.s("UI_CREW_EARLY" if faz <= d.gos.ritim_alan.x else "UI_CREW_LATE"), Color("ff9a78"), 0.7)
	await d.bekle(0.45)
	d.gos.ritim = -1.0
	d.gos.ipucu("")
	d.gos.arti = true
	tok.queue_free()
	d.oyuncu.el.geri("tokmak")
	d.oyuncu.isinla(d.saha.nokta("agiz_yani"), t.position + Vector3(0, 1.5, 6.0))
	d.oyuncu.serbest(0.5)


func _nisana_git() -> void:
	d.gos.liste("UI_GUN_TITLE", SATIR, 4)
	await _var(d.saha.nokta("nisan"), 2.0, "UI_CREW_GO_AIM")
	d.ses.cal("sec", -10.0)
