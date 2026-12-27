extends Node
## Bölüm 2'nin mantık denemesi (YUZME): dünya kurulmadan (yalnız kızak bölgesi), gerçek hızda, bot oynar; saniyede bir satır yazar.
## bassiz.sh res://tests/_cevre/b2_dene.tscn --autotest=perfect [--hizli] [--suya: koşu başlar başlamaz kızağın ucuna geçer]
var ch: Node
var t := 0.0
var _son := 0.0
var _suya := OS.get_cmdline_user_args().has("--suya")

func _ready() -> void:
	var g := GDScript.new()
	g.source_code = FileAccess.get_file_as_string("res://scripts/chapter2.gd").replace("	level = Slipway.new()\n", "	level = Slipway.new()\n	level.in_world = false\n").replace("	level = Slipway.new()\r\n", "	level = Slipway.new()\n	level.in_world = false\n")
	print("B2 derleme=%d" % g.reload())
	GameState.pace = not OS.get_cmdline_user_args().has("--hizli")
	var n := Node3D.new()
	n.name = "Chapter2"
	n.set_script(g)
	ch = n
	add_child(n)
	Engine.time_scale = 1.0 if GameState.pace else 2.0
	ch.hud.line_shown.connect(func(k: String) -> void: print("B2 %.1f SOZ %s" % [t, k]))
	print("B2 basladi %d ms" % Time.get_ticks_msec())

func _process(d: float) -> void:
	if ch == null or ch.player == null:
		return
	t += d
	if _suya and ch.phase == "run":
		_suya = false
		ch.hits = 0 if GameState.autotest_variant == "swimsneak" else 1      # görülmeden inmenin koşulu kusursuz koşu
		ch.ship_s = Slipway.LENGTH - 34.0
		ch.level.set_ship_s(ch.ship_s)
		for o: Dictionary in ch.level.obstacles:
			o["resolved"] = true
		ch.player.global_position = ch.level.s_to_world(Slipway.LENGTH - 16.0, 0.0, 0.3)
	if t - _son < 1.0:
		return
	_son = t
	var l: Slipway = ch.level
	var p: Vector3 = ch.player.global_position
	var e := l.end_point()
	if ch.phase in ["run", "caught", "intro"]:
		print("B2 %.1f %s s=%.1f x=%.1f ara=%.1f v=%.1f kay=%.2f hit=%d fps=%d" % [t, ch.phase, l.world_to_s(p), l.world_to_x(p), l.world_to_s(p) - ch.ship_s - 9.9, ch._kos_v, ch._kay.egim if ch._kay else 0.0, ch.hits, Engine.get_frames_per_second()])
	else:
		var gs := ""
		for g: Node3D in ch._guards:
			if is_instance_valid(g):
				gs += " %.1f" % g.global_position.distance_to(p)
		print("B2 %.1f %s yol=%s yer=%s nefes=%.2f dal=%.1f ok=%d asker=%s kara=%s" % [t, ch.phase, ch._yol, (p - e).snapped(Vector3.ONE * 0.1), ch._breath, ch._dive_t, ch._arrow_hits, gs, ch._karada])
