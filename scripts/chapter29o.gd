extends Node3D
## Bölüm 29 (Osmanlı tarafı) — Zincirin Önü (Tolga · 20 Nisan 1453, öğleden sonra, Haliç'in ağzının dışı).
##
## Üç Ceneviz gemisi ve imparatorluğun tahıl gemisi Marmara'dan gelir; Baltaoğlu Süleyman Bey'in alçak kadırgaları
## yüksek bordalı gemileri sarar. Rüzgâr kesilir, gemiler birbirine bağlanıp kale gibi savaşır. Tolga Baltaoğlu'nun
## kadırgasındadır (karakanın kıyıya bakan iskele bordasında):
##   1. kürek ritmiyle karakaya yetiş (RowMeter)
##   2. küpeşteye kanca at (E; nişan küpeştede). Takılan ipi yukarıdakiler birkaç saniyede keser.
##   3. ipten tırmanma denemesi: yukarıdan kova ve taş, Tolga kadırgaya geri düşer (bordaya çıkılamadı, tarih)
##   4. kıyı: Sultan atını göğsüne kadar denize sürer, bağırır. Tespit karesi.
##   5. güvertedeki tayfaya tüfek (GunRange)
##   6. akşam rüzgârı döner, yelkenler dolar, gemiler zincirden içeri süzülür (yol ve zincirin yeri 29 ile aynı).
##      Baltaoğlu ertesi gün azledilir.
##   29O.1 Kancalar tuttu (en az üç kez takıldı) · 29O.2 Kancalar tutmadı. Tarih ikisinde de aynı.
##   --autotest[=lose]   (varsayılan: 29O.1; =lose: kanca atılmaz)

const HOOK_GOAL := 4
const HOOK_TIME := 40.0
const HOOK_REACH := 34.0
const DECK := SeaBattle.GALLEY_DECK
## Çevredeki kadırgalar [yer, dönüş] (29'daki dizi; kıyı ve iskele tarafı Tolga'nın kadırgasının yolu, orada kimse durmaz).
## Rastgele dizilince üçü Ceneviz gemilerinin gövdesinin içinde kalıyordu
const CEVRE := [[Vector3(62.0, 0, 120.8), 3.56], [Vector3(68.4, 0, 108.5), 3.648], [Vector3(37.7, 0, 119.8), 4.381],
	[Vector3(85.4, 0, 111.4), 2.88], [Vector3(99.1, 0, 123.2), 2.758], [Vector3(100.9, 0, 185.6), 0.977]]
## Finalde kadırgalar bu kadar kayar: gemilerin yolu (z 135-169) boş kalır
const FILO_FINAL := Vector3(-10.0, 0.0, -6.0)
## Tolga'nın kadırgasının yolu (karakanın yereli, z +: kıç): açıktan gemilerin kıçına doğru çekilir, geniş bir yayla döner,
## bordaya düz yanaşır. Yay kıça bundan yakın biterse pruvadaki mahmuz gövdeye girer
const YOL_BOY := 88.9
const YAY_R := 10.0
const YAY_ACI := 135.0
const YAY_GERI := 27.0
const YAN_X := -(SeaBattle.RAIL_X + SeaBattle.GALLEY_RAIL_X + 0.7)
## Final: gemiler zincirin (x ≈ 113) hemen dışından Haliç'in içine (+x) yürür; geçtikleri kütükler suya iner
const YOL_BAS := Vector3(93.0, 0.0, 150.0)
const YOL_SON := Vector3(128.0, 0.0, 150.0)
const TAHIL_FINAL := Vector3(-11.0, 0.0, 4.0)
const GIRIS_T := 9.0
## İpe tırmanırken her çekiş E ile; bu kadar sn basılmazsa Tolga kendisi sürdürür
const CEKIS_BEKLE := 1.0
const CEKIS_T := 0.55

const Olay := preload("res://scripts/level/deniz_olay.gd")
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const DON := preload("res://scripts/level/donanma.gd")
## Kürekte iki kez kıç topu atar: yolun bu oranlarında. Gülle, kadırganın o hızla varacağı yere gider; küreği tutan altında kalmaz
const TOP_ESIK := [0.34, 0.66]
const TOP_UYARI := 1.5

var walls: SeaWalls
var player: Player
var hud: Hud
var meter: RowMeter
var cam: TespitCam
var carrack: Node3D
var ships: Array[Node3D] = []
var tahil: Node3D                    # imparatorluğun tahıl gemisi
var filo: Node3D                     # çevredeki kadırgalar: finalde geride kalır
var galley: Node3D
var balta: Person
var horse: Horse
var sultan: Person
var phase := "intro"
var _outcome := ""
var hooks_thrown := 0
var hooks_caught := 0
var climbed := false
var gun_shots := 0
var gun_hits := 0
var _hooks: Array[Node3D] = []
var _hook_cd := 0.0
var _ucan := 0                       # havadaki kanca
var _giris := -1.0                   # gemilerin zincirden girişi (sn); -1: başlamadı
var _giris_yer: Array = []
var _zincir: Node3D
var _path: Array = []
var _total := 0.0
var _d := 0.0
var _speed := 0.0
var _photo := ""
var _t := 0.0
var _top: Node3D                     # karakanın kıçındaki küçük top (−z ağız)
var _topcu: Person
var _atilan := 0                     # kıç topunun attığı
var _yedi := 0                       # gülle ya da taş yedi
var _islak := 0.0                    # gülle dibine düşünce kürek ağırlaşır (sn)
var _azap: Array[Person] = []        # Tolga'nın kadırgasında kanca atan iki azap
var _tascilar: Array = []            # küpeşteden taş atanların Nisanci'leri
var _baltali: Array[Person] = []     # küpeştede ip kesenler
var _kesen := {}                     # kesilmekte olan ip -> baltacı


func _ready() -> void:
	GameState.snapshot(29)
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	meter = RowMeter.new()
	hud.add_child(meter)
	walls = SeaWalls.new()
	walls.bolum = "29o"     # TAŞIMA 11: --eskisur seçimi (SurSet.eski_istendi)
	walls.in_world = true
	add_child(walls)
	SeaBattle.make_day(walls)
	_build()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


# ================================================================ sahne

## Karakaların başı şehre döner (rüzgâr kesilmiş); kadırga ana karakanın iskele (-X, kıyı) bordasına yanaşır.
func _heading_yaw() -> float:
	var d := Vector3(0, 0, 34) - SeaBattle.BATTLE
	return atan2(-d.x, -d.z)


