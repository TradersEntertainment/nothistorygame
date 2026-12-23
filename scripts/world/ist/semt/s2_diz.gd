extends RefCounted
## S2 dizim yardımcısı: ozel_<semt>.gd betiklerinin ortak dili. Konumlar v2 metresi (x doğu, z güney; x = e·0,35, z = −n·0,35), yön derece:
## 0 → parçanın +z (ön) yüzü güneye, 90 → doğuya, 180 → kuzeye, 270 → batıya bakar.
##   const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
##   static func kur(ebeveyn: Node3D, _bolum: String) -> void:
##       var d := Diz.new("Khora", 7)
##       d.sokak([Vector2(…), …]); d.koy("cinar_a", x, z); d.ev("ev_9_sira", x, z, yon)
##       d.bitir(ebeveyn)
## Katı parça ("ekle") ve arsa parçası yalnız --semt-arsa ile dizilir. Zemin IstGeo.h; eski dünyada `zemin` değiştirilir (ör. World1453.surface_h).

const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Canli := preload("res://scripts/world/ist/canli_kit.gd")
## Döşeme karosu mahalle zemininin (IstMahalleDoku, arazinin 6 cm üstü) bu kadar üstünde durur
const YOL_Y := 0.035

var semt := ""
var dizim: Array = []            # [[kayıt, Transform3D]]
var govde: Array = []            # ek çarpışma kutuları (tas_duvar)
var iz: Array = []               # denetim: [parça, ayak izi (dünya), y, katı mı]
var r := RandomNumberGenerator.new()
var canli: Array = []            # [tür, duruş, post, Transform3D]
var zar := RandomNumberGenerator.new()   # yalnız hayvanlar: r'nin sırası (evler, bitkiler) bozulmasın
var zemin := func(x: float, z: float) -> float: return IstGeo.h(x, z)
var eski := false                # eski dünya bölgesi (zemin işlevi çağırandan)
var taban := Transform3D.IDENTITY   # bölgenin dünyadaki yeri
var _n := 0
var _koseler: Array[Vector3] = []      # konmuş köşe taşları (iki duvarın ortak köşesinde tek)
var _disk := {}             # Vector2i(32 m) → [[merkez, yarıçap]] (döşeli diskler)


var _t0 := Time.get_ticks_msec()

func _init(ad: String, tohum := 1) -> void:
	semt = ad
	r.seed = tohum
	zar.seed = tohum * 31 + 5


func h(x: float, z: float) -> float:
	return zemin.call(x, z)


## Görünen zeminin üstü: arazinin uzak kademeleri dahil en yüksek yüzü; mahalle zemini katmanı serili hücrede 6 cm daha
func ust(x: float, z: float) -> float:
	var y := h(x, z)
	if eski or not is_instance_valid(IstMahalleDoku.aktif) or IstMahalleDoku.aktif._yh6.is_empty():
		return y + YOL_Y
	var s := minf(IstMahalleDoku.aktif._zy(x, z) - 0.06, y + 0.29)
	return (s + 0.06 + YOL_Y) if _ortulu(x, z) else maxf(s, y) + 0.018


## Mahalle zemini katmanı bu hücrede serili mi (IstMahalleDoku._zt ile aynı kural + döşeli diskler)
func _ortulu(x: float, z: float) -> bool:
	var sk: IstSokak = IstMahalleDoku.aktif.sk
	if sk == null:
		return true
	if _disk.is_empty():
		for e: Dictionary in sk.zemin_ek:
			var c: Vector2 = e["c"]
			var rr := float(e["r"]) + 1.5
			for i in range(floori((c.x - rr) / 32.0), floori((c.x + rr) / 32.0) + 1):
				for j in range(floori((c.y - rr) / 32.0), floori((c.y + rr) / 32.0) + 1):
					if not _disk.has(Vector2i(i, j)):
						_disk[Vector2i(i, j)] = []
					(_disk[Vector2i(i, j)] as Array).append([c, rr])
		_disk[Vector2i(1 << 20, 0)] = []
	for q: Array in _disk.get(Vector2i(floori(x / 32.0), floori(z / 32.0)), []):
		if Vector2(x, z).distance_squared_to(q[0]) < float(q[1]) * float(q[1]):
			return true
	for k in 4:
		var i := floori((x - sk.x0) / IstSokak.G + (k % 2) - 0.5)
		var j := floori((z - sk.z0) / IstSokak.G + (k / 2) - 0.5)
		if i >= 0 and j >= 0 and i < sk.nx and j < sk.nz and sk.occ[j * sk.nx + i] in [1, 2, 6]:
			return true
	return false


