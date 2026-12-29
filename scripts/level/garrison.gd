class_name Garrison
extends RefCounted
## Bizans garnizonu: surun üstünde nöbetçiler, kule tepelerinde gözcüler, peribolosta ateş başında dinlenen ve
## sırada bekleyen yedekler. Oyuncunun yakınındakiler canlı Person (miğferli; mızrak, yay, kalkan), uzaktakiler tek
## MultiMesh (Assault.defender_mesh). Hiçbiri konuşmaz. Kökler "garrison" grubundadır: fetihten sonra gizlenir.

const COATS := [Color("7a2a24"), Color("5a6a7a"), Color("8a8e96"), Color("4a3a2e"), Color("6a5a48"), Color("3a4a6a")]
const ARMS := ["spear", "bow", "spear_shield", "spear", "bow", ""]
const OkToplu := preload("res://scripts/level/ok_toplu.gd")


## Tek savunucu. yaw: +Z'den (karakterin önü) dönüş. su: surun önü deniz (18b): okçu uzağa, suya atar; mızraklı aşağı dürtüp
## taş atmaz (merdiven dayayan yok), bakınır ve karşı ateşte çöker.
static func man(parent: Node3D, pos: Vector3, yaw: float, i: int, arm := "spear", act := "", model := "", su := false) -> Person:
	var d := Person.new({"coat": COATS[i % COATS.size()], "pants": [Color("3a2a22"), Color("2a2a30"), Color("4a3a2a")][i % 3],
		"hat": "helm", "beard": i % 3 != 1, "mustache": i % 2 == 0, "n": i})
	d.set_meta("gderi_tip", "biz_okcu" if arm == "bow" else "biz_asker")      # G25b: kadro modeli tipi
	if model != "":
		d.set_meta("gderi_model", model)
	d.set_meta("no_talk", true)
	d.set_meta("garrison", true)
	d.position = pos
	d.rotation.y = yaw
	parent.add_child(d)
	if arm != "":
		d.equip(arm, COATS[(i + 2) % COATS.size()])
	if act != "":
		d.set_activity(act)
	# Dış surdaki (ovaya bakan) canlı okçu gerçekten atar: yayı gerer, nişan alır, oku bırakır
	if arm == "bow" and pos.z > 10.0 and pos.y > 5.0:
		var okcu := preload("res://scripts/npc/archer_loop.gd").new()
		if su:
			okcu.su = true
			okcu.reach = Vector2(26.0, 34.0)
		d.add_child(okcu)
	# Dış surdaki mızraklı da boş durmaz: aşağı dürter, taş atar, eğilip bakar, yer değiştirir
	if arm in ["spear", "spear_shield"] and pos.z > 10.0 and pos.y > 5.0:
		if su:
			var bakan := preload("res://scripts/npc/reserve_loop.gd").new()
			bakan.wall = true
			d.add_child(bakan)
		else:
			d.add_child(preload("res://scripts/npc/spear_loop.gd").new())
	return d


## kok'un altındaki sur nöbetçileri (spear_loop, archer_loop) sakin mi: aşağıda düşman yokken boşluğa mızrak dürtülmez,
## taş ve ok atılmaz; bakınırlar. Hücum başlayınca bölüm sakin_yap(self, false) der.
static func sakin_yap(kok: Node, on := true) -> void:
	if kok == null or not kok.is_inside_tree():
		return
	for n in kok.get_tree().get_nodes_in_group("sur_dongu"):
		if kok.is_ancestor_of(n):
			n.set("sakin", on)


static func _root(parent: Node3D, name: String) -> Node3D:
	var r := Node3D.new()
	r.name = name
	r.add_to_group("garrison")
	parent.add_child(r)
	return r


static func _in(x: float, ranges: Array) -> bool:
	for r: Vector2 in ranges:
		if x >= r.x and x <= r.y:
			return true
	return false


