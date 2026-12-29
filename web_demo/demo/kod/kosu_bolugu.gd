class_name KosuBolugu
extends Node3D
## KOŞAN BÖLÜK: bir yol boyunca şeritlerinde koşan askerler (hücum, geri çekilme, geri sarma). Kişiler pişmiş figürdür, çizimleri topluluktan.
## Kişi yolun üstünde bir sayıdır (s: metre) ve bir şerittir: aynı şeritteki öndekine sokulmaz, oyuncunun yanından açılarak geçer.
## Tanım: {"ad", "sayi", "figur": {ad: ağırlık}, "yol": [[x, z, yarı en]…] (yarı en yazılmazsa "en"), "en", "serit", "hiz": [az, çok], "ara", "derin",
##         "varinca": [klipler], "seyrek": 1}
##   kur(tanım, saha) · dizil() · kos() · geri() · sin(yer, r) · don(evet) · sar(kat) · gizle() · oyuncu: Callable → Vector3 · ilk()

enum {BEKLE, KOS, SIN, VAR}

const F := preload("res://pismis/figur_oku.gd")


## Bir koşan kişi (sözlük değil sınıf: 38 kişi her karede okunur, tarayıcıda sözlük iki kat pahalıydı)
class Er extends RefCounted:
	var k: F.Kisi
	var s := 0.0        # yolda kaçıncı metrede
	var s0 := 0.0
	var l := 0          # şerit
	var yan := 0.0      # şeridin yeri (-1..1)
	var v := 0.0        # kendi hızı
	var h := 0.0        # o anki hızı
	var hal := 0
	var t := 0.0
	var bek := 0.0
	var fren := 0.0
	var it := 0.0       # yana açılma
	var on := 0.0       # oyuncunun kaç metre önünde durmak istediği
	var kos := "kos"
	var khiz := 1.0     # koşu klibinin kendi hızı
	var bol := 0        # yolun hangi parçasında (aramayı kısaltır)


var saha: Saha
var a: Dictionary
var oyuncu := Callable()
var acil := 1.0                       # oyuncunun çevresinde açılacak boşluk (m); yere düşünce büyür
var esle := Callable()                # → oyuncunun dünya z'si: bölük onun çevresinde kalır
var atesler: Array[Vector3] = []      # (x, z, yarıçap): çevresinden dolanılan yanan odunlar
var _yol: Array[Vector3] = []         # (x, yarı en, z)
var _uz := PackedFloat32Array()       # yolun başından uzaklık
var _yonler := PackedVector2Array()   # her parçanın yönü ve açısı
var _acilar := PackedFloat32Array()
var _k: Array[Er] = []
var _r := RandomNumberGenerator.new()
var _yon := 1.0
var _ters := 1.0                      # yolun sol yanı dünyanın +x'i ise 1, değilse −1
var _dur := true
var _kat := 1.0                       # geri sarmada eksi


const TEN := 0.72                     # iki kişinin gövdesi arasında kalması gereken en az açıklık (m)
var _kume := {}      # figür → Topluluk


