extends RefCounted
## IST3D ordugâh obası (P11). class_name YOK.
##   var d := Oba.oba(kok, merkez, yaricap, tohum, yukseklik, gunduz)      yukseklik: func(x, z) -> float (dünya)
##   12–18 çadır, ortada ocak ve sancak, çiğnenmiş patikalar, bağlı atlar için boş yer. Bir türün bütün örnekleri tek çoklu ağdır; kademe görünürlük aralığıyla değişir.
##   d: "cadir"/"esya" [ad, Transform3D, …] · "at" [Transform3D] (başı bağ direğine dönük; atı oyun koyar) · "ates" [Vector3] · "kapi" [Vector3] (nöbetçi yeri) · "kume" {"mutfak": [ocak (x, z), açı], "silah": [bölükbaşının kapısı, açı, yan]}
##      "cigneme" func(x, z) -> float 0–1 (ot ve zemin paketleri için) · "giris" [açı] · "izgara" [köşe, adım, n, değerler] · denetle(d, yukseklik) → {ic_ice, havada, en_bosluk, cadir, esya} (yavaş; yalnız deneme için)
const P := preload("ordugah3d.gd")
const IZ := preload("ist_iz.gdshader")
const ALEV := preload("ist_alev.gdshader")
const DUMAN := preload("ist_duman.gdshader")
const AYAK := preload("cadir_ayak.json")      # kazık ve direklerin yere girdiği yerler (uret_cadir.py yazar): tür#çeşit → [[x, z, yarıçap], …], birim ölçek
const OLCU := {"koni": [2.4, 2.4], "can": [2.6, 2.6], "catma": [5.0, 3.6], "buyuk": [8.0, 5.5], "pasa": [12.0, 8.0], "otag": [8.5, 8.5], "kil": [7.0, 3.8], "barinak": [3.0, 2.2]}
const BEZ := ["e2dac8", "d2c6ad", "c4b799", "dcd2bd", "ac9d80", "bdb096", "cbc4b4", "988a70", "b7a98c"]
const UZAK := [0.0, 45.0, 230.0, 0.0]       # kademe sınırları (m); eşya ikinci sınırın ötesinde çizilmez
const Y_CADIR := 0.1
static var _kab := {}
static var _izmat: ShaderMaterial
static var _alevmat: ShaderMaterial
static var _dumanmat: ShaderMaterial
static var _alevag: ArrayMesh
static var _dz := {}      # ağ → yüzey dizileri (birleştirme için bir kez okunur)

## Ağın yerdeki izi: insan boyunun altındaki köşelerin dışbükey kabuğu (yerel x, z)
static func kabuk(ad: String) -> PackedVector2Array:
	if not _kab.has(ad):
		var m := _ag(ad, 0); var u := PackedVector2Array()
		if m != null:
			for p: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				if p.y < 2.2: u.append(Vector2(p.x, p.z))
		_kab[ad] = Geometry2D.convex_hull(u)
	return _kab[ad]

static func _ag(ad: String, lod: int) -> Mesh:
	return P.mesh(["", "orta_", "uzak_"][lod] + ad) if OLCU.has(ad.split("#")[0]) else P.esya(ad, lod)

static func _iz(ad: String, xf: Transform3D, pay := 0.0) -> PackedVector2Array:
	var o := PackedVector2Array(); var mrk := Vector2(xf.origin.x, xf.origin.z)
	for q in kabuk(ad):
		var p := xf * Vector3(q.x, 0, q.y); var v := Vector2(p.x, p.z); o.append(v + (v - mrk).normalized() * pay)
	return Geometry2D.convex_hull(o)

