extends RefCounted
## YaraSar: oyuncu yatan ya da oturan birinin bacağını kuşakla sarar (iki E: sar, sıkıca bağla); sargı bacakta kalır.
## Kurulum: await YaraSar.sar(host, hud, player, yarali, {ayar})   (const YaraSar := preload("res://scripts/npc/yara_sar.gd"))
##   İstemler yalnız yaralının yanında çıkar (uzaktaysa hedef onu gösterir). Testte anında sarar.
##   Oyuncu bacağın yanına sokulup çömelir, iki sarış boyunca bakışı bacakta kalır (Stage.egil_bak).
## Ayarlar: hedef, istem (iki yazı); sol (sol bacak); renk (kuşak); yer (diz eklemine göre sargının yüksekliği, m); r (bacak yarıçapı);
##   surer (Callable -> bool: yanlış olunca iş kapanır). Döner: iki sarış da bitti mi (kapandıysa istem ve hedef silinir, false)

const Uzak := preload("res://scripts/npc/uzak_hedef.gd")
const AYAR := {"hedef": "", "istem": ["", ""], "sol": false, "renk": Color("d9cfb8"), "yer": -0.2, "r": 0.082, "surer": Callable()}
const MENZIL := 2.6
const SARIM := 3.0             # her basışta bu kadar tur


static func sar(host: Node, hud: Hud, player: Player, yarali: Node3D, ayar := {}) -> bool:
	var a := AYAR.merged(ayar, true)
	var diz := func() -> Node3D:
		var rg = yarali.get("rig") if is_instance_valid(yarali) else null
		var kn = (rg.knee_l if a["sol"] else rg.knee_r) if rg != null else null
		return kn if is_instance_valid(kn) else null
	var baldir := func() -> Vector3:
		var kn: Node3D = diz.call()
		return kn.to_global(Vector3(0, float(a["yer"]) + 0.04, 0)) if kn else yarali.global_position + Vector3(0, 0.15, 0)
	if String(a["hedef"]) != "":
		hud.set_objective(String(a["hedef"]), yarali, 0.6)
	var tamam := true
	for k in 2:
		tamam = await Uzak.e_bekle(hud, player, baldir, MENZIL, String(a["istem"][k]), {"surer": a["surer"]}) and is_instance_valid(yarali)
		if Uzak.gitti([host, hud, player]):
			return false
		if not tamam:
			break
		var yer: Vector3 = baldir.call()
		if not Stage.fast():
			await Stage.egil_bak(player, yer, 0.75, 1.5, 0.62)
			if Uzak.gitti([host, hud, player, yarali]):
				return false
			player.reach_grab(yer)
			await host.get_tree().create_timer(0.55, false).timeout
			if Uzak.gitti([host, hud, player, yarali]):
				return false
			player.release_grab()
		Audio.sfx("cloth", -8.0, 0.9 if k == 0 else 1.15)
		var kn: Node3D = diz.call()
		if kn:
			Stage.rope_wrap(kn, Vector3(0, float(a["yer"]) + 0.07 * k, 0), float(a["r"]) - 0.004 * k, 0.0, 0.075, SARIM, 0.03, a["renk"], 1.3 * k)
		if not Stage.fast():
			await host.get_tree().create_timer(0.55, false).timeout
			if Uzak.gitti([host, hud, player, yarali]):
				return false
	if String(a["hedef"]) != "":
		hud.set_objective("")
	if tamam and yarali.has_method("emote"):
		yarali.call("emote", "nod")
	return tamam
