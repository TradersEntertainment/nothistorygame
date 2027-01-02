extends RefCounted
## DİRSEK DIŞARIDA (ortak parça): konuşan kişinin el hareketi ince bir iskelete göre hesaplanır; kalın kaftanda, göbekli gövdede dirsek ve ön
## kol giysinin içinden geçiyor, el karnın önünden çıkıyordu (sahibi: "konuşurken karakterlerin dirsekleri vücutlarının içine giriyor,
## örneğin Cengizhan"). Her karede kolun bitmiş pozunda dirsek ve ön kol, modelin KENDİ giysi kesitine (GDeri._sark_profil "izg": yükseklik x
## derinlik -> yan genişlik) karşı sınanır. İçerideyse dirsek yana, ön kol en yakın yüze (yan ya da ön) itilir,
## kemik boyları korunur: kol omuzdan en az gerektiği kadar açılır. Eşya tutan ya da bir yere kilitli elin bileği yerinde kalır, yalnız dirsek döner. Bölüm, dönem ve kişi koşulu yok; yeni model kendi kesitiyle çalışır.
## Kullanım: GDeri._guncelle çağırır. GDERI_DIRSEKDIS0=1: eskisi
static var ACIK := not OS.has_environment("GDERI_DIRSEKDIS0")
static var OLC := OS.has_environment("GDERI_DIRSEKOLC")      # ölçüm: model -> [kare, içeride kare (önce), (sonra), en derin (önce), (sonra)] m
static var olcum := {}
static var BASSIZ := OLC or OS.has_environment("ELDENET")      # görüntüsüz koşuda da çözülür (denetim çizilen pozu ölçsün)

const YARICAP := 0.6                           # kol yarıçapının giysi dışında kalan payı (kumaş biraz ezilir)
const ONKOL := [0.3, 0.55, 0.8, 1.0]           # ön kolda sınanan yerler (0 dirsek, 1 bilek)
const TOL := 0.012                             # m, görünmeyen değme
const TUR := 5                                 # itme turu
const EN_DIRSEK := 0.13                        # m, en çok açılma
const EN_BILEK := 0.17
const GIR := 13.0                              # 1/sn
const CIK := 4.0
const ARA := 3                                 # kare: çözüm bu aralıkla yenilenir, aradaki karelerde yumuşak gider
const ILK := 8                                 # çözüm sayısı: baştan bu kadarı yumuşatmasız
const GOGUS := 0.40                            # m, kalçadan: kesitte kolun koptuğu (boş) koltuk altı bu yüksekliğe dek alttan doldurulur
## Kolun gövdeye bilerek değdiği duruşlar
const YOK := ["arms_folded", "hands_behind", "hand_in_coat", "lie", "sleep", "dead", "swim", "climb", "row"]
## 30 Aralık: kural yalnız konuşan ya da boşta duran kişide işliyordu. Kitap okuyanın, yük ve eşya tutanın, daktilo yazanın ön kolu gövdenin
## içinden geçiyor, dirseği kayboluyordu (17e'de rahledeki iki kişi, 4'te Nihat). Artık her işte: tutan elin bileği yerinde, dirsek dışarıda.
static var HEP := not OS.has_environment("GDERI_DDHEP0")
const EN_DIRSEK_TUT := 0.22                    # m, iş yapan kolda en çok açılma: bilek kıpırdamaz, dirsek yayda döner
const BOSTA := ["", "goge_bak", "sohbet_el", "sohbet_iki_el", "goge_isaret"]


## Modelin kesiti düz dizide: [en az yükseklik basamağı, basamak sayısı, en az derinlik basamağı, basamak sayısı, genişlikler, hb, zb]
static func _kesit(o: Dictionary) -> Array:
	if o.has("dd_kesit"):
		return o["dd_kesit"]
	var izg: Dictionary = o.get("izg", {})
	var a := Vector2i(1 << 20, 1 << 20)
	var b := -a
	for k: Vector2i in izg:
		a = a.min(k)
		b = b.max(k)
	var k_: Array = []
	if not izg.is_empty():
		var n := b - a + Vector2i.ONE
		var w := PackedFloat32Array()
		w.resize(n.x * n.y)
		w.fill(-1.0)
		for k: Vector2i in izg:
			# komşu iki yükseklikle ortanca: tek köşelik çıkıntı (kılıç kabzası, toka) kolu itmesin
			var l: Array[float] = []
			for i in range(-2, 3):
				if izg.has(k + Vector2i(i, 0)):
					l.append(float(izg[k + Vector2i(i, 0)]))
			l.sort()
			w[(k.x - a.x) * n.y + k.y - a.y] = l[l.size() / 2]
		_doldur(w, a, n, GOGUS / float(o.get("ws", 1.0)) / float(o["hb"]))
		k_ = [a.x, n.x, a.y, n.y, w, float(o["hb"]), float(o["zb"])]
	o["dd_kesit"] = k_
	return k_


