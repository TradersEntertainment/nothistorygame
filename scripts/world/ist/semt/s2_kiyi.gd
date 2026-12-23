extends RefCounted
## Haliç kıyısının ortak parçaları (S2-Y4): kitte olmayan ya da yalnız büyük kümenin içinde duran şeyler. İki yol:
##   topla(): P12/P14 parçasının bileşenlerini (fıçı, tomruk, balya…) kutusuyla seçip ayrı parça yapar
##   Ag: P12/P14 atlaslarının malzemesiyle kurulan pahlı, gerçek oyuklu yapılar (Amalfi'nin düz damlı evi, Pisa kilisesi, Venedik evi, ağ, istif…)
## Yeni doku yok. Parçalar kitin çalışma zamanı dizinine "s2_…" adıyla yazılır; diziciye (s2_diz.gd) öteki parçalar gibi verilir.
##   const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
##   Kiyi.hazirla()                      kur()'un ilk satırı; ikinci çağrı bedava
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const SURUM := 8
## Kaynak parçalar: kullanan semtin PARCA listesine eklenir (eksikse semt eski hâliyle kalır)
const KAYNAK := ["galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "zincir_12m", "uskudar_cekek"]

## yüzey: [malzeme, V üst, V alt, ölçek (UV/m), aynalı]
const YUZ := {
	"beyaz": ["p14_h", 0.585, 0.705, 0.085, true], "asi": ["p14_h", 0.417, 0.563, 0.10, true], "kesme": ["p14_h", 0.010, 0.192, 0.125, false],
	"tugla": ["p14_h", 0.298, 0.402, 0.125, true], "akmermer": ["p14_h", 0.2125, 0.2455, 0.125, false], "karamermer": ["p14_h", 0.2525, 0.2885, 0.125, false],
	"tahta": ["p14_h", 0.927, 0.993, 0.125, true], "karatahta": ["p12_c", 0.673, 0.752, 0.125, true], "kiremit": ["p12_c", 0.342, 0.655, 0.125, true],
	"mermer": ["p12_c", 0.763, 0.817, 0.125, true], "pembe": ["p12_b", 0.010, 0.405, 0.125, true], "moloz": ["p12_b", 0.700, 0.985, 0.125, true],
	"almasik": ["p12_a", 0.004, 0.256, 0.125, false], "kabuk": ["p12_c", 0.694, 0.708, 0.125, true], "siyah": ["p14_v", 0.655, 0.722, 0.125, true], "pas": ["p14_v", 0.740, 0.812, 0.125, true],
	"halat": ["p14_v", 0.969, 0.993, 0.125, true], "cuval": ["p14_v", 0.868, 0.990, 0.125, true]}
const DAR := {"siyah": [0.954, 0.998], "pas": [0.954, 0.998], "halat": [0.862, 0.990], "cuval": [0.542, 0.612]}      # U'da yinelenmeyen küçük alanlar
## levha: [malzeme, u0, v0 (üst), u1, v1 (alt)]
const LEVHA := {
	"kapi": ["p14_v", 0.012, 0.570, 0.232, 0.852], "civili": ["p14_v", 0.252, 0.570, 0.432, 0.852], "ikiz": ["p14_v", 0.448, 0.600, 0.590, 0.850],
	"sivri": ["p14_v", 0.610, 0.572, 0.680, 0.852], "gul": ["p14_v", 0.696, 0.566, 0.946, 0.814], "gul_k": ["p14_v", 0.696, 0.822, 0.852, 0.978],
	"yesil": ["p14_v", 0.302, 0.868, 0.378, 0.988], "kirmizi": ["p14_v", 0.388, 0.868, 0.452, 0.988], "hac": ["p14_v", 0.858, 0.822, 0.998, 0.962],
	"kepenk": ["p12_d", 0.402, 0.310, 0.596, 0.620], "kafes": ["p12_d", 0.004, 0.310, 0.196, 0.620], "cam": ["p12_d", 0.212, 0.312, 0.382, 0.618],
	"kara": ["p12_d", 0.697, 0.808, 0.707, 0.818], "altin": ["p12_d", 0.745, 0.788, 0.825, 0.826], "kapi_koyu": ["p12_d", 0.004, 0.630, 0.256, 0.995],
	"oymali": ["p12_d", 0.525, 0.632, 0.675, 0.775], "kabartma": ["p12_d", 0.690, 0.632, 0.830, 0.775], "hali": ["p12_d", 0.84, 0.845, 0.99, 0.99]}


static func hazirla() -> void:
	if int(Kit.surum().get("s2_kiyi", 0)) == SURUM:
		return
	Kit._surum["s2_kiyi"] = SURUM
	var t0 := Time.get_ticks_msec()
	_yukler()
	_ahsap()
	_aglar()
	_amalfi()
	_pisa()
	_venedik()
	_direk()
	_iskele()
	_gulluk()
	print("S2KIYI parca hazır ms=%d" % (Time.get_ticks_msec() - t0))


# ================================================================ yer yardımcıları

## P17'nin Haliç yapıları: gövde [x0, z0, x1, z1, boy] (cephe −z; kilisede ilk kutu nef) ve dış merdiven [x0, z, x1, en, boy] (x0'dan x1'e çıkar)
const P17 := {
	"venedik_evi_a": {"g": [[-7.1, -6.1, 7.1, 6.1, 13.0]]}, "venedik_evi_b": {"g": [[-4.6, -4.1, 4.6, 4.1, 9.6]]},
	"venedik_fondaco": {"g": [[-9.0, -3.0, 9.0, 3.0, 5.8]], "m": [14.1, 0.0, 9.0, 1.8, 4.8]},
	"akindynos": {"g": [[-5.6, -10.0, 5.6, 9.8, 10.5], [-9.5, -9.5, -5.5, -5.5, 22.0], [-9.0, -3.0, 9.0, 3.0, 9.0]], "m": [15.7, 8.6, 5.6, 1.8, 9.0]},
	"pisa_kilisesi": {"g": [[-4.0, -7.0, 4.0, 7.0, 8.6], [4.0, -6.6, 7.2, -3.4, 13.0]], "m": [-11.5, 2.0, -4.0, 1.8, 7.0]},
	"amalfi_sapeli": {"g": [[-4.0, -5.0, 4.0, 5.0, 7.4]], "m": [-11.0, 2.0, -4.2, 1.8, 6.4]},
	"koy_stavros": {"g": [[-3.6, -5.5, 3.6, 7.5, 7.0]]}, "koy_phokas": {"g": [[-3.7, -7.4, 3.7, 7.4, 6.0], [-8.9, -2.4, -3.7, 4.4, 4.0]]}}


## P17 yapısı: cephesi `bak` yönüne (0 güney, 90 doğu, 180 kuzey, 270 batı); eşik cephe önünün en yüksek toprağında, altı taş temel.
## o: kati (gövde ve merdiven çarpışması; eski görünmez kutusu olmayan yerde) · y · dy · ton
static func p17(d: RefCounted, parca: String, x: float, z: float, bak: float, o := {}) -> float:
	var t: Dictionary = P17[parca]
	var g: Array = t["g"][0]
	var b := Basis(Vector3.UP, deg_to_rad(bak + 180.0))
	var y := -INF
	for i in 5:
		var w := b * Vector3(lerpf(g[0], g[2], i / 4.0), 0, float(g[1]) - 0.4)
		y = maxf(y, d.h(x + w.x, z + w.z))
	y = float(o.get("y", y + 0.02 + float(o.get("dy", 0.0))))
	if o.get("kati", false) and not (Bayrak.arsa_acik() or o.get("uste", false)):          # yeni katı yalnız --semt-arsa ile: katısız yapı da kurulmaz
		return y
	d.koy(parca, x, z, bak + 180.0, {"y": y, "ton": float(o.get("ton", 0.5))})
	var xf := Transform3D(b, Vector3(x, y, z))
	var ad := "%s_%s_%d" % [d.semt, parca, d.govde.size()]          # gövde ve merdiven tek yapı
	for q: Array in t["g"]:
		d.temel(xf, Vector2(q[0], q[1]), Vector2(q[2], q[3]))
		var P := PackedVector2Array()
		for k: Vector2 in [Vector2(q[0], q[1]), Vector2(q[2], q[1]), Vector2(q[2], q[3]), Vector2(q[0], q[3])]:
			var w := xf * Vector3(k.x, 0, k.y)
			P.append(Vector2(w.x, w.z))
		d.iz.append([parca, P, y, bool(o.get("kati", false))])
		if o.get("kati", false) and Bayrak.arsa_acik():
			d.govde.append({"id": ad, "xf": xf * Transform3D(Basis.IDENTITY, Vector3((q[0] + q[2]) * 0.5, float(q[4]) * 0.5 - 0.5, (q[1] + q[3]) * 0.5)), "boy": Vector3(q[2] - q[0], float(q[4]) + 1.0, q[3] - q[1])})
	if t.has("m"):
		var m: Array = t["m"]
		var dx := float(m[2]) - float(m[0])
		d.temel(xf, Vector2(minf(m[0], m[2]), float(m[1]) - float(m[3]) * 0.5), Vector2(maxf(m[0], m[2]), float(m[1]) + float(m[3]) * 0.5))
		if (o.get("kati", false) or o.get("merdiven", false)) and Bayrak.arsa_acik():
			var boy := Vector2(dx, m[4]).length()
			var e := Basis(Vector3.BACK, atan2(float(m[4]), dx) if dx > 0.0 else atan2(float(m[4]), dx) - PI)
			var up := e.y if e.y.y > 0.0 else -e.y
			d.govde.append({"id": ad, "xf": xf * Transform3D(e, Vector3((m[0] + m[2]) * 0.5, float(m[4]) * 0.5, m[1]) - up * 0.4), "boy": Vector3(boy, 0.8, m[3])})
	return y


## Eski eser kutusunun üstüne konan parçanın `carp` değeri: arsa açıkken kendi katısı da gelir, kapalıyken yalnız görüntü (altındaki eski katı durur)
static func uste() -> String:
	return "ekle" if Bayrak.arsa_acik() else "yok"


## Taş rıhtım düzlüğü, çerçevede a0…a1 × b0…b1 (b0 deniz kenarı, yön(180) deniz): yan kenarlar da taş yüz, dibi midyeli; üst yüz y 0,4, yürünür
static func rihtim(d: RefCounted, c: Cer, a0: float, a1: float, b0: float, b1: float) -> void:
	var der := b1 - b0
	var ny := maxi(1, roundi(der / 6.0))
	for yan: Array in [[a0, 270.0], [a1, 90.0]]:
		for i in ny:
			_tas(d, c.p(yan[0], b0 + (i + 0.5) * der / ny), c.yon(yan[1]), Vector3(der / ny / 6.0, 1, 1), true)
	var sol := a0 + 5.0
	var en := a1 - a0 - 10.0
	var nx := maxi(1, roundi(en / 6.0))
	var sira := maxi(1, roundi(der / 5.0))
	for i in nx:
		for k in sira:
			_tas(d, c.p(sol + (i + 0.5) * en / nx, b0 + k * der / sira), c.yon(180.0), Vector3(en / nx / 6.0, 1, der / sira / 5.0), k == 0)


static func _tas(d: RefCounted, p: Vector2, don: float, o: Vector3, midye: bool) -> void:
	d.koy("kiyi_rihtim60_" + ["a", "b", "c", "d"][d.r.randi() % 4], p.x, p.y, don, {"y": 0.0, "olcek": o, "carp": "ekle", "ton": 0.4 + 0.2 * d.r.randf(), "su": true, "kimlik": d.semt + "_rihtim"})
	if midye:
		var z := Basis(Vector3.UP, deg_to_rad(don)).z
		d.koy("kiyi_midye60", p.x + z.x * 0.06, p.y + z.z * 0.06, don, {"y": 0.0, "olcek": Vector3(o.x, 1, 1)})


## Balıkçı evi ya da herhangi bir ev, damına serilmiş ağla (d.ev ile aynı oturuş)
static func agli_ev(d: RefCounted, parca: String, x: float, z: float, don: float, kutu: Array, o := {}) -> void:
	var y: float = d.ev(parca, x, z, don, o)
	if not Bayrak.arsa_acik():
		return
	var ad := ag_dam(parca, kutu[0], kutu[1], kutu[2], kutu[3])
	if ad != "":
		d.koy(ad, x, z, don, {"y": y, "ton": 0.5})


## Yerel çerçeve: eğik mahallede konum (a: kıyı boyunca doğuya, b: yokuş yukarı) → dünya; yön(0) yukarı, yön(180) denize bakar
class Cer:
	var o: Vector2
	var aci: float
	func _init(m: Vector2, yaw: float) -> void:
		o = m
		aci = yaw
	func p(a: float, b: float) -> Vector2:
		return o + Vector2(cos(aci), -sin(aci)) * a + Vector2(sin(aci), cos(aci)) * b
	func yon(don := 0.0) -> float:
		return fposmod(rad_to_deg(aci) + don, 360.0)
	func yol(L: Array) -> Array:
		return L.map(func(v: Array) -> Vector2: return p(v[0], v[1]))


# ================================================================ ağ kurucu

class Yz:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var w := PackedVector2Array()
	var i := PackedInt32Array()


class Ag:
	var y := {}                                  # malzeme → Yz
	var r := RandomNumberGenerator.new()

	func _init(tohum := 5) -> void:
		r.seed = tohum

	func _y(mal: String) -> Yz:
		if not y.has(mal):
			y[mal] = Yz.new()
		return y[mal]

	func _kose(L: Yz, p: Vector3, n: Vector3, tg: Vector3, uv: Vector2, k: Color, kk: float) -> int:
		L.v.append(p)
		L.n.append(n)
		for q: float in [tg.x, tg.y, tg.z, 1.0]:
			L.t.append(q)
		L.c.append(k)
		L.u.append(uv)
		L.w.append(Vector2((p.x + p.z) / 16.0 + 8.0 * kk, p.y / 16.0) if kk > 0.0 else Vector2(p.x, p.z) / 16.0)
		return L.v.size() - 1

	static func yon(n: Vector3) -> float:      # dik yüzün yön damgası (1…16; 22,5° adım; 1 = −z, 5 = +x, 9 = +z, 13 = −x)
		if absf(n.y) > 0.72:
			return 0.0
		return fposmod(8.0 - roundf(rad_to_deg(atan2(n.x, n.z)) / 22.5), 16.0) + 1.0

	## a sol alt, b sağ alt, c sağ üst, d sol üst (dışarıdan bakınca); K: köşe renkleri, N: köşe normalleri (yumuşak yüzey)
	func dort(mal: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, U: Array, K: Array, N := []) -> void:
		var n := (c - a).cross(d - b)
		if n.length_squared() < 1e-12:
			return
		n = n.normalized()
		var tg := (b - a) if a.distance_squared_to(b) > 1e-9 else (c - d)
		tg = (tg - n * tg.dot(n)).normalized()
		var L := _y(mal)
		var kk := yon(n)
		var P := [a, b, c, d]
		var i: Array = []
		for q in 4:
			i.append(_kose(L, P[q], N[q] if not N.is_empty() else n, tg, U[q], K[q], kk))
		for q: int in [0, 3, 2, 0, 2, 1]:
			L.i.append(i[q])

	## yüzeyin V'si: yükseklik (m) → bant içi
	static func vv(ad: String, h: float, orta: float) -> float:
		var s: Array = YUZ[ad]
		var S: float = (float(s[2]) - float(s[1])) / float(s[3])
		var k := floorf(orta / S)
		var f := clampf(h / S - k, 0.0, 1.0)
		if s[4] and posmod(int(k), 2) == 1:
			f = 1.0 - f
		return lerpf(float(s[2]), float(s[1]), f)

	static func uu(ad: String, w: float, orta: float) -> float:
		if not DAR.has(ad):
			return w * float(YUZ[ad][3])
		var a: Array = DAR[ad]
		var S: float = (float(a[1]) - float(a[0])) / float(YUZ[ad][3])
		var k := floorf(orta / S)
		var f := clampf(w / S - k, 0.0, 1.0)
		if posmod(int(k), 2) == 1:
			f = 1.0 - f
		return lerpf(a[0], a[1], f)

	static func bandi(ad: String) -> float:
		return (float(YUZ[ad][2]) - float(YUZ[ad][1])) / float(YUZ[ad][3])

	## Düz yüz: o sol alt köşe, ux/uy birim yönler. mal: yüzey adı ya da sıralı taş kuşakları [[ad, yükseklik], …].
	## O: delik [{x, y, w, h, d, ic, kemer, pervaz, ton, a}] · dip (m; zemin kiri) · u (U kayması) · ao · ust (üstte gölge şeridi, saçak altı)
	func duvar(mal: Variant, o: Vector3, ux: Vector3, uy: Vector3, w: float, h: float, O := {}) -> void:
		var D: Array = O.get("delik", [])
		var dip := float(O.get("dip", 0.0))
		var uk := float(O.get("u", 0.0))
		var ao0 := float(O.get("ao", 1.0))
		var ust := float(O.get("ust", 0.0))
		var kus: Array = mal if mal is Array else [[mal, bandi(mal)]]
		var top := 0.0
		for q: Array in kus:
			top += float(q[1])
		var xs: Array = [0.0, w]
		var ys: Array = [0.0, h]
		for q: Dictionary in D:
			xs.append_array([q.x, q.x + q.w])
			ys.append_array([q.y, q.y + q.h])
		if dip > 0.0:
			ys.append_array([dip * 0.35, dip])
		if ust > 0.0:
			ys.append(h - ust)
		var t := 0.0
		var ki := 0
		var sinir: Array = []                    # [alt, üst, ad]
		while t < h - 1e-4 and ki < 400:
			var q: Array = kus[ki % kus.size()]
			sinir.append([t, t + float(q[1]), q[0]])
			t += float(q[1])
			ys.append(minf(t, h))
			ki += 1
		if DAR.has(kus[0][0]):
			var S: float = (float(DAR[kus[0][0]][1]) - float(DAR[kus[0][0]][0])) / float(YUZ[kus[0][0]][3])
			var g := S
			while g < w:
				xs.append(g)
				g += S
		xs = _duzen(xs, w)
		ys = _duzen(ys, h)
		for j in ys.size() - 1:
			var y0: float = ys[j]
			var y1: float = ys[j + 1]
			var ym := (y0 + y1) * 0.5
			var ad := ""
			var v0 := 0.0
			var v1 := 0.0
			for s: Array in sinir:
				if ym < s[1]:
					ad = s[2]
					if kus.size() > 1:
						v0 = lerpf(YUZ[ad][2], YUZ[ad][1], (y0 - float(s[0])) / (float(s[1]) - float(s[0])))
						v1 = lerpf(YUZ[ad][2], YUZ[ad][1], (y1 - float(s[0])) / (float(s[1]) - float(s[0])))
					else:
						v0 = vv(ad, y0, ym)
						v1 = vv(ad, y1, ym)
					break
			var bas := -1
			for i in xs.size() - 1:                   # yan yana dolu göze tek dörtgen
				var xm: float = (float(xs[i]) + float(xs[i + 1])) * 0.5
				var bos := D.any(func(q: Dictionary) -> bool: return xm > q.x and xm < q.x + q.w and ym > q.y and ym < q.y + q.h)
				if not bos and bas < 0:
					bas = i
				if bas >= 0 and (bos or i == xs.size() - 2 or DAR.has(ad)):
					var x0: float = xs[bas]
					var x1: float = xs[i] if bos else xs[i + 1]
					var k0 := _kir(y0, h, dip, ust, ao0)
					var k1 := _kir(y1, h, dip, ust, ao0)
					var u0 := uu(ad, x0 + uk, (x0 + x1) * 0.5 + uk)
					var u1 := uu(ad, x1 + uk, (x0 + x1) * 0.5 + uk)
					dort(YUZ[ad][0], o + ux * x0 + uy * y0, o + ux * x1 + uy * y0, o + ux * x1 + uy * y1, o + ux * x0 + uy * y1,
						[Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)], [k0, k0, k1, k1])
					bas = -1
		for q: Dictionary in D:
			_delik(kus, sinir, o, ux, uy, q, uk)

	static func _kir(yy: float, h: float, dip: float, ust: float, ao: float) -> Color:
		var b := 0.0
		if dip > 0.0:
			b = 0.75 if yy < 0.01 else (0.42 if yy < dip * 0.6 else 0.0)
		var a := ao
		if ust > 0.0 and yy > h - ust * 0.5:
			a *= 0.72
		return Color(a, 0.25, b, 0.0)

	static func _duzen(L: Array, son: float) -> Array:
		L.sort()
		var o: Array = []
		for q: float in L:
			if q > -1e-4 and q < son + 1e-4 and (o.is_empty() or q - float(o[-1]) > 1e-3):
				o.append(q)
		return o

	func _delik(kus: Array, sinir: Array, o: Vector3, ux: Vector3, uy: Vector3, q: Dictionary, uk: float) -> void:
		var n := ux.cross(uy)
		var d := float(q.get("d", 0.18))
		var ad: String = q.get("yan", kus[0][0])
		var mal: String = YUZ[ad][0]
		var kc := Color(0.86, 0.2, 0.1, 0.0)
		var ki := Color(0.52, 0.2, 0.15, 0.0)
		var x0: float = q.x
		var x1: float = q.x + q.w
		var y0: float = q.y
		var y1: float = q.y + q.h
		var P := func(x: float, y: float, z: float) -> Vector3: return o + ux * x + uy * y - n * z
		var sc := float(YUZ[ad][3])
		var yan := func(a: Vector2, b: Vector2) -> void:      # a → b kenarının oyuk yüzü (oyuğa bakar; a sağda, b solda kalır)
			var uz := a.distance_to(b)
			var m := minf(d * sc, bandi(ad) * sc * 0.98)
			var va := float(YUZ[ad][2])
			dort(mal, P.call(a.x, a.y, 0.0), P.call(b.x, b.y, 0.0), P.call(b.x, b.y, d), P.call(a.x, a.y, d),
				[Vector2(0, va), Vector2(uz * sc, va), Vector2(uz * sc, va - m), Vector2(0, va - m)], [kc, kc, ki, ki])
		var ri := (x1 - x0) * 0.5
		var kemer: bool = q.get("kemer", false)
		var yk := y1 - ri if kemer else y1
		yan.call(Vector2(x0, y0), Vector2(x1, y0))                # eşik (yukarı bakar)
		yan.call(Vector2(x1, y0), Vector2(x1, yk))
		yan.call(Vector2(x0, yk), Vector2(x0, y0))
		var ark: Array = []
		if kemer:
			var nn := 10
			for i in nn + 1:
				var a := PI * i / nn
				ark.append(Vector2((x0 + x1) * 0.5 + ri * cos(a), yk + ri * sin(a)))
			for i in nn:
				yan.call(ark[i], ark[i + 1])
				var a: Vector2 = ark[i + 1]
				var b: Vector2 = ark[i]
				var ym := (a.y + b.y) * 0.25 + y1 * 0.5
				var ad2: String = kus[0][0]
				for s: Array in sinir:
					if ym < s[1]:
						ad2 = s[2]
						break
				var vf := func(yy: float) -> float: return vv(ad2, yy, ym) if kus.size() == 1 else lerpf(YUZ[ad2][2], YUZ[ad2][1], 0.5 + (yy - ym) * 0.4)
				var uf := func(xx: float) -> float: return uu(ad2, xx + uk, (a.x + b.x) * 0.5 + uk)
				dort(YUZ[ad2][0], P.call(a.x, a.y, 0.0), P.call(b.x, b.y, 0.0), P.call(b.x, y1, 0.0), P.call(a.x, y1, 0.0),
					[Vector2(uf.call(a.x), vf.call(a.y)), Vector2(uf.call(b.x), vf.call(b.y)), Vector2(uf.call(b.x), vf.call(y1)), Vector2(uf.call(a.x), vf.call(y1))],
					[Color(1, .25, 0, 0), Color(1, .25, 0, 0), Color(1, .25, 0, 0), Color(1, .25, 0, 0)])
		else:
			yan.call(Vector2(x1, y1), Vector2(x0, y1))
		var ic: String = q.get("ic", "kara")
		if ic != "":
			var l: Array = LEVHA[ic]
			var a_ := float(q.get("a", 0.0))
			var kb := Color(0.72, 0.2, 0.1, a_)
			var ku := Color(0.55, 0.2, 0.0, a_)
			dort(l[0], P.call(x0, y0, d), P.call(x1, y0, d), P.call(x1, y1, d), P.call(x0, y1, d),
				[Vector2(l[1], l[4]), Vector2(l[3], l[4]), Vector2(l[3], l[2]), Vector2(l[1], l[2])], [kb, kb, ku, ku])
		var pv: String = q.get("pervaz", "")
		if pv == "":
			return
		var pw := float(q.get("pw", 0.14))
		var xf := func(x: float, y: float) -> Transform3D: return Transform3D(Basis(ux, uy, n), o + ux * x + uy * y)
		if kemer:
			_halka(pv, o, ux, uy, n, Vector2((x0 + x1) * 0.5, yk), ri, ri + pw, 0.045, 12)
		else:
			kutu(pv, xf.call((x0 + x1) * 0.5, y1 + pw * 0.5) as Transform3D, Vector3(x1 - x0 + pw * 2.4, pw, 0.14), 0.02)
		for x: float in [x0 - pw * 0.5, x1 + pw * 0.5]:
			kutu(pv, xf.call(x, (y0 + yk) * 0.5) as Transform3D, Vector3(pw, yk - y0, 0.09), 0.015)
		if y0 > 0.3:
			kutu(pv, xf.call((x0 + x1) * 0.5, y0 - 0.06) as Transform3D, Vector3(x1 - x0 + pw * 2.6, 0.12, 0.24), 0.02)

	## Kemer taşları: yarım halka, duvardan `cik` kadar öne
	func _halka(ad: String, o: Vector3, ux: Vector3, uy: Vector3, n: Vector3, c: Vector2, r0: float, r1: float, cik: float, nn: int) -> void:
		var k := Color(1, .2, 0, 0)
		var kk := Color(0.7, .2, 0, 0)
		var sc := float(YUZ[ad][3])
		var va := float(YUZ[ad][2])
		var m := minf((r1 - r0) * sc, bandi(ad) * sc)
		for i in nn:
			var a := PI * i / nn
			var b := PI * (i + 1) / nn
			var p := func(rr: float, aa: float, z: float) -> Vector3: return o + ux * (c.x + rr * cos(aa)) + uy * (c.y + rr * sin(aa)) + n * z
			var ua := a * r1 * sc
			var ub := b * r1 * sc
			dort(YUZ[ad][0], p.call(r0, b, cik), p.call(r0, a, cik), p.call(r1, a, cik), p.call(r1, b, cik), [Vector2(ub, va), Vector2(ua, va), Vector2(ua, va - m), Vector2(ub, va - m)], [k, k, k, k])
			dort(YUZ[ad][0], p.call(r1, b, cik), p.call(r1, a, cik), p.call(r1, a, -0.02), p.call(r1, b, -0.02), [Vector2(ub, va), Vector2(ua, va), Vector2(ua, va - 0.006), Vector2(ub, va - 0.006)], [k, k, kk, kk])
			dort(YUZ[ad][0], p.call(r0, a, cik), p.call(r0, b, cik), p.call(r0, b, -0.02), p.call(r0, a, -0.02), [Vector2(ua, va), Vector2(ub, va), Vector2(ub, va - 0.006), Vector2(ua, va - 0.006)], [k, k, kk, kk])

	## Pahlı kutu: x merkezde, boyut b. Lifli yüzeyde (tahta) damar uzun kenar boyunca gider.
	func kutu(ad: String, x: Transform3D, b: Vector3, pah := 0.02, O := {}) -> void:
		var e := b * 0.5
		var p := minf(pah, minf(e.x, minf(e.y, e.z)) * 0.6)
		var sc := float(YUZ[ad][3])
		var ka := bandi(ad)
		var ofs := r.randf()
		var uofs := r.randf() * 3.0
		var dip: float = O.get("dip", 0.0)
		var kir := func(q: Vector3) -> Color: return Color(float(O.get("ao", 1.0)) * (0.80 if q.y < 0.0 else 1.0), 0.2, dip if q.y < 0.0 else 0.0, 0.0)
		var tekdar := DAR.has(ad)
		for f: Array in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT],
				[Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.RIGHT, Vector3.BACK, Vector3.DOWN]]:
			var hu := absf((f[0] as Vector3).dot(e))
			var hv := absf((f[1] as Vector3).dot(e))
			var hn := absf((f[2] as Vector3).dot(e))
			var cevir := hv > hu
			var uz := maxf(hu, hv) * 2.0
			var ki := minf(hu, hv) * 2.0
			var oran := minf(1.0, ka / maxf(ki, 0.001))
			var bas := ofs * maxf(0.0, ka - ki)
			var UV := func(a: float, c: float) -> Vector2:
				var l := (c if cevir else a) + uz * 0.5
				var t := (a if cevir else c) + ki * 0.5
				var u := (l + uofs) * sc
				if tekdar:
					u = lerpf(DAR[ad][0], DAR[ad][1], l / maxf(uz, 0.001))
				return Vector2(u, lerpf(YUZ[ad][2], YUZ[ad][1], clampf((bas + t * oran) / ka, 0.0, 1.0)))
			var q := [[-hu + p, -hv + p], [hu - p, -hv + p], [hu - p, hv - p], [-hu + p, hv - p]]
			var V: Array = []
			var U: Array = []
			var K: Array = []
			for s: Array in q:
				var l: Vector3 = f[0] * s[0] + f[1] * s[1] + f[2] * hn
				V.append(x * l)
				U.append(UV.call(s[0], s[1]))
				K.append(kir.call(l))
			dort(YUZ[ad][0], V[0], V[1], V[2], V[3], U, K)
		var pv := x.basis
		for i in 3:                              # 12 kenar pahı
			var A: Vector3 = [Vector3.RIGHT, Vector3.UP, Vector3.BACK][i]
			var B: Vector3 = [Vector3.UP, Vector3.BACK, Vector3.RIGHT][i]
			var C: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.UP][i]
			var ha := absf(A.dot(e))
			var hb := absf(B.dot(e))
			var hc := absf(C.dot(e))
			for s: float in [-1.0, 1.0]:
				for t: float in [-1.0, 1.0]:
					var p0 := B * s * (hb - p) + C * t * hc
					var p1 := B * s * hb + C * t * (hc - p)
					var a0 := x * (p0 - A * (ha - p))
					var b0 := x * (p0 + A * (ha - p))
					var c0 := x * (p1 + A * (ha - p))
					var d0 := x * (p1 - A * (ha - p))
					var ul := (ha - p) * 2.0 * sc
					var va: float = lerpf(YUZ[ad][2], YUZ[ad][1], 0.5)
					var u0 := uofs * sc if not tekdar else float(DAR[ad][0])
					var u1 := u0 + ul if not tekdar else float(DAR[ad][1])
					var U := [Vector2(u0, va), Vector2(u1, va), Vector2(u1, va - 0.003), Vector2(u0, va - 0.003)]
					var N0 := (pv * (C * t)).normalized()
					var N1 := (pv * (B * s)).normalized()
					var K := [kir.call(p0), kir.call(p0), kir.call(p1), kir.call(p1)]
					if (b0 - a0).cross(d0 - a0).dot(pv * (B * s + C * t)) > 0.0:
						dort(YUZ[ad][0], a0, b0, c0, d0, U, K, [N0, N0, N1, N1])
					else:
						dort(YUZ[ad][0], b0, a0, d0, c0, U, K, [N0, N0, N1, N1])

	## Silindir ya da koni: a → b. Damar boy yönünde. kapak: uç yüzeyi ("" = yok). KOD: ek köşe rengi
	func silindir(ad: String, a: Vector3, b: Vector3, r0: float, r1: float, nn := 10, kapak := "", O := {}) -> void:
		var z := (b - a).normalized()
		var x := z.cross(Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).normalized()
		var yy := z.cross(x)
		var uz := a.distance_to(b)
		var sc := float(YUZ[ad][3])
		var ofs := r.randf() * 2.0
		var kr: Color = O.get("renk", Color(1, 0.2, 0, 0))
		var tekdar := DAR.has(ad)
		var parca := maxi(1, int(O.get("parca", 1)))
		for s in parca:
			var t0 := float(s) / parca
			var t1 := float(s + 1) / parca
			for i in nn:
				var f0 := float(i) / nn
				var f1 := float(i + 1) / nn
				var n0 := x * cos(TAU * f0) + yy * sin(TAU * f0)
				var n1 := x * cos(TAU * f1) + yy * sin(TAU * f1)
				var V := func(f: float) -> float: return lerpf(YUZ[ad][2], YUZ[ad][1], minf(1.0, TAU * maxf(r0, r1) / bandi(ad) * 0.5) * (1.0 - absf(f * 2.0 - 1.0)))
				var ra := lerpf(r0, r1, t0)
				var rb := lerpf(r0, r1, t1)
				var pa := a.lerp(b, t0)
				var pb := a.lerp(b, t1)
				var ua := (ofs + uz * t0) * sc if not tekdar else lerpf(DAR[ad][0], DAR[ad][1], t0)
				var ub := (ofs + uz * t1) * sc if not tekdar else lerpf(DAR[ad][0], DAR[ad][1], t1)
				dort(YUZ[ad][0], pa + n1 * ra, pb + n1 * rb, pb + n0 * rb, pa + n0 * ra, [Vector2(ua, V.call(f1)), Vector2(ub, V.call(f1)), Vector2(ub, V.call(f0)), Vector2(ua, V.call(f0))], [kr, kr, kr, kr], [n1, n1, n0, n0])
		if kapak == "":
			return
		for w: Array in [[a, r0, -z], [b, r1, z]]:
			var P: Array = []
			for i in nn:
				var f := TAU * i / nn
				P.append((w[0] as Vector3) + (x * cos(f) + yy * sin(f)) * float(w[1]))
			fan(kapak, P, w[2], kr)

	## Düzlemsel dışbükey çokgen; n'e bakar
	func fan(ad: String, P: Array, n: Vector3, k := Color(1, .2, 0, 0)) -> void:
		var c := Vector3.ZERO
		for p: Vector3 in P:
			c += p
		c /= P.size()
		var ux := (n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT)).normalized()
		var uy := n.cross(ux)
		var sc := float(YUZ[ad][3])
		var vm := (float(YUZ[ad][1]) + float(YUZ[ad][2])) * 0.5
		var um := 0.0 if not DAR.has(ad) else (float(DAR[ad][0]) + float(DAR[ad][1])) * 0.5
		var hv := bandi(ad) * sc * 0.49
		var hu := 1e6 if not DAR.has(ad) else (float(DAR[ad][1]) - float(DAR[ad][0])) * 0.49
		var U := func(p: Vector3) -> Vector2: return Vector2(um + clampf((p - c).dot(ux) * sc, -hu, hu), vm + clampf((p - c).dot(uy) * sc, -hv, hv))
		for i in P.size():
			var a: Vector3 = P[i]
			var b: Vector3 = P[(i + 1) % P.size()]
			if (a - c).cross(b - c).dot(n) < 0.0:
				var t := a
				a = b
				b = t
			dort(YUZ[ad][0], c, a, b, c, [U.call(c), U.call(a), U.call(b), U.call(c)], [k, k, k, k], [n, n, n, n])

	## Kabartma: 2B çokgen (x sağ, y yukarı), arkası x düzleminde, `kal` öne çıkar, kenarı `pah` eğimli
	func kabart(ad: String, x: Transform3D, C: PackedVector2Array, kal: float, pah: float, k := Color(1, .2, 0, 0)) -> void:
		if Geometry2D.is_polygon_clockwise(C):
			C.reverse()
		var n := C.size()
		var I := PackedVector2Array()
		for i in n:
			var a := (C[i] - C[(i + n - 1) % n]).normalized()
			var b := (C[(i + 1) % n] - C[i]).normalized()
			var m := (Vector2(-a.y, a.x) + Vector2(-b.y, b.x))
			I.append(C[i] + m.normalized() * pah if m.length() > 0.05 else C[i])
		var T := Geometry2D.triangulate_polygon(I)
		if T.is_empty():
			I = C.duplicate()
			T = Geometry2D.triangulate_polygon(I)
		var sc := float(YUZ[ad][3]) if YUZ.has(ad) else 0.0
		var L: Array = LEVHA.get(ad, [])
		var mal: String = YUZ[ad][0] if L.is_empty() else L[0]
		var U := func(p: Vector2) -> Vector2:
			if not L.is_empty():
				return Vector2(lerpf(L[1], L[3], 0.5 + 0.45 * sin(p.x * 2.1)), lerpf(L[4], L[2], 0.5 + 0.45 * sin(p.y * 2.3)))
			return Vector2(p.x * sc, vv(ad, p.y + 40.0, p.y + 40.0))
		var nz := x.basis.z.normalized()
		for t in range(0, T.size(), 3):
			var a := I[T[t]]
			var b := I[T[t + 1]]
			var c := I[T[t + 2]]
			if (b - a).cross(c - a) < 0.0:
				var g := b
				b = c
				c = g
			dort(mal, x * Vector3(a.x, a.y, kal), x * Vector3(b.x, b.y, kal), x * Vector3(c.x, c.y, kal), x * Vector3(a.x, a.y, kal), [U.call(a), U.call(b), U.call(c), U.call(a)], [k, k, k, k], [nz, nz, nz, nz])
		var ka := Color(k.r * 0.62, k.g, k.b, k.a)
		for i in n:
			var j := (i + 1) % n
			dort(mal, x * Vector3(C[i].x, C[i].y, 0), x * Vector3(C[j].x, C[j].y, 0), x * Vector3(I[j].x, I[j].y, kal), x * Vector3(I[i].x, I[i].y, kal), [U.call(C[i]), U.call(C[j]), U.call(I[j]), U.call(I[i])], [ka, ka, k, k])

	## Beşik çatı: sırt z boyunca; eğik iki yüz, saçak kalınlığı, mahya kiremidi. y0: duvar üstü, yuk: sırt yüksekliği
	func besik(x0: float, x1: float, z0: float, z1: float, y0: float, yuk: float, sac := 0.3, ad := "kiremit") -> void:
		var xm := (x0 + x1) * 0.5
		var yar := (x1 - x0) * 0.5
		var eg := yuk / yar
		var uz := sqrt(yar * yar + yuk * yuk) * (1.0 + sac / yar)
		for s: float in [-1.0, 1.0]:
			var ea := Vector3(xm + s * (yar + sac), y0 - eg * sac, 0)
			var uy := Vector3(-s * yar, yuk, 0).normalized()
			var ux := Vector3(0, 0, -s)
			var zb := z1 + sac * 0.6 if s > 0.0 else z0 - sac * 0.6
			var o := Vector3(ea.x, ea.y + 0.09, zb)
			var w := z1 - z0 + sac * 1.2
			duvar(ad, o, ux, uy, w, uz)
			kutu("karatahta", Transform3D(Basis.IDENTITY, Vector3(ea.x - s * 0.04, ea.y + 0.03, (z0 + z1) * 0.5)), Vector3(0.10, 0.12, w), 0.015)
			for zz: float in [z0 - sac * 0.6, z1 + sac * 0.6]:
				var bs := Basis(Vector3(0, 0, 1), atan2(uy.y, uy.x))
				kutu("karatahta", Transform3D(bs, Vector3(ea.x, ea.y + 0.02, zz) + uy * uz * 0.5), Vector3(uz, 0.13, 0.06), 0.012)
		var m := int((z1 - z0 + sac) / 0.42)
		for i in m:
			var za := z0 - sac * 0.5 + (i + 0.0) * (z1 - z0 + sac) / m
			silindir(ad, Vector3(xm, y0 + yuk + 0.055, za), Vector3(xm, y0 + yuk + 0.075, za + (z1 - z0 + sac) / m * 1.06), 0.11, 0.095, 7)

	## Kırma ya da piramit çatı: taban dikdörtgeni, tepe noktası (ya da kısa sırt sz)
	func kirma(x0: float, x1: float, z0: float, z1: float, y0: float, yuk: float, sac := 0.25, ad := "kiremit") -> void:
		var a := Vector3(x0 - sac, y0, z0 - sac)
		var b := Vector3(x1 + sac, y0, z0 - sac)
		var c := Vector3(x1 + sac, y0, z1 + sac)
		var d := Vector3(x0 - sac, y0, z1 + sac)
		var gx := (x1 - x0) * 0.5 + sac
		var gz := (z1 - z0) * 0.5 + sac
		var m := Vector3((x0 + x1) * 0.5, y0 + yuk, (z0 + z1) * 0.5)
		var t0 := m - Vector3(maxf(0.0, gx - gz), 0, maxf(0.0, gz - gx))
		var t1 := m + Vector3(maxf(0.0, gx - gz), 0, maxf(0.0, gz - gx))
		var ge: bool = gx > gz
		for q: Array in [[d, c, t1, t0 if ge else t1], [c, b, t0 if not ge else t1, t1], [b, a, t0, t1 if ge else t0], [a, d, t1 if not ge else t0, t0]]:
			_egik(ad, q[0], q[1], q[2], q[3])
		for q: Array in [[d, c], [c, b], [b, a], [a, d]]:
			var o: Vector3 = (q[0] + q[1]) * 0.5
			var ux: Vector3 = (q[1] - q[0]).normalized()
			kutu("karatahta", Transform3D(Basis(ux, Vector3.UP, ux.cross(Vector3.UP)), o - Vector3(0, 0.05, 0)), Vector3((q[1] - q[0]).length(), 0.12, 0.09), 0.015)
		for q: Array in [[d, t0 if ge else t1], [c, t1], [b, t1 if ge else t0], [a, t0]]:
			silindir(ad, (q[0] as Vector3) + Vector3(0, 0.03, 0), (q[1] as Vector3) + Vector3(0, 0.06, 0), 0.10, 0.09, 6, "", {"parca": 6})
		if t0.distance_to(t1) > 0.1:
			silindir(ad, t0 + Vector3(0, 0.05, 0), t1 + Vector3(0, 0.05, 0), 0.10, 0.10, 6, "", {"parca": 5})

	## Eğik yamuk (a, b taban; c, d üst), kiremit sırası yatay gider
	func _egik(ad: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		var ux := (b - a).normalized()
		var n := (c - a).cross(d - b).normalized()
		var uy := n.cross(ux)
		var sc := float(YUZ[ad][3])
		var H := maxf((d - a).dot(uy), (c - a).dot(uy))
		var S := bandi(ad)
		var nk := maxi(1, ceili(H / S))
		for i in nk:
			var h0 := i * S
			var h1 := minf(H, (i + 1) * S)
			var L0 := a.lerp(d, h0 / H)
			var R0 := b.lerp(c, h0 / H)
			var L1 := a.lerp(d, h1 / H)
			var R1 := b.lerp(c, h1 / H)
			var hm := (h0 + h1) * 0.5
			var U := func(p: Vector3, hh: float) -> Vector2: return Vector2((p - a).dot(ux) * sc, vv(ad, hh, hm))
			var k := Color(1, .2, 0, 0)
			dort(YUZ[ad][0], L0, R0, R1, L1, [U.call(L0, h0), U.call(R0, h0), U.call(R1, h1), U.call(L1, h1)], [k, k, k, k])

	## Tonoz sırtı (dışı sıvalı): z boyunca, kesiti basık yay. Uçları yay biçimli yüzle kapanır
	func tonoz(ad: String, x0: float, x1: float, z0: float, z1: float, y0: float, yuk: float, nn := 10) -> void:
		var xm := (x0 + x1) * 0.5
		var ra := (x1 - x0) * 0.5
		var P: Array = []
		var N: Array = []
		for i in nn + 1:
			var a := PI * i / nn
			P.append(Vector3(xm + ra * cos(a), y0 + yuk * sin(a), 0))
			N.append(Vector3(cos(a) * yuk, sin(a) * ra, 0).normalized())
		var t := 0.0
		var k := Color(1, .3, 0, 0)
		for i in nn:
			var a: Vector3 = P[i]
			var b: Vector3 = P[i + 1]
			var g := a.distance_to(b)
			var v0 := vv(ad, t, t + g * 0.5)
			var v1 := vv(ad, minf(t + g, (floorf((t + g * 0.5) / bandi(ad)) + 1.0) * bandi(ad)), t + g * 0.5)
			var sc := float(YUZ[ad][3])
			var A := Vector3(0, 0, z1)
			var B := Vector3(0, 0, z0)
			dort(YUZ[ad][0], a + A, a + B, b + B, b + A, [Vector2(z1 * sc, v0), Vector2(z0 * sc, v0), Vector2(z0 * sc, v1), Vector2(z1 * sc, v1)], [k, k, k, k], [N[i], N[i], N[i + 1], N[i + 1]])
			t += g
		for s: float in [1.0, -1.0]:
			var z := z1 if s > 0.0 else z0
			var Q: Array = []
			for p: Vector3 in P:
				Q.append(Vector3(p.x, p.y, z))
			fan(ad, Q, Vector3(0, 0, s), k)

	## Basamaklar: o ilk basamağın alt dış köşesi (sol ön), yon çıkış yönü, yan genişlik yönü
	func basamak(ad: String, o: Vector3, yn: Vector3, yan: Vector3, en: float, n: int, bas: float, rih: float, dolu := true) -> void:
		var up := Vector3.UP
		for i in n:
			var h := rih * (i + 1)
			var c := o + yn * (bas * (i + 0.5)) + yan * en * 0.5
			var alt := 0.0 if dolu else maxf(0.0, h - rih * 1.9)
			var b := Basis(yn, up, yn.cross(up))
			kutu(ad, Transform3D(b, c + up * (h - rih * 0.5 + 0.0)), Vector3(bas + 0.02, rih, en), 0.018, {"dip": 0.35 if i == 0 else 0.12})
			if h - rih > alt + 0.02:
				kutu(ad, Transform3D(b, c + up * (alt + (h - rih - alt) * 0.5)), Vector3(bas + 0.004, h - rih - alt, en - 0.03), 0.0)

	static var _bil := {}

	## Parçanın bağlı bileşenleri: [[malzeme, AABB, diziler]]
	static func bilesen(parca: String) -> Array:
		if _bil.has(parca):
			return _bil[parca]
		var o: Array = []
		var m := Kit.ag(parca, 0)
		for s in (m.get_surface_count() if m != null else 0):
			var mal := ""
			for q: String in Kit._mal:
				if Kit._mal[q] == m.surface_get_material(s):
					mal = q.get_slice("|", 1)
			var a := m.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var ata := PackedInt32Array()
			ata.resize(v.size())
			var bir := {}
			for i in v.size():
				var k := Vector3i((v[i] * 500.0).round())
				if not bir.has(k):
					bir[k] = i
				ata[i] = bir[k]
			for t in range(0, ix.size(), 3):
				var p := _kok(ata, ix[t])
				for q in [1, 2]:
					var r := _kok(ata, ix[t + q])
					if r != p:
						ata[r] = p
			var g := {}
			for t in range(0, ix.size(), 3):
				var p := _kok(ata, ix[t])
				if not g.has(p):
					g[p] = []
				for q in 3:
					g[p].append(ix[t + q])
			for p: int in g:
				var yer := {}
				var A := Yz.new()
				var kt := AABB(v[int(g[p][0])], Vector3.ZERO)
				for i: int in g[p]:
					if not yer.has(i):
						yer[i] = A.v.size()
						kt = kt.expand(v[i])
						A.v.append(v[i])
						A.n.append(a[Mesh.ARRAY_NORMAL][i])
						for w in 4:
							A.t.append(a[Mesh.ARRAY_TANGENT][i * 4 + w] if a[Mesh.ARRAY_TANGENT] != null else [1.0, 0.0, 0.0, 1.0][w])
						A.c.append(a[Mesh.ARRAY_COLOR][i] if a[Mesh.ARRAY_COLOR] != null else Color(1, 0, 0, 0))
						A.u.append(a[Mesh.ARRAY_TEX_UV][i] if a[Mesh.ARRAY_TEX_UV] != null else Vector2.ZERO)
						A.w.append(a[Mesh.ARRAY_TEX_UV2][i] if a[Mesh.ARRAY_TEX_UV2] != null else Vector2.ZERO)
					A.i.append(yer[i])
				o.append([mal, kt, A])
		_bil[parca] = o
		return o


	static func _kok(ata: PackedInt32Array, i: int) -> int:
		while ata[i] != i:
			i = ata[i]
		return i

	## Kit parçasından bileşen: kutulardan birinin içine giren bileşenler x ile taşınır (malzemesi aynı kalır)
	func topla(parca: String, kutular: Array, x := Transform3D.IDENTITY, atla := ["p14_s"]) -> int:
		var say := 0
		for b: Array in bilesen(parca):
			if b[0] in atla or not kutular.any(func(k: AABB) -> bool: return k.grow(0.01).encloses(b[1])):
				continue
			var L := _y(b[0])
			var bas: int = L.v.size()
			var A: Yz = b[2]
			for p: Vector3 in A.v:
				L.v.append(x * p)
			var nb := x.basis.inverse().transposed()
			for p: Vector3 in A.n:
				L.n.append((nb * p).normalized())
			var tt := A.t
			for i in range(0, tt.size(), 4):
				var q := (x.basis * Vector3(tt[i], tt[i + 1], tt[i + 2])).normalized()
				for w: float in [q.x, q.y, q.z, tt[i + 3]]:
					L.t.append(w)
			L.c.append_array(A.c)
			L.u.append_array(A.u)
			L.w.append_array(A.w)
			for i: int in A.i:
				L.i.append(bas + i)
			say += 1
		if say == 0:
			push_error("S2KIYI topla boş " + parca)
		return say

	func ag() -> ArrayMesh:
		var m := ArrayMesh.new()
		for mal: String in y:
			var L: Yz = y[mal]
			var a: Array = []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = L.v
			a[Mesh.ARRAY_NORMAL] = L.n
			a[Mesh.ARRAY_TANGENT] = L.t
			a[Mesh.ARRAY_COLOR] = L.c
			a[Mesh.ARRAY_TEX_UV] = L.u
			a[Mesh.ARRAY_TEX_UV2] = L.w
			a[Mesh.ARRAY_INDEX] = L.i
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			m.surface_set_material(m.get_surface_count() - 1, Kit.malzeme("p12", mal))
		return m

	## Kitin çalışma zamanı dizinine yaz. uzk: [gölgeli yakın kademe sınırı, _, görünürlük sonu (0 = hep)]
	func yaz(ad: String, uzk := [30.0, 90.0, 230.0], ek := {}) -> void:
		var m := ag()
		var k := m.get_aabb()
		var n := 0
		for mal: String in y:
			n += (y[mal] as Yz).i.size() / 3
		var e := {"alt": [k.position.x, k.position.y, k.position.z], "ust": [k.end.x, k.end.y, k.end.z]}
		e.merge(ek, true)
		Kit._dizin[ad] = ["p14", {"ad": ad, "aile": "p12", "dosya": {}, "ucgen": {"k0": n, "k2": n}, "kademe_m": uzk, "ek": e}]
		Kit._ag["p14/%s|0" % ad] = m
		Kit._ag["p14/%s|2" % ad] = m


static func _k(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> AABB:
	return AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))


