extends RefCounted
## G30d ölçütleri (studyo30d ve bolum_kare30d ortak). G30c'nin olcu30c'si üstüne:
##  - zeglen: boyunduruğun zeğlen çapı, alt bağ çapı, çerçeve dış genişliği / baş genişliği, alt bağın gerdandan öne
##    taşması (kanca), alt bağın yerden yüksekliği, kirişin alt yüzü ile boyun üstü arası (DÜZELTME 3).
##  - ok: tek ağ / tek malzeme / üç düzlemli eşleme, ek yeri sapması, kalınlık oranı, uç–halka, ok–öküz kutusu (DÜZELTME 6).
##  - deve_ag: kenar uzaması, ince bacak kesiti (DÜZELTME 15).
##  - kuyruk: püskül yüksekliği, zemin altı, ilk–son parça açısı (DÜZELTME 16).
##  - piksel: maske, L*, ton, S, ΔE, bağlı leke sayısı.

const OLCU := preload("res://tests/_hayvan30b/olcu.gd")
const O30C := preload("res://tests/_hayvan30c/olcu30c.gd")


# ---------------------------------------------------------------- boyunduruk (zeğlen + alt bağ)

## by: boyunduruk kökü (BoyundurukKok); okuzler: HayvanModel'ler. Her kayış (KayisL/R) için sözlük.
static func zeglen(by: Node3D, okuzler: Array, zemin := 0.0) -> Array:
	var out: Array = []
	var kiris := by.get_node_or_null("Kiris") as MeshInstance3D
	for ad in ["KayisL", "KayisR"]:
		var kn := by.get_node_or_null(ad) as MeshInstance3D
		if kn == null:
			continue
		var kp := OLCU.ag_koseler(kn)
		if kp.is_empty():
			continue
		# öküz: kayışın ortasına en yakın boyunduruk noktası
		var kab := AABB(kp[0], Vector3.ZERO)
		for p in kp:
			kab = kab.expand(p)
		var hm: HayvanModel = null
		var en := INF
		for o: Node in okuzler:
			var h := o as HayvanModel
			if h == null:
				continue
			var w := h.global_transform * h.boyunduruk_noktasi()
			var d := Vector2(w.x - kab.get_center().x, w.z - kab.get_center().z).length()
			if d < en:
				en = d
				hm = h
		if hm == null:
			continue
		# öküzün yereline (x yana, y yukarı, z ileri)
		var inv := hm.global_transform.affine_inverse()
		var L := PackedVector3Array()
		for p in kp:
			L.append(inv * p)
		var lab := AABB(L[0], Vector3.ZERO)
		for q in L:
			lab = lab.expand(q)
		var xc := lab.get_center().x
		var ymin := lab.position.y
		# alt bağ: ortadaki (|x − xc| < 3 cm) köşeler; çapı y aralığı
		var by0 := INF
		var by1 := -INF
		for q in L:
			if absf(q.x - xc) < 0.03:
				by0 = minf(by0, q.y)
				by1 = maxf(by1, q.y)
		# zeğlen: alt bağın üstünde (alt bağ üstü + 4 cm … kirişin 4 cm altı), iki küme (x < xc, x ≥ xc): çap x aralığı
		var cap: Array = []
		for yan in [-1.0, 1.0]:
			var x0 := INF
			var x1 := -INF
			var z0 := INF
			var z1 := -INF
			for q in L:
				if q.y < by1 + 0.04 or q.y > lab.end.y - 0.04 or signf(q.x - xc) != yan:
					continue
				x0 = minf(x0, q.x)
				x1 = maxf(x1, q.x)
				z0 = minf(z0, q.z)
				z1 = maxf(z1, q.z)
			cap.append(Vector2(x1 - x0, z1 - z0))
		# baş genişliği: baş zincirine bağlı derili köşelerin x aralığı (öküz yereli)
		var bas := {}
		for b: int in hm.O.get("bas", []):
			bas[b] = true
		var bacak := {}
		for z: String in hm.O.get("bacak", {}):
			for b: int in hm.O["bacak"][z]:
				bacak[b] = true
		var dk := OLCU.deri_kemik(hm)
		var bx0 := INF
		var bx1 := -INF
		var deri: Array = []
		for e: Array in dk:
			var q: Vector3 = inv * (e[0] as Vector3)
			if bas.has(e[1]):
				bx0 = minf(bx0, q.x)
				bx1 = maxf(bx1, q.x)
			if not bacak.has(e[1]):
				deri.append(q)
		# kanca: alt bağın en öndeki noktası − aynı yükseklik bandındaki (bağın ortası −3 … +12 cm) orta hattaki
		# (|x − xc| < 8 cm) derinin en öndeki noktası (bağın z'sinin ±35 cm'si)
		var bag_z := -INF
		var bag_zc := 0.0
		var nb := 0
		for q in L:
			if q.y < by1 + 0.005:
				bag_z = maxf(bag_z, q.z)
				bag_zc += q.z
				nb += 1
		bag_zc /= maxi(nb, 1)
		var bag_y := (by0 + by1) * 0.5
		var deri_z := -INF
		var boyun_ust := -INF
		for q: Vector3 in deri:
			if absf(q.x - xc) < 0.08 and q.y > bag_y - 0.03 and q.y < bag_y + 0.12 and absf(q.z - bag_zc) < 0.35:
				deri_z = maxf(deri_z, q.z)
			if absf(q.x - xc) < 0.06 and absf(q.z - bag_zc) < 0.06:
				boyun_ust = maxf(boyun_ust, q.y)
		# kiriş alt yüzü (bu öküzün boynunun üstünde): kiriş köşelerinden |x − xc| < 6 cm, |z − bağın z'si| < 15 cm en alçağı
		var kiris_alt := INF
		if kiris:
			for p in OLCU.ag_koseler(kiris):
				var q := inv * p
				if absf(q.x - xc) < 0.06 and absf(q.z - bag_zc) < 0.15:
					kiris_alt = minf(kiris_alt, q.y)
		var bag_yer := INF
		for p in kp:
			if (inv * p).y < by1 + 0.005:
				bag_yer = minf(bag_yer, p.y - zemin)
		out.append({"ad": ad, "zeglen_cap_cm": [(cap[0] as Vector2).x * 100.0, (cap[1] as Vector2).x * 100.0], "zeglen_derin_cm": [(cap[0] as Vector2).y * 100.0, (cap[1] as Vector2).y * 100.0],
			"bag_cap_cm": (by1 - by0) * 100.0, "cerceve_cm": lab.size.x * 100.0, "bas_cm": (bx1 - bx0) * 100.0,
			"kanca_cm": (bag_z - deri_z) * 100.0 if deri_z > -INF else 999.0, "bag_yer_cm": bag_yer * 100.0,
			"kiris_boyun_cm": (kiris_alt - boyun_ust) * 100.0 if kiris_alt < INF and boyun_ust > -INF else 999.0, "hm": hm})
	return out


