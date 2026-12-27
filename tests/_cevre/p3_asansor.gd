extends Node3D
## Asansöre yürüyerek binilebiliyor mu: kapı açıkken oyuncu üç ayrı yerden kabine yürür, durduğu yer ve değdiği gövde yazılır.
##   bassiz.sh res://tests/_cevre/p3_asansor.tscn
var player: Player
var hud: Hud
var bureau: Bureau


func _ready() -> void:
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	bureau = Bureau.new()
	add_child(bureau)
	player.global_position = Vector3(0.8, 0.05, -34)
	player.frozen = false
	await get_tree().create_timer(4.0).timeout
	await bureau.open_lift()
	await get_tree().create_timer(0.3).timeout
	for z: float in [-34.0, -33.4, -34.6, -31.5, -29.0]:
		player.global_position = Vector3(0.8 if z < -33.0 else -1.2, 0.05, z)
		player.velocity = Vector3.ZERO
		await get_tree().physics_frame
		player.face(bureau.to_global(Bureau.LIFT_IN) + Vector3(0, 1.5, 0))
		Input.action_press("move_forward")
		var deg := {}
		for i in 150:
			await get_tree().physics_frame
			for k in player.get_slide_collision_count():
				var c := player.get_slide_collision(k)
				if c.get_normal().y < 0.6 and c.get_collider() != null:
					deg[str((c.get_collider() as Node).get_path()) + " " + str(c.get_position().snappedf(0.01))] = true
			if bureau.in_cabin(player):
				break
		Input.action_release("move_forward")
		print("P3 ASANSOR z=%.1f son=%s kabinde=%s" % [z, str(player.global_position.snappedf(0.01)), bureau.in_cabin(player)])
		for d: String in deg.keys().slice(0, 6):
			print("   degdi ", d)
	get_tree().quit()
