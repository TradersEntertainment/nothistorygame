extends RefCounted
## G30c ölçütleri (studyo30c ve bolum_kare30c ortak). G30b'nin olcu.gd'si (aynen) üstüne:
##  - yatis2: yatan hayvanın (canlı HayvanModel ya da pişmiş ağ) karın, toynak, sağrı, kuyruk, zemin altı, ters/yozlaşmış
##    üçgen ölçüleri (DÜZELTME 2-3).
##  - zincir2: halka boyu, tel kalınlığı, açıklık başına sarkma, kutu içi örnek (DÜZELTME 4).
##  - kol: boyunduruk kayışının gerdana girmesi, kol çerçevesi genişliğinin boyun kesitine oranı, alt çıtanın boynun
##    altından geçmesi (DÜZELTME 6).
##  - renk_lab: maskeli hayvan piksellerinin CIELAB ölçüleri (DÜZELTME 7).

const OLCU := preload("res://tests/_hayvan30b/olcu.gd")


# ---------------------------------------------------------------- yatış

## Üçgen listesi (dünya köşeleri + baskın kemik) derili modelden: [[p0,p1,p2], [k0,k1,k2]] ve köşe normalleri
static func deri_ucgen(kok: Node) -> Array:
	var out: Array = []
	for c in kok.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.skin == null:
			continue
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if skel == null:
			continue
		var G := HayvanModel.kuresel(skel)
		var bx: Array[Transform3D] = []
		var bb: Array = []
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = skel.find_bone(mi.skin.get_bind_name(b))
			bb.append(bi)
			bx.append(skel.global_transform * G[maxi(bi, 0)] * mi.skin.get_bind_pose(b))
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			if arr.size() <= Mesh.ARRAY_WEIGHTS or not (arr[Mesh.ARRAY_BONES] is PackedInt32Array):
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
			var bpv := bo.size() / maxi(v.size(), 1)
			var P := PackedVector3Array()
			var N := PackedVector3Array()
			var K := PackedInt32Array()
			P.resize(v.size())
			N.resize(v.size())
			K.resize(v.size())
			for k in v.size():
				var p := Vector3.ZERO
				var n := Vector3.ZERO
				var top := 0.0
				var bw := -1.0
				var bm := 0
				for j in bpv:
					var w := we[k * bpv + j]
					if w > 0.0:
						p += (bx[bo[k * bpv + j]] * v[k]) * w
						if k < nr.size():
							n += (bx[bo[k * bpv + j]].basis * nr[k]) * w
						top += w
					if w > bw:
						bw = w
						bm = bo[k * bpv + j]
				P[k] = p / maxf(top, 1e-6)
				N[k] = n.normalized()
				K[k] = bb[bm]
			if ix.is_empty():
				for k in v.size():
					ix.append(k)
			out.append({"P": P, "N": N, "K": K, "ix": ix})
	return out


## Ters/yozlaşmış üçgen sayısı: sarım normali köşe normallerinin ortalamasına ters (< −0,3) ya da alan ~0 (köşeleri
## dinlenmede ayrık). P, N: köşe dizileri; ix dizin. P0: dinlenme köşeleri (aynı sıra; yozlaşmanın tabanı) ya da boş.
static func ucgen_bozuk(P: PackedVector3Array, N: PackedVector3Array, ix: PackedInt32Array, P0: PackedVector3Array) -> Vector2i:
	var ters := 0
	var yoz := 0
	for t in range(0, ix.size() - 2, 3):
		var a := P[ix[t]]
		var b := P[ix[t + 1]]
		var c := P[ix[t + 2]]
		var fn := (b - a).cross(c - a)
		var alan := fn.length() * 0.5
		var alan0 := 0.0               # dinlenme yoksa yozlaşma yalnız sıfır alan (1e-8 m²)
		if P0.is_empty() and alan < 1e-8:
			yoz += 1
			continue
		if not P0.is_empty():
			alan0 = (P0[ix[t + 1]] - P0[ix[t]]).cross(P0[ix[t + 2]] - P0[ix[t]]).length() * 0.5
		if alan0 > 2e-6 and alan < alan0 * 0.04:
			yoz += 1
			continue
		# Godot önyüzü saat yönü: sarım normali (b−a)×(c−a) köşe normalinin TERSİ yönündedir; aynı yöndeyse üçgen ters dönmüş
		if N.size() > 0 and alan > 1e-9:
			var nn := N[ix[t]] + N[ix[t + 1]] + N[ix[t + 2]]
			if nn.length() > 0.5 and fn.normalized().dot(nn.normalized()) > 0.3:
				ters += 1
	return Vector2i(ters, yoz)


