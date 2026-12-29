extends RefCounted
## ADIM kosu: gediğe gece hücumu. Müzik nefesini tutarken siperde beklenir; davullar girince bölük fırlar, oyuncu onlarla koşar. Yol iki:
## ortadan (hızlı, ok yağmuru altında) ya da siperlerin ardından (oklar tahtaya saplanır). Yakına düşen gülle devirir, bir asker kaldırır; kaybetmek yok.
## Tepede yolu kesen kalkanı oyuncu iter (E), sonra geri çekilme borusu çalar, kendi doldurduğun topun ağzı parlar. Boşluk basılı: tepeye atlar.
## Ayarlar: davul (müziğin patladığı sn), bas [x,z], bak [x,y,z], hiz, sinir, engeller, tepe_z, devir_z, soz'ler, gulleler [[z, yan, ileri, ateş]…],
## itis {figur, yer [x,z], kac, geri (m), kacar [x,z]}

var d: Demo
var a: Dictionary
var g: GeceSavasi
var _t := 0.0
var _firla := false
var _gulle := 0
var _devrildi := false
var _dur := 0.0
var _nefes := 0.0
var _gec := 0.0
var _orta := 0.0
var _siper := 0.0
var _bas_a: Dictionary
var _bas_e: Array
var _kare := {}
var _kacis := 0.0       # tepede boru çalalı geçen süre (sn)
var _dusuyor := false   # yere serilme sürüyor: Boşluk tepeye atlatmaz
var _bitti := false     # koşu bitti: geç kalan yere serilme oyuncuya dokunmaz


func kos(p: Demo, ad: Dictionary) -> void:
	d = p
	a = ad
	g = await GeceSavasi.al(d)
	_oyuncu_kur()      # önce oyuncu: bölük onun önünü açık bırakarak dizilir
	g.dizil()
	if not g.oklar.yakina.is_connected(_ok_yakin):
		g.oklar.yakina.connect(_ok_yakin)
	d.gos.arti = false
	d.gos.hedef(Tanim.s("UI_OBJ20O_RUSH"))
	d.gos.ipucu(Tanim.s("D_KOS_TUS"))
	d.kare_sonra("kosu_siper", 2.4)
	d.gos.perde(0.0, 0.9)
	d.soz.de(a["bas_soz"])      # gece kartında başlayan söz sürüyorsa onun ardından
	var tepe: float = a["tepe_z"]
	while d.oyuncu.yer.z > tepe:
		await d.kare_bekle()
		_t += d.dt
		if not _firla and (_t > float(a["davul"]) - 0.35 or d.oyuncu.yer.z < float(a["bas"][1]) - 4.0):
			_firlat()
		_gez()
		if _gec >= 1.0:
			break
	_bitti = true
	d.gos.ilerleme = -1.0
	d.istek = {}
	d.durum[a.get("kayit", "yol")] = "siper" if _siper > _orta * 0.5 else "orta"
	await _tepe()
	_oyuncu_geri()


func _oyuncu_kur() -> void:
	var o := d.oyuncu
	_bas_a = o.a
	_bas_e = o.engeller
	o.a = _bas_a.duplicate()
	o.a["hiz"] = a["hiz"]
	o.a["kos"] = float(a["hiz"]) * 1.12
	o.a["dolan"] = 0.6
	var s: Array = a["sinir"]
	var t := d.saha.top_yeri
	o.a["sinir"] = [float(s[0]) - t.x, float(s[1]) - t.x, float(s[2]) - t.z, float(s[3]) - t.z]
	var e: Array = g.yol.engeller()
	for q: Array in a["engeller"]:
		e.append([Vector2(q[0], q[1]), Vector2(q[2], q[3]), 0.0])
	for q: Vector3 in g.atesler:      # yanan odunun içinden geçilmez
		e.append([Vector2(q.x, q.y), Vector2.ONE * (q.z - 0.2), 0.0])
	o.engeller = e
	o.salinim = 1.0
	o.fov = float(_bas_a["fov"]) + 2.0
	o.kilit = false
	o.agir = false
	d.el_birak()
	o.el.al("kos")
	var z: Array = a["bas"]
	o.isinla(Vector3(z[0], d.saha.zemin_y(z[0], z[1]), z[1]), Tanim.v3(a["bak"]))
	o.serbest(0.001)


