extends RefCounted
## G30b ölçütleri (studyo30b ve bolum_kare30b ortak): kare üstünde doku sapması, boyunduruk girmesi, baş açısı, zincir
## halkası, yatan hayvanın bacakları. Satırlar betiklerin kendisinde basılır (DOKU, BOYUNDURUK, BASACI, ZINCIR, YATIS).


## Doku sapması: bölgedeki yerel parlaklık sapması (piksel parlaklığı − 9×9 kutu ortalaması, mutlak, ortalama; 0..1).
## Deri dokusunun ışık-gölge deseni varsa büyük, düz boyalı yüzeyde küçük. Ayrıca bölgenin ortalama HSV doygunluğu.
## r: ekran dikdörtgeni (piksel). Döner [sapma, doygunluk, parlaklık].
static func doku(im: Image, r: Rect2i) -> Array:
	var W := im.get_width()
	var Hh := im.get_height()
	r = r.intersection(Rect2i(4, 4, W - 8, Hh - 8))
	if r.size.x < 6 or r.size.y < 6:
		return [0.0, 0.0, 0.0]
	var K := 4
	var x0 := r.position.x - K
	var y0 := r.position.y - K
	var w := r.size.x + 2 * K
	var h := r.size.y + 2 * K
	var L := PackedFloat32Array()
	L.resize(w * h)
	for y in h:
		for x in w:
			L[y * w + x] = im.get_pixel(clampi(x0 + x, 0, W - 1), clampi(y0 + y, 0, Hh - 1)).get_luminance()
	# tümleşik görüntü (kutu ortalaması)
	var S := PackedFloat64Array()
	S.resize((w + 1) * (h + 1))
	for y in h:
		var satir := 0.0
		for x in w:
			satir += L[y * w + x]
			S[(y + 1) * (w + 1) + x + 1] = S[y * (w + 1) + x + 1] + satir
	var top := 0.0
	var sat := 0.0
	var lum := 0.0
	var n := 0
	for y in range(K, h - K):
		for x in range(K, w - K):
			var a := S[(y - K) * (w + 1) + (x - K)]
			var b := S[(y - K) * (w + 1) + (x + K + 1)]
			var c := S[(y + K + 1) * (w + 1) + (x - K)]
			var d := S[(y + K + 1) * (w + 1) + (x + K + 1)]
			var ort := (d - b - c + a) / float((2 * K + 1) * (2 * K + 1))
			top += absf(L[y * w + x] - ort)
			var px := im.get_pixel(x0 + x, y0 + y)
			sat += px.s
			lum += L[y * w + x]
			n += 1
	return [top / maxf(n, 1), sat / maxf(n, 1), lum / maxf(n, 1)]


## Doku sapması maske ile (hayvan görünür/gizli iki kare farkı): hayvanın pikselleri; dış hattan 6 piksel içeride,
## silüet kutusunun gövde bölgesinde (fx0..fx1, fy0..fy1 oranları: yandan bakışta gövdenin yanı). Döner
## [sapma, doygunluk, parlaklık, piksel sayısı, kutu]
static func doku_maske(im: Image, bos: Image, fx0: float, fx1: float, fy0: float, fy1: float) -> Array:
	var W := im.get_width()
	var Hh := im.get_height()
	var m := PackedByteArray()
	m.resize(W * Hh)
	var x0 := W
	var y0 := Hh
	var x1 := 0
	var y1 := 0
	for y in Hh:
		for x in W:
			var a := im.get_pixel(x, y)
			var b := bos.get_pixel(x, y)
			# gölge değil (yalnız aynı oranda kararmış zemin): hayvanın kendi pikseli
			var golge := false
			if b.r > 0.02 and b.g > 0.02 and b.b > 0.02:
				var kr := a.r / b.r
				var kg := a.g / b.g
				var kb := a.b / b.b
				golge = kr < 0.97 and absf(kr - kg) < 0.06 and absf(kg - kb) < 0.06
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.06 and not golge:
				m[y * W + x] = 1
				x0 = mini(x0, x)
				y0 = mini(y0, y)
				x1 = maxi(x1, x)
				y1 = maxi(y1, y)
	if x1 <= x0 or y1 <= y0:
		return [0.0, 0.0, 0.0, 0, Rect2i()]
	var r := Rect2i(int(lerpf(x0, x1, fx0)), int(lerpf(y0, y1, fy0)), int((x1 - x0) * (fx1 - fx0)), int((y1 - y0) * (fy1 - fy0)))
	var E := 6
	var K := 4
	var top := 0.0
	var sat := 0.0
	var lum := 0.0
	var n := 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			# aşınmış maske: çevresi (E piksel) tümüyle hayvan
			var ic := true
			for d: Vector2i in [Vector2i(E, 0), Vector2i(-E, 0), Vector2i(0, E), Vector2i(0, -E)]:
				var q := Vector2i(x, y) + d
				if q.x < 0 or q.y < 0 or q.x >= W or q.y >= Hh or m[q.y * W + q.x] == 0:
					ic = false
					break
			if not ic or m[y * W + x] == 0:
				continue
			var L := im.get_pixel(x, y).get_luminance()
			var ort := 0.0
			for dy in range(-K, K + 1):
				for dx in range(-K, K + 1):
					ort += im.get_pixel(clampi(x + dx, 0, W - 1), clampi(y + dy, 0, Hh - 1)).get_luminance()
			ort /= float((2 * K + 1) * (2 * K + 1))
			top += absf(L - ort)
			sat += im.get_pixel(x, y).s
			lum += L
			n += 1
	return [top / maxf(n, 1), sat / maxf(n, 1), lum / maxf(n, 1), n, r]