## Eski dünyanın oynanan bölgesi: konumlar bölgenin yerelinde (World1453.REGIONS), zemin yerel y işlevi (varsayılan 0)
static func bolge(ad: String, bolge_adi: String, tohum := 1, zemin_y := Callable()) -> RefCounted:
	var d: RefCounted = new(ad, tohum)
	d.eski = true
	d.taban = World1453.region(bolge_adi)
	d.zemin = zemin_y if zemin_y.is_valid() else func(_x: float, _z: float) -> float: return 0.0
	return d


## Eski çizimi kapat (çarpışması kalır): düğüm adları ya da kalıpları ("Ev*"), kökün altında aranır. Dönen: kapanan sayısı
static func gizle(kok: Node, adlar: Array) -> int:
	var n := 0
	for ad: String in adlar:
		for g: Node in kok.find_children(ad, "", true, false):
			Kur.cizimi_kapat(g)
			n += 1
	if n == 0:
		push_error("S2DIZ gizle bulunamadı %s" % [adlar])
	return n


static func real(e: float, n: float) -> Vector2:
	return IstGeo.w2(e, n)


static func yon(a: Vector2, b: Vector2) -> float:          # a'dan b'ye bakan ön yüz (derece)
	return rad_to_deg(atan2(b.x - a.x, b.y - a.y))


## Zeminin (x, z) çevresindeki eğim düzlemi; en, derinlik: parçanın boyu
func _egik(x: float, z: float, don: float, en: float, der: float, yol := false) -> Array:
	var hh := ust if yol else h
	var b := Basis(Vector3.UP, deg_to_rad(don))
	var u := b.x * en * 0.5
	var v := b.z * der * 0.5
	var hx: float = hh.call(x + u.x, z + u.z)
	var hx2: float = hh.call(x - u.x, z - u.z)
	var hz: float = hh.call(x + v.x, z + v.z)
	var hz2: float = hh.call(x - v.x, z - v.z)
	var X := (u * 2.0 + Vector3(0, hx - hx2, 0)).normalized()
	var Z := (v * 2.0 + Vector3(0, hz - hz2, 0)).normalized()
	var Y := Z.cross(X).normalized()
	return [Basis(X, Y, X.cross(Y).normalized()), (hx + hx2 + hz + hz2) * 0.25]


## Tek parça. o: dy (m) · olcek (sayı ya da Vector3) · otur "orta" (varsayılan) | "min" | "max" · egik (bool: eğime yatar) · ton · carp "yok" | "ekle" ·
##   yatik (derece; devrik sütun) ve yaricap · su (bool: bilerek suda durur) · kimlik (bitişik parçalar tek yapıysa ortak ad: SEMTARSA iç içe saymaz) · arsa (bool: yalnız --semt-arsa) · y (mutlak kot) · golge (bool: esya_* parçasının değme gölgesi, varsayılan açık)
func koy(parca: String, x: float, z: float, don := 0.0, o := {}) -> void:
	var carp := String(o.get("carp", "yok"))
	if (carp == "ekle" or o.get("arsa", false)) and not Bayrak.arsa_acik():
		return
	var ol: Vector3 = o["olcek"] if o.get("olcek") is Vector3 else Vector3.ONE * float(o.get("olcek", 1.0))
	var kayit := {"id": String(o.get("kimlik", "%s_%d_%s" % [semt, _n, parca])), "semt": semt, "parca": parca, "k": 0, "carp": "yok", "olcek": ol.x, "ton": float(o.get("ton", snappedf(r.randf_range(0.2, 0.8), 0.05))), "otur": o.get("otur", "orta")}
	_n += 1
	var bas := Basis(Vector3.UP, deg_to_rad(don))
	var y := 0.0
	if o.has("y"):
		y = float(o["y"])
	elif o.get("egik", false):
		var e := Kit.ek(parca)
		var eg := _egik(x, z, don, maxf(0.6, float(e["ust"][0]) - float(e["alt"][0])) * ol.x if e.has("alt") else 1.0, maxf(0.6, float(e["ust"][2]) - float(e["alt"][2])) * ol.z if e.has("alt") else 1.0)
		bas = eg[0]
		y = eg[1]
	else:
		y = Kur.zemin(kayit, bas, Vector2(x, z), zemin)
	y += float(o.get("dy", 0.0))
	if o.has("yatik"):                                      # devrik sütun: yerel z çevresinde yatar, yarıçapı kadar kalkar
		bas = bas * Basis(Vector3.BACK, deg_to_rad(float(o["yatik"])))
		y += float(o.get("yaricap", 0.28)) * ol.x
	var xf := Transform3D(Basis(bas.x * ol.x, bas.y * ol.y, bas.z * ol.z), Vector3(x, y, z))
	dizim.append([kayit, xf])
	if carp == "ekle":
		_kutular(parca, bas, Vector3(x, y, z), ol, String(kayit["id"]), bool(o.get("su", false)))
	if not parca.begins_with("yol_") and not parca.begins_with("esya_temas"):
		var p := PackedVector2Array()
		for q: Vector2 in Kur.ayak(parca):
			var w := xf * Vector3(q.x, 0, q.y)
			p.append(Vector2(w.x, w.z))
		iz.append([parca, p, y, carp == "ekle"])
	if parca.begins_with("esya_") and o.get("golge", true) and not parca.begins_with("esya_temas"):
		var g := parca.replace("esya_tozu_", "esya_").replace("esya_", "esya_temas_")
		if Kit.var_mi(g):
			dizim.append([{"id": g, "semt": semt, "parca": g, "k": 0, "ton": 0.5}, Transform3D(xf.basis, xf.origin + Vector3(0, 0.012, 0))])


