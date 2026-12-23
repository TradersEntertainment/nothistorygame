extends Node3D
## Göz hizası kamera yeri arar (başsız): semt başına iki sokak noktası, iki ayrı yön; önü 12 m'den açık, 2,5 m'den yakın engel yok.
##   godot --headless --path . res://docs/_kanit_semt/s3/arac/kamera_sec.tscn -- out=DOSYA
const L := {
	"sfendone": [-619, -501, "Sfendone"], "hormisdas": [-420, -800, "Hormisdas"], "bukoleon": [-150, -700, ""],
	"kontoskalion": [-941, -650, "Kontoskalion"], "vlanga": [-1628, -368, "Vlanga"], "langa": [-2300, -560, ""],
	"aksaray": [-2477, -85, "Aksaray"], "xerolophos": [-3419, -640, "Xerolophos"], "mokios": [-3600, -330, ""],
	"kyparission": [-3300, 330, "Kyparission"], "psamathia": [-3950, -740, "Psamathia"], "studios": [-4368, -1400, "Studios"],
	"mese_gb": [-3950, -1150, ""], "altin_kapi": [-4700, -1560, ""], "suru_dibi": [-2900, -780, "deniz suru"]}
var cam: Camera3D
var dunya: Node3D


func _ready() -> void:
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.global_position = Vector3(-1000, 60, 150)
	IstDunya.butce_us = 250000
	IstSehir.on_pisirme = false
	dunya = IstDunya.build(self, false, cam.global_position)
	dunya.izle = cam
	_calis.call_deferred()


func _calis() -> void:
	await get_tree().process_frame
	var o := {}
	for ad: String in L:
		var q: Array = L[ad]
		var c := IstGeo.w2(q[0], q[1])
		var a := _aday(c, q[2])
		var sec: Array = []
		for x: Array in a:
			var ok := true
			for s: Array in sec:
				if (x[0] as Vector2).distance_to(s[0]) < 22.0 or (x[1] as Vector2).dot(s[1]) > 0.6:
					ok = false
			if not ok or not await _acik(x):
				continue
			sec.append(x)
			if sec.size() == 3:
				break
		o[ad] = []
		for s: Array in sec:
			var r := IstGeo.real(s[0].x, s[0].y)
			var b: Vector2 = s[0] + s[1] * 24.0
			var rb := IstGeo.real(b.x, b.y)
			o[ad].append({"goz": [snappedf(r.x, 0.1), snappedf(r.y, 0.1), 1.7], "bak": [snappedf(rb.x, 0.1), snappedf(rb.y, 0.1), 2.6], "yer": s[3], "tur": s[4], "uzak": roundi(s[0].distance_to(c))})
		print("KAMSEC %s aday=%d %s" % [ad, a.size(), JSON.stringify(o[ad])])
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			FileAccess.open(a.trim_prefix("out="), FileAccess.WRITE).store_string(JSON.stringify(o, " "))
	print("KAMSEC BITTI")
	get_tree().quit(0)


func _aday(c: Vector2, mah: String) -> Array:
	var sk := IstSehir.sokak
	var ev: Array = []
	for h: Dictionary in sk.houses:
		if (h["c"] as Vector2).distance_to(c) < 200.0:
			ev.append(h["c"])
	var cand: Array = []
	for s: Dictionary in sk.streets:
		var pl: PackedVector2Array = s["pts"]
		for i in pl.size() - 1:
			var boy := pl[i].distance_to(pl[i + 1])
			if boy < 0.5:
				continue
			var d := (pl[i + 1] - pl[i]) / boy
			for k in maxi(1, int(boy / 5.0)):
				var q := pl[i] + d * (k * 5.0 + 1.0)
				var uz := q.distance_to(c)
				if uz > 130.0 or IstGeo.su(q.x, q.y):
					continue
				var m := IstGeo.mahalle(q.x, q.y)
				var uy := mah == "" or String(m["ad"]).contains(mah)
				if not uy and uz > 45.0:
					continue
				for sg: float in [1.0, -1.0]:
					var dd: Vector2 = d * sg
					var gor := 0.0
					while gor < 40.0:
						var r := q + dd * (gor + 2.0)
						if not (sk.cell(r.x, r.y) in [0, 1]):
							break
						gor += 2.0
					if gor < 10.0:
						continue
					var n := 0
					for e: Vector2 in ev:
						var v := e - q
						var l := v.length()
						if l > 5.0 and l < 60.0 and v.dot(dd) > l * 0.78:
							n += 1
					cand.append([q, dd, minf(gor, 30.0) / 30.0 + minf(n, 14) / 14.0 - uz / 130.0 + (0.6 if uy else 0.0), String(m["ad"]), String(s["tur"])])
	cand.sort_custom(func(a, b): return a[2] > b[2])
	return cand.slice(0, 260)


func _acik(a: Array) -> bool:
	var q: Vector2 = a[0]
	var d: Vector2 = a[1]
	cam.global_position = Vector3(q.x, maxf(IstGeo.h(q.x, q.y), 0.0) + 1.7, q.y)
	cam.look_at(cam.global_position + Vector3(d.x, 0.03, d.y) * 10.0, Vector3.UP)
	IstDunya.butce_us = 3000000
	for i in 2:
		await get_tree().process_frame
	var s := IstSehir.active
	s._last_cam = Vector3.INF
	for k in 200:
		s._process(0.0)
		if s._queue.is_empty():
			break
	await get_tree().physics_frame
	await get_tree().physics_frame
	var uzay := get_world_3d().direct_space_state
	var top := 0.0
	for y: float in [-28.0, -14.0, 0.0, 14.0, 28.0]:
		for eg: float in [-3.0, 6.0]:
			var v := -cam.global_basis.z.rotated(Vector3.UP, deg_to_rad(y))
			v = (v + Vector3(0, tan(deg_to_rad(eg)), 0)).normalized()
			var h := uzay.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + v * 40.0))
			var l := 40.0 if h.is_empty() else cam.global_position.distance_to(h["position"])
			if l < 2.6 and eg > 0.0:
				return false
			top += l
	return top / 10.0 > 12.0
