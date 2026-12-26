extends Node3D
## Bölüm 2 — Yağlı Kızaklar (CHAPTERS.md, Bölüm 2).
## Gökten düşüş → telsiz (Telsiz Bağı) → kızak kaçışı (şerit, zıplama, kadırga kovalar,
## iade garantisi geri sayar) → Haliç: kıyı mı zincir mi (süreli) → sonuç → akış şeması.
##
## Sonuçlar: 2.1 kıyıda yakalandı · 2.2 kıyıya gizlice çıktı (hiç tökezlemeden)
##           2.3 zincire ulaştı · 2.4 zincirden düştü · 2.5 kırmızı düğme (garanti içinde)
##
## Test: --chapter=2 --autotest[=perfect|chain|chainfail|red|swimshore|swimsneak|swimchain|bos]

const RUN_SPEED := 7.4
const SHIP_SPEED := 6.6
const START_S := 14.0
const START_GAP := 13.0
const BOW := 9.9                 # kadırga merkezinden pruvaya
const CHECKPOINTS := [14.0, 50.0, 84.0]      # 84: 92'deki kütük artık orta şeritte, 88'den başlayana 4 m kalırdı
const LAND_S := 3.0               # gökten düştüğü yer: pruvanın 5,4 m önü; "Şimdi koş"tan sonra START_S'ye kendi yürür
const CHASE_SHOW := 26.0          # KADIRGA çubuğu bu aralıkta boş (koşu 13 m'de yarı dolu başlar; 13'e göre hep boştu)
const WARRANTY_WARN_S := 30.0      # 36'ydı: uyarıdan bitişe 4,6 sn, basılı tutma 3 sn sürüyor (şimdi 5,4 sn)
const WARRANTY_END_S := 70.0      # Hikmet'in "garanti bitti"si kızağın ucundaki "yokuş bitiyor"dan önce bitsin
const RED_HOLD_SECONDS := 3.0

var level: Slipway
var player: Player
var hud: Hud

var _underwater := false
var _dive_uw := false       # suya çarpış anından yüzeye dönene dek: kamera yüzeyde dururken de sualtı sisi/tonu açık (ilk karede beyaz dip görünüyordu)
var phase := "intro"        # intro, run, caught, swim, done
var lane := 1
var ship_s := 0.0
var stumble_t := 0.0
var hits := 0
var red_hold := 0.0
var warranty := true
var _warned := false
var _edge_said := false
var _after_warranty_said := false
var _stumble_i := 0
var _outcome := ""
## Yakalayan askerlerin durduğu yer (oyuncuya göre: ileri, yan) ve bkz. _seize
const SEIZE_AHEAD := 1.0
const SEIZE_SIDE := 0.55
const GRIP_PTS := [Vector3(0, 0.035, 0.07)]      # oyuncunun görünen bileğinde tutuş noktası (el çerçevesinde)
const GRIP_TUT := {"eksen": Vector3.BACK, "r": 0.032}      # bilek: el çerçevesinin z ekseninde
const SEIZE_STAND_Y := 0.1       # askerin zemini, oyuncunun ayağından bu kadar yüksek olursa omuz bileğe yetişir
const SEIZE_LIFT_MAX := 0.35     # alçak zemini en çok bu kadar kabartır (ayak havada görünmez)
const FREE_HOLD := Vector3(-0.24, -0.2, -0.45)   # Tolga'nın sol elinin kameradaki yeri (_grab_arms)
const SEIZE_BACK := 0.72         # askerin gövde merkezi, bileğin ışın üzerinde bu kadar ötesinde
const GRIP_MAX := 0.10                            # avuç-bilek hatası sınırı (m); _seize_audit denetler
var _arrow_hits := 0
var _shore_props: Array = []
var _priority_until := 0.0   # önemli telsiz satırı (garanti) bitene dek tökezleme repliği onu kesmez
var _stowed := false
var _rumble_t := 0.0


func _stow(on: bool) -> void:
	if on != _stowed:
		_stowed = on
		player.stow_hands(on)


func _ready() -> void:
	GameState.snapshot(2)
	level = Slipway.new()
	add_child(level)
	level.yol_kapat(true)      # kovalamacada yolun iki yanı kapalı; suya düşünce açılır
	player = Player.new()
	add_child(player)
	hud = Hud.new()
	add_child(hud)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(GameState.telsiz_bag)
	hud.bag_locked = true
	hud.update_bag(GameState.bag)
	hud.line_shown.connect(_on_line)
	player.outfit_enabled = false      # dış kamera oyuncuyu 2,6-3,2 sn donduruyor, kadırga ve oklar beklemiyordu (bkz. _input)
	player.show_remote(true)
	_boat_place()
	if GameState.autotest:
		# bos: kovalamacanın sayıları ölçülür; 2,5 kat hızda düşük karede tökezleme 0,9 sn yerine tek kare sürüyordu
		Engine.time_scale = 1.0 if GameState.autotest_variant == "bos" else 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


## Koşarken ve yüzerken "kendine bak" (V, kolda sağ çubuğa basış) ve selfie dış kamera açmaz: oyuncu donuyor, kadırga
## gelmeye, oklar düşmeye devam ediyordu (koşunun ilk 6 saniyesinde her basış yakalanmaydı). Selfie'nin sesi ve sözü kalır.
var _selfie_until := 0.0


func _input(event: InputEvent) -> void:
	if player == null or hud == null or player.frozen or hud.is_bag_open():
		return
	if event.is_action_pressed("outfit"):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("use_item") and player.held_item() == "selfie":
		get_viewport().set_input_as_handled()
		if _now() >= _selfie_until:
			_selfie_until = _now() + 3.0
			Audio.sfx("camera", -8.0)
			if _now() >= _priority_until:
				hud.bark("SPK_TOLGA", "ITEM_SELF_SELFIE", 3.0)


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH2_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH2_SUB"), 20, Color(1, 1, 1, 0.7)]], 1.8)
	hud.clear_card()

	# Gökten düşüş
	var hizli := Stage.fast()
	var inis := START_S if hizli else LAND_S
	ship_s = START_S - START_GAP - BOW - (0.0 if hizli else CREEP)
	level.set_ship_s(ship_s)
	player.global_position = level.s_to_world(inis, 0.0, 6.0)
	player.face(level.s_to_world(inis + 25.0, 0.0, -4.0))
	_capture_mouse()
	await hud.fade_to(0.0, 0.5)
	await _wait(0.8)
	player.shake(1.2)
	await _wait(0.3)
	player.face(level.s_to_world(START_S - START_GAP - (0.0 if hizli else CREEP), 0.0, 5.6 if hizli else 4.4))     # güverte, tayfa ve direk fesin kenarının altında kalsın
	# Göz kadırgaya kilitlenir (dar bakış, kamera yerinde): 13 m yukarıdaki kadırga kadrajın üçte birini doldurur;
	# eskiden yokuşun tepesinde küçücük görünüyordu, "üstüme geliyor" tehdidi okunmuyordu (tur 3). Kontrol gelmeden
	# önce bakış olağan genişliğine döner.
	_intro_zoom(0.6 if hizli else 0.88, 1.4)

	await _t("D2_T_01")
	await _h("D2_H_02")
	var radio := await hud.choose(["UI_CHOICE_RADIO_YES", "UI_CHOICE_RADIO_NO"], 4.0, 0)
	GameState.flags["ch2_radio_answered"] = radio == 0
	if radio == 0:
		GameState.telsiz_bag = mini(5, GameState.telsiz_bag + 1)
		hud.set_signal(GameState.telsiz_bag)
		await _h("D2_H_RADIO_YES")
	else:
		await _h("D2_H_RADIO_NO")
	if hizli:
		await _t("D2_T_03")
		await _h("D2_H_04")
		hud.set_objective(tr("UI_OBJ_RUN"))
		hud.show_controls(true, "UI_RUN_HINT")
		await _t("D2_T_05")
		await _say("SPK_SOLDIER", "D2_S_06")
	else:
		await _in_yokus()
	hud.bark("SPK_HIKMET", "D2_H_07", 1.5)

	# Kızak kaçışı: kadırga START_S'de tam 13 m geriden gelir (denge); replikler geçilmiş ya da oyuncu yukarıda kalmışsa
	# aralık o noktaya dek tamamlanır (_run_step, _kosu_bas)
	_creep_dur = 0.0
	var s0 := level.world_to_s(player.global_position)
	if hizli or s0 > START_S - 0.4:
		ship_s = START_S - START_GAP - BOW
		level.set_ship_s(ship_s)
	else:
		_kosu_bas = Vector2(s0, ship_s)
	_intro_zoom(1.0, 0.5)
	if hizli:
		player.face(level.s_to_world(START_S + 40.0, 0.0, 1.0))
	else:
		var x0 := level.world_to_x(player.global_position)
		for l in 3:
			if absf(float(Slipway.LANES[l]) - x0) < absf(float(Slipway.LANES[lane]) - x0):
				lane = l
		_turn_to(player.global_position + level.down_dir() * 40.0, 0.35, -0.1, true)      # geriye bakan oyuncu da önünü görür
	# Yavaş makinede diyaloglar fizikten önce bitebilir: oyuncu yere inmeden koşu başlamasın
	var wait := 0
	while not player.is_on_floor() and wait < 120:
		await get_tree().physics_frame
		wait += 1
	phase = "run"
	player.speed_mult = 1.0
	player.move_mode = "script"
	player.frozen = false
	hud.set_objective(tr("UI_OBJ_RUN"))
	while phase in ["run", "caught"]:
		await get_tree().process_frame
	if phase == "done":
		return
	await _swim()
	await _end_chapter()


var _kosu_bas := Vector2.INF      # koşu START_S'nin yukarısında başladıysa: (oyuncunun s'si, kadırganın s'si)


## "Şimdi koş" denince oyuncu serbesttir: aynı sözler akarken yağlı kızaktan kendisi iner, kadırga arkasından asıla asıla
## gelir; "Çekil!" ve "KOŞ!" ile koşu her zamanki yerinde başlar (eskiden 17 sn daha yerinde donuk duruyordu).
func _in_yokus() -> void:
	_intro_zoom(1.0, 0.7)
	hud.set_objective(tr("UI_OBJ_RUN"))
	_creep_start(["D2_T_03", "D2_H_04", "D2_T_05", "D2_S_06"])
	_turn_to(level.s_to_world(START_S + 40.0, 0.0, 1.0), 0.8, -0.1, true)
	phase = "in"
	player.frozen = false
	hud.show_controls(true, "UI_CH2_IN")      # köşede: söz sürerken istem satırı görünmez
	await hud.soz_akisi([["SPK_TOLGA", "D2_T_03"], ["SPK_HIKMET", "D2_H_04"],
		["SPK_TOLGA", "D2_T_05", func() -> void: hud.show_controls(true, "UI_RUN_HINT")], ["SPK_SOLDIER", "D2_S_06"]])
	if GameState.autotest:
		Input.action_release("move_forward")
		print("INIS s=%.1f gemi=%.1f sure=%.1f/%.1f" % [level.world_to_s(player.global_position), ship_s + BOW, _creep_t, _creep_dur])


## Yokuş aşağı ağır yürüyüş: hız, sözler bitince START_S'de olacak kadardır. Yerinde kalanı pruva önüne katar.
func _in_step() -> void:
	if GameState.autotest:
		Input.action_press("move_forward")
	var s := level.world_to_s(player.global_position)
	player.speed_mult = clampf((START_S - s) / maxf(_creep_dur - _creep_t, 0.5), 0.6, 2.4) / Player.WALK
	var sinir := clampf(s, ship_s + BOW + 2.6, START_S)
	if absf(sinir - s) > 0.001:
		player.global_position += level.down_dir() * (sinir - s)


## Giriş konuşurken kadırga yerinde durmaz: CREEP metre geriden, asıla asıla (CREEP_PULLS çekiş) sürünerek koşunun
## başladığı yere iner, her çekişte yer hafifçe titrer. Eskiden "tepeden bir gemi geliyor" denirken 33 sn kıpırdamıyordu.
const CREEP := 3.4            # itenler kızağın başındaki kazıklara dayanmasın diye en çok bu kadar
const CREEP_PULLS := 9
var _creep_t := 0.0
var _creep_dur := 0.0
var _creep_n := 0


func _creep_start(keys: Array) -> void:
	if Stage.fast():
		return
	_creep_t = 0.0
	_creep_n = 0
	var d := 0.8
	for k: String in keys:
		d += _voice_len(k, 2.5) + 0.25
	_creep_dur = d


func _creep_step(delta: float) -> void:
	_creep_t += delta
	var u := clampf(_creep_t / _creep_dur, 0.0, 1.0) * CREEP_PULLS
	var n := int(u)
	ship_s = START_S - START_GAP - BOW - CREEP * (1.0 - (n + smoothstep(0.0, 0.7, u - n)) / CREEP_PULLS)
	level.set_ship_s(ship_s)
	level.chase_gap = START_S - ship_s - BOW      # öndeki gölge yaklaştıkça koyulaşır
	if n != _creep_n:
		_creep_n = n
		player.shake(0.05 + 0.012 * n)


var _zoom_tw: Tween


