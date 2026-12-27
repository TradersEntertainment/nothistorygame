extends Node
## G34b: kadro modellerinin animasyon kliplerinde gövde eğikliği ve baş inişi ölçüsü (iskelet uzayı, dinlenmeye göre).
##   godot --headless --path . res://tests/_ayak34b/klip_olc.tscn -- fatih nihat2 asker_yeniceri
## Her klip için: kalça (Hip) eğimi, omurga (kalça→boyun) eğimi (öne +, derece; yürüyüş doğrultusunda), baş yüksekliği
## (ortalama, en alçak–en yüksek, dinlenmeye göre birim), kalça yüksekliği salınımı.

func _ready() -> void:
	await get_tree().process_frame
	var adlar: Array = []
	for a in OS.get_cmdline_user_args():
		adlar.append(a)
	if adlar.is_empty():
		adlar = ["fatih"]
	for ad in adlar:
		var ps: PackedScene = load("res://assets/models/g/kadro/%s.glb" % ad)
		if ps == null:
			print("YOK ", ad)
			continue
		var m: Node = ps.instantiate()
		add_child(m)
		await get_tree().process_frame
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
		if OS.has_environment("KEMIK"):
			var s := ""
			for i in sk.get_bone_count():
				s += "%d:%s(%d) " % [i, sk.get_bone_name(i), sk.get_bone_parent(i)]
			print(s)
		var hip := sk.find_bone("Hip")
		var bas := sk.find_bone("Head")
		var boyun := sk.find_bone("NeckTwist01")
		if boyun < 0:
			boyun = sk.get_bone_parent(bas)
		var lf := sk.find_bone("L_Foot")
		var rf := sk.find_bone("R_Foot")
		var rh: Vector3 = sk.get_bone_global_rest(hip).origin
		var rb: Vector3 = sk.get_bone_global_rest(bas).origin
		var rn: Vector3 = sk.get_bone_global_rest(boyun).origin
		var rq := Quaternion(sk.get_bone_global_rest(hip).basis.orthonormalized())
		print("MODEL %s hip=%s bas=%s boyun=%s anims=%s" % [ad, rh, rb, rn, ap.get_animation_list()])
		var GA = load("res://scripts/npc/g_ayak.gd")
		print("AYAKBOY %s %s" % [ad, str(GA.ayak_olcu(sk))])
		for an_ad in ap.get_animation_list():
			var an := ap.get_animation(an_ad)
			ap.play(an_ad)
			var n := 64
			var ileri := Vector3.ZERO
			var top_om := Vector3.ZERO
			var top_hq := Vector3.ZERO
			var hy := []
			var by := []
			var oms := []
			var hqs := []
			# ileri: basan ayağın geriye gidişinin tersi (yerinde yürüyüş) ya da kalçanın ilerleyişi
			var lp := Vector3.INF
			var hp0 := Vector3.INF
			for s in n + 1:
				ap.seek(s * an.length / n, true)
				sk.force_update_all_bone_transforms()
				var h := sk.get_bone_global_pose(hip)
				var b := sk.get_bone_global_pose(bas).origin
				var nk := sk.get_bone_global_pose(boyun).origin
				var l := sk.get_bone_global_pose(lf).origin
				if lp != Vector3.INF and l.y < 0.06:
					ileri -= Vector3(l.x - lp.x, 0, l.z - lp.z)
				lp = l
				if hp0 == Vector3.INF:
					hp0 = h.origin
				hy.append(h.origin.y - rh.y)
				by.append(b.y - rb.y)
				oms.append(nk - h.origin)
				hqs.append(Quaternion(h.basis.orthonormalized()) * rq.inverse())
			var ayr := 0.0
			for s2 in 33:
				ap.seek(s2 * an.length / 32, true)
				sk.force_update_all_bone_transforms()
				var a1 := sk.get_bone_global_pose(lf).origin
				var a2 := sk.get_bone_global_pose(rf).origin
				ayr = maxf(ayr, Vector2(a1.x - a2.x, a1.z - a2.z).length())
			print("ADIM %s %s ayak_ayrimi=%.3f kalca_y=%.3f oran=%.2f" % [ad, an_ad, ayr, rh.y, ayr / rh.y])
			var son_h := sk.get_bone_global_pose(hip).origin
			var kok := Vector3(son_h.x - hp0.x, 0, son_h.z - hp0.z)
			if kok.length() > 0.25:
				ileri = kok
			var f := ileri.normalized() if ileri.length() > 0.01 else Vector3.ZERO
			var om_once := rn - rh
			var aci_om := 0.0
			var aci_hq := 0.0
			var by_en := 1e9
			var by_cok := -1e9
			var by_ort := 0.0
			var hy_en := 1e9
			var hy_cok := -1e9
			for i in oms.size():
				var o: Vector3 = oms[i]
				# Öne eğiklik: dikeyden ileri doğrultusuna açı
				aci_om += rad_to_deg(atan2(o.dot(f), o.y)) - rad_to_deg(atan2(om_once.dot(f), om_once.y))
				var q: Quaternion = hqs[i]
				var up := q * Vector3.UP
				aci_hq += rad_to_deg(atan2(up.dot(f), up.y))
				by_en = minf(by_en, by[i]); by_cok = maxf(by_cok, by[i]); by_ort += by[i]
				hy_en = minf(hy_en, hy[i]); hy_cok = maxf(hy_cok, hy[i])
			var k := float(oms.size())
			print("KLIP %s %-16s len=%.2f ileri=%s omurga=%+.1f° kalca=%+.1f° bas_y=%+.3f [%+.3f..%+.3f] kalca_y=[%+.3f..%+.3f] kok=%.2f" % [ad, an_ad, an.length,
				str(f.snapped(Vector3.ONE * 0.01)), aci_om / k, aci_hq / k, by_ort / k, by_en, by_cok, hy_en, hy_cok, kok.length()])
		m.queue_free()
	get_tree().quit()
