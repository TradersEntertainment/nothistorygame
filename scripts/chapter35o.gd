extends Node3D
## Bölüm 35 (yalnız Osmanlı tarafı) — Edirne Yolu (Tolga · Şubat–Mart 1453, Trakya). docs/OTTOMAN_NEW_A.md §3.
##
##   1. Taşkın: döşemeyi dere aldı, kirişler ve ortadaki iskele tahtası kaldı. Yürüyerek yığından kalas al (E), iskele
##      tahtasından taşı, boş yuvaya koy (E), direğe bağla (E basılı). Altı kalas, konvoy gelmeden (süre). Kütükleri sehpa
##      başındaki iki sırıkçı savuşturur. Dereye inen akıntıya kapılır, kıyıdan atılan ipe tutunur (taşıdığı kalas yığına
##      döner). Süre biterse dülgerler kalanları gevşek döşer: ≥2 gevşek kalas → konvoy geçerken teker dereye iner.
##   2. Çamur: öndeki araba batıyor; yığından çalı demeti al, tekerin önüne at (3, köprü kırıldıysa 4). Sonra hey-yap
##      (Space, yeşilde): iyi çekiş 1,5 m. Kırmızıda çekmek 1 m geri kaydırır ve halatı gerer; üçüncüde HALAT kopar:
##      0,8 sn'de kamçı alanından çık.
##   3. Yokuş: fren ipi (E basılı sık, bırak gevşet), ibre arabanın hızı. Tümsekler ve Karaca Bey'in atı ibreyi iter.
##      Yarıda ipi ikinci kazığa aktar (6 sn). Kırmızı sağda 1 sn → kayma (hendek); solda 1,5 sn iki kez → ip kopar.
##   4. Gece konağı: kurt; üç öküz ipini koparıp kaçar. İpin ucunu yakala (E), ibreyi ortada tut (A/D) 4 sn, adını söyle (E).
##      Tespit: meşaleler arasında top.
##   35O.1 yokuşta kayma yok ve köprü kırılmadı · 35O.2 aksi
##   --autotest[=slip]   (varsayılan 35O.1)

const Mutfak := preload("res://scripts/level/mutfak.gd")
const IsDurumu := preload("res://scripts/level/is_durumu.gd")
const BRIDGE_TIME := 240.0
const ROW_GOAL := 12.0
const SLOPE_TIME := 75.0
const NIGHT_TIME := 120.0
const S_MUD := ThraceRoad.MUD_Z + 1.6
const CROSS_S0 := -34.0       # konvoy geçişe köprünün 16 m gerisinden başlar (öndeki çift s + 17,9'da)
const S_SLOPE0 := 61.4
const S_SLOPE1 := 126.0

var level: ThraceRoad
var player: Player
var hud: Hud
var meter: RowMeter
var balance: BalanceMeter
var cam: TespitCam
var phase := "intro"
var _outcome := ""
var _photo := ""

var urban: Person
var carpenters: Array[Person] = []

# skor
var loose := 0
var swept := 0
var broke := false
var slips := 0
var slides := 0          # yokuşta yan hendeğe kayış ("bir gün kaybettik"): sonucu bu ve köprü belirler, çamurdaki geri kayma değil
var snaps := 0
var logs_pushed := 0
var logs_missed := 0
var caught := 0


func _ready() -> void:
	GameState.snapshot(35)
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	meter = RowMeter.new()
	meter.sound = ""                     # karada: kürek ve su sesi değil, işin kendi sesi çalar
	hud.add_child(meter)
	meter.stroke.connect(_on_stroke)
	hud.line_shown.connect(func(k: String) -> void: _son_soz = k)
	balance = BalanceMeter.new()
	balance.visible = false
	hud.add_child(balance)
	balance.place_bottom()
	level = ThraceRoad.new()
	add_child(level)
	level.mola(true)          # köprü kurulurken konvoy bekler: ip adamları mola verir
	_build_people()
	if Siege.outcome(34) == "34O.2":
		level.cember_sar()      # Edirne'deki kısa deneme atışı tuncu yordu: Urban namluyu yolda demir çemberle sarmış
	set_meta("at_isit", HayvanModel.isit("at", Horse.H))      # Karaca Bey atıyla gelir: model oyun ortasında kurulurken takılmasın
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _variant() -> String:
	return GameState.autotest_variant if GameState.autotest else ""


func _gy(p: Vector3) -> Vector3:
	return Vector3(p.x, ThraceRoad.ground_y(p.x, p.z), p.z)


func _build_people() -> void:
	urban = Person.new({"coat": Color("4a3a2a"), "pants": Color("3a2a22"), "hat": "kalpak", "beard": true, "mustache": true, "hair": Color("6a5040"), "face": "urban"})
	urban.set_meta("spk", "SPK_URBAN")
	add_child(urban)
	urban.position = _gy(Vector3(-6.4, 0, -14.8))
	urban.look_target = player
	var specs := [[Color("6a4a2a"), "turban", true], [Color("7a6a50"), "bork", false], [Color("5a4a3a"), "bork", false]]
	for k in 3:
		var s: Array = specs[k]
		var c := Person.new({"coat": s[0], "pants": Color("e8e0d0"), "hat": s[1], "mustache": true, "beard": s[2], "skin": Color("c89070")})
		if k == 0:
			c.set_meta("spk", "SPK_DULGER")
		else:
			c.set_meta("no_talk", true)
			c.set_meta("gderi_tip", ["osm_azap", "osm_deveci"][k - 1])      # iki sırıkçı ve çekiççi üç eş yeniçeriydi
		add_child(c)
		c.position = _gy(Vector3(-5.6, 0, -10.2))
		c.look_target = player if k == 0 else null
		carpenters.append(c)
	# İki sırıkçı: dere yukarısına bakan sehpa başlarında (kütük gelirse kancayla açıklığa iter)
	for k in [1, 2]:
		var pm: Person = carpenters[k]
		pm.position = Vector3(-1.95, ThraceRoad.BEAM_Y - 0.17, -4.8 if k == 1 else 4.8)
		pm.face_toward(pm.position + Vector3(-5, 0, 0))
		pm.set_meta("no_chat", true)      # gözü suda: sohbete dönmez
		_pole_men.append(pm)
		_poles.append(_make_pole(pm))
	# Karşı kıyı ayağında çivi çakan dülger
	var hm := Person.new({"coat": Color("6a5a40"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "skin": Color("c89070")})
	hm.set_meta("no_talk", true)
	hm.set_meta("gderi_tip", "osm_isci")      # köprüyü dülger ve işçiler kurar (börklü yeniçeriydi)
	add_child(hm)
	# 3. tur: yakın kıyı ayağında, oyuncunun başlangıçta baktığı yerde (karşı kıyıda seçilmiyordu); ayak başlığına çivi çakar
	hm.position = Vector3(1.45, ThraceRoad.BEAM_Y + 0.1, -(ThraceRoad.BEAM_Z + 0.4))
	hm.face_toward(hm.position + Vector3(-3, 0, 0.6))   # yan dönük: çekicin başı oyuncunun bakışında seçilsin
	hm.set_activity("hammer")
	hm.give_tool("hammer")            # yayma P4: çekiç pozunda eli boştu
	carpenters.append(hm)


func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH35O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH35O_SUB"), 20, Color(1, 1, 1, 0.7)]], 3.0)
	hud.clear_card()
	player.global_position = _gy(Vector3(1.2, 0, -12.6)) + Vector3(0, 0.1, 0)
	_face_bridge()
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı)
	_capture_mouse()
	Audio.ambience("amb_shore_day")
	await hud.fade_to(0.0, 1.0)
	# Oyuncu baştan serbest: Nihat ve Tolga konuşurken usta yanına gelir, işi yürürken anlatır (40 sn donuk dinleniyordu).
	# Konvoyun süresi usta sözünü bitirince işler, süre aynı kalır.
	_acilis_sozu()
	Lore.scatter(self, "35o", [_gy(Vector3(-5.0, 0, -12.0)) + Vector3(0, 0.3, 0), _gy(Vector3(7.0, 0, 16.0)) + Vector3(0, 0.3, 0),
		_gy(Vector3(-8.0, 0, 132.0)) + Vector3(0, 0.3, 0)])
	await _bridge()
	await _crossing()
	await _mud()
	await _slope()
	await _night()
	await _end_chapter()


func _acilis_sozu() -> void:
	var usta := carpenters[0]
	Stage.approach(usta, player.global_position, 2.0, 1.6, Vector3.ZERO,
		func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y)
	await hud.soz_akisi([["SPK_NIHAT", "D35O_N_01"], ["SPK_TOLGA", "D35O_T_01"], ["SPK_DULGER", "D35O_D_01"]], {"is": true})
	_anlatildi = true
	if phase != "bridge" or GameState.autotest:
		return
	# Sonra o da işe döner: yığının başında kalasları yontar
	await Stage.approach(usta, _gy(ThraceRoad.PILE + Vector3(-1.9, 0, 1.4)), 0.0, 1.6, Vector3.ZERO,
		func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y)
	if phase == "bridge" and is_instance_valid(usta):
		usta.look_target = null
		usta.face_toward(ThraceRoad.PILE)
		usta.set_activity("hammer")
		usta.give_tool("hammer")


# ================================================================ söz sırası

var _son_soz := ""       # ekrana en son gelen replik


## Süren ayak üstü sözün sesi bitene dek bekler (menüde sayılmaz; otomatik testte ses çalmaz, beklemez)
func _ses_bitsin() -> void:
	while get_tree().paused or (hud._bark_busy and hud._voice.playing):
		await get_tree().process_frame


## Kaybolmaması gereken ayak üstü söz: önündeki ses ne kadar sürerse sürsün onun ardından söylenir, evre değiştiyse
## söylenmez (hud.bark 6 sn'den uzun bekleyen sözü bayat sayıp atıyor)
func _sirada(spk: String, key: String, secs: float) -> void:
	var evre := phase
	await _ses_bitsin()
	if phase == evre:
		hud.bark(spk, key, secs)


# ================================================================ 1. taşkın
# Taşkın döşemeyi aldı, kirişler ve dülgerlerin ortadaki iskele tahtası kaldı. Oyuncu yürür (kilit yok): yığından kalas
# alır (E), iskele tahtasından taşır, boş yuvaya koyar (E), direğe bağlar (E basılı). Kütükleri sehpa başındaki iki
# sırıkçı karşılar. Konvoy gelene kadar bağlanmamış kalasları dülgerler gevşek döşer.

const LASH_TIME := 1.8

var _plank_state: Array = ["", "", "", "", "", ""]   # "" | "set" | "tight" | "loose"
var _lash_p: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _carry_plank: Node3D          # taşınan kalas (yığından alınan düğüm, taşınırken gizli)
var _held_plank: Node3D           # kameradaki omuz yükü
var _ghost: MeshInstance3D        # kalasın gideceği yuvanın hayaleti
var _bridge_left := 0.0
var _anlatildi := false           # usta işi anlattı: konvoyun süresi bundan sonra işler
var _buyuk := false               # büyük kütük geldi mi (dördüncü bağdan sonra bir kez)
var _lash_sfx_t := 0.0
var _lash_said := 0
var _logs: Array[Dictionary] = []
var _log_t := 9.0
var _log_said := false
var _pole_men: Array[Person] = []
var _poles: Array[Node3D] = []
var _bridge_bot_t := 0.0
var _bot_hold := false


func _bridge() -> void:
	phase = "bridge"
	player.frozen = false
	player.free_look = false
	_make_ghost()
	_bridge_left = BRIDGE_TIME
	hud.set_qte(tr("UI_HINT35O_BEAM"))
	get_tree().create_timer(8.0, false).timeout.connect(func():
		if phase == "bridge":
			hud.set_qte(""))
	var bot_fell := false
	while _bridge_left > 0.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		if _anlatildi:
			_bridge_left -= dt
		_tick_logs(dt)
		if _falling:
			continue
		var tight := _plank_state.count("tight")
		if tight == 6 and _anlatildi:
			break
		if tight == 4 and not _buyuk:
			_buyuk = true
			_spawn_log(true)
		hud.set_objective(tr("UI_OBJ35O_LASH") % [tight, 6, int(ceil(_bridge_left))], _bridge_target())
		if GameState.autotest:
			_bridge_bot(dt)
			if _variant() == "slip" and not bot_fell and tight >= 2:
				bot_fell = true
				await _fall_in()
				continue
		if _check_fall():
			continue
		_bridge_interact(dt)
	hud.set_objective("")
	# Süre oyuncu deredeyken bittiyse önce kurtarma biter (konvoyla üst üste biniyor, oyuncu yanlış kıyıda, öküzlerin
	# yolunda serbest kalıyordu)
	while _falling:
		await get_tree().process_frame
	hud.set_prompt("")
	hud.set_qte("")
	hud.set_red_progress(0.0)
	_ghost.visible = false
	if _carry_plank != null:
		_drop_carried()
	# Süre bitti: dülgerler kalanları gevşek döşer (yığındakileri de boş yuvalara)
	var late := false
	for i in 6:
		if _plank_state[i] == "":
			var nd := level.pile_top()
			if nd:
				level.set_plank(i, nd)
		if _plank_state[i] != "tight":
			_plank_state[i] = "loose"
			level.lash_rings(i, 1, true)
			late = true
	loose = _plank_state.count("loose")
	for c: Person in carpenters:
		if not c in _pole_men:      # sırıkçının sırığı elinde kalır
			c.set_activity("")
	# Usta ve çekiççi konvoyun yolundan çekilir (öküzler ve arabalar içlerinden geçiyordu)
	_yol_ac(carpenters[0], Vector3(-5.6, 0, -10.2))
	_yol_ac(carpenters[3], Vector3(4.2, 0, -10.8))
	if late:
		# Usta kıyıdan bağırır (oyuncu köprünün neresindeyse; yüzü görünmeyebilir)
		hud.bark("SPK_DULGER", "D35O_D_LASH_BAD", 6.0)
		await get_tree().create_timer(4.0, false).timeout
	else:
		hud.bark("SPK_TOLGA", "D35O_T_BRIDGE", 4.0)
		await get_tree().create_timer(2.0, false).timeout
	player.frozen = true


