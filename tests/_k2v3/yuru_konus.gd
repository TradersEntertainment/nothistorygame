extends Node3D
## K2V3 sınır durumu: konuşurken yürüyüp duran (Stage.approach + replik) ve konuşurken yürümeye başlayan kişi. HUD yok
## (sahne betiği talking'i). Her kare JO satırı (jest_olc biçimi: bilek/omuz kişinin yerel çerçevesinde).
## zaman: 0-1,5 boşta; 1,5 konuşma başlar; 4,0 yürümeye başlar (ileri 1,3 m/s); 7,0 durur (konuşma sürer); 10,0 konuşma
## biter; 11,5 yeniden konuşur; 13,0 konuşurken yürür; 15,0 durur ve susar; 17 son.
var _kisiler: Array = []
var _t := 0.0
var _f: FileAccess

func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v

func _v(v: Vector3) -> String:
	return "%.3f,%.3f,%.3f" % [v.x, v.y, v.z]

func _ready() -> void:
	GameState.autotest = true
	seed(int(_arg("tohum", "1")))
	TranslationServer.set_locale("tr")
	KumOva.kur(self)
	var kam := Camera3D.new()
	add_child(kam)
	kam.position = Vector3(0, 1.6, 8)
	kam.current = true
	var adlar := _arg("modeller", "nihat2,fatih,theodoros").split(",")
	for i in adlar.size():
		var s := Person.new({"coat": Color("6a5a4a")})
		s.set_meta("gderi_model", adlar[i])
		s.set_meta("no_chat", true)
		add_child(s)
		s.position = Vector3(-2.0 + i * 2.0, 0, -3.0)
		_kisiler.append([adlar[i], s])
	_f = FileAccess.open(_arg("cikti", "user://yk.txt"), FileAccess.WRITE)
	var hiz := float(_arg("hiz", "1.3"))
	var dt := 1.0 / 30.0
	while _t < 17.0:
		await get_tree().process_frame
		_t += dt
		var konus := (_t >= 1.5 and _t < 10.0) or (_t >= 11.5 and _t < 15.0)
		var yuru := (_t >= 4.0 and _t < 7.0) or (_t >= 13.0 and _t < 15.0)
		for k: Array in _kisiler:
			var s: Person = k[1]
			s.talking = konus
			if yuru:
				s.position += Vector3(0, 0, hiz * dt)
		_olc()
	_f.close()
	get_tree().quit()

func _olc() -> void:
	for i in _kisiler.size():
		var s: Person = _kisiler[i][1]
		var g = s.get_node_or_null("GDeri")
		if g == null or not g.giyili():
			continue
		var r: Rig = s.rig
		var sk: Skeleton3D = g.skel
		var gx := sk.global_transform
		var ek := ""
		for z: Dictionary in g._zincir:
			if z["tur"] != "kol":
				continue
			var kem: Array = z["kem"]
			for j in 3:
				var p: Vector3 = s.global_transform.affine_inverse() * (gx * sk.get_bone_global_pose(kem[j]).origin)
				ek += " %s_%s=%s" % [z["yan"], ["o", "d", "b"][j], _v(p)]
			var sb := s.global_transform.basis.orthonormalized().inverse()
			var qh := (sb * (gx.basis * sk.get_bone_global_pose(kem[2]).basis).orthonormalized()).get_rotation_quaternion()
			ek += " %s_q=%.4f,%.4f,%.4f,%.4f" % [z["yan"], qh.x, qh.y, qh.z, qh.w]
		_f.store_line("JO t=%.3f p=%d m=%s konus=%d hiz=%.2f w2=%.3f lock=%d jwr=%.3f jwl=%.3f beb=%.2f,%.2f,%.2f,%.2f,%.2f,%.2f%s" % [
			_t, i, _kisiler[i][0], 1 if s.talking else 0, r.speed, g._w2, r.lock, r.jest_agirlik("r"), r.jest_agirlik("l"),
			r.arm_r.rotation.x, r.arm_r.rotation.z, r.elbow_r.rotation.x if r.elbow_r else 0.0,
			r.arm_l.rotation.x, r.arm_l.rotation.z, r.elbow_l.rotation.x if r.elbow_l else 0.0, ek])