func kur(d: Dictionary, s: Saha) -> void:
	saha = s
	a = d
	_r.seed = hash(d.get("ad", "bolük"))
	for p: Array in d["yol"]:
		_yol.append(Vector3(p[0], p[2] if p.size() > 2 else d.get("en", 4.0), p[1]))
	_uz.append(0.0)
	for i in range(1, _yol.size()):
		var y := Vector2(_yol[i].x - _yol[i - 1].x, _yol[i].z - _yol[i - 1].z)
		_uz.append(_uz[i - 1] + y.length())
		_yonler.append(y.normalized())
		_acilar.append(atan2(y.x, y.y))
	var torba: Array = []
	for f: String in d["figur"]:
		if ResourceLoader.exists("res://pismis/kisi/%s.res" % f) and (f not in d.get("alevli", []) or _ucu_var(f)):      # "alevli": elinde meşale taşıyanlar; ucu bilinmeyene alev konamaz, o zaman gelmez
			for i in int(d["figur"][f]):
				torba.append(f)
	var n: int = d["sayi"]
	var serit: int = d.get("serit", 5)
	var son: Array = []
	son.resize(serit)
	son.fill(0.0)
	for i in n:
		var f: String = torba[(i * 7 + 3) % torba.size()]
		var tp := _toplu(f, n)
		tp.seyrek = int(d.get("seyrek", 1))
		tp.menzil = d.get("menzil", [5.5, 20.0, 60.0])      # gece ve koşarken: ince ağ yalnız burnunun dibinde
		tp.golge_menzil = float(d.get("golge", 11.0))
		var l := i % serit
		var s0: float = float(d.get("derin", 14.0)) - float(son[l]) - _r.randf_range(0.0, 0.7)
		son[l] += float(d.get("ara", 1.6)) + _r.randf_range(0.2, 1.5)
		var k = tp.ekle(Vector3.ZERO, PI, "dur")
		k.boy = _r.randf_range(0.955, 1.045)
		k.renk = Color.WHITE * _r.randf_range(0.80, 1.05)
		k.faz = _r.randf()
		k.gorunur = false
		var q := Er.new()
		q.k = k
		q.s = s0
		q.s0 = s0
		q.l = l
		q.yan = (l + 0.5) / serit * 2.0 - 1.0 + _r.randf_range(-0.10, 0.10)
		q.v = _r.randf_range(d["hiz"][0], d["hiz"][1])
		q.on = lerpf(float(d.get("onde", [-3.0, 19.0])[1]), float(d.get("onde", [-3.0, 19.0])[0]), (i / serit + _r.randf()) / ceilf(n / float(serit)))
		q.kos = "hucum" if _r.randf() < 0.45 and k.f.klip.has("hucum") else "kos"
		q.khiz = maxf(0.5, k.klip_hizi("kos"))
		_k.append(q)
	_nokta(_uz[-1] * 0.5, 1.0)
	var sx := _n_yer.x
	_nokta(_uz[-1] * 0.5, -1.0)
	_ters = -signf(sx - _n_yer.x)
	set_process(false)


static func _ucu_var(f: String) -> bool:
	var g = Figuran.F.al("res://pismis/kisi/%s.res" % f)
	return "uc" in g and not g.uc.is_empty()


## Bölüğün figürleri kendi kümesinde durur, Figuran'ın listesine girmez: oradakilerin içinden geçilmez (Figuran.it oyuncuyu dışarı iter),
## dar dolguda duran bölük yolu tıkardı. Burada tersi olur: kişi oyuncunun önünden çekilir ("acil")
func _toplu(f: String, n: int) -> Node3D:
	if not _kume.has(f):
		_kume[f] = Figuran.F.Topluluk.new(Figuran.F.al("res://pismis/kisi/%s.res" % f), n)
		_kume[f].name = "Topluluk_%s_%s" % [f, a.get("ad", "bolük")]
		saha.add_child(_kume[f])
	return _kume[f]


var _n_yer := Vector3.ZERO      # _nokta'nın sonucu: yer, yolun yönü (açı), yarı en
var _n_aci := 0.0
var _n_en := 0.0


## Yolun s. metresi, yan payıyla; sonuç _n_* alanlarında (her çağrıda dizi kurulmasın)
func _nokta(s: float, yan: float, q: Er = null) -> void:
	var son := _uz.size() - 2
	var i := q.bol if q != null else 0
	while i < son and s > _uz[i + 1]:
		i += 1
	while i > 0 and s <= _uz[i]:
		i -= 1
	if q != null:
		q.bol = i
	var u := (s - _uz[i]) / maxf(0.01, _uz[i + 1] - _uz[i])
	var a0 := _yol[i]
	var a1 := _yol[i + 1]
	var y: Vector2 = _yonler[i]
	var px := a0.x + (a1.x - a0.x) * u
	var pz := a0.z + (a1.z - a0.z) * u
	_n_en = maxf(a0.y + (a1.y - a0.y) * u, 0.4) if u >= 0.0 else a0.y
	_n_yer = Vector3(px - y.y * yan * _n_en, 0, pz + y.x * yan * _n_en)
	_n_aci = _acilar[i]


func dizil() -> void:
	visible = true
	set_process(true)
	_dur = true
	_yon = 1.0
	_kat = 1.0
	for q: Er in _k:
		q.s = q.s0
		q.hal = BEKLE
		q.h = 0.0
		q.k.gorunur = true
		q.it = 0.0
		var cm: bool = _r.randf() < float(a.get("comelen", 0.7)) and q.k.f.klip.has("comel")
		q.k.oyna("comel" if cm else "dur", 0.0)
		q.k.faz = _r.randf_range(0.22, 0.5) if cm else _r.randf()      # çömelen, çömeldiği yerde bekler
		q.k.hiz = 0.0 if cm else 1.0
		_koy(q, 0.0)
		if oyuncu.is_valid():      # oyuncunun önü açık: sağına soluna dizilirler
			var y: Vector3 = q.k.yer - oyuncu.call()
			if absf(y.x) < 2.0 and y.z > -9.0 and y.z < 1.4:
				_nokta(q.s, 0.0, q)
				q.it = signf(y.x + 0.01) * (2.1 - absf(y.x)) / maxf(0.5, _n_en)
				_koy(q, 0.0)


