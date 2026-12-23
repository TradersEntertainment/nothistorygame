extends RefCounted
## KUZEY YAKANIN ESKİ DÜNYASI (y3): 2 (kızak yolu), 17o (Pınarlar bataryası), 18 (Hasköy, fıçı köprüsü), 31o ikinci evre (Eyüp), 10g ve 27
## (Galata'nın karşısındaki burun). Kurallar: bölüm betiklerine dokunulmaz; eski çizim layers 0 ile kapanır, ÇARPIŞMASI ve etkileşimi
## yerinde kalır; kit parçası aynı yere, aynı ölçüde konur. Bölümün kendi eşyası dünyadan SONRA kurulduğu için iş iki kare sonra yapılır.
## slipway.gd (_cypress, _tent) ve galata.gd (_fatih_point) semt bayrağı açıksa buradaki koru, asker_cadiri ve burun işlevlerini çağırır.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kz := preload("res://scripts/world/ist/semt/s2_kuzey.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const SEMT := "Kasımpaşa"
const DUNYA := "eski"
const BOLUM := ["2", "17o", "18", "31o", "10g", "27"]
const PARCA := ["kadirga_0", "kadirga_1", "fusta_0", "galata_yuk_a", "galata_yuk_b", "galata_mezarlik", "galata_kayik", "rumeli_kalas", "kutuk_a", "cinar_a", "dut_a", "ihlamur_a", "zeytin_a", "servi_a", "asma_a", "cali_a", "cali_b", "defne_cali_a", "ot_a_a", "ot_b_a", "ot_d_a",
	"ot_kuru_a", "papatya_a", "ev_13_sira", "ev_50_sira", "ev_9_sira", "kilise_tek", "kosmidion_kilise", "kosmidion_sur", "kosmidion_kapi", "kosmidion_mezar", "kosmidion_sutun", "cinar_b", "bag_dalcit30", "bag_agil75", "bag_kuru60_a", "bag_kuru60_yikik", "su_ayazma_kurna", "su_yalak_a", "enkaz_ara19_a", "kiyi_dip31_a",
	"esya_kup_a", "esya_sepet_a", "esya_tahta_a", "esya_tahta_b", "esya_kiris_a", "esya_araba_a", "uskudar_ek_a"]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var f := ebeveyn.get_parent().get_parent() as Node3D          # World1453
	var bolge := String(f.get("region_name"))
	if not bolge in ["slipway", "springs", "horn_bridge", "eyup", "galata"]:
		return
	var y := Node3D.new()
	y.name = "Yerel"
	y.transform = World1453.region(bolge)                        # çocukları bölümün kendi yerelinde
	ebeveyn.add_child(y)
	var g := Gec.new()
	g.sahne = f.get_parent()
	g.bolge = bolge
	g.y = y
	y.add_child(g)


class Gec extends Node:
	var sahne: Node
	var bolge := ""
	var y: Node3D

	func _ready() -> void:
		for i in 3:
			await get_tree().physics_frame
		if not is_instance_valid(sahne) or not is_instance_valid(y):
			return
		var o := load("res://scripts/world/ist/semt/ozel_kuzey_eski.gd")
		if bolge != "galata":
			o.call("ortu_sus", sahne)
		o.call({"slipway": "_kizak", "springs": "_pinarlar", "horn_bridge": "_kopru", "eyup": "_eyup", "galata": "_galata"}[bolge], sahne, y)


# ---------------------------------------------------------------- ortak

## Görünen arazinin yüksekliği (yerel): katı araziye (solid_terrain) ya da geniş zemin kutusuna ışın; bulunmazsa yedek
static func zemin(y: Node3D, yedek := 0.0) -> Callable:
	var bellek := {}
	return func(x: float, z: float) -> float:
		var k := Vector2i(roundi(x * 4.0), roundi(z * 4.0))
		if bellek.has(k):
			return bellek[k]
		var uz := y.get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(y.to_global(Vector3(x, 90.0, z)), y.to_global(Vector3(x, -30.0, z)))
		var h := yedek
		for i in 12:
			var s := uz.intersect_ray(q)
			if s.is_empty():
				break
			var c := s["collider"] as CollisionObject3D
			var u := c.get_parent()
			var kutu := c.get_child(int(s["shape"])) as CollisionShape3D if int(s["shape"]) < c.get_child_count() else null
			if (u != null and u.has_meta("solid_terrain")) or (kutu != null and kutu.shape is BoxShape3D and minf((kutu.shape as BoxShape3D).size.x, (kutu.shape as BoxShape3D).size.z) > 20.0):
				h = y.to_local(s["position"]).y
				break
			q.exclude = q.exclude + [c.get_rid()]
		bellek[k] = h
		return h


## Eski yer örtüsünün (zemin.gd) yeşil küre çalıları ve parlak sarı kümeleri: kit çalısının yanında ayrı bir dil; ot, çiçek, taş kalır
static func ortu_sus(sahne: Node) -> void:
	for m in sahne.find_children("Ortu_m_*", "MultiMeshInstance3D", true, false):
		for t: String in ["Ortu_m_cali", "Ortu_m_kekik", "Ortu_m_devedikeni"]:
			if String(m.name).begins_with(t):
				(m as VisualInstance3D).layers = 0


static func diz(ad: String, bolge: String, tohum: int, z: Callable) -> RefCounted:
	return Diz.bolge(ad, bolge, tohum, z)


static func yay(y: Node3D, ad: String, aglar: Array, L: Array, o := {}) -> void:
	if L.is_empty():
		return
	o["ham"] = true
	Kz.yay(y, ad, aglar, L, o)


static func dik(p: Vector3, cap := 0.8, boy := 0.95, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(cap / 0.69, boy / 0.88, cap / 0.69)), p)


static func fici(k := 0) -> ArrayMesh:
	return Kz.fici_yat(k)


static func ficilar(y: Node3D, ad: String, L: Array, uz2 := 500.0) -> void:
	yay(y, ad, [fici(0), fici(1)], L, {"uz": 28.0, "uz2": uz2})


