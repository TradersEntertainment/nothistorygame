extends "res://scripts/chapter38o.gd"
## 38o'nun gerçek _explore döngüsü, dünyasız: yalnız HUD, oyuncu, merdiven ve düz bir sur yolu (görüntüsüz sınama hızlı açılsın)


func _ready() -> void:
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	var w := SiegeField.new()
	add_child(w)
	w.add_to_group(MapView.GROUP)
	world = w
	var yer := StaticBody3D.new()
	var bic := CollisionShape3D.new()
	var kutu := BoxShape3D.new()
	kutu.size = Vector3(80, 1, 20)
	bic.shape = kutu
	yer.add_child(bic)
	yer.position = Vector3(0, WALK_Y - 0.5, WALL_Z)
	add_child(yer)
	var foot := Vector3(-6.0, DECK, WALL_Z - 25.0)
	var top := Vector3(foot.x, WALK_Y + 0.4, WALL_Z - 2.3)
	ladder = _merdiven((top - foot).length(), rad_to_deg(atan2((top - foot).z, (top - foot).y)), foot)
	ladder.position = foot
	ladder.rotation.y = PI
	add_child(ladder)
	player.global_position = Vector3(-6.0, WALK_Y + 0.05, WALL_Z + 1.0)


func _process(_d: float) -> void:
	pass


func _run() -> void:
	pass