func _oyuncu_geri() -> void:
	d.oyuncu.a = _bas_a
	d.oyuncu.engeller = _bas_e
	d.oyuncu.salinim = 0.0
	d.oyuncu.adim_sesi = "adim"
	d.oyuncu.fov = 0.0
	d.el_birak()
	if g.oklar.yakina.is_connected(_ok_yakin):
		g.oklar.yakina.disconnect(_ok_yakin)


## Davullar girer: herkes siperden fırlar, arkadan alevli oklar kalkar
func _firlat() -> void:
	_firla = true
	d.gos.ipucu("")
	g.hepsi("kos")
	g.bizim_salvo(26, 0.8)
	g.savas(true)
	d.ses.cal("hucum", 1.0)
	d.ses.cal("nara", -3.0)
	d.oyuncu.fov = float(_bas_a["fov"]) + 9.0
	d.efekt.sarsinti(0.35)
	d.kare_sonra("kosu_firla", 0.9)
	d.kare_sonra("kosu_firla2", 2.2)
	var u: Figuran = d.kisiler[g.a["urban"]["ad"]]
	u.oyna("anlat")


## Her karede: nefes, ayak sesi, oyalanana ok, güllelerin sırası, istek
func _gez() -> void:
	var o := d.oyuncu
	var dt := d.dt
	o.adim_sesi = "adim_moloz" if o.yer.z < 26.0 else "adim"
	var ort := g.yol.ortulu(o.yer)
	if _firla:
		if o.yer.z > 50.0:
			if ort:
				_siper += dt
			else:
				_orta += dt
		_nefes -= dt * clampf(o.hiz / 4.0, 0.3, 1.0)
		if _nefes <= 0.0:
			_nefes = 0.62
			d.ses.cal("nefes", -15.0, randf_range(0.92, 1.08))
		_dur = _dur + dt if o.hiz < 1.2 and not ort and not o.kilit else 0.0
		if _dur > 2.6:
			_dur = 0.8
			d.gos.uyari(Tanim.s("D_KOS_DURMA"))
			g.surdan_ok(5, 0.35, 0.5)
		elif _dur <= 0.0:
			d.gos.uyari("")
	var gl: Array = a["gulleler"]
	if _gulle < gl.size() and o.yer.z < float(gl[_gulle][0]):
		var q: Array = gl[_gulle]
		_gulle += 1
		g.yere(Vector3(o.yer.x + float(q[1]), 0, o.yer.z - float(q[2])), 1.0, bool(q[3]))
		d.kare_sonra("kosu_gulle%d" % _gulle, 0.62)
	if not _devrildi and o.yer.z < float(a["devir_z"]) and _gec <= 0.0:
		_devrildi = true
		_devril()
	for z: float in [92.0, 76.0, 44.0, 34.0, 24.0]:
		if o.yer.z < z and not _kare.has(z):
			_kare[z] = true
			d.kare("kosu_z%d" % int(z))
	d.gos.isaret = Tanim.v3(a["tepe"]) + Vector3(0, 1.4, 0) if not o.kilit else Vector3.INF
	d.istek = {} if o.kilit else {"git": _bot_yolu(), "yakin": 0.4, "duz": true}
	if not _firla:
		d.istek = {}
	# Boşluk basılı: tepeye atla
	if d.girdi.basili("gec") and not d.soz.suruyor() and _firla and not _dusuyor and not o.kilit:
		_gec += dt / 0.8
	else:
		_gec = 0.0
	d.gos.ilerleme = _gec if _gec > 0.05 else -1.0


