extends Node
## 26'nın yedek bölüğü (ReserveLoop) gerçek bölümde: en yakın çift aralığı, 45 cm'den yakın çift, yerinden en çok ayrılan. Kişi itme değişince bakılır.
##   godot --headless --path . res://tests/_onar/E_yedek.tscn -- --chapter=26 --autotest
var _t := 0.0
var _ev := {}
var _en := INF
var _yakin := {}
var _n := 0
var _kay := 0.0
var _saat := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if name == "T":
		var n: Node = get_script().new()
		n.name = "Sonda"
		get_tree().root.add_child.call_deferred(n)
		get_tree().change_scene_to_file.call_deferred(str(ProjectSettings.get_setting("application/run/main_scene")))


func _process(d: float) -> void:
	if name == "T" or get_tree().current_scene == null:
		return
	_saat += d
	_t += d
	if _t < 0.25:
		return
	_t = 0.0
	var ps: Array = []
	for r in get_tree().current_scene.find_children("*", "", true, false).filter(func(n): return n.get_script() != null and str(n.get_script().resource_path).ends_with("reserve_loop.gd")):
		var p := r.get_parent() as Node3D
		if p != null and p.is_visible_in_tree():
			ps.append(p)
	if ps.size() < 2:
		return
	_n += 1
	for i in ps.size():
		var a: Node3D = ps[i]
		if not _ev.has(a):
			_ev[a] = a.global_position
		_kay = maxf(_kay, Vector2(a.global_position.x - (_ev[a] as Vector3).x, a.global_position.z - (_ev[a] as Vector3).z).length())
		for j in range(i + 1, ps.size()):
			var b: Node3D = ps[j]
			if absf(a.global_position.y - b.global_position.y) > 1.2:
				continue
			var u := Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()
			_en = minf(_en, u)
			if u < 0.45:
				_yakin["%s-%s" % [a.name, b.name]] = maxf(_yakin.get("%s-%s" % [a.name, b.name], 0.0), 0.45 - u)
	if _n % 20 == 0:
		print("YEDEK t=%.1f kisi=%d enyakin=%.2f yakincift=%d derin=%.2f ayrilan=%.2f" % [_saat, ps.size(), _en, _yakin.size(), _yakin.values().max() if not _yakin.is_empty() else 0.0, _kay])