func _build() -> void:
	var yaw := _heading_yaw()
	carrack = SeaBattle.carrack(self, SeaBattle.BATTLE, yaw, 8, 29)
	ships.append(carrack)
	# Öbür iki Ceneviz gemisi sancak bordasına bağlı (gemiler birbirine bağlanıp savaştı).
	# Tolga'nın kadırgası iskele bordasında, kıyı tarafında: Sultan oradan görünür.
	ships.append(SeaBattle.carrack(self, carrack.to_global(Vector3(7.4, 0, 1.5)), yaw + 0.04, 6, 30))
	ships.append(SeaBattle.carrack(self, carrack.to_global(Vector3(15.0, 0, -2.0)), yaw - 0.05, 6, 31))
	# Dördüncü gemi: imparatorluğun tahıl gemisi ("Dört gemi!"), sancakta biraz geride
	tahil = SeaBattle.tahil_gemisi(self, carrack)
	ships.append(tahil)
	# Kadırgalar karakaları sarar (kıyı tarafı açık: Sultan oradan görünür)
	filo = Node3D.new()
	filo.name = "Filo"
	add_child(filo)
	var cevre: Array = []
	for i in CEVRE.size():
		cevre.append(SeaBattle.war_galley(filo, CEVRE[i][0], CEVRE[i][1], false, i % 2 == 0))
	SeaBattle.tayfa_kalabalik(filo, cevre)
	_path = _yol()
	_total = _length(_path)
	galley = SeaBattle.war_galley(self, _path[0], yaw)
	# Tolga'nın oturduğu ve kanca attığı yerin (sancak tarafı) kürekçileri: kameranın dibinde durmasınlar.
	# Koltuk z 4.0'da, pruvaya bakar: önündeki sancak kürekçileri (z -3.5 / -6.5) de göz hizasında kalıyordu.
	var keep: Array = []
	for r: Person in galley.get_meta("rowers"):
		if r.position.x > 0.0 and (r.position.z > -2.0 or r.position.z < 4.0):
			r.queue_free()
		else:
			keep.append(r)
	galley.set_meta("rowers", keep)
	# İskele tarafının tek sıraları da dolar (kürekçisiz kürek dinlenir, havada sallanmaz); Tolga'nın küreğini
	# onun yerinden hayalet kürekçi çeker
	SeaBattle.add_rowers(galley, -1.0, true, [Vector3(-1.0, 0, 0.4)])     # kancalardan sonra Tolga orada durur
	SeaBattle.player_oar(galley, Vector3(1.0, DECK, 4.0))
	SeaBattle.bos_kurekleri_bagla(galley)
	balta = Person.new({"coat": Color("2f4a6a"), "pants": Color("e8e0d0"), "hat": "turban", "beard": true, "mustache": true,
		"robe": Color("2f4a6a"), "skin": Color("d8a882"), "face": {"brow": 1.2, "beard": "full"}})
	balta.set_meta("spk", "SPK_BALTA")
	balta.position = Vector3(0, DECK, 7.0)
	balta.rotation.y = PI
	galley.add_child(balta)
	balta.look_target = player
	_savascilar()
	var sh := SeaBattle.shore(self)
	horse = sh["horse"]
	sultan = sh["sultan"]
	_place(galley, 0.0)


