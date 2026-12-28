extends "res://scripts/level/monday.gd"
## Pazartesi caddesinin kurulum adımları kaç ms (15. bölümün ortasındaki yükleme)
func _o(ad: String, is_: Callable) -> void:
	var t := Time.get_ticks_msec()
	is_.call()
	print("PZT %-10s %6d ms" % [ad, Time.get_ticks_msec() - t])
func _build_env() -> void: _o("env", func() -> void: super._build_env())
func _build_city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	_o(" zemin", func() -> void: Durak.zemin(self))
	_o(" cephe", func() -> void: Durak.cepheler(self, rng))
	_o(" cami", func() -> void: Durak.cami(self, Vector3(-104.0, 0, 1.6)))
	for k in 3:
		_o(" araba%d" % k, func() -> void: Durak.araba(self, Vector3(9.0 * k, 0, 4.15), 0.0, Color("8f1f1c"), k % 2, "34 KRN 26"))
	for k in 3:
		_o(" cinar%d" % k, func() -> void: Scenery.BitkiKit.ornek(self, "cinar", Vector3(6.0 * k, 0.1, 6.3), rng.randf_range(4.6, 5.8), 0, 0.0))
	_o(" dip", func() -> void: _agac_dibi(Vector3(3, 0.135, 6.3)))
	for k in 2:
		_o(" lamba%d" % k, func() -> void: Durak.Mutfak.esya(self, "istanbul2026/istanbul2026_sokak_lambasi", Vector3(4.0 * k, 0.13, 5.7), Vector3(0.62, 4.6, 0.62), 0.0))
func _build_stop() -> void: _o("durak", func() -> void: super._build_stop())
func _build_office() -> void: _o("ofis", func() -> void: super._build_office())
func _build_commuters() -> void: _o("yolcu", func() -> void: super._build_commuters())


func _ready() -> void:
	var t := Time.get_ticks_msec()
	super._ready()
	print("PZT TOPLAM %d ms parca=%d" % [Time.get_ticks_msec() - t, find_children("*", "", true, false).size()])
	print("PZT OFIS ", Ofis.say)
	load("res://scripts/world/ist/sokak.gd").onbellek_bekle()
	get_tree().quit()
