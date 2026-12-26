extends Node3D
## Bölüm 24 — Alametler (Tolga · 24–25 Mayıs 1453, Konstantinopolis). docs/SIEGE.md §3.
##
## Hodegetria ikonası şehirde gezdirilir; fırtına ve dolu başlar, ikona taşıyıcısından kayar (kaynaklarda
## 23–24 Mayıs). Ertesi gün şehir sise gömülür, akşam Ayasofya'nın kubbesinde kızıl bir ışık görülür.
## Oynanış 1: Tolga sedyenin arka sırığını taşır; rüzgâra karşı denge (A/D). Ne yaparsa yapsın ikona bir an kayar
##   (tarih inatçıdır; bu espri konusu değildir). Sonra selde kalan bir çocuğu saçak altına götürür.
## Oynanış 2: Sisli şehir, tırmanma açık. Akşam kubbede ışık: tespit karesi. Tolga'nın feneri kapalıdır.
##   24.1 Çocuk saçağa alındı · 24.2 Çocuğa yetişilemedi, kendi koştu
## Perde II'de Niko'yla dost olunduysa (niko_friend) Niko alayda Tolga'nın yanında yürür: rüzgâr vurunca sırığa omuz
## verir (sendeleme azalır). Selde saçağın önüne kapı kanadı yatırır: su geç yükselir, çocuğa yetişme süresi uzar.
## 4b.3'te tutulmayı bir ay erken gören Tolga (eclipse_seen) iki gece önceki tutulmayı anar.
##   --autotest[=late|niko|niko_slow|eclipse]   (varsayılan: 24.1; niko_slow: çocuğa Niko'suz süre dolduktan sonra varılır)

const ROUTE_A := Vector3(0.0, 0.0, -24.0)
const ROUTE_B := Vector3(0.0, 0.0, 6.0)
const SLIP_AT := 0.72
const KID_POS := Vector3(-0.6, 0.0, 6.5)      # caddenin ortası, saçaksız (kapı önünde, kuru sandığın üstündeydi); toplam yol yine ~16 m
const SHELTER := Vector3(3.3, 0.0, 3.5)      # doğudaki evin (cephesi x 4.5) önünde
const DOME_LIGHT := Vector3(-14.0, 31.0, -82.0)      # haçın (26,5 m) hemen üstü: 29,5 m'nin altını kubbenin kendisi örter
const DOME_TOP := Vector3(-14.0, 22.5, -82.0)
const KUBBE := Vector3(-14.0, 19.5, -82.0)     # dış kubbenin eteği (ByzCity.aya_exterior: yarıçap 11,1, basıklık 0,42)
const KULE := Vector3(-26.5, 0.0, -69.5)       # güneybatıdaki rampa kulesi
const TERAS_Y := 20.4                          # kulenin tepesindeki seyir düzlüğü
const KID_TIME := 22.0
const NIKO_TIME := 7.0                         # Niko'nun kapı kanadı: selin saçağa varması gecikir
const NIKO_SIDE := Vector3(-1.5, 0.0, 1.2)     # sedyenin arka solu, Tolga'nın solunda (sedye kuzeye bakar)
const NIKO_OMUZ := Vector3(-0.98, 0.0, 0.62)   # sert rüzgârda sokulduğu yer: Tolga'nın bir adım önünde, sırığın dibi
const FOG_START := Vector3(-12.0, 0.05, -44.0)

var city: ByzCity
var player: Player
var hud: Hud
var litter: Node3D
var icon: Node3D
var bearers: Array[Person] = []
var crowd: Array[Person] = []
var _cleared: Array[Person] = []
var kid: Person
## Dost Niko (niko_friend): alayda Tolga'nın yanında, selde saçağın önünde
var niko: Person
var _niko_steadied := 0         # Niko'nun omuz verdiği sert rüzgârlar
var _niko_omuz := 0.0           # 0 yanında yürür, 1 sırığı tutuyor
var _niko_omuz_t := 0.0
var _kid_elapsed := 0.0
var _eclipse_again := false    # 4b.3'te bir ay erken görülen tutulma anıldı
var meter: BalanceMeter
const YAGMUR := preload("res://scripts/level/yagmur.gd")
var rain: CPUParticles3D
var splash: CPUParticles3D
var hail: CPUParticles3D
var dome_light: Node3D
var _monk: Person         # Makarios: sis gününde sedyeden ayrılıp Ayasofya avlusunda konuşur
var phase := "intro"
var _outcome := ""
var _route := 0.0
var _balance := 0.0
var _gust := 0.0
var _gust_t := 2.0
var _gust_yeni := 0.0          # gelmekte olan rüzgâr: 0,7 sn önce duyulur ve görülür, sonra sırığa biner
var _gust_geliyor := false
var _ruzgar := 0.0             # yağmurun eğimi ve göstergedeki oklar
var _tempo := 0.0              # oyuncu alayla yürüyor mu (W): 0 duruyor, 1 adımı tutuyor
var _geri_t := 0.0
var stumbles := 0
var _kid_follow := false
var _kid_saved := false
var _photo := ""
var cam: TespitCam
var _flash_t := 3.0
var _t := 0.0
## Sel: sokağı kaplayan bulanık su (yükselir, akar), yüzeyinde yağmur halkaları; saçak altında kuru eşik taşı
var flood: Node3D
var _water: MeshInstance3D
var _water_mat: StandardMaterial3D
var _level := 0.0
const FLOOD_TOP := 0.42


func _ready() -> void:
	GameState.snapshot(24)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(false)
	hud.set_signal(0)
	city = ByzCity.new()
	city.yaya_yok = [Rect2(-2.6, -31.0, 5.2, 44.0), Rect2(-2.6, -21.5, 8.9, 11.0)]      # YAYA-1: alayın yolu (çeşme kıvrımıyla)
	add_child(city)
	city.niko.visible = false
	if GameState.autotest and GameState.autotest_variant.begins_with("niko"):
		GameState.flags["niko_friend"] = true
	if GameState.autotest and GameState.autotest_variant == "eclipse":
		GameState.flags["eclipse_seen"] = true        # 4b.3: tutulma bir ay erken, Nisan'da görüldü
	_build()
	if GameState.flags.get("niko_friend", false):
		_build_niko()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")


func _build() -> void:
	# Sedye: iki uzun sırık, üstünde kırmızı örtülü taht ve Hodegetria ikonası (Meryem ve Çocuk, altın zemin)
	litter = Node3D.new()
	litter.position = ROUTE_A      # bölüm kartı dururken de yolun başında (0,0,0'da saray eşyasının içindeydi)
	add_child(litter)
	# Sırıklar taşıyıcıların sağ omzunda (omuz 1.43 m): eskiden 1.25 m'de gövdelerinin ortasından geçiyordu
	if Mutfak.acik():
		# yontma sırıklar, kalas döşeme, üstünden dökülen sırma şeritli kızıl örtü (iki düz kutuydu)
		Mutfak.direkler(litter, [[Vector3(-0.55, LITTER_Y, -2.1), Vector3(-0.55, LITTER_Y, 2.1), 0.048], [Vector3(0.55, LITTER_Y, -2.1), Vector3(0.55, LITTER_Y, 2.1), 0.048],
			[Vector3(-0.66, LITTER_Y + 0.055, -0.62), Vector3(0.66, LITTER_Y + 0.055, -0.62), 0.035], [Vector3(-0.66, LITTER_Y + 0.055, 0.62), Vector3(0.66, LITTER_Y + 0.055, 0.62), 0.035]], Color("7a5836"), 24)
		var dk: Array = []
		for i in 5:
			dk.append([Vector3(0.25, 0.03, 1.42), Vector3(-0.52 + i * 0.26, LITTER_Y + 0.085, 0), Color("7a5836").darkened(0.08 * (i % 3))])
		Mutfak.kalaslar(litter, dk)
		Mutfak.masa_ortusu(litter, Vector3(0, LITTER_Y + 0.108, 0), Vector2(1.32, 1.44), 0.36, Color("7d1c25"), Color("d0a544"))
	else:
		for sx: float in [-0.55, 0.55]:
			Props.cyl(litter, 0.05, 4.2, Vector3(sx, LITTER_Y, 0), Color("6a4a2c"), Vector3(90, 0, 0), 6)
		Props.box(litter, Vector3(1.3, 0.12, 1.4), Vector3(0, LITTER_Y + 0.05, 0), Color("7a1e24"))
		Props.box(litter, Vector3(1.32, 0.35, 1.42), Vector3(0, LITTER_Y - 0.05, 0), Color("c8a040"))
	icon = Node3D.new()
	icon.position = Vector3(0, ICON_Y, 0)
	litter.add_child(icon)
	_build_icon(icon)
	# Taşıyıcılar: üç keşiş (önde iki, arkada biri); arka sol Tolga'nın yeri. İskeletin yük kolu gövdenin +x yanındadır (GDeri _ortak_yuk):
	# gidiş yönüne bakan taşıyıcı sırığın sağ yanında (sedyede +x) durur, sırık o omzunda, eli sırıkta. 0,42 m: baş sırığın içine girmesin
	for spec in [Vector3(-0.55 + 0.42, 0, -1.8), Vector3(0.55 + 0.42, 0, -1.8), Vector3(0.55 + 0.42, 0, 1.8)]:
		var b := Person.new({"coat": Color("2a2226"), "pants": Color("2a2226"), "robe": Color("2a2226"), "beard": true,
			"hair": Color("3a3030"), "hat": "none"})
		b.set_meta("gderi_tip", "biz_kesis")      # G25b: kadro modeli tipi
		# Sahnenin çocuğu: sedyenin çocuğuyken yürüdüğü bilinmiyor, ters yöne bakıp ayakları yapışık kayıyordu
		b.set_meta("yer", spec)
		b.position = ROUTE_A + Basis(Vector3.UP, PI) * spec
		b.set_meta("no_yield", true)
		b.set_meta("shoulder_load", true)
		b.set_activity("carry")
		add_child(b)
		bearers.append(b)
		if spec.z > 0.0:
			b.set_meta("spk", "SPK_MONK")       # Tolga'nın yanındaki (arka sağ) keşiş konuşur
		else:
			b.set_meta("no_talk", true)
	# Alayı izleyen ve arkasından yürüyen halk
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	# Sıra sıra (4 sıra, sırada 3-4 kişi, 0.8 m arayla): alayın yolunda sedyenin 3-6 m ardından yürürler (_place_litter)
	# Litani sırası (Bizans): önde haç ve alay fenerleri, ardından buhurdanlı rahipler ve ilahi okuyan keşişler, sonra
	# ikona; halk ikonanın ardından yürür. slot.y > 0: sedyenin önü (yolun ilerisi), < 0: arkası.
	var clergy := [
		["cross", Vector2(0.0, 6.2), Color("e8e0cc")],
		["fanari", Vector2(-0.9, 5.4), Color("3a3040")], ["fanari", Vector2(0.9, 5.4), Color("3a3040")],
		["censer", Vector2(-0.55, 3.9), Color("7a2a24")], ["censer", Vector2(0.55, 3.6), Color("8a6a2e")],
		["", Vector2(-0.6, 4.7), Color("2a2226")], ["", Vector2(0.6, 4.7), Color("2a2226")],
	]
	for c: Array in clergy:
		var priest: bool = c[0] == "censer"
		var p := Person.new({"coat": c[2], "pants": Color("2a2226"), "robe": c[2], "beard": true,
			"hair": Color("3a3030").lerp(Color("8a8680"), rng.randf() * 0.6), "hat": "priest" if priest else ("none" if c[0] == "cross" else "hood")})
		p.set_meta("gderi_tip", "biz_papaz" if priest else "biz_kesis")      # G25b: kadro modeli tipi
		p.set_meta("no_talk", true)
		p.set_meta("no_yield", true)
		p.set_meta("slot", c[1])
		p.position = ROUTE_A + Vector3(-(c[1] as Vector2).x, 0, (c[1] as Vector2).y)
		add_child(p)
		if c[0] != "":
			p.equip(c[0])
		crowd.append(p)
	# Halk: tunik ve pelerin (erkek), uzun entari ve başörtüsü (kadın); yağmurda başlıklı
	var tunics := [Color("6a5040"), Color("5a6a7a"), Color("7a4a3a"), Color("8a7a5a"), Color("4a4a5a"), Color("6a6040")]
	for i in 14:
		var woman := i % 3 == 0
		var t: Color = tunics[i % tunics.size()]
		var p := Person.new({"coat": t, "pants": Color("3a3028"), "robe": t.darkened(0.12), "skirt": woman,
			"hat": "scarf" if woman else ("hood" if i % 2 == 0 else "none"), "scarf": Color("5a4a3a").lerp(Color("8a6a5a"), (i % 4) / 3.0),
			"hair": Color("3a2a1e"), "mustache": i % 4 == 1, "beard": i % 5 == 2})
		p.set_meta("gderi_tip", "biz_kadin" if woman else "biz_erkek")      # G25b: kadro modeli tipi
		p.set_meta("no_talk", true)
		p.set_meta("no_yield", true)      # yerini _place_litter verir
		var row := i / 4
		var in_row := mini(4, 14 - row * 4)
		p.set_meta("slot", Vector2((i % 4 - (in_row - 1) * 0.5) * 0.8 + rng.randf_range(-0.1, 0.1), -3.4 - row * 1.0 + rng.randf_range(-0.15, 0.15)))
		var sl: Vector2 = p.get_meta("slot")
		p.position = ROUTE_A + Vector3(-sl.x, 0, sl.y)
		add_child(p)
		crowd.append(p)
	kid = Person.new({"coat": Color("c8603a"), "pants": Color("3a3a5a"), "hair": Color("5a3a1e"), "skin": Color("f0c8a0"), "child": true})
	kid.scale = Vector3.ONE * 0.8      # gerçek çocuk modeli zaten küçük: 0,6 ile 90 cm'lik kişi çıkıyordu
	kid.position = KID_POS
	kid.visible = false
	kid.set_meta("no_talk", true)
	kid.set_meta("spk", "SPK_KID")
	add_child(kid)
	# Saçak (sığınak): tahta sundurma
	# Evin cephesine yaslanır: duvar tarafı yüksek, cadde tarafı alçak; iki direk cadde tarafında
	if Mutfak.acik():
		_sacak()
		_esik_tasi()
	else:
		Props.box(self, Vector3(2.4, 0.12, 3.4), SHELTER + Vector3(0.1, 2.6, 0), Color("7a5634"), Vector3(0, 0, 10))
		for sz: float in [-1.5, 1.5]:
			Props.cyl(self, 0.07, 2.4, SHELTER + Vector3(-0.95, 1.2, sz), Color("5a3e26"), Vector3.ZERO, 5)
	# Kubbedeki ışık (25 Mayıs akşamı)
	dome_light = Node3D.new()
	dome_light.position = DOME_LIGHT
	dome_light.visible = false
	add_child(dome_light)
	_isik_agi()
	meter = BalanceMeter.new()
	meter.name = "Balance"
	meter.show_keys = true
	meter.label_text = GameState.tr_pad("UI_CH24_BALANCE2")
	meter.visible = false
	hud.add_child(meter)