## Kişi yolun kenarındaki yerine yürür, sonra köprüye bakar
func _yol_ac(c: Person, p: Vector3) -> void:
	await Stage.approach(c, _gy(p), 0.0, 2.0, Vector3.ZERO, func(x: float, z: float) -> float: return ThraceRoad.road_y(x, z))
	if is_instance_valid(c):
		c.face_toward(Vector3(0, c.global_position.y, -6.0))


## Hedef işareti: taşırken boş yuva, bağlanmamış kalas varsa direği, yoksa yığın
func _bridge_target() -> Vector3:
	if _carry_plank != null:
		var s := _first_empty()
		return Vector3(0, ThraceRoad.BEAM_Y + 0.1, ThraceRoad.PLANKS[maxi(s, 0)])
	for i in 6:
		if _plank_state[i] == "set":
			return level.lash_posts[i]
	return ThraceRoad.PILE + Vector3(0, 0.9, 0)


func _first_empty() -> int:
	for i in 6:
		if _plank_state[i] == "":
			return i
	return -1


func _near_pile() -> bool:
	var d := Vector2(player.global_position.x - ThraceRoad.PILE.x, player.global_position.z - ThraceRoad.PILE.z)
	return absf(d.x) < 2.6 and absf(d.y) < 2.6


## Kalasın konabileceği yuva: köprünün üstünde (ya da başında) ve yuvaya yakın
func _slot_near() -> int:
	var pp := player.global_position
	if absf(pp.x) > 1.8 or absf(pp.z) > ThraceRoad.BEAM_Z + 1.4 or pp.y < ThraceRoad.BEAM_Y - 0.6:
		return -1
	var best := -1
	var bd := 2.1
	for i in 6:
		if _plank_state[i] == "":
			var d := absf(pp.z - float(ThraceRoad.PLANKS[i]))
			if d < bd:
				bd = d
				best = i
	return best


## Bağlanacak kalas: direğe 2,2 m'den yakın, yuvada duran (bağı bitmemiş)
func _lash_near() -> int:
	var pp := player.global_position
	for i in 6:
		if _plank_state[i] == "set":
			var lp: Vector3 = level.lash_posts[i]
			if Vector2(pp.x - lp.x, pp.z - lp.z).length() < 2.2 and absf(pp.y - lp.y) < 1.6:
				return i
	return -1


func _bridge_interact(dt: float) -> void:
	var pr := ""
	var e_now := Input.is_action_just_pressed("interact")
	var e_held := Input.is_action_pressed("interact") or _bot_hold
	_lash_sfx_t -= dt
	if _carry_plank == null:
		var li := _lash_near()
		if li >= 0:
			pr = "UI_PROMPT35O_LASH"
			if e_held:
				_lash_tick(li, dt)
			else:
				hud.set_red_progress(0.0)
		else:
			hud.set_red_progress(0.0)
			if _near_pile() and level.pile_top() != null:
				pr = "UI_PROMPT35O_TAKE"
				if e_now:
					_take_plank()
		_ghost.visible = false
	else:
		var s := _slot_near()
		_ghost.visible = s >= 0
		if s >= 0:
			_ghost.position = Vector3(0, ThraceRoad.BEAM_Y + 0.06, ThraceRoad.PLANKS[s])
			pr = "UI_PROMPT35O_PLACE"
			if e_now:
				_place_plank(s)
	hud.set_prompt(tr(pr) if pr != "" else "")


func _make_ghost() -> void:
	_ghost = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.9, 0.1, ThraceRoad.PLANK_LEN - 0.08)
	_ghost.mesh = bm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.55, 1.0, 0.6, 0.28)
	_ghost.material_override = m
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.name = "SlotGhost"
	_ghost.set_meta("no_occlude", true)
	_ghost.visible = false
	add_child(_ghost)


func _take_plank() -> void:
	var nd := level.pile_top()
	if nd == null or _carry_plank != null:
		return
	_carry_plank = nd
	nd.visible = false
	level.update_pile()
	# Omuzda: sol omuzdan öne uzanan kalas (ucu görüşün sol altında), sol el altından tutar (havada asılıydı);
	# sağ elde eşya kalır
	_held_plank = Node3D.new()
	player.camera.add_child(_held_plank)
	_held_plank.position = Vector3(-0.46, -0.36, -0.25)
	_held_plank.rotation_degrees = Vector3(-3, 7, -4)
	player.free_hold = Vector3(-0.42, -0.42, -0.62)
	Props.box(_held_plank, Vector3(0.2, 0.05, 2.5), Vector3(0, 0, -1.0), Color("8a6440"))
	Props.box(_held_plank, Vector3(0.21, 0.01, 0.025), Vector3(0, 0.03, -0.5), Color("5a4024"))
	Props.strip_outlines(_held_plank)
	EsyaModel.k38(_held_plank, "esya_kalas", {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "y": "merkez", "golge": false})      # G38
	player.speed_mult = 0.75
	Audio.sfx("land_thud", -12.0, 1.4)


func _place_plank(s: int) -> void:
	var nd := _carry_plank
	_carry_plank = null
	if is_instance_valid(_held_plank):
		_held_plank.queue_free()
	player.free_hold = Vector3.INF
	player.speed_mult = 1.0
	_ghost.visible = false
	_plank_state[s] = "set"
	level.set_plank(s, nd, false)
	# Omuzdan yuvaya iner (tutulduğu yerden), sonra dülger çakar
	var to := nd.position
	nd.global_position = player.global_position + Vector3(0, 1.0, 0) + (Vector3(0, 0, to.z) - Vector3(0, 0, player.global_position.z)).limit_length(0.6)
	nd.rotation.y = 0.25
	var tw := nd.create_tween().set_parallel(true)
	tw.tween_property(nd, "position", to, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(nd, "rotation:y", 0.0, 0.35)
	tw.chain().tween_callback(func():
		# İndikten sonra katı olur (inerken katı olsa oyuncuyu iskele tahtasının içinden aşağı itiyordu)
		level.set_plank(s)
		var pp := player.global_position
		if absf(pp.z - float(ThraceRoad.PLANKS[s])) < ThraceRoad.PLANK_LEN * 0.5 + 0.4 and absf(pp.x) < 1.8 and pp.y < ThraceRoad.BEAM_Y + 0.11:
			player.global_position.y = ThraceRoad.BEAM_Y + 0.12
		Vfx.dust(self, nd.global_position, 0.3)
		Audio.sfx("land_thud", -6.0, 1.2))
	if GameState.autotest:
		print("PLANK set %d" % s)


## Taşınan kalas elden gider (dereye düşünce): aşağıdaki adamlar yakalar, yığına geri konur
func _drop_carried() -> void:
	player.free_hold = Vector3.INF
	if is_instance_valid(_held_plank):
		_held_plank.queue_free()
	player.speed_mult = 1.0
	if _carry_plank != null:
		_carry_plank.visible = true
		_carry_plank = null
		level.update_pile()


func _lash_tick(i: int, dt: float) -> void:
	var before: float = _lash_p[i]
	_lash_p[i] = minf(1.0, before + dt / LASH_TIME)
	hud.set_red_progress(_lash_p[i], tr("UI_LASH35O_BAR"))
	if _lash_sfx_t <= 0.0:
		_lash_sfx_t = 0.45
		Audio.sfx("ship_haul", -12.0, 1.4)
	if before < 0.5 and _lash_p[i] >= 0.5:
		level.lash_rings(i, 1, false)
	if _lash_p[i] >= 1.0:
		_plank_state[i] = "tight"
		level.lash_rings(i, 2, false)
		hud.set_red_progress(0.0)
		Audio.sfx("land_pot", -10.0, 1.2)
		# Usta ilk bağda ve sonuncuda konuşur (her bağda aynı söz yorardı)
		_lash_said += 1
		if _lash_said == 1 or _plank_state.count("tight") == 6:
			hud.bark("SPK_DULGER", "D35O_D_LASH_OK", 3.0)
		if GameState.autotest:
			print("PLANK tight %d" % i)


## Bot (otomatik test): yığına gider kalas alır, ilk boş yuvaya koyar, bağlar. =slip: iki kalası bağlamadan bırakır
## ve bir kez dereye düşer (süre biter, dülgerler gevşek döşer → köprü kırılır).
func _bridge_bot(dt: float) -> void:
	_bridge_bot_t += dt
	_bot_hold = false
	if _bridge_bot_t < 0.35:
		return
	var slip := _variant() == "slip"
	if _carry_plank == null:
		for i in 6:
			if _plank_state[i] == "set" and not (slip and i >= 4):
				player.global_position = Vector3(-0.2, ThraceRoad.BEAM_Y + 0.12, ThraceRoad.PLANKS[i])
				_bot_hold = true
				return
		if level.pile_top() != null:
			_bridge_bot_t = 0.0
			player.global_position = ThraceRoad.PILE + Vector3(2.2, 0.1, 0)
			_take_plank()
		elif slip:
			_bridge_left = minf(_bridge_left, 0.5)
	else:
		var s := _first_empty()
		if s >= 0:
			_bridge_bot_t = 0.0
			player.global_position = Vector3(0, ThraceRoad.BEAM_Y + 0.12, float(ThraceRoad.PLANKS[s]) - 1.5)
			_place_plank(s)


# ---- kütükler: sehpa başındaki sırıkçılar savuşturur

func _tick_logs(dt: float) -> void:
	_log_t -= dt
	if _log_t <= 0.0:
		_log_t = randf_range(13.0, 19.0)
		_spawn_log()
	for lg: Dictionary in _logs.duplicate():
		var n: Node3D = lg["n"]
		lg["t"] = float(lg["t"]) + dt
		n.position.x += float(lg["v"]) * dt
		n.position.z = move_toward(n.position.z, float(lg["tz"]), float(lg["vz"]) * dt)
		n.position.y = ThraceRoad.WATER_Y + 0.05 + 0.05 * sin(float(lg["t"]) * 2.3)
		n.rotation.y = lerp_angle(n.rotation.y, 0.0, dt * 2.0)
		if not lg["warned"] and n.position.x > -26.0:
			lg["warned"] = true
			Audio.sfx("splash", -8.0, 0.7)
			if not _log_said:
				_log_said = true
				hud.bark("SPK_DULGER", "D35O_D_LOG", 2.5)
				get_tree().create_timer(3.2, false).timeout.connect(func():
					if phase == "bridge":
						hud.bark("SPK_TOLGA", "D35O_T_LOG", 4.0))
		if not lg["pushed"] and n.position.x > -5.2:
			_pole_push(lg)
		if lg.get("buyuk", false) and n.position.x > -1.75:
			_kutuk_vurdu(lg)
		if n.position.x > 70.0:
			n.queue_free()
			_logs.erase(lg)


## Büyük kütük sırığı iter geçer, sehpa ayağına çarpar: köprü sarsılır, o ayağın yanındaki bağ gevşer, kütük döner ve
## ayakların arasından akar. İşin ortasında bir şey ters gider (altı kalasın altısı da aynı gidiyordu).
func _kutuk_vurdu(lg: Dictionary) -> void:
	lg["buyuk"] = false
	lg["tz"] = float(lg["side"]) * 3.2
	lg["vz"] = 1.6
	lg["v"] = 0.35
	var n: Node3D = lg["n"]
	n.rotation.y = 0.9
	Vfx.water_entry(self, Vector3(-1.6, ThraceRoad.WATER_Y, n.position.z), ThraceRoad.WATER_Y, 1.4)
	Audio.sfx("land_thud", 1.0, 0.55)
	Audio.sfx("wood_creak", 0.0, 0.6)
	Fx.trauma(0.55)
	if player.global_position.y > ThraceRoad.BEAM_Y - 0.4 and absf(player.global_position.z) < ThraceRoad.BEAM_Z:
		player.shake(0.8)
	var man: Person = _pole_men[0 if int(lg["side"]) < 0 else 1] if _pole_men.size() == 2 else null
	if man:
		man.emote("surprise")
	get_tree().create_timer(0.9, false).timeout.connect(func():
		if is_instance_valid(n):
			lg["v"] = 2.6)
	var en := -1
	for i in 6:
		if _plank_state[i] == "tight" and (en < 0 or absf(float(ThraceRoad.PLANKS[i]) - n.position.z) < absf(float(ThraceRoad.PLANKS[en]) - n.position.z)):
			en = i
	if en < 0:
		return
	_plank_state[en] = "set"
	_lash_p[en] = 0.0
	level.lash_rings(en, 1, true)
	var p: Node3D = level.planks[en]
	var tw := p.create_tween()
	tw.tween_property(p, "position:y", ThraceRoad.BEAM_Y + 0.17, 0.12)
	tw.parallel().tween_property(p, "rotation:y", 0.05, 0.12)
	tw.tween_property(p, "position:y", ThraceRoad.BEAM_Y + 0.05, 0.22).set_trans(Tween.TRANS_BOUNCE)
	tw.tween_property(p, "rotation:y", 0.0, 0.4)
	hud._toast(tr("UI_35O_KUTUK"), Color("ffb45a"), 4.0)


func _spawn_log(buyuk := false) -> void:
	var n := Node3D.new()
	add_child(n)
	# Selin getirdiği köklü tomruk ya da çalı öbeği (düz silindir ve beş çubuktu)
	preload("res://scripts/level/karadan_kit.gd").suruntu(n, randf() < 0.65, randi() % 1000)
	var side := -1 if randf() < 0.5 else 1
	n.position = Vector3(-62.0, ThraceRoad.WATER_Y + 0.05, side * 4.8 + randf_range(-0.4, 0.4))
	n.rotation.y = randf_range(-0.4, 0.4)
	if buyuk:
		n.scale = Vector3.ONE * 1.6
		n.position.x = -44.0
		_log_t = maxf(_log_t, 16.0)      # ardından gelen küçük kütük ona binmesin
	_logs.append({"n": n, "v": 4.2 if buyuk else 3.6, "vz": 0.0, "tz": n.position.z, "side": side, "pushed": false, "warned": false, "t": 0.0, "buyuk": buyuk})


## Sırıkçı uzanır, kancayla kütüğü sehpa ayağından açıklığa iter (iki sehpanın arasından geçer)
func _pole_push(lg: Dictionary) -> void:
	lg["pushed"] = true
	logs_pushed += 1
	var man: Person = _pole_men[0 if int(lg["side"]) < 0 else 1] if _pole_men.size() == 2 else null
	if not lg.get("buyuk", false):      # büyüğü sırık döndüremez
		lg["tz"] = float(lg["side"]) * 3.2
		lg["vz"] = 2.0
		lg["v"] = 2.6
	var n: Node3D = lg["n"]
	if man:
		# Kanca kütüğe uzanır, adam ileri abanır, sonra geri çekilir
		man.set_meta("pole_tgt", n.global_position + Vector3(0, 0.3, 0))
		get_tree().create_timer(0.8, false).timeout.connect(func():
			if is_instance_valid(man):
				man.remove_meta("pole_tgt"))
	get_tree().create_timer(0.35, false).timeout.connect(func():
		if is_instance_valid(n):
			Vfx.dust(self, n.global_position + Vector3(0, 0.3, 0), 0.4)
			Audio.sfx("splash", -6.0, 1.2))



## Hedef noktası (dere yukarısında su ya da kütük)
func _pole_tgt(pm: Person) -> Vector3:
	return pm.get_meta("pole_tgt", Vector3(pm.global_position.x - 2.9, ThraceRoad.WATER_Y + 0.12, pm.global_position.z))


## Kancalı sırık: iki elle kavranan alet (Items "two": manivela tutuşu), her karede hedefe döner. Eskiden sahnede ayrı bir çubuktu,
## gizli bebeğin bileğini izliyordu: görünen eller boşlukta, sırık belin yanından geçiyordu.
func _make_pole(pm: Person) -> Node3D:
	var t := pm.give_tool("handspike", {"aim": _pole_tgt(pm), "aim_world": true})
	if t == null:
		return null
	for g in t.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).visible = false      # manivelanın kendisi görünmez, tutuş noktaları kalır
	var kol := Node3D.new()
	kol.name = "Sirik"
	t.add_child(kol)
	Mutfak.direkler(kol, [[Vector3(0, 0, -0.2), Vector3(0, 0, 3.3), 0.025]], Color("8a6a42"), 351)
	Mutfak.direkler(kol, [[Vector3(0, 0, 3.22), Vector3(0, 0, 3.4), 0.032, 0.1], [Vector3(0, 0, 3.33), Vector3(0, -0.09, 3.38), 0.013],
			[Vector3(0, -0.085, 3.385), Vector3(0, -0.11, 3.28), 0.011, 0.03]], Color("4a4644"), 352)
	return t


