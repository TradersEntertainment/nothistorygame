extends RefCounted
## SUR-5: Theodosius sur kuleleri ve beden süsleri (kalite notu 32, KUTU YASAĞI; sahibinin "kuleler kutu" sözü).
## Kule artık düz küp + eğik kırmızı levha değil: plan çokgeni (iç sur dönüşümlü KARE / SEKİZGEN / ALTIGEN; dış sur
## KARE / U), kesit profili halka halka örülür:
##   kaide (çıkıntılı, eğik üst) → hafif içe yatık gövde (şev) → kat silmesi → üst oda (kemerli mazgal pencereleri,
##   yürüme yolu kapıları) → silme → konsol sırası (üç kademe) → mazgallı teras (dişler insan boyu, bazıları kırık/eksik)
## Köşeler pahlı; halkaların köşeleri taş sırası kadar oynatılır (siluet cetvelle çekilmiş değil). Yıpranma: onarım yaması
## (farklı tonda taş: köşe rengi), çatlak, eksik blok (karanlık oyuk), dipte düşmüş taşlar; bazı kulelerde ahşap kırma
## çatı (gerçek çatı biçimi: dört/sekiz yüzlü, saçaklı), yazıt levhası, kule kapısı.
## Görünen ağ (SurfaceTool) ile çarpışma ayrı: çarpışma plan çokgeninin dışbükey prizması + oda duvarları (kapı boşluklu)
## + teras korkuluğu kenar kenar (eski kutu çarpışmasıyla aynı yürüme yolu; sur üstü yürüyüş bozulmaz).
## Katman bütçesi (üçgen): yakın ≤ 2 500, orta ≤ 300, uzak ≤ 60.
## class_name yok (preload ile kullanılır).

const C_STONE := Color("cdbd9e")
const C_DARK := Color("1a1612")
const C_YARIK_ACIK := Color("5c5347")      # kopmuş taşın ışık alan yüzü
const C_YARIK_GOLGE := Color("342f28")
const C_BRICK := Color("6a4a3e")
const C_WOOD := Color("6e4e30")
const C_ROOF := Color("6e5446")          # soluk, eskimiş kiremit (doygun kırmızı değil)
const C_MARBLE := Color("b4ac9c")
const PARAPET_H := 1.2

static var _mat_cache := {}


## G26 sur pilotu (KARAR 1): true iken kulelerin görünen ağı kurulmaz; çarpışmaları (_carp_*) aynı kurulur.
class SurKuleGizle:
	static var acik := false


# ------------------------------------------------------------------ malzeme

## lod 0–1: köşe rengi (onarım yaması) × taban rengi, "ashlar" desenli (şehir kurucusu sur taşı gölgelendiricisine çevirir).
## lod 2: uzak pişirici köşe rengini okumaz: taban rengi malzemede, desen "ashlar_far".
static func _tas_mat(col: Color, lod: int) -> StandardMaterial3D:
	var key := "%s|%d" % [col.to_html(), mini(lod, 2)]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := Props.mat(col, 0.0, false, "ashlar" if lod < 2 else "ashlar_far")
	_mat_cache[key] = m
	return m


# ------------------------------------------------------------------ ağ yardımcıları

class Ag:
	var st := SurfaceTool.new()
	var n := 0
	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	## Üçgen; nrm: istenen dış normal (sarım ona göre çevrilir)
	func tri(a: Vector3, b: Vector3, c: Vector3, nrm: Vector3, col := Color.WHITE) -> void:
		var cr := (b - a).cross(c - a)
		if cr.length_squared() < 1e-10:
			return
		# Godot: ön yüz saat yönünde (normal tarafından bakınca)
		if cr.dot(nrm) > 0.0:
			var t := b
			b = c
			c = t
		var nn := nrm.normalized()
		for v: Vector3 in [a, b, c]:
			st.set_color(col)
			st.set_normal(nn)
			st.add_vertex(v)
		n += 1
	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, nrm: Vector3, col := Color.WHITE) -> void:
		tri(a, b, c, nrm, col)
		tri(a, c, d, nrm, col)
	## Düz yüzün normalini kendisi bulur; dis: yüzün dışa baktığı yaklaşık yön
	func quad_auto(a: Vector3, b: Vector3, c: Vector3, d: Vector3, dis: Vector3, col := Color.WHITE) -> void:
		var nrm := (b - a).cross(d - a)
		if nrm.dot(dis) < 0.0:
			nrm = -nrm
		quad(a, b, c, d, nrm, col)
	## Kenar çerçeveli kutu (yerel eksenler: t yatay, nrm dışa, yukarı Y)
	func kutu(o: Vector3, t: Vector3, nrm: Vector3, w: float, h: float, dp: float, col := Color.WHITE, alt := false) -> void:
		var a := o - t * w * 0.5
		var b := o + t * w * 0.5
		var u := Vector3.UP * h
		var f := nrm * dp
		quad(a + f, b + f, b + f + u, a + f + u, nrm, col)                 # ön
		quad(a, b, b + u, a + u, -nrm, col)                                # arka
		quad(a + u, b + u, b + u + f, a + u + f, Vector3.UP, col)          # üst
		quad(a, a + f, a + f + u, a + u, -t, col)                          # sol
		quad(b, b + f, b + f + u, b + u, t, col)                           # sağ
		if alt:
			quad(a, b, b + f, a + f, Vector3.DOWN, col)
	func mesh_ekle(p: Node3D, mat: Material, ad: String, golge := true) -> MeshInstance3D:
		if n == 0 or SurKuleGizle.acik:
			return null      # G26 sur pilotu: görünüş G-model kabuğundan (çarpışma ayrı kurulur, değişmez)
		var mi := MeshInstance3D.new()
		mi.name = ad
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.set_meta("no_walk", true)
		if not golge:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(mi)
		return mi


