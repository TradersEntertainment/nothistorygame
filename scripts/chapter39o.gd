extends Node3D
## Bölüm 39 (yalnız Osmanlı tarafı) — Emanet (Tolga · 29 Mayıs 1453 akşamı → gece, Petrion). docs/OTTOMAN_NEW_B.md §3.
##
## Şehrin çoğunda yağma sürer; teslim olan Petrion gibi birkaç mahalleye Sultan'ın adamları muhafız koyar. Tolga Sultan'ın
## çavuşu Davud'un tercümanıdır. Bölüm yağmayı göstermez ve süslemez; İmparator'un akıbeti bilinmez (gösterilmez).
##   1. Sancak yarışı: listedeki altı kapıya Sultan'ın sancağı (ipuçlarıyla); yağmacı tayfa listedeki kapılara koşar.
##      Moloz ve tek katlı evlerin damları kestirme (tırmanma).
##   2. Kilise kapısı: baltalı iki tayfa; kapı çubuğu azalır. Tezkire göster (2 kez), halka sorarak çavuşu bul, önden
##      koşarak getir; çubuk düşükse balta sapında çekişme (Space ritmi). Kimse yaralanmaz.
##   3. Yangın: kilisenin yanındaki evin damı tutuşur; cumbaya tırman, dumanda eğil (C), yaşlı adamı kolundan tut, pencereden
##      iple indir (E basılı + denge). Düşen kiremitler. Çatı sayacı.
##   4. Nöbet: ateş başında İmparator sorulur (seçim); tespit: kilisenin kapısında nöbet.
##   39O.1 Altı kapı emanette, kapı dayandı, adam zamanında indi · 39O.2 Bazı kapılar geç kaldı
##   Dallanma v3: 38o'da suya düşen tayfa kilisenin kapısındaki baltacılardan biridir. Onu Tolga çektiyse (38O.1) baltasını
##   indirir, kapı yalnız bir baltayla iner (yarı hızda); çekmediyse (38O.2) hatırlatır, ikisi de vurur.
##   --autotest[=late|tezkire|pass|sailor_ok|sailor_bad]   (varsayılan: 39O.1; sailor_ok: 38O.1, sailor_bad: 38O.2)

const Kir := preload("res://scripts/level/kir_esya.gd")
const Yoldas := preload("res://scripts/npc/yoldas.gd")
const FLAG_TIME := 180.0
const DOOR_RATE := 2.0
## 38o'nun izi: kapıyı kaç balta indiriyor (38O.1'de yalnız biri)
var _door_rate := DOOR_RATE
var _axes: Array[Person] = []
const ROOF_TIME := 90.0

var city: Petrion
var player: Player
var hud: Hud
var meter: RowMeter
var balance: BalanceMeter
var cam: TespitCam
var cavus: Person
var elder: Person
var priest: Person
var old_man: Person
var sailors: Array[Person] = []
var looters: Array[Person] = []
var townsfolk: Array[Person] = []
var guards: Array[Soldier] = []
var phase := "intro"
var _outcome := ""
var _photo := ""
var flags_done := 0
var flags_lost := 0
var looters_stopped := 0
var wrong_doors := 0
var door_hp := 100.0
var door_broke := false
var tez_used := 0
var struggles_won := 0
var roof_left := 0.0
var roof_fell := false
var emperor_answer := ""
var _flagged: Dictionary = {}        # kapı indisi → "ours" / "theirs"
var _strokes: Array = []
var _t := 0.0