## Evin cephesine yaslanan tahta sundurma: yontma direkler, payandalar, mertekler, aralıklı kalas örtü
func _sacak() -> void:
	var s := Node3D.new()
	s.name = "Sacak"
	s.position = SHELTER
	add_child(s)
	_sacak_n = s
	var eg := Basis(Vector3.BACK, deg_to_rad(10.0))
	var o := Vector3(0.1, 2.6, 0)
	var d: Array = []
	# Direkler kaldırımda, taş altlık üstünde; cadde yanı payandayla taşar (iki ince direk caddenin içine dikilmişti)
	var taslar: Array = []
	for sz: float in [-1.5, 1.5]:
		d.append([Vector3(-0.02, 0.26, sz), Vector3(-0.02, 2.44, sz), 0.085])
		d.append([Vector3(-0.02, 1.78, sz), Vector3(-0.02, 2.42, sz * 0.60), 0.045])
		d.append([Vector3(-0.02, 1.52, sz), Vector3(-0.88, 2.31, sz), 0.05])
		d.append([Vector3(-0.02, 1.95, sz), Vector3(0.48, 2.54, sz), 0.042])
		taslar.append([Vector3(0.33, 0.34, 0.33), Vector3(-0.02, 0.13, sz), 0.62])
	load("res://scripts/level/mekan_doku.gd").yontma(s, taslar, 0.0)
	d.append([Vector3(-0.02, 2.44, -1.75), Vector3(-0.02, 2.46, 1.75), 0.07])
	d.append([Vector3(-0.95, 2.35, -1.75), Vector3(-0.95, 2.37, 1.75), 0.05])
	d.append([Vector3(1.12, 2.72, -1.75), Vector3(1.12, 2.72, 1.75), 0.06])
	for k in 5:
		var z := -1.5 + k * 0.75
		d.append([o + eg * Vector3(-1.2, -0.06, z), o + eg * Vector3(1.15, -0.06, z), 0.045])
	Mutfak.direkler(s, d, Color("6b4c30"), 41)
	var l: Array = []
	for k in 9:      # kalaslar saçağa koşut, üstteki alttakinin üstüne biner (yağmur suyu akar)
		l.append([Vector3(3.5 + 0.07 * ((k * 2) % 3), 0.032, 0.32), o + eg * Vector3(-1.12 + k * 0.275, 0.005 + 0.012 * (k % 2), 0.02 * (k % 3 - 1)), Color("836040").darkened(0.07 * ((k * 5) % 4)), Basis(Vector3.BACK, deg_to_rad(6.5)) * Basis(Vector3.UP, PI * 0.5)])
	Mutfak.kalaslar(s, l)


var _sacak_n: Node3D


## Kapının önündeki yüksek eşik: baştan beri oradadır (sel başlayınca yerden bitiyordu). Üstünde üç kişiye yer var;
## caddeye bakan yüzü (x) eskisi gibi, yalnız kapı boyunca (z) uzun.
func _esik_tasi() -> void:
	Mutfak.kati(_sacak_n, Vector3(1.8, 0.5, 2.7), Vector3(0.2, 0.25, 0.0))
	var bl: Array = []
	var e := Vector3(0.2, 0, 0)
	for i in 3:
		for j in 4:
			bl.append([e + Vector3(-0.6 + i * 0.6, 0.0, -1.01 + j * 0.673), Vector3(0.585, 0.25, 0.655), 0.5 * ((i + j) % 3 - 1), Color("a39a88").darkened(0.05 * ((i + j * 2) % 4))])
	for i in 2:
		for j in 2:
			bl.append([e + Vector3(-0.45 + i * 0.9, 0.245, -0.675 + j * 1.35), Vector3(0.88, 0.245, 1.33), 0.3 * (i * 2 - 1), Color("aca391").darkened(0.05 * ((i + j) % 3))])
	Moloz.blok(_sacak_n, bl, "Tas_Esik")


## Dost Niko: şehirdeki nöbet yerinde değil (city.niko gizli kalır), alayda Tolga'nın yanında yürür.
func _build_niko() -> void:
	niko = Person.new({"face": "niko", "coat": Color("8a2b22"), "pants": Color("4a3a2a"), "hair": Color("2a1e14"), "hat": "helm",
		"mustache": true, "beard": true, "skin": Color("d9a07a")})
	niko.set_meta("spk", "SPK_NIKO")
	niko.set_meta("no_yield", true)
	niko.set_meta("no_talk", true)
	add_child(niko)


## Kişinin eli _uzan_hedef'e gider (0: bırakır). Yürüyen ya da boşta duran kişide kolu hazır klip oynatır, uzanan eli
## dinlemez (Niko'nun eli sırığa, çocuğunki arabaya ve Tolga'nın eline hiç değmiyordu): bu imle kol hedefe bırakılır.
## Gövdeyi o sürece sahne döndürür.
func _eli(kim: Person, w: float) -> void:
	kim._uzan_w = w
	if w > 0.01:
		kim.set_meta("geri_yuru", true)
	elif kim.has_meta("geri_yuru"):
		kim.remove_meta("geri_yuru")


## Niko alayda sedyenin arka solunda yürür; virajda bir evin köşesine girerse sedyeye doğru çekilir.
func _place_niko() -> void:
	# Sert rüzgârda bir adımda sırığa sokulur, eliyle kavrayıp iki üç saniye tutar, sonra yanına döner
	_niko_omuz_t -= get_process_delta_time()
	_niko_omuz = move_toward(_niko_omuz, 1.0 if _niko_omuz_t > 0.0 else 0.0, get_process_delta_time() * 2.6)
	niko._uzan_hedef = litter.to_global(Vector3(-0.55, LITTER_Y - 0.03, 0.42))
	niko._uzan_sol = true      # sırık gövdesinin -x yanında
	_eli(niko, smoothstep(0.35, 1.0, _niko_omuz))
	var at := litter.to_global(NIKO_SIDE.lerp(NIKO_OMUZ, smoothstep(0.0, 1.0, _niko_omuz)))
	at.y = litter.global_position.y
	var mid := litter.to_global(Vector3(-0.9, 0.0, 1.2))
	mid.y = at.y
	var prev := niko.global_position
	niko.global_position = at
	niko.global_rotation = Vector3(0, litter.global_rotation.y + PI, 0)      # alayla aynı yöne bakar (geri geri gidiyordu)
	for step in 6:
		if not Unclip.in_solid(niko, niko.global_position):
			break
		niko.global_position = niko.global_position.move_toward(mid, 0.12)
	# Virajda evin köşesini kesmesin: önceki yerinden yeni yerine giden yol bir duvardan geçiyorsa sedyenin ardına
	# (alayın yoluna) geçer (WALKTHRU: niko_slow'da köşedeki evin içinden geçiyordu)
	# Sedyenin ardına giden yol da katıyı kesiyorsa (ya da ardı katının içindeyse) bu kare yerinde kalır; alay köşeyi
	# dönünce yetişir. Eskiden ardına denetimsiz geçiyordu: 24 =niko'da saray kökünün katısından geçti (WALKTHRU SarayKok).
	if prev.distance_to(niko.global_position) < 1.5 and Unclip.crosses(niko, prev, niko.global_position):
		if not Unclip.crosses(niko, prev, mid) and not Unclip.in_solid(niko, mid):
			niko.global_position = mid
		else:
			niko.global_position = prev


## Hodegetria: yordamsal boyanmış pano (IconArt), iki yüzü de boyalı (alayda iki yandan görülür); yaldızlı çerçeve,
## kabaşon taşlar.
func _build_icon(root: Node3D) -> void:
	var gold := Color("a8842e")
	if Mutfak.acik():
		# yaldızlı gümüş kaplama çerçeve: pahlı kalın kenar, içte ince burgu, aralarda çakma gülçeler (düz çıtalardı)
		var o := preload("res://scripts/level/ofis.gd").new()
		o.kutu(Transform3D(Basis(), Vector3(0, 0.62, 0)), Vector3(0.92, 1.22, 0.06), 0.01, Color("4a2e1c"))
		for y: float in [0.0, 1.24]:
			o.kutu(Transform3D(Basis(), Vector3(0, y, 0)), Vector3(1.03, 0.09, 0.1), 0.022, gold, "parlak")
			o.boru(Vector3(-0.42, y + (0.056 if y < 0.5 else -0.056), 0.045), Vector3(0.42, y + (0.056 if y < 0.5 else -0.056), 0.045), 0.011, gold.darkened(0.25), "parlak", 8)
			o.boru(Vector3(-0.42, y + (0.056 if y < 0.5 else -0.056), -0.045), Vector3(0.42, y + (0.056 if y < 0.5 else -0.056), -0.045), 0.011, gold.darkened(0.25), "parlak", 8)
		for sx: float in [-0.47, 0.47]:
			o.kutu(Transform3D(Basis(), Vector3(sx, 0.62, 0)), Vector3(0.09, 1.2, 0.098), 0.022, gold, "parlak")
			for sz: float in [0.045, -0.045]:
				o.boru(Vector3(sx - signf(sx) * 0.056, 0.05, sz), Vector3(sx - signf(sx) * 0.056, 1.19, sz), 0.011, gold.darkened(0.25), "parlak", 8)
		for sz: float in [1.0, -1.0]:
			var B := Basis(Vector3.RIGHT, PI * 0.5 * sz)
			for p: Vector2 in [Vector2(-0.24, 0.0), Vector2(0.24, 0.0), Vector2(-0.24, 1.24), Vector2(0.24, 1.24), Vector2(-0.47, 0.31), Vector2(0.47, 0.31), Vector2(-0.47, 0.93), Vector2(0.47, 0.93)]:
				o.torna(Transform3D(B, Vector3(p.x, p.y, 0.048 * sz)), [[0.03, 0.0], [0.028, 0.006], [0.018, 0.006], [0.012, 0.012], [0.0, 0.013]], gold.lightened(0.12), 10, "parlak")
			for p: Vector2 in [Vector2(-0.47, 0.0), Vector2(0.47, 0.0), Vector2(-0.47, 1.24), Vector2(0.47, 1.24), Vector2(0.0, 1.24), Vector2(0.0, 0.0), Vector2(-0.47, 0.62), Vector2(0.47, 0.62)]:
				o.torna(Transform3D(B, Vector3(p.x, p.y, 0.047 * sz)), [[0.042, 0.0], [0.04, 0.008], [0.031, 0.01], [0.03, 0.002], [0.0, 0.002]], gold.darkened(0.1), 16, "parlak")
		o.kur(root)
	else:
		Props.box(root, Vector3(0.92, 1.22, 0.07), Vector3(0, 0.62, 0), Color("4a2e1c"))
		for y: float in [0.0, 1.24]:
			Props.box(root, Vector3(0.98, 0.07, 0.1), Vector3(0, y, 0), gold)
		for sx: float in [-0.47, 0.47]:
			Props.box(root, Vector3(0.07, 1.3, 0.1), Vector3(sx, 0.62, 0), gold)
	var gems := [Color("8a1a2a"), Color("1a5a4a"), Color("2a3a7a")]
	var spots := [Vector2(-0.47, 0.0), Vector2(0.47, 0.0), Vector2(-0.47, 1.24), Vector2(0.47, 1.24), Vector2(0.0, 1.24),
		Vector2(0.0, 0.0), Vector2(-0.47, 0.62), Vector2(0.47, 0.62)]
	for i in spots.size():
		for sz: float in [0.055, -0.055]:
			Props.ball(root, 0.028, Vector3(spots[i].x, spots[i].y, sz), gems[i % 3], Vector3(1, 1, 0.6), 14)
	var tex: ImageTexture = preload("res://scripts/level/icon_art.gd").hodegetria()
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.45
	m.metallic_specular = 0.6
	m.emission_enabled = true
	m.emission_texture = tex
	m.emission_energy_multiplier = 0.06
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for side: float in [1.0, -1.0]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.86, 1.14)
		q.mesh = qm
		q.material_override = m
		q.position = Vector3(0, 0.62, 0.037 * side)
		q.rotation.y = 0.0 if side > 0.0 else PI
		root.add_child(q)


## Islak zemin ve su birikintileri (fırtına): kaldırım koyulaşır ve parlar, alayın yolunda birikintiler.
var _puddles: Node3D