## Karşı taraf: kıçta küçük top ve topçusu, küpeştede taş atan iki, balta tutan iki adam. Bizden iki azap kanca atar
## (kanca ve taş işi tek başına Tolga'nındı; ipler kendiliğinden kopuyordu)
func _savascilar() -> void:
	_top = Node3D.new()
	_top.name = "KicTopu"
	carrack.add_child(_top)
	_top.position = Vector3(-1.9, 8.05, 9.6)
	var ag := preload("res://scripts/level/gemi.gd").Ag.new()
	DON.silindir(ag, Vector3(0, 0.0, 0.55), Vector3(0, 0.0, -0.8), 0.15, 0.11, Color("7a5c2c"), 10)
	DON.silindir(ag, Vector3(0, -0.95, 0.0), Vector3(0, -0.1, 0.0), 0.09, 0.07, Color("4a3622"), 8)
	var Gemi := preload("res://scripts/level/gemi.gd")
	Gemi._koy(_top, ag, Gemi._iki_yuz(), "Namlu")
	_topcu = Person.new({"coat": Color("6a2a24"), "pants": Color("2a2226"), "hat": "none", "mustache": true, "beard": true})
	_topcu.set_meta("gderi_tip", "venedik_denizci")
	_topcu.set_meta("no_talk", true)
	carrack.add_child(_topcu)
	_topcu.position = Vector3(-1.2, 7.12, 9.0)
	_topcu.rotation.y = -PI * 0.25
	for i in 2:
		var a := Person.new({"coat": [Color("8a6a4a"), Color("7a3a2a")][i], "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "beard": i == 1})
		a.set_meta("no_talk", true)
		galley.add_child(a)
		a.position = [Vector3(0.0, DECK, -7.6), Vector3(0.0, DECK, 9.4)][i]
		a.rotation.y = PI
		_azap.append(a)
	var sol: Array = []
	for c: Node in carrack.get_meta("crew"):
		if c is Person and (c as Person).position.x < 0.0:
			sol.append(c)
			DostTepki.tak(c as Person, player)
	for i in sol.size():
		if i == 0 or i == sol.size() - 1:
			var n := Nisanci.tak(sol[i], player, {"silah": "tas", "dost": _azap, "pay": 0.6, "hasar": 0.0, "bekle": Vector2(3.0, 5.5),
				"menzil": 14.0, "yurur": false})
			n.connect("sonuc", _tas_sonuc)
			n.call("dur")
			_tascilar.append(n)
		else:
			_baltali.append(sol[i])


func _tas_sonuc(ne: String) -> void:
	if ne != "vurdu" or phase != "hooks":
		return
	_yedi += 1
	_hook_cd = maxf(_hook_cd, 1.8)
	player.shake(0.6)
	Audio.sfx("land_thud", -6.0, 1.1)
	hud._toast(tr("UI_29O_TAS_YEDI"), Color("ff9a6a"), 2.0)


## Kürek yolunda kıç topu: önce topçu eğilir, fitil ışır, uyarı çıkar; gülle kadırganın varacağı yere gider
func _kic_topu() -> void:
	for esik: float in TOP_ESIK:
		while is_inside_tree() and phase == "row" and _d < _total * esik:
			await get_tree().process_frame
		if not is_inside_tree() or phase != "row":
			return
		_atilan += 1
		var ucus := clampf(_top.global_position.distance_to(galley.global_position) / 52.0, 0.5, 2.2)
		var varis := _d + _speed * (TOP_UYARI + ucus)
		var yon := (_yer(varis + 1.0) - _yer(varis - 1.0)).normalized()
		var hedef := _yer(varis) + yon.cross(Vector3.UP) * 2.7 + yon * 1.0
		hedef.y = 0.0
		_top.look_at(hedef + Vector3(0, _top.global_position.distance_to(hedef) * 0.28, 0), Vector3.UP)
		_topcu.activity = "lean_down"
		var isik := OmniLight3D.new()
		isik.light_color = Color("ffb060")
		isik.light_energy = 3.0
		isik.omni_range = 4.0
		_top.add_child(isik)
		isik.position = Vector3(0, 0.35, 0.5)
		Audio.sfx_at("fuse_burn", isik, 2.0)
		hud.set_qte(tr("UI_29O_TOP"))
		await get_tree().create_timer(0.05 if Stage.fast() else TOP_UYARI, false).timeout
		if not is_inside_tree():
			return
		isik.queue_free()
		await Olay.gulle_at(self, _top.to_global(Vector3(0, 0, -0.85)), hedef, 0.0, 0.45, -3.0)
		if not is_inside_tree():
			return
		hud.set_qte("")
		_topcu.activity = ""
		if absf(_d - varis) < 3.6 and not GameState.autotest:
			_yedi += 1
			_islak = 2.4
			_speed *= 0.3
			meter.streak = 0
			player.shake(0.7)
			meter.say(tr("UI_19O_ISLANDI"), Color("ff9a6a"), 2.2)
		else:
			player.shake(0.25)
			meter.say(tr("UI_19O_KURTULDU"), Color("9fe08a"), 1.8)


## Bizim azaplar da kanca atar; onlarınki de kesilir
func _azap_kancasi() -> void:
	var n := 0
	while is_inside_tree() and phase == "hooks":
		await get_tree().create_timer(randf_range(2.5, 4.5) if n > 0 else 1.2, false).timeout
		if not is_inside_tree() or phase != "hooks":
			return
		var a := _azap[n % 2]
		var z := clampf(carrack.to_local(a.global_position).z + randf_range(-1.0, 1.0), -7.2, 6.8)
		var ust := carrack.to_global(Vector3(-SeaBattle.RAIL_X - 0.08, SeaBattle.RAIL_TOP, z))
		await Olay.kanca_at(self, a, ust, 0.9, 2.4)
		if not is_inside_tree():
			return
		if phase == "hooks":
			Audio.sfx_at("kick_metal", a, -8.0, 1.5)
			var h := SeaBattle.hook_line(self, ust, galley.to_global(Vector3(SeaBattle.GALLEY_RAIL_X, DECK + 0.5, galley.to_local(a.global_position).z)))
			_hooks.append(h)
			_cut_later(h, randf_range(3.5, 6.0))
		n += 1


static func _length(path: Array) -> float:
	var l := 0.0
	for i in path.size() - 1:
		l += (path[i] as Vector3).distance_to(path[i + 1])
	return l


## Kadırganın yolu: düz gidiş, YAY_ACI derecelik yay, bordaya düz yanaşma. Eskiden üç keskin köşeydi: kadırga karakanın
## kıçında tek karede 159 derece dönüyor, içindeki oyuncu 8 m sıçrıyordu
func _yol() -> Array:
	var pts: Array = []
	for i in 25:
		var a := deg_to_rad(YAY_ACI) * (1.0 - i / 24.0)
		pts.append(carrack.to_global(Vector3(YAN_X - YAY_R + YAY_R * cos(a), 0, YAY_GERI + YAY_R * sin(a))))
	pts.append(carrack.to_global(Vector3(YAN_X, 0, 1.0)))
	pts.push_front(pts[0] + (pts[0] - pts[1]).normalized() * (YOL_BOY - _length(pts)))
	return pts


## Yolun d metresindeki nokta; uçların ötesi düz sürer
func _yer(d: float) -> Vector3:
	for i in _path.size() - 1:
		var a: Vector3 = _path[i]
		var b: Vector3 = _path[i + 1]
		var l := a.distance_to(b)
		if d <= l or i == _path.size() - 2:
			return a + (b - a) * (d / l)
		d -= l
	return _path[0]


func _place(n: Node3D, d: float) -> void:
	d = clampf(d, 0.0, _total)
	n.global_position = _yer(d) + Vector3(0, sin(_t * 1.3) * 0.05, 0)
	# Yön önündeki ve ardındaki 1,5 m'den: köşede sıçramaz; yolun sonunda karakaya paraleldir
	n.look_at(n.global_position + _yer(d + 1.5) - _yer(d - 1.5), Vector3.UP)


func _seat() -> void:
	player.eye_height = 1.15
	player.global_position = galley.to_global(Vector3(1.0, DECK + 0.05, 4.0))


## Güvertede bir yere kendi ayağıyla gider; oturaklara takılırsa kısa kararmayla konur
func _guvertede_yuru(yerel: Vector3, bak: Vector3) -> void:
	var h := galley.to_global(yerel)
	await Stage.walk_player(player, h, 0.0, bak, 3.0)
	if Vector2(player.global_position.x - h.x, player.global_position.z - h.z).length() > 0.9:
		await hud.fade_to(1.0, 0.25)
		player.global_position = h
		player.face(bak)
		await hud.fade_to(0.0, 0.25)


func _stand() -> void:
	player.pinned = false
	player.show_remote(true)             # ayağa kalkınca sağ el açık: kanca atar, eşya tutar (bölüm boyunca kapalıydı)
	player.eye_height = Player.EYE
	player.global_position = galley.to_global(Vector3(0.9, DECK + 0.05, 0.4))
	player.face(carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP, 0)))


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH29O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH29O_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	Audio.ambience("amb_shore_day")
	player.pinned = true
	player.show_remote(false)
	_seat()
	player.face(carrack.global_position + Vector3(0, 8.0, 0))
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# 1. Kürek: açılış sözleri oyuncu kürek çekerken (serbest) söylenir
	phase = "row"
	player.frozen = false
	meter.enabled = true
	hud.set_objective(tr("UI_OBJ29O_ROW"), carrack.global_position + Vector3(0, 6, 0))
	hud.say_chain([["SPK_NIHAT", "D29O_N_01"], ["SPK_BALTA", "D29O_B_01"], ["SPK_TOLGA", "D29O_T_01"], ["SPK_BALTA", "D29O_B_02"]])
	_kic_topu()
	if GameState.autotest:
		player.frozen = true         # test botu bakmaz: konuşan görüşte kalsın diye sözler bitene dek donuk
		while hud.chain_busy():
			await get_tree().process_frame
		player.frozen = false
	while _d < _total - 0.2:
		await get_tree().process_frame
	meter.enabled = false            # yanaştı: gösterge ve hedef kalkar, süren söz oturduğu yerde dinlenir
	hud.set_objective("")
	if hud.chain_busy():             # önü karakanın bordası: söz bitene dek tahtaya bakılıyordu
		_bak(balta.global_position + Vector3(0, 1.5, 0), 0.9)
	while hud.chain_busy():          # kürek sözler bitmeden biterse sonraki replik üst üste binmesin
		await get_tree().process_frame
	phase = "alongside"
	await hud.soz_akisi([["SPK_BALTA", "D29O_B_HOOK"]])
	player.frozen = true
	await _hooks_phase()
	await _climb()
	await _sultan()
	await _gun()
	await _wind()
	await _end_chapter()