## Kesitin boşlukları: önce aynı yükseklikte iki dolu göz arası, sonra (koltuk altında) bir alttaki yükseklikten biraz daralarak
static func _doldur(w: PackedFloat32Array, a: Vector2i, n: Vector2i, ust: float) -> void:
	for i in n.x:
		var s := i * n.y
		var son := -1
		for j in n.y:
			if w[s + j] < 0.0:
				continue
			if son >= 0:
				for m in range(son + 1, j):
					w[s + m] = lerpf(w[s + son], w[s + j], float(m - son) / float(j - son))
			son = j
		if i == 0 or i + a.x < 0 or i + a.x > ust:
			continue
		for j in n.y:
			if w[s - n.y + j] > 0.0:
				w[s + j] = maxf(w[s + j], w[s - n.y + j] * 0.985)


## p (x yükseklik, y kolun yanına doğru, z ileri; model birimi) giysinin ne kadar içinde (artı içeride, eksi dışarıda). [derinlik, önden mi çıkar]
static func _derin(k: Array, p: Vector3, yalniz_yan := false) -> Vector2:
	var i := int(floorf(p.x / float(k[5]))) - int(k[0])
	var j := int(floorf(p.z / float(k[6]))) - int(k[2])
	var nj := int(k[3])
	if i < 0 or i >= int(k[1]) or j < 0 or p.x < float(k[7]):
		return Vector2(-1.0, 0.0)
	var w: PackedFloat32Array = k[4]
	var s := i * nj
	var y := absf(p.y)
	var j2 := nj - 1
	while j2 >= 0 and w[s + j2] < y:
		j2 -= 1
	var g := w[s + j] if j < nj else -1.0
	if j2 < 0:
		return Vector2(g - p.y if g > 0.0 else -1.0, 0.0)
	var on := (j2 + 1 + int(k[2])) * float(k[6]) - p.z
	if g <= 0.0:
		return Vector2(-1.0 if yalniz_yan or j <= j2 else on, 1.0)      # j <= j2: gövdenin arkasında, dışarıda
	var yan := g - p.y
	return Vector2(yan, 0.0) if yalniz_yan or yan <= on else Vector2(on, 1.0)


## Dirsek ve ön kolun giysi içindeki en büyük derinliği
static func _sina(k: Array, E: Vector3, W: Vector3, r: float) -> float:
	var en := _derin(k, E, true).x + r
	for u: float in ONKOL:
		en = maxf(en, _derin(k, E.lerp(W, u)).x + r)
	return en


## Kolu giysinin dışına iten en küçük düzeltme: noktalar en yakın yüze itilir, sonra kemik boyları geri konur. [dirsek, bilek]
static func _it(k: Array, s: Vector3, e0: Vector3, w0: Vector3, r: float, tutar: bool) -> Array[Vector3]:
	var a := s.distance_to(e0)
	var b := e0.distance_to(w0)
	var e := e0
	var w := w0
	for t in TUR:
		var d := _derin(k, e, true).x + r
		var degdi := d > 0.0
		if d > 0.0:
			e.y += d
		for u: float in ONKOL:
			var c := _derin(k, e.lerp(w, u))
			d = c.x + r
			if d <= 0.0:
				continue
			degdi = true
			var v := Vector3(0, 0, d) if c.y > 0.5 else Vector3(0, d, 0)
			if tutar:
				e += v * (1.0 - u)
			else:
				var m := (1.0 - u) * (1.0 - u) + u * u
				e += v * (1.0 - u) / m
				w += v * u / m
		if not degdi:
			break
		if tutar:
			e = _coz(s, a, b, w, e - s)
		else:
			e = s + (e - s).normalized() * a
			w = e + (w - e).normalized() * b
	return [e, w]


