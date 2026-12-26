extends Node3D
## tepsi_servis.gd ölçümü (görünmeden): ele geliş, tek el, geri, kâse eksilince, tezgâha koyma, kişiye verme
const TS := preload("res://scripts/player/tepsi_servis.gd")
var pl: Player


func _tepsi() -> Array:
	var t := Node3D.new()
	add_child(t)
	t.global_position = Vector3(0, 1.0, -1.0)
	Props.cyl(t, 0.32, 0.03, Vector3.ZERO, Color("c8a040"), Vector3.ZERO, 16)
	return [t, EsyaModel.kase_tepsisi(t, 0.3, ["corba_kasesi", "corba_kasesi", "corba_kasesi"])]


func _olc(ad: String, s: Node, t: Node3D) -> void:
	var c := pl.camera
	print("TD %s tepsi=%s kap=%s sol=%s sag=%s both=%s hold=%s stow=%d prop=%s pivot=%d" % [ad, c.to_local(t.global_position).snappedf(0.01), t.get_parent().name,
		c.to_local(pl.free_hand.global_position).snappedf(0.01), c.to_local(pl.hand.global_position).snappedf(0.01), pl._both_r != Vector3.INF, pl.free_hold != Vector3.INF, pl._stow_n,
		is_instance_valid(pl._prop_item), c.get_children().filter(func(n: Node) -> bool: return n.has_meta("carry_pivot")).size()])


func _ready() -> void:
	Props.solid(self, Vector3(20, 1.0, 20), Vector3(0, -0.5, 0), Color.WHITE)
	pl = Player.new()
	pl.hand_style = "tolga"
	add_child(pl)
	pl.camera.current = true
	pl.global_position = Vector3(0, 0.05, 0)
	pl.show_remote(true)
	await get_tree().create_timer(0.8).timeout
	var a := _tepsi()
	var t: Node3D = a[0]
	print("TD kase=", a[1].size())
	var s := TS.kur(pl, t)
	for i in 4:
		await get_tree().create_timer(0.3).timeout
		_olc("ele%d" % i, s, t)
	print("TD sivi=", s._sivi.size(), " carry=", s.carry)
	s.tek_el(true)
	for i in 3:
		await get_tree().create_timer(0.3).timeout
		_olc("tek%d" % i, s, t)
	(a[1][2] as Node3D).queue_free()
	s.tek_el(false)
	for i in 3:
		await get_tree().create_timer(0.3).timeout
		_olc("geri%d" % i, s, t)
	print("TD sivi=", s._sivi.size())
	s._egim = Vector2(0.16, 0.0)
	await get_tree().create_timer(0.3).timeout
	s.carry._spill()
	await get_tree().create_timer(0.3).timeout
	print("TD dokme=", s.carry.spills)
	await s.koy(self, Transform3D(Basis.IDENTITY, Vector3(0.3, 1.0, -0.9)), 0.6)
	_olc("kondu", s, t)
	await get_tree().create_timer(0.4).timeout
	_olc("kondu+", null, t)
	a = _tepsi()
	t = a[0]
	s = TS.kur(pl, t)
	await get_tree().create_timer(0.8).timeout
	var k := Node3D.new()
	k.name = "Kisi"
	add_child(k)
	k.position = Vector3(0, 0, -2)
	s.ver(k)
	_olc("verildi", null, t)
	await get_tree().create_timer(0.5).timeout
	_olc("verildi+", null, t)
	print("TD BITTI servis=", is_instance_valid(s))
	OS.kill(OS.get_process_id())
