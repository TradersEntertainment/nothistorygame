extends Node
## Yeni İstanbul 1 kareleri: v2 şehrinde öğeye göre kadraj, yakın katman kurulana dek bekler. kapak.sh --kod ile köke eklenir.
const YER := "C:/oyun/kare/ajan/yeni_ist1/"
var ch: Node
var pl: Player
var mod := "hepsi"          # hepsi | kamp | sehir | sur
var c: Camera3D
var _t0 := 0
var _atla := false           # bu kare önceki koşuda çekildi
var ordu: Node = null       # ordugâhın yöneticisi (kendi kuyruğu var)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(YER)
	_t0 = Time.get_ticks_msec()
	while IstSehir.active == null and Time.get_ticks_msec() - _t0 < 300000:
		await get_tree().process_frame
	if IstSehir.active == null:
		print("YI1 sehir yok")
		get_tree().quit()
		return
	await get_tree().create_timer(2.0).timeout
	# bölümün akışı durur (fırtına ve sahne geçişi gelmesin), şehir akmaya devam eder
	get_tree().paused = true
	PhysicsServer3D.set_active(true)
	var ust: Node = IstSehir.active
	while ust.get_parent() != null and ust.get_parent() != get_tree().root and ust.get_parent() != ch:
		ust = ust.get_parent()
	ust.process_mode = Node.PROCESS_MODE_ALWAYS
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if n.get_script() != null and String((n.get_script() as Script).resource_path).ends_with("ordugah_yonetici.gd"):
			ordu = n
			n.process_mode = Node.PROCESS_MODE_ALWAYS
	var td: Image = load("res://scripts/world/ist/ordugah_kit.gd").Bld.toprak_doku().get_image()
	print("YI1 toprak ", td.get_size(), " ", td.get_format())
	td.save_png("D:/oyun_gecici/ist1/toprak.png")
	print("YI1 kok=%s ordu=%s" % [ust.get_path(), ordu])
	c = Camera3D.new()
	c.far = 3000.0
	if pl and pl.camera:
		c.cull_mask = pl.camera.cull_mask
		c.attributes = pl.camera.attributes
	get_tree().root.add_child(c)
	if pl:
		pl.frozen = true
		pl.visible = false
		pl.collision_layer = 0
		pl.collision_mask = 0
		pl.set_physics_process(false)
		pl.set_process(false)
	for e in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(e as CanvasLayer).visible = false
	if mod in ["hepsi", "sehir"]:
		await _sehir()
	if mod in ["hepsi", "sur"]:
		await _sur()
	if mod in ["hepsi", "kamp"]:
		await _kamp()
	print("YI1 bitti sn=", (Time.get_ticks_msec() - _t0) / 1000)
	get_tree().quit()


func kx() -> Transform3D:
	return IstSehir.active.global_transform


func ray(a: Vector3, b: Vector3) -> Dictionary:
	return c.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(kx() * a, kx() * b, 1))


## v2 noktasında basılan zemin (önce çarpışma, yoksa arazi)
func zem(p: Vector3, ust := 5.0) -> float:
	var h := maxf(IstGeo.h(p.x, p.z), -0.5)
	var r := ray(Vector3(p.x, h + ust, p.z), Vector3(p.x, h - 9.0, p.z))
	return h if r.is_empty() else (kx().affine_inverse() * (r["position"] as Vector3)).y


## T: öğenin v2 dönüşümü; kam/hed öğe yerelinde (kam.y göz yüksekliği yerden; mutlak = true ise öğe yerelinde y)
func cek(ad: String, T: Transform3D, kam: Vector3, hed: Vector3, fov := 65.0, mutlak := false, ek := 0.0, gece := false) -> void:
	_atla = FileAccess.file_exists(YER + ad + ".jpg")
	if _atla:
		return
	var k := T * kam
	c.global_position = kx() * k
	c.look_at(kx() * (T * hed))
	c.fov = fov
	c.current = true
	if pl:
		pl.velocity = Vector3.ZERO
		pl.global_position = c.global_position - Vector3(0, 1.6, 0)
	var t := Time.get_ticks_msec()
	var bos := 0
	while Time.get_ticks_msec() - t < 40000:
		await get_tree().process_frame
		c.current = true
		if Time.get_ticks_msec() - t > 5000 + int(ek * 1000.0):
			bos = bos + 1 if IstSehir.active._queue.is_empty() and (ordu == null or ordu.kuyruk.is_empty()) else 0
			if bos > 25:
				break
	if not mutlak:
		k.y = zem(k) + kam.y
		c.global_position = kx() * k
		c.look_at(kx() * (T * hed))
		await get_tree().create_timer(0.4).timeout
	c.current = true
	if gece:
		_gece(true)
		await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(YER + ad + ".jpg", 0.92)
	if gece:
		_gece(false)
	print("YI1 KARE %s sn=%.1f kam=%s bellek=%.0f bos=%.0f MB" % [ad, (Time.get_ticks_msec() - t) / 1000.0, k.snapped(Vector3.ONE * 0.1),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, float(OS.get_memory_info()["free"]) / 1048576.0])


