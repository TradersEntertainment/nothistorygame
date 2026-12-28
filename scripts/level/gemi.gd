extends RefCounted
## ASCI 44 — gemi ustası. Oyundaki bütün tekneler (LowPoly.hull) beş köşeli kesitlerden, birkaç düz üçgenle örülüyordu: karina
## bıçak gibi, boya kuşağı testere dişi, içi boş, kıçı açık. Burada aynı kesit listesinden kaplama tahtalı, yuvarlak karinalı,
## omurgalı, küpeşteli, içinde kaburgaları görünen gövde çıkar. Ayrıca güverte tahtası, yelken, sarılı yelken, çarmıh, pavez.
## Kesit: {z, w (yarı gnllik), top, bottom}. class_name YOK: preload kullan.

const Mutfak := preload("res://scripts/level/mutfak.gd")


class Ag:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var i := PackedInt32Array()

	func dort(a: Vector3, b: Vector3, d: Vector3, e: Vector3, nn: Vector3, renk: Color, uv := Vector2.ONE) -> void:
		var k := v.size()
		v.append_array([a, b, d, e])
		n.append_array([nn, nn, nn, nn])
		c.append_array([renk, renk, renk, renk])
		u.append_array([Vector2(0, 0), Vector2(uv.x, 0), Vector2(uv.x, uv.y), Vector2(0, uv.y)])
		if (d - a).cross(b - a).dot(nn) >= 0.0:      # Godot ön yüzü saat yönü
			i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
		else:
			i.append_array([k, k + 2, k + 1, k, k + 3, k + 2])

	## Izgara: satır satır eklenmiş tepelerin (ilk, satır, sütun) yüzleri; ters: sarım yönü
	func izgara(ilk: int, satir: int, sutun: int, ters: bool, atla := 1) -> void:
		for r in range(0, satir - 1, atla):
			for s in sutun - 1:
				var p := ilk + r * sutun + s
				if ters:
					i.append_array([p, p + sutun, p + 1, p + 1, p + sutun, p + sutun + 1])
				else:
					i.append_array([p, p + 1, p + sutun, p + 1, p + sutun + 1, p + sutun])

	func bitir() -> ArrayMesh:
		var ar: Array = []
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX] = v
		ar[Mesh.ARRAY_NORMAL] = n
		ar[Mesh.ARRAY_COLOR] = c
		ar[Mesh.ARRAY_TEX_UV] = u
		ar[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		return m


## z'deki kesit: [yarı gnllik, üst, alt]; durakların arası yumuşak, ama hiçbir yerde düz ara değerin içine girmez
## (güverteler ve küpeşteler eski düz gövdeye göre yerleştirilmişti)
static func kesit_al(ks: Array, z: float) -> Vector3:
	var n := ks.size()
	if z <= float(ks[0]["z"]):
		return Vector3(ks[0]["w"], ks[0]["top"], ks[0]["bottom"])
	if z >= float(ks[n - 1]["z"]):
		return Vector3(ks[n - 1]["w"], ks[n - 1]["top"], ks[n - 1]["bottom"])
	var k := 0
	while k < n - 2 and z > float(ks[k + 1]["z"]):
		k += 1
	var a: Dictionary = ks[k]
	var b: Dictionary = ks[k + 1]
	var L := float(b["z"]) - float(a["z"])
	var t := (z - float(a["z"])) / L
	var o := Vector3.ZERO
	var ad := ["w", "top", "bottom"]
	for e in 3:
		var p1: float = a[ad[e]]
		var p2: float = b[ad[e]]
		var d := (p2 - p1) / L
		var d0: float = (p1 - float(ks[k - 1][ad[e]])) / (float(a["z"]) - float(ks[k - 1]["z"])) if k > 0 else d * 1.6
		var d1: float = (float(ks[k + 2][ad[e]]) - p2) / (float(ks[k + 2]["z"]) - float(b["z"])) if k < n - 2 else d * 1.6
		var m1 := (d0 + d) * 0.5 if k > 0 else d0
		var m2 := (d1 + d) * 0.5 if k < n - 2 else d1
		if k > 0 and d0 * d <= 0.0:
			m1 = 0.0
		if k < n - 2 and d1 * d <= 0.0:
			m2 = 0.0
		m1 = clampf(m1, -3.0 * absf(d), 3.0 * absf(d))
		m2 = clampf(m2, -3.0 * absf(d), 3.0 * absf(d))
		var t2 := t * t
		var t3 := t2 * t
		var y := (2.0 * t3 - 3.0 * t2 + 1.0) * p1 + (t3 - 2.0 * t2 + t) * L * m1 + (3.0 * t2 - 2.0 * t3) * p2 + (t3 - t2) * L * m2
		var duz := lerpf(p1, p2, t)
		o[e] = maxf(y, duz) if e == 0 else (y if e == 1 else minf(y, duz))
	return o


## Kesitin kabarıklığı: h 0 omurga … 1 küpeşte → yarı gnlliğin oranı
static func _f(h: float) -> float:
	return pow(maxf(1.0 - pow(1.0 - h, 2.2), 0.0), 0.6)


## y yüksekliğinde gövdenin yarı gnlliği (güverteyi gövdeye oturtmak için)
static func en(ks: Array, y: float, z: float) -> float:
	var s := kesit_al(ks, z)
	var h := (y - s.z) / maxf(s.y - s.z, 0.01)
	return 0.0 if h <= 0.0 else s.x * _f(minf(h, 1.0))


static var _bellek := {}


## Teknenin suya giren katısı: kesitlerden kutular, üstü su çizgisinin biraz üstünde (güverte ve borda katısı ayrı kurulur). Güvertesi katı
## gemide gövde boştu: yüzen oyuncu bordanın içinden geçip teknenin içinde geziyordu
static func su_kati(parent: Node3D, ks: Array, ust := 0.7) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = "SuKati"
	b.set_meta("no_climb", true)
	var z0 := float(ks[0]["z"])
	var z1 := float(ks[ks.size() - 1]["z"])
	var n := maxi(3, int(ceilf((z1 - z0) / 2.6)))
	for i in n:
		var a := lerpf(z0, z1, float(i) / n)
		var c := lerpf(z0, z1, float(i + 1) / n)
		var o := kesit_al(ks, (a + c) * 0.5)
		if o.z > ust - 0.25 or o.x < 0.15:
			continue
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(en(ks, minf(0.2, ust), (a + c) * 0.5) * 1.9, ust - o.z, c - a)
		cs.shape = bs
		cs.position = Vector3(0, (ust + o.z) * 0.5, (a + c) * 0.5)
		b.add_child(cs)
	parent.add_child(b)
	return b


## LowPoly.hull'ın yerine geçer. bant_y: gövde ortasında boya kuşağının başladığı yükseklik (kuşak güverte eğrisini izler)
static func govde(ks: Array, renk: Color, bant: Color, bant_y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.material_override = Mutfak.damar_mat()
	var key := "%s|%s|%s|%s" % [ks, renk, bant, bant_y]
	if not _bellek.has(key):
		_bellek[key] = _govde_ag(ks, renk, bant, bant_y)
	mi.mesh = _bellek[key]
	mi.set_meta("birlesik", true)
	mi.set_meta("govde_ks", true)      # donanma.gd su_izi gövdeyi bununla bulur
	return mi


static func _govde_ag(ks: Array, renk: Color, bant: Color, bant_y: float) -> ArrayMesh:
	var ag := Ag.new()
	var rn := RandomNumberGenerator.new()
	rn.seed = hash(str(ks))
	var z0: float = ks[0]["z"]
	var z1: float = ks[ks.size() - 1]["z"]
	var L := z1 - z0
	var M := clampi(roundi(L / 0.45), 12, 46)
	# Orta kesit: gnlliğin en çok olduğu yer
	var zo := z0
	var wo := 0.0
	for j in 21:
		var zz := lerpf(z0, z1, j / 20.0)
		var w0 := kesit_al(ks, zz).x
		if w0 > wo:
			wo = w0
			zo = zz
	var o := kesit_al(ks, zo)
	var yuk := o.y - o.z
	# Tahta sıraları: orta kesitin çevresinde eşit en
	var cev: Array = [0.0]
	for k in 40:
		var h0 := k / 40.0
		var h1 := (k + 1) / 40.0
		cev.append(float(cev[k]) + Vector2((_f(h1) - _f(h0)) * o.x, (h1 - h0) * yuk).length())
	var tum: float = cev[40]
	var sira := clampi(roundi(tum / 0.27), 5, 15)
	var hs: Array = []
	for r in sira + 1:
		var hedef := tum * r / sira
		var k := 0
		while k < 39 and float(cev[k + 1]) < hedef:
			k += 1
		hs.append((k + clampf((hedef - float(cev[k])) / maxf(float(cev[k + 1]) - float(cev[k]), 1e-5), 0.0, 1.0)) / 40.0)
	var hb := clampf((bant_y - o.z) / yuk, 0.0, 2.0)      # kuşak yüksekliği: en yakın tahta sırasına oturur
	var bs := sira
	for r in sira + 1:
		if absf(float(hs[r]) - hb) < absf(float(hs[bs]) - hb):
			bs = r
	if hb > 1.02:
		bs = sira + 1
	elif bs == sira:
		bs = sira - 1
	var kal := clampf(o.x * 0.05, 0.03, 0.1)      # borda kalınlığı
	var bin := clampf(L * 0.0014, 0.006, 0.018)    # tahtanın bir alttakine binmesi
	var S: Array = []
	for j in M + 1:
		S.append(kesit_al(ks, lerpf(z0, z1, float(j) / M)))
	var nokta := func(j: int, h: float, s: float) -> Vector3:
		var q: Vector3 = S[j]
		return Vector3(s * q.x * _f(h), lerpf(q.z, q.y, h), lerpf(z0, z1, float(j) / M))
	var yon := func(j: int, h: float, s: float) -> Vector3:
		var a := clampf(h, 0.03, 0.97)
		var dh: Vector3 = (nokta.call(j, a + 0.03, s) as Vector3) - (nokta.call(j, a - 0.03, s) as Vector3)
		var dz: Vector3 = (nokta.call(mini(j + 1, M), a, s) as Vector3) - (nokta.call(maxi(j - 1, 0), a, s) as Vector3)
		var nn := dz.cross(dh).normalized()
		return nn if nn.x * s > 0.0 or (absf(nn.x) < 0.02 and nn.y < 0.0) else -nn
	var ton: Array = []
	for r in sira:
		var ana := bant if r >= bs else renk
		ton.append(ana.lightened(rn.randf_range(0.02, 0.13)).darkened(rn.randf_range(0.0, 0.12)))
	var ic := renk.lerp(Color("8a6844"), 0.55)
	for s: float in [-1.0, 1.0]:
		for r in sira:
			var h0: float = hs[r]
			var h1: float = hs[r + 1]
			var d := (h1 - h0) * 0.1
			var ilk := ag.v.size()
			var kay := rn.randf()
			for satir in 3:
				var h: float = [h0, h0 + d, h1][satir]
				for j in M + 1:
					var nn: Vector3 = yon.call(j, h, s)
					# Üstteki tahtanın alt ucu alttakinin arkasına iner: derzden kayığın içi ve deniz iğne iğne parlıyordu (33o)
					var p: Vector3 = nokta.call(j, h, s) if satir > 0 or r == 0 else (nokta.call(j, h - d * 0.6, s) as Vector3) - nn * bin * 0.35
					var leke := 0.05 * sin(p.z * 1.9 + r * 2.4) + 0.04 * sin(p.z * 4.7 + r)
					var cc: Color = ton[r]
					cc = cc.darkened(0.55) if satir == 0 else cc.darkened(clampf(leke + (0.1 if satir == 2 else 0.0), 0.0, 1.0))
					if h < 0.45:
						cc = cc.darkened(0.12 * (0.45 - h) / 0.45)
					ag.v.append(p + nn * [0.0, bin, bin * 0.25][satir])
					ag.n.append(nn)
					ag.c.append(cc)
					ag.u.append(Vector2(kay + (h - h0) / maxf(h1 - h0, 0.001) * 0.35, p.z / 1.3 + kay * 3.0))
			ag.izgara(ilk, 3, M + 1, s < 0.0)
		# İç yüz: boyasız tahta
		var ii := ag.v.size()
		var icr := sira + 1
		for r in icr:
			var h := maxf(float(hs[r]), 0.02)
			for j in M + 1:
				var nn: Vector3 = yon.call(j, h, s)
				var p: Vector3 = nokta.call(j, h, s)
				var q: Vector3 = p - nn * kal
				if q.x * s < 0.0:
					q.x = 0.0
				ag.v.append(q)
				ag.n.append(-nn)
				ag.c.append(ic.darkened(0.12 * (r % 3) + 0.15 * (1.0 - h)))
				ag.u.append(Vector2(r * 0.35, p.z / 1.3 + r * 0.7))
		ag.izgara(ii, icr, M + 1, s > 0.0)
	# Kaburgalar
	var kb := maxi(3, roundi(L / clampf(L * 0.075, 0.42, 0.95)))
	var kw := clampf(o.x * 0.035, 0.022, 0.05)
	for k in range(1, kb):
		var j := clampi(roundi(float(k) / kb * M), 1, M - 1)
		if (S[j] as Vector3).x < 0.22:
			continue
		for s: float in [-1.0, 1.0]:
			var on := Vector3.ZERO
			var onn := Vector3.ZERO
			for r in 8:
				var h := 0.05 + 0.93 * r / 7.0
				var nn: Vector3 = yon.call(j, h, s)
				var p: Vector3 = (nokta.call(j, h, s) as Vector3) - nn * kal
				var q := p - nn * kw * 1.5
				if r > 0:
					var b := Vector3(0, 0, kw)
					var cc := ic.darkened(0.2 + 0.05 * (k % 3))
					ag.dort(onn - b, onn + b, q + b, q - b, -nn, cc, Vector2(0.2, 0.2))
					ag.dort(on + b, onn + b, q + b, p + b, Vector3.BACK, cc.darkened(0.1), Vector2(0.1, 0.2))
					ag.dort(on - b, onn - b, q - b, p - b, Vector3.FORWARD, cc.darkened(0.1), Vector2(0.1, 0.2))
				on = p
				onn = q
	# Küpeşte ve (büyük gemide) kuşak kirişleri
	var gk := clampf(o.x * 0.05, 0.03, 0.085)
	var kup := renk.lerp(Color("7a5a38"), 0.4)
	var seritler: Array = [[1.0, gk * 0.7, -kal - gk * 0.8, gk * 1.5, kup]]
	if L > 8.0:
		if bs <= sira:
			seritler.append([float(hs[bs]) + 0.01, gk * 1.3, 0.0, gk * 1.5, renk.darkened(0.25)])
		if bs > 3:
			seritler.append([float(hs[bs - 2]), gk, 0.0, gk * 1.3, renk.darkened(0.3)])
	for sr: Array in seritler:
		for s: float in [-1.0, 1.0]:
			var a0: Array = []
			for j in M + 1:
				var h: float = sr[0]
				var nn: Vector3 = yon.call(j, h, s)
				nn = Vector3(nn.x, 0, nn.z).normalized()
				var p: Vector3 = nokta.call(j, h, s)
				var di := p + nn * float(sr[1])
				var ici := p + nn * float(sr[2])
				if ici.x * s < 0.0:
					ici.x = 0.0
				var y := float(sr[3])
				var alt := -y * 0.35 if h >= 1.0 else -y * 0.5
				var a1 := [ici + Vector3(0, alt, 0), ici + Vector3(0, alt + y, 0), di + Vector3(0, alt + y, 0), di + Vector3(0, alt, 0), nn]
				if j > 0:
					var cc: Color = (sr[4] as Color).darkened(0.06 * ((j / 5) % 3))
					var uz := Vector2(0.12, L / M / 1.3)
					ag.dort(a0[3], a0[2], a1[2], a1[3], nn, cc, uz)
					ag.dort(a0[1], a0[2], a1[2], a1[1], Vector3.UP, cc.lightened(0.08), uz)
					ag.dort(a0[0], a0[3], a1[3], a1[0], Vector3.DOWN, cc.darkened(0.3), uz)
					if h >= 1.0:
						ag.dort(a0[0], a0[1], a1[1], a1[0], -nn, cc.darkened(0.12), uz)
				a0 = a1
	# Uçlar: dar uçta bodoslama, gnl uçta ayna kıç
	var yol: Array = []
	var bw := clampf(L * 0.009, 0.035, 0.12)
	for uc in 2:
		var j := 0 if uc == 0 else M
		var q: Vector3 = S[j]
		var yz := -1.0 if uc == 0 else 1.0
		var zz := z0 if uc == 0 else z1
		var parca: Array = []
		for r in 7:
			var h := 1.0 - r / 6.0
			parca.append(Vector3(0, lerpf(q.z, q.y, h) + (bw * 1.6 if r == 0 else 0.0), zz + yz * bw * (0.4 + 0.5 * (1.0 - h) * h)))
		if q.x > 0.3:
			for r in sira:
				var h0: float = hs[r]
				var h1: float = hs[r + 1]
				var y0 := lerpf(q.z, q.y, h0)
				var y1 := lerpf(q.z, q.y, h1)
				var x0 := q.x * _f(h0)
				var x1 := q.x * _f(h1)
				var cc: Color = (ton[r] as Color)
				for yuz: float in [1.0, -1.0]:
					var zk := zz + (0.0 if yuz > 0.0 else -yz * kal)
					ag.dort(Vector3(-x0, y0 + 0.012, zk), Vector3(x0, y0 + 0.012, zk), Vector3(x1, y1, zk), Vector3(-x1, y1, zk), Vector3(0, 0, yz * yuz), cc if yuz > 0.0 else ic, Vector2(0.3, 1.2))
				ag.dort(Vector3(-x0, y0, zz + yz * 0.002), Vector3(x0, y0, zz + yz * 0.002), Vector3(x0, y0 + 0.014, zz + yz * 0.002), Vector3(-x0, y0 + 0.014, zz + yz * 0.002), Vector3(0, 0, yz), cc.darkened(0.5), Vector2(0.02, 1.2))
				# Derzin içi de kapalı: kayığın içinden kıç tahtalarının arasından deniz görünüyordu (19o)
				var zi := zz - yz * (kal + 0.002)
				ag.dort(Vector3(-x0, y0, zi), Vector3(x0, y0, zi), Vector3(x0, y0 + 0.014, zi), Vector3(-x0, y0 + 0.014, zi), Vector3(0, 0, -yz), ic.darkened(0.55), Vector2(0.1, 0.02))
			ag.dort(Vector3(-q.x - gk * 0.7, q.y + gk, zz + yz * gk), Vector3(q.x + gk * 0.7, q.y + gk, zz + yz * gk), Vector3(q.x + gk * 0.7, q.y + gk, zz - yz * (kal + gk)), Vector3(-q.x - gk * 0.7, q.y + gk, zz - yz * (kal + gk)), Vector3.UP, kup, Vector2(1.0, 0.1))
			ag.dort(Vector3(-q.x - gk * 0.7, q.y + gk, zz + yz * gk), Vector3(q.x + gk * 0.7, q.y + gk, zz + yz * gk), Vector3(q.x + gk * 0.7, q.y - gk * 0.6, zz + yz * gk), Vector3(-q.x - gk * 0.7, q.y - gk * 0.6, zz + yz * gk), Vector3(0, 0, yz), kup.darkened(0.08), Vector2(1.0, 0.1))
			var zk2 := zz - yz * (kal + gk)
			ag.dort(Vector3(-q.x, q.y + gk, zk2), Vector3(q.x, q.y + gk, zk2), Vector3(q.x, q.y - gk * 0.6, zk2), Vector3(-q.x, q.y - gk * 0.6, zk2), Vector3(0, 0, -yz), kup.darkened(0.12), Vector2(1.0, 0.1))
		if uc == 1:
			parca.reverse()
		if uc == 0:
			yol.append_array(parca)
			for jj in range(1, M):
				var qq: Vector3 = S[jj]
				yol.append(Vector3(0, qq.z - bw * 0.5, lerpf(z0, z1, float(jj) / M)))
		else:
			yol.append_array(parca)
	# Omurga ve bodoslamalar: tek dikdörtgen kesitli kiriş
	var om := renk.darkened(0.28)
	var gnl := maxf(bw, minf(minf((S[0] as Vector3).x, (S[M] as Vector3).x) + 0.02, bw * 1.8))
	var son := yol.size() - 1
	var inc := func(k: int) -> float: return lerpf(0.42, 1.0, smoothstep(0.0, 4.0, float(mini(k, son - k))))
	for k in yol.size() - 1:
		var a: Vector3 = yol[k]
		var b: Vector3 = yol[k + 1]
		var t := (b - a).normalized()
		var dis := t.cross(Vector3.RIGHT)      # gövdenin dışına
		if t.length_squared() < 0.5:
			continue
		# Uca doğru incelir (baştan bakınca pruvanın ucunda siyah kutu gibi duruyordu)
		var xa := Vector3(gnl * inc.call(k), 0, 0)
		var x := Vector3(gnl * inc.call(k + 1), 0, 0)
		var dd := dis * bw
		var uz := Vector2(0.15, a.distance_to(b) / 1.3)
		ag.dort(a - xa + dd, a + xa + dd, b + x + dd, b - x + dd, dis, om, uz)
		ag.dort(a - xa - dd, a + xa - dd, b + x - dd, b - x - dd, -dis, om, uz)
		ag.dort(a + xa - dd, a + xa + dd, b + x + dd, b + x - dd, Vector3.RIGHT, om.lightened(0.05), uz)
		ag.dort(a - xa - dd, a - xa + dd, b - x + dd, b - x - dd, Vector3.LEFT, om.lightened(0.05), uz)
	for tepe in 2:
		# Başlık: pahlı, yuvarlatılmış uç
		var p: Vector3 = yol[0] if tepe == 0 else yol[yol.size() - 1]
		var hx: float = gnl * inc.call(0)
		var alt := [hx, bw]
		for kat: Array in [[1.22, 1.16, 0.0], [1.22, 1.16, 0.55], [0.8, 0.78, 1.05], [0.0, 0.0, 1.2]]:
			var ust := [hx * float(kat[0]), bw * float(kat[1])]
			var y0 := float(alt[2]) if alt.size() > 2 else 0.0
			var y1 := float(kat[2]) * bw
			for f in 4:
				var kose := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
				var c0: Vector2 = kose[f]
				var c1: Vector2 = kose[(f + 1) % 4]
				var nn := Vector3((c0.x + c1.x) * 0.5, 0.35 if y1 > y0 and float(ust[0]) < float(alt[0]) else 0.0, (c0.y + c1.y) * 0.5).normalized()
				ag.dort(p + Vector3(c0.x * alt[0], y0, c0.y * alt[1]), p + Vector3(c1.x * alt[0], y0, c1.y * alt[1]),
					p + Vector3(c1.x * ust[0], y1, c1.y * ust[1]), p + Vector3(c0.x * ust[0], y1, c0.y * ust[1]), nn, om.lightened(0.1), Vector2(0.1, 0.06))
			alt = [ust[0], ust[1], y1]
	return ag.bitir()


## Güverte tahtaları: gövdenin y'deki gnlliğine göre kırpılmış, boyları şaşırtmalı kalaslar (çarpışması çağıranın).
static func guverte(parent: Node3D, ks: Array, y: float, z0: float, z1: float, renk := Color("9a7a54"), pay := 0.12, tohum := 1) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 900 + tohum
	var gen := 0.0
	for j in 21:
		gen = maxf(gen, en(ks, y, lerpf(z0, z1, j / 20.0)))
	var pw := 0.24
	var n := int(ceil(gen / pw))
	var l: Array = []
	for k in range(-n, n + 1):
		var x := k * pw
		var a := INF
		var b := -INF
		var zz := z0
		while zz <= z1 + 0.001:
			if en(ks, y, zz) - pay >= absf(x) + pw * 0.3:
				a = minf(a, zz)
				b = maxf(b, zz)
			zz += 0.1
		if b - a < 0.3:
			continue
		var p := a
		var ilk := true
		while p < b - 0.02:
			var boy := rn.randf_range(3.2, 5.4) * (0.55 if ilk and k % 2 == 0 else 1.0)
			ilk = false
			if b - p - boy < 0.9:
				boy = b - p
			l.append([Vector3(pw * 0.975, 0.06, boy - 0.012), Vector3(x, y - 0.03 + rn.randf_range(-0.003, 0.003), p + boy * 0.5), renk.darkened(rn.randf_range(0.0, 0.17)), Vector3.ZERO])
			p += boy
	if not l.is_empty():
		Mutfak.kalaslar(parent, l)


## Seren yelkeni: kökü ortada, w × h, karnı +z'ye 0,45 m (çağıran z ölçeğiyle şişirir). hac: kırmızı haç
static func yelken(parent: Node3D, w: float, h: float, hac: Color, bez := Color("ded2b4"), tohum := 1) -> MeshInstance3D:
	var ag := Ag.new()
	var us: Array = []
	var kh := 0.085      # haçın yarı kalınlığı (gnlliğe oran)
	for k in 9:
		us.append(lerpf(-0.5, -kh, k / 8.0))
	for k in 3:
		us.append(lerpf(-kh, kh, k / 2.0))
	for k in 9:
		us.append(lerpf(kh, 0.5, k / 8.0))
	var hy := kh * w / h
	var hm := 0.42      # haçın kolu biraz yukarıda
	var vs: Array = []
	for k in 6:
		vs.append(lerpf(0.0, hm - hy, k / 5.0))
	for k in 3:
		vs.append(lerpf(hm - hy, hm + hy, k / 2.0))
	for k in 8:
		vs.append(lerpf(hm + hy, 1.0, k / 7.0))
	var P := func(u: float, v: float) -> Vector3:
		var kr := 1.0 - pow(absf(u) * 2.0, 2.4) * 0.82
		var z := 0.45 * kr * (0.06 + 0.94 * pow(sin(clampf(v * 0.78 + 0.04, 0.0, 1.0) * PI * 0.86), 0.8))
		z += 0.018 * sin(u * 31.0 + tohum) * (1.0 - v) * kr      # serene bağlandığı yerlerde büzgü
		var y := h * (0.5 - v) + h * 0.085 * (1.0 - 4.0 * u * u) * v * v
		var x := u * w * (0.94 + 0.08 * v - 0.05 * sin(v * PI))
		return Vector3(x, y, z)
	# Renk sert ayrılsın diye her göz kendi tepeleriyle
	for r in vs.size() - 1:
		for s in us.size() - 1:
			var u0: float = us[s]
			var u1: float = us[s + 1]
			var v0: float = vs[r]
			var v1: float = vs[r + 1]
			var um := (u0 + u1) * 0.5
			var vm := (v0 + v1) * 0.5
			var kirmizi := absf(um) < kh or absf(vm - hm) < hy
			var kk := ag.v.size()
			for uv: Vector2 in [Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)]:
				var a: Vector3 = P.call(uv.x, uv.y)
				var du: Vector3 = (P.call(uv.x + 0.02, uv.y) as Vector3) - (P.call(uv.x - 0.02, uv.y) as Vector3)
				var dv: Vector3 = (P.call(uv.x, uv.y + 0.02) as Vector3) - (P.call(uv.x, uv.y - 0.02) as Vector3)
				var leke := 0.05 * sin(uv.x * 9.0 + tohum * 2.0) * sin(uv.y * 7.0 + tohum) + 0.1 * pow(uv.y, 3.0) * (0.5 + 0.5 * sin(uv.x * 13.0))
				var cc := (hac if kirmizi else bez).darkened(clampf(0.03 + leke, 0.0, 0.3))
				if absf(uv.x) > 0.49 or uv.y > 0.99 or uv.y < 0.01:
					cc = cc.darkened(0.25)      # halatlı kenar
				ag.v.append(a)
				ag.n.append(dv.cross(du).normalized())
				ag.c.append(cc)
				ag.u.append(Vector2(uv.x * w / 0.9, uv.y * h / 0.9))
			ag.i.append_array([kk, kk + 1, kk + 2, kk, kk + 2, kk + 3])
	return _koy(parent, ag, Mutfak.bez_mat(), "Yelken")


## Latin yelken: a→b seren, c alt köşe (ıskota); karin: şişme yönü ve boyu
static func latin(parent: Node3D, a: Vector3, b: Vector3, c: Vector3, karin: Vector3, bez := Color("ded2b4")) -> MeshInstance3D:
	var ag := Ag.new()
	var N := 12
	var P := func(s: float, t: float) -> Vector3:
		var p := a.lerp(b.lerp(c, t), s)
		return p + karin * (sin(s * PI) * 0.75 + 0.25 * s) * sin(clampf(t, 0.0, 1.0) * PI * 0.8 + 0.1)
	for r in N + 1:
		for s in N + 1:
			var u := maxf(float(s) / N, 0.001)
			var v := float(r) / N
			var du: Vector3 = (P.call(u + 0.02, v) as Vector3) - (P.call(u - 0.02, v) as Vector3)
			var dv: Vector3 = (P.call(u, v + 0.02) as Vector3) - (P.call(u, v - 0.02) as Vector3)
			ag.v.append(P.call(u, v))
			ag.n.append(dv.cross(du).normalized())
			ag.c.append(bez.darkened(0.04 + 0.05 * absf(sin(u * 9.0 + v * 4.0)) + (0.22 if r == 0 or r == N or s == N else 0.0)))
			ag.u.append(Vector2(u * a.distance_to(b) / 0.9, u * v * b.distance_to(c) / 0.9))
	ag.izgara(0, N + 1, N + 1, false)
	return _koy(parent, ag, Mutfak.bez_mat(), "Latin")


## Serene sarılı yelken: bohça gibi kabarıp daralan bez, bağları
static func sarili(parent: Node3D, a: Vector3, b: Vector3, r: float, bez := Color("b8a988"), tohum := 1) -> MeshInstance3D:
	var ag := Ag.new()
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.UP).normalized()
	var z := x.cross(y)
	var uz := a.distance_to(b)
	var bag := maxi(3, roundi(uz / 0.6))
	var J := bag * 6
	var SEG := 12
	for j in J + 1:
		var t := float(j) / J
		var bo := absf(sin(t * bag * PI))
		var rr := r * (0.8 + 0.2 * pow(bo, 0.6)) * (0.5 + 0.5 * pow(sin(clampf(t, 0.02, 0.98) * PI), 0.6)) * (1.0 + 0.09 * sin(t * 17.0 + tohum))
		for i in SEG + 1:
			var an := TAU * i / SEG
			var kiv := 1.0 + 0.09 * sin(an * 3.0 + t * 21.0 + tohum) + 0.05 * sin(an * 5.0 - t * 33.0)
			var d := x * cos(an) + z * sin(an)
			ag.v.append(a.lerp(b, t) + d * rr * kiv)
			ag.n.append(d)
			ag.c.append(bez.darkened(0.5 if bo < 0.05 else 0.3 * (0.5 + 0.5 * sin(an * 3.0 + t * 21.0 + tohum + 2.0))))
			ag.u.append(Vector2(float(i) / SEG * 1.2, t * uz / 0.9))
	ag.izgara(0, J + 1, SEG + 1, false)      # ön yüz dışarı (içi çiziliyordu)
	return _koy(parent, ag, Mutfak.bez_mat(false), "SariliYelken")


