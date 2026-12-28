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

const HOOK_GOAL := 3           # aynı anda takılı duracak ip
const TUT_SN := 8.0            # üçü birden toplam bu kadar tutunca iş biter (kesilen ip sayıyı düşürür)
const HOOK_TIME := 40.0
const HOOK_REACH := 34.0
const DECK := SeaBattle.GALLEY_DECK
## Çevredeki kadırgalar [yer, dönüş] (29'daki dizi; kıyı ve iskele tarafı Tolga'nın kadırgasının yolu, orada kimse durmaz).
## Rastgele dizilince üçü Ceneviz gemilerinin gövdesinin içinde kalıyordu
const CEVRE := [[Vector3(62.0, 0, 120.8), 3.56], [Vector3(68.4, 0, 108.5), 3.648], [Vector3(37.7, 0, 119.8), 4.381],
	[Vector3(85.4, 0, 111.4), 2.88], [Vector3(99.1, 0, 123.2), 2.758], [Vector3(100.9, 0, 185.6), 0.977]]
## Savaş boyunca kürek çeken, "Yaklaşın!" denince ilerleyen iki kadırga [CEVRE sırası, kaç metre]: önleri o kadar açık
const YURUYEN := [[5, 5.0], [2, 5.5]]
## Finalde kadırgalar bu kadar kayar: gemilerin yolu (z 135-169) boş kalır
const FILO_FINAL := Vector3(-10.0, 0.0, -6.0)
## Tolga'nın kadırgasının yolu (karakanın yereli, z +: kıç): açıktan gemilerin kıçına doğru çekilir, geniş bir yayla döner,
## bordaya düz yanaşır. Yay kıça bundan yakın biterse pruvadaki mahmuz gövdeye girer
const KurekYeri := preload("res://scripts/player/kurek_yeri.gd")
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
const CEKIS_T := 0.7
## Tırmanan gövde ipe sokulur: göz ipten IP_GOZ (m) geride; bakış (derece, yukarı) sona doğru TIRMAN_BAKIS'ın ilkinden ikincisine kalkar.
## Her çekişte iki el birer kez uzanır; eller göz hizasından EL_ALT ile EL_ALT + bir uzanış arasında (ip boyunca, m) tutar, uzanan el
## öbürünün EL_YAN (m) yanından geçer. TIRMAN_UST: ayağın çıktığı yükseklik (karakanın yereli). Göz ipten 0,7 m uzakta, bakış ipe
## koşuttu: kollar yetişmiyor, yumruklar ipin 12-46 cm yanında kalıyordu. Kol ipe 12 dereceden çok koşutlaşırsa el ipe dönemez
## (Player._sol_q, _sag_q): bakış ya da uzanış artacaksa IP_GOZ da artmalı
const IP_GOZ := 0.48
const TIRMAN_BAKIS := Vector2(40.0, 50.0)
const TIRMAN_UST := 2.8
const EL_ALT := 0.2
const EL_YAN := 0.09
const BILEK := 48.0            # ipi saran bileğin en çok kıvrımı (derece)
## Kadırganın çarmıhı güvertenin bu z aralığından direğe çıkar: oradaki ipe tırmanan kol halatların içinden geçiyordu
const CARMIH_Z := Vector2(-3.1, -1.2)

const Olay := preload("res://scripts/level/deniz_olay.gd")
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const VarisIsi := preload("res://scripts/combat/varis_isi.gd")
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
var _borda: Array = []               # bizim bordadaki dört Cenevizli (baltacılar ve taşçılar)
var _tutma := 0.0                    # üç ipin birden tuttuğu süre
var _hook_t := 0.0
var _tuttu := false                  # kanca evresinin sonucu (en az üç kez takıldı)
var _kovaci: Person                  # tırmanana kova boşaltan
var _yuruyen: Array = []             # [düğüm, ilk yer, yön, kaç metre, kürek ağı, küreklerin ilk yeri]
var _ileri := 0.0
var _ileri_hedef := 0.0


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
		var y := YURUYEN.filter(func(q: Array) -> bool: return q[0] == i)
		if y.is_empty():
			cevre.append(SeaBattle.war_galley(filo, CEVRE[i][0], CEVRE[i][1], false, i % 2 == 0))
		else:
			_yuruyen_kur(i, y[0][1])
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


## Tayfası kendi düğümünde kurulan kadırga: gövde, adamlar ve kürekler birlikte yürür (altısı da donuktu, "Yaklaşın!" denince
## kimse kıpırdamıyordu)
func _yuruyen_kur(i: int, yol: float) -> void:
	var kok := Node3D.new()
	filo.add_child(kok)
	var g := SeaBattle.war_galley(kok, CEVRE[i][0], CEVRE[i][1], false, i % 2 == 0)
	SeaBattle.tayfa_kalabalik(kok, [g])
	var km := g.get_node_or_null("Kurekler") as MultiMeshInstance3D
	var ilk: Array = []
	if km:
		for k in km.multimesh.instance_count:
			ilk.append(km.multimesh.get_instance_transform(k))
	_yuruyen.append([kok, Vector3.ZERO, -g.basis.z * Vector3(1, 0, 1), yol, km, ilk])


func _kadirgalar(delta: float) -> void:
	_ileri = move_toward(_ileri, _ileri_hedef, delta / 7.0)
	for n in _yuruyen.size():
		var y: Array = _yuruyen[n]
		(y[0] as Node3D).position = (y[2] as Vector3) * float(y[3]) * smoothstep(0.0, 1.0, _ileri) + Vector3(0, sin(_t * 1.1 + n * 2.0) * 0.05, 0)
		var km := y[4] as MultiMeshInstance3D
		if km == null:
			continue
		var a := _t * (3.4 if _ileri_hedef > _ileri else 2.2) + n * 1.3
		for k in (y[5] as Array).size():
			var ilk: Transform3D = y[5][k]
			if ilk.basis.get_scale().x < 0.1:
				continue
			var yan := 1.0 if k % 2 == 1 else -1.0      # sıra: iskele, sancak
			var isk := Vector3(yan * 1.8, DECK + 0.45, -6.5 + (k / 2) * 1.5)      # iskarmoz: kürek orada döner
			var d := Basis(Vector3.UP, yan * sin(a) * 0.2) * Basis(Vector3.BACK, yan * (0.05 + 0.09 * cos(a)))
			km.multimesh.set_instance_transform(k, Transform3D(d, isk) * Transform3D(Basis(), -isk) * ilk)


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
			n.connect("dustu", _tas_dustu)
			n.call("dur")
			_tascilar.append(n)
		else:
			_baltali.append(sol[i])
			(sol[i] as Person).equip("axe")
			(sol[i] as Person).set_meta("yer", (sol[i] as Person).position)
			(sol[i] as Person).position = Vector3(0.4, SeaBattle.CARRACK_DECK, (sol[i] as Person).position.z)
	_borda = sol
	# Öbür Cenevizliler de silahlı (elleri boş, birbirine bakarak duruyorlardı)
	for g: Node3D in ships:
		var k := 0
		for c: Node in g.get_meta("crew", []):
			if c is Person and not sol.has(c):
				(c as Person).equip(["spear", "bow", "spear_shield"][k % 3])
				_gemici_isi(c as Person, k % 3)
				k += 1