func oge(parca: String) -> Transform3D:
	for l: Array in [IstSehir.active.items, IstSehir.active.hat_items]:
		for it: Dictionary in l:
			if String(it["id"]).contains(parca):
				return Transform3D(Basis(Vector3.UP, float(it.get("yaw", 0.0))), it["pos"])
	print("YI1 oge yok ", parca)
	return Transform3D(Basis.IDENTITY, Vector3.INF)


func kamp_oge(id: String) -> Transform3D:
	for it: Dictionary in IstOrdugah.plan():
		if it["id"] == id:
			var p: Vector2 = it["pos"]
			return Transform3D(Basis(Vector3.UP, float(it["yaw"])), Vector3(p.x, IstGeo.h(p.x, p.y), p.y))
	print("YI1 kamp ogesi yok ", id)
	return Transform3D(Basis.IDENTITY, Vector3.INF)


## Oyuncu boyunda kapsül buraya sığıyor mu (T yereli, y yerden)
func sig(ad: String, T: Transform3D, pts: Array) -> void:
	if _atla:
		return
	var s := CapsuleShape3D.new()
	s.radius = 0.32
	s.height = 1.7
	var sonuc: Array = []
	for p: Vector3 in pts:
		var w := T * p
		w.y = zem(w, 0.9 if p.y == 0.0 else p.y) + 0.92
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = s
		q.transform = Transform3D(Basis.IDENTITY, kx() * w)
		q.collision_mask = 1
		var e: Array = c.get_world_3d().direct_space_state.intersect_shape(q, 4)
		sonuc.append("bos" if e.is_empty() else String((e[0]["collider"] as Node).name))
	print("YI1 SIG %s %s" % [ad, sonuc])


func yuks(ad: String, T: Transform3D, a: Vector3, b: Vector3, n: int) -> void:
	if _atla:
		return
	var o: Array = []
	for i in n + 1:
		var p := T * a.lerp(b, float(i) / n)
		var r := ray(p + Vector3(0, 9, 0), p - Vector3(0, 14, 0))
		o.append("-" if r.is_empty() else snappedf((kx().affine_inverse() * (r["position"] as Vector3)).y - T.origin.y, 0.01))
	print("YI1 YUKS %s %s" % [ad, o])


