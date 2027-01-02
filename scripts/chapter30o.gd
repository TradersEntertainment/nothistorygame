extends Node3D
## Bölüm 30 (Osmanlı tarafı) — Blakherna (Tolga · 12 Mayıs 1453, gece yarısı, saray önündeki sur).
##
## O gece Osmanlılar Blakherna sarayı önündeki tek sura büyük bir gece hücumu yaptı; İmparator bizzat geldi ve hücum
## püskürtüldü. Tolga Zağanos Paşa'nın askerleriyle:
##   1. merdiveni ekipçe sura taşı (karanlıkta, surdan ok yağar)
##   2. merdiveni daya, tırman: taş düşerken dur, sonra çık (26o'daki merdiven)
##   3. sur yolunda dövüş (WaveRunner, iki dalga; kuleden bir tüfekçi)
##   4. geri çekilme borusu: muhafızlar sur yolunda üstümüze yürür; merdivene koşup panikle inilir (merdiveni iterler:
##      yetişilmezse merdivenle birlikte devrilip çalıya uçulur). Sur dibinde yaralı bir azap; sırtına al, ateşlerin
##      hizasına getir
##   Tespit: sur yolunda meşalelerin arasında İmparator.
##   30O.1 Sur yolunda tutunuldu, düzenli çekilindi · 30O.2 Sur yolundan atıldın, yaralıyı yine getirdin
## Kaza rotası (30O.2, Dallanma v3 §3): gece yarısından sonra surun dibinde ölüler toplanırken bir Rum çıkışı topal
## kâtibi yakalar; Grant tercüman ister. Sıradaki sayfa Lağım (21), Bizans tarafında, esir olarak (Siege.DETOUR).
##   --autotest[=lose|sprint|kuledus]   (varsayılan: 30O.1, merdivenle devrilir; sprint: koşarak iner, merdiven boş
##   devrilir; kuledus: dalgalar kazanılır, yalnız kuledeki düello kaybedilir)

const SapTut := preload("res://scripts/npc/sap_tut.gd")
const KolunaGir := preload("res://scripts/npc/koluna_gir.gd")
const Yerde := preload("res://scripts/player/yerde.gd")
const YereYatir := preload("res://scripts/npc/yere_yatir.gd")
const Sirtta := preload("res://scripts/player/sirtta.gd")
const Ofis := preload("res://scripts/level/ofis.gd")
const BattleExtras := preload("res://scripts/level/battle_extras.gd")
const CLIMB := preload("res://scripts/npc/climb_anim.gd")
const SavasAlani := preload("res://scripts/level/savas_alani.gd")
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const YaraSar := preload("res://scripts/npc/yara_sar.gd")
const IsDurumu := preload("res://scripts/level/is_durumu.gd")
const AtesSepeti := preload("res://scripts/level/ates_sepeti.gd")
const HucumAni := preload("res://scripts/level/hucum_ani.gd")
const KatYolu := preload("res://scripts/level/kat_yolu.gd")
const CLIMB_X := 10.0
## Sur dibinde vurulan yaralı: sura boylu boyunca, başı ovaya hafif dönük (başı surun eteğinin içinde kalıyordu)
const YARALI_AYAK := Vector3(CLIMB_X + 2.4, 0.0, Blachernae.WALL_Z1 + 1.6)
const YARALI_BAS := Vector3(0.955, 0.0, 0.296)
## Tırmanışın iki yanına mazgaldan sarkan ateş sepetleri: x, surdan aşağı (m) (karanlık tırmanışta düşen taş seçilmiyordu)
const ATES_SEPETLERI := [[CLIMB_X + 1.3, 3.1], [CLIMB_X - 0.95, 7.0]]
const TILT := 16.0
const START := Vector3(10.0, 0.0, 40.0)
const PLANT := Vector3(10.0, 0.0, 8.0)
const SAFE_Z := 34.0
const TOWER_X := 20.0                  # tüfekçinin kulesi (Blachernae.TOWERS)
## Düşülen çalı (sur yolundan da kuleden de): merdivenin doğusunda, surdan birkaç adım açıkta (oradan İmparator mazgal
## aralığında görünür). Kuleden düşen eskiden kulenin önündeki çalıya iniyor, yuvarlanınca kulenin kaidesinin içinde yatıyordu
const BUSH := Vector3(CLIMB_X + 2.8, 0.0, Blachernae.WALL_Z1 + 7.4)
## Kuledeki tüfekçi: kılıca davrandığında da aynı kişi (Gunner.draw_sword)
const GUNNER_LOOK := {"coat": Color("5a2a6a"), "pants": Color("3a1a4a"), "hat": "helm", "mustache": true, "beard": true}

var walls: Blachernae
var player: Player
var hud: Hud
var cam: TespitCam
var ladder: Ladder
var carriers: Array[Soldier] = []
var zaganos: Person
var emperor: Person
var wounded: Soldier
var phase := "intro"
var _outcome := ""
var stones := 0
var stone_hits := 0
var _stone_falling := false
var _duel_won := true
var climbed := false
var oil: OilHazard
var carried := false
var gunner_shots := 0
var gunner_dodged := 0
var _carry: Node3D
var _photo := ""
var _t := 0.0
var guards: Array[WallGuard] = []
var tower_ladder: Ladder
var tower_won := false
var fell := false
var guard_pokes := 0
var extras: Node3D
var reinforcements: Array[Soldier] = []
## Panik inişi (_flee_down): nasıl inildi
var pushed := false            # muhafız merdiveni itti
var _iten: Soldier             # merdiveni iten muhafız
var rode := false              # itilen merdivenle birlikte devrildi, çalıya uçtu
var made_it := false           # merdiven devrilmeden dibe yetişti
var shoved := false            # sur yolunda yakalandı, omuzlanıp çalıya atıldı
var _routs: Array[Rout] = []
var _late: Soldier             # geç kalan azap: tepeye varır, durumu görünce kayarak iner
var _flee_done := false
var _chasers_cache: Array = []
const CHASE_SPEED := 1.9       # muhafızların sur yolunda yürüyüşü (oyuncu koşarak kaçar)
const WOBBLE := 1.3            # itilen merdivenin sallanması (sn)
const SAFE_T := 1.6            # devrilirken bu basamağın altındaysa atlayıp kurtulur
const PUSH_AFTER := 3.0        # merdivene tutunduktan sonra itme (sallanma bitince karar: Shift'le inen yetişir)


func _ready() -> void:
	GameState.snapshot(30)
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	walls = Blachernae.new()
	walls.bolum = "30o"
	add_child(walls)
	walls.build_guards([CLIMB_X], false)
	# Merdivenin iki yanındaki sur yolu adamları canlı: oyuncuya döner, sokulana mızrak dürter
	walls.live_range = Vector2(CLIMB_X - 28.0, CLIMB_X + 30.0)
	walls.quiet_tower = TOWER_X
	walls.night_assault([CLIMB_X])
	_build()
	guards = WallGuard.spawn_all(self, walls.live_spots, player)
	WallGuard.is_ver(guards, player, {"dost": walls.hedefler(8), "alev": 0.3, "gorev": walls.gorev})
	_nobet_kur()
	_hucum_kur()
	# Sur yolundan ya da kuleden düşen (atlayan) oyuncu: dayalı merdivenden, avluya inmişse taş merdivenden geri çıkar
	KatYolu.kur(self, player, hud, {"y": Blachernae.WALK_Y, "yazi": tr("UI_OBJ26_CLIMB"), "hedef": ladder.point_at(ladder.height) + Vector3(0, 1.0, 0),
		"surer": func() -> bool: return phase in ["fight", "tower"] and not fell,
		"yol": func(p: Vector3) -> Variant:
			return ObjectiveMarker.yol([Blachernae.MERDIVEN_ALT + Vector3(0, 1.4, 0), Blachernae.MERDIVEN_UST + Vector3(0, 1.4, 1.0)]) if p.z < Blachernae.WALL_Z0 else null})
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.autotest and GameState.autotest_variant in ["kare", "yuru"]:
		_tasima9()
	elif GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _build() -> void:
	var lh := Blachernae.WALK_Y + 0.6
	ladder = Ladder.new(lh, TILT, Color("6a4a2c"), 0.305)      # kırk bir basamak: Tolga sayıyor (35 vardı)
	var lz := Blachernae.WALL_Z1 + lh * sin(deg_to_rad(TILT)) + 0.12
	ladder.position = Vector3(CLIMB_X, Blachernae.zemin_y(CLIMB_X, lz), lz)
	add_child(ladder)
	ladder.visible = false
	# Sur yolundan kulenin tepesine merdiven (kule x 16…24, tepe y 17). Çıkmalı korkuluğun (yüzü x 15,54, tepesi y 18,2) iki dişi
	# arasındaki aralığa dayanır, uçları 35 cm aşar: eskiden dişin altında, çıkmanın içinden geçip korkuluğun ardında bitiyordu
	var egik := deg_to_rad(14.0)
	var th := (Blachernae.WALL_H + 6.55 - Blachernae.WALK_Y) / cos(egik)
	tower_ladder = KuleMerdiveni.new(th, 14.0, Color("5a3e26"))
	tower_ladder.position = Vector3(TOWER_X - 4.51 - (Blachernae.WALL_H + 6.2 - Blachernae.WALK_Y) * tan(egik), Blachernae.WALK_Y, KULE_MER_Z)
	tower_ladder.rotation.y = -PI * 0.5
	add_child(tower_ladder)
	_kule_mesaleleri()
	for sp: Array in ATES_SEPETLERI:
		walls.lights.append(AtesSepeti.kur(self, Vector3(sp[0], Blachernae.WALK_Y + 0.35, Blachernae.WALL_Z1 + 0.85), sp[1]))
	_tower_fence()
	# Sur dibinde çalılar (sur yolundan ya da kuleden düşen BUSH'a düşer)
	# Hücumun geçtiği toprak: çamur yollar, çukurlar, kırık kalaslar (merdivenin yolu, çalı ve başlangıç boş)
	SavasAlani.hucum.call_deferred(self, 0.0, Rect2(-40.0, 9.0, 80.0, 44.0), 30, func(p: Vector3) -> bool:
		return absf(p.x - CLIMB_X) < 2.4 or (p.z > 36.0 and absf(p.x - CLIMB_X) < 6.0) or Vector2(p.x - BUSH.x, p.z - BUSH.z).length() < 2.5)
	SavasAlani.yuruyus_izi.call_deferred(self, Blachernae.WALK_Y, -18.6, 18.6, Blachernae.WALL_Z0, Blachernae.WALL_Z1 - 0.6, [CLIMB_X, CLIMB_X - 6.0], 12)
	_bush(BUSH)
	_bush(Vector3(TOWER_X + 1.0, 0.0, Blachernae.WALL_Z1 + 7.4))
	zaganos = Person.new({"coat": Color("2e6a3a"), "pants": Color("e8e0d0"), "hat": "turban", "beard": true, "mustache": true,
		"robe": Color("2e6a3a"), "skin": Color("d8a882")})
	zaganos.set_meta("spk", "SPK_ZAGANOS")
	zaganos.position = START + Vector3(-3.0, Blachernae.zemin_y(START.x - 3.0, START.z + 2.0), 2.0)
	zaganos.rotation.y = PI
	add_child(zaganos)
	zaganos.look_target = player
	# Merdiveni taşıyan bölük: oyuncunun önünde ve arkasında, merdiven omuzlarında
	for k in 3:
		var s := Soldier.new([Color("b3262d"), Color("6a4a3a"), Color("2f5fa8")][k], "stand", ["azap", "bork", "turban"][k])
		s.set_meta("no_talk", true)
		s.set_meta("climber", true)
		add_child(s)
		carriers.append(s)
	# Hücum kalabalığı: sura koşanlar, sur dibinde düşenler
	var bx := BattleExtras.new()
	extras = bx
	bx.side = "osm"
	bx.flat = true
	add_child(bx)
	bx.hit_every = 3.5
	# Yalnız sur önünde yatanlar: koşan dalgaları NightArmy (sura dik koşar). Eskiden burada sura paralel gidip gelen
	# koşanlar vardı ("askerler çok kötü koşuyor")
	bx.populate(Vector3(-40.0, 0, 16.0), Vector3(40.0, 0, 16.0), 8.0, 0, 6, 0, 3005)
	emperor = Person.new({"coat": Color("5a2a6a"), "pants": Color("3a1a4a"), "hat": "stemma", "face": "emperor", "beard": true,
		"mustache": true, "hair": Color("6a6a6a"), "robe": Color("5a2a6a")})
	emperor.set_meta("spk", "SPK_EMPEROR")
	emperor.set_meta("climber", true)
	emperor.position = Vector3(-3.0, Blachernae.WALK_Y, Blachernae.WALL_Z0 + 2.4)
	emperor.rotation.y = 0.0
	add_child(emperor)
	emperor.visible = false
	_emperor_gear()
	wounded = Soldier.new(Color("b3262d"), "stand", "azap")
	wounded.set_meta("spk", "SPK_SOLDIER")
	wounded.set_meta("no_talk", true)
	wounded.set_meta("climber", true)
	wounded.set_meta("no_turn", true)      # yatıyor: konuşurken yerde ayaklarının çevresinde oyuncuya dönmesin
	wounded.work_focus = 1
	add_child(wounded)
	YereYatir.koy(wounded, YARALI_AYAK, YARALI_BAS, {"zemin": _zemin_y})
	wounded.visible = false
	Props.is_kutusu(wounded, "wounded", Vector3(1.6, 1.0, 1.6), Vector3(0, 0.3, 0))
	player.interacted.connect(_on_interact)
	player.focus_changed.connect(func(id: String): hud.set_prompt(tr("UI_PROMPT30O_LIFT") if id == "wounded" and phase == "retreat" and not carried
		else (tr("UI_PROMPT30O_GIR") if id == "merdiven" and phase == "gir" else "")))
	_okcu_kur()


func _zemin_y(x: float, z: float) -> float:
	return Blachernae.zemin_y(x, z)


# ---------------------------------------------------------------- görev dışında sura çıkan oyuncu

## Hücumun başlangıcı (ortak parça): ordu saf saf bekler; oyuncu merdiveni omuzlayınca boru çalar, müziğin bütün davullarının girdiği
## vuruşta ön saf kopar ve merdiven ekibinin iki yanından geçer, sonraki vuruşlarda öbür dalgalar; yandaki merdivenler hep birden dikilir
var hucum: Node3D
const HUCUM_YOL := [[4.9, 6.0, 7.1], [13.0, 14.1, 15.2]]      # yakın dalganın yolları: merdiven ekibinin iki yanı
## Siperlerin dikileceği yerler (sol, sağ, sol, sağ…): önce kalkan sur dibine ve dışa, sonrakiler merdivenin çevresini ovaya doğru doldurur.
## Sağda kule (x 15,4'ten, z 10,5'e dek) ve çalı, solda yandaki merdiven boş kalır
const HUCUM_DIP := [
	[Vector2(3.6, 6.2), Vector2(14.3, 6.2), Vector2(5.9, 6.2), Vector2(18.6, 11.8), Vector2(4.0, 9.3), Vector2(16.4, 12.0)],
	[Vector2(6.5, 9.4), Vector2(14.2, 9.4), Vector2(3.5, 12.4), Vector2(18.9, 14.9), Vector2(5.9, 12.6), Vector2(16.8, 15.2)],
	[Vector2(2.2, 15.6), Vector2(14.7, 15.6), Vector2(4.6, 15.8), Vector2(18.2, 18.3), Vector2(6.6, 18.2), Vector2(15.9, 18.7)]]


func _hucum_kur() -> void:
	var ordu: Node3D = walls._ordu
	for k in HUCUM_DIP.size():
		ordu.yakin_dalga({"yol": HUCUM_YOL, "z": 31.0 + k * 5.6, "adet": 6, "dip": HUCUM_DIP[k]})
	ordu.eslik(player)      # merdiveni taşıyan ne hızla giderse gitsin saflar iki yanında
	hucum = HucumAni.kur(self, {"ordu": ordu, "oyuncu": player, "komutan": zaganos, "komutan_yer": Vector3(8.3, _zemin_y(8.3, 31.6), 31.6), "zemin": _zemin_y,
		"saflar": [walls], "muzik": "walls_night", "duzey": 2, "dalga": [2, 2, 3], "merdiven": _yan_merdivenler(), "merdiven_vurus": 3, "tirman": _yan_tirman,
		"ok": Vector3(CLIMB_X, Blachernae.WALK_Y, Blachernae.WALL_Z1 - 0.8)})
	hucum.bekle()


## Hücumda dikilecek yan merdivenler: her yanda en yakındaki ayakta kalır (sura oradan da çıkılır), sonrakiler vuruşu bekler
func _yan_merdivenler() -> Array:
	var l: Array = []
	for yon: float in [-1.0, 1.0]:
		var yan: Array = []
		for c: Dictionary in walls._climbers:
			var lad: Ladder = c["lad"]
			if signf(lad.position.x - CLIMB_X) == yon and not yan.has(lad) and absf(lad.position.x - CLIMB_X) < 58.0:
				yan.append(lad)
		yan.sort_custom(func(a: Ladder, b: Ladder) -> bool: return absf(a.position.x - CLIMB_X) < absf(b.position.x - CLIMB_X))
		l.append_array(yan.slice(1, 4))
	return l


func _yan_tirman(lad: Ladder, serbest: bool) -> void:
	var k := 0
	for c: Dictionary in walls._climbers:
		if c["lad"] != lad:
			continue
		if serbest:
			c["speed"] = float(c.get("hiz0", 0.7))
		else:
			c["hiz0"] = c["speed"]
			c["speed"] = 0.0
			c["t"] = -0.6 - k * 2.0
		k += 1


const SurNobeti := preload("res://scripts/combat/sur_nobeti.gd")
var nobet: Node

## Yandaki merdivenden sura çıkana savunanların karşılığı (ortak parça). Hikâyenin kendi dövüşü, kaçışı sürerken susar;
## hikâyenin sayılarına (fell, dalga, hak) dokunmaz
func _nobet_kur() -> void:
	nobet = SurNobeti.tak(self, player, hud, {"icerde": _surda_mi, "musait": func() -> bool: return phase in ["intro", "gir", "climb", "retreat"] and not carried and (not climbed or phase == "retreat"),
		"gorev": walls.gorev, "canli": func() -> Array: return guards + _okcular, "izler": func() -> Array: return reinforcements,
		"dus": func(p: Vector3) -> Vector3: return walls.dus_yeri(p), "kazandi": func(p: Vector3, _k: int) -> void: walls.gedik_ac(p.x)})


## Sur yolu, burçlar ve surun ardı (avlu): savunanların yeri
func _surda_mi(p: Vector3) -> bool:
	return Blachernae.icerde(p)      # surun dışındaki kıyı ve deniz içerisi değil: köşe kulesini yüzerek dönene suda saldırıyorlardı


# ---------------------------------------------------------------- surdaki okçular

## Merdiveni ve yaralıyı taşırken gelen oklar bu adamların yayından çıkar (düştüğü yerde beliriyorlardı): merdivenin iki
## yanındaki mazgallarda üç okçu; nişan aldıkları ve attıkları görülür. Onlar da nöbetçidir: yandaki merdivenden çıkanı fark eder,
## merdivenin ağzından çekilir, kılıca davranır, kaçar (eskiden çıkanın burnunun dibinde yayıyla dikiliyordu)
var _okcular: Array[WallGuard] = []
const OKCU_X := [14.15, 2.75, 12.25, -1.05, 0.85]      # mazgal açıklıklarının ortası (adım 1,9); 0,85 merdivenin ağzı: en son o dolar


func _okcu_kur() -> void:
	for i in 3:
		_okcular.append(WallGuard.okcu(self, _okcu_yer(i), player, [Color("5a6a7a"), Color("7a2a24"), Color("6a5a3a")][i], {"silah": "yay", "dost": [], "pay": 0.0,
			"menzil": 60.0, "yurur": false, "alev": 0.35, "bekle": Vector2(2.0, 4.0)}))
		_okcular[i].soldier.set_meta("no_rally", true)


func _okcu_yer(i: int) -> Vector3:
	return Vector3(OKCU_X[i], Blachernae.WALK_Y, Blachernae.WALL_Z1 - 0.85)


## Oyuncu merdivenin üst yarısına varınca sur yolunun iki ucuna çekilirler (kılıç dövüşünün ortasında yayla durmazlar)
func _okcu_cekil() -> void:
	for g in _okcular:
		if not g.visible or not g.saglam():
			continue
		g.dur()
		g.set_process(false)
		if g.nisanci():
			g.nisanci().call("dur")
		var uc := 15.4 if g.position.x > CLIMB_X else -15.4
		g.soldier.look_target = null
		g.rotation.y = atan2(uc - g.position.x, 2.3 - g.position.z)
		var tw := g.create_tween()
		tw.tween_property(g, "position", Vector3(g.position.x + signf(uc - g.position.x) * 0.8, Blachernae.WALK_Y, 2.3), 0.5)
		tw.tween_property(g, "position", Vector3(uc, Blachernae.WALK_Y, 2.3), absf(uc - g.position.x) / 4.2)
		tw.tween_callback(func(): g.visible = false)


## Sur yeniden onların: okçular mazgallarına döner (dolu mazgala girmezler)
func _okcu_don() -> void:
	var x := 0
	for g in _okcular:
		while x < OKCU_X.size() and Unclip.crowded(g.soldier if is_instance_valid(g.soldier) else g, _okcu_yer(x), 0.9):
			x += 1
		if x >= OKCU_X.size():
			return
		g.yerles(_okcu_yer(x))
		x += 1


## Üç okçu oyuncunun varacağı yere birlikte atar; ok değmeden 0,8 sn önce yer kızarır (yana çekilen kurtulur).
## yon: oyuncunun gittiği yön · on, yan: düşüş yerinin varış noktasına uzaklığı
func _ok_yagdir(yon: Vector3, on: float, yan: float) -> void:
	var hiz := Vector3(player.velocity.x, 0, player.velocity.z)
	if GameState.autotest:
		hiz = yon * (6.0 if phase == "carry" else 5.0)
	var at := Vector3.INF
	var v := 0.0
	for g in _okcular:
		var n := g.nisanci()
		if n == null or not g.visible or not g.saglam():
			continue
		if at == Vector3.INF:
			v = float(n.call("varis_sn", player.global_position + yon * 5.0))
			at = player.global_position + hiz * maxf(0.0, v - 0.8) + yon * on + yon.cross(Vector3.UP) * yan
			at.y = Blachernae.zemin_y(at.x, at.z)
		var q := at + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5))
		q.y = Blachernae.zemin_y(q.x, q.z)
		n.call("at_simdi", q)
	if at != Vector3.INF:
		_arrow_volley(at, maxf(0.0, v - 0.8))


# ================================================================ akış

## Açılışın dört sözü sırayla, işin hızında akar. Nihat'ınki kartın üstünde başlar (telsiz); Paşa oyuncu yanına gelince
## konuşur. Kesilecek yerde başlamaz: surun dibine yaklaşılmışsa Tolga'nın yanıtı tırmanışın başına, Paşa'nın "Urban'dan
## istedim"i sondaki sözünün önüne kalır (ikisi olağan oyunda hiç duyulmuyordu)
const SOZ_SN := {2: 7.5, 3: 5.6}      # sıradaki sözün süresi (T_01, Z_URBAN): merdiven dayanana dek sığmıyorsa başlamaz
var _acilis_sira := 0           # başlayan son açılış sözü (4: hepsi)
var _pasada := false


