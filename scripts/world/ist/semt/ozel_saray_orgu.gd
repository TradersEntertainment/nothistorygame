extends RefCounted
## SEMT saray mahallesi (hub), ev uydurucu (yazan S1 kol B-a).
## Kitin sıra evleri (P4 ev_*_sira) 7–10 m derin parsele göre modellendi; hub'ın gövdeleri 5 × 5,5 m. Bütün evi tek katsayıyla
## ezmek pencereyi, söveyi ve taşı da ezer: burada ağ parça parça taşınır. Ön yüzün kabartması (söve, kepenk, konsol) olduğu gibi
## kalır, yalnız evin derinliği orta yerden kısalır; kat hizası, saçak ve mahya eski çarpışmanın hizasına oturur (6b'de damda
## yürünür). Kitin malzemesi, üç kademesi ve gölge gövdesi aynen kullanılır; yeni doku ve dosya yok.
##   uydur("ev_55_sira", {"en": 5.5, "zon": 2.5, "cik": 0.7, "zar": -2.5, "kat": 3.0, "h": 6.6, "mahya": 1.8}) -> "s1a_…" (SemtKit adı)
## SemtKur ozel_* dosyalarını kendisi çağırır; bu dosyanın dizeceği bir şey yok (kur boş).

const SEMT := "Saray mahallesi"
const BOLUM := ["-"]
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")

## Kaynak ölçüleri (m): zg zemin kat yüzü, zu üst kat yüzü, zb arka yüz, ye duvar hizasında dam yüzü, on/ar saçak ucu, r mahya
const EV := {
	"ev_44_sira": {"hw": 2.5, "zg": 5.0, "zu": 5.7, "zb": -5.0, "on": 6.22, "ar": -5.53},
	"ev_55_sira": {"hw": 2.5, "zg": 3.5, "zu": 4.2, "zb": -3.5, "on": 4.73, "ar": -4.04},
	"ev_56_sira": {"hw": 2.5, "zg": 3.5, "zu": 4.2, "zb": -3.5, "on": 4.73, "ar": -4.04},
	"ev_31_dukkan": {"hw": 3.0, "zg": 4.5, "zu": 5.2, "zb": -4.5, "on": 5.72, "ar": -5.03},
	"ev_32_dukkan": {"hw": 3.0, "zg": 4.5, "zu": 5.2, "zb": -4.5, "on": 5.72, "ar": -5.03},
}
const YE := 5.88                     # dam yüzünün duvar hizasındaki yüksekliği (beş evde de)
const YR := 7.50                     # mahya
const ZR := 0.35
const YC := 2.80                     # çıkmanın altı
const KAT := 2.75                    # eklenen katın boyu
const KABUK := 0.46                  # dam kabuğu: saçak tahtası, mertek ucu, kiremit birlikte kayar

static var _adlar := {}


static func kur(_k: Node3D, _bolum: String) -> void:
	pass


## Uydurulmuş evi SemtKit'e kendi adıyla yazar ve adını döndürür: SemtKur.diz onu öbür parçalar gibi dizer (kademe, hücre, çarpışmasız).
static func uydur(ad: String, h: Dictionary) -> String:
	var yeni := "s1a_%s_%s" % [ad, str(h.values()).md5_text().left(8)]
	if _adlar.has(yeni):
		return yeni
	Kit.surum()
	if not Kit.var_mi(ad):
		return ""
	_adlar[yeni] = true
	var uc := {}
	for k: int in Kit.kademeler(ad):
		h["_k"] = k
		var m := _ag(Kit.ag(ad, k), ad, h)
		Kit._ag["s1a/%s|%d" % [yeni, k]] = m
		uc["k%d" % k] = m.surface_get_array_index_len(0) / 3
	h.erase("_k")
	var g := Kit.golge(ad)
	if g != null:
		Kit._ag["s1a/%s|g" % yeni] = _ag(g, ad, h)
	var o := float(h["en"]) * 0.5
	Kit._dizin[yeni] = ["s1a", {"ad": yeni, "aile": "ist3d", "malzeme": "kit", "dosya": {}, "ucgen": uc, "kademe_m": h.get("kademe", [25.0, 110.0, 430.0]),
		"ek": {"alt": [-o, 0.0, float(h["zar"]) - 0.4], "ust": [o, float(h["h"]) + float(h["mahya"]), float(h["zon"]) + float(h["cik"]) + 0.5]}}]
	return yeni


