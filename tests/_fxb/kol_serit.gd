extends Node3D
## W19 FX-B: yürüyen/koşan kişinin kol şeridi (stüdyo). Kum ovada modelli kişi faz faz yürür/koşar; seçilen fazlarda 15 fps'te
## 12 ardışık kare üç açıdan (on34: önden 3/4 yakın, yan: yandan, tam34: önden 3/4 tam boy) ve her karede kol ölçüsü (CSV,
## kol_dinamik sütunları). Şerit montajı: /root/is/w18/arac/serit.py <kare>
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x900 --fixed-fps 60 res://tests/_fxb/kol_serit.tscn --
##   model=a,b kare=<dizin> [etiket=x] [cek=yuru,kos] [bas=1.0] [acilar=on34,yan,tam34] [fazlar=ad:sure:v:konus[:tut];...]
##   v "a>b": faz boyunca a'dan b'ye. cek fazının başından bas sn sonra 12 kare (4 karede bir).
var FAZ := [["dur", 1.0, "0", false], ["bas", 1.2, "0>1.25", false], ["yuru", 2.5, "1.25", false], ["yuru16", 2.0, "1.6", false],
	["kos", 2.5, "3.5", false], ["yavas", 1.5, "3.5>0", false], ["dur2", 1.0, "0", false]]