func _ready() -> void:
	GameState.snapshot(39)
	if GameState.autotest:
		match GameState.autotest_variant:
			"tezkire": GameState.pocket_add("tezkire", "tezkire_12")         # Bölüm 12'de Fatih'in verdiği
			"pass": GameState.pocket_add("guest_pass", "permit_6b")        # 6b'de Theodoros'un verdiği
			"sailor_ok": GameState.chapter_outcomes[38] = "38O.1"
			"sailor_bad": GameState.chapter_outcomes[38] = "38O.2"
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	meter = RowMeter.new()
	meter.sound = ""             # karada kürek şapırtısı ve gürültü çubuğu olmaz
	meter.show_noise = false
	hud.add_child(meter)
	meter.stroke.connect(func(good: bool): _strokes.append(good))
	balance = BalanceMeter.new()
	balance.label_text = tr("UI_OBJ39O_LOWER")
	balance.visible = false
	balance.show_keys = true
	hud.add_child(balance)
	balance.place_bottom()
	var moon := Night.environment(self, 0.006)
	moon.rotation_degrees = Vector3(-24, 140, 0)
	city = Petrion.new()
	add_child(city)
	_build_people()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _build_people() -> void:
	cavus = Person.new({"coat": Color("6a1a1a"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "beard": true,
		"hair": Color("8a8a88"), "skin": Color("c89070")})
	cavus.set_meta("spk", "SPK_CAVUS")
	cavus.position = Vector3(0.6, 0, Petrion.GATE_Z - 2.6)
	cavus.rotation.y = PI
	add_child(cavus)
	cavus.look_target = player
	Props.interactable(cavus, "cavus", Vector3(1.4, 2.0, 1.4), Vector3(0, 1.0, 0))
	elder = Person.new({"coat": Color("4a4a58"), "pants": Color("2a2a30"), "beard": true, "hair": Color("c8c8c0"), "robe": Color("3a3a40"), "skin": Color("d8b090")})
	elder.set_meta("spk", "SPK_TOWNSMAN")
	elder.position = Vector3(-1.0, 0, Petrion.GATE_Z - 3.0)
	elder.rotation.y = PI * 0.8
	add_child(elder)
	elder.look_target = player
	priest = Person.new({"coat": Color("1a1a20"), "pants": Color("1a1a20"), "robe": Color("1a1a20"), "beard": true, "hair": Color("d0d0c8"),
		"hat": "priest", "skin": Color("d8b090")})      # rahip: siyah kalymmavchion (Bizans memur külahı değil)
	priest.set_meta("spk", "SPK_PRIEST")
	# Kilisenin önünde, caddenin ortasına yakın: kapıdaki tayfalarla oyuncunun arasına girmesin
	priest.position = Vector3(-0.2, 0, Petrion.CHURCH_Z + 1.2)
	add_child(priest)
	priest.look_target = player
	# Kapılarda bekleyen halk (ikisi çavuşu görmüş: "?")
	for k in 4:
		var w := Person.new({"coat": [Color("6a5a48"), Color("4a5a6a"), Color("7a4a3a"), Color("5a5040")][k], "pants": Color("2a2a30"),
			"beard": k % 2 == 0, "skin": Color("d8b090")})
		w.set_meta("spk", "SPK_TOWNSMAN")
		w.position = Vector3([3.4, -3.4, 3.4, -3.4][k], 0, [-12.0, -22.0, -42.0, -60.0][k])
		w.rotation.y = PI * 0.5 * (1 if k % 2 == 0 else -1)
		add_child(w)
		w.look_target = player
		Props.interactable(w, "town_%d" % k, Vector3(1.4, 2.0, 1.4), Vector3(0, 1.0, 0))
		townsfolk.append(w)
	for i in city.doors.size():
		var d: Array = city.doors[i]
		var idx: int = d[0]
		Props.interactable(self, "door_%d" % idx, Vector3(1.6, 2.4, 1.8), (d[1] as Vector3) + Vector3(-signf(d[2]) * 0.4, 1.2, 0))


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH39O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH39O_SUB"), 20, Color(1, 1, 1, 0.7)]], 3.0)
	hud.clear_card()
	player.global_position = Vector3(0.0, 0.05, Petrion.GATE_Z - 0.6)
	player.face(cavus.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	await hud.say("SPK_NIHAT", "D39O_N_01")
	# Kalan açılış sözleri oyuncu serbestken söylenir (tırmanma _flags'te açılır; kapı önü düz)
	var lines: Array = [["SPK_TOLGA", "D39O_T_01"], ["SPK_CAVUS", "D39O_C_01"]]
	if GameState.flags.get("petrion_word", "") == "add":
		lines.append(["SPK_CAVUS", "D39O_C_01_ADD"])
	var is_sozu := [["SPK_CAVUS", "D39O_C_02"], ["SPK_TOWNSMAN", "D39O_TW_01"], ["SPK_TOLGA", "D39O_T_02"]]
	if GameState.autotest:
		lines.append_array(is_sozu)
	player.frozen = false
	# Çavuş konuşarak önden yürür, geride kalanı bekler (kapının ağzında durup yalnız "Dinle" deniyordu)
	hud.set_objective(tr("UI_OBJ39O_ENTER"), cavus, 1.9)
	if not GameState.autotest:
		var yp: Array = []
		yp.assign(city.street_path(cavus.global_position, Vector3(1.2, 0.0, Petrion.GATE_Z - 13.0)))
		_cavus_yol = Yoldas.onden(cavus, player, yp, {"hiz": 1.5, "hizli": 3.0})
	hud.say_chain(lines)
	while hud.chain_busy():
		await get_tree().process_frame
	# "Şu sancaklar..." derken demet elinde, iş başlamıştır; söz bitene dek süre saymaz (kırk saniye yalnız "Dinle" yazıyordu)
	if not GameState.autotest:
		_is_sozu = true
		hud.say_chain(is_sozu)
	await _flags()
	await _church_door()
	await _fire()
	await _watch()
	await _end_chapter()


# ---------------------------------------------------------------- 1. sancak yarışı

var _flag_bundle: Node3D
var _planting := false
var _is_sozu := false            # iş anlatılırken yarış süresi işlemez
var _looter_runs: Array = []        # [Person, hedef kapı indisi, varış noktası]


func _flags() -> void:
	phase = "flags"
	player.frozen = false
	player.enable_climb([Rect2(-Petrion.HALF - 7.5, Petrion.END_Z, Petrion.HALF * 2.0 + 15.0, Petrion.GATE_Z - Petrion.END_Z)])
	Lore.scatter(self, "39o")
	_flag_bundle = Node3D.new()
	_flag_bundle.position = Vector3(-0.36, -0.6, -0.55)     # sancak demeti sol kolun altında (kameraya asılıydı)
	player.camera.add_child(_flag_bundle)
	player.free_hold = Vector3(-0.33, -0.48, -0.52)
	_refresh_bundle()
	var t := 0.0
	var looter_at := [50.0, 100.0, 150.0]
	var late := GameState.autotest_variant == "late"
	var bot_t := 0.0
	while flags_done + flags_lost < 6 and t < FLAG_TIME:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		if _is_sozu:
			_is_sozu = hud.chain_busy()
		else:
			t += dt
		_flag_objective(t)
		# Yağmacı tayfa listedeki sancaksız bir kapıya koşar ("Bu kapı benim!")
		if looter_at.size() > 0 and t >= looter_at[0]:
			looter_at.pop_front()
			_send_looter()
		for run: Array in _looter_runs.duplicate():
			var lp: Person = run[0]
			var goal: Vector3 = run[2]
			if not is_instance_valid(lp):
				_looter_runs.erase(run)
				continue
			# Yol: caddenin engellerinin çevresinden (street_path); sıradaki ara noktaya varınca bir sonrakine
			var way: Array = run[3]
			while way.size() > 1 and Vector2(way[0].x - lp.global_position.x, way[0].z - lp.global_position.z).length() < 0.3:
				way.pop_front()
			var d: Vector3 = (way[0] if way.size() > 0 else goal) - lp.global_position
			d.y = 0.0
			if _flagged.has(run[1]):
				# Kapı sancaklıysa geldiği yoldan döner (molozun, kuyunun içinden değil)
				_looter_runs.erase(run)
				_tayfa_doner(lp, run[1], 3.0)
				continue
			if (goal - lp.global_position).length() < 0.4:
				_flagged[run[1]] = "theirs"
				flags_lost += 1
				_plant_flag(run[1], Color("6a6a6a"))
				lp.face_toward(player.global_position)      # "Bu kapı benim!" derken yan duruyordu
				hud.bark("SPK_SAILOR", "D39O_SA_FLAG", 3.0)
				hud.bark("SPK_CAVUS", "D39O_C_LATE", 4.0)
				_looter_runs.erase(run)
				continue
			lp.global_position += d.normalized() * minf(d.length(), 3.6 * dt)
			lp.rotation.y = atan2(d.x, d.z)
		# Bot: listedeki kapılara sırayla gider (=late: üçünden sonra yavaşlar)
		if GameState.autotest and not _planting:
			bot_t -= dt
			if bot_t <= 0.0:
				bot_t = 1.6 if not (late and flags_done >= 3) else 999.0
				for h in 6:
					var idx: int = Petrion.LISTED[h]
					if not _flagged.has(idx):
						player.global_position = city.door_pos(idx) + Vector3(-signf(city.door_pos(idx).x) * 1.2, 0.05, 0)
						_on_interact("door_%d" % idx)
						break
	# Süre sancak dikilirken dolduysa dikiş biter: yoksa _plant_mine silinmiş demete dokunuyor, sonra oyuncuyu çözüyordu
	while _planting:
		await get_tree().process_frame
	hud.set_objective("")
	hud.set_prompt("")
	# Yolda kalan yağmacılar da döner (kapı döngüsü bitince caddenin ortasında donup kalıyorlardı)
	for run: Array in _looter_runs:
		if is_instance_valid(run[0]):
			_tayfa_doner(run[0], run[1], 3.0)
	_looter_runs.clear()
	if is_instance_valid(_flag_bundle):
		_flag_bundle.queue_free()
		player.free_hold = Vector3.INF


## Hedef listesi gözle görüleni yazar: tayfanın koştuğu kapı "!" ile işaretlenir, imleç koşan tayfayı gösterir
func _flag_objective(_tt: float) -> void:
	var kosan := {}
	var yakin: Person = null
	for run: Array in _looter_runs:
		if is_instance_valid(run[0]) and not _flagged.has(run[1]):
			kosan[run[1]] = true
			if yakin == null or run[0].global_position.distance_to(player.global_position) < yakin.global_position.distance_to(player.global_position):
				yakin = run[0]
	var hints := ""
	for h in 6:
		var idx: int = Petrion.LISTED[h]
		var mark := "✓ " if _flagged.get(idx, "") == "ours" else ("✗ " if _flagged.has(idx) else ("! " if kosan.has(idx) else "· "))
		hints += "\n" + mark + tr("UI_HINT39O_%d" % (h + 1))
	if yakin:
		hints += "\n" + tr("UI_OBJ39O_LOOTER")
	hud.set_objective(tr("UI_OBJ39O_FLAG") % [flags_done, 6] + hints, yakin, 2.1)
	_istem_yenile()


## Tayfa vazgeçip geldiği uca döner; caddeden çıkınca silinir
func _tayfa_doner(lp: Person, idx: int, hiz: float) -> void:
	await _yuru(lp, _looter_home(idx), hiz)
	if is_instance_valid(lp):
		lp.queue_free()


## Yağmacının yolu kesildi: Tolga emri gösterir, tayfa mührü görüp döner. Kapı sancaksız kalır, yarış sürer
func _tayfa_dur(k: int) -> void:
	for run: Array in _looter_runs.duplicate():
		if k < looters.size() and run[0] == looters[k]:
			_looter_runs.erase(run)
			looters_stopped += 1
			var lp: Person = run[0]
			lp.face_toward(player.global_position)
			_kagit(1.8)
			Audio.sfx("newspaper", -12.0, 1.2)
			await get_tree().create_timer(1.1, false).timeout
			if is_instance_valid(lp):
				lp.emote("bow")
			await get_tree().create_timer(0.9, false).timeout
			if is_instance_valid(lp):
				_tayfa_doner(lp, run[1], 2.4)
			return


## Kişiyi caddenin engellerinin çevresinden yürütür (ayak hareketi gövdenin yol alışından gelir). Yeni bir yürüyüş
## verilince eskisi bırakılır.
func _yuru(kim: Node3D, hedef: Vector3, hiz: float, bak := Vector3.INF) -> void:
	if not is_instance_valid(kim):
		return
	var no := int(kim.get_meta("yuru_no", 0)) + 1
	kim.set_meta("yuru_no", no)
	if Stage.fast():
		if kim is Person:
			(kim as Person).discount_move(hedef - kim.global_position)
		kim.global_position = hedef
	else:
		for q: Vector3 in city.street_path(kim.global_position, hedef):
			while true:
				await get_tree().process_frame
				if not is_instance_valid(kim) or not kim.is_inside_tree() or int(kim.get_meta("yuru_no", 0)) != no:
					return
				if get_tree().paused:
					continue
				var d := q - kim.global_position
				d.y = 0.0
				if d.length() < 0.06:
					break
				var dt := get_process_delta_time()
				kim.global_position += d.normalized() * minf(d.length(), hiz * dt)
				kim.rotation.y = lerp_angle(kim.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 10.0))
	if bak != Vector3.INF and is_instance_valid(kim):
		var b := bak - kim.global_position
		kim.rotation.y = atan2(b.x, b.z)


func _refresh_bundle() -> void:
	for c in _flag_bundle.get_children():
		c.queue_free()
	for k in maxi(0, 6 - flags_done - flags_lost):
		# Kolun altında sarılı sancaklar: direkler eğik, bezler direğe sarılı
		var s := Node3D.new()
		_flag_bundle.add_child(s)
		Props.cyl(s, 0.012, 0.6, Vector3(k * 0.025, 0.08, 0), Color("6a4a2c"), Vector3(-25, 0, -8.0 + k * 3.0), 4)
		Props.cyl(s, 0.03, 0.2, Vector3(k * 0.025, 0.22, -0.07), Color("b3262d"), Vector3(-25, 0, -8.0 + k * 3.0), 6)
		# G38: direğine sarılı sancak; demet iki sıra
		EsyaModel.k38_el(s, "sancak_sarili", Transform3D(Basis.from_euler(Vector3(-25, 0, -8.0 + k * 3.0) * PI / 180.0) * Basis(Vector3.UP, k), Vector3((k % 3) * 0.055, 0.08, 0.05 * (k / 3))))
	Props.strip_outlines(_flag_bundle)


func _plant_flag(idx: int, col: Color) -> void:
	var p := city.door_pos(idx)
	var side := signf(p.x)
	var f := Node3D.new()
	add_child(f)
	f.position = Vector3(p.x - side * 0.15, 2.4, p.z + 0.7)
	Props.cyl(f, 0.03, 1.4, Vector3(-side * 0.3, 0, 0), Color("6a4a2c"), Vector3(0, 0, side * 60.0), 5)
	# TUR-12: ince çift yüzlü kumaş, direğin ucunda; köşe gölgelendiricisiyle dalgalanır (eski: dönen 3 cm'lik kutu).
	# Kapı duvarına dönmesin diye kurulduğu yöne (sokağa) uçar
	preload("res://scripts/world/ist/kumas.gd").bayrak(f, Vector3(-side * 0.86, 0.33, 0.0), Vector3.BACK, 1.05, 0.62, col, [], 8,
		"Sancak", 0.24, false, true)


func _send_looter() -> void:
	var free: Array = []
	for h in 6:
		var idx: int = Petrion.LISTED[h]
		if not _flagged.has(idx):
			free.append(idx)
	if free.is_empty():
		return
	# Oyuncudan en uzak sancaksız kapıya
	var best: int = free[0]
	var bd := -1.0
	for idx: int in free:
		var dd := city.door_pos(idx).distance_to(player.global_position)
		if dd > bd:
			bd = dd
			best = idx
	var lp := Person.new({"coat": Color("6a5040"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "skin": Color("c89070")})      # gemi tayfası: yeniçeri börkü giymez
	lp.set_meta("no_talk", true)
	for o in looters:      # "Bu kapı benim!" diyen, son koşandır (kartta sahnede olmayan bebek yüz çıkıyordu)
		if is_instance_valid(o) and o.has_meta("spk"):
			o.remove_meta("spk")
	lp.set_meta("spk", "SPK_SAILOR")
	add_child(lp)
	Props.interactable(lp, "looter_%d" % looters.size(), Vector3(1.7, 2.0, 1.7), Vector3(0, 1.0, 0))
	lp.global_position = _looter_home(best)
	lp.equip("torch")
	Kir.mesale(lp)
	looters.append(lp)
	var goal := city.door_pos(best) + Vector3(-signf(city.door_pos(best).x) * 0.6, 0, 0)
	_looter_runs.append([lp, best, goal, city.street_path(lp.global_position, goal)])
	# "Sancağımı diktim!" ancak dikince söylenir; koşan tayfayı hedef yazısı ve imleç gösterir
	Audio.sfx("whistle", -12.0, 0.8)
	Audio.sfx("crowd_gasp", -10.0, 0.9)


## Yağmacının geldiği (ve kaçtığı) yer: uzak kapılar için caddenin ucu (ateşin yanı), yakınlar için deniz kapısı
func _looter_home(idx: int) -> Vector3:
	return Vector3(1.6, 0.0, Petrion.END_Z + 1.0) if city.door_pos(idx).z < -32.0 else Vector3(0.8, 0.0, Petrion.GATE_Z + 2.6)


var _odak := ""
var _istem_k := ""


func _on_focus(id: String) -> void:
	_odak = id
	_istem_k = "?"
	_istem_yenile()


## Odak aynı kalsa da durum değişince istem yenilenir (tezkire hakkı bitti, kapı sancaklandı)
func _istem_yenile() -> void:
	var k := _istem(_odak)
	if k != _istem_k:
		_istem_k = k
		hud.set_prompt(tr(k) if k != "" else "")


## İstem yalnız E'nin o an GERÇEKTEN yapacağı işi yazar (_on_interact aynı işleve bakar)
func _istem(id: String) -> String:
	if id.begins_with("door_"):
		return "UI_PROMPT39O_FLAG" if phase == "flags" and not _planting and not _flagged.has(int(id.trim_prefix("door_"))) else ""
	if id.begins_with("looter_"):
		if phase == "flags":
			for run: Array in _looter_runs:
				if run[0] == looters[int(id.trim_prefix("looter_"))]:
					return "UI_PROMPT39O_SHOW"
		return ""
	if id.begins_with("town_"):
		return "UI_PROMPT39O_ASK" if phase == "door" and _met and not _asked and not _cavus_follow and not _cavus_called else ""
	match id:
		"cavus":
			return "UI_PROMPT39O_CALL" if phase == "door" and _met and not _cavus_follow and not _cavus_called else ""
		"sailor":
			if phase != "door" or not _met or door_broke or player.pinned:
				return ""
			if tez_used < _tez_max() and _tez_pause <= 0.0:
				return "UI_PROMPT39O_SHOW"
			return "UI_PROMPT39O_AXE" if door_hp < 25.0 and struggles_won == 0 else ""
		"oldman":
			return "UI_PROMPT39O_ARM" if phase == "fire" and not _man_follow else ""
		"watchfire":
			return "UI_PROMPT39O_SIT" if phase == "watch" and not _sat else ""
	return ""


func _on_interact(id: String) -> void:
	var ne := _istem(id)
	if ne == "":
		return
	if id.begins_with("door_") and phase == "flags" and not _planting:
		var idx := int(id.trim_prefix("door_"))
		if _flagged.has(idx):
			return
		if idx in Petrion.LISTED:
			_plant_mine(idx)
		else:
			wrong_doors += 1
			hud.bark("SPK_CAVUS", "D39O_C_FLAG_WRONG", 2.5)
			_peek(idx)
			player.stagger(0.4)
		return
	if id.begins_with("looter_"):
		_tayfa_dur(int(id.trim_prefix("looter_")))
		return
	match id:
		"cavus":
			if phase == "door" and not _cavus_follow:
				_cavus_follow = true
				Audio.sfx("whistle", -8.0, 1.0)
		"sailor":
			if ne == "UI_PROMPT39O_SHOW":
				tez_used += 1
				_tez_pause = 20.0 if tez_used == 3 else 15.0
				_show_tez(tez_used == 3)
			else:
				_struggle_req = true
		"oldman":
			if phase == "fire" and not _man_follow:
				_man_follow = true
				Audio.sfx("cough", -8.0, 0.9)
		"watchfire":
			if phase == "watch":
				_sat = true
		_:
			if id.begins_with("town_") and phase == "door":
				_ask(int(id.trim_prefix("town_")))


func _plant_mine(idx: int) -> void:
	_planting = true
	_flagged[idx] = "ours"      # dikilen kapı alınmıştır: 1 sn içinde varan yağmacı aynı kapıyı ikinci kez sayıyordu
	player.frozen = true
	# Sancak demetten çekilir, kapının halkasına uzatılır (demetten biri eksiliyor, kapıda beliriyordu)
	var dp := city.door_pos(idx)
	var nb := _flag_bundle.get_child_count()
	if nb > 0:
		(_flag_bundle.get_child(nb - 1) as Node3D).visible = false
	var pole := Node3D.new()
	add_child(pole)
	pole.global_transform = _flag_bundle.global_transform
	Props.cyl(pole, 0.012, 0.6, Vector3(0, 0.08, 0), Color("6a4a2c"), Vector3(-25, 0, 0), 4)
	Props.cyl(pole, 0.03, 0.2, Vector3(0, 0.22, -0.07), Color("b3262d"), Vector3(-25, 0, 0), 6)
	Props.strip_outlines(pole)
	EsyaModel.k38_el(pole, "sancak_sarili", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-25.0)), Vector3(0, 0.08, 0)))      # G38
	player.hand_gesture("reach")
	var pt := pole.create_tween()
	pt.tween_property(pole, "global_position", Vector3(dp.x - signf(dp.x) * 0.15, 2.4, dp.z + 0.7), 0.05 if Handover.instant() else 0.45).set_trans(Tween.TRANS_SINE)
	pt.tween_callback(pole.queue_free)
	# 1 sn: direği kapı halkasına geçirip iki avuçla sıkıştırır
	Audio.sfx("pick_tap", -6.0, 1.2)
	await get_tree().create_timer(0.5, false).timeout
	Audio.sfx("pick_tap", -6.0, 1.0)
	await get_tree().create_timer(0.5, false).timeout
	flags_done += 1
	_plant_flag(idx, Color("b3262d"))
	_refresh_bundle()
	hud.bark("SPK_CAVUS", "D39O_C_FLAG_OK", 2.0)
	# Bir yeniçeri o kapıya yürüyerek gelir, yanında durur: sıranın yanından, ateşin, kuyunun çevresinden, molozun sağdaki
	# dar geçidinden (dümdüz yürüyünce taşların içinden geçiyordu)
	var g := Soldier.new(Color("b3262d"), "stand", "bork")
	add_child(g)
	g.position = Vector3(0.8, 0.0, Petrion.END_Z + 1.5)
	g.equip("spear")
	var goal := city.guard_spot(idx)
	var tw := g.create_tween()
	var at := g.position
	for q: Vector3 in city.street_path(at, goal):
		tw.tween_callback(func(): g.rotation.y = atan2(q.x - g.position.x, q.z - g.position.z))
		tw.tween_property(g, "position", q, at.distance_to(q) / 3.0)
		at = q
	tw.tween_callback(func(): g.rotation.y = -signf(goal.x) * PI * 0.5)
	guards.append(g)
	player.frozen = false
	_planting = false