## Parçanın dışta kalan bir kanadını bırakır: üç köşesi de k kutusunun içinde kalan üçgenler düşer. Kademeler ve gölge aynı kesilir
static func kirp(ad: String, kutular: Array) -> String:
	var yeni := "s1a_%s_k%s" % [ad, str(kutular).md5_text().left(6)]
	if _adlar.has(yeni):
		return yeni
	if not Kit.var_mi(ad):
		return ""
	_adlar[yeni] = true
	var kes := func(m: Mesh) -> ArrayMesh:
		var y := ArrayMesh.new()
		for s in m.get_surface_count():              # P12'nin yapıları çok yüzeylidir (duvar, dam, kubbe, pencere ayrı malzeme)
			var a := m.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var o := PackedInt32Array()
			for t in range(0, ix.size(), 3):
				var at := false
				for k: AABB in kutular:
					at = at or (k.has_point(v[ix[t]]) and k.has_point(v[ix[t + 1]]) and k.has_point(v[ix[t + 2]]))
				if not at:
					o.append_array(PackedInt32Array([ix[t], ix[t + 1], ix[t + 2]]))
			if o.is_empty():
				continue
			a[Mesh.ARRAY_INDEX] = o
			_yaz(a, m.surface_get_material(s), y)
		return y
	var uc := {}
	for n: int in Kit.kademeler(ad):
		var m: ArrayMesh = kes.call(Kit.ag(ad, n))
		Kit._ag["s1a/%s|%d" % [yeni, n]] = m
		var t := 0
		for s in m.get_surface_count():
			t += m.surface_get_array_index_len(s) / 3
		uc["k%d" % n] = t
	if Kit.golge(ad) != null:
		Kit._ag["s1a/%s|g" % yeni] = kes.call(Kit.golge(ad))
	var kay: Dictionary = (Kit._dizin[ad][1] as Dictionary).duplicate()
	kay["ad"] = yeni
	kay["dosya"] = {}
	kay["ucgen"] = uc
	Kit._dizin[yeni] = ["s1a", kay]
	return yeni


## Sekizgen çeşme (P15 su_cesme_c: yarıçap 1,15, kenar 0,64, kozalak 1,47) eski havuzun ölçüsüne: r yarıçap, kenar ve tepe metre
static func cesme(r: float, kenar: float, tepe: float) -> String:
	var yeni := "s1a_cesme"
	if _adlar.has(yeni):
		return yeni
	if not Kit.var_mi("su_cesme_c"):
		return ""
	_adlar[yeni] = true
	var e: Dictionary = Kit.ek("su_cesme_c")
	var kr := r / 1.10
	var k0 := kenar / 0.64
	var k1 := (tepe - kenar) / (float(e["ust"][1]) - 0.64)
	var uc := {}
	for n: int in Kit.kademeler("su_cesme_c"):
		var m := Kit.ag("su_cesme_c", n)
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i in v.size():
			var ky := k0 if v[i].y <= 0.64 else k1
			v[i] = Vector3(v[i].x * kr, v[i].y * k0 if v[i].y <= 0.64 else kenar + (v[i].y - 0.64) * k1, v[i].z * kr)
			nr[i] = Vector3(nr[i].x / kr, nr[i].y / ky, nr[i].z / kr).normalized()
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = nr
		var y := _yaz(a, m.surface_get_material(0))
		Kit._ag["s1a/%s|%d" % [yeni, n]] = y
		uc["k%d" % n] = y.surface_get_array_index_len(0) / 3
	Kit._dizin[yeni] = ["s1a", {"ad": yeni, "aile": "ist3d", "malzeme": "kit", "dosya": {}, "ucgen": uc, "kademe_m": [25.0, 110.0, 430.0],
		"ek": {"alt": [-r, 0.0, -r], "ust": [r, tepe, r]}}]
	return yeni


