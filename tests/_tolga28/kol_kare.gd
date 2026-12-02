extends Node3D
## G28 KARAR 3 karesi: oyuncunun gözünden (72°, 1920×1080) bugünkü el + telefon ve Tolga'nın Tripo modelinden yalnız sağ
## kol + telefon. Kol modelden kırpılır (ağırlığı sağ kol zincirinde olan üçgenler), iki kemikli IK ile bilek bugünkü
## elin bileğine, avuç bugünkü avucun yönüne getirilir; telefon iki karede aynı yerde.
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --resolution 1920x1080 \
##     res://tests/_tolga28/kol_kare.tscn -- --out=DİZİN [--model=tolga] [--fov=72] [--tutus=phone]

const HAND_BASE := Vector3(0.24, -0.19, -0.4)       # Player._hand_base
const HAND_ROT := Vector3(12, -14, 0)
const KOL := ["R_Upperarm", "R_UpperarmTwist01", "R_UpperarmTwist02", "R_Forearm", "R_ForearmTwist01", "R_ForearmTwist02",
	"R_Hand", "R_Avuc", "R_Thumb", "R_Index", "R_Middle", "R_Ring", "R_Pinky"]


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + ad + "="):
			return a.substr(ad.length() + 3)
	return v


func _ready() -> void:
	_run.call_deferred()


func _shot(path: String) -> void:
	for k in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)


func _kol_kemigi(nm: String) -> bool:
	for k in KOL:
		if nm.begins_with(k):
			return true
	return false


func _run() -> void:
	GameState.autotest = true
	var out := _arg("out", "user://kol_kare")
	var ad := _arg("model", "tolga")
	var tutus := _arg("tutus", "phone")
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("9fc2e0")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d8e2ee")
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 0.9
	add_child(sun)
	Props.box(self, Vector3(60, 0.2, 60), Vector3(0, -0.1, 0), Color("6f7a5a"))
	Props.box(self, Vector3(60, 3, 0.3), Vector3(0, 1.5, -14), Color("7a6a58"))
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.6, 0)
	cam.fov = float(_arg("fov", "72"))
	cam.near = 0.05                     # Player: camera.near
	add_child(cam)
	cam.make_current()
	var hand := Node3D.new()
	hand.position = HAND_BASE
	hand.rotation_degrees = HAND_ROT
	cam.add_child(hand)
	var rig := HandRig.new()
	hand.add_child(rig)
	await get_tree().process_frame
	e.glow_enabled = false
	e.ssil_enabled = false
	e.ssao_enabled = false
	e.adjustment_enabled = false
	e.fog_enabled = false
	rig.pose(tutus)
	var item := Items.prosedurel(tutus)
	Props.strip_outlines(item)
	rig.attach(item)
	if tutus == "phone":
		item.add_child(PhoneScreen.new())
	await _shot(out.path_join("%s_bugun_%s.png" % [tutus, cam.fov]))
	# --- Model kolu: aynı telefon aynı yerde, el bugünkü elin yerinde
	var palm_g := rig.palm.global_transform
	var bilek_g := rig.global_transform          # HandRig kökü bilek
	var item_g := item.global_transform
	rig.visible = false
	item.get_parent().remove_child(item)
	add_child(item)
	item.global_transform = item_g
	var ps: PackedScene = load("res://assets/models/g/kadro/%s.glb" % ad)
	var model := ps.instantiate() as Node3D
	add_child(model)
	var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var mi := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var ap := model.find_children("*", "AnimationPlayer", true, false)
	if not ap.is_empty():
		(ap[0] as AnimationPlayer).stop()
	skel.reset_bone_poses()
	# Boy: 1,75 m
	var lo := INF
	var hi := -INF
	for i in skel.get_bone_count():
		var y := skel.get_bone_global_rest(i).origin.y
		lo = minf(lo, y)
		hi = maxf(hi, y)
	var sc := 1.62 / maxf(hi - lo, 0.01)        # kemiklerin boyu (kafa tepesi kemikten ~13 cm üstte)
	model.scale = Vector3.ONE * sc
	model.rotation.y = PI                       # yüzü -Z (kameranın baktığı yön)
	await get_tree().process_frame
	# Yalnız sağ kol üçgenleri
	var skin := mi.skin
	var bind_ok: Array = []
	for b in skin.get_bind_count():
		var bn := skin.get_bind_name(b)
		if bn == "" and skin.get_bind_bone(b) >= 0:
			bn = skel.get_bone_name(skin.get_bind_bone(b))
		bind_ok.append(_kol_kemigi(bn))
	var arr := mi.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var wts: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var nv: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var per := bones.size() / nv
	var kol := PackedByteArray()
	kol.resize(nv)
	for v in nv:
		var w := 0.0
		for k in per:
			if bind_ok[bones[v * per + k]]:
				w += wts[v * per + k]
		kol[v] = 1 if w > 0.5 else 0
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var yeni := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if kol[idx[t]] and kol[idx[t + 1]] and kol[idx[t + 2]]:
			yeni.append(idx[t])
			yeni.append(idx[t + 1])
			yeni.append(idx[t + 2])
	arr[Mesh.ARRAY_INDEX] = yeni
	var am := ArrayMesh.new()
	var fl := 0
	if per == 8:
		fl = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fl)
	var src := mi.get_active_material(0) as BaseMaterial3D
	var mm: BaseMaterial3D = src.duplicate() if src else StandardMaterial3D.new()
	mm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mm.specular_mode = BaseMaterial3D.SPECULAR_TOON
	mm.roughness = 0.9
	mm.metallic = 0.0
	mm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mm.disable_receive_shadows = true
	mm.rim_enabled = true
	mm.rim = 0.22
	mm.rim_tint = 0.5
	mi.mesh = am
	mi.set_surface_override_material(0, mm)
	mi.extra_cull_margin = 2.0
	print("KOLKARE %s kol üçgen %d / %d" % [ad, yeni.size() / 3, idx.size() / 3])
	# Yerleştir: omuz bilekten geri-aşağı-dışa, kol boyunun %88'i uzakta (yüzen omuz, DÜZELTME 8)
	var i_up := skel.find_bone("R_Upperarm")
	var i_fa := skel.find_bone("R_Forearm")
	var i_h := skel.find_bone("R_Hand")
	var i_av := skel.find_bone("R_Avuc")
	var gS := skel.global_transform * skel.get_bone_global_pose(i_up).origin
	var gE := skel.global_transform * skel.get_bone_global_pose(i_fa).origin
	var gW := skel.global_transform * skel.get_bone_global_pose(i_h).origin
	var L1 := gS.distance_to(gE)
	var L2 := gE.distance_to(gW)
	var W := bilek_g.origin
	var cb := cam.global_basis
	var omuz := W + (cb * Vector3(0.25, -0.62, 0.75)).normalized() * (L1 + L2) * 0.88
	model.global_position += omuz - gS
	await get_tree().process_frame
	_ik(skel, i_up, i_fa, i_h, W, cb * Vector3(0.3, -1.0, 0.35))
	# Avuç yönü: parmaklar HandRig avucunun -Z'si, avuç içi -Y'si
	var hg := skel.global_transform * skel.get_bone_global_pose(i_h)
	var avg := skel.global_transform * skel.get_bone_global_pose(i_av)
	var mid := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("R_Middle1"))
	var idx1 := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("R_Index1"))
	var pky := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("R_Pinky1"))
	var f_now := (mid.origin - hg.origin).normalized()
	var yan_now := (idx1.origin - pky.origin).normalized()
	var n_now := f_now.cross(yan_now).normalized()        # sağ el: işaret→serçe ile parmak yönünden avuç normali
	var f_ist := (palm_g.basis * Vector3(0, 0, -1)).normalized()
	var yan_ist := (palm_g.basis * Vector3(-1, 0, 0)).normalized()     # başparmak (işaret) tarafı -X
	var n_ist := f_ist.cross(yan_ist).normalized()
	var b_now := Basis(f_now, n_now, f_now.cross(n_now))
	var b_ist := Basis(f_ist, n_ist, f_ist.cross(n_ist))
	var dq := b_ist * b_now.inverse()
	var hl := skel.get_bone_global_pose(i_h)
	var sk_b := skel.global_basis.orthonormalized()
	hl.basis = (sk_b.inverse() * dq * sk_b) * hl.basis
	skel.set_bone_global_pose(i_h, hl)
	# Avuç ortası bugünkü avucun ortasına (bilek küçük kayar)
	await get_tree().process_frame
	avg = skel.global_transform * skel.get_bone_global_pose(i_av)
	var hedef := palm_g * Vector3(0, -0.004, -HandRig.PALM_L * 0.5)
	var fark := hedef - avg.origin
	model.global_position += fark          # bütün kol kayar: avuç ortası bugünkü avucun ortasında
	# Parmaklar telefonun kenarını sarar (düz tutuş: hafif kıvrım; başparmak yan kenarda)
	for f in ["Index", "Middle", "Ring", "Pinky"]:
		for k in [1, 2, 3]:
			var bi := skel.find_bone("R_%s%d" % [f, k])
			if bi >= 0:
				skel.set_bone_pose_rotation(bi, skel.get_bone_pose_rotation(bi) * Quaternion(Vector3.RIGHT, deg_to_rad(12.0 if k == 1 else 22.0)))
	await _shot(out.path_join("%s_%s_%s.png" % [tutus, ad, cam.fov]))
	print("KOLKARE bitti ", ad)
	get_tree().quit()


