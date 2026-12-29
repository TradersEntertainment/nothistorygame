class_name GeceSavasi
extends Node3D
## GECE SAVAŞI: gece hücumunun sahnesi (meşaleler, siperler, bölükler, ok yağmuru, iki tarafın topları). gece, kosu, don ve geri_sar adımları
## aynı sahneyi kullanır: var g := await GeceSavasi.al(d). İlk çağıran kurar (perde inikken, her karede bir parça), öbürleri hazır bulur.
## Bütün yerler ve sayılar tanımdadır ("gece_savasi"). savas(true): çevrede savaş kendi kendine sürer.

static var o: GeceSavasi

var d: Demo
var a: Dictionary
var mesale: Mesale
var oklar: OkYagmuru
var yol: KosuYolu
var bolukler: Array = []           # Kosucu ya da KosuBolugu (aynı işlevler)
var savrulma: Savrulma
var _savas := false
var _t := {"bizim": 1.0, "surdan": 0.6, "top": 2.0, "nara": 3.0}
var _r := RandomNumberGenerator.new()
var _parlak: Array = []            # [yer, geçen, süre, güç, menzil, renk, yerden yüksekliği] anlık parlamalar
var atesler: Array[Vector3] = []   # yanan odunlar (x, z, yarıçap): kimse içinden koşmaz
var _yangin: Array = []            # [yer, geçen, ömür, evre] yere düşen ateşler


static func al(p: Demo) -> GeceSavasi:
	if not is_instance_valid(o):
		o = GeceSavasi.new()
		o.name = "GeceSavasi"
		p.add_child(o)
		await o._kur(p)
	while not o.is_node_ready() or o.savrulma == null:
		await p.get_tree().process_frame
	return o


func _kur(p: Demo) -> void:
	d = p
	a = d.tanim["gece_savasi"]
	_r.seed = 5
	var sure := {"t": Time.get_ticks_usec(), "n": 0}
	var kare := func() -> void:      # her parça kendi karesinde: en uzun kare kısa kalır (?dokum=1 süreleri yazar)
		if d.kopru.param("dokum") != "":
			print("OLC GECE KURULUS %d. parca %.0f ms" % [sure["n"], (Time.get_ticks_usec() - int(sure["t"])) / 1000.0])
		sure["n"] += 1
		await d.get_tree().process_frame
		sure["t"] = Time.get_ticks_usec()
	Levha.al(d)
	d.saha.set_.zemin("gedik")
	await kare.call()
	d.yikim.kur_asama(int(a["asama"]))
	d.saha.hal("gece")
	d.efekt.gece(true)
	d.efekt.temizle()
	await kare.call()
	yol = KosuYolu.new()
	add_child(yol)
	yol.kur(a["yol"], d.saha)
	mesale = Mesale.new()
	add_child(mesale)
	mesale.kur(a["mesaleler"], d.saha)
	for q: Dictionary in a["mesaleler"]:
		if q["tur"] == "odun":
			atesler.append(Vector3(q["yer"][0], q["yer"][1], 0.75 * float(q.get("boy", 1.0))))
	await kare.call()
	oklar = OkYagmuru.new()
	add_child(oklar)
	oklar.kur(d.saha)
	oklar.dinleyen = func() -> Vector3: return d.oyuncu.kam.global_position
	await kare.call()
	for q: Dictionary in a["kosucular"]:
		var k: Node3D = _boluk(q)
		add_child(k)
		k.call("kur", q, d.saha)
		k.set("oyuncu", func() -> Vector3: return d.oyuncu.yer)
		if "atesler" in k:
			k.set("atesler", atesler)
		if "esle" in k and q.get("esle", false):
			k.set("esle", func() -> float: return d.oyuncu.yer.z)
		bolukler.append(k)
		await kare.call()
	if bolukler[0].has_method("mesaleler"):
		mesale.ek = Callable(bolukler[0], "mesaleler")
	var s := Savrulma.new()
	add_child(s)
	s.kur(a["savrulma"], d.saha)
	await kare.call()
	Levha.al().ciz["savas"] = _ciz
	gunduzu_gizle(true)
	savrulma = s


## "tur": "kosucu" ise ordunun ortak koşucusu (kod/kosucu.gd). Gediğe koşan bölük KosuBolugu'dur: dolgu daralınca sıkışır, oyuncunun önünü açar
func _boluk(q: Dictionary) -> Node3D:
	if q.get("tur", "") == "kosucu" and ResourceLoader.exists("res://kod/kosucu.gd"):
		return (load("res://kod/kosucu.gd") as GDScript).new()
	return KosuBolugu.new()