## Parçanın köşelerini tek işlevle taşır: f(p) → [yeni yer, normal katsayısı (1/ölçek)] ya da boş dizi (o köşenin üçgeni düşer)
static func bicim(ad: String, ek: String, f: Callable) -> String:
	var yeni := "s1a_%s_%s" % [ad, ek]
	if _adlar.has(yeni):
		return yeni
	if not Kit.var_mi(ad):
		return ""
	_adlar[yeni] = true
	var don := func(m: Mesh) -> ArrayMesh:
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var dus := PackedByteArray()
		dus.resize(v.size())
		for i in v.size():
			var r: Array = f.call(v[i])
			if r.is_empty():
				dus[i] = 1
			else:
				v[i] = r[0]
				n[i] = (n[i] * (r[1] as Vector3)).normalized()
		var o := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			if dus[ix[t]] + dus[ix[t + 1]] + dus[ix[t + 2]] == 0:
				o.append_array(PackedInt32Array([ix[t], ix[t + 1], ix[t + 2]]))
		if o.is_empty():
			o = PackedInt32Array([0, 0, 0])
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_INDEX] = o
		return _yaz(a, m.surface_get_material(0))
	var uc := {}
	var kutu := AABB()
	for k: int in Kit.kademeler(ad):
		var m: ArrayMesh = don.call(Kit.ag(ad, k))
		Kit._ag["s1a/%s|%d" % [yeni, k]] = m
		uc["k%d" % k] = m.surface_get_array_index_len(0) / 3
		kutu = m.get_aabb() if k == 0 else kutu
	if Kit.golge(ad) != null:
		Kit._ag["s1a/%s|g" % yeni] = don.call(Kit.golge(ad))
	var kay: Dictionary = (Kit._dizin[ad][1] as Dictionary).duplicate()
	kay["ad"] = yeni
	kay["dosya"] = {}
	kay["ucgen"] = uc
	kay["ek"] = {"alt": [kutu.position.x, kutu.position.y, kutu.position.z], "ust": [kutu.end.x, kutu.end.y, kutu.end.z]}
	Kit._dizin[yeni] = ["s1a", kay]
	return yeni


static func golge_agi(yeni: String) -> Mesh:
	return Kit._ag.get("s1a/%s|g" % yeni)


## Dam yüzünün yüksekliği: arka duvar, mahya, ön duvar noktalarından geçen iki yamaç
static func _dam(z: float, za: float, ya: float, zr: float, yr: float, zo: float, yo: float) -> float:
	return yr + (z - zr) * ((yo - yr) / (zo - zr) if z > zr else (yr - ya) / (zr - za))