static func _alan(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size(): s += p[i].cross(p[(i + 1) % p.size()])
	return absf(s) * 0.5

static func _carpisir(a: PackedVector2Array, L: Array) -> bool:
	for b: PackedVector2Array in L:
		if not Geometry2D.intersect_polygons(a, b).is_empty(): return true
	return false

## Araziye oturt. Çadır (dip > 0) dik durur, eğim çoksa ancak gerektiği kadar yatar; eteği ve kazığı 30 cm gömülüdür. Eşya eğime uyar, en açıkta kalan ayağı yere değene dek iner. Pay yetmiyorsa boş döner.
static func _otur(ad: String, x: float, z: float, yaw: float, olcek: Vector3, hf: Callable, dip: float, pay: float) -> Array:
	var e := 0.8; var n := Vector3(float(hf.call(x - e, z)) - float(hf.call(x + e, z)), 2.0 * e, float(hf.call(x, z - e)) - float(hf.call(x, z + e))).normalized()
	for k: float in ([0.0, 0.25, 0.5, 0.75, 1.0] if dip > 0.0 else [1.0]):
		var yk := Vector3.UP.lerp(n, k).normalized()
		if yk.y < 0.97: break
		var b := Basis(Quaternion(Vector3.UP, yk)) * Basis(Vector3.UP, yaw) * Basis.from_scale(olcek); var xf := Transform3D(b, Vector3(x, float(hf.call(x, z)), z)); var en := -9.0; var az := 9.0
		for q in kabuk(ad):
			var p := xf * Vector3(q.x, 0, q.y); var d := p.y - float(hf.call(p.x, p.z)); en = maxf(en, d); az = minf(az, d)
		if en >= pay or az <= -pay * 1.3: continue
		if dip <= 0.0: xf.origin -= Vector3(0, maxf(en, 0.0) + 0.004, 0); return [xf]
		# İçeride yer döşemeyi delmesin: taban, altındaki en yüksek toprağın 4,5 cm üstüne kalkar (çizilen arazi ağı yükseklik işlevinden 3 cm sapabilir, iz ağı göze doğru 1–3,5 cm yükselir). Etek, direk ve kazık en az 24 cm (barınakta 20) gömülü yapıldı; pay aşılırsa çadır eğime biraz daha yatırılır.
		var bc := _bicim(ad); var kal := -9.0; var acik := ad.begins_with("kil") or ad.begins_with("barinak")
		for i in 49:
			var u := 0.96 * float((i - 1) % 3 + 1) / 3.0 if i > 0 else 0.0; var a := (i + u) * TAU / 16.0; var p := xf * Vector3(cos(a) * float(bc[0]) * u, 0, sin(a) * float(bc[1]) * u); kal = maxf(kal, float(hf.call(p.x, p.z)) - p.y)
		kal += 0.03 if acik else 0.045
		if en + kal < pay - 0.03: xf.origin += b.y.normalized() * (kal - dip); return [xf]
	return []

static func oba(kok: Node3D, merkez: Vector3, yaricap: float, tohum: int, yukseklik: Callable, gunduz := true) -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = tohum * 7919 + 13; var hf := yukseklik; var R := maxf(yaricap, 17.0); var C := Vector2(merkez.x, merkez.z)
	var D := {"cadir": [], "esya": [], "at": [], "ates": [], "kapi": []}; var dolu: Array = []; var yol: Array = []      # yol: [a, b, yarı en]
	var a0 := r.randf() * TAU; var yon := func(a: float, u: float) -> Vector2: return C + Vector2(sin(a), cos(a)) * u
	var esya := func(ad: String, p: Vector2, yaw: float, pay := 0.25, sinir := 0.07, kuru := false) -> bool:
		if P.esya(ad, 0) == null: return false
		var o := _otur(ad, p.x, p.y, yaw, Vector3.ONE, hf, 0.0, sinir)
		if o.is_empty(): return false
		var g := _iz(ad, o[0], pay)
		if _carpisir(g, dolu): return false
		if kuru: return true
		dolu.append(_iz(ad, o[0])); D["esya"].append([ad, o[0]]); return true
	# --- orta: ocak, odun, sancak
	var oc := "Ocak#%d" % (r.randi() % 3); var oy := a0 + r.randf_range(-0.4, 0.4)
	if esya.call(oc, C, oy, 0.2, 0.12): D["ates"].append((D["esya"].back()[1] as Transform3D).origin + Vector3(0, 0.12, 0))
	var bay: int = [0, 0, 0, 0, 1, 1, 2, 3][r.randi() % 8]
	for i in 12:
		if esya.call("Sancak#%d" % bay, yon.call(a0 + 2.4 + i * 0.35, 3.3 + 0.1 * i), -0.9 + r.randf_range(-0.2, 0.2), 0.3, 0.2): break
	# --- çadırlar: iç halka (iki giriş boşluklu), dış halka (at yeri boş)
	var plan := posmod(tohum, 4)      # 0 halka · 1 sokak · 2 hilal · 3 manga kümeleri: obalar birbirinin damgası olmasın
	var adet := clampi(int(round(R * R / 31.0)) + r.randi_range(-1, 1), 12, 18); var ic_n := int(round(adet * 0.36)); var giris := [a0, a0 + PI + r.randf_range(-0.35, 0.35)]; var at_a := a0 + PI * 0.5 + r.randf_range(-0.2, 0.2); var aralik: Array = []
	if plan == 2: giris = [a0 - 0.30, a0 + PI * 0.70]; at_a = a0 + 0.62
	if plan == 3: giris = [a0 - 0.15, a0 + 4.05]; at_a = a0 + 1.95
	var ex: Vector2 = yon.call(a0, 1.0) - C; var ey := Vector2(ex.y, -ex.x)
	var ust := "buyuk" if R > 20.0 else "catma"
	if R >= 29.0: ust = "pasa"
	var cit: Array = []
	var cad := func(tur: String, ces: int, p: Vector2, bak: Vector2, s: float, pay: float) -> bool:
		var o2: Array = OLCU[tur]; var ad := tur + ("" if ces == 0 else "#%d" % ces); var yaw := atan2(bak.x - p.x, bak.y - p.y); var o := _otur(ad, p.x, p.y, yaw, Vector3(o2[0] * s, lerpf(1.0, s, 0.8), o2[1] * s), hf, Y_CADIR, 0.20 if tur == "barinak" else 0.25)
		if o.is_empty(): return false
		var g := _iz(ad, o[0], pay)
		if _carpisir(g, dolu): return false
		dolu.append(_iz(ad, o[0])); cit.append(dolu.back()); var x: Transform3D = o[0]; var on := x * Vector3(0, 0, (0.5 if tur in ["catma", "buyuk", "pasa", "kil", "barinak"] else 1.0) * 1.02); D["cadir"].append([ad, x, Color.WHITE if tur in ["pasa", "otag"] else Color(BEZ[r.randi() % BEZ.size()]), r.randf(), (r.randf_range(0.45, 1.0) if r.randf() < 0.66 else 0.0) * (0.0 if gunduz else 1.0)]); D["kapi"].append(Vector3(on.x, float(hf.call(on.x, on.z)), on.z)); return true
	var bos := func(a: float, L: Array, en: float) -> bool:
		for q: float in L:
			if absf(wrapf(a - q, -PI, PI)) < en: return false
		return true
	var ry := R * 0.45                                                         # iç halka yarıçapı
	var ua: float = a0 + [PI * 1.5, PI * 1.5, PI * 1.08, 3.05][plan]
	for i in 40:                                                              # bölükbaşının çadırı: meydana bakar
		if cad.call(ust, r.randi() % 3, yon.call(ua + r.randf_range(-0.25, 0.25), ry + 1.0 + i * 0.12 + (2.0 if ust == "pasa" else 0.0)), C, r.randf_range(0.84, 0.95), 0.2): break
	var a := a0 + 0.55; var kon := 1; var barinak := 0; var deneme := 0; var ana: Array = []      # ana: ana yolların noktaları (kapı yolları buraya bağlanır)
	if plan == 0:
		for i in 90:
			if kon >= ic_n: break
			a = a0 + r.randf() * TAU
			if not bos.call(a, giris, 0.42) : continue
			var tur: String = ["koni", "koni", "can"][r.randi() % 3]
			if cad.call(tur, r.randi() % 3, yon.call(a, ry + r.randf_range(-0.4, 1.4)), C, r.randf_range(0.80, 1.0), 0.15): kon += 1; aralik.append(a)
	var kume := [a0 + 0.9, a0 + 3.0, a0 + 5.1]
	while kon < adet and deneme < 700:
		deneme += 1; var tur: String = ["koni", "koni", "koni", "can", "can", "catma", "kil", "barinak"][r.randi() % 8]; var es := deneme * 0.005; var p: Vector2; var hedef: Vector2
		if tur in ["barinak", "kil"] and barinak >= 2: continue
		match plan:
			0:
				a = a0 + r.randf() * TAU; p = yon.call(a, R * r.randf_range(0.80, 0.95) + es); hedef = yon.call(a + r.randf_range(-0.25, 0.25), R * 0.35)
			1:      # sokak: iki yanda sıra sıra, kapılar yola bakar
				var t := r.randf_range(-1.0, 1.0) * R; var sg := 1.0 if r.randf() < 0.5 else -1.0; var sira := 0 if r.randf() < 0.62 else 1; var of: float = [4.9, 11.4][sira] + r.randf_range(-0.3, 0.5) + es * 0.4 + (1.7 * (1.0 - smoothstep(3.0, 6.0, absf(t))) if sira == 0 else 0.0)
				p = C + ex * t + ey * sg * of; hedef = p - ey * sg * 5.0 + ex * r.randf_range(-0.5, 0.5)
				if p.distance_to(C) > R * 1.04 + es: continue
			2:      # hilal: iki yay, açıklığı girişe bakar
				var dis_ := r.randf() < 0.55; a = a0 + PI + r.randf_range(-1.0, 1.0) * (1.75 if dis_ else 1.95); p = yon.call(a, (R * 0.92 if dis_ else R * 0.47) + r.randf_range(-0.3, 0.5) + es); hedef = yon.call(a + r.randf_range(-0.12, 0.12), R * 0.1)
			_:      # manga kümeleri: her üç dört çadır kendi avlusuna bakar
				var k0: Vector2 = yon.call(kume[r.randi() % 3], R * 0.63); var b := r.randf() * TAU; p = k0 + Vector2(sin(b), cos(b)) * (4.5 + r.randf_range(-0.2, 0.6) + es); hedef = k0
				if p.distance_to(C) < R * 0.26 or p.distance_to(C) > R * 1.06 + es: continue
		if deneme > 330:      # plan doldu: kalanlar halkanın boş yerlerine
			a = r.randf() * TAU; p = yon.call(a, R * r.randf_range(0.5, 1.12)); hedef = C
			if plan == 1 and absf((p - C).dot(ey)) < 5.0: continue
		var pa := atan2(p.x - C.x, p.y - C.y); var pu := p.distance_to(C)
		if (pu > R * 0.55 or plan == 0) and not bos.call(pa, [at_a], 0.48 if plan < 2 else 0.40): continue
		if plan != 1 and not bos.call(pa, giris, 0.20 if pu > R * 0.6 else 0.34): continue
		if cad.call(tur, r.randi() % 3, p, hedef, r.randf_range(0.80, 1.06) if tur != "kil" else r.randf_range(0.8, 0.92), 0.12): kon += 1; barinak += 1 if tur in ["barinak", "kil"] else 0
	# --- yollar: önce ana yollar, sonra her kapıdan en yakın serbest noktaya
	var ek := func(L: Array, w: float) -> void: yol.append([L, w])
	if plan == 1:
		var e1 := r.randf_range(-0.9, 0.9); ek.call([C - ex * R * 1.32 + ey * e1 * 1.6, C - ex * R * 0.7 + ey * e1 * 0.4, C, C + ex * R * 0.7 - ey * e1 * 0.5, C + ex * R * 1.32 - ey * e1 * 1.8], 1.0); giris[1] = a0 + PI
	else:
		for g: float in giris: ek.call([C, yon.call(g + 0.05, R * 0.4), yon.call(g + 0.10, R * 0.78), yon.call(g - 0.04, R * 1.32)], 0.95)
	if plan == 2:
		var Y: Array = []
		for i in 13: Y.append(yon.call(a0 + 1.15 + i * 0.325, R * (0.70 + 0.015 * sin(i * 1.9))))
		ek.call(Y, 0.55)
	if plan == 3:
		for g: float in kume: ek.call([C, yon.call(g + 0.12, R * 0.34), yon.call(g, R * 0.63)], 0.7)
	for q: Array in yol:
		var L: PackedVector2Array = _yumusat(q[0], 1.0)
		for w in L:
			if w.distance_to(C) < R * 1.05: ana.append(w)
	for i in 10: ana.append(yon.call(TAU * i / 10.0, R * 0.17))
	for i in D["kapi"].size():
		var k := Vector2(D["kapi"][i].x, D["kapi"][i].z); var x: Transform3D = D["cadir"][i][1]; var c0 := Vector2(x.origin.x, x.origin.z); var od := (k - c0).normalized(); var b := k + od * 1.3; var S: Array = ana.duplicate(); S.sort_custom(func(m: Vector2, n: Vector2) -> bool: return m.distance_squared_to(b) < n.distance_squared_to(b)); var bul := false
		for h: Vector2 in S.slice(0, 44):
			var g := _serit(b, h, 0.35); var carp := false
			for j in cit.size():
				if j != i and not Geometry2D.intersect_polygons(g, cit[j]).is_empty(): carp = true; break
			if carp: continue
			var ort := (b + h) * 0.5 + Vector2(h.y - b.y, b.x - h.x) * r.randf_range(-0.10, 0.10); ek.call([k - od * 0.35, b, ort, h + (h - b).normalized() * 0.5], 0.42); ana.append(b); bul = true; break
		if not bul: ek.call([k - od * 0.35, b, b + od * 0.8], 0.42)
	var duz: Array = []      # örneklenmiş yollar: [noktalar, yarı en]
	for y: Array in yol: duz.append([_yumusat(y[0], 0.9), y[1]])
	for y: Array in duz:
		var L: PackedVector2Array = y[0]
		for i in range(0, L.size() - 1, 3): dolu.append(_serit(L[i], L[mini(i + 3, L.size() - 1)], 0.40))
	# --- at yeri: bağ direği, yemlik, saman; önünde boş yer
	var at_m: Vector2 = yon.call(at_a, R * 0.86); var dis: Vector2 = (at_m - C).normalized(); var yan := Vector2(dis.y, -dis.x); var ay := atan2(yan.x, yan.y) + PI * 0.5
	for i in 30:
		if esya.call("BagDiregi", at_m - dis * (0.4 + 0.1 * i), ay, 0.1, 0.14): break
	for e: Array in [["AtYemligi", -4.4, 0.2], ["SamanYigini", 4.6, -0.6], ["AtYemligi", 4.4, 1.2], ["SuFicisi", -4.6, 1.6]]:
		for i in 14:
			if esya.call(e[0], at_m + yan * (float(e[1]) + r.randf_range(-0.5, 0.5)) + dis * (float(e[2]) + r.randf_range(-0.5, 0.5)), ay + r.randf_range(-0.3, 0.3), 0.15, 0.10): break
	for i in 5:
		var p := at_m + yan * (-3.0 + 1.5 * i) + dis * 1.55; var o := _otur("AtYemligi", p.x, p.y, atan2(-dis.x, -dis.y) + r.randf_range(-0.12, 0.12), Vector3.ONE, hf, 0.0, 0.16); var g := PackedVector2Array([p - yan * 0.5 - dis * 1.1, p + yan * 0.5 - dis * 1.1, p + yan * 0.5 + dis * 1.2, p - yan * 0.5 + dis * 1.2])
		if not o.is_empty() and not _carpisir(g, dolu): dolu.append(g); D["at"].append(o[0])
	# --- iş öbekleri: ocağın başında mutfak (odun, su, çuval, tezgâh), bölükbaşının kapısında silah ve tuğ. Eşya sergi sırası gibi değil, kullanıldığı yerde durur
	D["kume"] = {}; var obek := func(isim: String, o: Vector2, acilar: Array, liste: Array, yonlu: bool) -> void:      # liste: [ad, ileri, yana, dönüş, pay]; en çok parçası sığan açı seçilir
		var iyi := -1; var sec := 0.0
		for q: float in acilar:
			var u := Vector2(sin(q), cos(q)); var w := Vector2(u.y, -u.x); var s := 0
			for e: Array in liste:
				if esya.call(e[0], o + u * float(e[1]) + w * float(e[2]), q + float(e[3]), e[4], 0.10, true): s += 2 if e == liste[0] or e == liste[1] else 1
			if s > iyi: iyi = s; sec = q
		var u := Vector2(sin(sec), cos(sec)); var w := Vector2(u.y, -u.x)
		for e: Array in liste:
			for i in 10:
				if esya.call(e[0], o + u * (float(e[1]) + 0.07 * i) + w * (float(e[2]) + r.randf_range(-0.04, 0.04) * i), sec + float(e[3]) + r.randf_range(-0.12, 0.12), float(e[4]), 0.10): break
		D["kume"][isim] = [o, sec]
	var ac: Array = []; for i in 16: ac.append(a0 + PI * 0.5 + (i + 1) / 2 * (1.0 if i % 2 == 0 else -1.0) * PI / 8.0)
	obek.call("mutfak", C, ac, [["Tezgah", 4.1, 0.3, 0.08, 0.1], ["Odun", 2.35, -1.5, 0.5, 0.08], ["SuFicisi", 2.75, 1.75, 0.3, 0.06], ["ArpaCuvali#2", 3.9, 2.65, 2.6, 0.06], ["ArpaCuvali#0", 4.35, -1.75, 0.0, 0.04], ["Odun", 3.3, -2.9, -0.7, 0.06]], true)
	if not D["cadir"].is_empty():
		# Bölükbaşının kapısı: bütün öbeğin yan yana sığdığı ilk çadır (büyük çadır öncelikli); kalkan, mızrak, ok sandığı, tuğ ve davul dağılmaz
		var iyi := -1.0; var sk := Vector2.ZERO; var sq := 0.0; var sg := 1.0; var ilk := 1.0 if r.randf() < 0.5 else -1.0
		var liste := func(y: float) -> Array: return [["KalkanSehpasi", 0.75, 2.75 * y, 0.15 * y, 0.05], ["MizrakSehpasi", 1.25, 4.85 * y, 0.25 * y, 0.05], ["OkSandigi", 2.35, 3.35 * y, 0.6 * y, 0.05], ["Tug", 0.55, -1.35 * y, 0.0, 0.04], ["Davul", 1.75, -1.85 * y, 0.5, 0.05], ["OkSandigi", 0.7, -2.9 * y, -0.3 * y, 0.05]]
		for i in mini(D["cadir"].size(), 9):
			var x0: Transform3D = D["cadir"][i][1]; var k := Vector2(D["kapi"][i].x, D["kapi"][i].z); var dd := (k - Vector2(x0.origin.x, x0.origin.z)).normalized(); var q := atan2(dd.x, dd.y); var w := Vector2(dd.y, -dd.x)
			for y: float in [ilk, -ilk]:
				var pu := 0.6 if i == 0 else (0.0 if String(D["cadir"][i][0]).begins_with("kil") or String(D["cadir"][i][0]).begins_with("barinak") else 0.3); var L2: Array = liste.call(y)
				for e in 6:
					if esya.call(L2[e][0], k + dd * float(L2[e][1]) + w * float(L2[e][2]), q + float(L2[e][3]), L2[e][4], 0.10, true): pu += [2.0, 2.0, 1.5, 1.0, 1.0, 0.3][e]
				if pu > iyi: iyi = pu; sk = k; sq = q; sg = y
		obek.call("silah", sk, [sq], liste.call(sg), false); D["kume"]["silah"].append(sg)
	# --- eşya: çadır yanları, meydan
	var L: Array = [["Kagni#%d" % (r.randi() % 2), 1, 0, 0], ["FiciIstifi", 1, 0, 0], ["CamasirIpi", 2, 0, 0], ["CamasirIpi", 2, 0, 0]]
	for i in range(1, D["cadir"].size()): L.append([["KalkanSehpasi", "MizrakSehpasi", "OkSandigi", "ArpaCuvali#0", "Odun", "ArpaCuvali#1", "SuFicisi", "KalkanSehpasi", "MizrakSehpasi", "OkSandigi"][(i + tohum) % 10], 3 + i, 0, 0])
	for e: Array in L:
		for i in 26:
			var p: Vector2; var yw := r.randf() * TAU
			if e[1] == 0: p = yon.call(r.randf() * TAU, r.randf_range(e[2], e[3]))
			elif e[1] == 1: p = yon.call(r.randf() * TAU, R * r.randf_range(0.62, 1.04))
			elif e[1] == 2: p = yon.call(r.randf() * TAU, R * r.randf_range(0.6, 1.0))
			else:
				var x: Transform3D = D["cadir"][int(e[1]) - 3][1]; var k: Vector3 = D["kapi"][int(e[1]) - 3]; var o := Vector2(x.origin.x, x.origin.z); var ka := Vector2(k.x, k.z); var di := (ka - o).normalized(); var sg := 1.0 if r.randf() < 0.5 else -1.0; p = ka + di * (r.randf_range(-0.9, 0.5) + i * 0.05) + Vector2(di.y, -di.x) * sg * r.randf_range(1.2, 2.5); yw = atan2(di.x, di.y) + r.randf_range(-0.3, 0.3)      # duvar dibinde, kapının yanında: yolun ortasında tek başına duran çuval olmaz
			if esya.call(e[0], p, yw, 0.12, 0.09): break
	# --- çiğnenme alanı
	var hal: Array = []
	for i in D["cadir"].size(): var x: Transform3D = D["cadir"][i][1]; hal.append([Vector2(x.origin.x, x.origin.z), x.basis.x.length() * (1.0 if OLCU.has(String(D["cadir"][i][0]).split("#")[0]) and String(D["cadir"][i][0]).split("#")[0] in ["koni", "can", "otag"] else 0.5)])
	for e: Array in D["esya"]: hal.append([Vector2(e[1].origin.x, e[1].origin.z), 0.3])
	var atp := at_m + dis * 1.2
	var E := R * 1.34; var n := int(clampf(E * 2.0 / 0.72, 40.0, 110.0)); var ad := 2.0 * E / n; var G := PackedFloat32Array(); G.resize((n + 1) * (n + 1)); var kos := C - Vector2(E, E)
	var isle := func(mn: Vector2, mx: Vector2, f: Callable) -> void:
		var i0 := clampi(floori((mn.x - kos.x) / ad), 0, n); var i1 := clampi(ceili((mx.x - kos.x) / ad), 0, n); var j0 := clampi(floori((mn.y - kos.y) / ad), 0, n); var j1 := clampi(ceili((mx.y - kos.y) / ad), 0, n)
		for jj in range(j0, j1 + 1):
			for ii in range(i0, i1 + 1): var k := jj * (n + 1) + ii; G[k] = maxf(G[k], f.call(kos + Vector2(ii, jj) * ad))
	var v2 := func(q: float) -> Vector2: return Vector2(q, q)
	isle.call(C - v2.call(R * 0.36), C + v2.call(R * 0.36), func(p: Vector2) -> float: return 1.0 - smoothstep(R * 0.20, R * 0.36, p.distance_to(C)))
	for y: Array in duz:
		var w: float = y[1]; var Q: PackedVector2Array = y[0]
		for i in range(0, Q.size() - 1, 2): var q0 := Q[i]; var q1 := Q[mini(i + 2, Q.size() - 1)]; isle.call(q0.min(q1) - v2.call(w + 0.75), q0.max(q1) + v2.call(w + 0.75), func(p: Vector2) -> float: return 0.95 * (1.0 - smoothstep(w * 0.6, w + 0.75, p.distance_to(Geometry2D.get_closest_point_to_segment(p, q0, q1)))))
	for h: Array in hal: var w: float = h[1]; isle.call(h[0] - v2.call(w + 1.25), h[0] + v2.call(w + 1.25), func(p: Vector2) -> float: return 0.80 * (1.0 - smoothstep(w * 1.02, w + 1.25, p.distance_to(h[0]))))
	isle.call(atp - v2.call(5.8), atp + v2.call(5.8), func(p: Vector2) -> float: var q := p - atp; return 0.95 * (1.0 - smoothstep(0.65, 1.25, Vector2(q.dot(yan) / 4.6, q.dot(dis) / 2.2).length())))
	for jj in n + 1:
		for ii in n + 1: G[jj * (n + 1) + ii] *= 1.0 - smoothstep(R * 1.12, R * 1.3, Vector2(ii * ad - E, jj * ad - E).length())
	var cig := func(x: float, z: float) -> float:
		var q := (Vector2(x, z) - kos) / ad; var ii := floori(q.x); var jj := floori(q.y)
		if ii < 0 or jj < 0 or ii >= n or jj >= n: return 0.0
		var k := jj * (n + 1) + ii; q -= Vector2(ii, jj); return lerpf(lerpf(G[k], G[k + 1], q.x), lerpf(G[k + n + 1], G[k + n + 2], q.x), q.y)
	# yere serilen iz: yol şeritleri, meydan, çadır çevresi, at yeri (tek ağ); üstüne temas ve uzak gölge yamaları
	var I := {"yol": duz, "yuva": [[C, R * 0.66, R * 0.60, a0, 0.47], [C, R * 0.34, R * 0.31, a0, 1.0], [atp, 6.0, 3.0, atan2(yan.x, yan.y) - PI * 0.5, 0.95]]}
	if plan == 3:
		for g: float in kume: I["yuva"].append([yon.call(g, R * 0.63), 3.0, 2.6, g, 0.9])
	D["iz"] = I; D["izgara"] = [kos, ad, n, G]
	D["cigneme"] = cig; D["giris"] = giris
	_ciz(kok, D, C, R, hf, gunduz); return D

static func _serit(p: Vector2, q: Vector2, en: float) -> PackedVector2Array:
	var d := (q - p).normalized(); var n := Vector2(d.y, -d.x) * en; return Geometry2D.convex_hull(PackedVector2Array([p + n, p - n, q - n, q + n]))

## Bağımsız denetim: konmuş ağların gerçek köşelerinden. İç içe: iki kabuğun ortak alanı > 1 cm². Havada: toprağa girmesi gereken her nokta (çadırda gömülü etek, kazık, direk; eşyada bütün ayaklar) arazinin > 1 cm üstünde.
static var _yer := {}
static func _yerler(ad: String, y: float) -> Array:      # [2,2 m altı kabuk (kabuk() değil, ayrı hesap), yere değen köşeler]
	if not _yer.has(ad):
		var g := PackedVector3Array(); var f := {}
		for v: Vector3 in _ag(ad, 0).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if v.y < 2.2: g.append(v)
			if v.y < y: var ks2 := Vector2i(roundi(v.x * 200.0), roundi(v.z * 200.0)); f[ks2] = v if not f.has(ks2) or v.y < (f[ks2] as Vector3).y else f[ks2]      # her düşey sütunun en alt ucu
		var u := PackedVector2Array(); var ks := {}
		for v in g: ks[Vector2i(roundi(v.x * 200.0), roundi(v.z * 200.0))] = Vector2(v.x, v.z)
		for k: Vector2i in ks: u.append(ks[k])
		_yer[ad] = [Geometry2D.convex_hull(u), f.values()]
	return _yer[ad]
static func denetle(D: Dictionary, hf: Callable) -> Dictionary:
	var H: Array = []; var hava := 0; var enb := -9.0; var ic := 0; var kim: Array = []
	for q: Array in D["cadir"] + D["esya"]:
		var ad: String = q[0]; var xf: Transform3D = q[1]; var g := PackedVector2Array(); var ayak := {}; var y0 := Y_CADIR if OLCU.has(ad.split("#")[0]) else 0.0
		var Y := _yerler(ad, y0 - 0.05 if y0 > 0.0 else 0.005)
		for v: Vector2 in Y[0]: var p := xf * Vector3(v.x, 0, v.y); g.append(Vector2(p.x, p.z))
		for v: Vector3 in Y[1]: var p := xf * v; var k := Vector2i(floori(p.x / 0.3), floori(p.z / 0.3)); ayak[k] = minf(ayak.get(k, 99.0), p.y - float(hf.call(p.x, p.z)))
		var en := -9.0
		for k: Vector2i in ayak: en = maxf(en, ayak[k])
		if ayak.is_empty(): en = 9.0
		if en > 0.010: hava += 1; kim.append("%s %.3f" % [ad, en])
		enb = maxf(enb, en); H.append(Geometry2D.convex_hull(g))
	for i in H.size():
		for j in range(i + 1, H.size()):
			for w: PackedVector2Array in Geometry2D.intersect_polygons(H[i], H[j]):
				if _alan(w) > 1e-4: ic += 1; kim.append("%d×%d" % [i, j])
	return {"cadir": D["cadir"].size(), "esya": D["esya"].size(), "at": D["at"].size(), "ic_ice": ic, "havada": hava, "en_bosluk": enb, "kim": kim}

static func _ciz(kok: Node3D, D: Dictionary, C: Vector2, R: float, hf: Callable, gunduz: bool) -> void:
	var yb: float = hf.call(C.x, C.y); var kutu := AABB(Vector3(C.x - R * 1.4, yb - 9.0, C.y - R * 1.4), Vector3(R * 2.8, 24.0, R * 2.8))      # hepsi aynı kutu: görünürlük uzaklığı kutu ortasından ölçülür, kademe değişirken hiçbir tür boşta kalmaz
	var L := {}
	for q: Array in D["cadir"]: _kat(L, q[0], q[1], q[2], Color(q[3], q[4], 0, 0))
	for q: Array in D["esya"]: _kat(L, q[0], q[1], Color.WHITE, Color(fposmod((q[1] as Transform3D).origin.x * 0.37, 1.0), 0, 0, 0))
	var B := {"esya": [], "sonuk": [], "yanan": []}      # tek ağda birleşenler: orta kademe eşya, uzak kademe çadır (kandilsiz, kandilli)
	for ad: String in L:
		var ca := OLCU.has(ad.split("#")[0]); var once: Mesh = null; var son := 2
		for lod in 3:
			var m := _ag(ad, lod)
			if m == null or m == once or (lod == 2 and not ca): son = mini(son, lod - 1); continue
			once = m
			if lod == 1 and not ca and m.surface_get_material(0) == P.malzeme("esya"):
				for x: Transform3D in L[ad][0]: B["esya"].append([m, x, Color.WHITE])
				continue
			if lod == 2 and ca:
				for i in L[ad][0].size(): B["yanan" if L[ad][2][i].g > 0.0 else "sonuk"].append([m, L[ad][0][i], L[ad][1][i], L[ad][2][i].g])
				continue
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = m; mm.instance_count = L[ad][0].size()
			for i in L[ad][0].size(): mm.set_instance_transform(i, L[ad][0][i]); mm.set_instance_color(i, L[ad][1][i]); mm.set_instance_custom_data(i, L[ad][2][i])
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.name = "%s_k%d" % [ad.replace("#", "_"), lod]; mi.custom_aabb = kutu; mi.visibility_range_begin = UZAK[lod]; mi.visibility_range_end = UZAK[lod + 1]; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; kok.add_child(mi)
	for ad: String in B:
		if B[ad].is_empty(): continue
		var lod := 1 if ad == "esya" else 2; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = _birles(B[ad], ad == "yanan", P.malzeme("esya" if ad == "esya" else "kumas")); mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D(Basis.IDENTITY, (B[ad][0][1] as Transform3D).origin)); mm.set_instance_color(0, Color.WHITE); mm.set_instance_custom_data(0, Color(0.3, 1.0 if ad == "yanan" else 0.0, 0, 0))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.name = "Tek_%s_k%d" % [ad, lod]; mi.custom_aabb = kutu; mi.visibility_range_begin = UZAK[lod]; mi.visibility_range_end = UZAK[lod + 1]; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; kok.add_child(mi)
	_iz_ser(kok, D, hf)
	for p: Vector3 in D["ates"]: alev_koy(kok, p, gunduz); duman_koy(kok, p, gunduz)

