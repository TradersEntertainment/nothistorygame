extends RefCounted
## BİRLİK ALANI: askerlerin yürüdüğü yerin haritası (yükseklik + kapalı hücre), akış alanı ve görüş hattı.
##   var a := Alan.duz(Rect2(-60, -60, 120, 120))                 # engelsiz düz alan (deneme)
##   var a := Alan.oku(dugum, Rect2(...), [Vector3, ...])         # sahnedeki çarpışmadan (başlangıç yerlerinden yayılarak)
## Ayar: HUCRE (m), BASAMAK (iki komşu hücre arası en çok yükseklik farkı), MASKE (zemin ve engel katmanı).
## Yayılarak okunduğu için kapı kemerinin altı açık, surun üstü ve evin içi kapalı çıkar. Saf veri: iş parçacığından okunur.

const HUCRE := 1.5
const BASAMAK := 0.85
const MASKE := 1
const BOY_ALT := 0.6         # engel sayılmak için yerden yükseklik aralığı (m)
const BOY_UST := 1.7
const EN_COK := 260          # bir kenarda en çok hücre

var koken := Vector2.ZERO
var en := 1
var boy := 1
var yuk := PackedFloat32Array()
var acik := PackedByteArray()      # 1: yürünür
var engelli := false               # hiç kapalı hücre var mı (yoksa yol aranmaz)


static func duz(r: Rect2, y := 0.0) -> RefCounted:
	var a = new()
	a._boyutla(r)
	a.yuk.fill(y)
	a.acik.fill(1)
	return a


func _boyutla(r: Rect2) -> void:
	koken = r.position
	en = clampi(ceili(r.size.x / HUCRE), 4, EN_COK)
	boy = clampi(ceili(r.size.y / HUCRE), 4, EN_COK)
	yuk.resize(en * boy)
	acik.resize(en * boy)


func kutu() -> Rect2:
	return Rect2(koken, Vector2(en, boy) * HUCRE)


func hucre(p: Vector2) -> int:
	return clampi(int((p.y - koken.y) / HUCRE), 0, boy - 1) * en + clampi(int((p.x - koken.x) / HUCRE), 0, en - 1)


func orta(h: int) -> Vector2:
	return koken + Vector2(float(h % en) + 0.5, float(h / en) + 0.5) * HUCRE


func gecilir(p: Vector2) -> bool:
	var x := (p.x - koken.x) / HUCRE
	var z := (p.y - koken.y) / HUCRE
	if x < 0.0 or z < 0.0 or x >= en or z >= boy:
		return false
	return acik[int(z) * en + int(x)] == 1


## Zemin yüksekliği: dört hücre ortasının ara değeri (kapalı komşu sayılmaz)
func yukseklik(p: Vector2) -> float:
	var fx := (p.x - koken.x) / HUCRE - 0.5
	var fz := (p.y - koken.y) / HUCRE - 0.5
	var x0 := floori(fx)
	var z0 := floori(fz)
	var tx := fx - x0
	var tz := fz - z0
	var top := 0.0
	var ag := 0.0
	for k in 4:
		var x := clampi(x0 + (k & 1), 0, en - 1)
		var z := clampi(z0 + (k >> 1), 0, boy - 1)
		var w := (tx if k & 1 else 1.0 - tx) * (tz if k >> 1 else 1.0 - tz)
		var h := z * en + x
		if acik[h] == 1 and w > 0.0:
			top += yuk[h] * w
			ag += w
	return top / ag if ag > 0.0 else yuk[hucre(p)]


## a'dan b'ye düz yürünebilir mi (pay: birliğin yarı eni; iki kenar da bakılır)
func acik_hat(a: Vector2, b: Vector2, pay := 0.0) -> bool:
	if not engelli:
		return true
	var d := b - a
	var u := d.length()
	if u < 0.01:
		return true
	var y := Vector2(-d.y, d.x) / u
	for k in (3 if pay > 0.4 else 1):
		var o := a + y * pay * float([0, -1, 1][k])
		var adim := ceili(u / (HUCRE * 0.6))
		for s in range(1, adim + 1):
			if not gecilir(o + d * (float(s) / float(adim))):
				return false
	return true


## Göz hizasından görüş: aradaki kapalı hücre insan boyundan yüksekse kapar (kavisli atış surun üstünden geçer)
func gorur(a: Vector2, b: Vector2) -> bool:
	return acik_hat(a, b)


## En yakın yürünür nokta
func yakin_acik(p: Vector2, en_cok := 12) -> Vector2:
	if gecilir(p):
		return p
	var cx := clampi(int((p.x - koken.x) / HUCRE), 0, en - 1)
	var cz := clampi(int((p.y - koken.y) / HUCRE), 0, boy - 1)
	for r in range(1, en_cok + 1):
		var iyi := -1
		var u := INF
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r or cx + dx < 0 or cz + dz < 0 or cx + dx >= en or cz + dz >= boy:
					continue
				var h := (cz + dz) * en + cx + dx
				if acik[h] == 1:
					var q := orta(h).distance_squared_to(p)
					if q < u:
						u = q
						iyi = h
		if iyi >= 0:
			return orta(iyi)
	return p


