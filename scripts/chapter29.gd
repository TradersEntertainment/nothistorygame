extends Node3D
## Bölüm 29 (Bizans tarafı) — Zincirin Önü (Tolga · 20 Nisan 1453, öğleden sonra, Haliç'in ağzının dışı).
##
## Üç Ceneviz gemisi ve imparatorluğun tahıl gemisi şehre erzak ve asker getirir. Rüzgâr kesilir; Osmanlı kadırgaları
## yüksek bordalı gemileri sarar, gemiler birbirine bağlanıp savaşır. Tolga Kaptan Cattaneo'nun karakasının
## güvertesindedir:
##   1. bordaya takılan kancaların iplerini kes (E basılı). Kesilmeyen ipten biri bordaya çıkar.
##   2. bordaya çıkanlarla güvertede kılıç (StoryDuel; çıkan kadar)
##   3. kadırgalardan atılan ateş çömlekleri: fıçıdan kovayı doldur, ateşe dök (her ateşe iki kova)
##   4. kıyı: Sultan atını denize sürer. Tespit karesi.
##   5. akşam rüzgârı: yelkenler dolar, gemiler zincirden içeri.
##   29.1 Gemi bütün girdi (en çok bir kişi bordaya çıktı, dövüş kaybedilmedi, ateş kalmadı) · 29.2 Gemi yaralı girdi
##   --autotest[=lose]   (varsayılan: 29.1; =lose: ipler kesilmez, ateş söndürülmez)

const HOOKS := 6
## Kancalar arası süre (sn): önce tek tek, sonra iki uçtan ikisi birden (hep aynı aralıkla geliyordu, ikinciden sonra karar kalmıyordu)
const KANCA_ARA := [3.2, 5.5, 5.5, 0.7, 7.5, 0.7]
## Kancaların yeri: taşçıların ortası (dördü adamın ayağının dibine takılıyor, kolu ve taşı ipi kapatıyordu)
const KANCA_Z := [1.65, -1.25, -4.15, 4.6, 1.65, -4.15]
const HOOK_LIFE := 9.0
const CUT_NEED := 0.6
const FIRES := 3
const FIRE_TIME := 45.0
const DECK := SeaBattle.CARRACK_DECK
const CLIMB := preload("res://scripts/npc/climb_anim.gd")
const Olay := preload("res://scripts/level/deniz_olay.gd")
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const ATIS_ONCE := 1.7               # kanca küpeşteye takılmadan bu kadar önce azap çevirip savurmaya başlar
const TIRMAN_T := 1.8                # ipin son saniyelerinde azap tırmanıyor (ip o anda kesilirse aşağı düşer)
const TIRMAN_SON := 4.5              # son çiftte adam daha erken görünür (ipin ömrü aynı)
const IT_NEED := 1.2                 # küpeşteye asılı kalanın ellerini söktürmek (E basılı)
const YOL_T := 9.0                   # Sultan kumsaldan suya: kaptan bağırırken yola çıkar, söz bitince suya varır
const HALAT_TAYFA := 3.0             # gemileri bağlayan iki halattan uzaktakini tayfa keser, öbürü oyuncuyu bekler
const RUZGAR_T := 4.5                # yelkenler göz önünde dolar
const FINAL_T := 12.0                # zincirin dışından içeri
const KASARA := 6.42                 # baş kasaranın güvertesi
const IsDurumu := preload("res://scripts/level/is_durumu.gd")
const DenizeDus := preload("res://scripts/level/denize_dus.gd")
## İskelede (kıyı tarafı) bordaya yanaşmış kadırga: bütün kancaların altında (karakanın yereli)
const BORDA := Vector3(-(SeaBattle.RAIL_X + SeaBattle.GALLEY_RAIL_X + 0.7), 0.0, 4.0)
## Çevredeki kadırgalar [yer, dönüş]: gövde, mahmuz ve kürekler ne gemilerin ne komşu kadırganın içinde (hesapla dizildi;
## rastgele dizilince üçü Ceneviz gemilerinin içinde kalıyordu). Kıyı tarafı açık: Sultan oradan görünür.
const CEVRE := [[Vector3(62.0, 0, 120.8), 3.56], [Vector3(68.4, 0, 108.5), 3.648], [Vector3(37.7, 0, 119.8), 4.381],
	[Vector3(85.4, 0, 111.4), 2.88], [Vector3(99.1, 0, 123.2), 2.758], [Vector3(100.9, 0, 185.6), 0.977], [Vector3(49.0, 0, 151.4), 4.765]]