# ---------------------------------------------------------------- ok

## ok_node: ThraceRoad.ok_uzat düğümü (OkKok; G30c'de OkUzanti), w: araba düğümü, halka: boyunduruk halkasının dünya
## noktası, okuzler: HayvanModel'ler
static func ok(ok_node: Node3D, w: Node3D, halka: Vector3, okuzler: Array) -> Dictionary:
	var out := {}
	var mis: Array = ok_node.find_children("*", "MeshInstance3D", true, false)
	out["ag_n"] = mis.size()
	var tri := 0
	var mat_ayni := false
	var mat_ok: Material = null
	for c in mis:
		var mi := c as MeshInstance3D
		mat_ok = mi.get_active_material(0)
		if mat_ok is BaseMaterial3D and (mat_ok as BaseMaterial3D).uv1_triplanar:
			tri += 1
	for c in w.find_children("*", "MeshInstance3D", true, false):
		if c.get_parent() != null and String(c.get_parent().get_meta("gmodel", "")) == "kagni2":
			mat_ayni = (c as MeshInstance3D).get_active_material(0) == mat_ok
			break
	out["ucduzlem"] = tri
	out["malzeme_ayni"] = mat_ayni
	if mis.is_empty():
		return out
	var om := mis[0] as MeshInstance3D
	# yalnız dizindeki köşeler (G30d oku kağnının köşe dizisini paylaşır, dizini yalnız okun üçgenleri)
	var arr := om.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ixs = arr[Mesh.ARRAY_INDEX]
	var kul := {}
	if ixs is PackedInt32Array and not (ixs as PackedInt32Array).is_empty():
		for k in ixs:
			kul[k] = true
	else:
		for k in v.size():
			kul[k] = true
	var P := PackedVector3Array()
	var V := PackedVector3Array()
	for k in kul:
		P.append(om.global_transform * v[k])
		V.append(v[k])
	var a := ok_node.global_position
	var u: Vector3 = ok_node.to_global(ok_node.get_meta("uc", Vector3.ZERO))
	var ax := (u - a)
	var L := ax.length()
	var axn := ax / maxf(L, 1e-4)
	# ek yeri: orta noktanın (t 0,45..0,55 köşelerinin ortası) kök–uç doğrusundan sapması
	var mid := Vector3.ZERO
	var nm := 0
	var r0 := 0.0
	var r_l := 0.0
	for p in P:
		var t := (p - a).dot(axn) / maxf(L, 1e-4)
		if t > 0.45 and t < 0.55:
			mid += p
			nm += 1
		if t < 0.1:
			r0 = maxf(r0, ((p - a) - axn * (p - a).dot(axn)).length())
	# ek yeri / tek doğru: okun gövdesindeki (t 0,15..0,9) köşelerin kök–uç doğrusuna dik uzaklığının en büyüğü − kök
	# kesitinin yarıçapı (düz tek parça okta ≈ 0; kırık açıda okun kendisi doğrudan uzaklaşır). Ok seyrek köşeli: orta
	# noktada köşe olmayabilir
	var en_dik := 0.0
	for p in P:
		var t := (p - a).dot(axn) / maxf(L, 1e-4)
		if t > 0.15 and t < 0.9:
			en_dik = maxf(en_dik, ((p - a) - axn * (p - a).dot(axn)).length())
	out["sapma_cm"] = maxf(en_dik - r0, 0.0) * 100.0
	var _m := [mid, nm]
	# kalınlık: kök kesiti (dünya) / aynı köşelerin ok yerelindeki (ölçeksiz: kağnının kendi oku) kesiti
	# ok yereli: G30d'de z ekseni okun boyu (kök 0); G30c'nin silindirinde y ekseni
	var ek := 2 if om.mesh is ArrayMesh else 1
	var zmin := INF
	var zmax := -INF
	for q in V:
		zmin = minf(zmin, q[ek])
		zmax = maxf(zmax, q[ek])
	for q in V:
		if q[ek] < zmin + (zmax - zmin) * 0.1:
			var qq := q
			qq[ek] = 0.0
			r_l = maxf(r_l, qq.length())
	out["kalinlik_oran"] = r0 / maxf(r_l, 1e-4)
	out["kalinlik_cm"] = r0 * 200.0
	out["uc_halka_cm"] = u.distance_to(halka) * 100.0
	out["boy_m"] = L
	# ok–öküz: okun köşelerinin öküzlerin derili köşe kutusuna (öküz yerelinde AABB) uzaklığı, en küçük
	var en := INF
	for o: Node in okuzler:
		var hm := o as HayvanModel
		if hm == null:
			continue
		var inv := hm.global_transform.affine_inverse()
		var dk := OLCU.deri_kemik(hm)
		if dk.is_empty():
			continue
		var bb := AABB(inv * (dk[0][0] as Vector3), Vector3.ZERO)
		for e: Array in dk:
			bb = bb.expand(inv * (e[0] as Vector3))
		for p in P:
			var q := inv * p
			var c := Vector3(clampf(q.x, bb.position.x, bb.end.x), clampf(q.y, bb.position.y, bb.end.y), clampf(q.z, bb.position.z, bb.end.z))
			en = minf(en, c.distance_to(q))
	out["okuz_cm"] = en * 100.0
	return out