var _leg_ring_t := 0.0


func _process(delta: float) -> void:
	if is_instance_valid(_at):
		_at_adim(delta)
	# Köprü ve çamurda düşüşe kendi döngüleri bakar; geri dönüp dereye inen yokuşta ve konakta da kurtarılır
	if phase in ["slope", "night"] and not _falling and not player.frozen and not player.pinned:
		_check_fall()
	# Akıntı sehpa ayaklarına çarpar: ayakların dibinde aralıklı köpük halkası (yayma P4; eskiden durgun beyaz disk)
	_leg_ring_t -= delta
	# 3. tur: yalnız oyuncu köprüye yakınken (26 m) ve seyrek: saniyede en çok ~2 halka (her biri 1,1 sn yaşar)
	if _leg_ring_t <= 0.0 and phase in ["intro", "bridge", "crossing"] and Vector2(player.global_position.x, player.global_position.z).length() < 26.0:
		_leg_ring_t = 0.55
		var tz: float = ThraceRoad.TRESTLES[randi() % 4]
		var sx := -1.6 if randf() < 0.5 else 1.6
		Vfx.water_ring(level, Vector3(sx + 0.25, ThraceRoad.WATER_Y + 0.02, tz), ThraceRoad.WATER_Y + 0.02, 0.2, 0.75, 1.1, 0.4)
	for k in mini(_pole_men.size(), _poles.size()):
		if _poles[k] != null and is_instance_valid(_poles[k]):
			_poles[k].set_meta("tool_aim", _pole_tgt(_pole_men[k]))


# ---- dereye düşüş

var _falling := false


## Köprüden ya da kıyıdan dereye inen oyuncu (su yüzünün altına inince) akıntıya kapılır; dere kıvrılır ve genişler,
## yatağın yeri haritadan (ThraceRoad.derede)
func _check_fall() -> bool:
	if ThraceRoad.derede(player.global_position):
		_fall_in()
		return true
	return false


func _fall_in() -> void:
	if _falling:
		return
	_falling = true
	swept += 1
	print("SWEPT %d" % swept) if GameState.autotest else null
	player.frozen = true
	hud.set_prompt("")
	hud.set_red_progress(0.0)
	_ghost.visible = false
	# Çamur evresinde düşen karşı kıyıdan çekilir, arabanın yanına döner (dik kıyıdan çıkılmıyor, bölüm bitmiyordu)
	var camur := phase == "mud"
	var tutus := player.free_hold
	var el_gizli := not player._hand_shown
	var olcer := meter.enabled
	meter.enabled = false
	var lost := _carry_plank != null
	_drop_carried()
	if camur and is_instance_valid(_held):
		_held.visible = false      # demet kurtarma boyunca görünmez, sonra yine elde (demetler sayılı)
	var start := player.global_position
	var dz := ThraceRoad.dere_z(start.x)      # dere köprüden uzakta kıvrılır
	# Hangi kıyıdan çekilir: köprüde yakın, çamurda karşı; yokuşta ve konakta düştüğü yan
	var yan := 1.0 if camur or (phase != "bridge" and start.z > dz) else -1.0
	var water := Vector3(start.x - 0.4, ThraceRoad.WATER_Y - 0.6, clampf(start.z, dz - 6.0, dz + 6.0))
	# Suya giriş (yayma P4): sıçrama, halkalar, damlalar; eller boşalır (eskiden toz bulutu ve ses)
	Vfx.water_entry(self, Vector3(start.x, ThraceRoad.WATER_Y, start.z), ThraceRoad.WATER_Y, 1.6)
	player.stow_hands(true)
	player.hurt(10.0, Vector3.INF, true)
	var tw := create_tween()
	tw.tween_property(player, "global_position", water, 0.45)
	tw.tween_property(player, "global_position", water + Vector3(12.0, 0.2, ThraceRoad.dere_z(water.x + 12.0) - ThraceRoad.dere_z(water.x)), 2.6).set_trans(Tween.TRANS_SINE)
	var ring_t := 0.0
	while tw.is_running():
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		ring_t -= get_process_delta_time()
		if ring_t <= 0.0:
			ring_t = 0.3
			Vfx.water_ring(self, player.global_position, ThraceRoad.WATER_Y, 0.3, 1.8, 1.4, 0.6)
	if el_gizli:
		player.show_remote(true)      # hey-yap'ta gizli olan sağ el ipi tutar
	# Kıyıdan ip atılır (köprüde yakın, çamurda karşı kıyı): kıyıdaki kazıktan oyuncunun iki eline
	var bx := water.x + 13.0
	var bd := ThraceRoad.dere_z(bx)
	var bz := bd + 9.6 * yan
	while absf(bz - bd) < 45.0 and ThraceRoad.ground_y(bx, bz) < ThraceRoad.WATER_Y + 1.0:      # koyda kıyı daha geride
		bz += yan * 0.4
	var bank := Vector3(bx, ThraceRoad.ground_y(bx, bz) + 0.1, bz)
	var kz := _gy(Vector3(bx + 0.4, 0, bz + yan * 0.9))      # ipin bağlı olduğu kazık (ucu havada duruyordu)
	var kazik := Node3D.new()
	add_child(kazik)
	Mutfak.direkler(kazik, [[kz + Vector3(0, -0.2, 0), kz + Vector3(0.05, 0.95, 0), 0.07]], Color("6a4a2c"), 353)
	var rope := _tube_node(Color("c8b080"))
	player.face(bank + Vector3(0, 0.6, 0))           # ip önden gelsin (yandan gelince kameranın dibinden geçiyordu)
	var swim_rope := func() -> void:
		var hl := Vector3(-0.12, -0.16, -0.58)
		var hr := Vector3(0.1, -0.19, -0.5)
		player.hold_both(hl, hr)
		var a := kz + Vector3(0.03, 0.72, 0)
		var f := _fists()
		var b: Vector3 = f[0]
		# Elden çıkan parça kameradan en az 25-60 cm önde ve aşağıda: önce önde suya yakın bir noktaya, oradan kıyıya
		var lead := player.camera.to_global(Vector3(-0.1, -0.45, -0.95))
		var pts: Array = Stage.sag_points(a, lead, 0.25 * clampf(a.distance_to(lead) / 10.0, 0.2, 1.0), 8)
		pts.append_array([b, f[1], player.camera.to_global(Vector3(0.25, -0.55, -0.7))])
		_tube(rope, pts, 0.017)
	swim_rope.call()
	hud.set_prompt(tr("UI_PROMPT35O_GRAB"))
	var t := 0.0
	while t < 6.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		player.global_position += Vector3(0.5, 0, 0) * get_process_delta_time()
		swim_rope.call()
		if Input.is_action_just_pressed("interact") or (GameState.autotest and t > 0.6):
			break
	hud.set_prompt("")
	var t2 := 0.0
	while t2 < 1.7:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t2 += get_process_delta_time()
		player.global_position = player.global_position.lerp(bank, minf(1.0, get_process_delta_time() * 2.5))
		swim_rope.call()
	await hud.fade_to(1.0, 0.3)      # aşağıdaki kıyıdan köprü başına kararmada (göz önünde ışınlanıyordu)
	rope.queue_free()
	kazik.queue_free()
	player.release_both()
	player.stow_hands(false)
	# Süre bittiyse ya da söz bitmeden bitecekse kurtarma sözü söylenmez: "Vakit doldu, konvoy geldi!" onun sesini
	# beklerken düşüyordu (kalaslar neden gevşek, köprü neden kırıldı hiç söylenmiyordu)
	var soz := "D35O_D_FISHED" if lost else "D35O_T_SWEPT"
	if phase != "bridge" or _bridge_left > GameState.voice_len(hud.voice_stream(soz)) + 0.5:
		hud.bark("SPK_DULGER" if lost else "SPK_TOLGA", soz, 4.0)
	if camur:
		if el_gizli:
			player.show_remote(false)
		player.global_position = _gy(MUD_START) + Vector3(0, 0.1, 0)
		player.face(_front_wheel() + Vector3(0, 0.8, 0))
		if _carry and is_instance_valid(_held):
			_held.visible = true
			player.free_hold = tutus
			player.speed_mult = 0.7
		meter.phase = 0.0
		meter.enabled = olcer
	elif phase != "bridge":      # yokuş, konak: çıktığı kıyının üstüne
		player.global_position = _gy(Vector3(bx + 1.6, 0, bz + yan * 5.0)) + Vector3(0, 0.1, 0)
		meter.enabled = olcer
	else:
		# Köprü başına (yığının yanına) dönülür, yüz köprüye
		player.global_position = _gy(Vector3(1.2, 0, -11.2)) + Vector3(0, 0.1, 0)
		_face_bridge()
	hud.fade_to(0.0, 0.35)
	# Islak çıkış: giysiden damlar, ayak altında birikinti, ıslak ayak izleri
	Vfx.water_exit(player, func(x: float, z: float) -> float: return ThraceRoad.ground_y(x, z), 6.0)
	player.frozen = false
	_falling = false


