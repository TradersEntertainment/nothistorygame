extends RefCounted
## KAT EŞİTLEME (ortak parça): başın çevresindeki ince kumaşın (miğferin zincir örgüsü, başlık eteği, atkı) iç yüzü dış yüzüyle aynı oynar.
## Kök: iki yüz arasında ~1 cm var ama otomatik iskeletleme onlara ayrı ağırlık vermişti (iç yüzde fazladan üst kol payı). Kol yana inince
## iç yüz dışarı çıkıyor, örgünün yanında koyu bir boşluk (içeriden görünen astar ve sakal) açılıyordu: Bölüm 0 ok yağmurunda yakın er.
## Kullanım: `uygula(arr, bag, bpv)`; arr yüzey dizileri, bag bağ sırası → kemik adı. Köşe yeri, doku ve üçgen değişmez, yalnız ağırlık.

const SURUM := 2                 # kural değişince artır: disk önbelleğindeki eski ağ okunmaz
const KALIN := 0.03              # kumaşın en çok kalınlığı (ağ birimi; kişinin boyu ~0,95)
const BAS_PAY := 0.02            # köşenin en az baş ve boyun payı (altındaki köşe bu işin dışında)
const YUZ_PAY := 0.05            # yüz kemiği payı bunu aşan köşe (dudak, çene, göz) dokunulmaz
const KARSI := -0.3              # iki yüzün normalleri en az bu kadar ters bakar (kosinüs)
const BUYUT := 200.0             # kesişim hesabı büyütülmüş yerde yapılır (motorun 1e-5 eşiği santimlik üçgeni "paralel" sayıp atlıyordu)
const BAS := ["Head", "Neck"]
const YUZ := ["Jaw", "Agiz", "Goz", "Kas", "Dudak", "Dil", "Eye", "Kapak"]


static func acik() -> bool:
	return not OS.has_environment("GDERI_KAT0")


## Ağ önbelleği anahtarına eklenir
static func imza() -> String:
	return "|kat%d" % SURUM if acik() else ""


static func _tur(ad: String) -> int:
	for b: String in BAS:
		if ad.begins_with(b):
			return 1
	for y: String in YUZ:
		if ad.begins_with(y) or ad.substr(2).begins_with(y):
			return 2
	return 0


## Döner: ağırlığı değişen köşe sayısı
static func uygula(arr: Array, bag: PackedStringArray, bpv: int) -> int:
	if not acik() or bpv < 1 or not (arr[Mesh.ARRAY_INDEX] is PackedInt32Array):
		return 0
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var tur := PackedInt32Array()
	for b in bag:
		tur.append(_tur(b))
	var kafa := bag.find("Head")
	var bas := PackedFloat32Array()
	bas.resize(v.size())
	var aday := PackedInt32Array()
	var orta := Vector3.ZERO
	var orta_t := 0.0
	for k in v.size():
		var h := 0.0
		var y := 0.0
		for j in bpv:
			var b := bo[k * bpv + j]
			var w := we[k * bpv + j]
			if tur[b] == 1:
				h += w
				if b == kafa:
					orta += v[k] * w
					orta_t += w
			elif tur[b] == 2:
				y += w
		bas[k] = h
		if h > BAS_PAY and y < YUZ_PAY:
			aday.append(k)
	if aday.is_empty() or orta_t <= 0.0:
		return 0
	orta /= orta_t
	# Bölgenin üçgenleri ve aynı yerdeki köşelerin ortak normali (doku dikişinde köşe çifttir)
	var yuzler := PackedVector3Array()
	var ucg := PackedInt32Array()
	var nrm := {}
	for t in ix.size() / 3:
		var a := ix[t * 3]
		var b := ix[t * 3 + 1]
		var c := ix[t * 3 + 2]
		if bas[a] <= 0.0 and bas[b] <= 0.0 and bas[c] <= 0.0:
			continue
		var n := (v[c] - v[a]).cross(v[b] - v[a])       # Godot'ta ön yüz saat yönünde: dışarı bakan normal
		if n.length_squared() < 1e-20:
			continue
		yuzler.append_array(PackedVector3Array([v[a], v[b], v[c]]))
		ucg.append(t)
		for k: int in [a, b, c]:
			nrm[v[k]] = (nrm.get(v[k], Vector3.ZERO) as Vector3) + n
	var goz := _gozler(yuzler)
	var yeni := {}                    # köşe yeri → [kemikler, paylar] ya da null
	var kac := 0
	for k in aday:
		var p := v[k]
		if not yeni.has(p):
			yeni[p] = null
			var n: Vector3 = (nrm.get(p, Vector3.ZERO) as Vector3).normalized()
			# Dış yüz (başın ekseninden dışarı bakan) kaynaktır, yerinde kalır
			if n == Vector3.ZERO or n.dot(Vector3(p.x - orta.x, 0.0, p.z - orta.z)) >= 0.0:
				continue
			var i := _karsi(goz, yuzler, p, n)
			if i < 0:
				continue
			var t := ucg[i]
			var s := Geometry3D.get_triangle_barycentric_coords(_son, yuzler[i * 3], yuzler[i * 3 + 1], yuzler[i * 3 + 2])
			yeni[p] = _karis(bo, we, bpv, [ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]], s)
		var y: Variant = yeni[p]
		if y == null:
			continue
		for j in bpv:
			bo[k * bpv + j] = y[0][j]
			we[k * bpv + j] = y[1][j]
		kac += 1
	arr[Mesh.ARRAY_BONES] = bo
	arr[Mesh.ARRAY_WEIGHTS] = we
	return kac