static func _t(x: float, y: float, z: float, don := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(don)), Vector3(x, y, z))


# ================================================================ kit kümelerinden ayrılan yükler

static func _yukler() -> void:
	for q: Array in [["s2_fici", "galata_yuk_a", _k(-1.09, -0.02, 0.28, -0.41, 0.88, 0.96), _t(0.75, 0, -0.62)],
			["s2_fici_kucuk", "galata_yuk_a", _k(-1.74, -0.02, 0.26, -1.16, 0.68, 0.84), _t(1.45, 0, -0.55)],
			["s2_fici_yatik", "galata_yuk_a", _k(-1.90, -0.15, -1.25, -0.10, 1.50, 0.26), _t(1.0, 0, 0.49)],
			["s2_balya", "galata_yuk_a", _k(0.0, -0.05, -1.10, 2.10, 1.40, 1.15), _t(-1.0, 0, 0)],
			["s2_kup_buyuk", "galata_yuk_b", _k(1.23, -0.05, 0.28, 1.67, 1.2, 0.72), _t(-1.45, 0, -0.5)],
			["s2_kup_kucuk", "galata_yuk_b", _k(0.66, -0.05, 0.33, 1.24, 1.2, 0.91), _t(-0.95, 0, -0.62)],
			["s2_amfora_raf", "galata_yuk_b", _k(0.55, -0.05, -0.66, 1.70, 1.2, 0.16), _t(-1.12, 0, 0.25)],
			["s2_amfora", "galata_yuk_b", _k(-0.47, -0.05, -0.08, 0.49, 1.2, 0.37), _t(0, 0, -0.15)],
			["s2_yuk_a", "galata_rihtim_yuk", _k(-13.45, 1.0, -7.62, -10.95, 2.6, -6.44), _t(12.2, -1.19, 7.03)],
			["s2_yuk_b", "galata_rihtim_yuk", _k(-1.95, 1.0, -2.50, -0.20, 2.7, -0.80), _t(1.07, -1.20, 1.65)],
			["s2_yuk_c", "galata_rihtim_yuk", _k(-4.38, 1.0, -4.45, -2.72, 2.7, -2.70), _t(3.55, -1.20, 3.57)],
			["s2_yuk_d", "galata_rihtim_yuk", _k(0.72, 1.0, -4.30, 2.37, 2.7, -2.57), _t(-1.54, -1.20, 3.43)],
			["s2_yuk_e", "galata_rihtim_yuk", _k(-6.73, 1.0, -3.18, -4.46, 2.7, -0.62), _t(5.6, -1.20, 1.9)],
			["s2_cuval", "galata_rihtim_yuk", _k(-8.03, 1.0, -7.12, -6.19, 2.0, -6.01), _t(7.1, -1.20, 6.56)],
			["s2_halat", "galata_rihtim_yuk", _k(6.20, 1.0, -1.95, 7.00, 1.6, -0.55), _t(-6.6, -1.20, 1.25)],
			["s2_tezgah_kuru", "galata_rihtim_yuk", _k(6.69, 1.0, -6.67, 9.11, 2.2, -4.82), _t(-7.9, -1.17, 5.75)],
			["s2_ag_kuru", "galata_rihtim_yuk", _k(-17.44, 1.0, -7.0, -14.06, 3.4, -6.6), _t(15.75, -1.20, 6.81)],
			["s2_balik_kasa", "galata_rihtim_yuk", _k(-17.76, 1.0, -6.44, -15.70, 1.7, -5.0), _t(16.73, -1.20, 5.72)]]:
		var a := Ag.new()
		a.topla(q[1], [q[2]], q[3])
		a.yaz(q[0])