func _wet(on: bool) -> void:
	city.set_wet(1.0 if on else 0.0)
	if on and _puddles == null:
		# (on dört köşeli düz disklerdi) kıyısı girintili su: gürültüyle biçimlenen kenar, ıslak koyu çeper, gökten yansıyan parlaklık
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;
uniform sampler2D gurultu : hint_default_white, filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = texture(gurultu, wp.xz / 3.1).rg;
	vec2 g2 = texture(gurultu, wp.xz / 1.1 + 0.4).rg;
	float r = length(UV * 2.0 - 1.0) + (g.x - 0.5) * 1.1 + (g2.y - 0.5) * 0.3;
	float su = 1.0 - smoothstep(0.62, 0.68, r);
	float islak = 1.0 - smoothstep(0.66, 0.92, r);
	vec2 d = vec2(sin(wp.x * 23.0 + TIME * 5.0 + g.x * 9.0), cos(wp.z * 21.0 - TIME * 4.3 + g.y * 9.0)) * 0.035 * su;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(d.x, 0.0, d.y, 0.0)).xyz);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(vec3(0.05, 0.05, 0.055), mix(vec3(0.07, 0.08, 0.1), vec3(0.34, 0.38, 0.46), f), su);
	ROUGHNESS = mix(0.5, 0.05, su);
	SPECULAR = mix(0.3, 0.9, su);
	ALPHA = max(su * 0.86, islak * 0.42);
}
"""
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("gurultu", load("res://assets/textures/zemin_gurultu.png"))
		var pm := PlaneMesh.new()
		pm.size = Vector2(2.0, 2.0)
		_puddles = Node3D.new()
		add_child(_puddles)
		var rng := RandomNumberGenerator.new()
		rng.seed = 2405
		for i in 34:
			var z := rng.randf_range(-34.0, 12.0)
			var p := Vector3(_route_at(clampf((z - ROUTE_A.z) / (ROUTE_B.z - ROUTE_A.z), 0.0, 1.0)).x + rng.randf_range(-3.6, 3.6), 0.012, z)
			var d := MeshInstance3D.new()
			d.mesh = pm
			d.material_override = mat
			d.position = p
			var r := rng.randf_range(0.35, 1.1) * 1.45
			d.scale = Vector3(r, 1.0, r * rng.randf_range(0.45, 0.85))
			d.rotation.y = rng.randf() * TAU
			d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_puddles.add_child(d)
	if _puddles:
		_puddles.visible = on


## Hava bir anda değil "sn" saniyede döner: göğün, sisin, ortam ışığının ve güneşin şimdiki hâlinden hedefine
func _hava_gec(sn: float, uygula: Callable) -> void:
	var e := city.get("_env") as Environment
	var gun := city.get("_sun") as DirectionalLight3D
	var gok := (e.sky.sky_material as ShaderMaterial) if e and e.sky else null
	var ad := ["tepe", "orta", "ufuk", "pus", "isik_renk", "golge_renk", "hale_renk", "hale", "ufuk_ates", "ufuk_isi", "kume", "sirus", "obek", "tavan"]
	var oku := func() -> Array:
		var a: Array = [e.fog_density, e.fog_light_color, e.ambient_light_color, e.ambient_light_energy, gun.light_energy if gun else 0.0]
		for n: String in ad:
			a.append(gok.get_shader_parameter(n) if gok else null)
		return a
	if e == null or sn <= 0.0 or GameState.autotest or GameState.shots_dir != "":
		uygula.call()
		return
	var golge := gun != null and gun.shadow_enabled
	var bas: Array = oku.call()
	uygula.call()
	var son: Array = oku.call()
	var golge_son := gun != null and gun.shadow_enabled
	if gun:
		gun.shadow_enabled = golge       # güneş sönene dek gölgesi de durur
	_flash_t = maxf(_flash_t, sn + 0.6)      # şimşek ortam ışığını geri yazıyor: geçiş bitmeden çakmaz
	var yaz := func(k: float) -> void:
		var v: Array = []
		for i in bas.size():
			v.append(son[i] if typeof(bas[i]) != typeof(son[i]) or bas[i] == null else lerp(bas[i], son[i], k))
		e.fog_density = v[0]
		e.fog_light_color = v[1]
		e.ambient_light_color = v[2]
		e.ambient_light_energy = v[3]
		if gun:
			gun.light_energy = v[4]
		if gok:
			for i in ad.size():
				if v[5 + i] != null:
					gok.set_shader_parameter(ad[i], v[5 + i])
	yaz.call(0.0)
	var t := 0.0
	var son_k := 0.0
	var sehir := city
	while t < sn and is_inside_tree() and city == sehir:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		if t / sn - son_k > 0.03 or t >= sn:      # göğün yansıması her karede yeniden pişmesin
			son_k = t / sn
			yaz.call(smoothstep(0.0, 1.0, minf(son_k, 1.0)))
	if gun and is_instance_valid(gun) and city == sehir:
		gun.shadow_enabled = golge_son


func _storm(on: bool, hail_on := false) -> void:
	if rain == null:
		# Sağanak: yoğun, uzun izli damlalar; yerde sıçrayan damlacıklar
		rain = _particles(2800, Vector3(0.02, 1.1, 0.02), Color(0.78, 0.84, 0.95, 0.55), -40.0, 1.0)
		rain.emission_box_extents = Vector3(16, 1, 16)
		YAGMUR.giydir(rain, "damla", Color(0.80, 0.86, 0.95), -1.0, SHELTER)
		hail = _particles(160, Vector3(0.06, 0.06, 0.06), Color("f4f6fa"), -30.0, 1.4)
		# Dolu tanesi yuvarlaktır: 6 cm'lik düz beyaz küptü
		var tane := SphereMesh.new()
		tane.radius = 0.017
		tane.height = 0.042
		tane.radial_segments = 10
		tane.rings = 5
		tane.material = (hail.mesh as BoxMesh).material
		hail.mesh = tane
		hail.amount = 420
		hail.scale_amount_min = 0.6
		hail.scale_amount_max = 1.25
		splash = _particles(520, Vector3(0.035, 0.035, 0.035), Color(0.86, 0.9, 0.98, 0.6), -9.0, 0.28)
		splash.position = Vector3(0, 0.03, 0)
		splash.emission_box_extents = Vector3(11, 0.01, 11)
		splash.direction = Vector3.UP
		splash.spread = 35.0
		splash.initial_velocity_min = 0.9
		splash.initial_velocity_max = 1.7
		YAGMUR.giydir(splash, "sicrama", Color(0.86, 0.90, 0.97), -1.0, SHELTER)
	rain.emitting = on
	splash.emitting = on
	hail.emitting = hail_on
	_wet(on)
	Audio.ambience("amb_rain" if on else "amb_city_day")
	var e := city.get("_env") as Environment
	var sm := city.get("_sky_mat") as ProceduralSkyMaterial
	if e and on:
		e.fog_enabled = true
		e.fog_light_color = Color("5a6070")
		e.fog_density = 0.02
		e.ambient_light_color = Color("8a90a0")
	if sm and on:
		sm.sky_top_color = Color("3a4050")
		sm.sky_horizon_color = Color("6a7080")
	if on:
		city.gok_boya(Color("3a4050"), Color("6a7080"), Color("8a92a0"), Color("4a5160"), 0.0, 1.0)
	var sun := city.get("_sun") as DirectionalLight3D
	if sun and on:
		sun.light_energy = 0.12
		sun.shadow_enabled = false       # bulut altında keskin güneş gölgesi olmaz
	if e and on:
		e.ambient_light_energy = 0.45
		e.fog_density = 0.028


func _particles(n: int, size: Vector3, col: Color, grav: float, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(14, 1, 14)
	p.position = Vector3(0, 9, 0)
	p.direction = Vector3(0.15, -1, 0)
	p.spread = 4.0
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 18.0
	p.gravity = Vector3(0, grav, 0)
	var m := BoxMesh.new()
	m.size = size
	# Yağmur, sıçrayan damla ve dolu saçağın örtüsünün altında çizilmez (tahtanın içinden geçip çocuğun önüne düşüyordu)
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform vec4 renk : source_color;
uniform vec3 sacak;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 q = wp - sacak;
	if (q.y < 2.55 && q.x > -1.1 && q.x < 1.3 && abs(q.z) < 1.72) discard;
	ALBEDO = renk.rgb * mix(0.62, 1.0, NORMAL.y * 0.5 + 0.5);
	ALPHA = renk.a * smoothstep(0.9, 2.6, -VERTEX.z);      // göze yakın damla kalın çubuk gibi duruyordu
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("renk", col)
	mat.set_shader_parameter("sacak", SHELTER)
	m.material = mat
	p.mesh = m
	p.emitting = false
	player.add_child(p)
	return p


## Tek harita: alay sur tarafındaki caddedeydi; sisli gün Ayasofya'nın gerçek yerinde (hub'ın Ayasofya parçası).
## Eski parça hemen ağaçtan çıkar (dünyanın paylaşılan zemin ayarları yeni parçayla karışmasın).
## Perdeyi çağıran kapatır (GameState.kurulum_perdesi_kapat): sis ve kişiler de altında kurulsun.
func _to_ayasofya() -> void:
	if city.part == "aya":
		return
	# G19: siyah kararma altında yükleme perdesi (çekim yolunda yalnız nabız)
	await GameState.kurulum_perdesi_bekle(scene_file_path, "ayasofya", player)
	var old := city
	remove_child(old)
	old.queue_free()
	# TAŞIMA-12: ilk yarının hub'ı v2'deydi (yeni sur); Ayasofya parçası eski dünyada kurulur: v2'nin durağan durumu
	# (aktif bölge, dönüşüm, harita, IstGeo kaydırması) bırakılmazsa yeni parça v2 açık sanar
	if IstBaglama.aktif():
		IstBaglama.birak()
	city = ByzCity.new()
	city.part = "aya"
	add_child(city)
	_kule_tepesi()


func _fog(yogun := 0.045) -> void:
	_storm(false)
	var e := city.get("_env") as Environment
	if e:
		e.fog_enabled = true
		e.fog_light_color = Color("c8c8c8")
		e.fog_density = yogun
		e.fog_sky_affect = 0.9
		e.ambient_light_color = Color("b0b0b0")
		e.ambient_light_energy = 0.45
	# Koyu siste gök de sistir (Look fog_sky_affect'i 0,15'e çekiyordu: sis duvarının üstünde masmavi gök kalıyordu)
	var sm := city.get("_sky_mat") as ProceduralSkyMaterial
	if sm:
		sm.set_meta("look_done", true)
		sm.set_meta("bulutsuz", true)
		sm.sky_cover = null
		sm.sky_top_color = Color("b4b7bb")
		sm.sky_horizon_color = Color("c8c8c8")
		sm.ground_horizon_color = Color("c8c8c8")
		sm.ground_bottom_color = Color("a8a8a6")
	city.gok_boya(Color("b8babd"), Color("c8c8c8"), Color("d0d0d0"), Color("b0b2b5"))
	var sun := city.get("_sun") as DirectionalLight3D
	if sun:
		sun.light_energy = 0.4


func _evening() -> void:
	var e := city.get("_env") as Environment
	if e:
		e.fog_density = 0.012
		e.fog_light_color = Color("4a4050")
		e.ambient_light_color = Color("6a6078")
		e.ambient_light_energy = 0.7
	var sm := city.get("_sky_mat") as ProceduralSkyMaterial
	if sm:
		sm.sky_top_color = Color("2a2a48")
		sm.sky_horizon_color = Color("8a5a60")
	city.gok_boya(Color("2a2a48"), Color("8a5a60"), Color("a87468"), Color("3c3450"), 0.7)
	var sun := city.get("_sun") as DirectionalLight3D
	if sun:
		sun.light_energy = 0.15


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH24_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH24_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	_clear_route()
	_place_litter(0.0)
	player.pinned = true
	player.show_remote(false)
	_seat()
	if niko:
		_place_niko()             # alay başlamadan Tolga'nın yanında (eskiden ilk adıma kadar dünya merkezindeydi)
	player.face(litter.global_position + Vector3(0, 1.6, 4.0))
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	await hud.say("SPK_NIHAT", "D24_N_01")
	# Sırık omza gelir gelmez alay yürür: "Adımını bizimle at" sözü adım atarken dinlenir (30 sn donuk duruluyordu)
	player.frozen = false
	phase = "carry"
	meter.visible = true
	hud.set_objective(tr("UI_OBJ24_CARRY"))
	_yol_sozleri()
	await get_tree().create_timer(2.0, false).timeout
	while phase == "carry" and _yol_konusma and _route < 0.4:
		await get_tree().process_frame
	_firtina = true
	if phase == "carry":
		_hava_gec(5.0, _storm.bind(true))      # açık gün 5 sn'de kararır (tek karede fırtınaya dönüyordu)
	while phase == "carry":
		await get_tree().process_frame
	await _slip()
	await _kid_step()
	await _niko_veda()
	await _fog_day()
	await _end_chapter()


var _yol_konusma := true
var _yol_bitti := false        # yolda söylenecekler (yağmur sözü dahil) bitti: ikona ancak bundan sonra kayar
var _firtina := false


## Alay yürürken konuşulanlar: keşiş, Niko, (tutulmayı gördüyse) iç ses; ardından yağmur başlayınca keşişin sözü.
## Niko'nun selamı öndedir; alay durduysa kalan söz başlamaz (ikona devrilmişken sakin selamlaşma duyuluyordu)
func _yol_sozleri() -> void:
	await hud.soz_akisi([["SPK_TOLGA", "D24_T_01"], ["SPK_MONK", "D24_M_01"]])
	if niko and phase == "carry":
		await hud.soz_akisi([["SPK_NIKO", "D24_NK_01"], ["SPK_TOLGA", "D24_T_NK_01"]])
	# Bölüm 4b.3: iki gece önceki tutulmayı Tolga bir ay erken, Nisan'da surların hücresinden görmüştü
	if GameState.flags.get("eclipse_seen", false) and phase == "carry":
		_eclipse_again = true
		await hud.think("SPK_TOLGA", "D24_T_ECLIPSE")     # "(Kendi kendine)": iç ses, söylenmez
	_yol_konusma = false
	while is_inside_tree() and phase == "carry" and not _firtina:
		await get_tree().process_frame
	if is_inside_tree() and phase == "carry":
		await get_tree().create_timer(1.2, false).timeout
		await hud.soz_akisi([["SPK_MONK", "D24_M_RAIN"]])
	_yol_bitti = true


## Alayın yolu: cadde boyunca, meydandaki çeşmenin (0, -16) doğusundan kıvrılarak geçer.
const FOUNTAIN_Z := -16.0
const LITTER_Y := 1.48          # sırıkların yüksekliği (taşıyıcının omzu)
const ICON_Y := LITTER_Y + 0.15


func _route_at(k: float) -> Vector3:
	var p := ROUTE_A.lerp(ROUTE_B, k)
	var d := (p.z - FOUNTAIN_Z) / 6.0
	# Çeşme havuzu (r 2) ile alayın en içteki sırası (1.3) arasında boşluk kalsın; en dıştaki sıra da virajın başında
	# doğudaki son evin (x 4.5, z -13.75'e kadar) köşesini sıyırmasın
	p.x += 4.0 * exp(-d * d * 2.4)
	return p


func _place_litter(k: float) -> void:
	var p := _route_at(k)
	var ahead := _route_at(minf(k + 0.01, 1.0)) - _route_at(maxf(k - 0.01, 0.0))
	litter.global_position = p
	litter.rotation.y = atan2(ahead.x, ahead.z) + PI      # sedye kuzeye bakar: önü -z
	# Sedyenin taşıyıcıları virajın başında doğudaki evin köşesine girmesin: biri bir katının içindeyse sedye batıya kayar
	for step in 6:
		var hit := false
		for b in bearers:
			if Unclip.in_solid(b, _tasiyici_yer(b)):
				hit = true
				break
		if not hit:
			break
		litter.global_position.x -= 0.12
	for b in bearers:
		b.global_position = _tasiyici_yer(b)
		b.global_rotation = Vector3(0, litter.rotation.y + PI, 0)      # gidiş yönüne bakar, sırık sağ omzunda
	# Ardından yürüyen halk: yolun kendisinde, kendi sıralarında (sedyeye yapışık bir blok gibi virajda tezgâhlara girmesin)
	var route_len := ROUTE_A.distance_to(ROUTE_B)
	for c in crowd:
		if not is_instance_valid(c) or not c.has_meta("slot"):
			continue
		var slot: Vector2 = c.get_meta("slot")
		var kk := k + slot.y / route_len
		var at := _route_at(clampf(kk, 0.0, 1.0)) + Vector3(0, 0, (maxf(kk - 1.0, 0.0) + minf(kk, 0.0)) * route_len)
		# Herkes alayın gittiği yöne bakar ve yürür (geri geri yürüyen yok)
		var dir := (_route_at(clampf(kk + 0.01, 0.0, 1.0)) - _route_at(clampf(kk - 0.01, 0.0, 1.0))).normalized()
		if dir.length() < 0.5:
			dir = Vector3.BACK
		var side := dir.cross(Vector3.UP).normalized()
		c.global_position = at + side * slot.x
		c.rotation.y = atan2(dir.x, dir.z)
		# Virajın iç kenarında evin köşesine giren yolun ortasına doğru çekilir
		var mid := at
		for step in 6:
			if not Unclip.in_solid(c, c.global_position):
				break
			c.global_position = c.global_position.move_toward(Vector3(mid.x, c.global_position.y, mid.z), 0.3)
	# Virajda arka arkaya iki sıradakiler birbirinin içine girmesin: 0,55 m'den yakın ikisi ayrılır
	for it in 2:
		for i in crowd.size():
			var a: Node3D = crowd[i]
			if not is_instance_valid(a) or not a.has_meta("slot"):
				continue
			for j in range(i + 1, crowd.size()):
				var b: Node3D = crowd[j]
				if not is_instance_valid(b) or not b.has_meta("slot"):
					continue
				var d := Vector3(a.global_position.x - b.global_position.x, 0, a.global_position.z - b.global_position.z)
				var l := d.length()
				if l < 0.55:
					var n := d / l if l > 0.01 else Vector3.RIGHT
					a.global_position += n * (0.55 - l) * 0.5
					b.global_position -= n * (0.55 - l) * 0.5


## Taşıyıcının sırığın altındaki yeri (sedyenin yalpası ayağını kaydırmaz)
func _tasiyici_yer(b: Person) -> Vector3:
	return litter.global_position + Basis(Vector3.UP, litter.rotation.y) * (b.get_meta("yer") as Vector3)


func _tasiyicilar(gorun: bool) -> void:
	litter.visible = gorun
	for b in bearers:
		b.visible = gorun


## Alayın yolundaki (sedyenin ve ardındaki halkın geçtiği 2.6 m'lik şerit) şehir halkı kenara çekilir: alay geçerken
## yol açılır (içlerinden geçilmesin).
func _clear_route() -> void:
	for n in get_tree().get_nodes_in_group("persons"):
		var p := n as Person
		# Şehrin kendi Niko'su bu bölümde gizli kalır (sisli günde de sokağa dönmez)
		if p == null or p in crowd or p in bearers or p == kid or p == niko or p == city.niko:
			continue
		var z := p.global_position.z
		var k := (z - ROUTE_A.z) / (ROUTE_B.z - ROUTE_A.z)
		if k < -0.25 or k > 1.25:
			continue
		var rx := _route_at(clampf(k, 0.0, 1.0)).x
		if absf(p.global_position.x - rx) < 2.3:
			p.visible = false
			_cleared.append(p)


func _seat() -> void:
	# Arka sol sırık (sedye kuzeye bakar: arka taraf +z); sırık Tolga'nın sağ omzunda
	player.global_position = litter.to_global(Vector3(-0.55 - 0.35, 0.05, 1.8))
	# Sol el de sırıkta, biraz önde (taşırken el hiç görünmüyordu)
	var lp := player.camera.to_local(litter.to_global(Vector3(-0.55, LITTER_Y, 1.2)))
	player.free_hold = lp if lp.z < -0.3 else Vector3.INF


func _process(delta: float) -> void:
	_t += delta
	match phase:
		"carry":
			# "Adımını bizimle at": alay oyuncunun adımıyla yürür; durursa sırığın ucu geride kalır, sedye ondan yana çeker
			_tempo = move_toward(_tempo, 1.0 if GameState.autotest else clampf(Input.get_axis("move_back", "move_forward"), 0.0, 1.0), delta * 1.6)
			# Söz sürerken alay ağırlaşır, 0,68'i geçmez: ikona söz bitince kayar
			var agir := 1.0 if _yol_bitti else clampf((0.70 - _route) / 0.2, 0.1, 1.0)
			_route = minf(_route + delta / (12.0 if GameState.autotest else 38.0) * lerpf(0.3, 1.12, _tempo) * agir, 1.0 if _yol_bitti else 0.68)
			_place_litter(_route)
			_seat()
			if niko:
				_place_niko()
			_gust_t -= delta
			if _gust_t <= 0.0 and not _gust_geliyor:
				# Rüzgâr binmeden 0,7 sn önce uğuldar, yağmur eğilir, göstergede ok çıkar: karşı koymak öngörüyle olur
				_gust_geliyor = true
				_gust_t = 0.7
				_gust_yeni = randf_range(-1.0, 1.0) * (0.6 + _route)
				if absf(_gust_yeni) > 0.35:
					Audio.sfx("whoosh_fly", -17.0 + 6.0 * absf(_gust_yeni), 0.42)
			elif _gust_t <= 0.0:
				_gust_geliyor = false
				_gust_t = randf_range(1.2, 2.6)
				_gust = _gust_yeni
				# Niko sert rüzgârda sırığa omuz verir: rüzgârın yarısını o karşılar
				if niko and absf(_gust) > 0.8:
					_niko_steadied += 1
					_niko_omuz_t = 2.4
			# Sözü omzu sırıktayken söyler; sırası gelip bitene dek omzunu çekmez
			if niko and not _niko_soz and _niko_omuz_t > 0.0 and _uyari_soz == "":
				_niko_soz = true
				_uyari("SPK_NIKO", "D24_NK_GUST", 2.2)
			if _uyari_soz == "D24_NK_GUST":
				_niko_omuz_t = maxf(_niko_omuz_t, 0.6)
			_ruzgar = lerpf(_ruzgar, _gust_yeni if _gust_geliyor else _gust, clampf(delta * 5.0, 0.0, 1.0))
			meter.ruzgar = _ruzgar
			if rain and rain.emitting:
				var yan := player.global_basis.inverse() * litter.global_basis.x
				rain.direction = (Vector3.DOWN + yan * _ruzgar * 0.45).normalized()
			_geri_t = _geri_t + delta if _tempo < 0.25 else 0.0
			if _geri_t > 1.2:
				_balance -= 0.55 * delta       # geride kalan sol arka uç aşağı çeker
			if _geri_t > 4.0:
				_geri_t = 1.3
				_uyari("SPK_MONK", "D24_M_STUMBLE", 2.0)
			var input := Input.get_axis("move_left", "move_right")
			if GameState.autotest:
				input = -signf(_balance) * 0.9
			_balance += (_gust * (0.3 if niko else 0.55) + input * 1.6) * delta
			_balance = lerpf(_balance, 0.0, delta * 0.15)
			meter.value = _balance
			litter.rotation.z = _balance * 0.12
			if absf(_balance) >= 1.0:
				stumbles += 1
				_balance = signf(_balance) * 0.5
				player.shake(0.4)
				# Sedye sarsılır: Tolga yalpalar, ikona çerçevesinde sallanır (yalnız ekran sarsıntısıydı)
				player.stagger(0.5)
				player.flail(0.4)
				Audio.sfx("crowd_gasp", -12.0, 1.1)
				if is_instance_valid(icon):
					var it := icon.create_tween()
					it.tween_property(icon, "rotation:z", signf(_balance) * 0.22, 0.12).set_trans(Tween.TRANS_SINE)
					it.tween_property(icon, "rotation:z", -signf(_balance) * 0.1, 0.25).set_trans(Tween.TRANS_SINE)
					it.tween_property(icon, "rotation:z", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
				_uyari("SPK_MONK", "D24_M_STUMBLE", 2.0)
			if _route >= SLIP_AT:
				phase = "slip"
			_lightning(delta)
		"slip":
			_su_ak(delta)
		"kid":
			_lightning(delta)
			_su_ak(delta)
			player.speed_mult = 0.72 if player.global_position.y < _level + 0.1 else 1.0
			_enkaz_akit(delta)
			if _kid_follow:
				# Kural eskisi gibi: çocuk suda 2,7 m/sn yürür, yürüyen oyuncuya yetişir, koşanın elinden 2,6 m'de kayar.
				# Ölçü görünmeyen izde (_kid_iz); çocuğun kendisi Tolga'nın solunda, elinden tutulmuş, geri kaldıkça kol gerilir
				var to := player.global_position - _kid_iz
				to.y = 0.0
				if to.length() > 1.3:
					_kid_iz += to.normalized() * minf(to.length() - 1.2, 2.7 * delta)
				_el_ele(delta, clampf(inverse_lerp(1.45, 2.6, to.length()), 0.0, 1.0))
				var ks := Vector2(_kid_iz.x - SHELTER.x, _kid_iz.z - SHELTER.z).length()
				var ps := Vector2(player.global_position.x - SHELTER.x, player.global_position.z - SHELTER.z).length()
				# Eşik taşına dayanan oyuncunun ardındaki çocuk 2,3 m'de kalıyor, kurtarma sayılmıyordu
				if ks < 2.2 or (ps < 1.75 and ks < 3.2):
					_kid_saved = true
				elif to.length() > 2.6 and not GameState.autotest:
					_el_kaydi()
	var m := meter
	var vs := get_viewport().get_visible_rect().size
	m.position = Vector2((vs.x - m.size.x) * 0.5, vs.y - 372.0)      # konuşma kutusunun üstünde (keşişin sözüyle üst üste biniyordu)


func _su_ak(delta: float) -> void:
	if _water_mat:
		_water_mat.uv1_offset.y -= delta * 0.08      # su sokak boyunca akar
		_water_mat.uv1_offset.x = sin(_t * 0.3) * 0.02


var _uyari_soz := ""
var _tokez_t := -9.0
var _niko_soz := false


## Yürürken gelen uyarı yol sohbetinin bitmesini beklemez, o anki satırın ardından söylenir. Biri beklerken yenisi istenmez;
## tökezleme uyarısı 6 sn'de bir (sık tökezleyende üst üste birikmesin)
func _uyari(kim: String, soz: String, sn: float) -> void:
	if _uyari_soz != "" or (soz == "D24_M_STUMBLE" and _t - _tokez_t < 6.0):
		return
	_uyari_soz = soz
	await hud.bark(kim, soz, sn, true)
	_uyari_soz = ""
	if soz == "D24_M_STUMBLE":
		_tokez_t = _t


## Sel cadde boyunca akar: suyun içindeki oyuncuyu da sürükler, su yükseldikçe daha çok
func _physics_process(delta: float) -> void:
	if phase == "kid" and not _kid_saved and flood and not player.frozen and not player.pinned and player.global_position.y < _level + 0.1:
		player.move_and_collide(Vector3(0, 0, lerpf(0.35, 1.1, _level / FLOOD_TOP)) * delta)


var _kid_iz := Vector3.ZERO      # çocuğun kural ölçüsündeki yeri (oyuncuyu 1,2 m arkadan izler)


## Çocuk Tolga'nın sol önünde, sağ eli Tolga'nın sol elinde. ger 0: el gevşek, 1: çocuk geride, kol gergin (kaymak üzere)
func _el_ele(delta: float, ger: float) -> void:
	var b := Basis(Vector3.UP, player.global_rotation.y)
	var yan := player.global_position + b * Vector3(-0.62, 0, -0.98)
	yan.y = kid.global_position.y
	if Unclip.in_solid(kid, yan):
		yan = _kid_iz
	var hedef := yan.lerp(_kid_iz, ger)
	hedef.y = kid.global_position.y
	var adim := hedef - kid.global_position
	kid.global_position = kid.global_position.move_toward(hedef, 4.2 * delta)
	var fy := Unclip.floor_y(kid, kid.global_position, 0.6, 1.0)      # görünen zemin: eşik taşının, basamağın içinden geçmesin
	if not is_nan(fy):
		kid.global_position.y = fy
	if adim.length() > 0.05:
		kid.rotation.y = lerp_angle(kid.rotation.y, atan2(adim.x, adim.z), clampf(delta * 7.0, 0.0, 1.0))
	if GameState.autotest:
		return
	var el := player.global_position + b * Vector3(-0.42, 1.10, -0.80).lerp(Vector3(-0.60, 1.18, -0.45), ger)
	kid._uzan_hedef = el
	kid._uzan_sol = true      # Tolga çocuğun -x yanında
	_eli(kid, move_toward(kid._uzan_w, 1.0, delta * 4.0))
	var yl := player.camera.to_local(el)
	player.free_hold = Vector3(yl.x, yl.y, minf(yl.z, -0.34))


func _el_birak() -> void:
	player.free_hold = Vector3.INF
	_eli(kid, 0.0)


## Elini bırakan çocuk durup ağlar: dönüp yeniden tutulur
func _el_kaydi() -> void:
	_kid_follow = false
	_el_birak()
	hud.bark("SPK_KID", "D24_K_HELP", 3.0)
	kid.emote("tearful")
	hud.set_objective(tr("UI_OBJ24_KID"), kid, 1.3)
	hud.set_prompt(tr("UI_CH24_HAND"))
	get_tree().create_timer(2.6, false).timeout.connect(func(): if phase == "kid": _on_focus(player.focus_id))


## Selin sürüklediği eşya: fıçı, sandık, tahtalar. Çarpan sendeletir. [düğüm, hız, sallanma payı]
var _enkaz: Array = []
var _carp_t := 0.0


func _enkaz_kur() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2424
	for i in 7:
		var n := Node3D.new()
		flood.add_child(n)
		n.position = Vector3([-1.9, 0.9, 2.3, -0.6, 1.7, -2.6, 0.2][i], 0.2, -9.0 - i * 4.2)
		n.rotation.y = rng.randf() * TAU
		match i % 3:
			0:
				var f := Node3D.new()
				n.add_child(f)
				Mutfak.fici(f, Vector3(0, -0.45, 0), 0.0, 0.8)
				f.rotation.z = PI * 0.5
			1:
				Mutfak.kalaslar(n, [[Vector3(0.24, 0.05, 2.0), Vector3.ZERO, Color("6f4e2f")], [Vector3(0.2, 0.05, 1.5), Vector3(0.27, 0.012, 0.2), Color("5f4227")]])
			_:
				Mutfak.sandik(n, Vector3(0, -0.28, 0), Vector3(0.62, 0.45, 0.5), 12.0)
		for b in n.find_children("*", "CollisionObject3D", true, false):
			(b as CollisionObject3D).collision_layer = 0
		_enkaz.append([n, rng.randf_range(1.5, 2.2), rng.randf() * TAU, n.position.x])


func _enkaz_akit(delta: float) -> void:
	_carp_t -= delta
	for e: Array in _enkaz:
		var n: Node3D = e[0]
		if not is_instance_valid(n):
			continue
		n.position.z += float(e[1]) * delta
		if n.position.z > 14.0:
			n.position.z = -24.0
		# Devrik arabaya gelen eşya yanından sıyrılır (çocuğun içinden geçmesin)
		var ya := n.position.x - KID_POS.x if absf(n.position.x - KID_POS.x) > 0.01 else 0.1
		var hx: float = float(e[3]) if absf(n.position.z - KID_POS.z) > 2.6 or absf(float(e[3]) - KID_POS.x) > 1.3 else KID_POS.x + signf(ya) * 1.35
		n.position.x = move_toward(n.position.x, hx, delta * 1.1)
		n.position.y = _level - 0.05 + sin(_t * 2.1 + float(e[2])) * 0.03
		n.rotation.y += delta * 0.25
		n.rotation.x = sin(_t * 1.7 + float(e[2])) * 0.06
		var d := n.global_position - player.global_position
		d.y = 0.0
		if d.length() < 0.75 and _carp_t <= 0.0 and not player.frozen:
			_carp_t = 1.2
			player.stagger(0.55)
			player.shake(0.35)
			Audio.sfx("wood_creak", -6.0, 1.2)
			Audio.sfx("splash", -10.0)


func _lightning(delta: float) -> void:
	if rain == null or not rain.emitting:
		return
	_flash_t -= delta
	if _flash_t > 0.0:
		return
	_flash_t = randf_range(3.0, 7.0)
	var e := city.get("_env") as Environment
	if e == null:
		return
	var was := e.ambient_light_energy
	e.ambient_light_energy = 3.0
	create_tween().tween_property(e, "ambient_light_energy", was, 0.25)
	get_tree().create_timer(0.6, false).timeout.connect(func(): Audio.sfx("explosion_big", -20.0, 0.45))


## Dolu ve fırtınanın doruğu: ikona taşıyıcıdan kayar. Tolga'nın dengesiyle ilgisi yoktur.
func _slip() -> void:
	player.frozen = true
	meter.visible = false
	hud.set_objective("")
	_storm(true, true)
	Audio.sfx("crowd_gasp", -2.0)
	if not GameState.autotest or GameState.pace:
		await _don(icon.global_position, 0.35)      # yana bakan oyuncu kayışı kaçırıyordu
	var tw := create_tween()
	tw.tween_property(icon, "rotation:x", deg_to_rad(DUSUK_ACI), 0.35).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(icon, "position", Vector3(0, ICON_Y - 0.10, -0.62), 0.35)
	await tw.finished
	# "Kaydı!" denirken herkes ikonaya atılır; öteki iki söz kaldırırken akar (on saniye kimse uzanmıyordu)
	hud.soz_akisi([["SPK_MONK", "D24_M_SLIP"], ["SPK_TOLGA", "D24_T_SLIP"], ["SPK_NIHAT", "D24_N_SLIP"]], {"is": true})
	await _ikona_kaldir()
	player.free_look = true
	await hud.soz_bitsin()
	# "Sokaklar sel": su bu söz boyunca taşların arasından yükselir (tek karede bütün caddeyi kaplıyordu)
	_build_flood()
	_set_flood(-0.24)
	Audio.sfx("splash", -10.0, 0.6)
	create_tween().tween_method(_set_flood, -0.24, 0.12, 0.05 if GameState.autotest else 3.8).set_trans(Tween.TRANS_SINE)
	Stage.oyuncu_don(player, litter.to_global(Vector3(-2.6, 0.0, -4.6)), 0.0 if GameState.autotest else 0.7)      # bakış suyun geldiği yola iner
	await hud.say("SPK_MONK", "D24_M_STOP")
	player.free_look = false


const DUSUK_ACI := -58.0      # öne devrilir, öndeki taşıyıcıların başına değmeden sedyenin kenarında kalır


## Bakış t sn'de noktaya döner
func _don(nokta: Vector3, t: float) -> void:
	var y0 := player.rotation.y
	var x0 := player.camera.rotation.x
	var yon := nokta - player.camera.global_position
	var y1 := atan2(-yon.x, -yon.z)
	var x1 := atan2(yon.y, Vector2(yon.x, yon.z).length())
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		player.rotation.y = lerp_angle(y0, y1, k)
		player.camera.rotation.x = lerpf(x0, x1, k), 0.0, 1.0, t).set_trans(Tween.TRANS_SINE)
	await tw.finished


## Kayan ikona yerine omuz omuza kaldırılır (kaynaklarda: kurşun gibi ağırlaştı, güçlükle kaldırıldı). E basılı tutulur;
## rüzgâr binince yük yerinde sayar, bırakılırsa ağır ağır iner. Oyuncu el atmazsa keşişler uzun uğraşla kaldırır.
func _ikona_kaldir() -> void:
	hud.set_objective(tr("UI_OBJ24_LIFT"), icon, 0.7)
	hud.set_qte(tr("UI_QTE24_LIFT"))
	_yardima_gel()
	# Tolga sırığı ardındakine bırakıp ikonanın yanına bir adım atar
	player.free_hold = Vector3.INF
	var yanina := create_tween()
	yanina.tween_property(player, "global_position", litter.to_global(Vector3(-1.04, 0.05, 0.0)), 0.05 if GameState.autotest else 0.55).set_trans(Tween.TRANS_SINE)
	await yanina.finished
	player.face(icon.to_global(Vector3(0, 0.5, 0)))
	var bas_y := icon.position
	var k := 0.0
	var t := 0.0
	var soluk := 0.0
	while k < 1.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		soluk -= dt
		var ruz := sin(t * 1.9) > 0.55      # rüzgârın bindiği anlar: yağmur yatar, yük ağırlaşır
		_ruzgar = lerpf(_ruzgar, 1.0 if ruz else 0.1, clampf(dt * 4.0, 0.0, 1.0))
		if rain:
			rain.direction = (Vector3.DOWN + player.global_basis.inverse() * litter.global_basis.x * _ruzgar * 0.45).normalized()
		if GameState.autotest:
			k += dt * 2.0
		elif Input.is_action_pressed("interact"):
			k += dt / 3.4 * (0.15 if ruz else 1.0)
			if soluk <= 0.0:
				soluk = 1.5
				Audio.sfx("heave_shout", -9.0, 0.95)
				player.shake(0.12)
		elif t <= 7.0:      # keşişler yüklenince artık inmez (hiç basmayan oyuncuda ikona hiç kalkmıyor, bölüm kilitleniyordu)
			k -= dt * 0.3
		if t > 7.0:
			k += dt * 0.13
		k = clampf(k, 0.0, 1.0)
		var m := smoothstep(0.0, 1.0, k)
		icon.rotation.x = deg_to_rad(lerpf(DUSUK_ACI, 0.0, m))
		icon.rotation.z = sin(t * 7.0) * 0.02 * (1.0 - m)
		icon.position = bas_y.lerp(Vector3(0, ICON_Y, 0), m)
		litter.rotation.z = sin(t * 5.0) * 0.012 * (1.0 - m)
		# Eller çerçevede: iki keşiş iki yandan, Tolga alt köşesinden
		for i in _kaldiran.size():
			var p := _kaldiran[i]
			p._uzan_hedef = icon.to_global(Vector3(0.5 if i == 0 else -0.5, 0.62, 0.0))
			p._uzan_sol = i == 0
			p._uzan_w = move_toward(p._uzan_w, 1.0 if t > 0.5 else 0.0, dt * 3.0)
		var tl := player.camera.to_local(icon.to_global(Vector3(-0.49, 0.22, 0.04)))
		player.free_hold = tl if tl.z < -0.3 and not GameState.autotest else Vector3.INF
		hud.set_red_progress(k, tr("UI_QTE24_BAR"))
	icon.rotation = Vector3.ZERO
	icon.position = Vector3(0, ICON_Y, 0)
	litter.rotation.z = 0.0
	hud.set_red_progress(0.0)
	hud.set_qte("")
	hud.set_objective("")
	player.free_hold = Vector3.INF
	for p in _kaldiran:
		create_tween().tween_property(p, "_uzan_w", 0.0, 0.4)
		p.rig.lock = maxi(0, p.rig.lock - 1)
	Audio.sfx("wood_creak", -8.0)
	for b in bearers + crowd.slice(0, 7):
		if is_instance_valid(b) and not b in bearers:
			b.emote("cross_self")


var _kaldiran: Array[Person] = []


## İkona devrilince: ilahi okuyan iki keşiş dönüp çerçeveye koşar, halktan biri Tolga'nın bıraktığı sırığa omuz verir
func _yardima_gel() -> void:
	var hizli := GameState.autotest
	_kaldiran = [crowd[5], crowd[6]]
	for i in 2:
		var p := _kaldiran[i]
		p.rig.lock += 1
		var y := litter.to_global(Vector3(1.10 if i == 0 else -1.15, 0.0, -1.02))
		y.y = litter.global_position.y
		p.face_toward(y)
		var tw := create_tween()
		tw.tween_property(p, "global_position", y, 0.05 if hizli else 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void: p.face_toward(litter.to_global(Vector3(0, 0, -0.7))))
	var h := crowd[8]
	var hy := litter.to_global(Vector3(-0.13, 0.0, 1.8))
	hy.y = litter.global_position.y
	var tw2 := create_tween()
	tw2.tween_interval(0.05 if hizli else 0.45)
	tw2.tween_property(h, "global_position", hy, 0.05 if hizli else 0.7)
	tw2.tween_callback(func() -> void:
		h.global_rotation = Vector3(0, litter.rotation.y + PI, 0)
		h.set_meta("shoulder_load", true)
		h.set_activity("carry"))


## Sel: sokağın bütün genişliğinde bulanık, akan su; kaldırım taşlarını ve çocuğun bileklerini örter, yükselir.
func _build_flood() -> void:
	flood = Node3D.new()
	add_child(flood)
	_water = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(26.0, 60.0)
	pm.subdivide_width = 26
	pm.subdivide_depth = 60
	_water.mesh = pm
	_water_mat = StandardMaterial3D.new()
	_water_mat.albedo_color = Color(0.45, 0.36, 0.24, 0.84)
	_water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_water_mat.roughness = 0.06
	_water_mat.metallic = 0.25
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 6.0
	var fn := FastNoiseLite.new()
	fn.frequency = 0.05
	nt.noise = fn
	_water_mat.normal_enabled = true
	_water_mat.normal_texture = nt
	_water_mat.normal_scale = 0.3
	_water_mat.uv1_scale = Vector3(3.0, 7.0, 1.0)
	_water.material_override = _water_mat
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water.position = Vector3(0.0, 0.02, -6.0)
	flood.add_child(_water)
	# Yağmur damlalarının su üstünde açtığı halkalar
	var rings := CPUParticles3D.new()
	rings.amount = 260
	rings.lifetime = 0.7
	rings.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rings.emission_box_extents = Vector3(12.0, 0.01, 28.0)
	rings.direction = Vector3.UP
	rings.spread = 0.0
	rings.initial_velocity_min = 0.0
	rings.initial_velocity_max = 0.0
	rings.gravity = Vector3.ZERO
	var tm := TorusMesh.new()
	tm.inner_radius = 0.07
	tm.outer_radius = 0.09
	tm.rings = 10
	tm.ring_segments = 3
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(0.8, 0.82, 0.86, 0.55)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.material = rm
	rings.mesh = tm
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.3))
	sc.add_point(Vector2(1, 2.6))
	rings.scale_amount_curve = sc
	rings.position = Vector3(0, 0.03, -6.0)
	flood.add_child(rings)
	if not Mutfak.acik():
		Props.solid(flood, Vector3(1.8, 0.5, 2.7), SHELTER + Vector3(0.2, 0.25, 0.0), Color("a8a090"))


func _set_flood(k: float) -> void:
	_level = lerpf(0.06, FLOOD_TOP, k)
	if _puddles:
		_puddles.visible = _level < 0.04      # su basınca birikintiler selin üstünde koyu leke gibi duruyordu
	if flood:
		flood.get_child(0).position.y = _level
		flood.get_child(1).position.y = _level + 0.01
	if is_instance_valid(_yigin):      # kapı kanadının önünde su kabarır
		_yigin.position.y = _level + 0.075


func _kid_step() -> void:
	phase = "kid"
	player.pinned = false
	# Kısa kararma: halkın, sedyenin ve ikonanın saçağa çekilişi ve Tolga'nın çocuğun yanına geçişi tek karede oluyordu
	await hud.fade_to(1.0, 0.35)
	# "Herkes bir saçak altına!": halk saçakların altına çekilir, sel caddesinde beklemez
	for c in crowd:
		if is_instance_valid(c):
			c.visible = false
	# Sedye de saçağa çekilir (taşıyıcılar ve ikona selin ortasında kalıyordu)
	_tasiyicilar(false)
	# Şehrin kendi halkı da suda beklemez (saçak dışında kalan herkes)
	for n in get_tree().get_nodes_in_group("persons"):
		var p := n as Person
		if p and p != kid and p != niko and not p in crowd and not p in bearers and absf(p.global_position.x) < 13.0 \
				and p.global_position.z > -36.0 and p.global_position.z < 24.0:
			p.visible = false
	# Saçağın altına sığınan iki kişi: el eder, çocuğu yukarı alır
	for i in 2:
		var s: Person = crowd[8 + i]
		s.visible = true
		s.remove_meta("shoulder_load")
		s.global_position = SHELTER + Vector3(0.62, 0.5, -0.95 if i == 0 else 0.95)      # eşik taşının üstünde, kuruda (suyun içinde duruyorlardı)
		s.look_target = player
		s.set_activity("")
		_sigin.append(s)
	if flood == null:
		_build_flood()
	_enkaz_kur()
	_set_flood(0.12)
	# Çocuk caddenin ortasında, selin içinde: devrik el arabasının kenarına tutunuyor, su yükseliyor
	_devrik_araba(KID_POS)
	kid.global_position = KID_POS + Vector3(0.0, 0, -0.44)
	kid.global_rotation = Vector3(0, PI * 0.75, 0)
	kid._uzan_hedef = KID_POS + Vector3(0.24, 0.74, -0.06)
	kid._uzan_sol = true
	_eli(kid, 1.0)
	Audio.step_surface = "water"         # selde adım şapırdar
	player.free_hold = Vector3.INF       # sırık bırakıldı: eller serbest, sağ elde eşya
	player.show_remote(false)            # iki el de çocuğa (kumanda elde duruyordu)
	var total := KID_TIME + (NIKO_TIME if niko else 0.0)
	var rise := create_tween()
	rise.tween_method(_set_flood, 0.25, 1.0, total)
	if niko:
		# Niko saçağa koşar, akıntının geldiği yana (-z) kapı kanadını diker, ucundan tutar: kanat direklere dayanır, önünde su kabarır.
		# (Kanat oyuncunun yolunda, eşiğin önündeydi; kendi kendine kalkıyordu.) Katı değil.
		var leaf := Node3D.new()
		leaf.position = SHELTER + Vector3(0.08, 0.10, -1.70)
		flood.add_child(leaf)
		var ll: Array = []
		for i in 5:      # beş tahta, iki kuşak
			ll.append([Vector3(0.05, 0.2, 2.2), Vector3(0, 0.0 + i * 0.205, 0), Color("6f4e2f").darkened(0.06 * (i % 3))])
		for z: float in [-0.75, 0.75]:
			ll.append([Vector3(0.04, 1.0, 0.13), Vector3(-0.045, 0.41, z), Color("55391f")])
		Mutfak.kalaslar(leaf, ll)
		var egil := func(aci: float) -> void: leaf.basis = Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, deg_to_rad(aci))
		egil.call(-84.0)      # yerde yatıyor
		_yigin = MeshInstance3D.new()
		var ym := PlaneMesh.new()
		ym.size = Vector2(2.2, 0.6)
		_yigin.mesh = ym
		_yigin.material_override = _water_mat
		_yigin.position = SHELTER + Vector3(0.08, 0.0, -2.0)
		_yigin.rotation_degrees.x = -11.0
		_yigin.visible = false
		flood.add_child(_yigin)
		# Kararmada bir iki adım önde, saçağa giden yanda durur (kocaman başı oyuncunun önünü kapatıyordu)
		niko.global_position = litter.to_global(Vector3(-2.7, 0.0, 0.1))
		_eli(niko, 0.0)
		var nto := SHELTER + Vector3(-1.38, 0, -1.70)
		var hizli := GameState.autotest
		var nt := create_tween()
		nt.tween_interval(0.05 if hizli else 2.3)      # çocuğun çağrısından sonra; sözünü koşarken söyler
		nt.tween_callback(func() -> void: niko.face_toward(nto))
		nt.tween_property(niko, "global_position", nto, 0.05 if hizli else clampf(niko.global_position.distance_to(nto) / 4.0, 0.6, 2.5))
		nt.tween_callback(func() -> void:
			niko.face_toward(leaf.global_position)
			niko.look_target = null
			niko._uzan_hedef = SHELTER + Vector3(-0.95, 0.45, -1.70)
			niko._uzan_sol = false
			_eli(niko, 1.0)
			Audio.sfx("wood_creak", -8.0, 0.8))
		nt.tween_method(func(k: float) -> void:
			egil.call(lerpf(-84.0, -4.0, k))
			niko._uzan_hedef = leaf.to_global(Vector3(0.03, lerpf(0.5, 0.88, k), -1.02)), 0.0, 1.0, 0.05 if hizli else 0.7).set_trans(Tween.TRANS_SINE)
		nt.tween_callback(func() -> void:
			_yigin.visible = true
			Audio.sfx("land_thud", -8.0, 0.8))
		get_tree().create_timer(3.0, false).timeout.connect(_niko_door_bark)
	player.global_position = litter.to_global(Vector3(-1.4, 0.05, 2.2))
	kid.visible = true
	kid.set_activity("")
	player.face(kid.global_position + Vector3(0, 0.9, 0))
	await hud.fade_to(0.0, 0.4)
	Audio.sfx("crowd_gasp", -8.0, 1.4)
	hud.bark("SPK_KID", "D24_K_HELP", 3.0)
	player.face(kid.global_position + Vector3(0, 0.9, 0))
	var body := Props.interactable(kid, "kid", Vector3(1.0, 1.6, 1.0), Vector3(0, 0.8, 0))
	player.frozen = false
	hud.set_objective(tr("UI_OBJ24_KID"), kid, 1.3)
	var el := 0.0
	var t := total
	var slow := GameState.autotest and GameState.autotest_variant == "niko_slow"
	if GameState.autotest:
		if GameState.autotest_variant == "late":
			t = 0.2
		elif not slow:
			_on_interact("kid")
			kid.global_position = SHELTER + Vector3(0.0, 0, 2.0)     # saçağın önünde (eşik taşının içinde değil)
			_kid_iz = kid.global_position
	while t > 0.0 and not _kid_saved:
		await get_tree().process_frame
		if get_tree().paused:           # duraklatmada süre akmaz
			continue
		t -= get_process_delta_time()
		_kid_elapsed += get_process_delta_time()
		el -= get_process_delta_time()
		if el <= 0.0:      # saçaktakiler çağırır
			el = randf_range(2.2, 3.4)
			_sigin[randi() % 2].emote("wave")
			if not _kid_follow:
				kid.emote("wave" if randf() < 0.5 else "tearful")
		# niko_slow: Niko'suz sürenin bitiminden sonra varılır (yalnız kapı kanadı sayesinde yetişilir)
		if slow and not _kid_follow and _kid_elapsed > KID_TIME + 1.5:
			_on_interact("kid")
			kid.global_position = SHELTER + Vector3(0.0, 0, 2.0)
			_kid_iz = kid.global_position
		hud.set_chase(tr("UI_CH24_TIME") % maxi(0, int(ceil(t))), 1.0 - t / total)
		if _kid_follow:
			hud.set_objective(tr("UI_OBJ24_SHELTER"), SHELTER + Vector3(0, 1.5, 0))
	hud.set_chase("", 0.0)
	hud.set_objective("")
	player.frozen = true
	Audio.step_surface = "stone"
	if is_instance_valid(body):
		body.queue_free()
	_kid_follow = false            # kurtarıldı ya da kaçtı: artık oyuncunun peşinden gelmez
	_el_birak()
	if _kid_saved:
		# Eşik taşının üstüne, suyun dışına çıkar (tek karede geçiyordu)
		var cik := create_tween()
		var ust := SHELTER + Vector3(0.2, 0.5, 0.0)
		kid.face_toward(ust)
		for s in _sigin:      # saçaktaki iki adam eğilip çocuğu yukarı alır
			s.look_target = kid
			s.reach_to(ust + Vector3(-0.25, 0.75, 0.25 * signf(s.global_position.z - SHELTER.z)), 0.7, s == _sigin[0])
		cik.tween_property(kid, "global_position", Vector3(lerpf(kid.global_position.x, ust.x, 0.55), 0.5, lerpf(kid.global_position.z, ust.z, 0.55)), 0.35)
		cik.tween_property(kid, "global_position", ust, 0.25)
		await cik.finished
		kid.look_target = player
		# "Bekle burada. Annen gelir": kamera çocuğa döner (alay caddede kalmıştı, bakış ona kilitliydi)
		player.face(kid.global_position + Vector3(0, 0.9, 0))
		# Süre bitti, çocuk kuruda: söz sürerken oyuncu saçağın altında serbest
		player.frozen = false
		var son: Array = [["SPK_KID", "D24_K_THANKS"], ["SPK_TOLGA", "D24_T_KID"]]
		if niko:
			son.append(["SPK_NIKO", "D24_NK_SAVED"])
		await hud.soz_akisi(son)
		player.frozen = true
	else:
		# Caddeye çıkıp kuru yokuşa koşar; bakış onu izler (oyuncunun tersine koşunca duvara dayanıp 0,2 sn'de yok oluyordu)
		player.face(kid.global_position + Vector3(0, 0.9, 0))
		_eli(kid, 0.0)
		kid.leave(kid.global_position + Vector3(-0.4, 0, 1.0), 10.0, 2.0, true)
		_bakis_izle(kid)
		await hud.say("SPK_TOLGA", "D24_T_KID_RAN")
		if niko:
			niko.talking = true
			await hud.say("SPK_NIKO", "D24_NK_LATE")
			niko.talking = false


var _sigin: Array[Person] = []
var _yigin: MeshInstance3D      # kapı kanadının önünde kabaran su


## Selin devirdiği el arabası: bir tekerleği havada, kasası yan yatmış; çocuk üst kenarına tutunur
func _devrik_araba(yer: Vector3) -> void:
	var a := Node3D.new()
	a.position = yer + Vector3(0, 0.34, 0.12)
	a.rotation_degrees = Vector3(0, 12, 0)
	flood.add_child(a)
	var yat := Basis(Vector3.RIGHT, deg_to_rad(62.0))
	var l: Array = []
	for i in 5:
		l.append([Vector3(1.35, 0.03, 0.17), yat * Vector3(0, 0, -0.36 + i * 0.18), Color("77573a").darkened(0.07 * (i % 3)), yat])
	for z: float in [-0.44, 0.44]:
		l.append([Vector3(1.35, 0.22, 0.03), yat * Vector3(0, 0.11, z), Color("67492e"), yat])
	Mutfak.kalaslar(a, l)
	var d: Array = []
	for z: float in [-0.30, 0.30]:      # oklar
		d.append([yat * Vector3(-0.6, -0.05, z), yat * Vector3(1.55, -0.05, z), 0.028])
	d.append([yat * Vector3(-0.15, -0.09, -0.56), yat * Vector3(-0.15, -0.09, 0.56), 0.03])      # dingil
	for z: float in [-0.54, 0.54]:
		var o := Vector3(-0.15, -0.09, z)
		for i in 12:
			var u := TAU * i / 12.0
			var v := TAU * (i + 1) / 12.0
			d.append([yat * (o + Vector3(cos(u), sin(u), 0) * 0.34), yat * (o + Vector3(cos(v), sin(v), 0) * 0.34), 0.026])
			if i % 2 == 0:
				d.append([yat * o, yat * (o + Vector3(cos(u), sin(u), 0) * 0.33), 0.016])
	Mutfak.direkler(a, d, Color("6a4c30"), 57)


## Söz sürerken bakış uzaklaşan kişiyi izler
func _bakis_izle(kim: Person) -> void:
	while player.frozen and is_instance_valid(kim) and kim.visible and phase == "kid":
		player.face(kim.global_position + Vector3(0, 0.9, 0))
		await get_tree().process_frame
		if not hud.line_open and kim.global_position.distance_to(player.global_position) > 9.0:
			return


## Niko'nun vedası (dostsa; son repliğinden, SAVED ya da LATE'ten sonra): "Petrion'a, anneme." Söyler, sonra şehrin
## içine (kuzeye, alayın geldiği cadde boyunca) yürüyerek uzaklaşır; sis gününe geçişin kararmasında hâlâ yürür
## (birden yok olmaz), ertesi gün surdadır (_fog_day onu gizler).
func _niko_veda() -> void:
	if niko == null or not niko.visible:
		return
	_eli(niko, 0.0)
	player.face(niko.global_position + Vector3(0, 1.55, 0))
	niko.look_target = player
	niko.talking = true
	await hud.say("SPK_NIKO", "D24_NK_VEDA" if _kid_saved else "D24_NK_VEDA_LATE")
	niko.talking = false
	niko.leave(niko.global_position + Vector3(0, 0, 1.0), 14.0, 2.3)     # kuzeye, ~2 m/sn: beklenmez, kararmada sürer
	# Bakış uzaklaşan Niko'yu izler (kilit en çok 1,4 sn; sonra sis gününe kararma)
	var lock := 0.05 if (GameState.autotest and not GameState.pace) else 1.4
	var lt := 0.0
	while lt < lock:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		lt += get_process_delta_time()
		player.face(niko.global_position + Vector3(0, 1.4, 0))


## Niko'nun kapı kanadı repliği: çocuğun "Anne!" çağrısından sonra (üstüne yazılmasın), çocuk henüz alınmadıysa.
func _niko_door_bark() -> void:
	if phase == "kid" and not _kid_saved and not _kid_follow:
		hud.bark("SPK_NIKO", "D24_NK_KID", 3.5)


func _fog_day() -> void:
	await hud.fade_to(1.0, 0.8)
	# Selin hızı, yağmuru ve gök gürültüsü ertesi güne taşmaz (oyuncu bütün gün yüzde 28 yavaş yürüyordu)
	phase = "after_kid"
	player.speed_mult = 1.0
	for pr: CPUParticles3D in [rain, splash, hail]:
		if pr:
			pr.emitting = false
	Audio.ambience("amb_city_day")
	_enkaz.clear()
	await hud.card([[tr("UI_CH24_FOG"), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	player.speed_mult = 1.0
	if flood:
		flood.queue_free()
		flood = null
		_water_mat = null
	# Makarios: sisli avluda, kubbedeki ışığı söyleyen keşiş. Sedyedeki taşıyıcının (taşıma pozunda) yerine aynı
	# görünümde yeni bir keşiş kurulur; taşıma durumu kalmadığı için yere normal oturur.
	_monk = Person.new({"coat": Color("2a2226"), "pants": Color("2a2226"), "robe": Color("2a2226"), "beard": true,
		"hair": Color("3a3030"), "hat": "none"})
	_monk.set_meta("spk", "SPK_MONK")
	add_child(_monk)
	_tasiyicilar(false)
	if _sacak_n:      # alay caddesinin saçağı ve eşik taşı Ayasofya'nın mahallesinde yok
		_sacak_n.queue_free()
		_sacak_n = null
	kid.visible = false
	if niko:
		niko.visible = false          # ertesi gün Niko surda, nöbette
	for c in crowd:
		c.visible = false
	for p in _cleared:
		if is_instance_valid(p):
			p.visible = true          # alay geçti: halk sokağa döner
	await _to_ayasofya()
	# Yeni ortam (Look: gece/gündüz pusu, gök) bu karenin sonunda kurulur; sis ayarı ondan sonra yazılmalı, yoksa
	# sis sessizce ezilip açık mavi gök kalıyordu
	await get_tree().process_frame
	_fog(0.045 if GameState.autotest else 0.19)      # "Bir metre ötesi görünmüyor": gün göz gözü görmez açılır, söz bitince seyrelir
	player.show_remote(true)
	player.global_position = FOG_START
	player.face(Vector3(-14.0, 12.0, -82.0))
	# Avlunun taş döşemesi düz ve y=0'da (kişiler FOG_START.y yüksekliğinde durur); ışınla ölçmek ve kendiliğinden
	# oturma (rest_settle) keşişi 20 cm havada bırakıyordu (VISAUDIT float).
	var mspot := Person.clear_spot(get_tree(), FOG_START + Vector3(2.4, 0, -2.2), _monk, 0.9)
	_monk.global_position = Vector3(mspot.x, FOG_START.y, mspot.z)
	_monk.set_meta("no_ground", true)    # rest_settle buradaki görünür döşeme kenarına (20 cm) oturtmasın
	_monk.look_target = player
	# Avlunun güvercinleri: sisin içinde eşinir, yaklaşınca havalanır (14 sn'lik bekleyişte bakacak canlı bir şey)
	const KUS := preload("res://scripts/level/kus_suru.gd")
	var krng := RandomNumberGenerator.new()
	krng.seed = 2424
	for g: Vector3 in [FOG_START + Vector3(-1.6, 0, -7.0), FOG_START + Vector3(3.2, 0, -13.0)]:
		var yer: Array = []
		for i in 7:
			yer.append(Vector3(g.x + krng.randf_range(-1.9, 1.9), FOG_START.y, g.z + krng.randf_range(-1.5, 1.5)))
		KUS.kur(self, yer, {"seed": int(absf(g.z)), "kacis": Vector3(1.0, 0, 0.5)})
	# Oyun alanı: şehir sokakları ve Ayasofya avlusu (rampa kulesi, çatı: kubbedeki ışık oradan tespit edilir)
	player.enable_climb([Rect2(-36, -58, 70, 76), Rect2(-37, -105, 46, 47)])
	await GameState.kurulum_perdesi_kapat()
	await hud.fade_to(0.0, 1.2)
	await hud.say("SPK_TOLGA", "D24_T_FOG")
	_hava_gec(7.0, func() -> void: (city.get("_env") as Environment).fog_density = 0.045)
	hud.soz_akisi([["SPK_NIHAT", "D24_N_FOG"]], {"is": true})      # "Gezin, tırmanın" yürürken dinlenir
	phase = "fog"
	# Tarih sayfaları yalnız burada: serbest gezilen tek yer sisli avlu (ilk caddeye dağılınca kimse alamıyordu).
	# Konstantin Sütunu'nun arkası, rampa kulesinin kapısının yanı, avlunun doğu ucu
	var sayfa := Lore.scatter(self, "24", [], [Vector3(-24.8, 0, -54.6), Vector3(-24.4, 0, -63.4), Vector3(4.5, 0, -64.0)])
	player.frozen = false
	# Bekleme değil iş: Nihat'ın dediği gibi tırmanılır. Işık çatıdan 25 m'den görülür. Akşam oyuncu çatıya varınca gelir;
	# varmazsa 45. sn'de, sayfaların hepsi toplandıysa 35.'de (kuleye yaklaştıysa çıkana dek beklenir); avludan da tespit edilebilir.
	var gez := 0.0
	var icte := false
	hud.set_objective(tr("UI_OBJ24_CLIMB"), KULE + Vector3(0, 1.7, 5.0))
	var aksam := false
	var catida := false
	var tepede := 0.0
	while true:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		gez += get_process_delta_time()
		# Işık kulenin tepesinde beklenir: kubbe oradan bütünüyle görünür (çatıda alnın duvarı ve yarım kubbe örtüyordu).
		# Düzlüğün kubbeye bakan köşesine gelince başlar; orada oyalanan ya da çatıya sapan oyuncuda birkaç saniye sonra
		if player.global_position.y > (TERAS_Y - 0.3 if icte else 16.2):
			tepede += get_process_delta_time()
			if tepede > (6.0 if icte else 10.0) or (icte and player.global_position.z < KULE.z - 1.1 and player.global_position.x > KULE.x + 0.6):
				break
		var kulede := absf(player.global_position.x - KULE.x) < 4.4 and absf(player.global_position.z - KULE.z) < 4.4
		if kulede != icte:
			icte = kulede
			hud.set_objective(tr("UI_OBJ24_CLIMB"), KULE + (Vector3(2.6, TERAS_Y + 1.5, -1.8) if icte else Vector3(0, 1.7, 5.0)))
		var yolda := Vector2(player.global_position.x - KULE.x, player.global_position.z - KULE.z).length() < 13.0
		var bitti: bool = sayfa != null and sayfa._dagildi and sayfa._items.is_empty()
		var esik := 2.0 if GameState.autotest else (35.0 if bitti else 45.0)
		# Akşam kulenin içindeyken iner: çatıya basınca gök kararmıştır (bembeyaz gökte ışık görünmüyordu)
		if not aksam and ((kulede and player.global_position.y > 6.0) or (gez > esik - 6.0 and not yolda) or gez > 104.0):
			aksam = true
			_hava_gec(6.0, _evening)
		if not catida and kulede and player.global_position.y > 6.0:
			catida = true
			_monk_catiya()
			_meydan_halki()
		if gez > esik and (not yolda or gez > 110.0):
			break
	hud.set_objective("")
	if not aksam:
		_hava_gec(6.0, _evening)
	# Kayıtlarda böyle anlatılır: kilisenin pencerelerinden kızıl bir alev çıktı, kubbenin boynunu sardı, tepede toplandı ve
	# göğe yükseldi. Bakış ona döner: olayın kendisi görülür
	# Duvarda tırmanan oyuncu bitirene dek beklenir (dondurmak onu koparıp sokağa indiriyordu; nefes en çok 50 sn yeter)
	while player.traversal and player.traversal.state != "":
		await get_tree().process_frame
	var yukarida := player.global_position.y > 12.0
	if yukarida:
		_isik_son = Vector3(DOME_LIGHT.x, 28.4, DOME_LIGHT.z)      # yakından: haçın hemen üstü, kubbeyle aynı karede
		_ova_atesleri()
	_isik_yon = player.global_position - DOME_LIGHT
	_isik_yon.y = 0.0
	_isik_yon = _isik_yon.normalized()
	_isik_yaz(0.0)
	dome_light.visible = true
	player.frozen = true
	await Stage.oyuncu_don(player, KUBBE + Vector3(0, 0.9, 0) if yukarida else DOME_LIGHT, 0.0 if GameState.autotest else 1.0)
	player.frozen = false
	create_tween().tween_method(_isik_yaz, 0.0, 1.0, 11.0)
	if yukarida and not GameState.autotest:
		var ev := city.get("_env") as Environment      # sis ışıkla açılır: şehrin ucu ve ordugâhın ateşleri seçilir
		var st := create_tween()
		st.tween_interval(1.5)
		st.tween_property(ev, "fog_density", 0.0045, 5.0)
	Audio.sfx("church_bell", -6.0, 0.8)
	_halk_isiga_bak()
	_monk.talking = true
	await hud.say("SPK_MONK", "D24_M_LIGHT")
	_monk.talking = false
	hud.set_objective(tr("UI_OBJ24_PHOTO"), _isik_son)
	cam = TespitCam.new(player, hud, dome_light, "siege24")
	hud.add_child(cam)
	cam.max_dist = 160.0
	cam.cone_deg = 9.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	var gorur := false
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # kare çekilene dek beklenir (60 sn dolunca görev kendiliğinden kapanıyordu)
		await get_tree().process_frame
		# İşaret yalnız ışık görüş dışındayken çizilir (sarı baklava tam ışığın üstüne biniyordu)
		var g := player.camera.is_position_in_frustum(dome_light.global_position)
		if g != gorur:
			gorur = g
			hud.marker.set_target(null if g else _isik_son, 0.0)
		if get_tree().paused:
			continue
		t += get_process_delta_time()
	cam.stop()
	player.frozen = true
	player.disable_climb()
	hud.set_objective("")
	player.hold_now("phone", 6.0)       # "(Telefona bakar.)": telefon bir an elde, sonra cebe
	await hud.say("SPK_TOLGA", "D24_T_PHONE" if GameState.has_item("phone") else "D24_T_PHONE_NOPH")
	await hud.say("SPK_NIHAT", "D24_N_END")
	_outcome = "24.1" if _kid_saved else "24.2"
	GameState.flags["siege_kid"] = _kid_saved
	Siege.record(24, _photo, "SIEGE_NOTE_24_%s" % _outcome.split(".")[1])


## Makarios oyuncu kulenin içindeyken tepedeki düzlüğe geçer: kubbeye bakan kenarda, oyuncunun önünde sol yanda
func _monk_catiya() -> void:
	_monk.global_position = KULE + Vector3(2.45, TERAS_Y, -3.4)
	_monk.look_target = null
	_monk.rotation.y = atan2(KUBBE.x - _monk.global_position.x, KUBBE.z - _monk.global_position.z)


## Akşam meydanda toplanan halk ve keşişler: yüzleri kiliseye dönük; ışık çıkınca haç çıkarıp diz çökerler. Oyuncu kulenin
## içindeyken gelirler (gözünün önünde belirmesinler)
func _meydan_halki() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 525
	for i in crowd.size():
		var p := crowd[i] as Person
		p.visible = true
		p.set_activity("")
		p.look_target = null
		var yer := Vector3(-14.2 + (i % 6) * 2.35 + rng.randf_range(-0.5, 0.5), FOG_START.y, -49.5 + (i / 6) * 2.3 + rng.randf_range(-0.5, 0.5))
		p.global_position = Person.clear_spot(get_tree(), yer, p, 0.6)
		p.global_position.y = FOG_START.y
		p.rotation.y = atan2(KUBBE.x - p.global_position.x, KUBBE.z - p.global_position.z)
	_halk_isik = OmniLight3D.new()
	_halk_isik.light_color = Color("ff6a44")
	_halk_isik.light_energy = 0.0
	_halk_isik.omni_range = 22.0
	_halk_isik.position = Vector3(-10.0, 11.0, -55.0)
	add_child(_halk_isik)


## Kubbede ışık belirince avludaki herkes işini bırakıp ona döner, haç çıkarır
func _halk_isiga_bak() -> void:
	var gec := 0.0
	for n in get_tree().get_nodes_in_group("persons"):
		var p := n as Person
		if p == null or p == kid or p == niko or not p.is_visible_in_tree() or p.global_position.distance_to(player.global_position) > 60.0:
			continue
		gec += 0.17
		get_tree().create_timer(0.4 + gec, false).timeout.connect(func():
			if is_instance_valid(p) and p.is_inside_tree():
				p.set_activity("")
				p.look_target = dome_light
				if randf() < 0.75:
					p.emote("cross_self"))
		if p in crowd and not (crowd.find(p) < 5):      # haç ve fener taşıyanlar ayakta kalır
			get_tree().create_timer(2.6 + gec * 1.3, false).timeout.connect(func():
				if is_instance_valid(p) and p.is_inside_tree():
					p.look_target = null
					p.set_activity("crouch"))


# ================================================================ kubbedeki ışık ve kulenin tepesi

const ALEV_ORTAK := """
float h3(vec3 p) { p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3)); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float alev(vec3 p) { return n3(p) * 0.6 + n3(p * 2.1 + 5.3) * 0.28 + n3(p * 4.3 + 1.7) * 0.12; }
vec3 renk(float k) {
	vec3 c = mix(vec3(0.42, 0.02, 0.015), vec3(0.93, 0.16, 0.04), smoothstep(0.0, 0.42, k));
	c = mix(c, vec3(1.0, 0.50, 0.14), smoothstep(0.38, 0.74, k));
	return mix(c, vec3(1.0, 0.88, 0.62), smoothstep(0.74, 1.0, k));
}
"""
## Kurşunun üstünde yürüyen ışık: bant (0 etek, 1 tepe), önünde alev dilleri, ardında sönen kor
const ISIK_ORTU := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
uniform float bant = 0.0;
uniform float guc = 0.0;
uniform float kor = 0.0;
varying vec3 v;
""" + ALEV_ORTAK + """
void vertex() { v = VERTEX; }
void fragment() {
	vec3 y = normalize(vec3(v.x, v.y / 0.424, v.z));      // basık kabuk: halkayla aynı yükselti ölçüsü
	float el = asin(clamp(y.y, 0.0, 1.0)) / 1.5708;
	vec3 q = vec3(y.x * 5.0, el * 6.5 - TIME * 0.85, y.z * 5.0);
	float n = alev(q);
	float d = el - bant;
	float on = d > 0.0 ? smoothstep(0.05 + 0.42 * n * n, 0.0, d) : exp(d * mix(11.0, 5.0, n));
	float iz = kor * step(d, 0.0) * (0.25 + 0.5 * n) * smoothstep(-1.7, 0.0, d);
	float k = clamp(on * (0.55 + 0.75 * n) + iz * 0.5, 0.0, 1.0);
	// kurşunun dikişleri ışığı keser: örtü kubbenin kendisi gibi okunur
	float dikis = smoothstep(0.02, 0.10, abs(fract(atan(y.x, y.z) * 6.3662) - 0.5));
	ALBEDO = renk(k) * mix(0.78, 1.0, dikis);
	ALPHA = clamp(on * 1.15 + iz, 0.0, 0.94) * guc;
}
"""
## Bandın üstünde yükselen alev halkası: yukarı çıktıkça daralır, tepede tek alevde toplanır
const ISIK_HALKA := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float bant = 0.0;
uniform float guc = 0.0;
uniform float boy = 2.0;
varying vec3 w;
varying float h;
""" + ALEV_ORTAK + """
void vertex() {
	float e = bant * 1.5708;
	float r = max(11.25 * cos(e), 0.55);
	h = VERTEX.y;
	vec3 p = vec3(VERTEX.x, 0.0, VERTEX.z) * (r + 0.22 * h * (1.0 - bant) - 0.35 * h * bant);
	p.y = 4.70 * sin(e) - 0.12 + h * boy;
	w = p;
	VERTEX = p;
}
void fragment() {
	float n = alev(vec3(w.x * 0.62, w.y * 0.55 - TIME * 1.9, w.z * 0.62));
	float f = (1.0 - h) * 1.15 + (n - 0.5) * 2.1 - 0.42;
	float a = smoothstep(0.0, 0.42, f) * smoothstep(0.0, 0.10, h);
	ALBEDO = renk(clamp(f * 0.95, 0.0, 1.0));
	ALPHA = a * 0.9 * guc;
}
"""
## Kasnağın kırk penceresinden taşan ışık
const ISIK_KASNAK := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
uniform float guc = 0.0;
varying vec3 v;
""" + ALEV_ORTAK + """
void vertex() { v = VERTEX; }
void fragment() {
	float u = abs(fract(atan(v.x, v.z) * 6.3662 + 0.5) - 0.5) * 1.77;
	float y = v.y + 1.6;
	float n = alev(vec3(v.x * 0.8, v.y * 0.9 - TIME * 1.3, v.z * 0.8));
	float cam = smoothstep(0.34, 0.24, u) * smoothstep(0.80, 0.66, abs(y));
	float hale = exp(-u * 2.4) * exp(-max(abs(y - 0.35) - 0.5, 0.0) * 1.7) * (0.35 + 0.65 * n);
	ALBEDO = renk(clamp(cam * (0.62 + 0.5 * n) + hale * 0.45, 0.0, 1.0));
	ALPHA = clamp(cam * 0.96 + hale * 0.75, 0.0, 1.0) * guc;
}
"""