## Üçgenler KALIN kenarlı gözlere dağıtılır: ışın yalnız geçtiği gözlerdeki üçgenlere bakar
static func _gozler(yuzler: PackedVector3Array) -> Dictionary:
	var goz := {}
	for i in yuzler.size() / 3:
		var a := yuzler[i * 3]
		var b := yuzler[i * 3 + 1]
		var c := yuzler[i * 3 + 2]
		var g0 := Vector3i((a.min(b).min(c) / KALIN).floor())
		var g1 := Vector3i((a.max(b).max(c) / KALIN).floor())
		for x in range(g0.x, g1.x + 1):
			for y in range(g0.y, g1.y + 1):
				for z in range(g0.z, g1.z + 1):
					(goz.get_or_add(Vector3i(x, y, z), []) as Array).append(i)
	return goz


static var _son := Vector3.ZERO      # _karsi'nin bulduğu nokta

## p'den kumaşın içine (−n) giderken KALIN içinde değdiği en yakın ters bakan üçgen; yoksa -1
static func _karsi(goz: Dictionary, yuzler: PackedVector3Array, p: Vector3, n: Vector3) -> int:
	var bas_n := p - n * 1e-5
	var bit := p - n * KALIN
	var g0 := Vector3i((bas_n.min(bit) / KALIN).floor())
	var g1 := Vector3i((bas_n.max(bit) / KALIN).floor())
	var en := KALIN * KALIN
	var bul := -1
	var bakilan := {}
	for x in range(g0.x, g1.x + 1):
		for y in range(g0.y, g1.y + 1):
			for z in range(g0.z, g1.z + 1):
				for i: int in goz.get(Vector3i(x, y, z), []):
					if bakilan.has(i):
						continue
					bakilan[i] = true
					var a := yuzler[i * 3]
					var b := yuzler[i * 3 + 1]
					var c := yuzler[i * 3 + 2]
					if (c - a).cross(b - a).normalized().dot(n) >= KARSI:
						continue
					var r: Variant = Geometry3D.segment_intersects_triangle(bas_n * BUYUT, bit * BUYUT, a * BUYUT, b * BUYUT, c * BUYUT)
					if r != null and p.distance_squared_to((r as Vector3) / BUYUT) < en:
						_son = (r as Vector3) / BUYUT
						en = p.distance_squared_to(_son)
						bul = i
	return bul


## Üç köşenin ağırlıkları s oranında karışır, en büyük bpv pay kalır
static func _karis(bo: PackedInt32Array, we: PackedFloat32Array, bpv: int, uc: Array, s: Vector3) -> Array:
	var w := {}
	for q in 3:
		for j in bpv:
			var x := we[int(uc[q]) * bpv + j] * maxf(s[q], 0.0)
			if x > 0.0:
				var b := bo[int(uc[q]) * bpv + j]
				w[b] = float(w.get(b, 0.0)) + x
	var sira := w.keys()
	sira.sort_custom(func(a, b): return float(w[a]) > float(w[b]))
	var top := 0.0
	for j in mini(bpv, sira.size()):
		top += float(w[sira[j]])
	var kb := PackedInt32Array()
	var kw := PackedFloat32Array()
	for j in bpv:
		var var_ := j < sira.size() and top > 0.0
		kb.append(int(sira[j]) if var_ else 0)
		kw.append(float(w[sira[j]]) / top if var_ else 0.0)
	return [kb, kw]
