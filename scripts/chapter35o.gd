extends Node3D
## Bölüm 35 (yalnız Osmanlı tarafı) — Edirne Yolu (Tolga · Şubat–Mart 1453, Trakya). docs/OTTOMAN_NEW_A.md §3.
##
##   1. Taşkın: döşemeyi dere aldı, kirişler ve ortadaki iskele tahtası kaldı. Yürüyerek yığından kalas al (E), iskele
##      tahtasından taşı, boş yuvaya koy (E), direğe bağla (E basılı). Altı kalas, konvoy gelmeden (süre). Kütükleri sehpa
##      başındaki iki sırıkçı savuşturur. Dereye inen akıntıya kapılır, kıyıdan atılan ipe tutunur (taşıdığı kalas yığına
##      döner). Süre biterse dülgerler kalanları gevşek döşer: ≥2 gevşek kalas → konvoy geçerken teker dereye iner.
##   2. Çamur: öndeki araba batıyor; yığından çalı demeti al, tekerin önüne at (3, köprü kırıldıysa 4). Sonra ipin boş ucunu
##      tut (E) ve hey-yap (Space, yeşilde): iyi çekiş 1,5 m. Kırmızıda çekmek 1 m geri kaydırır ve halatı gerer; üçüncüde
##      HALAT kopar: 1,4 sn'de kamçı alanından çık.
##   3. Yokuş: fren ipi (E basılı sık, bırak gevşet), ibre arabanın hızı. Tümsekler ve Karaca Bey'in atı ibreyi iter.
##      Yarıda ipin ucunu 20 m aşağıdaki ikinci kazığa götür (12 sn; Urban o sırada ilk kazıkta tutar, geç kalınca ip
##      elinden kayar). Kırmızı sağda 1 sn → kayma (hendek); solda 1,5 sn iki kez → ip kopar.
##   4. Gece konağı: kurt; üç öküz ipini koparıp kaçar. İpin ucunu yakala (E), ibreyi ortada tut (A/D) 4 sn, adını söyle (E).
##      Tespit: meşaleler arasında top.
##   35O.1 yokuşta kayma yok ve köprü kırılmadı · 35O.2 aksi
##   --autotest[=slip]   (varsayılan 35O.1)

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const IsDurumu := preload("res://scripts/level/is_durumu.gd")
const KurtSesi := preload("res://scripts/level/kurt_sesi.gd")
const BRIDGE_TIME := 240.0
const ROW_GOAL := 12.0
const SLOPE_TIME := 90.0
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
	balance.place_bottom(194.0)      # altyazının hemen üstünde: ortadayken tam yokuştan inen topun üstüne biniyordu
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
	# 3. tur: yakın kıyı ayağında, oyuncunun başlangıçta baktığı yerde (karşı kıyıda seçilmiyordu): korkuluk babasına ağaç
	# çivi çakar (önünde hiçbir şey yokken göğüs hizasında havaya vuruyordu)
	hm.position = Vector3(1.3, ThraceRoad.BEAM_Y + 0.1, -(ThraceRoad.BEAM_Z + 0.42))
	var baba: Array = []
	for bx: float in [-1.92, 1.92]:
		for bz: float in [-1.0, 1.0]:
			var bp := Vector3(bx, ThraceRoad.BEAM_Y - 0.3, bz * (ThraceRoad.BEAM_Z + 0.42))
			baba.append([bp, bp + Vector3(0.02 * bz, 1.02, 0), 0.085])
	Mutfak.direkler(self, baba, Color("6d5438"), 3551)
	var civi := Vector3(1.9, ThraceRoad.BEAM_Y + 0.72, -(ThraceRoad.BEAM_Z + 0.42))
	Mutfak.direkler(self, [[civi, civi + Vector3(-0.01, 0.12, 0), 0.02]], Color("a88458"), 3552)
	hm.face_toward(civi)
	hm.set_activity("hammer")
	hm.give_tool("hammer")            # yayma P4: çekiç pozunda eli boştu
	hm.is_hedefi(civi + Vector3(0, 0.12, 0))
	carpenters.append(hm)
	# İki kalas taşıyıcı: oyuncu takımın ana tahtasını omuzlar, bunlar kalanları peşinden getirip yanına dizer
	for k in 2:
		var t := Person.new({"coat": [Color("8a7a5a"), Color("5a5a46")][k], "pants": Color("e8e0d0"), "hat": ["bork", "turban"][k], "mustache": true, "skin": Color("c89070")})
		t.set_meta("no_talk", true)
		t.set_meta("no_chat", true)
		t.set_meta("gderi_tip", ["osm_isci", "osm_deveci"][k])
		add_child(t)
		t.position = _tas_yer(k, 0.0)
		t.look_target = null
		t.rotation.y = PI * 0.25
		tasiyici.append(t)
	# Akıntının götürdüğü yerde iki işçi: düşeni ipe alır, kaçan kalası tutarlar ("aşağıdaki adamlar" deniyordu, kimse yoktu)
	var kiyi := _kiyi(KURTAR_X, -1.0)
	for k in 2:
		var ki := Person.new({"coat": [Color("7a5a3a"), Color("6a6a52")][k], "pants": Color("e8e0d0"), "hat": ["turban", "bork"][k], "mustache": true, "skin": Color("c89070")})
		ki.set_meta("no_talk", true)
		ki.set_meta("gderi_tip", ["osm_azap", "osm_isci"][k])
		add_child(ki)
		ki.position = _gy(kiyi + Vector3(-0.75 if k == 0 else 1.2, 0, -0.35 - 0.7 * k))
		ki.face_toward(Vector3(3.0, 0, -2.0))
		if k == 1:
			ki.set_activity("hands_behind")
		kurtarici.append(ki)
	var kz := _gy(kiyi + Vector3(-0.35, 0, -1.25))      # ipin bağlı olduğu kazık baştan beri orada; çekilenin çıktığı yol açık
	Mutfak.direkler(self, [[kz + Vector3(0, -0.2, 0), kz + Vector3(0.05, 0.95, 0), 0.07]], Color("6a4a2c"), 353)
	Stage.rope_coil(self, _gy(kiyi + Vector3(-0.85, 0, -1.15)) + Vector3(0, 0.04, 0), 0.26, 3.0, 0.03)


## Akıntının düşeni getirdiği yerde kıyının üstü
const KURTAR_X := 13.0
var kurtarici: Array[Person] = []


func _kiyi(bx: float, yan: float) -> Vector3:
	var bd := ThraceRoad.dere_z(bx)
	var bz := bd + 9.6 * yan
	while absf(bz - bd) < 45.0 and ThraceRoad.ground_y(bx, bz) < ThraceRoad.WATER_Y + 1.0:      # koyda kıyı daha geride
		bz += yan * 0.4
	return Vector3(bx, ThraceRoad.ground_y(bx, bz) + 0.1, bz)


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
	# Sonra o da işe döner: köprü başındaki sehpada yatan kirişi baltayla yontar (yığının köşesine, yığın bitince boşa vuruyordu)
	await Stage.approach(usta, _gy(Vector3(7.35, 0, -13.95)), 0.0, 1.8, Vector3.ZERO,
		func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y)
	if phase == "bridge" and is_instance_valid(usta):
		var kiris := _gy(Vector3(7.45, 0, -13.2)) + Vector3(0, 1.0, 0)
		usta.look_target = null
		usta.face_toward(kiris)
		usta.set_activity("chop")
		usta.give_tool("axe")
		usta.is_hedefi(kiris)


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
		if (tight >= 4 or (_anlatildi and _bridge_left < 50.0)) and not GameState.autotest:
			_adamlar_gelsin()
		_tasiyici_tick(dt)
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
	_kutukler_aksin()
	hud.set_objective("")
	# Süre oyuncu deredeyken bittiyse önce kurtarma biter (konvoyla üst üste biniyor, oyuncu yanlış kıyıda, öküzlerin
	# yolunda serbest kalıyordu)
	while _falling:
		await get_tree().process_frame
	hud.set_prompt("")
	hud.set_qte("")
	hud.set_red_progress(0.0)
	_ghost.visible = false
	_bag_ipi(-1)
	if _carry_plank != null:
		_drop_carried()
	_tasiyici_bitir()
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
	for k in tasiyici.size():
		_yol_ac(tasiyici[k], Vector3(-6.6 - k * 1.1, 0, -12.6 + k * 1.2))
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
	if absf(c.global_position.x) < 2.0 and c.global_position.z > -ThraceRoad.BEAM_Z - 1.6:      # köprüdeyse önce köprü başına (dereye inip suyun içinden yürüyorlardı)
		await Stage.approach(c, _gy(Vector3(clampf(c.global_position.x, -1.1, 1.1), 0, -ThraceRoad.BEAM_Z - 2.2)), 0.0, 2.4, Vector3.ZERO,
			func(x: float, z: float) -> float: return ThraceRoad.road_y(x, z))
		if not is_instance_valid(c):
			return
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
			_bag_ipi(li if e_held and _plank_state[li] == "set" else -1)
		else:
			_bag_ipi(-1)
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
	# Yalnız ana tahta oyuncunun omzunda; takımın kalanı yığında durur, iki taşıyıcı onu omuzlayıp peşinden gelir
	(nd.get_node("Tek") as Node3D).visible = false
	nd.set_meta("alindi", true)
	if not GameState.autotest:
		var kalan := nd.get_node("Kalan") as Node3D
		var kopya := kalan.duplicate() as Node3D
		add_child(kopya)
		kopya.global_transform = kalan.global_transform
		nd.visible = false
		_isler.append({"nd": nd, "yuva": -1, "kopya": kopya, "yuk": false, "t": 0.0, "gec": 0.0})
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
	for is_: Dictionary in _isler:
		if is_["nd"] == nd:
			is_["yuva"] = s
			(nd.get_node("Kalan") as Node3D).visible = false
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
		(_carry_plank.get_node("Tek") as Node3D).visible = true
		_carry_plank.remove_meta("alindi")
		for is_: Dictionary in _isler.duplicate():
			if is_["nd"] == _carry_plank:
				if is_["yuk"]:
					_yuk_birak()
				if is_instance_valid(is_["kopya"]):
					(is_["kopya"] as Node).queue_free()
				_isler.erase(is_)
		_carry_plank = null
		level.update_pile()


# ---- taşıyıcılar: takımın kalan tahtaları

const TAS_HIZ := 3.3
var tasiyici: Array[Person] = []
var _isler: Array[Dictionary] = []      # {"nd": takım, "yuva": konduğu yuva (-1: oyuncunun omzunda), "kopya": yığında kalanı, "yuk": omuzda mı}
var _tas_u: Array = [0.0, 0.0]          # her taşıyıcının yolda aldığı metre


## k. taşıyıcının yolda u metredeki yeri: yığının ardından köprü başına, oradan kendi kirişinin üstünden
func _tas_yer(k: int, u: float) -> Vector3:
	var x := -0.95 if k == 0 else 0.95
	var yol := [Vector3(-4.4 + k * 1.8, 0, -14.6), Vector3(-1.1 + k * 0.7, 0, -14.3), Vector3(x, 0, -10.5), Vector3(x, 0, 9.0)]
	for i in 3:
		var a: Vector3 = yol[i]
		var b: Vector3 = yol[i + 1]
		var d := a.distance_to(b)
		if u <= d or i == 2:
			var p := a.lerp(b, clampf(u / d, 0.0, 1.0))
			p.y = ThraceRoad.road_y(p.x, p.z)
			if absf(p.z) < ThraceRoad.BEAM_Z:      # döşenmiş yerde tahtanın, döşenmemişte kirişin üstünde
				p.y = ThraceRoad.BEAM_Y
				for s in 6:
					if _plank_state[s] != "" and absf(p.z - float(ThraceRoad.PLANKS[s])) < ThraceRoad.PLANK_LEN * 0.5:
						p.y += 0.1
			return p
		u -= d
	return yol[3]


## Kirişin üstünde z'ye varmak için yolda alınacak metre
func _tas_metre(k: int, z: float) -> float:
	var x := -0.95 if k == 0 else 0.95
	var a := Vector3(-4.4 + k * 1.8, 0, -14.6)
	var b := Vector3(-1.1 + k * 0.7, 0, -14.3)
	return a.distance_to(b) + b.distance_to(Vector3(x, 0, -10.5)) + maxf(0.0, z + 10.5)


func _tasiyici_tick(dt: float) -> void:
	if GameState.autotest:
		return
	var is_: Dictionary = _isler[0] if not _isler.is_empty() else {}
	var vardi := true
	for k in 2:
		var hedef := 0.0
		if not is_.is_empty() and is_["yuk"]:
			if int(is_["yuva"]) >= 0:
				hedef = _tas_metre(k, float(ThraceRoad.PLANKS[is_["yuva"]]) - 1.6)
			else:      # oyuncunun iki buçuk metre ardından
				hedef = _tas_metre(k, minf(player.global_position.z - 2.5, 5.0)) if absf(player.global_position.x) < 1.6 and player.global_position.z > -9.8 else _tas_metre(k, -10.5) - 1.2
		var u: float = _tas_u[k]
		var y := move_toward(u, hedef, dt * TAS_HIZ * (1.0 if k == 0 else 0.94))
		_tas_u[k] = y
		if absf(hedef - y) > 0.15:
			vardi = false
		var c := tasiyici[k]
		var p := _tas_yer(k, y)
		var d := p - c.global_position
		c.global_position = p
		if Vector2(d.x, d.z).length() > 0.004:
			c.rotation.y = lerp_angle(c.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 9.0))
	if is_.is_empty():
		return
	if not is_["yuk"]:
		if vardi and float(_tas_u[0]) < 0.2:      # yığının başındalar: omuzlarlar
			is_["yuk"] = true
			if is_instance_valid(is_["kopya"]):
				(is_["kopya"] as Node).queue_free()
			for c in tasiyici:
				_yuk_al(c)
		return
	if int(is_["yuva"]) < 0:
		return
	is_["gec"] = float(is_["gec"]) + dt
	if float(is_["t"]) <= 0.0:
		if vardi or float(is_["gec"]) > 9.0:
			is_["t"] = 1.5
			_yuk_birak()
			for c in tasiyici:
				c.set_activity("crouch")
			_tahta_diz(is_["nd"])
		return
	is_["t"] = float(is_["t"]) - dt
	if float(is_["t"]) <= 0.0:
		for c in tasiyici:
			c.set_activity("")
		_isler.erase(is_)


func _yuk_al(c: Person) -> void:
	c.carry("plank")
	if is_instance_valid(c._carried):      # omuzda üst üste dört tahta
		Mutfak.kalaslar(c._carried, [[Vector3(0.24, 0.05, 2.5), Vector3(0.0, 0.055, -0.12), Color("7a5634"), Vector3(-4, 0.6, 0)],
			[Vector3(0.23, 0.05, 2.45), Vector3(0.012, 0.108, -0.17), Color("84603c"), Vector3(-4, -0.8, 0)],
			[Vector3(0.24, 0.05, 2.5), Vector3(-0.008, 0.161, -0.1), Color("74502f"), Vector3(-4, 0.4, 0)]])