func _acilis_sozleri() -> void:
	if not GameState.autotest:
		await get_tree().create_timer(0.9, false).timeout
	hud.soz_akisi([["SPK_NIHAT", "D30O_N_01", func() -> void: _acilis_sira = 1], ["SPK_ZAGANOS", "D30O_Z_01", func() -> void: _acilis_sira = 2],
		["SPK_TOLGA", "D30O_T_01", func() -> void: _acilis_sira = 3], ["SPK_ZAGANOS", "D30O_Z_URBAN", func() -> void: _acilis_sira = 4]],
		{"bekle": _acilis_beklesin})


func _acilis_beklesin() -> bool:
	if _acilis_sira == 1:
		return not _pasada
	return _acilis_sira >= 2 and (_sura_yakin() or (_acilis_sira == 3 and phase in ["intro", "gir"]))


func _sura_yakin() -> bool:
	var hiz := maxf(Vector2(player.velocity.x, player.velocity.z).length(), 2.3)      # taşırken yürüme hızı alt sınır
	return Vector2(player.global_position.x - PLANT.x, player.global_position.z - PLANT.z).length() < 3.2 + hiz * float(SOZ_SN.get(_acilis_sira, 7.5))


## Testin "=oyuncu" koşusu: botun kestirmeleri kapalı (merdivene yürür, E'ye gerçekten basar, kuleden tutunup iner)
func _kestirme() -> bool:
	return GameState.autotest and GameState.autotest_variant != "oyuncu"