## Parçanın katı kutuları, görünen ölçeğiyle. Kutusu yazılı olmayan evde saçak, basamak ve tente gövdeye sayılmaz
func _kutular(parca: String, bas: Basis, o3: Vector3, ol: Vector3, kimlik: String, su: bool) -> void:
	var e := Kit.ek(parca)
	var kutu: Array = e.get("carp", [])
	if kutu.is_empty() and e.has("alt"):
		var a := Vector3(e["alt"][0], maxf(0.0, e["alt"][1]), e["alt"][2])
		var u := Vector3(e["ust"][0], e["ust"][1], e["ust"][2])
		if parca.begins_with("ev_") and u.z - a.z > 3.0 and u.x - a.x > 2.0:
			a += Vector3(0.12, 0.0, 0.5)
			u -= Vector3(0.12, 0.35, 0.95)
		var m := (a + u) * 0.5
		kutu = [[m.x, m.y, m.z, u.x - a.x, u.y - a.y, u.z - a.z, 0.0]]
	var d := bas.orthonormalized()
	for b: Array in kutu:
		var don := Basis(Vector3.UP, deg_to_rad(float(b[6]) if b.size() > 6 else 0.0))
		var boy := Vector3(b[3], b[4], b[5])
		# parça içinde dönük kutuda ölçek, kutunun kendi eksenlerine düşen payıyla
		var pay := Vector3((don.x * ol).length(), ol.y, (don.z * ol).length())
		govde.append({"id": kimlik, "xf": Transform3D(d * don, o3 + d * (Vector3(b[0], b[1], b[2]) * ol)), "boy": boy * pay, "su": su})


## Ağaç ve bitki: ad çeşitsiz verilebilir ("servi" → servi_a / servi_b); yön ve boy kendiliğinden
func bitki(ad: String, x: float, z: float, o := {}) -> void:
	var a: Array = [ad] if Kit.var_mi(ad) else ["_a", "_b", "_c"].map(func(s: String) -> String: return ad + s).filter(func(s: String) -> bool: return Kit.var_mi(s))
	if a.is_empty():
		push_error("S2DIZ bitki yok " + ad)
		return
	var ol := r.randf_range(0.85, 1.15) * float(o.get("olcek", 1.0))
	koy(a[r.randi() % a.size()], x, z, float(o.get("don", r.randf() * 360.0)), {"olcek": ol, "dy": float(o.get("dy", -0.04)), "ton": r.randf_range(0.05, 0.95), "egik": o.get("egik", false)})


## Serpme: (x, z) çevresinde `adet` bitki ya da eşya; adlar ağırlık için yinelenebilir. bos: en az aralık
func serp(adlar: Array, x: float, z: float, yaricap: float, adet: int, bos := 0.6, o := {}) -> void:
	var L: Array = []
	for i in adet * 12:
		if L.size() >= adet:
			break
		var a := r.randf() * TAU
		var u := yaricap * sqrt(r.randf())
		var p := Vector2(x + cos(a) * u, z + sin(a) * u)
		if (not eski and IstGeo.su(p.x, p.y)) or L.any(func(q: Vector2) -> bool: return q.distance_to(p) < bos):
			continue
		L.append(p)
		var ad: String = adlar[r.randi() % adlar.size()]
		if ad.begins_with("esya_") or ad.begins_with("enkaz_") or ad.begins_with("bag_"):
			koy(ad, p.x, p.y, r.randf() * 360.0, {"egik": true}.merged(o))
		else:
			bitki(ad, p.x, p.y, o)


# ---------------------------------------------------------------- ev