static func _merkez(poly: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for v in poly:
		c += v
	return c / maxf(1.0, poly.size())


## Dışbükey çokgeni d kadar dışa (d < 0: içe) öteler; köşe sayısı korunur
static func _otele(poly: PackedVector2Array, d: float) -> PackedVector2Array:
	if absf(d) < 1e-5:
		return poly
	var c := _merkez(poly)
	var out := PackedVector2Array()
	var n := poly.size()
	for i in n:
		var a := poly[(i - 1 + n) % n]
		var b := poly[i]
		var e := poly[(i + 1) % n]
		var n1 := _dis_normal(a, b, c)
		var n2 := _dis_normal(b, e, c)
		var bis := (n1 + n2)
		if bis.length() < 1e-4:
			bis = n1
		bis = bis.normalized()
		var k := maxf(bis.dot(n1), 0.35)
		out.append(b + bis * (d / k))
	return out


static func _dis_normal(a: Vector2, b: Vector2, c: Vector2) -> Vector2:
	var e := (b - a).normalized()
	var nn := Vector2(e.y, -e.x)
	if nn.dot((a + b) * 0.5 - c) < 0.0:
		nn = -nn
	return nn


static func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


# ------------------------------------------------------------------ plan çokgenleri

## İç sur kulesi planı. tur: 0 kare (pahlı), 1 sekizgen, 2 altıgen
static func plan_ic(cx: float, w: float, zb: float, zf: float, tur: int) -> PackedVector2Array:
	var x0 := cx - w * 0.5
	var x1 := cx + w * 0.5
	var p := PackedVector2Array()
	p.append(Vector2(x0, zb))
	p.append(Vector2(x1, zb))
	match tur:
		1:
			var c := w * 0.3
			p.append(Vector2(x1, zf - c))
			p.append(Vector2(x1 - c, zf))
			p.append(Vector2(x0 + c, zf))
			p.append(Vector2(x0, zf - c))
		2:
			var a := w * 0.42
			p.append(Vector2(x1, zf - a))
			p.append(Vector2(cx + w * 0.26, zf))
			p.append(Vector2(cx - w * 0.26, zf))
			p.append(Vector2(x0, zf - a))
		_:
			var c2 := 0.45
			p.append(Vector2(x1, zf - c2))
			p.append(Vector2(x1 - c2, zf))
			p.append(Vector2(x0 + c2, zf))
			p.append(Vector2(x0, zf - c2))
	return p


## Dış sur kulesi planı. tur: 0 kare (pahlı), 1 U (yarım yuvarlak ön)
static func plan_dis(cx: float, w: float, z0: float, zf: float, tur: int, seg := 7) -> PackedVector2Array:
	var x0 := cx - w * 0.5
	var x1 := cx + w * 0.5
	var p := PackedVector2Array()
	p.append(Vector2(x0, z0))
	p.append(Vector2(x1, z0))
	if tur == 1:
		var r := w * 0.5
		var zc := zf - r
		for i in seg + 1:
			var a := PI * float(i) / float(seg)
			p.append(Vector2(cx + r * cos(a), zc + r * sin(a)))
	else:
		var c := 0.35
		p.append(Vector2(x1, zf - c))
		p.append(Vector2(x1 - c, zf))
		p.append(Vector2(x0 + c, zf))
		p.append(Vector2(x0, zf - c))
	return p


# ------------------------------------------------------------------ profil örücü

## Halka halka gövde. prof: [[y, öteleme], …]; ardışık iki nokta bir bant (y eşitse yatay basamak).
## kapi: {kenar_indeksi: [[t0, t1, y_ust], …]} (kenar boyunca 0–1 aralığı; bant y'si y_ust'ten aşağıdaysa boşluk).
## tint: Callable(kenar, y, t) -> Color (onarım yaması; null ise beyaz). sall: köşe oynatma genliği.
static func _or(ag: Ag, poly: PackedVector2Array, prof: Array, kapi: Dictionary, tint: Callable, sall: float, seed: int, bolum := 1, atla_arka := false) -> void:
	var c := _merkez(poly)
	var n := poly.size()
	var rings: Array = []
	for k in prof.size():
		var pr: Array = prof[k]
		var ring := _otele(poly, float(pr[1]))
		if sall > 0.0 and k > 0 and k < prof.size() - 1:
			# taş sırası girinti-çıkıntısı (yalnız köşeler; kenar çizgisi kırılır)
			var r2 := PackedVector2Array()
			for i in n:
				var h := fposmod(sin(float(i) * 12.9898 + float(k) * 78.233 + float(seed) * 0.37) * 43758.5453, 1.0)
				var dn := (ring[i] - c).normalized()
				r2.append(ring[i] + dn * (h - 0.5) * sall)
			ring = r2
		rings.append(ring)
	for k in range(prof.size() - 1):
		var ya: float = prof[k][0]
		var yb: float = prof[k + 1][0]
		var A: PackedVector2Array = rings[k]
		var B: PackedVector2Array = rings[k + 1]
		for i in n:
			var j := (i + 1) % n
			if atla_arka and i == 0:
				continue
			var nrm2 := _dis_normal(poly[i], poly[j], c)
			var nrm := Vector3(nrm2.x, 0.0, nrm2.y)
			if absf(ya - yb) < 1e-4:
				# yatay basamak: dışa çıkıyorsa alt yüz (aşağı bakar), içe giriyorsa üst yüz
				var up := float(prof[k + 1][1]) < float(prof[k][1])
				ag.quad(_v3(A[i], ya), _v3(A[j], ya), _v3(B[j], yb), _v3(B[i], yb), Vector3.UP if up else Vector3.DOWN)
				continue
			var gaps: Array = kapi.get(i, [])
			var parcalar: Array = [[0.0, 1.0]]
			for g: Array in gaps:
				if minf(ya, yb) >= float(g[3]) - 0.01 and maxf(ya, yb) <= float(g[2]) + 0.01:
					parcalar = IstSurlar._segs(0.0, 1.0, [[float(g[0]), float(g[1])]])
			# yükseklik bölümü (onarım yaması için)
			var nb := maxi(1, bolum) if not tint.is_null() else 1
			var elen := poly[i].distance_to(poly[j])
			var nc := maxi(1, int(ceil(elen / 3.2))) if not tint.is_null() else 1
			for pc: Array in parcalar:
				var t0: float = pc[0]
				var t1: float = pc[1]
				for r in nb:
					var y0 := lerpf(ya, yb, float(r) / nb)
					var y1 := lerpf(ya, yb, float(r + 1) / nb)
					for s in nc:
						var u0 := lerpf(t0, t1, float(s) / nc)
						var u1 := lerpf(t0, t1, float(s + 1) / nc)
						var a0 := A[i].lerp(A[j], u0).lerp(B[i].lerp(B[j], u0), float(r) / nb)
						var a1 := A[i].lerp(A[j], u1).lerp(B[i].lerp(B[j], u1), float(r) / nb)
						var b0 := A[i].lerp(A[j], u0).lerp(B[i].lerp(B[j], u0), float(r + 1) / nb)
						var b1 := A[i].lerp(A[j], u1).lerp(B[i].lerp(B[j], u1), float(r + 1) / nb)
						var col := Color.WHITE
						if not tint.is_null():
							col = tint.call(i, (y0 + y1) * 0.5, (u0 + u1) * 0.5)
						ag.quad_auto(_v3(a0, y0), _v3(a1, y0), _v3(b1, y1), _v3(b0, y1), nrm, col)


## Yatay kapak (yelpaze): çokgen y'de, normal up/down
static func _kapak(ag: Ag, poly: PackedVector2Array, y: float, up := true) -> void:
	var c := _merkez(poly)
	for i in poly.size():
		var j := (i + 1) % poly.size()
		ag.tri(_v3(c, y), _v3(poly[i], y), _v3(poly[j], y), Vector3.UP if up else Vector3.DOWN)


## İki çokgen arasında yatay halka (korkuluk tepesi)
static func _halka(ag: Ag, dis: PackedVector2Array, ic: PackedVector2Array, y: float, atla: Dictionary = {}) -> void:
	for i in dis.size():
		var j := (i + 1) % dis.size()
		if atla.has(i):
			continue
		ag.quad(_v3(dis[i], y), _v3(dis[j], y), _v3(ic[j], y), _v3(ic[i], y), Vector3.UP)


## Mazgal dişleri: korkuluk çokgeni (dış, iç) kenarları boyunca; boşluklu kenarlar (gap) atlanır
static func _disler(ag: Ag, dis: PackedVector2Array, ic: PackedVector2Array, y: float, seed: int, gaps: Dictionary, hasar: float, uzun := true) -> void:
	var c := _merkez(dis)
	var n := dis.size()
	var sayac := 0
	for i in n:
		var j := (i + 1) % n
		var L := dis[i].distance_to(dis[j])
		if L < 1.4:
			continue
		var t2 := (dis[j] - dis[i]) / L
		var nrm2 := _dis_normal(dis[i], dis[j], c)
		var dp := (dis[i] - ic[i]).dot(nrm2)
		var m := maxi(1, floori((L - 0.4) / 1.8))
		var off := (L - (m - 1) * 1.8) * 0.5
		for k in m:
			var s := off + k * 1.8
			var tt := s / L
			var kesik := false
			for g: Array in gaps.get(i, []):
				if tt > float(g[0]) - 0.9 / L and tt < float(g[1]) + 0.9 / L:
					kesik = true
			if kesik:
				continue
			sayac += 1
			var h := fposmod(sin(float(sayac) * 3.17 + float(seed) * 1.71) * 9137.13, 1.0)
			if h < 0.08 * hasar:
				continue                                  # eksik diş
			var yuk := 0.75 if uzun else 0.6
			if h < 0.2 * hasar:
				yuk = 0.32 + h                            # kırık diş
			var o2 := dis[i] + t2 * s - nrm2 * dp
			var w := 0.95 + (h - 0.5) * 0.12
			ag.kutu(_v3(o2, y), Vector3(t2.x, 0, t2.y), Vector3(nrm2.x, 0, nrm2.y), w, yuk, dp)


# ------------------------------------------------------------------ pencere, kapı, çatlak

## Kemerli açıklık: koyu iç (dikdörtgen + yarım daire yelpaze) yüzün dpk kadar içinde, çevresinde taş söve ve tuğla
## kemer taşları (yüzden dışa çıkar: derinlik gölgesi). o: açıklığın alt orta noktası yüz düzleminde.
static func _kemer(tas: Ag, koyu: Ag, tug: Ag, o: Vector3, t: Vector3, nrm: Vector3, w: float, h: float, lod: int) -> void:
	var r := w * 0.5
	var hy := h - r
	var f := nrm * 0.03
	# koyu iç
	var a := o - t * r + f
	var b := o + t * r + f
	koyu.quad(a, b, b + Vector3.UP * hy, a + Vector3.UP * hy, nrm)
	var segs := 6 if lod == 0 else 3
	var cen := o + Vector3.UP * hy + f
	for i in segs:
		var a0 := PI * float(i) / segs
		var a1 := PI * float(i + 1) / segs
		koyu.tri(cen, cen + (t * cos(a0) + Vector3.UP * sin(a0)) * r, cen + (t * cos(a1) + Vector3.UP * sin(a1)) * r, nrm)
	if lod > 0:
		return
	# söve (iki yan), denizlik, kemer taşları (yüzden 0,22 m çıkar; açıklığın içi gölgede kalır)
	var dp := 0.22
	# söve taşları üst üste tek tek (boy, en ve çıkıntı taştan taşa değişir; tek parça düz direk duvar deseniyle bölünüyordu)
	for yan: float in [-1.0, 1.0]:
		var y := 0.0
		var k := 0
		while y < hy - 0.02:
			var h1 := IstSurlarKapi._h(o.x * 0.37 + yan * 3.0 + float(k), o.y + w)
			var h2 := IstSurlarKapi._h(o.z * 0.41 + float(k) * 1.7, yan + h)
			var s := (0.36 + 0.24 * h1) * minf(1.0, w)
			if hy - y - s < 0.22:
				s = hy - y
			var en := (0.27 if k % 2 == 0 else 0.43) * minf(1.0, w * 0.85) + 0.03 * h2
			_sove_tasi(tug, o + t * yan * (r + en * 0.5) + Vector3.UP * y, t, nrm, en, s - 0.012, dp - 0.05 * h2, IstSurlarKapi.tas_renk(h1))
			y += s
			k += 1
	tas.kutu(o - Vector3.UP * 0.16, t, nrm, w + 0.6, 0.16, dp + 0.06)
	# TUR-14: kemer 7 iri Props tuğla kutusu (parlak turuncu toon, 40 × 34 cm) değil, Romanos kemerinin kalemi (kesme taş kama +
	# üçer tuğla demeti, harç yatağı; sur taşı gölgelendiricisi; tug ağı artık o malzemede). Eski çıkıntı ≈ 0,2 m.
	IstSurlarKapi.arch_yon(tug, cen - f - Vector3.UP * 0.13, t, nrm, r + 0.02, 0.36, false)


## Söve taşı: ön kenarı pahlı kesme taş (o: duvar yüzünde taşın alt orta noktası)
static func _sove_tasi(ag: Ag, o: Vector3, t: Vector3, nrm: Vector3, w: float, h: float, dp: float, col: Color) -> void:
	var pah := 0.022
	var d: Array = []      # duvar yüzü, pah dibi, ön yüz: dörder köşe
	for q: Array in [[0.0, 0.0], [dp - pah, 0.0], [dp, pah]]:
		var x := w * 0.5 - float(q[1])
		var g := o + nrm * float(q[0])
		d.append([g - t * x + Vector3.UP * float(q[1]), g + t * x + Vector3.UP * float(q[1]),
			g + t * x + Vector3.UP * (h - float(q[1])), g - t * x + Vector3.UP * (h - float(q[1]))])
	ag.quad(d[2][0], d[2][1], d[2][2], d[2][3], nrm, col)
	var yon := [Vector3.DOWN, t, Vector3.UP, -t]
	for i in 4:
		var j := (i + 1) % 4
		ag.quad(d[0][i], d[0][j], d[1][j], d[1][i], yon[i], col.darkened(0.05))
		ag.quad(d[1][i], d[1][j], d[2][j], d[2][i], (yon[i] as Vector3) + nrm, col)


## Kule kapısının kanadı: kemere oturan altı meşe tahta, üç demir kuşak, başlı çivi ve halka. Kuşatmada kule kapısı kapalı
## durur (açıklık kapkara bir delikti).
static func _kapi_kanat(ah: Ag, de: Ag, o: Vector3, t: Vector3, nrm: Vector3, w: float, h: float) -> void:
	var r := w * 0.5
	var hy := h - r
	var tw := w / 6.0
	for i in 6:
		var h1 := IstSurlarKapi._h(o.x * 0.53 + float(i), o.z)
		var x0 := -r + tw * i + 0.005
		var x1 := x0 + tw - 0.010
		var xm := (x0 + x1) * 0.5
		var g := o + nrm * (0.065 + 0.014 * h1)
		var y0 := 0.02 + 0.03 * h1
		var k0 := g + t * x0 + Vector3.UP * (hy + sqrt(maxf(0.0, r * r - x0 * x0)))
		var k1 := g + t * x1 + Vector3.UP * (hy + sqrt(maxf(0.0, r * r - x1 * x1)))
		var col := Color(0.41, 0.345, 0.285).lightened(0.05 * h1).darkened(0.22 * IstSurlarKapi._h(float(i) * 1.9, o.x))
		ah.quad(g + t * x0 + Vector3.UP * y0, g + t * x1 + Vector3.UP * y0, k1, k0, nrm, col)
		ah.tri(k0, k1, g + t * xm + Vector3.UP * (hy + sqrt(maxf(0.0, r * r - xm * xm))), nrm, col)
	for yy: float in [0.32, hy * 0.55, hy - 0.12]:
		de.kutu(o + Vector3.UP * yy, t, nrm, w - 0.05, 0.075, 0.094, Color.WHITE, true)
		for i in 6:
			var c := o + t * (-r + tw * (i + 0.5)) + Vector3.UP * (yy + 0.0375)
			var tepe := c + nrm * 0.118
			for q in 4:
				var a0 := TAU * q / 4.0
				var a1 := TAU * (q + 1) / 4.0
				var p0 := c + nrm * 0.094 + (t * cos(a0) + Vector3.UP * sin(a0)) * 0.024
				var p1 := c + nrm * 0.094 + (t * cos(a1) + Vector3.UP * sin(a1)) * 0.024
				de.tri(p0, p1, tepe, nrm + (t * cos((a0 + a1) * 0.5) + Vector3.UP * sin((a0 + a1) * 0.5)) * 0.9)
	# halka: orta kuşağın altında, kenara yakın
	var hc := o + t * (r - 0.30) + Vector3.UP * (hy * 0.55 - 0.075) + nrm * 0.10
	for q in 10:
		var a0 := TAU * q / 10.0
		var a1 := TAU * (q + 1) / 10.0
		var u0 := t * cos(a0) + Vector3.UP * sin(a0)
		var u1 := t * cos(a1) + Vector3.UP * sin(a1)
		de.quad(hc + u0 * 0.062, hc + u1 * 0.062, hc + u1 * 0.080 , hc + u0 * 0.080, nrm)


## Ok yarığı (gövdede): dar koyu açıklık, üstünde lento taşı
static func _yarik(tas: Ag, koyu: Ag, o: Vector3, t: Vector3, nrm: Vector3, h: float, lod: int) -> void:
	var f := nrm * 0.04
	koyu.quad(o - t * 0.09 + f, o + t * 0.09 + f, o + t * 0.09 + Vector3.UP * h + f, o - t * 0.09 + Vector3.UP * h + f, nrm)
	if lod == 0:
		tas.kutu(o + Vector3.UP * h, t, nrm, 0.7, 0.22, 0.12)


## Çatlak: dipten yukarı kırıla kırıla incelen yarık ve dalları; ortası koyu, bir yanında kopmuş taşın açık yüzü, öbür yanında
## gölge (Bölüm 18b'deki korkuluk çatlağının dili). Eskiden eşit kalınlıkta düz siyah şeritti, taşa çizilmiş gibi duruyordu.
## o: çizginin dibi, DUVAR ÇİZGİSİNDE (şevsiz plan kenarı); sev(y): duvar yüzünün o yükseklikte plandan ne kadar dışarıda
## olduğu; u0, u1: kenar boyunca (t) çizginin kalabileceği aralık (kenarın dışına, boşluğa çıkmasın)
static func _catlak(yar: Ag, o: Vector3, t: Vector3, nrm: Vector3, boy: float, seed: int, sev: Callable, u0: float, u1: float) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = seed * 7919 + 1453
	var p := Vector2(clampf(0.0, u0, u1), 0.0)      # x: kenar boyunca, y: dipten yukarı
	var ana: Array = [[p, 0.05, rn.randf(), rn.randf()]]      # [yer, en, iki kenarın kırıklığı]
	var dallar: Array = []
	var taraf := 1.0 if rn.randf() < 0.5 else -1.0
	var egim := rn.randf_range(-0.16, 0.16)      # bütün çatlağın yatıklığı
	while p.y < boy:
		var dy := minf(rn.randf_range(0.14, 0.42), boy - p.y)
		var du := taraf * rn.randf_range(0.03, 0.3) + egim * dy
		if p.x + du < u0 or p.x + du > u1:
			egim = -egim
			du = -du
		taraf = -taraf if rn.randf() < 0.72 else taraf
		p = Vector2(clampf(p.x + du, u0, u1), p.y + maxf(dy, 0.02))
		var k := clampf(p.y / boy, 0.0, 1.0)
		var en := 0.17 * minf(1.0, 0.35 + k * 5.0) * pow(1.0 - k, 0.7) * rn.randf_range(0.65, 1.15)      # dibe ve tepeye doğru incelir
		ana.append([p, en, rn.randf(), rn.randf()])
		if rn.randf() < 0.24 and k > 0.06 and k < 0.85:      # yana ayrılan ince dal
			var kol: Array = [[p, en * 0.55, 0.5, 0.5]]
			var q := p
			var yon := -signf(du) if du != 0.0 else 1.0
			var kb := rn.randf_range(0.5, 1.3) * (1.0 - k * 0.5)
			for i in 4:
				q += Vector2(yon * rn.randf_range(0.12, 0.3), rn.randf_range(0.05, 0.34)) * kb
				if q.x < u0 or q.x > u1 or q.y > boy:
					break
				kol.append([q, en * 0.55 * (0.72 - i * 0.24), rn.randf(), rn.randf()])
			if kol.size() > 1:
				(kol[-1] as Array)[1] = 0.0
				dallar.append(kol)
	(ana[-1] as Array)[1] = 0.0
	for kol: Array in dallar:
		_catlak_kol(yar, kol, o, t, nrm, sev, 0.029)
	_catlak_kol(yar, ana, o, t, nrm, sev, 0.033)


static func _catlak_kol(yar: Ag, l: Array, o: Vector3, t: Vector3, nrm: Vector3, sev: Callable, dis: float) -> void:
	var kes: Array = []
	for i in l.size():
		var y := ((l[mini(i + 1, l.size() - 1)][0] as Vector2) - (l[maxi(i - 1, 0)][0] as Vector2)).orthogonal().normalized()
		var w: float = l[i][1]
		var c: Vector2 = l[i][0]
		var s0 := c - y * w * lerpf(0.2, 0.6, float(l[i][2]))
		var s1 := c + y * w * lerpf(0.2, 0.6, float(l[i][3]))
		var n4: Array = []
		for v: Vector2 in [s0 - y * w * lerpf(0.08, 0.6, float(l[i][3])), s0, s1, s1 + y * w * 0.25]:
			n4.append(o + t * v.x + Vector3.UP * v.y + nrm * (float(sev.call(o.y + v.y)) + dis))
		kes.append(n4)
	for i in kes.size() - 1:
		for k: Array in [[0, C_YARIK_ACIK], [1, C_DARK], [2, C_YARIK_GOLGE]]:
			var j: int = k[0]
			yar.quad(kes[i][j], kes[i][j + 1], kes[i + 1][j + 1], kes[i + 1][j], nrm, k[1])


## Düşmüş taşın yeri: kenarı kırık oyuk; tepesi gölgede, dibinde ışık alan taş yüzü (eskiden düz siyah dikdörtgendi, levha
## sanılıyordu). o: oyuğun dibinin ortası, duvar çizgisinde; sev(y): _catlak'taki gibi
static func _eksik_tas(yar: Ag, o: Vector3, t: Vector3, nrm: Vector3, seed: int, sev: Callable) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = seed * 104729 + 53
	var yer := func(v: Vector2, dis: float) -> Vector3:
		return o + t * v.x + Vector3.UP * v.y + nrm * (float(sev.call(o.y + v.y)) + dis)
	var ic: Array = []
	var ds: Array = []
	for q: Vector2 in [Vector2(-0.4, 0.02), Vector2(-0.14, 0.0), Vector2(0.18, 0.0), Vector2(0.41, 0.03), Vector2(0.43, 0.22), Vector2(0.39, 0.4), Vector2(0.1, 0.43), Vector2(-0.2, 0.41), Vector2(-0.42, 0.38), Vector2(-0.43, 0.18)]:
		var v := q + Vector2(rn.randf_range(-0.05, 0.05), rn.randf_range(-0.035, 0.035))
		ic.append(v)
		var m := v - Vector2(0.0, 0.2)
		ds.append(v + m.normalized() * rn.randf_range(0.03, 0.09))
	var orta: Vector3 = yer.call(Vector2(0.0, 0.2), 0.022)
	for i in ic.size():
		var j := (i + 1) % ic.size()
		yar.tri(orta, yer.call(ic[i], 0.022), yer.call(ic[j], 0.022), nrm, C_DARK)
		var alt: bool = (ic[i] as Vector2).y + (ic[j] as Vector2).y < 0.24
		yar.quad(yer.call(ic[i], 0.022), yer.call(ic[j], 0.022), yer.call(ds[j], 0.018), yer.call(ds[i], 0.018), nrm, C_YARIK_ACIK if alt else C_YARIK_GOLGE)


static var _yarik_m: StandardMaterial3D

## Çatlak ve oyuk ağının malzemesi: renk köşelerde
static func _yarik_mat() -> StandardMaterial3D:
	if _yarik_m == null:
		_yarik_m = StandardMaterial3D.new()
		_yarik_m.vertex_color_use_as_albedo = true
		_yarik_m.vertex_color_is_srgb = true
		_yarik_m.roughness = 1.0
		_yarik_m.metallic_specular = 0.0
	return _yarik_m


## Şev (batter): kaide üstünde (1,1 m) bat kadar dışarıda, beden üstünde (yf) 0
static func _sev(bat: float, yf: float, y: float) -> float:
	return lerpf(bat, 0.0, clampf((y - 1.1) / (yf - 1.1), 0.0, 1.0))


static func _sev2(bat: float, OTH: float, y: float) -> float:
	return lerpf(bat, 0.0, clampf((y - 0.85) / (OTH - 0.5 - 0.85), 0.0, 1.0))


# ------------------------------------------------------------------ İÇ SUR KULESİ

## p: dilim kökü (yerel çerçeve: +x sur boyu, +z dışa). Kule ağları ve çarpışması p'ye eklenir.
## g: {cx, w, zb, zf, yf (beden/yürüme yolu), HT (teras), yc (oda tavanı), tur, tohum, hasar, cati, yazit, tas, kapi_z0, kapi_z1, kapi_h}
static func ic_kule(p: Node3D, g: Dictionary, lod: int) -> void:
	var cx: float = g["cx"]
	var w: float = g["w"]
	var zb: float = g["zb"]
	var zf: float = g["zf"]
	var yf: float = g["yf"]
	var HT: float = g["HT"]
	var yc: float = g["yc"]
	var tur: int = g["tur"]
	var seed: int = g["tohum"]
	var hasar: float = g.get("hasar", 1.0)
	var stone: Color = g.get("tas", C_STONE)
	var poly := plan_ic(cx, w, zb, zf, tur)
	var c2 := _merkez(poly)
	var tas := Ag.new()
	var koyu := Ag.new()
	var yar := Ag.new()      # çatlak ve oyuklar (renk köşede)
	var tug := Ag.new()
	var ahs := Ag.new()
	var ys1 := 0.9 + (yf - 0.9) * 0.5
	var y_base := -2.0
	var bat := 0.3                                    # şev: dipte 0,3 m dışa
	# yürüme yolu kapıları (yan kenarlar, yf … yf+kh): kenar indeksleri x0 (5) ve x1 (1) tarafı
	var kz0: float = g.get("kapi_z0", -1.1)
	var kz1: float = g.get("kapi_z1", 1.1)
	var kh: float = g.get("kapi_h", 3.0)
	var kapi := {}
	for ei in [1, poly.size() - 1]:
		var a := poly[ei]
		var b := poly[(ei + 1) % poly.size()]
		var ta := (kz0 - a.y) / (b.y - a.y)
		var tb := (kz1 - a.y) / (b.y - a.y)
		kapi[ei] = [[minf(ta, tb), maxf(ta, tb), yf + kh, yf]]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var yamalar: Array = []
	for i in 3 + int(hasar * 2.0):
		yamalar.append([rng.randi_range(0, poly.size() - 1), rng.randf_range(1.0, HT - 3.0), rng.randf_range(0.2, 0.8), rng.randf_range(1.2, 3.0), rng.randf_range(0.84, 0.93)])
	var tint := func(e: int, y: float, t: float) -> Color:
		for ym: Array in yamalar:
			if int(ym[0]) == e and absf(y - float(ym[1])) < float(ym[3]) and absf(t - float(ym[2])) < 0.3:
				var v: float = ym[4]
				return Color(v, v * 0.98, v * 0.93)
		return Color.WHITE
	if lod == 0:
		var prof: Array = [
			[y_base, bat + 0.35], [0.7, bat + 0.35], [1.1, bat],
			[ys1, _sev(bat, yf, ys1)], [ys1, _sev(bat, yf, ys1) + 0.16], [ys1 + 0.32, _sev(bat, yf, ys1) + 0.16], [ys1 + 0.32, _sev(bat, yf, ys1 + 0.32)],
			[yf, 0.0], [yf + kh, 0.0], [yf + kh, 0.15], [yf + kh + 0.34, 0.15], [yf + kh + 0.34, 0.0],
			[HT - 0.95, 0.0], [HT - 0.95, 0.16], [HT - 0.65, 0.16], [HT - 0.65, 0.32], [HT - 0.35, 0.32], [HT - 0.35, 0.46],
			[HT + PARAPET_H, 0.46],
		]
		# TUR-13 (tasima8 26/an_08 "Romanos iç kapısının iki yanında kutu gibi gri taş bloklar"): iç kule şehir yanında
		# surdan çıkmaz (Theodosius kuleleri peribolosa çıkar). Kaide ve gövde (sur yolu düzeyine dek) şehir kenarı surun
		# 1 m İÇİNE çekilmiş çokgenle örülür: kaidenin şehir yüzündeki 0,8 m'lik çıkıntısı ve yan kenarların şehir ucunda
		# kapı geçidine taşan kutu uçları surun içinde kalır. Sur yolunun üstü (yf'den yukarı) eskisi gibi; alt kenarı kapalı.
		var iy := 0
		for k in prof.size():
			if absf(float(prof[k][0]) - yf) < 1e-4 and float(prof[k][1]) == 0.0:
				iy = k
				break
		var poly_k := plan_ic(cx, w, float(g.get("zi0", zb + 0.15)) + 1.0, zf, tur)
		_or(tas, poly_k, prof.slice(0, iy + 1), kapi, tint, 0.06, seed, 3, false)
		_or(tas, poly, [[yf, -1.0]] + prof.slice(iy), kapi, tint, 0.06, seed, 3, false)
		# korkuluk tepesi ve iç yüzü, teras
		var pd := _otele(poly, 0.46)
		var pi := _otele(poly, 0.0)
		_halka(tas, pd, pi, HT + PARAPET_H)
		_or(tas, pi, [[HT + PARAPET_H, 0.0], [HT, 0.0]], {}, Callable(), 0.0, seed)
		# iç yüz normal içe: örücü dışa bakar; iç yüz için ters çokgen yerine ayrı: korkuluğun iç yüzü
		_ic_yuz(tas, pi, HT, HT + PARAPET_H)
		_kapak(tas, pi, HT, true)
		_disler(tas, pd, pi, HT + PARAPET_H, seed, {}, hasar)
		# üst oda içi: iç duvarlar (kapı boşluklu), tavan, döşeme; kapı söveleri (eski kutu odasıyla aynı yerde)
		var ici := _otele(poly, -0.7)
		_ic_yuz(tas, ici, yf, yc, kapi)
		_kapak(tas, ici, yc, false)
		_kapak(tas, ici, yf + 0.02, true)
		for ei: int in kapi:
			var gp: Array = kapi[ei][0]
			var a := poly[ei]
			var b := poly[(ei + 1) % poly.size()]
			var ai := ici[ei]
			var bi := ici[(ei + 1) % ici.size()]
			for tt: float in [float(gp[0]), float(gp[1])]:
				var po := a.lerp(b, tt)
				var pin := ai.lerp(bi, tt)
				var dz := 1.0 if tt == float(gp[0]) else -1.0
				var e2 := (b - a).normalized() * dz
				tas.quad(_v3(po, yf), _v3(pin, yf), _v3(pin, yf + kh), _v3(po, yf + kh), Vector3(e2.x, 0, e2.y))
			var p0 := a.lerp(b, float(gp[0]))
			var p1 := a.lerp(b, float(gp[1]))
			var q0 := ai.lerp(bi, float(gp[0]))
			var q1 := ai.lerp(bi, float(gp[1]))
			tas.quad(_v3(p0, yf + kh), _v3(p1, yf + kh), _v3(q1, yf + kh), _v3(q0, yf + kh), Vector3.DOWN)
			# kapı kemeri (tuğla şerit), dış yüzde
			var nn := _dis_normal(a, b, c2)
			var te := (b - a).normalized()
			for kk in 5:
				var am := PI * (float(kk) + 0.5) / 5.0
				var pm := (p0 + p1) * 0.5 + te * cos(am) * ((p1 - p0).length() * 0.5 + 0.12)
				tug.kutu(_v3(pm, yf + kh + sin(am) * 0.45 - 0.1), Vector3(te.x, 0, te.y), Vector3(nn.x, 0, nn.y), 0.34, 0.22, 0.12,
					IstSurlarKapi.tugla_renk(fposmod(float(kk) * 0.37 + pm.x * 0.13, 1.0), fposmod(float(kk) * 0.71 + pm.y * 0.29, 1.0)))
		# pencereler: üst oda ön ve yan-ön kenarlarında kemerli mazgal pencereleri; gövdede ok yarıkları
		var n := poly.size()
		for i in n:
			var a := poly[i]
			var b := poly[(i + 1) % n]
			var L := a.distance_to(b)
			var nn := _dis_normal(a, b, c2)
			if nn.y < -0.5:
				# şehir yüzü: kule kapısı (dipte, kemerli) ve bir pencere. TUR-13: kaide şehir yanında surun içinde: kapı sur yüzünde
				var mid := (a + b) * 0.5
				mid.y = float(g.get("zi0", zb + 0.15))
				var te := (b - a) / L
				_kemer(tas, koyu, tug, _v3(mid, 0.0), Vector3(te.x, 0, te.y), Vector3(nn.x, 0, nn.y), 1.5, 2.6, lod)
				if lod == 0:
					var ah := Ag.new()
					var de := Ag.new()
					_kapi_kanat(ah, de, _v3(mid, 0.0), Vector3(te.x, 0, te.y), Vector3(nn.x, 0, nn.y), 1.5, 2.6)
					ah.mesh_ekle(p, IstSurlarKapi.kanat_mat(), "Ahsap_KuleKapi", false)
					de.mesh_ekle(p, Props.mat(Color("3a3634"), 0.0, false, ""), "Demir_KuleKapi", false)
				continue
			var mid2 := (a + b) * 0.5
			if mid2.y < float(g.get("zi1", 2.5)) + 0.6 and absf(nn.x) > 0.9:
				continue                                   # bedenin içinde kalan yan kenar
			var te2 := (b - a) / L
			var t3 := Vector3(te2.x, 0, te2.y)
			var n3 := Vector3(nn.x, 0, nn.y)
			# yan kenarda pencereyi beden dışında kalan parçaya kaydır
			var pm := mid2
			if absf(nn.x) > 0.9:
				var t_dis := clampf((float(g.get("zi1", 2.5)) + 0.4 - a.y) / (b.y - a.y), 0.0, 1.0)
				pm = a.lerp(b, lerpf(t_dis, 1.0, 0.5) if b.y > a.y else lerpf(0.0, t_dis, 0.5))
			var k := 2 if L > 5.5 and absf(nn.x) < 0.9 else 1
			for q in k:
				var off := (float(q) - (k - 1) * 0.5) * L * 0.42
				var po := pm + te2 * off
				if L >= 2.0:
					_kemer(tas, koyu, tug, _v3(po, yf + kh + 0.9), t3, n3, 0.95, 1.9, lod)
				var oy: float = _sev(bat, yf, 4.5)
				_yarik(tas, koyu, _v3(po + nn * oy, 3.2), t3, n3, 1.2, lod)
				_yarik(tas, koyu, _v3(po + nn * _sev(bat, yf, ys1 + 1.6), ys1 + 1.0), t3, n3, 1.1, lod)
		# çatlak ve eksik blok (bazı kulelerde)
		if seed % 3 == 1 or hasar > 1.5:
			var ei2 := 2 + seed % maxi(1, n - 3)
			if poly[ei2].distance_to(poly[(ei2 + 1) % n]) < 1.4:
				ei2 = 3                                    # yarım metrelik köşe pahı değil, ön yüz
			var a := poly[ei2]
			var b := poly[(ei2 + 1) % n]
			var nn := _dis_normal(a, b, c2)
			var te := (b - a).normalized()
			var kl := a.distance_to(b)
			_catlak(yar, _v3(a.lerp(b, 0.35), 1.3), Vector3(te.x, 0, te.y), Vector3(nn.x, 0, nn.y), yf - 2.2, seed,
				func(yy: float) -> float: return _sev(bat, yf, yy), -kl * 0.35 + 0.2, kl * 0.65 - 0.2)
		for i in 2 + int(hasar):
			var ei3 := rng.randi_range(1, n - 1)
			var a := poly[ei3]
			var b := poly[(ei3 + 1) % n]
			var nn := _dis_normal(a, b, c2)
			var te := (b - a).normalized()
			var yy := rng.randf_range(2.0, yf - 1.0)
			var po := a.lerp(b, rng.randf_range(0.2, 0.8))
			_eksik_tas(yar, _v3(po, yy), Vector3(te.x, 0, te.y), Vector3(nn.x, 0, nn.y), seed * 13 + i,
				func(y2: float) -> float: return _sev(bat, yf, y2))
		# dipte düşmüş taşlar (düzensiz blok, kutu değil: eğik, farklı boy)
		for i in 3 + int(hasar * 2.0):
			var ei4 := rng.randi_range(1, n - 1)
			var a := poly[ei4]
			var b := poly[(ei4 + 1) % n]
			var nn := _dis_normal(a, b, c2)
			if nn.y < -0.5:
				continue
			var po := a.lerp(b, rng.randf_range(0.1, 0.9)) + nn * rng.randf_range(0.9, 2.2)
			_moloz_tas(tas, _v3(po, 0.0), rng)
		# yazıt levhası (bazı kulelerde): mermer levha, çerçeveli; yazı yok (dönem kuralı: tabela/yazı yok), oyma çizgiler
		if bool(g.get("yazit", false)):
			var a := poly[3]
			var b := poly[4]
			var nn := _dis_normal(a, b, c2)
			var te := (b - a).normalized()
			var po := (a + b) * 0.5 + nn * _sev(bat, yf, ys1 - 1.6)
			var mer := Ag.new()
			mer.kutu(_v3(po, ys1 - 2.4), Vector3(te.x, 0, te.y), Vector3(nn.x, 0, nn.y), 2.4, 1.0, 0.08)
			for li in 3:
				koyu.quad(_v3(po - te * 0.95, ys1 - 2.15 + li * 0.25) + Vector3(nn.x, 0, nn.y) * 0.09, _v3(po + te * 0.95, ys1 - 2.15 + li * 0.25) + Vector3(nn.x, 0, nn.y) * 0.09, _v3(po + te * 0.95, ys1 - 2.1 + li * 0.25) + Vector3(nn.x, 0, nn.y) * 0.09, _v3(po - te * 0.95, ys1 - 2.1 + li * 0.25) + Vector3(nn.x, 0, nn.y) * 0.09, Vector3(nn.x, 0, nn.y))
			mer.mesh_ekle(p, Props.mat(C_MARBLE, 0.0, false, "marble"), "KuleYazit")
		# ahşap kırma çatı (bazı kulelerde): teras üstünde direkler, saçaklı dört/çok yüzlü çatı
		if bool(g.get("cati", false)):
			_cati(ahs, pi, HT, tur)
	elif lod == 1:
		var prof1: Array = [[y_base, bat + 0.3], [1.0, bat], [yf, 0.0], [yf, 0.15], [yf + 0.35, 0.15], [yf + 0.35, 0.0],
			[HT - 0.6, 0.0], [HT - 0.6, 0.4], [HT + PARAPET_H, 0.4]]
		_or(tas, poly, prof1, {}, Callable(), 0.05, seed)
		var pd1 := _otele(poly, 0.4)
		var pi1 := _otele(poly, -0.05)
		_halka(tas, pd1, pi1, HT + PARAPET_H)
		_kapak(tas, pi1, HT + 0.3, true)
		_disler_orta(tas, pd1, pi1, HT + PARAPET_H, seed, hasar)
		var n1 := poly.size()
		for i in n1:
			var a := poly[i]
			var b := poly[(i + 1) % n1]
			var nn := _dis_normal(a, b, c2)
			var L := a.distance_to(b)
			if nn.y < 0.3 or L < 2.0:
				continue
			var te := (b - a) / L
			_kemer(tas, koyu, tug, _v3((a + b) * 0.5, yf + 2.2), Vector3(te.x, 0, te.y), Vector3(nn.x, 0, nn.y), 1.0, 2.0, 1)
		if bool(g.get("cati", false)):
			_cati(ahs, pi1, HT, tur, true)
	else:
		var prof2: Array = [[y_base, bat + 0.2], [HT - 0.6, 0.0], [HT - 0.6, 0.38], [HT + PARAPET_H, 0.38]]
		_or(tas, poly, prof2, {}, Callable(), 0.0, seed, 1, false)
		_kapak(tas, _otele(poly, 0.38), HT + PARAPET_H, true)
		# TUR-7: uzak katmanda da diş silueti (mazgalsız düz kutu değil; aynı ağ, ek çizim yok)
		_disler_orta(tas, _otele(poly, 0.38), _otele(poly, -0.2), HT + PARAPET_H, seed, hasar)
		var a := poly[3]
		var b := poly[4]
		var nn := _dis_normal(a, b, c2)
		var te := (b - a).normalized()
		var mid := (a + b) * 0.5 + nn * 0.16
		koyu.quad(_v3(mid - te * 0.5, yf + 1.2), _v3(mid + te * 0.5, yf + 1.2), _v3(mid + te * 0.5, yf + 3.0), _v3(mid - te * 0.5, yf + 3.0), Vector3(nn.x, 0, nn.y))
	tas.mesh_ekle(p, _tas_mat(stone.darkened(0.02), lod), "Kule")
	koyu.mesh_ekle(p, Props.mat(C_DARK), "KuleKoyu", false)
	yar.mesh_ekle(p, _yarik_mat(), "KuleCatlak", false)
	var tmi: MeshInstance3D = tug.mesh_ekle(p, IstSurlarKapi.kemer_mat(), "Tas_KuleKemer")     # TUR-14: sur taşı gölgelendiricisi
	if tmi != null:
		tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ahs.mesh_ekle(p, Props.mat(C_ROOF, 0.0, false, ""), "KuleCati")
	if bool(g.get("cati", false)) and lod <= 1:
		var dir := Ag.new()
		for q: Vector2 in _otele(poly, -0.5):
			dir.kutu(_v3(q, HT), Vector3.RIGHT, Vector3.BACK, 0.22, PARAPET_H + 1.3, 0.22)
		dir.mesh_ekle(p, Props.mat(C_WOOD, 0.0, false, "wood"), "KuleDirek")
	# çarpışma
	if lod <= 1:
		_carp_prizma(p, _otele(poly, 0.1), 0.0, yf if lod == 0 else HT, true)
		if lod == 0:
			_carp_oda(p, poly, yf, yc, HT, kapi, kh)


## Korkuluğun iç yüzü (içe bakan normal), kapı boşluklu olabilir
static func _ic_yuz(ag: Ag, poly: PackedVector2Array, y0: float, y1: float, kapi: Dictionary = {}) -> void:
	var c := _merkez(poly)
	var n := poly.size()
	for i in n:
		var j := (i + 1) % n
		var nrm2 := -_dis_normal(poly[i], poly[j], c)
		var nrm := Vector3(nrm2.x, 0, nrm2.y)
		var parcalar: Array = [[0.0, 1.0]]
		var ust := y1
		if kapi.has(i):
			var g: Array = kapi[i][0]
			parcalar = IstSurlar._segs(0.0, 1.0, [[float(g[0]), float(g[1])]])
			# kapı üstü (lento üstündeki duvar) tam boy
			var ky: float = g[2]
			ag.quad(_v3(poly[i], ky), _v3(poly[j], ky), _v3(poly[j], y1), _v3(poly[i], y1), nrm)
			ust = ky
		for pc: Array in parcalar:
			var a := poly[i].lerp(poly[j], float(pc[0]))
			var b := poly[i].lerp(poly[j], float(pc[1]))
			ag.quad(_v3(a, y0), _v3(b, y0), _v3(b, ust), _v3(a, ust), nrm)


## Orta katman mazgal dişleri: yalnız ön, üst ve iki yan (arka yüz yok)
static func _disler_orta(ag: Ag, dis: PackedVector2Array, ic: PackedVector2Array, y: float, seed: int, hasar: float) -> void:
	var c := _merkez(dis)
	var n := dis.size()
	var sayac := 0
	for i in n:
		var j := (i + 1) % n
		var L := dis[i].distance_to(dis[j])
		if L < 1.4:
			continue
		var t2 := (dis[j] - dis[i]) / L
		var nrm2 := _dis_normal(dis[i], dis[j], c)
		if nrm2.y < -0.5:
			continue
		var m := maxi(1, floori((L - 0.4) / 1.8))
		var off := (L - (m - 1) * 1.8) * 0.5
		for k in m:
			sayac += 1
			var h := fposmod(sin(float(sayac) * 3.17 + float(seed) * 1.71) * 9137.13, 1.0)
			if h < 0.08 * hasar:
				continue
			var o := _v3(dis[i] + t2 * (off + k * 1.8), y)
			var t := Vector3(t2.x, 0, t2.y)
			var nn := Vector3(nrm2.x, 0, nrm2.y)
			var yuk := 0.75 if h >= 0.2 * hasar else 0.4
			var a := o - t * 0.48
			var b := o + t * 0.48
			var u := Vector3.UP * yuk
			var f := -nn * 0.45
			ag.quad(a, b, b + u, a + u, nn)
			ag.quad(a + u, b + u, b + u + f, a + u + f, Vector3.UP)
			ag.quad(a, a + f, a + f + u, a + u, -t)
			ag.quad(b, b + f, b + f + u, b + u, t)


## Kırma çatı: teras çokgeninin içinde direkler üstünde; saçak dışa taşar, mahya ortada (kare: dört yüz; çokgen: n yüz)
static func _cati(ag: Ag, poly: PackedVector2Array, HT: float, tur: int, orta := false) -> void:
	var c := _merkez(poly)
	var sac := _otele(poly, 0.35)
	var y0 := HT + PARAPET_H + 1.3
	var tepe := 2.6 if tur != 0 else 2.2
	var n := sac.size()
	for i in n:
		var j := (i + 1) % n
		var a := _v3(sac[i], y0)
		var b := _v3(sac[j], y0)
		var t := _v3(c, y0 + tepe)
		var nrm := (b - a).cross(t - a)
		var dis2 := _dis_normal(sac[i], sac[j], c)
		if nrm.dot(Vector3(dis2.x, 0, dis2.y)) < 0.0:
			nrm = -nrm
		ag.tri(a, b, t, nrm)
		# saçak altı (aşağı bakan)
		ag.tri(a, b, _v3(c, y0 - 0.15), Vector3.DOWN)
		if not orta:
			# saçak kalınlığı (kiremit kenarı)
			ag.quad(a, b, b - Vector3.UP * 0.14, a - Vector3.UP * 0.14, Vector3(dis2.x, 0, dis2.y))


## Moloz taşı: düzensiz, eğik, köşeleri kırık blok (kesme taş parçası; çıplak kutu değil)
## TUR-10: döküntü taşı. Eskiden 8 köşeli altı yüzlü (köşesi oynatılmış KUTU): Bölüm 20 an_03'te (240,430) gediğin yanında
## peribolosta düz kenarlı koyu dikdörtgen okunuyordu (üçgen düzeyinde ışın teşhisi: dilim-yerel −66,2; 0,22; 10,5).
## Şimdi oynatılmış yirmiyüzlü (12 köşe, 20 üçgen): yıpranmış, köşesi yuvarlanmış taş; boyutlar aynı aralıkta, yere gömük.
const _IKO_K := [Vector3(-1, 1.618, 0), Vector3(1, 1.618, 0), Vector3(-1, -1.618, 0), Vector3(1, -1.618, 0),
	Vector3(0, -1, 1.618), Vector3(0, 1, 1.618), Vector3(0, -1, -1.618), Vector3(0, 1, -1.618),
	Vector3(1.618, 0, -1), Vector3(1.618, 0, 1), Vector3(-1.618, 0, -1), Vector3(-1.618, 0, 1)]
const _IKO_Y := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6],
	[7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]

