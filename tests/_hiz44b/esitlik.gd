extends Node
## HIZ A2–A5: saklanan değerler eskisiyle bit bit aynı mı (başsız: godot --headless --path . res://tests/_hiz44b/esitlik.tscn
## -- parca=A2a|A2b|A4|A3; parçasız hepsi)
const Eski := preload("res://tests/_hiz44b/sur_set_eski.gd")
const N := 10000
var _hata := 0

func _say(ad: String, fark: int, n: int) -> void:
	_hata += fark
	print("ESITLIK %s nokta=%d fark=%d %s" % [ad, n, fark, "TAMAM" if fark == 0 else "BOZUK"])


func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1453
	var parca := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("parca="):
			parca = a.trim_prefix("parca=")
	# A2: SurSet zemin soruları
	for kip: Array in [["mesoteikhion", false], ["mesoteikhion", true]]:
		if parca != "" and parca != ("A2b" if kip[1] else "A2a"):
			continue
		var e = Eski.yeni(kip[0], kip[1])
		var y := SurSet.yeni(kip[0], kip[1])
		var f := 0
		for i in N:
			var x := r.randf_range(-70.0, 70.0)
			var z := r.randf_range(-5.0, 60.0)
			if i % 3 == 0:
				z = r.randf_range(e.hendek_z0() - 3.0, e.hendek_z1() + 2.0)
			if e.zemin_y(x, z) != y.zemin_y(x, z):
				f += 1
		_say("A2 zemin_y %s" % str(kip), f, N)
		var ds := 0
		for ad: String in ["teras_y", "hendek_z0", "hendek_z1", "hendek_dip_y", "ova_y", "ova_z0", "teras", "dolgu_ust", "ova_ofs"]:
			if var_to_bytes(e.call(ad)) != var_to_bytes(y.call(ad)):
				ds += 1
		if var_to_bytes(e.gecisler()) != var_to_bytes(y.gecisler()):
			ds += 1
		_say("A2 degerler %s" % str(kip), ds, 10)
		var ky := 0
		for i in 300:
			var a := Vector3(r.randf_range(-60, 60), 0, r.randf_range(40, 120))
			var b := Vector3(r.randf_range(-40, 40), 0, 18.0)
			var pe: Array = e.kosu_yolu(a, b)
			var py: Array = y.kosu_yolu(a, b)
			if var_to_bytes(pe) != var_to_bytes(py):
				ky += 1
			# A5: parça boyu saklı yol yürüyüşü
			var boy := Assault._poly_len(py)
			var ass := Assault.new()
			var satir := [a, b, 4.0, 0.0, py, boy, Assault._parca_boylari(py)]
			for k in 21:
				if ass._run_pos(satir, k / 20.0) != _eski_yer(satir, k / 20.0):
					ky += 1
			ass.free()
		_say("A2 kosu_yolu + A5 _run_pos %s" % str(kip), ky, 300)
	if parca in ["", "A4"]:
		_a4(r)
	if parca in ["", "A3"]:
		_a3()
	print("ESITLIK SONUC %s" % ("GECTI" if _hata == 0 else "KALDI %d" % _hata))
	get_tree().quit(0 if _hata == 0 else 1)


func _a4(r: RandomNumberGenerator) -> void:
	# A4: SiegeField.surf; düz alanlar değişince saklı köşeler silinmeli
	for kur: Array in [[[], -0.03, 0.0, [], false], [[], -0.03, 0.0, [], true], [[Rect2(-120, 40, 200, 160)], 1.5, 0.0, [], true],
			[[Rect2(-60, 60, 90, 90)], 4.0, 30.0, [], true], [[Rect2(-60, 60, 90, 90)], 4.0, 30.0, [Rect2(-40, 80, 40, 40)], true], [[], -0.03, 0.0, [], false]]:
		SiegeField.flat_rects = kur[0]
		SiegeField.flat_y = kur[1]
		SiegeField.flat_blend = kur[2]
		SiegeField.blend_rects = kur[3]
		SiegeField.world_on = kur[4]
		var f := 0
		for i in N:
			var x := r.randf_range(-760.0, 760.0)
			var z := r.randf_range(20.0, 930.0)
			var e: float = SiegeField.ground(x, z) if z < 36.0 else LowPoly.surface_y(x, z, -SiegeField.EXT, SiegeField.EXT, 36.0, 900.0, 56, 36, SiegeField.ground)
			if e != SiegeField.surf(x, z):
				f += 1
		_say("A4 surf duz=%d blend=%.0f dunya=%s" % [(kur[0] as Array).size(), kur[2], kur[4]], f, N)


func _a3() -> void:
	# A3: gizlenen kaynağın çarpışması en geç 1 sn'de kapanır, görünen 1 sn'de açılır
	var ww := WorldWalk.new()
	ww.set_physics_process(false)
	ww.body = StaticBody3D.new()
	add_child(ww.body)
	var kay: Array[Node3D] = []
	for i in 6000:
		if i % 40 == 0:
			var m := MeshInstance3D.new()
			add_child(m)
			kay.append(m)
		ww._src[ww.body.create_shape_owner(ww.body)] = kay[kay.size() - 1]
	ww.done = true
	for dt: float in [0.004, 0.016, 0.05, 0.2]:
		for gizli in [true, false]:
			for k in kay:
				k.visible = not gizli
			var t := 0.0
			var kalan := 1
			while kalan > 0 and t < 3.0:
				ww._process(dt)
				t += dt
				kalan = 0
				for own: int in ww._src:
					if ww.body.is_shape_owner_disabled(own) != gizli:
						kalan += 1
						break
			_say("A3 dt=%.3f gizli=%s sure=%.2f" % [dt, gizli, t], 0 if t <= 2.0 * WorldWalk.SYNC_TUR + dt and kalan == 0 else 1, 1)
	ww.free()


func _eski_yer(r: Array, t: float) -> Vector3:
	var path: Array = r[4]
	var want := clampf(t, 0.0, 1.0) * float(r[5])
	for k in path.size() - 1:
		var a: Vector3 = path[k]
		var b: Vector3 = path[k + 1]
		var l := a.distance_to(b)
		if want <= l or k == path.size() - 2:
			return a.lerp(b, clampf(want / maxf(l, 0.001), 0.0, 1.0))
		want -= l
	return path[path.size() - 1]