var _gemici: Array[Person] = []

## Öbür gemilerin küpeştesindekiler de savaşır: okçu çevredeki kadırgalara atar, mızraklı küpeştenin ardına siner bakar, kalkanlı
## kalkanını kaldırır (ellerinde silahla kıpırdamadan dikiliyorlardı)
func _gemici_isi(c: Person, tur: int) -> void:
	if Stage.fast():
		return
	_gemici.append(c)
	if tur == 1:
		var ok := preload("res://scripts/npc/archer_loop.gd").new()
		ok.name = "GemiciOk"
		ok.set("su", true)
		ok.set("reach", Vector2(13.0, 30.0))
		c.add_child(ok)
	else:
		VarisIsi.ver(c, "kalkan" if tur == 2 else "siper", {"tepki": false, "siner": Vector2(1.6, 4.0), "bakar": Vector2(1.4, 3.6)})


## Akşam: çarpışma bitti, küpeştedekiler doğrulur, okçular yayı indirir
func _gemici_dinlen() -> void:
	for c in _gemici:
		if not is_instance_valid(c):
			continue
		var ok := c.get_node_or_null(^"GemiciOk")
		if ok != null:
			ok.set("sakin", true)
		VarisIsi.birak(c)


## Kadırga yanaşırken baltacılar küpeştedeki yerlerine koşar
func _baltacilar_kos() -> void:
	for b in _baltali:
		var yer: Vector3 = b.get_meta("yer")
		var v := yer - b.position
		b.rotation.y = atan2(v.x, v.z)
		b.create_tween().tween_property(b, "position", yer, 0.05 if Stage.fast() else v.length() / 2.6)


## Taş inince: altında duran yer. Can götürmez; kancayı geciktirir, tüfekte nişanı kaydırır ("yana çekil" deniyor, duran oyuncunun
## gövdesinden geçip gidiyordu: Nisanci hasarı 0 olan taşı oyuncuya değdirmez)
func _tas_dustu(yer: Vector3) -> void:
	if not phase in ["hooks", "fell", "gun"] or player.pinned or GameState.autotest:
		return
	if Vector2(yer.x - player.global_position.x, yer.z - player.global_position.z).length() > 0.85 or yer.y > player.global_position.y + 2.2:
		return
	_yedi += 1
	_hook_cd = maxf(_hook_cd, 1.8)
	player.shake(0.9)
	Audio.sfx("tas", -7.5, 1.04)
	if phase == "gun":
		var c := player.camera
		var tw := c.create_tween()
		tw.tween_property(c, "rotation:x", clampf(c.rotation.x - 0.35, -1.3, 1.3), 0.12)
		hud._toast(tr("UI_29O_TAS_NISAN"), Color("ff9a6a"), 2.0)
	else:
		hud._toast(tr("UI_29O_TAS_YEDI"), Color("ff9a6a"), 2.0)


## Baş küreğe döner (iki el sapta görünür), gemi yandaysa o yana kayık kalır
func _kurege_bak(sn: float) -> void:
	KurekYeri.bak(player, galley.get_meta("phantoms")[0], carrack.global_position, sn)


## Kürek yolunda kıç topu: önce topçu eğilir, fitil ışır, uyarı çıkar; gülle kadırganın varacağı yere gider
func _kic_topu() -> void:
	for esik: float in TOP_ESIK:
		while is_inside_tree() and phase == "row" and _d < _total * esik:
			await get_tree().process_frame
		if not is_inside_tree() or phase != "row":
			return
		_atilan += 1
		var dondu := false
		# Oyuncu başka yana bakıyorsa başı topa döner (yay çizerken top görüşün dışında kalıyordu)
		var on := -player.camera.global_basis.z * Vector3(1, 0, 1)
		if not GameState.autotest and on.angle_to((_top.global_position - player.global_position) * Vector3(1, 0, 1)) > deg_to_rad(38.0):
			Stage.oyuncu_don(player, _top.global_position, 0.7)
			dondu = true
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
			for w in 5:      # sıçrayan su güvertede kalır
				Vfx.wet_mark(galley, Vector3(0.35 + 0.3 * (w % 3), DECK + 0.012, 1.0 + w * 0.55), w * 1.7, w % 2 == 0, 90.0, 1.5, true)
		else:
			player.shake(0.25)
			meter.say(tr("UI_19O_KURTULDU"), Color("9fe08a"), 1.8)
		# Başını çeviren oyun, gülle düşünce küreğe geri çevirir (oyuncu bu arada başka yana baktıysa karışmaz)
		if dondu and phase == "row" and player.camera.global_basis.z.angle_to(player.camera.global_position - _top.global_position) < deg_to_rad(35.0):
			_kurege_bak(1.0)


## Bizim azaplar da kanca atar; onlarınki de kesilir
func _azap_kancasi() -> void:
	# Savaş kanca evresiyle bitmez: tırmanış, düşüş ve tüfek sürerken de atarlar (iki azap işsiz dikiliyordu)
	var suren := ["hooks", "hooks_son", "climb", "fell", "sultan", "gun"]
	var n := 0
	while is_inside_tree() and phase in suren:
		await get_tree().create_timer((randf_range(2.5, 4.5) if phase == "hooks" else randf_range(5.0, 8.0)) if n > 0 else 1.2, false).timeout
		if not is_inside_tree() or not phase in suren:
			return
		if _azap_mesgul[n % 2]:
			n += 1
			continue
		var a := _azap[n % 2]
		_azap_mesgul[n % 2] = true
		var z := clampf(carrack.to_local(a.global_position).z + randf_range(-1.0, 1.0), -7.2, 6.8)
		var ust := _kup_yer(z)
		await Olay.kanca_at(self, a, ust, 0.9, 2.4)
		if not is_inside_tree():
			return
		_azap_mesgul[n % 2] = false
		_ipe_bak()
		if phase in suren:
			Audio.sfx_at("kanca", a, -6.5, 1.18)
			var h := SeaBattle.hook_line(self, ust, galley.to_global(Vector3(SeaBattle.GALLEY_RAIL_X, DECK + 0.5, galley.to_local(a.global_position).z)))
			_cut_later(h, randf_range(3.5, 6.0))
		n += 1


var _azap_mesgul := [false, false]      # kanca atan, ipe koşan, tırmanan ya da düşüp toparlanan azap
## İp bekledikleri yer (kadırganın yereli, ortadaki geçit): oyuncunun iplerine birkaç adım
const AZAP_YER := [Vector3(0.1, DECK, -4.9), Vector3(0.1, DECK, 3.4)]


