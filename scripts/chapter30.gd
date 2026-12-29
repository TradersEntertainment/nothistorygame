extends Node3D
## Bölüm 30 (Bizans tarafı) — Blakherna (Tolga · 12 Mayıs 1453, gece yarısı, saray önündeki surun yürüyüş yolu).
##
## Osmanlılar saray önündeki tek sura gece hücumu yapar. Tolga sur yolundadır:
##   1. ovadan merdiven taşıyanlara tüfek (GunRange runners): vurulan merdiven sura varmaz
##   2. sura dayanan merdivenleri it (merdivenin başında E basılı); tırmanan tepeye varırsa sur yoluna çıkar
##   3. sur yoluna çıkanlarla kılıç (StoryDuel; en az bir kişi, kuleden)
##   4. İmparator atını bırakıp sur yoluna çıkar, meşalelerin arasında. Tespit karesi.
##   30.1 Sur yolu tutuldu (en çok bir kişi çıktı, dövüş kazanıldı) · 30.2 Sur yoluna çıkıldı, güçlükle atıldılar
##   Dallanma v3: Haliç'teki topçu (18b) burada tanınır. Gülleleri köprüye isabet ettiyse (18B.1) savunucu beş atış
##   verir, suya düştüyse (18B.2) üç.
##   --autotest[=lose|bridge_ok|bridge_bad]   (varsayılan: 30.1; bridge_ok: 18B.1, bridge_bad: 18B.2)

const LADDERS := [-12.0, -4.0, 6.0, 14.0]
const CLIMB_TIME := 11.0
const CLIMB := preload("res://scripts/npc/climb_anim.gd")
const PUSH_NEED := 0.8
const TILT := 16.0
const WALK := Blachernae.WALK_Y
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const RAMPA_DIP := Vector3(-18.9, 0.05, Blachernae.WALL_Z0 - 9.55)      # sura çıkan taş merdivenin ayağı, 1,6 m önü (ilk basamağın içinde başlıyordu)
const Uzak := preload("res://scripts/npc/uzak_hedef.gd")
const MesaleYak := preload("res://scripts/npc/mesale_yak.gd")
const HucumAni := preload("res://scripts/level/hucum_ani.gd")
const MAZGAL := Vector3(1.0, WALK, Blachernae.WALL_Z1 - 1.0)

var walls: Blachernae
var player: Player
var hud: Hud
var cam: TespitCam
var emperor: Person
var phase := "intro"
var _outcome := ""
var hucum: Node3D
## Mazgalın önünden inen üç dalga: merdiven bölüklerinin arasındaki boşluklardan, onların izine koşut (önü bomboştu, hücum ovanın iki ucundaydı).
## Siperler sur dibinde merdiven ayaklarının arasına dikilir; oradaki üç örme çitin (z 16-17,6) ardı ve yanan yığının yeri boş kalır
const HUCUM_YOL := [[-3.2, -2.1, -1.0], [5.8, 6.9, 8.0], [14.8, 15.9, 17.0]]
const HUCUM_SAF := [[41.0, [Vector2(-7.7, 9.6), Vector2(3.6, 10.6), Vector2(10.3, 9.0), Vector2(-7.9, 13.0), Vector2(2.8, 14.0), Vector2(9.6, 13.6)]],
	[47.0, [Vector2(-7.6, 20.0), Vector2(2.2, 21.2), Vector2(10.4, 20.2), Vector2(-7.9, 24.0), Vector2(1.5, 24.8), Vector2(10.2, 24.2)]],
	[53.0, [Vector2(-7.7, 28.0), Vector2(1.2, 28.6), Vector2(10.4, 28.2), Vector2(-7.4, 32.0), Vector2(1.7, 32.4), Vector2(10.6, 32.2)]]]
var gun_shots := 0
var gun_hits := 0
var _rifle_shots := 4         # 18b'nin izi: köprüyü vuran topçuya beş, gülleleri suya düşene üç
var _gun_giver: Soldier
var pushed := 0
var boarders := 0
var _duel_won := true
var _ladders: Array = []          # {"node": Ladder, "climber": Soldier, "t": float, "x": float, "state": "up"|"gone"}
var _focus := ""
var _hold := 0.0
var _photo := ""
var _t := 0.0


func _ready() -> void:
	GameState.snapshot(30)
	if GameState.autotest and GameState.autotest_variant.begins_with("bridge_"):
		GameState.chapter_outcomes[18] = "18B.1" if GameState.autotest_variant == "bridge_ok" else "18B.2"
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	walls = Blachernae.new()
	walls.bolum = "30"
	# Yeni sette (TAŞIMA-9) merdivenlerin tepesi dişe değil korkuluğa yaslanır: o x'lerde diş kurulmaz (görünüş)
	walls.dissiz = LADDERS
	add_child(walls)
	walls.build_guards([])
	preload("res://scripts/level/savas_alani.gd").hucum.call_deferred(self, 0.0, Rect2(-40.0, 9.0, 80.0, 44.0), 30)      # surdan görünen çiğnenmiş ova
	preload("res://scripts/level/savas_alani.gd").yuruyus_izi.call_deferred(self, WALK, -18.6, 18.6, Blachernae.WALL_Z0, Blachernae.WALL_Z1 - 0.6, LADDERS)
	preload("res://scripts/level/savas_alani.gd").sur_yolu.call_deferred(self, WALK, Blachernae.WALL_Z0, Blachernae.WALL_Z1 - 0.6, 0.0)
	preload("res://scripts/level/savas_alani.gd").sur_dibi.call_deferred(self, 0.0, Blachernae.WALL_Z1, -19.0, 19.0, LADDERS)
	walls.night_assault(LADDERS + [6.0, -6.0], false)
	# Ova saf saf bekler; Tolga mazgala varınca boru çalar, dalgalar marşın vuruşlarında kopar (kimse bakmazken koşuyorlardı)
	for r: Array in HUCUM_SAF:
		walls._ordu.yakin_dalga({"yol": HUCUM_YOL, "z": r[0], "adet": 6, "dip": r[1], "egik": true})
	hucum = HucumAni.kur(self, {"ordu": walls._ordu, "saflar": [walls], "oyuncu": player, "zemin": Blachernae.zemin_y, "muzik": "walls_night", "dalga": [2, 2, 3],
		"ok": Vector3(1.0, WALK, Blachernae.WALL_Z1 - 0.8), "ok_en": 18.0,
		"ses_yer": Vector3(0, Blachernae.zemin_y(0.0, 34.0), 34.0), "sarsinti": 0.35})
	hucum.bekle()
	# Surdan ovaya inen savunucu: azaplar üstüne yürür, dövüşür; yenilirse adamları onu surdaki son yerine çeker
	preload("res://scripts/combat/sur_nobeti.gd").tak(self, player, hud, {"taraf": "O", "gorev": walls.gorev,
		"icerde": func(p: Vector3) -> bool: return p.z > Blachernae.WALL_Z1 + 0.8 and p.y < Blachernae.WALK_Y - 4.0,
		"musait": func() -> bool: return phase in ["gun", "ladders"]})
	emperor = Person.new({"coat": Color("5a2a6a"), "pants": Color("3a1a4a"), "hat": "stemma", "face": "emperor", "beard": true,
		"mustache": true, "hair": Color("6a6a6a"), "robe": Color("5a2a6a")})
	emperor.set_meta("spk", "SPK_EMPEROR")
	emperor.position = Vector3(-6.0, WALK, Blachernae.WALL_Z0 + 1.2)
	add_child(emperor)
	preload("res://scripts/npc/imparator_takim.gd").tak(emperor)      # 30o'daki aynı adam: meşale ve belde kılıç
	emperor.visible = false
	emperor.look_target = player
	# Sur yolundaki savunucular (yüz ve meşale)
	for k in 5:
		var d := Soldier.new([Color("7a2a24"), Color("5a6a7a"), Color("6a5a3a"), Color("8a8e96"), Color("5a2a6a")][k], "stand", "helm")
		d.set_meta("no_talk", true)
		d.set_meta("spk", "SPK_DEFENDER")       # kartta en yakın savunucu
		# Oyuncunun (x 1) ve merdivenlerin (x −12, −4, 6, 14) önünde durmasınlar
		# Üçü birden taş ve mızrakla oyuncunun surunda (ikisi kulelerin ötesinde, menzilin dışında dikiliyordu)
		var dx: float = [-14.2, -8.0, 10.0, 3.9, 28.0][k]        # kulelerin (x ±20, ±40) içinde değil
		d.position = Vector3(dx, WALK, Blachernae.WALL_Z1 - 1.2)
		d.rotation.y = 0.0
		add_child(d)
		d.equip(["spear", "sword_shield", "spear", "sword_shield", "spear"][k])
		if k == 2:
			_gun_giver = d                  # tüfeği bu savunucu uzatır (elde kendiliğinden beliriyordu)
		_savunucular.append(d)
	player.focus_changed.connect(_on_focus)
	_okcular_kur()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.autotest and GameState.autotest_variant in ["kare", "yuru"]:
		_tasima9()
	elif GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


# ================================================================ akış

