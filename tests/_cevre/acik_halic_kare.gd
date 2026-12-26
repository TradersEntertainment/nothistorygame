extends Node
## Haliç kuzey yolunun kareleri: yolu kurar (bölüm kurmadıysa), yol boyunca oyuncunun göz hizasından çeker, kapatır.
##   ET=halic SURE=700 bash C:/oyun/arac/kapak.sh 17o --bekle=8 --adet=0 --kodbekle=690 --kod='var n = load("res://tests/_cevre/acik_halic_kare.gd").new()|n.ch = ch|ch.get_tree().root.add_child(n)'
## liste: "ust" tepeden, "yol" yol boyunca iki yöne, "yer" her yerin önü. Çıktı: C:/oyun/kare/ajan/acikdunya/<on>_*.jpg
const Yol := preload("res://scripts/acikdunya/halic_yolu.gd")

var ch: Node3D
var pl: Player
var kam: Camera3D
var y: Node3D
var on := "h17"
var ne := "ust,yol,yer"
var sur := false
var kat_ara: Array = []      # [z0, z1, adım]: zemindeki katmanlar yazdırılır
var kat := 0
var maske := 0
var ozel: Array = []      # [[ad, z, yan, goz yüksekliği, bakış z, bakış yan, bakış y, fov], …] yol çerçevesi


func kaydet(ad: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(1280, 720, Image.INTERPOLATE_BILINEAR)
	im.save_jpg("C:/oyun/kare/ajan/acikdunya/%s_%s.jpg" % [on, ad], 0.88)
	print("KAPAK %s_%s cizim=%d fps=%d" % [on, ad, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), Engine.get_frames_per_second()])


func cek(ad: String, c: Vector3, b: Vector3, fov := 62.0) -> void:
	var g := y.global_transform
	pl.global_position = g * Vector3(c.x, c.y - 1.6, c.z)
	kam.global_position = g * c
	kam.look_at(g * b, Vector3.UP if absf((b - c).normalized().y) < 0.99 else g.basis * Vector3(-1, 0, 0))
	kam.fov = fov
	kam.current = true
	y.call("_uyku")
	await get_tree().create_timer(0.35).timeout
	await kaydet(ad)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pl = ch.get("player")
	var hud = get_tree().get_first_node_in_group("hud")
	if hud:
		hud.visible = false
	pl.frozen = true
	pl.visible = false
	kat = pl.collision_layer
	maske = pl.collision_mask
	pl.collision_layer = 0
	pl.collision_mask = 0
	kam = Camera3D.new()
	kam.far = 3000.0
	add_child(kam)
	kam.cull_mask = pl.camera.cull_mask
	kam.attributes = pl.camera.attributes
	kam.global_transform = pl.camera.global_transform
	kam.current = true
	y = ch.get_node_or_null("HalicYolu")
	if y == null:
		var t0 := Time.get_ticks_msec()
		y = Yol.kur(ch, pl, "springs" if ch.name.to_lower().contains("17") else "horn_bridge")
		await y.kuruldu
		print("HALIC kurulum %d ms, en uzun parça %.0f ms" % [Time.get_ticks_msec() - t0, y.en_uzun_ms])
	elif not y.hazir:
		await y.kuruldu
	var o: Array = y.olcum.duplicate()
	o.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	print("HALIC olcum ", o.slice(0, 14))
	if "ust" in ne:
		var z: float = y._z0 + 50.0
		while z < y._z1:
			var p: Vector3 = y._yer(z)
			await cek("ust_%d" % int(-z), p + Vector3(0.5, 95, 0), p, 65.0)
			z += 105.0
	if "yol" in ne:
		var z: float = y._z0 + 4.0
		while z < y._z1 - 20.0:
			await cek("yol_%d" % int(-z), y._yer(z) + Vector3(0, 1.62, 0), y._yer(z + 30.0) + Vector3(0, 1.4, 0))
			z += 62.0
	if "yer" in ne:
		for s: Dictionary in y.yerler:
			var g: Node3D = s["dugum"]
			var p: Vector3 = g.position
			await cek("yer_" + String(s["ad"]), y._yer(p.z - 7.0) + Vector3(0, 1.62, 0), p + Vector3(0, 0.9, 0), 64.0)
			if s["ad"] != "kizak_kagni":
				await cek("yer2_" + String(s["ad"]), y._yer(p.z + 4.0) + Vector3(0, 1.62, 0), p + Vector3(0, 0.8, 0), 52.0)
	if "ara" in ne:      # yeni ara yerler, at üstündeki gözden (2,45 m): yaklaşırken ve yanından geçerken
		for s: Array in load("res://scripts/acikdunya/halic_eksen.gd").YERLER:
			if s[3] != y.bolge:
				continue
			var z: float = s[1]
			var b: Array = y.yerler.filter(func(d: Dictionary) -> bool: return d["ad"] == s[0] and absf((d["dugum"] as Node3D).position.z - z) < 12.0)
			if b.is_empty():
				print("ARA YOK ", s)
				continue
			var g: Node3D = b[0]["dugum"]
			await cek("ara_" + String(s[0]), y._yer(z - 17.0) + Vector3(0, 2.45, 0), y._yer(z + 6.0).lerp(g.position, 0.6) + Vector3(0, 1.2, 0), 70.0)
			await cek("ara2_" + String(s[0]), y._yer(z - 5.0) + Vector3(0, 2.45, 0), g.position + Vector3(0, 0.8, 0), 70.0)
		_dar_yer()
		print("ARA olcum ", y.olcum.filter(func(a: Array) -> bool: return a[0] != "yol"))
	if "is" in ne:
		await _isler()
	for s: Array in ozel:
		await cek(s[0], y._yer(s[1], s[2]) + Vector3(0, s[3], 0), y._yer(s[4], s[5]) + Vector3(0, s[6], 0), s[7])
	if kat_ara.size() == 3:
		_katlar(kat_ara[0], kat_ara[1], kat_ara[2])
	await _ab()
	if sur:
		await _sur()
	print("HALIC bitti")
	get_tree().quit()


