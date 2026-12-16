extends Node3D
## W19Y (w18 b/bv kol_dinamik'ten): oyun içi (GDeri son pozu) yürürken/koşarken kol ölçüsü. Kare başına CSV:
## <cikti>/<etiket>_<model>.csv ; özet: python3 -B tools/w19y/kd_ozet.py <csv...>
## godot --headless --fixed-fps 60 --path . res://tests/_w19y/kol_dinamik.tscn -- model=a,b etiket=x [cikti=dizin]
##   [fazlar=ad:sure:v:konus[:armed[:tut]];...]   v "a>b": faz boyunca a'dan b'ye doğrusal (koşudan yavaşlayarak duruş)
##   [kare=<dizin> kfaz=yuru[,yuru16...] kn=12 kadim=6 bolum=test]  yandan hareket şeridi karesi (xvfb + opengl3 ister; ölçüyü değiştirmez):
##   kfaz fazının ilk saniyesinden sonra kadim karede bir, kn kare -> <dizin>/kare/<bolum>_<model>_<kfaz>/yan_NN.jpg + meta.json,
##   montaj: /root/is/w18/arac/serit.py <dizin>. Fatih'in yürüdüğü oyun sahnesi yok (43o'da yerinde durur), şeridi buradan.
var FAZ := [["dur", 1.0, "0", false], ["yuru", 3.0, "1.25", false], ["yuru_konus", 1.5, "1.25", true], ["yuru2", 1.5, "1.25", false],
	["yuru16", 2.0, "1.6", false], ["kos", 2.0, "3.5", false], ["kos_konus", 1.5, "3.5", true], ["dur2", 1.0, "0", false]]

