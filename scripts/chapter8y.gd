extends Node3D
## Ara Bölüm — Beyaz Havlu (Tolga · 25 Nisan 1453, şafak). Bölüm 8 ile 9 arasında, yalnız Bizans yolunda (Bölüm 6
## sonucu 6b.*): surların içinden çıkış ve iki ordunun arasındaki yürüyüş. Ekranda numarasız "ARA BÖLÜM".
## Tasarım: kara surlarının dünya x 37'deki kapısı (World1453.LAND_GATES), tek haritada; bölgenin yerel x 0'ı kapının
## ortası, +z ova ve ordugâh, −z şehir. Koridor keep dikdörtgenleriyle boş ve düz tutulur; siperdeki geçidi
## SiegeField._gap koridorun genişliğinde kendisi açar.
##   1 Şehir içi, iç sur kapısının önü: Niko havluyu sırığa bağlı uzatır (6b.1/6b.2: mühürlü mektup cepte; açıldıysa
##     Niko mührün yamukluğunu görür). 6b.3: Niko Tolga'yı zindandan getirmiştir, mektup yok ("en azından şunu salla").
##   2 Peribolos boyunca dış sur kapısı: nöbetçi havluya kapı açmaz, Niko "imparatorluk havlusu" der; sürgü kalkar,
##     kanatlar açılır. Niko kuralları söyler (dümdüz yürü, indirme, koşma).
##   3 Hendek köprüsü: surdaki gözcü laf atar.
##   4 Ölü bölge: havlu yukarıda yürü. Havlu inikken (E), koşarken ya da koridorun kenarına sapınca ayağının dibine
##     uyarı oku saplanır (önce surdan, sonra siperden), o taraf bağırır. Kimse vurulmaz, ceza yok, süre yok.
##     Rüzgâr sırığı yana yatırır, A / D ile doğrultulur; yatık kalan havlu inmiş sayılır. İkinci uyarıdan sonraki ok
##     havluyu deler (delik bölüm sonuna dek durur). Oklar surdaki ve siperdeki okçuların yayından çıkar.
##     Hikmet'in telsizi bir kez (bağ varsa, 8.4 değilse; telsiz göstergesi değişmez).
##   5 Osmanlı siperi: Hasan ile Hüseyin. Mühür / çantadan bir şey (REACT_GUARDS_*) / doğruyu söyle; hepsi geçirir.
##   6 Hatların içi (batarya, kazıcılar, kazan, çadırlar): Hasan pazarın girişine götürür. Sonra Bölüm 9.
##   8Y.1 havlu hiç inmedi · 8Y.2 uyarı okları · 8Y.3 sınır dışı edilerek çıktı (6b.3)
## Kayıtta sahte bölüm numarası NO (GameState.play_order: 8.5). Bayraklar: ch8y_done, ch8y_warnings, ch8y_id.
##   --autotest[=warn|dep|opened|honest|hikmet|next]   (varsayılan: 8Y.1, mühür)

const Towel := preload("res://scripts/chapter8y_towel.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const SIPER8 := preload("res://scripts/level/siper.gd")
const Kapanis := preload("res://scripts/level/kapi_kapanis.gd")
const MizrakDik := preload("res://scripts/npc/mizrak_dik.gd")
const NO := 80
const REGION := "gate8y"
const GATE_X := 37.0
## Oynanış alanı (bölge yereli): şehir içi, peribolos, dış sur kapısının üstü (oradaki sur figürleri yerine bölümün
## kendi gözcüleri), ölü bölge, siperdeki geçit, hatların içi. İç sur hattını (z −2,3) kesmez: kapıyı dünya kurar.
const KEEP := [Rect2(-12.0, -45.0, 24.0, 40.2), Rect2(-8.0, 0.0, 16.0, 12.5), Rect2(-12.0, 13.4, 24.0, 3.2),
	Rect2(-14.0, 36.0, 28.0, 64.0), Rect2(-5.0, 100.0, 10.0, 26.0), Rect2(-14.0, 126.0, 28.0, 26.0)]
const START := Vector3(0.0, 0.0, -10.0)
const NIKO_AT := Vector3(1.3, 0.0, -8.6)
## TAŞIMA-10: kapı bölgesinin bağları değişken (eski değerleri aşağıda); yeni surda (`_yeni_yerler`) Romanos kesiminden:
## iç sur z −2,5…2,5, koridor (peribolos, 5 m en) 2,5…17,5, dış kapı kanadı z 18,09, rampa 20,1…29,2 (3,4 m iniş),
## köprü 30,1…50,1 (y −3,41), ova z > 50,1 (y ≈ −3,45). Ölü bölge ve hatlar (z ≥ 54) aynı yerde: yürüyüş z −10 → 137,5 aynı.
var NIKO_GATE := Vector3(2.2, 0.0, 9.8)
var GUARD_AT := Vector3(-2.6, 0.0, 9.6)
var BAR_AT := Vector3(0.0, 1.55, 13.62)
## Sürgü kaldırılınca sol kulenin peribolosa bakan yüzüne dikine yaslanır (alt ucu yerde, üstü taşa değer)
var BAR_DOWN := Vector3(-4.6, 2.72, 12.45)
var HINGE_X := 3.45
var GATE_Z := 13.85
const LEAF_R := 2.2          # nöbetçinin kanadı çektiği tutamak, menteşeden uzaklık (m)
var GATE_TRIGGER_Z := 8.4
var BRIDGE_Z := 21.0
var FIELD_Z := 37.0
const SurHub := preload("res://scripts/world/ist/sur_set_hub.gd")
## TAŞIMA-10: yeni sur (SurHub.yeni8y ve v2 bağlaması açık); eski: `--eskisur=8y`
var sur_yeni := false
var sur_hub: Dictionary = {}
## Sürgünün boyu (kapının enine göre), nöbetçinin sürgüye yürüdüğü ve bıraktığı yer, gözcünün yeri
var BAR_L := 5.6
var GUARD_BAR := Vector3(-0.9, 0, 12.6)
var GUARD_DROP := Vector3(-3.95, 0, 11.95)
var LOOKOUT_AT := Vector3(0.4, 9.3, 15.0)
## Ova (köprünün ötesi) zemin yüksekliği (v2 arazisinin koridordaki ortancası) ve rampa
var _ova_y := -0.03
const TRENCH_Z := 103.5
const HASAN_AT := Vector3(-1.3, 0.0, 109.0)
const HUSEYIN_AT := Vector3(1.3, 0.0, 109.0)
const HIZ_HAVLU := 0.66      # sırık iki elde, havlu başın üstünde: ağır, temkinli adım (Player.speed_mult)
const HIZ_OMUZ := 0.9        # sırık omuzda
const HASAN_ONDE := 2.4      # pazara götüren Hasan'ın adımı (m/sn): peşindeki Tolga'nın biraz önünde
const MARKET_AT := Vector3(-2.7, 0.0, 129.6)      # Hasan'ın durup pazarı gösterdiği yer (çadırların hizası)
## Ordugâh bölgesinin (CampDay) yerel z 0'ı bu bölümde: BYZ_SPAWN (yerel z 22) = END_AT
const CAMP_Z0 := 162.0
const END_AT := Vector3(0.0, 0.0, 140.0)
const END_Z := 137.5
const BATTERY := Vector3(10.5, 0.0, 99.0)
const LADDER_AT := Vector3(-5.2, 0.0, 61.0)
const LANE_HALF := 13.8
## Ölü bölgedeki terk edilmiş siper sıraları: [z, x başı, x sonu]; açıklıklar sırayla solda, sağda, solda
const BARRIERS := [[54.0, -6.0, 15.0], [72.0, -15.0, 6.0], [90.0, -6.0, 15.0]]
## Zikzak yol (bot ve ayak izi): açıklıklardan geçer
const PATH := [Vector3(-11.5, 0, 54.0), Vector3(11.5, 0, 72.0), Vector3(-11.5, 0, 90.0), Vector3(0.0, 0, 103.0)]
## Siperden "Dur!": üçüncü açıklıktan çıkınca (siper ve iki nöbetçi önünde, perde arada değil) Tolga havluyu sallar
const HALT_Z := 91.6
## Osmanlı siperi: geçidin iki yanında toprak set; orta çizginin z'si x'e göre (_set_z)
const SET_BOSLUK := 3.1
const WARN_GAP := 5.0
const DOWN_GRACE := 1.2
## Sırık kameranın yerelinde: yukarıda (havlu sağ üstte dalgalanır) ve aşağıda (öne yatık, havlu sarkık)
const POLE_UP_POS := Vector3(0.06, -0.3, -0.52)
const POLE_UP_ROT := Vector3(-38, 4, -11)
const POLE_DOWN_POS := Vector3(0.14, -0.38, -0.44)
const POLE_DOWN_ROT := Vector3(-76, 10, -30)
const POLE_REST_POS := Vector3(0.3, -0.36, -0.42)
const POLE_REST_ROT := Vector3(-15, 0, -52)
const SPEAKERS := ["SPK_NIKO", "SPK_CITY_GUARD", "SPK_LOOKOUT", "SPK_HASAN", "SPK_HUSEYIN"]
## Uyarı sözleri: [konuşan, anahtar] (surdan ya da siperden; koşunca ayrı söz). Tolga'nın cevabı sırayla.
const WARN_WALL := [["SPK_LOOKOUT", "D8Y_WALL_WARN_1"], ["SPK_LOOKOUT", "D8Y_WALL_WARN_2"]]
const WARN_TRENCH := [["SPK_HASAN", "D8Y_HASAN_WARN_1"], ["SPK_HUSEYIN", "D8Y_HUSEYIN_WARN_2"]]
const WARN_TOLGA := ["D8Y_T_WARN_1", "D8Y_T_WARN_2", "D8Y_T_WARN_3"]
const WARN_TOLGA_KENAR := ["D8Y_T_WARN_2", "D8Y_T_WARN_3"]      # kenara çıkarken havlu zaten yukarıda: "Yukarıda!" uymaz
const RADIO := [["SPK_HIKMET", "D8Y_H_RADIO_1"], ["SPK_TOLGA", "D8Y_T_RADIO_1"], ["SPK_HIKMET", "D8Y_H_RADIO_2"]]
## Çantadan gösterilecek eşya: bu sırayla ilk bulunan (Hasan ile Hüseyin'in tepkisi REACT_GUARDS_<EŞYA>; eşya verilmez)
const SHOW_ORDER := ["chickpeas", "cologne", "thermos", "phone", "cube", "book", "powerbank", "lighter", "tape", "selfie"]

var world: SiegeField
var player: Player
var hud: Hud
var phase := "intro"          # intro, peri, gate, out, field, trench, lines, done
var _outcome := ""
var _busy := false
var _deported := false
var _letter := false
var _id := ""
var _warnings := 0
var _lowered := 0
var _towel_up := true
var _auto_down := false
var _auto_t := 0.0
var _run_t := 0.0
var _down_t := 0.0
var _warn_cd := 0.0
var _bot_running := false
var _kosuyor := false
var _kalkti_t := 0.0          # kol kendiliğinden kalkınca kısa süre: istemi görüp geç basılan E havluyu geri indirmez
var _dur_bekler := false      # "Dur orada!" süren sözün bitmesini bekliyor: oyuncu serbest yürür, uyarılar işler
var _t_start := Time.get_ticks_msec()
var _radio_done := false
var _prompt := ""
var _fired := {}
var _pole: Node3D
var _pole_tw: Tween
var _sun: DirectionalLight3D
var niko: Person
var guard: Soldier
var lookout: Soldier
var hasan: Soldier
var huseyin: Soldier
var goat: Goat
var _leaf_l: Node3D
var _leaf_r: Node3D
var _bar: Node3D
const TUTAMAK_Y := 1.22
static var SURGU_TASI := not OS.has_environment("GDERI_SURGUTASI0")      # 1: eski taşıma
var _tutamak_z := 0.0             # tutamağın kanat yerelindeki yeri (0: model yok)
var _seat: Node3D
var _archers: Array[Soldier] = []
## Sinerji (4b'den beri Tolga'nın peşindeki tavuk; bayrak "sinerji"): kapıdan pazara kadar yanında yürür
var sinerji: Chicken
## Sinerji'nin izlediği nokta: Chicken.follow hedefin arkasına geçer; birinci şahısta arkadaki tavuk hiç görünmüyordu.
## Yürürken oyuncunun sağ önünde (bakışın sağ altında görünür), sahnelerde yanında durur.
var _lead: Node3D


func _ready() -> void:
	GameState.snapshot(NO)
	_apply_autotest_setup()
	var ch6: String = str(GameState.chapter_outcomes.get(6, ""))
	if not ch6.begins_with("6b"):
		# Doğrudan açılış (--chapter=8y, Yaratıcı Menüsü): ara bölüm yalnız Bizans yolunda oynanır. Yalnız bu bölümün
		# kendi değişkeninde 6b.1 sayılır; GameState'e (kayda, sonraki bölümün başlangıcına) yazılmaz
		ch6 = "6b.1"
	_deported = ch6 == "6b.3"
	_letter = not _deported
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(GameState.telsiz_bag)
	hud.bag_locked = true
	hud.update_bag(GameState.bag)
	player.show_remote(true)
	_build_sky()
	# Bölge: dünyanın kara surlarındaki kapı (yerel x 0 = dünya x GATE_X); dünya tek haritadan kurulur
	World1453.REGIONS[REGION] = Transform3D(Basis.IDENTITY, Vector3(GATE_X, 0.0, 0.0))
	sur_yeni = SurHub.yeni8y() and IstBaglama.etkin()
	world = World1453.build(self, REGION, KEEP, false)
	preload("res://scripts/level/ist_yer.gd").hazirla(Rect2(-20.0, -50.0, 40.0, 240.0))
	if sur_yeni:
		_yeni_yerler()
	_build_ground()
	_build_bounds()
	_build_gate()
	_build_people()
	_build_field()
	_build_siper()
	_build_lines()
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.autotest and GameState.autotest_variant == "yuru":
		_tasima10_yuru()
		return
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


## TAŞIMA-10 =yuru: gerçek Player botu bütün koridoru yürür (iç kapı → koridor → dış kapı → rampa → köprü → ölü bölge
## zikzağı → siper → hatlar). Dış kapının kanatları açık, sürgü kenarda (nöbetçinin işi sahnede). ≈ 148 m. Eski ve yeni aynı.
func _tasima10_yuru() -> void:
	var BOT := load("res://tests/_ist/tasima9_bot.gd")
	_set_leaves(95.0)
	_bar.position = BAR_DOWN
	_bar.rotation_degrees = Vector3(10, 0, 90)
	guard.position = GUARD_AT + Vector3(-0.2, 0, -2.0)
	var g := func(x: float, z: float) -> float: return _gy(x, z)
	var bacak: Array = [
		["ic_kapi", Vector3(0.0, 0.0, 2.0), g.call(0.0, 2.0)],
		["koridor", Vector3(0.0, 0.0, GATE_Z - 1.0), g.call(0.0, GATE_Z - 1.0)],
		["dis_kapi", Vector3(0.0, 0.0, GATE_Z + 2.5), NAN],
		["kopru", Vector3(0.0, 0.0, BRIDGE_Z + 2.0), NAN],
		["ova", Vector3(-2.0, 0.0, FIELD_Z + 0.7), NAN],
	]
	for p: Vector3 in PATH:
		bacak.append(["zikzak_%.0f" % p.z, p, NAN])
	bacak.append(["siper", Vector3(0.0, 0.0, TRENCH_Z + 2.0), NAN])
	bacak.append(["hatlar", Vector3(0.6, 0.0, END_Z + 1.0), NAN])
	await BOT.yuru(self, player, hud, START + Vector3(0, 0.05, 0), bacak, "yeni" if sur_yeni else "eski")


func _apply_autotest_setup() -> void:
	if not GameState.autotest:
		return
	match GameState.autotest_variant:
		"warn":
			GameState.chapter_outcomes[6] = "6b.2"
		"dep":
			GameState.chapter_outcomes[6] = "6b.3"
		"opened":
			GameState.chapter_outcomes[6] = "6b.1"
			GameState.flags["letter_opened"] = true
		"hikmet":
			GameState.chapter_outcomes[6] = "6b.1"
			GameState.chapter_outcomes[8] = "8.4"
		"sinerji":
			GameState.chapter_outcomes[6] = "6b.1"
			GameState.flags["sinerji"] = true
		_:
			GameState.chapter_outcomes[6] = "6b.1"


func _d(sec: float) -> float:
	return 0.05 if Stage.fast() else sec


func _wait(sec: float) -> void:
	await get_tree().create_timer(_d(sec), false).timeout


## Görünen zeminin yüksekliği (bölge yereli): hendek geçidi 0, ova dünyanın görünen yüzeyi, gerisi döşeme (−0,03).
## Hiçbir yerde döşemenin (görünmez katı zemin) altına inmez: kişiler ona gömülmesin.
func _gy(x: float, z: float) -> float:
	if sur_yeni:
		return _gy_yeni(x, z)
	if z > 19.6 and z < 36.4 and absf(x) < 3.5:
		return 0.0
	if z >= 36.0:
		return maxf(SiegeField.surf(x + GATE_X, z), -0.03)
	return -0.03


## Zeminden h yüksekte bir bakış/hedef noktası (ova yeni surda y −3,2: sabit y 1,6 gökyüzünü gösteriyordu)
func _yer(x: float, z: float, h := 1.6) -> Vector3:
	return Vector3(x, _gy(x, z) + h, z)


# ================================================================ TAŞIMA-10: yeni sur

## Kapı bölgesi yeni surun Romanos kesiminde (v2'de gerçek yeri; SurHub.gate8y_v2). Kesim bölgenin çerçevesine kurulur
## (SurHub.M8: dönüşsüz, peribolos toprağı y 0); kapı kanatları ve köprü oynanış parçası (KapiKanat, KapiKopru "saglam").
func _yeni_yerler() -> void:
	var a: RefCounted = SurHub.arayuz()
	var d: Dictionary = a.d
	sur_hub = SurHub.kur(self, {"cerceve": SurHub.M8(), "kapi_acik": true, "kapi_kopru": "saglam", "sehir_alt": true})
	var kn = (sur_hub["parca"] as Dictionary).get("kapi_kanat")
	var gw := float(a.kesim["kapi"]["gw"])
	HINGE_X = gw * 0.5
	GATE_Z = float(d["zo0"]) + 0.45 + 0.14              # dış kapının menteşe çizgisi (KapiKanat: zk + 0,14)
	if kn != null:
		var km: Array = kn.get("kanatlar")
		# dış kapının kanatları (2: sol, 3: sağ) bölümün kanatları olur: kapalı başlar, nöbetçi açar (bölümün açısıyla)
		for i in [2, 3]:
			(km[i] as Node3D).rotation.y = 0.0
		_leaf_l = km[2]
		_leaf_r = km[3]
	var dz := GATE_Z - 13.85
	BAR_AT = Vector3(0.0, 1.55, GATE_Z - 0.28 - 0.23)
	BAR_L = gw - 0.4
	# G38: dikine yaslanan sürgünün ortası boyundan (5,6 m'lik eski sürgünün 2,72'siydi: kısalan sürgü yarım metre havadaydı)
	BAR_DOWN = Vector3(-gw * 0.5 + 0.22, BAR_L * 0.4924 - 0.04, GATE_Z - 2.6)
	GUARD_AT = Vector3(-1.6, 0.0, 9.6 + dz)
	NIKO_GATE = Vector3(1.6, 0.0, 9.8 + dz)
	GUARD_BAR = Vector3(-0.9, 0, 12.6 + dz)
	GUARD_DROP = Vector3(-gw * 0.5 + 0.6, 0, GATE_Z - 2.0)
	GATE_TRIGGER_Z = 8.4 + dz
	BRIDGE_Z = float(d["zm0"]) + 0.5
	FIELD_Z = float(d["zm1"]) + 1.0
	LOOKOUT_AT = Vector3(0.4, float(d["OH"]) + 0.12 + 1.3, float(d["zo1"]) - 0.6)
	# Ova: koridordaki arazi örnekleri (v2), ortanca; döşeme ve görünmez sınırlar bu düzeyde
	var ys: Array = []
	var z := FIELD_Z
	while z < 152.0:
		for x: float in [-12.0, 0.0, 12.0]:
			ys.append(_arazi(x, z))
		z += 4.0
	ys.sort()
	_ova_y = float(ys[ys.size() / 2])
	if GameState.autotest:
		print("T10_8Y kapi_z=%.2f kopru_z=%.1f ova_z=%.1f ova_y=%.2f (min %.2f max %.2f) kanat=%s" % [GATE_Z, BRIDGE_Z, FIELD_Z, _ova_y,
			float(ys[0]), float(ys[ys.size() - 1]), kn != null])


## v2 arazisi (bölge yereli)
func _arazi(x: float, z: float) -> float:
	if not IstBaglama.aktif():
		return SurHub.arayuz().y_ova() + 0.12
	var w := IstBaglama.v2(Vector3(x, 0.0, z))
	return IstGeo.h(w.x, w.z) - IstBaglama.xf.origin.y


## Yeni surda görünen zemin: şehir yanı −0,03, koridor ve dış kapı 0 (kesimin toprağı), rampa (dış kapıdan terasa 3,4 m),
## köprü ve iki yanındaki taş ayaklar −3,41; ova arazisi (≥ döşeme); hendeğin içi dibi.
func _gy_yeni(x: float, z: float) -> float:
	var d: Dictionary = SurHub.arayuz().d
	if z < -2.5:
		return -0.03
	if z < float(d["zo1"]) + 0.9:
		return 0.0
	var tk: float = SurHub.arayuz().y_teras() + 0.12
	if z < float(d["zm0"]) - 0.6:
		if absf(x) < 3.0:
			return clampf(-0.42 * (z - (float(d["zo1"]) + 0.9)), -3.43, 0.0)
		return tk
	if z <= float(d["zm1"]) + 0.6:
		if absf(x) < 3.2:
			return -3.43
		return SurHub.arayuz().y_hendek_dip() + 0.12
	var hy := _ova_izgara_y(x, z)
	return hy if not is_nan(hy) else _arazi(x, z)


# ================================================================ sahne

func _build_sky() -> void:
	Audio.voice_space("outdoor")
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	# Şafak: tepede serin mavi, ufukta (şehrin üstünde, doğuda) sıcak turuncu
	sm.sky_top_color = Color("4a6f9e")
	sm.sky_horizon_color = Color("e8c4a0")
	sm.ground_horizon_color = Color("cdb894")
	sm.ground_bottom_color = Color("6a5a44")
	sm.sky_energy_multiplier = 0.9
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.68      # 0,5: alçak güneşte ova ve hendek üstü kömür gibi kalıyordu
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color("e2cdb4")
	e.fog_density = 0.0035
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.3
	e.tonemap_exposure = 0.9
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.08
	e.adjustment_contrast = 1.05
	env.environment = e
	add_child(env)
	# Güneş şehrin (−z, doğu) üstünden alçaktan vurur: gölgeler ovaya, Tolga'nın önüne uzanır
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-17, 168, 0)
	_sun.light_color = Color("ffcf98")
	_sun.light_energy = 1.15
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 70.0
	add_child(_sun)
	SkyBody.attach(self, _sun)