var _ladder_n := 2
var _savunucular: Array = []      # sur yolundaki beş savunucu
var _okcular: Array = []          # ovadaki üç okçu
var _nisan: Array = []            # ovadaki okçular ve surdan taş atan savunucular (Nisanci)
var _merdivenciler: Array = []    # merdiven taşıyan bölükler: surdan atılan taşların hedefi


## Tehdit görünen kişilerden gelir: ovada merdivenlerin arasında üç okçu sur yoluna ok atar (oyuncu dişin ardındaysa
## vuramaz), sur yolundaki iki kılıçlı savunucu merdiven taşıyanların başına taş yuvarlar, ötekiler oktan sakınır
func _okcular_kur() -> void:
	if GameState.autotest_variant in ["kare", "yuru"]:
		return
	for d: Soldier in _savunucular:
		DostTepki.tak(d, player, {})
	for i in 3:
		var x: float = [-8.0, 1.6, 10.2][i]
		var z: float = Blachernae.WALL_Z1 + float([15.5, 17.0, 14.5][i])
		var o := Soldier.new([Color("2e4a7a"), Color("7a2a24"), Color("6a4a2a")][i], "stand", "bork")
		o.set_meta("no_talk", true)
		o.set_meta("no_rally", true)
		o.position = Vector3(x, Blachernae.zemin_y(x, z), z)
		o.rotation.y = PI
		add_child(o)
		o.equip("bow")
		_okcular.append(o)
		_nisan.append(Nisanci.tak(o, player, {"silah": "yay", "dost": _savunucular, "pay": 0.0, "hasar": 5.0, "bekle": Vector2(2.6, 4.8),
			"menzil": 44.0, "yurur": false, "alev": 0.35}))
	for k: int in [1, 3]:
		_nisan.append(Nisanci.tak(_savunucular[k], player, {"silah": "tas", "dost": _merdivenciler, "pay": 0.0, "bekle": Vector2(2.0, 3.6), "yurur": false}))


func _nisan_dur() -> void:
	for n in _nisan:
		if is_instance_valid(n):
			(n as Node).call("dur")
	_nisan.clear()