## Üç kanca tutunca (ve Tolga düştükten sonra) boştaki azap oyuncunun takılı ipine koşar, çıkar; ip kesilince vardığı yerden düşer.
## Baltacıyı ürküten oyuncunun ipi uzun tutar, azap daha yükseğe varır (tutan ip yalnız bir sayıydı, düştükten sonra o da değildi)
func _ipe_bak() -> void:
	if Stage.fast() or not phase in ["hooks", "fell"] or (phase == "hooks" and hooks_caught < HOOK_GOAL - 1):
		return
	for i in _azap.size():
		if _azap_mesgul[i] or not is_instance_valid(_azap[i]):
			continue
		var uzak := func(h: Node3D) -> float: return absf(galley.to_local(h.global_position).z - _azap[i].position.z)
		var ip: Node3D = null
		for h: Node3D in _takili():
			if not h.has_meta("azapli") and not h.has_meta("kalsin") and (ip == null or uzak.call(h) < uzak.call(ip)):
				ip = h
		if ip != null and (phase == "fell" or hooks_caught >= HOOK_GOAL):
			_azap_tirman(i, ip)
		elif _azap[i].position.distance_to(AZAP_YER[i]) > 1.0:
			_azap_yaklas(i)


func _azap_yaklas(i: int) -> void:
	_azap_mesgul[i] = true
	await _azap_kos(_azap[i], AZAP_YER[i])
	_azap_mesgul[i] = false
	_ipe_bak()


## Tolga düşünce azaplar da dener ("Çıkın, çıkın!" denince yalnız Tolga çıkıyordu): oyuncu yeni kanca takarsa onun ipinden,
## takmazsa pruvadaki kendi kancasını atar
func _azap_dene() -> void:
	if Stage.fast():
		return
	_ipe_bak()
	await get_tree().create_timer(2.5, false).timeout
	if is_inside_tree() and phase == "fell" and not _azap_mesgul[0]:
		_azap_tirman(0)


## Azap ortadaki geçitten yürür (iki yanda oturaklar), direği sancaktan dolanır; yandaki yere geçitten çıkar
func _azap_kos(a: Person, yer: Vector3) -> void:
	var yol: Array[Vector3] = []
	var z0 := a.position.z
	if absf(a.position.x) > 0.5:
		yol.append(Vector3(0.1, DECK, z0))
	if (z0 + 3.0) * (yer.z + 3.0) < 0.0:
		yol.append(Vector3(0.46, DECK, -3.0))
	if absf(yer.x) > 0.5:
		yol.append(Vector3(0.2, DECK, yer.z))
	yol.append(yer)
	var tw := a.create_tween()
	var son := a.position
	for q in yol:
		var v := q - son
		if Vector2(v.x, v.z).length() > 0.05:
			tw.tween_property(a, "rotation:y", a.rotation.y + wrapf(atan2(v.x, v.z) - a.rotation.y, -PI, PI), 0.08)
			tw.parallel().tween_property(a, "position", q, v.length() / 3.2)
		son = q
	if tw.is_valid():
		await tw.finished


const TIRMAN := preload("res://scripts/npc/climb_anim.gd")
const AZAP_IPTE := ["climber", "no_ground", "no_audit"]


## Azap bir ipten çıkar; ip verilmezse önce kendi kancasını atar
func _azap_tirman(i: int, ip: Node3D = null) -> void:
	_azap_mesgul[i] = true
	var a := _azap[i]
	if ip == null:
		var ust := _kup_yer(-6.4)
		await Olay.kanca_at(self, a, ust, 0.7, 2.4)
		if not is_inside_tree():
			return
		Audio.sfx_at("kanca", a, -4.5, 1.18)
		ip = SeaBattle.hook_line(self, ust, galley.to_global(Vector3(SeaBattle.GALLEY_RAIL_X, DECK + 0.5, galley.to_local(ust).z)), 0.0)
	ip.set_meta("azapli", true)
	var gz := galley.to_local(ip.get_meta("bottom")).z
	# Dip oturağa denk gelirse oturağın üstüne basar (sancağın çift sıraları; add_rowers)
	var dip := DECK + (0.32 if absf(fposmod(gz + 6.91 + 1.5, 3.0) - 1.5) < 0.3 else 0.0)
	await _azap_kos(a, Vector3(1.32, dip, gz))
	if not is_inside_tree() or not is_instance_valid(a):
		return
	var tw := a.create_tween()
	tw.tween_property(a, "rotation:y", a.rotation.y + wrapf(PI * 0.5 - a.rotation.y, -PI, PI), 0.15)
	await tw.finished
	if not is_instance_valid(ip):
		_azap_mesgul[i] = false
		return
	# Eller ve ayaklar gerçek ipte (ortak tırmanma parçası; dar hat = ipin kendisi). Hazır pozda iki el ipin iki yanında boştaydı
	for m: String in AZAP_IPTE:
		a.set_meta(m, true)
	var alt: Vector3 = ip.get_meta("bottom")
	var ca: Node = TIRMAN.attach(a, null, 0.0, "29o")
	ca.set_line(alt, ip.global_position, -carrack.global_basis.x.normalized(), 0.3, 0.3, 0.07)
	ca.blend_from(a.global_position, 0.5)
	var bas: float = ca.at_m()
	var son: float = bas + 1.7
	var t := 0.0
	var ustte := 0.0
	while is_instance_valid(ip) and not ip.has_meta("kesildi") and ustte < 1.0:
		await get_tree().process_frame
		if not is_inside_tree() or not is_instance_valid(a):
			return
		if get_tree().paused:
			continue
		if t >= 1.0:
			ustte += get_process_delta_time()
			continue
		t = minf(t + get_process_delta_time() / 3.0, 1.0)
		ca.follow(lerpf(bas, son, t))
	if is_instance_valid(ip):
		_kes(ip)
	ca.release(true, "fall" if t > 0.15 else "")
	var boy := maxf(a.position.y - DECK, 0.0)
	if t > 0.15:
		tw = a.create_tween()
		tw.tween_property(a, "position", Vector3(1.0, DECK, gz), clampf(sqrt(boy * 0.2), 0.15, 0.65)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
		Audio.sfx_at("inis", a, -4.0, 0.96)
		Olay.is_ver(a, "crouch")
		await get_tree().create_timer(1.8, false).timeout
	if not is_inside_tree() or not is_instance_valid(a):
		return
	for m: String in AZAP_IPTE:
		a.remove_meta(m)
	Olay.is_ver(a, "")
	await _azap_kos(a, AZAP_YER[i])
	_azap_mesgul[i] = false
	_ipe_bak()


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


func _stand(x := -1.0) -> void:
	player.pinned = false
	player.show_remote(true)             # ayağa kalkınca sağ el açık: kanca atar, eşya tutar (bölüm boyunca kapalıydı)
	player.eye_height = Player.EYE
	player.global_position = galley.to_global(Vector3(x, DECK + 0.05, 0.4))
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
	_kurege_bak(1.3)
	hud.set_objective(tr("UI_OBJ29O_ROW2"), carrack.global_position + Vector3(0, 6, 0))
	hud.say_chain([["SPK_NIHAT", "D29O_N_01"], ["SPK_BALTA", "D29O_B_01"], ["SPK_TOLGA", "D29O_T_01"], ["SPK_BALTA", "D29O_B_02"]])
	_kic_topu()
	if GameState.autotest:
		player.frozen = true         # test botu bakmaz: konuşan görüşte kalsın diye sözler bitene dek donuk
		while hud.chain_busy():
			await get_tree().process_frame
		player.frozen = false
	var yanas := false
	while _d < _total - 0.2:
		await get_tree().process_frame
		if not yanas and _d > _total - 24.0:      # yay bitti: önünde dev borda, baltacılar yerine koşuyor
			yanas = true
			_baltacilar_kos()
			if not GameState.autotest:
				Stage.oyuncu_don(player, carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP, 0)), 1.8)
	meter.enabled = false
	hud.set_objective("")
	phase = "alongside"
	# Kalan sözler oyuncu kürekten kalkıp küpeşteye yürürken akar (söz bitene dek oturup bekliyordu)
	await _kupesteye()
	if hud.chain_busy() and not GameState.autotest:
		player.frozen = false
		hud.set_objective(tr("UI_OBJ29O_YER"), carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP, 0)))
	while hud.chain_busy():
		await get_tree().process_frame
	if GameState.autotest:
		await hud.soz_akisi([["SPK_BALTA", "D29O_B_HOOK"]])
		hud.bark("SPK_TOLGA", "D29O_T_HOOK", 3.0)
	else:
		hud.soz_akisi([["SPK_BALTA", "D29O_B_HOOK"], ["SPK_TOLGA", "D29O_T_HOOK"]], {"is": true})
	await _hooks_phase()
	await _climb()
	await _sultan()
	await _gun()
	await _wind()
	await _end_chapter()