## 2. Kanca: küpeşteye nişan al, E. Takılan kancanın ipi birkaç saniye sonra yukarıdan kesilir.
func _hooks_phase() -> void:
	# Kürekten kalkıp küpeşteye yürür (kararıp orada beliriyordu)
	if Stage.fast():
		_stand()
	else:
		player.pinned = false
		player.show_remote(true)
		create_tween().tween_property(player, "eye_height", Player.EYE, 0.5).set_trans(Tween.TRANS_SINE)
		await _guvertede_yuru(Vector3(0.9, DECK + 0.05, 0.4), carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP, 0)))
	phase = "hooks"
	player.frozen = false
	hud.bark("SPK_TOLGA", "D29O_T_HOOK", 3.0)
	for n: Node in _tascilar:
		n.call("surdur")
	if not Stage.fast():
		_azap_kancasi()
	var t := 0.0
	var auto := 0.0
	var tas_soz := false
	_update_hook_objective()
	while hooks_caught < HOOK_GOAL and t < HOOK_TIME:
		await get_tree().process_frame
		if get_tree().paused:           # duraklatmada kanca süresi akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		_hook_cd -= dt
		# İlk nişan alan taşçıda ne yapılacağı bir kez söylenir
		if not tas_soz and _tascilar.any(func(n: Node) -> bool: return float(n.call("bana_nisan")) > 0.2):
			tas_soz = true
			hud._toast(tr("UI_29O_TAS"), Color("ffd27a"), 2.4)
		if GameState.autotest:
			auto -= dt
			if auto <= 0.0 and GameState.autotest_variant != "lose":
				auto = 1.6
				# Bot küpeştenin bir noktasına bakar ve atar (her üç atıştan biri suya)
				var z := -5.0 + (hooks_thrown % 5) * 2.4
				var aim := carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.CARRACK_DECK + 0.9, z))
				if hooks_thrown % 3 == 2:
					aim += Vector3(0, 7.0, 0)
				player.face(aim)
				_throw()
			elif GameState.autotest_variant == "lose" and t > 4.0:
				break
		elif Input.is_action_just_pressed("interact") and not player.frozen:
			_throw()
	phase = "hooks_son"
	hud.set_prompt("")
	for n: Node in _tascilar:
		n.call("dur")
	while _ucan > 0:                 # süre dolarken havada olan kanca da sayılır (hedefi geri getiriyor, söz eski sayıyla seçiliyordu)
		await get_tree().process_frame
	hud.set_objective("")
	# Hiç kanca tutmadıysa "bu iplere ne oluyor" denmez (ortada ip yoktu)
	await hud.soz_akisi([["SPK_BALTA", "D29O_B_HOOKS_OK" if hooks_caught >= 3 else ("D29O_B_HOOKS_BAD" if hooks_caught > 0 else "D29O_B_HOOKS_NONE")]])
	player.frozen = true


func _update_hook_objective() -> void:
	hud.set_objective(tr("UI_OBJ29O_HOOK") % [hooks_caught, HOOK_GOAL], carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP, 0)))


func _throw() -> void:
	if _hook_cd > 0.0:
		return
	_hook_cd = 1.2
	hooks_thrown += 1
	_ucan += 1
	Audio.sfx("whoosh_fly", -10.0, 1.4)
	player.hand_gesture("throw")         # atan el (atış jesti yoktu)
	var c := player.camera
	var from := c.global_position
	var to := from - c.global_transform.basis.z * HOOK_REACH
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [player.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty() and (r["collider"] as Node).has_meta("rail"):
		var top: Vector3 = r["position"]
		top.y = maxf(top.y, carrack.to_global(Vector3(0, SeaBattle.RAIL_TOP, 0)).y - 0.1)
		var bottom := galley.to_global(Vector3(SeaBattle.GALLEY_RAIL_X, DECK + 0.5, galley.to_local(top).z))
		await _fly_hook(c.global_transform * Vector3(0.2, -0.2, -0.5), top)     # kanca elden küpeşteye uçar
		var h := SeaBattle.hook_line(self, top, bottom)      # burgulu ip küpeşteden kadırganın küpeştesine (yayma P3)
		_hooks.append(h)
		hooks_caught += 1
		Audio.sfx("kick_metal", -8.0, 1.6)
		_update_hook_objective()
		_cut_later(h, randf_range(3.5, 6.0))
		# Baltacının dibine düşen kanca onu ürkütür: kesmekte olduğu ip biraz daha tutar
		for b in _baltali:
			if is_instance_valid(b) and b.activity == "chop" and b.global_position.distance_to(top) < 1.9:
				b.activity = ""
				b.emote("surprise")
				hud._toast(tr("UI_29O_BALTACI"), Color("9fe08a"), 2.0)
		if hooks_caught == 2:      # yukarıdakiler sıkışınca taş sıklaşır
			for n: Node in _tascilar:
				n.set("bekle", Vector2(1.6, 3.2))
	else:
		# Iska: kanca suya
		var iska := _iska(from, -c.global_transform.basis.z, r)
		var splash: Vector3 = iska[1]
		await _fly_hook(c.global_transform * Vector3(0.2, -0.2, -0.5), iska[0], splash)
		Vfx.water_entry(self, splash, 0.0, 0.4)       # kanca suya: halka ve damla (toz bulutu çıkıyordu; yayma P3)
		Audio.sfx("splash", -8.0, 1.2)
		hud.bark("SPK_BALTA", "D29O_B_MISS", 2.0)
	_ucan -= 1


## Tutmayan kancanın yolu: [vardığı nokta, suya düştüğü yer]. Bordaya çarpan ya da küpeşteyi aşan atış geri düşer, iki
## teknenin arasındaki suya iner (gövde ağının çarpışması yok: kanca bordadan geçip geminin içinde kayboluyordu).
## Boşa atılan kanca açığa düşer.
func _iska(from: Vector3, dir: Vector3, r: Dictionary) -> Array:
	var k := carrack.to_local(from)
	var y := carrack.global_transform.basis.inverse() * dir
	if y.x > 0.02 and k.x < -3.8:
		var p := k + y * ((-3.8 - k.x) / y.x)
		if absf(p.z) < 11.5 and p.y > 0.2:
			if p.y < SeaBattle.RAIL_TOP:
				Audio.sfx("footstep_wood", -8.0, 0.7)      # bordaya çarpan demir
			p.y = minf(p.y, SeaBattle.RAIL_TOP + 1.6)
			var ara := carrack.to_global(Vector3(-3.5, 0, p.z))
			return [carrack.to_global(p), Vector3(ara.x, 0.1, ara.z)]
	var son: Vector3 = from + dir * HOOK_REACH if r.is_empty() else r["position"]
	if dir.y < 0.0:                    # aşağı atılan kanca suya değdiği yerde kalır
		son = from + dir * minf(from.distance_to(son), (0.1 - from.y) / dir.y)
	var g := galley.to_local(son)
	if absf(g.x) < 2.3 and absf(g.z) < 12.5:      # kendi kadırgamızın üstü: en yakın bordadan suya
		g.x = 2.3 if g.x >= 0.0 else -2.3
		son = galley.to_global(g)
	son.y = 0.1
	return [son, son]


## Atılan kanca: elden hedefe yay çizerek uçar (eskiden hedefte anında beliriyordu). su: hedefe çarpıp oradan düştüğü yer.
## el: ipin alt ucu (uçuşun 0..1 anından yere); boşsa oyuncunun eli
func _fly_hook(from: Vector3, to: Vector3, su := Vector3.INF, el := Callable()) -> void:
	var m := Node3D.new()
	add_child(m)
	m.global_position = from
	Props.cyl(m, 0.02, 0.18, Vector3.ZERO, Color("4a4a50"), Vector3.ZERO, 5)
	for k in 3:
		Props.cyl(m, 0.012, 0.12, Vector3(0, -0.08, 0), Color("4a4a50"), Vector3(55, k * 120, 0), 4)
	Props.strip_outlines(m)
	var dur := 0.05 if GameState.autotest and not GameState.pace else 0.4
	var mid := from.lerp(to, 0.5) + Vector3(0, 1.2, 0)
	# Kancanın ardından ip elden açılır (yayma P3): elden çıkan parça kameranın önünde ve altında, yuvarlak kesitli
	var line := _rope_pool(self, 8, 0.014)      # sarkık ip: 9 nokta = 8 parça (ağ bir kez kurulur, kare başı yalnız Transform3D)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		if is_instance_valid(m):
			m.global_position = from.lerp(mid, k).lerp(mid.lerp(to, k), k)
			m.rotation.x += 0.4
			var hand: Vector3 = el.call(k) if el.is_valid() else player.camera.global_transform * Vector3(0.14, -0.3, -0.55)
			var pts: Array = Stage.sag_points(hand, m.global_position, 0.1 + 0.4 * k, 8)
			_rope_set(line, pts), 0.0, 1.0, dur)
	if su != Vector3.INF and su.distance_to(to) > 0.2:
		tw.tween_method(func(k: float):
			if is_instance_valid(m):
				m.global_position = Vector3(lerpf(to.x, su.x, k), lerpf(to.y, su.y, k * k), lerpf(to.z, su.z, k))
				m.rotation.x += 0.2
				_rope_set(line, Stage.sag_points(player.camera.global_transform * Vector3(0.14, -0.3, -0.55), m.global_position, 0.5, 8)), 0.0, 1.0, dur)
	await tw.finished
	m.queue_free()
	for seg: MeshInstance3D in line:
		seg.queue_free()


