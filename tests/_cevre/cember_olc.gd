extends Node3D
## cember_olc.gd: namlunun çember yerlerindeki dış yarıçapları (mm, 24 yön; görüntüsüz). NamluCember.halka'ya verilecek r buradan
## okunur: 34o avlusu, 35o arabası, 20o bataryası. Çalıştır: N=200 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/cember_olc.tscn
const TC := preload("res://scripts/level/tunc_catlak.gd")

func dok(ad: String, pv: Node3D, y0: float, zler: Array) -> void:
	var uc: PackedVector3Array = TC._tunc(pv, zler.min() - 0.1, zler.max() + 0.1)
	for i in uc.size():
		uc[i].y -= y0
	print("OLC %s ucgen %d" % [ad, uc.size() / 3])
	for z: float in zler:
		var l: Array = []
		for k in 24:
			var a := TAU * k / 24.0
			var p: Vector3 = TC._yuzey(uc, Vector3(sin(a), cos(a), 0), z)
			l.append(roundi((Vector2(p.x, p.y).length() - 0.006) * 1000.0))
		var s := l.duplicate()
		s.sort()
		print("OLC %s z=%.2f orta=%d en=%d  %s" % [ad, z, s[12], s[23], " ".join(l.map(str))])


func _ready() -> void:
	var y: Node3D = load("res://scripts/level/edirne_yard.gd").new()
	add_child(y)
	await get_tree().process_frame
	await get_tree().process_frame
	for c: MeshInstance3D in y.clay:
		c.visible = false
	dok("34o", TC.pivot(y.gun), 0.0, [-3.6, -3.2, -2.8, -2.42, -2.36, -2.3, -2.0, -1.58, -1.2, -0.8, -0.4, 0.0])
	y.queue_free()
	var t: Node3D = load("res://scripts/level/thrace_road.gd").new()
	add_child(t)
	await get_tree().process_frame
	await get_tree().process_frame
	var n: Array = t.gun.find_children("GM_esya_bombard_namlu*", "Node3D", true, false)
	for c: Node in t.gun.find_children("*", "Node3D", true, false):
		if n.is_empty() or not (c == n[0] or n[0].is_ancestor_of(c) or c.is_ancestor_of(n[0])):
			(c as Node3D).visible = false
	dok("35o", t.gun, 0.8, [-0.33, -0.2, 0.0, 0.1, 0.32, 0.89, 1.0, 1.1, 1.2, 1.31, 1.67, 1.8])      # 1,1 ve 1,8: dökme bilezikler
	t.queue_free()
	var w: Node3D = load("res://scripts/level/land_walls.gd").new()      # ağaca girmeden: yalnız top kurulsun
	var g: Node3D = w._great_gun_model()
	if g.get_parent():
		g.get_parent().remove_child(g)
	add_child(g)
	await get_tree().process_frame
	await get_tree().process_frame
	var zl: Array = []
	for i in 26:
		zl.append(-4.2 + i * 0.15)
	dok("20o", g.get_node("Pivot"), 0.0, zl)
	w.free()
	get_tree().quit()
