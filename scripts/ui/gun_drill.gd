class_name GunDrill
extends Control
## Top doldurma ve atış (kuşatmanın Osmanlı tarafı; Bizans'ın küçük topları da): barut → tapa → gülle →
## sıkıştır (E'ye art arda) → nişan (A/D ile ibreyi yeşil bandın içine al, bant yavaşça kayar) → ateş (E).
## Oyuncu donar, kamera topa bakar; adımlar sağda liste olarak görünür. fired(accuracy 0..1) yayınlanır.

signal step_done(step: String)
signal fired(accuracy: float)

const G := preload("res://scripts/ui/gosterge.gd")
const SurNobeti := preload("res://scripts/combat/sur_nobeti.gd")
const STEPS := ["powder", "wad", "ball", "ram", "aim"]
const RAM_TAPS := 6

var active := false
var step := 0
var _ram := 0
var aim := 0.0            # -1 .. 1
var target := 0.0         # bandın merkezi
var band := 0.18
var _t := 0.0
var _drift := 0.35
var _bas := 0.0           # son basışın parlaması
var _satir_t := 0.0       # yeni adım listede belirir
var _son_adim := -1
## Elle doldurma/nişan (CannonCrew bağlıysa): adımlar dünyada yapılır, bu kontrol yalnız listeyi ve ipuçlarını çizer.
var crew: CannonCrew
var physical := false
var last_impact := Vector3.INF


func bind(c: CannonCrew) -> void:
	crew = c
	physical = true
	c.drill = self
	c.finished.connect(_on_crew_done)


func _on_crew_done(acc: float) -> void:
	last_impact = crew.last_impact
	stop()
	if crew.player:
		crew.player.frozen = true
	fired.emit(acc)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_to_group("ust_liste")      # Hud._toast_y: sağdaki bildirimler listenin üstüne binmez


var _dovus := false            # oyuncunun üstüne yürüyen var, liste kapalı


func start(drift := 0.35, band_w := 0.18, power := 1.0) -> void:
	active = true
	visible = true
	_dovus = false
	step = 0
	if crew:
		last_impact = Vector3.INF
		crew.begin(power)
		queue_redraw()
		return
	_ram = 0
	aim = 0.0
	_drift = drift
	band = band_w
	target = randf_range(-0.5, 0.5)
	queue_redraw()
	if GameState.autotest:
		_auto.call_deferred()


func stop() -> void:
	active = false
	if crew:
		crew.end()
	# "Kısa kaldı: 20 m" süresini doldurur (liste kapanınca o da siliniyordu, okunmuyordu)
	visible = crew != null and crew.feedback != ""
	queue_redraw()


func current() -> String:
	return STEPS[step] if step < STEPS.size() else "fire"


func _process(delta: float) -> void:
	if not active:
		if visible:
			visible = is_instance_valid(crew) and crew.feedback != ""
			queue_redraw()
		return
	# Düşman üstüne yürürken top listesi değil dövüş okunur; iş kaldığı yerden sürer. Yalnız durum değişince yazılır: 34o ateş almayan
	# topta listeyi kendi kaldırıyor, her kare yazılınca geri açılıyordu
	var m := SurNobeti.mesgul(self)
	if m != _dovus:
		_dovus = m
		visible = not m
	_t += delta
	_bas = maxf(0.0, _bas - delta * 5.0)
	_satir_t = minf(1.0, _satir_t + delta * 3.0)
	if step != _son_adim:
		_son_adim = step
		_satir_t = 0.0
	if crew:
		queue_redraw()
		return
	if current() == "aim":
		target = clampf(target + sin(_t * 0.9) * _drift * delta, -0.7, 0.7)
		var inp := Input.get_axis("move_left", "move_right")
		aim = clampf(aim + inp * delta * 1.2, -1.0, 1.0)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not active or GameState.autotest or crew:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("jump"):
		press()
		get_viewport().set_input_as_handled()


func press() -> void:
	if not active or crew:
		return
	match current():
		"powder", "wad", "ball":
			Audio.sfx("harbi", -4.0, lerpf(1.0, [0.8, 1.2, 0.6][step], 0.35))
			step_done.emit(current())
			step += 1
			_bas = 1.0
		"ram":
			_ram += 1
			_bas = 1.0
			Fx.trauma(0.05)
			Audio.sfx("harbi", -16.5, 1.10)
			if _ram >= RAM_TAPS:
				step_done.emit("ram")
				step += 1
		"aim":
			var acc := clampf(1.0 - absf(aim - target) / (band * 2.5), 0.0, 1.0)
			step += 1
			stop()
			fired.emit(acc)


func _auto() -> void:
	for i in 3:
		await get_tree().process_frame
		press()
	for i in RAM_TAPS:
		press()
	aim = target
	press()


func _liste_yeri() -> Rect2:
	return Rect2(size.x - 296.0 - 24.0, size.y * 0.3 - 40.0, 296.0, 58.0 + (STEPS.size() + 1) * 32.0)


## Ekranda duran adım listesinin kutusu (yoksa boş)
func liste_kutusu() -> Rect2:
	return _liste_yeri() if active and is_visible_in_tree() else Rect2()