## Bakışı yumuşakça noktaya çevirir (farenin o sıradaki hareketine eklenir); nokta zaten görüşteyse dokunmaz.
## kilitli: ardından bakış kilitli kalacak, her durumda tam noktaya (yükseliş açısı da) çevrilir
func _bak(p: Vector3, secs := 0.7, kilitli := false) -> void:
	var to := p - player.global_position
	var turn := wrapf(atan2(-to.x, -to.z) - player.rotation.y, -PI, PI)
	if kilitli:
		create_tween().tween_property(player.camera, "rotation:x", atan2(to.y - player.eye_height, Vector2(to.x, to.z).length()), secs) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	elif absf(turn) < 0.6:
		return
	var son := {"e": 0.0}
	var tw := create_tween()
	tw.tween_method(func(e: float) -> void:
		player.rotation.y += (e - float(son["e"])) * turn
		son["e"] = e, 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Yüz köprüye döner (açılışta ve dereden çıkınca)
func _face_bridge() -> void:
	player.face(Vector3(0, player.global_position.y, 0))


# ---- konvoy geçer

const MUD_START := Vector3(5.0, 0, 13.0)      # karşı kıyıda, konvoyun yolunun sağı

func _crossing() -> void:
	phase = "crossing"
	# Oyuncu kendi kurduğu köprüden kendi geçer (kararıp karşıda beliriyordu); konvoy o sırada köprünün başına yürür
	# (ilk 6 sn boş köprüye bakılıyordu) ve geçerken oyuncu yolun kenarından çevresine bakabilir
	level.mola(false)
	var s := CROSS_S0
	if GameState.autotest or not await _kopruden_gec():
		await hud.fade_to(1.0, 0.4)
		player.global_position = _gy(MUD_START) + Vector3(0, 0.05, 0)
		player.face(Vector3(0, 1.0, -6.0))
		urban.global_position = _gy(Vector3(-3.6, 0, S_MUD + 2.0))
		level.update_convoy(s)
		await hud.fade_to(0.0, 0.4)
	else:
		s = maxf(level.convoy_s, CROSS_S0)
		_bak(Vector3(0, 1.4, -6.0), 0.9)
	player.frozen = true
	player.free_look = true
	_sirada("SPK_DROVER", "D35O_DR_01", 4.0)      # köprü bitince söylenen iki sözün ardında 8 sn bekleyip düşüyordu
	var creaked := false
	while s < S_MUD:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		s += dt * 3.2
		level.update_convoy(s)
		level.spin_wheels(dt * 3.2)
		# Öndeki araba köprü ortasına gelince gevşek kalaslar gıcırdar
		var wz := s - 1.6
		if not creaked and wz > 0.0:
			creaked = true
			if loose >= 2:
				await _bridge_breaks(s)
			elif loose == 1:
				Audio.sfx("ship_haul", -2.0, 0.7)
				hud.bark("SPK_DULGER", "D35O_D_CREAK", 3.5)
	level.update_convoy(S_MUD)
	player.free_look = false


## Döner: oyuncu karşıya vardı mı (45 sn'de varmadıysa bölüm onu eskisi gibi karşıya alır)
func _kopruden_gec() -> bool:
	player.frozen = false
	Stage.approach(urban, _gy(Vector3(-3.6, 0, S_MUD + 2.0)), 0.0, 2.2, Vector3.ZERO, func(x: float, z: float) -> float: return ThraceRoad.road_y(x, z))
	var t := 0.0
	var seslendi := false
	var yer := _gy(MUD_START)
	while t < 45.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		if _falling or _check_fall():
			continue
		var dt := get_process_delta_time()
		t += dt
		if level.convoy_s < CROSS_S0:      # konvoy ayağa kalkar, köprünün başına yaklaşır
			level.update_convoy(minf(CROSS_S0, level.convoy_s + dt * 1.6))
			level.spin_wheels(dt * 1.6)
		hud.set_objective(tr("UI_OBJ35O_GEC"), yer + Vector3(0, 1.3, 0))
		var p := player.global_position
		if p.z > 9.0 and absf(p.x) > 3.2 and Vector2(p.x - yer.x, p.z - yer.z).length() < 6.0:
			break
		if t > 14.0 and not seslendi:
			seslendi = true
			IsDurumu.seslen(level.men, player)
	hud.set_objective("")
	return t < 45.0


func _bridge_breaks(s: float) -> void:
	broke = true
	slips += 1
	preload("res://scripts/ui/tutanak.gd").yaz("dere", 1.2)
	print("BRIDGE broke") if GameState.autotest else null
	# Kalas döner, teker dereye iner; herkes ipe
	var bad := -1
	for i in 6:
		if _plank_state[i] == "loose":
			bad = i
	var p: Node3D = level.planks[maxi(bad, 0)]
	var rest_rot: Vector3 = p.rotation
	var rest_pos: Vector3 = p.position
	var tw := p.create_tween()
	tw.tween_property(p, "rotation:x", 1.2, 0.4)
	tw.parallel().tween_property(p, "position:y", ThraceRoad.WATER_Y, 0.6)
	Audio.sfx("splash", 2.0, 0.8)
	Fx.trauma(0.5)
	level.update_convoy(s, 0.2)
	hud.bark("SPK_DULGER", "D35O_D_BREAK", 4.5, true)      # teker düşerken bağırır, süren sözü beklemez
	for m: Person in level.men:
		m.set_activity("lean")
	await get_tree().create_timer(3.5, false).timeout
	for m: Person in level.men:
		m.set_activity("")
	# Teker çıkarılır, kalas yeniden çakılır: konvoy bu açıklıktan artık sağlam kalasın üstünden geçer
	var fix := p.create_tween()
	fix.tween_property(p, "rotation", rest_rot, 0.8)
	fix.parallel().tween_property(p, "position", rest_pos, 0.8)
	Audio.sfx("ship_haul", -4.0, 1.2)
	await fix.finished
	level.update_convoy(s, 0.0)


# ================================================================ 2. çamur

var _bundles_needed := 3
var _bundles_set := 0
var _carry := false
var _held: Node3D
var _row := 0.0
var _row_g := 0.0        # arabanın göründüğü yer: çekiş 0,4 sn'ye yayılır (tek karede 1,5 m atlıyordu)
var _tension := 0
var _whip_t := -1.0
var _mud_t := 0.0
var _taken := 0


func _mud() -> void:
	phase = "mud"
	_bundles_needed = 4 if broke else 3
	_mud_t = 0.0
	player.frozen = false
	_bak(_front_wheel())
	player.stow_hands(true)        # 3. tur: çamurda eşya cepte (çalı demeti taşırken ve çekerken elde leblebi vardı)
	var hands_hidden := false
	hud.bark("SPK_URBAN", "D35O_U_01", 4.5)
	get_tree().create_timer(5.0, false).timeout.connect(func(): hud.bark("SPK_TOLGA", "D35O_T_MUD", 3.5))
	meter.enabled = true
	meter.phase = 0.0
	var bot_t := 0.0
	var bad_left := 3 if _variant() == "slip" else 0
	var bot_dere := _variant() == "slip"      # =slip: çamurda da bir kez dereye iner
	# Boş duran oyuncuya ip adamları seslenir; yine gelmezse Urban demeti kendi serer, ekip onsuz asılır
	var isi := IsDurumu.tak(self, {"ad": "camur", "say": func() -> int: return _bundles_set * 100 + int(_row),
		"bitti": func() -> bool: return _row >= ROW_GOAL, "iz": func() -> Array: return [_carry, _bundles_set, slips, _cekis_n],
		"yer": func() -> Vector3: return _front_wheel() if _carry or _bundles_set >= _bundles_needed else ThraceRoad.BUNDLES,
		"canli": func() -> bool: return phase == "mud" and not player.frozen and _okuz_hal != 1 and _whip_t < 0.0 and not hud.chain_busy(),
		"kademeler": [[14.0, func() -> void: IsDurumu.seslen(level.men, player)], [26.0, _ekip_calissin]], "tekrar": 9.0})
	while _row < ROW_GOAL:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		if _falling or _check_fall():
			continue
		var dt := get_process_delta_time()
		_mud_t += dt
		level.sink = 0.45 * minf(1.0, _mud_t / 30.0) if _bundles_set < _bundles_needed else level.sink
		level.update_convoy(S_MUD + _row_ilerle(dt))
		# Otomatik test: RowMeter kendiliğinden basar; demetler yerleşmeden çekmesin
		if GameState.autotest:
			meter.enabled = _bundles_set >= _bundles_needed
		_ritim(meter.enabled)
		if _okuz_hal == 0 and _row >= 6.0 and _row_g >= _row and _whip_t < 0.0:
			_okuz_coktu()
		if _okuz_hal == 1:
			_okuz_tick(dt)
			continue
		if _row >= 9.0 and _row < ROW_GOAL and not GameState.autotest:
			_agizda(dt)
		if not hands_hidden and _bundles_set >= _bundles_needed and not _carry:
			hands_hidden = true
			player.show_remote(false)      # hey-yap: eller görünmez (çeken ekip halatta)
		var wheel := _front_wheel()
		if _bundles_set < _bundles_needed:
			hud.set_objective(tr("UI_OBJ35O_BUNDLE") % [_bundles_set, _bundles_needed], wheel if _carry else ThraceRoad.BUNDLES + Vector3(0, 1.0, 0))
		else:
			hud.set_objective(tr("UI_OBJ35O_HEAVE") % [int(_row), int(ROW_GOAL)])
		var pr := ""
		if _carry and player.global_position.distance_to(wheel) < 2.4:
			pr = "UI_PROMPT35O_WHEEL"
		elif not _carry and _bundles_set < _bundles_needed and player.global_position.distance_to(_gy(ThraceRoad.BUNDLES)) < 2.6:
			pr = "UI_PROMPT35O_BUNDLE"
		hud.set_prompt(tr(pr) if pr != "" else "")
		if Input.is_action_just_pressed("jump"):
			meter.press()
		# Kopan halat: kamçı alanından çık
		if _whip_t >= 0.0:
			_whip_t -= dt
			if _whip_t < 0.0:
				_snap_resolve()
		if GameState.autotest:
			bot_t += dt
			if _bundles_set < _bundles_needed:
				if bot_t > 0.5:
					bot_t = 0.0
					if not _carry:
						player.global_position = _gy(ThraceRoad.BUNDLES + Vector3(-1.2, 0, 0)) + Vector3(0, 0.05, 0)
						_take_bundle()
					elif bot_dere:
						bot_dere = false
						player.global_position = _gy(Vector3(5.0, 0, 7.0))
					else:
						player.global_position = _gy(wheel + Vector3(signf(wheel.x) * 1.2, 0, -1.0)) + Vector3(0, 0.05, 0)
						_place_bundle()
			else:
				if _whip_t >= 0.0:
					player.global_position = _gy(Vector3(-5.5, 0, S_MUD + _row - 6.0)) + Vector3(0, 0.05, 0)
				elif bad_left > 0 and meter.phase > 0.25 and meter.phase < 0.45 and not meter._pressed_this:
					bad_left -= 1
					player.global_position = _gy(Vector3(-1.6, 0, S_MUD + _row - 0.5)) + Vector3(0, 0.05, 0)
					meter.press()
				else:
					player.global_position = _gy(Vector3(-5.5, 0, S_MUD + _row - 4.0)) + Vector3(0, 0.05, 0)
	if is_instance_valid(isi):
		isi.call("dur")
	meter.enabled = false
	_ritim(false)
	hud.set_prompt("")
	hud.set_objective("")
	hud.set_qte("")
	hud.bark("SPK_URBAN", "D35O_U_FREE", 3.5)
	# Teker çukurdan fırlar: çamur sıçrar, ip adamları sevinir
	for k in 3:
		Vfx.dust(self, _front_wheel() + Vector3(randf_range(-0.5, 0.5), 0.2, randf_range(-0.6, 0.4)), 1.0)
	Audio.sfx("splash", -4.0, 0.6)
	Fx.trauma(0.35)
	for i in level.men.size():
		if i % 3 == 0:
			level.men[i].emote("cheer")
	while _row_g < _row:      # son çekişin yolu
		await get_tree().process_frame
		if not get_tree().paused:
			level.update_convoy(S_MUD + _row_ilerle(get_process_delta_time()))
	await get_tree().create_timer(2.1, false).timeout
	player.frozen = true
	if hands_hidden:
		player.show_remote(true)
	# Eşya cepte kalır: yokuşta iki el fren ipinde (yokuş bitince çıkar). Burada çıkınca yokuş girişinde leblebi
	# bir an elde görünüyordu.


var _okuz_hal := 0             # 0: henüz değil, 1: çöktü, 2: kalktı
var _okuz: Ox
var _okuz_p := 0.0
var _okuz_t := 0.0
var _son_cekis := 0.0
var _agiz_soylendi := false


## Çekişin ortasında arabaya koşulu öküz dizlerinin üstüne çöker: araba durur, oyuncu yanına gidip boyunduruğa omuz verir.
## Oyuncu gitmezse on altı saniye sonra ip adamları kaldırır.
func _okuz_coktu() -> void:
	_okuz_hal = 1
	_okuz_p = 0.0
	_okuz_t = 0.0
	meter.bekle = true
	var en := INF
	for o: Ox in level.oxen:
		var u := absf(o.global_position.z - level.wagons[0].global_position.z) + (0.0 if signf(o.global_position.x) == signf(player.global_position.x) else 0.5)
		if u < en:
			en = u
			_okuz = o
	_okuz.lie(true)
	_okuz.bellow()
	Audio.sfx("land_thud", -2.0, 0.6)
	Vfx.dust(self, _okuz.global_position, 0.8)


func _okuz_tick(dt: float) -> void:
	_okuz_t += dt
	var yer := _okuz.global_position + Vector3(0, 0.9, 0)
	hud.set_objective(tr("UI_OBJ35O_OKUZ"), yer)
	var yakin := Vector2(player.global_position.x - yer.x, player.global_position.z - yer.z).length() < 2.6
	hud.set_prompt(tr("UI_PROMPT35O_OKUZ") if yakin and _okuz_p < 1.0 else "")
	if (yakin and Input.is_action_pressed("interact")) or GameState.autotest:
		_okuz_p += dt / 1.6
		if fmod(_okuz_p, 0.34) < dt / 1.6:
			Audio.sfx("ship_haul", -8.0, 1.1)
			player.shake(0.12)
	else:
		_okuz_p = maxf(0.0, _okuz_p - dt * 0.4)
	hud.set_red_progress(clampf(_okuz_p, 0.0, 1.0) if yakin else 0.0)
	var yardim := _okuz_t > 16.0
	if yardim and _okuz_t - dt <= 16.0:
		Audio.sfx("heave_shout", -4.0)
		for m: Person in level.men:
			if m.global_position.distance_to(_okuz.global_position) < 6.0:
				m.set_activity("lean")
	if _okuz_p < 1.0 and _okuz_t < 17.5:
		return
	_okuz_hal = 2
	_okuz.lie(false)
	_okuz.bellow()
	_men_idle()
	meter.bekle = false
	meter.phase = 0.0
	hud.set_red_progress(0.0)
	hud.set_prompt("")


## Son üç metre çukurun ağzı: iki çekiş arasında uzun durulursa araba geri kayar; Urban da halata girer
func _agizda(dt: float) -> void:
	_son_cekis += dt
	if not _agiz_soylendi:
		_agiz_soylendi = true
		meter.say(tr("UI_35O_GERI"), Color("ffb45a"), 3.0)
		var adam: Person = level.men[1] if level.men.size() > 1 else null
		if adam:
			Stage.approach(urban, _gy(adam.global_position + Vector3(signf(adam.global_position.x) * 0.9, 0, 0.9)), 0.0, 2.6, Vector3.ZERO,
				func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y)
	if _son_cekis > 3.2:
		_row = maxf(9.0, _row - dt * 0.22)
		_row_g = minf(_row_g, _row)
		if fmod(_son_cekis, 1.0) < dt:
			Audio.sfx("wood_creak", -10.0, 0.7)


## Öndeki arabanın oyuncudan yana tekeri (araba artık katı: yalnız sol teker sayılsa bütün konvoy dolaşılırdı)
func _front_wheel() -> Vector3:
	var w: Node3D = level.wagons[0]
	# G30: kağnı modelinde tekerlek yeri arabanın metasında (iki tekerlekli, dingil ortada)
	var o: Vector3 = w.get_meta("on_teker", Vector3(-1.2, 0.0, 1.6))
	o.x = absf(o.x) if player.global_position.x > w.global_position.x else -absf(o.x)
	return w.global_position + o


## Çekişin yolunu görünüşe yayar: 1,5 m 0,4 sn'de; tekerler onunla döner
func _row_ilerle(dt: float) -> float:
	var once := _row_g
	_row_g = move_toward(_row_g, _row, dt * 3.75)
	level.spin_wheels(_row_g - once)
	return _row_g


## Ritim göstergesi açıkken Space yalnız halatı çeker, zıplatmaz (Player.ritim_tusu varsa; ortak_istek.md)
func _ritim(on: bool) -> void:
	if "ritim_tusu" in player:
		player.set("ritim_tusu", on)


func _take_bundle() -> void:
	if _carry or _taken >= 6:
		return
	var b := level.bundle_node(5 - _taken)
	if b:
		b.visible = false
		if b.has_meta("body") and is_instance_valid(b.get_meta("body")):
			(b.get_meta("body") as Node).queue_free()
	_taken += 1
	_carry = true
	_held = Node3D.new()
	player.camera.add_child(_held)
	_held.position = Vector3(-0.25, -0.45, -0.8)
	player.free_hold = Vector3(-0.25, -0.36, -0.72)       # çalı demeti sol elde (havada asılıydı)
	Props.cyl(_held, 0.28, 1.2, Vector3.ZERO, Color("7a6a3a"), Vector3(0, 0, 80), 7)
	Props.strip_outlines(_held)
	if EsyaModel.k38_el(_held, "cali_demeti", Transform3D(Basis(Vector3.BACK, deg_to_rad(80.0)) * Basis.from_scale(Vector3(0.95, 0.9, 0.95)), Vector3.ZERO)) != null:      # G38
		player.free_hold = Vector3(-0.25, -0.24, -0.74)      # el demetin üstünde (içinde kalıyordu)
	player.speed_mult = 0.7
	Audio.sfx("land_pot", -10.0, 0.8)


func _place_bundle() -> void:
	if not _carry:
		return
	_carry = false
	_held.queue_free()
	player.free_hold = Vector3.INF
	player.speed_mult = 1.0
	_demet_ser()


## Demet tekerin önüne serilir
func _demet_ser() -> void:
	_bundles_set += 1
	var w := _front_wheel()
	var at := Vector3(w.x + randf_range(-0.2, 0.2), ThraceRoad.ground_y(w.x, w.z + 0.9) + 0.08, w.z + 0.7 + _bundles_set * 0.15)
	var yer := Node3D.new()
	add_child(yer)
	var dal: Array = []
	for k in 7:
		var da := randf() * TAU
		var dm := at + Vector3(randf_range(-0.35, 0.35), -0.02 + 0.012 * k, randf_range(-0.25, 0.25))
		dal.append([dm - Vector3(cos(da), 0, sin(da)) * 0.6, dm + Vector3(cos(da), 0.03, sin(da)) * randf_range(0.4, 0.75), randf_range(0.012, 0.026), 0.04])
	# G38: elden inen demet tekerin önüne serilir (dört düz çubuk beliriyordu)
	EsyaModel.k38_el(yer, "cali_demeti", Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(randf_range(-20, 20)), PI * 0.5)) * Basis.from_scale(Vector3(0.6, 0.95, 1.2)), at))
	preload("res://scripts/level/mutfak.gd").direkler(yer, dal, Color("6e5c38"), _bundles_set)
	Audio.sfx("land_pot", -6.0, 0.6)
	if _bundles_set >= _bundles_needed:
		level.sink = maxf(0.15, level.sink - 0.2)
		meter.phase = 0.0