func _bot_yolu() -> Vector3:
	var o := d.oyuncu.yer
	for q: Array in a["bot_yolu"]["siper" if d.kopru.param("yol") == "siper" else "orta"]:
		if o.z > float(q[1]) + 0.6:
			return Vector3(q[0], maxf(o.y, d.saha.zemin_y(q[0], q[1])), q[1])
	return Vector3(0, o.y, float(a["tepe_z"]) - 2.0)


func _ok_yakin(yer: Vector3) -> void:
	if g.yol.ortulu(d.oyuncu.yer):
		d.ses.cal("tahta", -6.0, 1.3, yer)
	d.efekt.sarsinti(0.22)
	d.efekt.toz(yer, 0.6)


# ------------------------------------------------------------------ devrilme
## Yakına düşen gülle yere serer: kulak çınlar, dünya ağırlaşır; bir asker koşup elini uzatır, kaldırır
func _devril() -> void:
	_dusuyor = true
	var o := d.oyuncu
	var yan := 2.7 if o.yer.x < 1.0 else -2.7
	var p := Vector3(o.yer.x + yan, 0, o.yer.z - 2.6)
	d.ses.cal("gulle_gec", 0.0, 1.0, p + Vector3(0, 3, 0))
	await d.bekle(0.45)
	if _bitti:
		return
	p = Vector3(o.yer.x + yan, 0, o.yer.z - 2.4)
	o.kilit = true
	d.istek = {}
	d.el_birak()
	for b: Node3D in g.bolukler:      # koşanlar yerde yatanın çevresinden dolanır
		if "acil" in b:
			b.set("acil", 2.3)
	g.yere(p, 1.35, false, false)      # taş gülle: patlamaz, toprağı havaya kaldırır
	d.ses.cal("patlama", 2.0)
	d.efekt.sarsinti(1.0)
	d.efekt.kenar_vur(Color("ffe2b0"), 0.9, 0.5)
	d.efekt.yavas(0.45, 0.9)
	d.ses.kis(-16.0, 2.6)
	d.ses.cal("cinlama", -4.0)
	d.ses.cal("dusus", -2.0)
	var bas := o._son_durus
	var yer0 := o.yer
	var son := yer0 + Vector3(-yan * 0.40, 0, 1.0)
	son.y = d.saha.zemin_y(son.x, son.z)
	var s := {"t": 0.0}
	var yon := Basis(Vector3.UP, o.bas_yon)
	# yere serilen baş: yana yatık, yerden 35 sm, önünde alev ve koşan ayaklar
	var yerde := Transform3D(yon * Basis.from_euler(Vector3(0.20, signf(yan) * -0.10, signf(yan) * 0.62)), son + Vector3(0, 0.42, 0))
	var kalk := Transform3D(yon, son + Vector3(0, float(o.a["goz"]), 0))
	o.kamera(func(x: float) -> Transform3D:
		s["t"] += x / maxf(Engine.time_scale, 0.05)
		var t: float = s["t"]
		if t < 0.42:
			var u := t / 0.42
			var k := bas.interpolate_with(yerde, u * u)
			k.origin.y += sin(u * PI) * 0.18
			return k
		if t < 1.75:
			var n := t - 0.42
			return yerde.translated(Vector3(0, absf(sin(n * 9.0)) * 0.05 * exp(-n * 4.0) + sin(n * 2.0) * 0.012, 0))
		var v := smoothstep(0.0, 1.0, (t - 1.75) / 0.85)
		var c := yerde.interpolate_with(kalk, v)
		c.basis = c.basis * Basis.from_euler(Vector3(sin(v * PI) * 0.16, 0, 0))
		return c, 0.02)
	d.kare_sonra("kosu_devril", 0.75)
	_kaldiran(son, yon, yan)
	d.kare_sonra("kosu_kaldir", 1.65)
	d.kare_sonra("kosu_kaldir2", 2.1)
	await d.bekle_gercek(2.65)
	_dusuyor = false
	if _bitti:
		return
	o.yer = son
	o.bas_egim = 0.0
	o.kilit = false
	o.serbest(0.2)
	d.ses.cal("nara", -4.0)
	await d.bekle(1.5)
	for b: Node3D in g.bolukler:
		if "acil" in b:
			b.set("acil", 1.0)