func _kamp() -> void:
	var s := kamp_oge("sahi_top")
	await cek("k00_isin", s, Vector3(12, 1.65, 21), Vector3(0, 1.8, 7))
	await cek("k01_sahi_on", s, Vector3(12, 1.65, 21), Vector3(0, 1.8, 7))
	await cek("k02_sahi_teras", s, Vector3(6.5, 1.65, -4), Vector3(0, 1.8, 6))
	await cek("k03_sahi_arka", s, Vector3(10, 3.0, -29), Vector3(-6, 0.8, -14))
	await cek("k04_usta_cadiri", s, Vector3(6.5, 1.65, -10.6), Vector3(4, 1.0, -15.5))
	sig("usta_kapi", s, [Vector3(4.0 + sin(0.3) * 2.35, 0, -15.5 + cos(0.3) * 2.35), Vector3(4.7, 0, -15.0), Vector3(4.0 - 2.35, 0, -15.5)])
	var b := kamp_oge("batarya_06")
	await cek("k05_batarya", b, Vector3(4.5, 1.65, -4), Vector3(-1, 1.6, 3.5))
	await cek("k06_batarya_on", b, Vector3(5, 1.65, 17), Vector3(-1, 1.4, 4))
	await cek("k07_araba", b, Vector3(-1.5, 1.7, -8.0), Vector3(-6.2, 0.9, -11.5))
	await cek("k08_batarya_mesale", b, Vector3(2.5, 1.65, -5.0), Vector3(-3, 2.0, 1), 65.0, false, 0.0, true)
	var m := kamp_oge("mancinik_1180")
	await cek("k09_mancinik", m, Vector3(10, 1.7, 9), Vector3(0, 3.4, 0.5))
	await cek("k10_mancinik2", m, Vector3(-9, 1.7, -7), Vector3(0, 3.6, 0))
	await cek("k11_mancinik3", m, Vector3(-4.5, 1.7, 9.5), Vector3(0, 1.8, 3))
	sig("mancinik_arasi", m, [Vector3(1.9, 0, 0), Vector3(1.9, 0, 2.2), Vector3(3.4, 0, 0)])
	var o := kamp_oge("otag")
	await cek("k12_sayeban", o, Vector3(9.5, 1.65, 23), Vector3(0, 2.8, 12))
	await cek("k13_mutfak", o, Vector3(-20.5, 1.65, -4.5), Vector3(-26, 0.9, -11))
	await cek("k14_on_kapi", o, Vector3(2.0, 1.65, 40), Vector3(0, 2.0, 28), 65.0, false, 0.0, true)
	var ring: MultiMeshInstance3D = null
	for rn in (ordu if ordu != null else IstSehir.active.get_parent()).find_children("ring", "", true, false):
		if rn is MultiMeshInstance3D and not rn.is_queued_for_deletion():
			ring = rn
	if ring != null:
		var rxs: Array = []
		for i: int in ring.multimesh.instance_count:
			rxs.append(kx().affine_inverse() * ring.global_transform * ring.multimesh.get_instance_transform(i))
		for i: int in [2, 7]:
			var rx: Transform3D = rxs[i]
			var rr := Transform3D(rx.basis.orthonormalized(), rx.origin)
			var yari := rx.basis.x.length()
			await cek("k15_halka_%d" % i, rr, Vector3(1.2, 1.65, yari + 4.6), Vector3(0, 1.2, 0))
			sig("halka_%d (kapi, ic, yan, arka)" % i, rr, [Vector3(0, 0, yari * 0.98), Vector3(0.7, 0, 0.6), Vector3(yari, 0, 0), Vector3(0, 0, -yari)])
			await cek("k16_halka_ic_%d" % i, rr, Vector3(0.6, 1.72, yari - 0.6), Vector3(-0.4, 0.8, -1.5), 75.0, true)
		if is_instance_valid(ring):
			for i in ring.multimesh.instance_count:
				var ry: Transform3D = kx().affine_inverse() * ring.global_transform * ring.multimesh.get_instance_transform(i)
				var yr := ry.basis.x.length()
				sig("ring_%d" % i, Transform3D(ry.basis.orthonormalized(), ry.origin), [Vector3(0, 0, yr * 0.98), Vector3(0.7, 0, 0.6), Vector3(0, 0, yr + 0.9)])
	else:
		print("YI1 ring yok")
	var pa := kamp_oge("halil_pasa")
	await cek("k17_pasa", pa, Vector3(3.5, 1.65, 13), Vector3(0, 1.8, 2))
	sig("pasa (kapi, ic, yan)", pa, [Vector3(0, 0, 4.0), Vector3(1.0, 0, 1.0), Vector3(6.0, 0, 0)])
	await cek("k18_pasa_ic", pa, Vector3(1.0, 1.7, 2.6), Vector3(-2.0, 1.0, -2.5), 75.0, true)
	var mu := kamp_oge("mutfak_otag")
	await cek("k19_mutfak_otag", mu, Vector3(4.5, 1.65, -5.5), Vector3(-1.5, 0.8, 0))


func _gece(ac: bool) -> void:
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if n.has_meta("gece_alevi"):
			(n as Node3D).visible = ac
	for n in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		var l := n as DirectionalLight3D
		if not l.has_meta("yi1_g"):
			l.set_meta("yi1_g", l.light_energy)
		l.light_energy = float(l.get_meta("yi1_g")) * (0.12 if ac else 1.0)


