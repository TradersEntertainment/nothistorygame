extends "res://tests/_cevre/k2_oyna.gd"
## 36b oyuncu gibi. yol: "kurtar" (Leon omuzda döner) | "birak" (kapıya koşar, bekler, E ile bırakır) | "sure" (kapıda süre dolar)

func _dovus() -> void:
	await evre(["fight"], 60.0)
	await al("emir")
	await bekle(0.7)
	await al("kazicilar bakar")
	await bekle(1.0)
	await al("kacarlar 1")
	await bekle(0.8)
	await al("kacarlar 2")
	await buyuk("kacis")
	await bekle(1.4)
	await al("azaplar gelir")
	await bekle(2.5)
	await bak(ch.MANTLETS[1] + Vector3(0, 1.3, 2))
	await al("carpisma 1")
	await bekle(4.0)
	await al("carpisma 2")
	var u := 0.0
	while ch.phase == "fight" and u < 80.0:
		await bekle(0.5)
		u += 0.5
		if is_instance_valid(ch._melee):
			for f in ch._melee.foes:
				if is_instance_valid(f) and f.alive():
					f.hp = minf(f.hp, 6.0)
		if u == 3.0:
			await al("carpisma 3")

## Yanan kalkanın yüzündeki sert çapraz çizgi hangi ışıktan: tek tek kapatıp bakılır
func _cizgi() -> void:
	await bekle(0.6)
	await buyuk("cizgi0")
	var yon: Array = []
	var nokta: Array = []
	for n in ch.find_children("*", "Light3D", true, false):
		if n is DirectionalLight3D:
			yon.append(n)
			print("K2 YON %s golge=%s uz=%.1f don=%s guc=%.2f" % [n.get_path(), n.shadow_enabled, n.directional_shadow_max_distance, n.rotation_degrees, n.light_energy])
		elif n.is_visible_in_tree() and n.global_position.distance_to(pl.global_position) < 14.0:
			nokta.append(n)
			print("K2 NOKTA %s golge=%s menzil=%.1f guc=%.2f yer=%s" % [n.get_path(), n.shadow_enabled, n.get("omni_range") if "omni_range" in n else 0.0, n.light_energy, n.global_position])
	for n in ch._mantlets[2].find_children("*", "GeometryInstance3D", true, false):
		print("K2 AG %s %s" % [n.get_path(), n.is_visible_in_tree()])
	var gy: Array = yon.map(func(l): return l.shadow_enabled)
	for l in yon:
		l.shadow_enabled = false
	await bekle(0.2)
	await buyuk("cizgi1_golgesiz")
	for i in yon.size():
		yon[i].shadow_enabled = gy[i]
		yon[i].visible = false
	await bekle(0.2)
	await buyuk("cizgi2_aysiz")
	for l in yon:
		l.visible = true
	for l in nokta:
		l.visible = false
	await bekle(0.2)
	await buyuk("cizgi3_noktasiz")
	for l in nokta:
		l.visible = true
	var hm: bool = pl.hand.visible
	pl.camera.visible = false
	await bekle(0.2)
	await buyuk("cizgi4_elsiz")
	pl.camera.visible = true
	pl.hand.visible = hm
	await bekle(0.2)