## Yatış ölçüsü (canlı HayvanModel): zemin y. Satır alanları:
##  karin_cm: karın bölgesinin (bacak/baş/kuyruk dışı, ön ile arka bacak arası, gövdenin orta %60'ı) en alçak köşesi
##  toynak_cm: her bacak zincirinin son kemiğine bağlı köşelerin en alçağı, dördünün en büyüğü (zeminden)
##  sagri_oran: sağrı (arka bacak üstünde gövdenin en yükseği) / ayakta cidago (H)
##  kuyruk_cm: kuyruk zincirinin son kemiğine bağlı köşelerin en alçağı
##  alt_n: zeminin 0,5 cm altındaki köşe sayısı; ters, yoz: dinlenmeye göre bozulan üçgen (dinlenmedekiler çıkarılmış)
static func yatis2(hm: HayvanModel, zemin: float) -> Dictionary:
	var O := hm.O
	var bz := {}
	var son := {}
	for z: String in O.get("bacak", {}):
		var ch: Array = O["bacak"][z]
		for b: int in ch:
			bz[b] = z
		son[ch[-1]] = z
		if ch.size() >= 2:
			son[ch[-2]] = z
	var bas := {}
	for b: int in O.get("bas", []):
		bas[b] = true
	var kuy := {}
	var kz: Array = O.get("kuyruk", [])
	if kz.is_empty():
		kz = O.get("kuyruk_adsiz", [])
	for b: int in kz:
		kuy[b] = true
	var kuy_son: int = kz[-1] if not kz.is_empty() else -1
	# kuyruk zincirinin çocukları (adsız kuyrukta ucun kemiği zincirde değil): en derindeki uç
	var degisti := true
	while degisti and hm.skel:
		degisti = false
		for b in hm.skel.get_bone_count():
			if not kuy.has(b) and kuy.has(hm.skel.get_bone_parent(b)) and not bz.has(b):
				kuy[b] = true
				kuy_son = b
				degisti = true
	var ab := deri_ucgen(hm)
	var on_z: float = float(O["on_z"]) * hm.olcek * signf(float(O["ileri"]))
	var arka_z: float = float(O["arka_z"]) * hm.olcek * signf(float(O["ileri"]))
	var karin := INF
	var toy := {}
	var sagri := -INF
	var kuyruk := INF
	var alt_n := 0
	var alt_g := {}
	var ters := 0
	var yoz := 0
	for s: Dictionary in ab:
		var P: PackedVector3Array = s["P"]
		var K: PackedInt32Array = s["K"]
		for k in P.size():
			var w := P[k]
			var l := hm.to_local(w)
			var y := w.y - zemin
			var b := K[k]
			if y < -0.005:
				alt_n += 1
				var g := "bacak" if bz.has(b) else ("bas" if bas.has(b) else ("kuyruk" if kuy.has(b) else "govde"))
				alt_g[g] = int(alt_g.get(g, 0)) + 1
			if son.has(b):
				toy[son[b]] = minf(float(toy.get(son[b], INF)), y)
			if b == kuy_son:
				kuyruk = minf(kuyruk, y)
			if bz.has(b) or bas.has(b) or kuy.has(b):
				continue
			var u := inverse_lerp(arka_z, on_z, l.z)
			if u > 0.2 and u < 0.8 and absf(l.x) < hm.H * 0.25:
				karin = minf(karin, y)
			if u > -0.15 and u < 0.2:
				sagri = maxf(sagri, y)
		var bz2 := ucgen_bozuk(P, s["N"], s["ix"], PackedVector3Array())
		ters += bz2.x
		yoz += bz2.y
	var tmax := -INF
	var ts := ""
	for z: String in toy:
		tmax = maxf(tmax, float(toy[z]))
		ts += " %s=%.1f" % [z.replace("Limb", "").replace("_", ""), float(toy[z]) * 100.0]
	return {"karin_cm": karin * 100.0, "toynak_cm": tmax * 100.0, "toynaklar": ts, "sagri_oran": sagri / maxf(hm.H, 0.01),
		"sagri_cm": sagri * 100.0, "kuyruk_cm": kuyruk * 100.0 if kuyruk < INF else -1.0, "alt_n": alt_n, "alt_g": alt_g, "ters": ters, "yoz": yoz}