## Final: gemiler zincirin (yerel x ≈ 113) hemen dışından Haliç'in içine (+x) yürür; geçtikleri kütükler suya iner
const YOL_BAS := Vector3(88.0, 0.0, 150.0)
const YOL_SON := Vector3(128.0, 0.0, 150.0)
const TAHIL_FINAL := Vector3(-11.0, 0.0, 4.0)      # tahıl gemisi iskelede, karakanın yanında girer
## Bordaya çıkanların kılığı (ipin ucunda görünenle güvertede dövüşen aynı kişi)
const CIKAN := [{"coat": Color("b3262d"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "beard": false},
	{"coat": Color("6a5040"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "beard": true},
	{"coat": Color("2f5fa8"), "pants": Color("e8e0d0"), "hat": "turban", "mustache": true, "beard": false}]
## Deniz yüzeyi: küpeşteden atılan suya gömülür (Melee)
var sea_y := 0.0

const YARIM := 0.29                  # yarım basamağın yüksekliği (m)

var walls: SeaWalls
var player: Player
var hud: Hud
var cam: TespitCam
var carrack: Node3D
var ships: Array[Node3D] = []
var captain: Person
var horse: Horse
var sultan: Person
var phase := "intro"
var _outcome := ""
var cut := 0
var spawned := 0
var _bot_look := ""
var boarders := 0
var _duel_won := true
var fires_left := 0
var _hooks: Dictionary = {}          # id -> {"node", "life", "stand", "z", "azap"}
var filo: Node3D                     # Osmanlı kadırgaları: finalde geride kalır
var tahil: Node3D                    # imparatorluğun tahıl gemisi
var _atan: Person                    # ateş çömleklerini atan azap (yanaşmış kadırgada)
var _kancaci: Array = []             # yanaşmış kadırgada kanca savuranlar (ilki _atan)
var _ucan := 0                       # havadaki kancalar
var _nis: Array = []                 # [Nisanci, hedef noktasını veren Callable]: iki yanın okçuları
var _asili: Array = []               # küpeşteye asılı azaplar (en çok üç; dövüşe bunlar girer): {"p", "ca", "z", "k", "duck", "ip"}
var _taslanan: Array = []            # dördüncüden sonrası: taşla düşürülür, dövüşe girmez
var _cikan_n := 0
var _taslar: Dictionary = {}         # taşçı -> elindeki taş
var _kovaci: Array = []              # elinde kova bekleyen tayfa
var _halat: Array = []               # yandaki gemiye bağlı halatlar: {"r", "p", "far", "rail", "post"}
var _halat_acik: Dictionary = {}     # id -> _halat kaydı (çözülmeyi bekleyen)
var _halat_n := 0                    # kesilen halat
var _basarb: Person                  # baş kasaradaki arbaletçi
var _bicak_kok: Node3D               # eldeki bıçağın modeli: kesilen ipte ileri geri gider
var _kanca_soz := 0                  # son "Kanca!" hangi kancadaydı
var _dovus := false                  # güvertede dövüş oldu
var _dokulen := 0                    # ateşe dökülen kovalar (oyuncu)
var _sn_kala := -1                   # ateşte kalan saniye (son 15 sn hedefte sayılır)
var _bekleyen: Dictionary = {}       # güverteden atılacak azaplar sırada
var _uguryor := false
var _yanan := 0                      # süre dolunca tayfanın söndüreceği ateşler
var _carry_c: Carry
var _fires: Dictionary = {}          # id -> {"node", "need"}
var _focus := ""
var _hold := 0.0
var carrying := ""
var _carry: Node3D
var _photo := ""
var _t := 0.0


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
	walls = SeaWalls.new()
	walls.bolum = "29"     # TAŞIMA 11: --eskisur seçimi (SurSet.eski_istendi)
	walls.in_world = true
	add_child(walls)
	SeaBattle.make_day(walls)
	_build()
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


# ================================================================ sahne

func _build() -> void:
	var d := Vector3(0, 0, 34) - SeaBattle.BATTLE
	var yaw := atan2(-d.x, -d.z)
	carrack = SeaBattle.carrack(self, SeaBattle.BATTLE, yaw, 8, 29)
	# Kancalar düşünce bağıran Cenevizli: güvertedeki tayfadan en yakını (kartta onun yüzü)
	for c: Node in carrack.get_meta("crew"):
		c.set_meta("spk", "SPK_GENOESE")
	ships.append(carrack)
	ships.append(SeaBattle.carrack(self, carrack.to_global(Vector3(7.4, 0, 1.5)), yaw + 0.04, 6, 30))
	ships.append(SeaBattle.carrack(self, carrack.to_global(Vector3(15.0, 0, -2.0)), yaw - 0.05, 6, 31))
	# Dördüncü gemi: imparatorluğun tahıl gemisi ("Dört gemi, yüz kadırga"), sancakta biraz geride
	tahil = SeaBattle.tahil_gemisi(self, carrack)
	ships.append(tahil)
	# Yandaki gemilerin askerleri dövüşe çağrılmaz: iki küpeşte arasından geçemiyor, yardımın yerini dolduruyorlardı
	for s: Node3D in ships.slice(1):
		s.set_meta("no_rally", true)
	filo = Node3D.new()
	filo.name = "Filo"
	add_child(filo)
	# İskele bordasında (kıyı tarafı) bir kadırga yanaşmış, ikincisi mahmuzunu baş omuzluğa dayamış (ikisi aynı hatta,
	# 11 m iç içeydi); çevrede daha fazlası
	var borda := SeaBattle.war_galley(filo, carrack.to_global(BORDA), yaw, true, true)
	_borda = borda
	for uc: Array in [[1.7, -10.1], [2.2, 9.05]]:      # döşemenin görünen baş ve kıç ucu katı değildi: atlayan tekneye gömülürdü
		SeaBattle._doseme(borda, Vector3(uc[0], 0.2, 1.2), Vector3(0, SeaBattle.GALLEY_DECK - 0.1, uc[1]))
	SeaBattle.bos_kurekleri_bagla(borda)
	SeaBattle.bos_kurekleri_bagla(SeaBattle.war_galley(filo, carrack.to_global(Vector3(-10.2, 0, -26.7)), yaw - 2.583, true, true))
	# Ateş çömleklerini atan azap: yanaşmış kadırganın orta yolunda, yüzü karakaya
	_atan = Person.new({"coat": Color("8a6a4a"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true})
	_atan.set_meta("no_talk", true)
	_atan.position = Vector3(0, SeaBattle.GALLEY_DECK, -6.2)
	_atan.rotation.y = PI * 0.5
	borda.add_child(_atan)
	_kancaci = [_atan]
	for k in 2:
		var kn := Person.new({"coat": [Color("6a4a3a"), Color("2f5fa8")][k], "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "beard": k == 1})
		kn.set_meta("no_talk", true)
		kn.position = Vector3(0, SeaBattle.GALLEY_DECK, [-9.0, -0.6][k])
		kn.rotation.y = PI * 0.5
		borda.add_child(kn)
		_kancaci.append(kn)
	_okcular(borda)
	var cevre: Array = []
	for i in CEVRE.size():
		cevre.append(SeaBattle.war_galley(filo, CEVRE[i][0], CEVRE[i][1], false, i % 2 == 0))
	SeaBattle.tayfa_kalabalik(filo, cevre)
	# Savaş basamağına çıkan yarım basamak: 57 cm'lik basamağa oyuncu çıkamıyor, kancayı atan kadırgayı küpeştenin üstünden
	# göremiyordu
	SeaBattle._doseme(carrack, Vector3(0.3, YARIM, 14.6), Vector3(-(SeaBattle.RAIL_X - 0.96), DECK + YARIM * 0.5, -0.3))
	var yb: Array = []
	for k in 3:
		var kz := -5.2 + k * 4.87
		yb.append([Vector3(0.31, 0.05, 4.84), Vector3(-(SeaBattle.RAIL_X - 0.96), DECK + YARIM - 0.025, kz), Color("8a6a48").darkened(0.06 * (k % 2))])
		yb.append([Vector3(0.05, YARIM - 0.05, 4.84), Vector3(-(SeaBattle.RAIL_X - 1.08), DECK + (YARIM - 0.05) * 0.5, kz), Color("74573a").darkened(0.06 * ((k + 1) % 2))])
	preload("res://scripts/level/mutfak.gd").kalaslar(carrack, yb)
	# Sancak yanında küpeştenin üstü kapalı: yandaki gemi bordaya yapışık, orada deniz yok. İskele açık: oradan atlayanı bekleyen
	# _kadirgada ve _dus'tur (iki yanda da görünmez duvar vardı)
	var w := Props.solid(carrack, Vector3(0.2, 2.4, 15.2), Vector3(SeaBattle.RAIL_X, SeaBattle.RAIL_TOP + 1.2, -0.3), Color.WHITE)
	w.get_child(0).visible = false
	w.set_meta("no_climb", true)
	_dus = DenizeDus.kur(self, player, hud, {"gemi": carrack, "su": sea_y, "yer": _cekme_yeri, "tayfa": _halatcilar, "tayfa_birak": _halatci_don,
		"disarida": func() -> bool: return carrack.to_local(player.global_position).y < DECK - 1.0,
		"suyol": _suyol, "aralik": 0.0, "soz_at": ["SPK_GENOESE", "D2_S_ROPE"], "soz_son": ["SPK_TOLGA", "D17_T_FELL"]})
	captain = Person.new({"coat": Color("2a3a6a"), "pants": Color("2a2226"), "hat": "berretta", "beard": true, "mustache": true,
		"skin": Color("dcae88"), "face": {"nose": "long", "brow": 1.1}})
	captain.set_meta("spk", "SPK_CATTANEO")
	captain.position = Vector3(0.6, DECK, 5.6)
	captain.rotation.y = PI
	carrack.add_child(captain)
	captain.look_target = player
	# Su fıçısı (ana direğin dibinde)
	preload("res://scripts/level/mutfak.gd").su_ficisi(carrack, Vector3(1.2, DECK, 2.6), 0.45, 1.0)
	Props.interactable(carrack, "barrel", Vector3(1.2, 1.4, 1.2), Vector3(1.2, DECK + 0.7, 2.6))
	_fici_suyu(Vector3(1.2, DECK + 0.97, 2.6), 0.375)
	var sh := SeaBattle.shore(self)
	horse = sh["horse"]
	sultan = sh["sultan"]
	_crew_jobs()


## Fıçının suyu: koyu, kıpırtılı yüz; ağzın gölgesi kenarda koyulaşır, güneş yanında derinleşir (düz yeşil bir daireydi)
func _fici_suyu(p: Vector3, r: float) -> void:
	var eski := carrack.get_node_or_null("Su") as Node3D
	if eski:
		eski.visible = false
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const S := 28
	const YOL := [0.0, 0.45, 0.7, 0.88, 1.0]
	for h in YOL.size():
		for k in S + 1:
			var a := TAU * k / S
			var kiyi := smoothstep(0.35, 1.0, float(YOL[h]))
			var golge := kiyi * (0.62 + 0.3 * cos(a - 0.7))
			st.set_color(Color("2b4144").lerp(Color("080d0e"), clampf(golge, 0.0, 1.0)))
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(cos(a), sin(a)) * r * float(YOL[h]) * 1.6)
			st.add_vertex(Vector3(cos(a), 0, sin(a)) * r * float(YOL[h]))
	for h in YOL.size() - 1:
		for k in S:
			var q := h * (S + 1) + k
			for i: int in [q, q + S + 1, q + 1, q + 1, q + S + 1, q + S + 2]:
				st.add_index(i)
	st.generate_tangents()
	var nz := FastNoiseLite.new()
	nz.frequency = 0.035
	nz.fractal_octaves = 2
	var doku := NoiseTexture2D.new()
	doku.width = 128
	doku.height = 128
	doku.seamless = true
	doku.as_normal_map = true
	doku.bump_strength = 5.0
	doku.noise = nz
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.3      # parlakken göğü yansıtıp uzaktan beyaz kapak gibi duruyordu
	m.metallic_specular = 0.22
	m.normal_enabled = true
	m.normal_scale = 0.28
	m.normal_texture = doku
	var su := MeshInstance3D.new()
	su.name = "FiciSuyu"
	su.mesh = st.commit()
	su.material_override = m
	su.position = p
	su.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	carrack.add_child(su)
	su.create_tween().set_loops().tween_property(m, "uv1_offset", Vector3(1, 1, 0), 14.0).from(Vector3.ZERO)


## Savaşın iki yanı da görünür biçimde atar: yakın iki kadırganın okçusu bordaya ve güverteye, kasaralardaki iki Ceneviz arbaletçisi
## kadırgalara (güvertede kimse kimseye atmıyordu). Oklar tayfanın yanına, küpeşteye ve yelkenin dibine saplanır; oyuncudan 2,5 m
## uzağa düşer.
func _okcular(borda: Node3D) -> void:
	var dusman: Array = []
	for y: Vector3 in [Vector3(0.0, SeaBattle.GALLEY_DECK, 8.6), Vector3(-0.35, SeaBattle.GALLEY_DECK, 3.4)]:
		var o := Person.new({"coat": [Color("8a6a4a"), Color("b3262d")][dusman.size()], "pants": Color("e8e0d0"), "hat": ["azap", "bork"][dusman.size()], "mustache": true})
		o.set_meta("no_talk", true)
		borda.add_child(o)
		o.position = y
		o.rotation.y = PI * 0.5
		dusman.append(o)
	for o: Person in dusman:
		_nis.append([Nisanci.tak(o, player, {"silah": "yay", "pay": 0.0, "hasar": 0.0, "bekle": Vector2(4.0, 8.0), "yurur": false}), _guverte_nokta])
	for k in 2:
		var g := Person.new({"coat": [Color("8a8e96"), Color("6a2a24")][k], "pants": Color("2a2226"), "hat": "helm", "mustache": true, "beard": k == 0})
		g.set_meta("gderi_tip", "ceneviz_asker")
		g.set_meta("no_talk", true)
		g.set_meta("no_rally", true)
		carrack.add_child(g)
		g.position = [Vector3(-1.75, 6.42, -9.3), Vector3(-1.75, 7.12, 9.2)][k]
		g.rotation.y = -PI * 0.5
		if k == 0:
			_basarb = g
		_nis.append([Nisanci.tak(g, player, {"silah": "arbalet", "pay": 0.0, "hasar": 0.0, "bekle": Vector2(4.0, 8.0), "yurur": false}), _kadirga_nokta])
	for c: Node in carrack.get_meta("crew"):
		if c is Person:
			DostTepki.tak(c as Person, player)
	_ok_dongusu()


func _guverte_nokta() -> Vector3:
	for d in 6:
		var p := _deck(Vector3(randf_range(-3.0, 2.0), 0.02, randf_range(-6.0, 6.0)))
		if p.distance_to(player.global_position) > 2.5:
			return p
	return Vector3.INF


func _kadirga_nokta() -> Vector3:
	var b: Array = CEVRE[[0, 6][randi() % 2]]
	if randf() < 0.5:
		return carrack.to_global(BORDA + Vector3(randf_range(-0.8, 0.8), SeaBattle.GALLEY_DECK, randf_range(5.0, 9.0)))
	return (b[0] as Vector3) + Vector3(randf_range(-1.5, 1.5), SeaBattle.GALLEY_DECK, randf_range(-4.0, 4.0))


func _ok_dongusu() -> void:
	var i := 0
	while is_inside_tree() and phase != "cast" and phase != "wind":
		await get_tree().create_timer(randf_range(1.6, 3.2), false).timeout
		if not is_inside_tree():
			return
		if (phase in ["hooks", "fire", "sultan"] or (phase == "intro" and not player.frozen)) and not Stage.fast():
			var n: Node = _nis[i % _nis.size()][0]
			var y: Vector3 = (_nis[i % _nis.size()][1] as Callable).call()
			if is_instance_valid(n) and y != Vector3.INF:
				n.call("at_simdi", y)
		i += 1
	for n: Array in _nis:
		if is_instance_valid(n[0]):
			(n[0] as Node).call("dur")


func _deck(local: Vector3) -> Vector3:
	return carrack.to_global(local + Vector3(0, DECK, 0))


## Güvertedeki tayfa iş başında (yayma P3: savaşın ortasında kollar yanda dikiliyorlardı). İskele (kadırgalar) yanında:
## taş atanlar — taşı iki eliyle tutar, aralıklarla küpeşteden aşağıdaki kadırganın güvertesine atar, ayağının dibindeki
## yığından yenisini alır. Sancak yanında: ikisi yandaki Ceneviz gemisine bağlanan halatı çeker (gemiler birbirine
## bağlanmıştı), ikisi elinde kova bekler.
func _crew_jobs() -> void:
	var ship2: Node3D = ships[1] if ships.size() > 1 else null
	var piles := Dressing.new(2929)          # babalar tek ağda (çizim çağrısı artmasın)
	var tas: Array = []      # atılacak safra taşları: kırık, köşeli (yan yana üç düzgün küreydi, biri ayağın içindeydi)
	for c: Node in carrack.get_meta("crew"):
		var p := c as Person
		if p == null:
			continue
		var sx := signf(p.position.x)
		var z := p.position.z
		if sx < 0.0:
			# Ayağının yanında (basamakta) küçük yığın: altta beş, üstte iki taş
			for k in 7:
				var ust := k >= 5
				tas.append([Vector3(p.position.x + (0.1 if ust else 0.0) + 0.21 * (k % 2), p.position.y + (0.13 if ust else 0.0), z + 0.52 + (0.12 + 0.2 * (k - 5) if ust else 0.19 * (k / 2)) + 0.03 * sin(k * 2.7)), 0.19 - 0.012 * (k % 3), false])
			p.set_meta("tas_yeri", p.position)
			_stone_loop(p)
		elif ship2 and int(round((z + 5.6) / 2.9)) % 2 == 1:
			# Halat: yandaki geminin iskele küpeştesinden bizim küpeştenin üstünden ellere, oradan güvertedeki babaya
			# (yayma P3 düzeltme turu: ip kollar yana açık tutuluyordu, ucu bacağın arkasında bitiyordu). Tayfa küpeşteye
			# dönük; ip gövdesinin sağ yanından geçer (iki el ipte, biri önde biri belde): içeriden, sırttan bakınca eller
			# ve ip gövdenin yanında görünür. İpin ucu basamağın dibindeki babaya sarılır, artanı babanın yanında kangal.
			var far_pt := carrack.to_local(ship2.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP - 0.1, z - 1.5)))
			var side := 0.24            # tayfanın sağı (+z: küpeşteye, +x'e dönük kişinin sağı)
			var rail := Vector3(SeaBattle.RAIL_X + 0.02, SeaBattle.RAIL_TOP + 0.04, z + side)
			var hy := p.position.y + 0.98
			var hr := Vector3(p.position.x + 0.36, hy + 0.08, z + side)          # öndeki el (sağ)
			var hl := Vector3(p.position.x + 0.02, hy - 0.06, z + side + 0.02)   # belindeki el (sol)
			var post := Vector3(SeaBattle.RAIL_X - 1.12, SeaBattle.CARRACK_DECK, z + side + 0.1)       # baba: basamağın dibinde
			var post_top := post + Vector3(0, 0.46, 0)
			piles.cyl(0.09, 0.5, post + Vector3(0, 0.25, 0), Color("5a3e26"), Vector3.ZERO, 8)
			piles.cyl(0.035, 0.34, post_top - Vector3(0, 0.08, 0), Color("6a4a2c"), Vector3(0, 0, 90), 6)      # babanın çaprazı
			var pts: Array = Stage.sag_points(far_pt, rail, 0.02, 4)
			pts.append_array([hr, hl])
			pts.append_array(Stage.sag_points(hl, post_top + Vector3(0.05, 0.0, 0.0), 0.04, 3).slice(1))
			# Babaya bir tur (sarılı), ucu babanın dibindeki kangala
			for k in 5:
				var a := TAU * k / 4.0 + PI * 0.5
				pts.append(post_top + Vector3(cos(a) * 0.11, -0.03 - k * 0.025, sin(a) * 0.11))
			var coil := post + Vector3(-0.42, 0.0, 0.12)
			pts.append(post + Vector3(-0.12, 0.04, 0.08))
			pts.append(coil + Vector3(0.2, 0.05, 0.0))
			var r := Stage.rope(carrack, pts[0], pts[1], 0.0, 0.024)
			Stage.rope_to(r, pts)
			Stage.rope_coil(carrack, coil, 0.24, 3.0, 0.024)
			Stage.grip_hold(p, carrack, [hl, hr], -1.0, -0.12, {"r": 0.024})      # geriye yaslanıp çeker
			_halat.append({"r": r, "p": p, "far": far_pt, "rail": rail, "post": post_top})
		else:
			p.give_tool("bucket")
			_kovaci.append(p)
	piles.build(carrack)
	var tr2 := RandomNumberGenerator.new()
	tr2.seed = 2930
	preload("res://scripts/level/moloz.gd").serp(carrack, tas, tr2, "AtmaTasi")


## Taş atan: taşı göğsünde iki eliyle tutar; 4-7 sn'de bir küpeşteden aşağıdaki kadırganın güvertesine atar (toz, gümbürtü),
## bir an sonra yığından yenisini alır. Küpeşteye asılı bir azap varsa taşı ona atar. Güvertede dövüş sürerken taş
## elinde bekler; yardıma çağrılan ("yardim") işi bırakır. Akşam rüzgârında (gemi yola çıkınca) durur.
func _stone_loop(p: Person) -> void:
	await get_tree().create_timer(randf_range(0.5, 4.0), false).timeout
	while is_instance_valid(p) and phase != "wind" and is_inside_tree() and not p.has_meta("yardim"):
		var st := EsyaModel.tas(p, 0.15, Vector3(0, 1.12, 0.36), Vector3(1.0, 0.8, 0.9), Color("4a4640"))
		Props.strip_outlines(st)
		Stage.grip_hold(p, p, [Vector3(-0.15, 1.1, 0.34), Vector3(0.15, 1.1, 0.34)], -1.0, 0.0, {"top": true})
		_taslar[p] = st
		await get_tree().create_timer(randf_range(4.0, 7.0), false).timeout
		while is_instance_valid(p) and is_instance_valid(st) and not p.has_meta("yardim") and (phase == "duel" or p.position.x > -2.2):
			await get_tree().process_frame
		if not is_instance_valid(p) or not is_instance_valid(st) or p.has_meta("yardim"):
			return
		_taslar.erase(p)
		Stage.grip_release(p)
		var from := st.global_position
		var hz := p.position.z + randf_range(-0.6, 0.6)
		for az: Dictionary in _asili + _taslanan:
			if absf(float(az["z"]) - p.position.z) < 3.2 and str(az.get("id", "")) != _focus:      # oyuncu ellerini sökerken başını sokmaz
				hz = float(az["z"])
				az["duck"] = 1.0               # taş başının üstünden geçer: siner
				break
		var land := carrack.to_global(Vector3(-(SeaBattle.RAIL_X + 1.6), SeaBattle.GALLEY_DECK + 0.12, hz))
		st.reparent(self)
		var tw := st.create_tween()
		tw.tween_method(func(k: float):
			if is_instance_valid(st):
				st.global_position = from.lerp(land, k * k) + Vector3(0, sin(k * PI) * 0.35, 0), 0.0, 1.0, 0.75)
		tw.tween_callback(func():
			if is_instance_valid(st):
				Audio.sfx("tas", -20.5, 1.10)
				get_tree().create_timer(5.0, false).timeout.connect(st.queue_free))      # güvertede kalır, sonra silinir
		await get_tree().create_timer(randf_range(1.2, 2.0), false).timeout


## Eldeki taşlar yığına bırakılır (kimse: hepsi)
func _tas_birak(kimse: Person = null) -> void:
	for p in _taslar.keys():
		if kimse != null and p != kimse:
			continue
		if is_instance_valid(p):
			Stage.grip_release(p)
		if is_instance_valid(_taslar[p]):
			_taslar[p].queue_free()
		_taslar.erase(p)


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH29_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH29_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	Audio.ambience("amb_sea_battle")      # Haliç'in ağzında çarpışma: kürek, dalga, uzak top
	player.global_position = _deck(Vector3(-1.0, 0.05, 3.4))
	player.face(captain.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık (hiç açılmıyordu; kova havada asılıydı)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# Nihat'ı ve kaptanı güvertede serbestken dinler: küpeşteden kadırgalara bakabilir (açılış 27 sn kilitliydi)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ29_KUPESTE"), _deck(Vector3(-SeaBattle.RAIL_X + 0.7, 1.2, 0.4)))
	hud.say_chain([["SPK_NIHAT", "D29_N_01"], ["SPK_CATTANEO", "D29_C_01"], ["SPK_TOLGA", "D29_T_01"]])
	var vardi := false
	while hud.chain_busy():
		if not vardi and _kupestede():
			vardi = true
			hud.set_objective("")          # söyleneni yaptı: işaret kalkar, aşağıdaki kadırgayı seyreder
		await get_tree().process_frame
	# "Takılan her ipi kes" sözü sürerken ilk kanca gelir (söz bitene dek küpeştede boş bekleniyordu)
	hud.soz_akisi([["SPK_CATTANEO", "D29_C_02"]], {"is": true})
	await _hooks_phase()
	if not _asili.is_empty():
		await _board_fight()
	await _fire_phase()
	await _sultan()
	await _wind()
	await _end_chapter()


## Oyuncu kıyı tarafındaki küpeştede mi (savaş basamağının dibi)
func _kupestede() -> bool:
	return carrack.to_local(player.global_position).x < -(SeaBattle.RAIL_X - 1.5)


## 1. Kancalar: iskele küpeştesine kanca takılır; ipi kesilmezse (HOOK_LIFE) biri bordaya çıkar.
func _hooks_phase() -> void:
	phase = "hooks"
	player.frozen = false
	var next: float = 1.0 if Stage.fast() else KANCA_ARA[0]
	_update_objective()
	_tasci_diz()
	while spawned < HOOKS or not _hooks.is_empty() or _ucan > 0:
		await get_tree().process_frame
		if get_tree().paused:           # duraklatmada ip ömrü dolmaz, kimse bordaya çıkmaz
			continue
		var dt := get_process_delta_time()
		next -= dt
		if spawned < HOOKS and next <= (0.0 if Stage.fast() else ATIS_ONCE) and _hooks.size() + _ucan < 3:
			_spawn_hook()
			if spawned < HOOKS:
				next = maxf(next, 0.0) + float(KANCA_ARA[spawned])
		for id in _hooks.keys():
			var h: Dictionary = _hooks[id]
			h["life"] = float(h["life"]) - dt
			var tir: float = h["tirman"]
			if float(h["life"]) < tir:      # ipin ucundaki azap tırmanıyor
				if not h.has("azap"):
					h["azap"] = _azap_cikar(float(h["z"]))
				h["azap"]["k_yol"] = lerpf(1.0, 0.25, clampf(float(h["life"]) / tir, 0.0, 1.0))
			if float(h["life"]) <= 0.0:
				_board(id)
		if GameState.autotest and GameState.autotest_variant != "lose" and not _hooks.is_empty():
			# Bot en eski kancaya gider ve keser. Keseceği kancaya bakar (oyuncu E'ye basmak için ona bakmak zorunda;
			# bot bakmadan kesiyordu, kancalı ip oynanış karesine hiç girmiyordu). Yolu ve zamanlaması aynı.
			var id: String = _hooks.keys()[0]
			if _bot_look != id:
				_bot_look = id
				player.face((_hooks[id]["node"] as Node3D).global_position + Vector3(0, -0.15, 0))
			if float(_hooks[id]["life"]) < HOOK_LIFE - 1.5:
				player.global_position = Person.clear_spot(get_tree(), _hooks[id]["stand"], null, 0.5)    # güvertedeki topun, fıçının içine değil
				_cut(id)
	await _dus.guvertede()
	player.frozen = true
	player.hand_tuck = false
	_hold = 0.0
	hud.set_prompt("")
	hud.set_chase("", 0.0)
	hud.set_objective("")
	_tasci_diz(false)
	for az: Dictionary in _asili:
		if is_instance_valid(az.get("kutu")):
			az["kutu"].queue_free()


func _spawn_hook() -> void:
	spawned += 1
	var id := "hook_%d" % spawned
	var sira := spawned
	var z: float = KANCA_Z[(spawned - 1) % KANCA_Z.size()]
	var top := _deck(Vector3(-SeaBattle.RAIL_X - 0.1, SeaBattle.RAIL_TOP - DECK, z))
	var bottom := carrack.to_global(Vector3(-(SeaBattle.RAIL_X + 0.72), SeaBattle.GALLEY_DECK + 0.56, z))      # kadırganın iç küpeştesi
	# Kancayı aşağıdaki kadırgadan bir azap çevirip savurur; ip elinden uzar (kanca küpeştede kendiliğinden beliriyordu)
	if not Stage.fast():
		var at: Person = null
		for q: Person in _kancaci:
			if not q.has_meta("atiyor") and (at == null or q.global_position.distance_to(bottom) < at.global_position.distance_to(bottom)):
				at = q
		if at == null:
			at = _kancaci[0]
		_ucan += 1
		at.set_meta("atiyor", true)
		await Olay.kanca_at(self, at, top, 0.95)
		_ucan -= 1
		if is_instance_valid(at):
			at.remove_meta("atiyor")
		if phase != "hooks" or not is_inside_tree():
			return
	DostTepki.tehdit(get_tree(), top, "tas")
	# Burgulu ip, kadırganın küpeştesine bağlı (yayma P3). Kanca küpeştenin üstüne oturur, ipin düğümü ve gergin
	# parçası küpeştenin üstünden geçer: kesmeye gelen oyuncu (küpeştenin 1 m içi) ipi görür
	var n := SeaBattle.hook_line(self, top, bottom, 0.06, carrack.global_transform.basis.x * 0.22)
	Props.interactable(n, id, Vector3(1.0, 1.4, 1.0), Vector3(0.6, -0.4, 0)).global_position = top + carrack.global_transform.basis.x * 0.6 - Vector3(0, 0.4, 0)
	# Aynı ip aşağıdan da kesilir: kadırganın güvertesinden ya da iki geminin arasındaki sudan
	var alt := Props.interactable(n, id, Vector3(0.7, 1.3, 0.7), Vector3.ZERO)
	alt.global_position = bottom.lerp(top, 0.2)
	_hooks[id] = {"node": n, "alt": alt, "life": HOOK_LIFE, "z": z, "stand": _deck(Vector3(-SeaBattle.RAIL_X + 1.0, 0.05, z)),
		"tirman": TIRMAN_SON if sira > 4 else TIRMAN_T}
	Audio.sfx("kanca", -4.5, 1.18)
	_ipe_bak(n, z)
	# İki kancada bir seslenilir (altısında da aynı söz); kaptan konuşurken onun sözü yeter
	if _kanca_soz == 0 or sira - _kanca_soz >= 2:
		if not hud.chain_busy():
			_kanca_soz = sira
			hud.bark("SPK_GENOESE", "D29_S_HOOK", 2.0)
	_update_objective()


## Yanındaki iki taşçı takılan ipe bakar (ip yerinde durdukça)
func _ipe_bak(n: Node3D, z: float) -> void:
	for c: Node in carrack.get_meta("crew"):
		var p := c as Person
		if p != null and p.position.x < 0.0 and absf(p.position.z - z) < 1.9:
			p.look_target = n
	_tasci_diz()


## Taşçılar takılı iplere ve asılı azaba gelen oyuncuya yer açar (kolu ve taşı kadrajın üçte birini kapatıyordu): küpeştede
## bütün iplerden 1,9 m uzaktaki en yakın boşluğa geçer; iki ipin arasında kalan basamaktan güverteye iner. İp kesilince döner.
func _tasci_diz(ipler := true) -> void:
	if Stage.fast():
		return
	var ip: Array[float] = []
	if ipler:
		for id: String in _hooks:
			ip.append(float(_hooks[id]["z"]))
		for az: Dictionary in _asili + _taslanan:
			ip.append(float(az["z"]))
	var oz := carrack.to_local(player.global_position).z if ipler and _kupestede() else INF      # küpeştede duran oyuncunun dibi de boş kalır
	var dolu: Array[float] = []
	for c: Node in carrack.get_meta("crew"):
		var p := c as Person
		if p == null or not p.has_meta("tas_yeri") or p.has_meta("yardim"):
			continue
		var ev: Vector3 = p.get_meta("tas_yeri")
		var yer := Vector3(-1.35, 0, ev.z)
		for k in 25:
			var z := ev.z + (0.2 * ceilf(k * 0.5)) * (1.0 if k % 2 == 1 else -1.0)
			if z > -6.95 and z < 6.4 and absf(oz - z) > 1.3 and ip.all(func(q: float) -> bool: return absf(q - z) > 1.9) and dolu.all(func(q: float) -> bool: return absf(q - z) > 0.85):
				yer = Vector3(ev.x, 0, z)
				break
		dolu.append(yer.z)
		if Vector2(p.position.x - yer.x, p.position.z - yer.z).length() > 0.25:
			_kay(p, yer)


func _kay(p: Person, yer: Vector3) -> void:
	var eski = p.get_meta("kay") if p.has_meta("kay") else null
	if eski is Tween and (eski as Tween).is_valid():
		(eski as Tween).kill()
	var a := p.position
	var v := yer - a
	v.y = 0.0
	var tw := p.create_tween()
	p.set_meta("kay", tw)
	tw.tween_property(p, "rotation:y", p.rotation.y + wrapf(atan2(v.x, v.z) - p.rotation.y, -PI, PI), 0.2)
	tw.tween_method(func(k: float):
		if Stage.dovuste(p):      # yolda dövüşe kalktı
			tw.kill()
			return
		var q := carrack.to_global(Vector3(lerpf(a.x, yer.x, k), 0, lerpf(a.z, yer.z, k)))
		p.global_position = Vector3(q.x, _guverte_y(q.x, q.z), q.z), 0.0, 1.0, maxf(v.length() / 1.8, 0.2))
	tw.tween_callback(func(): p.create_tween().tween_property(p, "rotation:y", p.rotation.y + wrapf(-PI * 0.5 - p.rotation.y, -PI, PI), 0.25))


func _update_objective() -> void:
	if phase == "hooks":
		var look := Vector3.INF
		var oteki: Array = []          # ikinci ip de işaretli
		for id: String in _hooks:
			var kp: Vector3 = (_hooks[id]["node"] as Node3D).global_position
			if look == Vector3.INF:
				look = kp
			else:
				oteki.append([kp, "", 1.6])
		hud.set_objective(tr("UI_OBJ29_HOOKS") % [cut, HOOKS], look if look != Vector3.INF else null, 1.6, oteki)
	elif phase == "fire":
		# Kova boşken işaret su fıçısında, doluyken ateşte (hep ateşi gösteriyordu, fıçı işaretsizdi)
		var look2: Variant = null
		if carrying != "water":
			look2 = hud.spot("barrel")
		elif not _fires.is_empty():
			look2 = (_fires[_fires.keys()[0]]["node"] as Node3D).global_position
		var yazi := tr("UI_OBJ29_FIRE") % fires_left
		hud.set_objective(yazi if _sn_kala < 0 else "%s · ⏱ %d" % [yazi, _sn_kala], look2)


func _cut(id: String) -> void:
	if not _hooks.has(id):
		return
	var n: Node3D = _hooks[id]["node"]
	if _hooks[id].has("azap"):
		_dusur(_hooks[id]["azap"])
	_hooks.erase(id)
	cut += 1
	Audio.sfx("balta", -5.0, 0.93)
	_tasci_diz()
	SeaBattle.cut_hook(n, sea_y)       # kopan ip kadırgadan sarkar, kanca suya düşer (yayma P3; anında siliniyordu)
	for c: Node in carrack.get_meta("crew"):
		if c is Person and (c as Person).look_target == n:
			(c as Person).look_target = null
	_hold = 0.0
	hud.set_chase("", 0.0)
	hud.set_prompt("")
	_update_objective()


## Kesilmeyen ipten bir azap bordaya çıkar: küpeşteye asılı kalır, taşçılar onu dövüş başlayana dek oyalar (ip de adam
## da o anda yok oluyordu). Dövüş en çok üç kişi: dördüncüden sonrası taşla aşağı düşürülür.
func _board(id: String) -> void:
	var n: Node3D = _hooks[id]["node"]
	var az: Dictionary = _hooks[id].get("azap", {})
	_hooks.erase(id)
	boarders += 1
	for ch in n.get_children():
		if ch is StaticBody3D:
			ch.queue_free()             # ip artık kesilmez
	if not az.is_empty():
		az["ip"] = n
		az["k_yol"] = 1.0
		if boarders <= 3:
			_asili.append(az)
			# Asılı kalan adama dokunulabilir: ellerini söktüren onu düşürür (sayılmış kalır, güvertede bir kişi eksik dövüşür)
			az["id"] = "azap_%d" % boarders
			az["kutu"] = Props.is_kutusu(carrack, az["id"], Vector3(1.0, 1.5, 1.0), Vector3(-(SeaBattle.RAIL_X - 0.3), SeaBattle.RAIL_TOP + 0.05, float(az["z"])))
		else:
			_tasla_dusur(az)
	hud.bark("SPK_CATTANEO", "D29_C_BOARD", 2.5)
	Audio.stinger("warn", -8.0)
	_update_objective()


## Asılı azabın elleri küpeşteden söktürüldü: ipiyle birlikte aşağıdaki kadırgaya düşer
func _it(id: String) -> void:
	for az: Dictionary in _asili:
		if az.get("id", "") == id:
			_asili.erase(az)
			if is_instance_valid(az["kutu"]):
				az["kutu"].queue_free()
			Audio.sfx("darbe", -14.0, 1.18)
			_dusur(az)
			SeaBattle.cut_hook(az["ip"], sea_y)
			_tasci_diz()
			break
	_hold = 0.0
	hud.set_chase("", 0.0)
	hud.set_prompt("")


func _asili_mi(id: String) -> bool:
	for az: Dictionary in _asili:
		if az.get("id", "") == id:
			return true
	return false


## İpin ucunda tırmanan azap: gövdesi küpeştenin dışında; tepede elleri küpeştenin üstünde, başı ve omuzları görünür
func _azap_cikar(z: float) -> Dictionary:
	var k := _cikan_n % CIKAN.size()
	_cikan_n += 1
	var p := Person.new((CIKAN[k] as Dictionary).duplicate())
	for m: String in ["no_talk", "climber", "no_audit", "no_rally"]:
		p.set_meta(m, true)
	add_child(p)
	p.global_position = carrack.to_global(Vector3(-(SeaBattle.RAIL_X + 0.6), SeaBattle.GALLEY_DECK, z))
	var out := -carrack.global_transform.basis.x.normalized()
	var ca: Node = CLIMB.attach(p, null, 0.0, "")
	var ust := _borda_ust(z)      # eller kaplamanın içinden çıkmasın
	var dip := carrack.to_global(Vector3(-(SeaBattle.RAIL_X + 0.7), SeaBattle.GALLEY_DECK, z))
	var tepe := carrack.to_global(Vector3(-(SeaBattle.RAIL_X + 0.2), ust + 0.06, z))
	ca.set_line(dip, tepe, out, fposmod(dip.distance_to(tepe) - 0.06, 0.36) + 0.001, 0.36, 0.5)      # en üst tutuş küpeştenin üstü
	var az := {"p": p, "ca": ca, "z": z, "k": k, "duck": 0.0, "k_yol": 0.25, "cek": 0.0}
	# Küpeşteye varırken bacakları aşağı sallanır (basamakta gibi bükülü dizi ve kaftanı bordadan güverteye taşıyordu)
	var rg: Rig = p.rig
	var tw := ca.create_tween().set_loops()      # tırmanış bitince (ca silinince) kendiliğinden durur
	tw.tween_method(func(_t: float):
		if not is_instance_valid(p) or not is_instance_valid(ca) or ca.state == "off":
			return
		var w := smoothstep(0.5, 0.8, float(az["k_yol"]))
		for b: Array in [[rg.leg_l, rg.knee_l, 0.14, 0.3], [rg.leg_r, rg.knee_r, 0.06, 0.5]]:
			if b[0] and b[1]:
				(b[0] as Node3D).quaternion = (b[0] as Node3D).quaternion.slerp(Quaternion.from_euler(Vector3(b[2], 0, 0)), w)
				(b[1] as Node3D).quaternion = (b[1] as Node3D).quaternion.slerp(Quaternion.from_euler(Vector3(b[3], 0, 0)), w), 0.0, 1.0, 1.0)
	return az


func _azap_kos(delta: float) -> void:
	var hepsi := _asili + _taslanan
	for id in _hooks:
		if _hooks[id].has("azap"):
			hepsi.append(_hooks[id]["azap"])
	for az: Dictionary in hepsi:
		var ca = az["ca"]
		if not is_instance_valid(ca):
			continue
		az["duck"] = move_toward(float(az["duck"]), 0.0, delta * 0.7)
		if _focus != "" and str(az.get("id", "")) == _focus:      # oyuncu ellerini söküyor: elleri küpeştede kalır
			az["duck"] = minf(float(az["duck"]), 0.18)
		var sin_ := smoothstep(0.0, 0.5, float(az["duck"]))
		ca.follow_frac(float(az["k_yol"]) - 0.22 * sin_)
		# Tepede iki eli küpeştede, kendini çeker (0,2'nin üstünde el sallar: ClimbAnim.peek)
		az["cek"] = move_toward(float(az["cek"]), 0.19 if float(az["k_yol"]) >= 1.0 and sin_ < 0.05 else 0.0, delta * 0.5)
		ca.peek = az["cek"]


## İpi kesilen ya da taş yiyen azap aşağıdaki kadırgaya düşer
func _dusur(az: Dictionary) -> void:
	var p = az["p"]
	if not is_instance_valid(p):
		return
	if is_instance_valid(az["ca"]):
		az["ca"].release(true, "fall")
	Audio.sfx_at("fall_scream", p, -8.0)
	var from: Vector3 = p.global_position
	var to := carrack.to_global(Vector3(-(SeaBattle.RAIL_X + 1.7), SeaBattle.GALLEY_DECK, float(az["z"])))
	var tw: Tween = p.create_tween()
	tw.tween_method(func(t: float):
		if is_instance_valid(p):
			p.global_position = Vector3(lerpf(from.x, to.x, t), lerpf(from.y, to.y, t * t), lerpf(from.z, to.z, t))
			p.rotation.x = -t * 1.3, 0.0, 1.0, 0.05 if Stage.fast() else 0.9)
	tw.tween_callback(func():
		Audio.sfx("dus_govde", -15.0)
		if is_instance_valid(p):
			p.queue_free())


func _tasla_dusur(az: Dictionary) -> void:
	_taslanan.append(az)            # _asili'ye giremez: dövüş 3 yerine 4-5 kişiyle başlıyordu
	await get_tree().create_timer(1.4, false).timeout
	_taslanan.erase(az)
	Audio.sfx("darbe", -10.5, 1.10)
	_dusur(az)
	SeaBattle.cut_hook(az["ip"], sea_y)


# ================================================================ küpeşteden aşağı

var _dus: Node                       # level/denize_dus.gd: suya düşeni tayfa halatla çeker
var _borda: Node3D                   # iskeleye yanaşmış kadırga
var _asagida := -1.0                 # oyuncu kadırganın güvertesinde kaç saniyedir (−1: değil)


## Borda küpeştesinin üstü (SeaBattle.carrack kesitleri: başa ve kıça doğru yükselir)
func _borda_ust(z: float) -> float:
	return maxf(SeaBattle.RAIL_TOP, remap(z, -3.0, -9.0, 5.72, 6.5) if z < 0.0 else remap(z, 4.0, 9.0, 5.74, 7.3))


## Yanaşmış kadırganın dış yanında yüzen, onun başından dolanıp iki geminin arasına girer (içinden geçilmez)
func _suyol(l: Vector3) -> Array:
	return [] if l.x > -7.0 else [Vector3(minf(l.x, -8.6), 0.0, -9.6), Vector3(-4.2, 0.0, -9.6)]


## Halatın sarkacağı yer: iskelede kancaların uzağında, baş ya da kıç omuzluk
func _cekme_yeri(l: Vector3) -> Dictionary:
	var z := -5.9 if l.z < 0.4 or l.x < -7.0 else 6.3
	var yan := -1.0 if l.x < 0.6 else 1.0
	return {"ip": Vector3(yan * 3.42, _borda_ust(z), z), "dis": Vector3(yan, 0, 0), "ayak": [DECK + SeaBattle.STEP_H, DECK], "ic": Vector3(yan * 1.7, DECK + 0.05, z + yan * 0.75)}


## Halatı atacak iki taşçı: taşı bırakır, işini keser
func _halatcilar(yer: Dictionary) -> Array:
	var z: float = (yer["ip"] as Vector3).z
	var el: Array = []
	for c: Node in carrack.get_meta("crew"):
		var p := c as Person
		if p != null and p.visible and p.has_meta("tas_yeri") and (p.has_meta("halatta") or not p.has_meta("yardim")):
			el.append(p)
	el.sort_custom(func(a: Person, b: Person) -> bool: return absf(a.position.z - z) < absf(b.position.z - z))
	el = el.slice(0, 2)
	for p: Person in el:
		p.set_meta("yardim", true)
		p.set_meta("halatta", true)
		p.set_meta("ev", p.get_meta("tas_yeri"))
		_tas_birak(p)
		var kay = p.get_meta("kay") if p.has_meta("kay") else null
		if kay is Tween and (kay as Tween).is_valid():
			(kay as Tween).kill()
	return el


func _halatci_don(p: Person) -> void:
	p.remove_meta("halatta")
	_ev_don(p)


func _asagi_bak(dt: float) -> void:
	for id: String in _hooks:
		Olay.erim(player, _hooks[id]["alt"], _alt_ip(id))
	if GameState.autotest or not is_instance_valid(_borda) or phase == "wind" or _dus.get("hal") != "" or player.pinned:
		return
	var l := carrack.to_local(player.global_position)
	if l.y < SeaBattle.GALLEY_DECK - 0.3 or l.y > 3.0 or not player.is_on_floor():
		if l.y < SeaBattle.GALLEY_DECK - 0.3 or l.y > 3.0:
			_asagida = -1.0
		return
	if _asagida < 0.0:
		_asagida = 0.0
		_kadirgada()
	_asagida += dt


## Küpeşteden atlayan yanaşmış kadırganın güvertesine düşer: takılı ipleri aşağıdan da kesebilir (aynı sayaç) ama orada yalnızdır.
## En yakın azap üstüne yürür, yakasından tutup iki geminin arasındaki suya atar; oradan halatla kendi gemisine çekilir. Ceza yok.
func _kadirgada() -> void:
	var az: Person = null
	for q: Person in _kancaci:
		if is_instance_valid(q) and (az == null or (not q.has_meta("atiyor") and (az.has_meta("atiyor")
				or q.global_position.distance_to(player.global_position) < az.global_position.distance_to(player.global_position)))):
			az = q
	while az.has_meta("atiyor") and _asagida >= 0.0:      # elindeki kancayı savursun
		await get_tree().process_frame
	if not is_inside_tree() or _asagida < 0.0:
		return
	az.set_meta("atiyor", true)      # bu arada kancayı öbürleri atar
	var ev := az.global_position
	var yon := az.rotation.y
	player.shake(0.3)
	az.face_toward(player.global_position)
	az.emote("surprise")
	hud.bark("SPK_SOLDIER", "D2_S_14", 2.4, true)
	var t := 0.0
	while is_inside_tree() and _asagida >= 0.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		if t < 2.4 and not _dus.get("_acele"):
			continue
		var v := (player.global_position - az.global_position) * Vector3(1, 0, 1)
		if v.length() < 0.85:
			break
		var adim := v.normalized() * minf(v.length(), (1.8 if t < 7.0 else 3.6) * dt)
		var q := _borda.to_local(az.global_position + adim)
		if absf(q.z + 3.0) < 0.55 and absf(q.x) < 0.42:      # direğin yanından geçer
			q.x = move_toward(q.x, 0.45, 1.8 * dt)
		az.global_position = _borda.to_global(Vector3(q.x, SeaBattle.GALLEY_DECK, q.z))
		az.face_toward(player.global_position)
	if is_inside_tree() and _asagida >= 0.0:
		await _suya_at(az)
	if is_instance_valid(az) and is_inside_tree():
		await Stage.approach(az, ev, 0.0, 1.6)
		if is_instance_valid(az):
			az.rotation.y = yon
			az.remove_meta("atiyor")


## Azap oyuncuyu küpeştenin üstünden iki geminin arasına atar (bir saniyeden kısa)
func _suya_at(az: Person) -> void:
	_hold = 0.0
	hud.set_chase("", 0.0)
	Stage.reach(az, player.global_position + Vector3(0, 1.3, 0), 0.7)
	player.pinned = true
	player.flail(1.4)
	Audio.sfx("darbe", -9.0, 0.95)
	player.shake(0.35)
	var a := carrack.to_local(player.global_position)
	var z := clampf(a.z, -5.0, 6.5)
	var yol := [Vector3(-4.75, SeaBattle.GALLEY_DECK + 0.75, lerpf(a.z, z, 0.7)), Vector3(-3.62, SeaBattle.GALLEY_DECK + 0.72, z)]
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for k in 2:
		var b: Vector3 = a if k == 0 else yol[0]
		var c: Vector3 = yol[k]
		tw.tween_method(func(u: float) -> void: player.global_position = carrack.to_global(b.lerp(c, u)), 0.0, 1.0, maxf(0.28, b.distance_to(c) / 3.6)).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_asagida = -1.0
	player.velocity = Vector3.ZERO
	player.pinned = false


## 2. Bordaya çıkanlarla güvertede: kadırganın güvertesinden kanca ipine tırmanır, küpeşteden güverteye atlarlar
## (yoktan belirmezler). Küpeşteye itilen, tekmelenen denize ya da kadırganın güvertesine düşer.
func _board_fight() -> void:
	phase = "duel"
	player.frozen = false
	hud.soz_akisi([["SPK_CATTANEO", "D29_C_DUEL"]], {"is": true})      # adamlar tırmanırken bağırır (donup dinleniyordu)
	_dovus = true
	var specs := []
	var lanes := []
	var ipler := []
	var orta := 0.0
	for k in _asili.size():
		var az: Dictionary = _asili[k]
		var z: float = az["z"]
		orta += z / _asili.size()
		specs.append({"pos": _deck(Vector3(-SeaBattle.RAIL_X + 1.2, 0, z)), "blade": "kilij", "shield": k % 2 == 0,
			"name": "SPK_SOLDIER", "look": (CIKAN[int(az["k"])] as Dictionary).duplicate()})
		# Küpeştede asılı duran adamın kendisi: yerinden kendini çekip atlar (aynı kılıkta ikinci biri aşağıdan tırmanıyor, asılı
		# olan göz önünde siliniyordu)
		var top := carrack.to_global(Vector3(-(SeaBattle.RAIL_X + 0.5), SeaBattle.RAIL_TOP - 1.3, z))
		ipler.append(az["ip"])
		lanes.append({"base": top - Vector3(0, 0.3, 0), "top": top, "land": _deck(Vector3(-SeaBattle.RAIL_X + 1.0, 0, z))})
		get_tree().create_timer(0.7 * k + 0.02, false).timeout.connect(func():      # WaveRunner 0,7 sn arayla başlatır
			if is_instance_valid(az["p"]):
				az["p"].queue_free())
	_asili.clear()
	var yardim := _yardim_cagir(orta)
	child_entered_tree.connect(_esya_dustu)
	child_entered_tree.connect(_dovuscu_geldi)
	player.frozen = false
	var r: Dictionary = await StoryDuel.fight(self, hud, player, specs, "spathion", 0.38, 75.0, {"ladders": lanes})
	_duel_won = r["won"]
	await _dus.guvertede()
	player.frozen = true
	phase = "duel_son"
	child_entered_tree.disconnect(_esya_dustu)
	child_entered_tree.disconnect(_dovuscu_geldi)
	for ip in ipler:
		if is_instance_valid(ip):
			SeaBattle.cut_hook(ip, sea_y)       # boş kalan ipler kesilir (gemiyle birlikte havada gidiyordu)
	for c: Node in carrack.get_meta("crew"):
		if is_instance_valid(c):
			c.set("look_target", null)
	for p: Person in yardim:
		_yardim_bitti(p)
	player.sheathe_blade()                  # sırada kova var (indirilmiş kılıç ateş çömlekleri düşerken elde kalıyordu)
	player.frozen = false
	# "Güverteden indiler. Merdiven kullanmadan": söz, tayfa yerde yatanı küpeşteden aşırırken söylenir
	for d in get_children():
		if d is Duelist and (d as Duelist).team == 1 and (d as Duelist).state == Duelist.St.DEAD and d.visible and not d.has_meta("withdrawn") \
				and carrack.to_local((d as Duelist).global_position).y > DECK - 0.5:
			_bekleyen[d] = true
	if not _bekleyen.is_empty():
		_denize_ugurla()
		var t := 0.0
		while not has_meta("ugurlandi") and t < 5.0:
			await get_tree().process_frame
			if not get_tree().paused:
				t += get_process_delta_time()
	await hud.soz_akisi([["SPK_TOLGA", "D29_T_DUEL" if _duel_won else "D29_T_LOST"]])


## Dövüşe giren her azap: yenmişken geri çekilirse güvertede koşup yok olmasın (_cekilen_azap)
func _dovuscu_geldi(n: Node) -> void:
	if n is Duelist:
		(n as Duelist).died.connect(_cekilen_azap)


## Tolga yere düştü, rakipler çekiliyor: ilkini tayfa yakalayıp denize uğurlar (D29_T_LOST), öbürleri küpeşteden kendi
## kadırgalarına atlar. Dövüşçünün gövdesi serbest bir kişi olur (Duelist çekilirken kendi koşusunu oynatıyor).
func _cekilen_azap(d: Duelist) -> void:
	if d.team != 1 or not d.has_meta("withdrawn") or Stage.fast():
		return
	var p := preload("res://scripts/combat/devir.gd").serbest(d) as Person      # dövüşçünün kendi gövdesi: göz önünde kişi değişmez
	if p == null:
		return
	for m: String in ["no_talk", "no_audit", "no_rally"]:
		p.set_meta(m, true)
	d.visible = false
	d.set_deferred("visible", false)
	if _bekleyen.is_empty() and not has_meta("ugurlandi"):
		_bekleyen[p] = true
		p.emote("surprise")
		_denize_ugurla()
	else:
		_kadirgaya_atla(p)


func _kadirgaya_atla(p: Person) -> void:
	var l := carrack.to_local(p.global_position)
	await Stage.walk_on_ground(p, _deck(Vector3(-(SeaBattle.RAIL_X - 0.6), 0, l.z)), _guverte_y, 3.4)
	if is_instance_valid(p):
		_dusur({"p": p, "ca": null, "z": l.z})


## Güvertede kalan azaplar denize: işi olmayan iki taşçı koşar, omuzlarından ve ayaklarından tutar, küpeşteden aşırır.
## Yardıma gelenler dövüşten dönerken onlar zaten boştadır.
func _denize_ugurla() -> void:
	if _uguryor:
		return                             # sıradakini de onlar alır
	var el: Array = []
	for c: Node in carrack.get_meta("crew"):
		var p := c as Person
		if p != null and p.visible and p.position.x < 0.0 and not p.has_meta("yardim"):
			el.append(p)
	if el.size() < 2:
		set_meta("ugurlandi", true)
		return
	_uguryor = true
	el = el.slice(0, 2)
	for p: Person in el:
		p.set_meta("yardim", true)         # taş işini bırakır
		p.set_meta("ev", p.get_meta("tas_yeri", p.position))
		_tas_birak(p)
	while not _bekleyen.is_empty():
		var d: Node3D = _bekleyen.keys()[0]
		if is_instance_valid(d):
			await _birini_at(d, el)
		_bekleyen.erase(d)
		if not is_inside_tree():
			return
	_uguryor = false
	for p: Person in el:
		_ev_don(p)


func _ev_don(p: Person) -> void:
	p.set_activity("")
	await Stage.walk_on_ground(p, carrack.to_global(p.get_meta("ev")), _guverte_y, 2.2)
	if is_instance_valid(p) and not Stage.dovuste(p):
		p.position = p.get_meta("ev")
		p.rotation.y = -PI * 0.5
		p.remove_meta("yardim")
		if not p.has_meta("ates_yani"):
			_stone_loop(p)


## Bir azabı iki kişi kaldırıp küpeşteden bırakır. Yatanın gövde ekseni başından bulunur; taşırken küpeşteye paralel döner.
func _birini_at(d: Node3D, el: Array) -> void:
	var yatan := d is Duelist
	var dr: Rig = (d as Duelist).body.rig if yatan else (d as Person).rig
	var bas := dr.head.global_position - d.global_position
	bas.y = 0.0
	var eks := bas.normalized() if yatan and bas.length() > 0.3 else carrack.global_basis.z.normalized()
	var uz := 0.8 if yatan else 0.5
	var bekle: Array = []
	for i in 2:
		var q: Person = el[i]
		var yer := d.global_position + eks * (uz if i == 0 else -uz)
		if i == 0:
			Stage.walk_on_ground(q, yer, _guverte_y, 3.4, d.global_position)
		else:
			await Stage.walk_on_ground(q, yer, _guverte_y, 3.4, d.global_position)
	if not is_instance_valid(d) or not is_inside_tree():
		return
	for q: Person in el:
		q.set_activity("lean_down" if yatan else "carry")
	await get_tree().create_timer(0.05 if Stage.fast() else 0.45, false).timeout
	if not is_instance_valid(d) or not is_inside_tree():
		return
	for q: Person in el:
		q.set_activity("carry")
	if not yatan:
		(d as Person).set_activity("fall")
	set_meta("ugurlandi", true)             # söz bu anda başlar
	var a := d.global_transform
	var lz := carrack.to_local(a.origin).z
	var z: float = KANCA_Z[0]               # taşçıların arasındaki en yakın boşluktan; oyuncunun dibinden değil (ekranı kaplıyorlardı)
	var oz := carrack.to_local(player.global_position).z
	var uzak := func(kz: float) -> float: return absf(kz - lz) + (6.0 if absf(kz - oz) < 2.0 else 0.0)
	for kz: float in KANCA_Z:
		if uzak.call(kz) < uzak.call(z):
			z = kz
	var kenar := carrack.to_global(Vector3(-(SeaBattle.RAIL_X - 0.75), DECK + SeaBattle.STEP_H, z))
	var ek2 := carrack.global_basis.z.normalized()
	if eks.dot(ek2) < 0.0:
		ek2 = -ek2
	var don := wrapf(atan2(ek2.x, ek2.z) - atan2(eks.x, eks.z), -PI, PI)
	var sure := 0.05 if Stage.fast() else maxf(1.0, a.origin.distance_to(kenar) / 1.9)
	var tw := d.create_tween()
	tw.tween_method(func(k: float) -> void:
		if not is_instance_valid(d):
			return
		var o := a.origin.lerp(kenar, k)
		o.y = _guverte_y(o.x, o.z) + (0.78 if yatan else 0.12) * smoothstep(0.0, 0.35, k)
		d.global_transform = Transform3D(Basis(Vector3.UP, don * k) * a.basis, o)
		# Yolda duran oyuncu bir adım yana çekilir
		var ay := player.global_position - o
		ay.y = 0.0
		if ay.length() < 1.7 and not Stage.fast():
			player.move_and_collide((ay.normalized() if ay.length() > 0.05 else carrack.global_basis.x) * get_process_delta_time() * 2.0)
		var e := eks.slerp(ek2, k) if eks.dot(ek2) < 0.999 else ek2
		for i in 2:
			var q: Person = el[i]
			var qp := o + e * (uz if i == 0 else -uz)
			qp.y = _guverte_y(qp.x, qp.z)
			q.global_position = qp
			Stage.face(q, o), 0.0, 1.0, sure)
	await tw.finished
	if not is_instance_valid(d) or not is_inside_tree():
		return
	# Küpeştenin üstünden: karakayla kadırganın arasındaki suya
	var b := d.global_transform
	var su := carrack.to_global(Vector3(-(SeaBattle.RAIL_X + 0.62), 0, z))
	su.y = sea_y - 1.2
	for q: Person in el:
		q.set_activity("throw_down")
	if not yatan:
		Audio.sfx_at("fall_scream", d, -8.0)
	var tw2 := d.create_tween()
	tw2.tween_method(func(k: float) -> void:
		if is_instance_valid(d):
			var o := Vector3(lerpf(b.origin.x, su.x, minf(k * 2.2, 1.0)), 0, lerpf(b.origin.z, su.z, k))
			o.y = b.origin.y + 0.75 * sin(minf(k / 0.45, 1.0) * PI * 0.5) if k < 0.45 else lerpf(b.origin.y + 0.75, su.y, pow((k - 0.45) / 0.55, 2.0))
			d.global_transform = Transform3D(Basis(ek2, -k * 1.4) * b.basis, o), 0.0, 1.0, 0.05 if Stage.fast() else 1.3)
	await tw2.finished
	Audio.sfx("dalis", -0.5, 0.96)
	Vfx.splash(self, Vector3(su.x, sea_y + 0.1, su.z), 1.0)
	Vfx.water_ring(self, Vector3(su.x, sea_y, su.z), sea_y, 0.3, 1.8, 1.4, 0.5)
	if is_instance_valid(d):
		d.queue_free()
	for q: Person in el:
		q.set_activity("")


## Dövüşe en yakın iki taşçı taşı bırakıp yardıma gelir (StoryDuel'in tasarlanmış dost sayısı); öbürleri başını çevirir.
func _yardim_cagir(z: float) -> Array:
	var tas: Array = []
	for c: Node in carrack.get_meta("crew"):
		var p := c as Person
		if p == null:
			continue
		p.look_target = player
		if p.position.x < 0.0:
			tas.append(p)
	tas.sort_custom(func(a: Person, b: Person): return absf(a.position.z - z) < absf(b.position.z - z))
	tas = tas.slice(0, 2)
	for p: Person in tas:
		p.set_meta("yardim", true)
		p.remove_meta("spk")              # Melee konuşan işaretlisini çağırmaz
		_tas_birak(p)
	return tas


## Yardıma gelen yerine dönünce işine döner (düşen dönmez)
func _yardim_bitti(p: Person) -> void:
	p.set_meta("spk", "SPK_GENOESE")
	var t := 0.0
	while is_instance_valid(p) and not p.visible and t < 9.0:
		await get_tree().process_frame
		if get_tree().paused:           # menüde dönüş yolu durur, süre de dursun (taşçı eli boş kalıyordu)
			continue
		t += get_process_delta_time()
	if is_instance_valid(p) and p.visible:
		p.remove_meta("yardim")
		if not p.has_meta("ates_yani"):
			_stone_loop(p)


## Dövüşte elden düşen kalkan ya da kılıç havada kalırsa altındaki döşemeye düşer: küpeşteye denk gelen kalkan (görünmez
## korkuluk görünen tahtadan geniş) yanında, basamaktaki rakibin bıraktığı kılıç güvertenin 0,6 m üstünde asılı duruyordu
func _esya_dustu(n: Node) -> void:
	var elden := false
	for d in get_children():
		if d is Duelist and ((d as Duelist).sword == n or (d as Duelist).shield == n):
			elden = true
	if not elden:
		return
	await get_tree().create_timer(0.55, false).timeout      # Duelist.drop_weapons 0,5 sn'de yere yatırır
	if not is_instance_valid(n) or n.get_parent() != self:
		return
	var w := n as Node3D
	var l := carrack.to_local(w.global_position)
	var x := absf(l.x)
	var y := DECK
	if x > SeaBattle.RAIL_X + 0.5:
		if l.x > 0.0 or l.y < SeaBattle.GALLEY_DECK + 0.5:
			return
		x = SeaBattle.RAIL_X + 1.6              # küpeşteden aşan aşağıdaki kadırgaya düşer
		y = SeaBattle.GALLEY_DECK
	elif x > SeaBattle.RAIL_X - 0.81:
		if l.y < DECK + SeaBattle.STEP_H - 0.15:
			x = SeaBattle.RAIL_X - 1.1          # basamağın içinde kalan güverteye
		else:
			x = minf(x, SeaBattle.RAIL_X - 0.5)
			y = DECK + SeaBattle.STEP_H
	if absf(l.y - y) < 0.15 and absf(absf(l.x) - x) < 0.02:
		return
	var yere := carrack.to_global(Vector3(signf(l.x) * x, y + 0.05, l.z))
	var tw := w.create_tween()
	tw.tween_property(w, "global_position", yere, 0.3 if y >= DECK else 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(Audio.sfx.bind("kick_metal", -16.0, 0.7))


## Kadırgadan atılan ateş çömleği yay çizerek güverteye düşer, kırılır (ateş güvertede kendiliğinden beliriyordu).
## Yanaşmış kadırgadaki azabın elinden çıkar (denizin üstünde, dost geminin üstünde havada beliriyordu).
func _pot_flies(at: Vector3) -> void:
	await Olay.comlek_at(self, _atan, at, 0.8, 4.0)      # başının üstüne kaldırır, küpeşteyi ve tayfayı aşırır
	Audio.sfx("comlek", -13.0)        # çömlek güverteye çarpar
	DostTepki.tehdit(get_tree(), at, "tas")


## 3. Ateş çömlekleri: güverteye üç ateş düşer. Fıçıdan kova, ateşe iki kova.
func _fire_phase() -> void:
	phase = "fire"
	# Çömlekler düşerken oyuncu serbesttir: atanı görür, düşen ilk ateşe hemen koşabilir (üçü de düşene dek donuk seyrediyordu)
	player.frozen = Stage.fast()
	hud.soz_akisi([["SPK_CATTANEO", "D29_C_FIRE"]], {"is": true})
	Stage.oyuncu_don(player, carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP + 1.2, BORDA.z - 6.2)), 0.5)      # atışlar oradan
	fires_left = 0
	var spots := [Vector3(-1.8, 0, -4.6), Vector3(0.6, 0, -1.6), Vector3(-1.6, 0, 1.2)]
	for i in FIRES:
		var at := _deck(spots[i] + Vector3(0, 0.05, 0))
		await _pot_flies(at)
		var f := Vfx.fire(self, at, 0.7)
		var id := "fire_%d" % i
		Props.interactable(f, id, Vector3(1.4, 1.2, 1.4), Vector3(0, 0.5, 0))
		_fires[id] = {"node": f, "need": 2}
		fires_left += 1
		_update_objective()
		Audio.sfx("fire_crackle", -10.0, 1.0)
		_atesten_cekil(at)
	player.frozen = false
	_update_objective()
	# Tayfa da koşar: kovalar ve ıslak süpürge ateşi tutar (söndüren oyuncudur); oyuncu oyalanırsa yakındaki
	# taşçı bağırır, ateşler büyür. Süre, ateş sayısı ve iki kova kuralı aynı
	_kaptan_goster(_deck(spots[1]))
	_kova_kos()
	var isi: Node = null
	if not Stage.fast():
		isi = IsDurumu.tak(self, {"ad": "ates29", "say": func(): return FIRES - fires_left, "gerek": FIRES,
			"iz": func(): return [carrying, _dokulen], "erken": func():
				for fid: String in _fires.keys():
					_ates_dok(fid)
					_ates_dok(fid),
			"kademeler": [[10.0, _ates_buyur], [20.0, _ates_buyur], [30.0, _ates_buyur]]})
	var t := 0.0
	var bot := 0.0
	while fires_left > 0 and t < FIRE_TIME:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		var kala := ceili(FIRE_TIME - t)
		if kala <= 15 and kala != _sn_kala and not GameState.autotest:
			_sn_kala = kala
			_update_objective()
		if GameState.autotest and GameState.autotest_variant != "lose":
			bot -= dt
			if bot <= 0.0:
				bot = 1.0
				if carrying == "":
					_on_interact("barrel")
				else:
					_on_interact(_fires.keys()[0])
		elif GameState.autotest and t > 3.0:
			break
	if is_instance_valid(isi):
		isi.call("dur")
	phase = "fire_son"      # iş bitti: fıçıdan yeniden kova alınamaz (son sözde alınan kova zincire kadar elde kalıyordu)
	await _dus.guvertede()
	player.frozen = true
	_drop()
	hud.set_prompt("")
	hud.set_objective("")
	if fires_left > 0:
		_tayfa_sondurur()
	player.frozen = false
	for c: Node in carrack.get_meta("crew"):
		if c.has_meta("ates_yani"):
			_ates_don(c as Person)
	for h: Dictionary in _halat:
		if is_instance_valid(h["p"]):
			(h["p"] as Person).look_target = null
	await hud.soz_akisi([["SPK_TOLGA", "D29_T_FIRE_OK" if fires_left == 0 else "D29_T_FIRE_BAD"]], {"is": true})
	var bek := 0.0
	while _yanan > 0 and bek < 6.0:      # söz geçilse de ateş sönmeden kıyıya dönülmez
		await get_tree().process_frame
		if get_tree().paused:           # menüde tayfa durur, bekleme de dursun
			continue
		bek += get_process_delta_time()


## Ateşin yanı başındaki taşçı işini bırakıp küpeşte boyunca açılır, yüzü alevde (bir metre ötesi yanarken taş atıyordu)
func _atesten_cekil(at: Vector3) -> void:
	var l := carrack.to_local(at)
	for c: Node in carrack.get_meta("crew"):
		var p := c as Person
		if p == null or not p.visible or p.position.x > 0.0 or p.has_meta("ates_yani") or p.has_meta("yardim"):
			continue
		if Vector2(p.position.x - l.x, p.position.z - l.z).length() > 2.3:
			continue
		p.set_meta("ates_yani", p.get_meta("tas_yeri", p.position))
		p.set_meta("yardim", true)
		_tas_birak(p)
		var z := p.position.z + (1.25 if p.position.z > l.z else -1.25)
		_cekil_yuru(p, carrack.to_global(Vector3(p.position.x, 0, clampf(z, -6.9, 6.4))), at)


func _cekil_yuru(p: Person, yer: Vector3, at: Vector3) -> void:
	await Stage.walk_on_ground(p, yer, _guverte_y, 2.6, at)
	if is_instance_valid(p) and p.has_meta("ates_yani"):
		p.emote("wave")


func _ates_don(p: Person) -> void:
	var ev: Vector3 = p.get_meta("ates_yani")
	while is_instance_valid(p) and p.has_meta("mesgul"):      # kova ya da süpürge turunu bitirsin
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if not is_instance_valid(p):
		return
	p.remove_meta("ates_yani")
	await Stage.walk_on_ground(p, carrack.to_global(ev), _guverte_y, 1.8)
	if is_instance_valid(p):
		p.position = ev
		p.rotation.y = -PI * 0.5
		p.drop_tools()
		p.remove_meta("yardim")
		_stone_loop(p)


## Oyuncu oyalanıyor: alevler büyür, yakındaki tayfa seslenir (oyuncuyu yakmaz)
func _ates_buyur() -> void:
	for id: String in _fires:
		var n: Node3D = _fires[id]["node"]
		if is_instance_valid(n):
			n.create_tween().tween_property(n, "scale", n.scale * 1.25, 1.2).set_trans(Tween.TRANS_SINE)
	Audio.sfx("fire_crackle", -4.0, 0.85)
	IsDurumu.seslen((carrack.get_meta("crew") as Array).filter(func(c: Node) -> bool: return not c.has_meta("isbasi")), player)


## Güverte yanarken tayfa boş durmaz: iki kovacı fıçıyla ateş arasında gidip gelir, ateşin yanından çekilen iki taşçının biri
## kova kapar, öbürü ıslak süpürgeyle alevi döver; halatçılar ateşe bakar. Ağır çalışır, ateşi yalnız tutarlar: söndüren yine
## oyuncudur (denge aynı: kovaları söndürme sayısına girmez, üç ateş oyuncudan ikişer kova ister).
func _kova_kos() -> void:
	if Stage.fast():
		return
	for j in mini(2, _kovaci.size()):
		_kova_turu(_kovaci[j], j)
	# Ateşe en yakın iki taşçı taşı bırakır (öbürleri küpeşteyi tutar): biri süpürge, biri kova
	var yakin: Array = []
	for c: Node in carrack.get_meta("crew"):
		var p := c as Person
		if p == null or not p.visible or not p.has_meta("tas_yeri") or (p.has_meta("yardim") and not p.has_meta("ates_yani")):
			continue
		var u := INF
		for f: String in _fires:
			u = minf(u, p.global_position.distance_to((_fires[f]["node"] as Node3D).global_position))
		yakin.append([u - (10.0 if p.has_meta("ates_yani") else 0.0), p])
	yakin.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for k in mini(2, yakin.size()):
		var p: Person = yakin[k][1]
		if not p.has_meta("ates_yani"):
			p.set_meta("ates_yani", p.get_meta("tas_yeri"))
			p.set_meta("yardim", true)
			_tas_birak(p)
		if k == 0:
			_supurge(p)
		else:
			_kova_turu(p, 2)
	if not _fires.is_empty():
		for h: Dictionary in _halat:
			if is_instance_valid(h["p"]):
				(h["p"] as Person).look_target = _fires.values()[0]["node"]


func _yangin_surer(p: Variant) -> bool:
	return is_inside_tree() and is_instance_valid(p) and phase == "fire" and not (p as Node).has_meta("sondur")


## Güvertede yürür: uzun yolu sancak yanındaki açıklıktan (ateşlerin ve ana direğin içinden geçmez)
func _guverte_yuru(p: Person, yer: Vector3, bak: Vector3) -> void:
	var a := carrack.to_local(p.global_position)
	var yol: Array[Vector3] = []
	if absf(a.z - yer.z) > 1.8:
		if a.x < 1.4:
			yol.append(Vector3(1.9, 0, 0.1 if a.z > -2.6 and a.z < 0.1 else a.z))
		yol.append(Vector3(1.9, 0, yer.z))
	yol.append(yer)
	for q in yol:
		if not _yangin_surer(p):
			return
		await Stage.walk_on_ground(p, carrack.to_global(q), _guverte_y, 2.3, carrack.to_global(bak))


const FICI_YANI := [Vector3(1.95, 0, 2.3), Vector3(1.9, 0, 3.3), Vector3(1.1, 0, 3.55)]
const KOVA_SIRA := [["fire_0", "fire_2", "fire_1"], ["fire_2", "fire_1", "fire_0"], ["fire_1", "fire_0", "fire_2"]]


func _kova_turu(p: Person, j: int) -> void:
	var evli := p in _kovaci          # yeri sancak yanı, kovası elinde ve dolu
	var dolu := evli
	var ev := p.global_position
	var yon := p.rotation.y
	p.set_meta("isbasi", true)
	p.set_meta("ev_yeri", ev)
	p.set_meta("ev_yon", yon)
	await get_tree().create_timer(0.8 + 0.6 * j, false).timeout
	if not _yangin_surer(p):
		return
	p.set_meta("mesgul", true)
	while _yangin_surer(p):
		if not dolu:
			await _guverte_yuru(p, FICI_YANI[j], Vector3(1.2, 0, 2.6))
			if not _yangin_surer(p):
				break
			if not evli and not p.has_meta("kovali"):
				p.set_meta("kovali", true)
				p.give_tool("bucket")
			p.reach_to(_deck(Vector3(1.2, 0.95, 2.6)), 0.6)
			Audio.sfx_at("doldur", p, -9.0, 1.18)
			await get_tree().create_timer(1.4, false).timeout
			dolu = true
			continue
		var id := ""
		for f: String in KOVA_SIRA[j]:
			if _fires.has(f):
				id = f
				break
		if id == "":
			break
		var at := (_fires[id]["node"] as Node3D).global_position
		var l := carrack.to_local(at)
		await _guverte_yuru(p, Vector3(l.x + 1.1, 0, l.z + [0.1, 0.55, -0.45][j]), Vector3(l.x, 0, l.z))
		if not _yangin_surer(p):
			break
		p.reach_to(at + Vector3(0, 0.5, 0), 0.4)
		await get_tree().create_timer(0.25, false).timeout
		dolu = false
		Vfx.splash(self, at + Vector3(0, 0.3, 0), 0.5)
		Audio.sfx("dok", -5.0, 1.07)
		if phase == "fire" and _fires.has(id):
			_ates_tut(_fires[id]["node"], 0.82)
		await get_tree().create_timer(0.9, false).timeout
	if not is_instance_valid(p):
		return
	p.remove_meta("mesgul")
	p.remove_meta("kovali")
	if not evli:
		p.remove_meta("isbasi")
		return
	if is_inside_tree() and not p.has_meta("sondur"):
		await Stage.walk_on_ground(p, ev, _guverte_y, 2.0)
	if is_instance_valid(p) and not p.has_meta("sondur"):
		p.rotation.y = yon
		p.remove_meta("isbasi")


## Alevi ıslak süpürgeyle döver: ateş sönmez, büyümesi yavaşlar
func _supurge(p: Person) -> void:
	p.set_meta("isbasi", true)
	await get_tree().create_timer(1.2, false).timeout
	if not _yangin_surer(p):
		return
	p.set_meta("mesgul", true)
	p.set_meta("no_yield", true)      # kovacı geçerken yana çekilip ateşe sırtını dönüyordu
	while _yangin_surer(p) and not _fires.is_empty():
		var id := ""
		for f: String in _fires:
			if id == "" or p.global_position.distance_to((_fires[f]["node"] as Node3D).global_position) < p.global_position.distance_to((_fires[id]["node"] as Node3D).global_position):
				id = f
		var l := carrack.to_local((_fires[id]["node"] as Node3D).global_position)
		await Stage.walk_on_ground(p, carrack.to_global(l + Vector3(0.15, 0, -1.4)), _guverte_y, 2.3, carrack.to_global(l))
		if not _yangin_surer(p):
			break
		p.give_tool("broom")      # süpürme hareketiyle gelir
		while _yangin_surer(p) and _fires.has(id):
			await get_tree().create_timer(2.4, false).timeout
			if _fires.has(id):
				_ates_tut(_fires[id]["node"], 0.95)
		if is_instance_valid(p):
			p.set_activity("")
			p.drop_tools()
	if is_instance_valid(p):
		p.remove_meta("no_yield")
		p.remove_meta("mesgul")
		p.remove_meta("isbasi")


## Tayfanın kovası alevi biraz bastırır (yarıdan aşağı indirmez)
func _ates_tut(n: Node3D, kat: float) -> void:
	if not is_instance_valid(n):
		return
	n.create_tween().tween_property(n, "scale", Vector3.ONE * maxf(n.scale.x * kat, minf(n.scale.x, 0.5)), 0.3)
	if kat < 0.9:
		Vfx.steam(self, n.global_position + Vector3(0, 0.4, 0), false, 1.2)


## Ateşe bir kova: ilkinde küçülür, ikincisinde söner
func _ates_dok(id: String) -> void:
	if not _fires.has(id):
		return
	var f: Dictionary = _fires[id]
	var n: Node3D = f["node"]
	Vfx.steam(self, n.global_position + Vector3(0, 0.4, 0), false, 2.5)
	f["need"] = int(f["need"]) - 1
	n.create_tween().tween_property(n, "scale", Vector3.ONE * 0.55, 0.05 if Stage.fast() else 0.3)
	if int(f["need"]) <= 0:
		_fires.erase(id)
		n.queue_free()
		fires_left -= 1
	_update_objective()


## Kaptan eliyle gösterir: döner, kolunu uzatır (kolları kavuşmuş seyrediyordu)
func _kaptan_goster(nokta: Vector3) -> void:
	if Stage.fast():
		return
	var to := nokta - captain.global_position
	var h := captain.rotation.y + wrapf(atan2(to.x, to.z) - captain.global_rotation.y, -PI, PI)
	captain.look_target = null
	captain.set_activity("")
	var tw := captain.create_tween()
	tw.tween_property(captain, "rotation:y", h, 0.4).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if is_instance_valid(captain):
		await captain.emote("point")
	if is_instance_valid(captain):
		captain.look_target = player


## Süre dolduysa kalan ateşleri kova bekleyen iki tayfa söndürür (Tolga bunu söylerken ateşler bölüm sonuna dek
## yanıyor, gemiyle birlikte gidiyordu). Sonuç değişmez: fires_left sayılmış kalır.
func _tayfa_sondurur() -> void:
	var kalan: Array = _fires.values()
	_fires.clear()
	_yanan = kalan.size()
	for j in _kovaci.size():
		var pay: Array = []
		for i in kalan.size():
			if i % _kovaci.size() == j:
				pay.append(kalan[i]["node"])
		if not pay.is_empty():
			_sondur(_kovaci[j], pay)


func _sondur(p: Person, atesler: Array) -> void:
	var ev: Vector3 = p.get_meta("ev_yeri", p.global_position)
	var yon: float = p.get_meta("ev_yon", p.rotation.y)
	p.set_meta("isbasi", true)
	p.set_meta("sondur", true)
	while is_instance_valid(p) and p.has_meta("mesgul") and is_inside_tree():      # süren adımını bitirsin
		await get_tree().process_frame
	if not is_instance_valid(p):
		_yanan -= atesler.size()
		return
	for n: Node3D in atesler:
		var at := n.global_position
		var yan := p.global_position - at
		yan.y = 0.0
		await Stage.walk_on_ground(p, at + yan.normalized() * 0.95, _guverte_y, 2.8, at)
		if not is_instance_valid(p) or not is_instance_valid(n):
			_yanan -= 1
			continue
		p.reach_to(at + Vector3(0, 0.5, 0), 0.4)
		Vfx.splash(self, at + Vector3(0, 0.3, 0), 0.5)
		Vfx.steam(self, at + Vector3(0, 0.3, 0), true, 3.0)
		Audio.sfx("sondur", -3.0, 1.07)
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3.ONE * 0.05, 0.05 if Stage.fast() else 0.6)
		tw.tween_callback(n.queue_free)
		_yanan -= 1
		if _yanan == 0:
			Vfx.smoke_wisp(self, at + Vector3(0, 0.08, 0), 1.6)      # "Biri hâlâ tütüyor"
		await get_tree().create_timer(0.7, false).timeout
	if is_instance_valid(p):
		await Stage.walk_on_ground(p, ev, _guverte_y, 2.2)
		p.rotation.y = yon
		p.remove_meta("isbasi")
		p.remove_meta("sondur")


## Güvertenin yüksekliği: küpeşte dibinde savaş basamağı
func _guverte_y(x: float, z: float) -> float:
	var lx := absf(carrack.to_local(Vector3(x, 0, z)).x)
	return carrack.global_position.y + DECK + SeaBattle.STEP_H * smoothstep(SeaBattle.RAIL_X - 1.18, SeaBattle.RAIL_X - 0.78, lx)


## 50 m ötedeki Sultan için makine (TespitCam): çok daha yakınlaştırır (11 derece), koni daralır, nişangâh ve hedef işareti
## vizörde kalkar, istem kadrajın altına iner. Deklanşör ancak Sultan sudayken ve kadrajın ortasındayken çalışır (bir
## noktaydı; halka, işaret ve istem üstünü örtüyordu).
class SultanCam extends TespitCam:
	const GOR := 0.15                  # görüş açısının çarpanı (72 derecede 11): karede at ve atlı seçilir
	const ORTA := 3.0                  # bu açıdan yakınsa çekilir (derece)
	var suda := false
	var yazi := ""                     # hedef yazısı
	var isaret: Node3D                 # vizör kapalıyken işaretin yeri
	var _acik := false

	func _aci() -> float:
		var c := player.camera
		return rad_to_deg((-c.global_transform.basis.z).angle_to((target.global_position - c.global_position).normalized()))

	func _cekilir() -> bool:
		return suda and _aci() < ORTA

	func _process(delta: float) -> void:
		cone_deg = 7.0 if _in else 4.5      # açıldıktan sonra kenarda titremesin
		if active and not done and not _busy and not _in and _sira_bende() and _aim() == 2:
			player.camera_raise(true, GOR)     # TespitCam kendi (daha az) yakınlaştırmasını istemeden
		super(delta)
		var acik := active and _in and not _busy
		if acik != _acik:
			_acik = acik
			hud.show_crosshair(not acik)
			if active and not done and not _busy:
				hud.set_objective(yazi, null if acik else isaret, 4.5)
			if not acik:
				hud._place_prompt()
		if acik:
			hud._prompt.position.y = size.y * 0.71
			if not _cekilir():                  # istem yalnız basınca çekilecekse yazar
				hud.tus.kamera = false
				hud.tus.vizor = false
				hud.set_prompt("")
				hud.tus.vizor = true

	func _shoot() -> void:
		if GameState.autotest:
			super()
		elif _cekilir():
			# Kâğıda vizörün ortası düşer (at ve atlı kâğıtta nokta kalıyordu); kadraj hedefe oturur
			if player.camera and is_instance_valid(target):
				player.face(target.global_position + Vector3(0, 0.35, 0))
				player.camera.fov *= 0.5
			super()

	## Bu kadar yakınlaştırmada fare de yavaşlar (yoksa bir piksellik oynayış Sultan'ı kadrajdan atıyor)
	func _input(e: InputEvent) -> void:
		if _acik and e is InputEventMouseMotion and not player.frozen and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var k := Player.MOUSE_SENS * float(GameState.settings["mouse"]) * 0.78
			var inv := -1.0 if GameState.settings.get("invert_y", false) else 1.0
			player._yaw((e as InputEventMouseMotion).relative.x * k)
			player.camera.rotation.x = clampf(player.camera.rotation.x + inv * (e as InputEventMouseMotion).relative.y * k, deg_to_rad(-85), deg_to_rad(85))

	func stop() -> void:
		super()
		_acik = false
		if hud and is_instance_valid(hud):
			hud.show_crosshair(true)
			hud._place_prompt()


## 4. Kıyıda Sultan (tespit karesi). At, hedef işareti ve kaptanın eli kaptanın sözüyle birlikte başlar; küpeşteye oyuncu
## kendisi yürür (söz bitince ata sıra geliyor, sonra oyuncu zorla yürütülüyordu).
func _sultan() -> void:
	phase = "sultan"
	hud.soz_akisi([["SPK_CATTANEO", "D29_C_SHORE"]], {"is": true})
	player.frozen = false
	_sultan_yurur()
	_kaptan_goster(sultan.global_position)
	var target := Node3D.new()
	sultan.add_child(target)
	target.position = Vector3(0, 1.0, 0)
	hud.set_objective(tr("UI_OBJ29_PHOTO"), sultan, 4.5)
	if Stage.fast():
		await Stage.walk_player(player, _deck(Vector3(-SeaBattle.RAIL_X + 0.95, 0.05, 1.65)), 0.0, sultan.global_position + Vector3(0, 1.8, 0))
		player.face(sultan.global_position + Vector3(0, 1.8, 0))
	cam = SultanCam.new(player, hud, target, "siege29")
	cam.yazi = tr("UI_OBJ29_PHOTO")
	cam.isaret = sultan
	hud.add_child(cam)
	cam.max_dist = 90.0
	cam.taken.connect(func(path: String): _photo = path)
	var stepped := {}
	var acildi := false
	var t := 0.0
	var suda := -1.0           # atın suya girdiği an
	var said := false
	while (not cam.done or suda < 0.0 or t < suda + 2.0) and t < (16.0 if GameState.autotest else 48.0):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		var kup := _kupestede()
		if not acildi and (kup or t > 6.0):
			acildi = true
			stepped = _onu_ac()
		if suda < 0.0 and SeaBattle.denizde(horse, 0.6):
			suda = t
			cam.suda = true    # kare ancak Sultan sudayken çekilir (tutanak: "Kıyıda Sultan suyun içindeydi")
		if not cam.active and not cam.done and ((suda >= 0.0) if GameState.autotest else (kup or (suda >= 0.0 and t > suda + 3.0))):
			cam.start()
		if suda >= 0.0 and t > suda + 0.8 and not said:
			said = true
			hud.soz_akisi([["SPK_FATIH", "D29O_F_SEA"], ["SPK_TOLGA", "D29_T_SULTAN"]], {"is": true})      # makine elindeyken söylenir
	cam.stop()
	if _photo != "":
		GameState.bump_stat("horse_sea", 1, true)
	hud.set_objective("")
	await hud.soz_bitsin()
	# Kaptanın "Rüzgâr!" sözü Nihat'ınkinin ardından: yalnız bir söz boş dinlenir
	var ruzgar := [false]
	hud.soz_akisi([["SPK_NIHAT", "D29_N_SULTAN"], ["SPK_CATTANEO", "D29_C_WIND", func(): ruzgar[0] = true]], {"is": true})
	for cp: Node3D in stepped:
		if is_instance_valid(cp):
			cp.create_tween().tween_property(cp, "position", stepped[cp], 0.05 if Stage.fast() else 0.8).set_trans(Tween.TRANS_SINE)
	while not ruzgar[0] and hud.chain_busy():
		await get_tree().process_frame


## Tolga makineyle küpeşteye gelince yanındaki tayfa bir adım geri çekilir: Sultan denize at sürdükçe görüş çizgisi
## kıça doğru kayar, kıçtaki adam kareye girip yarısını kapatıyordu (v0.88). Kare çekilince yerlerine dönerler (güverte
## ortasında kalsalar kaptanın sonraki repliklerinde kartın önüne giriyorlar). Döner: {kişi: eski yeri}
func _onu_ac() -> Dictionary:
	var out := {}
	for c: Node in carrack.get_meta("crew"):
		var cp := c as Node3D
		if cp and not cp.has_meta("isbasi") and cp.position.x < 0.0 and cp.global_position.distance_to(player.global_position) < 4.5:
			out[cp] = cp.position
			var back := cp.position - Vector3(signf(cp.position.x) * 1.7, 0, 0)
			back.y = SeaBattle.CARRACK_DECK          # savaş basamağından güverteye iner (basamak yüksekliğinde havada kalıyordu)
			var cto := Person.clear_spot(get_tree(), carrack.to_global(back), cp, 0.5)
			if Stage.fast():
				cp.global_position = cto
			else:
				create_tween().tween_property(cp, "global_position", cto, 0.8)     # bir adım geri çekilir (tek karede kayıyordu)
	return out


## Sultan atını kumsaldan denize sürer; atın ayağı suya değince su sıçrar
func _sultan_yurur() -> void:
	var t := 0.0
	var girdi := false
	while t < YOL_T:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		SeaBattle.ride_in(horse, t / YOL_T)
		if t < YOL_T:
			horse.speed = SeaBattle.SULTAN_FROM.distance_to(SeaBattle.SULTAN_TO) / YOL_T      # adımı gittiği yol kadar
		if not girdi and SeaBattle.denizde(horse):
			girdi = true
			Vfx.splash(self, Vector3(horse.position.x, sea_y + 0.1, horse.position.z - 1.0), 1.2)
			Audio.sfx_at("dalis", horse, 5.0, 0.93)      # atın suya girişi sessizdi


## Güvertede kalanlar (dövüşten sonra nefeslenen dost askerler, yatan düşmanlar, düşen kılıçlar) gemiyle birlikte
## gitsin: sahnenin kökündeydiler, gemi yelken açınca yerlerinde kalıyor, kasara perdesi içlerinden geçip denizin
## üstünde asılı kalıyorlardı.
func _board_cargo() -> void:
	for c in get_children():
		var n := c as Node3D
		if n == null or n == carrack or n in ships or n == player or n is Camera3D or not n.is_inside_tree():
			continue
		var lp := carrack.to_local(n.global_position)
		if absf(lp.x) < SeaBattle.RAIL_X + 0.4 and absf(lp.z) < 12.0 and lp.y > DECK - 0.6 and lp.y < DECK + 4.0:
			n.reparent(carrack, true)


## "Halatları bırakın!": gemileri birbirine bağlayan iki halat babalarından kesilir (kancadaki gibi E basılı). Uzaktakini tutan
## tayfa kendi bıçağıyla keser, öbürü oyuncuyu bekler; oyalanırsa tayfa bağırır, sonunda o da keser. Sonuca etkisi yok.
func _halatlar() -> void:
	for i in _halat.size():
		var id := "halat_%d" % i
		var h: Dictionary = _halat[i]
		h["kutu"] = Props.interactable(carrack, id, Vector3(0.9, 1.3, 0.9), (h["post"] as Vector3) + Vector3(0, 0.15, 0))
		_halat_acik[id] = h
	player.frozen = false
	var yakin0: float = hud.marker.hide_near
	hud.marker.hide_near = 1.5            # halatlar birkaç adım ötede: işaret orada da görünsün
	var isi: Node = IsDurumu.tak(self, {"ad": "halat29", "say": func(): return _halat_n, "gerek": _halat.size(),
		"yaz": func(_n: int, _g: int): _halat_hedef(), "iz": func(): return _halat_n if _hold <= 0.0 else -1,
		"erken": func():
			for id: String in _halat_acik.keys():
				_halat_kes(id),
		"kademeler": [[9.0, _halat_seslen], [16.0, _halat_tayfa]], "tekrar": 6.0})
	var t := 0.0
	var tayfa := false
	while not _halat_acik.is_empty():
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		if GameState.autotest and t > 0.6:
			_halat_kes(_halat_acik.keys()[0])
		elif not tayfa and t > HALAT_TAYFA:
			tayfa = true
			if _halat_acik.size() > 1:
				_halat_tayfa()
	if is_instance_valid(isi):
		isi.call("dur")
	await _dus.guvertede()
	hud.marker.hide_near = yakin0
	player.frozen = true
	player.hand_tuck = false
	hud.set_objective("")
	await get_tree().create_timer(0.6, false).timeout      # son halat denize düşsün


func _halat_hedef() -> void:
	if _halat_acik.is_empty():
		hud.set_objective("")
		return
	var yer: Array = []
	for id: String in _halat_acik:
		yer.append([_halat_acik[id]["kutu"], "", 0.35])
	hud.set_objective(tr("UI_OBJ29_HALAT") % [_halat_n, _halat.size()], null, 0.6, yer)


func _halat_seslen() -> void:
	var tutan: Array = []
	for id: String in _halat_acik:
		tutan.append(_halat_acik[id]["p"])
	IsDurumu.seslen(tutan, player)


## Halatı tutan tayfa bıçağını çeker, oyuncudan uzaktakini (tek kaldıysa onu) keser
func _halat_tayfa() -> void:
	var id := ""
	for k: String in _halat_acik:
		if not _halat_acik[k].has("kesiyor") and (id == "" or player.global_position.distance_to(carrack.to_global(_halat_acik[k]["post"]))
				> player.global_position.distance_to(carrack.to_global(_halat_acik[id]["post"]))):
			id = k
	if id == "":
		return
	var h: Dictionary = _halat_acik[id]
	h["kesiyor"] = true
	var p: Person = h["p"]
	if is_instance_valid(p):
		Stage.grip_release(p)
		p.face_toward(carrack.to_global(h["post"]))
		p.give_tool("knife")
	await get_tree().create_timer(1.1, false).timeout
	if is_instance_valid(p):
		p.drop_tools()
		p.set_activity("")
	if _halat_acik.has(id) and is_inside_tree():
		_halat_kes(id)


func _halat_kes(id: String) -> void:
	var h: Dictionary = _halat_acik[id]
	_halat_acik.erase(id)
	_halat_n += 1
	if _focus == id or _halat_acik.is_empty():
		_hold = 0.0
		hud.set_chase("", 0.0)
		hud.set_prompt("")
	_halat_hedef()
	Audio.sfx("balta", -5.0, 0.93)
	Stage.grip_release(h["p"])
	if is_instance_valid(h["kutu"]):
		h["kutu"].queue_free()
	# Kopan ip yandaki geminin küpeştesinden sarkar; babada kısa bir ucu kalır
	var r: MeshInstance3D = h["r"]
	var far: Vector3 = h["far"]
	var rail: Vector3 = h["rail"]
	var post: Vector3 = h["post"]
	Stage.rope(carrack, post + Vector3(0.05, 0, 0), post + Vector3(0.42, -0.43, -0.12), 0.0, 0.024)
	var tw := r.create_tween()
	tw.tween_method(func(k: float):
		if is_instance_valid(r):
			Stage.rope_to(r, Stage.sag_points(far, rail.lerp(far + Vector3(-0.12, -2.8, 0.1), k * k), 0.25 * (1.0 - k), 6)), 0.0, 1.0, 0.05 if Stage.fast() else 0.8)


## 5. Akşam rüzgârı: gemiler zincirden içeri (Tolga güvertede, gemiyle birlikte). Rüzgâr göz önünde gelir, yelkenler dolar;
## kısa kararmada akşam olur, gemiler zincirin hemen dışına gelir, kadırgalar geride kalır. Tolga kaptanla baş kasarada:
## zincirin önlerindeki parçası, geminin burnu varmadan suya iner (karanlıkta doluyor, zincir oyuncu yelkene bakarken iniyordu).
func _wind() -> void:
	await _dus.guvertede()
	phase = "cast"
	_ruzgar_gelir()
	await _halatlar()
	await hud.soz_bitsin()
	phase = "wind"
	await hud.fade_to(1.0, 0.35)
	SeaBattle.make_dusk(walls)
	_tas_birak()
	_board_cargo()
	filo.position.x -= 42.0
	var kapi := SeaBattle.zincir_kapisi(walls, 133.0, 172.0)
	var eski := carrack.global_transform
	var yeni := Transform3D(Basis(Vector3.UP, -PI * 0.5), YOL_BAS)
	var starts: Array = []
	for s: Node3D in ships:
		var yerel := eski.affine_inverse() * s.global_transform
		if s == tahil:
			yerel.origin = TAHIL_FINAL
		s.global_transform = yeni * yerel
		SeaBattle.fill_sails(s, 1.0)
		starts.append(s.global_position)
	var local := Vector3(-1.35, KASARA + 0.05, -9.9)
	captain.look_target = null
	captain.set_activity("")
	captain.position = Vector3(1.0, KASARA, -9.7)
	captain.rotation.y = PI
	if is_instance_valid(_basarb):
		_basarb.position = Vector3(-2.1, KASARA, -8.35)      # arkalarında, zincire bakar
		_basarb.rotation.y = PI
	player.global_position = carrack.to_global(local)
	player.face(carrack.to_global(Vector3(-0.3, 1.6, -26.0)))      # önlerindeki zincir
	# Yaralı girişte "sıfır kayıp" denmez (güvertede kılıç ve ateş varken de söyleniyordu)
	_outcome = "29.1" if boarders <= 1 and fires_left == 0 and _duel_won else "29.2"
	await hud.fade_to(0.0, 0.5)
	Audio.sfx("esinti", -4.5, 0.86)
	player.free_look = true              # gemi giderken başını çevirebilir (9 sn kilitliydi)
	var t := 0.0
	var acildi := false
	var soz := false
	while t < FINAL_T:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		var u := minf(t / FINAL_T, 1.0)
		var k := 0.4 * u + 0.6 * smoothstep(0.0, 1.0, u)      # rüzgâr zaten dolu: durağan başlamaz
		for i in ships.size():
			ships[i].global_position = (starts[i] as Vector3) + (YOL_SON - YOL_BAS) * k
		if kapi:
			kapi.position.y = -3.6 * pow(clampf((t - 1.2) / 3.2, 0.0, 1.0), 1.7)      # ağır ağır batar: oyuncu açılışını görür
		if not acildi and t > 0.8:
			acildi = true
			Audio.sfx("zincir", -6.0, 0.82)
			captain.emote("point")
		if not soz and t > 2.0:              # zincir gözünün önünde batarken
			soz = true
			hud.soz_akisi([["SPK_CATTANEO", "D29_C_END" if _outcome == "29.1" else "D29_C_END_HURT"], ["SPK_TOLGA", "D29_T_END"], ["SPK_NIHAT", "D29_N_END"]])
		player.global_position = carrack.to_global(local)
	await hud.soz_bitsin()
	player.free_look = false
	# "İplerin bazısı kaldı" yalnız ip kaldıysa (hepsi kesilip ateş kaldığında da yazıyordu)
	Siege.record(29, _photo, "SIEGE_NOTE_29_2_ATES" if _outcome == "29.2" and boarders == 0 else "SIEGE_NOTE_29_%s" % _outcome.split(".")[1])


## Rüzgâr göz önünde gelir: ses, bütün gemilerde dolan yelkenler; baş yandaki geminin yelkenlerine ve halatların olduğu yana
## bir kez döner (küpeştede kıyıya bakan oyuncunun arkasında kalıyordu)
func _ruzgar_gelir() -> void:
	Audio.sfx("esinti", -4.5, 0.86)
	# Kendi ana yelkeni (küpeşteden yandaki gemiye bakınca yelkenler yandan, ip gibi görünüyordu)
	var ana: Node3D = null
	for s: Node3D in carrack.get_meta("sails", []):
		if ana == null or float(s.get_meta("w")) > float(ana.get_meta("w")):
			ana = s
	if ana:
		var y := ana.global_position
		var g := player.camera.global_position
		y.y = minf(y.y - 1.5, g.y + 0.65 * Vector2(y.x - g.x, y.z - g.z).length())
		Stage.oyuncu_don(player, y, 0.5)
	_kaptan_goster(carrack.to_global(Vector3(SeaBattle.RAIL_X, DECK, 1.0)))
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if phase != "cast":
			return
		for i in ships.size():
			SeaBattle.fill_sails(ships[i], clampf(k * 1.4 - 0.1 * i, 0.0, 1.0)), 0.0, 1.0, 0.05 if Stage.fast() else RUZGAR_T)
	if not Stage.fast():
		await get_tree().create_timer(1.2, false).timeout
		Audio.sfx("esinti", 5.0, 0.86)


