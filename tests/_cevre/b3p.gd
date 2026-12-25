extends Node
## Bölüm 3: görünmezlik sözleri ile süpürmenin sırası ve Büro isteminin kalıcılığı (bassiz.sh; --sen=perde5,yok --eski --dil=en)
var ch: Node3D
var t0 := 0.0
var kod := "res://tests/_cevre/b3p_yeni.gd"
var kayip := 0
var bitti := false


func _t() -> float:
	return Time.get_ticks_msec() / 1000.0 - t0


func _yaz(s: String) -> void:
	print("B3P t=%5.2f %s" % [_t(), s])


func _bekle(t: float) -> void:
	while _t() < t:
		await get_tree().process_frame


func _ready() -> void:
	var sen := "yok"
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--sen="):
			sen = s.substr(6)
		elif s == "--eski":
			kod = "res://tests/_cevre/b3p_eski.gd"
		elif s.begins_with("--dil="):
			TranslationServer.set_locale(s.substr(6))
	print("B3P kod=", kod, " dil=", TranslationServer.get_locale(), " acilis=", Time.get_ticks_msec())
	for x in sen.split(","):
		await _kur(x)
		ch.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	print("B3P BITTI")
	get_tree().quit()


func _kur(x: String) -> void:
	ch = Node3D.new()
	ch.set_script(load(kod))
	if x != "istem":
		ch.set_meta("bos", true)
	add_child(ch)
	await get_tree().process_frame
	ch.hud.set_fade(0.0)
	ch.player.frozen = false
	print("B3P ==== ", x)
	if x == "istem":
		await _istem()
		return
	ch.phase = "garage"
	var pw = ch.player.enable_nihat_powers(3)
	pw.witnessed.connect(ch._on_witnessed)
	pw.eavesdrop.connect(ch._on_eavesdrop)
	pw.veil_changed.connect(ch._on_veil)
	ch._load_garage()
	ch.hikmet.position = Vector3(-2.7, 0, -0.9)
	ch._garaj_hazir = true
	ch.player.global_position = Vector3(2.0, 0, 1.6)
	await get_tree().create_timer(0.5).timeout
	t0 = Time.get_ticks_msec() / 1000.0
	kayip = 0
	bitti = false
	ch.hud.line_shown.connect(func(k): _yaz("SOZ %s ses=%.2f gorunmez=%s" % [k, ch.hud.voice_stream(k).get_length() if ch.hud.voice_stream(k) else 0.0, ch._gorunmez()]))
	ch.hud.bark("SPK_NIHAT", "D3_N_23", 4.0)
	ch._eaves_hint_later()
	ch._sabotage()
	var yakin := Vector3(-1.3, 0, -0.9)
	match x:
		"perde5":
			await _bekle(5.0); pw.set_cloak(true)
			await _bekle(6.0); ch.player.global_position = yakin
			await _izle(60.0)
		"perde10":
			await _bekle(9.0); pw.set_cloak(true)
			await _bekle(10.5); ch.player.global_position = yakin
			await _izle(60.0)
		"perdeac":
			await _bekle(9.0); pw.set_cloak(true)
			await _bekle(10.5); ch.player.global_position = yakin
			while ch._sab_target == "" and _t() < 60.0:
				await get_tree().process_frame
			_yaz("supurmeye gidiyor gorunmez=%s sadakat=%d" % [ch._gorunmez(), int(ch._loyalty())])
			await _bekle(_t() + 1.2)
			ch.player.global_position = ch.hikmet.global_position + Vector3(1.2, 0, 0)
			await _bekle(_t() + 1.0)
			_yaz("hedef=%s sadakat=%d (gorunmez yaninda)" % [ch._sab_target, int(ch._loyalty())])
			pw.set_cloak(false)
			await _bekle(_t() + 0.2)
			_yaz("perde indi: hedef='%s' sadakat=%d kayip=%s" % [ch._sab_target, int(ch._loyalty()), ch._lost])
			await _izle(_t() + 5.0)
		"kisa":
			await _bekle(5.0); pw.set_cloak(true)
			await _bekle(6.0); ch.player.global_position = yakin
			await _bekle(9.0); pw.set_cloak(false)
			await _izle(17.0)
			_yaz("duyuldu=%s sira=%s" % [ch._eaves, ch.get("_perde_soz")])
			pw.set_cloak(true)
			await _izle(60.0)
		"ucus":
			await _bekle(10.0); ch._on_witnessed(ch.hikmet)
			await _izle(60.0)
		_:
			await _izle(60.0)


func _izle(son: float) -> void:
	var g: bool = ch._gorunmez()
	var h: String = ch._sab_target
	while _t() < son:
		await get_tree().process_frame
		if ch._gorunmez() != g:
			g = ch._gorunmez()
			_yaz("gorunmez=%s" % g)
		if ch._sab_target != h:
			h = ch._sab_target
			_yaz("hedef='%s' uyari_t=%s" % [h, ch.get("_sab_uyari_t")])
		if ch._lost.size() > kayip:
			kayip = ch._lost.size()
			_yaz("KAYIP %s duyuldu=%s uyari_t=%s" % [ch._lost.keys(), ch._eaves, ch.get("_sab_uyari_t")])
			son = _t() + 11.0


func _istem() -> void:
	t0 = Time.get_ticks_msec() / 1000.0
	ch.phase = "bureau"
	ch._done["file"] = true
	var n := 0
	for b in ch.bureau.find_children("*", "StaticBody3D", true, false):
		var id := str(b.get_meta("interact_id", ""))
		if id == "" or ch.bureau.prompt_for(id) == "" or n >= 3 or not (id in ["bur_cemal", "bur_teapot", "bur_typewriter"]):
			continue
		print("B3P aday ", id)
		var m: Vector3 = b.global_position
		for a in [0.0, PI / 2, PI, -PI / 2]:
			ch.player.global_position = Vector3(m.x + sin(a) * 1.3, 0.05, m.z + cos(a) * 1.3)
			ch.player.face(m)
			for i in 4:
				await get_tree().physics_frame
				ch.player.face(m)
			if ch.player.focus_id == id:
				break
		if ch.player.focus_id != id:
			continue
		n += 1
		var once: String = ch.hud.prompt_text()
		ch._busy = true
		for i in 5:
			await get_tree().process_frame
		var is_surerken: String = ch.hud.prompt_text()
		ch._busy = false
		for i in 5:
			await get_tree().process_frame
		_yaz("ISTEM %s bakinca='%s' is surerken='%s' is bitince='%s'" % [id, once, is_surerken, ch.hud.prompt_text()])
	# Bölümün kendi kimliği ve boş bakış
	ch._on_focus("mufide"); _yaz("mufide='%s'" % ch.hud.prompt_text())
	ch._on_focus(""); _yaz("bos='%s'" % ch.hud.prompt_text())