## Hayvanın gövde bölgesi (ekranda): yan yüzün arka yarısı (cidagonun %40..%62'si yükseklik, arka-ön arasının %12..%42'si)
## kameraya görünen noktaların izdüşümlerinin kutusu, kenardan %15 içeride. hm: HayvanModel.
static func govde_rect(cam: Camera3D, hm: Node3D) -> Rect2i:
	var O: Dictionary = hm.get("O")
	var olcek: float = hm.get("olcek")
	var on_z: float = float(O["on_z"]) * olcek
	var arka_z: float = float(O["arka_z"]) * olcek
	var cid: float = float(O["cidago"]) * olcek
	var pts: Array = []
	# gövdenin arka yarısı (sağrı ile eyer/semer arası) ve yan yüzün ortası: eyer, örtü, semer ve hörgüç dışında
	for u: float in [0.12, 0.42]:
		for v: float in [0.4, 0.62]:
			pts.append(hm.to_global(Vector3(0, cid * v, lerpf(arka_z, on_z, u))))
	var r := Rect2()
	var ilk := true
	for p: Vector3 in pts:
		if cam.is_position_behind(p):
			return Rect2i()
		var s := cam.unproject_position(p)
		if ilk:
			r = Rect2(s, Vector2.ZERO)
			ilk = false
		else:
			r = r.expand(s)
	r = r.grow_individual(-r.size.x * 0.1, -r.size.y * 0.1, -r.size.x * 0.1, -r.size.y * 0.1)
	# unproject görünür dikdörtgen biriminde (projenin taban çözünürlüğü); kare görüntüsü gerçek piksel: ölçekle
	var vs := cam.get_viewport().get_visible_rect().size
	var ts := Vector2(cam.get_viewport().get_texture().get_size())
	if vs.x > 0.0 and vs.y > 0.0:
		var k := ts / vs
		r = Rect2(r.position * k, r.size * k)
	return Rect2i(r)


## Derili ağın o anki köşeleri (dünya) ve ağırlıkça en baskın kemiği: [[konum, kemik]]
static func deri_kemik(kok: Node) -> Array:
	var out: Array = []
	for c in kok.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if skel == null or mi.skin == null:
			continue
		var bx: Array[Transform3D] = []
		var bb: Array = []
		var G := HayvanModel.kuresel(skel)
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
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bpv := bo.size() / maxi(v.size(), 1)
			for k in v.size():
				var p := Vector3.ZERO
				var top := 0.0
				var bw := -1.0
				var bm := 0
				for j in bpv:
					var w := we[k * bpv + j]
					if w > 0.0:
						p += (bx[bo[k * bpv + j]] * v[k]) * w
						top += w
					if w > bw:
						bw = w
						bm = bo[k * bpv + j]
				if top > 0.0:
					out.append([p / top, bb[bm]])
	return out