## Görünmez katı döşeme: dünyanın zemini karelere yayılarak katılaşır (WorldWalk), oyuncu ve kişiler o bitmeden de
## yürüyen alanda bassın. Üstü görünen zeminle aynı (−0,03; hendek geçidi 0).
func _floor(size: Vector3, top: Vector3) -> void:
	var b := Props.solid(self, size, top - Vector3(0, size.y * 0.5, 0), Color.WHITE)
	b.get_child(0).visible = false


## Koridorun görünmez kenarları (şehre, peribolos boyunca, hendeğe ve ovanın yanlarına gidilmez)
func _block(size: Vector3, center: Vector3) -> void:
	var b := Props.solid(self, size, center, Color.WHITE)
	b.get_child(0).visible = false
	b.set_meta("no_climb", true)


func _build_ground() -> void:
	if sur_yeni:
		_build_ground_yeni()
		return
	_floor(Vector3(24, 0.6, 40.0), Vector3(0, -0.03, -24.8))      # şehir içi
	_floor(Vector3(8, 0.6, 5.0), Vector3(0, -0.03, -2.4))         # iç sur kapısının altı
	_floor(Vector3(14, 0.6, 15.0), Vector3(0, -0.03, 6.6))        # peribolos
	_floor(Vector3(8, 0.6, 6.0), Vector3(0, -0.03, 17.0))         # dış sur kapısı ve sur önündeki set
	_floor(Vector3(7, 0.6, 16.6), Vector3(0, 0.0, 28.2))          # hendeğin üstündeki dolgu geçit
	_floor(Vector3(30, 0.6, 118.0), Vector3(0, -0.03, 94.0))      # ölü bölge ve hatlar
	var gy := Callable(self, "_gy")
	# Zemin ayrıntısı (çarpışmasız, tür başına tek çoklu ağ): çiğnenmiş toprak düz levha gibi durmasın
	Nature.ground_detail(self, Rect2(-10.0, -40.0, 20.0, 34.0), "straw", 0.03, 8101, gy)
	Nature.ground_detail(self, Rect2(-10.0, -40.0, 20.0, 34.0), "pebble", 0.06, 8102, gy)
	Nature.ground_detail(self, Rect2(-6.0, 0.5, 12.0, 12.5), "rubble", 0.05, 8103, gy)
	Nature.ground_detail(self, Rect2(-6.0, 0.5, 12.0, 12.5), "stone", 0.08, 8104, gy)
	# Ölü bölge: oklar elle (tüylü, üç çeşit, kümeler: _build_arrows); zemin moloz, taş, çamur, yanık yama, ayak ve
	# toynak izi, seyrek ot (tek ton yeşil levha kalmasın)
	Nature.ground_detail(self, Rect2(-14.0, 37.0, 28.0, 64.0), "rubble", 0.05, 8106, gy)
	Nature.ground_detail(self, Rect2(-14.0, 37.0, 28.0, 64.0), "stone", 0.09, 8107, gy)
	Nature.ground_detail(self, Rect2(-14.0, 37.0, 28.0, 64.0), "mud", 0.03, 8108, gy)
	Nature.ground_detail(self, Rect2(-14.0, 37.0, 28.0, 64.0), "ash", 0.012, 8113, gy)
	Nature.ground_detail(self, Rect2(-14.0, 37.0, 28.0, 64.0), "footprint", 0.04, 8114, gy)
	Nature.ground_detail(self, Rect2(-14.0, 37.0, 28.0, 64.0), "hoofprint", 0.015, 8115, gy)
	Nature.ground_detail(self, Rect2(-14.0, 37.0, 28.0, 64.0), "tall_grass", 0.02, 8116, gy)
	Nature.ground_detail(self, Rect2(-14.0, 96.0, 28.0, 54.0), "hoofprint", 0.03, 8109, gy)
	Nature.ground_detail(self, Rect2(-14.0, 112.0, 28.0, 38.0), "camp_mud", 0.02, 8110, gy)
	Nature.ground_detail(self, Rect2(-14.0, 125.0, 28.0, 25.0), "straw", 0.04, 8111, gy)
	# Kapıdan ovaya ve hatlara giden ayak izi (nöbet değişimleri, sabah çıkan devriyeler)
	Nature.trail(self, [Vector3(0.6, 0, -9.0), Vector3(0.4, 0, 13.0), Vector3(0.2, 0, 36.0)] + PATH + [Vector3(0.3, 0, 108.0),
		Vector3(0.0, 0, 146.0)], "footprint", gy, 1.4, 8112)
	_build_causeway()


## TAŞIMA-10: yeni surda döşeme ve zemin ayrıntısı. Koridor, rampa ve köprü kesimin kendi katıları (KapiKopru, rampa
## tümseği); bölüm şehir yanına ve ovaya görünmez döşeme koyar (v2 arazisi akışla katılaşır, oyuncu ondan önce de bassın).
func _build_ground_yeni() -> void:
	_floor(Vector3(24, 0.6, 42.4), Vector3(0, -0.03, -23.6))      # şehir içi (z −44,8 … −2,4: iç surun dibine kadar)
	add_child(preload("res://scripts/world/ist/zemin_isik.gd").new(Color(0.15, 0.14, 0.125), 1.35))      # ova kömür gibi tek ton kalmasın
	preload("res://scripts/world/ist/kapi_yolu.gd").kur(self, float(SurHub.arayuz().d["zi0"]), 44.0, 14.0, 4.4, -0.03)
	_ova_zemini()      # ölü bölge ve hatlar: arazinin kendisi (yükseklik haritası; görünen arazi ile aynı)
	# Köprünün iki yakadaki taş ayakları (görüneni KapiKopru'nun): kesimin katısı yıkık ayağın basamaklarına dönünce sağlam
	# ayağın üstüne basılmıyor, yürüyen oyuncu hendeğe düşüp orada kalıyordu
	var ar: RefCounted = SurHub.arayuz()
	var ayak := 4.5
	var ayak_w := float(ar.kesim["kapi"]["gw"]) + 2.4
	for zc: float in [float(ar.d["zm0"]) + ayak * 0.5, float(ar.d["zm1"]) - ayak * 0.5]:
		_floor(Vector3(ayak_w, 0.6, ayak + 0.3), Vector3(0, float(ar.dy), zc))
	var gy := Callable(self, "_gy")
	Nature.ground_detail(self, Rect2(-10.0, -40.0, 20.0, 34.0), "straw", 0.03, 8101, gy)
	Nature.ground_detail(self, Rect2(-10.0, -40.0, 20.0, 34.0), "pebble", 0.06, 8102, gy)
	Nature.ground_detail(self, Rect2(-2.2, 3.0, 4.4, 14.0), "rubble", 0.05, 8103, gy)
	Nature.ground_detail(self, Rect2(-2.2, 3.0, 4.4, 14.0), "stone", 0.08, 8104, gy)
	var f0 := FIELD_Z
	var fr := Rect2(-14.0, f0, 28.0, 101.0 - f0)
	Nature.ground_detail(self, fr, "rubble", 0.05, 8106, gy)
	Nature.ground_detail(self, fr, "stone", 0.09, 8107, gy)
	Nature.ground_detail(self, fr, "mud", 0.03, 8108, gy)
	Nature.ground_detail(self, fr, "ash", 0.012, 8113, gy)
	Nature.ground_detail(self, fr, "footprint", 0.04, 8114, gy)
	Nature.ground_detail(self, fr, "hoofprint", 0.015, 8115, gy)
	Nature.ground_detail(self, fr, "tall_grass", 0.02, 8116, gy)
	Nature.ground_detail(self, Rect2(-14.0, 96.0, 28.0, 54.0), "hoofprint", 0.03, 8109, gy)
	Nature.ground_detail(self, Rect2(-14.0, 112.0, 28.0, 38.0), "camp_mud", 0.02, 8110, gy)
	Nature.ground_detail(self, Rect2(-14.0, 125.0, 28.0, 25.0), "straw", 0.04, 8111, gy)
	Nature.trail(self, [Vector3(0.6, 0, -9.0), Vector3(0.4, 0, 13.0), Vector3(0.2, 0, FIELD_Z)] + PATH + [Vector3(0.3, 0, 108.0),
		Vector3(0.0, 0, 146.0)], "footprint", gy, 1.4, 8112)


var _ova_izg := PackedFloat32Array()
var _ova_w := 0
var _ova_d := 0
var _ova_z0 := 0.0


## Ova ızgarasının (katı zemin) yüksekliği: HeightMapShape3D ile aynı üçgenleme (hücre köşegeni) — nesneler ve kişiler
## görünen arazinin değil katı zeminin üstüne basar (VISAUDIT float: arazi ızgara arasında 0,2 m oynuyordu)
func _ova_izgara_y(x: float, z: float) -> float:
	var fx := x + (_ova_w - 1) * 0.5
	var fz := z - _ova_z0
	if _ova_izg.is_empty() or fx < 0.0 or fz < 0.0 or fx > _ova_w - 1.001 or fz > _ova_d - 1.001:
		return NAN
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var h00 := _ova_izg[j * _ova_w + i]
	var h10 := _ova_izg[j * _ova_w + i + 1]
	var h01 := _ova_izg[(j + 1) * _ova_w + i]
	var h11 := _ova_izg[(j + 1) * _ova_w + i + 1]
	# Godot yükseklik haritası hücreyi (0,0)-(1,1) köşegeniyle böler
	if u >= v:
		return h00 + (h10 - h00) * u + (h11 - h10) * v + 0.01
	return h00 + (h11 - h01) * u + (h01 - h00) * v + 0.01


var _yol_bosluk := ""      # kapıdan ovaya yürünen yolda zeminsiz ilk nokta (boş: yol sağlam)


## TAŞIMA-10 denetimi: ovada katı zemin ızgarası (OvaZemini) ile ondan başka katıların (v2 arazisinin akışla kurulan gövdeleri)
## yükseklik farkı; ızgaranın üstünde kalan başka katı (siper, tümsek) kişileri havada bırakır
func _t10_zemin_denetim() -> void:
	var ss := get_world_3d().direct_space_state
	if not sur_yeni:
		return
	var oz := get_node_or_null("OvaZemini") as CollisionObject3D
	var en := 0.0
	var yer := Vector3.ZERO
	var kim := ""
	var n := 0
	var z := FIELD_Z + 1.0
	while z < 150.0:
		var x := -14.0
		while x <= 14.0:
			var q := PhysicsRayQueryParameters3D.create(to_global(Vector3(x, 20.0, z)), to_global(Vector3(x, -30.0, z)))
			var ex: Array[RID] = []
			if oz:
				ex.append(oz.get_rid())
			var r := {}
			for k in 6:
				q.exclude = ex
				r = ss.intersect_ray(q)
				# yalnız v2'nin gövdeleri (bölümün kendi siperleri, çitleri sayılmaz)
				if r.is_empty() or IstBaglama.kok == null or IstBaglama.kok.is_ancestor_of(r["collider"]):
					break
				ex.append((r["collider"] as CollisionObject3D).get_rid())
				r = {}
			if not r.is_empty():
				n += 1
				var hy := to_local(r["position"]).y
				var fark := hy - _gy(x, z)
				if fark > en:
					en = fark
					yer = Vector3(x, hy, z)
					kim = str((r["collider"] as Node).get_path()).right(70)
			x += 1.0
		z += 1.0
	# Kapıdan ovaya yürünen yolun her yarım metresinde basılacak zemin var mı (bot yüksekliği _gy'den alır, düşmez: köprü
	# ayağının altı boşken geçiyordu)
	_yol_bosluk = ""
	var yz := GATE_Z - 1.0
	while yz < FIELD_Z + 2.0:
		for yx: float in [-1.2, 0.0, 1.2]:
			var gy0 := _gy(yx, yz)
			var q2 := PhysicsRayQueryParameters3D.create(to_global(Vector3(yx, gy0 + 0.9, yz)), to_global(Vector3(yx, gy0 - 0.45, yz)), player.collision_mask, [player.get_rid()])
			if ss.intersect_ray(q2).is_empty() and _yol_bosluk == "":
				_yol_bosluk = "x %.1f z %.1f (beklenen y %.2f)" % [yx, yz, gy0]
		yz += 0.5
	print("T10_8Y zemin_denetim isin=%d en_ust_fark=%.2f yer=%s kim=%s" % [n, en, yer, kim])


## Ovanın görünmez katı zemini: koridorun (x ±15, köprünün ötesinden z 152'ye) v2 arazisi 1 m ızgarada (HeightMapShape3D).
## Düz döşeme arazinin çukurunda havada, tümseğinde gömülü kalırdı (ova ±0,6 m dalgalı).
func _ova_zemini() -> void:
	var z0 := floorf(float(SurHub.arayuz().d["zm1"]) + 0.6)
	var w := 33
	var dpt := int(153.0 - z0) + 1
	var hm := HeightMapShape3D.new()
	hm.map_width = w
	hm.map_depth = dpt
	var veri := PackedFloat32Array()
	veri.resize(w * dpt)
	for j in dpt:
		for i in w:
			veri[j * w + i] = _arazi(float(i - (w - 1) / 2), z0 + j) - 0.01
	hm.map_data = veri
	_ova_izg = veri
	_ova_w = w
	_ova_d = dpt
	_ova_z0 = z0
	var b := StaticBody3D.new()
	b.name = "OvaZemini"
	var cs := CollisionShape3D.new()
	cs.shape = hm
	b.add_child(cs)
	b.position = Vector3(0.0, 0.0, z0 + (dpt - 1) * 0.5)
	b.set_meta("ground", true)
	add_child(b)


## Hendek geçidi: dünyanın dolgu geçidinin üstü taş döşeme (enine sıralar), ortasında iki tekerlek izi, iki yanda alçak taş
## korkuluk (katı; hendeğe düşülmez), yan yüzleri örme taş, kenarlarda moloz ve ot; hendeğin dibi çamurlu su ve saz.
func _build_causeway() -> void:
	var gy := Callable(self, "_gy")
	var pave := Props.box(self, Vector3(6.4, 0.04, 16.4), Vector3(0, 0.0, 28.2), Color.WHITE)
	Props.set_pattern(pave, Color("a08e6e"), "cobble")
	for k in 9:
		Props.box(self, Vector3(6.3, 0.048, 0.12), Vector3(0, 0.004, 20.6 + k * 1.9), Color("7e6e54"))   # derz taşı yüzeyi 8 mm yüksek: kaldırım üst yüzüyle çakışıp titremesin
	for rx: float in [-0.8, 0.8]:
		Nature.trail(self, [Vector3(rx, 0, 16.5), Vector3(rx, 0, 37.0)], "wheel_ruts", gy, 1.0, 8130 + int(rx * 10.0), 0.1)
	for sx: float in [-1.0, 1.0]:
		# Alçak korkuluk (diz boyu): üstünden hendeğin dibi görünür, üstünden atlanmaz (katı + görünmez korkuluk)
		var par := Props.solid(self, Vector3(0.38, 0.34, 16.4), Vector3(sx * 3.28, 0.17, 28.2), Color.WHITE)
		Props.set_pattern(par, Color("b8a888"), "ashlar")
		Props.box(self, Vector3(0.46, 0.08, 16.4), Vector3(sx * 3.28, 0.38, 28.2), Color("9a8a70"))
		var face := Props.box(self, Vector3(0.06, 2.9, 16.0), Vector3(sx * 3.53, -1.45, 28.0), Color.WHITE)
		Props.set_pattern(face, Color("8a7a60"), "ashlar")
		Nature.ground_detail(self, Rect2(sx * 2.7 - 0.4, 20.2, 0.8, 15.6), "rubble", 0.6, 8131 + int(sx), gy)
		Nature.ground_detail(self, Rect2(sx * 2.7 - 0.4, 20.2, 0.8, 15.6), "grass", 1.2, 8133 + int(sx), gy)
		# Hendeğin dibi: çamurlu, yer yer su birikintili; sazlık ve taş
		var mud := Props.box(self, Vector3(14.0, 0.04, 15.2), Vector3(sx * 10.6, -2.86, 28.0), Color("4a4630"))
		mud.material_override = Props.mat(Color("4a4630"), 0.0, false, "", false)
		var pool := Props.box(self, Vector3(9.0, 0.02, 6.5), Vector3(sx * 9.0, -2.83, 28.6 + sx * 2.0), Color("3e4a44"))
		pool.material_override = Props.mat(Color(0.24, 0.3, 0.27, 0.82), 0.0, true, "", false)
		var low := func(_x: float, _z: float) -> float: return -2.84
		Nature.ground_detail(self, Rect2(sx * 10.6 - 7.0, 20.6, 14.0, 14.8), "tall_grass", 0.25, 8135 + int(sx), low)
		Nature.ground_detail(self, Rect2(sx * 10.6 - 7.0, 20.6, 14.0, 14.8), "stone", 0.12, 8137 + int(sx), low)


func _build_bounds() -> void:
	if sur_yeni:
		# şehir yanı aynı; koridor (iç sur → dış sur) kesimin duvarları; rampa ve köprü ayaklarının iki yanı (terasa ve 6 m'lik
		# hendeğe düşülmez); ovanın yanları ve sonu ova düzeyinde
		var d: Dictionary = SurHub.arayuz().d
		_block(Vector3(26, 4, 0.5), Vector3(0, 2, -22.0))
		var z0 := float(d["zo1"])
		var z1 := float(d["zm1"]) + 0.8
		for sx: float in [-1.0, 1.0]:
			_block(Vector3(0.5, 4, 18.0), Vector3(sx * 9.0, 2, -13.4))
			_block(Vector3(0.5, 5, z1 - z0), Vector3(sx * 3.35, -1.0, (z0 + z1) * 0.5))
			_block(Vector3(11.4, 3, 0.5), Vector3(sx * 9.3, _ova_y + 1.5, z1 + 0.2))
			_block(Vector3(0.5, 4, 152.0 - z1), Vector3(sx * 15.0, _ova_y + 2.0, (z1 + 152.0) * 0.5))
		_block(Vector3(31, 4, 0.5), Vector3(0, _ova_y + 2.0, 152.0))
		return
	_block(Vector3(26, 4, 0.5), Vector3(0, 2, -22.0))
	for sx: float in [-1.0, 1.0]:
		_block(Vector3(0.5, 4, 18.0), Vector3(sx * 9.0, 2, -13.4))
		_block(Vector3(0.5, 4, 15.0), Vector3(sx * 6.5, 2, 6.6))
		# Sur önündeki set ve hendek geçidinin iki yanı (3 m'lik hendeğe düşülmez, sur boyunca gidilmez)
		_block(Vector3(0.5, 3, 20.6), Vector3(sx * 3.6, 1.5, 26.2))
		_block(Vector3(11.4, 3, 0.5), Vector3(sx * 9.3, 1.5, 36.1))
		_block(Vector3(0.5, 4, 116.0), Vector3(sx * 15.0, 2, 94.0))
	_block(Vector3(31, 4, 0.5), Vector3(0, 2, 152.0))


