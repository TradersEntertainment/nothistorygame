extends RefCounted
## Karşılıklı konuşma oyuncu serbestken sürer (yirmi otuz saniye kıpırdayamadan dinliyordu). Sıra ve ses değişmez; oyuncu
## uzaklaşırsa sıradaki söz onu bekler, hedef "yanına dön" der. Biterken oyuncu yine kişinin yanındadır ve donar (seçim gelebilir).
## sozler: [[konuşan, anahtar], [konuşan, anahtar, Callable (satır başlarken)]]. Test botunda eski sıra: donuk, tek tek.

static func soyle(ch: Node, kim: Node3D, sozler: Array, menzil := 5.5) -> void:
	var hud: Hud = ch.get("hud")
	var player: Player = ch.get("player")
	if GameState.autotest:
		await hud.soz_akisi(sozler)
		return
	var ad := ""
	for s: Array in sozler:
		if ad == "" and s[0] != "SPK_TOLGA":
			ad = hud.tr(s[0])
	var hedef_vardi: bool = str(hud.get("_hedef_ham")) != ""      # dönünce bölümün kendi hedefi yalnız önceden varsa geri gelir
	player.frozen = false
	var son := [false]
	var ak := func() -> void:
		await hud.soz_akisi(sozler, {"konusan": kim, "menzil": menzil, "birakilmaz": true})
		son[0] = true
	ak.call()
	var uzak := false
	while not son[0] or uzak:
		await hud.get_tree().process_frame
		if not is_instance_valid(ch) or not ch.is_inside_tree():
			return
		var simdi: bool = is_instance_valid(kim) and player.global_position.distance_to(kim.global_position) > menzil + (0.0 if uzak else 0.6)
		if simdi == uzak:
			continue
		uzak = simdi
		if uzak:
			hud.set_objective(hud.tr("UI_OBJ_SOZ_BITMEDI") % ad, kim, 1.9)
		elif hedef_vardi and ch.has_method("_update_objective"):
			ch.call("_update_objective")
		else:
			hud.set_objective("")
	player.frozen = true
	player.odak_yenile()      # donukken odak boşalır: serbest kalınca istem yeniden yazılır
