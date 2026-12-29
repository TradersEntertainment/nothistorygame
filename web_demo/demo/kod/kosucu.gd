class_name Kosucu
extends Node3D
## KOŞUCULAR: bir bölük asker bir yol boyunca koşar (hücum), sinip kalkar, boruyla geri döner, donar, yolu geri sarar. Her biri kendi hızında,
## kendi şeridinde, kendi evresinde koşar; birbirinin ve oyuncunun üstüne çıkmaz. Aynı figürün hepsi basamak başına tek çizimdir.
## Tanımda (üst düzey "kosucular") bir satır:
##   {"ad": "kosucu", "sayi": 36, "kok": "dunya", "figur": {"azap": 5, "yeniceri": 4, …}   (dosyası olmayan figür atlanır),
##    "yol": [[x, z], …]   (ilk nokta en öndekinin başladığı yer), "en": 4.2 (şeridin yarı eni), "hiz": [3.7, 4.9], "ara": 1.15 (iki kişi arası en az),
##    "derin": 26 (bölüğün boyu, m), "varinca": ["hucum", …] (yolun sonunda yapılanlar)}
##   var ks := Kosucu.new(); add_child(ks); ks.kur(satir, d.saha)      görünmez ve durur başlar
##   ks.dizil() · ks.kos() · ks.geri(1.15) · ks.sin(yer, yaricap) · ks.don(true) · ks.sar(sn) · ks.gizle() · ks.ilk() · ks.mesaleler()
##   ks.oyuncu = func() -> Vector3: …      bölük oyuncunun çevresinde kalır (çok öndeki yavaşlar, geride kalan hızlanır), içinden geçmez

const KLASOR := "res://pismis/kisi/%s.res"
const IZ_ARA := 0.1      # geri sarma kaydı (sn)
const IZ_SN := 12.0

signal vardi
signal sarildi

enum { DUR, DIZ, KOS, VARDI, GERI }

var oyuncu := Callable()
var esle := Callable()      # oyuncunun yol payı (0..1); boşsa "oyuncu"dan bulunur
var saha: Saha
var _d := {}
var _yol := PackedVector3Array()
var _boy := PackedFloat32Array()      # yolun birikmiş boyu
var _l: Array = []
var _hal := DUR
var _don := false
var _geri := 1.0
var _bildi := false
var _iz: Array = []
var _iz_t := 0.0
var _sar := -1.0
var _sar_sn := 1.0
var _kare := 0
var _r := RandomNumberGenerator.new()


func kur(d: Dictionary, s: Saha) -> void:
	_d = d
	saha = s
	name = str(d.get("ad", "kosucu"))
	_r.seed = int(d.get("tohum", 5))
	var kok := saha.top_yeri if d.get("kok", "dunya") == "top" else Vector3.ZERO
	var u := 0.0
	for q: Array in d["yol"]:
		var p := Vector3(kok.x + q[0], 0, kok.z + q[1])
		if not _yol.is_empty():
			u += p.distance_to(_yol[-1])
		_yol.append(p)
		_boy.append(u)
	# Figürler paylarına göre; aynı figür yan yana gelmesin diye en az kullanılan önce
	var pay := {}
	for f: String in d["figur"]:
		if ResourceLoader.exists(KLASOR % f):
			pay[f] = float(d["figur"][f])
	var say := {}
	var sira: Array = []
	for i in int(d["sayi"]):
		var en := ""
		for f: String in pay:
			if en == "" or (say.get(f, 0) + 0.5) / pay[f] < (say.get(en, 0) + 0.5) / pay[en]:
				en = f
		say[en] = say.get(en, 0) + 1
		sira.append(en)
	var h: Array = d.get("hiz", [3.7, 4.9])
	var genis := float(d.get("en", 4.0))
	var derin := float(d.get("derin", 24.0))
	var n := sira.size()
	var sutun := maxi(3, int(ceil(sqrt(n * genis * 2.0 / derin))))
	for i in n:
		var g = Figuran.topluluk(saha, sira[i], "kosucu_" + name, say[sira[i]] + 1)
		var k = g.ekle(Vector3(0, -50, 0), 0.0, "dur")
		k.gorunur = false
		k.boy = _r.randf_range(0.95, 1.05)
		k.renk = Color.WHITE * _r.randf_range(0.86, 1.06)
		var sat := i / sutun
		var su := (i % sutun + 0.5) / sutun * 2.0 - 1.0 + (0.5 / sutun if sat % 2 else -0.5 / sutun)
		_l.append({"k": k, "f": sira[i], "x0": clampf(su * genis + _r.randf_range(-0.35, 0.35), -genis, genis), "x": 0.0, "s0": -sat * derin / maxf(1.0, ceil(n / float(sutun))) - _r.randf_range(0.0, 1.0),
			"s": 0.0, "hiz": _r.randf_range(h[0], h[1]), "sar": _r.randf_range(0.0, TAU), "sin": 0.0, "it": 0.0, "en": 99.0, "bek": 0.0, "y": 0.0, "var": false, "son": 0.0, "kl": ""})
	# Yolun sonunda sıra sıra dururlar: öndeki sıra uçta, arkadakiler arkada (yığılmaz)
	for i in n:
		_l[i]["son"] = _boy[-1] - (i / sutun) * float(d.get("ara", 1.15)) * 1.25 - _r.randf_range(0.0, 0.4)
	set_process(false)


