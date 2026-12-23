extends Node3D
## GOZ_K43_KOL5: merdivene tırmanan modelin eli gerçekten basamakta mı, tabanı basamağa basıyor mu.
## is=<model>[+hucum|ladder],...  mps=1.1  sn=4  [cik=<dizin> ad=<etiket> n=8 aci=150,60 uzak=2.6]: çizimliyse kareler
## Satır: TIRMAN <model> <tür> tutan=<tutması gereken karelerin %'si gerçekten kavradı> el=<ort>/<en çok cm: görünen avuç–basamak>
##   bos=<elin basamaksız geçtiği karelerin %'si> taban=<ort>/<en çok cm: basan tabanın basamağa dik uzaklığı>
const CLIMB := preload("res://scripts/npc/climb_anim.gd")
const KARE := 480

func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	seed(7)
	var cik := _arg("cik")
	if cik != "":
		KumOva.kur(self)
	var kam := Camera3D.new()
	add_child(kam)
	kam.fov = 36.0
	kam.position = Vector3(0, 2, 5)
	kam.current = true
	for is_ in _arg("is").split(",", false):
		var b := is_.split("+")
		await _kos(b[0], b[1] if b.size() > 1 else "hucum", kam, cik)
	get_tree().quit()


func _kos(kisi: String, tur: String, kam: Camera3D, cik: String) -> void:
	var boy := 14.0
	var egim := deg_to_rad(15.0)
	var l: Node3D
	if tur == "ladder":
		l = Ladder.new(boy, 15.0)
		add_child(l)
	else:
		l = Node3D.new()
		add_child(l)
		l.basis = Basis(Vector3.RIGHT, -egim)
		Ladder.agac(l, boy, Color("8a6440"), 0.68, 0.45, 0.06)
	var p := Person.new({"coat": Color("6a5a4a"), "hat": "helm", "beard": true})
	p.set_meta("gderi_model", kisi)
	p.set_meta("no_talk", true)
	p.set_meta("no_chat", true)
	p.set_meta("climber", true)
	add_child(p)
	for i in 4:
		await get_tree().process_frame
	var ca: Node = CLIMB.attach(p, l if tur == "ladder" else null, 0.0, "tirman")
	if tur != "ladder":
		ca.set_line(l.global_position, l.global_position + l.global_basis.y * boy, l.global_basis.z, 0.3, 0.45, 0.68)
	ca.set_at(1.0)
	var bas: float = ca.at_m()
	var mps := float(_arg("mps", "1.1"))
	var top: float = ca._rung_u(ca.max_step()) + ca._root_off
	var t := 0.0
	var tut := 0
	var kav := 0
	var bos := 0
	var top_kare := 0
	var el_t := 0.0
	var el_en := 0.0
	var ay_n := 0
	var ay_t := 0.0
	var ay_en := 0.0
	var g: Node = p.get_node("GDeri")
	var son := int(float(_arg("sn", "4")) * 60.0)
	var n := int(_arg("n", "8"))
	var acilar := _arg("aci", "150,60").split(",")
	var atl: Array[Image] = []
	for a in acilar:
		atl.append(Image.create(KARE * 4, KARE * ceili(n / 4.0), false, Image.FORMAT_RGB8))
	var kare := 0
	get_viewport().disable_3d = true
	for i in son + 40:
		t += 1.0 / 60.0
		if tur == "ladder":
			ca.go_to(bas + mps * t, mps)
		else:
			ca.follow_frac((bas + mps * t - ca.rung0 - ca._root_off) / ca.gap / ca.max_step(), true)
		await get_tree().process_frame
		if i < 40:
			continue
		g.skel.force_update_all_bone_transforms()
		var gx: Transform3D = g.skel.global_transform
		var ad := int(floorf(ca.s))
		var ev: float = ca.s - ad
		for z: Dictionary in g._zincir:
			var sag: bool = z["yan"] == "r"      # Rig'in sağı
			var pair := 0 if (z["tur"] == "kol") == sag else 1
			if z["tur"] == "kol":
				var lm: Vector2 = ca._limb(pair, ad, ev)
				var olc: float = gx.basis.get_scale().x
				var hb: Transform3D = gx * (g.skel.get_bone_global_pose(z["kem"][2]) as Transform3D)
				var m1: Vector3 = (gx * (g.skel.get_bone_global_pose(g.skel.find_bone((g.skel.get_bone_name(z["kem"][2]) as String).left(2) + "Middle1")) as Transform3D)).origin
				var avuc := hb.origin.lerp(m1, 0.85)
				var d: float = ca._rung_dist(avuc)
				top_kare += 1
				if lm.y <= 0.0 or lm.y >= 1.0:
					tut += 1
					if z.get("tutun", false):
						kav += 1
					el_t += d
					el_en = maxf(el_en, d)
				elif d > 0.12:
					bos += 1
			else:
				var fq: float = ca._foot_q(pair, ad, ev)
				if fq <= 0.0 or fq >= 1.0:
					# Taban ayak bileğinden aşağıda; basamağın üstüne uzaklığı (merdiven boyunca ve önü birlikte)
					var fb: Transform3D = gx * (g.skel.get_bone_global_pose(z["kem"][2]) as Transform3D)
					var tb: float = g.ayak_taban(z["kem"][2]) * gx.basis.get_scale().x
					var ta: Vector3 = fb.origin - ca._u * tb
					var q: Vector3 = ta - ca._o
					var k := roundf((q.dot(ca._u) - ca.rung0) / ca.gap)
					var du: float = absf(q.dot(ca._u) - ca._rung_u(k) - 0.03)
					var df: float = q.dot(ca._f)      # bilek merdivenin önünde: taban 0..0,2 içinde basamağı örter
					var d2 := du + maxf(0.0, df - 0.16) + maxf(0.0, -0.02 - df)
					ay_n += 1
					ay_t += d2
					ay_en = maxf(ay_en, d2)
		if cik != "" and (i - 40) % maxi(1, son / n) == 0 and kare < n:
			get_viewport().disable_3d = false
			get_tree().paused = true
			for a in acilar.size():
				var y := deg_to_rad(float(acilar[a]))
				var c: Vector3 = p.global_position + ca._u * 1.05
				kam.global_position = c + (l.global_basis.z * cos(y) + l.global_basis.x * sin(y)) * float(_arg("uzak", "2.6")) + Vector3(0, 0.3, 0)
				kam.look_at(c)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				im.resize(KARE, KARE, Image.INTERPOLATE_LANCZOS)
				atl[a].blit_rect(im, Rect2i(0, 0, KARE, KARE), Vector2i(kare % 4, kare / 4) * KARE)
			kare += 1
			get_tree().paused = false
			get_viewport().disable_3d = true
	print("TIRMAN %s %s tutan=%%%.0f el=%.1f/%.1f bos=%%%.0f taban=%.1f/%.1f adim/sn=%.2f" % [kisi, tur, 100.0 * kav / maxi(1, tut), 100.0 * el_t / maxi(1, tut), el_en * 100.0,
			100.0 * bos / maxi(1, top_kare), 100.0 * ay_t / maxi(1, ay_n), ay_en * 100.0, mps / ca.gap])
	if cik != "":
		for a in acilar.size():
			atl[a].save_jpg(cik.path_join("%s_%s_%s_%s.jpg" % [_arg("ad", "tir"), kisi, tur, acilar[a]]), 0.88)
	p.queue_free()
	l.queue_free()
	await get_tree().process_frame