## Yanlış kapı: aralanır, korkmuş bir yüz görünür, kapanır
func _peek(idx: int) -> void:
	for d: Array in city.doors:
		if d[0] == idx:
			var door: Node3D = d[3]
			var tw := door.create_tween()
			tw.tween_property(door, "position:z", door.position.z + 0.5, 0.3)
			tw.tween_interval(0.6)
			tw.tween_property(door, "position:z", door.position.z, 0.3)
			Audio.sfx("door_open", -10.0, 1.3)


# ---------------------------------------------------------------- 2. kilise kapısı

var _cavus_follow := false
## Misafir İzni (6b): kapıdaki Rum komşu Theodoros'un mührünü tanır, çavuşu kendisi koşup getirir. Çavuş kiliseye
## kendi yürür (molozun yanındaki aralıktan)
var _cavus_called := false
var _cavus_yol: Node            # açılışta önden yürüyüşü (Yoldas)
var _tez_pause := 0.0
var _struggle_req := false
var _asked := false


var _met := false                   # Tolga kapıya vardı, tayfalarla konuştu
var _silahsiz: Array[Person] = []    # baltası alınan tayfa: kapıya omzuyla yüklenir
var _kapi_nobetci: Soldier


## Konuşma yürürken söylenir; bitene dek bekler (oyuncu serbest)
func _zincir(lines: Array) -> void:
	while hud.chain_busy():
		await get_tree().process_frame
	hud.say_chain(lines)
	while hud.chain_busy():
		await get_tree().process_frame