## Köşe alfası 0,5 = döküntü işareti (sur_doku: duvar deseni, dip kararması, gece payı uygulanmaz; zemindeki taş tonu)
const MOLOZ_RENK := Color(1, 1, 1, 0.5)

static func _moloz_tas(ag: Ag, o: Vector3, rng: RandomNumberGenerator) -> void:
	var s := Vector3(rng.randf_range(0.35, 0.8), rng.randf_range(0.22, 0.45), rng.randf_range(0.3, 0.6))
	var b := Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(0, TAU), rng.randf_range(-0.35, 0.35)))
	var pts: Array = []
	for k: Vector3 in _IKO_K:
		var v := k.normalized() * 0.5 * rng.randf_range(0.8, 1.06)
		# alt yarı yassı (yere oturan yüz), üst hafif kubbe
		if v.y < 0.0:
			v.y *= 0.6
		pts.append(o + b * Vector3(v.x * s.x, v.y * s.y, v.z * s.z) + Vector3.UP * s.y * 0.2)
	var cen := Vector3.ZERO
	for q: Vector3 in pts:
		cen += q
	cen /= float(pts.size())
	for f: Array in _IKO_Y:
		var a: Vector3 = pts[f[0]]
		var bb: Vector3 = pts[f[1]]
		var c: Vector3 = pts[f[2]]
		ag.tri(a, bb, c, (a + bb + c) / 3.0 - cen, MOLOZ_RENK)