## Pişmiş (iskeletsiz) yatan ağ: P yat köşeleri, P0 aynı sıradaki dinlenme (dur) köşeleri, sınıflama dinlenmeden: bacak
## (P0.y < karin), toynak (P0.y < 6 cm), karın bölgesi (karin ≤ P0.y < karin + 12 cm, orta %60), sağrı (arka bacak
## üstü), kuyruk (P0 en arkadaki %3). on_z/arka_z host metresi, H cidago, karin m.
static func yatis_ag(P: PackedVector3Array, P0: PackedVector3Array, N: PackedVector3Array, ix: PackedInt32Array, on_z: float, arka_z: float,
		H: float, karin_m: float) -> Dictionary:
	var karin := INF
	var toy := -INF
	var toy_l := [INF, INF, INF, INF]
	var sagri := -INF
	var alt_n := 0
	var zmin := INF
	for q in P0:
		zmin = minf(zmin, q.z)
	for k in P.size():
		var p := P[k]
		var q := P0[k]
		if p.y < -0.005:
			alt_n += 1
		var u := inverse_lerp(arka_z, on_z, q.z)
		if q.y < 0.06:
			var i := (0 if u > 0.5 else 2) + (0 if q.x < 0.0 else 1)
			toy_l[i] = minf(toy_l[i], p.y)
		if q.y >= karin_m and q.y < karin_m + 0.12 and u > 0.2 and u < 0.8:
			karin = minf(karin, p.y)
		if q.y > karin_m and u > -0.15 and u < 0.2:
			sagri = maxf(sagri, p.y)
	for t: float in toy_l:
		if t < INF:
			toy = maxf(toy, t)
	var bz := ucgen_bozuk(P, N, ix, P0)
	return {"karin_cm": karin * 100.0, "toynak_cm": toy * 100.0, "sagri_oran": sagri / maxf(H, 0.01), "alt_n": alt_n, "ters": bz.x, "yoz": bz.y,
		"en_alt_cm": _en_alt(P) * 100.0}


static func _en_alt(P: PackedVector3Array) -> float:
	var e := INF
	for p in P:
		e = minf(e, p.y)
	return e


# ---------------------------------------------------------------- zincir

## Zincir (Stage.chain MultiMesh): halka boyu ve tel (örnek ölçeği × torus ölçüsü), açıklık başına sarkma (uçlar `uclar`
## dünya noktaları, sırayla: her ardışık çift bir açıklık), kutu içi örnek (verilen öküz düğümlerinin gövde kutusu:
## HayvanModel dinlenme kutusu, yerel; zincir örneğinin merkezi içindeyse sayılır).
static func zincir2(mmi: MultiMeshInstance3D, uclar: Array, okuzler: Array) -> Dictionary:
	var mm := mmi.multimesh
	var link := float(mmi.get_meta("chain", 0.09))
	var tm := mm.mesh as TorusMesh
	var dis := tm.outer_radius if tm else 0.5
	var ic := tm.inner_radius if tm else 0.3
	var halka := link * 1.55 * dis * 2.0
	var tel := link * (dis - ic)
	var pts: Array = []
	for i in mm.instance_count:
		pts.append(mmi.global_transform * mm.get_instance_transform(i).origin)
	var sark: Array = []
	for j in uclar.size() - 1:
		var a: Vector3 = uclar[j]
		var b: Vector3 = uclar[j + 1]
		var L := a.distance_to(b)
		var en := 0.0
		for p: Vector3 in pts:
			var t := (p - a).dot(b - a) / maxf((b - a).length_squared(), 1e-6)
			if t < 0.02 or t > 0.98:
				continue
			var yan := (p - a.lerp(b, t))
			if Vector2(yan.x, yan.z).length() > 0.5:
				continue
			en = maxf(en, a.lerp(b, t).y - p.y)
		sark.append(en / maxf(L, 0.01))
	var icte := 0
	for o: Node3D in okuzler:
		var hm := o as HayvanModel
		if hm == null:
			for c in o.find_children("*", "HayvanModel", true, false):
				hm = c
				break
		if hm == null:
			continue
		var kb := govde_kutu(hm)
		for p: Vector3 in pts:
			if kb.has_point(hm.to_local(p)):
				icte += 1
	var en_az := 1e9
	for s: float in sark:
		en_az = minf(en_az, s)
	return {"halka_cm": halka * 100.0, "tel_cm": tel * 100.0, "sarkma_en_az": en_az if not sark.is_empty() else 0.0, "sarkma": sark, "icte": icte, "n": pts.size()}


