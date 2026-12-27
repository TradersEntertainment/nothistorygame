extends Node3D
## W20 FX-E (3. tur, #3c): gedikteki hamallar (WallFight.add_builders kuruluşu) stüdyoda. IS satırları: aletin ucu ile hedefin
## uzaklığı (vuruşta 0 olmalı), üst kolun dikeyden açısı, el/dirsek ve aletin başa (kafa kemiği) en yakın uzaklığı, bilek
## açısı (ön kol ile el arası). kareler=<dizin> alet=mallet|axe n=<kare> tip=<gderi_tip> acilar=on34,yan
const Deri := preload("res://tests/_fxe/deri.gd")

func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "/root/is/w20/fx3/E/stu/h")
	DirAccess.make_dir_recursive_absolute(dir)
	var alet := _arg("alet", "mallet")
	var wf := WallFight.new()
	add_child(wf)
	wf.add_builders(Vector3.ZERO, 2, int(_arg("tohum", "2060")))
	var p: Person = wf.builders[0 if alet == "mallet" else 1]
	(wf.builders[1 if alet == "mallet" else 0] as Node3D).visible = false
	# Deneme: hz=x,y,z hedefi (kişinin yereli), sa=<rad> sapın önkola dikten sapması
	if _arg("hz") != "":
		var hz := _arg("hz").split_floats(",")
		p.is_hedefi(p.to_global(Vector3(hz[0], hz[1], hz[2])))
	if _arg("sa") != "":
		var tl := p._tools[0] as Node3D
		tl.basis = (Basis(Vector3.RIGHT, float(_arg("sa"))) * Basis(Vector3.BACK, float(_arg("sd", "0")))).scaled(tl.basis.get_scale())
	var cam := Camera3D.new()
	cam.fov = 36.0
	add_child(cam)
	cam.current = true
	for i in 90:
		await get_tree().process_frame
	if _arg("hz") != "":      # iş yeri iki fizik karesi sonra kurulur: hedef ondan sonra yazılır
		var hz2 := _arg("hz").split_floats(",")
		p.is_hedefi(p.to_global(Vector3(hz2[0], hz2[1], hz2[2])))
		for i in 40:
			await get_tree().process_frame
	var g = p.get_node_or_null("GDeri")
	var rg: Rig = p.rig
	if OS.has_environment("COZ_SURE"):      # vuruş çözümünün süresi: şimdiki arama ve düğüm yazan ilk sürümü, aynı duruşta
		for tur in 3:
			for eski in [false, true]:
				var t0 := Time.get_ticks_usec()
				for i in 6:
					for ac: float in Rig.KOLAC_VUR:
						if eski:
							_coz_dugum(rg, ac)
						else:
							rg._vurus_coz_ac(ac)
				print("ISCOZ %s cozum=%.2f ms artik=%.5f" % ["dugum" if eski else "yeni", (Time.get_ticks_usec() - t0) / 6000.0, rg._vr[4]])
	var n := int(_arg("n", "12"))
	var ara := int(_arg("ara", "6"))
	var enaz := INF
	var sap_y := 0.0      # vuruşta sapın yatayla açısı (düz vuruş: 0)
	var kafa_en := INF
	var ust_en := 0.0
	var gom_en := 0.0
	var gom_n := 0
	var yuz_e := 0.0      # vuruşta aletin yüzünün düzden sapması
	for k in n:
		var s := "IS alet=%s model=%s k=%d" % [alet, g.ad if g else "-", k]
		for z in ara:
			await get_tree().process_frame
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
			if rg.is_hedef != Vector3.INF and is_instance_valid(rg.is_alet):
				var uz := (rg.is_alet.global_transform * rg.is_uc).distance_to(rg.is_hedef)
				if uz < enaz:
					enaz = uz
					yuz_e = rad_to_deg(rg.is_alet.global_basis.y.normalized().angle_to(Vector3.UP))
					sap_y = rad_to_deg(asin(clampf(rg.is_alet.global_basis.z.normalized().y, -1.0, 1.0)))
			if g and g.giyili():
				var kf: Vector3 = Deri.kemik(g, "Head")
				var a := rg.is_alet if is_instance_valid(rg.is_alet) else (p._tools[0] as Node3D)
				var uc := a.global_transform * (rg.is_uc if rg.is_uc != Vector3.ZERO else Vector3(0, 0, 0.45))
				kafa_en = minf(kafa_en, minf((kf + Vector3(0, 0.08, 0)).distance_to(uc), (kf + Vector3(0, 0.08, 0)).distance_to(a.global_position)))
				ust_en = maxf(ust_en, float(Deri.kol_aci(g, "l")[1]))
		if g and g.giyili() and _arg("denge") != "":      # kalça ve ayak bileklerinin köke göre yeri (denge: kalça ayakların üstünde mi)
			var ks: Vector3 = (Deri.kemik(g, "L_Thigh") + Deri.kemik(g, "R_Thigh")) * 0.5
			s += " omuz=%s dir=%s bilek=%s bebek=%s/%s" % [p.to_local(Deri.kemik(g, "L_Upperarm")).snapped(Vector3.ONE * 0.01), p.to_local(Deri.kemik(g, "L_Forearm")).snapped(Vector3.ONE * 0.01),
					p.to_local(Deri.kemik(g, "L_Hand")).snapped(Vector3.ONE * 0.01), p.to_local(rg.elbow_r.global_position).snapped(Vector3.ONE * 0.01), p.to_local(rg.arm_r.global_position).snapped(Vector3.ONE * 0.01)]
			s += " kalca=%s ayak_l=%s ayak_r=%s bas=%s govde=%s/%s" % [p.to_local(ks).snapped(Vector3.ONE * 0.01), p.to_local(Deri.kemik(g, "L_Foot")).snapped(Vector3.ONE * 0.01),
					p.to_local(Deri.kemik(g, "R_Foot")).snapped(Vector3.ONE * 0.01), p.to_local(Deri.kemik(g, "Head")).snapped(Vector3.ONE * 0.01), rg.body.position.snapped(Vector3.ONE * 0.01), rg.body.rotation.snapped(Vector3.ONE * 0.01)]
		if g and g.giyili():
			var yan := "L"
			var ds := Deri.kemik(g, yan + "_Forearm")
			var bl := Deri.kemik(g, yan + "_Hand")
			var ka := Deri.kol_aci(g, "l")
			var a2 := rg.is_alet if is_instance_valid(rg.is_alet) else (p._tools[0] as Node3D)
			var sap := a2.global_basis.z.normalized()
			s += " dirsek=%.0f ust=%.0f on=%.0f sap_onkol=%.0f el=%s bas=%s uc=%s" % [ka[0], ka[1], ka[2], rad_to_deg(sap.angle_to((bl - ds).normalized())),
				p.to_local(bl).snapped(Vector3.ONE * 0.01), p.to_local(Deri.kemik(g, "Head")).snapped(Vector3.ONE * 0.01), p.to_local(a2.global_transform * rg.is_uc).snapped(Vector3.ONE * 0.01)]
			var gm := Deri.kol_gomme(g, p, "l")
			gom_en = maxf(gom_en, gm[0])
			gom_n = maxi(gom_n, gm[1])
			s += " gomme=%.1fcm/%d" % [float(gm[0]) * 100.0, gm[1]]
		print(s)
		if _arg("dok") != "":
			_dok(g, _arg("dok").path_join("dok_%02d.bin" % k))
		if DisplayServer.get_name() != "headless":
			get_tree().paused = true
			var ileri := p.global_basis.z
			var sag := -p.global_basis.x
			var o := p.global_position + Vector3(0, 0.95, 0) + ileri * 0.3
			for aci in _arg("acilar", "on34,yan").split(","):
				cam.global_position = {"on34": o + ileri * 2.6 + sag * 1.6 + Vector3(0, 0.35, 0), "yan": o + sag * 3.1 + Vector3(0, 0.1, 0),
					"tam34": o + ileri * 3.6 - sag * 2.0 + Vector3(0, 0.4, 0),
					"oyun34": o + ileri * 1.9 - sag * 0.9 + Vector3(0, 0.45, 0), "yakin": o + ileri * 1.5 - sag * 0.75 + Vector3(0, 0.5, 0)}.get(aci, o + sag * 3.0)
				cam.look_at(o + (Vector3(0, 0.25, 0) if aci in ["oyun34", "yakin"] else Vector3.ZERO) - (sag * 0.3 if aci == "yakin" else Vector3.ZERO))
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg(dir.path_join("%s_%s_%s_%02d.jpg" % [_arg("ek", "is"), alet, aci, k]), 0.9)
			get_tree().paused = false
	print("ISGOMME alet=%s en=%.1fcm n=%d yuz=%.0f" % [alet, gom_en * 100.0, gom_n, yuz_e])
	print("ISOZET alet=%s uc_hedef_en_yakin=%.3f sap_egim=%.0f bas_en_yakin=%.3f ust_kol_en=%.0f vr=%s uc=%s ag=%d" % [alet, enaz, sap_y, kafa_en, ust_en, rg.get("_vr"), rg.is_uc, rg._vr_ag])
	get_tree().quit()


