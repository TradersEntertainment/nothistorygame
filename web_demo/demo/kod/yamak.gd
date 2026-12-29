class_name Yamak
extends RefCounted
## YAMAKLAR: topun ağzındaki iki kişinin işi. Kepçeli (yamak2) barutu sürer, tokmaklı (yamak1) tapayı ve gülleyi bastırır. Oyuncu doldururken yanında
## çalışırlar, ıskadan sonra ve son atıştan önce topu baştan sona onlar doldurur; gülle gelince bağırıp yere siner.
##   hazir(d): ağzın soluna geçip beklerler · sur(d, "barut"|"tapa"): öne çıkıp bir kez sürer, kenara döner (await) · doldur(d, isler): kısa film
##   nisana(d, sn): kamera topun sağından nişan yerine süzülür (await) · sin(d, yer, sn): gülle geliyor · topla(d): herkes yerine

const KIM := {"barut": "yamak2", "tapa": "yamak1"}
const KLIP := {"barut": "kepce_sur", "tapa": "tokmak_it"}
const IS := {"barut": "kepce_dur", "tapa": "tokmak_dur"}
const BEKLE := {"yamak1": Vector3(-2.05, 0, -5.05), "yamak2": Vector3(-2.75, 0, -5.85)}      # topun yerelinde: namlunun solu, oyuncunun karşısı
const ON := Vector3(-0.05, 0, -5.80)      # ağzın önü: alet buradan namluya girer
const IZLE := {"yamak1": Vector3(4.15, 0, -4.55), "yamak2": Vector3(5.15, 0, -3.65)}      # namlu soğurken bekledikleri yer: oyuncunun sağı, elleri boş
const SIPER := {"yamak1": Vector3(4.95, 0, -5.55), "yamak2": Vector3(6.5, 0, -3.9)}      # gülle gelince çitin dibi
const ALET := {"yamak1": ["tokmak_dur", "tokmak_yuru"], "yamak2": ["kepce_dur", "kepce_yuru"]}
const HIZ := 1.55                         # iş klipleri bu kadar hızlı döner (acele ediyorlar)


static var bitmis: Array = []      # önceden sürülmüş parçalar: sıradaki doldurma bunları atlar


static func kisi(d: Demo, ad: String) -> Figuran:
	return d.kisiler.get(ad)


static func hazir(d: Demo, hemen := false) -> void:
	for ad: String in BEKLE:
		var k := kisi(d, ad)
		if k == null:
			continue
		k._is = ALET[ad][0]
		k._yuru = ALET[ad][1]
		k._kos = ""
		if hemen:
			k.isinla(d.saha.yer(BEKLE[ad]))
			k.bak(d.top.agiz().origin, true)
		else:
			k.yuru(d.saha.yer(BEKLE[ad]), true)
			k.bak(d.top.agiz().origin)


## Namlu kızgınken aletlerini bırakıp oyuncunun yanında beklerler (gülle gelirse koşabilsinler)
static func izle(d: Demo) -> void:
	for ad: String in IZLE:
		var k := kisi(d, ad)
		if k:
			k._is = "dur"
			k._yuru = "yuru"
			k._kos = "kos"
			k.yuru(d.saha.yer(IZLE[ad]), true)
			k.bak(d.top.agiz().origin)


## Sıradaki yamak şimdiden ağzın önüne geçer (öbür iş biterken)
static func one(d: Demo, is_: String) -> void:
	var k := kisi(d, KIM[is_])
	if k:
		k.yuru(d.saha.yer(ON), true)
		k.bak(d.top.agiz().origin)


## Bir yamak öne çıkar, aletini namluya sürer, kenara çekilir
static func sur(d: Demo, is_: String, kez := 1) -> void:
	var k := kisi(d, KIM[is_])
	if k == null:
		return
	var on := d.saha.yer(ON)
	k.yuru(on, true)
	k.bak(d.top.agiz().origin)
	var bek := 0.0
	while k.yuruyor() and bek < 4.0:
		await d.kare_bekle()
		bek += d.dt
	await vur(d, k, is_, kez)
	k.yuru(d.saha.yer(BEKLE[k.ad]), true)
	k.bak(d.top.agiz().origin)
	bek = 0.0
	while k.position.distance_to(on) < 0.9 and bek < 1.5:      # ağzın önü boşalmadan iş bitmiş sayılmaz
		await d.kare_bekle()
		bek += d.dt


