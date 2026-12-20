extends Node3D
## W19 FX-B: hücum merdiveni tırmanışında kol sıçraması ölçüsü (26 sipahi/yeniçeri "el tek karede çeneye", "üst kol tek
## karede 60-70°"). Kişi (modelli) assault.gd'nin sürüşüyle (t += dt * hız; basamak = t * boy / 0,45; follow_frac ile
## çift yumuşatma) eğik merdivende çıkar; her karede modelin ve bebeğin el yeri, üst kolun gövdeye göre açısı CSV'ye.
## godot --headless --fixed-fps 60 --path . res://tests/_fxb/tirman.tscn -- model=a,b cikti=<dizin> [etiket=x] [hiz=0.17] [sure=5]
const CLIMB := preload("res://scripts/npc/climb_anim.gd")

var _cikti := "user://tirman"
var _etiket := "x"
var _hiz := 0.17
var _sure := 5.0


func _ready() -> void:
	GameState.autotest = true
	var modeller: Array = ["sipahi"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("model="):
			modeller = Array(a.substr(6).split(","))
		elif a.begins_with("cikti="):
			_cikti = a.substr(6)
		elif a.begins_with("etiket="):
			_etiket = a.substr(7)
		elif a.begins_with("hiz="):
			_hiz = float(a.substr(4))
		elif a.begins_with("sure="):
			_sure = float(a.substr(5))
	DirAccess.make_dir_recursive_absolute(_cikti)
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	var sira := 0
	for m in modeller:
		await _olc(str(m), sira, kam)
		sira += 1
	print("TIRMAN BITTI climbaudit_satir=%d" % int(CLIMB.audit_lines))
	get_tree().quit(0)


func _olc(m: String, sira: int, kam: Camera3D) -> void:
	var x := sira * 6.0
	var base := Vector3(x, 0.0, 18.35)
	var top := Vector3(x, 7.7, 16.25)
	var lad := Node3D.new()
	add_child(lad)
	var yv := (top - base).normalized()
	lad.transform = Transform3D(Basis(Vector3.RIGHT, yv, Vector3.RIGHT.cross(yv)), base)
	var p := Person.new({"coat": Color("6a4a2a")})
	p.set_meta("gderi_model", m)
	p.set_meta("no_chat", true)
	add_child(p)
	p.position = base + Vector3(0, 0, 0.6)
	p.rotation.y = PI
	for i in 40:
		await get_tree().process_frame
	var g = p.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		print("TIRMAN %s model yok" % m)
		return
	var b2 := base + Vector3(0, 0, 0.22)
	var t2 := top + Vector3(0, 0, 0.3)
	var len := b2.distance_to(t2)
	var t := 0.05
	var f := FileAccess.open("%s/%s_%s.csv" % [_cikti, _etiket, m], FileAccess.WRITE)
	f.store_line("t,ph,s,n,Lhx,Lhy,Lhz,Rhx,Rhy,Rhz,dLx,dLy,dLz,dRx,dRy,dRz,Lua,Rua,Lel,Rel,w2,ayakL,ayakR")
	var sk: Skeleton3D = g.skel
	var dt := 1.0 / 60.0
	var gecen := 0.0
	while gecen < _sure:
		t += dt * _hiz
		var rung := t * len / 0.45
		var ph := fmod(rung, 1.0)
		p.position = b2.lerp(t2, (floor(rung) + smoothstep(0.1, 0.85, ph)) * 0.45 / len)
		var ca: Node = CLIMB.of(p)
		if ca == null:
			ca = CLIMB.attach(p, null, 0.0, "fxb")
			ca.set_line(Vector3.ZERO, Vector3(0, top.distance_to(base), 0), Vector3(0, 0, 1), 0.3, 0.45, 0.68, lad)
			ca.blend_from(p.global_position, 0.4)
		# assault.gd ile aynı (W19 FX-B: ilerleme doğrusal; GDERI_FXB0=1 eskisi)
		var ilr: float = rung if not OS.has_environment("GDERI_FXB0") else floorf(rung) + smoothstep(0.1, 0.85, ph)
		ca.follow_frac(ilr * 0.45 / len, true)
		kam.global_position = p.global_position + Vector3(0, 1.3, 2.5)
		kam.look_at(p.global_position + Vector3(0, 1.2, 0))
		await get_tree().process_frame
		gecen += dt
		var gx := sk.global_transform
		var satir := "%.3f,%.3f,%.3f,%d" % [gecen, ph, float(ca.s), int(floorf(float(ca.s)))]
		var hs := []
		for y in ["L_", "R_"]:
			hs.append(gx * sk.get_bone_global_pose(sk.find_bone(y + "Hand")).origin)
		var ds := []
		for el: Node3D in [p.rig.elbow_l, p.rig.elbow_r]:
			var w := el.get_node_or_null("Wrist") as Node3D
			ds.append(w.global_position if w else el.global_position)
		for v: Vector3 in hs + ds:
			satir += ",%.4f,%.4f,%.4f" % [v.x, v.y, v.z]
		# Üst kolun gövde eksenine (Hip -> boyun) göre açısı ve dirsek açısı
		var hip := sk.get_bone_global_pose(sk.find_bone("Hip")).origin
		var up := (sk.get_bone_global_pose(sk.find_bone("NeckTwist01")).origin - hip).normalized()
		var ua := []
		var ea := []
		for y in ["L_", "R_"]:
			var sh := sk.get_bone_global_pose(sk.find_bone(y + "Upperarm")).origin
			var e := sk.get_bone_global_pose(sk.find_bone(y + "Forearm")).origin
			var w := sk.get_bone_global_pose(sk.find_bone(y + "Hand")).origin
			ua.append(rad_to_deg((e - sh).normalized().angle_to(-up)))
			ea.append(rad_to_deg((e - sh).normalized().angle_to((w - e).normalized())))
		satir += ",%.1f,%.1f,%.1f,%.1f,%.2f" % [ua[0], ua[1], ea[0], ea[1], float(g._w2)]
		# Basan ayağın basamağa uzaklığı (climb_anim._audit ile aynı kural)
		var cn := int(floorf(float(ca.s)))
		var cp := float(ca.s) - float(cn)
		for pair in 2:
			var fq: float = ca._foot_q(pair, cn, cp)
			var kn: Node3D = p.rig.knee_l if pair == 0 else p.rig.knee_r
			var df := -1.0
			if kn and (fq <= 0.0 or fq >= 1.0):
				var an := kn.get_node_or_null("Ankle") as Node3D
				df = float(ca._rung_dist((an if an else kn).global_transform * CLIMB.SOLE))
			satir += ",%.3f" % df
		f.store_line(satir)
	f.close()
	print("TIRMAN %s yazildi" % m)
	p.queue_free()
	await get_tree().process_frame
