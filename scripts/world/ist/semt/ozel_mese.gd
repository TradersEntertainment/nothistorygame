extends RefCounted
## SEMT özel kurucu (yazan S1, yardımcı D): Mese çarşısı ve Mese orta kesimi. Aynı dosyada D öbeğinin ortak USTASI durur:
##   const Usta := preload("res://scripts/world/ist/semt/ozel_mese.gd")
##   var o := Usta.Orgu.new(tohum) … o.blok(…) … Usta.tek(kok, [ince, kaba], yer)
## Usta örgüyü taş taş kurar (taş, tuğla, harç kitin kendi dokusu; derz geometri), köşe biçimi ist_yaz.py ile aynıdır:
## UV metre/2 · renk (gök payı, yer payı, kir, ton) · CUSTOM0.x katman + 32·palet + 4096·nem + 262144·gevşeklik · saat yönü.
## Çarpışmaya, yürünen yüzeye, ışığa dokunmaz; yeni katı yalnız `govde()` ile ve yalnız --semt-arsa arkasında.

const SEMT := "Mese çarşısı"
const PARCA := ["carsi_revak30_a", "carsi_revak30_kr", "carsi_revak_uc", "carsi_revak_sutun_a", "carsi_revak_sutun_b", "carsi_dukkan30_a", "carsi_dukkan30_b",
	"carsi_revak_dolgu30", "carsi_ic20_a", "carsi_ic20_b", "carsi_ic20_c", "carsi_kepenk20_a", "carsi_kepenk20_b", "carsi_tezgah20_a", "carsi_tezgah20_b",
	"carsi_tezgah20_c", "carsi_tezgah20_d", "carsi_tente24_a", "carsi_tente24_b", "carsi_tente24_c", "carsi_tente24_d", "yol_mese25_a", "yol_mese25_b",
	"yol_mese25_c", "yol_mese25_d", "yol_mese25_kr1", "yol_mese25_kr2", "bag_kuru60_a", "bag_kuru60_b", "bag_kuru60_yikik", "incir_a",
	"su_yalak_a", "su_yalak_b"]
const GIZLE := ["mese_0_0", "mese_3_0"]

const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Dizici := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Zemin := preload("res://scripts/level/zemin.gd")

# katman ve palet (katman_palet.json)
const KIREC := 0
const KIREC_GRI := 1
const KIREC_ACIK := 2
const MOLOZ := 3
const MERMER := 4
const TUGLA := 5
const TUGLA_B := 6
const HARC := 7
const DOSEME := 8
const SIVA := 11
const TAHTA := 14
const KIRIS := 15
const KIREMIT := 17
const TOPRAK := 18
const CAMUR := 19
const OT := 20
const DEMIR := 21
const KUMAS := 22
const HASIR := 23
const P_KIREMIT := 23
const P_KARANLIK := 34
const P_KIZIL := 44
const P_AHSAP := 19


