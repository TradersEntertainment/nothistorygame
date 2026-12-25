class_name Garrison
extends RefCounted
## Bizans garnizonu: surun üstünde nöbetçiler, kule tepelerinde gözcüler, peribolosta ateş başında dinlenen ve
## sırada bekleyen yedekler. Oyuncunun yakınındakiler canlı Person (miğferli; mızrak, yay, kalkan), uzaktakiler tek
## MultiMesh (Assault.defender_mesh). Hiçbiri konuşmaz. Kökler "garrison" grubundadır: fetihten sonra gizlenir.

const COATS := [Color("7a2a24"), Color("5a6a7a"), Color("8a8e96"), Color("4a3a2e"), Color("6a5a48"), Color("3a4a6a")]
const ARMS := ["spear", "bow", "spear_shield", "spear", "bow", ""]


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
				elif crew and rng2.randf() < 0.6:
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
		root.add_child(crew)
	var i := 0
	var half := sur.gedik_bosluk() + 1.0
	var oy := sur.dis_yol_y()
	for sx: float in [-1.0, 1.0]:
		var x := sx * (half + rng.randf_range(0.0, 1.0))
		while absf(x) < span:
			if not _in(x, skip) and sur.dis_yol_bos(x):
				var p := Vector3(x, oy, sur.dis_yol_ic_z() + rng.randf_range(-0.08, 0.08))
				var yaw := rng.randf_range(-0.35, 0.35)
				if _in(x, near):
					man(root, p, yaw, i + seed, ARMS[i % ARMS.size()])
				elif crew and rng2.randf() < 0.6:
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
				var fxf := Transform3D(Basis(Vector3.UP, rng2.randf_range(-0.25, 0.25)), Vector3(xd, oy, sur.dis_yol_on_z()))
				var fc: Color = COATS[rng2.randi() % COATS.size()]
				var fp: String = ["lean_down", "thrust_a", "thrust_b", "throw_down"][rng2.randi() % 4]
				if crew:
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
	far_men(root, far, cols, poses)
	if crew:
		crew.build()
	return root


## Uzaktaki savunanlar: gerçek savunan modelinin kopyaları (Crowd; 150 m ötesi siluet).
static func far_men(parent: Node3D, xforms: Array, cols: Array, poses: Array = []) -> Array:
	var items: Array = []
	for i in xforms.size():
		var arm: String = ["spear_shield", "bow", "spear"][i % 3]
		var o: Vector3 = (xforms[i] as Transform3D).origin
		var pose: String = "aim" if arm == "bow" and o.z > 10.0 and o.y > 5.0 else ""
		if i < poses.size() and str(poses[i]) != "":
			pose = str(poses[i])
			arm = "spear" if pose.begins_with("thrust") else ""
		items.append([xforms[i], {"side": "B", "coat": cols[i % cols.size()], "arm": arm, "pose": pose}])
	var out := Crowd.place(parent, items)
	# Uzaktakiler de kıpırdar (öne eğilip dürtme, yana kayma)
	var sway := preload("res://scripts/level/far_sway.gd").new()
	parent.add_child(sway)
	for m in out:
		if m is MultiMeshInstance3D:
			sway.add(m)
	return out


## Ateş başı: ortada ateş (gece; ışığı döndürür) ya da sönmüş kül (gündüz); çevresinde bağdaş kurmuş askerler,
## biri ayakta nöbette (mızraklı). Kök "garrison" grubunda.
static func fire_ring(parent: Node3D, c: Vector3, n: int, seed: int, lit := true) -> OmniLight3D:
	var root := _root(parent, "FireRing")
	var light: OmniLight3D = null
	if lit:
		light = Night.campfire(root, c, 0.8)
	elif load("res://scripts/level/mutfak.gd").acik():
		var oc := Node3D.new()
		oc.position = c
		root.add_child(oc)
		load("res://scripts/level/mutfak.gd").yer_ocagi(oc, 0.42, seed, false)
	else:
		Props.cyl(root, 0.55, 0.1, c + Vector3(0, 0.05, 0), Color("3a3430"), Vector3.ZERO, 10)
		for k in 3:
			Props.cyl(root, 0.05, 0.7, c + Vector3(0, 0.1, 0), Color("2a2018"), Vector3(80, k * 60, 0), 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var a0 := rng.randf() * TAU
	for k in n:
		var a := a0 + TAU * k / n + rng.randf_range(-0.15, 0.15)
		var r := rng.randf_range(1.35, 1.6)
		var p := c + Vector3(sin(a), 0, cos(a)) * r
		var standing := k == 0
		if standing:
			p = c + Vector3(sin(a), 0, cos(a)) * 2.1
		var d := man(root, p, a if standing else a + PI, seed + k, "spear" if standing else "", "" if standing else "sit_ground")
		if not standing and k % 3 == 1:
			# Mızrağı yanında yere yatırılmış
			var sp := p + Vector3(sin(a + 0.6), 0, cos(a + 0.6)) * 0.55
			var yer := Vector3(sin(a + 0.6 + PI * 0.5), 0, cos(a + 0.6 + PI * 0.5)) * 1.2
			if EsyaModel.var_mi("silah/silah_mizrak"):
				load("res://scripts/level/mutfak.gd").coklu(root, "silah/silah_mizrak", [load("res://scripts/level/mutfak.gd").direk(sp - yer + Vector3(0, 0.03, 0), sp + yer + Vector3(0, 0.03, 0), 0.045)])
			else:
				Props.cyl(root, 0.022, 2.5, sp + Vector3(0, 0.05, 0), Color("6a4a2c"), Vector3(90, rad_to_deg(a + 0.6 + PI * 0.5), 0), 5)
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