## Yukarıdan balta: ip kopar, kanca suya
func _cut_later(h: Node3D, secs: float) -> void:
	if Stage.fast():
		await get_tree().create_timer(secs, false).timeout
		if is_instance_valid(h):
			_kes(h)
		return
	await get_tree().create_timer(maxf(secs - 3.0, 0.4), false).timeout
	# Boştaki en yakın baltacı ipin başına gelir, dört beş vuruşta keser
	var k: Person = null
	var son := 6.0
	while is_instance_valid(h) and not h.has_meta("kesildi") and son > 0.0:
		k = null
		for b in _baltali:
			if is_instance_valid(b) and not b.has_meta("gun_down") and not _kesen.values().has(b):
				if k == null or b.global_position.distance_to(h.global_position) < k.global_position.distance_to(h.global_position):
					k = b
		if k != null:
			break
		await get_tree().create_timer(0.3, false).timeout
		son -= 0.3
	if not is_instance_valid(h) or h.has_meta("kesildi"):
		return
	if k != null:
		_kesen[h] = k
		var y := carrack.to_local(h.global_position)
		await Stage.approach(k, carrack.to_global(Vector3(k.position.x, k.position.y, clampf(y.z, -7.0, 6.8))), 0.0, 2.4)
		var vur := 0
		while is_instance_valid(h) and not h.has_meta("kesildi") and is_instance_valid(k) and not k.has_meta("gun_down") and vur < 3:
			k.face_toward(h.global_position)
			if k.activity != "chop":
				await get_tree().create_timer(0.0 if vur == 0 else 1.3, false).timeout      # ürktüyse toparlanır
				if not is_instance_valid(k):
					break
				k.activity = "chop"
			await get_tree().create_timer(0.55, false).timeout
			Audio.sfx_at("pick_tap", h if is_instance_valid(h) else carrack, -6.0, randf_range(0.8, 1.0))
			vur += 1
		if is_instance_valid(k) and k.activity == "chop":
			k.activity = ""
		_kesen.erase(h)
	if is_instance_valid(h):
		_kes(h)


func _kes(h: Node3D) -> void:
	if h.has_meta("kesildi"):
		return
	h.set_meta("kesildi", true)
	Audio.sfx("pick_tap", -6.0, 0.8)
	SeaBattle.cut_hook(h)        # kopan ip kadırgadan sarkar, kanca suya (yayma P3; anında siliniyordu)