func _oyna(yol: String) -> void:
	ad = "k36_" + yol
	kes = "home"
	ara = 0.0
	soz_sn = 0.0 if yol == "kurtar" else 2.5
	while pl.frozen or ch.phase != "cross":
		await get_tree().process_frame
	await bekle(1.2)
	await al("acilis")
	await git(ch._kusam.global_position, 1.3, 10.0)
	await bak(ch._kusam.global_position + Vector3(0, 0.6, 0))
	await al("kusam")
	await e()
	await bekle(1.6)
	await al("kusandi")
	await git(ch._kopru_once() + Vector3(0.6, 0, -1.6), 0.4, 12.0)
	await bak(ch.giust.global_position + Vector3(0, 1.5, 0))
	await al("kopru basi")
	if yol == "kurtar":
		var t := 0.0
		while not ch._cikildi and t < 60.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		await al("G_02")
		await bekle(3.0)
		await al("geciyorlar")
		await buyuk("gecis")
		await bekle(3.0)
	await git(ch._kopru_sonra(), 0.6, 30.0)
	await al("ova")
	await git(Vector3(ch.LANE_X + 0.8, 0, ch.CROSS_Z + 1.2), 0.5, 10.0)
	await al("siper onu")
	await bak(ch.MANTLETS[1] + Vector3(0, 1.3, 3))
	await bekle(2.0)
	await al("bekleyis")
	await _dovus()
	await evre(["burn"], 60.0)
	await al("yakma emri")
	await bekle(1.6)
	await al("mesaleci")
	var w := 0.0
	while ch._torch == null and w < 20.0:
		await get_tree().process_frame
		w += get_process_delta_time()
	await al("devir")
	await bekle(0.6)
	await al("elde")
	for i in [2, 0, 1]:
		var m: Vector3 = ch.MANTLETS[i]
		await git(m + Vector3(0, 0, -1.7), 0.4, 15.0)
		await bak(m + Vector3(0, 1.0, 0))
		await bekle(0.2)
		await e()
		await bekle(0.25)
		await al("yak %d" % i)
		if yol == "sure" and i == 2:
			await _cizgi()
		if i != 1:
			await bak(Vector3(ch.LANE_X - 1.0, ch.O.y + 1.0, ch.TRENCH_Z))
			await al("isler")
			if yol != "kurtar":
				await bekle(2.5)
				await bak(Vector3(ch.LANE_X - 3.8, ch.O.y + 1.1, ch.TRENCH_Z - 2.7))
				await al("kalkan sirasi %d" % i)
				await buyuk("sira%d" % i)
				await bak(ch._kufeler[0].global_position + Vector3(0, 0.4, 0))
				await al("kufe %d" % i)
	await bekle(0.95)
	await al("mesale atilir")
	await evre(["photo"], 20.0)
	await git(Vector3(ch.LANE_X + 3.6, 0, ch.MANTLETS[1].z + 0.6), 0.5, 12.0)
	await git(Vector3(ch.LANE_X + 1.6, 0, ch.TRENCH_Z - 1.1), 0.4, 12.0)
	await bak(ch._mantlets[1].global_position + Vector3(2.6, 2.6, -5.0))
	await bekle(0.8)
	await al("foto")
	await buyuk("foto")
	await foto()
	await evre(["retreat"], 40.0)
	for i in 4:
		await bekle(0.8)
		await al("davul %d" % i)
	# Yanan orta kalkanın çevresinden (düz yürüyünce arkasında takılıyordu)
	await git(Vector3(ch.LANE_X + 3.6, 0, ch.MANTLETS[1].z + 0.6), 0.5, 12.0)
	await git(Vector3(ch.LANE_X + 3.4, 0, ch.MANTLETS[1].z - 1.6), 0.5, 12.0)
	if yol != "kurtar":
		await git(ch._kopru_sonra(), 0.6, 20.0)
		await bak(ch.leon.global_position + Vector3(0, 0.6, 0))
		await al("Leon arkada")
		await git(ch._kopru_once(), 0.6, 20.0)
		await git(ch.TOPLAN + Vector3(0.6, 0, 0.3), 0.4, 12.0)
		await git(ch.RETURN + Vector3(1.2, 0, 0.0), 0.4, 8.0)
		await git(ch.RETURN + Vector3(0.2, 0, 0.1), 0.4, 8.0)
		await al("kapida")
		var z := 0.0
		while not ch._kapi_acik and z < 20.0:
			await get_tree().process_frame
			z += get_process_delta_time()
		await al("karar hedefi")
		await bak(ch.RETURN + Vector3(0, 1.1, -0.6))
		await al("kapi istem")
		if yol == "birak":
			await e()
		else:
			await bak(ch.leon.global_position + Vector3(0, 1.0, 0))
			for i in 14:
				await bekle(3.0)
				await al("sure %d" % i)
				if ch.phase != "retreat":
					break
	else:
		await bak(ch.leon.global_position + Vector3(0, 0.6, 0))
		await al("Leon yerde")
		await git(ch.leon.global_position, 1.2, 8.0)
		await bak(ch.leon.global_position + Vector3(0, 0.3, 0))
		await al("Leon istem")
		await e()
		for i in 3:
			await bekle(0.4)
			await al("kalkar %d" % i)
		await bekle(0.6)
		pl.face(ch._kopru_sonra() + Vector3(0, 1.3, 0))
		await bekle(0.7)
		await buyuk("omuz1")
		ara = 1.4
		await git(ch._kopru_sonra(), 0.5, 25.0)
		await buyuk("omuz2")
		await bak(Vector3(ch.LANE_X, ch.O.y + 1.2, ch.TRENCH_Z))
		await bekle(7.0)
		await buyuk("arkada")
		await git(ch._kopru_once(), 0.5, 25.0)
		await git(ch.TOPLAN + Vector3(0.6, 0, 0.3), 0.4, 12.0)
		await git(ch.RETURN + Vector3(1.2, 0, 0.0), 0.4, 8.0)
		await git(ch.RETURN + Vector3(0.2, 0, 0.1), 0.4, 8.0)
	await evre(["home"], 20.0)
	ara = 0.0
	await bekle(2.6)
	await al("iceride")
	await bekle(2.5)
	await al("iceride 2")