# ================================================================ USTA: köşe yazıcı
class Orgu:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var k := PackedFloat32Array()
	var ix := PackedInt32Array()
	var r := RandomNumberGenerator.new()
	var xf := Transform3D.IDENTITY
	var kod := 0.0
	var ton := 0.5
	var ton_oyna := 0.22
	var kir := 0.10
	var ac := 1.0
	var ofs := Vector2.ZERO
	static var _kal := {}

	func _init(tohum := 1) -> void:
		r.seed = tohum

	func mal(kat: int, pal := 0, nem := 0.0) -> Orgu:
		kod = float(kat + 32 * pal + 4096 * roundi(nem * 63.0))
		return self

	func bos() -> bool:
		return ix.is_empty()

	func kose(p: Vector3, nr: Vector3, u: Vector2, t: float, a := -1.0) -> void:
		var w := xf.basis * nr
		var y := w.y / maxf(w.length(), 0.0001)
		var o := ac if a < 0.0 else a
		v.append(xf * p)
		n.append(w.normalized())
		uv.append(u)
		c.append(Color((0.5 + 0.5 * y) * o, (0.5 - 0.5 * y) * o, kir, t))
		k.append(kod)

	func _t() -> float:
		return clampf(ton + r.randf_range(-ton_oyna, ton_oyna), 0.02, 0.98)

	## dışarıdan bakınca saatin tersine dört köşe (ekranda doğru yüz); uv verilmezse düzlemsel
	func dort(a: Vector3, b: Vector3, d: Vector3, e: Vector3, nr := Vector3.ZERO, t := -1.0) -> void:
		var i := v.size()
		if nr == Vector3.ZERO:
			nr = (b - a).cross(e - a)
			if nr.length_squared() < 1e-9:
				nr = (d - b).cross(e - b)
			nr = nr.normalized()
		var tt := _t() if t < 0.0 else t
		var U := Vector3.UP.cross(nr)
		if U.length_squared() < 0.02:
			U = Vector3.RIGHT
		U = U.normalized()
		var V := U.cross(nr)
		for p: Vector3 in [a, b, d, e]:
			kose(p, nr, Vector2(p.dot(U), p.dot(V)) * 0.5 + ofs, tt)
		ix.append_array(PackedInt32Array([i, i + 2, i + 1, i, i + 3, i + 2]))

	func uc(a: Vector3, b: Vector3, d: Vector3) -> void:
		var i := v.size()
		var nr := (b - a).cross(d - a).normalized()
		var U := Vector3.UP.cross(nr)
		U = Vector3.RIGHT if U.length_squared() < 0.02 else U.normalized()
		var V := U.cross(nr)
		var tt := _t()
		for p: Vector3 in [a, b, d]:
			kose(p, nr, Vector2(p.dot(U), p.dot(V)) * 0.5 + ofs, tt)
		ix.append_array(PackedInt32Array([i, i + 2, i + 1]))

	## Pahlı blok: orta, boy, pah (0 = keskin), maske (−x 1 · +x 2 · −y 4 · +y 8 · −z 16 · +z 32), dönüş
	func blok(p: Vector3, b: Vector3, pah := 0.0, maske := 63, bas := Basis.IDENTITY, damar := false) -> void:
		var kk := maske * 2 + (1 if pah > 0.0 else 0)
		if not _kal.has(kk):
			_kal[kk] = _kalip(maske, pah > 0.0)
		var i0 := v.size()
		var h := b * 0.5
		pah = minf(pah, minf(h.x, minf(h.y, h.z)) * 0.8)
		var tt := _t()
		var o := Vector2(r.randf(), r.randf())
		var uzun := h.max_axis_index()
		for a in 3:
			var u := (a + 1) % 3
			var w := (a + 2) % 3
			for s: float in [-1.0, 1.0]:
				var nr := Vector3.ZERO
				nr[a] = s
				var nd := bas * nr
				for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var l := Vector3.ZERO
					l[a] = s * h[a]
					l[u] = q.x * (h[u] - pah)
					l[w] = q.y * (h[w] - pah)
					var ku := Vector2(l.z, -l.y) if a == 0 else (Vector2(l.x, l.z) if a == 1 else Vector2(l.x, -l.y))
					if damar and a != uzun:
						ku = Vector2(l[uzun], l[3 - a - uzun])
					kose(p + bas * l, nd, ku * 0.5 + o, tt)
		var yer := ix.size()
		ix.append_array(_kal[kk])
		for j in range(yer, ix.size()):
			ix[j] += i0

	static func _kalip(maske: int, pahli: bool) -> PackedInt32Array:
		var o := PackedInt32Array()
		var K := func(su: float, sw: float) -> int: return (0 if sw < 0.0 else 3) if su < 0.0 else (1 if sw < 0.0 else 2)
		var F := func(a: int, s: float) -> int: return (a * 2 + (1 if s > 0.0 else 0)) * 4
		for a in 3:
			for s: float in [-1.0, 1.0]:
				if maske & (1 << (a * 2 + (1 if s > 0.0 else 0))):
					var f: int = F.call(a, s)
					o.append_array(PackedInt32Array([f, f + 2, f + 1, f, f + 3, f + 2] if s > 0.0 else [f, f + 1, f + 2, f, f + 2, f + 3]))
		if not pahli:
			return o
		for a in 3:
			var u := (a + 1) % 3
			var w := (a + 2) % 3
			for s: float in [-1.0, 1.0]:
				for t: float in [-1.0, 1.0]:
					var var_: bool = (maske & (1 << (a * 2 + (1 if s > 0.0 else 0)))) != 0 or (maske & (1 << (u * 2 + (1 if t > 0.0 else 0)))) != 0
					if var_:
						var a0: int = F.call(a, s) + K.call(t, -1.0)
						var a1: int = F.call(a, s) + K.call(t, 1.0)
						var b0: int = F.call(u, t) + K.call(-1.0, s)
						var b1: int = F.call(u, t) + K.call(1.0, s)
						# (a0 → b0) × (w ekseni): yön s·t'ye göre
						if s * t > 0.0:
							o.append_array(PackedInt32Array([a0, a1, b1, a0, b1, b0]))
						else:
							o.append_array(PackedInt32Array([a0, b1, a1, a0, b0, b1]))
		for s: float in [-1.0, 1.0]:
			for t: float in [-1.0, 1.0]:
				for q: float in [-1.0, 1.0]:
					if maske & ((1 << (1 if s > 0.0 else 0)) | (1 << (3 if t > 0.0 else 2)) | (1 << (5 if q > 0.0 else 4))):
						var i0: int = F.call(0, s) + K.call(t, q)
						var i1: int = F.call(1, t) + K.call(q, s)
						var i2: int = F.call(2, q) + K.call(s, t)
						o.append_array(PackedInt32Array([i0, i2, i1] if s * t * q > 0.0 else [i0, i1, i2]))
		return o

	## Duvar yüzünde tek taş: o sol alt köşe (arka düzlemde), U ve V birim, N dışa; cik kadar çıkar, kenarı pahlı
	func tas(o: Vector3, U: Vector3, V: Vector3, N: Vector3, w: float, h: float, cik := 0.03, pah := 0.018, uc_kir := 0.0) -> void:
		var i := v.size()
		var tt := _t()
		var ko := Vector2(r.randf(), r.randf())
		var p2 := minf(pah, minf(w, h) * 0.3)
		var ks := kir
		for d: Array in [[N, p2, cik], [Vector3.ZERO, 0.0, 0.0]]:
			for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var e: float = d[1]
				var x := lerpf(e, w - e, q.x)
				var y := lerpf(e, h - e, q.y)
				var p := o + U * x + V * y + N * float(d[2])
				var nr: Vector3 = N
				if d[1] == 0.0:
					nr = (N * 0.7 + U * (q.x * 2.0 - 1.0) + V * (q.y * 2.0 - 1.0)).normalized()
				else:
					p += N * r.randf_range(-0.004, 0.004)
				kir = clampf(ks + uc_kir * (1.0 - q.y), 0.0, 1.0)
				kose(p, nr, Vector2(x, -y) * 0.5 + ko, tt, 0.55 * ac if d[1] == 0.0 else ac)
		kir = ks
		ix.append_array(PackedInt32Array([i, i + 2, i + 1, i, i + 3, i + 2]))
		for s in 4:
			var t := (s + 1) % 4
			ix.append_array(PackedInt32Array([i + 4 + s, i + t, i + 4 + t, i + 4 + s, i + s, i + t]))

	## Örgülü duvar. p0 sol alt orta çizgi, U uzunluk birimi, L × H × T; dolu(x, y) → bool (delik, yıkık tepe).
	## desen: "kesme" | "almasik" | "tugla" | "moloz" | "blok". yuz: 1 ön, 2 arka, 3 iki yüz. lod ≥ 1: taş yok, düz şeritler
	func duvar(p0: Vector3, U: Vector3, L: float, H: float, T: float, desen: String, dolu := Callable(), lod := 0, yuz := 3, ek := {}) -> void:
		var V := Vector3.UP
		var N := U.cross(V).normalized()
		var g := float(ek.get("birim", 0.3 if lod == 0 else 0.6))
		var nx := maxi(1, roundi(L / g))
		g = L / nx
		var sira: Array = []              # [y0, h, tür]
		var y := 0.0
		var j := 0
		while y < H - 0.02:
			var h := 0.2
			var tur := "tas"
			if lod > 0:
				h = 0.62 if desen == "almasik" and j % 2 == 0 else (0.36 if desen == "almasik" else 1.0)
				tur = "tugla" if desen == "tugla" or (desen == "almasik" and j % 2 == 1) else "tas"
			else:
				match desen:
					"kesme": h = r.randf_range(0.34, 0.48)
					"blok": h = r.randf_range(0.5, 0.68)
					"moloz": h = r.randf_range(0.2, 0.32)
					"tugla":
						h = 0.105
						tur = "tugla"
					"almasik":
						tur = "tas" if j % 7 < 3 else "tugla"
						h = 0.2 if tur == "tas" else 0.095
			if H - y - h < 0.07:
				h = H - y
			sira.append([y, h, tur])
			y += h
			j += 1
		var ny := sira.size()
		var var_ := PackedByteArray()
		var_.resize(nx * ny)
		for b in ny:
			var ym: float = sira[b][0] + sira[b][1] * 0.5
			for a in nx:
				var_[b * nx + a] = 1 if not dolu.is_valid() or dolu.call((a + 0.5) * g, ym) else 0
		var cik := 0.03 if lod == 0 else 0.0
		var tas_k: Array = ek.get("tas", [KIREC, KIREC_ACIK, KIREC, MOLOZ] if desen != "blok" else [MERMER, MERMER, KIREC_ACIK])
		var tug_k: Array = ek.get("tugla", [TUGLA, TUGLA_B])
		var kir0 := kir
		for b in ny:
			var y0: float = sira[b][0]
			var h: float = sira[b][1]
			var tugla: bool = sira[b][2] == "tugla"
			kir = clampf(kir0 + 0.30 * exp(-y0 * 1.6) + (0.10 if y0 > H - 0.8 else 0.0), 0.0, 1.0)
			var a := 0
			while a < nx:
				if var_[b * nx + a] == 0:
					a += 1
					continue
				var a1 := a
				while a1 < nx and var_[b * nx + a1] != 0:
					a1 += 1
				var x0 := a * g
				var x1 := a1 * g
				for s in 2:
					if (yuz & (1 << s)) == 0:
						continue
					var nd := N if s == 0 else -N
					var ud := U if s == 0 else -U
					var kk := p0 + nd * (T * 0.5 - cik)
					var bas := kk + (U * x0 if s == 0 else U * x1)
					var ln := x1 - x0
					if lod > 0:
						mal(tug_k[0] if tugla else tas_k[b % tas_k.size()])
						dort(bas + V * y0, bas + ud * ln + V * y0, bas + ud * ln + V * (y0 + h), bas + V * (y0 + h), nd)
						continue
					mal(HARC)
					ac = 0.62
					dort(bas + V * y0, bas + ud * ln + V * y0, bas + ud * ln + V * (y0 + h), bas + V * (y0 + h), nd, 0.5)
					ac = 1.0
					var x := 0.0
					while x < ln - 0.02:
						var w := 0.5
						match desen:
							"kesme": w = r.randf_range(0.55, 1.15)
							"blok": w = r.randf_range(0.9, 1.7)
							"moloz": w = r.randf_range(0.24, 0.62)
							_: w = r.randf_range(0.36, 0.7) if not tugla else r.randf_range(0.7, 1.5)
						if ln - x - w < 0.22:
							w = ln - x
						mal(tug_k[r.randi() % tug_k.size()] if tugla else tas_k[r.randi() % tas_k.size()])
						var dz := 0.012 if not tugla else 0.016
						var ck := cik + (r.randf_range(-0.012, 0.012) if desen == "moloz" else 0.0)
						tas(bas + ud * (x + dz * 0.5) + V * (y0 + dz * 0.5), ud, V, nd, w - dz, h - dz, ck, 0.02 if not tugla else 0.010)
						x += w
				# yıkık üst, söve, kemer altı
				mal(MOLOZ if not ek.has("dolgu") else int(ek["dolgu"]))
				var Tn := N * (T * 0.5 - cik * 0.7)
				var e := a
				while e < a1:
					var ust_bos := b == ny - 1 or var_[(b + 1) * nx + e] == 0
					var alt_bos := b > 0 and var_[(b - 1) * nx + e] == 0
					var e1 := e + 1
					while e1 < a1 and (b == ny - 1 or var_[(b + 1) * nx + e1] == 0) == ust_bos and (b > 0 and var_[(b - 1) * nx + e1] == 0) == alt_bos:
						e1 += 1
					if ust_bos and not (b == ny - 1 and ek.get("ust_kapali", false)):
						dort(p0 + U * (e * g) + V * (y0 + h) + Tn, p0 + U * (e1 * g) + V * (y0 + h) + Tn, p0 + U * (e1 * g) + V * (y0 + h) - Tn, p0 + U * (e * g) + V * (y0 + h) - Tn, V)
						if lod == 0 and b < ny - 1:
							var xx := e * g + 0.1
							while xx < e1 * g - 0.1:
								var bw := r.randf_range(0.16, 0.42)
								if r.randf() < 0.75:
									mal([MOLOZ, KIREC, TUGLA][r.randi() % 3])
									blok(p0 + U * xx + V * (y0 + h + bw * 0.16) + N * r.randf_range(-0.36, 0.36) * T, Vector3(bw, bw * 0.55, bw * r.randf_range(0.8, 1.4)), 0.03, 59,
										Basis.from_euler(Vector3(r.randf_range(-0.2, 0.2), r.randf() * TAU, r.randf_range(-0.2, 0.2))))
								xx += bw * r.randf_range(1.1, 2.0)
							mal(MOLOZ)
					if alt_bos:
						ac = 0.7
						dort(p0 + U * (e * g) + V * y0 - Tn, p0 + U * (e1 * g) + V * y0 - Tn, p0 + U * (e1 * g) + V * y0 + Tn, p0 + U * (e * g) + V * y0 + Tn, -V)
						ac = 1.0
					e = e1
				if a > 0 or not ek.get("uc_kapali", false):
					dort(p0 + U * x0 + V * y0 - Tn, p0 + U * x0 + V * y0 + Tn, p0 + U * x0 + V * (y0 + h) + Tn, p0 + U * x0 + V * (y0 + h) - Tn, -U)
				if a1 < nx or not ek.get("uc_kapali", false):
					dort(p0 + U * x1 + V * y0 + Tn, p0 + U * x1 + V * y0 - Tn, p0 + U * x1 + V * (y0 + h) - Tn, p0 + U * x1 + V * (y0 + h) + Tn, U)
				a = a1
		kir = kir0

	## Kemer halkası: o üzengi çizgisinin ortası, U yan, N dışa; iç yarıçap ri, kalınlık kal, derinlik T, adet taş
	func kemer(o: Vector3, U: Vector3, N: Vector3, ri: float, kal: float, T: float, adet: int, a0 := 0.0, a1 := PI, iki_yuz := false) -> void:
		var V := Vector3.UP
		var R := ri + kal
		var ka := 0.10 / adet
		for i in adet:
			var b0 := lerpf(a0, a1, (i + ka * 3.0) / adet)
			var b1 := lerpf(a0, a1, (i + 1 - ka * 3.0) / adet)
			var d0 := U * cos(b0) + V * sin(b0)
			var d1 := U * cos(b1) + V * sin(b1)
			var ck := r.randf_range(0.0, 0.02)
			var f := N * (T * 0.5 + ck)
			var t := _t()
			dort(o + d0 * ri + f, o + d0 * R + f, o + d1 * R + f, o + d1 * ri + f, N, t)
			if iki_yuz:
				dort(o + d1 * ri - f, o + d1 * R - f, o + d0 * R - f, o + d0 * ri - f, -N, t)
			var bk := -N * T * 0.5
			ac = 0.75
			dort(o + d1 * ri + f, o + d1 * ri + bk, o + d0 * ri + bk, o + d0 * ri + f, -(d0 + d1).normalized(), t)
			ac = 1.0
			dort(o + d0 * R + f, o + d0 * R + bk, o + d1 * R + bk, o + d1 * R + f, (d0 + d1).normalized(), t)

	## Dönel gövde: kesit [(yarıçap, y)] alttan üste; 40°'den keskin kenar kırık, ötekiler yumuşak. yiv: yivli gövde sayısı
	func donel(o: Vector3, kesit: PackedVector2Array, seg := 16, kapak := true, a0 := 0.0, a1 := TAU) -> void:
		var m := kesit.size() - 1
		var nr: Array = []
		for i in m:
			var d := kesit[i + 1] - kesit[i]
			nr.append(Vector2(d.y, -d.x).normalized())
		var tt := _t()
		var ko := Vector2(r.randf(), r.randf())
		var bu := 0.0
		for i in m:
			var na: Vector2 = nr[i]
			var nb: Vector2 = nr[i]
			if i > 0 and na.dot(nr[i - 1]) > 0.72:
				na = (na + nr[i - 1]).normalized()
			if i < m - 1 and nb.dot(nr[i + 1]) > 0.72:
				nb = (nb + nr[i + 1]).normalized()
			var s0 := v.size()
			var by := kesit[i].distance_to(kesit[i + 1])
			var rm := maxf(kesit[i].x, kesit[i + 1].x)
			for q in 2:
				var kp := kesit[i + q]
				var kn := na if q == 0 else nb
				for j in seg + 1:
					var a := lerpf(a0, a1, float(j) / seg)
					var e := Vector3(cos(a), 0, sin(a))
					kose(o + e * kp.x + Vector3(0, kp.y, 0), e * kn.x + Vector3(0, kn.y, 0), Vector2((a - a0) * rm, -(bu + by * q)) * 0.5 + ko, tt)
			bu += by
			for j in seg:
				var p := s0 + j
				var w := s0 + seg + 1 + j
				ix.append_array(PackedInt32Array([p, p + 1, w + 1, p, w + 1, w]))
		if kapak and kesit[m].x > 0.02:
			var t0 := v.size()
			kose(o + Vector3(0, kesit[m].y, 0), Vector3.UP, ko, tt)
			for j in seg + 1:
				var a := lerpf(a0, a1, float(j) / seg)
				var e := Vector3(cos(a), 0, sin(a)) * kesit[m].x
				kose(o + e + Vector3(0, kesit[m].y, 0), Vector3.UP, Vector2(e.x, e.z) * 0.5 + ko, tt)
			for j in seg:
				ix.append_array(PackedInt32Array([t0, t0 + 1 + j, t0 + 2 + j]))

	## Sütun: h başlık dahil, r alt yarıçap. tip: "tam" | "kirik" (başlıksız, üstü çapraz kırık) | "govde" (yalnız gövde)
	func sutun(o: Vector3, h: float, ra: float, tip := "tam", kat := MERMER, pal := 0, seg := 18, lod := 0) -> void:
		var kb := ra * 0.55 if tip != "govde" else 0.0
		if tip != "govde":
			mal(MERMER)
			blok(o + Vector3(0, ra * 0.17, 0), Vector3(ra * 2.7, ra * 0.34, ra * 2.7), 0.03 if lod == 0 else 0.0)
			if lod == 0:
				donel(o + Vector3(0, ra * 0.34, 0), PackedVector2Array([Vector2(ra * 1.28, 0.0), Vector2(ra * 1.34, ra * 0.09), Vector2(ra * 1.27, ra * 0.17), Vector2(ra * 1.12, ra * 0.20),
					Vector2(ra * 1.09, ra * 0.27), Vector2(ra * 1.18, ra * 0.30), Vector2(ra * 1.19, ra * 0.37), Vector2(ra * 1.06, ra * 0.42)]), seg, false)
			else:
				donel(o + Vector3(0, ra * 0.34, 0), PackedVector2Array([Vector2(ra * 1.3, 0.0), Vector2(ra * 1.1, ra * 0.42)]), seg, false)
			kb = ra * 0.74
		var hb := ra * 1.9 if tip == "tam" else 0.0
		var hg := h - kb - hb
		mal(kat, pal)
		var ks := PackedVector2Array()
		var adim := 4 if lod == 0 else 1
		for i in adim + 1:
			var t := float(i) / adim
			ks.append(Vector2(ra * (1.0 - 0.14 * t * t), kb + hg * t))
		if tip == "kirik":
			donel(o, ks, seg, false)
			# çapraz kırık yüz: halka eğik iner, ortası pürtüklü
			var yk := r.randf() * TAU
			var i0 := v.size()
			var tt := _t()
			var tepe := ks[adim]
			kose(o + Vector3(0, tepe.y + ra * 0.15, 0), Vector3.UP, Vector2.ZERO, tt)
			for j in seg + 1:
				var a := TAU * j / seg
				var e := Vector3(cos(a), 0, sin(a))
				kose(o + e * tepe.x + Vector3(0, tepe.y, 0), (Vector3.UP + e * 0.4).normalized(), Vector2(e.x, e.z) * ra * 0.5, tt)
			for j in seg:
				ix.append_array(PackedInt32Array([i0, i0 + 1 + j, i0 + 2 + j]))
			for j in 3:
				var a := yk + j * 0.8
				blok(o + Vector3(cos(a) * ra * 0.4, tepe.y + ra * 0.12, sin(a) * ra * 0.4), Vector3(ra * 0.8, ra * r.randf_range(0.3, 0.8), ra * 0.7), 0.04, 59, Basis.from_euler(Vector3(r.randf_range(-0.4, 0.4), a, r.randf_range(-0.4, 0.4))))
			return
		donel(o, ks, seg, tip == "govde")
		if tip != "tam":
			return
		baslik(o + Vector3(0, h - hb, 0), ra * 0.86, hb, seg, lod)

	## Akanthuslu sepet başlık: çan, iki sıra yaprak, dört köşe volüt, tabla
	func baslik(o: Vector3, ra: float, h: float, seg := 18, lod := 0) -> void:
		mal(MERMER)
		donel(o, PackedVector2Array([Vector2(ra * 1.12, 0.0), Vector2(ra * 1.12, h * 0.06), Vector2(ra * 0.98, h * 0.08), Vector2(ra * 1.05, h * 0.45), Vector2(ra * 1.32, h * 0.84)]), seg if lod == 0 else 10, false)
		blok(o + Vector3(0, h * 0.92, 0), Vector3(ra * 2.9, h * 0.16, ra * 2.9), 0.03 if lod == 0 else 0.0)
		if lod > 0:
			return
		for s in 2:
			var ad := 8
			for i in ad:
				var a := TAU * (i + 0.5 * s) / ad
				var e := Vector3(cos(a), 0, sin(a))
				var U := Vector3(-sin(a), 0, cos(a))
				var y0 := h * (0.08 if s == 0 else 0.10)
				var yh := h * (0.40 if s == 0 else 0.62)
				var w := ra * (0.40 if s == 0 else 0.34)
				var pr: Array = [Vector2(1.06, 0.0), Vector2(1.16, 0.45), Vector2(1.26, 0.82), Vector2(1.46, 1.0), Vector2(1.44, 0.90)]
				for q in 4:
					var p0: Vector2 = pr[q]
					var p1: Vector2 = pr[q + 1]
					var w0: float = w * [0.8, 1.0, 0.95, 0.62][q]
					var w1: float = w * [1.0, 0.95, 0.62, 0.3][q]
					var A := o + e * ra * p0.x + Vector3(0, y0 + (yh - y0) * p0.y, 0)
					var B := o + e * ra * p1.x + Vector3(0, y0 + (yh - y0) * p1.y, 0)
					var m := e * ra * 0.07
					dort(A + U * w0, A + m, B + m, B + U * w1)
					dort(A + m, A - U * w0, B - U * w1, B + m)
		for i in 4:
			var a := TAU * (i + 0.5) / 4.0
			var e := Vector3(cos(a), 0, sin(a))
			blok(o + e * ra * 1.62 + Vector3(0, h * 0.74, 0), Vector3(ra * 0.42, ra * 0.42, ra * 0.26), 0.05, 63, Basis(Vector3.UP, -a))

	## Kiremit örtü: p0 saçağın sol ucu, U saçak boyunca birim, S saçaktan mahyaya; L uzunluk
	func kiremit(p0: Vector3, U: Vector3, S: Vector3, L: float, lod := 0, pal := P_KIREMIT) -> void:
		var bo := S.length()
		var sb := S / bo
		var N := U.cross(sb).normalized()
		mal(KIREMIT, pal)
		var t0 := ton
		ton = 0.36
		ac = 0.7
		dort(p0, p0 + U * L, p0 + U * L + S, p0 + S, N)
		ac = 1.0
		ton = t0
		var ara := 0.24 if lod == 0 else 0.48
		var sy := maxi(1, roundi(L / ara))
		var boy := 0.42 if lod == 0 else bo
		var ns := maxi(1, roundi(bo / boy))
		for i in sy:
			var x := (i + 0.5) * L / sy
			for j in ns:
				var s0 := bo * j / ns - (0.04 if j > 0 else 0.03)
				var s1 := bo * (j + 1) / ns
				var y0 := 0.035 + r.randf_range(0.0, 0.010)
				var y1 := 0.018
				var hw := ara * 0.36
				var q := v.size()
				var tt := _t()
				var ku := r.randf()
				for e: Array in [[s0, y0], [s1, y1]]:
					for w: Vector2 in ([Vector2(-1.0, 0.0), Vector2(-0.55, 0.062), Vector2(0.55, 0.062), Vector2(1.0, 0.0)]):
						var p := p0 + U * (x + w.x * hw) + sb * float(e[0]) + N * (float(e[1]) + w.y * (1.0 if lod == 0 else 1.2) - 0.012)
						kose(p, (N + U * w.x * 0.9).normalized(), Vector2(float(e[0]), w.x * hw) * 0.5 + Vector2(ku, 0.0), tt)
				for w in 3:
					ix.append_array(PackedInt32Array([q + w, q + 5 + w, q + 1 + w, q + w, q + 4 + w, q + 5 + w]))
				if lod == 0 and j == 0:       # saçakta kiremidin ağzı
					ix.append_array(PackedInt32Array([q, q + 2, q + 1, q, q + 3, q + 2]))

	func ag(mat: Material) -> ArrayMesh:
		if ix.is_empty():
			return null
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_CUSTOM0] = k
		a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.surface_set_material(0, mat)
		return m


# ================================================================ USTA: düğüm, kademe, yer
static func mat() -> Material:
	return Kit.malzeme("ist3d", "kit")