## Öküzün gövde+baş kutusu (yerel): gövde (cidagodan karına, iki yan) ve başın kutusu; boynuzlar dışarıda. Zincir bundan
## geçmemeli (bacak arası, baş ve yüz).
static func govde_kutu(hm: HayvanModel) -> AABB:
	var O := hm.O
	var s := hm.olcek
	var on_z: float = float(O["on_z"]) * s * signf(float(O["ileri"]))
	var arka_z: float = float(O["arka_z"]) * s * signf(float(O["ileri"]))
	var kes: Vector3 = (O.get("boyun_kesit", Vector3(0.11, 0.55, 0.35)) as Vector3) * s
	var y0 := float(O.get("karin", 0.6)) * s
	var bz := hm.boyunduruk_noktasi().z
	# gövde: arka bacaktan boyun noktasının 0,5 m önüne (baş), yarı genişlik boyun kesitinin 1,6 katı, karından sırta
	return AABB(Vector3(-kes.x * 1.6, y0 - 0.25, arka_z - 0.2), Vector3(kes.x * 3.2, hm.H - y0 + 0.25, (bz + 0.5) - (arka_z - 0.2)))


# ---------------------------------------------------------------- boyunduruk kolu

## Kayış kolu ölçüsü (DÜZELTME 6): her öküz için boyunduruk noktası çevresindeki (±12 cm z) deri kesiti (yarı genişlik,
## altı) ile kayış köşeleri: çerçeve_oran = kayışın dış genişliği / (2 × boyun yarı genişliği); girme_cm = deri köşesinin
## kayış iç sınırını aşması (yan) ya da alt çıtanın üstüne taşması (alt); alt_ok = kayışın en alçak köşesi gerdanın altında.
static func kol(by: Node3D, okuzler: Array) -> Array:
	var out: Array = []
	for ad in ["KayisL", "KayisR"]:
		var kn := by.get_node_or_null(ad) as MeshInstance3D
		if kn == null:
			continue
		var kp := OLCU.ag_koseler(kn)
		if kp.is_empty():
			continue
		var kab := AABB(kp[0], Vector3.ZERO)
		for p in kp:
			kab = kab.expand(p)
		# bu kayışın öküzü: boyunduruk noktası kayışın x'ine en yakın
		var hm: HayvanModel = null
		var en := INF
		for o: Node in okuzler:
			var h := o as HayvanModel
			if h == null:
				continue
			var d := absf((h.global_transform * h.boyunduruk_noktasi()).x - kab.get_center().x) + absf((h.global_transform * h.boyunduruk_noktasi()).z - kab.get_center().z)
			if d < en:
				en = d
				hm = h
		if hm == null:
			continue
		var cx := kab.get_center().x
		var cz := kab.get_center().z
		# deri kesiti (kayışın z diliminde)
		var dw := 0.0
		var dalt := INF
		var dk0 := OLCU.deri_kemik(hm)
		var bacak := {}
		for z: String in hm.O.get("bacak", {}):
			for b: int in hm.O["bacak"][z]:
				bacak[b] = true
		var dk: Array = []
		for q: Array in dk0:
			if not bacak.has(q[1]):
				dk.append(q)
		for q: Array in dk:
			var p: Vector3 = q[0]
			if absf(p.z - cz) > maxf(kab.size.z * 0.5, 0.04):
				continue
			dw = maxf(dw, absf(p.x - cx))
			dalt = minf(dalt, p.y)
		# kayışın iç sınırı (y dilimlerinde, 3 cm): iki kol arası; derinin o dilimde iç sınırı aşması (girme)
		var hucre := 0.03
		var ic := {}
		for p in kp:
			var k := roundi(p.y / hucre)
			var e: Array = ic.get(k, [-INF, INF])
			if p.x < cx:
				e[0] = maxf(e[0], p.x)
			else:
				e[1] = minf(e[1], p.x)
			ic[k] = e
		var girme := 0.0
		# G30b kayış ölçüsüyle aynı tanım: yalnız iki kolun ayrık olduğu dilimler (en geniş aralığın %60'ı; alt kavis
		# dilimlerinde aralık kapanır, orada ölçülen alt çıta: alt_ok)
		var en_ara := 0.0
		for k2 in ic:
			var e2: Array = ic[k2]
			if e2[0] > -INF and e2[1] < INF:
				en_ara = maxf(en_ara, float(e2[1]) - float(e2[0]))
		for q: Array in dk:
			var p: Vector3 = q[0]
			if absf(p.z - cz) > kab.size.z * 0.5:
				continue
			var k := roundi(p.y / hucre)
			if ic.has(k):
				var e: Array = ic[k]
				if e[0] == -INF or e[1] == INF or float(e[1]) - float(e[0]) < en_ara * 0.6:
					continue
				if p.x > float(e[0]) and p.x < float(e[1]):
					continue
				if absf(p.x - cx) < (float(e[1]) - float(e[0])) * 0.5 + 0.06:
					girme = maxf(girme, maxf(float(e[0]) - p.x, p.x - float(e[1])))
		out.append({"ad": ad, "cerceve_oran": kab.size.x / maxf(dw * 2.0, 0.01), "girme_cm": girme * 100.0, "kayis_alt": kab.position.y,
			"deri_alt": dalt, "alt_ok": kab.position.y < dalt + 0.01})
	return out


