extends Node3D
## Parmaklı iskelet pilotu (Tripo v3.0 mixamo, 65 kemik): GLB çalışma anında yüklenir, sağ ele silah gerçek boyunda
## takılır (kabza avuç ortasında, namlu işaret parmağı yanından çıkar), parmaklar kabzayı sarar; animasyonun seçilen
## anlarında tam boy ve el yakın planı kare çekilir.
## Kullanım (xvfb): godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/_model/parmak_pilot.tscn --
##   glb=/root/is/.../model.glb anim=slash kesir=0.1,0.4,0.7 silah=res://assets/models/g/silah/silah_spathion.glb
##   kabza=0,0,-0.37 uzun=+z en=x silah_m=0.9 kavra=65,85,45 bas=40,30,30 kareler=/root/is/parmak_kare ad=imparator
## Kalibrasyon: kabza = silahın kendi uzayında tutulan noktanın (kabza ortası) konumu; uzun = kabzadan namluya giden
## eksen (+x/-x/+y/-y/+z/-z); en = namlunun geniş ekseni (keskinin baktığı yön, parmak yönüne hizalanır).

const PARMAK := ["Index", "Middle", "Ring", "Pinky"]
const BOY_M := 1.8          # karakter boyu (m); Tripo modeli 1 birim boyunda gelir

var _sk: Skeleton3D
var _ap: AnimationPlayer
var _kivir := {}            # kemik -> yerel kıvırma ekseni (dinlenme pozundan)
var _avuc_n := Vector3.DOWN  # iskelet uzayında avuç normali (dinlenme)
var _kabza_el := Vector3.INF  # kabza merkezi, el kemiği uzayında
var _kabza_r := 0.0
var _k_el := Vector3.ZERO      # namlu yönü, el kemiği uzayında
var _nn_el := Vector3.ZERO     # avuç normali, el kemiği uzayında
var _d_el := Vector3.ZERO      # parmak yönü, el kemiği uzayında


func _arg(ad: String, varsayilan := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return varsayilan


func _v3(s: String) -> Vector3:
	var p := s.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))


func _eksen(s: String) -> Vector3:
	var isaret := -1.0 if s.begins_with("-") else 1.0
	var h := s.trim_prefix("-").trim_prefix("+")
	return {"x": Vector3.RIGHT, "y": Vector3.UP, "z": Vector3.BACK}.get(h, Vector3.BACK) * isaret


func _kemik(ad: String) -> int:
	for on in ["mixamorig:", "mixamorig_", ""]:
		var i := _sk.find_bone(on + ad)
		if i >= 0:
			return i
	# Tripo v1.0 + parmak nakli adları: RightHand → R_Hand, RightHandIndex1 → R_Index1, LeftHandThumb4 → L_Thumb4
	var v1 := ad
	for y in [["Right", "R_"], ["Left", "L_"]]:
		if ad.begins_with(y[0] + "Hand"):
			var kalan := ad.substr((y[0] + "Hand").length())
			v1 = y[1] + ("Hand" if kalan == "" else kalan)
	return _sk.find_bone(v1)


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "/root/is/parmak_kare")
	DirAccess.make_dir_recursive_absolute(dir)
	var ad := _arg("ad", "model")
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(_arg("glb"), st) != OK:
		print("PARMAK glb okunamadi")
		get_tree().quit(1)
		return
	var n: Node3D = doc.generate_scene(st)
	add_child(n)
	n.rotation.y = -PI * 0.5      # Tripo modeli +X'e bakar; kameraya (+Z) çevir
	_sk = n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var aps := n.find_children("*", "AnimationPlayer", true, false)
	_ap = aps[0] as AnimationPlayer if aps.size() > 0 else null
	for i in 3:
		await get_tree().process_frame
	var ab := AABB()
	var ilk := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		ab = b if ilk else ab.merge(b)
		ilk = false
	var olcek := BOY_M / maxf(ab.size.y, 0.01)
	n.scale = Vector3.ONE * olcek
	_kivirma_hazirla("Right")
	# Silah sağ ele, gerçek boyunda
	var silah_yol := _arg("silah", "")
	if silah_yol != "":
		var ba := BoneAttachment3D.new()
		ba.bone_name = _sk.get_bone_name(_kemik("RightHand"))
		_sk.add_child(ba)
		var s = load(silah_yol)
		if s is PackedScene:
			var w: Node3D = (s as PackedScene).instantiate()
			ba.add_child(w)
			_silah_yerlestir(w, olcek)
	var anim := _arg("anim", "")
	var uzunluk := 1.0
	if _ap != null:
		_ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		if anim != "" and _ap.has_animation(anim):
			uzunluk = _ap.get_animation(anim).length
	print("PARMAK anim=%s uzunluk=%.2f olcek=%.3f" % [anim, uzunluk, olcek])
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	for t in _arg("kesir", "0").split(","):
		var zaman := float(t) * uzunluk
		if _ap != null and anim != "" and _ap.has_animation(anim):
			_ap.play(anim)
			_ap.seek(zaman, true)
			_ap.advance(0.0)
		_kavra()
		for i in 2:
			await get_tree().process_frame
		var el := _sk.global_transform * _sk.get_bone_global_pose(_kemik("RightHand")).origin
		var orta := _sk.global_transform * _sk.get_bone_global_pose(_kemik("RightHandMiddle1")).origin
		var avuc := el.lerp(orta, 0.6)
		var bas := _sk.global_transform * _sk.get_bone_global_pose(_kemik("Head")).origin
		var kok := n.global_position + Vector3(0, 0.95, 0)
		# El çerçevesi (o anki poz): k boğum hattı (serçe→işaret), d parmak yönü, nn avuç normali
		var gx := _sk.global_transform
		var k := (gx * _sk.get_bone_global_pose(_kemik("RightHandIndex1")).origin - gx * _sk.get_bone_global_pose(_kemik("RightHandPinky1")).origin).normalized()
		var d := (orta - el).normalized()
		d = (d - k * d.dot(k)).normalized()
		var nn := (gx.basis * _avuc_n_poz()).normalized()
		var r := 0.42
		for poz in [["boy", kok + Vector3(1.4, 0.5, 2.9), kok, 40.0], ["ust", avuc - nn * r + d * 0.05, avuc, 32.0],
				["alt", avuc + nn * r + d * 0.05, avuc, 32.0], ["on", avuc + k * r + nn * 0.08, avuc, 32.0],
				["uc", avuc + d * r + nn * 0.1, avuc, 32.0], ["bas", bas + Vector3(0.25, 0.05, 0.6), bas, 30.0]]:
			var yukari := Vector3.UP if absf((poz[2] - poz[1]).normalized().dot(Vector3.UP)) < 0.95 else d
			kam.look_at_from_position(poz[1], poz[2], yukari)
			kam.fov = poz[3]
			for i in 2:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/%s_%s_%s_%s.png" % [dir, ad, anim if anim != "" else "dinlenme", t, poz[0]])
	print("PARMAK BITTI ad=%s kemik=%d" % [ad, _sk.get_bone_count()])
	get_tree().quit()


