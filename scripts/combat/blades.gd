class_name Blades
extends RefCounted
## Kılıç ve kalkan modelleri. Kabza orijinde, namlu +Y yönünde (el onu tutar).
##   kilij: Osmanlı kılıcı (ucu kıvrık, yelmanlı) · spathion: Bizans düz kılıcı (haç balçak) · shield: yuvarlak kalkan

const Bekle := preload("res://scripts/veri/bekle.gd")

const STEEL := Color("c9ced6")

## Dövüş kılıçları: ad → kuşananın her şeyi. Yeni ordunun kılıcı buraya bir satırdır; dövüş kodu ada bakmaz.
##   taraf: Melee tarafı · kur: çizilen kılıç ("kilij" kıvrık, "spathion" düz) · tahta: talim eşi (EsyaModel.k38_el) · tutus: Kavrama
##   satırı (kişinin elinde) · tip: taşıyanın kadro tipi (gderi_tip) · kalkan: Kavrama kalkanı · kalkan_renk: çizilen kalkan
##   kalkan_model: oyuncunun kalkanı [model, boy, ön yüz ekseni] · el: oyuncunun elindeki gerçek kılıç: model, e (eksenleri),
##   kabza (sapın tutulan boyu, düğümün Y'si, m), tut (HandRig GRIPS_MODEL satırı:
##   arac/tutus_uydur.py yazar), kay (elin sap boyunca yeri)
const SILAH := {
	"kilij": {"taraf": "osm", "kur": "kilij", "tahta": "tahta_kilic_egri", "tutus": "sword", "tip": "osm_asker", "kalkan": "shield_osm",
		"kalkan_renk": Color("2f5a4a"), "kalkan_model": ["silah/silah_kalkan_osm2", 0.62, Vector3(-1, 0, 0)],
		"el": {"model": "silah/silah_kilic", "e": [Vector3(0, 1, 0), Vector3(0, 0, -1)],
			"kabza": Vector2(-0.07, 0.0), "tut": "kilic", "kay": -0.04}},
	"spathion": {"taraf": "byz", "kur": "spathion", "tahta": "tahta_kilic_duz", "tutus": "spathion", "tip": "biz_asker", "kalkan": "shield_biz",
		"kalkan_renk": Color("7a2a24"), "kalkan_model": ["silah/silah_bizans_kalkan", 0.85, Vector3(0, -1, 0)],
		"el": {"model": "silah/silah_spathion", "e": [Vector3(1, 0, 0), Vector3(0, 0, 1)],
			"kabza": Vector2(-0.07, 0.0), "tut": "kilic", "kay": -0.04}},
}


static func bilgi(ad: String) -> Dictionary:
	return SILAH.get(ad, SILAH["spathion"])


## Dövüşen kişiyi kuşatır (rakip, bitiricideki ikiz): kılıç sağ ön kolda, kalkan sol ön kolda. "esya_tur"/"esya_kok" elin
## tutuşudur (Kavrama): ikizde bu ikisi yoktu, kılıç bileğe yapışık duruyor, parmaklar açık kalıyordu.
## Döner: {bag: kılıcın bağlama düğümü, kilic, kalkan}
static func kusan(rg: RefCounted, ad: String, kalkan_mi: bool, renk: Color) -> Dictionary:
	var d := {"bag": null, "kilic": null, "kalkan": null}
	var er: Node3D = rg.get("elbow_r") if rg else null
	if er:
		var bag := Node3D.new()
		bag.position = Vector3(0, -0.26, 0.02)
		bag.rotation_degrees = Vector3(90, 0, 0)
		er.add_child(bag)
		var k := kilic(bag, ad)
		k.scale = Vector3.ONE * 1.25
		bag.set_meta("esya_tur", bilgi(ad)["tutus"])
		bag.set_meta("esya_kok", k)
		d["bag"] = bag
		d["kilic"] = k
	var el: Node3D = rg.get("elbow_l") if rg else null
	if el and kalkan_mi:
		# Bağlama düğümünü Rig her karede önkolun dış yüzüne oturtur (el kalkanın arkasında kalır)
		var sm := Node3D.new()
		el.add_child(sm)
		var ks := shield(sm, renk)
		sm.set_meta("esya_kok", ks)      # model kalkan düşen kalkanla gider
		rg.set("arm_shield", sm)
		d["kalkan"] = ks
	return d


## Kılıcı adıyla çizer (parent'ın altında, kabza orijinde)
static func kilic(parent: Node3D, ad: String) -> Node3D:
	return kilij(parent) if str(bilgi(ad)["kur"]) == "kilij" else spathion(parent)


