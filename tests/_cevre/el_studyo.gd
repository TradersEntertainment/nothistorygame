extends Node3D
## EL VE YAKA STÜDYOSU: kadro kişileri istenen duruşta, her satır bir kişi/duruş, her sütun bir kadraj; istenirse derisi (iskelet pozu
## uygulanmış köşeler) dökülür, arac/kadro/el_ic_ice.py iç içe geçmeyi ölçer.
##   bash C:/oyun/arac/sahne_kare.sh el el_studyo.tscn --kim=tolga2,nihat2 --poz=iki --gor=on,el,el2,boyun --out=<jpg> [--dok=<klasör>] [--kare=560]
## poz: bos | iki | sag | gog | tur<N> (GDeri.EL_TUR) | jest<N> (konuşurken hep o jest) | yan (SERT boş el) | is_<etkinlik>
## gor: on, yakin, el, el2, el3, ust, boyun, boyun2, boyun3, ense, arka, yanl, yanr, agizl, agizr (yen ağzı), coz (dirsek)
var kim: Array = ["tolga2", "nihat2"]
var poz: Array = ["iki"]
var gor: Array = ["on", "el", "el2", "boyun"]
var out := "C:/oyun/kare/gece28/TOLGA/el.jpg"
var dok := ""
var boy := 560
var bekle := 40


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kim="): kim = Array(a.substr(6).split(","))
		elif a.begins_with("--poz="): poz = Array(a.substr(6).split(","))
		elif a.begins_with("--gor="): gor = Array(a.substr(6).split(","))
		elif a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--dok="): dok = a.substr(6)
		elif a.begins_with("--kare="): boy = int(a.substr(7))
		elif a.begins_with("--bekle="): bekle = int(a.substr(8))
	if kim == ["hepsi"]:
		kim = preload("res://scripts/npc/g_deri_durus_veri.gd").M.keys()
	GameState.autotest = true
	seed(11)
	var gorunur := DisplayServer.get_name() != "headless"
	if gorunur:
		KumOva.kur(self)
	var cam := Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	cam.look_at_from_position(Vector3(0, 1.4, 3.2), Vector3(0, 1.1, 0))
	var satir: Array = []
	if dok != "":
		DirAccess.make_dir_recursive_absolute(dok)
	for ad: String in kim:
		for pz: String in poz:
			seed(11)
			var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "seed": 3})
			p.set_meta("gderi_model", ad)
			p.set_meta("no_chat", true)
			if pz == "iki" or pz == "sag":
				p.set_meta("eller_onde", pz)
			elif pz.begins_with("tur"):
				p.set_meta("el_tur", int(pz.substr(3)))
			add_child(p)
			if pz == "gog":
				p.set_activity("arms_folded")
			elif pz.begins_with("is_"):
				p.set_activity(pz.substr(3))
			await _bekle(bekle)
			if pz.begins_with("jest"):
				Rig.KonusGovde.JEST_ZORLA = int(pz.substr(4))
				p.talking = true
				await _bekle(60)
			var sk := p.find_children("*", "Skeleton3D", true, false)
			if sk.is_empty():
				print("ELSTUDYO model yok ", ad)
				p.queue_free()
				await _bekle(2)
				continue
			if gorunur:
				await RenderingServer.frame_post_draw
			if dok != "":
				_dok(ad + "_" + pz, sk[0])
			if "--tani" in OS.get_cmdline_user_args():
				for g in p.find_children("*", "", true, false):
					if "_fxd_ow" in g:
						print("TANIEL %s %s ow=%.2f yan_w=%.2f kavus_h=%.3f on_d=%.3f etkin=%s tur=%d din=%s" % [ad, pz, g._fxd_ow, g._yan_w, g._kavus_h, g._el_on_d(0.0), g.rig.activity, g._el_tur, g._din_yer])
						for z: Dictionary in g._zincir:
							if z["tur"] == "kol" and not (z.get("kv_b", {}) as Dictionary).is_empty():
								print("TANIEL   %s kemik=%s avuc_l=%s ic=%.4f sirt=%.4f alt=%s ak=%s" % [z["yan"], g.skel.get_bone_name(z["kem"][2]), z["kv_b"]["avuc_l"], float(z["kv_b"].get("el_ic", -1)), float(z["kv_b"].get("el_sirt", -1)), z.get("alt_el"), z.get("fxd_ak")])
			if gorunur:
				for g: String in gor:
					var k := _kadraj(g, sk[0], p)
					cam.fov = k[2]
					cam.look_at_from_position(k[0], k[1])
					await _bekle(2)
					await RenderingServer.frame_post_draw
					var im := get_viewport().get_texture().get_image()
					im = im.get_region(Rect2i(im.get_width() / 2 - im.get_height() / 2, 0, im.get_height(), im.get_height()))
					im.resize(boy, boy)
					im.convert(Image.FORMAT_RGB8)
					satir.append(im)
			p.talking = false
			Rig.KonusGovde.JEST_ZORLA = -1
			p.queue_free()
			await _bekle(2)
			print("ELSTUDYO ", ad, " ", pz)
	if gorunur and not satir.is_empty():
		var n := gor.size()
		var o := Image.create(boy * n, boy * (satir.size() / n), false, Image.FORMAT_RGB8)
		for i in satir.size():
			o.blit_rect(satir[i], Rect2i(0, 0, boy, boy), Vector2i(i % n, i / n) * boy)
		o.save_jpg(out, 0.92)
	print("ELSTUDYO tamam ", out)
	OS.kill(OS.get_process_id())