func dizil() -> void:
	_hal = DIZ
	_bildi = false
	_iz.clear()
	set_process(true)
	for q: Dictionary in _l:
		q["s"] = q["s0"]
		q["x"] = q["x0"]
		q["sin"] = 0.0
		q["var"] = false
		var k = q["k"]
		k.gorunur = true
		k.hiz = 1.0
		k.oyna(_klip(k, ["siper", "comel", "dur"]) if _r.randf() < 0.45 else ["dur", "dur2"][_r.randi() % 2], 0.0)
		k.faz = _r.randf()
		q["kl"] = ""
		_koy(q, 0.0, true)


func kos() -> void:
	if _hal != DIZ:
		dizil()
	_hal = KOS
	for q: Dictionary in _l:
		q["bek"] = clampf(-q["s0"] * 0.03, 0.0, 0.9) + _r.randf_range(0.0, 0.35)


func geri(h := 1.15) -> void:
	_geri = h
	_hal = GERI
	for q: Dictionary in _l:
		q["bek"] = _r.randf_range(0.05, 0.9)
		q["var"] = false


## Yakına düşen gülle ya da ok: yakındakiler çömelir, biraz uzaktakiler sendeler; kimse ölmez, kalkıp sürdürür
func sin(yer: Vector3, yaricap := 6.0) -> void:
	if _hal == DUR:
		return
	for q: Dictionary in _l:
		var u: float = Vector2(q["k"].yer.x - yer.x, q["k"].yer.z - yer.z).length()
		if u < yaricap and q["sin"] <= 0.0:
			var yakin := u < yaricap * 0.55
			q["sin"] = _r.randf_range(1.0, 1.7) if yakin else 0.55
			q["k"].oyna(_klip(q["k"], ["sin", "comel", "irkil"]) if yakin else "irkil", 0.1, 1.25, true)
			q["kl"] = ""


func don(x: bool) -> void:
	_don = x
	for q: Dictionary in _l:
		q["k"].hiz = 0.0 if x else 1.0
		q["kl"] = ""


## Son saniyelerin yolunu geri oynatır (sn sürede)
func sar(sn := 3.0) -> void:
	_sar_sn = maxf(sn, 0.2)
	_sar = 0.0
	_don = false


func gizle() -> void:
	_hal = DUR
	_sar = -1.0
	set_process(false)
	for q: Dictionary in _l:
		q["k"].gorunur = false


func ilk() -> float:
	var s := 0.0
	for q: Dictionary in _l:
		s = maxf(s, q["s"])
	return clampf(s / _boy[-1], 0.0, 1.0)


## Meşale taşıyanların elindeki meşalenin ucu (dünya): alevi ve ışığı sahne koyar
func mesaleler() -> Array[Vector3]:
	var o: Array[Vector3] = []
	for q: Dictionary in _l:
		if not q["k"].f.uc.is_empty() and q["k"].gorunur:
			o.append(q["k"].uc())
	return o


