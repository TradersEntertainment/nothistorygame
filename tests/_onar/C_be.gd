extends Node3D
## C ekibi: BattleExtras eski/yeni. --hiz: koşanların hızı zamanla sürünüyor mu, iç içe geçme; --siper: top siperi ile yaylım siniş

const ESKI := "res://tests/_onar/C_eski_be.gd"
const YENI := "res://scripts/level/battle_extras.gd"


func _kur(ad: String, n: int, boy: float, en: float, tohum: int) -> Node3D:
	var bx: Node3D = load(ad).new()
	add_child(bx)
	bx.set("flat", true)
	bx.set("hit_every", 0.0)
	bx.call("populate", Vector3(-boy * 0.5, 0, 0), Vector3(boy * 0.5, 0, 0), en, n, 0, 0, tohum)
	return bx


func _ready() -> void:
	if "--siper" in OS.get_cmdline_user_args():
		await _siper()
	else:
		await _hiz()
	get_tree().quit()


func _hiz() -> void:
	var sn := 20.0
	for d: Array in [[10, 24.0, 2.0, 11], [8, 32.0, 2.2, 3718]]:
		for ad: String in [ESKI, YENI]:
			var bx := _kur(ad, d[0], d[1], d[2], d[3])
			var rs: Array = bx.get("_runners")
			var ilk := {}
			for r: Dictionary in rs:
				ilk[r["p"]] = float(r["speed"])
				(r["p"] as Node).process_mode = Node.PROCESS_MODE_DISABLED
			await get_tree().process_frame
			var t := 0.0
			var yakin := 0
			var yol := 0.0
			var enaz := INF
			var son := {}
			for r: Dictionary in rs:
				son[r["p"]] = (r["p"] as Node3D).global_position
			var kesit := []
			while t < sn:
				await get_tree().process_frame
				t += get_process_delta_time()
				for i in rs.size():
					var p: Node3D = rs[i]["p"]
					yol += p.global_position.distance_to(son[p])
					son[p] = p.global_position
					for j in range(i + 1, rs.size()):
						var u: float = p.global_position.distance_to((rs[j]["p"] as Node3D).global_position)
						enaz = minf(enaz, u)
						yakin += int(u < 0.4)
				if kesit.size() < int(t / 10.0):
					kesit.append(snappedf(yol / rs.size() / 10.0, 0.01))
					yol = 0.0
			var oran := 0.0
			var enk := INF
			for r: Dictionary in rs:
				oran += float(r["speed"]) / ilk[r["p"]] / rs.size()
				enk = minf(enk, float(r["speed"]) / ilk[r["p"]])
			print("HIZ %s n=%d boy=%.0f son hiz/ilk ort=%.2f en_az=%.2f  onar sn'de gercek hiz m/sn=%s  0,4 m'den yakin kare*cift=%d en yakin=%.2f" % [
				ad.get_file(), d[0], d[1], oran, enk, str(kesit), yakin, enaz])
			bx.queue_free()
			await get_tree().process_frame


func _siper() -> void:
	get_tree().current_scene = self
	for ad: String in [ESKI, YENI]:
		var bx := _kur(ad, 8, 30.0, 6.0, 5)
		var rs: Array = bx.get("_runners")
		for i in 3:
			await get_tree().process_frame
		var a: Dictionary = {}
		var b: Dictionary = {}
		for r: Dictionary in rs:
			if (r["p"] as Person).rig.arm_shield != null:
				if a.is_empty():
					a = r
				elif b.is_empty():
					b = r
		var pa: Person = a["p"]
		var pb: Person = b["p"]
		bx.call("_siner", pa.global_position)
		await get_tree().process_frame
		var once := "%s siper=%.1f" % [pa.activity, float(a["siper"])]
		bx.get_script().cover_briefly(self, 1.0)
		await get_tree().create_timer(0.3).timeout
		var ara := "%s kalkan_ust=%s" % [pa.activity, str(pa.rig.arm_shield == null)]
		pb.visible = false                                  # düelloya ayaklandı (Melee._raise)
		pb.process_mode = Node.PROCESS_MODE_DISABLED
		await get_tree().create_timer(1.2).timeout
		pb.process_mode = Node.PROCESS_MODE_INHERIT
		pb.visible = true
		await get_tree().create_timer(1.0).timeout
		print("SIPER %s sinmis: once [%s] siperde [%s] sonra [%s, kalkan_ust=%s, x yolu acik=%s] | gizlenen: [%s, kalkan_ust=%s]" % [ad.get_file(), once, ara,
			pa.activity, str(pa.rig.arm_shield == null), str(float(a.get("siper", 0.0)) <= 0.0), pb.activity, str(pb.rig.arm_shield == null)])
		var kalan := 0
		for r: Dictionary in rs:
			kalan += int((r["p"] as Person).activity == "crouch")
		print("SIPER %s comelik kalan=%d" % [ad.get_file(), kalan])
		bx.queue_free()
		await get_tree().process_frame