## Bataryanın başındaki kalabalık ve ordugâh gece koşusunda arkada kalır: çizilmesin
func gunduzu_gizle(evet: bool) -> void:
	for ad: String in a.get("gizle", []):
		d.saha.goster(ad, not evet)
	for ad: String in d.kisiler:
		if ad != a["urban"]["ad"]:
			(d.kisiler[ad] as Node3D).visible = not evet
	for q: Dictionary in d.kalabalik._kume:
		if String(q["d"]["ad"]) in a.get("gizle_kume", []):
			for x: Dictionary in q["l"]:
				x["k"].gorunur = not evet
		else:      # surun üstündekiler: gece ince ağ yalnız dibine gelince
			for tp: Node3D in q["tp"]:
				if evet:
					tp.menzil = [9.0, 30.0, 70.0]
					tp.golge_menzil = 9.0


## Bölükler başlangıç yerinde, Urban öndeki siperde
func dizil() -> void:
	mesale.gor(true)
	oklar.temizle()
	for k: Node3D in bolukler:
		k.call("dizil")
	var u: Dictionary = a["urban"]
	var f: Figuran = d.kisiler[u["ad"]]
	f.isinla(Vector3(u["yer"][0], d.saha.zemin_y(u["yer"][0], u["yer"][1]), u["yer"][1]))
	f.bak(Vector3(u["bak"][0], 0, u["bak"][1]), true)


func hepsi(ad: String, l: Array = []) -> void:
	for k: Node3D in bolukler:
		if k.has_method(ad):
			k.callv(ad, l)


func savas(evet: bool) -> void:
	_savas = evet


# ------------------------------------------------------------------ olaylar
## Anlık ışık: patlama, uzak atış
func parla(yer: Vector3, guc: float, menzil: float, sn: float, renk := Color(1.0, 0.62, 0.30)) -> void:
	if _parlak.size() > 5:
		_parlak.pop_front()
	_parlak.append([yer, 0.0, sn, guc, menzil, renk, maxf(0.05, yer.y - d.saha.zemin_y(yer.x, yer.z))])


## Bizim okçular: arkadan, başların üstünden sura
func bizim_salvo(n: int, yanan := 0.6) -> void:
	var q: Dictionary = a["bizim_ok"]
	oklar.yagdir(_kutu(q["bas"]), _kutu(q["son"]), n, 0.55, q["ucus"], yanan)


## Surdan: oyuncunun önüne ve çevresine (tepesine değil)
func surdan_ok(n: int, sokul := 1.0, yanan := 0.3) -> void:
	var o2 := d.oyuncu.yer
	var q: Dictionary = a["sur_ok"]
	for i in n:
		var x := o2.x + _r.randf_range(-9.0, 9.0) * sokul
		var z := o2.z - _r.randf_range(-3.0, 13.0) * sokul
		if absf(x - o2.x) < 0.9 and absf(z - o2.z) < 1.4:
			x += 1.8
		z = maxf(z, 19.0)
		if z < float(d.saha.sur["hendek_z"][1]) + 0.5 and _r.randf() < 0.6:
			x = clampf(x, -2.2, 2.2)
		var p0 := Vector3(clampf(o2.x * 0.5 + _r.randf_range(-20.0, 20.0), -34.0, 34.0), q["y"], q["z"])
		if absf(p0.x) < 5.6:
			p0.x = 5.6 * signf(p0.x + 0.01)
		var h := Vector3(x, d.saha.zemin_y(x, z) - 0.06, z)
		oklar.at(p0, h, 0.55 + p0.distance_to(h) / 58.0, _r.randf() < yanan, _r.randf() * 0.45)


## Yere düşen: taş gülle (ates false: patlamaz; toprağı fışkırtır, kesek ve birkaç kıvılcım saçar) ya da surdan atılan ateş çömleği (ates: kırıldığı
## yerde alçak alevle yanar kalır). Önce ıslığı duyulur; yakındakiler siner
func yere(p: Vector3, g := 1.0, ates := false, islik := true) -> void:
	p.y = d.saha.zemin_y(p.x, p.z)
	if islik:
		d.ses.cal("gulle_gec", -5.0, 1.0, p)
		await d.bekle(0.42)
	if ates:
		d.efekt.yer_vur(p, 0.5 * g)
		d.ses.cal("gulle_yer", -4.0, 1.25, p)
		_yangin.append([p, 0.0, 11.0, _r.randf()])
		if _yangin.size() > 5:
			_yangin.pop_front()
		parla(p + Vector3(0, 0.8, 0.3), 3.2, 11.0, 0.5)
	else:
		d.efekt.yer_vur(p, g)
		d.efekt.toprak_fiskiyesi(p, g)
		d.efekt.kivilcim_sac(p + Vector3(0, 0.1, 0), Vector3(0, 1.0, 0.3), int(7 * g), 7.0)
		d.ses.cal("gulle_yer", 0.0, 0.85, p)
		d.ses.cal("gumbur", -7.0, 1.15, p)
	hepsi("sin", [p, 6.5])