## Görünür ağların dünya köşeleri (derisiz; boyunduruk parçaları)
static func ag_koseler(kok: Node) -> PackedVector3Array:
	var out := PackedVector3Array()
	var l: Array = kok.find_children("*", "MeshInstance3D", true, false)
	if kok is MeshInstance3D:
		l.push_front(kok)
	for c in l:
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.skin != null:
			continue
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for q in v:
				out.append(mi.global_transform * q)
	return out


## Boyunduruk girmesi (m): boyunduruğun ağ köşelerinden her biri için, aynı (x, z) hücresindeki (3 cm) öküz derisinin
## üst yüzünün (yukarı bakan, köşenin altında kalan en yüksek nokta) üstünde mi. Girme = deri yüzü − köşe y'si (kirişin ve
## kayışların ÜSTÜNDEKİ deriye göre değil: kayış boynu sarar, iç yüzü derinin yanında). Ölçülen: kirişin alt yüzünün
## boynun üstüne girmesi (en büyük) ve kayışların iç yüzünün boynun yan yüzüne girmesi (yatay, en büyük).
## Döner {kiris_cm, kayis_cm, n}
static func boyunduruk_girme(by: Node3D, okuzler: Array) -> Dictionary:
	var deri: Array = []
	for o: Node in okuzler:
		deri.append_array(deri_kemik(o))
	var ust := {}
	var hucre := 0.03
	for q: Array in deri:
		var p: Vector3 = q[0]
		var key := Vector2i(roundi(p.x / hucre), roundi(p.z / hucre))
		ust[key] = maxf(float(ust.get(key, -INF)), p.y)
	var kiris := -INF
	var n := 0
	var kv := by.get_node_or_null("Kiris")
	if kv:
		for p: Vector3 in ag_koseler(kv):
			var key := Vector2i(roundi(p.x / hucre), roundi(p.z / hucre))
			if ust.has(key):
				kiris = maxf(kiris, float(ust[key]) - p.y)
				n += 1
	# kayış: kayışın köşesinin 3 cm çevresinde deri köşesi var mı (en yakın deri köşesine uzaklık − kayış kalınlığı yok;
	# deri köşesinin kayış hacminin İÇİNDE olması: kayışın iki kolu arasındaki x aralığında ve kayış y'sinde değil)
	var kayis := 0.0
	for yan in ["KayisL", "KayisR"]:
		var kn := by.get_node_or_null(yan)
		if kn == null:
			continue
		var kp := ag_koseler(kn)
		if kp.is_empty():
			continue
		# kayışın iç sınırı: her y diliminde (3 cm) kolların x aralığı; deri köşesi o dilimde aralığın dışına taşıyorsa
		# kayışın içinden geçiyor demektir (giriş = taşma)
		var ab := AABB(kp[0], Vector3.ZERO)
		for p in kp:
			ab = ab.expand(p)
		var cx := ab.get_center().x
		var ic := {}
		for p in kp:
			var k := roundi(p.y / hucre)
			var e: Array = ic.get(k, [-INF, INF])
			if p.x < cx:
				e[0] = maxf(e[0], p.x)
			else:
				e[1] = minf(e[1], p.x)
			ic[k] = e
		# yalnız iki kolun ayrı olduğu dilimler (alt kavis dilimlerinde aralık kapanır: orada ölçülen gerdan, ayrı satır)
		var en_ara := 0.0
		for k2 in ic:
			var e2: Array = ic[k2]
			if e2[0] > -INF and e2[1] < INF:
				en_ara = maxf(en_ara, float(e2[1]) - float(e2[0]))
		for q: Array in deri:
			var p: Vector3 = q[0]
			if p.z < ab.position.z or p.z > ab.end.z:
				continue
			var k := roundi(p.y / hucre)
			if not ic.has(k):
				continue
			var e: Array = ic[k]
			if e[0] == -INF or e[1] == INF or float(e[1]) - float(e[0]) < en_ara * 0.6:
				continue
			# yalnız bu kayışın öküzü (x kayışın içinde ya da hemen yanında)
			if absf(p.x - cx) > (float(e[1]) - float(e[0])) * 0.5 + 0.06:
				continue
			kayis = maxf(kayis, maxf(float(e[0]) - p.x, p.x - float(e[1])))
	return {"kiris_cm": kiris * 100.0 if kiris > -INF else -999.0, "kayis_cm": kayis * 100.0, "n": n}