## Dış surun kapısı: iki ahşap kanat (kalas, demir kuşak, menteşe), önlerinde sürgü. Kanatlar katıdır; açılınca
## peribolosa doğru döner, sürgü kenara yere konur.
func _build_gate() -> void:
	if sur_yeni:
		# Kanatlar kesimin (KapiKanat: aynı ressam); bölümün kurduğu yalnız sürgü (kapının eninde)
		_bar = Node3D.new()
		_bar.position = BAR_AT
		add_child(_bar)
		Props.box(_bar, Vector3(BAR_L, 0.2, 0.16), Vector3.ZERO, Color("6a4a2c"))
		for x: float in [-BAR_L * 0.45, BAR_L * 0.45]:
			Props.box(_bar, Vector3(0.06, 0.22, 0.17), Vector3(x, 0, 0), Color("3a3634"))
		_surgu_model()
		return
	for side: float in [-1.0, 1.0]:
		var h := Node3D.new()
		h.position = Vector3(side * HINGE_X, 0.0, GATE_Z)
		add_child(h)
		var lw := HINGE_X - 0.03
		Props.solid(h, Vector3(lw, 5.9, 0.16), Vector3(-side * lw * 0.5, 2.95, 0.0), Color("5a3e26"))
		for k in 5:
			Props.box(h, Vector3(0.025, 5.8, 0.02), Vector3(-side * (0.3 + k * 0.64), 2.95, -0.09), Color("3e2a1a"))
		for y: float in [0.9, 2.9, 4.9]:
			Props.box(h, Vector3(lw - 0.1, 0.12, 0.03), Vector3(-side * lw * 0.5, y, -0.095), Color("3a3634"))
			Props.ball(h, 0.07, Vector3(-side * 0.12, y, -0.1), Color("2a2624"), Vector3(1, 1.4, 0.6), 6)
		# Sürgünün yuvası (kanatla birlikte döner)
		Props.box(h, Vector3(0.12, 0.34, 0.12), Vector3(-side * (HINGE_X - 2.2), 1.55, -0.14), Color("2a2624"))
		if side < 0.0:
			_leaf_l = h
		else:
			_leaf_r = h
	_bar = Node3D.new()
	_bar.position = BAR_AT
	add_child(_bar)
	Props.box(_bar, Vector3(5.6, 0.2, 0.16), Vector3.ZERO, Color("6a4a2c"))
	for x: float in [-2.5, 2.5]:
		Props.box(_bar, Vector3(0.06, 0.22, 0.17), Vector3(x, 0, 0), Color("3a3634"))
	_surgu_model()


## G38: elle taşınan sürgü ve nöbetçinin çektiği tutamak model (sürgü kutuydu, kanatta tutacak bir şey yoktu)
func _surgu_model() -> void:
	EsyaModel.k38_el(_bar, "kapi_surgusu", Transform3D(Basis.from_scale(Vector3(BAR_L / 5.6, 1, 1)), Vector3.ZERO))
	if not EsyaModel.K38:
		return
	var yuz := -0.14 if sur_yeni else -0.105         # kanadın şehre bakan yüzü
	for k in 2:
		var h := Node3D.new()
		h.name = "Tutamak"
		(_leaf_l if k == 0 else _leaf_r).add_child(h)
		h.position = Vector3(LEAF_R if k == 0 else -LEAF_R, TUTAMAK_Y, yuz)
		if EsyaModel.k38_el(h, "kapi_tutamagi") != null:
			_tutamak_z = yuz - 0.072


func _build_people() -> void:
	niko = Person.new({"face": "niko", "coat": Color("8a2b22"), "pants": Color("4a3a2a"), "hair": Color("2a1e14"), "hat": "helm",
		"mustache": true, "beard": true, "skin": Color("d9a07a")})
	niko.set_meta("spk", "SPK_NIKO")
	niko.position = NIKO_AT + Vector3(0, _gy(NIKO_AT.x, NIKO_AT.z), 0)
	add_child(niko)
	niko.look_target = player
	_niko_pole_on()
	Stage.face(niko, START)
	# İç sur kapısının nöbetçileri (sözsüz): mızrak, kalkan; kapının iki yanında şehre bakar
	for sx: float in [-1.0, 1.0]:
		var g := Soldier.new(Color("6a2a2a") if sx < 0.0 else Color("3a4a6a"), "stand", "helm")
		g.position = Vector3(sx * 2.75, -0.03, -5.4)
		g.rotation.y = PI
		add_child(g)
		g.equip("spear")
		g.equip("shield", Color("7a2a24"))
	guard = Soldier.new(Color("5a3a2a"), "stand", "helm")
	guard.set_meta("spk", "SPK_CITY_GUARD")
	guard.position = GUARD_AT + Vector3(0, -0.03, 0)
	add_child(guard)
	guard.equip("spear")
	Stage.face(guard, Vector3(0, 0, 8.0))
	# Dış surun üstünde okçular ve gözcü (ovaya bakar). Sur yolunun çarpışması karelere yayılarak kurulur: ayaklarının
	# altında küçük görünmez döşeme (Unclip onları sur dibine indirmesin)
	for i in 4:
		# Kapının kemerinin üstünde, mazgal aralıklarında (dünyanın dış sur mazgalları 1,8 m arayla): gözcü ve iki okçu
		# köprüden çıkana tam tepeden bakar (bakışın içinde, kule ardında kalmaz); mızraklı biri yandaki sur yolunda
		var x: float = [-1.4, 0.4, 2.2, -8.6][i]
		var s := Soldier.new([Color("6a2a2a"), Color("3a4a6a"), Color("5a3a2a"), Color("6a2a2a")][i], "stand", "helm")
		# Mazgalın ardında taş atış basamağında (0,8 m): köprüden bakınca belden yukarısı mazgalın üstünde görünür
		s.position = Vector3(x, 8.8, 15.05)
		if sur_yeni:
			# yeni sur: dış surun yolunda (kapının üstü ve yanı), korkuluğun ardında; basamak yok (korkuluk 1,2 m)
			var dd: Dictionary = SurHub.arayuz().d
			x = [-1.2, 0.6, 2.0, -7.8][i]
			s.position = Vector3(x, float(dd["OH"]) + 0.12, float(dd["zo1"]) - IstSurlar.PARAPET_T - 0.45)
		s.set_meta("climber", true)        # mazgalda: Unclip yere indirmesin (sur yolunun çarpışması sonradan kurulur)
		s.set_meta("no_unclip", true)
		add_child(s)
		s.equip("spear" if i == 3 else "bow")
		if i == 1 or i == 2:
			# Okçular yayı kaldırmış, ovaya nişanlı (kapı açılınca çıkan Tolga'ya döner); gözcünün sözüyle indirir
			s.pose = "aim"
			_archers.append(s)
		if not sur_yeni:
			var step := Props.solid(self, Vector3(1.0, 0.8, 0.6), Vector3(x, 8.4, 15.05), Color.WHITE)
			Props.set_pattern(step, Color("b8a888"), "ashlar")
		if i == 0:
			lookout = s
			s.set_meta("spk", "SPK_LOOKOUT")
			s.set_meta("afar", true)
	# Osmanlı ileri siperinin geçidinde Hasan ile Hüseyin (sura, gelen Tolga'ya bakar)
	hasan = Soldier.new(Color("b3262d"), "stand", "bork")
	hasan.set_meta("spk", "SPK_HASAN")
	hasan.position = HASAN_AT + Vector3(0, _gy(HASAN_AT.x, HASAN_AT.z), 0)
	hasan.rotation.y = PI
	add_child(hasan)
	hasan.equip("spear")
	huseyin = Soldier.new(Color("2f5fa8"), "stand", Soldier.huseyin_hat())
	huseyin.set_meta("spk", "SPK_HUSEYIN")
	huseyin.position = HUSEYIN_AT + Vector3(0, _gy(HUSEYIN_AT.x, HUSEYIN_AT.z), 0)
	huseyin.rotation.y = PI
	add_child(huseyin)
	huseyin.equip("spear")
	huseyin.equip("shield", Color("8a2b22"))
	# Sınır dışı: Tolga kapının önünde bir taşın üstünde oturuyor (Niko onu zindandan buraya getirdi)
	if _deported:
		_seat = Node3D.new()
		add_child(_seat)
		preload("res://scripts/level/moloz.gd").blok(_seat, [[Vector3(START.x, -0.03, START.z - 0.1), Vector3(0.92, 0.42, 0.6), 8.0, Color("a99a7e")]], "Tas_Oturak")


## Ölü bölge: gülle çukurları, saplı oklar, gülleler, devrilmiş merdiven, sahipsiz miğfer ve perde, başıboş keçi.
## Hepsi çarpışmasız (koridorda yürünür); dünyanın kendi çukurları koridorun (keep) dışında kalır.
func _build_field() -> void:
	var craters: Array = []
	var cols: Array = []
	var rims: Array = []
	for c: Vector3 in [Vector3(-4.5, 2.0, 96.5), Vector3(-8.0, 2.8, 48.0), Vector3(9.0, 1.8, 58.0), Vector3(-6.0, 2.4, 80.0),
			Vector3(7.0, 1.4, 44.0), Vector3(-10.0, 1.6, 94.0), Vector3(11.0, 2.0, 74.0)]:
		var y := _gy(c.x, c.z) + 0.005
		craters.append(Scenery._t(Vector3(c.x, y, c.z), Vector3(0, c.z * 0.37, 0), Vector3(c.y, 1.0, c.y * 0.9)))
		cols.append(Color("262219").lerp(Color("3a3326"), fmod(c.z * 0.13, 1.0)))
		rims.append(Scenery._t(Vector3(c.x, y - 0.1, c.z), Vector3(0, c.z * 0.37, 0), Vector3(c.y * 1.15, 1.0, c.y * 1.04)))
	if Mutfak.acik():      # (düz koyu diskti) kabarık kenarlı, dibi koyu, kesekli gülle çukuru; çevresine savrulmuş toprak
		var cx: Array = []
		for t: Transform3D in craters:
			var r := t.basis.get_scale().x
			var e := 0.9 * r      # çukurun kenarı arazinin en yüksek köşesine oturur (yarısı gömülmesin)
			var y := maxf(maxf(_gy(t.origin.x - e, t.origin.z), _gy(t.origin.x + e, t.origin.z)), maxf(_gy(t.origin.x, t.origin.z - e), _gy(t.origin.x, t.origin.z + e)))
			cx.append(Transform3D(Basis(Vector3.UP, t.origin.z * 0.37) * Basis.from_scale(Vector3(r, r * 0.75, r * 0.92)), Vector3(t.origin.x, lerpf(t.origin.y, y, 0.6), t.origin.z)))
			for k in 5:
				var a := t.origin.z + k * 1.35
				preload("res://scripts/level/moloz.gd").topak(self, Vector3(t.origin.x + cos(a) * r * 1.5, _gy(t.origin.x + cos(a) * r * 1.5, t.origin.z + sin(a) * r * 1.4), t.origin.z + sin(a) * r * 1.4), 0.16 + 0.05 * (k % 3), Color("5d4c38"), k + 3)
		var cm := Mutfak.cukur_mat().duplicate() as StandardMaterial3D
		cm.normal_scale = 0.45      # alçak güneşte çukurun içi siyah beyaz benek oluyordu
		Scenery.scatter(self, Mutfak.cukur_ag(), cx, [], cm).set_meta("no_walk", true)
	else:
		Scenery.scatter(self, Scenery._cyl(1.0, 0.05, 0.85, 10), craters, cols)
		Scenery.scatter(self, Scenery._cyl(1.0, 0.16, 0.8, 10), rims, [], Props.mat(Color("4a4230")))
	# Gülleler (yarı gömülü) ve saplı oklar (uç toprakta, sura doğru eğik)
	for b: Vector3 in [Vector3(-3.2, 0.3, 97.6), Vector3(-7.1, 0.26, 49.5), Vector3(5.5, 0.22, 52.0), Vector3(-3.0, 0.3, 83.0),
			Vector3(12.0, 0.28, 66.0)]:
		if Mutfak.esya(self, "esya_gulle", Vector3(b.x, _gy(b.x, b.z) - b.y * 0.45, b.z), Vector3.ONE * b.y * 2.0, b.z * 40.0) == null:
			Props.ball(self, b.y, Vector3(b.x, _gy(b.x, b.z) + b.y * 0.55, b.z), Color("5e5a52"), Vector3.ONE, 8)
	_build_arrows()
	_build_barriers()
	# Kırık kalkanlar ve miğferler (yerde yatık; kimse ölmedi, kaçarken düşürülmüş)
	for sh: Vector3 in [Vector3(-11.0, 0.0, 46.0), Vector3(6.5, 0.0, 63.0), Vector3(-7.5, 0.0, 84.0)]:
		var sn := Node3D.new()
		sn.position = Vector3(sh.x, _gy(sh.x, sh.z) + 0.05, sh.z)
		sn.rotation = Vector3(deg_to_rad(-84.0), sh.z * 0.6, 0)
		add_child(sn)
		var ks := Blades.shield(sn, Color("7a2a24") if sh.x < 0.0 else Color("2f4a6a"))
		ks.scale = Vector3.ONE * 0.95
		load("res://scripts/npc/kavrama.gd").model_tak(ks, "shield_biz" if sh.x < 0.0 else "shield_osm")      # ASCI 44: düz diskti
	for hm: Vector3 in [Vector3(-12.0, 0.0, 66.0), Vector3(9.5, 0.0, 86.5)]:
		SIPER8.migfer(self, Vector3(hm.x, _gy(hm.x, hm.z) + 0.11, hm.z), Vector3(100, hm.z * 3.0, 0), hm.x < 0.0)
	# Devrilmiş merdiven: iki direk, basamaklar; bir ucu taşın üstünde
	var ld := Node3D.new()
	ld.position = LADDER_AT + Vector3(0, _gy(LADDER_AT.x, LADDER_AT.z), 0)
	ld.rotation = Vector3(deg_to_rad(-1.6), deg_to_rad(35.0), 0)
	add_child(ld)
	var ldy := Node3D.new()      # ASCI 44: kutu basamaklıydı
	ldy.position.y = 0.06
	ld.add_child(ldy)
	Ladder.yatik(ldy, 4.8, Color("5e432a"))
	Mutfak.direkler(ld, [[Vector3(0.1, 0.06, 2.55), Vector3(0.42, 0.05, 2.85), 0.022]], Color("4a3220"), 8)      # kopmuş basamak
	var lt := ld.to_global(Vector3(0.0, 0.0, -2.3)) - Vector3(0, 0.2, 0)
	if Mutfak.esya(self, "esya_tas", lt, Vector3(0.56, 0.3, 0.44), 20.0, {"doygunluk": 0.3, "ton": Color(0.62, 0.56, 0.48)}) == null:
		Props.ball(self, 0.22, lt + Vector3(0, 0.12, 0), Color("8a8070"), Vector3(1.3, 0.7, 1.0), 6)
	# Sahipsiz miğfer ve devrilmiş ahşap perde (manto)
	var hx := 3.6
	var hz := 66.5
	SIPER8.migfer(self, Vector3(hx, _gy(hx, hz) + 0.11, hz), Vector3(98, 20, 0), true)
	var mt := Node3D.new()
	mt.position = Vector3(10.2, _gy(10.2, 52.0), 52.0)
	mt.rotation.y = deg_to_rad(-20.0)
	add_child(mt)
	SIPER8.tahta_kapak(mt, Vector3(0, 0.1, 0), 3.0, 2.1, 0.12, Color("6a4c30"), Vector3.ZERO, 8)
	Props.cyl(mt, 0.35, 0.12, Vector3(1.7, 0.36, -0.7), Color("3a2a1e"), Vector3(0, 0, 70), 8)
	# Başıboş keçi: iki ordunun arasında otlar, yaklaşınca kaçar
	goat = Goat.new()
	goat.bounds = Rect2(-12.0, 75.0, 24.0, 12.0)
	goat.position = Vector3(4.0, 0.0, 80.0)
	goat.zemin = Callable(self, "_gy")      # 0.99.126: ova yeni surda 3,5 m aşağıda (keçi havada yürüyordu)
	add_child(goat)
	# Kovalanmaz (kaçarken kaldırdığı toz bulutu yürüyüşü örtüyordu); kendi alanında otlar
	_kargalar()


## Ölü bölgenin kargaları: döküntünün başında eşinir, Tolga yaklaşınca havalanır (uzun yürüyüşte bakacak canlı bir şey)
func _kargalar() -> void:
	const KUS := preload("res://scripts/level/kus_suru.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 881
	# Kümeler ±1,7 m yayılır: siper sıralarının (z 72 ve 90, ±0,65) dışında kalsınlar, perdenin içine konmasınlar
	for g: Array in [[Vector2(-8.6, 60.5), 5], [Vector2(-5.4, 69.3), 4], [Vector2(5.0, 92.7), 6]]:
		var y: Array = []
		for i in int(g[1]):
			var c: Vector2 = g[0] + Vector2(rng.randf_range(-1.7, 1.7), rng.randf_range(-1.7, 1.7))
			y.append(Vector3(c.x, _gy(c.x, c.y), c.y))
		KUS.kur(self, y, {"tur": "karga", "ur": 6.0, "seed": int(g[1]) * 31})


## Yere saplı oklar: üç çeşit (tam ok, kısa/dik saplanmış, kırılmış yatık), kümeler hâlinde (yaylım ateşinin düştüğü yer)
## ve seyrek tekler. Tür başına tek çoklu ağ; tüy ve demir uç ağın kendisinde (Assault.arrow_mesh).
func _build_arrows() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 81450
	var shaft := Color("6a4a2c")
	var short_m := Scenery.merged([
		[Scenery._cyl(0.011, 0.6, -1.0, 4), Scenery._t(Vector3.ZERO, Vector3(PI * 0.5, 0, 0)), shaft.darkened(0.1)],
		[Scenery._cyl(0.026, 0.08, 0.0, 4), Scenery._t(Vector3(0, 0, 0.33), Vector3(PI * 0.5, 0, 0)), Color("3a3a40")],
		[Scenery._boxm(Vector3(0.004, 0.06, 0.13)), Scenery._t(Vector3(0, 0, -0.24)), Color("d8cfb8")],
		[Scenery._boxm(Vector3(0.06, 0.004, 0.13)), Scenery._t(Vector3(0, 0, -0.24)), Color("c8b898")]])
	var broken_m := Scenery.merged([
		[Scenery._cyl(0.011, 0.4, -1.0, 4), Scenery._t(Vector3.ZERO, Vector3(PI * 0.5, 0, 0)), shaft],
		[Scenery._boxm(Vector3(0.004, 0.07, 0.14)), Scenery._t(Vector3(0, 0, -0.14)), Color("e8e0cc")],
		[Scenery._boxm(Vector3(0.07, 0.004, 0.14)), Scenery._t(Vector3(0, 0, -0.14)), Color("b8a888")],
		[Scenery._cyl(0.011, 0.25, -1.0, 4), Scenery._t(Vector3(0.05, 0, 0.36), Vector3(PI * 0.5, 0.5, 0)), shaft.lightened(0.1)]])
	var full: Array = []
	var shorts: Array = []
	var broken: Array = []
	var stuck := func(x: float, z: float, tilt: float, yaw: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, deg_to_rad(tilt)), Vector3(x, _gy(x, z) + 0.18, z))
	for c in 22:
		var cx := rng.randf_range(-13.5, 13.5)
		var cz := rng.randf_range(39.0, 100.0)
		for k in rng.randi_range(3, 8):
			var x := cx + rng.randf_range(-1.3, 1.3)
			var z := cz + rng.randf_range(-1.0, 1.0)
			var yaw := rng.randf_range(-0.35, 0.35)
			match rng.randi() % 5:
				0, 1:
					full.append(stuck.call(x, z, rng.randf_range(48.0, 72.0), yaw))
				2, 3:
					var t: Transform3D = stuck.call(x, z, rng.randf_range(62.0, 84.0), yaw)
					shorts.append(Transform3D(t.basis, t.origin - Vector3(0, 0.06, 0)))
				_:
					broken.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, deg_to_rad(rng.randf_range(1.0, 5.0))),
						Vector3(x, _gy(x, z) + 0.015, z)))
	for i in 40:
		var x := rng.randf_range(-14.0, 14.0)
		var z := rng.randf_range(38.0, 101.0)
		full.append(stuck.call(x, z, rng.randf_range(45.0, 78.0), rng.randf_range(-0.5, 0.5)))
	Scenery.scatter(self, Assault.arrow_mesh(), full, [], Scenery._vc_mat())
	Scenery.scatter(self, short_m, shorts, [], Scenery._vc_mat())
	Scenery.scatter(self, broken_m, broken, [], Scenery._vc_mat())