## Ev: eşik ön kenarın en yüksek toprağında; toprağın alçaldığı yanlara taş temel girer. Dönen: taban kotu.
## o: temel (varsayılan açık) · carp ("ekle") · dy · koy()'un ötekileri
func ev(parca: String, x: float, z: float, don: float, o := {}) -> float:
	var e := Kit.ek(parca)
	var a := Vector2(e["alt"][0], e["alt"][2])
	var u := Vector2(e["ust"][0], e["ust"][2])
	var ay: Array = e.get("ayak_izi", [])
	if not ay.is_empty():
		a = Vector2(ay[0][0], ay[0][1])
		u = Vector2(ay[0][2], ay[0][3])
	elif parca.begins_with("ev"):                          # kit evinin kutusunda saçak, basamak ve tente de var
		a += Vector2(0.12, 0.5)
		u -= Vector2(0.12, 0.95)
	var b := Basis(Vector3.UP, deg_to_rad(don))
	var y := -INF
	for t: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		var w := b * Vector3(lerpf(a.x, u.x, t), 0, u.y + 0.3)
		y = maxf(y, h(x + w.x, z + w.z))
	y += float(o.get("dy", 0.02))
	koy(parca, x, z, don, {"y": y, "carp": "ekle"}.merged(o))
	if o.get("temel", true):
		temel(Transform3D(b, Vector3(x, y, z)), a, u)
	return y


## Dikdörtgenin (yerel a–u) dört yanında, tabanın altında kalan boşluğa taş temel yüzü (P16 dip taşı)
func temel(xf: Transform3D, a: Vector2, u: Vector2) -> void:
	if not Bayrak.arsa_acik():
		return
	var m := (a + u) * 0.5
	for k: Array in [[Vector2(m.x, u.y), 0.0, u.x - a.x], [Vector2(u.x, m.y), 90.0, u.y - a.y], [Vector2(m.x, a.y), 180.0, u.x - a.x], [Vector2(a.x, m.y), 270.0, u.y - a.y]]:
		var c := xf * Transform3D(Basis(Vector3.UP, deg_to_rad(k[1])), Vector3(k[0].x, 0, k[0].y))
		var al := 0.0
		for t: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
			var w := c * Vector3(t * float(k[2]), 0, 0.05)
			al = minf(al, h(w.x, w.z) - xf.origin.y)
		if al > -0.06:
			continue
		var bo := -al + 0.12
		var n := maxi(1, roundi(float(k[2]) / 3.1))
		for i in n:
			var q := c * Transform3D(Basis.IDENTITY, Vector3((-0.5 + (i + 0.5) / n) * float(k[2]), -bo, 0.0))
			dizim.append([{"id": semt + "_temel", "semt": semt, "parca": "kiyi_dip31_" + ("a" if (i + n) % 2 == 0 else "b"), "k": 0, "ton": 0.45},
				Transform3D(Basis(q.basis.x * (float(k[2]) / n / 3.1), q.basis.y * (bo / 3.0), q.basis.z), q.origin)])


## Ev sırası: yol çizgisinin bir yanında yan yana. yan: +1 = yürüyüş yönünün solu, −1 = sağı. o: cek (cephenin yola uzaklığı, m) · bosluk [en az, en çok] ·
##   bas, son (çizginin başından ve sonundan pay) · atla [[u0, u1], …] (boş bırakılacak aralık) · en_cok (sayı) · ev'in ötekileri
func sira(P: Array, parcalar: Array, yan: int, o := {}) -> void:
	var L := _uz(P)
	_n += 1
	var kimlik := String(o.get("kimlik", "%s_sira%d" % [semt, _n]))
	var u := float(o.get("bas", 0.0))
	var ara: Array = o.get("bosluk", [0.0, 0.3])
	var son_ad := ""
	var n := 0
	while u < L - float(o.get("son", 0.0)) and n < int(o.get("en_cok", 999)):
		var ad: String = parcalar[r.randi() % parcalar.size()]
		if ad == son_ad and parcalar.size() > 1:
			ad = parcalar[r.randi() % parcalar.size()]
		var e := Kit.ek(ad)
		var ay: Array = e.get("ayak_izi", [])
		var a0 := float(ay[0][0]) if not ay.is_empty() else float(e["alt"][0]) + 0.1
		var a1 := float(ay[0][2]) if not ay.is_empty() else float(e["ust"][0]) - 0.1
		for k in range(1, ay.size()):
			a0 = minf(a0, float(ay[k][0]))
			a1 = maxf(a1, float(ay[k][2]))
		var en := a1 - a0
		if u + en > L - float(o.get("son", 0.0)) + 0.2:
			break
		var atla := false
		for q: Array in o.get("atla", []):
			if u + en > q[0] and u < q[1]:
				u = float(q[1])
				atla = true
		if atla:
			continue
		var p0 := _nokta(P, u)
		var p1 := _nokta(P, u + en)
		var d := (p1 - p0).normalized()
		var nr := Vector2(d.y, -d.x) * float(yan)            # yolun dışına
		var on := float(ay[0][3]) if not ay.is_empty() else float(e["ust"][2]) - 0.95
		var don := rad_to_deg(atan2(-nr.x, -nr.y))
		var bx := Vector2(Basis(Vector3.UP, deg_to_rad(don)).x.x, Basis(Vector3.UP, deg_to_rad(don)).x.z)
		var c := (p0 + p1) * 0.5 + nr * (float(o.get("cek", 1.4)) + on) - bx * (a0 + a1) * 0.5
		ev(ad, c.x, c.y, don, {"kimlik": kimlik}.merged(o.get("ev", {}), true))
		son_ad = ad
		n += 1
		u += en + r.randf_range(float(ara[0]), float(ara[1]))