## Kıvırma eksenleri: her parmak ekleminde dünya ekseni = parmak_yönü × avuç_normali (pozitif açı parmağı avuca
## doğru büker); kemiğin dinlenme uzayına çevrilir. Avuç normali T-pozda aşağı (Tripo modelleri avuç aşağı gelir).
func _kivirma_hazirla(yan: String) -> void:
	var el := _kemik(yan + "Hand")
	var g := func(i: int) -> Transform3D: return _sk.get_bone_global_rest(i)
	var parmak_yon: Vector3 = ((g.call(_kemik(yan + "HandMiddle4")) as Transform3D).origin - (g.call(_kemik(yan + "HandMiddle1")) as Transform3D).origin).normalized()   # parmak zincirinden: v1 bileği yen içinde kalabilir
	var bogum: Vector3 = ((g.call(_kemik(yan + "HandPinky1")) as Transform3D).origin - (g.call(_kemik(yan + "HandIndex1")) as Transform3D).origin).normalized()
	_avuc_n = parmak_yon.cross(bogum).normalized()
	if _avuc_n.y > 0.0:
		_avuc_n = -_avuc_n
	for p in PARMAK + ["Thumb"]:
		for j in [1, 2, 3]:
			var i := _kemik(yan + "Hand%s%d" % [p, j])
			var c := _kemik(yan + "Hand%s%d" % [p, j + 1])
			if i < 0 or c < 0:
				continue
			var gi: Transform3D = g.call(i)
			var d: Vector3 = ((g.call(c) as Transform3D).origin - gi.origin).normalized()
			var eksen_dunya := d.cross(_avuc_n).normalized()
			_kivir[i] = (gi.basis.orthonormalized().inverse() * eksen_dunya).normalized()


## O anki pozda avuç normali (iskelet uzayı): dinlenme normalini el kemiğinin dönüşüyle taşır.
func _avuc_n_poz() -> Vector3:
	var el := _kemik("RightHand")
	var b := _sk.get_bone_global_pose(el).basis.orthonormalized() * _sk.get_bone_global_rest(el).basis.orthonormalized().inverse()
	return b * _avuc_n


## Kavrama: dört parmak MCP/PIP/DIP = kavra açıları; başparmak bas açıları.
func _kavra() -> void:
	var ka := _v3(_arg("kavra", "65,85,45"))
	var ba := _v3(_arg("bas", "40,30,30"))
	for i in _kivir:
		var ad := _sk.get_bone_name(i)
		var j := int(ad.right(1))
		var a: float = (ba if ad.contains("Thumb") else ka)[j - 1]
		_sk.set_bone_pose_rotation(i, _sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(_kivir[i], deg_to_rad(a)))
	if _kabza_el != Vector3.INF and _arg("bas_ik", "1") == "1":
		_bas_ik()


