extends RefCounted
## YOL AĞI (açık dünya yapı taşı; saf mantık, hiçbir oyun sınıfına bağlı değil: boş projede de çalışır).
## Düğümler dünya (x, z) metresi: eski dünyada World1453, yenide IstGeo koordinatı. Veriyi yol_kaynak.gd verir.
## ARAYÜZ:
##   kur(veri) · taraf_ayarla("osmanli"|"bizans"|"fetih"|"hepsi") · kapi_ayarla(ad, acik) · alan_kapat(ad, Rect2) / alan_ac(ad)
##   yol_bul(a, b, kip) → {tam, nokta: PackedVector2Array, tur: PackedByteArray (parça türü), boy, sure, kapali: "" | kapı adı}
##     kip: "yaya" | "at" | "kayik" (kayıkla başlar, kıyıda iner) | "yaya_kayik" (iskelede kayıkçı var)
##   kopya() → aynı ağ, kendi kapı ve alan kararlarıyla (tarif kendi kopyasında arar) · ayarla(taraf, kapilar, alanlar): hepsi birden
##   en_yakin(p, kip) → {kenar, nokta, uzak} · donemecler(nokta) → [{i, p, s, aci (+ sağ, derece), cikis}] · yer(ad) → Vector2 | null
## Sınama: tests/_cevre/acik_yol_agi.tscn ve D:/oyun_gecici/mini_yol.

const MESE := 0
const YOL := 1
const SOKAK := 2
const PATIKA := 3
const ORDUGAH := 4
const KAPI := 5
const KOPRU := 6
const ISKELE := 7
const SU := 8
const KIZAK := 9
const BASAMAK := 10
const TUR_SAYI := 11
const DOGRUDAN := 11        # yolda ağın dışında kalan ilk ve son parça

## m/sn (0: bu kiple geçilmez). Yaya: yürüme 3,2 ile koşu 5,2 arasında; at basamaktan ve iskeleden geçmez.
const HIZ := {
	"yaya": [4.4, 4.4, 4.2, 3.9, 4.0, 3.6, 4.0, 3.4, 0.0, 4.0, 3.0],
	"at": [6.0, 6.0, 4.6, 5.6, 4.6, 3.2, 3.4, 0.0, 0.0, 5.6, 0.0],
	"kayik": [4.4, 4.4, 4.2, 3.9, 4.0, 3.6, 4.0, 3.4, 5.0, 4.0, 3.0],
	"yaya_kayik": [4.4, 4.4, 4.2, 3.9, 4.0, 3.6, 4.0, 3.4, 5.0, 4.0, 3.0],
}
const HIZ_EN := {"yaya": 4.4, "at": 6.0, "kayik": 5.0, "yaya_kayik": 5.0}
## İskelede inip binme (sn); yaya_kayik ayrıca kayıkçıyı bekler
const ISKELE_BEKLE := {"yaya": 0.0, "at": 0.0, "kayik": 4.0, "yaya_kayik": 14.0}
const ARAZI := 0.62          # ağın dışında yürüyüş: hızın bu kadarı

## Kapı sınıfı kime açık (1453 kuşatması): kara kapıları kapalı ve örülü; Haliç ve Marmara kapılarını savunanlar kullanır;
## Galata tarafsız; "karsi": Osmanlı'nın elindeki kıyılar; zinciri kimse geçemez. "fetih": 29 Mayıs'tan sonra hepsi açık.
const TARAF := {
	"osmanli": {"siper": true, "karsi": true, "galata": true, "kopru": true},
	"bizans": {"halic": true, "marmara": true, "galata": true},
	"fetih": {"kara": true, "halic": true, "marmara": true, "galata": true, "karsi": true, "siper": true, "zincir": true, "kopru": true},
	"hepsi": {"kara": true, "halic": true, "marmara": true, "galata": true, "karsi": true, "siper": true, "zincir": true, "kopru": true},
}

const HUCRE := 40.0
const BAGLA_EN := 420.0      # ağa bağlanmak için en çok bu uzaklık

var dunya := ""              # "eski" | "v2"
var imza := ""
var taraf := "hepsi"
var p := PackedVector2Array()
var ea := PackedInt32Array()
var eb := PackedInt32Array()
var et := PackedByteArray()
var en := PackedFloat32Array()        # yolun eni (m)
var el := PackedFloat32Array()        # boy (m)
var ek := PackedInt32Array()          # kapı sırası (−1 yok)
var kapilar: Array = []               # [{ad, sinif, p: Vector2, yok: bool (dünyada kurulu değil), acik: bool}]
var yerler := {}                      # ad → Vector2 (iskeleler, kapıların dışı, otağ kapısı …)
var engel := PackedVector2Array()     # sur, kıyı, siper çizgileri: a, b çiftleri (kapı ağızları açık)

var meydan := {}                       # ordugâh meydanının dolu yerleri {x0, z0, n, dolu (1 m)}: ağa çıkan düz parça tezgâhı dolanır
var _my_yol: AStarGrid2D
var _my_kilit := Mutex.new()           # arama iş parçacığında da koşar

var _bas := PackedInt32Array()        # düğüm → komşu dizisinin başı
var _kom := PackedInt32Array()
var _kke := PackedInt32Array()
var _hk := {}                         # hücre → kenarlar
var _he := {}                         # hücre → engel sıraları
var _yasak := {}                      # kenar → kaç kapalı alan
var _alan := {}                       # ad → kenarlar
var _kapi_ozel := {}                  # ad → bool (bölümün elle verdiği)


# ---------------------------------------------------------------- kurulum