## Çarmıh: direğin başından bordaya inen halatlar ve ip basamakları; tek ağ. gruplar: [[tepe, [alt noktalar…]], …]
## Halatlar üç kordonlu ip dokusuyla (Stage.rope_material): tahta damarlı düz boruydu, yakından bambu merdiven gibi duruyordu.
static func carmih(parent: Node3D, gruplar: Array, r := 0.022, renk := Color("6b5940")) -> MeshInstance3D:
	var ag := Ag.new()
	var teg := PackedFloat32Array()
	var ip := func(a: Vector3, b: Vector3, rr: float) -> void:
		var y := (b - a).normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.UP).normalized()
		var z := x.cross(y)
		var ilk := ag.v.size()
		for j in 2:
			for i in 6:
				var an := TAU * i / 5.0
				var d := x * cos(an) + z * sin(an)
				ag.v.append((a if j == 0 else b) + d * rr)
				ag.n.append(d)
				ag.c.append(renk if rr > r * 0.8 else renk.lightened(0.1))
				ag.u.append(Vector2(i / 5.0, j * a.distance_to(b) / (rr * Stage.ROPE_ADIM)))
				var te := z * cos(an) - x * sin(an)
				teg.append_array([te.x, te.y, te.z, 1.0])
		ag.izgara(ilk, 2, 6, false)
	for g: Array in gruplar:
		var tepe: Vector3 = g[0]
		var alt: Array = g[1]
		for p: Vector3 in alt:
			ip.call(p, tepe, r)
		if alt.size() < 2:
			continue
		var boy := tepe.distance_to(alt[0])
		var bas := int(boy * 0.86 / 0.42)
		for k in range(1, bas):
			var t := k * 0.42 / boy
			for m in alt.size() - 1:
				# Basamak ipi iki halata düğümlü, ortasından hafif sarkar (cetvel gibi düz, tahta merdiven basamağıydı)
				var b0 := (alt[m] as Vector3).lerp(tepe, t)
				var b1 := (alt[m + 1] as Vector3).lerp(tepe, t)
				var bo := b0.lerp(b1, 0.5) - Vector3(0, b0.distance_to(b1) * (0.05 + 0.02 * sin(k * 2.3 + m)), 0)
				ip.call(b0, bo, r * 0.5)
				ip.call(bo, b1, r * 0.5)
				var hy := (tepe - (alt[m] as Vector3)).normalized() * r * 1.1
				ip.call(b0 - hy, b0 + hy, r * 1.4)
				if m == alt.size() - 2:
					ip.call(b1 - hy, b1 + hy, r * 1.4)
	var ar: Array = []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = ag.v
	ar[Mesh.ARRAY_NORMAL] = ag.n
	ar[Mesh.ARRAY_TANGENT] = teg
	ar[Mesh.ARRAY_COLOR] = ag.c
	ar[Mesh.ARRAY_TEX_UV] = ag.u
	ar[Mesh.ARRAY_INDEX] = ag.i
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var mi := _koy(parent, Ag.new(), Stage.rope_material(), "Carmih", am)
	return mi