# ---------------------------------------------------------------- yol, duvar

func _uz(P: Array) -> float:
	var t := 0.0
	for i in P.size() - 1:
		t += (P[i] as Vector2).distance_to(P[i + 1])
	return t


func _nokta(P: Array, u: float) -> Vector2:
	for i in P.size() - 1:
		var s := (P[i] as Vector2).distance_to(P[i + 1])
		if u <= s or i == P.size() - 2:
			return (P[i] as Vector2) + ((P[i + 1] as Vector2) - P[i]).normalized() * u
		u -= s
	return P[-1]


## Sokak döşemesi (5 × 2,5 m karolar; x yol boyunca), arazinin eğimine yatar; dik yerde basamaklı karo. tur: "ara" taş sokak | "toprak" | "avlu" düzgün taş |
##   "basamak" hep basamak. o: serit (1 | 2 | 3; her biri 2,5 m) · dik (basamağa geçilen eğim, 0,17) · seyrek (0–1: karonun atlanma payı, kırık döşeme)
func sokak(P: Array, tur := "ara", o := {}) -> void:
	var L := _uz(P)
	var n := maxi(1, roundi(L / 5.0))
	var serit := int(o.get("serit", 2))
	for i in n:
		var a := _nokta(P, i * L / n)
		var b := _nokta(P, (i + 1) * L / n)
		var boy := a.distance_to(b)
		if boy < 0.5:
			continue
		var fark := h(b.x, b.y) - h(a.x, a.y)
		var dik := absf(fark) / boy > float(o.get("dik", 0.17)) or tur == "basamak"
		if dik and fark < 0.0:                               # basamak +x yönünde çıkar
			var t := a
			a = b
			b = t
			fark = -fark
		var d := (b - a) / boy
		var don := rad_to_deg(atan2(-d.y, d.x))
		var yn := Vector2(-d.y, d.x)
		for s in serit:
			if r.randf() < float(o.get("seyrek", 0.0)):
				continue
			var k := (s - (serit - 1) * 0.5) * 2.5
			var c := (a + b) * 0.5 + yn * k
			var ton := 0.4 + 0.2 * r.randf()
			if dik:
				var p := a + yn * k
				var hs := maxf(0.25, fark / 0.70)
				koy("yol_yokus25_" + ["a", "b", "c"][r.randi() % 3], p.x, p.y, don, {"y": minf(ust(p.x, p.y), ust(a.x, a.y)), "olcek": Vector3(boy / 5.0, minf(hs, 2.2), 1.0), "ton": ton})
				continue
			var ad: String = {"ara": "yol_ara25_", "avlu": "yol_avlu25", "toprak": "yol_toprak25_", "mese": "yol_mese25_"}.get(tur, "yol_ara25_")
			if tur == "mese":
				ad += ["a", "b", "c", "d", "kr1", "kr2"][r.randi() % 6]
			elif ad.ends_with("_"):
				ad += ["a", "b", "c"][r.randi() % 3]
			var ters := s >= serit / 2 and tur == "ara" and serit > 1            # su yolu ortada: iki şerit birbirine döner
			var eg := _egik(c.x, c.y, don + (180.0 if ters else 0.0), boy, 2.5, true)
			var bas: Basis = eg[0]
			var o3 := Vector3(c.x, float(eg[1]), c.y) - bas.x * boy * 0.5
			dizim.append([{"id": "yol", "semt": semt, "parca": ad, "k": 0, "ton": ton}, Transform3D(Basis(bas.x * boy / 5.0, bas.y, bas.z), o3)])


## Semtin var olan sokaklarını (IstSokak) merkez çevresinde döşer; Mese kolu üç şerit geniş caddetaşı alır (ortası taş, kenarı toprak)
func sokaklar(x: float, z: float, yaricap: float, tur := "ara", o := {}) -> int:
	var sk: Object = IstSehir.sokak
	if sk == null or (is_instance_valid(IstMahalleDoku.aktif) and IstMahalleDoku.aktif._semt_yol != null):      # sokağı S1'in SemtYol'u döşedi (profil "zemin")
		return 0
	var m := Vector2(x, z)
	var say := 0
	for s: Dictionary in sk.streets:
		var pl: PackedVector2Array = s["pts"]
		var P: Array = []
		for i in pl.size() - 1:
			var n := maxi(1, ceili(pl[i].distance_to(pl[i + 1]) / 5.0))
			for k in n:
				var q := pl[i].lerp(pl[i + 1], k / float(n))
				if q.distance_to(m) < yaricap:
					P.append(q)
				elif not P.is_empty():
					if P.size() > 1:
						sokak(P, "mese" if s["tur"] == "mese" else tur, {"serit": 1 if float(s["w"]) < 3.6 else (3 if s["tur"] == "mese" else 2)}.merged(o, true))
						say += 1
					P = []
		if P.size() > 1:
			sokak(P, "mese" if s["tur"] == "mese" else tur, {"serit": 1 if float(s["w"]) < 3.6 else (3 if s["tur"] == "mese" else 2)}.merged(o, true))
			say += 1
	return say


