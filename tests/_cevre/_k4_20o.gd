extends Node
## 20o'nun gece akınını tüfek sahnesini beklemeden kurar (hucum_say.gd "betik")
func kur(ch: Node, pl: Node3D) -> void:
	for i in 3:
		ch.yikim.ilerle(ch.sur.gedik() + Vector3(0, 4.0, 1.3))
	ch.set("hits", 3)
	ch.set("_outcome", "20O.1")
	ch._make_night()
	ch._akin_kur()
	pl.set("global_position", Vector3(5.0, ch.sur.ova_y() + 0.1, ch.sur.ova_z0() + 6.0))
	await get_tree().create_timer(4.0).timeout
	ch._akin_kos()