func _yuk_birak() -> void:
	for c in tasiyici:
		var y := c.drop_carry()
		if y:
			y.queue_free()


## Kalan tahtalar yuvanın gerisindeki istiften tek tek kayıp yerine oturur
func _tahta_diz(nd: Node3D) -> void:
	var kalan := nd.get_node("Kalan") as Node3D
	kalan.visible = true
	var mm: MultiMeshInstance3D = null
	for c in kalan.get_children():
		if c is MultiMeshInstance3D:
			mm = c
	if mm == null or mm.multimesh == null:
		return
	var n := mm.multimesh.instance_count
	var son: Array[Transform3D] = []
	for i in n:
		son.append(mm.multimesh.get_instance_transform(i))
	mm.set_meta("son", son)
	var tw := mm.create_tween()
	tw.tween_method(func(t: float) -> void:
		for i in n:
			var a: Transform3D = son[i]
			var k := smoothstep(0.0, 1.0, clampf((t - float(n - 1 - i) * 0.13) / 0.3, 0.0, 1.0))
			var b := a
			b.origin = Vector3(a.origin.x, 0.2 + 0.07 * i, -1.35)
			mm.multimesh.set_instance_transform(i, Transform3D(a.basis, b.origin.lerp(a.origin, k) + Vector3(0, 0.12 * sin(k * PI), 0))), 0.0, 1.45, 1.45)
	for i in 4:
		get_tree().create_timer(0.3 + i * 0.32, false).timeout.connect(func(): Audio.sfx("land_thud", -15.0, 1.5 + i * 0.05))


## Köprü bitince: yolda kalan takımlar yerine oturur, taşıyıcıların omzu boşalır
func _tasiyici_bitir() -> void:
	for is_: Dictionary in _isler:
		if is_instance_valid(is_["kopya"]):
			(is_["kopya"] as Node).queue_free()
	_isler.clear()
	_yuk_birak()
	for c in tasiyici:
		c.set_activity("")
	for p: Node3D in level.planks:
		(p.get_node("Kalan") as Node3D).visible = true


# ---- bağlarken elde ip

var _bag_rope: MeshInstance3D


## Direğe sarılan ip iki elde görünür (yalnız çubuk doluyordu, sağ elde kumanda duruyordu). i < 0: bırakılır
func _bag_ipi(i: int) -> void:
	if i < 0:
		if is_instance_valid(_bag_rope):
			_bag_rope.queue_free()
			player.release_both()
		_bag_rope = null
		return
	if not is_instance_valid(_bag_rope):
		_bag_rope = _tube_node(Color("c8b080"))
	var cek := 0.045 * sin(_lash_p[i] * 26.0)
	player.hold_both(Vector3(-0.17, -0.19, -0.56 + cek), Vector3(0.12, -0.21, -0.52 - cek))
	var f := _fists()
	var lp: Vector3 = level.lash_posts[i] + Vector3(0, -0.02 + 0.1 * float(_lash_p[i]), 0)
	var d := player.global_position - lp
	var a0 := atan2(d.z, d.x)
	var pts: Array = [f[0]]
	for j in 7:      # direğin öbür yüzünden dolanır
		var a := a0 + PI * 0.5 + PI * float(j) / 6.0
		pts.append(lp + Vector3(cos(a) * 0.085, 0.012 * j, sin(a) * 0.085))
	pts.append(f[1])
	pts.append(f[1] + Vector3(0, -0.22, 0) + player.camera.global_transform.basis.x * 0.05)
	_tube(_bag_rope, pts, 0.013)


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
			_bagladi_sozu()
		if GameState.autotest:
			print("PLANK tight %d" % i)


var _bag_sozu := false

## Ustanın "Sıkı" sözü açılış konuşmasının ardından söylenir (zinciri bekleyip düşüyordu)
func _bagladi_sozu() -> void:
	if GameState.autotest:
		hud.bark("SPK_DULGER", "D35O_D_LASH_OK", 3.0)
		return
	if _bag_sozu:
		return
	_bag_sozu = true
	var evre := phase
	await hud.soz_bitsin()
	_bag_sozu = false
	if is_inside_tree() and phase == evre:
		_sirada("SPK_DULGER", "D35O_D_LASH_OK", 3.0)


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

func _tick_logs(dt: float, yeni := true) -> void:
	if yeni and _anlatildi:      # ilk kütük usta işi anlatınca gelir ("Kütük geliyor!" uzun konuşmanın ardında düşüyordu)
		_log_t -= dt
	if yeni and _log_t <= 0.0:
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
			if yeni and not _log_said:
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


## Köprü bitti: yoldaki kütükler akıp gider (akan suyun ortasında donup kalıyorlardı); büyük olanı da sırıkçı savuşturur
func _kutukler_aksin() -> void:
	for lg: Dictionary in _logs:
		if lg.get("buyuk", false):
			lg["buyuk"] = false
			if lg["pushed"]:
				lg["tz"] = float(lg["side"]) * 3.2
				lg["vz"] = 2.0
	while not _logs.is_empty() and is_inside_tree() and phase in ["bridge", "crossing", "mud"]:
		await get_tree().process_frame
		if is_inside_tree() and not get_tree().paused:
			_tick_logs(get_process_delta_time(), false)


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
			Vfx.splash(self, n.global_position + Vector3(0, 0.1, 0), 0.5)      # suda toz kalkmaz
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
	if _kacan_var and not get_tree().paused:
		_kacan_tick(delta)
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
	_bag_ipi(-1)
	# İpi atan kişi: köprüde aşağıdaki iki işçi baştan beri orada; başka yerde en yakın ip adamı kıyıya koşar
	var bx := KURTAR_X if phase == "bridge" else water.x + 13.0
	var bank := _kiyi(bx, yan)
	var atan := _ip_atan(bank, yan)
	# Suya giriş (yayma P4): sıçrama, halkalar, damlalar; eller boşalır (eskiden toz bulutu ve ses)
	Vfx.water_entry(self, Vector3(start.x, ThraceRoad.WATER_Y, start.z), ThraceRoad.WATER_Y, 1.6)
	player.stow_hands(true)
	player.hurt(10.0, Vector3.INF, true)
	var tw := create_tween()
	tw.tween_property(player, "global_position", water, 0.45)
	tw.tween_property(player, "global_position", Vector3(bx - 1.4, water.y + 0.2, water.z + ThraceRoad.dere_z(bx - 1.4) - ThraceRoad.dere_z(water.x)), 2.6).set_trans(Tween.TRANS_SINE)
	var ring_t := 0.0
	while tw.is_running():
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		ring_t -= get_process_delta_time()
		if ring_t <= 0.0:
			ring_t = 0.3
			Vfx.water_ring(self, player.global_position, ThraceRoad.WATER_Y, 0.3, 1.8, 1.4, 0.6)
	# İp havadan gelir, oyuncunun önünde suya düşer. Eller ancak E'ye basınca kapanır (iki el ipi baştan tutuyordu, basmak da
	# basmamak da aynıydı)
	var rope := _tube_node(Color("c8b080"))
	var tutamak := Node3D.new()
	add_child(tutamak)
	player.face(bank + Vector3(0, 0.6, 0))           # ip önden gelsin (yandan gelince kameranın dibinden geçiyordu)
	var ucus := 0.0
	var atan_el := func() -> Vector3:
		return atan.global_position + Vector3(0, 1.0, 0) + (player.global_position - atan.global_position).normalized() * 0.34 if is_instance_valid(atan) else bank + Vector3(0, 0.9, 0)
	var swim_rope := func(tutundu: bool, ucan: float) -> void:
		var a: Vector3 = atan_el.call()
		var su := player.camera.to_global(Vector3(0.05, -0.3, -1.25))
		su.y = ThraceRoad.WATER_Y + 0.03
		if not tutundu:
			var u := smoothstep(0.0, 1.0, minf(ucan, 1.0))
			var uc := a.lerp(su, u) + Vector3(0, sin(u * PI) * 1.5, 0)
			var pts0: Array = Stage.sag_points(a, uc, 0.3 * u, 10)
			if ucan >= 1.0:      # boş ucu suda kıvrılır
				var yn := player.camera.global_transform.basis.x
				yn.y = 0.0
				pts0.append_array([su + yn * 0.18, su + yn * 0.3 + (su - a).normalized() * Vector3(1, 0, 1) * 0.14])
			_tube(rope, pts0, 0.017)
		else:
			var hl := Vector3(-0.12, -0.16, -0.58)
			var hr := Vector3(0.1, -0.19, -0.5)
			player.hold_both(hl, hr)
			var f := _fists()
			var b: Vector3 = f[0]
			# Elden çıkan parça kameradan en az 25-60 cm önde ve aşağıda: önce önde suya yakın bir noktaya, oradan kıyıya
			var lead := player.camera.to_global(Vector3(-0.1, -0.45, -0.95))
			var pts: Array = Stage.sag_points(a, lead, 0.25 * clampf(a.distance_to(lead) / 10.0, 0.2, 1.0), 8)
			pts.append_array([b, f[1], player.camera.to_global(Vector3(0.25, -0.55, -0.7))])
			_tube(rope, pts, 0.017)
		var yo := (su - a).normalized()
		var yu := (Vector3.UP - yo * yo.y).normalized()
		tutamak.global_transform = Transform3D(Basis(yo, yu, yo.cross(yu)), a)
	if is_instance_valid(atan) and is_instance_valid(atan.rig):
		atan.set_activity("")
		atan.face_toward(player.global_position)
		Stage.grip_hold(atan, tutamak, [Vector3(0.13, 0, 0), Vector3(-0.13, 0, 0)], -1.0, 0.12)
	Audio.sfx("whoosh_fly", -14.0, 1.3)
	var t := 0.0
	while true:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var fdt := get_process_delta_time()
		t += fdt
		ucus += fdt / 0.7
		player.global_position += Vector3(0.5 if t < 6.0 else 1.6, 0, 0) * fdt
		swim_rope.call(false, ucus)
		if ucus >= 1.0:
			if ucus - fdt / 0.7 < 1.0:
				Audio.sfx("splash", -14.0, 1.6)
				Vfx.water_ring(self, player.camera.to_global(Vector3(0.05, -0.3, -1.25)), ThraceRoad.WATER_Y, 0.1, 0.7, 0.9, 0.5)
			hud.set_prompt(tr("UI_PROMPT35O_GRAB"))
			if Input.is_action_just_pressed("interact") or (GameState.autotest and t > 0.9):
				break
		if t > 6.0 and t - fdt <= 6.0:      # tutunmadı: akıntı sürükler, taşa çarpar; ipi attıkları yerde bedenine dolarlar
			player.hurt(minf(8.0, maxf(0.0, player.hp - 5.0)), Vector3.INF, true)
			player.shake(0.5)
			Audio.sfx("land_thud", -8.0, 0.8)
		if t > 8.0:
			break
	if el_gizli:
		player.show_remote(true)      # hey-yap'ta gizli olan sağ el ipi tutar
	if is_instance_valid(atan):
		atan.set_activity("lean")
	Audio.sfx("ship_haul", -10.0, 1.2)
	hud.set_prompt("")
	var t2 := 0.0
	while t2 < 1.7:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t2 += get_process_delta_time()
		player.global_position = player.global_position.lerp(bank, minf(1.0, get_process_delta_time() * 2.5))
		swim_rope.call(true, 1.0)
	# Kıyının üstüne kendi adımıyla çıkar, işinin başına kendi yürür (ekran kararıp köprü başında beliriyordu)
	var duz := _gy(bank + Vector3(0.6, 0, yan * (2.2 if phase in ["bridge", "mud"] else 5.0)))
	var cikis := player.global_position
	player.release_both()
	var ctw := create_tween()
	ctw.tween_method(func(k: float) -> void:
		var q := cikis.lerp(duz, k)
		q.y = lerpf(lerpf(cikis.y, duz.y, k), _gy(q).y + 0.05, smoothstep(0.0, 0.35, k)) + 0.05 * absf(sin(k * PI * 3.0))
		player.global_position = q, 0.0, 1.0, cikis.distance_to(duz) / 2.4 + 0.2)
	_ip_yere(rope, bank, duz)
	if is_instance_valid(atan):
		Stage.grip_release(atan)
		atan.set_activity("")
		if level.men.has(atan):
			_adam_donsun(level.men.find(atan))
	tutamak.queue_free()
	await ctw.finished
	player.stow_hands(false)      # sayaç: çamurda _mud'un kendi kaydı eşyayı cepte tutar, yokuş bitince geri gelir
	# Süre bittiyse ya da söz bitmeden bitecekse kurtarma sözü söylenmez: "Vakit doldu, konvoy geldi!" onun sesini
	# beklerken düşüyordu (kalaslar neden gevşek, köprü neden kırıldı hiç söylenmiyordu)
	var soz := "D35O_D_FISHED" if lost else "D35O_T_SWEPT"
	if phase != "bridge" or _bridge_left > GameState.voice_len(hud.voice_stream(soz)) + 0.5:
		hud.bark("SPK_DULGER" if lost else "SPK_TOLGA", soz, 4.0)
	if camur:
		if el_gizli:
			player.show_remote(false)
		_bak(_front_wheel() + Vector3(0, 0.8, 0), 0.7, true)
		if _carry and is_instance_valid(_held):
			_held.visible = true
			_demet_tut()
			player.speed_mult = 0.7
		meter.phase = 0.0
		meter.enabled = olcer
	elif phase != "bridge":
		meter.enabled = olcer
	else:
		_bak(ThraceRoad.PILE + Vector3(0, 0.8, 0), 0.7, true)
	# Islak çıkış: giysiden damlar, ayak altında birikinti, ıslak ayak izleri
	Vfx.water_exit(player, func(x: float, z: float) -> float: return ThraceRoad.ground_y(x, z), 6.0)
	player.frozen = false
	_falling = false


## İpi atan ip adamı arabasının yanına yürüyerek döner
func _adam_donsun(i: int) -> void:
	var m := level.men[i]
	var konak := phase == "night"
	await Stage.approach(m, level.adam_yer(i, konak), 0.0, 2.6, Vector3.ZERO, func(x: float, z: float) -> float: return ThraceRoad.road_y(x, z))
	if not is_instance_valid(m):
		return
	level.adam_al(i)
	if konak:
		m.set_meta("mola", true)
	level.update_convoy(level.convoy_s)