## İki kemikli çözüm: bilek W1'e, dirsek özgün düzleminden (n0) dışa "don" kadar
static func _coz(S: Vector3, a: float, b: float, W1: Vector3, kutup: Vector3) -> Vector3:
	var to := W1 - S
	var d := clampf(to.length(), absf(a - b) + 0.001, a + b - 0.0005)
	var u := to.normalized()
	var c := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var p := kutup - u * kutup.dot(u)
	if p.length() < 1e-5:
		return S + u * c * a
	return S + u * c * a + p.normalized() * sqrt(1.0 - c * c) * a


static func uygula(g, dt: float) -> void:
	var rig = g.rig
	if rig == null or g.skel == null or g._seyrek < 1 or g._seyrek > 2 or not is_instance_valid(g.kisi) or g._bassiz and not BASSIZ:
		return
	var soz: bool = bool(g.kisi.get("talking")) if "talking" in g.kisi else false
	var akt: String = rig.activity
	var ister := not akt in YOK and (HEP or soz or akt in BOSTA)
	if not ister and not g.has_meta("dd_var"):
		return
	var o: Dictionary = g._sark_o if not (g._sark_o as Dictionary).is_empty() else g._sark_profil()
	var k := _kesit(o)
	if k.is_empty():
		return
	var skel: Skeleton3D = g.skel
	var ws := float(o.get("ws", 1.0))
	var cer := _cerceve(g, o)
	if cer.is_empty():
		return
	k = k.duplicate()
	k.append(-0.32 / ws if (cer[3] as Vector3).x < -0.3 / ws else 0.0)
	var kalan := false
	for z: Dictionary in g._zincir:
		if z["tur"] != "kol":
			continue
		kalan = _kol(g, z, skel, k, o, cer, ws, dt, ister, soz) or kalan
	if kalan:
		g.set_meta("dd_var", true)
	elif g.has_meta("dd_var"):
		g.remove_meta("dd_var")


## Gövdenin şu anki çerçevesi: iskelet uzayından dinlenme kesitine. [x yükseklik, y sol yan, z ileri], karın ve göğüs için ayrı dönüşüm
static func _cerceve(g, o: Dictionary) -> Array:
	var skel: Skeleton3D = g.skel
	if not g.has_meta("dd_eks"):
		var b := {}
		for n in ["L_Upperarm", "R_Upperarm", "L_Foot", "L_ToeBase", "Spine01", "Spine02", "L_Calf"]:
			b[n] = skel.find_bone(n)
			if b[n] < 0:
				g.set_meta("dd_eks", [])
				return []
		var rest := func(n: String) -> Transform3D: return g._grest[b[n]]
		var up: Vector3 = o["upv"]
		var yan: Vector3 = rest.call("L_Upperarm").origin - rest.call("R_Upperarm").origin
		yan = (yan - up * yan.dot(up)).normalized()
		var on := yan.cross(up).normalized()
		if on.dot(rest.call("L_ToeBase").origin - rest.call("L_Foot").origin) < 0.0:
			on = -on
		g.set_meta("dd_eks", [Basis(up, yan, on).transposed(), b["Spine01"], b["Spine02"], b["L_Calf"]])
	var e: Array = g.get_meta("dd_eks")
	if e.is_empty():
		return []
	var c: Array = []
	for i: int in [e[1], e[2]]:
		var t: Transform3D = skel.get_bone_global_pose(i)
		var r: Transform3D = g._grest[i]
		var R := r.basis.orthonormalized() * t.basis.orthonormalized().inverse()
		# iskelet noktası P -> kesit: ek * (r.o + R (P - t.o) - kalça)
		var B: Basis = (e[0] as Basis) * R
		c.append(Transform3D(B, (e[0] as Basis) * (r.origin - (o["hip0"] as Vector3)) - B * t.origin))
	# Otururken etek öne serilir: kalça altındaki kesit yalnız ayaktayken geçerli
	c.append(((e[0] as Basis) * ((g._grest[e[2]] as Transform3D).origin - (o["hip0"] as Vector3))).x)
	c.append((c[0] as Transform3D) * skel.get_bone_global_pose(e[3]).origin)
	return c