# ---------------------------------------------------------------- renk

static func lab(c: Color) -> Vector3:
	var f := func(u: float) -> float: return u / 12.92 if u <= 0.04045 else pow((u + 0.055) / 1.055, 2.4)
	var r: float = f.call(c.r)
	var g: float = f.call(c.g)
	var b: float = f.call(c.b)
	var X := (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
	var Y := 0.2126 * r + 0.7152 * g + 0.0722 * b
	var Z := (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
	var h := func(t: float) -> float: return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0
	var fx: float = h.call(X)
	var fy: float = h.call(Y)
	var fz: float = h.call(Z)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


static func delta_e(a: Color, b: Color) -> float:
	return lab(a).distance_to(lab(b))


## Maskeli pikseller (hayvan görünür / gizli farkı, dış hattan 4 piksel içeride): en parlak %5'in L* alt sınırı (p95),
## ortalama rengin HSV tonu (derece), HSV S ortancası, a*/b* yerel sapması (5×5 pencere, ortalama). Döner sözlük.
static func renk_lab(im: Image, bos: Image, kutu := Rect2i()) -> Dictionary:
	var W := im.get_width()
	var Hh := im.get_height()
	if kutu.size == Vector2i.ZERO:
		kutu = Rect2i(0, 0, W, Hh)
	var m := PackedByteArray()
	m.resize(W * Hh)
	for y in range(kutu.position.y, kutu.end.y):
		for x in range(kutu.position.x, kutu.end.x):
			var a := im.get_pixel(x, y)
			var b := bos.get_pixel(x, y)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.06:
				var golge := false
				if b.r > 0.02 and b.g > 0.02 and b.b > 0.02:
					var kr := a.r / b.r
					var kg := a.g / b.g
					var kb := a.b / b.b
					golge = kr < 0.97 and absf(kr - kg) < 0.06 and absf(kg - kb) < 0.06
				if not golge:
					m[y * W + x] = 1
	var Ls: Array = []
	var S: Array = []
	var A := 0.0
	var B := 0.0
	var gurultu := 0.0
	var rgb := Vector3.ZERO
	var n := 0
	var E := 4
	for y in range(kutu.position.y + E, kutu.end.y - E, 2):
		for x in range(kutu.position.x + E, kutu.end.x - E, 2):
			if m[y * W + x] == 0 or m[y * W + x - E] == 0 or m[y * W + x + E] == 0 or m[(y - E) * W + x] == 0 or m[(y + E) * W + x] == 0:
				continue
			var c := im.get_pixel(x, y)
			var l := lab(c)
			Ls.append(l.x)
			S.append(c.s)
			A += l.y
			B += l.z
			rgb += Vector3(c.r, c.g, c.b)
			# yerel a*/b* sapması (5×5)
			var sa := 0.0
			var sb := 0.0
			var q: Array = []
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var l2 := lab(im.get_pixel(x + dx, y + dy))
					q.append(l2)
					sa += l2.y
					sb += l2.z
			sa /= 25.0
			sb /= 25.0
			var dv := 0.0
			for l2: Vector3 in q:
				dv += Vector2(l2.y - sa, l2.z - sb).length()
			gurultu += dv / 25.0
			n += 1
	if n == 0:
		return {"n": 0}
	Ls.sort()
	S.sort()
	# ton: ortalama rengin HSV tonu (derece; kahve 20-35°), hab: CIELAB ton açısı
	var ort := Color(rgb.x / n, rgb.y / n, rgb.z / n)
	var hab := fposmod(rad_to_deg(atan2(B / n, A / n)), 360.0)
	return {"n": n, "ort": ort, "L95": Ls[int(Ls.size() * 0.95)], "L50": Ls[Ls.size() / 2], "ton": ort.h * 360.0, "hab": hab, "S_ort": ort.s, "S50": S[S.size() / 2], "gurultu": gurultu / n}
