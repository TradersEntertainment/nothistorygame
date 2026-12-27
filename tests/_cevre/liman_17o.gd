extends "res://scripts/chapter17o.gd"
## bassiz.sh: 17o'nun ışık ve gözcülük anı görüntüsüz: oyuncu ışığa bakar, gemiyi arar; önüne giren topçu çekiliyor mu

func _ready() -> void:
	super()
	_izle()


func _izle() -> void:
	Engine.time_scale = 4.0
	var u := 0.0
	var son := ""
	while is_inside_tree():
		await get_tree().process_frame
		u += get_process_delta_time()
		var cekilen := 0
		for s in crew + [topcu]:
			if is_instance_valid(s) and s.has_meta("cekiliyor"):
				cekilen += 1
		var h := "faz=%s hedef=%s istem=%s isik=%s cekilen=%d" % [phase, str(hud.get("_hedef_ham")).left(40), hud.prompt_text(), lantern.visible if lantern else "-", cekilen]
		if h != son:
			son = h
			print("%.1f p=%s olcek=%.2f %s" % [u, player.global_position.snapped(Vector3.ONE * 0.1), lantern.scale.x if lantern else 0.0, h])
		if hud.get("line_open"):
			var e := InputEventAction.new()
			e.action = "interact"
			e.pressed = true
			Input.parse_input_event(e)
			await get_tree().process_frame
			await get_tree().process_frame
			e = InputEventAction.new()
			e.action = "interact"
			Input.parse_input_event(e)
		if phase == "intro" and not player.frozen:
			player.global_position = GUN + Vector3(2.0, 0.05, -0.9)
		if phase == "watch":
			player.global_position = GUN + Vector3(2.6, 0.05, -2.4)
			player.face(coco_boat.global_position + Vector3(0, 1, 0))
			if u > 400.0 or _spotted:
				break
		if phase == "drill":
			break
	print("BITTI u=%.0f faz=%s" % [u, phase])
	get_tree().quit()
