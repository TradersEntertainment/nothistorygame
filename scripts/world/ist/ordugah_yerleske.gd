class_name IstOrdugahYerleske
extends RefCounted
## Eksik yerleşkeler (ORDUGÂH-4, docs/ORDUGAH_1453.md §2.2, §4.5–4.6, §7e-6/7): paşa çadırları (kırmızı/bordo, tuğlu),
## dökümhane ve demirciler, barut çukurları (çadırdan uzak, kapaklı), esir çadırı, tercüman/kâtip çadırı, koyun–manda
## ağılı, kuşatma kulesinin hazırlığı (tarihten önce kereste), lağım ağzı (tarih kapılı); mescit, pazar ve at bağına kişiler.
## Yerel çerçeve: zemin y = 0 (K.gy ile arazi), ön = +z (sura).

const K = preload("res://scripts/world/ist/ordugah_kit.gd")
const B = K.Bld
const Y = preload("res://scripts/world/ist/ordugah_yapi.gd")
const KS = preload("res://scripts/world/ist/ordugah_kisi.gd")
const OB = preload("res://scripts/world/ist/ordugah_oba.gd")


static func _zemin(kisi: Array) -> Array:
	for kk: Array in kisi:
		var p: Vector3 = kk[0]
		p.y = K.gy(p.x, p.z)
		kk[0] = p
	return kisi


## İki nokta arasında yuvarlak sırık
static func _sirik(b: B, p: Vector3, q: Vector3, yc: float, col: Color, segs := 5) -> void:
	var d := q - p
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.y) > 0.9 else Vector3.UP).normalized()
	b.cyl(Transform3D(Basis(x, y, x.cross(y)), (p + q) * 0.5), yc, d.length(), col, segs)


## Gergin örtü: yük(u, v) → yükseklik (u, v 0–1); iki yüzlü, 4 cm kalın kenarlı
static func _ortu(b: B, x0: float, x1: float, z0: float, z1: float, yuk: Callable, col: Color, nu := 6, nv := 5) -> void:
	var g: Array = []
	for j in nv + 1:
		var sat: Array = []
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			sat.append(Vector3(lerpf(x0, x1, u), float(yuk.call(u, v)), lerpf(z0, z1, v)))
		g.append(sat)
	var alt := Vector3(0, -0.035, 0)
	for j in nv:
		for i in nu:
			var a: Vector3 = g[j][i]
			var c: Vector3 = g[j][i + 1]
			var d: Vector3 = g[j + 1][i + 1]
			var e: Vector3 = g[j + 1][i]
			var t := col.darkened(0.07 * absf(sin(i * 2.3 + j * 1.7)))
			b.poly([a, c, d], Vector3.UP, t)
			b.poly([a, d, e], Vector3.UP, t)
			b.poly([a + alt, c + alt, d + alt], Vector3.DOWN, t.darkened(0.3))
			b.poly([a + alt, d + alt, e + alt], Vector3.DOWN, t.darkened(0.3))
	for i in nu:
		b.poly([g[0][i], g[0][i + 1], g[0][i + 1] + alt, g[0][i] + alt], Vector3.FORWARD, col.darkened(0.15))
		b.poly([g[nv][i], g[nv][i + 1], g[nv][i + 1] + alt, g[nv][i] + alt], Vector3.BACK, col.darkened(0.15))
	for j in nv:
		b.poly([g[j][0], g[j + 1][0], g[j + 1][0] + alt, g[j][0] + alt], Vector3.LEFT, col.darkened(0.15))
		b.poly([g[j][nu], g[j + 1][nu], g[j + 1][nu] + alt, g[j][nu] + alt], Vector3.RIGHT, col.darkened(0.15))