## veri: {p, e (çiftler), tur, en, kapi, kapilar, engel, yer, dunya, imza}
func kur(veri: Dictionary) -> void:
	p = veri["p"]
	var e: PackedInt32Array = veri["e"]
	var n := e.size() / 2
	ea.resize(n)
	eb.resize(n)
	el.resize(n)
	for i in n:
		ea[i] = e[i * 2]
		eb[i] = e[i * 2 + 1]
		el[i] = p[ea[i]].distance_to(p[eb[i]])
	et = veri["tur"]
	en = veri["en"]
	ek = veri["kapi"]
	kapilar = (veri["kapilar"] as Array).duplicate(true)
	engel = veri.get("engel", PackedVector2Array())
	yerler = veri.get("yer", {})
	meydan = veri.get("meydan", {})
	_my_yol = null
	dunya = str(veri.get("dunya", ""))
	imza = str(veri.get("imza", ""))
	var der := PackedInt32Array()
	der.resize(p.size() + 1)
	for i in n:
		der[ea[i]] += 1
		der[eb[i]] += 1
	_bas.resize(p.size() + 1)
	var top := 0
	for i in p.size():
		_bas[i] = top
		top += der[i]
	_bas[p.size()] = top
	_kom.resize(top)
	_kke.resize(top)
	var dolu := _bas.duplicate()
	for i in n:
		_kom[dolu[ea[i]]] = eb[i]
		_kke[dolu[ea[i]]] = i
		dolu[ea[i]] += 1
		_kom[dolu[eb[i]]] = ea[i]
		_kke[dolu[eb[i]]] = i
		dolu[eb[i]] += 1
	_hk.clear()
	for i in n:
		_izgaraya(_hk, p[ea[i]], p[eb[i]], i)
	engel_kur(engel)
	taraf_ayarla(taraf)


## Ağır tablolar ortaktır, yalnız okunur; kapı ve alan kararları kopyanındır. Bir bölümün açtığı kapı ötekine geçmez, iki tarif
## (biri iş parçacığında ararken) birbirinin kararına yazmaz.
func kopya() -> RefCounted:
	var a: RefCounted = (get_script() as GDScript).new()
	for ad: String in ["p", "ea", "eb", "et", "en", "el", "ek", "yerler", "engel", "meydan", "dunya", "imza", "_bas", "_kom", "_kke", "_hk", "_he", "_my_yol", "_my_kilit"]:
		a.set(ad, get(ad))
	a.set("kapilar", kapilar.duplicate(true))
	a.call("taraf_ayarla", taraf)
	return a


## Yalnız engeller (engelli() sorgusu için; pişirici ve birleştirici de kullanır)
func engel_kur(e: PackedVector2Array) -> void:
	engel = e
	_he.clear()
	for i in engel.size() / 2:
		_izgaraya(_he, engel[i * 2], engel[i * 2 + 1], i)


static func _izgaraya(h: Dictionary, a: Vector2, b: Vector2, i: int) -> void:
	# Uzun parçanın kutusu değil geçtiği hücreler (yarım hücrelik adımla örneklenir; komşu hücreler sorguda taranır)
	var k := maxi(1, int(ceil(a.distance_to(b) / (HUCRE * 0.5))))
	var son := Vector2i(2147483647, 0)
	for j in k + 1:
		var c := _hc(a.lerp(b, float(j) / k))
		if c == son:
			continue
		son = c
		if not h.has(c):
			h[c] = PackedInt32Array()
		var l: PackedInt32Array = h[c]
		if l.is_empty() or l[l.size() - 1] != i:
			l.append(i)
			h[c] = l


static func _hc(q: Vector2) -> Vector2i:
	return Vector2i(floori(q.x / HUCRE), floori(q.y / HUCRE))


# ---------------------------------------------------------------- kapılar, taraf, kapalı alan

func taraf_ayarla(ad: String) -> void:
	taraf = ad if TARAF.has(ad) else "hepsi"
	for k: Dictionary in kapilar:
		k["acik"] = _kapi_ozel.get(k["ad"], bool((TARAF[taraf] as Dictionary).get(k["sinif"], false)) and not bool(k.get("yok", false)))


## Tarifin bütün kararları, taze kopyaya: kapılar {ad: açık}, alanlar {ad: Rect2}
func ayarla(t: String, kapi: Dictionary, alanlar: Dictionary) -> void:
	_kapi_ozel = kapi
	taraf_ayarla(t)
	for ad: String in alanlar:
		alan_kapat(ad, alanlar[ad])


## Bölümün kararı tarafınkinden önce gelir (12B'nin gizli kapısı, 18'in köprüsü …)
func kapi_ayarla(ad: String, acik: bool) -> void:
	_kapi_ozel[ad] = acik
	taraf_ayarla(taraf)


func kapi_sifirla() -> void:
	_kapi_ozel.clear()
	taraf_ayarla(taraf)


func kapi_acik(ad: String) -> bool:
	for k: Dictionary in kapilar:
		if k["ad"] == ad:
			return k["acik"]
	return false


## Bölümün kapattığı yer (yıkıntı, çarpışma alanı): içinden geçen yollar kullanılmaz
func alan_kapat(ad: String, r: Rect2) -> void:
	alan_ac(ad)
	var l := PackedInt32Array()
	for i in ea.size():
		var a := p[ea[i]]
		var b := p[eb[i]]
		if r.has_point(a) or r.has_point(b) or (r.grow(el[i]).has_point(a) and _kutu_keser(r, a, b)):
			l.append(i)
			_yasak[i] = int(_yasak.get(i, 0)) + 1
	_alan[ad] = l


func alan_ac(ad: String) -> void:
	for i: int in _alan.get(ad, PackedInt32Array()):
		_yasak[i] = int(_yasak[i]) - 1
		if int(_yasak[i]) <= 0:
			_yasak.erase(i)
	_alan.erase(ad)


static func _kutu_keser(r: Rect2, a: Vector2, b: Vector2) -> bool:
	var k := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(a, b, k[i], k[(i + 1) % 4]) != null:
			return true
	return false


func yer(ad: String) -> Variant:
	return yerler.get(ad)


## Kenar bu kiple geçilir mi (kapı ve kapalı alan dahil)
func gecilir(i: int, kip: String) -> bool:
	if float((HIZ[kip] as Array)[et[i]]) <= 0.0 or _yasak.has(i):
		return false
	return ek[i] < 0 or bool(kapilar[ek[i]]["acik"])


# ---------------------------------------------------------------- sorgu

## a–b doğru parçası bir suru, kıyıyı ya da siperi kesiyor mu
func engelli(a: Vector2, b: Vector2) -> bool:
	var k := maxi(1, int(ceil(a.distance_to(b) / (HUCRE * 0.5))))
	var bak := {}
	for j in k + 1:
		var c := _hc(a.lerp(b, float(j) / k))
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				bak[c + Vector2i(dx, dy)] = true
	for c: Vector2i in bak:
		for i: int in _he.get(c, PackedInt32Array()):
			if Geometry2D.segment_intersects_segment(a, b, engel[i * 2], engel[i * 2 + 1]) != null:
				return true
	return false