## Kürekten kalkıp öbür bordaya yürür: bordanın dibinden küpeştenin ardı görünmez, oradan baltacılar ve taşçılar görünür
func _kupesteye() -> void:
	player.frozen = true
	if Stage.fast():
		_stand()
		return
	player.pinned = false
	player.show_remote(true)
	create_tween().tween_property(player, "eye_height", Player.EYE, 0.5).set_trans(Tween.TRANS_SINE)
	await _guvertede_yuru(Vector3(-1.0, DECK + 0.05, 0.4), carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP + 0.4, 0)))


## 2. Kanca: küpeşteye nişan al, E. İş üç kanca takmak; sonra azaplar o iplerden dener, oyuncu yeni ip yetiştirir. Üç ip birden 8 sn
## tutarsa ya da süre dolarsa evre biter. Takılan kancanın ipi birkaç saniye sonra yukarıdan kesilir.
func _hooks_phase() -> void:
	phase = "hooks"
	_el_kancasi_kur()
	player.frozen = false
	for n: Node in _tascilar:
		n.call("surdur")
	if not Stage.fast():
		_azap_kancasi()
	var t := 0.0
	var auto := 0.0
	var tas_soz := false
	_update_hook_objective()
	while _tutma < TUT_SN and t < HOOK_TIME:
		await get_tree().process_frame
		if get_tree().paused:           # duraklatmada kanca süresi akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		_hook_t = t
		_hook_cd -= dt
		if _takili().size() >= HOOK_GOAL:
			_tutma += dt
		_update_hook_objective()
		# İlk nişan alan taşçıda ne yapılacağı bir kez söylenir
		if not tas_soz and _tascilar.any(func(n: Node) -> bool: return float(n.call("bana_nisan")) > 0.2):
			tas_soz = true
			hud._toast(tr("UI_29O_TAS"), Color("ffd27a"), 2.4)
		if GameState.autotest:
			auto -= dt
			if auto <= 0.0 and GameState.autotest_variant != "lose":
				auto = 1.25
				# Bot küpeştenin bir noktasına bakar ve atar (her beş atıştan biri suya)
				var z := -5.0 + (hooks_thrown % 5) * 2.4
				var aim := carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.CARRACK_DECK + 0.9, z))
				if hooks_thrown % 5 == 2:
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
	# Tırmanılacak ip oyuncunun son tutan, önündeki ipi: o kalır, öbürleri söz sürerken baltayla kesilir (hepsi bir anda siliniyordu)
	while _ucan > 0:                 # süre dolarken havada olan kanca da sayılır (hedefi geri getiriyor, söz eski sayıyla seçiliyordu)
		await get_tree().process_frame
	hud.set_objective("")
	_tuttu = hooks_caught >= 3
	if _tuttu:
		for h in _takili():
			if h.has_meta("azapli"):
				continue
			var kz := galley.to_local(h.global_position).z
			if absf(kz) < 5.0 and (kz < CARMIH_Z.x or kz > CARMIH_Z.y):      # hepsi çarmıhın dibindeyse Baltaoğlu kendi kancasını atar
				if is_instance_valid(_tirman):
					_tirman.remove_meta("kalsin")
				_tirman = h
				h.set_meta("kalsin", true)
	# Hiç kanca tutmadıysa "bu iplere ne oluyor" denmez (ortada ip yoktu)
	await hud.soz_akisi([["SPK_BALTA", "D29O_B_HOOKS_OK" if hooks_caught >= 3 else ("D29O_B_HOOKS_BAD" if hooks_caught > 0 else "D29O_B_HOOKS_NONE")]])
	player.frozen = true


var _tirman: Node3D                  # Tolga'nın çıkacağı ip
var _hedef_yazi := ""

## Oyuncunun o an küpeştede takılı duran ipleri
func _takili() -> Array:
	return _hooks.filter(func(h) -> bool: return is_instance_valid(h) and not h.has_meta("kesildi"))


func _update_hook_objective() -> void:
	var y := ""
	if phase == "hooks":
		# Sonucu toplam üç kanca belirler: yazı onu sayar ("üçü birden tutsun" diyor, üçü art arda takan da geçiyordu)
		y = tr("UI_OBJ29O_HOOK") % [hooks_caught, HOOK_GOAL] if hooks_caught < HOOK_GOAL else tr("UI_OBJ29O_HOOK3")
	elif phase == "fell":
		y = tr("UI_OBJ29O_HOOK3")
	if y != _hedef_yazi or phase == "fell":
		_hedef_yazi = y
		hud.set_objective(y, carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP, 0)))


## Karakanın görünen bordası (sea_battle.carrack'ın kesitleri; küpeştenin çarpışma kutusu bundan 17 cm içeride)
const KUP_KS := [{"z": -9.0, "w": 3.0, "top": 6.5, "bottom": -1.0}, {"z": -3.0, "w": 3.62, "top": 5.72, "bottom": -1.7}, {"z": 4.0, "w": 3.6, "top": 5.74, "bottom": -1.6}, {"z": 9.0, "w": 3.1, "top": 7.3, "bottom": -0.8}]