## Kara surlarının garnizonu (LandWalls düzeni). skip: dış sur yürüyüş yolunda kimsenin durmayacağı x aralıkları
## (oyuncunun alanı); near: bu x aralıklarındakiler canlı Person (dış yol, dış kule tepeleri), gerisi MultiMesh.
## inner_near: iç sur üstünde canlı Person olacak x aralıkları (yoksa hepsi MultiMesh).
## span: dış surda |x| < span olanlar (Assault kendi uzak savunanlarını koyduğunda dar tutulur); inner: iç sur sırası.
## dense: her iki savunanın arasına mazgala eğilmiş, mızrakla dürten ya da aşağı taş atan bir kişi daha (son hücum: sur yolu
## dolu). Dolgu ayrı bir rastgele dizisiyle yerleşir: öbür savunanların yeri değişmez.
## busy: uzaktakiler de iş yapar (PoseCrew): sur yolunda okçular yayı gerip ovaya atar, kalkanlılar ok yağmurunda çöker,
## dolgudakiler dürter, eğilip bakar, taş atar; iç surdakiler dış surun üstünden ovaya ok atar, bölük bölük çöker
## (eskiden donuk, nizam halinde dikiliyorlardı).
## sur (bölüm bağdaştırıcısı, SurSet): verilirse yeni setin sur yolu, kuleleri ve gediği (_land_walls_sur); null ya da eski
## set: bugünkü kod yolu (birebir).
static func land_walls(parent: Node3D, skip: Array, near: Array, inner_near: Array = [], seed := 20, span := 47.0, inner := true, dense := false,
		busy := false, sur: SurSet = null) -> Node3D:
	if sur != null and not sur.eski_mi:
		return _land_walls_sur(parent, sur, skip, near, inner_near, seed, span, inner, dense, busy)
	var root := _root(parent, "Garrison")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = seed + 7
	var far: Array = []
	var cols: Array = []
	var poses: Array = []
	var crew: PoseCrew = null
	if busy:
		crew = PoseCrew.new(seed + 11)
		OkToplu.kur(crew, OkToplu.TEK)      # attıkları oklar birlikte çizilir
		root.add_child(crew)
	var i := 0
	var half := LandWalls.BREACH_W * 0.5 + LandWalls.EDGE_W + 1.0
	# Dış sur yürüyüş yolu (y 8, mazgalların ardında), sahaya (+Z) bakar; kuleler (x ±16) ve gedik boş
	for sx: float in [-1.0, 1.0]:
		var x := sx * (half + rng.randf_range(0.0, 1.0))
		while absf(x) < span:
			if not _in(x, skip) and absf(absf(x) - 16.0) > 3.3:
				var p := Vector3(x, LandWalls.OUTER_H, 14.72 + rng.randf_range(-0.08, 0.08))
				var yaw := rng.randf_range(-0.35, 0.35)
				if _in(x, near):
					man(root, p, yaw, i + seed, ARMS[i % ARMS.size()])
				elif crew and (rng2.randf() < 0.6 or absf(x) < 60.0):      # 60 m içinde donuk figür yok
					var c: Color = COATS[rng2.randi() % COATS.size()]
					if rng2.randf() < 0.55:
						crew.add(Transform3D(Basis(Vector3.UP, yaw), p), {"side": "B", "coat": c, "arm": "bow"}, "archer")
					else:
						crew.add(Transform3D(Basis(Vector3.UP, yaw), p), {"side": "B", "coat": c, "arm": "spear_shield"}, "cover", int(x / 10.0) + 100)
				else:
					far.append(Transform3D(Basis(Vector3.UP, yaw), p))
					cols.append(COATS[rng.randi() % COATS.size()])
					poses.append("")
				i += 1
			var step := rng.randf_range(1.8, 2.9)
			var xd := x + sx * step * 0.5
			if dense and absf(xd) < span and not _in(xd, skip) and absf(absf(xd) - 16.0) > 3.3:
				# Arada, mazgalın dibinde (önde): eğilip aşağı bakan, dürten, taş atan
				var fxf := Transform3D(Basis(Vector3.UP, rng2.randf_range(-0.25, 0.25)), Vector3(xd, LandWalls.OUTER_H, 15.28))
				var fc: Color = COATS[rng2.randi() % COATS.size()]
				var fp: String = ["lean_down", "thrust_a", "thrust_b", "throw_down"][rng2.randi() % 4]
				if crew:
					# Donuk poz yerine döngü: eğilip bakar, mızrakla dürter, taşı kaldırıp aşağı atar
					var cyc: String = {"lean_down": "lean", "thrust_a": "thrust", "thrust_b": "thrust", "throw_down": "throw"}[fp]
					crew.add(fxf, {"side": "B", "coat": fc, "arm": "spear" if cyc == "thrust" else ""}, cyc)
				else:
					far.append(fxf)
					cols.append(fc)
					poses.append(fp)
			x += sx * step
		# Dış kule tepesi (y 11): iki gözcü
		var tx := sx * 16.0
		for k in 2:
			var p := Vector3(tx - 1.2 + k * 2.4, LandWalls.OUTER_H + 3.0, LandWalls.OUTER_Z1 + 1.6)
			if _in(p.x, skip):
				continue
			if _in(p.x, near):
				# Gözcü: "Davullar! Azaplar geliyor!" diye haykıran (kartta kulenin tepesindeki kendisi). Kuleden seslenir:
				# aşağıdan mazgalın ardında kalması görünürlük hatası sayılmaz ("afar")
				var lk := man(root, p, rng.randf_range(-0.3, 0.3), i + seed, ["bow", "spear"][k])
				lk.set_meta("spk", "SPK_LOOKOUT")
				lk.set_meta("afar", true)
			else:
				far.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), p))
				cols.append(COATS[rng.randi() % COATS.size()])
				poses.append("")
			i += 1
	# İç sur üstü (y 12): daha seyrek; iç kuleler (x ±24) üstünde (y 18) ikişer gözcü
	var xi := -46.0 + rng.randf_range(0.0, 2.0)
	while inner and xi < 47.0:
		if absf(absf(xi) - 24.0) > 5.2:
			var p := Vector3(xi, LandWalls.INNER_H, -2.1 + rng.randf_range(-0.1, 0.1))
			var yaw := rng.randf_range(-0.3, 0.3)
			if _in(xi, inner_near):
				var arm: String = ARMS[i % ARMS.size()]
				var d := man(root, p, yaw, i + seed, arm)
				# İç surdaki canlı okçu dış surun üstünden ovaya atar; mızraklı bakınır, ok yağmurunda çöker
				if arm == "bow":
					var al := preload("res://scripts/npc/archer_loop.gd").new()
					al.reach = Vector2(30.0, 55.0)
					d.add_child(al)
				elif arm != "":
					var rl := preload("res://scripts/npc/reserve_loop.gd").new()
					rl.wall = true
					d.add_child(rl)
			elif crew:
				var c: Color = COATS[rng2.randi() % COATS.size()]
				var r := rng2.randf()
				var xf := Transform3D(Basis(Vector3.UP, yaw), p)
				if r < 0.42:
					crew.add(xf, {"side": "B", "coat": c, "arm": "bow"}, "archer", -1, Vector2(30.0, 55.0))
				elif r < 0.78:
					crew.add(xf, {"side": "B", "coat": c, "arm": "spear_shield"}, "cover", int((xi + 50.0) / 10.0))
				else:
					crew.add(xf, {"side": "B", "coat": c, "arm": "spear"}, "lean")
			else:
				far.append(Transform3D(Basis(Vector3.UP, yaw), p))
				cols.append(COATS[rng.randi() % COATS.size()])
				poses.append("")
			i += 1
		xi += rng.randf_range(2.4, 3.8)
	for tx: float in ([-24.0, 24.0] if inner else []):
		for k in 2:
			far.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(tx - 1.5 + k * 3.0, LandWalls.INNER_H + 6.0, 1.8)))
			cols.append(COATS[rng.randi() % COATS.size()])
			poses.append("")
	far_men(root, far, cols, poses)
	if crew:
		crew.build()
	return root