static func _etiket(m: Node) -> void:
	for a: String in ["no_walk", "no_bake", "birlik_yok"]:
		m.set_meta(a, true)


## Çizim yükü: ince kademe payı ve son kademenin bitişi. Bitiş verilmemişse ağın boyuna göre: 1 m'lik taş 75 m'de, 10 m'lik yapı 750 m'de söner
const UZ_PAY := 0.72

static func _bitis(m: Mesh, uz: Array, i: int) -> float:
	if uz.size() > i and float(uz[i]) > 0.0:
		return float(uz[i])
	var b := m.get_aabb().size
	return clampf(maxf(b.y, maxf(b.x, b.z) * 0.6) * 75.0, 75.0, 1500.0)


## Tekil ağın kademeleri (inceden kabaya); uz: her kademenin bittiği uzaklık, sonuncusu 0 = hep. İnce kademe kabanın çocuğu gibi gizlenir
static func tek(kok: Node3D, aglar: Array, xf := Transform3D.IDENTITY, uz: Array = [70.0], golge := true, ad := "Usta") -> void:
	var ust: MeshInstance3D = null
	for i in range(aglar.size() - 1, -1, -1):
		var m: Mesh = aglar[i]
		if m == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "%s_%d_%d" % [ad, i, kok.get_child_count()]
		mi.mesh = m
		mi.transform = xf
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge and i == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ra := Vector2(m.get_aabb().size.x, m.get_aabb().size.z).length() * 0.5
		if i > 0:
			mi.visibility_range_begin = float(uz[i - 1]) * UZ_PAY + ra
			mi.visibility_range_begin_margin = 4.0
		if i == aglar.size() - 1:
			mi.visibility_range_end = _bitis(m, uz, i) + ra
			mi.visibility_range_end_margin = 8.0
		_etiket(mi)
		kok.add_child(mi)
		if ust != null:
			mi.visibility_parent = mi.get_path_to(ust)
		ust = mi


## Aynı ağın çok yeri: hücre hücre MultiMesh, kademe zinciri tek() ile aynı. yer: [[Transform3D, ton], …]
static func cogalt(kok: Node3D, aglar: Array, yer: Array, uz: Array = [45.0], hucre := 48.0, golge := true, ad := "Cok") -> void:
	var h := {}
	for y: Array in yer:
		var o: Vector3 = (y[0] as Transform3D).origin
		var a := Vector2i(floori(o.x / hucre), floori(o.z / hucre))
		if not h.has(a):
			h[a] = []
		h[a].append(y)
	for a: Vector2i in h:
		var l: Array = h[a]
		var c := Vector3.ZERO
		for y: Array in l:
			c += (y[0] as Transform3D).origin
		c /= l.size()
		var ra := 0.0
		for y: Array in l:
			ra = maxf(ra, c.distance_to((y[0] as Transform3D).origin))
		var ust: MultiMeshInstance3D = null
		for i in range(aglar.size() - 1, -1, -1):
			if aglar[i] == null:
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = aglar[i]
			mm.instance_count = l.size()
			for j in l.size():
				var x: Transform3D = l[j][0]
				mm.set_instance_transform(j, Transform3D(x.basis, x.origin - c))
				mm.set_instance_color(j, Color.WHITE)
				mm.set_instance_custom_data(j, Color(clampf(float(l[j][1]), 0.02, 1.0), 0.0, 0.0, 0.0))
			var mi := MultiMeshInstance3D.new()
			mi.name = "%s_%d_%d" % [ad, i, kok.get_child_count()]
			mi.multimesh = mm
			mi.position = c
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge and i == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if i > 0:
				mi.visibility_range_begin = float(uz[i - 1]) * UZ_PAY + ra
				mi.visibility_range_begin_margin = 4.0
			if i == aglar.size() - 1:
				mi.visibility_range_end = _bitis(aglar[i], uz, i) + ra
				mi.visibility_range_end_margin = 8.0
			_etiket(mi)
			kok.add_child(mi)
			if ust != null:
				mi.visibility_parent = mi.get_path_to(ust)
			ust = mi


## Kit parçaları: [[parça, Transform3D, en ince kademe, ton], …] → omurganın dizicisi (hücre, kademe, gölge orada)
static func koy(kok: Node3D, semt: String, l: Array) -> void:
	var d: Array = []
	for a: Array in l:
		if not Kit.var_mi(a[0]) or Dizici.bolumun_alaninda(kok.global_transform * (a[1] as Transform3D).origin if kok.is_inside_tree() else (a[1] as Transform3D).origin):
			continue
		d.append([{"parca": a[0], "semt": semt, "id": a[0], "k": a[2] if a.size() > 2 else 0, "ton": a[3] if a.size() > 3 else 0.5}, a[1]])
	var n0 := kok.get_child_count()
	Dizici.diz(kok, d, KOY_HUCRE)
	# küçük parça uzakta çizilmez: en dış kademesinin bitişi parça ailesine göre kısalır
	for i in range(n0, kok.get_child_count()):
		var mi := kok.get_child(i) as MultiMeshInstance3D
		if mi == null or not mi.visibility_parent.is_empty():
			continue
		var bit := 0.0
		for a: Array in KOY_BITIS:
			if String(mi.name).begins_with(a[0]):
				bit = a[1]
				break
		if bit > 0.0:
			var ra := mi.multimesh.get_aabb().size.length() * 0.5
			mi.visibility_range_end = minf(bit + ra, mi.visibility_range_end) if mi.visibility_range_end > 0.0 else bit + ra
			mi.visibility_range_end_margin = 8.0


const KOY_HUCRE := [24.0, 72.0, 216.0]
const KOY_BITIS := [["ot_", 48.0], ["papatya", 48.0], ["gelincik", 48.0], ["kapari", 80.0], ["sur_dibi", 80.0], ["cali_", 110.0], ["sarmasik", 130.0], ["esya_", 75.0], ["su_yalak", 90.0], ["yol_mese", 100.0], ["bag_", 130.0],
	["carsi_ic", 60.0], ["carsi_kepenk", 90.0], ["carsi_tezgah", 90.0], ["carsi_tente", 130.0], ["carsi_dukkan", 220.0], ["carsi_revak_sutun", 220.0], ["carsi_revak", 420.0], ["avlu_", 200.0], ["incir", 260.0], ["dut", 300.0]]


## Yeni katı (yalnız --semt-arsa): kutular [[orta, boy, dönüş°], …] yerel
static func govde(kok: Node3D, id: String, xf: Transform3D, kutular: Array) -> void:
	if not Bayrak.arsa_acik():
		return
	var g := StaticBody3D.new()
	g.name = ("Carp_" + id).validate_node_name()
	g.transform = xf
	g.set_meta("semt_carp", id)
	for b: Array in kutular:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = b[1]
		cs.shape = bs
		cs.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(b[2]) if b.size() > 2 else 0.0)), b[0])
		g.add_child(cs)
	kok.add_child(g)


## Görünen zemin (mahalle_doku.gd _zy ile aynı hesap; o katman bu kurulumdan sonra kurulur)
static var _ih := {}

static func _iz(i: int, j: int, b: float) -> float:
	var a := Vector3i(i, j, int(b))
	if not _ih.has(a):
		_ih[a] = IstGeo.h(i * b, j * b)
	return _ih[a]


static func zy(x: float, z: float) -> float:
	const G := 6.0                       # semt açıkken arazi 300 m'ye dek 6 m ızgarada (mahalle_doku.gd _zy)
	var y := IstGeo.h(x, z)
	var i := floori(x / G)
	var j := floori(z / G)
	var u := x / G - i
	var w := z / G - j
	var p := _iz(i, j, G)
	var q := _iz(i + 1, j, G)
	var r := _iz(i, j + 1, G)
	var s := _iz(i + 1, j + 1, G)
	y = maxf(y, p + (q - p) * u + (s - q) * w if u >= w else p + (r - p) * w + (s - r) * u)
	y = maxf(y, p + (q - p) * u + (r - p) * w if u + w <= 1.0 else s + (r - s) * (1.0 - u) + (q - s) * (1.0 - w))
	return y + 0.06


## Eser yerleri (v2, çalışırken okunan `items` ile aynı): id → [konum, dönüş°, k]
const ESER := {
	"konstantin": [Vector3(-264.6, 16.505, 3.85), 105.0, 0.6], "tauri": [Vector3(-543.9, 16.858, -73.85), 105.0, 0.6],
	"amastrianon": [Vector3(-829.5, 2.23, -35.0), 105.0, 0.5], "philadelphion": [Vector3(-608.65, 17.831, -190.75), 105.0, 0.5],
	"kapitolion": [Vector3(-630.0, 16.445, -164.5), 105.0, 0.5], "anemodoulion": [Vector3(-581.0, 16.667, -105.0), 0.0, 0.5],
	"hipodrom": [Vector3(-147.277, 9.987, 120.436), -35.0, 0.45], "buyuk_saray": [Vector3(6.486, 8.281, 94.894), -35.0, 0.34],
	"nea": [Vector3(48.446, 2.474, 104.369), -90.0, 0.75], "mese_0_0": [Vector3(-124.25, 12.877, 8.75), 87.709, 0.6],
	"mese_3_0": [Vector3(-424.725, 14.939, -42.088), 75.076, 0.6]}

static func eser_xf(id: String) -> Transform3D:
	var e: Array = ESER[id]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(e[1])), e[0])


# ================================================================ USTA: ortak parçalar (ağlar bir kez kurulur)
static var _ag := {}

## Adlı ağ: kur(Orgu, lod) bir kez çağrılır
static func ag(ad: String, lod: int, kurucu: Callable, tohum := 0) -> Mesh:
	var a := "%s|%d" % [ad, lod]
	if not _ag.has(a):
		var o := Orgu.new(ad.hash() + tohum)
		kurucu.call(o, lod)
		_ag[a] = o.ag(mat())
	return _ag[a]


static func aglar(ad: String, kurucu: Callable, kademe := 2) -> Array:
	var o: Array = []
	for i in kademe:
		o.append(ag(ad, i, kurucu))
	return o


## Dükkân gövdesi: en w, derinlik d, saçak y 5,2, beşik çatı; arka duvar almaşık, ön yüz yok (dükkân duvarı kitten). Kök: ön sol alt,
## x sıra boyunca, z öne; gövde −z'ye. dip: zeminin altına inen pay
static func _govde(o: Orgu, lod: int, w: float, d: float, dip: float) -> void:
	var H := 5.2
	var pen := func(x: float, y: float) -> bool: return not (absf(x - w * 0.5) < 0.42 and y > dip + 2.0 and y < dip + 3.2)
	o.xf = Transform3D(Basis.IDENTITY, Vector3(0, -dip, 0))
	o.duvar(Vector3(w, 0, -d + 0.25), Vector3.LEFT, w, H + dip, 0.5, "almasik", pen, lod, 1, {"uc_kapali": true, "ust_kapali": true})
	o.mal(KIREC_ACIK, P_KARANLIK)
	o.dort(Vector3(w * 0.5 + 1.1, dip + 1.5, -d + 0.3), Vector3(w * 0.5 - 1.1, dip + 1.5, -d + 0.3), Vector3(w * 0.5 - 1.1, dip + 3.7, -d + 0.3), Vector3(w * 0.5 + 1.1, dip + 3.7, -d + 0.3))
	if lod == 0:
		o.mal(MERMER)
		o.blok(Vector3(w * 0.5, dip + 1.93, -d - 0.02), Vector3(1.2, 0.14, 0.24), 0.02)
	o.mal(KIREC)
	o.blok(Vector3(0, (H + dip - 0.2) * 0.5, -d - 0.12), Vector3(0.52, H + dip - 0.2, 0.40), 0.03 if lod == 0 else 0.0, 59 - 32)
	o.xf = Transform3D.IDENTITY
	# saçak silmesi ve çatı
	o.mal(KIREC_ACIK)
	o.blok(Vector3(w * 0.5, H - 0.08, -d - 0.10), Vector3(w, 0.16, 0.30), 0.0, 63 - 3)
	var ym := H + 1.24
	# ön yüzün üstünde hatıl ve dolgu: duvar tepesiyle saçak arasında aralık kalmaz
	o.mal(KIRIS, P_AHSAP)
	o.blok(Vector3(w * 0.5, H - 0.10, -0.12), Vector3(w, 0.22, 0.26), 0.0, 63 - 3, Basis.IDENTITY, true)
	o.mal(TUGLA)
	o.blok(Vector3(w * 0.5, H - 0.42, -0.14), Vector3(w, 0.44, 0.20), 0.0, 63 - 3)
	# saçak altı: iki yanda ahşap döşek
	o.mal(TAHTA, P_AHSAP)
	o.ac = 0.55
	for e: Array in [[0.45, -0.12], [-d + 0.12, -d - 0.45]]:
		o.dort(Vector3(0, H - 0.01, e[1]), Vector3(w, H - 0.01, e[1]), Vector3(w, H - 0.01, e[0]), Vector3(0, H - 0.01, e[0]), Vector3.DOWN)
	o.dort(Vector3(0, H - 0.05, 0.44), Vector3(w, H - 0.05, 0.44), Vector3(w, H + 0.05, 0.44), Vector3(0, H + 0.05, 0.44), Vector3.BACK)
	o.ac = 1.0
	o.kiremit(Vector3(0, H + 0.02, 0.45), Vector3.RIGHT, Vector3(0, ym - H - 0.02, -0.45 - d * 0.5), w, lod)
	o.kiremit(Vector3(w, H + 0.02, -d - 0.45), Vector3.LEFT, Vector3(0, ym - H - 0.02, 0.45 + d * 0.5), w, lod)
	o.mal(KIREMIT, P_KIREMIT)
	if lod == 0:
		var x := 0.0
		while x < w - 0.05:
			o.blok(Vector3(x + 0.21, ym + 0.05, -d * 0.5), Vector3(0.42, 0.13, 0.26), 0.05, 59, Basis(Vector3.BACK, 0.03))
			x += 0.42
	else:
		o.blok(Vector3(w * 0.5, ym + 0.05, -d * 0.5), Vector3(w, 0.13, 0.26), 0.0, 63 - 7)


## Sıranın açık ucu: kalkan duvarı (yön +1: x artı yana bakar)
static func _kalkan(o: Orgu, lod: int, d: float, dip: float) -> void:
	var H := 5.2
	var on := 0.24                       # dükkân yüzünün kalınlığı kadar öne taşar; köşede aralık kalmaz
	var dolu := func(x: float, y: float) -> bool: return y - dip < H + 1.15 * (1.0 - minf(1.0, absf(x - on - d * 0.5) / (d * 0.5)))
	o.duvar(Vector3(0.0, -dip, on), Vector3.FORWARD, d + on, H + 1.2 + dip, 0.45, "almasik", dolu, lod, 1, {"uc_kapali": true})
	if lod == 0:
		o.mal(TUGLA)
		for s: float in [-1.0, 1.0]:
			for i in 5:
				var t := (i + 0.5) / 5.0
				o.blok(Vector3(0.0, H + 1.22 * t + 0.03, -d * 0.5 + s * (d * 0.5 + 0.1) * (1.0 - t)), Vector3(0.52, 0.10, 0.52), 0.02, 63, Basis(Vector3.RIGHT, s * 0.65))