var _etiket := "x"
var _kare := ""
var _cek := ["yuru", "kos"]
var _bas := 1.0
var _acilar := ["on34", "yan", "tam34"]
var _vp := {}
var _kam := {}


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var modeller: Array = ["biz_erkek4"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("model="):
			modeller = Array(a.substr(6).split(","))
		elif a.begins_with("etiket="):
			_etiket = a.substr(7)
		elif a.begins_with("kare="):
			_kare = a.substr(5)
		elif a.begins_with("cek="):
			_cek = Array(a.substr(4).split(","))
		elif a.begins_with("bas="):
			_bas = float(a.substr(4))
		elif a.begins_with("acilar="):
			_acilar = Array(a.substr(7).split(","))
		elif a.begins_with("fazlar="):
			FAZ = []
			for f in a.substr(7).split(";"):
				var q := f.split(":")
				FAZ.append([q[0], float(q[1]), q[2], q[3] == "1", q.size() > 4 and q[4] == "1"])
	DirAccess.make_dir_recursive_absolute(_kare)
	var ana := Camera3D.new()
	add_child(ana)
	ana.current = true
	# Ana pencere 3B çizmez (yazılım çiziciyle her kare 1600x900 çok yavaş); yalnız çekim karesinde alt görünümler
	get_viewport().disable_3d = true
	for aci: String in _acilar:
		var vp := SubViewport.new()
		vp.size = Vector2i(640, 480)
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(vp)
		var k := Camera3D.new()
		k.fov = 40.0 if aci != "tam34" else 38.0
		vp.add_child(k)
		k.current = true
		_vp[aci] = vp
		_kam[aci] = k
	var sira := 0
	for m in modeller:
		var p := Person.new({"coat": Color("6a4a2a")})
		p.set_meta("gderi_model", m)
		p.set_meta("no_chat", true)
		add_child(p)
		p.position = Vector3(-20.0, 0, -30.0 + sira * 6.0)
		p.rotation.y = PI / 2.0
		sira += 1
		await _olc(p, str(m), ana)
		p.queue_free()
		await get_tree().process_frame
	print("KOLSERIT BITTI")
	get_tree().quit(0)


func _b(sk: Skeleton3D, n: String) -> Vector3:
	return sk.get_bone_global_pose(sk.find_bone(n)).origin


func _v(fz: Array, u: float) -> float:
	var s := str(fz[2])
	if ">" in s:
		var ab := s.split(">")
		return lerpf(float(ab[0]), float(ab[1]), clampf(u, 0.0, 1.0))
	return float(s)


func _kameralar(p: Person) -> void:
	var f := p.global_basis.z.normalized()
	var r := p.global_basis.x.normalized()
	var o := p.global_position
	for aci: String in _kam:
		var k: Camera3D = _kam[aci]
		match aci:
			"on34":
				k.global_position = o + f * 1.9 + r * 1.1 + Vector3.UP * 1.55
				k.look_at(o + Vector3.UP * 1.12)
			"yan":
				k.global_position = o + r * 2.4 + f * 0.2 + Vector3.UP * 1.3
				k.look_at(o + Vector3.UP * 1.05 + f * 0.2)
			"tam34":
				k.global_position = o + f * 3.4 + r * 2.0 + Vector3.UP * 1.35
				k.look_at(o + Vector3.UP * 0.88)
			"arka":
				k.global_position = o - f * 2.6 + r * 0.6 + Vector3.UP * 1.5
				k.look_at(o + Vector3.UP * 1.05)


func _olc(p: Person, ad: String, ana: Camera3D) -> void:
	for i in 40:
		await get_tree().process_frame
	var g = p.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		print("KOLSERIT %s model yok" % ad)
		return
	var sk: Skeleton3D = g.skel
	var fr := (sk.get_bone_global_rest(sk.find_bone("R_ToeBase")).origin - sk.get_bone_global_rest(sk.find_bone("R_Foot")).origin)
	fr.y = 0.0
	fr = fr.normalized()
	var boy := sk.get_bone_global_rest(sk.find_bone("Head")).origin.y
	var f := FileAccess.open("%s/%s_%s.csv" % [_kare, _etiket, ad], FileAccess.WRITE)
	f.store_line("t,faz,v,anim,hiz,w2,Lflex,Rflex,Labd,Rabd,Lel,Rel,Lhx,Lhy,Lhz,Rhx,Rhy,Rhz,Lth,Rth,yuruyor,fazhiz,jl,jr,hipx,hipz,cal")
	var dt := 1.0 / 60.0
	var t := 0.0
	for fz: Array in FAZ:
		var bas := t
		var fk := 0
		var kd := ""
		var kmeta: Array = []
		if str(fz[0]) in _cek:
			kd = _kare.path_join("kare/fxb_%s_%s_%s" % [_etiket, ad, fz[0]])
			DirAccess.make_dir_recursive_absolute(kd)
		var son := t + float(fz[1])
		p.talking = bool(fz[3])
		if fz.size() > 4 and fz[4] and p.rig._held == null:
			var es := Node3D.new()
			p.rig.hold_item(es, false, false)
		elif not (fz.size() > 4 and fz[4]) and p.rig._held != null:
			p.rig.release_item()
		while t < son:
			p.position.x += _v(fz, (t - bas) / float(fz[1])) * dt
			_kameralar(p)
			ana.global_position = p.global_position + Vector3(0, 1.5, 4.0)
			ana.look_at(p.global_position + Vector3(0, 1.0, 0))
			var cekim := kd != "" and t + dt - bas >= _bas and kmeta.size() < 12 and (fk + 1) % 4 == 0
			if cekim:
				for aci: String in _vp:
					(_vp[aci] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
			await get_tree().process_frame
			t += dt
			fk += 1
			if cekim:
				await RenderingServer.frame_post_draw
				var kk := kmeta.size()
				for aci: String in _vp:
					(_vp[aci] as SubViewport).get_texture().get_image().save_jpg(kd.path_join("%s_%02d.jpg" % [aci, kk]), 0.9)
				kmeta.append({"k": kk, "t": snappedf(t - bas - _bas, 0.001), "ft": snappedf(t, 0.001), "v": snappedf(p.rig.speed, 0.01),
					"w2": snappedf(g._w2, 0.01), "anim": g._anim, "cal": g.ap.current_animation, "ts": snappedf(g.ap.speed_scale, 0.01),
					"jl": snappedf(p.rig.jest_agirlik("l"), 0.01), "jr": snappedf(p.rig.jest_agirlik("r"), 0.01), "seyrek": g._seyrek})
			var hip := _b(sk, "Hip")
			var up := (_b(sk, "NeckTwist01") - hip).normalized()
			var lat := _b(sk, "R_Upperarm") - _b(sk, "L_Upperarm")
			lat = (lat - up * lat.dot(up)).normalized()
			var fwd := up.cross(lat)
			if fwd.dot(fr) < 0.0:
				fwd = -fwd
			var satir := "%.3f,%s,%.3f,%s,%.3f,%.3f" % [t, fz[0], p.rig.speed, g._anim, g.ap.speed_scale, g._w2]
			var fl := []
			var ab := []
			var el := []
			var hs := []
			var th := []
			for y in ["L", "R"]:
				var dis := -lat if y == "L" else lat
				var sh := _b(sk, y + "_Upperarm")
				var e := _b(sk, y + "_Forearm")
				var w := _b(sk, y + "_Hand")
				var u := (e - sh).normalized()
				var fa := (w - e).normalized()
				fl.append(rad_to_deg(atan2(u.dot(fwd), u.dot(-up))))
				ab.append(rad_to_deg(atan2(u.dot(dis), u.dot(-up))))
				el.append(rad_to_deg(acos(clampf(u.dot(fa), -1.0, 1.0))))
				var rel := w - hip
				hs.append(Vector3(rel.dot(fwd), rel.dot(up), rel.dot(dis)) / boy)
				var tu := (_b(sk, y + "_Calf") - _b(sk, y + "_Thigh")).normalized()
				th.append(rad_to_deg(atan2(tu.dot(fwd), tu.dot(-up))))
			satir += ",%.1f,%.1f,%.1f,%.1f,%.1f,%.1f" % [fl[0], fl[1], ab[0], ab[1], el[0], el[1]]
			satir += ",%.4f,%.4f,%.4f,%.4f,%.4f,%.4f" % [hs[0].x, hs[0].y, hs[0].z, hs[1].x, hs[1].y, hs[1].z]
			satir += ",%.1f,%.1f,%d,%.2f,%.2f,%.2f" % [th[0], th[1], 1 if p.rig.yuruyor else 0, p.rig.faz_hiz, p.rig.jest_agirlik("l"), p.rig.jest_agirlik("r")]
			var olc := boy * sk.global_transform.basis.get_scale().y
			var hw: Vector3 = (sk.global_transform * hip) - p.global_position
			satir += ",%.4f,%.4f,%s" % [hw.x / olc, hw.z / olc, g.ap.current_animation]
			f.store_line(satir)
		if kd != "":
			var mf := FileAccess.open(kd.path_join("meta.json"), FileAccess.WRITE)
			mf.store_string(JSON.stringify({"bolum": "fxb_" + _etiket, "kisi": ad, "model": ad, "an": str(fz[0]), "acilar": _acilar,
				"fps": 15.0, "zaman": "sabit", "not": "kol_serit studyo v=%s" % str(fz[2]), "kareler": kmeta}))
			mf.close()
	f.close()
	print("KOLSERIT %s yazildi" % ad)