func _bot_tus(ad: String, bas: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = ad
	ev.pressed = bas
	Input.parse_input_event(ev)


## =oyuncu: verilen yere döner, gerçek etkileşim tuşuna basar
func _bot_e(bak: Vector3) -> void:
	player.face(bak)
	for k in 8:
		await get_tree().physics_frame
	_bot_tus("interact", true)
	for k in 3:
		await get_tree().physics_frame
	_bot_tus("interact", false)
	for k in 6:
		await get_tree().physics_frame


func _run() -> void:
	hud.set_fade(1.0)
	if not GameState.autotest:
		_acilis_sozleri()
	var yerine := func() -> void:      # karttan önce de: perde altındaki kurulum ve ısıtma oyuncunun duracağı yere göre olsun (kart kalkarken donuyordu)
		player.global_position = START + Vector3(-1.4, Blachernae.slope_y(START.z + 10.5) + 0.05, 10.5)
		player.face(zaganos.global_position + Vector3(0, 1.5, 0))
	yerine.call()
	await hud.card([[tr("UI_CH30O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH30O_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	Audio.ambience("amb_wall_night")
	Audio.intensity(1, "walls_night")      # yürüyüş ve söz: bekleyiş; merdiven omza alınınca marş
	# Birkaç adım geride başlar: Nihat yolda anlatır, Paşa'nın yanına yürünür, merdivenin boş yerine oyuncu kendisi girer,
	# gerisi taşırken konuşulur (yarım dakika kıpırdamadan dinleniyordu)
	yerine.call()
	_merdiven_omuzda()
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ30O_PASA"), zaganos, 1.9)
	# Oyuncu sözün bitmesini beklemeden omuz verebilir
	if GameState.autotest:
		_acilis_sozleri()
	while (_kestirme() and hud.chain_busy()) or (not GameState.autotest \
			and Vector2(player.global_position.x - zaganos.global_position.x, player.global_position.z - zaganos.global_position.z).length() > 4.5):
		await get_tree().process_frame
	_pasada = true
	await _merdivene_gir()
	await _carry_ladder()
	await _climb()
	await _wall_fight()
	await _retreat()
	await _end_chapter()


## Merdiven üç askerin omzunda bekler; ortadaki yer boş (oyuncunun yeri)
func _merdiven_omuzda() -> void:
	_carry_lad = _ladder_visual(ladder.height)
	for c in carriers:
		c.set_meta("shoulder_load", true)
		if c.rig:
			c.rig.activity = "carry"
	_carry_pose(START + Vector3(0, Blachernae.slope_y(START.z) + 0.05, 0), Vector3.FORWARD)


func _merdivene_gir() -> void:
	phase = "gir"
	var yer := START + Vector3(0, Blachernae.slope_y(START.z) + 0.05, 0)
	var ib := Props.is_kutusu(self, "merdiven", Vector3(1.4, 1.6, 2.4), yer + Vector3(0.1, 1.1, 0))
	hud.set_objective(tr("UI_OBJ30O_GIR"), yer + Vector3(0, 1.3, 0))
	player.odak_yenile()
	if _kestirme():
		_on_interact("merdiven")
	elif GameState.autotest:
		player.global_position = yer + Vector3(1.5, 0.05, 0.4)
		await _bot_e(yer + Vector3(0.1, 1.1, 0))
	while phase == "gir":
		await get_tree().process_frame
	hud.set_prompt("")
	ib.queue_free()
	player.frozen = true
	Audio.sfx("cloth", -10.0, 0.8)
	var y0 := player.rotation.y
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "global_position", yer, 0.05 if GameState.autotest else 0.55)
	tw.tween_property(player, "rotation:y", y0 + wrapf(-y0, -PI, PI), 0.05 if GameState.autotest else 0.55)
	tw.tween_property(player.camera, "rotation:x", -0.05, 0.4)
	await tw.finished


## 1. Merdiven taşıma: ekip oyuncuyla yürür; merdiven (iki dikme, basamaklar) sağ omuzlarda. Surda kaldırılıp dayanır.
## Eskiden kameraya bağlı iki sopaydı (basamaksız; "merdivenin aralıkları yok"), taşıyanların omzunda bir şey yoktu.
func _carry_ladder() -> void:
	phase = "carry"
	hucum.basla()      # marş baştan başlar: neredeyse sessiz beş saniye, sonra bütün davullar birden
	if _carry_lad == null:
		_merdiven_omuzda()
	player.speed_mult = 0.7
	player.merdiven_yok = true      # omzunda merdivenle yandaki merdivene çıkılmaz
	# İki el merdivenin yakın dikmesini kavrar (sahibi, 27 Kasım: el merdivenin yanında havada duruyordu). Noktalar
	# taşınan merdivenin yerelinde: yakın dikme x = −W/2, oyuncunun hizası y = CARRY_BACK; merdivenle birlikte gider
	_tasima_yon = _carry_fwd()
	_carry_pose()
	_omuz_tut(true)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ30O_CARRY"), PLANT + Vector3(0, 1.0, 0))
	var arrows := 1.5
	_slow_t = 0.0
	while Vector2(player.global_position.x - PLANT.x, player.global_position.z - PLANT.z).length() > 2.2:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		if GameState.autotest:
			var to := PLANT - player.global_position
			to.y = 0.0
			# Fragman çekiminde bot yürüme hızında taşır (6 m/sn'de pencere açılmadan merdiven surun dibindeydi)
			var bot_v := 2.4 if GameState.flags.get("trailer", false) else 6.0
			player.global_position += to.normalized() * minf(to.length(), bot_v * dt)
			player.global_position.y = Blachernae.slope_y(player.global_position.z) + 0.05
			# Bot gittiği yöne bakar (sahibi: "merdiven taşırken niye terse bakıyoruz"; kamera Zağanos'ta kalıyordu,
			# merdiven de bakışla birlikte geriye uzanıyordu)
			if to.length() > 0.5:
				player.rotation.y = lerp_angle(player.rotation.y, atan2(-to.x, -to.z), clampf(dt * 5.0, 0.0, 1.0))
				player.camera.rotation.x = lerpf(player.camera.rotation.x, -0.05, clampf(dt * 5.0, 0.0, 1.0))
		_tasima_don(dt)
		_carry_pose()
		_slow_t = maxf(0.0, _slow_t - dt)
		player.speed_mult = 0.42 if _slow_t > 0.0 or hucum.evre == HucumAni.NEFES else 0.7      # işarete dek ekip yükü omuzunda dengeler, ağır yürür
		arrows -= dt
		if arrows <= 0.0:
			# Surdan ok yağar: düşeceği yer bir an önce kızarır (yana çekilen kurtulur). Çoğu ekibin yolunun üstüne
			# düşer; isabet eden oyuncuyu sendeletir, ekip yavaşlar (eskiden yalnız toz ve ses vardı, sonuçsuzdu)
			arrows = randf_range(1.6, 2.8)
			_ok_yagdir(_tasima_yon, randf_range(1.5, 4.0), randf_range(-2.2, 2.2))
	player.frozen = true
	hud.set_objective("")
	player.release_both()
	player.speed_mult = 1.0
	player.merdiven_yok = false
	# Merdiven kaldırılır: ayağı sur dibine, ucu mazgala (taşıyanlar iter); sonra gerçek (tırmanılan) merdiven
	var lup := ladder.global_transform.basis * Basis.from_euler(Vector3(deg_to_rad(-ladder.tilt), 0, 0)) * Vector3.UP
	for k in carriers.size():
		var c := carriers[k]
		c.remove_meta("shoulder_load")
		if c.rig:
			c.rig.activity = ""
		c.pose = "push"
		# Merdiven ayağının iki yanında ve yanında (oyuncunun görüşünün önüne değil, kenarlarına)
		# G38: ilk ikisi dikmesine kol boyu uzaklıkta (elleri yarım metre açıkta kalıyordu)
		var at := ladder.global_position + Vector3(2.1, 0, 1.3)
		if k < 2:
			var gd := c.get_node_or_null("GDeri")
			at = _dikme(k, lup, 1.3) + Vector3(-0.51 if k == 0 else 0.51, 0, 0.86) * (0.8 * float(gd.call("kol_boyu")) if gd else 0.44)
		at.y = Blachernae.zemin_y(at.x, at.z)
		var tw := c.create_tween()
		tw.tween_property(c, "global_position", at, 0.6)
		# G38: sura dönük kalır (öndeki merdivenin ayağına geri çekilirken yürüdüğü yöne, tarlaya dönüyordu)
		c.set_meta("no_turn", true)
		c.look_at(Vector3(c.global_position.x, c.global_position.y, Blachernae.WALL_Z1), Vector3.UP)
		c.rotate_object_local(Vector3.UP, PI)
		if k < 2:      # tutacağı dikmeye döner (duvara dönükken dikme yanında kalıyor, uzak el yetişmeyip açık duruyordu)
			var dk := _dikme(k, lup, 1.3) - at
			tw.parallel().tween_property(c, "rotation:y", c.rotation.y + angle_difference(c.global_rotation.y, atan2(dk.x, dk.z)), 0.6)
	var target := Transform3D(ladder.global_transform.basis * Basis.from_euler(Vector3(deg_to_rad(-ladder.tilt), 0, 0)), ladder.global_position)
	var start := _carry_lad.global_transform
	var rt := create_tween()
	rt.tween_method(func(f: float): _carry_lad.global_transform = start.interpolate_with(target, f), 0.0, 1.0, 1.3)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Yarısı duyulmadan kesilen yanıt tırmanışın başında yeniden söylenir
	if hud.line_open and hud.simdiki.get("anahtar", "") == "D30O_T_01" and hud.satir_konum() < 3.7:
		_acilis_sira = 2
	hud.zincir_birak()      # emir sohbeti keser (Paşa otuz metre geriden Urban'ı anlatmayı sürdürüyor, "Dayayın!" geç geliyordu)
	hud.bark("SPK_ZAGANOS", "D30O_Z_PLANT", 3.5, true)
	Stage.oyuncu_don(player, ladder.point_at(3.2), 0.9, 2.4)      # taşıdığı merdivenin dikilişini görür (yana, boş duvara bakarken dikiliyordu)
	await rt.finished
	ladder.visible = true
	_carry_lad.queue_free()
	# G38: merdiven dikilince iki asker ayağının iki yanından dikmeleri tutar (elleri havada itiyordu)
	for k in 2:
		carriers[k].pose = "stand"
		Stage.grip_hold(carriers[k], null, [_dikme(k, lup, 1.5), _dikme(k, lup, 1.2)], -1.0, 0.0, {"eksen": lup, "r": Ladder.DIKME_R})
	Audio.sfx("merdiven", -7.5, 0.93)
	# Üçüncüsü yanda sırasını bekler; ikisi tırmanış boyunca dikmeleri tutar (üçü de oyuncunun önünde bir karede yok
	# oluyordu). Oyuncu sur yoluna çıkınca çekilirler (_ekip_cekil)
	carriers[2].pose = "stand"
	await get_tree().create_timer(1.2, false).timeout


## Merdiveni tutan bölük, oyuncu yukarıdayken bırakıp dağılır
func _ekip_cekil() -> void:
	for c in carriers:
		Stage.grip_release(c)
		c.remove_meta("no_turn")
		c.visible = false


## Dikilen merdivenin dikmesinde `boy` yukarıdaki nokta (k 0: −x yanı, 1: +x yanı)
func _dikme(k: int, lup: Vector3, boy: float) -> Vector3:
	var a := ladder.global_transform.basis.x.normalized() * Ladder.WIDTH * 0.5
	return ladder.global_position + (a if (a.x > 0.0) == (k == 1) else -a) + lup * boy


var _carry_lad: Node3D
var _slow_t := 0.0
var arrow_hits := 0


## Ok yağmuru: hedef yer 0,8 sn kırmızı yanar, sonra oklar saplanır. 1,1 m içindeki oyuncu sendeler, merdiven ekibi
## 1,3 sn yavaşlar.
func _arrow_volley(at: Vector3, bekle: float) -> void:
	await get_tree().create_timer(maxf(bekle, 0.01), false).timeout
	if not is_inside_tree() or not phase in ["carry", "retreat"]:
		return
	var mark := SavasAlani.isaret(self, at, 0.8)
	Audio.sfx("ok_gec", -7.5, 1.10)
	await get_tree().create_timer(0.8, false).timeout
	if not is_instance_valid(mark):
		return
	mark.queue_free()
	Vfx.dust(self, at, 0.4)
	Audio.sfx("ok_yer", -6.0, 1.28)
	var d := Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length()
	if d < 1.1 and (phase == "carry" or (phase == "retreat" and carried)):
		arrow_hits += 1
		_slow_t = 1.3
		player.hurt(6.0, at + Vector3(0, 1.0, 0), true)
		player.shake(0.25)
		# "Merdiveni bırakmayın!": yaralı sırttayken ortada merdiven yok. Süren söz kesilmez (kalan sözler düşüyordu);
		# bitmesine çok varsa bağırış bayat kalır, sonraki isabete saklanır
		var ses := hud.ses_durum()
		if phase == "carry" and (not hud.line_open or float(ses[2]) - float(ses[1]) < 1.5):
			hud.bark("SPK_TOLGA", "D30O_T_ARROW", 2.0, true)


## Taşınan merdivenin görüntüsü (gerçek merdivenle aynı: dikmeler, aynı arayla basamaklar; çarpışması yok)
func _ladder_visual(h: float) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	Ladder.agac(n, h, Color("6a4a2c"), Ladder.WIDTH, ladder.aralik)
	return n


func _carry_fwd() -> Vector3:
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	return fwd.normalized()


## On iki metrelik yükün yönü yürünen yöne ağır ağır döner, dururken yerinde kalır; bakış serbesttir (merdiven ve taşıyanlar
## fareye yapışıktı: oyuncu başını çevirince arkadaki adam bir karede beş metre yana gidiyordu)
var _tasima_yon := Vector3.FORWARD
var _omuzda_el := false
const TASIMA_DONUS := 0.9       # rad/sn: en arkadaki adam yürüyerek yetişir


func _tasima_don(dt: float) -> void:
	var bak := _carry_fwd()
	if GameState.autotest:
		_tasima_yon = bak
		return
	var v := Vector3(player.velocity.x, 0, player.velocity.z)
	if v.length() > 0.4:
		var hedef := v.normalized() if v.normalized().dot(bak) > 0.35 else bak      # geri adımda merdiven ters dönmez
		var a := _tasima_yon.signed_angle_to(hedef, Vector3.UP)
		_tasima_yon = _tasima_yon.rotated(Vector3.UP, clampf(a, -TASIMA_DONUS * dt, TASIMA_DONUS * dt)).normalized()
	# Başını merdivenden iyice çevirince eller görüşün dışında, omuzda kalır
	var aci := absf(_tasima_yon.signed_angle_to(bak, Vector3.UP))
	if aci > (1.0 if _omuzda_el else 0.7):
		_omuz_tut(false)
	else:
		_omuz_tut(true)


func _omuz_tut(tut: bool) -> void:
	if tut == _omuzda_el:
		return
	_omuzda_el = tut
	if tut:
		# Eller iki basamağı kavrar: yan yatık merdivende basamaklar dik, kol öne uzanır; parmaklar sarar, başparmak yukarı. (Dikme kola
		# paralel: el onu saramıyor, yumruk yanında boş duruyordu; sahibi, 27 Aralık)
		player.hold_both(_basamakta(0.73), _basamakta(0.43), _carry_lad, Vector3.RIGHT, Vector3.RIGHT, Ladder.BASAMAK_R)
	else:
		player.release_both()


## Taşınan merdivende oyuncunun `ileri` metre önündeki basamağın, alt dikmenin az üstündeki tutma yeri (merdivenin yereli)
func _basamakta(ileri: float) -> Vector3:
	return Vector3(-Ladder.WIDTH * 0.5 + 0.13, 0.3 + roundf((CARRY_BACK + ileri - 0.3) / ladder.aralik) * ladder.aralik, 0.0)


## Merdiven oyuncunun sağ, bölüğün sol omzunda, yan yatık (alt dikme omuzda, üst dikme başın üstünde; basamaklar dik): göz
## hizasında düz yatınca kendi düzleminden görülüyordu, basamaklar kaynaşıp tek bir kahverengi levha gibi duruyordu
## (sahibi, 27 Kasım). Yan yatık merdivenin basamakları görüşün sağında dik çubuklar olarak seçilir.
const CARRY_BACK := 7.5         # merdivenin ayağı oyuncunun bu kadar gerisinde


func _carry_pose(yer := Vector3.INF, yon := Vector3.INF) -> void:
	var fwd := _tasima_yon if yon == Vector3.INF else yon
	var kok := player.global_position if yer == Vector3.INF else yer
	var right := fwd.cross(Vector3.UP)
	var across := Vector3.UP                                                  # alt dikmeden üst dikmeye
	var near := kok + right * 0.32 + Vector3(0, 1.45, 0)    # alt dikme: sağ omuz
	var base := near + fwd * -CARRY_BACK + across * (Ladder.WIDTH * 0.5)
	# Dikmeler fwd boyunca (yerel y), basamaklar yakın dikmeden dışa (yerel x)
	_carry_lad.global_transform = Transform3D(Basis(across, fwd, across.cross(fwd)), base)
	for k in carriers.size():
		var along: float = [3.2, -2.6, -5.4][k]
		# Merdivenin öbür yanında, dikme sol omuzlarında: taşıma duruşunda yükü kavrayan el soldur (GDeri._ortak_yuk).
		# Oyuncuyla aynı sıradayken kalkan elleri merdivenin ters yanında boştaydı
		var p: Vector3 = kok + fwd * along + right * 0.64
		p.y = Blachernae.zemin_y(p.x, p.z)
		carriers[k].global_position = p
		carriers[k].look_at(p + fwd, Vector3.UP)
		carriers[k].rotate_object_local(Vector3.UP, PI)


## 2. Tırmanış: yukarıdan taş (merdivende oyuncunun 1,1 m üstüne iner)
func _climb() -> void:
	phase = "climb"
	player.global_position = ladder.global_position + Vector3(0, 0.05, 1.0)
	player.face(ladder.point_at(2.5))
	# Basamakları sayarken tırmanır. Taşırken sığmadıysa Paşa'ya yanıtını "Çıkın, yukarı!"nın ardından verir
	hud.say_chain(([["SPK_TOLGA", "D30O_T_01"]] if _acilis_sira < 3 else []) + [["SPK_TOLGA", "D30O_T_CLIMB"]])
	hud.set_objective(tr("UI_OBJ30O_CLIMB"), ladder.point_at(ladder.height))
	player.frozen = false
	# Merdivenin yanındaki kazan: yarı yolda kaynar yağ
	var fight := WallFight.new()
	add_child(fight)
	var cd := fight.add_cauldron(Vector3(CLIMB_X - 6.0, Blachernae.WALK_Y, Blachernae.WALL_Z1 - 0.9), 3012)
	oil = OilHazard.make(self, fight, cd, ladder, player, hud)
	# Merdivenin tepesinde taş atan, kızgın yağ döken savunucu (eskiden taş havadan düşüyordu, yağ uzaktaki kazandan
	# merdivenin yanından görünmeden akıyordu)
	_top_man = Soldier.new(Color("7a2a24"), "stand", "helm")
	_top_man.set_meta("no_talk", true)
	_top_man.set_meta("climber", true)
	add_child(_top_man)
	# Mazgal aralığının (x 9,95…10,75) içinde, korkuluğun ardında: dişin kenarında duruyordu, taş gövdesini kesiyordu
	_top_man.global_position = Vector3(CLIMB_X + 0.45, Blachernae.WALK_Y, Blachernae.WALL_Z1 - 0.85)
	_top_man.rotation.y = 0.0
	if _top_man.rig:
		_top_man.rig.activity = "lean_down"
	oil.pourer = _top_man
	var okcu_gitti := false
	var hz := 1.0
	var t := 0.0
	# Yandaki merdivenden çıkan hikâyenin dövüşünü başlatmaz: kendi merdiveninin başına gelene dek nöbetçiler karşılar (SurNobeti)
	while not (player.ladder == null and player.global_position.y > Blachernae.WALK_Y - 0.3 and player.global_position.z < Blachernae.WALL_Z1 \
			and absf(player.global_position.x - CLIMB_X) < 6.0 and nobet.hal != "dovus"):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		if player.is_down and _stone_falling:
			hud.set_qte("")      # canı bitmiş oyuncuya "Dur!" denmez
		if player.ladder == ladder and not _stone_falling and not player.is_down and player._ladder_t > ladder.height * 0.4:
			oil.trigger()
		if not okcu_gitti and player.ladder == ladder and player._ladder_t > ladder.height * 0.5:
			okcu_gitti = true
			_okcu_cekil()
		# Tepeye yaklaşınca savunucu sur yolunda geri çekilir (çıkışın önünde durmaz)
		if is_instance_valid(_top_man) and not _top_man.has_meta("left") and player._ladder_t > ladder.height - 2.6 and not oil.active and not _tas_elde:
			_top_man.set_meta("left", true)
			_top_leave()
		if player.ladder == ladder and not oil.active and not player.is_down:
			hz -= dt
			if hz <= 0.0:
				hz = randf_range(1.4, 2.0)
				_drop_stone()
		if GameState.autotest:
			# stonehit: taş düşerken durmaz (arkadaşın notu: "üç kez düştüm, dördüncüde çöktü": dört taşın hepsi isabet)
			if GameState.autotest_variant == "stonehit":
				# Merdivenin alt yarısında bekler, dört taşın dördü de isabet eder; sonra tırmanır
				if stones < 4 and player._ladder_t > 1.2:
					Input.action_release("move_forward")
				else:
					Input.action_press("move_forward")
			elif _stone_falling or oil.active:
				Input.action_release("move_forward")
			else:
				Input.action_press("move_forward")
			player.face(ladder.point_at(clampf(player._ladder_t + 2.0, 0.0, ladder.height)))
			if t > 40.0:
				player.global_position = ladder.top_exit()
	if GameState.autotest:
		Input.action_release("move_forward")
	hud.set_qte("")
	hud.set_objective("")
	player.frozen = true
	climbed = true


const TAS_PAY := 0.30          # taş elden çıktıktan sonra durma payı (sn)
const TIRMAN_HIZ := 2.2        # merdiven hızı (Player._ladder_physics)
var _tas_elde := false         # savunucu taşı başının üstüne kaldırmış, henüz atmamış


## Taş, elden çıktığı an oyuncunun olduğu yerin biraz üstüne düşer: duran kurtulur, çıkmayı sürdüren (koşan da) taşın altına
## girer. Eskiden yer uyarı anında hesaplanıyordu: yazıya uyup duran vuruluyor, W'yi hiç bırakmayan aralığın dışına çıkıp kurtuluyordu.
func _drop_stone() -> void:
	var l := ladder
	# Tepedeki savunucu çekildiyse (ya da çekilmek üzereyse) taşı atacak kimse yoktur
	if player._ladder_t > l.height - 2.8 or stones >= 4 or not is_instance_valid(_top_man) or _top_man.has_meta("left"):
		return
	stones += 1
	_stone_falling = true
	player.ladder_no_top = true         # taş havadayken tepeye kaçılmaz
	hud.set_qte(tr("UI_QTE26O_STONE"))
	# Taşı merdivenin tepesindeki savunucu başının üstüne kaldırır, mazgalın üstünden aşağı atar
	var man := _top_man if is_instance_valid(_top_man) and not _top_man.has_meta("left") else null
	var top := l.point_at(l.height) + l.front_dir() * 0.5 + Vector3(0, 1.2, 0)
	var stone: Node3D
	if man:
		if man.rig:
			man.rig.activity = "throw_up"
		stone = EsyaModel.tas(self, 0.2, man.global_position + Vector3(0, 2.08, 0.2))
		Stage.grip_hold(man, stone, [Vector3(-0.17, -0.05, 0), Vector3(0.17, -0.05, 0)], -1.0, 0.0, {"top": true})      # G38: taş iki avucunun arasında
		Audio.sfx("al", -3.0, 0.86)
		_tas_elde = true
		await get_tree().create_timer(0.45, false).timeout
		_tas_elde = false
		Stage.grip_release(man)
		if man.rig:
			man.rig.activity = "throw_down"
		top = man.global_position + Vector3(0, 1.4, 0.75)
		get_tree().create_timer(0.7, false).timeout.connect(func():
			if is_instance_valid(man) and man.rig and not man.has_meta("left"):
				man.rig.activity = "lean_down")
	else:
		stone = EsyaModel.tas(self, 0.2, top)
	Audio.sfx("whoosh_fly", -6.0, 0.7)
	if not is_instance_valid(stone):
		_stone_falling = false
		player.ladder_no_top = false
		return
	var y1: float = player._ladder_t
	var at := l.point_at(minf(y1 + 2.3, l.height - 0.2)) + l.front_dir() * 0.4      # duranın başının az üstündeki basamak
	stone.global_position = top
	var tw := stone.create_tween()
	tw.tween_property(stone, "global_position", at, 0.8).set_ease(Tween.EASE_IN)
	await tw.finished
	player.ladder_no_top = false
	if is_instance_valid(stone) and player.ladder == l and (player._ladder_t - y1 > TAS_PAY * TIRMAN_HIZ or GameState.autotest_variant == "stonehit"):
		stone_hits += 1
		player.hurt(30.0, top)
		Audio.sfx("tas", -6.5, 1.04)
	_stone_falling = false
	hud.set_qte("")
	if is_instance_valid(stone):
		# Basamağa çarpıp dışarı seker, oyuncunun arkasından yere iner (yüzünün içinden geçiyordu)
		Audio.sfx("tas", -8.5, 0.90)
		var tw2 := stone.create_tween()
		tw2.tween_property(stone, "global_position", at + Vector3(0, 0.12, 0.95), 0.12).set_ease(Tween.EASE_OUT)
		tw2.tween_property(stone, "global_position", l.global_position + Vector3(0, 0.2, 2.4), 0.5).set_ease(Tween.EASE_IN)
		tw2.tween_callback(stone.queue_free)


var _top_man: Soldier


## Merdivenin tepesindeki savunucu sur yolunda doğuya yürüyüp uzaklaşır (oyuncu çıkınca kılıç dalgası başlar)
## Yağı döken savunucu merdiven başından iki adım geri çekilir, kılıcını çeker ve Tolga'yı bekler: sur yolundaki ilk
## dalganın ilk rakibi odur (aynı kıyafet). Eskiden 4 m yürüyüp kayboluyordu, tırmanışın karşılığı yoktu.
func _top_leave() -> void:
	var m := _top_man
	if m.rig:
		m.rig.activity = ""
	m.rotation.y = PI * 0.5
	var tw := m.create_tween()
	tw.tween_property(m, "global_position", m.global_position + Vector3(2.6, 0, 0.3), 0.9)
	tw.tween_callback(func():
		if is_instance_valid(m):
			m.equip("sword_shield", Color("7a2a24"))
			m.face_toward(ladder.top_exit())
			Audio.sfx("kilic_cek", -8.0, 1.21))


## 3. Sur yolu: iki dalga, kuleden tüfekçi. Sonra İmparator meşalelerle gelir (tespit karesi).
func _wall_fight() -> void:
	phase = "fight"
	hucum.carp()
	# Merdiven başındaki savunucu hâlâ oradaysa (oyuncu taşlarla düşüp yukarı varmadan çıkıldıysa) dövüşenlerin
	# arasında kalmasın: sur yolundan çekilmiş sayılır
	var top_at := Vector3.INF
	if is_instance_valid(_top_man):
		if _top_man.visible and _top_man.has_meta("left"):
			top_at = _top_man.global_position      # kılıcını çekmiş bekliyor: ilk rakip onun yerinden çıkar
		_top_man.set_meta("left", true)
		_top_man.visible = false
	var y := Blachernae.WALK_Y
	var zc := (Blachernae.WALL_Z0 + Blachernae.WALL_Z1) * 0.5
	var east := [Vector3(CLIMB_X + 3.6, y, zc), Vector3(CLIMB_X + 2.4, y, zc - 0.6)]
	if top_at != Vector3.INF:
		east[0] = Vector3(top_at.x, y, top_at.z)
	var west := [Vector3(CLIMB_X - 3.6, y, zc), Vector3(CLIMB_X - 2.4, y, zc + 0.4)]
	var specs := []
	for k in 2:
		specs.append({"pos": east[k], "blade": "spathion", "shield": true, "name": "SPK_DEFENDER",
			"look": {"coat": [Color("7a2a24"), Color("5a6a7a")][k], "pants": Color("3a2a22"), "hat": "helm", "mustache": true, "beard": k == 0}})
	var more := []
	for k in 3:
		more.append({"pos": west[k % 2], "blade": "spathion", "shield": k % 2 == 0, "name": "SPK_DEFENDER",
			"look": {"coat": [Color("5a2a6a"), Color("7a2a24"), Color("6a5a3a")][k], "pants": Color("3a2a22"), "hat": "helm",
			"mustache": true, "beard": k == 1}})
	player.face(east[0] + Vector3(0, 1.5, 0))
	_ekip_cekil()
	wounded.visible = true      # oyuncu yukarıdayken sur dibinde vurulur (inerken gözünün önünde beliriyordu)
	for g in _okcular:
		if g.nisanci():
			g.nisanci().call("dur")
		g.visible = false
	hud.say_chain([["SPK_TOLGA", "D30O_T_WALL"]])      # karşısında silahlı adam varken donup konuşmaz
	player.frozen = false
	var gn := Gunner.spawn(self, _gunner_spot(), player, hud, 6.0, Color("5a2a6a"), "helm", GUNNER_LOOK)
	# Zağanos'un azapları aynı merdivenden çıkıp yanına atlar; sur yolundaki nöbetçiler de kılıca davranır
	var al := {"base": ladder.point_at(0.0) + ladder.front_dir() * 0.35, "top": ladder.point_at(ladder.height - 0.3) + ladder.front_dir() * 0.3,
		"land": ladder.top_exit() - Vector3(0, 0.1, 0)}
	var r: Dictionary = await WaveRunner.run(self, hud, player, [
		{"specs": specs, "max_active": 2, "skill": 0.45, "limit": 60.0, "allies": 2, "ally_ladder": al, "rally_foes": 1, "yenik": _surdan_at, "katinda": true},
		{"specs": more, "max_active": 2, "skill": 0.48, "limit": 60.0, "allies": 2, "ally_ladder": al, "yenik": _surdan_at, "katinda": true,
		"intro": func():
			# Haberi getiren savunucu dalgayla arkadan gelir: oyuncu sesine döner (yoksa kartta konuşan, ekranda kimse yok)
			var dw := hud.find_speaker("SPK_DEFENDER")
			# Yaklaşınca haykırır: girişten koşarken uzaktaydı, kazan başındaki askerin ardında kalıyordu (personhidden)
			var wt := 0.0
			while dw and is_instance_valid(dw) and dw.global_position.distance_to(player.global_position) > 5.5 and wt < 4.0:
				await get_tree().process_frame
				if get_tree().paused:      # duraklatmada sayaç akmaz
					continue
				wt += get_process_delta_time()
				dw = hud.find_speaker("SPK_DEFENDER")
			_imparator_belirir()
			if dw:
				player.face(LivePortrait.head_of(dw))
			await hud.say("SPK_DEFENDER", "D30O_D_EMPEROR")}], "kilij")
	await gn.settle_test()
	_duel_won = r["won"]
	player.frozen = not _duel_won
	if _duel_won and is_instance_valid(gn) and gn.engaged:
		# Emir gelmeden kuleye çıkıldı: tüfekçi kılıca davranıp dövüşe katılmıştı (vurulup indirildiyse kule alındı)
		tower_won = gn.duelist == null or not is_instance_valid(gn.duelist) or not gn.duelist.alive()
		if tower_won:
			hud.soz_akisi([["SPK_TOLGA", "D30O_T_TOWER_WON"]], {"is": true})      # E inmek içindir, sözü geçmez
		await _kuleden_yuru()
	elif _duel_won:
		_hat_kur()
		hud.say_chain([["SPK_TOLGA", "D30O_T_DUEL"], ["SPK_TOLGA", "D30O_T_TOWER"]])
		await _tower_assault(gn)
	if is_instance_valid(gn):
		gunner_shots = gn.shots
		gunner_dodged = gn.dodged
		gn.stop()
	_imp_dur = true
	await Stage.settle(emperor)
	if not _duel_won:
		if not fell:
			await _surdan_at([])
		if GameState.autotest:      # oyuncu yatarken söz sürer, İmparator o sırada mazgala çıkar
			await hud.soz_bitsin()
		# Aşağıdan görülsün: İmparator mazgalların arasından bakar
		emperor.position = Vector3(CLIMB_X + 0.35, Blachernae.WALK_Y, Blachernae.WALL_Z1 - 0.3)
	# İmparator sur yolunda, meşalelerin arasında: yürüyerek kareye girer (yerinde beliriyordu). Aşağıda yatan oyuncuya
	# mazgal aralığından, arkadan çıkar: yandan gelince üç dişin içinden geçiyordu
	var eto := emperor.position if fell else IMP_YER
	if fell:
		emperor.position = eto + Vector3(0, 0, -2.2)
	elif not emperor.visible:
		emperor.position = eto + Vector3(-5.0, 0, 0)
	emperor.visible = true
	emperor.look_target = player
	if not fell:
		_dostlar_hatta()
	_imp_takimi(eto)
	hud.set_objective(tr("UI_OBJ30O_PHOTO"), emperor, 2.0)
	await Stage.approach(emperor, emperor.get_parent().to_global(eto), 0.0, 1.5)
	if fell or GameState.autotest:
		player.face(emperor.global_position + Vector3(0, 1.6, 0))
	if fell:      # mazgaldan dışarı eğilip aşağı bakar: dişlerin ardında yalnız başı seçiliyordu
		create_tween().tween_property(emperor, "rotation:x", 0.42, 0.05 if Stage.fast() else 0.8).set_trans(Tween.TRANS_SINE)
	var target := Node3D.new()
	emperor.add_child(target)
	target.position = Vector3(0, 1.6, 0)
	# Düşen kalkamaz: yerde yatarak yalnız bakıp çeker
	if fell:
		player.free_look = true
	else:
		player.frozen = false
	hud.set_objective(tr("UI_OBJ30O_PHOTO"), emperor.global_position + Vector3(0, 2.0, 0))
	cam = TespitCam.new(player, hud, target, "siege30o")
	hud.add_child(cam)
	cam.max_dist = 40.0 if fell else 7.0      # sur yolunda yanına gidilir: on yedi metreden çekilen karede kazancı öndeydi, İmparator ardında bir nokta
	cam.cone_deg = 12.0
	cam.yakin = 0.4 if fell else 0.6      # aşağıdan on iki, kuleden dönünce on altı metre: karede nokta kalıyordu
	_mesale_isigi()
	cam.taken.connect(func(path: String): _photo = path)
	for g in guards:      # sokulanı iter, yere sermez: ayıldığı yerde yine dürtülüyor, İmparator'un karesi hiç çekilemiyordu
		g.son_can = 25.0
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # kare çekilene dek beklenir (süre dolunca görev kendiliğinden kapanıyordu)
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	player.frozen = fell
	for g in guards:          # kaçış başlayana dek nöbetçiler bakar, dürtmez (_flee_loop yeniden açar)
		g.active = false
		g.son_can = 0.0
	hud.set_objective("")
	if fell:      # yerde yatarken: İmparator seslenince yukarısı dolar, söz beklenmez
		if not Stage.fast():      # gözünü ondan ayırmaz: konuşurken seçilsin (karanlık surda otuz piksellik bir gölgeydi)
			player._fov_to(0.6, 1.0)
			_yat.yakin_bakis = true
			Stage.oyuncu_don(player, emperor.global_position + Vector3(0, 1.3, 0), 0.8)
			_yat.kalk_olur = true
			hud.set_objective(tr("UI_OBJ30O_SURUN"), ladder.point_at(1.0))
		hud.soz_akisi([["SPK_TOLGA", "D30O_T_EMPEROR"], ["SPK_EMPEROR", "D30O_E_01", _takviye]], {"is": true})      # E kalkmanındır
		while _takviye_hal == 0:
			await get_tree().process_frame
		return
	# Tolga gördüğünü kareyi çekince söyler, İmparator adamlarına seslenir; oyuncu serbesttir. Onun sözüyle kapılar açılır,
	# "Sur yolu bir anda doldu" ilk muhafız çıkarken söylenir (herkes yerine dizildikten sonra söyleniyordu)
	if _yol_disi():      # kulenin ardındaki geçitteyse: muhafızlar tam oradan çıkacak
		await _kuleden_in()
	var dolar := func() -> void:      # İmparator seslenirken kapılar açılır, oyuncunun işi de başlar (on dört saniye hedefsizdi)
		_takviye()
		hud.set_objective(tr("UI_OBJ30O_GERI"), ladder.top_exit() + Vector3(0, 0.9, 0))
	await hud.say_chain([["SPK_TOLGA", "D30O_T_EMPEROR"], ["SPK_EMPEROR", "D30O_E_01", dolar]])
	hud.say_chain([["SPK_TOLGA", "D30O_T_FLOOD"]])


const IMP_YER := Vector3(-3.0, Blachernae.WALK_Y, Blachernae.WALL_Z0 + 2.4)      # tespit karesindeki yeri

## Dövüş kazanıldı: ayakta kalan nöbetçiler mızrakları önde, geri geri İmparator'un iki yanına çekilir; bizimkiler merdivenin
## önünde onlara döner. İki taraf birkaç adım arayla, bizimkilerin sırtı düşmana dönük, poz verir gibi dikiliyordu
func _hat_kur() -> void:
	_dostlar_hatta()
	var y := Blachernae.WALK_Y
	var yer: Array[Vector3] = []
	for k in 6:
		yer.append(Vector3(-1.7 - 1.3 * (k / 2), y, [3.75, 0.85][k % 2]))
	var l: Array = guards.filter(func(g: WallGuard) -> bool:
		return is_instance_valid(g) and is_instance_valid(g.soldier) and g.soldier.get_parent() == g and g.soldier.is_visible_in_tree() \
			and not g.soldier.has_meta("corpse") and g.global_position.x > -1.5 and g.global_position.x < CLIMB_X + 5.0)
	l.sort_custom(func(a: WallGuard, b: WallGuard) -> bool: return a.global_position.x < b.global_position.x)
	for g: WallGuard in l:
		if yer.is_empty():
			break
		var q: Vector3 = yer.pop_front()
		var sn := maxf(0.4, g.global_position.distance_to(q) / 1.7)
		g.soldier.set_meta("geri_yuru", true)      # yüzü bizde, geri geri
		var tw := g.create_tween()
		tw.tween_property(g, "global_position", q, sn)
		tw.tween_callback(func() -> void:
			if is_instance_valid(g.soldier):
				g.soldier.remove_meta("geri_yuru"))
	if not l.is_empty():
		Audio.sfx_at("bagir", l[0], -3.0, 0.96)


## Merdiveni tutan azaplar yolun iki kenarında, yüzleri İmparator'un adamlarına: aralarından öteki uç görünür
func _dostlar_hatta() -> void:
	var l := _wall_allies()
	for k in l.size():
		var a := l[k]
		var q := Vector3(CLIMB_X - 2.6 - 0.7 * k, Blachernae.WALK_Y, [3.7, 0.95][k])
		if Vector2(a.global_position.x - q.x, a.global_position.z - q.z).length() > 0.7:
			a.path.assign([q])
			a.run_speed = 2.2
		(func() -> void:
			while is_instance_valid(a) and not a.path.is_empty():
				await get_tree().process_frame
			if is_instance_valid(a) and a.alive() and a.is_inside_tree():
				a.create_tween().tween_property(a, "rotation:y", a.rotation.y + angle_difference(a.global_rotation.y, -PI * 0.5), 0.4)).call()


## Dövüş sürerken durduğu yer: yolun iç kenarında, oyuncunun önü açık (mazgal nöbetçisinin ardında kalıp görünmüyordu)
const IMP_DOVUS := IMP_YER + Vector3(-4.2, 0, -1.1)

## "İmparator sura çıkıyor!" dendiği an batı kulesinin kapısından çıkar, dövüşenlerin ardında meşalesiyle görünür (söz
## söyleniyor, kendisi ancak iki dövüş sonra geliyordu)
func _imparator_belirir() -> void:
	if emperor.visible:
		return
	emperor.position = IMP_YER + Vector3(-11.2, 0, -0.9)
	emperor.visible = true
	_imp_takimi(IMP_DOVUS, true)
	await Stage.approach(emperor, emperor.get_parent().to_global(IMP_DOVUS), 0.0, 1.2)
	_imp_canli()


## İmparator'un iki mızraklısı: biri bir adım önünde iç yanda, öbürü ardında dış yanda; onunla aynı hızda yürür. kapidan:
## kapıdan onunla çıkarlar. Aşağıdan bakılırken iki yandaki mazgal aralığındalar
var _imp_muhafiz: Array[Soldier] = []
var _imp_dur := false      # dövüş bitti: tespit karesindeki yerine geçer, dolaşmaz


func _imp_takimi(yer: Vector3, kapidan := false) -> void:
	if _imp_muhafiz.is_empty():
		for k in 2:
			var m := Soldier.new([Color("6a2434"), Color("5a2a3a")][k], "stand", "helm")
			for ad in ["no_talk", "climber", "no_rally"]:
				m.set_meta(ad, true)
			add_child(m)
			m.equip("spear")
			m.position = emperor.position + ([Vector3(1.2, 0, -0.7), Vector3(-1.2, 0, 0.5)][k] if kapidan or fell else Vector3(-1.2 - 1.2 * k, 0, 0))
			_imp_muhafiz.append(m)
	for k in 2:
		var m := _imp_muhafiz[k]
		if fell:
			m.position = Vector3(CLIMB_X + 0.35 + [1.9, -1.9][k], Blachernae.WALK_Y, Blachernae.WALL_Z1 - 0.5)
			m.face_toward(m.position + Vector3(0, 0, 5.0))
			continue
		# Dövüş sürerken ikisi de ardında: önündeki mızraklı onu örtüyordu
		var hedef: Vector3 = yer + ([Vector3(-1.3, 0, -0.1), Vector3(-1.6, 0, 1.2)][k] if kapidan else [Vector3(1.4, 0, -1.15), Vector3(-1.4, 0, 0.9)][k])
		for dz: float in [0.0, -0.8, -1.6]:      # mazgal önündeki nöbetçinin içinde durmaz
			if not Unclip.crowded(m, hedef + Vector3(0, 0, dz), 0.8):
				hedef.z += dz
				break
		Stage.walk_on_ground(m, hedef, _sur_y, 1.25 if kapidan else 1.55, hedef + Vector3(6.0, 0, 0))


func _sur_y(_x: float, _z: float) -> float:
	return Blachernae.WALK_Y


## Dövüş sürerken İmparator adamlarının arasında dolaşır: birine döner, başıyla onaylar, o da silahını kaldırır (iki dövüş
## boyunca elinde meşaleyle heykel gibi bekliyordu)
func _imp_canli() -> void:
	var yon := 1.0
	while is_inside_tree() and not _imp_dur:
		await get_tree().create_timer(randf_range(1.6, 2.8), false).timeout
		if _imp_dur or not is_inside_tree():
			return
		var er: Soldier = null
		for g in guards:
			var gs: Soldier = g.soldier if is_instance_valid(g) and is_instance_valid(g.soldier) else null
			if gs and gs.visible and gs.global_position.distance_to(emperor.global_position) < 9.0 and gs.global_position.distance_to(player.global_position) > 5.0 \
					and (er == null or randf() < 0.4):
				er = gs
		if er:
			emperor.look_target = er
			emperor.emote("nod")
			er.emote("cheer")
			Audio.sfx_at("bagir", er, -7.5)
			await get_tree().create_timer(1.5, false).timeout
			if _imp_dur or not is_inside_tree():
				return
		emperor.look_target = null
		await Stage.walk_on_ground(emperor, IMP_DOVUS + Vector3(1.0 * yon, 0, 0), _sur_y, 0.9)
		yon = -yon


func _gunner_spot() -> Vector3:
	return Vector3(TOWER_X - 1.6, Blachernae.WALL_H + 5.0, Blachernae.WALL_Z1 + 0.2)


## 3b. Dalgalar tutulunca: kulenin yanındaki kısa merdivenden tepeye çık, tüfekçiyi kılıçla sustur. Tırmanırken
## tüfekçi ateşe devam eder. Kaybedilirse oyuncu kuleden düşer (_duel_won false).
func _tower_assault(gn: Gunner) -> void:
	phase = "tower"
	_kule_tirman(false)
	hud.set_objective(tr("UI_OBJ30O_TOWER"), ObjectiveMarker.merdivenle(tower_ladder.point_at(tower_ladder.height)))      # önce merdivenin dibi: işaret kulenin taşını gösteriyordu
	player.frozen = false
	var top := Blachernae.WALL_H + 5.0
	var t := 0.0
	var walk := 0.0
	while not (player.ladder == null and player.global_position.y > top - 0.4):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		if GameState.autotest:
			# Bot: merdivenin önüne yürür, tutunur, çıkar
			player.face(tower_ladder.point_at(clampf(player._ladder_t + 2.0, 0.0, tower_ladder.height)))
			Input.action_press("move_forward")
			walk += get_process_delta_time()
			if walk > 25.0:
				player.global_position = tower_ladder.top_exit()
	if GameState.autotest:
		Input.action_release("move_forward")
	hud.set_objective("")
	hud.zincir_birak()      # tepede tüfekçinin karşısında "Tüfekçi hâlâ kulede" sürüyordu, o da ateş etmeden bekliyordu
	_tepe_kapat()
	# Tüfekçi tüfeği bırakır, kılıca davranır
	# "Yaklaşma! Bu tüfek dolu!" tüfekçinin kendisi: konuşurken ateş etmez, sonra kılıca davranır (eskiden önce siliniyor,
	# kart başka bir savunucunun kopyasını gösteriyordu)
	var at := _gunner_spot() + Vector3(1.4, 0.0, 1.6)
	if is_instance_valid(gn):
		gn.state = "tut"      # konuşurken de namlu Tolga'da
		if is_instance_valid(gn.soldier):
			gn.soldier.set_meta("spk", "SPK_DEFENDER")
			# Tolga namluya bakar (kuleye çıkınca kamera yere bakıyordu: tüfekçi kadrajda değildi)
			player.face(gn.soldier.global_position + Vector3(0, 1.5, 0))
	await hud.say("SPK_DEFENDER", "D30O_D_GUNNER")
	# Tüfek dolu: ateşler. Tolga yana atlarsa ıskalar, atlamazsa omzundan yaralanır (eskiden "Bu tüfek dolu!" deyip hiç
	# ateş etmeden tüfeği yere atıyordu). Boşalan tüfeği atıp kılıca davranmak artık mantıklı.
	if is_instance_valid(gn) and is_instance_valid(gn.soldier):
		hud.set_objective(tr("UI_OBJ30O_DODGE_B"))
		player.frozen = false
		var pb_hit := await gn.point_blank(GameState.diff("gun_aim"))
		_tepe_ac(1)
		hud.set_objective("")
		hud.say_chain([["SPK_TOLGA", "D30O_T_PB_HIT" if pb_hit else "D30O_T_PB_MISS"]])      # o konuşurken tüfekçi kılıcını alır
	# Tüfeği yere atar, yerdeki kılıcı alır: aynı adam (eskiden silinip yerine başka kıyafetli biri geliyordu)
	var foe: Duelist = null
	if is_instance_valid(gn):
		gunner_shots = gn.shots
		gunner_dodged = gn.dodged
		at = gn.global_position + Vector3(0.6, 0.0, 1.2)
		foe = await gn.draw_sword({"skill": 0.5, "hp": 70.0, "name": "SPK_DEFENDER"})
		gn.stop()
	player.frozen = false
	var spec: Dictionary = {"duelist": foe} if foe else {"pos": at, "blade": "spathion", "shield": false,
		"name": "SPK_DEFENDER", "skill": 0.5, "hp": 70.0, "look": GUNNER_LOOK}
	if GameState.autotest_variant == "kuledus":      # test: bot yalnız bu düelloyu kaybeder
		GameState.autotest_variant = "kuledus_lose"
	var r: Dictionary = await StoryDuel.fight(self, hud, player, [spec], "kilij", 0.5, 60.0, {"yenik": _surdan_at})
	player.frozen = true
	_tepe_ac(1)      # batı korkuluğu kalır: inmek için merdivene E ile tutunulur
	tower_won = r["won"]
	_duel_won = tower_won
	if tower_won:
		# Kuleden sur yoluna doğru bakar (yana atlayıp dövüşünce mazgala dönük kalabiliyordu: VISAUDIT wall)
		player.face(player.global_position + Vector3(-10.0, 1.9, 0.0))
		hud.soz_akisi([["SPK_TOLGA", "D30O_T_TOWER_WON"]], {"is": true})
		await _kuleden_yuru()


## Sur yolunun oynanan parçası: iki kulenin kapıları arası. Kule alınınca Tolga SUR_INIS'e iner
const YOL_UC := 14.4         # kule merdiveninin dibi 13,9: oradan fotoğraf çeken kararıp ışınlanmaz
const SUR_INIS := Vector3(12.75, Blachernae.WALK_Y + 0.05, Blachernae.WALL_Z1 - 2.1)


## Kulenin tepesinde ya da merdiveninde, yahut kapıların ardındaki geçitte
func _yol_disi() -> bool:
	var p := player.global_position
	return p.y > Blachernae.WALK_Y + 1.5 or (p.y > Blachernae.WALK_Y - 1.5 and absf(p.x) > YOL_UC)


## Dövüş sürerken kuleye çıkan: batı kenarı görünmez korkulukla kapanır (kenardan atlayıp surun dibine düşüyordu), merdiven iki yöne
## açılır (E: in). Kuleye çıkış emri gelince ikisi de başa döner
var _erken_kule := false

func _kule_tirman(erken: bool) -> void:
	if erken == _erken_kule:
		return
	_erken_kule = erken
	tower_ladder.inilir = erken
	if erken:
		_tepe_kapat()
	else:
		_tepe_ac(0)


func _kule_erken_bak() -> void:
	if phase != "fight" or GameState.autotest or _erken_kule or player.ladder != null:
		return
	if player.global_position.y > Blachernae.WALL_H + 4.6 and player.global_position.x > TOWER_X - 4.4:
		_kule_tirman(true)


## Kulenin tepesinde ya da merdivende: dibine inip basamağı bırakan inmiştir (merdivenin ayağı YOL_UC'un ötesinde kalıyor,
## orada duran oyuncunun "in" hedefi hiç bitmiyordu)
func _kulede() -> bool:
	return player.ladder != null or player.global_position.y > Blachernae.WALK_Y + 1.5


## Kule alındı: oyuncu kısa merdivenden kendisi iner (kararıp aşağıda açılıyordu); inince merdiven kaldırılır
func _kuleden_yuru() -> void:
	if _kestirme():
		await _kuleden_in()
		return
	player.frozen = false
	if GameState.autotest:
		_bot_kuleden()
	tower_ladder.set("inilir", true)
	hud.set_objective(tr("UI_OBJ30O_KULEDEN"), tower_ladder.point_at(tower_ladder.height) + Vector3(0, 0.1, 0))
	var t := 0.0
	var istem := false
	while _kulede():
		await get_tree().process_frame
		var basinda := player.ladder == null and not player.is_down and player.global_position.distance_to(tower_ladder.top_exit()) < 1.25
		if basinda != istem:
			istem = basinda
			hud.set_prompt(tr("UI_PROMPT26_DOWN") if istem else "")
		if not get_tree().paused:
			t += get_process_delta_time()
		if t > 60.0:
			await _kuleden_in()
			return
	hud.set_objective("")
	hud.set_prompt("")
	_kule_kaldir()


## =oyuncu: merdivenin tepesine geçer, E ile tutunur, S ile iner, inince altından çekilir
func _bot_kuleden() -> void:
	player.global_position = tower_ladder.top_exit() + Vector3(0, 0.05, 0)
	for k in 20:
		await get_tree().physics_frame
	for n in 5:
		if player.ladder == null:
			await _bot_e(player.global_position + tower_ladder.front_dir() * -3.0 + Vector3(0, 3.0, 0))
	Input.action_press("move_back")
	while is_inside_tree() and player.global_position.y > Blachernae.WALK_Y + 0.6:
		await get_tree().process_frame
	Input.action_release("move_back")
	player.ladder = null
	player.global_position = SUR_INIS


func _kule_kaldir() -> void:
	if not tower_ladder.is_in_group("ladder"):
		return
	tower_ladder.remove_from_group("ladder")
	for cs in tower_ladder.find_children("*", "CollisionShape3D", true, false):
		(cs as CollisionShape3D).set_deferred("disabled", true)
	# Kuleyi içeriden geri alan bir muhafız tepede belirir, merdiveni yukarıdan iter (merdiven kendi kendine kayıp yatıyordu)
	var tepe := Blachernae.WALL_H + 5.0
	var ust := Vector3(TOWER_X - 3.6, tepe, tower_ladder.global_position.z + 0.1)
	var m := Soldier.new(Color("5a6a7a"), "stand", "helm")
	m.set_meta("no_talk", true)
	m.set_meta("climber", true)
	add_child(m)
	m.equip("spear")
	m.position = ust + Vector3(3.2, 0, 0)
	await Stage.walk_on_ground(m, ust, func(_x: float, _z: float) -> float: return tepe, 2.6, ust + Vector3(-5.0, 0, 0))
	if not is_inside_tree() or _kule_yatti:
		return
	Audio.sfx_at("zorlan", m, 6.0)
	var bas := tower_ladder.global_transform
	var w := 0.0
	var tak := 0
	while w < 1.0 or (w < 6.0 and _kule_altinda()):      # sallanır; altındaki oyuncu çekilmeden devrilmez
		await get_tree().process_frame
		if get_tree().paused:
			continue
		if _kule_yatti:
			return
		w += get_process_delta_time()
		tower_ladder.global_transform = _kule_egik(bas, absf(sin(w * 6.0)) * 0.09, 0.0)
		if m.rig:
			SapTut.sallan(m, sin(w * 6.0))
		if int(w * 6.0 / PI) > tak:
			tak = int(w * 6.0 / PI)
			Audio.sfx_at("wood_creak", tower_ladder, -2.0, randf_range(0.85, 1.1))
	_kule_yatti = true
	Audio.sfx_at("whoosh_fly", tower_ladder, -4.0, 0.6)
	var tw := tower_ladder.create_tween()
	tw.tween_method(func(k: float) -> void: tower_ladder.global_transform = _kule_egik(bas, KULE_DUSUS * k, k), 0.0, 1.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		Audio.sfx("merdiven", -8.5, 0.96)
		Audio.sfx("wood_creak", -6.0, 0.7)
		Vfx.dust(self, Vector3(10.6, Blachernae.WALK_Y + 0.1, 1.2), 0.5)
		player.shake(0.2)
		if m.rig:
			m.rig.activity = "lean_down")


## Kule merdiveninin düşüşü: ayağının çevresinde batıya ve yolun iç kenarına doğru devrilir, ayağı da içe kayar. Yatınca
## yolun iç yanında durur, geçişi kapatmaz
const KULE_YON := Vector3(-0.975, 0.0, -0.22)
const KULE_DUSUS := 1.8            # dik duvardan yere: 13,4 derece geri yatıklık ve doksan derece
var _kule_yatti := false


func _kule_egik(bas: Transform3D, aci: float, kay: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP.cross(KULE_YON).normalized(), aci) * bas.basis, bas.origin + Vector3(0.1, 0.06, -0.65) * kay)


## Oyuncu merdivenin düşeceği şeritte mi
func _kule_altinda() -> bool:
	var to := player.global_position - tower_ladder.global_position
	to.y = 0.0
	var boy := to.dot(KULE_YON.normalized())
	return boy > -0.8 and boy < 7.4 and absf(to.dot(Vector3(-KULE_YON.z, 0, KULE_YON.x).normalized())) < 1.5


## Kararmada sur yoluna iner: İmparator orada görünür. Kulenin kısa merdiveni o sırada devrilmiş, yolun iç kenarında yerde
## yatar: kuleye bir daha çıkılmaz. Takviye gelirken yeniden kuleye çıkan oyuncunun yerini kaçış hesaba katmıyor, 5 m altta
## taşın içinden yürüyen muhafız onu kuleden atıyordu.
func _kuleden_in() -> void:
	await hud.fade_to(1.0, 0.4)
	player.ladder = null
	if _yol_disi():
		player.global_position = SUR_INIS
		player.face(SUR_INIS + Vector3(-10.0, 1.6, -1.0))
	if tower_ladder.is_in_group("ladder"):
		tower_ladder.remove_from_group("ladder")
		for cs in tower_ladder.find_children("*", "CollisionShape3D", true, false):
			(cs as CollisionShape3D).set_deferred("disabled", true)
	if not _kule_yatti:
		_kule_yatti = true
		tower_ladder.global_transform = _kule_egik(tower_ladder.global_transform, KULE_DUSUS, 1.0)
	await hud.fade_to(0.0, 0.4)


## Yenilgi göz önünde olur (WaveRunner ve StoryDuel'in "yenik"i): canı biten, ya da kulede süreyi dolduran oyuncu dizinin üstüne
## çöker; en yakın rakip iç yanından üstüne yürür, tekmeyle mazgalın üstünden atar. Düşerken surda kalan rakibe bakar, sur
## dibinde ayılır (yere serilip kalkıyor, rakipler çekiliyor, sonra kimse dokunmadan uçuyordu)
func _surdan_at(rakipler: Array) -> void:
	player.frozen = true
	player.show_remote(false)      # kılıç elinden gitti: yerine kumanda çıkıyor, onunla düşüp yatıyordu
	player.velocity = Vector3.ZERO
	hud.set_objective("")
	hud.set_qte("")
	var p := player.global_position
	if p.y < Blachernae.WALK_Y - 3.0:      # zaten aşağıda (tüfekçi surun dibinde vurdu): surdan uçmaz
		await _yerde_yenildi()
		return
	var kulede := p.y > Blachernae.WALK_Y + 3.0
	var g: Duelist = null
	for d: Duelist in rakipler:
		if is_instance_valid(d) and d.visible and not d.climbing() and absf(d.global_position.y - p.y) < 1.5 \
				and (g == null or d.global_position.distance_to(p) < g.global_position.distance_to(p)):
			g = d
	Audio.stinger("heart")
	player.shake(0.3)
	player.set_meta("yerde_kal", true)
	if GameState.autotest:
		player.eye_height = 0.9
	else:
		create_tween().tween_property(player, "eye_height", 0.95, 0.3).set_ease(Tween.EASE_IN)
	if g != null:
		# Rakip iç yana geçer: tekme dışarı doğru
		var ic := (Blachernae.WALL_Z1 - 2.0) if kulede else 0.5
		var dz := minf(1.25, p.z - ic)
		var yer := Vector3(p.x + (1.0 if g.global_position.x > p.x else -1.0) * sqrt(maxf(0.0, 1.5625 - dz * dz)), p.y, p.z - dz)
		var t := 0.0
		while is_instance_valid(g) and t < 1.6:
			await get_tree().process_frame
			if get_tree().paused:
				continue
			t += get_process_delta_time()
			g.target = null
			g.run_speed = 4.4
			if Vector2(g.global_position.x - yer.x, g.global_position.z - yer.z).length() < 0.5:
				break
			g.path.assign([yer])
			_cevre_ac(g)
			_goz_cevir(g.global_position + Vector3(0, 1.4, 0), clampf(get_process_delta_time() * 7.0, 0.0, 1.0))
		if is_instance_valid(g):
			g.path.clear()
			g.target = player
			g.state = Duelist.St.IDLE
			# İç yana koşarken sırtı oyuncuya dönük kalıyordu: önce yüzünü döner, sonra tekmeler
			t = 0.0
			while is_instance_valid(g) and t < 0.32:
				await get_tree().process_frame
				if get_tree().paused:
					continue
				t += get_process_delta_time()
				var o := player.global_position - g.global_position
				g.global_rotation.y = lerp_angle(g.global_rotation.y, atan2(o.x, o.z), clampf(get_process_delta_time() * 14.0, 0.0, 1.0))
				_cevre_ac(g)
				_goz_cevir(g.global_position + Vector3(0, 1.4, 0), clampf(get_process_delta_time() * 10.0, 0.0, 1.0))
			g.kick_player()
			t = 0.0
			while is_instance_valid(g) and t < LimbAnim.KICK_HIT:
				await get_tree().process_frame
				if not get_tree().paused:
					t += get_process_delta_time()
					_cevre_ac(g)
					_goz_cevir(g.global_position + Vector3(0, 1.4, 0), clampf(get_process_delta_time() * 10.0, 0.0, 1.0))
			Audio.sfx("darbe", -7.5, 0.96)
			Audio.sfx_at("kalkan_darbe", g, -7.5, 0.93)
			Fx.hitstop(0.06)
			player.shake(0.6)
	Audio.sfx("fall_scream", -3.0, 1.0)
	await _fall_off(true, g)
	# Bayılır, sur dibinde yatarken ayılır
	player.down(false)
	await get_tree().create_timer(0.05 if GameState.autotest else 0.75, false).timeout
	_lie_injured()
	while player.is_down:
		await get_tree().process_frame
	if is_instance_valid(g):
		g.target = null
	hud.say_chain([["SPK_TOLGA", "D30O_T_LOST_TOWER" if kulede else "D30O_T_LOST"]])


## Canı surun dibinde biten: olduğu yere yığılır, orada ayılır (avluda vurulduysa kararmada dışarıda, çalının dibinde)
func _yerde_yenildi() -> void:
	fell = true
	player.set_meta("yerde_kal", true)
	player.down(false)
	await get_tree().create_timer(0.75, false).timeout
	var p := player.global_position
	if p.z < Blachernae.WALL_Z1 + 1.6 or absf(p.x - CLIMB_X) > 12.0:
		await hud.fade_to(1.0, 0.4)
		player.global_position = BUSH + Vector3(0, 0.1, -0.75)
		player.face(Vector3(BUSH.x, Blachernae.WALK_Y + 1.5, Blachernae.WALL_Z0))
		await hud.fade_to(0.0, 0.5)
	_lie_injured()
	while player.is_down:
		await get_tree().process_frame
	hud.say_chain([["SPK_TOLGA", "D30O_T_LOST"]])


## Diz çöken oyuncunun burnunun dibindekiler (yanındaki azaplar) bir adım açılır: kameraya yirmi santimdeki kol kadrajın üçte
## birini kapatıyor, tekmeyi atan görünmüyordu
func _cevre_ac(g: Node3D) -> void:
	var c := player.global_position
	var adim := 3.4 * get_process_delta_time()
	for n in get_tree().get_nodes_in_group("persons"):
		var k := n as Node3D
		if k == null or k == g or not k.is_visible_in_tree() or absf(k.global_position.y - c.y) > 1.5:
			continue
		var a := k.global_position - c
		a.y = 0.0
		if a.length() > 1.3:
			continue
		var yon := a.normalized() if a.length() > 0.05 else Vector3.LEFT
		if is_instance_valid(g) and yon.dot((g.global_position - c).normalized()) > 0.6:      # tekmecinin önünden de çekilir
			yon = yon.cross(Vector3.UP)
		k.global_position += Vector3(yon.x * adim, 0, 0 if absf(yon.x) > 0.4 else -adim)


## Bakış bir noktaya döner (k: bu karedeki pay)
func _goz_cevir(q: Vector3, k: float) -> void:
	var to := q - player.camera.global_position
	player.rotation.y = lerp_angle(player.rotation.y, atan2(-to.x, -to.z), k)
	player.camera.rotation.x = lerpf(player.camera.rotation.x, atan2(to.y, maxf(0.05, Vector2(to.x, to.z).length())), k)


## Oyuncu dış kenardan aşağı, sur dibindeki çalıya düşer (sur yolundan ya da kuleden); düşerken kendisini atana bakar.
## lost false: dövüş kazanılmıştı, kaçarken muhafız omuzladı (yenilgi sayılmaz)
func _fall_off(lost := true, atan: Node3D = null) -> void:
	fell = fell or lost
	player.frozen = true
	var p := player.global_position
	var on_tower := p.y > Blachernae.WALK_Y + 3.0
	var face_z := Blachernae.WALL_Z1 + (8.0 + 0.6 if on_tower else 0.6)
	var land := BUSH + Vector3(0, 0, -0.75)      # çalının sur yanındaki dalları: ortasına inince gözü çalının koyu çekirdeği kapatıyordu
	# Önce dış kenara savrulur (mazgalın üstünden), sonra düşer
	var edge := Vector3(lerpf(p.x, land.x, 0.3), p.y + 0.8, face_z)
	var bak := atan.global_position + Vector3(0, 1.4, 0) if is_instance_valid(atan) else Vector3(p.x, p.y + 1.4, p.z - 1.5)
	Audio.sfx("whoosh_fly", -2.0, 0.6)
	var ucus := func(q: Vector3) -> void:
		player.global_position = q
		_goz_cevir(bak, 0.35)
	var tw := create_tween()
	tw.tween_method(ucus, p, edge, 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_method(ucus, edge, land + Vector3(0, 0.75, 0), 0.9 if on_tower else 0.75).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	Audio.sfx("dus_govde", -5.5, 0.93)
	player.shake(0.8)
	player.stagger(0.8)
	player.global_position = land + Vector3(0, 0.1, 0)
	player.face(Vector3(land.x, Blachernae.WALK_Y + 1.5, Blachernae.WALL_Z0))


## Çalı: birkaç yeşil top ve dal (ayak bileği yüksekliğinde gövde yok; üstüne düşülür)
func _bush(at: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	at.y += Blachernae.zemin_y(at.x, at.z)
	rng.seed = int(at.x * 13.0 + at.z * 7.0)
	# ASCI 44: yedi yeşil top ve dört çubuk yerine yaprak kartlı çalı (tek çizim)
	var xf: Array = []
	var rk: Array = []
	for k in 3:
		var o := Vector3([0.0, 0.85, -0.7][k], 0, [0.0, 0.35, 0.45][k])
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * [1.0, 0.72, 0.8][k]), at + o))
		rk.append(Color(0.86, 0.9, 0.8).darkened(rng.randf() * 0.15))
	Scenery.scatter(self, Scenery.AgacKume.ag("cali", 1.3), xf, rk).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


const KULE_MER_Z := Blachernae.WALL_Z1 - 2.1      # kule tepesindeki iki dişin arası (z 1,74…3,02)


## Tepe çıkışı kulenin döşemesi: korkuluğun üstünden içeri atlanır
class KuleMerdiveni extends Ladder:
	func top_exit() -> Vector3:
		return Vector3(TOWER_X - 3.25, Blachernae.WALL_H + 5.05, KULE_MER_Z)


## Merdivenin yanında kule yüzüne çakılı iki meşale, tepesinde nöbetçinin direkli meşalesi: tırmanırken ve inecek yer aranırken
## ekran kapkaraydı
func _kule_mesaleleri() -> void:
	for q: Vector3 in [Vector3(TOWER_X - 4.0, Blachernae.WALK_Y + 2.7, KULE_MER_Z + 1.15), Vector3(TOWER_X - 4.46, Blachernae.WALK_Y + 5.45, KULE_MER_Z + 1.0)]:
		var k := Node3D.new()
		add_child(k)
		k.position = q
		k.rotation.y = -PI * 0.5      # yerel +z duvardan dışa (batıya)
		IstHalicKit.duvar_mesalesi(k, Vector3.ZERO, 1.0, 0.24, 0.42)
		for c in k.find_children("*", "Node3D", true, false):
			if c.has_meta("gece_alevi"):
				(c as Node3D).visible = true
		var l := OmniLight3D.new()
		l.light_color = Color("ff9a40")
		l.light_energy = 1.9
		l.omni_range = 5.5
		l.set_meta("base", l.light_energy)
		k.add_child(l)
		l.position = Vector3(0, 0.35, 0.55)
		walls.lights.append(l)
	walls.lights.append(Night.torch(self, Vector3(TOWER_X - 3.75, Blachernae.WALL_H + 5.0, KULE_MER_Z + 1.05), 1.7))


## Kulenin tepesinde görünmez korkuluk (düello kuleden düşmekle bitmesin; batı yüzü merdiven tarafı açık)
func _tower_fence() -> void:
	var top := Blachernae.WALL_H + 5.0
	var zc := Blachernae.WALL_Z1 + 1.6
	for b: Array in [[Vector3(8.0, 2.0, 0.3), Vector3(TOWER_X, top + 1.0, zc + 4.0)],
			[Vector3(0.3, 2.0, 8.0), Vector3(TOWER_X + 4.0, top + 1.0, zc)],
			[Vector3(8.0, 2.0, 0.3), Vector3(TOWER_X, top + 1.0, zc - 4.0)],
			[Vector3(0.3, 2.0, 5.0), Vector3(TOWER_X - 4.0, top + 1.0, zc + 1.5)]]:
		var g := Props.solid(self, b[0], b[1], Color.WHITE)
		g.get_child(0).visible = false
		g.set_meta("no_climb", true)
	# Görünen alçak mazgallar (dış ve doğu kenar): yalnız eski sette. Yeni kalemin kulesinin kendi korkuluğu var; bu düz
	# kutular onun önünde dokusuz beyaz küpler gibi duruyordu (sahibi, 27 Kasım: tüfekçi çekimi; KUTU YASAĞI)
	for k in (4 if walls.eski else 0):
		Props.box(self, Vector3(1.1, 0.9, 0.5), Vector3(TOWER_X - 3.0 + k * 2.0, top + 0.45, zc + 3.75), Blachernae.C_STONE.darkened(0.1))
		Props.box(self, Vector3(0.5, 0.9, 1.1), Vector3(TOWER_X + 3.75, top + 0.45, zc - 3.0 + k * 2.0), Blachernae.C_STONE.darkened(0.1))


## Kulenin batı kenarının merdiven yanı (_tower_fence orayı açık bırakır), oyuncu tepedeyken görünmez korkulukla kapanır:
## "Yana atla" yazısına uyup D'ye basan kenardan düşüyor, düello iki ayrı yükseklikte başlıyordu. İlk parça korkuluk (düello
## bitene dek), ötekiler korkulukların dışında görünmez dar döşeme (yakın atış bitene dek): yana atılma ayağının altında zemin
## arar, bulamazsa sıradan zıplamaya dönüyordu. Oyuncu döşemelere basamaz, korkuluk boyunca kayar.
var _tepe_engel: Array[Node3D] = []


func _tepe_kapat() -> void:
	var top := Blachernae.WALL_H + 5.0
	var x0 := TOWER_X - 4.0
	var z0 := Blachernae.WALL_Z1 - 2.4          # kulenin iç kenarı
	for b: Array in [[Vector3(0.3, 2.0, 3.0), Vector3(x0, top + 1.0, z0 + 1.5)],
			[Vector3(1.05, 0.3, 4.0), Vector3(x0 - 0.525, top - 0.15, z0 + 2.0)],
			[Vector3(4.0, 0.3, 1.2), Vector3(x0 + 2.0, top - 0.15, z0 - 0.6)]]:
		var g := Props.solid(self, b[0], b[1], Color.WHITE)
		g.get_child(0).visible = false
		g.set_meta("no_climb", true)
		_tepe_engel.append(g)


## kalan: listenin başından kaç parça kalsın
func _tepe_ac(kalan: int) -> void:
	while _tepe_engel.size() > kalan:
		var g: Node3D = _tepe_engel.pop_back()
		if is_instance_valid(g):
			g.queue_free()


## 4. Geri çekilme: boru çalar; sur dibinde yaralı bir azap. Sırtına al, ateşlerin hizasına getir.
## İmparatorun meşalesi (sağ elde) ve kılıcı (sol kalçada): Tolga'nın "elinde meşale, belinde kılıç" dediği şey. Kök düğüme
## bağlı; İmparator sur yolunda hareketsiz poz verir, kol hareketi gerekmez. (Person.equip'te meşale türü yok.)
func _emperor_gear() -> void:
	preload("res://scripts/npc/imparator_takim.gd").tak(emperor)


## Neden geri çekiliniyor: sur yolu tutulmuşken kulelerin kapılarından bölük bölük saray muhafızı dökülür (İmparator'un
## çevresinde toplanırlar, öbür yandan da kuleden çıkarlar), mızraklar hücum edenlere doğrulur. Paşa boruyu bunun için
## çaldırır. Eskiden kazanılmış sur yolundan sebepsiz "geri!" deniyordu.
## _takviye İmparator'un sözünden sonra arka planda başlar; _reinforce yerleşmelerini bekler, Tolga gördüğünü söyler.
## Oyuncu bu sırada serbest dolaşır: bölükler yerini her karede ona göre alır (_boluk_adim).
var _takviye_hal := 0          # 0 başlamadı, 1 kapılardan çıkıyorlar, 2 yerlerindeler, 3 başka iş devraldı (kaçış, yenilgi)
## Kapıdan çıkan her asker: {s, yon (+1 batı bölüğü doğuya yürür, −1 doğu bölüğü), z (şeridi), x (batının yeri), sira,
## bekle (çıkış ânı), onde (şeridinde önündeki), yol (yürüdüğü), yurur, dik (mızrağı dik)}
var _boluk: Array[Dictionary] = []
const KAPI_X := 15.5           # kulelerin sur yoluna açılan kapıları (doğuda +, batıda −)
const ILK_SIRA := 14.7         # kapıdan çıkanın duracağı ilk yer
const SIRA_ARA := 1.1          # aynı şeritte arka arkaya duranların arası
const BOLUK_PAY := 1.35        # bölük oyuncuya bundan çok sokulmaz, oyuncu da hattını yarıp geçemez


func _reinforce() -> void:
	if _takviye_hal == 0:
		_takviye()
	while _takviye_hal < 2:
		await get_tree().process_frame


func _takviye() -> void:
	_takviye_hal = 1
	var y := Blachernae.WALK_Y
	var zc := (Blachernae.WALL_Z0 + Blachernae.WALL_Z1) * 0.5
	var taken: Array = [emperor.global_position]
	for m in _imp_muhafiz:
		taken.append(m.global_position)
	for g in guards:
		if is_instance_valid(g) and is_instance_valid(g.soldier) and g.soldier.visible:
			taken.append(g.soldier.global_position)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3031
	var coats := [Color("7a2a24"), Color("5a6a7a"), Color("8a8e96"), Color("6a5a3a"), Color("5a2a6a")]
	# Batı kulesinden (x -20, doğu yüzü x -16) İmparator'un ardına dokuz, tüfekçinin kulesinden (x 20, batı yüzü x 16)
	# oyuncunun arkasına altı muhafız. Önce çıkan en öne gider: arkadan gelen öndekinin içinden geçmez. Batının şeritleri
	# mazgal önündeki nöbetçilerin (z 3,6 ve 2,4) arasından geçer.
	var yerler: Array[Vector3] = []
	for sira in 8:
		for serit in 3:
			var c := Vector3(-5.6 - float(sira) * SIRA_ARA, y, zc + [-1.3, -0.4, 0.6][serit])
			if yerler.size() < 9 and taken.all(func(q: Vector3) -> bool: return Vector2(q.x - c.x, q.z - c.z).length() >= 0.9):
				yerler.append(c)
	for i in yerler.size():
		_boluk_ekle(coats, i, 1, yerler[i].z, yerler[i].x, 0, float(i) * 0.38 + rng.randf_range(0.0, 0.08))
	for i in 6:
		_boluk_ekle(coats, i, -1, zc + [-0.8, 0.15, 1.1][i % 3], 0.0, i / 3, float(i) * 0.38 + rng.randf_range(0.0, 0.08))
	Audio.sfx("war_cry", -7.0, 0.9)       # Tolga'nın sözünün altında
	Audio.stinger("warn", -10.0)
	var t := 0.0
	while _takviye_hal < 3:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		if _takviye_hal >= 3:
			break
		var dt := get_process_delta_time()
		t += dt
		if not _boluk_adim(dt, t) or t > 7.0:
			_takviye_hal = 2


func _boluk_ekle(coats: Array, i: int, yon: int, z: float, x: float, sira: int, bekle: float) -> void:
	var s := Soldier.new(coats[reinforcements.size() % coats.size()], "stand", "helm")
	s.set_meta("no_talk", true)
	s.set_meta("climber", true)
	add_child(s)
	# Doğu bölüğü kaçarken kovalar, dürter, öndeki merdiveni iter: hepsi mızraklı (kılıçlısı merdivene dokunmadan duruyordu)
	s.equip("spear" if yon < 0 or i % 3 != 2 else "sword_shield", Color("7a2a24"))
	s.global_position = Vector3(-KAPI_X * yon, Blachernae.WALK_Y, (Blachernae.WALL_Z0 + Blachernae.WALL_Z1) * 0.5)
	s.visible = false
	reinforcements.append(s)
	var onde: Soldier = null
	for b in _boluk:
		if b.yon == yon and absf(b.z - z) < 0.5:
			onde = b.s
	_boluk.append({"s": s, "yon": yon, "z": z, "x": x, "sira": sira, "bekle": bekle, "onde": onde, "yol": 0.0, "yurur": true, "dik": false})


## Bölüklerin bir karesi. Batı bölüğü yerine yürür. Doğu bölüğü oyuncunun 3 m ardına sokulur, geri gitmez: kaçarken hep
## arkadadır, merdivenle arasına girmez. Yer hesabı başta bir kez yapılıyordu: serbest dolaşan oyuncunun içinden geçiyor,
## ya da o dönüp gelince merdivenin tarafında kalıyorlardı. Oyuncu da iki hattı yarıp geçemez. Dönen: hâlâ yürüyen var mı
func _boluk_adim(dt: float, t: float) -> bool:
	var p := player.global_position
	var yolda := absf(p.y - Blachernae.WALK_Y) < 1.5
	var on := clampf((p.x if yolda else CLIMB_X) + 3.0, 11.0, ILK_SIRA)
	var engel: Array = _wall_allies().map(func(d: Duelist) -> Vector3: return d.global_position)
	var hareket := false
	var hat := {1: -ILK_SIRA, -1: -ILK_SIRA}      # her bölüğün en öndeki adamı (kendi yönünde)
	for b in _boluk:
		var s: Soldier = b.s
		if not is_instance_valid(s):
			continue
		var yon: float = b.yon
		var u := s.global_position.x * yon
		var hedef: float = b.x if yon > 0.0 else -(on + float(b.sira) * SIRA_ARA)
		if is_instance_valid(b.onde):
			var o: Soldier = b.onde
			hedef = minf(hedef, (o.global_position.x * yon if o.visible else -KAPI_X) - SIRA_ARA)
		if yolda and p.x * yon > u:
			hedef = minf(hedef, maxf(p.x * yon - BOLUK_PAY, -ILK_SIRA))      # kapının ağzında dikileni önüne katar
		for q: Vector3 in engel:
			if q.x * yon > u and absf(q.z - float(b.z)) < 0.7:
				hedef = minf(hedef, q.x * yon - 0.9)
		if not s.visible:
			if t < float(b.bekle):
				hareket = true
				continue
			if hedef < -KAPI_X + 0.75:      # önü dolu: kapının içinde bekler
				continue
			s.visible = true
		var kalan := hedef - u
		b.yurur = kalan > (0.01 if b.yurur else 0.35)      # yürüyen oyuncunun ardında kıpır kıpır etmez
		if b.yurur:
			hareket = true
			var adim := minf(4.2 * dt, kalan)
			u += adim
			b.yol = float(b.yol) + adim
			# Kapıdan önce ortadan çıkar, sonra şeridine kayar (yan yana koşanlar birbirinin içinden geçmesin)
			var zc := (Blachernae.WALL_Z0 + Blachernae.WALL_Z1) * 0.5
			s.global_position = Vector3(u * yon, Blachernae.WALK_Y, lerpf(zc, b.z, clampf((u + KAPI_X) / 0.9, 0.0, 1.0)))
			s.face_toward(s.global_position + Vector3(yon, 0, 0))
		else:
			s.face_toward(p if yolda else Vector3(CLIMB_X, p.y, 40.0))
		if s.rig:
			if b.yurur:
				s.rig.activity = "run_a" if fmod(float(b.yol) * 0.62, 1.0) < 0.5 else "run_b"
			else:
				# Dibindekine mızrak uzatılmaz (kameranın içinden geçiyordu): dik tutar, yolu keser
				b.dik = yolda and s.global_position.distance_to(p) < (2.5 if b.dik else 2.2)
				if s.rig.activity.begins_with("run"):
					s.rig.activity = ""
				SapTut.dibinde(s, b.dik)
		hat[int(b.yon)] = maxf(hat[int(b.yon)], u)
	if yolda:
		var x := clampf(p.x, hat[1] + BOLUK_PAY, -hat[-1] - BOLUK_PAY)
		if absf(x - p.x) > 0.001:
			player.velocity.x = 0.0
			player.move_and_collide(Vector3(clampf(x - p.x, -7.0 * dt, 7.0 * dt), 0, 0))
	return hareket


## Geri çekilme borusu: Paşa'nın "Boru çaldı, geri!" sözünden önce duyulur (davul ve tıkırtı çalıyordu; 38o'daki boru)
func _boru() -> void:
	Audio.sfx("horn", -3.0)
	hucum.sondur()
	walls.geri_cekil()      # yalnız bizim bölük değil: ova da döner (boru çalarken herkes sura koşuyordu)
	await get_tree().create_timer(0.9, false).timeout


## Kaçış sürerken evre "flee": yaralı ancak yalvardıktan sonra ("retreat") sırta alınır (hızlı inen, sahne bitmeden alabiliyordu)
func _retreat() -> void:
	phase = "flee"
	if fell:
		# Dövüş kaybedildi, oyuncu surun dibinde bacağı kırık yatıyor: bölük çekilir, o kalır; gece Grant'in çıkış kolu
		# onu bulur. Yaralı taşıma yok (eskiden "çalıya düştüm, kurtuldum" deyip bir azabı sırtında taşıyor, sonra yine de
		# esir düşüyordu)
		await _left_behind()
		await _captured()
		_outcome = "30O.2"
		Siege.record(30, _photo, "SIEGE_NOTE_30O_2")
		return
	await _reinforce()                 # oyuncu serbest: sur yolu dolarken merdivenin başına çekilir; dolunca boru çalar
	var dus := 0.0                     # havadaysa (kule merdiveninden bıraktı) ayağı yere değsin
	while not player.is_on_floor() and dus < 2.5:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		dus += get_process_delta_time()
	# Hedef ve iş yaralı yalvarınca birlikte açılır (hedef gelmişken E işe yaramıyor, Paşa'nın sözünü geçiyordu)
	var ac := func() -> void:
		phase = "retreat"
		hud.set_objective(tr("UI_OBJ30O_WOUNDED"), wounded.global_position + Vector3(0, 1.0, 0))
		player.odak_yenile()
	# Önce yaralı seslenir: iş onun sözüyle açılır. Paşa'nın emri ve Tolga'nın düşüş sözü yolda akar (yere inince on altı saniye
	# hedefsiz dinleniyordu)
	var satir: Array = [["SPK_SOLDIER", "D30O_S_WOUNDED", ac]]
	if player.global_position.y > Blachernae.WALK_Y - 2.0:
		await _flee_down()
		satir.append(["SPK_ZAGANOS", "D30O_Z_RETREAT"])
		satir.append(["SPK_TOLGA", _inis_sozu])
	else:
		await _retreat_fade()
	_okcu_don()
	player.frozen = false
	if GameState.autotest:
		await hud.say_chain(satir)
		_ilk_sozler = true
	else:
		_ilk_akis(satir)
	while phase != "retreat":
		await get_tree().process_frame
	while not carried:
		await get_tree().process_frame
		if GameState.autotest:
			_on_interact("wounded")
	hud.set_objective(tr("UI_OBJ30O_BACK"), Vector3(CLIMB_X, 1.0, SAFE_Z + 1.5))      # işaret bitiş çizgisinin ötesinde: yanında duran çizgiyi geçmiştir
	# Surdan hâlâ ok atılıyor: yaralıyla dönüş boş bir yürüyüş değil (kızaran yere ok düşer; isabet sendeletir, yavaşlatır)
	var volley := 1.2
	_slow_t = 0.0
	var zemin := func(x: float, z: float) -> float: return Blachernae.zemin_y(x, z)
	var pasa_geldi := [true]
	if not _kestirme():
		# Sözler taşırken: Paşa "düşse de kalkar"ı (açılışta sırası gelmediyse), yaralı teşekkürünü ateşlere yaklaşınca söyler;
		# Paşa o sırada karşılamaya iner (yaralı yere bırakıldıktan sonra yarım dakika söz dinleniyordu)
		pasa_geldi[0] = false
		var tesekkur := [_acilis_sira >= 4]
		var yolda: Array = [["SPK_SOLDIER", "D30O_S_THANKS"]]
		if _acilis_sira < 4:
			yolda.push_front(["SPK_ZAGANOS", "D30O_Z_URBAN", func() -> void: tesekkur[0] = true])
		_acilis_sira = 4
		hud.soz_akisi(yolda, {"bekle": func() -> bool: return not _ilk_sozler or (tesekkur[0] and player.global_position.z < SAFE_Z - 13.0)})
		_pasa_karsilar(pasa_geldi)
	while player.global_position.z < SAFE_Z:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		if GameState.autotest:
			player.global_position += Vector3(0, 0, (2.2 if GameState.flags.get("trailer", false) else 5.0) * dt)
			player.global_position.y = Blachernae.slope_y(player.global_position.z) + 0.05
			player.rotation.y = lerp_angle(player.rotation.y, PI, 1.0 - exp(-4.0 * dt))      # ateşlere bakarak yürür (surdan geri geri uzaklaşıyordu)
		_slow_t = maxf(0.0, _slow_t - dt)
		player.speed_mult = 0.35 if _slow_t > 0.0 else 0.6
		volley -= dt
		if volley <= 0.0 and player.global_position.z < SAFE_Z - 4.0:
			volley = randf_range(1.8, 3.0)
			_ok_yagdir(Vector3.BACK, randf_range(1.5, 4.0), randf_range(-2.0, 2.0))
	player.frozen = true
	hud.set_objective("")
	for g in _okcular:
		if g.nisanci():
			g.nisanci().call("dur")
	await _yarali_birak()
	player.frozen = false
	if _kestirme():
		await hud.say("SPK_SOLDIER", "D30O_S_THANKS")
	# Paşa yamaçtan inip yanına gelir (9 m öteden konuşuyordu); yürürken yamaca basar
	var bagli := [false]
	_yarayi_bagla(bagli)
	while not pasa_geldi[0]:
		await get_tree().process_frame
	await Stage.approach(zaganos, player.global_position, 2.4, 1.6, Vector3.ZERO, zemin)
	# Sözler oyuncunun elleri işteyken akar (yaralı yere bırakıldıktan sonra yirmi saniye yalnız dinleniyordu)
	await hud.soz_akisi([["SPK_ZAGANOS", "D30O_Z_END"], ["SPK_NIHAT", "D30O_N_END"]], {"is": true})
	var son := 0.0
	while not bagli[0]:      # sarmayan oyuncu bölümü kilitlemez: süre dolunca iş kapanır, başlamış sarış biter
		await get_tree().process_frame
		if not get_tree().paused:
			son += get_process_delta_time()
		_sargi_acik = son < SARGI_SURE
	_outcome = "30O.1"
	GameState.bump_stat("blachernae_held", 1, true)
	Siege.record(30, _photo, "SIEGE_NOTE_30O_%s" % _outcome.split(".")[1])


func _ilk_akis(satir: Array) -> void:
	await hud.soz_akisi(satir, {"is": true})      # E yaralıyı kaldırmanındır
	_ilk_sozler = true


var _karsiladi := false

func _pasa_karsilar(geldi: Array) -> void:
	while is_inside_tree() and player.global_position.z < SAFE_Z - 9.0:
		await get_tree().process_frame
	await Stage.approach(zaganos, Vector3(player.global_position.x, 0, SAFE_Z), 2.6, 1.7, Vector3.ZERO,
		func(x: float, z: float) -> float: return Blachernae.zemin_y(x, z))
	geldi[0] = true
	_karsiladi = true


## Ateşlerin hizasında yaralıyı omzundan indirir: eğilir, adam yanına uzanır (Paşa'nın geldiği yolun dışında, başı ondan
## öteye), bakış ona döner. Eskiden omuzda bir karede yok oluyor, teşekkürünü sahnede olmayan biri söylüyordu.
func _yarali_birak() -> void:
	var p := player.global_position
	var yol := zaganos.global_position - p
	yol.y = 0.0
	yol = yol.normalized() if yol.length() > 0.1 else Vector3.BACK
	var yan := yol.cross(Vector3.UP)
	if yan.dot(-player.global_transform.basis.z) < 0.0:
		yan = -yan                       # kameranın zaten baktığı yana
	var ayak := p + (yan + yol) * 0.72      # 1 m: konuşurken kamera başının üstüne kalkmaz (Hud._focus_speaker 1,2 m)
	ayak.y = Blachernae.zemin_y(ayak.x, ayak.z)
	var bas := (yan * 0.76 - yol * 0.65).normalized()
	var bak := ayak + bas * 1.15 + Vector3(0, 0.25, 0)
	var sirt := is_instance_valid(_carry)
	if not GameState.autotest:
		var to := bak - p
		var tw := create_tween().set_parallel(true)
		tw.tween_property(player, "rotation:y", player.rotation.y + angle_difference(player.rotation.y, atan2(-to.x, -to.z)), 0.5).set_trans(Tween.TRANS_SINE)
		tw.tween_property(player.camera, "rotation:x", atan2(to.y - Player.EYE, Vector2(to.x, to.z).length()), 0.5).set_trans(Tween.TRANS_SINE)
		player.duck(0.6, 0.6)
		await get_tree().create_timer(0.3, false).timeout
	if sirt:
		_carry.call("birak")
	YereYatir.koy(wounded, ayak, bas, {"zemin": _zemin_y, "sakin": false})
	ayak = wounded.position
	player.free_hold = Vector3.INF
	player.speed_mult = 1.0
	wounded.visible = true
	if GameState.autotest:
		wounded.global_position = ayak
		player.face(bak)
	else:
		wounded.global_position = p + yan * 0.55 + Vector3(0, 0.75, 0)
		var iner := create_tween()
		iner.tween_property(wounded, "global_position", ayak, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await iner.finished
	Audio.sfx("dus_govde", -5.0, 0.86)
	await Handover.wait(self, 0.6)


const SARGI_SURE := 25.0       # Paşa'nın sözü bittikten sonra sarma işi bu kadar açık kalır (sn)
var _sargi_acik := true


## Son iş oyuncunun: yaralının baldırını kuşakla sarar, sonra başını Paşa'ya kaldırır. bagli[0]: iş bitti ya da kapandı
func _yarayi_bagla(bagli: Array) -> void:
	var sardi: bool = await YaraSar.sar(self, hud, player, wounded, {"hedef": tr("UI_OBJ30O_SAR"),
		"istem": [tr("UI_PROMPT30O_SAR"), tr("UI_PROMPT30O_SIK")], "surer": func() -> bool: return _sargi_acik})
	bagli[0] = true
	if sardi and not Stage.fast() and is_instance_valid(zaganos):
		Stage.oyuncu_don(player, zaganos.global_position + Vector3(0, 1.5, 0), 0.7)


## Hücum bitti: sur önünde yatanlar, kalkanları ve oklar yerinde kalır (saha bir anda tertemiz oluyordu); yalnız yeni ok düşmez
func _clear_field() -> void:
	if is_instance_valid(extras):
		extras.process_mode = Node.PROCESS_MODE_DISABLED


## Oyuncu boru çalmadan surdan inmiş: boru çalar, muhafızlar mazgallara dizilip aşağıya taş ve ok yağdırır, yaralı seslenir.
## Surun dış dibindeyse ekran kararmaz, oyuncu yaralıya kendi yürür (zaten yerdeyken karartılıp başka yere konuyordu); şehir
## tarafına inmişse dönüş yolu yok: kısa kararmayla dışarıda, yaralının yanında açar.
func _retreat_fade() -> void:
	var disarida := not Stage.fast() and player.global_position.z > Blachernae.WALL_Z1 + 0.3
	await _boru()
	await hud.say("SPK_ZAGANOS", "D30O_Z_RETREAT")
	if disarida:
		_gozden_cek(emperor)
		for m in _imp_muhafiz:
			_gozden_cek(m)
	else:
		await hud.fade_to(1.0, 0.5)
		emperor.visible = false
		for m in _imp_muhafiz:
			m.visible = false
	_takviye_hal = 3
	_clear_field()
	# Sur yolundaki herkes (yatan cesetler, nöbetçiler) dolu sayılır: muhafız boş mazgala geçer
	var busy: Array = []
	for n in get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers"):
		var nd := n as Node3D
		if nd and nd.is_visible_in_tree() and not (nd is Soldier and nd in reinforcements) and absf(nd.global_position.y - Blachernae.WALK_Y) < 2.0:
			busy.append(nd.global_position)
	for ox: float in OKCU_X:      # okçuların mazgalları boş kalır: yer bulamayıp gizleniyor, yaralı taşınırken hiç ok gelmiyordu
		busy.append(Vector3(ox, Blachernae.WALK_Y, Blachernae.WALL_Z1 - 0.85))
	# Dişlerin arasındaki açıklıklar (adım 1,9 m), korkuluğun ardı: 1,4 m'lik adımla yarısı dişin içinde duruyordu
	var mx := -58.05 + 1.9 * ceilf((CLIMB_X - 25.0 + 58.05) / 1.9)
	for i in reinforcements.size():
		var s := reinforcements[i]
		var spot := Vector3.INF
		while mx < 14.6 and spot == Vector3.INF:
			var c := Vector3(mx, Blachernae.WALK_Y, Blachernae.WALL_Z1 - 0.85)
			mx += 1.9
			if Blachernae.TOWERS.any(func(tx: float) -> bool: return absf(tx - c.x) < 4.7):
				continue
			if busy.all(func(b: Vector3): return Vector2(b.x - c.x, b.z - c.z).length() > 1.0):
				spot = c
		if disarida:
			if spot == Vector3.INF:
				_gozden_cek(s)
			else:
				_mazgala_yuru(s, spot, "throw_down" if i % 3 == 0 else "lean_down")
			continue
		if spot == Vector3.INF:
			s.visible = false
			continue
		s.global_position = spot
		s.face_toward(s.global_position + Vector3(0, 0, 5.0))
		if s.rig:
			s.rig.activity = "throw_down" if i % 3 == 0 else "lean_down"
	wounded.visible = true
	if disarida:
		IsDurumu.seslen([wounded], player)
		for yan in 2:
			_bozgun_basla(yan)
		return
	player.global_position = Vector3(CLIMB_X - 1.6, Blachernae.slope_y(Blachernae.WALL_Z1 + 2.4) + 0.05, Blachernae.WALL_Z1 + 2.4)
	_start_rout()
	player.face(wounded.global_position + Vector3(0, 0.3, 0))
	await hud.fade_to(0.0, 0.5)


## Sur yolundaki kişi oyuncunun kadrajından çıkınca çekilir (göz önünde yok olmaz)
func _gozden_cek(k: Node3D) -> void:
	while is_instance_valid(k) and k.is_inside_tree() and k.visible and player.camera.is_position_in_frustum(k.global_position + Vector3(0, 1.2, 0)):
		await get_tree().process_frame
	if is_instance_valid(k):
		k.visible = false


func _mazgala_yuru(s: Soldier, yer: Vector3, is_: String) -> void:
	await Stage.walk_on_ground(s, yer, func(_x: float, _z: float) -> float: return Blachernae.WALK_Y, randf_range(2.6, 3.4), yer + Vector3(0, 0, 5.0))
	if is_instance_valid(s) and s.rig:
		s.rig.activity = is_


## Kaçanlar oyuncunun gözü önünde belirmez: o yan kadrajdan çıkınca koşuya kalkarlar (6 sn'de çıkmazsa o yan boş kalır)
func _bozgun_basla(yan: int) -> void:
	var t := 0.0
	var x0 := CLIMB_X - 17.0 if yan == 0 else CLIMB_X + 5.0
	while [0.0, 6.0, 12.0].any(func(d: float) -> bool: return player.camera.is_position_in_frustum(
			Vector3(x0 + d, Blachernae.slope_y(Blachernae.WALL_Z1 + 4.0) + 1.0, Blachernae.WALL_Z1 + 4.0))):
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t += get_process_delta_time()
		if t > 6.0:
			return
	_start_rout(true, [], [yan])


# ================================================================ panik inişi

## 4a. Panik inişi (sur yolu tutulduysa): boru çalınca herkes merdivene. Saray muhafızları mızrakları indirip sur yolunda
## arkamızdan gelir; yakalarsa omuzlayıp mazgalın üstünden çalıya atar. Merdivene tepeden tutunulur (S ile inilir, Shift
## hızlı). Merdivendeyken tepeye varan muhafız merdiveni iter: merdiven sallanır; dibe yetişilemezse merdivenle birlikte
## ovaya devrilip çalıya savrulunur, yetişilirse boş merdiven yana yıkılır. Geç kalan bir azap tam o an tepeye varır,
## durumu görünce kayarak iner; dövüşte yanımıza çıkan azaplar da kaçar: biri mazgal aralığından atlar, öbürü önce yanlış
## yöne (İmparator'un muhafızlarına) koşar. Eskiden ekran kararıyor, oyuncu kendini sur dibinde buluyordu (kullanıcı:
## "iniş sahnemizi oynamamız lazım, panikle kaçmamız lazım, komedi").
func _flee_down() -> void:
	_late = _late_azap()
	wounded.visible = true
	var allies := _wall_allies()
	var crenels := _crenels(allies)
	# Kaçanların ordugâhta durduğu yerler (bozgundakiler buralara varmaz: iç içe durmasınlar)
	var ends: Array = [Vector3(CLIMB_X - 6.0, 0.0, SAFE_Z + 7.0)]      # Zağanos (7, 42) ile iç içe durmasın
	for c: float in crenels:
		ends.append(Vector3(c, 0.0, SAFE_Z + 9.5))
	_clear_field()
	_start_rout(false, ends)
	_azap_pop(_late)
	await _boru()
	# Boru çalar çalmaz muhafızlar yürür. Merdivenin başında geç kalan azap vardır: sözünün ortasında kayıp iner, yol açılır
	# (paşa ve azap konuşurken merdiven on saniye tutulmuyordu)
	var chasers := _chasers()
	for i in allies.size():
		_ally_flee(allies[i], crenels[i], i, ends[i + 1])
	player.frozen = false
	player.ladder_no_top = true
	_azap_yol_ver(ends[0])
	await _flee_loop(chasers)
	for a in ["move_back", "sprint"]:
		Input.action_release(a)
	player.frozen = false
	player.ladder = null
	player.ladder_no_top = false
	hud.set_qte("")
	hud.set_objective("")
	for rt in _routs:
		if is_instance_valid(rt):
			rt.player = player
	# Muhafızlar mazgallara: aşağıya taş atar, bakar
	for i in chasers.size():
		var s: Soldier = chasers[i][0] as Soldier if is_instance_valid(chasers[i][0]) else null
		if is_instance_valid(s):
			s.face_toward(s.global_position + Vector3(0, 0, 5.0))
			if s.rig:
				s.rig.activity = "throw_down" if i % 2 == 0 else "lean_down"
	_inis_sozu = "D30O_T_RIDE" if rode else ("D30O_T_SHOVED" if shoved else "D30O_T_DOWN_OK")


var _inis_sozu := ""           # yere inince Tolga'nın sözü: yaralıya yürürken söylenir
var _ilk_sozler := false       # iniş, "geri!" ve yaralının yalvarışı bitti


var _yol_acik := false         # azap indi: merdivene tutunulur

## Azap "Yetiştim! Kavga nerede? …Geri mi?" der, durumu görür, kayarak iner; merdiven o an boşalır
func _azap_yol_ver(end: Vector3) -> void:
	# Tolga'nın sözü bitsin: azap konuşmadan kayıp iniyor, "Yetiştim!" o aşağıdayken duyuluyordu
	await hud.soz_bitsin()
	if _flee_done or not is_inside_tree():
		return
	var soz := [false]
	hud.say_chain([["SPK_AZAP", "D30O_A_LATE", func() -> void: soz[0] = true]])
	if GameState.autotest:
		player.face(_late.global_position + Vector3(0, 1.5, 0))
	var t := 0.0
	while (_kestirme() and hud.chain_busy()) or (is_instance_valid(_late) and _late.has_meta("popping")) \
			or (not _kestirme() and (t < 2.3 or not soz[0]) and t < 9.0):
		await get_tree().process_frame
		if not is_inside_tree() or _flee_done:
			return
		if soz[0] and not get_tree().paused:
			t += get_process_delta_time()
	if is_instance_valid(_late):
		_azap_slide(_late, end)
	await get_tree().create_timer(0.5, false).timeout
	if _flee_done or not is_inside_tree():
		return
	_yol_acik = true
	hud.set_objective(tr("UI_OBJ30O_FLEE"), ladder.top_exit() + Vector3(0, 0.9, 0))      # basılacak yer: işaret mazgalın dışında, boşluktaydı
	hud.bark("SPK_DEFENDER", "D30O_D_CHASE", 1.6)
	Audio.sfx("war_cry", -6.0, 1.1)
	await get_tree().create_timer(1.2, false).timeout
	if player.ladder == null and not player.frozen and not _flee_done:
		hud.bark("SPK_TOLGA", "D30O_T_PANIC", 2.2)


## Kaçış: muhafızlar yürür, merdivene tepeden tutunulur, tepeye varan muhafız merdiveni iter. Biri bitene dek (_flee_done).
func _flee_loop(chasers: Array) -> void:
	var t := 0.0
	var grab_t := -1.0
	var avluda := 0.0      # surun ardına (avluya) atlayan kaçmış sayılmaz: savunanlar oradan kovar, uzarsa hikâye yürür
	var lead: Soldier = chasers[0][0]
	var push_spot := Vector3(CLIMB_X + 0.65, Blachernae.WALK_Y, Blachernae.WALL_Z1 - 1.0)
	var sprint := GameState.autotest_variant == "sprint"
	_flee_done = false
	for g in guards:
		g.active = true
	while not _flee_done:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		if _yol_acik or grab_t >= 0.0:      # merdiven boşalana dek yakalama süresi işlemez
			t += dt
		var pp := player.global_position
		var on_walk := grab_t < 0.0 and player.ladder == null and pp.y > Blachernae.WALK_Y - 0.8 and not player.frozen
		if grab_t < 0.0 and pp.z < Blachernae.WALL_Z0 - 0.3 and pp.y < Blachernae.WALK_Y - 6.0:
			avluda += dt if _yol_acik else 0.0
		if grab_t < 0.0 and player.ladder == null and pp.y < Blachernae.WALK_Y - 6.0 and player.is_on_floor() and (pp.z > Blachernae.WALL_Z1 - 0.5 or avluda > 60.0):
			made_it = true      # merdiveni beklemedi, mazgaldan atladı: merdiven arkasından boş yıkılır
			grab_t = t
		# Merdivenin başına varınca tutunur (tepeden inilir; sur yolundan W ile tutunulamıyordu)
		if on_walk and _yol_acik:
			var te := ladder.top_exit()
			if Vector2(pp.x - te.x, pp.z - te.z).length() < 1.8:      # 1,25'te iki adım ötede mızraklara bakıp kalınıyordu
				_grab_ladder()
				grab_t = t
				on_walk = false
		if GameState.autotest and not player.frozen:
			if on_walk and t > 0.4:
				player.global_position = ladder.top_exit()
			var down := player.ladder == ladder
			if down:
				Input.action_press("move_back")
			else:
				Input.action_release("move_back")
			if down and sprint:
				Input.action_press("sprint")
			else:
				Input.action_release("sprint")
		# Muhafızlar: öndeki oyuncunun peşinde; oyuncu merdivendeyse öndeki merdivenin başına (iter), ötekiler arkasında
		var near := _walk_people(chasers)
		for c: Array in chasers:
			var s: Soldier = c[0] as Soldier if is_instance_valid(c[0]) else null
			if not is_instance_valid(s) or s == _iten:      # merdiveni iten: mızrağı _push_ladder oynatır
				continue
			var want: Vector3
			if s == lead and grab_t >= 0.0:
				want = push_spot if not pushed else s.global_position
			elif grab_t >= 0.0 or player.frozen:
				want = s.global_position        # ötekiler yerinde kalır, mızrak dürter (merdivenin başına giden yolu kesmez)
			else:
				# Yol açılana dek mızrakları doğrultup iki adım öteden sıkıştırırlar, dokunmazlar
				var wx := maxf(pp.x + (0.8 if _yol_acik else 2.4), CLIMB_X + (1.3 if _yol_acik else 1.9)) + float(c[1])
				want = Vector3(wx, Blachernae.WALK_Y, clampf(pp.z, 0.8, 3.8) if s == lead else float(c[2]))
			# Öndeki 5 sn'dir merdivene varamadıysa önündekinden yol istemez: beklenirse merdiven kimse itmeden sallanıyordu
			var yol_ac := s == lead and grab_t >= 0.0 and not pushed and t - grab_t > 5.0
			_chase_step(c, want, dt, [] as Array[Node3D] if yol_ac else near, grab_t < 0.0 and not player.frozen)
		# Sur yolunda yakalandı (ya da merdivene hiç gitmedi)
		if on_walk and t > 1.2:
			var by: Soldier = null
			for c: Array in chasers:
				var s: Soldier = c[0] as Soldier if is_instance_valid(c[0]) else null
				if is_instance_valid(s) and Vector2(s.global_position.x - pp.x, s.global_position.z - pp.z).length() < 0.85:
					by = s
			if by == null and t > (14.0 if GameState.autotest else 32.0):
				by = lead
			if by:
				await _shoved_off(by)
				return
		# Merdivenin başına varan muhafız iter (oyuncu tutunduktan PUSH_AFTER sn sonra: koşarak inen yetişir, ağır inen
		# merdivenle devrilir; dibe yetişmişse de boş iter)
		if grab_t >= 0.0 and not pushed and t - grab_t > PUSH_AFTER and is_instance_valid(lead) and lead.global_position.distance_to(push_spot) < 0.3:
			_push_ladder(lead, minf(t - grab_t - PUSH_AFTER, dt))
		if grab_t >= 0.0 and not pushed and t - grab_t > 8.0:
			_push_ladder(null)          # muhafız takıldıysa merdiven yine itilir
		if grab_t >= 0.0 and not made_it and not rode and player.ladder == null and not player.frozen and pp.y < 2.0:
			made_it = true


## Sur yolundaki kişiler (kovalayanların çarpmaması için; yerde yatan ceset sayılmaz)
func _walk_people(chasers: Array) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var mine: Array = chasers.map(func(c: Array): return c[0])
	for n in get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers"):
		var nd := n as Node3D
		if nd == null or nd in mine or not nd.is_visible_in_tree() or nd.has_meta("corpse"):
			continue
		var q := nd.global_position
		if absf(q.y - Blachernae.WALK_Y) < 1.2 and q.x > CLIMB_X - 2.0 and q.x < TOWER_X:
			out.append(nd)
	return out


## Bir muhafızın adımı: hedefe yürür (önündekinin içine girmez), yürürken koşu adımı, durunca mızrağı ileri dürter
func _chase_step(c: Array, want: Vector3, dt: float, near: Array[Node3D], at_player: bool) -> void:
	var s := c[0] as Soldier
	var p := s.global_position
	var to := Vector3(want.x - p.x, 0.0, want.z - p.z)
	var d := to.length()
	var moving := false
	if d > 0.06:
		var nxt := p + to / d * minf(CHASE_SPEED * dt, d)
		var free := true
		var others: Array = near.duplicate()
		for o: Array in _chasers_cache:
			if o[0] != s and is_instance_valid(o[0]):
				others.append(o[0])
		for o in others:
			var q := (o as Node3D).global_position
			var dn := Vector2(q.x - nxt.x, q.z - nxt.z).length()
			if dn < 0.65 and dn < Vector2(q.x - p.x, q.z - p.z).length():
				free = false
				break
		if free:
			s.global_position = nxt
			c[3] = float(c[3]) + nxt.distance_to(p)
			moving = true
	var look := player.global_position if at_player else ladder.point_at(ladder.height)
	s.face_toward(Vector3(look.x, p.y, look.z))
	if s.rig:
		if moving:
			s.rig.activity = "run_a" if fmod(float(c[3]) * 1.3, 1.0) < 0.5 else "run_b"
		elif at_player and s.global_position.distance_to(player.global_position) < 2.6:
			if s.rig.activity.begins_with("run"):
				s.rig.activity = ""
			SapTut.sallan(s, 1.0 if fmod(_t * 1.7 + float(c[1]), 1.0) < 0.35 else -1.0)
		else:
			if s.rig.activity.begins_with("run"):
				s.rig.activity = ""
			SapTut.git(s, "nobet")


## Kovalayanlar: doğu bölüğü (kulenin kapısından gelip oyuncunun arkasında dizilmişler); azsa kapının içinde sırasını
## bekleyenler de çıkar. Her biri: [asker, öndekine göre x farkı, şeridi (z), yürüdüğü yol]
func _chasers() -> Array:
	_takviye_hal = 3
	var px := player.global_position.x
	var list: Array[Soldier] = []
	for s in reinforcements:
		if is_instance_valid(s) and s.visible and s.global_position.x > maxf(px, CLIMB_X) + 0.4:
			list.append(s)
	for b in _boluk:
		if list.size() < 2 and b.yon < 0 and not b.s in list:
			if not (b.s as Soldier).visible:
				(b.s as Soldier).visible = true
				(b.s as Soldier).global_position = Vector3(KAPI_X, Blachernae.WALK_Y, b.z)
			list.append(b.s)
	# Öndeki: merdivenin başına en yakın olan (iterken ötekilerin önünden geçmez); ötekiler en az 0,9 m arkasında yürür
	var spot := Vector3(CLIMB_X, Blachernae.WALK_Y, Blachernae.WALL_Z1 - 1.0)
	list.sort_custom(func(a: Soldier, b: Soldier) -> bool: return a.global_position.distance_to(spot) < b.global_position.distance_to(spot))
	list[0].set_meta("spk", "SPK_DEFENDER")
	var out: Array = []
	var x0 := list[0].global_position.x
	for i in list.size():
		var s := list[i]
		out.append([s, maxf(s.global_position.x - x0, i * 0.9), s.global_position.z, 0.0])
	_chasers_cache = out
	return out


## Merdivene tepeden tutunur: yüzü sura dönük, en üst basamaklarda; S ile inilir
func _grab_ladder() -> void:
	player.ladder = ladder
	player._ladder_t = ladder.height - 0.7
	player.ladder_side = 0.0
	player.velocity = Vector3.ZERO
	player.face(ladder.point_at(ladder.height - 2.6))
	hud.set_objective("")
	hud.set_qte(tr("UI_HINT30O_DOWN"))
	hud.bark("SPK_TOLGA", "D30O_T_DONTLOOK", 2.2)
	Audio.sfx("wood_creak", -10.0, 1.2)


## Muhafız merdivenin başını mızrağıyla iter: merdiven surdan ayrılıp geri çarpa çarpa sallanır, sonra devrilir.
## Oyuncu hâlâ yukarıdaysa merdivenle birlikte ovaya devrilir; son basamaklardaysa atlar, merdiven boş yıkılır.
## gec: itme anı kare arasında kaldıysa geçen süre (sallanmadan düşülür). Sallanma, merdivenden inişle aynı saatte (fizik adımı)
## sayılır: kare sayacıyla 0,4 sn'lik karelerde (yavaş makine) 1,3 sn 1,6'ya yuvarlanıyor, ağır inen de dibe yetişiyordu.
func _push_ladder(g: Soldier, gec := 0.0) -> void:
	pushed = true
	_iten = g
	_ladder_solid(false)
	if g:
		g.face_toward(Vector3(CLIMB_X, g.global_position.y, Blachernae.WALL_Z1 + 2.0))
	hud.bark("SPK_DEFENDER", "D30O_D_PUSH", 1.6)
	Audio.sfx("zorlan", 2.0, 1.04)
	if player.ladder == ladder:
		get_tree().create_timer(0.6, false).timeout.connect(func():
			if player.ladder == ladder:
				hud.bark("SPK_TOLGA", "D30O_T_WOBBLE", 1.8))
	var w := gec
	var knocks := 0
	while w < WOBBLE:
		await get_tree().physics_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		w += get_physics_process_delta_time()
		var sw := sin(w * 8.0)
		ladder.rotation.x = absf(sw) * (0.04 + 0.11 * w / WOBBLE)
		if g and is_instance_valid(g) and g.rig:
			SapTut.sallan(g, sw)
		# Her geri çarpışta tahta taşa vurur
		if int(w * 8.0 / PI) > knocks:
			knocks = int(w * 8.0 / PI)
			Audio.sfx("wood_creak", -8.0, randf_range(0.8, 1.1))
	hud.set_qte("")
	if player.ladder == ladder and player._ladder_t > SAFE_T:
		await _ride()
	else:
		if player.ladder == ladder:
			player.ladder = null              # son basamaklardan atlar
			made_it = true
		await _topple_empty()
	_flee_done = true


## Merdivenle birlikte devrilir: merdiven ovaya doğru yıkılır (oyuncu tutunduğu basamakta, kamera surun tepesine, itip
## bakakalan muhafızlara dönük); yere yaklaşınca yana, çalıya savrulur; merdiven yanına çarpar.
func _ride() -> void:
	rode = true
	var t_on := clampf(player._ladder_t, 0.0, ladder.height - 0.5)
	player.frozen = true
	player.ladder = null
	Audio.sfx("fall_scream", -2.0, 1.0)
	Audio.sfx("whoosh_fly", -4.0, 0.6)
	var a0 := ladder.rotation.x
	var a1 := deg_to_rad(TILT + 89.6)
	var fling_at := deg_to_rad(TILT + 52.0)
	var land := _ride_land(t_on, deg_to_rad(52.0))
	_bush(land)                                # savrulacağı yerde çalı (kamera surda; arkada kalır)
	var k := 0.0
	var flung := false
	var fly: Tween
	while k < 1.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		k = minf(k + get_process_delta_time() / 1.8, 1.0)
		ladder.rotation.x = lerpf(a0, a1, k * k)
		if not flung:
			player.global_position = ladder.point_at(t_on) + ladder.front_dir() * 0.42
			# Bakış surun tepesine (muhafızlar uzaklaşır), biraz da merdivenin ucuna
			player.face(ladder.point_at(ladder.height).lerp(Vector3(CLIMB_X + 0.6, Blachernae.WALK_Y + 1.4, Blachernae.WALL_Z1 - 1.0), 0.75))
			if ladder.rotation.x >= fling_at:
				flung = true
				var from := player.global_position
				var top := from.lerp(land, 0.4) + Vector3(0, 0.9, 0)
				fly = create_tween()
				fly.tween_method(func(u: float):
					player.global_position = from.lerp(top, u).lerp(top.lerp(land + Vector3(0, 0.75, 0), u), u), 0.0, 1.0, 0.5)
	_crash_fx()
	if fly and fly.is_running():
		await fly.finished
	Audio.sfx("dus_govde", -5.5, 0.93)
	Vfx.dust(self, land, 0.6)
	player.global_position = land + Vector3(0, 0.1, 0)
	player.shake(0.9)
	preload("res://scripts/ui/tutanak.gd").yaz("merdiven", 1.2)
	player.stagger(0.8)
	player.hurt(10.0, ladder.point_at(ladder.height), true)
	player.face(Vector3(CLIMB_X, Blachernae.WALK_Y + 1.2, Blachernae.WALL_Z1 - 0.6))


## Savrulma yeri: merdiven surdan r kadar ayrıldığında oyuncunun altının biraz yanı (merdivenin düştüğü çizginin dışı)
func _ride_land(t_on: float, r: float) -> Vector3:
	var p := ladder.global_position + Vector3(0, cos(r), sin(r)) * t_on + Vector3(0, -sin(r), cos(r)) * 0.42
	return Vector3(CLIMB_X + 1.9, 0.0, clampf(p.z + 0.8, Blachernae.WALL_Z1 + 6.0, 22.0))


## Boş merdiven yana (batıya, surun dibine) yıkılır
func _topple_empty() -> void:
	Audio.sfx("whoosh_fly", -6.0, 0.5)
	var tw := ladder.create_tween()
	tw.tween_property(ladder, "rotation:x", 0.0, 0.25)
	tw.tween_property(ladder, "rotation:z", deg_to_rad(89.0), 1.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	_crash_fx()


## Merdiven yere çarpar: boyunca toz, gümleme
func _crash_fx() -> void:
	Audio.sfx("merdiven", -7.5, 0.90)
	for u: float in [0.3, 0.6, 0.9]:
		var at := ladder.point_at(ladder.height * u)
		Vfx.dust(self, Vector3(at.x, 0.1, at.z), 0.5)
	if player.global_position.distance_to(ladder.global_position) < 14.0:
		player.shake(0.4)


## Devrilen merdiven: tutunulmaz, içinden geçilir (yerde yatan merdiven yürüyüşü kesmesin)
func _ladder_solid(on: bool) -> void:
	if not on and ladder.is_in_group("ladder"):
		ladder.remove_from_group("ladder")
	for cs in ladder.find_children("*", "CollisionShape3D", true, false):
		(cs as CollisionShape3D).set_deferred("disabled", not on)


## Sur yolunda yakalandı: muhafız mızrağının sapıyla omuzlar, oyuncu mazgalın üstünden çalıya uçar (yenilgi sayılmaz)
func _shoved_off(g: Soldier) -> void:
	shoved = true
	player.show_remote(false)
	hud.set_objective("")
	if g and is_instance_valid(g):
		g.face_toward(player.global_position)
		if g.rig:
			if not SapTut.durt(g, 0.1, "dik"):      # mızraksız: kalkanıyla iter
				g.rig.activity = "thrust_b"
	Audio.sfx("zorlan", 3.0)
	Audio.sfx("fall_scream", -3.0, 1.1)
	var from := g.global_position if g and is_instance_valid(g) else player.global_position
	await _fall_off(false, g)
	player.hurt(8.0, from, true)
	_flee_done = true


# ---------------------------------------------------------------- kaçan azaplar

## Geç kalan azap: merdivenin üst basamaklarında (sur yolundan görünmez), boruyla birlikte başını mazgaldan uzatır
func _late_azap() -> Soldier:
	var s := Soldier.new(Color("8a6a4a"), "stand", "azap")
	s.set_meta("spk", "SPK_AZAP")
	s.set_meta("no_talk", true)
	s.set_meta("climber", true)
	add_child(s)
	_on_ladder(s, ladder.height - 2.6)
	return s


## Merdivende (t: ellerin yüksekliği): yüzü sura dönük, ayakları basamakta. lift: en üstte göğsü mazgal aralığından görünsün
## Ortak tırmanma animasyonu: gövde merdivene paralel, eller ve ayaklar basamaklarda (ellerin yüksekliği t → kökün
## merdiven metresi t − 1,55); lift (0..0,5): tepeden bakış, kalça merdivenin ucuna kadar çıkar, ucunu geçmez.
func _on_ladder(s: Node3D, t: float, lift := 0.0) -> void:
	var ca: Node = CLIMB.of(s)
	if ca == null:
		ca = CLIMB.attach(s, ladder, t - 1.55, "30o")
	ca.follow(t - 1.55)
	ca.peek = clampf(lift / 0.5, 0.0, 1.0)      # tepede başını mazgaldan uzatır (merdivenin ucunu geçmeden)


func _azap_pop(s: Soldier) -> void:
	s.set_meta("popping", true)
	var t0 := ladder.height - 2.6
	var u := 0.0
	while u < 1.0:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		if not is_instance_valid(s):
			return
		u = minf(u + get_process_delta_time() / 1.3, 1.0)
		_on_ladder(s, lerpf(t0, ladder.height, u), 0.5 * u)
	s.remove_meta("popping")


## Durumu görür, kayarak iner (basamaklara basmadan), dipte sendeler, ordugâha koşar
func _azap_slide(s: Soldier, end: Vector3) -> void:
	Audio.sfx_at("ip_sur", s, -1.0)
	var t0 := ladder.height
	var u := 0.0
	var sca: Node = CLIMB.of(s)
	if sca:
		sca.sliding = true          # basamaklara basmadan: eller dikmelerde kayar
	while u < 1.0:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		if not is_instance_valid(s):
			return
		u = minf(u + get_process_delta_time() / 1.1, 1.0)
		_on_ladder(s, lerpf(t0, 0.9, u * u), 0.5 * (1.0 - u))
	sca = CLIMB.of(s)
	if sca:
		sca.release(true, "")
	Audio.sfx_at("inis", s, -9.5)
	Vfx.dust(self, s.global_position, 0.35)
	if s.rig:
		s.rig.activity = "lean_down"
	await get_tree().create_timer(0.35, false).timeout
	await _run_off(s, end, 4.2)


## Yerde bir noktaya koşar (koşu adımı), varınca soluklanır
func _run_off(s: Soldier, end: Vector3, speed: float) -> void:
	var walked := 0.0
	while is_instance_valid(s):
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		var p := s.global_position
		var to := Vector3(end.x - p.x, 0.0, end.z - p.z)
		if to.length() < 0.15:
			break
		var st := to.limit_length(speed * get_process_delta_time())
		s.global_position = Vector3(p.x + st.x, Blachernae.zemin_y(p.x + st.x, p.z + st.z), p.z + st.z)
		s.face_toward(end)
		walked += st.length()
		if s.rig:
			s.rig.activity = "run_a" if fmod(walked * 0.9, 1.0) < 0.5 else "run_b"
	if is_instance_valid(s) and s.rig:
		s.rig.activity = "lean_down"


## Dövüşte merdivenden yanımıza çıkan azaplar (Duelist dostlar): sur yolunda, ayakta olanlar
func _wall_allies() -> Array[Duelist]:
	var out: Array[Duelist] = []
	for n in get_tree().get_nodes_in_group("sight_dodgers"):
		var d := n as Duelist
		if d and d.team == 0 and d.alive() and d.is_visible_in_tree() and absf(d.global_position.y - Blachernae.WALK_Y) < 1.5 \
				and absf(d.global_position.x - CLIMB_X) < 12.0:
			out.append(d)
	# Mazgala yakın olan önce atlar; öbürü önce yanlış yöne koşar
	out.sort_custom(func(a: Duelist, b: Duelist) -> bool: return a.global_position.z > b.global_position.z)
	return out.slice(0, 2)


## Her dosta bir mazgal aralığı (mazgallar x = −59 + 1,9k; aralıkların ortası 0,95 kaydırılmış): merdivenin ve kazanın
## yanı değil, kulenin önü değil, ikisi aynı aralıktan değil
func _crenels(allies: Array[Duelist]) -> Array[float]:
	var out: Array[float] = []
	for d in allies:
		var best := INF
		var bx := d.global_position.x
		for k in 70:
			var cx := -58.05 + 1.9 * k
			if absf(cx - CLIMB_X) < 1.4 or absf(cx - (CLIMB_X - 6.0)) < 1.3 or cx > TOWER_X - 5.0 or cx in out:
				continue
			if absf(cx - bx) < absf(best - bx):
				best = cx
		out.append(best)
	return out


## Dost azap kaçar: mazgal aralığına koşar, atlar, iner, ordugâha topallar. i 1: önce İmparator'un muhafızlarına doğru
## koşar, durur, döner.
func _ally_flee(d: Duelist, cx: float, i: int, end: Vector3) -> void:
	await get_tree().create_timer(0.5 + 1.1 * i, false).timeout
	if not is_instance_valid(d) or not d.alive():
		return
	d.target = null
	d.run_speed = 4.2
	if i == 1:
		d.path = [Vector3(d.global_position.x - 2.6, Blachernae.WALK_Y, d.global_position.z)]
		await _path_done(d, 2.5)
		if not is_instance_valid(d):
			return
		if d.body:
			d.body.set_meta("spk", "SPK_AZAP")
		hud.bark("SPK_AZAP", "D30O_AZ_WRONG", 1.8)
		await get_tree().create_timer(0.8, false).timeout
		if not is_instance_valid(d):
			return
	d.path = [Vector3(cx, Blachernae.WALK_Y, Blachernae.WALL_Z1 - 0.65)]
	await _path_done(d, 3.0)
	if not is_instance_valid(d) or not d.alive():
		return
	d.path.clear()
	d.set_process(false)
	d.rotation.y = 0.0
	if d.body:
		d.body.set_meta("airborne", true)
	Audio.sfx_at("fall_scream", d, -4.0)
	await _leap(d, cx)
	if not is_instance_valid(d):
		return
	if d.body:
		d.body.remove_meta("airborne")
	d.set_process(true)
	d.run_speed = 2.0
	d.path = [end]


func _path_done(d: Duelist, limit: float) -> void:
	var w := 0.0
	while is_instance_valid(d) and not d.path.is_empty() and w < limit:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		w += get_process_delta_time()


## Mazgal aralığından atlayış: kalkar, dışarıya doğru düşer (bacaklar boşlukta koşmaya devam eder), yere iner
func _leap(n: Node3D, cx: float) -> void:
	var from := n.global_position
	var peak := Vector3(cx, Blachernae.WALK_Y + 1.25, Blachernae.WALL_Z1 + 0.55)
	var land := Vector3(cx, Blachernae.zemin_y(cx, Blachernae.WALL_Z1 + 6.0), Blachernae.WALL_Z1 + 6.0)
	var tw := create_tween()
	tw.tween_method(func(u: float):
		if not is_instance_valid(n):
			return
		if u < 0.25:
			var k := u / 0.25
			n.global_position = from.lerp(peak, 1.0 - (1.0 - k) * (1.0 - k))
		else:
			var k := (u - 0.25) / 0.75
			n.global_position = Vector3(cx, lerpf(peak.y, land.y, k * k), lerpf(peak.z, land.z, k)), 0.0, 1.0, 1.3)
	await tw.finished
	if is_instance_valid(n):
		n.global_position = land
		Audio.sfx_at("inis", n, -7.5)
		Vfx.dust(self, land, 0.45)


## Bozgun: sur dibinden ordugâha dağınık koşanlar (dönüp bakan, topallayan, yaralı koltuklayan); surdan ok ve taş.
## Sağdaki bölük tüfekçinin kulesinin önünden çıkar (kule surdan 10 m öne taşar). at_player: oklar oyuncunun çevresine
## de iner (oyuncu sur dibindeyse; sur yolundayken oklar oradan atılıyor). avoid: başka kaçanların varış yerleri.
func _start_rout(at_player := true, more_avoid: Array = [], yanlar := [0, 1]) -> void:
	var gy := func(x: float, z: float) -> float: return Blachernae.zemin_y(x, z)
	var avoid: Array = [zaganos.global_position] + more_avoid
	for side: Array in [[Vector3(CLIMB_X - 17.0, 0, Blachernae.WALL_Z1 + 3.0), Vector3(CLIMB_X - 4.5, 0, Blachernae.WALL_Z1 + 3.0), 7, 3011],
			[Vector3(CLIMB_X + 5.0, 0, Blachernae.WALL_Z1 + 6.9), Vector3(CLIMB_X + 16.0, 0, Blachernae.WALL_Z1 + 6.9), 6, 3012]]:
		if not (0 if side[3] == 3011 else 1) in yanlar:
			continue
		var rt := Rout.new()
		add_child(rt)
		_routs.append(rt)
		rt.player = player if at_player else null
		rt.wall_top = [Vector3(CLIMB_X - 16.0, Blachernae.WALK_Y, Blachernae.WALL_Z1 - 0.3), Vector3(CLIMB_X + 12.0, Blachernae.WALK_Y, Blachernae.WALL_Z1 - 0.3)]
		rt.setup(side[0], side[1], SAFE_Z + 4.0, side[2], side[3], gy, avoid)


## Düşen kâtip yerde yatar: göz yere yakın, ekran kenarı kızıl, kalkamaz (yalnız bakar).
func _lie_injured() -> void:
	player.frozen = true
	player.free_look = true
	# Çalıdan sur tarafına yuvarlanmış: yerden bakarken çalının dalları görüşü kapatmasın
	var p := player.global_position + Vector3(0, 0, -0.75)
	player.global_position = Vector3(p.x, Blachernae.slope_y(p.z) + 0.05, p.z)
	_yat_yeri = player.global_position
	_yat = Yerde.kur(self, player, hud, {"istem": tr("UI_PROMPT30O_RISE"), "hedef": tr("UI_OBJ30O_TUTUN"),
		"dayanak": ladder.point_at(0.0), "tutunak": ladder.point_at(1.5), "engel": [[BUSH, 1.35]],
		"sinir": func(q: Vector3) -> bool: return q.z > Blachernae.WALL_Z1 + 0.9,
		"zemin": func(x: float, z: float) -> float: return Blachernae.zemin_y(x, z)})
	_yat.set_process(not GameState.autotest)
	if not GameState.autotest:
		_yer_bolugu()
	player.hurt(25.0, Vector3.INF, true)
	Fx.edge(Color("ff2a1a"), 0.7, 1.4)
	Audio.stinger("hurt", -4.0)
	if GameState.autotest:
		player.eye_height = 0.4
	else:
		var tw := create_tween()
		tw.tween_property(player, "eye_height", 0.4, 0.6).set_ease(Tween.EASE_IN)


## Boru çalar, bölük çekilir; yerdeki kâtibi kimse görmez. Kalkmayı dener, bacak tutmaz.
## İmparator'un meşalesi yüzünü ve iki yanındaki dişleri aydınlatır (aşağıdan bakınca)
func _mesale_isigi() -> void:
	var uc := emperor.find_child("TorchTip", true, false) as Node3D
	if uc == null or uc.has_node("Isik"):
		return
	var l := OmniLight3D.new()
	l.name = "Isik"
	l.light_color = Color("ffa048")
	l.light_energy = 2.2
	l.omni_range = 5.0
	l.shadow_enabled = false
	uc.add_child(l)
	l.position = Vector3(0, 0.15, 0.25)


## Yatarken bakış: İmparator sözünü bitirince görüş açılır, baş ovaya döner. Seslenen Paşa ve boruyla geri koşan bölük
## görünür (elli saniye boyunca hep aynı karanlık duvara bakılıyordu); fare serbest
func _ovaya_bak(p: Vector3) -> void:
	if Stage.fast():
		return
	_yat.yakin_bakis = false
	player._fov_to(1.0, 0.8)
	if _yat.bos_sn() > 1.5:      # sürünürken bakışı elinden alınmaz
		await Stage.oyuncu_don(player, p, 1.0)


# ---------------------------------------------------------------- yerde: el uzatan azap (sürünme ve kalkma: player/yerde.gd)

var _yat_yeri := Vector3.INF
var _yat: Yerde                    # sürünme ve kalkma denemesi (ortak parça)
var _yer_adam: Array[Soldier] = []


## İki azap merdivene koşar, tırmanır; boru çalınca kayarak iner. İlki yanından geçer, ikincisi durup el uzatır; dibine ok
## saplanınca vazgeçer, koşar ("Adamları bırakmayın, dedi. Herkes gitti.")
func _yer_bolugu() -> void:
	var zemin := func(x: float, z: float) -> float: return Blachernae.zemin_y(x, z)
	var dip := ladder.point_at(0.0) + ladder.front_dir() * 0.5
	for k in 2:
		var s := Soldier.new([Color("6a4a3a"), Color("2f5fa8")][k], "stand", "azap")
		s.set_meta("no_talk", true)
		s.set_meta("climber", true)
		add_child(s)
		var x := CLIMB_X - 5.0 - 1.4 * k
		var z := Blachernae.WALL_Z1 + 9.0 + 3.5 * k
		s.global_position = Vector3(x, Blachernae.zemin_y(x, z), z)
		_yer_adam.append(s)
	for k in 2:
		var s := _yer_adam[k]
		(func() -> void:
			await Stage.walk_on_ground(s, Vector3(dip.x, 0, dip.z), zemin, 3.4)
			if not is_instance_valid(s) or _takviye_hal >= 3:
				return
			_on_ladder(s, 1.55)
			var tw := s.create_tween()
			var ust := 8.0 - 2.4 * k
			tw.tween_method(func(t: float) -> void: _on_ladder(s, t), 1.55, ust, (ust - 1.55) / 1.25)
			s.set_meta("tirmanis", tw)).call()


func _yer_bolugu_iner() -> void:
	if GameState.autotest:
		return
	_okcu_don()      # sur yeniden onların; yatan oyuncuya nişan almazlar (Nisanci: donuk oyuncu hedef olmaz)
	for k in [1, 0]:      # alttaki önce
		var s := _yer_adam[k] if k < _yer_adam.size() else null
		if not is_instance_valid(s):
			continue
		if s.has_meta("tirmanis") and (s.get_meta("tirmanis") as Tween).is_valid():
			(s.get_meta("tirmanis") as Tween).kill()
		_yer_iner(s, k == 0)
		await get_tree().create_timer(1.5, false).timeout


func _yer_iner(s: Soldier, uzatan: bool) -> void:
	var ca: Node = CLIMB.of(s)
	if ca:
		ca.sliding = true
		Audio.sfx_at("ip_sur", s, -1.0)
		var t0: float = ca.at_m() + 1.55
		var tw := s.create_tween()
		tw.tween_method(func(t: float) -> void: _on_ladder(s, t), t0, 1.0, maxf(0.3, (t0 - 1.0) / 6.5)).set_ease(Tween.EASE_IN)
		await tw.finished
		ca = CLIMB.of(s)
		if ca:
			ca.release(true, "")
		Audio.sfx_at("inis", s, -9.5)
		Vfx.dust(self, s.global_position, 0.35)
	var son := Vector3(CLIMB_X - 9.0 + (4.0 if uzatan else 0.0), 0.0, SAFE_Z + 8.0)
	var zemin := func(x: float, z: float) -> float: return Blachernae.zemin_y(x, z)
	var o := player.global_position
	if uzatan:
		# Yanına gelir, eğilip elini uzatır
		var yan := s.global_position - o
		yan.y = 0.0
		var yer := o + (yan.normalized() if yan.length() > 0.2 else Vector3.LEFT) * 1.15
		await Stage.walk_on_ground(s, Vector3(yer.x, 0, yer.z), zemin, 3.0, o)
		if not is_instance_valid(s):
			return
		s.look_target = player
		if is_instance_valid(_yat) and _yat.bos_sn() > 1.5:
			Stage.oyuncu_don(player, s.global_position + Vector3(0, 1.2, 0), 0.6)
		# Mazgallara dönen okçulardan biri ikisinin yanına atar: ok saplanınca elini çeker
		var ok := o + (yer - o).normalized() * 0.6 + (yer - o).cross(Vector3.UP).normalized() * 0.9
		ok.y = Blachernae.zemin_y(ok.x, ok.z)
		var sn := 1.4
		for g in _okcular:
			if g.nisanci() and bool(g.nisanci().call("at_simdi", ok)):
				sn = float(g.nisanci().call("varis_sn", ok))
				break
		await KolunaGir.el_uzat(s, player, sn)
		player.shake(0.15)
		await get_tree().create_timer(0.45, false).timeout
		if not is_instance_valid(s):
			return
		s.look_target = null
	else:
		# Oyuncunun ayak ucundan geçer, bakmaz
		await Stage.walk_on_ground(s, Vector3(o.x - 1.6, 0, o.z + 1.2), zemin, 4.2)
	if is_instance_valid(s):
		await _run_off(s, son, 4.4)


func _left_behind() -> void:
	# Surun üstü dolarken Paşa düşen kâtibi görür: "Hafiftir, düşse de kalkar" (açılışta sırası gelmediyse). Kalkar sanıp
	# geçer; boru çalınca kimsenin dönüp bakmaması bundandır
	var zemin := func(x: float, z: float) -> float: return Blachernae.zemin_y(x, z)
	var pasa_ev := zaganos.position
	if _acilis_sira < 4:
		_acilis_sira = 4
		# Çalının yanından görülen yer (tam arkada dallar örtüyordu)
		Stage.walk_on_ground(zaganos, player.global_position + Vector3(-8.0, 0, 7.0), zemin, 3.6, player.global_position)
		hud.soz_akisi([["SPK_ZAGANOS", "D30O_Z_URBAN", func() -> void:
			while hud.chain_busy() and hud.simdiki.get("anahtar", "") != "D30O_Z_URBAN":      # İmparator'un sözü bitince
				await get_tree().process_frame
			_ovaya_bak(zaganos.global_position + Vector3(0, 1.5, 0))]], {"is": true})
	await _reinforce()
	await hud.soz_bitsin()
	_ovaya_bak(player.global_position + Vector3(-9.0, 1.2, 9.0))
	_takviye_hal = 3
	_start_rout(false, [player.global_position])
	_yer_bolugu_iner()
	await _boru()
	# Boru çalınca o da kalkıp kaçmayı dener: istem hemen gelir, herkes yanından koşarken bacağı tutmaz (kalkma denemesi
	# yirmi saniye söz dinledikten sonra geliyordu). "Hücum püskürtüldü" borunun ardından söylenir, bacağa cevap gibi durmaz
	hud.bark("SPK_ZAGANOS", "D30O_Z_RETREAT", 4.5)
	if zaganos.position.distance_to(pasa_ev) > 1.0:
		get_tree().create_timer(2.6, false).timeout.connect(func() -> void: Stage.walk_on_ground(zaganos, pasa_ev, zemin, 3.4))
	var bitti := [false]
	_puskurtuldu(bitti)
	var bos := 0.0
	while not bitti[0] or _yat.deniyor or (_yat.deneme == 0 and bos < 6.0):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		if bitti[0]:
			bos += get_process_delta_time()
		if GameState.autotest and _yat.deneme == 0:
			await _yat.dene()
	_yat.kalk_olur = false
	hud.set_prompt("")
	hud.set_objective("")
	await hud.say("SPK_TOLGA", "D30O_T_LEG")
	await hud.say("SPK_TOLGA", "D30O_T_LEFT")


func _puskurtuldu(bitti: Array) -> void:
	await get_tree().create_timer(4.0, false).timeout
	await hud.soz_akisi([["SPK_NIHAT", "D30O_N_END"]], {"is": true})      # E kalkmanındır, sözü geçmez
	bitti[0] = true


## Kaza rotası: surdan atılan, sonra yaralı taşıyan kâtip topallar. Gece ölüler toplanırken surdan bir Rum çıkışı
## olur, topal kâtip kaçamaz; Grant'in önüne getirilir (Türkçe bilen esir: tercüman).
func _captured() -> void:
	Audio.sfx("whoosh_fly", -6.0, 0.8)
	await hud.fade_to(1.0, 0.6)
	await hud.card([[tr("UI_CH30O_CAPTIVE"), 24, Color("f2e6c9")]], 2.4)
	hud.clear_card()
	_yat.birak()
	player.eye_height = 0.4
	if _yat_yeri != Vector3.INF:      # sürünüp merdivene vardıysa: Grant duvarın içinde durmasın
		player.global_position = _yat_yeri
	for a in _yer_adam:
		if is_instance_valid(a):
			a.visible = false
	emperor.visible = false      # kararmada (oyuncu ona bakarken bir karede siliniyordu)
	for m in _imp_muhafiz:
		m.visible = false
	for r in _routs:      # gizlenince taşı ve oku düşmeyi sürdürüyordu
		if is_instance_valid(r):
			r.queue_free()
	_routs.clear()
	var grant := _captors(player.global_position)
	player.face(grant.global_position + Vector3(0, 1.5, 0))
	await hud.fade_to(0.0, 0.8)
	await hud.say("SPK_GRANT", "D30O_G_CAPTIVE")
	# "Kaldırın onu": er omuz verir, kâtip Grant'in ardından topallar; Tolga'nın ve Nihat'ın sözü yolda akar (kimse
	# kaldırmıyordu, yerden yirmi saniye söz dinleniyordu)
	await KolunaGir.kur(self, player, hud, _kaldiran, {"istem": tr("UI_PROMPT30O_OMUZ"), "hedef": tr("UI_OBJ30O_ESIR"),
		"yol": Vector3(-1.0, 0.0, -0.05), "onde": grant, "isikci": _mesaleci,
		"zemin": func(x: float, z: float) -> float: return Blachernae.zemin_y(x, z)}) \
		.gotur([["SPK_TOLGA", "D30O_T_CAPTIVE"], ["SPK_NIHAT", "D30O_N_CAPTIVE"]])
	player.free_look = false


var _kaldiran: Soldier = null
var _mesaleci: Soldier = null


## Kararmış ekranda konuşulmaz: surun dibi, meşale ışığı. Kâtip düştüğü yerde yatıyor; Grant önünde (sur tarafında),
## çıkış kolundan biri solunda (eli boş: onu kaldıracak), biri sağında meşaleyle; mızraklı üçüncüsü az ötede ovayı gözler
## (21'deki gibi: önlüklü, sakallı mühendis).
func _captors(at: Vector3) -> Person:
	at.y = Blachernae.zemin_y(at.x, at.z)
	var grant := Person.new({"coat": Color("5a5a62"), "pants": Color("3a3a40"), "hat": "none", "beard": true, "hair": Color("8a5a2a"),
		"apron": Color("3a3028"), "skin": Color("e8b894")})
	grant.set_meta("spk", "SPK_GRANT")
	add_child(grant)
	var gz := at.z - 1.7
	grant.global_position = Vector3(at.x - 0.2, Blachernae.zemin_y(at.x - 0.2, gz), gz)
	grant.look_target = player
	for k in 3:
		var m := Soldier.new([Color("7a2a24"), Color("5a6a7a"), Color("6a5a3a")][k], "stand", "helm")
		m.set_meta("no_talk", true)
		m.set_meta("climber", true)
		add_child(m)
		var mz: float = at.z + [-0.6, -0.1, 1.9][k]
		var mx: float = at.x + [-1.3, 1.3, 3.0][k]
		m.global_position = Vector3(mx, Blachernae.zemin_y(mx, mz), mz)
		m.face_toward(at if k < 2 else Vector3(mx - 2.0, 0, mz + 12.0))
		if k == 0:
			_kaldiran = m
		elif k == 2:
			m.equip("spear")
		if k == 1:
			_mesaleci = m
			m.equip("torch")
			var tip := m.find_child("TorchTip", true, false) as Node3D
			if tip:
				Flame.add(tip, Vector3.ZERO, 0.2, 0.38, 0.9)
			var light := OmniLight3D.new()
			light.light_color = Color("ff9a40")
			light.light_energy = 1.6
			light.omni_range = 7.0
			m.add_child(light)
			light.position = Vector3(0, 2.4, 0.3)
	return grant


func _on_interact(id: String) -> void:
	if id == "merdiven" and phase == "gir":
		phase = "omuz"
	elif id == "wounded" and phase == "retreat" and not carried:
		carried = true
		hud.set_prompt("")
		# Eğilir, uzanıp kaldırır (yaralı tek karede kameraya yapışıyordu)
		player.duck(0.7, 0.9)
		player.reach_grab(wounded.global_position + Vector3(0, 0.3, 0))
		player.hand_gesture("reach")
		await Handover.wait(self, 0.55)
		player.speed_mult = 0.6
		_carry = Sirtta.al(player, wounded)      # sırtında: kolları omuzların üstünden göğse iner ("sırtın sağlammış")


func _process(delta: float) -> void:
	_t += delta
	_kule_erken_bak()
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
	c.title_text = tr("UI_FLOW30O_TITLE")
	c.nodes = [
		{"id": "ladder", "key": "FLOW30O_LADDER", "pos": Vector2(0.5, 0.12)},
		{"id": "30O.1", "key": "FLOW_30O_1", "pos": Vector2(0.3, 0.34), "outcome": true},
		{"id": "30O.2", "key": "FLOW_30O_2", "pos": Vector2(0.7, 0.34), "outcome": true},
		{"id": "retreat", "key": "FLOW30O_RETREAT", "pos": Vector2(0.3, 0.56)},
		{"id": "left", "key": "FLOW30O_LEFT", "pos": Vector2(0.7, 0.56)},
	]
	c.edges = [["ladder", "30O.1"], ["ladder", "30O.2"], ["30O.1", "retreat"], ["30O.2", "left"]]
	for k in ["ladder", _outcome, "retreat" if _outcome == "30O.1" else "left"]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH30O_STATS") % [stones - stone_hits, stones, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	c.footer_lines.insert(0, Grade.finish("30o"))
	if Siege.detour_target(30) > 0:
		c.footer_lines.insert(1, tr("UI_FLOW_DETOUR_30O"))
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "30O.1", "lose": "30O.2", "kuledus": "30O.2", "kuledus_lose": "30O.2"}.get(v, "30O.1")
	var yenik := expected == "30O.2"
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("30", {})
	# Yenilgide yaralı taşınmaz (kâtip yerde kalır, Grant alır)
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and climbed and carried == (not yenik)
	ok = ok and stones >= 1 and gunner_shots >= 1
	# Kazanırsa kuleye çıkıp tüfekçiyi susturur; kaybederse çalıya düşer
	ok = ok and (fell if yenik else tower_won)
	# Panik inişi: varsayılanda bot yavaş iner, muhafız merdiveni iter, merdivenle devrilir; sprint'te dibe yetişir, merdiven
	# boş devrilir. Yenilgide (çalıdan) iniş yok.
	if v == "oyuncu":      # kuleden tutunarak indi, merdiven arkasından itildi
		ok = ok and _kule_yatti and _karsiladi and not tower_ladder.is_in_group("ladder")
	if v == "":
		ok = ok and pushed and rode and not made_it and not shoved
	elif v == "sprint":
		ok = ok and pushed and made_it and not rode and not shoved
	ok = ok and not guards.is_empty()
	# Kaynar yağ: bir kez döküldü; bot sarkıp kaçtı (=lose'da yandı)
	ok = ok and oil != null and oil.dodged + oil.hits == 1 and oil.hits == (1 if v == "lose" else 0)
	if v == "lose":
		ok = ok and player.downs >= 1 and not _duel_won
	# Yalnız kuledeki düello kaybedildi: tüfekçi kılıçla yenmiş, oyuncu çalının dibinde (kulenin içinde değil)
	if v.begins_with("kuledus"):
		ok = ok and v == "kuledus_lose" and not tower_won and not _duel_won and Vector2(player.global_position.x - BUSH.x, player.global_position.z - BUSH.z).length() < 3.0
	# Yaralı ateşlerin hizasında yere bırakıldı, görünüyor
	if not yenik:
		ok = ok and wounded.visible and wounded.global_position.z > SAFE_Z - 2.0
	# Taşların hepsi isabet: merdivende can biter (yere düşme), bölüm takılmadan ve çökmeden sürer
	if v == "stonehit":
		ok = ok and stone_hits >= 3
		print("STONEHIT hits=%d downs=%d" % [stone_hits, player.downs])
	# Kaza rotası: 30O.2'de sıradaki sayfa Bizans tarafının Lağım'ı (21), esir; 30O.1'de kendi sırası (21o)
	var nxt := Siege.next_path(30)
	ok = ok and nxt == ("res://scenes/chapter21.tscn" if yenik else "res://scenes/chapter21o.tscn") and Siege.captive(21) == yenik
	if yenik:
		ok = ok and Siege.side() == "B" and Siege.home_side() == "O" and Siege.number("res://scenes/chapter21.tscn") == Siege.number_of(21, "O")
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s foto=%s tırmandı=%s taşıdı=%s)" % [expected, _outcome, not page.is_empty(),
			cam != null and cam.done, climbed, carried])
	for g in guards:
		guard_pokes += g.pokes
	var flee := "ride" if rode else ("made" if made_it else ("shoved" if shoved else "fade"))
	print("AUTOTEST %s chapter=30o variant=%s outcome=%s stones=%d/%d gunner=%d/%d tower=%s fell=%s guards=%d pokes=%d flee=%s pushed=%s" % ["PASS" if ok else "FAIL", v, _outcome,
		stones - stone_hits, stones, gunner_dodged, gunner_shots, tower_won, fell, guards.size(), guard_pokes, flee, pushed])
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
	ladder.visible = true
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = Vector3(CLIMB_X + 9.0, 3.0, 26.0)
	cv.look_at(Vector3(CLIMB_X - 2.0, 8.0, 2.0), Vector3.UP)
	cv.fov = 55.0
	cv.make_current()
	await get_tree().create_timer(0.6, false).timeout
	await _shot_png("c30o_cover.png")
	# Tek harita denetimi: başlangıçtan sura, sur yolundan güneye (Theodosius surları) ve kuzeye (Haliç)
	for v: Array in [[START + Vector3(0, 1.7, 0), Vector3(0, 6.0, 0), "c30o_view_wall.png"],
			[Vector3(CLIMB_X, Blachernae.WALK_Y + 1.7, 2.0), Vector3(200.0, 4.0, 10.0), "c30o_view_south.png"],
			[Vector3(CLIMB_X, Blachernae.WALK_Y + 1.7, 2.0), Vector3(-200.0, 0.0, -60.0), "c30o_view_horn.png"],
			[Vector3(CLIMB_X, Blachernae.WALK_Y + 1.7, 2.0), Vector3(CLIMB_X, 0.0, 120.0), "c30o_view_field.png"],
			[Vector3(32.0, 1.7, 14.0), Vector3(36.0, 1.2, 60.0), "c30o_army_run.png"],
			[Vector3(48.0, 3.0, 24.0), Vector3(40.0, 1.0, 8.0), "c30o_army_tower.png"]]:
		cv.global_position = v[0]
		cv.look_at(v[1], Vector3.UP)
		await get_tree().create_timer(0.5, false).timeout
		await _shot_png(v[2])
	# Tüfekçi: iki eliyle omzunda; sonra tüfeği yere atıp yerdeki kılıcı alır (aynı adam)
	var gn := Gunner.spawn(self, _gunner_spot(), player, hud, 99.0, Color("5a2a6a"), "helm", GUNNER_LOOK)
	player.global_position = _gunner_spot() + Vector3(2.4, 0.05, 2.6)
	await get_tree().create_timer(0.4, false).timeout
	gn._face(player.global_position)
	gn._pose()
	var gp := gn.soldier.global_position
	var fw := gn.soldier.global_basis.z
	cv.fov = 50.0
	cv.global_position = gp + fw * 2.6 + gn.soldier.global_basis.x * 0.9 + Vector3(0, 1.6, 0)
	cv.look_at(gp + Vector3(0, 1.3, 0), Vector3.UP)
	await _shot_png("c30o_gun_front.png")
	cv.global_position = gp + gn.soldier.global_basis.x * 2.4 + fw * 0.6 + Vector3(0, 1.5, 0)
	cv.look_at(gp + fw * 0.4 + Vector3(0, 1.3, 0), Vector3.UP)
	await _shot_png("c30o_gun_side.png")
	gn.draw_sword()
	await get_tree().create_timer(0.45, false).timeout
	cv.global_position = gp + fw * 2.8 + gn.soldier.global_basis.x * 1.4 + Vector3(0, 1.9, 0) if is_instance_valid(gn.soldier) else cv.global_position
	cv.look_at(gp + Vector3(0, 0.7, 0), Vector3.UP)
	await _shot_png("c30o_gun_drop.png")
	await get_tree().create_timer(1.2, false).timeout
	var d: Duelist = gn.duelist
	await _shot_png("c30o_gun_sword.png")
	if d:
		d.queue_free()
	gn.stop()
	# Takviye: kulelerin kapılarından sur yoluna dökülen muhafızlar
	player.global_position = Vector3(CLIMB_X, Blachernae.WALK_Y + 0.05, 2.3)
	emperor.visible = true
	_reinforce()
	await get_tree().create_timer(4.5, false).timeout
	cv.global_position = Vector3(CLIMB_X + 1.0, Blachernae.WALK_Y + 2.6, 4.6)
	cv.look_at(Vector3(CLIMB_X - 9.0, Blachernae.WALK_Y + 1.0, 2.3), Vector3.UP)
	await _shot_png("c30o_reinforce_west.png")
	cv.look_at(Vector3(CLIMB_X + 5.0, Blachernae.WALK_Y + 1.0, 2.3), Vector3.UP)
	await _shot_png("c30o_reinforce_east.png")
	# Panik inişi: geç kalan azap başını mazgaldan uzatır, muhafızlar yürür, azap kayarak iner, dost azap surdan atlar,
	# merdiven itilir, sallanır, oyuncuyla birlikte devrilir
	player.global_position = Vector3(13.3, Blachernae.WALK_Y + 0.05, 3.3)
	var az := _late_azap()
	_azap_pop(az)
	await get_tree().create_timer(1.5, false).timeout
	cv.fov = 60.0
	cv.global_position = Vector3(CLIMB_X - 1.6, Blachernae.WALK_Y + 1.6, 1.4)
	cv.look_at(az.global_position + Vector3(0.8, 1.0, -0.6), Vector3.UP)
	await _shot_png("c30o_flee_pop.png")
	var chasers := _chasers()
	var none: Array[Node3D] = []
	player.global_position = Vector3(11.6, Blachernae.WALK_Y + 0.05, 3.6)
	var tt := 0.0
	while tt < 1.2:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		tt += dt
		for c: Array in chasers:
			var cz: float = 3.6 if c == chasers[0] else float(c[2])
			_chase_step(c, Vector3(maxf(player.global_position.x + 0.8, CLIMB_X + 1.3) + float(c[1]), Blachernae.WALK_Y, cz), dt, none, true)
	cv.global_position = Vector3(CLIMB_X - 0.4, Blachernae.WALK_Y + 1.6, 3.9)
	cv.look_at(Vector3(CLIMB_X + 4.0, Blachernae.WALK_Y + 1.1, 2.4), Vector3.UP)
	await _shot_png("c30o_flee_chase.png")
	_azap_slide(az, Vector3(CLIMB_X - 3.0, 0.0, SAFE_Z + 7.0))
	await get_tree().create_timer(0.75, false).timeout
	cv.global_position = Vector3(CLIMB_X - 6.0, 3.0, 14.0)
	cv.look_at(Vector3(CLIMB_X, 5.0, 6.5), Vector3.UP)
	await _shot_png("c30o_flee_slide.png")
	var jumper := Soldier.new(Color("b3262d"), "stand", "bork")
	jumper.set_meta("no_talk", true)
	jumper.set_meta("climber", true)
	add_child(jumper)
	jumper.global_position = Vector3(8.45, Blachernae.WALK_Y, Blachernae.WALL_Z1 - 0.65)
	jumper.rig.activity = "fall"
	_leap(jumper, 8.45)
	await get_tree().create_timer(0.55, false).timeout
	cv.global_position = Vector3(3.0, 1.7, 17.0)
	cv.look_at(Vector3(8.45, 8.5, 6.0), Vector3.UP)
	await _shot_png("c30o_flee_jump.png")
	var lead := chasers[0][0] as Soldier
	lead.global_position = Vector3(CLIMB_X + 0.65, Blachernae.WALK_Y, Blachernae.WALL_Z1 - 1.0)
	player.frozen = false
	_grab_ladder()
	player._ladder_t = 6.5
	await get_tree().create_timer(0.3, false).timeout
	_push_ladder(lead)
	await get_tree().create_timer(0.75, false).timeout
	cv.global_position = Vector3(CLIMB_X + 6.0, 2.2, 15.0)
	cv.look_at(Vector3(CLIMB_X, 9.0, 5.5), Vector3.UP)
	await _shot_png("c30o_flee_wobble.png")
	# Ekran görüntüsü kareleri yavaş: devrilme ağır çekimde (kare bekleme süresinde merdiven yere varmasın)
	await get_tree().create_timer(0.75, false).timeout
	Engine.time_scale = 0.15
	cv.global_position = Vector3(CLIMB_X - 9.0, 3.5, 13.0)
	cv.look_at(Vector3(CLIMB_X, 5.0, 11.0), Vector3.UP)
	await get_tree().create_timer(0.12, false).timeout
	await _shot_png("c30o_flee_ride_side.png")
	player.camera.make_current()
	await get_tree().create_timer(0.1, false).timeout
	await _shot_png("c30o_flee_ride_pov.png")
	cv.make_current()
	Engine.time_scale = 1.0
	await get_tree().create_timer(1.6, false).timeout
	cv.global_position = Vector3(CLIMB_X + 6.0, 2.0, 24.0)
	cv.look_at(Vector3(CLIMB_X, 3.0, 8.0), Vector3.UP)
	await _shot_png("c30o_flee_landed.png")
	player.frozen = true
	# Bozgun: sur dibinden ordugâha
	player.global_position = Vector3(CLIMB_X - 1.6, Blachernae.slope_y(Blachernae.WALL_Z1 + 2.4) + 0.05, Blachernae.WALL_Z1 + 2.4)
	_start_rout()
	await get_tree().create_timer(2.2, false).timeout
	cv.global_position = Vector3(CLIMB_X - 1.0, 2.2, Blachernae.WALL_Z1 + 1.2)
	cv.look_at(Vector3(CLIMB_X - 1.0, 0.8, 30.0), Vector3.UP)
	cv.fov = 60.0
	await _shot_png("c30o_rout.png")
	await get_tree().create_timer(1.6, false).timeout
	cv.global_position = Vector3(CLIMB_X + 2.0, 2.0, 22.0)
	cv.look_at(Vector3(CLIMB_X, 4.0, 4.0), Vector3.UP)
	await _shot_png("c30o_rout_back.png")
	# Yenilgi: çalıdan sur tarafına yuvarlanmış kâtip yerde; gece Grant ve çıkış kolu gelir (kâtibin gözünden)
	for r in _routs:
		if is_instance_valid(r):
			r.visible = false
	player.global_position = BUSH + Vector3(0, 0, -1.5)
	player.global_position.y = Blachernae.slope_y(player.global_position.z) + 0.05
	player.eye_height = 0.4
	var gr := _captors(player.global_position)
	player.face(gr.global_position + Vector3(0, 1.5, 0))
	player.camera.make_current()
	await get_tree().create_timer(1.0, false).timeout
	await _shot_png("c30o_captive_pov.png")
	cv.make_current()
	cv.global_position = player.global_position + Vector3(3.2, 1.8, 2.4)
	cv.look_at(gr.global_position + Vector3(0, 0.9, 0.8), Vector3.UP)
	await _shot_png("c30o_captive_side.png")
	get_tree().quit()