## Ocağın alevi ve gece ışığı (oyun kendi Flame'ini kullanacaksa D["ates"] noktaları yeter)
static func alev_koy(kok: Node3D, p: Vector3, gunduz: bool) -> void:
	var a := MeshInstance3D.new(); a.mesh = _alev(); a.material_override = _alevmat; a.position = p; a.name = "Alev"; a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.visibility_range_end = 500.0; kok.add_child(a); _alevmat.set_shader_parameter("guc", 0.62 if gunduz else 1.0); _alevmat.set_shader_parameter("hale", 0.0 if gunduz else 1.0); iz_malzeme().set_shader_parameter("ates", 0.0 if gunduz else 1.0)
	if not gunduz: var o := OmniLight3D.new(); o.light_color = Color("ff9a4a"); o.light_energy = 7.5; o.omni_range = 17.0; o.omni_attenuation = 1.25; o.shadow_enabled = false; o.position = p + Vector3(0, 0.62, 0); o.name = "AtesIsigi"; o.distance_fade_enabled = true; o.distance_fade_begin = 90.0; o.distance_fade_length = 30.0; kok.add_child(o)

## Ocağın dumanı: üç ince şerit; ocakla aynı noktaya konur (D["ates"])
static func duman_koy(kok: Node3D, p: Vector3, gunduz: bool) -> void:
	var m: Mesh = P.esya("Duman", 0)
	if m == null: return
	if _dumanmat == null: _dumanmat = ShaderMaterial.new(); _dumanmat.shader = DUMAN
	var gu: Vector3 = P._gun.get("gok_ufuk", Vector3(0.84, 0.87, 0.91)); var pl := maxf(gu.dot(Vector3(0.3, 0.6, 0.1)), 1e-3); var ge := 0.0 if gunduz else 1.0 - smoothstep(0.10, 0.45, pl)
	_dumanmat.set_shader_parameter("gece", ge); _dumanmat.set_shader_parameter("hava", (Vector3.ONE.lerp(gu / pl, 0.55) * clampf(pl / 0.56, 0.45, 1.0)) if ge < 0.99 else Vector3.ONE)
	var a := MeshInstance3D.new(); a.mesh = m; a.material_override = _dumanmat; a.position = p; a.name = "Duman"; a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.custom_aabb = AABB(Vector3(-7, 0, -7), Vector3(14, 13, 14)); a.visibility_range_end = 600.0; a.sorting_offset = 2.0; kok.add_child(a)

