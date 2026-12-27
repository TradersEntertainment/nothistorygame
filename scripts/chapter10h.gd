extends Node3D
## Bölüm 10H — Heyet (Tolga · 25 Nisan 1453). CHAPTERS Bölüm 10 (Heyet), EXPANSION §2.
##
## 9.4'te Lütfi'nin teklifi kabul edildi. Osmanlı heyeti beyaz bayrak altında surların içine girer;
## Tolga "Frenk danışman"dır. Huzurda Lütfi her şeyi yanlış tercüme eder, Theodoros Tolga'ya fısıldar:
##   ⏱ üç kez: Lütfi'yi düzelt ya da karışma. Doğruluk ≥ 1 → 10H.1 (İmparator'un mektubu), 0 → 10H.2 (heyet rezil)
## Mektup (10H.1): aç ya da açma.
## Kapanışta İmparator Frenk'i bir an alıkoyar: ⏱ "Majeste... gelecekten geliyorum."
##   "Bunu size söyleyemem" → byz_honest (Fatih sahnesinin aynası)
##   "Size yardım edebilirim" → Bizans'ı Kurtar: gece üç görev, her biri Direniş +1 (EXPANSION §2.2)
##     📦 Gediği (topların surda açtığı yarık) barikatla kapat, koli bandıyla · 🔋/uyarı Giustiniani · 🥜 zincir nöbetçileri
## Direniş ≥ 1 → Bölüm 11'den sonra 12 yerine "Son Akşam" (12B); dünya W10/W11/W12 (1454, 1455, Ertelendi).
##   --autotest[=shame|save|save1|honest|open|next]   (varsayılan: 10H.1, itiraf yok)

const BizansIc := preload("res://scripts/world/ist/bizans_ic_kit.gd")
const Yoldas := preload("res://scripts/npc/yoldas.gd")
const Devriye := preload("res://scripts/level/fener_devriye.gd")
const BREACH := Vector3(32.4, 0.0, -21.6)      # kapısız, düz sur yüzü (−26'da barikat sağlam kemerli kapının önüne çakılıyordu)
const YOL_1 := Vector3(22.6, 0.0, -1.6)        # heyetin kapıdan caddeye yolu
const YOL_2 := Vector3(21.0, 0.0, -12.6)
const SALON_ON := 13.3                          # HALL'dan bu kadar doğuda kapının dışı
const HALL := Vector3(-27.0, 0.0, -14.0)      # ByzCity.EMPEROR_POS
const SALON_NOBET := [{"x": [4.35, 9.9], "z": -3.75, "yon": 0.0}, {"x": [4.35, 9.9], "z": 3.75, "yon": PI}]      # sütunların önünde, yol açık
const SALON_NOBETCI := [["spear_shield", "biz_muhafiz2"], ["spear", "biz_mizrakci"], ["spear_shield", "biz_muhafiz"], ["spear_shield", "biz_muhafiz2"]]
const BAYRAK_YER := Vector3(11.98, 0, 3.15)      # HALL'a göre: salon kapısının yanı, duvar dibi
const BAYRAK_RENK := Color("f4f1ea")
const SPEAKERS := {"emperor": "SPK_EMPEROR", "lutfi": "SPK_LUTFI", "theodoros": "SPK_THEODOROS", "envoy": "SPK_ENVOY",
	"niko": "SPK_NIKO", "giustiniani": "SPK_GIUST"}

var city: ByzCity
var player: Player
var hud: Hud
var phase := "intro"
var _outcome := ""
var _busy := false
var _truth := 0
var _helping := false
var _done: Dictionary = {}        # gece görevleri
var lutfi: Person
var envoy: Person
var theodoros: Person
var _stockade: Node3D
var _kat: Array[Node3D] = []      # barikatın aşamaları: her tokmakta bir kat çakılır


func _ready() -> void:
	GameState.snapshot(10)
	_apply_autotest_setup()
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.interacted.connect(_on_interact)
	player.focus_changed.connect(_on_focus)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(GameState.telsiz_bag)
	hud.bag_locked = true
	hud.update_bag(GameState.bag)
	player.show_remote(true)
	city = ByzCity.new()
	add_child(city)
	city.niko.look_target = player
	_build()
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.autotest and GameState.autotest_variant == "yuru":
		_tasima10_yuru()
		return
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _apply_autotest_setup() -> void:
	if not GameState.autotest:
		return
	GameState.chapter_outcomes[9] = "9.4"
	GameState.chapter_outcomes[6] = "6a.2"
	if GameState.autotest_variant == "pass":
		# 6b'de martıdan geri alınan Misafir İzni cepte (Theodoros ordugâha gelmedi: 6b.2)
		GameState.chapter_outcomes[6] = "6b.2"
		GameState.pocket_add("guest_pass", "permit_6b")
	if not GameState.flags.get("bag_override", false):      # --bag=... verildiyse çanta olduğu gibi
		for id in ["tape", "powerbank", "chickpeas"]:
			if not id in GameState.bag:
				GameState.bag.append(id)


## TAŞIMA-10 =yuru: gerçek Player botu gecenin yolu: doğuş → gedik → Giustiniani → kapı (eski ve yeni aynı noktalar)
func _tasima10_yuru() -> void:
	var BOT := load("res://tests/_ist/tasima9_bot.gd")
	city.make_night()
	Night.mesaleler(self, true)
	# sokaklar boyunca: ana cadde (x 2,5), doğu-batı caddesi (z −14), iskelenin güneyinden sura, gedik; geri ve kapı yolu
	# G22: bölünmüşte gecenin yolu sur parçasında başlar (doğu-batı caddesinin sur ağzı)
	var bas := ByzCity.START + Vector3(0, 0.05, 0)
	var ic: Array = [["cadde", Vector3(2.5, 0.0, 4.0), 0.0], ["meydan", Vector3(2.5, 0.0, -13.7), 0.0],
		["meydan_dogu", Vector3(8.0, 0.0, -16.5), 0.0]]
	if city.saray_kok != null:
		bas = Vector3(ByzCity.BOLME_X + 2.0, 0.05, -14.0)
		ic = []
	await BOT.yuru(self, player, hud, bas, ic + [
		["dogu_caddesi", Vector3(22.0, 0.0, -16.5), 0.0],
		["iskele_guneyi", Vector3(22.0, 0.0, -20.0), 0.0],
		["sur_dibi", Vector3(29.5, 0.0, -20.0), 0.0],
		["gedik", BREACH + Vector3(-2.2, 0, 0.0), 0.0],
		["giust", ByzCity.GIUST_POS + Vector3(-2.4, 0, 1.2), 0.0],
		["kapi_yolu", Vector3(22.0, 0.0, -2.0), 0.0],
		["kapi", ByzCity.EXIT_POS + Vector3(-2.0, 0, 0.0), 0.0],
	], "yeni" if city.sur_yeni else "eski")


func _d(sec: float) -> float:
	return 0.05 if GameState.autotest else sec


func _wait(sec: float) -> void:
	await get_tree().create_timer(_d(sec), false).timeout      # duraklatmada beklemez


# ================================================================ sahne

func _build() -> void:
	if BizansIc.salon_var():      # huzurda salon nöbetçisiz değil
		load("res://scripts/level/nobet_sirasi.gd").kur(self, city.ic_global(HALL), SALON_NOBET, {"no": 260, "kisi": SALON_NOBETCI})
	# Heyet: Lütfi, elçi, beyaz bayrak
	lutfi = Person.new({"face": "lutfi", "coat": Color("3a6b3a"), "pants": Color("2a3a2a"), "hat": "turban", "mustache": true, "beard": true,
		"hair": Color("3a2a1e"), "robe": Color("3a6b3a")})
	lutfi.set_meta("eller_onde", "iki")
	add_child(lutfi)
	envoy = Person.new({"coat": Color("8a6a3a"), "pants": Color("4a3a2a"), "hat": "turban", "beard": true, "mustache": true,
		"hair": Color("5a5a5a"), "robe": Color("a8804a"), "skin": Color("d9a07a")})
	envoy.set_meta("spk", "SPK_ENVOY")
	add_child(envoy)
	envoy.equip("flag", BAYRAK_RENK)      # beyaz bayrak elinde (gönder yanında boşta duruyordu)
	theodoros = Person.new({"coat": Color("5a3a6a"), "pants": Color("3a2a4a"), "hat": "kamelaukion", "robe": Color("5a3a6a"),
		"beard": true, "hair": Color("6a6a6a"), "skin": Color("e0b08a")})
	theodoros.set_meta("spk", "SPK_THEODOROS")
	theodoros.set_meta("eller_onde", "iki")
	add_child(theodoros)
	theodoros.visible = false      # sarayda bekler (bölüm açılırken surun önündeki çayırda tek başına dikiliyordu)
	# Gedik: Urban'ın toplarının surda açtığı yarık. Savunucular her gece tahta, fıçı ve toprakla kapatır.
	var k := BREACH
	if not city.sur_yeni:
		# Düzensiz yarık: üst üste binen, eğik koyu parçalar ve kırık tuğla kenarları
		for spec in [[Vector3(0.2, 2.6, 2.2), Vector3(0.12, 1.3, 0.1), 0.0], [Vector3(0.2, 1.8, 1.4), Vector3(0.12, 2.4, -0.5), 18.0],
				[Vector3(0.2, 1.4, 1.2), Vector3(0.12, 2.2, 0.8), -24.0], [Vector3(0.2, 0.9, 0.9), Vector3(0.12, 3.1, 0.1), 40.0]]:
			Props.box(self, spec[0], k + spec[1], Color("1a1410"), Vector3(spec[2], 0, 0))
		for i in 7:
			Props.box(self, Vector3(0.3, 0.22, 0.45), k + Vector3(-0.05, 0.4 + i * 0.45, (-1.25 if i % 2 == 0 else 1.2) + (i % 3) * 0.1), Color("8a4a36"), Vector3(i * 17.0, 0, 0))
		for i in 9:
			var rp := k + Vector3(-0.3 - (i % 3) * 0.5, 0.25 + (i / 3) * 0.2, -1.2 + (i % 4) * 0.8)
			Props.ball(self, 0.35 + (i % 3) * 0.1, rp, Color("b8a888").darkened((i % 3) * 0.1), Vector3(1.2, 0.7, 1.0), 6)
	else:
		# TAŞIMA-12: surun dibinde top yarasından düşmüş moloz: koyu, düzensiz, köşeli taş + tuğla kırığı + toz (yuvarlak soluk
		# "kaya" topları yerine; tek ağ, çarpışmasız: oynanış, barikat ve etkileşim aynı)
		_moloz_yeni(k)
		_yarik(k)
	# Yarım kalmış barikat: birkaç dikme ve fıçı
	if Mutfak.acik():
		_barikat(k)
	else:
		for z in [-1.2, 1.2]:
			Props.cyl(self, 0.08, 3.0, k + Vector3(-0.6, 1.5, z), Color("6a4a2c"), Vector3.ZERO, 5)
		for z in [-0.9, 0.9]:
			Props.cyl(self, 0.35, 0.8, k + Vector3(-1.0, 0.4, z), Color("7a5030"), Vector3.ZERO, 10)
		_stockade = Node3D.new()
		add_child(_stockade)
		_stockade.visible = false
	for y in ([] if Mutfak.acik() else [0.6, 1.2, 1.8, 2.4]):
		Props.box(_stockade, Vector3(0.12, 0.3, 2.8), k + Vector3(-0.6, y, 0), Color("8a6440"))
	if not Mutfak.acik():
		for y in [0.9, 2.1]:
			Props.box(_stockade, Vector3(0.14, 0.12, 2.9), k + Vector3(-0.68, y, 0), Color("c8a468"))
		Props.cyl(_stockade, 0.35, 0.8, k + Vector3(-1.0, 1.2, 0), Color("7a5030"), Vector3.ZERO, 10)
	Props.interactable(self, "gedik", Vector3(1.4, 2.6, 3.0), k + Vector3(-0.9, 1.3, 0))
	city.lights.append(Night.torch(self, k + Vector3(-1.2, 0, 1.8), 2.4))
	Night.mesaleler(self, false)      # heyet gündüz gelir; gece görevlerinde yanar