# ================================================================ odun, tomruk, fıçıcı

static func _tomruk(a: Ag, x: Transform3D, uzun := true) -> void:
	# tomruk: ekseni z, ortası sıfırda; kabuklu ya da soyulmuş, hafif sivrilir
	var boy := 3.0 if uzun else 1.15
	var r0 := a.r.randf_range(0.25, 0.285)
	var ton := a.r.randf_range(0.72, 1.0)
	var soyuk := a.r.randf() < 0.35
	var egri := Vector3(a.r.randf_range(-0.03, 0.03), a.r.randf_range(-0.02, 0.02), 0)
	var ad := "asi" if soyuk else "kabuk"
	var o := {"renk": Color(ton * (0.86 if soyuk else 1.0), 0.2, 0.15 if soyuk else 0.0, 0)}
	a.silindir(ad, x * Vector3(0, 0, -boy), x * egri, r0, r0 - 0.012, 11, "", o)
	a.silindir(ad, x * egri, x * Vector3(0, 0, boy), r0 - 0.012, r0 - 0.035, 11, "", o)
	for s: float in [-1.0, 1.0]:                 # kesik uç: açık renk halka, ortası koyu öz
		var P: Array = []
		var P2: Array = []
		var rr := r0 if s < 0.0 else r0 - 0.035
		for k in 11:
			var f := TAU * k / 11.0
			P.append(x * Vector3(cos(f) * rr, sin(f) * rr, boy * s))
			P2.append(x * Vector3(cos(f) * rr * 0.13, sin(f) * rr * 0.13, (boy + 0.004) * s))
		a.fan("asi", P, (x.basis * Vector3(0, 0, s)).normalized(), Color(0.95, 0.2, 0, 0))
		a.fan("asi", P2, (x.basis * Vector3(0, 0, s)).normalized(), Color(0.55, 0.2, 0, 0))