static func _baca(o: Orgu, lod: int) -> void:
	o.mal(TUGLA)
	if lod > 0:
		o.blok(Vector3(0, 0.45, 0), Vector3(0.68, 1.5, 0.68), 0.0, 59)
		return
	for j in 9:
		for s in 4:
			var b := Basis(Vector3.UP, s * PI * 0.5)
			o.mal(TUGLA if (j + s) % 3 else TUGLA_B)
			o.blok(b * Vector3(0.06, 0, 0.24) + Vector3(0, -0.22 + j * 0.155, 0), Vector3(0.56, 0.135, 0.20), 0.015, 63, b)
	o.mal(KIREC)
	o.blok(Vector3(0, 1.2, 0), Vector3(0.82, 0.09, 0.82), 0.02)


## Revak döşemesi (üst y 0,285; x 0…w, z 0…3,2 öne): bordür taşı ve iri plak
static func _revak_zemin(o: Orgu, lod: int, w: float) -> void:
	o.kir = 0.22
	if lod > 0:
		o.mal(DOSEME)
		o.blok(Vector3(w * 0.5, 0.14, 1.6), Vector3(w, 0.29, 3.2), 0.0, 8 + 32)
		return
	o.mal(HARC)
	o.ac = 0.6
	o.dort(Vector3(0, 0.255, 3.1), Vector3(w, 0.255, 3.1), Vector3(w, 0.255, 0), Vector3(0, 0.255, 0))
	o.ac = 1.0
	var x := 0.0
	while x < w - 0.05:
		var b := minf(o.r.randf_range(0.9, 1.5), w - x)
		b = w - x if w - x - b < 0.5 else b
		o.mal([MERMER, KIREC_ACIK, MERMER][o.r.randi() % 3])
		o.blok(Vector3(x + b * 0.5, 0.145, 2.99), Vector3(b - 0.02, 0.29, 0.44), 0.035, 8 + 32 + 3)
		x += b
	var z := 0.0
	for e: float in [0.92, 0.95, 0.90]:
		x = 0.0
		while x < w - 0.05:
			var b := minf(o.r.randf_range(0.7, 1.35), w - x)
			b = w - x if w - x - b < 0.45 else b
			o.mal([MERMER, KIREC_ACIK, DOSEME, KIREC_GRI][o.r.randi() % 4])
			o.tas(Vector3(x + 0.008, 0.255, z + e - 0.008), Vector3.RIGHT, Vector3.FORWARD, Vector3.UP, b - 0.016, e - 0.016, 0.03, 0.02)
			x += b
		z += e


## Dilim yolunun alt döşeği (üst y 0,09): iri plaklar üstüne _plak ile serilir, derzinden bu toprak görünür. x −4,6…4,6, z 0…b
static func _yol(o: Orgu, _lod: int, b: float) -> void:
	o.mal(TOPRAK)
	o.kir = 0.24
	o.dort(Vector3(-4.6, 0.085, b), Vector3(4.6, 0.085, b), Vector3(4.6, 0.085, 0), Vector3(-4.6, 0.085, 0), Vector3.UP, 0.45)


## Dilimin açık ucu: zemin aşağıda kalınca görünen döşeme alnı (x −7,8…7,8, yüz +z, üst 0,08 / revakta 0,26)
static func _alin(o: Orgu, lod: int) -> void:
	o.duvar(Vector3(-4.6, -1.75, -0.2), Vector3.RIGHT, 9.2, 1.83, 0.4, "blok", Callable(), lod, 1, {"uc_kapali": true})
	for s: float in [-1.0, 1.0]:
		o.duvar(Vector3(s * 6.2 - 1.65, -1.75, -0.2), Vector3.RIGHT, 3.3, 2.01, 0.4, "blok", Callable(), lod, 1)


## Onarım ayağı: yıkılan sütunun yerine tuğla ve moloz (0,74 kare, h), dibinde iki kademeli seki
static func _ayak(o: Orgu, lod: int, h: float) -> void:
	o.duvar(Vector3(-0.37, 0, 0), Vector3.RIGHT, 0.74, h, 0.74, "almasik", Callable(), lod, 3)
	if lod == 0:
		o.duvar(Vector3(0, 0, 0.36), Vector3.FORWARD, 0.72, h, 0.76, "almasik", Callable(), lod, 3)
		o.mal(KIREC_ACIK)
		o.blok(Vector3(0, 0.12, 0), Vector3(1.68, 0.26, 1.48), 0.04, 59)
		o.mal(MERMER)
		o.blok(Vector3(0, 0.39, 0), Vector3(1.2, 0.27, 1.06), 0.04, 59)
		o.mal(KIREC_ACIK)
		o.blok(Vector3(0, h - 0.06, 0), Vector3(0.92, 0.14, 0.92), 0.03)
	else:
		o.mal(KIREC_ACIK)
		o.blok(Vector3(0, 0.26, 0), Vector3(1.4, 0.52, 1.2), 0.0, 59)


## Heykel kaidesi (1,4 × 1,2 × 1,4; tabla 1,8 × 0,18): silmeli, yazı çerçeveli; üstünde kopuk tunç ayaklar ya da taş haç
static func kaide(o: Orgu, lod: int, tur: int) -> void:
	o.kir = 0.25
	o.mal(MERMER)
	if lod > 0:
		o.blok(Vector3(0, 0.6, 0), Vector3(1.4, 1.2, 1.4), 0.0, 59)
		o.blok(Vector3(0, 1.29, 0), Vector3(1.8, 0.18, 1.8))
		return
	o.blok(Vector3(0, 0.11, 0), Vector3(1.56, 0.22, 1.56), 0.03, 59)
	o.blok(Vector3(0, 0.27, 0), Vector3(1.48, 0.10, 1.48), 0.04, 59)
	o.blok(Vector3(0, 0.70, 0), Vector3(1.34, 0.78, 1.34), 0.02, 51)
	for s in 4:
		var b := Basis(Vector3.UP, s * PI * 0.5)
		for q: Array in [[Vector3(0, 0.36, 0.675), Vector3(1.12, 0.06, 0.05)], [Vector3(0, 1.03, 0.675), Vector3(1.12, 0.06, 0.05)], [Vector3(-0.53, 0.70, 0.675), Vector3(0.06, 0.64, 0.05)], [Vector3(0.53, 0.70, 0.675), Vector3(0.06, 0.64, 0.05)]]:
			o.blok(b * (q[0] as Vector3), q[1], 0.015, 63, b)
	o.blok(Vector3(0, 1.14, 0), Vector3(1.54, 0.10, 1.54), 0.04)
	o.blok(Vector3(0, 1.285, 0), Vector3(1.8, 0.19, 1.8), 0.045)
	if tur == 0:            # sökülen heykelin kopuk tunç ayakları ve kenet çukurları
		o.mal(DEMIR, 45)
		for s: float in [-1.0, 1.0]:
			var b := Basis(Vector3.UP, s * 0.25)
			o.blok(Vector3(s * 0.24, 1.44, 0.14 + s * 0.12), Vector3(0.17, 0.12, 0.44), 0.05, 63, b)
			o.donel(Vector3(s * 0.24, 1.44, s * 0.12), PackedVector2Array([Vector2(0.105, 0.0), Vector2(0.095, 0.16), Vector2(0.11, 0.26 + s * 0.05)]), 9)
	elif tur == 1:          # taş haç
		o.mal(MERMER)
		o.blok(Vector3(0, 1.48, 0), Vector3(0.62, 0.20, 0.42), 0.04)
		o.blok(Vector3(0, 2.10, 0), Vector3(0.24, 1.10, 0.18), 0.04)
		o.blok(Vector3(0, 2.28, 0), Vector3(0.86, 0.23, 0.17), 0.04)
	else:                   # kırık sütun kütüğü: heykelin yerine dikilmiş devşirme
		o.sutun(Vector3(0, 1.38, 0), 0.78, 0.27, "kirik", MERMER, 0, 14)


## Çıtalı sandık, kenarı b
static func sandik(o: Orgu, lod: int, b: float) -> void:
	o.mal(TAHTA, P_AHSAP)
	if lod > 0:
		o.blok(Vector3(0, b * 0.5, 0), Vector3(b, b, b), 0.0, 59)
		return
	o.blok(Vector3(0, b * 0.5, 0), Vector3(b - 0.08, b - 0.06, b - 0.08), 0.0, 59)
	for s in 4:
		var bb := Basis(Vector3.UP, s * PI * 0.5)
		for i in 4:
			o.blok(bb * Vector3(0, 0, b * 0.5 - 0.02) + Vector3(0, b * (0.13 + 0.245 * i), 0), Vector3(b, b * 0.225, 0.035), 0.008, 63, bb, true)
		o.blok(bb * Vector3(b * 0.5 - 0.05, 0, b * 0.5 + 0.01) + Vector3(0, b * 0.5, 0), Vector3(0.09, b, 0.03), 0.008, 63, bb, true)
	for i in 4:
		o.blok(Vector3(b * (-0.37 + 0.247 * i), b + 0.0, 0), Vector3(b * 0.235, 0.03, b), 0.008, 63, Basis.IDENTITY, true)


## Merdiven: ilk basamağın önü z 0, −z'ye tırmanır; n basamak, h × d, en w0 → her basamakta dw daralır
static func merdiven(o: Orgu, lod: int, nb: int, h: float, d: float, w0: float, dw := 0.0, desen := "kesme") -> void:
	var L := nb * d
	var ustw := w0 - dw * (nb - 1) * 0.5
	for s: float in [-1.0, 1.0]:
		var dolu := func(x: float, y: float) -> bool:
			var i := int(x / d) if s > 0.0 else nb - 1 - int(x / d)
			return y < (i + 1) * h - 0.10
		if s > 0.0:
			o.duvar(Vector3(ustw * 0.5 - 0.22, -0.3, 0), Vector3.FORWARD, L, nb * h + 0.3, 0.4, desen, func(x: float, y: float) -> bool: return dolu.call(x, y - 0.3), lod, 1, {"birim": d * 0.5})
		else:
			o.duvar(Vector3(-ustw * 0.5 + 0.22, -0.3, -L), Vector3.BACK, L, nb * h + 0.3, 0.4, desen, func(x: float, y: float) -> bool: return dolu.call(x, y - 0.3), lod, 1, {"birim": d * 0.5})
	o.kir = 0.22
	for i in nb:
		var w := w0 - dw * i
		o.mal([KIREC_ACIK, KIREC, MERMER, KIREC_GRI][o.r.randi() % 4])
		var bas := Vector3(0, (i + 1) * h - h * 0.5, -(i + 0.5) * d - 0.05)
		if lod > 0:
			o.blok(bas, Vector3(w, h, d + 0.1), 0.0, 63 - 4 - 16)
		else:
			var b := o.r.randf_range(0.35, 0.65) * w
			o.blok(bas + Vector3(-w * 0.5 + b * 0.5, o.r.randf_range(-0.008, 0.004), 0), Vector3(b - 0.012, h, d + 0.1), 0.03, 63 - 4 - 16)
			o.blok(bas + Vector3(w * 0.5 - (w - b) * 0.5, o.r.randf_range(-0.008, 0.004), 0), Vector3(w - b - 0.012, h, d + 0.1), 0.03, 63 - 4 - 16)
	# arka yüz
	o.mal(MOLOZ)
	o.dort(Vector3(ustw * 0.5 - 0.1, -0.3, -L), Vector3(-ustw * 0.5 + 0.1, -0.3, -L), Vector3(-ustw * 0.5 + 0.1, nb * h - 0.1, -L), Vector3(ustw * 0.5 - 0.1, nb * h - 0.1, -L))


## Büyük heykel kaidesi (1,8 × 2,4 × 1,8, alt y 0): silmeli, çerçeveli; üstünde boş zıvana
static func kaide_buyuk(o: Orgu, lod: int, tur := 0) -> void:
	o.kir = 0.25
	o.mal(MERMER)
	if lod > 0:
		o.blok(Vector3(0, 0.21, 0), Vector3(1.88, 0.42, 1.88), 0.0, 59)
		o.mal(KIREC_GRI)
		o.blok(Vector3(0, 1.23, 0), Vector3(1.60, 1.64, 1.60), 0.0, 51)
		o.mal(MERMER)
		o.blok(Vector3(0, 2.23, 0), Vector3(1.90, 0.34, 1.90))
		if tur == 1:
			o.donel(Vector3(0, 2.38, 0), PackedVector2Array([Vector2(0.38, 0.0), Vector2(0.31, 0.14), Vector2(0.29, 0.8)]), 8)
		return
	o.blok(Vector3(0, 0.14, 0), Vector3(1.90, 0.28, 1.90), 0.03, 59)
	o.blok(Vector3(0, 0.35, 0), Vector3(1.80, 0.14, 1.80), 0.05, 59)
	o.blok(Vector3(0, 1.23, 0), Vector3(1.60, 1.64, 1.60), 0.02, 51)
	for s in 4:
		var b := Basis(Vector3.UP, s * PI * 0.5)
		for q: Array in [[Vector3(0, 0.56, 0.80), Vector3(1.30, 0.07, 0.05)], [Vector3(0, 1.92, 0.80), Vector3(1.30, 0.07, 0.05)], [Vector3(-0.62, 1.24, 0.80), Vector3(0.07, 1.30, 0.05)], [Vector3(0.62, 1.24, 0.80), Vector3(0.07, 1.30, 0.05)]]:
			o.blok(b * (q[0] as Vector3), q[1], 0.015, 63, b)
	o.blok(Vector3(0, 2.11, 0), Vector3(1.76, 0.14, 1.76), 0.05)
	o.blok(Vector3(0, 2.29, 0), Vector3(1.90, 0.22, 1.90), 0.04)
	if tur == 1:
		o.sutun(Vector3(0, 2.38, 0), 0.8, 0.3, "kirik", MERMER, 0, 12)
	else:
		o.mal(DEMIR, 45)
		o.donel(Vector3(-0.28, 2.38, 0.1), PackedVector2Array([Vector2(0.12, 0.0), Vector2(0.10, 0.18), Vector2(0.13, 0.3)]), 9)


## Yuvarlak çeşme havuzu (r 3,1, kenar üstü 0,72) ve ortasında lüle ayağı (üst 2,4)
static func havuz(o: Orgu, lod: int) -> void:
	o.kir = 0.3
	var n := 16
	for i in n:
		var a := TAU * i / n
		var e := Vector3(cos(a), 0, sin(a))
		var b := Basis(Vector3.UP, -a)
		o.mal(MERMER if i % 3 else KIREC_ACIK)
		if lod == 0:
			o.blok(e * 2.93 + Vector3(0, 0.30, 0), Vector3(0.30, 0.62, 1.20), 0.03, 63 - 4, b)
			o.blok(e * 2.95 + Vector3(0, 0.66, 0), Vector3(0.44, 0.13, 1.22), 0.04, 63, b)
		else:
			o.blok(e * 2.93 + Vector3(0, 0.36, 0), Vector3(0.36, 0.72, 1.22), 0.0, 63 - 4, b)
	o.mal(CAMUR, 0, 0.9)
	o.donel(Vector3(0, 0.0, 0), PackedVector2Array([Vector2(2.8, 0.18), Vector2(2.79, 0.20)]), 16)
	o.mal(MERMER)
	o.donel(Vector3.ZERO, PackedVector2Array([Vector2(0.72, 0.1), Vector2(0.72, 0.42), Vector2(0.56, 0.52), Vector2(0.42, 0.7), Vector2(0.40, 1.65), Vector2(0.52, 1.78), Vector2(0.95, 1.98), Vector2(1.02, 2.12), Vector2(0.98, 2.2), Vector2(0.55, 2.12)]), 14 if lod == 0 else 8)
	o.donel(Vector3(0, 2.05, 0), PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.14, 0.22), Vector2(0.17, 0.34)]), 8)