static func kilij(parent: Node3D) -> Node3D:
	var s := Node3D.new()
	parent.add_child(s)
	Props.cyl(s, 0.022, 0.16, Vector3(0, -0.02, 0), Color("3a2418"), Vector3.ZERO, 6)
	Props.ball(s, 0.03, Vector3(0, -0.11, 0), Color("c8a040"), Vector3(1, 0.8, 1), 6)
	Props.box(s, Vector3(0.16, 0.025, 0.04), Vector3(0, 0.07, 0), Color("c8a040"))
	# Kıvrık namlu: uca doğru öne eğilen dilimler, son dilim yelman (genişler). Her dilim kendi doğrultusunda
	# (eğrinin gittiği yana) yatar, ortası dilimin ortasındadır; uçlar hafif bindirilir (yandan bakınca kesintisiz yay;
	# önceden dilimler ters yana yatıyordu: namlu şimşek gibi zikzak görünüyordu)
	var y := 0.08
	var z := 0.0
	for i in 6:
		var h := 0.13
		var a := 3.0 + i * 3.2
		var r := deg_to_rad(a)
		Props.box(s, Vector3(0.012, h * 1.06, 0.045 if i < 5 else 0.06), Vector3(0, y + h * 0.5 * cos(r), z + h * 0.5 * sin(r)),
			STEEL, Vector3(a, 0, 0))
		y += h * cos(r)
		z += h * sin(r)
	return s


## Türk yayı (kısa, kasanları öne kıvrık): kabza orijinde, kollar ±Y, kiriş -Z yanında (okçuya dönük), uçlar kirişe
## oturur. Parçalar `b`nin içine eklenir (çağıran "Bow" düğümünü kendisi kurar). Dilimler eğrinin teğetine yatar; eskiden
## açı teğetin üç katıydı (yay taraklı görünüyordu), kiriş uçlardan 11 cm taşıyordu, kollar kirişten uzağa bükülüyordu.
static func bow_parts(b: Node3D, wood := Color("5a3a22")) -> void:
	var pts: Array[Vector2] = [Vector2(-0.46, -0.055), Vector2(-0.41, -0.085), Vector2(-0.3, -0.065), Vector2(-0.15, -0.022),
		Vector2(0.0, 0.0), Vector2(0.15, -0.022), Vector2(0.3, -0.065), Vector2(0.41, -0.085), Vector2(0.46, -0.055)]
	for i in pts.size() - 1:
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[i + 1]
		var d := q - p
		var grip := i == 3 or i == 4
		Props.box(b, Vector3(0.034 if grip else 0.026, d.length() * 1.1, 0.034 if grip else 0.024), Vector3(0, (p.x + q.x) * 0.5, (p.y + q.y) * 0.5),
			wood.darkened(0.15) if grip else wood, Vector3(rad_to_deg(atan2(d.y, d.x)), 0, 0))
	Props.box(b, Vector3(0.042, 0.1, 0.042), Vector3(0, 0, -0.004), Color("3a2418"))
	Props.box(b, Vector3(0.006, 0.92, 0.006), Vector3(0, 0, -0.055), Color("e8e0cc"))


static func spathion(parent: Node3D) -> Node3D:
	var s := Node3D.new()
	parent.add_child(s)
	Props.cyl(s, 0.022, 0.15, Vector3(0, -0.02, 0), Color("4a2e1c"), Vector3.ZERO, 6)
	Props.ball(s, 0.035, Vector3(0, -0.11, 0), Color("b8b0a0"), Vector3.ONE, 6)
	Props.box(s, Vector3(0.24, 0.03, 0.04), Vector3(0, 0.07, 0), Color("b8b0a0"))
	Props.box(s, Vector3(0.012, 0.74, 0.05), Vector3(0, 0.45, 0), STEEL)
	Props.box(s, Vector3(0.012, 0.08, 0.03), Vector3(0, 0.85, 0), STEEL, Vector3(0, 0, 0))
	return s