# ================================================================ etkileşim

func _on_focus(id: String) -> void:
	_focus = id
	var k := ""
	if id.begins_with("hook_") and phase == "hooks" and _hooks.has(id):
		k = "UI_PROMPT29_CUT"
	elif phase == "hooks" and _asili_mi(id):
		k = "UI_PROMPT29_IT"
	elif phase == "cast" and _halat_acik.has(id):
		k = "UI_PROMPT29_CUT"
	elif id == "barrel" and phase == "fire" and carrying == "":
		k = "UI_PROMPT29_FILL"
	elif id.begins_with("fire_") and phase == "fire" and carrying == "water" and _fires.has(id):
		k = "UI_PROMPT29_POUR"
	hud.set_prompt(tr(k) if k != "" else "")


func _on_interact(id: String) -> void:
	if phase != "fire":
		return
	if id == "barrel" and carrying == "":
		_pick()
	elif id.begins_with("fire_") and carrying == "water" and _fires.has(id):
		# Güverte sallanırken koşan kovanın suyunu döker (Carry dengesi): iki kez taşan kova yangına yetmez, yeniden doldurulur
		var empty := is_instance_valid(_carry_c) and _carry_c.fill < 0.4
		_pour((_fires[id]["node"] as Node3D).global_position + Vector3(0, 0.3, 0), empty)
		_drop()
		if empty:
			Audio.sfx("doldur", -9.0, 1.21)
			hud.bark("SPK_TOLGA", "D_CARRY_EMPTY", 2.4)
			_update_objective()
			_on_focus(_focus)             # elde su yok: "suyu dök" yazısı kalmasın
			return
		Audio.sfx("dok", -1.0, 1.07)
		_dokulen += 1
		_ates_dok(id)
		_on_focus(_focus)