# ================================================================ TAŞIMA-9 kare / yürüyüş (tests/_ist/tasima9_bot.gd)

## =kare: sabit kameralardan altı an + iki yakın mazgal (0,6 m; merdivenin açıldığı mazgal); --dialogshots=<klasör>.
## =yuru: gerçek Player botu ovadan merdiven ayağına (START → PLANT), sonra sur yolunda (merdiven tepesinden iki yana) yürür.
func _tasima9() -> void:
	var BOT := load("res://tests/_ist/tasima9_bot.gd")
	var set_ad := "eski" if walls.eski else "yeni"
	# taşıyan bölük akışta konumlanır (_carry); kare/yürüyüşte akış yok: dünyanın ortasında (surun içinde) kalmasınlar
	for k in carriers.size():
		carriers[k].visible = false
		carriers[k].position = START + Vector3(-1.5 + 1.5 * k, 0, 4.0)
	var W := Blachernae.WALK_Y
	var Y := W + Player.EYE
	if GameState.autotest_variant == "kare":
		ladder.visible = true
		emperor.visible = true
		await BOT.kare(self, player, hud, [
			["acilis", Vector3(10.0, 1.67, 40.0), Vector3(10.0, 8.0, 0.0), 72.0],
			["sur_yolu_yakin", Vector3(8.0, Y, 2.9), Vector3(14.0, 12.6, 4.4), 72.0],
			["kule", Vector3(24.0, 1.67, 24.0), Vector3(20.0, 12.0, 6.0), 72.0],
			["merdiven", Vector3(13.0, 1.67, 15.0), Vector3(10.0, 8.0, 5.0), 72.0],
			["saray_onu", Vector3(6.0, Y, 1.0), Vector3(0.0, 7.0, -18.0), 72.0],
			["gece_genel", Vector3(-30.0, 24.0, 48.0), Vector3(5.0, 6.0, 0.0), 60.0],
			["mazgal_yakin", Vector3(11.3, Y, 3.4), Vector3(11.3, 12.9, 4.6), 72.0],
			["mazgal_merdiven", Vector3(10.35, Y, 3.2), Vector3(10.35, 11.8, 9.0), 72.0],
		], set_ad)
		return
	var ust := Vector3(CLIMB_X, W + 0.05, 2.3)
	await BOT.yuru(self, player, hud, START + Vector3(0, 0.05, 0), [
		["ova_merdiven_ayagi", Vector3(CLIMB_X, 0.0, PLANT.z + 1.5), 0.0],
		["sur_dogu", Vector3(15.0, W, 2.3), W, ust],
		["sur_bati", Vector3(-15.0, W, 2.3), W],
		["sur_geri", Vector3(CLIMB_X, W, 2.3), W],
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