func _kemik(sk: Skeleton3D, n: String) -> Vector3:
	return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n))).origin


func _kadraj(g: String, sk: Skeleton3D, p: Node3D) -> Array:
	var bas := _kemik(sk, "Head")
	var l := _kemik(sk, "L_Hand")
	var r := _kemik(sk, "R_Hand")
	var orta := (l + r) * 0.5
	var boyun := bas + Vector3(0, -0.06, 0)
	var y := bas.y / 1.62
	match g:
		"yakin": return [Vector3(0.35, 1.45 * y, 2.0), Vector3(0, 1.25 * y, 0), 32.0]
		"el": return [orta + Vector3(0.1, 0.22, 0.95), orta + Vector3(0, -0.05, 0), 28.0]
		"el2": return [orta + Vector3(0.75, 0.12, 0.6), orta + Vector3(0, -0.05, 0), 28.0]
		"el3": return [orta + Vector3(-0.75, 0.12, 0.6), orta + Vector3(0, -0.05, 0), 28.0]
		"ust": return [orta + Vector3(0.0, 0.8, 0.5), orta + Vector3(0, -0.05, 0), 28.0]
		"boyun": return [boyun + Vector3(0.0, 0.06, 0.95), boyun, 24.0]
		"boyun2": return [boyun + Vector3(0.7, 0.12, 0.6), boyun, 24.0]
		"boyun3": return [boyun + Vector3(-0.6, 0.38, 0.6), boyun, 24.0]
		"boyunalt": return [boyun + Vector3(0.35, -0.25, 0.8), boyun, 24.0]
		"ense": return [boyun + Vector3(0.3, 0.1, -0.9), boyun, 24.0]
		"arka": return [Vector3(-0.8, 1.4 * y, -2.9), Vector3(0, 1.0 * y, 0), 36.0]
		"yanl": return [l + Vector3(0.35 * signf(l.x), 0.1, 0.85), l + Vector3(0, -0.05, 0), 26.0]
		"yanr": return [r + Vector3(0.35 * signf(r.x), 0.1, 0.85), r + Vector3(0, -0.05, 0), 26.0]
		"agizl", "agizr":
			var e := l if g == "agizl" else r
			var d := _kemik(sk, "L_Forearm" if g == "agizl" else "R_Forearm")
			var yo := (e - d).normalized()
			return [e + yo * 0.6 + Vector3(0, 0.16, 0.25), e - yo * 0.05, 28.0]
	return [Vector3(0.7, 1.35, 3.4) * y, Vector3(0, 1.0, 0) * y, 34.0]


## <ad>.json (kemikler, yüzeyler) + <ad>.bin (köşe float32x3, uv float32x2, kemik int32, ağırlık float32, üçgen int32): dünya ölçüsü (m)
func _dok(ad: String, sk: Skeleton3D) -> void:
	var f := FileAccess.open(dok + "/" + ad + ".bin", FileAccess.WRITE)
	var o := {"ad": ad, "kemik": [], "yuzey": []}
	var G: Array[Transform3D] = []
	for i in sk.get_bone_count():
		var t := sk.global_transform * sk.get_bone_global_pose(i)
		G.append(t)
		var q := t.basis.orthonormalized()
		o["kemik"].append([sk.get_bone_name(i), sk.get_bone_parent(i), t.origin.x, t.origin.y, t.origin.z,
			q.x.x, q.x.y, q.x.z, q.y.x, q.y.y, q.y.z, q.z.x, q.z.y, q.z.z])
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.mesh == null or not mi.visible:
			continue
		var B: Array[Transform3D] = []
		var bi := PackedInt32Array()
		for b in mi.skin.get_bind_count():
			var k := mi.skin.get_bind_bone(b)
			if k < 0:
				k = sk.find_bone(mi.skin.get_bind_name(b))
			bi.append(k)
			B.append(G[maxi(k, 0)] * mi.skin.get_bind_pose(b))
		for s in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(s)
			var V: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			if V.is_empty() or ar[Mesh.ARRAY_BONES] == null:
				continue
			var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
			var n := bo.size() / V.size()
			var P := PackedFloat32Array()
			var K := PackedInt32Array()
			var W := PackedFloat32Array()
			for i in V.size():
				var q := Vector3.ZERO
				var en := 0.0
				var ek := 0
				for j in n:
					var w := we[i * n + j]
					if w > 0.0:
						q += (B[bo[i * n + j]] * V[i]) * w
						if w > en:
							en = w
							ek = bi[bo[i * n + j]]
				P.append_array([q.x, q.y, q.z])
				K.append(ek)
				W.append(en)
			var U := PackedFloat32Array()
			if ar[Mesh.ARRAY_TEX_UV] != null:
				for u: Vector2 in ar[Mesh.ARRAY_TEX_UV]:
					U.append_array([u.x, u.y])
			else:
				U.resize(V.size() * 2)
			var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
			o["yuzey"].append({"mi": str(mi.name), "n": V.size(), "t": ix.size() / 3, "yer": f.get_position()})
			for x in [P.to_byte_array(), U.to_byte_array(), K.to_byte_array(), W.to_byte_array(), ix.to_byte_array()]:
				f.store_buffer(x)
	f.close()
	var j := FileAccess.open(dok + "/" + ad + ".json", FileAccess.WRITE)
	j.store_string(JSON.stringify(o))
	j.close()


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().process_frame