## Yol kenarındaki kısa işler: oyuncu işin önünde durur, bakar, E'ye gerçekten basar; kareler oyuncunun kamerasından
func _isler() -> void:
	ch.set_process(false)
	ch.set_physics_process(false)
	pl.visible = true
	pl.collision_layer = kat
	pl.collision_mask = maske
	pl.frozen = false
	pl.camera.current = true
	var hud = get_tree().get_first_node_in_group("hud")
	if hud:
		hud.visible = true
	for n: Node3D in y.find_children("YolIsi_*", "Node3D", true, false):
		var su: bool = n.tur == "su"
		var hedef: Vector3 = n.global_position if su else n._kutuk.global_position
		var yola := (n.get_parent() as Node3D).global_transform.basis.z.normalized()
		pl.global_position = hedef + yola * (0.95 if su else 1.3)
		pl.global_position.y = (y.global_transform * Vector3(0, y.y_al((y.global_transform.affine_inverse() * pl.global_position).x, (y.global_transform.affine_inverse() * pl.global_position).z), 0)).y + 0.05
		pl.velocity = Vector3.ZERO
		y.call("_uyku")
		for i in 20:
			pl.frozen = false
			await get_tree().physics_frame
		pl.face(hedef)
		await get_tree().create_timer(0.6).timeout
		var ad := "is_%s_%d" % [n.tur, int(-(n.get_parent() as Node3D).position.z)]
		print("IS %s odak=%s istem=%s yer=%s" % [ad, pl.focus_id, hud.prompt_text() if hud else "", pl.global_position])
		await kaydet(ad + "_0")
		for tur in (1 if su else 3):
			pl.frozen = false
			pl.face(n.global_position if su else n._kutuk.global_position)
			await get_tree().create_timer(0.3).timeout
			for b in [true, false]:
				var e := InputEventAction.new()
				e.action = "interact"
				e.pressed = b
				Input.parse_input_event(e)
				await get_tree().process_frame
			for k in 6:
				await get_tree().create_timer(0.42).timeout
				await kaydet("%s_%d%d" % [ad, tur + 1, k])
			var t0 := Time.get_ticks_msec()
			while n._mesgul and Time.get_ticks_msec() - t0 < 12000:
				await get_tree().process_frame
			print("IS %s bitti kac=%s mesgul=%s kese=%s pinned=%s" % [ad, n._kac, n._mesgul, GameState.flags.get("kese", 0), pl.pinned])
	if hud:
		hud.visible = false


