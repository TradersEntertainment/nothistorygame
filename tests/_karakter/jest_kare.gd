extends Node3D
## 0.99.144 tanı: konuşma jesti (Rig.JEST_MODEL) modelde. Kişi konuşur, jest seçimi sabitlenir (jest=<0-4>); kol başına
## ön kol ekseni ile el ekseni arası açı (bükülme: avuç yönünde +, geriye −; sapma: başparmak yönünde +), dinlenmedeki
## aynı açılar ve burulma denetiminin üç açısı basılır. Önden 3/4, iki yandan ve yakın kareler.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/_karakter/jest_kare.tscn --
##   kareler=<dizin> [jest=0] [kim=nihat] [model=<gderi modeli>]

const KISILER := {
	"nihat": [{"coat": Color("6a6a6a"), "pants": Color("4a4a4a"), "hat": "fedora", "face": "nihat", "mustache": true,
		"skin": Color("e0b08a")}, "SPK_NIHAT"],
	"ic_oglani": [{"coat": Color("efe0b8"), "pants": Color("8a1c24"), "hat": "bork", "skin": Color("e6b88a"),
		"hair": Color("2a1e14")}, ""],
	"fatih": [{"coat": Color("2a6a3a"), "hat": "turban"}, "SPK_FATIH"],
	"hikmet": [{"coat": Color("6a5a4a")}, "SPK_HIKMET"],
	"theodoros": [{"coat": Color("4a3a6a")}, "SPK_THEODOROS"],
}