func _on_stroke(good: bool) -> void:
	match phase:
		"mud":
			_heave(good)


func _heave(good: bool) -> void:
	if _whip_t >= 0.0 or _okuz_hal == 1:      # öküz yerdeyken koşum yürümez, zamansız çekiş de sayılmaz
		return
	if _bundles_set < _bundles_needed or not good:
		# Demetsiz ya da kırmızıda: geri kayar; kırmızıda halat gerilir
		slips += 1
		print("SLIP %d" % slips) if GameState.autotest else null
		_row = maxf(0.0, _row - 1.0)
		Audio.sfx("land_thud", -6.0, 0.6)
		# Halatı koparan üçüncü çekişte yalnız "HALAT! Yana!": "Zamansız çektin" sözünün (3,6 sn) ardına düşüyor, 0,8 sn'lik
		# kaçma süresi çoktan bitmiş oluyordu
		if good or _tension < 2:
			hud.bark("SPK_URBAN", "D35O_U_SLIP" if _bundles_set < _bundles_needed else "D35O_U_SLIP_TIME", 2.5)
		if not good:
			_tension += 1
			if _tension == 2:
				hud.bark("SPK_URBAN", "D35O_U_ROPE", 3.0)
			if _tension >= 3:
				_tension = 0
				_whip_t = 0.8
				hud.set_qte(tr("UI_HINT35O_SNAP"))
				hud.bark("SPK_URBAN", "D35O_U_SNAP", 2.0, true)
				Audio.sfx("kick_metal", 0.0, 0.5)
		return
	_cekis_n += 1
	_cekis(1.5 if level.sink < 0.44 else 1.0)


var _cekis_n := 0              # oyuncunun yerinde çektiği (boş durup durmadığı buradan anlaşılır)
var _usta_tasiyor := false


## Oyuncu boş duruyor: demetler eksikse Urban yığından bir demet alıp tekerin önüne serer; tamamsa ekip onsuz asılır (araba
## yarım adım yürür)
func _ekip_calissin() -> void:
	if phase != "mud" or _usta_tasiyor or _whip_t >= 0.0 or _okuz_hal == 1:
		return
	if _bundles_set >= _bundles_needed:
		_cekis(0.75)
		return
	_usta_tasiyor = true
	var gz := func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y
	await Stage.approach(urban, _gy(ThraceRoad.BUNDLES), 1.2, 2.2, Vector3.ZERO, gz)
	var b := level.bundle_node(5 - _taken) if _taken < 6 else null
	if b:
		b.visible = false
		_taken += 1
	await Stage.approach(urban, _front_wheel(), 1.4, 1.7, Vector3.ZERO, gz)
	if phase == "mud" and _bundles_set < _bundles_needed:
		_demet_ser()
	_usta_tasiyor = false


## Ekip birlikte asılır: araba step kadar yürür
func _cekis(step: float) -> void:
	_son_cekis = 0.0
	_row += step
	if _row >= 9.0:
		Audio.sfx("heave_shout", -4.0, randf_range(0.96, 1.04))
		Fx.trauma(0.2)
	for m: Person in level.men:
		m.set_activity("lean")
	if _row >= 9.0 and urban.global_position.distance_to(level.wagons[0].global_position) < 7.0:
		urban.set_activity("lean")
	get_tree().create_timer(0.6, false).timeout.connect(_men_idle)
	for o: Ox in level.oxen:
		if randf() < 0.3:
			o.bellow()
	Vfx.dust(self, _front_wheel(), 0.5)
	Audio.sfx("ship_haul", -6.0, 0.9)
	if int(_row / 1.5) == 2:
		hud.bark("SPK_URBAN", "D35O_U_HEAVE", 3.0)


func _men_idle() -> void:
	for m: Person in level.men:
		if is_instance_valid(m) and phase == "mud":
			m.set_activity("")
	urban.set_activity("")


## Halat koptu: kamçı alanındaysan (öndeki arabanın yanı) −20 can ve yere düşersin; 6 sn kayıp
func _snap_resolve() -> void:
	snaps += 1
	print("ROPE_SNAP %d" % snaps) if GameState.autotest else null
	hud.set_qte("")
	var w: Node3D = level.wagons[0]
	var p := player.global_position
	if absf(p.x - w.global_position.x) < 3.0 and absf(p.z - w.global_position.z) < 4.5:
		player.hurt(20.0, w.global_position)
		player.stagger(1.5)
	else:
		hud.bark("SPK_TOLGA", "D35O_T_SNAP", 3.5)
	for m: Person in level.men:
		m.set_activity("fall")
	await get_tree().create_timer(6.0, false).timeout
	for m: Person in level.men:
		m.set_activity("")


# ================================================================ 3. yokuş

var _post := 1
var _red_r := 0.0
var _red_l := 0.0
var _tight_warned := false
var _brake_rope: MeshInstance3D
var _brake_coil: MeshInstance3D       # ipin artan ucu: oyuncunun ayağının dibinde kangal
var _brake_held := false
var _brake_near: MeshInstance3D       # kazıktan ellere ve kangala giden yakın parça (ince ağ)


## Fren ipi (yayma P4): arabanın arka dingilinden kazığa gelir, kazığa sarılır (volta), oradan oyuncunun iki eline,
## ellerden ayağının dibindeki kangala iner. E basılıyken eller geri çeker, ip gerilir (sarkma azalır). Aktarmada ip
## elden bırakılır: kazıktan yere, kangala yatar. Eskiden kazıktan arabaya giden ince düz çizgi seçilmiyordu, oyuncunun
## elinde leblebi kutusu duruyordu.
func _brake_lay(held: bool, squeeze: bool) -> void:
	if not is_instance_valid(_brake_rope):
		return
	var rear: Node3D = level.wagons[5]
	var axle := rear.to_global(rear.get_meta("arka_dingil", Vector3(0, 0.55, -0.95)) as Vector3)
	var post := _post_pos()
	var to_w := Vector3(axle.x - post.x, 0, axle.z - post.z).normalized()
	var pp := player.global_position
	var to_p := Vector3(pp.x - post.x, 0, pp.z - post.z).normalized()
	var w_in := post + to_w * 0.27 + Vector3(0, 0.98, 0)
	var w_out := post + to_p * 0.27 + Vector3(0, 1.22, 0)
	var pts: Array = Stage.sag_points(axle, w_in, 0.05 if squeeze else 0.22, 10)
	if held:
		var back := 0.07 if squeeze else 0.0
		var hl := Vector3(-0.17, -0.17 - back * 0.4, -0.6 + back)
		var hr := Vector3(0.06, -0.2 - back * 0.4, -0.5 + back)
		player.hold_both(hl, hr)
		var f := _fists()
		var l: Vector3 = f[0]
		var r: Vector3 = f[1]
		# Kangal önde, oyuncuyla kazık arasında yerde (bakış alanında)
		var right := player.camera.global_transform.basis.x
		right.y = 0.0
		var cp := pp.lerp(post, 0.5) + right.normalized() * 0.3
		cp.y = ThraceRoad.ground_y(cp.x, cp.z)
		if is_instance_valid(_brake_coil):
			_brake_coil.global_position = cp
		var below := r + (r - l).normalized() * 0.1 + Vector3(0, -0.3, 0)
		var pts_near: Array = Stage.sag_points(w_out, l, 0.02 if squeeze else 0.1, 6)
		pts_near.append_array([r])
		pts_near.append_array(Stage.sag_points(r, cp + Vector3(0, 0.1, 0), 0.0, 1).slice(1))
		pts_near.insert(pts_near.size() - 1, below)
		_tube(_brake_near, pts_near)
	else:
		player.release_both()
		var g0 := post + to_p * 0.45
		g0.y = ThraceRoad.ground_y(g0.x, g0.z) + 0.04
		var cp: Vector3 = _brake_coil.global_position if is_instance_valid(_brake_coil) else g0
		_tube(_brake_near, [w_out, g0, cp + Vector3(0, 0.06, 0)])
	Stage.rope_to(_brake_rope, pts)