# ---------------------------------------------------------------- yatan deve (pişmiş ağ)

## P yat, P0 dur köşeleri; ix dizin. Kenar uzaması (en büyük yat/dur kenar oranı; dur kenarı ≥ 5 mm) ve oranı 2,5'i aşan
## kenar sayısı; ince bacak kesiti: bacak köşeleri (P0.y < kb) dur pozundaki yükseklik dilimlerine (2 cm) ve dört sütuna
## ayrılır, her dilimin yat pozundaki kesiti (dilim ortalamasından en uzak köşe × 2) 1 cm'nin altındaysa sayılır.
static func deve_ag(P: PackedVector3Array, P0: PackedVector3Array, ix: PackedInt32Array, kb: float, orta: float) -> Dictionary:
	var en := 0.0
	var asan := 0
	var gor := {}
	for t in range(0, ix.size() - 2, 3):
		for j in 3:
			var a: int = ix[t + j]
			var b: int = ix[t + (j + 1) % 3]
			var key := mini(a, b) * 1000003 + maxi(a, b)
			if gor.has(key):
				continue
			gor[key] = true
			var l0 := P0[a].distance_to(P0[b])
			if l0 < 0.005:
				continue
			var r := P[a].distance_to(P[b]) / l0
			en = maxf(en, r)
			if r > 2.5:
				asan += 1
	var dil := {}
	for i in P0.size():
		var q := P0[i]
		if q.y >= kb:
			continue
		var g := (1 if q.x > 0.0 else 0) + (2 if q.z > orta else 0)
		var k := g * 1000 + int(q.y / 0.02)
		if not dil.has(k):
			dil[k] = []
		(dil[k] as Array).append(i)
	var ince := 0
	for k in dil:
		var l: Array = dil[k]
		if l.size() < 6:
			continue
		var c := Vector3.ZERO
		for i: int in l:
			c += P[i]
		c /= l.size()
		var r := 0.0
		for i: int in l:
			r = maxf(r, P[i].distance_to(c))
		if r * 2.0 < 0.01:
			ince += 1
	return {"uzama_en": en, "uzama_asan": asan, "ince_kesit": ince, "dilim": dil.size()}


