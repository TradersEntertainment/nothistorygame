extends "res://tests/_cevre/b4_izle.gd"
## Bölüm 4'ün öbür yollarının oyuncu filmi (oyuncu_film.sh yalnız ağıldan gizlice çıkışı oynar): tuşla oynar, her ARA saniyede kare.
##   SURE=700 bash C:/oyun/arac/kapak.sh 4 --bekle=3 --kod='var n = load("res://tests/_cevre/b4_t3.gd").new()|n.ch = ch|ch.get_tree().root.add_child(n)' --kodbekle=9999 --izle=f_bant,f_bulasik
## Kareler D:/oyun_gecici/b4_t3/<senaryo>/; --ek=_b klasör adına eklenir
const KOK := "D:/oyun_gecici/b4_t3/"
var ara := 2.0
var _f_son := -99.0
var _n := 0
var _ova := false
var _ek := ""
var _bak: Callable


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	await get_tree().process_frame
	var l := "f_bant"
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--ek="):
			_ek = s.substr(5)
		if s.begins_with("--izle="):
			l = s.substr(7)
	if FileAccess.file_exists(KOK + "liste.txt"):      # sırada bekleyen koşunun listesi buradan değişir
		l = FileAccess.get_file_as_string(KOK + "liste.txt").strip_edges()
	for s in l.split(","):
		ad = s
		await call("_s_" + s)
		_birak()
	print("IZLE BITTI")
	get_tree().quit()


func _kare(k: String) -> void:
	await _cek(k)


func _cek(k := "") -> void:
	_n += 1
	var y := KOK + ad + _ek
	DirAccess.make_dir_recursive_absolute(y)
	var ad_ := "%s/%04d_%04ds%s.jpg" % [y, _n, int(t), "" if k == "" else "_" + k]
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(1280, 720, Image.INTERPOLATE_BILINEAR)
	im.save_jpg(ad_, 0.86)
	if is_instance_valid(ch) and ch.player:
		print("FK %s %03d t=%.1f faz=%s yer=%s donuk=%s hedef=\"%s\" istem=\"%s\" soz=%s" % [ad, _n, t, ch.phase, ch.player.global_position.snapped(Vector3.ONE * 0.1), ch.player.frozen,
			ch.hud._objective.text.replace("\n", " "), ch.hud.prompt_text(), ch.hud.is_talking()])
		_iskelet()
		if is_instance_valid(ch._bant):
			_bant_olcu("%03d" % _n)


## İkizlerin kökü, gövde kayması, modelin kemikleri (kökün yerelinde): duruş neden bozuk, buradan okunur
func _iskelet() -> void:
	if ch.camp == null:
		return
	for g: Soldier in [ch.camp.hasan, ch.camp.huseyin]:
		if not is_instance_valid(g) or g.rig == null:
			continue
		var l := "ISK %s %03d t=%.2f kok=%s yaw=%.0f govde=%s/%s akt=%s kilit=%d" % [String(g.get_meta("spk")).substr(4), _n, t, g.global_position.snapped(Vector3.ONE * 0.01), rad_to_deg(g.global_rotation.y),
			g.rig.body.position.snapped(Vector3.ONE * 0.01), g.rig.body.rotation.snapped(Vector3.ONE * 0.01), g.rig.activity, g.rig.lock]
		for sk: Skeleton3D in g.find_children("*", "Skeleton3D", true, false):
			for b in ["Hip", "Head", "R_Upperarm", "R_Hand", "L_Hand"]:
				var i := sk.find_bone(b)
				if i >= 0:
					l += " %s%s" % [b, g.to_local((sk.global_transform * sk.get_bone_global_pose(i)).origin).snapped(Vector3.ONE * 0.01)]
		l += " omuz=%s kol=%s" % [g.to_local(g.rig.arm_r.global_position).snapped(Vector3.ONE * 0.01), g.rig.arm_r.rotation.snapped(Vector3.ONE * 0.01)]
		print(l)