func _church_door() -> void:
	phase = "door"
	if is_instance_valid(_cavus_yol):
		_cavus_yol.dur()
	for o in looters:
		if is_instance_valid(o) and o.has_meta("spk"):
			o.remove_meta("spk")
	# Çavuş bölümün başındaki yerinde, deniz kapısında bekler: sorulan komşu da orayı tarif ediyor ("kuyunun oradan
	# aşağı, kapıya doğru"). Uzak uç yalnız "late" denemesinde
	if GameState.autotest_variant == "late":
		cavus.global_position = Vector3(1.6, 0.0, Petrion.END_Z + 4.0)
	var kapi := Vector3(-Petrion.HALF + 1.0, 0.0, Petrion.CHURCH_Z)
	# Tayfalar caddenin öbür ucundan baltayla koşup gelir (karartıp oyuncuyu kapının önüne, onları kapıya koyuyordu)
	for k in 2:
		var s := Person.new({"coat": [Color("6a5040"), Color("5a6a7a")][k], "pants": Color("e8e0d0"), "hat": "azap", "mustache": true,
			"beard": k == 1, "skin": Color("c89070")})
		s.set_meta("spk", "SPK_SAILOR")
		s.position = Vector3(1.5 + k * 0.9, 0, Petrion.END_Z + 1.0 - k * 0.8)
		add_child(s)
		s.equip("axe")
		Props.interactable(s, "sailor", Vector3(1.4, 2.0, 1.4), Vector3(0, 1.0, 0))
		sailors.append(s)
		_yuru(s, Vector3(-Petrion.HALF + 0.9, 0, Petrion.CHURCH_Z - 0.8 + k * 1.6), 3.6, Vector3(-Petrion.HALF - 2.0, 0, Petrion.CHURCH_Z - 0.8 + k * 1.6))
	if GameState.autotest:
		player.global_position = Vector3(-1.0, 0.05, Petrion.CHURCH_Z + 6.0)
		player.face(Vector3(-Petrion.HALF, 1.5, Petrion.CHURCH_Z))
	if flags_done >= 5:      # yarısı sancaksızken "kapılar sancaklı" denmez
		await _zincir([["SPK_TOLGA", "D39O_T_FLAGS"]])
	_axes.assign(sailors)
	var onceki_muzik := Audio.current_music()
	Audio.music("tension", 0.8)
	hud.say_chain([["SPK_PRIEST", "D39O_PR_01"], ["SPK_TOLGA", "D39O_T_03"]])
	var t := 0.0
	var bekle := 0.0
	var axe_t := 0.0
	var far_said := false
	var late := GameState.autotest_variant == "late"
	while true:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		if _met:
			t += dt
		else:
			bekle += dt
		var kapida := sailors[0].global_position.distance_to(kapi) < 1.5
		# Tolga kapıya varınca tayfa ona döner (oyuncu kendi yürür; gelmezse baltalar işini sürdürür)
		if not _met and kapida and not hud.chain_busy() and not door_broke and Vector2(player.global_position.x - kapi.x, player.global_position.z - kapi.z).length() < 7.5:
			_met = true
			player.frozen = true
			sailors[0].face_toward(player.global_position)
			player.face(sailors[0].global_position + Vector3(0, 1.5, 0))
			await hud.say("SPK_SAILOR", "D39O_SA_01")
			await _sailor_memory()
			player.frozen = false
			continue
		# Kapı: baltalar sırayla iner (tezkire gösterilmişse bekler). Tolga gelmeden ilk 40 sn kapı yalnız çizilir
		if not kapida or door_broke:
			pass
		elif _tez_pause > 0.0:
			_tez_pause -= dt
		else:
			door_hp = maxf(0.0 if _met or bekle > 40.0 else 95.0, door_hp - _door_rate * dt)
			axe_t -= dt
			if axe_t <= 0.0:
				axe_t = 0.9
				_axe_swing()
		if not door_broke:
			city.set_door_damage(2 if door_hp < 35.0 else (1 if door_hp < 70.0 else 0))
		if kapida:
			hud.set_chase(tr("UI_CH39O_DOOR"), door_hp / 100.0, false)
		_istem_yenile()
		# Hedef
		if not _met and not door_broke:
			hud.set_objective(tr("UI_OBJ39O_DOOR"), Vector3(-Petrion.HALF, 2.6, Petrion.CHURCH_Z))
		elif _cavus_called:
			hud.set_objective(tr("UI_OBJ39O_COMING"), cavus, 2.2)
			_cavus_git(Vector3(-Petrion.HALF + 1.7, 0.0, Petrion.CHURCH_Z + 2.0), 3.6, dt)
			if cavus.global_position.distance_to(kapi) < 7.0:
				break
		elif not _cavus_follow:
			var yazi := tr("UI_OBJ39O_FIND") if _asked or tez_used > 0 else tr("UI_OBJ39O_DOOR")
			if door_hp < 25.0 and struggles_won == 0 and not door_broke:
				yazi += "\n" + tr("UI_OBJ39O_STRUGGLE")
			if _asked:
				hud.set_objective(yazi, cavus, 2.2)
			else:
				hud.set_objective(yazi)
		else:
			# Çavuş uzun adımlarla izler; 12 m'den fazla açılırsan yavaşlar (durmaz: "önden koş" denen oyuncu koşunca adam yolun
			# başında dikilip kalıyordu), imleç ona geçer
			var d := player.global_position - cavus.global_position
			d.y = 0.0
			if d.length() > 12.0:
				hud.set_objective(tr("UI_OBJ39O_LEAD"), cavus, 2.2)
				if not far_said:
					far_said = true
					hud.bark("SPK_CAVUS", "D39O_C_FAR", 2.5)
				_cavus_git(player.global_position, 2.0, dt)
			else:
				hud.set_objective(tr("UI_OBJ39O_LEAD"), Vector3(-Petrion.HALF + 1.0, 2.0, Petrion.CHURCH_Z))
				if d.length() > 1.6:
					far_said = false
					_cavus_git(player.global_position, 3.2, dt)
			if cavus.global_position.distance_to(kapi) < 7.0:
				break
		# Çekişme: kapı çubuğu 25'in altındaysa balta sapını kavra
		if _struggle_req:
			_struggle_req = false
			if not door_broke:
				await _struggle()
		if door_hp <= 0.0 and not door_broke:
			door_broke = true
			city.set_door_damage(3)
			Audio.sfx("cave_in", -8.0, 1.3)
			Fx.trauma(0.25)
			Vfx.dust(self, Vector3(-Petrion.HALF, 1.2, Petrion.CHURCH_Z), 1.2)
			# Papaz eşiğe geçer, tayfalar önünde durur; gürültüyü duyan çavuş kendisi koşar (yolu tutan çavuşa dokunulmaz)
			_yuru(priest, Vector3(-Petrion.HALF + 0.35, 0.0, Petrion.CHURCH_Z), 3.4, Vector3(2.0, 0.0, Petrion.CHURCH_Z))
			for k in 2:
				if sailors[k] in _axes:
					_yuru(sailors[k], Vector3(-Petrion.HALF + 2.0, 0.0, Petrion.CHURCH_Z - 1.0 + k * 2.0), 1.2, Vector3(-Petrion.HALF, 0.0, Petrion.CHURCH_Z))
			if not (_cavus_follow and cavus.global_position.distance_to(player.global_position) < 12.0) and not _cavus_called:
				_cavus_follow = false
				_call_cavus()
		# Bot
		if GameState.autotest and _met:
			if late and not door_broke:
				pass
			elif tez_used < _tez_max() and _tez_pause <= 0.0 and t > 1.0 and not late:
				_on_interact("sailor")
			elif GameState.autotest_variant == "tezkire" and tez_used < _tez_max():
				pass          # üç gösterim de denensin: çavuş ondan sonra aranır
			elif not _asked and not late:
				# Oyuncu gibi: kapıdaki adamın yanına gidip ona sorar (eskiden uzaktan, arkası dönük soruyordu)
				var tw: Node3D = townsfolk[1]
				player.global_position = tw.global_position + tw.global_transform.basis.z * 1.3 + Vector3(0, 0.05, 0)
				player.face(tw.global_position + Vector3(0, 1.5, 0))
				_ask(1)
			elif not _cavus_follow and not _cavus_called:
				player.global_position = cavus.global_position + Vector3(0, 0.05, 1.4)
				_on_interact("cavus")
			else:
				var goal := Vector3(-0.5, 0.05, Petrion.CHURCH_Z + 2.5)
				if not _cavus_called and player.global_position.distance_to(cavus.global_position) > 6.0:       # çavuşu geride bırakma: geri dön
					goal = Vector3(cavus.global_position.x, player.global_position.y, cavus.global_position.z)
				if absf(player.global_position.z - Petrion.RUBBLE_Z) < 3.0 and player.global_position.x < 3.2:
					goal = Vector3(3.6, player.global_position.y, player.global_position.z)        # molozun yanındaki aralıktan
				player.global_position = player.global_position.move_toward(goal, dt * 4.0)
				if player.global_position.distance_to(goal) > 0.5:
					player.face(goal + Vector3(0, 1.6, 0))
				if door_hp < 25.0 and struggles_won == 0 and not late:
					_struggle_req = true
		if t > 160.0 or bekle > 240.0:
			break
	hud.set_chase("", 0.0)
	hud.set_prompt("")
	if Audio.current_music() == "tension":
		Audio.music(onceki_muzik)
	# Oyuncu caddenin başka yerindeyse sahneye kendisi gelir
	var cto := Vector3(-Petrion.HALF + 1.7, 0.0, Petrion.CHURCH_Z + 2.0)
	_yuru(cavus, cto, 2.6, Vector3(1.0, 0.0, Petrion.CHURCH_Z + 3.0))
	var gel := 0.0
	while not GameState.autotest and player.global_position.distance_to(kapi) > 10.0 and gel < 60.0:
		hud.set_objective(tr("UI_OBJ39O_GEL"), cavus, 2.2)
		await get_tree().process_frame
		if not get_tree().paused:
			gel += get_process_delta_time()
	hud.set_objective("")
	player.frozen = true
	await Stage.walk_player(player, Vector3(0.6, 0.05, Petrion.CHURCH_Z + 4.2), 0.0, cto + Vector3(0, 1.6, 0))
	await Handover.wait(self, 0.05 if Stage.fast() else 0.6)
	cavus.face_toward(sailors[0].global_position)
	player.face(cavus.global_position + Vector3(0, 1.6, 0))
	player.frozen = false      # çavuş tayfayı azarlarken gezilir (yarım dakika donuk bekleniyordu)
	hud.set_objective(tr("UI_OBJ39O_BALTA"), sailors[0], 2.2)
	await _zincir([["SPK_CAVUS", "D39O_C_03"]] + ([["SPK_TOLGA", "D39O_T_DOOR_BROKE"]] if door_broke else []))
	# Emri duyan tayfalar kapıdan çekilir, baltaları yere bırakır
	await Stage.approach(sailors[0], Vector3(-1.5, 0.0, Petrion.CHURCH_Z - 0.7), 0.0, 1.0)
	sailors[0].face_toward(player.global_position)
	await _zincir([["SPK_SAILOR", "D39O_SA_02"]])
	for k in 2:
		_balta_birak(sailors[k], Vector3(-0.9 + k * 0.5, 0.04, Petrion.CHURCH_Z - 1.6 - k * 0.5))
		_yuru(sailors[k], Vector3(1.4 + k * 0.7, 0.0, Petrion.CHURCH_Z - 0.4 + k * 1.3), 1.5, Vector3(-3.0, 0.0, Petrion.CHURCH_Z + 1.0))
	# "Kapıya yeniçeri dikiyorum": nöbetçi o anda ateşin başından yürüyüp kapının yanına geçer
	_kapi_nobetci = Soldier.new(Color("b3262d"), "stand", "bork")
	add_child(_kapi_nobetci)
	_kapi_nobetci.global_position = Vector3(1.6, 0.0, Petrion.END_Z + 1.5)
	_kapi_nobetci.equip("spear")
	_yuru(_kapi_nobetci, Vector3(-Petrion.HALF + 0.8, 0, Petrion.CHURCH_Z - 1.7), 3.0, Vector3(2.0, 0.0, Petrion.CHURCH_Z - 1.7))
	await _zincir([["SPK_CAVUS", "D39O_C_04"]])
	# Kalan sözler yürürken: sekiz replik boyunca donuk bekleniyordu
	phase = "talk"
	player.frozen = false
	# "İçeridekilere söyle": sözü çevirmek için rahibin yanına oyuncu gider, konuşma o zaman başlar
	hud.set_objective(tr("UI_OBJ39O_CEVIR"), priest, 1.9)
	var git := 0.0
	while not GameState.autotest and git < 60.0 and player.global_position.distance_to(priest.global_position) > 3.4:
		await get_tree().process_frame
		if not get_tree().paused:
			git += get_process_delta_time()
	priest.look_target = player
	await _zincir([["SPK_TOLGA", "D39O_T_04"], ["SPK_PRIEST", "D39O_PR_02"], ["SPK_TOLGA", "D39O_T_05"]])
	hud.set_objective("")


var _cyol: Array[Vector3] = []
var _cyol_hedef := Vector3.INF


## Çavuş hedefe engellerin çevresinden bir adım atar. Moloz araya girince (oyuncu üstünden tırmanınca) dümdüz gelip
## taşa dayanıyordu: önü kapalıysa yol bir kez aranır, hedef 2,5 m'den çok kayınca yenilenir.
func _cavus_git(hedef: Vector3, hiz: float, dt: float) -> void:
	var at := cavus.global_position
	hedef.y = 0.0
	if RectNav.inside(hedef, city.nav, 0.35) and absf(hedef.z - Petrion.RUBBLE_Z) < 3.0:
		hedef = Vector3(3.6, 0.0, Petrion.RUBBLE_Z + (2.8 if at.z > Petrion.RUBBLE_Z else -2.8))      # oyuncu molozun üstünde
	if RectNav.clear(Vector2(at.x, at.z), Vector2(hedef.x, hedef.z), city.nav, 0.35):
		_cyol = [hedef]
		_cyol_hedef = hedef
	elif _cyol.is_empty() or _cyol_hedef.distance_to(hedef) > 2.5:
		_cyol = city.street_path(at, hedef)
		_cyol_hedef = hedef
	while _cyol.size() > 1 and Vector2(_cyol[0].x - at.x, _cyol[0].z - at.z).length() < 0.3:
		_cyol.pop_front()
	var d := _cyol[0] - at
	d.y = 0.0
	if d.length() < 0.05:
		return
	cavus.global_position += d.normalized() * minf(d.length(), hiz * dt)
	cavus.rotation.y = lerp_angle(cavus.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 10.0))


