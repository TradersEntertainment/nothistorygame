extends RefCounted
## KALABALIK DÜZENİ: ayakta boş duran kopyalara iş dağıtır. Yan yana iki kişi birbirine döner ve sırayla konuşur, biri ufka ya da göğe
## bakar, biri mızrağına yaslanır. Herkes aynı yere bakıp dimdik durmaz (sahibi: "etrafıyla sohbet etmeli ya da gökyüzünü izlemeli").
## Kurulum: Crowd.place bunu kendisi çağırır. Tören safı, nöbet ve hücum düzeni: Crowd.place(parent, kisiler, true, false, null, "saf")
## ya da kişi tanımında "duzen": "saf" → yön değişmez, yalnız küçük ağırlık kaydırma. Varsayılan "serbest". KALABALIKSOHBET0=1: kapalı.
##
## Yön kopyanın kendi dönüşümüne yazılır: donuk ağ, uzak siluet ve canlı figür (kalabalik_canli.gd) aynı yöne bakar, geçişte kimse dönmez.
## Seçim kişinin yerinden çıkar: aynı bölümde hep aynı kişiler konuşur.

enum { DUR, KONUS_R, KONUS_L, UFUK, YASLA }      # KONUS_R/L: konuştuğu kişi kendi sağında / solunda

static var ACIK := not OS.has_environment("KALABALIKSOHBET0")

const CIFT_EN := 2.3         # m: konuşan iki kişinin en büyük arası
const CIFT_ARA := 3.1        # m: iki çiftin arası (1,6 m aralıklı bölükte 5-6 kişiden bir çift)
const BAS := 1.15            # rad: klipte başın ve gövdenin birlikte yana dönüşü (0,95 + 0,2)
const DONUS := Vector2(0.24, 0.5)      # rad: kopyanın dönüşü; klibin 0,2'siyle gövde 25-40° döner
const UFUK_PAY := 28         # % : çift olmayanlardan
const YASLA_PAY := 28


## kisiler: [[Transform3D, tanım], …] → [[Transform3D, tanım, iş, çift no], …] (verilen dizi değişmez)
static func dagit(kisiler: Array, duzen := "") -> Array:
	var out: Array = []
	var uy := PackedInt32Array()      # iş alabilecek kişiler
	for i in kisiler.size():
		var sp: Dictionary = kisiler[i][1]
		out.append([kisiler[i][0], sp, DUR, 0])
		if ACIK and str(sp.get("pose", "")) == "" and str(sp.get("duzen", duzen)) != "saf" and not str(sp.get("arm", "")).begins_with("tool:") \
				and (kisiler[i][0] as Transform3D).basis.y.normalized().y > 0.999:
			uy.append(i)
	if uy.is_empty():
		return out
	var tohum := PackedInt32Array()
	tohum.resize(kisiler.size())
	var yer := PackedVector3Array()
	yer.resize(kisiler.size())
	var yon := PackedFloat32Array()
	yon.resize(kisiler.size())
	var goz := {}      # 2,5 m'lik kare → kişiler
	var sira: Array = []
	for i in uy:
		var xf: Transform3D = kisiler[i][0]
		var o := xf.origin
		yer[i] = o
		yon[i] = atan2(xf.basis.z.x, xf.basis.z.z)
		tohum[i] = absi(hash(o.snapped(Vector3.ONE * 0.05))) % 1000003
		sira.append([tohum[i], i])
		(goz.get_or_add(Vector2i(floori(o.x / 2.5), floori(o.z / 2.5)), []) as Array).append(i)
	sira.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var ciftler := {}      # 3,1 m'lik kare → çiftlerin ortası
	for z: Array in sira:
		var i: int = z[1]
		if out[i][2] != DUR:
			continue
		var a := yer[i]
		if not _bos(ciftler, Vector2(a.x, a.z), CIFT_ARA - CIFT_EN * 0.5):      # ortaları nasılsa yakın düşer
			continue
		var j := _es(kisiler, out, goz, i, yer, yon)
		if j < 0:
			continue
		var b := yer[j]
		var orta := Vector2(a.x + b.x, a.z + b.z) * 0.5
		if not _bos(ciftler, orta, CIFT_ARA):
			continue
		(ciftler.get_or_add(Vector2i((orta / CIFT_ARA).floor()), []) as Array).append(orta)
		var no: int = tohum[i] + 1
		_dondur(out, i, b, no)
		_dondur(out, j, a, no)
	for i in uy:
		if out[i][2] != DUR:
			continue
		var h: int = tohum[i] / 7 % 100
		var yan := (float(tohum[i] / 701 % 200) / 100.0 - 1.0)
		if h < UFUK_PAY:
			out[i][2] = UFUK
			_cevir(out, i, yan * 0.55)
		elif h < UFUK_PAY + YASLA_PAY and str((out[i][1] as Dictionary).get("arm", "")).begins_with("spear"):
			out[i][2] = YASLA
			_cevir(out, i, yan * 0.25)
	return out


static func _bos(ciftler: Dictionary, o: Vector2, ara: float) -> bool:
	var k := Vector2i((o / CIFT_ARA).floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			for p: Vector2 in ciftler.get(k + Vector2i(x, y), []):
				if p.distance_squared_to(o) < ara * ara:
					return false
	return true


## i'nin yanında, aynı yöne bakan, boştaki en yakın kişi
static func _es(kisiler: Array, out: Array, goz: Dictionary, i: int, yer: PackedVector3Array, yon: PackedFloat32Array) -> int:
	var p := yer[i]
	var k := Vector2i(floori(p.x / 2.5), floori(p.z / 2.5))
	var en := CIFT_EN
	var es := -1
	var mizrakli := str(kisiler[i][1].get("arm", "")).begins_with("spear")
	for x in range(-1, 2):
		for y in range(-1, 2):
			for j: int in goz.get(k + Vector2i(x, y), []):
				var u := yer[j] - p
				var d := Vector2(u.x, u.z).length()
				if d >= en or d < 0.75 or absf(u.y) > 0.4 or out[j][2] != DUR:
					continue
				if mizrakli and str(kisiler[j][1].get("arm", "")).begins_with("spear"):
					continue      # mızraklı yalnız dinler (kalabalik_canli.gd): karşısında eli boş biri olsun
				var bak := atan2(u.x, u.z)
				var ai := angle_difference(yon[i], bak)
				var aj := angle_difference(yon[j], bak + PI)
				if ai * aj < 0.0 and absf(ai) > 0.95 and absf(ai) < 2.1 and absf(aj) > 0.95 and absf(aj) < 2.1 and kisiler[j][1].get("side", "O") == kisiler[i][1].get("side", "O"):
					en = d
					es = j
	return es


## Kişinin önünden hedefe açı (rad); eksi: sağında
static func _aci(xf: Transform3D, hedef: Vector3) -> float:
	var z := xf.basis.z
	return angle_difference(atan2(z.x, z.z), atan2(hedef.x - xf.origin.x, hedef.z - xf.origin.z))


static func _dondur(out: Array, i: int, hedef: Vector3, no: int) -> void:
	var a := _aci(out[i][0], hedef)
	out[i][2] = KONUS_R if a < 0.0 else KONUS_L
	out[i][3] = no
	_cevir(out, i, signf(a) * clampf(absf(a) - BAS, DONUS.x, DONUS.y))


static func _cevir(out: Array, i: int, a: float) -> void:
	var x: Transform3D = out[i][0]
	out[i][0] = Transform3D(Basis(Vector3.UP, a) * x.basis, x.origin)