func _sur() -> void:
	var dm := IstSurlar.dims(1.0)
	var zm0 := float(dm["zm0"])
	var zm1 := float(dm["zm1"])
	var zo0 := float(dm["zo0"])
	var zo1 := float(dm["zo1"])
	# hendek köprüsü: Mevlanakapı (Rhegion) ve Topkapı (Romanos)
	var kapilar: Array = []
	for it: Dictionary in IstSehir.active.items + IstSehir.active.hat_items:
		if String(it.get("kapi_hat", "")) == "kara_suru":
			kapilar.append(it)
	print("YI1 kapilar ", kapilar.map(func(i: Dictionary) -> String: return "%s@%s r%.0f" % [i["id"], (i["pos"] as Vector3).snapped(Vector3.ONE), i["r"]]))
	var pl_ := IstSehir._sade(IstGeo.yol("kara_suru"))
	var n := 0
	for it: Dictionary in kapilar:
		if not (String(it["id"]).contains("rhegion") or String(it["id"]).contains("pege")):
			continue
		var g := Transform3D(Basis(Vector3.UP, float(it["yaw"])), it["pos"])
		await cek("s0%d_kopru" % (n + 1), g, Vector3(9, 1.65, zm1 + 5), Vector3(0, -3.0, (zm0 + zm1) * 0.5))
		await cek("s0%d_kopru_ic" % (n + 3), g, Vector3(1.0, 1.65, zm0 - 3.4), Vector3(0, -4.0, zm0 + 8))
		yuks("kopru %s" % it["id"], g, Vector3(0, 0, zm0 - 1), Vector3(0, 0, zm0 + 8), 18)
		n += 1
		if n == 2:
			break
	for i in mini(2, IstSehir.active._gedik_nok.size()):
		var gp: Vector2 = IstSehir.active._gedik_nok[i]
		var sn := IstSehir._snap(pl_, gp)
		var q: Vector2 = sn["p"]
		var T := Transform3D(Basis(Vector3.UP, IstSehir._yaw_x(sn["d"], q, "kara_suru")), Vector3.ZERO)
		# taban: dilimin kendi yüksekliği
		var en := INF
		for it: Dictionary in IstSehir.active.hat_items:
			var ip: Vector3 = it["pos"]
			if String(it.get("hat", "")) == "kara_suru" and Vector2(ip.x, ip.z).distance_to(q) < en:
				en = Vector2(ip.x, ip.z).distance_to(q)
				T.origin.y = ip.y
		T.origin.x = q.x
		T.origin.z = q.y
		await cek("s1%d_gedik_dis" % i, T, Vector3(9, 1.65, zo1 + 13), Vector3(0, -0.5, zo1))
		await cek("s2%d_gedik_yan" % i, T, Vector3(-9, 1.65, zo1 + 4), Vector3(0, -1.0, zo1 + 1.5))
		await cek("s3%d_gedik_ic" % i, T, Vector3(6, 1.65, zo0 - 9), Vector3(0, 1.0, zo0))
		yuks("gedik %d dista ice" % i, T, Vector3(0, 0, zo1 + 8), Vector3(0, 0, zo0 - 6), 34)


func nokta(ad: String, a: Array) -> void:
	await cek(ad, Transform3D(Basis.IDENTITY, Vector3.ZERO), Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5]), 62.0, true)


