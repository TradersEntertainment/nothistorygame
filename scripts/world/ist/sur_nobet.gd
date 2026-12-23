extends "res://scripts/npc/spear_loop.gd"
## Haliç surunun mızraklısı (18B, yeni set): burada merdiven dayayan yok; ortak döngünün aşağı dürtmesi ve taş atması mızrağı dolu korkuluğun
## taşından geçiriyordu. Nöbetçi mızrağı dik tutar, bakışını ağır ağır gezdirir. Yalnız hareket; öbür bölümlerin SpearLoop'u değişmez.

var taban := INF
var bakis := 0.30


func _next(p: Person) -> void:
	if taban == INF:
		taban = _yaw
	_t = 0.0
	_state = "watch"
	_dur = randf_range(2.5, 6.0)
	_yaw = taban + randf_range(-bakis, bakis)
	p.rig.activity = ""