## Ölü bölgede üç sıra terk edilmiş siper (tekerlekli ahşap perde ve sepet): sırayla sağdan ve soldan açık, yürüyüş zikzak
## olur (65 m'lik düz yol ~100 m'ye çıkar). Perdelere saplı oklar; görünmez katı kutu görünen sıranın kendisi.
func _build_barriers() -> void:
	var d := Dressing.new(8140)
	var stuck: Array = []
	for b: Array in BARRIERS:
		var z: float = b[0]
		var x0: float = b[1]
		var x1: float = b[2]
		var x := x0 + 1.7
		var k := 0
		var uc0 := INF           # görünen parçaların uçları
		var uc1 := -INF
		while x < x1 - 1.0:
			var yari := 1.32 if k % 3 == 2 else 1.65
			uc0 = minf(uc0, x - yari)
			uc1 = maxf(uc1, x + yari)
			var yaw := sin(x * 1.3 + z) * 0.12
			var p := Vector3(x, _gy(x, z), z + sin(x * 0.7) * 0.3)
			d.at(p, yaw)
			if k % 3 == 2:
				for gx: float in [-0.7, 0.7]:
					SiegeField.gabion(d, Vector3(gx, 0, 0), 0.62, 1.5, fmod(absf(x) * 0.05, 0.15))
			else:
				if Mutfak.acik():      # (tek levha perde ve kutu çıtaydı) kalas kalas, kuşaklı, kütük tekerli perde
					var mn := Node3D.new()
					mn.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, deg_to_rad(-3.0)), p)
					add_child(mn)
					Mutfak.manto(mn, 3.2, 2.2, k % 2 == 1, int(z) + k)
					d._sessiz = true
				d.box(Vector3(3.2, 2.3, 0.18), Vector3(0, 1.35, 0), SiegeField.WOOD.darkened(0.15), Vector3(-8, 0, 0))
				for j in 5:
					d.box(Vector3(0.1, 2.3, 0.22), Vector3(-1.4 + j * 0.7, 1.35, 0.02), SiegeField.WOOD.darkened(0.35), Vector3(-8, 0, 0))
				for j in 2:
					d.cyl(0.35, 0.12, Vector3(-1.3 + j * 2.6, 0.35, 0.35), Color("3a2a1e"), Vector3(0, 0, 90), 8)
				d.box(Vector3(0.1, 0.1, 1.4), Vector3(0, 0.9, 0.9), SiegeField.WOOD, Vector3(-40, 0, 0))
				d._sessiz = false
				# Perdenin sura bakan yüzüne saplanmış oklar (uç perdede, tüy sura doğru)
				for j in 3:
					var q := p + Basis(Vector3.UP, yaw) * Vector3(-1.0 + j * 0.9, 0.9 + fmod(x * 3.1 + j, 1.1), -0.25)
					stuck.append(Transform3D(Basis(Vector3.UP, yaw + 0.2 * (j - 1)) * Basis(Vector3.RIGHT, deg_to_rad(12.0)), q))
			x += 3.4
			k += 1
		# Katı kutu sıranın en alçak yerinden başlar: ova yeni surda y −3,2'de, y 0'a konan kutu oyuncunun başının
		# üstünde kalıyor, perdelerin içinden yürünüyordu
		var alt := INF
		var bx := x0
		while bx <= x1:
			alt = minf(alt, minf(_gy(bx, z - 0.65), _gy(bx, z + 0.65)))
			bx += 1.0
		# Açık uçta kutu son parçayla biter (sabit x1'e kadar uzayınca ikinci sıranın ucunda 1 m görünmez duvar kalıyordu);
		# kapalı uç alanın kenarına dayanır
		var k0 := x0 if x0 < -LANE_HALF else uc0
		var k1 := x1 if x1 > LANE_HALF else uc1
		_block(Vector3(k1 - k0, 3.2, 1.3), Vector3((k0 + k1) * 0.5, alt - 0.3 + 1.6, z))
	d.build(self)
	Scenery.scatter(self, Assault.arrow_mesh(), stuck, [], Scenery._vc_mat())


## Setin orta çizgisi: koridorda siperin yerinde, dışarıda biraz önde (ordugâhın ilk çadırları ardında kalır)
func _set_z(x: float) -> float:
	return lerpf(105.8 if x < 0.0 else 106.6, 102.2, smoothstep(12.0, 22.0, absf(x)))


## Osmanlı ileri siperi. Dünyanın siper hattı koridora değdiği 100 m'lik dilimde bütünüyle siliniyor, Hasan ile Hüseyin
## boş tarlada duruyordu. Burada bölüm kurar: iki yanda ovaya oturan toprak set, önünde kazılmış koyu şerit ve sivri kazıklar,
## ortada nöbetçilerin beklediği geçit; setin arkasında, sırtın üstünden bakan yaylı iki er (uyarı okları onlardan gelir).
var _siper_okcu: Array[Soldier] = []


func _build_siper() -> void:
	var kazik: Array = []
	var rn := RandomNumberGenerator.new()
	rn.seed = 2504
	for p: Array in [[-13.9, -SET_BOSLUK, 11], [SET_BOSLUK, 10.0, 12], [-46.0, -13.2, 13], [15.4, 46.0, 14]]:
		var x0: float = p[0]
		var x1: float = p[1]
		var ag := _sete_oturt(SiegeField._ince_set(Mutfak.toprak_set(x1 - x0, p[2]), p[2]), (x0 + x1) * 0.5)
		var mi := MeshInstance3D.new()
		mi.name = "Siper_Set"
		mi.mesh = ag
		mi.material_override = SiegeField._set_malzeme()
		mi.set_meta("no_bake", true)
		mi.set_meta("no_walk", true)
		add_child(mi)
		if absf(x0) < 14.0 and absf(x1) < 14.0:
			var c := (x0 + x1) * 0.5
			_block(Vector3(x1 - x0 - 1.0, 4.0, 2.6), Vector3(c, _gy(c, _set_z(c)) + 1.0, _set_z(c)))
		# Kazıklar: setin eteğinde, sura doğru yatık, uçları sivri
		var x := x0 + 0.5
		while x < x1 - 0.4:
			var z := _set_z(x) - 1.95 + rn.randf_range(-0.15, 0.15)
			var dip := Vector3(x + rn.randf_range(-0.12, 0.12), _gy(x, z) - 0.25, z)
			if rn.randf() > 0.08 and not (x > 6.0 and x < 15.0):      # topun önü ve döşemesi açık
				var eg := deg_to_rad(rn.randf_range(16.0, 32.0))
				var yon := Vector3(rn.randf_range(-0.18, 0.18), cos(eg), -sin(eg)).normalized()
				kazik.append([dip, dip + yon * rn.randf_range(1.75, 2.4), rn.randf_range(0.05, 0.075), rn.randf_range(0.2, 0.34), Color("6b543a").lerp(Color("57493a"), rn.randf())])
			x += rn.randf_range(0.42, 0.62) if absf(x) < 16.0 else 0.95
	Mutfak.direkler(self, kazik, Color("6b543a"), 54).set_meta("no_walk", true)
	# Geçidin iki söve kazığı: kalın dikme, tepesinde çaprazlama bağlı bayraksız sırık yok; yalnız nöbet yerini belli eder
	for sx: float in [-1.0, 1.0]:
		var q := Vector3(sx * 2.75, 0, 104.9)
		q.y = _gy(q.x, q.z) - 0.3
		Mutfak.direkler(self, [[q, q + Vector3(sx * 0.04, 2.5, 0), 0.1]], Color("5c452e"), 60 + int(sx))
		SIPER8.cit(self, Vector3(sx * 3.55, _gy(sx * 3.55, 105.0), 105.0), 1.5, 1.15, 70 + int(sx), false).rotation.y = sx * 0.25
	for i in 2:
		var x: float = [-6.4, 5.2][i]
		var z := _set_z(x) + 1.15
		var s := Soldier.new([Color("8a5a2a"), Color("3a6b3a")][i], "stand", "bork")
		s.position = Vector3(x, _set_ust(x, z), z)
		s.rotation.y = PI
		s.set_meta("climber", true)
		s.set_meta("no_unclip", true)
		add_child(s)
		s.equip("bow")
		_siper_okcu.append(s)


var _set_nokta := PackedVector3Array()      # setin yakın kesiminin noktaları (okçunun ayağının basacağı yükseklik)


## Setin ağı ovaya oturur: her noktası kendi yerindeki zeminin üstüne kalkar, orta çizgisi _set_z'yi izler
func _sete_oturt(ag: ArrayMesh, cx: float) -> ArrayMesh:
	var ar := ag.surface_get_arrays(0)
	var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var p := v[i]
		var x := p.x + cx
		var z := p.z + _set_z(x)
		v[i] = Vector3(x, _gy(x, z) + p.y, z)
		if absf(x) < 11.0 and p.y > 0.3:
			_set_nokta.append(v[i])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c: PackedColorArray = ar[Mesh.ARRAY_COLOR]
	for i in v.size():
		st.set_color(c[i])
		st.add_vertex(v[i])
	for i: int in (ar[Mesh.ARRAY_INDEX] as PackedInt32Array):
		st.add_index(i)
	st.generate_normals()
	return st.commit()


func _set_ust(x: float, z: float) -> float:
	var y := _gy(x, z)
	for p in _set_nokta:
		if Vector2(p.x - x, p.z - z).length() < 0.3:
			y = maxf(y, p.y)
	return y - 0.04


## Osmanlı hatları: siperin önünde bir batarya, setin ardında iş başındaki askerler, ordugâhın ilk çadırları ve pazarın
## girişi (iki tezgâh, satıcı).
func _build_lines() -> void:
	var gy := Callable(self, "_gy")
	var d := Dressing.new(8120)
	var p := BATTERY + Vector3(0, _gy(BATTERY.x, BATTERY.z), 0)
	var yaw := atan2(p.x + GATE_X - (p.x + GATE_X) * 0.93, p.z - 15.0)
	if sur_yeni:
		# TAŞIMA-10: ova eğimli (v2 arazisi, ±0,6 m): bataryanın 8 × 10 m'lik döşemesi en alçak köşesine iner (tümseğe gömülür,
		# havada kalmaz)
		var bb := Basis(Vector3.UP, yaw)
		var en_dus := p.y
		for lx: float in [-4.0, 0.0, 4.0]:
			for lz: float in [-4.5, 0.5, 5.5]:
				var q := p + bb * Vector3(lx, 0.0, lz)
				en_dus = minf(en_dus, _gy(q.x, q.z))
		p.y = en_dus - 0.03
	d.at(p, yaw)
	# Bombard: kalas döşeme, kızaklı tunç namlu modeli, taş gülle yığını, barut fıçıları (kutu, silindir ve toptandı)
	var top_m := EsyaModel.acik() and EsyaModel.var_mi("esya_bombard_kizak") and EsyaModel.var_mi("esya_bombard_namlu")
	if top_m:
		for k in 12:
			var kk := fposmod(k * 0.37, 1.0)
			d.kalas(Vector3(3.6 + kk * 0.5, 0.08, 0.56), Vector3((kk - 0.5) * 0.2, 0.05, -2.9 + k * 0.62), SiegeField.WOOD.darkened(0.05 + 0.3 * kk), Vector3(0, (kk - 0.5) * 3.0, 0))
		d.esya_c("esya_bombard_namlu", Vector3(0, 0.54, -0.3), Vector3(1.34, 1.34, 5.2), Basis(Vector3.UP, PI), {"duz": true})
		d.esya_c("esya_bombard_kizak", Vector3(0, 0.06, 0.2), Vector3(6.0, 1.35, 2.1), Basis(Vector3.UP, -PI * 0.5), {"duz": true})
		d._sessiz = true
	d.box(Vector3(8.0, 0.05, 10.0), Vector3(0, 0.0, 0.5), Color("54462f"))
	d.box(Vector3(2.4, 0.5, 6.0), Vector3(0, 0.25, 0.2), Color("4e3620"))
	for k in 3:
		d.box(Vector3(2.9, 0.3, 0.4), Vector3(0, 0.12, -1.8 + k * 1.8), Color("3e2a1a"))
	d.cyl(0.6, 4.6, Vector3(0, 1.2, -0.3), Color("8c5e26"), Vector3(90, 0, 0), 12)
	d.cyl(0.71, 0.4, Vector3(0, 1.2, -2.6), Color("7a5020"), Vector3(90, 0, 0), 12)
	d.cyl(0.48, 0.08, Vector3(0, 1.2, -2.81), Color("15120f"), Vector3(90, 0, 0), 12)
	d.ball(0.36, Vector3(0, 1.2, 2.2), Color("7a5020"))
	d.box(Vector3(1.0, 0.4, 0.9), Vector3(0, 0.7, 1.6), Color("7a5634"))
	d._sessiz = false
	for gx: float in [-4.3, -3.0, -1.7, 1.7, 3.0, 4.3]:
		SiegeField.gabion(d, Vector3(gx, 0, -3.9), 0.64, 1.6, fmod(absf(gx) * 0.07, 0.15))
	for k in 10:
		var lay := 0 if k < 6 else (1 if k < 9 else 2)
		var idx := k if lay == 0 else (k - 6 if lay == 1 else 0)
		var gp := Vector3(3.0 + (idx % 3) * 0.6 + lay * 0.3, 0.3 + lay * 0.48, 1.4 + (idx / 3) * 0.6 + lay * 0.3)
		if not d.esya_c("esya_gulle", gp - Vector3(0, 0.3, 0), Vector3.ONE * 0.6, Basis(Vector3.UP, k * 1.1)):
			d.ball(0.3, gp, Color("8a8478"))
	for k in 3:
		if not d.esya_c("esya_barut_fici", Vector3(-3.4 + k * 0.72, 0, 2.4), Vector3(0.68, 0.84, 0.68), Basis(Vector3.UP, k * 2.0)):
			d.cyl(0.33, 0.8, Vector3(-3.4 + k * 0.72, 0.4, 2.4), Color("2e2a26"), Vector3.ZERO, 8)
	d.build(self)
	# Namlu ve kızak katı (oyuncu topun içinden yürüyordu)
	var govde := Props.solid(self, Vector3(1.9, 1.7, 6.0), p + Basis(Vector3.UP, yaw) * Vector3(0, 0.85, 0.2), Color.WHITE, Vector3(0, rad_to_deg(yaw), 0))
	govde.get_child(0).visible = false
	govde.set_meta("no_climb", true)
	# Topçu: topun yanında durur, geçen Tolga'ya bakar (elinde kova); halat saran yardımcısı
	var gunner := Soldier.new(Color("c98a3a"), "stand", "bork")
	gunner.position = p + Basis(Vector3.UP, yaw) * Vector3(-1.7, 0, 0.8)
	add_child(gunner)
	gunner.look_target = player
	gunner.give_tool("bucket")
	# Tokmakçı: namlunun ağzının önünde (mazgalın açıklığında), iki elle tokmağı namluya sürer
	var muzzle := p + Basis(Vector3.UP, yaw) * Vector3(0, 1.2, -2.81)
	var rammer := Soldier.new(Color("b3262d"), "stand", "azap")
	rammer.position = p + Basis(Vector3.UP, yaw) * Vector3(-0.6, 0, -3.6)
	add_child(rammer)
	Stage.face(rammer, muzzle)
	rammer.give_tool("rammer", {"aim": muzzle, "aim_world": true})
	# TAŞIMA-12: çömelen halatçı yer çağrısız (y elle): Stage.station yer çağrısıyla her 0,5 sn'de Stage.plant_feet'i
	# çalıştırır; "crouch" pozunun FK tabanı kökün 0,12–0,18 m altında, plant_feet kökü 0,18 m kaldırıyordu (iki sette de;
	# VISAUDIT float). Kök zeminde kalır, tabanları ayak IK'sı zemine koyar (dışarıdan kök yazılmayınca IK açık).
	var cr := BATTERY + Vector3(3.2, 0, 4.4)
	cr.y = _gy(cr.x, cr.z)
	Stage.station(self, "coil_rope", cr, Vector3(-1, 0, 0.2), {"person": false})
	if GameState.autotest:
		for t: float in [0.3, 2.0]:
			get_tree().create_timer(t, false).timeout.connect(_t12_ayak_gunluk.bind("Station_coil_rope"))
	# Setin ardında: kazı (siperi derinleştiren), kazan başında aşçı (ateşli), su içen, halat saran
	Stage.station(self, "dig", Vector3(-8.5, 0, 119.5), Vector3(0.6, 0, -1), {"ground": gy, "hat": "azap"})
	Stage.station(self, "stir_pot", Vector3(9.0, 0, 133.0), Vector3(-1, 0, 0), {"ground": gy, "fire": true})
	Stage.station(self, "drink", Vector3(-9.0, 0, 136.0), Vector3(1, 0, 0.2), {"ground": gy})
	Stage.station(self, "carry_sack", Vector3(-10.5, 0, 128.0), Vector3(0.3, 0, 1), {"ground": gy})
	# Çadırlar: koridorun iki yanında, ordugâhın ilk sıraları
	var tx: Array = []
	var tc: Array = []
	for i in 8:
		var sx := -1.0 if i % 2 == 0 else 1.0
		var x := sx * (19.0 + fmod(i * 2.3, 5.0))
		var z := 128.0 + i * 3.0
		tx.append(Scenery._t(Vector3(x, _gy(x, z) - 0.1, z), Vector3(0, i * 0.9, 0), Vector3.ONE * (2.0 + fmod(i * 0.37, 0.8))))
		tc.append([Color("d4c8aa"), Color("cbbd9c"), Color("bcad8c"), Color("ddd1b6")][i % 4])
	var cadir := false
	if GModel.acik() and GModel.var_mi("asker_cadiri2"):      # (sekizgen koniydi) gerçek asker çadırı, iki bez tonu
		var hd := GModel.gercek_hedef("asker_cadiri2", {"on": "+x", "kat": "kumas"})
		for k in 2:
			var xs: Array = []
			for i in range(k, tx.size(), 2):
				var u := 0.92 + 0.2 * fposmod(i * 0.37, 1.0)
				xs.append(Transform3D(Basis(Vector3.UP, i * 0.9 + PI).scaled(Vector3.ONE * u), (tx[i] as Transform3D).origin + Vector3(0, 0.05, 0)))
			if k == 1:
				hd = hd.duplicate()
				hd["ton"] = Color(0.9, 0.86, 0.78)
			cadir = not GModel.coklu(self, "asker_cadiri2", hd, xs, false).is_empty() or cadir
	if not cadir:
		Scenery.scatter(self, Scenery.tent_mesh(Color("7a3a2e")), tx, tc)
	preload("res://scripts/level/ordugah_onu.gd").cadir_katisi(self, tx, 0.8)
	preload("res://scripts/level/ordugah_onu.gd").kur(self, gy)      # siperle pazar arası: ateş başları, çatmalar, erzak
	_build_market()


## Pazarın girişi: Bölüm 9'un açıldığı yerin (CampDay._build_market, BYZ_SPAWN çevresi) aynısı. Ordugâh bölgesinin yerel
## koordinatı bu bölümde (−x, CAMP_Z0 − z)'ye düşer (iki bölge de sura bakar, yönleri ters): beş tezgâh aynı sırada,
## aynı tente renkleri ve mallar, "PAZAR" tabelası, meydanın kırmızı sancağı, pazar keçisi, mektup yazdıracak asker.
## Tolga'nın bittiği yer ve bakışı Bölüm 9'un ilk karesiyle aynı (BYZ_SPAWN, ordugâhın içine doğru).
func _camp(cx: float, cz: float, y := 0.0) -> Vector3:
	return Vector3(-cx, y, CAMP_Z0 - cz)


func _build_market() -> void:
	var awning := [Color("8a4a3a"), Color("56627a"), Color("a0804e"), Color("64704e"), Color("b8ab8e")]
	var dm := Dressing.new(748)
	dm.at(Vector3.ZERO, 0.0)
	var yeni: bool = Mutfak.acik() and EsyaModel.var_mi("esya_sepet") and GModel.var_mi("ordugah_tezgah")
	if yeni:      # ASCI 44: Bölüm 9'un pazarının aynısı (Mutfak.pazar), ordugâh yereli 180° dönük
		var pk := Node3D.new()
		pk.name = "Pazar"
		var py := _camp(0.0, 17.0)
		pk.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, _gy(py.x, py.z), CAMP_Z0))
		add_child(pk)
		Mutfak.pazar(pk, awning, true)
		Mutfak.tabela(pk, Vector3(0, 1.0, 16.28), "PAZAR", 180.0, -1.0)      # ordugâhtakiyle aynı yerde: orta tezgâhın üstünde
	for i in 5:
		var p := _camp(-8.0 + i * 4.0, 17.0)
		p.y = _gy(p.x, p.z)
		var tz := Props.solid(self, Vector3(2.4, 0.9, 1.2), p + Vector3(0, 0.45, 0), Color("7a5a38"))
		if yeni:
			tz.get_child(0).visible = false      # kutu yalnız çarpışma
			continue
		for k in 4:
			dm.cyl(0.04, 2.2, p + Vector3(1.1 - (k % 2) * 2.2, 1.1, 0.55 - (k / 2) * 1.1), Color("4a3020"), Vector3.ZERO, 4)
		dm.box(Vector3(2.8, 0.05, 1.8), p + Vector3(0, 2.2, -0.2), awning[i], Vector3(10, 0, 0))
		if Kit.has_food():
			var goods: Array = [["Apple", "Orange", "Apple_Green"], ["Eggplant", "Turnip", "Carrot"], ["Bread", "Bread_Slice"],
				["Fish", "Fish"], ["Jar_Large", "CookingPot", "FryingPan"]][i]
			if i < 2:
				var prng := RandomNumberGenerator.new()
				prng.seed = 60 + i
				Kit.produce(self, p + Vector3(0, 0.9, 0.15), 2.1, 0.8, prng, goods)
				continue
			for k in 10:
				var g: String = goods[k % goods.size()]
				var big := g in ["Jar_Large", "CookingPot", "FryingPan", "Fish", "Bread"]
				if big and k >= 5:
					continue
				Kit.food(self, g, p + Vector3(0.95 - (k % 5) * 0.47, 0.9, 0.35 - (k / 5) * 0.3), k * 1.7 + PI)
		else:
			for k in 5:
				Props.ball(self, 0.13, p + Vector3(0.9 - k * 0.45, 1.0, 0.2), [Color("e0a020"), Color("b3262d"), Color("6a8a3a"), Color("e8e0cc"), Color("c98a3a")][(k + i) % 5], Vector3.ONE, 6)
	dm.build(self)
	# "PAZAR" tabelası (iki yüzü yazılı) ve meydanın sancağı
	var sp := _camp(-2.5, 7.2)
	sp.y = _gy(sp.x, sp.z)
	if not yeni:
		Props.cyl(self, 0.05, 2.2, sp + Vector3(0, 1.1, 0), Color("4a3020"), Vector3.ZERO, 5)
		Props.box(self, Vector3(1.8, 0.45, 0.06), sp + Vector3(0, 2.0, 0), Color("c8a868"))
		preload("res://scripts/level/el_yazi.gd").tabela(self, "PAZAR", sp + Vector3(0, 2.0, -0.035), 36, Color("2a1a10"), Vector3(0, 180, 0), 1.6)
		preload("res://scripts/level/el_yazi.gd").tabela(self, "PAZAR", sp + Vector3(0, 2.0, 0.035), 36, Color("2a1a10"), Vector3.ZERO, 1.6)
	var fp := _camp(0.0, -4.0)
	fp.y = _gy(fp.x, fp.z)
	Props.cyl(self, 0.08, 7.0, fp + Vector3(0, 3.5, 0), Color("6a4c30"), Vector3.ZERO, 6)
	preload("res://scripts/world/ist/kumas.gd").bayrak(self, fp + Vector3(0, 6.85, -0.08), Vector3.FORWARD, 1.6, 1.05, Color("b3262d"), [], 8, "Sancak", 0.0, true)
	# Havlunun dayanacağı fıçı (Bölüm 9'daki yerinin aynısı)
	var fy := _camp(Towel.DAYAK_AT.x, Towel.DAYAK_AT.z)
	Mutfak.fici(self, Vector3(fy.x, _gy(fy.x, fy.z), fy.z), 200.0, Towel.DAYAK_FICI)
	# Pazarın keçisi (Bölüm 9'daki gibi tezgâhların arkasında dolaşır) ve mektup yazdıracak asker
	var mg := Goat.new()
	var gp := _camp(0.0, 11.0)
	mg.position = Vector3(gp.x, 0.0, gp.z)
	mg.bounds = Rect2(-7.0, CAMP_Z0 - 15.0, 14.0, 6.5)
	mg.zemin = Callable(self, "_gy")
	add_child(mg)
	var ls := Soldier.new(Color("3a6b3a"), "stand", "bork")
	ls.position = _camp(5.5, 12.0, _gy(-5.5, CAMP_Z0 - 12.0))
	ls.rotation.y = PI * 0.8 + PI
	add_child(ls)
	var otur := Props.solid(self, Vector3(0.5, 0.45, 0.5), ls.position + Vector3(-0.8, 0.22, -0.2), Color("8a6440"))
	if yeni and GModel.koy(self, "edirne_kutuk_tabure", ls.position + Vector3(-0.8, 0, -0.2), 205.0, {"ayak": Vector2(0.52, 0.52), "boy": 0.45, "kat": "ahsap"}) != null:
		otur.get_child(0).visible = false      # kütük tabure (Bölüm 9'daki gibi)