## Küçük geminin direği: direk, eğik seren, latin yelken (açık ya da sarılı), çarmıh, flama. dip: direğin güvertedeki yeri; kıç +z.
## opt: acik (true), carmih (true), bayrak (Color ya da null), hilal (true), alt (yelkenin alt köşesinin güverteden boyu)
static func latin_takim(g: Node3D, ks: Array, dip: Vector3, h: float, opt := {}) -> void:
	var sd := Vector3(0, 0.574, 0.819)
	var mer := dip + Vector3(0.0, h * 0.7, 0.2)
	var a := mer - sd * h * 0.55 + Vector3(0.1, 0, 0)
	var b := mer + sd * h * 0.55 + Vector3(0.1, 0, 0)
	Mutfak.direkler(g, [[dip - Vector3(0, 0.2, 0), dip + Vector3(0, h, 0), 0.03 + h * 0.011, 0.0, null, h > 5.0], [a, b, 0.035 + h * 0.0045]], Color("5f442c"), int(h * 7.0))
	if opt.get("acik", true):
		var c := Vector3(0.1, dip.y + float(opt.get("alt", 2.65)), b.z + 0.02 * h)
		latin(g, a.lerp(b, 0.03) - Vector3(0, 0.05, 0), a.lerp(b, 0.97) - Vector3(0, 0.05, 0), c, Vector3(h * 0.09, 0, 0))
	else:
		sarili(g, a.lerp(b, 0.07) - Vector3(0, 0.02 * h, 0), a.lerp(b, 0.93) - Vector3(0, 0.02 * h, 0), 0.024 * h, Color("b3a583"), int(h))
	if opt.get("carmih", true):
		var car: Array = []
		for sx: float in [-1.0, 1.0]:
			var alt: Array = []
			for k in 3:
				var z := dip.z + 0.15 + k * h * 0.055
				alt.append(Vector3(sx * (kesit_al(ks, z).x + 0.05), kesit_al(ks, z).y + 0.03, z))
			car.append([dip + Vector3(0, h * 0.9, 0), alt])
		carmih(g, car, 0.016)
	if opt.get("bayrak") != null:
		preload("res://scripts/world/ist/kumas.gd").bayrak(g, dip + Vector3(0, h + 0.02, 0), Vector3.BACK, 1.35, 0.85, opt["bayrak"], [], 8, "Sancak", 0.0, opt.get("hilal", true))