# ------------------------------------------------------------------ iç
static func _klip(k, adlar: Array) -> String:
	for a: String in adlar:
		if k.f.klip.has(a):
			return a
	return "dur"


func _nokta(s: float) -> Array:
	s = maxf(s, -60.0)
	var i := 0
	while i < _yol.size() - 2 and s > _boy[i + 1]:
		i += 1
	var y := (_yol[i + 1] - _yol[i]).normalized()
	return [_yol[i] + y * (s - _boy[i]), y]


## Bir noktanın yol üstündeki yeri (m)
func _izdusum(p: Vector3) -> float:
	var en := INF
	var o := 0.0
	for i in _yol.size() - 1:
		var y := _yol[i + 1] - _yol[i]
		var b := y.length()
		var t := clampf((p - _yol[i]).dot(y / b), -40.0 if i == 0 else 0.0, b)
		var u := Vector2(p.x, p.z).distance_to(Vector2(_yol[i].x, _yol[i].z) + Vector2(y.x, y.z) / b * t)
		if u < en:
			en = u
			o = _boy[i] + t
	return o


func _koy(q: Dictionary, dt: float, hemen := false) -> void:
	var n := _nokta(q["s"])
	var yan := Vector3(-n[1].z, 0, n[1].x)
	var p: Vector3 = n[0] + yan * (float(q["x"]) + cos(float(q["s"]) * 0.35 + float(q["sar"])) * 0.22)
	var y := saha.zemin_y(p.x, p.z)
	q["y"] = y if hemen else lerpf(q["y"], y, 1.0 - exp(-11.0 * dt))      # moloz basamağında zıplamaz
	p.y = q["y"]
	var k = q["k"]
	k.yer = p
	var ist := atan2(n[1].x, n[1].z) + (PI if _hal == GERI else 0.0)
	k.yon = ist if hemen else rotate_toward(k.yon, ist, dt * 7.0)