## Bizim topların güllesi surun yüzüne vurur
func sura(p: Vector3, g := 0.5) -> void:
	d.efekt.uzak_vurus(p)
	for i in 8:
		d.efekt.kirik(p + Vector3(0, 0, 0.3), Vector3(_r.randf_range(-4, 4), _r.randf_range(-1, 5), _r.randf_range(3, 9)), _r.randf_range(0.10, 0.34), Color.WHITE * _r.randf_range(0.8, 1.1), 2.0)
	d.ses.cal("gulle_duvar", -4.0, _r.randf_range(0.8, 1.0), p)
	parla(p + Vector3(0, 0, 1.6), 6.0 * g, 14.0, 0.34)
	d.efekt.sarsinti(0.16 * clampf(34.0 / d.oyuncu.yer.distance_to(p), 0.3, 1.4))


func _kutu(q: Array) -> AABB:
	return AABB(Vector3(q[0], q[1], q[2]), Vector3(q[3] - q[0], q[4] - q[1], q[5] - q[2]))


# ------------------------------------------------------------------ sürüş
func _process(dt: float) -> void:
	for i in range(_parlak.size() - 1, -1, -1):
		var q: Array = _parlak[i]
		q[1] += dt
		if q[1] >= q[2]:
			_parlak.remove_at(i)
	if _parlak.is_empty():
		NoktaIsik.kaldir("parlama")
	else:
		var en: Array = _parlak[0]
		for q: Array in _parlak:
			if _guc(q) > _guc(en):
				en = q
		NoktaIsik.koy("parlama", en[0], en[4], en[5], _guc(en), 0.0, true)
	for i in range(_yangin.size() - 1, -1, -1):
		_yangin[i][1] += dt
		if _yangin[i][1] > _yangin[i][2]:
			_yangin.remove_at(i)
	if not _yangin.is_empty():
		var q: Array = _yangin[-1]
		NoktaIsik.koy("yangin", q[0] + Vector3(0, 0.7, 0), 9.0, Mesale.RENK, 2.4 * _sonum(q), 0.16)
	else:
		NoktaIsik.kaldir("yangin")
	if not _savas:
		return
	for k: String in _t:
		_t[k] -= dt
	if _t["bizim"] <= 0.0:
		_t["bizim"] = _r.randf_range(3.2, 4.6)
		bizim_salvo(12)
	if _t["surdan"] <= 0.0:
		_t["surdan"] = _r.randf_range(0.55, 0.95)
		surdan_ok(_r.randi_range(2, 4))
		d.kalabalik.olay("ok")
	if _t["top"] <= 0.0:
		_t["top"] = _r.randf_range(2.6, 4.4)
		var v: Array = a["vuruslar"][_r.randi() % (a["vuruslar"] as Array).size()]
		d.ses.cal("top_uzak", -5.0, _r.randf_range(0.85, 1.05))
		sura(Vector3(v[0], v[1], float(d.saha.sur["dis_z"][1])))
	if _t["nara"] <= 0.0:
		_t["nara"] = _r.randf_range(2.4, 4.0)
		d.ses.cal("nara", -9.0, _r.randf_range(0.9, 1.05), d.oyuncu.yer + Vector3(_r.randf_range(-7, 7), 1.6, _r.randf_range(-7, 2)))


static func _guc(q: Array) -> float:
	var u := 1.0 - float(q[1]) / float(q[2])
	return float(q[3]) * u * u


static func _sonum(q: Array) -> float:
	return smoothstep(0.0, 0.12, float(q[1])) * clampf((float(q[2]) - float(q[1])) * 0.4, 0.0, 1.0)


func _ciz(l: Levha) -> void:
	for q: Array in _parlak:
		var g := _guc(q)
		l.ekle(Levha.HALE, q[0], float(q[4]) * 0.55, float(q[4]) * 0.55, Color(1.0, 0.42, 0.12, 0.0), minf(1.6, g * 0.22), 0.0, Vector3.UP, q[6])
	for q: Array in _yangin:
		var k := _sonum(q)
		for i in 4:
			var ac := i * 1.7 + float(q[3]) * 6.0
			l.ekle(Levha.ALEV, q[0] + Vector3(sin(ac), 0.0, cos(ac)) * 0.55 * (i % 3), 0.85 * k, (1.35 - 0.2 * i) * k, Color.WHITE, 1.0, float(q[3]) + i * 0.23)
		l.ekle(Levha.HALE, q[0] + Vector3(0, 0.5, 0), 4.6, 4.6, Color(1.0, 0.30, 0.055, 0.0), 0.5 * k, 0.0, Vector3.UP, 0.5)
