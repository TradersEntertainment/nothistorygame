extends "res://tests/_cevre/k2_oyna.gd"
## 22 oyuncu gibi. yol: "isabet" (iki isabet) | "karisik" (erken, olukta, kolonyalı erken) | "bos" (bir fıçı alıp oyalanır)
## | "kolonya" (şişe kapağa dökülür, erken bırakılan fıçı yanarak gider; sonra ikinci fıçıda oyalanır)

## Şişe dökme (Dok) ayarları yan yana: önüne deneme fıçısı konur, her ayar bir kez döker
func _dok_dene() -> void:
	var on := -pl.global_basis.z
	var b := Node3D.new()
	ch.add_child(b)
	b.scale = Vector3.ONE * 0.8
	ch._powder_barrel(b)
	b.global_position = Vector3(pl.global_position.x, ch.WALK_Y, pl.global_position.z) + Vector3(on.x, 0, on.z).normalized() * 0.6
	var kapak := b.global_position + Vector3(0, 0.66, 0)
	pl.frozen = true
	await Stage.oyuncu_don(pl, kapak, 0.4, 2.0)
	var i := 0
	for v: Dictionary in [{}, {"egim": 0.34}, {"uzan": 0.85}, {"egim": 0.0, "yuk": 0.1}]:
		pl.show_prop("cologne", 3.6)
		preload("res://scripts/player/dok.gd").kur(pl, kapak, {"iz": b}.merged(v))
		await bekle(1.9)
		await buyuk("dok%d" % i)
		await bekle(2.4)
		i += 1
	b.queue_free()
	pl.frozen = false


func _fici() -> void:
	var al := ch.BARRELS + Vector3(0.7 * (3 - ch.barrels_left), 0, -0.3) as Vector3
	await git(al + Vector3(-1.0, 0, 0.1), 0.3, 12.0)
	await bak(al + Vector3(0, 0.5, 0))
	await e()
	await git(ch.CHUTE + Vector3(0.1, 0, -1.0), 0.3, 14.0)
	await bak(ch.CHUTE + Vector3(0, 0.5, 0))

func _at(f: float, ad_: String) -> void:
	var t := 0.0
	while ch._anlatim and t < 40.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	await al(ad_ + " istem")
	await e()
	await bekle(0.5)
	await al(ad_ + " fitil bas")
	while ch._fuse >= 0.0 and ch._fuse < f - 0.02:
		await get_tree().process_frame
	if ad_ == "1":
		await buyuk("fitil")
	else:
		await al(ad_ + " fitil son")
	if f < 1.0:
		await e()
	for i in 14:
		await bekle(0.2)
		await al(ad_ + " yuvar")
		if ch.phase != "barrels":
			break

func _oyna(yol: String) -> void:
	ad = "k22_" + yol
	ara = 0.0
	soz_sn = 0.0
	while pl.frozen:
		await get_tree().process_frame
	await bekle(1.6)
	await al("acilis")
	if yol == "isabet":
		var mz := Vector3(ch.SAFAK_X, 0, ch.sur.dis_yol_on_z()) as Vector3
		await git(mz, 0.4, 8.0)
		await bak(ch.TOWER + Vector3(0, 7, 0))
		await al("kule")
		await buyuk("safak")
		await bekle(5.5)
		await bak(ch.TOWER + Vector3(0, 0.4, -7.0))
		await al("dolgu")
		await bekle(2.0)
		await al("dolgu2")
		await buyuk("safak2")
	if yol == "kolonya":
		ek = ""
		if not GameState.has_item("cologne"):
			GameState.bag.append("cologne")
	soz_sn = 2.0
	await evre(["barrels"], 90.0)
	soz_sn = 4.5
	await bekle(1.4)
	await al("gece")
	if yol == "kolonya":
		await _dok_dene()
		await _fici()
		var u := 0.0
		var h: Hud = ch.hud
		while not h._choice_box.visible and u < 60.0:
			await get_tree().process_frame
			u += get_process_delta_time()
		await al("kolonya secimi")
		await sec(0)
		for j in 7:
			await bekle(0.6)
			await al("dokuyor")
			if j in [1, 3]:
				await buyuk("sise%d" % j)
		while pl.frozen:
			await get_tree().process_frame
		await git(ch.CHUTE + Vector3(0.1, 0, -1.0), 0.3, 14.0)
		await bak(ch.CHUTE + Vector3(0, 0.5, 0))
		await _at(0.2, "1")
		await bekle(1.5)
		await al("kolonyali vardi")
		await buyuk("kolonyali")
		while pl.frozen and ch.phase == "barrels":
			await get_tree().process_frame
	if yol in ["bos", "kolonya"]:
		await _fici()
		ch._bos_t = 119.0
		var t := 0.0
		ara = 1.0
		while ch.phase == "barrels" and t < 60.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		ara = 0.0
		for j in 16:
			await bekle(0.6)
			await al("adam fici")
		await buyuk("adam")
		await foto()
		await bekle(2.0)
		return
	var plan := {"isabet": [0.55, 0.55], "karisik": [0.2, 1.0, 0.2]}[yol] as Array
	var i := 0
	for f: float in plan:
		i += 1
		await _fici()
		if i == 1:
			await al("olukta soz surerken")
		await _at(f, str(i))
		if i == 1 and yol == "isabet":
			await bekle(2.5)
			await al("tutustu")
			await buyuk("birinci")
			await bekle(3.0)
			pl.face(ch.TOWER + Vector3(0, 9, 0))
			await bekle(2.2)
			await al("su dokenler")
		var t := 0.0
		while pl.frozen and ch.phase == "barrels" and t < 25.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		if ch.phase != "barrels":
			break
	await bekle(2.0)
	pl.face(ch.TOWER + Vector3(0, 6, 0))
	await al("yanan 1")
	await bekle(5.0)
	pl.face(ch.TOWER + Vector3(0, 6, 0))
	await al("yanan 2")
	await buyuk("yanan")
	if yol == "karisik":
		for j in 14:
			await bekle(0.5)
			await al("adam fici")
		await buyuk("adam")
	await foto()
	await bekle(2.0)
	await al("foto")
	pl.face(ch.giust.global_position + Vector3(0, 1.5, 0))
	await bekle(2.5)
	await al("son")