## Noktanın r yarıçapında sokak hücresi ortası var mı (devrik parça ve örme göz yolu kesmesin)
func sokakta(q: Vector2, r: float) -> bool:
	var sk: IstSokak = IstSehir.sokak
	if sk == null:
		return false
	var g := IstSokak.G
	for i in range(-ceili(r / g), ceili(r / g) + 1):
		for j in range(-ceili(r / g), ceili(r / g) + 1):
			var m := Vector2(floorf((q.x - sk.x0) / g) + i + 0.5, floorf((q.y - sk.z0) / g) + j + 0.5) * g + Vector2(sk.x0, sk.z0)
			if m.distance_to(q) <= r and sk.cell(m.x, m.y) == 1:
				return true
	return false


## Görünmez katı kutu: bugünkü katıdan taşan yeni gövde için (yalnız --semt-arsa). y: taban kotu, boy: en · yükseklik · derinlik
func kati(kimlik: String, x: float, z: float, don: float, y: float, boy: Vector3) -> void:
	if Bayrak.arsa_acik():
		govde.append({"id": kimlik, "xf": Transform3D(Basis(Vector3.UP, deg_to_rad(don)), Vector3(x, y + boy.y * 0.5, z)), "boy": boy})


## Meydan döşemesi: en × derinlik, düzgün taş karolar; her karo kendi yerinin eğimine yatar. delik: ortada boş yarıçap · yolsuz: sokak hücresini atlar
func meydan(x: float, z: float, en: float, der: float, don := 0.0, o := {}) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(don))
	var nx := maxi(1, roundi(en / 5.0))
	var nz := maxi(1, roundi(der / 2.5))
	for i in nx:
		for j in nz:
			if r.randf() < float(o.get("seyrek", 0.0)):
				continue
			var l := Vector3((i + 0.5) * en / nx - en * 0.5, 0, (j + 0.5) * der / nz - der * 0.5)
			if l.length() < float(o.get("delik", 0.0)):
				continue
			var w := b * l + Vector3(x, 0, z)
			if o.get("yolsuz", false) and not eski and IstSehir.sokak != null and IstSehir.sokak.cell(w.x, w.z) == 1:
				continue
			var eg := _egik(w.x, w.z, don, en / nx, der / nz, true)
			var bs: Basis = eg[0]
			dizim.append([{"id": "meydan", "semt": semt, "parca": String(o.get("parca", "yol_avlu25")), "k": 0, "ton": 0.4 + 0.2 * r.randf()},
				Transform3D(Basis(bs.x * en / nx / 5.0, bs.y, bs.z * der / nz / 2.5), Vector3(w.x, float(eg[1]), w.z) - bs.x * en / nx * 0.5)])
			# dış kenar: karonun eğimine yatan bordür taşı (karo havada durmaz)
			for q: Array in [[i == 0, -1, 0, der / nz], [i == nx - 1, 1, 0, der / nz], [j == 0, 0, -1, en / nx], [j == nz - 1, 0, 1, en / nx]]:
				if not q[0]:
					continue
				var ox := bs.x * float(q[1]) * en / nx * 0.5 + bs.z * float(q[2]) * der / nz * 0.5
				var on := (bs.x * float(q[1]) + bs.z * float(q[2])).normalized()
				var yn := bs.y.cross(on).normalized()
				dizim.append([{"id": "bordur", "semt": semt, "parca": "kiyi_etek31", "k": 0, "ton": 0.3 + 0.4 * r.randf()},
					Transform3D(Basis(yn * (float(q[3]) + 0.12) / 3.1, bs.y, on), Vector3(w.x, float(eg[1]), w.z) + ox - bs.y * 0.27 - on * 0.04)])