func _pick() -> void:
	carrying = "water"
	_carry = Node3D.new()
	# Sol yumruk kulpta, kova elin altında asılı (17O'daki duruş; kol kovanın ağzından suya yatıyordu)
	_carry.position = Vector3(-0.3, -0.3, -0.8)
	player.camera.add_child(_carry)
	EsyaModel.kova_as(player, _carry, "kova", Vector3.ZERO)
	Props.strip_outlines(_carry)
	_carry_c = Carry.attach(player, _carry, {"weight": 0.6, "balance": true})
	Audio.sfx("doldur", -9.0, 1.21)
	# Kova fıçıya daldırılınca fıçının suyu dalgalanır (yayma P3)
	var wtop := carrack.to_global(Vector3(1.2, DECK + 1.045, 2.6))
	Vfx.water_ring(self, wtop, wtop.y, 0.06, 0.36, 0.9, 0.6)
	Vfx.water_drops(self, wtop, wtop.y, 5, 1.0, 0.016)
	hud.set_prompt("")
	_update_objective()


## Kova ateşe boşaltılır: öne eğilir, su ateşe dökülür, sonra elden bırakılır (kova anında kayboluyordu).
func _pour(at: Vector3, little: bool) -> void:
	if not is_instance_valid(_carry):
		return
	var b := _carry
	_carry = null          # _drop silmesin: döküldükten sonra kendisi silinir
	var t := 0.05 if Stage.fast() else 0.25
	var tw := b.create_tween()
	tw.tween_property(b, "rotation_degrees:x", -80.0, t).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(Vfx.splash.bind(self, at, 0.25 if little else 0.8))
	tw.tween_interval(t)
	tw.tween_callback(b.queue_free)