## Başparmak IK (CCD): uç, kabzanın altından dolanıp işaret/orta parmağın orta boğumu üstüne gelir.
## Hedef el kemiği uzayında: kabza merkezi + avuç normali yönünde (r + parmak kalınlığı) + namlu yönüne biraz.
func _bas_ik() -> void:
	var el := _kemik("RightHand")
	var zincir := [_kemik("RightHandThumb1"), _kemik("RightHandThumb2"), _kemik("RightHandThumb3")]
	var uc := _kemik("RightHandThumb4")
	var v := _v3(_arg("bas_hedef", "1.0,0.012,0.006"))   # (r katsayısı, parmak kalınlığı m, namlu yönü m)
	var hedef_el := _kabza_el + _nn_el * (_kabza_r * v.x + v.y / BOY_M) + _k_el * (v.z / BOY_M)
	var g_el := _sk.get_bone_global_pose(el)
	var hedef := g_el * hedef_el
	for tur in 16:
		for zi in [2, 1, 0]:
			var b: int = zincir[zi]
			var gp := _sk.get_bone_global_pose(b)
			var ucp := _sk.get_bone_global_pose(uc).origin
			var a := ucp - gp.origin
			var c := hedef - gp.origin
			if a.length() < 1e-5 or c.length() < 1e-5:
				continue
			var q := Quaternion(a.normalized(), c.normalized())
			var aci := q.get_angle()
			if aci > deg_to_rad(20.0):
				q = Quaternion(q.get_axis().normalized(), deg_to_rad(20.0))
			var ust := _sk.get_bone_parent(b)
			var pg := _sk.get_bone_global_pose(ust).basis.get_rotation_quaternion()
			var yeni := pg.inverse() * (q * gp.basis.get_rotation_quaternion())
			_sk.set_bone_pose_rotation(b, yeni.normalized())
	var son := _sk.get_bone_global_pose(uc).origin
	print("PARMAK bas_ik kalan=%.1f mm" % ((son - hedef).length() * BOY_M * 1000.0))


## Silahı el kemiği uzayına yerleştir: kabza ortası avuç ortasına (avuç normali yönünde kabza yarıçapı kadar aşağı),
## namlu ekseni boğum hattına (serçeden işarete), namlu eni parmak yönüne.
func _silah_yerlestir(w: Node3D, olcek: float) -> void:
	var yan := "Right"
	var el := _kemik(yan + "Hand")
	var g_el := _sk.get_bone_global_rest(el)
	var bil: Vector3 = g_el.origin
	var orta: Vector3 = _sk.get_bone_global_rest(_kemik(yan + "HandMiddle1")).origin
	var isaret: Vector3 = _sk.get_bone_global_rest(_kemik(yan + "HandIndex1")).origin
	var serce: Vector3 = _sk.get_bone_global_rest(_kemik(yan + "HandPinky1")).origin
	# Silahın kendi ölçüsü (en uzun kenar) ve gerçek boyu
	var wab := AABB()
	var ilk := true
	for mi in w.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).transform * (mi as MeshInstance3D).get_aabb()
		wab = b if ilk else wab.merge(b)
		ilk = false
	var s := float(_arg("silah_m", "0.9")) / BOY_M / maxf(wab.get_longest_axis_size(), 0.001)   # iskelet birimi
	var kabza_r := float(_arg("kabza_r", "0.017")) / BOY_M
	var avuc_kalin := float(_arg("avuc", "0.022")) / BOY_M
	# İskelet uzayında hedef çerçeve
	var k := (isaret - serce).normalized()                     # namlu yönü
	var d := (orta - bil).normalized()
	d = (d - k * d.dot(k)).normalized()                        # parmak yönü (eksene dik)
	var nn := k.cross(d).normalized()
	if nn.dot(_avuc_n) < 0.0:
		nn = -nn
	var tut := bil.lerp(orta, float(_arg("avuc_orta", "0.62"))) + nn * (avuc_kalin + kabza_r) + k * float(_arg("kayma", "0.0")) / BOY_M
	# Silah ekseni eşlemesi: uzun → k, en → d, kalınlık → nn
	var u := _eksen(_arg("uzun", "+z"))
	var e := _eksen(_arg("en", "x"))
	var t3 := u.cross(e)
	var kaynak := Basis(e, t3, u)            # sütunlar: en, kalınlık, uzun
	var hedef := Basis(d, k.cross(d), k)     # aynı el kuralıyla
	var R := hedef * kaynak.inverse()
	var hedef_iskelet := Transform3D(R.scaled(Vector3.ONE * s), tut - (R * (_v3(_arg("kabza", "0,0,-0.37")) * s)))
	# El kemiği uzayına (BoneAttachment yerel uzayı = kemiğin iskelet pozu)
	w.transform = g_el.affine_inverse() * hedef_iskelet
	var ters := g_el.affine_inverse()
	_kabza_el = ters * tut
	_kabza_r = kabza_r
	_k_el = (ters.basis * k).normalized()
	_nn_el = (ters.basis * nn).normalized()
	_d_el = (ters.basis * d).normalized()
	print("PARMAK silah s=%.4f gercek=%.2fm kabza_r=%.3f" % [s, s * wab.get_longest_axis_size() * BOY_M, kabza_r * BOY_M])