## Açılışta oyuncunun gözünün kadırgaya kilitlenmesi: bakış açısı ayarlanan değerin mult katına iner (kamera yerinde).
func _intro_zoom(mult: float, t: float) -> void:
	if _zoom_tw and _zoom_tw.is_valid():
		_zoom_tw.kill()
	var fov := float(GameState.settings.get("fov", 72.0)) * mult
	if t <= 0.0 or GameState.autotest and not GameState.pace:
		player.camera.fov = fov
		return
	_zoom_tw = create_tween()
	_zoom_tw.tween_property(player.camera, "fov", fov, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Konuşma sürerken de A/D ile kızakta yana kayılır (33 sn donuk duruluyordu); koşu seçilen şeritten başlar. Tuşun yönü
## bakışa göredir: oyuncu yokuş yukarı, kadırgaya bakıyor.
func _intro_lane(delta: float) -> void:
	if not player.is_on_floor() or hud.is_choosing():
		return
	var side := level.track.global_transform.basis.x.normalized()
	var yon := 1 if player.camera.global_basis.x.dot(side) >= 0.0 else -1
	if Input.is_action_just_pressed("move_left"):
		lane = clampi(lane - yon, 0, 2)
	if Input.is_action_just_pressed("move_right"):
		lane = clampi(lane + yon, 0, 2)
	var dx: float = Slipway.LANES[lane] - level.world_to_x(player.global_position)
	if absf(dx) > 0.02:
		player.global_position += side * clampf(dx, -2.6 * delta, 2.6 * delta)


# ================================================================ koşu

func _process(delta: float) -> void:
	if hud == null:
		return
	hud.fez.motion = player.horizontal_speed() * 0.6
	# Sualtı görünümü kameranın gerçek yüksekliğine bağlı (dalış, düşüş)
	var uw := _dive_uw or player.camera.global_position.y < level.water_y - 0.02
	if uw != _underwater:
		_underwater = uw
		hud.set_underwater(uw)
		level.set_underwater(uw)
	if phase not in ["done"] and Input.is_action_just_pressed("fez"):
		var on: bool = not GameState.flags.get("fez", true)
		GameState.flags["fez"] = on
		hud.set_fez(on)
	if phase == "run":
		_run_step(delta)
		_red_button(delta)
	elif phase == "intro":
		_intro_lane(delta)
	elif phase == "in":
		if _creep_dur > 0.0:
			_creep_step(delta)
		_in_step()
	elif _dinle:
		_dinle_adim(delta)
	if _tara_on:
		_tara_adim(delta)
	_boat_tick(delta)
	_swim_fx()
	_archers_tick(delta)
	_watchers_tick(delta)


## Yüzüşün görüntüsü ve sesi ortak yerde (scripts/player/yuzme.gd: kulaç, su çırpma, köpük, V dalgası, su çizgisi, damla,
## soluk); burası suyun yüzünü ve kalan nefesi verir.
func _swim_fx() -> void:
	player.su_y = level.water_y
	if player.yuzme:
		player.yuzme.nefes = _breath


## Fizik adımında: halatın üstünden havada geçildiyse işaretle (kare takılsa bile adil olsun);
## test botu da burada karar verir, yavaş makinede kare atlanınca engeli kaçırmasın.
var _air_t := 0.0


func _physics_process(delta: float) -> void:
	if phase != "run" or hud == null:
		return
	var s := level.world_to_s(player.global_position)
	if GameState.autotest and GameState.autotest_variant != "bos":      # bos: hiçbir tuşa basmayan oyuncu
		_auto_step(s)
	# Gerçek sıçrama: en az 0,3 sn havada (sıçrama ~0,96 sn sürer). Kızağın ek yerlerinde (s≈23,5 ve s≈95) koşan oyuncu
	# zıplamadan 0,2 sn havalanıyor; tek adımlık kopma da "halatı aştı" sayılıyordu (halat 24 m'ye alınınca ölçüldü)
	_air_t = 0.0 if player.is_on_floor() else _air_t + delta
	for o in level.obstacles:
		if not o["resolved"] and o["kind"] == "rope" and o["s"] - s <= 0.8 and o["s"] - s > -1.5 and _air_t >= 0.3:
			o["cleared"] = true


func _run_step(delta: float) -> void:
	var s := level.world_to_s(player.global_position)
	var x := level.world_to_x(player.global_position)
	if Input.is_action_just_pressed("move_left"):
		lane = maxi(0, lane - 1)
	if Input.is_action_just_pressed("move_right"):
		lane = mini(2, lane + 1)
	stumble_t = maxf(0.0, stumble_t - delta)
	var speed := RUN_SPEED * (0.35 if stumble_t > 0.0 else 1.0)
	var side := level.track.global_transform.basis.x.normalized()
	var target_x: float = Slipway.LANES[lane]
	player.script_velocity = level.down_dir() * speed + side * (target_x - x) * 7.0

	# Kadırga: sabit hızla gelir, çok geride kalırsa yetişir
	if _kosu_bas != Vector2.INF and s < START_S:
		ship_s = lerpf(_kosu_bas.y, START_S - START_GAP - BOW, clampf(inverse_lerp(_kosu_bas.x, START_S, s), 0.0, 1.0))
	else:
		_kosu_bas = Vector2.INF
		ship_s += SHIP_SPEED * delta
		ship_s = maxf(ship_s, s - BOW - 22.0)
	level.set_ship_s(ship_s)
	var gap := s - (ship_s + BOW)
	hud.set_chase(tr("UI_CHASE"), 1.0 - clampf(gap / CHASE_SHOW, 0.0, 1.0))
	# Kadırga yaklaştıkça yer sarsılır (kütüklerin gümbürtüsü): kamera hafifçe titrer
	_rumble_t -= delta
	if gap < 12.0 and _rumble_t <= 0.0:
		_rumble_t = 0.25
		player.shake(0.05 + 0.2 * (1.0 - clampf(gap / 12.0, 0.0, 1.0)))
	level.chase_gap = gap
	# Omuz üstünden bakış (tur 4): ilk halat aşılınca bir kez, 0,56 sn; ekranlı oyunda (testte atlanır)
	if not _glanced and s >= 28.0 and not (GameState.autotest and not GameState.pace):
		_glance()

	# Engeller
	var prompt := ""
	for o in level.obstacles:
		if o["resolved"]:
			continue
		var ds: float = o["s"] - s
		if ds <= 0.0:
			o["resolved"] = true
			var hit := false
			if o["kind"] == "rope":
				hit = player.is_on_floor() and not o.get("cleared", false)
			else:
				hit = lane in o["lanes"]
			if hit:
				_stumble(o)
		elif ds < 12.0 and prompt == "":
			# Halat: havada ~5.4 m gidilir; istem geçerli sıçrama aralığında çıkar (erken basan tökezlemesin)
			if o["kind"] == "rope":
				if ds < 6.0:
					prompt = GameState.tr_pad("UI_QTE_JUMP")
			elif lane in o["lanes"]:
				prompt = GameState.tr_pad("UI_QTE_DODGE")
	hud.set_qte(prompt)

	# İade garantisi
	if not _warned and s > WARRANTY_WARN_S:
		_warned = true
		hud.bark("SPK_HIKMET", "D2_H_WARRANTY", 3.5)
		# Hikmet "düğmeyi basılı tut" der ama hangi tuş, ne olur söylemez: süre dolana kadar köşede yazar
		hud.show_controls(true, "UI_WARRANTY_HINT")
		_priority_until = _now() + PRIORITY_WAIT + _voice_len("D2_H_WARRANTY", 3.5)
	# Süre dolarken düğme basılıysa basış yarıda kesilmez: 3 saniyeyi tamamlar, bırakırsa garanti o an biter
	if warranty and s > WARRANTY_END_S and not (red_hold > 0.0 and Input.is_action_pressed("red_button")):
		warranty = false
		preload("res://scripts/ui/tutanak.gd").yaz("iade", 1.2)
		hud.bark("SPK_HIKMET", "D2_H_WARRANTY_END", 3.0)
		hud.show_controls(true, "UI_RUN_HINT")
		_priority_until = _now() + PRIORITY_WAIT + _voice_len("D2_H_WARRANTY_END", 3.0)
		# Basılı tutma yarıda kaldıysa çubuk ve tetik görseli sıfırlansın
		red_hold = 0.0
		hud.set_red_progress(0.0)
		player.press_red(0.0)

	# Kızağın ucu: "Yokuş bitiyor... Yokuş bitti!" tam kenarda biter, çığlık havada başlar (_plunge)
	if not _edge_said and s >= Slipway.LENGTH - 1.0 - RUN_SPEED * _edge_lead():
		_edge_said = true
		if GameState.autotest:
			print("EDGELINE s=%.1f lead=%.2f" % [s, _edge_lead()])
		hud.bark("SPK_TOLGA", "D2_T_FALL", 1.6)

	if gap < 0.8:
		_caught(s)
	elif s >= Slipway.LENGTH - 1.0:
		phase = "swim"


## Garanti satırı sırada bekleyebilir (asker bağırıyorsa hud.bark en çok 6 sn bekletir): öncelik beklerken de sürer,
## bitişi ses gerçekten başlayınca kurulur. Eskiden süre istek anından sayılıyor, uyarı geç başlayınca erken doluyordu.
const PRIORITY_WAIT := 6.0


func _on_line(key: String) -> void:
	for k: String in ["D2_H_WARRANTY", "D2_H_WARRANTY_END"]:
		if key == GameState.line_variant(k):
			_priority_until = _now() + _voice_len(k, 3.0)
	if key == GameState.line_variant("D2_H_SWIM_BOAT"):
		_kayik_soz = _voice_len("D2_H_SWIM_BOAT", 2.5) + 0.1


var _glanced := false


## Omuz üstünden bakış: kamera 0,56 sn'de kadırgaya döner (dev pruva kadrajı doldurur), geri gelir. Kamera oyuncunun
## gözünde kalır; yalnız bakış döner (yürüyüş yönü ve şerit tuşları script_velocity ile sürdüğü için kontrol kaybı yok;
## fare dönüşü korunur: dönüş eklemeli uygulanır). Oynanışı, süreleri ve engel zamanlamasını değiştirmez.
func _glance(bekle := 0.2) -> void:
	_glanced = true
	var turn := PI * 0.93
	var pitch := 0.24
	var last := {"e": 0.0}
	var apply := func(e: float) -> void:
		var d: float = e - float(last["e"])
		last["e"] = e
		if is_instance_valid(player):
			player.rotation.y += d * turn
			player.camera.rotation.x += d * pitch
	var tw := create_tween()
	tw.tween_method(apply, 0.0, 1.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(bekle)
	tw.tween_method(apply, 1.0, 0.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	player.shake(0.25)


## "Yokuş bitti!" kenarda bitsin diye replik kenardan bu kadar saniye önce başlar (kaydın uzunluğu).
func _edge_lead() -> float:
	var vs := hud.voice_stream("D2_T_FALL")
	return clampf(GameState.voice_len(vs), 1.0, 4.8) if vs else 1.4


func _stumble(o: Dictionary) -> void:
	hits += 1
	if GameState.autotest:
		print("STUMBLE kind=%s s=%.1f lanes=%s lane=%d floor=%s fps=%d" % [o["kind"], o["s"], o.get("lanes", []), lane, player.is_on_floor(), Engine.get_frames_per_second()])
	stumble_t = 0.9
	player.shake(1.0)
	player.flail(0.7)
	# Her tökezlemede dönüp bakar: kadırga ne kadar yaklaştı (sıradaki engel dibindeyse bakmaz)
	if not Stage.fast() and _sonraki_engel(float(o["s"])) > 6.0:
		_glance(0.3)
	var lines := ["D2_T_STUMBLE_1", "D2_T_STUMBLE_2", "D2_T_STUMBLE_3"]
	var line: String = lines[_stumble_i % lines.size()]
	_stumble_i += 1
	# Garanti uyarısı sürerken üstüne konuşulmaz
	if _now() < _priority_until:
		return
	# Önce asker bağırır (halat, kütük, yol kesen asker), Tolga'nın repliği onun bitişine bağlanır
	var shout: String = {"rope": "D2_S_ROPE", "log": "D2_S_LOG", "block": "D2_S_BLOCK"}.get(o["kind"], "")
	if shout != "" and _stumble_i <= 2:
		hud.bark("SPK_SOLDIER", shout, 1.4)
		_stumble_line(_voice_len(shout, 1.2) + 0.1, line)
	else:
		hud.bark("SPK_TOLGA", line, 2.2)


func _sonraki_engel(s: float) -> float:
	var en := Slipway.LENGTH - s
	for o in level.obstacles:
		if float(o["s"]) > s + 0.1:
			en = minf(en, float(o["s"]) - s)
	return en


## Tökezleme sözü askerin bağırışından sonra gelir; o arada garanti uyarısı başladıysa hiç söylenmez, bir sonraki
## tökezlemeye kalır (eskiden sıraya girip 5,7 sn sonra çalıyor, "Garanti bitti"yi ve "Yokuş bitiyor"u da itiyordu).
func _stumble_line(delay: float, line: String) -> void:
	await _wait(delay)
	if phase != "run" or _now() < _priority_until:
		_stumble_i = maxi(0, _stumble_i - 1)
		return
	hud.bark("SPK_TOLGA", line, 2.2)


var _kac_kez := 0          # kadırgaya kaç kez yakalandı


func _caught(s: float) -> void:
	_kac_kez += 1
	if GameState.autotest:
		print("YAKALANDI s=%.1f" % s)
	phase = "caught"
	hits += 1
	player.frozen = true
	hud.set_qte("")
	if _edge_said:
		# "Yokuş bitiyor... Yokuş bitti!" siyah ekranda sürmesin, yeniden denemede kenarda bir daha söylensin
		_edge_said = false
		hud.cut_voice()
	await hud.fade_to(1.0, 0.3)
	await hud.card([[tr(GameState.line_variant("UI_CAUGHT_SHIP")), 24, Color(1, 1, 1, 0.9)]], 2.4)
	hud.clear_card()
	var cp: float = CHECKPOINTS[0]
	for c in CHECKPOINTS:
		if c <= s:
			cp = c
	player.global_position = level.s_to_world(cp, 0.0, 0.4)
	player.velocity = Vector3.ZERO
	player.face(level.s_to_world(cp + 30.0, 0.0, -2.0))
	ship_s = cp - START_GAP - BOW
	level.set_ship_s(ship_s)
	level.reset_obstacles_after(cp)
	lane = 1
	stumble_t = 0.0
	await hud.fade_to(0.0, 0.5)
	player.frozen = false
	phase = "run"


func _red_button(delta: float) -> void:
	var pressed := Input.is_action_pressed("red_button")
	if GameState.autotest and GameState.autotest_variant == "red" and level.world_to_s(player.global_position) > 30.0:
		pressed = true
	if not warranty:
		# Garanti sonrası basış: sinyal Hikmet'e bir kez gider (Bölüm 4 ile aynı bayrak; §2.2 "en fazla bir kez")
		if pressed and not _after_warranty_said:
			_after_warranty_said = true
			player.press_red(1.0)
			get_tree().create_timer(0.3, false).timeout.connect(func(): player.press_red(0.0))
			if GameState.flags.get("red_after_warranty", false):
				hud.bark("SPK_HIKMET", "D4_H_RED_AGAIN", 3.0)
			else:
				GameState.flags["red_after_warranty"] = true
				GameState.telsiz_bag = mini(5, GameState.telsiz_bag + 1)
				hud.set_signal(GameState.telsiz_bag)
				hud.bark("SPK_HIKMET", "D4_H_RED", 3.5)
		return
	if pressed:
		red_hold += delta
	else:
		red_hold = maxf(0.0, red_hold - delta * 2.0)
	hud.set_red_progress(red_hold / RED_HOLD_SECONDS)
	player.press_red(red_hold / RED_HOLD_SECONDS)
	if red_hold >= RED_HOLD_SECONDS:
		red_hold = 0.0
		_early_end()


func _early_end() -> void:
	phase = "done"
	level.yol_kapat(false)
	hud.show_controls(false)
	player.frozen = true
	hud.set_red_progress(0.0)
	hud.set_qte("")
	hud.set_chase("", 0.0)
	hud.set_objective("")
	await hud.fade_to(1.0, 0.3, Color.WHITE)
	await _wait(0.6)
	await hud.fade_to(1.0, 0.4)
	await _h("D2_H_24")
	_outcome = "2.5"
	GameState.set_last_final("red_button")
	await hud.card([[tr("UI_EARLY_END"), 26, Color(1, 1, 1, 0.9)]], 3.0)
	hud.clear_card()
	await _end_chapter()


# ================================================================ Haliç

func _swim() -> void:
	level.chase_gap = 99.0
	level.yol_kapat(false)
	_boat_on = true
	player.frozen = true
	player.move_mode = "walk"
	player.gravity_on = false
	player.velocity = Vector3.ZERO
	hud.set_chase("", 0.0)
	hud.set_qte("")
	hud.set_objective("")
	hud.set_red_progress(0.0)
	await _plunge()
	_place_watchers()
	# Yokuşta hiç tökezlemeyen suya görülmeden girer: okçular yalnız suyu tarar (_tara_adim)
	_gorundu = hits > 0
	_tara_on = not _gorundu
	_tara_t = 0.0
	if Stage.fast():
		await _t("D2_T_08")
		await _h("D2_H_09")
	else:
		# Sözler akarken oyuncu serbesttir: bakar, olduğu yerde yüzer (seçim gelene dek 7 m'den uzaklaşmaz)
		_dinle = true
		player.move_mode = "walk"
		player.speed_mult = SWIM_SPEED
		player.frozen = false
		await hud.soz_akisi([["SPK_TOLGA", "D2_T_08"], ["SPK_HIKMET", "D2_H_09", _show_ways]])
		player.frozen = true
		player.speed_mult = 1.0
		_dinle = false
	hud.set_objective(tr("UI_OBJ_SWIM"))
	var pick := 1 if GameState.autotest_variant in ["chain", "chainfail", "swimchain"] else 0
	var c := await hud.choose(["UI_CHOICE_SHORE", "UI_CHOICE_CHAIN"], 8.0, pick)
	_ways_on = false      # yol seçildi: zincire dönüş artık başlamaz (seçilen yola dönüşe ekleniyordu)
	hud.set_objective("")
	if c == -1:
		await _t("D2_T_CURRENT")
		c = 0
	if c == 0:
		await _to_shore()
	else:
		await _to_chain()


var _dinle := false         # suda sözleri dinlerken: serbest ama düşüş yerinin çevresinde


func _dinle_adim(delta: float) -> void:
	var c := _water(level.swim_start())
	var d := player.global_position - c
	d.y = 0.0
	d = d.limit_length(7.0)
	d.z = minf(d.z, 2.5)      # kızağın ucundaki pruvanın altına girmesin
	player.global_position = Vector3(c.x + d.x, move_toward(player.global_position.y, c.y, delta * 5.0), c.z + d.z)


var _ways_on := false       # başını çevirme sürüyor; seçim yapılınca biter

## Hikmet anlatırken Tolga başını çevirir: önce kıyıdaki ateş ve askerler, sonra zincirin yönü. Zincir solda, devriye
## kayığı önünde kalan bu bakışla seçim gelir (eskiden bakış karşıdaki şehirde kalıyor, ikisi de kadraja girmiyordu).
func _show_ways() -> void:
	if Stage.fast():
		return
	_ways_on = true
	var ln := _voice_len("D2_H_09", 5.0)
	_turn_to(_watch_fire.global_position if _watch_fire else _shore_landing(), 0.9, 0.05, true)
	await _wait(ln * 0.42)
	if not _ways_on:
		return      # replik ve seçim hızla geçildi: oyuncu seçtiği yola dönüyor ya da yüzüyor
	var away := level.world_chain() - player.global_position
	away.y = 0.0
	_turn_to(player.global_position + away.rotated(Vector3.UP, -0.33), 1.15, 0.05, true)


var _turn_no := 0

## Bakışı secs saniyede noktaya çevirir. Dönüş eklemelidir (_glance gibi): farenin o sıradaki bakışıyla çekişmez.
## Yeni dönüş süren dönüşü bırakır: ikisi üst üste binince yüzme, hedeften 136 dereceye kadar sapmış bakışla başlıyordu.
## egim: verilirse baş bu eğime de gelir (radyan). serbest: oyuncu serbestken de döner.
func _turn_to(p: Vector3, secs: float, egim := INF, serbest := false) -> void:
	_turn_no += 1
	var no := _turn_no
	var to := p - player.global_position
	var turn := wrapf(atan2(-to.x, -to.z) - player.rotation.y, -PI, PI)
	var kalk := 0.0 if egim == INF else egim - player.camera.rotation.x
	var last := {"e": 0.0}
	var tw := create_tween()
	tw.tween_method(func(e: float) -> void:
		if is_instance_valid(player) and (player.frozen or serbest) and no == _turn_no:
			player.rotation.y += (e - float(last["e"])) * turn
			player.camera.rotation.x += (e - float(last["e"])) * kalk
		last["e"] = e, 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


## Devriye kayığı: yüzme boyunca açıkta, kıyıya paralel ağır ağır gidip gelir (kürek çekiyor ama yerinde duruyordu).
## Noktalar kızağın ucuna göre. Zincir yolundaki geçişte yolu _swim_free verir.
const BOAT_START := Vector3(14, 0, -26)
const BOAT_ROUTE := [Vector3(-10, 0, -37), Vector3(-42, 0, -40)]
const BOAT_SPEED := 1.5
var _boat_on := false
var _boat_i := 0


func _boat_point(p: Vector3) -> Vector3:
	var e := level.end_point()
	return Vector3(e.x + p.x, level.water_y, e.z + p.z)


func _boat_place() -> void:
	level.boat.global_position = _boat_point(BOAT_START)
	level.boat.look_at(_boat_point(BOAT_ROUTE[0]), Vector3.UP)


func _boat_tick(delta: float) -> void:
	if not _boat_on or level.boat == null:
		return
	var b := level.boat
	var to: Vector3 = _boat_point(BOAT_ROUTE[_boat_i]) - b.global_position
	to.y = 0.0
	if to.length() < 5.0:
		_boat_i = (_boat_i + 1) % BOAT_ROUTE.size()
		return
	b.rotation.y = rotate_toward(b.rotation.y, atan2(-to.x, -to.z), delta * 0.4)
	b.global_position += -b.global_basis.z * BOAT_SPEED * delta
	_boat_push()


## Kayık oyuncunun içinden geçmesin (kamera gövdeye girip kayık "kayboluyordu"): suyun üstündeyken gövdenin (5.6 m boy,
## küreklerle 3 m en) yanına iter.
func _boat_push() -> void:
	if not player.floating or player.frozen or _dive_t > 0.0:
		return
	var local := level.boat.global_transform.affine_inverse() * player.global_position
	if absf(local.z) < 3.2 and absf(local.x) < 1.7:
		local.x = 1.7 * (1.0 if local.x >= 0.0 else -1.0)
		var out := level.boat.global_transform * local
		player.global_position = Vector3(out.x, player.global_position.y, out.z)


## Geçişin yolu: kayık bulunduğu yerden (gözden kaybolup başka yerde belirmez) yüzenin önündeki noktaya gelir, önünden
## dik geçip geldiği tarafın karşısına açılır, sonra kıyıyla demirli kadırgaların arasından uzaklaşır (düz devam edince karaya çıkıyordu).
## Eskiden noktadan sonra yüzenin üstüne kıvrılıyordu: uyarıyı duyup duran oyuncuya da çarpıyordu. go: yüzenin yönü
func _boat_path(go: Vector3, ahead: Vector3) -> Curve3D:
	var from := level.boat.global_position
	from.y = level.water_y
	var d := from.distance_to(ahead)
	var end_z := level.end_point().z
	var out := Vector3(-go.z, 0.0, go.x)
	if (from - ahead).dot(out) > 0.0:
		out = -out
	var bend := 8.0 if out.z <= 0.0 else clampf((end_z - 6.0 - ahead.z) / maxf(out.z, 0.2), 2.0, 8.0)
	var away := -1.0 if out.x + go.x * 0.8 < 0.0 else 1.0
	var c := Curve3D.new()
	c.bake_interval = 0.4
	c.add_point(from, Vector3.ZERO, -level.boat.global_basis.z * minf(6.0, d * 0.3))
	c.add_point(ahead, -out * minf(20.0, d * 0.75), out * bend)
	c.add_point(Vector3(ahead.x + away * 60.0, level.water_y, clampf(ahead.z + out.z * bend * 0.7, end_z - 32.0, end_z - 13.0)), Vector3(-away * 30.0, 0.0, 0.0))
	return c


## Geçiş: yol ve yüzenin önündeki noktaya kadar uzunluğu. Nokta yüzenin 7 m önünde; 26 m'den uzaktan gelen kayık 3,5
## sn'de yetişemez, nokta yüzenin o sürede varacağı yere kayar.
func _boat_cross(pos: Vector3, goal: Vector3) -> Dictionary:
	var at := Vector3(pos.x, level.water_y, pos.z)
	var go := Vector3(goal.x - pos.x, 0.0, goal.z - pos.z).normalized()
	var ahead := at + go * 7.0
	var path := _boat_path(go, ahead)
	var ln := path.get_closest_offset(ahead)
	if ln > 26.0:
		ahead = at + go * minf(7.0 + (ln - 26.0) * 0.22, 12.0)
		path = _boat_path(go, ahead)
		ln = path.get_closest_offset(ahead)
	return {"path": path, "len": ln}


## Devriyenin dibinde yüzene uyarıyla aynı anda çarpmasın: yol yüzenin üstünden geçiyorsa kayık açılana dek beklenir.
func _boat_clear(pos: Vector3, goal: Vector3) -> bool:
	var at := Vector3(pos.x, level.water_y, pos.z)
	return (_boat_cross(pos, goal)["path"] as Curve3D).get_closest_point(at).distance_to(at) > 5.5


## Kızağın ucundan Haliç'e: fırlayış, havada süzülme, suya çarpma, sualtı, yüzeye çıkış.
## Kesme yok: kamera baştan sona oyuncunun gözünde kalır.
func _plunge() -> void:
	hud.show_controls(false)
	# İki el boş: kumanda fırlayışta cebe girer (düşerken, sualtında, yüzerken elde duruyordu); karaya çıkınca geri
	_stow(true)
	var p0 := player.global_position
	var fwd := level.down_dir()
	fwd.y = 0.0
	fwd = fwd.normalized()
	var land := level.swim_start()
	var surf := Vector3(land.x, level.water_y - Player.EYE, land.z)
	var under := surf + Vector3(0, -1.5, 0) + fwd * 1.2
	var peak := p0.lerp(surf, 0.35) + Vector3(0, 2.2, 0)
	# Çığlık kalkışta başlar, suya çarpınca yarıda kesilir; kollar havada savrulur
	hud.bark("SPK_TOLGA", "D2_T_FALL_SCREAM", 3.0, true)
	player.flail(1.4)
	player.dusus_hissi(1.25)      # ortak düşüş hissi: rüzgâr, hafif sarsıntı (çığlık yukarıda)
	# Kadırga da kızağın ucuna kadar gelir, burnu suyun üstünde durur
	var ship_tw := create_tween()
	ship_tw.tween_method(func(v: float):
		ship_s = v
		level.set_ship_s(v), ship_s, Slipway.LENGTH - BOW + 1.5, 4.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	ship_tw.tween_callback(level.stop_haul)
	# Havada: yay çizerek düşer, kamera suya bakar
	var pitch0 := player.camera.rotation.x
	var air := create_tween()
	air.tween_method(func(t: float):
		var a := p0.lerp(peak, t)
		var b := peak.lerp(surf, t)
		player.global_position = a.lerp(b, t)
		player.camera.rotation.x = lerpf(pitch0, -0.8, smoothstep(0.1, 0.9, t)), 0.0, 1.0, 1.25).set_trans(Tween.TRANS_LINEAR)
	await air.finished
	# Şap! Çığlık suyla kesilir
	_dive_uw = true
	hud.cut_voice()
	Audio.sfx("splash", -1.0, 0.85)
	level.splash(surf + fwd * 1.8, true)      # çarpış sütunu gözün dibinde değil, biraz önde (iri damlalar kameraya yapışıyordu)
	# Çarpışın halkaları: biri hızla, biri yavaşça açılır (köpük suyun yüzünde bir süre kalır)
	level.ripple(surf + fwd * 0.5, 0.4, 2.6, 1.1, 0.55)
	level.ripple(surf + fwd * 0.5, 0.3, 3.8, 1.9, 0.35)
	player.shake(0.8)
	var down := create_tween()
	down.tween_property(player, "global_position", under, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	down.parallel().tween_property(player.camera, "rotation:x", -0.2, 0.45)
	await down.finished
	level.bubbles(under + Vector3(0, Player.EYE, 0) + fwd * 0.6, 1.0)
	# Suyun altında dönüp yüzeye kızağa bakarak çıkar: kovalayan kadırganın pruvası kızağın ucunda, tepesinde durur
	# (bakış şehre dönüyordu; bölümün gemisi koşudan sonra hiç görünmüyordu)
	var look := level.end_point() + Vector3(0, 3.4, 1.5)
	var to := look - surf
	var yaw := atan2(-to.x, -to.z)
	var yaw0 := player.rotation.y
	var don := create_tween()
	don.tween_method(func(t: float) -> void: player.rotation.y = lerp_angle(yaw0, yaw, t), 0.0, 1.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _wait(0.7)
	var up := create_tween()
	up.tween_property(player, "global_position", surf + Vector3(0, -0.1, 0), 0.7).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	up.parallel().tween_property(player.camera, "rotation:x", atan2(look.y - level.water_y, Vector2(to.x, to.z).length()), 0.9)
	await up.finished
	_dive_uw = false
	level.splash(surf - fwd * 0.9)
	level.ripple(surf, 0.4, 2.6, 1.8, 0.55)
	Audio.sfx("splash", -10.0, 1.3)
	var rise := create_tween()
	rise.tween_property(player, "global_position", _water(land), 0.3).set_ease(Tween.EASE_OUT)
	await rise.finished
	player.floating = true
	player.face(look)
	# Başı sudan çıktı: saçından gözünün önüne su damlar
	level.drips(player, 2.5, player.camera)


func _water(p: Vector3) -> Vector3:
	return Vector3(p.x, level.water_y - Player.EYE + 0.25, p.z)


func _swim_to(target: Vector3, seconds: float) -> void:
	player.face(Vector3(target.x, level.water_y + 1.0, target.z))
	if GameState.autotest:
		player.global_position = target
		await get_tree().process_frame
		return
	var tw := create_tween()
	tw.tween_property(player, "global_position", target, seconds).set_trans(Tween.TRANS_SINE)
	await tw.finished


func _to_shore() -> void:
	GameState.flags["ch2_route"] = "shore"
	var landing := _shore_landing()
	var goal := _water(_shore_water(landing))
	if _scripted_swim():
		await _swim_to(goal, 3.0)
	else:
		await _swim_free(goal, "shore")
		await _wade(landing)
	player.floating = false
	await hud.fade_to(1.0, 0.35)
	_land_on_shore()
	player.face(_shore_look(landing))
	if not _gorundu:
		_outcome = "2.2"
		GameState.flags["ch2_sneaked"] = true
		# Hasan ile Hüseyin ilerde kendi aralarında konuşur (yüzerken de oradaydılar); Tolga'yı görmezler
		_hide_out(landing)
		await _wait(0.5)      # çömelme kararmada biter
		await hud.fade_to(0.0, 0.45)
		await _say("SPK_HASAN", "D2_HA_11")
		await _say("SPK_HUSEYIN", "D2_HU_12")
		await _say("SPK_HASAN", "D2_HA_13")
		await _t("D2_T_10")
		player.sit_view(false)
	else:
		_outcome = "2.1"
		# Yakalayanlar kameranın önünde, yüzleri görünür: kıyıya çıkan oyuncunun 2-3 m önünde
		player.look_lock = true       # askerler yerleşene dek (en çok ~3 sn) bakış sabit; sonra _seize_release_lock
		_lock_t0 = Time.get_ticks_msec()
		var guards := _shore_guards(landing, _cam_look(landing))
		_gozcu_cekil(landing, guards)
		await hud.fade_to(0.0, 0.45)
		_seize(guards, landing)
		await _say("SPK_SOLDIER", "D2_S_14" if GameState.flags.get("fez", true) else "D2_S_14_NOFEZ")
		await _t("D2_T_15")
		await _seize_done(guards)
		_grab_arms(guards, 4.0)
		player.shake(0.15)
		await _say("SPK_SOLDIER", "D2_S_16")
		await Handover.wait(self, 0.05 if Stage.fast() else 0.6)
		await _budget()
		_seize_report()
		player.free_hold = Vector3.INF
		player.look_lock = false
		for g in guards:
			g.queue_free()


## Kıyıya varınca ekran sudayken kararmaz: Tolga'nın ayağı kuma değer, sudan doğrulup kumsala doğru yürür.
func _wade(landing: Vector3) -> void:
	if Stage.fast():
		return
	var a := player.global_position
	var yol := _cikis_yolu(a, landing)
	var kiyi := _shore_look(landing)
	player.pinned = true
	player.look_lock = true
	var i := 0
	while i < yol.size() and is_instance_valid(player):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		var q := player.global_position
		var to := Vector3(yol[i].x - q.x, 0.0, yol[i].z - q.z)
		var kalan := to.length()
		# Baş yürünen yöne döner, son adımlarda kıyıya bakar (yan yan kayıyordu)
		var bak := to
		if i == yol.size() - 1 and kalan < 2.0:
			bak = Vector3(kiyi.x - q.x, 0.0, kiyi.z - q.z)
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-bak.x, -bak.z), 1.0 - exp(-dt * 3.0))
		player.camera.rotation.x = lerpf(player.camera.rotation.x, -0.08, 1.0 - exp(-dt * 3.0))
		var adim := (1.5 if player.floating else 2.0) * dt
		if kalan <= adim + 0.05:
			i += 1
			continue
		q += to / kalan * adim
		var y := maxf(a.y, _ground_y(q.x, q.z) + 0.03)
		if player.floating and y > a.y + 0.12:
			player.floating = false
			Audio.sfx("splash", -14.0, 0.95)
			level.ripple(Vector3(q.x, 0, q.z), 0.4, 2.2, 1.5, 0.5)
		player.global_position = Vector3(q.x, move_toward(player.global_position.y, y, dt * 2.5), q.z)
	player.look_lock = false
	player.pinned = false


## Sudan çıkış yolu: eşyanın (çardak, sedir, ağ, çekili kayık) içinden geçmeyen düz ya da tek dirsekli çizgi.
func _cikis_yolu(a: Vector3, b: Vector3) -> Array[Vector3]:
	if _hat_bos(a, b):
		return [b]
	var yon := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
	var yan := Vector3(-yon.z, 0.0, yon.x)
	for u: float in [2.0, -2.0, 3.0, -3.0, 4.5, -4.5, 6.0, -6.0, 7.5, -7.5]:
		for t: float in [0.6, 0.35, 0.8]:
			var v := a.lerp(b, t) + yan * u
			if _hat_bos(a, v) and _hat_bos(v, b):
				return [v, b]
	return [b]


## a'dan b'ye yürüyen birinin gövdesi bir şeye değer mi (görünen küçük eşya ve katılar; kişiler ve arazi sayılmaz)
func _hat_bos(a: Vector3, b: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var sq := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.38
	sq.shape = ball
	sq.exclude = [player.get_rid()]
	var n := maxi(1, int(ceilf(Vector2(b.x - a.x, b.z - a.z).length() / 0.4)))
	var esya := _yakin_esya((a + b) * 0.5, Vector2(b.x - a.x, b.z - a.z).length() * 0.5 + 2.0)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var y := maxf(_ground_y(p.x, p.z), level.water_y - 0.9)
		var kutu := AABB(Vector3(p.x - 0.36, y + 0.3, p.z - 0.36), Vector3(0.72, 1.5, 0.72))
		for k: AABB in esya:
			if k.intersects(kutu):
				return false
		sq.transform = Transform3D(Basis(), Vector3(p.x, y + 1.0, p.z))
		for h: Dictionary in space.intersect_shape(sq, 8):
			if h["collider"] is Node3D and not hud._is_person_part(h["collider"]):
				return false
	return true


func _yakin_esya(orta: Vector3, r: float) -> Array[AABB]:
	var out: Array[AABB] = []
	for n: GeometryInstance3D in _kiyi_esyasi():
		if not is_instance_valid(n) or not n.is_visible_in_tree() or n is MultiMeshInstance3D:
			continue
		var b := n.global_transform * n.get_aabb()
		if b.size.x > 25.0 or b.size.z > 25.0:
			continue
		if b.grow(r).has_point(Vector3(orta.x, b.get_center().y, orta.z)):
			out.append(b)
	return out


## Kıyıda yer seçerken bakılan görünür parçalar. Gezen kişiler, kuşlar ve kayık sayılmaz: çıkış yeri her koşuda aynı olsun
## (geçen bir asker yüzünden çardağın altı seçiliyordu).
func _kiyi_esyasi() -> Array:
	if _shore_props.is_empty():
		for n in level.find_children("*", "GeometryInstance3D", true, false):
			var u: Node = n
			while u != null and u != level and not (u is Soldier or u is Person or u == level.boat or u == level.ship):
				u = u.get_parent()
			if u == level or u == null:
				_shore_props.append(n)
	return _shore_props.filter(func(n) -> bool: return is_instance_valid(n))


## Kıyıda konuşan Hasan ile Hüseyin yakalama sırasında silinmez: kenara çekilip dönüp bakarlar (askerlerin yolunu ve
## kadrajı kapatmadan). Yer bulunamazsa görünmezler.
func _gozcu_cekil(landing: Vector3, guards: Array[Node3D]) -> void:
	var fwd := _cam_fwd(landing)
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	var dolu: Array[Vector3] = []
	for g in guards:
		dolu.append(g.global_position)
	if _watch_fire:
		dolu.append(_watch_fire.global_position)
	for w in _watchers():
		var kondu := false
		for o: Vector2 in [Vector2(5.4, 2.5), Vector2(5.4, -2.5), Vector2(6.6, 2.7), Vector2(6.6, -2.7), Vector2(4.6, 2.9), Vector2(4.6, -2.9), Vector2(8.0, 2.2), Vector2(8.0, -2.2)]:
			var p := landing + fwd * o.x + side * o.y
			p.y = _ground_y(p.x, p.z)
			if absf(p.y - landing.y) > 1.2 or p.y < level.water_y + 0.1 or not _hat_bos(p, p):
				continue
			var yakin := false
			for d in dolu:
				if Vector2(d.x - p.x, d.z - p.z).length() < 1.2:
					yakin = true
			if yakin:
				continue
			w.global_position = p
			w.look_target = player
			w.face_toward(landing)
			dolu.append(p)
			kondu = true
			break
		w.visible = kondu


## Gizlice çıkış (2.2): Tolga kıyıdaki fıçıların ardına çömelir; okçular onu yitirmiş, uzakta suyu arar. Eskiden az önce
## ok atanlar 9 m ötede yayı gerili ona bakarken ayakta "Kimse görmedi" diyordu.
func _hide_out(landing: Vector3) -> void:
	var fwd := _shore_look(landing) - landing
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	player.sit_view(true)
	player.camera.rotation.x = deg_to_rad(-2.0)
	level._shore_barrel(landing + fwd * 1.35 - side * 0.62, false, 20.0)
	level._shore_barrel(landing + fwd * 1.5 + side * 0.2, false, 75.0)
	level._shore_barrel(landing + fwd * 2.2 + side * 1.35, true, 100.0)
	var w := _watchers()
	if w.size() >= 2:
		w[0].face_toward(w[1].global_position)
		w[1].face_toward(w[0].global_position)
	_archers_lose(landing, fwd)


## Okçular yüzeni yitirir: gerili yay iner, kıyının iki ucuna dağılıp suyu tararlar (sırtları çıkış yerine dönük).
func _archers_lose(landing: Vector3, fwd: Vector3) -> void:
	var far := [-21.0, -24.0, 12.5, 15.5]
	for i in _archers.size():
		var a: Dictionary = _archers[i]
		var sol: Soldier = a["sol"]
		if not is_instance_valid(sol):
			continue
		_archer_lock(a, false)
		a["state"] = "lost"
		var p := _archer_spot(landing, fwd, far[int(a["k"])])
		if p != Vector3.INF:
			sol.global_position = p
		var away := signf((sol.global_position - landing).dot(fwd))
		a["yaw"] = atan2(fwd.x * away * 0.8, fwd.z * away * 0.8 - 0.75)
		sol.global_rotation = Vector3(0, a["yaw"], 0)
		a["t"] = randf() * TAU


## Kıyıya çıkış: oyuncu kuru zemine oturur ve yer çekimi açılır (suda kapalı kalmıştı). Sudan çıkan ıslaktır:
## giysisinden ve saçından su damlar, ayağının altında su birikir, sudan buraya ıslak ayak izleri uzanır (eskiden
## kararmadan kupkuru çıkıyordu).
func _land_on_shore() -> Vector3:
	var landing := _shore_landing()
	player.global_position = landing
	player.gravity_on = true
	_stow(false)
	level.drips(player, 9.0, player.camera)
	level.wet_spot(Vector3(landing.x, _ground_y(landing.x, landing.z), landing.z), Vector2(1.1, 0.8), randf() * TAU, 40.0)
	var from := _shore_water(landing)
	var dir := Vector3(landing.x - from.x, 0.0, landing.z - from.z)
	if dir.length() > 0.5:
		var n := dir.normalized()
		var lat := Vector3(-n.z, 0.0, n.x)
		var yaw := atan2(n.x, n.z)
		# Islak ayak izleri: çıplak ayak biçimi (topuk, taban, parmaklar), sol-sağ sırayla, adım 0,58 m, yürüyüş yönünde,
		# zemine yatık; sudan çıkış çizgisinden çıkış yerine, sonra kururlar
		var k := 0
		var ln := Vector3(landing.x - from.x, 0, landing.z - from.z).length()
		var d := 0.3
		while d < ln - 0.2:
			var q := from + n * d + lat * (0.1 if k % 2 == 0 else -0.1)
			var gy := _ground_y(q.x, q.z)
			if gy > level.water_y + 0.05:
				var nr := Vector3(_ground_y(q.x - 0.25, q.z) - _ground_y(q.x + 0.25, q.z), 0.5, _ground_y(q.x, q.z - 0.25) - _ground_y(q.x, q.z + 0.25)).normalized()
				level.wet_foot(Vector3(q.x, gy, q.z), yaw + (0.08 if k % 2 == 0 else -0.08), k % 2 == 0, 45.0, nr)
			k += 1
			d += 0.58
	return landing


var _landing := Vector3.INF

## Kıyıda çıkılacak yer (bir kez seçilir). Kızağın ucunun yanındaki kıyı dik ve tezgâhlarla dolu: suyun hemen
## üstündeki, düz, üstü ve önü boş ilk yer seçilir (eskiden su altındaki kuma, sonra yamaca ve tezgâh altına iniliyordu).
func _shore_landing() -> Vector3:
	if _landing != Vector3.INF:
		return _landing
	var sp := level.shore_point()
	var first := Vector3.INF
	for dx: float in [1.5, -1.5, 4.5, 7.5, 10.5, 13.5, 16.5, 19.5, -27.0, -30.0, -24.0, -33.0, -21.0, -36.0]:
		var p := Vector3(sp.x + dx, 0.0, sp.z + 3.2)
		if absf(p.x - level.end_point().x - 33.0) < 4.5:
			continue      # kıyı karakolunun içi: çardağın, sedirin ve ağın arasından çıkılıyordu
		for i in 60:
			if _ground_y_path(p.x, p.z) > level.water_y + 0.25:
				break
			p.z += 0.5
		p.z += 1.0
		p.y = _ground_y_path(p.x, p.z) + 0.05
		if first == Vector3.INF:
			first = p
		if _spot_clear(p):
			_landing = p
			break
	if _landing == Vector3.INF:
		_landing = first
	if GameState.autotest:
		print("SHORE landing=%s fallback=%s" % [_landing, _landing == first and not _spot_clear(first)])
	return _landing


## Çıkış yerinin önündeki su (yüzme hedefi): kıyıdan suya doğru (-z) yeterince derin ilk nokta.
func _shore_water(landing: Vector3) -> Vector3:
	var p := landing
	for i in 40:
		if _ground_y_path(p.x, p.z) < level.water_y - 0.6:
			break
		p.z -= 0.5
	return p + Vector3(0, 0, -1.5)


## Kıyıdaki Hasan ile Hüseyin (Slipway'in kıyı askerleri): çıkış yerinin 4-5 m önünde, birbirlerine dönük konuşur.
## Yüzerken de orada görünürler.
func _place_watchers() -> void:
	var landing := _shore_landing()
	var fwd := _shore_look(landing) - landing
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	var pos: Array[Vector3] = []
	# Kıyı boyunca çapraz (aynı yükseklik çizgisine yakın): tam yan yana dururlarsa yamaçta biri ötekinin metrelerce altında kalıyordu
	for o: Vector2 in [Vector2(4.0, -0.45), Vector2(4.9, 0.85)]:
		var p := landing + fwd * o.x + side * o.y
		pos.append(Vector3(p.x, _ground_y(p.x, p.z), p.z))
	var w := _watchers()
	for i in mini(2, w.size()):
		w[i].global_position = pos[i]
		w[i].face_toward(pos[1 - i])
	# Konuşurken de birbirlerine bakarlar (HUD konuşanı oyuncuya çeviriyordu: "kimse görmedi" derken Tolga'ya bakıyorlardı)
	if w.size() >= 2:
		w[0].look_target = w[1]
		w[1].look_target = w[0]
		# Hüseyin'in karıştırdığı küçük ateş: taş halka, kütükler, alev ve ince duman (Hasan suyu gözlerken)
		if _watch_fire == null:
			var f: Vector3 = pos[1] + (pos[0] - pos[1]).normalized().rotated(Vector3.UP, 1.2) * 0.75
			f.y = _ground_y(f.x, f.z)
			_watch_fire = Node3D.new()
			level.add_child(_watch_fire)
			_watch_fire.global_position = f
			if load("res://scripts/level/mutfak.gd").acik():      # köz, taş halkası, öbek alev (altı küre, üç çapraz çubuk ve düz alev levhasıydı)
				load("res://scripts/level/mutfak.gd").yer_ocagi(_watch_fire, 0.27, 21)
			else:
				for a in 6:
					var ang := TAU * a / 6.0
					Props.ball(_watch_fire, 0.09, Vector3(cos(ang) * 0.28, 0.04, sin(ang) * 0.28), Color("7a766c"), Vector3(1, 0.7, 1), 6)
				for a in 3:
					Props.cyl(_watch_fire, 0.04, 0.5, Vector3(0, 0.08, 0), Color("4a3422"), Vector3(80, a * 60.0, 0), 6)
				Props.bake_static(_watch_fire, _watch_fire.get_children())
				Flame.add(_watch_fire, Vector3(0, 0.12, 0), 0.28, 0.42)
			Vfx.smoke_wisp(_watch_fire, f + Vector3(0, 0.55, 0), 2.6)
			# Elinde ateşi karıştırdığı değnek (her karede elden közün içine)
			_watch_stick = Node3D.new()
			level.add_child(_watch_stick)
			Props.cyl(_watch_stick, 0.018, 0.95, Vector3(0, 0, 0), Color("5a3e26"), Vector3.ZERO, 5)
			EsyaModel.k38_el(_watch_stick, "degnek", Transform3D(Basis.from_scale(Vector3(0.85, 0.63, 0.85)), Vector3.ZERO))
			_watch_stick.visible = false
	_place_archers(landing, fwd)
	# Kameranın ve karakterlerin durduğu yerlerden 1,3 m içinde ot/çalı kalmaz (tur 3: kameranın dibinde dev yaprak)
	if not _cleared:
		_cleared = true
		var pts: Array = [landing]
		var wat := _shore_water(landing)
		for i in 12:
			pts.append(wat.lerp(landing, i / 11.0))
		for i in 8:
			pts.append(landing + fwd * (0.8 * i))
		pts.append_array(pos)
		for a: Dictionary in _archers:
			pts.append((a["sol"] as Node3D).global_position)
		if _watch_fire:
			pts.append(_watch_fire.global_position)
		var n := level.clear_detail_near(pts, 1.3)
		if GameState.autotest:
			print("SHORE cleared %d grass" % n)


## Kıyıdaki okçular: kıyı yolunda suya düşen oklar bunların yayından çıkar. Çıkış yerinin iki yanında, yüzerken bakılan
## kıyıda, suyun kenarında dururlar. Atış: sadaktan ok çeker, oku kirişe takar, yay dik, sol kol hedefe uzanır, sağ el
## kirişi çenesine çeker (kiriş V olur), bırakınca ok elden kavisle uçar. Atış aralarında da sadağa uzanırlar.
## Eskiden yay yatay duruyor, ok yayın yanında asılı kalıyor, çeken el kirişe gitmiyordu.
var _archers: Array = []      # [{sol, bow, bow_xf, string, nock, ropes, state, t, at, dur, fetch}]


func _place_archers(landing: Vector3, fwd: Vector3) -> void:
	if not _archers.is_empty():
		return
	var coats := [Color("b3262d"), Color("3f7a3a"), Color("c98a3a"), Color("2f5fa8")]
	var k := 0
	var alongs := [-5.5, -8.5, 7.5, 10.5]
	for ai in alongs.size():
		var p := _archer_spot(landing, fwd, alongs[ai])
		if p == Vector3.INF:
			continue
		var sol := Soldier.new(coats[k % coats.size()], "stand", "azap" if k % 2 == 0 else "bork")
		sol.set_meta("no_talk", true)
		level.add_child(sol)
		sol.global_position = p
		sol.equip("bow")
		var el: Node3D = sol.rig.elbow_l if sol.rig else null
		var bow: Node3D = el.get_child(el.get_child_count() - 1) if el else null
		var string: Node3D = bow.get_child(bow.get_child_count() - 1) if bow else null
		# Sırtta sadak: deri kılıf, ağzından tüyler görünür
		var qv := Node3D.new()
		sol.add_child(qv)
		qv.position = Vector3(0.14, 1.12, -0.2)
		qv.rotation_degrees = Vector3(-14, 0, -18)
		Props.cyl(qv, 0.07, 0.62, Vector3.ZERO, Color("6a4428"), Vector3.ZERO, 7)
		for f in 4:
			Props.box(qv, Vector3(0.012, 0.12, 0.05), Vector3((f % 2) * 0.04 - 0.02, 0.36, (f / 2) * 0.04 - 0.02), Color("efe6cf"))
		# Kirişe yatırılan ok ve çekili kirişin iki kolu (çekişte görünür)
		var nock := MeshInstance3D.new()
		nock.mesh = Assault.arrow_mesh()
		nock.material_override = Crowd.material()
		level.add_child(nock)
		nock.visible = false
		var ropes: Array = []
		for r in 2:
			var rp := Stage.rope(level, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.008, Color("e8e0cc"))
			rp.visible = false
			ropes.append(rp)
		sol.face_toward(p + Vector3(0, 0, -10.0))
		_archers.append({"sol": sol, "bow": bow, "bow_xf": bow.transform if bow else Transform3D(), "string": string, "nock": nock,
			"ropes": ropes, "qv": qv, "k": ai, "state": "idle", "t": randf_range(1.0, 3.0), "at": Vector3.ZERO, "dur": 0.45, "fetch": 0.2})
		k += 1
	if GameState.autotest:
		var hs: Array = []
		for a: Dictionary in _archers:
			hs.append("%.1f" % ((a["sol"] as Node3D).global_position.y - level.water_y))
		print("ARCHERS n=%d above_water=%s" % [_archers.size(), hs])


## Okçunun yeri: kumsalda, suyun 0,8 m gerisinde, görünen kuma basarak (tur 3: eskiden çarpışma yüzeyi görünen yamacın
## altında kalıyordu, okçu yamaca gömülüp yalnız fesi görünüyordu); kumsal dar ya da doluysa kıyı boyunca kayar.
## along: çıkış yerinden kıyı boyunca uzaklık. Uygun yer yoksa Vector3.INF.
func _archer_spot(landing: Vector3, fwd: Vector3, along: float) -> Vector3:
	var space := get_world_3d().direct_space_state
	for shift: float in [0.0, 1.2, -1.2, 2.4, -2.4, 3.6, -3.6, 4.8, -4.8]:
		var b0 := landing + fwd * (along + shift)
		var p := Vector3(b0.x, 0.0, landing.z - 7.0)
		var wet := true
		for i in 50:
			if _ground_y(p.x, p.z) > level.water_y + 0.12:
				wet = false
				break
			p.z += 0.3
		if wet:
			continue
		p.z += 0.8
		p.y = _ground_y(p.x, p.z)
		var flat := true
		for o: Vector2 in [Vector2(0.45, 0), Vector2(-0.45, 0), Vector2(0, 0.45), Vector2(0, -0.45)]:
			if absf(_ground_y(p.x + o.x, p.z + o.y) - p.y) > 0.18:
				flat = false
		var sq := PhysicsShapeQueryParameters3D.new()
		var cap := SphereShape3D.new()
		cap.radius = 0.45
		sq.shape = cap
		sq.transform = Transform3D(Basis(), p + Vector3(0, 1.1, 0))
		sq.exclude = [player.get_rid()]
		if flat and space.intersect_shape(sq, 1).is_empty() and p.y - level.water_y < 0.9:
			return p
	return Vector3.INF


## Ok at: en uygun boştaki okçu hedefe döner, sadaktan ok çeker, kirişe takıp gerer, fire saniye sonra bırakır; ok kavis
## çizip hedefe dur saniyede varır. Okçu yoksa false (eski düşen ok).
func _archer_shoot(at: Vector3, fire: float, dur: float) -> bool:
	var best: Dictionary = {}
	var bd := INF
	for a: Dictionary in _archers:
		var sol: Soldier = a["sol"]
		if a["state"] not in ["idle", "touch", "aim"] or not is_instance_valid(sol) or not sol.is_visible_in_tree():
			continue
		var d := sol.global_position.distance_to(at)
		if d < bd and d < 60.0 and _archer_sees(sol, at):
			bd = d
			best = a
	if best.is_empty():
		return false
	var s: Soldier = best["sol"]
	s.face_toward(at)
	_archer_lock(best, true)
	# Gerip nişan alan okçu hemen bırakır (ok zaten kirişte); boştaki sadaktan çeker
	best["fetch"] = 0.0 if best["state"] == "aim" and float(best.get("drawn", 0.0)) > 0.0 else minf(0.22, fire * 0.35)
	best["state"] = "fetch"
	best["t"] = fire
	best["at"] = at
	best["dur"] = dur
	return true


## Okçunun gözünden suyun yüzündeki başa bakış: arada kütük yığını, tekne ya da yamaç varsa atmaz
func _archer_sees(sol: Node3D, at: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(sol.global_position + Vector3(0, 1.55, 0), Vector3(at.x, level.water_y + 0.25, at.z))
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit["position"] as Vector3).distance_to(q.to) < 1.5 or (hit["position"] as Vector3).distance_to(q.from) < 0.6


func _archer_lock(a: Dictionary, on: bool) -> void:
	var sol: Soldier = a["sol"]
	if sol.rig == null or bool(a.get("locked", false)) == on:
		return
	a["locked"] = on
	if on:
		sol.rig.lock += 1
	else:
		sol.rig.lock = maxi(0, sol.rig.lock - 1)
		# Kollar ve yay kendi duruşuna döner (IK'nin yazdığı dönüşler kalmasın: T-pozu)
		for n: Node3D in [sol.rig.arm_l, sol.rig.arm_r, sol.rig.elbow_l, sol.rig.elbow_r]:
			if n:
				n.rotation = Vector3.ZERO
		if a["bow"]:
			(a["bow"] as Node3D).transform = a["bow_xf"]
		if a["string"]:
			(a["string"] as Node3D).visible = true
		(a["nock"] as Node3D).visible = false
		for rp: Node3D in a["ropes"]:
			rp.visible = false


## Okçunun çekiş duruşu (her kare): sol el hedefe uzanır, yay dik ve hedefe dönük; sağ el sadağa (fetch) ya da çeneye
## (draw); çekişte kiriş iki koldan ele gelir, ok kirişte.
func _archer_pose(a: Dictionary, draw: bool) -> void:
	var sol: Soldier = a["sol"]
	var rg := sol.rig
	if rg == null or rg.arm_l == null or rg.arm_r == null:
		return
	var at: Vector3 = a["at"]
	var flat := at - sol.global_position
	flat.y = 0.0
	var aim := flat.normalized() if flat.length() > 0.1 else -sol.global_basis.z
	var up := Vector3.UP
	var right := aim.cross(up).normalized()
	var aim_up := (aim + Vector3(0, 0.16, 0)).normalized()
	var sh_l := rg.arm_l.global_position
	var bow_hand := sh_l + aim_up * 0.6 + right * 0.08
	Rig.reach(rg.arm_l, rg.elbow_l, bow_hand, Vector3.DOWN - right)
	var head := sol.global_position + Vector3(0, 1.52, 0)
	var chin := head + aim * 0.06 + right * 0.03 - up * 0.06
	var hand_r: Vector3 = chin if draw else sol.to_global(Vector3(0.2, 1.62, -0.24))
	Rig.reach(rg.arm_r, rg.elbow_r, hand_r, Vector3.DOWN + right * 0.8)
	var bow: Node3D = a["bow"]
	if bow == null:
		return
	var palm := rg.elbow_l.to_global(rg.elbow_l.get_meta("hand", Vector3(0, -0.26, 0.01)))
	var bz := aim_up
	var by := (up - bz * up.dot(bz)).normalized()
	bow.global_transform = Transform3D(Basis(by.cross(bz), by, bz), palm)
	var nock: Node3D = a["nock"]
	var string: Node3D = a["string"]
	if draw:
		if string:
			string.visible = false
		var top := bow.to_global(Vector3(0, 0.46, -0.055))
		var bot := bow.to_global(Vector3(0, -0.46, -0.055))
		var hand := rg.elbow_r.to_global(rg.elbow_r.get_meta("hand", Vector3(0, -0.26, 0.01)))
		Stage.rope_to(a["ropes"][0], [level.to_local(top), level.to_local(hand)])
		Stage.rope_to(a["ropes"][1], [level.to_local(bot), level.to_local(hand)])
		for rp: Node3D in a["ropes"]:
			rp.visible = true
		var dir := (palm - hand).normalized()
		var ny := (up - dir * up.dot(dir)).normalized()
		nock.global_transform = Transform3D(Basis(ny.cross(dir), ny, dir), hand + dir * 0.42)
		nock.visible = true
	else:
		nock.visible = false


func _archers_tick(delta: float) -> void:
	for a: Dictionary in _archers:
		var sol: Soldier = a["sol"]
		if not is_instance_valid(sol):
			continue
		a["t"] = float(a["t"]) - delta
		if _tara_on and player.floating:
			_archer_tara(a, delta)
			continue
		match a["state"]:
			"lost":
				# Yüzeni yitirdi: başını suyun üstünde ağır ağır gezdirir
				sol.global_rotation.y = float(a["yaw"]) + sin(float(a["t"]) * 0.45) * 0.45
			"fetch":
				# Sağ el sırttaki sadağa uzanır, bir ok çeker
				_archer_pose(a, false)
				a["fetch"] = float(a["fetch"]) - delta
				if float(a["fetch"]) <= 0.0:
					a["state"] = "draw"
			"draw":
				_archer_pose(a, true)
				if float(a["t"]) <= 0.0:
					var nock: Node3D = a["nock"]
					var from := nock.global_position + nock.global_basis.z * 0.3
					level.arrow_shot(from, a["at"], float(a["dur"]))
					Audio.sfx_at("whoosh_fly", sol, -8.0)
					a["state"] = "loose"
					a["t"] = 0.35
					nock.visible = false
					for rp: Node3D in a["ropes"]:
						rp.visible = false
					if a["string"]:
						(a["string"] as Node3D).visible = true
			"loose":
				if float(a["t"]) <= 0.0:
					_archer_lock(a, false)
					a["state"] = "idle"
					a["t"] = randf_range(2.5, 4.5)
			"touch":
				# Atış arası: sadaktan yedek ok yoklar
				_archer_pose(a, false)
				if float(a["t"]) <= 0.0:
					_archer_lock(a, false)
					a["state"] = "idle"
					a["t"] = randf_range(3.0, 6.0)
			"aim":
				# Yüzeni izleyip yayı gerer, nişanda bekler (ok kirişte, çeken el çenede), sonra gevşer: atış anı kısa
				# olduğundan oynanış karesinde germe pozu hiç görünmüyordu (tur 3)
				a["at"] = player.global_position
				sol.face_toward(player.global_position)
				a["drawn"] = float(a.get("drawn", 0.0)) + delta
				_archer_pose(a, float(a["drawn"]) > 0.25)
				if float(a["t"]) <= 0.0:
					_archer_lock(a, false)
					a["state"] = "idle"
					a["drawn"] = 0.0
					a["t"] = randf_range(0.8, 2.0)
			_:
				# Boştayken yüzen adamı gözler; çoğu zaman yayı gerip nişan alır, arada sadağa uzanır
				if float(a["t"]) <= 0.0 and player.floating:
					sol.face_toward(player.global_position)
					var r := randf()
					a["at"] = player.global_position
					if r < 0.6:
						_archer_lock(a, true)
						a["state"] = "aim"
						a["drawn"] = 0.0
						a["t"] = randf_range(1.6, 2.6)
					elif r < 0.85:
						_archer_lock(a, true)
						a["state"] = "touch"
						a["t"] = 0.5
					else:
						a["t"] = 0.6


## Suyu tarayan okçu: yay inik, sağ el alnında siper, gövdesi gezinen noktaya döner
func _archer_tara(a: Dictionary, delta: float) -> void:
	var sol: Soldier = a["sol"]
	if a["state"] != "tara":
		_archer_lock(a, false)
		_archer_lock(a, true)
		a["state"] = "tara"
	var to := _tara_yer - sol.global_position
	sol.global_rotation.y = lerp_angle(sol.global_rotation.y, atan2(to.x, to.z), 1.0 - exp(-delta * 6.0))
	var rg := sol.rig
	if rg and rg.arm_r and rg.elbow_r:
		var on := sol.global_basis.z.normalized()
		var sag := Vector3.UP.cross(on).normalized()
		Rig.reach(rg.arm_r, rg.elbow_r, sol.global_position + Vector3(0, 1.74, 0) + on * 0.2 - sag * 0.02, Vector3.DOWN - sag)


var _watch_fire: Node3D
var _cleared := false
var _watch_stick: Node3D
var _watch_lock := false
var _watch_t := 0.0


## Kıyıdaki iki gözcü yüzerken iş başında (tur 3: eskiden hiç kıpırdamıyorlardı): Hasan sağ elini alnına siper edip
## suya, yüzene bakar, sol eli belinde; Hüseyin ateşin başında öne eğilmiş, değnekle közü karıştırır. Kıyıya çıkılınca
## (konuşma, yakalama) bırakırlar.
func _watchers_tick(delta: float) -> void:
	var w := _watchers()
	var on := player.floating and phase != "done" and w.size() >= 2 and _watch_fire != null and (w[0] as Node3D).is_visible_in_tree()
	if on != _watch_lock:
		_watch_lock = on
		for s: Soldier in w:
			if s.rig == null:
				continue
			if on:
				s.rig.lock += 1
			else:
				s.rig.lock = maxi(0, s.rig.lock - 1)
				for n: Node3D in [s.rig.arm_l, s.rig.arm_r, s.rig.elbow_l, s.rig.elbow_r]:
					if n:
						n.rotation = Vector3.ZERO
				if s.rig.body:
					s.rig.body.rotation = Vector3.ZERO
		if _watch_stick:
			_watch_stick.visible = on
		# İş başındayken birbirlerine dönmezler; bırakınca yine konuşmaya dönük
		if w.size() >= 2:
			w[0].look_target = null if on else w[1]
			w[1].look_target = null if on else w[0]
	if not on:
		return
	_watch_t += delta
	var h: Soldier = w[0]
	var u: Soldier = w[1]
	# Hasan: suya döner, eli alnında siper
	var to := player.global_position - h.global_position
	to.y = 0.0
	# Suyu tarar (bakışı yüzenin iki yanında gezinir): gözünü dikip bakınca ardından "Az önce bir fes kaymadı mı?" tutmuyordu
	if to.length() > 0.5:
		h.global_rotation.y = lerp_angle(h.global_rotation.y, atan2(to.x, to.z) + sin(_watch_t * 0.5) * 0.6, clampf(delta * 2.0, 0.0, 1.0))
	var hf := h.global_basis.z.normalized()
	var hr := Vector3.UP.cross(hf).normalized()
	var head := h.global_position + Vector3(0, 1.62, 0)
	if h.rig.arm_r and h.rig.elbow_r:
		Rig.reach(h.rig.arm_r, h.rig.elbow_r, head + hf * 0.2 - hr * 0.02 + Vector3(0, 0.12 + sin(_watch_t * 0.7) * 0.01, 0), Vector3.DOWN - hr)
	if h.rig.arm_l and h.rig.elbow_l:
		Rig.reach(h.rig.arm_l, h.rig.elbow_l, h.global_position + Vector3(0, 0.98, 0) + hr * 0.3 + hf * 0.04, hr - hf)
	if h.rig.body:
		h.rig.body.rotation.x = 0.06 + sin(_watch_t * 0.5) * 0.02
	# Hüseyin: ateşe dönük, öne eğik, değnekle közü karıştırır (küçük daireler)
	var fp := _watch_fire.global_position
	var tf := fp - u.global_position
	tf.y = 0.0
	if tf.length() > 0.2:
		u.global_rotation.y = lerp_angle(u.global_rotation.y, atan2(tf.x, tf.z), clampf(delta * 3.0, 0.0, 1.0))
	if u.rig.body:
		u.rig.body.rotation.x = 0.32
	var uf := tf.normalized() if tf.length() > 0.2 else u.global_basis.z
	var ur := Vector3.UP.cross(uf).normalized()
	var stir := Vector3(cos(_watch_t * 2.6), 0, sin(_watch_t * 2.6)) * 0.08
	var hand := u.global_position + uf * 0.42 + Vector3(0, 0.98, 0) + stir + ur * 0.08
	if u.rig.arm_r and u.rig.elbow_r:
		Rig.reach(u.rig.arm_r, u.rig.elbow_r, hand, Vector3.DOWN + ur)
	if u.rig.arm_l and u.rig.elbow_l:
		Rig.reach(u.rig.arm_l, u.rig.elbow_l, u.global_position + Vector3(0, 0.62, 0) + uf * 0.3 - ur * 0.16, Vector3.DOWN - ur)
	if _watch_stick and u.rig.elbow_r:
		var hp := u.rig.elbow_r.to_global(u.rig.elbow_r.get_meta("hand", Vector3(0, -0.26, 0.01)))
		var tip := fp + Vector3(0, 0.1, 0) + stir * 0.6
		var d := (tip - hp)
		if d.length() > 0.05:
			var dn := d.normalized()
			var side := dn.cross(Vector3.UP if absf(dn.y) < 0.95 else Vector3.RIGHT).normalized()
			_watch_stick.global_transform = Transform3D(Basis(side, dn, side.cross(dn)), hp + dn * 0.4)


func _watchers() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for spk in ["SPK_HASAN", "SPK_HUSEYIN"]:
		for c in level.get_children():
			if c is Soldier and c.get_meta("spk", "") == spk:
				out.append(c)
				break
	return out


func _show_watchers(on: bool) -> void:
	for w in _watchers():
		w.visible = on


## Zeminin gerçek yüksekliği (çarpışma yüzeyi: kumsal döşemesi, tepe); bulunmazsa çizilen arazi.
## Görünmeyen çarpışma kutuları ve insanlar atlanır (zemin denetimi gibi: hud._ground_audit).
func _ground_y(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, level.water_y + 40.0, z), Vector3(x, level.water_y - 6.0, z))
	q.exclude = [player.get_rid()]
	var space := get_world_3d().direct_space_state
	for tries in 8:
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		var col = hit["collider"]
		if col is CollisionObject3D and (hud._is_person_part(col) or (not hud._is_visible_occluder(col) and not (col as Node).has_meta("ground"))):
			q.exclude = q.exclude + [(col as CollisionObject3D).get_rid()]
			continue
		# Görünen arazi (kumsal dahil) çarpışma yüzeyinden yüksekse ona basılır: okçular yamaca gömülüyordu (tur 3)
		return maxf((hit["position"] as Vector3).y, level.surface_h(x, z))
	return level.surface_h(x, z)


## Çıkış yeri ve yüzme hedefi seçimi için zemin (tur 2'deki ölçümün aynısı: oynanış yolu değişmesin). Kumsal artık
## arazinin kendisi ve kum kutusunun yalnız çarpışması kaldı; eski ölçüm kutunun üstünü (suyun 20 cm üstü) görüyordu.
func _ground_y_path(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, level.water_y + 40.0, z), Vector3(x, level.water_y - 6.0, z))
	q.exclude = [player.get_rid()]
	var space := get_world_3d().direct_space_state
	for tries in 8:
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		var col = hit["collider"]
		if col is CollisionObject3D and (hud._is_person_part(col) or (not hud._is_visible_occluder(col) and not (col as Node).has_meta("ground"))):
			q.exclude = q.exclude + [(col as CollisionObject3D).get_rid()]
			continue
		return (hit["position"] as Vector3).y
	var end := level.end_point()
	if absf(x - end.x) <= 40.0 and z >= end.z - 3.0 and z <= end.z + 7.0:
		return level.water_y + 0.2
	if absf(x - end.x) < 46.0 and z < end.z - 3.0 and z > end.z - 10.0:
		return level.water_y - 1.6
	return level.surface_h(x, z)


## Oyuncunun durduğu yerin üstü ve önündeki 5 m boş mu (tezgâh, çatı, ağaç yok).
func _spot_clear(p: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var sq := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.8
	sq.shape = ball
	sq.transform = Transform3D(Basis(), p + Vector3(0, 1.4, 0))
	sq.exclude = [player.get_rid()]
	if not space.intersect_shape(sq, 1).is_empty():
		return false
	# Düz zemin: yamaçta askerler oyuncunun bir metre altında kalıyor, yamaç kadrajın yarısını kapatıyordu
	var fwd0 := _shore_look(p) - p
	fwd0.y = 0.0
	fwd0 = fwd0.normalized()
	var side0 := Vector3(-fwd0.z, 0.0, fwd0.x)
	for o: Vector3 in [fwd0 * 2.6 + side0 * 0.9, fwd0 * 2.6 - side0 * 0.9, fwd0 * 4.0 - side0 * 0.45, fwd0 * 4.9 + side0 * 0.85]:
		if absf(_ground_y_path(p.x + o.x, p.z + o.z) - p.y) > 0.6:
			return false
	# Önündeki askerlerin duracağı şerit: diz, bel ve göz hizasında, ortada ve iki yanda (tezgâh damı göz hizasının altında kalabiliyor)
	var fwd := _shore_look(p) - p
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	for h: float in [0.5, 1.0, Player.EYE]:
		for k: float in [-1.0, 0.0, 1.0]:
			var from := p + Vector3(0, h, 0) + side * (k * 0.9)
			var q := PhysicsRayQueryParameters3D.create(from, from + fwd * 5.5)
			q.exclude = [player.get_rid()]
			var vur := space.intersect_ray(q)
			if not vur.is_empty() and not hud._is_person_part(vur["collider"]):
				return false
	# Çarpışması olmayan görünür nesneler (tezgâh damı, sundurma): önündeki 5 m'lik kutuya giren küçük bir model var mı
	var box := AABB(p + Vector3(0, 0.25, 0), Vector3.ZERO)
	for f: float in [0.6, 5.5]:
		for k: float in [-1.3, 1.3]:
			box = box.expand(p + fwd * f + side * k + Vector3(0, 0.25, 0))
			box = box.expand(p + fwd * f + side * k + Vector3(0, 2.3, 0))
	for n: GeometryInstance3D in _kiyi_esyasi():
		if not is_instance_valid(n) or not n.is_visible_in_tree():
			continue
		var b := n.global_transform * n.get_aabb()
		# Arazi, su, kızak gibi büyük yüzeyler sayılmaz
		if b.size.x > 25.0 or b.size.z > 25.0:
			continue
		if b.intersects(box):
			return false
	return true


## Kameranın anlık yatay bakış yönü (birim); kamera yoksa kıyı bakışı.
func _cam_fwd(at: Vector3) -> Vector3:
	var fwd := Vector3.ZERO
	if is_instance_valid(player) and player.camera:
		fwd = -player.camera.global_transform.basis.z
	if Vector2(fwd.x, fwd.z).length() < 0.2:
		fwd = _shore_look(at) - at
	fwd.y = 0.0
	return fwd.normalized()


## _cam_fwd yönünde, _shore_look ile aynı uzaklıkta nokta (askerlerin diziliş yönü).
func _cam_look(at: Vector3) -> Vector3:
	var d := (_shore_look(at) - at)
	d.y = 0.0
	return at + _cam_fwd(at) * maxf(d.length(), 1.0) + Vector3(0, _shore_look(at).y - at.y, 0)


## Kıyıda bakılacak nokta: kıyı boyunca, göz hizasının biraz altı (eskiden göğe bakıyordu).
## Yakalama: askerler bağırarak koşup gelir, biri Tolga'yı kolundan tutar (eskiden 2.6 m önde belirip bağırıyor,
## sonra göz önünde siliniyorlardı; QA_DERSLER "yakalama yüz yüze").
func _seize(guards: Array[Node3D], at: Vector3) -> void:
	player.look_lock = true
	var fwd := _cam_fwd(at)
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	# Kol boyuna gelirler: ayakları her adımda kuma/çimene basar (eskiden doğrusal tween eğimde havada yürütüyordu, bazen
	# 6 m'de kalıp boşluğa uzanıyorlardı). Oyuncunun önünde, 1 m ileride ve 0,55 m yanda dururlar: yüzleri kadrajda,
	# yolları oyuncuya varmadan biter. Tur 4'te oyuncunun hizasında (0,3 m önde, 1,05 m yanda) duruyorlardı; tutarken
	# 0,4 rad eğilince başları kameranın 15 cm önüne ve 45 cm yanına, omuzları kameranın arkasına geçiyordu: fragmanda
	# askerler kameranın içinden geçiyordu (sonuç 2.1 ve 2.4; denetim _seize_audit).
	for i in guards.size():
		var spot := _seize_spot(at, fwd, i)
		Stage.walk_on_ground(guards[i], spot, _seize_ground, 3.2, at + Vector3(0, 1.4, 0))
	_seize_release_lock(guards)
	await Handover.wait(self, 0.05 if Stage.fast() else 0.3)


## Bakış kilidi yalnız askerlerin yürüyerek yerleştiği kısa pencerede tutulur (en çok 2,6 sn; eskiden yakalamanın
## sonuna dek 8-14 sn'ydi). Sonra oyuncu bakışını çevirebilir: askerler her karede bileğin ışınına yumuşakça taşınır ve
## kollar bileğe yetişir (_seize_spot). Ölçüm: SEIZE_LOCK satırı (yalnız testte).
var _seize_following := false
var _lock_t0 := 0

func _seize_release_lock(guards: Array[Node3D]) -> void:
	var t := 0.0
	while t < 2.6:
		var busy := false
		for g in guards:
			if is_instance_valid(g) and g.get_meta("stage_walk", false):
				busy = true
		if not busy or not is_instance_valid(player):
			break
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		t += get_process_delta_time()
	if is_instance_valid(player):
		player.look_lock = false
	_seize_following = true
	if GameState.autotest:
		print("SEIZE_LOCK walk_secs=%.2f total_secs=%.2f" % [t, (Time.get_ticks_msec() - _lock_t0) / 1000.0])
	while _seize_following and is_instance_valid(player):
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		var k := clampf(get_process_delta_time() * 8.0, 0.0, 1.0)
		for i in guards.size():
			var g := guards[i]
			if not is_instance_valid(g):
				continue
			var sp := _seize_spot(player.global_position, Vector3.ZERO, i)
			g.global_position = g.global_position.lerp(sp, k)
			Stage.face(g, player.global_position)


## Yakalayan askerin duruş yeri: bileğin kameradan geçen ışını üzerinde, bileğin SEIZE_BACK ötesinde. Eskiden sabit
## "1 m önde, 0,55 m yanda" idi: omuz bileğe yamaçta ve bakış 90°/180° iken kol boyundan (~0,5 m) uzak kalıyordu, yumruk
## bileğin yanında havada duruyordu (hata 0,25 m). Omuz ışının üstünde olunca hem bileğe yakın hem kameradan uzaktır.
func _seize_spot(at: Vector3, fwd: Vector3, i: int) -> Vector3:
	var cam := player.camera.global_position
	var w: Vector3
	if i == 0:
		w = player.camera.to_global(FREE_HOLD + Vector3(0, 0.035, 0.07))
	else:
		w = player.hand.to_global(GRIP_PTS[0]) if player.hand else cam + fwd * 0.45 + Vector3(-fwd.z, 0, fwd.x) * 0.3
	var d := Vector3(w.x - cam.x, 0.0, w.z - cam.z)
	var wr := d.length()
	d = d.normalized() if wr > 0.05 else fwd
	var q := Vector3(cam.x, 0.0, cam.z) + d * (wr + SEIZE_BACK)
	return Vector3(q.x, _seize_ground(q.x, q.z), q.z)


## Yakalayanların basacağı yer: zemin, oyuncunun ayağından alçaksa en çok SEIZE_LIFT_MAX kadar yükseltilmiş.
func _seize_ground(x: float, z: float) -> float:
	var gy := _ground_y(x, z)
	if is_instance_valid(player):
		gy += clampf(player.global_position.y + SEIZE_STAND_Y - gy, 0.0, SEIZE_LIFT_MAX)
	return gy


## Askerler varana dek bekler (en çok 4 sn).
func _seize_done(guards: Array[Node3D]) -> void:
	var t := 0.0
	while t < 4.0:
		var busy := false
		for g in guards:
			if is_instance_valid(g) and g.get_meta("stage_walk", false):
				busy = true
		if not busy:
			return
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		t += get_process_delta_time()


## İki asker Tolga'yı iki bileğinden tutar: Tolga'nın sol eli de görünür (yarı kalkık), sağdaki asker sağ bileği,
## soldaki sol bileği kavrar; askerler öne eğilir, eller bileklerin üstünde her karede yerinde kalır (Stage.grip_hold).
## Eskiden hedef kameranın önünde boşluktaydı: kol boşluğa uzanıyor, yumruk havada kalıyordu.
func _grab_arms(guards: Array[Node3D], hold: float, lean := 0.22) -> void:
	player.free_hold = FREE_HOLD
	var hands: Array[Node3D] = []
	for i in mini(2, guards.size()):
		var g := guards[i]
		if g is Soldier:
			(g as Soldier).pose = "stand"
		Stage.face(g, player.global_position)
		var hand: Node3D = player.free_hand if i == 0 else player.hand
		hands.append(hand)
		if hand:
			Stage.grip_hold(g, hand, GRIP_PTS, hold + 4.0, lean, GRIP_TUT)
	if GameState.autotest:
		_seize_audit(guards, hold, hands)


## Yakalayan askerin gövdesi kameranın içinden ya da yanından geçiyor mu (test). Baş, omuzlar ve dirsekler kameranın
## yerelinde: kameranın 25 cm önünden geride ve görüş ekseninden 0,8 m'den yakınsa asker kameranın içinde/yanındadır.
## Unclip.walk_audit (WALKTHRU) bunu göremez: yalnız görünen StaticBody3D'lere ışın atar (oyuncu CharacterBody3D) ve
## testte (PACE dışı) askerler yürümeden varır (Stage.fast); tutarken öne eğilme de yürüme sayılmaz.
var _seize_worst := {}       # "asker:parça" (sabit ad) -> süre boyunca en kötü (en derin) kayıt
var _seize_closest := INF    # kameraya en yakın parça uzaklığı (bilgi)
var _seize_grip := [0.0, 0.0]    # asker başına süre boyunca en büyük avuç-bilek hatası (m)


func _seize_audit(guards: Array[Node3D], seconds: float, hands: Array[Node3D] = []) -> void:
	var t := 0.0
	_seize_worst = {}
	_seize_closest = INF
	_seize_grip = [0.0, 0.0]
	while t < seconds:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		t += get_process_delta_time()
		if not is_instance_valid(player) or player.camera == null:
			break
		# Avuç-bilek hatası (Stage.grip kolu aynı pozda yeniden kurar; grip_hold her karede aynısını yapıyor)
		if t > 0.2:
			for gi in mini(guards.size(), hands.size()):
				if is_instance_valid(guards[gi]) and is_instance_valid(hands[gi]):
					_seize_grip[gi] = maxf(_seize_grip[gi], Stage.grip(guards[gi], hands[gi], GRIP_PTS, GRIP_TUT))
		for gi in guards.size():
			var g := guards[gi]
			if not is_instance_valid(g):
				continue
			var rg := Handover.rig_of(g)
			if rg == null:
				continue
			var parts := {"head": rg.head, "arm_l": rg.arm_l, "arm_r": rg.arm_r, "elbow_l": rg.elbow_l, "elbow_r": rg.elbow_r}
			for pn: String in parts:
				var part: Node3D = parts[pn]
				if part == null:
					continue
				var lp := player.camera.to_local(part.global_position)
				_seize_closest = minf(_seize_closest, lp.length())
				if lp.z > -0.25 and Vector2(lp.x, lp.y).length() < 0.8:
					var key := "%d:%s" % [gi, pn]
					if not _seize_worst.has(key) or lp.z > _seize_worst[key][1].z:
						_seize_worst[key] = [g.get_meta("speaker", g.name), lp, part.global_position]


## Süre boyunca en kötü değeri parça başına bir kez basar (yalnız testte; iki çağrı yeri askerleri silmeden önce çağırır).
func _seize_report() -> void:
	_seize_following = false
	if not GameState.autotest:
		return
	print("SEIZE_GRIP err=%.3f/%.3f max=%.2f %s" % [_seize_grip[0], _seize_grip[1], GRIP_MAX, "ok" if maxf(_seize_grip[0], _seize_grip[1]) <= GRIP_MAX else "OVER"])
	if _seize_worst.is_empty():
		print("SEIZE_AUDIT ok closest=%.2f" % _seize_closest)
		return
	for key: String in _seize_worst:
		var w: Array = _seize_worst[key]
		print("WALKTHRU scene=chapter2.tscn who=%s at=%s by=player/camera part=%s local=%s src=chapter2.gd:_seize" % [
			w[0], (w[2] as Vector3).snapped(Vector3.ONE * 0.1), key.get_slice(":", 1), (w[1] as Vector3).snapped(Vector3.ONE * 0.01)])
	_seize_worst = {}


## Kızaktan uzağa, kıyı boyunca bakar (kadırga arkada kalır).
func _shore_look(landing: Vector3) -> Vector3:
	var away := 1.0 if landing.x >= level.end_point().x else -1.0
	return Vector3(landing.x + away * 4.0, landing.y + Player.EYE - 0.45, landing.z - 0.4)


## Kıyıdaki iki asker, oyuncunun bakış yönünde 6.5 m önünde; kararma açılınca koşarak gelir (_seize).
func _shore_guards(at: Vector3, look_at_p: Vector3) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var fwd := look_at_p - at
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	for k: float in [-1.0, 1.0]:
		# Koşup geldikleri çizgi ne ateşin ne ağın içinden geçer (sarıklı alevin ortasından yürüyordu)
		var p := at + fwd * 6.5 + side * (k * 1.6)
		for o: Vector2 in [Vector2(7.5, 1.6), Vector2(6.5, 1.6), Vector2(7.5, 0.9), Vector2(6.5, 0.9), Vector2(6.5, 2.4), Vector2(5.5, 1.6), Vector2(5.5, 0.8)]:
			var q := at + fwd * o.x + side * (k * o.y)
			var son := at + fwd * 1.2 + side * (k * 0.55)
			if _ates_uzak(q, son) and _hat_bos(q, son):
				p = q
				break
		var g := Soldier.new(Color("b3262d") if k < 0.0 else Color("2f5fa8"), "point", "bork" if k < 0.0 else "turban")
		g.set_meta("speaker", "SPK_SOLDIER")       # "Yakalayın!" diyen bu: portre ve sahneleme denetimi onu bulsun
		level.add_child(g)
		g.global_position = Vector3(p.x, _ground_y(p.x, p.z), p.z)
		g.face_toward(at)
		out.append(g)
	return out


func _ates_uzak(a: Vector3, b: Vector3) -> bool:
	if _watch_fire == null:
		return true
	var f := _watch_fire.global_position
	var c := Geometry2D.get_closest_point_to_segment(Vector2(f.x, f.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
	return c.distance_to(Vector2(f.x, f.z)) > 0.75


func _to_chain() -> void:
	GameState.flags["ch2_route"] = "chain"
	var start := level.swim_start()
	var cp := level.chain_point()
	var dived := false
	if _scripted_swim():
		dived = await _chain_scripted(start, cp)
	else:
		dived = await _swim_free(_water(cp + Vector3(1.5, 0, 1.5)), "chain")
	if level.in_world:
		# Zincir Haliç'in ağzında (dünyanın zinciri): kıyı boyunca uzun yüzüş, kararmayla geçilir (yüzerken karardıysa sürer)
		if _scripted_swim() or not hud.is_faded():
			await hud.fade_to(1.0, 0.6)
		await hud.card([[tr("UI_CH2_CHAIN_WAY"), 24, Color(1, 1, 1, 0.85)]], 2.0)
		hud.clear_card()
		cp = level.world_chain()
		# Zincirin (yüzen kütük hattının) yanında, ona çaprazdan bakarak: eskiden hattın tam içine konuyordu,
		# kamera kütüklerin oluşturduğu tüpün içinden karanlığa bakıyordu
		var along := level.world_chain_city() - cp
		along.y = 0.0
		along = along.normalized()
		var side := along.cross(Vector3.UP).normalized()
		# Tur 4: kütük kadrajı kaplıyordu (2,3 m yanında, sonra %40 yaklaşıp 1,4 m'ye iniyordu): biraz geride ve yanda,
		# zincire çaprazdan bakar (pull %30 → son uzaklık ≈2,3 m); kütük sol altta, uzakta zincirin devamı kalır
		var spot := _water(cp + side * 2.8 - along * 1.8)
		var aim := Vector3(cp.x, level.water_y + 0.6, cp.z) + along * 12.0 - side * 1.0
		if Stage.fast():
			player.global_position = spot
			player.face(aim)
			await hud.fade_to(0.0, 0.6)
		else:
			# Kararma Haliç'in ağzında, zincire 13 m kala açılır ve Tolga son kulaçları atar: ışınlanmış gibi zincirin
			# dibinde belirmesin, kıyı boyunca yüzdüğü okunsun
			player.global_position = _water(cp + side * 13.0 - along * 8.0)
			player.face(Vector3(cp.x, level.water_y + 0.9, cp.z) + along * 4.0)
			hud.fade_to(0.0, 0.8)
			var tw := create_tween()
			tw.tween_property(player, "global_position", spot, 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			await _wait(3.4)
			_turn_to(aim + player.global_position - spot, 2.4)
			await tw.finished
	else:
		player.face(cp + Vector3(20, 1.0, -60))
	# Zincire uzanıp tutunur: sol el kütüğü kavrar, Tolga kendini ona doğru çeker
	var to_me := Vector3(player.global_position.x - cp.x, 0.0, player.global_position.z - cp.z).normalized()
	var grip := Vector3(cp.x, level.water_y + 0.3, cp.z) + to_me * 0.45
	await player.reach_grab(grip)
	# El ıslak kütüğe şaplar: suda iki halka, sıçrayan damlalar, kütüğün çevresinde köpük (tur 3: belirgin)
	# (halkalar kütüğün oyuncu tarafında: kütüğün ardında kalınca görünmüyordu)
	var near_side := grip + to_me * 0.55
	level.ripple(near_side, 0.25, 2.2, 1.6, 0.75)
	level.ripple(near_side, 0.6, 3.6, 2.6, 0.45)
	level.drops(near_side, 14, 2.4)
	level.splash(grip + to_me * 0.3)
	var pull := player.global_position.lerp(Vector3(grip.x, player.global_position.y, grip.z), 0.3)
	if GameState.autotest:
		player.global_position = pull
	else:
		var tw := create_tween()
		tw.tween_property(player, "global_position", pull, 0.45).set_trans(Tween.TRANS_SINE)
		await tw.finished
	if await _zincir_tutun(dived):
		_outcome = "2.3"
		await _t("D2_T_18")
		await _h("D2_H_19")
		await _t("D2_T_20")
	else:
		_outcome = "2.4"
		GameState.flags["wet"] = true
		# Tutunduğu kütük döner, el kayar: kollar savrulur, Tolga suya gömülüp çıkar
		await _wait(0.5)
		player.release_grab()
		player.flail(1.0)
		player.shake(0.8)
		# Suya gömülüş: büyük sıçrama, üç halka, kabarcıklar (tur 3: su tepkisi seçilmiyordu)
		var fwd0 := -player.global_transform.basis.z
		fwd0.y = 0.0
		var fall_at := player.global_position + fwd0.normalized() * 1.4
		level.splash(fall_at, true)
		level.ripple(player.global_position, 0.4, 2.6, 1.3, 0.55)
		level.ripple(player.global_position, 0.6, 3.8, 2.0, 0.35)
		level.ripple(grip, 0.3, 2.0, 1.4, 0.5)
		level.drops(fall_at, 18, 3.0)
		level.bubbles(Vector3(fall_at.x, level.water_y - 1.0, fall_at.z), 1.2)
		Audio.sfx("splash", -6.0)
		await _t("D2_T_22")
		await hud.fade_to(1.0, 0.8)
		# Zincirden düşen oyuncu akıntıyla kıyıya sürüklenir: kararmada bu geçiş açıklanır
		await hud.card([[tr("UI_CH2_CURRENT_BACK"), 24, Color(1, 1, 1, 0.85)]], 2.0)
		hud.clear_card()
		player.floating = false
		var landing := _land_on_shore()
		player.face(_shore_look(landing))
		player.look_lock = true
		_lock_t0 = Time.get_ticks_msec()
		var guards := _shore_guards(landing, _cam_look(landing))
		_gozcu_cekil(landing, guards)
		await hud.fade_to(0.0, 0.8)
		_seize(guards, landing)
		await _say("SPK_SOLDIER", "D2_S_23")
		await _seize_done(guards)
		_grab_arms(guards, 3.5)
		await Handover.wait(self, 0.15 if Stage.fast() else 1.65)     # eski tek kollu uzanışın süresi (0,35 + 1,0 + 0,3)
		await _budget()
		_seize_report()
		player.free_hold = Vector3.INF
		player.look_lock = false
		for g in guards:
			g.queue_free()


var _kayik_soz := -1.0      # "Kayık geliyor" sözü: -1 daha istenmedi, >0 sürüyor (kalan sn), 0 bitti (kayık geçişe başlar)
var _devriye: Label


func _devriye_yazisi(on: bool) -> void:
	if _devriye:
		_devriye.queue_free()
		_devriye = null
	if not on:
		return
	_devriye = Label.new()
	_devriye.text = GameState.pad_text(tr("UI_BOAT_PATROL") % GameState.key_hint("CTRL"))
	_devriye.add_theme_font_size_override("font_size", 24)
	_devriye.add_theme_color_override("font_color", Color("ff5a4a"))
	_devriye.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_devriye.add_theme_constant_override("outline_size", 8)
	_devriye.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_devriye.visible = false
	hud.add_child(_devriye)


## Kayığın üstünde durur; kayık kadrajın dışındaysa o yandaki kenarda (yarısı ekrandan taşıyordu)
func _devriye_yerlestir() -> void:
	var vp := get_viewport().get_visible_rect().size
	var yer := level.boat.global_position + Vector3(0, 2.4, 0)
	var en := _devriye.get_minimum_size()
	var p := player.camera.unproject_position(yer) - Vector2(en.x * 0.5, en.y)
	if player.camera.is_position_behind(yer):
		p = Vector2(0.0 if player.camera.to_local(yer).x < 0.0 else vp.x, vp.y * 0.4)
	_devriye.position = Vector2(clampf(p.x, 16.0, vp.x - en.x - 16.0), clampf(p.y, vp.y * 0.2, vp.y * 0.6))


## Ufukta, gerçek zincirin yönünde bir nokta (hedef işareti; metre yazmaz)
func _ufuk_zincir() -> Vector3:
	var g := player.camera.global_position
	var y := level.world_chain() - g
	y.y = 0.0
	return g + y.normalized() * 300.0


# ---------------------------------------------------------------- görülmeden yüzmek

var _gorundu := false        # okçular yüzeni gördü mü: görülünce oklar başlar, kıyıda yakalanır (2.1); yoksa 2.2
var _hedef_yer := Vector3.ZERO
var _agir_t := 0.0           # ok ya da kürek yiyince kısa yavaşlama
var _tara_on := false
var _tara_t := 0.0
var _tara_c := 0.0           # bakışın gezindiği yerin ortası (yüzeni gecikerek izler: suda bir şey seziyorlar)
var _tara_yer := Vector3.ZERO
var _tara_uyari := false
var _tara_d := 99.0
var _fark := 0.0
const TARA_EN := 16.0        # okçuların bakışı yüzenin iki yanında bu kadar gezinir
const TARA_SURE := 11.0      # gidip gelme (sn): bakış 5,5 sn'de bir yüzenin üstünden geçer
const FARK_SN := 0.35        # bakışın içinde suyun üstünde bu kadar kalan görülür


## Okçular hep birlikte suyu tarar: dördü de aynı gezinen noktaya bakar (_archers_tick "tara")
func _tara_adim(delta: float) -> void:
	if get_tree().paused:
		return
	_tara_t += delta
	var px := player.global_position.x
	_tara_c = px if _tara_t <= delta * 1.5 else lerpf(_tara_c, px, 1.0 - exp(-delta * 1.6))
	_tara_yer = Vector3(_tara_c + TARA_EN * cos(_tara_t * TAU / TARA_SURE), level.water_y, player.global_position.z)


## Yüzerken: bakış yaklaşınca "DAL!" çıkar; dalan görülmez, suyun üstünde kalan görülür
func _tara_gor(dt: float) -> void:
	var d := absf(_tara_yer.x - player.global_position.x)
	var yaklasiyor := d < _tara_d
	_tara_d = d
	_tara_uyari = _dive_t <= 0.0 and (d < 3.0 or (yaklasiyor and d < 9.0))
	hud.set_qte(_dive_prompt() if _tara_uyari else "")
	if d < 3.0 and _dive_t <= 0.0 and _goren() != null:
		_fark += dt
	else:
		_fark = maxf(0.0, _fark - dt * 0.7)
	if _fark >= FARK_SN:
		_gorul()


func _goren() -> Soldier:
	var en: Soldier = null
	for a: Dictionary in _archers:
		var sol: Soldier = a["sol"]
		if is_instance_valid(sol) and _archer_sees(sol, player.global_position) \
				and (en == null or sol.global_position.distance_to(player.global_position) < en.global_position.distance_to(player.global_position)):
			en = sol
	return en


func _gorul() -> void:
	var g := _goren()
	_gorundu = true
	_tara_on = false
	_tara_uyari = false
	hud.set_qte("")
	hud.set_objective(tr("UI_OBJ_SWIM_SHORE"), _hedef_yer)
	for a: Dictionary in _archers:
		_archer_lock(a, false)
		a["state"] = "idle"
		a["t"] = randf_range(0.6, 1.2)
	if g:
		g.face_toward(player.global_position)
		g.emote("point")
	hud.bark("SPK_SOLDIER", "D2_S_BLOCK", 1.4)
	if GameState.autotest:
		print("SWIM gorundu")


## Ok isabeti: söz sırayla, her biri bir kez; sonrakinde yalnız ses ve sarsıntı. Nefesin dörtte biri gider, fes yana kayar,
## kulaç bir an bozulur; kıyıdaki bir okçu yüzeni ötekilere gösterir.
func _ok_yedi() -> void:
	hits += 1
	_arrow_hits += 1
	_breath = maxf(0.0, _breath - 0.25)
	_agir_t = 0.7
	player.shake(0.6)
	Audio.sfx("land_thud", -6.0)
	if GameState.flags.get("fez", true):
		hud.fez.knock(0.6)
	if _arrow_hits <= 3:
		hud.bark("SPK_TOLGA", "D2_T_ARROW_%d" % _arrow_hits, 2.2)
	for a: Dictionary in _archers:
		var sol: Soldier = a["sol"]
		if a["state"] in ["idle", "touch"] and is_instance_valid(sol):
			_archer_lock(a, false)
			a["state"] = "idle"
			a["t"] = 1.8
			sol.face_toward(player.global_position)
			sol.emote("point")
			break


## Zincirde tutunma: ıslak kütük döner, A/D ile 5 sn dengede kalınır. Kayığa çarpan daha zor tutunur; bırakan kayıp düşer.
func _zincir_tutun(kolay: bool) -> bool:
	if _scripted_swim():
		return kolay
	var m := BalanceMeter.new()
	m.label_text = tr("UI_BALANCE")
	m.show_keys = true
	hud.add_child(m)
	var vp := get_viewport().get_visible_rect().size
	m.position = Vector2((vp.x - m.size.x) / 2.0, vp.y * 0.24)
	hud.set_objective(tr("UI_OBJ_CHAIN_HOLD"))
	var yer := player.global_position
	var yan := player.global_basis.x
	var zor := 1.0 if kolay else 1.35
	var faz := randf() * TAU
	var v := 0.3 if randf() < 0.5 else -0.3
	var hiz := 0.0
	var t := 0.0
	while t < 5.0 and absf(v) < 1.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := minf(get_process_delta_time(), 0.05)
		t += dt
		var rz := sin(t * 1.1 + faz) * 0.9 + sin(t * 2.3 + 1.0 + faz) * 0.4
		var g := Input.get_axis("move_left", "move_right")
		if GameState.autotest:
			g = -clampf(v * 3.0 + hiz, -1.0, 1.0)
		hiz += ((rz * 2.2 + v * 2.0) * zor * minf(1.0, t / 0.8) + g * 4.0) * dt
		hiz *= pow(0.94, dt * 60.0)
		v += hiz * dt
		m.value = v
		player.camera.rotation.z = -v * 0.24
		player.global_position = yer + yan * v * 0.14 + Vector3(0, -absf(v) * 0.05, 0)
	m.queue_free()
	hud.set_objective("")
	var tw := create_tween()
	tw.tween_property(player.camera, "rotation:z", 0.0, 0.4)
	if GameState.autotest:
		print("ZINCIR tuttu=%s v=%.2f t=%.1f" % [absf(v) < 1.0, v, t])
	return absf(v) < 1.0


## Otomatik test: eski senaryolu zincir yolu (kayık yandan geçer, zamanında dalış).
func _chain_scripted(start: Vector3, cp: Vector3) -> bool:
	_boat_on = false
	var mid := start.lerp(cp, 0.55)
	await _swim_to(_water(start.lerp(cp, 0.25)), 2.2)
	# Kayık yandan geçer: zamanında dal
	var side := (cp - start).cross(Vector3.UP).normalized()
	level.boat.global_position = Vector3(mid.x, level.water_y, mid.z) + side * 28.0
	level.boat.look_at(Vector3(mid.x, level.water_y, mid.z), Vector3.UP)
	var boat_tw := create_tween()
	boat_tw.tween_property(level.boat, "global_position", Vector3(mid.x, level.water_y, mid.z) - side * 28.0, 3.6)
	var swim_tw := create_tween()
	swim_tw.tween_property(player, "global_position", _water(mid), 3.6)
	var dived := false
	var t := 0.0
	while t < 3.6:
		var dt := get_process_delta_time()
		t += dt
		var in_window := t > 1.2 and t < 2.6
		hud.set_qte(_dive_prompt() if t > 0.9 and t < 2.6 else "")
		var want := Input.is_action_just_pressed("dive") or (GameState.autotest and GameState.autotest_variant == "chain")
		if in_window and want and not dived:
			dived = true
			hud.set_qte("")
			level.splash(player.global_position + Vector3(0, Player.EYE, 0))
			swim_tw.kill()
			var down := create_tween()
			down.tween_property(player, "global_position", _water(mid) + Vector3(0, -1.4, 0), 0.3)
			level.bubbles(_water(mid) + Vector3(0, Player.EYE - 1.2, 0), 1.2)
			await _wait(1.4)
			var up := create_tween()
			up.tween_property(player, "global_position", _water(mid) + Vector3(0, -0.35, 0), 0.3)
			await up.finished
			level.splash(_water(mid) + Vector3(0, Player.EYE, 0))
			var rise := create_tween()
			rise.tween_property(player, "global_position", _water(mid), 0.2)
			await rise.finished
			break
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
	hud.set_qte("")
	if not dived:
		player.shake(1.2)
		await _say("SPK_ROWER", "D2_R_21")
	await _swim_to(_water(cp + Vector3(1.5, 0, 1.5)), 2.6)
	return dived


# ================================================================ serbest yüzme

const SWIM_SPEED := 0.62         # WALK ile çarpılır: ≈2 m/sn
const CURRENT := Vector3(0.35, 0, 0.12)   # Haliç akıntısı, oyuncuyu yavaşça sürükler
const DIVE_SECONDS := 1.6

var _breath := 1.0
var _dive_t := 0.0
var _swim_found := {}
var _swim_sure := 0.0          # bot: serbest yüzüş kaç sn sürdü


## Otomatik testte eski senaryolu yüzme; --autotest=swimshore / swimchain serbest yüzmeyi botla dener.
func _scripted_swim() -> bool:
	return GameState.autotest and not GameState.autotest_variant.begins_with("swim")


## Serbest yüzme: WASD yüz, Shift hızlan (nefes yer), CTRL dal (oklardan ve kayıktan korur).
## Kıyı yolunda askerler ok atar (suda halka uyarısı), zincir yolunda devriye kayığı geçer.
## Hedefe varınca döner. Dönüş: kayığa yakalanmadan geçti mi (zincir yolu için).
func _swim_free(goal: Vector3, route: String) -> bool:
	var surface_y := _water(goal).y
	player.floating = true
	player.gravity_on = false
	player.move_mode = "walk"
	player.speed_mult = SWIM_SPEED
	if not Stage.fast():
		await _turn_to(goal, 0.8, 0.0)      # seçilen yola döner, sonra tuşlar oyuncuya geçer
	player.frozen = false
	_breath = 1.0
	_dive_t = 0.0
	_capture_mouse()
	_hedef_yer = goal + Vector3(0, 1.2, 0)
	if route == "shore":
		hud.set_objective(tr("UI_OBJ_SWIM_SHORE" if _gorundu else "UI_OBJ_SWIM_SNEAK"), _hedef_yer)
	else:
		hud.set_objective(tr("UI_OBJ_SWIM_CHAIN"), _ufuk_zincir)      # işaret gerçek zincirin yönünde, ufukta; uzaklık yazmaz
		hud.marker.set("metre", false)
	var start := player.global_position
	# Yüzme tuşlarının tek gösterildiği yer: süreyle değil, oyuncu yüzüp bir kez hızlanınca ya da dalınca kalkar
	var ogrendi := [false]
	hud.ogret(_swim_hint(), func() -> bool: return ogrendi[0])
	var total := Vector2(start.x - goal.x, start.z - goal.z).length()
	var arrow_in := 2.2
	var arrow_every := 2.4 if route == "shore" else 4.2
	var pending: Array = []         # [{pos, t}]
	var seen_at := player.global_position
	var boat_state := "idle"        # idle, crossing, done
	var boat_path: Curve3D
	var boat_s := 0.0               # yolda gidilen (m)
	var boat_v := 0.0
	var boat_len := 0.0             # yüzenin önündeki noktaya kadar (sonrası uzaklaşma)
	var boat_acc := 0.0
	var boat_hit := false
	var ikinci := false             # "Altından dal" sözü söylendi mi
	_kayik_soz = -1.0
	var bump_cd := 0.0
	var elapsed := 0.0
	var help_said := false
	var bot := GameState.autotest
	if bot:
		Input.action_press("move_forward")
	while true:
		# Menü ya da harita açıkken yüzme durur (kayık, oklar, akıntı, nefes, yardım sayacı)
		if get_tree().paused:
			await get_tree().process_frame
			continue
		var dt := get_process_delta_time()
		if bot:
			var to := goal - player.global_position
			player.rotation.y = atan2(-to.x, -to.z)
			if boat_state == "crossing" and _dive_t <= 0.0 and Vector2(player.global_position.x - level.boat.global_position.x, player.global_position.z - level.boat.global_position.z).length() < 5.0:
				Input.action_press("dive")

		elapsed += dt
		bump_cd = maxf(0.0, bump_cd - dt)
		var pos := player.global_position
		var flat_d := Vector2(pos.x - goal.x, pos.z - goal.z).length()
		if flat_d < 2.6 and (route == "shore" or boat_state == "done" or elapsed > 60.0):
			break
		# Zincir yolu: kayık geçtikten sonra Tolga ağza doğru yüzerken kararır (boş bir işarete varınca değil)
		if route == "chain" and boat_state == "done" and _dive_t <= 0.0 and 1.0 - flat_d / maxf(total, 0.1) > 0.72:
			hud.set_qte("")
			hud.fade_to(1.0, 1.0)
			await _wait(1.0)
			break
		if route == "chain" and flat_d < 8.0:      # kayık daha geçmedi: yol aynı yönde sürer
			goal += Vector3(goal.x - start.x, 0.0, goal.z - start.z).normalized() * 6.0
		# Yardım: 70 sn sonra akıntı hedefe taşır
		if elapsed > 70.0:
			if not help_said:
				help_said = true
				hud.bark("SPK_HIKMET", "D2_H_SWIM_HELP", 3.5)
			player.global_position += (Vector3(goal.x, pos.y, goal.z) - pos).normalized() * 2.5 * dt
		# Nefes ve hız
		# Player Shift'te RUN kullanır: çarpan aynı kalır (≈3.2 m/sn); nefes bitince Shift yavaşlığa döner
		var shift := Input.is_action_pressed("sprint")
		var sprinting := shift and _breath > 0.08 and _dive_t <= 0.0
		_agir_t = maxf(0.0, _agir_t - dt)
		player.speed_mult = (SWIM_SPEED if (sprinting or not shift) else SWIM_SPEED * Player.WALK / Player.RUN) * (0.4 if _agir_t > 0.0 else 1.0) * (0.85 if boat_hit else 1.0)
		if _dive_t > 0.0:
			_dive_t -= dt
			_breath = maxf(0.0, _breath - dt * 0.3)
			if _dive_t <= 0.0 or _breath <= 0.0:
				_dive_t = 0.0
				level.splash(player.global_position)
		elif sprinting:
			_breath = maxf(0.0, _breath - dt * 0.2)
			if pos.distance_to(start) > 4.0:
				ogrendi[0] = true
		else:
			_breath = minf(1.0, _breath + dt * 0.14)
		hud.set_chase(tr("UI_SWIM_BREATH"), _breath, false)
		var dive_now := Input.is_action_just_pressed("dive") or (bot and Input.is_action_pressed("dive"))
		if bot:
			Input.action_release("dive")
		if dive_now and _dive_t <= 0.0:
			if _breath > 0.25:
				_dive_t = DIVE_SECONDS
				ogrendi[0] = true
				level.splash(player.global_position)
				level.bubbles(player.global_position + Vector3(0, Player.EYE - 1.4, 0), 1.2)
			else:
				hud.bark("SPK_TOLGA", "D2_T_SWIM_NOAIR", 2.0)
		# Akıntı ve derinlik
		player.global_position += CURRENT * dt
		var target_y := surface_y - (1.55 if _dive_t > 0.0 else 0.17 * level.iskele_alti(player.global_position))      # iskelenin altından baş eğip geçilir
		player.global_position.y = move_toward(player.global_position.y, target_y, dt * 5.0)
		# Oklar: önce halka, sonra ok (dalınca isabet etmez)
		arrow_in -= dt
		if _dive_t <= 0.0:
			seen_at = player.global_position      # okçu yalnız başı suyun üstündeyken görür; dalana, daldığı yere atar
		if route == "shore" and not _gorundu:
			arrow_in = 1.6      # görülünce ilk ok bu kadar sonra
			_tara_gor(dt)
			if bot and GameState.autotest_variant == "swimsneak" and _tara_uyari and _dive_t <= 0.0:
				Input.action_press("dive")
		elif route == "shore" and arrow_in <= 0.0:
			arrow_in = arrow_every * randf_range(0.8, 1.25)
			var fwd := -player.global_transform.basis.z
			fwd.y = 0.0
			var at := seen_at + fwd.normalized() * randf_range(0.5, 3.5) + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6))
			# Ok kıyıdaki bir okçunun yayından çıkar: 0,62 sn gerer, ok 0,45 sn uçar (halka sönerken suya saplanır)
			if _archer_shoot(at, 0.62, 0.45):
				level.arrow_warning(at, 1.1)
				pending.append({"pos": at, "t": 1.1})
			else:
				arrow_in = 0.3      # gören okçu yok: ok gökten düşmez, ilk gören atar
		for a in pending.duplicate():
			a["t"] -= dt
			if a["t"] <= 0.0:
				pending.erase(a)
				var ap: Vector3 = a["pos"]
				var d := Vector2(player.global_position.x - ap.x, player.global_position.z - ap.z).length()
				if d < 1.3 and _dive_t <= 0.0:
					_ok_yedi()
		# Yüzen kütük ve fıçılar: çarpınca geri iter
		for node in level.swim_debris:
			var dn := Vector2(player.global_position.x - node.global_position.x, player.global_position.z - node.global_position.z)
			if dn.length() < 1.25 and bump_cd <= 0.0 and _dive_t <= 0.0:
				bump_cd = 1.2
				player.global_position += Vector3(dn.x, 0, dn.y).normalized() * 0.8
				player.shake(0.35)
				Audio.sfx("land_thud", -10.0, 1.3)
				if not _swim_found.has("bump") and node.has_meta("kutuk"):
					_swim_found["bump"] = true
					hud.bark("SPK_TOLGA", "D2_T_SWIM_BUMP", 2.2)
		# Kayıp fes
		if level.fez_float and level.fez_float.visible and not _swim_found.has("fez"):
			var fd := Vector2(player.global_position.x - level.fez_float.global_position.x, player.global_position.z - level.fez_float.global_position.z).length()
			if fd < 1.6:
				_swim_found["fez"] = true
				level.fez_float.visible = false
				Audio.sfx("ui_confirm", -6.0)
				# Tolga'nın kendi fesi başında ya da cebinde (H ile çıkarılır, kaybolmaz): bu yedek fes cebe girer
				# (4a'da Hüseyin'e verilebilir; docs/BRANCHING_V2.md §4)
				GameState.pocket_add("spare_fez", "fez_halic_2")
				hud.bark("SPK_TOLGA", "D2_T_FEZ_SPARE", 3.0)
		# Amfora: dalınca yakınındaysan (yolun altındaki tek amfora ya da batık kadırganın kendisi, çevresi amfora dolu)
		if _dive_t > 0.0 and not _swim_found.has("amphora"):
			var am := level.amphora_spot
			var bt := level.wreck_spot
			if Vector2(player.global_position.x - am.x, player.global_position.z - am.z).length() < 3.0 \
					or Vector2(player.global_position.x - bt.x, player.global_position.z - bt.z).length() < 7.0:
				_swim_found["amphora"] = true
				GameState.flags["amphora_seen"] = true
				hud.bark("SPK_TOLGA", "D2_T_AMPHORA", 3.5)
		# Zincir yolu: yolun yarısına gelince devriye kayığı önünden geçer
		if route == "chain":
			var prog := 1.0 - flat_d / maxf(total, 0.1)
			# Söz önce, kayık sonra: uyarı yolun başında söylenir, geçiş o söz bitince başlar (Tolga'nın kütük sözünü bekleyen
			# uyarı kayık geçtikten sonra çalıyordu)
			if _kayik_soz == -1.0 and prog > 0.15:
				_kayik_soz = 9.0      # söz başlayınca gerçek süresine iner (_on_line)
				hud.bark("SPK_HIKMET", "D2_H_SWIM_BOAT", 2.5)
			elif _kayik_soz > 0.0:
				_kayik_soz = maxf(_kayik_soz - dt, 0.0)
			if boat_state == "idle" and _kayik_soz == 0.0 and prog > 0.3 and (prog > 0.6 or _boat_clear(pos, goal)):
				boat_state = "crossing"
				_boat_on = false
				boat_s = 0.0
				var cross := _boat_cross(pos, goal)
				boat_path = cross["path"]
				# Yüzenin önüne en erken 3,5 sn'de, eski geçişin hızıyla (7,4 m/sn) varır; yakındaysa ağırdan hızlanır
				var cl: float = cross["len"]
				boat_len = cl
				boat_v = clampf(cl / 1.75 - 7.4, minf(1.5, cl / 3.5), 7.4)
				boat_acc = (minf(7.4, cl / 1.75 - boat_v) - boat_v) / 3.5
				# Kayığın üstünde uyarı: binilecek bir kayık değil, altından dalınacak devriye (ekranın kenarında kesilmez)
				_devriye_yazisi(true)
			if boat_state == "crossing":
				boat_v = minf(7.4, boat_v + boat_acc * dt)
				boat_s += boat_v * dt
				var bp := boat_path.sample_baked(boat_s)
				var bn := boat_path.sample_baked(boat_s + 0.8)
				level.boat.global_position = bp
				if bp.distance_to(bn) > 0.3:
					level.boat.look_at(bn, Vector3.UP)
				var away := Vector3(player.global_position.x - level.boat.global_position.x, 0.0, player.global_position.z - level.boat.global_position.z)
				var bd := away.length()
				# İkinci söz kayık yaklaşırken; dalan ya da kayığı geçiren oyuncuya bayat bayat söylenmez
				if not ikinci and bd < 15.0 and bd > 4.0 and _dive_t <= 0.0 and boat_s < boat_len and not hud.is_talking():
					ikinci = true
					hud.bark("SPK_HIKMET", "D2_H_SWIM_BOAT_2", 3.0)
				hud.set_qte(_dive_prompt() if bd < 7.0 and _dive_t <= 0.0 and not boat_hit else "")
				if bd < 2.4 and _dive_t <= 0.0 and not boat_hit:
					boat_hit = true
					player.shake(1.2)
					level.splash(player.global_position)
					Audio.sfx("splash", -4.0)
					hud.set_qte("")
					# Kürek sıyırır: nefes boşalır, kol savrulur, kalan yolda ağır çeker; zincirde de zor tutunur
					_breath = 0.0
					_agir_t = 1.2
					player.flail(0.9)
					hud.bark("SPK_ROWER", "D2_R_21", 2.5)
				_boat_push()
				if _devriye:
					_devriye.visible = bd < 30.0 and not boat_hit and boat_s < boat_len + 6.0
					_devriye_yerlestir()
				if boat_s >= boat_path.get_baked_length() - 1.0 or (boat_s > boat_len + 12.0 and bd > 14.0):
					boat_state = "done"
					_boat_on = true      # devriyesine döner (görüş alanında birden silinmesin)
					_devriye_yazisi(false)
					hud.set_qte("")
		await get_tree().process_frame
	if bot:
		Input.action_release("move_forward")
		print("SWIM route=%s hits=%d boat_hit=%s time=%.1f found=%s" % [route, hits, boat_hit, elapsed, _swim_found.keys()])
		_swim_sure = elapsed
	# Hedefe kayık açılmadan varıldıysa: uyarı yazısı (uzaktan, her şeyin önünde görünür) gider, kayık devriyesine döner
	_devriye_yazisi(false)
	_boat_on = true
	ogrendi[0] = true
	player.frozen = true
	player.speed_mult = 1.0
	_dive_t = 0.0
	player.global_position.y = surface_y
	hud.set_chase("", 0.0)
	hud.set_qte("")
	hud.set_objective("")
	hud.marker.set("metre", true)
	return not boat_hit


func _swim_hint() -> String:
	var t := tr("UI_SWIM_HINT")
	if GameState.pad:
		for k in ["WASD", "Shift", "CTRL"]:
			t = t.replace(k, GameState.key_hint(k))
	return t


## "CTRL: DAL!" kolda LT olarak görünür
func _dive_prompt() -> String:
	return tr("UI_QTE_DIVE").replace("CTRL", GameState.key_hint("CTRL"))


func _budget() -> void:
	await hud.fade_to(1.0, 0.6)
	_delayed_bark(1.2, "SPK_HIKMET", "D2_H_17", 3.0)
	await hud.budget_map(tr("UI_BUDGET_TITLE"), tr("UI_BUDGET_FROM"), tr("UI_BUDGET_TO"), 4.0, true)


func _delayed_bark(delay: float, speaker: String, key: String, seconds: float) -> void:
	await _wait(delay)
	hud.bark(speaker, key, seconds)


# ================================================================ son

func _end_chapter() -> void:
	_stow(false)
	player.frozen = true
	player.release_grab()
	hud.set_objective("")
	GameState.set_outcome(2, _outcome)
	GameState.flags["ch2_stumbles"] = hits - _arrow_hits      # suda yenen ok tökezleme değildir
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, _outcome != "2.5")
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		# Bölüm geçişi testi: Bölüm 2'nin sonucuyla Bölüm 3'e geç
		print("AUTOTEST chapter=2 -> 3 outcome=%s" % _outcome)
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file("res://scenes/chapter3.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter3.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW2_TITLE")
	c.nodes = [
		{"id": "fall", "key": "FLOW2_FALL", "pos": Vector2(0.5, 0.17)},
		{"id": "radio", "key": "FLOW2_RADIO", "pos": Vector2(0.5, 0.27)},
		{"id": "clean", "key": "FLOW2_CLEAN", "pos": Vector2(0.37, 0.38)},
		{"id": "stumble", "key": "FLOW2_STUMBLE", "pos": Vector2(0.63, 0.38)},
		{"id": "2.5", "key": "FLOW_2_5", "pos": Vector2(0.88, 0.38), "outcome": true},
		{"id": "horn", "key": "FLOW2_HORN", "pos": Vector2(0.5, 0.5)},
		{"id": "2.1", "key": "FLOW_2_1", "pos": Vector2(0.13, 0.63), "outcome": true},
		{"id": "2.2", "key": "FLOW_2_2", "pos": Vector2(0.38, 0.63), "outcome": true},
		{"id": "2.3", "key": "FLOW_2_3", "pos": Vector2(0.62, 0.63), "outcome": true},
		{"id": "2.4", "key": "FLOW_2_4", "pos": Vector2(0.87, 0.63), "outcome": true},
	]
	c.edges = [["fall", "radio"], ["radio", "clean"], ["radio", "stumble"], ["radio", "2.5"],
		["clean", "horn"], ["stumble", "horn"], ["horn", "2.1"], ["horn", "2.2"], ["horn", "2.3"], ["horn", "2.4"]]
	c.taken["fall"] = true
	c.taken["radio"] = true
	if _outcome != "2.5":
		c.taken["clean" if hits - _arrow_hits == 0 else "stumble"] = true      # alttaki "Tökezleme: N" ile aynı sayı
		c.taken["horn"] = true
	c.taken[_outcome] = true
	for id in ["2.1", "2.2", "2.3", "2.4", "2.5"]:
		if GameState.has_seen(id):
			c.seen[id] = true
	var fez_on: bool = GameState.flags.get("fez", true)
	c.footer_lines = [
		tr("UI_FLOW_STATS") % GameState.telsiz_bag + "     ·     " + tr("UI_STUMBLES") % (hits - _arrow_hits) + "     ·     " + tr("UI_FLOW_FEZ") % ("✓" if fez_on else "✗"),
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW2_NEXT") if _outcome != "2.5" else tr("UI_EARLY_END"),
		GameState.tr_pad("UI_FLOW_CONTINUE") if _outcome != "2.5" else GameState.tr_pad("UI_FLOW2_REPLAY"),
	]
	return c


# ================================================================ yardımcılar

func _h(key: String) -> void:
	await hud.say("SPK_HIKMET", key)


func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


func _say(speaker: String, key: String) -> void:
	await hud.say(speaker, key)


func _wait(s: float) -> void:
	if Stage.fast():      # film koşusunda (PACE) beklemeler gerçek
		await get_tree().process_frame
		return
	await get_tree().create_timer(s, false).timeout


func _now() -> float:
	return GameState.play_time      # duraklatmada akmaz (söz de duruyor, öncelik onunla biter)


## Replik sesinin süresi (yoksa verilen yedek süre).
func _voice_len(key: String, fallback: float) -> float:
	var vs := hud.voice_stream(GameState.line_variant(key))
	return GameState.voice_len(vs) if vs else fallback


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


# ================================================================ otomatik test

## Test oyuncusu: engelleri görür, zıplar ya da şerit değiştirir.
## Varsayılan varyant ilk halatı bilerek kaçırır (en az bir tökezleme -> 2.1).
func _auto_step(s: float) -> void:
	for o in level.obstacles:
		if o["resolved"]:
			continue
		var ds: float = o["s"] - s
		if ds > 8.0:
			continue
		if ds < 0.0:      # geçildi ama _process daha saymadı: sıradakinin şeridine erken geçen bot bu kütüğe çarpmış sayılıyordu (düşük karede)
			break
		if o["kind"] == "rope":
			var skip_first: bool = GameState.autotest_variant == "" and o["s"] == level.obstacles[0]["s"]
			# Havada ~5.4 m gidilir: 3 m kala zıplamak kare hızından bağımsız olarak halatı aşar
			if ds < 3.0 and not skip_first:
				player.jump()
		elif lane in o["lanes"]:
			for l in 3:
				if l not in o["lanes"]:
					lane = l
					break
		break


func _autotest_report() -> void:
	var expected: String = {"": "2.1", "perfect": "2.2", "chain": "2.3", "chainfail": "2.4", "red": "2.5"}.get(GameState.autotest_variant, "?")
	var ok := _outcome == expected
	# Serbest yüzmede oklar rastgele: kıyıda 2.1 ya da 2.2; zincirde bot kayığın altından dalar
	if GameState.autotest_variant == "swimshore":      # bakış geçerken dalmayan görülür ve yakalanır
		ok = _outcome == "2.1" and _gorundu
	elif GameState.autotest_variant == "swimsneak":      # her uyarıda dalan görülmeden çıkar
		ok = _outcome == "2.2" and not _gorundu
	elif GameState.autotest_variant == "swimchain":
		ok = _outcome == "2.3"
	if _swim_sure > 65.0:      # akıntı yardımı 70 sn'de gelir: ona kalan yüzücü bir yere takılmıştır (iskele kazığı)
		ok = false
		printerr("AUTOTEST: yüzüş %.0f sn sürdü, yolda takılıyor" % _swim_sure)
	if not ok:
		printerr("AUTOTEST: beklenen sonuç %s, gelen %s" % [expected, _outcome])
	if GameState.autotest_variant == "bos":      # boş duran en az bir kez kadırganın altında kalır
		ok = _outcome == "2.1" and _kac_kez > 0
	if GameState.autotest_variant == "perfect" and hits != 0:
		ok = false
		printerr("AUTOTEST: kusursuz koşuda %d tökezleme" % hits)
	if GameState.autotest_variant == "" and hits == 0:
		ok = false
		printerr("AUTOTEST: tökezleme bekleniyordu")
	if GameState.chapter_outcomes.get(2, "") != _outcome:
		ok = false
		printerr("AUTOTEST: bölüm sonucu kaydedilmedi")
	if GameState.chapter_outcomes.has(1) and GameState.bag.size() != 5:
		ok = false
		printerr("AUTOTEST: Bölüm 1'in çantası Bölüm 2'ye taşınmadı")
	print("AUTOTEST %s chapter=2 variant=%s outcome=%s stumbles=%d telsiz=%d" % ["PASS" if ok else "FAIL", GameState.autotest_variant, _outcome, hits, GameState.telsiz_bag])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot(file_name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(file_name))
	print("shot: ", file_name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	await get_tree().create_timer(0.6, false).timeout
	# 1. Varış: arkadaki kadırgaya bakış
	ship_s = START_S - START_GAP - BOW
	level.set_ship_s(ship_s)
	player.global_position = level.s_to_world(START_S, 0.0, 0.3)
	player.face(level.s_to_world(ship_s + BOW - 2.0, 0.0, 2.8))
	hud.bark("SPK_TOLGA", "D2_T_03", 30.0)
	await get_tree().create_timer(0.5, false).timeout
	await _shot("c2_01_varis.png")

	# 1b. Kadırga yandan
	hud.bark("SPK_SOLDIER", "D2_S_06", 30.0)
	player.global_position = level.s_to_world(ship_s + 4.0, 4.2, 0.3)
	player.face(level.s_to_world(ship_s - 1.0, 0.0, 3.0))
	await _shot("c2_08_kadirga.png")

	# 2. Koşu: önde halat, kadırga yaklaşıyor
	player.global_position = level.s_to_world(48.0, 0.0, 0.3)
	player.face(level.s_to_world(70.0, 0.0, -1.4))
	hud.set_objective(tr("UI_OBJ_RUN"))
	hud.set_qte(tr("UI_QTE_JUMP"))
	hud.set_chase(tr("UI_CHASE"), 0.55)
	hud.bark("SPK_SOLDIER", "D2_S_ROPE", 30.0)
	await _shot("c2_02_kosu.png")

	# 3. Aşağıda Haliç ve karşıda şehir
	hud.set_qte("")
	player.global_position = level.s_to_world(110.0, 2.4, 0.3)
	player.face(level.end_point() + Vector3(10, 4, -120))
	hud.bark("SPK_HIKMET", "D2_H_WARRANTY_END", 30.0)
	await _shot("c2_03_halic.png")

	# 3a. Koşarken arkaya bakış: tepe, kızak yolu, solda Galata (tek harita)
	player.global_position = level.s_to_world(70.0, 0.0, 0.3)
	player.face(level.s_to_world(0.0, -30.0, 6.0))
	await _shot("c2_13_arka.png")
	# 3a'. Sudan kıyıya bakış: kızak, kıyıya çekilmiş kadırgalar, Galata
	player.global_position = _water(level.swim_start() + Vector3(-10.0, 0, -25.0))
	player.face(level.end_point() + Vector3(-40.0, 12.0, 30.0))
	await _shot("c2_14_sudan.png")
	# 3a''. Sudan Haliç'in ağzına: zincir, Galata, karşıda Ayasofya
	player.face(level.world_chain() + Vector3(0, 8.0, 0))
	await _shot("c2_15_agiz.png")

	# 3b. Kızağın ucundan Haliç'e uçuş
	hud.set_qte("")
	hud.set_objective("")
	hud.set_chase("", 0.0)
	var land := level.swim_start()
	var fly := level.end_point().lerp(land, 0.35) + Vector3(0, 2.4, 0)
	player.gravity_on = false
	player.global_position = fly
	player.face(land + Vector3(0, -1.0, -10))
	hud.bark("SPK_TOLGA", "D2_T_FALL_SCREAM", 30.0)
	await get_tree().create_timer(0.35, false).timeout
	await _shot("c2_09_ucus.png")

	# 3c. Sualtı
	player.global_position = Vector3(land.x, level.water_y - Player.EYE - 1.4, land.z)
	player.face(land + Vector3(-6, -0.4, -20))
	level.bubbles(player.global_position + Vector3(1.2, Player.EYE - 1.0, -4.0), 2.0)
	hud.bark("SPK_HIKMET", "D2_H_09", 30.0)
	await get_tree().create_timer(0.8, false).timeout
	await _shot("c2_10_sualti.png")
	# 3d. Sualtı: yosun ormanı, balıklar ve batık kadırga (zincir yolu)
	var cp0 := level.chain_point()
	var uw := land.lerp(cp0, 0.45)
	player.global_position = Vector3(uw.x, level.water_y - Player.EYE - 1.5, uw.z)
	var wk := land.lerp(cp0, 0.62) + Vector3(-4.0, 0, 3.0)
	player.face(Vector3(wk.x, level.water_y - 3.6, wk.z))
	level.bubbles(player.global_position + Vector3(0.5, Player.EYE - 0.6, -1.0), 2.0)
	hud.bark("SPK_TOLGA", "D2_T_AMPHORA", 30.0)
	await get_tree().create_timer(0.8, false).timeout
	await _shot("c2_11_batik.png")
	# 3e. Serbest yüzme: ok uyarısı, yüzen kütük, kayıp fes, demirli kadırgalar
	player.global_position = _water(land.lerp(level.shore_point(), 0.1))
	player.face(level.fez_float.global_position + Vector3(-2, 0.2, -6))
	level.arrow_warning(player.global_position + Vector3(-1.2, 0, -3.0), 5.0)
	hud.set_objective(tr("UI_OBJ_SWIM_SHORE"))
	hud.set_chase(tr("UI_SWIM_BREATH"), 0.7, false)
	hud.set_prompt(_swim_hint())
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c2_12_yuzme.png")
	hud.set_prompt("")
	player.global_position = _water(land)

	# 4. Suda: karar
	hud.set_chase("", 0.0)
	hud.set_objective(tr("UI_OBJ_SWIM"))
	player.gravity_on = false
	player.global_position = _water(level.swim_start())
	player.face(level.swim_start() + Vector3(-12, 2.0, -60))
	hud.choose(["UI_CHOICE_SHORE", "UI_CHOICE_CHAIN"], 8.0)
	await get_tree().create_timer(1.0, false).timeout
	await _shot("c2_04_karar.png")

	# 5. Kayık geliyor: dal!
	hud.choose_cancel()
	hud.set_objective("")
	var cp := level.chain_point()
	var mid := level.swim_start().lerp(cp, 0.55)
	player.global_position = _water(level.swim_start().lerp(cp, 0.45))
	var far := level.swim_start().lerp(cp, 0.75)
	level.boat.visible = true
	level.boat.global_position = Vector3(far.x + 6, level.water_y, far.z + 2)
	level.boat.look_at(Vector3(far.x - 20, level.water_y, far.z), Vector3.UP)
	player.face(level.boat.global_position + Vector3(0, 0.3, 0))
	hud.bark("SPK_ROWER", "D2_R_21", 30.0)
	hud.set_qte(_dive_prompt())
	await _shot("c2_05_kayik.png")

	# 6. Bütçe haritası
	hud.set_qte("")
	var m := BudgetMap.new()
	m.title = tr("UI_BUDGET_TITLE")
	m.from_label = tr("UI_BUDGET_FROM")
	m.to_label = tr("UI_BUDGET_TO")
	m.progress = 1.0
	hud.add_child(m)
	hud.bark("SPK_HIKMET", "D2_H_17", 30.0)
	await _shot("c2_06_butce.png")
	m.queue_free()

	# 7. Akış şeması
	_outcome = "2.3"
	hits = 1
	GameState.seen_outcomes = {"2.1": true}
	var chart := _make_chart()
	hud.add_child(chart)
	await _shot("c2_07_akis.png")
	get_tree().quit()