## Paşa çadırı: çok direkli bordo/kırmızı çatma (12 × 8), önünde sayebân, tuğ (1–3) ve paşa sancağı, nöbetçiler, kâtip
static func build_pasa(host: Node3D, k: float, lod: int, tohum := 1, tug := 2) -> void:
	var r := K.rr(tohum)
	var c := B.new("plaster")
	var w := B.new("wood")
	var f := B.new()
	c.no_climb = true
	var y0 := K.gy(0, 0)
	# ORDUGÂH-5: kumaş paşa çadırı (üç direkli, sarkık çatı, taraklı kırmızı-altın saçak, sayebânlı, ip-kazık; ordugah_cadir.gd)
	var cm := MeshInstance3D.new()
	cm.mesh = K.tent_lod("pasa", lod)
	cm.material_override = K.mat("")
	cm.transform = Transform3D(Basis().scaled(Vector3(12.0, 1.0, 8.0)), Vector3(0, y0 - 0.1, 0))
	cm.name = "pasa_cadiri"
	if lod > 0:
		cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(cm)
	if lod == 0:
		K.CADIR.carpisma(c, "pasa", cm.transform)          # kapısı açık: içeri girilir
	else:
		c.solid_box(Vector3(0, y0 + 2.4, 0), Vector3(12.2, 4.8, 8.2))
	for i in tug:
		OB._sancak(w, f, Vector3(-5.5 + i * 1.3, y0, 9.5), 6.0, K.KIRMIZI, lod, true)
	OB._sancak(w, f, Vector3(5.5, y0, 9.5), 7.0, OB._sec(r, OB.SANCAK), lod, false)
	c.done(host, "bez")
	w.done(host, "ahsap")
	f.done(host, "flama")
	var kisi := [[Vector3(-1.6, 0, 9.0), 0.0, "nobet"], [Vector3(1.6, 0, 9.0), 0.0, "nobet"], [Vector3(-1.0, 0, 6.0), 0.0, "katip"],
		[Vector3(1.4, 0, 6.4), PI, "sipahi"], [Vector3(2.4, 0, 5.6), -PI * 0.7, "sipahi"], [Vector3(-7.5, 0, 2.0), PI / 2.0, "nobet"]]
	KS.kur(host, _zemin(kisi), lod)


## Dökümhane / demirci / ok yapıcı: açık sundurmalar, ocak, körük, örs; top kalıbı ve kömür yığını; işçiler (çekiç, balta)
static func build_dokumhane(host: Node3D, k: float, lod: int, tohum := 1) -> void:
	var r := K.rr(tohum)
	var w := B.new("wood")
	var t := B.new("rubble")
	var m := B.new("")
	var kisi: Array = []
	var fires: Array = []
	for i in 3:
		var p := Vector3(-9.0 + i * 9.0, K.gy(-9.0 + i * 9.0, 0), 0)
		# is kaplı kıl örtü: önü alçak, direklerin arasında sarkık; her direğin tepesi örtünün o noktasında biter
		var yk := func(u: float, v: float) -> float:
			return p.y + lerpf(3.26, 2.6, v) - 0.16 * sin(PI * clampf((u - 0.06) / 0.88, 0.0, 1.0)) * sin(PI * clampf((v - 0.08) / 0.84, 0.0, 1.0))
		for sx in [-2.8, 2.8]:
			for sz in [-2.0, 2.0]:
				var dy := K.gy(p.x + sx, p.z + sz)
				var ty := float(yk.call((sx + 3.2) / 6.4, (sz + 2.4) / 4.8)) + 0.05
				w.cylp(Vector3(p.x + sx, (dy - 0.15 + ty) * 0.5, p.z + sz), 0.1, ty - dy + 0.15, K.AHSAP2, 6, 0.07)
		_ortu(w, p.x - 3.2, p.x + 3.2, p.z - 2.4, p.z + 2.4, yk, Color("4a3e30"))
		t.box(p + Vector3(-1.2, 0.5, -0.8), Vector3(1.6, 1.0, 1.4), K.TAS.darkened(0.2))                      # ocak
		t.box(p + Vector3(-1.2, 1.02, -0.8), Vector3(0.9, 0.06, 0.8), Color("2a1a10"))
		w.box(p + Vector3(-2.4, 0.6, -0.8), Vector3(0.7, 0.5, 1.0), K.DERI.darkened(0.2))                      # körük
		m.box(p + Vector3(0.8, 0.55, 0.4), Vector3(0.5, 0.3, 0.3), K.DEMIR)                                   # örs
		w.cylp(p + Vector3(0.8, 0.2, 0.4), 0.25, 0.4, K.AHSAP2, 6)
		t.solid_box(p + Vector3(-1.2, 0.5, -0.8), Vector3(1.6, 1.0, 1.4))
		fires.append(Vector2(p.x - 1.2, p.z - 0.8))
		kisi.append([p + Vector3(0.8, 0, 1.2), PI, "bileyen"])
		kisi.append([p + Vector3(-2.6, 0, 0.6), PI * 0.8, "manivela"])
	# top kalıbı (toprak höyük + tahta çember) ve kömür, odun
	t.sph(Vector3(0, K.gy(0, -9.0), -9.0), 2.4, K.TOPRAK2, 8, Vector3(1.6, 0.6, 1.0))
	for i in 5:
		w.cylp(Vector3(-2.4 + i * 1.2, K.gy(0, -9.0) + 0.6, -9.0), 1.25, 0.12, K.AHSAP, 10, -1.0, Vector3(0, 0, 90))
	t.sph(Vector3(10.0, K.gy(10.0, -8.0), -8.0), 1.8, Color("1e1c1a"), 7, Vector3(1.3, 0.5, 1.0))
	for i in 8:
		w.cylp(Vector3(-11.0 + (i % 4) * 0.3, K.gy(-11.0, -8.0) + 0.15 + (i / 4) * 0.28, -8.0), 0.12, 2.2, K.AHSAP_A, 5, -1.0, Vector3(90, 0, 0))
	m.done(host, "demir")
	t.done(host, "ocak")
	w.done(host, "ahsap")
	kisi.append([Vector3(-4.0, 0, -7.2), 0.0, "kazma"])
	kisi.append([Vector3(-11.0, 0, -6.0), PI, "balta"])
	KS.kur(host, _zemin(kisi), lod)
	K.ateslar(host, fires, lod, 1.05, true, 0.35, 0.45)