## Küpeştenin dış kenarı, asılı kalkanların arasındaki en yakın boşlukta (ip kırmızı bordanın içine girip yarı yolda bitiyordu)
func _kup_yer(z: float) -> Vector3:
	var k := clampi(roundi((z + 5.62) / 1.16), 0, 9)
	var zz := -5.62 + k * 1.16 + randf_range(-0.12, 0.12)
	var e := preload("res://scripts/level/gemi.gd").kesit_al(KUP_KS, zz)
	return carrack.to_global(Vector3(-e.x - 0.05, e.y + 0.02, zz))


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
		var top := _kup_yer(carrack.to_local(r["position"]).z)
		var bottom := galley.to_global(Vector3(SeaBattle.GALLEY_RAIL_X, DECK + 0.5, galley.to_local(top).z))
		await _fly_hook(c.global_transform * Vector3(0.2, -0.2, -0.5), top)     # kanca elden küpeşteye uçar
		var h := SeaBattle.hook_line(self, top, bottom)      # burgulu ip küpeşteden kadırganın küpeştesine (yayma P3)
		_hooks.append(h)
		hooks_caught += 1
		Audio.sfx("kanca", -6.5, 1.21)
		_update_hook_objective()
		_cut_later(h, randf_range(3.5, 6.0))
		_ipe_bak()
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
		if is_instance_valid(h) and not h.has_meta("kalsin"):      # Tolga'nın çıkacağı ip kesilmez (tırmanırken elinden siliniyordu)
			_kes(h)
		return
	await get_tree().create_timer(maxf(secs - 3.0, 0.4), false).timeout
	# Boştaki en yakın baltacı ipin başına gelir, dört beş vuruşta keser
	var k: Person = null
	var son := 6.0
	while is_instance_valid(h) and not h.has_meta("kesildi") and son > 0.0:
		k = null
		for b in _baltali:
			if is_instance_valid(b) and not b.has_meta("gun_down") and b != _kovaci and not _kesen.values().has(b):
				if k == null or b.global_position.distance_to(h.global_position) < k.global_position.distance_to(h.global_position):
					k = b
		if k != null:
			break
		await get_tree().create_timer(0.3, false).timeout
		son -= 0.3
	if not is_instance_valid(h) or h.has_meta("kesildi") or h.has_meta("kalsin"):
		return
	if k != null:
		_kesen[h] = k
		var y := carrack.to_local(h.global_position)
		await Stage.approach(k, carrack.to_global(Vector3(k.position.x, k.position.y, clampf(y.z, -7.0, 6.8))), 0.0, 2.4)
		var vur := 0
		while is_instance_valid(h) and not h.has_meta("kesildi") and not h.has_meta("kalsin") and is_instance_valid(k) and not k.has_meta("gun_down") and vur < 3:
			k.face_toward(h.global_position)
			if k.activity != "chop":
				await get_tree().create_timer(0.0 if vur == 0 else 2.0, false).timeout      # ürktüyse toparlanır
				if not is_instance_valid(k):
					break
				k.activity = "chop"
			await get_tree().create_timer(0.55, false).timeout
			Audio.sfx_at("balta", h if is_instance_valid(h) else carrack, -7.0)
			vur += 1
		if is_instance_valid(k) and k.activity == "chop":
			k.activity = ""
		_kesen.erase(h)
	if is_instance_valid(h) and not h.has_meta("kalsin"):
		_kes(h)


func _kes(h: Node3D) -> void:
	if h.has_meta("kesildi"):
		return
	h.set_meta("kesildi", true)
	Audio.sfx("balta", -7.0, 0.93)
	SeaBattle.cut_hook(h)        # kopan ip kadırgadan sarkar, kanca suya (yayma P3; anında siliniyordu)