var _kam: Camera3D


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "/tmp/jest_kare")
	DirAccess.make_dir_recursive_absolute(dir)
	_kam = Camera3D.new()
	add_child(_kam)
	var gi := int(_arg("jest", "0"))
	var kisiler: Array = []
	var x := 0.0
	for ad in _arg("kim", "nihat").split(","):
		var k: Array = KISILER[ad]
		var s := Person.new(k[0])
		if k[1] != "":
			s.set_meta("spk", k[1])
		s.set_meta("no_chat", true)
		if _arg("model") != "":
			# Tanı: GDeri modeli zorla (model=biz_kadin2): onarılan bir modeli jestte (bükük dirsek) görmek için
			s.set_meta("gderi_model", _arg("model"))
		add_child(s)
		s.position = Vector3(x, 0, 0)
		kisiler.append([ad, s])
		x += 4.0
	for i in 6:
		await get_tree().process_frame
	for e: Array in kisiler:
		(e[1] as Person).talking = true
	# Jest sabit: Rig'in rastgele seçimi uzun süre ertelenir, değerler JEST_MODEL[gi]'den yazılır (Rig._process'teki gibi)
	for i in 240:
		for e: Array in kisiler:
			var r: Rig = (e[1] as Person).rig
			if r.model_kol:
				var j: Array = Rig.JEST_MODEL[gi]
				if _arg("jv") != "":
					# Tanı: jest değerleri komut satırından (10 sayı, JEST_MODEL sırasıyla)
					j = Array(_arg("jv").split_floats(","))
				r._gesture = Vector4(j[0], r.arm_rest_z + j[1], j[2], -r.arm_rest_z - j[3])
				r._gesture_el = Vector2(j[4], j[5])
				r._gesture_ek = Vector4(j[6], j[7], j[8], j[9])
				r._gesture_t = 100.0
		await get_tree().process_frame
	for e: Array in kisiler:
		var s: Person = e[1]
		var g = s.get_node_or_null("GDeri")
		print("JESTKARE kisi=%s jest=%d model=%s jw_r=%.2f jw_l=%.2f %s" % [e[0], gi, str(g.ad) if g and g.giyili() else "YOK",
			s.rig.jest_agirlik("r"), s.rig.jest_agirlik("l"), _olc(g)])
		if _arg("cikinti") == "1" and g and g.giyili():
			_cikinti(e[0], g)
		var p := s.global_position
		var ileri := s.global_basis.z
		var sag := s.global_basis.x
		var tag := "%s_j%d" % [e[0], gi]
		# Oyundaki yakın karenin açıları (YakinKare: göğüs odağı; "yan" kişinin solundan, "on34")
		var od := YakinKare._odak(s)
		await _cek(dir, tag + "_oyun_yan", od + sag * 1.6 + ileri * 0.4 + Vector3(0, 0.2, 0), od, 38.0)
		await _cek(dir, tag + "_oyun_on34", od + sag * 0.8 + ileri * 1.7 + Vector3(0, 0.3, 0), od, 38.0)
		if _arg("bilek8") != "" and g and g.giyili():
			# Bileğin çevresinde 8 açıdan yakın (pozda): ön kol ekseni çevresinde
			var sk: Skeleton3D = g.skel
			for z: Dictionary in g._zincir:
				if z["tur"] != "kol" or z["yan"] != _arg("bilek8"):
					continue
				var gx := sk.global_transform
				var dw: Vector3 = gx * sk.get_bone_global_pose(z["kem"][1]).origin
				var hw: Vector3 = gx * sk.get_bone_global_pose(z["kem"][2]).origin
				var ax := (hw - dw).normalized()
				var L := hw.distance_to(dw)
				var ust := ax.cross(Vector3.UP).cross(ax).normalized()
				if ust.length() < 0.1:
					ust = ax.cross(Vector3.RIGHT).normalized()
				var hedef := hw - ax * L * 0.05
				for i in 8:
					var d := ust.rotated(ax, TAU * i / 8.0)
					await _cek(dir, "%s_bilek_%d" % [tag, i], hedef + (d - ax * 0.15).normalized() * L * 1.1, hedef, 40.0)
		if _arg("birak") != "":
			# Konuşma biter: jestten dinlenmeye geçiş (jest ağırlığı JEST_SONUS'ta söner, bebeğin kolu yavaşça iner)
			s.talking = false
			var t0 := Time.get_ticks_msec()
			for tb in [0.1, 0.25, 0.4, 0.6, 0.9, 1.4]:
				while Time.get_ticks_msec() - t0 < int(tb * 1000.0):
					await get_tree().process_frame
				print("JESTBIRAK kisi=%s t=%.2f jw=%.2f %s" % [e[0], tb, s.rig.jest_agirlik("r"), _olc(g)])
				await _cek(dir, tag + "_birak%02d" % int(tb * 10.0), od + sag * 0.8 + ileri * 1.7 + Vector3(0, 0.3, 0), od, 38.0)
		if _arg("az") == "1":
			continue
		await _cek(dir, tag + "_on34", p + ileri * 1.5 - sag * 0.7 + Vector3(0, 1.45, 0), p + Vector3(0, 1.1, 0), 38.0)
		await _cek(dir, tag + "_yan_sag", p - sag * 1.6 + ileri * 0.3 + Vector3(0, 1.3, 0), p + Vector3(0, 1.05, 0), 38.0)
		await _cek(dir, tag + "_yan_sol", p + sag * 1.6 + ileri * 0.3 + Vector3(0, 1.3, 0), p + Vector3(0, 1.05, 0), 38.0)
		# Yakın: jest yapan elin yanından (oyundaki yakın karenin "yan" açısı gibi)
		for yan in ["r", "l"]:
			var hw: Vector3 = g.el_konumu(yan) if g and g.giyili() else p + Vector3(0, 1.0, 0)
			var dis := -sag if yan == "r" else sag
			await _cek(dir, tag + "_yakin_" + yan, hw + dis * 0.55 + ileri * 0.15 + Vector3(0, 0.08, 0), hw, 40.0)
	get_tree().quit()