## Akış alanı: hedefe olan yol uzunluğu (hücre başına; ulaşılamayan INF). kaynak: hepsine ulaşınca durur
func akis(hedef: Vector2, kaynak: PackedVector2Array) -> PackedFloat32Array:
	var u := PackedFloat32Array()
	u.resize(en * boy)
	u.fill(INF)
	var bekle := {}
	for p in kaynak:
		bekle[hucre(p)] = true
	var h0 := hucre(yakin_acik(hedef))
	u[h0] = 0.0
	# Kova sırası (0,5 adım): öncelikli kuyruk yerine; komşu maliyeti 1 ve 1,414
	var kova: Array[PackedInt32Array] = [PackedInt32Array([h0])]
	var k := 0
	var artik := -1
	while k < kova.size():
		var liste := kova[k]
		var i := 0
		while i < liste.size():
			var h := liste[i]
			i += 1
			if int(u[h] * 2.0) != k:
				continue
			bekle.erase(h)
			var x := h % en
			var z := h / en
			for dz in range(-1, 2):
				var z2 := z + dz
				if z2 < 0 or z2 >= boy:
					continue
				for dx in range(-1, 2):
					var x2 := x + dx
					if (dx == 0 and dz == 0) or x2 < 0 or x2 >= en:
						continue
					var h2 := z2 * en + x2
					if acik[h2] == 0:
						continue
					if dx != 0 and dz != 0 and (acik[z * en + x2] == 0 or acik[z2 * en + x] == 0):
						continue
					var m := u[h] + (1.414 if dx != 0 and dz != 0 else 1.0)
					if m < u[h2] - 0.001:
						u[h2] = m
						var kv := int(m * 2.0)
						while kova.size() <= kv:
							kova.append(PackedInt32Array())
						if kv == k:
							liste.append(h2)
						else:
							kova[kv].append(h2)
		kova[k] = PackedInt32Array()
		k += 1
		if bekle.is_empty() and artik < 0:
			artik = k + 16      # kaynakların çevresi de dolsun (yanlara taşan asker yönünü bulsun)
		if artik >= 0 and k > artik:
			break
	return u


## Akış alanında bir sonraki yön (birim); INF bölgesinde sıfır
func akis_yonu(u: PackedFloat32Array, p: Vector2) -> Vector2:
	var h := hucre(p)
	var x := h % en
	var z := h / en
	var iyi := u[h]
	var y := Vector2.ZERO
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var x2 := x + dx
			var z2 := z + dz
			if (dx == 0 and dz == 0) or x2 < 0 or z2 < 0 or x2 >= en or z2 >= boy:
				continue
			var h2 := z2 * en + x2
			if acik[h2] == 0 or u[h2] >= iyi:
				continue
			if dx != 0 and dz != 0 and (acik[z * en + x2] == 0 or acik[z2 * en + x] == 0):
				continue
			iyi = u[h2]
			y = orta(h2) - p
	return y.normalized()


# ------------------------------------------------------------------ sahneden okuma

## Sahnedeki çarpışmadan okur (ana iş parçacığı). baslar: birliklerin (ve oyuncunun) dünya yerleri; buralardan yayılır.
static func oku(dugum: Node3D, r: Rect2, baslar: Array) -> RefCounted:
	var a = new()
	a._boyutla(r)
	a.acik.fill(0)
	var uzay := dugum.get_world_3d().direct_space_state
	var isin := PhysicsRayQueryParameters3D.new()
	isin.collision_mask = MASKE
	var kutu_s := BoxShape3D.new()
	kutu_s.size = Vector3(HUCRE * 0.8, BOY_UST - BOY_ALT, HUCRE * 0.8)
	var sk := PhysicsShapeQueryParameters3D.new()
	sk.shape = kutu_s
	sk.collision_mask = MASKE
	var gorulen := PackedByteArray()
	gorulen.resize(a.en * a.boy)
	var kuyruk := PackedInt32Array()
	for p: Vector3 in baslar:
		var h: int = a.hucre(Vector2(p.x, p.z))
		if gorulen[h] == 0:
			var y := _zemin(uzay, isin, a.orta(h), p.y + 1.2, 6.0)
			if not is_nan(y):
				gorulen[h] = 1
				a.yuk[h] = y
				a.acik[h] = 1
				kuyruk.append(h)
	var i := 0
	while i < kuyruk.size():
		var h := kuyruk[i]
		i += 1
		var x: int = h % a.en
		var z: int = h / a.en
		for k in 4:
			var x2: int = x + [1, -1, 0, 0][k]
			var z2: int = z + [0, 0, 1, -1][k]
			if x2 < 0 or z2 < 0 or x2 >= a.en or z2 >= a.boy:
				continue
			var h2: int = z2 * a.en + x2
			if gorulen[h2] == 1:
				continue
			var o: Vector2 = a.orta(h2)
			var y := _zemin(uzay, isin, o, a.yuk[h] + 1.9, 4.2)
			if is_nan(y) or absf(y - a.yuk[h]) > BASAMAK:
				continue      # başka komşudan girilebilir: görülmüş sayılmaz
			gorulen[h2] = 1
			a.yuk[h2] = y
			sk.transform = Transform3D(Basis.IDENTITY, Vector3(o.x, y + (BOY_ALT + BOY_UST) * 0.5, o.y))
			var dolu := false
			for c in uzay.intersect_shape(sk, 4):
				if c["collider"] is StaticBody3D:
					dolu = true
					break
			if dolu:
				continue
			a.acik[h2] = 1
			kuyruk.append(h2)
	a.engelli = a.acik.count(0) > 0
	return a


static func _zemin(uzay: PhysicsDirectSpaceState3D, isin: PhysicsRayQueryParameters3D, o: Vector2, ust: float, derin: float) -> float:
	isin.from = Vector3(o.x, ust, o.y)
	isin.to = Vector3(o.x, ust - derin, o.y)
	var c := uzay.intersect_ray(isin)
	while not c.is_empty() and not (c["collider"] is StaticBody3D):
		isin.from = (c["position"] as Vector3) - Vector3(0, 0.02, 0)
		if isin.from.y <= isin.to.y:
			return NAN
		c = uzay.intersect_ray(isin)
	return NAN if c.is_empty() else (c["position"] as Vector3).y