func _run() -> void:
	hud.set_fade(1.0)
	_ova_kur()
	_sonuk = Node3D.new()
	add_child(_sonuk)
	_sonuk.position = SONUK_YER
	Night.torch(_sonuk, Vector3.ZERO, 2.0)
	Night.mesaleler(_sonuk, false)      # sönük: sondaki nöbette oyuncu yakar
	await hud.card([[tr("UI_CH30_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH30_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	Audio.ambience("amb_wall_night")
	Audio.intensity(2, "walls_night")
	# Şehir tarafından, taş merdivenin ayağından başlar: sura çıkarken Nihat anlatır, savunucu yukarıdan "Mazgala geç!"
	# der (otuz saniye mazgalın önünde kıpırdamadan dinleniyordu)
	player.global_position = RAMPA_DIP
	player.face(Vector3(-6.0, WALK + 1.0, Blachernae.WALL_Z0))
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ30_MAZGAL"), MAZGAL + Vector3(0, 1.2, 0))
	if GameState.autotest:
		player.global_position = MAZGAL + Vector3(0, 0.05, 0)
	# Tek zincir: oyuncu mazgala varınca hedef biter; tüfekçi söz sürerken yanına yürür. Tüfek sözü mazgala varılmadan
	# söylenmez (hedef yerine getirilmişken ekranda duruyor, on altı saniye boş bekleniyordu)
	var varis := [false, false, false]      # mazgalda, açılış sözleri bitti, tüfek uzatılıyor
	var satir: Array = [["SPK_NIHAT", "D30_N_01"], ["SPK_DEFENDER", "D30_D_01", _tufekci_gel],
		["SPK_TOLGA", "D30_T_01", func() -> void: varis[1] = true]]
	satir.append_array(_tufek_sozu())
	(satir.back() as Array).append(func() -> void: varis[2] = true)
	hud.soz_akisi(satir, {"bekle": func() -> bool: return varis[1] and not varis[0]})
	# Mazgaldan ayrılana hedef geri gelir, tüfek sözü bekler: tüfek rampada ya da sokakta ele geçiyor, tüfekçi havada
	# kayarak geliyor, atış süresi ovayı görmeyen yerde işliyordu
	while not varis[2]:
		var burada: bool = player.global_position.y > WALK - 0.5 \
				and Vector2(player.global_position.x - MAZGAL.x, player.global_position.z - MAZGAL.z).length() < (3.5 if varis[0] else 2.2)
		if burada != varis[0]:
			varis[0] = burada
			if burada:
				hud.set_objective("")
				hucum.basla()
			else:
				hud.set_objective(tr("UI_OBJ30_MAZGAL"), MAZGAL + Vector3(0, 1.2, 0))
		await get_tree().process_frame
	hud.set_objective("")
	await _gun()
	await _ladders_phase()
	await _fight()
	await _emperor()
	await _end_chapter()


var _bolukler: Array = []       # dört merdiven bölüğü (LADDERS sırasıyla); öndeki adamları tüfeğin hedefi
var _yuru := false              # atış bitti, söz sürüyor: vurulmayan bölükler yürümeyi sürdürür
const KOSU_HIZ := 2.4


## Dört bölük baştan ovada, omuzlarında gerçek merdivenleriyle bekler. Tüfeğin hedefi, sura gelen, düşen ve kaçan hep aynı
## adamlardır (tüfekle vurulan küçük merdivenin yerine başka bir dev merdiven yoktan geliyordu)
func _ova_kur() -> void:
	for i in 4:
		var x: float = LADDERS[i]
		var l := _boluk_kur(x)
		(l["node"] as Node3D).visible = true
		for c: Soldier in l["team"]:
			c.visible = true
			c.set_meta("shoulder_load", true)
			c.rig.activity = "carry"
		var yol: Array = [Vector3(x + 6.0, 0, 46.0), Vector3(x + 2.0, 0, 26.0), Vector3(x + 0.32, 0, Blachernae.WALL_Z1 + 4.6)]
		var bas: Soldier = l["climber"]
		bas.set_meta("path", yol)
		bas.set_meta("t", -1.6 * i)
		l["stage"] = "kosu"
		l["yon"] = ((yol[1] as Vector3) - (yol[0] as Vector3)).normalized()
		_omuzda(l, yol[0], l["yon"])
		_bolukler.append(l)


## Merdiven bölüğün sol omzunda, yan yatık (30o'daki taşıma): dibi önde, üç adam arkasında dizili. kok: öndekinin yeri.
## Taşıma duruşunda yükü kavrayan el soldur (GDeri._ortak_yuk): sağ omuzdayken elleri merdivenin ters yanında boştaydı
func _omuzda(l: Dictionary, kok: Vector3, f: Vector3) -> void:
	var sag := f.cross(Vector3.UP)
	var y := Blachernae.zemin_y(kok.x, kok.z)
	var cer := Basis(Vector3.UP, -f, Vector3.UP.cross(-f))
	(l["node"] as Node3D).global_transform = Transform3D(cer * Basis(Vector3.RIGHT, deg_to_rad(TILT)),
		Vector3(kok.x, y + 1.45 + Ladder.WIDTH * 0.5, kok.z) - sag * 0.32 + f)
	var team: Array = l["team"]
	for i in team.size():
		var p := kok - f * (4.4 * i)
		p.y = Blachernae.zemin_y(p.x, p.z)
		(team[i] as Node3D).global_position = p
		(team[i] as Node3D).global_rotation = Vector3(0, atan2(f.x, f.z), 0)


## Her karede: koşan bölüğün merdiveni ve arkadaşları öndekini izler; öndeki vurulunca merdiven yere düşer
func _bolukler_adim(dt: float) -> void:
	for l: Dictionary in _bolukler:
		if l.has("olu") and is_instance_valid(l["olu"]) and not (l["olu"] as Node3D).visible:
			(l["olu"] as Node3D).visible = true      # vurulan düştüğü yerde yatar (iki saniyede yok oluyordu)
		if l["stage"] != "kosu":
			continue
		var bas: Soldier = l["climber"]
		if bas.has_meta("gun_down"):
			_merdiven_dustu(l)
			continue
		var yol: Array = bas.get_meta("path")
		if _yuru:
			var t := float(bas.get_meta("t")) + dt
			bas.set_meta("t", t)
			var p := GunRange.along(yol, maxf(t, 0.0) * KOSU_HIZ)
			bas.global_position = p if p != Vector3.INF else (yol[2] as Vector3)
		var hedef: Vector3 = ((yol[1] as Vector3) - (yol[0] as Vector3)) if bas.global_position.z > 26.0 else ((yol[2] as Vector3) - (yol[1] as Vector3))
		l["yon"] = (l["yon"] as Vector3).slerp(hedef.normalized(), clampf(dt * 2.5, 0.0, 1.0)).normalized()
		_omuzda(l, bas.global_position, l["yon"])


## Öndeki vuruldu: merdiven yere düşer, arkasındaki ikisi yanına çömelir
func _merdiven_dustu(l: Dictionary) -> void:
	l["stage"] = "yerde"
	l["olu"] = l["climber"]
	var bas: Soldier = l["climber"]
	bas.remove_meta("shoulder_load")
	var f: Vector3 = l["yon"]
	var lad: Node3D = l["node"]
	var ilk := lad.global_transform
	var y := Blachernae.zemin_y(ilk.origin.x, ilk.origin.z) + 0.1
	var son := Transform3D(Basis(-f.cross(Vector3.UP), -f, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(TILT)), Vector3(ilk.origin.x, y, ilk.origin.z))
	var tw := create_tween()
	tw.tween_method(func(u: float) -> void: lad.global_transform = ilk.interpolate_with(son, u), 0.0, 1.0, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		Audio.sfx_at("merdiven", lad, -11.5, 0.93)
		Vfx.dust(self, lad.global_position + Vector3(0, 0.2, 0), 0.5)
		if bas.rig:
			bas.rig.activity = "dead")
	for i in range(1, (l["team"] as Array).size()):
		var c: Soldier = l["team"][i]
		c.remove_meta("shoulder_load")
		c.rig.activity = "crouch"


## Tüfeği verecek savunucu, elinde tüfekle, oyuncunun duracağı mazgalın yanına yürür
var _tufek: Node3D
var _tufekci_evi := Vector3.INF

func _tufekci_gel() -> void:
	if not is_instance_valid(_gun_giver):
		return
	_tufekci_evi = _gun_giver.global_position
	_tufek = Handover.tufek_goster(_gun_giver)
	await Stage.walk_on_ground(_gun_giver, MAZGAL + Vector3(1.5, 0, -0.9), _sur_y, 1.9)
	if is_instance_valid(_gun_giver):
		_gun_giver.look_target = player


func _sur_y(_x: float, _z: float) -> float:
	return WALK


## Tüfek verilirken söylenen: Haliç'teki topçu (18b) köprüyü vurduysa beş atış, gülleleri suya düştüyse üç
func _tufek_sozu() -> Array:
	var satir: Array = [["SPK_DEFENDER", "D30_D_GUN"]]
	match Siege.outcome(18):
		"18B.1":
			_rifle_shots = 5
			satir.append(["SPK_DEFENDER", "D30_D_GUNNER_OK"])
		"18B.2":
			_rifle_shots = 3
			satir.append(["SPK_DEFENDER", "D30_D_GUNNER_BAD"])
	return satir


## 1. Ovadan merdiven taşıyanlar koşar; Tolga sur yolundan tüfekle (vurulan bölük merdivenini bırakır)
func _gun() -> void:
	phase = "gun"
	hud.set_objective("")
	if is_instance_valid(_gun_giver):
		_gun_giver.look_target = null
		await Handover.hand_rifle(self, player, _gun_giver, _tufek)
		_gun_giver.look_target = null
		Stage.walk_on_ground(_gun_giver, _tufekci_evi if _tufekci_evi != Vector3.INF else _gun_giver.global_position, _sur_y, 1.9, Vector3(10.0, WALK, 40.0))
	var res: Dictionary = await GunRange.run(self, hud, player, {"hazir": {"men": _bolukler.map(func(l: Dictionary) -> Soldier: return l["climber"]), "crowd": null},
		"kalsin": true, "shots": _rifle_shots, "limit": 26.0 + maxf(0.0, _rifle_shots - 4) * 5.5, "speed": KOSU_HIZ, "objective": tr("UI_OBJ30_GUN") % _rifle_shots,
		"look": Vector3(0, 1.0, 30.0), "ground": Blachernae.zemin_y,
		"son_soz": func(isabet: int) -> void:
			_yuru = true      # Tolga konuşurken vurulmayanlar gelmeyi sürdürür
			await hud.say_chain([["SPK_TOLGA", "D20_T_GUN_GOOD" if isabet >= 2 else "D30_T_GUN_BAD"]])})      # "bu alet" derken tüfek elde
	gun_shots = res["shots"]
	gun_hits = res["hits"]
	player.frozen = false


## 2. Merdivenler: vurulmayan bölüklerin merdivenleri sura dayanır. Başına gidip E basılı tut: merdiven devrilir.
func _ladders_phase() -> void:
	phase = "ladders"
	var n := maxi(2, 4 - gun_hits)
	_ladder_n = n
	# Önce vurulmayan bölükler gelir, sura en yakın olan ilk; en az iki merdiven kalsın diye eksik kalan, düşen merdiveni
	# yerden kaldıran iki kişidir (vurulan taşıyıcının yerine yenisi geliyordu). "Dayadılar!" ilki dayanınca bağırılır
	for n2 in _nisan:
		if is_instance_valid(n2) and (n2 as Node).get("silah") == "yay":
			(n2 as Node).set("pay", 0.3)
	var bagirdi := false
	_yuru = false
	var sirali: Array = _bolukler.filter(func(l: Dictionary) -> bool: return l["stage"] == "kosu")
	sirali.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["climber"] as Node3D).global_position.z < (b["climber"] as Node3D).global_position.z)
	sirali.append_array(_bolukler.filter(func(l: Dictionary) -> bool: return l["stage"] == "yerde"))
	for i in sirali.size():
		if i < n:
			_yola_koy(sirali[i], i * 2.5)
		else:
			for k in range(1, (sirali[i]["team"] as Array).size()):      # merdivenleri yerde kalanlar geri kaçar
				_kac(sirali[i]["team"][k], 3.6 + 0.4 * k)
	player.frozen = false
	_update_objective()
	while _ladders.any(func(l): return l["state"] == "up"):
		await get_tree().process_frame
		if get_tree().paused:           # duraklatmada tırmanış ilerlemez
			continue
		var dt := get_process_delta_time()
		for l: Dictionary in _ladders:
			if l["state"] != "up":
				continue
			if l["stage"] != "climb":
				_carry_step(l, dt)
				if l["stage"] != "climb":
					continue
			if not bagirdi:
				bagirdi = true
				hud.say_chain([["SPK_DEFENDER", "D30_D_LADDERS"]])
			if float(l.get("dur", 0.0)) > 0.0:      # sırığa asılan tırmanan o an çıkamaz
				l["dur"] = float(l["dur"]) - dt
			else:
				l["t"] = float(l["t"]) + dt
			var lad: Ladder = l["node"]
			var k := clampf(float(l["t"]) / CLIMB_TIME, 0.0, 1.0)
			# Basamak basamak (ortak tırmanma animasyonu): gövde merdivene paralel, eller ve ayaklar basamaklarda;
			# zamanlama aynı (CLIMB_TIME), merdivenin ucunu geçmez
			var cs: Soldier = l["climber"]
			var ca: Node = CLIMB.of(cs)
			if ca == null:
				ca = CLIMB.attach(cs, lad, 0.0, "30")
				ca.blend_from(cs.global_position, 0.5)
			ca.follow(lad.height * k * 0.92)
			if k >= 1.0:
				_board(l)
		_update_objective()
		var yakin: Dictionary = {}
		var bas := false
		if GameState.autotest:
			var up: Array = _ladders.filter(func(l): return l["state"] == "up" and l["stage"] == "climb" and float(l["t"]) >= 1.0)
			if GameState.autotest_variant != "lose" and not up.is_empty():
				yakin = up[0]
				player.global_position = Vector3(float(yakin["x"]), WALK + 0.05, Blachernae.WALL_Z1 - 1.0)
				bas = not yakin.get("tuttu", false)
		else:
			for l: Dictionary in _ladders:
				# Yalnız sura dayanmış merdiven itilir (ovada yatay taşınırken boş korkuluktan devriliyordu)
				if l["state"] == "up" and l["stage"] == "climb" and Vector2(player.global_position.x - float(l["x"]), player.global_position.z - (Blachernae.WALL_Z1 - 1.0)).length() < 1.8:
					yakin = l
			bas = Input.is_action_pressed("interact")
		_it(yakin, bas, dt)
	while _pole_tw and _pole_tw.is_running():      # son itişin sırığı da iner, kılıç ondan sonra çekilir
		await get_tree().process_frame
	_pole_show(-1.0)
	hud.set_chase("", 0.0)
	hud.set_prompt("")
	hud.set_objective("")


## Merdiveni itme (başında E basılı). Son merdivende tırmanan tepeye yaklaşmışsa sırığı bir kez tutar: itiş durur, oyuncu
## bırakıp yeniden basar; o sırada tırmanan da çıkamaz (süre değişmez)
func _it(l: Dictionary, bas: bool, dt: float) -> void:
	if not l.is_empty() and l.get("tuttu", false):
		l["dur"] = 0.9
		l["tut_t"] = float(l["tut_t"]) + dt
		_pole_show(0.5 + 0.12 * sin(_t * 19.0))
		hud.set_prompt(tr("UI_PROMPT30_TUTTU"))
		if not bas or float(l["tut_t"]) > 3.5:
			l["tuttu"] = false
			_hold = 0.0
			_pole_show(-1.0)
			hud.set_chase("", 0.0)
		return
	if not l.is_empty() and bas:
		_hold += dt
		_pole_show(_hold / PUSH_NEED)
		hud.set_chase(tr("UI_CH30_PUSH"), _hold / PUSH_NEED, false, false)
		if _hold >= PUSH_NEED * 0.55 and not l.has("tuttu") and float(l["t"]) > CLIMB_TIME * 0.4 \
				and _ladders.filter(func(q): return q["state"] == "up").size() == 1:
			l["tuttu"] = true
			l["tut_t"] = 0.0
			Audio.sfx_at("wood_creak", l["node"], -2.0, 1.1)
			player.shake(0.12)
		elif _hold >= PUSH_NEED:
			_pole_savur()
			_push(l)
	elif _hold > 0.0:
		_hold = 0.0
		_pole_show(-1.0)
		hud.set_chase("", 0.0)
	hud.set_prompt(tr("UI_PROMPT30_PUSH") if not l.is_empty() and l["state"] == "up" else "")


## Merdiveni itmek için çatallı sırık: iki elde, ucu merdivenin başına dayanır; E basılı tutuldukça ileri itilir ve
## titrer (eskiden elde hiçbir şey yokken merdiven kendiliğinden devriliyordu, sağ elde kumanda duruyordu).
## p < 0: sırık bırakılır.
var _pole: Node3D
var _pole_hand_back := false
var _pole_tw: Tween


## İtiş bitince sırık elden yok olmaz: devrilen merdivenin ardından biraz uzanır, sonra iki elle iner
func _pole_savur() -> void:
	if not is_instance_valid(_pole) or not _pole.visible:
		return
	var p0 := _pole.position
	var git := func(p: Vector3) -> void:
		_pole.position = p
		if _pole.has_node("GModel"):
			player.sol_tut(_pole.transform * Vector3(0, 0, -0.32), -_pole.basis.z)
	_pole_tw = create_tween()
	_pole_tw.tween_method(git, p0, p0 + Vector3(0.0, 0.03, -0.2), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pole_tw.tween_interval(0.25)
	_pole_tw.tween_method(git, p0 + Vector3(0.0, 0.03, -0.2), p0 + Vector3(0.05, -0.6, 0.1), 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_pole_tw.tween_callback(func() -> void:
		_pole_tw = null
		_pole_show(-1.0))


func _pole_show(p: float) -> void:
	if _pole_tw and _pole_tw.is_running():
		_pole_tw.kill()      # hemen ikinci merdiven, ya da işin sonu
		_pole_tw = null
	if p < 0.0:
		if is_instance_valid(_pole) and _pole.visible:
			_pole.visible = false
			player.free_hold = Vector3.INF
			if _pole_hand_back:
				player.show_remote(true)
		return
	if not is_instance_valid(_pole):
		_pole = Node3D.new()
		_pole.visible = false          # aşağıdaki "eller sırıkta" dalı ilk itişte de çalışsın (yeni düğüm görünür doğar:
		                               # ilk merdivende kumanda sağ elde kalıyordu)
		_pole.set_meta("transient", true)
		player.camera.add_child(_pole)
		Props.cyl(_pole, 0.035, 2.4, Vector3(0, 0, -1.0), Color("7a5a3a"), Vector3(-90, 0, 0), 6)
		for sx: float in [-0.09, 0.09]:
			Props.cyl(_pole, 0.022, 0.3, Vector3(sx, 0, -2.3), Color("5a5a60"), Vector3(-90, 0, sx * 120.0), 5)
		Props.strip_outlines(_pole)
		EsyaModel.k38_el(_pole, "catal_sirik", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO))      # G38: demir çatallı sırık
	if not _pole.visible:
		_pole.visible = true
		_pole_hand_back = player._hand_shown
		player.show_remote(false)                             # sırık iki elde: sağ eldeki eşya ve el görünmez
		player.free_hold = Vector3(0.08, -0.37, -0.62)        # sol el sırığın üstünde
	var k := clampf(p, 0.0, 1.0)
	_pole.position = Vector3(0.12, -0.42 + k * 0.06, -0.35 - k * 0.3) + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.006 * k
	_pole.rotation_degrees = Vector3(14.0 + k * 4.0, -6.0, 0)
	if _pole.has_node("GModel"):
		player.sol_tut(_pole.transform * Vector3(0, 0, -0.32), -_pole.basis.z)      # yumruk sırığı sarar, itince sırıkla gider


## Fotoğraf ve yürüyüş denetimleri için tek merdiven
func _spawn_ladder(x: float, delay: float) -> void:
	var l := _boluk_kur(x)
	l["t"] = -delay
	_ladders.append(l)


## Bölük bulunduğu yerden sura gelir: delay sn geç dayanır. Merdiveni yerdeyse kalan iki kişi önce onu kaldırır
func _yola_koy(l: Dictionary, delay: float) -> void:
	var bas: Soldier = l["climber"]
	var f: Vector3 = l["yon"]
	l["kalkis"] = bas.global_position
	if l["stage"] == "yerde":
		var lad: Node3D = l["node"]
		l["yerden"] = lad.global_transform
		l["team"] = (l["team"] as Array).slice(1)
		l["climber"] = l["team"][0]
		l["kalkis"] = lad.global_position - f + f.cross(Vector3.UP) * 0.32
	for c: Soldier in l["team"]:
		c.set_meta("shoulder_load", true)
		c.rig.activity = "carry"
	l["state"] = "up"
	l["stage"] = "carry"
	l["st"] = 0.0
	l["yon0"] = f
	l["sure"] = CARRY_T + delay
	_merdivenciler.append_array(l["team"])
	_ladders.append(l)


var _boluk_n := 0


func _boluk_kur(x: float) -> Dictionary:
	var bn := _boluk_n
	_boluk_n += 1
	var lh := WALK + 0.6
	var lad := Ladder.new(lh, TILT, Color("6a4a2c"))
	var bz := Blachernae.WALL_Z1 + lh * sin(deg_to_rad(TILT)) + 0.12
	var base := Vector3(x, Blachernae.zemin_y(x, bz), bz)
	lad.position = base
	add_child(lad)
	_kati(lad, false)      # taşınırken gövdesi yok: tüfeğin önünü kesmesin, koşanı itmesin
	lad.visible = false
	# Merdiveni üç kişilik bölük taşır (yatay, omuz hizasında, dibi önde); biri tırmanır, ikisi dibini tutar
	var team: Array = []
	for k in 3:
		var c := Soldier.new([Color("b3262d"), Color("6a4a3a"), Color("2f5fa8")][(bn + k) % 3], "stand", ["azap", "bork", "azap"][k])
		c.set_meta("no_talk", true)
		c.set_meta("climber", true)
		c.set_meta("no_turn", true)
		c.rotation.y = PI
		add_child(c)
		c.visible = false
		c.set_meta("kaftan", [Color("b3262d"), Color("6a4a3a"), Color("2f5fa8")][(bn + k) % 3])
		team.append(c)
	return {"node": lad, "climber": team[0], "team": team, "t": 0.0, "x": x, "state": "up",
		"stage": "wait", "st": 0.0, "base": base}


const CARRY_T := 5.5       # evre başlayınca ilk merdivenin dibe varması (sn)
const RAISE_T := 1.3       # merdiveni kaldırıp sura dayama
const KALDIR_T := 1.0      # yere düşen merdiveni omuza alma


func _kati(lad: Node3D, ac: bool) -> void:
	for b in lad.find_children("*", "StaticBody3D", true, false):
		if not b.has_meta("katman"):
			b.set_meta("katman", (b as StaticBody3D).collision_layer)
		(b as StaticBody3D).collision_layer = int(b.get_meta("katman")) if ac else 0


## Taşıma ve dayama: merdiven omuzda sura gelir, dipte kalkıp yaslanır; ikisi dibini tutar, biri tırmanır
func _carry_step(l: Dictionary, dt: float) -> void:
	var lad: Ladder = l["node"]
	var team: Array = l["team"]
	var base: Vector3 = l["base"]
	l["st"] = float(l["st"]) + dt
	if l["stage"] == "carry":
		if l.has("yerden"):
			var u := clampf(float(l["st"]) / KALDIR_T, 0.0, 1.0)
			var once: Array = team.map(func(c: Node3D) -> Vector3: return c.global_position)
			_omuzda(l, l["kalkis"], l["yon0"])
			lad.global_transform = (l["yerden"] as Transform3D).interpolate_with(lad.global_transform, u * u * (3.0 - 2.0 * u))
			for i in team.size():
				(team[i] as Node3D).global_position = (once[i] as Vector3).lerp((team[i] as Node3D).global_position, clampf(dt * 5.0, 0.0, 1.0))
			if u >= 1.0:
				l.erase("yerden")
				l["st"] = 0.0
				l["sure"] = float(l["sure"]) - KALDIR_T
			return
		var k := clampf(float(l["st"]) / float(l["sure"]), 0.0, 1.0)
		var son := base + Vector3(0.32, 0, 1.0)
		_omuzda(l, (l["kalkis"] as Vector3).lerp(son, k), (l["yon0"] as Vector3).slerp(Vector3.FORWARD, clampf(k * 3.0, 0.0, 1.0)).normalized())
		if k >= 1.0:
			l["stage"] = "raise"
			l["st"] = 0.0
			l["kal0"] = lad.global_transform
			for i in team.size():
				(team[i] as Node).remove_meta("shoulder_load")
				(team[i] as Soldier).rig.activity = "push" if i > 0 else ""
	elif l["stage"] == "raise":
		var k := clampf(float(l["st"]) / RAISE_T, 0.0, 1.0)
		lad.global_transform = (l["kal0"] as Transform3D).interpolate_with(Transform3D(Basis(), base), k * k * (3.0 - 2.0 * k))
		# İkisi dibe gelip iter, tırmanacak olan merdivenin önünde bekler
		for i in team.size():
			var c: Soldier = team[i]
			var to := base + Vector3((0.0 if i == 0 else (0.62 if i == 1 else -0.62)), 0, 0.9 if i == 0 else 0.55)
			to.y = Blachernae.zemin_y(to.x, to.z)
			c.global_position = c.global_position.lerp(to, clampf(dt * 4.0, 0.0, 1.0))
			c.global_rotation = Vector3(0, PI, 0)
		if k >= 1.0:
			l["stage"] = "climb"
			l["t"] = 0.0
			_kati(lad, true)
			Audio.sfx("merdiven", -9.5, 0.93)
			Vfx.dust(self, base + Vector3(0, 0.2, -0.3), 0.6)


func _push(l: Dictionary) -> void:
	_hold = 0.0
	hud.set_chase("", 0.0)
	l["state"] = "gone"
	pushed += 1
	Audio.sfx("whoosh_fly", -4.0, 0.6)
	var lad: Ladder = l["node"]
	# Merdiven yere dek devrilir ve orada kalır (yarı yolda yok oluyordu): surun dibinde itilenler birikir
	var ltw := create_tween()
	ltw.tween_property(lad, "rotation:x", deg_to_rad(88.0 + TILT), 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	ltw.tween_callback(func():
		Audio.sfx("merdiven", -7.5, 0.90)
		Vfx.dust(self, Vector3(float(l["x"]), 0.2, Blachernae.WALL_Z1 + 8.0), 1.0))
	_tirmanan_duser(l["climber"])
	# Dipte tutan ikisi merdiven devrilince geri kaçar
	for i in range(1, (l.get("team", []) as Array).size()):
		var h: Soldier = l["team"][i]
		var run := create_tween()
		run.tween_interval(0.4 + i * 0.15)
		run.tween_callback(_kac.bind(h, 4.6))
	if pushed == 1:
		hud.bark("SPK_TOLGA", "D30_T_PUSH", 2.0)      # şaka bir kez; sonrakilerde yandaki savunucu sevinir
	else:
		var en: Soldier = null
		for sv: Soldier in _savunucular:
			if en == null or sv.global_position.distance_to(player.global_position) < en.global_position.distance_to(player.global_position):
				en = sv
		if en != null:
			en.emote("cheer")
			Audio.sfx_at("bagir", en, -1.0, 1.05)
	_update_objective()


## Merdivenin başındaki adam önce basamaklara yapışıp merdivenle birlikte surdan uzaklaşır, sonra kopar: hemen savrulunca
## çırpınan kolu oyuncunun yüzünden geçiyordu (ekranda dev bir kahverengi kol)
const KOPMA_SN := 0.5

func _tirmanan_duser(c: Soldier) -> void:
	c.set_meta("no_turn", true)   # +z'ye savrulurken yaw 0'a dönmesin: sırtüstü geriye düşer
	var ca: Node = CLIMB.of(c)
	if ca:
		ca.set("brace", 1.0)
		await get_tree().create_timer(KOPMA_SN, false).timeout
		if not is_instance_valid(c):
			return
		if is_instance_valid(ca):
			ca.release(true, "fall")
	c.rotation.y = PI
	if c.rig:
		c.rig.activity = "fall"
	var dus := c.global_position + Vector3(0, 0, 4.0 if ca else 6.0)
	dus.y = Blachernae.zemin_y(dus.x, dus.z)
	var tw := create_tween().set_parallel()
	tw.tween_property(c, "rotation:x", -1.4, 1.0).set_ease(Tween.EASE_IN)
	tw.tween_property(c, "global_position", dus, 1.0).set_ease(Tween.EASE_IN)
	# Düşen adam bir süre yatar, doğrulup topallayarak geri çekilir
	tw.chain().tween_interval(2.2)
	tw.chain().tween_property(c, "rotation:x", 0.0, 0.9)
	tw.chain().tween_callback(func():
		if c.rig:
			c.rig.activity = ""
		c.set_meta("no_turn", false))
	tw.chain().tween_callback(_ovaya_cekil.bind(c, 1.6))


func _kac(c: Node3D, hiz: float) -> void:
	c.set_meta("no_turn", false)
	c.remove_meta("shoulder_load")
	if c.rig:
		c.rig.activity = ""
	_ovaya_cekil(c, hiz)


## Merdiveni devrilen bölük yedeklerin hizasına döner, orada durup sura bakar (kaçarken ovanın ortasında yok oluyordu)
func _ovaya_cekil(c: Node3D, hiz: float) -> void:
	if not is_instance_valid(c):
		return
	var a := c.global_position
	var b := Vector3(a.x + randf_range(-1.6, 1.6), 0.0, Blachernae.WALL_Z1 + 36.0 + randf_range(0.0, 3.0))
	var tw := c.create_tween()
	tw.tween_method(func(u: float) -> void:
		var p := a.lerp(b, u)
		p.y = Blachernae.zemin_y(p.x, p.z)
		c.global_position = p, 0.0, 1.0, maxf(b.z - a.z, 1.0) / hiz)
	tw.tween_callback(func() -> void: c.face_toward(Vector3(c.global_position.x, 0.0, Blachernae.WALL_Z1)))


var _boarded: Array = []       # sur yoluna çıkıp bekleyenler (dövüşte bunların yerinde dövüşülür)


func _board(l: Dictionary) -> void:
	l["state"] = "gone"
	l["cikti"] = true
	boarders += 1
	# Mazgaldan sur yoluna atlar, kılıcını çeker, oyuncuya döner (yoktan belirmesin)
	var c: Soldier = l["climber"]
	var lad: Ladder = l["node"]
	var top := lad.top_exit()
	var walk := Vector3(float(l["x"]), WALK, Blachernae.WALL_Z1 - 1.3)
	var ca: Node = CLIMB.of(c)
	if ca:
		ca.release(true, "")
	if c.rig:
		c.rig.activity = ""
	c.set_meta("kalkanli", _boarded.size() % 2 == 0)
	c.equip("sword_shield" if _boarded.size() % 2 == 0 else "sword")      # dövüşe bu hâliyle girer
	var tw := create_tween()
	tw.tween_property(c, "global_position", top + Vector3(0, 0.4, 0), 0.35)
	tw.tween_property(c, "global_position", walk, 0.4).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Audio.sfx("inis", -11.5, 1.04)
		c.set_meta("no_turn", false)
		_kapis(c))
	_boarded.append(c)
	hud.bark("SPK_DEFENDER", "D30_D_BOARD", 2.5)
	Audio.stinger("warn", -8.0)
	_update_objective()


## Sura çıkan en yakın savunucuyla kılıç kılıca gelir; dövüş sırası oyuncuya gelene dek vuruşurlar (kılıcını çekip
## oyuncunun yüzüne bakarak bekliyordu)
func _kapis(c: Soldier) -> void:
	var d: Soldier = null
	for sv: Soldier in _savunucular:
		if not sv.has_meta("kapisan") and sv.global_position.distance_to(c.global_position) < 13.0 \
				and (d == null or sv.global_position.distance_to(c.global_position) < d.global_position.distance_to(c.global_position)):
			d = sv
	if d == null:
		c.look_target = player
		return
	d.set_meta("kapisan", true)
	for n in _nisan:
		if is_instance_valid(n) and (n as Node).get("kisi") == d:
			(n as Node).call("dur")
	var yan := signf(d.global_position.x - c.global_position.x)
	var orta := Vector3(c.global_position.x + yan * 1.6, WALK, (Blachernae.WALL_Z0 + Blachernae.WALL_Z1) * 0.5 + 0.3)
	Stage.walk_on_ground(d, orta + Vector3(yan * 0.85, 0, 0), _sur_y, 2.6)
	await Stage.walk_on_ground(c, orta - Vector3(yan * 0.85, 0, 0), _sur_y, 1.8)
	c.look_target = d
	d.look_target = c
	var sira := 0
	while is_inside_tree() and phase == "ladders":
		var vuran: Soldier = [c, d][sira % 2]
		vuran.emote("swing")
		await get_tree().create_timer(0.35, false).timeout
		Audio.sfx_at("kilic", c, -1.0)
		await get_tree().create_timer(randf_range(0.6, 1.0), false).timeout
		sira += 1
	d.look_target = null
	d.remove_meta("kapisan")


func _update_objective() -> void:
	if phase != "ladders":
		return
	var left := _ladders.filter(func(l): return l["state"] == "up").size()
	# Önce tepeye en yakın tırmanan; dayanan yoksa en önce gelecek merdivenin yeri
	var en: Dictionary = {}
	var dayali := false
	for l: Dictionary in _ladders:
		if l["state"] != "up":
			continue
		var d: bool = l["stage"] == "climb"
		if en.is_empty() or (d and not dayali) or (d == dayali and _ilerleme(l) > _ilerleme(en)):
			en = l
			dayali = d
	var yazi := tr("UI_OBJ30_LADDERS") % left if dayali else tr("UI_OBJ30_GELIYOR")
	var x: float = en["x"] if not en.is_empty() else INF
	if yazi == _obj_yazi and x == _obj_x:
		return
	_obj_yazi = yazi
	_obj_x = x
	hud.set_objective(yazi if left > 0 else "", Vector3(x, WALK + 1.0, Blachernae.WALL_Z1 - 0.6) if left > 0 else null)


var _obj_yazi := ""
var _obj_x := INF


## Merdivenin ne kadar yaklaştığı: taşınan (dayanmasına en az kalan önde) < kaldırılan < tırmanılan
func _ilerleme(l: Dictionary) -> float:
	match String(l["stage"]):
		"wait":
			return float(l["t"])
		"carry":
			return 10.0 + float(l["st"]) - float(l.get("sure", CARRY_T))
		"raise":
			return 20.0 + float(l["st"])
	return 30.0 + float(l["t"])


## Dövüşe sığmayan dördüncü asker geldiği merdivenden geri iner (İmparator sahnesinin sonuna dek dikilip bakıyordu)
func _geri_in(c: Soldier) -> void:
	var l := _kacis(c.global_position)
	if not l.is_empty():
		_merdivenden_in(c, l)


## Korkuluğu aşar, sura dayalı kalan merdivenden basamak basamak iner, yedeklerin hizasına döner. Dönüş: sur yolundan çıktı
func _merdivenden_in(c: Node3D, l: Dictionary) -> void:
	var lad: Ladder = l["node"]
	c.look_target = null
	c.set_meta("no_turn", false)
	await Stage.walk_on_ground(c, Vector3(float(l["x"]), WALK, Blachernae.WALL_Z1 - 1.0), _sur_y, 4.0)
	if not is_instance_valid(c):
		return
	c.set_meta("no_turn", true)
	var tw := create_tween()
	tw.tween_property(c, "global_position", lad.top_exit() + Vector3(0, 0.3, 0), 0.45)
	await tw.finished
	if not is_instance_valid(c):
		return
	c.rotation.y = PI
	var ca: Node = CLIMB.attach(c, lad, lad.height * 0.92, "30")
	ca.blend_from(c.global_position, 0.4)
	var iner := c.create_tween()
	iner.tween_method(func(m: float) -> void: ca.follow(m), lad.height * 0.92, 0.3, 5.0)
	iner.tween_callback(func() -> void:
		ca.release(true, "")
		_kac(c, 3.4))


func _on_focus(id: String) -> void:
	_focus = id


## 3. Sur yoluna çıkanlar (en az biri kuleden iner)
func _fight() -> void:
	phase = "duel"
	hucum.carp()
	_nisan_dur()
	player.hp = Player.MAX_HP      # okla yenen çizik dövüşün dengesini değiştirmesin
	var n := clampi(1 + boarders, 1, 3)
	var gelen: Array = _boarded.filter(func(c) -> bool: return is_instance_valid(c)).slice(0, n)
	# Bir rakip hep yan kulenin kapısından çıkar (kulenin öbür yanındaki merdivenden sızan): söz söylenirken görünür
	_kule_x = -KAPI_X if player.global_position.x > 0.0 else KAPI_X
	if gelen.size() < n:
		gelen.append(_kapidan_cikar(gelen.size() % 2 == 0))
	var bakilan: Node3D = gelen.back()
	Stage.oyuncu_don(player, Vector3(bakilan.global_position.x, WALK + 1.4, bakilan.global_position.z), 0.7, 0.7)
	# Kimse kuleden inmediyse (varsayılan rota) "yan kuleden iniyorlar" denmez: sur yolunda kalmış biri vardır
	await hud.say("SPK_DEFENDER", "D30_D_DUEL" if boarders > 0 else "D30_D_DUEL_STAY")
	for k in range(n, _boarded.size()):
		if is_instance_valid(_boarded[k]):
			_geri_in(_boarded[k])
	# Dövüşenler bu askerlerin kendisi: aynı kaftanla, durdukları yerden gelirler (dokuz metreden uzaktaki siliniyor, yerine
	# başkası geliyordu). Dövüş yeri yine oyuncunun gördüğü boş nokta: sahibi (27 Kasım) rakip kulenin ardında kalıyor demişti
	var specs := []
	var nereden: Array = []
	var used: Array = []
	for k in gelen.size():
		var c: Soldier = gelen[k]
		var at := c.global_position
		at.y = WALK
		nereden.append(at)
		var burada := absf(at.x - player.global_position.x) < 9.0 and _duel_spot_ok(at, used)
		if not burada:
			at = _duel_spot(k, (Blachernae.WALL_Z0 + Blachernae.WALL_Z1) * 0.5 + (k % 2) * 0.6 - 0.3, used)
		used.append(at)
		specs.append({"pos": at, "blade": "kilij", "shield": bool(c.get_meta("kalkanli", true)), "name": "SPK_SOLDIER", "here": burada,
			"look": {"coat": c.coat, "pants": Color("e8e0cc"), "hat": c.hat, "mustache": true, "beard": k == 1}})
		c.visible = false
	player.frozen = false
	_imparator_hazir()
	var r: Dictionary = await StoryDuel.fight(self, hud, player, specs, "spathion", 0.42, 75.0, {"from": nereden, "cekil": _rakip_atilir})
	_duel_won = r["won"]
	# Yenilgide ayakta kalan rakipleri savunucular surdan atar: "sonunda attık" onlar gidince söylenir
	var bt := 0.0
	while _atilan > 0 and bt < 12.0:
		await get_tree().process_frame
		if not get_tree().paused:
			bt += get_process_delta_time()
	player.frozen = false
	_hucum_biter()
	hud.say_chain([["SPK_TOLGA", "D30_T_DUEL" if _duel_won else "D30_T_LOST"]])


## Yan kulenin kapısından sur yoluna çıkan kılıçlı
## kalkanli: ikinci rakip kalkansızdır (sura bir kişi çıkınca ikisi de kalkanlı geliyor, dövüş zorlaşıyordu)
func _kapidan_cikar(kalkanli: bool) -> Soldier:
	var c := Soldier.new(Color("b3262d"), "stand", "azap")
	c.set_meta("no_talk", true)
	c.set_meta("kalkanli", kalkanli)
	var y := signf(_kule_x)
	c.position = Vector3(_kule_x + y * 1.1, WALK, 2.3)
	add_child(c)
	c.equip("sword_shield" if kalkanli else "sword")
	Stage.walk_on_ground(c, Vector3(_kule_x - y * 3.2, WALK, 2.3), _sur_y, 2.4)
	return c


## Yenilgide ayakta kalan rakip dövüşü bırakır: iki savunucu üstüne yürür, o da geldiği yoldan kaçar
var _atilan := 0
var _atilan_n := 0

func _rakip_atilir(d: Duelist) -> void:
	var c := preload("res://scripts/combat/devir.gd").serbest(d)      # dövüşçünün kendi gövdesi: göz önünde kişi değişmez
	if c == null:
		return
	c.set_meta("no_talk", true)
	c.set_meta("no_ground", true)
	c.call("equip", "sword_shield" if d.get_meta("with_shield", false) else "sword")
	var i := _atilan_n
	_atilan_n += 1
	_atilan += 1
	var l := _kacis(c.global_position)
	var cikis := Vector3(_kule_x if l.is_empty() else float(l["x"]), WALK, 2.3)
	if i == 0:
		var yakin: Array = _savunucular.duplicate()
		yakin.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(c.global_position) < b.global_position.distance_to(c.global_position))
		for k in 2:
			(yakin[k] as Soldier).look_target = c
			Stage.walk_on_ground(yakin[k], c.global_position.lerp(cikis, 0.45) + Vector3(0, 0, -0.5 + k), _sur_y, 3.2, cikis)
	await get_tree().create_timer(0.6 + 1.1 * i, false).timeout
	if l.is_empty():
		await Stage.walk_on_ground(c, cikis, _sur_y, 4.4)
		await Stage.walk_on_ground(c, Vector3(_kule_x + signf(_kule_x) * 1.2, WALK, 2.3), _sur_y, 4.0)
		c.visible = false
	else:
		await _merdivenden_in(c, l)
	_atilan -= 1


## Boru çalar, hücum döner: ova, yandaki merdivenler, okçular ve merdiven dibindekiler geri çekilir ("püskürtüldü" denirken
## herkes sura koşmayı sürdürüyordu)
func _hucum_biter() -> void:
	Audio.sfx("horn", -7.0)
	hucum.sondur()
	walls.geri_cekil()
	for i in _okcular.size():
		var o: Soldier = _okcular[i]
		if is_instance_valid(o):
			var tw := create_tween()
			tw.tween_interval(0.5 + 0.7 * i)
			tw.tween_callback(_kac.bind(o, 2.2))
	for l: Dictionary in _ladders:
		if l.get("cikti", false):
			for i in range(1, (l["team"] as Array).size()):
				_kac(l["team"][i], 3.4 + 0.3 * i)


const KAPI_X := 15.5           # kulelerin sur yoluna açılan kapıları (30o'daki yer)
var _kule_x := KAPI_X


## Düello rakibinin yeri: oyuncunun iki yanında, sur yolunun zemini olan, oyuncunun gözünden göğsüne engelsiz görülen,
## öteki rakiplerden 1 m uzak ilk nokta (kule, mazgal, kapı sövesi arada kalmasın)
func _duel_spot(k: int, z: float, used: Array) -> Vector3:
	var px := player.global_position.x
	for off: float in [3.2, -3.2, 4.4, -4.4, 2.6, -2.6, 5.6, -5.6]:
		var cand := Vector3(px + off + signf(off) * k * 1.2, WALK, z)
		if _duel_spot_ok(cand, used):
			return cand
	return Vector3(px + 3.2 + k * 1.2, WALK, z)


func _duel_spot_ok(p: Vector3, used: Array) -> bool:
	for u: Vector3 in used:
		if Vector2(u.x - p.x, u.z - p.z).length() < 1.0:
			return false
	var space := get_world_3d().direct_space_state
	var down := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p + Vector3(0, -0.8, 0), 1)
	down.exclude = [player.get_rid()]
	var fl := space.intersect_ray(down)
	if fl.is_empty() or absf((fl["position"] as Vector3).y - p.y) > 0.4:
		return false
	var eye := player.global_position + Vector3(0, player.eye_height, 0)
	var los := PhysicsRayQueryParameters3D.create(eye, p + Vector3(0, 1.3, 0), 1)
	los.exclude = [player.get_rid()]
	var hit := space.intersect_ray(los)
	return hit.is_empty() or (hit["collider"] as Node).is_in_group("persons")


## Sura dayalı kalan en yakın merdiven (yoksa boş)
func _kacis(p: Vector3) -> Dictionary:
	var en: Dictionary = {}
	for l: Dictionary in _ladders:
		if l.get("cikti", false) and (en.is_empty() or absf(float(l["x"]) - p.x) < absf(float(en["x"]) - p.x)):
			en = l
	return en


## İmparator ve iki muhafızı dövüş sürerken taş merdivenin ayağına gelir (şehir tarafında, sur yolundan görünmez)
const RAMPA_ALT := Blachernae.MERDIVEN_ALT
const RAMPA_UST := Blachernae.MERDIVEN_UST
const KAFILE_BAS := RAMPA_ALT + Vector3(-0.4, 0.0, -3.0)
const KAFILE_ARA := 1.7
var _muhafiz: Array = []
var _kafile_yol: Array = []
var _kafile_s := 0.0

func _imparator_hazir() -> void:
	for k in 2:
		var m := Soldier.new([Color("6a2434"), Color("5a2a3a")][k], "stand", "helm")
		m.set_meta("no_talk", true)
		add_child(m)
		m.equip("spear" if k == 0 else "torch")
		if k == 1:
			var uc := m.find_child("TorchTip", true, false) as Node3D
			if uc:
				Flame.add(uc, Vector3.ZERO, 0.2, 0.38, 0.9)
				var isik := OmniLight3D.new()
				isik.light_color = Color("ff9a40")
				isik.light_energy = 1.6
				isik.omni_range = 6.0
				uc.add_child(isik)
		_muhafiz.append(m)
	for m: Node3D in [emperor] + _muhafiz:
		m.set_meta("no_ground", true)
	emperor.look_target = null
	emperor.visible = true
	_kafile_yol = [KAFILE_BAS, RAMPA_ALT, RAMPA_UST]
	_kafile_koy(KAFILE_ARA + 0.1)


## Kafile yol boyunca s metrede: önde bir muhafız, ortada İmparator, arkada öbür muhafız
func _kafile_koy(s: float) -> void:
	_kafile_s = s
	var sira: Array = [emperor] + _muhafiz
	for i in sira.size():
		var w: Node3D = sira[i]
		var m := maxf(0.0, s + float([0.0, KAFILE_ARA, -KAFILE_ARA][i]))
		var p := GunRange.along(_kafile_yol, m)
		var ileri := GunRange.along(_kafile_yol, m + 0.3)
		if p == Vector3.INF:
			p = _kafile_yol.back()
		w.global_position = p
		if ileri != Vector3.INF and Vector2(ileri.x - p.x, ileri.z - p.z).length() > 0.05:
			w.rotation.y = lerp_angle(w.rotation.y, atan2(ileri.x - p.x, ileri.z - p.z), 0.2 if s > 2.5 else 1.0)


func _kafile_yuru(son: float, hiz: float) -> void:
	if Stage.fast():
		_kafile_koy(son)
		return
	var tw := create_tween()
	tw.tween_method(_kafile_koy, _kafile_s, son, maxf(0.1, (son - _kafile_s) / hiz))
	await tw.finished


## 4. İmparator sur yoluna çıkar (merdivenden), meşalelerin arasında. Tespit karesi.
func _emperor() -> void:
	phase = "emperor"
	# Sur yolunda boş bir yer: dövüşten kalanların (yenilgide ayakta kalan rakip) içinde ya da kulenin içinde değil
	var px := player.global_position.x
	# Sur yolunun batı ucundaysa (tek merdivende oyuncu orada kalabilir) İmparator doğu yanına gelir: batıda kule ve
	# rampa var, orada havada ve duvarın ardında kalıyordu (VISAUDIT float/hidden)
	var order: Array = [6.0, 7.5, 4.5, -6.0, -7.5, 9.0, -9.0] if px < -4.0 else [-6.0, -7.5, -4.5, 6.0, 7.5, -9.0, 9.0]
	var z := Blachernae.WALL_Z0 + 2.0      # yolun ortası: iç kenarda tırabzan, oturan yaralı ve su veren var
	var at := Vector3(minf(px + float(order[0]), 2.0), WALK, z)
	for dx: float in order:
		var c := Vector3(minf(px + dx, 2.0), WALK, z)      # merdiven başından en çok sekiz metre: ötesini oyuncu yürür
		if absf(c.x - px) > 2.4 and not Unclip.crowded(emperor, c, 1.6) and not Unclip.in_solid(emperor, c, 0.3):
			at = c
			break
	# İmparator taş rampadan, önünde ve ardında birer muhafızla çıkar (tek başına, oyuncunun koşusundan hızlı kayıyordu)
	hud.set_objective(tr("UI_OBJ30_KARSILA"), RAMPA_UST + Vector3(0, 1.4, 0.6))
	for d in _savunucular:
		if is_instance_valid(d) and (d as Node3D).global_position.distance_to(RAMPA_UST) < 18.0:
			(d as Soldier).look_target = emperor
	await _kafile_yuru(KAFILE_BAS.distance_to(RAMPA_ALT) + RAMPA_ALT.distance_to(RAMPA_UST), 2.1)
	hud.set_objective("")
	hud.say_chain([["SPK_DEFENDER", "D30_D_EMPEROR"]])      # meşalesi merdivenin başında görününce
	_kafile_yol = [KAFILE_BAS, RAMPA_ALT, RAMPA_UST, Vector3(-6.0 + 0.8 * signf(at.x + 6.0), WALK, z), at, at + Vector3(1.6 * signf(at.x + 6.0), 0, -0.9)]
	var boy := 0.0
	for i in 4:
		boy += (_kafile_yol[i] as Vector3).distance_to(_kafile_yol[i + 1])
	await _kafile_yuru(boy, 1.7)
	for m: Node3D in [emperor] + _muhafiz:
		m.remove_meta("no_ground")
	for m: Soldier in _muhafiz:
		m.face_toward(Vector3(m.global_position.x, WALK, 40.0))
	emperor.look_target = player
	var target := Node3D.new()
	emperor.add_child(target)
	target.position = Vector3(0, 1.6, 0)
	while hud.chain_busy():
		await get_tree().process_frame
	hud.set_objective(tr("UI_OBJ30_PHOTO"), emperor, 2.0)
	cam = TespitCam.new(player, hud, target, "siege30")
	hud.add_child(cam)
	cam.max_dist = 30.0
	cam.cone_deg = 12.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # kare çekilene dek beklenir (süre dolunca görev kendiliğinden kapanıyordu)
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	cam.stop()
	hud.set_objective("")
	# Kare uzaktan alındıysa ikisi birbirine yürür: adını on metre öteden sormaz
	var yt := 0.0
	while not GameState.autotest and emperor.global_position.distance_to(player.global_position) > 3.4 and yt < 12.0:
		hud.set_objective(tr("UI_OBJ30_KONUS"), emperor, 2.0)
		var o := Vector3(player.global_position.x, WALK, clampf(player.global_position.z, 1.6, 3.2))
		var ara := emperor.global_position.distance_to(o)
		await Stage.walk_on_ground(emperor, emperor.global_position.move_toward(o, clampf(ara - 2.4, 0.1, 2.5)), _sur_y, 1.7)
		yt += 1.5
	hud.set_objective("")
	emperor.look_target = player
	Stage.oyuncu_don(player, emperor.global_position + Vector3(0, 1.6, 0), 0.7, 0.4)
	# 6b, 10H ya da 12B'de (Son Akşam) görmüştü, adını hiç duymadı (12B'de "Adın ne, yabancı?" diyordu)
	var met_e: bool = GameState.has_met("emperor") or String(GameState.chapter_outcomes.get(12, "")).begins_with("12B")
	# Suru emanet ederken yerinde durur, oyuncunun yüzüne bakar; yürüyüşüne Nihat konuşurken döner (omuz dibinden geçip
	# kadrajdan çıkarken söylüyordu). Oyuncu baştan sona serbest
	# Uzaklaşınca söz bekler, hedef onu gösterir (hedefsiz, sessizce duruyordu); Nihat'ın kapanışı telsizden, beklemez
	var bitti := [false]
	Uzak.izle(hud, player, emperor, tr("UI_OBJ30_KONUS"), 9.0, func() -> bool: return not bitti[0])
	await hud.soz_akisi([["SPK_EMPEROR", "D30_E_01_KNOWN" if met_e else "D30_E_01"], ["SPK_TOLGA", "D30_T_EMPEROR"],
		["SPK_EMPEROR", "D30_E_02"]], {"konusan": emperor, "menzil": 9.0})
	bitti[0] = true
	await _nobet()
	_outcome = "30.1" if boarders <= 1 and _duel_won else "30.2"
	Siege.record(30, _photo, "SIEGE_NOTE_30_%s_B" % _outcome.split(".")[1])


## "Bu suru sabaha kadar sana emanet ediyorum": muhafız meşalesini verir, oyuncu mazgaldaki sönük meşaleyi yakar (sur uyanık
## görünsün). Nihat'ın kapanış sözü o yürürken gelir (kapanışta ayakta söz dinleniyordu)
const SONUK_YER := Vector3(-0.1, WALK, Blachernae.WALL_Z1 - 0.45)      # mazgal dişinin içi
var _sonuk: Node3D
var nobet_yakti := false


func _nobet() -> void:
	await MesaleYak.yap(self, hud, player, _muhafiz[1], _sonuk, {
		"al": [tr("UI_OBJ30_MESALE"), tr("UI_PROMPT30_MESALE")], "yak": [tr("UI_OBJ30_YAK"), tr("UI_PROMPT30_YAK")],
		"sozler": [["SPK_NIHAT", "D30_N_END", _imparator_gider]]})
	nobet_yakti = true
	for d in _savunucular:      # surdakiler ışığa döner
		if is_instance_valid(d) and (d as Node3D).global_position.distance_to(SONUK_YER) < 14.0:
			(d as Soldier).look_target = _sonuk
			(d as Soldier).emote("cheer")
	await hud.soz_bitsin()


## İmparator merdiven başına döner, yanından geçtiği savunucuları selamlar; muhafızları ardından yürür
func _imparator_gider() -> void:
	emperor.look_target = null
	var yon := signf(-6.0 - emperor.global_position.x)
	for m: Soldier in _muhafiz:
		Stage.walk_on_ground(m, Vector3(-6.0 - yon * (1.0 + 1.6 * _muhafiz.find(m)), WALK, 1.8), _sur_y, 1.4)
	for d in _savunucular:
		if is_instance_valid(d) and (d as Node3D).global_position.distance_to(emperor.global_position) < 12.0:
			(d as Soldier).look_target = emperor
			(d as Soldier).emote("bow")
	emperor.emote("nod")
	await Stage.walk_on_ground(emperor, Vector3(-6.0, WALK, 2.1), _sur_y, 1.2, Vector3(-6.0, WALK, 40.0))


func _process(delta: float) -> void:
	_t += delta
	_bolukler_adim(delta)
	_t9_sure()


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(30, _outcome)
	await Siege.show_page(hud, 30)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(30)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW30_TITLE")
	c.nodes = [
		{"id": "walk", "key": "FLOW30_WALK", "pos": Vector2(0.5, 0.12)},
		{"id": "30.1", "key": "FLOW_30_1", "pos": Vector2(0.3, 0.34), "outcome": true},
		{"id": "30.2", "key": "FLOW_30_2", "pos": Vector2(0.7, 0.34), "outcome": true},
		{"id": "emperor", "key": "FLOW30_EMPEROR", "pos": Vector2(0.5, 0.56)},
	]
	c.edges = [["walk", "30.1"], ["walk", "30.2"], ["30.1", "emperor"], ["30.2", "emperor"]]
	for k in ["walk", _outcome, "emperor"]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH30_STATS") % [gun_hits, gun_shots, pushed, boarders, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	c.footer_lines.insert(0, Grade.finish("30"))
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "30.1", "lose": "30.2"}.get(v, "30.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("30", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and gun_shots >= 3
	ok = ok and _rifle_shots == {"bridge_ok": 5, "bridge_bad": 3}.get(v, 4)
	if v == "lose":
		ok = ok and boarders >= mini(2, _ladder_n) and not _duel_won
	else:
		ok = ok and pushed >= mini(2, _ladder_n) and boarders == 0 and _duel_won
	ok = ok and nobet_yakti
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s foto=%s)" % [expected, _outcome, not page.is_empty(), cam != null and cam.done])
	print("AUTOTEST %s chapter=30 variant=%s outcome=%s gun=%d/%d pushed=%d boarders=%d duel=%s rifle=%d" % ["PASS" if ok else "FAIL", v,
		_outcome, gun_hits, gun_shots, pushed, boarders, _duel_won, _rifle_shots])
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
	_spawn_ladder(6.0, 0.0)
	(_ladders[0]["node"] as Node3D).visible = true
	(_ladders[0]["climber"] as Node3D).visible = true
	var lad: Ladder = _ladders[0]["node"]
	CLIMB.attach(_ladders[0]["climber"], lad, lad.height * 0.7, "30")
	emperor.visible = true
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = Vector3(-4.0, WALK + 2.6, Blachernae.WALL_Z0 + 1.0)
	cv.look_at(Vector3(6.0, WALK - 2.0, Blachernae.WALL_Z1 + 2.0), Vector3.UP)
	cv.fov = 60.0
	cv.make_current()
	await get_tree().create_timer(0.6, false).timeout
	await _shot_png("c30_cover.png")
	get_tree().quit()


