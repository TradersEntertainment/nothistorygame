extends Node
## Bir bölümün oyuncuyu serbest bıraktığı yer boş mu: çevresindeki katıları ve kişileri yazar, sekiz yöne 1,5 m yürünür mü bakar.
## bassiz.sh res://tests/_cevre/yer_bosmu.tscn <bölüm> [sn] ; ayar yok, bölümde "player" yeter.
const R := 3.0

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var b: String = a[0] if a.size() > 0 else "16"
	var en := float(a[1]) if a.size() > 1 else 60.0
	GameState.skip_title = true
	var ch: Node = (load("res://scenes/chapter%s.tscn" % b) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = ch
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
	print("YER serbest ", pl != null and not pl.get("frozen"), " ", pl.global_position if pl else null)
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
		print("YER yon ", i * 45, " acik ", snappedf(d, 0.01), " ", (c.get_collider() as Node).get_path() if d < 1.5 and c.get_collider() else "")
	for n in ch.find_children("*", "Node3D", true, false):
		var q := (n as Node3D).global_position
		if n != pl and not pl.is_ancestor_of(n) and Vector2(q.x - p.x, q.z - p.z).length() < R and (n.get_parent() == ch or n is Person or n is Soldier or n is CollisionObject3D or n.get_child_count() > 2):
			print("YER yakin ", snapped(q, Vector3.ONE * 0.1), " ", str(ch.get_path_to(n)).right(110), " ", (n.get_script() as Script).resource_path.get_file() if n.get_script() else n.get_class())
	get_tree().quit()