## Bırakılan ip kıyıda yerde kalır; oyuncu uzaklaşıp ona bakmazken kalkar
func _ip_yere(rope: MeshInstance3D, bank: Vector3, duz: Vector3) -> void:
	var y := func(p: Vector3) -> Vector3: return _gy(p) + Vector3(0, 0.03, 0)
	var d := duz - bank
	_tube(rope, ThraceRoad._yumusat([y.call(bank + Vector3(-0.7, 0, 0.1)), y.call(bank + d * 0.25 + Vector3(-0.35, 0, 0)), y.call(bank + d * 0.5 + Vector3(-0.6, 0, 0)),
		y.call(bank + d * 0.62 + Vector3(-0.15, 0, 0)), y.call(bank + d * 0.45 + Vector3(0.05, 0, 0))], 4), 0.017)
	var t := 0.0
	while is_instance_valid(rope) and t < 40.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 3.0 and (player.global_position.distance_to(bank) > 14.0 or not player.camera.is_position_in_frustum(bank + d * 0.5)):
			break
	if is_instance_valid(rope):
		rope.queue_free()


## Düşene ipi atacak kişi. Köprüde aşağıda bekleyen işçi; çamurda, yokuşta, konakta en yakın ip adamı kıyıya koşar
func _ip_atan(bank: Vector3, yan: float) -> Person:
	if phase == "bridge":
		return kurtarici[0] if not kurtarici.is_empty() else null
	var en: Person = null
	for i in mini(12, level.men.size()):
		var m := level.men[i]
		if en == null or m.global_position.distance_to(bank) < en.global_position.distance_to(bank):
			en = m
	if en == null:
		return null
	level.adam_ayir(level.men.find(en))
	var yer := _gy(bank + Vector3(-0.7, 0, yan * 0.4))
	if en.global_position.distance_to(yer) > 15.0:      # uzaktaysa kıyının ardından gelir
		en.global_position = _gy(bank + Vector3(-1.5, 0, yan * 9.0))
	Stage.approach(en, yer, 0.0, 5.0, Vector3.ZERO, func(x: float, z: float) -> float: return ThraceRoad.road_y(x, z))
	return en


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
		for i in ThraceRoad.ARKADAN:
			level.adam_ayir(i)
			level.men[i].remove_meta("stage_walk")
			level.men[i].global_position = _adam_yeri(i)
			level.men[i].face_toward(Vector3(0, 0, -6.0))
		level.arkaya(1.0)
		level.update_convoy(s)
		await hud.fade_to(0.0, 0.4)
	else:
		s = maxf(level.convoy_s, CROSS_S0)
		_bak(Vector3(0, 1.4, -6.0), 0.9)
	player.frozen = true
	player.free_look = true
	_sirada("SPK_DROVER", "D35O_DR_01", 4.0)      # köprü bitince söylenen iki sözün ardında 8 sn bekleyip düşüyordu
	var creaked := false
	# En sondaki gevşek kalas: öndeki arabanın tekeri tam ona gelince döner (araba 6 m geride sağlam kalasın üstündeydi)
	var kotu := -1
	for i in 6:
		if _plank_state[i] == "loose":
			kotu = i
	var kirilir := float(ThraceRoad.PLANKS[kotu]) if loose >= 2 else 0.0
	while s < S_MUD:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		s += dt * 3.2
		level.update_convoy(s)
		level.spin_wheels(dt * 3.2)
		var teker := level.wagons[0].global_position.z + (level.wagons[0].get_meta("on_teker", Vector3(-1.2, 0, 1.6)) as Vector3).z
		if not creaked and teker > kirilir:
			creaked = true
			if loose >= 2:
				await _bridge_breaks(kotu)
			elif loose == 1:
				Audio.sfx("ship_haul", -2.0, 0.7)
				hud.bark("SPK_DULGER", "D35O_D_CREAK", 3.5)
	level.update_convoy(S_MUD)
	player.free_look = false
	for i in ThraceRoad.ARKADAN:      # karşıda bekleyen adamlar arabalarının iplerini alır
		_adam_ipe(i)


## Önden geçen adamın karşıdaki yeri (arabası gelince yanında olacağı yer)
func _adam_yeri(i: int) -> Vector3:
	var x := -2.55 if i % 2 == 0 else 2.55
	var z := S_MUD - 1.0 - (i / 2) * 3.15
	return Vector3(x, ThraceRoad.road_y(x, z), z)


func _adam_ipe(i: int) -> void:
	var m := level.men[i]
	m.look_target = null
	if not GameState.autotest:
		var tw := m.create_tween()
		tw.tween_property(m, "rotation:y", m.rotation.y + wrapf(-signf(m.global_position.x) * 0.45 - m.rotation.y, -PI, PI), 0.6)
		await tw.finished
	if is_instance_valid(m):
		level.adam_al(i)


var _adam_yolda := false


## Dördüncü bağdan sonra (ya da süre daralınca) sekiz ip adamı molayı bırakıp köprü başına gelir, geçişi bekler
func _adamlar_gelsin() -> void:
	if _adam_yolda:
		return
	_adam_yolda = true
	for i in ThraceRoad.ARKADAN:
		level.adam_ayir(i)
		var x := -2.9 if i % 2 == 0 else 2.9
		_adam_yuru(i, [Vector3(x, 0, -17.2 - (i / 2) * 1.4)], 2.2, 0.35 * (3 - i / 2))


func _adam_yuru(i: int, noktalar: Array, hiz: float, bekle := 0.0) -> void:
	var m := level.men[i]
	if bekle > 0.0:
		await get_tree().create_timer(bekle, false).timeout
	while is_instance_valid(m) and m.has_meta("stage_walk"):      # süren yürüyüş biter
		await get_tree().process_frame
	for p: Vector3 in noktalar:
		if not is_instance_valid(m) or not m.has_meta("serbest"):
			return
		await Stage.approach(m, Vector3(p.x, ThraceRoad.road_y(p.x, p.z), p.z), 0.0, hiz, Vector3.ZERO, func(x: float, z: float) -> float: return ThraceRoad.road_y(x, z))
	if is_instance_valid(m) and m.has_meta("serbest"):
		m.face_toward(Vector3(0, m.global_position.y, -6.0))


## Döner: oyuncu karşıya vardı mı (45 sn'de varmadıysa bölüm onu eskisi gibi karşıya alır)
func _kopruden_gec() -> bool:
	player.frozen = false
	_urban_gecer()
	_adamlar_gelsin()
	for i in ThraceRoad.ARKADAN:      # sekiz adam konvoydan önce, ikişer ikişer
		var x := -0.6 if i % 2 == 0 else 0.6
		_adam_yuru(i, [Vector3(x, 0, -10.6), Vector3(x, 0, 10.8), _adam_yeri(i)], 2.7, 1.0 + 0.7 * (i / 2))
	level.arkaya(1.0, 6.0)
	var vardi := 0.0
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
		var p := player.global_position
		if p.z > 9.0 and absf(p.x) > 3.2 and Vector2(p.x - yer.x, p.z - yer.z).length() < 6.0:
			vardi += dt      # öküzler köprüye girmeden son adam yolu boşaltsın
			hud.set_objective("")
			var gecti := true
			for i in ThraceRoad.ARKADAN:
				if level.men[i].global_position.z < -4.0:
					gecti = false
			if gecti or vardi > 14.0:
				break
			continue
		hud.set_objective(tr("UI_OBJ35O_GEC"), yer + Vector3(0, 1.3, 0))
		if t > 14.0 and not seslendi:
			seslendi = true
			IsDurumu.seslen(level.men, player)
	hud.set_objective("")
	return t < 45.0


## Urban köprüden, oyuncunun önünden geçer (düz çizgi derenin içinden gidiyordu: 1,2 m suda yürüyordu)
func _urban_gecer() -> void:
	var gz := func(x: float, z: float) -> float: return ThraceRoad.road_y(x, z)
	for p: Vector3 in [Vector3(-1.3, 0, -14.9), Vector3(0.55, 0, -10.6), Vector3(0.55, 0, 10.8), Vector3(-3.6, 0, S_MUD + 2.0)]:
		if phase != "crossing" or not is_instance_valid(urban):
			return
		await Stage.approach(urban, Vector3(p.x, ThraceRoad.road_y(p.x, p.z), p.z), 0.0, 2.5, Vector3.ZERO, gz)