## Bordadan suya uzanan boş kürekler, tek ağ. l: [[iç uç, pala ucu], …]
static func kurekler(parent: Node3D, l: Array, r := 0.035, renk := Color("8a6c48")) -> MeshInstance3D:
	var ag := Ag.new()
	for n in l.size():
		var a: Vector3 = l[n][0]
		var b: Vector3 = l[n][1]
		var y := (b - a).normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.UP).normalized()
		var z := x.cross(y)
		var cc := renk.darkened(0.05 * (n % 4))
		var ilk := ag.v.size()
		for j in 2:
			for i in 7:
				var an := TAU * i / 6.0
				var dd := x * cos(an) + z * sin(an)
				ag.v.append((a if j == 0 else b - y * 0.5) + dd * r * (1.0 if j == 0 else 0.75))
				ag.n.append(dd)
				ag.c.append(cc)
				ag.u.append(Vector2(i * 0.15, j * a.distance_to(b) / 1.3 + n * 0.3))
		ag.izgara(ilk, 2, 7, false)
		var kn := Vector3(0, 0, 1) if absf(y.z) < 0.5 else Vector3(1, 0, 0)
		var en2 := y.cross(kn).normalized().cross(y).normalized() * 0.09
		var yz := y.cross(en2).normalized()
		for s: float in [-1.0, 1.0]:
			ag.dort(b - y * 0.72 - en2 * 0.35 + yz * s * 0.012, b - y * 0.72 + en2 * 0.35 + yz * s * 0.012, b + en2 + yz * s * 0.008, b - en2 + yz * s * 0.008, yz * s, cc.lightened(0.05), Vector2(0.2, 0.5))
	return _koy(parent, ag, _iki_yuz(), "BosKurekler")