## Tayfanın baltası elinden çıkar, yerde yatar
func _balta_birak(s: Person, yer: Vector3) -> void:
	if s in _silahsiz or not is_instance_valid(s) or s.get_node_or_null("BaltaYok"):
		return
	var im := Node.new()
	im.name = "BaltaYok"
	s.add_child(im)
	s.unequip("Axe")
	var ax := Items.tool_model("axe")
	add_child(ax)
	ax.global_transform = Transform3D(Basis(Vector3.UP, 0.7 + yer.x) * Basis(Vector3.BACK, PI * 0.5), yer)
	Audio.sfx("land_pot", -14.0, 0.8)


## Dallanma v3: 38o'nun izi. Rıhtımla teknenin arasına düşen tayfa (aynı ceket, börk, bıyık) bu kapıda. Tolga onu
## çektiyse (38O.1) tanır, baltasını indirip kenara çekilir: kapıyı tek balta indirir. Çekmediyse (38O.2) hatırlatır.
func _sailor_memory() -> void:
	var o := String(GameState.chapter_outcomes.get(38, ""))
	if o == "" or sailors.is_empty():
		return
	var s: Person = sailors[0]
	s.look_target = player
	if o == "38O.1":
		await hud.say("SPK_SAILOR", "D39O_SA_38_OK")
		await hud.say("SPK_TOLGA", "D39O_T_38_OK")
		_axes.erase(s)
		_door_rate = DOOR_RATE * 0.5
		var tw := s.create_tween()
		tw.tween_property(s, "global_position:x", s.global_position.x + 1.1, 0.8)
	else:
		# 38O.2: merdiven ya da ateş eksik kaldı; tayfayı Tolga çektiyse hakkını yemez ama yine de vurur
		await hud.say("SPK_SAILOR", "D39O_SA_38_MID" if GameState.flags.get("pulled_38o", false) else "D39O_SA_38_BAD")
		await hud.say("SPK_TOLGA", "D39O_T_38_BAD")
		s.look_target = null


var _yonga: CPUParticles3D
var _yongalar: MultiMeshInstance3D


func _axe_swing() -> void:
	if _axes.is_empty():
		return
	var s: Person = _axes[randi() % _axes.size()]
	s.look_target = null
	s.rotation.y = -PI * 0.5
	if s in _silahsiz:
		# Baltası Tolga'da: omzuyla yüklenir
		var x0 := -Petrion.HALF + 0.9
		var ot := s.create_tween()
		ot.tween_property(s, "global_position:x", x0 - 0.3, 0.12).set_ease(Tween.EASE_IN)
		ot.tween_property(s, "global_position:x", x0, 0.4)
		Audio.sfx("land_thud", -9.0, randf_range(1.2, 1.4))
		return
	if s.rig:
		s.rig.lock += 1
		var tw := s.create_tween()
		tw.tween_property(s.rig.arm_r, "rotation", Vector3(-2.6, 0, 0.2), 0.25)
		tw.tween_property(s.rig.arm_r, "rotation", Vector3(-0.6, 0, 0.1), 0.12)
		tw.tween_callback(func():
			if is_instance_valid(s) and s.rig:
				s.rig.lock = maxi(s.rig.lock - 1, 0))
	Audio.sfx("chop", -6.0, randf_range(0.9, 1.1))
	# Sıçrayan yongalar; dibinde birikir (her vuruşta kapının önünde havada asılı bir top kalıyordu)
	if _yonga == null:
		_yonga = Kir.yonga_sicrat(self, Vector3(1.0, 0.7, 0.0))
		_yongalar = Kir.yongalar(self, Vector3(-Petrion.HALF + 0.75, 0.0, Petrion.CHURCH_Z), Vector2(0.9, 1.7), 90, 3947)
	_yonga.position = Vector3(-Petrion.HALF + 0.22, randf_range(1.2, 1.7), s.global_position.z + randf_range(-0.2, 0.2))
	_yonga.restart()
	_yongalar.multimesh.visible_instance_count = mini(_yongalar.multimesh.visible_instance_count + 6, 90)


## Kaç kez gösterilebilir: Davud'un emri iki kez; Sultan'ın Tolga'ya kendi eliyle verdiği tezkire (Bölüm 12) cepteyse üç.
func _tez_max() -> int:
	return 3 if GameState.in_pocket("tezkire") else 2


func _show_tez(sultan := false) -> void:
	if sultan:
		# Üçüncü gösterim: emir değil, Sultan'ın tuğrası ve Tolga'nın adı. Tayfa kâğıdı alnına götürür, daha uzun bekler
		GameState.pocket_use("tezkire", "tezkire_39o")
		player.show_prop("tezkire", 2.6)
		await hud.say("SPK_TOLGA", "D39O_T_TEZ_SULTAN")
		# "(Kâğıdı alnına götürür.) Baltalar iner": öndeki denizci eğilir, baltasını indirir
		if not sailors.is_empty() and is_instance_valid(sailors[0]):
			sailors[0].emote("bow")
		hud.bark("SPK_SAILOR", "D39O_SA_TEZ_SULTAN", 4.5)
		return
	await hud.say("SPK_TOLGA", "D39O_T_TEZ")
	hud.bark("SPK_SAILOR", "D39O_SA_TEZ", 4.0)
	_kagit(2.0)


## Tezkire: elde kâğıt ve mühür (kısa)
func _kagit(sure: float) -> void:
	var paper := Node3D.new()
	paper.position = Vector3(0.05, -0.25, -0.5)
	player.camera.add_child(paper)
	var held_before := player.free_hold
	player.free_hold = Vector3(-0.06, -0.33, -0.5)      # kâğıdı sol el tutar
	Props.box(paper, Vector3(0.2, 0.26, 0.01), Vector3.ZERO, Color("e8dcc0"))
	Props.cyl(paper, 0.03, 0.01, Vector3(0, -0.08, 0.01), Color("b3262d"), Vector3(90, 0, 0), 10)
	Props.strip_outlines(paper)
	# G38: mühürlü tezkire, boyuna (mühür altta)
	EsyaModel.k38(paper, "esya_tezkire_acik", {"e": [Vector3(0, 0, -1), Vector3(-1, 0, 0)], "k": Vector3(0, 1, 0), "y": "merkez", "kutu": AABB(Vector3(-0.1, -0.08, -0.005), Vector3(0.2, 0.28, 0.01))})
	get_tree().create_timer(sure, false).timeout.connect(func():
		paper.queue_free()
		player.free_hold = held_before)


func _ask(k: int) -> void:
	if _asked:
		return
	_asked = true
	# Misafir İzni (6b): komşu Logothetes Theodoros'un mührünü tanır; çavuşu kendisi koşup getirir
	if GameState.in_pocket("guest_pass"):
		player.show_prop("guest_pass", 2.4)
		GameState.pocket_use("guest_pass", "pass_39o")
		await hud.say("SPK_TOWNSMAN", "D39O_TW_PASS")
		_call_cavus()
		var tw: Person = townsfolk[k] if k < townsfolk.size() else null
		if tw:
			tw.leave(tw.global_position * 2.0 - cavus.global_position, 6.0, 2.0)      # çavuşa doğru koşar
		return
	await hud.say("SPK_TOWNSMAN", "D39O_TW_POINT")


func _call_cavus() -> void:
	_cavus_called = true
	Audio.sfx("whistle", -8.0, 1.0)
	_cyol.clear()


## Balta sapında çekişme: üç iyi çekiş = balta Tolga'da (+12 sn); kötü çekişte itilir (−15 can)
func _struggle() -> void:
	if struggles_won > 0:
		return
	# En yakın baltacının sapı: ikisi yüz yüze, Tolga yerinde (Space zıplatmaz, duvara tutundurmaz)
	var rakip: Person = null
	for s in _axes:
		if rakip == null or s.global_position.distance_to(player.global_position) < rakip.global_position.distance_to(player.global_position):
			rakip = s
	if rakip == null:
		return
	rakip.face_toward(player.global_position)
	player.face(rakip.global_position + Vector3(0, 1.35, 0))
	player.pinned = true
	hud.set_prompt("")
	hud.set_qte(tr("UI_OBJ39O_STRUGGLE"))
	_strokes.clear()
	meter.enabled = true
	var good := 0
	var t := 0.0
	while good < 3 and t < 10.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		if Input.is_action_just_pressed("jump"):
			meter.press()
		while _strokes.size() > 0:
			if _strokes.pop_front():
				good += 1
				Fx.trauma(0.2)
				Audio.sfx("wood_creak", -6.0, 1.2 + good * 0.1)
				player.hand_gesture("reach")
			else:
				player.hurt(15.0, rakip.global_position)
				Audio.sfx("cloth", -6.0, 0.8)
				player.stagger(1.0)
				hud.bark("SPK_TOLGA", "D39O_T_STRUGGLE_BAD", 2.0)
	meter.enabled = false
	hud.set_qte("")
	player.pinned = false
	if good >= 3:
		struggles_won += 1
		# Balta elden çıkar, Tolga'nın ardına düşer; o tayfa artık omzuyla vurur
		var ark := player.global_transform.basis.z
		_balta_birak(rakip, Vector3(player.global_position.x + ark.x * 0.9, 0.04, player.global_position.z + ark.z * 0.9))
		_silahsiz.append(rakip)
		door_hp = minf(100.0, door_hp + 24.0)      # +12 sn
		hud.bark("SPK_TOLGA", "D39O_T_STRUGGLE_OK", 3.0)


# ---------------------------------------------------------------- 3. yangın

var _man_follow := false
var _lowered := false
var _tile_t := 6.0
var _holder: Person                  # ipi aşağıda tutan sokak tayfası (pencere altı)
var _rope_top: Node3D                # pencereden adamın başına
var _rope_low: Node3D                # adamın ellerinden tayfanın ellerine


## İp: pencerenin kenarından sokaktaki tayfaya uzanır; adam ipin ucunda iner (önceden yalnız adam ışınlanıp düşüyordu).
func _start_rope() -> void:
	# İpi tutan, kapıyı kırmaya gelen tayfa: yangın başlayınca pencerenin altına koşmuştu
	_holder = sailors[0]
	_holder.set_meta("yuru_no", int(_holder.get_meta("yuru_no", 0)) + 1)
	_holder.global_position = _ip_yeri()
	_holder.face_toward(Vector3(city.lower_window.x, 0.0, city.lower_window.z))
	_holder.set_activity("haul")
	_rope_top = Props.cyl(self, 0.022, 1.0, Vector3.ZERO, Color("8a6a40"), Vector3.ZERO, 7)
	_rope_low = Props.cyl(self, 0.022, 1.0, Vector3.ZERO, Color("8a6a40"), Vector3.ZERO, 7)