var _isik_m: Array[ShaderMaterial] = []      # örtü, halka, kasnak
var _isik_yon := Vector3(0, 0, 1)            # kubbeden oyuncuya
var _isik_son := DOME_LIGHT                  # ışığın vardığı yer
var _isik_kubbe: Node3D
var _isik_lamba: OmniLight3D
var _halk_isik: OmniLight3D


## Işığın parçaları: kubbeyi saran örtü, alev halkası, kasnak pencereleri (hepsi kubbenin ortasında, dome_light'ın çocuğu);
## tepede toplanan öz, göğe uzanan ince sütun, çatıya ve yüzlere vuran lamba
func _isik_agi() -> void:
	_isik_kubbe = Node3D.new()
	_isik_kubbe.top_level = true
	_isik_kubbe.position = KUBBE
	dome_light.add_child(_isik_kubbe)
	var halka := SurfaceTool.new()
	halka.begin(Mesh.PRIMITIVE_TRIANGLES)
	var serit := SurfaceTool.new()
	serit.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 120
	for i in n:
		var a := Vector3(sin(TAU * i / n), 0, cos(TAU * i / n))
		var b := Vector3(sin(TAU * (i + 1) / n), 0, cos(TAU * (i + 1) / n))
		for j in 8:
			var u0 := Vector3(0, j / 8.0, 0)
			var u1 := Vector3(0, (j + 1) / 8.0, 0)
			for q: Vector3 in [a + u0, b + u1, b + u0, a + u0, a + u1, b + u1]:
				halka.add_vertex(q)
		var y0 := Vector3(0, -3.15, 0)
		var y1 := Vector3(0, -0.12, 0)
		for q: Vector3 in [a * 11.3 + y0, b * 11.3 + y1, b * 11.3 + y0, a * 11.3 + y0, a * 11.3 + y1, b * 11.3 + y1]:
			serit.add_vertex(q)
	var AYA := preload("res://scripts/level/ayasofya.gd")
	var aglar: Array = [AYA.shell_mesh(11.17, 0.424, 0.0, TAU, 0.0, PI * 0.5, 64, 20, true), halka.commit(), serit.commit()]
	var kod: Array[String] = [ISIK_ORTU, ISIK_HALKA, ISIK_KASNAK]
	for i in 3:
		var sh := Shader.new()
		sh.code = kod[i]
		var m := ShaderMaterial.new()
		m.shader = sh
		m.render_priority = [1, 2, 1][i]
		_isik_m.append(m)
		var mi := MeshInstance3D.new()
		mi.mesh = aglar[i]
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-13, -4, -13), Vector3(26, 18, 26))
		_isik_kubbe.add_child(mi)
	var hale := Flame.glow(dome_light, Vector3.ZERO, 30.0, 0.5, Color("ff6a4a"), Color("b81c14"))      # kubbeyi saran kızıl hale
	hale.name = "Halo"
	hale.top_level = true
	hale.position = DOME_TOP
	var oz := Flame.glow(dome_light, Vector3.ZERO, 4.6, 2.0, Color("ffe0bc"), Color("ff4a24"))
	oz.name = "Oz"
	var sutun := Flame.glow(dome_light, Vector3.ZERO, 1.0, 0.95, Color("ffc09a"), Color("ff4426"))      # göğe uzanan ince iz
	sutun.name = "Sutun"
	for m: MeshInstance3D in [hale, oz, sutun]:
		_aksam_hale(m)
	_isik_lamba = OmniLight3D.new()
	_isik_lamba.light_color = Color("ff5a34")
	_isik_lamba.omni_range = 42.0
	_isik_lamba.omni_attenuation = 0.8
	dome_light.add_child(_isik_lamba)