## Kiriş/kalas istifi: cx boyunca yan yana `en`, `kat` kat; uzun ekseni yerel z (don 0)
static func istif(L: Array, p: Vector3, yaw: float, en: int, kat: int, ara: float, kalin: float, r: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, yaw)
	for k in kat:
		for i in en:
			L.append(Transform3D(b * Basis(Vector3.UP, PI * 0.5 + r.randf_range(-0.03, 0.03)), p + b * Vector3((i - (en - 1) * 0.5) * ara, 0.02 + k * (kalin + 0.012), r.randf_range(-0.12, 0.12))))


## Bölümün kendi koni ağaçları (Scenery.trees, ortak servi ve çınar ağı) meşelik karışığına döner: aynı yer, kit bitkisi
static func agaclar(sahne: Node, y: Node3D, k := 1) -> void:
	var se := Scenery.cypress_mesh()
	var ci := Scenery.plane_tree_mesh()
	for n in sahne.get_children():
		var mi := n as MultiMeshInstance3D
		if mi == null or mi.multimesh == null or mi.layers == 0 or not (mi.multimesh.mesh == se or mi.multimesh.mesh == ci):
			continue
		var G := {"ihlamur_a": [], "dut_a": [], "cinar_a": [], "zeytin_a": []}
		var ol := {"ihlamur_a": 0.62, "dut_a": 1.0, "cinar_a": 0.5, "zeytin_a": 1.05}
		var ad: Array = ["ihlamur_a", "dut_a", "zeytin_a"] if mi.multimesh.mesh == se else ["cinar_a", "ihlamur_a"]
		for i in mi.multimesh.instance_count:
			var t := mi.transform * mi.multimesh.get_instance_transform(i)
			var a: String = ad[(i * 7 + 3) % ad.size()]
			G[a].append(Transform3D(t.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * float(ol[a]) * t.basis.get_scale().x), t.origin))
		Kur.cizimi_kapat(mi)
		for a: String in G:
			yay(y, "Koru_" + a, [Kit.ag(a, k), Kit.ag(a, 2)], G[a], {"uz": 70.0, "hucre": 60.0})


## Yeni konan yığının katısı (yalnız --semt-arsa): b yönünde kutu; oyuncu tomruğun içinden yürümesin
static func kati(y: Node3D, b: Basis, p: Vector3, boy: Vector3) -> void:
	if not Diz.Bayrak.arsa_acik():
		return
	var g := StaticBody3D.new()
	g.name = "Carp_Yigin"
	g.set_meta("semt_carp", "yigin")
	g.set_meta("no_climb", true)
	g.transform = Transform3D(b, p + Vector3(0, boy.y * 0.5, 0))
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = boy
	g.add_child(cs)
	y.add_child(g)


static func kapat_cocuk(n: Node, tutma: Callable = Callable()) -> void:
	for c in n.get_children():
		if c is VisualInstance3D and not (tutma.is_valid() and tutma.call(c)):
			(c as VisualInstance3D).layers = 0


# ---------------------------------------------------------------- 18: Hasköy, fıçı köprüsünün başı