func kos() -> void:
	_dur = false
	_yon = 1.0
	for q: Er in _k:
		q.hal = KOS
		q.bek = clampf((float(a.get("derin", 14.0)) - q.s) * 0.05, 0.0, 0.9) + _r.randf_range(0.0, 0.25)


## Boru çalınca: herkes döner, geldiği yoldan koşar
func geri(kat := 1.1) -> void:
	_yon = -1.0
	for q: Er in _k:
		q.hal = KOS
		q.bek = _r.randf_range(0.0, 0.7)
		q.v = q.v * kat


## Oyuncu ileri atladı (Boşluk): bölük de o kadar ilerler, yolun sonunda birikir
func yetis(m: float) -> void:
	for q: Er in _k:
		q.s = minf(q.s + m, _uz[-1] - float(q.l) * 0.35 - _r.randf_range(0.0, 9.0))
		q.bek = 0.0
		_koy(q, 0.0)


## Yakına bir şey düştü: çömelir, sonra yine koşar
func sin(yer: Vector3, r: float) -> void:
	var o: Vector3 = oyuncu.call() if acil > 1.5 and oyuncu.is_valid() else Vector3.INF
	for q: Er in _k:
		var u: float = q.k.yer.distance_to(yer)
		if o != Vector3.INF and q.k.yer.distance_squared_to(o) < 12.0:      # yerde yatanın başında durulmaz: koşup açılır
			continue
		if u < r and q.hal in [KOS, VAR]:
			q.hal = SIN
			q.t = _r.randf_range(0.7, 1.5) * (1.0 - 0.4 * u / r)
			q.k.oyna("irkil" if u > r * 0.55 and q.k.f.klip.has("irkil") else "comel", 0.12, 1.3)


func don(evet: bool) -> void:
	set_process(not evet)
	for q: Er in _k:
		q.k.hiz = 0.0 if evet else 1.0


## Geri sarma: herkes koştuğu yolu ters koşar (kat: hız çarpanı)
func sar(kat := 2.0) -> void:
	don(false)
	_kat = -kat
	for q: Er in _k:
		q.bek = 0.0


func gizle() -> void:
	visible = false
	set_process(false)
	for q: Er in _k:
		q.k.gorunur = false


## En öndekinin yoldaki payı 0..1
func ilk() -> float:
	var m := 0.0
	for q: Er in _k:
		m = maxf(m, q.s)
	return clampf(m / _uz[-1], 0.0, 1.0)


func say() -> int:
	return _k.size()


func _koy(q: Er, dt: float) -> void:
	_nokta(q.s, clampf(q.yan - q.it * _ters, -1.25, 1.25), q)
	var p := _n_yer
	p.y = saha.zemin_y(p.x, p.z)
	var k := q.k
	var yon := _n_aci if _yon > 0.0 else _n_aci + PI
	k.yer = p
	k.yon = rotate_toward(k.yon, yon, dt * 7.0) if dt > 0.0 else yon


## Oyuncunun yakınında iki kişi iç içe girerse arkadaki yavaşlar, ikisi yana açılır (uzakta belli olmaz, orada bakılmaz)
func _ayir(o: Vector3, dt: float) -> void:
	var l: Array[Er] = []
	for q: Er in _k:
		if q.k.gorunur and absf(q.k.yer.z - o.z) < 9.0:
			l.append(q)
	for i in l.size():
		var a1 := l[i]
		var p := a1.k.yer
		for j in i:
			var a2 := l[j]
			var x := p.x - a2.k.yer.x
			if absf(x) > TEN or absf(p.z - a2.k.yer.z) > TEN * 1.3:
				continue
			(a1 if a1.s < a2.s else a2).fren = 0.25
			var pay := dt * 0.9 * (1.0 if x >= 0.0 else -1.0)
			if a1.hal == KOS:      # duran kişi yerinden kaymaz
				a1.it = clampf(a1.it + pay, -1.6, 1.6)
			if a2.hal == KOS:
				a2.it = clampf(a2.it - pay, -1.6, 1.6)