## Yere bırakılmış kılıç: gerçek modelle, yassı yüzü üstüne yatar ve görünen zeminin eğimine uyar (düşen kılıç kutulardan yapılmış
## bir haçtı, namlusu yokuşa gömülüyordu). yer: kabzanın dünya yeri · aci: namlunun yönü (derece, 0 = +Z). Döner: kılıcın düğümü
static func yerde(kok: Node3D, ad: String, yer: Vector3, aci := 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = "YerdeKilic"
	kok.add_child(n)
	var s := kilic(n, ad)
	var em: GDScript = load("res://scripts/player/esya_model.gd")
	var el: Dictionary = bilgi(ad)["el"]
	em.degistir(s, el["model"], {"e": el["e"]})
	Props.strip_outlines(s)
	var k := AABB()
	var ilk := true
	for c in s.find_children("*", "MeshInstance3D", true, false):
		if c.is_queued_for_deletion():
			continue
		var b := Transform3D()
		var q: Node = c
		while q != s:
			b = (q as Node3D).transform * b
			q = q.get_parent()
		var kk: AABB = b * (c as MeshInstance3D).get_aabb()
		k = kk if ilk else k.merge(kk)
		ilk = false
	# Namlu (+Y) düğümün +Z'sine, ince ekseni yukarı
	s.basis = Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT) if k.size.x < k.size.z else Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP)
	s.position.y = -(k.position.x if k.size.x < k.size.z else k.position.z)
	# Kabza ve uç kendi altındaki zemine değer; ortası tümsekteyse o kadar kalkar
	var ileri := Vector3(sin(deg_to_rad(aci)), 0, cos(deg_to_rad(aci)))
	var yan := Vector3.UP.cross(ileri)
	var y := func(p: Vector3) -> Vector3:
		var fy := Unclip.floor_y(kok, p, 0.8, 1.6, true)
		return Vector3(p.x, yer.y if is_nan(fy) else fy, p.z)
	var a: Vector3 = y.call(yer + ileri * k.position.y)
	var u: Vector3 = y.call(yer + ileri * k.end.y)
	var z := (u - a).normalized()
	var sg: Vector3 = y.call(yer + yan * 0.12)
	var sl: Vector3 = y.call(yer - yan * 0.12)
	var x := sg - sl
	x = (x - z * x.dot(z)).normalized() if absf(x.y) < 0.12 else yan
	var ust := z.cross(x).normalized()
	var bas := a - z * k.position.y
	var orta: Vector3 = y.call(yer + ileri * (k.position.y + k.end.y) * 0.5)
	bas.y += clampf(orta.y - a.lerp(u, 0.5).y, 0.0, 0.1) + 0.004
	n.global_transform = Transform3D(Basis(ust.cross(z).normalized(), ust, z), bas)
	return n


static func shield(parent: Node3D, color: Color, boss := Color("c8a040")) -> Node3D:
	var s := Node3D.new()
	parent.add_child(s)
	Props.cyl(s, 0.3, 0.04, Vector3.ZERO, color, Vector3(90, 0, 0), 14)
	Props.cyl(s, 0.31, 0.02, Vector3(0, 0, -0.005), color.darkened(0.35), Vector3(90, 0, 0), 14)
	Props.ball(s, 0.07, Vector3(0, 0, 0.03), boss, Vector3(1, 1, 0.6), 8)
	return s