# ================================================================ havlu

## Sırık iki elde: kameranın çocuğu, eller sırığın iki noktasında (her karede izlenir), eldeki eşya cepte.
func _hold_towel(pole: Node3D = null) -> void:
	if is_instance_valid(_pole):
		return
	_pole = pole if pole != null else Towel.pole_model(0.07)
	Towel.set_sway(_pole, 0.07)
	_pole.set_meta("transient", true)       # Hud._held_audit: bölüm boyunca bilerek elde (sonda bırakılır)
	player.camera.add_child(_pole)
	_pole.position = POLE_UP_POS
	_pole.rotation_degrees = POLE_UP_ROT
	Props.strip_outlines(_pole)
	player.stow_hands(true)
	player.hold_both(Towel.LEFT_GRIP, Towel.RIGHT_GRIP, _pole)
	player.speed_mult = HIZ_HAVLU
	_towel_up = true


func _pose_towel(up: bool) -> void:
	if not is_instance_valid(_pole):
		return
	if _pole_tw and _pole_tw.is_valid():
		_pole_tw.kill()
	var t := 0.05 if Stage.fast() else 0.35
	_pole_tw = create_tween().set_parallel()
	_pole_tw.tween_property(_pole, "position", POLE_UP_POS if up else POLE_DOWN_POS, t).set_trans(Tween.TRANS_SINE)
	_pole_tw.tween_property(_pole, "rotation_degrees", POLE_UP_ROT if up else POLE_DOWN_ROT, t).set_trans(Tween.TRANS_SINE)
	Towel.set_sway(_pole, 0.07 if up else 0.02, 3.2 if up else 1.4)


## Sahnede (köprüde surdakilere bakarken, siperde sorguda) sırık omza yatar: bakışı kapatmaz; sayılmaz, uyarı getirmez
func _rest_towel(on: bool) -> void:
	if not is_instance_valid(_pole):
		return
	if not on:
		_pose_towel(_towel_up)
		return
	if _pole_tw and _pole_tw.is_valid():
		_pole_tw.kill()
	var t := 0.05 if Stage.fast() else 0.35
	_pole_tw = create_tween().set_parallel()
	_pole_tw.tween_property(_pole, "position", POLE_REST_POS, t).set_trans(Tween.TRANS_SINE)
	_pole_tw.tween_property(_pole, "rotation_degrees", POLE_REST_ROT, t).set_trans(Tween.TRANS_SINE)


func _set_towel(up: bool) -> void:
	if up == _towel_up or not is_instance_valid(_pole):
		return
	_towel_up = up
	if not up:
		_lowered += 1
	_pose_towel(up)
	Audio.sfx("bez", -4.5, lerpf(1.0, 1.1 if up else 0.9, 0.35))


## Havlu bırakılır: sırık eller üstündeyken ekranın altına iner, sonra eller bırakır, eşya cepten çıkar.
func _drop_towel() -> void:
	if not is_instance_valid(_pole):
		return
	var p := _pole
	_pole = null
	if _pole_tw and _pole_tw.is_valid():
		_pole_tw.kill()
	var tw := create_tween()
	tw.tween_property(p, "position", Vector3(0.2, -0.75, -0.4), 0.05 if Stage.fast() else 0.45).set_trans(Tween.TRANS_SINE)
	player.speed_mult = 1.0
	tw.tween_callback(func() -> void:
		player.release_both()
		player.stow_hands(false)
		player.show_remote(true)
		p.queue_free())
	Audio.sfx("bez", -3.5, 0.93)


## Rüzgâr: ölü bölgede ara ara esip sırığı yana yatırır. Karşı yana adım atan (A / D) doğrultur. Yatık kalan havlu
## görünmez: inmiş sayılır. İbre zincirdekiyle aynı (Bölüm 4b).
var _yatik := 0.0            # -1 (sol) … 1 (sağ)
var _esinti := 0.0           # süren esintinin yönü ve gücü
var _esinti_t := 0.0         # esintinin kalan süresi
var _esinti_ara := 3.5       # sıradaki esintiye kalan süre
var _esinti_no := 0
var _olcer: BalanceMeter


func _ruzgar_tick(delta: float) -> void:
	var acik := phase == "field" and _towel_up and not _busy and not player.frozen
	if not acik:
		_esinti_t = 0.0
		_esinti = 0.0
		_yatik = move_toward(_yatik, 0.0, delta * 1.5)
	elif _esinti_t > 0.0:
		_esinti_t -= delta
		if _esinti_t <= 0.0:
			_esinti = 0.0
			_esinti_ara = 7.0 + fposmod(_esinti_no * 2.7, 3.5)
			Towel.set_sway(_pole, 0.07)
	else:
		_esinti_ara -= delta
		# Koridorun kenarında esmez: düzeltmek için yana atılan adım kenardan taşırmasın
		if _esinti_ara <= 0.0 and absf(player.global_position.x) < 9.0 and player.global_position.z < HALT_Z - 4.0:
			_esinti_no += 1
			_esinti = 1.0 if _esinti_no % 2 == 1 else -1.0
			_esinti_t = 2.7
			Audio.sfx("esinti", -11.0, 0.82)
			Towel.set_sway(_pole, 0.13)
	if acik:
		var g := Input.get_axis("move_left", "move_right")
		if GameState.autotest:
			g = -signf(_yatik)
		_yatik += _esinti * 0.52 * delta
		if g * _yatik < 0.0:
			_yatik = move_toward(_yatik, 0.0, absf(g) * 1.15 * delta)
		elif _esinti == 0.0 and absf(_yatik) < 0.6:
			_yatik = move_toward(_yatik, 0.0, 0.2 * delta)
		_yatik = clampf(_yatik, -1.0, 1.0)
	if is_instance_valid(_pole) and _towel_up and not _busy and (_pole_tw == null or not _pole_tw.is_running()):
		_pole.rotation_degrees = POLE_UP_ROT + Vector3(0, 0, -50.0 * _yatik)
		_pole.position = POLE_UP_POS + Vector3(0.05 * _yatik, -0.04 * absf(_yatik), 0)
	var goster := acik and (_esinti != 0.0 or absf(_yatik) > 0.12)
	if goster and _olcer == null:
		_olcer = BalanceMeter.new()
		_olcer.show_keys = true
		_olcer.label_text = GameState.tr_pad("UI_HINT8Y_WIND")
		hud.add_child(_olcer)
		var vp := get_viewport().get_visible_rect().size
		_olcer.position = Vector2((vp.x - _olcer.size.x) / 2.0, vp.y * 0.24)
	if _olcer:
		_olcer.visible = goster
		_olcer.value = _yatik
		_olcer.ruzgar = _esinti * 0.8


func _towel_tick(delta: float) -> void:
	_ruzgar_tick(delta)
	var v := player.velocity
	# Eşik havlulu yürüyüşe göre (HareketHis'teki koşu ölçüsü): speed_mult 0,66'yken koşu 3,43 m/sn, sabit 3,6'ya hiç varmıyordu
	var running := _bot_running or (not player.frozen and Input.is_action_pressed("sprint") \
		and Vector2(v.x, v.z).length() > Player.WALK * player.hiz() + 0.4)
	_kosuyor = running
	_kalkti_t = maxf(0.0, _kalkti_t - delta)
	if running:
		_run_t += delta
		if _towel_up:
			_set_towel(false)
			_auto_down = true
		_auto_t = 0.0
	else:
		_run_t = 0.0
		if _auto_down and not _towel_up:
			# Koşu bitince kol kendiliğinden kalkar
			_auto_t += delta
			if _auto_t > 0.6:
				_auto_down = false
				_auto_t = 0.0
				_kalkti_t = 0.8
				_set_towel(true)
	# E konuşmayı da ilerletir: söz geçen basış (açık replik, telsiz zinciri, kilitli sahne ve hepsinin kapandığı kare)
	# havluyu İNDİRMEZ; kaldırma her zaman çalışır. Koşarken E bir şey yapmaz (kol zaten inik).
	if not player.frozen and not running and Input.is_action_just_pressed("interact") \
			and (not _towel_up or not (_sozde() or _sozdeydi or _kalkti_t > 0.0)):
		_auto_down = false
		_set_towel(not _towel_up)
	# Sahne sürerken oyuncu bir şey yapamaz: uyarı işlemez ("Dur orada!" sözün bitmesini beklerken yürür: işler)
	var sayilmaz := player.frozen or (_busy and not _dur_bekler)
	if sayilmaz:
		_run_t = 0.0
	_down_t = _down_t + delta if ((not _towel_up or absf(_yatik) > 0.72) and not running and not sayilmaz) else 0.0
	_warn_cd = maxf(0.0, _warn_cd - delta)
	if _warn_cd <= 0.0 and not sayilmaz:
		if running and _run_t > 0.35:
			_warn("run")
		elif _down_t > DOWN_GRACE:
			_warn("down")
		elif absf(player.global_position.x) > LANE_HALF:
			_warn("side")
	# İpucu yalnız havlu inikken (kaldır); yukarıdayken indirmeyi, koşudan sonra kendiliğinden kalkacakken basmayı önermez
	var pr := "" if _towel_up or running or _auto_down else GameState.tr_pad("UI_PROMPT8Y_RAISE")
	if pr != _prompt:
		_prompt = pr
		hud.set_prompt(pr)


## Ekranda E ile geçilen bir söz var ya da oyuncu kilitli
var _sozdeydi := false       # bir önceki karede (E'nin son sözü kapattığı karede söz artık açık görünmez)


func _sozde() -> bool:
	return player.frozen or hud.line_open or hud.chain_busy()


## Sinerji oyuncunun arkasında yanından yürür (Chicken.follow); burada yalnız yürünen yerde tutulur: hendek geçidinden
## (x ±3,5) taşıp hendeğin üstünde havada kalmasın, kapı ve peribolos duvarlarına girmesin; ayağı görünen zeminde.
func _move_lead() -> void:
	if not is_instance_valid(_lead):
		return
	var f := -player.camera.global_transform.basis.z if player.camera else Vector3.BACK
	f.y = 0.0
	f = f.normalized() if f.length() > 0.01 else Vector3.BACK
	var r := f.cross(Vector3.UP)        # sağ
	var walking := (not _busy or _dur_bekler or not player.frozen) and phase in ["peri", "gate", "out", "field", "lines"]
	var p := player.global_position + (f * 3.4 + r * 1.3 if walking else f * 1.4 + r * 0.9)
	_lead.global_transform = Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.z)), Vector3(p.x, player.global_position.y, p.z))


func _keep_sinerji() -> void:
	if not is_instance_valid(sinerji):
		return
	_move_lead()
	var p := sinerji.global_position
	var lim := 13.5
	if sur_yeni:
		if p.z < -3.0:
			lim = 8.0
		elif p.z < FIELD_Z - 0.4:
			lim = 2.0
	elif p.z < -4.0:
		lim = 8.0
	elif p.z < 14.5:
		lim = 3.0 if p.z > -4.6 and p.z < 0.0 else 5.5
	elif p.z < 36.6:
		lim = 2.7
	p.x = clampf(p.x, -lim, lim)
	p.z = minf(p.z, 151.0)
	p.y = _gy(p.x, p.z)
	sinerji.global_position = p


## Uyarı okunda tavuk ürker: bir an kanat çırpar
func _scare_sinerji() -> void:
	if not is_instance_valid(sinerji):
		return
	sinerji.flapping = true
	Audio.sfx_at("tavuk_urk", sinerji, -0.5)
	await _wait(1.2)
	if is_instance_valid(sinerji):
		sinerji.flapping = false


## Uyarı oku: ayağının bir adım önüne saplanır (surdan ya da siperden), o taraf bağırır, Tolga söylenir.
func _warn(reason: String) -> void:
	_warn_cd = WARN_GAP
	_warnings += 1
	var pp := player.global_position
	var fwd := -player.camera.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.BACK
	var side := fwd.cross(Vector3.UP)
	# Bakış yönünde 6 m önü, sırığın karşı yanı (altyazı kutusunun üstünde, ufka yakın). Oyuncu yürüyor/koşuyorsa ok
	# uçarken aldığı yol da eklenir: ok saplandığında yine ayağının 3-8 m önünde, bakışın içinde olur.
	var hv := Vector3(player.velocity.x, 0.0, player.velocity.z)
	var lead := hv * 0.8 if hv.dot(fwd) > 0.0 else Vector3.ZERO
	var from_wall := pp.z < 70.0
	# Oku görünen biri atar: surda _archers, siperde setin ardındaki iki er. Nişan alır, bırakır; ok onun yayından yay çizip gelir
	var okcu := _okcu_sec(from_wall)
	var src := okcu.global_position + Vector3(0, 1.45, 0) if okcu else pp + Vector3(0, 12.0, -14.0 if from_wall else 14.0)
	var ileri := minf(6.0, Vector2(src.x - pp.x, src.z - pp.z).length() * 0.55)
	var land := pp + fwd * ileri + lead.limit_length(4.0) + side * -1.4
	land.y = _gy(land.x, land.z)
	if okcu:
		_okcu_nisan(okcu)
	# "Bir dahaki ok uyarı olmaz": iki uyarıyı da harcayanın havlusu delinir
	if _warnings >= 3 and is_instance_valid(_pole):
		_havluyu_del(src)
	else:
		_shoot_arrow(src, land)
	_scare_sinerji()
	if _dur_bekler:
		_kurali_goster()      # ardından gelen söz "Dur orada!" (_halt_scene)
		return
	if reason == "side":
		# Kenarda havlu yukarıda: "Havlu yukarı!" yanlış olur (E'ye basan havluyu indiriyordu). Söz yalnız Tolga'nın yansız
		# şaşkınlığı; hedef işareti kısa süre koridorun içini gösterir
		_warn_lines([], WARN_TOLGA_KENAR, reason)
		_ortayi_goster(pp)
		return
	var line: Array = (WARN_WALL if from_wall else WARN_TRENCH)[1 if reason == "run" else 0]
	_warn_lines(line, WARN_TOLGA, reason)


func _okcu_sec(surdan: bool) -> Soldier:
	var l: Array[Soldier] = _archers if surdan else _siper_okcu
	return l[_warnings % l.size()] if not l.is_empty() else null


## Okçu yayını gerip Tolga'ya nişan alır; kural bozuldukça öyle kalır, düzelince indirir
var _nisan_no := {}


func _okcu_nisan(a: Soldier, sure := 3.5) -> void:
	a.look_target = player
	a.pose = "aim"
	var no: int = int(_nisan_no.get(a, 0)) + 1
	_nisan_no[a] = no
	await _wait(sure)
	while is_inside_tree() and phase in ["out", "field"] and (_kosuyor or _down_t > 0.0):
		await get_tree().process_frame
	if is_instance_valid(a) and _nisan_no.get(a, 0) == no:
		_yay_indir(a)


## Ok havludan geçer: bezde delik kalır, sırık elde sarsılır, ok ardındaki toprağa saplanır
var _delik := 0


func _havluyu_del(src: Vector3) -> void:
	var bez := (_pole.get_meta("cloth") as Node3D).to_global(Vector3(Towel.CLOTH_W * 0.5, -Towel.CLOTH_H * 0.5, 0))
	var yon := (bez - src).normalized()
	var son := bez + yon * 4.0
	for k in 40:
		if son.y <= _gy(son.x, son.z) or bez.distance_to(son) > 30.0:
			break
		son += yon * 0.8 + Vector3(0, -0.03 * k, 0)
	son.y = _gy(son.x, son.z)
	await _shoot_arrow(src, bez, false)
	if is_instance_valid(_pole):
		_delik = mini(_delik + 1, Towel.DELIK_YER.size())
		Towel.delik_ac(_pole, _delik)
		Audio.sfx("yirt", 4.5, 0.90)
		_yatik = clampf(_yatik + (0.4 if _yatik >= 0.0 else -0.4), -0.7, 0.7)
		player.shake(0.4)
	_shoot_arrow(bez, son)


## cevap: Tolga'nın söyleyebilecekleri. Hangisi olacağı söylenirken seçilir, her biri bir kez duyulur, bitince Tolga susar (kenar
## ile koşu ayrı sayaçtan seçiyordu: aynı söz altı saniye arayla iki kez geliyordu).
func _warn_lines(line: Array, cevap: Array, reason: String) -> void:
	# Telsiz ya da Tolga'nın hikâye yorumu (keçi vb.) sürüyorsa uyarı SÖZÜ bitmesini bekler (ok yine anında saplanır);
	# eskiden interrupt=true repliği ortasında kesiyordu. O sırada nedeni soldaki hedef yazısı anlatır (kural orada yazılı).
	var no := _warnings
	var bekledi := 0.0
	if _soz_dolu():
		_kurali_goster()
	while _soz_dolu():
		await get_tree().process_frame
		if not get_tree().paused:
			bekledi += get_process_delta_time()
	# Beklerken yeni ok geldiyse söz onundur; oyuncu çoktan düzeldiyse ("Yavaşla!" yürüyene) bayat uyarı söylenmez
	if not (phase in ["out", "field"]) or _busy or no != _warnings or (bekledi > 1.0 and not _bozuyor(reason)):
		return
	if not line.is_empty():
		hud.bark(line[0], line[1], 3.6, true)
	await _wait(1.6)
	if phase in ["out", "field"] and not _busy and no == _warnings:      # "Dur orada!" sırasındaysa Tolga'nın cevabı onu 8 sn geciktirmesin
		hud.bark_sec("SPK_TOLGA", cevap, 3.6, false, {"sirayla": true, "bir_kez": true})


## Ovada uyarı sözünün kesmemesi gereken bir söz sürüyor: telsiz ya da Tolga'nın hikâye yorumu
func _soz_dolu() -> bool:
	return phase in ["out", "field"] and (hud.chain_busy() or hud.line_open or (_yorum_left > 0.0 and hud.is_talking()))


## Uyarının nedeni hâlâ sürüyor mu
func _bozuyor(reason: String) -> bool:
	match reason:
		"run":
			return _kosuyor
		"down":
			return not _towel_up or absf(_yatik) > 0.72
	return absf(player.global_position.x) > LANE_HALF


## Ok geldi ama söz henüz söylenemiyor: hedef yazısı ("Havlu yukarıda, koşmak yok") iki kez altın rengi parlar
func _kurali_goster() -> void:
	var kutu: Control = hud._objective_box
	var tw := create_tween()
	for k in 2:
		tw.tween_property(kutu, "modulate:b", 0.25, 0.18)
		tw.parallel().tween_property(kutu, "modulate:g", 0.78, 0.18)
		tw.tween_property(kutu, "modulate:b", 1.0, 0.45).set_delay(0.35)
		tw.parallel().tween_property(kutu, "modulate:g", 1.0, 0.45).set_delay(0.35)


