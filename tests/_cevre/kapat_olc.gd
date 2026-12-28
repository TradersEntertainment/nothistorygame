extends Node
## KAPAT-ÖLÇ (arac/kapat_olc.sh): asıl açılışı (main.tscn) koşar; oynanış oturunca her betiğin işlemesini, sonra sahnenin kollarını sırayla
## kapatıp açar ve orta kare süresinin ne kadar indiğini yazar (yayın motorunda, gerçek pencerede). Çizim ve ekran kartı payı ayrıca.
## Bağımsız değişkenler: --kapatsn=<bölüm açıldıktan sonra beklenecek sn> --n=<parti başına kare> --kare=<yol.jpg> --kod=<ch üstünde betik satırı>

var _bekle := 40.0
var _n := 24
var _kareyol := ""
var _kod := ""
var _yalniz: PackedStringArray = []      # --yalniz=ad,ad: yalnız bu betik kümeleri, --tekrar kez açık/kapalı (ortancaların ortancası)
var _tekrar := 1
var _kisa := false      # --kisa: yalnız taban, kişi dökümü ve uzak adım kıyası
var _dt: Array[float] = []
var _son := 0
var _say := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kapatsn="):
			_bekle = float(a.get_slice("=", 1))
		elif a.begins_with("--n="):
			_n = int(a.get_slice("=", 1))
		elif a.begins_with("--kare="):
			_kareyol = a.substr(7)
		elif a.begins_with("--yalniz="):
			_yalniz = a.substr(9).split(",")
		elif a.begins_with("--tekrar="):
			_tekrar = int(a.get_slice("=", 1))
		elif a == "--kisa":
			_kisa = true
		elif a.begins_with("--kod="):
			_kod = a.substr(6)
	var kok := get_tree().root
	(func() -> void:
		get_parent().remove_child(self)
		kok.add_child(self)
		get_tree().current_scene = null
		var b := (load("res://scenes/main.tscn") as PackedScene).instantiate()
		kok.add_child(b)
		get_tree().current_scene = b
		_kos()).call_deferred()


func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	if _say and _son > 0:
		_dt.append((now - _son) / 1000.0)
	_son = now


func _orta(n: int) -> float:
	for i in 3:
		await get_tree().process_frame
	_dt.clear()
	_say = true
	while _dt.size() < n:
		await get_tree().process_frame
	_say = false
	var d := _dt.duplicate()
	d.sort()
	return d[d.size() / 2]


func _hepsi(n: Node, out: Array) -> void:
	if n == self:
		return
	out.append(n)
	for c in n.get_children(true):
		_hepsi(c, out)


## kapat() ile aç() arasında ortanca farkı: açık, kapalı, açık
func _fark(kapat: Callable, ac: Callable) -> Array:
	var a := await _orta(_n)
	kapat.call()
	var b := await _orta(_n)
	ac.call()
	var c := await _orta(_n)
	return [(a + c) * 0.5 - b, a, b, c]