## Kuyu bileziği (r 0,85, üst 0,8), ağzı karanlık
static func bilezik(o: Orgu, lod: int) -> void:
	o.mal(MERMER)
	o.kir = 0.3
	var sg := 18 if lod == 0 else 10
	o.donel(Vector3.ZERO, PackedVector2Array([Vector2(0.86, 0.0), Vector2(0.86, 0.10), Vector2(0.76, 0.16), Vector2(0.74, 0.60), Vector2(0.85, 0.68), Vector2(0.85, 0.80), Vector2(0.55, 0.81)]), sg, false)
	o.mal(HARC, P_KARANLIK)
	o.donel(Vector3.ZERO, PackedVector2Array([Vector2(0.55, 0.74), Vector2(0.54, 0.745)]), sg)
	if lod == 0:
		o.mal(KIRIS)
		for s: float in [-1.0, 1.0]:
			o.blok(Vector3(s * 0.70, 1.35, 0), Vector3(0.10, 1.2, 0.10), 0.015)
		o.blok(Vector3(0, 1.93, 0), Vector3(1.66, 0.11, 0.11), 0.02)
		o.mal(HASIR)
		o.blok(Vector3(0.0, 1.45, 0), Vector3(0.025, 0.9, 0.025))


## Taş seki 3 × 0,45 × 0,7 (alt y 0)
static func seki(o: Orgu, lod: int) -> void:
	o.mal(MERMER)
	if lod > 0:
		o.blok(Vector3(0, 0.22, 0), Vector3(3.0, 0.45, 0.7), 0.0, 59)
		return
	for x: float in [-1.1, 1.1]:
		o.blok(Vector3(x, 0.15, 0), Vector3(0.34, 0.32, 0.56), 0.04, 59)
	o.blok(Vector3(0, 0.38, 0), Vector3(3.0, 0.14, 0.7), 0.035)


## Yıkılmış sütun kasnağı (r 0,57, boy 0,9, dik)
static func kasnak(o: Orgu, lod: int, r := 0.57, h := 0.9) -> void:
	o.mal(MERMER)
	o.kir = 0.25
	o.donel(Vector3.ZERO, PackedVector2Array([Vector2(r * 0.98, 0.0), Vector2(r, h * 0.08), Vector2(r, h * 0.92), Vector2(r * 0.96, h)]), 18 if lod == 0 else 10)
	if lod == 0:
		o.mal(HARC, P_KARANLIK)
		o.blok(Vector3(0, h + 0.004, 0), Vector3(0.12, 0.012, 0.12))


## Devrik mimari blok (1,3 × 0,42 × 1,0; alt y 0): kırık baştaban ya da silme parçası
static func devrik(o: Orgu, lod: int, tur: int) -> void:
	o.kir = 0.3
	o.mal([MERMER, KIREC_ACIK, MERMER][tur % 3])
	if tur == 2:                            # ters duran sütun başlığı ve kopuk köşesi
		o.xf = Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, PI + 0.07), Vector3(-0.08, 0.47, 0))
		o.baslik(Vector3.ZERO, 0.33, 0.50, 16, lod)
		o.donel(Vector3(0, -0.005, 0), PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.36, 0.006)]), 12 if lod == 0 else 8, false)
		o.xf = Transform3D.IDENTITY
		if lod == 0:
			o.blok(Vector3(0.56, 0.08, 0.30), Vector3(0.30, 0.20, 0.26), 0.05, 63, Basis.from_euler(Vector3(0.2, 0.7, 0.15)))
		return
	if lod > 0:
		o.blok(Vector3(0, 0.13, 0), Vector3(1.3, 0.28, 0.92), 0.0, 59)
		o.blok(Vector3(0.03, 0.33, 0.04), Vector3(1.24, 0.14, 1.0))
		return
	if tur == 1:
		o.sutun(Vector3(-0.62, 0.0, 0), 0.01, 0.01, "govde")
		o.xf = Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(-0.6, 0.31, 0))
		o.donel(Vector3.ZERO, PackedVector2Array([Vector2(0.31, 0.0), Vector2(0.32, 0.6), Vector2(0.30, 1.2)]), 14)
		o.xf = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-0.6, 0.31, 0))
		o.donel(Vector3(0, -0.01, 0), PackedVector2Array([Vector2(0.31, 0.0), Vector2(0.30, 0.01)]), 14)
		o.xf = Transform3D.IDENTITY
		return
	o.blok(Vector3(0, 0.13, 0), Vector3(1.3, 0.28, 0.92), 0.04, 59)
	o.blok(Vector3(0.03, 0.33, 0.04), Vector3(1.24, 0.14, 1.0), 0.04)
	for x: float in [-0.45, -0.15, 0.15, 0.45]:
		o.blok(Vector3(x, 0.22, 0.49), Vector3(0.12, 0.10, 0.08), 0.02)


## Moloz yığını: elips etek rx × rz, tepe h; taş, tuğla, toprak
static func yigin(o: Orgu, lod: int, rx: float, rz: float, h: float) -> void:
	o.kir = 0.35
	var seg := 14 if lod == 0 else 9
	var hl := 4 if lod == 0 else 2
	var yk: Array = []
	for i in hl + 1:
		var t := float(i) / hl
		var sat: Array = []
		for j in seg:
			var a := TAU * j / seg
			var q := (1.0 - t) * o.r.randf_range(0.88, 1.06)
			sat.append(Vector3(cos(a) * rx * q, h * (1.0 - pow(1.0 - t, 1.7)) * o.r.randf_range(0.82, 1.0) - (0.12 if i == 0 else 0.0), sin(a) * rz * q))
		yk.append(sat)
	for i in hl:
		for j in seg:
			var k2 := (j + 1) % seg
			o.mal(MOLOZ if (i + j) % 3 else TOPRAK)
			o.dort(yk[i][k2], yk[i][j], yk[i + 1][j], yk[i + 1][k2])
	if lod > 0:
		return
	for i in mini(int(26.0 * rx * rz / 2.0) + 12, 150):
		var a := o.r.randf() * TAU
		var q := sqrt(o.r.randf()) * 1.08
		var b := o.r.randf_range(0.14, 0.42)
		o.mal([KIREC, MOLOZ, TUGLA, KIREC_ACIK, TUGLA_B, MERMER][o.r.randi() % 6])
		o.blok(Vector3(cos(a) * rx * q, h * maxf(0.0, 1.0 - pow(q, 1.7)) * 0.92 + b * 0.10, sin(a) * rz * q), Vector3(b, b * o.r.randf_range(0.4, 0.7), b * o.r.randf_range(0.6, 1.3)), 0.03, 63,
			Basis.from_euler(Vector3(o.r.randf_range(-0.5, 0.5), o.r.randf() * TAU, o.r.randf_range(-0.5, 0.5))))


## Çayır ve toprak örtüsü: v2 arazisinin paylaşılan malzemesi; köşe rengi ipucudur (yeşil ot, kahve toprak). Köşeler dünya
## konumunda yazılır. ic(x, z) yerel → örülecek mi; yuk(x, z) yerel yükseklik; renk(x, z)
static func cim(kok: Node3D, xf: Transform3D, r: Rect2, adim: float, yuk: Callable, renk: Callable, ic := Callable(), ad := "Cim", uzak := 260.0) -> void:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	var nx := maxi(1, roundi(r.size.x / adim))
	var nz := maxi(1, roundi(r.size.y / adim))
	var o := xf * Vector3(r.get_center().x, 0, r.get_center().y)
	o.y = 0.0                            # köşe y'si dünya kotunda kalır: zemin gölgelendiricisi su kıyısı bandını VERTEX.y ile bulur
	for j in nz + 1:
		for i in nx + 1:
			var x := r.position.x + r.size.x * i / nx
			var z := r.position.y + r.size.y * j / nz
			v.append(xf * Vector3(x, yuk.call(x, z), z) - o)
			c.append(renk.call(x, z))
	for j in nz:
		for i in nx:
			if ic.is_valid() and not ic.call(r.position.x + r.size.x * (i + 0.5) / nx, r.position.y + r.size.y * (j + 0.5) / nz):
				continue
			var a := j * (nx + 1) + i
			ix.append_array(PackedInt32Array([a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1]))
	if ix.is_empty():
		return
	var nr := PackedVector3Array()
	nr.resize(v.size())
	nr.fill(Vector3.UP)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nr
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, Zemin.v2_malzeme())
	var mi := MeshInstance3D.new()
	mi.name = "%s_%d" % [ad, kok.get_child_count()]
	mi.mesh = m
	mi.position = o
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = uzak + r.size.length() * 0.5
	mi.visibility_range_end_margin = 10.0
	_etiket(mi)
	mi.set_meta("renkli", true)
	kok.add_child(mi)


const C_OT := Color("6a8440")
const C_KURU := Color("94884e")
const C_TOPRAK := Color("8a7656")
const C_CAMUR := Color("6c5b44")

## Yumuşak öbek (0–1), yere bağlı
static func obek(x: float, z: float, b := 7.0, tuz := 0.0) -> float:
	var a := sin(x / b * 2.1 + 1.7 * sin(z / b * 1.3 + tuz) + tuz) * sin(z / b * 1.9 + 1.4 * sin(x / b * 1.1 + 2.0 + tuz))
	var q := sin(x / b * 5.3 + tuz * 3.0) * sin(z / b * 4.7 + 1.0)
	return clampf(0.5 + a * 0.42 + q * 0.14, 0.0, 1.0)


## Kit bitkisi ve taş serpintisi: [[parça, ağırlık], …], yerel dikdörtgen içinde n tane; ic(x, z) → kabul olasılığı 0–1
static func serp(kit: Array, xf: Transform3D, r: Rect2, n: int, tohum: int, parca: Array, yuk: Callable, ic := Callable(), ol := Vector2(0.8, 1.35)) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var t := {}
	for a: Array in parca:
		t[a[0]] = a[1]
	for i in n:
		var x := rn.randf_range(r.position.x, r.end.x)
		var z := rn.randf_range(r.position.y, r.end.y)
		var s := rn.randf()
		var ad := _cek(t, rn.randf())
		var d := rn.randf() * TAU
		var b := rn.randf_range(ol.x, ol.y)
		if ic.is_valid() and s > float(ic.call(x, z)):
			continue
		kit.append([ad, xf * Transform3D(Basis(Vector3.UP, d) * Basis.from_scale(Vector3.ONE * b), Vector3(x, yuk.call(x, z), z)), 0, rn.randf_range(0.3, 0.7)])


static func _cek(t: Dictionary, r: float) -> String:
	var tp := 0.0
	for k: String in t:
		tp += float(t[k])
	var x := r * tp
	for k: String in t:
		x -= float(t[k])
		if x < 0.0:
			return k
	return String(t.keys()[-1])


## Duran ya da otlayan hayvan (canli_kit); gövdesi yalnız arsa ile
static func hayvan(kok: Node3D, xf: Transform3D, tur: String, renk: Color, poz: String, kati := "") -> void:
	const CK = preload("res://scripts/world/ist/canli_kit.gd")
	var mi := MeshInstance3D.new()
	mi.name = "Hayvan_%d" % kok.get_child_count()
	mi.mesh = CK.mesh(tur, 1, {"renk": renk, "poz": poz})
	mi.material_override = CK.mat()
	mi.transform = xf
	mi.visibility_range_end = 110.0
	mi.visibility_range_end_margin = 8.0
	_etiket(mi)
	kok.add_child(mi)
	if kati != "":
		var b := hayvan_kutu(tur)
		govde(kok, kati, xf, [[Vector3(0, b.y * 0.5, 0), b]])


## Koşumsuz iki tekerlekli yük arabası: okları yere inmiş; z oklara doğru. yuk 0 boş · 1 sökülmüş taş · 2 saman. Gövdesi arsa ile
const ARABA_K := [[Vector3(0, 0.62, 0.0), Vector3(1.5, 1.24, 2.3)]]

static func araba(kok: Node3D, xf: Transform3D, id: String, yuk := 0) -> void:
	tek(kok, aglar("araba%d" % yuk, func(o: Orgu, lod: int) -> void: _araba(o, lod, yuk)), xf, [26.0, 110.0], true, "Araba")
	govde(kok, id, xf, ARABA_K)


static func _araba(o: Orgu, lod: int, yuk: int) -> void:
	o.kir = 0.35
	var sg := 18 if lod == 0 else 8
	for s: float in [-1.0, 1.0]:
		o.xf = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * 0.70, 0.60, 0.0))
		o.mal(TAHTA, P_AHSAP)
		o.donel(Vector3.ZERO, PackedVector2Array([Vector2(0.60, -0.045), Vector2(0.60, 0.045), Vector2(0.49, 0.045), Vector2(0.49, -0.045), Vector2(0.60, -0.045)]), sg)
		o.donel(Vector3(0, -0.10, 0), PackedVector2Array([Vector2(0.10, 0.0), Vector2(0.12, 0.10), Vector2(0.08, 0.20)]), 8 if lod == 0 else 5, true)
		for i in (8 if lod == 0 else 4):
			var b := Basis(Vector3.UP, TAU * i / (8.0 if lod == 0 else 4.0) + 0.2)
			o.blok(b * Vector3(0.30, 0, 0), Vector3(0.40, 0.045, 0.06), 0.0, 63 - 3, b)
	# kasa, dingil çevresinde öne eğik: oklar yerde
	o.xf = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(13.2)), Vector3(0, 0.60, 0))
	o.mal(KIRIS, P_AHSAP)
	o.blok(Vector3(0, 0, 0), Vector3(1.36, 0.09, 0.10), 0.0)
	for s: float in [-1.0, 1.0]:
		o.blok(Vector3(s * 0.40, 0.09, 0.72), Vector3(0.085, 0.10, 3.9), 0.015 if lod == 0 else 0.0)
	o.blok(Vector3(0, 0.09, 2.55), Vector3(1.05, 0.075, 0.075), 0.0)
	o.mal(TAHTA, P_AHSAP)
	for i in (7 if lod == 0 else 1):
		var g := 1.12 / (7 if lod == 0 else 1)
		o.blok(Vector3(-0.56 + (i + 0.5) * g, 0.165, -0.02 + o.r.randf_range(-0.03, 0.03)), Vector3(g - (0.012 if lod == 0 else 0.0), 0.045, 2.2), 0.0, 63, Basis.IDENTITY, true)
	for s: float in [-1.0, 1.0]:
		for z: float in ([-1.02, -0.36, 0.32, 0.98] if lod == 0 else [-1.02, 0.98]):
			o.blok(Vector3(s * 0.56, 0.42, z), Vector3(0.055, 0.58, 0.055), 0.0, 63, Basis(Vector3.BACK, -s * 0.10))
		for y: float in [0.28, 0.45, 0.66]:
			o.blok(Vector3(s * (0.55 + (y - 0.42) * 0.10), y, 0), Vector3(0.03, 0.12 if y < 0.6 else 0.055, 2.2), 0.0, 63, Basis(Vector3.BACK, -s * 0.10), true)
	for y: float in [0.28, 0.45]:
		o.blok(Vector3(0, y, -1.05), Vector3(1.1, 0.13, 0.03), 0.0)
	if yuk == 1:
		for q: Array in [[-0.24, 0.40, -0.45, 0.42, 1.0], [0.24, 0.38, -0.30, 0.44, 0.9], [-0.05, 0.40, 0.52, 0.85, 0.5]]:
			o.mal([MERMER, KIREC_ACIK, KIREC][o.r.randi() % 3])
			o.blok(Vector3(q[0], q[1], q[2]), Vector3(q[3], 0.36, q[4]), 0.03 if lod == 0 else 0.0, 63, Basis(Vector3.UP, o.r.randf_range(-0.08, 0.08)))
	elif yuk == 2:
		o.mal(HASIR)
		for q: Array in [[-0.22, 0.42, -0.6, 0.62], [0.22, 0.45, -0.1, 0.66], [-0.12, 0.44, 0.45, 0.64], [0.05, 0.72, -0.15, 0.62]]:
			o.donel(Vector3(q[0], float(q[1]) - 0.30, q[2]), PackedVector2Array([Vector2(float(q[3]) * 0.55, 0.0), Vector2(float(q[3]) * 0.72, 0.22), Vector2(float(q[3]) * 0.5, 0.48), Vector2(0.06, 0.62)]), 9 if lod == 0 else 5, true)
	o.xf = Transform3D.IDENTITY