## Kenar uyarısı: hedef işareti 4 sn oyuncunun biraz ilerisinde, koridorun içinde durur; sonra yine sipere döner
func _ortayi_goster(pp: Vector3) -> void:
	hud.set_objective(tr("UI_OBJ8Y_FIELD"), _yer(signf(pp.x) * 8.0, minf(pp.z + 5.0, 101.0)))
	await _wait(4.0)
	if phase in ["out", "field"]:
		_yol_hedefi()


## Hedef işareti sıradaki geçilecek yeri gösterir: köprünün sonu, üç perdenin açıklığı, siperin geçidi. (Dümdüz karşıyı
## gösteriyordu; yol üç sıra perdeyle kapalı, açıklıklar sağda, solda, sağda.)
func _yol_hedefi() -> void:
	hud.set_objective(tr("UI_OBJ8Y_FIELD"), _siradaki_yer, 0.0)


## İşaret geçidin eşiğinde değil bir buçuk adım ötesinde durur: dibinde sönüyor, oyuncu açıklıkta ne yapacağını bilmeden
## duruyordu (sıradaki yer ancak işaretin 0,9 m ötesinde yazılıyordu)
func _siradaki_yer() -> Vector3:
	var pz := player.global_position.z
	if pz < BRIDGE_Z + 1.0:
		return _yer(0.0, FIELD_Z + 1.5)
	for i in 3:
		if pz < (PATH[i] as Vector3).z + 0.6:
			return _yer((PATH[i] as Vector3).x * 0.94, (PATH[i] as Vector3).z + 1.6)
	return _yer(0.0, TRENCH_Z + 1.8)


## saplan false: ok hedefinde durmaz, geçer (havlu)
func _shoot_arrow(from: Vector3, to: Vector3, saplan := true) -> void:
	var a := MeshInstance3D.new()
	a.mesh = Assault.arrow_mesh()
	a.material_override = Scenery._vc_mat()
	add_child(a)
	a.scale = Vector3.ONE * 1.7
	var dir := (to - from).normalized()
	# Okun ucu yerel +Z'de: ok gidiş yönüne bakar; saplanınca ucu toprağın içinde
	a.global_transform = Transform3D(Basis.looking_at(-dir, Vector3.UP), from)
	var rest := to - dir * 0.28
	Audio.sfx("ok_gec", -5.5, 1.10)
	if Stage.fast():
		a.global_position = rest
	else:
		# Yayın kendisi görünür: yükselir, tepeden iner, burnu gidişe bakar
		var uz := from.distance_to(to)
		var kavis := clampf(uz * 0.2, 0.0, 7.0) if saplan and uz > 5.0 else 0.0
		var son := {"p": from}
		var tw := create_tween()
		tw.tween_method(func(f: float) -> void:
			var p := from.lerp(rest, f) + Vector3(0, sin(f * PI) * kavis, 0)
			var d: Vector3 = p - (son["p"] as Vector3)
			if d.length() > 0.02:
				a.global_transform = Transform3D(Basis.looking_at(-d.normalized(), Vector3.UP).scaled(Vector3.ONE * 1.7), p)
			son["p"] = p, 0.0, 1.0, clampf(uz / 40.0, 0.3, 1.0) if saplan else clampf(uz / 48.0, 0.3, 0.9))
		await tw.finished
	if not saplan:
		a.queue_free()
		return
	Audio.sfx("ok_yer", -18.0, 1.21)
	_dust(to)
	# Saplanan ok titrer, sonra durur
	var r0 := a.rotation.x
	var qt := create_tween()
	for k in 5:
		var amp := deg_to_rad(5.0) * (1.0 - k / 5.0) * (1.0 if k % 2 == 0 else -1.0)
		qt.tween_property(a, "rotation:x", r0 + amp, 0.06)
	qt.tween_property(a, "rotation:x", r0, 0.06)
	_cshot("ok_%d" % _warnings)


## Saplanan okun tozu: küçük, yarı saydam, çabuk dağılan birkaç zerre (ok seçilsin; Vfx.dust bu yakınlıkta ekranı örtüyordu)
func _dust(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	q.material = Vfx._soft_mat(Color(0.74, 0.64, 0.5, 0.42))
	q.material.billboard_keep_scale = true      # doğmamış parçacık görünmez (_soft_mat)
	p.mesh = q
	p.one_shot = true
	p.amount = 10
	p.lifetime = 0.55
	p.explosiveness = 0.9
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.0
	p.gravity = Vector3(0, -1.2, 0)
	p.emitting = false      # yeri verilmeden ilk patlama (0,0,0)'dan çıkmasın
	add_child(p)
	p.global_position = at + Vector3(0, 0.05, 0)
	p.emitting = true
	get_tree().create_timer(1.2, false).timeout.connect(p.queue_free)


# ================================================================ ana akış

func _run() -> void:
	_t_start = Time.get_ticks_msec()
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH8Y_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH8Y_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	player.global_position = START + Vector3(0, 0.05, 0)
	player.face(NIKO_AT + Vector3(0, 1.5, 0))
	if _deported:
		player.sit_view(true)
	if GameState.flags.get("sinerji", false):
		sinerji = Chicken.new()
		add_child(sinerji)
		sinerji.process_priority = -10      # önce tavuk yürür, sonra bölüm onu koridorda ve zeminde tutar (_keep_sinerji)
		sinerji.global_position = player.global_position + Vector3(0.8, 0, 1.0)
		sinerji.global_position.y = _gy(sinerji.global_position.x, sinerji.global_position.z)
		_lead = Node3D.new()
		add_child(_lead)
		_move_lead()
		sinerji.follow = _lead
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# Sırık ele geçince yola çıkılır; kalan sözler Niko'yla kapıya yürürken söylenir (30 sn yerinde dinleniyordu)
	var yol: Array = []
	if _deported:
		await _say("SPK_NIKO", "D8Y_NIKO_DEP")
		player.sit_view(false)
		await _t("D8Y_T_DEP")
		await _offer_towel()
		await _say("SPK_NIKO", "D8Y_NIKO_DEP_TOWEL")
		await _take_towel()
		yol.append(["SPK_TOLGA", "D8Y_T_DEP_TOWEL"])
	else:
		await _offer_towel()
		await _say("SPK_NIKO", "D8Y_NIKO_1")
		await _take_towel()
		yol.append(["SPK_TOLGA", "D8Y_T_TOWEL"])
		yol.append(["SPK_NIKO", "D8Y_NIKO_TOWEL"])
		if GameState.flags.get("letter_opened", false):
			yol.append(["SPK_NIKO", "D8Y_NIKO_OPENED"])
			yol.append(["SPK_TOLGA", "D8Y_T_OPENED"])
		else:
			yol.append(["SPK_NIKO", "D8Y_NIKO_LETTER"])
			yol.append(["SPK_TOLGA", "D8Y_T_LETTER"])
	if is_instance_valid(sinerji):
		# "Sınır dışı edilen bir tek sen değilsin" yalnız 6b.3'te doğru; öbür yolda nötr söz
		yol.append(["SPK_NIKO", "D8Y_NIKO_SINERJI" if _deported else "D8Y_NIKO_SINERJI_N"])
	GameState.meet("niko")
	# Niko önden dış sur kapısına yürür; Tolga peşinden
	Stage.walk_on_ground(niko, NIKO_GATE, Callable(self, "_gy"), 1.6, Vector3(0, 0, 13.0))
	phase = "peri"
	hud.set_objective(tr("UI_OBJ8Y_GATE"), Vector3(0, 1.6, GATE_Z - 1.25))
	player.frozen = false
	hud.soz_akisi(yol, {"konusan": niko, "menzil": 9.0})
	if GameState.autotest:
		await hud.soz_bitsin()
		_auto()
	while _outcome == "":
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame
	await _end_chapter()


## Niko sırığı baştan elinde tutar (sağ önkolunda, mızrak gibi dik); uzatırken kolu Tolga'ya doğru gelir (Stage.grip_hold),
## sırık onun elinden Tolga'nın iki eline süzülür ve orada iki elle tutulan sırık olur (aynı nesne, aynı duruş).
var _niko_pole: Node3D
var _niko_arm0: Array = []


func _niko_pole_on() -> void:
	# İskeletin (Rig) sağ önkolu: uzanırken (grip_hold) kol onu taşır; eski _elbow_r düğümü kolla gitmiyordu
	var rg := Handover.rig_of(niko)
	if rg == null or rg.elbow_r == null:
		niko.ready.connect(_niko_pole_on, CONNECT_ONE_SHOT)
		return
	_niko_pole = Towel.pole_model(0.06)
	rg.elbow_r.add_child(_niko_pole)
	_niko_pole.position = Vector3(0, -0.3, 0.08)
	_niko_pole.rotation_degrees = Vector3(0, 0, -7)
	niko.set_meta("armed", true)


func _offer_towel() -> void:
	player.face(niko.global_position + Vector3(0, 1.3, 0))
	player.show_remote(false)        # sağ el boşalır: sırığı alacak
	var to := player.global_position - niko.global_position
	to.y = 0.0
	var pt := niko.global_position + to.normalized() * 0.7 + Vector3(0, 1.25, 0)
	# Sırığı tutan SAĞ kol uzanır (grip_hold tek noktada yakın eli seçiyordu: sırıksız kol uzanıyordu)
	var rg := Handover.rig_of(niko)
	if rg and rg.arm_r and rg.elbow_r:
		rg.lock += 1
		_niko_arm0 = [rg.arm_r.rotation, rg.elbow_r.rotation]
		Rig.reach(rg.arm_r, rg.elbow_r, pt, Vector3.DOWN + niko.global_transform.basis.x * 0.6)
		var r1: Vector3 = rg.arm_r.rotation
		var e1: Vector3 = rg.elbow_r.rotation
		rg.arm_r.rotation = _niko_arm0[0]
		rg.elbow_r.rotation = _niko_arm0[1]
		var at := create_tween().set_parallel()
		at.tween_property(rg.arm_r, "rotation", r1, 0.35).set_trans(Tween.TRANS_SINE)
		at.tween_property(rg.elbow_r, "rotation", e1, 0.35)
		await at.finished
		# Kol uzanınca sırık elde dik kalır (önkolla yatmasın), tepesi hafifçe Tolga'ya eğik
		if is_instance_valid(_niko_pole):
			var yaw := atan2(to.x, to.z)
			_niko_pole.global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, deg_to_rad(10.0))
	# Uzatma görünür olsun (otomatik testte de: replik karesi bu duruşu yakalar)
	await get_tree().create_timer(0.45, false).timeout
	_cshot("verme_1_uzatir")


func _take_towel() -> void:
	var pole := _niko_pole
	_niko_pole = null
	if not is_instance_valid(pole):
		_hold_towel()
		return
	var gt := pole.global_transform
	pole.get_parent().remove_child(pole)
	add_child(pole)
	pole.global_transform = gt
	var dest := player.camera.global_transform * Transform3D(Basis.from_euler(POLE_UP_ROT * PI / 180.0), POLE_UP_POS)
	Audio.sfx("bez", -2.5, 1.04)
	var tw := create_tween()
	tw.tween_property(pole, "global_transform", dest, 0.45).set_trans(Tween.TRANS_SINE)
	player.hand_gesture("reach", 0.5)
	_cshot("verme_2_gecis", 0.2)
	await tw.finished
	var rg := Handover.rig_of(niko)
	if rg and not _niko_arm0.is_empty():
		var bt := create_tween().set_parallel()
		bt.tween_property(rg.arm_r, "rotation", _niko_arm0[0], 0.3)
		bt.tween_property(rg.elbow_r, "rotation", _niko_arm0[1], 0.3)
		bt.chain().tween_callback(func() -> void: rg.lock = maxi(0, rg.lock - 1))
		_niko_arm0 = []
	niko.remove_meta("armed")
	pole.get_parent().remove_child(pole)
	_hold_towel(pole)


func _process(delta: float) -> void:
	if hud == null or player == null or GameState.shots_dir != "":
		return
	_keep_sinerji()
	var pz := player.global_position.z
	match phase:
		"peri":
			if not _busy and pz > GATE_TRIGGER_Z and not hud.chain_busy():      # yoldaki sözler bitmeden kapı sahnesi başlamaz
				_gate_scene()
		"gate":
			# Geçidi nöbetçi ile Niko tutar: kapı açılana dek sürgünün ve savrulan kanatların yoluna girilmez
			if pz > GUARD_AT.z - 0.75:
				player.global_position.z = GUARD_AT.z - 0.75
				player.velocity.z = minf(player.velocity.z, 0.0)
		"out":
			_towel_tick(delta)      # kural kapıdan çıkınca başlar: Niko "koşma" dedi, rampada koşana kimse bir şey demiyordu
			if not _busy and pz > BRIDGE_Z and not _fired.has("bridge"):
				_bridge_scene()
			elif not _busy and pz > FIELD_Z and _fired.has("bridge"):
				_start_field()
		"field":
			_towel_tick(delta)
			_events(pz, delta)
			if not _busy and pz > HALT_Z and not _fired.has("halt"):
				_halt_scene()
			if _fired.has("halt") and not _busy and pz > 97.0:
				_siper_sorusu()
			if not _busy and pz > TRENCH_Z:
				_trench()
		"lines":
			# 0.99.126: Hasan pazara varmadan son sahne başlamaz (oyuncu donup beklemesin, serbest yürür)
			# Hasan'ın sözü de biter: oyuncu donup dinlemez, pazarda gezinir
			if not _busy and pz > END_Z and not _hasan_walking and not hud.chain_busy() and not hud.is_talking():
				_finale()
	_sozdeydi = _sozde()


# ---------------------------------------------------------------- dış sur kapısı

## Oyuncu serbesttir (31 sn donuk dinliyordu): gezinir, nöbetçiye ve kapıya bakar. Kural sözü ("havluyu indirme, koşma")
## nöbetçi sürgüyü kaldırırken söylenir, vedalaşma kapıdan çıkarken. Oklar ancak kural duyulunca işler (phase "out").
func _gate_scene() -> void:
	_busy = true
	phase = "gate"
	hud.set_objective(tr("UI_OBJ_LISTEN_TO") % tr("SPK_NIKO"), niko, 1.9)
	await Stage.settle(niko)
	guard.look_target = player
	_rest_towel(true)        # sırık omza: nöbetçiyi ve kapıyı kendi kolu örtmesin
	var ayar := {"konusan": niko, "menzil": 11.0, "birakilmaz": true}
	await hud.soz_akisi([["SPK_NIKO", "D8Y_NIKO_GATE"], ["SPK_CITY_GUARD", "D8Y_GUARD_GATE"], ["SPK_NIKO", "D8Y_NIKO_GATE2"]], ayar)
	var acildi := [false]
	var ac := func() -> void:
		await _open_gate()
		acildi[0] = true
	ac.call()
	await hud.soz_akisi([["SPK_NIKO", "D8Y_NIKO_RULES"]], ayar)
	while is_inside_tree() and not acildi[0]:
		await get_tree().process_frame
	_rest_towel(false)
	for a: Soldier in _archers:
		a.look_target = player
	phase = "out"
	_warn_cd = 1.5
	_yol_hedefi()
	_kapiyi_kapat()
	hud.soz_akisi([["SPK_TOLGA", "D8Y_T_BYE"], ["SPK_NIKO", "D8Y_NIKO_BYE"]])      # menzilsiz: köprüye varan oyuncu sözü bekletmesin
	_busy = false


## Tolga eşiği geçince nöbetçi ile Niko kanatları iter, sürgü ardından sürülür: kuşatmada düşmana bakan kapı açık kalmaz,
## "Hayır, geri gelmiyor". Geçiş katılaşır.
func _kapiyi_kapat() -> void:
	while is_inside_tree() and player.global_position.z < GATE_Z + 3.4:
		await get_tree().process_frame
	if not is_inside_tree() or phase in ["lines", "done"]:
		return
	niko.look_target = null
	guard.look_target = null
	var gy := Callable(self, "_gy")
	if not Stage.fast():
		Stage.walk_on_ground(niko, _kanat_yeri(1.0, 112.0), gy, 2.6)
		await Stage.walk_on_ground(guard, _kanat_yeri(-1.0, 112.0), gy, 2.6)
	# Kanatlar yalnız Tolga dışarıdayken kapanır, dönerse geri açılır (iki surun arasında kapalı kalıyordu)
	var kapi := Kapanis.kur(self, Vector3(0, 0, GATE_Z), {
		"pay": 1.4, "sure": 2.0, "kati": Vector3(HINGE_X * 2.0, 3.6, 0.4), "kati_yer": Vector3(0, 1.7, 0),
		"surer": func() -> bool: return not phase in ["lines", "done"],
		"uygula": func(e: float) -> void:
			var a := lerpf(95.0, 0.0, e)
			_set_leaves(a)
			guard.global_position = _kanat_yeri(-1.0, a + 17.0)
			niko.global_position = _kanat_yeri(1.0, a + 17.0)})
	if not await kapi.bitti:
		return
	_kapi_kapandi = true
	await _wait(0.2)      # sürgü yuvasına
	_bar.position = BAR_AT
	_bar.rotation = Vector3.ZERO


var _kapi_kapandi := false
var _kapi_hata := ""


## Kanadın iç yüzünde, menteşeden LEAF_R ötede duran kişinin yeri (yan: -1 sol kanat, 1 sağ kanat)
func _kanat_yeri(yan: float, aci: float) -> Vector3:
	var h := (_leaf_l if yan < 0.0 else _leaf_r).global_position
	var a := deg_to_rad(aci)
	var x := h.x - yan * LEAF_R * cos(a)
	var z := h.z - LEAF_R * sin(a)
	return Vector3(x, _gy(x, z), z)


## Nöbetçi sürgüye yürür, kaldırır ve kenara yere bırakır; kapının ortasına geçip iki kanadı kendine doğru çeker, sonra
## yan çekilip Tolga'ya döner. İş boyunca oyuncuya bakmaz (look_target bırakılır): sürgüye, yürüdüğü yöne, kapıya döner.
func _open_gate() -> void:
	var gy := Callable(self, "_gy")
	guard.look_target = null
	var dik := guard.global_position + Vector3(0.6, 0.0, 0.1)
	dik.y = _gy(dik.x, dik.z)
	var spear := MizrakDik.kur(guard, player, {"yer": dik, "egim": -4.0, "gom": 0.0, "sure": _d(0.3)})        # iki eli işte: mızrağı yanına diker (elde kalırsa kapıdan/sürgüden geçiyordu)
	await Stage.walk_on_ground(guard, GUARD_BAR, gy, 1.6, BAR_AT)
	# İki elle sürgüyü yuvalarından kaldırır (eller sürgüde), sürgüyü taşıyarak kulenin dibine götürür, dikine yaslar
	# Eller sürgünün kendi yerelinde (Stage.grip_hold her karede izler): kaldırırken ve taşırken sürgüde kalır
	var el: Array = [Vector3(-1.25, 0.0, -0.1), Vector3(-0.55, 0.0, -0.1)]
	Stage.grip_hold(guard, _bar, el, -1.0, 0.1,
			{"r": 0.1, "normal": Vector3.UP, "kay": Vector3(0, 0, 0.1)})
	await _wait(0.35)
	Audio.sfx("surgu", 0.5, 1.07)
	var lift := create_tween()
	lift.tween_property(_bar, "position", BAR_AT + Vector3(0, 0.3, -0.25), _d(0.4)).set_trans(Tween.TRANS_SINE)
	await lift.finished
	var walk_t := _d(1.4)
	var carry := create_tween().set_parallel()
	if SURGU_TASI:
		carry.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)      # kol çözümünden önce
		# G38: gövdesi sürgüye dönük geri geri gider, eller dikilen kirişten aşağı kayar (yürüdüğü yöne dönüyor, sürgü
		# arkasında kalıyor, kolları sırtından geriye bükülüyordu)
		var p0 := _bar.position
		var q0 := _bar.quaternion
		var q1 := Quaternion(Basis.from_euler(Vector3(deg_to_rad(10.0), 0.0, PI * 0.5)))
		guard.set_meta("no_turn", true)
		guard.set_meta("walk_back", true)
		carry.tween_method(func(k: float) -> void:
			var s := smoothstep(0.0, 1.0, k)
			var p := p0.lerp(BAR_DOWN, s)
			p.y = maxf(p.y, BAR_L * 0.4924 * sin(s * PI * 0.5) - 0.04)      # dikilirken alt ucu toprağa girmesin
			_bar.position = p
			_bar.quaternion = q0.slerp(q1, s)
			el[0] = Vector3(lerpf(-1.25, (1.05 - BAR_DOWN.y) / 0.985, s), 0.0, -0.1)      # dikilince 1,05 ve 1,5 m'de
			el[1] = Vector3(lerpf(-0.55, (1.5 - BAR_DOWN.y) / 0.985, s), 0.0, -0.1)
			var m := _bar.to_global(((el[0] as Vector3) + (el[1] as Vector3)) * 0.5)
			var gx := m.x + 0.22 * s
			guard.global_position = Vector3(gx, _gy(gx, m.z - 0.5), m.z - 0.5), 0.0, 1.0, walk_t)
	else:
		carry.tween_property(guard, "global_position", Vector3(GUARD_DROP.x, _gy(GUARD_DROP.x, GUARD_DROP.z), GUARD_DROP.z), walk_t)
		carry.tween_property(_bar, "position", BAR_DOWN, walk_t).set_trans(Tween.TRANS_SINE)
		carry.tween_property(_bar, "rotation_degrees", Vector3(10, 0, 90), walk_t).set_trans(Tween.TRANS_SINE)
	guard.set_meta("stage_walk", true)
	await carry.finished
	guard.remove_meta("stage_walk")
	if SURGU_TASI:
		_bar.rotation_degrees = Vector3(10, 0, 90)
		guard.remove_meta("no_turn")
		guard.remove_meta("walk_back")
	Stage.grip_release(guard)
	Audio.sfx("kapi_kapan", -17.5, 0.93)
	# Sol kanadın tutamağına yürür (kanada dönük), iki elle kendine çeker, kanat savrulurken önünden çekilip yerine döner.
	# Toplam süre özgün sahneyle (GUARD_AT'a yürüyüş + kanat açma) aynı: yürüyüş, çekme ve çekilme hepsi tek zincirde.
	if not Stage.fast():      # sağ kanadı Niko çeker (kendi kendine açılıyordu)
		niko.look_target = null
		Stage.walk_on_ground(niko, _kanat_yeri(1.0, 18.0), gy, 1.7, _leaf_r.to_global(Vector3(-LEAF_R, 1.3, -0.15)))
	await Stage.walk_on_ground(guard, _leaf_pt(18.0, LEAF_R), gy, 2.2, _leaf_l.to_global(Vector3(LEAF_R, 1.3, -0.15)))
	if not Stage.fast():
		await Stage.settle(niko)
	await _pull_leaves()
	if spear:
		spear.al()
	guard.look_target = player