## Yeni sur seti (SurSet): land_walls'ın aynı düzeni, yerler bağdaştırıcıdan. Dış sur yolu (y, iç/dış korkuluk z'si), gedik
## boşluğu, dış kuleler (yol üstündeki tepe basamaklarıyla birlikte boş), kule tepesi gözcüleri, iç sur yolu ve iç kule
## tepeleri. Sayı aynı mantıkla (aynı adım aralıkları) çıkar.
static func _land_walls_sur(parent: Node3D, sur: SurSet, skip: Array, near: Array, inner_near: Array, seed: int, span: float, inner: bool,
		dense: bool, busy: bool) -> Node3D:
	var root := _root(parent, "Garrison")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = seed + 7
	var far: Array = []
	var cols: Array = []
	var poses: Array = []
	var crew: PoseCrew = null
	if busy:
		crew = PoseCrew.new(seed + 11)
		OkToplu.kur(crew, OkToplu.TEK)      # attıkları oklar birlikte çizilir
		root.add_child(crew)
	var i := 0
	var half := sur.gedik_bosluk() + 1.0
	var oy := sur.dis_yol_y()
	var tahta: Array = []      # öndekilerin basamakları
	for sx: float in [-1.0, 1.0]:
		var x := sx * (half + rng.randf_range(0.0, 1.0))
		while absf(x) < span:
			if not _in(x, skip) and sur.dis_yol_bos(x):
				var p := Vector3(x, oy, sur.dis_yol_ic_z() + rng.randf_range(-0.08, 0.08))
				var yaw := rng.randf_range(-0.35, 0.35)
				if _in(x, near):
					man(root, p, yaw, i + seed, ARMS[i % ARMS.size()])
				elif crew and (rng2.randf() < 0.6 or absf(x) < 60.0):      # 60 m içinde donuk figür yok
					var c: Color = COATS[rng2.randi() % COATS.size()]
					if rng2.randf() < 0.55:
						crew.add(Transform3D(Basis(Vector3.UP, yaw), p), {"side": "B", "coat": c, "arm": "bow"}, "archer")
					else:
						crew.add(Transform3D(Basis(Vector3.UP, yaw), p), {"side": "B", "coat": c, "arm": "spear_shield"}, "cover", int(x / 10.0) + 100)
				else:
					far.append(Transform3D(Basis(Vector3.UP, yaw), p))
					cols.append(COATS[rng.randi() % COATS.size()])
					poses.append("")
				i += 1
			var step := rng.randf_range(1.8, 2.9)
			var xd := x + sx * step * 0.5
			if dense and absf(xd) < span and not _in(xd, skip) and sur.dis_yol_bos(xd):
				# Mazgal aralığında, ahşap basamağın üstünde (karsi_sur gibi): yol düzeyinde dişin ardında eğilenin belden yukarısı
				# taşın içinde kalıyordu. Aralık doluysa (merdiven başı, kazan) oraya kimse konmaz
				var mxd := mazgal_x(sur, xd)
				var acik := sur.dis_yol_bos(mxd) and not _in(mxd, skip)
				var bz := sur.dis_sur_z1() - IstSurlar.PARAPET_T
				var fxf := Transform3D(Basis(Vector3.UP, rng2.randf_range(-0.25, 0.25)), Vector3(mxd, oy + 0.3, bz - 0.4))
				var fc: Color = COATS[rng2.randi() % COATS.size()]
				var fp: String = ["lean_down", "thrust_a", "thrust_b", "throw_down"][rng2.randi() % 4]
				if acik:
					for kt in 2:
						tahta.append([Vector3(1.05, 0.05, 0.32), Vector3(mxd, oy + 0.275, bz - 0.24 - kt * 0.34), Color("7a6040").darkened(0.08 + 0.12 * kt)])
					for sx2: float in [-0.42, 0.42]:
						tahta.append([Vector3(0.09, 0.25, 0.66), Vector3(mxd + sx2, oy + 0.125, bz - 0.41), Color("5a4630")])
				if not acik:
					pass
				elif crew:
					var cyc: String = {"lean_down": "lean", "thrust_a": "thrust", "thrust_b": "thrust", "throw_down": "throw"}[fp]
					crew.add(fxf, {"side": "B", "coat": fc, "arm": "spear" if cyc == "thrust" else ""}, cyc)
				else:
					far.append(fxf)
					cols.append(fc)
					poses.append(fp)
			x += sx * step
	# Dış kule tepeleri (kurulu kuleler, alanın içinde): ikişer gözcü. Eski sette gediğin iki yanındaki kuleler (±16) bölümün
	# "yakın" aralığının içindeydi: gözcüleri canlıydı (SPK_LOOKOUT, bölümün gözcü replikleri onlardan). Yeni kesimde kule
	# aralığı ≈ 2 kat (gediğe en yakın kurulu kule x 35,4): yakın aralık verilmişse gediğe en yakın kurulu kule(ler)in
	# gözcüsü yine canlı (aksi hâlde replik sahnede yüzü olmayan birine düşer: WARN_PORTRAIT_STUDIO)
	var yakin_kule := INF
	for tx: float in sur.dis_kuleler_kurulu():
		yakin_kule = minf(yakin_kule, absf(tx))
	for tx: float in sur.dis_kuleler_kurulu():
		if absf(tx) > span + 4.0:
			continue
		var tp := sur.dis_kule_tepe(tx)
		var canli := not near.is_empty() and absf(absf(tx) - yakin_kule) < 0.01
		for k in 2:
			var p := tp + Vector3(-1.0 + k * 2.0, 0, 0.3)
			if _in(p.x, skip):
				continue
			if _in(p.x, near) or canli:
				var lk := man(root, p, rng.randf_range(-0.3, 0.3), i + seed, ["bow", "spear"][k])
				lk.set_meta("spk", "SPK_LOOKOUT")
				lk.set_meta("afar", true)
			else:
				far.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), p))
				cols.append(COATS[rng.randi() % COATS.size()])
				poses.append("")
			i += 1
	# İç sur yolu: daha seyrek; iç kuleler boş
	var iy := sur.ic_yol_y()
	var xi := -46.0 + rng.randf_range(0.0, 2.0)
	while inner and xi < 47.0:
		if sur.ic_yol_bos(xi):
			var p := Vector3(xi, iy, sur.ic_yol_z() + rng.randf_range(-0.1, 0.1))
			var yaw := rng.randf_range(-0.3, 0.3)
			if _in(xi, inner_near):
				var arm: String = ARMS[i % ARMS.size()]
				var d := man(root, p, yaw, i + seed, arm)
				if arm == "bow":
					var al := preload("res://scripts/npc/archer_loop.gd").new()
					al.reach = Vector2(30.0, 55.0)
					d.add_child(al)
				elif arm != "":
					var rl := preload("res://scripts/npc/reserve_loop.gd").new()
					rl.wall = true
					d.add_child(rl)
			elif crew:
				var c: Color = COATS[rng2.randi() % COATS.size()]
				var r := rng2.randf()
				var xf := Transform3D(Basis(Vector3.UP, yaw), p)
				if r < 0.42:
					crew.add(xf, {"side": "B", "coat": c, "arm": "bow"}, "archer", -1, Vector2(30.0, 55.0))
				elif r < 0.78:
					crew.add(xf, {"side": "B", "coat": c, "arm": "spear_shield"}, "cover", int((xi + 50.0) / 10.0))
				else:
					crew.add(xf, {"side": "B", "coat": c, "arm": "spear"}, "lean")
			else:
				far.append(Transform3D(Basis(Vector3.UP, yaw), p))
				cols.append(COATS[rng.randi() % COATS.size()])
				poses.append("")
			i += 1
		xi += rng.randf_range(2.4, 3.8)
	if inner:
		for tx: float in sur.ic_kuleler():
			if absf(tx) > 50.0:
				continue
			var tp := sur.ic_kule_tepe(tx)
			for k in 2:
				far.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), tp + Vector3(-1.5 + k * 3.0, 0, 0)))
				cols.append(COATS[rng.randi() % COATS.size()])
				poses.append("")
	preload("res://scripts/level/mutfak.gd").kalaslar(root, tahta)
	far_men(root, far, cols, poses)
	if crew:
		crew.build()
	_uzak_sur(root, parent, sur, seed)
	return root