static func _kopru(s: Node, y: Node3D) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1801
	var zy := zemin(y, 0.3)
	# eski silindir fıçı, düz levha kalas: kıyının birleşik donatı ağları (katıları kalır)
	for n in s.get_children():
		if n.has_meta("dressing") and n is Node3D:
			for m in n.get_children():
				if m is MeshInstance3D and (m as MeshInstance3D).get_aabb().end.z < 8.0:
					(m as MeshInstance3D).layers = 0
	var yt: Array = []
	var dk: Array = []
	var kl: Array = []          # ince kalas (3,8 m)
	var kr: Array = []          # kalın kiriş (5 m)
	var hal: Array = []
	var top := func(p: Vector3, yaw: float, en: int, kat: int, der := 1) -> void:
		var b := Basis(Vector3.UP, yaw)
		for k in kat:
			for i in en - k:
				for j in der:
					yt.append(Kz.yatik(b * Basis(Vector3.BACK, r.randf() * TAU), p + b * Vector3((i - (en - k - 1) * 0.5) * 0.81, 0.40 + k * 0.70, (j - (der - 1) * 0.5) * 1.24 + r.randf_range(-0.05, 0.05))))
	# alanın iki yanı (1802): katılarıyla aynı yer
	for sx: float in [-1.0, 1.0]:
		var z := -28.0
		var n := 0
		while z < -2.0:
			n += 1
			if n % 3 != 0:
				top.call(Vector3(sx * 24.5, 0.3, z), PI * 0.5, 4, 3)
			z += 3.4
	istif(kl, Vector3(13.0, 0.3, -9.0), 0.2, 4, 3, 0.5, 0.08, r)
	istif(kl, Vector3(16.5, 0.3, -16.0), -0.3, 4, 3, 0.5, 0.08, r)
	for k in 7:
		dk.append(dik(Vector3(-15.2 + (k % 4) * 0.84, 0.3, -12.0 + (k / 4) * 0.84), 0.8, 0.95, r.randf() * TAU))
	# tezgâh: üç kalas, dört ayak; üstünde rendelenen kalas
	var tb := Basis(Vector3.UP, 0.4)
	var ta: Array = []
	for i in 3:
		ta.append(Transform3D(tb, Vector3(12.0, 1.04, -22.0) + tb * Vector3(0, 0, -0.3 + i * 0.3)))
	yay(y, "Tezgah", [Kz.kiris(2.4, 0.28, 0.09)], ta, {"uz2": 120.0})
	var ay: Array = []
	for i in 4:
		ay.append(Transform3D(tb * Basis(Vector3.BACK, PI * 0.5), Vector3(12.0, 0.68, -22.0) + tb * Vector3(-1.0 + (i % 2) * 2.0, 0, -0.33 + (i / 2) * 0.66)))
	yay(y, "TezgahAyak", [Kz.kiris(0.76, 0.12, 0.12)], ay, {"uz2": 120.0})
	GModel.koy(y, "kazan", Vector3(-15.0, 0.3, -22.0), 0.0, {"uyum": "ayak", "ayak": Vector2(1.3, 1.3), "boy": 0.95})
	# iki yanın yığınları (1803'ün yerleri: aynı tohum, aynı sıra)
	var g := RandomNumberGenerator.new()
	g.seed = 1804
	for sx: float in [-1.0, 1.0]:
		var x := 27.5
		while x < 58.0:
			var p := Vector3(sx * x, 0.3, g.randf_range(-24.0, -12.0))
			var yaw := g.randf_range(-0.3, 0.3)
			yaw += PI * 0.5 if g.randf() < 0.5 else 0.0
			match g.randi() % 4:
				0, 1:
					for q in 12:
						g.randf()
					top.call(p, yaw, 5, 3 if r.randf() < 0.5 else 4, 2)
				2:
					istif(kr, p, yaw, 4, 3, 0.34, 0.24, r)
					hal.append(p + Vector3(1.6, 0, 0.8))
				_:
					GModel.koy(y, "kagni2", p, rad_to_deg(yaw), GModel.gercek_hedef("kagni2", {"carpan": 0.9}))
					for q in 3:
						yt.append(Kz.yatik(Basis(Vector3.UP, yaw + PI * 0.5), p + Basis(Vector3.UP, yaw) * Vector3(0, 1.05, -0.8 + q * 0.75), 0.68, 1.0))
			for q in g.randi_range(2, 4):
				g.randf_range(-2.4, 2.4)
				g.randf_range(2.2, 3.4)
				g.randf()
				g.randi()
			x += g.randf_range(6.5, 9.5)
		for q in 7:
			g.randf_range(-0.3, 0.3)
			g.randf_range(-0.2, 0.2)
		for q in 28:
			g.randf_range(-0.1, 0.1)
			g.randf_range(-0.1, 0.1)
		# seyreden bölüğün sancağı
		var fp := Vector3(sx * 48.0 - sx * 6.2, 0.3, -31.6)
		ay = [Transform3D(Basis(Vector3.BACK, PI * 0.5), fp + Vector3(0, 2.7, 0))]
		yay(y, "SancakDirek", [Kz.tomruk(5.4, 0.05, 6)], ay)
		load("res://scripts/world/ist/kumas.gd").bayrak(y, fp + Vector3(0, 5.2, 0), Vector3(sx, 0, 0), 2.1, 1.4, Color("2e6a3a") if sx < 0.0 else Color("9a2a26"), [], 7)
	# uzak kıyı (Horn'un yığınları): seyrek, büyük fıçı dağları ve kereste
	for sx: float in [-1.0, 1.0]:
		var x := 66.0
		while x < 190.0:
			var p := Vector3(sx * x, 0, r.randf_range(-34.0, -13.0))
			p.y = zy.call(p.x, p.z)
			var t := r.randf()
			var a := r.randf() * PI
			if t < 0.6:
				var en := r.randi_range(5, 8)
				var kt := r.randi_range(3, 5)
				top.call(p, a, en, kt, 2)
				kati(y, Basis(Vector3.UP, a), p, Vector3(en * 0.81, kt * 0.7, 2.4))
			elif t < 0.85:
				istif(kr, p, a, 5, 4, 0.34, 0.24, r)
				kati(y, Basis(Vector3.UP, a), p, Vector3(1.75, 1.0, 5.0))
			else:
				GModel.koy(y, "saman_yigini2", p, r.randf() * 360.0, GModel.gercek_hedef("saman_yigini2", {}))
			x += r.randf_range(9.0, 17.0)
	ficilar(y, "KopruFici", yt)
	ficilar(y, "KopruFiciDik", dk, 200.0)
	yay(y, "KopruKalas", [Kz.kiris(3.8, 0.46, 0.08)], kl, {"uz2": 260.0})
	yay(y, "KopruKiris", [Kz.kiris(5.0, 0.28, 0.24)], kr, {"uz2": 320.0})
	hal.append_array([Vector3(14.8, 0.3, -7.4), Vector3(18.6, 0.3, -14.9), Vector3(4.4, 0.3, -2.4), Vector3(-4.6, 0.3, -3.4)])
	yay(y, "KopruHalat", [Kz.ayir("halat", 0)], hal.map(func(p: Vector3) -> Transform3D: return Transform3D(Basis(Vector3.UP, p.x).scaled(Vector3(1.5, 1.7, 1.5)), p)), {"uz2": 140.0})
	_kopru_parca(s, r)
	agaclar(s, y)
	# köy: ordugâhın ardındaki yamaçta alçak evler, küçük kilise; kıyıda kamış, dut
	var d := diz("Hasköy", "horn_bridge", 18, zy)
	for v: Array in [["ev_13_sira", -78, -52, 20], ["ev_50_sira", -87, -58, 24], ["ev_13_sira", -97, -51, 10], ["ev_9_sira", -92, -71, 18], ["ev_13_sira", -106, -64, 6], ["ev_50_sira", -115, -56, 356],
			["ev_13_sira", 82, -54, 345], ["ev_50_sira", 92, -60, 340], ["ev_13_sira", 102, -53, 350], ["ev_9_sira", 110, -66, 338]]:
		d.ev(v[0], v[1], v[2], v[3])
	d.ev("kilise_tek", -103.0, -82.0, 84.0)
	d.koy("uskudar_ek_a", -83.5, -50.5, 200.0, {"otur": "min"})
	d.duvar([Vector2(-72, -46), Vector2(-84, -45), Vector2(-92, -44)], ["bag_dalcit30"], 3.0)
	for p: Array in [["dut", -70, -56, 1.2], ["dut", -90, -47, 1.0], ["dut", -110, -74, 1.2], ["ihlamur", -120, -70, 0.8], ["dut", 76, -60, 1.1], ["dut", 97, -48, 1.0], ["dut", 118, -60, 1.2], ["zeytin", -64, -40, 1.0], ["zeytin", 68, -44, 1.1]]:
		d.bitki(p[0], p[1], p[2], {"olcek": p[3]})
	for sx: float in [-1.0, 1.0]:
		for i in 150:
			var x: float = sx * (27.0 + d.r.randf() * 120.0)
			if sin(x * 0.21) + sin(x * 0.077) < 0.1:
				continue
			var z: float = -1.2 + d.r.randf_range(-1.6, 1.4)
			d.koy(["ot_d_a", "ot_b_a", "ot_kuru_a"][d.r.randi() % 3], x, z, d.r.randf() * 360.0, {"olcek": Vector3(1.8, d.r.randf_range(3.0, 4.8), 1.8), "dy": -0.3, "ton": d.r.randf_range(0.2, 0.9)})
	for p: Array in [[-31, -4.2, 8], [-34.5, -4.6, 352], [36, -4.4, 14], [62, -4.0, 350]]:
		d.koy("galata_kayik", p[0], p[1], p[2], {"dy": 0.3})
	for i in 40:
		var x: float = d.r.randf_range(-22.0, 22.0)
		var z: float = d.r.randf_range(-30.0, -7.0)
		if absf(x) < 5.5:
			continue
		d.koy(["esya_tahta_a", "esya_tahta_b", "ot_a_a", "ot_kuru_a"][i % 4], x, z, d.r.randf() * 360.0)
	d.bitir(y.get_parent())