const Mutfak := preload("res://scripts/level/mutfak.gd")

## Yarım barikat: yontulmuş dikmeler, payandalar, fıçılar, toprak küfesi, yerde bekleyen kalaslar. Kapatılınca (_stockade)
## aralarına aralıklı kalaslar çakılır, dibine çuval dizilir, üstüne Tolga'nın koli bandı çekilir (kutu levhalardı; ortadaki
## fıçı iki fıçının arasında havada duruyordu)
func _barikat(k: Vector3) -> void:
	Mutfak.direkler(self, [
		[k + Vector3(-0.56, -0.15, -1.2), k + Vector3(-0.6, 3.0, -1.22), 0.085],
		[k + Vector3(-0.6, -0.15, 1.2), k + Vector3(-0.57, 2.86, 1.17), 0.08],
		[k + Vector3(-1.62, -0.05, -1.32), k + Vector3(-0.62, 1.9, -1.24), 0.055],
		[k + Vector3(-1.6, -0.05, 1.36), k + Vector3(-0.62, 1.8, 1.22), 0.055]], Color("7a5836"), 21)
	Mutfak.fici(self, k + Vector3(-1.0, 0, -0.92), 20.0)
	Mutfak.fici(self, k + Vector3(-1.02, 0, 0.9), 140.0)
	Mutfak.toprak_kufe(self, k + Vector3(-1.75, 0, -0.75), Vector3(0.56, 0.46, 0.56), 40.0)
	var yer: Array = []
	for i in 4:
		yer.append([Vector3(2.5 - 0.15 * (i % 2), 0.05, 0.24), k + Vector3(-2.3 - (i % 2) * 0.27, 0.03 + (i / 2) * 0.052, 0.95 + 0.1 * i), Color("8a6644").darkened(0.08 * (i % 3)), Vector3(0, 84.0 + 5.0 * i, 0)])
	Mutfak.kalaslar(self, yer)
	_stockade = Node3D.new()
	add_child(_stockade)
	_stockade.visible = false
	for i in 4:
		var kn := Node3D.new()
		_stockade.add_child(kn)
		_kat.append(kn)
	var kl: Array = []
	for i in 8:
		kl.append([Vector3(2.78 + 0.16 * ((i * 3) % 4), 0.29, 0.055), k + Vector3(-0.7 - 0.012 * (i % 2), 0.24 + i * 0.325, 0.05 * ((i * 5) % 3 - 1)), Color("94704a").darkened(0.07 * ((i * 2) % 4)), Vector3(0, 90, [1.2, -2.0, 0.6, 2.4, -1.0, -2.8, 1.6, -0.6][i])])
	for i in 3:
		Mutfak.kalaslar(_kat[i], kl.slice(i * 3, mini(i * 3 + 3, 8)))
	for i in 5:
		Mutfak.esya(_kat[2], "esya_barut_torbasi", k + Vector3(-1.42 - 0.05 * (i % 2), 0.0 if i < 3 else 0.27, [-0.58, 0.0, 0.58, -0.3, 0.3][i]), Vector3(0.4, 0.3, 0.6), 4.0 * (i % 3 - 1), {"doygunluk": 0.45, "ton": Color(0.95, 0.88, 0.74)})      # çarpışmasız: gizliyken yolu kesmesin
	# koli bandı: iki çapraz, bir yatay şerit; kalasların yüzüne yapışık, hafif parlak
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color("c39a5c")
	bm.roughness = 0.3
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	for b: Array in [[1.35, 34.0, 3.0], [1.35, -33.0, 3.0], [2.05, 2.0, 2.7], [0.72, -2.5, 2.7]]:
		var q := QuadMesh.new()
		q.size = Vector2(b[2], 0.095)
		q.material = bm
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis(Vector3.BACK, deg_to_rad(b[1])), k + Vector3(-0.752 - 0.002 * absf(b[1]) * 0.1, b[0], 0.0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_kat[3].add_child(mi)


## Surdaki yarık: gülle çarpıp yüz taşlarını dökmüş. Ağzı kırık taş ve tuğla dişli, içi harçlı dolgudan karanlığa iner; dipten
## adam boyunu aşan düzensiz oyuk (görev "yarığı kapat" diyordu, duvar sapasağlamdı). Tek ağ, sur yüzünün önünde
func _yarik(k: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 210426
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 26
	var o := k + Vector3(0.06, 1.15, 0.0)
	var dis: Array[Vector3] = []
	var orta: Array[Vector3] = []
	var ic: Array[Vector3] = []
	for i in n:
		var a := TAU * i / n
		var yk := (1.75 if sin(a) > 0.0 else 1.2) * rng.randf_range(0.84, 1.12)
		var gn := 1.22 * rng.randf_range(0.82, 1.14)
		var v := Vector3(0, sin(a) * yk, cos(a) * gn)
		dis.append(o + v + Vector3(-0.012, 0, 0))
		orta.append(o + v * rng.randf_range(0.74, 0.84) + Vector3(-0.02, 0, 0))
		ic.append(o + v * rng.randf_range(0.42, 0.55) + Vector3(-0.026, 0, 0))
	for i in n:
		var j := (i + 1) % n
		var c1 := Color("5a4a3a").darkened(rng.randf_range(0.0, 0.25))
		_ucgen(st, dis[i], dis[j], orta[j], c1)
		_ucgen(st, dis[i], orta[j], orta[i], c1)
		var c2 := Color("2c231b").darkened(rng.randf_range(0.0, 0.2))
		_ucgen(st, orta[i], orta[j], ic[j], c2)
		_ucgen(st, orta[i], ic[j], ic[i], c2)
		_ucgen(st, ic[i], ic[j], o + Vector3(-0.03, 0, 0), Color("0b0907"))
	var tas := [Color("6e6656"), Color("5e584c"), Color("7a7060"), Color("686052")]
	var tug := [Color("7a4434"), Color("6a3a2c"), Color("8a5040")]
	for i in 46:      # ağzın dişleri: taş, arada tuğla sırası
		var a := TAU * i / 46.0 + rng.randf_range(-0.05, 0.05)
		if sin(a) < -0.8:
			continue
		var p := dis[int(round(a / TAU * n)) % n].lerp(o, rng.randf_range(-0.03, 0.12))
		var t := rng.randf() < 0.35
		var boy := Vector3(0.14, 0.06, rng.randf_range(0.18, 0.3)) if t else Vector3(rng.randf_range(0.12, 0.2), rng.randf_range(0.16, 0.3), rng.randf_range(0.2, 0.38))
		var c: Color = tug[rng.randi() % 3] if t else tas[rng.randi() % 4]
		_parca(st, rng, p, boy, Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.2, 0.2), 0.0), c.darkened(rng.randf_range(0.0, 0.2)), 0.3)
	var mi := MeshInstance3D.new()
	mi.name = "GedikYarik"
	mi.mesh = st.commit()
	var m := Scenery._vc_mat()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	add_child(mi)


## TAŞIMA-12: gedik molozu (yeni sur): k surun şehir yüzünün dibi (−x şehir). Yığın sura yaslanır (yüksekliği sura doğru
## artar, iki yana iner); taşlar köşeleri oynatılmış altı yüzlü parçalar (düz gölgeli, her biri farklı), tuğlalar kırık
## köşeli çubuklar (kiremit rengi), altta koyu toz/harç lekesi. Her parça yığının o noktadaki yüzeyine yarı gömülü oturur
## (havada parça yok); en altta zemine değen iri taşlar.
func _moloz_yeni(k: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 104526
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tas := [Color("6e6656"), Color("5e584c"), Color("7a7060"), Color("54503f"), Color("686052")]
	var tug := [Color("7a4434"), Color("6a3a2c"), Color("8a5040"), Color("5c3428")]
	var yig := func(u: float, z: float) -> float:      # yığın yüzeyi: u surdan uzaklık (m), z yana
		var a := clampf(1.0 - u / 2.6, 0.0, 1.0)
		var b := clampf(1.0 - pow(z / 2.3, 2.0), 0.0, 1.0)
		return 0.62 * pow(a, 1.2) * b
	# Toz ve harç lekesi (düzensiz çokgen, zeminin 1 cm üstü)
	var n_t := 14
	var tc := Vector3(-1.1, 0.012, 0.0)
	var rr: Array[float] = []
	for i in n_t:
		rr.append(rng.randf_range(1.7, 2.5))
	for i in n_t:
		var a0 := TAU * i / n_t
		var a1 := TAU * (i + 1) / n_t
		var r0: float = rr[i]
		var r1: float = rr[(i + 1) % n_t]
		_ucgen(st, k + tc, k + tc + Vector3(cos(a0) * r0 * 0.7, 0, sin(a0) * r0), k + tc + Vector3(cos(a1) * r1 * 0.7, 0, sin(a1) * r1),
			Color("4a4338"))
	# Taşlar: önce yığının gövdesi (iri, alçak), sonra yüzeye dağılan orta ve küçük parçalar
	# Gövde: iri taşlar yığının yüzeyine kadar yükselir (merkez yüzeyin yarısında): üstteki küçük parçalar gövdeye basar
	for i in 80:
		var iri := i < 30
		var u := rng.randf_range(0.0, 2.4) if not iri else rng.randf_range(0.05, 1.9)
		var z := rng.randf_range(-2.1, 2.1) if not iri else rng.randf_range(-1.7, 1.7)
		var h: float = yig.call(u, z)
		var boy := Vector3(rng.randf_range(0.34, 0.6), rng.randf_range(0.26, 0.42), rng.randf_range(0.3, 0.55)) if iri else \
			Vector3(rng.randf_range(0.09, 0.3), rng.randf_range(0.06, 0.2), rng.randf_range(0.08, 0.28))
		var y := maxf(h - boy.y * 0.5, boy.y * 0.35) if not iri else maxf(h * 0.55, boy.y * 0.4)
		var c: Color = tas[rng.randi() % tas.size()]
		_parca(st, rng, k + Vector3(-u - 0.05, y, z), boy, Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)),
			c.darkened(rng.randf_range(0.0, 0.18)), 0.32)
	# Tuğla kırıkları (bütün ya da yarım; yüzeyde, eğik)
	for i in 34:
		var u := rng.randf_range(0.1, 2.5)
		var z := rng.randf_range(-2.2, 2.2)
		var h: float = yig.call(u, z)
		var yarim := rng.randf() < 0.55
		var boy := Vector3(0.13 if yarim else 0.26, 0.055, 0.12)
		var c: Color = tug[rng.randi() % tug.size()]
		_parca(st, rng, k + Vector3(-u - 0.05, maxf(h - 0.03, 0.03), z), boy, Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)),
			c.darkened(rng.randf_range(0.0, 0.15)), 0.12)
	var mi := MeshInstance3D.new()
	mi.name = "GedikMoloz"
	mi.mesh = st.commit()
	var m := Scenery._vc_mat()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	add_child(mi)