## Bilek bandındaki köşeler: pozda (işlemci üstünde doğrusal karışım derisi) ön kol ekseninden uzaklığın dinlenmedekinden
## artışı en büyük olanlar (dışarı fırlayan manşet); ağırlıkları, dinlenmede eksen boyu yeri ve eksen çevresi açısı
func _cikinti(ad: String, g) -> void:
	var sk: Skeleton3D = g.skel
	for z: Dictionary in g._zincir:
		if z["tur"] != "kol":
			continue
		var kem: Array = z["kem"]
		var d0 := sk.get_bone_global_rest(kem[1]).origin
		var h0 := sk.get_bone_global_rest(kem[2]).origin
		var L := d0.distance_to(h0)
		var f0 := (h0 - d0) / L
		var d1 := sk.get_bone_global_pose(kem[1]).origin
		var h1 := sk.get_bone_global_pose(kem[2]).origin
		var f1 := (h1 - d1).normalized()
		var ref0 := f0.cross(Vector3.UP).normalized()
		var liste: Array = []
		for c in g.model.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi.mesh == null or mi.skin == null or not mi.visible:
				continue
			var skin := mi.skin
			var bb := PackedInt32Array()
			for b in skin.get_bind_count():
				var bi := skin.get_bind_bone(b)
				if bi < 0:
					bi = sk.find_bone(skin.get_bind_name(b))
				bb.append(bi)
			for si in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(si)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				if not (arr[Mesh.ARRAY_BONES] is PackedInt32Array):
					continue
				var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
				var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
				var bpv := bo.size() / maxi(v.size(), 1)
				if bpv == 0:
					continue
				for k in v.size():
					var p0 := Vector3.ZERO
					var p1 := Vector3.ZERO
					var ag := ""
					for j in bpv:
						var w := we[k * bpv + j]
						if w <= 0.0:
							continue
						var bi := bb[bo[k * bpv + j]]
						if bi < 0:
							continue
						var bp := skin.get_bind_pose(bo[k * bpv + j])
						p0 += (sk.get_bone_global_rest(bi) * (bp * v[k])) * w
						p1 += (sk.get_bone_global_pose(bi) * (bp * v[k])) * w
						ag += "%s:%.2f " % [sk.get_bone_name(bi).substr(2), w]
					var t := (p0 - h0).dot(f0) / L
					if t < -0.3 or t > 0.3:
						continue
					var r0v := (p0 - h0) - f0 * (p0 - h0).dot(f0)
					var r0 := r0v.length() / L
					if r0 > 0.45:
						continue
					var r1 := ((p1 - h1) - f1 * (p1 - h1).dot(f1)).length() / L
					var aci := rad_to_deg(ref0.signed_angle_to(r0v, f0)) if r0v.length() > 1e-6 else 0.0
					liste.append([r1 - r0, t, r0, aci, ag, (p1 - h1).dot(f1) / L])
		liste.sort_custom(func(a, b): return a[0] > b[0])
		for i in mini(12, liste.size()):
			var e: Array = liste[i]
			print("CIKINTI kisi=%s yan=%s artis=%.3f t=%.2f->%.2f r0=%.3f aci=%.0f %s" % [ad, z["yan"], e[0], e[1], e[5], e[2], e[3], e[4]])


## Kol başına: ön kol (dirsek→bilek) ile el (bilek→orta parmak kökü) arası açılar; avuç normali işaret–serçe kökünden
func _olc(g) -> String:
	if g == null or not g.giyili():
		return "-"
	var out := ""
	var sk: Skeleton3D = g.skel
	var eller: Array = []
	for z: Dictionary in g._zincir:
		if z["tur"] != "kol":
			continue
		var kem: Array = z["kem"]
		var y := sk.get_bone_name(kem[2]).substr(0, 2)
		var poz := _aci(sk, kem, y, false)
		var dn := _aci(sk, kem, y, true)
		var u2 := sk.find_bone(y + "UpperarmTwist02")
		var f1 := sk.find_bone(y + "ForearmTwist01")
		var f2 := sk.find_bone(y + "ForearmTwist02")
		var o0 := sk.get_bone_global_pose(kem[0]).origin
		var o1 := sk.get_bone_global_pose(kem[1]).origin
		var o2 := sk.get_bone_global_pose(kem[2]).origin
		out += " dirsek_aci=%.0f" % rad_to_deg((o1 - o0).angle_to(o2 - o1))
		var kvb: Dictionary = z.get("kv_b", {})
		if not kvb.is_empty():
			out += " rahat_yan=%s" % str(g.Kavrama.rahat_yan(sk, kvb, sk.global_transform.basis.get_scale().x))
		# Avuç yönü (dünya): yukarı, kişinin önüne, gövdeye doğru (yatay) bileşenleri; doğal sarkan elde avuç uyluğa bakar
		var nvw := _avuc(sk, kem, y)
		if nvw != Vector3.ZERO:
			var kisi: Node3D = g.get_parent()
			var hw := sk.global_transform * o2
			var ic := kisi.global_position - hw
			ic.y = 0.0
			out += " avuc yuk=%.2f on=%.2f ic=%.2f" % [nvw.y, nvw.dot(kisi.global_basis.z), nvw.dot(ic.normalized())]
		# Elin gövdeye göre yeri: yan = avuç ortasının orta çizgiden uzaklığı / omuz yarı genişliği (1'den büyükse el omuz
		# hizasının dışında), on = omuzun önüne (m), boy = omuza göre (m, eksi aşağı)
		var mi := sk.find_bone(y + "Middle1")
		if mi >= 0:
			var kisi2: Node3D = g.get_parent()
			var gx := sk.global_transform
			var bx := kisi2.global_basis.x.normalized()
			var bz := kisi2.global_basis.z.normalized()
			var ow: Vector3 = gx * o0
			var ew: Vector3 = (gx * o2 + gx * sk.get_bone_global_pose(mi).origin) * 0.5
			var ort := kisi2.global_position
			var oyari := absf((ow - ort).dot(bx))
			eller.append(ew)
			out += " el yan=%.2f on=%.2f boy=%.2f" % [absf((ew - ort).dot(bx)) / maxf(oyari, 0.01), (ew - ow).dot(bz), ew.y - ow.y]
		out += " | yan=%s kem=%s bukulme=%.0f sapma=%.0f (dinlenme %.0f/%.0f) burulma omuz=%.0f dirsek=%.0f bilek=%.0f onkol_yer=%.0f" % [
			z["yan"], y, poz.x, poz.y, dn.x, dn.y, rad_to_deg(g._burulma(kem[0])),
			rad_to_deg(g._burulma(f1, u2)) if f1 >= 0 and u2 >= 0 else 0.0,
			rad_to_deg(g._burulma(kem[2], f2)) if f2 >= 0 else 0.0, rad_to_deg(g._burulma(kem[1], kem[0]))]
	# İki avuç ortasının arası (m; iki elli jestte eller birbirine girmesin)
	if eller.size() == 2:
		out += " | elel=%.2f" % (eller[0] as Vector3).distance_to(eller[1])
	return out