## Taşınan yığınlar ve köprünün dubaları: aynı düğümlerin altına kit fıçısı ve kalası (görünürlük, taşıma bölümün elinde)
static func _kopru_parca(s: Node, r: RandomNumberGenerator) -> void:
	var tek := func(ebeveyn: Node3D, m: Mesh, L: Array) -> void:
		for xf: Transform3D in L:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.transform = xf
			mi.set_meta("no_walk", true)
			ebeveyn.add_child(mi)
	var pb := s.get("_pile_barrel") as Node3D
	if pb != null:
		kapat_cocuk(pb)
		var L: Array = []
		for i in 3:
			L.append(Kz.yatik(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, i * 2.1), Vector3(0, 0.4 + (i / 2) * 0.70, (-0.42 + (i % 2) * 0.84) if i < 2 else 0.0), 0.82, 1.35))
		tek.call(pb, fici(0), L)
	var pp := s.get("_pile_plank") as Node3D
	if pp != null:
		kapat_cocuk(pp)
		var L: Array = []
		for i in 6:
			L.append(Transform3D(Basis(Vector3.UP, PI * 0.5 + r.randf_range(-0.05, 0.05)), Vector3(r.randf_range(-0.03, 0.03), 0.05 + i * 0.12, r.randf_range(-0.06, 0.06))))
		tek.call(pp, Kz.kiris(2.2, 0.44, 0.1), L)
	var bol: Array = s.get("sections") if s.get("sections") != null else []
	for sc: Node3D in bol:
		var b := sc.get_node_or_null("Barrels") as Node3D
		if b != null:
			kapat_cocuk(b)
			tek.call(b, fici(0), [Kz.yatik(Basis(Vector3.BACK, r.randf() * TAU), Vector3(-1.3, 0.15, 0), 1.1, 2.2), Kz.yatik(Basis(Vector3.BACK, r.randf() * TAU), Vector3(1.3, 0.15, 0), 1.1, 2.2)])
		var dk := sc.get_node_or_null("Deck") as Node3D
		if dk != null:
			var L: Array = []
			var i := 0
			for c in dk.get_children():
				if c is MeshInstance3D:
					(c as MeshInstance3D).layers = 0
					L.append(Transform3D(Basis(Vector3.UP, r.randf_range(-0.015, 0.015)), (c as Node3D).position + Vector3(r.randf_range(-0.05, 0.05), -0.05, 0)))
					i += 1
			tek.call(dk, Kz.kiris(4.2, 0.45, 0.1), L)


# ---------------------------------------------------------------- 2: kızak yolu

## slipway.gd _cypress: kızağın açıldığı koru. Servinin yeri ve boyu işaretlenir; kit ağacı _kizak'ta dikilir (birleşik ağa pişmez)
static func koru(parent: Node3D, h: float) -> void:
	parent.set_meta("koru", h)


## slipway.gd _tent: düz boyalı prizma yerine ordugâhın keçe çadırı (oyunun kendi çadırı); pişmez, kendi malzemesiyle durur
static func asker_cadiri(parent: Node3D, kirmizi: bool) -> void:
	var tur := "can" if kirmizi else "koni"
	var o: Dictionary = Kz.CADIR._tur(tur, 0)
	Kz.CADIR.ekle(parent, tur, Transform3D(Basis.from_scale(Vector3(float(o["sx"]), 1.0, float(o["sz"])) * 1.05), Vector3(0, 0.02, 0)), Color("e9e0cc") if kirmizi else Color("ddd2ba"), 0)
	for c in parent.get_children():
		c.set_meta("no_bake", true)