## Barut çukurları: kazılmış çukur (koyu), içinde kapaklı fıçılar, üstünde ıslak deri örtü; çevresinde nöbet, uzakta su fıçısı
static func build_barutcu(host: Node3D, k: float, lod: int, tohum := 1) -> void:
	var w := B.new("wood")
	var e := B.new("rubble")
	for i in 2:
		var p := Vector3(-4.0 + i * 8.0, 0, 0)
		var y := K.gy(p.x, p.z)
		# çiğnenmiş koyu taban (araziye oturur) ve üç yanında çukurdan çıkan toprağın seti; arkası giriş
		var taban := func(u: float, v: float) -> float:
			return K.gy(p.x + lerpf(-2.7, 2.7, u), p.z + lerpf(-2.1, 1.9, v)) + 0.045
		_ortu(e, p.x - 2.7, p.x + 2.7, p.z - 2.1, p.z + 1.9, taban, Color("3a3024"), 5, 4)
		Y.yamuk(e, p.x, p.z + 2.6, y - 0.25, 1.15, 7.4, 1.6, 6.4, 0.6, K.TOPRAK2, true, 0.0)
		for sd: float in [-1.0, 1.0]:
			Y.yamuk(e, p.x + sd * 3.1, p.z - 0.1, y - 0.25, 1.05, 1.5, 4.2, 0.5, 3.6, K.TOPRAK2.darkened(0.05), true, 0.0)
		for q in 6:
			var fx := p.x - 2.0 + (q % 3) * 1.6
			var fz := p.z - 0.8 + (q / 3) * 1.4
			var fy := K.gy(fx, fz) + 0.02
			w.cylp(Vector3(fx, fy + 0.42, fz), 0.42, 0.84, K.AHSAP, 10)
			w.cylp(Vector3(fx, fy + 0.22, fz), 0.435, 0.06, K.DEMIR, 10)
			w.cylp(Vector3(fx, fy + 0.64, fz), 0.435, 0.06, K.DEMIR, 10)
			w.solid_cyl(Vector3(fx, fy + 0.42, fz), 0.42, 0.84)
		# ıslak deri örtü fıçıların üstüne serili: kenarları aşağı sarkar (5,8 m'lik levha dayanaksız havada duruyordu)
		var dr := func(u: float, v: float) -> float:
			var dx := lerpf(-2.75, 1.95, u)
			var dz := lerpf(-1.5, 1.3, v)
			var dis := maxf(maxf(absf(dx + 0.4) - 1.95, absf(dz + 0.1) - 1.05), 0.0)
			return K.gy(p.x + dx, p.z + dz) + 0.9 - dis * 1.25 - 0.05 * absf(sin(dx * 2.1) * sin(dz * 2.6))
		_ortu(e, p.x - 2.75, p.x + 1.95, p.z - 1.5, p.z + 1.3, dr, K.DERI.darkened(0.25), 12, 8)
	e.done(host, "toprak")
	w.done(host, "fici")
	var kisi := [[Vector3(-8.5, 0, 3.0), 0.0, "nobet"], [Vector3(8.5, 0, -3.0), PI, "nobet"], [Vector3(0.0, 0, 4.2), 0.0, "saka"]]
	KS.kur(host, _zemin(kisi), lod)


