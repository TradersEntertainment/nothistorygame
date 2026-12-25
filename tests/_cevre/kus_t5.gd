extends Node
# Görüntüsüz ölçüm: savaş alanı ağlarının kuruluş süresi

func _o(ad: String, f: Callable) -> void:
	var t := Time.get_ticks_usec()
	f.call()
	print("KUS sure %s %.0f ms" % [ad, (Time.get_ticks_usec() - t) / 1000.0])


func _ready() -> void:
	var SA = load("res://scripts/level/savas_alani.gd")
	var NA = load("res://scripts/level/nature.gd")
	var MO = load("res://scripts/level/moloz.gd")
	var d := Node3D.new()
	add_child(d)
	_o("islemci_olcusu", func() -> void:
		var x := 0.0
		for i in 1000000:
			x += sin(i))
	_o("torba_ag", func() -> void: SA.torba_ag(0); SA.torba_ag(1))
	_o("yontma_kaya4", func() -> void:
		for i in 4:
			NA._yontma_kaya(i, AABB(Vector3(-0.5, -0.3, -0.45), Vector3(1.0, 0.6, 0.9))))
	_o("duvar_parcalari", func() -> void: MO.duvar_parcalari())
	_o("toprak_set", func() -> void: MO.toprak_set(d, 5.2, 1.75, 2.0, Vector3.ZERO, Color("5e4c36"), 31, false))
	_o("siper_onu", func() -> void: SA.siper_onu(d, Vector3.ZERO))
	OS.set_environment("WORLD_PROF", "1")
	var f = load("res://scripts/level/siege_field.gd").new()
	f.near_works = true
	f.world = false
	f.sur_yeni = true
	f.keep = [Rect2(-8.0, 104.0, 34.0, 30.0)]
	f.open = [Rect2(-36.0, 17.0, 72.0, 66.0)]
	d.add_child(f)
	_o("siege_field", func() -> void: f.build())
	print("KUS BITTI")
	get_tree().quit()
