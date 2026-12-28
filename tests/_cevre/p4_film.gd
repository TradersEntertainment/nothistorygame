extends "res://tests/_cevre/kurcala.gd"
## Oyuncu filmi, bölüm oyuncuyu kendisi yürütürken (move_mode "script") başa karışmaz: yakalanıp götürülürken bot kafayı hedefe
## çeviriyor, film oyuncunun gördüğünü değil geriye bakan bir baş gösteriyordu.

func _ready() -> void:
	if surucu:
		super()
		return
	# kurcala sürücüyü kendi betiğinden yaratıyor: burada bu betikten yaratılır
	var r: Node = (get_script() as GDScript).new()
	r.surucu = true
	r.name = "Kurcala"
	get_tree().root.add_child.call_deferred(r)
	r.kos.call_deferred()


func _bak(nokta: Vector3, k := 0.2) -> void:
	if pl.move_mode != "script":
		super(nokta, k)