static func _kizak(s: Node, y: Node3D) -> void:
	var tr := s.get("track") as Node3D
	if tr == null:
		return
	var L: float = s.get("LENGTH")
	var W: float = s.get("WIDTH")
	var r := RandomNumberGenerator.new()
	r.seed = 1304
	for ad: String in ["_track_gloss", "_track_deco"]:
		if s.get(ad) != null:
			Kur.cizimi_kapat(s.get(ad))
	# döşeme: parlak turuncu tahta değil, çamurlu, yağlı eski kalas
	var n := 0
	for c in tr.get_children():
		if c is StaticBody3D and n < 2:
			for m in c.get_children():
				if m is MeshInstance3D and (m as MeshInstance3D).visible:
					Props.set_pattern(c, Color("4c3b2a"), "wood")
			n += 1
	var k := Node3D.new()
	k.name = "KizakKit"
	k.set_meta("no_walk", true)
	k.transform = y.global_transform.affine_inverse() * tr.global_transform
	y.add_child(k)
	var z90 := Basis(Vector3.UP, PI * 0.5)
	var ray: Array = []
	var zz := 31.0
	while zz > -L - 1.0:
		for rx: float in [-2.3, 2.3]:
			ray.append(Transform3D(z90, Vector3(rx + r.randf_range(-0.03, 0.03), -0.09, zz - 3.0)))
		for sd: float in [-1.0, 1.0]:
			ray.append(Transform3D(z90 * Basis(Vector3.RIGHT, r.randf_range(-0.04, 0.04)), Vector3(sd * (W * 0.5 - 0.15) + r.randf_range(-0.03, 0.03), 0.0, zz - 3.0)))
		zz -= 6.03
	yay(k, "Ray", [Kz.kiris(6.0, 0.3, 0.26)], ray, {"uz2": 260.0})
	var tm: Array = []
	var ta: Array = []
	var q := -31.0
	while q < L:
		if absf(q + 5.6) > 0.9:
			tm.append(Transform3D(Basis(Vector3.UP, r.randf_range(-0.02, 0.02) + (PI if r.randf() < 0.5 else 0.0)) * Basis(Vector3.RIGHT, r.randf() * TAU), Vector3(r.randf_range(-0.12, 0.12), 0.13, -q)))
			for sd: float in [-1.0, 1.0]:
				for dz: float in [-0.3, 0.3]:
					ta.append(Transform3D(Basis(Vector3.UP, r.randf_range(-0.2, 0.2)), Vector3(sd * (W * 0.5 - 0.62), 0.0, -q + dz)))
		q += 2.6
	yay(k, "Tomruk", [Kz.tomruk(W - 0.7, 0.215, 12), Kz.tomruk(W - 0.7, 0.215, 7)], tm, {"uz": 45.0})
	yay(k, "Takoz", [Kz.kiris(0.34, 0.16, 0.15)], ta, {"uz2": 60.0})
	# yer yer yenilenmiş taze kalas, kenar kazıkları
	var yn: Array = []
	for i in 22:
		yn.append(Transform3D(Basis(Vector3.UP, r.randf_range(-0.05, 0.05)), Vector3(r.randf_range(-3.2, 3.2), 0.002, -r.randf_range(-28.0, L - 3.0))))
	yay(k, "YeniKalas", [Kz.kiris(1.8, 0.28, 0.035)], yn, {"uz2": 90.0})
	var kz: Array = []
	q = 0.0
	while q < L:
		for sd: float in [-1.0, 1.0]:
			kz.append(Transform3D(Basis(Vector3.BACK, PI * 0.5 - sd * 0.1), Vector3(sd * (W * 0.5 + 0.06), 0.32, -q)))
			kz.append(Transform3D(Basis(Vector3.BACK, PI * 0.5 - sd * 0.16), Vector3(sd * (W * 0.5 + 0.24), 0.26, -q - 0.16)))
		q += 6.5
	yay(k, "Kazik", [Kz.tomruk(1.05, 0.085, 7)], kz, {"uz2": 120.0})
	# ucu: kalas rampa suya iner
	var aci := deg_to_rad(16.0)
	var rl := 3.3
	var rc := Vector3(0, -sin(aci) * rl * 0.5 - 0.1, -L - 1.0 - cos(aci) * rl * 0.5)
	var rp: Array = []
	for i in 17:
		rp.append(Transform3D(Basis(Vector3.RIGHT, -aci) * z90, rc + Vector3((i - 8) * 0.47, -0.05, 0)))
	yay(k, "Rampa", [Kz.kiris(rl, 0.45, 0.12)], rp)
	var su: Array = []
	for i in 3:
		for sd: float in [-1.0, 1.0]:
			su.append(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(sd * (W * 0.5 - 0.2), -1.0 - i * 0.4, -L - 1.0 - cos(aci) * (1.6 + i * 2.0))))
	yay(k, "SuKazik", [Kz.tomruk(3.0, 0.13, 8)], su)
	var A := {"cinar_a": [], "ihlamur_a": [], "dut_a": [], "zeytin_a": []}
	for c in s.get_children():
		if c.has_meta("koru"):
			var ht: float = c.get_meta("koru")
			var ad: String = ["cinar_a", "ihlamur_a", "dut_a", "cinar_a", "ihlamur_a", "zeytin_a"][int(ht * 971.0) % 6]
			var o: float = (ht + 5.0) / {"cinar_a": 18.0, "ihlamur_a": 13.0, "dut_a": 8.0, "zeytin_a": 7.5}[ad]
			A[ad].append(Transform3D(Basis(Vector3.UP, ht * 37.0) * Basis.from_scale(Vector3.ONE * o), y.global_transform.affine_inverse() * (c as Node3D).global_position))
	for ad: String in A:
		yay(y, "KizakKoru_" + ad, [Kit.ag(ad, 0), Kit.ag(ad, 1), Kit.ag(ad, 2)], A[ad], {"uz": 28.0, "uz1": 95.0, "hucre": 40.0})
	# iki yan: kesilmiş korunun kütükleri, tomruk yığınları, yonga, kuru dal
	var zy := func(x: float, z: float) -> float: return s.call("surface_h", x, z)
	var d := diz("Kasımpaşa", "slipway", 2, zy)
	var tl: Array = []
	for i in 74:
		var sd := 1 if i % 2 == 0 else -1
		var a: Vector2 = s.call("_side_xz", d.r.randf_range(-20.0, L - 8.0), sd, d.r.randf_range(4.2, 30.0))
		d.bitki("kutuk", a.x, a.y, {"olcek": d.r.randf_range(0.7, 1.25)})
	for i in 11:
		var sd := 1 if i % 2 == 0 else -1
		var a: Vector2 = s.call("_side_xz", 1.0 + i * 11.4, sd, 5.6 + (i % 3) * 1.6)
		var b := Basis(Vector3.UP, d.r.randf_range(-0.3, 0.3) + (0.0 if i % 3 else PI * 0.5))
		for kt in 3:
			for j in 5 - kt:
				var p := b * Vector3(0, 0, (j - (4 - kt) * 0.5) * 0.36)
				tl.append(Transform3D(b * Basis(Vector3.RIGHT, j * 1.7 + kt), Vector3(a.x + p.x, float(zy.call(a.x, a.y)) + 0.14 + kt * 0.31, a.y + p.z)))
	yay(y, "KizakTomruk", [Kz.tomruk(4.4, 0.175, 10), Kz.tomruk(4.4, 0.175, 6)], tl, {"uz": 35.0, "uz2": 300.0})
	for i in 44:                                            # korunun altı: kit çalısı (eski küre çalıların yerine)
		var sd := 1 if i % 2 == 0 else -1
		var a: Vector2 = s.call("_side_xz", d.r.randf_range(-18.0, L - 8.0), sd, d.r.randf_range(7.5, 27.0))
		if not s.call("_at_yakin", a.x, a.y):
			d.koy(["defne_cali_a", "cali_a", "cali_b"][i % 3], a.x, a.y, d.r.randf() * 360.0, {"olcek": d.r.randf_range(0.32, 0.6)})
	for i in 90:
		var sd := 1 if i % 2 == 0 else -1
		var a: Vector2 = s.call("_side_xz", d.r.randf_range(-20.0, L - 6.0), sd, d.r.randf_range(1.2, 6.0))
		d.koy(["esya_tahta_a", "esya_tahta_b", "ot_kuru_a", "esya_kiris_a"][i % 4], a.x, a.y, d.r.randf() * 360.0)
	d.bitir(y.get_parent())


