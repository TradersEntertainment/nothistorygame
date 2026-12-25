extends Node
## Bölüm 3, oyuncunun gözünden: anons bitince Cemal'in istemi; görünmezken planı duyma, süpürme sözü ve uyarı
const D := "D:/oyun_gecici/b3duz/"
var ch: Node
var t0 := 0.0


func _yaz(s: String) -> void:
	print("B3K t=%.2f %s" % [Time.get_ticks_msec() / 1000.0 - t0, s])


func _cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(D + ad + ".jpg", 0.9)
	_yaz("KARE %s istem='%s'" % [ad, ch.hud.prompt_text()])


func _s(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _soz(k: String, son := 90.0) -> bool:
	var g := [false]
	var f := func(a): if String(a).begins_with(k): g[0] = true
	ch.hud.line_shown.connect(f)
	var t := 0.0
	while not g[0] and t < son:
		await get_tree().process_frame
		t += get_process_delta_time()
	ch.hud.line_shown.disconnect(f)
	return g[0]


func _yaslan(n: Vector3, y: float) -> void:
	for i in 30:
		ch.player.face(n + Vector3(0, y, 0))
		await get_tree().process_frame


func basla(c: Node) -> void:
	ch = c
	t0 = Time.get_ticks_msec() / 1000.0
	ch.hud.line_shown.connect(func(k): _yaz("SOZ " + String(k)))
	while ch.player.frozen or ch.phase != "office":
		await get_tree().process_frame
	ch._on_interact("file")
	while ch.player.frozen:
		await get_tree().process_frame
	# Anons sürerken Cemal'e bakar
	var b: Node3D = null
	for n in ch.bureau.find_children("*", "StaticBody3D", true, false):
		if str(n.get_meta("interact_id", "")) == "bur_cemal":
			b = n
	var yer := b.global_position
	for a in [0.0, PI / 2, PI, -PI / 2]:
		ch.player.global_position = Vector3(yer.x + sin(a) * 1.7, 0.05, yer.z + cos(a) * 1.7)
		await _yaslan(yer, 0.4)
		if ch.player.focus_id == "bur_cemal":
			break
	_yaz("odak=%s" % ch.player.focus_id)
	await _s(0.5)
	await _cek("b1_is_surerken")
	while ch._busy:
		await get_tree().process_frame
	await _s(1.0)
	_yaz("is bitti odak=%s" % ch.player.focus_id)
	await _cek("b2_is_bitince")
	# Garaja geç (brifing, depo ve asansör atlanır)
	ch._done["mufide"] = true
	await _s(0.2)
	var pw = ch.player.enable_nihat_powers(3)
	pw.witnessed.connect(ch._on_witnessed)
	pw.eavesdrop.connect(ch._on_eavesdrop)
	pw.veil_changed.connect(ch._on_veil)
	ch._clock = -1.0
	ch._done["riza"] = true
	await _s(0.2)
	ch._load_garage()
	ch._done["lift"] = true
	await _soz("D3_N_EAVES_HINT")
	await _s(4.0)
	pw.set_cloak(true)
	await _s(1.0)
	var h: Node3D = ch.hikmet
	ch.player.global_position = h.global_position + Vector3(1.6, 0, 0.5)
	await _yaslan(h.global_position, 1.3)
	await _soz("D3_H_EAVES")
	await _s(1.0)
	await _cek("b3_plan")
	pw.energy = 1.0
	await _soz("D3_H_SWEEP")
	await _s(0.8)
	ch.player.face(h.global_position + Vector3(0, 0.9, 0))
	await _cek("b4_supurme")
	while ch._sab_uyari_t < 0.0 and ch._sab_target != "":
		ch.player.global_position = h.global_position + Vector3(1.5, 0, 0.3)
		ch.player.face(h.global_position + Vector3(0, 0.7, 0))
		await get_tree().process_frame
	await _s(0.15)
	_yaz("uyari: gorunmez=%s hedef=%s kayip=%s" % [ch._gorunmez(), ch._sab_target, ch._lost])
	await _cek("b5_uyari")
	pw.set_cloak(false)
	await _s(0.3)
	_yaz("perde indi hedef='%s' kayip=%s sadakat=%d" % [ch._sab_target, ch._lost, int(ch._loyalty())])
	await _soz("D3_H_SWEEP_CAUGHT", 8.0)
	await _s(0.8)
	ch.player.face(h.global_position + Vector3(0, 1.3, 0))
	await _cek("b6_yakalandi")
	get_tree().quit()