static func _ahsap() -> void:
	var a := Ag.new()
	_tomruk(a, Transform3D(Basis.IDENTITY, Vector3(0, 0.24, 0)))
	a.yaz("s2_tomruk", [30.0, 90.0, 260.0])
	# tomruk istifi: 5 + 4 + 3 + 2, iki yanında kazık
	a = Ag.new(3)
	for kat in 4:
		for i in 5 - kat:
			var x := (i - (4 - kat) * 0.5) * 0.51
			_tomruk(a, Transform3D(Basis(Vector3.BACK, a.r.randf() * TAU) if a.r.randf() < 0.5 else Basis(Vector3.UP, PI) * Basis(Vector3.BACK, a.r.randf() * TAU), Vector3(x, 0.25 + kat * 0.44, a.r.randf_range(-0.22, 0.22))))
	for z: float in [-1.9, 1.9]:
		for s: float in [-1.0, 1.0]:
			a.silindir("karatahta", Vector3(s * 1.42, -0.4, z), Vector3(s * 1.47, 1.25, z), 0.07, 0.055, 7, "tahta")
	a.yaz("s2_tomruk_istif", [45.0, 120.0, 0.0], {"carp": [[0, 0.95, 0, 2.7, 1.9, 6.0, 0.0]]})
	# sal: 9 tomruk yan yana, üstünde iki çapraz, halat sargıları ve kürek yatağı
	a = Ag.new(8)
	for i in 10:
		_tomruk(a, Transform3D(Basis(Vector3.UP, a.r.randf_range(-0.015, 0.015) + (PI if i % 2 == 0 else 0.0)) * Basis(Vector3.BACK, a.r.randf() * TAU), Vector3((i - 4.5) * 0.53, a.r.randf_range(-0.03, 0.03), a.r.randf_range(-0.35, 0.35))))
	for z: float in [-2.1, 0.1, 2.2]:
		a.silindir("karatahta", Vector3(-2.75, 0.34, z), Vector3(2.75, 0.33, z + 0.05), 0.135, 0.12, 9, "tahta", {"parca": 4})
		for i in 9:
			var x := (i - 4.0) * 0.53
			for s: float in [-1.0, 1.0]:
				a.silindir("halat", Vector3(x - 0.12, 0.16, z + s * 0.22), Vector3(x - 0.02, 0.47, z + s * 0.09), 0.022, 0.022, 5)
				a.silindir("halat", Vector3(x - 0.02, 0.47, z + s * 0.09), Vector3(x + 0.03, 0.47, z - s * 0.09), 0.022, 0.022, 5)
				a.silindir("halat", Vector3(x + 0.03, 0.47, z - s * 0.09), Vector3(x + 0.13, 0.16, z - s * 0.22), 0.022, 0.022, 5)
	a.yaz("s2_sal", [60.0, 150.0, 0.0])
	# yarma odun istifi: kazıklar arasında 3 m × 1,5 m, ağzı öne
	a = Ag.new(12)
	for kat in 9:
		for i in 17:
			var x := -1.42 + i * 0.178 + (0.09 if kat % 2 == 1 else 0.0) + a.r.randf_range(-0.015, 0.015)
			var y := 0.09 + kat * 0.158 + a.r.randf_range(-0.012, 0.012)
			if kat == 8 and a.r.randf() < 0.35:
				continue
			var ra := a.r.randf_range(0.075, 0.098)
			var z := a.r.randf_range(-0.07, 0.07)
			a.silindir("karatahta", Vector3(x, y, -0.48 + z), Vector3(x, y, 0.48 + z), ra, ra, 5 + a.r.randi() % 2, "tahta", {"renk": Color(a.r.randf_range(0.72, 1.0), 0.2, 0.0, 0.0)})
	for x: float in [-1.60, 1.62]:
		for z: float in [-0.33, 0.33]:
			a.silindir("karatahta", Vector3(x, -0.4, z), Vector3(x * 1.02, 1.72, z), 0.055, 0.045, 7, "tahta")
	a.yaz("s2_odun_istif", [35.0, 100.0, 0.0], {"carp": [[0, 0.75, 0, 3.3, 1.5, 1.05, 0.0]]})
	# kömür yığını: pütürlü yamaç ve üstünde iri parçalar
	a = Ag.new(21)
	_yigin(a, "siyah", 2.1, 1.25, 9, 26)
	for i in 260:
		var f := a.r.randf() * TAU
		var u := sqrt(a.r.randf()) * 2.25
		var p := Vector3(cos(f) * u, maxf(0.03, _yh(u, 2.1, 1.25)), sin(f) * u)
		var d := (Basis(Vector3.UP, a.r.randf() * TAU) * Basis(Vector3.RIGHT, a.r.randf_range(-0.9, 0.9))) * Vector3(0, 0, a.r.randf_range(0.09, 0.24))
		var ra := a.r.randf_range(0.035, 0.075)
		a.silindir("siyah", p - d, p + d, ra, ra * a.r.randf_range(0.7, 1.0), 5, "siyah", {"renk": Color(a.r.randf_range(0.7, 1.0), 0.0, 0.0, 0.0)})
	a.yaz("s2_komur", [40.0, 120.0, 0.0], {"carp": [[0, 0.5, 0, 3.0, 1.0, 3.0, 0.0]]})
	# fıçı tahtası (çıta) kulesi: kat kat çapraz, kurumaya bırakılmış
	a = Ag.new(17)
	for kat in 26:
		for i in 5:
			var t := (i - 2.0) * 0.19 + a.r.randf_range(-0.012, 0.012)
			var b := Basis(Vector3.UP, (PI * 0.5 if kat % 2 == 1 else 0.0) + a.r.randf_range(-0.02, 0.02))
			a.kutu("tahta", Transform3D(b, b * Vector3(0, 0, t) + Vector3(0, 0.05 + kat * 0.062, 0)), Vector3(a.r.randf_range(0.96, 1.06), 0.028, 0.12), 0.006)
	a.yaz("s2_cita_kule", [30.0, 90.0, 260.0], {"carp": [[0, 0.8, 0, 1.0, 1.6, 1.0, 0.0]]})
	# yarım fıçı: çıtalar üstte çemberde toplanmış, altta açık
	a = Ag.new(9)
	for i in 18:
		var f := TAU * i / 18.0
		var n := Vector3(cos(f), 0, sin(f))
		var tg := Vector3(-sin(f), 0, cos(f))
		for q: Array in [[0.0, 0.46, 0.45, 0.385], [0.45, 0.385, 0.92, 0.29]]:
			var p0: Vector3 = n * float(q[1]) + Vector3(0, q[0], 0)
			var p1: Vector3 = n * float(q[3]) + Vector3(0, q[2], 0)
			var uy: Vector3 = (p1 - p0).normalized()
			a.kutu("tahta", Transform3D(Basis(tg, uy, tg.cross(uy)), (p0 + p1) * 0.5), Vector3(0.105, p0.distance_to(p1) + 0.01, 0.024), 0.005)
	_cember(a, "pas", 0.315, 0.86, 0.03)
	_cember(a, "pas", 0.375, 0.56, 0.03)
	a.yaz("s2_fici_yarim")
	# çember askısı: üç çubukta demir çemberler
	a = Ag.new(4)
	for x: float in [-0.95, 0.95]:
		a.silindir("karatahta", Vector3(x, -0.35, 0), Vector3(x, 1.95, 0), 0.055, 0.05, 7, "tahta")
	a.silindir("karatahta", Vector3(-1.1, 1.82, 0), Vector3(1.1, 1.82, 0), 0.045, 0.045, 7, "tahta")
	for i in 9:
		var ra := a.r.randf_range(0.26, 0.40)
		_cember_dik(a, "pas", Vector3(-0.8 + i * 0.2, 1.80 - ra, a.r.randf_range(-0.03, 0.03)), ra, a.r.randf_range(0.9, 1.35))
	a.yaz("s2_cember_aski")
	# kereste istifi: aralık çıtalı 6 kat kalas
	a = Ag.new(31)
	for x: float in [-1.6, 0.0, 1.6]:
		a.kutu("karatahta", _t(x, 0.07, 0), Vector3(0.14, 0.16, 1.5), 0.02)
	for kat in 7:
		for i in 6:
			a.kutu("tahta", Transform3D(Basis(Vector3.UP, a.r.randf_range(-0.012, 0.012)), Vector3(a.r.randf_range(-0.12, 0.12), 0.18 + kat * 0.105, -0.6 + i * 0.24)), Vector3(a.r.randf_range(4.0, 4.5), 0.055, 0.21), 0.008)
		if kat < 6:
			for x: float in [-1.5, 0.1, 1.55]:
				a.kutu("karatahta", _t(x, 0.232 + kat * 0.105, 0), Vector3(0.05, 0.045, 1.42), 0.005)
	a.yaz("s2_kereste", [30.0, 90.0, 300.0], {"carp": [[0, 0.45, 0, 4.2, 0.9, 1.5, 0.0]]})