# ---------------------------------------------------------------- 17o: Pınarlar bataryası (gece)

static func _pinarlar(s: Node, y: Node3D) -> void:
	var zy := zemin(y, 0.0)
	# demirli donanma: elmas gövdeler yerine P11 kadırga ve fustaları (ateş kadırgası yerinde kalır: söndürme işi ona bağlı)
	var i := 0
	for g in s.get_children():
		if not g.has_meta("glow_ball") or String(g.name) == "FireGalley":
			continue
		var kor: Node = g.get_meta("glow_ball")
		kapat_cocuk(g, func(c: Node) -> bool: return c == kor)
		var uzak := (g as Node3D).position.z > 25.0
		var ad := "fusta_0" if not uzak else ("kadirga_0" if i % 2 == 0 else "kadirga_1")      # P11'in kadırgaları, kürekleri suda
		yay(g as Node3D, "Gemi", [Kit.ag(ad, 0), Kit.ag(ad, 1), Kit.ag(ad, 2)] if not uzak else [Kit.ag(ad, 1), Kit.ag(ad, 2)], [Transform3D(Basis(Vector3.UP, PI), Vector3(0, -0.05, 0))], {"p11": true, "uz": 45.0 if not uzak else 160.0, "uz1": 160.0})
		i += 1
	agaclar(s, y)
	var d := diz("Kasımpaşa", "springs", 17, zy)
	var r: RandomNumberGenerator = d.r
	# kıyıda gemi işçiliği: tomruk, kiriş, yonga; dere boyunda söğüt ve kamış
	var tl: Array = []
	var kr: Array = []
	for p: Array in [[-13.0, -10.0, 0.4], [22.0, -6.5, 1.8], [47.0, -8.0, 0.2], [-24.0, -17.0, 1.2], [37.0, -14.0, 0.9]]:
		var b := Basis(Vector3.UP, p[2])
		var h0: float = zy.call(p[0], p[1])
		for kt in 3:
			for j in 5 - kt:
				var q := b * Vector3(0, 0, (j - (4 - kt) * 0.5) * 0.36)
				tl.append(Transform3D(b * Basis(Vector3.RIGHT, j * 1.7 + kt), Vector3(p[0] + q.x, h0 + 0.14 + kt * 0.31, p[1] + q.z)))
		kati(y, b, Vector3(p[0], h0, p[1]), Vector3(4.4, 0.95, 1.7))
	for p: Array in [[29.0, -8.5, 0.3], [43.0, -5.0, 1.4], [-20.0, -6.0, 0.1]]:
		istif(kr, Vector3(p[0], zy.call(p[0], p[1]), p[1]), p[2], 5, 3, 0.34, 0.24, r)
		kati(y, Basis(Vector3.UP, p[2]), Vector3(p[0], zy.call(p[0], p[1]), p[1]), Vector3(1.75, 0.76, 5.0))
	yay(y, "PinarTomruk", [Kz.tomruk(4.4, 0.175, 10)], tl, {"uz2": 160.0})
	yay(y, "PinarKiris", [Kz.kiris(5.0, 0.28, 0.24)], kr, {"uz2": 160.0})
	var dk: Array = []
	for p: Array in [[-7.0, -1.8], [-6.3, -1.8], [-5.6, -1.8]]:          # barut fıçıları (eski kara silindirlerin yerinde)
		dk.append(dik(Vector3(p[0], 0.0, p[1]), 0.62, 0.74, p[0]))
	var gun: Variant = s.get("GUN")
	if gun is Vector3:
		dk = dk.map(func(t: Transform3D) -> Transform3D: return Transform3D(t.basis, t.origin + (gun as Vector3)))
		for n in s.get_children():
			if n is MeshInstance3D:
				var o := (n as Node3D).position - (gun as Vector3)
				if absf(o.z + 1.8) < 0.05 and o.x < -5.0 and o.x > -7.2 and absf(o.y - 0.35) < 0.05:
					(n as MeshInstance3D).layers = 0
	ficilar(y, "BarutFici", dk, 120.0)
	for k in 26:
		var x := r.randf_range(-34.0, 54.0)
		var z := r.randf_range(-30.0, -6.0)
		d.koy(["kutuk_a", "esya_tahta_a", "esya_tahta_b", "esya_kiris_a"][k % 4], x, z, r.randf() * 360.0)
	for k in 120:
		var x := r.randf_range(-60.0, 90.0)
		if sin(x * 0.19) < 0.2:
			continue
		d.koy(["ot_d_a", "ot_b_a", "ot_kuru_a"][k % 3], x, r.randf_range(-3.2, 0.2), r.randf() * 360.0, {"olcek": Vector3(1.7, r.randf_range(2.6, 4.2), 1.7), "dy": -0.1})
	for p: Array in [[-44, -22, 1.2], [-46, -36, 1.3], [62, -24, 1.2], [64, -38, 1.4], [12, -42, 1.1], [-14, -44, 1.3], [30, -45, 1.2]]:
		d.bitki("zeytin", p[0], p[1], {"olcek": p[2]})
	d.bitir(y.get_parent())


# ---------------------------------------------------------------- 31o, ikinci evre: Eyüp sırtı