# ================================================================ TAŞIMA-9 kare / yürüyüş (tests/_ist/tasima9_bot.gd)

## =kare: sabit kameralardan altı an + iki yakın mazgal (sahibinin "oyuncak gibi" ölçütü: 0,6 m); --dialogshots=<klasör>.
## =yuru: gerçek Player botu sur yolunu (orta parça x −15…15) ve iç taş rampayı iner/çıkar.
func _tasima9() -> void:
	var BOT := load("res://tests/_ist/tasima9_bot.gd")
	var set_ad := "eski" if walls.eski else "yeni"
	var Y := WALK + Player.EYE
	if GameState.autotest_variant == "kare":
		_spawn_ladder(6.0, 0.0)
		var l: Dictionary = _ladders[0]
		(l["node"] as Node3D).visible = true
		(l["climber"] as Node3D).visible = true
		CLIMB.attach(l["climber"], l["node"], (l["node"] as Ladder).height * 0.7, "30")
		emperor.visible = true
		await BOT.kare(self, player, hud, [
			["acilis", Vector3(1.0, Y, 2.2), Vector3(1.0, 2.0, 30.0), 72.0],
			["sur_yolu_yakin", Vector3(2.5, Y, 2.9), Vector3(8.5, 12.6, 4.4), 72.0],
			["kule", Vector3(11.0, Y, 2.3), Vector3(20.0, 14.5, 5.0), 72.0],
			["merdiven", Vector3(6.0, Y + 0.3, 4.2), Vector3(6.0, 4.0, 7.8), 72.0],
			["saray_onu", Vector3(-3.0, Y, 1.0), Vector3(0.0, 7.0, -18.0), 72.0],
			["gece_genel", Vector3(34.0, 26.0, 46.0), Vector3(0.0, 7.0, 0.0), 60.0],
			["mazgal_yakin", Vector3(-0.1, Y, 3.4), Vector3(-0.1, 12.9, 4.6), 72.0],
			["mazgal_ova", Vector3(0.9, Y, 3.4), Vector3(2.0, 12.4, 12.0), 72.0],
		], set_ad)
		return
	await BOT.yuru(self, player, hud, Vector3(1.0, WALK + 0.05, 2.3), [
		["sur_dogu", Vector3(15.0, WALK, 2.3), WALK],
		["sur_bati", Vector3(-15.0, WALK, 2.3), WALK],
		["merdiven_basi", Vector3(-6.0, WALK, 0.9), WALK],
		["rampa_in", RAMPA_DIP, NAN],
		["rampa_cik", Vector3(-6.2, WALK, -0.4), NAN],
		["sur_yoluna", Vector3(-6.0, WALK, 1.8), WALK],
	], set_ad)


## TAŞIMA-9 süre tablosu (yalnız autotest): evre değişince bir önceki evrenin oyun süresi (ölçekli delta; eski | yeni aynı
## komutla karşılaştırılır). Satır: T9SURE evre=<ad> sure=<sn>
var _t9_faz := ""
var _t9_bas := 0.0


func _t9_sure() -> void:
	if not GameState.autotest or phase == _t9_faz:
		return
	if _t9_faz != "":
		print("T9SURE evre=%s sure=%.2f set=%s" % [_t9_faz, _t - _t9_bas, "eski" if walls.eski else "yeni"])
	_t9_faz = phase
	_t9_bas = _t