# ---------------------------------------------------------------- yatan öküz kuyruğu

## Kuyruk zinciri (adlı ya da adsız) ve uç kemiğine bağlı köşeler: püskülün en alçak köşesi (cm, zeminden), zemin altı
## köşe, ilk ve son parça arası açı (derece)
static func kuyruk(hm: HayvanModel, zemin := 0.0) -> Dictionary:
	var kz: Array = hm.O.get("kuyruk", [])
	if kz.is_empty():
		kz = hm.O.get("kuyruk_adsiz", [])
	var zin: Array = kz.duplicate()
	# zincirin çocukları (uç)
	var degisti := true
	while degisti and hm.skel:
		degisti = false
		for b in hm.skel.get_bone_count():
			if not zin.has(b) and zin.has(hm.skel.get_bone_parent(b)):
				var bz := false
				for z: String in hm.O.get("bacak", {}):
					if (hm.O["bacak"][z] as Array).has(b):
						bz = true
				if not bz:
					zin.append(b)
					degisti = true
	if zin.is_empty():
		return {"n": 0}
	var pts: Array = []
	for b: int in zin:
		pts.append(hm.skel.global_transform * HayvanModel.kemik_kuresel(hm.skel, b).origin)
	var son: int = zin[-1]
	var dk := OLCU.deri_kemik(hm)
	var alt := INF
	var alti := 0
	var zinset := {}
	for b: int in zin:
		zinset[b] = true
	for e: Array in dk:
		if e[1] == son or (zinset.has(e[1]) and e[1] == zin[-1]):
			alt = minf(alt, (e[0] as Vector3).y - zemin)
		if zinset.has(e[1]) and (e[0] as Vector3).y - zemin < -0.005:
			alti += 1
	var aci := 0.0
	if pts.size() >= 3:
		var d0: Vector3 = (pts[1] as Vector3) - (pts[0] as Vector3)
		var d1: Vector3 = (pts[-1] as Vector3) - (pts[-2] as Vector3)
		aci = rad_to_deg(d0.angle_to(d1))
	elif pts.size() == 2:
		aci = 0.0
	# püskül: zincirin ucu (son kemiğe bağlı köşe bulunamadıysa en derin zincir köşesi)
	if alt == INF:
		for e: Array in dk:
			if zinset.has(e[1]):
				alt = minf(alt, (e[0] as Vector3).y - zemin)
	return {"n": zin.size(), "puskul_cm": alt * 100.0, "alti": alti, "aci": aci}