## Yakın plan ip (yayma P4, 2. tur): kameraya yarım metre yakında Stage.rope'un altı köşeli, dış çizgili, şeritli
## borusu katlanmış karton cetvel gibi görünüyordu. Bu ağ ince (yarıçap 1,6 cm = çap 3,2 cm), 10 köşeli, yumuşak
## gölgeli, dış çizgisiz; burgu yalnız köşe renginde hafif sarmal bir ton farkı. Noktalar dünya koordinatı.
func _tube_node(col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.set_meta("no_walk", true)
	mi.set_meta("tube_col", col)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = ThraceRoad.tube_material()
	add_child(mi)
	return mi


func _tube(mi: MeshInstance3D, pts: Array, r := 0.016) -> void:
	if not is_instance_valid(mi) or pts.size() < 2:
		return
	# Uçlar ve ara noktalar 5 mm'den az oynadıysa ağ yeniden kurulmaz (Stage.rope_to gibi)
	var last: Array = mi.get_meta("tube_pts", [])
	if last.size() == pts.size():
		var same := true
		for i in pts.size():
			if (last[i] as Vector3).distance_squared_to(pts[i]) > 0.000025:
				same = false
				break
		if same:
			return
	mi.set_meta("tube_pts", pts.duplicate())
	mi.mesh = ThraceRoad.tube_mesh(pts, r, mi.get_meta("tube_col", Color("c8b080")))


## Oyuncunun iki yumruğunun içi (avuçtaki eşya yuvası): ip buradan geçer. [sol, sağ]
func _fists() -> Array:
	var l: Vector3 = player.free_rig.socket.global_position if player.free_rig and player.free_rig.socket else player.camera.to_global(Vector3(-0.15, -0.17, -0.6))
	var r: Vector3 = player.rig.socket.global_position if player.rig and player.rig.socket else player.camera.to_global(Vector3(0.06, -0.2, -0.5))
	var up := player.camera.global_transform.basis.y * 0.035      # avucun ortası (yuva avuç tabanında)
	return [l + up, r + up]


func _slope() -> void:
	phase = "slope_intro"
	if is_instance_valid(_held):          # çamur bitti: elde kalan demet bırakılır (yokuşta sağ altta asılı kalıyordu)
		_held.queue_free()
		_carry = false
		player.free_hold = Vector3.INF
		player.speed_mult = 1.0
	await hud.fade_to(1.0, 0.6)
	level.make_afternoon()
	await hud.card([[tr("UI_CH35O_SLOPE"), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	var s := S_SLOPE0
	level.sink = 0.0
	level.update_convoy(s)
	player.global_position = _gy(ThraceRoad.POST1 + Vector3(0.8, 0, -1.2)) + Vector3(0, 0.05, 0)
	player.face(_gy(Vector3(0, 0, 70)) + Vector3(0, 1.0, 0))
	urban.global_position = _gy(Vector3(6.4, 0, 46.5))
	_brake_rope = Stage.rope(self, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.022, Color("c8b080"))
	_brake_near = _tube_node(Color("c8b080"))
	_brake_coil = _tube_node(Color("c8b080"))
	_brake_coil.mesh = ThraceRoad.tube_mesh(ThraceRoad.coil_points(0.28, 3.5, 0.018), 0.017, Color("c8b080"))
	_brake_lay(true, false)
	await hud.fade_to(0.0, 0.6)
	# İp eldeyken anlatılır: konvoy yürümeye başlamıştır, tümsekler sözden sonra gelir (12 sn donuk dinleniyordu)
	phase = "slope"
	hud.soz_akisi([["SPK_URBAN", "D35O_U_SLOPE"], ["SPK_TOLGA", "D35O_T_SLOPE"]], {"is": true})
	player.frozen = true
	# Konuşma bakışı Urban'a çevirip orada bırakıyordu: 30 sn boyunca konvoy sağ kenarda, ibre Urban'ın yüzünde, gelen
	# Karaca Bey görüş dışında kalıyordu
	_bak(_gy(Vector3(0, 0, 70)) + Vector3(0, 1.0, 0), 0.7, true)
	balance.visible = true
	balance.show_keys = false
	balance.value = 0.0
	var t := 0.0
	var bump_t := 3.5
	_karaca_gecti = false
	_urktu = false
	var transfer_t := -1.0
	var slips_before := slips
	var smoke_t := 0.0
	while t < SLOPE_TIME and s < S_SLOPE1:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		if hud.chain_busy() and _post == 1 and t < 0.5 and not GameState.autotest:
			# Urban anlatırken konvoy durur, ip gergindir: oyuncu ipi ve ibreyi dener, kırmızıya giremez
			balance.value = clampf(balance.value + (-0.5 if Input.is_action_pressed("interact") else 0.22) * dt, -0.6, 0.6)
			_brake_lay(true, Input.is_action_pressed("interact"))
			hud.set_objective(tr("UI_OBJ35O_BRAKE"), _post_pos() + Vector3(0, 1.4, 0))
			continue
		t += dt
		_yokus_t = t
		# İbre: yerçekimi sağa iter; E basılıyken sola (sık)
		var holding := Input.is_action_pressed("interact")
		if GameState.autotest:
			holding = balance.value > 0.0
		if transfer_t >= 0.0:
			# Aktarma sırasında fren tutulamaz: ibre kırmızıya girmez (oyuncu ipi taşırken, elinden bir şey gelmezken
			# kayıp günü kaybediyordu)
			holding = false
			balance.value = minf(balance.value + 0.18 * dt, 0.7)
			bump_t = maxf(bump_t, 1.0)
		else:
			balance.value += (0.22 + randf_range(-0.1, 0.1)) * dt
			if holding:
				balance.value -= 0.6 * dt
				smoke_t -= dt
				if smoke_t <= 0.0:
					smoke_t = 0.35
					Vfx.dust(self, _post_pos() + Vector3(0, 0.8, 0), 0.15)
		bump_t -= dt
		if bump_t <= 0.0:
			# Dibe yaklaşınca yol bozulur: tümsekler sıklaşır, Urban gelip ipin ucuna girer
			bump_t = randf_range(3.0, 5.0) if s < S_SLOPE1 - 18.0 else randf_range(2.2, 3.2)
			balance.value += 0.28
			Audio.sfx("land_thud", -14.0, 0.8)
		balance.value = clampf(balance.value, -1.2, 1.2)
		s += (0.85 + 0.55 * balance.value) * dt
		level.update_convoy(s)
		if s > S_SLOPE1 - 18.0 and _post == 2 and not _urban_ipte:
			_urban_ipte = true
			_urban_ipe()
		level.spin_wheels((0.85 + 0.55 * balance.value) * dt)
		_brake_lay(transfer_t < 0.0, holding)
		# Karaca Bey gelir: at 8,5. sn'de yola çıkar, sözleri 11,5'te başlar (üç söz 16-19 sn sürer: 30. sn'deki kazık
		# aktarmasından önce biter); atın ürkmesi 17. sn'de ibreyi bir kez sert iter
		if not _karaca_gecti and t > 8.5:
			_karaca_gecti = true
			_karaca()
		# Aktarma
		if _post == 1 and t > 30.0 and transfer_t < 0.0:
			transfer_t = 0.0
			hud.bark("SPK_URBAN", "D35O_U_POST", 3.0)
			player.frozen = false
		if transfer_t >= 0.0:
			transfer_t += dt
			var near := player.global_position.distance_to(_gy(ThraceRoad.POST2)) < 2.0
			hud.set_objective(tr("UI_OBJ35O_POST") % maxi(0, ceili(6.0 - transfer_t)), ThraceRoad.POST2 + Vector3(0, 1.4, 0))
			hud.set_prompt(tr("UI_PROMPT35O_POST") if near else "")
			var bot_go := GameState.autotest and transfer_t > (8.0 if _variant() == "slip" else 2.5)
			if bot_go:
				player.global_position = _gy(ThraceRoad.POST2 + Vector3(0.8, 0, -1.0)) + Vector3(0, 0.05, 0)
				near = true
			if (near and Input.is_action_just_pressed("interact")) or bot_go or transfer_t > 10.0:
				_post = 2
				transfer_t = -1.0
				player.frozen = true
				if not near:      # süre doldu: ip onu kazığa çeker (nerede duruyorsa orada donup kalıyordu)
					var yer := _gy(ThraceRoad.POST2 + Vector3(0.8, 0, -1.0)) + Vector3(0, 0.05, 0)
					create_tween().tween_property(player, "global_position", yer, clampf(player.global_position.distance_to(yer) / 8.0, 0.3, 1.2))
				_bak(_gy(Vector3(0, 0, 76.0)) + Vector3(0, 1.0, 0), 0.7, true)      # bundan sonra yine kilitli: konvoya dönük olsun
				hud.set_prompt("")
				Audio.sfx("ship_haul", -6.0, 1.1)
		else:
			hud.set_objective(tr("UI_OBJ35O_BRAKE"), _post_pos() + Vector3(0, 1.4, 0))
		# Kırmızı bölgeler
		if balance.value > 0.8:
			_red_r += dt
			if _red_r > 0.3 and _red_r - dt <= 0.3:
				hud.bark("SPK_URBAN", "D35O_U_RUN", 2.0)
			if _red_r >= 1.0:
				await _slide(s)
		else:
			_red_r = 0.0
		if balance.value < -0.8:
			_red_l += dt
			if _red_l >= 1.5:
				_red_l = 0.0
				for o: Ox in level.oxen:
					o.bellow()
				if not _tight_warned:
					_tight_warned = true
					hud.bark("SPK_URBAN", "D35O_U_TIGHT", 3.0, true)      # ipten önceki tek uyarı: sohbeti beklemez
					balance.value = 0.0
				else:
					slips += 1
					snaps += 1
					print("ROPE_SNAP %d" % snaps) if GameState.autotest else null
					hud.bark("SPK_URBAN", "D35O_U_SNAP", 2.5, true)
					await _slide(s)
		else:
			_red_l = 0.0
	# Sona
	var tw := create_tween()
	# W20 (#64): süre yola göre (ibre hep geride kalınca konvoy kalan 20–30 m'yi 2 sn'de "uçuyordu")
	tw.tween_method(func(v: float): level.update_convoy(v), s, S_SLOPE1, maxf(2.0, (S_SLOPE1 - s) / 3.0))
	await tw.finished
	balance.visible = false
	hud.set_objective("")
	hud.set_prompt("")
	_brake_rope.queue_free()
	if is_instance_valid(_brake_near):
		_brake_near.queue_free()
	player.stow_hands(false)          # çamurdan beri cepteydi
	if is_instance_valid(_brake_coil):
		_brake_coil.queue_free()
	player.release_both()
	_karaca_kaldir()
	urban.set_activity("")
	for i in level.men.size():
		if i % 3 == 1:
			level.men[i].emote("cheer")
	if slips == slips_before:
		hud.bark("SPK_URBAN", "D35O_U_SLOPE_OK", 4.0)       # yokuşta tek kayma yok (çamurdaki geri kaymalar sayılmaz)
	await get_tree().create_timer(2.5, false).timeout


var _urban_ipte := false


## Son on sekiz metre: Urban kazığın başına koşar, oyuncunun yanında ipe asılır (birlikte tutulur)
func _urban_ipe() -> void:
	await Stage.approach(urban, _gy(ThraceRoad.POST2 + Vector3(1.5, 0, 1.6)), 0.0, 2.8, Vector3.ZERO,
		func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y)
	if phase == "slope" and is_instance_valid(urban):
		urban.look_target = null
		urban.face_toward(ThraceRoad.POST2)
		urban.set_activity("haul")


func _post_pos() -> Vector3:
	return _gy(ThraceRoad.POST1 if _post == 1 else ThraceRoad.POST2)



const KARACA_SOZ := [["SPK_KARACA", "D35O_K_01"], ["SPK_URBAN", "D35O_U_K1"], ["SPK_KARACA", "D35O_K_02"]]

var _yokus_t := 0.0
var _karaca_gecti := false
var _karaca_soz := false       # ilk sözü sonuna kadar duyuldu mu
var _karaca_no := 0            # kaçıncı geçiş: yarıda kesilen geçişin bekleyen sözleri düşer
var _karaca_durur := false     # sohbet bitene dek Urban'ın karşısında bekler
var _urktu := false
var _at: Horse
var _at_z := 0.0
var _at_dur := 51.5            # atın durduğu yer: Urban'ın karşısı, kazık başında kilitli oyuncunun görüşünde
var _at_v := 0.0


## Karaca Bey ordudan Edirne'ye döner: yokuşu tırısla çıkar, 38 m'den seslenir, Urban'ın karşısında dizgin çeker; sohbet
## bitince yola devam eder, çamurun yanından köprüye iner. (Hiç durmadan geçiyordu: sözler sesleri yüzünden sıraya
## girince sonuncusu Urban'ı 10-28 m geçtikten sonra, oyuncunun arkasında söyleniyordu.)
func _karaca() -> void:
	var h := Horse.new(Color("3a2a1a"), Color("2a4a8a"))
	add_child(h)
	var r := Person.new({"coat": Color("2a4a8a"), "pants": Color("e8e0d0"), "hat": "kalpak", "beard": true, "mustache": true, "skin": Color("c89070")})
	r.set_meta("spk", "SPK_KARACA")
	h.mount(r)
	_at = h
	_at_z = 95.0
	_at_v = 4.0
	_karaca_durur = true
	# Sohbet kazık aktarmasından önce bitmeyecekse (ertesi gün yeniden geldi, ağır konuşma hızı) ikinci kazıktan görünen yerde
	var son := _yokus_t + 3.0
	for soz: Array in KARACA_SOZ:
		son += GameState.voice_len(hud.voice_stream(soz[1]))
	_at_dur = 51.5 if son < 31.5 else 56.0
	_karaca_soz = false
	_karaca_no += 1
	_at_adim(0.0)
	_karaca_sonra(3.0, _karaca_konus)
	_karaca_sonra(8.5, _spook)


## Üç söz birbirinin sesini bekler (sabit saatle isteniyordu). Kazık aktarması yaklaştıysa kalan söz ondan sonraya kalır
func _karaca_konus() -> void:
	var no := _karaca_no
	urban.look_target = _at
	for soz: Array in KARACA_SOZ:
		var sn := GameState.voice_len(hud.voice_stream(soz[1]))
		while no == _karaca_no and _post == 1 and _yokus_t + sn > 31.5:
			await get_tree().process_frame
		await _ses_bitsin()
		if no != _karaca_no:
			return
		hud.bark(soz[0], soz[1], 3.5)
		await get_tree().create_timer(1.0, false).timeout
		await _ses_bitsin()
		if no != _karaca_no:
			return
		_karaca_soz = true
	_karaca_durur = false
	urban.look_target = player


## At her karede: Urban'ın karşısına yaklaşınca yavaşlar, dururken ona doğru döner; sohbet bitince yine tırıs
func _at_adim(dt: float) -> void:
	var hedef := 4.0
	if _karaca_durur:
		hedef = clampf((_at_z - _at_dur) * 0.7, 0.0, 4.0)
		if hedef < 0.3:
			hedef = 0.0
	_at_v = move_toward(_at_v, hedef, dt * 3.0)
	_at_z -= _at_v * dt
	_at.speed = _at_v
	_at_koy(_at, _at_z)
	_at.rotation.y -= 0.6 * (1.0 - _at_v / 4.0)
	if _at_z < -60.0:
		_karaca_kaldir()


## Atın yolu: yokuşta yolun solu, düzde yola girer, köprüden geçer
func _at_koy(h: Horse, z: float) -> void:
	var x := -6.0 * smoothstep(14.0, 32.0, z)
	var x2 := -6.0 * smoothstep(14.0, 32.0, z - 0.5)
	h.position = Vector3(x, ThraceRoad.road_y(x, z), z)
	h.rotation.y = atan2(x2 - x, -0.5)


func _karaca_sonra(sn: float, f: Callable) -> void:
	var no := _karaca_no
	get_tree().create_timer(sn, false).timeout.connect(func():
		if no == _karaca_no:
			f.call())


func _karaca_kaldir() -> void:
	_karaca_no += 1
	urban.look_target = player
	if is_instance_valid(_at):
		_at.queue_free()
	_at = null


func _spook() -> void:
	if phase == "slope" and not _urktu:
		_urktu = true
		balance.value += 0.45


## Kayma: araba yan hendeğe kayar, 10° yatar; adamlar halata asılır, çıkarılır. İlkinde "sabaha kadar çıkarırız" denir ve
## kararmayla gün geçer (söz her kayışta yineleniyor, araba 5 sn sonra aynı ışıkta yürüyordu); sonrakiler sözsüz
func _slide(s: float) -> void:
	slips += 1
	slides += 1
	print("SLIP %d" % slips) if GameState.autotest else null
	_red_r = 0.0
	Fx.trauma(0.6)
	Audio.sfx("rumble", -2.0, 0.8)
	var ilk := slides == 1
	if ilk:
		_karaca_no += 1      # yoldaki Karaca Bey'in bekleyen sözleri ve atın ürkmesi bunun üstüne binmesin
		_kayma_sozu()
	else:
		Audio.sfx("ship_haul", -4.0, 0.7)
		for k in level.oxen.size():
			if k % 3 == 0:
				level.oxen[k].bellow()
	level.update_convoy(s, 0.17)
	for m: Person in level.men:
		m.set_activity("lean")
	await get_tree().create_timer(4.2 if ilk else 5.0, false).timeout
	if ilk:
		await hud.fade_to(1.0, 0.8)
		balance.visible = false
		if is_instance_valid(_at):
			_karaca_kaldir()
			_karaca_gecti = _karaca_soz      # ilk sözü bitmeden kesildiyse yola yeniden çıkar
		Audio.sfx("ship_haul", -8.0, 0.9)
	level.update_convoy(s, 0.0)
	for m: Person in level.men:
		m.set_activity("")
	balance.value = 0.0
	if ilk:
		await get_tree().create_timer(1.4, false).timeout
		await _ses_bitsin()      # "bir gün kaybettik" karanlıkta biter, sonra ertesi gün açılır
		await hud.card([[tr("UI_CH35O_ERTESI"), 26, Color("f2e6c9")]], 1.8)
		hud.clear_card()
		balance.visible = true
		await hud.fade_to(0.0, 0.8)


## "Kaydı... yan hendeğe" gün geçişinin tek açıklaması: hep duyulur. Sohbetin ortasındaysa sözü keser, sırada bekleyenler
## düşer (onları beklerken 6 sn'yi aşıp hiç söylenmiyordu); Urban'ın kendi haykırışı ("Sık!", "Halat!") biter
func _kayma_sozu() -> void:
	if not _son_soz in ["D35O_U_RUN", "D35O_U_SNAP"]:
		await hud.cut_voice()
	await _ses_bitsin()
	hud.bark("SPK_URBAN", "D35O_U_SLIDE", 4.0)


# ================================================================ 4. gece konağı

var _runners: Array[Dictionary] = []
var _hold: Dictionary = {}
var _hold_t := 0.0
var _mudfall_said := false
var _down_t := 0.0


func _night() -> void:
	phase = "night_intro"
	await hud.fade_to(1.0, 0.8)
	level.make_night()
	level.light_camp()
	level.update_convoy(S_SLOPE1 + 2.0)
	level.mola(true)          # konakta ip bırakılır: adamlar oturur (öküzler yatmışken on ikisi de ipi geriyordu)
	for o: Ox in level.oxen:
		o.lie(true)
	if broke or slides > 0:
		_teker_onarimi()
	Audio.ambience("night_camp")
	await hud.card([[tr("UI_CH35O_NIGHT"), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	player.global_position = _gy(ThraceRoad.CAMP + Vector3(-3.0, 0, 4.0)) + Vector3(0, 0.05, 0)
	player.face(_gy(Vector3(-6.0, 0, ThraceRoad.STAKES_Z)) + Vector3(0, 1.0, 0))
	level.drover.global_position = _gy(ThraceRoad.CAMP + Vector3(-6.0, 0, 9.0))
	urban.global_position = _gy(ThraceRoad.CAMP + Vector3(4.0, 0, -2.0))
	await hud.fade_to(0.0, 0.8)
	await get_tree().create_timer(1.5, false).timeout
	Audio.sfx("rumble", -14.0, 1.6)
	hud.bark("SPK_DROVER", "D35O_DR_SPOOK", 5.0)
	# Dört öküz ipini koparır: üçü oyuncuya (ateş, çadırlar, koru), biri arabacıya
	# Her birinin yolu kazıkların, çadırların, ateşlerin ve yatan öküzlerin arasından (düz hedefleri ateşin ve çadırın ta
	# içiydi, ikisi başka bir çadırın da içinden geçiyordu)
	var c := ThraceRoad.CAMP
	var yollar := [
		[c + Vector3(-13.2, 0, 12.0), c + Vector3(-13.0, 0, 6.0), c + Vector3(-13.0, 0, 0.5)],
		[c + Vector3(-8.4, 0, 12.0), c + Vector3(-7.0, 0, 8.0), c + Vector3(-6.0, 0, 0.5)],
		[c + Vector3(-5.2, 0, 11.0), c + Vector3(-3.4, 0, 10.7), c + Vector3(1.6, 0, 10.8), ThraceRoad.GROVE],
		[c + Vector3(14.0, 0, 30.0)]]
	var names := ["Sarıkız", "Karabaş", "Benekli", ""]
	for k in 4:
		var o: Ox = level.camp_oxen[1 + k * 2]
		var rope := _tube_node(Color("d8c49a"))      # gece ışığında koyu çubuk gibi görünmesin: açık kenevir
		var end := Node3D.new()
		add_child(end)
		Props.ball(end, 0.08, Vector3.ZERO, Color("b89a6a"), Vector3.ONE, 6)
		_runners.append({"o": o, "yol": yollar[k], "i": 0, "state": "run", "rope": rope, "end": end, "name": names[k], "drover": k == 3, "t": 0.0})
		o.bellow()
	phase = "night"
	player.frozen = false
	var left := NIGHT_TIME
	var bot_t := 0.0
	while left > 0.0 and caught < 3:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		left -= dt
		_tick_runners(dt)
		hud.set_objective(tr("UI_OBJ35O_OXEN") % [caught, 3], _nearest_runner_pos())
		if GameState.autotest and _hold.is_empty() and _down_t <= 0.0:
			bot_t += dt
			if bot_t > 0.6:
				bot_t = 0.0
				for r: Dictionary in _runners:
					if r["state"] == "run" and not r["drover"]:
						player.global_position = _gy((r["end"] as Node3D).global_position + Vector3(0.6, 0, 0)) + Vector3(0, 0.05, 0)
						_grab()
						break
	balance.visible = false
	_release_runner()
	_hold = {}
	hud.set_prompt("")
	for r: Dictionary in _runners:
		r["state"] = "calm"
		(r["rope"] as Node3D).visible = false      # son yakalananın ipi havada donup kalıyordu
		(r["end"] as Node3D).visible = false
	player.frozen = true
	hud.set_objective("")
	hud.bark("SPK_DROVER", "D35O_DR_03", 4.5)
	await get_tree().create_timer(3.0, false).timeout
	for o: Ox in level.camp_oxen:
		o.lie(true)
	await _photo_gun()


## 35O.2 gözle görülür: teker dereye inmiş ya da araba hendeğe kaymışsa öndeki araba konakta takozda, bir tekeri yerde;
## usta ile çekiççi meşale ışığında onu onarır (kaybedilen gün yalnız sözdeydi)
func _teker_onarimi() -> void:
	var w: Node3D = level.wagons[0]
	if level.wheels.is_empty():
		return
	var tk: Node3D = level.wheels[0]
	var yan := signf(tk.position.x) if absf(tk.position.x) > 0.01 else signf(_teker_orta(tk).x)
	var yerde := tk.duplicate() as Node3D
	add_child(yerde)
	tk.visible = false
	var r := float(w.get_meta("teker_r", 0.55))
	# Teker arabanın yanında yatık, bir kenarı takoza dayalı
	var orta := _teker_orta(tk)
	var yer := _gy(w.global_position + Vector3(yan * 2.6, 0, 0.9))
	var b := Basis(Vector3.BACK, PI * 0.5 - 0.2)
	yerde.global_transform = Transform3D(b, yer + Vector3(0, 0.22, 0) - b * orta)
	w.rotation.z = -yan * 0.07
	Mutfak.direkler(self, [[_gy(w.global_position + Vector3(yan * 0.9, 0, -0.5)) + Vector3(0, r * 0.55, 0), _gy(w.global_position + Vector3(yan * 0.9, 0, 0.5)) + Vector3(0, r * 0.55, 0), r * 0.5]], Color("6a4a2c"), 353)
	for k in 2:
		var c: Person = carpenters[0 if k == 0 else 3]
		c.look_target = null
		c.global_position = _gy(yer + Vector3(yan * (1.15 if k == 0 else 0.2), 0, 0.3 if k == 0 else 1.25))
		c.face_toward(yer)
		c.set_activity("hammer" if k == 0 else "crouch")
		if k == 0:
			c.give_tool("hammer")
	var isik := OmniLight3D.new()
	isik.light_color = Color("ffb060")
	isik.light_energy = 1.6
	isik.omni_range = 6.0
	add_child(isik)
	isik.global_position = yer + Vector3(yan * 0.4, 1.5, 0.6)


## Teker ağının arabanın yerelindeki ortası (dönme düğümünün kökü dingilin ortasında)
func _teker_orta(tk: Node3D) -> Vector3:
	for c in tk.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh:
			return (c as MeshInstance3D).transform * (c as MeshInstance3D).get_aabb().get_center()
	return Vector3.ZERO


func _nearest_runner_pos() -> Vector3:
	var best := Vector3.ZERO
	var bd := INF
	for r: Dictionary in _runners:
		if r["state"] == "calm" or r["drover"]:
			continue
		var p: Vector3 = (r["o"] as Node3D).global_position
		var d := p.distance_to(player.global_position)
		if d < bd:
			bd = d
			best = p + Vector3(0, 2.0, 0)
	return best


func _tick_runners(dt: float) -> void:
	var prompt := ""
	if _down_t > 0.0:
		_down_t -= dt
		if _down_t <= 0.0:
			player.frozen = false
	for r: Dictionary in _runners:
		var o: Ox = r["o"]
		var end: Node3D = r["end"]
		r["t"] = float(r["t"]) + dt
		match String(r["state"]):
			"run":
				var to := _kosu_to(r, o)
				var spd := 2.0 if to.length() > 3.0 or int(r["i"]) < (r["yol"] as Array).size() - 1 else 0.6
				var dir := to.normalized() if to.length() > 0.5 else Vector3(sin(float(r["t"])), 0, cos(float(r["t"])))
				var np := o.position + dir * spd * dt
				o.position = _gy(np)
				o.rotation.y = lerp_angle(o.rotation.y, atan2(dir.x, dir.z), minf(1.0, dt * 5.0))
				if r["drover"] and float(r["t"]) > 7.0:
					r["state"] = "calm"
					o.bellow()
				elif not r["drover"] and player.global_position.distance_to(end.global_position) < 1.6:
					prompt = "UI_PROMPT35O_OX"
			"held":
				# Tutulan öküz yavaşlar; oyuncu ipin ucunda
				var to2 := _kosu_to(r, o)
				if to2.length() > 0.5:
					var dir2 := to2.normalized()
					o.position = _gy(o.position + dir2 * 0.5 * dt)
					o.rotation.y = lerp_angle(o.rotation.y, atan2(dir2.x, dir2.z), minf(1.0, dt * 2.0))
		var back := -Vector3(sin(o.rotation.y), 0, cos(o.rotation.y))
		var side := Vector3(-back.z, 0, back.x)
		# Kopan ipin ucu öküzün yanında, arkasında yerde sürünür (eskiden gövdenin içinden geçiyordu)
		var tail := o.global_position + back * 2.4 + side * 0.55
		end.global_position = _gy(tail) + Vector3(0, 0.08, 0)
		if r["state"] != "calm":
			_runner_rope(r, o, back, side)
			(r["rope"] as Node3D).visible = true
		else:
			(r["rope"] as Node3D).visible = false
			end.visible = false
	if not _hold.is_empty():
		_hold_tick(dt)
	else:
		hud.set_prompt(tr(prompt) if prompt != "" else "")


## Kaçan öküzün yolundaki sıradaki noktaya giden yatay vektör (ara noktaya yarım metre kalınca sonrakine geçer)
func _kosu_to(r: Dictionary, o: Ox) -> Vector3:
	var yol: Array = r["yol"]
	var i: int = r["i"]
	var to: Vector3 = yol[i] - o.position
	to.y = 0.0
	if i < yol.size() - 1 and to.length() < 0.5:
		r["i"] = i + 1
		to = yol[i + 1] - o.position
		to.y = 0.0
	return to


## Kaçan öküzün ipi (yayma P4): yularından (başın yanı) boynunun yanından iner. Tutulmamışsa ön bacakların yanında
## yere düşüp ardında sürünür; tutulmuşsa böğrü boyunca geriye, oyuncunun iki eline gelir, ellerden yere sarkar.
## Eskiden ip boynundan kuyruğa gövdenin içinden geçiyordu, oyuncunun iki yumruğu havadaydı.
func _runner_rope(r: Dictionary, o: Ox, back: Vector3, side: Vector3) -> void:
	var fwd := -back
	var base := o.global_position
	var halter := base + fwd * 1.72 + side * 0.2 + Vector3(0, 1.22, 0)
	var neck := base + fwd * 1.25 + side * 0.42 + Vector3(0, 0.85, 0)
	var pts: Array = [halter, neck]
	if r["state"] == "held":
		var bl := -0.08 * balance.value
		var hl := Vector3(-0.15 + bl, -0.16, -0.6)
		var hr := Vector3(0.08 + bl, -0.2, -0.5)
		player.hold_both(hl, hr)
		var flank := base + side * 0.62 + Vector3(0, 0.95, 0)
		var rump := base + back * 1.1 + side * 0.55 + Vector3(0, 0.95, 0)
		var f := _fists()
		var l: Vector3 = f[0]
		var rr: Vector3 = f[1]
		var drop := player.global_position + side * 0.35 + back * 0.2
		drop.y = _gy(drop).y + 0.05
		pts.append(flank)
		pts.append_array(Stage.sag_points(rump, l, 0.1, 6))
		var ahead := player.camera.to_global(Vector3(0.22, -0.6, -0.8))
		drop = _gy(ahead + back * -0.3) + Vector3(0, 0.05, 0)
		pts.append_array([rr, ahead, drop])
	else:
		var g0 := _gy(base + fwd * 0.9 + side * 0.6) + Vector3(0, 0.04, 0)
		var g1 := _gy(base + side * 0.62) + Vector3(0, 0.04, 0)
		var g2 := _gy(base + back * 1.3 + side * 0.7) + Vector3(0, 0.04, 0)
		pts.append_array([g0, g1, g2, (r["end"] as Node3D).global_position + Vector3(0, -0.04, 0)])
		pts = ThraceRoad._yumusat(pts, 5)      # yere yumuşak kavisle iner (cetvelle kırılmış gibi köşeliydi)
	_tube(r["rope"], pts, 0.016)


func _grab() -> void:
	if not _hold.is_empty() or _down_t > 0.0:
		return
	for r: Dictionary in _runners:
		if r["state"] == "run" and not r["drover"] and player.global_position.distance_to((r["end"] as Node3D).global_position) < 1.6:
			r["state"] = "held"
			_hold = r
			_hold_t = 0.0
			balance.visible = true
			balance.show_keys = true
			balance.value = randf_range(-0.2, 0.2)
			player.frozen = true
			# Atılıp ipi iki eliyle yakalar (eşya cebe; eskiden iki yumruk havadaydı)
			player.hold_both(Vector3(-0.15, -0.16, -0.6), Vector3(0.08, -0.2, -0.5))
			(r["end"] as Node3D).visible = false
			player.shake(0.2)
			hud.bark("SPK_DROVER", "D35O_DR_GOT", 3.0)
			return


## İp elden çıkar: iki el iner, ipin ucu yeniden yerde görünür
func _release_runner() -> void:
	player.release_both()
	for r: Dictionary in _runners:
		(r["end"] as Node3D).visible = r["state"] == "run"


func _hold_tick(dt: float) -> void:
	var o: Ox = _hold["o"]
	var back := -Vector3(sin(o.rotation.y), 0, cos(o.rotation.y))
	# Öküzün arkasına sürüklenerek gelir (ilk karede 1-2 m sıçrıyordu)
	var want := _gy(o.global_position + back * 2.8) + Vector3(0, 0.05, 0)
	player.global_position = want if GameState.autotest else player.global_position.lerp(want, minf(1.0, dt * 8.0))
	player.face(o.global_position + Vector3(0, 1.0, 0))
	if not GameState.autotest:
		balance.value += randf_range(-1.3, 1.3) * dt + signf(balance.value) * 0.4 * dt
		balance.value += Input.get_axis("move_left", "move_right") * 1.7 * dt
	else:
		balance.value = move_toward(balance.value, 0.0, dt)
	if absf(balance.value) < 0.4:
		_hold_t += dt
	hud.set_prompt(tr("UI_PROMPT35O_NAME") if _hold_t >= 4.0 else "")
	if _hold_t >= 4.0 and (Input.is_action_just_pressed("interact") or GameState.autotest):
		_hold["state"] = "calm"
		caught += 1
		o.bellow()
		Vfx.steam(self, o.global_position + Vector3(0, 1.4, 0) - back * 1.5, false, 1.5)
		# Her öküzün kendi adı var (Sarıkız, Karabaş, Benekli): onu çağırarak sakinleştirir
		var calm_lines := {"Sarıkız": "D35O_T_CALM", "Karabaş": "D35O_T_CALM_KARABAS", "Benekli": "D35O_T_CALM_BENEKLI"}
		hud.bark("SPK_TOLGA", calm_lines.get(str(_hold.get("name", "")), "D35O_T_CALM"), 3.0)
		balance.visible = false
		_hold = {}
		_release_runner()
		player.frozen = false
		return
	if balance.value > 0.95:
		# Fazla gevşek: ip elden çıkar
		_hold["state"] = "run"
		_hold = {}
		_release_runner()
		balance.visible = false
		player.frozen = false
		Audio.sfx("ship_haul", -6.0, 1.5)
	elif balance.value < -0.95:
		# Fazla sert: yüzüstü çamura
		_hold["state"] = "run"
		_hold = {}
		_release_runner()
		balance.visible = false
		player.hurt(10.0, Vector3.INF, true)
		Vfx.dust(self, player.global_position, 0.6)
		_down_t = 3.0
		if not _mudfall_said:
			_mudfall_said = true
			hud.bark("SPK_TOLGA", "D35O_T_MUDFALL", 4.0)


func _photo_gun() -> void:
	player.frozen = false
	var target := Node3D.new()
	level.gun.add_child(target)
	target.position = Vector3(0, 0.8, 3.6)
	hud.set_objective(tr("UI_OBJ35O_PHOTO"), target.global_position)
	cam = TespitCam.new(player, hud, target, "siege35o")
	hud.add_child(cam)
	cam.max_dist = 40.0
	cam.cone_deg = 12.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and (t < 3.0 or not GameState.autotest):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		if GameState.autotest:
			player.global_position = _gy(target.global_position + Vector3(3.0, 0, 6.0)) + Vector3(0, 0.05, 0)
			player.face(target.global_position)
		if t > 60.0:
			break
	cam.stop()
	hud.set_objective("")
	player.frozen = true
	if not _photo.is_empty():
		hud.bark("SPK_TOLGA", "D35O_T_PHOTO", 4.0)
		await get_tree().create_timer(2.5, false).timeout
	# Bir gün kaybı yalnız yokuşta hendeğe kayış ya da köprü çöküşüyle olur (çamurda iki zamansız çekiş 35O.2 veriyordu,
	# tek hendek kayışı ise "bir gün kaybettik" dedirtip 35O.1 kalıyordu)
	_outcome = "35O.1" if slides == 0 and not broke else "35O.2"
	urban.look_target = player
	await Stage.approach(urban, _gy(player.global_position + Vector3(-1.8, 0, -1.2)), 0.0, 1.8, Vector3.ZERO,
		func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y)      # yürüyerek gelir (ışınlanıyordu)
	urban.face_toward(player.global_position)      # yan noktaya varınca yürüdüğü yöne bakıyordu (sırtı dönük)
	# Son sözler konakta, oyuncu serbestken (50 sn donuk dinleniyordu)
	player.frozen = false
	await hud.soz_akisi([["SPK_URBAN", "D35O_U_DAY"], ["SPK_TOLGA", "D35O_T_DAY"],
		["SPK_URBAN", "D35O_U_END_OK" if _outcome == "35O.1" else "D35O_U_END_BAD"],
		["SPK_NIHAT", "D35O_N_END"], ["SPK_TOLGA", "D35O_T_END"]], {"konusan": urban})
	player.frozen = true
	# Köprü kırılıp yokuş temiz inildiyse not olmayan bir hendekten söz etmesin
	Siege.record(35, _photo, "SIEGE_NOTE_35O_2_KOPRU" if broke and slides == 0 else "SIEGE_NOTE_35O_%s" % _outcome.split(".")[1])


# ================================================================ giriş

func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	match phase:
		"mud":
			var wheel := _front_wheel()
			if _carry and player.global_position.distance_to(wheel) < 2.4:
				_place_bundle()
			elif not _carry and _bundles_set < _bundles_needed and player.global_position.distance_to(_gy(ThraceRoad.BUNDLES)) < 2.6:
				_take_bundle()
		"night":
			if _hold.is_empty():
				_grab()


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(35, _outcome)
	await Siege.show_page(hud, 35)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(35)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW35O_TITLE")
	c.nodes = [
		{"id": "bridge", "key": "FLOW35O_BRIDGE", "pos": Vector2(0.5, 0.12)},
		{"id": "mud", "key": "FLOW35O_MUD", "pos": Vector2(0.5, 0.26)},
		{"id": "slope", "key": "FLOW35O_SLOPE", "pos": Vector2(0.5, 0.40)},
		{"id": "camp", "key": "FLOW35O_CAMP", "pos": Vector2(0.5, 0.54)},
		{"id": "35O.1", "key": "FLOW_35O_1", "pos": Vector2(0.3, 0.70), "outcome": true},
		{"id": "35O.2", "key": "FLOW_35O_2", "pos": Vector2(0.7, 0.70), "outcome": true},
	]
	c.edges = [["bridge", "mud"], ["mud", "slope"], ["slope", "camp"], ["camp", "35O.1"], ["camp", "35O.2"]]
	for k in ["bridge", "mud", "slope", "camp"]:
		c.taken[k] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		Grade.finish("35o"),
		tr("UI_CH35O_STATS") % [loose, swept, slides, caught, 3, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "35O.1", "slip": "35O.2"}.get(v, "35O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("35", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null
	match v:
		"":
			ok = ok and loose == 0 and swept == 0 and not broke and slips == 0 and snaps == 0 and caught == 3 and cam.done
		"slip":
			ok = ok and broke and swept >= 1 and snaps >= 1 and slips >= 2
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s gevşek=%d düşüş=%d kırık=%s kayma=%d kopma=%d kütük=%d/%d öküz=%d foto=%s)" % [
			expected, _outcome, not page.is_empty(), loose, swept, broke, slips, snaps, logs_pushed, logs_missed, caught, cam != null and cam.done])
	print("AUTOTEST %s chapter=35o variant=%s outcome=%s loose=%d swept=%d broke=%s slips=%d snaps=%d logs=%d/%d oxen=%d" % [
		"PASS" if ok else "FAIL", v, _outcome, loose, swept, broke, slips, snaps, logs_pushed, logs_missed, caught])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot_png(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(name))
	print("shot: " + name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	hud.visible = false
	player.show_remote(false)
	var cv := Camera3D.new()
	add_child(cv)
	cv.fov = 60.0
	cv.make_current()
	# Kapak: yokuşta konvoy (öküzler, arabalar, top), arkada vadi
	level.make_afternoon()
	level.update_convoy(84.0)
	cv.global_position = Vector3(9.0, ThraceRoad.ground_y(9.0, 92.0) + 3.4, 92.0)
	cv.look_at(Vector3(-1.0, ThraceRoad.ground_y(0.0, 72.0) + 1.0, 72.0), Vector3.UP)
	await get_tree().create_timer(1.2, false).timeout
	await _shot_png("c35o_cover.png")
	# Köprü: yarım köprü ve kalaslar
	level.make_day()
	for i in 3:
		level.set_plank(i)
		level.lash_rings(i, 2, false)
	level.update_convoy(ThraceRoad.CONVOY_WAIT)
	cv.global_position = Vector3(-7.0, 1.6, 9.0)
	cv.look_at(Vector3(0.0, 0.0, -2.0), Vector3.UP)
	await get_tree().create_timer(0.6, false).timeout
	await _shot_png("c35o_01_bridge.png")
	if OS.get_environment("SHOTS35_DETAIL") == "1":
		# Sırıkçılar (dere yukarısından) ve köprü başı (kıyıdan)
		_spawn_log()
		(_logs[0]["n"] as Node3D).position = Vector3(-7.0, ThraceRoad.WATER_Y + 0.05, -4.6)
		cv.global_position = Vector3(-9.0, 2.2, -1.0)
		cv.look_at(Vector3(-1.5, 0.0, -3.5), Vector3.UP)
		await get_tree().create_timer(0.6, false).timeout
		await _shot_png("c35o_d1_polemen.png")

		await get_tree().create_timer(0.6, false).timeout
		await _shot_png("c35o_d2_push.png")
		cv.global_position = Vector3(3.0, 1.8, -14.5)
		cv.look_at(Vector3(-1.0, 0.0, -6.0), Vector3.UP)
		await get_tree().create_timer(0.4, false).timeout
		await _shot_png("c35o_d3_head.png")
		cv.global_position = Vector3(-2.6, 0.7, -8.0)
		cv.look_at(Vector3(-1.55, 0.3, -6.5), Vector3.UP)
		await get_tree().create_timer(0.4, false).timeout
		await _shot_png("c35o_d4_lash.png")
		for i in 6:
			level.set_plank(i)
		level.update_convoy(4.0)
		cv.global_position = Vector3(14.0, 3.0, 2.0)
		cv.look_at(Vector3(0.0, 0.5, 0.0), Vector3.UP)
		await get_tree().create_timer(0.4, false).timeout
		await _shot_png("c35o_d5_cross.png")
		level.update_convoy(ThraceRoad.CONVOY_WAIT)
	# Çamur
	level.update_convoy(S_MUD)
	level.sink = 0.35
	level.update_convoy(S_MUD)
	cv.global_position = Vector3(6.0, 2.2, S_MUD + 6.0)
	cv.look_at(Vector3(0.0, 0.8, S_MUD - 3.0), Vector3.UP)
	await get_tree().create_timer(0.6, false).timeout
	await _shot_png("c35o_02_mud.png")
	# Gece konağı
	level.make_night()
	level.light_camp()
	level.update_convoy(S_SLOPE1 + 2.0)
	for o: Ox in level.oxen:
		o.lie(true)
	cv.global_position = Vector3(10.0, ThraceRoad.ground_y(10.0, ThraceRoad.CAMP.z - 12.0) + 3.0, ThraceRoad.CAMP.z - 12.0)
	cv.look_at(Vector3(-6.0, ThraceRoad.ground_y(-6.0, ThraceRoad.CAMP.z + 6.0) + 0.8, ThraceRoad.CAMP.z + 6.0), Vector3.UP)
	await get_tree().create_timer(1.0, false).timeout
	await _shot_png("c35o_03_night.png")
	get_tree().quit()