# ------------------------------------------------------------------ DIŞ SUR KULESİ

## g: {cx, w, z0 (dış surun şehir yüzü), zf, y0 (dip), OH (beden), OTH (teras), tur (0 kare, 1 U), tohum, hasar, tas,
##     gap_z (korkuluk geçidi merkezi), gap_w}
static func dis_kule(p: Node3D, g: Dictionary, lod: int) -> void:
	var cx: float = g["cx"]
	var w: float = g["w"]
	var z0: float = g["z0"]
	var zf: float = g["zf"]
	var y0: float = g["y0"]
	var OH: float = g["OH"]
	var OTH: float = g["OTH"]
	var tur: int = g["tur"]
	var seed: int = g["tohum"]
	var hasar: float = g.get("hasar", 1.0)
	var stone: Color = g.get("tas", C_STONE)
	var poly := plan_dis(cx, w, z0, zf, tur, 7 if lod == 0 else (5 if lod == 1 else 3))
	var c2 := _merkez(poly)
	var tas := Ag.new()
	var koyu := Ag.new()
	var yar := Ag.new()      # çatlak ve oyuklar (renk köşede)
	var bat := 0.22
	var ys := OH * 0.5
	# korkuluk geçidi (merdivenin indiği yer): yan kenarlar (1 ve son)
	var gz: float = g.get("gap_z", (z0 + z0 + 2.6) * 0.5)
	var gw: float = g.get("gap_w", 1.8)
	var gaps := {}
	for ei in [1, poly.size() - 1]:
		var a := poly[ei]
		var b := poly[(ei + 1) % poly.size()]
		if absf(b.y - a.y) < 0.1:
			continue
		var ta := (gz - gw * 0.5 - a.y) / (b.y - a.y)
		var tb := (gz + gw * 0.5 - a.y) / (b.y - a.y)
		gaps[ei] = [[minf(ta, tb), maxf(ta, tb), OTH + PARAPET_H + 1.0, OTH]]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	if lod == 0:
		var prof: Array = [[y0, bat + 0.3], [0.6, bat + 0.3], [0.85, bat], [ys, _sev2(bat, OTH, ys)], [ys, _sev2(bat, OTH, ys) + 0.14],
			[ys + 0.28, _sev2(bat, OTH, ys) + 0.14], [ys + 0.28, _sev2(bat, OTH, ys + 0.28)], [OTH - 0.55, 0.0], [OTH - 0.55, 0.16],
			[OTH - 0.3, 0.16], [OTH - 0.3, 0.3], [OTH, 0.3]]
		var tint := func(e: int, y: float, t: float) -> Color:
			var h := fposmod(sin(float(e) * 7.1 + floor(y / 2.0) * 3.3 + floor(t * 3.0) * 1.9 + seed) * 4371.3, 1.0)
			return Color(0.78, 0.76, 0.72) if h < 0.1 else Color.WHITE
		_or(tas, poly, prof, {}, tint, 0.05, seed, 2, false)
		# korkuluk (geçitli): dış yüz, tepe, iç yüz, geçit uçları
		var pd := _otele(poly, 0.3)
		var pi := _otele(poly, -0.15)
		_or(tas, pd, [[OTH, 0.0], [OTH + PARAPET_H, 0.0]], gaps, Callable(), 0.0, seed, 1, true)
		var n := pd.size()
		for i in n:
			if i == 0:
				continue
			var j := (i + 1) % n
			var parcalar: Array = [[0.0, 1.0]]
			if gaps.has(i):
				var gg: Array = gaps[i][0]
				parcalar = IstSurlar._segs(0.0, 1.0, [[float(gg[0]), float(gg[1])]])
			var nrm2 := _dis_normal(poly[i], poly[j], c2)
			for pc: Array in parcalar:
				var a := pd[i].lerp(pd[j], float(pc[0]))
				var b := pd[i].lerp(pd[j], float(pc[1]))
				var ai := pi[i].lerp(pi[j], float(pc[0]))
				var bi := pi[i].lerp(pi[j], float(pc[1]))
				tas.quad(_v3(a, OTH + PARAPET_H), _v3(b, OTH + PARAPET_H), _v3(bi, OTH + PARAPET_H), _v3(ai, OTH + PARAPET_H), Vector3.UP)
				tas.quad(_v3(ai, OTH), _v3(bi, OTH), _v3(bi, OTH + PARAPET_H), _v3(ai, OTH + PARAPET_H), -Vector3(nrm2.x, 0, nrm2.y))
				if gaps.has(i):
					for q: Array in [[a, ai, pc[0]], [b, bi, pc[1]]]:
						if float(q[2]) > 0.001 and float(q[2]) < 0.999:
							var e := (pd[j] - pd[i]).normalized()
							tas.quad_auto(_v3(q[0], OTH), _v3(q[1], OTH), _v3(q[1], OTH + PARAPET_H), _v3(q[0], OTH + PARAPET_H), Vector3(e.x, 0, e.y) * (1.0 if float(q[2]) == float(pc[0]) else -1.0))
		_kapak(tas, pi, OTH, true)
		# şehir yüzünde (kenar 0) korkuluk yok: diş de yok (iki diş terasın 1,2 m üstünde havada duruyordu)
		var dis_bos := gaps.duplicate()
		dis_bos[0] = [[-9.0, 9.0]]
		_disler(tas, pd, pi, OTH + PARAPET_H, seed, dis_bos, hasar, false)
		# ok yarıkları ve silme altı pencere
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			var nn := _dis_normal(a, b, c2)
			var L := a.distance_to(b)
			if nn.y < 0.4 or L < 0.9:
				continue
			var te := (b - a) / L
			var mid := (a + b) * 0.5
			_yarik(tas, koyu, _v3(mid + nn * _sev2(bat, OTH, 2.6), 2.2), Vector3(te.x, 0, te.y), Vector3(nn.x, 0, nn.y), 1.1, lod)
			if L > 1.6:
				_yarik(tas, koyu, _v3(mid + nn * _sev2(bat, OTH, ys + 1.4), ys + 1.0), Vector3(te.x, 0, te.y), Vector3(nn.x, 0, nn.y), 1.0, lod)
		# düşmüş taşlar
		for i in 2 + int(hasar):
			var ei := rng.randi_range(2, poly.size() - 2)
			var a := poly[ei]
			var b := poly[(ei + 1) % poly.size()]
			var nn := _dis_normal(a, b, c2)
			_moloz_tas(tas, _v3(a.lerp(b, rng.randf_range(0.1, 0.9)) + nn * rng.randf_range(0.7, 1.8), y0 + 2.0), rng)      # kulenin önündeki yer dis_dy'de (y0 = dis_dy − 2)
		if seed % 4 == 2:
			# ön yüz: kare planda 3–4 (2–3 yarım metrelik köşe pahı), yuvarlakta yayın ortası
			var ci := 3 if tur == 0 else poly.size() / 2
			var a := poly[ci]
			var b := poly[ci + 1]
			var nn := _dis_normal(a, b, c2)
			var te := (b - a).normalized()
			var kl := a.distance_to(b)
			var pay := minf(0.2, kl * 0.2)
			_catlak(yar, _v3(a.lerp(b, 0.5), 1.0), Vector3(te.x, 0, te.y), Vector3(nn.x, 0, nn.y), OTH - 3.2, seed,
				func(yy: float) -> float: return _sev2(bat, OTH, yy), -kl * 0.5 + pay, kl * 0.5 - pay)
	elif lod == 1:
		var prof1: Array = [[y0, bat + 0.2], [0.85, bat], [OTH - 0.4, 0.0], [OTH - 0.4, 0.3], [OTH + PARAPET_H, 0.3]]
		_or(tas, poly, prof1, {}, Callable(), 0.0, seed, 1, false)
		var pd1 := _otele(poly, 0.3)
		var pi1 := _otele(poly, -0.15)
		_halka(tas, pd1, pi1, OTH + PARAPET_H, {0: true})
		_kapak(tas, pi1, OTH + 0.2, true)
		_disler_orta(tas, pd1, pi1, OTH + PARAPET_H, seed, hasar)
	else:
		_or(tas, poly, [[y0, bat], [OTH - 0.4, 0.0], [OTH - 0.4, 0.28], [OTH + PARAPET_H, 0.28]], {}, Callable(), 0.0, seed, 1, false)
		_kapak(tas, _otele(poly, 0.28), OTH + PARAPET_H, true)
		_disler_orta(tas, _otele(poly, 0.28), _otele(poly, -0.2), OTH + PARAPET_H, seed, hasar)
	tas.mesh_ekle(p, _tas_mat(stone, lod), "DisKule")
	koyu.mesh_ekle(p, Props.mat(C_DARK), "DisKuleKoyu", false)
	yar.mesh_ekle(p, _yarik_mat(), "DisKuleCatlak", false)
	if lod <= 1:
		_carp_prizma(p, _otele(poly, 0.05), y0, OTH, true)
		if lod == 0:
			# korkuluk: kenar kenar (geçit boşluklu)
			var pd2 := _otele(poly, 0.3)
			var pi2 := _otele(poly, -0.15)
			for i in pd2.size():
				if i == 0:
					continue
				var j := (i + 1) % pd2.size()
				var parcalar: Array = [[0.0, 1.0]]
				if gaps.has(i):
					var gg: Array = gaps[i][0]
					parcalar = IstSurlar._segs(0.0, 1.0, [[float(gg[0]), float(gg[1])]])
				for pc: Array in parcalar:
					_carp_duvar(p, pd2[i].lerp(pd2[j], float(pc[0])), pd2[i].lerp(pd2[j], float(pc[1])), pi2[i].lerp(pi2[j], float(pc[0])), OTH, OTH + PARAPET_H)