static func _eyup(s: Node, y: Node3D) -> void:
	var st := s.get("_stage") as Node3D
	if st == null:
		st = s as Node3D
	var zy := zemin(y, 0.29)
	var mz: Array = []
	var im: Dictionary = s.get("_signs") if s.get("_signs") != null else {}
	for n in st.get_children():
		var mi := n as MeshInstance3D
		var gv := n as Node3D
		if mi == null and n is StaticBody3D:
			for c in n.get_children():
				if c is MeshInstance3D:
					mi = c
		if mi == null or mi.mesh == null:
			continue
		var ol := mi.mesh.get_aabb().size * mi.global_transform.basis.get_scale()
		if absf(ol.x - 0.35) < 0.02 and absf(ol.z - 0.12) < 0.02:          # eğik mezar taşı kutuları
			mi.layers = 0
			var p := gv.position
			mz.append(Transform3D(Basis(Vector3.UP, gv.rotation.y) * Basis(Vector3.RIGHT, 0.07), Vector3(p.x, 0.24, p.z)))
		elif mi.mesh is CylinderMesh and absf(gv.position.x + 10.0) < 0.1 and absf(gv.position.z + 26.0) < 0.1:      # devrik sütun: aynı yer, aynı ölçü
			mi.layers = 0
			var e := Kit.ag("kosmidion_sutun", 0)
			yay(y, "Sutun", [e], [Transform3D(Basis(Vector3.UP, deg_to_rad(40.0)), Vector3(-9.7, 0.27, -26.2))], {"uz2": 220.0})
		elif absf(ol.x - 0.7) < 0.03 and absf(ol.z - 0.25) < 0.03:         # işaret taşları: kutu kalır (el izi üstünde), beyaz yerine yontu taş
			Props.set_pattern(mi, Color("9a917f"), "concrete")
		elif absf(ol.x - 1.4) < 0.03 or (absf(ol.x - 1.6) < 0.03 and absf(ol.y - 1.4) < 0.03):      # pınar teknesi ve ardı
			Props.set_pattern(mi, Color("8f8670"), "concrete")
	yay(y, "Mezar", [Kit.ag("kosmidion_mezar", 0)], mz, {"uz2": 200.0})
	var d := diz("Kosmidion (Eyüp)", "eyup", 31, zy)
	# bölümün üç çınarı (ortak eski ağ): aynı yerlerde kit çınarı; yıldırımın yardığı ağaç iki yana açılan iki gövde
	var bt := st.get_node_or_null("BitkiToplu") as MeshInstance3D
	if bt != null:
		Kur.cizimi_kapat(bt)
		for q: Array in bt.get_meta("bitki_konum", []):
			var p: Vector3 = q[0]
			if String(q[1]).begins_with("cinar") and Vector2(p.x - 1.0, p.z + 36.0).length() < 1.0:
				for sx: float in [-1.0, 1.0]:
					yay(y, "YarikCinar%d" % int(sx), [Kit.ag("cinar_a", 0), Kit.ag("cinar_a", 1), Kit.ag("cinar_a", 2)], [Transform3D(Basis(Vector3.BACK, -sx * 0.2) * Basis(Vector3.UP, 1.1 + sx) * Basis.from_scale(Vector3.ONE * 0.5), p + Vector3(sx * 0.42, -0.1, -0.05))], {"uz": 30.0, "uz1": 90.0})
			else:
				d.koy("cinar_a" if p.x < 0.0 else "cinar_b", p.x, p.z, p.x * 9.0, {"olcek": 0.62, "dy": -0.08})
		for n in st.get_children():                          # yarık ağacın iki silindir gövdesi: katısı kalır, çizimi kapanır
			var gv := n as Node3D
			if gv != null and Vector2(gv.position.x - 1.0, gv.position.z + 36.0).length() < 0.6 and absf(gv.rotation.z) > 0.1:
				kapat_cocuk(gv)
				if gv is VisualInstance3D:
					(gv as VisualInstance3D).layers = 0
	agaclar(st, y)
	var bos := func(x: float, z: float, pay: float) -> bool:
		if x < -21.5 and x > -37.5 and z < -40.5:
			return false
		for i in im:
			if Vector2(im[i][0].x - x, im[i][0].z - z).length() < pay:
				return false
		return true
	# pınarlar: yanında moloz; doğru pınarın ardında yıkık ayazma kemeri
	for i in im:
		if String(im[i][2]) == "spring":
			var p: Vector3 = im[i][0]
			d.koy("enkaz_ara19_a", p.x + 1.9, p.z - 1.4, 40.0, {"olcek": 0.7})
	# terk edilmiş manastır (P17), alanın kuzeybatı köşesinde: yarım kubbeli yıkık kilise, kapı, sur dilimleri; kapısı alana bakar
	var ey := load("res://scripts/world/ist/semt/ozel_eyup.gd")
	ey.call("kilise", d, -29.5, -51.5, 168.0)
	ey.call("kapi", d, -35.0, -38.5, 350.0)
	for v: Array in [[-42.0, -38.0, 188.0, 1.0], [-20.0, -56.0, 262.0, 1.0], [-15.5, -61.5, 170.0, 1.1], [-5.0, -62.5, 352.0, 0.8], [-43.5, -47.0, 84.0, 1.1], [-43.0, -58.0, 270.0, 0.85], [12.0, -62.0, 184.0, 0.9]]:
		ey.call("sur", d, v[0], v[1], v[2], v[3])
	for p: Array in [[-24.5, -42.0, 0], [-38.0, -45.0, 90], [4, -61, 200]]:
		d.koy("enkaz_ara19_a", p[0], p[1], p[2])
	d.koy("kosmidion_sutun", -23.5, -39.0, 30.0)
	for p: Array in [["servi", -39, -52, 0.95], ["servi", -22, -59, 1.05], ["servi", 6, -62, 0.9], ["cinar", 40, -40, 0.7], ["servi", 44, -58, 1.0], ["dut", -42, -30, 1.1], ["zeytin", 38, -18, 1.1], ["zeytin", -44, -12, 1.0]]:
		d.bitki(p[0], p[1], p[2], {"olcek": p[3]})
	d.duvar([Vector2(30, -26), Vector2(38, -32), Vector2(44, -44)], ["bag_kuru60_yikik", "bag_kuru60_a"], 6.2)
	for i in 260:
		var x: float = d.r.randf_range(-44.0, 44.0)
		var z: float = d.r.randf_range(-64.0, -4.0)
		if bos.call(x, z, 2.2):
			d.koy(["ot_a_a", "ot_kuru_a", "ot_b_a", "papatya_a", "ot_a_a", "cali_a"][i % (6 if i % 24 == 5 else 5)], x, z, d.r.randf() * 360.0, {"olcek": d.r.randf_range(0.9, 1.5)})
	d.bitir(y.get_parent())