## Boyunduruk girmesi, öküz başına (m → cm): öküzün boyun noktasının çevresinde (yanlara boyun yarı genişliği, öne/arkaya
## kirişin yarı kalınlığı 9 cm) kirişin alt yüzü (Kiris köşelerinin en alçağı) ile derinin üstü (en yüksek köşe).
## + = kiriş deriye girmiş, − = kiriş deriden yukarıda (havada). Döner [[girme_cm, kiris_alt, deri_ust], ...]
static func kiris_oturma(by: Node3D, okuzler: Array) -> Array:
	var out: Array = []
	var kv := by.get_node_or_null("Kiris")
	if kv == null:
		return out
	var kp := ag_koseler(kv)
	for hm: Node3D in okuzler:
		var bn: Vector3 = hm.global_transform * (hm.call("boyunduruk_noktasi") as Vector3)
		var yan: Vector3 = hm.global_basis.x.normalized()
		var on: Vector3 = hm.global_basis.z.normalized()
		var O: Dictionary = hm.get("O")
		var hw: float = float((O.get("boyun_kesit", Vector3(0.12, 0, 0)) as Vector3).x) * float(hm.get("olcek"))
		var alt := INF
		for p: Vector3 in kp:
			var d := p - bn
			if absf(d.dot(yan)) < hw * 0.6 and absf(d.dot(on)) < 0.09:
				alt = minf(alt, p.y)
		var ust := -INF
		for q: Array in deri_kemik(hm):
			var p: Vector3 = q[0]
			var d := p - bn
			if absf(d.dot(yan)) < hw * 0.6 and absf(d.dot(on)) < 0.09:
				ust = maxf(ust, p.y)
		out.append([(ust - alt) * 100.0, alt, ust])
	return out


## Başın gövdeye göre eğimi (derece): baş zincirinin ilk kemiğinden son kemiğine doğrultunun gövde eksenine göre dikey
## açısı (artı = yukarı); dinlenme pozundaki değer bas_acisi_taban (fark ölçülür). Gövde ekseni: sırt zincirinin ilk ve son
## kemiği (yokuşta eğik takımda da gövdeye göre).
static func bas_acisi(hm: Node3D) -> float:
	var sk: Skeleton3D = hm.get("skel")
	var O: Dictionary = hm.get("O")
	var bas: Array = O.get("bas", [])
	var sirt: Array = O.get("sirt", [])
	if sk == null or bas.size() < 2 or sirt.size() < 2:
		return 0.0
	var g := sk.global_transform
	var b0 := g * HayvanModel.kemik_kuresel(sk, bas[0]).origin
	var b1 := g * HayvanModel.kemik_kuresel(sk, bas[-1]).origin
	var s0 := g * HayvanModel.kemik_kuresel(sk, sirt[0]).origin
	var s1 := g * HayvanModel.kemik_kuresel(sk, sirt[-1]).origin
	var govde := (s1 - s0)
	var ileri: Vector3 = hm.global_basis.z.normalized()
	if govde.dot(ileri) < 0.0:
		govde = -govde
	return _dikey(b1 - b0, govde, hm.global_basis.y)


static func _dikey(d: Vector3, govde: Vector3, yukari: Vector3) -> float:
	var ileri := govde.normalized()
	var u := (yukari - ileri * yukari.dot(ileri)).normalized()
	return rad_to_deg(atan2(d.dot(u), d.dot(ileri)))


## Dinlenme pozundaki baş açısı (ölçüm tabanı): bas_acisi bundan farkı verir
static func bas_acisi_taban(tur: String) -> float:
	var hm := HayvanModel.yeni(tur, 1.0, {})
	hm.poz_hemen("dur")
	var sk: Skeleton3D = hm.skel
	var O: Dictionary = hm.O
	var bas: Array = O.get("bas", [])
	var sirt: Array = O.get("sirt", [])
	var a := 0.0
	if sk and bas.size() >= 2 and sirt.size() >= 2:
		var g := hm.model.transform * HayvanModel.zincir_xf(sk, hm.model)
		var b0 := g * HayvanModel.kemik_kuresel(sk, bas[0]).origin
		var b1 := g * HayvanModel.kemik_kuresel(sk, bas[-1]).origin
		var s0 := g * HayvanModel.kemik_kuresel(sk, sirt[0]).origin
		var s1 := g * HayvanModel.kemik_kuresel(sk, sirt[-1]).origin
		var govde := s1 - s0
		if govde.z < 0.0:
			govde = -govde
		a = _dikey(b1 - b0, govde, Vector3.UP)
	hm.free()
	return a