static func _yh(u: float, ra: float, h: float) -> float:
	return h * pow(maxf(0.0, 1.0 - pow(u / ra, 1.35)), 0.92)


## Pütürlü yığın: halka halka
static func _yigin(a: Ag, ad: String, ra: float, h: float, hal: int, nn: int) -> void:
	var g := FastNoiseLite.new()
	g.seed = 5
	g.frequency = 0.9
	var P := func(i: int, k: int) -> Vector3:
		var f := TAU * (k % nn) / nn
		var u := ra * i / hal
		var x := cos(f) * u
		var z := sin(f) * u
		var s := 0.14 * h * g.get_noise_2d(x * 2.0, z * 2.0)
		return Vector3(x * (1.0 + 0.12 * g.get_noise_2d(cos(f) * 2.0, sin(f) * 2.0 + 9.0)), -0.12 if i == hal else maxf(0.0, _yh(u, ra, h) + s), z)
	for i in hal:
		for k in nn:
			var p0: Vector3 = P.call(i + 1, k + 1)
			var p1: Vector3 = P.call(i + 1, k)
			var p2: Vector3 = P.call(i, k)
			var p3: Vector3 = P.call(i, k + 1)
			var u0 := lerpf(DAR[ad][0], DAR[ad][1], 0.5 + 0.30 * sin(k * 1.0))
			var u1 := lerpf(DAR[ad][0], DAR[ad][1], 0.5 + 0.30 * sin((k + 1) * 1.0))
			var v0 := lerpf(YUZ[ad][2], YUZ[ad][1], 0.1 + 0.8 * absf(sin(i * 1.7)))
			var v1 := lerpf(YUZ[ad][2], YUZ[ad][1], 0.1 + 0.8 * absf(sin((i + 1) * 1.7)))
			var c := Color(0.86, 0, 0, 0)
			if i == 0:
				a.dort(YUZ[ad][0], p0, p1, p2, p2, [Vector2(u1, v1), Vector2(u0, v1), Vector2(u0, v0), Vector2(u0, v0)], [c, c, c, c])
			else:
				a.dort(YUZ[ad][0], p0, p1, p2, p3, [Vector2(u1, v1), Vector2(u0, v1), Vector2(u0, v0), Vector2(u1, v0)], [c, c, c, c])


static func _cember(a: Ag, ad: String, ra: float, y: float, en: float) -> void:
	for i in 20:
		var f0 := TAU * i / 20.0
		var f1 := TAU * (i + 1) / 20.0
		var n0 := Vector3(cos(f0), 0, sin(f0))
		var n1 := Vector3(cos(f1), 0, sin(f1))
		var k := Color(1, 0, 0, 0)
		var U := [Vector2(0.96, 0.80), Vector2(0.99, 0.80), Vector2(0.99, 0.79), Vector2(0.96, 0.79)]
		var h := Vector3(0, en, 0)
		a.dort(YUZ[ad][0], n1 * ra + Vector3(0, y - en, 0), n0 * ra + Vector3(0, y - en, 0), n0 * (ra - 0.006) + Vector3(0, y, 0) + h, n1 * (ra - 0.006) + Vector3(0, y, 0) + h, U, [k, k, k, k], [n1, n0, n0, n1])


static func _cember_dik(a: Ag, ad: String, c: Vector3, ra: float, don: float) -> void:
	var b := Basis(Vector3.UP, don)
	var k := Color(1, 0, 0, 0)
	var U := [Vector2(0.96, 0.80), Vector2(0.99, 0.80), Vector2(0.99, 0.79), Vector2(0.96, 0.79)]
	for i in 18:
		var n0 := Vector3(cos(TAU * i / 18.0), sin(TAU * i / 18.0), 0)
		var n1 := Vector3(cos(TAU * (i + 1) / 18.0), sin(TAU * (i + 1) / 18.0), 0)
		var z := Vector3(0, 0, 0.022)
		a.dort(YUZ[ad][0], c + b * (n0 * ra + z), c + b * (n0 * ra - z), c + b * (n1 * ra - z), c + b * (n1 * ra + z), U, [k, k, k, k])
		a.dort(YUZ[ad][0], c + b * (n0 * (ra - 0.008) - z), c + b * (n0 * (ra - 0.008) + z), c + b * (n1 * (ra - 0.008) + z), c + b * (n1 * (ra - 0.008) - z), U, [k, k, k, k])
		a.dort(YUZ[ad][0], c + b * (n0 * (ra - 0.008) + z), c + b * (n0 * ra + z), c + b * (n1 * ra + z), c + b * (n1 * (ra - 0.008) + z), U, [k, k, k, k])


# ================================================================ ağ (balıkçı)

const AG_U := [0.6235, 0.6875]
const AG_V := [0.868, 0.992]

## Sarkan ağ yüzeyi: f(s, t) → nokta; s boy, t yükseklik; bir atlas karesi en_m × 1,94·en_m
static func _ag_yuz(a: Ag, f: Callable, boy: float, yuk: float, kare := 0.95) -> void:
	var nu := maxi(2, ceili(boy / kare * 2.0))
	var nv := maxi(2, ceili(yuk / (kare * 1.94) * 4.0))
	var U := func(i: int) -> float: return lerpf(AG_U[0], AG_U[1], absf(fposmod(i * 0.5, 2.0) - 1.0))
	var V := func(j: int) -> float: return lerpf(AG_V[1], AG_V[0], absf(fposmod(j * 0.25, 2.0) - 1.0))
	var k := Color(1, 0.1, 0, 0)
	for i in nu:
		for j in nv:
			var P := [f.call(float(i) / nu, float(j) / nv), f.call(float(i + 1) / nu, float(j) / nv), f.call(float(i + 1) / nu, float(j + 1) / nv), f.call(float(i) / nu, float(j + 1) / nv)]
			a.dort("p14_k", P[0], P[1], P[2], P[3], [Vector2(U.call(i), V.call(j)), Vector2(U.call(i + 1), V.call(j)), Vector2(U.call(i + 1), V.call(j + 1)), Vector2(U.call(i), V.call(j + 1))], [k, k, k, k])


static func _aglar() -> void:
	# direkler arasında sarkan ağ: üç direk, iki gözlü, alt kenarda mantarlar
	var a := Ag.new(6)
	for x: float in [-3.4, 0.0, 3.4]:
		a.silindir("karatahta", Vector3(x, -0.5, 0), Vector3(x + 0.06, 2.75, 0.02), 0.075, 0.055, 7, "tahta")
		a.silindir("karatahta", Vector3(x, 0.0, -0.75), Vector3(x + 0.04, 1.7, 0.0), 0.045, 0.04, 6)
	for s: float in [-1.0, 1.0]:
		var ust := func(u: float) -> Vector3: return Vector3((0.0 if s > 0 else -3.4) + u * 3.4, 2.55 - 0.42 * 4.0 * u * (1.0 - u), 0.03)
		var F := func(u: float, t: float) -> Vector3:
			var p: Vector3 = ust.call(u)
			var b := 0.42 + 0.10 * sin(u * 9.0 + s)
			return Vector3(p.x, lerpf(b, p.y, t), 0.05 + 0.13 * sin(u * 14.0 + s * 2.0) * (1.0 - t * 0.7) + 0.10 * (1.0 - t))
		_ag_yuz(a, F, 3.4, 2.0)
		for i in 9:
			a.silindir("halat", ust.call(i / 9.0), ust.call((i + 1) / 9.0), 0.022, 0.022, 5)
			var q: Vector3 = F.call((i + 0.5) / 9.0, 0.0)
			a.silindir("asi", q - Vector3(0.05, 0, 0), q + Vector3(0.05, 0, 0), 0.055, 0.055, 7, "asi")
	a.yaz("s2_ag_direk", [40.0, 110.0, 300.0])
	# yere yığılmış ağ öbeği: üstünde mantarlar
	a = Ag.new(14)
	for kat in 3:
		var ra := 0.95 - kat * 0.22
		var F := func(u: float, t: float) -> Vector3:
			var f := u * TAU
			var rr := ra * (1.0 - t) * (1.0 + 0.16 * sin(f * 3.0 + kat * 2.0))
			return Vector3(-cos(f) * rr, 0.02 + kat * 0.10 + (0.30 - 0.05 * kat) * pow(t, 0.6) + 0.05 * sin(f * 5.0 + kat), sin(f) * rr * 0.8)
		_ag_yuz(a, F, 4.0, 0.9, 0.8)
	for i in 12:
		var f := i * 0.52
		var q := Vector3(cos(f) * 0.75, 0.16, sin(f) * 0.6)
		a.silindir("asi", q, q + Vector3(0.09 * sin(f * 3.0), 0.02, 0.09 * cos(f * 3.0)), 0.05, 0.05, 7, "asi")
	a.yaz("s2_ag_yigin")


## Damın üstüne serilmiş ağ: evin gerçek dam yüzeyine yukarıdan inen ışınla oturur (4 cm üstünde). Dönen: parça adı
static func ag_dam(ev: String, x0: float, x1: float, z0: float, z1: float) -> String:
	var ad := "s2_agdam_%s_%d" % [ev, int((x0 + z0 * 3.0) * 10.0)]
	if Kit._dizin.has(ad) and int(Kit._dizin[ad][1].get("s", 0)) == SURUM:
		return ad
	var m := Kit.ag(ev, 1)
	var T := PackedVector3Array()
	for s in m.get_surface_count():
		var A := m.surface_get_arrays(s)
		for i: int in A[Mesh.ARRAY_INDEX]:
			T.append(A[Mesh.ARRAY_VERTEX][i])
	var h := func(x: float, z: float) -> float:
		var en := -1.0
		for i in range(0, T.size(), 3):
			var p: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, 60, z), Vector3.DOWN, T[i], T[i + 1], T[i + 2])
			if p != null:
				en = maxf(en, (p as Vector3).y)
		return en
	var g := {}
	var nx := maxi(2, ceili((x1 - x0) / 0.45))
	var nz := maxi(2, ceili((z1 - z0) / 0.45))
	for i in nx + 1:
		for j in nz + 1:
			g[Vector2i(i, j)] = h.call(lerpf(x0, x1, float(i) / nx), lerpf(z0, z1, float(j) / nz))
	var a := Ag.new(2)
	var F := func(u: float, t: float) -> Vector3:
		var i := clampi(int(u * nx), 0, nx - 1)
		var j := clampi(int(t * nz), 0, nz - 1)
		var fu := u * nx - i
		var ft := t * nz - j
		var y0 := lerpf(g[Vector2i(i, j)], g[Vector2i(i + 1, j)], fu)
		var y1 := lerpf(g[Vector2i(i, j + 1)], g[Vector2i(i + 1, j + 1)], fu)
		return Vector3(lerpf(x0, x1, u) + 0.12 * sin(t * 7.0), lerpf(y0, y1, ft) + 0.07 + 0.03 * sin(u * 8.0 + t * 5.0), lerpf(z1, z0, 1.0 - t) + 0.12 * sin(u * 6.0))
	var G := func(u: float, t: float) -> Vector3: return F.call(u, 1.0 - t)
	_ag_yuz(a, G, x1 - x0, z1 - z0, 0.9)
	for i in 10:
		var q: Vector3 = F.call((i + 0.5) / 10.0, 0.985)
		a.silindir("asi", q, q + Vector3(0.1, 0.0, 0.0), 0.05, 0.05, 6, "asi")
	a.yaz(ad, [45.0, 120.0, 0.0])
	Kit._dizin[ad][1]["s"] = SURUM
	return ad


# ================================================================ Amalfi: badanalı, düz damlı, dış merdivenli

const DUV := {"dip": 0.55}

static func _korkuluk(a: Ag, ad: String, P: Array, y: float, boy: float, kal: float) -> void:
	for i in P.size() - 1:
		var p: Vector2 = P[i]
		var q: Vector2 = P[i + 1]
		var ux := Vector3(q.x - p.x, 0, q.y - p.y).normalized()
		var uz := p.distance_to(q)
		a.kutu(ad, Transform3D(Basis(ux, Vector3.UP, ux.cross(Vector3.UP)), Vector3((p.x + q.x) * 0.5, y + boy * 0.5, (p.y + q.y) * 0.5)), Vector3(uz + kal, boy, kal), 0.05)


## Dört yüzlü gövde: ön (+z), sağ (+x), arka (−z), sol (−x); D: yüz → delikler
static func _govde(a: Ag, mal: Variant, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, D := {}, O := {}) -> void:
	var h := y1 - y0
	a.duvar(mal, Vector3(x0, y0, z1), Vector3.RIGHT, Vector3.UP, x1 - x0, h, O.merged({"delik": D.get("on", [])}))
	a.duvar(mal, Vector3(x1, y0, z1), Vector3.FORWARD, Vector3.UP, z1 - z0, h, O.merged({"delik": D.get("sag", []), "u": 3.1}))
	a.duvar(mal, Vector3(x1, y0, z0), Vector3.LEFT, Vector3.UP, x1 - x0, h, O.merged({"delik": D.get("arka", []), "u": 5.7}))
	a.duvar(mal, Vector3(x0, y0, z0), Vector3.BACK, Vector3.UP, z1 - z0, h, O.merged({"delik": D.get("sol", []), "u": 1.3}))


static func _dam(a: Ag, ad: String, x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	a.duvar(ad, Vector3(x0, y, z1), Vector3.RIGHT, Vector3.FORWARD, x1 - x0, z1 - z0, {"ao": 0.92})


## Ahşap iskele dilimi: 6 × 4 m, üstü y 0,5; ön kenar z = 0 (deniz +z), arkası −4. Kazık, kuşak, enine kalas; kalasların arası açık
static func _iskele() -> void:
	var a := Ag.new(37)
	for x: float in [-2.6, 0.0, 2.6]:
		for z: float in [-0.35, -3.65]:
			var e := a.r.randf_range(-0.05, 0.05)
			a.silindir("karatahta", Vector3(x + e, -3.4, z), Vector3(x, 0.92 if z > -1.0 else 0.36, z), 0.15, 0.13, 9, "karatahta", {"dip": 0.8})
	for z: float in [-0.35, -3.65]:
		a.kutu("karatahta", Transform3D(Basis.IDENTITY, Vector3(0, 0.27, z - 0.17)), Vector3(6.0, 0.24, 0.16), 0.02)
		a.kutu("karatahta", Transform3D(Basis(Vector3.BACK, 0.42), Vector3(-1.3, -0.35, z + 0.14)), Vector3(2.9, 0.12, 0.07), 0.01)
		a.kutu("karatahta", Transform3D(Basis(Vector3.BACK, -0.42), Vector3(1.3, -0.35, z + 0.14)), Vector3(2.9, 0.12, 0.07), 0.01)
	var x := -3.0
	while x < 2.9:
		var en := minf(a.r.randf_range(0.24, 0.36), 3.0 - x)
		var u := a.r.randf_range(-0.07, 0.10)
		a.kutu("tahta", Transform3D(Basis(Vector3.UP, a.r.randf_range(-0.006, 0.006)), Vector3(x + en * 0.5, 0.44 + a.r.randf_range(-0.008, 0.008), -2.0 + u)), Vector3(en - 0.03, 0.07, 4.0 + a.r.randf_range(0.0, 0.14)), 0.012, {"dip": a.r.randf_range(0.0, 0.3)})
		x += en
	a.yaz("s2_iskele", [50.0, 140.0, 380.0], {"carp": [[0, 0.24, -2.0, 6.0, 0.48, 4.0, 0.0]], "ayak_izi": [[-3.0, -4.0, 3.0, 0.0]]})


## Gül çiçekleri: defne çalısının dış yüzüne dağılmış katmerli kırmızı çiçekler (çalıyla aynı oturuşla konur: gul())
static func _gulluk() -> void:
	for ad: String in ["defne_cali_a", "defne_cali_b"]:
		var a := Ag.new(71 if ad.ends_with("a") else 72)
		var V: Array = []
		var m := Kit.ag(ad, 0)
		if m == null:
			return
		for s in m.get_surface_count():
			for v: Vector3 in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				if v.y > 0.5:
					V.append(v)
		var orta := Vector3(0, 1.15, 0)
		var secili: Array = []
		for deneme in 900:
			var v: Vector3 = V[a.r.randi() % V.size()]
			var n := (v - orta).normalized()
			if (v - orta).length() < 0.62 or n.y < -0.35 or secili.any(func(q: Vector3) -> bool: return q.distance_to(v) < 0.24):
				continue
			secili.append(v)
			_gulcuk(a, v + n * 0.05, (n + Vector3(0, 0.35, 0)).normalized(), a.r.randf_range(0.075, 0.105))
			if secili.size() >= 46:
				break
		a.yaz("s2_gul_" + ad.right(1), [26.0, 80.0, 170.0])


## Tek gül: dışta beş yayvan, ortada dört, içte üç dik taçyaprak
static func _gulcuk(a: Ag, o: Vector3, n: Vector3, R: float) -> void:
	var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var z := n.cross(x)
	var bas := a.r.randf() * TAU
	for kat: Array in [[5, 0.15, 1.0, 0.34], [4, 0.10, 0.62, 0.62], [3, 0.0, 0.30, 0.74]]:
		var adet := int(kat[0])
		for i in adet:
			var f := bas + TAU * (i + float(kat[1])) / adet
			var y0 := (x * cos(f) + z * sin(f))
			var t := (x * -sin(f) + z * cos(f))
			var ic := o + y0 * R * 0.10
			var dis := o + y0 * R * float(kat[2]) + n * R * float(kat[3])
			var en := R * float(kat[2]) * 0.82
			var u := 0.4605 + 0.012 * a.r.randf()
			var v := 0.875 + 0.09 * a.r.randf()
			var K := [Color(0.55, 0.2, 0, 0), Color(0.55, 0.2, 0, 0), Color(1, 0.2, 0, 0), Color(1, 0.2, 0, 0)]
			a.dort("p14_v", ic + t * en * 0.35, ic - t * en * 0.35, dis - t * en, dis + t * en, [Vector2(u, v + 0.012), Vector2(u + 0.006, v + 0.012), Vector2(u + 0.006, v), Vector2(u, v)], K)


## Gül çalısı: çalı ve çiçeği aynı yerde, aynı ölçekte
static func gul(d: RefCounted, x: float, z: float, olcek := 0.75) -> void:
	var ab: String = ["a", "b"][d.r.randi() % 2]
	var ol: float = olcek * d.r.randf_range(0.85, 1.15)
	var don: float = d.r.randf() * 360.0
	d.koy("defne_cali_" + ab, x, z, don, {"olcek": ol, "dy": -0.04, "ton": 0.4})
	d.koy("s2_gul_" + ab, x, z, don, {"olcek": ol, "dy": -0.04, "ton": 0.5, "golge": false})


## Sancak direği (7,2 m): taş oturak, sivrilen direk, yaldızlı topuz; sancak parçası ayrıca asılır
static func _direk() -> void:
	var a := Ag.new(31)
	a.kutu("kesme", Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)), Vector3(0.95, 0.7, 0.95), 0.05, {"dip": 0.4})
	a.kutu("kesme", Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)), Vector3(0.62, 0.28, 0.62), 0.05)
	a.silindir("karatahta", Vector3(0, 0.6, 0), Vector3(0, 7.2, 0), 0.085, 0.05, 10)
	a.silindir("pas", Vector3(0, 7.18, 0), Vector3(0, 7.34, 0), 0.10, 0.03, 10)
	a.yaz("s2_direk", [60.0, 160.0, 400.0], {"carp": [[0, 1.6, 0, 0.6, 3.2, 0.6, 0.0]]})


