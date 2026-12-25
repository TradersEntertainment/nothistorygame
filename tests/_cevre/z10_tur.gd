extends "res://scripts/chapter10z.gd"
## 10z'nin girişi ve menüsü atlanmış hâli: doğrudan ocak başı, sonra yangın ya da ziyafet (z10_sur sürer)
static var sen := "yangin"

func _run() -> void:
	hud.set_fade(0.0)
	if sen == "yangin":      # ilk yemek çoktan yandı: ilk kazan taşınca yangın başlar (kısa koşu)
		_menu.assign([1, 1, 1])
		_burnt = 1
	else:
		_menu.assign([1, 2, 2])
	player.global_position = TOLGA_AT + Vector3(0, 0.1, 0)
	player.face(kadri.global_position + Vector3(0, 1.5, 0))
	await get_tree().create_timer(0.3).timeout
	if sen == "yangin":
		await _cooking()
	else:
		_good = 3
		_main_good = true
	if _burnt >= 2:
		await _fire()
	else:
		await _feast()
	await _end_chapter()