## İki kemikli IK: bilek hedefe, dirsek pole yönüne. Kemiklerin küresel pozu iskelet uzayında güncellenir.
func _ik(skel: Skeleton3D, i_up: int, i_fa: int, i_h: int, hedef: Vector3, pole: Vector3) -> void:
	var gx := skel.global_transform
	var inv := gx.affine_inverse()
	var S := skel.get_bone_global_pose(i_up).origin
	var E := skel.get_bone_global_pose(i_fa).origin
	var Wp := skel.get_bone_global_pose(i_h).origin
	var T := inv * hedef
	var P := (inv.basis * pole).normalized()
	var L1 := S.distance_to(E)
	var L2 := E.distance_to(Wp)
	var d := clampf(S.distance_to(T), absf(L1 - L2) + 1e-4, L1 + L2 - 1e-4)
	var u := (T - S).normalized()
	var a := (L1 * L1 + d * d - L2 * L2) / (2.0 * d)
	var h := sqrt(maxf(L1 * L1 - a * a, 0.0))
	var pp := (P - u * P.dot(u)).normalized()
	var E2 := S + u * a + pp * h
	var up := skel.get_bone_global_pose(i_up)
	var q1 := Quaternion((E - S).normalized(), (E2 - S).normalized())
	up.basis = Basis(q1) * up.basis
	skel.set_bone_global_pose(i_up, up)
	var fa := skel.get_bone_global_pose(i_fa)
	var W2 := skel.get_bone_global_pose(i_h).origin
	var q2 := Quaternion((W2 - fa.origin).normalized(), (T - fa.origin).normalized())
	fa.basis = Basis(q2) * fa.basis
	skel.set_bone_global_pose(i_fa, fa)