func _ip_yeri() -> Vector3:
	return Vector3(signf(city.lower_window.x) * 2.6, 0.0, city.lower_window.z)


## Yangına su: öteki tayfa ve komşular yalaktan kova taşıyıp evin kapısına serper
func _kovaci(p: Person, k: int) -> void:
	if not is_instance_valid(p):
		return
	p.look_target = null
	p.give_tool("bucket")
	var yalak := Vector3(-Petrion.HALF + 1.5, 0.0, -55.9 + k * 0.8)
	var ev := Vector3(Petrion.FIRE_HOUSE.x + 2.1, 0.0, Petrion.FIRE_HOUSE.z + 0.9 - k * 0.9)
	while phase == "fire" and is_instance_valid(p):
		await _yuru(p, yalak, 3.0, yalak + Vector3(-2, 0, 0))
		await get_tree().create_timer(0.9, false).timeout
		if phase != "fire" or not is_instance_valid(p):
			break
		await _yuru(p, ev, 2.4, ev + Vector3(-2, 0, 0))
		await get_tree().create_timer(0.3, false).timeout
		if phase != "fire" or not is_instance_valid(p):
			break
		Vfx.splash(self, Vector3(Petrion.FIRE_HOUSE.x + 0.5, 0.7, ev.z), 0.8)
		Vfx.steam(self, Vector3(Petrion.FIRE_HOUSE.x + 0.4, 0.6, ev.z), true, 1.5)
		if p.global_position.distance_to(player.global_position) < 18.0:
			Audio.sfx("splash", -14.0, randf_range(0.9, 1.15))
		await get_tree().create_timer(0.8, false).timeout
	if is_instance_valid(p):
		p.drop_tools()


## Tolga adamın ardından aynı ipten sokağa iner (karartıp sokağa koyuyordu)
func _ipten_in() -> void:
	var ic := signf(city.lower_window.x)
	var dis := Vector3(city.lower_window.x - ic * 0.75, Petrion.ROOM_Y + 0.1, city.lower_window.z)
	player.pinned = true
	var tw := player.create_tween()
	tw.tween_property(player, "global_position", dis, 0.02 if Stage.fast() else 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "global_position", Vector3(dis.x, 0.05, dis.z), 0.02 if Stage.fast() else 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	Audio.sfx("cloth", -6.0, 0.9)
	await tw.finished
	Audio.sfx("footstep_stone_2", -4.0, 0.9)
	Fx.trauma(0.12)
	player.pinned = false


## İki nokta arasına silindiri yerleştirir (silindir yüksekliği 1: y ekseni boyunca uzatılır).
func _rope_between(n: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var len := d.length()
	if n == null or not is_instance_valid(n) or len < 0.01:
		return
	var up := d / len
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT).normalized()
	var fwd := side.cross(up)
	n.global_transform = Transform3D(Basis(side, up * len, fwd), (a + b) * 0.5)


## Yanan odadaki yaşlı adam (Rig.poz_ek; son iki sayı gövdenin yeri): dizleri yerde, gövdesi öne kapanmış
const YIGIK := [0.98, -1.86, -1.74, 2.42, 2.3, -1.22, -1.0, -0.12, -2.2, -0.36, -0.085, -0.57]

var _alevler: Array = []


## Cumbaya dayanan merdiven: tepesinden çıkan cumbanın döşemesine basar
class CumbaMerdiveni extends Ladder:
	var cikis := Vector3.INF

	func _init(p_height := 6.0, p_tilt := 15.0, p_color := Color("6a4a2c")) -> void:
		super(p_height, p_tilt, p_color)

	func top_exit() -> Vector3:
		return cikis if cikis != Vector3.INF else super()


## Mahalleli yanan evin cumbasına merdiven dayar, dibini tutar (cumbanın altından tırmanan oyuncu odayı bulamayıp dama
## çıkıyordu; "Cumbaya tırman" denen yere gözle görülen yol)
func _merdiven_getir(kim: Person) -> void:
	var z := city.bay_top.z + 0.3
	var dip := Vector3(-1.75, 0.0, z)
	var tepe := Vector3(city.bay_top.x - 0.05, Petrion.ROOM_Y + 0.4, z)
	var d := tepe - dip
	var m := CumbaMerdiveni.new(d.length(), rad_to_deg(atan2(-d.x, d.y)), Color("6a4a2c"))
	m.cikis = Vector3(city.bay_top.x - 0.65, Petrion.ROOM_Y + 0.05, z)
	m.position = dip
	m.rotation.y = PI * 0.5
	add_child(m)
	# Yere yatıkken kaldırılır, cumbaya yaslanır
	m.rotation.x = 1.15
	var tw := m.create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(m, "rotation:x", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): Audio.sfx_at("land_thud", m, -4.0, 1.1))
	_yuru(kim, dip + Vector3(0.35, 0.0, 0.85), 3.4, dip + Vector3(-1.0, 1.4, 0.0))