# ------------------------------------------------------------------ çarpışma

static func _carp_prizma(p: Node3D, poly: PackedVector2Array, y0: float, y1: float, no_climb: bool) -> void:
	var pts := PackedVector3Array()
	for q in poly:
		pts.append(_v3(q, y0))
		pts.append(_v3(q, y1))
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = sh
	body.add_child(cs)
	if no_climb:
		body.set_meta("no_climb", true)
	p.add_child(body)


## Kenar boyunca duvar kutusu: a→b dış çizgi, ai (a'nın iç karşılığı) kalınlığı verir
static func _carp_duvar(p: Node3D, a: Vector2, b: Vector2, ai: Vector2, y0: float, y1: float) -> void:
	var L := a.distance_to(b)
	if L < 0.05:
		return
	var t := (b - a) / L
	var nrm := Vector2(t.y, -t.x)
	var th := absf((a - ai).dot(nrm))
	if (ai - a).dot(nrm) > 0.0:
		nrm = -nrm
	var cen := (a + b) * 0.5 - nrm * th * 0.5
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(L, y1 - y0, maxf(th, 0.2))
	cs.shape = bs
	body.add_child(cs)
	body.transform = Transform3D(Basis(Vector3.UP, atan2(-t.y, t.x)), Vector3(cen.x, (y0 + y1) * 0.5, cen.y))
	p.add_child(body)