func _kos() -> void:
	while get_tree().current_scene == null or not get_tree().current_scene.scene_file_path.contains("chapter"):
		await get_tree().process_frame
	var ch := get_tree().current_scene
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var t0 := Time.get_ticks_msec()
	print("KAPAT sahne=%s t=%d" % [ch.scene_file_path.get_file(), t0])
	var ww_bitti := -1
	var dil: Array[String] = []
	while (Time.get_ticks_msec() - t0) / 1000.0 < _bekle:
		_dt.clear()
		_say = true
		var u := Time.get_ticks_msec()
		while Time.get_ticks_msec() - u < 5000:
			await get_tree().process_frame
		_say = false
		var d := _dt.duplicate()
		d.sort()
		dil.append("%.0f/%.0f" % [d[d.size() / 2], d[-1]])
		var ww := get_tree().get_first_node_in_group("world_walk")
		if ww != null and ww.get("done") == true and ww_bitti < 0:
			ww_bitti = Time.get_ticks_msec() - t0
	print("KAPAT dilim(5 sn; orta/en uzun ms)=%s worldwalk_bitti_ms=%d" % [" ".join(dil), ww_bitti])
	if _kod != "":
		var g := GDScript.new()
		g.source_code = "extends RefCounted\nfunc kos(ch):\n" + "\n".join(Array(_kod.split("|")).map(func(s: String) -> String: return "\t" + s)) + "\n\treturn null\n"
		if g.reload() == OK:
			await g.new().kos(ch)
	var kok := get_tree().root
	var vp := kok.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var taban := await _orta(60)
	print("KAPAT taban_ms=%.1f cizim_cpu_ms=%.1f kurulum_ms=%.1f gpu_ms=%.1f surec_ms=%.1f fizik_ms=%.1f dugum=%d cizim=%d ucgen=%d golge=%s" % [taban,
		RenderingServer.viewport_get_measured_render_time_cpu(vp), RenderingServer.get_frame_setup_time_cpu(), RenderingServer.viewport_get_measured_render_time_gpu(vp),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), str(RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))])
	if _kareyol != "":
		var g2 := get_viewport().get_texture().get_image()
		if g2:
			g2.save_jpg(_kareyol, 0.9)
	var hep: Array = []
	_hepsi(kok, hep)
	# Kişi dökümü
	var kisi := {"tum": 0, "gorunen": 0, "20m": 0, "45m": 0, "uzak": 0}
	var kam := kok.get_camera_3d()
	for n: Node in hep:
		if (n is Person or n is Soldier):
			kisi["tum"] += 1
			if (n as Node3D).is_visible_in_tree():
				kisi["gorunen"] += 1
				var m := kam.global_position.distance_to((n as Node3D).global_position) if kam else 0.0
				kisi["20m" if m < 20.0 else ("45m" if m < 45.0 else "uzak")] += 1
	print("KAPAT kisi=%s sekil=%d" % [str(kisi), int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))])
	await _guncel_say(hep, kam)
	await _uzak(hep, kam)
	if _kisa:
		print("KAPAT bitti")
		get_tree().quit()
		return
	# 1) Betik kümeleri
	var g3 := {}
	for n: Node in hep:
		var s: Script = n.get_script()
		var p := n.is_processing()
		var f := n.is_physics_processing()
		var ic := n.is_processing_internal() or n.is_physics_processing_internal()
		if not (p or f):
			if ic:
				var k0 := "ic:" + n.get_class()
				g3.get_or_add(k0, []).append([n, false, false])
			continue
		var k := s.resource_path.replace("res://scripts/", "") if s != null else n.get_class()
		g3.get_or_add(k, []).append([n, p, f])
	var adlar := g3.keys()
	adlar.sort_custom(func(a: String, b: String) -> bool: return (g3[a] as Array).size() > (g3[b] as Array).size())
	print("KAPAT isleyenler: " + ", ".join(adlar.map(func(a: String) -> String: return "%s×%d" % [a, (g3[a] as Array).size()])))
	var son: Array = []
	# Hepsi birden: ağaç duruk (yalnız çizim ve motor)
	var r := await _fark(func() -> void: get_tree().paused = true, func() -> void: get_tree().paused = false)
	print("KAPAT agac_duruk kazanc=%.1f (acik %.1f kapali %.1f acik %.1f)" % r)
	r = await _fark(func() -> void:
		get_tree().paused = true
		kok.disable_3d = true, func() -> void:
		get_tree().paused = false
		kok.disable_3d = false)
	print("KAPAT duruk+3B_yok kazanc=%.1f (acik %.1f kapali %.1f acik %.1f)" % r)
	var ft := Engine.physics_ticks_per_second
	r = await _fark(func() -> void: Engine.physics_ticks_per_second = 6, func() -> void: Engine.physics_ticks_per_second = ft)
	print("KAPAT fizik_6Hz kazanc=%.1f (acik %.1f kapali %.1f acik %.1f)" % r)
	var liste: Array = []
	for t in _tekrar:
		liste.append_array(adlar.filter(func(a: String) -> bool: return _yalniz.is_empty() or a in _yalniz))
	for ad: String in liste:
		if ad == "ic:Timer" or ad.begins_with("ic:Audio"):
			continue
		var l: Array = g3[ad]
		var ic2: bool = ad.begins_with("ic:")
		r = await _fark(func() -> void:
			for e: Array in l:
				if is_instance_valid(e[0]):
					if ic2:
						e[0].process_mode = Node.PROCESS_MODE_DISABLED
					else:
						e[0].set_process(false)
						e[0].set_physics_process(false), func() -> void:
			for e: Array in l:
				if is_instance_valid(e[0]):
					if ic2:
						e[0].process_mode = Node.PROCESS_MODE_INHERIT
					else:
						e[0].set_process(e[1])
						e[0].set_physics_process(e[2]))
		son.append([r[0], ad, l.size(), r])
	if _tekrar > 1:
		var bir := {}
		for e: Array in son:
			(bir.get_or_add(e[1], []) as Array).append(e)
		son.clear()
		for ad: String in bir:
			var q: Array = bir[ad]
			q.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			print("KAPAT tekrar %s: %s" % [ad, " ".join(q.map(func(e: Array) -> String: return "%.2f" % e[0]))])
			son.append(q[q.size() / 2])
	son.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for e: Array in son.slice(0, 40):
		print("KAPAT betik %6.2f ms  %4d düğüm  %6.1f us/düğüm  %s (%.1f %.1f %.1f)" % [e[0], e[2], e[0] * 1000.0 / e[2], e[1], e[3][1], e[3][2], e[3][3]])
	if not _yalniz.is_empty():
		print("KAPAT bitti")
		get_tree().quit()
		return
	# 2) Işıkların gölgesi
	var isik: Array = hep.filter(func(n: Variant) -> bool: return is_instance_valid(n) and n is Light3D and (n as Light3D).shadow_enabled and (n as Light3D).is_visible_in_tree())
	r = await _fark(func() -> void:
		for l: Light3D in isik:
			l.shadow_enabled = false, func() -> void:
		for l: Light3D in isik:
			l.shadow_enabled = true)
	print("KAPAT golge(%d ışık) kazanc=%.1f (%.1f %.1f %.1f)" % ([isik.size()] + r))
	# 3) Sahnenin kolları (gizle): çizim + o kolun görünürlüğe bağlı işi
	var kol: Array = []
	var ac_kol: Array = [ch]
	for tur in 3:      # büyük kol bölünür
		var yeni: Array = []
		for n: Node in ac_kol:
			for c in n.get_children():
				var gi := 0
				for x in c.find_children("*", "GeometryInstance3D", true, false):
					if (x as Node3D).is_visible_in_tree():
						gi += 1
				gi += int(c is GeometryInstance3D)
				if c is Node3D and (c as Node3D).visible:
					if gi > 900 and tur < 2:
						yeni.append(c)
					elif gi > 60:
						kol.append([gi, c])
		ac_kol = yeni
	kol.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	son.clear()
	for e: Array in kol.slice(0, 24):
		var n := e[1] as Node3D
		if not is_instance_valid(n) or n is Player:
			continue
		r = await _fark(func() -> void: n.visible = false, func() -> void: n.visible = true)
		var sn: Script = n.get_script()
		son.append([r[0], str(ch.get_path_to(n)).right(60), e[0], sn.resource_path.get_file() if sn else "", r])
	son.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for e: Array in son:
		print("KAPAT kol %6.2f ms  %5d ağ  %s %s (%.1f %.1f %.1f)" % [e[0], e[2], e[1], e[3], e[4][1], e[4][2], e[4][3]])
	print("KAPAT bitti")
	get_tree().quit()