# ---------------------------------------------------------------- piksel

## Fark maskesi (iki kare arasında kanal toplamı farkı > esik)
static func maske(a: Image, b: Image, esik := 0.06) -> PackedByteArray:
	var W := a.get_width()
	var H := a.get_height()
	var m := PackedByteArray()
	m.resize(W * H)
	for y in H:
		for x in W:
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			if absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) > esik:
				m[y * W + x] = 1
	return m


static func say(m: PackedByteArray) -> int:
	var n := 0
	for v in m:
		n += v
	return n


## Maskeli ortalama renk (sRGB; maskenin E piksel içerisi), parlaklığın üst yarısı (güneşli yüz) isteğe bağlı
static func ort_renk(im: Image, m: PackedByteArray, ust_yari := false, E := 2) -> Dictionary:
	var W := im.get_width()
	var H := im.get_height()
	var cs: Array = []
	for y in range(E, H - E, 2):
		for x in range(E, W - E, 2):
			if m[y * W + x] == 0 or m[y * W + x - E] == 0 or m[y * W + x + E] == 0 or m[(y - E) * W + x] == 0 or m[(y + E) * W + x] == 0:
				continue
			cs.append(im.get_pixel(x, y))
	if cs.is_empty():
		return {"n": 0}
	if ust_yari:
		cs.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() > b.get_luminance())
		cs = cs.slice(0, maxi(cs.size() / 2, 1))
	var s := Vector3.ZERO
	var Ls := 0.0
	for c: Color in cs:
		s += Vector3(c.r, c.g, c.b)
		Ls += O30C.lab(c).x
	s /= cs.size()
	var ort := Color(s.x, s.y, s.z)
	var l := O30C.lab(ort)
	return {"n": cs.size(), "renk": ort, "L": Ls / cs.size(), "ton": ort.h * 360.0, "S": ort.s, "lab": l}


## Bağlı leke sayısı (4-komşu), en az `en_az` piksel
static func leke(m: PackedByteArray, W: int, H: int, en_az := 30) -> int:
	var gor := PackedByteArray()
	gor.resize(W * H)
	var n := 0
	for i in W * H:
		if m[i] == 0 or gor[i] == 1:
			continue
		var st: Array = [i]
		gor[i] = 1
		var boy := 0
		while not st.is_empty():
			var k: int = st.pop_back()
			boy += 1
			var x := k % W
			var y := k / W
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var xx := x + d.x
				var yy := y + d.y
				if xx < 0 or yy < 0 or xx >= W or yy >= H:
					continue
				var kk := yy * W + xx
				if m[kk] == 1 and gor[kk] == 0:
					gor[kk] = 1
					st.append(kk)
		if boy >= en_az:
			n += 1
	return n


## Maske içindeki (kenardan E piksel içeride) koyu (L* < esik) piksel oranı; bant: yalnız bu satırların altı
static func ic_koyu(im: Image, m: PackedByteArray, satir0: int, esik := 20.0, E := 3) -> Dictionary:
	var W := im.get_width()
	var H := im.get_height()
	var n := 0
	var k := 0
	for y in range(maxi(satir0, E), H - E):
		for x in range(E, W - E):
			if m[y * W + x] == 0:
				continue
			if m[y * W + x - E] == 0 or m[y * W + x + E] == 0 or m[(y - E) * W + x] == 0 or m[(y + E) * W + x] == 0:
				continue
			n += 1
			if O30C.lab(im.get_pixel(x, y)).x < esik:
				k += 1
	return {"n": n, "koyu": k, "oran": float(k) / maxf(n, 1.0)}
