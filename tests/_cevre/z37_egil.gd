extends Node3D
## Kalas ekibi boş düzlükte: üç kişi yığına eğilir, kaldırır, taşır, sürer. Her 0,1 sn'de avuçların kalasa uzaklığı "ZE" satırlarında (bassiz.sh ile).
const Kopru := preload("res://scripts/level/kalas_koprusu.gd")
const YereIt := preload("res://scripts/npc/yere_it.gd")
var k

func _ready() -> void:
	var kat := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(80, 1, 80)
	cs.shape = b
	cs.position.y = -0.5
	kat.add_child(cs)
	add_child(kat)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(4, 1.6, 14)
	cam.look_at(Vector3(0, 0.6, 14))
	cam.make_current()
	k = Kopru.kur(self, Vector3.ZERO, {"derinlik": 3.0, "aciklik": 18.0, "yaka_payi": 1.0, "zemin": func(_x: float, _z: float) -> float: return 0.0})
	var y: Array = Kopru.yigin_yap(self, Vector3(3.0, 0, 18.0))
	k.yigin.append(y[5])
	k.yigin.append(y[2])
	var kisi: Array = []
	for i in 3:
		var s := Soldier.new([Color("b3262d"), Color("8a6a4a"), Color("6a4a3a")][i], "stand", ["azap", "bork", "azap"][i])
		add_child(s)
		s.global_position = Vector3(5.0, 0, 15.0 + i * 2.0)
		kisi.append(s)
	await get_tree().create_timer(2.0).timeout
	k.ekip(kisi)
	var t := 0.0
	var ara := 0.0
	var t0 := Time.get_ticks_msec()
	while t < 26.0 and Time.get_ticks_msec() - t0 < 150000 and k.dosenen < 2:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		ara -= dt
		if ara > 0.0:
			continue
		ara = 0.1
		var sat := "ZE %.1f n=%d" % [t, k.dosenen]
		var var_mi := false
		for s: Node3D in kisi:
			if s.has_meta("yere_it"):
				var_mi = true
				var av: Vector3 = YereIt._avuc(s)
				var en := INF
				var kal: Node3D = null
				for n: Node3D in get_tree().root.find_children("*", "Node3D", true, false):
					if str(n.name).begins_with("Kalas") and n.is_visible_in_tree():
						var l := n.to_local(av)
						var u := Vector3(maxf(absf(l.x) - 0.16, 0), l.y, maxf(absf(l.z) - 3.8, 0)).length()
						if u < en:
							en = u
							kal = n
				sat += " | u%.2f avuc y%.2f kalasa %.2f%s" % [s.get_meta("yere_it"), av.y, en, " y%.2f" % kal.global_position.y if kal else ""]
			else:
				sat += " | %s" % (s.rig.activity if s.rig else "?")
		if var_mi:
			print(sat)
	print("ZE bitti t=%.1f dosenen=%d" % [t, k.dosenen])
	get_tree().quit()