static func _kol(g, z: Dictionary, skel: Skeleton3D, k: Array, o: Dictionary, cer: Array, ws: float, dt: float, ister: bool, soz: bool) -> bool:
	var kem: Array = z["kem"]
	var tutar: bool = z.get("ik_bu", false) or z["yan"] == "l" and g._koltuk_esya() != null      # göğüsteki kitabı tutan el itilince kitap havada kalıyordu (17e)
	# Dinlenen elin yeri (kavuşuk eller, kuşak, göğüs) zaten giysinin yüzeyinden ölçülür: bilek itilmez, yalnız dirsek açılır. İtilince
	# kavuşan eller birbirinden ayrılıyor, yalnız parmak uçları değiyordu (Zağanos, Cengiz)
	var yerinde: float = clampf(float(z.get("el_yer", 0.0)), 0.0, 1.0) if not tutar else 0.0
	var gu := skel.get_bone_global_pose(kem[0])
	var gf := skel.get_bone_global_pose(kem[1])
	var gh := skel.get_bone_global_pose(kem[2])
	# Dirseğin yüksekliğine göre karın ya da göğüs çerçevesi
	var C: Transform3D = cer[0] if (cer[0] * gf.origin).x < float(cer[2]) else cer[1]
	var sol: bool = (C * gu.origin).y > 0.0      # rig'in l/r adı modelin L_/R_ kemiğine denk değil: yan omzun yerinden
	var s := _yan_cevir(C * gu.origin, sol)
	var e := _yan_cevir(C * gf.origin, sol)
	var w := _yan_cevir(C * gh.origin, sol)
	var r := float(o.get("r_%s_w" % ("L" if sol else "R"), 0.035 / ws)) * YARICAP
	var tol := TOL / ws
	var ilk := _sina(k, e, w, r)
	var a := s.distance_to(e)
	var b := e.distance_to(w)
	var h: Array = z.get("dd_h", [Vector3.ZERO, Vector3.ZERO])      # hedef: [dirseğin, bileğin] yer değişimi
	if ister and (HEP or soz or not tutar):
		z["dd_n"] = int(z.get("dd_n", int(g._faz) % ARA)) + 1
		if ilk <= tol:
			h = [Vector3.ZERO, Vector3.ZERO]
		elif dt > 0.0 and int(z["dd_n"]) % ARA == 0 or int(z.get("dd_ilk", 0)) < ILK:
			var c := _it(k, s, e, w, r, tutar or yerinde > 0.5)
			h = [(c[0] - e).limit_length((EN_DIRSEK_TUT if tutar and HEP and not soz else EN_DIRSEK) / ws), (c[1] - w).limit_length(EN_BILEK / ws)]
	else:
		h = [Vector3.ZERO, Vector3.ZERO]
	z["dd_h"] = h
	var v: Array = z.get("dd_v", [Vector3.ZERO, Vector3.ZERO])
	var yeni: Array = []
	# Kalabalıktaki durağan kişinin pozu ilk birkaç karede pişirilir: düzeltme orada yumuşatılmaz, hemen tam uygulanır
	# (17e'de rahledeki iki kişinin ön kolu gövdenin içinde pişiyordu, içeride 20 cm)
	z["dd_ilk"] = int(z.get("dd_ilk", 0)) + 1
	for i in 2:
		if int(z["dd_ilk"]) <= ILK:
			yeni.append(h[i])
			continue
		var hiz := GIR if (h[i] as Vector3).length() > (v[i] as Vector3).length() else CIK
		yeni.append((v[i] as Vector3).lerp(h[i], 1.0 - exp(-dt * hiz)))
	z["dd_v"] = yeni
	if (yeni[0] as Vector3).length() * ws < 0.0008 and (yeni[1] as Vector3).length() * ws < 0.0008:
		_olc(g, ilk * ws, ilk * ws, ister)
		return h[0] != Vector3.ZERO
	var w2 := w if tutar else w + (yeni[1] as Vector3)
	var e2 := _coz(s, a, b, w2, e + (yeni[0] as Vector3) - s)
	w2 = e2 + (w2 - e2).normalized() * b
	_olc(g, ilk * ws, _sina(k, e2, w2, r) * ws, ister)
	if OLC and Engine.get_process_frames() % 60 < 1:
		_dok(g, z, k, s, e, w, e2, w2, r, ws, Vector2((yeni[0] as Vector3).length(), (yeni[1] as Vector3).length()) * ws)
	_yaz(g, z, skel, kem, C, sol, [s, e, w], [s, e2, w2], [gu, gf, gh], 0.0 if tutar else 0.5 * (1.0 - yerinde))
	return true


static func _yan_cevir(p: Vector3, sol: bool) -> Vector3:
	return p if sol else Vector3(p.x, -p.y, p.z)


