extends "res://tests/_cevre/k2_oyna.gd"
## 21 baştan sona oyuncu gibi. yol: "sus" | "kac"

func _oyna(yol: String) -> void:
	ad = "k21_" + yol
	ara = 0.0
	await evre(["take"], 60.0)
	await bekle(1.0)
	await al("acilis")
	var kap: Vector3 = ch._sira_kap[1].global_position + Vector3(-0.5, 0, 0)
	await git(kap + Vector3(-0.4, 0, 1.2), 0.3)
	await bak(kap + Vector3(0, 0.1, 0))
	await al("siradaki kaplar")
	await e()
	await bekle(0.5)
	await al("yigin elde")
	pl.face(Vector3(-12, 1.4, 7))
	await bekle(0.3)
	await al("yigin elde ileri")
	var m: Vector3 = ch.mine
	print("K2 lagim=%s" % m)
	if yol == "grant":
		await git(m + Vector3(6, 0, -1.0), 0.5)
		await e()
		await bekle(1.0)
		ch._bos_t = 200.0
		ara = 1.5
		while not (ch.cam != null and ch.cam.active):      # Grant'e bakarak ardından gider
			await get_tree().process_frame
			if sn() > 200.0:
				break
			var gp: Vector3 = ch.grant.global_position
			if not pl.frozen:
				pl.face(gp + Vector3(0, 1.0, 0))
			if Vector2(gp.x - pl.global_position.x, gp.z - pl.global_position.z).length() > 3.2 and not pl.frozen:
				Input.action_press("move_forward")
			else:
				Input.action_release("move_forward")
		Input.action_release("move_forward")
		await buyuk("kap")
		await bekle(2.0)
		return
	if m.x > 0.0:
		await git(Vector3(-4, 0, 10.5), 0.6)
		await git(Vector3(13.5, 0, 10.5), 0.6)
	await git(m + Vector3(-5.5 * signf(m.x), 0, -1.5), 0.5)
	await e()
	await bekle(0.9)
	await al("soguk kap")
	await git(m + Vector3(-1.0 * signf(m.x), 0, -0.6), 0.6)
	await e()
	await bekle(0.6)
	pl.face(m + Vector3(0, 0.3, 0))
	ara = 2.0
	var t := 0.0
	while ch.cam == null and t < 40.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	pl.face((ch.bowls[-1]["node"] as Node3D).global_position)
	await bekle(1.0)
	ch.cam.done = true
	await evre(["kuyu"], 60.0)
	ara = 0.0
	await bekle(1.0)
	await al("kuyu")
	await buyuk("kuyu")
	var ag: Vector3 = ch._kuyu.inis()
	await git(ag + (pl.global_position - ag).normalized() * 0.8, 0.4)
	await bak(ch._kuyu.bakis())
	await al("kuyu ici")
	await bak(ch._kuyu.to_global(Vector3(-0.69, 0.6, 3.05)))
	await e()
	await evre(["tunnel"], 20.0)
	await bekle(1.6)
	await al("tunel")
	await git(ch.TUN + Vector3(0, 0, -14.6), 0.4)
	await bak(ch._face.global_position + Vector3(0, 1.2, 0))
	await al("yuz istem")
	await e()
	await bekle(0.15)
	await al("E sonrasi")
	ara = 1.3
	soz_sn = 0.0
	await evre(["yuz"], 40.0)
	await buyuk("mirko")
	Input.action_press("move_back")
	await bekle(1.0)
	Input.action_release("move_back")
	pl.face(ch.miner.global_position.lerp(ch.jan.global_position, 0.3) + Vector3(0, 1.4, 0))
	ara = 3.0
	soz_sn = 13.0
	await evre(["karar"], 90.0)
	await bekle(0.8)
	await buyuk("karar")
	await sec(1 if yol == "kac" else 0)
	ara = 1.4
	soz_sn = 4.0
	if yol == "kac":
		await bekle(0.5)
		await git(ch.TUN + Vector3(-0.1, 0, -8.2), 0.4)
		while ch._cali == null:
			await get_tree().process_frame
	else:
		while ch._cali == null:
			await get_tree().process_frame
	# geri çekiliş: yüzü ağza dönük
	await git(ch.TUN + Vector3(-0.1, 0, -8.0), 0.4)
	await evre(["cap"], 90.0)
	ara = 0.0
	soz_sn = 6.0
	await bekle(1.5)
	await al("oda")
	await buyuk("oda")
	await git(ch._harita_yer() + Vector3(-0.3, 0, 1.0), 0.35, 6.0)
	await bak(ch._harita_yer())
	await al("harita")
	await e()
	await bekle(1.4)
	await al("harita bakis")
	await git(ch.kasim.global_position + Vector3(0.4, 0, 1.5), 0.3, 6.0)
	await bak(ch.kasim.global_position + Vector3(0, 1.0, 0))
	await al("kasim istem")
	await buyuk("kasim")
	await e()
	ara = 4.0
	soz_sn = 2.0
	await sec(0 if yol == "kac" else 1, 40.0)
	await sec(0 if yol == "kac" else 1, 60.0)
	if yol == "kac":
		ara = 1.0
	await evre(["isaret"], 90.0)
	ara = 0.0
	soz_sn = 5.0
	await bekle(1.2)
	if yol != "kac":
		await git(ch._harita_yer() + Vector3(-0.3, 0, 1.0), 0.35, 6.0)
		await bak(ch._harita_yer())
		while not ch._isaret_acik:
			await get_tree().process_frame
		await al("isaret bas")
		for i in 4:
			await e()
			await bekle(0.5)
		await buyuk("harita_son")
	else:
		await bak(ch.CAP + Vector3(-0.6, 0.4, -1.0))
		await buyuk("tabure")
		await bak(ch._harita_yer())
		ara = 1.2
	await evre(["cikis"], 60.0)
	if yol == "kac":
		await buyuk("harita_son")
	ara = 0.0
	await git(ch.CAP + Vector3(-1.6, 0, -1.7), 0.35, 8.0)
	await bak(ch.CAP + Vector3(-1.8, 1.2, -2.9))
	await al("cikis istem")
	await e()
	await bekle(0.6)
	await al("kapi")
	await bekle(2.0)
	await al("sayfa")
