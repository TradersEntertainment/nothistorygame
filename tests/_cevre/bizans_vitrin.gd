extends ByzCity
## Hızlı bakış: hub'ın yalnız göğü, döşemesi ve sarayı (şehir, dünya, kalabalık yok). bizans_kare.gd "v" bölümü.
var saat := "gunduz"


func _ready() -> void:
	_build_sky()
	_build_ground()
	_build_palace()
	preload("res://scripts/world/ist/bizans_ic_kit.gd").hali(self, EMPEROR_POS + Vector3(3.1, 0.012, 0))
	_build_cell()
	_build_council()
	_build_chancery()
	if saat == "gece":
		make_night()
	elif saat == "aksam":
		make_sunset()
	Look.refresh(_we)


func _process(_d: float) -> void:
	pass