static func _ag(kaynak: Mesh, ad: String, h: Dictionary) -> ArrayMesh:
	var e: Dictionary = EV[ad]
	var kat3 := bool(h.get("ek_kat", false))
	var a := kaynak.surface_get_arrays(0)
	if kat3:
		# en üst kat başka evin olabilir (55 ile 56'nın iskeleti aynı): "ust"
		var u: String = h.get("ust", "")
		var kd: int = h.get("_k", -1)
		a = _kat_ekle(a, e, (Kit.golge(u) if kd < 0 else Kit.ag(u, kd)).surface_get_arrays(0) if u != "" else a)
	_sandik_at(a, float(e["hw"]), float(e["zg"]), ad.begins_with("ev_55"))      # sun: kapının tahta sundurması (payandası y 1,2’den başlar, çarpışması yok: SemtEv kuralı)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ek := KAT if kat3 else 0.0
	var ye := YE + ek
	var yr := YR + ek
	var zg: float = e["zg"]
	var zu: float = e["zu"]
	var zb: float = e["zb"]
	var sx := float(h["en"]) / (2.0 * float(e["hw"]))
	# z: arka saçak · arka duvar · mahya · ön yüzün 0,7 m içi · zemin kat yüzü · üst kat yüzü · ön saçak
	var ton: float = h["zon"]
	var tus := ton + float(h["cik"])
	var tar: float = h["zar"]
	var kz := PackedFloat32Array([float(e["ar"]), zb, ZR, zg - 0.7, zg, zu, float(e["on"])])
	var hz := PackedFloat32Array([tar - float(h.get("sacak_ar", 0.35)), tar, (tar + tus) * 0.5, ton - 0.62, ton, tus, tus + float(h.get("sacak", 0.52))])
	if hz[3] < hz[2] + 0.2:
		hz[3] = hz[2] + 0.2
	var th: float = h["h"]
	var tr := th + float(h["mahya"])
	var tk: float = h["kat"]
	for i in v.size():
		if (i & 4095) == 0:
			LoadingScreen.nabiz("semt_saray_ev")
		var p := v[i]
		var j := 0
		while j < 5 and p.z > kz[j + 1]:
			j += 1
		var bz := (hz[j + 1] - hz[j]) / (kz[j + 1] - kz[j])
		var z := hz[j] + (p.z - kz[j]) * bz
		var rs := _dam(p.z, zb, ye, ZR, yr, zu, ye)
		var rt := _dam(z, tar, th, hz[2], tr, tus, th)
		var y: float
		var by := 1.0
		var ky := 0.0
		if p.y <= YC:
			by = tk / YC
			y = p.y * by
		elif p.y < rs - KABUK:
			by = (rt - KABUK - tk) / (rs - KABUK - YC)
			y = tk + (p.y - YC) * by
		else:
			y = p.y - rs + rt
			ky = (_dam(z + 0.01, tar, th, hz[2], tr, tus, th) - rt) * 100.0 * bz - (_dam(p.z + 0.01, zb, ye, ZR, yr, zu, ye) - rs) * 100.0
		v[i] = Vector3(p.x * sx, y, z)
		var q := n[i]
		n[i] = Vector3(q.x / sx, q.y / by, (q.z - ky * q.y) / maxf(bz, 0.05)).normalized()
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	if a[Mesh.ARRAY_CUSTOM0] != null:
		_boya(a, h)
		_astar(a, float(h["en"]) * 0.5, [tar, ton, tus, tk, th, tr, hz[2]])
	if bool(h.get("ayna", false)):
		_ayna(a)
	return _yaz(a, kaynak.surface_get_material(0))


## Evin ana sıvası, kepengi ve ana kiremidi başka palet sırasıyla: aynı ağdan komşusuna benzemeyen ev. Yalnız kitin kendi paleti (47 renk)
static func _boya(a: Array, h: Dictionary) -> void:
	var k: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var say := [{}, {}, {}]
	var grup := func(kat: int, pal: int) -> int:
		return 0 if kat >= 10 and kat <= 12 and pal >= 5 and pal <= 13 else (1 if kat == 14 and pal >= 30 and pal <= 33 else (2 if kat == 17 and pal >= 21 and pal <= 26 else -1))
	for i in k.size():
		var q := int(k[i] + 0.5)
		var pal := (q >> 5) & 127
		var g: int = grup.call(q & 31, pal)
		if g >= 0:
			say[g][pal] = int(say[g].get(pal, 0)) + 1
	var esle := {}                       # [grup, eski palet] → yeni palet; en çok kullanılan renk değişir, yamalar kalır
	for g in 3:
		var yeni: int = h.get(["siva", "kepenk", "kiremit"][g], -1)
		if yeni < 0 or say[g].is_empty():
			continue
		var en: int = say[g].keys()[0]
		for x: int in say[g]:
			if say[g][x] > say[g][en]:
				en = x
		esle[g * 1000 + en] = yeni
	if esle.is_empty():
		return
	for i in k.size():
		var q := int(k[i] + 0.5)
		var pal := (q >> 5) & 127
		var g: int = grup.call(q & 31, pal)
		if g >= 0 and esle.has(g * 1000 + pal):
			k[i] += 32.0 * float(int(esle[g * 1000 + pal]) - pal)
	a[Mesh.ARRAY_CUSTOM0] = k