## Arkadan koşup gelen asker: önünde durur, eğilip elini uzatır, sonra koşuya döner
func _kaldiran(son: Vector3, yon: Basis, yan: float) -> void:
	var q: Dictionary = a["kaldiran"]
	var tp := Figuran.topluluk(d.saha, q["figur"], "kaldiran", 1)
	var k = tp.ekle(son, 0.0, "kos")
	var on := yon * Vector3(0, 0, -1)
	var ya := yon * Vector3(signf(yan) * -1.0, 0, 0)
	var dur := son + on * float(q.get("uzak", 1.5)) + ya * 0.20
	var bas := son - on * 2.6 + ya * 3.4
	var elim := false
	var s := {"t": 0.0}
	while float(s["t"]) < 4.2:
		await d.kare_bekle()
		s["t"] += d.dt / maxf(Engine.time_scale, 0.05)
		var t: float = s["t"]
		var p: Vector3
		if t < 1.25:
			var u := t / 1.25
			p = bas.lerp(dur + ya * 1.6 * (1.0 - u), u)
			k.oyna("kos", 0.1, 1.0)
			k.yon = atan2(on.x, on.z) if u < 0.8 else rotate_toward(k.yon, atan2(-on.x, -on.z), d.dt * 12.0)
		elif t < 2.55:
			p = dur
			k.yon = rotate_toward(k.yon, atan2(son.x - dur.x, son.z - dur.z), d.dt * 10.0)
			k.oyna(q["klip"] if k.f.klip.has(q["klip"]) else "comel", 0.25, 1.0)
			# uzanan ele tutunur: oyuncunun sağ eli onunkini bulur, ayağa kalkarken bırakır
			var el := d.oyuncu.el
			if t > 1.5 and t < 2.3 and not _bitti:
				if not elim:
					elim = true
					el.al("kos")
				el.ver = k.yer + Tanim.v3(q["el"]).rotated(Vector3.UP, k.yon)
			else:
				el.ver = null
		else:
			var u := t - 2.55
			d.oyuncu.el.ver = null
			p = dur + on * u * 5.0 + ya * u * 0.8
			k.yon = rotate_toward(k.yon, atan2(on.x, on.z), d.dt * 9.0)
			k.oyna("kos", 0.2, 1.4)
		p.y = d.saha.zemin_y(p.x, p.z)
		k.yer = p
	tp.cikar(k)


# ------------------------------------------------------------------ tepe
var _bakis := {}
var _bak_ac := Vector2.ZERO      # tepede farenin çevirdiği pay: seyrederken de çevresine bakabilir