## Esir çadırı: kazıklı çit içinde bir çadır, oturan esirler, kapıda nöbetçi
static func build_esir(host: Node3D, k: float, lod: int, tohum := 1) -> void:
	var r := K.rr(tohum)
	var w := B.new("wood")
	var y0 := K.gy(0, 0)
	var n := 28
	# kazıklar ovalin üstünde, sırıklar kazıktan kazığa; kapının (+z) aralığı boş (iki düz sırık ovalin dışında boşlukta
	# duruyor, öndeki kapının ağzını kesiyordu)
	var once := Vector3.INF
	for i in n + 1:
		var a := PI / 2.0 + TAU * (i + 0.0) / n
		if i == 0 or i == n:
			once = Vector3.INF
			continue
		var p := Vector3(cos(a) * 8.0, 0, sin(a) * 6.0)
		p.y = K.gy(p.x, p.z)
		w.cylp(p + Vector3(0, 0.95, 0), 0.08, 2.3, K.AHSAP2, 6, 0.06, Vector3(sin(i * 2.7) * 1.6, 0, cos(i * 1.9) * 1.6))
		if once != Vector3.INF:
			for hh: float in [0.55, 1.05, 1.6]:
				var dd := (p - once).normalized() * 0.14
				_sirik(w, once - dd + Vector3(0, hh + 0.02 * sin(i * 3.1), 0), p + dd + Vector3(0, hh - 0.02 * sin(i * 3.1), 0), 0.035, K.AHSAP)
			var m := (p + once) * 0.5
			w.solid_box(m + Vector3(0, 1.0, 0), Vector3(Vector2(p.x - once.x, p.z - once.z).length() + 0.1, 2.0, 0.16), -rad_to_deg(atan2(p.z - once.z, p.x - once.x)))
		once = p
	w.done(host, "cit")
	var tr: Array = [Transform3D(Basis().scaled(Vector3(2.4, 1.2, 2.4)), Vector3(0, y0 - 0.1, -2.5))]
	K.mm(host, K.tent_lod("koni", lod), tr, [Color("8f8064")], "esir_cadir", "", lod == 0)
	var kisi: Array = []
	for i in 9:
		var p2 := Vector3(-5.0 + (i % 5) * 2.4, 0, 1.0 + (i / 5) * 2.0)
		kisi.append([p2, r.randf_range(-1.0, 1.0), "esir"])
	kisi.append([Vector3(-1.4, 0, 6.9), 0.0, "nobet"])
	kisi.append([Vector3(1.4, 0, 6.9), 0.0, "nobet"])
	KS.kur(host, _zemin(kisi), lod)


## Tercüman/kâtip çadırı: krem çatma, önünde alçak sehpa, yazan kâtipler
static func build_tercuman(host: Node3D, k: float, lod: int, tohum := 1) -> void:
	var c := B.new("plaster")
	var w := B.new("wood")
	var y0 := K.gy(0, 0)
	K.CADIR.ekle(host, "buyuk", Transform3D(Basis().scaled(Vector3(7.0, 1.0, 4.8)), Vector3(0, y0 - 0.08, -1.0)), Color("e4d8b8"), lod, "tercuman_cadiri")
	c.solid_box(Vector3(0, y0 + 1.7, -1.0), Vector3(7.2, 3.4, 4.8))
	c.box(Vector3(0, y0 + 0.03, 2.6), Vector3(4.0, 0.04, 2.4), K.KIRMIZI2.darkened(0.2))
	w.box(Vector3(0, y0 + 0.36, 2.6), Vector3(1.6, 0.05, 0.7), K.AHSAP)          # alçak yazı sehpası: dört ayak, iki kayıt
	for sx: float in [-0.7, 0.7]:
		for sz: float in [-0.27, 0.27]:
			w.box(Vector3(sx, y0 + 0.19, 2.6 + sz), Vector3(0.06, 0.32, 0.06), K.AHSAP2)
		w.box(Vector3(sx, y0 + 0.14, 2.6), Vector3(0.04, 0.04, 0.5), K.AHSAP2)
	c.done(host, "bez")
	w.done(host, "ahsap")
	var kisi := [[Vector3(-0.9, 0, 3.4), PI, "katip"], [Vector3(0.9, 0, 3.4), PI, "katip"], [Vector3(0, 0, 1.6), 0.0, "esir"], [Vector3(2.6, 0, 3.2), PI * 0.8, "nobet"]]
	KS.kur(host, _zemin(kisi), lod)