## Kürekçisi olmayan kürekler içeri çekilir: bordanın dibinde üst üste, sapları bir o yana bir bu yana yatar; her istif iki yerinden
## iple bağlı. yer: [[a, b, kaç kürek], …]; a ile b istifin güvertedeki iki ucu
static func kurek_istifi(parent: Node3D, yer: Array, r := 0.04, renk := Color("a98556")) -> void:
	var l: Array = []
	var ag := Ag.new()
	for q: Array in yer:
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		var n: int = q[2]
		if n < 1:
			continue
		var d := (b - a).normalized()
		var yan := d.cross(Vector3.UP).normalized()
		for j in n:
			var o := Vector3.UP * (r + 0.012 + j * r * 2.05) + yan * 0.012 * sin(j * 2.6) + d * 0.09 * sin(j * 1.9 + 0.4)
			l.append([a + o, b + o] if j % 2 == 0 else [b + o, a + o])
		var h := r * 2.05 * n * 0.5
		for t: float in [0.3, 0.66]:
			for tur in 3:
				var once := Vector3.INF
				for m in 13:
					var e := TAU * m / 12.0
					var p := a.lerp(b, t) + d * (tur * 0.024 + 0.012 * m / 12.0) + Vector3.UP * (r * 0.4 + h + (h + 0.014) * cos(e)) + yan * (r * 1.12 + 0.018) * sin(e)
					if once != Vector3.INF:
						preload("res://scripts/level/donanma.gd").silindir(ag, once, p, 0.0105, 0.0105, Color("75654a").darkened(0.08 * tur), 5)
					once = p
	if l.is_empty():
		return
	kurekler(parent, l, r, renk)
	_koy(parent, ag, _iki_yuz(), "KurekBagi")