func _fire() -> void:
	phase = "fire"
	var fh := Petrion.FIRE_HOUSE
	_alevler.append(city.yangin())      # damda, pencerede, kapıda iç içe alevler (dört düz alev levhasıydı)
	Audio.sfx("cave_in", -12.0, 1.5)
	old_man = Person.new({"coat": Color("6a5a48"), "pants": Color("3a3028"), "beard": true, "hair": Color("e0e0d8"), "skin": Color("d8b090")})
	old_man.set_meta("spk", "SPK_TOWNSMAN")
	old_man.set_meta("climber", true)
	add_child(old_man)
	old_man.global_position = city.fire_room + Vector3(-1.0, 0.0, -1.6)
	# Dumanın altında dizlerinin üstüne yığılmış, öne kapanmış: sol eli yerde, sağ kolu ağzında, isli (yangının dibinde eli yüzünde,
	# telefonla konuşur gibi sakin oturuyordu)
	old_man.set_activity("crouch")
	old_man.rig.poz_ek = YIGIK.duplicate()
	old_man.rig.mood = "worried"
	get_tree().create_timer(0.6, false).timeout.connect(func() -> void:
		if is_instance_valid(old_man):
			Kir.isle(old_man))
	Props.interactable(old_man, "oldman", Vector3(1.4, 1.6, 1.4), Vector3(0, 0.8, 0))
	# Papaz bağırırken alev görünür, oyuncu serbesttir; sokaktakiler de boş durmaz
	hud.say_chain([["SPK_PRIEST", "D39O_PR_FIRE"], ["SPK_TOLGA", "D39O_T_FIRE"]])
	_yuru(priest, Vector3(0.7, 0.0, fh.z - 4.6), 2.4, Vector3(fh.x, 0.0, fh.z))
	_yuru(sailors[0], _ip_yeri(), 3.4, Vector3(fh.x, 0.0, city.lower_window.z))
	_kovaci(sailors[1], 0)
	_kovaci(townsfolk[3], 1)
	_merdiven_getir(townsfolk[2])
	player.frozen = false
	roof_left = ROOF_TIME
	var smoke_in := false
	var ip_ist := ""
	var lower_prog := 0.0
	var bal := 0.0
	var asili := 0.0          # 0..1: adam odadan pencerenin dışına, ipin ucuna alındı
	var asili_bas := Vector3.ZERO
	var late := GameState.autotest_variant == "late"
	var e := _env()
	var fog0 := e.fog_density if e else 0.0
	var fogc := e.fog_light_color if e else Color.BLACK
	var amb0 := e.ambient_light_energy if e else 0.0
	var ambc := e.ambient_light_color if e else Color.BLACK
	while roof_left > 0.0 and not _lowered:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		roof_left -= dt
		var p := player.global_position
		var inside := p.y > Petrion.ROOM_Y - 0.3 and p.y < Petrion.ROOM_Y + 2.4 and absf(p.x) > Petrion.HALF + 0.2 and absf(p.z - fh.z) < 3.8
		if inside != smoke_in:
			smoke_in = inside
			if e and not inside:
				create_tween().set_parallel().tween_property(e, "fog_density", fog0, 0.6)
				e.fog_light_color = fogc
				e.ambient_light_energy = amb0
				e.ambient_light_color = ambc
			city.oda_isigi(inside)
			if inside:
				hud.bark("SPK_TOLGA", "D39O_T_SMOKE", 3.0)
		if inside:
			var stoop := Input.is_action_pressed("dive") or GameState.autotest
			player.eye_height = lerpf(player.eye_height, 0.9 if stoop else Player.EYE, dt * 8.0)
			if e:      # duman tavanda toplanır: ayakta göz gözü görmez, eğilince önü açılır
				e.fog_density = lerpf(e.fog_density, 0.03 if stoop else 0.08, minf(1.0, dt * 5.0))      # asıl duman: Petrion._duman_ortusu
				e.fog_light_color = e.fog_light_color.lerp(Color("2a2422"), minf(1.0, dt * 5.0))
				e.ambient_light_energy = lerpf(e.ambient_light_energy, 0.42, minf(1.0, dt * 5.0))
				e.ambient_light_color = e.ambient_light_color.lerp(Color("5a6a98"), minf(1.0, dt * 5.0))
			# Duman aynı hızla can götürür; ama player.hurt her karede çağrılınca kızıl hasar perdesi hiç sönmüyor, bütün oda
			# kırmızı-pembe görünüyordu. Can elle düşer, kenardaki kızıl perde yalnız öksürükle, kısa gelir
			player.hp = maxf(0.0, player.hp - (1.0 if stoop else 2.0) * dt * (0.5 if late else 1.0))
			player._hurt_t = 0.0
			player._show_hp()
			if player.hp <= 0.0:      # dumanda bayıldı: ikisini çatı inmeden yeniçeri çıkarır (can sıfırken 25 sn gezilebiliyordu)
				roof_left = 0.0
			if not _man_follow and is_instance_valid(old_man) and not old_man.rig.poz_ek.is_empty():
				var o2 := fmod(roof_left, 2.0)      # öksürük: 2 sn'de bir, gövdesi üç kez sarsılır
				old_man.rig.poz_ek[0] = float(YIGIK[0]) + 0.15 * absf(sin(o2 * 8.0)) * smoothstep(1.1, 1.9, o2)
			if fmod(roof_left, 2.0) < dt:
				Audio.sfx("cough", -10.0, 0.8)
				Fx.edge(Color("8a1c10"), 0.5, 0.6)
		else:
			player.eye_height = lerpf(player.eye_height, Player.EYE, dt * 8.0)
		hud.set_objective((tr("UI_OBJ39O_FIRE") % ceili(roof_left)) if not inside else (tr("UI_OBJ39O_SMOKE") if not _man_follow else tr("UI_OBJ39O_LOWER")),
			city.bay_top + Vector3(0, 1.2, 0) if not inside else (old_man.global_position + Vector3(0, 1.0, 0) if not _man_follow else city.lower_window + Vector3(0, 1.0, 0)))
		# Düşen kiremitler (evin önündeyken)
		if not inside and absf(p.z - fh.z) < 6.0 and absf(p.x - fh.x) < 4.0:
			_tile_t -= dt
			if _tile_t <= 0.0:
				_tile_t = randf_range(3.0, 4.5)
				_drop_tile(p)
		# Adam kolundan tutulunca yanında yürür; pencerede iple indirilir (E basılı, ibre ortada). İpe alındıktan sonra E
		# bırakılırsa adam asılı bekler (odaya geri süzülüp yeniden aşağı atlıyordu)
		if _man_follow:
			old_man.rig.poz_ek = []
			old_man.set_activity("")
			var pencerede := player.global_position.distance_to(city.lower_window) < 2.7
			if _holder == null:
				var to := player.global_position + (player.global_position - old_man.global_position).normalized() * -0.9
				old_man.global_position = old_man.global_position.move_toward(Vector3(to.x, Petrion.ROOM_Y, to.z), dt * 1.6)
			var hazir := pencerede and (_holder != null or old_man.global_position.distance_to(city.lower_window) < 3.7)
			var hold := hazir and (Input.is_action_pressed("interact") or GameState.autotest)
			var ist := "UI_PROMPT39O_ROPE" if hazir and not hold else ""
			if ist != ip_ist:
				ip_ist = ist
				hud.set_prompt(tr(ist) if ist != "" else "")
			balance.visible = hazir
			player.pinned = hold      # A/D ibreyi sürer, Tolga'yı pencereden uzaklaştırmaz
			if hold:
				if _holder == null:
					asili_bas = old_man.global_position
					_start_rope()
				var input := Input.get_axis("move_left", "move_right")
				if GameState.autotest:
					input = -signf(bal) * 0.9 if absf(bal) > 0.1 else 0.0
				# İbre kendi salınır, kaçtıkça hızlanır: düzeltilmezse 4-5 sn'de kayar
				bal += (sin(roof_left * 2.1) * 0.5 + bal * 0.4 + input * 1.4) * dt
				balance.value = bal
				if absf(bal) >= 1.0:
					bal = 0.0
					roof_left -= 3.0
					Fx.trauma(0.3)
					Audio.sfx("wood_creak", -2.0, 0.8)
				if asili < 1.0:
					asili = minf(1.0, asili + dt / 1.1)
				else:
					lower_prog += dt / 6.0
			if _holder != null:
				var down := city.lower_window + Vector3(signf(city.lower_window.x) * -0.6, -minf(lower_prog, 1.0) * Petrion.ROOM_Y, bal * 0.12)
				old_man.global_position = asili_bas.lerp(down, smoothstep(0.0, 1.0, asili)) if asili < 1.0 else down
			if lower_prog >= 1.0:
				_lowered = true
		if _holder != null and is_instance_valid(old_man):
			# İp gövdelerin içinden geçiyordu: adamın sırtında bağlı, tutanın iki elinin arasında biter
			var ic := signf(city.lower_window.x)
			_rope_between(_rope_top, city.lower_window + Vector3(0, 0.1, 0), old_man.global_position + Vector3(ic * 0.2, 1.42, 0))
			_rope_between(_rope_low, old_man.global_position + Vector3(-ic * 0.2, 1.2, 0), _holder.global_position + Vector3(ic * 0.42, 1.12, 0))
		# Bot
		if GameState.autotest:
			if not inside and not _man_follow:
				player.global_position = city.bay_top + Vector3(0, 0.05, 0)
				await get_tree().create_timer(0.3, false).timeout
				player.global_position = city.fire_room + Vector3(0, 0.05, 0)
			elif not _man_follow:
				player.global_position = old_man.global_position + Vector3(0.8, 0.05, 0.8)
				player.face(old_man.global_position + Vector3(0, 0.6, 0))
				await get_tree().create_timer(0.6 if not late else 25.0, false).timeout
				_on_interact("oldman")
			else:
				var wgoal := city.lower_window + Vector3(signf(city.lower_window.x) * 1.0, 0.05, 0)       # pencerenin iç tarafı
				player.global_position = player.global_position.move_toward(wgoal, dt * 3.0)
				player.face(city.lower_window + Vector3(-signf(city.lower_window.x) * 2.0, 0.2, 0))
	balance.visible = false
	player.pinned = false
	hud.set_prompt("")
	if e and roof_left <= 0.0:
		_oda_ortami(e, fog0, fogc, amb0, ambc)
	hud.set_objective("")
	player.frozen = true
	if not _lowered:
		roof_fell = true
		Audio.sfx("land_thud", 0.0, 0.5)
		Fx.trauma(0.8)
		# Yeniçeri sokaktan kapıya koşar, kapının önünde seslenir (replik onsuz gelmesin)
		var jan_roof := Soldier.new(Color("b3262d"), "stand", "bork")
		jan_roof.set_meta("spk", "SPK_JANISSARY")
		add_child(jan_roof)
		jan_roof.global_position = Vector3(fh.x + 3.6, 0.0, fh.z)
		jan_roof.face_toward(Vector3(fh.x, 0.0, fh.z))
		var jtw := jan_roof.create_tween()
		jtw.tween_property(jan_roof, "global_position", Vector3(fh.x + 1.0, 0.0, fh.z), 0.9)
		await jtw.finished
		await hud.say("SPK_JANISSARY", "D39O_J_ROOF")
		await hud.fade_to(1.0, 0.5)
		jan_roof.queue_free()
		city.oda_isigi(false)
		player.eye_height = Player.EYE
		if _holder != null:
			_holder.set_activity("")
		old_man.rig.poz_ek = []
		old_man.set_activity("sit_ground")
		old_man.global_position = Vector3(-1.5, 0.0, fh.z - 3.4)
		player.global_position = Vector3(0.9, 0.05, fh.z - 2.6)
		_ip_topla()
		player.face(old_man.global_position + Vector3(0, 1.0, 0))
		await hud.fade_to(0.0, 0.5)
	else:
		# İpi tutan tayfa sokaktan seslenir; Tolga da aynı ipten iner (karartıp sokağa koyuyordu)
		hud.bark("SPK_SAILOR", "D39O_SA_ROPE", 2.5)
		_yuru(old_man, Vector3(-1.6, 0.0, fh.z - 3.6), 1.1, Vector3(1.0, 0.0, fh.z - 3.6))
		player.face(Vector3(0.0, 1.0, city.lower_window.z))
		await get_tree().create_timer(1.4, false).timeout
		await _ipten_in()
		if e:
			_oda_ortami(e, fog0, fogc, amb0, ambc)
		city.oda_isigi(false)
		player.eye_height = Player.EYE
		_holder.set_activity("")
		_ip_topla()
	old_man.set_activity("sit_ground")
	# Papaz yangın yerine, Tolga'nın yanına gelir
	phase = "talk"
	priest.set_meta("yuru_no", int(priest.get_meta("yuru_no", 0)) + 1)
	await Stage.approach(priest, player.global_position, 2.0, 2.4)
	priest.face_toward(player.global_position)
	player.face(priest.global_position + Vector3(0, 1.5, 0))
	player.frozen = false
	await _zincir([["SPK_PRIEST", "D39O_PR_03"]])


func _ip_topla() -> void:
	for n in [_rope_top, _rope_low]:
		if is_instance_valid(n):
			n.queue_free()
	_rope_top = null
	_rope_low = null


## Dumanlı odadan çıkınca sokağın havası ve ışığı geri gelir
func _oda_ortami(e: Environment, fog0: float, fogc: Color, amb0: float, ambc: Color) -> void:
	create_tween().tween_property(e, "fog_density", fog0, 0.6)
	e.fog_light_color = fogc
	e.ambient_light_energy = amb0
	e.ambient_light_color = ambc


func _drop_tile(at: Vector3) -> void:
	hud.bark("SPK_SAILOR", "D39O_S_TILE", 1.4)
	# Düşeceği yerde yumuşak gölge (kapkara diskti)
	var g := MeshInstance3D.new()
	g.mesh = Nature.detail_mesh("ash")
	var gm := (Nature._soft(false) as StandardMaterial3D).duplicate() as StandardMaterial3D
	gm.albedo_color = Color(0.03, 0.02, 0.02, 0.8)
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	g.material_override = gm
	g.position = Vector3(at.x, 0.035, at.z)
	g.scale = Vector3(1.7, 1.0, 1.7)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	var tile := Kir.kiremit(self)
	tile.position = Vector3(at.x, 7.0, at.z)
	var tw := tile.create_tween()
	tw.tween_property(tile, "position:y", 0.1, 1.0).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(tile, "rotation", Vector3(5.0, 1.0, 3.0), 1.0)
	await tw.finished
	if is_instance_valid(g):
		g.queue_free()
	Vfx.dust(self, Vector3(at.x, 0.1, at.z), 0.4)
	Audio.sfx("pick_tap", -4.0, 0.7)
	if is_instance_valid(tile):
		tile.queue_free()
	if Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() < 0.7 and phase == "fire":
		player.hurt(20.0, at + Vector3(0, 5, 0))


func _env() -> Environment:
	for c in get_children():
		if c is WorldEnvironment:
			return (c as WorldEnvironment).environment
	return null


# ---------------------------------------------------------------- 4. nöbet

var _sat := false