## Köşeleri oynatılmış altı yüzlü taş/tuğla parçası (düz gölge: her üçgen kendi normaliyle)
static func _parca(st: SurfaceTool, rng: RandomNumberGenerator, c: Vector3, boy: Vector3, rot: Vector3, col: Color, oyna: float) -> void:
	var b := Basis.from_euler(rot)
	var v: Array[Vector3] = []
	for i in 8:
		var s := Vector3(-0.5 if (i & 1) == 0 else 0.5, -0.5 if (i & 2) == 0 else 0.5, -0.5 if (i & 4) == 0 else 0.5)
		s += Vector3(rng.randf_range(-oyna, oyna) * 0.5, rng.randf_range(-oyna, oyna) * 0.5, rng.randf_range(-oyna, oyna) * 0.5)
		v.append(c + b * (s * boy))
	for f: Array in [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]:
		var cc := col.lightened(0.07) if f[0] == 2 else col      # üst yüz bir ton açık
		_ucgen(st, v[f[0]], v[f[1]], v[f[2]], cc, c)
		_ucgen(st, v[f[0]], v[f[2]], v[f[3]], cc, c)


## Üçgen; normal merkez (o) dışına bakar (düz gölge), yüz iki yanlı çizilir
static func _ucgen(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, o := Vector3.INF) -> void:
	var n := (c - a).cross(b - a).normalized()
	if o == Vector3.INF:
		if n.y < 0.0:
			n = -n
	elif n.dot((a + b + c) / 3.0 - o) < 0.0:
		n = -n
	for p: Vector3 in [a, b, c]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(p)


var _bayrak: Node3D      # kapının yanında duvara yaslı duran beyaz bayrak

## Huzura bayrakla girilmez: elçi beyaz bayrağı kapının yanında duvara yaslar, çıkınca alır
func _elci_bayrak(elde: bool) -> void:
	if not BizansIc.salon_var() or elde == (_bayrak == null):
		return
	if elde:
		_bayrak.queue_free()
		_bayrak = null
		envoy.remove_meta("eller_onde")
		envoy.equip("flag", BAYRAK_RENK)
		return
	envoy.unequip("Asa")
	envoy.remove_meta("armed")
	envoy.set_meta("eller_onde", "iki")
	_bayrak = load("res://scripts/level/gonder.gd").kur(self, city.ic_global(HALL) + BAYRAK_YER, {"renk": BAYRAK_RENK, "egim": 10.0, "yon": Vector3(0.3, 0, 1.0)})


## KARAR 12: taht salonunun kapısı (doğu yüzü x 11,5): Tolga sokakta, eksende; Lütfi ile elçi kapının iki yanına yakın, yol açık
func _place_doorstep() -> void:
	var c := city.ic_global(HALL)
	player.global_position = c + Vector3(16.4, 0.05, 0.0)
	player.face(c + Vector3(6.0, 1.9, 0.0))
	lutfi.global_position = c + Vector3(14.3, 0, -0.95)
	envoy.global_position = c + Vector3(13.6, 0, 1.15)
	_elci_bayrak(false)
	for p: Person in [lutfi, envoy]:
		p.look_target = player


## isinla: oyuncu ile heyet de yerine konur (salon yürünerek girilince yalnız İmparator'un yanındakiler hazırlanır)
func _place_audience(isinla := true) -> void:
	# G22: saray avlusu iç mahallede (~430 m içeri): HALL iç grubun yerelinde
	var c := city.ic_global(HALL)
	theodoros.visible = true
	theodoros.global_position = c + Vector3(2.3, 0, 1.7)      # Tolga'nın önünde, yanında fısıldar: kadrajda (kenarda yarım kesikti)
	theodoros.look_target = player
	if not isinla:
		return
	lutfi.global_position = c + Vector3(1.4, 0, -1.1)
	envoy.global_position = c + Vector3(1.4, 0, 1.1)
	_elci_bayrak(false)
	_heyet_doner()
	player.global_position = c + Vector3(4.4, 0.05, 0.0)
	player.face(city.emperor.global_position + Vector3(0, 1.4, 0))


func _heyet_doner() -> void:
	for p in [lutfi, envoy]:
		p.look_at_from_position(p.position, city.emperor.global_position, Vector3.UP)
		p.rotate_y(PI)
	envoy.look_target = city.emperor      # Sultan'ın teklifi İmparator'a söylenir (elçi sırtını ona dönüp Tolga'ya okuyordu)
	lutfi.look_target = city.emperor      # Lütfi tercümeyi İmparator'a yapıyor: bakışı İmparator'da (Tolga'ya değil)


## Huzurda kim kime söylüyorsa ona bakar (satırın başında çağrılır). Theodoros fısıldarken Tolga'ya, tercüme ederken
## İmparator'a döner: bütün huzur boyunca sırtı hükümdara dönüktü, düzeltmenin ona nasıl ulaştığı görünmüyordu
func _bak(kim: Person, kime: Node3D) -> Callable:
	return func() -> void:
		if is_instance_valid(kim):
			kim.look_target = kime


## Düzeltilmeyen çeviri: teklifi İmparator'a Theodoros ulaştırır. Sözsüz bir an: yanına varıp kulağına eğilir, İmparator
## başını kaldırır (İmparator duymadığı teslim teklifine cevap veriyordu)
func _kulagina() -> void:
	if GameState.autotest or not _karsilandi:
		return
	var yer := theodoros.global_position
	var e := city.emperor.global_position
	theodoros.look_target = null
	player.frozen = false
	var w := Walker.go(theodoros, e + Vector3(1.05, 0, 0.75), 1.7)
	await _varsin(w, 4.0)
	theodoros.look_target = city.emperor
	city.emperor.look_target = theodoros
	theodoros.talking = true
	await _wait(1.7)
	theodoros.talking = false
	city.emperor.look_target = null
	city.emperor.emote("nod")
	await _wait(0.5)
	theodoros.look_target = null
	Walker.go(theodoros, yer, 1.7).arrived.connect(func() -> void:
		if is_instance_valid(theodoros) and theodoros.look_target == null:
			theodoros.look_target = city.emperor)
	player.frozen = true