static var _pavez: Array = []

## Küpeşteye asılan pavez kalkanları (0,56 × 0,95 m, ortası sırtlı; boyalı yüzü +z). xf: [Transform3D, …]; sırayla haçlı ve kırmızı
static func pavezler(parent: Node3D, xf: Array) -> void:
	if _pavez.is_empty():
		for tur in 2:
			var ag := Ag.new()
			var W := 14
			var H := 18
			for r in H + 1:
				for s in W + 1:
					var u := float(s) / W * 2.0 - 1.0
					var v := float(r) / H
					var yg := 0.28 * (1.0 - 0.1 * v) * sqrt(clampf(1.0 - pow(absf(v * 2.0 - 1.0), 9.0) * 0.6, 0.0, 1.0))
					var x := u * yg
					var y := (0.5 - v) * 0.95
					var sirt := exp(-pow(x / 0.045, 2.0))
					var z := 0.045 * sirt * smoothstep(0.0, 0.12, v) - 0.05 * u * u
					var eg := -2.0 * x / 0.002025 * 0.045 * sirt * 0.35 - 0.1 * u / 0.28
					var cc: Color
					if tur == 0:
						cc = Color("a5262b") if absf(x) < 0.05 or absf(y - 0.12) < 0.05 else Color("d8cfb8")
					else:
						cc = Color("d8cfb8") if absf(x) < 0.05 else Color("8a2226")
					cc = cc.darkened(0.06 * absf(sin(u * 7.0 + v * 11.0)))
					if absf(u) > 0.86 or r <= 1 or r >= H - 1:
						cc = Color("4a3526")
					ag.v.append(Vector3(x, y, z))
					ag.n.append(Vector3(-eg, 0, 1).normalized())
					ag.c.append(cc)
					ag.u.append(Vector2(u * 0.3, v * 0.8))
			ag.izgara(0, H + 1, W + 1, false)
			_pavez.append(ag.bitir())
	for tur in 2:
		var l: Array = []
		for k in xf.size():
			if k % 2 == tur:
				l.append(xf[k])
		if l.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _pavez[tur]
		mm.instance_count = l.size()
		for k in l.size():
			mm.set_instance_transform(k, l[k])
		var mi := MultiMeshInstance3D.new()
		mi.name = "Pavez%d" % tur
		mi.multimesh = mm
		mi.material_override = _iki_yuz()
		parent.add_child(mi)


static var _iki: StandardMaterial3D
static func _iki_yuz() -> StandardMaterial3D:
	if _iki == null:
		_iki = Mutfak.damar_mat().duplicate() as StandardMaterial3D
		_iki.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _iki


static func _koy(parent: Node3D, ag: Ag, m: Material, ad: String, hazir: ArrayMesh = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = hazir if hazir else ag.bitir()
	mi.material_override = m
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	mi.set_meta("birlesik", true)
	return mi