## Ağıl: çit (çatma dal), içinde koyun sürüsü, manda/öküz, çoban ve köpek
static func build_agil(host: Node3D, k: float, lod: int, tohum := 1) -> void:
	var r := K.rr(tohum)
	var w := B.new("wood")
	var an := B.new("")
	var hay := PackedVector3Array()
	var W := 26.0
	var D := 18.0
	var kose := [Vector2(-W / 2, -D / 2), Vector2(W / 2, -D / 2), Vector2(W / 2, D / 2), Vector2(-W / 2, D / 2)]
	for i in 4:
		var a: Vector2 = kose[i]
		var b: Vector2 = kose[(i + 1) % 4]
		var L := a.distance_to(b)
		var yer: Array = []                    # direklerin kenar boyunca yeri; ön kenarda 2,5 m'lik kapı aralığı
		for q in int(L / 2.0) + 1:
			var t := q * 2.0
			if i != 2 or absf(t - L * 0.5) > 1.6:
				yer.append(t)
		if i == 2:
			yer.append_array([L * 0.5 - 1.25, L * 0.5 + 1.25])
			yer.sort()
		var once := Vector3.INF
		var ot := 0.0
		for t: float in yer:
			var p2 := a.lerp(b, t / L)
			var p := Vector3(p2.x, K.gy(p2.x, p2.y), p2.y)
			var kapi := i == 2 and absf(absf(t - L * 0.5) - 1.25) < 0.01
			w.cylp(p + Vector3(0, 0.7 if kapi else 0.55, 0), 0.085 if kapi else 0.06, 1.7 if kapi else 1.4, K.AHSAP2, 6, 0.05)
			if once != Vector3.INF and not (i == 2 and t - ot > 2.4):
				# sırıklar direkten direğe: eğimi izler
				var dd := (p - once).normalized() * 0.12
				for hh: float in [0.35, 0.7, 1.02]:
					_sirik(w, once - dd + Vector3(0, hh + 0.02 * sin(t * 1.7 + hh), 0), p + dd + Vector3(0, hh, 0), 0.034, K.AHSAP)
				var m := (p + once) * 0.5
				w.solid_box(m + Vector3(0, 0.6, 0), Vector3(t - ot + 0.06, 1.2, 0.14), -rad_to_deg(atan2(b.y - a.y, b.x - a.x)), Vector3(0, 0, rad_to_deg(atan2(p.y - once.y, t - ot))))
			once = p
			ot = t
	# açık duran çit kanadı (dışa, sürü çobanın önünde): iki dikme, üç sırık, bir çapraz
	var mt := Vector3(1.25, 0, D / 2)
	mt.y = K.gy(mt.x, mt.z)
	var uc := mt + Vector3(0.55, 0, 2.25)
	uc.y = K.gy(uc.x, uc.z)
	for hh: float in [0.3, 0.68, 1.05]:
		_sirik(w, mt + Vector3(0.05, hh, 0.1), uc + Vector3(0, hh, 0), 0.032, K.AHSAP)
	_sirik(w, mt + Vector3(0.05, 0.25, 0.12), uc + Vector3(0, 1.08, 0), 0.028, K.AHSAP2)
	_sirik(w, uc + Vector3(0, 0.12, 0), uc + Vector3(0, 1.2, 0), 0.04, K.AHSAP2)
	w.solid_box((mt + uc) * 0.5 + Vector3(0, 0.6, 0), Vector3(2.3, 1.2, 0.12), -rad_to_deg(atan2(uc.z - mt.z, uc.x - mt.x)))
	for i in 34:
		var q := Vector2(r.randf_range(-W / 2 + 1.5, W / 2 - 1.5), r.randf_range(-D / 2 + 1.5, 0.0))
		var y2 := K.gy(q.x, q.y)
		var col := Color("e4dccb").lerp(Color("7a6a56"), r.randf() * r.randf())
		var yw := r.randf() * 360.0
		# CANLI (kalite notu 32): koyun canli_kit'ten (yün hacimli, eklemli duruş); RNG tüketimi aynı
		const CK = preload("res://scripts/world/ist/canli_kit.gd")
		var hs := absi(int(q.x * 17.0 + q.y * 7.0))
		CK.bld_ekle(an, "koyun", Vector3(q.x, y2, q.y), yw, {"renk": col, "poz": ["otla", "dur", "otla", "yat", "otla"][hs % 5], "bas_yaw": float(hs % 5 - 2) * 15.0, "tohum": hs})
		hay.append(Vector3(q.x, y2, q.y))
	for i in 6:
		var q2 := Vector3(-8.0 + i * 3.2, 0, 4.5 + (i % 2) * 1.5)
		q2.y = K.gy(q2.x, q2.z)
		Y._okuz(an, q2, r.randf_range(-30, 30) + (180.0 if i % 2 == 0 else 0.0), r)
		hay.append(q2)
	var kp := Vector3(W / 2 + 2.0, 0, 3.0)
	kp.y = K.gy(kp.x, kp.z)
	OB._kopek(an, kp, 200.0, r)
	hay.append(kp)
	w.done(host, "cit")
	an.done(host, "hayvan")
	host.set_meta("hayvanlar", hay)
	var kisi := [[Vector3(W / 2 + 1.0, 0, 5.0), -PI / 2.0, "seyis"], [Vector3(-2.3, 0, D / 2 + 1.3), PI, "saka"], [Vector3(-W / 2 - 1.0, 0, -2.0), PI / 2.0, "seyis"]]
	KS.kur(host, _zemin(kisi), lod)