## Kesimin oyun alanı dışında kalan yürünen suru (yan dilimler dahil, iki yanda 110'ar metre): seyrek nöbetçiler. Eskiden orayı
## SiegeField'in sur uzantısı dolduruyordu; yeni sette o hiç kurulmadığı için gediğin 47 m ötesinde sur bomboştu. Uzakta çoklu
## ağ figürü, oyuncu yaklaşınca gerçek asker (RearLife)
static func _uzak_sur(root: Node3D, parent: Node3D, sur: SurSet, seed: int) -> void:
	if sur == null or sur.eski_mi:
		return
	var r := RandomNumberGenerator.new()
	r.seed = seed + 31
	# Hücum kurulan bölümde ±75 m'ye kadar savunanları Assault koyar
	var ic := 49.0
	var q: Node = parent
	while q != null:
		if "assault" in q:
			ic = 78.0
		q = q.get_parent()
	var ks: Dictionary = sur.a.kesim
	var o := sur.ofs.x
	var u0 := o - float(ks["kapi"]["L"]) * 0.5
	var u1 := o + float(ks["kapi"]["L"]) * 0.5
	var bos: Array = []      # dış sur yolunda kimsenin durmayacağı yerler: [orta, yarı en]
	for gx in ks["gedik"]["x"]:
		bos.append(Vector2(float(gx) + o, IstSurlar.GEDIK_W * 0.5 + 2.0))
	for yn: Dictionary in ks["yan"]:
		var yx := float(yn["x"]) + o
		u0 = minf(u0, yx - float(yn["L"]) * 0.5)
		u1 = maxf(u1, yx + float(yn["L"]) * 0.5)
		for kx in yn["kule"]["dis"]:
			bos.append(Vector2(yx + float(kx), sur.dis_kule_bosluk()))
		if String(yn["secenek"]) == "romanos":      # kapının üstü ve terası
			bos.append(Vector2(yx, 16.0))
	var xfs: Array = []
	var cols: Array = []
	for dis: bool in [true, false]:
		var x := u0 + 4.0
		while x < u1 - 4.0:
			var ok := absf(x) > ic and (sur.dis_yol_bos(x) if dis else sur.ic_yol_bos(x))
			for b: Vector2 in (bos if dis else []):
				ok = ok and absf(x - b.x) > b.y
			var yaw := r.randf_range(-0.35, 0.35)
			var c: Color = COATS[r.randi() % COATS.size()]
			if ok:
				xfs.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(x, sur.dis_yol_y(), sur.dis_yol_ic_z()) if dis else Vector3(x, sur.ic_yol_y(), sur.ic_yol_z())))
				cols.append(c)
			x += r.randf_range(4.0, 8.5)
	if xfs.is_empty():
		return
	var ag := far_men(root, xfs, cols)
	var al := parent.find_children("*", "SiegeField", true, false)
	if al.is_empty():
		return
	# Yakına gelince canlanır: figürlerin çoklu ağdaki sıraları
	var f := al[0] as SiegeField
	var life := RearLife.new()
	life.name = "SurNobeti"
	life.field = f
	var t := f.global_transform.affine_inverse() * root.global_transform
	for n in ag:
		var mmi := n as MultiMeshInstance3D
		if mmi == null or not mmi.has_meta("crowd_spec"):
			continue
		for i in mmi.multimesh.instance_count:
			var gx := mmi.transform * mmi.multimesh.get_instance_transform(i)
			var var_mi := false
			for s: Dictionary in life.spots:
				if (s["yer"] as Vector3).distance_to(gx.origin) < 0.1:      # yakın ve uzak kopya: aynı kişi
					(s["still"] as Array).append([mmi, i])
					var_mi = true
					break
			if not var_mi:
				life.spots.append({"xf": t * gx, "yer": gx.origin, "spec": mmi.get_meta("crowd_spec"), "do": "wall_watch", "still": [[mmi, i]]})
	life.transform = root.global_transform.affine_inverse() * f.global_transform
	root.add_child(life)