## 3. İpten tırmanma: yukarıdan kova dolusu su ve bir taş. Tolga kadırgaya geri düşer.
func _climb() -> void:
	phase = "climb"
	# Bütün noktalar karakanın yerelinde: gemi dünya eksenine göre 33 derece dönük (kova küpeştenin içinde, taş güvertede kalıyordu)
	var ipte := is_instance_valid(_tirman) and not _tirman.has_meta("kesildi")
	var rail_pt := _tirman.global_position if ipte else _kup_yer(0.4)
	var hz := carrack.to_local(rail_pt).z
	var gz := clampf(galley.to_local(carrack.to_global(Vector3(0, 0, hz))).z, -5.0, 5.0)
	var bakis := carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP + 0.55, hz))
	# İpin alt ucu kadırganın küpeştesindeki halkada (oyuncunun 0,55 m önü): düşerken ip kameranın önünden geçer,
	# içinden değil (yayma P3 düzeltme turu: alt uç ayağın dibindeydi, düşüşte ip kameranın yanında krem şeritti)
	var low_pt := galley.to_global(Vector3(SeaBattle.GALLEY_RAIL_X, DECK + 0.5, gz))
	# Gövdenin yolu ipe koşut: her yükseklikte göz ipin IP_GOZ gerisinde (iki kol da ipe yetişir)
	var bordaya := carrack.global_basis.x.normalized()
	var ipin_dibi := func(y: float) -> Vector3:
		var q := low_pt.lerp(rail_pt, (y + Player.EYE - low_pt.y) / (rail_pt.y - low_pt.y)) - bordaya * IP_GOZ
		return Vector3(q.x, y, q.z)
	var foot: Vector3 = ipin_dibi.call(galley.global_position.y + DECK + 0.05)
	var up: Vector3 = ipin_dibi.call(carrack.global_position.y + TIRMAN_UST)
	var tir_bak := foot + Vector3(0, Player.EYE, 0) + (bordaya + Vector3(0, tan(deg_to_rad(TIRMAN_BAKIS.x)), 0)) * 20.0
	if not ipte:
		# "Bir ip kaldı": Baltaoğlu'nun kendi kancası oyuncunun gözü önünde tutar (söz, ortada hiç ip yokken söyleniyordu)
		if Stage.fast():
			player.face(bakis)
		else:
			Stage.oyuncu_don(player, bakis, 0.5)
		var bel := balta.to_global(Vector3(-0.5, 1.4, 1.2))
		Audio.sfx("whoosh_fly", -10.0, 1.3)
		await _fly_hook(bel, rail_pt, Vector3.INF, func(k: float) -> Vector3: return bel.lerp(low_pt, smoothstep(0.4, 1.0, k)))
		Audio.sfx("kanca", -6.5, 1.21)
	var hook: Node3D = _tirman if ipte else SeaBattle.hook_line(self, rail_pt, low_pt, 0.0)
	hook.set_meta("kalsin", true)
	if not ipte:
		await get_tree().create_timer(0.5, false).timeout      # tutan ip görülsün; sonra konuşana dönülür
	if GameState.autotest:
		player.face(balta.global_position + Vector3(0, 1.5, 0))      # konuşan Baltaoğlu kadrajda (karakanın bordası vardı)
	else:
		Stage.oyuncu_don(player, balta.global_position + Vector3(0, 1.5, 0), 0.8)
	_kovaci_gelir(hz)
	if not GameState.autotest:
		player.frozen = false
	await hud.soz_akisi([["SPK_BALTA", "D29O_B_CLIMB" if _tuttu else "D29O_B_CLIMB_FEW"], ["SPK_TOLGA", "D29O_T_CLIMB"]])
	player.frozen = true
	# İpin dibine yürür (kanca atarken pruvaya giden oyuncu tek karede 9 m kayıyordu)
	await Stage.walk_player(player, foot, 0.0, tir_bak)
	player.pinned = true
	if not Stage.fast():
		var yanas := create_tween()
		yanas.tween_property(player, "global_position", foot, maxf(0.15, player.global_position.distance_to(foot) / 3.0))
		await yanas.finished
	player.global_position = foot
	player.face(tir_bak)
	# Tırmanırken iki el ipte (yayma P3): kameranın önündeki ip yuvarlak kesitli, dış çizgisiz
	hook.get_node("Line").visible = false
	var line := _rope_pool(hook, 2, CLIMB_ROPE_R)      # küpeşte → halka; düşerken kameranın önünde bir kez kırılır: 2 parça
	_rope_set(line, [rail_pt, low_pt])
	# El üstüne el: tutan el ipte yerinde durur (gövde yükseldikçe görüşte aşağı kayar), öbürü ipi bırakır, onun yanından geçip
	# yukarısını tutar; her çekişte iki kez. İp küpeşteden halkaya dümdüz gergin, iki yumruk da üstünde.
	var ust := (rail_pt - low_pt).normalized()
	var cekim := (up.y - foot.y) / 8.0 / ust.y
	var on_rope := func(k: float) -> void:
		var c := player.camera
		var goz := low_pt.lerp(rail_pt, (c.global_position.y - low_pt.y) / (rail_pt.y - low_pt.y))      # ipin göz hizasındaki yeri
		var cyc := k * 8.0
		var f := cyc - floorf(cyc)
		var uz := smoothstep(0.05, 0.9, f)
		var tutan := goz + ust * (EL_ALT + cekim * (1.0 - f))
		var uzanan := goz + ust * (EL_ALT + cekim * uz)
		var sol_uzanir := int(cyc) % 2 == 0
		uzanan += (c.global_basis.x * (-EL_YAN if sol_uzanir else EL_YAN) + c.global_basis.z * EL_YAN) * sin(uz * PI)
		var ek := c.global_basis.inverse() * ust
		_ipe_sar(c.to_local(uzanan if sol_uzanir else tutan), c.to_local(tutan if sol_uzanir else uzanan), ek)
	# Dört çekiş, her biri E ile (baştan sona seyrediliyordu). Basmayan oyuncuyu Tolga bekletmez, kendisi çeker
	var cekis := 0                # başlanan çekiş
	var f := 1.0                  # o çekişin 0..1'i
	var bos := 0.0
	var bas := false
	var bekle := CEKIS_BEKLE
	var yazili := true
	on_rope.call(0.0)
	hud.set_prompt(tr("UI_PROMPT44_CLIMB"))
	while cekis < 4 or f < 1.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		bas = bas or Input.is_action_just_pressed("interact")
		if yazili != (f >= 1.0 and bos > 0.1):      # tuş yazısı yalnız beklerken: çekişte ellerin üstünü örtüyordu
			yazili = not yazili
			hud.set_prompt(tr("UI_PROMPT44_CLIMB") if yazili else "")
		if f >= 1.0:
			bos += dt
			if bas or bos >= bekle or GameState.autotest:
				bekle = CEKIS_BEKLE if bas else 0.15
				cekis += 1
				if cekis in [2, 3] and not Stage.fast():
					_yandan_tas(cekis, hz)
				f = 0.0
				bos = 0.0
				bas = false
				Audio.sfx("ip_sur", -3.5, 0.93)
		if f < 1.0:
			f = minf(f + dt / CEKIS_T, 1.0)
		var kk := (maxi(cekis - 1, 0) + (smoothstep(0.0, 1.0, f) if cekis > 0 else 0.0)) / 4.0
		player.global_position = foot.lerp(up, kk)
		player.camera.rotation.x = deg_to_rad(lerpf(TIRMAN_BAKIS.x, TIRMAN_BAKIS.y, smoothstep(0.5, 1.0, kk)))
		on_rope.call(kk)
	hud.set_prompt("")
	# "Önce bir kova yedim, sonra bir taş": küpeşteden sarkan adam iki eliyle tuttuğu kovayı dışarı devirir, su Tolga'nın yüzüne iner;
	# ardından taşçının elinden çıkan taş kameranın önüne düşer
	var bek := 0.0
	while _kovaci != null and not is_instance_valid(_kova) and bek < 3.0:      # hızlı tırmanan: adam yerine varsın
		await get_tree().process_frame
		bek += get_process_delta_time()
	_kova_bosalt()
	await get_tree().create_timer(0.05 if Stage.fast() else 0.5, false).timeout
	player.shake(0.8)
	Audio.sfx("dalis", 5.5, 0.96)
	climbed = true
	var tasci: Node = null
	for n: Node in _tascilar:
		if n.call("saglam") or n.get("durum") == "dur":
			if tasci == null or absf((n.get("kisi") as Node3D).position.z - hz) < absf((tasci.get("kisi") as Node3D).position.z - hz):
				tasci = n
	var yuz := player.camera.global_position + (bakis - player.camera.global_position).normalized() * 0.42
	var inis := 0.5
	if tasci != null and not Stage.fast():
		tasci.call("surdur")
		inis = float(tasci.call("varis_sn", yuz))
		tasci.call("at_simdi", yuz)
	await get_tree().create_timer(minf(inis, 1.8), false).timeout
	for n: Node in _tascilar:
		n.call("dur")
	Fx.trauma(0.5)
	player.release_both()            # taş isabet eder: eller ipten kayar
	player.free_rig.palm.rotation = Vector3.ZERO
	Audio.sfx("darbe", -7.0)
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
	player.pinned = false
	player.eye_height = Player.EYE
	player.global_position = galley.to_global(Vector3(0.9, DECK + 0.05, gz))
	player.show_remote(true)
	player.frozen = false
	# Savaş sürer: sözler oyuncu kanca atarken akar, yandaki azap da dener (12 sn donmuş savaşın içinde dinleniyordu)
	phase = "fell"
	_hook_cd = 0.0
	_azap_dene()
	for n: Node in _tascilar:
		if not GameState.autotest:
			n.call("surdur")
	_update_hook_objective()
	hud.soz_akisi([["SPK_TOLGA", "D29O_T_FELL"], ["SPK_NIHAT", "D29O_N_FELL"]], {"is": true})
	while hud.chain_busy():
		await get_tree().process_frame
		if get_tree().paused:
			continue
		_hook_cd -= get_process_delta_time()
		if Input.is_action_just_pressed("interact") and not player.frozen and not GameState.autotest:
			_throw()
	for n: Node in _tascilar:
		n.call("dur")
	hud.set_objective("")
	hud.set_prompt("")
	if is_instance_valid(_el_kanca):
		_el_kanca.call("birak")