## Tepe: yolu kesen kalkan itilir; boru çalar, bölük döner; Tolga'nın sözü bitince gözcü bağırır, ovada kendi topunun ağzı parlar
func _tepe() -> void:
	var o := d.oyuncu
	o.kilit = true
	d.gos.isaret = Vector3.INF
	d.gos.uyari("")
	d.gos.ipucu("")
	d.gos.hedef("")
	d.soz.sus()
	var t := Tanim.v3(a["tepe"])
	var uzak := o.yer.z - float(a["tepe_z"])
	if uzak > 6.0:      # Boşlukla atlandı: kararıp açılır, bölük de oraya gelir
		await d.gos.perde(1.0, 0.15)
		g.hepsi("yetis", [uzak])
		d.gos.perde(0.0, 0.35)
	o.yer = Vector3(t.x, d.saha.zemin_y(t.x, t.z), t.z)
	var goz := t + Vector3(0, float(o.a["goz"]), 0)
	_bakis = {"yer": Tanim.v3(a["tepe_bak"]), "simdi": o._son_durus.origin - o._son_durus.basis.z * 8.0 if uzak <= 6.0 else Tanim.v3(a["tepe_bak"]), "t": 0.0, "ileri": 0.0, "hamle": 0.0, "donus": 2.6}
	o.kamera(func(x: float) -> Transform3D:
		_bakis["t"] += x
		var y: Vector3 = (_bakis["simdi"] as Vector3).lerp(_bakis["yer"], 1.0 - exp(-float(_bakis["donus"]) * x))
		_bakis["simdi"] = y
		_bakis["hamle"] = lerpf(_bakis["hamle"], _bakis["ileri"], 1.0 - exp(-11.0 * x))
		var f := deg_to_rad(float(o.a["fare"]))
		_bak_ac = (_bak_ac - d.girdi.bakis * f).clamp(Vector2(-0.42, -0.20), Vector2(0.42, 0.20))
		var n := sin(float(_bakis["t"]) * 3.4) * 0.018      # soluk soluğa
		var x2 := Transform3D(Basis.IDENTITY, goz + Vector3(0, n, -float(_bakis["hamle"]))).looking_at(y, Vector3.UP)
		x2.basis = Basis(Vector3.UP, _bak_ac.x) * x2.basis * Basis(Vector3.RIGHT, _bak_ac.y)
		return x2, 0.5 if uzak <= 6.0 else 0.001)
	o.fov = 66.0
	_tepedekiler()
	d.kare_sonra("kosu_tepe", 0.9)
	d.ses.cal("nefes", -10.0)
	if a.has("itis"):
		await _itis(a["itis"])
	g.savas(false)
	d.ses.cal("boru", 3.0)
	d.ses.kis(-9.0, 5.0)
	d.soz.de(a["tepe_soz"])
	await d.bekle(0.5)
	g.hepsi("geri")
	_kacis = 0.001
	await d.bekle(1.0)
	o.el.cek()
	_bakis["ileri"] = 0.0
	_bakis["donus"] = 3.2
	_bakis["yer"] = d.top.agiz().origin + Vector3(0, 1.0, 0)      # arkasına bakar: bölük ovaya iniyor
	d.kare_sonra("kosu_geri", 1.4)
	await _soz_ya_da(2.2)
	o.fov = 44.0      # gözü kendi topuna takılır
	await _soz_ya_da(9.0)
	d.soz.de(a["gozcu_soz"])
	await _kendi_topun(_bakis)


## Tepede yolu kesen kalkan: her basışta omuz vurur, savunucu geriler; sonuncuda dönüp arkadaşlarının yanına kaçar. Basmayan da ağır ağır ilerler
func _itis(q: Dictionary) -> void:
	var tp := Figuran.topluluk(d.saha, q["figur"], "itilen", 1)
	var x: float = q["yer"][0]
	var z: float = q["yer"][1]
	var k = tp.ekle(Vector3(x, d.saha.zemin_y(x, z), z), 0.0, "savun")
	var el := d.oyuncu.el
	var kac: int = q["kac"]
	var n := 0
	var bek := 0.0
	var don := 0.0
	var hedef_z := z
	_bakis["yer"] = Vector3(x, k.yer.y + 1.18, z)
	_bakis["donus"] = 6.0
	d.gos.hedef(Tanim.s("D_IT_HEDEF"))
	d.gos.ipucu(Tanim.s("D_IT_TUS"))
	await d.bekle_gercek(0.45)      # koşarken basılı kalan tuş ilk itişi harcamasın
	el.uzat = 1.0
	d.istek = {"vur": true}
	while n < kac:
		await d.kare_bekle()
		bek += d.dt
		don -= d.dt
		if don <= 0.0 and k.klip == "irkil":
			k.oyna("savun", 0.2)
		z = lerpf(z, hedef_z, 1.0 - exp(-9.0 * d.dt))
		k.yer = Vector3(x, d.saha.zemin_y(x, z), z)
		_bakis["yer"] = Vector3(x, k.yer.y + 1.18, z)
		if d.girdi.yap() and bek > 0.18 or bek > (float(q["kendi_ilk"]) if n == 0 else float(q["kendi"])):
			bek = 0.0
			n += 1
			don = 0.32
			hedef_z -= float(q["geri"])
			_bakis["ileri"] = float(q["geri"]) * n * 0.75
			k.oyna("irkil", 0.06, 1.5, true)
			el.it(Vector3(0, 0.02, -0.26))
			d.efekt.sarsinti(0.42)
			d.efekt.fov(4.0, 0.25)
			var p: Vector3 = k.yer + Vector3(0, 1.1, 0.45)
			d.ses.cal("tahta", 1.0, 0.72, p)
			d.ses.cal("demir", -8.0, 0.9, p)
			d.ses.cal("nefes", -8.0, 0.85)
			d.efekt.kivilcim_sac(p, Vector3(0, 0.4, 0.5), 4, 4.0)
			d.efekt.toz(k.yer + Vector3(0, 0.05, 0.1), 0.7)
			d.kare_sonra("kosu_itis%d" % n, 0.08)
	d.istek = {}
	d.gos.hedef("")
	d.gos.ipucu("")
	el.uzat = 0.0
	d.ses.cal("nara", -5.0)
	_bakis["donus"] = 2.6
	_bakis["yer"] = Tanim.v3(a["tepe_bak"])
	_kacan(tp, k, q["kacar"])