func _sehir() -> void:
	await nokta("d01_ahir_ic", [-32.19, 3.71, 222.51, -33.08, 2.60, 239.25])
	await nokta("d02_ahir_dis", [-32.47, 1.90, 261.80, -33.08, 2.80, 239.25])
	await nokta("d05_yeni_ic", [-828.0, 3.24, 274.8, -835.70, 2.76, 286.92])
	await nokta("d06_yeni_dis", [-848.43, 1.90, 313.56, -835.70, 2.96, 286.92])
	await nokta("d07_cibali_ic", [-627.68, 3.87, -623.08, -611.67, 2.68, -628.07])
	await nokta("d08_cibali_dis", [-590.73, 1.90, -636.46, -611.67, 2.88, -628.07])
	await nokta("d09_cibali_yol", [-594.86, 14.60, -603.22, -623.29, 12.60, -644.35])
	await nokta("d10_fener_ic", [-864.29, 5.51, -836.73, -852.78, 2.77, -853.82])
	await nokta("d11_fener_dis", [-839.89, 1.90, -874.68, -852.78, 2.97, -853.82])
	await nokta("d12_petri_dis", [-781.47, 1.90, -798.71, -793.76, 2.96, -777.50])
	await nokta("d13_galata_ic", [-166.54, 17.86, -666.80, -170.26, 17.64, -685.41])
	await nokta("d14_galata_dis", [-172.99, 15.95, -711.95, -170.26, 17.84, -685.41])
	for i: int in [3, 5]:
		var r: Dictionary = IstGemiler.plan("rihtim")[i]
		var ra: Vector3 = r["rampa"]
		var gp: Vector2 = r["p"]
		var yon := (Vector2(ra.x, ra.z) - gp).normalized()
		var yan := Vector2(-yon.y, yon.x)
		var kp := Vector2(ra.x, ra.z) + yon * 7.0 + yan * 8.0
		await cek("d2%d_gemi" % i, Transform3D(Basis.IDENTITY, Vector3.ZERO), Vector3(kp.x, 1.7, kp.y), Vector3(lerpf(ra.x, gp.x, 0.4), 2.2, lerpf(ra.z, gp.y, 0.4)))
	var kh := oge("khalke")
	await cek("e01_khalke_on", kh, Vector3(6, 1.65, 19), Vector3(0, 3.4, 9))
	await cek("e02_khalke_arka", kh, Vector3(-17, 1.65, -18), Vector3(0, 5.0, -9))
	await cek("e03_khalke_yan", kh, Vector3(24, 1.65, 6), Vector3(8, 4.0, 0))
	sig("khalke kapisi", kh, [Vector3(0, 0, 9.0), Vector3(0, 0, 7.5)])
	var bs := oge("buyuk_saray")
	await cek("e04_saray_bostan", bs, Vector3(1.5, 1.65, -8.5), Vector3(12, 0.4, -12))
	await cek("e05_saray_apsis", bs, Vector3(3.5, 1.65, -11.5), Vector3(-10, 1.8, -12.5))
	await cek("e06_saray_genel", bs, Vector3(23, 6.0, 20), Vector3(0, 1.0, -10), 70.0)
	var kn := oge("konstantin")
	await cek("e07_konstantin_yikik", kn, Vector3(36, 1.65, 8), Vector3(48, 2.8, 0))
	await cek("e08_konstantin_dis", kn, Vector3(60, 1.65, 7), Vector3(48, 2.8, 0))
	for u: Array in [["amastrianon", 21.0, 15.0], ["bovis", 24.0, 17.0], ["tauri", 34.0, 18.0], ["aspar", 24.0, 20.0]]:
		var f := oge(u[0])
		await cek("f_%s_a" % u[0], f, Vector3(u[1], 1.65, u[2]), Vector3(0, 1.2, 0), 70.0)
		await cek("f_%s_b" % u[0], f, Vector3(-float(u[1]) * 0.6, 1.65, -float(u[2]) * 0.5), Vector3(0, 1.0, 4), 70.0)
	var ms := 0
	for it: Dictionary in IstSehir.active.items:
		if String(it["id"]).begins_with("mese_") and ms < 2 and float(it["r"]) > 14.0 and int(String(it["id"]).get_slice("_", 2)) == 2:
			var T := Transform3D(Basis(Vector3.UP, float(it["yaw"])), it["pos"])
			await cek("g0%d_mese" % ms, T, Vector3(0.5, 1.65, 13), Vector3(0, 1.5, -10), 70.0, false, 4.0)
			await _halk("g1%d_halk" % ms, T)
			ms += 1
	await cek("h01_hipodrom", oge("hipodrom"), Vector3(6, 1.65, 30), Vector3(0, 3, 0), 70.0)
	var dv := (IstSehir.active.get_parent() as Node).find_children("KuruDuvarKati", "", true, false)
	print("YI1 kuru duvar govdesi ", dv.size())


## Kalabalık sokakta 12 sn: üç kare, kare süresi
func _halk(ad: String, T: Transform3D) -> void:
	if _atla:
		return
	var sure: Array = []
	var t := Time.get_ticks_msec()
	var son := Time.get_ticks_usec()
	var kare := 0
	while Time.get_ticks_msec() - t < 9000:
		await get_tree().process_frame
		var s := Time.get_ticks_usec()
		sure.append((s - son) / 1000.0)
		son = s
		if Time.get_ticks_msec() - t > 2500 * (kare + 1) and kare < 3:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(YER + "%s_%d.jpg" % [ad, kare], 0.9)
			kare += 1
			son = Time.get_ticks_usec()
	for h in get_tree().root.find_children("*", "Node3D", true, false):
		if h.get_script() != null and String((h.get_script() as Script).resource_path).ends_with("hayat_yakin.gd"):
			var yakin := 0
			for ag in h.agents:
				if ag.active and ag.near:
					yakin += 1
			h.set_process(false)
			var o := 0.0
			for i in 60:
				await get_tree().process_frame
				o += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 / 60.0
			h.set_process(true)
			var a := 0.0
			for i in 60:
				await get_tree().process_frame
				a += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 / 60.0
			print("YI1 HALK %s gercek_govde=%d islem kapali=%.1f acik=%.1f ms" % [ad, yakin, o, a])
	sure.sort()
	print("YI1 SURE %s orta=%.1f ms %%95=%.1f enk=%.1f islem=%.1f" % [ad, sure[sure.size() / 2], sure[int(sure.size() * 0.95)], sure[-1], Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
