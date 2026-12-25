extends Node
## EL DENETİMİ: elinde/önünde eşya tutan herkesin eli gerçekten eşyada mı (sahibi, 26 Aralık: "tutmuyor bunu bu adam",
## "gazeteyi tutamıyor"). Rig.temas'ı taze olan her kol için modelin avucu ile tutulan nokta arasını ölçer; tutuş işi yapıp
## (hold_paper, push, carry…) hiç temas yazmayanları ayrıca listeler.
## kapak.sh <bölüm> --adet=0 --kodbekle=20 --kod=var n = load("res://tests/_cevre/el_denet.gd").new()|ch.add_child(n)
const TUTAN := ["hold_paper", "push", "carry", "row", "dig", "sweep", "saw", "stir", "hammer", "chop", "paint", "haul", "nefesli", "kamera", "write_desk", "read"]
var sure := 8.0
var _t := 0.0
var _ol := {}      # "ad/yan" -> [uzaklıklar]
var _bos := {}


func _process(dt: float) -> void:
	_t += dt
	if Engine.get_process_frames() % 6 == 0:
		_olc(get_tree().root)
	if _t >= sure:
		_yaz()
		set_process(false)


func _olc(kok: Node) -> void:
	for n in kok.find_children("*", "Node3D", true, false):
		if not (n is Person or n is Soldier) or not (n as Node3D).is_visible_in_tree():
			continue
		var rg: Rig = Handover.rig_of(n)
		if rg == null:
			continue
		var gd = n.get_node_or_null("GDeri")
		if gd == null or not gd.giyili():
			continue
		var kim := "%s|%s|%s" % [String(n.get_meta("spk", n.name)), rg.activity, str((n as Node3D).global_position.snapped(Vector3.ONE * 0.1))]
		var var_mi := false
		for i in 2:
			var t: Array = rg.temas[i]
			if t.size() < 6 or Engine.get_process_frames() - int(t[5]) > 4:
				continue
			var_mi = true
			var fr: Node3D = t[0]
			var h: Vector3 = fr.global_transform * (t[1] as Vector3) if fr and is_instance_valid(fr) else t[1]
			var av: Array = gd.avuc("l" if i == 0 else "r")
			if av[0] == Vector3.INF:
				continue
			var ek: Vector3 = ((fr.global_transform.basis if fr else Basis()) * (t[2] as Vector3)).normalized() if (t[2] as Vector3) != Vector3.ZERO else Vector3.ZERO
			var p := Geometry3D.get_closest_point_to_segment(h, av[0], av[1])
			var fark := h - p
			fark -= ek * fark.dot(ek)      # sap boyunca kayma sayılmaz
			var k := "%s|%s" % [String(n.get_meta("spk", n.name)), "sol" if i == 0 else "sag"]
			if not _ol.has(k):
				_ol[k] = [kim, []]
			(_ol[k][1] as Array).append(maxf(0.0, fark.length() - float(t[3])))
		if not var_mi and rg.activity in TUTAN:
			_bos[kim] = true


func _yaz() -> void:
	var s: Array = []
	for k: String in _ol:
		var a: Array = _ol[k][1]
		a.sort()
		s.append([float(a[a.size() / 2]), float(a[-1]), k, _ol[k][0]])
	s.sort_custom(func(x, y): return x[0] > y[0])
	print("ELDENET temasli_kol=%d kotu(>4cm)=%d temassiz_tutan=%d" % [s.size(), s.filter(func(x): return x[0] > 0.04).size(), _bos.size()])
	for x: Array in s.slice(0, 40):
		print("ELDENET ortanca=%.3f en=%.3f %s  %s" % [x[0], x[1], x[2], x[3]])
	for b: String in _bos:
		print("ELDENET TEMASSIZ %s" % b)
