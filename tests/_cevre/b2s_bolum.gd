extends "res://tests/_cevre/b2s_eski.gd"
## b2s denemesi için bölüm: giriş ve düşüş atlanır, yüzme gerçek kodla koşar.
var deneme_yol := ""

func _run() -> void:
	pass

func _plunge() -> void:
	_stow(true)
	player.global_position = _water(level.swim_start())
	player.floating = true
	player.face(level.swim_start() + Vector3(-10, 1.5, -60))

func _to_shore() -> void:
	deneme_yol = "shore"
	await _swim_free(_water(_shore_water(_shore_landing())), "shore")

func _to_chain() -> void:
	deneme_yol = "chain"
	await _swim_free(_water(level.chain_point() + Vector3(1.5, 0, 1.5)), "chain")