## Çizilen ağın dökümü (köşe, normal, uv, renk, kemik, ağırlık, üçgen + kemik dönüşümleri): çevrimdışı ölçü (E/model/*.py)
func _dok(g, yol: String) -> void:
	var f := FileAccess.open(yol, FileAccess.WRITE)
	for mi: MeshInstance3D in g.skel.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or not mi.visible or mi.mesh == null:
			continue
		var b := PackedFloat32Array()
		for i in mi.skin.get_bind_count():
			var bi: int = mi.skin.get_bind_bone(i) if mi.skin.get_bind_name(i) == "" else g.skel.find_bone(mi.skin.get_bind_name(i))
			var t: Transform3D = g.skel.global_transform * g.skel.get_bone_global_pose(bi) * mi.skin.get_bind_pose(i)
			for v in [t.basis.x, t.basis.y, t.basis.z, t.origin]:
				b.append_array([v.x, v.y, v.z])
		var ads := []
		for i in mi.skin.get_bind_count():
			ads.append(String(mi.skin.get_bind_name(i)) if mi.skin.get_bind_name(i) != "" else String(g.skel.get_bone_name(mi.skin.get_bind_bone(i))))
		for si in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(si)
			var cl = a[Mesh.ARRAY_COLOR]
			f.store_var([mi.name, si, ads, b, a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_TEX_UV], cl, a[Mesh.ARRAY_BONES], a[Mesh.ARRAY_WEIGHTS], a[Mesh.ARRAY_INDEX]])
			var nv: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var h := {"ad": String(mi.name), "si": si, "nv": nv, "ni": (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), "bw": (a[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).size() / nv, "kem": ads, "renk": cl != null}
			var o := FileAccess.open(yol.get_basename() + "_%s_%d.ham" % [String(mi.name).validate_filename(), si], FileAccess.WRITE)
			o.store_line(JSON.stringify(h))
			o.store_buffer(b.to_byte_array())
			o.store_buffer((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array())
			o.store_buffer((a[Mesh.ARRAY_NORMAL] as PackedVector3Array).to_byte_array())
			o.store_buffer((a[Mesh.ARRAY_TEX_UV] as PackedVector2Array).to_byte_array())
			o.store_buffer(PackedInt32Array(a[Mesh.ARRAY_BONES]).to_byte_array())
			o.store_buffer((a[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).to_byte_array())
			o.store_buffer((a[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())
			if cl != null:
				o.store_buffer((cl as PackedColorArray).to_byte_array())
			o.close()
	f.close()
	DirAccess.remove_absolute(yol)


## _vurus_coz_ac'ın düğüm yazan ilk sürümü (yalnız süre / sonuç karşılaştırması)
func _coz_dugum(rg: Rig, ac: float) -> void:
	var ks := [rg.body.rotation, rg.arm_r.rotation, rg.elbow_r.rotation]
	rg.body.rotation.x = rg.VURUS_EGIM
	var en := [-0.7, 0.0, -0.4]
	var enm := INF
	var adim := [0.15, 0.15, 0.15]
	for tur in 4:
		var m: Array = en.duplicate()
		var n := 7 if tur == 0 else 2
		for i in range(-n, n + 1):
			var ax := clampf(float(m[0]) + i * float(adim[0]), -1.25, 0.1)
			for j in range(-mini(n, 6), mini(n, 6) + 1):
				var don := clampf(float(m[1]) + j * float(adim[1]), -0.9, 0.9)
				rg.arm_r.rotation = (Basis.from_euler(Vector3(ax, 0, ac)) * Basis(Vector3.UP, don)).get_euler()
				for l in range(-n, n + 1):
					var ex := clampf(float(m[2]) + l * float(adim[2]), -1.9, -0.12)
					rg.elbow_r.rotation = Vector3(ex, 0, 0)
					var d := (rg.is_alet.global_transform * rg.is_uc).distance_to(rg.is_hedef) + absf(ex + 0.45) * 0.004 + absf(don) * 0.004
					if d < enm:
						enm = d
						en = [ax, don, ex]
		for a in 3:
			adim[a] = float(adim[a]) * 0.4
	var e := (Basis.from_euler(Vector3(float(en[0]), 0, ac)) * Basis(Vector3.UP, float(en[1]))).get_euler()
	rg.body.rotation = ks[0]
	rg.arm_r.rotation = ks[1]
	rg.elbow_r.rotation = ks[2]
	rg._vr = [e.x, e.z, en[2], rg.is_hedef, enm, rg.owner.global_transform, rg.body.rotation.y, e.y]