# ---------------------------------------------------------------- 10g, 27: Galata rıhtımının karşısındaki burun

const SIRT := [Vector2(-118, -14), Vector2(-100, 2), Vector2(-86, 17), Vector2(-74, 30), Vector2(-62, 37), Vector2(-54, 39)]
const SIRT_Y := [4.6, 4.4, 3.4, 1.9, 0.35, 0.0]
const SIRT_W := [26.0, 22.0, 17.0, 13.0, 10.0, 7.5]

## Burnun yüksekliği (Galata yereli; su −1,2). Fatih'in bastığı düzlük (FATIH_POINT ± 4 × 3) y 0'da düzdür
static func burun_h(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var h := -4.0
	for i in SIRT.size() - 1:
		var a: Vector2 = SIRT[i]
		var b: Vector2 = SIRT[i + 1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var u := p.distance_to(a.lerp(b, t)) / (lerpf(SIRT_W[i], SIRT_W[i + 1], t) * (1.0 + 0.16 * Kz.gur(x, z, 13.0)))
		var ust: float = lerpf(SIRT_Y[i], SIRT_Y[i + 1], t) + 0.25 * Kz.gur(x + 90.0, z, 8.0)
		h = maxf(h, lerpf(ust, -4.0, smoothstep(0.35, 1.5, u)))
	var q := Vector2(maxf(absf(x + 60.0) - 4.4, 0.0), maxf(absf(z - 34.0) - 3.4, 0.0)).length()
	return lerpf(-0.015, h, smoothstep(0.0, 8.0, q))


## galata.gd _fatih_point: yeşil küreler yerine tek kara parçası (görüntü; basılan düzlüğün katısı bölümün kendi kutusu)
static func burun(host: Node3D) -> void:
	var renk := func(x: float, z: float, y: float, dik_: float) -> Color:
		var g := Kz.gur(x, z, 9.0)
		var c := Color("6d7440").lerp(Color("84804c"), 0.5 + 0.5 * g)
		if y > 1.6:
			c = c.lerp(Color("8a6a48"), 0.55 * clampf((y - 1.6) * 0.8, 0.0, 1.0))      # sırtta sürülmüş bağ toprağı
		c = c.lerp(Color("85714f"), clampf(0.5 + 0.4 * g - Vector2(x + 60.0, z - 34.0).length() * 0.06, 0.0, 0.8))
		c = c.lerp(Color("5c4b35"), 1.0 - smoothstep(-0.9, 0.1 + 0.25 * g, y))
		return c.darkened(clampf(dik_ * 0.4, 0.0, 0.2))
	load("res://scripts/level/zemin.gd").yore("kiyi", host, {"su_y": -1.2})
	var m := LowPoly.terrain(-150.0, -40.0, -42.0, 56.0, 74, 66, burun_h, renk)
	m.name = "Burun"
	var k := Node3D.new()                                  # kök burnun kendi yerinde: ozel_galata_eski orijindeki kutuları gizler (x < -50 dışında)
	k.name = "BurunYeri"
	k.position = Vector3(-95.0, 0.0, 7.0)
	m.position = -k.position
	k.add_child(m)
	host.add_child(k)


static func _galata(_s: Node, y: Node3D) -> void:
	var d := diz("Pera bağları", "galata", 10, burun_h)
	# sırtta bağ: kuru duvarlı üç taraça, asma sıraları; tepede ağıl; kıyıda kamış, çekili kayık
	for w: Array in [[Vector2(-112, 8), Vector2(-94, 24)], [Vector2(-103, 0), Vector2(-86, 14)]]:
		d.duvar([w[0], w[1]], ["bag_kuru60_a", "bag_kuru60_a", "bag_kuru60_yikik"], 6.2)
	for i in 5:
		for k in 9:
			var a := Vector2(-110, 6).lerp(Vector2(-92, 22), k / 8.0) + Vector2(5.2, -5.4) * (0.35 + i * 0.36)
			if burun_h(a.x, a.y) > 0.8:
				d.koy("asma_a", a.x, a.y, 48.0 + d.r.randf_range(-8, 8), {"olcek": Vector3(0.95, 0.9, 0.95) * d.r.randf_range(0.85, 1.1)})
	d.koy("bag_agil75", -84.0, 8.0, 130.0, {"olcek": 0.9})
	for p: Array in [["cinar", -70.5, 37.5, 0.62], ["dut", -79, 33, 1.1], ["zeytin", -77, 22, 1.2], ["dut", -90, 8, 1.2], ["zeytin", -98, -6, 1.2], ["ihlamur", -106, -10, 0.8], ["zeytin", -66, 43.5, 1.0], ["dut", -112, -4, 1.1], ["cinar", -118, 4, 0.7]]:
		d.bitki(p[0], p[1], p[2], {"olcek": p[3]})
	for i in 1300:
		var x: float = d.r.randf_range(-122.0, -45.0)
		var z: float = d.r.randf_range(-22.0, 52.0)
		var h := burun_h(x, z)
		if h > -1.75 and h < -0.85:
			d.koy(["ot_d_a", "ot_b_a", "ot_kuru_a"][i % 3], x, z, d.r.randf() * 360.0, {"olcek": Vector3(1.8, d.r.randf_range(2.8, 4.4), 1.8), "dy": -0.1, "ton": d.r.randf_range(0.2, 0.9)})
		elif h > -0.4 and i % 7 == 0 and Vector2(x + 60, z - 34).length() > 5.5:
			d.koy(["ot_a_a", "ot_kuru_a", "papatya_a", "ot_b_a", "cali_a"][i % 5], x, z, d.r.randf() * 360.0)
	d.koy("galata_kayik", -51.5, 34.5, 70.0, {"dy": 0.25})
	d.bitir(y.get_parent())