## Üst oda: duvarlar (yan kenarlarda kapı boşluğu), tavan/teras döşemesi, teras korkuluğu
static func _carp_oda(p: Node3D, poly: PackedVector2Array, yf: float, yc: float, HT: float, kapi: Dictionary, kh: float) -> void:
	var ici := _otele(poly, -0.7)
	var n := poly.size()
	for i in n:
		var j := (i + 1) % n
		var parcalar: Array = [[0.0, 1.0]]
		if kapi.has(i):
			var g: Array = kapi[i][0]
			parcalar = IstSurlar._segs(0.0, 1.0, [[float(g[0]), float(g[1])]])
			_carp_duvar(p, poly[i].lerp(poly[j], float(g[0])), poly[i].lerp(poly[j], float(g[1])), ici[i].lerp(ici[j], float(g[0])), yf + kh, yc)
		for pc: Array in parcalar:
			_carp_duvar(p, poly[i].lerp(poly[j], float(pc[0])), poly[i].lerp(poly[j], float(pc[1])), ici[i].lerp(ici[j], float(pc[0])), yf, yc)
	_carp_prizma(p, poly, yc, HT, false)
	var pd := _otele(poly, 0.46)
	for i in n:
		var j := (i + 1) % n
		_carp_duvar(p, pd[i], pd[j], poly[i], HT, HT + PARAPET_H)


