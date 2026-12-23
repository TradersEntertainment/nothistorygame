extends Node3D
## İkinci göz (C): BattleExtras. --iz: eski/yeni konum izi (GDERI_SERIT0=1 ile bire bir aynı olmalı); --karisik: yaylım, top siperi,
## düello gizlemesi ve vurulma rastgele karışınca sonunda çömelik / kalkanı havada kalan var mı, yatan ayağa kalkıyor mu

const ESKI := "res://tests/_onar/C_eski_be.gd"
const YENI := "res://scripts/level/battle_extras.gd"


func _kur(ad: String, n: int, tohum: int) -> Node3D:
	var bx: Node3D = load(ad).new()
	add_child(bx)
	bx.set("flat", true)
	bx.set("hit_every", 0.0)
	bx.call("populate", Vector3(-14, 0, 0), Vector3(14, 0, 0), 4.0, n, 0, 0, tohum)
	return bx


func _ready() -> void:
	get_tree().current_scene = self
	if "--iz" in OS.get_cmdline_user_args():
		await _iz()
	elif "--vur" in OS.get_cmdline_user_args():
		await _vur()
	else:
		await _karisik()
	get_tree().quit()


func _iz() -> void:
	var izler := []
	for ad: String in [ESKI, YENI, ESKI, YENI]:
		seed(1)
		var bx := _kur(ad, 8, 11)
		var iz := PackedVector3Array()
		var hiz := []
		for i in 900:
			await get_tree().process_frame
			for r: Dictionary in bx.get("_runners"):
				iz.append((r["p"] as Node3D).global_position)
				if i == 899:
					hiz.append(snappedf(r["speed"], 0.001))
		izler.append(iz)
		print("IZ %s son hizlar %s" % [ad.get_file(), str(hiz)])
		bx.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	for c: Array in [[0, 1], [0, 2], [1, 3], [2, 3]]:
		var fark := -1
		var en := 0.0
		for i in izler[c[0]].size():
			en = maxf(en, izler[c[0]][i].distance_to(izler[c[1]][i]))
			if fark < 0 and not izler[c[0]][i].is_equal_approx(izler[c[1]][i]):
				fark = i / 8
		print("IZ kosu %d-%d ayni=%s ilk fark karesi=%d en cok %.4f m" % [c[0], c[1], str(fark < 0), fark, en])


func _karisik() -> void:
	for ad: String in ([ESKI] if "--eski" in OS.get_cmdline_user_args() else [YENI]):
		var kal_c := 0
		var kal_k := 0
		var dirilen := 0
		var yatan := 0
		for tur in 3:
			var rg := RandomNumberGenerator.new()
			rg.seed = 100 + tur
			var bx := _kur(ad, 10, 50 + tur)
			var hepsi: Array = (bx.get("_runners") as Array).map(func(r): return r["p"])
			await get_tree().process_frame
			var t := 0.0
			var gizli := {}
			while t < 24.0:
				await get_tree().process_frame
				var d := get_process_delta_time()
				t += d
				var rs: Array = bx.get("_runners")
				if rs.is_empty():
					break
				if rg.randf() < d / 0.6:
					bx.call("_siner", (rs[rg.randi() % rs.size()]["p"] as Node3D).global_position)
				if rg.randf() < d / 5.0 and t < 18.0:
					bx.get_script().cover_briefly(self, 1.5)
				if rg.randf() < d / 3.0 and hepsi.size() - rs.size() < 4:
					bx.call("_hit", rs[rg.randi() % rs.size()])
				if rg.randf() < d / 2.0:
					var p: Person = rs[rg.randi() % rs.size()]["p"]
					if not gizli.has(p):
						p.visible = false
						p.process_mode = Node.PROCESS_MODE_DISABLED
						gizli[p] = t + rg.randf_range(0.5, 4.0)
				for p: Person in gizli.keys():
					if t > gizli[p] or t > 20.0:
						p.visible = true
						p.process_mode = Node.PROCESS_MODE_INHERIT
						gizli.erase(p)
			# Durulur: yeni yaylım yok; süren siperler biter
			for i in int(6.0 / get_process_delta_time()):
				await get_tree().process_frame
			var rs2: Array = bx.get("_runners")
			for r: Dictionary in rs2:
				var p: Person = r["p"]
				kal_c += int(p.rig.activity == "crouch")
				kal_k += int(p.rig.shield_node != null and p.rig.arm_shield == null and p.has_meta("armed"))
			for p: Person in hepsi:
				if not rs2.any(func(r): return r["p"] == p):
					yatan += 1
					dirilen += int(p.rig.activity != "dead")
			bx.queue_free()
			await get_tree().process_frame
		print("KARISIK %s: comelik kalan=%d kalkani havada kalan=%d | yatan=%d, bunlardan ayakta pozda=%d" % [ad.get_file(), kal_c, kal_k, yatan, dirilen])


## Siper sürerken vurulan: siper, düşüşün ortasında ya da yattıktan hemen sonra biterse yerde ölü pozunda kalmalı
func _vur() -> void:
	for ad: String in [ESKI, YENI]:
		var son := []
		for sinmis: bool in [false, true]:
			for ge: float in [0.1, 0.3, 0.45, 0.7]:
				var bx := _kur(ad, 5, 5)
				await get_tree().process_frame
				var r: Dictionary = (bx.get("_runners") as Array).filter(func(q): return (q["p"] as Person).rig.arm_shield != null)[0]
				var p: Person = r["p"]
				if sinmis:
					bx.call("_siner", p.global_position)
				bx.get_script().cover_briefly(self, 1.0)
				await get_tree().create_timer(ge, false).timeout
				bx.call("_hit", r)
				await get_tree().create_timer(2.0, false).timeout
				son.append("%s%.2f:%s" % ["sinmis " if sinmis else "", ge, p.rig.activity])
				bx.queue_free()
				await get_tree().process_frame
		print("VUR %s %s" % [ad.get_file(), str(son)])