## 3. İpten tırmanma: yukarıdan kova dolusu su ve bir taş. Tolga kadırgaya geri düşer.
func _climb() -> void:
	phase = "climb"
	var foot := galley.to_global(Vector3(1.2, DECK + 0.05, 0.4))
	var up := carrack.to_global(Vector3(-SeaBattle.RAIL_X - 0.45, 3.0, 0.4))
	var bakis := carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP + 1.0, 0.4))
	var rail_pt := carrack.to_global(Vector3(-SeaBattle.RAIL_X - 0.1, SeaBattle.RAIL_TOP, 0.4))
	# İpin alt ucu kadırganın küpeştesindeki halkada (oyuncunun 0,55 m önü): düşerken ip kameranın önünden geçer,
	# içinden değil (yayma P3 düzeltme turu: alt uç ayağın dibindeydi, düşüşte ip kameranın yanında krem şeritti)
	var low_pt := galley.to_global(Vector3(SeaBattle.GALLEY_RAIL_X, DECK + 0.5, 0.4))
	for h in _hooks:
		if is_instance_valid(h):
			_kes(h)
	if hooks_caught < 3:
		# "Bir ip kaldı": Baltaoğlu'nun kendi kancası oyuncunun gözü önünde tutar (söz, ortada hiç ip yokken söyleniyordu)
		player.face(bakis)
		var bel := balta.to_global(Vector3(-0.5, 1.4, 1.2))
		Audio.sfx("whoosh_fly", -10.0, 1.3)
		await _fly_hook(bel, rail_pt, Vector3.INF, func(k: float) -> Vector3: return bel.lerp(low_pt, smoothstep(0.4, 1.0, k)))
		Audio.sfx("kick_metal", -8.0, 1.6)
	var hook := SeaBattle.hook_line(self, rail_pt, low_pt, 0.0)
	if hooks_caught < 3:
		await get_tree().create_timer(0.5, false).timeout      # tutan ip görülsün; sonra konuşana dönülür
	if hooks_caught >= 3 or GameState.autotest:
		player.face(balta.global_position + Vector3(0, 1.5, 0))      # konuşan Baltaoğlu kadrajda (karakanın bordası vardı)
	if not GameState.autotest:
		player.frozen = false
	await hud.soz_akisi([["SPK_BALTA", "D29O_B_CLIMB" if hooks_caught >= 3 else "D29O_B_CLIMB_FEW"], ["SPK_TOLGA", "D29O_T_CLIMB"]])
	player.frozen = true
	# İpin dibine yürür (kanca atarken pruvaya giden oyuncu tek karede 9 m kayıyordu)
	await Stage.walk_player(player, foot, 0.0, bakis)
	player.pinned = true
	if not Stage.fast():
		var yanas := create_tween()
		yanas.tween_property(player, "global_position", foot, maxf(0.15, player.global_position.distance_to(foot) / 3.0))
		await yanas.finished
	player.global_position = foot
	player.face(bakis)
	# Tırmanırken iki el ipte (yayma P3): kameranın önündeki parça yuvarlak kesitli, dış çizgisiz ip; küpeşteden üst
	# yumruğa, alt yumruğa, oradan kadırganın güvertesine
	hook.get_node("Line").visible = false
	var line := _rope_pool(hook, 3, CLIMB_ROPE_R)      # küpeşte → üst yumruk → alt yumruk → halka: 3 parça
	_rope_set(line, [rail_pt, low_pt])
	# El üstüne el (ortak tırmanma döngüsünün ip sürümü): 2,2 sn'de dört çekiş; her çekişte alttaki el ipi bırakıp öbürünün
	# üstüne uzanır ve tutar, tutan el gövde yükseldikçe görüşte aşağı kayar (ipte yerinde kalır). İki el hep ipte.
	var on_rope := func(k: float) -> void:
		var c := player.camera
		var a := c.to_local(rail_pt)
		var b := c.to_local(low_pt)
		var cyc := k * 4.0
		var f := cyc - floorf(cyc)
		var hi := lerpf(-0.18, -0.02, smoothstep(0.1, 0.8, f))      # uzanan el: alttan üste
		var lo := lerpf(-0.02, -0.18, f)                            # tutan el: gövde yükseldikçe aşağı
		var left_up := int(cyc) % 2 == 0
		var ly := hi if left_up else lo
		var ry := lo if left_up else hi
		var lp := a.lerp(b, clampf((a.y - ly) / maxf(a.y - b.y, 0.01), 0.0, 1.0))
		var rp := a.lerp(b, clampf((a.y - ry) / maxf(a.y - b.y, 0.01), 0.0, 1.0))
		player.hold_both(lp + Vector3(-0.03, 0, 0), rp + Vector3(0.03, 0, 0))
		var fl: Vector3 = player.free_rig.socket.global_position if player.free_rig and player.free_rig.socket else c.to_global(lp)
		var fr: Vector3 = player.rig.socket.global_position if player.rig and player.rig.socket else c.to_global(rp)
		var upv := c.global_transform.basis.y * 0.035      # avucun ortası
		_rope_set(line, [rail_pt, fr + upv, fl + upv, low_pt] if ry >= ly else [rail_pt, fl + upv, fr + upv, low_pt])
	# Dört çekiş, her biri E ile (baştan sona seyrediliyordu). Basmayan oyuncuyu Tolga bekletmez, kendisi çeker
	var cekis := 0                # başlanan çekiş
	var f := 1.0                  # o çekişin 0..1'i
	var bos := 0.0
	var bas := false
	var bekle := CEKIS_BEKLE
	on_rope.call(0.0)
	hud.set_prompt(tr("UI_PROMPT44_CLIMB"))
	while cekis < 4 or f < 1.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		bas = bas or Input.is_action_just_pressed("interact")
		if f >= 1.0:
			bos += dt
			if bas or bos >= bekle or GameState.autotest:
				bekle = CEKIS_BEKLE if bas else 0.15
				cekis += 1
				if cekis in [2, 3] and not Stage.fast():
					_yandan_tas(cekis, rail_pt)
				f = 0.0
				bos = 0.0
				bas = false
				Audio.sfx("cloth", -12.0, 0.8)
		if f < 1.0:
			f = minf(f + dt / CEKIS_T, 1.0)
		var kk := (maxi(cekis - 1, 0) + (smoothstep(0.0, 1.0, f) if cekis > 0 else 0.0)) / 4.0
		player.global_position = foot.lerp(up, kk)
		on_rope.call(kk)
	hud.set_prompt("")
	# Yukarıda bir yüz (küpeşteden eğilen bir Cenevizli), devrilen bir kova (su), düşen bir taş: "Yukarıda bir kova vardı. Sonra bir taş vardı."
	var rail := carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP, 0.4))
	# G38: yüz çıplak bir küreydi; şimdi o yerdeki tayfa küpeşteden aşağı eğiliyor
	var egilen: Person = null
	for c: Node in carrack.get_meta("crew", []):
		var cp := c as Person
		if cp and cp.position.x < 0.0 and cp.rig and cp.visible and (egilen == null or absf(cp.position.z - 0.4) < absf(egilen.position.z - 0.4)):
			egilen = cp
	if egilen:
		egilen.rig.activity = "lean_down"
	var bucket := Node3D.new()
	add_child(bucket)
	Props.cyl(bucket, 0.14, 0.3, Vector3.ZERO, Color("6a4a2c"))
	EsyaModel.k38(bucket, "esya_kova", {"e": EsyaModel._DUZ_E, "k": Vector3(0, 1, 0), "y": "merkez"})
	bucket.global_position = rail + Vector3(0.4, 0.15, 0.2)
	var stone := EsyaModel.tas(self, 0.16, Vector3.ZERO, Vector3(1.0, 0.8, 1.1), Color("6a6a6a"))
	stone.global_position = rail + Vector3(0.2, 0.9, 0.5)
	var tip := create_tween()
	tip.tween_property(bucket, "rotation:z", deg_to_rad(80.0), 0.35)
	var drop := create_tween()
	drop.tween_interval(0.2)
	drop.tween_property(stone, "global_position", stone.global_position + Vector3(0.8, -6.0, 0.0), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	get_tree().create_timer(1.8, false).timeout.connect(func():
		if is_instance_valid(egilen) and egilen.rig and egilen.rig.activity == "lean_down":
			egilen.rig.activity = ""
		for n: Node3D in [bucket, stone]:
			if is_instance_valid(n):
				n.queue_free())
	Audio.sfx("splash", -2.0, 0.9)
	Vfx.steam(self, up + Vector3(0, 1.6, 0), false, 2.0)
	Fx.trauma(0.5)
	climbed = true
	await get_tree().create_timer(0.5, false).timeout
	player.release_both()            # taş isabet eder: eller ipten kayar
	Audio.sfx("land_thud", -2.0)
	# Düşüş: eller ipten kayar, ip gerilip kameranın önünde (en az 25 cm) kalır, ince kesit
	var fall := create_tween()
	fall.tween_property(player, "global_position", foot, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.parallel().tween_method(func(_k: float):
		_rope_set(line, _rope_clear([rail_pt, low_pt], player.camera, 0.3)), 0.0, 1.0, 0.45)
	await fall.finished
	Fx.trauma(0.6)
	for seg: MeshInstance3D in line:
		seg.queue_free()
	hook.get_node("Line").visible = true
	_kes(hook)                       # yukarıdakiler son ipi de keser (gözün önünde bir anda siliniyordu)
	_stand()
	player.frozen = false
	await hud.soz_akisi([["SPK_TOLGA", "D29O_T_FELL"], ["SPK_NIHAT", "D29O_N_FELL"]])


## Tırmanırken yukarıdan atılan taş Tolga'nın yanından geçer, aşağıda iki teknenin arasına düşer
func _yandan_tas(n: int, ust: Vector3) -> void:
	var yan := carrack.global_basis.z.normalized() * (0.75 if n == 2 else -0.6)
	var tas := EsyaModel.tas(self, 0.15, Vector3.ZERO, Vector3(1.0, 0.8, 1.1), Color("6a6a6a"))
	var a := ust + yan + Vector3(0, 0.6, 0)
	tas.global_position = a
	var son := Vector3(a.x, 0.05, a.z) - carrack.global_basis.x.normalized() * 0.35
	Audio.sfx("whoosh_fly", -8.0, 0.9)
	var tw := create_tween()
	tw.tween_property(tas, "global_position", son, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if not is_instance_valid(tas):
		return
	tas.queue_free()
	Vfx.water_entry(self, son, 0.0, 0.5)
	Audio.sfx("splash", -8.0, 1.1)
	player.shake(0.2)


## Tırmanış ipinin kesiti (m): elden aşağı inen parça kameraya 35-50 cm'de kalıyor, 0,017'de alt köşede kalın krem şeritti
const CLIMB_ROPE_R := 0.012


## İp parçaları (tırmanışta ve kanca uçuşunda ip her karede yeniden kurulmuyordu: nokta kayması 5 mm korumasını aşıyordu):
## birim boy (−z yönünde 1 m) yuvarlak kesitli tek silindir ağı yarıçap başına bir kez kurulur; her ip parçası bu ağı paylaşır
## ve kare başı yalnız Transform3D ile (uzunluk = z ölçeği) yerleşir. Ağ kurma çağrısı kare sayısından bağımsız.
var _seg_meshes := {}


func _seg_mesh(r: float) -> ArrayMesh:
	if not _seg_meshes.has(r):
		_seg_meshes[r] = ThraceRoad.tube_mesh([Vector3.ZERO, Vector3(0, 0, -1)], r, Color("c8a878"))
	return _seg_meshes[r]


## n parçalık ip havuzu: dünya uzayında (top_level), dış çizgisiz yuvarlak kesit, yürüme/çarpışma ağı değil
func _rope_pool(parent: Node, n: int, r: float) -> Array:
	var segs: Array = []
	for i in n:
		var mi := MeshInstance3D.new()
		mi.set_meta("no_walk", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = ThraceRoad.tube_material()
		mi.mesh = _seg_mesh(r)
		parent.add_child(mi)
		mi.top_level = true
		mi.visible = false
		segs.append(mi)
	return segs


## İpi noktalar boyunca yerleştirir: pts.size()−1 parça kullanılır, fazlası gizlenir
func _rope_set(segs: Array, pts: Array) -> void:
	for i in segs.size():
		var mi: MeshInstance3D = segs[i]
		if not is_instance_valid(mi):
			continue
		var d: Vector3 = (pts[i + 1] - pts[i]) if i + 1 < pts.size() else Vector3.ZERO
		var ln := d.length()
		if ln < 0.001:
			mi.visible = false
			continue
		var zu := -d / ln           # ağın −z yönü ipin yönüne gelir
		var xu := zu.cross(Vector3.UP if absf(zu.y) < 0.95 else Vector3.RIGHT).normalized()
		mi.global_transform = Transform3D(Basis(xu, zu.cross(xu), zu * ln), pts[i])
		mi.visible = true


## İki uçlu ip kameraya min'den yakın geçiyorsa, en yakın noktasında kameranın önüne doğru itilir (üç noktalı ip).
func _rope_clear(ends: Array, cam: Camera3D, min_d: float) -> Array:
	var a: Vector3 = ends[0]
	var b: Vector3 = ends[1]
	var e := cam.global_position
	var ab := b - a
	var t := clampf((e - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.05, 0.95)
	var q := a + ab * t
	var off := q - e
	if off.length() >= min_d:
		return ends
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var push := off + fwd * min_d
	push = push.normalized() * min_d
	return [a, e + push, b]


## 4. Sultan kıyıdan atını denize sürer. Tespit karesi.
func _sultan() -> void:
	phase = "sultan"
	if Stage.fast():
		player.face(sultan.global_position + Vector3(0, 1.8, 0))    # "Kıyıya bakın!" denirken kıyı kadrajda
	else:
		_bak(sultan.global_position + Vector3(0, 1.8, 0), 0.7)
	hud.soz_akisi([["SPK_BALTA", "D29O_B_SHORE"]])
	var target := Node3D.new()
	sultan.add_child(target)
	target.position = Vector3(0, 1.6, 0)
	var t := 0.0
	var girdi := false
	player.frozen = false
	hud.set_objective(tr("UI_OBJ29O_PHOTO"), sultan, 4.5)      # işaret Sultan'la birlikte suya iner, vizörde üstünü örtmez
	cam = TespitCam.new(player, hud, target, "siege29o")
	hud.add_child(cam)
	cam.max_dist = 80.0
	cam.cone_deg = 12.0
	cam.taken.connect(func(path: String): _photo = path)
	var suda := -1.0           # makinenin açıldığı an: at suya girince (29'daki gibi; kumsaldaki kare de başarımı açıyordu)
	while (not cam.done or t < suda + 2.0) and t < (14.0 if GameState.autotest else 40.0):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		SeaBattle.ride_in(horse, t / 6.0)
		if suda < 0.0 and (horse.position.y < -0.6 or t > 8.0):      # suya inemezse 8. saniyede yine açılır
			suda = t
			cam.start()
		if not girdi and (SeaBattle.denizde(horse) or t > 8.0):      # atın ayağı suya değince
			girdi = true
			Vfx.splash(self, Vector3(horse.position.x, 0.1, horse.position.z - 1.0), 1.2)
			hud.bark("SPK_FATIH", "D29O_F_SEA", 4.0)
	SeaBattle.ride_in(horse, 1.0)
	cam.stop()
	if _photo != "":
		GameState.bump_stat("horse_sea", 1, true)
	hud.set_objective("")
	await hud.soz_akisi([["SPK_TOLGA", "D29O_T_SULTAN"], ["SPK_NIHAT", "D29O_N_SULTAN"]])


## 5. Güvertedeki tayfaya tüfek
func _gun() -> void:
	phase = "gun"
	if Stage.fast():
		player.face(balta.global_position + Vector3(0, 1.5, 0))
	else:
		_bak(balta.global_position + Vector3(0, 1.5, 0), 0.5)
	var tufek := Handover.tufek_goster(balta)      # "Al şunu" derken tüfek Baltaoğlu'nun elinde
	await hud.soz_akisi([["SPK_BALTA", "D29O_B_GUN"]])
	player.frozen = true
	await Handover.hand_rifle(self, player, balta, tufek)
	# Bordanın dibinden küpeştenin ardı görünmez: tüfekle kadırganın öbür bordasına çekilir (yukarıyı oradan görür)
	if Stage.fast():
		player.global_position = galley.to_global(Vector3(-1.0, DECK + 0.05, 0.4))
		player.face(carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP + 0.8, 0)))
	else:
		await _guvertede_yuru(Vector3(-1.0, DECK + 0.05, 0.4), carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP + 0.8, 0)))
	var crew: Array = (carrack.get_meta("crew") as Array).filter(func(p): return p.position.x < 0.0)
	for n: Node in _tascilar:            # kafa çıkaran taş atıyor: vurulan susar
		if not GameState.autotest:
			n.call("surdur")
	var res: Dictionary = await GunRange.run(self, hud, player, {"targets": crew, "shots": 4, "limit": 24.0,
		"objective": tr("UI_OBJ29O_GUN") % 4, "look": carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP + 0.6, 0)),
		"son_soz": func(n: int) -> void: await hud.say_chain([["SPK_TOLGA", "D20_T_GUN_GOOD" if n >= 2 else "D29O_T_GUN_BAD"]])})      # tüfek daha eldeyken
	gun_shots = res["shots"]
	gun_hits = res["hits"]
	for n: Node in _tascilar:
		if is_instance_valid(n):
			n.call("dur")
	player.frozen = false