## Flame'in haleleri gündüz söner (Flame.update_day); akşamın pembe göğü yarı gündüz sayılıyor, ışığın halesi ve ordugâh
## ateşleri soluk kalıyordu. Kendi malzemesi olan hale sönmez
func _aksam_hale(m: GeometryInstance3D) -> void:
	var k := m.material_override.duplicate() as ShaderMaterial
	k.set_shader_parameter("day", 0.0)
	m.material_override = k


## Işığın yürüyüşü (0..1): pencereler tutuşur, halka etekten tepeye çıkar, orada toplanır, haçın üstüne yükselir.
## Sonunda da kubbede kor, tepede alev kalır (fotoğraf o sırada çekilir)
func _isik_yaz(k: float) -> void:
	var dogus := smoothstep(0.0, 0.12, k)
	var bant := smoothstep(0.08, 0.76, k)
	var topla := smoothstep(0.66, 0.82, k)
	var yuksel := smoothstep(0.80, 1.0, k)
	_isik_m[0].set_shader_parameter("bant", bant)
	_isik_m[0].set_shader_parameter("guc", dogus * lerpf(1.0, 0.85, yuksel))
	_isik_m[0].set_shader_parameter("kor", smoothstep(0.1, 0.5, k) * lerpf(0.75, 0.9, yuksel))
	_isik_m[1].set_shader_parameter("bant", minf(bant, 0.985))
	_isik_m[1].set_shader_parameter("guc", dogus)
	_isik_m[1].set_shader_parameter("boy", lerpf(lerpf(0.4, 1.9, dogus), 4.4, topla))
	_isik_m[2].set_shader_parameter("guc", dogus * lerpf(1.0, 0.6, bant))
	var e := bant * PI * 0.5
	var halkada := KUBBE + _isik_yon * 11.4 * cos(e) + Vector3(0, 4.7 * sin(e) + 0.8, 0)
	dome_light.position = halkada.lerp(_isik_son, yuksel)
	(dome_light.get_node("Oz") as Node3D).scale = Vector3.ONE * maxf(4.6 * topla, 0.01)
	(dome_light.get_node("Halo") as Node3D).scale = Vector3.ONE * lerpf(6.0, 30.0, smoothstep(0.0, 0.5, k))
	var sutun := dome_light.get_node("Sutun") as Node3D
	sutun.visible = yuksel > 0.02
	sutun.scale = Vector3(1.5, lerpf(2.0, 34.0, yuksel), 1.5)
	sutun.position = Vector3(0, sutun.scale.y * 0.30, 0)
	# Lamba alevin biraz üstünde: çatıya, korkuluğa, ellere ve yüzlere kızıllık vurur (korkuluğun altında kalıyordu); uzaklaştıkça güçlenir
	_isik_lamba.position = Vector3(0, 2.4 * (1.0 - yuksel), 0)
	_isik_lamba.light_energy = lerpf(6.0, 17.0, bant) * dogus
	if _halk_isik:
		_halk_isik.light_energy = 2.6 * dogus