## İtilen savunucu dönüp içerdeki arkadaşlarının yanına koşar, orada yine kalkanının ardına geçer
func _kacan(tp: Node3D, k: Variant, yer: Array) -> void:
	var son := Vector3(yer[0], d.saha.zemin_y(yer[0], yer[1]), yer[1])
	var t := 0.0
	while is_instance_valid(g) and not d.durum.get("don", false) and t < 40.0:
		await d.kare_bekle()
		t += d.dt
		var f: Vector3 = (son - k.yer) * Vector3(1, 0, 1)
		if f.length() > 0.25:
			k.oyna("kos", 0.12, 1.35)
			k.yon = rotate_toward(k.yon, atan2(f.x, f.z), d.dt * 11.0)
			var y: Vector3 = k.yer + Vector3(sin(k.yon), 0, cos(k.yon)) * d.dt * 4.4 * smoothstep(0.0, 0.35, t)
			y.y = d.saha.zemin_y(y.x, y.z)
			k.yer = y
		else:
			k.oyna("savun", 0.25)
			k.yon = rotate_toward(k.yon, 0.0, d.dt * 8.0)
	tp.cikar(k)


## Tepedekiler ("tepedekiler": [[figür, x, z, yön°, klip, kaçar mı]…]): önde kalkan tutan azaplar ve içerde pavezin ardında bekleyen savunucular.
## Boru çalınca azaplar döner, ovaya iner; savunucular yerinde kalır. Kare donmadan önce hepsi kalkar
func _tepedekiler() -> void:
	var l: Array = []
	for q: Array in a.get("tepedekiler", []):
		if not ResourceLoader.exists("res://pismis/kisi/%s.res" % q[0]):
			continue
		var tp := Figuran.topluluk(d.saha, q[0], "tepedeki", 8)
		var k = tp.ekle(Vector3(q[1], d.saha.zemin_y(q[1], q[2]), q[2]), deg_to_rad(q[3]), q[4])
		k.faz = randf()
		l.append([tp, k, bool(q[5]), randf_range(0.0, 0.5)])
	var t := 0.0
	while is_instance_valid(g) and not d.durum.get("don", false) and t < 60.0:
		await d.kare_bekle()
		t += d.dt
		if _kacis <= 0.0:
			continue
		_kacis += d.dt
		for q: Array in l:
			var k = q[1]
			var u := _kacis - float(q[3]) - 0.5
			if not q[2] or u < 0.0:
				continue
			k.oyna("kos", 0.2, 1.15)
			var hd := atan2(-k.yer.x * 0.08, 1.0)
			k.yon = rotate_toward(k.yon, hd, d.dt * 7.0)
			var y: Vector3 = k.yer + Vector3(sin(k.yon), 0, cos(k.yon)) * d.dt * 4.6 * smoothstep(0.0, 0.5, u)
			var o := d.oyuncu._son_durus.origin      # oyuncunun yanından geçer, içinden değil
			if absf(y.z - o.z) < 1.6 and absf(y.x - o.x) < 1.1:
				y.x = o.x + (1.1 if y.x >= o.x else -1.1)
			y.y = d.saha.zemin_y(y.x, y.z)
			k.yer = y
			k.gorunur = y.z < 40.0
	for q: Array in l:
		q[0].cikar(q[1])