## q'ya en yakın, bu kiple geçilen kenar; önce arada engel olmayanlar. Yoksa {}
func en_yakin(q: Vector2, kip := "yaya") -> Dictionary:
	var l := _baglar(q, kip, 1)
	if l.is_empty():
		return {}
	return {"kenar": l[0][0], "nokta": l[0][1], "uzak": l[0][2], "engelli": l[0][3]}


## [[kenar, nokta, uzaklık, engelli]…] (en çok say kadar, yakından uzağa)
func _baglar(q: Vector2, kip: String, say := 4) -> Array:
	var c := _hc(q)
	var bulunan: Array = []
	var gorulen := {}
	var halka := 0
	while halka * HUCRE < BAGLA_EN:
		for i in range(c.x - halka, c.x + halka + 1):
			for j in range(c.y - halka, c.y + halka + 1):
				if maxi(absi(i - c.x), absi(j - c.y)) != halka:
					continue
				for e: int in _hk.get(Vector2i(i, j), PackedInt32Array()):
					if gorulen.has(e):
						continue
					gorulen[e] = true
					if not gecilir(e, kip):
						continue
					var n := Geometry2D.get_closest_point_to_segment(q, p[ea[e]], p[eb[e]])
					bulunan.append([e, n, n.distance_to(q), false])
		if bulunan.size() >= say * 6 and float(_en_az(bulunan)) < (halka - 1) * HUCRE:
			break
		if halka > 3 and bulunan.size() > 60:
			break
		halka += 1
	bulunan.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	var out: Array = []
	for k in mini(bulunan.size(), 40):
		var b: Array = bulunan[k]
		if not out.is_empty() and float(b[2]) > float(out[0][2]) * 2.0 + 18.0:
			break
		if float(b[2]) > 1.0 and engelli(q, b[1]):
			continue
		out.append(b)
		if out.size() >= say:
			break
	if out.is_empty() and not bulunan.is_empty():
		bulunan[0][3] = true
		out.append(bulunan[0])
	return out


static func _en_az(l: Array) -> float:
	var m := INF
	for b: Array in l:
		m = minf(m, b[2])
	return m


## a'dan b'ye en kısa (süreye göre) yol. Kapalı kapı yüzünden gidilemiyorsa yolun kapıya kadarı döner ("kapali": kapının adı)
func yol_bul(a: Vector2, b: Vector2, kip := "yaya") -> Dictionary:
	if not HIZ.has(kip):
		kip = "yaya"
	var y := _ara(a, b, kip, false)
	if not y.is_empty():
		return y
	y = _ara(a, b, kip, true)
	if y.is_empty():
		return {"tam": false, "nokta": PackedVector2Array(), "tur": PackedByteArray(), "boy": 0.0, "sure": 0.0, "kapali": ""}
	return y


## kapi_yok: kapalı kapılar açıkmış gibi aranır, yol ilk kapalı kapının önünde kesilir
func _ara(a: Vector2, b: Vector2, kip: String, kapi_yok: bool) -> Dictionary:
	var hiz: Array = HIZ[kip]
	var hen: float = HIZ_EN[kip]
	var bekle: float = ISKELE_BEKLE[kip]
	var ba := _baglar(a, kip)
	var bb := _baglar(b, kip)
	var arazi: float = float(hiz[PATIKA]) * ARAZI
	var en_iyi := INF
	var son_dugum := -1
	var son_bag: Array = []
	var ortak: Array = []         # aynı kenarda başlayıp biten yol
	# Çok yakın ve arada engel yok: doğrudan
	var kus := a.distance_to(b)
	if kus < 70.0 and not engelli(a, b):
		en_iyi = kus / arazi
	if ba.is_empty() or bb.is_empty():
		return _dogrudan(a, b, en_iyi) if en_iyi < INF else {}
	var n := p.size()
	var g := PackedFloat32Array()
	g.resize(n)
	g.fill(INF)
	var ata := PackedInt32Array()
	ata.resize(n)
	ata.fill(-1)
	var ata_k := PackedInt32Array()      # geldiği kenar (başlangıç bağı: −2 − sıra)
	ata_k.resize(n)
	ata_k.fill(-1)
	var kapali := PackedByteArray()
	kapali.resize(n)
	var hf := PackedFloat32Array()
	var hd := PackedInt32Array()
	for k in ba.size():
		var bg: Array = ba[k]
		var e: int = bg[0]
		var c0: float = float(bg[2]) / arazi * (3.0 if bg[3] else 1.0)
		var h: float = hiz[et[e]]
		for d: int in [ea[e], eb[e]]:
			var c := c0 + (bg[1] as Vector2).distance_to(p[d]) / h
			if c < g[d]:
				g[d] = c
				ata[d] = -1
				ata_k[d] = -2 - k
				_it(hf, hd, c + p[d].distance_to(b) / hen, d)
		for bg2: Array in bb:
			if bg2[0] == e:
				var c := c0 + (bg[1] as Vector2).distance_to(bg2[1]) / h + float(bg2[2]) / arazi
				if c < en_iyi:
					en_iyi = c
					ortak = [bg, bg2]
	var hedef := {}                      # düğüm → [ek süre, bağ]
	for bg: Array in bb:
		var e: int = bg[0]
		for d: int in [ea[e], eb[e]]:
			var c := float(bg[2]) / arazi * (3.0 if bg[3] else 1.0) + (bg[1] as Vector2).distance_to(p[d]) / float(hiz[et[e]])
			if not hedef.has(d) or c < float(hedef[d][0]):
				hedef[d] = [c, bg]
	while hd.size() > 0:
		var f0 := hf[0]
		var d := _cek(hf, hd)
		if f0 >= en_iyi:
			break
		if kapali[d] == 1:
			continue
		kapali[d] = 1
		var gd := g[d]
		if hedef.has(d):
			var t: float = gd + float(hedef[d][0])
			if t < en_iyi:
				en_iyi = t
				son_dugum = d
				son_bag = hedef[d][1]
				ortak = []
		for q in range(_bas[d], _bas[d + 1]):
			var m := _kom[q]
			if kapali[m] == 1:
				continue
			var e := _kke[q]
			var h: float = hiz[et[e]]
			if h <= 0.0:
				continue
			var ck := el[e] / h
			if ek[e] >= 0 or not _yasak.is_empty():
				if _yasak.has(e):
					continue
				if ek[e] >= 0 and not bool(kapilar[ek[e]]["acik"]):
					if not kapi_yok:
						continue
					ck += 600.0             # kapalı kapıdan olabildiğince az geç
			if et[e] == ISKELE:
				ck += bekle
			var ng := gd + ck
			if ng < g[m]:
				g[m] = ng
				ata[m] = d
				ata_k[m] = e
				_it(hf, hd, ng + p[m].distance_to(b) / hen, m)
	if en_iyi == INF:
		return {}
	if not ortak.is_empty():
		return _topla([a, ortak[0][1], ortak[1][1], b], [DOGRUDAN, et[ortak[0][0]], DOGRUDAN], [-1, ortak[0][0], -1], en_iyi)
	if son_dugum < 0:
		return _dogrudan(a, b, en_iyi)
	var ns: Array = [b, son_bag[1]]
	var ts: Array = [DOGRUDAN]
	var ks: Array = [-1]
	var d2 := son_dugum
	ts.append(et[son_bag[0]])
	ks.append(son_bag[0])
	while true:
		ns.append(p[d2])
		if ata_k[d2] <= -2:
			var bg: Array = ba[-2 - ata_k[d2]]
			ts.append(et[bg[0]])
			ks.append(bg[0])
			ns.append(bg[1])
			break
		ts.append(et[ata_k[d2]])
		ks.append(ata_k[d2])
		d2 = ata[d2]
	ns.append(a)
	ts.append(DOGRUDAN)
	ks.append(-1)
	ns.reverse()
	ts.reverse()
	ks.reverse()
	return _topla(ns, ts, ks, en_iyi)