## 6. Akşam rüzgârı: yelkenler kıpırdar; kısa kararmada akşam olur, gemiler zincirin hemen dışına gelir, kadırgalar geride
## kalır. Zincirin önlerindeki parçası suya iner, dört gemi yelkenle içeri süzülür (_process → _gemiler); sözler o sırada.
func _wind() -> void:
	phase = "wind"
	var ruzgar := create_tween().set_parallel(true)
	if not Stage.fast():
		_bak(carrack.to_global(Vector3(-1.0, 10.5, -1.0)), 0.6)      # "Yelkenler kıpırdıyor"
	ruzgar.tween_method(func(k: float):
		for s in ships:
			SeaBattle.fill_sails(s, k), 0.0, 0.3, 2.4).set_trans(Tween.TRANS_SINE)
	await hud.soz_akisi([["SPK_TOLGA", "D29O_T_WIND"]])
	player.frozen = true
	await hud.fade_to(1.0, 0.3)
	ruzgar.kill()
	SeaBattle.make_dusk(walls)
	filo.position = FILO_FINAL
	_zincir = SeaBattle.zincir_kapisi(walls, 133.0, 172.0)
	var eski := carrack.global_transform
	var yeni := Transform3D(Basis(Vector3.UP, -PI * 0.5), YOL_BAS)
	for s in ships:
		var yerel := eski.affine_inverse() * s.global_transform
		if s == tahil:
			yerel.origin = TAHIL_FINAL
		s.global_transform = yeni * yerel
		_giris_yer.append(s.global_position)
	# Tolga iskelede oturakların arasında, Baltaoğlu sancak küpeştesinde: önlerinden dört gemi geçip gider
	player.pinned = true
	player.global_position = galley.to_global(Vector3(-1.0, DECK + 0.05, 0.4))
	balta.position = Vector3(0.9, DECK, 3.2)
	balta.look_target = carrack
	player.face(Vector3(105.0, 5.0, 152.0))
	player.frozen = false            # yerinde durur ama başını çevirebilir (9 sn kilitli bakıyordu)
	_giris = 0.0
	Audio.sfx("whoosh_fly", -4.0, 0.6)
	await hud.fade_to(0.0, 0.4)
	Audio.sfx("kick_metal", -6.0, 0.5)
	await hud.soz_akisi([["SPK_BALTA", "D29O_B_END"], ["SPK_TOLGA", "D29O_T_END", func(): balta.look_target = player], ["SPK_NIHAT", "D29O_N_END"]])
	while _giris < 5.0:              # sözleri geçen oyuncu da gemilerin zinciri aştığını görür
		await get_tree().process_frame
	player.frozen = true
	_outcome = "29O.1" if hooks_caught >= 3 else "29O.2"
	Siege.record(29, _photo, "SIEGE_NOTE_29O_%s" % _outcome.split(".")[1])