## Aynı malzemeli parçaları tek ağda birleştirir (oba başına bir çizim). Köşeler ilk parçanın yerine göredir. kandil: gölgelendiricinin çadır ortasına göre hesapladığı ışık CUSTOM0.z'ye işlenir
static func _birles(q: Array, kandil: bool, mat: Material) -> ArrayMesh:
	var o: Vector3 = (q[0][1] as Transform3D).origin; var A := []; A.resize(Mesh.ARRAY_MAX); var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var c := PackedColorArray(); var k := PackedFloat32Array(); var ix := PackedInt32Array()
	for e: Array in q:
		var a: Array = _dizi(e[0]); var x: Transform3D = e[1]; var t := v.size(); var va: PackedVector3Array = x.translated(-o) * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array); var na: PackedVector3Array = Transform3D(x.basis.inverse().transposed(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array); var ka: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0].duplicate(); var ca: PackedColorArray = a[Mesh.ARRAY_COLOR].duplicate(); var re: Color = e[2]
		if re != Color.WHITE:
			for i in ca.size(): ca[i] = Color(ca[i].r * re.r, ca[i].g * re.g, ca[i].b * re.b, ca[i].a)
		if kandil:
			for i in va.size(): var kn := x * Vector3(clampf(a[Mesh.ARRAY_VERTEX][i].x, -0.22, 0.22), 1.15, 0.0) - o - va[i]; var d2 := kn.length_squared() + 0.12; ka[i * 4 + 2] = (ka[i * 4 + 2] + maxf(-na[i].normalized().dot(kn) / sqrt(d2), 0.0) / d2 * 5.8 * (0.66 + 0.58 * sin(atan2(a[Mesh.ARRAY_VERTEX][i].z, a[Mesh.ARRAY_VERTEX][i].x) * 2.0 + x.origin.x) * sin(x.origin.z)) * lerpf(0.30, 1.0, smoothstep(0.05, 1.05, a[Mesh.ARRAY_VERTEX][i].y))) * float(e[3])
		var ia: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate()
		for i in ia.size(): ia[i] += t
		v.append_array(va); n.append_array(na); u.append_array(a[Mesh.ARRAY_TEX_UV]); u2.append_array(a[Mesh.ARRAY_TEX_UV2]); c.append_array(ca); k.append_array(ka); ix.append_array(ia)
	A[Mesh.ARRAY_VERTEX] = v; A[Mesh.ARRAY_NORMAL] = n; A[Mesh.ARRAY_TEX_UV] = u; A[Mesh.ARRAY_TEX_UV2] = u2; A[Mesh.ARRAY_COLOR] = c; A[Mesh.ARRAY_CUSTOM0] = k; A[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); m.surface_set_material(0, mat); return m