## Bandın yolu ile gövdenin gerçek kesiti: kişi başına, her yükseklikte en dış noktalar (bandın yerelinde)
func _bant_olcu(ne: String) -> void:
	var b = ch._bant
	if not is_instance_valid(b):
		return
	for g: Soldier in [ch.camp.hasan, ch.camp.huseyin]:
		for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or not mi.is_visible_in_tree() or not mi.mesh is ArrayMesh or mi.skin == null:
				continue
			var ms := mi.bake_mesh_from_current_skeleton_pose()
			var tr: Transform3D = b.global_transform.affine_inverse() * mi.global_transform
			var kutu := {}
			var n := 0
			for s in ms.get_surface_count():
				for v: Vector3 in ms.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					var p := tr * v
					n += 1
					if p.y > 0.95 and p.y < 1.27:
						var k := int(p.y * 20.0)
						var e: Array = kutu.get(k, [9.0, -9.0, 9.0, -9.0])
						kutu[k] = [minf(e[0], p.x), maxf(e[1], p.x), minf(e[2], p.z), maxf(e[3], p.z)]
			var l := "BANT %s %s %s n=%d yuz=%d" % [ne, String(g.get_meta("spk")).substr(4), mi.name, n, ms.get_surface_count()]
			for k in kutu:
				l += " %.2f:x%.2f..%.2f z%.2f..%.2f" % [k / 20.0, kutu[k][0], kutu[k][1], kutu[k][2], kutu[k][3]]
			print(l)
	var l2 := "BANT %s yol" % ne
	for d in b._r.size():
		l2 += " [%d: -x%.2f +x%.2f -z%.2f +z%.2f]" % [d, b._r[d][72], b._r[d][24], b._r[d][48], b._r[d][0]]
	print(l2)


func _birak() -> void:
	super()
	_ova = false
	_bak = Callable()
	for a in ["move_left", "move_right", "dive"]:
		Input.action_release(a)


func _process(d: float) -> void:
	super(d)
	if not is_instance_valid(ch) or ch.player == null:
		return
	if t < _f_son:
		_n = 0
		_f_son = -99.0
	if t - _f_son >= ara and t > 1.0:
		_f_son = t
		_cek()
	if _ova:
		var s := fmod(t, 1.0) < 0.5
		Input.action_release("move_right" if s else "move_left")
		Input.action_press("move_left" if s else "move_right")
	if _bak.is_valid() and not ch.player.frozen:
		var h: Vector3 = _bak.call()
		if h != Vector3.INF:
			ch.player.face(h)


func _yakala(yer: Vector3) -> void:
	await _bekle(func(): return ch.phase == "sneak" and not ch._busy and not ch.player.frozen, 40.0)
	await _sn(0.4)
	if yer != Vector3.INF:
		ch.player.global_position = yer
	_hedef = [Vector3(0, 0, 5.0)]
	await _bekle(func(): return ch._busy, 20.0)
	_hedef = []
	Input.action_release("move_forward")
	await _bekle(func(): return ch.hud.is_choosing(), 50.0)
	await _sn(0.6)


func _s_f_bant() -> void:
	ara = 1.5
	await _ac("2.1", ["tape", "phone"])
	await _yakala(Vector3.INF)
	await _bas("choice_1")
	ara = 0.5
	await _sn(7.0)
	ara = 1.5
	await _bekle(func(): return ch.phase == "vista", 70.0)


func _s_f_bulasik() -> void:
	ara = 2.0
	await _ac("2.2", ["phone", "powerbank"])
	ch.catches = 1      # ilk yakalanış f_leblebi'de, resmî filmde görülüyor
	await _yakala(Vector3.INF)
	await _bas("choice_3")
	await _bekle(func(): return ch.player.global_position.x < -10.5, 60.0)
	await _bekle(func(): return ch.hud.prompt_text() != "", 40.0)
	await _sn(3.0)
	_ova = true
	await _bekle(func(): return ch.phase == "vista", 80.0)
	_birak()
	ara = 1.0
	await _bekle(func(): return ch.phase == "done", 40.0)
	await _sn(2.5)


func _esya(onceki: String, e: String, sn: float) -> void:
	ara = 0.8
	await _ac(onceki, [e])
	await _bekle(func(): return ch.phase == "sneak" and not ch.player.frozen, 40.0)
	ch._telsiz_sus = true
	await _yakala(Vector3(0.3, 0.05, 4.4))
	await _bas("choice_1")
	await _sn(0.3)
	await _bekle(func(): return ch.phase == "vista" or not ch._busy, sn)


func _s_f_termos() -> void:
	await _esya("2.2", "thermos", 45.0)


func _s_f_kup() -> void:
	await _esya("2.2", "cube", 40.0)


func _s_f_leblebi() -> void:
	await _esya("2.2", "chickpeas", 40.0)


func _s_f_kolonya() -> void:
	await _esya("2.2", "cologne", 30.0)


func _s_f_cubuk() -> void:
	await _esya("2.2", "selfie", 20.0)


func _s_f_cakmak() -> void:
	await _esya("2.2", "lighter", 16.0)


func _s_f_kitap() -> void:
	await _esya("2.2", "book", 20.0)