## Yeni surun mazgal aralığı (dişsiz yer): surlar.gd _parapet_x dişleri kesimin başından 1,8 m arayla dizer, aralıklar tam
## ortalarında. Dişin ardında duranın yalnız miğferinin tepesi görünüyordu
static func mazgal_x(sur: SurSet, x: float) -> float:
	var ks: Dictionary = sur.a.kesim
	var g := IstSurlar.GEDIK_W * 0.5
	var u0 := sur.ofs.x - float(ks["kapi"]["L"]) * 0.5
	var u1 := sur.ofs.x + float(ks["kapi"]["L"]) * 0.5
	var yar := float(sur.d["OTW"]) * 0.5
	var a := u0
	var b := u1
	var kes: Array = [Vector2(-g, g)]
	for tx: float in sur.dis_kuleler():
		kes.append(Vector2(tx - yar, tx + yar))
	for k: Vector2 in kes:
		if k.y <= x:
			a = maxf(a, k.y)
		elif k.x >= x:
			b = minf(b, k.x)
	var m := floori((b - a) / 1.8)
	var off := ((b - a) - m * 1.8) * 0.5
	return a + off + roundf((x - a - off) / 1.8) * 1.8


## SURUN KARŞIDAN GÖRÜNÜŞÜ (Osmanlı tarafındaki hücumlar: 20o, 22o, 32o, 37o). land_walls near boş ve busy kapalı çağrıldığı için
## bütün savunucular tek duruşta donmuş uzak figürdü ("siperin üstündeki askerler dümdüz, hep aynı hareketi yapıyor").
## Gediğin iki yanı (±yari) canlı kişiler (SurCanli: okçu, arbaletli, taşçı, mızraklı, demet taşıyan, bölükbaşı, vurulan),
## ötesi döngülü ekip (PoseCrew). Canlılar mazgal aralığında, ahşap basamağın üstünde durur: aşağıdan baş, omuz ve silah
## görünür. opts: "yari" (30), "tohum", "span" (47), "inner" (true), "dost" (Array: oyuncudan başka hedefler), "pay" (0.35),
## "hasar" (9), "menzil" (52), "gece" (bool), "alev" (0..1 ucu yanan ok), "atis" (true: hemen atmaya başlar), "bos" (Vector2: hedefsiz ok uzaklığı),
## "skip" (Array[Vector2]). Döner: SurCanli
static func karsi_sur(parent: Node3D, sur: SurSet, oyuncu: Player, opts := {}) -> Node3D:
	var yari: float = opts.get("yari", 30.0)
	var tohum: int = opts.get("tohum", 2210)
	var atla: Array = (opts.get("skip", []) as Array).duplicate()
	var c: Node3D = load("res://scripts/npc/sur_canli.gd").new()
	c.name = "SurCanli"
	c.add_to_group("garrison")
	c.set("oyuncu", oyuncu)
	parent.add_child(c)
	if sur == null or sur.eski_mi:
		land_walls(parent, atla, [Vector2(-yari, yari)], [], tohum, float(opts.get("span", 47.0)), bool(opts.get("inner", true)), true, true)
		return c
	land_walls(parent, atla + [Vector2(-yari, yari)], [], [], tohum, float(opts.get("span", 47.0)), bool(opts.get("inner", true)), true, true, sur)
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum + 3
	const BAS := 0.3                # ahşap basamağın yüksekliği
	var oy := sur.dis_yol_y()
	var z1 := sur.dis_sur_z1() - IstSurlar.PARAPET_T
	var tahta: Array = []
	var onlar: Array = []
	var sira := ["yay", "spear", "tas", "yay", "spear_shield", "arbalet", "yay", "tas", "spear"]
	var i := 0
	for sx: float in [-1.0, 1.0]:
		# Basamak: bu yandaki kesintisiz açıklık
		var dolu: Array = []
		var x := sx * (sur.gedik_bosluk() + 0.6)
		while absf(x) < yari:
			if sur.dis_yol_bos(x) and not _in(x, atla):
				dolu.append(x)
			x += sx * 0.6
		if dolu.is_empty():
			continue
		var a := minf(dolu[0], dolu[-1]) - 0.3
		var b := maxf(dolu[0], dolu[-1]) + 0.3
		var kati := Props.solid(c, Vector3(b - a, BAS, 1.1), Vector3((a + b) * 0.5, oy + BAS * 0.5, z1 - 0.57), Color("6a5236"))
		kati.get_child(0).visible = false
		var tx := a
		while tx < b - 0.2:
			var boy := minf(rng.randf_range(1.9, 2.6), b - tx)
			for k in 3:
				tahta.append([Vector3(boy - 0.02, 0.05, 0.34), Vector3(tx + boy * 0.5, oy + BAS - 0.025, z1 - 0.2 - k * 0.36), Color("7a6040").darkened(rng.randf_range(0.0, 0.25))])
			tahta.append([Vector3(0.09, BAS - 0.05, 1.05), Vector3(tx + 0.1, oy + (BAS - 0.05) * 0.5, z1 - 0.57), Color("5a4630")])
			tx += boy
		# Ön sıra: mazgal aralığında, 1-2 aralıkta bir; yan yana aynı iş yok
		var mx := mazgal_x(sur, sx * (sur.gedik_bosluk() + 1.1))
		var once := ""
		while absf(mx) < yari:
			if sur.dis_yol_bos(mx) and not _in(mx, atla) and mx > a + 0.2 and mx < b - 0.2:
				var rol: String = sira[i % sira.size()]
				if rol == once:
					i += 1
					rol = sira[i % sira.size()]
				once = rol
				var p := man(c, Vector3(mx, oy + BAS, z1 - 0.4 + rng.randf_range(-0.05, 0.05)), rng.randf_range(-0.3, 0.3), i + tohum,
					{"yay": "bow", "spear": "spear", "spear_shield": "spear_shield"}.get(rol, ""))
				var n: Node = null
				if rol in ["yay", "tas", "arbalet"]:
					n = preload("res://scripts/combat/nisanci.gd").tak(p, oyuncu, {"silah": rol, "dost": opts.get("dost", []), "pay": opts.get("pay", 0.35),
						"hasar": opts.get("hasar", 9.0), "menzil": opts.get("menzil", 52.0), "alev": opts.get("alev", 0.0),
						"bekle": Vector2(2.4, 6.0) if rol != "tas" else Vector2(4.0, 9.0),
						"bos": opts.get("bos", Vector2(22.0, 40.0)) if rol != "tas" else Vector2(2.2, 4.5)})
				onlar.append({"p": p, "n": n, "rol": rol})
				i += 1
			mx += sx * 1.8 * (1.0 if rng.randf() < 0.55 else 2.0)
		# Arka sıra: demet taşıyan ve bölükbaşı
		if b - a > 8.0:
			for k in 2:
				var orta := (a + b) * 0.5
				var gx0 := a + 0.8 if k == 0 else orta + 0.8
				var gx1 := orta - 0.8 if k == 0 else b - 0.8
				var bas: bool = k == (0 if sx > 0.0 else 1)
				var p := man(c, Vector3(rng.randf_range(gx0, gx1), oy + BAS, z1 - 0.95), 0.0, 60 + i + tohum, "")
				if not bas:
					p.carry("basket" if sx > 0.0 else "crate")
				(c.get("gezen") as Array).append({"p": p, "x0": gx0, "x1": gx1, "hiz": 1.3 if bas else 2.1, "hedef": rng.randf_range(gx0, gx1),
					"dur": rng.randf_range(0.2, 2.0), "rol": "bas" if bas else "demet"})
				i += 1
	preload("res://scripts/level/mutfak.gd").kalaslar(c, tahta)
	c.set("on", onlar)
	for tx: float in sur.dis_kuleler_kurulu():
		(c.get("toplar") as Array).append(sur.dis_kule_tepe(tx) + Vector3(0, 0.9, 3.0))
	if not bool(opts.get("atis", true)):
		c.call_deferred("sus")
	return c