## Yürüyen varana dek (en çok sn): takılan yürüyüş akışı kilitlemez
func _varsin(w: Node, sn: float) -> void:
	var t := 0.0
	while is_inside_tree() and is_instance_valid(w) and not w.is_queued_for_deletion() and t < sn:
		t += get_process_delta_time()
		await get_tree().process_frame


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	Audio.music("byzantium")
	await hud.card([[tr("UI_CH10H_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH10H_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	# Kapıdan giriş
	var gate := ByzCity.EXIT_POS + Vector3(-3.0, 0, 0)
	lutfi.position = gate + Vector3(-1.4, 0, -1.0)
	envoy.position = gate + Vector3(-1.8, 0, 0.8)
	player.global_position = gate + Vector3(0, 0.05, 0.4)
	player.face(gate + Vector3(-10.0, 1.6, 0))
	lutfi.look_target = player
	if not GameState.flags.get("has_kaftan", false):
		lutfi.hold_item(Handover.kaftan_model(), false, false)      # yedek kaftan baştan kolunda (uzatırken elinde beliriyordu)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	await _say("SPK_ENVOY", "D10H_E_01")
	if GameState.autotest:
		await _say("SPK_LUTFI", "D10H_L_02")
		await _t("D10H_T_03")
	else:
		await _kapidan_yuru()
	# "Kaftanını düzelt": kaftanı yoksa (pazar yolunda kazanılır) Lütfi kendi yedeğini giydirir
	if not GameState.flags.get("has_kaftan", false):
		lutfi.look_target = player      # yolda gidiş yönüne bakıyordu: kaftanı uzatırken yanı dönük kalıyordu
		if GameState.autotest:
			await _say("SPK_LUTFI", "D10H_L_KAFTAN")
		else:
			# Lütfi uzatır, oyuncu alır (kaftan kendiliğinden giydiriliyordu)
			hud.say_chain([["SPK_LUTFI", "D10H_L_KAFTAN"]])
			phase = "kaftan"
			var kn := Props.interactable(lutfi, "kaftan", Vector3(1.0, 2.0, 1.0), Vector3(0, 1.0, 0))
			hud.set_objective(tr("UI_OBJ10H_KAFTAN"), lutfi, 1.2)
			while phase == "kaftan":      # istem görünürken E çalışır (söz bitene dek hiçbir şey yapmıyordu)
				await get_tree().process_frame
			kn.queue_free()
			player.frozen = true
			hud.set_objective("")
			hud.set_prompt("")
		# Kaftan Lütfi'nin elinden Tolga'ya geçer ve giyilir (bir anda üstünde beliriyordu). İkisi yüz yüze, kol boyunda: Tolga'nın
		# kolları iki metre ötedeki Lütfi'ye boru gibi uzanıyordu
		if not Handover.instant():
			Stage.oyuncu_don(player, lutfi.global_position + Vector3(0, 1.15, 0), 0.35)
			await Stage.approach(lutfi, player.global_position, 1.05, 1.7)
			await Stage.oyuncu_don(player, lutfi.global_position + Vector3(0, 1.15, 0), 0.3)
		await Handover.take_from(self, player, lutfi, Handover.kaftan_model(), "kaftan", 0.4)
		GameState.flags["has_kaftan"] = true
		if not Handover.instant():
			await get_tree().process_frame
			# Donuk oyuncuda bakış ilk karede kapanıyor, kararmadan sonra sarayın kapısında kendiliğinden açılıyordu: "Bak, saray"
			# denirken ekranda saray yoktu
			player.frozen = false
			await player.outfit_view()
			player.set("_outfit_pending", false)
			player.frozen = true
			await hud.soz_bitsin()
	player.frozen = true
	# G22: bölünmüş hub'da saray ~430 m içeride: "Bak, saray. Kaftanını düzelt." kapıda değil, kararmadan sonra avlunun
	# kenarında çalar (repliğin çaldığı an değişti; metin ve ses aynı)
	if city.saray_kok == null:
		await _say("SPK_LUTFI", "D10H_L_04")
	await hud.fade_to(1.0, 0.6)
	if city.saray_kok != null and BizansIc.salon_var():
		_place_doorstep()      # KARAR 12: "Bak, saray." kapının önünde çalar, salon açık kapının ardında görünür
		await city.alan_gecis(player.global_position)
		if GameState.autotest:
			await hud.fade_to(0.0, 0.8)
			await _say("SPK_LUTFI", "D10H_L_04")
			_place_audience()
		else:
			_place_audience(false)
			await hud.fade_to(0.0, 0.8)
			await _huzura_yuru()
	else:
		_place_audience()
		await city.alan_gecis(player.global_position)
		await hud.fade_to(0.0, 0.8)
		if city.saray_kok != null:
			await _say("SPK_LUTFI", "D10H_L_04")
	hud.set_objective(tr("UI_OBJ10H_AUDIENCE"))      # huzurda ne yapılacağı hiç söylenmiyordu
	player.free_look = true
	await _audience()
	hud.set_objective("")
	await _private()
	player.free_look = false
	await _disari()
	if _helping:
		await _night()
	await _leave()
	await _end_chapter()


## Heyetin yürüyüşü. Yoldas, önü kapanan kişiyi durduğu yerde "vardı" sayar: kapının ağzında duran oyuncunun yanından
## geçemeyen Lütfi ya da elçi dışarıda kalıyor, onu bekleyen sahne hiç başlamıyordu. Varmadan duran, yolu açılınca yine yürür
var _heyet := {}      # kişi → [Yoldas, noktalar, ayar, takıldığında oyuncunun yeri, ne zamandır takılı]

func _heyet_yola(p: Person, noktalar: Array, ayar: Dictionary) -> void:
	_heyet[p] = [Yoldas.onden(p, player, noktalar, ayar), noktalar, ayar, Vector3.INF, 0.0]


func _heyet_it(dt: float, pay := 1.1) -> void:
	for p: Person in _heyet:
		var h: Array = _heyet[p]
		var n: Array = h[1]
		var son: Vector3 = n[-1]
		var kalan := Vector2(p.global_position.x - son.x, p.global_position.z - son.z).length()
		if kalan <= pay or not is_instance_valid(h[0]) or not h[0].bitti:
			continue
		if h[3] == Vector3.INF:
			h[3] = player.global_position
		h[4] = float(h[4]) + dt
		if player.global_position.distance_to(h[3]) < 1.0 and float(h[4]) < 4.0:
			continue
		# En yakın noktadan sürer (geri dönmez)
		var i := 0
		for k in n.size():
			if p.global_position.distance_to(n[k]) < p.global_position.distance_to(n[i]):
				i = k
		h[0].queue_free()
		_heyet_yola(p, n.slice(i), h[2])


## Kapıdan şehre: Lütfi ile elçi önden yürür, oyuncu serbestçe yanlarında gider; söz yolda söylenir (26 saniye kilitliydi)
func _kapidan_yuru() -> void:
	lutfi.look_target = null
	for i in 2:
		var p: Person = [lutfi, envoy][i]
		var yan := Vector3(-1.35 + 2.7 * i, 0, 0.5 * i)      # iki yandan giderler: Lütfi'nin sırtı oyuncunun yolunu kapatıyordu
		# Önden götürürler, geride kalanı beklerler (oyuncu onlardan hızlıydı: heyet arkada kalıyor, boş yolda tek başına yürüyordu)
		_heyet_yola(p, [YOL_1 + yan, YOL_2 + yan], {"hiz": 2.1, "hizli": 3.7})
	hud.say_chain([["SPK_LUTFI", "D10H_L_02"], ["SPK_TOLGA", "D10H_T_03"]])
	hud.set_objective(tr("UI_OBJ10H_YURU"), YOL_2 + Vector3(0, 1.3, 0), 0.0)
	player.frozen = false
	var bek := 0.0
	while is_inside_tree():
		await get_tree().process_frame
		_heyet_it(get_process_delta_time())
		if hud.chain_busy():
			continue
		if lutfi.global_position.distance_to(YOL_2) < 2.6 and player.global_position.distance_to(lutfi.global_position) < 4.5:
			# Elçi de yerine varsın: kaftan uzatılırken geride kalan elçi bayrağıyla oyuncuyla Lütfi'nin arasından geçiyordu
			bek += get_process_delta_time()
			if envoy.global_position.distance_to(YOL_2) < 2.6 or bek > 6.0:
				break
	hud.set_objective("")


## Salonun kapısından İmparator'un önüne: heyet önden girer, oyuncu kendisi yürür
func _huzura_yuru() -> void:
	var c := city.ic_global(HALL)
	hud.say_chain([["SPK_LUTFI", "D10H_L_04"]])
	hud.set_objective(tr("UI_OBJ10H_HUZUR"), c + Vector3(4.4, 0.1, 0.0), 1.0)
	player.frozen = false
	var girdi := false
	var bek := 0.0
	_heyet.clear()
	while is_inside_tree():
		await get_tree().process_frame
		if girdi:
			var dt := get_process_delta_time()
			_heyet_it(dt)
			var eksik: Array = [lutfi, envoy].filter(func(p: Person) -> bool: return p.global_position.x - c.x >= 2.4)
			bek = bek + dt if _huzurda() and not eksik.is_empty() else 0.0
			# Oyuncu huzurda, biri hâlâ yok: görünmüyorsa salonun içine alınır, oradan yürür; yine olmazsa yerine konur
			for p: Person in eksik:
				var z := -1.0 if p == lutfi else 1.0
				if bek > 24.0:
					_heyet[p][0].dur()
					p.global_position = c + Vector3(1.4, 0, 1.1 * z)
				elif bek > 8.0 and p.global_position.x - c.x > 9.0 and not _gorunur(p.global_position) and not _gorunur(c + Vector3(8.4, 0, 1.9 * z)):
					_heyet[p][0].dur()
					p.global_position = c + Vector3(8.4, 0, 1.9 * z)
					_heyet_yola(p, _heyet[p][1], _heyet[p][2])
		# İmparator heyeti, onlar önüne varırken karşılar: Tolga hâlâ yürüyordur (karşılama donuk dinleniyordu)
		if girdi and not _karsilandi and lutfi.global_position.x - c.x < 2.6 and player.global_position.x - c.x < 9.0:
			_karsilandi = true
			hud.soz_akisi([["SPK_EMPEROR", "D10H_K_01"]])
		if not girdi and not hud.chain_busy():
			girdi = true
			for p: Person in [lutfi, envoy]:
				p.look_target = null
				_heyet_yola(p, [c + Vector3(1.4, 0, -1.1 if p == lutfi else 1.1)], {"hiz": 1.9, "hizli": 3.4})
		if _karsilandi and not hud.chain_busy() and _huzurda() \
				and lutfi.global_position.x - c.x < 2.4 and envoy.global_position.x - c.x < 2.4:
			break
	player.frozen = true
	hud.set_objective("")
	_heyet_doner()
	player.face(city.emperor.global_position + Vector3(0, 1.4, 0))


func _gorunur(yer: Vector3) -> bool:
	return player.camera.is_position_in_frustum(yer + Vector3(0, 1.2, 0)) or player.camera.is_position_in_frustum(yer + Vector3(0, 0.2, 0))


var _karsilandi := false      # İmparator'un karşılama sözü salonda yürürken söylendi


func _huzurda() -> bool:
	var p := player.global_position - city.ic_global(HALL)
	return p.x < 5.9 and absf(p.z) < 3.4      # işaretin dibinde durana yeter (4,9: hedefe varıp bekleyen oyuncu takılıyordu)


## Theodoros'un fısıltısı oyuncu serbestken (yanına sokulabilir); resmî teklif başlamadan huzurdaki yerine döner
func _fisilti(sozler: Array) -> void:
	if GameState.autotest or not _karsilandi:
		await hud.soz_akisi(sozler)
		return
	player.frozen = false
	hud.soz_akisi(sozler, {"konusan": theodoros, "menzil": 5.0})
	# Uzaklaşan oyuncuda fısıltı susup bekler: işaret hemen çıkar (söz bitmeden hiçbir şey geri çağırmıyordu)
	var uzak := false
	while is_inside_tree() and (hud.chain_busy() or not _huzurda()):
		var u: bool = not _huzurda() or player.global_position.distance_to(theodoros.global_position) > (4.0 if uzak else 5.0)
		if u != uzak:
			uzak = u
			if uzak:
				hud.set_objective(tr("UI_OBJ10H_HUZUR"), city.ic_global(HALL) + Vector3(4.4, 0.1, 0.0), 1.0)
			else:
				hud.set_objective(tr("UI_OBJ10H_AUDIENCE"))
		await get_tree().process_frame
	if uzak:
		hud.set_objective(tr("UI_OBJ10H_AUDIENCE"))
	player.frozen = true
	player.face(city.emperor.global_position + Vector3(0, 1.4, 0))


## Huzurdaki sözler oyuncu serbestken akar (yüz saniye kıpırdayamıyordu); yalnız seçimde durur. Uzaklaşan geri çağrılır
func _huzur(sozler: Array, hedef := "UI_OBJ10H_AUDIENCE") -> void:
	if GameState.autotest or not _karsilandi:
		for s: Array in sozler:
			if s.size() > 2:
				(s[2] as Callable).call()
			await _say(s[0], s[1])
		return
	player.frozen = false
	hud.soz_akisi(sozler, {"konusan": theodoros, "menzil": 12.0})
	var uzak := false
	while is_inside_tree() and (hud.chain_busy() or not _huzurda()):
		if _huzurda() == uzak:
			uzak = not uzak
			if uzak:
				hud.set_objective(tr("UI_OBJ10H_HUZUR"), city.ic_global(HALL) + Vector3(4.4, 0.1, 0.0), 1.0)
			else:
				hud.set_objective(tr(hedef) if hedef != "" else "")
		await get_tree().process_frame
	if uzak:      # söz o uzaktayken bitti: "İmparator'un önüne" yazısı huzurda da kalıyordu
		hud.set_objective(tr(hedef) if hedef != "" else "")
	player.frozen = true


## Huzurdan çıkış: oyuncu kapıya kendisi yürür. Mühür kapının dışında, heyetin arkası dönükken kırılır ("Kimse bakmıyorken";
## Theodoros'un gözü önünde kırılıyordu); kovulan heyette Lütfi'nin sözü kapıda söylenir ("Kapıda, Tolga'ya")
func _disari() -> void:
	var c := city.ic_global(HALL)
	var kapi: bool = BizansIc.salon_var()
	if kapi:
		for p: Person in [lutfi, envoy]:
			if _outcome == "10H.2":
				p.look_target = null
				p.talking = false
				Walker.go(p, c + Vector3(SALON_ON + 2.6, 0, -1.7 if p == lutfi else 1.7), 1.8)
			p.visible = true
		if GameState.autotest:
			player.global_position = c + Vector3(SALON_ON + 0.4, 0.05, 0.0)
		else:
			hud.set_objective(tr("UI_OBJ10H_CIK"), c + Vector3(SALON_ON + 1.8, 0.1, 0.0), 1.0)      # çizginin epey ötesi: işaretin dibinde duran da çıkmış sayılır
			player.frozen = false
			while is_inside_tree() and player.global_position.x - c.x < SALON_ON:
				await get_tree().process_frame
			player.frozen = true
			hud.set_objective("")
	if _outcome == "10H.2":
		if kapi:
			player.face(lutfi.global_position + Vector3(0, 1.5, 0))
			lutfi.look_target = player
		await _say("SPK_LUTFI", "D10H_L_SHAME")
		return
	var open := await hud.choose(["UI_CH10H_KEEP", "UI_CH10H_OPEN"], 0.0, 1 if GameState.autotest_variant == "open" else 0)
	if open == 1:
		GameState.flags["letter_opened"] = true
		GameState.paradox += 10
		Audio.sfx("kagit_yirt", -1.0, 1.04)    # mühür kırılır (mektup sahne notuyla elde: "(... mührü kırar)")
		await _t("D10H_T_OPEN")
		await hud.card([[tr("UI_CH10H_LETTER_HEAD"), 22, Color("f2e6c9")], [tr("UI_CH10H_LETTER_TEXT"), 20, Color(1, 1, 1, 0.9)]], 5.0)
		hud.clear_card()
		await _t("D10H_T_OPEN_2")
	else:
		Audio.sfx("cloth", -12.0, 1.2)        # kaftanın içine sokulur (mektup sahne notuyla bir an elde)
		await _t("D10H_T_KEEP")


# ---------------------------------------------------------------- huzur: üç tercüme

func _audience() -> void:
	var v := GameState.autotest_variant
	var fix := 1 if v in ["shame", "pass"] else 0
	if not _karsilandi:
		await _say("SPK_EMPEROR", "D10H_K_01")
	# Theodoros'la ordugâhta yalnız labirent/zindan yolunda (6b.1, 6b.3) karşılaşılmıştı
	var met_theo: bool = GameState.chapter_outcomes.get(6, "") in ["6b.1", "6b.3"]
	var fis: Array = [["SPK_THEODOROS", "D10H_TH_01" if met_theo else "D10H_TH_01_NEW", _bak(theodoros, player)]]
	# Misafir İzni (6b): Theodoros cepten taşan kâğıtta kendi mührünü görür. "Mührümü taşıyan yalan çevirmez": Frenk'e
	# kefil olur; İmparator ilk sözden ona güvenir (doğruluk +1: Lütfi düzeltilmese de mektup verilir)
	if GameState.in_pocket("guest_pass"):
		fis.append(["SPK_THEODOROS", "D10H_TH_PASS", func() -> void:
			player.show_prop("guest_pass", 2.4)
			GameState.pocket_use("guest_pass", "pass_10h")])
		_truth += 1
	await _fisilti(fis)
	# 1. Sultan'ın teklifi: Lütfi "ev almak istiyor" diye çevirir
	await _huzur([["SPK_ENVOY", "D10H_E_OFFER", _bak(theodoros, city.emperor)], ["SPK_LUTFI", "D10H_L_OFFER"],
		["SPK_THEODOROS", "D10H_TH_OFFER", _bak(theodoros, player)]])
	var c := await hud.choose(["UI_CH10H_FIX_1", "UI_CH10H_LEAVE", "UI_CH10H_RENT"], 8.0, fix)
	var cevap: Array = []
	match c:
		0:
			_truth += 1
			# "(Tolga'ya, dişlerinin arasından)": Lütfi söylediği kişiye döner
			# Lütfi söylenirken Theodoros İmparator'a dönmüş, doğrusunu çeviriyor
			cevap = [["SPK_TOLGA", "D10H_T_FIX_1"], ["SPK_LUTFI", "D10H_L_FIXED_1", func() -> void:
					lutfi.look_target = player
					theodoros.look_target = city.emperor],
				["SPK_EMPEROR", "D10H_K_FIXED_1", func() -> void: lutfi.look_target = city.emperor]]
		2:
			cevap = [["SPK_TOLGA", "D10H_T_RENT"], ["SPK_EMPEROR", "D10H_K_RENT", _bak(theodoros, city.emperor)]]
		_:
			cevap = [["SPK_EMPEROR", "D10H_K_HOUSE", _bak(theodoros, city.emperor)]]
	if c != 0:
		await _huzur(cevap)
		cevap = []
		await _kulagina()
	# 2. İmparator'un cevabı: Lütfi "güçlü bir belki" diye çevirir
	await _huzur(cevap + [["SPK_EMPEROR", "D10H_K_ANSWER"],
		["SPK_LUTFI", "D10H_L_ANSWER", func() -> void:      # "(Elçiye, Türkçe)"
			lutfi.look_target = envoy
			envoy.look_target = lutfi],
		["SPK_THEODOROS", "D10H_TH_ANSWER", _bak(theodoros, player)]])
	c = await hud.choose(["UI_CH10H_FIX_2", "UI_CH10H_LEAVE"], 8.0, fix)
	if c == 0:
		_truth += 1
		cevap = [["SPK_TOLGA", "D10H_T_FIX_2", _bak(envoy, player)], ["SPK_ENVOY", "D10H_E_FIXED_2", _bak(envoy, lutfi)]]
	else:
		cevap = [["SPK_ENVOY", "D10H_E_MAYBE"]]
	# 3. Frenk danışmana soru
	await _huzur(cevap + [["SPK_EMPEROR", "D10H_K_FRANK", func() -> void:
			lutfi.look_target = city.emperor
			envoy.look_target = city.emperor
			city.emperor.look_target = player      # "(Tolga'ya döner)"
			hud.set_objective(tr("UI_OBJ10H_CEVAP"))], ["SPK_THEODOROS", "D10H_TH_FRANK", _bak(theodoros, player)]], "UI_OBJ10H_CEVAP")
	c = await hud.choose(["UI_CH10H_FRANK_1", "UI_CH10H_FRANK_2", "UI_CH10H_FRANK_3"], 8.0, 0 if v in ["shame", "pass"] else 2)
	hud.set_objective("")      # iş bitti: mektup verilirken "Lütfi yanlış çevirirse düzelt" ekranda kalıyordu
	# "Bonjour"u Theodoros çevirmez: Tolga'ya bakakalır
	cevap = [["SPK_TOLGA", "D10H_T_FRANK_%d" % (maxi(c, 0) + 1)], ["SPK_EMPEROR", "D10H_K_FRANK_%d" % (maxi(c, 0) + 1),
		_bak(theodoros, player if c <= 0 else city.emperor)]]
	if c == 2:
		_truth += 1
	GameState.flags["ch10h_truth"] = _truth
	if _truth >= 1:
		# Mektup İmparator ondan söz ederken Theodoros'un eline gelir; Theodoros onu Tolga'nın yanına getirir, elden verir
		# (söz bitince yoktan belirip iki metre havada uçuyordu)
		var mektup := Handover.letter_model()
		await _huzur(cevap + [["SPK_EMPEROR", "D10H_K_LETTER", func() -> void:
				theodoros.look_target = city.emperor
				if not Handover.instant():
					theodoros.hold_item(mektup, false, false)],
			["SPK_THEODOROS", "D10H_TH_LETTER", _mektup_getir]], "")
		if not Handover.instant():
			await Stage.approach(theodoros, player.global_position, 1.2, 1.6)
		theodoros.look_target = player
		await Handover.take_from(self, player, theodoros, mektup, "letter", 2.6)
		GameState.flags["byz_letter"] = true
		_outcome = "10H.1"
	else:
		await _huzur(cevap + [["SPK_EMPEROR", "D10H_K_SHAME", _bak(theodoros, city.emperor)]], "")
		GameState.flags["merak"] = int(GameState.flags.get("merak", 0)) - 1
		_outcome = "10H.2"


## Theodoros elinde mektupla Tolga'nın yanına gelir ("(Mektubu Tolga'ya uzatır)")
func _mektup_getir() -> void:
	theodoros.look_target = null
	if not Handover.instant():
		await Stage.approach(theodoros, player.global_position, 1.2, 1.6)
	if is_instance_valid(theodoros):
		theodoros.look_target = player


## Heyet çıkarken İmparator Frenk'i bir an alıkoyar.
func _private() -> void:
	if _outcome != "10H.1":
		return
	var v := GameState.autotest_variant
	# Heyet yürüyerek çıkar (eskiden olduğu yerde kayboluyordu)
	if BizansIc.salon_var():
		for p: Person in [lutfi, envoy]:      # KARAR 12: kapıdan çıkarlar (duvara doğru değil)
			p.look_target = null
			p.talking = false
			# Kapının dışında, arkaları salona dönük beklerler (kapıda yok oluyorlardı)
			var yr := Walker.go(p, city.ic_global(HALL) + Vector3(SALON_ON + 4.2, 0, -2.0 if p == lutfi else 2.0), 1.7)
			if p == envoy:
				yr.arrived.connect(_elci_bayrak.bind(true))
	else:
		lutfi.leave(player.global_position, 6.0, 2.5, true)
		envoy.leave(player.global_position, 6.0, 2.5, true)
	theodoros.look_target = null      # mektubu verip kenara çekilir: İmparator Tolga'nın karşısına geçecek
	Walker.go(theodoros, player.global_position + Vector3(-0.9, 0, 2.0), 1.4).arrived.connect(func() -> void:
		if is_instance_valid(theodoros) and theodoros.look_target == null:
			theodoros.look_target = city.emperor)
	# "Bir an alıkoyar": İmparator tahtın önünden Frenk'in yanına iner, alçak sesle konuşur (7 m öteden diyordu)
	await Stage.approach(city.emperor, player.global_position, 1.8, 1.3)
	await _say("SPK_EMPEROR", "D10H_K_STAY")
	var confess := 0 if v in ["save", "save1", "honest"] else 1
	var c := await hud.choose(["UI_CH10H_CONFESS", "UI_CH10H_SAFE"], 8.0, confess)
	if c != 0:
		await _t("D10H_T_SAFE")
		await _say("SPK_EMPEROR", "D10H_K_SAFE")
		return
	await _huzur([["SPK_TOLGA", "D10H_T_CONFESS"], ["SPK_THEODOROS", "D10H_TH_CONFESS", _bak(theodoros, city.emperor)],
		["SPK_EMPEROR", "D10H_K_CONFESS"]], "")
	GameState.paradox += 10
	c = await hud.choose(["UI_CH10H_CANT_SAY", "UI_CH10H_HELP"], 10.0, 0 if v == "honest" else 1)
	if c == 0:
		await _t("D10H_T_CANT_SAY")
		await _say("SPK_EMPEROR", "D10H_K_CANT_SAY")
		GameState.flags["byz_honest"] = true
		GameState.flags["honest_with_sultan"] = true
		return
	if GameState.has_item("tape"):
		player.show_prop("tape", 2.6)          # İmparator "o yapışkan bez"i görür
	await _huzur([["SPK_TOLGA", "D10H_T_HELP"], ["SPK_EMPEROR", "D10H_K_HELP" if GameState.has_item("tape") else "D10H_K_HELP_NOTAPE"],
		["SPK_THEODOROS", "D10H_TH_HELP", _bak(theodoros, player)]], "")
	_helping = true


# ---------------------------------------------------------------- gece: Bizans'ı Kurtar

func _night() -> void:
	await hud.fade_to(1.0, 0.6)
	city.make_night()      # gece: gökyüzü ve güneş gündüzden kalmasın (eskiden yalnız ekran karartılıyordu)
	Audio.ambience("amb_wall_night")      # gece surda gündüz şehrinin sesi sürüyordu
	Night.mesaleler(self, true)
	city.gece_sokagi()      # "Şehir uyurken... Kimse seni görmesin": gündüzün kalabalığı gece de yürüyordu
	_kapi(false)            # kuşatmada gece surun kapısı kapalı ve sürgülü (ardına kadar açık duruyordu)
	await hud.card([[tr("UI_CH10H_NIGHT"), 30, Color("f2e6c9")], [tr("UI_CH10H_NIGHT_SUB"), 18, Color(1, 1, 1, 0.7)]], 2.4)
	hud.clear_card()
	theodoros.visible = false
	lutfi.visible = false
	envoy.visible = false
	if city.saray_kok != null:
		# G22: gece işleri (gedik, Giustiniani, Niko) ve çıkış surdaki parçada; Niko kapının nöbet yerinde (replikler onu
		# sura koyuyor: "Gece gece surda ne arıyorsun?"). Gece sur parçasında, doğu-batı caddesinin sur ağzında başlar.
		city.niko.global_position = city.sur_global(ByzCity.FICI_POS + Vector3(1.4, 0, 2.2))
		city.niko.rotation.y = PI * 0.5
		_zincir_nobeti()
		_gece_basi()
		await city.alan_gecis(player.global_position)
		_devriye_kur()
	else:
		player.global_position = ByzCity.START + Vector3(0, 0.05, 0)
		player.face(Vector3(10.0, 1.6, -10.0))
	await hud.fade_to(0.0, 0.8)
	phase = "free"
	Lore.scatter(self, "10h")
	player.frozen = false
	_update_objective()
	if GameState.autotest:
		await _auto_night()
	while phase == "free":
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame
	hud.set_objective("")
	if _devriye != null:
		_devriye.birak()
	var direnc := _done.size()
	GameState.flags["direnc"] = direnc
	await hud.fade_to(0.0, 0.3)


func _gece_basi() -> void:
	player.global_position = city.sur_global(Vector3(ByzCity.BOLME_X + 2.0, 0.05, -14.0))
	player.face(city.sur_global(Vector3(30.0, 1.6, -14.0)))


# ---- surun kapısı

func _kanat() -> Node3D:
	return (city.sur_hub.get("parca", {}) as Dictionary).get("kapi_kanat") as Node3D


func _kapi(acik: bool) -> void:
	var k := _kanat()
	if k != null:
		k.call("ac", acik, false)


## Bayrağı gören nöbetçi başını sallar, kanadın yanına gider ve iki kapının da birer kanadını aralar
func _kapi_arala() -> void:
	var k := _kanat()
	if k == null or GameState.autotest:
		return
	var g := city.sur_global(ByzCity.EXIT_POS)
	var nobetci: Person = null
	for p in get_tree().get_nodes_in_group("persons"):
		if p is Person and city.is_ancestor_of(p) and (p as Person).is_visible_in_tree() and p != city.niko and p != city.giustiniani \
				and not (_devriye != null and p in _devriye.kisi) and (p as Person).global_position.distance_to(g) < 6.0 \
				and (nobetci == null or (p as Person).global_position.distance_to(player.global_position) < nobetci.global_position.distance_to(player.global_position)):
			nobetci = p
	# Nöbetçinin yanındaki kanat açılır; kanat şehre doğru döner: önünde duran oyuncu bir adım geri çekilir
	var yan := 1.0 if nobetci == null or nobetci.global_position.z > g.z else -1.0
	var yuz := city.sur_global(Vector3(ByzCity.SurHub.HUB_IC_X, 0, ByzCity.EXIT_POS.z))
	if player.global_position.x > yuz.x - 2.0:
		Stage.walk_player(player, yuz + Vector3(-2.6, 0, -yan * 0.5), 0.2, yuz + Vector3(0, 1.6, 0), 1.5)
	if nobetci != null:
		nobetci.look_target = player
		await _wait(0.5)
		nobetci.emote("nod")
		await _wait(0.9)
		nobetci.look_target = null
		await _varsin(Walker.go(nobetci, yuz + Vector3(-1.0, 0, yan * 2.5), 1.5), 3.0)
	Audio.sfx("kapi_ahsap", 2.0, 0.90)
	Audio.sfx("door_open", -8.0, 0.6)
	for m: Node3D in k.get("kanatlar"):
		if signf(m.global_position.z - g.z) == yan:
			create_tween().tween_property(m, "rotation:y", deg_to_rad(-88.0) * float(m.get_meta("yon")), 2.0).set_trans(Tween.TRANS_SINE)
	await _wait(1.4)
	if nobetci != null and is_instance_valid(nobetci):
		nobetci.look_target = player


# ---- devriye: "Kimse seni görmesin"

var _devriye: Node3D
var _yakalandi_n := 0


func _devriye_kur() -> void:
	if GameState.autotest or GameState.shots_dir != "":
		return
	var yol: Array = []
	for q: Vector2 in [Vector2(24.8, 11.0), Vector2(22.6, 1.0), Vector2(19.4, -5.5), Vector2(20.2, -19.6), Vector2(28.2, -20.2)]:
		yol.append(city.sur_global(Vector3(q.x, 0.0, q.y)))
	_devriye = Devriye.kur(self, player, hud, yol)
	_devriye.connect("yakaladi", _yakalandi)


## Devriye yalnız geri gönderir: işler, eşya ve sonuç değişmez
func _yakalandi() -> void:
	if _busy or phase != "free":
		_devriye.basa(6.0)
		return
	_busy = true
	player.frozen = true
	hud.set_prompt("")
	player.face((_devriye.kisi[0] as Person).global_position + Vector3(0, 1.5, 0))
	await _say("SPK_CITY_GUARD", "CL_BARK_HALT")
	await _say("SPK_CITY_GUARD", "CL_BARK_CURFEW")
	await hud.fade_to(1.0, 0.5)
	_gece_basi()
	_yakalandi_n += 1
	_devriye.basa(8.0 + 8.0 * mini(_yakalandi_n, 3))      # yakalandıkça yol biraz daha uzun boş kalır
	await hud.card([[tr("UI_CH10H_YAKALANDI"), 24, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	await hud.fade_to(0.0, 0.6)
	_busy = false
	player.frozen = false
	_update_objective()
	_on_focus(player.focus_id)


# ---- zincir nöbeti: Niko'nun yanında Haliç'e gitmeye hazır, meşaleli ve torbalı iki nöbetçi

var _zincir: Array[Person] = []


func _zincir_nobeti() -> void:
	var oc := city.sur_global(ByzCity.FICI_POS + Vector3(2.6, 0, 3.4))
	for p in get_tree().get_nodes_in_group("persons"):
		if p is Person and city.is_ancestor_of(p) and (p as Person).visible and p != city.niko and p != city.giustiniani \
				and (p as Person).global_position.distance_to(oc) < 1.6 and _zincir.size() < 2:
			_zincir.append(p)
	if _zincir.size() == 2:
		_zincir[0].equip("torch")
		_zincir[1].carry("sack")


## Niko leblebiyi ikisine de dağıtır; çiğneyerek Haliç'e, zincirin başına giderler
func _zincir_yola() -> void:
	if _zincir.size() < 2 or GameState.autotest:
		return
	var nk := city.niko.global_position
	for i in 2:
		_zincir[i].look_target = null
		Walker.go(_zincir[i], nk + Vector3(1.25, 0, 0.9 if i == 0 else -0.35), 1.5)
	await _wait(2.0)
	for p in _zincir:
		p.look_target = city.niko
	await _wait(0.8)
	_zincir[0].emote("eat")
	_zincir[1].emote("nod")
	await _wait(2.6)
	for i in 2:
		_zincir[i].look_target = null
		_yuru_git(_zincir[i], [Vector3(20.2 + 0.9 * i, 0, 1.5), Vector3(19.4 + 0.9 * i, 0, 13.0), Vector3(19.0 + 0.9 * i, 0, 34.0)])


## Noktalardan geçip gözden uzaklaşır; oyuncu bakmazken ya da çok uzaktayken sahneden çekilir
func _yuru_git(p: Person, noktalar: Array) -> void:
	for q: Vector3 in noktalar:
		await _varsin(Walker.go(p, city.sur_global(q), 1.45), 40.0)
		if not is_instance_valid(p):
			return
	while is_inside_tree() and is_instance_valid(p) and player.camera != null \
			and player.camera.is_position_in_frustum(p.global_position + Vector3(0, 1.2, 0)) and p.global_position.distance_to(player.global_position) < 45.0:
		await get_tree().process_frame
	if is_instance_valid(p):
		p.visible = false


func _update_objective() -> void:
	var lines := PackedStringArray([tr("UI_OBJ10H_NIGHT")])
	# Eşyası çantada olmayan iş yapılamaz: listede "✗", işareti yok (olmayan bantla gediğe yollanıyordu)
	var cant := {"gedik": not GameState.has_item("tape"), "niko": not GameState.has_item("chickpeas")}
	# Her iş tek yerde: yapılacak olan aşağıdaki renkli satırda, biten ve yapılamayan burada kısa adıyla yan yana
	# (aynı liste iki kez, sekiz satır yazıyordu)
	var kisa := PackedStringArray()
	for id in ["gedik", "giustiniani", "niko"]:
		if _done.has(id) or cant.get(id, false):
			var ad := tr("UI_OBJ10H_" + id.to_upper()).split(":")[0]
			for r: String in ["📦 ", "🔋 ", "🥜 "]:
				ad = ad.trim_prefix(r)
			kisa.append(("✓ " if _done.has(id) else "✗ ") + (tr("SPK_NIKO") if id == "niko" else ad))
	var cik := tr("UI_OBJ10H_EXIT").get_slice(":", 1).strip_edges()
	if kisa.size() == 3:      # yapılacak iş kalmadı: tek hedef kapı
		hud.set_objective(cik.left(1).to_upper() + cik.substr(1), hud.spot("exit"), 0.9)
		return
	if not kisa.is_empty():
		lines.append("   ".join(kisa))
	elif _devriye != null:      # ilk iş bitene dek (sonra öğrenildi)
		lines.append(tr("UI_OBJ10H_DEVRIYE"))
	# Kapı (çıkış) altın; yapılmamış işlerin hepsi kendi renginde, adlarıyla (eskiden yalnız en yakını gösteriliyordu)
	var names := {}
	for id in ["gedik", "giustiniani", "niko"]:
		names[id] = tr("UI_OBJ10H_" + id.to_upper()).split(":")[0].trim_prefix("📦 ").trim_prefix("🔋 ").trim_prefix("🥜 ")
	var tasks := hud.spots(["gedik", "giustiniani", "niko"], func(id): return _done.has(id) or cant.get(str(id), false) or (id == "niko" and _niko_yolda), names, 0.9)
	hud.set_objective("\n".join(lines), hud.spot("exit"), 0.9, tasks, cik)


func _gedik() -> void:
	if _done.has("gedik"):
		await _t("D10H_T_K_DONE")
		return
	player.face(BREACH + Vector3(0, 1.3, 0))
	await _t("D10H_T_K_1")
	if not GameState.has_item("tape"):
		await hud.say_gone("tape")
		await _t("D10H_T_K_NOTAPE")
		return
	var c := await hud.choose(["UI_CH10H_K_TAPE", "UI_CH10H_K_LEAVE"], 0.0, 0)
	if c != 0:
		return
	if GameState.autotest or _kat.is_empty():
		player.show_prop("plank", 1.4)            # kalas da elde, gedikteki kazıklara dayanır
		player.hand_gesture("reach")
		_stockade.visible = true
	else:
		# Her tokmakta bir kat kalas çakılır, en son bant çekilir: barikat gözün önünde yükselir (kararmadan sonra hazır çıkıyordu)
		for n in _kat:
			n.visible = false
		_stockade.visible = true
		for i in 3:
			player.show_prop("plank", 120.0)     # kalas elde bekler (çakarken elde koli bandı duruyordu)
			await _wait(0.5)
			await _elle("UI_PROMPT10H_CAK")      # her kalası oyuncu çakar (kendiliğinden yükseliyordu)
			player.drop_prop()
			_kat[i].visible = true               # kalas gediğe dayanır, sonra tokmak iner
			await Stage.hammer_swings(player, 2, func(_n: int) -> void:
				Audio.sfx("tokmak", -11.5, lerpf(1.0, 0.62 + 0.05 * i, 0.35))
				Vfx.dust(self, BREACH + Vector3(-0.8, 0.6 + 0.8 * i, 0.0), 0.35))
		player.show_prop("tape", 120.0)          # bant elde, kalaslara çekilir
		await _wait(0.4)
		await _elle("UI_PROMPT10H_BANT")
		player.drop_prop()
		player.hand_gesture("reach")
		await _wait(0.7)
		_kat[3].visible = true
	Audio.sfx("bant", 1.5)
	_done["gedik"] = true
	GameState.flags["breach_taped"] = true
	GameState.spend("tape", "barricade_10h")
	await _t("D10H_T_K_2")
	# "(Surun üstünden)": Niko bu sözü sur yolundan söyler; oyuncu gediğe dönükken çıkar, söz bitince yine nöbet yerine iner
	var yerde := city.niko.global_transform
	if city.sur_yeni and not GameState.autotest:
		# Yolun şehir yanındaki kenarında, elinde meşale: on iki metre yukarıdaki oğlan surun dibinden hiç görünmüyordu.
		# Oyuncu sese doğru birkaç adım geri çekilip yukarı bakar
		city.niko.global_position = city.sur_global(Vector3(32.78, preload("res://scripts/world/ist/sur_set_hub.gd").ic_yol_y(), BREACH.z + 1.6))
		city.niko.look_target = player
		city.niko.equip("torch")
		await Stage.walk_player(player, city.sur_global(BREACH + Vector3(-8.4, 0, 0.6)), 0.3, city.niko.global_position + Vector3(0, 1.0, 0), 3.5)
		player.face(city.niko.global_position + Vector3(0, 1.0, 0))
	_niko_yolda = city.niko.global_transform != yerde
	await _say("SPK_NIKO", "D10H_N_K" if GameState.flags.get("cannon_taped", false) else "D10H_N_K_ALT")
	GameState.meet("niko")
	_niko_gordu = true
	_niko_iner(yerde)


## Bir basışlık el işi: istem görünür, oyuncu E'ye basınca sürer
func _elle(istem: String) -> void:
	hud.set_prompt(tr(istem))
	hud.konusurken_is = true      # söz sürerken de E el işinindir
	while is_inside_tree() and not Input.is_action_just_pressed("interact"):
		await get_tree().process_frame
	hud.konusurken_is = false
	hud.set_prompt("")


var _niko_yolda := false      # surdan inip yerine dönene dek işareti gizli (surun tepesini gösteriyordu)
var _niko_gordu := false      # bu gece gedikte konuşuldu: "Gece gece surda ne arıyorsun?" bir daha sorulmaz


## Sözü bitince Niko korkuluktan çekilir; surdan iner, oyuncunun bakmadığı bir yandan yürüyerek nöbet yerine döner
## (göz önünde kayboluyor, sonra 12 m arkada yoktan beliriyordu)
func _niko_iner(yerde: Transform3D) -> void:
	if not _niko_yolda:
		return
	var n := city.niko
	n.look_target = null
	await _varsin(Walker.go(n, n.global_position + Vector3(2.4, 0, 0.6), 1.4), 3.0)
	n.visible = false
	n.unequip("Torch")
	n.remove_meta("armed")
	await _wait(2.5)
	var t := 0.0
	while is_inside_tree():
		for q: Vector3 in [Vector3(31.0, 0, -0.6), Vector3(20.4, 0, -24.0), Vector3(20.0, 0, 5.0)]:
			var g := city.sur_global(q)
			if g.distance_to(player.global_position) > 7.0 and not player.camera.is_position_in_frustum(g + Vector3(0, 1.2, 0)):
				n.global_position = g
				n.visible = true
				await _varsin(Walker.go(n, yerde.origin, 1.9), 25.0)
				n.global_transform = yerde
				_niko_yolda = false
				if phase == "free":
					_update_objective()
				_on_focus(player.focus_id)
				return
		t += get_process_delta_time()
		await get_tree().process_frame


func _giust() -> void:
	if _done.has("giustiniani"):
		# "Omzum sıcak" yalnız ısıtıcıyı alana; uyarılan yalnız başıyla selam verir
		if GameState.flags.get("giust_armored", false):
			await _say("SPK_GIUST", "D10H_G_DONE")
		else:
			city.giustiniani.emote("nod")
			await _wait(0.8)
		return
	player.face(city.giustiniani.global_position + Vector3(0, 1.5, 0))
	# "Yine sen": Giustiniani'yle yalnız Bizans yolunda (Bölüm 6b) tanışılmıştı
	var met_g: bool = str(GameState.chapter_outcomes.get(6, "")).begins_with("6b")
	await _say("SPK_GIUST", "D10H_G_1" if met_g else "D10H_G_1_NEW")
	GameState.meet("giustiniani")
	var keys := ["UI_CH10H_G_WARN", "UI_CH10H_G_NOTHING"]
	if GameState.has_item("powerbank"):
		keys.push_front("UI_CH10H_G_POWERBANK")
	var c := await hud.choose(keys, 0.0, 0)
	var picked: String = keys[maxi(c, 0)]
	match picked:
		"UI_CH10H_G_POWERBANK":
			await hud.say_ile("SPK_TOLGA", "D10H_T_G_PB",
				func() -> void: await Handover.pass_to(self, player, city.giustiniani, Handover.item_model("powerbank")))
			await _say("SPK_GIUST", "D10H_G_PB")
			Handover.release(city.giustiniani)
			# "Kutuyu omzuna yerleştirir": zırhın altında, omuzda kalır (yok oluyordu)
			Props.box(city.giustiniani, Vector3(0.12, 0.04, 0.07), Vector3(-0.2, 1.43, 0.04), Color("2b2f3a"))
			_done["giustiniani"] = true
			GameState.flags["giust_armored"] = true
			GameState.give("powerbank", "giustiniani", "giust_heater_10h")
		"UI_CH10H_G_WARN":
			await _t("D10H_T_G_WARN")
			await _say("SPK_GIUST", "D10H_G_WARN")
			_done["giustiniani"] = true
			GameState.flags["giust_warned"] = true
		_:
			await _say("SPK_GIUST", "D10H_G_NOTHING")


func _niko() -> void:
	if _done.has("niko"):
		await _say("SPK_NIKO", "D10H_N_DONE")
		return
	player.face(city.niko.global_position + Vector3(0, 1.5, 0))
	# "O çıtır şeylerden": Niko leblebiyi yalnız daha önce tattıysa bilir (Bölüm 4 surda ya da 6b'de: niko_friend);
	# bu gece gedikte karşılaşmış olmaları yetmez
	var knew: bool = GameState.flags.get("niko_friend", false)
	if not _niko_gordu or GameState.autotest:
		await _say("SPK_NIKO", "D10H_N_1")
	GameState.meet("niko")
	if not GameState.has_item("chickpeas"):
		await _say("SPK_NIKO", "D10H_N_NOPEAS" if knew else "D10H_N_NOPEAS_NEW")
		await hud.say_gone("chickpeas")
		return
	var c := await hud.choose(["UI_CH10H_N_PEAS", "UI_CH10H_N_LEAVE"], 0.0, 0)
	if c != 0:
		return
	await hud.say_ile("SPK_TOLGA", "D10H_T_N_PEAS",
		func() -> void: await Handover.pass_to(self, player, city.niko, Handover.item_model("chickpeas")))
	await _say("SPK_NIKO", "D10H_N_PEAS")
	Handover.release(city.niko)
	city.niko.emote("eat")
	_zincir_yola()
	_done["niko"] = true
	GameState.flags["chain_watch"] = true
	GameState.spend("chickpeas", "chain_leb_10h")


func _auto_night() -> void:
	var tasks: Array = ["gedik", "giustiniani", "niko"] if GameState.autotest_variant == "save" else ["gedik"]
	for id in tasks:
		await _task(id)
	await _task("exit")


func _task(id: String) -> void:
	if _busy or phase != "free":
		return
	_busy = true
	player.frozen = true
	hud.set_prompt("")
	if _devriye != null:
		_devriye.mesgul = true
	match id:
		"gedik":
			await _gedik()
		"giustiniani":
			await _giust()
		"niko":
			await _niko()
		"exit":
			# "Beyaz bayrakla kapıdan çık": bayrak elde (yalnız karartma vardı)
			if not Handover.instant():
				var flag := Node3D.new()
				Props.cyl(flag, 0.012, 0.9, Vector3(0, 0.3, 0), Color("6a5030"), Vector3.ZERO, 6)
				Props.box(flag, Vector3(0.32, 0.22, 0.004), Vector3(0.17, 0.62, 0), Color("f4f1ea"))
				EsyaModel.k38_el(flag, "beyaz_bayrak")
				Props.strip_outlines(flag)
				# Sağ yumruk gönderi sarar (SagTut): direk bileğin arkasından geçiyor, el boşta açık duruyordu
				flag.set_meta("tutus_sap", [Vector3(0, 0.09, 0), Vector3.UP])
				flag.set_meta("tut_kip", "sap")
				player.hold_model(flag)
				flag.position = Vector3(0.13, -0.34, -0.47)
				flag.rotation = Vector3(0.12, 0.2, -0.13)
				Audio.sfx("bez", -2.0, 0.96)
			# Nihat'la henüz tanışmadı (yüz yüze ilk karşılaşma Bölüm 11'de): adını bilmez
			await _t("D10H_T_EXIT_2B" if _done.size() == 2 else "D10H_T_EXIT_%d" % mini(_done.size(), 3))
			await _kapi_arala()
			phase = "leaving"
	if phase == "free":
		_update_objective()
	player.frozen = phase != "free"
	_busy = false
	if _devriye != null:
		_devriye.mesgul = false


# ---------------------------------------------------------------- dönüş

## Hikmet telsizi: 8.4'te Hikmet zaten 1453'te Tolga'yla (telsizden konuşmaz). Bağ sıfırsa yalnız "telsiz sessiz".
func _radio_ok() -> bool:
	# 8.4'te Hikmet 1453'te, Urban'ın atölyesinde: telsizden konuşur (_H1453 replikleri; Bölüm 9 "çok yakından")
	if GameState.telsiz_bag <= 0:
		if str(GameState.chapter_outcomes.get(8, "")) == "8.4":
			return false        # Hikmet ordugâhta, Tolga'nın yanında: "ses yok" denmez, telsiz sahnesi atlanır
		await _t("D9_T_RADIO_DEAD")
		return false
	return true


## Bölümün son işi oyuncunundur: telsiz sözü sürerken gece aralanan kapıdan, gündüz heyetle saraydan yürüyerek çıkar
## (amaçsız dikilirken ekran kararıyor, kimse şehirden ayrılmıyordu)
func _leave() -> void:
	# Telsiz sözü kararmış ekranda değil, surların içinde ("Surların içinden mi konuşuyorsun?"), oyuncu serbestken
	var soz := await _telsiz_sozu()
	player.frozen = GameState.autotest
	if GameState.autotest:
		if not soz.is_empty():
			await hud.soz_akisi(soz)
		return
	if not soz.is_empty():
		hud.soz_akisi(soz)
	if _helping:
		if _kanat() != null:
			await _yurunsun(tr("UI_OBJ10H_DISARI"), city.sur_global(ByzCity.SurHub.kapi()["dis_esik"]), 3.0)
	elif BizansIc.salon_var() and city.saray_kok != null:
		var yol: Array = [Vector3(-8.6, 0, -16.9), Vector3(-5.0, 0, -17.9), Vector3(-3.3, 0, -16.4), Vector3(-3.1, 0, -13.0), Vector3(-0.6, 0, -11.0),
			Vector3(-0.4, 0, -1.0)]
		_elci_bayrak(true)
		for i in 2:
			var p: Person = [lutfi, envoy][i]
			p.look_target = null
			p.talking = false
			Yoldas.onden(p, player, yol.map(func(q: Vector3) -> Vector3: return city.ic_global(q + Vector3(0.45 - 0.9 * i, 0, 0.35 - 0.7 * i))),
				{"hiz": 2.1, "hizli": 3.7})
		await _yurunsun(tr("UI_OBJ10H_DONUS"), city.ic_global(Vector3(-0.4, 0, -2.5)), 3.5)
	await hud.soz_bitsin()
	player.frozen = true


## Oyuncu yere varana ve söz bitene dek (kararma sözün üstüne binmez)
func _yurunsun(yazi: String, yer: Vector3, pay: float) -> void:
	hud.set_objective(yazi, yer + Vector3(0, 1.3, 0), 0.0)
	var vardi := false
	while is_inside_tree() and (not vardi or hud.chain_busy()):
		if not vardi and Vector2(player.global_position.x - yer.x, player.global_position.z - yer.z).length() < pay:
			vardi = true
			hud.set_objective("")
		await get_tree().process_frame
	hud.set_objective("")


func _telsiz_sozu() -> Array:
	if not await _radio_ok():
		return []
	var soz: Array = [["SPK_HIKMET", "D10H_H_RADIO"]]
	var d := int(GameState.flags.get("direnc", 0))
	if d > 0:
		# Gediği bantlamadıysa (bandı yok ya da yalnız Giustiniani/Niko'ya yardım etti) "bantladım" demez
		var sfx := "" if GameState.flags.get("breach_taped", false) else "_HELP"
		soz.append_array([["SPK_TOLGA", "D10H_T_RADIO_SAVE" + sfx], ["SPK_HIKMET", "D10H_H_RADIO_SAVE" + sfx]])
	elif _outcome == "10H.1":
		soz.append(["SPK_TOLGA", "D10H_T_RADIO_LETTER"])
	else:
		soz.append(["SPK_TOLGA", "D10H_T_RADIO_SHAME"])
	return soz


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	phase = "done"
	player.frozen = true
	hud.set_objective("")
	GameState.set_outcome(10, _outcome)
	await hud.fade_to(1.0, 0.8)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=10h -> 11 outcome=%s" % _outcome)
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file("res://scenes/chapter11.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter11.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW10H_TITLE")
	c.nodes = [
		{"id": "gate", "key": "FLOW10H_GATE", "pos": Vector2(0.12, 0.14)},
		{"id": "tr", "key": "FLOW10H_TRANSLATE", "pos": Vector2(0.36, 0.14)},
		{"id": "10H.2", "key": "FLOW_10H_2", "pos": Vector2(0.36, 0.36), "outcome": true},
		{"id": "10H.1", "key": "FLOW_10H_1", "pos": Vector2(0.62, 0.14), "outcome": true},
		{"id": "open", "key": "FLOW10H_OPEN", "pos": Vector2(0.88, 0.14)},
		{"id": "confess", "key": "FLOW10H_CONFESS", "pos": Vector2(0.62, 0.36)},
		{"id": "cant", "key": "FLOW10H_CANT_SAY", "pos": Vector2(0.88, 0.36)},
		{"id": "help", "key": "FLOW10H_HELP", "pos": Vector2(0.5, 0.56)},
		{"id": "gedik", "key": "FLOW10H_BREACH", "pos": Vector2(0.24, 0.74)},
		{"id": "giustiniani", "key": "FLOW10H_GIUST", "pos": Vector2(0.5, 0.74)},
		{"id": "niko", "key": "FLOW10H_CHAIN", "pos": Vector2(0.76, 0.74)},
	]
	c.edges = [["gate", "tr"], ["tr", "10H.1"], ["tr", "10H.2"], ["10H.1", "open"], ["10H.1", "confess"], ["confess", "cant"],
		["confess", "help"], ["help", "gedik"], ["help", "giustiniani"], ["help", "niko"]]
	for id in ["gate", "tr", _outcome]:
		c.taken[id] = true
	if GameState.flags.get("letter_opened", false) and _outcome == "10H.1":
		c.taken["open"] = true
	if GameState.flags.get("byz_honest", false):
		c.taken["confess"] = true
		c.taken["cant"] = true
	if _helping:
		c.taken["confess"] = true
		c.taken["help"] = true
	for id in _done:
		c.taken[id] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH10H_STATS") % [_truth, int(GameState.flags.get("direnc", 0)), GameState.paradox],
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW10H_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ etkileşim

func _on_focus(id: String) -> void:
	var p := ""
	if phase == "kaftan" and id == "kaftan":
		p = tr("UI_PROMPT10H_KAFTAN")
	if not _busy and phase == "free":
		match id:
			"gedik": p = tr("UI_PROMPT10H_BREACH")
			"giustiniani": p = tr("UI_PROMPT3_TALK") % tr("SPK_GIUST")
			"niko": p = tr("UI_PROMPT3_TALK") % tr("SPK_NIKO") if not _niko_yolda else ""
			"exit": p = tr("UI_PROMPT10H_EXIT")
	hud.set_prompt(p)


func _on_interact(id: String) -> void:
	if phase == "kaftan" and id == "kaftan":
		phase = "intro"
		return
	if _busy or phase != "free":
		return
	if id in ["gedik", "giustiniani", "niko", "exit"] and not (id == "niko" and _niko_yolda):
		await _task(id)
	_on_focus(player.focus_id)


# ================================================================ yardımcılar

func _npc(speaker: String) -> Person:
	match speaker:
		"SPK_EMPEROR": return city.emperor
		"SPK_LUTFI": return lutfi
		"SPK_THEODOROS": return theodoros
		"SPK_ENVOY": return envoy
		"SPK_NIKO": return city.niko
		"SPK_GIUST": return city.giustiniani
		"SPK_CITY_GUARD": return _devriye.kisi[0] if _devriye != null else null
	return null


func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


func _say(speaker: String, key: String) -> void:
	var who := _npc(speaker)
	if who:
		who.talking = true
	await hud.say(speaker, key)
	if who and is_instance_valid(who):
		who.talking = false


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "10H.1", "shame": "10H.2", "save": "10H.1", "save1": "10H.1", "honest": "10H.1",
		"open": "10H.1", "next": "10H.1", "pass": "10H.1"}[v]
	var direnc := int(GameState.flags.get("direnc", 0))
	var ok: bool = _outcome == expected and GameState.chapter_outcomes.get(10, "") == _outcome
	match v:
		"save": ok = ok and direnc == 3
		"save1": ok = ok and direnc == 1
		"honest": ok = ok and GameState.flags.get("byz_honest", false) and direnc == 0
		"open": ok = ok and GameState.flags.get("letter_opened", false)
		"": ok = ok and direnc == 0 and _truth >= 1
		"pass": ok = ok and _truth == 1          # hiçbir düzeltme yok; tek doğruluk Theodoros'un kefaleti
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (direnç %d)" % [expected, _outcome, direnc])
	print("AUTOTEST %s chapter=10h variant=%s outcome=%s truth=%d direnc=%d paradox=%d" % [
		"PASS" if ok else "FAIL", v, _outcome, _truth, direnc, GameState.paradox])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot(file_name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(file_name))
	print("shot: ", file_name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	await get_tree().create_timer(0.8, false).timeout
	_place_audience()
	await city.alan_gecis(player.global_position)
	player.face(city.emperor.global_position + Vector3(0, 1.4, 0))
	lutfi.talking = true
	hud.bark("SPK_LUTFI", "D10H_L_OFFER", 30.0)
	await get_tree().create_timer(0.3, false).timeout
	await _shot("c10h_01_huzur.png")
	lutfi.talking = false
	player.global_position = BREACH + Vector3(-4.0, 0.05, 2.2)
	player.face(BREACH + Vector3(0, 1.3, 0))
	await city.alan_gecis(player.global_position)
	hud.bark("SPK_TOLGA", "D10H_T_K_1", 30.0)
	await get_tree().create_timer(0.3, false).timeout
	await _shot("c10h_02_gedik.png")
	get_tree().quit()
