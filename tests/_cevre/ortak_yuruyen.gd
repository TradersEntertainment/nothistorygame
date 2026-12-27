extends Node3D
## ORTAK: yolları çaprazlanan yürüyenler birbirini bekleyip kalıyor mu (Walker.yol_hakki kapalı/açık)
const YOLLAR := [
	["yan_capraz", [Vector3(-0.4, 0, 0), Vector3(0.4, 0, 6)], [Vector3(0.4, 0, 0), Vector3(-0.4, 0, 6)]],
	["karsi", [Vector3(-3, 0, 0), Vector3(3, 0, 0)], [Vector3(3, 0, 0), Vector3(-3, 0, 0)]],
	["dik", [Vector3(-3, 0, 0), Vector3(3, 0, 0)], [Vector3(0, 0, -3), Vector3(0, 0, 3)]],
	["ayakta_duran", [Vector3(-3, 0, 0), Vector3(3, 0, 0)], [Vector3(0, 0, 0), Vector3.INF]]]


func _ready() -> void:
	Props.solid(self, Vector3(60, 0.2, 60), Vector3(0, -0.1, 0), Color("8a7a58"))
	for hak: bool in [false, true]:
		Walker.yol_hakki = hak
		for ters: bool in [false, true]:      # kimlik sırası öbür türlü
			for y: Array in YOLLAR:
				await _dene(y, hak, ters)
	print("YURU BITTI ", Time.get_ticks_msec(), " ms")
	get_tree().quit()


func _dene(y: Array, hak: bool, ters: bool) -> void:
	var k: Array = []
	var sira := [y[2], y[1]] if ters else [y[1], y[2]]
	for q: Array in sira:
		var p := Person.new({"coat": Color("7a5232")})
		p.position = q[0]
		add_child(p)
		k.append(p)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var varan := [-1.0, -1.0]
	var t0 := Time.get_ticks_msec()
	var beklenen := 0
	for i in 2:
		if (sira[i][1] as Vector3) == Vector3.INF:
			continue
		beklenen += 1
		var w := Walker.go(k[i], sira[i][1])
		w.arrived.connect(func() -> void: varan[i] = t0)
	var t := 0.0
	var en := INF
	while t < 16.0 and varan.filter(func(v: float) -> bool: return v >= 0.0).size() < beklenen:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		en = minf(en, (k[0] as Node3D).global_position.distance_to((k[1] as Node3D).global_position))
	var sapma := 0.0
	for i in 2:
		if (sira[i][1] as Vector3) != Vector3.INF:
			sapma = maxf(sapma, (k[i] as Node3D).global_position.distance_to(sira[i][1]))
	print("YURU %s hak=%s ters=%s sure=%.1f en_yakin=%.2f hedeften=%.2f" % [y[0], hak, ters, t, en, sapma])
	for p: Node in k:
		p.queue_free()
	await get_tree().physics_frame