## Uzak kişi adımı (scripts/npc/uzak_adim.gd) açık/kapalı, dörder tur arka arkaya: kare süresi ve kadrajdaki kişinin başının ekranda
## titremesi (ardışık üç karede ikinci fark, piksel)
func _uzak(hep: Array, kam: Camera3D) -> void:
	if not ResourceLoader.exists("res://scripts/npc/uzak_adim.gd"):
		return
	var ua: GDScript = load("res://scripts/npc/uzak_adim.gd")
	var ks: Array = []
	for n: Node in hep:
		var gd := n.get_node_or_null("GDeri") if (n is Person or n is Soldier) else null
		if gd == null or gd.get("skel") == null or not (n as Node3D).is_visible_in_tree():
			continue
		var sk: Skeleton3D = gd.get("skel")
		var b := -1
		for i in sk.get_bone_count():
			if sk.get_bone_name(i).to_lower().contains("head"):
				b = i
				break
		if b >= 0:
			ks.append([n, sk, b, gd])
	var sonuc := {}
	for tur in 8:
		var acik := tur % 2 == 0
		ua.set("acik", acik)
		var ss: PackedInt64Array = ua.get("say")
		var s0 := [ss[0], ss[1]]
		for i in 20:
			await get_tree().process_frame
		var once := {}
		var t := Time.get_ticks_usec()
		for i in 90:
			await get_tree().process_frame
			for k: Array in ks:
				if not is_instance_valid(k[0]) or not is_instance_valid(k[1]):
					continue
				var p: Vector3 = (k[1] as Skeleton3D).global_transform * (k[1] as Skeleton3D).get_bone_global_pose(k[2]).origin
				var o: Array = once.get_or_add(k[0], [])
				o.append(p)
				if o.size() < 3 or not kam.is_position_in_frustum(p):
					continue
				var m := kam.global_position.distance_to(p)
				var px := (o[-1] - 2.0 * o[-2] + o[-3] as Vector3).length() / m * 540.0 / tan(deg_to_rad(kam.fov) * 0.5)
				var ad := "%s %s" % ["acik" if acik else "kapali", "0-22" if m < 22.0 else ("22-45" if m < 45.0 else "45+")]
				var r: Array = sonuc.get_or_add(ad, [0.0, 0, 0.0])
				r[0] += px
				r[1] += 1
				r[2] = maxf(r[2], px)
		var e: Array = sonuc.get_or_add("sure " + ("acik" if acik else "kapali"), [])
		e.append(snappedf((Time.get_ticks_usec() - t) / 90000.0, 0.01))
		var s1: PackedInt64Array = ua.get("say")
		if acik:
			(sonuc.get_or_add("adim", []) as Array).append("%d atılan %d atlanan" % [s1[0] - s0[0], s1[1] - s0[1]])
	ua.set("acik", true)
	for ad: String in sonuc:
		var r: Array = sonuc[ad]
		if ad.begins_with("sure") or ad == "adim":
			print("KAPAT uzak_adim %s %s" % [ad, str(r)])
		else:
			print("KAPAT uzak_adim titreme_px %s ort=%.3f en=%.2f (%d ölçü)" % [ad, r[0] / r[1], r[2], r[1]])