func _dogrudan(a: Vector2, b: Vector2, sure: float) -> Dictionary:
	var n := _dolan(a, b)
	var t := PackedByteArray()
	t.resize(n.size() - 1)
	t.fill(DOGRUDAN)
	var boy := 0.0
	for i in t.size():
		boy += n[i].distance_to(n[i + 1])
	return {"tam": true, "nokta": n, "tur": t, "boy": boy, "sure": sure * maxf(1.0, boy / maxf(a.distance_to(b), 0.1)), "kapali": ""}


# ---------------------------------------------------------------- ordugâh meydanı (1 m'lik doluluk)

const MEYDAN_PAY := 24                 # m: çevresinde boş sayılan şerit

## Ağın dışındaki düz parça meydanda bir şeyin içinden geçiyorsa çevresinden dolanır. Döner: [a … b]
func _dolan(a: Vector2, b: Vector2) -> PackedVector2Array:
	var duz := PackedVector2Array([a, b])
	if meydan.is_empty() or meydan_bos(meydan, a, b):
		return duz
	_my_kilit.lock()
	meydan_kur()
	var h := meydan_yolu(meydan, _my_yol, a, b)
	_my_kilit.unlock()
	return h if not h.is_empty() else duz


func meydan_kur() -> void:
	if _my_yol == null and not meydan.is_empty():
		_my_yol = meydan_agi(meydan)


static func meydan_dolu_mu(my: Dictionary, q: Vector2) -> bool:
	var n := int(my["n"])
	var x := floori(q.x - float(my["x0"]))
	var y := floori(q.y - float(my["z0"]))
	return x >= 0 and y >= 0 and x < n and y < n and (my["dolu"] as PackedByteArray)[y * n + x] == 1


static func meydan_bos(my: Dictionary, a: Vector2, b: Vector2) -> bool:
	var r := Rect2(my["x0"], my["z0"], my["n"], my["n"])
	if not r.has_point(a) and not r.has_point(b) and not _kutu_keser(r, a, b):
		return true
	var k := maxi(1, ceili(a.distance_to(b) / 0.25))
	for j in k + 1:
		if meydan_dolu_mu(my, a.lerp(b, float(j) / k)):
			return false
	return true


static func meydan_agi(my: Dictionary) -> AStarGrid2D:
	var n := int(my["n"])
	var dolu: PackedByteArray = my["dolu"]
	var y := AStarGrid2D.new()
	y.region = Rect2i(-MEYDAN_PAY, -MEYDAN_PAY, n + MEYDAN_PAY * 2, n + MEYDAN_PAY * 2)
	y.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	y.update()
	for c in n * n:
		if dolu[c] == 0:
			continue
		var q := Vector2i(c % n, c / n)
		y.set_point_solid(q)
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				y.set_point_weight_scale(q + Vector2i(dx, dz), 2.5)          # eşyaya sürtünmeden
	return y


## a'dan b'ye, dolu yerlerin çevresinden; dolanacak yer yoksa boş. Dolu yerdeki uç (tezgâha yaslanmış oyuncu, tezgâhın
## ardındaki kişi) önce en yakın boş hücreye çıkar.
static func meydan_yolu(my: Dictionary, yol: AStarGrid2D, a: Vector2, b: Vector2) -> PackedVector2Array:
	var o := Vector2(my["x0"], my["z0"])
	var kutu := Rect2(o, Vector2(my["n"], my["n"])).grow(MEYDAN_PAY - 1.0)
	var uc := [a, b]
	for i in 2:
		var q: Vector2 = uc[i]
		if not kutu.has_point(q):                            # çok uzaktaki uç: çizginin kutuya girdiği yerden
			var yak := INF
			for k in 4:
				var k0 := kutu.position + kutu.size * Vector2(1 if k in [1, 2] else 0, 1 if k > 1 else 0)
				var k1 := kutu.position + kutu.size * Vector2(1 if k in [0, 1] else 0, 1 if k in [1, 2] else 0)
				var v: Variant = Geometry2D.segment_intersects_segment(a, b, k0, k1)
				if v != null and (v as Vector2).distance_to(uc[i]) < yak:
					yak = (v as Vector2).distance_to(uc[i])
					q = (v as Vector2).lerp(uc[1 - i], 0.001)
			if yak == INF:
				return PackedVector2Array()
		elif meydan_dolu_mu(my, q):
			var c := Vector2i((q - o).floor())
			var yak := INF
			for y in range(c.y - 5, c.y + 6):
				for x in range(c.x - 5, c.x + 6):
					var m := o + Vector2(x + 0.5, y + 0.5)
					if m.distance_to(uc[i]) < yak and not meydan_dolu_mu(my, m):
						yak = m.distance_to(uc[i])
						q = m
		uc[i] = q
	var ca := Vector2i(((uc[0] as Vector2) - o).floor())
	var cb := Vector2i(((uc[1] as Vector2) - o).floor())
	if not yol.region.has_point(ca) or not yol.region.has_point(cb):
		return PackedVector2Array()
	var ids := yol.get_id_path(ca, cb)
	if ids.is_empty():
		return PackedVector2Array()
	var h := PackedVector2Array([uc[0]])
	for i in range(1, ids.size() - 1):
		h.append(o + Vector2(ids[i]) + Vector2(0.5, 0.5))
	h.append(uc[1])
	var out := PackedVector2Array([a])
	if a.distance_to(h[0]) > 0.05:
		out.append(h[0])
	var i := 0
	while i < h.size() - 1:
		var j := h.size() - 1
		while j > i + 1 and not meydan_bos(my, h[i], h[j]):
			j -= 1
		out.append(h[j])
		i = j
	if b.distance_to(out[out.size() - 1]) > 0.05:
		out.append(b)
	return out


