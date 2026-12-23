extends Node
## Kitten türeyen malzemelere kitin ışık satırını taşır (ozel_s3.gd esle). Saniyede bir, değişmediyse boş döner.
const DUNYA := "yok"                  # düğüm betiği: kanca çağırmaz
const S3 := preload("res://scripts/world/ist/semt/ozel_s3.gd")
var _t := 0.0
var _son := ""


func _process(dt: float) -> void:
	_t -= dt
	if _t <= 0.0:
		_t = 1.0
		_son = S3.esle(_son)