## Yolu at üstünde, gerçek girdiyle baştan sona sürer; kare sürelerini ve varış süresini yazar
func _sur() -> void:
	pl.visible = true
	pl.collision_layer = kat
	pl.collision_mask = maske
	var z0: float = y._z0 + 6.0
	var z1: float = -635.0 if y.bolge == "springs" else y._z1 - 4.0
	var bin: Node3D = load("res://scripts/acikdunya/binek.gd").kur(ch, pl, y.global_transform * y._yer(z0), y.global_rotation.y)
	pl.global_position = y.global_transform * y._yer(z0, 1.4)
	pl.camera.current = true
	pl.frozen = false
	for i in 20:
		await get_tree().physics_frame
	# Bölümün kendi açılışı oyuncuyu tutmasın: yalnız yol sınanıyor
	ch.set_process(false)
	ch.set_physics_process(false)
	var tamam := false
	for i in 120:
		pl.frozen = false
		pl.pinned = false
		pl.seated = false
		pl.global_position = y.global_transform * y._yer(z0, 1.4)
		tamam = bin.bin(true)
		if tamam:
			break
		await get_tree().process_frame
	for i in 90:
		await get_tree().process_frame
	print("SUR bindi=", tamam, " binili=", bin.binili(), " hal=", bin._hal)
	if tamam and bin.binili():
		pl.camera.rotation.x = -0.5
		await get_tree().create_timer(0.3).timeout
		await kaydet("at_el")
		pl.camera.rotation.x = 0.0
		var sag: Vector3 = y.global_transform.basis * Vector3(1, 0, 0)
		kam.global_position = bin.yer() + sag * 3.4 + Vector3(0, 1.9, 0)
		kam.look_at(bin.yer() + Vector3(0, 1.35, 0))
		kam.fov = 55.0
		kam.current = true
		await get_tree().create_timer(0.3).timeout
		await kaydet("at_dis")
		pl.camera.current = true
	var dt: Array = []
	var t0 := Time.get_ticks_msec()
	var son := Time.get_ticks_usec()
	var foto := 0.0
	var takil := 0.0
	var tekrar := 0
	var z := z0
	var enk := []
	while z < z1 and Time.get_ticks_msec() - t0 < 200000:
		await get_tree().process_frame
		var simdi := Time.get_ticks_usec()
		var ms := (simdi - son) / 1000.0
		son = simdi
		dt.append(ms)
		var l: Vector3 = y.global_transform.affine_inverse() * bin.yer()
		if ms > 50.0:
			enk.append([int(l.z), snappedf(ms, 0.1)])
		z = l.z
		var hed: Vector3 = y.global_transform * y._yer(z + 9.0) - bin.yer()
		var fark := wrapf(atan2(hed.x, hed.z) - bin.yon(), -PI, PI)
		pl.frozen = false      # açılış konuşması araya girip dondurmasın
		if not bin.binili() and tekrar < 12:      # bölümün hikâyesi oyuncuyu ışınladı, at yerinde kaldı: geri bin
			tekrar += 1
			pl.pinned = false
			pl.seated = false
			pl.global_position = bin.yer() + Vector3(1.0, 0.1, 0)
			await get_tree().physics_frame
			bin.bin(true)
			for i in 20:
				await get_tree().process_frame
			print("SUR yeniden binildi ", bin.binili(), " z=%d" % int(z))
			takil = 0.0
			son = Time.get_ticks_usec()
			continue
		Input.action_press("move_forward")
		if absf(z - z0) > 40.0:
			Input.action_press("sprint")
		Input.action_release("move_left")
		Input.action_release("move_right")
		if absf(fark) > 0.05:
			Input.action_press("move_left" if fark > 0.0 else "move_right", clampf(absf(fark) * 2.0, 0.2, 1.0))
		takil = takil + ms if absf(bin.hiz()) < 0.3 else 0.0
		if takil > 6000.0:
			print("SUR takildi z=%.0f neden=%s" % [z, bin._engel_ad])
			break
		foto += ms
		if foto > 9000.0:
			foto = 0.0
			await kaydet("sur_%d" % int(-z))
			son = Time.get_ticks_usec()
	for a: String in ["move_forward", "sprint", "move_left", "move_right"]:
		Input.action_release(a)
	var top := (Time.get_ticks_msec() - t0) / 1000.0
	dt.sort()
	var n := dt.size()
	if n > 10:
		print("SUR sonuc z=%.0f sure=%.1f kare=%d orta=%.1f p99=%.1f enuzun=%.1f elliustu=%d %s" % [z, top, n, dt[n / 2], dt[int(n * 0.99)], dt[n - 1], enk.size(), enk.slice(0, 20)])
	await get_tree().create_timer(2.0).timeout
	await kaydet("sur_son")
	bin.in_()
	await get_tree().create_timer(2.5).timeout
	await kaydet("sur_indi")
	print("SUR indi binili=", bin.binili())