## Olduğu yerde kez kere sürer: klip hızlı döner, her sürüşte ağızdan toz çıkar
static func vur(d: Demo, k: Figuran, is_: String, kez: int) -> void:
	var sn := float(k.k.f.klip[KLIP[is_]][3]) / HIZ if k.k.f.klip.has(KLIP[is_]) else 1.6
	for i in kez:
		k.k.oyna(KLIP[is_], 0.12, HIZ, true)
		k._simdi = KLIP[is_]
		await d.bekle(sn * 0.42)
		d.ses.cal("harbi", -5.0, 0.9 if is_ == "tapa" else 1.15, d.top.agiz().origin)
		d.efekt.toz(d.top.agiz().origin + Vector3(0, -0.2, -0.15), 0.7)
		await d.bekle(sn * 0.50)
	k.oyna(IS[is_], 0.25)


## Yamaklar topu doldurur: iki kısa çekim (kepçe sağ önden, gülle ve tokmak sol önden). Karartmadan karartmaya değil, kesmeyle geçer.
## isler: ["barut", "gulle"] ya da ["gulle"]. Oyuncu E ya da tıkla kısaltabilir.
static func doldur(d: Demo, isler: Array) -> void:
	var y1 := kisi(d, "yamak1")
	var y2 := kisi(d, "yamak2")
	var t := d.top
	var ag := t.agiz().origin
	if d.gos._perde.color.a < 0.9:
		await d.gos.perde(1.0, 0.12)
	d.el_birak()
	d.gos.arti = false
	d.gos.isaret = Vector3.INF
	d.gos.ipucu(Tanim.s("D_YAMAK_DOLDURUR"))
	t.siperlik(false, 0.01)
	hazir(d, true)
	if "barut" in isler and y2:
		_kam(d, Vector3(3.25, 2.25, -5.75), Vector3(0.0, 1.30, -4.35), 0.18)
		y2.isinla(d.saha.yer(ON))
		y2.bak(ag, true)
		await d.gos.perde(0.0, 0.12)
		await vur(d, y2, "barut", 1)
	var g := d.top.gulle.duplicate() as MeshInstance3D      # gülle ağızda durur, tokmak iter
	d.add_child(g)
	g.top_level = true
	g.visible = true
	g.scale = Vector3.ONE * 0.74
	g.global_position = ag + Vector3(0.0, -0.22, -0.05)
	if y1:
		y1.isinla(d.saha.yer(ON + Vector3(0, 0, -0.10)))
		y1.bak(ag, true)
		if y2:
			y2.isinla(d.saha.yer(Vector3(1.75, 0, -5.2)))
			y2.bak(ag, true)
	_kam(d, Vector3(-2.55, 2.15, -5.80), Vector3(0.1, 1.30, -4.45), -0.18)
	d.gos.perde(0.0, 0.12)
	d.kare_sonra("yamak_gulle", 0.5)
	if y1:
		vur(d, y1, "tapa", 2)
	d.ses.cal("zorlan", -8.0, 1.0, ag)
	var tw := d.create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(g, "global_position", ag + Vector3(0, -0.24, 2.6), 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(g, "rotation:x", 7.0, 0.75)
	tw.tween_callback(g.queue_free)
	await d.bekle(0.35)
	d.ses.cal("yuvarlan", -8.0, 1.0, ag)
	await d.bekle(1.55)
	d.gos.ipucu("")


static func _kam(d: Demo, g: Vector3, b: Vector3, kay: float) -> void:
	var s := {"t": 0.0}
	d.oyuncu.kamera(func(dt: float) -> Transform3D:
		s["t"] += dt
		var p := d.top.position + g + Vector3(0, 0, kay * float(s["t"]))
		return Transform3D(Basis.IDENTITY, p).looking_at(d.top.position + b, Vector3.UP), 0.001)


## Kamera şimdiki yerinden topun sağ yanı boyunca nişan yerine süzülür; siperlik bu arada kalkar
static func nisana(d: Demo, sn := 1.35) -> void:
	var t := d.top
	var k: Dictionary = d.tanim["top"]
	var b := d.oyuncu.kam.global_transform
	if b.origin.x < t.position.x:      # film sol yandan bitti: kesmeyle sağa geçer (namlunun ağzından geçip gitmesin); sağdaki yamak kameranın önünden geçmez
		var y2 := kisi(d, "yamak2")
		if y2:
			y2.isinla(d.saha.nokta("yamak2"))
		b = Transform3D(Basis.IDENTITY, t.position + Vector3(3.10, 2.25, -5.35)).looking_at(t.position + Vector3(0.0, 1.45, -3.6), Vector3.UP)
	var p0 := b.origin
	var y := Basis(Vector3.UP, deg_to_rad(t.yon))
	var p3 := t.position + y * Vector3(k["nisan_yan"], k["nisan_yuk"], k["nisan_geri"])
	var p1 := t.position + Vector3(2.95, 2.35, minf(p0.z - t.position.z, -4.9))
	var p2 := t.position + Vector3(2.75, 2.55, -1.0)
	var a0 := fposmod(b.basis.get_euler().y, TAU)      # yüzü ordugâhtan namluya, oradan sura döner (hep namlu yanından)
	var a1 := deg_to_rad(t.yon)
	var e0 := b.basis.get_euler().x
	var s := {"t": 0.0}
	d.oyuncu.isinla(d.saha.nokta("nisan"), d.saha.hedef)
	t.siperlik(true)
	topla(d)
	d.ses.cal("savur", -10.0, 0.8)
	d.oyuncu.kamera(func(dt: float) -> Transform3D:
		s["t"] += dt / sn
		var u := smoothstep(0.0, 1.0, float(s["t"]))
		var p := p0.bezier_interpolate(p1, p2, p3, u)
		return Transform3D(Basis.from_euler(Vector3(lerpf(e0, 0.0, u), lerpf(a0, a1, smoothstep(0.05, 0.92, u)), 0)), p), 0.001)
	while float(s["t"]) < 1.0:
		await d.kare_bekle()


## Herkes yerine; top ateşlenmeden ağzın önü boşalsın
static func topla(d: Demo) -> void:
	for ad: String in BEKLE:
		var k := kisi(d, ad)
		if k:
			k.yerine(d.saha.nokta("top"))


## Gülle geliyor: yakındakiler bağırır, uzağa kaçan kaçar, kaçamayan çöker; sn sonra işine döner
static func sin(d: Demo, yer: Vector3, sn: float) -> void:
	var i := 0
	for ad: String in d.kisiler:
		var k: Figuran = d.kisiler[ad]
		var u := k.position.distance_to(yer)
		if u > 13.0:
			continue
		i += 1
		_sin1(d, k, yer, sn, 0.10 * i, (u < 6.5 or SIPER.has(ad)) and k._kos != "" and k.k.f.klip.has("kos"))


static func _sin1(d: Demo, k: Figuran, yer: Vector3, sn: float, bek: float, kac: bool) -> void:
	await d.bekle(bek)
	var eski := k.position
	if kac:      # elinde uzun sap olan koşmaz, olduğu yere çöker
		var y := (k.position - yer) * Vector3(1, 0, 1)
		k.yuru(d.saha.yer(SIPER[k.ad]) if SIPER.has(k.ad) else k.position + y.normalized() * 2.6, true)
		while k.yuruyor() and bek < sn * 0.66:
			await d.kare_bekle()
			bek += d.dt
	else:
		await d.bekle(clampf(sn * 0.45, 0.3, 1.0))
		bek += clampf(sn * 0.45, 0.3, 1.0)
	k.bak(yer)
	k._hedef = Vector3.INF
	var kal := maxf(sn - bek, 0.0) + 0.9      # gülle düşüp toprak yağana dek çömelik kalır (klibin ortası çömelik, sonu doğrulma)
	k.oyna("comel" if k.k.f.klip.has("comel") else "irkil", 0.18, 1.12 / kal)
	k.k.faz = 0.12
	await d.bekle(kal + 0.2)
	k.oyna(k._is, 0.4)
	if kac:
		k.yuru(eski, true)
	k.bak(d.top.agiz().origin)