## Rampa kulesinin tepesi. Ayasofya'nın dev payanda kuleleri kubbenin eteğine dek yükselir; oyunda bu kule 19 m'de kesikti,
## çatıya çıkanın önünü alnın duvarı kapatıyordu. Rampa yarım tur daha döner, tepede alçak korkuluklu bir düzlüğe çıkar:
## kubbe kuzeydoğuda bütünüyle görünür, güneyde meydan. Eski çatı kapısı yerinde.
func _kule_tepesi() -> void:
	var kok := Node3D.new()
	kok.name = "KuleTepesi"
	add_child(kok)
	var tugla := Color("fff0e6")
	var ic := Color("e8d8c4")
	var tas := Color("bfb29c")
	var duvar := func(boy: Vector3, orta: Vector3, renk: Color, desen: String) -> void:
		var b := Props.solid(kok, boy, KULE + orta, Color.WHITE)
		b.set_meta("no_climb", true)
		Props.set_pattern(b, renk, desen)
	var ust := TERAS_Y + 0.30      # alçak korkuluk: kenarda duran, kubbenin eteğini ve aşağıdaki meydanı görür
	# Güney ve batı yüzleri 19 m'den yukarı; kuzey (çatıya açılan kapılı) ve doğu yüzleri çatıdan yukarı
	duvar.call(Vector3(9.0, ust - 19.0, 0.6), Vector3(0, (ust + 19.0) * 0.5, 4.2), tugla, "brick")
	duvar.call(Vector3(0.6, ust - 19.0, 9.0), Vector3(-4.2, (ust + 19.0) * 0.5, 0), tugla, "brick")
	duvar.call(Vector3(0.6, ust - 16.4, 9.0), Vector3(4.2, (ust + 16.4) * 0.5, 0), tugla, "brick")
	for sx: float in [-1.0, 1.0]:
		duvar.call(Vector3(3.3, ust - 16.4, 0.6), Vector3(sx * 2.85, (ust + 16.4) * 0.5, -4.2), tugla, "brick")
	duvar.call(Vector3(2.4, ust - 19.0, 0.6), Vector3(0, (ust + 19.0) * 0.5, -4.2), tugla, "brick")
	Props.set_pattern(Props.box(kok, Vector3(2.9, 0.28, 0.72), KULE + Vector3(0, 19.05, -4.2), tas), tas, "marble")
	for sx: float in [-1.0, 1.0]:
		Props.set_pattern(Props.box(kok, Vector3(0.24, 2.5, 0.72), KULE + Vector3(sx * 1.24, 17.7, -4.2), tas), tas, "marble")
	# Saçak ve korkuluğun taş başlığı
	for i in 4:
		var bz := Basis(Vector3.UP, i * PI * 0.5)
		Props.set_pattern(Props.box(kok, Vector3(9.36, 0.22, 0.3), KULE + bz * Vector3(0, 0, 4.5) + Vector3(0, TERAS_Y - 0.25, 0), tas, Vector3(0, i * 90.0, 0)), tas, "marble")
		Props.set_pattern(Props.box(kok, Vector3(9.16, 0.12, 0.76), KULE + bz * Vector3(0, 0, 4.2) + Vector3(0, ust + 0.06, 0), tas, Vector3(0, i * 90.0, 0)), tas, "marble")
		# Korkuluktan aşağı atlanmaz
		var g := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(9.0, 2.6, 0.5)
		cs.shape = bs
		g.add_child(cs)
		g.set_meta("no_climb", true)
		g.position = KULE + bz * Vector3(0, 0, 4.25) + Vector3(0, ust + 1.3, 0)
		g.rotation.y = i * PI * 0.5
		kok.add_child(g)
	# Orta ayak yükselir, rampa kuzeyden batıya, güneye yarım tur daha
	duvar.call(Vector3(2.4, TERAS_Y - 0.2 - 16.0, 2.4), Vector3(0, (TERAS_Y - 0.2 + 16.0) * 0.5, 0), ic, "ashlar")
	var adim := 14
	for k in adim:
		var a := PI * (5.0 + float(k) / adim)
		var b := PI * (5.0 + float(k + 1) / adim)
		var y0 := lerpf(ByzCity.ROOF_Y, TERAS_Y, float(k) / adim)
		var y1 := lerpf(ByzCity.ROOF_Y, TERAS_Y, float(k + 1) / adim)
		Props.set_pattern(Props.ramp(kok, KULE + Vector3(sin(a) * 2.6, y0, cos(a) * 2.6), KULE + Vector3(sin(b) * 2.6, y1, cos(b) * 2.6), 1.7, Color.WHITE), ic, "ashlar")
	# Düzlük: rampanın çıktığı güneybatı köşe açık, çevresinde alçak duvar
	for l: Rect2 in [Rect2(-3.9, -3.9, 7.8, 2.9), Rect2(-1.2, -1.0, 5.1, 2.2), Rect2(0.0, 1.2, 3.9, 2.7)]:
		duvar.call(Vector3(l.size.x, 0.2, l.size.y), Vector3(l.get_center().x, TERAS_Y - 0.1, l.get_center().y), ic, "cobble")
	duvar.call(Vector3(2.7, 0.5, 0.22), Vector3(-2.55, TERAS_Y + 0.15, -0.89), ic, "ashlar")
	duvar.call(Vector3(0.22, 0.5, 2.2), Vector3(-1.09, TERAS_Y + 0.15, 0.1), ic, "ashlar")
	duvar.call(Vector3(1.2, 0.5, 0.22), Vector3(-0.6, TERAS_Y + 0.15, 1.09), ic, "ashlar")
	var l := OmniLight3D.new()
	l.position = KULE + Vector3(-2.6, 19.2, 0)
	l.light_color = Color("ffc080")
	l.light_energy = 0.9
	l.omni_range = 5.0
	kok.add_child(l)
	_eksedra_kes()


