extends Node3D
## WorldWalk eski/yeni eşdeğerliği: aynı dünyada iki kurulum ayrı çarpışma katmanlarında; aynı ışınlar aynı yere çarpmalı.
##   SURE=235 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/ww_es.tscn [bölge] [--world_prof]
const Eski := preload("res://tests/_cevre/_ww_eski.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var b: String = a[0] if a.size() > 0 else "blachernae"
	OS.set_environment("NO_WORLDWALK", "1")
	var t := Time.get_ticks_msec()
	var keep := [Rect2(-60, -40, 120, 100)]
	var w := World1453.build(self, b, keep, false)
	print("WWES dunya ms=%d" % (Time.get_ticks_msec() - t))
	OS.unset_environment("NO_WORLDWALK")
	for i in 30:
		await get_tree().process_frame
	var o := Node3D.new()
	o.add_to_group("player")
	add_child(o)
	o.global_position = Vector3(0, 2, 40)
	var son: Array = []
	for k in ([0, 1] if a.size() < 2 else [int(a[1])]):
		var ww: Node = Eski.new() if k == 0 else WorldWalk.new()
		ww.name = "WorldWalk" if k == 1 else "WWEski"
		ww.set("world", w)
		ww.set("keep", w.keep)
		ww.set("butce", 12)
		ww.set("_prof", true)
		w.add_child(ww)
		ww.set_physics_process(false)
		var c0 := Time.get_ticks_usec()
		var kare := 0
		var en := 0
		var top := 0
		var asan := 0
		var yk := -1
		while not ww.get("done"):
			var u := Time.get_ticks_usec()
			await get_tree().process_frame
			u = Time.get_ticks_usec() - u
			kare += 1
			top += u
			en = maxi(en, u)
			asan += int(u > 20000)
			# WWES_YURU=1: oyuncu kurulum sürerken yürür (saniyede 25 m, geniş çember): bekleyenler yol boyunca yeniden sıralanır
			if OS.has_environment("WWES_YURU"):
				var ac := kare * 0.004
				o.global_position = Vector3(sin(ac) * 180.0, 2, 40.0 - (1.0 - cos(ac)) * 180.0)
			var uz: PackedFloat32Array = ww.get("_uzk") if k == 1 else PackedFloat32Array()
			if k == 1 and yk < 0 and int(ww.get("_is_i")) < uz.size() and uz[int(ww.get("_is_i"))] > 140.0:
				yk = kare
			if kare % 40 == 1:
				print("WWES k=%d kare=%d is=%s dilim=%s sekil=%d cur=%s" % [k, kare, ww.get("_is_i"), ww.get("_dilim_i"), ww.get("shapes"), str(ww.get("_cur"))])
			if kare > 20000:
				break
		print("WWES %s kare=%d toplam_ms=%d en_uzun_ms=%.1f 20ms_asan=%d sekil=%d kutu=%d ucgen=%d yakin_bitti_kare=%d" % ["yeni" if k else "eski", kare, top / 1000, en / 1000.0, asan, ww.get("shapes"), ww.get("boxes"), ww.get("tris"), yk])
		var bd: StaticBody3D = ww.get("body")
		bd.collision_layer = 1 << (20 + k)
		son.append(ww)
	for i in 6:
		await get_tree().physics_frame
	if a.size() > 1:
		get_tree().quit()
		return
	if a.size() == 1:
		await _gizle_dene(son[1])
	var sp := get_world_3d().direct_space_state
	var rn := RandomNumberGenerator.new()
	rn.seed = 77
	var fark := 0
	var carpan := 0
	var ad_fark := 0
	for i in 60000:
		var yatay := i % 3 == 0
		var p := Vector3(rn.randf_range(-900, 900), 90.0, rn.randf_range(-2100, 700)) if i % 2 == 0 else Vector3(rn.randf_range(-200, 200), 60.0, rn.randf_range(-250, 150))
		var q := p + Vector3(0, -140, 0)
		if yatay:
			p.y = rn.randf_range(-2, 25)
			q = p + Vector3(rn.randf_range(-1, 1), rn.randf_range(-0.1, 0.1), rn.randf_range(-1, 1)).normalized() * 80.0
		var h: Array = []
		for k in 2:
			h.append(sp.intersect_ray(PhysicsRayQueryParameters3D.create(p, q, 1 << (20 + k))))
		if (h[0] as Dictionary).is_empty() != (h[1] as Dictionary).is_empty():
			fark += 1
			if fark < 6:
				print("WWES FARK bos %s -> %s : %s / %s" % [p, q, h[0].get("position"), h[1].get("position")])
			continue
		if (h[0] as Dictionary).is_empty():
			continue
		carpan += 1
		if (h[0]["position"] as Vector3).distance_to(h[1]["position"]) > 0.002:
			fark += 1
			if fark < 6:
				print("WWES FARK yer %s : %s / %s" % [p, h[0]["position"], h[1]["position"]])
		var ks: Array = []
		for k in 2:
			var s: Variant = (son[k].get("_src") as Dictionary).get((son[k].get("body") as StaticBody3D).shape_find_owner(int(h[k]["shape"])))
			ks.append(s[0] if s is Array else s)
		ad_fark += int(ks[0] != ks[1])
	print("WWES isin=60000 carpan=%d fark=%d kaynak_farki=%d %s" % [carpan, fark, ad_fark, "PASS" if fark == 0 else "FAIL"])
	get_tree().quit()


## Dolaşan denetim: rastgele ağ ve örnek gizlenince/açılınca bir iki saniyede bütün şekiller kaynağına uyuyor mu
func _gizle_dene(ww: Node) -> void:
	var src: Dictionary = ww.get("_src")
	var bd: StaticBody3D = ww.get("body")
	var rn := RandomNumberGenerator.new()
	rn.seed = 5
	var dugum: Array = []
	for own: int in src:
		var n: Variant = src[own][0] if src[own] is Array else src[own]
		if not n in dugum:
			dugum.append(n)
	for tur in 5:
		var gizli: Array = []
		if tur in [1, 3]:
			for i in dugum.size() / 5:
				var n: Node3D = dugum[rn.randi() % dugum.size()]
				if n.visible:
					n.visible = false
					gizli.append(n)
		if tur in [2, 3]:
			for i in 400:
				var o: int = src.keys()[rn.randi() % src.size()]
				if src[o] is Array:
					WorldWalk.hide_inst(src[o][0], src[o][1])
		var t := Time.get_ticks_msec()
		var kare := 0
		var us := 0
		while Time.get_ticks_msec() - t < 2500:
			await get_tree().process_frame
			var u := Time.get_ticks_usec()
			ww._process(0.0)
			us += Time.get_ticks_usec() - u
			kare += 1
		var yanlis := 0
		var kapali := 0
		for own: int in src:
			var h: bool = ww._hidden(src[own])
			kapali += int(h)
			yanlis += int(bd.is_shape_owner_disabled(own) != h)
		print("WWES gizle tur=%d kume=%d sekil=%d kapali=%d yanlis=%d %s" % [tur, (ww.get("_kume") as Array).size(), src.size(), kapali, yanlis, "PASS" if yanlis == 0 else "FAIL"])
		for n: Node3D in gizli:
			n.visible = true
	var c := Time.get_ticks_usec()
	for i in 200:
		ww._process(0.04)
	print("WWES denetim 40 ms'lik kare basina us=%.0f" % ((Time.get_ticks_usec() - c) / 200.0))
	for n: Node3D in dugum:
		n.visible = true
	await get_tree().create_timer(2.5).timeout