## Kemik (a -> b) ile kol düzleminin normalinden dik çerçeve
static func _ek(a: Vector3, n: Vector3) -> Basis:
	var x := a.normalized()
	var y := (n - x * n.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


static func _yaz(g, z: Dictionary, skel: Skeleton3D, kem: Array, C: Transform3D, sol: bool, p0: Array, p1: Array, gp: Array, el_pay: float) -> void:
	var Ci := C.affine_inverse()
	var q: Array[Vector3] = []
	for p: Vector3 in p0 + p1:
		q.append(Ci * _yan_cevir(p, sol))
	var n0 := (q[1] - q[0]).cross(q[2] - q[0])
	var n1 := (q[4] - q[3]).cross(q[5] - q[3])
	var Ru: Quaternion
	var Rf: Quaternion
	var esik := 0.02 * (q[1] - q[0]).length() * (q[2] - q[0]).length()
	if n0.length() > esik and n1.length() > esik:
		Ru = Quaternion((_ek(q[4] - q[3], n1) * _ek(q[1] - q[0], n0).transposed()).orthonormalized())
		Rf = Quaternion((_ek(q[5] - q[4], n1) * _ek(q[2] - q[1], n0).transposed()).orthonormalized())
	else:
		Ru = Quaternion((q[1] - q[0]).normalized(), (q[4] - q[3]).normalized())
		Rf = Quaternion((q[2] - q[1]).normalized(), (q[5] - q[4]).normalized())
	var h0 := (gp[2] as Transform3D).basis.get_rotation_quaternion()
	var hed: Array[Quaternion] = [(Ru * (gp[0] as Transform3D).basis.get_rotation_quaternion()).normalized(),
		(Rf * (gp[1] as Transform3D).basis.get_rotation_quaternion()).normalized(),
		h0.slerp((Rf * h0).normalized(), el_pay)]      # boş el ön kolla biraz döner, tutan el yerinde kalır
	for i in 3:
		var ata := skel.get_bone_global_pose(skel.get_bone_parent(kem[i])).basis.get_rotation_quaternion()
		_bir(g, skel, kem[i], (ata.inverse() * hed[i]).normalized())
	var tw := {}
	g._burulma_dagit(z, skel.get_bone_pose_rotation(kem[2]), tw)
	for i: int in tw:
		_bir(g, skel, i, tw[i])


## Ham poz sonraki karenin başında geri konur (GDeri._onculuk_geri): düzeltme birikmez
static func _bir(g, skel: Skeleton3D, i: int, q: Quaternion) -> void:
	var ham := skel.get_bone_pose_rotation(i)
	skel.set_bone_pose_rotation(i, q)
	g._on_yaz.append([i, skel.get_bone_pose_rotation(i), ham])


static func _olc(g, once: float, sonra: float, ister: bool) -> void:
	if not OLC or not ister:
		return
	var a: Array = olcum.get_or_add(g.ad, [0, 0, 0, 0.0, 0.0])
	a[0] += 1
	a[1] += int(once > TOL * 1.5)
	a[2] += int(sonra > TOL * 1.5)
	a[3] = maxf(a[3], once)
	a[4] = maxf(a[4], sonra)


static func _dok(g, z: Dictionary, k: Array, s: Vector3, e: Vector3, w: Vector3, e2: Vector3, w2: Vector3, r: float, ws: float, v: Vector2) -> void:
	var t := "DOK %s %s v=%.2f/%.2f r=%.3f s=%s e=%s w=%s e2=%s w2=%s" % [g.ad, z["yan"], v.x, v.y, r * ws, _yz(s, ws), _yz(e, ws), _yz(w, ws), _yz(e2, ws), _yz(w2, ws)]
	for p: Vector3 in [e, w, e2, e2.lerp(w2, 0.5), w2]:
		var d := _derin(k, p)
		t += " %.3f%s" % [d.x * ws, "o" if d.y > 0.5 else "y"]
	print(t)
	if not g.has_meta("dd_dok"):
		g.set_meta("dd_dok", true)
		var sat: PackedFloat32Array = k[4]
		for i in range(0, int(k[1]), 6):
			var x := ""
			for j in int(k[3]):
				x += " %3d" % int(sat[i * int(k[3]) + j] * ws * 100.0)
			print("KESIT %s h=%.2f z0=%.2f:%s" % [g.ad, (i + int(k[0])) * float(k[5]) * ws, int(k[2]) * float(k[6]) * ws, x])


static func _yz(p: Vector3, ws: float) -> String:
	return "(%.2f %.2f %.2f)" % [p.x * ws, p.y * ws, p.z * ws]
