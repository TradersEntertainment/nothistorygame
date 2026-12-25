class_name Vista
extends Node3D
## Seyir noktası: yüksek bir yere (çatı sırtı, kule) çıkan oyuncu E'ye basınca kamera şehrin üstünde süzülür,
## Tolga kısa bir şey söyler. Uzaktan görünsün diye noktanın üstünde güvercinler döner.
## Bulunanlar oyunlar arasında saklanır (GameState.stats["vista_<anahtar>_<n>"]).
##   Vista.make(sahne, "6b", 1, konum, bakış, "D6B_T_VISTA_1")

signal seen(id: String)

const REACH := 1.6

var id := ""
var look := Vector3.ZERO
var line := ""
var done := false
var _player: Player
var _hud: Hud
var _birds: Node3D
var _t := 0.0
var _busy := false
var _prompted := false


static func make(scene: Node3D, key: String, n: int, at: Vector3, look_at_point: Vector3, line_key: String) -> Vista:
	var v := Vista.new()
	v.id = "vista_%s_%d" % [key, n]
	v.look = look_at_point
	v.line = line_key
	v._player = scene.player
	v._hud = scene.hud
	scene.add_child(v)
	v.global_position = at
	v.done = int(GameState.stats.get(v.id, 0)) > 0 and not GameState.autotest
	v._build()
	return v


static func count(key: String, total: int) -> int:
	var n := 0
	for i in range(1, total + 1):
		if int(GameState.stats.get("vista_%s_%d" % [key, i], 0)) > 0:
			n += 1
	return n


func _build() -> void:
	# Damın sırtında yontma taş haç (Bizans alemi) ve üstünde dönen üç martı
	_tas_hac()
	_birds = Node3D.new()
	_birds.position = Vector3(0, 3.6, 0)
	add_child(_birds)
	var suru := Gulls.flock_mm(_birds, Vector3.ZERO, 3, 1.6, 0.0, 7)
	for k in 3:
		var o := 0.72 + 0.06 * k
		suru.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * o), Vector3.ZERO))
		suru.multimesh.set_instance_custom_data(k, Color((1.5 + 0.35 * k) / o, 0.35 * k / o, 0.5, TAU * k / 3.0))
	_birds.visible = not done


func _process(delta: float) -> void:
	_t += delta
	if _birds:
		_birds.rotation.y = _t * 0.9
	if done or _busy or not is_instance_valid(_player):
		return
	var near := _player.global_position.distance_to(global_position) < REACH
	if near and not _player.frozen:
		_hud.set_prompt(tr("UI_VISTA_PROMPT"))
		_prompted = true
		if Input.is_action_just_pressed("interact") or GameState.autotest:
			_view()
	elif _prompted:
		_prompted = false
		_hud.set_prompt("")


## Kamera oyuncunun gözünden yükselip bakış noktasına doğru süzülür, geri iner
func _view() -> void:
	_busy = true
	_hud.set_prompt("")
	var cam := _player.camera
	var was_frozen := _player.frozen
	_player.frozen = true
	var from := cam.global_transform
	var high := from.origin + Vector3(0, 3.5, 0)
	var dir := (look - high).normalized()
	var to := Transform3D(Basis.looking_at(dir, Vector3.UP), high)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(k: float): cam.global_transform = from.interpolate_with(to, k), 0.0, 1.0, 1.4)
	await tw.finished
	Audio.sfx("whoosh_fly", -14.0, 0.7)
	_hud.bark("SPK_TOLGA", line, 3.5)
	# Bakışta yavaşça döner
	var t2 := create_tween().set_trans(Tween.TRANS_SINE)
	var side := Transform3D(Basis.looking_at(dir.rotated(Vector3.UP, 0.35), Vector3.UP), high + Vector3(0, 0.4, 0))
	t2.tween_method(func(k: float): cam.global_transform = to.interpolate_with(side, k), 0.0, 1.0, 2.6)
	await t2.finished
	var back := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	back.tween_method(func(k: float): cam.global_transform = side.interpolate_with(from, k), 0.0, 1.0, 1.0)
	await back.finished
	cam.global_transform = from
	_player.frozen = was_frozen
	done = true
	_birds.visible = false
	GameState.bump_stat(id, 1, true)
	Audio.stinger("banner", -10.0)
	seen.emit(id)
	_busy = false


## Kolları uca doğru genişleyen taş haç, basamaklı ayak üstünde (tek ağ, kenarları pahlı)
func _tas_hac() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector2(0, 0.42)
	var cev: Array[Vector2] = []
	for k in 4:
		var y := Vector2(0, 1).rotated(-k * PI / 2.0)
		var d := Vector2(y.y, -y.x)
		var boy := 0.24 if k == 2 else 0.17
		cev.append(c + y * 0.035 - d * 0.035)
		cev.append(c + y * boy - d * 0.062)
		cev.append(c + y * (boy + 0.012))
		cev.append(c + y * boy + d * 0.062)
	_kalip(st, cev, 0.045, Color("b9b09c"))
	_kalip(st, [Vector2(-0.13, 0.1), Vector2(-0.1, 0.19), Vector2(0.1, 0.19), Vector2(0.13, 0.1)], 0.1, Color("a89f8c"))
	_kalip(st, [Vector2(-0.2, -0.04), Vector2(-0.18, 0.1), Vector2(0.18, 0.1), Vector2(0.2, -0.04)], 0.15, Color("9a917e"))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	add_child(mi)


## Yan yüzü çevrimden çekilmiş, ön ve arka kenarı pahlı taş blok (h: yarı kalınlık)
func _kalip(st: SurfaceTool, cev: Array, h: float, renk: Color) -> void:
	var o := Vector2.ZERO
	for p: Vector2 in cev:
		o += p / cev.size()
	for i in cev.size():
		var a: Vector2 = cev[i]
		var b: Vector2 = cev[(i + 1) % cev.size()]
		var ai := a.lerp(o, 0.08)
		var bi := b.lerp(o, 0.08)
		var hi := h - 0.012
		for s: float in [1.0, -1.0]:
			for t: Array in [[Vector3(o.x, o.y, h * s), Vector3(ai.x, ai.y, h * s), Vector3(bi.x, bi.y, h * s), renk],
					[Vector3(ai.x, ai.y, h * s), Vector3(a.x, a.y, hi * s), Vector3(b.x, b.y, hi * s), renk.lightened(0.08)],
					[Vector3(ai.x, ai.y, h * s), Vector3(b.x, b.y, hi * s), Vector3(bi.x, bi.y, h * s), renk.lightened(0.08)]]:
				st.set_color(t[3])
				for k in ([0, 1, 2] if s < 0.0 else [0, 2, 1]):
					st.add_vertex(t[k])
		for t: Array in [[Vector3(a.x, a.y, hi), Vector3(b.x, b.y, hi), Vector3(b.x, b.y, -hi)], [Vector3(a.x, a.y, hi), Vector3(b.x, b.y, -hi), Vector3(a.x, a.y, -hi)]]:
			st.set_color(renk.darkened(0.08))
			for k in 3:
				st.add_vertex(t[k])