## Avuç normali (dünya, birim; başparmak kökünün öne çıktığı yön avuç içi): yoksa sıfır
func _avuc(sk: Skeleton3D, kem: Array, y: String) -> Vector3:
	var mi := sk.find_bone(y + "Middle1")
	var ii := sk.find_bone(y + "Index1")
	var pi := sk.find_bone(y + "Pinky1")
	var ti := sk.find_bone(y + "Thumb1")
	if mi < 0 or ii < 0 or pi < 0 or ti < 0:
		return Vector3.ZERO
	var bil := sk.get_bone_global_pose(kem[2]).origin
	var h := (sk.get_bone_global_pose(mi).origin - bil).normalized()
	var yanv := (sk.get_bone_global_pose(ii).origin - sk.get_bone_global_pose(pi).origin).normalized()
	var nv := h.cross(yanv).normalized()
	if (sk.get_bone_global_pose(ti).origin - bil).dot(nv) < 0.0:
		nv = -nv
	return (sk.global_transform.basis * nv).normalized()


## x: bükülme (avuç yönüne +), y: sapma (başparmak yönüne +); derece
func _aci(sk: Skeleton3D, kem: Array, y: String, dinlenme: bool) -> Vector2:
	var gp := func(i: int) -> Vector3:
		return (sk.get_bone_global_rest(i) if dinlenme else sk.get_bone_global_pose(i)).origin
	var mi := sk.find_bone(y + "Middle1")
	var ii := sk.find_bone(y + "Index1")
	var pi := sk.find_bone(y + "Pinky1")
	var ti := sk.find_bone(y + "Thumb1")
	if mi < 0 or ii < 0 or pi < 0:
		return Vector2(NAN, NAN)
	var dir: Vector3 = gp.call(kem[1])
	var bil: Vector3 = gp.call(kem[2])
	var f := (bil - dir).normalized()
	var h := ((gp.call(mi) as Vector3) - bil).normalized()
	var yanv := ((gp.call(ii) as Vector3) - (gp.call(pi) as Vector3)).normalized()   # serçeden işarete (başparmak tarafı)
	# Avuç normali: el ekseni ile yan eksenin çarpımı, başparmak kökünün tarafına göre değil, avuç içine doğru seçilir:
	# başparmak avuç içine doğru öndedir
	var nv := h.cross(yanv).normalized()
	if ti >= 0 and ((gp.call(ti) as Vector3) - bil).dot(nv) < 0.0:
		nv = -nv
	# Ön kol ekseninin el çerçevesindeki bileşenleri: el ön koldan avuç yönüne a kadar bükülünce f·n = −sin a, f·h = cos a
	var fh := f.dot(h)
	return Vector2(rad_to_deg(atan2(-f.dot(nv), fh)), rad_to_deg(atan2(-f.dot(yanv), fh)))


func _cek(dir: String, ad: String, goz: Vector3, hedef: Vector3, fov: float) -> void:
	_kam.fov = fov
	_kam.global_position = goz
	_kam.look_at(hedef, Vector3.UP)
	_kam.current = true
	for i in 3:
		await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(ad + ".png"))