# ------------------------------------------------------------------ yuvarlak/düzensiz nesneler (kutu yasağı)

static var _kaya: ArrayMesh

## Düzensiz kaya ağı (birim boy; MultiMesh için): köşeleri oynatılmış alçak küre
static func kaya_mesh() -> ArrayMesh:
	if _kaya != null:
		return _kaya
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 7
	sm.rings = 4
	var arr := sm.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in vs.size():
		var v := vs[i]
		var h := fposmod(sin(snappedf(v.x, 0.01) * 12.9 + snappedf(v.y, 0.01) * 78.2 + snappedf(v.z, 0.01) * 37.7) * 43758.5, 1.0)
		vs[i] = v * (0.78 + 0.34 * h)
	arr[Mesh.ARRAY_VERTEX] = vs
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.generate_normals()
	_kaya = st.commit()
	return _kaya


## Beden mazgal dişleri (eski MultiMesh dönüşümleri): her biri gerçek ağ; boy ±%12, %9'u kırık (alçak, eğik üst)
## TUR-10 ("oyuncak gibi surlar", Bölüm 25 an_01: oyuncu mazgalda 0,6 m'de): diş keskin kenarlı KUTU, tepesi düz levha,
## hepsi birbirinin kopyasıydı. Şimdi her diş ayrı yontulmuş taş: dikey kenarları pahlı (4–9 cm), tepesi yuvarlatılmış
## omuz + dışa hafif eğimli tepe, en/boy/yatıklık oynak, %30'unda bir tepe köşesi kırık, %9'u yıkık (alçak, pürüzlü tepe),
## diş diş ton farkı (köşe rengi). Kaplama (ölçü) aynı: en w, derinlik dp, boy ±%12; çarpışma yok (görünen ağ; korkuluk
## kutusu aynı). Üçgen: diş başına ≈ 36 (eskisi 10); tek ağ, çizim çağrısı aynı.
static func disler_ag(p: Node3D, mer: Array, col: Color, seed: int) -> void:
	var ag := Ag.new()
	var i := 0
	for t: Transform3D in mer:
		i += 1
		var sz := t.basis.get_scale()
		var h := fposmod(sin(t.origin.x * 3.71 + t.origin.z * 1.37 + float(seed) * 0.11) * 4375.85, 1.0)
		var h2 := fposmod(sin(t.origin.x * 1.93 + t.origin.z * 5.11 + float(seed) * 0.37) * 9137.31, 1.0)
		var h3 := fposmod(sin(t.origin.x * 7.17 + t.origin.z * 2.29 + float(seed) * 0.53) * 2741.93, 1.0)
		var yuk := sz.y * (0.9 + 0.25 * h)
		var yikik := h < 0.09
		if yikik:
			yuk = sz.y * 0.45
		var along_x := sz.x >= sz.z
		var tt := Vector3.RIGHT if along_x else Vector3.BACK
		var nn := Vector3.BACK if along_x else Vector3.RIGHT
		var w := sz.x if along_x else sz.z
		var dp := sz.z if along_x else sz.x
		var o := t.origin - Vector3.UP * sz.y * 0.5 - nn * dp * 0.5
		# diş diş ton (sur_doku: kat = parlaklık(köşe^2,2 × taban)/0,42; taban ≈ 0,48 → köşe 0,88–1,0 ≈ taş tonu ×0,86–1,0)
		var ton := Color(0.88 + 0.12 * h2, 0.88 + 0.115 * h2, 0.87 + 0.11 * h2 - 0.02 * h3)
		_dis_tas(ag, o, tt, nn, w * (0.92 + 0.12 * h), yuk, dp, h2, h3, yikik, ton)
	ag.mesh_ekle(p, _tas_mat(col, 0), "MazgalDis")


## TUR-11 ("iki diş koyu, düz yüzlü KUTU/kama; tepe pürüzsüz eğik levha", Bölüm 25 an_01): diş = ÖRÜLMÜŞ gövde + ayrı
## HARPUŞTA. Gövde pahlı altıgen prizma; yüzleri sur_doku'nun ince örgüsünde (köşe alfası 0,9: 0,2 m sıra → dişte 3 sıra
## blok, derz, blok blok ton, kabartma). Tepe taşı ayrı taş (alfa 0,8): her yandan 2,5–4,5 cm taşkın, 12–16 cm kalın, üst
## kenarı pahlı (yuvarlanmış), sur yoluna eğimli, köşeleri tek tek oynak; %30'unda bir köşesi kırık. Yıkık diş (%9):
## harpuştasız, kırık pürüzlü tepe. Kaplama aynı (en w, derinlik dp, boy). Üçgen: 12 gövde + 22 taş = 34 (eski 28).
static func _dis_tas(ag: Ag, o: Vector3, tt: Vector3, nn: Vector3, w: float, yuk: float, dp: float, h2: float, h3: float, yikik: bool, col: Color) -> void:
	var pah := 0.05 + 0.05 * h3
	var hw := w * 0.5
	var c := o + nn * dp * 0.5
	var hd := dp * 0.5
	var plan: Array[Vector2] = [Vector2(-hw + pah, -hd), Vector2(hw - pah, -hd), Vector2(hw, -hd + pah), Vector2(hw, hd),
		Vector2(-hw, hd), Vector2(-hw, -hd + pah)]
	var yat := (h3 - 0.5) * 0.04
	var govde := Color(col.r, col.g, col.b, 0.9)
	var kal := 0.12 + 0.04 * h2                     # harpuşta kalınlığı
	var yb := yuk - kal                             # gövde tepesi (taşın altı)
	var alt: Array[Vector3] = []
	var ust: Array[Vector3] = []
	for k in 6:
		var v := plan[k]
		var pos := c + tt * v.x + nn * v.y
		alt.append(pos)
		var yk := yb
		if yikik:
			var r := fposmod(sin(float(k) * 12.9 + h2 * 78.2) * 43758.5, 1.0)
			yk = yuk * (0.7 + 0.3 * r)
		ust.append(pos + tt * yat * (yk / maxf(yuk, 0.01)) + Vector3.UP * yk)
	for k in 6:
		var k2 := (k + 1) % 6
		var dis := (alt[k] + alt[k2]) * 0.5 - c
		dis.y = 0.0
		ag.quad_auto(alt[k], alt[k2], ust[k2], ust[k], dis, govde)
	if yikik:
		# kırık tepe (harpuştası düşmüş): köşe köşe farklı yükseklikte pürüzlü yüz
		for k in range(1, 5):
			ag.tri(ust[0], ust[k], ust[k + 1], Vector3.UP, govde)
		return
	# ---- harpuşta. TUR-12: geniş dişte (> 0,95 m) tek uzun levha değil, derzli 2–3 taş (her biri kendi oynaklığıyla;
	# derz 6–10 mm, iç uçlarda taşma yok); tepe eşek sırtı
	var nt := clampi(int(ceil(w / 0.95)), 1, 3)
	for ti in nt:
		var g2 := fposmod(h2 * 1.7 + float(ti) * 0.381, 1.0) if nt > 1 else h2
		var g3 := fposmod(h3 * 1.3 + float(ti) * 0.617, 1.0) if nt > 1 else h3
		var sw := w / nt
		var sx := (float(ti) + 0.5) * sw - hw
		var sol_uc := ti == 0
		var sag_uc := ti == nt - 1
		_harpusta(ag, c + tt * (yat + sx) + Vector3.UP * yb, tt, nn, sw * 0.5, hd, kal, g2, g3, col, sol_uc, sag_uc, ti == 0)