func _s_f_fes() -> void:
	ara = 1.0
	await _ac("2.2", [])
	GameState.pocket_add("spare_fez", "fez_halic_2")
	await _bekle(func(): return ch.phase == "sneak" and not ch.player.frozen, 40.0)
	await _yakala(Vector3(0.3, 0.05, 4.4))
	await _bas("choice_1")
	await _bekle(func(): return ch.phase == "vista" or not ch._busy, 45.0)


func _ay() -> Vector3:
	for c in ch.walls.get_children():
		if c is SkyBody and (c as SkyBody).is_moon and not c.is_queued_for_deletion():
			return (c as Node3D).global_position
	return Vector3.INF


func _niko() -> Vector3:
	return ch.walls.niko.global_position + Vector3(0, 1.45, 0) if ch.walls else Vector3.INF


## Beklenen gelmeden bölüm bittiyse false
func _bb(c: Callable, sn: float) -> bool:
	await _bekle(func() -> bool: return c.call() or ch.phase in ["fallen", "vista", "done"], sn)
	if ch.phase in ["fallen", "vista", "done"] and not c.call():
		print("IZLE %s YARIM faz=%s yer=%s" % [ad, ch.phase, ch.player.global_position])
		_birak()
		_hedef = []
		return false
	return true


## Zincirden şehre bütün yol; canta ve fes seçimiyle
func _deniz(canta: Array, secim: int, fes: int) -> void:
	ara = 2.0
	await _ac("2.3", canta)
	if not await _bb(func(): return ch.phase == "balance", 60.0):
		return
	_dengele = true
	Input.action_press("move_forward")
	if not await _bb(func(): return ch.phase == "quay" and not ch.player.frozen, 120.0):
		return
	_dengele = false
	ara = 1.0
	_hedef = [Vector3(3.6, 0, -2.5), Vector3(5.6, 0, -2.5)]
	if not await _bb(func(): return ch.player.global_position.x > 5.0, 14.0):
		return
	_hedef = []      # fıçıların arasında takılıp gülle yiyordu: kalan yol resmî filmde var
	ch.player.global_position = Vector3(15.0, ch.player.global_position.y, -1.3)
	_hedef = [Vector3(16.4, 0, -1.5)]
	if not await _bb(func(): return ch._kapida(), 20.0):
		return
	_bak = func() -> Vector3: return ch.sinerji.global_position if is_instance_valid(ch.sinerji) else ch._tavuk_yeri
	if not await _bb(func(): return ch._tutulma, 40.0):
		return
	ara = 1.5
	_bak = _ay
	if not await _bb(func(): return ch.hud.prompt_text().begins_with("[E]"), 60.0):
		return
	_bak = _niko
	await _sn(1.2)
	await _bas("interact")
	if not await _bb(func(): return ch.hud.is_choosing(), 90.0):
		return
	await _sn(1.0)
	await _bas("choice_%d" % secim)
	await _sn(1.0)
	if not await _bb(func(): return ch.hud.is_choosing(), 60.0):
		return
	await _sn(1.0)
	await _bas("choice_%d" % fes)
	if not await _bb(func(): return ch._iceri, 60.0):
		return
	_bak = Callable()
	await _sn(1.5)
	_hedef = [Vector3(17.0, 0, -4.6), Vector3(17.0, 0, -9.0), Vector3(16.6, 0, -15.0), Vector3(17.0, 0, -20.5)]
	if not await _bb(func(): return _hedef.is_empty() or ch.phase == "vista", 40.0):
		return
	_bak = _niko
	if not await _bb(func(): return ch.phase == "vista", 60.0):
		return
	_birak()


func _s_f_deniz() -> void:
	await _deniz(["chickpeas", "phone", "selfie"], 1, 1)
	ara = 1.0
	await _bekle(func(): return ch.phase == "done", 40.0)
	await _sn(1.5)


func _s_f_deniz2() -> void:
	await _deniz(["lighter", "cube"], 2, 2)


func _s_f_hucre() -> void:
	ara = 1.0
	await _ac("2.3", ["phone"])
	await _bekle(func(): return ch.phase == "balance", 60.0)
	await _sn(1.0)
	GameState.flags["_n1"] = true
	GameState.flags["_n2"] = true
	ch._isinma = false
	ch._tilt = 0.9
	ch._tilt_v = 1.2
	await _bekle(func(): return ch._outcome == "4b.3" and ch.player.global_position.x > 30.0, 30.0)
	_bak = _niko
	await _sn(7.0)
	_bak = Callable()
	for k in 4:
		ch.player.rotation.y += PI / 2.0
		await _sn(1.0)
	await _bekle(func(): return ch.phase == "vista", 40.0)