## Forum meydanlarının ortak dolgusu (forumlar.gd _forum_dolgu, k 0,6: çarpışması yerinde). l: [[tür, x, z, dönüş°, boy ölçeği], …]
static func forum_dolgu(kok: Node3D, X: Transform3D, l: Array, y := 0.1) -> void:
	var yer := {}
	for a: Array in l:
		if not yer.has(a[0]):
			yer[a[0]] = []
		var b := Basis(Vector3.UP, deg_to_rad(float(a[3])))
		if a.size() > 4:
			b = b * Basis.from_scale(a[4])
		yer[a[0]].append([X * Transform3D(b, Vector3(a[1], y, a[2])), 0.35 + 0.3 * fposmod(float(a[1]) * 0.37, 1.0)])
	var kr := {"kaide": func(o: Orgu, lod: int) -> void: kaide_buyuk(o, lod), "kaide1": func(o: Orgu, lod: int) -> void: kaide_buyuk(o, lod, 1), "havuz": havuz, "bilezik": bilezik,
		"seki": seki, "kasnak": func(o: Orgu, lod: int) -> void: kasnak(o, lod), "devrik0": func(o: Orgu, lod: int) -> void: devrik(o, lod, 0), "devrik1": func(o: Orgu, lod: int) -> void: devrik(o, lod, 1),
		"devrik2": func(o: Orgu, lod: int) -> void: devrik(o, lod, 2), "yigin": func(o: Orgu, lod: int) -> void: yigin(o, lod, 1.0, 0.85, 0.42)}
	for t: String in yer:
		cogalt(kok, aglar("forum_" + t, kr[t]), yer[t], [36.0, 150.0], 60.0, true, "Forum")


# ================================================================ MESE
## Eski dilimlerin ölçüsü (forumlar.gd _mese, k 0,6; çarpışması yerinde durur): göz 3,6 m, sütun ekseni ±5,0, dükkân yüzü ±7,7.
## Kitin gözü 3,0 m, derinliği 2,6 m: x ölçeği 1,2, y ölçeği 0,83 (dam üstü eski levhaya 4–13 cm uyar).
const DILIM := {
	"mese_0_0": {"n": 23, "yikik": {-1: [3, 7, 11, 19, 22], 1: [1, 15, 20]},
		"tezgah": {-1: [1, 2, 3, 5, 7, 8, 16, 18, 19], 1: [0, 3, 4, 5, 7, 8, 9, 10, 11, 13, 14, 16, 19, 22]},
		"kaide": [-34.2, -17.4, -0.6, 16.2, 33.0], "sandik": [[2.7, -16.5], [-2.7, 4.2], [2.7, 24.9]]},
	"mese_3_0": {"n": 22, "yikik": {-1: [3, 7, 11, 19], 1: [2, 16, 21]},
		"tezgah": {-1: [0, 2, 3, 4, 6, 9, 10, 12, 14, 15], 1: [0, 1, 2, 4, 5, 6, 7, 8, 9, 10, 11, 13, 14, 15, 16, 17, 19, 20]},
		"kaide": [-32.4, -15.6, 1.2, 18.0], "sandik": [[2.7, -15.6], [-2.7, 4.2], [2.7, 24.0]]}}
const GOZ := 3.6
const REVAK_Y := 0.26
const REVAK_OY := 0.83
const IC := ["carsi_ic20_a", "carsi_ic20_b", "carsi_ic20_c"]
const TEZGAH := ["carsi_tezgah20_a", "carsi_tezgah20_c", "carsi_tezgah20_d", "carsi_tezgah20_b"]
const TENTE := ["carsi_tente24_a", "carsi_tente24_b", "carsi_tente24_c"]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	_ih = {}
	_ev = {}
	var kit: Array = []
	for id: String in DILIM:
		_dilim(ebeveyn, id, DILIM[id], kit)
	_cadde(ebeveyn, kit)
	koy(ebeveyn, SEMT, kit)


static func _tas(o: Array, xf: Transform3D, l: Array) -> void:
	for a: Array in l:
		o.append([a[0], xf * (a[1] as Transform3D), a[2] if a.size() > 2 else 0, a[3] if a.size() > 3 else 0.5])


## Bir gözün dükkânı: duvar, iç ya da kepenk, tezgâh, asılı mal. b: gözün kökü (sol alt, duvar yüzü z 0), ox en ölçeği, oy boy ölçeği
static func _dukkan(kit: Array, b: Transform3D, ox: float, oy: float, tohum: int, acik: bool, tezgah: bool, ton: float) -> void:
	kit.append(["carsi_dukkan30_a" if tohum % 3 else "carsi_dukkan30_b", b * Transform3D(Basis.from_scale(Vector3(ox, oy, 1.0)), Vector3.ZERO), 0, ton])
	var o := b * Transform3D(Basis.from_scale(Vector3(ox, oy, 1.0)), Vector3(1.5 * ox, 0, 0))
	if acik:
		kit.append([IC[tohum % 3], o, 0, 0.5])
	else:
		kit.append(["carsi_kepenk20_a", o * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.10)), 0, ton])
	if tezgah:
		kit.append([TEZGAH[tohum % 4], b * Transform3D(Basis.from_scale(Vector3(0.72, 0.9, 0.86)), Vector3(1.5 * ox, 0, 0.02)), 0, ton])


static func _dilim(kok: Node3D, id: String, d: Dictionary, kit: Array) -> void:
	var X := eser_xf(id)
	var nb: int = d["n"]
	var L := nb * GOZ
	var r := RandomNumberGenerator.new()
	r.seed = id.hash()
	var gv: Array = []
	var zm: Array = []
	var yl: Array = []
	var ay: Array = []
	var bc: Array = []
	var kl: Array = []
	for s: int in [-1, 1]:
		# kitin x'i sıra boyunca, z'si caddeye
		var B := Basis(Vector3(0, 0, s), Vector3.UP, Vector3(-s, 0, 0))
		for j in nb:
			var i := j if s > 0 else nb - 1 - j
			var z0 := -L * 0.5 + (i if s > 0 else i + 1) * GOZ
			var ton := r.randf_range(0.36, 0.64)
			kit.append(["carsi_revak30_a", X * Transform3D(B * Basis.from_scale(Vector3(1.2, REVAK_OY, 1.0)), Vector3(s * 7.65, REVAK_Y, z0)), 0, ton])
			var tz: bool = i in d["tezgah"][s]
			var b := X * Transform3D(B, Vector3(s * 7.70, 0.28, z0))
			_dukkan(kit, b, 1.2, 0.965, i * 7 + s + 1, tz or r.randf() < 0.35, tz, ton)
			gv.append([X * Transform3D(B, Vector3(s * 7.75, 0, z0)), r.randf_range(0.35, 0.65)])
			zm.append([X * Transform3D(B, Vector3(s * 7.70, 0, z0)), r.randf_range(0.35, 0.65)])
			if (i - 1) % 3 == 0:
				bc.append([X * Transform3D(B, Vector3(s * 9.94, 6.2, -L * 0.5 + (i + 0.5) * GOZ)), 0.5])
		for i in nb + 1:
			var z := -L * 0.5 + i * GOZ
			if i in d["yikik"][s]:
				ay.append([X * Transform3D(B, Vector3(s * 5.0, 0.28, z)), r.randf_range(0.3, 0.7)])
			else:
				kit.append(["carsi_revak_sutun_a", X * Transform3D(Basis(Vector3.UP, r.randi() % 4 * PI * 0.5) * Basis.from_scale(Vector3(1.0, REVAK_OY, 1.0)), Vector3(s * 5.05, REVAK_Y, z)), 0, r.randf_range(0.3, 0.7)])
		for q in 2:           # iki açık uç
			var z := (-1.0 if q == 0 else 1.0) * L * 0.5
			kit.append(["carsi_revak_uc", X * Transform3D(B * Basis.from_scale(Vector3(1.0, REVAK_OY, 1.0)), Vector3(s * 7.65, REVAK_Y, z)), 0, 0.5])
			var dis := Vector3(0, 0, -1.0 if q == 0 else 1.0)
			var kb := Basis(dis, Vector3.UP, dis.cross(Vector3.UP))        # kalkan yerel: x dışa, duvar −z boyunca
			var on := s * 7.75 if (kb * Vector3.FORWARD).x * s > 0.0 else s * 10.95
			kl.append([X * Transform3D(kb, Vector3(on, 0, z)), 0.5])
	cogalt(kok, aglar("kalkan32", func(o: Orgu, lod: int) -> void: _kalkan(o, lod, 3.2, 1.8)), kl, [40.0], 60.0, true, "Kalkan")
	var i := 0
	for a: float in d["kaide"]:
		var t := i % 3
		tek(kok, aglar("kaide%d" % t, func(o: Orgu, lod: int) -> void: kaide(o, lod, t)), X * Transform3D(Basis(Vector3.UP, r.randi() % 4 * PI * 0.5), Vector3(0, 0.1, a)), [35.0, 160.0], true, "Kaide")
		i += 1
	var sn: Array = []
	for a: Array in d["sandik"]:
		sn.append([X * Transform3D(Basis.IDENTITY, Vector3(a[0], 0.1, a[1])), 0.5])
	cogalt(kok, aglar("sandik90", func(o: Orgu, lod: int) -> void: sandik(o, lod, 0.9)), sn, [30.0, 120.0])
	for j in nb:
		yl.append([X * Transform3D(Basis(Vector3.UP, PI * (j % 2)), Vector3(0, 0, -L * 0.5 + (j + j % 2) * GOZ)), r.randf_range(0.4, 0.6)])
	cogalt(kok, aglar("govde36", func(o: Orgu, lod: int) -> void: _govde(o, lod, GOZ, 3.15, 1.8)), gv, [40.0], 60.0, true, "Govde")
	cogalt(kok, aglar("revakzemin36", func(o: Orgu, lod: int) -> void: _revak_zemin(o, lod, GOZ)), zm, [26.0], 40.0, false, "Revakzemin")
	cogalt(kok, [ag("yol36", 0, func(o: Orgu, lod: int) -> void: _yol(o, lod, GOZ))], yl, [0.0], 90.0, false, "Yol")
	for q: float in [-1.0, 1.0]:
		tek(kok, aglar("alin", _alin), X * Transform3D(Basis(Vector3.UP, 0.0 if q > 0.0 else PI), Vector3(0, 0, q * (L * 0.5 + 0.02))), [40.0], false, "Alin")
	cogalt(kok, aglar("ayak", func(o: Orgu, lod: int) -> void: _ayak(o, lod, 2.30)), ay, [40.0], 60.0, true, "Ayak")
	cogalt(kok, aglar("baca", func(o: Orgu, lod: int) -> void: _baca(o, lod)), bc, [40.0], 90.0, true, "Baca")
	var md := aglar("merdiven_mese", func(o: Orgu, lod: int) -> void: merdiven(o, lod, 17, 0.2676, 0.42, 1.8, 0.03))
	tek(kok, md, X * Transform3D(Basis(Vector3.UP, PI), Vector3(-6.1, 0, -L * 0.5 - 7.29)), [45.0], true, "Merdiven")
	tek(kok, md, X * Transform3D(Basis.IDENTITY, Vector3(6.1, 0, L * 0.5 + 7.29)), [45.0], true, "Merdiven")


# ---------------------------------------------------------------- cadde boyu: yeni revak, tek kalmış sütunlar, iri plak
## Mese ekseni (dünya x, z): doğudan batıya; Philadelphion'dan sonra güney kolu
const EKSEN := [Vector2(-80.5, 10.5), Vector2(-168.0, 7.0), Vector2(-264.6, 3.85), Vector2(-385.0, -31.5), Vector2(-543.9, -73.85), Vector2(-665.0, -182.0)]
const EKSEN_G := [Vector2(-665.0, -182.0), Vector2(-787.5, -87.5), Vector2(-889.0, 24.5)]

static var _ev := {}

## Dikdörtgen boş mu: hiçbir ev (taşması dahil), yol, anıt, savunma hücresi yok
static func bos(p: Vector3, B: Basis, x0: float, x1: float, z0: float, z1: float, yol_olur := false, pay := 0.5) -> bool:
	var sk := IstSehir.sokak
	if sk == null:
		return false
	var nx := maxi(1, ceili((x1 - x0) / 1.0))
	var nz := maxi(1, ceili((z1 - z0) / 1.0))
	for a in nx + 1:
		for b in nz + 1:
			var w := p + B * Vector3(lerpf(x0, x1, float(a) / nx), 0, lerpf(z0, z1, float(b) / nz))
			var c := sk.cell(w.x, w.z)
			if c == 3 or c == 4 or (c == 1 and not yol_olur):
				return false
			if _evde(sk, w.x, w.z, pay):
				return false
	return true


## Kutulardan biri sokak hücresinin (2 m) ortasını örtüyor mu (semt_arsa sınamasının ölçüsü)
static func yol_orter(X: Transform3D, kutular: Array) -> bool:
	var sk := IstSehir.sokak
	var g := IstSokak.G
	for b: Array in kutular:
		var T := X * Transform3D(Basis(Vector3.UP, deg_to_rad(float(b[2]) if b.size() > 2 else 0.0)), b[0])
		var iz := PackedVector2Array()
		var r := Rect2(T.origin.x, T.origin.z, 0, 0)
		for q: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			var w := T * Vector3(q.x * b[1].x, 0, q.y * b[1].z)
			iz.append(Vector2(w.x, w.z))
			r = r.expand(iz[-1])
		for i in range(floori((r.position.x - sk.x0) / g), ceili((r.end.x - sk.x0) / g) + 1):
			for j in range(floori((r.position.y - sk.z0) / g), ceili((r.end.y - sk.z0) / g) + 1):
				var m := Vector2(sk.x0 + (i + 0.5) * g, sk.z0 + (j + 0.5) * g)
				if sk.cell(m.x, m.y) == 1 and Geometry2D.is_point_in_polygon(m, iz):
					return true
	return false