static func _dizi(m: Mesh) -> Array:
	if not _dz.has(m): _dz[m] = m.surface_get_arrays(0)
	return _dz[m]

static func _kat(L: Dictionary, ad: String, x: Transform3D, c: Color, k: Color) -> void:
	if not L.has(ad): L[ad] = [[], [], []]
	L[ad][0].append(x); L[ad][1].append(c); L[ad][2].append(k)

## Köşe yuvarlatma (Chaikin) ve eşit aralıkla örnekleme
static func _yumusat(L: Array, adim: float) -> PackedVector2Array:
	var P0 := PackedVector2Array(L)
	for t in 2:
		var Q := PackedVector2Array([P0[0]])
		for i in P0.size() - 1: Q.append(P0[i].lerp(P0[i + 1], 0.25)); Q.append(P0[i].lerp(P0[i + 1], 0.75))
		Q.append(P0[P0.size() - 1]); P0 = Q
	var o := PackedVector2Array([P0[0]]); var kal := adim
	for i in P0.size() - 1:
		var a := P0[i]; var b := P0[i + 1]; var u := a.distance_to(b); var t := kal
		while t < u: o.append(a.lerp(b, t / u)); t += adim
		kal = t - u
	if o[o.size() - 1].distance_to(P0[P0.size() - 1]) > adim * 0.25 or o.size() < 2: o.append(P0[P0.size() - 1])
	return o