func _process(dt: float) -> void:
	if _sar >= 0.0:
		_geri_sar(dt)
		return
	if _don or dt <= 0.0:
		return
	var o := Vector3.INF
	var os := NAN
	if oyuncu.is_valid():
		o = oyuncu.call()
		os = _izdusum(o)
	if esle.is_valid():
		os = float(esle.call()) * _boy[-1]
	_kare = (_kare + 1) % 3
	var varan := 0
	var ara := float(_d.get("ara", 1.15))
	for i in _l.size():
		var q: Dictionary = _l[i]
		var k = q["k"]
		if _hal == DIZ:
			continue
		if q["bek"] > 0.0:
			q["bek"] -= dt
			continue
		if q["sin"] > 0.0:
			q["sin"] -= dt
			continue
		if q["var"]:
			varan += 1
			q["son_t"] = float(q.get("son_t", 0.0)) - dt
			if q["son_t"] <= 0.0:      # uçta: silahını kaldırır, siner, savunur
				var v: Array = _d.get("varinca", ["savun", "comel"])
				k.oyna(_klip(k, [v[_r.randi() % v.size()], "savun", "dur"]), 0.25, _r.randf_range(0.9, 1.1), true)
				q["son_t"] = _r.randf_range(1.4, 3.4)
			continue
		var ger := _hal == GERI
		var h: float = q["hiz"] * (_geri if ger else 1.0)
		if not is_nan(os) and not ger:
			var f: float = q["s"] - os
			h *= 0.8 if f > 14.0 else 1.35 if f < -10.0 else lerpf(1.12, 0.92, clampf((f + 10.0) / 24.0, 0.0, 1.0))
		# Önündeki çok yakınsa yavaşlar, yana açılır (her karede üçte biri bakar: tarayıcıda işlemci payı)
		if i % 3 == _kare:
			q["it"] = 0.0
			q["en"] = 99.0
		for j in (_l.size() if i % 3 == _kare else 0):
			if j == i:
				continue
			var e: Dictionary = _l[j]
			var ds: float = (e["s"] - q["s"]) * (-1.0 if ger else 1.0)
			var dx: float = q["x"] - e["x"]
			if ds > -0.3 and ds < ara * 1.5 and absf(dx) < ara * 0.75:
				q["it"] += (signf(dx) if absf(dx) > 0.01 else (1.0 if i % 2 else -1.0)) * (1.0 - absf(dx) / ara)
				if ds > 0.2 and ds < ara:
					q["en"] = minf(q["en"], (0.0 if e["var"] else float(e["hiz"])) * clampf(ds / ara, 0.35, 1.0) + 0.4)
		var it: float = q["it"]
		h = minf(h, q["en"])
		if o.is_finite():
			var fark: Vector3 = k.yer - o
			fark.y = 0.0
			if fark.length() < 1.5:
				var n := _nokta(q["s"])
				it += 2.6 * signf(fark.dot(Vector3(-n[1].z, 0, n[1].x)) + 0.001)
		var genis := float(_d.get("en", 4.0)) + 0.8
		q["x"] = clampf(q["x"] + clampf(it, -2.0, 2.0) * 1.3 * dt + (q["x0"] - q["x"]) * 0.25 * dt, -genis, genis)
		q["s"] += h * dt * (-1.0 if ger else 1.0)
		if not ger and q["s"] >= q["son"]:
			q["s"] = q["son"]
			q["var"] = true
			q["son_t"] = 0.0
		var kl := "hucum" if k.f.klip.has("hucum") and not ger and i % 3 != 0 else "kos"
		if q["kl"] != kl:
			q["kl"] = kl
			k.oyna(kl, 0.25)
			k.faz = _r.randf()      # herkes ayrı evrede
		k.hiz = clampf(h / maxf(0.5, k.klip_hizi(kl)), 0.6, 1.9)      # ayak kaymasın
		_koy(q, dt)
	for i in _l.size():      # oyuncunun içinden kimse geçmez
		if o.is_finite():
			var k = _l[i]["k"]
			var f := Vector2(k.yer.x - o.x, k.yer.z - o.z)
			if f.length() < 0.7 and f.length() > 0.001:
				f = f.normalized() * 0.7
				k.yer.x = o.x + f.x
				k.yer.z = o.z + f.y
	if _hal == KOS and not _bildi and varan * 2 >= _l.size():
		_bildi = true
		vardi.emit()
	_iz_t += dt
	if _iz_t >= IZ_ARA:
		_iz_t = 0.0
		var e: Array = []
		for q: Dictionary in _l:
			e.append([q["k"].yer, q["k"].yon, q["k"].klip, q["k"].faz, q["s"], q["x"]])
		_iz.append(e)
		if _iz.size() > int(IZ_SN / IZ_ARA):
			_iz.pop_front()


func _geri_sar(dt: float) -> void:
	_sar += dt / _sar_sn
	if _iz.is_empty() or _sar >= 1.0:
		_sar = -1.0
		if not _iz.is_empty():
			for i in _l.size():
				_l[i]["s"] = _iz[0][i][4]
				_l[i]["x"] = _iz[0][i][5]
				_l[i]["var"] = false
				_l[i]["kl"] = ""
				_l[i]["k"].hiz = 1.0
		_iz.clear()
		sarildi.emit()
		return
	var x := (1.0 - _sar) * (_iz.size() - 1)
	var a: Array = _iz[int(x)]
	var b: Array = _iz[mini(int(x) + 1, _iz.size() - 1)]
	var w := x - int(x)
	for i in _l.size():
		var k = _l[i]["k"]
		k.yer = a[i][0].lerp(b[i][0], w)
		k.yon = lerp_angle(a[i][1], b[i][1], w)
		if k.klip != a[i][2]:
			k.oyna(a[i][2], 0.0)
		k.hiz = 0.0
		var f: float = b[i][3] - a[i][3]
		k.faz = fposmod(a[i][3] + (f if f >= -0.3 else f + 1.0) * w, 1.0) if a[i][2] == b[i][2] else a[i][3]
		_l[i]["y"] = k.yer.y