static func _amalfi() -> void:
	var t := -0.7                                # temel: eğimde boşluk görünmesin
	# --- a: önde teras, arkada tonozlu üst oda; merdiven cephe boyunca terasa çıkar
	var a := Ag.new(41)
	_govde(a, "beyaz", -3.3, 3.3, -3.6, 3.0, t, 3.25, {
		"on": [{"x": 0.55, "y": 0.7, "w": 1.05, "h": 2.05, "ic": "kapi", "d": 0.28, "kemer": false, "pervaz": "mermer", "pw": 0.12}],
		"sag": [{"x": 2.2, "y": 2.0, "w": 0.7, "h": 0.95, "ic": "kepenk", "d": 0.24}, {"x": 4.6, "y": 2.1, "w": 0.55, "h": 0.7, "ic": "kafes", "d": 0.24, "a": 0.6}],
		"sol": [{"x": 1.2, "y": 2.0, "w": 0.7, "h": 0.95, "ic": "kepenk", "d": 0.24}, {"x": 4.0, "y": 2.0, "w": 0.7, "h": 0.95, "ic": "yesil", "d": 0.24}]}, DUV)
	_dam(a, "asi", -3.3, 3.3, -0.4, 3.0, 3.22)
	_korkuluk(a, "beyaz", [Vector2(2.35, 2.88), Vector2(-3.18, 2.88), Vector2(-3.18, -0.3)], 3.15, 0.85, 0.24)
	_korkuluk(a, "beyaz", [Vector2(3.18, 2.0), Vector2(3.18, -0.3)], 3.15, 0.85, 0.24)
	_govde(a, "beyaz", -3.1, 3.1, -3.5, -0.4, 3.2, 5.75, {
		"on": [{"x": 0.7, "y": 0.02, "w": 0.95, "h": 2.0, "ic": "yesil", "d": 0.24}, {"x": 2.6, "y": 0.55, "w": 0.75, "h": 1.3, "ic": "kara", "d": 0.35, "kemer": true, "a": 0.0}, {"x": 4.3, "y": 0.55, "w": 0.75, "h": 1.3, "ic": "kepenk", "d": 0.22, "kemer": true}],
		"sag": [{"x": 1.3, "y": 0.9, "w": 0.6, "h": 0.9, "ic": "kepenk", "d": 0.22}]}, {"ust": 0.0})
	a.kutu("beyaz", _t(0, 5.78, -1.95), Vector3(6.5, 0.16, 3.4), 0.05)
	a.tonoz("beyaz", -2.95, 2.95, -3.45, -0.45, 5.82, 0.85, 12)
	_merdiven(a, "beyaz", Vector3(-1.75, -0.02, 3.02), Vector3.RIGHT, Vector3.BACK, 1.1, 16, 0.265, 0.205, true)
	# çardak: iki direk, üç kiriş
	for x: float in [-2.9, 0.9]:
		a.silindir("karatahta", Vector3(x, 3.95, 2.75), Vector3(x + 0.03, 5.55, 2.72), 0.055, 0.05, 7, "tahta")
	a.silindir("karatahta", Vector3(-3.2, 5.52, 2.7), Vector3(1.3, 5.55, 2.7), 0.05, 0.05, 7, "tahta")
	for i in 7:
		a.silindir("karatahta", Vector3(-3.0 + i * 0.66, 5.60, 3.05), Vector3(-3.0 + i * 0.66, 5.52, -0.45), 0.035, 0.035, 6, "tahta")
	_oluk(a, Vector3(-3.3, 3.35, 0.6), Vector3.LEFT)
	_oluk(a, Vector3(3.3, 3.35, 0.9), Vector3.RIGHT)
	a.yaz("s2_akev_a", [70.0, 220.0, 0.0], {"ayak_izi": [[-3.3, -3.6, 3.3, 3.0]], "carp": [[0, 2.8, -0.3, 6.6, 5.6, 6.6, 0.0], [0.9, 1.2, 3.55, 4.6, 2.4, 1.1, 0.0]]})
	# --- b: iki katlı, düz dam; merdiven yan duvarda üst kat kapısına
	a = Ag.new(42)
	_govde(a, "beyaz", -2.6, 2.6, -3.2, 3.2, t, 6.15, {
		"on": [{"x": 0.55, "y": 0.7, "w": 1.5, "h": 2.35, "ic": "kara", "d": 0.55, "kemer": true, "pervaz": "mermer", "pw": 0.16}, {"x": 3.3, "y": 1.7, "w": 0.6, "h": 0.75, "ic": "kafes", "d": 0.22, "a": 0.6},
			{"x": 0.75, "y": 4.55, "w": 0.75, "h": 1.15, "ic": "kepenk", "d": 0.22}, {"x": 3.2, "y": 4.45, "w": 0.85, "h": 1.5, "ic": "ikiz", "d": 0.2, "kemer": false, "a": 0.6}],
		"sag": [{"x": 2.7, "y": 4.4, "w": 0.7, "h": 1.0, "ic": "kepenk", "d": 0.22}, {"x": 4.6, "y": 1.9, "w": 0.5, "h": 0.6, "ic": "kara", "d": 0.3}],
		"sol": [{"x": 0.55, "y": 4.02, "w": 0.95, "h": 1.95, "ic": "kapi", "d": 0.24}, {"x": 4.4, "y": 4.5, "w": 0.65, "h": 1.0, "ic": "kepenk", "d": 0.22}]}, DUV)
	_dam(a, "asi", -2.6, 2.6, -3.2, 3.2, 6.02)
	_korkuluk(a, "beyaz", [Vector2(-2.48, 3.08), Vector2(2.48, 3.08), Vector2(2.48, -3.08), Vector2(-2.48, -3.08), Vector2(-2.48, 3.08)], 5.95, 0.72, 0.24)
	a.kutu("beyaz", _t(1.5, 6.75, -2.1), Vector3(0.7, 1.35, 0.7), 0.07)      # baca
	a.kutu("mermer", _t(1.5, 7.46, -2.1), Vector3(0.86, 0.10, 0.86), 0.03)
	_merdiven(a, "beyaz", Vector3(-3.68, -0.02, 2.6), Vector3.FORWARD, Vector3.RIGHT, 1.08, 17, 0.255, 0.20, false)
	_oluk(a, Vector3(-1.2, 6.10, 3.2), Vector3.BACK)
	_oluk(a, Vector3(1.4, 6.10, 3.2), Vector3.BACK)
	a.yaz("s2_akev_b", [70.0, 220.0, 0.0], {"ayak_izi": [[-2.6, -3.2, 2.6, 3.2]], "carp": [[0, 3.2, 0, 5.2, 6.4, 6.4, 0.0], [-3.14, 1.3, -0.4, 1.08, 2.6, 5.0, 0.0]]})
	# --- c: iki tonozlu alçak ev, önünde kemerli sundurma
	a = Ag.new(43)
	_govde(a, "beyaz", -4.0, 4.0, -3.4, 1.4, t, 3.1, {
		"on": [{"x": 1.3, "y": 0.7, "w": 1.0, "h": 2.05, "ic": "kapi", "d": 0.24}, {"x": 5.2, "y": 1.6, "w": 0.8, "h": 1.1, "ic": "yesil", "d": 0.22}],
		"sag": [{"x": 2.0, "y": 2.0, "w": 0.6, "h": 0.8, "ic": "kepenk", "d": 0.22}], "sol": [{"x": 2.0, "y": 2.0, "w": 0.6, "h": 0.8, "ic": "kepenk", "d": 0.22}]}, DUV)
	a.kutu("beyaz", _t(0, 3.14, -1.0), Vector3(8.2, 0.16, 5.0), 0.05)
	a.tonoz("beyaz", -3.95, -0.05, -3.4, 1.4, 3.18, 0.95, 12)
	a.tonoz("beyaz", 0.05, 3.95, -3.4, 1.4, 3.18, 0.95, 12)
	# sundurma: iki yüzlü kemerli duvar + düz dam
	for z: float in [3.6, 3.2]:
		var s := 1.0 if z > 3.4 else -1.0
		a.duvar("beyaz", Vector3(-4.0 * s, t, z), Vector3.RIGHT * s, Vector3.UP, 8.0, 3.25, {"dip": 0.55, "u": z, "delik": [
			{"x": 0.45, "y": 0.62, "w": 2.05, "h": 2.35, "ic": "", "d": 0.2, "kemer": true}, {"x": 2.98, "y": 0.62, "w": 2.05, "h": 2.35, "ic": "", "d": 0.2, "kemer": true}, {"x": 5.5, "y": 0.62, "w": 2.05, "h": 2.35, "ic": "", "d": 0.2, "kemer": true}]})
	for x: float in [-4.0, 4.0]:
		a.duvar("beyaz", Vector3(x, t, 3.6 if x > 0 else 1.4), Vector3.FORWARD if x > 0 else Vector3.BACK, Vector3.UP, 2.2, 3.25, {"dip": 0.55, "delik": [{"x": 0.6, "y": 0.62, "w": 1.1, "h": 2.1, "ic": "", "d": 0.25, "kemer": true}]})
	a.kutu("beyaz", _t(0, 2.62, 2.5), Vector3(8.3, 0.18, 2.45), 0.05)
	a.yaz("s2_akev_c", [70.0, 220.0, 0.0], {"ayak_izi": [[-4.0, -3.4, 4.0, 3.6]], "carp": [[0, 1.9, -1.0, 8.0, 3.9, 4.8, 0.0]]})


## Kagir merdiven: basamaklar, yanında eğimli korkuluk, altında kemerli göz, üstte sahanlık. ilk nokta duvar dibi, yn çıkış yönü, dis duvardan uzağa
static func _merdiven(a: Ag, ad: String, o: Vector3, yn: Vector3, dis: Vector3, en: float, n: int, bas: float, rih: float, kork: bool) -> void:
	a.basamak(ad, o, yn, dis, en, n, bas, rih, true)
	var uz := n * bas
	var h := n * rih
	var b := Basis(yn, Vector3.UP, yn.cross(Vector3.UP))
	a.kutu(ad, Transform3D(b, o + yn * (uz + 0.42) + dis * en * 0.5 + Vector3.UP * (h * 0.5 - 0.05)), Vector3(0.86, h + 0.1, en), 0.04, {"dip": 0.2})
	# mermer basamak alınları ayrı duran ince levha
	for i in n:
		a.kutu("mermer", Transform3D(b, o + yn * (bas * (i + 0.5) - 0.01) + dis * en * 0.5 + Vector3.UP * (rih * (i + 1) + 0.012)), Vector3(bas + 0.05, 0.035, en - 0.26 if kork else en - 0.02), 0.008)
	if kork:
		for i in range(0, n, 2):
			a.kutu(ad, Transform3D(b, o + yn * (bas * (i + 1.0)) + dis * (en - 0.1) + Vector3.UP * (rih * (i + 1.5) + 0.36)), Vector3(bas * 2.0 + 0.02, 0.78, 0.20), 0.035)
		a.kutu(ad, Transform3D(b, o + yn * (uz + 0.42) + dis * (en - 0.1) + Vector3.UP * (h + 0.42)), Vector3(0.86, 0.85, 0.20), 0.04)


static func _oluk(a: Ag, p: Vector3, n: Vector3) -> void:
	a.silindir("asi", p - n * 0.1, p + n * 0.42 - Vector3(0, 0.05, 0), 0.07, 0.06, 8, "siyah")


# ================================================================ Pisa: iki renk mermer kuşaklı kilise, çan kulesi, kule ev

const KUSAK := [["akmermer", 0.30], ["karamermer", 0.22]]