## Duvar: dilimler uç uca, her dilim kendi zeminine kademeli oturur. boy: dilimin gerçek boyu (0 = kutudan)
func duvar(P: Array, parcalar: Array, boy := 0.0, o := {}) -> void:
	_n += 1
	var kimlik := String(o.get("kimlik", "%s_duvar%d" % [semt, _n]))
	var e := Kit.ek(parcalar[0])
	if boy <= 0.0:
		var ay: Array = e.get("ayak_izi", [])
		boy = float(ay[0][2]) - float(ay[0][0]) if not ay.is_empty() else float(e["ust"][0]) - float(e["alt"][0]) - 0.3
	for i in P.size() - 1:
		var a: Vector2 = P[i]
		var b: Vector2 = P[i + 1]
		var n := maxi(1, roundi(a.distance_to(b) / boy))
		var s := a.distance_to(b) / n / boy
		var don := rad_to_deg(atan2(-(b - a).y, (b - a).x)) + float(o.get("cevir", 0.0))
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			koy(parcalar[r.randi() % parcalar.size()], p.x, p.y, don, {"olcek": Vector3(s, float(o.get("yuk", 1.0)), 1.0), "carp": "ekle", "otur": "min", "egik": false, "kimlik": kimlik}.merged(o, true))


## Taş-tuğla örgülü çevre duvarı (P16 yüzleri iki yanda, üstte kapak): boy × kal metre; dilimler kademeli oturur. y: taban kotu (yoksa arazi).
## carp: "yok" = eski görünmez duvarın üstüne; "ekle" = yeni duvar
func tas_duvar(P: Array, boy := 2.2, kal := 0.5, o := {}) -> void:
	if o.get("carp", "ekle") == "ekle" and not Bayrak.arsa_acik():
		return
	_n += 1
	var kimlik := String(o.get("kimlik", "%s_duvar%d" % [semt, _n]))
	var son := P.size() - 2
	for i in P.size() - 1:
		var a: Vector2 = P[i]
		var b: Vector2 = P[i + 1]
		# uçlar yarım kalınlık uzar, kırıklarda dış yüzler birleşir: köşede yarık kalmaz
		var u := (b - a).normalized()
		var a0 := a
		a -= u * kal * 0.5 * (1.0 if i == 0 else tan(absf(u.angle_to((a - (P[i - 1] as Vector2)).normalized())) * 0.5))
		b += u * kal * 0.5 * (1.0 if i == son else tan(absf(u.angle_to(((P[i + 2] as Vector2) - b).normalized())) * 0.5))
		var n := maxi(1, roundi(a0.distance_to(P[i + 1]) / 3.1))
		var en := a.distance_to(b) / n
		var don := atan2(-(b - a).y, (b - a).x)
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			var q0 := a.lerp(b, float(k) / n)
			var q1 := a.lerp(b, float(k + 1) / n)
			var ust := maxf(h(q0.x, q0.y), h(q1.x, q1.y)) + boy if not o.has("y") else float(o["y"]) + boy
			var alt := minf(minf(h(q0.x, q0.y), h(q1.x, q1.y)) - 0.15, ust - boy)
			var c := Transform3D(Basis(Vector3.UP, don), Vector3(p.x, alt, p.y))
			var s := Vector3(en / 3.1, (ust - alt) / 3.0, 1.0)
			for y: float in [1.0, -1.0]:
				var f := c * Transform3D(Basis(Vector3.UP, 0.0 if y > 0 else PI), Vector3(0, 0, y * kal * 0.5))
				dizim.append([{"id": "duvar", "semt": semt, "parca": "kiyi_dip31_" + ("a" if r.randf() < 0.5 else "b"), "k": 0, "ton": 0.45}, Transform3D(Basis(f.basis.x * s.x, f.basis.y * s.y, f.basis.z), f.origin)])
			dizim.append([{"id": "duvar", "semt": semt, "parca": "kiyi_ust31", "k": 0, "ton": 0.5}, Transform3D(Basis(c.basis.x * s.x, c.basis.y, c.basis.z * ((kal + 0.16) / 3.1)), Vector3(p.x, ust + 0.02, p.y) + c.basis.z * (kal * 0.5 + 0.08))])
			for uc: float in ([-1.0] if i == 0 and k == 0 else []) + ([1.0] if i == son and k == n - 1 else []):      # duvarın açık ucu: iki köşe taşı
				for yz: float in [1.0, -1.0]:
					var kp := Vector3(p.x, alt, p.y) + c.basis.x * (uc * (en * 0.5 + 0.012)) + c.basis.z * (yz * (kal * 0.5 + 0.012))
					if _koseler.any(func(v: Vector3) -> bool: return Vector2(v.x - kp.x, v.z - kp.z).length() < 0.3):
						continue
					_koseler.append(kp)
					var ters := uc * yz < 0.0
					var kb := c.basis * Basis(Vector3.UP, 0.0 if uc > 0.0 else PI)
					var ks := Vector3(kal if ters else 1.0, s.y, 1.0 if ters else kal)
					if ters:
						kb = c.basis * Basis(Vector3.UP, PI * 0.5 if uc > 0.0 else -PI * 0.5)
					dizim.append([{"id": "duvar", "semt": semt, "parca": "kiyi_kose30_a", "k": 0, "ton": 0.45}, Transform3D(Basis(kb.x * ks.x, kb.y * ks.y, kb.z * ks.z), kp)])
			iz.append(["tas_duvar", PackedVector2Array([q0, q1, q1 + Vector2(0.01, 0.01)]), alt, false])
			if o.get("carp", "ekle") == "ekle":
				var g := {"id": kimlik, "xf": Transform3D(c.basis, Vector3(p.x, (alt + ust) * 0.5, p.y)), "boy": Vector3(en, ust - alt, kal)}
				govde.append(g)