## Sol kanadın menteşeden `r` metre ötesinde, kanat doğrultusundan `ang` derece "ilerisinde" (kanadın savrulduğu yönde) zemin noktası.
func _leaf_pt(ang: float, r: float) -> Vector3:
	var a := deg_to_rad(ang)
	var h := _leaf_l.global_position
	var x := h.x + r * cos(a)
	var z := h.z - r * sin(a)
	return Vector3(x, _gy(x, z), z)


func _set_leaves(deg: float) -> void:
	_leaf_l.rotation.y = deg_to_rad(deg)
	_leaf_r.rotation.y = -deg_to_rad(deg)


## Nöbetçi sol kanadın tutamağını iki eliyle tutar, ~35 dereceye kadar kendine çeker (geri geri adım atarak, gövdesi kanada dönük);
## sonra bırakır, kanat savrulurken önünden çekilip GUARD_AT'a gider (kanat süpürme alanından önce çıkar: gövdeye girmez).
func _pull_leaves() -> void:
	var rg := guard.rig
	Stage.work_begin(guard, _leaf_l.to_global(Vector3(LEAF_R, 1.3, -0.15)))      # gövde kanada dönük kalır
	guard.set_meta("no_turn", true)         # geri geri yürürken yürüdüğü yöne dönmesin
	guard.set_meta("walk_back", true)
	if rg:
		rg.lock += 1
	Audio.sfx("door_open", -6.0, 0.8)
	Audio.sfx("kapi_ahsap", -4.0, 0.90)
	if Stage.fast():
		# Hızlı testte kare sıçraması: nöbetçi kanadın içinden "geçmesin" diye önce yerine, sonra kanatlar açılır
		var g0 := Vector3(GUARD_AT.x, _gy(GUARD_AT.x, GUARD_AT.z), GUARD_AT.z)
		guard.global_position = g0
		_set_leaves(95.0)
		if rg:
			rg.lock = maxi(0, rg.lock - 1)
		guard.remove_meta("walk_back")
		guard.remove_meta("no_turn")
		Stage.work_end(guard)
		Stage.face(guard, Vector3(0, 0, 8.0))
		return
	var hand_a := Vector3(LEAF_R - 0.12, 1.3, -0.15)
	var hand_b := Vector3(LEAF_R + 0.12, 1.15, -0.15)
	var tut := {}
	if _tutamak_z < 0.0:
		hand_a = Vector3(LEAF_R, TUTAMAK_Y + 0.085, _tutamak_z)
		hand_b = Vector3(LEAF_R, TUTAMAK_Y - 0.085, _tutamak_z)
		tut = {"eksen": Vector3.UP, "r": 0.0145}
	var nrg := Handover.rig_of(niko)
	Stage.work_begin(niko, _leaf_r.to_global(Vector3(-LEAF_R, 1.3, -0.15)))
	niko.set_meta("no_turn", true)
	niko.set_meta("walk_back", true)
	if nrg:
		nrg.lock += 1
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if not is_instance_valid(guard):
			return
		var e := sin(k * PI * 0.5)
		_set_leaves(35.0 * e)
		niko.global_position = _kanat_yeri(1.0, 35.0 * e + 18.0)
		niko.work_at = _leaf_r.to_global(Vector3(-LEAF_R, 1.3, -0.15))
		Stage.grip(niko, null, [_leaf_r.to_global(hand_a * Vector3(-1, 1, 1)), _leaf_r.to_global(hand_b * Vector3(-1, 1, 1))], tut)
		var gp := _leaf_pt(35.0 * e + 18.0, LEAF_R)
		guard.global_position = gp
		guard.work_at = _leaf_l.to_global(Vector3(LEAF_R, 1.3, -0.15))
		Stage.grip(guard, null, [_leaf_l.to_global(hand_a), _leaf_l.to_global(hand_b)], tut), 0.0, 1.0, _d(0.8))
	await tw.finished
	if rg:
		rg.lock = maxi(0, rg.lock - 1)
	if nrg:
		nrg.lock = maxi(0, nrg.lock - 1)
	var nfrom := niko.global_position
	# Bırakır; kanat savrulurken kendisi GUARD_AT'a çekilir (yarıçapı kanat ucundan büyüyene dek kanadın önünde kalır)
	var from := guard.global_position
	var gy := Callable(self, "_gy")
	var to := Vector3(GUARD_AT.x, float(gy.call(GUARD_AT.x, GUARD_AT.z)), GUARD_AT.z)
	var tw2 := create_tween()
	tw2.tween_method(func(k: float) -> void:
		if not is_instance_valid(guard):
			return
		_set_leaves(35.0 + 60.0 * k * k)
		var q := from.lerp(to, k)
		guard.global_position = Vector3(q.x, float(gy.call(q.x, q.z)), q.z)
		var nq := nfrom.lerp(NIKO_GATE, k)
		niko.global_position = Vector3(nq.x, float(gy.call(nq.x, nq.z)), nq.z), 0.0, 1.0, _d(1.2))
	await tw2.finished
	_set_leaves(95.0)
	for k: Node3D in [guard, niko]:
		k.remove_meta("walk_back")
		k.remove_meta("no_turn")
		Stage.work_end(k)
	Stage.face(guard, Vector3(0, 0, 8.0))
	niko.look_target = player


# ---------------------------------------------------------------- hendek köprüsü ve ölü bölge

func _bridge_scene() -> void:
	_fired["bridge"] = true
	_busy = true
	await hud.soz_bitsin()      # vedalaşma, oyuncu Niko'dan uzaklaşmış olsa da biter
	player.frozen = true
	await _cshot("gecit")
	lookout.look_target = player
	# Önce ses gelir, sonra Tolga dönüp kapının üstüne bakar; sırığı omzuna yatırır (sırık ve el kapıdakileri örtmesin)
	_say("SPK_LOOKOUT", "D8Y_WALL_1")
	await _wait(0.35)
	_rest_towel(true)
	Stage.oyuncu_don(player, LOOKOUT_AT, 0.8)
	# Okçular gözcünün sözü başlayınca indirir (testte de görünür süre: replik karesi nişanı, sonraki indirmeyi yakalar)
	await get_tree().create_timer(0.7, false).timeout
	_cshot("yay_1_nisanda")
	await get_tree().create_timer(0.3, false).timeout
	_lower_bows()
	await _cshot("yay_2_indi", 0.6)
	while hud.is_talking():
		await get_tree().process_frame
	# Yaylar indi, gözcü göründü: gerisi köprüden yürürken duyulur (13 sn donuk dinliyordu)
	_rest_towel(false)
	await Stage.oyuncu_don(player, player.global_position + Vector3(0, 1.5, 12.0), 0.7)
	player.frozen = false
	_busy = false
	_fired["radio"] = true
	await hud.soz_akisi([["SPK_LOOKOUT", "D8Y_WALL_2"], ["SPK_TOLGA", "D8Y_T_BRIDGE"]])
	# Telsiz köprüde yürürken çalar: ovanın başında çalınca (15,6 sn) Tolga'nın yorumları sırada bekleyip düşüyordu
	_radio()


## Okçular yayı indirir: nişan duruşundan (kollar önde, gövde öne) ayakta duruşa, sonra yine Tolga'yı izler
func _lower_bows() -> void:
	for a: Soldier in _archers:
		if is_instance_valid(a):
			_yay_indir(a)


func _yay_indir(a: Soldier) -> void:
	a.pose = "stand"
	var body = a.get("_body")
	if body is Node3D:
		create_tween().tween_property(body, "rotation:x", 0.0, _d(0.4))


## Siperden "Dur orada!": Tolga durur, havluyu başının üstünde sağa sola sallar; Hüseyin "gel, yavaş" diyene kadar.
func _halt_scene() -> void:
	_fired["halt"] = true
	_busy = true
	# Süren söz bitene dek oyuncu yürür ve uyarılar işler. O arada kuralı bozarsa ok saplanır, çağrı ayak üstü sözün
	# bitmesini beklemez; yoksa koşan oyuncu 10 sn oksuz koşup "Dur orada!"yı siperin dibinde duyuyordu.
	_dur_bekler = true
	var onceki := _warnings
	while hud.chain_busy() or (hud.is_talking() and (_warnings == onceki or _yorum_left > 0.0)):
		await get_tree().process_frame
	if _warnings != onceki:
		await _wait(0.5)      # ok saplansın
		await hud.cut_voice()
	_dur_bekler = false
	player.frozen = true
	player.free_look = true
	_auto_down = false
	_set_towel(true)
	hasan.look_target = player
	huseyin.look_target = player
	for a in _siper_okcu:
		_okcu_nisan(a, 30.0)
	Stage.oyuncu_don(player, _yer((HASAN_AT.x + HUSEYIN_AT.x) * 0.5, HASAN_AT.z, 1.5), 0.5)
	await _say("SPK_HASAN", "D8Y_HASAN_STOP")
	_cshot("salla", 1.5)
	if GameState.autotest:
		await _wave_towel(6.0)
	else:
		await _oyuncu_sallar()
	for a in _siper_okcu:
		_nisan_no[a] = int(_nisan_no.get(a, 0)) + 1
		_yay_indir(a)
	player.free_look = false
	player.frozen = false
	_yatik = 0.0
	_warn_cd = 2.0
	# "Gel. Yavaş gel": söz yürürken sürer. Yaklaşınca aynı Hasan kim olduğunu sorar (tek sahne: iki kez "Dur" değil,
	# bir durduruş ve ardından gelen soru); siperde yalnız kimlik kalır
	hud.soz_akisi([["SPK_HUSEYIN", "D8Y_HUSEYIN_COME"], ["SPK_TOLGA", "D8Y_T_BATTERY"]])
	_fired["battery"] = true
	_busy = false


## Havluyu oyuncu sallar: A ve D ile sırığı bir sola bir sağa savurur; dört savuruş yeter (en çok 9 sn beklenir)
func _oyuncu_sallar() -> void:
	if not is_instance_valid(_pole):
		return
	if _pole_tw and _pole_tw.is_valid():
		_pole_tw.kill()
	hud.set_prompt(GameState.tr_pad("UI_HINT8Y_WAVE"))
	Towel.set_sway(_pole, 0.11)
	var aci := 0.0
	var son := 0
	var sayi := 0
	var t := 0.0
	while sayi < 4 and t < 9.0 and is_instance_valid(_pole):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		var g := Input.get_axis("move_left", "move_right")
		aci = move_toward(aci, g * 30.0, dt * 150.0)
		_pole.rotation_degrees = POLE_UP_ROT + Vector3(0, 0, -aci)
		_pole.position = POLE_UP_POS + Vector3(aci * 0.003, 0, 0)
		if absf(aci) > 20.0 and int(signf(aci)) != son:
			son = int(signf(aci))
			sayi += 1
			Audio.sfx("bez", 0.5, lerpf(1.0, 1.1 + 0.05 * sayi, 0.35))
	hud.set_prompt("")
	if t >= 9.0:
		await _wave_towel(1.5)
	_pose_towel(true)


## Sırık iki elde, başın üstünde sağa sola sallanır (havlu hızlı dalgalanır), sonra yerine döner
func _wave_towel(secs: float) -> void:
	if not is_instance_valid(_pole):
		return
	if _pole_tw and _pole_tw.is_valid():
		_pole_tw.kill()
	Towel.set_sway(_pole, 0.11, 5.0)
	var n := maxi(2, int(secs / 0.7))
	var tw := create_tween()
	for k in n:
		var side := -1.0 if k % 2 == 0 else 1.0
		tw.tween_property(_pole, "rotation_degrees", POLE_UP_ROT + Vector3(0, 0, side * 16.0), 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_pole, "rotation_degrees", POLE_UP_ROT, 0.3)
	Audio.sfx("bez", -3.0, 1.07)
	await tw.finished
	Towel.set_sway(_pole, 0.07, 3.2)


func _start_field() -> void:
	_cshot("gecit_arka")
	phase = "field"
	_warn_cd = 2.0


## Yürürken tek seferlik olaylar: [z0, z1] aralığında ve konuşma yokken bir kez; aralık geçildiyse atlanır.
var _queue: Array = []
var _queue_gap := 0.0
var _yorum_left := 0.0       # Tolga'nın hikâye yorumundan kalan süre (oyun sn); uyarı sözü o bitene dek ertelenir


## Yürürken tek seferlik yorumlar: yeri gelince sıraya girer; sıra telsiz ya da başka söz yokken, aralarında 4,5 sn
## boşlukla söylenir. Çok geride kalan (yerinden 25 m'den fazla ileride) yorum söylenmez.
func _events(pz: float, delta: float) -> void:
	_queue_gap = maxf(0.0, _queue_gap - delta)
	_yorum_left = maxf(0.0, _yorum_left - delta)
	if _busy:
		return
	_event("mantlet", pz, 46.0, 60.0, "D8Y_T_MANTLET")
	_event("arrows", pz, 56.0, 76.0, "D8Y_T_ARROWS")
	if player.global_position.distance_to(LADDER_AT) < 10.0:
		_event("ladder", pz, 54.0, 72.0, "D8Y_T_LADDER")
	if player.global_position.distance_to(goat.global_position) < 12.0:
		_event("goat", pz, 72.0, 90.0, "D8Y_T_GOAT")
	_event("crater", pz, 78.0, 92.0, "D8Y_T_CRATER")
	while not _queue.is_empty() and float((_queue[0] as Array)[1]) < pz - 25.0:
		_queue.pop_front()
	if _queue.is_empty() or _queue_gap > 0.0 or hud.is_talking() or hud.chain_busy() or _fired.get("radio_live", false):
		return
	var it: Array = _queue.pop_front()
	_queue_gap = 4.5
	hud.bark("SPK_TOLGA", it[0], 4.5)
	_yorum_left = maxf(4.5, GameState.voice_len(hud.voice_stream(it[0])) + 0.3)      # sesi 7 sn süren yorum da kesilmesin
	_cshot("yorum_" + String(it[0]).trim_prefix("D8Y_T_").to_lower(), 0.4)
	if GameState.autotest:
		print("YORUM8Y %s z=%.1f" % [it[0], pz])


func _event(id: String, pz: float, z0: float, _z1: float, key: String) -> void:
	if _fired.has(id) or pz < z0:
		return
	_fired[id] = true
	_queue.append([key, z0])


## Hikmet'in telsizi (bir kez): bağ yoksa ya da Hikmet zaten 1453'teyse (8.4) çalmaz; telsiz göstergesi değişmez.
func _radio() -> void:
	if GameState.telsiz_bag <= 0 or str(GameState.chapter_outcomes.get(8, "")) == "8.4":
		return
	_fired["radio_live"] = true
	var t := 0.0
	while (hud.is_talking() or hud.chain_busy()) and t < 10.0:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		t += get_process_delta_time()
	Audio.sfx("radio_beep", -8.0)
	_radio_done = true
	hud.say_chain(RADIO)
	await hud.chain_done
	_fired["radio_live"] = false


# ---------------------------------------------------------------- Osmanlı siperi

## Hasan'ın soruları son metrelerde, Tolga yürürken gelir (siperde 32 sn donuk dinleniyordu). Önceki söz biter, sonra sorar:
## iki akış satır satır iç içe giriyor, Tolga "Kimsin sen?"e "Topun ağzının önünden geçmem" diye cevap veriyordu
var _soru_yolda := false

func _siper_sorusu() -> void:
	if _fired.has("soru"):
		return
	_fired["soru"] = true
	_soru_yolda = true
	await hud.soz_bitsin()
	_soru_yolda = false
	hud.soz_akisi([["SPK_HASAN", "D8Y_HASAN_1", func() -> void: hasan.emote("wave")], ["SPK_HUSEYIN", "D8Y_HUSEYIN_WHO"], ["SPK_HASAN", "D8Y_HASAN_WHO"],
		["SPK_HUSEYIN", "D8Y_HUSEYIN_1"], ["SPK_HASAN", "D8Y_HASAN_2"], ["SPK_TOLGA", "D8Y_T_TRENCH"]])


func _trench() -> void:
	_busy = true
	phase = "trench"
	_queue.clear()
	if _olcer:
		_olcer.visible = false
	_siper_sorusu()
	hud.set_prompt("")
	_prompt = ""
	var mid := (HASAN_AT + HUSEYIN_AT) * 0.5
	# Söz bitene dek iki nöbetçi önünü keser: oyuncu bakar, geri gider, yana kayar; yalnız ileri geçemez (ekranda donup kalıyordu)
	hasan.look_target = player
	huseyin.look_target = player
	var dur := false
	if _soru_yolda or hud.chain_busy() or hud.is_talking():      # köprü geçildi: "Hendek köprüsünden geç" yazısı söz boyunca kalıyordu
		hud.set_objective(tr("UI_OBJ_LISTEN_TO") % tr("SPK_HASAN"), hasan, 1.9)
	while _soru_yolda or hud.chain_busy() or hud.is_talking():
		if player.global_position.z > mid.z - 2.8:
			player.global_position.z = mid.z - 2.8
			player.velocity.z = minf(player.velocity.z, 0.0)
			if not dur:
				dur = true
				hasan.emote("wave")
		await get_tree().process_frame
	player.frozen = true
	hud.set_objective("")
	_auto_down = false
	_set_towel(true)
	hasan.look_target = player
	huseyin.look_target = player
	await Stage.walk_player(player, mid, 2.8, _yer(mid.x, mid.z, 1.5))
	player.frozen = true
	_rest_towel(true)        # sorguda sırık omza: gösterilen şey ve nöbetçiler bakışta açık kalsın
	await _say("SPK_HUSEYIN", "D8Y_HUSEYIN_2")
	var keys: Array = []
	if _letter:
		keys.append("UI_CH8Y_SEAL")
	var item := _show_item()
	if item != "":
		keys.append("UI_CH8Y_ITEM")
	keys.append("UI_CH8Y_HONEST")
	var want: String = {"warn": "UI_CH8Y_ITEM", "dep": "UI_CH8Y_HONEST", "honest": "UI_CH8Y_HONEST"}.get(GameState.autotest_variant, "UI_CH8Y_SEAL")
	var c := await hud.choose(keys, 0.0, maxi(0, keys.find(want)))
	var picked: String = keys[clampi(c, 0, keys.size() - 1)]
	match picked:
		"UI_CH8Y_SEAL":
			_id = "seal"
			await _show_letter(true)
			await _say("SPK_HASAN", "D8Y_HASAN_SEAL")
			await _show_letter(false)
			if GameState.flags.get("letter_opened", false):
				await _say("SPK_HUSEYIN", "D8Y_HUSEYIN_SEAL_OPEN")
			else:
				await _say("SPK_HUSEYIN", "D8Y_HUSEYIN_SEAL")
		"UI_CH8Y_ITEM":
			_id = "item"
			player.show_prop(item, 2.6)
			hud.show_reaction("npc:guards", item)
			await _wait(1.0)
			await _say("SPK_HASAN", "D8Y_HASAN_ITEM")
		_:
			_id = "honest"
			await _t("D8Y_T_HONEST_DEP" if _deported else "D8Y_T_HONEST")
			await _say("SPK_HASAN", "D8Y_HASAN_HONEST")
	GameState.meet("guards")
	# Son sözler yola çıkarken: Hüseyin yerinden seslenir, Hasan kendi sözüyle öne düşer, hatların içinden (kazıcının,
	# kazanın yanından) ordugâha yürür; hedef işareti onun üstünde. Havlu indi: sırık finale dek omuzda
	_hasan_walking = true
	# Hasan hemen öne düşer, Tolga onun adımıyla yürür: iki söz 14,5 sn sürüyor, koşturan oyuncu "Pazar ileride"yi tezgâha
	# çarpmışken duyuyordu. Söz başlayınca adım serbest (_pazar_sozu)
	hud.soz_akisi([["SPK_HUSEYIN", "D8Y_HUSEYIN_END"], ["SPK_HASAN", "D8Y_HASAN_END"]])
	_hasan_lead()
	player.speed_mult = HIZ_HAVLU
	phase = "lines"
	hud.set_objective(tr("UI_OBJ8Y_LINES"), hasan, 2.0)
	player.frozen = false
	_busy = false


