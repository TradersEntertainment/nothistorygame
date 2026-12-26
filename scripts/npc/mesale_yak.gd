extends RefCounted
## MesaleYak: oyuncu birinin elindeki yanan meşaleyi alır, sönük bir meşaleyi (fener, mangal) onunla yakar; söz bu sırada akar.
## Kurulum: await MesaleYak.yap(host, hud, player, veren, sonuk, {ayar})   (const MesaleYak := preload("res://scripts/npc/mesale_yak.gd"))
##   veren: elinde "Torch" düğümü olan kişi; sonuk: "gece_alevi" metalı alevi kapalı duran düğüm. Testte beklemeden yapar.
## Ayarlar: al, yak ([hedef yazısı, istem]); sozler (hud.soz_akisi satırları, meşale alınınca başlar); bas (sonuk'un köküne göre
##   ateş başı, m); al_r, yak_r (yanaşma, m); isaret (hedef işaretinin yüksekliği)

const Uzak := preload("res://scripts/npc/uzak_hedef.gd")
const AYAR := {"al": ["", ""], "yak": ["", ""], "sozler": [], "bas": 1.9, "al_r": 2.2, "yak_r": 1.7, "isaret": 2.0}
const UZAT := Vector3(-0.05, 0.1, -0.22)      # yakarken eldeki meşalenin öne gidişi (kamera uzayı)
const UZAT_EG := -32.0


static func yap(host: Node, hud: Hud, player: Player, veren: Node3D, sonuk: Node3D, ayar := {}) -> void:
	var a := AYAR.merged(ayar, true)
	var agac := host.get_tree()
	veren.set("look_target", player)
	hud.set_objective(String(a["al"][0]), veren, float(a["isaret"]))
	await Uzak.e_bekle(hud, player, func() -> Vector3: return veren.global_position, float(a["al_r"]), String(a["al"][1]))
	if Uzak.gitti([host, hud, player, veren, sonuk]):
		return
	hud.set_objective("")
	Stage.oyuncu_don(player, veren.global_position + Vector3(0, 1.3, 0), 0.4, 0.3)
	var mes := veren.find_child("Torch", true, false) as Node3D
	if mes:
		player.reach_grab(mes.global_position)
	if not Stage.fast():
		await agac.create_timer(0.45, false).timeout
		if Uzak.gitti([host, hud, player, veren, sonuk]):
			return
	player.release_grab()
	if mes:
		mes.visible = false
	player.show_prop("torch", 600.0)
	if is_instance_valid(player._prop_item):
		player._prop_item.set_meta("tutus_sap", [Vector3(0, -0.09, 0), Vector3.UP])
	player.hand_tuck = true      # boş sağ el kadrajdan iner
	if veren.has_method("emote"):
		veren.call("emote", "nod")
	hud.set_objective(String(a["yak"][0]), sonuk.global_position + Vector3(0, float(a["isaret"]), 0))
	if not (a["sozler"] as Array).is_empty():
		hud.soz_akisi(a["sozler"], {"is": true})      # E meşalenindir, sözü geçmez
	await Uzak.e_bekle(hud, player, func() -> Vector3: return sonuk.global_position, float(a["yak_r"]), String(a["yak"][1]))
	if Uzak.gitti([host, hud, player, sonuk]):
		return
	hud.set_objective("")
	# Elde yanan meşale eğilip başa uzanır, ateş değince tutuşur
	var es := player._prop_item as Node3D
	if is_instance_valid(es) and not Stage.fast():
		Stage.oyuncu_don(player, sonuk.global_position + Vector3(0, float(a["bas"]), 0), 0.35, 0.35)
		await agac.create_timer(0.35, false).timeout
		if Uzak.gitti([host, hud, player, sonuk, es]):
			return
		var y0 := es.position
		var tw := es.create_tween()
		tw.tween_property(es, "position", y0 + UZAT, 0.35).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(es, "rotation_degrees:x", UZAT_EG, 0.35)
		tw.tween_interval(0.3)
		tw.tween_property(es, "position", y0, 0.4).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(es, "rotation_degrees:x", 0.0, 0.4)
		await agac.create_timer(0.5, false).timeout
		if Uzak.gitti([host, hud, player, sonuk]):
			return
	Audio.sfx("fuse_burn", -12.0, 1.4)
	Audio.sfx_at("fire_crackle", sonuk, -8.0, 1.2)
	Night.mesaleler(sonuk, true)
