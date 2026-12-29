extends Node3D

const SavasAlani := preload("res://scripts/level/savas_alani.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const TIRMAN := preload("res://scripts/npc/climb_anim.gd")
## Bölüm 22 (Osmanlı tarafı) — Kule (Tolga · 17–19 Mayıs 1453, hendeğin önü).
##
## Barbaro'nun anlattığı "bir gecede kurulan kule"nin öbür yüzü. Tolga yeniçeri Hasan'ın yanında gece çalışır:
##   hendeğe üç sepet toprak taşı (taşı → kıyının neresinde olursa olsun E ile dök), deri yığınından üç deri getir:
##   dört usta kulenin önünde gerer (biri üstteki kattan iple, ikisi yanlardan, biri alttan); ilkini Tolga çakar
##   (E basılı), üstteki ikisini makaradan halatla yukarı çeker (E basılı), ustalar çakar. Derileri kova ile ıslat. Arada surdan ok yağar: "Siper!" denince bir siperin ya da kulenin dibine geç.
##   Şafakta tespit: kurulan kule. Ertesi gece Bizanslılar barut fıçılarını yuvarlar; kule yanar.
##   Tolga merdivenin dibinde üst kattaki üç marangozu aşağı indirir (E basılı), alevler büyümeden.
##   22O.1 Herkes indi · 22O.2 Sonuncuyu Hasan sırtında indirdi
## İlk gece nöbetçileriyle dost olunduysa (guards_like_tolga, 4a) Hüseyin de Hasan'ın yanındadır: kule yanarken
## Tolga'nın yetişemediği ustalardan birini o indirir (22O.1'e, oradan Sakabaşı'na bir yol daha).
## Dallanma v3: Blakherna'nın (30o) izi. Surda düelloyu kazandıysa (30O.1) Hasan "Siper!"i erken bağırır (uyarı 3 → 5 sn);
## surdan atıldıysa (30O.2) Tolga topallar: yükle daha yavaş yürür (0,75 → 0,6).
##   --autotest[=late|lose|twins_late|blakh_ok|blakh_bad]   (varsayılan: 22O.1; twins_late: Tolga iki usta indirir, üçüncüyü
##   Hüseyin; blakh_ok: 30O.1, blakh_bad: 30O.2)

const BattleExtras := preload("res://scripts/level/battle_extras.gd")
## Sur seti (docs/SUR_SOZLESME.md "Bölüm bağdaştırıcısı"): true → eski LandWalls seti; `--eskisur` ya da `--eskisur=22o` de
## eskiyi seçer. Bölümün bütün işi hendeğin ötesinde, ovada geçer: yeni sette ova içeriği (kule, yığınlar, siperler, çadırlar,
## bölükler) SurSet.ova_ofs kaydırmasıyla yeni ovaya iner (ovanın başı eski z 36 ↔ yeni hendeğin uzak yakası z 46,6; düzlem
## 3,55 m aşağıda): aralarındaki mesafeler AYNI. Değişen: hendek 16 × 2,9 → 20 × 6 (dolgu kendi tümseğim, uzak yakadan dolar),
## surdaki hedefler (tüfek, fıçılar) yeni dış surun yolu ve mazgallarında.
##   --autotest=yuru|kare   (TAŞIMA-5) gerçek Player botu sepet/deri/su döngüsünü yürür / altı an kaydedilir
const ESKI_SUR := false
var sur: SurSet
## Ova kaydırması (eski: sıfır)
var O := Vector3.ZERO
const TOWER_E := Vector3(-3.0, 0.0, 40.0)
const PILE_E := Vector3(9.0, 0.0, 56.0)
const DROP_E := Vector3(-3.0, 0.0, 37.2)
const HIDE_PILE_E := Vector3(-7.6, 0.0, 41.0)
const WATER_E := Vector3(-11.0, 0.0, 52.0)
var TOWER := TOWER_E
var PILE := PILE_E
var DROP := DROP_E
## Deri yığını (kulenin sol yanında; ıslatma teknesi yanında)
var HIDE_PILE := HIDE_PILE_E
var WATER := WATER_E
const HIDE_TIME := 2.6
const HAUL_TIME := 3.4
const VOLLEY_EVERY := 22.0
const VOLLEY_WARN := 3.0
const RESCUE_TIME := 1.5
const FIRE_TIME := 26.0
const COVERS_E := [Vector3(-9.0, 0.0, 44.0), Vector3(4.0, 0.0, 45.0), Vector3(9.0, 0.0, 56.0), Vector3(-11.0, 0.0, 52.0)]
var COVERS: Array = COVERS_E

var walls: LandWalls
## Kule dibindeki çıkış düellosu kazanıldı mı (yenilgi: bir marangoz kulede kalır, 22O.2)
var _duel_won := true
var gun_shots := 0
var gun_hits := 0
var player: Player
var hud: Hud
var hasan: Person
## 4a'nın Hüseyin'i (guards_like_tolga): kule yanarken bir ustayı o indirir
var huseyin: Person
var _huseyin_saved := false
var carpenters: Array[Person] = []
var tower: Node3D
var _hides: Array[Node3D] = []
## Deri ustaları: 0 üstteki katta (iple üst kenar), 1 sol, 2 sağ, 3 alt. _crew_at: hangi derinin yerindeler (-1: yığında)
var _crew: Array[Person] = []
var _crew_at := -1
## Deri ustalara verildi: gerili bekliyor, E basılı çakılır (ilk) ya da halatla yukarı çekilir (üsttekiler)
var _hide_set := false
var _hide_p := 0.0
var _pile_hides: Array[Node3D] = []
var _ropes: Array[MeshInstance3D] = []
var _pulley: Node3D
## Halatın ellerdeki parçası (yakın plan) ve ellerin halatta olup olmadığı
var _rope_near: MeshInstance3D
var _rope_far: MeshInstance3D
var _near_root: Node3D
var _far_join := Vector3.INF
var _far_top := Vector3.INF
var _rope_held := false
var _pulling := false
var _hammer: Node3D
var _nail_t := 0.0
var _auto_e := false
var _levels: Array[Node3D] = []
var _merdiven: Ladder
var _fill: MeshInstance3D
var _fire: Array[Node3D] = []
var _fire_light: OmniLight3D
var _carry: Node3D
var carrying := ""
var phase := "intro"
var _outcome := ""
var baskets := 0
var hides := 0
var wet := false
var arrows := 0
var _fes_ok := 0             # fes baştayken yenen oklar ("Fese saplanan ok")
var saved := 0
var _rescue_cap := 3         # bu gece kurtarılacak en çok usta: düello kaybedilirse 2 (üçüncüsü kulede kalır)
var _hold := 0.0
var _volley := VOLLEY_EVERY
var sur_er: Node3D                    # surdaki canlı savunucular (Garrison.karsi_sur)
var _sur_atar := false
var _okcular: Array = []            # pavezlerin ardındaki okçularımız
var _yaylim_ok := false               # bu uyarının okları surdan bırakıldı
var _yaylim_yer := Vector3.ZERO
var _warn_time := VOLLEY_WARN         # 30O.1: Hasan erken bağırır
var _carry_mult := 0.75               # 30O.2: surdan atıldığından beri topallar
var _warn := -1.0
var _fire_t := 0.0
var _photo := ""
var cam: TespitCam
var _t := 0.0


func _ready() -> void:
	GameState.snapshot(22)
	if GameState.autotest and GameState.autotest_variant == "twins_late":
		GameState.flags["guards_like_tolga"] = true
	if GameState.autotest and GameState.autotest_variant.begins_with("blakh_"):
		GameState.chapter_outcomes[30] = "30O.1" if GameState.autotest_variant == "blakh_ok" else "30O.2"
		GameState.flags["siege_captive_21"] = GameState.autotest_variant == "blakh_bad"     # 30O.2 → Lağım'da esir → buraya dönüş
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.hands_free = true      # açılışta el boş (yayma P6: elde koli bandı/leblebi dikiliyordu); çantadan seçilebilir
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	sur = SurSet.sec("22o", ESKI_SUR)
	if sur.eski_mi:
		walls = LandWalls.new()
	else:
		var ss := SurSetSahne.new()
		ss.sur = sur
		ss.dolgu = 0.0           # hendeğin kule önü bu gece dolar (_dolgu_uzak): setin gedik önü dolgusu boş
		ss.kalas = false         # hendek dolsun diye toprak taşınırken 15 m solda sağlam bir köprü duruyordu
		walls = ss
		O = sur.ova_ofs()
		TOWER = TOWER_E + O
		PILE = PILE_E + O
		DROP = DROP_E + O
		HIDE_PILE = HIDE_PILE_E + O
		WATER = WATER_E + O
		COVERS = COVERS_E.map(func(c: Vector3) -> Vector3: return c + O)
	add_child(walls)
	SavasAlani.hendek.call_deferred(walls)
	SavasAlani.rampa.call_deferred(walls, true)
	# Kuşatma sürerken şehir ve surlar arası Bizans'ın: oyuncu gedikten ya da açık bir kapıdan içeri girerse savunucular
	# yakalayıp dışarı atar (Trespass)
	Trespass.attach(self, player, hud).savas(func() -> bool: return phase != "dawn")      # kılıcı belinde: içeri tek başına giren dövüşür
	walls.set_repair(LandWalls.STAGES)
	_build()
	if GameState.autotest and GameState.autotest_variant in ["yuru", "kare"]:
		_yuru()
		return
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _build() -> void:
	# Ordugâhın önü: yürünebilir zemin (LandWalls'ın ovası yalnız görüntüdür) ve alanın sınırları
	Props.solid(self, Vector3(64, 0.4, 42), Vector3(0, -0.2, 57.0) + O, Color("3a3e2a")).get_child(0).visible = false
	# Yalnız hendeğin kenarı, sur kesiminin iki ucuna dek (x ±32'de bitiyordu: yanından dolaşan 6 m aşağı düşüyor, batıda çıkış
	# bulamıyordu); yanlar ve arka açık: ötesi dünyanın ovası (WorldWalk)
	var kx := sur.kiyi_x()
	for spec in [[Vector3(kx.y - kx.x, 6, 0.4), Vector3((kx.x + kx.y) * 0.5, 3, 36.4) + O]]:
		var b := Props.solid(self, spec[0], spec[1], Color.WHITE)
		b.get_child(0).visible = false
		b.set_meta("no_climb", true)
	# Hendeğin kule önü: sepetlerle dolan toprak (üç aşamada yükselir)
	if sur.eski_mi:
		_fill = Props.box(self, Vector3(8.0, 1.0, 15.96), Vector3(TOWER.x, -3.0, 28.0), Color("5a4630"))
	else:
		_dolgu_uzak(0.0)
	_build_tower()
	# Hendekte (kulenin önündeki dolgu dışında) hasır kalkanlı azaplar, yeniçeri ve sipahiler; devrilenler, yatanlar
	for lane: Array in _hendek_seritleri():
		var bx := BattleExtras.new()
		bx.side = "osm"
		add_child(bx)
		bx.hit_every = 3.0
		bx.populate(lane[0], lane[1], lane[2], lane[3], lane[4], 0, 2200 + int(lane[0].x))
	# Toprak sepetleri yığını
	for i in 7:
		_basket(self, PILE + Vector3((i % 3) * 0.8 - 0.8, (i / 3) * 0.55, (i / 3) * 0.2))
	Props.interactable(self, "pile", Vector3(2.8, 1.6, 2.0), PILE + Vector3(0, 0.8, 0))
	# Sepet yığını ve su fıçısı katı (içlerinden yürünüyordu)
	for spec: Array in [[Vector3(2.5, 1.2, 1.3), PILE + Vector3(0, 0.6, 0.2)], [Vector3(1.1, 1.1, 1.1), WATER + Vector3(0, 0.55, 0)]]:
		var sb := Props.solid(self, spec[0], spec[1], Color.WHITE)
		sb.get_child(0).visible = false
		sb.set_meta("no_climb", true)
	# Su fıçısı ve kovalar
	Mutfak.su_ficisi(self, WATER)
	Props.interactable(self, "water", Vector3(1.6, 1.6, 1.6), WATER + Vector3(0, 0.8, 0))
	# Toprak kıyının neresinden olursa olsun dökülür (eskiden yalnız kulenin önündeki görünmez kutuya bakınca):
	# sepet eldeyken kıyıya yaklaşınca _zone_tick "drop" verir
	_build_hide_pile()
	# Hasır siperler (ok yağınca arkasına geçilir)
	for c: Vector3 in COVERS.slice(0, 2):
		# ASCI 44: düz levhaydı; örme çubuk siper
		Props.solid(self, Vector3(2.2, 1.8, 0.12), c + Vector3(0, 1.1, -0.6), Color.WHITE).get_child(0).visible = false     # içinden geçilmez
		preload("res://scripts/level/siper.gd").cit(self, c + Vector3(0, 0, -0.6), 2.3, 1.95, 1 if c.x < O.x else 2)
	# Ordugâhın ön kenarı: meşaleler, çadırlar
	for x: float in [-14.0, -6.0, 6.0, 14.0]:
		walls.lights.append(Night.torch(self, Vector3(x, 0, 48.0) + O))
	for i in 5:
		Night.tent(self, Vector3(-16.0 + i * 8.0, 0, 66.0 + (i % 2) * 3.0) + O, 2.2)
	# Alanın kenarları: iki yanda sepet siper sırası, arkada siper ve çadırlar; ateş başında oturan askerler
	for sx: float in [-32.7, 32.7]:
		SiegeField.gabion_line(self, Vector3(sx, 0, 38.0) + O, Vector3(sx, 0, 77.5) + O, 1.3, 2201 + int(sx))
		_sepet_kati(Vector3(sx, 0, 38.0) + O, Vector3(sx, 0, 77.5) + O)
	for ax: Array in [[-32.0, -2.6], [2.6, 32.0]]:      # ortada ordugâha geçit: sepetler artık katı
		SiegeField.gabion_line(self, Vector3(ax[0], 0, 78.7) + O, Vector3(ax[1], 0, 78.7) + O, 1.3, 2203 + int(ax[0] > 0.0) * 3)
		_sepet_kati(Vector3(ax[0], 0, 78.7) + O, Vector3(ax[1], 0, 78.7) + O)
	for i in 6:
		var t := Night.tent(self, Vector3(-27.0 + i * 10.5, 0, 84.0 + (i % 2) * 4.0) + O, 2.4, Color("d8cbb0"), [Color("8a2b22"), Color("2f5fa8"), Color("3a6b3a")][i % 3])
		t.rotation.y = i * 1.3
	var rng := RandomNumberGenerator.new()
	rng.seed = 2204
	for fp: Vector3 in [Vector3(-22.0, 0, 72.0) + O, Vector3(22.0, 0, 70.0) + O]:
		walls.lights.append(Night.campfire(self, fp, 0.9))
		for k in 4:
			var a := TAU * k / 4.0 + rng.randf_range(-0.3, 0.3)
			var sp := Person.new({"coat": [Color("b3262d"), Color("6a4a3a"), Color("2f5fa8"), Color("3a6b3a")][k], "pants": Color("e8e0d0"),
				"hat": "bork" if k % 2 == 0 else "turban", "mustache": true, "beard": k == 1, "skin": Color("d9a07a")})
			sp.set_meta("gderi_tip", "osm_asker")      # G25b: kadro modeli tipi
			sp.set_meta("no_talk", true)
			sp.position = fp + Vector3(cos(a), 0, sin(a)) * 1.5
			sp.rotation.y = atan2(-cos(a), -sin(a))
			add_child(sp)
			sp.set_activity("sit_ground")
	# Karşıda surlar: Bizans nöbetçileri (uzak). Önde pavezlerin ardında okçular (sura bakar); iki yanda bekleyen
	# bölükler (azaplar solda, yeniçeriler sağda) sancaklarıyla. Bölüklerin içinden geçilmesin: görünmez sınır.
	# Yeni sette dış surun dişleri insan boyu: yolun iç yanındaki nöbetçiler ovadan görünmüyordu (kare c22o_yeni an_01: sur
	# tepesi boş; eskide kalabalık). Garrison'un "dense" seçeneği dış yana (mazgallara) da dizer.
	# 26 Aralık: gediğin iki yanı canlı (okçu, taşçı, mızraklı; Nisanci oyuncuya ve dostlara atar), ötesi döngülü ekip
	sur_er = Garrison.karsi_sur(self, sur, player, {"tohum": 2210, "atis": false, "pay": 0.0, "hasar": 5.0, "alev": 0.4})
	for i in 8:
		var x: float = [-28.0, -25.5, -23.0, -20.5, 17.5, 20.0, 22.5, 25.0][i]
		var z := 39.4 + (i % 2) * 0.3 + O.z
		# Pavez: dikey kalaslar, iki kuşak, arkada tek payanda (düz levhaydı; payandası okçunun bacağından geçiyordu)
		var pv := Props.solid(self, Vector3(1.1, 1.5, 0.12), Vector3(x, 0.75 + O.y, z - 1.15), Color("8a6a40"), Vector3(-8, 0, 0))
		pv.get_child(0).visible = false
		var egik := Basis(Vector3.RIGHT, deg_to_rad(-8.0))
		var kl: Array = []
		for k in 6:
			kl.append([Mutfak.kalas_xf(Vector3(0.18, 1.5 + 0.05 * ((k * 3) % 4), 0.05), pv.position + egik * Vector3(-0.46 + k * 0.184, 0.0, 0.0), egik), Color("8a6a40").darkened(0.06 * ((k * 5 + i) % 4))])
		for ky: float in [-0.42, 0.4]:
			kl.append([Mutfak.kalas_xf(Vector3(1.06, 0.12, 0.05), pv.position + egik * Vector3(0, ky, 0.05), egik), Color("6a4c2c")])
		Mutfak.kalaslar(self, kl)
		Mutfak.direkler(self, [[Vector3(x - 0.3, O.y - 0.04, z - 0.5), pv.position + egik * Vector3(-0.3, 0.45, 0.06), 0.03]], Color("5a3e26"), 30 + i)
		# Canlı okçu: yayı gerer, nişan alır, oku sura bırakır (eskiden donuk dikiliyordu)
		var ar := Person.new({"coat": [Color("b3262d"), Color("6a4a3a"), Color("3a6b3a"), Color("8a6a4a")][i % 4], "pants": Color("e8e0d0"),
			"hat": "bork" if i % 2 == 0 else "turban", "mustache": true, "beard": i % 3 == 1, "skin": Color("d9a07a"), "n": 40 + i})
		ar.set_meta("gderi_tip", "osm_asker")      # G25b: kadro modeli tipi
		ar.set_meta("no_talk", true)
		ar.position = Vector3(x + 0.2, O.y, z)
		ar.rotation.y = PI
		add_child(ar)
		ar.equip("bow")
		_okcular.append(ar)
		DostTepki.tak(ar, player, {"izle": false, "vurulabilir": i in [2, 5]})      # yanına ok düşünce pavezin ardına çöker
		var al := preload("res://scripts/npc/archer_loop.gd").new()
		al.reach = Vector2(22.0, 30.0)
		if not sur.eski_mi:      # yeni set: dış surun yüzü ~33 m ötede; oklar hendeğin kenarına düşüyordu
			var yuz := z - sur.dis_sur_z1()
			al.reach = Vector2(yuz - 0.05, yuz + 0.05)
			al.inis = Vector2(sur.teras_y() + 3.0, sur.dis_yol_y() + 1.0)
			al.yan = 3.0
		ar.add_child(al)
	# Bölükler canlı: bakınır, yerinde kımıldar, ok yağınca çöker, çavuş bağırınca mızraklar kalkar (reserve_loop).
	# Eskiden donmuş kalabalık figürleriydi ("burada askerler hiç kıpırdamıyor").
	for spec in [[Vector3(-25.0, 0, 58.0) + O, Color("8a6a4a"), 7, 3, ["azap", "azap", "turban"]], [Vector3(24.0, 0, 58.5) + O, Color("2f5fa8"), 6, 3, ["bork"]]]:
		var c: Vector3 = spec[0]
		var group := {}
		var k := 0
		for j in int(spec[3]):
			for i in int(spec[2]):
				var hats: Array = spec[4]
				var sp := Person.new({"coat": (spec[1] as Color) if k % 4 != 3 else (spec[1] as Color).darkened(0.2), "pants": Color("e8e0d0"),
					"hat": hats[k % hats.size()], "mustache": true, "beard": k % 3 == 1, "skin": Color("d9a07a"), "n": k + int(c.x)})
				sp.set_meta("gderi_tip", "osm_asker")      # G25b: kadro modeli tipi
				sp.set_meta("no_talk", true)
				sp.position = c + Vector3((i - (int(spec[2]) - 1) * 0.5) * 1.3 + rng.randf_range(-0.1, 0.1), 0, j * 1.4 + rng.randf_range(-0.1, 0.1))
				sp.rotation.y = PI + rng.randf_range(-0.1, 0.1)
				add_child(sp)
				sp.equip("spear")
				var rl := preload("res://scripts/npc/reserve_loop.gd").new()
				rl.group = group
				rl.officer = k == 0
				sp.add_child(rl)
				k += 1
		var w := int(spec[2]) * 1.3 + 0.8
		var blk := Props.solid(self, Vector3(w, 2.0, int(spec[3]) * 1.4 + 0.6), c + Vector3(0, 1.0, (int(spec[3]) - 1) * 0.7), Color.WHITE)
		blk.get_child(0).visible = false
		blk.set_meta("no_climb", true)
		var fp := c + Vector3(w * 0.5 + 0.4, 0, 0)
		var sd := Dressing.new(2210 + int(absf(fp.x)))
		sd.sancak(fp, 5.0, 1.9, 1.3, Color("b3262d") if spec[1] == Color("2f5fa8") else Color("2e6a3a"))
		sd.build(self)
	var oy := O.y
	Scenery.ground_detail(self, Rect2(-32.0, 36.5 + O.z, 64.0, 41.0), 380, func(_x: float, _z: float) -> float: return oy, Color("3a4a2a"), 2205)
	# Kule önü (yayma P6): bir gecede kurulan kulenin yongası ve kesilmiş tahta artıkları, çiğnenmiş çamur, sepet
	# taşıyanların yolu (deri yığını ve toprak yığınından hendeğe). Seyrek, düzensiz; çarpışmasız.
	var flat0 := func(_x: float, _z: float) -> float: return oy
	var off_tower := func(x: float, z: float) -> bool: return absf(x - TOWER.x) > 2.6 or absf(z - TOWER.z) > 2.6
	# İki ağa pişirilir (LandWalls.bake_detail): çizim yükü iki çağrı
	var hard := SurfaceTool.new()
	hard.begin(Mesh.PRIMITIVE_TRIANGLES)
	var soft := SurfaceTool.new()
	soft.begin(Mesh.PRIMITIVE_TRIANGLES)
	LandWalls.bake_detail(hard, Nature.ground_detail(self, Rect2(TOWER.x - 6.5, 36.8 + O.z, 13.0, 9.0), "chips", 0.22, 2261, flat0, off_tower), [Color("a08860")])
	LandWalls.bake_detail(hard, Nature.ground_detail(self, Rect2(TOWER.x - 7.0, 37.0 + O.z, 14.0, 10.0), "plank", 0.025, 2262, flat0, off_tower), [Color("4c3d29")],
		Vector3(1.1, 1.0, 0.7))
	LandWalls.bake_detail(soft, Nature.ground_detail(self, Rect2(-14.0, 37.0 + O.z, 30.0, 22.0), "camp_mud", 0.02, 2263, flat0, off_tower), [Color("3e3426")])
	LandWalls.bake_detail(soft, Nature.trail(self, [PILE + Vector3(-1.6, 0, -1.2), Vector3(4.0, 0, 46.0) + O, DROP + Vector3(2.2, 0, 0.6)], "footprint", flat0, 1.3, 2264, 0.8),
		[Color("3a3024")])
	for pair: Array in [[hard, Nature._detail()], [soft, Nature._soft(false)]]:
		var gm := MeshInstance3D.new()
		gm.mesh = (pair[0] as SurfaceTool).commit()
		gm.material_override = pair[1]
		gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gm.set_meta("no_walk", true)
		add_child(gm)
	hasan = Person.new({"coat": Color("b3262d"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "skin": Color("d9a07a")})
	hasan.set_meta("spk", "SPK_HASAN")
	hasan.position = TOWER + Vector3(3.6, 0, 3.0)
	hasan.rotation.y = PI * 0.8
	add_child(hasan)
	hasan.look_target = player
	if GameState.flags.get("guards_like_tolga", false):
		huseyin = Person.new({"coat": Color("2f5fa8"), "pants": Color("e8e0d0"), "mustache": true, "skin": Color("d9a07a"),
			"hat": "fez" if GameState.given_to("spare_fez") == "huseyin" else "bork"})
		huseyin.set_meta("spk", "SPK_HUSEYIN")
		huseyin.position = TOWER + Vector3(4.9, 0, 3.4)
		huseyin.rotation.y = PI * 0.8
		add_child(huseyin)
		huseyin.look_target = player
	# Hendeği dolduran işçi zincirleri: kulenin iki yanında toprak yığınından kıyıya sepet taşırlar. Eskiden hendeği oyuncu
	# tek sepetle dolduruyor gibiydi. Yollar siperlerin, meşalelerin ve Hasan'ın dışından geçer.
	for side: Array in [[Vector3(12.5, 0, 53.0) + O, [2.6, 3.7, 4.8, 5.9, 7.0], 2251], [Vector3(-18.5, 0, 51.5) + O, [-7.6, -8.7, -9.8, -10.9, -12.0], 2252]]:
		var ch := EarthChain.new()
		if not sur.eski_mi:      # toprak hendeğin dibine (ya da yükselen dolgunun şevine) iner, havada yok olmaz: _tip_earth ile aynı hesap
			ch.derinlik = func() -> float: return O.y - sur.hendek_dip_y() - _dolgu_f * 4.0
		add_child(ch)
		var ds: Array[Vector3] = []
		for x: float in side[1]:
			ds.append(Vector3(x, 0, 37.1) + O)
		ch.setup(side[0], ds, ds.size(), side[2])
		chains.append(ch)
	for i in 3:
		var p := Person.new({"coat": [Color("7a6a58"), Color("8a5a3a"), Color("5a6a48")][i], "pants": Color("3a3028"), "hat": "turban",
			"mustache": true, "apron": Color("6a5a40"), "skin": Color("d9a07a")})
		p.set_meta("gderi_tip", "osm_isci")      # G25b: kadro modeli tipi
		p.set_meta("no_talk", true)
		# kulenin tabanının dışında (içine gömülmeden). Üçü yan yana aynı işi aynı duruşla yapmasın: biri yontar, biri çakar,
		# üçüncüsü bütün gün çalışmış, yere çökmüş soluklanıyor
		p.position = TOWER + [Vector3(-1.75, 0, 3.25), Vector3(-0.15, 0, 3.4), Vector3(1.9, 0, 3.75)][i]
		p.rotation.y = PI + [0.45, -0.3, 2.5][i]
		add_child(p)
		p.set_activity(["chop", "hammer", "sit_ground"][i])
		if i < 2:
			p.give_tool(["axe", "hammer"][i])       # yayma P6: marangoz baltasıyla yontar (boş elle havayı dövüyordu)
		carpenters.append(p)


## Hendekte dolaşan kalabalık şeritleri (BattleExtras): kulenin önündeki dolgunun iki yanı ve dış surun dibi.
## Yeni sette hendek dibi 6 m aşağıda; şeritler yeni hendeğin aynı oranındaki z'sinde, dolgunun (x 0 ± 5, şev 2 m) dışında;
## dış surun dibindeki şerit terasta.
## Şerit ucu dolgunun şevinden 2,6 m + 2 m dışarıda: BattleExtras.populate koşanın iki ucunu şerit boyunca ±2 m
## kaydırır. Eskiden uç şevin yalnız 0,6 m dışındaydı; koşan şevin üstüne çıkıp zemin_y'de, dolgunun 0,58 m üstünde
## havada kalıyordu (tam paket VISAUDIT float 22o, (−6,5; −8,1; 34,1) below=Toprak_KuleDolguSet_Carp).
func _hendek_seritleri() -> Array:
	if sur.eski_mi:
		return [[Vector3(-26.0, 0, 27.5), Vector3(-9.0, 0, 27.5), 4.0, 5, 4], [Vector3(3.5, 0, 27.5), Vector3(26.0, 0, 27.5), 4.0, 5, 4],
			[Vector3(-24.0, 0, 17.9), Vector3(24.0, 0, 17.9), 0.6, 0, 5]]
	var zh := sur.hendek_z((27.5 - 20.0) / 16.0)
	var zt := sur.dis_sur_z1() + 1.9
	return [[Vector3(-26.0, 0, zh), Vector3(-DOLGU_EN * 0.5 - 4.6, 0, zh), 4.0, 5, 4], [Vector3(DOLGU_EN * 0.5 + 4.6, 0, zh), Vector3(26.0, 0, zh), 4.0, 5, 4],
		[Vector3(-24.0, 0, zt), Vector3(24.0, 0, zt), 0.6, 0, 5]]


## Yeni sette hendeğin kule önündeki dolgusu: setin dolgu geçidinin (gedik önü x 0, en 10) yerinde, ama Osmanlı yakasından
## (uzak yakadan) surlara doğru dolar. Setin Dolgu parçasının aynı biçimi ve aynı yardımcısıyla (SurOyunAg._tumsek, toprak
## rengi, pişmiş ağ); Dolgu yakın yakadan dolduğu için kullanılmadı. f: 0 … 1 (1: kıyıyla aynı düzde set).
const SurOyunAg := preload("res://scripts/world/ist/sur_oyun_ag.gd")
const DOLGU_EN := 10.0
## Bir sepetin dolgusu (üç sepet 0,75; şafakta tam): eskide sepet başına 0,5 m yükselen kutu
const DOLGU_SEPET := 0.25
var _dolgu_kok: Node3D
var _dolgu_f := 0.0


func _dolgu_uzak(f: float) -> void:
	_dolgu_f = clampf(f, 0.0, 1.0)
	if _dolgu_kok == null:
		_dolgu_kok = Node3D.new()
		_dolgu_kok.name = "Toprak_KuleDolgusu"
		_dolgu_kok.transform = sur.cerceve()
		add_child(_dolgu_kok)
	for c in _dolgu_kok.get_children():
		_dolgu_kok.remove_child(c)
		c.queue_free()
	if _dolgu_f <= 0.0:
		return
	var a = sur.a
	var d: Dictionary = a.d
	var dy: float = a.dy
	var zm0 := float(d["zm0"])
	var zm1 := float(d["zm1"])
	var MD := float(d["MD"])
	var dip := dy - MD
	var gx := 0.0
	for g: Dictionary in a.hendek().get("gecis", []):
		if String(g["tur"]) == "dolgu":
			gx = float(g["x"])
	var plato := zm1 - _dolgu_f * (zm1 - zm0)
	var sev := MD / tan(deg_to_rad(32.0))
	var pts: Array = []
	if _dolgu_f >= 1.0:
		pts = [Vector2(zm0 - 1.7, dy + 0.03), Vector2(zm0 - 0.9, dy + 0.19), Vector2(zm0 + 0.1, dy + 0.19), Vector2(zm0 + 1.1, dy + 0.02), Vector2(zm1, dy + 0.02), Vector2(zm1 + 1.2, dy + 0.04)]
	else:
		pts = [Vector2(maxf(plato - sev, zm0 + 0.05), dip + 0.02 + maxf(0.0, MD - (plato - zm0 - 0.05) * MD / sev)),
			Vector2(minf(plato + 0.3, zm1 - 0.1), dy), Vector2(zm1, dy + 0.02), Vector2(zm1 + 1.2, dy + 0.04)]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_dolgu_f * 100.0) + 2207
	var taban := func(z: float) -> float:
		return dip if z > zm0 and z < zm1 else dy
	SurOyunAg._tumsek(_dolgu_kok, gx, pts, DOLGU_EN, 2.0, taban, Color("6e5c42"), "Toprak_KuleDolguSet", rng)
	SurOyunAg.pis(_dolgu_kok)


## Kuleden tüfekle vurulan surdakilerin kutusu (WallCrowd): iç surdan dış surun ova yüzünün 1,4 m ötesine
func _sur_kutusu() -> AABB:
	if sur.eski_mi:
		return AABB(Vector3(TOWER.x - 32.0, LandWalls.OUTER_H - 1.5, LandWalls.INNER_Z0 - 3.0), Vector3(64.0, 11.5, 25.0))
	var z0 := sur.ic_yol_z() - 5.1
	return AABB(Vector3(TOWER.x - 32.0, sur.dis_yol_y() - 1.5, z0), Vector3(64.0, 11.5, sur.dis_sur_z1() + 1.4 - z0))


## Toprak dolu sepet sırasının katısı (içlerinden yürünüyordu): 12 m'den kısa parçalar, yürüyen kişiler de çevresinden dolaşır
func _sepet_kati(a: Vector3, b: Vector3) -> void:
	var n := ceili(a.distance_to(b) / 10.0)
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		var sb := Props.solid(self, Vector3(absf(q.x - p.x) + 0.95, 1.5, absf(q.z - p.z) + 0.95), (p + q) * 0.5 + Vector3(0, 0.75, 0), Color.WHITE)
		sb.get_child(0).visible = false
		sb.set_meta("no_climb", true)


func _basket(parent: Node3D, pos: Vector3) -> void:
	Mutfak.toprak_kufe(parent, pos, Vector3(0.7, 0.62, 0.7), pos.x * 137.0, Color("5a4630"), 5 + int(absf(pos.x) * 7.0) % 9)


## Deri yığını: sehpada katlanmış ham deriler (her alışta biri eksilir), yanında ıslatma teknesi. Çevresinde dört usta
## deri sıyırır; hendek dolunca kulenin önüne geçip ilk derinin yerinde beklerler. Eskiden Tolga eline deri almadan
## kulenin önünde E'ye basıp "deri çakıyordu".
func _build_hide_pile() -> void:
	var c := HIDE_PILE
	var rng := RandomNumberGenerator.new()
	rng.seed = 2231
	# ASCI 44: sehpa, deriler ve tekne düz kutuydu; yontma sehpa, üst üste serilmiş ham postlar, oyma ahşap tekne
	var S := preload("res://scripts/level/siper.gd")
	var ay: Array = []
	for sx: float in [-0.6, 0.6]:
		for sz: float in [-1.0, 1.0]:
			ay.append([c + Vector3(sx * 1.06, -0.05, sz * 0.46), c + Vector3(sx, 0.56, sz * 0.3), 0.045])
		ay.append([c + Vector3(sx, 0.3, -0.42), c + Vector3(sx, 0.3, 0.42), 0.03])
	Mutfak.direkler(self, ay, Color("5e452e"), 22)
	var kl: Array = []
	for k in 5:
		kl.append([Mutfak.kalas_xf(Vector3(1.55, 0.05, 0.19), c + Vector3(0, 0.585, -0.4 + k * 0.2), Vector3(0, rng.randf_range(-1.5, 1.5), 0)), Color("7a5a3c").darkened(rng.randf() * 0.2)])
	Mutfak.kalaslar(self, kl)
	for i in 5:
		var kn := Node3D.new()
		kn.position = c + Vector3(rng.randf_range(-0.06, 0.06), 0.64 + i * 0.045, rng.randf_range(-0.05, 0.05))
		kn.rotation_degrees = Vector3(rng.randf_range(-2.0, 2.0), rng.randf_range(-16.0, 16.0) + (180.0 if i % 2 else 0.0), 0)
		add_child(kn)
		var po := S.tek_post(kn, 1.3, 1.15, 40 + i)
		po.rotation_degrees.x = 90.0
		po.position.z = 0.57
		_pile_hides.append(kn)
	# Islatma teknesi: suda bekleyen deriler, biri kenarından sarkar
	Mutfak.yalak(self, Transform3D(Basis.IDENTITY, c + Vector3(0, 0, 1.15)), false, Vector3(1.3, 0.45, 0.7))
	var sark := S.tek_post(self, 0.62, 0.6, 47)
	sark.position = c + Vector3(0.25, 0.5, 0.83)
	sark.rotation_degrees = Vector3(10.0, 0.0, 3.0)
	Props.interactable(self, "hidepile", Vector3(1.8, 1.4, 1.5), c + Vector3(0, 0.7, 0.1))
	var sb := Props.solid(self, Vector3(1.6, 0.9, 1.9), c + Vector3(0, 0.45, 0.5), Color.WHITE)
	sb.get_child(0).visible = false
	sb.set_meta("no_climb", true)
	for i in 4:
		var p := Person.new({"coat": [Color("6a5a48"), Color("8a6a4a"), Color("5a4a3a"), Color("7a6a58")][i], "pants": Color("3a3028"),
			"hat": ["turban", "none", "bork", "turban"][i], "mustache": true, "beard": i % 2 == 0, "apron": Color("5a4630"),
			"skin": Color("d9a07a"), "n": 60 + i})
		p.set_meta("gderi_tip", "osm_isci")      # G25b: kadro modeli tipi
		p.set_meta("no_talk", true)
		add_child(p)
		p.position = c + [Vector3(-1.35, 0, -0.45), Vector3(1.35, 0, -0.5), Vector3(-1.3, 0, 0.75), Vector3(1.3, 0, 0.7)][i]
		var d := c - p.position
		p.rotation.y = atan2(d.x, d.z)
		p.set_activity("chop")
		p.give_tool("knife")     # yayma P6: deriyi bıçakla sıyırır; işe (germe, çakma) geçince bıçak kalkar
		# Çekiç (yalnız çakarken görünür)
		var hm := Node3D.new()
		hm.name = "Hammer"
		p._elbow_r.add_child(hm)
		hm.position = Vector3(0, -0.3, 0.08)
		hm.rotation_degrees = Vector3(80, 0, 0)
		Props.cyl(hm, 0.018, 0.34, Vector3(0, 0.12, 0), Color("6a4a2c"), Vector3.ZERO, 5)
		Props.box(hm, Vector3(0.05, 0.05, 0.13), Vector3(0, 0.28, 0), Color("5a5a5e"))
		if EsyaModel.k38(hm, "esya_cekic", {"ana": "y", "k": Vector3(0, 1, 0), "y": "merkez"}) != null:
			hm.set_meta("esya_tur", "sap")
		hm.visible = false
		_crew.append(p)
	for i in 3:
		var r := Bogaz.make_rope(self, Color("b89a6a"), 0.02 if i < 2 else 0.016)
		r.visible = false
		_ropes.append(r)
	# Halatın oyuncunun elindeki yakın parçası: ince, yuvarlak, dış çizgisiz ip (ThraceRoad'un yakın plan borusu);
	# Stage halatının kalın, dış çizgili borusu kameraya yarım metrede kalın bir direk gibi duruyordu (yayma P6)
	_near_root = Node3D.new()
	add_child(_near_root)
	_rope_near = MeshInstance3D.new()
	_rope_far = MeshInstance3D.new()
	for m: MeshInstance3D in [_rope_near, _rope_far]:
		m.set_meta("no_walk", true)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override = LandWalls.hemp_material()
		m.visible = false
	_near_root.add_child(_rope_near)
	add_child(_rope_far)
	# Makara: üstteki derileri yukarı çekmek için sağ ön direğe bağlı (yeri her deride bir kat yukarı)
	_pulley = Node3D.new()
	tower.add_child(_pulley)
	Props.cyl(_pulley, 0.15, 0.06, Vector3.ZERO, Color("5a3e26"), Vector3(0, 0, 90), 10)
	Mutfak.direkler(_pulley, [[Vector3(0, 0, -0.12), Vector3(0, 0, 2.7), 0.055]], Color("4a3220"), 22)      # döşemenin üstünde yatan kol (kısa kutu, kenarda boşlukta duruyordu)
	_pulley.visible = false
	# Halat elde iken kulenin yüzüne yapışılmaz: eller çapraz kirişin, derinin içine giriyordu (yalnız o iş sürerken katı)
	_ip_onu = Props.solid(tower, Vector3(5.2, 2.4, 0.5), Vector3(0, 1.2, IP_ONU_Z.x), Color.WHITE)
	_ip_onu.get_child(0).visible = false
	_ip_onu.set_meta("no_climb", true)
	_ip_onu_ac(false)


## i. derinin yeri (kule yerel). Alt kenarı i. katın döşemesinde, üst kenarı bir üst katın altında.
func _hide_slot(i: int) -> Vector3:
	return Vector3(0, 3.0 + i * 4.2, -2.35)


## k. ustanın i. deride durduğu yer ve yönü (kule yerel; +Z'ye bakış 0). İlk deri yerden gerilir; üsttekileri
## yanlardakiler ve alttaki o derinin katında, kule içinden tutar.
func _crew_spot(i: int, k: int) -> Array:
	var yf := 0.95 + 4.2 * i
	var yt := 0.95 + 4.2 * (i + 1)
	match k:
		0:
			return [Vector3(-0.4, yt, -1.95), PI]
		1:
			return [Vector3(-2.95, 0.0, -2.85), PI * 0.5] if i == 0 else [Vector3(-1.95, yf, -1.95), PI]
		2:
			return [Vector3(2.95, 0.0, -2.85), -PI * 0.5] if i == 0 else [Vector3(1.95, yf, -1.95), PI]
		_:
			return [Vector3(1.35, 0.0, -3.05), 0.0] if i == 0 else [Vector3(0.6, yf, -1.95), PI]


func _crew_to(i: int) -> void:
	_crew_at = i
	for k in _crew.size():
		var sp := _crew_spot(i, k)
		_crew[k].global_position = tower.to_global(sp[0])
		_crew[k].rotation.y = sp[1]
		_crew[k].set_activity("hammer" if k == 0 else "")
		_crew_hammer(k, k == 0)


func _crew_hammer(k: int, on: bool) -> void:
	var hm := _crew[k].find_child("Hammer", true, false) as Node3D
	if hm:
		hm.visible = on


## Ustalar sıradaki derinin yerine, oyuncu bakmıyorken geçer (yığından kuleye, ya da bir kat yukarı)
func _crew_relocate() -> void:
	if baskets < 3 or hides >= 3 or _hide_set or _crew_at == hides:
		return
	var cam := get_viewport().get_camera_3d()
	var to_t := (TOWER + Vector3(0, 4.0, 0)) - cam.global_position
	if GameState.autotest or (-cam.global_basis.z).dot(to_t.normalized()) < 0.3:
		_crew_to(hides)


## Bakmadan etkileşim: sepet eldeyken hendeğin kıyısında "drop"; deri, kova ya da gerili deri varken kulenin önünde
## "hides" (ön yüzün dibi: ilk deri orada çakılır, üsttekiler oradan makaranın halatıyla yukarı çekilir)
func _zone_tick() -> void:
	var z := ""
	var gp := player.global_position
	var lp := tower.to_local(gp)
	var front := absf(lp.x) < 2.7 and lp.z < -2.0
	if carrying == "basket":
		if gp.z < DROP.z + 1.6 and absf(gp.x - TOWER.x) < 11.0:
			z = "drop"
	elif carrying == "bucket" or carrying == "hide" or _hide_set:
		if front:
			z = "hides"
	player.zone_focus = z


func _refresh_prompt() -> void:
	_on_focus(player.focus_id)


## Deri ustalara geçer: ilki yerinde gevşek gerilir; üsttekiler kulenin dibinde, makaradan inen halata bağlanır
func _give_hide() -> void:
	_drop_carry()
	if _crew_at != hides:
		_crew_to(hides)
	_hide_set = true
	_hide_p = 0.0
	if hides == 0:      # "Sıkı çak" öğüdü Tolga çakarken gelir (iş bitip halat çekilirken geliyordu)
		hud.bark("SPK_HASAN", "D22O_H_HIDE_1", 2.5)
	var h := _hides[hides]
	h.visible = true
	var acts := ["lean_down", "stretch_pull", "stretch_pull", "throw_down"] if hides == 0 else ["lean_down", "stretch_up", "stretch_up", "stretch_low"]
	for k in _crew.size():
		_crew[k].set_activity(acts[k])
		_crew_hammer(k, false)
	_pulley.visible = hides > 0
	_pulley.position = Vector3(0.9, 0.95 + 4.2 * (hides + 1) + 0.06, MAKARA_Z)      # derinin ve çapraz kirişin önünden iner (halat ikisinin içinden geçiyordu)
	_ip_onu_ac(hides > 0)
	for r in _ropes:
		r.visible = true
	_ropes[2].visible = false      # halatın oyuncuya inen parçası _rope_far/_rope_near (ince yuvarlak ip)
	_pose_hide(hides, 0.0)
	_update_ropes()
	Audio.sfx("bez", -18.5, 1.10)
	_update_objective()
	_refresh_prompt()


## Derinin durumu (p: 0 → 1). İlki yerinde gevşekten gergine; üsttekiler dipten yerine çekilir (son %30'da ustalar çakar).
func _pose_hide(i: int, p: float) -> void:
	var h := _hides[i]
	var slot := _hide_slot(i)
	var taut := p
	var sway := 0.0
	if i == 0:
		h.position = slot
	else:
		var u := clampf(p / 0.7, 0.0, 1.0)
		u = u * u * (3.0 - 2.0 * u)
		# Başın üstünden başlar (ilk derinin önünde), yerine çıkar; en son kule yüzüne yaslanır
		h.position = Vector3(0, lerpf(4.9, slot.y, u), lerpf(-2.62, slot.z, clampf((p - 0.6) / 0.1, 0.0, 1.0)))
		taut = clampf((p - 0.7) / 0.3, 0.0, 1.0)
		sway = sin(_t * 5.0) * 0.02 * (1.0 - taut)
	h.scale = Vector3(lerpf(0.9, 1.0, taut), lerpf(0.93, 1.0, taut), 1.0)
	h.rotation = Vector3(sway, 0, lerpf(0.05, 0.0, taut))


## İpler: üstteki usta derinin üst kenarını tutar; üsttekilerde öbür köşe makaradan geçip oyuncunun elindeki halata iner
func _update_ropes() -> void:
	var h := _hides[hides]
	var top := h.position + Vector3(0, 1.9 * h.scale.y, 0)
	var tl := tower.to_global(top + Vector3(-1.6, 0, 0))
	var tr_ := tower.to_global(top + Vector3(1.6, 0, 0))
	var man := _crew[0]
	var hand := man.global_position + man.global_basis.z * 0.55 + Vector3(0, 0.85, 0)
	Bogaz.rope(_ropes[0], hand, tl)
	if hides == 0:
		Bogaz.rope(_ropes[1], hand, tr_)
	else:
		var pul := _pulley.global_position
		# İp makaranın tekerinin üstünden geçer: iki kol tekerin iki yanından iner
		var pb := _pulley.global_basis
		var to_h := (tr_ - pul).normalized()
		Bogaz.rope(_ropes[1], pul + pb.y * 0.15 + to_h * 0.1, tr_)
		_rope_hands(pul + pb.y * 0.15)


## Halat iki elde (yayma P6): iki yumruk da makaraya giden gergin ipin üstünde, sağ el üstte, sol el altta. Ölçüler metre.
const IP_R := 0.013                              # görünen ipin yarıçapı
const IP_TUT := 0.015                            # parmakların sardığı yarıçap
const IP_YER := Vector3(0.15, 0.0, -0.40)        # üstteki yumruğun en yüksek yeri: gövdeye göre, göz hizasından
const IP_BAK := Vector2(-0.35, 0.3)              # yukarı ya da aşağı bakınca eller ip boyunca ne kadar iner, çıkar
const IP_ARA := 0.18                             # iki yumruğun arası
const IP_CEKIS := 0.07                           # bir elin çekiş boyu (IP_ARA'nın yarısını aşmaz: eller birbirine girmez)
const MAKARA_Z := -3.6
const IP_ONU_Z := Vector2(-2.15, -2.51)          # kule önündeki engelin ortası: boşta, halat eldeyken (oyuncu z -3,06'da durur)
const IP_UZAK := 4.0                             # makaranın dibinden bu kadar uzaklaşan halatı bırakır (m)
var _ip_onu: StaticBody3D
var _ip_onu_tw: Tween
var _cek_faz := 0.0


func _ip_onu_ac(on: bool) -> void:
	for cs in _ip_onu.find_children("*", "CollisionShape3D", true, false):
		(cs as CollisionShape3D).set_deferred("disabled", not on)
	if _ip_onu_tw:
		_ip_onu_tw.kill()
	_ip_onu.position.z = IP_ONU_Z.x
	if on:      # oyuncuyu yavaşça yarım adım geri iter
		_ip_onu_tw = create_tween()
		_ip_onu_tw.tween_property(_ip_onu, "position:z", IP_ONU_Z.y, 0.35)


## Makaradan inen halat üstteki yumruğa girer, alttakinden çıkar, ucu ayağının önüne sarkar. Yakın parça kameranın çerçevesinde,
## uzak parça dünyada; ikisi de ince yuvarlak ip. Eller sırayla çeker: biri aşağı çekerken öbürü ipin üstünde yukarı kayar.
func _rope_hands(top: Vector3) -> void:
	var dip := tower.to_local(player.global_position) - _pulley.position
	if Vector2(dip.x, dip.z).length() > IP_UZAK:
		_ip_sarkar(top)
		return
	if _pulling:
		_cek_faz = fmod(_cek_faz + get_process_delta_time() * 1.6, 1.0)
	var k := 0.5 - 0.5 * cos(_cek_faz * TAU)
	_rope_held = true
	var pc := player.camera
	var ust := pc.global_position + player.global_basis.orthonormalized() * IP_YER
	var yon := (top - ust).normalized()
	ust += yon * clampf(-IP_YER.z * tan(pc.rotation.x * 0.7), IP_BAK.x, IP_BAK.y)
	var ek := pc.global_basis.inverse() * yon
	player.iki_tut(pc.to_local(ust - yon * (IP_ARA + IP_CEKIS * (1.0 - k))), ek, pc.to_local(ust - yon * IP_CEKIS * k), ek, IP_TUT)
	var cam := player.camera
	var cb := cam.global_basis
	var hi := player.yumruk_yeri(false)
	var lo := player.yumruk_yeri(true)
	# Yakın parça kameranın çerçevesinde (_near_root): üstteki yumruğun 1 m ötesinden yumruklardan geçip ucu aşağı
	# sarkar; noktalar 4 mm'den az oynadıysa ağ yeniden kurulmaz (daha kalın eşikte ip parmakların arasından kayıyordu)
	_near_root.global_transform = cam.global_transform
	var hl := cam.to_local(hi)
	var ll := cam.to_local(lo)
	var dl := (cb.inverse() * (top - hi)).normalized()
	var down := cb.inverse() * Vector3.DOWN
	var ana := (hl - ll).normalized() if hl.distance_to(ll) > 0.02 else dl
	var pts: Array = [hl + dl * 1.0, hl, ll, ll - ana * 0.07, ll + down * 0.3 - ana * 0.02, ll + down * 1.2]
	var last: Array = _rope_near.get_meta("pts", [])
	var moved := last.size() != pts.size()
	if not moved:
		for i in pts.size():
			if (last[i] as Vector3).distance_to(pts[i]) > 0.004:
				moved = true
				break
	if moved:
		_rope_near.set_meta("pts", pts)
		_rope_near.mesh = ThraceRoad.tube_mesh(pts, IP_R, Color("c8b080"))
	_rope_near.visible = true
	# Uzak parça (makaraya giden 6–9 m): aynı ip, gergin; uçlar 2 cm'den az oynadıysa yeniden kurulmaz. (Stage halatının dış
	# çizgili borusu kadrajı kesen kalın gri direk gibi duruyordu.)
	var join := cam.to_global(hl + dl * 0.9)
	if _far_join.distance_to(join) > 0.02 or _far_top.distance_to(top) > 0.02:
		_far_join = join
		_far_top = top
		_rope_far.mesh = ThraceRoad.tube_mesh([top, join], IP_R, Color("c8b080"))
	_rope_far.visible = true


## Halatı bırakıp uzaklaşan oyuncunun ardında ip makaradan yere sarkar (kule boyunca oyuncunun peşinden uzuyordu)
func _ip_sarkar(top: Vector3) -> void:
	if _rope_held:
		_rope_drop()
	var yer := tower.to_global(Vector3(_pulley.position.x, 0.03, _pulley.position.z))
	_far_top = top
	_rope_far.visible = true
	if _far_join != yer:
		_far_join = yer
		_rope_far.mesh = ThraceRoad.tube_mesh([top, yer + Vector3(0, 0.25, 0), yer + Vector3(0.04, 0.05, 0), yer + Vector3(0.22, 0, 0.05), yer + Vector3(0.42, 0, -0.04),
			yer + Vector3(0.3, 0, -0.14), yer + Vector3(0.1, 0, -0.06), yer + Vector3(0.24, 0.02, 0.08)], IP_R, Color("c8b080"))


func _rope_drop() -> void:
	if _rope_held:
		_rope_held = false
		player.release_both()
	if _rope_near:
		_rope_near.visible = false
		_rope_far.visible = false
		_far_join = Vector3.INF


## E basılı: ilk deride Tolga çakar (elde çekiç); üsttekilerde halatı çeker, deri yukarı çıkınca ustalar çakar
func _hide_tick(delta: float) -> void:
	var need := HIDE_TIME if hides == 0 else HAUL_TIME
	_hide_p = minf(1.0, _hide_p + delta / need)
	hud.set_chase(tr("UI_CH22O_HAMMER" if hides == 0 else "UI_CH22O_HAUL"), _hide_p, false, false)    # iş çubuğu: kovalama müziği değil
	_deri_cubuk = true
	_pose_hide(hides, _hide_p)
	_nail_t += delta
	if hides == 0:
		_hammer_show(true)
		_hammer.rotation.x = -0.2 - absf(sin(_t * 7.5)) * 1.1
		if _nail_t > 0.42:
			_nail_t = 0.0
			Audio.sfx("cekic", -16.0, 1.21)
			player.shake(0.05)
	else:
		if _nail_t > 0.9:
			_nail_t = 0.0
			Audio.sfx("gicir_ince", -6.5)
		if _hide_p > 0.7:
			for k in [1, 2]:
				if _crew[k].activity != "hammer":
					_crew[k].set_activity("hammer")
					_crew_hammer(k, true)
	if _hide_p >= 1.0:
		_deri_cubuk_kapat()
		_hide_done()


var _deri_cubuk := false

## İş yarıda bırakılınca "Çakılıyor" çubuğu ekranda kalmasın (ilerleme durur, yeniden basınca oradan sürer)
func _deri_cubuk_kapat() -> void:
	if _deri_cubuk:
		_deri_cubuk = false
		hud.set_chase("", 0.0)


func _hammer_show(on: bool) -> void:
	if on and _hammer == null:
		_hammer = Node3D.new()
		player.camera.add_child(_hammer)
		_hammer.position = Vector3(0.02, -0.26, -0.44)
		Props.cyl(_hammer, 0.016, 0.32, Vector3(0, 0.1, 0), Color("6a4a2c"), Vector3.ZERO, 5)
		Props.box(_hammer, Vector3(0.045, 0.045, 0.12), Vector3(0, 0.26, -0.02), Color("5a5a5e"))
		Props.strip_outlines(_hammer)
		EsyaModel.alet(_hammer, "esya_cekic", 130.0)      # G38
	if _hammer:
		_hammer.visible = on
	# Sol el çekici tutar (kameraya asılı duruyordu)
	if on:
		if _hammer.has_node("GModel"):
			player.sol_tut(_hammer.position, _hammer.basis.y)
		else:
			player.free_hold = Vector3(-0.01, -0.3, -0.42)
	elif _carry == null and not _rope_held:      # halat elde: free_hold'u hold_both yazar
		player.free_hold = Vector3.INF


## Kuşatma kulesi: bölüm 22'deki kulenin aynısı; katlar gece boyunca birer birer görünür, deriler sonradan çakılır.
func _build_tower() -> void:
	tower = Node3D.new()
	tower.position = TOWER
	add_child(tower)
	var wood := Color("4a3220")
	SiegeTower.iskelet(tower, wood)      # ASCI 44: 22 ile ortak kaba direkler, tekerler
	for li in 4:
		var lv := Node3D.new()
		tower.add_child(lv)
		var y: float = [0.8, 5.0, 9.2, 13.4][li]
		SiegeTower.kat_katisi(lv, y)
		SiegeTower.kat(lv, y, wood)
		if li < 3:
			var cp: Array = []      # çapraz kirişler damarlı, tek çizim
			for d: float in [-35.0, 35.0]:
				cp.append([SavasAlani.Mutfak.kalas_xf(Vector3(0.18, 5.2, 0.14), Vector3(0, y + 2.2, -2.5 - 0.02 * signf(d)), Vector3(0, 0, d)), wood.lightened(0.14)])
			SavasAlani.Mutfak.kalaslar(lv, cp)
		_levels.append(lv)
	# Merdiven (arka yüz, ordugâh tarafı)
	_merdiven = SiegeTower.arka_merdiven(tower)
	Props.interactable(tower, "ladder", Vector3(1.6, 2.2, 1.2), Vector3(0, 1.1, 3.0))
	# Ön yüzün deri panelleri (surlara bakan yüz): başta yok, Tolga çakar
	for i in 3:
		var h := SiegeField.hide_panel(tower, Vector3(0, 3.0 + i * 4.2, -2.35), 4.7, 3.8, false, 221 + i)
		h.visible = false
		_hides.append(h)
	# Deri çakma/çekme yeri bakmadan bulunur (_zone_tick): kulenin önü ya da sağ köşesi
	SiegeTower.dip_katisi(tower)
	# Sancak tepe katının: kat kurulmadan gökte asılı durmasın
	preload("res://scripts/world/ist/kumas.gd").bayrak(_levels[3], Vector3(0.6, 16.25, -0.86), Vector3.BACK, 1.8, 1.1, Color("b3262d"), [], 8, "Sancak")
	preload("res://scripts/level/mutfak.gd").direkler(_levels[3], [[Vector3(0.6, 13.6, -0.9), Vector3(0.6, 16.4, -0.9), 0.05]], wood.lightened(0.2), 15)
	_fire_light = OmniLight3D.new()
	_fire_light.position = Vector3(0, 4.0, -2.8)
	_fire_light.light_color = Color("ff8a3a")
	_fire_light.light_energy = 0.0
	_fire_light.omni_range = 40.0
	tower.add_child(_fire_light)


func _show_levels(n: int) -> void:
	_merdiven.visible = n >= 3      # ucu üçüncü döşemeye yaslanır: o kat yokken boşluğa dayalı duruyor, çıkanı boşluğa bırakıyordu
	for i in _levels.size():
		_levels[i].visible = i < n
		# Henüz çakılmamış katın döşemesi görünmezken basılmasın (eskiden gizli katlar kulenin içinde görünmez tavan
		# ve zemin gibi duruyordu: merdivenden çıkarken kafa çarpıyor, havada durulabiliyordu)
		for cs in _levels[i].find_children("*", "CollisionShape3D", true, false):
			(cs as CollisionShape3D).set_deferred("disabled", i >= n)


var _fire_snd: AudioStreamPlayer3D

func _burn(level: int) -> void:
	if _fire_snd == null:
		_fire_snd = Audio.loop_at("yangin", tower, 1.0)     # kule sessiz yanıyordu
	for i in 4 * level:
		var f := Flame.blaze(tower, randf_range(0.4, 0.9), randf_range(1.2, 2.6), Vector3(randf_range(-2.2, 2.2), randf_range(0.8, 5.0 + level * 3.0), randf_range(-2.4, -1.6)))      # alev (eskiden turuncu koni)
		_fire.append(f)
	_fire_light.light_energy = 3.0 + level * 3.0


func _make_night() -> void:
	# Sabahın şafak tween'i (make_dawn) sürerken gece renklerini ezmesin: önce durdur
	walls._dawn_gen += 1
	if walls._dawn_tw and walls._dawn_tw.is_valid():
		walls._dawn_tw.kill()
	var e := walls.env.environment
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	sm.sky_top_color = Color("0b1330")
	sm.sky_horizon_color = Color("2a3560")
	sm.ground_horizon_color = Color("1c2238")
	# Tek ton laciverdi kır: gök dolgusu daha gri ve az, ay daha güçlü ve soluk; sıcak odak gedikteki ateş (SavasAlani.rampa)
	e.ambient_light_color = Color("6f7796")
	e.ambient_light_energy = 0.44
	e.fog_light_color = Color("1a2240")
	e.fog_density = 0.006
	walls.moon.light_color = Color("bccaf0")
	walls.moon.light_energy = 0.95
	walls.moon.shadow_opacity = 0.62      # yanık kulenin iskelet gölgesi rampayı kapkara çizgilerle bölüyordu
	walls.moon.rotation_degrees = Vector3(-34, -20, 0)
	if walls.field:
		walls.field.set_mode("night")


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH22O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH22O_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	_make_night()
	_show_levels(1)
	player.global_position = TOWER + Vector3(4.0, 0.05, 6.0)
	player.face(hasan.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık, elde eşya (kuşatma bölümlerinde el hiç açılmıyordu)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# Açılış sözleri oyuncu serbestken söylenir (iş ekranda; Hasan oyuncuyu izler)
	var lines: Array = [["SPK_NIHAT", "D22O_N_01"],
		["SPK_HASAN", "D22O_H_01_KNOWN" if GameState.has_met("guards") else "D22O_H_01"],   # kapıdaki nöbetçi (4a, 10O)
		["SPK_TOLGA", "D22O_T_01"]]
	# Önce kâtibin geçmişi, sonra görev (eskiden Hasan işi anlatıp sonra "Rumların tercümanıymışsın, sorgusu sonra"
	# diyordu: sıra ters). Kaza rotasından dönüş (30O.2 → 21): Rumların elinden dönen, topallayan kâtip
	if GameState.flags.get("siege_captive_21", false):
		_captive_back = true
		if Siege.outcome(30) == "30O.2":
			_carry_mult = 0.6
		lines.append(["SPK_HASAN", "D22O_H_CAPTIVE"])
		lines.append(["SPK_TOLGA", "D22O_T_CAPTIVE"])
		lines.append(["SPK_NIHAT", "D22O_N_CAPTIVE"])      # kaçışın kendisi hiç anlatılmıyordu ("Grant'e kaçtı denecek")
	else:
		# Blakherna (30o): surda Rum'u yenen kâtibi bölük konuşuyor; surdan atılan kâtip topallıyor
		match Siege.outcome(30):
			"30O.1":
				_warn_time = 5.0
				lines.append(["SPK_HASAN", "D22O_H_BLAKH_OK"])
			"30O.2":
				_carry_mult = 0.6
				lines.append(["SPK_HASAN", "D22O_H_BLAKH_BAD"])
	lines.append(["SPK_HASAN", "D22O_H_02"])
	if huseyin:
		lines.append(["SPK_HUSEYIN", "D22O_HU_01"])
	player.face(hasan.global_position + Vector3(0, 1.5, 0))
	player.frozen = false
	phase = "build"
	sur_er.dostlar(_okcular)
	sur_er.basla()
	Lore.scatter(self, "22o")
	_update_objective()
	hud.say_chain(lines)
	if GameState.autotest:
		while hud.chain_busy():
			await get_tree().process_frame
	if GameState.autotest:
		_auto_build()
	while phase == "build":
		await get_tree().process_frame
	await _dawn()
	await _fire_night()
	await _end_chapter()


func _update_objective() -> void:
	if phase != "build":
		return
	if carrying == "basket":
		hud.set_objective(tr("UI_OBJ22O_DROP") % [baskets, 3], DROP + Vector3(0, 1.0, 0))
	elif carrying == "bucket":
		hud.set_objective(tr("UI_OBJ22O_WET"), TOWER + Vector3(0, 1.5, -2.9))
	elif carrying == "hide":      # deri daha kucakta: istem "ustalara ver" derken hedef "çak (E basılı)" yazıyordu
		hud.set_objective(tr("UI_OBJ22O_GIVE") % [hides, 3], TOWER + Vector3(0, 1.5, -2.9))
	elif _hide_set:
		if hides == 0:
			hud.set_objective(tr("UI_OBJ22O_HIDE") % [hides, 3], TOWER + Vector3(0, 1.5, -2.9))
		else:
			hud.set_objective(tr("UI_OBJ22O_HAUL") % [hides, 3], TOWER + Vector3(0, 1.5, -2.9))
	elif baskets < 3:
		hud.set_objective(tr("UI_OBJ22O_BASKET") % [baskets, 3], PILE + Vector3(0, 1.2, 0))
	elif hides < 3:
		hud.set_objective(tr("UI_OBJ22O_TAKEHIDE") % [hides, 3], HIDE_PILE + Vector3(0, 1.2, 0))
	elif not wet:
		hud.set_objective(tr("UI_OBJ22O_WATER"), WATER + Vector3(0, 1.2, 0))


func _check_done() -> void:
	if baskets >= 3 and hides >= 3 and wet:
		phase = "built"
		player.zone_focus = ""
		_auto_e = false
		hud.set_objective("")


func _auto_build() -> void:
	while phase == "build":
		await get_tree().create_timer(0.15, false).timeout
		if carrying == "basket":
			# Kıyıda, kulenin önünden uzakta, nereye bakarsa baksın
			player.global_position = Vector3(7.5, 0.05, 38.2) + O
			await get_tree().physics_frame
			await get_tree().process_frame
			_on_interact(player.focus_id)
		elif carrying == "bucket":
			_wet()
		elif baskets < 3:
			_on_interact("pile")
		elif hides < 3:
			if carrying == "hide":
				player.global_position = tower.to_global(Vector3(0.0, 0.05, -3.05))
				await get_tree().physics_frame
				await get_tree().process_frame
				_on_interact(player.focus_id)
			elif _hide_set:
				_auto_e = player.focus_id == "hides"
			else:
				_auto_e = false
				_on_interact("hidepile")
		else:
			_auto_e = false
			_on_interact("water")


func _take(kind: String) -> void:
	carrying = kind
	_carry = Node3D.new()
	_carry.position = Vector3(0, -0.55, -0.8)
	player.camera.add_child(_carry)
	if kind == "basket":
		_basket(_carry, Vector3(0, -0.25, 0))
	elif kind == "hide":
		# Dürülmüş deri, iki yerinden bağlı (yığından biri eksilir)
		_carry.position = Vector3(0.05, -0.5, -0.75)
		Props.cyl(_carry, 0.15, 0.95, Vector3.ZERO, Color("6a4a30"), Vector3(0, 0, 80), 8)
		for u: float in [-0.3, 0.3]:
			Props.cyl(_carry, 0.16, 0.035, Vector3(-0.985, 0.174, 0) * u, Color("3a2a1c"), Vector3(0, 0, 80), 8)
		if not _pile_hides.is_empty():
			_pile_hides.pop_back().queue_free()
		for k in _crew.size():
			if _crew_at < 0:
				_crew[k].set_activity("")
	else:
		_carry.position = Vector3(-0.3, -0.3, -0.8)
	Props.strip_outlines(_carry)
	# G28: yeni modeller açıkken taşınan sepet ve kova Tripo modeli (aynı yerde, aynı boyda)
	if kind == "basket":
		EsyaModel.degistir(_carry, "esya_sepet", {"e": [Vector3(0, 0, 1), Vector3(0, 1, 0)], "k": Vector3(1, 0, 1), "golge": false})      # sapı yanlamasına: ortadan geçen dikme önünü kapatıyordu
		_carry.position = Vector3(0, -0.68, -0.82)
	elif kind == "hide":
		# G38: dürülmüş deri (rulo ekseni modelde Z), aynı eğimle
		EsyaModel.k38(_carry, "esya_durulmus_deri", {"e": [Vector3(0, -0.174, 0.985), Vector3(0, 0.985, 0.174)], "k": Vector3(1, 0, 0),
			"y": "merkez", "kutu": AABB(Vector3(-0.475, -0.15, -0.15), Vector3(0.95, 0.3, 0.3))})
	else:
		EsyaModel.kova_as(player, _carry, "kova", Vector3.ZERO)      # sol yumruk kulpta, kova elin altında asılı (29'daki gibi; kol kovanın ağzından suya yatıyordu)
	player.speed_mult = _carry_mult
	Carry.attach(player, _carry, {"weight": 0.75, "balance": kind == "bucket"})
	# Toprak dolu sepet ve dürülmüş deri iki elle taşınır (sağ el boş, havada duruyordu)
	if kind == "basket":
		player.hold_both(Vector3(-0.33, 0.2, 0.06), Vector3(0.33, 0.2, 0.06), _carry)
	elif kind == "hide":
		player.avuclarla(Vector3(-0.27, -0.12, 0.04), Vector3(0.27, -0.21, 0.04), _carry)
	Audio.sfx("al", -4.0, 0.93)
	_update_objective()


func _drop_carry() -> void:
	carrying = ""
	player.release_both()
	player.free_hold = Vector3.INF
	if _carry:
		_carry.queue_free()
		_carry = null
	player.speed_mult = 1.0


func _hide_done() -> void:
	var h := _hides[hides]
	h.visible = true
	h.position = _hide_slot(hides)
	h.scale = Vector3.ONE
	h.rotation = Vector3.ZERO
	_hide_set = false
	_hide_p = 0.0
	_hammer_show(false)
	_rope_drop()
	_ip_onu_ac(false)
	for r in _ropes:
		r.visible = false
	_pulley.visible = false
	for k in _crew.size():
		_crew[k].set_activity("hammer" if k == 0 else "")
		_crew_hammer(k, k == 0)
	hides += 1
	# Bir üst kat görünür: sıradaki derinin üst kenarını tutacak usta orada durur
	_show_levels(mini(4, 2 + hides))
	Audio.sfx("cekic", -8.5, 1.14)
	if hides == 2:
		hud.bark("SPK_HASAN", "D22O_H_HIDE_2", 2.5)
	_update_objective()
	_refresh_prompt()
	_check_done()


## Sepet oyuncunun önünden hendeğe boşalır: toprak kıyıdan aşağı dökülür, toz kalkar
func _tip_earth(yer := Vector3.INF) -> void:
	var fwd := -player.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.1 else Vector3.FORWARD
	var at := player.global_position + Vector3(0, 0.9, 0) + fwd * 0.5
	if yer != Vector3.INF:
		at = yer      # ırgatın sepeti
	var edge := Vector3(at.x, O.y, minf(at.z, 36.4 + O.z))
	# Kıyıdan dibe (ya da dolgunun şevine) düşüş: eski hendek 2,9 m (toprak 3,2 m düşer), yeni 6 m
	var dus := 3.2 if sur.eski_mi else edge.y - sur.hendek_dip_y() - _dolgu_f * 4.0
	for k in 6:
		var clod := SavasAlani.kesek(self, randf_range(0.08, 0.14))
		clod.global_position = at + Vector3(randf_range(-0.2, 0.2), 0, 0)
		var land := edge + Vector3(randf_range(-0.6, 0.6), -dus, randf_range(-1.8, -0.8))
		var tw := clod.create_tween()
		tw.tween_property(clod, "global_position", land, randf_range(0.55, 0.75)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(clod.queue_free)
	Vfx.dust(self, edge + Vector3(0, -dus * 0.75, -1.4), 0.8)


func _wet() -> void:
	_drop_carry()
	wet = true
	for i in 4:
		Vfx.steam(self, TOWER + Vector3(randf_range(-2.0, 2.0), randf_range(1.5, 9.0), -2.6), false, 3.0)
	Audio.sfx("dok", -2.5)
	hud.bark("SPK_HASAN", "D22O_H_WET", 3.0)
	_update_objective()
	_check_done()


## Ok yağmuru: uyarıdan sonra siperin (ya da kulenin dibinin) 3 m yakınında olmayan Tolga'nın fesine ok saplanır.
func _covered() -> bool:
	var p := player.global_position
	if p.distance_to(TOWER + Vector3(0, 0, 2.0)) < 4.0:
		return true
	for c: Vector3 in COVERS:
		if Vector2(p.x - c.x, p.z - c.z).length() < 3.0:
			return true
	return false


func _yaylim_sn() -> float:
	return sur_er.varis_sn(player.global_position)


func _volley_tick(delta: float) -> void:
	if GameState.autotest:
		return
	if hud.chain_busy():
		return                       # açılış sözleri sürerken yaylım başlamaz (uyarı sözleri keser)
	if Trespass.SurNobeti.mesgul(self):      # savunanların arasında dövüşüyor: kendi adamlarının içine yaylım inmez, Hasan 60 m öteden "sipere" demez
		if _warn >= 0.0:
			_warn = -1.0
			_yaylim_ok = false
			_update_objective()
		_volley = maxf(_volley, 5.0)
		for ch in chains:
			ch.duck = false
		return
	if not _sur_atar:
		_sur_atar = true
		sur_er.pay_ver(0.25)      # açılış sözleri bitti: surdakiler artık oyuncuya da nişan alır
	for ch in chains:
		ch.duck = _warn >= 0.0
	if _warn >= 0.0:
		_warn += delta
		# Okları surdaki okçular atar (Garrison.karsi_sur): yay gerilir, oklar havada görünür, uyarı bitince yere iner.
		# Eskiden oklar atansız, yerde saplı beliriyordu
		if not _yaylim_ok and _warn >= _warn_time - _yaylim_sn():
			_yaylim_ok = true
			_yaylim_yer = player.global_position + Vector3(player.velocity.x, 0, player.velocity.z).limit_length(4.0)
			sur_er.yaylim(_yaylim_yer, 10, 5.0, 2.4 if _covered() else 1.0)
		if _warn >= maxf(_warn_time, _yaylim_sn()):
			_warn = -1.0
			_yaylim_ok = false
			_volley = VOLLEY_EVERY
			_update_objective()
			Audio.sfx("ok_gec", -1.0)
			if not _covered():
				arrows += 1
				# İlk ok fese saplanır: sıyırır ("kafama değil" denirken 30 can gidiyordu); fes yoksa gerçek yara
				var fesli := hud.tolga_wears_fez()
				var in_fez := arrows == 1 and fesli
				_fes_ok += int(fesli)
				player.hurt(6.0 if in_fez else 30.0, Vector3(player.global_position.x, 8.0, player.global_position.z - 20.0))
				# "Bu fes artık kirpi" yalnız fes baştayken ikinci okta; fessizken fesi anmayan söz
				hud.bark("SPK_TOLGA", "D22O_T_ARROW_%d" % (1 if in_fez else (2 if fesli and _fes_ok == 2 else 3)), 3.0)
			else:
				hud.bark("SPK_HASAN", "D22O_H_SAFE", 2.0)
		return
	_volley -= delta
	if _volley <= 0.0:
		_warn = 0.0
		# Uyarı öteki sözleri keser (süren bir sözün arkasında bekleyip geç kalıyor ya da hiç söylenmiyordu) ve açıktaki
		# oyuncuya en yakın siper işaretlenir; yaylım geçince hedef geri kurulur
		hud.bark("SPK_HASAN", "D22O_H_VOLLEY", _warn_time, true)
		if not _covered():
			var best: Vector3 = TOWER + Vector3(0, 0, 2.0)
			for c: Vector3 in COVERS:
				if player.global_position.distance_to(c) < player.global_position.distance_to(best):
					best = c
			hud.set_objective(tr("UI_OBJ22O_COVER"), best + Vector3(0, 1.4, 0))


## Hasan'la konuşmadan önce yanına yürünür (7-11 m öteden konuşuyordu; sahneleme raporu SAYDIST). Tolga kulenin
## üst katındaysa (Hasan yerde) yürünmez: merdiveni fizikle inemez, söz yukarıdan aşağı seslenme olarak kalır.
func _to_hasan() -> void:
	if not is_instance_valid(hasan) or absf(player.global_position.y - hasan.global_position.y) > 0.8:
		return
	await Stage.walk_player(player, hasan.global_position, 2.0, hasan.global_position + Vector3(0, 1.5, 0), 4.0)


func _dawn() -> void:
	player.frozen = true
	player.zone_focus = ""
	hud.set_prompt("")
	for p in carpenters:
		p.set_activity("")
	# "Bitti. Bak": Hasan kulenin yan önüne gelir, kule onun ardında görünür (çadırlara bakarak dinleniyordu)
	Stage.approach(hasan, TOWER + Vector3(4.7, 0, -1.4), 0.0, 3.0)
	await Stage.walk_player(player, TOWER + Vector3(8.3, 0, -2.8), 0.0, TOWER + Vector3(3.2, 2.4, -0.8), 5.0)
	await Stage.oyuncu_don(player, TOWER + Vector3(3.2, 2.4, -0.8), 0.6, 1.5)
	Stage.face(hasan, player.global_position)
	hasan.emote("point")
	await hud.say("SPK_HASAN", "D22O_H_DONE")
	await hud.fade_to(1.0, 0.8)
	await hud.card([[tr("UI_CH22O_DAWN"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	sur_er.sus()                 # şafak: iki taraf da soluklanır
	for c in _crew:              # deri ustaları işini bitirdi (gece kule boşalır; yangında yalnız marangozlar): karartmada çekilirler
		c.visible = false
	walls.make_dawn(2.0)          # 35 sn'lik ağarma sonraki gece sahnesine kadar sürüyordu: şafak 2 sn'de oturur
	walls.moon.shadow_opacity = 1.0
	_show_levels(4)
	for ch in chains:            # hendek doldu: zincir dağıldı
		ch.visible = false
		ch.process_mode = Node.PROCESS_MODE_DISABLED
	if sur.eski_mi:
		_fill.position.y = -1.4
		_fill.scale.y = 3.2
	else:
		_dolgu_uzak(1.0)
	player.global_position = TOWER + Vector3(7.0, 0.05, 14.0)
	player.face(TOWER + Vector3(0, 7.0, 0))
	await hud.fade_to(0.0, 0.8)
	hud.say_chain([["SPK_TOLGA", "D22O_T_DAWN"]])      # kuleye bakarken, serbest
	var target := Node3D.new()
	tower.add_child(target)
	target.position = Vector3(0, 7.0, 0)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ22O_PHOTO"), target.global_position)
	cam = TespitCam.new(player, hud, target, "siege22o")
	hud.add_child(cam)
	cam.max_dist = 60.0
	cam.cone_deg = 12.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # kare çekilene dek beklenir
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	hud.set_objective("")
	await _kuleye()
	await _tower_gun()


## Kuleye oyuncu kendisi gider: Hasan yürürken anlatır, merdivenin dibinde E ile tırmanılır (karartıp tepeye ışınlanıyordu).
## Merdivene tutunup kendi çıkan da kabul edilir.
var _tirman := false

func _kuleye() -> void:
	phase = "tirman"
	_tirman = GameState.autotest
	if GameState.autotest:
		player.frozen = true
		await _to_hasan()
		player.frozen = false
	hud.say_chain([["SPK_HASAN", "D22O_H_WALL"], ["SPK_HASAN", "D22O_H_GUN"]])
	if GameState.autotest:
		await hud.soz_bitsin()
	hud.set_objective(tr("UI_OBJ22O_CLIMB"), TOWER + Vector3(0, 1.5, 3.0))
	while not _tirman and player.global_position.y < TOWER.y + 3.6:
		await get_tree().process_frame
	hud.set_objective("")
	hud.set_prompt("")
	player.frozen = true
	phase = "dawn"
	if not GameState.autotest:
		Audio.sfx("wood_creak", -8.0, 1.1)


## Kulenin tepesinde Tolga yalnız değil: bir yeniçeri okçusu solunda sura atar. Tolga tüfekle boş durursa önce o seslenir, sonra
## surdan gelen ok onu düşürür (WallCrowd.katilim; en yakın vurulabilir dost 25 m'de, arkadaydı: boş durmanın sonucu görülmüyordu)
func _kule_okcusu() -> Person:
	var ar := Person.new({"coat": Color("3a6b3a"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "beard": false, "skin": Color("d9a07a"), "n": 52})
	ar.set_meta("gderi_tip", "osm_asker")
	ar.set_meta("no_talk", true)
	ar.position = TOWER + Vector3(-1.45, 13.5, -2.05)      # sağ ön direk ve sancak onu örtüyordu: sol ön açık
	ar.rotation.y = PI
	add_child(ar)
	ar.equip("bow")
	DostTepki.tak(ar, player, {"izle": false, "vurulabilir": true})
	var al := preload("res://scripts/npc/archer_loop.gd").new()
	al.reach = Vector2(22.0, 30.0)
	if not sur.eski_mi:
		var yuz := ar.position.z - sur.dis_sur_z1()
		al.reach = Vector2(yuz - 0.05, yuz + 0.05)
		al.inis = Vector2(sur.teras_y() + 3.0, sur.dis_yol_y() + 1.0)
	al.yan = 3.0
	ar.add_child(al)
	return ar


## Kule bunun için kuruldu: tepesinden surun yürüyüş yoluna bakılır. Tolga en üst kattan mazgaldakilere ateş eder;
## susturulamayanlar gece kulenin dibine çıkışa katılır (çıkış düellosu +1).
func _tower_gun() -> void:
	await hud.fade_to(1.0, 0.4)
	var top := TOWER + Vector3(0, 13.55, -1.2)
	var rails: Array = []
	# En üst katın korkuluğu yok: atış sırasında görünmez kenar (13 m'den düşülmesin)
	for r: Array in [[Vector3(4.8, 1.2, 0.1), Vector3(0, 14.2, -2.45)], [Vector3(4.8, 1.2, 0.1), Vector3(0, 14.2, 2.45)],
			[Vector3(0.1, 1.2, 4.8), Vector3(-2.45, 14.2, 0)], [Vector3(0.1, 1.2, 4.8), Vector3(2.45, 14.2, 0)]]:
		var w := Props.solid(tower, r[0], r[1], Color.WHITE)
		w.get_child(0).visible = false
		rails.append(w)
	player.global_position = top + Vector3(0, 0, 1.0)      # yanındaki okçu kadrajda kalsın
	var yoldas_okcu := _kule_okcusu()
	sur_er.bosalt(-13.5, 13.5)       # atış hedefleri bu mazgallara dizilir
	var y := LandWalls.OUTER_H if sur.eski_mi else sur.dis_yol_y()
	player.face(Vector3(TOWER.x, y + 1.2, (LandWalls.OUTER_Z0 if sur.eski_mi else sur.dis_sur_z0()) + 1.2))
	var peek: Array = []
	# Gediğin iki yanındaki sağlam sur (eskiden ikisi gediğin boşluğunda, havada duruyordu)
	var xs := [-11.5, -8.5, 8.2, 11.2]
	for i in 4:
		peek.append({"coat": [Color("7a2a24"), Color("8a8e96"), Color("5a6a7a"), Color("6a5a3a")][i], "hat": "helm",
			"pos": Vector3(LandWalls.walk_x(xs[i]), y, LandWalls.OUTER_Z1 - 0.75) if sur.eski_mi
				else Vector3(sur.mazgal_x(xs[i]), y, sur.dis_yol_on_z()), "face": top, "phase": i * 0.9})
	var atis := {"peek": peek, "limit": 28.0, "targets": sur_er.hedefler() if sur_er != null else [], "yakin": 0.5,
		"crowd_box": _sur_kutusu(), "objective": tr("UI_OBJ20O_GUN") % 4, "karsi_hasar": 1.8,
		"look": Vector3(TOWER.x, y + 1.2, LandWalls.OUTER_Z1 if sur.eski_mi else sur.dis_sur_z1()),
		"son_soz": func(isabet: int) -> void: await hud.say_chain([["SPK_TOLGA", "D20_T_GUN_GOOD" if isabet >= 2 else "D26O_T_GUN_BAD"]])}      # "bu alet" derken tüfek elde
	atis["hazir"] = await GunRange.hazirla(self, player, atis)      # surdakiler kararmış ekranda kurulur
	await hud.fade_to(0.0, 0.4)
	var res: Dictionary = await GunRange.run(self, hud, player, atis)
	gun_shots = res["shots"]
	gun_hits = res["hits"]
	GameState.bump_stat("osm_tower_gun", gun_hits, true)
	# Atışın gecenin dövüşüne ne kattığı söylenir (kimi vurduğu ve sonucu belli olmuyordu; 20o'daki gibi)
	hud._toast(tr("UI_22O_MAZGAL_SUS") % gun_hits if gun_hits >= 2 else tr("UI_22O_MAZGAL_DOLU"), Color("9fe0a0") if gun_hits >= 2 else Color("ff9a6a"), 5.0)
	if not Stage.fast():      # susan mazgallara tepeden bakar, bildirimi okur; sonra ekran bir kez kararır ve gece kartı gelir
		player.frozen = false
		await get_tree().create_timer(2.6, false).timeout
	player.frozen = true
	await hud.fade_to(1.0, 0.6)
	if is_instance_valid(yoldas_okcu):
		yoldas_okcu.queue_free()
	for w in rails:
		w.queue_free()
	sur_er.bosalt(-13.5, 13.5, false)
	player.global_position = TOWER + Vector3(7.0, 0.05, 14.0)
	# Ekran kararmış kalır: _fire_night kartla sürdürür (yarım saniyelik boş kare gösterip yeniden kararıyordu)


## Ertesi gece: Bizanslıların fıçıları kuleyi tutuşturur. Üst kattaki üç marangoz merdivenden indirilir.
func _sortie_duel() -> void:
	var p := player.global_position
	# Kulenin yan önü: rakipler gedikten çıkıp dolgunun üstünden gelir, kule araya girmez (kulenin ardında 20 sn boşluğa kılıç
	# tutuluyordu). Serbestken uzaklaştıysa çıkış yine kulenin dibine gelir
	var yer := TOWER + (Vector3(1.5, 0.05, 8.0) if sur.eski_mi else FICI_BAKIS)
	if Vector2(p.x - yer.x, p.z - yer.z).length() > (6.0 if sur.eski_mi else 3.5):
		p = yer
	var to := (TOWER if sur.eski_mi else TOWER + Vector3(0, 0, -3.2)) - p
	to.y = 0.0
	to = to.normalized() if to.length() > 0.1 else Vector3(0, 0, -1)
	var side := to.cross(Vector3.UP).normalized()
	var specs := []
	var n := 3 if gun_hits < 2 else 2          # kuleden susturulamayanlar çıkışa katılır
	for k in n:
		specs.append({"pos": p + to * (3.8 + (k / 2) * 1.6) + side * (-1.0 + (k % 2) * 2.0), "blade": "spathion", "shield": k == 1,
			"name": "SPK_DEFENDER", "look": {"coat": [Color("7a2a24"), Color("5a6a7a"), Color("6a5a3a")][k], "pants": Color("3a2a22"),
			"hat": "helm", "mustache": true, "beard": k == 1}})
	hud.bark("SPK_HASAN", "D22O_H_DUEL", 4.4, true)      # haykırış: rakipler koşarken, Hasan'ın sözüyle Tolga'nınkinin arasında
	player.frozen = false
	_hasan_bagirir()
	var opts := {}
	if not sur.eski_mi:
		var from: Array = []
		var via: Array = []
		for yan: float in [-1.0, 1.0]:
			from.append(sur.on_rubble(Vector3(yan * 1.2, 0.0, sur.dis_sur_z0() - 1.2)))
			via.append([_fici_yer(yan * 1.0, sur.dis_sur_z1() + 2.0), _fici_yer(yan * 0.9, sur.hendek_z0() + 1.0), _fici_yer(-1.4 + yan * 0.8, sur.hendek_z1() - 2.0),
				_fici_yer(TOWER.x + 2.4 + yan * 0.5, TOWER.z - 3.0)])
		opts = {"from": from, "via": via}
	var r: Dictionary = await StoryDuel.fight(self, hud, player, specs, "kilij", 0.4, 75.0, opts)
	_duello = false
	_duel_won = r["won"]
	_iticiler_kac()      # "Geri döndüler": dolgunun ucunda bekleyen fıçıcılar gediğe kaçar
	player.sheathe_blade()
	# Yangın sayacı işlerken söylenir (_kurtarma). Tek satır: uzarsa hızlı oyuncuda "Biri indi!" sözü düşüyordu
	hud.say_chain([["SPK_TOLGA", "D22O_T_DUEL" if _duel_won else "D22O_T_LOST"]])
	if GameState.autotest:
		await hud.soz_bitsin()


var _duello := false

## Tolga dövüşürken Hasan elleri önünde bekliyordu: yukarıdaki ustalara seslenir, eliyle iner diye çağırır, Tolga'yı kollar
func _hasan_bagirir() -> void:
	_duello = true
	var k := 0
	while _duello and is_instance_valid(hasan) and is_inside_tree():
		if k % 3 == 2:
			hasan.face_toward(player.global_position)
			hasan.emote("point")
		else:
			hasan.face_toward(TOWER)
			hasan.emote(["wave", "offer2"][k % 3])
			if k % 3 == 0:
				Audio.sfx_at("bagir", hasan, 1.0)
		k += 1
		await get_tree().create_timer(randf_range(2.2, 3.4), false).timeout


func _fire_night() -> void:
	hud.set_fade(1.0)      # _tower_gun ekranı kararttı
	await hud.card([[tr("UI_CH22O_NIGHT2"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	Audio.intensity(2, "walls_night")      # kuleye hücum: marş
	_make_night()
	for i in 3:
		var p := carpenters[i]
		p.set_activity("")
		# üçüncü katın açık kenarında, aşağıdan görünürler; merdivenin başı boş (ortada, sırtları dönük, döşemenin ardında kalıyorlardı)
		p.position = TOWER + [Vector3(1.95, 9.35, 1.7), Vector3(1.9, 9.35, 0.2), Vector3(-1.4, 9.35, 1.95)][i]
		p.rotation.y = [0.7, 1.5, 0.2][i]
		_el_salla(i)
	if sur.eski_mi:
		player.global_position = TOWER + Vector3(1.5, 0.05, 8.0)
		player.face(TOWER + Vector3(0, 4.0, 0))
	else:      # kulenin yan önü: gedikten dolgu boyunca gelen fıçılar da, kulenin dibi de görünür
		player.global_position = TOWER + FICI_BAKIS
		player.face(Vector3(TOWER.x + 1.0, sur.ova_y() + 1.0, TOWER.z - 11.5))
		hasan.global_position = TOWER + Vector3(10.0, 0, -1.9)      # oyuncunun sağında: gediği ve dolguyu kapatmaz
		Stage.face(hasan, Vector3(0, 0, sur.dis_sur_z1()))
	sur_er.pay_ver(0.0)          # fıçıları atanlar surda görünür; oyuncuya atmazlar (yangının süresi zaten sayılıyor)
	sur_er.basla()
	player.frozen = false
	await hud.fade_to(0.0, 0.8)
	if not sur.eski_mi:
		_fici_yolla(0)
		await get_tree().create_timer(3.2, false).timeout
		hasan.emote("point")
		await _fici_yolla(1)
		await get_tree().create_timer(0.4, false).timeout
	# Fıçılar surdan yuvarlanır
	for i in (2 if sur.eski_mi else 0):
		var b := Node3D.new()
		add_child(b)
		Props.cyl(b, 0.32, 0.8, Vector3(0, 0.4, 0), Color("2e2a26"), Vector3(0, 0, 90), 10)
		b.global_position = Vector3(TOWER.x + randf_range(-1.0, 1.0), LandWalls.OUTER_H, LandWalls.OUTER_Z1 + 0.5) if sur.eski_mi \
			else Vector3(TOWER.x + randf_range(-1.0, 1.0), sur.dis_yol_y(), sur.dis_sur_z1() + 0.5)
		var tw := create_tween()
		# yeni sette hendeğin ortası dolgunun üstü (şafakta dolgu tam): eski orta nokta ova kaydırmasıyla
		tw.tween_property(b, "global_position", Vector3(TOWER.x, 0.5, 30.0) + O, 1.0).set_ease(Tween.EASE_IN)
		tw.tween_property(b, "global_position", TOWER + Vector3(randf_range(-0.8, 0.8), 0.4, -2.9), 0.8)
		await tw.finished
		Vfx.explosion(self, b.global_position + Vector3(0, 0.5, 0), 1.3)
		Audio.sfx_at("patlama", b.global_position, 6.0)
		player.shake(0.5)
		b.queue_free()
		_burn(i + 1)
		await get_tree().create_timer(0.4, false).timeout
	# Haber patlamalardan hemen sonra gelir (kule tutuştu, üç usta üstte); sonra kulenin dibinde çıkış düellosu (StoryDuel)
	if GameState.autotest or sur.eski_mi:
		await hud.say_chain([["SPK_HASAN", "D22O_H_FIRE"], ["SPK_TOLGA", "D22O_T_FIRE"]])      # kule yanarken oyuncu kilitli dinlemez
	else:      # Hasan yukarıdaki ustaları gösterir; çıkış bölüğü bu sırada gedikten koşmaya başlar
		Stage.face(hasan, TOWER)
		hasan.emote("point")
		Stage.oyuncu_don(player, TOWER + Vector3(1.0, 6.4, 0), 0.9, 4.0)
		hud.say_chain([["SPK_HASAN", "D22O_H_FIRE"], ["SPK_TOLGA", "D22O_T_FIRE"]])
		await get_tree().create_timer(3.0, false).timeout
	await _sortie_duel()
	await _kurtarma()
	await _cokus()


## Fıçılar gelirken Tolga'nın durduğu yer (kuleye göre): kulenin yan önü
const FICI_BAKIS := Vector3(7.5, 0.05, -0.5)
const FICI_R := 0.34
var _iticiler: Array[Person] = []

## Gedikten kuleye yolun zemini: moloz ve teras setten, hendeğin üstü kulenin dolgusundan
func _fici_yer(x: float, z: float) -> Vector3:
	return Vector3(x, sur.zemin_y(x, z) if z < sur.hendek_z0() - 0.6 else sur.ova_y() + 0.06, z)


## Barut fıçısı: bir savunucu gediğin molozundan aşağı iter, dolgunun başında bırakır; fıçı dolgunun üstünde yuvarlanıp kulenin
## dibinde patlar (surun tepesinden dönmeden, havadan düz çizgiyle iniyordu)
func _fici_yolla(i: int) -> void:
	var yan := -0.7 if i == 0 else 0.8
	var yol: Array = []
	for q: Vector2 in [Vector2(yan, sur.dis_sur_z1() - 0.6), Vector2(yan, sur.dis_sur_z1() + 1.4), Vector2(yan, sur.dis_sur_z1() + 3.4), Vector2(yan, sur.dis_sur_z1() + 5.6), Vector2(yan, sur.hendek_z0() - 0.7),
			Vector2(yan, sur.hendek_z0() + 1.0), Vector2(-1.4 + yan * 0.6, sur.hendek_z1() - 6.0), Vector2(TOWER.x + 0.5 + yan * 0.6, TOWER.z - 2.75)]:
		yol.append(_fici_yer(q.x, q.y))
	var b := Node3D.new()
	add_child(b)
	var don := Node3D.new()
	b.add_child(don)
	var govde := Node3D.new()
	don.add_child(govde)
	govde.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, -0.4, 0))
	if Mutfak.esya(govde, "esya_barut_fici", Vector3.ZERO, Vector3(FICI_R * 2.0, 0.8, FICI_R * 2.0)) == null:
		Props.cyl(govde, FICI_R, 0.8, Vector3(0, 0.4, 0), Color("2e2a26"), Vector3.ZERO, 10)
	Flame.add(b, Vector3(0.46, -0.02, 0), 0.16, 0.32, 0.9)      # yanan fitil: karanlıkta gelen belli olur
	var er := Person.new({"coat": [Color("7a2a24"), Color("5a6a7a")][i], "pants": Color("3a2a22"), "hat": "helm", "mustache": true, "beard": i == 1})
	er.set_meta("no_talk", true)
	er.set_meta("no_rally", true)
	add_child(er)
	er.set_activity("push")
	_iticiler.append(er)
	var boy := 0.0
	for k in yol.size() - 1:
		boy += (yol[k] as Vector3).distance_to(yol[k + 1])
	var birak := boy - 15.0
	var s := 1.0
	var v := 2.6
	var itiyor := true
	while s < boy - 0.02:
		var p := GunRange.along(yol, s)
		var y := GunRange.along(yol, minf(s + 0.4, boy - 0.01)) - p
		b.global_position = p + Vector3(0, FICI_R, 0)
		if Vector2(y.x, y.z).length() > 0.01:
			b.rotation.y = atan2(y.x, y.z)
		if itiyor:
			var e := GunRange.along(yol, maxf(s - 0.8, 0.0))
			er.global_position = e
			er.rotation.y = b.rotation.y
			if s > birak:
				itiyor = false
				er.set_activity("crouch")
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if get_tree().paused:
			continue
		var dt := minf(get_process_delta_time(), 0.1)
		v = move_toward(v, 3.4 if itiyor else 5.6, dt * 3.0)
		s += v * dt
		don.rotation.x += v * dt / FICI_R
	Vfx.explosion(self, b.global_position + Vector3(0, 0.4, 0), 1.3)
	Audio.sfx_at("patlama", b.global_position, 6.0)
	player.shake(0.5)
	b.queue_free()
	_burn(i + 1)


## Çıkış püskürtüldü: fıçıcılar dolgudan gediğe kaçar, molozun ardında gözden çıkar
func _iticiler_kac() -> void:
	for i in _iticiler.size():
		_itici_kac(_iticiler[i], i)


func _itici_kac(er: Person, i: int) -> void:
	if not is_instance_valid(er) or sur.eski_mi:
		return
	await get_tree().create_timer(0.1 + 0.4 * i, false).timeout
	if not is_instance_valid(er):
		return
	er.set_activity("")
	var yer := func(x: float, z: float) -> float: return _fici_yer(x, z).y if z > sur.dis_sur_z1() - 0.5 else sur.on_rubble(Vector3(x, 0, z)).y
	for z: float in [sur.hendek_z0() + 1.0, sur.dis_sur_z1() + 2.0, sur.dis_sur_z0() - 2.0]:
		if is_instance_valid(er):
			await Stage.walk_on_ground(er, Vector3(er.global_position.x * 0.8, 0, z), yer, 4.4)
	if is_instance_valid(er):
		er.queue_free()


## Yukarıda kalan usta sırası gelene dek ordugâha el sallar, bağırır
func _el_salla(i: int) -> void:
	await get_tree().create_timer(0.6 + i * 0.7, false).timeout
	while is_inside_tree() and phase != "after" and saved <= i:
		carpenters[i].emote(["wave", "offer2"][randi() % 2])
		await get_tree().create_timer(randf_range(1.8, 2.8), false).timeout


## Merdivenin dibinde ustaları indirme (süreli)
func _kurtarma() -> void:
	# Düellonun sonucu kurtarmanın üst sınırını baştan belirler: kaybedildiyse üçüncü usta kulede kalır
	_rescue_cap = 3 if _duel_won else 2
	phase = "rescue"
	# İş merdivenin dibinde: ileri basılı gelen oyuncu merdivene tutunup yanan kuleye tırmanıyor, süre boşa akıyordu
	_merdiven.remove_from_group("ladder")
	_fire_t = FIRE_TIME
	player.frozen = false
	hud.set_objective(tr("UI_OBJ22O_RESCUE") % [saved, _rescue_cap], TOWER + Vector3(0, 1.5, 3.0))
	if GameState.autotest:
		_auto_rescue()
	while phase == "rescue" and _fire_t > 0.0 and saved < _rescue_cap:
		await get_tree().process_frame
		if get_tree().paused:
			continue                    # duraklatmada yangın sayacı akmasın
		var dt := get_process_delta_time()
		_fire_t -= dt
		hud.set_chase(tr("UI_CH22O_FIRE") % maxi(0, int(ceil(_fire_t))), 1.0 - _fire_t / FIRE_TIME)
		if int(_fire_t * 2.0) % 9 == 0 and fmod(_fire_t, 0.5) < dt:
			_burn(1)
	hud.set_chase("", 0.0)
	hud.set_prompt("")      # süre bitti: merdiven artık tutulmaz (_kurtarilir)
	_hold = 0.0
	_merdiven_tut(false)
	while _inen > 0:      # son usta yere basmadan karartma gelmez
		await get_tree().process_frame


## Yetişilemeyenlerin inişi ve kulenin çöküşü
func _cokus() -> void:
	phase = "after"
	sur_er.sus()
	hud.set_chase("", 0.0)
	hud.set_prompt("")
	hud.set_objective("")
	player.frozen = true
	# Kulenin çöküşü görünsün: oyuncu kulenin önünde, açık bir yerde, kuleye bakar; Hasan yanında, sağında (yanan kulenin
	# 1 m dibinde kalıyor, oyuncu ona yürüyünce çöküş kadrajdan çıkıyordu). Hepsi karartmada yer değiştirir.
	# Hüseyin (ikizler dostsa, düello kazanıldıysa) yalnız SON ustayı indirir ("Sonuncusu bende"); daha çok kaldıysa iş Hasan'ın.
	var hu_tasir := _duel_won and huseyin != null and saved == 2
	var ha_tasir := _duel_won and saved < 3 and not hu_tasir
	if ha_tasir and saved < 2:
		await _kendileri_iner()
	await hud.fade_to(1.0, 0.3)
	player.global_position = TOWER + Vector3(3.0, 0.05, 10.0)
	player.face(TOWER + Vector3(0, 5.0, 0))
	hasan.global_position = TOWER + Vector3(4.05, 0, 7.0)      # konuşurken kadrajın içinde (8.0'da haritanın altında kalıyordu)
	Stage.face(hasan, player.global_position)
	if hu_tasir:
		huseyin.global_position = TOWER + Vector3(-1.6, 0, 3.2)      # tekerin ve döşemenin dışında
	elif ha_tasir:
		hasan.global_position = TOWER + Vector3(1.5, 0, 3.9)      # merdivenin sağ sırığının dışında
	elif not _duel_won:
		_yukarida_kalanlar()
	await hud.fade_to(0.0, 0.4)
	if hu_tasir:
		await _carry_down(huseyin, carpenters[saved], TOWER + Vector3(-1.6, 0, 4.6), TOWER + Vector3(-2.4, 0, 5.2))     # omzunda
		saved += 1
		_huseyin_saved = true
		GameState.flags["huseyin_carried"] = true     # finalde İnsanların Akıbeti'nde ikizlerin bir adımı
		Audio.sfx("crowd_gasp", -6.0, 1.1)
		player.face(huseyin.global_position + Vector3(0, 1.5, 0))
		await hud.say("SPK_HUSEYIN", "D22O_HU_CARRY")
	if not _duel_won:
		# Üçüncü usta yukarıda kaldı (merdiven yanıyor): Hasan çekilmeyi ister, kimseyi indirmez; adam kule giderken kendisi atlar
		await hud.say("SPK_HASAN", "D22O_H_LOST_STAY")
	elif saved < 3:
		# Hasan kalan son adamı sırtında indirir
		Audio.sfx("crowd_gasp", -4.0, 0.9)
		# Son usta Hasan'ın sırtında: kuleden yürüyerek indirir, yere bırakır (karartmada yanına ışınlanıyordu)
		await _carry_down(hasan, carpenters[2], TOWER + Vector3(0.4, 0, 5.4), TOWER + Vector3(-0.6, 0, 5.9))
		await hud.say("SPK_HASAN", "D22O_H_CARRY")
	else:
		await hud.say("SPK_HASAN", "D22O_H_ALL")
	# Kule çöker, oyuncu ona bakar. Yukarıda kalan (düello kaybı) o anda birinci kattan kendisi atlar, kurtulur
	player.face(TOWER + Vector3(0, 5.0, 0))
	if not _duel_won:
		Audio.sfx("wood_creak", -2.0, 0.7)
		for i in range(saved, carpenters.size()):
			_atla(carpenters[i], i - saved)
		await get_tree().create_timer(0.1 if Stage.fast() else 0.55, false).timeout
	Audio.sfx_at("tahta_kir", TOWER, -5.5, 0.82)
	Vfx.dust(self, TOWER + Vector3(0, 2.0, 0), 2.0)
	var tw2 := create_tween()
	# Önce sura doğru yatar, sonra bütün boyuyla dolgunun üstüne devrilir (18 derecede durup yanan bir kule kalıyordu)
	_kuleye_baksin()
	tw2.tween_method(_kule_yatir, 0.0, -14.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw2.tween_callback(Audio.sfx.bind("wood_creak", 0.0, 0.55))
	tw2.tween_method(_kule_yatir, -14.0, -84.0, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw2.finished
	Audio.sfx_at("cokme", TOWER + Vector3(0, 0.8, -8.0), 0.0, 0.90, 14.0, 200.0)
	Audio.sfx_at("tahta_kir", TOWER + Vector3(0, 0.8, -8.0), 0.0, 0.81, 14.0, 200.0)
	player.shake(0.9)
	for i in 4:
		Vfx.dust(self, TOWER + Vector3(randf_range(-1.6, 1.6), 0.8, -3.0 - i * 3.6), 1.6)
	player.frozen = false            # yıkıntının başında dolaşırken dinler
	await hud.say_chain([["SPK_TOLGA", "D22O_T_END"], ["SPK_NIHAT", "D22O_N_END"]])
	player.frozen = true
	GameState.flags["hasan_carried"] = _duel_won and saved < 3      # düello kaybedilince Hasan kimseyi indirmez (26o)
	_outcome = "22O.1" if saved >= 3 else "22O.2"
	Siege.record(22, _photo, _kayip_yazi("SIEGE_NOTE_22O_%s" % _outcome.split(".")[1]))


## Kule giderken Hasan ve ustalar dönüp ona bakar, irkilir (sırtları dönük, yana bakıyorlardı); kulenin dibi önlerinde açık kalır
func _kuleye_baksin() -> void:
	var hepsi: Array = [hasan, huseyin] + carpenters
	for k in hepsi.size():
		var p = hepsi[k]
		if not is_instance_valid(p) or (p as Node3D).global_position.y > TOWER.y + 1.0:
			continue
		(p as Person).look_target = null
		(p as Person).set_activity("")
		Stage.face(p, TOWER + Vector3(0, 0, -3.0))
		(p as Person).emote(["facepalm", "point", "clutch", "offer2", "point"][k % 5])


## Kule ön tekerlerinin üstünde (yerel z -2,4) sura doğru yatar; alevler dik kalır
func _kule_yatir(derece: float) -> void:
	var b := Basis(Vector3.RIGHT, deg_to_rad(derece))
	var on := Vector3(0, 0, -2.4)
	tower.transform = Transform3D(b, TOWER + on - b * on)
	for f in _fire:
		if is_instance_valid(f):
			f.rotation.x = -deg_to_rad(derece)
			if derece < -60.0:      # arka merdivenin alevi yatan kulenin 1 m üstünde, havada kalıyordu
				f.position.z = minf(f.position.z, 1.9)


## Merdiveni tutan olmadı: son usta dumanda kalır (onu Hasan indirir), öbürleri art arda kendileri kayar. Oyuncu yanan merdivenden
## indiklerini görür (karartmada yerde beliriyorlardı)
func _kendileri_iner() -> void:
	Stage.oyuncu_don(player, TOWER + Vector3(0, 4.6, 2.6), 0.6, 1.5)
	Audio.sfx("crowd_gasp", -6.0, 1.0)
	for i in range(saved, 2):
		_usta_iner(carpenters[i], i)
		if not Stage.fast():
			await get_tree().create_timer(1.5, false).timeout
	while _inen > 0:
		await get_tree().process_frame
	if not Stage.fast():
		await get_tree().create_timer(1.0, false).timeout      # merdivenden açılırlar


## Düello kaybedildi: yukarıda kalanlar birinci katın arka kenarına inmiş, merdiven yandığı için daha aşağı inemiyor
func _yukarida_kalanlar() -> void:
	for i in range(saved, carpenters.size()):
		var p := carpenters[i]
		p.global_position = TOWER + Vector3([1.15, -1.15, 1.75][i - saved], 5.15, 2.05)
		p.rotation = Vector3.ZERO      # yüzü ordugâha
	for a: Vector3 in [Vector3(-0.1, 1.1, 3.25), Vector3(0.12, 3.0, 3.05)]:
		_fire.append(Flame.blaze(tower, 0.4, 1.5, a))


## Kule giderken kendini aşağı atan usta: kısa bir yay, dizlerinin üstüne iner, sonra doğrulur
func _atla(p: Person, k: int) -> void:
	var a := p.global_position
	var b := Vector3(TOWER.x + (a.x - TOWER.x) * 1.25, TOWER.y, TOWER.z + 5.0 + k * 0.5)
	if Stage.fast():
		p.global_position = b
		return
	await get_tree().create_timer(0.05 + k * 0.4, false).timeout
	Audio.sfx("crowd_gasp", -6.0, 1.05)
	p.set_meta("no_audit", true)          # havada: kasıtlı
	p.set_meta("airborne", true)
	p.set_activity("fall")
	var tw := create_tween()
	tw.tween_method(func(u: float) -> void:
		p.global_position = a.lerp(b, u) + Vector3(0, 5.9 * u * (1.0 - u), 0)
		_adimsiz(p), 0.0, 1.0, 1.1)
	await tw.finished
	p.remove_meta("no_audit")
	p.remove_meta("airborne")
	p.set_activity("crouch")
	Audio.sfx("inis", -6.5, 1.04)
	Vfx.dust(self, b, 0.6)
	player.shake(0.12)
	await get_tree().create_timer(1.6, false).timeout
	p.set_activity("")


func _auto_rescue() -> void:
	player.global_position = TOWER + Vector3(0.5, 0.05, 5.4)      # merdivenin önünde: içinde duruyordu, filmde inen ustalar görünmüyordu
	player.face(TOWER + Vector3(0, 3.2, 3.0))
	var late := GameState.autotest_variant in ["late", "twins_late"]
	while phase == "rescue" and saved < _rescue_cap:
		await get_tree().create_timer(0.4, false).timeout
		if late and saved == 2:
			_fire_t = 0.0
			return
		_rescue_done()


## Omuzda taşınan adam: kalçası taşıyanın omzunda; gövdesi arkaya, bacakları öne sarkar. Kalçanın boyu, taşıyana göre yeri,
## gövdenin eğimi (rad) ve sarkan uzuvların pozu (Rig.poz_ek).
var _omuz_kalca := 0.87
var _omuz_yer := Vector3(0.22, 1.51, 0.09)
var _omuz_egim := 2.2
var _omuz_poz := [0.0, -1.75, -1.65, 0.0, 0.1, -2.3, -2.2, -0.15, -0.2, 0.05]

## Adamı kalçası "kalca" noktasında olacak biçimde koyar (y0: yüzünün yönü, egim: öne eğimi)
func _kalcadan(man: Node3D, kalca: Vector3, y0: float, egim: float) -> void:
	man.rotation = Vector3(egim, y0, 0)
	man.global_position = kalca - man.global_basis.y.normalized() * _omuz_kalca


## Taşınan ya da atlayan kişi yürümüyor: yer değişimi Rig'e adım gibi gelmesin (havada bacak sallıyordu)
func _adimsiz(p: Person) -> void:
	if p.rig:
		p.rig._last_pos = p.position


## Omzunda taşıma: taşıyan dumanın içinden yürür, adam sağ omzundan sarkar; varınca önüne, ayaklarının üstüne bırakır.
func _carry_down(carrier: Person, man: Person, to: Vector3, drop: Vector3) -> void:
	if not is_instance_valid(carrier) or not is_instance_valid(man):
		return
	if Stage.fast():
		Stage.face(carrier, to)
		carrier.global_position = to
		man.rotation = Vector3.ZERO
		man.global_position = drop
		return
	for im: String in ["no_audit", "airborne", "carried"]:      # omuzda, havada: kasıtlı
		man.set_meta(im, true)
	man.set_activity("dead")
	man.rig.poz_ek = _omuz_poz
	carrier.set_activity("carry")
	Stage.face(carrier, to)
	var tw := create_tween()
	tw.tween_property(carrier, "global_position", to, maxf(0.6, carrier.global_position.distance_to(to) / 1.2))
	while tw.is_running():
		_kalcadan(man, carrier.global_transform * _omuz_yer, carrier.rotation.y + PI, _omuz_egim)
		_adimsiz(man)
		await get_tree().process_frame
		if not is_instance_valid(man) or not is_instance_valid(carrier):
			return
	# Yere bırakır: adam omuzdan öne kayar, doğrularak ayaklarının üstüne iner; sonra yüzünü döner
	var a := carrier.global_transform * _omuz_yer
	var y0 := carrier.rotation.y + PI
	var t2 := create_tween()
	t2.tween_method(func(u: float) -> void:
		man.rig.poz_ek = _omuz_poz.map(func(v: float) -> float: return v * (1.0 - u))
		_kalcadan(man, a.lerp(drop + Vector3(0, _omuz_kalca, 0), u), y0, _omuz_egim * (1.0 - u))
		_adimsiz(man), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	await t2.finished
	carrier.set_activity("")
	man.set_activity("")
	man.rig.poz_ek = []
	for im: String in ["no_audit", "airborne", "carried"]:
		man.remove_meta(im)
	create_tween().tween_property(man, "rotation:y", roundf(y0 / TAU) * TAU, 0.5).set_trans(Tween.TRANS_SINE)


func _rescue_done() -> void:
	if saved >= _rescue_cap:
		return
	var p := carpenters[saved]
	_usta_iner(p, saved)
	saved += 1
	if saved < _rescue_cap:
		_kurtar_soz(saved)
	hud.set_objective(tr("UI_OBJ22O_RESCUE") % [saved, _rescue_cap], TOWER + Vector3(0, 1.5, 3.0))


var _inen := 0

## Arka yüzdeki merdivenden kayarak iner (ortak ClimbAnim: elleri iki dikmede, ayakları dikmelere yaslı; basamaklar karnından geçiyor,
## elleri havada sallanıyordu), sonra kuleden uzaklaşır
func _usta_iner(p: Person, k: int) -> void:
	_inen += 1
	p.set_activity("")
	var ust := TOWER + Vector3(0, 9.35, 2.6)
	Stage.face(p, ust)
	var tw := create_tween()
	tw.tween_property(p, "global_position", ust, 0.35)
	await tw.finished
	p.set_meta("no_audit", true)
	p.set_meta("airborne", true)
	if Stage.fast():
		p.global_position = TOWER + Vector3(0, 0, 3.8)
		await get_tree().process_frame
	else:
		var ca: Node = TIRMAN.attach(p, _merdiven, _merdiven.height, "22o")
		ca.sliding = true
		ca.blend_from(ust, 0.35)
		var en: float = ca.max_step()
		var t2 := create_tween()
		t2.tween_method(func(k: float) -> void:
			var n := floorf(k * en)      # ClimbAnim basamak basamak yumuşatır; kayarken hız düz kalsın diye tersi verilir
			ca.follow_frac((n + 0.5 - sin(asin(1.0 - 2.0 * (k * en - n)) / 3.0)) / en, true), 1.0, 0.0, 2.3)
		await t2.finished
		ca.release(true, "")
	p.remove_meta("no_audit")
	p.remove_meta("airborne")
	p.set_activity("")
	_inen -= 1
	var son := TOWER + Vector3(2.4 + k * 1.1, 0, 6.0 + (k % 2) * 0.9)
	var acik := TOWER + Vector3(-0.3 * _tut_yan, 0, 4.7)      # merdiveni tutanın içinden geçmez, öbür yanından açılır
	Stage.face(p, acik)
	var t3 := create_tween()
	t3.tween_property(p, "global_position", acik, 0.4)
	t3.tween_callback(Stage.face.bind(p, son))
	t3.tween_property(p, "global_position", son, 0.8)
	await t3.finished
	Stage.face(p, TOWER)      # kurtulan yanan kuleye, arkadaşına bakar


## Hızlı çalışan oyuncuda söz işin gerisinde kalmasın: sırası gelene dek bir usta daha indiyse düşer
## İkinci söz birincinin sonunu ("Merdiven sıcak...") beklemez: E'yi bırakmayan oyuncuda 6 sn'lik söz ikincisini hep düşürüyordu
func _kurtar_soz(n: int) -> void:
	var t := 0.0
	while is_inside_tree() and saved == n and phase == "rescue" and (hud.line_open or hud.chain_busy() \
			or (hud._bark_busy and hud._voice.playing and (n == 1 or t < 0.7))):
		await get_tree().process_frame
		t += get_process_delta_time()
	if saved == n and phase == "rescue":
		hud.bark("SPK_TOLGA", "D22O_T_RESCUE_%d" % n, 2.0, n > 1)


var _tutuyor := false

## Merdiveni tutan Tolga'nın yeri (kule yereli: x yanına göre işaretli, z) ve iki yumruğun dikme boyunca yeri (m: alttaki, üstteki).
## Dikmenin dışında durur: inen usta önünden geçer. Uzaktan E'ye basınca eller merdivenin yarım metre önünde boşluğu tutuyordu
const MER_YER := Vector2(0.78, 3.6)
const MER_EL := Vector2(1.475, 1.635)      # iki basamağın arasında: basamağın taşan ucu yumruğun içinden geçmez
const MER_BAK := Vector2(-0.25, 3.28)      # tutarken döndüğü yer: dikme ekranın sağında kalır, inen usta solunda görünür
const MER_EGIM := [-0.22, -0.78]           # başını bu kadar eğince (rad) eller bir basamak aşağıdan tutar
var _tut_kat := 0
var _tut_yan := 1.0
var _tut_t := 0.0
var _tut_kavradi := false

## E basılıyken Tolga merdivenin yanına sokulur, yakın dikmeyi iki eliyle sarar; bırakınca ya da yürüyüp uzaklaşınca eller iner
func _merdiven_tut(on: bool, delta := 0.0) -> void:
	if not on:
		if _tutuyor:
			_tutuyor = false
			player.move_mode = "walk"
			player.release_both()
		return
	if not _tutuyor:
		_tutuyor = true
		_tut_kavradi = false
		_tut_t = 0.0
		_tut_kat = 0
		_tut_yan = 1.0 if tower.to_local(player.global_position).x >= 0.0 else -1.0
	_tut_t += delta
	var fark := tower.to_global(Vector3(MER_YER.x * _tut_yan, 0, MER_YER.y)) - player.global_position
	fark.y = 0.0
	var kendi := Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.2
	var sokul := fark.length() > 0.06 and _tut_t < 1.3 and not kendi
	player.move_mode = "script" if sokul else "walk"
	player.script_velocity = fark.normalized() * minf(Player.WALK, fark.length() * 9.0)
	if _tut_t < 0.6:      # sokulurken yüzü merdivene döner; sonra başını istediği yana çevirir
		var m := tower.to_global(Vector3(MER_BAK.x * _tut_yan, 0, MER_BAK.y)) - player.global_position
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-m.x, -m.z), 1.0 - exp(-7.0 * delta))
	var c := player.camera
	var dikme := _merdiven.global_basis.x.normalized() * (Ladder.WIDTH * 0.5 * _tut_yan)
	if _tut_kat < MER_EGIM.size() and c.rotation.x < float(MER_EGIM[_tut_kat]):
		_tut_kat += 1
	elif _tut_kat > 0 and c.rotation.x > float(MER_EGIM[_tut_kat - 1]) + 0.1:
		_tut_kat -= 1
	var alt := c.to_local(_merdiven.point_at(MER_EL.x - _tut_kat * _merdiven.aralik) + dikme)
	var ust := c.to_local(_merdiven.point_at(MER_EL.y - _tut_kat * _merdiven.aralik) + dikme)
	var yeter := true
	for q: Vector3 in [alt, ust]:
		if q.y < -0.47 or q.y > 0.15 or q.z < -0.8 or q.z > -0.28 or absf(q.x) > 0.48:
			yeter = false
	if yeter:
		_tut_kavradi = true
		var ek := c.global_basis.inverse() * _merdiven.up_dir()
		if _tut_yan > 0.0:
			player.iki_tut(alt, ek, ust, ek, Ladder.DIKME_R)
		else:
			player.iki_tut(ust, ek, alt, ek, Ladder.DIKME_R)
	elif _tut_kavradi:      # başını çevirdi ya da uzaklaştı: eller görüşün altında, boşluğu tutmaz
		player.hold_both(Vector3(-0.2, -0.42, -0.3), Vector3(0.2, -0.42, -0.3))


## Merdiveni tutarken başını yukarı ya da yana çeviren oyuncunun işi kesilmez: elleri merdivende
func _merdivende() -> bool:
	if player.focus_id == "ladder":
		return true
	var l := tower.to_local(player.global_position)
	return _tutuyor and _tut_kavradi and Vector2(l.x - MER_YER.x * _tut_yan, l.z - MER_YER.y).length() < 0.4


func _process(delta: float) -> void:
	_t += delta
	for i in _fire.size():
		_fire[i].scale.y = 1.0 + sin(_t * 9.0 + i) * 0.25
	if _fire_light and _fire_light.light_energy > 0.0:
		_fire_light.light_energy = maxf(1.0, _fire_light.light_energy + sin(_t * 17.0) * 0.4)
	if phase in ["build", "built", "rescue", "dawn", "tirman"] and not player.frozen and not _hendekte and player.global_position.y < O.y - 2.0:
		_hendekten_al()
	var e_down := Input.is_action_pressed("interact") or _auto_e
	if phase == "build":
		if not player.frozen and not player.is_down and not GameState.autotest:
			_bos_bak(delta)
		_volley_tick(delta)
		_zone_tick()
		_crew_relocate()
		# Gerili deri: E basılıyken çakılır / çekilir; bırakınca ilerleme kalır (ustalar tutmaya devam eder)
		if _hide_set:
			_pulling = hides > 0 and player.focus_id == "hides" and e_down
			if player.focus_id == "hides" and e_down:
				_hide_tick(delta)
			else:
				_hammer_show(false)
				_deri_cubuk_kapat()
			if _hide_set:
				_update_ropes()
	# E basılı iş (yangın): üst kattaki adamı indirmek
	var tutar := _kurtarilir() and e_down and _merdivende()
	_merdiven_tut(tutar and not GameState.autotest, delta)
	if tutar:
		_hold += delta
		hud.set_chase(tr("UI_CH22O_HELP"), _hold / RESCUE_TIME, false, false)
		if _hold >= RESCUE_TIME:      # çubuk kapatılmaz: yangın sayacı aynı kutuda sürer (kapanıp açılınca gerilim müziği baştan başlıyordu)
			_hold = 0.0
			_rescue_done()
	elif _hold > 0.0:
		_hold = 0.0


## Son usta inerken bölüm beklediği için süre dolduktan sonra da usta indirilebiliyordu
func _kurtarilir() -> bool:
	return phase == "rescue" and _fire_t > 0.0 and saved < _rescue_cap


var _hendekte := false

## Bir yolunu bulup hendeğe inen oyuncu (dipten çıkış yok) kısa kararmayla Hasan'ın yanına alınır
func _hendekten_al() -> void:
	_hendekte = true
	var evre := phase
	player.frozen = true
	await hud.fade_to(1.0, 0.35)
	if phase == evre:
		player.velocity = Vector3.ZERO
		player.global_position = TOWER + Vector3(4.0, 0.05, 6.0)
		player.face(hasan.global_position + Vector3(0, 1.5, 0))
		await hud.fade_to(0.0, 0.4)
		if phase == evre:
			player.frozen = false
	_hendekte = false


func _on_focus(id: String) -> void:
	var k := ""
	match id:
		"pile":
			if phase == "build" and carrying == "" and baskets < 3:
				k = "UI_PROMPT22O_BASKET"
		"drop":
			if carrying == "basket":
				k = "UI_PROMPT22O_DROP"
		"hidepile":
			if phase == "build" and carrying == "" and baskets >= 3 and hides < 3 and not _hide_set:
				k = "UI_PROMPT22O_TAKEHIDE"
		"water":
			if phase == "build" and carrying == "" and baskets >= 3 and hides >= 3 and not wet:
				k = "UI_PROMPT22O_WATER"
		"hides":
			if carrying == "bucket":
				k = "UI_PROMPT22O_WET"
			elif carrying == "hide":
				k = "UI_PROMPT22O_GIVEHIDE"
			elif _hide_set:
				k = "UI_PROMPT22O_HIDE" if hides == 0 else "UI_PROMPT22O_HAUL"
		"ladder":
			if _kurtarilir():
				k = "UI_PROMPT22O_HELP"
			elif phase == "tirman":
				k = "UI_PROMPT22O_CLIMB"
	hud.set_prompt(tr(k) if k != "" else "")


func _sepet_dokuldu(yer := Vector3.INF) -> void:
	baskets += 1
	if sur.eski_mi:
		_fill.position.y = -3.0 + baskets * 0.5
		_fill.scale.y = 1.0 + baskets * 0.6
	else:
		_dolgu_uzak(baskets * DOLGU_SEPET)
	_tip_earth(yer)
	Audio.sfx("moloz", -11.5, 0.93)
	hud.bark("SPK_HASAN", "D22O_H_BASKET_%d" % baskets, 2.5)
	if baskets >= 3:
		_show_levels(2)      # ilk derinin üst kenarını tutacak usta birinci katta durur
	_update_objective()
	_refresh_prompt()
	_check_done()


var _bos_t := 0.0
var _bos_iz: Array = []
var _bos_n := 0

## Kule işinde boş duran oyuncu: önce Hasan el edip bağırır, sonra ırgatlar sepeti onsuz döker; iş deriye kaldıysa surdakiler
## açıkta dikilene yaylım atar. Elindeki, dökülen, çakılan değişince baştan sayılır.
func _bos_bak(delta: float) -> void:
	if hud.chain_busy() or hud.line_open or Trespass.SurNobeti.mesgul(self):      # Hasan işi anlatırken dinleyen, surda dövüşen boş durmuyor
		_bos_t = 0.0
		return
	var iz := [carrying, baskets, hides, wet, snappedf(_hide_p, 0.1)]
	if iz != _bos_iz:
		_bos_iz = iz
		_bos_t = 0.0
		_bos_n = 0
		return
	_bos_t += delta * (0.5 if player.velocity.length() > 1.0 else 1.0)
	if _bos_t < 20.0:
		return
	_bos_t = 0.0
	_bos_n += 1
	if _bos_n == 1:
		hasan.face_toward(player.global_position)
		hasan.emote("wave")
		Audio.sfx_at("bagir", hasan, 3.0)
	elif baskets < 3 and carrying == "":
		_sepet_dokuldu(DROP + Vector3(1.6, 0.9, 0))
	else:
		sur_er.yaylim(player.global_position, 6, 4.0, 1.2)


func _on_interact(id: String) -> void:
	if phase == "tirman" and id == "ladder":
		_tirman = true
	if phase != "build":
		return
	match id:
		"pile":
			if carrying == "" and baskets < 3:
				_take("basket")
				_refresh_prompt()
		"drop":
			if carrying == "basket":
				_drop_carry()
				_sepet_dokuldu()
		"hidepile":
			if carrying == "" and baskets >= 3 and hides < 3 and not _hide_set:
				_take("hide")
				_refresh_prompt()
		"water":
			if carrying == "" and baskets >= 3 and hides >= 3 and not wet:
				_take("bucket")
				_refresh_prompt()
		"hides":
			if carrying == "bucket":
				_wet()
			elif carrying == "hide":
				_give_hide()


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(22, _outcome)
	await Siege.show_page(hud, 22)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(22)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


## Düello kaybında son adamı Hasan taşımadı, kendisi atladı: "Hasan sırtında indirdi" diyen yazının ayrı sürümü (…_ATLADI) varsa o
func _kayip_yazi(anahtar: String) -> String:
	return anahtar + "_ATLADI" if not _duel_won and GameState._has_text(anahtar + "_ATLADI") else anahtar


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW22O_TITLE")
	c.nodes = [
		{"id": "build", "key": "FLOW22O_BUILD", "pos": Vector2(0.5, 0.12)},
		{"id": "fire", "key": "FLOW22O_FIRE", "pos": Vector2(0.5, 0.3)},
		{"id": "22O.1", "key": "FLOW_22O_1", "pos": Vector2(0.3, 0.52), "outcome": true},
		{"id": "22O.2", "key": _kayip_yazi("FLOW_22O_2"), "pos": Vector2(0.7, 0.52), "outcome": true},
	]
	c.edges = [["build", "fire"], ["fire", "22O.1"], ["fire", "22O.2"]]
	for k in ["build", "fire", _outcome]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH22O_STATS") % [saved, _fes_ok, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	c.footer_lines.insert(0, Grade.finish("22o"))
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


## Kaza rotasından dönüş (siege_captive_21): bölük, Rumların elinden dönen kâtibi konuşur
var _captive_back := false
var chains: Array[EarthChain] = []


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "22O.1", "late": "22O.2", "lose": "22O.2", "twins_late": "22O.1"}.get(v, "22O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("22", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and baskets == 3 and hides == 3 and wet and gun_shots >= 3 and gun_hits >= 1
	# Yenilgi testi: oyuncu düelloda yere düşmüş ve düello kaybedilmiş olmalı
	if v.ends_with("lose"):
		ok = ok and player.downs >= 1 and not _duel_won
	# twins_late: aynı geç kalış; üçüncü ustayı Hüseyin indirir (ikizsiz 22O.2)
	ok = ok and _huseyin_saved == (v == "twins_late") and GameState.flags.get("huseyin_carried", false) == _huseyin_saved
	ok = ok and is_equal_approx(_warn_time, 5.0 if v == "blakh_ok" else VOLLEY_WARN) and is_equal_approx(_carry_mult, 0.6 if v == "blakh_bad" else 0.75)
	ok = ok and _captive_back == (v == "blakh_bad")
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s)" % [expected, _outcome, not page.is_empty()])
	print("AUTOTEST %s chapter=22o variant=%s outcome=%s saved=%d gun=%d/%d warn=%.0f carry=%.2f" % ["PASS" if ok else "FAIL", v, _outcome, saved,
		gun_hits, gun_shots, _warn_time, _carry_mult])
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
	_make_night()
	# Deri ekibi: ilk deri yerden gerilir (Tolga çakar), ikincisi makaradan halatla çekilir; okçular ve bölükler canlı
	baskets = 3
	_show_levels(2)
	_crew_to(0)
	player.global_position = tower.to_global(Vector3(-0.6, 0.05, -3.05))
	player.face(tower.to_global(Vector3(-0.3, 1.9, 0.0)))
	await get_tree().create_timer(0.5, false).timeout
	_give_hide()
	_hide_p = 0.45
	_pose_hide(0, 0.45)
	var hc := Camera3D.new()
	add_child(hc)
	hc.fov = 60.0
	hc.global_position = tower.to_global(Vector3(-6.0, 3.2, -7.5))
	hc.look_at(tower.to_global(Vector3(0, 3.0, -2.4)), Vector3.UP)
	hc.make_current()
	hud.visible = false
	await get_tree().create_timer(1.2, false).timeout
	_update_ropes()
	await _shot_png("c22o_05_hide_crew.png")
	player.camera.make_current()
	hud.visible = true
	_hammer_show(true)
	_hammer.rotation.x = -0.9
	hud.set_chase(tr("UI_CH22O_HAMMER"), 0.45)
	_zone_tick()
	await get_tree().create_timer(0.3, false).timeout
	await _shot_png("c22o_05b_nail_pov.png")
	hud.set_chase("", 0.0)
	hc.make_current()
	hud.visible = false
	_hide_done()
	_crew_to(1)
	player.global_position = tower.to_global(Vector3(0.4, 0.05, -3.05))
	player.face(tower.to_global(Vector3(0.0, 5.5, -1.0)))
	_give_hide()
	_hide_p = 0.4
	_pose_hide(1, 0.4)
	hc.global_position = tower.to_global(Vector3(7.5, 5.5, -8.0))
	hc.look_at(tower.to_global(Vector3(0.6, 5.0, -2.4)), Vector3.UP)
	await get_tree().create_timer(1.2, false).timeout
	_update_ropes()
	await _shot_png("c22o_06_haul.png")
	player.camera.make_current()
	hud.visible = true
	await get_tree().create_timer(0.3, false).timeout
	_update_ropes()
	await _shot_png("c22o_06b_haul_pov.png")
	hud.visible = false
	_hide_set = false
	_rope_drop()
	for r in _ropes:
		r.visible = false
	_pulley.visible = false
	_hides[1].position = _hide_slot(1)
	_hides[1].scale = Vector3.ONE
	_hides[1].rotation = Vector3.ZERO
	for c in _crew:
		c.visible = false
	hides = 0
	baskets = 0
	hc.make_current()
	hc.global_position = Vector3(-14.0, 3.0, 49.0) + O
	hc.look_at(Vector3(-25.0, 1.0, 57.0) + O, Vector3.UP)
	for k in 2:
		await get_tree().create_timer(1.6, false).timeout
		await _shot_png("c22o_07_ranks_%d.png" % k)
	hud.visible = true
	player.camera.make_current()
	_show_levels(3)
	_hides[0].visible = true
	_hides[1].visible = true
	player.global_position = TOWER + Vector3(5.0, 0.05, 9.0)
	await get_tree().create_timer(0.8, false).timeout
	player.face(TOWER + Vector3(0, 5.0, 0))
	hud.set_objective(tr("UI_OBJ22O_HIDE") % [2, 3], TOWER + Vector3(0, 1.5, -2.9))
	await _shot_png("c22o_01_build.png")
	# Hendek dolduran işçi zincirleri (iki yan)
	hud.visible = false
	var cz := Camera3D.new()
	add_child(cz)
	cz.fov = 62.0
	for v: Array in [[Vector3(9.0, 3.2, 49.0), Vector3(2.0, 0.6, 38.5), "c22o_02_chain_right.png"],
			[Vector3(-8.0, 3.0, 49.0), Vector3(-12.0, 0.6, 39.0), "c22o_03_chain_left.png"]]:
		cz.global_position = v[0] + O
		cz.look_at(v[1] + O, Vector3.UP)
		cz.make_current()
		await get_tree().create_timer(2.5, false).timeout
		await _shot_png(v[2])
	hud.visible = true
	_show_levels(4)
	_hides[2].visible = true
	_burn(2)
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = TOWER + Vector3(9.0, 2.2, 14.0)
	cv.look_at(TOWER + Vector3(0, 6.5, 0), Vector3.UP)
	cv.fov = 60.0
	cv.make_current()
	await get_tree().create_timer(0.3, false).timeout
	await _shot_png("c22o_cover.png")
	# Kuleden tüfek: surdaki figürler vurulabilen askerlere döner, okçular karşılık verir
	for ch in chains:
		ch.visible = false
	walls.make_dawn(0.01)
	walls.moon.shadow_opacity = 1.0
	player.global_position = TOWER + Vector3(0, 13.55, -1.2)
	var y := LandWalls.OUTER_H if sur.eski_mi else sur.dis_yol_y()
	var wc := WallCrowd.make(self, player, _sur_kutusu(), "B", 22, 7)
	cv.global_position = TOWER + Vector3(0, 15.2, -1.6)
	cv.look_at(Vector3(TOWER.x, y + 1.0, LandWalls.OUTER_Z1 if sur.eski_mi else sur.dis_sur_z1()), Vector3.UP)
	cv.fov = 50.0
	await get_tree().create_timer(3.0, false).timeout
	await _shot_png("c22o_04_gun_crowd.png")
	print("WALLCROWD men=%d" % wc.men.size())
	get_tree().quit()


# ================================================================ yürüyüş ve kare kanıtı (=yuru, =kare; TAŞIMA-5)

## Gerçek Player botu bölümün ana döngüsünü yürür (gece, kule işi): Hasan'ın yanı → sepet yığını (GERÇEK etkileşim tuşu) →
## hendeğin kıyısı (tuş: dök) ×3 → deri yığını → kulenin önü (tuş: ver, tuş basılı: çak/çek) ×3 → su fıçısı → kulenin önü
## (tuş: ıslat). =kare: bacaklar ışınlanır, altı an kaydedilir (--dialogshots=<klasör>).
## Satır: TASIMA22OYURU bacak=… sure=… yol=… takilma=… dusme=… ; son satır TASIMA22OYURU OZET … ; =kare: TASIMA22OKARE <dosya>
var _yz := {"bacak": 0, "takilma": 0, "dusme": 0, "sure": 0.0, "yol": 0.0, "tus_yok": 0}
var _kare_n := 0


func _yuru() -> void:
	Engine.time_scale = 1.0
	var kare := GameState.autotest_variant == "kare"
	var set_ad := "eski" if sur.eski_mi else "yeni"
	hud.set_fade(0.0)
	_make_night()
	_show_levels(1)
	player.global_position = TOWER + Vector3(4.0, 0.05, 6.0)
	player.face(hasan.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)
	for i in 10:
		await get_tree().physics_frame
	print("TASIMA22OYURU set=%s kule=%s yigin=%s kiyi=%s deri=%s su=%s O=%s" % [set_ad, TOWER, PILE, DROP, HIDE_PILE, WATER, O])
	if kare:
		await _kare("acilis_hasan")
	phase = "build"
	player.frozen = false
	_update_objective()
	for i in 3:
		if i > 0:
			await _yb("ara_siper", Vector3(7.0, 0, 42.0) + O, PILE)        # sağdaki hasır siperin (4; 45) yanından
		await _yb("yigin", PILE + Vector3(-1.6, 0, -1.6), PILE + Vector3(0, 0.6, 0))
		var once := carrying
		await _tus()
		if carrying != "basket" or once != "":
			_yz["tus_yok"] += 1
			_on_interact("pile")
		# kıyıya: kulenin yanında (zincirlerin ve kulenin önünün dışında), eski ile aynı yer (ova kaydırmasıyla)
		await _yb("kiyi", Vector3(DROP.x + 3.4 + i * 0.9, 0, DROP.z + 0.6), DROP + Vector3(3.4 + i * 0.9, -1.0, -3.0))
		if kare and i == 0:
			await _kare("kiyi_sepet")
		var b0 := baskets
		await _tus()
		if baskets == b0:
			_yz["tus_yok"] += 1
			_on_interact("drop")
	if kare:
		player.face(DROP + Vector3(0, -2.0, -6.0))
		await _kare("dolgu_uc_sepet")
	for i in 3:
		if i == 0:
			# kıyıdan kulenin arkasından dolanarak (kule gövdesi x −5,4…−0,6, z ±2,4)
			await _yb("ara_kule_arka", Vector3(1.0, 0, 44.5) + O, HIDE_PILE)
			await _yb("ara_kule_sol", Vector3(-6.1, 0, 44.5) + O, HIDE_PILE)
		await _yb("deri_yigini", HIDE_PILE + Vector3(1.8, 0, -0.4), HIDE_PILE + Vector3(0, 0.7, 0))
		var once := carrying
		await _tus()
		if carrying != "hide" or once != "":
			_yz["tus_yok"] += 1
			_on_interact("hidepile")
		await _yb("kule_onu", tower.to_global(Vector3(0.0, 0.05, -3.05)), tower.to_global(Vector3(0, 1.4 + i * 4.2, 0)))
		await _tus()
		if carrying == "hide":
			_yz["tus_yok"] += 1
			_give_hide()
		if kare and i == 1:
			await _kare("deri_ustalar")
		# E basılı: çak / çek
		var h0 := hides
		var t := 0.0
		Input.action_press("interact")
		while hides == h0 and t < 20.0:
			await get_tree().process_frame
			while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
				await get_tree().process_frame
			t += get_process_delta_time()
		Input.action_release("interact")
		print("TASIMA22OYURU deri=%d sure=%.1f odak=%s" % [hides, t, player.focus_id])
	await _yb("su", WATER + Vector3(1.6, 0, -0.6), WATER + Vector3(0, 0.6, 0))
	await _tus()
	if carrying != "bucket":
		_yz["tus_yok"] += 1
		_on_interact("water")
	await _yb("ara_kule_sol", Vector3(-6.1, 0, 44.5) + O, TOWER)
	await _yb("ara_kule_on", Vector3(-6.1, 0, 37.1) + O, TOWER)
	await _yb("kule_su", tower.to_global(Vector3(0.0, 0.05, -3.05)), tower.to_global(Vector3(0, 1.4, 0)))
	await _tus()
	if not wet:
		_yz["tus_yok"] += 1
		_wet()
	if kare:
		_dawn_kare()
		player.global_position = TOWER + Vector3(7.0, 0.05, 14.0)
		player.face(TOWER + Vector3(0, 7.0, 0))
		await _kare("safak_kule")
		player.global_position = TOWER + Vector3(0, 13.55, -1.2)
		player.face(Vector3(TOWER.x, (LandWalls.OUTER_H if sur.eski_mi else sur.dis_yol_y()) + 1.2,
			LandWalls.OUTER_Z1 if sur.eski_mi else sur.dis_sur_z1()))
		await _kare("kule_tepesi_sur")
		print("TASIMA22OKARE BITTI")
		get_tree().quit(0)
		return
	print("TASIMA22OYURU OZET set=%s bacak=%d takilma=%d dusme=%d tus_yok=%d sure=%.1f yol=%.1f sepet=%d deri=%d islak=%s faz=%s" % [set_ad,
		_yz["bacak"], _yz["takilma"], _yz["dusme"], _yz["tus_yok"], _yz["sure"], _yz["yol"], baskets, hides, wet, phase])
	get_tree().quit(0)


## Şafak karesi için: _dawn'ın görüntü adımları (söz ve karartma yok)
func _dawn_kare() -> void:
	player.frozen = true
	for c in _crew:
		c.visible = false
	walls.make_dawn(0.01)
	walls.moon.shadow_opacity = 1.0
	_show_levels(4)
	for ch in chains:
		ch.visible = false
		ch.process_mode = Node.PROCESS_MODE_DISABLED
	if sur.eski_mi:
		_fill.position.y = -1.4
		_fill.scale.y = 3.2
	else:
		_dolgu_uzak(1.0)


## Gerçek etkileşim tuşu (bas, 3 kare, bırak)
func _tus() -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	for k in 3:
		await get_tree().physics_frame
	var ev2 := InputEventAction.new()
	ev2.action = "interact"
	ev2.pressed = false
	Input.parse_input_event(ev2)
	for k in 6:
		await get_tree().physics_frame


## Tek bacak: hedefe yürü (gerçek ileri tuşu), varınca bak. =kare: ışınlanır.
func _yb(ad: String, to: Vector3, bak: Vector3) -> void:
	var t := 0.0
	var yol := 0.0
	var son := player.global_position
	var takil := 0
	var dus := 0
	var best := 1e9
	var iz := 0.0
	if GameState.autotest_variant == "kare":
		player.global_position = Vector3(to.x, player.global_position.y, to.z)
	else:
		while t < 40.0:
			player.face(Vector3(to.x, player.global_position.y + 1.4, to.z))
			Input.action_press("move_forward")
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			var p := player.global_position
			yol += Vector2(p.x - son.x, p.z - son.z).length()
			son = p
			if player.velocity.y < -7.0:
				dus += 1
			var dd := Vector2(p.x - to.x, p.z - to.z).length()
			if dd < best - 0.2:
				best = dd
				iz = t
			if dd < 0.4:
				break
			if t - iz > 6.0:
				takil += 1
				break
		Input.action_release("move_forward")
	for k in 4:
		await get_tree().physics_frame
	player.face(bak)
	for k in 6:
		await get_tree().physics_frame
	_yz["bacak"] += 1
	_yz["takilma"] += takil
	_yz["dusme"] += dus
	_yz["sure"] += t
	_yz["yol"] += yol
	print("TASIMA22OYURU bacak=%s sure=%.1f yol=%.1f takilma=%d dusme=%d son=%s odak=%s" % [ad, t, yol, takil, dus,
		player.global_position.snapped(Vector3.ONE * 0.1), player.focus_id])


func _kare(ad: String) -> void:
	var dir := GameState.dialog_shots_dir if GameState.dialog_shots_dir != "" else GameState.shots_dir
	if dir == "":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	for k in 20:
		await get_tree().process_frame
	var dc := 0.0
	var pr := 0.0
	for k in 4:
		await RenderingServer.frame_post_draw
		dc += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		pr += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_kare_n += 1
	var f := dir.path_join("an_%02d_%s.jpg" % [_kare_n, ad])
	get_viewport().get_texture().get_image().save_jpg(f, 0.85)
	print("TASIMA22OKARE %s oyuncu=%s cizim=%.0f ilkel=%.0f sur=%s" % [f.get_file(), player.global_position.snapped(Vector3.ONE * 0.1),
		dc / 4.0, pr / 4.0, "eski" if sur.eski_mi else "yeni"])