## GDeri 60 karede kaç kez çizim hesabı yapıyor (kişi kişi) ve neden: seyrek sırası mı, kök kıpırdadığı için mi, alet/tepsi mi
func _guncel_say(hep: Array, kam: Camera3D) -> void:
	var l: Array = []
	for n: Node in hep:
		var gd := n.get_node_or_null("GDeri") if (n is Person or n is Soldier) else null
		if gd != null and gd.get("skel") != null:
			l.append([n, gd, 0, 0, 0, (n as Node3D).position, 0.0, 0, 0.0])
	for i in 60:
		await get_tree().process_frame
		for e: Array in l:
			if not is_instance_valid(e[0]) or not is_instance_valid(e[1]):
				continue
			var s: int = e[1].get("_seyrek")
			var sirasi := s > 0 and (int(e[1].get("_kare")) + int(e[1].get("_faz"))) % s == 0
			var g: bool = e[1].get("_guncel")
			e[2] += int(g and sirasi)
			var im: float = e[1].get("_son_imza")
			e[7] += int(g and (im != e[8] or is_inf(im)))
			e[8] = im
			e[3] += int(g and not sirasi)
			var p := (e[0] as Node3D).position
			e[6] += (p - (e[5] as Vector3)).length()
			e[5] = p
			e[4] += s
	var top := [0, 0, 0]
	l = l.filter(func(e: Array) -> bool: return is_instance_valid(e[0]) and is_instance_valid(e[1]))
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[2] + a[3] > b[2] + b[3])
	for e: Array in l:
		top[0] += e[2]
		top[1] += e[3]
		top[2] += e[7]
	print("KAPAT guncel kisi=%d kare_basina sirali=%.1f zorunlu=%.1f tam_hesap=%.1f" % [l.size(), top[0] / 60.0, top[1] / 60.0, top[2] / 60.0])
	for e: Array in l.slice(0, 34):
		var k := e[0] as Node3D
		print("KAPAT guncel %-14s uz=%5.0f m kadraj=%s seyrek=%.1f sirali=%d zorunlu=%d tam=%d yol=%.2f m is=%s poz=%s" % [str(e[1].get("ad")).left(14), kam.global_position.distance_to(k.global_position),
			str(e[1].get("_kadraj")), e[4] / 60.0, e[2], e[3], e[7], e[6], str(k.get("activity")) if k is Person else str((k as Soldier).rig.activity if (k as Soldier).rig else ""), str(k.get("pose"))])