## Yerleşimi en az oynatarak (≤ en_cok m) sokak hücresi ortalarından kurtarır: [x, z] (X uzayında); bulamazsa ilk yeri verir
static func oynat(X: Transform3D, x: float, z: float, don: float, kutular: Array, en_cok := 1.4) -> Vector2:
	var B := Basis(Vector3.UP, deg_to_rad(don))
	var r := 0.0
	while r <= en_cok:
		for i in (1 if r == 0.0 else 16):
			var q := Vector2(x, z) + Vector2.from_angle(TAU * i / 16.0) * r
			if not yol_orter(X * Transform3D(B, Vector3(q.x, 0, q.y)), kutular):
				return q
		r += 0.1
	print("OZELD yol ortmeyen yer yok ", X.origin, " ", x, " ", z)
	return Vector2(x, z)


static func hayvan_kutu(tur: String) -> Vector3:
	return {"koyun": Vector3(0.45, 0.75, 0.9), "keci": Vector3(0.45, 0.8, 0.9)}.get(tur, Vector3(0.6, 1.5, 2.0))


static func _evde(sk: IstSokak, x: float, z: float, pay: float) -> bool:
	if _ev.is_empty():
		for h: Dictionary in sk.houses:
			var c: Vector2 = h["c"]
			var a := Vector2i(floori(c.x / 16.0), floori(c.y / 16.0))
			if not _ev.has(a):
				_ev[a] = []
			_ev[a].append(h)
	var k := Vector2i(floori(x / 16.0), floori(z / 16.0))
	for i in range(-1, 2):
		for j in range(-1, 2):
			for h: Dictionary in _ev.get(k + Vector2i(i, j), []):
				var c: Vector2 = h["c"]
				var d := IstEvler.dims(int(h["v"]))
				var q := Vector2(x - c.x, z - c.y).rotated(float(h["yaw"]))
				if absf(q.x) < d.x * 0.5 + pay and absf(q.y) < d.z * 0.5 + pay + 0.8:
					return true
	return false


## Doğu kesimi sıraları: [baş, son, yan (−1 kuzey, +1 güney), sütun çizgisinin eksene uzaklığı]
const SIRA := [[Vector2(-169.0, 4.0), Vector2(-229.0, 4.0), -1.0, 6.95], [Vector2(-149.0, 4.0), Vector2(-223.0, 4.0), 1.0, 10.62],
	[Vector2(-316.0, -11.4), Vector2(-343.0, -19.4), -1.0, 10.4], [Vector2(-352.0, -21.9), Vector2(-384.0, -31.3), -1.0, 9.2],
	[Vector2(-318.0, -11.9), Vector2(-384.0, -31.3), 1.0, 9.2]]


## Dizilerin ortak küçük parçaları: caddenin sonunda tek seferde çoğaltılır
static var _yig := {}

static func _cadde(kok: Node3D, kit: Array) -> void:
	_yig = {"kalkan": [], "on": [], "arka": [], "dar": []}
	var r := RandomNumberGenerator.new()
	r.seed = 1453
	var gv: Array = []
	if Bayrak.arsa_acik():
		for a: Array in SIRA:
			_sira(kok, kit, gv, a[0], a[1], a[2], a[3], r)
	_plak(kit, r)
	if Bayrak.acik("Mese orta kesimi"):
		_orta(kok, kit, gv, r)
	cogalt(kok, aglar("govde30", func(o: Orgu, lod: int) -> void: _govde(o, lod, 3.0, 2.9, 1.0)), gv, [40.0], 60.0, true, "Govde")
	cogalt(kok, aglar("kalkan29", func(o: Orgu, lod: int) -> void: _kalkan(o, lod, 2.95, 1.0)), _yig["kalkan"], [40.0], 60.0, true, "Kalkan")
	cogalt(kok, aglar("yanak_on", func(o: Orgu, lod: int) -> void: _yanak(o, lod, false)), _yig["on"], [34.0, 160.0], 60.0, false, "Yanak")
	cogalt(kok, aglar("yanak_arka", func(o: Orgu, lod: int) -> void: _yanak(o, lod, true)), _yig["arka"], [34.0, 160.0], 60.0, false, "Yanak")
	cogalt(kok, aglar("darduvar30", _dar_duvar), _yig["dar"], [40.0], 60.0, true, "Darduvar")
	_yig = {}


## Mese orta kesimi (Tauri ile Philadelphion arası ve güney kolunun başı): revakın yalnız sütunları kalmış; arkada kapalı dükkân,
## bostan duvarı, yıkıntı. Yeni katılar yalnız arsa ile; yan sokak ağzı ve ev önü açık kalır.
const ORTA := [[Vector2(-564.1, -91.9), Vector2(-665.0, -182.0)], [Vector2(-665.0, -182.0), Vector2(-787.5, -87.5)]]

static func _orta(kok: Node3D, kit: Array, gv: Array, r: RandomNumberGenerator) -> void:
	if not Bayrak.arsa_acik():
		return
	var sk := IstSehir.sokak
	var kirisler: Array = []
	var yn: Array = []
	var agac: Array = []
	for si in ORTA.size():
		var a: Vector2 = ORTA[si][0]
		var u: Vector2 = (ORTA[si][1] - a).normalized()
		var n := int(a.distance_to(ORTA[si][1]) / 3.0)
		for yan: float in [-1.0, 1.0]:
			var d3 := Vector3(u.x, 0, u.y)
			var N := d3.cross(Vector3.UP) * yan
			var B := Basis(Vector3.UP.cross(N), Vector3.UP, N)
			var ters := B.x.dot(d3) < 0.0
			var kt: Array = []
			var once_tam := false
			var once_y := 0.0
			var dizi := 0
			var once_dam := 0.0
			var kapali := {}
			for i in n:
				var o := Vector3(a.x, 0, a.y) + d3 * (i * 3.0) - N * 6.5
				var dy := o - N * 3.2
				var agiz := sk.cell(dy.x, dy.z) == 1 or sk.cell(o.x, o.z) != 1 or _evde(sk, o.x, o.z, 1.0) or _anitta(o)
				# sütun çizgisi (konma noktasının dibi ve porfir kaidenin çevresi boş kalır)
				agiz = agiz or Vector2(o.x + 584.6, o.z + 101.6).length() < 1.6 or Vector2(o.x + 676.5, o.z + 182.6).length() < 3.4
				var ne := r.randf()
				var kay := 0.0
				if not agiz and ne < 0.68:
					for q: float in [0.0, 0.2, -0.2, 0.35, -0.35, 0.5, -0.5, 0.65, -0.65, 99.0]:
						kay = q
						if q > 9.0 or not yol_orter(Transform3D(Basis.IDENTITY, o + d3 * q), [[Vector3.ZERO, Vector3(0.9, 1, 0.9)]]):
							break
					agiz = kay > 9.0
					o += d3 * (0.0 if agiz else kay)
				o.y = zy(o.x, o.z)
				var tam := false
				if not agiz:
					if ne < 0.44:
						kit.append(["carsi_revak_sutun_a", Transform3D(B * Basis.from_scale(Vector3(1.25, 1.36, 1.25)), o), 0, r.randf_range(0.3, 0.7)])
						kt.append([o + Vector3(0, 1.9, 0), Vector3(0.75, 3.8, 0.75), 0.0])
						tam = absf(kay) < 0.01
						if tam and once_tam and absf(once_y - o.y) < 0.16 and r.randf() < 0.75:
							kirisler.append([Transform3D(Basis(d3, Vector3.UP, d3.cross(Vector3.UP)), Vector3(o.x, maxf(o.y, once_y) + 3.78, o.z) - d3 * 1.5), r.randf_range(0.3, 0.7)])
					elif ne < 0.68:
						kit.append(["carsi_revak_sutun_b", Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis.from_scale(Vector3.ONE * 1.2), o), 0, r.randf_range(0.3, 0.7)])
						kt.append([o + Vector3(0, 0.9, 0), Vector3(0.9, 1.8, 0.9), 0.0])
				once_tam = tam
				once_y = o.y
				# arkası: duvar kökü
				var k := Vector3(a.x, 0, a.y) + d3 * ((i + (1.0 if ters else 0.0)) * 3.0) - N * 9.3
				var acik := bos(k, B, 0.1, 2.9, -3.3, 0.1, false, 0.3) and not _anitta(k)
				if not acik:
					dizi = 0
					continue
				var y := 1e9
				for q: Vector3 in [Vector3(0, 0, 0), Vector3(3, 0, 0), Vector3(0, 0, 0.8), Vector3(3, 0, 0.8)]:
					var w := k + B * q
					y = minf(y, zy(w.x, w.z))
				k.y = y
				var X := Transform3D(B, k)
				var tur := (dizi / 3) % 3
				dizi += 1
				if tur == 0:       # kapalı dükkân, önünde yarı yıkık revak parçası
					var ton := r.randf_range(0.36, 0.64)
					_dukkan(kit, X, 1.0, 1.0, r.randi() % 12, r.randf() < 0.18, false, ton)
					gv.append([X * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.05)), r.randf_range(0.35, 0.65)])
					if (dizi - 1) % 3 > 0 and absf(once_dam - y) > 0.03:
						yn.append([Transform3D(B, X * Vector3(3.0 if ters else 0.0, maxf(0.0, once_dam - y), 0)), 0.5])
					once_dam = y
					kapali[i] = y
					govde(kok, "mese_orta_%d_%d_%d" % [si, int(yan), i], X, [[Vector3(1.5, 2.0, -1.6), Vector3(3.0, 6.4, 3.2)]])
				elif tur == 1 and (dizi - 1) % 3 != 2:
					var mx := 0.0 if ters else 3.0          # iki gözü örten parça: ortası sonraki gözün sınırında
					if (dizi - 1) % 3 == 0 and bos(k, B, mx - 2.9, mx + 2.9, -1.2, -0.2, false, 0.3):
						kit.append(["bag_kuru60_a" if r.randf() < 0.5 else "bag_kuru60_b", X * Transform3D(Basis.IDENTITY, Vector3(mx, 0.02, -0.7)), 0, r.randf_range(0.3, 0.7)])
						govde(kok, "mese_orta_d_%d_%d_%d" % [si, int(yan), i], X, [[Vector3(mx, 0.5, -0.7), Vector3(6.0, 1.4, 0.8)]])
						if r.randf() < 0.5:
							agac.append(["incir_a", X * Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(mx, 0, -2.6))])
				elif tur == 2 and (dizi - 1) % 3 == 1:
					kit.append(["bag_kuru60_yikik", X * Transform3D(Basis.IDENTITY, Vector3(1.5, 0.02, -0.7)), 0, r.randf_range(0.3, 0.7)])
					govde(kok, "mese_orta_y_%d_%d_%d" % [si, int(yan), i], X, [[Vector3(1.5, 0.5, -0.7), Vector3(6.0, 1.3, 0.8)]])
			govde(kok, "mese_orta_sutun_%d_%d" % [si, int(yan)], Transform3D.IDENTITY, kt)
			for i: int in kapali:                       # kapalı dükkân öbeğinin iki açık ucu
				for s in 2:
					if kapali.has(i + (1 if s else -1)):
						continue
					var dis := d3 if s else -d3
					var kb := Basis(dis, Vector3.UP, dis.cross(Vector3.UP))
					var o := Vector3(a.x, kapali[i], a.y) + d3 * ((i + s) * 3.0) - N * 9.3
					_yig["kalkan"].append([Transform3D(kb, o if (kb * Vector3.FORWARD).dot(-N) > 0.0 else o - N * 2.95), 0.5])
	_yig["arka"].append_array(yn)
	cogalt(kok, aglar("arsitrav", _arsitrav), kirisler, [40.0, 220.0], 60.0, true, "Arsitrav")
	# iki çınar ve yol kenarı eşyası: [yol parçası, boyunca m, yana m, parça, dönüş°, gövde boyu]
	for t: Array in [[0, 27.0, -5.0, "araba0", 15.0, Vector3(1.5, 1.24, 2.3)], [0, 60.0, 4.6, "su_yalak_a", 90.0, Vector3(1.1, 0.6, 2.2)],
		[1, 74.0, -4.8, "araba2", 200.0, Vector3(1.5, 1.24, 2.3)], [1, 91.0, 5.0, "su_yalak_b", 80.0, Vector3(1.1, 0.6, 2.2)]]:
		var a: Vector2 = ORTA[t[0]][0]
		var u: Vector2 = (ORTA[t[0]][1] - a).normalized()
		var p := a + u * float(t[1]) + Vector2(-u.y, u.x) * float(t[2])
		var kb: Array = [[Vector3(0, t[5].y * 0.5, 0), t[5] if String(t[3]).begins_with("araba") else Vector3(t[5].z, t[5].y, t[5].x)]]
		var don := rad_to_deg(atan2(-u.y, u.x)) + float(t[4])
		p = oynat(Transform3D.IDENTITY, p.x, p.y, don, kb)
		var X := Transform3D(Basis(Vector3.UP, deg_to_rad(don)), Vector3(p.x, zy(p.x, p.y), p.y))
		if String(t[3]).begins_with("araba"):
			araba(kok, X, "mese_orta_esya_%d_%d" % [t[0], int(t[1])], int(String(t[3]).right(1)))
			continue
		kit.append([t[3], X, 0, 0.5])
		govde(kok, "mese_orta_esya_%d_%d" % [t[0], int(t[1])], X, kb)
	for t: Array in agac:
		kit.append([t[0], t[1], 0, 0.5])


## Anıt levhalarının içi mi (yeni kayıt konmaz)
static func _anitta(p: Vector3) -> bool:
	for e: Array in [["tauri", 38.0, 29.0], ["kapitolion", 18.0, 26.0], ["philadelphion", 9.0, 13.0], ["konstantin", 47.0, 33.0], ["amastrianon", 23.0, 20.0]]:
		var q := eser_xf(e[0]).affine_inverse() * p
		if absf(q.x) < e[1] and absf(q.z) < e[2]:
			return true
	return false


## Sütunların üstünde kalmış baştaban: x boyunca 3 m, alt y 0
static func _arsitrav(o: Orgu, lod: int) -> void:
	o.mal(MERMER)
	o.kir = 0.3
	if lod > 0:
		o.blok(Vector3(0, 0.24, 0), Vector3(3.1, 0.48, 0.62))
		return
	o.blok(Vector3(0, 0.14, 0), Vector3(3.08, 0.28, 0.56), 0.02)
	o.blok(Vector3(0, 0.34, 0), Vector3(3.10, 0.13, 0.64), 0.03)
	o.blok(Vector3(-0.2, 0.46, 0), Vector3(2.6, 0.12, 0.72), 0.03)