## Yere serilen parçaların ortak ağı. Köşe: COLOR.r iz kuvveti, .g ocağa yakınlık, .b 1 = gölge yaması, .a kandil; gölge yamasında UV birim yerel yer, UV2 (duvar boyu, tepe boyu), CUSTOM0 dünya → birim yerel dönüşüm, COLOR.r biçim (üs / 8), COLOR.g koyuluk
class Ser:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var k := PackedFloat32Array(); var ix := PackedInt32Array(); var hf: Callable; var ates: Array
	## Ocağa yakınlık (0..1): uzaktaki obada gerçek ışık yerine izin üstüne işlenen ateş aydınlığı
	func yakin(p: Vector2) -> float:
		var b := 0.0
		for q: Vector3 in ates: b = maxf(b, clampf(1.0 - p.distance_to(Vector2(q.x, q.z)) / 11.0, 0.0, 1.0))
		return b * b
	func nokta(p: Vector2, kuv: float) -> int:
		var y: float = hf.call(p.x, p.y); v.append(Vector3(p.x, y, p.y)); n.append(Vector3(y - float(hf.call(p.x + 0.6, p.y)), 0.6, y - float(hf.call(p.x, p.y + 0.6))).normalized()); c.append(Color(kuv, yakin(p), 0, 0)); u.append(Vector2.ZERO); u2.append(Vector2.ZERO); k.append_array([0.0, 0.0, 0.0, 0.0]); return v.size() - 1
	func serit(L: PackedVector2Array, w: float, bas: float, son: float) -> void:
		var m := L.size(); var once := -1; var boy := 0.0; var top := 0.0
		for i in m - 1: top += L[i].distance_to(L[i + 1])
		for i in m:
			if i > 0: boy += L[i - 1].distance_to(L[i])
			var d := (L[mini(i + 1, m - 1)] - L[maxi(i - 1, 0)]).normalized(); var e := Vector2(d.y, -d.x); var kv := 0.97 * (smoothstep(0.0, bas, boy) if bas > 0.0 else 1.0) * (smoothstep(0.0, son, top - boy) if son > 0.0 else 1.0); var uc := smoothstep(0.0, son, top - boy) if son > 0.0 else 1.0; uc *= smoothstep(0.0, bas, boy) if bas > 0.0 else 1.0; var g := w * (0.66 + 0.42 * absf(sin(L[i].x * 0.31 + L[i].y * 0.23)) + 0.34 * absf(sin(L[i].x * 0.9 + L[i].y * 0.7))) * lerpf(0.15, 1.0, uc); kv = lerpf(0.55, 0.97, uc); var k0 := v.size()
			nokta(L[i] - e * (g + 0.20 + 0.50 * uc), 0.0); nokta(L[i] - e * g * 0.45, kv); nokta(L[i] + e * g * 0.45, kv); nokta(L[i] + e * (g + 0.20 + 0.50 * uc), 0.0)
			if once >= 0:
				for q in 3: ix.append_array([once + q, k0 + q, once + q + 1, once + q + 1, k0 + q, k0 + q + 1])
			once = k0
	func yuva(m: Vector2, ax: float, az: float, yaw: float, kuv: float, nd := 18) -> void:
		var o := nokta(m, kuv); var X := Vector2(cos(yaw), -sin(yaw)); var Z := Vector2(sin(yaw), cos(yaw)); var t := v.size()
		for q: Array in [[0.55, kuv], [1.0, 0.0]]:
			for i in nd: var b := TAU * i / nd; var j := 1.0 + 0.09 * sin(b * 3.0 + m.x) + 0.06 * sin(b * 5.0 + m.y); nokta(m + (X * cos(b) * ax + Z * sin(b) * az) * float(q[0]) * j, q[1])
		for i in nd: var i1 := (i + 1) % nd; ix.append_array([o, t + i1, t + i, t + i, t + i1, t + nd + i, t + i1, t + nd + i1, t + nd + i])
	## Eteğin dışına bastırılmış toprak sırtı (rüzgâr girmesin diye çevrilir): bez ile yer arasındaki geçiş. Kapı önünde alçalıp kesilir
	func sirt(x: Transform3D, us: float, kapi: float, on: bool, tohum: float) -> void:
		var m := Vector2(x.origin.x, x.origin.z); var ax := x.basis.x.length(); var az := x.basis.z.length(); var X := Vector2(x.basis.x.x, x.basis.x.z).normalized(); var Z := Vector2(x.basis.z.x, x.basis.z.z).normalized(); var yr := 0.5 if us > 2.1 else 1.0
		var nd := clampi(int((ax + az) * yr * 5.0), 26, 56); var t := v.size()
		for i in nd:
			var b := TAU * i / nd; var c0 := cos(b); var s0 := sin(b); var u0 := pow(pow(absf(c0), us) + pow(absf(s0), us), -1.0 / us) * yr; var q := Vector2(c0 * u0 * ax, s0 * u0 * az); var d := Vector2(q.x / (ax * ax), q.y / (az * az)).normalized(); var k0 := smoothstep(kapi, kapi + 0.7, absf(q.x)) if q.y > 0.0 else 1.0
			if on and q.y > az * yr * 0.55: k0 = 0.0
			var g := 0.5 + 0.5 * sin(b * 3.0 + tohum) * cos(b * 5.0 - tohum * 1.7); var h := (0.045 + 0.055 * g) * k0; var en := 0.22 + 0.24 * g
			for r: Array in [[-0.10, h, 1.0, 1.0], [0.11, h * 0.92, 1.0, 0.42], [0.11 + en * 0.5, h * 0.30, 0.86, 0.34], [0.11 + en, 0.0, 0.0, 0.10]]:
				var w := q + d * float(r[0]); var j := nokta(m + X * w.x + Z * w.y, float(r[2]) * (0.35 + 0.65 * k0)); v[j].y += float(r[1]); c[j].a = float(r[3])
				if float(r[1]) > 0.01: n[j] = (n[j] + Vector3(X.x * d.x + Z.x * d.y, 0, X.y * d.x + Z.y * d.y) * (0.05 if float(r[0]) < 0.0 else h * 7.0)).normalized()
		for i in nd:
			var a0 := t + i * 4; var a1 := t + ((i + 1) % nd) * 4
			for r in 3: ix.append_array([a0 + r, a1 + r, a0 + r + 1, a1 + r, a1 + r + 1, a0 + r + 1])
	## Kazık, direk ve gönder dibine basılmış toprak: küçük, eğri tümsek
	func tumsek(m: Vector2, r: float, h: float) -> void:
		var y0: float = hf.call(m.x, m.y); var gx := (float(hf.call(m.x + 0.4, m.y)) - y0) / 0.4; var gz := (float(hf.call(m.x, m.y + 0.4)) - y0) / 0.4; var n0 := Vector3(-gx, 1.0, -gz).normalized(); var yk := yakin(m); var o := v.size(); var f := m.x * 7.3 + m.y * 3.1; var nd := 9
		v.append(Vector3(m.x, y0 + h, m.y)); n.append(n0); c.append(Color(1.0, yk, 0.0, 0.95))
		for q: Array in [[0.50, 0.66, 1.0, 0.35], [1.0, 0.0, 0.70, 0.45], [1.60, 0.0, 0.0, 0.10]]:
			for i in nd:
				var b := TAU * i / nd; var d := Vector2(cos(b), sin(b)); var w := d * r * float(q[0]) * (1.0 + 0.20 * sin(b * 2.0 + f) + 0.13 * sin(b * 3.0 - f * 1.7))
				v.append(Vector3(m.x + w.x, y0 + gx * w.x + gz * w.y + h * float(q[1]) * (1.0 + 0.3 * sin(b * 3.0 + f)), m.y + w.y)); n.append((n0 + Vector3(d.x, 0.0, d.y) * ((h / r) * 1.5 if float(q[1]) > 0.0 else 0.0)).normalized()); c.append(Color(q[2], yk, 0.0, q[3]))
		for i in 1 + 3 * nd: u.append(Vector2.ZERO); u2.append(Vector2.ZERO); k.append_array([0.0, 0.0, 0.0, 0.0])
		var t := o + 1
		for i in nd:
			var i1 := (i + 1) % nd; ix.append_array([o, t + i1, t + i])
			for k0 in 2: var a0 := t + k0 * nd + i; var a1 := t + k0 * nd + i1; ix.append_array([a0, a1, a0 + nd, a1, a1 + nd, a0 + nd])
	## Gölge yaması: gunes = birim yüksekliğin yerdeki gölge uzanımı (x, z)
	func golge(x: Transform3D, ax: float, az: float, us: float, duvar: float, tepe: float, koyu: float, kandil: float, gunes: Vector2) -> void:
		var m := Vector2(x.origin.x, x.origin.z); var X := Vector2(x.basis.x.x, x.basis.x.z).normalized(); var Z := Vector2(x.basis.z.x, x.basis.z.z).normalized(); var S := gunes * tepe * 1.08; var pay := 1.5 if tepe > 1.2 else 0.7
		var y0 := m - Vector2(ax, ax).max(Vector2(az, az)) - Vector2(pay, pay); var y1 := m + Vector2(ax, ax).max(Vector2(az, az)) + Vector2(pay, pay); y0 = y0.min(m + S - Vector2(0.4, 0.4)); y1 = y1.max(m + S + Vector2(0.4, 0.4)); var b := y1 - y0; var nx := clampi(ceili(b.x / 1.3), 1, 12); var nz := clampi(ceili(b.y / 1.3), 1, 12); var t := v.size()
		for j in nz + 1:
			for i in nx + 1:
				var p := y0 + Vector2(b.x * i / nx, b.y * j / nz); var q := p - m; var yy: float = hf.call(p.x, p.y); v.append(Vector3(p.x, yy, p.y)); n.append(Vector3(yy - float(hf.call(p.x + 0.6, p.y)), 0.6, yy - float(hf.call(p.x, p.y + 0.6))).normalized()); c.append(Color(us / 8.0, koyu, 1.0, kandil)); u.append(Vector2(q.dot(X) / ax, q.dot(Z) / az)); u2.append(Vector2(duvar, tepe)); k.append_array([X.x / ax, X.y / ax, Z.x / az, Z.y / az])
		for j in nz:
			for i in nx: var q := t + j * (nx + 1) + i; ix.append_array([q, q + 1, q + nx + 1, q + 1, q + nx + 2, q + nx + 1])
	func bitir(kok: Node3D, ad: String, mat: Material, son := 0.0) -> void:
		if v.is_empty(): return
		var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = v; A[Mesh.ARRAY_NORMAL] = n; A[Mesh.ARRAY_COLOR] = c; A[Mesh.ARRAY_TEX_UV] = u; A[Mesh.ARRAY_TEX_UV2] = u2; A[Mesh.ARRAY_CUSTOM0] = k; A[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var mi := MeshInstance3D.new(); mi.mesh = m; mi.name = ad; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; kok.add_child(mi)
		if son > 0.0: mi.visibility_range_end = son
		mi.sorting_offset = -50.0 if son > 0.0 else (0.0 if ad in ["Temas", "Golge"] else -60.0)      # sıra: iz, sırt ve tümsek, temas gölgesi

const USLER := {"koni": 2.0, "can": 2.0, "otag": 2.0, "catma": 5.0, "buyuk": 2.6, "pasa": 2.8, "kil": 6.0, "barinak": 6.0}
## Seyrek eşyanın gölgesi soluk: [koyuluk]
const SEYREK := {"CamasirIpi": 0.35, "MizrakSehpasi": 0.35, "BagDiregi": 0.35, "Sancak": 0.0, "Tug": 0.0, "Ocak": 0.40, "KalkanSehpasi": 0.6, "Tezgah": 0.6}
static var _bic := {}
## Gölge yaması ölçüleri (yerel): [yarı en, yarı boy, üs, duvar boyu, tepe boyu, koyuluk]
static func _bicim(ad: String) -> Array:
	if not _bic.has(ad):
		var tur := ad.split("#")[0]
		if OLCU.has(tur):
			var y := 1.0 if tur in ["koni", "can", "otag"] else 0.5; var kb := _ag(ad, 0).get_aabb(); _bic[ad] = [y, y, USLER[tur], {"koni": 1.0, "can": 1.5, "catma": 0.9, "buyuk": 1.55, "pasa": 1.95, "otag": 5.0, "kil": 0.8, "barinak": 0.2}[tur], kb.end.y - 0.3, 1.0]
		else:
			var a := Vector2.ZERO; var h := 0.0; var m: Mesh = _ag(ad, 0)
			for p: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: a = a.max(Vector2(absf(p.x), absf(p.z))) if p.y < 0.30 else a; h = maxf(h, p.y)
			_bic[ad] = [maxf(a.x, 0.12), maxf(a.y, 0.12), 3.5, h * 0.9, h, SEYREK.get(tur, 0.9)]
	return _bic[ad]
## Konmuş çadır ve eşyanın yere değdiği yer koyulur; gerçek gölgenin ulaşmadığı uzakta güneş gölgesini de bu yama çizer. L: [ad, Transform3D, …, kandil?]
static func golge_ser(S: Ser, L: Array, cadir: bool) -> void:
	var gy: Vector2 = P._gun.get("gunes_yon", Vector2.ZERO)
	for q: Array in L:
		var x: Transform3D = q[1]; var b := _bicim(q[0]); var sy := x.basis.y.length()
		S.golge(x, float(b[0]) * x.basis.x.length(), float(b[1]) * x.basis.z.length(), b[2], float(b[3]) * sy, float(b[4]) * sy, b[5], float(q[4]) if cadir and q.size() > 4 else 0.0, gy)
		if String(q[0]).begins_with("Ocak"): S.golge(x, 1.05, 0.95, 1.0, 0.0, 0.0, 1.0, 0.0, Vector2.ZERO)
## Eteklerin toprağı (yalnız yakında çizilir)
static func etek_ser(kok: Node3D, L: Array, hf: Callable, ates: Array = []) -> void:
	var S := Ser.new(); S.hf = hf; S.ates = ates
	for q: Array in L:
		var tur: String = String(q[0]).split("#")[0]; var x: Transform3D = q[1]
		for a: Array in AYAK.data.get(String(q[0]), []): var w := x * Vector3(a[0], 0.0, a[1]); S.tumsek(Vector2(w.x, w.z), float(a[2]) * 1.10, float(a[2]) * 0.46)
		if tur in ["Sancak", "Tug"]: S.tumsek(Vector2(x.origin.x, x.origin.z), 0.17, 0.055)
		if OLCU.has(tur): S.sirt(x, USLER[tur], {"pasa": 1.6, "otag": 2.4, "buyuk": 1.0}.get(tur, 0.75), tur in ["kil", "barinak"], x.origin.x * 1.3 + x.origin.z)
	S.bitir(kok, "Etek", iz_malzeme(), 70.0)
## Tek tek konan çadır/eşya için (oba dışında): kok altına bir gölge ağı serer
static func temas(kok: Node3D, cadir: Array, esya: Array, hf: Callable) -> void:
	var S := Ser.new(); S.hf = hf
	for q: Array in cadir: var x: Transform3D = q[1]; var b := _bicim(q[0]); S.yuva(Vector2(x.origin.x, x.origin.z), float(b[0]) * x.basis.x.length() + 1.7, float(b[1]) * x.basis.z.length() + 1.7, atan2(x.basis.z.x, x.basis.z.z), 0.9)
	for q: Array in esya: var b := _bicim(q[0]); var x: Transform3D = q[1]; S.yuva(Vector2(x.origin.x, x.origin.z), float(b[0]) + 0.65, float(b[1]) + 0.65, atan2(x.basis.z.x, x.basis.z.z), 0.72, 10)
	S.bitir(kok, "IzTemas", iz_malzeme()); var G := Ser.new(); G.hf = hf; golge_ser(G, cadir, true); golge_ser(G, esya, false); G.bitir(kok, "Temas", iz_malzeme()); etek_ser(kok, cadir + esya, hf)

static func _iz_ser(kok: Node3D, D: Dictionary, hf: Callable) -> void:
	var S := Ser.new(); S.hf = hf; S.ates = D["ates"]; var I: Dictionary = D["iz"]
	for q: Array in I["yuva"]: S.yuva(q[0], q[1], q[2], q[3], q[4])
	for q: Array in D["cadir"]:
		var x: Transform3D = q[1]; var b := _bicim(q[0]); S.yuva(Vector2(x.origin.x, x.origin.z), float(b[0]) * x.basis.x.length() + 1.25, float(b[1]) * x.basis.z.length() + 1.25, atan2(x.basis.z.x, x.basis.z.z), 0.82)
	for q: Array in D["esya"]: var b := _bicim(q[0]); var x: Transform3D = q[1]; S.yuva(Vector2(x.origin.x, x.origin.z), float(b[0]) + 0.65, float(b[1]) + 0.65, atan2(x.basis.z.x, x.basis.z.z), 0.72, 10)
	for q: Array in I["yol"]: S.serit(q[0], q[1], 0.0, 4.5 if float(q[1]) > 0.9 else 0.0)
	S.bitir(kok, "Iz", iz_malzeme()); var G := Ser.new(); G.hf = hf; golge_ser(G, D["cadir"], true); golge_ser(G, D["esya"], false); G.bitir(kok, "Golge", iz_malzeme()); etek_ser(kok, D["cadir"] + D["esya"], hf, D["ates"])

## Obaları birbirine bağlayan yollar (en kısa ağaç): her obanın girişinden en yakın obanın girişine, çadırlara değmeden. L: oba() sonuçları. Dönen: [PackedVector2Array]
static func yollar(kok: Node3D, L: Array, hf: Callable, en := 0.95, enuzun := 95.0) -> Array:
	var U: Array = []; var H: Array = []; var o: Array = []
	for D: Dictionary in L:
		var g: Array = []
		for q: Array in D["iz"]["yol"]:
			if float(q[1]) <= 0.9: continue
			var z: PackedVector2Array = q[0]; var m := z.size(); g.append([z[m - 1], z[maxi(m - 6, 0)], 1.0]); g.append([z[int(m * 0.66)], z[int(m * 0.66)], 0.0])
			if D["iz"]["yol"][0] == q and z[0].distance_to(z[m - 1]) > 30.0: g.append([z[0], z[mini(5, m - 1)], 1.0])
		U.append(g)
		for q: Array in D["cadir"] + D["esya"]: H.append(_iz(q[0], q[1], 0.3))
	if L.size() < 2: return o
	var S := Ser.new(); S.hf = hf; var icte := [0]
	while icte.size() < L.size():
		var iyi := [INF]
		for i: int in icte:
			for j in L.size():
				if j in icte: continue
				for a: Array in U[i]:
					for b: Array in U[j]:
						var ab: Vector2 = (b[0] as Vector2) - (a[0] as Vector2); var d := ab.length(); ab /= maxf(d, 0.01); d *= 1.0 + float(a[2]) * 0.9 * (1.0 - ((a[0] as Vector2) - (a[1] as Vector2)).normalized().dot(ab)) + float(b[2]) * 0.9 * (1.0 + ((b[0] as Vector2) - (b[1] as Vector2)).normalized().dot(ab)) + (0.35 if float(a[2]) + float(b[2]) < 1.5 else 0.0)
						if d < iyi[0]: iyi = [d, a, b, j]
		icte.append(iyi[3]); var a: Array = iyi[1]; var b: Array = iyi[2]
		var A0: Vector2 = a[0]; var B0: Vector2 = b[0]; var uzk := A0.distance_to(B0)
		if uzk > enuzun: continue
		var da: Vector2 = (A0 - (a[1] as Vector2)).normalized(); var db: Vector2 = (B0 - (b[1] as Vector2)).normalized(); var enaz := 1 << 30; var sec := PackedVector2Array(); var yn := (B0 - A0).normalized(); da = da if da.length() > 0.5 else yn; db = db if db.length() > 0.5 else -yn; var dk := Vector2(yn.y, -yn.x)
		for q: float in [0.10, -0.12, 0.24, -0.26, 0.42, -0.45, 0.7, -0.7]:
			var u := uzk; var Y := _yumusat([a[1], A0, A0 + da * minf(4.0, u * 0.25), (A0 + B0) * 0.5 + dk * u * q, B0 + db * minf(4.0, u * 0.25), B0, b[1]], 1.2); var carp := 0
			for i in range(0, Y.size() - 2, 2):
				var g := _serit(Y[i], Y[i + 2], en * 0.6)
				for h: PackedVector2Array in H:
					if not Geometry2D.intersect_polygons(g, h).is_empty(): carp += 1
			if carp < enaz: enaz = carp; sec = Y
			if carp == 0: break
		S.serit(sec, en, 2.5, 2.5); o.append(sec)
	S.bitir(kok, "ObaYollari", iz_malzeme()); return o

## P10'un aşınma maskesi (R yol): izlerin altına yumuşak toprak serer, çalıların patika ve çadır içinde bitmesini önler. liste: oba() sözlükleri, yol: yollar() çıktısı
static func maske(liste: Array, yol: Array, alan: Rect2, m_px := 1.0, guc := 0.20) -> Image:
	var w := clampi(int(ceil(alan.size.x / m_px)), 4, 2048); var h := clampi(int(ceil(alan.size.y / m_px)), 4, 2048); var im := Image.create(w, h, false, Image.FORMAT_RGBA8); var px := Vector2(w / alan.size.x, h / alan.size.y); var K: Array = []
	for D: Dictionary in liste:
		for q: Array in D["iz"]["yuva"]: K.append([q[0], maxf(q[1], q[2]) * 0.85])
		for q: Array in D["cadir"]: var b := _bicim(q[0]); K.append([Vector2(q[1].origin.x, q[1].origin.z), maxf(float(b[0]) * q[1].basis.x.length(), float(b[1]) * q[1].basis.z.length()) + 1.0])
		for q: Array in D["esya"]: var b := _bicim(q[0]); K.append([Vector2(q[1].origin.x, q[1].origin.z), maxf(b[0], b[1]) + 0.8])
		for q: Array in D["iz"]["yol"]:
			for p: Vector2 in q[0]: K.append([p, float(q[1]) + 0.7])
	for L: PackedVector2Array in yol:
		for p in L: K.append([p, 1.7])
	for q: Array in K:
		var c := ((q[0] as Vector2) - alan.position) * px; var ry := maxf(float(q[1]) * px.x, 0.8)
		for y in range(maxi(int(c.y - ry), 0), mini(int(c.y + ry) + 1, h)):
			for x in range(maxi(int(c.x - ry), 0), mini(int(c.x + ry) + 1, w)):
				var g := guc * (1.0 - smoothstep(0.6, 1.0, Vector2(x + 0.5 - c.x, y + 0.5 - c.y).length() / ry)); if g > im.get_pixel(x, y).r: im.set_pixel(x, y, Color(g, 0, 0, 0))
	return im

## Oyunun zemin malzemesi (P10 zemin3d) verilirse izler onun toprak, yol ve çakıl katmanlarını okur; verilmezse kendi atlas gözüne düşer
static func zemin(m: ShaderMaterial) -> void:
	var z := iz_malzeme(); var t: Variant = m.get_shader_parameter("d_renk"); z.set_shader_parameter("z_var", 1.0 if t is TextureLayered else 0.0); if not (t is TextureLayered): return
	z.set_shader_parameter("z_renk", t); z.set_shader_parameter("z_normal", m.get_shader_parameter("d_normal"))
	for k: String in ["c_toprak", "c_cakil"]:
		if m.get_shader_parameter(k) != null: z.set_shader_parameter(k, m.get_shader_parameter(k))

static func iz_malzeme() -> ShaderMaterial:
	if _izmat == null: _izmat = ShaderMaterial.new(); _izmat.shader = IZ; _izmat.set_shader_parameter("renk", (P.malzeme("esya") as ShaderMaterial).get_shader_parameter("renk")); _izmat.render_priority = -8
	for k in ["gok_ust", "gok_ufuk", "yer_sekme", "poz", "son", "islak", "gunes_yon", "golge_k", "golge_m"]:
		var v: Variant = (P.malzeme("esya") as ShaderMaterial).get_shader_parameter(k)
		if v != null: _izmat.set_shader_parameter(k, v)
	return _izmat

static func _alev() -> ArrayMesh:
	if _alevag == null:
		var v := PackedVector3Array(); var u := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); _alevmat = ShaderMaterial.new(); _alevmat.shader = ALEV
		for i in 4:
			var a := PI * i / 4.0 + 0.3; var d := Vector3(cos(a), 0, sin(a)) * (0.42 if i % 2 == 0 else 0.34); var o := Vector3(sin(i * 2.1), 0, cos(i * 1.7)) * 0.10; var b := 0.95 - 0.16 * (i % 3); var k := v.size()
			for q: Array in [[-1, 0], [1, 0], [1, 1], [-1, 1]]: v.append(o + d * float(q[0]) + Vector3(0, b * float(q[1]), 0)); u.append(Vector2(float(q[0]) * 0.5 + 0.5, q[1])); c.append(Color(i * 0.27, 0, 0))
			ix.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
		var t := v.size()      # hale: göze dönen yumuşak daire (yalnız gece), COLOR.g = 1
		for q: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: v.append(Vector3(0, 0.45, 0)); u.append(Vector2(float(q[0]) * 0.5 + 0.5, float(q[1]) * 0.5 + 0.5)); c.append(Color(0, 1, 0))
		ix.append_array([t, t + 1, t + 2, t, t + 2, t + 3])
		var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_TEX_UV] = u; ar[Mesh.ARRAY_COLOR] = c; ar[Mesh.ARRAY_INDEX] = ix; _alevag = ArrayMesh.new(); _alevag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); _alevag.custom_aabb = AABB(Vector3(-4, -3, -4), Vector3(8, 8, 8))
	return _alevag
