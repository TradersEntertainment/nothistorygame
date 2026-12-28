extends "res://scripts/level/bureau.gd"
## Büro'nun kurulum adımları kaç ms
func _o(ad: String, is_: Callable) -> void:
	var t := Time.get_ticks_msec()
	is_.call()
	print("BUROADIM %-10s %6d ms" % [ad, Time.get_ticks_msec() - t])
func _build_env() -> void: _o("env", func() -> void: super._build_env())
func _build_office() -> void: _o("ofis", func() -> void: super._build_office())
func _build_corridor() -> void: _o("koridor", func() -> void: super._build_corridor())
func _build_depot() -> void: _o("depo", func() -> void: super._build_depot())
func _build_desk() -> void: _o("masa", func() -> void: super._build_desk())
func _build_lift() -> void: _o("asansor", func() -> void: super._build_lift())
func _build_rooms() -> void: _o("odalar", func() -> void: super._build_rooms())
func _build_life() -> void: _o("hayat", func() -> void: super._build_life())
func _defight() -> void: _o("defight", func() -> void: super._defight())
func _lod_pass() -> void: _o("lod", func() -> void: super._lod_pass())
func _ofis_ince_ayar(d: Array) -> void: _o("ince_ayar", func() -> void: super._ofis_ince_ayar(d))
func _ready() -> void:
	var t := Time.get_ticks_msec()
	super._ready()
	print("BUROADIM TOPLAM %d ms" % (Time.get_ticks_msec() - t))
	get_tree().quit()