func _watch() -> void:
	# Gece ilerler: yangın söner, ateş yakılır, nöbet kurulur (tek kararma burada; kişiler gözün önünde belirip kayboluyordu)
	player.frozen = true
	await hud.fade_to(1.0, 0.8)
	phase = "watch"
	for f in _alevler:
		if is_instance_valid(f):
			(f as Node3D).queue_free()
	_alevler.clear()
	Vfx.smolder(city, Vector3(Petrion.FIRE_HOUSE.x - 3.0, 6.4, Petrion.FIRE_HOUSE.z), 1.4, false)
	if not door_broke:
		city.kapi_arala()      # nöbet gecesi: kapı bir karış aralık, içeride mumlar (kare çekilirken Nihat onları söylüyor)
	var fire_at := Vector3(-1.2, 0.0, Petrion.CHURCH_Z + 4.5)
	city.lights.append(Night.campfire(self, fire_at, 0.7))
	Kir.alev_yenile(self)
	Props.interactable(self, "watchfire", Vector3(2.4, 1.4, 2.4), fire_at + Vector3(0, 0.6, 0))
	# Yeniçeri ateşin başında yerde oturur, yüzü ateşe (Soldier oturamıyordu: ayakta kalıyordu)
	var jan := Person.new({"coat": Color("b3262d"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "beard": false, "skin": Color("d9a07a")})
	jan.set_meta("gderi_tip", "osm_asker")
	jan.set_meta("spk", "SPK_JANISSARY")
	jan.position = fire_at + Vector3(1.2, 0, -0.6)
	jan.rotation.y = atan2(-1.2, 0.6)
	add_child(jan)
	jan.set_activity("sit_ground")
	if not is_instance_valid(_kapi_nobetci):
		_kapi_nobetci = Soldier.new(Color("b3262d"), "stand", "bork")
		add_child(_kapi_nobetci)
		_kapi_nobetci.equip("spear")
	_kapi_nobetci.set_meta("yuru_no", int(_kapi_nobetci.get_meta("yuru_no", 0)) + 1)
	_kapi_nobetci.global_position = Vector3(-Petrion.HALF + 0.8, 0, Petrion.CHURCH_Z - 1.7)
	_kapi_nobetci.rotation.y = PI * 0.5
	# İpi tutan gemici de ateşin başında (konuşmanın ortasında 7 m öteden ışınlanıyordu); yaşlı adam yanında ısınır
	for k in 2:
		sailors[k].set_meta("yuru_no", int(sailors[k].get_meta("yuru_no", 0)) + 1)
	sailors[0].drop_tools()
	sailors[0].set_activity("sit_ground")
	sailors[0].global_position = fire_at + Vector3(0.5, 0.0, 1.35)
	sailors[0].face_toward(fire_at)
	sailors[1].global_position = fire_at + Vector3(2.6, 0.0, 1.0)
	sailors[1].face_toward(fire_at)
	old_man.set_activity("sit_ground")
	old_man.global_position = fire_at + Vector3(-0.5, 0.0, -1.5)
	old_man.face_toward(fire_at)
	priest.global_position = Vector3(-Petrion.HALF + 0.6, 0, Petrion.CHURCH_Z + 0.4)
	priest.equip("lamp")      # elinde yağ kandili (eskiden yanında havada duran çubuk mumdu)
	player.global_position = fire_at + Vector3(1.6, 0.05, 4.2)
	player.face(fire_at + Vector3(0, 0.7, 0))
	await hud.fade_to(0.0, 0.8)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ39O_SIT"), fire_at + Vector3(0, 1.4, 0))
	var t := 0.0
	while not _sat:      # süre sınırı yok: işaret ateşin başında durur
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		if GameState.autotest and t > 0.5:
			_sat = true
	hud.set_objective("")
	hud.set_prompt("")
	player.frozen = true
	# Ateşin çevresinden boş yere yürür, oturur (3 m sıçrıyordu); otururken çevresine bakabilir
	var yer := fire_at + Vector3(-1.0, 0.05, 0.6)
	if not Stage.fast():
		if player.global_position.x > fire_at.x - 0.4 and player.global_position.z < fire_at.z + 1.6:
			await Stage.walk_player(player, fire_at + Vector3(-0.4, 0.05, 2.4), 0.0, fire_at + Vector3(0, 0.6, 0), 4.0)
		await Stage.walk_player(player, yer, 0.0, jan.global_position + Vector3(0, 0.8, 0), 4.0)
		var ot := create_tween().set_trans(Tween.TRANS_SINE)
		ot.tween_property(player, "eye_height", 0.95, 0.6)
		await ot.finished
	player.global_position = yer
	player.eye_height = 0.95
	player.face(jan.global_position + Vector3(0, 0.8, 0))
	player.pinned = true
	player.frozen = false
	await _zincir([["SPK_JANISSARY", "D39O_J_01"], ["SPK_SAILOR", "D39O_SA_03"]])
	player.frozen = true
	var pick := await hud.choose(["UI_C39O_KNOW", "UI_C39O_WALL", "UI_C39O_WRITE"], 0.0, 2)
	emperor_answer = ["know", "wall", "write"][clampi(pick, 0, 2)]
	GameState.flags["emperor_answer"] = emperor_answer
	player.frozen = false
	await _zincir([["SPK_JANISSARY", {"know": "D39O_J_KNOW", "wall": "D39O_J_WALL", "write": "D39O_J_WRITE"}[emperor_answer]], ["SPK_NIHAT", "D39O_N_EMP"]])
	player.pinned = false
	player.eye_height = Player.EYE
	# Tespit: kilisenin kapısında nöbet
	var target := Node3D.new()
	add_child(target)
	target.global_position = Vector3(-Petrion.HALF, 1.8, Petrion.CHURCH_Z)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ39O_PHOTO"), target.global_position + Vector3(0, 1.0, 0))
	hud.bark("SPK_NIHAT", "D39O_N_PHOTO", 4.0)
	cam = TespitCam.new(player, hud, target, "siege39o")
	hud.add_child(cam)
	cam.max_dist = 30.0
	cam.cone_deg = 14.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	t = 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # nöbetçiler yerinde: iş kendiliğinden kapanmaz
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		if GameState.autotest:
			player.face(target.global_position)
	cam.stop()
	hud.set_objective("")
	# Son sözler nöbet ateşinin çevresinde gezerken
	await _zincir(([["SPK_NIHAT", "D39O_N_PHOTO_OK"]] if not _photo.is_empty() else []) + [["SPK_CAVUS", "D39O_C_END"], ["SPK_TOLGA", "D39O_T_END"],
		["SPK_NIHAT", "D39O_N_END"]])
	player.frozen = true
	var ok := flags_done >= 5 and not door_broke and not roof_fell
	_outcome = "39O.1" if ok else "39O.2"
	# Dosya notu olanı yazar: beş kapı da yeter; eksik kalan her neyse o söylenir
	var nt := "SIEGE_NOTE_39O_1" if flags_done == 6 else "SIEGE_NOTE_39O_1B"
	if not ok:
		nt = "SIEGE_NOTE_39O_2K" if door_broke else ("SIEGE_NOTE_39O_2C" if roof_fell else "SIEGE_NOTE_39O_2B")
	Siege.record(39, _photo, nt)


func _process(delta: float) -> void:
	_t += delta


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	player.disable_climb()
	GameState.set_outcome(39, _outcome)
	await Siege.show_page(hud, 39)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(39)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW39O_TITLE")
	c.nodes = [
		{"id": "gate", "key": "FLOW39O_GATE", "pos": Vector2(0.5, 0.1)},
		{"id": "flags", "key": "FLOW39O_FLAGS", "pos": Vector2(0.5, 0.22)},
		{"id": "door", "key": "FLOW39O_DOOR", "pos": Vector2(0.5, 0.34)},
		{"id": "fire", "key": "FLOW39O_FIRE", "pos": Vector2(0.5, 0.46)},
		{"id": "watch", "key": "FLOW39O_WATCH", "pos": Vector2(0.5, 0.58)},
		{"id": "39O.1", "key": "FLOW_39O_1B", "pos": Vector2(0.3, 0.72), "outcome": true},
		{"id": "39O.2", "key": "FLOW_39O_2B", "pos": Vector2(0.7, 0.72), "outcome": true},
	]
	c.edges = [["gate", "flags"], ["flags", "door"], ["door", "fire"], ["fire", "watch"], ["watch", "39O.1"], ["watch", "39O.2"]]
	for k in ["gate", "flags", "door", "fire", "watch"]:
		c.taken[k] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		Grade.finish("39o"),
		tr("UI_CH39O_STATS") % [flags_done, 6, int(door_hp), int(maxf(roof_left, 0.0)), Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "39O.1", "late": "39O.2", "tezkire": "39O.1", "pass": "39O.1", "sailor_ok": "39O.1"}.get(v, "39O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("39", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and emperor_answer == "write"
	if v in ["", "tezkire", "pass", "sailor_ok"]:
		ok = ok and flags_done == 6 and wrong_doors == 0 and not door_broke and _lowered and cam.done
	# Sultan'ın tezkiresi üçüncü kez gösterilir; Misafir İzni'ni gören komşu çavuşu kendisi getirir
	if v == "tezkire" and tez_used != 3:
		ok = false
	if v == "pass" and not (_cavus_called and not _cavus_follow):
		ok = false
	# 38o'nun izi: çekilen tayfa baltasını indirir (tek balta), çekilmeyen ikisiyle vurur; sonuç ne olursa olsun
	if v == "sailor_ok" and not (_door_rate < DOOR_RATE and _axes.size() == 1):
		ok = false
	if v == "sailor_bad":
		ok = _outcome != "" and not page.is_empty() and _door_rate == DOOR_RATE and _axes.size() == 2
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s sancak=%d/%d kayıp=%d kapı=%.0f kırıldı=%s indi=%s çatı=%.0f foto=%s)" % [expected, _outcome,
			not page.is_empty(), flags_done, 6, flags_lost, door_hp, door_broke, _lowered, roof_left, cam != null and cam.done])
	print("AUTOTEST %s chapter=39o variant=%s outcome=%s flags=%d/6 lost=%d wrong=%d door=%.0f broke=%s tez=%d struggle=%d lowered=%s roof=%.0f answer=%s called=%s axes=%d" % [
		"PASS" if ok else "FAIL", v, _outcome, flags_done, flags_lost, wrong_doors, door_hp, door_broke, tez_used, struggles_won, _lowered, roof_left, emperor_answer,
		_cavus_called, _axes.size()])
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
	player.show_remote(false)
	player.global_position = Vector3(0.6, 0.05, -6.0)
	player.face(Vector3(0.0, 1.6, -30.0))
	_plant_flag(Petrion.LISTED[0], Color("b3262d"))
	await get_tree().create_timer(0.8, false).timeout
	await _shot_png("c39o_01_street.png")
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = Vector3(3.4, 1.7, Petrion.FIRE_HOUSE.z + 6.5)
	cv.look_at(Vector3(-Petrion.HALF - 1.0, 4.6, Petrion.FIRE_HOUSE.z - 2.0), Vector3.UP)
	cv.fov = 62.0
	cv.make_current()
	var fh := Petrion.FIRE_HOUSE
	for k in 3:
		Vfx.fire(city, Vector3(fh.x - 3.0, 6.6, fh.z - 2.4 + k * 2.4), 1.2)
	Vfx.fire(city, Vector3(fh.x + 0.4, 0.2, fh.z), 0.8)
	var man := Person.new({"coat": Color("6a5a48"), "pants": Color("3a3028"), "beard": true, "hair": Color("e0e0d8")})
	man.set_meta("gderi_tip", "biz_erkek")      # G25b: kadro modeli tipi
	add_child(man)
	man.global_position = city.lower_window + Vector3(0.6, -1.4, 0)
	var rope := Props.cyl(self, 0.02, 1.6, city.lower_window + Vector3(0.5, 0.6, 0), Color("b89a6a"), Vector3.ZERO, 4)
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	await get_tree().create_timer(1.2, false).timeout
	await _shot_png("c39o_cover.png")
	get_tree().quit()