## Güneybatıdaki küçük yarım kubbe kulenin içine taşıyor: rampadan çıkarken kurşun kabuğun içinden geçiliyordu
func _eksedra_kes() -> void:
	for n in city.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.global_position.distance_to(Vector3(-20.5, 16.0, -69.1)) > 0.05 or mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var ar := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX] if ar[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0, ix.size(), 3):
			var icte := true
			for j in 3:
				icte = icte and (mi.global_transform * v[ix[i + j]]).x < KULE.x + 4.45
			if not icte:
				for j in 3:
					st.set_normal(nr[ix[i + j]])
					st.add_vertex(v[ix[i + j]])
		mi.mesh = st.commit()


## Surların ötesinde Osmanlı ordugâhının ateşleri: gerçek yerlerinde (dünya haritası), ufukta küçük parıltılar.
## Ova boyunca ana ordugâh, Haliç'in karşı sırtlarında Zağanos Paşa'nın kolu
func _ova_atesleri() -> void:
	var ters := World1453.region("byz_aya").affine_inverse()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	var xf: Array = []
	for i in 340:
		var d := Vector3(rng.randf_range(-690.0, 620.0), 0, rng.randf_range(120.0, 520.0)) if i < 260 else Vector3(rng.randf_range(-1130.0, -950.0), 0, rng.randf_range(-260.0, 160.0))
		d.y = maxf(World1453.surface_h(d.x, d.z), 0.0) + 5.0
		var b := rng.randf_range(5.0, 11.0)
		xf.append(Transform3D(Basis.from_scale(Vector3(b, b, b)), ters * d))
	_aksam_hale(Flame.scatter_glows(self, xf, 1.5, Color("ffe2a0"), Color("ff8a30")))