func _drop() -> void:
	carrying = ""
	player.free_hold = Vector3.INF
	if is_instance_valid(_carry):
		_carry.queue_free()
	_carry = null


func _process(delta: float) -> void:
	_t += delta
	_azap_kos(delta)
	_asagi_bak(delta)
	if phase in ["hooks", "cast"] and not player.frozen:
		var ip := _hooks.has(_focus) or _halat_acik.has(_focus)
		var adam := phase == "hooks" and not ip and _asili_mi(_focus)
		if (ip or adam) and Input.is_action_pressed("interact"):
			if _hold <= 0.0 and ip:
				_bicak_cek()      # ip bıçakla kesilir (elde kumanda varken kesiliyordu)
			_hold += delta
			if ip:
				_bicak_kes()
			var gerek := CUT_NEED if ip else IT_NEED
			hud.set_chase(tr("UI_CH29_CUT" if ip else "UI_CH29_IT"), _hold / gerek, false, false)      # iş çubuğu: kovalama müziği değil
			if adam and fmod(_hold, 0.4) < delta:
				player.hand_gesture("reach")
				for az: Dictionary in _asili:
					if az.get("id", "") == _focus:
						az["duck"] = 0.18          # her asılışta biraz sarkar
			if _hold >= gerek:
				if _hooks.has(_focus):
					_cut(_focus)
				elif adam:
					_it(_focus)
				else:
					_halat_kes(_focus)
				player.hand_tuck = false
		elif _hold > 0.0:
			_hold = 0.0
			player.hand_tuck = false
			hud.set_chase("", 0.0)


