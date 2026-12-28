extends "res://tests/_cevre/kurcala.gd"
## Oyuncu filmi, bölüm oyuncuyu kendisi yürütürken (move_mode "script") başa karışmaz: yakalanıp götürülürken bot kafayı hedefe
## çeviriyor, film oyuncunun gördüğünü değil geriye bakan bir baş gösteriyordu.

func _bak(nokta: Vector3, k := 0.2) -> void:
	if pl.move_mode != "script":
		super(nokta, k)