## Üst üste düşen noktaları ayıklar; kapalı kapıda keser
func _topla(ns: Array, ts: Array, ks: Array, sure: float) -> Dictionary:
	var n := PackedVector2Array([ns[0]])
	var t := PackedByteArray()
	var boy := 0.0
	var kap := ""
	for i in range(1, ns.size()):
		var k: int = ks[i - 1]
		if k >= 0 and ek[k] >= 0 and not bool(kapilar[ek[k]]["acik"]):
			kap = str(kapilar[ek[k]]["ad"])
			sure -= 600.0
			break
		var q: Vector2 = ns[i]
		var u := n[n.size() - 1].distance_to(q)
		if u < 0.35:
			if i == ns.size() - 1 and t.size() > 0:
				n[n.size() - 1] = q
			continue
		if ts[i - 1] == DOGRUDAN and not meydan.is_empty():
			var h := _dolan(n[n.size() - 1], q)
			var eski := boy
			for j in range(1, h.size()):
				boy += h[j - 1].distance_to(h[j])
				n.append(h[j])
				t.append(DOGRUDAN)
			sure += (boy - eski - u) / 2.7
			continue
		n.append(q)
		t.append(ts[i - 1])
		boy += u
	if kap != "":
		sure = boy / 4.0
	return {"tam": kap == "", "nokta": n, "tur": t, "boy": boy, "sure": maxf(sure, 0.0), "kapali": kap}


# ---------------------------------------------------------------- ikili yığın (öncelik kuyruğu)

static func _it(hf: PackedFloat32Array, hd: PackedInt32Array, f: float, d: int) -> void:
	var i := hd.size()
	hf.append(f)
	hd.append(d)
	while i > 0:
		var u := (i - 1) >> 1
		if hf[u] <= f:
			break
		hf[i] = hf[u]
		hd[i] = hd[u]
		i = u
	hf[i] = f
	hd[i] = d


static func _cek(hf: PackedFloat32Array, hd: PackedInt32Array) -> int:
	var ust := hd[0]
	var n := hd.size() - 1
	var f := hf[n]
	var d := hd[n]
	hf.resize(n)
	hd.resize(n)
	if n == 0:
		return ust
	var i := 0
	while true:
		var c := i * 2 + 1
		if c >= n:
			break
		if c + 1 < n and hf[c + 1] < hf[c]:
			c += 1
		if hf[c] >= f:
			break
		hf[i] = hf[c]
		hd[i] = hd[c]
		i = c
	hf[i] = f
	hd[i] = d
	return ust


# ---------------------------------------------------------------- yolun biçimi

## Yolun başından her noktaya kadar olan boy
static func birikim(n: PackedVector2Array) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(n.size())
	for i in range(1, n.size()):
		s[i] = s[i - 1] + n[i - 1].distance_to(n[i])
	return s


static func boyda(n: PackedVector2Array, s: PackedFloat32Array, t: float) -> Vector2:
	if n.is_empty():
		return Vector2.ZERO
	var i := clampi(s.bsearch(t), 1, maxi(1, n.size() - 1))
	if n.size() == 1:
		return n[0]
	var l := s[i] - s[i - 1]
	return n[i - 1].lerp(n[i], clampf((t - s[i - 1]) / l, 0.0, 1.0) if l > 0.001 else 0.0)


## Dönemeçler: yolun yönü ~10 m içinde en_az dereceden çok dönüyorsa. Yakın kırıklar tek dönemeç sayılır.
static func donemecler(n: PackedVector2Array, en_az := 34.0) -> Array:
	var out: Array = []
	if n.size() < 3:
		return out
	var s := birikim(n)
	var top := s[s.size() - 1]
	for i in range(1, n.size() - 1):
		if s[i] < 5.0 or top - s[i] < 7.0:
			continue
		var g := n[i] - boyda(n, s, s[i] - 10.0)
		var c := boyda(n, s, s[i] + 10.0) - n[i]
		if g.length() < 1.0 or c.length() < 1.0:
			continue
		var aci := rad_to_deg(g.angle_to(c))         # (x, z) düzleminde + sağa dönüş
		if absf(aci) < en_az:
			continue
		var d := {"i": i, "p": n[i], "s": s[i], "aci": aci, "cikis": c.normalized()}
		if not out.is_empty() and s[i] - float(out[-1]["s"]) < 14.0:
			if absf(aci) > absf(out[-1]["aci"]):
				out[-1] = d
			continue
		out.append(d)
	return out


# ---------------------------------------------------------------- sokak çizgilerinden ağ (v2: IstSokak.streets)

const _SOKAK_TUR := {"mese": MESE, "yol": YOL, "basamak": BASAMAK, "savunma": SOKAK, "sokak": SOKAK}