## Dört geminin zincirden girişi (t: saniye)
func _gemiler(t: float) -> void:
	var k := smoothstep(0.0, 1.0, t / GIRIS_T)
	for i in ships.size():
		SeaBattle.fill_sails(ships[i], clampf(0.3 + t / 2.0, 0.0, 1.0))
		ships[i].global_position = (_giris_yer[i] as Vector3) + (YOL_SON - YOL_BAS) * k
	if _zincir:
		_zincir.position.y = -3.6 * smoothstep(0.3, 2.2, t)


## Oyuncunun başı noktaya yumuşakça döner
func _bak(nokta: Vector3, sn: float) -> void:
	var to := nokta - player.global_position
	var yaw := player.rotation.y + wrapf(atan2(-to.x, -to.z) - player.rotation.y, -PI, PI)
	var tw := player.create_tween().set_parallel(true)
	tw.tween_property(player, "rotation:y", yaw, sn).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player.camera, "rotation:x", atan2(to.y - player.eye_height, Vector2(to.x, to.z).length()), sn).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_t += delta
	if _giris >= 0.0 and _giris < GIRIS_T:
		_giris = minf(_giris + delta, GIRIS_T)
		_gemiler(_giris)
	if phase == "row":
		var target := (2.4 + 4.4 * meter.speed_factor()) if meter.enabled else 0.6
		# Geri tuşu: küreği suda tutar, kadırga ağırlaşır (kıç topunun güllesi öne düşer)
		var tut := meter.enabled and not player.frozen and not GameState.autotest and Input.is_action_pressed("move_back")
		_islak = maxf(_islak - delta, 0.0)
		if tut or _islak > 0.0:
			target = 0.5
		_speed = move_toward(_speed, target, delta * (4.5 if tut else 1.5))
		_d = minf(_d + _speed * delta, _total)
		if Input.is_action_just_pressed("jump") and not player.frozen:
			meter.press()
		_place(galley, _d)
		_seat()
	# Kürek başında sol el kürekte (kürek hayalet kürekçiyle kendi kendine çekiliyordu)
	var phs: Array = galley.get_meta("phantoms", []) if galley else []
	if phase != "climb":                 # tırmanışta iki el ipte (hold_both sol eli kendisi yazar)
		player.oar_hold(phs[0] if phase in ["intro", "row"] and not phs.is_empty() else null)
	SeaBattle.row_oars(galley, meter.phase if meter.enabled else fmod(_t * 0.3, 1.0), meter.enabled)
	if phase == "hooks" and not player.frozen:
		hud.set_prompt(tr("UI_PROMPT29O_HOOK") if _hook_cd <= 0.0 else "")


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(29, _outcome)
	await Siege.show_page(hud, 29)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(29)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW29O_TITLE")
	c.nodes = [
		{"id": "row", "key": "FLOW29O_ROW", "pos": Vector2(0.5, 0.12)},
		{"id": "29O.1", "key": "FLOW_29O_1", "pos": Vector2(0.3, 0.34), "outcome": true},
		{"id": "29O.2", "key": "FLOW_29O_2", "pos": Vector2(0.7, 0.34), "outcome": true},
		{"id": "wind", "key": "FLOW29O_WIND", "pos": Vector2(0.5, 0.56)},
	]
	c.edges = [["row", "29O.1"], ["row", "29O.2"], ["29O.1", "wind"], ["29O.2", "wind"]]
	for k in ["row", _outcome, "wind"]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH29O_STATS") % [hooks_caught, hooks_thrown, gun_hits, gun_shots, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	c.footer_lines.insert(0, Grade.finish("29o"))
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "29O.1", "lose": "29O.2"}.get(v, "29O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("29", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and climbed
	ok = ok and gun_shots >= 3 and gun_hits >= 1
	if v != "lose":
		ok = ok and hooks_caught >= 3 and hooks_thrown > hooks_caught
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s foto=%s)" % [expected, _outcome, not page.is_empty(), cam != null and cam.done])
	print("AUTOTEST %s chapter=29o variant=%s outcome=%s hooks=%d/%d gun=%d/%d" % ["PASS" if ok else "FAIL", v, _outcome,
		hooks_caught, hooks_thrown, gun_hits, gun_shots])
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
	_d = _total
	_place(galley, _d)
	_stand()
	await get_tree().create_timer(0.6, false).timeout
	await _shot_png("c29o_01_rail.png")
	SeaBattle.ride_in(horse, 1.0)
	player.face(sultan.global_position + Vector3(0, 1.8, 0))
	await _shot_png("c29o_02_sultan.png")
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = galley.to_global(Vector3(-13.0, 8.0, 15.0))
	cv.look_at(galley.to_global(Vector3(3.0, 3.5, -2.0)), Vector3.UP)
	cv.fov = 50.0
	cv.make_current()
	await get_tree().create_timer(0.3, false).timeout
	await _shot_png("c29o_cover.png")
	get_tree().quit()
