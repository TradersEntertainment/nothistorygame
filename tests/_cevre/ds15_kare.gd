extends Node
## kapak.sh 15 --kod ile: fesi 1453'te çıkarmış, kaftanı olan Tolga'nın pazartesi kartı (HUD'uyla). Diğer sahneler tuşla geçilir.
var ch: Node
var _gec := true
var _is := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.flags["fez"] = false
	GameState.flags["has_kaftan"] = true
	Engine.time_scale = 5.0
	ch.hud.line_shown.connect(_soz)
	print("DS15 basladi T=%s final=%s" % [ch.T, ch.final_id])

func _process(_d: float) -> void:
	if _gec:
		if Input.is_action_pressed("advance"):
			Input.action_release("advance")
		elif Engine.get_process_frames() % 3 == 0:
			Input.action_press("advance")

func _soz(k: String) -> void:
	print("DS15 soz ", k)
	if _is or not (k.begins_with("D15_S_") or k in ["D15_O_IDK", "D15_O_DOCS"]):
		return
	_is = true
	_gec = false
	Input.action_release("advance")
	Engine.time_scale = 1.0
	await get_tree().create_timer(1.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/ds15_%s.jpg" % k, 0.94)
	print("KAPAK ds15 %s kaftan=%s" % [k, ch.hud.tolga_wears_kaftan()])
	if k.begins_with("D15_O_"):
		get_tree().quit()
		return
	Engine.time_scale = 5.0
	_gec = true
	_is = false