## TUR-12: tek harpuşta taşı (eski _dis_tas gövdesinden). orta: taşın alt yüzünün ortası; sw2/hd yarı en/derinlik;
## sol_uc/sag_uc: dişin ucundaki taş (o yanda taşar, değilse komşu taşla derz); kirik_izin: köşe kırığı yalnız bir taşta
static func _harpusta(ag: Ag, orta: Vector3, tt: Vector3, nn: Vector3, hw: float, hd: float, kal: float, h2: float, h3: float,
		col: Color, sol_uc: bool, sag_uc: bool, kirik_izin: bool) -> void:
	# TUR-13: saçak (taşma) 2–3 cm (tur 12'de 2,5–4,5 cm + 2 cm uç oynaklığı + 1,5 cm derinlik oynaklığı: yakından dişin
	# 8–15 cm dışına taşan "şapka" okunuyordu). Sırt ve derz aynı.
	var ta := 0.016 + 0.008 * h3                    # taşma
	var ci := 0.045 + 0.03 * h2                     # üst kenar pahı (yuvarlanmış kenar)
	var yana := (h2 - 0.5) * 0.035                  # taş yana hafif yatık (cetvel gibi düz tepe çizgisi olmasın)
	var egim := 0.03 + 0.04 * h3                    # tepe sur yoluna (−nn) doğru alçalır
	var tcol := Color(col.r * (0.96 + 0.06 * h3), col.g * (0.96 + 0.05 * h3), col.b * (0.95 + 0.04 * h3), 0.8)
	var kir_k := int(h3 * 4.0) % 4 if h2 > 0.7 and kirik_izin else -1
	var kir_d := 0.05 + 0.06 * h3
	var r0: Array[Vector3] = []     # alt halka
	var r1: Array[Vector3] = []     # yan yüzün üstü
	var r2: Array[Vector3] = []     # tepe (pah içeride)
	var kose: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for k in 4:
		var s := kose[k]
		var hk := fposmod(sin(float(k) * 7.31 + h2 * 41.7 + h3 * 13.1) * 9137.3, 1.0)
		var hk2 := fposmod(sin(float(k) * 3.17 + h3 * 57.3) * 4371.9, 1.0)
		var uc := sag_uc if s.x > 0.0 else sol_uc
		var ex := (hw + ta + (hk - 0.5) * 0.012) if uc else (hw - 0.004 - hk * 0.004)
		var ez := hd + ta + (0.5 - hk2) * 0.01
		var p0 := orta + tt * s.x * ex + nn * s.y * ez + Vector3.UP * (s.x * yana * 0.5 + (hk2 - 0.5) * 0.02)
		var yy := kal * (0.38 + 0.14 * hk)
		var yt := kal - egim * (0.5 - s.y * 0.5) + (hk - 0.5) * 0.03 + s.x * yana
		var p1 := p0 + Vector3.UP * yy
		var p2 := orta + tt * s.x * (ex - (ci if uc else ci * 0.45)) + nn * s.y * (ez - ci * 0.8) + Vector3.UP * maxf(yt, yy + 0.015)
		if k == kir_k:
			p1 += Vector3.UP * -minf(kir_d, yy * 0.8) + (orta - p0).normalized() * 0.01
			p2 += Vector3.UP * -kir_d * 0.8 + (orta - p0) * 0.25
		r0.append(p0)
		r1.append(p1)
		r2.append(p2)
	ag.quad(r0[0], r0[1], r0[2], r0[3], Vector3.DOWN, tcol)
	for k in 4:
		var k2 := (k + 1) % 4
		var dis2 := (r0[k] + r0[k2]) * 0.5 - orta
		dis2.y = 0.0
		ag.quad_auto(r0[k], r0[k2], r1[k2], r1[k], dis2, tcol)
		ag.quad_auto(r1[k], r1[k2], r2[k2], r2[k], dis2.normalized() + Vector3.UP * 1.1, tcol)
	# TUR-12: tepe "eşek sırtı" (harpuştanın asıl biçimi): taş boyunca (tt) uzanan, ortadan kaçık bir sırt; iki yana
	# 4,5–7 cm eğimle iner, uçları kırma. Eskiden 1,5–3,5 cm'lik basık kubbe: yakından düz levha okunuyordu (tur 11).
	# Sırt dışa (+nn) hafif kaçık; sırt çizgisi uçtan uca 1–2 cm oynak (cetvel değil).
	var hr := 0.045 + 0.025 * h2
	var kac := (0.1 + 0.15 * h3)
	var ra := r2[0].lerp(r2[3], 0.5 + kac * 0.5) + Vector3.UP * hr + tt * (ci * 0.6)
	var rb := r2[1].lerp(r2[2], 0.5 + kac * 0.5) + Vector3.UP * (hr + (h3 - 0.5) * 0.02) - tt * (ci * 0.6)
	var ns := (r2[1] - r2[0]).cross(ra - r2[0]).normalized()
	if ns.y < 0.0:
		ns = -ns
	ag.tri(r2[0], r2[1], rb, ns, tcol)
	ag.tri(r2[0], rb, ra, ns, tcol)
	var nd := (r2[2] - r2[3]).cross(ra - r2[3]).normalized()
	if nd.y < 0.0:
		nd = -nd
	ag.tri(r2[3], ra, rb, nd, tcol.darkened(0.03))
	ag.tri(r2[3], rb, r2[2], nd, tcol.darkened(0.03))
	ag.tri(r2[0], ra, r2[3], (-tt + Vector3.UP).normalized(), tcol.darkened(0.05))
	ag.tri(r2[1], r2[2], rb, (tt + Vector3.UP).normalized(), tcol.darkened(0.05))


# ------------------------------------------------------------------ KÖŞE KULESİ (hat kırıklarında)

## Sekizgen köşe kulesi: tepe yürüme yolu hizasında (walk), temel zemine iner (dip). yonler: yürüme yolunun köşeye
## girdiği/çıktığı yönler (dünya xz, birim): o yöne bakan kenarlarda korkuluk açık. Yerel çerçeve dünya eksenleri.
static func kose(p: Node3D, sz: float, walk: float, dip: float, lod: int, yonler: Array, seed: int) -> void:
	var h := sz * 0.5
	var c := sz * 0.29
	var poly := PackedVector2Array([Vector2(-h + c, -h), Vector2(h - c, -h), Vector2(h, -h + c), Vector2(h, h - c),
		Vector2(h - c, h), Vector2(-h + c, h), Vector2(-h, h - c), Vector2(-h, -h + c)])
	var tas := Ag.new()
	var y0 := -dip - 0.3
	var acik := {}
	for i in poly.size():
		var nn := _dis_normal(poly[i], poly[(i + 1) % poly.size()], Vector2.ZERO)
		for yv in yonler:
			if nn.dot(yv as Vector2) > 0.45:
				acik[i] = true
	if lod == 0:
		var ys := walk * 0.5
		var prof: Array = [[y0, 0.5], [0.6, 0.5], [0.9, 0.24], [ys, 0.1], [ys, 0.24], [ys + 0.3, 0.24], [ys + 0.3, 0.08],
			[walk - 0.6, 0.0], [walk - 0.6, 0.15], [walk - 0.3, 0.15], [walk - 0.3, 0.3], [walk, 0.3]]
		var tint := func(e: int, y: float, t: float) -> Color:
			var hh := fposmod(sin(float(e) * 5.3 + floor(y / 2.5) * 2.1 + floor(t * 2.0) * 1.3 + seed) * 3711.7, 1.0)
			return Color(0.76, 0.74, 0.7) if hh < 0.12 else Color.WHITE
		_or(tas, poly, prof, {}, tint, 0.06, seed, 2)
	else:
		_or(tas, poly, [[y0, 0.4], [walk - 0.4, 0.0], [walk - 0.4, 0.3], [walk, 0.3]], {}, Callable(), 0.0, seed)
	var top := _otele(poly, 0.3)
	_kapak(tas, top, walk, true)
	# korkuluk ve dişler (yürüme yönlerinde açık)
	var ic := _otele(poly, -0.15)
	for i in top.size():
		if acik.has(i):
			continue
		var j := (i + 1) % top.size()
		var a := top[i]
		var b := top[j]
		var L := a.distance_to(b)
		var t2 := (b - a) / L
		var nn := _dis_normal(a, b, Vector2.ZERO)
		var o := (a + b) * 0.5 - nn * 0.45
		tas.kutu(_v3(o, walk), Vector3(t2.x, 0, t2.y), Vector3(nn.x, 0, nn.y), L, PARAPET_H, 0.45)
		if lod <= 1:
			var m := maxi(1, floori((L - 0.3) / 1.8))
			for k in m:
				var hh := fposmod(sin(float(i * 7 + k) * 3.1 + seed) * 917.3, 1.0)
				if hh < 0.1:
					continue
				var s := (float(k) - (m - 1) * 0.5) * 1.8
				tas.kutu(_v3(o + t2 * s, walk + PARAPET_H), Vector3(t2.x, 0, t2.y), Vector3(nn.x, 0, nn.y), 0.95, 0.7 if hh > 0.22 else 0.35, 0.45)
		if lod == 0:
			_carp_duvar(p, a, b, ic[i], walk, walk + PARAPET_H)
	tas.mesh_ekle(p, _tas_mat(C_STONE.darkened(0.03), lod), "KoseKule")
	if lod <= 1:
		_carp_prizma(p, top, y0, walk, lod == 0)