## Bir yanda revak sırası: a → b doğrultusunda 3 m'lik gözler; yer boşsa kurulur, kesilen dizinin iki ucu kapanır
static func _sira(kok: Node3D, kit: Array, gv: Array, a: Vector2, b: Vector2, yan: float, yari: float, r: RandomNumberGenerator) -> void:
	var u := (b - a).normalized()
	# kitin z'si caddeye bakar: N = caddeye dönük birim; x = y × z
	var d3 := Vector3(u.x, 0, u.y)
	var N := d3.cross(Vector3.UP) * yan              # caddenin ortasından bu yana bakan yönün tersi
	var disa := -N
	var B := Basis(Vector3.UP.cross(N), Vector3.UP, N)
	var ters := B.x.dot(d3) < 0.0
	var n := int(a.distance_to(b) / 3.0)
	var ac: Array = []                                # 0 dolu · 1 dar (yalnız arka duvar) · 2 tam dükkân
	for i in n:
		var t := (i + (1.0 if ters else 0.0)) * 3.0
		var o := Vector3(a.x, 0, a.y) + d3 * t + disa * (yari + 2.6)
		if not bos(o, B, 0.1, 2.9, 0.4, 2.6, true, 0.3) or yol_orter(Transform3D(B, o), [[Vector3(1.5, 4.75, 1.5), Vector3(3.0, 0.25, 3.3)], [Vector3(0.0, 1.4, 2.6), Vector3(0.62, 2.8, 0.62)]]):
			ac.append(0)
		elif bos(o, B, 0.15, 2.85, -2.9, 0.1, false, 0.3):
			ac.append(2)
		else:
			ac.append(1 if bos(o, B, 0.15, 2.85, -0.6, 0.1, false, 0.1) else 0)
	var i := 0
	while i < n:
		if ac[i] == 0:
			i += 1
			continue
		var j := i
		while j < n and ac[j] > 0:
			j += 1
		if j - i >= 2:
			_dizi(kok, kit, gv, a, d3, disa, B, ters, yari, i, j, r, ac)
		i = j


static func _dizi(kok: Node3D, kit: Array, gv: Array, a: Vector2, d3: Vector3, disa: Vector3, B: Basis, ters: bool, yari: float, i0: int, i1: int, r: RandomNumberGenerator, ac: Array) -> void:
	var ys: Array = []
	var dr: Array = []
	for i in range(i0, i1):
		var t := (i + (1.0 if ters else 0.0)) * 3.0
		var o := Vector3(a.x, 0, a.y) + d3 * t + disa * (yari + 2.6)
		var y := 1e9
		for q: Vector3 in [Vector3(0, 0, 0), Vector3(3, 0, 0), Vector3(0, 0, 2.6), Vector3(3, 0, 2.6)]:
			var w := o + B * q
			y = minf(y, zy(w.x, w.z))
		o.y = y
		ys.append(y)
		var X := Transform3D(B, o)
		var ton := r.randf_range(0.36, 0.64)
		var tz := r.randf() < 0.6
		var dar: bool = ac[i] == 1
		var dolgu := r.randf() < 0.38 and i > i0 and i < i1 - 1 and not yol_orter(X, [[Vector3(1.5, 1.95, 2.35), Vector3(2.5, 3.9, 0.95)], [Vector3(1.5, 0.5, 3.17), Vector3(2.0, 1.0, 0.7)]])
		kit.append(["carsi_revak30_a", X, 0, ton])
		_dukkan(kit, X, 1.0, 1.0, r.randi() % 12, not dar and (tz or r.randf() < 0.5), tz and not dolgu, ton)
		(dr if dar else gv).append([X * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.05)), r.randf_range(0.35, 0.65)])
		var kt: Array = [[Vector3(1.5, 2.0, -0.3 if dar else -1.6), Vector3(3.0, 6.4, 0.6 if dar else 3.2)], [Vector3(1.5, 4.75, 1.5), Vector3(3.0, 0.25, 3.3)]]
		if dolgu:
			kit.append(["carsi_revak_dolgu30", X, 0, ton])
			kit.append([IC[r.randi() % 3], X * Transform3D(Basis.IDENTITY, Vector3(1.5, 0, 2.6)), 0, 0.5])
			var tt := X * Transform3D(Basis.IDENTITY, Vector3(1.5, 0, 2.82))
			kit.append([TENTE[r.randi() % 3], tt, 0, r.randf_range(0.3, 0.7)])
			kit.append([TEZGAH[r.randi() % 4], tt, 0, ton])
			kt.append([Vector3(1.5, 1.95, 2.35), Vector3(2.5, 3.9, 0.95)])
			kt.append([Vector3(1.5, 0.5, 3.17), Vector3(2.0, 1.0, 0.7)])
		elif tz:
			kt.append([Vector3(1.5, 0.45, 0.32), Vector3(1.44, 0.9, 0.6)])
		kt.append([Vector3(0.0, 1.4, 2.6), Vector3(0.62, 2.8, 0.62)])
		if i == (i0 if ters else i1 - 1):
			kt.append([Vector3(3.0, 1.4, 2.6), Vector3(0.62, 2.8, 0.62)])
		govde(kok, "mese_revak_%d_%d" % [roundi(o.x * 10.0), roundi(o.z * 10.0)], X, kt)
	var yo: Array = []
	var ya: Array = []
	for i in range(i0 + 1, i1):
		if absf(ys[i - i0] - ys[i - i0 - 1]) > 0.03:
			var o := Vector3(a.x, 0, a.y) + d3 * (i * 3.0) + disa * (yari + 2.6)
			o.y = maxf(ys[i - i0], ys[i - i0 - 1])
			yo.append([Transform3D(B, o), 0.5])
			if ac[i] == 2 or ac[i - 1] == 2:
				ya.append([Transform3D(B, o), 0.5])
	_yig["on"].append_array(yo)
	_yig["arka"].append_array(ya)
	# sütunlar: her gözün sol sütunu, dizinin sonunda sağdaki; iki komşunun yükseğinde durur
	for i in range(i0, i1 + 1):
		var o := Vector3(a.x, 0, a.y) + d3 * (i * 3.0) + disa * yari
		var y := maxf(ys[clampi(i - i0 - 1, 0, ys.size() - 1)], ys[clampi(i - i0, 0, ys.size() - 1)])
		kit.append(["carsi_revak_sutun_a", Transform3D(B, Vector3(o.x, y, o.z)), 0, r.randf_range(0.3, 0.7)])
	for q in 2:
		var i := i0 if q == 0 else i1
		var o := Vector3(a.x, 0, a.y) + d3 * (i * 3.0) + disa * (yari + 2.6)
		o.y = ys[0] if q == 0 else ys[-1]
		kit.append(["carsi_revak_uc", Transform3D(B, o), 0, 0.5])
		if ac[i0 if q == 0 else i1 - 1] == 1:
			continue
		var dis := -d3 if q == 0 else d3
		var kb := Basis(dis, Vector3.UP, dis.cross(Vector3.UP))
		var on := o if (kb * Vector3.FORWARD).dot(disa) > 0.0 else o + disa * 2.95
		_yig["kalkan"].append([Transform3D(kb, on), 0.5])
	_yig["dar"].append_array(dr)


## Komşu iki göz farklı yükseklikteyken damlar arasında kalan aralığı kapatan yangın duvarı ucu: x sınırda ortalı, y yüksek gözün kökü
static func _yanak(o: Orgu, lod: int, arka: bool) -> void:
	o.kir = 0.22
	var l: Array = [[Vector3(0, 5.83, -0.50), 2.30, 0.571], [Vector3(0, 5.83, -2.40), 2.30, -0.571]] if arka else [[Vector3(0, 4.62, 1.62), 3.34, 0.262]]
	for q: Array in l:
		var b := Basis(Vector3.RIGHT, q[2])
		o.mal(TUGLA)
		o.blok(q[0] + b * Vector3(0, -0.18, 0), Vector3(0.20, 0.50, q[1]), 0.0, 63, b)
		o.mal(KIREC_ACIK)
		var n := 6 if lod == 0 else 1
		for i in n:
			o.blok(q[0] + b * Vector3(0, 0.10, ((i + 0.5) / n - 0.5) * float(q[1])), Vector3(0.30, 0.07, float(q[1]) / n - 0.01), 0.015 if lod == 0 else 0.0, 63, b)


## Revakın sığ arka duvarı (arkası yan sokağa bakan dar yerde): 3 m × 5,3 m × 0,5; üstü harpuştalı
static func _dar_duvar(o: Orgu, lod: int) -> void:
	o.kir = 0.24
	var acik := func(x: float, y: float) -> bool: return absf(x - 1.5) > 1.02 or y > 3.0 or y < 0.9
	o.duvar(Vector3(0, -0.9, -0.28), Vector3.RIGHT, 3.0, 6.2, 0.44, "almasik", Callable(), lod, 2, {"uc_kapali": true, "ust_kapali": true})
	o.duvar(Vector3(0, 3.4, -0.28), Vector3.RIGHT, 3.0, 1.9, 0.44, "almasik", acik, lod, 1, {"uc_kapali": true, "ust_kapali": true})
	for s: float in [0.0, 1.0]:
		o.duvar(Vector3(0.1 if s == 0.0 else 2.9, -0.9, -0.06 if s == 1.0 else -0.50), Vector3.FORWARD if s == 1.0 else Vector3.BACK, 0.44, 6.2, 0.2, "almasik", Callable(), lod, 1, {"uc_kapali": true, "ust_kapali": true, "birim": 0.22})
	o.mal(KIREC_ACIK)
	for i in (4 if lod == 0 else 1):
		var b := 0.75 if lod == 0 else 3.0
		o.blok(Vector3((i + 0.5) * b, 5.38, -0.28), Vector3(b - 0.012, 0.16, 0.62), 0.035 if lod == 0 else 0.0)


## Dilim levhasının iri plağı (kitin 5 × 2,5 m modülü): yüzeyin 2 cm üstüne, eğimine yatırılır; derzde alttaki zemin görünür
static func _plak(kit: Array, r: RandomNumberGenerator) -> void:
	for e: Array in [[EKSEN, 0], [EKSEN_G, 1]]:
		var ek: Array = e[0]
		for s in ek.size() - 1:
			var a: Vector2 = ek[s]
			var b: Vector2 = ek[s + 1]
			var u := (b - a).normalized()
			var yn := Vector2(-u.y, u.x)
			var n := int(a.distance_to(b) / 5.0)
			for i in n:
				for j in range(-3, 3):
					var c := a + u * (i * 5.0) + yn * (j * 2.5 + 1.25)
					var m := c + u * 2.5
					# sokak döşemesini semt_yol.gd serer; burada yalnız zeminin üstünde kalan dilim levhası döşenir
					var ust := 0.0                      # levhanın zeminden en yüksek kaldığı yer: tek köşesi bile kalıyorsa taş döşenir
					for q: Vector2 in [Vector2.ZERO, Vector2(-2.4, -1.2), Vector2(2.4, -1.2), Vector2(2.4, 1.2), Vector2(-2.4, 1.2)]:
						var w := m + u * q.x + yn * q.y
						ust = maxf(ust, yuzey(w.x, w.y) - zy(w.x, w.y))
					if ust < 0.02 or not _yolda(m, u, yn):
						continue
					var orta: bool = e[1] == 1 or m.x < -575.0
					var kr := r.randf() < (0.62 if orta else 0.06)
					if orta and (absi(j * 2 + 1) >= 5) and r.randf() < 0.55:
						continue                                   # kenarı toprak
					var ad := ("yol_mese25_kr1" if (i + j) % 2 else "yol_mese25_kr2") if kr else ("yol_mese25_a" if (i + j) % 2 else "yol_mese25_c")
					var don: bool = (i / 2 + j) % 2 != 0
					plak_koy(kit, ad, c + u * 5.0 if don else c, -u if don else u, r.randf_range(0.35, 0.65))


static func _yolda(m: Vector2, u: Vector2, yn: Vector2) -> bool:
	var sk := IstSehir.sokak
	if sk == null:
		return false
	for id: String in ["mese_0_0", "mese_3_0", "konstantin", "tauri", "amastrianon", "kapitolion"]:
		var q := eser_xf(id).affine_inverse() * Vector3(m.x, eser_xf(id).origin.y, m.y)
		var ic := false
		match id:
			"mese_0_0", "mese_3_0": ic = absf(q.x) > 4.3 and absf(q.x) < 9.0 and absf(q.z) < DILIM[id]["n"] * GOZ * 0.5 + 0.6
			"konstantin": ic = Vector2(q.x / 46.5, q.z / 32.7).length() < 1.0
			"tauri": ic = absf(q.x) < 37.5 and absf(q.z) < 28.5
			"amastrianon": ic = absf(q.x) < 21.5 and absf(q.z) < 19.0
			"kapitolion": ic = absf(q.x) < 16.5 and absf(q.z) < 24.5
		if ic:
			return false
	for p: Vector2 in [m, m + u * 1.8 + yn * 0.9, m - u * 1.8 + yn * 0.9, m + u * 1.8 - yn * 0.9, m - u * 1.8 - yn * 0.9]:
		var c := sk.cell(p.x, p.y)
		if c != 1 and c != 5:
			return false
	return true


## Yürünen yüzeyin görünen yüksekliği: zemin ya da dilimin yol levhası (üst 0,1), hangisi yukarıdaysa
static func yuzey(x: float, z: float) -> float:
	var y := zy(x, z)
	for id: String in DILIM:
		var X := eser_xf(id)
		var q := X.affine_inverse() * Vector3(x, X.origin.y, z)
		if absf(q.x) < 5.1 and absf(q.z) < DILIM[id]["n"] * GOZ * 0.5:
			y = maxf(y, X.origin.y + 0.085)
	return y


## Döşeme modülü: kök sol uç ortası, u boyunca 5 m; dört köşesinden düzlem geçirilir
static func plak_koy(kit: Array, ad: String, c: Vector2, u: Vector2, ton: float, dy := 0.022, boy := 5.0) -> void:
	var yn := Vector2(-u.y, u.x)
	var m := c + u * boy * 0.5
	var y0 := yuzey(c.x, c.y)
	var y1 := yuzey(c.x + u.x * boy, c.y + u.y * boy)
	var z0 := yuzey(m.x - yn.x * 1.2, m.y - yn.y * 1.2)
	var z1 := yuzey(m.x + yn.x * 1.2, m.y + yn.y * 1.2)
	var X := Vector3(u.x, (y1 - y0) / boy, u.y).normalized()
	var Z := Vector3(yn.x, (z1 - z0) / 2.4, yn.y)
	Z = (Z - X * Z.dot(X)).normalized()
	var Y := Z.cross(X)
	var taban := (y0 + y1) * 0.5 - (y1 - y0) * 0.5
	var kalk := 0.0                      # zeminin kırıldığı yerde toprak taşın üstüne çıkmasın: modül o kadar kalkar (en çok 12 cm)
	for i in 5:
		for j in 5:
			var a := boy * (0.04 + 0.23 * i)
			var b := -1.2 + 0.6 * j
			var w := c + u * a + yn * b
			kalk = maxf(kalk, yuzey(w.x, w.y) - (taban + (y1 - y0) * a / boy + (z1 - z0) * b / 2.4))
	kit.append([ad, Transform3D(Basis(X, Y, Z), Vector3(c.x, taban + minf(kalk, 0.12) + dy, c.y)), 0, ton])