func _soz_ya_da(en_cok: float) -> void:
	var t := 0.0
	while d.soz.suruyor() and t < en_cok:
		await d.kare_bekle()
		t += d.dt


## Uzakta namlu parlar; gülle ağır çekimde üstüne gelir
func _kendi_topun(bakis: Dictionary) -> void:
	var ag := d.top.agiz()
	var p0 := ag.origin
	var p1 := Tanim.v3(g.a["savrulma"]["patlama"])
	d.oyuncu.fov = 30.0
	bakis["yer"] = p0
	await d.bekle(0.25)
	d.efekt.uzak_top(p0, -ag.basis.z)
	g.parla(p0 - ag.basis.z * 2.0, 16.0, 26.0, 0.9)
	d.ses.cal("top_uzak", 5.0, 0.8)
	d.ses.cal("gumbur", -2.0, 0.8)
	d.kare_sonra("kosu_namlu", 0.12)
	var gm := d.top.gulle
	gm.visible = true
	gm.top_level = true
	var s := {"u": 0.0}
	Levha.al().ciz["gulle"] = func(l: Levha) -> void:
		var v := (p1 - p0).normalized()
		var on := (d.oyuncu.kam.global_position - gm.global_position).normalized() * 0.7      # hale güllenin önünde: ortası karanlık halka olmasın
		var k := 1.0 - 0.85 * smoothstep(0.10, 0.55, s["u"])      # namlunun alevinden çıkarken kızıl, sonra yalnız taş
		l.ekle(Levha.HALE, gm.global_position + on, 3.4, 3.4, Color(1.0, 0.36, 0.09, 0.0), 0.8 * k)
		l.ekle(Levha.HALE, gm.global_position + on, 1.3, 1.3, Color(1.0, 0.72, 0.36, 0.0), 0.7 * k * k)
		l.ekle(Levha.IZ, gm.global_position, 1.0, 14.0 * smoothstep(0.0, 0.3, s["u"]), Color(1.0, 0.34, 0.07, 0.0), 1.2 * k, 0.0, v)
	d.efekt.yavas(0.5, 2.2)
	d.oyuncu.fov = 34.0
	var iz := 0.0
	while float(s["u"]) < 1.0:
		await d.kare_bekle()
		var gdt := d.dt / maxf(Engine.time_scale, 0.05)
		s["u"] += gdt / (1.15 if float(s["u"]) < 0.80 else 2.2)      # dibine gelince zaman daha da ağırlaşır
		var u: float = s["u"]
		var w := u
		d.oyuncu.fov = lerpf(34.0, 62.0, smoothstep(0.45, 0.95, u))
		var p := p0.lerp(p1, w) + Vector3(0, sin(w * PI) * 4.0, 0)
		gm.global_position = p
		gm.rotate_x(gdt * 5.0)
		bakis["yer"] = p.lerp(p0, 0.25) if u < 0.9 else p
		iz -= gdt
		if iz <= 0.0:
			iz = 0.035
			d.efekt.puf(p, Vector3(0, 0.4, 0), 0.8, 2.6, 1.6, Color(0.9, 0.85, 0.8), 0.5, 0.35 * (1.0 - u))
		NoktaIsik.koy("gulle", p + Vector3(0, 0.6, 0), 9.0, Color(1.0, 0.6, 0.3), 3.0, 0.0, true)
		for e: float in [0.6, 0.84, 0.95]:
			if u > e and not _kare.has("g%d" % int(e * 100.0)):
				_kare["g%d" % int(e * 100.0)] = true
				d.kare("kosu_gulle_gel%d" % int(e * 100.0))
	Levha.al().ciz.erase("gulle")
	NoktaIsik.kaldir("gulle")
	gm.top_level = false
	gm.visible = false
	d.efekt.yavas_bitir()
