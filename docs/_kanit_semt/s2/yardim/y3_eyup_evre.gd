extends RefCounted
## Çekim denemesi: 31o'nun ikinci evresinin sahnesini kurar (chapter31o.gd _eyup_phase'in kuruluş adımları; konuşma yok)
static func kur(kok: Node3D, grup: String) -> void:
	if grup != "31o":
		return
	kok.get("_stage").free()
	for i in 3:
		await kok.get_tree().process_frame
	var s := Node3D.new()
	kok.set("_stage", s)
	kok.add_child(s)
	kok.call("_day_env", s, Vector3(-30, 160, 0))
	Horn.build(s, 150.0, Rect2(-40, -60, 80, 60), Vector2.ZERO, 3101, true, true)
	World1453.build(s, "eyup", [Rect2(-Horn.WORLD_E, -Horn.WORLD_E, Horn.WORLD_E * 2.0, Horn.WORLD_E + 140.0)], false)
	kok.call("_build_eyup")
	print("CEK EVRE eyup kuruldu")
static func isik(_k: String, _w: Variant, _g: Variant) -> void:
	pass
static func son(_k: Node, _g: String) -> void:
	pass