func _process(dt: float) -> void:
	var o: Vector3 = oyuncu.call() if oyuncu.is_valid() else Vector3.INF
	if o != Vector3.INF and _kat > 0.0:
		_ayir(o, dt)
	var ez: float = esle.call() if esle.is_valid() else NAN
	var on := PackedFloat32Array()      # her şeritte öndekinin yeri
	on.resize(int(a.get("serit", 5)))
	on.fill(INF)
	for q: Er in _k:      # aynı şeritte sıra: kurulurken önden arkaya eklendiler
		var k := q.k
		if q.bek > 0.0:
			q.bek -= dt
			_koy(q, dt)
			on[q.l] = q.s
			continue
		var ky := k.yer
		var f: float = 0.0 if is_nan(ez) else ez - ky.z      # + : kişi oyuncunun önünde (sur −z'de)
		match q.hal:
			SIN:
				q.t -= dt
				if q.t <= 0.0:
					if _yon > 0.0 and _kat > 0.0 and f > q.on + 6.0:      # oyuncu siperde kaldı: çömelip onu bekler
						q.t = _r.randf_range(0.2, 0.6)
					else:
						q.hal = KOS
						q.h = 0.0
			KOS:
				var v: float = q.v
				if not is_nan(ez) and _yon > 0.0:      # oyuncunun çevresinde kal: önde giden yavaşlar, geride kalan açılır
					if _kat > 0.0 and f > q.on + 11.0:
						q.hal = SIN
						q.t = _r.randf_range(0.6, 1.4)
						k.oyna("comel", 0.25)
						on[q.l] = q.s
						_koy(q, dt)
						continue
					v *= clampf(1.05 - (f - q.on) * 0.05, 0.70, 1.5)      # herkesin oyuncuya göre kendi yeri var ("on"): önü hep kalabalık
				var yk := (saha.zemin_y(ky.x, ky.z - 0.8 * _yon) - ky.y) / 0.8
				v *= clampf(1.0 - maxf(yk, 0.0) * 0.75, 0.42, 1.0)
				if _yon > 0.0 and _kat > 0.0:
					v = minf(v, maxf(0.0, (on[q.l] - q.s - 1.1) * 3.0))
					if q.fren > 0.0:
						q.fren -= dt
						v *= 0.45
				q.h = move_toward(q.h, v, dt * 9.0)
				q.s += q.h * dt * _yon * _kat
				if o != Vector3.INF:      # oyuncunun üstünden geçmesin: yana açılır
					var y := ky - o
					if absf(y.z) < 1.4 + acil and absf(y.x) < acil:
						_nokta(q.s, 0.0, q)
						q.it = clampf(q.it + (1.0 if y.x >= 0.0 else -1.0) * dt * (1.6 * acil if acil < 1.5 else 5.5 / maxf(1.0, _n_en)), -1.4, 1.4)
					else:
						q.it = move_toward(q.it, 0.0, dt * 0.25)
				for at: Vector3 in atesler:      # yanan odunun içinden değil, yanından
					var uz := ky.z - at.y
					var yx := ky.x - at.x
					if absf(uz) < 3.4 and absf(yx) < at.z + 0.35:
						q.it = clampf(q.it + (1.0 if yx >= 0.0 else -1.0) * dt * 1.5, -1.6, 1.6)
				if q.h > 0.6 or _kat < 0.0:
					k.oyna(q.kos, 0.18, 1.0)
					k.hiz = maxf(0.4, q.h / q.khiz) * signf(_kat)
				else:
					k.oyna("dur", 0.25)
				if _yon > 0.0 and q.s >= _uz[-1] - float(q.l) * 0.35 and _kat > 0.0:
					q.hal = VAR
					var l: Array = a.get("varinca", ["savun", "hucum", "comel"])
					k.oyna(l[_r.randi() % l.size()], 0.25)
				elif _yon < 0.0 and q.s < -8.0:
					q.hal = BEKLE
					k.gorunur = false
		on[q.l] = q.s
		_koy(q, dt)


## Meşale taşıyanların elindeki meşalenin ucu (dünya); figür pişerken ucu kaydedildiyse (figur_oku Kisi.uc)
func mesaleler() -> Array[Vector3]:
	var o: Array[Vector3] = []
	for q: Er in _k:
		var k = q.k
		if k.gorunur and k.has_method("uc") and not k.f.uc.is_empty():
			o.append(k.uc())
	return o