## Sokak çizgileri [{pts, w, tur}] ve doluluk ızgarası {occ, x0, z0, nx, nz, g} → {p, e, tur, en}. Kesişen sokaklar düğümde
## birleşir; sokağın ucu yaslandığı sokağa bağlanır (evin, surun, denizin içinden geçmeden); kopuk parça bağlanamazsa atılır.
## engel_: engel_kur'u yapılmış örnek (surun üstünden geçen sokak parçası alınmaz)
static func sokaktan(sokaklar: Array, iz: Dictionary, engel_: RefCounted = null) -> Dictionary:
	var sa := PackedVector2Array()
	var sb := PackedVector2Array()
	var st := PackedByteArray()
	var sw := PackedFloat32Array()
	var ss := PackedInt32Array()
	var uclar: Array = []            # [nokta, sokak, en]
	for k in sokaklar.size():
		var s: Dictionary = sokaklar[k]
		var pl := sadelestir(s["pts"], 0.7)
		if pl.size() < 2:
			continue
		var tur: int = _SOKAK_TUR.get(str(s["tur"]), SOKAK)
		for i in pl.size() - 1:
			if pl[i].distance_to(pl[i + 1]) < 0.3:
				continue
			sa.append(pl[i])
			sb.append(pl[i + 1])
			st.append(tur)
			sw.append(float(s["w"]))
			ss.append(k)
		uclar.append([pl[0], k, float(s["w"])])
		uclar.append([pl[pl.size() - 1], k, float(s["w"])])
	var h := {}
	for i in sa.size():
		_izgaraya(h, sa[i], sb[i], i)
	var kes: Array = []              # parça → [t…] (kesim yerleri)
	kes.resize(sa.size())
	for i in sa.size():
		kes[i] = []
	# Kesişmeler
	for c: Vector2i in h:
		var l: PackedInt32Array = h[c]
		for x in l.size():
			for y in range(x + 1, l.size()):
				var i := l[x]
				var j := l[y]
				if ss[i] == ss[j]:
					continue
				var q = Geometry2D.segment_intersects_segment(sa[i], sb[i], sa[j], sb[j])
				if q == null:
					continue
				(kes[i] as Array).append(_t(sa[i], sb[i], q))
				(kes[j] as Array).append(_t(sa[j], sb[j], q))
	# Uçlar: en yakın başka sokağa
	var ek_kenar: Array = []         # [a, b, en, tür]
	for u: Array in uclar:
		var q: Vector2 = u[0]
		var c := _hc(q)
		var aday: Array = []
		var gor := {}
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for i: int in h.get(c + Vector2i(dx, dy), PackedInt32Array()):
					if ss[i] == int(u[1]) or gor.has(i):
						continue
					gor[i] = true
					var n := Geometry2D.get_closest_point_to_segment(q, sa[i], sb[i])
					var d := n.distance_to(q)
					if d < 6.0 + sw[i] * 0.5 + float(u[2]) * 0.5 + 3.0:
						aday.append([d, i, n])
		aday.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for a: Array in aday:
			if float(a[0]) > 0.05 and (not _temiz(iz, q, a[2]) or (engel_ != null and engel_.engelli(q, a[2]))):
				continue
			(kes[a[1]] as Array).append(_t(sa[a[1]], sb[a[1]], a[2]))
			if float(a[0]) > 0.05:
				ek_kenar.append([q, a[2], u[2], st[a[1]] if st[a[1]] == BASAMAK else SOKAK])
			break
	# Düğümler ve kenarlar
	var depo := {"pl": [], "h": {}, "el": [], "var": {}}
	for i in sa.size():
		var t: Array = kes[i]
		t.append(0.0)
		t.append(1.0)
		t.sort()
		for k in t.size() - 1:
			if float(t[k + 1]) - float(t[k]) > 0.0005:
				for a: Array in _acik_parcalar(iz, sa[i].lerp(sb[i], t[k]), sa[i].lerp(sb[i], t[k + 1])):
					if engel_ == null or not engel_.engelli(a[0], a[1]):
						kenar_koy(depo, a[0], a[1], sw[i], st[i])
	for x: Array in ek_kenar:
		kenar_koy(depo, x[0], x[1], x[2], x[3])
	if engel_ != null:
		# Yakın düğümler birleşince suru kıl payı kesmeye başlayan parça da alınmaz
		depo["el"] = (depo["el"] as Array).filter(func(k: Array) -> bool: return not engel_.engelli(depo["pl"][k[0]], depo["pl"][k[1]]))
	# Galata şehirden ayrı bir parça: atılmaz, kapısından bağlanır (birles)
	return toparla(depo, func(a: Vector2, b: Vector2) -> bool: return _temiz(iz, a, b) and (engel_ == null or not engel_.engelli(a, b)), 45.0, 14)


## Sur dışı ağ (yol_pisir.v2_dis) + şehir sokakları (sokaktan) → kur verisi. Kapının içindeki nokta ("bag") en yakın sokağa,
## evden geçmeden bağlanır.
static func birles(dis: Dictionary, sokak: Dictionary, iz: Dictionary) -> Dictionary:
	var o := dis.duplicate()
	var sp: PackedVector2Array = sokak["p"]
	var q: PackedVector2Array = (dis["p"] as PackedVector2Array).duplicate()
	var kay := q.size()
	q.append_array(sp)
	var e: PackedInt32Array = (dis["e"] as PackedInt32Array).duplicate()
	for i: int in sokak["e"]:
		e.append(i + kay)
	var t: PackedByteArray = (dis["tur"] as PackedByteArray).duplicate()
	t.append_array(sokak["tur"])
	var w: PackedFloat32Array = (dis["en"] as PackedFloat32Array).duplicate()
	w.append_array(sokak["en"])
	var k: PackedInt32Array = (dis["kapi"] as PackedInt32Array).duplicate()
	k.append_array(sokak["kapi"])
	var baglanmayan := PackedStringArray()
	for b: Dictionary in dis["bag"]:
		var p0: Vector2 = b["p"]
		var ic := -1
		for i in kay:
			if q[i].distance_to(p0) < 1.0:
				ic = i
				break
		# Önce anıta girmeden; olmazsa bölümün boş bırakılmış oyun alanından (doluluğu 3) da geçilir
		var yl := _kapi_yolu(iz, p0, sp, false)
		if yl.is_empty():
			yl = _kapi_yolu(iz, p0, sp, true)
		if ic < 0 or yl.is_empty():
			baglanmayan.append(b["ad"])
			continue
		var once := ic
		var ns: PackedVector2Array = yl[1]
		for j in range(1, ns.size()):
			var bu := kay + int(yl[0])
			if j < ns.size() - 1:
				bu = q.size()
				q.append(ns[j])
			e.append(once)
			e.append(bu)
			t.append(YOL)
			w.append(4.0)
			k.append(-1)
			once = bu
	o["baglanmayan"] = baglanmayan
	# Tek parça: ana ağa hiçbir kapıdan bağlanamayan sokaklar çıkar
	var kume := PackedInt32Array()
	kume.resize(q.size())
	for i in q.size():
		kume[i] = i
	for i in t.size():
		var a := _kok(kume, e[i * 2])
		var b := _kok(kume, e[i * 2 + 1])
		if a != b:
			kume[a] = b
	var say := {}
	for i in q.size():
		say[_kok(kume, i)] = int(say.get(_kok(kume, i), 0)) + 1
	var ana: int = say.keys().reduce(func(a: int, b: int) -> int: return a if say[a] >= say[b] else b)
	var yeni := PackedInt32Array()
	yeni.resize(q.size())
	o["p"] = PackedVector2Array()
	for i in q.size():
		yeni[i] = -1
		if _kok(kume, i) == ana:
			yeni[i] = (o["p"] as PackedVector2Array).size()
			o["p"].append(q[i])
	var e2 := PackedInt32Array()
	var t2 := PackedByteArray()
	var w2 := PackedFloat32Array()
	var k2 := PackedInt32Array()
	for i in t.size():
		if yeni[e[i * 2]] >= 0:
			e2.append(yeni[e[i * 2]])
			e2.append(yeni[e[i * 2 + 1]])
			t2.append(t[i])
			w2.append(w[i])
			k2.append(k[i])
	o["e"] = e2
	o["tur"] = t2
	o["en"] = w2
	o["kapi"] = k2
	return o