## Sağı solu değişir (kapı öbür yanda)
static func _ayna(a: Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in v.size():
		v[i].x = -v[i].x
		n[i].x = -n[i].x
	for t in range(0, ix.size(), 3):
		var q := ix[t + 1]
		ix[t + 1] = ix[t + 2]
		ix[t + 2] = q
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = ix


## Yan ve arka duvarın 3 cm içine astar. Sıra evinin yan yüzü bitişik eve göre çizilmiş, dama ve köşeye tam değmiyor; hub'da
## yanlar açıkta, aradan gök görünüyordu. Katman, renk ve ton evin kendi yan yüzünden (katta ve zeminde ayrı ayrı) alınır.
static func _astar(a: Array, hw: float, o: Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var k: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var tk: float = o[3]
	var say := [{}, {}]
	for i in range(0, v.size()):
		if absf(n[i].x) > 0.95 and absf(v[i].x) > hw - 0.12 and (int(k[i] + 0.5) & 31) <= 13:
			var s: Dictionary = say[0 if v[i].y < tk - 0.1 else 1]
			if not s.has(k[i]):
				s[k[i]] = [0, i]
			s[k[i]][0] += 1
	var don: Array = [-1, -1]
	for b in 2:
		var en := 0
		for q: float in say[b]:
			if say[b][q][0] > en:
				en = say[b][q][0]
				don[b] = say[b][q][1]
	if don[0] < 0 and don[1] < 0:
		return
	for b in 2:
		if don[b] < 0:
			don[b] = don[1 - b]
	var x := hw - 0.03
	var za: float = o[0] + 0.03
	var zo: float = o[1] - 0.004        # ön yüzün hemen arkasına dek: köşede ışık sızmasın
	var zu: float = o[2] - 0.004
	var h: float = o[4] - 0.10
	var yuzler: Array = []
	for s: float in [-1.0, 1.0]:
		var nr := Vector3(s, 0, 0)
		yuzler.append([0, nr, [Vector3(s * x, 0, za), Vector3(s * x, 0, zo), Vector3(s * x, tk, zo), Vector3(s * x, tk, za)]])
		yuzler.append([1, nr, [Vector3(s * x, tk, za), Vector3(s * x, tk, zu), Vector3(s * x, h, zu), Vector3(s * x, h, za)]])
		yuzler.append([1, nr, [Vector3(s * x, h, za), Vector3(s * x, h, zu), Vector3(s * x, o[5] - 0.10, o[6])]])
	yuzler.append([0, Vector3.FORWARD, [Vector3(-x, 0, za), Vector3(x, 0, za), Vector3(x, tk, za), Vector3(-x, tk, za)]])
	yuzler.append([1, Vector3.FORWARD, [Vector3(-x, tk, za), Vector3(x, tk, za), Vector3(x, h, za), Vector3(-x, h, za)]])
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var eski := v.size()
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	for y: Array in yuzler:
		var b0 := v.size()
		var p: Array = y[2]
		var nr: Vector3 = y[1]
		var d: int = don[y[0]]
		for q: Vector3 in p:
			v.append(q)
			n.append(nr)
			uv.append(Vector2(q.z if absf(nr.x) > 0.5 else q.x, -q.y) * 0.5)
			c.append(Color(0.42, 0.42, c[d].b, c[d].a))      # duvarın içi: gök ışığı biraz az
			k.append(k[d])
		for t: Array in ([[0, 1, 2], [0, 2, 3]] if p.size() == 4 else [[0, 1, 2]]):
			var A: Vector3 = p[t[0]]
			var ters := ((p[t[1]] as Vector3) - A).cross((p[t[2]] as Vector3) - A).dot(nr) > 0.0
			ix.append_array(PackedInt32Array([b0 + t[0], b0 + t[2 if ters else 1], b0 + t[1 if ters else 2]]))
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_CUSTOM0] = k
	a[Mesh.ARRAY_INDEX] = ix
	for q: int in [Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_TANGENT]:
		if a[q] != null:
			var d = a[q]
			d.resize(d.size() / eski * v.size())
			a[q] = d


## Evin yanına bırakılmış sandık (ev_55: x 2,5–3,5): hub'da orası ara sokak, içinden yürünürdü. Üçgenleri düşer
static func _sandik_at(a: Array, hw: float, zg: float, sun: bool) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var yeni := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		var ust := maxf(v[ix[t]].y, maxf(v[ix[t + 1]].y, v[ix[t + 2]].y))
		var dis := maxf(absf(v[ix[t]].x), maxf(absf(v[ix[t + 1]].x), absf(v[ix[t + 2]].x)))
		var on := minf(v[ix[t]].z, minf(v[ix[t + 1]].z, v[ix[t + 2]].z))      # sandığın evin önüne taşan direği de (x 2,46'dan başlar)
		if not (ust < 1.15 and (dis > hw + 0.04 or (dis > hw - 0.10 and on > zg + 0.15))) \
				and not (sun and ust < 2.205 and minf(v[ix[t]].y, minf(v[ix[t + 1]].y, v[ix[t + 2]].y)) > 1.15 and maxf(v[ix[t]].z, maxf(v[ix[t + 1]].z, v[ix[t + 2]].z)) > zg + 0.06):
			yeni.append_array(PackedInt32Array([ix[t], ix[t + 1], ix[t + 2]]))
	if yeni.size() < ix.size() and not yeni.is_empty():
		a[Mesh.ARRAY_INDEX] = yeni


## Orta kat: evin çıkmalı katı bir kez daha, 2,75 m yukarıda. Alt eşin damı düşer, sınırdaki üçgenler hizaya kırpılır: arada boşluk kalmaz
static func _kat_ekle(a: Array, e: Dictionary, b: Array) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var v2: PackedVector3Array = (b[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var ix2: PackedInt32Array = b[Mesh.ARRAY_INDEX]
	var say := v.size()
	var kes := YC + KAT
	var hw: float = e["hw"]
	var yeni := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		var p := v[ix[t]]
		var q := v[ix[t + 1]]
		var r := v[ix[t + 2]]
		var alt := minf(p.y, minf(q.y, r.y))
		var dz := maxf(p.z, maxf(q.z, r.z))
		# alt eş: saçağın ve damın üçgenleri düşer (dam ve alnı hizanın üstünde; saçak altı yüzün önüne taşan tahta)
		if alt < kes - 0.06 and not (alt > kes - 0.5 and (dz > float(e["zu"]) + 0.2 or minf(p.z, minf(q.z, r.z)) < float(e["zb"]) - 0.2)):
			yeni.append_array(PackedInt32Array([ix[t], ix[t + 1], ix[t + 2]]))
	for t in range(0, ix2.size(), 3):
		if maxf(v2[ix2[t]].y, maxf(v2[ix2[t + 1]].y, v2[ix2[t + 2]].y)) > YC + 0.02:
			yeni.append_array(PackedInt32Array([ix2[t] + say, ix2[t + 1] + say, ix2[t + 2] + say]))
	var o := []
	o.resize(Mesh.ARRAY_MAX)
	for i in say:
		if v[i].y > kes:
			v[i] = Vector3(clampf(v[i].x, -hw, hw), kes, v[i].z)
	for i in v2.size():
		v2[i].y = maxf(v2[i].y, YC) + KAT
	v.append_array(v2)
	o[Mesh.ARRAY_VERTEX] = v
	o[Mesh.ARRAY_INDEX] = yeni
	for k: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR, Mesh.ARRAY_CUSTOM0]:
		if a[k] != null and b[k] != null:
			var d = a[k].duplicate()
			d.append_array(b[k])
			o[k] = d
	return o


static func _yaz(a: Array, mal: Material, m: ArrayMesh = null) -> ArrayMesh:
	if m == null:
		m = ArrayMesh.new()
	var bicim := Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
	if a[Mesh.ARRAY_CUSTOM0] != null:
		bicim |= Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, bicim)
	m.surface_set_material(m.get_surface_count() - 1, mal)
	return m


# ---------------------------------------------------------------- küçük parçalar: kitin malzemesiyle kodda kurulan ağ

## Kitin köşe sözleşmesi (ŞARTNAME §9.2): UV metre/2, renk = gök payı, yer payı, kir, ton; CUSTOM0 = katman + 32·palet + 4096·nem
class Parca:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var c := PackedColorArray()
	var k := PackedFloat32Array()
	var ix := PackedInt32Array()
	var r := RandomNumberGenerator.new()
	var kapali := 1.0                 # 1 açık yüz; küçüldükçe kuytu (kemer içi, tente altı)

	func _init(tohum := 1) -> void:
		r.seed = tohum

	static func kod(katman: int, palet := 0, nem := 0.0) -> float:
		return float(katman + 32 * palet + 4096 * int(nem * 63.0))

	## Üç ya da dört köşeli yüz; nr köşe normalleri (tek eleman: düz yüz). uv: köşe başına metre cinsinden (boşsa yüzden çıkar)
	func yuz(p: Array, nr: Array, kd: float, ton: float, kir: float, uv: Array = [], of := Vector2.ZERO) -> void:
		var b := v.size()
		var nd: Vector3 = nr[0]
		var ue := Vector3(nd.z, 0, -nd.x)
		ue = Vector3.RIGHT if ue.length() < 0.35 else ue.normalized()
		var ve := nd.cross(ue)
		if ve.y > 0.0 or (absf(ve.y) < 0.2 and ve.z < 0.0):
			ve = -ve
		for i in p.size():
			var q: Vector3 = p[i]
			var m: Vector3 = nr[i] if nr.size() > 1 else nd
			v.append(q)
			n.append(m)
			u.append(((uv[i] as Vector2) if not uv.is_empty() else Vector2(q.dot(ue), q.dot(ve))) * 0.5 + of)
			c.append(Color((0.5 + 0.5 * m.y) * kapali, (0.5 - 0.5 * m.y) * kapali, kir, ton))
			k.append(kd)
		for t: Array in ([[0, 1, 2], [0, 2, 3]] if p.size() == 4 else [[0, 1, 2]]):
			var A: Vector3 = p[t[0]]
			if ((p[t[1]] as Vector3) - A).cross((p[t[2]] as Vector3) - A).dot(nd) > 0.0:      # ön yüz saat yönünde
				ix.append_array(PackedInt32Array([b + t[0], b + t[2], b + t[1]]))
			else:
				ix.append_array(PackedInt32Array([b + t[0], b + t[1], b + t[2]]))

	## Pahlı kutu: merkezi m'nin kökünde. Doku damarı en uzun kenar boyunca.
	func kutu(m: Transform3D, boy: Vector3, kd: float, ton := 0.5, kir := 0.15, pah := 0.012) -> void:
		var h := boy * 0.5
		pah = minf(pah, minf(h.x, minf(h.y, h.z)) * 0.6)
		var e := [m.basis.x.normalized(), m.basis.y.normalized(), m.basis.z.normalized()]
		var of := Vector2(r.randf(), r.randf())
		var uz := h.max_axis_index()
		for a in 3:
			var b := (a + 1) % 3
			var g := (a + 2) % 3
			var ub := b if (b == uz or (g != uz and h[b] >= h[g])) else g
			var vb := g if ub == b else b
			for s: float in [-1.0, 1.0]:
				var ps: Array = []
				var us: Array = []
				for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var w := Vector3.ZERO
					w[a] = s * h[a]
					w[b] = q.x * (h[b] - pah)
					w[g] = q.y * (h[g] - pah)
					ps.append(m * w)
					us.append(Vector2(w[ub], w[vb]))
				yuz(ps, [e[a] * s], kd, ton, kir, us, of + Vector2(0.13 * a, 0.21 * s))
				for t: float in [-1.0, 1.0]:              # a yüzü ile b yüzü arasındaki pah
					var w0 := Vector3.ZERO
					var w1 := Vector3.ZERO
					w0[a] = s * h[a]; w0[b] = t * (h[b] - pah)
					w1[a] = s * (h[a] - pah); w1[b] = t * h[b]
					var l := h[g] - pah
					var qs: Array = []
					for w2: Array in [[w0, -l], [w0, l], [w1, l], [w1, -l]]:
						var x: Vector3 = w2[0]
						x[g] = w2[1]
						qs.append(m * x)
					var na: Vector3 = e[a] * s
					var nb: Vector3 = e[b] * t
					yuz(qs, [na, na, nb, nb], kd, ton, kir, [Vector2(-l, 0), Vector2(l, 0), Vector2(l, pah * 1.4), Vector2(-l, pah * 1.4)], of)

	## Yuvarlak direk (a'dan b'ye)
	func direk(a: Vector3, b: Vector3, ra: float, rb: float, kd: float, ton := 0.5, kir := 0.15, kose := 8) -> void:
		var d := (b - a).normalized()
		var x := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
		var y := d.cross(x)
		var l := a.distance_to(b)
		var of := Vector2(r.randf(), r.randf())
		for i in kose:
			var p0 := x * cos(TAU * i / kose) + y * sin(TAU * i / kose)
			var p1 := x * cos(TAU * (i + 1) / kose) + y * sin(TAU * (i + 1) / kose)
			yuz([a + p0 * ra, a + p1 * ra, b + p1 * rb, b + p0 * rb], [p0, p1, p1, p0], kd, ton, kir,
				[Vector2(0, i * ra * 0.8), Vector2(0, (i + 1) * ra * 0.8), Vector2(l, (i + 1) * ra * 0.8), Vector2(l, i * ra * 0.8)], of)
			if rb > 0.01:
				yuz([b, b + p0 * rb, b + p1 * rb], [d], kd, ton, kir)

	## Kumaş: köşe işlevi f(s, t) → Vector3 (0…1). İki yüzlü, kalınlığı 6 mm
	func kumas(f: Callable, ns: int, nt: int, kd: Callable, ton := 0.5, kir := 0.12) -> void:
		var g: Array = []
		for i in ns + 1:
			var s: Array = []
			for j in nt + 1:
				s.append(f.call(float(i) / ns, float(j) / nt))
			g.append(s)
		var nn := func(i: int, j: int) -> Vector3:
			var a: Vector3 = g[mini(i + 1, ns)][j] - g[maxi(i - 1, 0)][j]
			var b: Vector3 = g[i][mini(j + 1, nt)] - g[i][maxi(j - 1, 0)]
			return a.cross(b).normalized()
		for i in ns:
			for j in nt:
				var q := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]
				for yon: float in [1.0, -1.0]:
					var p: Array = []
					var nr: Array = []
					var us: Array = []
					for w: Array in q:
						var m: Vector3 = nn.call(w[0], w[1]) * yon
						nr.append(m)
						p.append((g[w[0]][w[1]] as Vector3) + m * 0.003)
						us.append(Vector2(w[0] * 0.18, w[1] * 0.18))
					yuz(p, nr, kd.call(i, j), ton, kir, us)

	## Ağın yüzey dizileri; ağı dışarıdaki kapat() kurar (iç sınıf dış betiğin işlevini göremez)
	func diziler() -> Array:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TEX_UV] = u
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_CUSTOM0] = k
		a[Mesh.ARRAY_INDEX] = ix
		return a


## Parca'yı kitin malzemesiyle tek yüzeyli ağa çevirir
static func bitir(p: Parca) -> ArrayMesh:
	return _yaz(p.diziler(), Kit.malzeme("ist3d", "kit"))