## Uzaktaki savunanlar: gerçek savunan modelinin kopyaları (Crowd; 150 m ötesi siluet).
static func far_men(parent: Node3D, xforms: Array, cols: Array, poses: Array = []) -> Array:
	var items: Array = []
	for i in xforms.size():
		var arm: String = ["spear_shield", "bow", "spear"][i % 3]
		var pose := ""      # yayı inik nöbet: germiş hâlde donup kalan okçu sahte duruyordu; ok atan okçu canlı parçalardan gelir (SurGorevi, karsi_sur, PoseCrew)
		if i < poses.size() and str(poses[i]) != "":
			pose = str(poses[i])
			arm = "spear" if pose.begins_with("thrust") else ""
		items.append([xforms[i], {"side": "B", "coat": cols[i % cols.size()], "arm": arm, "pose": pose}])
	var out := Crowd.place(parent, items, true, false, null, "saf")      # surda nöbet
	# Uzaktakiler de kıpırdar (öne eğilip dürtme, yana kayma)
	var sway := preload("res://scripts/level/far_sway.gd").new()
	parent.add_child(sway)
	for m in out:
		if m is MultiMeshInstance3D:
			sway.add(m)
	return out


## Ateş başı: ortada ateş (gece; ışığı döndürür) ya da sönmüş kül (gündüz); çevresinde bağdaş kurmuş askerler,
## biri ayakta nöbette (mızraklı). Kök "garrison" grubunda.
static func fire_ring(parent: Node3D, c: Vector3, n: int, seed: int, lit := true, acik := NAN) -> OmniLight3D:
	var root := _root(parent, "FireRing")
	var light: OmniLight3D = null
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	# acik: halkanın boş yanı (yön: sin, cos). Verilmezse surun ortasına, oyuncunun geldiği yana bakar: alev sırtı dönük bir
	# askerin ardında kalıyor, miğferinden çıkıyor gibi duruyordu
	var o := acik if not is_nan(acik) else (-PI * 0.5 * signf(c.x) if absf(c.x) > 4.0 else rng.randf() * TAU)
	var mut: GDScript = load("res://scripts/level/mutfak.gd")
	if lit:
		light = Night.campfire(root, c, 0.78)      # alev bel boyu: ardındakinin yüzünü ve meşale direğini yalamasın
		light.light_energy = 2.3
		light.omni_range = 9.5
		light.set_meta("base", light.light_energy)
	elif mut.acik():
		var oc := Node3D.new()
		oc.position = c
		root.add_child(oc)
		mut.yer_ocagi(oc, 0.42, seed, false)
	else:
		Props.cyl(root, 0.55, 0.1, c + Vector3(0, 0.05, 0), Color("3a3430"), Vector3.ZERO, 10)
		for k in 3:
			Props.cyl(root, 0.05, 0.7, c + Vector3(0, 0.1, 0), Color("2a2018"), Vector3(80, k * 60, 0), 5)
	mut.ates_basi(root, c, atan2(cos(o), sin(o)), seed, 0)      # oturma kütüğü, kilim, odun yığını, testi, kâse (yalnız eşya)
	var yon := 1.0 if posmod(seed, 2) == 0 else -1.0
	if mut.acik():      # kütüğe dayalı iki kalkan (ateşin önü bomboştu)
		for q: Array in [[1.52, 1.98, 0.36], [-1.12, 2.0, 0.33]]:
			var ka := o + PI + yon * float(q[0])
			var kd := Vector3(sin(ka), 0, cos(ka))
			mut.kalkan(root, c + kd * float(q[1]), kd, float(q[2]))
	for k in n:
		var standing := k == 0
		# iki kişi dipte kilimde, ikisi yanlarda, ayaktaki arkada ateşe dönük: hepsi birbirini görür
		var a: float = o + PI + yon * (0.0 if standing else [0.42, -0.42, 2.02, -2.02, 2.5, -2.5][(k - 1) % 6]) + rng.randf_range(-0.04, 0.04)
		var r := 2.75 if standing else (rng.randf_range(1.92, 2.0) if k < 3 else rng.randf_range(1.58, 1.68))      # dipte oturan alevin içinde gibiydi
		var p := c + Vector3(sin(a), 0, cos(a)) * r
		var d := man(root, p, a + PI + (0.0 if standing else rng.randf_range(-0.3, 0.3)), seed + k, "spear" if standing else "", "" if standing else "sit_ground")
		if k == 3:
			# Mızrağı ardında, elinin uzanacağı yerde yatar (kimseye ait değilmiş gibi ortada duruyordu)
			var sp := c + Vector3(sin(a), 0, cos(a)) * (r + 0.62)
			var yer := Vector3(cos(a), 0, -sin(a)) * 1.2
			if EsyaModel.var_mi("silah/silah_mizrak"):
				mut.coklu(root, "silah/silah_mizrak", [mut.direk(sp - yer + Vector3(0, 0.03, 0), sp + yer + Vector3(0, 0.03, 0), 0.045)])
			else:
				Props.cyl(root, 0.022, 2.5, sp + Vector3(0, 0.05, 0), Color("6a4a2c"), Vector3(90, rad_to_deg(a + PI * 0.5), 0), 5)
		if not standing and d.rig != null:      # eller dizde, kucakta kavuşuk, biri dizde: geriye yaslananın kolu ateş başında boşta duruyordu
			d.rig.otur_cesit = [2, 0, 1][(k + seed) % 3]
		d.set_meta("fire_ring", true)
	return light


