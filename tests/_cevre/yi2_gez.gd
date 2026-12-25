extends Node
## Geçici (yeni İstanbul 2): düzeltilen yerlerin göz hizası kareleri; yükseklik koşu anındaki araziden okunur
var ch: Node
var sec := ""

# [ad, tür (i: şehir öğesi, o: ordugâh öğesi, w: dünya), kimlik, göz (y: yerden), bakış (y: yerden), fov]
const L := [
	["ven2", "i", "halic_venedik", Vector3(14, 1.9, 2), Vector3(36, 2.5, 27), 62.0],
	["rih2", "i", "galata_rihtim", Vector3(30, 9, 30), Vector3(0, 1, 0), 70.0],
	["ters1", "i", "galata_tersane", Vector3(17, 3.2, 17), Vector3(0, 1.5, 0), 72.0],
	["ters2", "i", "galata_tersane", Vector3(-15, 2.0, -16), Vector3(0, 1.5, 0), 72.0],
	["per2", "i", "peribleptos", Vector3(16, 3.0, 20), Vector3(0, 1.0, 6), 72.0],
	["psa2", "i", "psamathia", Vector3(9, 1.8, 17), Vector3(0, 1.0, 8), 72.0],
	["psa3", "i", "psamathia", Vector3(18, 2.2, 8), Vector3(9, 0.6, 0), 72.0],
	["bag2", "i", "bag", Vector3(-1, 1.8, 11.5), Vector3(-1, 0.8, 0), 72.0],
	["bag3", "i", "bag", Vector3(-9, 5, 13), Vector3(0, 0, 0), 72.0],
	["kho3", "i", "khora", Vector3(-30, 2.2, 32), Vector3(-22, 1.0, 22), 72.0],
	["kho4", "i", "khora", Vector3(4, 1.8, 20), Vector3(-6, 1.5, -10), 72.0],
	["rev2", "w", "aya", Vector3(-6, 1.8, 57), Vector3(0, 3.6, 51), 62.0],
	["ane3", "i", "anemas", Vector3(26, 5, 26), Vector3(0, 5, 0), 70.0],
	["kap_alt", "i", "altin_kapi", Vector3(13, 2.0, 28.5), Vector3(0, 4.0, 20), 78.0],
	["kap_alt2", "i", "altin_kapi", Vector3(10, 4.0, 60), Vector3(0, 6, 20), 60.0],
	["kap_peg", "i", "pege", Vector3(11, 2.0, 28.5), Vector3(0, 4.0, 20), 78.0],
	["kap_rom", "i", "romanos", Vector3(11, 2.0, 28.5), Vector3(0, 3.0, 20), 78.0],
	["kap_kha", "i", "kharisios", Vector3(14, 3.0, 28.5), Vector3(0, 7.0, 20), 82.0],
	["paz2", "o", "pazar", Vector3(-12, 1.8, 0), Vector3(2, 1.2, 5), 70.0],
	["mut2", "o", "mutfak_otag", Vector3(-6, 1.8, 6), Vector3(0, 0.8, 1), 70.0],
	["ahi2", "o", "ahir_otag", Vector3(-10, 2.4, 7), Vector3(0, 1.0, 1), 70.0],
	["mes2", "o", "mescit", Vector3(-10, 2.0, -8), Vector3(0, 1.6, 0), 70.0],
	["sah2", "o", "sahi_top", Vector3(9, 2.2, -11), Vector3(-1, 1.0, -19), 70.0],
	["har3", "w", "", Vector3(-2341, 1.8, -289), Vector3(-2347, 2.6, -300), 72.0],
	["har4", "w", "", Vector3(-2370, 1.8, -290), Vector3(-2364, 1.6, -300), 72.0],
	["har5", "w", "", Vector3(-2392, 1.8, -288), Vector3(-2398, 2.0, -300), 72.0],
	["kul1", "i", "marmara_suru_78", Vector3(-20, 101.6, 26), Vector3(-32, 102.0, 6), 70.0],
	["asp1", "i", "aspar", Vector3(-46, 1.8, 34), Vector3(-35, 1.5, 26), 74.0],
	["isk2", "w", "abs", Vector3(-1002, 14, -1196), Vector3(-1028, 4, -1178), 60.0],
	["zin3", "w", "abs", Vector3(-28, 9, -292), Vector3(-54, 5, -262), 60.0],
]


static func kos(b: Node, s := "") -> void:
	load("res://tests/_cevre/yi2_kur.gd").kur(b)
	var n = load("res://tests/_cevre/yi2_gez.gd").new()
	n.ch = b
	n.sec = s
	b.get_tree().root.add_child(n)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var kp := get_tree().current_scene
	var pl: Node3D = ch.get("player")
	var cam := Camera3D.new()
	cam.far = 3000.0
	if pl and pl.camera:
		cam.cull_mask = pl.camera.cull_mask
		cam.attributes = pl.camera.attributes
	get_tree().root.add_child(cam)
	kp._c = cam
	await get_tree().create_timer(3.0).timeout
	var s = IstSehir.active
	if s == null:
		print("YI2GEZ sehir yok")
		get_tree().quit()
		return
	var X: Transform3D = (s as Node3D).global_transform
	for k: Array in L:
		if sec != "" and not (sec.split(",") as Array).has(k[0]):
			continue
		var t := Transform3D()
		var bul := String(k[1]) == "w"
		if String(k[2]) == "aya":
			t = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)
		if k[1] == "i":
			for it: Dictionary in s.items + s.hat_items:
				if String(it["id"]) == k[2]:
					t = Transform3D(Basis(Vector3.UP, float(it["yaw"])), it["pos"])
					bul = true
					break
		elif k[1] == "o":
			for it: Dictionary in IstOrdugah.plan():
				if String(it["id"]) == k[2]:
					t = Transform3D(Basis(Vector3.UP, float(it["yaw"])), Vector3((it["pos"] as Vector2).x, 0, (it["pos"] as Vector2).y))
					bul = true
					break
		if not bul:
			print("YI2GEZ yok ", k[0])
			continue
		var p := []
		for v: Vector3 in [k[3], k[4]]:
			var w := t * Vector3(v.x, 0, v.z)
			w.y = v.y if k[2] == "abs" else (v.y - 100.0 if v.y > 90.0 else IstGeo.h(w.x, w.z) + v.y)
			p.append(X * w)
		_koy(cam, pl, p[0], p[1])
		await get_tree().create_timer(6.0 if k[1] != "w" else 5.0).timeout
		print("YI2GEZ %s goz=%s zemin=%.2f taban=%.2f" % [k[0], X.affine_inverse() * (p[0] as Vector3), (X.affine_inverse() * (p[0] as Vector3)).y - (k[3] as Vector3).y, t.origin.y])
		await kp._cek("y_" + String(k[0]), p[0], p[1], float(k[5]), ch)
	print("YI2GEZ bitti")
	get_tree().quit()


func _koy(cam: Camera3D, pl: Node3D, a: Vector3, b: Vector3) -> void:
	cam.global_position = a
	cam.look_at(b)
	cam.current = true
	if pl:
		pl.frozen = true
		pl.global_position = a - Vector3(0, 1.6, 0)