## Yukarı uzanan kol ipe koşuttur (açı 10-30 derece): düz bilekle yumruğun ekseni ipe dik kalıyor, orta, yüzük ve serçe parmak ipin
## yanında açıkta duruyordu. Bilek serçe yanına kıvrılır, yumruk ipi enine sarar. Noktalar ve yön kameranın yerelinde
func _ipe_sar(sol: Vector3, sag: Vector3, ek: Vector3) -> void:
	var ic := HandRig.kavra_yeri(CLIMB_ROPE_R)
	var kivrim := func(q: Quaternion) -> float:
		return clampf(asin(clampf(ek.dot(q * Vector3.FORWARD), -1.0, 1.0)), 0.0, deg_to_rad(BILEK))
	var bilek: Array = [sol + Vector3(-0.07, 0, 0.05), sag + Vector3(0.07, 0, 0.05)]      # her bilek ipin kendi yanında (öbür yandaki çözüme atlamasın)
	for n in 2:
		var yer: Vector3 = [sol, sag][n]
		for i in 24:
			var h: Vector3 = bilek[n]
			var q: Quaternion = player._sol_q(h, 0.0, 0.0, ek) if n == 0 else player._sag_q(h, ek)
			bilek[n] = h.lerp(yer - q * (Basis(Vector3.UP, float(kivrim.call(q)) * (1.0 if n == 0 else -1.0)) * ic), 0.3)
	player.bilekten_tut(bilek[0], ek, bilek[1], ek, CLIMB_ROPE_R)
	# Sol el aynalı: kıvrım iki elde aynı işaretli. Elin o anki duruşundan okunur (ipe uzanan el daha yoldadır)
	player.free_rig.palm.rotation = Vector3(0, -float(kivrim.call(player.free_hand.quaternion)), 0)
	player.rig.palm.rotation = Vector3(0, -float(kivrim.call(player.hand.quaternion)), 0)


## Sıradaki kanca Tolga'nın sağ elinde: sapından tutar, ip parçası aşağı sarkar; atınca elinden çıkar, az sonra yenisini alır
var _el_kanca: Node

func _el_kancasi_kur() -> void:
	_el_kanca = preload("res://scripts/player/el_atisi.gd").kur(player, func(m: Node3D) -> void:
		preload("res://scripts/level/kanca_demiri.gd").kur(m, {"olcek": 0.8})
		Stage.rope(m, Vector3(0, -0.16, 0), Vector3(0.06, -0.62, 0.1), 0.04, 0.012, Color("b89a6a")), {"sap": [Vector3(0, -0.07, 0), Vector3.UP]})


## Kovacı: baltacılardan biri baltasını bırakıp kovayı küpeşteye dayar, ipin üstünde bekler
var _kova: Node3D

func _kovaci_gelir(hz: float) -> void:
	for b in _baltali:
		if is_instance_valid(b) and not b.has_meta("gun_down") and (_kovaci == null or absf(b.position.z - hz) < absf(_kovaci.position.z - hz)):
			_kovaci = b
	if _kovaci == null:
		return
	for h in _kesen.keys():      # elindeki ipi öbürüne bırakır
		if _kesen[h] == _kovaci:
			_kesen.erase(h)
	_kovaci.activity = ""
	for e in _kovaci.find_children("*", "Node3D", true, false):
		if str(e.get_meta("esya_tur", "")) == "axe":
			(e as Node3D).visible = false
	# Küpeşteye 20 cm kala eğilince dizi ve çizmesi bordanın dışına çıkıyordu (aşağıdan bakan Tolga görüyordu)
	await Stage.approach(_kovaci, carrack.to_global(Vector3(-SeaBattle.RAIL_X + 0.36, SeaBattle.CARRACK_DECK + SeaBattle.STEP_H, hz)), 0.0, 2.4)
	if not is_instance_valid(_kovaci) or not is_inside_tree():
		return
	# Güverteden gelen baltacı küpeşte basamağına çıkmadan kalıyordu: bacakları basamağın içinde, kolları küpeşteden aşağı sarkıyordu
	var basamak := carrack.global_position.y + SeaBattle.CARRACK_DECK + SeaBattle.STEP_H
	if absf(_kovaci.global_position.y - basamak) > 0.05:
		var cikis := _kovaci.create_tween()
		cikis.tween_property(_kovaci, "global_position:y", basamak, 0.02 if Stage.fast() else 0.3).set_trans(Tween.TRANS_SINE)
		await cikis.finished
		if not is_instance_valid(_kovaci) or not is_inside_tree():
			return
	_kovaci.rotation.y = -PI * 0.5
	_kova = Node3D.new()
	carrack.add_child(_kova)
	_kovaci.set_activity("lean_down")      # küpeştenin üstünden dışarı eğilir (ipteki Tolga yalnız saçını görüyordu)
	_kova.position = Vector3(-SeaBattle.RAIL_X - 0.47, SeaBattle.RAIL_TOP + 0.24, hz)
	Props.cyl(_kova, 0.14, 0.3, Vector3.ZERO, Color("6a4a2c"))
	EsyaModel.k38(_kova, "esya_kova", {"e": EsyaModel._DUZ_E, "k": Vector3(0, 1, 0), "y": "merkez"})
	Stage.grip_hold(_kovaci, _kova, [Vector3(0, 0.02, -0.15), Vector3(0, 0.02, 0.15)], -1.0, 0.32, {"r": 0.02})


func _kova_bosalt() -> void:
	if not is_instance_valid(_kova):
		return
	var k := _kova
	var tw := k.create_tween()
	tw.tween_property(k, "rotation:z", deg_to_rad(115.0), 0.05 if Stage.fast() else 0.4)      # +z dönüşü: ağzı dışa (−x)
	tw.tween_interval(1.4)
	tw.tween_property(k, "rotation:z", 0.0, 0.4)
	tw.tween_callback(func():
		if is_instance_valid(_kovaci):
			Stage.grip_release(_kovaci)
			_kovaci.set_activity("")
			for e in _kovaci.find_children("*", "Node3D", true, false):
				if str(e.get_meta("esya_tur", "")) == "axe":
					(e as Node3D).visible = true
			_kovaci = null
		k.queue_free())
	# Su kovanın ağzından yüze ve göğse boşalır (yukarı yükselen beyaz buhar, sonra köpük topları görünüyordu)
	await get_tree().create_timer(0.02 if Stage.fast() else 0.22, false).timeout
	if not is_instance_valid(k):
		return
	var agiz := k.global_position - carrack.global_basis.x.normalized() * 0.16
	preload("res://scripts/level/bos_kap.gd").kur(k, 0.134, 0.13)
	var c := player.camera
	for i in 3:
		DON.su_savur(self, agiz + Vector3(0, -0.04 * i, 0), c.global_position + c.global_basis * Vector3([-0.12, 0.14, 0.0][i], [-0.1, -0.25, -0.5][i], -0.28), 0.5 + i * 0.12)