func _draw() -> void:
	var vs := size
	var font := get_theme_default_font()
	if not active:
		if is_instance_valid(crew):
			_draw_olcu(font, vs)
		return
	# Adım listesi (sağda)
	var r0 := _liste_yeri()
	var en := r0.size.x
	var kg := G.kutu(Color(0.075, 0.055, 0.04, 0.84), G.PIRINC.darkened(0.2), 10, 2)
	kg.shadow_color = Color(0, 0, 0, 0.35)
	kg.shadow_size = 8
	draw_style_box(kg, r0)
	var baslik := tr("UI_GUN_TITLE")
	draw_string(font, r0.position + Vector2(18, 32), baslik, HORIZONTAL_ALIGNMENT_LEFT, en - 36.0, G.sigan(font, baslik, 19, en - 36.0), Color("ffd070"))
	draw_line(r0.position + Vector2(18, 43), Vector2(r0.end.x - 18, r0.position.y + 43), Color(G.PIRINC, 0.5), 1.5)
	for i in STEPS.size() + 1:
		var k: String = STEPS[i] if i < STEPS.size() else "fire"
		var su := i == step
		var y := r0.position.y + 70.0 + i * 32.0
		if su:
			draw_style_box(G.kutu(Color(G.PIRINC, 0.2 + 0.25 * (1.0 - _satir_t)), Color(G.PIRINC, 0.7), 6, 1), Rect2(r0.position.x + 9, y - 21, en - 18, 29))
		var ic := Vector2(r0.position.x + 27, y - 6)
		if i < step:      # bitti: çizilmiş onay (yazı tipinde onay işareti yok)
			draw_polyline(PackedVector2Array([ic + Vector2(-6, 0), ic + Vector2(-1, 5), ic + Vector2(7, -6)]), Color("6fd98a"), 3.0, true)
		else:
			G.elmas(self, ic, 5.0 if su else 3.5, G.ALTIN if su else Color(0.5, 0.45, 0.38))
		var label := tr("UI_GUN_" + k.to_upper())
		if k == "ram" and su and crew == null:
			label += "  %d/%d" % [_ram, RAM_TAPS]
		var col := Color("8fcf9a") if i < step else (G.KREM if su else Color(0.95, 0.9, 0.8, 0.42))
		draw_string(font, Vector2(r0.position.x + 44, y), label, HORIZONTAL_ALIGNMENT_LEFT, en - 56.0, G.sigan(font, label, 18, en - 56.0), col)
	if crew:
		_draw_crew(font, vs)
		return
	# Nişan göstergesi
	if current() == "aim":
		var r := Rect2(Vector2(vs.x * 0.5 - 220, vs.y * 0.64), Vector2(440, 18))
		var tam := absf(aim - target) <= band
		G.oluk(self, r)
		G.bolge(self, r, clampf(target * 0.5 + 0.5 - band * 0.5, 0.0, 1.0), clampf(target * 0.5 + 0.5 + band * 0.5, 0.0, 1.0), G.YESIL, 0.9 if tam else 0.2)
		G.ibre(self, r, r.position.x + r.size.x * (aim * 0.5 + 0.5), G.KREM.lerp(G.ALTIN, float(tam)), 0.4 if tam else 0.0)
		G.yazi(self, font, r.position + Vector2(-100, -24), GameState.pad_text(tr("UI_GUN_AIM_HINT")), 18, G.KREM, r.size.x + 200.0)
	else:
		G.yazi(self, font, Vector2(vs.x * 0.5 - 300, vs.y * 0.66 - 4.0 * _bas), GameState.pad_text(tr("UI_GUN_PRESS")), 21, G.KREM.lerp(G.ALTIN, _bas), 600.0)


## Elle doldurma: şu anki adımın ipucu, sıkıştırma ritim çubuğu, nişanda yükseklik/yön, isabet bilgisi.
func _draw_crew(font: Font, vs: Vector2) -> void:
	if crew.state == "aim" and crew._aiming:
		# Koyu zeminle: kalasların, kalabalığın önünde okunmuyordu
		G.yazi_zemin(self, font, Vector2(vs.x * 0.5 - 420, vs.y * 0.75), GameState.pad_text(crew.hint()), 20, G.KREM, 840.0)
	if crew.state == "ram" and crew.carrying == "rammer":
		var r := Rect2(Vector2(vs.x * 0.5 - 200, vs.y * 0.64), Vector2(400, 18))
		G.oluk(self, r)
		G.bolge(self, r, 0.38, 0.62, G.YESIL, clampf(1.0 - absf(crew.ram_phase - 0.5) / 0.3, 0.0, 1.0))
		G.ibre(self, r, r.position.x + r.size.x * crew.ram_phase)
	if crew.state == "aim" and crew._aiming:
		G.yazi_zemin(self, font, Vector2(vs.x * 0.5 - 200, vs.y * 0.69), tr("UI_CREW_ELEV") % [int(round(crew.elev)), int(round(crew.yaw))], 20, Color("ffd070"), 400.0)
		# Nişangâh: güllenin düşeceği yerde (ekran ortası değil: gülle namlu çizgisinin altına düşer)
		var c := vs * 0.5
		var cam3 := get_viewport().get_camera_3d()
		if crew.predicted != Vector3.INF and cam3 and not cam3.is_position_behind(crew.predicted):
			c = cam3.unproject_position(crew.predicted)
		for w: Array in [[Color(0.05, 0.03, 0.02, 0.7), 5.0], [Color(1, 0.95, 0.8, 0.95), 2.2]]:
			draw_arc(c, 13.0, 0, TAU, 32, w[0], w[1], true)
			for a: float in [0.0, PI * 0.5, PI, PI * 1.5]:
				var d := Vector2(cos(a), sin(a))
				draw_line(c + d * 9.0, c + d * 20.0, w[0], w[1], true)
	_draw_olcu(font, vs)


## "İSABET!", "Kısa kaldı: 20 m", "Oturdu!": ekranın ortasının üstünde
func _draw_olcu(font: Font, vs: Vector2) -> void:
	if crew.feedback != "":
		G.yazi(self, font, Vector2(vs.x * 0.5 - 420, vs.y * 0.42), crew.feedback, 32, Color("ffd070"), 840.0)