static func _pisa() -> void:
	# --- kilise 8 × 14, cephesi +z; duvar üstü 7,4 m
	var a := Ag.new(61)
	var t := -0.6
	var H := 7.6
	var yan: Array = []
	for i in 4:
		yan.append({"x": 1.7 + i * 3.1, "y": 3.6, "w": 0.75, "h": 2.7, "ic": "sivri", "d": 0.3, "kemer": true, "pervaz": "mermer", "pw": 0.16, "a": 0.6})
	a.duvar(KUSAK, Vector3(4.0, t, 6.4), Vector3.FORWARD, Vector3.UP, 12.9, H, {"dip": 0.6, "delik": yan})
	a.duvar(KUSAK, Vector3(-4.0, t, -6.5), Vector3.BACK, Vector3.UP, 12.9, H, {"dip": 0.6, "delik": yan})
	a.duvar(KUSAK, Vector3(4.0, t, -6.5), Vector3.LEFT, Vector3.UP, 8.0, H, {"dip": 0.6})
	for s: float in [-1.0, 1.0]:                 # yan ayaklar ve saçak silmesi
		for i in 5:
			a.kutu("akmermer", _t(s * 4.06, 3.2, -6.1 + i * 3.1), Vector3(0.24, 7.6, 0.42), 0.03)
		a.kutu("mermer", _t(s * 4.08, 7.02, 0.0), Vector3(0.36, 0.20, 13.2), 0.04)
	a.besik(-4.0, 4.0, -6.5, 6.35, 7.05, 1.9, 0.28)
	a.fan("akmermer", [Vector3(-4, 7.0, -6.5), Vector3(4, 7.0, -6.5), Vector3(0, 8.95, -6.5)], Vector3.FORWARD)
	# cephe: kör kemerler, kapı, üstte cüce galeri, alınlıkta gül pencere; duvardan 0,5 m öne
	var zc := 7.0
	var D: Array = []
	for i in 5:
		var w := 1.28
		var x := 0.36 + i * 1.52
		if i == 2:
			D.append({"x": x, "y": 0.6, "w": w, "h": 3.65, "ic": "civili", "d": 0.36, "kemer": true, "pervaz": "akmermer", "pw": 0.22})
		else:
			D.append({"x": x, "y": 1.0, "w": w, "h": 3.25, "ic": "", "d": 0.16, "kemer": true, "pervaz": "karamermer" if i % 2 == 0 else "akmermer", "pw": 0.17})
	a.duvar(KUSAK, Vector3(-4.0, t, zc), Vector3.RIGHT, Vector3.UP, 8.0, 5.2, {"dip": 0.6, "delik": D})
	a.duvar(KUSAK, Vector3(-3.7, t + 0.9, zc - 0.165), Vector3.RIGHT, Vector3.UP, 7.4, 3.4, {"u": 0.7, "ao": 0.86})
	for i in 6:
		var x := -4.0 + 0.24 + i * 1.52
		a.silindir("mermer", Vector3(x, 0.55, zc + 0.10), Vector3(x, 2.80, zc + 0.10), 0.115, 0.10, 10)
		a.kutu("mermer", _t(x, 0.46, zc + 0.10), Vector3(0.34, 0.22, 0.30), 0.03)
		a.kutu("mermer", _t(x, 2.92, zc + 0.10), Vector3(0.32, 0.26, 0.30), 0.05)
	a.kutu("mermer", _t(0, 4.68, zc + 0.02), Vector3(8.3, 0.20, 0.42), 0.05)
	# cüce galeri: derin oyuk önünde sütuncuklar
	var G: Array = []
	for i in 11:
		G.append({"x": 0.20 + i * 0.70, "y": 0.22, "w": 0.52, "h": 1.55, "ic": "kara", "d": 0.55, "kemer": true})
	a.duvar("akmermer", Vector3(-4.0, 4.78, zc), Vector3.RIGHT, Vector3.UP, 8.0, 2.25, {"delik": G})
	for i in 12:
		var x := -4.0 + 0.11 + i * 0.70
		a.silindir("mermer", Vector3(clampf(x, -3.9, 3.9), 5.0, zc + 0.06), Vector3(clampf(x, -3.9, 3.9), 6.3, zc + 0.06), 0.06, 0.055, 8)
	a.kutu("mermer", _t(0, 7.06, zc + 0.02), Vector3(8.3, 0.20, 0.42), 0.05)
	# alınlık: kuşak kuşak daralan üçgen, ortasında gül
	var kat := 0
	var yy := 7.16
	while yy < 9.6:
		var q: Array = KUSAK[kat % 2]
		var y1 := minf(9.6, yy + float(q[1]))
		var w0 := 4.05 * (9.75 - yy) / 2.6
		var w1 := 4.05 * (9.75 - y1) / 2.6
		var sc := float(YUZ[q[0]][3])
		var k := Color(1, .2, 0, 0)
		for s: float in [1.0, -1.0]:
			var z := zc if s > 0 else zc - 0.45
			a.dort(YUZ[q[0]][0], Vector3(-w0 * s, yy, z), Vector3(w0 * s, yy, z), Vector3(w1 * s, y1, z), Vector3(-w1 * s, y1, z),
				[Vector2(-w0 * sc, YUZ[q[0]][2]), Vector2(w0 * sc, YUZ[q[0]][2]), Vector2(w1 * sc, YUZ[q[0]][1]), Vector2(-w1 * sc, YUZ[q[0]][1])], [k, k, k, k])
		yy = y1
		kat += 1
	for s: float in [-1.0, 1.0]:
		var p0 := Vector3(s * 4.2, 7.12, zc - 0.2)
		var p1 := Vector3(0, 9.82, zc - 0.2)
		var ux := (p1 - p0).normalized() if s < 0 else (p0 - p1).normalized()
		a.kutu("mermer", Transform3D(Basis(ux, Vector3.BACK.cross(ux), Vector3.BACK), (p0 + p1) * 0.5), Vector3(p0.distance_to(p1), 0.22, 0.62), 0.05)
	_gul(a, "gul_k", Vector3(0, 8.12, zc + 0.01), 0.78)
	a.kutu("mermer", _t(0, 10.25, zc - 0.2), Vector3(0.12, 0.85, 0.10), 0.02)
	a.kutu("mermer", _t(0, 10.36, zc - 0.2), Vector3(0.52, 0.12, 0.10), 0.02)
	for s: float in [-1.0, 1.0]:                 # cephenin yan yüzleri
		a.duvar(KUSAK, Vector3(s * 4.0, t, zc if s > 0 else 6.4), Vector3.FORWARD if s > 0 else Vector3.BACK, Vector3.UP, zc - 6.4, H, {"dip": 0.6})
	a.basamak("mermer", Vector3(-1.5, -0.35, zc + 0.75), Vector3.FORWARD, Vector3.RIGHT, 3.0, 2, 0.36, 0.18)
	# apsis
	var na := 10
	for i in na:
		var f0 := PI + PI * i / na
		var f1 := PI + PI * (i + 1) / na
		var p0 := Vector3(cos(f0) * 2.3, t, -6.5 + sin(f0) * 2.0)
		var p1 := Vector3(cos(f1) * 2.3, t, -6.5 + sin(f1) * 2.0)
		a.duvar(KUSAK, p1, (p0 - p1).normalized(), Vector3.UP, p0.distance_to(p1), 5.6, {"dip": 0.6, "u": i * 0.7, "delik": [{"x": 0.12, "y": 3.0, "w": 0.4, "h": 1.5, "ic": "kara", "d": 0.2, "kemer": true}] if i in [2, 5, 8] else []})
		var tp := Vector3(0, 6.6, -6.45)
		var e0 := Vector3(cos(f0) * 2.5, 5.0, -6.5 + sin(f0) * 2.2)
		var e1 := Vector3(cos(f1) * 2.5, 5.0, -6.5 + sin(f1) * 2.2)
		a._egik("kiremit", e1, e0, tp, tp)
	a.yaz("s2_pisa_kilise", [90.0, 300.0, 0.0], {"ayak_izi": [[-4.0, -7.0, 4.0, 7.0]], "carp": [[0, 4.0, 0, 8.0, 8.0, 14.0, 0.0]]})
	# --- çan kulesi 3,2 × 3,2: kuşaklı gövde, üst katlarda ikiz ve üçüz kemer, piramit külah
	a = Ag.new(62)
	var u := 1.6
	for q: Array in [[Vector3(-u, 0, u), Vector3.RIGHT], [Vector3(u, 0, u), Vector3.FORWARD], [Vector3(u, 0, -u), Vector3.LEFT], [Vector3(-u, 0, -u), Vector3.BACK]]:
		var o: Vector3 = q[0]
		var ux: Vector3 = q[1]
		a.duvar(KUSAK, o + Vector3.UP * t, ux, Vector3.UP, 3.2, 7.0, {"dip": 0.6, "delik": [{"x": 1.25, "y": 3.4, "w": 0.4, "h": 1.3, "ic": "kara", "d": 0.35, "kemer": true}]})
		a.duvar(KUSAK, o + Vector3.UP * 6.4, ux, Vector3.UP, 3.2, 3.1, {"u": 0.4, "delik": [{"x": 0.62, "y": 0.75, "w": 0.86, "h": 1.9, "ic": "kara", "d": 0.5, "kemer": true}, {"x": 1.72, "y": 0.75, "w": 0.86, "h": 1.9, "ic": "kara", "d": 0.5, "kemer": true}]})
		a.duvar(KUSAK, o + Vector3.UP * 9.5, ux, Vector3.UP, 3.2, 3.2, {"u": 0.9, "delik": [{"x": 0.40, "y": 0.7, "w": 0.66, "h": 2.0, "ic": "kara", "d": 0.5, "kemer": true}, {"x": 1.27, "y": 0.7, "w": 0.66, "h": 2.0, "ic": "kara", "d": 0.5, "kemer": true}, {"x": 2.14, "y": 0.7, "w": 0.66, "h": 2.0, "ic": "kara", "d": 0.5, "kemer": true}]})
		var n := ux.cross(Vector3.UP)
		for w: Array in [[1.6, 7.15], [1.165, 10.2], [2.035, 10.2]]:
			var p := o + ux * float(w[0]) + n * -0.12
			a.silindir("mermer", p + Vector3.UP * float(w[1]), p + Vector3.UP * (float(w[1]) + 1.45), 0.085, 0.08, 9)
			a.kutu("mermer", Transform3D(Basis(ux, Vector3.UP, n), p + Vector3.UP * (float(w[1]) + 1.52)), Vector3(0.26, 0.16, 0.30), 0.03)
	for y: float in [6.4, 9.5, 12.72]:
		a.kutu("mermer", _t(0, y, 0), Vector3(3.46, 0.18, 3.46), 0.05)
	for i in 4:                                   # köşe ayakları
		var f := PI * 0.25 + PI * 0.5 * i
		a.kutu("akmermer", _t(sign(cos(f)) * 1.55, 3.0, sign(sin(f)) * 1.55), Vector3(0.36, 7.2, 0.36), 0.04)
	a.kirma(-1.6, 1.6, -1.6, 1.6, 12.8, 2.1, 0.22)
	a.silindir("mermer", Vector3(0, 14.8, 0), Vector3(0, 15.6, 0), 0.05, 0.04, 7)
	a.kutu("mermer", _t(0, 15.4, 0), Vector3(0.42, 0.08, 0.08), 0.015)
	a.yaz("s2_pisa_kule", [90.0, 300.0, 0.0], {"ayak_izi": [[-1.6, -1.6, 1.6, 1.6]], "carp": [[0, 6.5, 0, 3.2, 13.0, 3.2, 0.0]]})
	# --- kule ev (casa-torre) 5 × 5,6, 13,5 m: köşe ayakları, uzun kör kemerler, ahşap balkonlar, mazgal
	for v in 2:
		a = Ag.new(63 + v)
		var K := 12.6 if v == 0 else 9.8
		var ic: String = "tugla" if v == 0 else "kesme"
		var dis: String = "kesme"
		var X := 2.5
		var Z := 2.8
		var kap := {"x": 1.95, "y": 0.6, "w": 1.1, "h": 2.2, "ic": "civili", "d": 0.35, "kemer": true, "pervaz": "akmermer", "pw": 0.2}
		var pen := func(y: float, w := 0.8, h := 1.45, nesne := "kepenk") -> Dictionary: return {"x": 2.5 - w * 0.5, "y": y, "w": w, "h": h, "ic": nesne, "d": 0.26, "kemer": true, "pervaz": "akmermer", "pw": 0.13, "a": 0.6 if nesne == "ikiz" else 0.0}
		var on: Array = [kap, pen.call(4.4, 1.1, 1.9, "kepenk"), pen.call(7.6, 1.2, 1.9, "ikiz")]
		if v == 0:
			on.append(pen.call(10.7, 0.8, 1.3, "kara"))
		var yn: Array = [{"x": 1.0, "y": 4.6, "w": 0.6, "h": 1.2, "ic": "kepenk", "d": 0.24, "kemer": true}, {"x": 3.9, "y": 4.6, "w": 0.6, "h": 1.2, "ic": "kara", "d": 0.24, "kemer": true}, {"x": 2.45, "y": 7.9, "w": 0.7, "h": 1.4, "ic": "kepenk", "d": 0.24, "kemer": true, "pervaz": "akmermer", "pw": 0.12}]
		_govde(a, ic, -X, X, -Z, Z, t, K, {"on": on, "sag": yn, "sol": yn, "arka": [pen.call(4.6), pen.call(8.0)]}, {"dip": 0.6})
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				a.duvar(dis, Vector3(sx * X + (0.13 if sx > 0 else -0.13) - (0.92 if sx > 0 else 0.0), t, sz * (Z + 0.13)) if sz > 0 else Vector3(sx * X + (0.13 if sx > 0 else 0.79), t, sz * (Z + 0.13)), Vector3.RIGHT if sz > 0 else Vector3.LEFT, Vector3.UP, 0.92, K, {"dip": 0.6, "u": sx * 2.0})
				a.duvar(dis, Vector3(sx * (X + 0.13), t, sz * Z + (0.13 if sz > 0 else 0.79)) if sx > 0 else Vector3(sx * (X + 0.13), t, sz * Z + (-0.79 if sz > 0 else -0.13)), Vector3.FORWARD if sx > 0 else Vector3.BACK, Vector3.UP, 0.92, K, {"dip": 0.6, "u": sz * 2.0})
				# ayağın iç yanları
				a.duvar(dis, Vector3(sx * (X - 0.79), t, sz * (Z + 0.13)) if sx * sz < 0 else Vector3(sx * (X - 0.79), t, sz * Z), Vector3(0, 0, -sz) if sx * sz > 0 and sz < 0 else Vector3(0, 0, 1) if sx > 0 and false else Vector3(0, 0, -1) if sx < 0 else Vector3(0, 0, 1), Vector3.UP, 0.13, K, {"u": 0.4})
		a.kutu("kesme", _t(0, K - 0.42, 0), Vector3(X * 2 + 0.5, 0.9, Z * 2 + 0.5), 0.05)
		a.kutu("mermer", _t(0, K + 0.08, 0), Vector3(X * 2 + 0.7, 0.14, Z * 2 + 0.7), 0.04)
		for i in 5:                                # dört yanda mazgal dişleri
			for s: float in [-1.0, 1.0]:
				a.kutu("kesme", _t(-X + i * X * 0.5, K + 0.62, s * (Z + 0.02)), Vector3(0.62, 0.95, 0.38), 0.04)
				if i > 0 and i < 4:
					a.kutu("kesme", _t(s * (X + 0.02), K + 0.62, -Z + i * Z * 0.5), Vector3(0.38, 0.95, 0.66), 0.04)
		_balkon(a, 3.75 if v == 0 else 6.95, X, Z + 0.13)
		if v == 0:
			_balkon(a, 6.95, X, Z + 0.13, true)
		a.yaz("s2_kuleev_" + "ab"[v], [90.0, 260.0, 0.0], {"ayak_izi": [[-X, -Z, X, Z]], "carp": [[0, K * 0.5, 0, X * 2 + 0.26, K, Z * 2 + 0.26, 0.0]]})


## Ahşap balkon (ballatoio): konsol kirişler, döşeme, korkuluk, üstünde küçük sundurma
static func _balkon(a: Ag, y: float, X: float, z: float, catili := false) -> void:
	for x: float in [-X + 0.35, 0.0, X - 0.35]:
		a.kutu("karatahta", _t(x, y - 0.13, z + 0.42), Vector3(0.15, 0.17, 1.35), 0.02)
		a.kutu("karatahta", Transform3D(Basis(Vector3.RIGHT, -0.86), Vector3(x, y - 0.48, z + 0.36)), Vector3(0.10, 0.10, 0.95), 0.015)
	for i in 5:
		a.kutu("tahta", _t(0, y, z + 0.13 + i * 0.215), Vector3(X * 2 - 0.1, 0.05, 0.20), 0.008)
	for x: float in [-X + 0.12, -X * 0.33, X * 0.33, X - 0.12]:
		a.kutu("karatahta", _t(x, y + (1.15 if catili else 0.5), z + 1.03), Vector3(0.10, 2.3 if catili else 1.0, 0.10), 0.015)
	for h: float in [0.35, 0.95]:
		a.kutu("karatahta", _t(0, y + h, z + 1.03), Vector3(X * 2 - 0.1, 0.075, 0.07), 0.012)
	for i in 13:
		a.kutu("tahta", _t(-X + 0.3 + i * (X * 2 - 0.6) / 12.0, y + 0.65, z + 1.03), Vector3(0.06, 0.56, 0.03), 0.006)
	if catili:
		a.kutu("karatahta", _t(0, y + 2.32, z + 1.03), Vector3(X * 2 + 0.1, 0.12, 0.12), 0.015)
		a._egik("kiremit", Vector3(-X - 0.1, y + 2.30, z + 1.30), Vector3(X + 0.1, y + 2.30, z + 1.30), Vector3(X + 0.1, y + 2.85, z), Vector3(-X - 0.1, y + 2.85, z))
		a.kutu("karatahta", _t(0, y + 2.24, z + 1.27), Vector3(X * 2 + 0.2, 0.09, 0.06), 0.01)


