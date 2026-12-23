extends Node
## Deneme aracı (yalnız ICICE ortamıyla, yakin_dizi.gd ekler): ayakta duran/yürüyen iki kişinin görünen gövdesi iç içe geçti mi.
## Olay: gövde eksenleri arası yatay uzaklık < ICICE_R (0,34 m) ve en az biri yürüyor. Sonda bütün olaylar yazılır.
var esik := 0.34
var _ac := {}
var _son := {}
var _t := 0.0
var _say := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_environment("ICICE_R"):
		esik = float(OS.get_environment("ICICE_R"))


func _process(delta: float) -> void:
	_t += delta
	if fmod(_t, 5.0) < delta:
		print("ICICE nabiz t=%.1f duvar=%.0f olay=%d" % [_t, Time.get_ticks_msec() / 1000.0, _say])
	var l: Array = []
	for n in get_tree().get_nodes_in_group("persons"):
		var p := n as Node3D
		if p == null or not p.is_visible_in_tree() or absf(p.global_rotation.x) > 0.4 or Unclip.lying(p):
			continue
		var ak := str(p.get("activity"))
		if ak.begins_with("sit") or ak in ["lie", "sleep", "ride", "row"]:
			continue
		var b: Node3D = (p.get("rig") as Rig).body if p.get("rig") != null and (p.get("rig") as Rig).body != null else p
		var g := b.global_position
		if absf(b.global_rotation.x) > 0.6 or absf(b.global_rotation.z) > 0.6:
			continue
		var v := 0.0
		if _son.has(p):
			v = Vector2(g.x - (_son[p] as Vector3).x, g.z - (_son[p] as Vector3).z).length() / maxf(delta, 0.001)
		_son[p] = g
		l.append([p, Vector3(g.x, p.global_position.y, g.z), v, ak])
	l.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as Vector3).x < (b[1] as Vector3).x)
	var bu := {}
	for i in l.size():
		var a: Vector3 = l[i][1]
		for j in range(i + 1, l.size()):
			var c: Vector3 = l[j][1]
			if c.x - a.x > esik:
				break
			if absf(c.y - a.y) > 0.6:
				continue
			var d := Vector2(c.x - a.x, c.z - a.z).length()
			if d >= esik:
				continue
			var an := "%d_%d" % [mini(l[i][0].get_instance_id(), l[j][0].get_instance_id()), maxi(l[i][0].get_instance_id(), l[j][0].get_instance_id())]
			bu[an] = true
			if not _ac.has(an):
				_ac[an] = {"t": _t, "en": d, "ad": "%s(%s) + %s(%s)" % [_ad(l[i][0]), l[i][3], _ad(l[j][0]), l[j][3]], "v": [l[i][2], l[j][2]], "vt": [0.0, 0.0], "k": 0, "yer": a}
			var o: Dictionary = _ac[an]
			if d < float(o["en"]):
				o["en"] = d
				o["ven"] = [l[i][2], l[j][2]]
			o["k"] = int(o["k"]) + 1
			o["vt"] = [float(o["vt"][0]) + float(l[i][2]), float(o["vt"][1]) + float(l[j][2])]
	for an: String in _ac.keys():
		if not bu.has(an):
			_yaz(_ac[an])
			_ac.erase(an)


func _ad(p: Node) -> String:
	return "%s/%s" % [str(p.get_parent().name).left(18), str(p.get_meta("g_ad", p.get("model_name") if p.get("model_name") != null else p.name)).left(18)]


func _yaz(o: Dictionary) -> void:
	var k := float(o["k"])
	var v0 := float(o["vt"][0]) / k
	var v1 := float(o["vt"][1]) / k
	if maxf(v0, v1) < 0.3:
		return
	_say += 1
	print("ICICE t=%.2f sure=%.2f en=%.0fcm v=%.1f/%.1f %s yer=%s kam=%.0fm" % [o["t"], _t - float(o["t"]), float(o["en"]) * 100.0, v0, v1, o["ad"], str((o["yer"] as Vector3).snapped(Vector3.ONE * 0.1)),
		(get_viewport().get_camera_3d().global_position.distance_to(o["yer"]) if get_viewport().get_camera_3d() else -1.0)])


func _exit_tree() -> void:
	for an: String in _ac:
		_yaz(_ac[an])
	print("ICICE toplam=%d sn=%.1f" % [_say, _t])