## Zincir: halka boyu (m, MultiMesh örneğinin z ölçeği) ve sarkma (en alçak örnek uçların doğrusunun ne kadar altında)
static func zincir(mmi: MultiMeshInstance3D) -> Dictionary:
	var mm := mmi.multimesh
	if mm == null or mm.instance_count < 2:
		return {"halka_cm": 0.0, "sarkma_cm": 0.0, "n": 0}
	var link := float(mmi.get_meta("chain", 0.09))
	var a := mm.get_instance_transform(0).origin
	var b := mm.get_instance_transform(mm.instance_count - 1).origin
	var sark := 0.0
	for i in mm.instance_count:
		var p := mm.get_instance_transform(i).origin
		var t := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 1e-6), 0.0, 1.0)
		var dogru := a.lerp(b, t)
		sark = maxf(sark, dogru.y - p.y)
	# halka boyu: örnek dönüşümünün en uzun ekseni × torus dış çapı (Stage: link × 1,55 boy, torus dış yarıçapı 0,5)
	return {"halka_cm": link * 1.55 * 100.0, "halka_en_cm": link * 100.0, "sarkma_cm": sark * 100.0, "n": mm.instance_count}


## Yatan hayvan: bacak köşelerinin (bacak zinciri kemiklerine bağlı) zeminin üstünde kalanı (%) ve en alçak köşe (cm,
## zemin y = zemin), bacakların görünür kısmı: gövdenin yan izdüşümünde karın çizgisinin altında kalan bacak köşeleri (%)
static func yatis(hm: Node3D, zemin: float) -> Dictionary:
	var O: Dictionary = hm.get("O")
	var bacak := {}
	for z: String in O.get("bacak", {}):
		for b: int in O["bacak"][z]:
			bacak[b] = true
	var dk := deri_kemik(hm)
	var n := 0
	var ust := 0
	var en_alt := INF
	var gor := 0
	# karın çizgisi: bacak dışı köşelerin en alçak y'si (gövde)
	var karin := INF
	for q: Array in dk:
		if not bacak.has(q[1]):
			karin = minf(karin, (q[0] as Vector3).y)
	for q: Array in dk:
		var p: Vector3 = q[0]
		en_alt = minf(en_alt, p.y)
		if bacak.has(q[1]):
			n += 1
			if p.y > zemin - 0.02:
				ust += 1
			if p.y < karin + 0.02:
				gor += 1
	# zincir başına en alçak köşe (cm) ve gövdenin (bacak dışı) en alçağı
	var zin := {}
	var bz := {}
	for z: String in O.get("bacak", {}):
		for b: int in O["bacak"][z]:
			bz[b] = z
	var govde_alt := INF
	for q: Array in dk:
		var p: Vector3 = q[0]
		if bz.has(q[1]):
			zin[bz[q[1]]] = minf(float(zin.get(bz[q[1]], INF)), (p.y - zemin) * 100.0)
		else:
			if (p.y - zemin) * 100.0 < govde_alt and OS.has_environment("HAYVANDEBUG"):
				print("GOVDEALT y=%.1f yerel=%s kemik=%d" % [(p.y - zemin) * 100.0, hm.to_local(p), q[1]])
			govde_alt = minf(govde_alt, (p.y - zemin) * 100.0)
	var zs := ""
	for z: String in zin:
		zs += " %s=%.0f" % [z, zin[z]]
	return {"bacak_ustte": 100.0 * ust / maxf(n, 1), "en_alt_cm": (en_alt - zemin) * 100.0, "bacak_gorunur": 100.0 * gor / maxf(n, 1), "n": n,
		"zincir": zs, "govde_alt_cm": govde_alt}