func _bridge_breaks(bad: int) -> void:
	broke = true
	slips += 1
	preload("res://scripts/ui/tutanak.gd").yaz("dere", 1.2)
	print("BRIDGE broke") if GameState.autotest else null
	# Oyuncudan yana ucu boşalan kalas aşağı döner, öndeki arabanın o yandaki tekeri döşemenin altına iner; yalnız o araba yatar
	var p: Node3D = level.planks[bad]
	var pz := float(ThraceRoad.PLANKS[bad])
	var rest_rot: Vector3 = p.rotation
	var rest_pos: Vector3 = p.position
	var ac := 0.6
	_bak(Vector3(1.0, 0.2, pz), 0.5)
	Audio.sfx("wood_creak", 0.0, 0.7)
	var tw := p.create_tween().set_parallel(true)
	tw.tween_property(p, "rotation:z", -ac, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(p, "position", rest_pos + Vector3(-1.45 + 1.45 * cos(ac), -1.45 * sin(ac), 0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	level.kaydir(0, [0.12, -0.27, -0.28, 0.07], 0.42, Tween.TRANS_BACK)
	get_tree().create_timer(0.32, false).timeout.connect(func():
		Audio.sfx("splash", 2.0, 0.8)
		Audio.sfx("land_thud", 0.0, 0.6)
		Vfx.water_entry(self, Vector3(1.5, ThraceRoad.WATER_Y, pz), ThraceRoad.WATER_Y, 1.7)
		level.sarsinti = 0.8
		Fx.trauma(0.5))
	hud.bark("SPK_DULGER", "D35O_D_BREAK", 4.5, true)      # teker düşerken bağırır, süren sözü beklemez
	for o: Ox in level.oxen:
		o.bellow()
	# Arkadaki dört adam iter, en yakın sırıkçı sırığını arabanın altına sokup kaldırır, karşıdakiler irkilir
	var pm: Person = _pole_men[0 if pz < 0.0 else 1] if _pole_men.size() == 2 else null
	for i in level.men.size():
		if i >= ThraceRoad.ARKADAN:
			level.men[i].set_activity("push")
		elif i % 2 == 1:
			level.men[i].emote("surprise")
	await get_tree().create_timer(1.2, false).timeout
	if pm:
		pm.set_meta("pole_tgt", Vector3(0.2, 0.42, clampf(pz, pm.global_position.z - 2.4, pm.global_position.z + 2.4)))
	await get_tree().create_timer(2.3, false).timeout
	# Teker çıkarılır, kalas yeniden çakılır: konvoy bu açıklıktan artık sağlam kalasın üstünden geçer
	Audio.sfx("heave_shout", -2.0)
	level.kaydir(0, [0.0, 0.0, 0.0, 0.0], 1.1)
	await get_tree().create_timer(0.7, false).timeout
	var fix := p.create_tween().set_parallel(true)
	fix.tween_property(p, "rotation", rest_rot, 0.7)
	fix.tween_property(p, "position", rest_pos, 0.7)
	Audio.sfx("ship_haul", -4.0, 1.2)
	await fix.finished
	level.lash_rings(bad, 2, false)
	Audio.sfx("land_pot", -8.0, 1.2)
	level.kay.clear()
	if pm:
		pm.remove_meta("pole_tgt")
	for i in range(ThraceRoad.ARKADAN, level.men.size()):
		level.men[i].set_activity("")
	_bak(Vector3(0, 1.4, 2.0), 0.7)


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
var _batik0 := 0.0       # son demet konduğunda araba ne kadar batmıştı: çekişin gücü buna bağlı, çıktıkça sıfıra iner
var _demetsiz_t := 0.0   # "demetsiz çekilmez" sözünün arası


# ---- oyuncunun ipi: öndeki arabanın boş ip ucu. Ritim yalnız ip eldeyken işler (uzaktan, eli boş, düğmeye basınca araba yürüyordu)

const KAMCI_T := 1.4
var _ip_elde := false
var _cek_ip: MeshInstance3D
var _ip_yok_t := 0.0         # kopan ip yeniden bağlanana dek
var _kamci: MeshInstance3D   # kopacak ipin süpüreceği yer (yerde)
var _kacan := false


## İpi tutanın yeri: öndeki arabanın üç metre önünde, yolun sağında; arabaya dönük, geri geri çeker
func _cek_yer() -> Vector3:
	return _gy(Vector3(2.5, 0, level.wagons[0].global_position.z + 3.0))


func _ip_halka() -> Vector3:
	var w: Node3D = level.wagons[0]
	var hk: Vector3 = w.get_meta("halka", Vector3(1.12, 1.12, 0.35))
	return w.to_global(Vector3(hk.x, hk.y, hk.z + 0.5))


func _ip_tut() -> void:
	_ip_elde = true
	meter.phase = 0.0
	if GameState.autotest:
		return
	player.pinned = true
	Audio.sfx("cloth", -10.0, 0.9)
	_bak(_front_wheel() + Vector3(0, 0.75, 0), 0.6, true)      # yerdeki uçtan başını kaldırır: çekerken yere bakılıyordu


func _ip_birak() -> void:
	if not _ip_elde:
		return
	_ip_elde = false
	if GameState.autotest:
		return
	player.pinned = false
	player.release_both()


func _cek_tick(dt: float) -> void:
	_ip_yok_t = maxf(0.0, _ip_yok_t - dt)
	meter.bekle = _bundles_set < _bundles_needed or not _ip_elde or _okuz_hal == 1 or _whip_t >= 0.0 or _ip_yok_t > 0.0
	if _bundles_set < _bundles_needed:
		return
	if GameState.autotest:
		if not _ip_elde and _okuz_hal != 1 and _whip_t < 0.0 and _ip_yok_t <= 0.0:
			_ip_tut()
		return
	if not is_instance_valid(_cek_ip):
		_cek_ip = _tube_node(Color("c8b080"))
	_cek_ip.visible = _ip_yok_t <= 0.0
	var h := _ip_halka()
	var yer := _cek_yer()
	if _whip_t >= 0.0:
		# İp gerilir, lif lif açılır; sonra kopup ileriden yana savrulur
		var g := KAMCI_T - _whip_t
		var uc := yer + Vector3(0, 1.0, 0)
		if g < 0.95:
			var tit := Vector3(sin(g * 90.0), cos(g * 77.0), 0) * 0.025
			_tube(_cek_ip, [h, h.lerp(uc, 0.35) + tit, h.lerp(uc, 0.7) - tit, uc, _gy(uc + Vector3(0.25, 0, 0.5)) + Vector3(0, 0.03, 0)], 0.017)
		else:
			var a := lerpf(PI * 0.42, -PI * 0.3, smoothstep(0.95, KAMCI_T, g))
			var yon := Vector3(cos(a), 0, sin(a))
			var geri := Vector3(-yon.z, 0, yon.x)
			_tube(_cek_ip, [h, h + yon * 1.3 + geri * 0.25 + Vector3(0, 0.3, 0), h + yon * 2.5 + geri * 0.8 + Vector3(0, 0.45, 0), h + yon * 3.4 + geri * 1.7 + Vector3(0, 0.25, 0)], 0.017)
	elif _ip_elde:
		player.global_position = player.global_position.lerp(yer, minf(1.0, dt * 6.0))
		var son := clampf(1.0 - _son_cekis * 2.2, 0.0, 1.0)      # çekişte kollar geri gelir
		# Fren ipindeki tutuş: sol yumruk önde, sağ yumruk geride, sırtları yukarıda (ipin doğrultusu kolunkiyle aynı olunca
		# iki_tut eksen bulamıyor, avuç açık kalıyordu)
		var sag := Vector3(0.12, -0.235 - 0.02 * son, -0.5 + 0.1 * son)
		player.hold_both(Vector3(-0.1, -0.19 - 0.02 * son, -0.64 + 0.12 * son), sag)
		var f := _fists()
		var arka := player.camera.to_global(sag + Vector3(0.16, -0.32, 0.1))
		var pts: Array = Stage.sag_points(h, f[0], 0.02 + 0.1 * (1.0 - son), 8)
		pts.append_array([f[1], arka])
		_tube(_cek_ip, pts, 0.016)
	else:
		# Yerde: halkadan sarkar, tutulacak yerde kıvrılır
		var y := func(p: Vector3) -> Vector3: return _gy(p) + Vector3(0, 0.03, 0)
		var dip: Vector3 = y.call(h + Vector3(0.35, 0, 0.5))
		var ps: Array = [h, h.lerp(dip, 0.4) + Vector3(0.05, -0.15, 0), dip, y.call(dip.lerp(yer, 0.5) + Vector3(0.12, 0, 0)), y.call(yer + Vector3(-0.1, 0, -0.35)),
			y.call(yer + Vector3(0.2, 0, -0.1)), y.call(yer + Vector3(0.05, 0, 0.22)), y.call(yer + Vector3(-0.22, 0, 0.02)), y.call(yer + Vector3(-0.02, 0, -0.16))]
		_tube(_cek_ip, ThraceRoad._yumusat(ps, 4), 0.017)


## Elle tutulacak ipin yanında mı
func _ip_yakin() -> bool:
	return _bundles_set >= _bundles_needed and not _ip_elde and _okuz_hal != 1 and _whip_t < 0.0 and _ip_yok_t <= 0.0 \
		and Vector2(player.global_position.x - _cek_yer().x, player.global_position.z - _cek_yer().z).length() < 2.2


## Kopacak ipin süpüreceği yer: öndeki arabanın yanı ve önü (_snap_resolve'daki kutuyla aynı)
func _kamci_yer(on: bool) -> void:
	if not on:
		if is_instance_valid(_kamci):
			_kamci.queue_free()
		_kamci = null
		return
	if is_instance_valid(_kamci) or GameState.autotest:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := level.wagons[0].global_position
	var nx := 5
	var nz := 12
	var kose := func(i: int, j: int) -> Array:
		var u := float(i) / nx
		var v := float(j) / nz
		var x := lerpf(1.35, 3.05, u)
		var z := w.z + lerpf(-4.5, 4.5, v)
		var a := 0.34 * smoothstep(0.0, 0.12, v) * smoothstep(0.0, 0.12, 1.0 - v) * (0.55 + 0.45 * u)
		return [Vector3(x, ThraceRoad.ground_y(x, z) + 0.035, z), Color(0.95, 0.3, 0.16, a)]
	for i in nx:
		for j in nz:
			for q: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var k: Array = kose.call(q[0], q[1])
				st.set_color(k[1])
				st.set_normal(Vector3.UP)
				st.add_vertex(k[0])
	_kamci = MeshInstance3D.new()
	_kamci.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_kamci.material_override = m
	_kamci.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kamci.set_meta("no_walk", true)
	_kamci.set_meta("no_occlude", true)
	add_child(_kamci)


## Gerilen ipin yanındaki adam yana kaçar, tehlike geçince döner (nereye kaçılacağını o gösterir)
func _adam_kacar() -> void:
	if _kacan or GameState.autotest:
		return
	_kacan = true
	var m := level.men[1]
	var gz := func(x: float, z: float) -> float: return ThraceRoad.road_y(x, z)
	level.adam_ayir(1)
	m.emote("surprise")
	await Stage.approach(m, _gy(m.global_position + Vector3(2.5, 0, 0.2)), 0.0, 3.2, Vector3.ZERO, gz)
	if is_instance_valid(m):
		m.face_toward(level.wagons[0].global_position)
	while phase == "mud" and (_tension >= 2 or _whip_t >= 0.0 or _ip_yok_t > 0.0):
		await get_tree().process_frame
	if is_instance_valid(m) and m.has_meta("serbest"):
		if phase == "mud":
			await Stage.approach(m, Vector3(2.55, 0, level.convoy_s - 1.0), 0.0, 2.2, Vector3.ZERO, gz)
		level.adam_al(1)
	_kacan = false


func _mud() -> void:
	phase = "mud"
	_bundles_needed = 4 if broke else 3
	_mud_t = 0.0
	player.frozen = false
	_camur_cukuru()
	_bak(_front_wheel())
	player.stow_hands(true)        # 3. tur: çamurda eşya cepte (çalı demeti taşırken ve çekerken elde leblebi vardı)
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
		"yer": func() -> Vector3: return _front_wheel() if _carry else (_cek_yer() if _bundles_set >= _bundles_needed else ThraceRoad.BUNDLES),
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
		_demetsiz_t = maxf(0.0, _demetsiz_t - dt)
		meter.modulate.a = move_toward(meter.modulate.a, 1.0 if _ip_elde else 0.0, dt * 4.0)      # ritim göstergesi yalnız ip eldeyken (demet atılırken, öküzün yanında istemin üstüne biniyordu)
		level.yol_ac = move_toward(level.yol_ac, 1.0 if _bundles_set < _bundles_needed else 0.0, dt * 0.8)
		if _bundles_set < _bundles_needed:
			level.sink = 0.45 * minf(1.0, _mud_t / 30.0)
		else:      # çekildikçe çukurdan çıkar ("Çıktı!" denirken teker hâlâ toprağa gömülüydü)
			level.sink = _batik0 * (1.0 - clampf(_row_g / ROW_GOAL, 0.0, 1.0))
		var once_s := level.convoy_s
		level.update_convoy(S_MUD + _row_ilerle(dt) + _sal)
		if level.men.size() > 12:      # Urban ipin ucunda arabayla yürür
			urban.global_position = _gy(urban.global_position + Vector3(0, 0, level.convoy_s - once_s))
		_cek_tick(dt)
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
		var wheel := _front_wheel()
		if _bundles_set < _bundles_needed:
			hud.set_objective(tr("UI_OBJ35O_BUNDLE") % [_bundles_set, _bundles_needed], wheel if _carry else ThraceRoad.BUNDLES + Vector3(0, 1.0, 0))
		elif _ip_elde or _whip_t >= 0.0 or _ip_yok_t > 0.0:
			hud.set_objective(tr("UI_OBJ35O_HEAVE") % [int(_row), int(ROW_GOAL)])
		else:
			hud.set_objective(tr("UI_OBJ35O_IP"), _cek_yer() + Vector3(0, 0.7, 0))
		var pr := ""
		if _carry and player.global_position.distance_to(wheel) < 2.4:
			pr = "UI_PROMPT35O_WHEEL"
		elif not _carry and _bundles_set < _bundles_needed and player.global_position.distance_to(_gy(ThraceRoad.BUNDLES)) < 2.6:
			pr = "UI_PROMPT35O_BUNDLE"
		elif _ip_yakin():
			pr = "UI_PROMPT35O_IP"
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
	hud.set_red_progress(0.0)
	meter.modulate.a = 1.0
	level.yol_ac = 0.0
	_ritim(false)
	_ip_birak()
	_kamci_yer(false)
	level.ip_al(urban)
	if is_instance_valid(_cek_ip):
		_cek_ip.queue_free()
	hud.set_prompt("")
	hud.set_objective("")
	hud.set_qte("")
	hud.bark("SPK_URBAN", "D35O_U_FREE", 3.5)
	# Teker çukurdan fırlar: çamur sıçrar, ip adamları sevinir
	for k in 3:
		Vfx.dust(self, _front_wheel() + Vector3(randf_range(-0.5, 0.5), 0.2, randf_range(-0.6, 0.4)), 0.5)
	Audio.sfx("splash", -4.0, 0.6)
	Fx.trauma(0.35)
	for i in level.men.size():
		if i % 3 == 0:
			level.men[i].emote("cheer")
	while _row_g < _row:      # son çekişin yolu
		await get_tree().process_frame
		if not get_tree().paused:
			var ig := _row_ilerle(get_process_delta_time())
			level.sink = _batik0 * (1.0 - clampf(_row_g / ROW_GOAL, 0.0, 1.0))
			level.update_convoy(S_MUD + ig)
	await get_tree().create_timer(2.1, false).timeout
	player.frozen = true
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
	_ip_birak()      # ip elden bırakılır: öküzün yanına gidilir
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
		var adam: Person = level.men[1] if level.men.size() > 1 else null
		if adam:
			_urban_ipte_cek(adam)
	hud.set_red_progress(clampf(_son_cekis / 3.2, 0.02, 1.0), tr("UI_35O_DURMA"))      # ne kadar kaldığı görünür (eski uzun yazı kutusundan taşıyordu)
	if _son_cekis > 3.2:
		_row = maxf(9.0, _row - dt * 0.22)
		_row_g = minf(_row_g, _row)
		if fmod(_son_cekis, 1.0) < dt:
			Audio.sfx("wood_creak", -10.0, 0.7)


## Tekerlerin battığı yer: dingil ağırlığı çamuru iki yana ve tekerin önüne sıkıp kabartır, ortada ıslak iz kalır. Araba
## oturdukça kabarır (ilk hâli burgulu krema topağı gibiydi)
func _camur_cukuru() -> void:
	var w: Node3D = level.wagons[0]
	var o: Vector3 = w.get_meta("on_teker", Vector3(-1.2, 0.0, 1.6))
	for yan: float in [-1.0, 1.0]:
		var c := Vector3(w.global_position.x + yan * absf(o.x), 0, w.global_position.z + o.z)
		var gur := FastNoiseLite.new()
		gur.seed = 35 + int(yan)
		gur.frequency = 1.0
		var yuk := func(u: float, v: float) -> float:      # u: tekerin yanı, v: gidiş yönü (m)
			var boy := smoothstep(-1.7, -0.7, v) * (1.0 - smoothstep(0.35, 0.95, v))
			var a := absf(u + 0.05 * gur.get_noise_2d(v * 2.2, 7.0))
			var sirt := smoothstep(0.09, 0.27, a) * (1.0 - smoothstep(0.3, 0.72 + 0.16 * gur.get_noise_2d(v * 1.7, u * 0.6 + 20.0), a))
			var burun := exp(-pow((v - 0.62) / 0.2, 2.0)) * (1.0 - smoothstep(0.12, 0.42, a)) * 0.1      # tekerin önüne yığılan
			var kaba := gur.get_noise_2d(u * 3.4, v * 3.4) * 0.05 + gur.get_noise_2d(u * 9.0 + 40.0, v * 9.0) * 0.024
			var kenar := (1.0 - smoothstep(0.62, 0.92, absf(u))) * smoothstep(-1.9, -1.45, v) * (1.0 - smoothstep(0.85, 1.12, v))
			return (sirt * boy * (0.17 + 0.09 * gur.get_noise_2d(v * 1.3, signf(u) * 9.0)) + burun + (kaba + 0.028) * (0.35 + 0.65 * boy)) * kenar - 0.045 * (1.0 - kenar)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nu := 34
		var nv := 52
		for j in nv + 1:
			for i in nu + 1:
				var u := lerpf(-0.95, 0.95, float(i) / nu)
				var v := lerpf(-1.95, 1.15, float(j) / nv)
				var g := _gy(c + Vector3(u, 0, v)).y - _gy(c).y
				st.set_uv(Vector2(u, v))
				st.add_vertex(Vector3(u, g + float(yuk.call(u, v)), v))
		for j in nv:
			for i in nu:
				var a := j * (nu + 1) + i
				for q: int in [a, a + 1, a + nu + 2, a, a + nu + 2, a + nu + 1]:
					st.add_index(q)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.name = "CamurIzi"
		mi.mesh = st.commit()
		mi.set_meta("no_walk", true)
		add_child(mi)
		mi.global_position = _gy(c)
		preload("res://scripts/level/zemin.gd").kutu_zemin(mi, Color("45372a"), "trakya")
		if not GameState.autotest:
			mi.scale.y = 0.05
			mi.create_tween().tween_property(mi, "scale:y", 1.0, 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_iz_suyu(c)


## Tekerin izinde biriken çamurlu su: yoldaki birikintilerin aynısı, dar ve uzun
func _iz_suyu(c: Vector3) -> void:
	var yol := level.get_node_or_null("Birikinti") as MeshInstance3D
	if yol == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(c.x * 10.0) + 91
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Nature._soft_blob(st, rng, Vector2.ZERO, 0.5, 20, 0.92)
	var su := MeshInstance3D.new()
	su.mesh = st.commit()
	su.material_override = yol.material_override
	su.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	su.set_meta("no_walk", true)
	add_child(su)
	su.global_position = _gy(c + Vector3(0, 0, -0.75)) + Vector3(0, 0.035, 0)
	su.scale = Vector3(0.3, 1.0, 1.25)


## Urban da öndeki arabanın ipine girer: kendi ipi elinde (boş elle asılma duruşuna geçiyordu)
func _urban_ipte_cek(adam: Person) -> void:
	await Stage.approach(urban, _gy(adam.global_position + Vector3(0.95, 0, -0.7)), 0.0, 2.8, Vector3.ZERO,
		func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y)
	if phase == "mud" and is_instance_valid(urban) and _row < ROW_GOAL:
		urban.look_target = null
		urban.rotation.y = -0.45
		level.ip_ver(urban)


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
	_held.position = Vector3(0.0, -0.41, -0.8)
	_demet_tut()
	Props.cyl(_held, 0.28, 1.2, Vector3.ZERO, Color("7a6a3a"), Vector3(0, 0, 80), 7)
	Props.strip_outlines(_held)
	EsyaModel.k38_el(_held, "cali_demeti", Transform3D(Basis(Vector3.BACK, deg_to_rad(86.0)) * Basis.from_scale(Vector3(0.95, 0.9, 0.95)), Vector3.ZERO))      # G38
	player.speed_mult = 0.7
	Audio.sfx("land_pot", -10.0, 0.8)


## Demet iki avucun üstünde, kucakta (sol yumruk üstüne konmuştu, sağ el boş havadaydı)
func _demet_tut() -> void:
	player.avuclarla(Vector3(-0.3, -0.53, -0.75), Vector3(0.3, -0.53, -0.75))


func _place_bundle() -> void:
	if not _carry:
		return
	_carry = false
	var elden := _held.global_position
	_held.queue_free()
	player.release_both()
	player.speed_mult = 1.0
	_demet_ser(elden)


## Demet tekerin önüne serilir
func _demet_ser(elden := Vector3.INF) -> void:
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
	if elden != Vector3.INF and not GameState.autotest:      # atılan demet uçar, çamura şap diye oturur
		var kalk := elden - at
		yer.position = kalk
		var utw := yer.create_tween()
		utw.tween_method(func(k: float) -> void: yer.position = kalk * (1.0 - k) + Vector3(0, 0.45 * sin(PI * k), 0), 0.0, 1.0, 0.38)
		utw.tween_callback(func() -> void:
			Audio.sfx("land_pot", -6.0, 0.6)
			Audio.sfx("splash", -14.0, 0.6)
			Vfx.dust(self, at, 0.35))      # çamur (beyaz su damlaları dalların üstünde duruyordu)
	else:
		Audio.sfx("land_pot", -6.0, 0.6)
	if _bundles_set >= _bundles_needed:
		level.sink = maxf(0.15, level.sink - 0.2)
		_batik0 = level.sink
		meter.phase = 0.0


func _on_stroke(good: bool) -> void:
	match phase:
		"mud":
			_heave(good)


func _heave(good: bool) -> void:
	if _whip_t >= 0.0 or _okuz_hal == 1:      # öküz yerdeyken koşum yürümez, zamansız çekiş de sayılmaz
		return
	if _bundles_set < _bundles_needed:
		# Demetler konmadan çekilmez: araba yerinde sallanıp geri oturur, söz söylenir; halat gerilmez, kayma sayılmaz
		if _demetsiz_t <= 0.0:
			_demetsiz_t = 7.0
			hud.bark("SPK_URBAN", "D35O_U_SLIP", 2.5)
			Audio.sfx("wood_creak", -8.0, 0.7)
			var stw := create_tween()
			stw.tween_property(self, "_sal", 0.22, 0.3)
			stw.tween_property(self, "_sal", 0.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		return
	if not _ip_elde:
		return
	if not good:
		# Kırmızıda: geri kayar, halat gerilir
		slips += 1
		print("SLIP %d" % slips) if GameState.autotest else null
		_row = maxf(0.0, _row - 1.0)
		Audio.sfx("land_thud", -6.0, 0.6)
		# Halatı koparan üçüncü çekişte yalnız "HALAT! Yana!": "Zamansız çektin" sözünün (3,6 sn) ardına düşüyor, 0,8 sn'lik
		# kaçma süresi çoktan bitmiş oluyordu
		if _tension < 2:
			hud.bark("SPK_URBAN", "D35O_U_SLIP_TIME", 2.5)
		_tension += 1
		if _tension == 2:
			hud.bark("SPK_URBAN", "D35O_U_ROPE", 3.0)
			_kamci_yer(true)
			_adam_kacar()
		if _tension >= 3:
			_tension = 0
			_whip_t = KAMCI_T      # tutulan yer alanın içinde: dışına iki adım
			_ip_birak()
			hud.set_qte(tr("UI_HINT35O_SNAP"))
			hud.bark("SPK_URBAN", "D35O_U_SNAP", 2.0, true)
			Audio.sfx("wood_creak", 2.0, 1.5)
			get_tree().create_timer(0.95, false).timeout.connect(func():
				Audio.sfx("kick_metal", 0.0, 0.5)
				Audio.sfx("whoosh_fly", -2.0, 0.8))
		return
	_cekis_n += 1
	_cekis(1.5 if _batik0 < 0.2 else 1.0)      # geç kalınan araba daha derinde: her çekiş daha az yürütür


var _sal := 0.0                # demetsiz çekişte arabanın boş sallanışı (m)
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
		if b.has_meta("body") and is_instance_valid(b.get_meta("body")):
			(b.get_meta("body") as Node).queue_free()
		_taken += 1
		# Demet kucağında gider (eli boş yürüyor, demet tekerin önünde beliriyordu)
		urban.carry("sack")
		if is_instance_valid(urban._carried):
			for c in urban._carried.get_children():
				c.queue_free()
			EsyaModel.k38_el(urban._carried, "cali_demeti", Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3(0.95, 0.8, 0.95)), Vector3(0, 0.04, 0)))
	await Stage.approach(urban, _front_wheel(), 1.4, 1.7, Vector3.ZERO, gz)
	var yuk := urban.drop_carry()
	if yuk:
		yuk.queue_free()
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
	for i in level.men.size():      # yanlardakiler ipe asılır, arkadakiler iter
		if not level.men[i].has_meta("serbest"):
			level.men[i].set_activity("push" if i >= ThraceRoad.ARKADAN and i < 12 else "lean")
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


## Halat koptu: kamçı alanındaysan (yerdeki kırmızı şerit) −20 can ve yere düşersin; 6 sn kayıp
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
	_kamci_yer(false)
	_ip_yok_t = 6.0      # adamlar kalkar, ip yeniden bağlanır
	for i in [0, 2, 3]:
		level.men[i].set_activity("fall")
	await get_tree().create_timer(4.5, false).timeout
	for i in [0, 2, 3]:
		level.men[i].set_activity("")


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
var _usta_tut: Node3D          # Urban'ın elindeki yer (ipin üstünde)
var _usta_hal := ""            # "kazik": aktarmada ilk kazıkta kuyruğu tutar; "arka": son inişte gergin ipe asılır
var _tasiyor := false          # oyuncu ipin ucunu ikinci kazığa götürüyor


## Urban'ın iki eli ipte: tutamak düğümü ipin üstünde, ekseni ip boyunca
func _usta_ipe(yer: Vector3, yon: Vector3) -> void:
	if not is_instance_valid(_usta_tut):
		_usta_tut = Node3D.new()
		add_child(_usta_tut)
	var y := (Vector3.UP - yon * yon.y).normalized()
	_usta_tut.global_transform = Transform3D(Basis(yon, y, yon.cross(y)), yer)


func _usta_birak() -> void:
	_usta_hal = ""
	Stage.grip_release(urban)
	urban.set_activity("")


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
	if _usta_hal in ["kos", "tek", "getir"]:      # takoz evresi: ip Urban'da, oyuncunun elleri boş
		_ip_ustada(axle, post, w_in, pts)
		return
	if _tasiyor:
		# İp ilk kazıkta sarılı: kuyruğunu Urban tutar, boş ucu oyuncunun elinde ardından sürünür
		var up := urban.global_position
		var to_u := Vector3(up.x - post.x, 0, up.z - post.z).normalized()
		var u_out := post + to_u * 0.27 + Vector3(0, 1.22, 0)
		var el := post + to_u * 0.86 + Vector3(0, 1.08, 0)
		_usta_ipe(el, to_u)
		player.hold_both(Vector3(-0.15, -0.17, -0.58), Vector3(0.09, -0.2, -0.5))
		var ff := _fists()
		var son: Vector3 = ff[1]
		var y0 := _gy(up + to_u * 0.35) + Vector3(0, 0.03, 0)
		var geri := player.camera.global_transform.basis.z
		geri.y = 0.0
		var y1 := _gy(pp + geri.normalized() * 1.1) + Vector3(0, 0.03, 0)
		var yp: Array = [u_out, el, el + to_u * 0.25 + Vector3(0, -0.3, 0), y0]
		var boy := y0.distance_to(y1)
		for j in range(1, 7):
			var q := y0.lerp(y1, float(j) / 7.0) + Vector3(0.18 * sin(j * 1.9) * minf(1.0, boy / 5.0), 0, 0)
			yp.append(_gy(q) + Vector3(0, 0.03, 0))
		yp.append_array([y1, ff[0].lerp(y1, 0.35) + Vector3(0, -0.1, 0), ff[0], son, player.camera.to_global(Vector3(0.2, -0.45, -0.7))])
		_tube(_brake_near, yp)
		Stage.rope_to(_brake_rope, pts)
		return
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
		if _usta_hal == "arka":      # Urban aynı ipte, kazıkla oyuncunun arasında: çekince elleri geri gelir
			var yn := (w_out - l).normalized()
			var uq := w_out.lerp(l, 0.4) - yn * (0.2 * _usta_cek) + Vector3(0, -0.04, 0)
			_usta_ipe(uq, yn)
			pts_near = [w_out, uq + yn * 0.2, uq - yn * 0.2]
			pts_near.append_array(Stage.sag_points(uq - yn * 0.2, l, 0.02 if squeeze else 0.06, 5).slice(1))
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


## Takoz evresinde ip Urban'da: ikinci kazıkta kuyruğu tek başına tutar ("kos": oraya varana dek yerde), takozdan sonra ucunu
## üçüncü kazığa taşır ("getir")
func _ip_ustada(axle: Vector3, post: Vector3, w_in: Vector3, pts: Array) -> void:
	var up := urban.global_position
	var yer := func(p: Vector3) -> Vector3: return _gy(p) + Vector3(0, 0.03, 0)
	if _usta_hal == "getir":
		var el := urban.to_global(Vector3(0, 1.0, 0.36))
		var yon := Vector3(axle.x - el.x, 0, axle.z - el.z).normalized()
		_usta_ipe(el, yon)
		var bol: Array = [axle]
		for j in range(1, 10):
			var q := axle.lerp(el, j / 10.0)
			q.x += 0.2 * sin(j * 1.7)
			q.y = maxf((yer.call(q) as Vector3).y, q.y - 1.6 * sin(PI * j / 10.0))
			bol.append(q)
		bol.append(el)
		Stage.rope_to(_brake_rope, bol)
		var g := yer.call(up - yon * 0.5) as Vector3
		_tube(_brake_near, [el + yon * 0.2, el - yon * 0.2, el - yon * 0.32 + Vector3(0, -0.35, 0), g, yer.call(up - yon * 1.4 + Vector3(0.12, 0, 0))])
		return
	Stage.rope_to(_brake_rope, pts)
	var kangal: Vector3 = _brake_coil.global_position
	if _usta_hal == "kos" or up.distance_to(post) > 3.0:
		var w := post + (up - post).slide(Vector3.UP).normalized() * 0.27 + Vector3(0, 1.22, 0)
		_tube(_brake_near, [w, yer.call(post + (kangal - post).slide(Vector3.UP).normalized() * 0.5), kangal + Vector3(0, 0.06, 0)])
		return
	var to_u := (up - post).slide(Vector3.UP).normalized()
	var el2 := post + to_u * 0.86 + Vector3(0, 1.08, 0)
	_usta_ipe(el2, -to_u)
	_tube(_brake_near, [post + to_u * 0.27 + Vector3(0, 1.22, 0), el2, el2 + to_u * 0.25 + Vector3(0, -0.3, 0), yer.call(up + to_u * 0.5), kangal + Vector3(0, 0.06, 0)])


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
		player.release_both()
		player.speed_mult = 1.0
	await hud.fade_to(1.0, 0.6)
	level.make_afternoon()
	await hud.card([[tr("UI_CH35O_SLOPE"), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	var s := S_SLOPE0
	level.sink = 0.0
	level.kay.clear()
	level.arkaya(0.0)
	for i in 12:
		level.men[i].set_activity("")
		level.adam_al(i)
	level.update_convoy(s)
	player.global_position = _gy(ThraceRoad.POST1 + TUT_YER) + Vector3(0, 0.05, 0)
	player.face(_gy(Vector3(0, 0, 70)) + Vector3(0, 1.0, 0))
	urban.global_position = _gy(Vector3(4.2, 0, 51.5))
	_brake_rope = Stage.rope(self, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.022, Color("c8b080"))
	_brake_near = _tube_node(Color("c8b080"))
	_brake_coil = _tube_node(Color("c8b080"))
	_brake_coil.mesh = ThraceRoad.tube_mesh(ThraceRoad.coil_points(0.28, 3.5, 0.018), 0.017, Color("c8b080"))
	_brake_lay(true, false)
	_tut_p = player.global_position
	_takoz_kur()
	await hud.fade_to(0.0, 0.6)
	# İp eldeyken anlatılır: konvoy yürümeye başlamıştır, tümsekler sözden sonra gelir (12 sn donuk dinleniyordu)
	phase = "slope"
	hud.soz_akisi([["SPK_URBAN", "D35O_U_SLOPE"], ["SPK_TOLGA", "D35O_T_SLOPE"]], {"is": true})
	player.frozen = true
	player.free_look = true      # eller ipte, yer sabit; ama frenlediği topa kendi bakabilir (bakışı da kilitliydi)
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
	var kazik_t := 0.0      # bu kazıkta geçen süre
	while t < SLOPE_TIME and s < S_FREN:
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
		kazik_t += dt
		_yokus_t = t
		# İbre: yerçekimi sağa iter; E basılıyken sola (sık)
		var holding := Input.is_action_pressed("interact")
		if GameState.autotest:
			holding = balance.value > 0.0
		if transfer_t >= 0.0:
			# Aktarma sırasında fren tutulamaz: ibre kırmızıya girmez (oyuncu ipi taşırken, elinden bir şey gelmezken
			# kayıp günü kaybediyordu)
			# On iki saniyeden sonra ip Urban'ın elinden kaymaya başlar: araba hızlanır, ibre sağda bekler
			holding = false
			balance.value = minf(balance.value + (0.18 if transfer_t < AKTAR_T else 0.5) * dt, 0.6 if transfer_t < AKTAR_T else 0.78)
			bump_t = maxf(bump_t, 1.0)
			if transfer_t > AKTAR_T:
				if transfer_t - dt <= AKTAR_T:
					hud.bark("SPK_URBAN", "D35O_U_RUN", 2.0, true)
					urban.emote("surprise")
				s += 0.7 * dt
				if fmod(transfer_t, 0.4) < dt:
					Vfx.dust(self, _post_pos() + Vector3(0, 0.9, 0), 0.25)
					Audio.sfx("ship_haul", -12.0, 1.5)
		else:
			# Üçüncü kazık en dik yerde: yük artar, ipte iki kişi vardır; Urban'ın asıldığı an basan onunla birlikte çeker
			_usta_asil(kazik_t if _post == 3 else -1.0, dt)
			balance.value += ((0.34 if _post == 3 else 0.22) + randf_range(-0.1, 0.1)) * dt
			if holding:
				balance.value -= (0.6 if _post < 3 else 0.55 + 0.6 * _usta_cek) * dt
				smoke_t -= dt
				if smoke_t <= 0.0:
					smoke_t = 0.35
					Vfx.dust(self, _post_pos() + Vector3(0, 0.8, 0), 0.15)
		bump_t -= dt
		if bump_t <= 0.0:
			# Dibe yaklaşınca yol bozulur: tümsekler sıklaşır, Urban gelip ipin ucuna girer
			bump_t = randf_range(3.0, 5.0) if _post < 3 else randf_range(2.6, 3.6)
			balance.value += 0.28
			# Tümsek görünür: arabalar ve top sarsılır, tekerlerden toz kalkar (yalnız kısık bir ses vardı)
			level.sarsinti = 1.0
			Audio.sfx("land_thud", -7.0, 0.7)
			Audio.sfx("wood_creak", -8.0, 0.8)
			for k in 3:
				Vfx.dust(self, level.wagons[k * 2].global_position + Vector3(randf_range(-1.0, 1.0), 0.15, 0.4), 0.8)
		balance.value = clampf(balance.value, -1.2, 1.2)
		var hiz := (0.85 if _post < 3 else 1.05) + 0.55 * balance.value
		s += hiz * dt
		level.update_convoy(s)
		level.spin_wheels(hiz * dt)
		if transfer_t < 0.0:
			_dayan_tick(dt)
		_brake_lay(transfer_t < 0.0, holding or _day_k > 0.5)
		# İkinci kazıkta arka teker çukura düşer: araba birden yüklenir, ip elden kayar
		if _post == 2 and transfer_t < 0.0 and not _cukur and kazik_t > 1.5 and s > S_TAKOZ - 6.0:
			_cukur = true
			level.sarsinti = 1.0
			Audio.sfx("land_thud", -2.0, 0.6)
			Vfx.dust(self, _son_teker(), 1.0)
			_ip_kayar()
		# İpin boyu bitti: takoz, sonra üçüncü kazık
		if _post == 2 and transfer_t < 0.0 and kazik_t > 4.0 and s > S_TAKOZ and _day_t < 0.0:
			s = await _takoz_evresi(s)
			kazik_t = 0.0
			bump_t = 3.0
			_red_r = 0.0
			_red_l = 0.0
			continue
		# Karaca Bey gelir: at 3. sn'de yola çıkar, sözleri 6'da başlar (üç söz 16-19 sn sürer: 25. sn'deki kazık
		# aktarmasından önce biter); atın ürkmesi 15. sn'de ibreyi bir kez sert iter
		if not _karaca_gecti and t > 3.0:
			_karaca_gecti = true
			_karaca()
		# Aktarma
		# (son araba ikinci kazığı geçince: ip aşağıdaki kazığa ancak o zaman sarılır)
		if _post == 1 and t > 25.0 and _day_t < 0.0 and s > ThraceRoad.POST2.z + 20.0 and transfer_t < 0.0:
			transfer_t = 0.0
			hud.bark("SPK_URBAN", "D35O_U_POST", 3.0)
			player.frozen = false
			_tasiyor = true
			_usta_kaziga()
		if transfer_t >= 0.0:
			transfer_t += dt
			var near := player.global_position.distance_to(_gy(ThraceRoad.POST2)) < 2.0
			hud.set_objective(tr("UI_OBJ35O_POST") % maxi(0, ceili(AKTAR_T - transfer_t)), _gy(ThraceRoad.POST2) + Vector3(0, 1.4, 0))
			hud.set_prompt(tr("UI_PROMPT35O_POST") if near else "")
			var bot_go := GameState.autotest and transfer_t > (8.0 if _variant() == "slip" else 2.5)
			if bot_go:
				player.global_position = _gy(ThraceRoad.POST2 + TUT_YER) + Vector3(0, 0.05, 0)
				near = true
			if (near and Input.is_action_just_pressed("interact")) or bot_go or transfer_t > AKTAR_T + 7.0:
				_post = 2
				_tut_p = _gy(ThraceRoad.POST2 + TUT_YER) + Vector3(0, 0.05, 0)
				kazik_t = 0.0
				_tasiyor = false
				_usta_birak()
				# Zamanında saran ibreyi ortaya yakın bulur; geç kalan kaçmaya başlamış arabayı tutar
				balance.value = minf(balance.value, 0.3) if transfer_t < AKTAR_T else clampf(balance.value, 0.6, 0.72)
				transfer_t = -1.0
				player.frozen = true
				# Kazığın başındaki yerine geçer (süre dolduysa ip onu çeker; nerede duruyorsa orada donup kalıyordu)
				_yere_gec(_tut_p)
				_bak(_gy(Vector3(0, 0, 76.0)) + Vector3(0, 1.0, 0), 0.7, true)      # bundan sonra yine kilitli: konvoya dönük olsun
				hud.set_prompt("")
				Audio.sfx("ship_haul", -6.0, 1.1)
		else:
			hud.set_objective(tr("UI_OBJ35O_BRAKE" if _post < 3 else "UI_OBJ35O_BRAKE3"), _post_pos() + Vector3(0, 1.4, 0))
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
	var son_v := {"v": s}
	tw.tween_method(func(v: float):
		level.update_convoy(v)
		level.spin_wheels(v - float(son_v["v"]))
		son_v["v"] = v
		_brake_lay(true, false), s, S_SLOPE1, maxf(2.0, (S_SLOPE1 - s) / 3.0))
	await tw.finished
	balance.visible = false
	player.free_look = false
	hud.set_objective("")
	hud.set_prompt("")
	_day_t = -1.0
	_bacak_koy(0.0)
	_usta_birak()
	_brake_rope.queue_free()
	if is_instance_valid(_brake_near):
		_brake_near.queue_free()
	player.stow_hands(false)          # çamurdan beri cepteydi
	if is_instance_valid(_brake_coil):
		_brake_coil.queue_free()
	player.release_both()
	_karaca_kaldir()
	for i in level.men.size():
		if i % 3 == 1:
			level.men[i].emote("cheer")
	if slips == slips_before:
		hud.bark("SPK_URBAN", "D35O_U_SLOPE_OK", 4.0)       # yokuşta tek kayma yok (çamurdaki geri kaymalar sayılmaz)
	await get_tree().create_timer(2.5, false).timeout


var _urban_ipte := false


# ---- ip elden kayar: ayağını kazığa daya

const S_FREN := 119.0           # son araba yokuşun dibinde: fren biter, konvoy düze kendi iner
const S_TAKOZ := 101.5          # ikinci kazıkta ipin boyu biter; arka teker üçüncü kazığa yaklaşmıştır
const DAY_T := 1.6
const TUT_YER := Vector3(-0.9, 0.0, -1.15)      # kazığın yol yanı: öbür yanda kazık arabanın ve gergin ipin önünü kapatıyordu
var _day_t := -1.0              # ipin kaymaya başlamasından beri geçen süre
var _day_basti := false
var _day_k := 0.0               # bacağın kazığa uzanması 0..1
var _day_cek := 0.0             # ipin oyuncuyu kazığa doğru çektiği yol (m)
var _tut_p := Vector3.ZERO      # oyuncunun kazık başındaki yeri
var _cukur := false


## Yük birden biner (at ürkünce, teker çukura düşünce): ip avuçtan kayar, oyuncuyu kazığa çeker
func _ip_kayar() -> void:
	if _day_t >= 0.0 or phase != "slope" or _tasiyor or _post == 3 or player.frozen == false:
		return
	_day_t = 0.0
	_day_basti = false
	Audio.sfx("ship_haul", -3.0, 1.5)
	Audio.sfx("wood_creak", -4.0, 0.7)
	player.shake(0.3)


func _dayan_tick(dt: float) -> void:
	if _day_t >= 0.0:
		_day_t += dt
		if fmod(_day_t, 0.3) < dt:
			Vfx.dust(self, _post_pos() + Vector3(0, 1.0, 0), 0.2)      # kazıkta sürtünen ip tüter
		if _day_basti:
			balance.value = move_toward(balance.value, 0.1, 0.9 * dt)
			if _day_t > 1.2:
				_day_t = -1.0
		else:
			hud.set_prompt(tr("UI_PROMPT35O_DAYA"))
			balance.value += 0.5 * dt
			if Input.is_action_just_pressed("jump") or (GameState.autotest and _day_t > 0.3):
				_day_basti = true
				_day_t = 0.0
				hud.set_prompt("")
				Audio.sfx("land_thud", -6.0, 1.2)
			elif _day_t > DAY_T:      # dayanamadı: kazığa çarpar, araba hızlanmış olur
				_day_t = -1.0
				hud.set_prompt("")
				balance.value = maxf(balance.value, 0.7)
				player.shake(0.7)
				Fx.trauma(0.35)
				Audio.sfx("land_thud", -1.0, 0.9)
	var acik := _day_t >= 0.0
	_day_k = move_toward(_day_k, 1.0 if acik and _day_basti else 0.0, dt * (6.0 if acik else 3.0))
	_day_cek = move_toward(_day_cek, (0.12 if _day_basti else 0.3) if acik else 0.0, dt * (0.9 if acik else 0.5))
	if _day_cek > 0.0:
		var to := (_post_pos() - _tut_p).slide(Vector3.UP).normalized()
		player.global_position.x = _tut_p.x + to.x * _day_cek
		player.global_position.z = _tut_p.z + to.z * _day_cek
	_bacak_koy(_day_k)


## Tolga'nın bacağı (tekmedeki) aşağıdan uzanır, tabanı sarılı ipin hemen altında kazığa basar
func _bacak_koy(k: float) -> void:
	var leg: Node3D = player.leg
	if leg == null:
		return
	if k <= 0.02:
		if leg.has_meta("dayali"):
			leg.remove_meta("dayali")
			leg.visible = false
		return
	leg.set_meta("dayali", true)
	leg.visible = true
	var cam := player.camera.global_position
	var post := _post_pos()
	var to := (post - cam).slide(Vector3.UP).normalized()
	var ayak := post - to * 0.25 + Vector3(0, 0.84, 0)
	var kalca := cam + Vector3(0, -0.78, 0) - to * 0.05
	var y := Vector3.UP.slerp((kalca - ayak).normalized(), k).normalized()
	var burun := to.lerp(Vector3.UP, k)
	var z := -(burun - y * burun.dot(y)).normalized()
	var kok := kalca.lerp(ayak + y * 1.14, k)
	leg.global_transform = Transform3D(Basis(y.cross(z), y, z), kok)


# ---- takoz: ikinci kazıktan üçüncüye

const TAKOZ_T := 14.0
const TAKOZ_YER := Vector3(2.95, 0.0, 84.9)      # üçüncü kazığın yol yanı
var _takoz: Node3D
var _yedek: Node3D                               # yetişemeyen oyuncunun yerine ip adamının getirdiği takoz
var _takoz_elde := false
var _usta_geldi := false
var _usta_cek := 0.0                             # Urban'ın asılışı 0..1


func _takoz_kur() -> void:
	_takoz = _takoz_dugum(self)
	_takoz.position = _gy(TAKOZ_YER)
	_takoz.rotation_degrees = Vector3(8, 35, 0)


func _takoz_dugum(kime: Node3D) -> Node3D:
	var n := Node3D.new()
	kime.add_child(n)
	EsyaModel.k38_el(n, "takoz", Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3.ONE * 1.1), Vector3(0, 0.125, 0)))
	return n


## İp adamı arabadaki yedek takozu tekerin önüne götürür
func _adam_takoz(m: Person) -> void:
	m.set_meta("serbest", true)
	m.set_activity("")
	Stage.grip_release(m)
	var n := _takoz_dugum(m)
	n.position = Vector3(0, 0.86, 0.36)
	n.rotation.y = PI * 0.5
	Stage.grip_hold(m, n, [Vector3(0, 0.08, 0.2), Vector3(0, 0.08, -0.2)])
	var gz := func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y
	for k in 3:
		var y := _son_teker() + Vector3(0.75, 0, 1.0)
		if (m.global_position - y).slide(Vector3.UP).length() > 0.5:
			await Stage.approach(m, y, 0.0, 3.0, Vector3.ZERO, gz)
	Stage.grip_release(m)
	_yedek = n


## Son arabanın oyuncuya yakın tekerinin yere bastığı yer
func _son_teker() -> Vector3:
	var w: Node3D = level.wagons[5]
	var o: Vector3 = w.get_meta("on_teker", Vector3(-1.2, 0.0, 1.6))
	var p := w.to_global(Vector3(absf(o.x), 0.0, o.z))
	return Vector3(p.x, ThraceRoad.road_y(p.x, p.z), p.z)


## Oyuncu kazık başındaki yerine kayar değil adımlar: kısa yol, bakışı bozulmaz
func _yere_gec(yer: Vector3) -> void:
	var u := player.global_position.distance_to(yer)
	if u > 0.05:
		create_tween().tween_property(player, "global_position", yer, clampf(u / (8.0 if u > 2.5 else 2.2), 0.2, 1.2))


## İp ikinci kazıkta biter. Urban kuyruğu tek başına tutar, araba ağır ağır iner; oyuncu takozu arka tekerin önüne koyar.
## Teker takoza dayanınca konvoy durur, Urban ipi üçüncü kazığa getirip sarar, oyuncu ucunu tutunca ip adamı takozu çeker.
## Yetişemezse takozu ip adamı koyar, araba hızlanmış olur. Döner: konvoyun yeni yeri
func _takoz_evresi(s: float) -> float:
	hud.set_prompt("")
	player.release_both()
	player.frozen = false
	_usta_tek()
	var adam: Person = level.men[11]      # son arabanın oyuncu yanındaki ip adamı
	var t := 0.0
	var cagri := false
	var gec := false
	var kondu := false
	while not kondu:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		_yokus_t += dt
		if t > TAKOZ_T and t - dt <= TAKOZ_T:
			hud.bark("SPK_URBAN", "D35O_U_RUN", 2.0, true)
			urban.emote("surprise")
		balance.value = minf(balance.value + (0.1 if t < TAKOZ_T else 0.5) * dt, 0.6 if t < TAKOZ_T else 0.78)
		var hiz := 0.4 if t < TAKOZ_T else 1.0
		if fmod(t, 0.7) < dt:
			Vfx.dust(self, _post_pos() + Vector3(0, 0.95, 0), 0.2)
		s += hiz * dt
		level.update_convoy(s)
		level.spin_wheels(hiz * dt)
		_brake_lay(false, false)
		var teker := _son_teker()
		var hedef := teker + Vector3(0.0, 0.3, 0.6) if _takoz_elde else _takoz.global_position + Vector3(0, 0.3, 0)
		var yakin := (player.global_position - hedef).slide(Vector3.UP).length() < 1.9
		hud.set_objective(tr("UI_OBJ35O_TAKOZ") % maxi(0, ceili(TAKOZ_T - t)), hedef)
		hud.set_prompt(tr("UI_PROMPT35O_TAKOZ_KOY" if _takoz_elde else "UI_PROMPT35O_TAKOZ_AL") if yakin else "")
		if yakin and Input.is_action_just_pressed("interact"):
			if _takoz_elde:
				kondu = true
			else:
				_takoz_al()
		if GameState.autotest and t > 2.5:
			player.global_position = _gy(teker + Vector3(1.2, 0, 1.0)) + Vector3(0, 0.05, 0)
			kondu = true
		if t > TAKOZ_T + 2.0 and not cagri:
			cagri = true
			_adam_takoz(adam)
		if is_instance_valid(_yedek) and not kondu:
			gec = true
			kondu = true
			if _takoz_elde:      # elindekini bırakır
				_takoz_elde = false
				_takoz.reparent(self)
				_takoz.global_position = _gy(player.global_position - player.global_basis.z * 0.7)
				_takoz.rotation = Vector3(0, 0.5, 0)
				player.release_both()
				player.speed_mult = 1.0
			_takoz = _yedek
	hud.set_prompt("")
	hud.set_objective("")
	# Takoz tekerin önünde: ince ucu tekere bakar
	var tk := _son_teker()
	var kz := tk.z + 0.62
	var yon := atan2(ThraceRoad.road_y(tk.x, kz - 0.3) - ThraceRoad.road_y(tk.x, kz + 0.3), 0.6)
	var nereden := _takoz.global_position
	if _takoz_elde:
		_takoz_elde = false
		player.release_both()
		player.speed_mult = 1.0
	if _takoz.get_parent() != self:
		_takoz.reparent(self)
	var yere := Vector3(tk.x, ThraceRoad.road_y(tk.x, kz), kz)
	adam.set_meta("serbest", true)
	adam.set_activity("")
	Stage.grip_release(adam)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		_takoz.global_position = nereden.lerp(yere, k) + Vector3(0, 0.15 * sin(PI * k), 0)
		_takoz.rotation = Vector3(yon * k, lerp_angle(_takoz.rotation.y, 0.0, k), 0), 0.0, 1.0, 0.3)
	Audio.sfx("land_pot", -6.0, 0.7)
	while _son_teker().z < kz - 0.4:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		s += 0.55 * get_process_delta_time()
		level.update_convoy(s)
		level.spin_wheels(0.55 * get_process_delta_time())
		_brake_lay(false, false)
	level.sarsinti = 1.0
	Fx.trauma(0.25)
	Audio.sfx("land_thud", 0.0, 0.6)
	Audio.sfx("wood_creak", -2.0, 0.7)
	Vfx.dust(self, yere, 1.0)
	for k in level.oxen.size():
		if k % 5 == 0:
			level.oxen[k].bellow()
	balance.visible = false
	var gz := func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y
	Stage.approach(adam, yere + Vector3(0.95, 0, 0.25), 0.0, 2.2, Vector3.ZERO, gz)
	# Urban ipi üçüncü kazığa getirir
	_usta_geldi = false
	_usta_getir()
	var tut := _gy(ThraceRoad.POST3 + Vector3(-1.3, 0, -2.3)) + Vector3(0, 0.05, 0)
	t = 0.0
	while true:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		_brake_lay(false, false)
		if fmod(t, 2.2) < get_process_delta_time():      # takoz yükün altında gıcırdar
			Audio.sfx("wood_creak", -10.0, 0.8)
		hud.set_objective(tr("UI_OBJ35O_IP3"), tut + Vector3(0, 0.9, 0))
		var yakin := (player.global_position - tut).slide(Vector3.UP).length() < 2.4
		hud.set_prompt(tr("UI_PROMPT35O_IP") if yakin and _usta_geldi else "")
		if _usta_geldi and ((yakin and Input.is_action_just_pressed("interact")) or GameState.autotest or t > 18.0):
			break
	hud.set_prompt("")
	hud.set_objective("")
	_tut_p = tut
	player.frozen = true
	_yere_gec(tut)
	_usta_hal = "arka"
	_brake_lay(true, false)
	Stage.grip_hold(urban, _usta_tut, [Vector3(0.14, 0, 0), Vector3(-0.14, 0, 0)], -1.0, 0.1)
	_bak(_gy(Vector3(0, 0, 97.0)) + Vector3(0, 1.0, 0), 0.7, true)
	Audio.sfx("ship_haul", -6.0, 1.1)
	# İki kişi yükü alır, ip adamı takozu çekip yerine döner
	await _tutarken(0.9)
	adam.reach_to(_takoz.global_position + Vector3(0, 0.2, 0), 0.7)
	var kenar := _gy(Vector3(3.3, 0, _takoz.global_position.z + 0.3))
	var tw2 := create_tween()
	tw2.tween_property(_takoz, "global_position", kenar, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw2.parallel().tween_property(_takoz, "rotation", Vector3(0.1, 0.7, 0), 0.55)
	Audio.sfx("wood_creak", -4.0, 1.2)
	await _tutarken(0.6)
	_adam_donsun(11)
	await _tutarken(0.9)
	balance.visible = true
	balance.value = 0.65 if gec else 0.1
	return s


## Beklerken ip iki kişinin elinde çizilir
func _tutarken(sn: float) -> void:
	var t := 0.0
	while t < sn:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
			_brake_lay(true, true)


func _takoz_al() -> void:
	_takoz_elde = true
	_takoz.reparent(player.camera)
	var tw := create_tween()
	tw.tween_property(_takoz, "transform", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, -0.5, -0.62)), 0.25)
	player.avuclarla(Vector3(-0.24, -0.5, -0.6), Vector3(0.24, -0.5, -0.6))
	player.speed_mult = 0.85
	Audio.sfx("land_pot", -10.0, 0.7)


## Urban ikinci kazığa sıçrar, ipin kuyruğunu tek başına tutar
func _usta_tek() -> void:
	_urban_ipte = true
	urban.look_target = null
	_usta_hal = "kos"
	var gz := func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y
	await Stage.approach(urban, _gy(ThraceRoad.POST2 + Vector3(1.25, 0, 0.35)), 0.0, 3.4, Vector3.ZERO, gz)
	if _usta_hal == "kos":
		_usta_kavra("tek")


func _usta_kavra(hal: String) -> void:
	urban.face_toward(_post_pos())
	_usta_hal = hal
	_brake_lay(false, false)
	urban.set_activity("lean")
	Stage.grip_hold(urban, _usta_tut, [Vector3(0.14, 0, 0), Vector3(-0.14, 0, 0)])


func _usta_getir() -> void:
	urban.set_activity("")
	Stage.grip_release(urban)
	_usta_hal = "getir"
	_brake_lay(false, false)
	Stage.grip_hold(urban, _usta_tut, [Vector3(0.14, 0, 0), Vector3(-0.14, 0, 0)])
	var gz := func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y
	await Stage.approach(urban, _gy(ThraceRoad.POST3 + Vector3(-0.2, 0, -1.21)), 0.0, 4.2, Vector3.ZERO, gz)
	Stage.grip_release(urban)
	_post = 3
	_brake_coil.global_position = _gy(ThraceRoad.POST3 + Vector3(-0.7, 0, -2.0))
	_usta_kavra("tek")
	Audio.sfx("ship_haul", -6.0, 1.1)
	_usta_geldi = true


## Üçüncü kazıkta Urban 2,6 sn'de bir asılır: elleri geri gelir, sesi duyulur; oyuncu o an basarsa ikisi birden çeker
func _usta_asil(t: float, dt: float) -> void:
	if t < 0.0:
		_usta_cek = 0.0
		return
	var f := fmod(t + 1.4, 2.6)
	if f < dt:
		Audio.sfx("heave_shout", -8.0)
		Vfx.dust(self, _post_pos() + Vector3(0, 1.0, 0), 0.25)
	_usta_cek = smoothstep(0.0, 0.2, f) * (1.0 - smoothstep(0.75, 1.1, f))


const AKTAR_T := 12.0


## Aktarma sürerken Urban ilk kazığın başında ipin kuyruğunu tutar (kimse tutmadığı hâlde araba kaçmıyordu)
func _usta_kaziga() -> void:
	var gz := func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y
	urban.look_target = null
	await Stage.approach(urban, _gy(ThraceRoad.POST1 + Vector3(1.15, 0, -0.75)), 0.0, 3.4, Vector3.ZERO, gz)
	if not _tasiyor or not is_instance_valid(urban):
		return
	urban.face_toward(_gy(ThraceRoad.POST1))
	_usta_hal = "kazik"
	urban.set_activity("lean")
	if is_instance_valid(_usta_tut):
		Stage.grip_hold(urban, _usta_tut, [Vector3(0.14, 0, 0), Vector3(-0.14, 0, 0)])
	while _tasiyor and is_instance_valid(urban):
		await get_tree().process_frame
	# Sonra ikinci kazığın yanına iner
	if phase == "slope" and is_instance_valid(urban) and not _urban_ipte:
		await Stage.approach(urban, _gy(ThraceRoad.POST2 + Vector3(2.6, 0, 1.2)), 0.0, 2.6, Vector3.ZERO, gz)


func _post_pos() -> Vector3:
	return _gy([ThraceRoad.POST1, ThraceRoad.POST2, ThraceRoad.POST3][_post - 1])



const KARACA_SOZ := [["SPK_KARACA", "D35O_K_01"], ["SPK_URBAN", "D35O_U_K1"], ["SPK_KARACA", "D35O_K_02"]]

var _yokus_t := 0.0
var _karaca_gecti := false
var _karaca_soz := false       # ilk sözü sonuna kadar duyuldu mu
var _karaca_no := 0            # kaçıncı geçiş: yarıda kesilen geçişin bekleyen sözleri düşer
var _karaca_durur := false     # sohbet bitene dek Urban'ın karşısında bekler
var _urktu := false
var _at: Horse
var _at_z := 0.0
var _at_dur := 54.0            # atın durduğu yer: Urban'ın karşısı, kazık başında kilitli oyuncunun görüşünde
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
	# Sohbet kazık aktarmasından önce bitmeyecekse (ertesi gün yeniden geldi, ağır konuşma hızı) sonraki kazıktan görünen yerde
	var son := _yokus_t + 3.0
	for soz: Array in KARACA_SOZ:
		son += GameState.voice_len(hud.voice_stream(soz[1]))
	_at_dur = 54.0 if son < 26.5 and _post == 1 else _gy([ThraceRoad.POST2, ThraceRoad.POST2, ThraceRoad.POST3][_post - 1]).z + 7.0
	_karaca_soz = false
	_karaca_no += 1
	_at_adim(0.0)
	_karaca_sonra(3.0, _karaca_konus)
	_karaca_sonra(12.5, _spook)      # dizgin çektiği yerde şahlanır (8,5'te kazığın tam arkasındaydı, oyuncu ibrenin niye sıçradığını görmüyordu)


## Üç söz birbirinin sesini bekler (sabit saatle isteniyordu). Kazık aktarması yaklaştıysa kalan söz ondan sonraya kalır
func _karaca_konus() -> void:
	var no := _karaca_no
	urban.look_target = _at
	for soz: Array in KARACA_SOZ:
		var sn := GameState.voice_len(hud.voice_stream(soz[1]))
		while no == _karaca_no and _post == 1 and _yokus_t + sn > 26.5:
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
	_at.rotation.x = -_sahlan      # şahlanış: arka ayaklar yerde kalsın diye kök biraz yükselir
	_at.position.y += 0.75 * sin(_sahlan)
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


var _sahlan := 0.0


## Karaca Bey'in atı ürküp şahlanır, öküzler irkilip böğürür, araba sarsılır; ibre ondan sonra sıçrar (sebebi görünmüyordu)
func _spook() -> void:
	if phase != "slope" or _urktu or not is_instance_valid(_at):
		return
	_urktu = true
	var tw := create_tween()
	tw.tween_property(self, "_sahlan", 0.55, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.22)
	tw.tween_property(self, "_sahlan", 0.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Audio.sfx("goat", -7.0, 0.62)
	get_tree().create_timer(1.0, false).timeout.connect(func():
		Audio.sfx("land_thud", -4.0, 0.9)
		if is_instance_valid(_at):
			Vfx.dust(self, _at.global_position + _at.global_transform.basis.z * 0.9, 0.7))
	await get_tree().create_timer(0.55, false).timeout
	if phase != "slope":
		return
	for o: Ox in level.oxen:
		o.bellow()
	Audio.sfx("goat", -5.0, 0.36)
	level.sarsinti = 1.0
	await get_tree().create_timer(0.35, false).timeout
	if phase == "slope":
		balance.value += 0.2
		_ip_kayar()


## Kayma: araba yan hendeğe kayar, 10° yatar; adamlar halata asılır, çıkarılır. İlkinde "sabaha kadar çıkarırız" denir ve
## kararmayla gün geçer (söz her kayışta yineleniyor, araba 5 sn sonra aynı ışıkta yürüyordu); sonrakiler sözsüz
func _slide(s: float) -> void:
	slips += 1
	slides += 1
	print("SLIP %d" % slips) if GameState.autotest else null
	_red_r = 0.0
	if _day_t >= 0.0:
		_day_t = -1.0
		hud.set_prompt("")
	_day_k = 0.0
	_bacak_koy(0.0)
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
	# Son iki araba yoldan çıkıp hendeğe iner (bütün konvoy yerinde 10 derece eğiliyordu); bakış oraya döner
	_bak(level.wagons[5].global_position + Vector3(-1.2, 0.8, 1.5), 0.5)
	level.kaydir(5, [-2.9, -0.12, 0.27, -0.34], 0.7)
	level.kaydir(4, [-1.7, -0.05, 0.15, -0.3], 0.8)
	for k in 5:
		get_tree().create_timer(0.12 * k, false).timeout.connect(func():
			Vfx.dust(self, level.wagons[5 if k % 2 == 0 else 4].global_position + Vector3(-0.8, 0.2, randf_range(-0.8, 0.8)), 1.1))
	get_tree().create_timer(0.6, false).timeout.connect(func():
		level.sarsinti = 1.0
		Audio.sfx("land_thud", 0.0, 0.55)
		Audio.sfx("wood_creak", 0.0, 0.6))
	for m: Person in level.men:
		m.set_activity("lean")
	await _ip_bekle(4.2 if ilk else 3.0)
	if not ilk:      # sonrakilerde adamlar asılır, arabalar yola geri çekilir
		Audio.sfx("heave_shout", -4.0)
		level.kaydir(5, [0.0, 0.0, 0.0, 0.0], 1.9)
		level.kaydir(4, [0.0, 0.0, 0.0, 0.0], 1.7)
		await _ip_bekle(2.0)
	if ilk:
		await hud.fade_to(1.0, 0.8)
		balance.visible = false
		if is_instance_valid(_at):
			_karaca_kaldir()
			_karaca_gecti = _karaca_soz      # ilk sözü bitmeden kesildiyse yola yeniden çıkar
		Audio.sfx("ship_haul", -8.0, 0.9)
	level.kay.clear()
	level.update_convoy(s)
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


## Beklerken fren ipi arabayı izler
func _ip_bekle(sn: float) -> void:
	var t := 0.0
	while t < sn:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		_brake_lay(true, true)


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
	level.drover.set_meta("serbest", true)      # gece konvoyla taşınmaz
	_nobetciler()
	var kurt := _gy(ThraceRoad.CAMP + Vector3(10.5, 0, 14.0))      # korunun ağzı
	KurtSesi.akis()      # karanlıkta örülür
	await hud.fade_to(0.0, 0.8)
	KurtSesi.ulu(self, kurt + Vector3(6, 2, 8), 2.0)
	await get_tree().create_timer(1.5, false).timeout
	_kurt_gozleri(kurt)
	_bak(kurt + Vector3(0, 0.8, 0), 0.6)
	hud.bark("SPK_DROVER", "D35O_DR_SPOOK", 5.0)
	_konak_irkilir(kurt)
	get_tree().create_timer(3.4, false).timeout.connect(func(): KurtSesi.ulu(self, _gy(ThraceRoad.GROVE) + Vector3(9, 3, 16), -5.0, 0.88))
	# Dört öküz ipini koparır: üçü oyuncuya (ateş, çadırlar, koru), biri arabacıya
	# Her birinin yolu kazıkların, çadırların, ateşlerin ve yatan öküzlerin arasından (düz hedefleri ateşin ve çadırın ta
	# içiydi, ikisi başka bir çadırın da içinden geçiyordu)
	var c := ThraceRoad.CAMP
	var yollar := [
		[c + Vector3(-13.2, 0, 12.0), c + Vector3(-13.0, 0, 6.0), c + Vector3(-13.0, 0, 0.5)],
		[c + Vector3(-8.4, 0, 12.0), c + Vector3(-7.0, 0, 8.0), c + Vector3(-6.0, 0, 0.5)],
		[c + Vector3(-5.2, 0, 11.0), c + Vector3(-3.4, 0, 10.7), c + Vector3(1.6, 0, 10.8), ThraceRoad.GROVE],
		[c + Vector3(0.8, 0, 11.6), _DURMUS_TUTAR]]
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
	_durmus_kosar()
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
	if not _hold.is_empty():      # süre dolarken elde tutulan öküz kaçmaz
		_hold["state"] = "calm"
	_release_runner()
	_hold = {}
	hud.set_red_progress(0.0)
	hud.set_prompt("")
	for r: Dictionary in _runners:
		if r["state"] == "run" and not r["drover"]:      # yakalanmayan koruya kaçar, meşaleli iki adam peşinden gider
			(r["yol"] as Array).append(ThraceRoad.GROVE + Vector3(2.0, 0, 6.0))
			r["i"] = maxi(int(r["i"]), (r["yol"] as Array).size() - 1)
			_kacan_var = true
			continue
		r["state"] = "calm"
		(r["rope"] as Node3D).visible = false      # son yakalananın ipi havada donup kalıyordu
		(r["end"] as Node3D).visible = false
	if _kacan_var:
		_ara()
	player.frozen = true
	hud.set_objective("")
	hud.bark("SPK_DROVER", "D35O_DR_03", 4.5)
	await _kacanla_bekle(3.0)
	for o: Ox in level.camp_oxen:
		var kosan := false
		for r: Dictionary in _runners:
			if r["o"] == o and r["state"] == "run":
				kosan = true
		if not kosan:
			o.lie(true)
	await _photo_gun()


var _kacan_var := false
var _nobet: Array[Person] = []          # ateş başındaki ip adamları: kurt sesine kalkanlar
const _DURMUS_TUTAR := Vector3(3.4, 0, 146.2)      # Durmuş'un dördüncü öküzü yakaladığı yer


## Son dört ip adamı konvoyun yanında değil konakta: ikisi ortadaki ateşin başında, ikisi öküzlerin yanında
func _nobetciler() -> void:
	var c := ThraceRoad.CAMP
	var yer := [c + Vector3(3.2, 0, 5.6), c + Vector3(8.6, 0, 6.2), c + Vector3(-1.6, 0, 9.2), c + Vector3(-15.6, 0, 11.4)]
	for i in 4:
		var n := ThraceRoad.ARKADAN + i
		var m := level.men[n]
		level.adam_ayir(n)
		m.global_position = _gy(yer[i])
		m.look_target = null
		m.face_toward(c + Vector3(6.0, 0, 4.0) if i < 2 else Vector3(m.global_position.x, 0, ThraceRoad.STAKES_Z + 2.0))
		m.set_activity("sit_ground" if i < 2 else "hands_behind")
		_nobet.append(m)


## Koru ağzında iki çift göz: ateşin ışığını yansıtır, kırpışır, sonra ağaçların arasına kaçar
func _kurt_gozleri(yer: Vector3) -> void:
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mt.albedo_texture = _goz_dokusu()
	mt.albedo_color = Color(1.0, 0.86, 0.38)
	var q := QuadMesh.new()
	q.size = Vector2(0.17, 0.17)
	q.material = mt
	for k in 2:
		var g := Node3D.new()
		add_child(g)
		g.global_position = _gy(yer + Vector3(k * 1.9, 0, k * 1.3)) + Vector3(0, 0.78 - k * 0.12, 0)
		var on := (player.global_position - g.global_position) * Vector3(1, 0, 1)
		g.rotation.y = atan2(on.x, on.z)
		for sx: float in [-0.055, 0.055]:
			var m := MeshInstance3D.new()
			m.mesh = q
			m.position.x = sx
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.add_child(m)
		var tw := g.create_tween()
		tw.tween_interval(1.1 + k * 0.5)
		tw.tween_property(g, "scale:y", 0.05, 0.07)      # göz kırpar
		tw.tween_property(g, "scale:y", 1.0, 0.09)
		tw.tween_interval(0.9)
		var kac := _gy(ThraceRoad.GROVE + Vector3(k * 3.0, 0, 5.0)) + Vector3(0, 0.7, 0)
		tw.tween_property(g, "global_position", kac, 2.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(g, "scale:x", 0.25, 0.5)      # başını çevirir: gözler birbirine yaklaşır
		tw.tween_callback(g.queue_free)


func _goz_dokusu() -> GradientTexture2D:
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.22, 0.34, 1.0])
	gr.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = gr
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 48
	t.height = 48
	return t


## Ateş başındakiler ayağa kalkar; biri ateşten yanan bir dal alıp koruya yürür, öteki ardından gider
func _konak_irkilir(yer: Vector3) -> void:
	var gz := func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y
	for i in _nobet.size():
		var m := _nobet[i]
		m.set_activity("")
		m.emote("surprise")
		m.face_toward(yer)
	for i in ThraceRoad.ARKADAN:      # konvoyun yanında oturanlar da kalkıp bakar
		level.men[i].set_activity("")
		level.men[i].emote("surprise")
	urban.look_target = null
	urban.face_toward(yer)
	await get_tree().create_timer(1.6, false).timeout
	if _nobet.is_empty() or not is_instance_valid(_nobet[0]):
		return
	var mesaleci := _nobet[1]
	mesaleci.equip("torch")
	var isik := OmniLight3D.new()
	isik.light_color = Color("ff9a40")
	isik.light_energy = 1.7
	isik.omni_range = 7.0
	mesaleci.add_child(isik)
	isik.position = Vector3(0.35, 2.1, 0.25)
	for k in 2:
		_koruya(_nobet[1 - k], yer + Vector3(-1.4 - k * 1.3, 0, -1.6 + k * 0.7), 0.7 * k)


func _koruya(m: Person, yer: Vector3, bekle: float) -> void:
	if bekle > 0.0:
		await get_tree().create_timer(bekle, false).timeout
	if not is_instance_valid(m):
		return
	await Stage.approach(m, _gy(yer), 0.0, 2.0, Vector3.ZERO, func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y)
	if is_instance_valid(m):
		m.face_toward(ThraceRoad.GROVE)


## Yakalanmayan öküzler: iki adam korunun içine girip arar
func _ara() -> void:
	for k in 2:
		_koruya(_nobet[1 - k], ThraceRoad.GROVE + Vector3(-9.0 - k * 1.5, 0, -4.0 + k * 2.5), 0.6 * k)


## Kaçanlar bu sırada da koşar (olduğu yerde donup kalmasın)
func _kacanla_bekle(sn: float) -> void:
	var t := 0.0
	while t < sn:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()


## Kaçan öküz bekleme ve fotoğraf boyunca koşar; korunun karanlığına girince görünmez olur
func _kacan_tick(dt: float) -> void:
	for r: Dictionary in _runners:
		if r["state"] != "run" or r["drover"]:
			continue
		var o: Ox = r["o"]
		var to := _kosu_to(r, o)
		if to.length() < 0.6:
			r["state"] = "kayip"
			o.visible = false
			(r["rope"] as Node3D).visible = false
			(r["end"] as Node3D).visible = false
			continue
		var d := to.normalized()
		o.position = _gy(o.position + d * 2.4 * dt)
		o.rotation.y = lerp_angle(o.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 5.0))
		var back := -Vector3(sin(o.rotation.y), 0, cos(o.rotation.y))
		var side := Vector3(-back.z, 0, back.x)
		(r["end"] as Node3D).global_position = _gy(o.global_position + back * 2.4 + side * 0.55) + Vector3(0, 0.08, 0)
		_runner_rope(r, o, back, side)


## Durmuş dördüncü öküzün önünü keser ve ipini yakalar (yerinde durup bağırıyordu, öküz karanlıkta kendi duruyordu)
func _durmus_kosar() -> void:
	var d := level.drover
	d.look_target = null
	await Stage.approach(d, _gy(_DURMUS_TUTAR + Vector3(-1.9, 0, -0.4)), 0.0, 3.6, Vector3.ZERO, func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y)
	if not is_instance_valid(d) or phase != "night":
		return
	for r: Dictionary in _runners:
		if r["drover"]:
			var o: Ox = r["o"]
			d.look_target = o
			while phase == "night" and r["state"] == "run" and _kosu_to(r, o).length() > 1.4:
				await get_tree().process_frame
			if phase != "night" or r["state"] != "run":
				return
			r["state"] = "durmus"
			o.bellow()
			(r["end"] as Node3D).visible = false
			d.face_toward(o.global_position)
			var tut := Node3D.new()
			add_child(tut)
			r["tut"] = tut
			_durmus_ipi(r)
			d.set_activity("lean")
			Stage.grip_hold(d, tut, [Vector3(0.13, 0, 0), Vector3(-0.13, 0, 0)])
			await get_tree().create_timer(2.6, false).timeout
			if is_instance_valid(d):
				d.set_activity("")
				d.look_target = player


## Yulardan Durmuş'un iki eline
func _durmus_ipi(r: Dictionary) -> void:
	var o: Ox = r["o"]
	var d := level.drover
	var on := Vector3(sin(o.rotation.y), 0, cos(o.rotation.y))
	var yular := o.global_position + on * 1.72 + Vector3(0, 1.2, 0)
	var yon := ((yular - d.global_position) * Vector3(1, 0, 1)).normalized()
	var el := d.global_position + yon * 0.36 + Vector3(0, 1.0, 0)
	var u := (yular - el).normalized()
	var y := (Vector3.UP - u * u.y).normalized()
	(r["tut"] as Node3D).global_transform = Transform3D(Basis(u, y, u.cross(y)), el)
	var pts: Array = Stage.sag_points(yular, el + u * 0.13, 0.12, 6)
	var yer := _gy(d.global_position - yon * 0.3) + Vector3(0, 0.03, 0)
	pts.append_array([el - u * 0.13, yer.lerp(el, 0.4) - yon * 0.12, yer])
	_tube(r["rope"], pts, 0.016)
	(r["rope"] as Node3D).visible = true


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
	level.kay[0] = [0.0, 0.0, -yan * 0.07, 0.0]
	level.update_convoy(level.convoy_s)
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
				if r["drover"] and float(r["t"]) > 12.0:      # Durmuş yolda takıldıysa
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
		if r["state"] == "durmus":
			_durmus_ipi(r)
			continue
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
			r["soz"] = false
			return


## İp elden çıkar: iki el iner, ipin ucu yeniden yerde görünür
func _release_runner() -> void:
	player.release_both()
	hud.set_red_progress(0.0)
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
	# Ne kadar tutulacağı görünür; "Adını söyle!" tuş açılırken bağırılır (söz "şimdi" derken tuş dört saniye ölüydü)
	hud.set_red_progress(minf(_hold_t / 4.0, 1.0) if _hold_t < 4.0 else 0.0, tr("UI_35O_TUT"))
	if _hold_t >= 2.4 and not _hold.get("soz", true):
		_hold["soz"] = true
		hud.bark("SPK_DROVER", "D35O_DR_GOT", 3.0, true)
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


## Fotoğraf çekilirken oyuncuyla top arasına giren kenara çekilir (arabacı topun ağzını kapatıyordu)
func _onu_ac(hedef: Node3D) -> void:
	var gz := func(x: float, z: float) -> float: return _gy(Vector3(x, 0, z)).y
	var kisiler: Array = [urban, level.drover]
	kisiler.append_array(level.men)
	kisiler.append_array(_nobet)
	while is_instance_valid(hedef) and is_instance_valid(cam) and not cam.done and not player.frozen:
		var p := player.global_position
		var d := (hedef.global_position - p).slide(Vector3.UP)
		var boy := d.length()
		d = d.normalized()
		var yan := Vector3(d.z, 0, -d.x)
		for m: Node3D in kisiler:
			if not is_instance_valid(m) or m.has_meta("cekiliyor"):
				continue
			var v := (m.global_position - p).slide(Vector3.UP)
			var u := v.dot(d)
			var genis := 0.55 + 0.3 * clampf(u, 0.0, boy)      # topun boyu da kadrajda: bakış uzaklaştıkça genişler
			if u < 0.2 or u > boy + 0.5 or absf(v.dot(yan)) > minf(genis, 2.4):
				continue
			var en := Vector3.INF
			for k: float in [1.0, -1.0, 1.35, -1.35, 1.8, -1.8]:
				var q := p + d * u + yan * k * (minf(genis, 2.4) + 0.35)
				if absf(q.x) > 2.1 and (en == Vector3.INF or q.distance_to(m.global_position) < en.distance_to(m.global_position)):      # arabaların üstüne çıkmaz
					en = q
			if en != Vector3.INF:
				_kenara(m, _gy(en), hedef, gz)
		await get_tree().create_timer(0.3, false).timeout


func _kenara(m: Node3D, yer: Vector3, bak: Node3D, gz: Callable) -> void:
	m.set_meta("cekiliyor", true)
	m.set_meta("serbest", true)
	if "look_target" in m:
		m.set("look_target", null)
	if m.has_method("set_activity"):
		m.call("set_activity", "")
	await Stage.approach(m, yer, 0.0, 1.9, Vector3.ZERO, gz)
	if is_instance_valid(m):
		m.remove_meta("cekiliyor")
		if is_instance_valid(bak):
			Stage.face(m, bak.global_position)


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
	if not GameState.autotest:
		_onu_ac(target)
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
			elif _ip_yakin() and not _falling:
				_ip_tut()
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