## Yuvarlak gül pencere: atlas göbeği 24 dilim, çevresinde mermer halka
static func _gul(a: Ag, lev: String, c: Vector3, ra: float) -> void:
	var l: Array = LEVHA[lev]
	var m := Vector2((float(l[1]) + float(l[3])) * 0.5, (float(l[2]) + float(l[4])) * 0.5)
	var hu := Vector2((float(l[3]) - float(l[1])) * 0.5, (float(l[4]) - float(l[2])) * 0.5)
	var k := Color(1, .1, 0, 0.6)
	for i in 24:
		var f0 := TAU * i / 24.0
		var f1 := TAU * (i + 1) / 24.0
		var p0 := Vector2(cos(f0), sin(f0))
		var p1 := Vector2(cos(f1), sin(f1))
		var U := func(p: Vector2) -> Vector2: return m + Vector2(p.x, -p.y) * hu
		a.dort(l[0], c, c + Vector3(p0.x, p0.y, 0) * ra, c + Vector3(p1.x, p1.y, 0) * ra, c, [m, U.call(p0), U.call(p1), m], [k, k, k, k])
	for h in 2:
		var q := Transform3D(Basis(Vector3.BACK, PI * h), Vector3.ZERO)
		a._halka("mermer", c, q.basis.x, q.basis.y, Vector3.BACK, Vector2.ZERO, ra - 0.02, ra + 0.17, 0.09, 12)


# ================================================================ Venedik: kemer altlı ev, kanatlı aslan levhası

static func _venedik() -> void:
	for v in 2:
		var a := Ag.new(81 + v)
		var t := -0.6
		var X := 4.2 if v == 0 else 3.1
		var mal: String = "pembe" if v == 0 else "tugla"
		var n := 3 if v == 0 else 2
		var on: Array = []
		var gw := (X * 2 - 0.9) / n
		for i in n:                                 # zemin: kemer altı
			on.append({"x": 0.45 + i * gw + gw * 0.11, "y": 0.6, "w": gw * 0.78, "h": 2.95, "ic": ["kapi", "kara", "kepenk"][(i + v) % 3], "d": 1.0, "kemer": true, "pervaz": "akmermer", "pw": 0.2, "yan": "tugla"})
		var L := 5 if v == 0 else 3                 # piano nobile: bitişik sivri kemer dizisi
		for i in L:
			on.append({"x": X - L * 0.46 + i * 0.92 + 0.07, "y": 4.75, "w": 0.78, "h": 2.05, "ic": "sivri", "d": 0.34, "kemer": true, "pervaz": "mermer", "pw": 0.07, "a": 0.6})
		for s: float in [0.55, X * 2 - 1.25]:
			on.append({"x": s, "y": 5.0, "w": 0.7, "h": 1.55, "ic": "kirmizi" if v == 1 else "yesil", "d": 0.22, "kemer": true, "pervaz": "mermer", "pw": 0.1})
		var yn: Array = [{"x": 1.2, "y": 5.0, "w": 0.75, "h": 1.4, "ic": "kepenk", "d": 0.22, "kemer": true, "pervaz": "mermer", "pw": 0.1}, {"x": 4.4, "y": 5.0, "w": 0.75, "h": 1.4, "ic": "yesil", "d": 0.22, "kemer": true, "pervaz": "mermer", "pw": 0.1}, {"x": 2.8, "y": 2.0, "w": 0.55, "h": 0.8, "ic": "kafes", "d": 0.22}]
		_govde(a, mal, -X, X, -3.6, 3.6, t, 7.3, {"on": on, "sag": yn, "sol": yn, "arka": yn}, {"dip": 0.7, "ust": 0.5})
		for i in n + 1:                             # kemer ayaklarının sütunları
			var x := clampf(-X + 0.45 + i * gw, -X + 0.42, X - 0.42)
			a.silindir("mermer", Vector3(x, 0.32, 3.66), Vector3(x, 2.05, 3.66), 0.16, 0.14, 12)
			a.kutu("mermer", _t(x, 0.15, 3.66), Vector3(0.46, 0.36, 0.42), 0.04)
			a.kutu("mermer", _t(x, 2.20, 3.66), Vector3(0.44, 0.32, 0.42), 0.08)
		a.kutu("mermer", _t(0, 3.92, 3.66), Vector3(X * 2 + 0.1, 0.20, 0.30), 0.05)
		# balkon: mermer döşeme, sütuncuklu korkuluk
		var bw := L * 0.92 + 0.5
		a.kutu("mermer", _t(0, 4.10, 3.95), Vector3(bw, 0.16, 0.85), 0.04)
		for i in 4:
			a.kutu("mermer", _t(-bw * 0.42 + i * bw * 0.28, 3.93, 3.88), Vector3(0.18, 0.26, 0.6), 0.05)
		a.kutu("mermer", _t(0, 4.92, 4.28), Vector3(bw, 0.12, 0.20), 0.03)
		var ns := int(bw / 0.24)
		for i in ns + 1:
			a.silindir("mermer", Vector3(-bw * 0.5 + 0.1 + i * (bw - 0.2) / ns, 4.17, 4.28), Vector3(-bw * 0.5 + 0.1 + i * (bw - 0.2) / ns, 4.88, 4.28), 0.045, 0.045, 7)
		for i in L + 1:
			a.silindir("mermer", Vector3(-L * 0.46 + i * 0.92, 4.2, 3.67), Vector3(-L * 0.46 + i * 0.92, 5.85, 3.67), 0.065, 0.06, 9)
			a.kutu("mermer", _t(-L * 0.46 + i * 0.92, 5.93, 3.67), Vector3(0.20, 0.16, 0.20), 0.04)
		for s: float in [-1.0, 1.0]:                # köşe taşları
			for i in 15:
				var gen := 0.52 if i % 2 == 0 else 0.34
				a.kutu("akmermer", _t(s * (X - gen * 0.5 + 0.03), 0.02 + i * 0.49, 3.6 - (0.86 - gen) * 0.5 + 0.03), Vector3(gen, 0.45, 0.86 - gen), 0.03)
		# saçak mazgalı: çatallı beyaz dişler, ardında kırma çatı
		a.kutu("mermer", _t(0, 7.32, 0), Vector3(X * 2 + 0.36, 0.20, 7.56), 0.05)
		var md := int(X * 2 / 0.95)
		for i in md:
			_dis(a, _t(-X + (i + 0.5) * X * 2 / md, 7.42, 3.55))
		for i in 7:
			_dis(a, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(X - 0.05, 7.42, -3.1 + i * 1.0)))
			_dis(a, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-X + 0.05, 7.42, -3.1 + i * 1.0)))
		a.kirma(-X + 0.45, X - 0.45, -3.2, 3.15, 7.45, 1.7, 0.05)
		# Venedik bacası: ters koni külah
		var bx := X * 0.55
		a.silindir("asi", Vector3(bx, 7.4, -1.4), Vector3(bx, 9.6, -1.4), 0.26, 0.24, 10)
		a.silindir("asi", Vector3(bx, 9.6, -1.4), Vector3(bx, 10.5, -1.4), 0.26, 0.58, 12, "siyah")
		a.yaz("s2_venedik_ev_" + "ab"[v], [80.0, 240.0, 0.0], {"ayak_izi": [[-X, -3.6, X, 3.6]], "carp": [[0, 4.0, 0, X * 2, 8.0, 7.2, 0.0]]})
	# --- kanatlı aslan: mermer levha 2,5 × 1,75 üstünde kabartma, altın hale ve kitap
	var a := Ag.new(90)
	a.kutu("mermer", _t(0, 0.875, -0.09), Vector3(2.5, 1.75, 0.18), 0.03)
	for q: Array in [[0.0, 0.06, 2.62, 0.14], [0.0, 1.70, 2.62, 0.14]]:
		a.kutu("mermer", _t(q[0], q[1], 0.0), Vector3(q[2], q[3], 0.30), 0.04)
	for x: float in [-1.24, 1.24]:
		a.kutu("mermer", _t(x, 0.875, 0.0), Vector3(0.14, 1.60, 0.28), 0.04)
	aslan(a, _t(0, 0.13, 0.0), 1.0, "akmermer")
	a.yaz("s2_aslan", [60.0, 160.0, 0.0])
	# --- sütun üstünde aslan (iki yüzlü)
	a = Ag.new(91)
	a.kutu("mermer", _t(0, 0.10, 0), Vector3(1.9, 0.36, 1.9), 0.05, {"dip": 0.4})
	a.kutu("mermer", _t(0, 0.42, 0), Vector3(1.35, 0.32, 1.35), 0.05)
	a.silindir("mermer", Vector3(0, 0.56, 0), Vector3(0, 0.78, 0), 0.50, 0.42, 16)
	a.silindir("mermer", Vector3(0, 0.76, 0), Vector3(0, 5.1, 0), 0.36, 0.31, 18, "", {"parca": 3})
	a.silindir("mermer", Vector3(0, 5.08, 0), Vector3(0, 5.55, 0), 0.33, 0.62, 16)
	a.kutu("mermer", _t(0, 5.64, 0), Vector3(1.95, 0.22, 1.0), 0.05)
	aslan(a, _t(0, 5.73, 0.02), 1.3, "asi")
	aslan(a, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 5.73, -0.02)), 1.3, "asi", true)
	a.yaz("s2_aslan_sutun", [70.0, 200.0, 0.0], {"carp": [[0, 2.8, 0, 1.3, 5.6, 1.3, 0.0]]})


static func _dis(a: Ag, x: Transform3D) -> void:
	a.kutu("akmermer", x * _t(0, 0.30, 0), Vector3(0.50, 0.62, 0.26), 0.03)
	for s: float in [-1.0, 1.0]:
		a.kutu("akmermer", x * Transform3D(Basis(Vector3.BACK, -s * 0.42), Vector3(s * 0.17, 0.74, 0)), Vector3(0.17, 0.42, 0.24), 0.03)


## Yürüyen kanatlı aslan kabartması (2,2 × 1,5 m; bakan sola): gövde, bacaklar, kuyruk, yele, tüy tüy kanat, hale, kitap
static func aslan(a: Ag, x: Transform3D, o: float, ad: String, ters := false) -> void:
	var f := -1.0 if ters else 1.0
	var C := func(L: Array) -> PackedVector2Array:
		var p := PackedVector2Array()
		for q: Array in L:
			p.append(Vector2(float(q[0]) * f, q[1]) * o)
		return p
	var k := Color(1, .15, 0, 0)
	var g := func(z: float) -> Transform3D: return x * _t(0, 0, z * o)
	# arka bacaklar, kuyruk
	a.kabart(ad, g.call(0.0), C.call([[0.62, 0.62], [0.44, 0.36], [0.50, 0.12], [0.40, 0.06], [0.40, 0.0], [0.64, 0.0], [0.66, 0.16], [0.62, 0.34], [0.82, 0.55]]), 0.07 * o, 0.018 * o, k)
	a.kabart(ad, g.call(0.0), C.call([[-0.30, 0.60], [-0.34, 0.30], [-0.28, 0.12], [-0.40, 0.06], [-0.40, 0.0], [-0.14, 0.0], [-0.14, 0.16], [-0.12, 0.40], [-0.06, 0.58]]), 0.07 * o, 0.018 * o, k)
	a.kabart(ad, g.call(0.0), C.call([[0.80, 0.66], [0.96, 0.62], [1.04, 0.78], [0.98, 1.00], [1.04, 1.18], [0.96, 1.32], [0.88, 1.18], [0.90, 1.00], [0.94, 0.80], [0.88, 0.74]]), 0.05 * o, 0.014 * o, k)
	# gövde ve yakın bacaklar
	a.kabart(ad, g.call(0.02), C.call([[-0.62, 0.86], [-0.60, 0.56], [-0.40, 0.42], [-0.05, 0.40], [0.35, 0.46], [0.62, 0.40], [0.72, 0.22], [0.78, 0.08], [0.70, 0.04], [0.70, 0.0], [0.94, 0.0], [0.96, 0.10], [0.90, 0.30], [0.96, 0.52], [0.90, 0.74], [0.66, 0.84], [0.20, 0.82], [-0.10, 0.88], [-0.36, 0.98]]), 0.14 * o, 0.035 * o, k)
	# öndeki pençe kitabın üstünde
	a.kabart(ad, g.call(0.05), C.call([[-0.62, 0.72], [-0.80, 0.58], [-0.96, 0.44], [-0.98, 0.34], [-0.82, 0.34], [-0.66, 0.46], [-0.46, 0.52], [-0.42, 0.66]]), 0.15 * o, 0.03 * o, k)
	# yele: dilim dilim taç
	var Y := PackedVector2Array()
	for i in 26:
		var w := TAU * i / 26.0
		var rr := (0.36 if i % 2 == 0 else 0.285) * o
		Y.append(Vector2(-0.62 * o * f, 0.98 * o) + Vector2(cos(w), sin(w)) * rr)
	a.kabart(ad, g.call(0.06), Y, 0.14 * o, 0.03 * o, k)
	# yüz, burun, kulaklar
	a.kabart(ad, g.call(0.19), C.call([[-0.80, 1.06], [-0.84, 0.94], [-0.78, 0.84], [-0.66, 0.78], [-0.54, 0.82], [-0.46, 0.94], [-0.46, 1.08], [-0.54, 1.18], [-0.70, 1.18]]), 0.07 * o, 0.03 * o, k)
	a.kabart(ad, g.call(0.25), C.call([[-0.78, 0.98], [-0.80, 0.88], [-0.72, 0.82], [-0.62, 0.84], [-0.60, 0.92], [-0.66, 1.06], [-0.72, 1.06]]), 0.06 * o, 0.025 * o, k)
	for q: Array in [[-0.75, 1.045], [-0.57, 1.045]]:
		a.kabart("siyah", g.call(0.262), C.call([[q[0] - 0.03, q[1]], [q[0], q[1] - 0.02], [q[0] + 0.03, q[1]], [q[0], q[1] + 0.02]]), 0.012 * o, 0.003 * o, k)
	# kanat: üst üste binen tüyler
	for i in 8:
		var w := 0.35 + i * 0.145
		var uz := (1.02 - i * 0.055) * o
		var d := Vector2(cos(w) * f, sin(w))
		var n := Vector2(-d.y, d.x)
		var b := Vector2(-0.12 * f, 0.80) * o
		var T := PackedVector2Array()
		for q: Array in [[0.0, -0.05], [0.55, -0.075], [0.90, -0.05], [1.0, 0.0], [0.90, 0.05], [0.55, 0.075], [0.0, 0.05]]:
			T.append(b + d * (uz * float(q[0])) + n * (float(q[1]) * o))
		a.kabart(ad, g.call(0.10 + i * 0.012), T, 0.045 * o, 0.016 * o, Color(0.92 + 0.08 * (i % 2), .15, 0, 0))
	for i in 5:
		var w := 0.55 + i * 0.2
		var d := Vector2(cos(w) * f, sin(w))
		var n := Vector2(-d.y, d.x)
		var b := Vector2(-0.16 * f, 0.78) * o
		var T := PackedVector2Array()
		for q: Array in [[0.0, -0.06], [0.7, -0.07], [1.0, 0.0], [0.7, 0.07], [0.0, 0.06]]:
			T.append(b + d * (0.46 * o * float(q[0])) + n * (float(q[1]) * o))
		a.kabart(ad, g.call(0.21 + i * 0.008), T, 0.04 * o, 0.015 * o, k)
	# hale ve kitap
	var c := Vector3(-0.63 * f * o, 1.0 * o, 0.05 * o)
	for i in 28:
		var w0 := TAU * i / 28.0
		var w1 := TAU * (i + 1) / 28.0
		var Q := PackedVector2Array([Vector2(cos(w0), sin(w0)) * 0.40 * o, Vector2(cos(w1), sin(w1)) * 0.40 * o, Vector2(cos(w1), sin(w1)) * 0.46 * o, Vector2(cos(w0), sin(w0)) * 0.46 * o])
		a.kabart("altin", x * Transform3D(Basis.IDENTITY, c), Q, 0.05 * o, 0.004 * o, k)
	a.kabart(ad, g.call(0.04), C.call([[-1.12, 0.04], [-0.66, 0.04], [-0.66, 0.36], [-1.12, 0.36]]), 0.10 * o, 0.012 * o, k)
	a.kabart("altin", g.call(0.14), C.call([[-1.08, 0.08], [-0.91, 0.08], [-0.91, 0.32], [-1.08, 0.32]]), 0.012 * o, 0.004 * o, k)
	a.kabart("altin", g.call(0.14), C.call([[-0.87, 0.08], [-0.70, 0.08], [-0.70, 0.32], [-0.87, 0.32]]), 0.012 * o, 0.004 * o, k)