## Kapının içinden en yakın sokak düğümüne, 2 m'lik doluluk ızgarasında evden geçmeyen yol: [düğüm, noktalar] ya da [].
## Sur bandı (3) ve sur dışı (4) kapının 42 m yakınında serbest (iç surun ardındaki savunma alanı).
static func _kapi_yolu(iz: Dictionary, p0: Vector2, sp: PackedVector2Array, anit: bool) -> Array:
	var g := float(iz["g"])
	var yari := 62                                          # hücre: 124 m
	var kay := Vector2i(int((p0.x - float(iz["x0"])) / g) - yari, int((p0.y - float(iz["z0"])) / g) - yari)
	var en := yari * 2 + 1
	var hedef := {}
	for i in sp.size():
		if absf(sp[i].x - p0.x) < yari * g and absf(sp[i].y - p0.y) < yari * g:
			var c := Vector2i(int((sp[i].x - float(iz["x0"])) / g), int((sp[i].y - float(iz["z0"])) / g)) - kay
			hedef[c.y * en + c.x] = i
	if hedef.is_empty():
		return []
	var ata := PackedInt32Array()
	ata.resize(en * en)
	ata.fill(-1)
	var bas := yari * en + yari
	ata[bas] = bas
	var kuy := PackedInt32Array([bas])
	var k := 0
	var orta := func(c: int) -> Vector2:
		return Vector2(float(iz["x0"]) + (kay.x + c % en + 0.5) * g, float(iz["z0"]) + (kay.y + c / en + 0.5) * g)
	while k < kuy.size():
		var c := kuy[k]
		k += 1
		if hedef.has(c):
			var pl := PackedVector2Array([sp[hedef[c]]])
			while c != bas:
				pl.append(orta.call(c))
				c = ata[c]
			pl.append(p0)
			pl.reverse()
			return [hedef[kuy[k - 1]], sadelestir(pl, 1.6)]
		var x := c % en
		var y := c / en
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var nx := x + d.x
			var ny := y + d.y
			if nx < 0 or ny < 0 or nx >= en or ny >= en or ata[ny * en + nx] >= 0:
				continue
			var q: Vector2 = orta.call(ny * en + nx)
			var h := hucre(iz, q)
			if h == 2 or (h == 4 or (h == 3 and not anit)) and q.distance_to(p0) > 42.0:
				continue
			if d.x != 0 and d.y != 0 and (hucre(iz, q - Vector2(d.x * g, 0)) == 2 or hucre(iz, q - Vector2(0, d.y * g)) == 2):
				continue
			ata[ny * en + nx] = c
			kuy.append(ny * en + nx)
	return []


## depo {pl, h, el, var}: a–b kenarını ekler (uçları 0,9 m içindeki düğümlerle birleşir)
static func kenar_koy(depo: Dictionary, a: Vector2, b: Vector2, w: float, t: int, kapi := -1) -> void:
	var ia := dugum_koy(depo, a)
	var ib := dugum_koy(depo, b)
	var key := Vector2i(mini(ia, ib), maxi(ia, ib))
	if ia == ib or (depo["var"] as Dictionary).has(key):
		return
	depo["var"][key] = true
	(depo["el"] as Array).append([ia, ib, w, t, kapi])


static func dugum_koy(depo: Dictionary, a: Vector2, r := 0.9) -> int:
	var c := Vector2i(floori(a.x), floori(a.y))
	var pl: Array = depo["pl"]
	var dh: Dictionary = depo["h"]
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			for i: int in dh.get(c + Vector2i(dx, dy), []):
				if (pl[i] as Vector2).distance_to(a) < r:
					return i
	pl.append(a)
	if not dh.has(c):
		dh[c] = []
	(dh[c] as Array).append(pl.size() - 1)
	return pl.size() - 1