func _bicak_cek() -> void:
	_bicak_kok = Olay.bicak_al(player, CUT_NEED + 0.15)
	_bicak_kes()


func _bicak_kes() -> void:
	Olay.bicak_surt(player, _bicak_kok, _ip_yeri(), _hold)


## Kanca ipinin, ona aşağıdan bakanın göz hizasındaki yeri
func _alt_ip(id: String) -> Vector3:
	var ust := (_hooks[id]["node"] as Node3D).global_position
	var alt: Vector3 = (_hooks[id]["node"] as Node3D).get_meta("bottom")
	return alt.lerp(ust, clampf((player.camera.global_position.y - 0.12 - alt.y) / (ust.y - alt.y), 0.04, 0.6))


## Kesilen ipin göründüğü yer: kancada küpeştenin iç yüzünden sarkan uç, halatta babanın üstü
func _ip_yeri() -> Vector3:
	var x := carrack.global_transform.basis.x.normalized()
	if _hooks.has(_focus) and bool(_dus.call("_disarida")):
		return _alt_ip(_focus)
	if _hooks.has(_focus):
		return (_hooks[_focus]["node"] as Node3D).global_position + x * 0.27 + x.cross(Vector3.UP) * 0.165 - Vector3(0, 0.2, 0)
	if _halat_acik.has(_focus):
		return carrack.to_global((_halat_acik[_focus]["post"] as Vector3) + Vector3(0.06, 0.2, 0))
	return player.camera.to_global(Vector3(-0.07, -0.1, -0.5))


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
	c.title_text = tr("UI_FLOW29_TITLE")
	c.nodes = [
		{"id": "deck", "key": "FLOW29_DECK", "pos": Vector2(0.5, 0.12)},
		{"id": "29.1", "key": "FLOW_29_1", "pos": Vector2(0.3, 0.34), "outcome": true},
		{"id": "29.2", "key": "FLOW_29_2", "pos": Vector2(0.7, 0.34), "outcome": true},
		{"id": "wind", "key": "FLOW29_WIND", "pos": Vector2(0.5, 0.56)},
	]
	c.edges = [["deck", "29.1"], ["deck", "29.2"], ["29.1", "wind"], ["29.2", "wind"]]
	for k in ["deck", _outcome, "wind"]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH29_STATS") % [cut, HOOKS, boarders, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	if _dovus:
		c.footer_lines.insert(0, Grade.finish("29"))
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "29.1", "lose": "29.2"}.get(v, "29.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("29", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and spawned == HOOKS
	if v == "lose":
		ok = ok and boarders >= 2 and not _duel_won
	else:
		ok = ok and cut >= HOOKS - 1 and fires_left == 0
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s foto=%s)" % [expected, _outcome, not page.is_empty(), cam != null and cam.done])
	print("AUTOTEST %s chapter=29 variant=%s outcome=%s cut=%d/%d boarders=%d fires=%d duel=%s" % ["PASS" if ok else "FAIL", v, _outcome,
		cut, HOOKS, boarders, fires_left, _duel_won])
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
	player.global_position = _deck(Vector3(-1.0, 0.05, 2.0))
	_spawn_hook()
	_spawn_hook()
	player.face((_hooks[_hooks.keys()[0]]["node"] as Node3D).global_position)
	await get_tree().create_timer(0.6, false).timeout
	await _shot_png("c29_01_hooks.png")
	SeaBattle.ride_in(horse, 0.8)
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = carrack.to_global(Vector3(-14.0, 9.0, 14.0))
	cv.look_at(carrack.to_global(Vector3(-2.0, 6.0, 0.0)), Vector3.UP)
	cv.fov = 55.0
	cv.make_current()
	await get_tree().create_timer(0.3, false).timeout
	await _shot_png("c29_cover.png")
	get_tree().quit()
