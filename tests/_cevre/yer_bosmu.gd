extends Node
## Bir bölümün oyuncuyu serbest bıraktığı yer boş mu: çevresindeki katıları ve kişileri yazar, sekiz yöne 1,5 m yürünür mü bakar.
## bassiz.sh res://tests/_cevre/yer_bosmu.tscn <bölüm> [sn] ; ayar yok, bölümde "player" yeter.
const R := 3.0
var _f := FileAccess.open("user://yer_bosmu.txt", FileAccess.WRITE)


## Hem ekrana hem dosyaya: süreç çökerse tamponda kalan satır yitmesin
func _yaz(l: Array) -> void:
	var s := "".join(l.map(func(x: Variant) -> String: return str(x)))
	print(s)
	_f.store_line(s)
	_f.flush()


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var b: String = a[0] if a.size() > 0 else "16"
	var en := float(a[1]) if a.size() > 1 else 60.0
	_yaz(["YER bölüm ", b])
	GameState.skip_title = true
	var ch: Node = (load("res://scenes/chapter%s.tscn" % b) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = ch
	_yaz(["YER kuruldu"])
	Engine.time_scale = 6.0
	var son := Time.get_ticks_msec() + int(en * 1000.0)
	var pl: CharacterBody3D
	var k := 0
	while Time.get_ticks_msec() < son:
		await get_tree().process_frame
		pl = ch.get("player")
		k += 1
		if k % 6 == 0:
			Input.action_press("advance")
		elif k % 6 == 3:
			Input.action_release("advance")
		if pl and not pl.get("frozen"):
			break
	_yaz(["YER serbest ", pl != null and not pl.get("frozen"), " ", pl.global_position if pl else null])
	if pl == null:
		get_tree().quit()
		return
	await get_tree().physics_frame
	var p := pl.global_position
	for i in 8:
		var y := Vector3(sin(i * TAU / 8.0), 0, cos(i * TAU / 8.0))
		var c := KinematicCollision3D.new()
		var d := 1.5
		if pl.test_move(pl.global_transform.translated(Vector3(0, 0.05, 0)), y * 1.5, c):
			d = c.get_travel().length()
		_yaz(["YER yon ", i * 45, " acik ", snappedf(d, 0.01), " ", (c.get_collider() as Node).get_path() if d < 1.5 and c.get_collider() else ""])
	for n in ch.find_children("*", "Node3D", true, false):
		var q := (n as Node3D).global_position
		if n != pl and not pl.is_ancestor_of(n) and Vector2(q.x - p.x, q.z - p.z).length() < R and (n.get_parent() == ch or n is Person or n is Soldier or n is CollisionObject3D or n.get_child_count() > 2):
			_yaz(["YER yakin ", snapped(q, Vector3.ONE * 0.1), " ", str(ch.get_path_to(n)).right(110), " ", (n.get_script() as Script).resource_path.get_file() if n.get_script() else n.get_class()])
	# Adsız düğümün ne olduğu: katının üst düğümleri, betiği, altındaki ağların kaynağı ve boyu
	var gorulen := {}
	for n in ch.find_children("*", "CollisionObject3D", true, false):
		var u := (n as Node3D).global_position
		if pl.is_ancestor_of(n) or n == pl or Vector2(u.x - p.x, u.z - p.z).length() > R:
			continue
		var d: Node = n
		for k2 in 4:
			d = d.get_parent()
			if d == null or d == ch or gorulen.has(d):
				break
			gorulen[d] = true
			var ag: Array = []
			for m in d.find_children("*", "GeometryInstance3D", true, false).slice(0, 14):
				var me: Mesh = m.mesh if m is MeshInstance3D else (m.multimesh.mesh if m is MultiMeshInstance3D and m.multimesh else null)
				ag.append("%s@%s %s %s" % [m.name.left(24), snapped((m as Node3D).global_position, Vector3.ONE * 0.1), snapped(me.get_aabb().size, Vector3.ONE * 0.1) if me else "", me.resource_path.get_file() if me else ""])
			_yaz(["YER kim ", str(ch.get_path_to(d)).right(60), " ", snapped((d as Node3D).global_position, Vector3.ONE * 0.1) if d is Node3D else "", " ", (d.get_script() as Script).resource_path.get_file() if d.get_script() else "", " meta ", d.get_meta_list(), " çocuk ", d.get_child_count(), " ağ ", ag])
	for n: MultiMeshInstance3D in ch.find_children("*", "MultiMeshInstance3D", true, false):
		if n.multimesh == null:
			continue
		for i in n.multimesh.instance_count:
			var w: Vector3 = n.global_transform * n.multimesh.get_instance_transform(i).origin
			if Vector2(w.x - p.x, w.z - p.z).length() < R and absf(w.y - p.y) < 3.0:
				_yaz(["YER çoklu ", snapped(w, Vector3.ONE * 0.1), " ", str(ch.get_path_to(n)).right(80), " ", n.multimesh.mesh.resource_path.get_file() if n.multimesh.mesh else ""])
				break
	get_tree().quit()