# ---------------------------------------------------------------- bitiş

## Hayvan: oyunun canlı kiti (canli_kit.gd: koyun, keci, at, esek, tavuk, kopek…), durağan duruş; poz "dur" | "otla" | "yat". Çarpışması yok
func hayvan(tur: String, x: float, z: float, don := -1.0, poz := "dur", post := 0) -> void:
	var y := don if don >= 0.0 else zar.randf() * 360.0
	canli.append([tur, poz, post, Transform3D(Basis(Vector3.UP, deg_to_rad(y)), Vector3(x, ust(x, z), z))])


## Sürü: (x, z) çevresinde `adet` hayvan, aynı yöne yakın bakar
func suru(tur: String, x: float, z: float, yaricap: float, adet: int, don := 0.0) -> void:
	for i in adet:
		var a := zar.randf() * TAU
		var r := sqrt(zar.randf()) * yaricap
		hayvan(tur, x + cos(a) * r, z + sin(a) * r, fposmod(don + zar.randf_range(-50.0, 50.0), 360.0), "otla" if zar.randf() < 0.6 else ("yat" if zar.randf() < 0.3 else "dur"), i % 4)


func _canlilar(ebeveyn: Node3D) -> void:
	var g := {}
	for q: Array in canli:
		var o3: Vector3 = (q[3] as Transform3D).origin
		var k := "%s|%s|%d|%d|%d" % [q[0], q[1], q[2], floori(o3.x / 16.0), floori(o3.z / 16.0)]
		if not g.has(k):
			g[k] = []
		(g[k] as Array).append(q[3])
	for k: String in g:
		var a := k.split("|")
		var renk: Array = Canli.tanim(a[0]).get("post", [])
		var o := {"poz": a[1]}
		if not renk.is_empty():
			o["renk"] = renk[int(a[2]) % renk.size()]
		for l in 2:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = Canli.mesh(a[0], l, o)
			mm.instance_count = (g[k] as Array).size()
			for i in mm.instance_count:
				mm.set_instance_transform(i, taban * (g[k][i] as Transform3D) if eski else g[k][i])
			var mi := MultiMeshInstance3D.new()
			mi.name = "Canli_%s_%d" % [a[0], l]
			mi.multimesh = mm
			mi.material_override = Canli.mat()
			mi.visibility_range_begin = 0.0 if l == 0 else 22.0
			mi.visibility_range_end = 22.0 if l == 0 else 90.0
			ebeveyn.add_child(mi)


func bitir(ebeveyn: Node3D) -> void:
	# parçaları düzgün ölçeklenmemiş kayıtların çarpışması da ölçekli xf'ten doğar: Kur._carp tek ölçek bilir, x ölçeği verilir
	if eski:
		for q: Array in dizim:
			q[1] = taban * (q[1] as Transform3D)
		for g: Dictionary in govde:
			g["xf"] = taban * (g["xf"] as Transform3D)
	Kur.diz(ebeveyn, dizim)
	_canlilar(ebeveyn)
	for g: Dictionary in govde:
		var b := StaticBody3D.new()
		b.name = ("Carp_" + String(g["id"])).validate_node_name()
		b.transform = g["xf"]
		b.set_meta("semt_carp", g["id"])
		if g.get("su", false):
			b.set_meta("su", true)
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		(cs.shape as BoxShape3D).size = g["boy"]
		b.add_child(cs)
		ebeveyn.add_child(b)
	var kati := 0
	var suda := 0
	for q: Array in iz:
		kati += int(q[3])
	print("S2DIZ %s parca=%d kati=%d ms=%d" % [semt, dizim.size(), kati, Time.get_ticks_msec() - _t0])
	var yol := OS.get_environment("S2_DOK")
	if yol != "":
		var f := FileAccess.open(yol.path_join(semt.validate_filename() + ".json"), FileAccess.WRITE)
		f.store_string(JSON.stringify(iz.map(func(q: Array) -> Array: return [q[0], Array(q[1]).map(func(v: Vector2) -> Array: return [snappedf(v.x, 0.01), snappedf(v.y, 0.01)]), snappedf(q[2], 0.01), q[3]])))
