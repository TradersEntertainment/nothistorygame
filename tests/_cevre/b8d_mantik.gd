extends Node
## Bölüm 8 mantık denemesi (bassiz.sh): erken telefon, konuşurken gezinme, yakalanma yürüyüşü, kasada art arda yakalanma,
## parça sonrası istem, çay sayacı, geri çağrı, ahize, garaj saati, çifte
const HS := preload("res://scripts/level/hardware_store.gd")
var ch: Node
var pl: Player
var hata := 0
var sec := 0             # açılan seçimde basılacak
var bas := true          # konuşmayı geçen parmak
var _n := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.flags["nihat_card"] = true
	GameState.flags["nihat_rulefree"] = true
	GameState.flags["panel_cracked"] = true
	GameState.bag.assign(["phone", "tape"])
	ch = (load("res://scenes/chapter8.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().process_frame
	get_tree().process_frame.connect(_bas_kare)
	get_tree().current_scene = ch
	Engine.time_scale = 3.0
	while ch.get("phase") != "street":
		await get_tree().process_frame
	pl = ch.player
	print("B8 hazir ", Time.get_ticks_msec())
	await _sokak()
	await _giris()
	if not "--son" in OS.get_cmdline_user_args():
		await _parca()
		await _yollar()
		await _yakala()
	await _cay()
	await _garaj()
	print("B8 SONUC hata=", hata, " ms=", Time.get_ticks_msec())
	get_tree().quit()


func _bas_kare() -> void:      # process_frame'de: hud da orada bakar
	_n += 1
	if ch == null or ch.get("hud") == null:
		return
	if ch.hud._choice_box.visible and _n % 8 == 0:
		ch.hud._choice_made.emit(sec)
	if bas and _n % 2 == 0:
		_gec_tusu(true)
	else:
		_gec_tusu(false)


func _bak(ad: String, ok: bool, olan: Variant = "") -> void:
	if not ok:
		hata += 1
	print("B8 %s %s %s" % ["TAMAM" if ok else "YANLIS", ad, olan])


func _sn(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _sokak() -> void:
	pl.global_position = Vector3(4.6, 0.05, 0.7)
	ch._on_interact("phone")
	_bak("sokakta telefon acilmaz", not ch._busy and not ch._called)
	ch._on_interact("cemil")
	_bak("sokakta cemil konusmaz", not ch._busy)
	ch._on_focus("phone")
	_bak("sokakta istem yok", ch.hud.prompt_text() == "", ch.hud.prompt_text())


func _giris() -> void:
	pl.global_position = Vector3(0, 0.05, -1.7)
	var serbest := 0.0
	var don := 0.0
	var satir: Array = []
	ch.hud.line_shown.connect(func(k: String) -> void: satir.append([k, pl.frozen, Time.get_ticks_msec(), Engine.get_process_frames()]))
	while ch.phase != "store":
		await get_tree().process_frame
		if ch._agents.size() > 0:
			if pl.frozen:
				don += get_process_delta_time()
			else:
				serbest += get_process_delta_time()
	_bak("ajanlar konusurken serbest", serbest > 1.0 and don < 0.1, "serbest %.1f donuk %.1f" % [serbest, don])
	print("B8 satirlar ", satir)
	_bak("serbest kaldi", not pl.frozen and not ch._busy)


func _parca() -> void:
	ch._agents[0].position = Vector3(-5.45, 0, -13.5)
	ch._agents[1].position = Vector3(5.45, 0, -13.5)
	for st: Dictionary in ch._state:
		st["wait"] = 60.0
	pl.global_position = Vector3(-4.2, 0.05, -14.3)
	pl.face(HS.PARTS["antenna"])
	await _sn(0.3)
	_bak("anten istemi", ch.hud.prompt_text() != "", ch.hud.prompt_text())
	bas = false
	ch._pick("capacitor")
	while not ch.hud.line_open:
		await get_tree().process_frame
	var el: Node3D = pl._prop_item
	_bak("elde halka yok", is_instance_valid(el) and el.get_node_or_null("Marker") == null and el.find_child("Interact*", false, false) == null)
	pl.face(HS.PARTS["antenna"])
	await _sn(0.4)
	_bak("soz surerken istem bos", ch._busy and ch.hud.prompt_text() == "" and pl.focus_id == "part:antenna", pl.focus_id)
	bas = true
	while ch._busy:
		await get_tree().process_frame
	_bak("soz bitince istem geldi", ch.hud.prompt_text() != "", ch.hud.prompt_text())
	# bant alınınca çanta masada kalır
	var n: Node3D = ch.store.part_nodes["tape"]
	var s: Node3D = n.get_meta("sabit")
	await ch._pick("tape")
	await _sn(1.6)
	_bak("canta masada", is_instance_valid(s) and s.is_visible_in_tree() and s.get_child_count() > 0 and not is_instance_valid(n))


## Yakalanma yolu: çok sayıda yer; engelin içinden geçmez, önünde biter
func _yollar() -> void:
	ch._busy = true
	var kotu := 0
	var en_uzun := 0.0
	var en_ms := 0
	var say := 0
	var yerler := [Vector3(2, 0, -7), Vector3(-1.75, 0, -9), Vector3(-5.2, 0, -10), Vector3(5.6, 0, -8), Vector3(-4.2, 0, -15.3),
		Vector3(4.6, 0, -13.9), Vector3(-6.55, 0, -5.0), Vector3(-5.9, 0, -1.4), Vector3(3.0, 0, -0.5), Vector3(3.4, 0, -4.0), Vector3(0, 0, 3.0), Vector3(-2.6, 0, -10)]
	for p: Vector3 in yerler:
		for q: Vector3 in [Vector3(-5.45, 0, -9), Vector3(-1.75, 0, -7.5), Vector3(1.75, 0, -12), Vector3(5.45, 0, -10), Vector3(0, 0, -14.1), Vector3(0, 0, -3)]:
			for yon in 2:
				pl.global_position = p + Vector3(0, 0.05, 0)
				var a: Person = ch._agents[0]
				a.global_position = q
				if yon == 0:
					pl.face(q + Vector3(0, 1.5, 0))
				else:
					pl.face(p * 2.0 - q)
				var t := Time.get_ticks_msec()
				var yol: Array = ch._yanina(a)
				en_ms = maxi(en_ms, Time.get_ticks_msec() - t)
				say += 1
				var bas_: Vector3 = a.global_position
				var uz := 0.0
				var ic := 0
				if bas_.distance_to(q) > 0.05 and not ch._gorunmez(bas_):
					kotu += 1
					print("B8 goz onunde isinlandi ", p, q, bas_)
				for r: Vector3 in yol:
					uz += bas_.distance_to(r)
					bas_ = r
					if HS.in_obstacle(r, 0.1) and not HS.in_obstacle(p, 0.36):
						ic += 1
				en_uzun = maxf(en_uzun, uz)
				var son := Vector2(bas_.x - p.x, bas_.z - p.z).length()
				if ic > 0 or son > 1.65:
					kotu += 1
					print("B8 kotu yol oyuncu %s ajan %s: ic %d son %.2f uz %.1f" % [p, q, ic, son, uz])
	_bak("yakalanma yollari", kotu == 0, "%d yol, en uzun %.1f m (%.1f sn), en agir %d ms" % [say, en_uzun, en_uzun / 2.4, en_ms])
	ch._busy = false


func _yakalan(ad: String, oy: Vector3, a0: Vector3, a1: Vector3, goren: int) -> void:
	pl.global_position = oy
	ch._agents[0].position = a0
	ch._agents[1].position = a1
	for st: Dictionary in ch._state:
		st["wait"] = 60.0
		st["aware"] = 0.0
	await get_tree().physics_frame
	var g: Person = ch._agents[goren]
	var g0 := g.position
	var kay := 0.0
	var ic := 0
	var t := 0.0
	var kac: int = ch._catches
	ch._caught(g)
	while not ch.hud.line_open:
		await get_tree().process_frame
		t += get_process_delta_time()
		for k in 2:
			if HS.in_obstacle(ch._agents[k].position, 0.15):
				ic += 1
	var kon: Person = ch._agents[0] if ch._agents[0].talking else ch._agents[1]
	if kon != g:
		kay = g.position.distance_to(g0)
	var u := Vector2(kon.position.x - oy.x, kon.position.z - oy.z).length()
	_bak(ad + ": konusan yaninda, engelsiz", ic == 0 and u < 1.7, "bekleme %.1f sn, uzaklik %.2f, icinde %d kare, goren kaydi %.2f, konusan %s" % [t, u, ic, kay, kon.get_meta("speaker")])
	while ch._busy:
		await get_tree().process_frame
	print("B8   kasada: ajanlar ", ch._agents[0].position, " ", ch._agents[1].position, " bekler ", ch._state[0]["wait"], " ", ch._state[1]["wait"])
	await _sn(1.5)
	_bak(ad + ": kasada hemen yeniden yakalanmaz", ch._catches == kac + 1, ch._catches)


func _yakala() -> void:
	# öteki ajan görür, 1. yakalanmada konuşan hep Ajan 12/b
	await _yakalan("1", Vector3(2, 0.05, -7), Vector3(-5.45, 0, -9), Vector3(1.75, 0, -11.5), 1)
	# listedeki hâl: 3. koridorda (2; -7), konuşan ajan 2 yanına gelir, kasa 6,6 m
	await _yakalan("2", Vector3(2, 0.05, -7), Vector3(-1.75, 0, -13.5), Vector3(1.75, 0, -11.5), 1)
	ch._catches = 1
	await _yakalan("2b", Vector3(5.6, 0.05, -9), Vector3(5.45, 0, -4.6), Vector3(-5.45, 0, -5.5), 0)
	ch._catches = 0


func _cay() -> void:
	pl.frozen = true
	await ch._tea_break()
	var s0: float = ch._tea_left
	pl.frozen = true
	ch._busy = true
	await _sn(3.0)
	_bak("donukken cay sayaci durur", is_equal_approx(ch._tea_left, s0), "%.1f -> %.1f" % [s0, ch._tea_left])
	pl.frozen = false
	ch._busy = false
	await _sn(2.0)
	_bak("serbestken iner", ch._tea_left < s0 - 1.5, ch._tea_left)
	var ph: Node3D = ch.store.get_node("Phone")
	sec = 0
	ch._phone()
	var gor := false
	while ch._busy:
		await get_tree().process_frame
		if ch._called and not gor and ch.hud.line_open:
			gor = true
			var acik: Array = []
			for c in ph.get_children():
				acik.append("%s:%s" % [c.name, (c as Node3D).visible])
			_bak("ahize kalkti, kadran ve kordon yerinde", not (ph.get_node("Ahize") as Node3D).visible and (ph.get_child(0) as Node3D).visible and (ph.get_child(1) as Node3D).visible, acik)
	_bak("geri cagrida cay sayaci kapandi", ch._tea_left == 0.0 and not ch.hud._chase_box.visible and ch._agents.is_empty(), ch._tea_left)
	_bak("ahize yerinde", (ph.get_node("Ahize") as Node3D).visible)
	await _sn(3.0)
	_bak("gittikten sonra sayac yok", not ch.hud._chase_box.visible)


func _garaj() -> void:
	for id: String in ch._needed:
		if not ch._have.has(id):
			await ch._pick(id)
	for c: Array in [[330.0, "06:25"], [390.0, "07:10"], [445.0, "07:25"]]:
		var at := maxf(minf(float(c[0]) + 55.0, 430.0), minf(float(c[0]), ch.END_MIN - 1.0))
		_bak("garaj saati", "%02d:%02d" % [int(at) / 60, int(at) % 60] == c[1], "%d -> %02d:%02d" % [c[0], int(at) / 60, int(at) % 60])
	ch._clock = 330.0
	sec = 0
	ch._checkout()
	while ch._wall_gun == null:
		await get_tree().process_frame
	var g: Node3D = ch._wall_gun
	var g0 := g.global_position
	var uz := 0.0
	var son := pl.global_position
	var sut := 0
	while ch._outcome == "":
		await get_tree().process_frame
		if not is_instance_valid(g):
			continue
		if g.global_position.distance_to(g0) > 0.02 and g.get_parent() == ch.garage:
			uz = maxf(uz, g0.distance_to(pl.global_position + Vector3(0, 1.6, 0)))
		var p := pl.global_position
		if p.distance_to(son) < 1.0 and Vector2(p.x + 1.38, p.z + 1.9).length() < 0.35:
			sut += 1
		son = p
	_bak("cifte yakindan alinir", uz > 0.0 and uz < 1.6, "%.2f m" % uz)
	_bak("sutunun icinden gecmez", sut == 0, sut)
	_bak("sonuc", ch._outcome == "8.4", ch._outcome)


## Konuşmayı geçen tuş olayla basılır: _process içinde action_press, bekleyen arayüze o karede "yeni basıldı" görünmüyordu
func _gec_tusu(basili: bool) -> void:
	var e := InputEventAction.new()
	e.action = "advance"
	e.pressed = basili
	Input.parse_input_event(e)
