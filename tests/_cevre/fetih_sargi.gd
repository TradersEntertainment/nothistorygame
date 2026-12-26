extends Node
## YaraSar "surer": sarılmayan yarada süre dolunca istem ve hedef siliniyor mu, sonra E hiçbir şey başlatmıyor mu (başsız)

const YaraSar := preload("res://scripts/npc/yara_sar.gd")

func _ready() -> void:
	_dene.call_deferred()


func _dene() -> void:
	var pl := Player.new()
	add_child(pl)
	var hud := Hud.new()
	add_child(hud)
	var s := Soldier.new(Color("b3262d"), "stand", "azap")
	add_child(s)
	s.global_position = Vector3(0, 0, -1.2)
	for i in 6:
		await get_tree().process_frame
	var acik := [true]
	var sonuc := ["surer"]
	var is_ := func() -> void:
		sonuc[0] = str(await YaraSar.sar(self, hud, pl, s, {"hedef": "HEDEF", "istem": ["SAR", "SIK"], "surer": func() -> bool: return acik[0]}))
	is_.call()
	for i in 8:
		await get_tree().process_frame
	print("SARGI acikken istem='%s' hedef='%s' sonuc=%s autotest=%s" % [hud.prompt_text(), hud.get("_hedef_ham"), sonuc[0], GameState.autotest])
	acik[0] = false
	for i in 4:
		await get_tree().process_frame
	print("SARGI kapaninca istem='%s' hedef='%s' sonuc=%s" % [hud.prompt_text(), hud.get("_hedef_ham"), sonuc[0]])
	Input.action_press("interact")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("interact")
	print("SARGI E'den sonra istem='%s' comelme=%s" % [hud.prompt_text(), pl.get("_duck")])
	get_tree().quit()