## Kule hazırlığı (18 Mayıs'tan önce): kereste istifi, yarım iskelet (ilk kat), deri balyaları, marangozlar
static func build_kule_hazirlik(host: Node3D, k: float, lod: int, tohum := 9) -> void:
	var r := K.rr(tohum)
	var w := B.new("wood")
	var y0 := K.gy(0, 0)
	var S := 4.6
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			w.box(Vector3(sx * S / 2, y0 + 2.4, sz * S / 2), Vector3(0.3, 4.8, 0.3), K.AHSAP2)
	for sd in [-1, 1]:
		w.box(Vector3(0, y0 + 4.7, sd * S / 2), Vector3(S + 0.3, 0.28, 0.2), K.AHSAP)
		w.box(Vector3(sd * S / 2, y0 + 4.7, 0), Vector3(0.2, 0.28, S + 0.3), K.AHSAP)
	w.box(Vector3(0, y0 + 0.4, 0), Vector3(S + 1.0, 0.5, S + 1.0), K.AHSAP2)
	w.solid_box(Vector3(0, y0 + 0.4, 0), Vector3(S + 1.0, 0.5, S + 1.0))
	for i in 10:
		w.box(Vector3(6.5, y0 + 0.15 + (i / 3) * 0.3, -1.4 + (i % 3) * 1.4), Vector3(7.0, 0.28, 0.3), K.AHSAP_A.darkened(0.05 * (i % 3)))
	w.solid_box(Vector3(6.5, y0 + 0.55, 0), Vector3(7.2, 1.1, 4.4))
	for i in 4:
		w.box(Vector3(-6.0, y0 + 0.3 + i * 0.25, -1.0 + (i % 2) * 0.4), Vector3(1.6, 0.25, 1.2), K.DERI.darkened(0.1 * (i % 2)))
	w.done(host, "kereste")
	var kisi := [[Vector3(4.0, 0, 2.6), 0.0, "balta"], [Vector3(1.8, 0, -3.4), PI, "bileyen"], [Vector3(-3.4, 0, 2.0), 0.3, "kazma"], [Vector3(8.4, 0, 2.4), PI, "saka"]]
	KS.kur(host, _zemin(kisi), lod)