## Tırmanırken taşçının attığı taş Tolga'nın yanından geçer, kadırganın güvertesine düşer
func _yandan_tas(n: int, hz: float) -> void:
	var yer := carrack.to_global(Vector3(-SeaBattle.RAIL_X - 1.6, 0, hz + (1.25 if n == 2 else -1.15)))
	yer.y = galley.global_position.y + DECK
	var t: Node = _tascilar[n % _tascilar.size()]
	t.call("surdur")
	var sn := float(t.call("varis_sn", yer))
	t.call("at_simdi", yer)
	await get_tree().create_timer(sn, false).timeout
	if is_inside_tree():
		Audio.sfx("tas", -12.5, 1.07)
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
		Stage.oyuncu_don(player, sultan.global_position + Vector3(0, 1.8, 0), 0.7)
	hud.soz_akisi([["SPK_BALTA", "D29O_B_SHORE"]])
	if not Stage.fast():
		var yer := _sultan_yeri()
		if yer != Vector3.INF:
			await _guvertede_yuru(yer, sultan.global_position + Vector3(0, 1.8, 0))
	var target := Node3D.new()
	sultan.add_child(target)
	target.position = Vector3(0, 1.6, 0)
	var t := 0.0
	var girdi := false
	player.frozen = false
	# Hedef ve işaret makineyle birlikte açılır (makine kapalıyken "Tespit et" yazıyor, E bir şey yapmıyordu). İşaret Sultan'la birlikte suya iner, vizörde üstünü örtmez
	cam = TespitCam.new(player, hud, target, "siege29o")
	hud.add_child(cam)
	cam.max_dist = 80.0
	cam.cone_deg = 7.0
	cam.yakin = 0.22      # 49 m'deki atlı karede nokta kalıyordu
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
			hud.set_objective(tr("UI_OBJ29O_PHOTO"), sultan, 4.5)
			if not GameState.autotest:
				cam.sure = 40.0 - t      # at suda bu kadar kalır: kalan süre hedefin yanında sayılır
			cam.start()
		if not girdi and (SeaBattle.denizde(horse) or t > 8.0):      # atın ayağı suya değince
			girdi = true
			Vfx.splash(self, Vector3(horse.position.x, 0.1, horse.position.z - 1.0), 1.2)
			Audio.sfx_at("dalis", horse, 5.0, 0.93)      # atın suya girişi sessizdi
			hud.bark("SPK_FATIH", "D29O_F_SEA", 4.0)
			_ileri_hedef = 1.0      # "Yaklaşın!": iki kadırga gerçekten yaklaşır
	SeaBattle.ride_in(horse, 1.0)
	cam.stop()
	if _photo != "":
		GameState.bump_stat("horse_sea", 1, true)
	hud.set_objective("")
	await hud.soz_akisi([["SPK_TOLGA", "D29O_T_SULTAN"], ["SPK_NIHAT", "D29O_N_SULTAN"]])


## Sultan'ın direk, tente direği ya da ayaktaki biri örtmeden görüldüğü en yakın yer (kadırganın yereli). Durulan yer açıksa INF
## (direk tam önünde kalıyordu, tespit karesinde yalnız direk vardı)
func _sultan_yeri() -> Vector3:
	var su := galley.to_local(SeaBattle.SULTAN_TO + Vector3(0, 0, SeaBattle.world_shift))
	var kum := galley.to_local(sultan.global_position)
	var engel: Array = [[Vector3(0, 0, -3.0), 0.45]]      # direk
	for x: float in [-1.25, 1.25]:
		for z: float in [5.95, 8.85]:      # tentenin ayakları
			engel.append([Vector3(x, 0, z), 0.25])
	for p: Person in ([balta] as Array[Person]) + _azap:
		engel.append([galley.to_local(p.global_position), 0.5])
	var aday: Array = []
	for x: float in [-1.2, 1.2]:
		for z: float in [-2.0, -1.2, -0.4, 0.4, 1.2, 2.0]:
			aday.append(Vector3(x, DECK + 0.05, z))
	return preload("res://scripts/level/gorus_yeri.gd").bul(galley.to_local(player.global_position), [su, kum], engel, aday)


## 5. Güvertedeki tayfaya tüfek
func _gun() -> void:
	phase = "gun"
	if Stage.fast():
		player.face(balta.global_position + Vector3(0, 1.5, 0))
	else:
		Stage.oyuncu_don(player, balta.global_position + Vector3(0, 1.5, 0), 0.5)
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
	var crew: Array = _borda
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
		Stage.oyuncu_don(player, carrack.to_global(Vector3(-1.0, 10.5, -1.0)), 0.6)      # "Yelkenler kıpırdıyor"
	ruzgar.tween_method(func(k: float):
		for s in ships:
			SeaBattle.fill_sails(s, k), 0.0, 0.6, 5.0).set_trans(Tween.TRANS_SINE)
	await hud.soz_akisi([["SPK_TOLGA", "D29O_T_WIND"]])
	await get_tree().create_timer(0.05 if Stage.fast() else 1.0, false).timeout      # yelkenlerin dolduğu görülür
	player.frozen = true
	# Öğleden sonra ile akşam arası: kısa kart (0,3 sn'lik kararmayla gök kızarıyor, gemiler yer değiştiriyordu)
	await hud.fade_to(1.0, 1.0)
	ruzgar.kill()
	_gemici_dinlen()
	await hud.card([[tr("UI_CH29O_AKSAM"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	_ileri_hedef = 0.0
	_ileri = 0.0
	SeaBattle.ride_in(horse, 0.0)      # Sultan saatler sonra hâlâ göğsüne kadar suda durmaz: kumsalda, askerin önünde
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
	Audio.sfx("esinti", -4.5, 0.86)
	await hud.fade_to(0.0, 0.8)
	Audio.sfx("zincir", -6.0, 0.82)
	await hud.soz_akisi([["SPK_BALTA", "D29O_B_END"], ["SPK_TOLGA", "D29O_T_END", func(): balta.look_target = player], ["SPK_NIHAT", "D29O_N_END"]])
	while _giris < 5.0:              # sözleri geçen oyuncu da gemilerin zinciri aştığını görür
		await get_tree().process_frame
	player.frozen = true
	_outcome = "29O.1" if _tuttu else "29O.2"
	Siege.record(29, _photo, "SIEGE_NOTE_29O_1B" if _tuttu else "SIEGE_NOTE_29O_2")


## Dört geminin zincirden girişi (t: saniye)
func _gemiler(t: float) -> void:
	var k := smoothstep(0.0, 1.0, t / GIRIS_T)
	for i in ships.size():
		SeaBattle.fill_sails(ships[i], clampf(0.6 + t / 2.0, 0.0, 1.0))
		ships[i].global_position = (_giris_yer[i] as Vector3) + (YOL_SON - YOL_BAS) * k
	if _zincir:
		_zincir.position.y = -3.6 * smoothstep(0.3, 2.2, t)


func _process(delta: float) -> void:
	_t += delta
	_kadirgalar(delta)
	if is_instance_valid(_el_kanca):      # atılınca el iner, soğuma bitmeden yeni kancayla kalkar
		_el_kanca.set("hazir", phase in ["hooks", "fell"] and _hook_cd < 0.55 and not player.pinned)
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
		var yaw := galley.rotation.y
		_place(galley, _d)
		player.rotation.y += wrapf(galley.rotation.y - yaw, -PI, PI)      # oturan Tolga tekneyle birlikte döner (altında 135 derece dönüyordu)
		_seat()
	# Kürek başında sol el kürekte (kürek hayalet kürekçiyle kendi kendine çekiliyordu)
	var phs: Array = galley.get_meta("phantoms", []) if galley else []
	if phase != "climb":                 # tırmanışta iki el ipte (hold_both sol eli kendisi yazar)
		player.oar_hold(phs[0] if phase in ["intro", "row"] and not phs.is_empty() else null)
	SeaBattle.row_oars(galley, meter.phase if meter.enabled else fmod(_t * 0.3, 1.0), meter.enabled)
	if phase in ["hooks", "fell"] and not player.frozen:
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
		ok = ok and (_tutma >= TUT_SN or _hook_t >= HOOK_TIME) and _hooks.size() == hooks_caught      # iş ip tutarak biter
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