## Yolun karedeki payı: aynı yerde yol açık ve kapalıyken ortalama ve en uzun kare (makine yüklüyken bile kıyas geçerli)
func _ab() -> void:
	var z: float = y._z0 + 70.0
	while z < y._z1:
		var c: Vector3 = y._yer(z) + Vector3(0, 1.62, 0)
		var g := y.global_transform
		pl.global_position = g * (c - Vector3(0, 1.6, 0))
		kam.global_position = g * c
		kam.look_at(g * (y._yer(z + 30.0) + Vector3(0, 1.4, 0)))
		var r := {}
		for acik: bool in [true, false, true, false]:
			y.visible = acik
			y.process_mode = Node.PROCESS_MODE_INHERIT if acik else Node.PROCESS_MODE_DISABLED
			for i in 6:
				await get_tree().process_frame
			var t0 := Time.get_ticks_usec()
			var en := 0.0
			var son := t0
			for i in 25:
				await get_tree().process_frame
				var t := Time.get_ticks_usec()
				en = maxf(en, (t - son) / 1000.0)
				son = t
			var l: Array = r.get(acik, [0.0, 0.0, 0])
			r[acik] = [float(l[0]) + (son - t0) / 50000.0, maxf(float(l[1]), en), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
		print("AB z=%d acik ort=%.1f en=%.1f cizim=%d | kapali ort=%.1f en=%.1f cizim=%d" % [int(z), r[true][0], r[true][1], r[true][2], r[false][0], r[false][1], r[false][2]])
		z += 105.0
	y.visible = true
	y.process_mode = Node.PROCESS_MODE_INHERIT


## Zeminde üst üste ne var: her noktada yukarıdan aşağı bütün katı yüzeyler (dikiş aramak için)
func _katlar(z0: float, z1: float, adim: float, yan := 0.0) -> void:
	var uz := y.get_world_3d().direct_space_state
	var z := z0
	while z <= z1:
		var c: Vector3 = y.global_transform * (Vector3(y.eksen_x(z) + yan, 0, z))
		var q := PhysicsRayQueryParameters3D.create(c + Vector3(0, 40, 0), c - Vector3(0, 12, 0), 1)
		var s := ""
		for i in 6:
			var h := uz.intersect_ray(q)
			if h.is_empty():
				break
			s += " %s/%s=%.2f" % [h["collider"].get_parent().get_parent().name, h["collider"].get_parent().name, h["position"].y]
			q.exclude = q.exclude + [h["rid"]]
		print("KAT z=%d%s | dunya=%.2f" % [int(z), s, HornWorld.north_surf(y.eksen_x(z) + yan, z)])
		z += adim


## Altın izin son parçası boyunca at geçer mi: 0,55 m'lik küre çizgi boyunca gezdirilir, değdiği yer ve eşya yazılır
func _dar_yer() -> void:
	var son: Array = [Vector2(y._yer(y._z1).x, y._z1)] + load("res://scripts/acikdunya/halic_eksen.gd").EK_YOL["son"]
	var k := SphereShape3D.new()
	k.radius = 0.55
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = k
	q.collision_mask = 1
	var u: PhysicsDirectSpaceState3D = y.get_world_3d().direct_space_state
	for i in son.size() - 1:
		var n := int(ceilf(son[i].distance_to(son[i + 1]) / 0.5))
		for j in n:
			var p: Vector2 = son[i].lerp(son[i + 1], float(j) / n)
			q.transform = Transform3D(Basis(), y.global_transform * Vector3(p.x, y.y_al(p.x, p.y) + 1.15, p.y))
			for h: Dictionary in u.intersect_shape(q, 4):
				print("DAR ", q.transform.origin.snappedf(0.1), " ", (h["collider"] as Node).get_path())
	print("DAR bitti")