## Mühürlü mektup: sol el cepten çıkarıp mühür nöbetçilere görünecek biçimde göğüs altında tutar (sağ el sırıkta);
## Hasan'ın sözünden sonra cebe geri girer. El Player'ın gösterilen eşya tutuşu (hold_model: sol el kâğıdın köşesinde).
var _letter_node: Node3D
## Gösterme yeri (kamera yereli): ortanın biraz altı, iki nöbetçinin arasında, altyazının üstünde; Hasan'a uzatılmış
const LETTER_SHOW := Vector3(0.0, -0.065, -0.5)


func _show_letter(on: bool) -> void:
	if on:
		_letter_node = Towel.letter_model()
		player.hold_model(_letter_node)          # sol (boş) el kâğıdın sol alt köşesinden tutar; sırık sağ elde omuzda
		_letter_node.position = Vector3(-0.08, -0.42, -0.42)
		_letter_node.rotation_degrees = Vector3(-10, 6, 4)
		Audio.sfx("paper_tear", -16.0, 1.4)
		var tw := create_tween().set_parallel()
		tw.tween_property(_letter_node, "position", LETTER_SHOW, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(_letter_node, "rotation_degrees", Vector3(-18, 4, 3), 0.45)
		await tw.finished
		_cshot("muhur")          # bir sonraki çizilen kare: Hasan'ın sözü başlarken (gecikme gerçek zamanlı, oyun hızlıyken kaçar)
		return
	if not is_instance_valid(_letter_node):
		return
	var n := _letter_node
	_letter_node = null
	var mid := (LETTER_SHOW + Vector3(-0.12, -0.5, -0.36)) * 0.5
	var tw2 := create_tween()
	tw2.tween_property(n, "position", mid, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tw2.finished
	_cshot("muhur_iner")     # iniş yarıda: el ve mektup cebe doğru
	var tw3 := create_tween()
	tw3.tween_property(n, "position", Vector3(-0.12, -0.5, -0.36), 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw3.tween_callback(n.queue_free)
	await tw3.finished


var _hasan_walking := false


func _hasan_lead() -> void:
	_hasan_walking = true
	hasan.look_target = null
	huseyin.look_target = null
	_pazar_sozu()
	for q: Vector3 in [Vector3(-4.6, 0, 117.0), Vector3(-3.4, 0, 124.0), MARKET_AT]:
		# Oyuncu öne geçtiyse dolaşmaz, doğruca yerine gelir
		if q != MARKET_AT and player.global_position.z > hasan.global_position.z:
			continue
		# HASAN_ONDE: Tolga bu arada havlulu adımıyla yürür (HIZ_HAVLU), Hasan hep birkaç adım önünde kalır
		await Stage.walk_on_ground(hasan, q, Callable(self, "_gy"), HASAN_ONDE)
	Stage.face(hasan, MARKET_AT + Vector3(0, 0, -6.0))
	hasan.look_target = player
	_hasan_vardi = true


var _hasan_vardi := false


## Hasan çadırların hizasında, pazar daha ilerideyken eliyle gösterir. Onu beklemeyip düz yürüyene söz yolda, arkasından
## gelir (tezgâhların dibinde donup "pazar ileride"yi dinliyordu)
func _pazar_sozu() -> void:
	var bot := GameState.autotest
	while is_inside_tree() and not (_hasan_vardi and (bot or player.global_position.distance_to(hasan.global_position) <= 7.0)) \
			and (bot or player.global_position.z < MARKET_AT.z - 4.0):
		await get_tree().process_frame
	if not is_inside_tree():
		return
	await hud.soz_bitsin()
	hud.set_objective(tr("UI_OBJ8Y_MARKET"), _yer(END_AT.x, END_AT.z + 1.0))
	hud.soz_akisi([["SPK_HASAN", "D8Y_HASAN_MARKET", _pazari_goster]])
	player.speed_mult = HIZ_OMUZ
	_hasan_walking = false


func _pazari_goster() -> void:
	if not _hasan_vardi:
		return      # daha yürüyor: sözü yürürken söyler
	var im := Node3D.new()
	add_child(im)
	im.position = _yer(1.0, 146.0, 1.4)
	hasan.look_target = im
	hasan.emote("point")
	await _wait(3.5)
	if is_instance_valid(hasan):
		hasan.look_target = player
	im.queue_free()


## Çantada Hasan ile Hüseyin'in tepkisi olan ilk eşya ("" yoksa)
func _show_item() -> String:
	for id: String in SHOW_ORDER:
		if GameState.has_item(id) and tr("REACT_GUARDS_" + id.to_upper()) != "REACT_GUARDS_" + id.to_upper():
			return id
	return ""


# ---------------------------------------------------------------- pazar girişi

func _finale() -> void:
	_busy = true
	phase = "done"
	player.frozen = true
	hud.set_objective("")
	while _hasan_walking:
		await get_tree().process_frame
	await hud.soz_bitsin()
	# Son kare Bölüm 9'un ilk karesi: BYZ_SPAWN'da, ordugâhın içine (tezgâhlara, sancağa) bakarak
	var bak := _yer(END_AT.x, END_AT.z)
	bak.z += 10.0
	var arkada := player.global_position.z > END_AT.z + 4.2      # tezgâhların (z 145) arasında ya da arkasında: düz yol tezgâha çarpar
	if not arkada:
		await Stage.walk_player(player, END_AT, 0.05, bak)
	var kalan := Vector2(player.global_position.x - END_AT.x, player.global_position.z - END_AT.z).length()
	if kalan > 1.0:
		await hud.fade_to(1.0, 0.25)
		player.velocity = Vector3.ZERO
		player.global_position = _yer(END_AT.x, END_AT.z, 0.05)
		player.face(bak)
		await hud.fade_to(0.0, 0.35)
	player.face(bak)
	if is_instance_valid(sinerji):
		sinerji.global_position = END_AT + Vector3(1.0, _gy(1.0, END_AT.z + 2.6), 2.6)
		sinerji.rotation.y = 0.0
	await _t("D8Y_T_END_DEP" if _deported else "D8Y_T_END")
	await _havluyu_dayar()
	if _deported:
		_outcome = "8Y.3"
	else:
		_outcome = "8Y.1" if _warnings == 0 else "8Y.2"
	_busy = false


## Havlunun vedası: Tolga sırığı pazarın girişindeki fıçıya dayar (yok oluyordu). Bölüm 9 aynı yerde açılır, orada da durur
func _havluyu_dayar() -> void:
	if not is_instance_valid(_pole):
		return
	var yer := _camp(Towel.DAYAK_AT.x, Towel.DAYAK_AT.z)
	yer.y = _gy(yer.x, yer.z)
	var hedef := Transform3D(Basis(Vector3.UP, PI), yer) * Towel.DAYAK_SIRIK
	if not Stage.fast():
		await Stage.walk_player(player, yer, 1.25, yer + Vector3(0, 0.8, 0))      # fıçının yanına varır: sırık eliyle dayanır
		player.frozen = true
		Stage.oyuncu_don(player, yer + Vector3(0, 0.8, 0), 0.4)
		await _wait(0.4)
	var p := _pole
	_pole = null
	if _pole_tw and _pole_tw.is_valid():
		_pole_tw.kill()
	player.release_both()
	player.stow_hands(false)
	player.speed_mult = 1.0
	p.reparent(self)
	Audio.sfx("bez", 0.0, 0.96)
	Towel.set_sway(p, 0.015)
	if Stage.fast():
		p.global_transform = hedef
		return
	player.hand_gesture("reach", 0.6)
	var tw := create_tween()
	tw.tween_property(p, "global_transform", hedef, 0.7).set_trans(Tween.TRANS_SINE)
	await tw.finished
	Audio.sfx("bez", -22.0, 1.21)
	await _wait(1.3)


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	phase = "done"
	player.frozen = true
	hud.set_objective("")
	hud.set_prompt("")
	_drop_towel()
	GameState.flags["ch8y_done"] = true
	GameState.flags["ch8y_warnings"] = _warnings
	GameState.flags["ch8y_id"] = _id
	GameState.flags["ch8y_delik"] = _delik
	GameState.set_outcome(NO, _outcome)
	await hud.fade_to(1.0, 0.8)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=8y -> 9 outcome=%s" % _outcome)
		# Bölüm 9'un Bizans yolundaki testi: Theodoros'un teklifi (6b.1; varsayılan "" Kadri'yi arar, bu yolda yok)
		GameState.autotest_variant = "arch"
		get_tree().change_scene_to_file("res://scenes/chapter9.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter9.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW8Y_TITLE")
	c.nodes = [
		{"id": "niko", "key": "FLOW8Y_NIKO", "pos": Vector2(0.28, 0.14)},
		{"id": "cell", "key": "FLOW8Y_CELL", "pos": Vector2(0.72, 0.14)},
		{"id": "field", "key": "FLOW8Y_FIELD", "pos": Vector2(0.5, 0.32)},
		{"id": "seal", "key": "FLOW8Y_SEAL", "pos": Vector2(0.18, 0.5)},
		{"id": "item", "key": "FLOW8Y_ITEM", "pos": Vector2(0.5, 0.5)},
		{"id": "honest", "key": "FLOW8Y_HONEST", "pos": Vector2(0.82, 0.5)},
		{"id": "8Y.1", "key": "FLOW_8Y_1", "pos": Vector2(0.18, 0.74), "outcome": true},
		{"id": "8Y.2", "key": "FLOW_8Y_2", "pos": Vector2(0.5, 0.74), "outcome": true},
		{"id": "8Y.3", "key": "FLOW_8Y_3", "pos": Vector2(0.82, 0.74), "outcome": true},
	]
	c.edges = [["niko", "field"], ["cell", "field"], ["field", "seal"], ["field", "item"], ["field", "honest"],
		["seal", "8Y.1"], ["seal", "8Y.2"], ["item", "8Y.1"], ["item", "8Y.2"], ["item", "8Y.3"], ["honest", "8Y.1"],
		["honest", "8Y.2"], ["honest", "8Y.3"]]
	c.taken["cell" if _deported else "niko"] = true
	c.taken["field"] = true
	if _id != "":
		c.taken[_id] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH8Y_STATS") % [_warnings, _lowered],
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW8Y_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ yardımcılar

func _npc(speaker: String) -> Node3D:
	match speaker:
		"SPK_NIKO": return niko
		"SPK_CITY_GUARD": return guard
		"SPK_LOOKOUT": return lookout
		"SPK_HASAN": return hasan
		"SPK_HUSEYIN": return huseyin
	return null


func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


func _say(speaker: String, key: String) -> void:
	var who := _npc(speaker)
	if who:
		who.set("talking", true)
	await hud.say(speaker, key)
	if who and is_instance_valid(who):
		who.set("talking", false)


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


# ================================================================ otomatik test

## Test botu yürür (oyuncu donuk; konum zemin yüksekliğinde adım adım). Sahne açıkken (_busy) bekler. PACE'te gerçek
## yürüme hızı, yoksa kare başına 0,35 m (tetikler sırayla çalışsın diye ışınlanmaz).
func _bot_to(target: Vector3) -> void:
	var t := 0.0
	while t < 240.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if _outcome != "":
			return
		if _busy:
			continue
		var pp := player.global_position
		var d := Vector3(target.x - pp.x, 0.0, target.z - pp.z)
		if d.length() < 0.4:
			return
		var step := minf(d.length(), Player.WALK * player.hiz() * get_physics_process_delta_time() if GameState.pace else 0.35)
		var np := pp + d.normalized() * step
		np.y = _gy(np.x, np.z) + 0.05
		if GameState.pace:
			# Gerçek adımda (PACE) eşiğe, taşa basar: altındaki çarpışma zemini daha yüksekse onun üstü (dış kapının eşiği
			# _gy'den ~0,15 m yüksek; bot eşiğe gömülüp geri itiliyor, z 17,3'te takılıyordu). Hızlı adım eşiği atlar.
			var y0 := np.y
			for ahead: float in [0.0, 0.2, 0.4]:      # kapsülün önü (yarıçap ~0,35 m) eşiğe ondan önce değer
				var pr := np + d.normalized() * ahead
				var q := PhysicsRayQueryParameters3D.create(Vector3(pr.x, y0 + 0.45, pr.z), Vector3(pr.x, y0 - 0.3, pr.z), player.collision_mask, [player.get_rid()])
				var hit := get_world_3d().direct_space_state.intersect_ray(q)
				if not hit.is_empty() and (hit["position"] as Vector3).y + 0.05 > np.y:
					np.y = (hit["position"] as Vector3).y + 0.05
		player.global_position = np
		if not player.frozen:
			player.velocity = Vector3.ZERO
		player.face(np + d.normalized() * 6.0 + Vector3(0, 1.5, 0))
	printerr("AUTOTEST: bot %s noktasına varamadı (konum %s)" % [target, player.global_position])


func _wait_until(f: Callable, limit := 60.0) -> void:
	var t := 0.0
	while not bool(f.call()) and t < limit:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		t += get_process_delta_time()


func _auto() -> void:
	var v := GameState.autotest_variant
	await _bot_to(Vector3(0.0, 0.0, GATE_TRIGGER_Z + 0.6))
	await _wait_until(func() -> bool: return phase in ["out", "field"] and not _busy)
	# Çıkar, kapı kapanırken geri döner, bekler, yeniden çıkar: kapı arkasından kapanıp onu içeride bırakmamalı
	await _bot_to(Vector3(0.0, 0.0, GATE_Z + 3.9))
	await _bot_to(Vector3(0.0, 0.0, GATE_Z - 0.9))
	await get_tree().create_timer(4.0, false).timeout
	if _kapi_kapandi:
		_kapi_hata = "oyuncu içerideyken kapı kapandı"
	await _bot_to(Vector3(0.0, 0.0, GATE_Z + 3.9))
	await _wait_until(func() -> bool: return _kapi_kapandi, 15.0)
	if not _kapi_kapandi:
		_kapi_hata = "oyuncu dışarıdayken kapı kapanmadı"
	# İlk siper sırasının (z 54, katı) önünde, açıklığa dönük: sıranın içinden geçilmez
	await _bot_to(Vector3(-2.0, 0.0, FIELD_Z + 0.7))
	if v == "warn":
		_set_towel(false)
		await _wait_until(func() -> bool: return _warnings >= 1, 20.0)
		_set_towel(true)
	# Zikzak: siper sıralarının açıklıklarından
	for i in PATH.size():
		await _bot_to(PATH[i])
		if v == "warn" and i == 0:
			_bot_running = true
			await _wait_until(func() -> bool: return _warnings >= 2, 20.0)
			_bot_running = false
			await get_tree().create_timer(1.6, false, false, true).timeout        # okun saplandığı yerde durur (gerçek oyuncu gibi): ok bakışta saplanır, karesi alınır
	await _bot_to(Vector3(0.0, 0.0, 105.0))
	await _wait_until(func() -> bool: return phase in ["lines", "done"] and not _busy)
	await _bot_to(Vector3(0.6, 0.0, 139.0))


## TAŞIMA-12 günlüğü: bir kişinin ayağının altındaki BÜTÜN çarpışma yüzeyleri (yukarıdan aşağı): gövde, şekil, y,
## Unclip.standable (Unclip.floor_y/rest_settle'ın saydığı), denetçinin saydığı (görünür ya da "ground" metalı), _gy.
func _t12_ayak_gunluk(ad: String) -> void:
	var st := get_node_or_null(ad) as Node3D
	if st == null:
		return
	for n in st.find_children("*", "Node3D", true, false):
		if not (n is Person or n is Soldier):
			continue
		var who := n as Node3D
		var f := who.global_position
		var ss := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(f + Vector3(0, 1.3, 0), f + Vector3(0, -1.5, 0))
		var ex: Array[RID] = []
		var satir := ""
		for k in 10:
			q.exclude = ex
			var h := ss.intersect_ray(q)
			if h.is_empty():
				break
			var col := h["collider"] as CollisionObject3D
			ex.append(col.get_rid())
			var sh = col.shape_owner_get_shape(col.shape_find_owner(int(h.get("shape", 0))), 0)
			var gor := false
			for c in col.get_children():
				if c is GeometryInstance3D and (c as GeometryInstance3D).is_visible_in_tree():
					gor = true
			satir += " | %s %s y=%.3f standable=%s denetci=%s" % [str(col.get_path()).right(60), sh.get_class(),
				(h["position"] as Vector3).y, Unclip.standable(col, int(h.get("shape", 0))), gor or col.has_meta("ground")]
		var lp := to_local(f)
		var rg := Handover.rig_of(who)
		if rg and rg.knee_l and rg.knee_r:
			for kn: Node3D in [rg.knee_l, rg.knee_r]:
				var an := CharKit.ankle_of(kn)
				var so := to_local(an.to_global(Vector3(0, -0.075, 0.05)))
				satir += " | taban %s y=%.3f gy=%.3f (taban-gy %.3f) bilek_y=%.3f act=%s govde_y=%.3f" % [kn.name, so.y, _gy(so.x, so.z),
					so.y - _gy(so.x, so.z), to_local(an.global_position).y, rg.activity, rg.body.position.y]
		print("T12_8Y ayak %s set=%s ayak_y=%.3f gy=%.3f ova_izgara=%.3f arazi=%.3f floor_y=%.3f%s" % [who.get_path().get_name(who.get_path().get_name_count() - 2),
			"yeni" if sur_yeni else "eski", lp.y, _gy(lp.x, lp.z), _ova_izgara_y(lp.x, lp.z) if sur_yeni else NAN, _arazi(lp.x, lp.z),
			to_local(Vector3(0, Unclip.floor_y(who, f, 0.9, 0.8), 0)).y, satir])


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	_t12_ayak_gunluk("Station_coil_rope")
	_t10_zemin_denetim()
	print("SURE8Y %.0f s (sahne açılışından rapora; PACE'te gerçek süre)" % ((Time.get_ticks_msec() - _t_start) / 1000.0))
	var expected: String = {"warn": "8Y.2", "dep": "8Y.3"}.get(v, "8Y.1")
	var ok: bool = _outcome == expected and str(GameState.chapter_outcomes.get(NO, "")) == _outcome
	match v:
		"":
			ok = ok and _id == "seal" and _warnings == 0 and _radio_done
		"warn":
			ok = ok and _warnings == 2 and _lowered == 2 and _id == "item"
		"dep":
			ok = ok and _id == "honest" and not _letter
		"opened":
			ok = ok and _id == "seal"
		"honest":
			ok = ok and _id == "honest"
		"hikmet":
			ok = ok and not _radio_done
		"sinerji":
			ok = ok and is_instance_valid(sinerji) and sinerji.global_position.distance_to(player.global_position) < 3.0
	if _yol_bosluk != "":
		ok = false
		printerr("AUTOTEST: yolda basılacak zemin yok: " + _yol_bosluk)
	if _kapi_hata != "":
		ok = false
		printerr("AUTOTEST: dış kapı: " + _kapi_hata)
	# Havlu bırakıldı (sırık elde kalmadı), bayrak yazıldı
	if is_instance_valid(_pole) or not GameState.flags.get("ch8y_done", false):
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (kimlik %s, uyarı %d, indirme %d, telsiz %s)" % [expected, _outcome, _id,
			_warnings, _lowered, str(_radio_done)])
	print("AUTOTEST %s chapter=8y variant=%s outcome=%s id=%s warnings=%d lowered=%d radio=%s" % [
		"PASS" if ok else "FAIL", v, _outcome, _id, _warnings, _lowered, str(_radio_done)])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

## Denetim karesi (yalnız --dialogshots ile ve ekranlıyken): oynanış sürerken, olayın anında (verme, ok, yorum).
## Dosya: <dialogshots>/c_<ad>.jpg. Oynanışı durdurmaz, sahneyi kurmaz.
func _cshot(name: String, delay := 0.0) -> void:
	if GameState.dialog_shots_dir == "" or DisplayServer.get_name() == "headless":
		return
	if delay > 0.0:
		await get_tree().create_timer(delay, true, false, true).timeout
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
	DirAccess.make_dir_recursive_absolute(GameState.dialog_shots_dir)
	get_viewport().get_texture().get_image().save_jpg(GameState.dialog_shots_dir.path_join("c_%s.jpg" % name), 0.85)


func _shot(file_name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(file_name))
	print("shot: ", file_name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	phase = "shots"
	await get_tree().create_timer(1.5, false).timeout
	_hold_towel()
	player.global_position = START + Vector3(0, 0.05, 0)
	player.face(NIKO_AT + Vector3(0, 1.5, 0))
	niko.talking = true
	hud.bark("SPK_NIKO", "D8Y_NIKO_1", 30.0)
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c8y_01_niko.png")
	niko.talking = false
	player.global_position = Vector3(0, 0.05, 30.0)
	player.face(Vector3(0, 1.6, 60.0))
	await get_tree().create_timer(0.6, false).timeout
	await _shot("c8y_02_field.png")
	player.global_position = Vector3(0, 0.05, 106.0)
	player.face(hasan.global_position + Vector3(0, 1.5, 0))
	hasan.talking = true
	hud.bark("SPK_HASAN", "D8Y_HASAN_1", 30.0)
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c8y_03_trench.png")
	get_tree().quit()
