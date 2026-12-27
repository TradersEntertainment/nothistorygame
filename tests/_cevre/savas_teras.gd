extends Node3D
## Sur dibinde (terasın önünde) duran oyuncuya mazgaldan ok: bash C:/oyun/arac/bassiz.sh res://tests/_cevre/savas_teras.tscn
## 26o ayarı; her okun nereye vardığı ve kaçının değdiği yazılır.
const Nisanci := preload("res://scripts/combat/nisanci.gd")
var _say := {"vurdu": 0, "kalkan": 0, "iska": 0}


func _ready() -> void:
	GameState.autotest = false
	seed(1453)
	_kos.call_deferred()


func _kos() -> void:
	get_tree().current_scene = self
	var hud := Hud.new()
	add_child(hud)
	hud.set_fade(0.0)
	var pl := Player.new()
	add_child(pl)
	var sur := SurSet.yeni("mesoteikhion", false)
	var ss := SurSetSahne.new()
	ss.sur = sur
	ss.dolgu = 1.0
	ss.romanos_kanat = true
	ss.govde_gorunur = true
	ss.assault_mode = true
	add_child(ss)
	await get_tree().create_timer(1.0).timeout
	print("TERAS teras_y=%.2f hendek_z0=%.2f sur_z1=%.2f yol_y=%.2f on_z=%.2f" % [sur.teras_y(), sur.hendek_z0(), sur.dis_sur_z1(), sur.dis_yol_y(), sur.dis_yol_on_z()])
	var nis: Array = []
	for x: float in [12.6, 14.8, 17.2]:
		var best := x
		var bd := 3.0
		for m: Dictionary in sur.a.mazgallar("dis"):
			var mx: float = (m["ayak"]["yerel"] as Vector3).x + sur.ofs.x
			if absf(mx - x) < bd and sur.dis_yol_bos(mx):
				bd = absf(mx - x)
				best = mx
		var s := Soldier.new(Color("7a2a24"), "stand", "helm")
		s.position = Vector3(best, sur.dis_yol_y(), sur.dis_yol_on_z())
		add_child(s)
		s.face_toward(Vector3(best, sur.dis_yol_y(), sur.hendek_z0()))
		nis.append(s)
	Engine.time_scale = 2.0
	if "yavas" in OS.get_cmdline_user_args():      # saniyede 4 kare
		Engine.time_scale = 1.0
		Engine.max_fps = 4
	for yer: Vector3 in [Vector3(3.6, -3.3, 24.9), Vector3(1.0, -3.4, 29.2), Vector3(1.1, -3.5, 43.7), Vector3(8.0, sur.teras_y() + 0.1, 20.5)]:
		pl.global_position = yer
		pl.frozen = false
		pl.velocity = Vector3.ZERO
		await get_tree().create_timer(1.0).timeout
		_say = {"vurdu": 0, "kalkan": 0, "iska": 0}
		for s: Node3D in nis:
			var g := pl.global_position + Vector3(0, 1.2, 0)
			var a := s.global_position + Vector3(0, 1.55, 0)
			var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a + (g - a).normalized() * 1.6, g, 1, [pl.get_rid()]))
			print("TERAS yer=%s okcu=%s isin=%s" % [pl.global_position, s.global_position, "acik" if h.is_empty() else "%s %.2f m kala %s" % [h["position"], (h["position"] as Vector3).distance_to(g), (h["collider"] as Node).name]])
			var n: Node = Nisanci.tak(s, pl, {"silah": "yay", "pay": 1.0, "hasar": 9.0, "yurur": false, "bekle": Vector2(0.5, 1.0)})
			n.connect("sonuc", func(q: String): _say[q] += 1)
			n.connect("dustu", func(p: Vector3): print("TERAS   dustu %s oyuncuya %.2f m" % [p, p.distance_to(pl.global_position + Vector3(0, 1.0, 0))]))
		var t := 0.0
		while t < 14.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			pl.hp = Player.MAX_HP
		print("TERAS SONUC yer=%s %s" % [pl.global_position, _say])
	get_tree().quit()