## Hikmet Amca'nın babadan kalma çiftesi (av tüfeği): dipçik orijinde, iki namlu +Y yönünde. Boy ~1.1 m.
## Fitilli tüfek (asker elinde; +Z namlu): ahşap kundak, demir namlu, fitil. dip: dipçiğin yerel z'si. "tufek" meta'sı GDeri'ye
## [dipçik, kabza, ön kundak] yerlerini verir (tüfek modelin omzuna dayanır, iki el kavrar)
static func tufek(g: Node3D, dip := -0.325) -> void:
	Props.box(g, Vector3(0.07, 0.09, 0.55), Vector3(0, 0, dip + 0.275), Color("5a3a22"))
	Props.cyl(g, 0.028, 0.75, Vector3(0, 0.03, dip + 0.775), Color("3a3a40"), Vector3(90, 0, 0), 6, 0.0)
	Props.ball(g, 0.025, Vector3(0.05, 0.08, dip + 0.205), Color("ff8a30")).name = "Fitil"
	if EsyaModel.k38(g, "esya_fitilli_tufek", {"e": [Vector3(-1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 0, 1), "y": "merkez", "keep": ["Fitil"]}) != null:
		var ft := g.get_node("Fitil") as Node3D
		ft.scale = Vector3.ONE * 0.2                    # fitilin közü ipin ucunda (4 cm yukarıda, havada bir topçuktu)
		ft.position = Vector3(0.004, 0.058, dip + 0.437)
	g.set_meta("tufek", [dip, dip + 0.24, dip + 0.66])


static func shotgun(parent: Node3D) -> Node3D:
	var s := Node3D.new()
	parent.add_child(s)
	var wood := Color("7a4a26")
	var metal := Color("3a3c42")
	Props.box(s, Vector3(0.05, 0.34, 0.12), Vector3(0, 0.17, -0.01), wood, Vector3(-6, 0, 0))    # dipçik
	Props.box(s, Vector3(0.045, 0.14, 0.06), Vector3(0, 0.39, 0.03), wood.darkened(0.15))      # kabza
	Props.box(s, Vector3(0.06, 0.12, 0.07), Vector3(0, 0.51, 0.045), metal.lightened(0.2))     # kilit
	Props.box(s, Vector3(0.012, 0.06, 0.05), Vector3(0, 0.46, -0.02), metal)                   # tetik korkuluğu
	for sx: float in [-0.013, 0.013]:
		Props.cyl(s, 0.013, 0.6, Vector3(sx, 0.87, 0.06), metal, Vector3.ZERO, 6)            # iki namlu
	Props.box(s, Vector3(0.04, 0.22, 0.03), Vector3(0, 0.68, 0.035), wood)                     # ön kundak
	EsyaModel.k38_el(s, "cifte", Transform3D(Basis.IDENTITY, Vector3(0, 0.49, 0.045)))         # G38: gerçek model, aynı yer ve boy
	return s


## Mızrak (sahibi: "mızrak sapları eski, kara çizgili"): konik ahşap sap, demir yüksük, elmas kesitli yaprak uç, dip
## sivrisi. Dış çizgi yok, ahşap damarlı, demir metal (yeni modellerle tek görsel dil). Ağlar ve malzemeler bir kez kurulur,
## bütün askerler paylaşır. Sap +Y boyunca `alt` y'den başlar, `boy` uzunluğunda; alt yarıçap `r` (Kavrama "spear"
## tutuş yarıçapı aynı kalır: parmaklar sapa oturur), uca doğru %25 incelir. Uç sapın üstünde.
static var _mz: Dictionary = {}
const SAP_W := 48
const SAP_H := 768
const SAP_ORTA := Color(0.833, 0.787, 0.726)      # _sap_resmi piksellerinin ortalaması


static func mizrak(parent: Node3D, alt: float, boy: float, r: float) -> void:
	var anahtar := "%.3f|%.3f" % [boy, r]
	if not _mz.has(anahtar):
		_mz[anahtar] = _mizrak_ag(boy, r)
	var ag: Array = _mz[anahtar]
	for i in ag.size():
		var mi := MeshInstance3D.new()
		mi.mesh = ag[i][0]
		mi.position = Vector3(0, alt + float(ag[i][1]), 0)
		parent.add_child(mi)


static func _mizrak_mat(metal: bool) -> StandardMaterial3D:
	var k := "metal" if metal else "ahsap"
	if _mz.has(k):
		return _mz[k]
	var m := StandardMaterial3D.new()
	if metal:
		# Dövme demir: ortam yansıması az olan sahnelerde tam metal kapkara okunuyordu; yarı metal, açık çelik grisi
		m.albedo_color = Color("aeb3ba")
		m.metallic = 0.55
		m.roughness = 0.42
	else:
		# Dişbudak sap: sıcak açık kahve, boyuna damar (gürültü dokusu boyuna uzatılmış; çarpanla koyulaşır)
		m.albedo_color = Color("b48a5a")
		if OS.has_environment("GDERI_MIZRAKSAP0"):
			m.albedo_texture = Props._noise("wood")
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(1.2, 0.18, 1.2)
		else:
			# G38 (kör eleştiri: "sap dokusuz, kurşun kalem gibi"): damar, budak, el yağıyla kararmış tutuş yeri
			m.albedo_texture = _sap_dokusu()
			m.albedo_color = Color("c39a68")
		m.roughness = 0.7
	_mz[k] = m
	return m


## G38 mızrak sapının dokusu (bir kez kurulur, bütün mızraklar paylaşır): u sapın çevresi, v boyu (alt uç v=1). Boyuna ince
## damar, birkaç budak, dipten 0,7-1,5 m arası elin kararttığı yer, dipte toprak kiri. Renk çarpanı (ortalaması 1'e yakın gri).
static func _sap_dokusu() -> ImageTexture:
	# Pikseller (50-120 ms) işçi iş parçacığında üretilir: ilk mızrak oyun ortasında doğunca kare takılıyordu.
	# O birkaç karede sap dokunun ortalama renginde düz görünür
	var bos := Image.create_empty(SAP_W, SAP_H, false, Image.FORMAT_RGB8)
	bos.fill(SAP_ORTA)
	bos.generate_mipmaps()
	var doku := ImageTexture.create_from_image(bos)
	var kutu: Array[Image] = []
	var is_no := WorkerThreadPool.add_task(func() -> void: kutu.append(_sap_resmi()), false, "mizrak_sapi")
	_sap_bekle(doku, kutu, is_no)
	return doku


static func _sap_bekle(doku: ImageTexture, kutu: Array[Image], is_no: int) -> void:
	var agac := Engine.get_main_loop() as SceneTree
	var bekle := func() -> void: Bekle.gorev(is_no)
	agac.root.tree_exiting.connect(bekle)      # iş sürerken oyundan çıkılınca süreç çöküyordu (signal 11)
	while not WorkerThreadPool.is_task_completed(is_no):
		await agac.process_frame
	agac.root.tree_exiting.disconnect(bekle)
	bekle.call()
	doku.update(kutu[0])


static func _sap_resmi() -> Image:
	const W := SAP_W
	const H := SAP_H
	var rng := RandomNumberGenerator.new()
	rng.seed = 4117
	var damar := PackedFloat32Array()      # her damar çizgisinin koyuluğu ve kayması
	for i in W:
		damar.append(rng.randf())
	var budak: Array = []
	for i in 7:
		budak.append(Vector3(rng.randf_range(0.0, W), rng.randf_range(30.0, H - 60.0), rng.randf_range(2.2, 4.0)))
	var fn := FastNoiseLite.new()
	fn.seed = 9
	fn.frequency = 0.02
	var b := PackedByteArray()
	b.resize(W * H * 3)
	var k := 0
	for y in H:
		var boy := 1.0 - y / float(H)             # 0 dip, 1 uç
		var el := smoothstep(0.24, 0.33, boy) * (1.0 - smoothstep(0.5, 0.6, boy))
		var kir := 1.0 - smoothstep(0.0, 0.12, boy)
		var kay := fn.get_noise_1d(y * 1.3) * 3.0
		# Yalnız bu satıra değen budaklar ve satırın sabitleri: her pikselde baştan hesaplanınca ilk mızrak oyunu takıyordu
		var yakin := budak.filter(func(q: Vector3) -> bool: return absf(y - q.y) * 0.28 < q.z * 3.0 + 0.01)
		var kat := 1.0 - 0.26 * el - 0.34 * kir
		var ky := 0.97 - 0.04 * el
		var km := 0.9 - 0.06 * el
		for x in W:
			var egri := kay
			var koyu := 0.0
			for q: Vector3 in yakin:
				var dx := absf(x - q.x)
				dx = minf(dx, W - dx)
				var dy := (y - q.y) * 0.28
				var r2 := dx * dx + dy * dy
				if r2 < q.z * q.z * 9.0:
					var r := sqrt(r2) / q.z
					koyu = maxf(koyu, 0.55 * (1.0 - smoothstep(0.55, 1.1, r)) + 0.16 * (1.0 - smoothstep(1.0, 3.0, r)) * (0.5 + 0.5 * sin(r * 9.0)))
			var xs := fposmod(x + egri, W)
			var i0 := int(xs) % W      # fposmod yuvarlamada W'nin kendisini verebilir
			var d := lerpf(damar[i0], damar[(i0 + 1) % W], xs - i0)
			var g := 1.0 - 0.34 * pow(d, 2.2) + 0.1 * fn.get_noise_2d(x * 6.0, y * 0.35) - koyu
			g *= kat
			b[k] = int(clampf(g * 1.02, 0.0, 1.0) * 255.0)
			b[k + 1] = int(clampf(g * ky, 0.0, 1.0) * 255.0)
			b[k + 2] = int(clampf(g * km, 0.0, 1.0) * 255.0)
			k += 3
	var im := Image.create_from_data(W, H, false, Image.FORMAT_RGB8, b)
	im.generate_mipmaps()
	return im


## G38: elle yontulmuş sap: hafif düzensiz kalınlık ve birkaç milimetre eğrilik (kusursuz silindir kaleme benziyordu)
static func _sap_agi(boy: float, r: float, mat: Material) -> ArrayMesh:
	const N := 10
	const M := 14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in M + 1:
		var t := j / float(M)
		var y := (t - 0.5) * boy
		var kal := r * lerpf(1.0, 0.75, t) * (1.0 + 0.035 * sin(t * 23.0 + 1.0) + 0.025 * sin(t * 41.0))
		var orta := Vector3(sin(t * PI) * 0.005, 0.0, sin(t * PI * 2.0) * 0.004)
		for i in N + 1:
			var a := TAU * i / N
			var n := Vector3(cos(a), 0.0, sin(a))
			st.set_normal(n)
			st.set_uv(Vector2(i / float(N), 1.0 - t))
			st.add_vertex(orta + n * kal * (1.0 + 0.03 * sin(a * 2.0 + t * 7.0)) + Vector3(0, y, 0))
	for j in M:
		for i in N:
			var p := j * (N + 1) + i
			for q: int in [p, p + 1, p + N + 1, p + 1, p + N + 2, p + N + 1]:
				st.add_index(q)
	var ag := st.commit()
	ag.surface_set_material(0, mat)
	return ag


## [[ağ, y], ...]: sap (orta y), yüksük, uç (taban y), dip sivrisi
static func _mizrak_ag(boy: float, r: float) -> Array:
	var ahsap := _mizrak_mat(false)
	var demir := _mizrak_mat(true)
	var sap := CylinderMesh.new()
	sap.top_radius = r * 0.75
	sap.bottom_radius = r
	sap.height = boy
	sap.radial_segments = 10
	sap.rings = 1
	sap.material = ahsap
	var sap_ag: Mesh = sap if OS.has_environment("GDERI_MIZRAKSAP0") else _sap_agi(boy, r, ahsap)
	var yuksuk := CylinderMesh.new()
	yuksuk.top_radius = r * 0.95
	yuksuk.bottom_radius = r * 1.2
	yuksuk.height = 0.12
	yuksuk.radial_segments = 10
	yuksuk.rings = 1
	yuksuk.material = demir
	var dip := CylinderMesh.new()
	dip.top_radius = r * 1.05
	dip.bottom_radius = 0.003
	dip.height = 0.09
	dip.radial_segments = 8
	dip.rings = 1
	dip.material = demir
	# Yaprak uç: taban (0), en geniş yer (h1, ±w), sivri uç (H); kesit elmas (ortada sırt ±t, kenarlar keskin)
	var H := 0.32
	var h1 := 0.09
	var w := 0.042
	var t := 0.011
	var B := Vector3(0, 0, 0)
	var T := Vector3(0, H, 0)
	var L := Vector3(-w, h1, 0)
	var R := Vector3(w, h1, 0)
	var F := Vector3(0, h1, t)
	var K := Vector3(0, h1, -t)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var orta := Vector3(0, h1, 0)
	for tri: Array in [[B, F, L], [B, R, F], [B, K, R], [B, L, K], [T, L, F], [T, F, R], [T, R, K], [T, K, L]]:
		# Yüz normali dışa (ucun ekseninden uzağa); sarım da ona uyar (Godot: ön yüz saat yönünde). Ters sarımda iki yüzlü malzeme
		# normali çeviriyor, demir uç ışığın öbür yanından aydınlanıyordu
		var a: Vector3 = tri[0]
		var b: Vector3 = tri[1]
		var c: Vector3 = tri[2]
		var n := (b - a).cross(c - a).normalized()
		if n.dot((a + b + c) / 3.0 - orta) < 0.0:
			n = -n
		for v: Vector3 in ([a, c, b] if (b - a).cross(c - a).dot(n) > 0.0 else [a, b, c]):
			st.set_normal(n)
			st.add_vertex(v)
	var uc := st.commit()
	var demir2 := demir.duplicate() as StandardMaterial3D
	demir2.cull_mode = BaseMaterial3D.CULL_DISABLED
	uc.surface_set_material(0, demir2)
	return [[sap_ag, boy * 0.5], [yuksuk, boy - 0.02], [uc, boy + 0.03], [dip, -0.04]]


## Ok demeti (sahibi: "ok demeti eski, kara çizgili"; eskisi 18 kalın çubuk + iki kutu bilezikti): 37 ok sıkı demet, iki
## yerden kenevir iple üçer tur sarılı, düğümlü. Ok boyu yerel Z boyunca, uçlar +Z (BattleExtras.arrow_bundle sözleşmesi);
## ok z −0,44…+0,48, demet yarıçapı (ip dahil) DEMET_R. Ahşap sap (sekiz yüz, her ok biraz başka ton ve boy), koyu dövme
## demir temren (dört köşe, 5,5 cm), üç kaz tüyü (mat, iki yüzlü), ip; içte koyu dolgu (aralardan karşı taraf görünmez);
## dış çizgi yok. Ağ bir kez kurulur (beş yüzey), bütün demetler paylaşır. Fable ilk turu: ip gevşek, temren gök
## yansıtıp mavi, tüy levha gibi, sap köşeli, demet seyrek → hepsi bu sürümde.
const DEMET_R := 0.043


static func ok_demeti(parent: Node3D) -> Node3D:
	if not _mz.has("okd"):
		_mz["okd"] = _ok_demeti_ag()
	var mi := MeshInstance3D.new()
	mi.name = "OkDemeti"
	mi.mesh = _mz["okd"]
	parent.add_child(mi)
	return mi


static func _ok_mat(tur: String) -> StandardMaterial3D:
	var k := "ok_" + tur
	if _mz.has(k):
		return _mz[k]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	match tur:
		"sap":
			m.albedo_texture = Props._noise("wood")
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(6.0, 6.0, 0.25)
			m.roughness = 0.8
		"demir":
			# Dövme demir: koyu, yarı mat (açık çelik gibi gök yansıtıp maviye dönmesin)
			m.metallic = 0.2
			m.roughness = 0.62
		"tuy":
			m.roughness = 0.95
			m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		"ip":
			m.albedo_texture = Props._noise("wood")
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(14.0, 14.0, 14.0)
			m.roughness = 0.95
	_mz[k] = m
	return m


static func _ok_demeti_ag() -> ArrayMesh:
	var sap := SurfaceTool.new()
	var tem := SurfaceTool.new()
	var tuy := SurfaceTool.new()
	var ip := SurfaceTool.new()
	for s: SurfaceTool in [sap, tem, tuy, ip]:
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	# Yerleşim: merkez + 6 + 12 + 18 (halkalar 1,08 cm arayla; sap çapı 1,04 cm: saplar birbirine değer)
	var ara := 0.0108
	var yer: Array[Vector2] = [Vector2.ZERO]
	for halka: int in [1, 2, 3]:
		var n: int = 6 * halka
		for i in n:
			var a := TAU * i / n + halka * 0.35
			yer.append(Vector2(cos(a), sin(a)) * ara * halka)
	var rs := 0.0052
	var dis_yuz := ara * 3.0 + rs
	var tuy_renk: Array[Color] = [Color("ccc3ae"), Color("ccc3ae"), Color("b9ad95"), Color("8a7a66"), Color("5e4e40")]
	var demir := Color("46484b")
	# İç dolgu: ikinci halkanın içinde koyu silindir (sap araları boş görünmesin)
	_boru(sap, Vector3.ZERO, Vector3(0, 0, 1), -0.36, 0.37, ara * 2.0, 8, Color("3a2c20"), true)
	for p: Vector2 in yer:
		var z0 := rng.randf_range(-0.035, 0.035)
		var don := rng.randf() * TAU
		# Doygunluğu düşük dişbudak/kayın tonu, ok başına ±%8 parlaklık (Fable: tekdüze turuncu plastik gibiydi)
		var ton := Color("ba9b74").lerp(Color("917351"), rng.randf()) * rng.randf_range(0.92, 1.08)
		ton.a = 1.0
		var o := Vector3(p.x, p.y, 0)
		var z1 := -0.4 + z0
		var z2 := 0.39 + z0
		# Sap: sekiz yüzlü, yumuşak normal; dipte koyu boynuz gez kapağı
		_boru(sap, o, Vector3(0, 0, 1), z1, z2, rs, 8, ton, false)
		# Gez: 1,2 cm boynuz yüksük ve kiriş çentiği (iki dil, aralarında 2,2 mm yuva)
		var boynuz := Color("2e2620")
		_boru(sap, o, Vector3(0, 0, 1), z1, z1 + 0.012, rs * 1.06, 8, boynuz, false)
		_kapak(sap, o + Vector3(0, 0, z1), Vector3(0, 0, -1), rs * 1.06, 8, boynuz)
		var cw := Vector3(cos(don), sin(don), 0)
		var cv := Vector3(-sin(don), cos(don), 0)
		for sg: float in [-1.0, 1.0]:
			_prizma(sap, o + cw * (sg * 0.0019) + Vector3(0, 0, z1 - 0.0025), cw, cv, Vector3(0, 0, 1), Vector3(0.0015, rs * 1.7, 0.005), boynuz)
		# Temren: zırh delen, dört köşe; taban sapın ucunda (yarı en 0,0058), sivri uç 5,5 cm ileride; kısa boyun
		var tb := Vector3(p.x, p.y, z2)
		_boru(tem, o, Vector3(0, 0, 1), z2 - 0.012, z2 + 0.004, rs * 1.08, 8, demir, false)
		var tt := tb + Vector3(0, 0, 0.055)
		var kose: Array[Vector3] = []
		for j in 4:
			var a := don + TAU * j / 4.0
			kose.append(tb + Vector3(0, 0, 0.004) + Vector3(cos(a), sin(a), 0) * 0.0062)
		for j in 4:
			var a: Vector3 = kose[j]
			var b: Vector3 = kose[(j + 1) % 4]
			var n := (b - a).cross(tt - a).normalized()
			if n.dot((a + b) * 0.5 - tb) < 0.0:
				n = -n
			_ucgen(tem, demir, [a, b, tt], [n, n, n])
		# Üç tüy: eksenden dışa yarım yaprak, üst kenarı kavisli (kuyrukta 1,3 cm, öne doğru incelir); iki yüzü ayrı
		var tuyc: Color = tuy_renk[rng.randi() % tuy_renk.size()]
		for j in 3:
			var a := don + TAU * j / 3.0
			var dis := Vector3(cos(a), sin(a), 0)
			var yan := Vector3(-sin(a), cos(a), 0)
			var nk: Array[Vector3] = []
			for e: Vector2 in [Vector2(0.0, 0.012), Vector2(0.012, 0.02), Vector2(0.0135, 0.06), Vector2(0.009, 0.11), Vector2(0.0, 0.15)]:
				nk.append(o + dis * (rs + e.x) + Vector3(0, 0, z1 + e.y))
			for y: float in [1.0, -1.0]:
				var ny := yan * y
				var ek := ny * 0.0004
				for t: Array in [[0, 1, 2], [0, 2, 3], [0, 3, 4]]:
					_ucgen(tuy, tuyc, [nk[t[0]] + ek, nk[t[1]] + ek, nk[t[2]] + ek], [ny, ny, ny])
	# İp: iki bağ, her biri üç tur (boru halka 28 dilim × 6 kesit; dış saplara 0,8 mm gömülü: sıkı), bir düğüm ve iki uç
	var rt := 0.003
	var R := dis_yuz + rt - 0.0015
	var ipr := Color("a89070")
	for zb: float in [-0.17, 0.17]:
		for t in 3:
			var zc := zb + (t - 1) * 0.0063
			var ipt := ipr if t != 1 else ipr.darkened(0.1)
			for i in 28:
				var u1 := TAU * i / 28.0
				var u2 := TAU * (i + 1) / 28.0
				for k in 8:
					var v1 := TAU * k / 8.0
					var v2 := TAU * (k + 1) / 8.0
					var q: Array = []
					for uv: Vector2 in [Vector2(u1, v1), Vector2(u2, v1), Vector2(u2, v2), Vector2(u1, v2)]:
						var d := Vector3(cos(uv.x), sin(uv.x), 0)
						var nn := d * cos(uv.y) + Vector3(0, 0, sin(uv.y))
						q.append([d * R + nn * rt + Vector3(0, 0, zc), nn])
					for tri: Array in [[0, 1, 2], [0, 2, 3]]:
						_ucgen(ip, ipt, [q[tri[0]][0], q[tri[1]][0], q[tri[2]][0]], [q[tri[0]][1], q[tri[1]][1], q[tri[2]][1]])
		# Düğüm (ipin üstünde küçük yumru) ve iki kısa uç (demet boyunca, biri öne biri arkaya)
		var ua := 0.6 if zb < 0.0 else 2.4
		var du := Vector3(cos(ua), sin(ua), 0)
		var dk := du * (R + rt * 0.9) + Vector3(0, 0, zb)
		_boru(ip, dk, Vector3(0, 0, 1), -0.009, 0.009, rt * 1.7, 6, ipr, true)
		for s: float in [1.0, -1.0]:
			var yon := (Vector3(0, 0, s) + du * 0.12).normalized()
			_boru(ip, dk + du * 0.001, yon, 0.0, 0.03 + 0.01 * s, rt * 0.8, 5, ipr, true)
	var m := ArrayMesh.new()
	var mats: Array = [_ok_mat("sap"), _ok_mat("demir"), _ok_mat("tuy"), _ok_mat("ip")]
	var sts: Array = [sap, tem, tuy, ip]
	for i in 4:
		(sts[i] as SurfaceTool).commit(m)
		m.surface_set_material(m.get_surface_count() - 1, mats[i])
	return m


## Eksen boyunca boru (sap, temren boynu, dolgu, ip ucu): merkez `o`, yön `ek`, eksen üzerinde a…b, yarıçap r, n yüz,
## yumuşak normal. kapakli: iki ucu da kapatılır.
static func _boru(st: SurfaceTool, o: Vector3, ek: Vector3, a: float, b: float, r: float, n: int, renk: Color, kapakli: bool) -> void:
	var z := ek.normalized()
	var x := z.cross(Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := z.cross(x)
	for j in n:
		var a1 := TAU * j / n
		var a2 := TAU * (j + 1) / n
		var n1 := x * cos(a1) + y * sin(a1)
		var n2 := x * cos(a2) + y * sin(a2)
		var p1 := o + n1 * r + z * a
		var p2 := o + n2 * r + z * a
		var q2 := o + n2 * r + z * b
		var q1 := o + n1 * r + z * b
		_ucgen(st, renk, [p1, p2, q2], [n1, n2, n2])
		_ucgen(st, renk, [p1, q2, q1], [n1, n2, n1])
	if kapakli:
		_kapak(st, o + z * a, -z, r, n, renk)
		_kapak(st, o + z * b, z, r, n, renk)


## Dikdörtgen prizma: merkez c, eksenler ex/ey/ez (birim), ölçü b (ex, ey, ez boyunca)
static func _prizma(st: SurfaceTool, c: Vector3, ex: Vector3, ey: Vector3, ez: Vector3, b: Vector3, renk: Color) -> void:
	var h := b * 0.5
	for f: Array in [[ex, ey, ez, h.x, h.y, h.z], [ey, ez, ex, h.y, h.z, h.x], [ez, ex, ey, h.z, h.x, h.y]]:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var w: Vector3 = f[2]
		for sg: float in [1.0, -1.0]:
			var m: Vector3 = c + n * (sg * float(f[3]))
			var nn := n * sg
			var p1 := m + u * float(f[4]) + w * float(f[5])
			var p2 := m - u * float(f[4]) + w * float(f[5])
			var p3 := m - u * float(f[4]) - w * float(f[5])
			var p4 := m + u * float(f[4]) - w * float(f[5])
			_ucgen(st, renk, [p1, p2, p3], [nn, nn, nn])
			_ucgen(st, renk, [p1, p3, p4], [nn, nn, nn])


## Daire kapak (yüzü `yon`a bakar)
static func _kapak(st: SurfaceTool, c: Vector3, yon: Vector3, r: float, n: int, renk: Color) -> void:
	var z := yon.normalized()
	var x := z.cross(Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := z.cross(x)
	for j in n:
		var a1 := TAU * j / n
		var a2 := TAU * (j + 1) / n
		_ucgen(st, renk, [c, c + (x * cos(a1) + y * sin(a1)) * r, c + (x * cos(a2) + y * sin(a2)) * r], [z, z, z])


## Üçgen ekler; sarım, köşe normallerinin ortalamasına göre ön yüz olacak biçimde düzeltilir (Godot: ön yüz saat yönünde)
static func _ucgen(st: SurfaceTool, renk: Color, v: Array, n: Array) -> void:
	var a: Vector3 = v[0]
	var b: Vector3 = v[1]
	var c: Vector3 = v[2]
	var ort: Vector3 = n[0] + n[1] + n[2]
	var sira: Array = [0, 1, 2]
	if (b - a).cross(c - a).dot(ort) > 0.0:
		sira = [0, 2, 1]
	for i: int in sira:
		st.set_color(renk)
		st.set_normal(n[i])
		st.add_vertex(v[i])