## Parçaları birleştirir: ana parçaya bagla metreden yakın olan kopuk parça (temiz(a, b) ise) tek kenarla bağlanır, kalanı atılır.
## Döner {p, e, tur, en, kapi, atilan (düğüm)}
## Bağlanamayan ama sakla ve daha çok düğümlü parça kalır.
static func toparla(depo: Dictionary, temiz: Callable, bagla: float, sakla := 1 << 30) -> Dictionary:
	var pl: Array = depo["pl"]
	var kl: Array = depo["el"]
	var kume := PackedInt32Array()
	kume.resize(pl.size())
	for i in pl.size():
		kume[i] = i
	for k: Array in kl:
		var a := _kok(kume, k[0])
		var b := _kok(kume, k[1])
		if a != b:
			kume[a] = b
	var say := {}
	for i in pl.size():
		var r := _kok(kume, i)
		if not say.has(r):
			say[r] = []
		(say[r] as Array).append(i)
	var ana := -1
	for r: int in say:
		if ana < 0 or (say[r] as Array).size() > (say[ana] as Array).size():
			ana = r
	if ana < 0:
		return {"p": PackedVector2Array(), "e": PackedInt32Array(), "tur": PackedByteArray(), "en": PackedFloat32Array(), "kapi": PackedInt32Array(), "atilan": 0}
	# Ana parçanın düğümleri ızgarada; adalar yakından uzağa bağlanır (bağlanan ada da ana parça olur)
	var h := {}
	var iceri := {}
	var bekleyen: Array = []
	for r: int in say:
		if r == ana:
			for i: int in say[r]:
				iceri[i] = true
				_sepet(h, pl[i], i)
		else:
			bekleyen.append(say[r])
	bekleyen.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	var degisti := true
	while degisti and not bekleyen.is_empty():
		degisti = false
		var kalan: Array = []
		for ada: Array in bekleyen:
			var aday: Array = []
			for i: int in ada:
				var q: Vector2 = pl[i]
				var c := _hc(q)
				var hal := int(ceil(bagla / HUCRE))
				for dx in range(-hal, hal + 1):
					for dy in range(-hal, hal + 1):
						for j: int in h.get(c + Vector2i(dx, dy), []):
							var d := q.distance_to(pl[j])
							if d < bagla:
								aday.append([d, i, j])
			aday.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			var oldu := false
			for k in mini(aday.size(), 60):
				var a: Array = aday[k]
				if bool(temiz.call(pl[a[1]], pl[a[2]])):
					kl.append([a[1], a[2], 3.6, SOKAK, -1])
					oldu = true
					break
			if oldu:
				degisti = true
				for i: int in ada:
					iceri[i] = true
					_sepet(h, pl[i], i)
			else:
				kalan.append(ada)
		bekleyen = kalan
	for ada: Array in bekleyen:
		if ada.size() >= sakla:
			for i: int in ada:
				iceri[i] = true
	var yeni := PackedInt32Array()
	yeni.resize(pl.size())
	yeni.fill(-1)
	var op := PackedVector2Array()
	for i in pl.size():
		if iceri.has(i):
			yeni[i] = op.size()
			op.append(pl[i])
	var oe := PackedInt32Array()
	var ot := PackedByteArray()
	var ow := PackedFloat32Array()
	var ok := PackedInt32Array()
	for k: Array in kl:
		if yeni[k[0]] < 0 or yeni[k[1]] < 0:
			continue
		oe.append(yeni[k[0]])
		oe.append(yeni[k[1]])
		ow.append(k[2])
		ot.append(k[3])
		ok.append(k[4])
	return {"p": op, "e": oe, "tur": ot, "en": ow, "kapi": ok, "atilan": pl.size() - op.size()}


static func _sepet(h: Dictionary, q: Vector2, i: int) -> void:
	var c := _hc(q)
	if not h.has(c):
		h[c] = []
	(h[c] as Array).append(i)


static func _kok(k: PackedInt32Array, i: int) -> int:
	while k[i] != i:
		i = k[i]
	return i


static func _t(a: Vector2, b: Vector2, q: Vector2) -> float:
	return clampf((q - a).dot(b - a) / maxf((b - a).length_squared(), 1e-6), 0.0, 1.0)


## Doluluk ızgarasında a–b arası açık mı (ev, anıt/sur, deniz yok)
static func _temiz(iz: Dictionary, a: Vector2, b: Vector2) -> bool:
	var g: float = iz["g"]
	var k := maxi(1, int(ceil(a.distance_to(b) / (g * 0.5))))
	for j in k + 1:
		if hucre(iz, a.lerp(b, float(j) / k)) in [2, 3, 4]:
			return false
	return true


## Sokağın üstüne sonradan konmuş ev ya da anıt varsa yalnız açık kalan parçaları: [[a, b]…]. 1 m'lik değme (2 m'lik ızgaranın
## basamağı) engel sayılmaz.
static func _acik_parcalar(iz: Dictionary, a: Vector2, b: Vector2) -> Array:
	var boy := a.distance_to(b)
	var k := maxi(1, int(ceil(boy)))
	var out: Array = []
	var bas := 0
	var dolu := 0
	for j in k + 1:
		if hucre(iz, a.lerp(b, float(j) / k)) in [2, 3, 4]:
			dolu += 1
			if dolu == 2:
				if j - 2 - bas >= 3:
					out.append([a.lerp(b, float(bas) / k), a.lerp(b, float(j - 2) / k)])
				bas = -1
		else:
			if dolu >= 2:
				bas = j
			dolu = 0
	if bas == 0:
		return [[a, b]]
	if bas > 0 and k - bas >= 3:
		out.append([a.lerp(b, float(bas) / k), b])
	return out


static func hucre(iz: Dictionary, q: Vector2) -> int:
	var i := int((q.x - float(iz["x0"])) / float(iz["g"]))
	var j := int((q.y - float(iz["z0"])) / float(iz["g"]))
	if i < 0 or j < 0 or i >= int(iz["nx"]) or j >= int(iz["nz"]):
		return 4
	return (iz["occ"] as PackedByteArray)[j * int(iz["nx"]) + i]


## Çizgiyi sadeleştirir (Douglas–Peucker; tol metre)
static func sadelestir(pl: PackedVector2Array, tol: float) -> PackedVector2Array:
	if pl.size() < 3:
		return pl
	var tut := PackedByteArray()
	tut.resize(pl.size())
	tut[0] = 1
	tut[pl.size() - 1] = 1
	var yigin: Array = [Vector2i(0, pl.size() - 1)]
	while not yigin.is_empty():
		var s: Vector2i = yigin.pop_back()
		var en_u := tol
		var en_i := -1
		for i in range(s.x + 1, s.y):
			var d := pl[i].distance_to(Geometry2D.get_closest_point_to_segment(pl[i], pl[s.x], pl[s.y]))
			if d > en_u:
				en_u = d
				en_i = i
		if en_i >= 0:
			tut[en_i] = 1
			yigin.append(Vector2i(s.x, en_i))
			yigin.append(Vector2i(en_i, s.y))
	var out := PackedVector2Array()
	for i in pl.size():
		if tut[i] == 1:
			out.append(pl[i])
	return out