func _on_focus(id: String) -> void:
	hud.set_prompt(tr("UI_PROMPT24_KID") if id == "kid" and not _kid_follow else "")


func _on_interact(id: String) -> void:
	if id == "kid" and phase == "kid" and not _kid_follow:
		_kid_follow = true
		# Yetişme sınırından tutulan el aynı anda "kayıyordu": iz oyuncuya kol boyu yakından başlar, çocuk kendi yerinden yürür
		var ara := kid.global_position - player.global_position
		ara.y = 0.0
		_kid_iz = player.global_position + ara.limit_length(1.45)
		_kid_iz.y = kid.global_position.y
		hud.set_prompt("")
		hud.bark("SPK_TOLGA", "D24_T_TAKE_KID", 2.5)


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(24, _outcome)
	await Siege.show_page(hud, 24)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(24)
			if nxt != "":
				GameState.change_scene(nxt)
			else:
				hud.set_fade(1.0)
				await hud.card([[tr("UI_SIEGE_TBC"), 30, Color("f2e6c9")], [tr("UI_SIEGE_TBC_SUB"), 18, Color(1, 1, 1, 0.7)]], 3.5)
				GameState.change_scene("res://scenes/main.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW24_TITLE")
	c.nodes = [
		{"id": "procession", "key": "FLOW24_PROCESSION", "pos": Vector2(0.5, 0.12)},
		{"id": "slip", "key": "FLOW24_SLIP", "pos": Vector2(0.5, 0.28)},
		{"id": "24.1", "key": "FLOW_24_1", "pos": Vector2(0.3, 0.46), "outcome": true},
		{"id": "24.2", "key": "FLOW_24_2", "pos": Vector2(0.7, 0.46), "outcome": true},
		{"id": "light", "key": "FLOW24_LIGHT", "pos": Vector2(0.5, 0.64)},
	]
	c.edges = [["procession", "slip"], ["slip", "24.1"], ["slip", "24.2"], ["24.1", "light"], ["24.2", "light"]]
	c.taken["procession"] = true
	c.taken["slip"] = true
	c.taken["light"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH24_STATS") % [stumbles, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "24.1", "late": "24.2"}.get(v, "24.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("24", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done
	# Niko yalnız dostsa alayda; niko_slow'da çocuğa Niko'suz sürenin dolmasından sonra yetişildi
	ok = ok and (niko != null) == v.begins_with("niko")
	if v == "niko_slow":
		ok = ok and _kid_elapsed > KID_TIME
	ok = ok and _eclipse_again == (v == "eclipse")
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s)" % [expected, _outcome, not page.is_empty()])
	print("AUTOTEST %s chapter=24 variant=%s outcome=%s stumbles=%d kid=%s niko=%s steadied=%d kid_t=%.1f" % ["PASS" if ok else "FAIL", v, _outcome,
		stumbles, _kid_saved, niko != null, _niko_steadied, _kid_elapsed])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(name))
	print("shot: " + name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	player.show_remote(false)
	_place_litter(0.4)
	player.pinned = true
	_seat()
	await get_tree().create_timer(0.5, false).timeout
	player.face(litter.global_position + Vector3(0, 1.6, 4.0))
	_storm(true, true)
	meter.visible = true
	meter.value = 0.4
	phase = "shots"
	await get_tree().create_timer(1.2, false).timeout
	await _shot("c24_01_storm.png")
	hud.visible = false
	meter.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	# Alayın önünden: haç, fenerler ve rahipler önde, ardından ikona, en arkada halk
	cv.global_position = litter.global_position + Vector3(2.3, 2.3, 9.0)
	cv.look_at(litter.global_position + Vector3(0, 1.6, 0), Vector3.UP)
	cv.fov = 60.0
	cv.make_current()
	await _shot("c24_cover.png")
	player.camera.make_current()
	hud.visible = true
	meter.visible = false
	await _to_ayasofya()
	GameState.kurulum_perdesi_kapat()
	await get_tree().process_frame     # Look'un ertelenmiş ortam kurulumu bitsin (bkz. _fog_day)
	_fog()
	_evening()
	_isik_yon = (FOG_START - DOME_LIGHT).normalized()
	_isik_yaz(1.0)
	dome_light.visible = true
	player.pinned = false
	_tasiyicilar(false)
	player.global_position = FOG_START
	player.face(DOME_LIGHT)
	await get_tree().create_timer(0.5, false).timeout
	await _shot("c24_02_dome.png")
	get_tree().quit()