## Sırada bekleyen yedek bölük: cols x rows, yaw yönüne bakar; mızrak ve kalkanlı.
## busy: boş durmaz (reserve_loop): bakınır, ok yağmurunda bölükçe kalkanın altına çöker, çavuş (ilk kişi) bağırıp el
## sallar, ötekiler silah kaldırıp karşılık verir; sıra da cetvelle çizilmiş gibi değil.
static func squad(parent: Node3D, c: Vector3, cols: int, rows: int, yaw: float, seed: int, arm := "spear_shield", busy := false) -> Node3D:
	var root := _root(parent, "Squad")
	var b := Basis(Vector3.UP, yaw)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var jit := 0.22 if busy else 0.08
	var group := {}
	var k := 0
	for j in rows:
		for i in cols:
			var lp := Vector3((i - (cols - 1) * 0.5) * 1.1 + rng.randf_range(-jit, jit), 0, -j * 1.2 + rng.randf_range(-jit, jit))
			var d := man(root, c + b * lp, yaw + rng.randf_range(-0.12, 0.12) * (3.0 if busy else 1.0), seed + k, arm)
			if busy:
				var rl := preload("res://scripts/npc/reserve_loop.gd").new()
				rl.group = group
				rl.officer = k == 0
				d.add_child(rl)
			k += 1
	return root


## Bütün garnizonu kaldırır (fetih: surda Bizans askeri kalmaz).
static func clear(tree: SceneTree) -> void:
	for n in tree.get_nodes_in_group("garrison"):
		n.queue_free()
	# Peribolostaki savaş kalabalığı (BattleExtras: koşanlar, yatanlar, enkaz) da kalkar: şehir düştü
	for n in tree.get_nodes_in_group("battle_extras"):
		n.queue_free()