var _etiket := "x"
var _cikti := "user://kol_dinamik"
var _kare := ""
var _kfaz := "yuru"
var _kn := 12
var _kadim := 6
var _bolum := "test"


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var modeller: Array = ["biz_erkek4", "asker_yeniceri", "nihat2", "fatih"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("model="):
			modeller = Array(a.substr(6).split(","))
		elif a.begins_with("etiket="):
			_etiket = a.substr(7)
		elif a.begins_with("cikti="):
			_cikti = a.substr(6)
		elif a.begins_with("kare="):
			_kare = a.substr(5)
		elif a.begins_with("kfaz="):
			_kfaz = a.substr(5)
		elif a.begins_with("kn="):
			_kn = int(a.substr(3))
		elif a.begins_with("kadim="):
			_kadim = maxi(int(a.substr(6)), 1)
		elif a.begins_with("bolum="):
			_bolum = a.substr(6)
		elif a.begins_with("fazlar="):
			FAZ = []
			for f in a.substr(7).split(";"):
				var q := f.split(":")
				FAZ.append([q[0], float(q[1]), q[2], q[3] == "1", q.size() > 4 and q[4] == "1", q.size() > 5 and q[5] == "1"])
	DirAccess.make_dir_recursive_absolute(_cikti)
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	var sira := 0
	for m in modeller:
		var p := Person.new({"coat": Color("6a4a2a")})
		p.set_meta("gderi_model", m)
		p.set_meta("no_chat", true)
		add_child(p)
		p.position = Vector3(-20.0, 0, -30.0 + sira * 4.0)
		p.rotation.y = PI / 2.0
		sira += 1
		await _olc(p, str(m), kam)
		p.queue_free()
		await get_tree().process_frame
	print("KOLDYN BITTI")
	get_tree().quit(0)


func _b(sk: Skeleton3D, n: String) -> Vector3:
	return sk.get_bone_global_pose(sk.find_bone(n)).origin


func _v(fz: Array, u: float) -> float:
	var s := str(fz[2])
	if ">" in s:
		var ab := s.split(">")
		return lerpf(float(ab[0]), float(ab[1]), clampf(u, 0.0, 1.0))
	return float(s)


func _olc(p: Person, ad: String, kam: Camera3D) -> void:
	for i in 40:
		await get_tree().process_frame
	var g = p.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		print("KOLDYN %s model yok" % ad)
		return
	var sk: Skeleton3D = g.skel
	var fr := (sk.get_bone_global_rest(sk.find_bone("R_ToeBase")).origin - sk.get_bone_global_rest(sk.find_bone("R_Foot")).origin)
	fr.y = 0.0
	fr = fr.normalized()
	var boy := sk.get_bone_global_rest(sk.find_bone("Head")).origin.y
	var f := FileAccess.open("%s/%s_%s.csv" % [_cikti, _etiket, ad], FileAccess.WRITE)
	f.store_line("t,faz,v,anim,hiz,w2,Lflex,Rflex,Labd,Rabd,Lel,Rel,Lhx,Lhy,Lhz,Rhx,Rhy,Rhz,Lth,Rth,yuruyor,fazhiz,jl,jr,hipx,hipz,cal")
	var dt := 1.0 / 60.0
	var t := 0.0
	var kfazlar := Array(_kfaz.split(",")) if _kare != "" else []
	var kmeta := {}
	if _kare != "":
		kam.fov = 32.0
	for fz: Array in FAZ:
		var bas := t
		var fk := 0
		var kd := ""
		if str(fz[0]) in kfazlar:
			kd = _kare.path_join("kare/%s_%s_%s" % [_bolum, ad, fz[0]])
			DirAccess.make_dir_recursive_absolute(kd)
			kmeta[kd] = []
		var son := t + float(fz[1])
		p.talking = bool(fz[3])
		if fz.size() > 4 and fz[4]:
			p.set_meta("armed", true)
		elif p.has_meta("armed"):
			p.remove_meta("armed")
		if fz.size() > 5 and fz[5] and p.rig._held == null:
			var es := Node3D.new()
			p.rig.hold_item(es, false, false)
		elif not (fz.size() > 5 and fz[5]) and p.rig._held != null:
			p.rig.release_item()
		while t < son:
			p.position.x += _v(fz, (t - bas) / float(fz[1])) * dt
			kam.global_position = p.global_position + Vector3(0, 1.5, 4.0)
			kam.look_at(p.global_position + Vector3(0, 1.0 if _kare != "" else 1.2, 0))
			await get_tree().process_frame
			t += dt
			fk += 1
			var ksay: int = kmeta[kd].size() if kd != "" else 0
			if kd != "" and t - bas > 1.0 and ksay < _kn and fk % _kadim == 0:
				get_viewport().get_texture().get_image().save_jpg(kd.path_join("yan_%02d.jpg" % ksay), 0.9)
				kmeta[kd].append({"k": ksay, "t": snappedf(t - bas, 0.001), "ft": snappedf(t, 0.001), "v": snappedf(p.rig.speed, 0.01),
					"w2": snappedf(g._w2, 0.01), "anim": g._anim, "cal": g.ap.current_animation, "ts": snappedf(g.ap.speed_scale, 0.01)})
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
			# Hip'in kişiye göre dünya yeri (boy birimi): kök kayması gövdenin kişiden kayıp dönmesi olarak görünür
			var olc := boy * sk.global_transform.basis.get_scale().y
			var hw: Vector3 = (sk.global_transform * hip) - p.global_position
			satir += ",%.4f,%.4f,%s" % [hw.x / olc, hw.z / olc, g.ap.current_animation]
			f.store_line(satir)
	f.close()
	for kd: String in kmeta:
		var mf := FileAccess.open(kd.path_join("meta.json"), FileAccess.WRITE)
		mf.store_string(JSON.stringify({"bolum": _bolum, "kisi": ad, "model": ad, "an": kd.get_file().trim_prefix("%s_%s_" % [_bolum, ad]),
			"acilar": ["yan"], "fps": 60.0 / _kadim, "zaman": "sabit", "not": "kol_dinamik test sahnesi", "kareler": kmeta[kd]}))
		mf.close()
	print("KOLDYN %s yazildi" % ad)
