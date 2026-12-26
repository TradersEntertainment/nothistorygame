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
		# Omuz yerinin seçenekleri: [sol, ileri], el
		var om: Dictionary = ch._omuz.a
		var asil := [om["yer"][0], om["el"], om["dirsek"]]
		var no := 0
		for q: Array in [asil, [Vector2(0.48, 0.18), Vector3(-0.04, -0.20, -0.40), asil[2]], [Vector2(0.5, 0.12), Vector3(-0.12, -0.38, -0.38), asil[2], 1],
				[Vector2(0.48, 0.16), Vector3(-0.04, -0.42, -0.36), Vector3(-0.3, 0.4, 0.1), 1]]:
			om["ik"] = q.size() < 4
			om["yer"][0] = q[0]
			om["el"] = q[1]
			om["dirsek"] = q[2]
			await bekle(0.7)
			await buyuk("omuz_s%d" % no)
			no += 1
		om["yer"][0] = asil[0]
		om["el"] = asil[1]
		om["dirsek"] = asil[2]
		om["ik"] = true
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