## Lağım ağzı (16–25 Mayıs): toprak yığını, tomruk destekli giriş, kazı toprağı, sepetli taşıyıcılar
static func build_lagim(host: Node3D, k: float, lod: int, tohum := 5) -> void:
	var w := B.new("wood")
	var e := B.new("rubble")
	var y0 := K.gy(0, 0)
	Y.yamuk(e, 0, -1.0, y0, 1.6, 7.0, 6.0, 4.0, 3.0, K.TOPRAK2, true, 0.0)
	e.box(Vector3(0, y0 + 0.75, 2.05), Vector3(1.6, 1.5, 0.1), K.KOYU)
	for sx in [-0.9, 0.9]:
		w.box(Vector3(sx, y0 + 0.8, 2.15), Vector3(0.22, 1.6, 0.22), K.AHSAP2)
	w.box(Vector3(0, y0 + 1.65, 2.15), Vector3(2.2, 0.22, 0.24), K.AHSAP2)
	e.sph(Vector3(-4.5, y0, 3.5), 1.8, K.TOPRAK, 6, Vector3(1.2, 0.55, 1.0))
	e.done(host, "toprak")
	w.done(host, "destek")
	var kisi := [[Vector3(-1.2, 0, 3.0), PI, "kazma"], [Vector3(1.4, 0, 3.6), PI, "kazma"], [Vector3(-3.4, 0, 4.4), 2.4, "saka"], [Vector3(2.8, 0, 5.0), 0.0, "nobet"]]
	KS.kur(host, _zemin(kisi), lod)


# ---------------------------------------------------------------- var olan yapılara kişi

## Mescit: kıble yerel +z; halı üstünde saf (oturuş) ve abdest teknesinde
static func mescit_kisi(host: Node3D, lod: int) -> void:
	var kisi: Array = []
	for row in 2:
		for i in 7:
			kisi.append([Vector3(-5.4 + i * 1.8, 0.12, 1.2 - row * 1.5), 0.0, "namaz"])
	kisi.append([Vector3(-9.2, 0, -1.0), PI / 2.0, "saka"])
	kisi.append([Vector3(-9.2, 0, -2.4), PI / 2.0, "uyuyan"])
	for kk: Array in kisi:
		var p: Vector3 = kk[0]
		p.y = K.gy(p.x, p.z) + (0.12 if absf(p.x) < 7.0 and absf(p.z) < 4.2 else 0.0)
		kk[0] = p
	KS.kur(host, kisi, lod)


## Pazar: tezgâh başında tüccar, aralarda gezen asker
static func pazar_kisi(host: Node3D, k: float, lod: int, tohum := 21) -> void:
	var r := K.rr(tohum + 5)
	var cols := int(clampf(4 + k * 4, 4, 8))
	var kisi: Array = []
	for ri in 2:
		for ci in cols:
			var p := Vector3((ci - (cols - 1) * 0.5) * 7.0, 0, (ri - 0.5) * 11.0)
			var arka := -1.2 if ri == 0 else 1.2
			kisi.append([p + Vector3(r.randf_range(-0.8, 0.8), 0, arka), 0.0 if ri == 0 else PI, "tuccar"])
			if r.randf() < 0.8:
				kisi.append([p + Vector3(r.randf_range(-1.2, 1.2), 0, -arka * 1.6), PI if ri == 0 else 0.0, "alici"])
	for i in 6:
		kisi.append([Vector3(r.randf_range(-cols * 3.0, cols * 3.0), 0, r.randf_range(-1.5, 1.5)), r.randf() * TAU, "alici" if i % 2 == 0 else "sipahi"])
	KS.kur(host, _zemin(kisi), lod)


## At bağı: seyisler (tımar), su taşıyan
static func ahir_kisi(host: Node3D, lod: int) -> void:
	var kisi := [[Vector3(-6.3, 0, 2.0), -PI * 0.5, "seyis"], [Vector3(5.7, 0, 2.0), -PI * 0.5, "seyis"], [Vector3(-6.0, 0, -4.6), 0.0, "saka"]]
	var hay := PackedVector3Array()
	for i in 10:
		var x2 := (i - 5.0 + 0.5) * 3.0
		hay.append(Vector3(x2, K.gy(x2, 1.9), 1.9))
	host.set_meta("hayvanlar", hay)
	KS.kur(host, _zemin(kisi), lod)
