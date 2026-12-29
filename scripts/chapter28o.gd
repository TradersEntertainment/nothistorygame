extends Node3D
## Bölüm 28 (yalnız Osmanlı tarafı) — İlk Atış (Tolga · 6 ve 11–12 Nisan 1453, kara surlarının önü, Urban'ın bataryası).
##
## Ordu 6 Nisan'da surların önüne gelir; siper kazılır, önüne kazık çakılır. Urban'ın büyük topu (Şahi) Edirne'den
## öküzler ve yüzlerce adamla çekilmiştir; bataryasına yerleştirilir ve kara surları 11–12 Nisan'da dövülmeye başlar.
## Sur o gün henüz sağlamdır (LandWalls.intact).
##   1. 6 Nisan: kazık yığınından dört kazık, siperin ardındaki deliklere (surdan arada bir gülle düşer)
##   2. 11 Nisan: Şahi kızağın üstünde, makara kütükleri üzerinde mevziye arkadan çekilir. Davul vurunca Space: iki
##      sıra halatçı "hey—yap!" diye asılır, kızak bir adım ilerler. Kütükler kızaktan geri kalır; en arkadaki kızağın
##      altından çıkınca kızağın burnu boşta kalır (öne eğilir): kütüğü arkadan al (E), kızağın önüne koy (E).
##      Kütük konmadan çekilirse kızak burnunu toprağa gömüp geri kayar.
##   3. İlk atış: topu doldur ve nişan al (GunDrill + CannonCrew, 20o ile aynı), gülle sağlam sura iner. Tespit: ilk toz.
##   28O.1 Top ilk seferde yerine oturdu · 28O.2 Kızak kaydı, yeniden kuruldu
## Şahi bataryaya üç yoldan girer (menü yok, oyuncunun gittiği yer seçer; flags.ch28o_yol): "halat" kendin çekersin · "okuz" öküzcü
## ikna edilir (35O.1'de tanır, yoksa bir fıs kolonya ya da bir kova su), öküzler çeker: kayma yok · "birak" iş bırakılır, bölük oyuncusuz
## çeker, kızak bir kez kayar (28O.2). Sonuç kodu yine yalnız `slips`.
## Dallanma v3: Edirne yolu (35O.2: kütük sık, 35O.1: seyrek) ve Edirne'deki deneme atışı (34O.2: nişanı Urban alır,
## 34O.1: nişan bandı geniş) burada hatırlanır.
##   --autotest[=lose|edirne|edirne_ok]   (varsayılan: 28O.1; =lose: kütük beklemeden bir kez çekilir;
##   edirne: 34O.2 + 35O.2, edirne_ok: 34O.1 + 35O.1; okuz: su taşınır, öküzler çeker; okuz_kolonya: kolonya ikram edilir)

const Mutfak := preload("res://scripts/level/mutfak.gd")
const IsDurumu := preload("res://scripts/level/is_durumu.gd")      # iş = dünya = sonuç: kazık ve kütük işi dünyadan okunur
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const GulleIzi := preload("res://scripts/level/gulle_izi.gd")
const KizakCekme := preload("res://scripts/level/kizak_cekme.gd")      # halat, davul, makara kütükleri (ortak parça)
const CekiciTakim := preload("res://scripts/level/cekici_takim.gd")    # öküzler kızağın önüne koşulur (ortak parça)
const Dok := preload("res://scripts/player/dok.gd")                    # şişeden avuca akış (ortak parça)
const HendekMerdiveni := preload("res://scripts/level/hendek_merdiveni.gd")
const YerKurali := preload("res://scripts/acikdunya/yer_kurali.gd")    # sur önü: seslenir, uyarı oku atar
const Yer := preload("res://scripts/acikdunya/yer_bolgeleri.gd")
const YukTasi := preload("res://scripts/player/yuk_tasi.gd")           # omuzda kazık, elde kütük (ortak parça)
const GitBak := preload("res://scripts/level/git_bak.gd")              # "şuraya git, şuna bak" (ortak parça)
const KazikCak := preload("res://scripts/player/kazik_cak.gd")         # tokmakla kazık çakma (ortak parça)
const NamluYagi := preload("res://scripts/combat/namlu_yagi.gd")       # atıştan sonra namluya yağ (ortak parça)
const TopIsi := preload("res://scripts/combat/top_isi.gd")             # topu doldur, nişan al, topçular (ortak parça)
const STAKES := 4
const YIGIN := [Vector3(18.0, 0, 120.5), Vector3(0.6, 0, 118.8)]      # iki kazık yığını: sağdaki iki deliğe, soldakine
## İlk atışın topçuları (topun yerelinde; hepsi malzemenin dış yanında, malzemeyle namlu arası oyuncunun yolu): durduğu yer, baktığı, renk, alet, nişanda çekildiği, fitil yanınca kaçtığı yer
const TOPCU := [
	{"yer": Vector3(-4.7, 0, 2.9), "bak": Vector3(-3.5, 0, 2.6), "renk": Color("6a4a3a"), "alet": "powder_ladle", "cekil": Vector3(-6.6, 0, 5.2), "kac": Vector3(-7.0, 0, 6.8)},
	{"yer": Vector3(4.6, 0, 1.0), "bak": Vector3(1.3, 0, 1.2), "renk": Color("4a5a3a"), "alet": "handspike", "cekil": Vector3(2.9, 0, 7.4), "kac": Vector3(3.6, 0, 9.0)},
	{"yer": Vector3(-6.3, 0, 0.5), "bak": Vector3(-4.8, 0, -0.4), "renk": Color("7a5232"), "alet": "", "kac": Vector3(-5.0, 0, 3.6)},
]
const FOTO_YERI := Vector3(-2.5, 0, -3.2)    # ilk tozun fotoğrafı (topun yerelinde): siperliğin açıklığından sur görünür
const YARA_YERI := Vector3(-2.5, 0, -4.9)    # siperliğin altı: atıştan sonra buradan sura bakılır
const GULLE_R := 0.27          # taş gülle: yığında, elde, havada aynı boy (m)
const HAUL_FROM := -3.0       # kızağın x'i (bataryanın arkasındaki yol boyunca, +x'e çekilir)
const HAUL_TO := 9.0           # LandWalls.CANNON.x
## Kızak yolu mevzinin arka kenarında: barut fıçılarının (z ≤ 121,8) ve yan sepet duvarlarının (SiegeField.GUN_GATE_Z)
## gerisinden geçer. Eskiden z 122'deydi: kızak fıçıların, çeken bölük sepetlerin içinden geçiyordu.
const HAUL_Z_E := 124.5
## Yeni sette (TAŞIMA-7) bölüm yeni Mesoteikhion surunun SAĞLAM kipinde (11 Nisan: sur henüz gediksiz; eski set `intact`).
## Bölümün bütün işi ovada, bataryada (22o/32o kalıbı): ovadaki her yer eski koordinat + SurSet.ova_ofs (O) → aralarındaki
## mesafeler AYNI (kızak yolu HAUL_Z eski 124,5 → 124,5 + O.z, HAUL_FROM/HAUL_TO aynı). Sur yalnız hedef: ilk gülle sağlam
## dış surun ova yüzüne iner (gedik x'i = varsayılan kipin oyun gediğinin yeri, SurSet çerçevesi). Süreler (ROLLER_EVERY,
## çekiş adımı) aynı. Geri dönüş: ESKI_SUR ya da --eskisur[=28o].
const ESKI_SUR := false
var sur: SurSet
var O := Vector3.ZERO
static var _O := Vector3.ZERO          # gy() statik: ova kaydırması
var HAUL_Z := HAUL_Z_E
const ROLLER_EVERY := 4.0
const OKUZ_SINIR := 4.0        # kızak bundan çok yürüdüyse öküz koşulmaz: takım yontma sehpasının önüne sığmaz
const KOVA_YERI := Vector3(14.55, 0, 132.2)      # su fıçısının önünde
const KAZIK_ORTA := Vector3(9.0, 0, 117.0)
const HENDEK_X := [-16.0, 16.0]                  # hendekten ovaya çıkan merdivenler
## İş bırakılırsa kalanı bölük yapar. Evre: [uzak sayılan m, uzakta uyarı sn, uzakta devir sn, yakında boş durana uyarı sn, devir sn].
## Süre yalnız oyuncu serbestken işler, yaklaşınca üç kat hızla azalır; dönen oyuncu işi geri alır
const SENSIZ := {"stakes": [22.0, 6.0, 12.0, 45.0, 60.0], "haul": [26.0, 8.0, 20.0, 70.0, 90.0], "shot": [16.0, 6.0, 12.0, 45.0, 60.0]}
const DONUS := 0.7

var walls: LandWalls
var player: Player
var hud: Hud
var drill: GunDrill
var gun_crew: CannonCrew
var cam: TespitCam
var gun: Node3D
var urban: Person
var horse: Horse
var sultan: Person
var kizak: Node3D                      # KizakCekme: Şahi'nin kızağı, halatçılar, davulcu, kütükler
var top_isi: Node3D                    # TopIsi: ilk atış
# Kızak işinin dünyadaki hâli (deneme ve denetim bunları okur)
var meter: RowMeter:
	get: return kizak.meter if kizak else null
var sled: Node3D:
	get: return kizak.sled if kizak else null
var need_roller: bool:
	get: return kizak != null and kizak.need_roller
var roller_held: bool:
	get: return kizak != null and kizak.roller_held
var rollers_set: int:                  # kızağın önüne konan kütük (35O.2: 4, 35O.1: 2, yoksa 3)
	get: return kizak.rollers_set if kizak else 0
var slips: int:
	get: return kizak.slips if kizak else 0
var _on_rope: bool:
	get: return kizak != null and kizak.on_rope
var phase := "intro"
var _outcome := ""
var stakes := 0
var carrying := ""
var _carry: Node3D
var _holes: Array[Node3D] = []         # meta "done": delik tutuldu (biri çakıyor), "dolu": kazık çakıldı (sayılan bu)
var _yigin: Array[Node3D] = []         # yığının üstünden alınabilen kazıklar: alındıkça yığın azalır
var _azap: Person                      # çiti çakan azap: oyuncu işi bırakırsa sürdürür
var _azap_is := false
var _son_kazik: Node3D
var haul_x: float:
	get: return HAUL_FROM + (float(kizak.yol) if kizak else 0.0)
## Dallanma v3: Edirne yolunun (35o) izi. Köprü kırıldıysa ya da araba kaydıysa (35O.2) kızağın kayağı çatlak: kütük
## sık gerekir; yol temiz geçtiyse (35O.1) öküzcüler Tolga'yı tanır, kütük seyrek.
var _roller_every := ROLLER_EVERY
var _master := false          # 34O.2: Urban nişanı Tolga'ya bırakmadı
var _acc := 0.0
var hit := false
var _photo := ""
var _focus := ""
var _ball_t := 4.0
var _ball_n := 0
var _t := 0.0
var _yigin_sol: Array[Node3D] = []
var _kazicilar: Array[Node3D] = []     # 6 Nisan: toprağa giren ordu
var _seyirci: Array[Soldier] = []
var _ox_teams: Array[Dictionary] = []  # yakın, canlı öküz takımları (koşumlu, kızak çekerek yürür)
var _herd: Array[Node3D] = []          # uzak, durağan öküz sıraları (çoklu ağ)
var _okuz_durum := ""                  # "" → "konus" → ("su") → "geliyor" → "kosuldu" ya da "gec"
var _cekici: Node                      # CekiciTakim: kızağın önüne koşulan takım
var _okuz_el := 5.0                    # öküzcünün el sallamasına kalan
var _okuz_istem := ""
var _su_iz: Array = []
var _su_kutu: Node3D
var _kova: Node3D
var _kova_kutu: StaticBody3D
var _gyf := func(x: float, z: float) -> float: return gy(x, z)


func _ready() -> void:
	GameState.snapshot(28)
	for iz: String in ["ch28o_yol", "ch28o_koku"]:      # yeniden oynayan eski izi taşımaz
		GameState.flags.erase(iz)
	if GameState.autotest and GameState.autotest_variant.begins_with("okuz"):
		GameState.chapter_outcomes.erase(34)
		GameState.chapter_outcomes.erase(35)
		if GameState.autotest_variant == "okuz_kolonya":
			GameState.gain("cologne", "test")
	if GameState.autotest and GameState.autotest_variant.begins_with("edirne"):
		var bad := GameState.autotest_variant == "edirne"
		if GameState.autotest_variant == "edirne_usta":      # 34o'da topu ustalara bırakan oyuncu
			GameState.flags["nisan34"] = "usta"
		GameState.chapter_outcomes[34] = "34O.2" if bad else "34O.1"
		GameState.chapter_outcomes[35] = "35O.2" if bad else "35O.1"
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	sur = SurSet.sec("28o", ESKI_SUR, "mesoteikhion", true)
	if sur.eski_mi:
		walls = LandWalls.new()
		_O = Vector3.ZERO
	else:
		var ss := SurSetSahne.new()
		ss.sur = sur
		ss.dolgu = 0.0             # 11 Nisan: hendek dolgusu yok
		ss.kalas = false           # kalas köprü yok (36b'nin huruçu 9 Nisan'daydı; köprü içeri alındı)
		walls = ss
		O = sur.ova_ofs()
		_O = O
		HAUL_Z = HAUL_Z_E + O.z
	walls.intact = true
	walls.gun_gate = true                                   # mevzinin yan sepet duvarları arkada açık: kızak oradan girer
	walls.field_keep = [Rect2(-18.0, 120.0, 52.0, 9.0)]     # kızak yolu, çeken bölük, öne koşulan öküzler: ova eşyası konmaz
	add_child(walls)
	# Kuşatma sürerken şehir ve surlar arası Bizans'ın: oyuncu gedikten ya da açık bir kapıdan içeri girerse savunucular
	# yakalayıp dışarı atar (Trespass)
	Trespass.attach(self, player, hud)
	walls.make_day()
	walls.set_repair(0)
	gun = walls.far_gun
	# Şahi henüz yolda: mevzi (döşeme, siperlik, sepetler, barut) hazır, namlu ve kızağı yok. Eskiden bütün model gizlenip
	# katı parçaları açık kalıyordu: kazık çakarken boş mevzide görünmez duvarlara çarpılıyordu.
	walls.gun_present(false)
	drill = GunDrill.new()
	hud.add_child(drill)
	drill.fired.connect(func(a: float): _acc = a)
	urban = Person.new({"coat": Color("6a4a2c"), "pants": Color("3a2a1e"), "hat": "kalpak", "face": "urban", "mustache": true, "beard": true,
		"hair": Color("8a5a2a"), "apron": Color("4a3020"), "skin": Color("e8b894")})
	urban.set_meta("spk", "SPK_URBAN")
	add_child(urban)
	urban.look_target = player
	# Bataryanın arkasındaki yol (kızağın çekildiği yer) yürünür: arazinin çarpışması yalnız topun çevresinde var
	var pad := Props.solid(self, Vector3(40.0, 0.4, 26.0), Vector3(3.0, -0.2, 121.0) + O, Color.WHITE)
	pad.get_child(0).visible = false
	_gezme_kur()
	_build_stakes()
	kizak = KizakCekme.kur(self, Vector3(HAUL_FROM, gy(HAUL_FROM, HAUL_Z), HAUL_Z), {"mesafe": HAUL_TO - HAUL_FROM, "kutuk_ara": ROLLER_EVERY, "zemin": _gyf,
		"yazi": {"cek": "UI_OBJ28O_HAUL", "yardimci": "UI_OBJ28O_AZAP", "cekici": "UI_OBJ28O_OKUZ_CEK", "cekici_kutuk": "UI_OBJ28O_OKUZ_KUTUK", "bensiz": "UI_OBJ28O_BENSIZ_CEK"},
		"once": _kova_yere, "hedef_al": _kizak_hedefi,
		"bot_durur": GameState.autotest and GameState.autotest_variant.begins_with("okuz"), "usta": urban, "yardimci": _azap, "kendiliginden": false, "bot_kayar": GameState.autotest and GameState.autotest_variant == "lose",
		"soz": {"kutuk": ["SPK_URBAN", "D28O_U_ROLLER", 3.0], "kayma": ["SPK_URBAN", "D28O_U_SLIP", 3.0], "kondu": ["SPK_TOLGA", "D28O_T_ROLLER", 2.0]}})
	kizak.kaydi.connect(func() -> void: preload("res://scripts/ui/tutanak.gd").yaz("burun", 1.0))
	_haul_show(false)        # Şahi 6 Nisan'da daha yolda: kızak ve çeken bölük 11 Nisan'da görünür (açılışta duruyordu)
	_build_oxen()
	_build_ground()
	_mevzi_bos(true)
	walls.gulle_yani(-1, GULLE_R)
	horse = Horse.new(Color("e4e0d8"), Color("b3262d"), "at_sultan")
	add_child(horse)
	sultan = Person.new({"coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "sultan", "face": "fatih", "mustache": true,
		"robe": Color("c8323a"), "hair": Color("2a1e14"), "skin": Color("e0b08a")})
	sultan.set_meta("spk", "SPK_FATIH")
	horse.mount(sultan)
	horse.visible = false
	for spec in [[Vector3(-40.0, 0, 123.0), Color("b3262d"), Color("2e6a3a")], [Vector3(40.0, 0, 123.0), Color("6a4a3a"), Color("f0ece0")]]:
		walls.field.formation(spec[0], spec[1], 8, 4, spec[2])
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		if _yuru_on():
			_yuru_surucu()
		_run()


static func gy(x: float, z: float) -> float:
	return SiegeField.ground(x - _O.x, z - _O.z) + _O.y


# ================================================================ sahne

## Kazık yığını ve siperin ardında dört delik (kazık çit, setin hemen gerisinde)
func _build_stakes() -> void:
	var pile := Vector3(18.0, 0, 120.5) + O
	pile.y = gy(pile.x, pile.z)
	# Yontulmuş, sivri uçlu kazıklar yan yana, üst üste (yedisi aynı çizgide iç içeydi)
	var yk: Array = []
	for i in 12:
		var sira := 0 if i < 5 else (1 if i < 9 else 2)
		var kz: float = (i - [0, 5, 9][sira]) * 0.2 - [0.4, 0.3, 0.2][sira]
		var ky := 0.1 + sira * 0.165
		var kx := randf_range(-0.12, 0.12)
		yk.append([pile + Vector3(-1.05 + kx, ky, kz + randf_range(-0.02, 0.02)), pile + Vector3(0.95 + kx, ky + randf_range(-0.01, 0.02), kz + randf_range(-0.04, 0.04)), 0.085, 0.3])
		if i >= 12 - STAKES:      # üsttekiler tek tek alınır
			_yigin.append(Mutfak.direkler(self, [yk.pop_back()], Color("8a6844"), 283 + i))
	Mutfak.direkler(self, yk, Color("8a6844"), 281)
	Props.interactable(self, "stakes", Vector3(2.0, 1.2, 1.4), pile + Vector3(0, 0.5, 0))
	# Soldaki delik için küçük ikinci yığın (kazık topun döşemesinin öbür yanına yirmi metre taşınıyordu)
	var sol: Vector3 = YIGIN[1] + O
	sol.y = gy(sol.x, sol.z)
	for i in 4:
		var sz := (i - 1.0) * 0.2 if i < 3 else 0.1
		var sk := [[sol + Vector3(-0.95, 0.1 if i < 3 else 0.265, sz), sol + Vector3(1.0, 0.1 if i < 3 else 0.265, sz + 0.03), 0.085, 0.3]]
		_yigin_sol.append(Mutfak.direkler(self, sk, Color("8a6844"), 301 + i))
	Props.interactable(self, "stakes", Vector3(2.0, 1.2, 1.4), sol + Vector3(0, 0.5, 0))
	for i in STAKES:
		var h := Node3D.new()
		add_child(h)
		# Sepet sırasının hemen ardında, topun kalas döşemesinin iki yanında (ikisi döşemenin içinde kalıyordu)
		var x: float = [-1.5, 2.5, 15.5, 19.5][i % 4]
		h.global_position = Vector3(x, gy(x, 113.2 + O.z), 113.2 + O.z)
		Props.cyl(h, 0.22, 0.04, Vector3(0, 0.02, 0), Color("3a2a1a"), Vector3.ZERO, 8)
		Props.interactable(h, "hole_%d" % i, Vector3(1.2, 1.2, 1.2), Vector3(0, 0.5, 0))
		_holes.append(h)
		if i == 0:      # bunu azaplar çoktan çakmış: surdan gelen gülle devirecek, oyuncu yeniden dikecek
			h.set_meta("bekliyor", true)
			_kazik_dik(h, -0.15)
	_cit()


## Çit yarım: iki yanı çakılmış, dört yeri boş. Boşluk gözle görülür (düz toprakta dört koyu lekeydi, işin nedeni anlaşılmıyordu)
func _cit() -> void:
	var ck: Array = []
	for a: float in [-2.9, 14.9]:      # yan sepet duvarlarının içi
		var bas := INF
		for i in 18:
			var x := a + i * 0.4
			if x > 17.2 and x < 17.4:
				continue               # azabın çaktığı (aşağıda)
			var bosluk := x > 21.0 or (x > 3.2 and x < 14.0) or _holes.any(func(h: Node3D) -> bool: return absf(h.global_position.x - x) < 0.55)
			if not bosluk:
				bas = minf(bas, x)
				var p := Vector3(x + randf_range(-0.04, 0.04), gy(x, 113.2 + O.z), 113.35 + O.z + randf_range(-0.03, 0.03))
				var u := Vector3(randf_range(-0.04, 0.04), 0.95, -0.31).normalized()
				ck.append([p + u * randf_range(0.68, 0.8), p - u * 0.5, 0.075])
			elif bas < INF:
				var o := (bas + x - 0.4) * 0.5
				Mutfak.kati(self, Vector3(x - 0.4 - bas + 0.12, 0.8, 0.3), Vector3(o, gy(o, 113.2 + O.z) + 0.4, 113.25 + O.z))
				bas = INF
			if x > 21.0:
				break
	Mutfak.direkler(self, ck, Color("8a6844"), 284)
	# İki boşluğun arasındaki son kazığı azap çakıyor: iş oyuncuya onun elinde görünür
	_son_kazik = Node3D.new()
	add_child(_son_kazik)
	_son_kazik.global_position = Vector3(17.3, gy(17.3, 113.2 + O.z), 113.2 + O.z)
	_azap = Stage._st_person(self, Color("6a5040"), "turban", Vector3.ZERO)
	_azap.look_target = player
	_azap.global_position = _vurus_yeri(_kazik_dik(_son_kazik, 0.0))
	_azap.rotation.y = PI
	Props.interactable(_azap, "azap", Vector3(1.0, 1.8, 1.0), Vector3(0, 0.9, 0))


## Deliğe dikilen kazık: sivri ucu toprakta, küt başı yukarıda (tokmak başına iner), sura doğru yatık. y: ortasının yüksekliği
func _kazik_dik(h: Node3D, y: float) -> Node3D:
	var st := Node3D.new()
	h.add_child(st)
	st.name = "Kazik"
	st.position = Vector3(0, y, 0.15)
	st.rotation_degrees.x = -18.0
	Mutfak.direkler(st, [[Vector3(0, 0.9, 0), Vector3(0, -0.9, 0), 0.075, 0.3]], Color("8a6844"), 290 + randi() % 9)
	return st


## Azabın kazığı çakarken durduğu yer: kazığın başı vuran kolunun önünde (WallFight.KAZIK ölçüsü; yüzü sura, −Z)
func _vurus_yeri(st: Node3D) -> Vector3:
	var t := st.to_global(Vector3(0, 0.9, 0))
	var p := Vector3(t.x + WallFight.KAZIK.x, 0, t.z + WallFight.KAZIK.z)
	p.y = gy(p.x, p.z)
	return p


func _bos_delikler() -> Array:
	return _holes.filter(func(h: Node3D) -> bool: return not h.has_meta("done") and not h.has_meta("bekliyor"))


## Üç kazık çakılınca surdan gelen gülle çitin sol ucundaki kazığı devirir: dördüncü iş onu yerden kaldırıp yeniden çakmak
func _kazik_devir() -> void:
	var h := _holes[0]
	if not h.has_meta("bekliyor") or h.has_meta("gulle_yolda") or phase != "stakes":
		return
	h.set_meta("gulle_yolda", true)
	if not Stage.fast():
		await get_tree().create_timer(0.7, false).timeout
	if phase != "stakes" or not h.has_meta("bekliyor"):
		return
	var yer := h.global_position + Vector3(-1.0, 0, -0.8)
	yer.y = gy(yer.x, yer.z)
	var dev := func():
		if not is_instance_valid(h) or not h.has_meta("bekliyor"):
			return
		h.remove_meta("bekliyor")
		h.set_meta("dusuk", true)
		var st := h.get_node("Kazik") as Node3D
		var tw := st.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(st, "position", Vector3(0.35, 0.09, 0.8), 0.45)
		tw.tween_property(st, "rotation_degrees", Vector3(-88.0, 24.0, 0), 0.45)
		tw.chain().tween_callback(func(): Audio.sfx_at("kalas", h, -8.5, 1.07))
		Fx.trauma(0.4)
		_update_objective()
		player.odak_yenile()
	if Stage.fast():
		dev.call()
		return
	_ball_t = 7.0
	_surdan_gulle(yer, dev)


## Surdaki Bizans topu atar: ağzında duman, gülle görünerek gelir, toprağı yarıp seker (taş gülle patlamaz). Askerler eğilir
func _surdan_gulle(yer: Vector3, inince := Callable()) -> void:
	var k := Vector3(yer.x * 0.4 + randf_range(-9.0, 9.0), sur.dis_yol_y() + 1.1, sur.dis_sur_z1() + 0.3)
	Vfx.dust(self, k + Vector3(0, 0, 1.0), 1.6)
	Audio.sfx_at("top_orta", k, 0.0)
	Audio.sfx("gulle_gec", -10.0, 0.93)
	DostTepki.tehdit(get_tree(), yer, "top", 1.2)
	hud.bark("SPK_SOLDIER", "D28O_S_BALL", 1.6)
	player.duck(0.3, 0.9)           # "Gülle! Eğil!": Tolga da eğilir
	GulleIzi.ucur(self, k, yer, 1.2, 0.16, _gyf, player.global_position, func():
		Fx.trauma(0.25)
		if inince.is_valid():
			inince.call())


## 6 Nisan: mevzi daha kazılıyor. Barut, yağ küpü, taş gülleler ve siperlik beş gün sonra topla gelir; içeride üç azap toprağa girer
func _mevzi_bos(bos: bool) -> void:
	var fg := walls.far_gun
	if fg == null:
		return
	for c in fg.get_children():
		var n := c as Node3D
		if n == null:
			continue
		var p := n.position
		var esya := n.name == "Screen" or (p.x < -3.0 and p.x > -3.9 and p.z > -2.6 and p.z < 4.0) or (p.x > 4.2 and p.x < 5.4 and p.z > -1.5 and p.z < 0.8)
		if not esya:
			continue
		n.visible = not bos
		for cs in n.find_children("*", "CollisionShape3D", true, false):
			(cs as CollisionShape3D).set_deferred("disabled", bos)
	if bos and _kazicilar.is_empty():
		var kac := 0
		for q: Array in [[Vector3(5.6, 0, 114.6), -2.6, "azap"], [Vector3(8.6, 0, 113.9), 2.9, "turban"], [Vector3(12.0, 0, 114.8), 2.4, "azap"]]:
			var kp: Vector3 = q[0] + O
			kp.y = gy(kp.x, kp.z)
			var s := Soldier.new([Color("6a4a3a"), Color("b3262d"), Color("6a5040")][kac], "stand", q[2])
			kac += 1
			s.set_meta("no_talk", true)
			add_child(s)
			s.global_position = kp
			s.rotation.y = q[1]
			s.give_tool("shovel")
			DostTepki.tak(s, player, {"is": true})
			_kazicilar.append(s)
			var ck: Node3D = preload("res://scripts/level/karadan_kit.gd").krater(self, kp + Vector3(sin(float(q[1])), 0.0, cos(float(q[1]))) * 1.0, 0.8, Color("5a4a34"), 7 + _kazicilar.size())
			_kazicilar.append(ck)
	for k in _kazicilar:
		k.visible = bos

## Kazık işinin şimdiki yeri: el boşsa yığın, doluysa en yakın boş delik (hepsi tutulduysa azabın çaktığı)
func _kazik_yeri() -> Vector3:
	var y := _bos_delikler()
	if y.is_empty():
		y = _holes.filter(func(h: Node3D) -> bool: return not h.has_meta("dolu") and not h.has_meta("bekliyor"))
	elif carrying == "" and not (y[0] as Node3D).has_meta("dusuk"):
		var yp: Vector3 = YIGIN[0 if y.any(func(h: Node3D) -> bool: return h.global_position.x > 9.0) else 1] + O
		return Vector3(yp.x, gy(yp.x, yp.z), yp.z)
	if y.is_empty():
		return Vector3.INF
	y.sort_custom(func(a: Node3D, b: Node3D) -> bool: return player.global_position.distance_squared_to(a.global_position) \
		< player.global_position.distance_squared_to(b.global_position))
	return (y[0] as Node3D).global_position


## Yığının üstünden bir kazık eksilir (oyuncu ya da azap aldı)
func _yigindan(sol := false) -> void:
	var yg := _yigin_sol if sol else _yigin
	while not yg.is_empty():
		var k: Node3D = yg.pop_back()
		if is_instance_valid(k):
			k.queue_free()
			return


# ---------------------------------------------------------------- azap: oyuncu işi bırakınca iş yine dünyada yürür

func _azap_git(yol: Array, hiz := 1.9) -> void:
	for p: Vector3 in yol:
		await Stage.walk_on_ground(_azap, p, _gyf, hiz)


## Tokmakla n vuruş; her vuruşta kazık derinlik/n gömülür (vuruş anı Rig._vurus ile aynı saatten). Sonra tokmağa dayanıp bekler
func _azap_vur(st: Node3D, n: int, derinlik: float) -> void:
	_azap.global_position = _vurus_yeri(st)
	_azap.rotation.y = PI
	_azap.set_meta("no_yield", true)
	if _azap.activity != "hammer":
		_azap.set_activity("hammer")
		_azap.give_tool("mallet", {"activity": "hammer", "sap_aci": WallFight.TOKMAK_SAP, "sap_don": WallFight.SAP_DON})
	_azap.rig.is_dinlen = false
	for i in n:
		_azap.is_hedefi(st.to_global(Vector3(0, 0.9, 0)))
		var t := 0.0
		var ph0 := 1.0
		while t < 2.6 and not Stage.fast():
			await get_tree().process_frame
			if get_tree().paused:      # menüde süre işlemez
				continue
			t += get_process_delta_time()
			var ph := fmod(_azap.rig._t * 0.85, 1.0)      # "hammer" temposu; 0,86: tokmak kazığın başında
			if ph0 < 0.86 and ph >= 0.86:
				break
			ph0 = ph
		st.position.y -= derinlik / n
		var tp := st.to_global(Vector3(0, 0.9, 0))
		Vfx.dust(self, tp, 0.05)
		Audio.sfx_at("balta", st, -1.0, lerpf(1.0, 0.75 + 0.05 * (i % 3), 0.35))
	_azap.rig.is_dinlen = true


## Evre başında iki boşluğun arasındaki kazığı çakıyor: bitirmeden başka iş almaz
func _azap_ilk() -> void:
	_azap_is = true
	await _azap_vur(_son_kazik.get_node("Kazik"), 7, 0.15)
	_azap_is = false
	if _focus == "azap":      # elinde kazıkla bekleyene istem çıksın
		player.odak_yenile()


## Oyuncu kazık işini bırakmış: azap yığından bir kazık alır, boş bir deliğe çakar. Son boş delik oyuncunundur; oyuncu çekip
## gittiyse (hepsi) onu da çakar, devrilen kazığı da kaldırır
func _azap_kazik(hepsi := false) -> void:
	var bos := _bos_delikler()
	if _azap_is or phase != "stakes" or bos.size() < (1 if hepsi else 2):
		return
	_azap_is = true
	# Oyuncunun yöneldiği (ona en yakın) delik değil, kalanların yığına en yakını
	if not hepsi:
		bos.erase(bos.filter(func(h: Node3D) -> bool: return h.global_position == _kazik_yeri()).pop_front())
	bos.sort_custom(func(a: Node3D, b: Node3D) -> bool: return absf(a.global_position.x - 18.0) < absf(b.global_position.x - 18.0))
	var h: Node3D = bos[0]
	h.set_meta("done", true)
	_update_objective()
	_azap.remove_meta("no_yield")
	if h.has_meta("dusuk"):      # güllenin devirdiği: deliğin başında kaldırılır, yığından kazık alınmaz
		h.remove_meta("dusuk")
		await _azap_git(_azap_yolu(h.global_position + Vector3(0.46, 0, 0.6)))
		var ks := h.get_node("Kazik") as Node3D
		var tk := ks.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		tk.tween_property(ks, "position", Vector3(0, 0.04, 0.15), 0.03 if Stage.fast() else 0.6)
		tk.tween_property(ks, "rotation_degrees", Vector3(-18.0, 0, 0), 0.03 if Stage.fast() else 0.6)
		await tk.finished
		await _azap_vur(ks, 4, 0.19)
		h.set_meta("dolu", true)
		_azap_is = false
		return
	var pile := Vector3(18.0, 0, 120.5) + O
	await _azap_git(_azap_yolu(pile + Vector3(1.6, 0, 1.3)))
	_yigindan()
	YukTasi.omuzla(_azap, "kazik")
	Audio.sfx_at("kalas", _azap, -1.5, 0.90)
	await _azap_dik(h)


## Oyuncu omzundaki kazığı azaba verir: sen taşırsın, o çakar
func _kazik_ver() -> void:
	var bos := _bos_delikler().filter(func(h: Node3D) -> bool: return not h.has_meta("dusuk"))
	if _azap_is or carrying != "stake" or bos.is_empty():
		return
	_azap_is = true
	bos.sort_custom(func(a: Node3D, b: Node3D) -> bool: return absf(a.global_position.x - _azap.global_position.x) < absf(b.global_position.x - _azap.global_position.x))
	(bos[0] as Node3D).set_meta("done", true)
	_drop()
	hud.set_prompt("")
	_azap.remove_meta("no_yield")
	YukTasi.omuzla(_azap, "kazik")
	Audio.sfx_at("kalas", _azap, -1.5, 0.90)
	_update_objective()
	await _azap_dik(bos[0])


## Azabın yolu: topun döşemesinin öbür yanına mevzinin arkasından dolanır (oyuncu yolun üstündeyse onun da arkasından)
func _azap_yolu(son: Vector3) -> Array:
	var sag := _azap.global_position.x > 9.0
	if sag == (son.x > 9.0):
		return [son]
	var az := 122.9 + O.z if absf(player.global_position.z - 122.9 - O.z) > 1.4 else player.global_position.z + 1.9
	var ara: Array = [Vector3(19.6, 0, 122.0 + O.z), Vector3(18.0, 0, az), Vector3(1.2, 0, az)]
	if not sag:
		ara.reverse()
	return ara + [son]


## Omzundaki kazığı deliğe diker, çakar
func _azap_dik(h: Node3D) -> void:
	var hp := h.global_position
	var yer := hp + Vector3(0.46, 0, 0.6)
	await _azap_git(_azap_yolu(yer) if hp.x < 9.0 else _azap_yolu(yer + Vector3(0, 0, 3.0)) + [yer])
	var yuk := _azap.drop_carry()
	if yuk:
		yuk.queue_free()
	await _azap_vur(_kazik_dik(h, 0.04), 4, 0.19)
	h.set_meta("dolu", true)
	_azap_is = false


## Kızak yolu: kütüklerin üstünde döndüğü, don yağı sürülmüş iki sıra kalas; yağ aralara taşmış (top çamura gömülmesin diye
## yol böyle döşenirdi). Yalnız çekme sahnesinde.
# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	# Nihat telsizde kart ve kararma sürerken konuşur: perde açılınca duyulan ilk söz Urban'ın emridir (iş yarılanınca geliyordu)
	if not GameState.autotest:
		hud.soz_akisi([["SPK_NIHAT", "D28O_N_01"]])
	await hud.card([[tr("UI_CH28O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH28O_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	Audio.ambience("amb_wall_day")
	# Urban yığınla deliklerin arasında: emri yanında duyulur, soru yanından geçerken sorulur
	urban.global_position = Vector3(16.4, gy(16.4, 118.0 + O.z), 118.0 + O.z)
	player.global_position = Vector3(17.0, gy(17.0, 123.2 + O.z) + 0.05, 123.2 + O.z)
	player.face(urban.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık (kazık ve kütük elsiz havada duruyordu)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# Açılış sözleri oyuncu serbestken söylenir (kazık işi ekranda)
	if not GameState.autotest:
		_acilis_sozu()
	else:
		hud.say_chain([["SPK_NIHAT", "D28O_N_01"], ["SPK_URBAN", "D28O_U_01"], ["SPK_TOLGA", "D28O_T_01"]])
		while hud.chain_busy():      # test botu ışınlanır: konuşan görüşten çıkmasın
			await get_tree().process_frame
	await _stakes_phase()
	await _haul_phase()
	await _first_shot()
	await _end_chapter()


func _acilis_sozu() -> void:
	await hud.soz_bitsin()
	await hud.soz_akisi([["SPK_URBAN", "D28O_U_01", func(): urban.emote("point")]])
	# "Usta, bu kazıklar...": ilk kazık elindeyken, Urban'ın yanından geçerken
	var t := 0.0
	while t < 12.0 and phase == "stakes" and stakes < 1 and not (carrying == "stake" and player.global_position.distance_to(urban.global_position) < 6.0):
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	if phase == "stakes":
		await hud.soz_akisi([["SPK_TOLGA", "D28O_T_01"]])


## 1. Kazıklar (6 Nisan). Arada surdan bir gülle düşer.
func _stakes_phase() -> void:
	phase = "stakes"
	player.frozen = false
	# İş dünyadan okunur: çakılı kazık sayılır (kim çaktıysa). Boş duran oyuncuya Urban seslenir, sonra azap kendisi çakar
	var isi := IsDurumu.tak(self, {"ad": "kazik", "nesneler": _holes, "oldu": func(h: Node3D) -> bool: return h.has_meta("dolu"),
		"yaz": func(n: int, _g: int) -> void:
			stakes = n
			_update_objective()
			if n == STAKES - 1:
				_kazik_devir(),
		"iz": func() -> Array: return [carrying, _hammering],
		"yer": _kazik_yeri,
		"canli": func() -> bool: return not player.frozen and not player.is_down and not hud.is_faded() and not hud.chain_busy(),
		"kademeler": [[14.0, func() -> void: IsDurumu.seslen([urban], player)], [26.0, _azap_kazik]], "tekrar": 12.0,
		"erken": func() -> void:
			for h: Node3D in _holes:
				if h.has_meta("dolu"):
					continue
				h.set_meta("done", true)
				if h.has_node("Kazik"):      # soldaki: ayakta ya da devrik
					var ks := h.get_node("Kazik") as Node3D
					ks.position = Vector3(0, -0.15, 0.15)
					ks.rotation_degrees = Vector3(-18.0, 0, 0)
				else:
					_kazik_dik(h, -0.15)
				h.remove_meta("bekliyor")
				h.set_meta("dolu", true)})
	_azap_ilk()
	while is_instance_valid(isi) and not isi.bitti:
		await get_tree().process_frame
		if GameState.autotest and GameState.autotest_variant == "birak":
			_azap_kazik(true)
		elif GameState.autotest and not _hammering and not _yuru_on() and not _bos_delikler().is_empty():      # bot tokmak inerken yeni kazık almaz
			if carrying == "" and not (_bos_delikler()[0] as Node3D).has_meta("dusuk"):
				_on_interact("stakes")
			else:
				_on_interact("hole_%d" % _holes.find(_bos_delikler()[0]))
	# Son tokmak bitmeden kapanış başlamasın: tokmak 0,8 sn sonra oyuncuyu yeniden serbest bırakıyordu (replikler
	# sürerken hedefsiz serbest oyuncu)
	while _hammering:
		await get_tree().process_frame
	_drop()
	hud.set_objective("")
	hud.set_prompt("")
	player.frozen = GameState.autotest      # iş bitti: sözler oyuncu serbestken söylenir
	if GameState.autotest:
		await hud.soz_akisi([["SPK_URBAN", "D28O_U_STAKES"], ["SPK_TOLGA", "D28O_T_STAKES"]])
	else:
		# "Beş gün sonra topu getiriyoruz... Dinlen": Tolga'nın cevabı gün geçerken (kararma ve kartta) duyulur, boşta beklenmez
		await hud.soz_bitsin()
		var gec := [false]
		hud.soz_akisi([["SPK_URBAN", "D28O_U_STAKES", func(): urban.emote("nod")], ["SPK_TOLGA", "D28O_T_STAKES", func(): gec[0] = true]])
		Stage.oyuncu_don(player, urban.global_position + Vector3(0, 1.55, 0), 0.7)      # iş bitti: sözü söyleyene bakar
		var soz_t := 0.0
		while not gec[0] and hud.chain_busy() and soz_t < 2.6:      # sözün gerisi kararmada ve gün kartında duyulur (5 sn işsiz kalıyordu)
			await get_tree().process_frame
			if not get_tree().paused:
				soz_t += get_process_delta_time()
	player.frozen = true
	if _yuru_on() and not _kare_mi():
		_yuru_bitir()
		await get_tree().create_timer(60.0).timeout


## 2. Şahi'yi çekmek (11 Nisan)
func _haul_phase() -> void:
	await hud.fade_to(1.0, 0.8)
	await hud.card([[tr("UI_CH28O_HAUL"), 26, Color("f2e6c9")]], 1.8)
	await hud.soz_bitsin()      # Tolga'nın cevabı kartın üstünde biter (kart silinince siyah ekranda kalıyordu)
	hud.clear_card()
	phase = "haul"
	_mevzi_bos(false)
	_haul_show(true)
	# Azap 11 Nisan'da kızağın arka yanında: öne konmayan kütüğü o taşır
	while _azap_is:
		await get_tree().process_frame
	(_azap.get_node("Interact_azap") as StaticBody3D).collision_layer = 0      # kazık bitti: ona verilecek bir şey yok
	kizak.yardimci_yeri()
	# Oyuncu bölüğün yanında, biraz açıkta: kızağı, halatları ve çeken iki sırayı birlikte görür. Halatın başına yürürse iki
	# eliyle tutar. (Halat ucunda başlatmak denendi: görüş halatçı sırasıyla kapanıyor, çizim yükü %35 artıyordu.)
	# Kızağın, halatçıların ve öküzlerin yerinde durmuyorsa olduğu yerde uyanır
	var ps := Vector3(haul_x + 7.5, 0, HAUL_Z + 7.0)
	var pz := player.global_position.z - HAUL_Z
	var tasindi := GameState.autotest or player.global_position.distance_to(kizak.sled.global_position) > 24.0 or (pz > -4.8 and pz < 12.0 and player.global_position.x < haul_x + 21.0)
	if tasindi:
		player.global_position = Vector3(ps.x, gy(ps.x, ps.z) + 0.05, ps.z)
		player.face(Vector3(haul_x + 5.5, 1.0 + O.y, HAUL_Z))
	kizak.hazirla()
	# "Altmış öküz bunu Edirne'den getirdi": bakış replik boyunca öküzlere (kızak yolunun gerisinde, takımlar çekerek
	# gelir, ötede çiftler dinlenir); Urban o yanda konuşur. Replikten sonra bakış kızağa döner.
	urban.global_position = Vector3(haul_x + 1.0, gy(haul_x + 1.0, HAUL_Z + 6.0), HAUL_Z + 6.0)
	if tasindi:
		player.face(Vector3(-6.0, 0.9 + O.y, HAUL_Z + 7.5))      # solda öküzler, ortada Urban, sağda kızaktaki top
	await hud.fade_to(0.0, 0.8)
	if not tasindi:
		Stage.oyuncu_don(player, kizak.sled.global_position + Vector3(3.0, 1.2, 0), 0.9)
	# Oyuncu serbest, işi hemen belli: halata asılır, ritim Urban konuşurken başlayabilir (yirmi dört saniye işsizdi)
	player.frozen = GameState.autotest
	var yol: Array = [["SPK_URBAN", "D28O_U_HAUL"]]
	match Siege.outcome(35):
		"35O.2":
			_roller_every = 3.0
			yol.append(["SPK_URBAN", "D28O_U_ROAD_BAD", func(): urban.emote("facepalm")])
		"35O.1":
			_roller_every = 6.0
			yol.append(["SPK_URBAN", "D28O_U_ROAD_OK"])
	if GameState.autotest:
		await hud.soz_akisi([yol[0]])
		player.face(Vector3(haul_x + 5.5, 1.0 + O.y, HAUL_Z))
		if yol.size() > 1:
			await hud.soz_akisi([yol[1]])
	else:
		hud.soz_akisi(yol, {"is": true})
	player.frozen = false
	kizak.a["kutuk_ara"] = _roller_every
	kizak.basla()
	if GameState.autotest and GameState.autotest_variant.begins_with("okuz"):
		_bot_okuz()
	elif GameState.autotest and GameState.autotest_variant == "birak":
		kizak.bensiz(true)
	await kizak.cekildi
	# "birak": yolun çoğunu bölük onsuz çekti. Bir ara uzaklaşıp dönen, topu yine kendi çekmiştir
	GameState.flags["ch28o_yol"] = "okuz" if kizak.cekici_m >= 3.0 else ("birak" if kizak.bensiz_kaydi and kizak.bensiz_m >= (HAUL_TO - HAUL_FROM) * 0.5 else "halat")
	_su_bitir()
	if _cekici:
		_cekici.coz()
	# "Yerinde": söz, top döşemede ve sura dönükken söylenir (kızak daha 6,5 m geride, namlu yana bakarken söyleniyordu)
	player.frozen = GameState.autotest
	if not GameState.autotest:
		await get_tree().create_timer(0.7, false).timeout
	var gorur := not GameState.autotest and _gorur_mu(kizak.sled.global_position)      # uzakta ve arkası dönükse kararma da yok
	if gorur:
		await hud.fade_to(1.0, 0.6)
	_yerine_kur()
	if gorur:
		await hud.fade_to(0.0, 0.8)
	if not GameState.autotest:
		await _yanina_gel()
	await hud.soz_akisi([["SPK_URBAN", "D28O_U_PLACED" if slips == 0 else "D28O_U_PLACED_SLIP", func():
		for i in _seyirci.size():
			_seyirci[i].get_tree().create_timer(0.3 + 0.25 * i, false).timeout.connect(_seyirci[i].emote.bind("cheer"))]])
	player.frozen = GameState.autotest


## Kızakla top yer değiştirirken oyuncu görür mü: yakınsa ya da o yana bakıyorsa
func _gorur_mu(p: Vector3) -> bool:
	var d := p - player.camera.global_position
	return d.length() < 25.0 or (-player.camera.global_basis.z).angle_to(d) < deg_to_rad(60.0)


## Top oyuncusuz yerine vardıysa Urban sözünü o gelince söyler; gelmezse 25 sn sonra yine söyler
func _yanina_gel() -> void:
	if player.global_position.distance_to(gun.global_position) < 25.0:
		return
	hud.set_objective(tr("UI_OBJ28O_GEL"), urban, 1.9)
	var t := 0.0
	while t < 25.0 and player.global_position.distance_to(gun.global_position) > 14.0:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	hud.set_objective("")


## Top kızaktan döşemeye indi, namlusu sura dönük; çekenler çevresinde soluklanır, oyuncu bataryanın arkasından bakar
func _yerine_kur() -> void:
	phase = "yerinde"
	_haul_show(false)
	_azap.visible = false
	walls.gun_present(true)
	gun = walls.build_great_gun(true)      # görünmez duvar yok: oyuncu bataryadan çıkıp gezebilir
	walls.gun_screen(true, 0.02)      # siperlik kalkık: namlunun ucunda sur görünür
	# Çeken bölükten altısı: halatı bıraktı, topun başında
	for yer: Vector3 in [Vector3(-2.5, 0, 4.4), Vector3(2.5, 0, 1.2), Vector3(-2.3, 0, -0.6), Vector3(3.0, 0, 3.9), Vector3(-3.6, 0, 6.2), Vector3(2.4, 0, -2.2)]:
		var s: Soldier = kizak.halatci_al()
		var g := gun.to_global(yer)
		g.y = gy(g.x, g.z)
		s.global_position = g
		s.face_toward(gun.to_global(Vector3(0, 0, yer.z - 0.8)))
		DostTepki.tak(s, player, {"kalkan": false, "izle": false})
		_seyirci.append(s)
	urban.global_position = gun.to_global(Vector3(2.3, 0, 5.6))
	urban.global_position.y = gy(urban.global_position.x, urban.global_position.z)
	var py := gun.to_local(player.global_position)
	if GameState.autotest or (absf(py.x) < 4.8 and py.z > -8.0 and py.z < 8.5):      # döşemenin ya da topun başındakilerin üstünde
		player.global_position = gun.to_global(Vector3(4.4, 0.05, 9.4))
		player.face(gun.to_global(Vector3(0.2, 2.2, -4.0)))
	player.show_remote(false)


## 3. İlk atış (12 Nisan): topu doldur, nişan al. Gülle sağlam sura iner; ilk toz bulutu tespit edilir.
func _first_shot() -> void:
	await hud.fade_to(1.0, 0.8)
	player.frozen = true
	phase = "shot"
	walls.gun_screen(false, 0.02)
	player.show_remote(true)
	# Mevzinin arkası açık (kızak oradan girdi): yanlarda ip çit; build_great_gun'ın görünmez sınırı artık görünür
	for sx: float in [-3.3, 21.3]:
		var ck: Array = []
		for i in 5:
			var cp := Vector3(sx, 0, 121.4 + i * 2.05) + O
			cp.y = gy(cp.x, cp.z)
			ck.append([cp + Vector3(0, -0.25, 0), cp + Vector3(randf_range(-0.05, 0.05), 1.2, randf_range(-0.05, 0.05)), 0.06])
			if i > 0:
				for y: float in [0.55, 1.0]:
					var bp := Vector3(sx, 0, 121.4 + (i - 1) * 2.05) + O
					bp.y = gy(bp.x, bp.z)
					Stage.rope(self, bp + Vector3(0, y, 0), cp + Vector3(0, y, 0), randf_range(0.05, 0.13), 0.02, Color("9a7e54"))
		Mutfak.direkler(self, ck, Color("6a4e32"), 282)
	var usta34 := String(GameState.flags.get("nisan34", "")) == "usta"      # 34o'da topu ustalara bıraktı: nişan yine Urban'da
	_master = Siege.outcome(34) == "34O.2" or usta34
	_setup_gun_crew()
	urban.global_position = gun.position + Vector3(4.8, 0, 4.4)
	horse.visible = true
	horse.global_position = gun.position + Vector3(-6.2, 0, 7.8)
	horse.rotation.y = PI
	_atis_seyirci()
	# Topun ardında, çalışma alanının yakınındaysa olduğu yerde uyanır (önde, uzakta, atın ve seyircilerin yerindeyse topun başında)
	var py := gun.to_local(player.global_position)
	var tasindi: bool = GameState.autotest or py.z < 2.0 or py.length() > 14.0 or absf(py.x) > 5.5 or py.z > 8.4 or absf(py.x) < 1.9
	if tasindi:
		player.global_position = gun.position + Vector3(3.0, 0.05, 6.0)
		player.face(_hedef() + Vector3(0, 4.0, 0))
	await hud.card([[tr("UI_CH28O_SHOT"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	await hud.fade_to(0.0, 0.8)
	var soz: Array = []
	if GameState.autotest:
		await hud.say("SPK_FATIH", "D28O_F_01")
	else:      # Sultan konuşurken de oyuncu serbest: atın üstündeki Sultan'a bir kez bakar
		player.frozen = false
		soz.append(["SPK_FATIH", "D28O_F_01", func(): Stage.oyuncu_don(player, sultan.global_position + Vector3(0, 1.5, 0), 0.9)])
	# Urban işi sayarken top doldurulmaya başlanır (on sekiz saniye donuktu)
	soz.append(["SPK_URBAN", "D28O_U_SHOT"])
	# Dallanma v3: Edirne'deki deneme atışının (34o) izi. Gülle kısa düştüyse Urban nişanı bırakmaz (Tolga yalnız doldurur);
	# direğin dibine indiyse nişan Tolga'nın, bant geniş.
	match Siege.outcome(34):
		"34O.2":
			soz.append(["SPK_URBAN", "D28O_U_EDIRNE_SHORT", func(): urban.emote("shrug")])
		"34O.1":
			if usta34:      # "direğin dibine sen indirdin" usta yolunda yalan olurdu
				hud._toast(tr("UI_28O_USTA_NISAN"), Color("ffd27a"), 4.5)
			else:
				soz.append(["SPK_URBAN", "D28O_U_EDIRNE_OK"])
	if GameState.autotest:
		await hud.soz_akisi(soz)
	else:
		hud.soz_akisi(soz, {"is": true})
	await top_isi.atis(0.25, 0.16)
	player.frozen = GameState.autotest      # top işi bitince oyuncuyu donduruyordu
	_sensiz = ""
	if not drill.physical:
		walls.fire_flash()
		Audio.sfx_at("sahi", gun, 2.5)
		Vfx.explosion(self, gun.position + Vector3(0, 1.6, -5.0), 1.6)
		player.shake(1.0)
		await get_tree().create_timer(1.6, false).timeout
	hit = _acc >= 0.5
	var at := LandWalls.BREACH + Vector3(randf_range(-1.5, 1.5), 3.5, 1.2) if hit else LandWalls.BREACH + Vector3(randf_range(-10.0, 10.0), 0.8, 7.0)
	if not sur.eski_mi:
		# yeni: isabet dış surun ova yüzünde (eski: yüzün 0,2 m önü, 3,5 m yükseklik); ıska hendeğe (D28O_U_MISS "Hendek."):
		# eski yer (BREACH z + 7 = eski hendeğin yakın yakasından 2 m, oranı 0,125) yeni hendekte aynı oranda, dibin 0,8 m üstü
		var hx := randf_range(-1.5, 1.5) if hit else randf_range(-10.0, 10.0)
		var hz := sur.dis_sur_z1() + 0.2 if hit else sur.hendek_z((LandWalls.BREACH.z + 7.0 - 20.0) / 16.0)
		at = Vector3(hx, 3.5 if hit else sur.hendek_dip_y() + 0.8, hz)
	if drill.physical and drill.last_impact != Vector3.INF:
		at = drill.last_impact
	walls.impact(at)
	Audio.sfx_at("gulle_duvar", at, -6.5)
	# Barut dumanını rüzgâr çabuk dağıtır: dokuz saniye duruyor, surdaki ilk toz tespit karesinde dumanın ardında kalıyordu
	for c in walls.get_children():
		if c is CPUParticles3D and (c as CPUParticles3D).one_shot and (c as CPUParticles3D).lifetime > 5.0:
			(c as CPUParticles3D).speed_scale = 2.2
	# Topun önündeki siperlik bölüm bitene dek açık kalır (kare alınırken ve tutanaktan sonra sur yerine kapak görünüyordu)
	var siper := walls.far_gun.get_node_or_null("Screen") as Node3D if walls.far_gun else null
	if siper:
		siper.process_mode = Node.PROCESS_MODE_DISABLED      # inen tween bekler
		siper.rotation.x = deg_to_rad(100.0)      # 78 derecede alt kenarı surdaki yaranın önüne geliyordu
	if hit:
		_scar(at)
	# Toz kare çekilene dek asılı kalır (1,6 sn'de sönüyordu, tespit edilecek bir şey kalmıyordu); yaraya bakılırken dağılmıştır
	GulleIzi.tozar(self, at + Vector3(0, 0.6, 0.6), 2.0, 3.0 if GameState.autotest else 18.0, Color(0.95, 0.92, 0.85) if hit else Color(0.72, 0.6, 0.44))
	var dz := drill.last_impact.z
	var soz_a := "D28O_U_HIT" if hit else ("D28O_U_MISS" if not drill.physical or dz == INF or (dz > sur.dis_sur_z1() + 1.0 and dz < sur.hendek_z1() + 6.0) else "")
	# "Hendek.": yalnız gülle surun önüne düştüyse. "Gördün mü?" derken bakış yarada kalır, oyuncu serbest: söz sürerken kareyi alır
	# (donuk oyuncunun başı surdan alınıp Urban'a çevriliyordu)
	urban.look_target = player
	if hit:
		for i in _seyirci.size() + top_isi.topcular.size():
			var k: Node3D = _seyirci[i] if i < _seyirci.size() else top_isi.topcular[i - _seyirci.size()]
			get_tree().create_timer(0.6 + 0.17 * i, false).timeout.connect(func():
				if is_instance_valid(k):
					k.call("emote", ["cheer", "surprise", "cheer", "point"][i % 4]))
	if not GameState.autotest:
		if player.global_position.distance_to(gun.global_position) < 12.0:
			Stage.oyuncu_don(player, at + Vector3(0, 1.5, 0), 0.6)
		if soz_a != "":
			hud.soz_akisi([["SPK_URBAN", soz_a]], {"is": true})
	elif soz_a != "":
		await hud.say("SPK_URBAN", soz_a)
	else:
		await get_tree().create_timer(1.6, false).timeout
	# Tespit: surdaki ilk toz bulutu (vurmadıysa da kaydedilir: ilk atış)
	var target := Node3D.new()
	add_child(target)
	target.global_position = at + Vector3(0, 1.5, 0)
	_yara = target.global_position
	player.frozen = false
	hud.set_objective(tr("UI_OBJ28O_PHOTO" if hit else "UI_OBJ28O_PHOTO_MISS"), target.global_position)    # ıska: toz surda değil
	cam = TespitCam.new(player, hud, target, "siege28o")
	hud.add_child(cam)
	cam.max_dist = 140.0
	cam.cone_deg = 10.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	var foto_yer := false
	var toz_t := 15.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # kare çekilene dek beklenir (30 sn dolunca iş sessizce kapanıyordu)
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		# Topun ardından sur görünmez: bir süre sonra namlunun yanındaki açıklık gösterilir (yürütülmez)
		var arkada := gun.to_local(player.global_position).z > 0.0
		if not GameState.autotest and t > 6.0 and arkada != foto_yer:
			foto_yer = arkada
			if arkada:
				hud.set_objective(tr("UI_OBJ28O_FOTO_YER"), gun.to_global(FOTO_YERI) + Vector3(0, 1.2, 0))
			else:
				hud.set_objective(tr("UI_OBJ28O_PHOTO" if hit else "UI_OBJ28O_PHOTO_MISS"), target.global_position)
		if t > toz_t:      # toz da kare çekilene dek tüter (ilk bulut 18 sn sürer): yaradan ufalanan kireç, hendekte savrulan toprak
			toz_t = t + 9.0
			GulleIzi.tozar(self, at + Vector3(0, 0.6, 0.6), 1.5, 9.5, Color(0.95, 0.92, 0.85) if hit else Color(0.72, 0.6, 0.44))
	cam.stop()
	hud.set_objective("")      # kare çekildi: Urban'ın sözü sürerken "Tespit" asılı kalmasın
	if not GameState.autotest:
		await hud.soz_bitsin()
	hud.set_objective("")      # siperlik bölüm sonuna dek açık: sözler sürerken surdaki yara görünür
	hud.set_prompt("")
	if GameState.autotest:
		player.frozen = true
		await hud.say("SPK_FATIH", "D28O_F_02")
		# "Günde yedi atış"ı topun öbür ucundan değil yanında anlatır (6.5 m; sahneleme raporu SAYDIST)
		await Stage.walk_player(player, urban.global_position, 2.0, urban.global_position + Vector3(0, 1.5, 0), 3.0)
		await hud.say("SPK_URBAN", "D28O_U_SEVEN")
		await hud.say("SPK_TOLGA", "D28O_T_END")
		await hud.say("SPK_NIHAT", "D28O_N_END")
	else:
		# "Günde yedi atış, Sultanım": Urban atın yanına yürüyüp Sultan'a söyler; oyuncu serbesttir
		player.frozen = false
		urban.look_target = null
		Stage.approach(urban, gun.position + Vector3(-1.6, 0, 8.2), 0.0, 1.9, Vector3.ZERO, gy)
		if Vector2(player.velocity.x, player.velocity.z).length() < 0.5:      # duran oyuncu, sözü söyleyen Sultan'a döner
			Stage.oyuncu_don(player, sultan.global_position + Vector3(0, 1.5, 0), 0.9)
		await hud.soz_akisi([["SPK_FATIH", "D28O_F_02"], ["SPK_URBAN", "D28O_U_SEVEN", func():
				urban.look_target = horse
				_yag_basla()],
			["SPK_TOLGA", "D28O_T_END", func(): urban.look_target = player]], {"is": true})
		var ek := 14.0      # sözler bitti: iş bitene dek kısa bir pay, sonra bölüm kapanır
		while yag and yag.suruyor() and ek > 0.0:
			await get_tree().process_frame
			if not get_tree().paused:
				ek -= get_process_delta_time()
		if yag:
			yag.birak()
		while _yarada:
			await get_tree().process_frame
		player.frozen = true
		hud.set_objective("")
		hud.set_prompt("")
	if hit:
		GameState.bump_stat("first_shot", 1, true)
	_outcome = "28O.1" if slips == 0 else "28O.2"
	Siege.record(28, _photo, _not_anahtari())


## Dosya notu topun yerine nasıl oturduğunu anlatır; sonu M: gülle hendekte
func _not_anahtari() -> String:
	var m := "" if hit else "M"
	var onsuz: bool = kizak.bensiz_kaydi and slips == 1      # kızak yalnız o yokken kaydı: "elimde kaydı" denmez
	match str(GameState.flags.get("ch28o_yol", "halat")):
		"okuz":
			return "UI_NOT28O_OKUZ" + ("B" if onsuz else ("K" if slips > 0 else "")) + m
		"birak":
			if slips == 1:      # not "bir kez kaydı" der
				return "UI_NOT28O_BIRAK" + m
	if onsuz:
		return "UI_NOT28O_DONDUM" + m
	return "SIEGE_NOTE_28O_%s%s" % [_outcome.split(".")[1] + ("C" if slips > 1 else ""), m]


## İlk atışın hedefi: dış surun gedik yeri (eski LandWalls.BREACH; yeni sağlam kipte gedik yok: SurSet çerçevesinin x 0'ı,
## dış surun ortası = varsayılan kipin oyun gediğinin yeri, TUR-11 notu)
func _hedef() -> Vector3:
	return LandWalls.BREACH if sur.eski_mi else sur.gedik()


## Sağlam surda ilk gülle yarası: koyu oyuk, çatlaklar
func _scar(at: Vector3) -> void:
	var p := Vector3(at.x, clampf(at.y, 1.5, LandWalls.OUTER_H - 1.0), LandWalls.OUTER_Z1 + 0.02)
	if not sur.eski_mi:
		p = Vector3(at.x, clampf(at.y, sur.teras_y() + 1.5, sur.dis_yol_y() - 1.0), sur.dis_sur_z1() + 0.02)
	GulleIzi.yara(self, p, 1.35)


## İlk atışta batarya dolu: üç topçu işinin başında, dün topu çekenler geride bakıyor, Sultan'ın ardında iki atlı
## (tarihin ilk büyük atışı bomboş mevzide iki kişilik bir işti)
func _atis_seyirci() -> void:
	var arka := [Vector3(6.4, 0, 9.4), Vector3(7.6, 0, 8.7), Vector3(-1.0, 0, 10.4), Vector3(0.4, 0, 10.7), Vector3(8.6, 0, 9.6), Vector3(5.2, 0, 10.5)]
	for i in _seyirci.size():
		var p := gun.to_global(arka[i])
		p.y = gy(p.x, p.z)
		_seyirci[i].global_position = p
		_seyirci[i].face_toward(gun.to_global(Vector3(0, 0, -6)))
		DostTepki.tak(_seyirci[i], player, {"kalkan": false, "izle": false})
	for i in 2:
		var a := Horse.new([Color("6a4a30"), Color("3a2e26")][i], Color("2f4a6a"), "at")
		add_child(a)
		a.global_position = gun.position + [Vector3(-8.2, 0, 9.6), Vector3(-4.2, 0, 9.9)][i]
		a.global_position.y = gy(a.global_position.x, a.global_position.z)
		a.rotation.y = PI
		var s := Person.new({"coat": [Color("2f5fa8"), Color("b3262d")][i], "pants": Color("3a2a1e"), "hat": "bork", "mustache": true, "skin": Color("d9a07a")})
		a.mount(s)


func _setup_gun_crew() -> void:
	top_isi = TopIsi.kur(self, gun.global_position, {"top": gun, "liste": drill, "zemin": _gyf, "usta": urban, "usta_nisan": _master,
		"hedef": func() -> Vector3: return _hedef() + Vector3(0, 4.0, 0),
		"yerler": {"powder": Vector3(-2.7, 0, 2.2), "ball": walls.gulle_yani(-1, GULLE_R), "wad": Vector3(-2.8, 0, 5.6), "rammer": Vector3(-2.6, 0, 7.3)}, "modelle": ["wad"],
		"nisan_yeri": Vector3(0, 0, 8.5), "topcu": TOPCU, "usta_yeri": Vector3(2.4, 0, 4.4), "cekil_yeri": Vector3(-4.2, 0, 6.0), "cekil_siniri": 4.0,
		# Nişana geçerken siperlik halatlarla kalkar: oyuncu hedefini (suru) görür
		"siper": func(sn: float) -> float: return walls.gun_screen(true, sn),
		"alev": func() -> void: walls.fire_flash(),
		"yazi": {"hedef": "UI_OBJ28O_LOAD_MASTER" if _master else "UI_OBJ28O_LOAD", "cekil": "UI_OBJ28O_CEKIL"},
		"ekip": {"aim_back": 13.5, "aim_side": 2.6,      # namlunun yanında: dev namlu sura bakışı kapatmasın (20o)
			"hit_radius": 5.0, "tolerance": 24.0 if Siege.outcome(34) == "34O.1" else 16.0,
			"ground_y": 0.0 if sur.eski_mi else sur.ova_y(),      # yeni ova 3,6 m aşağıda (32o'da gülle namluda "yere düşüyordu")
			"ok_acc": 0.5,                 # bölümün isabet eşiği: "İsabet!" denirken ekran "Kısa kaldı" yazmaz
			"zemin": sur.dis_zemin_y,      # kara: düşen gülle toprak savurur, hendeğin dibine kadar iner
			"load_radius": 3.2, "design_elev": 5.0, "pitch_min": -2.0, "pitch_max": 14.0, "yaw_limit": 6.0,
			"gulle_r": GULLE_R,               # yığındaki, eldeki, uçan gülle aynı taş (68, 26, 40 cm idi)
			"tas_hedef": true, "ball_cam": true}})      # ilk gülle: kamera gülleyi sura kadar izler
	gun_crew = top_isi.crew


# ================================================================ etkileşim

func _update_objective() -> void:
	match phase:
		"stakes":
			var look := _kazik_yeri()
			if _sensiz == "stakes":
				hud.set_objective(tr("UI_OBJ28O_KAZIK_AZAP") % [stakes, STAKES], _azap, 1.9)
				return
			var metin := tr("UI_OBJ28O_STAKES") % [stakes, STAKES]
			if _bos_delikler().any(func(h: Node3D) -> bool: return h.has_meta("dusuk")):
				metin = tr("UI_OBJ28O_DIK") % [stakes, STAKES]
			hud.set_objective(metin, look + Vector3(0, 1.0, 0) if look != Vector3.INF else null)


func _on_focus(id: String) -> void:
	_focus = id
	if phase == "haul":      # istemi kızak işi yazar; öküzcü ve kova burada
		_okuz_odak(id)
		return
	var k := ""
	match phase:
		"stakes":
			if id == "azap":
				if carrying == "stake" and not _azap_is and _bos_delikler().any(func(h: Node3D) -> bool: return not h.has_meta("dusuk")):
					k = "UI_PROMPT28O_KAZIK_VER"
			elif id == "stakes" and carrying == "" and not _bos_delikler().is_empty():
				k = "UI_PROMPT28O_TAKE"
			elif id.begins_with("hole_") and _bos_delikler().has(_holes[int(id.trim_prefix("hole_"))]):
				if _holes[int(id.trim_prefix("hole_"))].has_meta("dusuk"):
					k = "UI_PROMPT28O_DIK"
				elif carrying == "stake":
					k = "UI_PROMPT28O_PLANT"
	hud.set_prompt(tr(k) if k != "" else "")


func _on_interact(id: String) -> void:
	match phase:
		"haul":
			match id:
				"okuzcu":
					_okuzcu_kullan()
				"su_al":
					_su_al()
				"su_ver":
					_su_ver()
				"gulle_al":
					_gulle_al()
				"gulle_koy":
					_gulle_koy()
				"namlu_bak":
					_namlu_bak()
		"stakes":
			if id == "azap":
				_kazik_ver()
			elif id == "stakes" and carrying == "" and not _bos_delikler().is_empty():
				_yigindan(player.global_position.x < 9.0)
				_pick("stake")
			elif id.begins_with("hole_") and (carrying == "stake" or _holes[int(id.trim_prefix("hole_"))].has_meta("dusuk")):
				var i := int(id.trim_prefix("hole_"))
				var h := _holes[i]
				if not _bos_delikler().has(h):
					return
				h.set_meta("done", true)
				_drop()
				hud.set_prompt("")
				if h.has_meta("dusuk"):      # güllenin devirdiği kazık yerden kalkar, yeniden çakılır
					h.remove_meta("dusuk")
					var st := h.get_node("Kazik") as Node3D
					var tk := st.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
					tk.tween_property(st, "position", Vector3(0, 0.45, 0.15), 0.03 if Stage.fast() else 0.45)
					tk.tween_property(st, "rotation_degrees", Vector3(-18.0, 0, 0), 0.03 if Stage.fast() else 0.45)
					_hammering = true
					await tk.finished
					await _hammer_in(st, 0.6)
					h.set_meta("dolu", true)
					_update_objective()
					return
				# Kazık deliğe dikilir, tokmakla üç vuruşta çakılır (eskiden E'ye basınca bir anda çakılı beliriyordu)
				# Kazık 1,8 m: tepesi bel hizasında (1,3 m) başlar, üç vuruşta 0,6 m gömülür (tokmak aşağı iner, vuruş seçilir)
				await _hammer_in(_kazik_dik(h, 0.45), 0.6)
				h.set_meta("dolu", true)      # sayaç çakılı kazığı sayar (tokmak inmeden artıyordu)
				_update_objective()


## "Daha fazlası tuncu çatlatır, tunç sabır ister": her atıştan sonra namluya zeytinyağı dökülür. Bölüm sonu sözleri sürerken
## oyuncu namlunun üç kızgın yerine döker; işi bitince siperliğin altından surdaki yaraya bakmaya gider (14 sn topun gövdesine
## bakıyordu)
var yag: NamluYagi
var _yarada := false
var _yara := Vector3.ZERO


func _yag_basla() -> void:
	if yag != null or gun == null:
		return
	yag = NamluYagi.kur(self, gun, {"baktir": func(_kac: int) -> void: urban.emote("nod")})
	_yarada = true
	yag.bitti.connect(func() -> void:
		urban.look_target = null
		Stage.face(urban, _hedef())
		await GitBak.yap(self, gun.to_global(YARA_YERI), _yara, {"yazi": "UI_OBJ28O_YARA" if hit else "UI_OBJ28O_YARA_YOK", "sure": 9.0,
			"yakinlas": 0.4, "kal": 3.0})
		_yarada = false)


## Kazığı oyuncu çakar (ortak parça: player/kazik_cak.gd)
var _hammering := false


func _hammer_in(st: Node3D, depth: float) -> void:
	_hammering = true
	if stakes == STAKES - 1 and not GameState.autotest:      # son kazık: Urban düzlüğüne bakmaya gelir, "Hemen hemen düz" derken yanındadır
		Stage.approach(urban, st.global_position, 1.9, 2.6, Vector3.ZERO, gy)
	await KazikCak.cak(player, st, depth, {"zemin": _gyf})
	_hammering = false


func _pick(what: String) -> void:
	carrying = what
	_carry = YukTasi.al(player, "kazik")
	hud.set_prompt("")
	_update_objective()


func _drop() -> void:
	if carrying == "kova":
		_kova_birak()
		return
	if carrying == "gulle":
		_gulle_birak()
		return
	carrying = ""
	if is_instance_valid(_carry):
		_carry.birak()
	_carry = null


func _process(delta: float) -> void:
	_t += delta
	_tick_oxen(delta)
	_tick_okuzcu(delta)
	_tick_gulle(delta)
	_uzak_bak(delta)
	_gezme_bak(delta)
	_hendek_tut()
	_istem_izle()
	# 6 Nisan: surdaki Bizans topları arada bir atar; gülle siperin önüne ya da ardına düşer
	if phase in ["stakes", "haul"] and not player.frozen and not hud.chain_busy():
		_ball_t -= delta
		if _ball_t <= 0.0:
			_ball_n += 1
			_ball_t = randf_range(6.0, 9.0) if phase == "stakes" else randf_range(10.0, 16.0)
			# Kızak çekilirken gülle bölüğün önüne/yanına iner (surdakiler kızağı görüyor)
			var at := player.global_position + Vector3(randf_range(-14.0, 14.0), 0, randf_range(-12.0, -5.0)) if phase == "stakes" \
				else sled.global_position + Vector3(randf_range(-6.0, 22.0), 0, randf_range(-9.0, -5.5))
			at.y = gy(at.x, at.z)
			# İlk gülle, sonra yalnız yakına düşen haber verilir; ötekiler yalnız ıslığı ve tozuyla geçer
			if walls.far_gun and Vector2(at.x - walls.far_gun.global_position.x + 3.5, at.z - walls.far_gun.global_position.z - 2.2).length() < 5.0:
				at.x -= 8.0      # barut fıçılarının üstüne değil
				at.y = gy(at.x, at.z)
			if _ball_n == 1 or (_ball_n % 3 == 0 and at.distance_to(player.global_position) < 13.0):
				_surdan_gulle(at)
			else:      # uzağa düşen: yalnız kendisi görünür (aynı söz altı saniyede bir yineleniyordu)
				_uzaga_gulle(at, 0.2)
	elif phase == "shot" and top_isi != null and top_isi.surer() and not player.frozen and not hud.chain_busy():
		# Atış günü surdakiler de susmaz: gülle topun iki yanına, açığa iner; doldurmayı bozmaz
		_ball_t -= delta
		if _ball_t <= 0.0:
			_ball_t = randf_range(18.0, 26.0)
			var sy := gun.to_global(Vector3(randf_range(10.0, 15.0) * (1.0 if randf() < 0.5 else -1.0), 0, randf_range(-6.0, 2.0)))
			_uzaga_gulle(Vector3(sy.x, gy(sy.x, sy.z), sy.z), 0.15)


## kx: surda kalktığı yer (verilmezse düştüğü yerin karşısından)
func _uzaga_gulle(at: Vector3, sars: float, kx := INF) -> void:
	Audio.sfx("gulle_gec", -12.0, 0.93)
	DostTepki.tehdit(get_tree(), at, "top", 1.2)
	if kx == INF:
		kx = at.x * 0.4 + randf_range(-9.0, 9.0)
	GulleIzi.ucur(self, Vector3(kx, sur.dis_yol_y() + 1.1, sur.dis_sur_z1() + 0.3), at, 1.2, 0.16,
		_gyf, player.global_position, func(): Fx.trauma(sars))


# ================================================================ iş bırakılırsa kalanı bölük yapar

var _sensiz := ""              # bölüğe geçen evre
var _sensiz_uzak := false      # oyuncu uzaklaştığı için mi (yakında boş durduğu için değil)
var _uzak_sn := 0.0
var _bos_sn := 0.0
var _bos_iz: Array = []
var _uyarildi := false


func _uzak_bak(delta: float) -> void:
	if GameState.autotest or not SENSIZ.has(phase) or player.frozen or player.is_down or hud.is_choosing() or hud.is_faded():
		return
	var yer := KAZIK_ORTA + O
	var iz: Array = [carrying, _hammering]
	match phase:
		"haul":
			if not kizak.calisiyor or kizak.bitti or _okuz_durum in ["konus", "iciyor", "geliyor", "kosuldu"]:
				_uzak_sn = 0.0
				_bos_sn = 0.0
				return
			if _sensiz == "haul" and not kizak.bensiz_mi:      # oyuncu halata ya da kütüğe döndü
				_isine_dondu()
			yer = kizak.sled.global_position
			iz = [kizak.basis_n, kizak.roller_held, kizak.on_rope, carrying]
		"shot":
			if top_isi == null or not top_isi.surer():
				return
			yer = gun.global_position
			iz = top_isi.iz()
	var s: Array = SENSIZ[phase]
	var m := Vector2(player.global_position.x - yer.x, player.global_position.z - yer.z).length()
	var uzak: bool = m > s[0]
	_uzak_sn = _uzak_sn + delta if uzak else maxf(0.0, _uzak_sn - delta * 3.0)
	if uzak or iz != _bos_iz:
		_bos_iz = iz
		_bos_sn = 0.0
	else:
		_bos_sn += delta
	if _sensiz == phase:
		if _sensiz_uzak and m < s[0] * DONUS or phase == "shot" and m < 5.0 and Input.is_action_just_pressed("interact"):
			_isine_dondu()
		elif phase == "stakes":
			_azap_kazik(true)
	elif _uzak_sn >= s[2] or _bos_sn >= s[4]:
		_sensiz = phase
		_sensiz_uzak = uzak
		_uyarildi = false
		_sensiz_basla()
	elif _uzak_sn >= s[1] or _bos_sn >= s[3]:
		if not _uyarildi:
			_uyarildi = true
			IsDurumu.seslen([urban], player)
			if phase == "haul":      # bedeli önceden söylenir
				hud.set_objective(tr("UI_OBJ28O_BENSIZ"), kizak.sled.global_position + Vector3(0, 2.0, 0))
	elif _uyarildi:
		_uyarildi = false
		if phase == "haul":
			_su_iz = []
			kizak.hedef_tazele()


func _sensiz_basla() -> void:
	match phase:
		"stakes":
			_drop()
			_update_objective()
			_azap_kazik(true)
		"haul":
			if _okuz_durum == "su":      # suyu getirmedi: öküzcü beklemez
				_okuz_durum = "gec"
				_su_bitir()
			kizak.bensiz(true)
		"shot":
			top_isi.sensiz(tr("UI_OBJ28O_LOAD_SENSIZ"))


func _isine_dondu() -> void:
	_sensiz = ""
	_uzak_sn = 0.0
	_bos_sn = 0.0
	match phase:
		"stakes":
			_update_objective()
		"haul":
			kizak.bensiz(false)
		"shot":
			top_isi.geri_geldi()


# ================================================================ serbest gezme: ova, hendek, sur önü

var _dipler: Array = []        # hendek merdivenlerinin dibi
var _hendek_yazi: Array = []   # hendekteyken ekranda duran merdiven yazısı (boş: hendekte değil)
var _hendek_cagri: Array = []  # çıkınca konacak yazı: işin en son yazdığı
var _gezme_t := 0.0
var _gozcu: Person             # surdan seslenen savunan
var _gozcu_is := false


## Bataryanın ardındaki ova yürünür, hendekten merdivenle çıkılır, sura yaklaşana surdan seslenilir
func _gezme_kur() -> void:
	if sur.eski_mi:
		return
	for i in 6:      # arazi geriye doğru yükselir, altındaki düz levhada ayak batıyordu
		var z := 150.0 + i * 8.0 + O.z
		var y := gy(0.0, z)
		if absf(y - sur.ova_y()) > 0.04:
			Props.solid(self, Vector3(120.0, 0.4, 8.0), Vector3(0, y - 0.2, z), Color.WHITE).get_child(0).visible = false
	_dipler = HendekMerdiveni.kur(self, sur, HENDEK_X, "ova")
	_gozcu = Garrison.man(self, Vector3(_dis_arasi(0.0), sur.dis_yol_y() - 1.7, sur.dis_yol_on_z()), 0.0, 40, "")
	_gozcu.equip("spear")      # yayla yan duruyor, konuşma kartında yüzü görünmüyordu
	_gozcu.visible = false
	get_tree().create_timer(1.5, false).timeout.connect(func() -> void:      # görünmezken kare harcamaz
		if not _gozcu.visible:
			_gozcu.process_mode = Node.PROCESS_MODE_DISABLED)
	# Hendeğin dibinde seslenilmez, ok atılmaz: düşen, merdivene yürürken vurulmasın
	YerKurali.kur(self, player, hud, {"taraf": "O", "donem": "kusatma", "bolgeler": [Yer.yap("sur_onu", "sur_onu",
		func(p: Vector3) -> bool: return p.z < sur.hendek_z1() + 9.0 and p.z > sur.dis_sur_z1() - 1.0 and p.y > sur.ova_y() - 1.5, -1,
		{"uzaktan": true, "it": true, "gozcu": func(p: Vector3) -> Vector3: return Vector3(_gozcu.global_position.x if _gozcu.visible else p.x, sur.dis_yol_y() + 1.6, sur.dis_sur_z1() - 0.4)})]})


## Tırmanma halatta ve top doldurulurken kapalıdır (Boşluk o işlerin tuşu); hendeğe düşene merdiven gösterilir
func _gezme_bak(delta: float) -> void:
	_gezme_t -= delta
	if _gezme_t > 0.0 or sur.eski_mi or GameState.autotest:
		return
	_gezme_t = 0.2
	var ac: bool = carrying == "" and not kizak.on_rope and not kizak.roller_held and not (top_isi != null and top_isi.drill != null and top_isi.drill.active)
	if ac != player.can_climb:
		if ac:
			player.enable_climb([Rect2(-60.0, 36.0 + O.z, 130.0, 112.0)])
		else:
			player.disable_climb()
	var p := player.global_position
	_gozcu_bak(p)
	var dipte: bool = p.y < sur.hendek_dip_y() + 1.5 and p.z > sur.hendek_z0() and p.z < sur.hendek_z1()
	if dipte and _hendek_yazi.is_empty() and not hud.is_faded():
		_hendek_cagri = hud._hedef_cagri.duplicate()
		var d: Vector3 = _dipler[0] if absf(p.x - _dipler[0].x) < absf(p.x - _dipler[1].x) else _dipler[1]
		_hendek_yazi = [tr("UI_OBJ28O_HENDEK"), d + Vector3(0, 1.4, 0)]
		hud.callv("set_objective", _hendek_yazi)
	elif not _hendek_yazi.is_empty() and p.y > sur.ova_y() - 1.0:
		_hendek_yazi = []
		if _hendek_cagri.size() > 1 and typeof(_hendek_cagri[1]) == TYPE_OBJECT and not is_instance_valid(_hendek_cagri[1]):
			_hendek_cagri[1] = null
		hud.callv("set_objective", _hendek_cagri)
		_su_iz = []


## Hendekteyken iş yazısını sürdürür (kızak ilerler, Urban çağırır): ekranda merdiven kalır, son iş yazısı çıkışa saklanır
func _hendek_tut() -> void:
	if not _hendek_yazi.is_empty() and hud._hedef_ham != _hendek_yazi[0]:
		_hendek_cagri = hud._hedef_cagri.duplicate()
		hud.callv("set_objective", _hendek_yazi)


## Kızağın görev yazısı (her metrede yenilenir): hendekteyken ekrana hiç çıkmaz
func _kizak_hedefi(yazi: String, at: Variant) -> void:
	if _hendek_yazi.is_empty():
		hud.set_objective(yazi, at)
	else:
		_hendek_cagri = [yazi, at]


## Dış surda x'e en yakın iki diş arası. sur.mazgal_x kule basamaklarını da kestiği için dişlerin sırasından kayıyor, burada tam
## dişin ardını veriyordu (gözcünün yüzü taşın arkasındaydı); dişler kuleden kuleye dizilir (surlar.gd _parapet_x)
func _dis_arasi(x: float) -> float:
	if sur.eski_mi:
		return sur.mazgal_x(x)
	var yari := float(sur.d["OTW"]) * 0.5
	var kes: Array = []
	for cx in sur.a.kesim["kule"]["dis"]:
		kes.append([float(cx) - yari, float(cx) + yari])
	var en := sur.mazgal_x(x)
	var u := INF
	for s: Array in IstSurlar._segs(-sur.a.L * 0.5, sur.a.L * 0.5, kes):
		var n := floori((s[1] - s[0]) / 1.8)
		for i in n - 1:
			var mx: float = (s[0] + s[1]) * 0.5 + (i + 1 - n * 0.5) * 1.8 + sur.ofs.x
			if absf(mx - x) < u and sur.dis_yol_bos(mx):
				u = absf(mx - x)
				en = mx
	return en


## Surdan "Dur!" diyenin kendisi: oyuncu hendeğe yaklaşınca onun hizasındaki mazgalda siperin ardından doğrulur, uzaklaşınca
## çöker. Kızak başındayken görünmez, kare harcamaz
func _gozcu_bak(p: Vector3) -> void:
	if _gozcu_is:
		return
	var var_mi := _gozcu.visible
	var ac: bool = p.z - sur.hendek_z1() < (22.0 if var_mi else 16.0)
	var x := _gozcu.global_position.x
	if ac and (not var_mi or absf(p.x - x) > 14.0):
		x = _dis_arasi(p.x)
	if ac == var_mi and absf(x - _gozcu.global_position.x) < 3.0:
		if ac:
			_gozcu.face_toward(p)
		return
	_gozcu_is = true
	var y := sur.dis_yol_y()
	if var_mi:
		var iner := create_tween()
		iner.tween_property(_gozcu, "global_position:y", y - 1.7, 0.5).set_trans(Tween.TRANS_SINE)
		await iner.finished
		_gozcu.visible = false
		_gozcu.process_mode = Node.PROCESS_MODE_DISABLED
	if ac:
		_gozcu.global_position = Vector3(x, y - 1.7, sur.dis_yol_on_z())
		_gozcu.process_mode = Node.PROCESS_MODE_INHERIT
		_gozcu.visible = true
		_gozcu.face_toward(p)
		var kalkar := create_tween()
		kalkar.tween_property(_gozcu, "global_position:y", y, 0.6).set_trans(Tween.TRANS_SINE)
		await kalkar.finished
	_gozcu_is = false


## İstem yalnız bakılan şey değişince yazılıyordu: bakarken iş değişirse (azabın eli boşalır, kütük bırakılır, kızak ilerler)
## eski yazı kalıyor ya da yenisi hiç çıkmıyordu
var _istem_iz: Array = []


func _istem_izle() -> void:
	if GameState.autotest or player.frozen or not phase in ["stakes", "haul"]:
		return
	var iz: Array = [_focus, carrying, stakes, _hammering, _azap_is, _okuz_durum, _namluda, kizak.on_rope, kizak.roller_held, kizak.yol > OKUZ_SINIR]
	if iz == _istem_iz:
		return
	_istem_iz = iz
	if not _hammering and (_focus in ["azap", "stakes", "okuzcu", "su_al", "su_ver", "gulle_al", "gulle_koy", "namlu_bak"] or _focus.begins_with("hole_")):
		_on_focus(_focus)


# ================================================================ halatçılar, halat, öküzler, zemin (yayma P4)

func _haul_show(on: bool) -> void:
	_herd_show(on)
	kizak.goster(on)
	if _haul_ek:
		_haul_ek.visible = on


## "Altmış öküz bunu Edirne'den getirdi": topu getiren öküzler kızak yolunun gerisinde. Yakında iki canlı takım
## (boyunduruk, dikmeler, çeki zinciri, arkada kütük kızağı; sürücü üvendireyle yanında) yol boyunca ağır ağır
## çekerek bataryaya gelir; ötede koşumu çözülmemiş çiftler sıra sıra dinlenir (tek çoklu ağ). Toplam 60 öküz.
func _build_oxen() -> void:
	var coats := [Color("8a5a36"), Color("6a4a2a"), Color("b89868"), Color("4a3a2a"), Color("9a6a40")]
	for i in 2:
		var team := Node3D.new()
		add_child(team)
		team.rotation.y = PI * 0.5                    # yerel +Z → dünya +X (bataryaya doğru)
		var oxen: Array = []
		for sx: float in [-0.75, 0.75]:
			var o := Ox.new(coats[(i * 2 + int(sx > 0.0)) % coats.size()])
			team.add_child(o)
			o.position = Vector3(sx, 0, 0)
			_bake_ox(o)
			oxen.append(o)
		var still: Array = []
		# G30: modelli öküzde boyunduruk modeli boyun üstünde (kutu kiriş başın üstünde havada kalıyordu)
		var hm = oxen[0].get("_hm")
		var by := 1.5
		var bz := 0.95
		if hm != null:
			var bn: Vector3 = (hm as HayvanModel).boyunduruk_noktasi()
			if HayvanModel.boyunduruk(team, 1.5, bn) != null:
				by = bn.y - 0.12
				bz = bn.z
			else:
				hm = null
		if hm == null:
			# G30b (KARARLARIM 1): yedekte kutu kiriş ve çubuk dikmeler yerine canli_kit'in boru boyunduruğu
			still.append(HayvanModel.boyunduruk_yedek(team, 1.5, 1.6, 0.95))
		# Kütük kızağı (arkada): iki kızak ayağı, çapraz kalaslar, üç kütük
		var sz := -3.9
		if GModel.acik():
			# G30d (DÜZELTME 13): bölüm 2 ile aynı kızak (Slipway.kizak_kur: ayaklar, çapraz kalaslar, kütükler tek ahşap
			# dilinde tek ağ; bağ ipi); kızağın önü (−z) öküzlere dönük
			var kz := Node3D.new()
			kz.name = "Kizak"
			team.add_child(kz)
			kz.position = Vector3(0, 0, sz)
			kz.rotation.y = PI
			Slipway.kizak_kur(kz, 2.3)
			if i == 0:      # öne koşulacak takımın kızağı arkada bırakılır: boyunduruğun ağına katılmaz
				team.set_meta("kizak", kz)
			else:
				still.append(kz)
		else:
			for kx: float in [-0.45, 0.45]:
				still.append(Props.box(team, Vector3(0.12, 0.16, 2.5), Vector3(kx, 0.08, sz), Color("5a3e26")))
			for p: Vector3 in [Vector3(-0.22, 0.42, sz), Vector3(0.22, 0.42, sz), Vector3(0, 0.72, sz)]:
				still.append(Props.cyl(team, 0.18, 2.3, p, Color("8a6a44"), Vector3(90, 0, 0), 8))
		Props.bake_static(team, still)
		# G30b: zincir kirişin altındaki halkadan (model boyunduruk: meta) kızağın ucuna, sarkık; halka 5 cm (en) × 7,8 cm
		var zn: Vector3 = team.get_meta("zincir_nokta", Vector3(0, by, bz))
		# G30c: tel 1,25 cm (uzaktan okunur), sarkma açıklığın %14'ü (ThraceRoad.zincir_sarkma)
		var zb := Vector3(0, 0.3, sz + 1.3)
		var kzn := Stage.chain(team, zn, zb, ThraceRoad.zincir_sarkma(zn, zb), 0.05, Color("3a3a40"), 0.25)
		var herder := Soldier.new(Color("7a5232"), "stand", "turban")
		herder.set_meta("no_talk", true)
		if i == 0:      # 35o'nun öküzcüsü, 41o'da yine karşına çıkar: hep aynı yüz
			herder.set_meta("gderi_model", "deveci")
			herder.set_meta("gderi_tohum", 0)      # paltosu da aynı renk (bir açılışta kahverengi, birinde yeşildi)
			herder.set_meta("gderi_sabit", true)
		add_child(herder)
		load("res://scripts/npc/uvendire.gd").kur(herder)
		if i == 0:
			Props.interactable(herder, "okuzcu", Vector3(1.1, 1.9, 1.1), Vector3(0, 0.95, 0))
		var x0 := -9.0 - i * 4.0
		var z := HAUL_Z + 8.5 + i * 3.6
		_ox_teams.append({"team": team, "oxen": oxen, "herder": herder, "x": x0, "z": z, "end": -3.0 - i * 4.0, "bellow": randf_range(3.0, 9.0),
			"zincir": kzn, "yan": 1.7 if i == 0 else -1.7})      # öndeki sürücü oyuncunun yanında yürür (öküzlerin ardında kalıyor, görünmüyordu)
		_place_team(_ox_teams[-1])
	# Uzak sıralar (yayma P4, 5. tur): 28 boyunduruk çifti (56 öküz), çift başına tek düşük ayrıntılı ağ (iki öküz:
	# gövde, hörgüç, baş, dört bacak, iki boynuz kutusu + boyunduruk; öküz başına ~100 üçgen), tek çoklu ağ, gölgesiz.
	# Eskiden canlı öküz modeli (binlerce üçgen) uzakta siyah benek gibi okunuyordu ve çekmede üçgen +%11..28 idi.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2808
	var xs: Array = []
	var cs: Array = []
	var tints := [Color("f2e6d0"), Color("d8b890"), Color("b88a5c"), Color("e8d4b0")]
	# G30c: modelli sürüde gerçek don tonları (yakın takımlarla aynı palet; krem çizgi film tonları değil); rng çağrıları aynı
	# G30d (madde 8; DÜZELTME 20): sürüde ayırt edilir en az üç don (kahve, açık krem, koyu manda; dördüncü kızıl kahve):
	# G30c'nin dört donu (8a5a36, b89868, 6a4a2a, 9a6a40) uzakta tek ton soluk beje karışıyordu
	var donlar := [Color("8a5a36"), Color("c8a878"), Color("4a3a2a"), Color("9a6a40")]
	var ds: Array = []
	for i in 28:
		var row := i / 7
		var col := i % 7
		var c := Vector3(-6.0 - col * 3.8 + rng.randf_range(-0.9, 0.9), 0, HAUL_Z + 17.0 + row * 3.8 + rng.randf_range(-0.7, 0.7))
		var yaw := PI * 0.5 + rng.randf_range(-0.5, 0.5) + (PI if row % 2 == 1 and rng.randf() < 0.3 else 0.0)
		c.y = gy(c.x, c.z)
		xs.append(Transform3D(Basis(Vector3.UP, yaw), c))
		var ti := rng.randi() % tints.size()
		cs.append(tints[ti])
		ds.append(donlar[ti])
	# G30d (madde 2; DÜZELTME 7-8): çiftler çadır, gülle arabası + öküzleri, yığın, ateş başı, canlı takım yolu ve birbirinin
	# taban izinden 0,5 m uzak: çakışan çift ızgaranın boş ucuna kayar (rng akışı yukarıda aynı; 28 çift)
	xs = suru_yerlesim(xs, suru_engeller(O, HAUL_Z, _sahne_engeller()), HAUL_Z + 17.0)
	for i in xs.size():
		var t: Transform3D = xs[i]
		t.origin.y = gy(t.origin.x, t.origin.z)
		xs[i] = t
	set_meta("suru_xs", xs)
	if HayvanModel.var_mi("okuz") and _herd_model(xs, ds):
		_herd_show(false)
		return
	var pair := _herd_pair_mesh()
	var hm := Scenery._vc_mat()
	hm.vertex_color_is_srgb = true
	hm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mm := Scenery.scatter(self, pair, xs, cs, hm)
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm.visibility_range_end = 160.0
	_herd.append(mm)
	_herd_show(false)


## G30d (DÜZELTME 7-8): sürü çiftinin taban izi (yönlü kutu, xz): çiftin yerel z'si (öküz boyu) 3,0 m, x'i (iki öküz yan
## yana) 2,8 m. Engeller eski ova koordinatında (siege_field: çadır/yığın/araba yeri değişmez) + O.
const SURU_KUTU := Vector2(2.8, 3.0)
const SURU_PAY := 0.5


## Bir çiftin yönlü kutusu: [merkez xz, yarı boy (x: yerel x, y: yerel z), açı (dünya y çevresinde)]
static func suru_kutu(t: Transform3D, pay := 0.0) -> Array:
	var bx := t.basis.x
	return [Vector2(t.origin.x, t.origin.z), SURU_KUTU * 0.5 + Vector2(pay, pay), atan2(bx.z, bx.x)]


## Engeller (dünya xz): {"d": [merkez, yarıçap]} daire ya da {"k": [merkez, yarı boy, açı]} yönlü kutu. sahne: sahneden
## okunan ek engeller (Scenery.camp çadırları; _sahne_engeller) aynı biçimde.
static func suru_engeller(o: Vector3, haul_z: float, sahne: Array) -> Array:
	var e: Array = []
	var oz := Vector2(o.x, o.z)
	# siege_field._gunners_camp çadırları (yarıçap rng ile 1,9-2,8: en büyüğü + kapı/ip payı)
	for c: Vector2 in [Vector2(-34, 142), Vector2(-22, 146), Vector2(-9, 149), Vector2(-40, 156), Vector2(-26, 160), Vector2(6, 158)]:
		e.append({"d": [c + oz, 3.1], "ad": "cadir"})
	# gülle arabası 0 (−20, 140; yaw rng ±0,4) ve önündeki öküz çifti (yerel z −6,3 … +1,6): her yaw'ı kapsayan kutu
	var ab := Rect2()
	for yaw: float in [-0.4, 0.0, 0.4]:
		var b := Basis(Vector3.UP, yaw)
		for q: Vector3 in [Vector3(-1.6, 0, -6.3), Vector3(1.6, 0, -6.3), Vector3(-1.6, 0, 1.6), Vector3(1.6, 0, 1.6)]:
			var w := b * q
			ab = Rect2(Vector2(w.x, w.z), Vector2.ZERO) if ab.size == Vector2.ZERO and ab.position == Vector2.ZERO else ab.expand(Vector2(w.x, w.z))
	e.append({"k": [Vector2(-20, 140) + oz + ab.get_center(), ab.size * 0.5, 0.0], "ad": "araba0"})
	# yığınlar (sandık, fıçı, odun; yaw rng: daire) ve ateş başı (oturanlar 1,7 m halkada)
	for c: Vector2 in [Vector2(-14, 137), Vector2(-28, 138), Vector2(-4, 152), Vector2(-46, 144), Vector2(-52, 152)]:
		e.append({"d": [c + oz, 1.9], "ad": "yigin"})
	e.append({"d": [Vector2(-16, 154) + oz, 2.4], "ad": "ates"})
	# canlı takımların yolu ve kızakları (x −19 … −3, z HAUL_Z + 7 … 14)
	e.append({"k": [Vector2(-11.0, haul_z + 10.5), Vector2(8.0, 3.5), 0.0], "ad": "takim_yolu"})
	e.append_array(sahne)
	return e


## Yönlü kutu ile engelin kesişimi (pay: kutu büyütülmüş verilir)
static func _kes(k: Array, e: Dictionary) -> bool:
	if e.has("d"):
		var c: Vector2 = e["d"][0]
		var r: float = e["d"][1]
		var d: Vector2 = (c - (k[0] as Vector2)).rotated(-float(k[2]))
		var h: Vector2 = k[1]
		var q := Vector2(clampf(d.x, -h.x, h.x), clampf(d.y, -h.y, h.y))
		return q.distance_to(d) < r
	return _kutu_kes(k, e["k"])


## İki yönlü kutu (SAT, 2B)
static func _kutu_kes(a: Array, b: Array) -> bool:
	var ka := [Vector2.RIGHT.rotated(float(a[2])), Vector2.DOWN.rotated(float(a[2])) * -1.0]
	var kb := [Vector2.RIGHT.rotated(float(b[2])), Vector2.DOWN.rotated(float(b[2])) * -1.0]
	var d: Vector2 = (b[0] as Vector2) - (a[0] as Vector2)
	var ha: Vector2 = a[1]
	var hb: Vector2 = b[1]
	for ax: Vector2 in ka + kb:
		var ra: float = ha.x * absf((ka[0] as Vector2).dot(ax)) + ha.y * absf((ka[1] as Vector2).dot(ax))
		var rb: float = hb.x * absf((kb[0] as Vector2).dot(ax)) + hb.y * absf((kb[1] as Vector2).dot(ax))
		if absf(d.dot(ax)) > ra + rb:
			return false
	return true


## Çiftin engellerle ve kabul edilmiş çiftlerle çakışması (kutu 0,5 m büyütülmüş; çiftler arası iki büyütülmemiş kutu
## arasında 0,5 m)
static func suru_cakisir(t: Transform3D, engeller: Array, kabul: Array) -> String:
	var k := suru_kutu(t, SURU_PAY)
	for e: Dictionary in engeller:
		if _kes(k, e):
			return String(e.get("ad", "engel"))
	# iki yönde (bu çiftin payı ve öbürünün payı): ölçü aracıyla aynı
	var k0 := suru_kutu(t)
	for u: Transform3D in kabul:
		if _kutu_kes(k, suru_kutu(u)) or _kutu_kes(k0, suru_kutu(u, SURU_PAY)):
			return "cift"
	return ""


## Yerleşim: her çift önce kendi (rng'li) yerinde; çakışırsa yaw sapması yarıya, yine çakışırsa ızgaranın boş ucundaki
## yuvalara (önce geri sıralar z yönünde, sonra −x sütunları), kendi rng sapmasıyla. Bulunamazsa yerinde kalır (raporlanır).
static func suru_yerlesim(xs: Array, engeller: Array, taban_z: float) -> Array:
	var out: Array = []
	# ızgaranın dışındaki boş yuvalar (hücre: x −6 − sütun × 3,8, z taban + sıra × 3,8): önce yakın sütunlarda geri sıralar
	var yuvalar: Array = []
	for row in range(-1, 10):
		for col in range(0, 16):
			if row < 4 and col < 7:
				continue
			yuvalar.append(Vector2i(col, row))
	yuvalar.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x + absf(a.y) * 1.2 + (2.0 if a.y < 0 else 0.0) < b.x + absf(b.y) * 1.2 + (2.0 if b.y < 0 else 0.0))
	for i in xs.size():
		var t: Transform3D = xs[i]
		var row := i / 7
		var col := i % 7
		# rng sapması (hücre merkezinden)
		var sx := t.origin.x - (-6.0 - col * 3.8)
		var sz := t.origin.z - (taban_z + row * 3.8)
		var yaw := t.basis.get_euler().y
		if suru_cakisir(t, engeller, out) == "":
			out.append(t)
			continue
		# yaw sapması yarıya ve konum sapması yarıya (öküz yönü ızgaraya yakın): komşu çifte değen köşe çekilir
		var b2 := Basis(Vector3.UP, lerp_angle(yaw, _yaw_taban(yaw), 0.5))
		var yt := Transform3D(b2, Vector3(-6.0 - col * 3.8 + sx * 0.5, t.origin.y, taban_z + row * 3.8 + sz * 0.5))
		if suru_cakisir(yt, engeller, out) == "":
			out.append(yt)
			continue
		var kondu := false
		for y: Vector2i in yuvalar:
			for ofs: Vector2 in [Vector2.ZERO, Vector2(1.9, 0.0), Vector2(0.0, 1.9)]:
				var tt := Transform3D(b2, Vector3(-6.0 - y.x * 3.8 - ofs.x, t.origin.y, taban_z + y.y * 3.8 + ofs.y))
				if suru_cakisir(tt, engeller, out) == "":
					out.append(tt)
					kondu = true
					break
			if kondu:
				yuvalar.erase(y)
				break
		if not kondu:
			push_warning("SURU yer bulunamadı: çift %d" % i)
			out.append(t)
	return out


## Taban yön (yaw rng sapması olmadan): +x'e (π/2) ya da arka sırada dönük (3π/2)
static func _yaw_taban(yaw: float) -> float:
	return PI * 0.5 if absf(angle_difference(yaw, PI * 0.5)) < PI * 0.5 else PI * 1.5


## Sahneden okunan ek engeller: sürü alanının (x −50 … 0, z HAUL_Z + 10 … 50) 6 m çevresindeki Scenery.camp çadırları ve
## öbür büyük çoklu ağ örnekleri (taban izi ≥ 1 m, boyu ≥ 1 m): örneğin dünya kutusu → daire
func _sahne_engeller() -> Array:
	var e: Array = []
	var alan := Rect2(-56.0, HAUL_Z + 4.0, 62.0, 52.0)
	for n in find_children("*", "MultiMeshInstance3D", true, false):
		var mmi := n as MultiMeshInstance3D
		if mmi.multimesh == null or mmi.multimesh.mesh == null or _herd.has(mmi):
			continue
		var ab := mmi.multimesh.mesh.get_aabb()
		if ab.size.y < 1.0 or maxf(ab.size.x, ab.size.z) < 1.0 or maxf(ab.size.x, ab.size.z) > 30.0:
			continue
		for k in mmi.multimesh.instance_count:
			var xf := mmi.global_transform * mmi.multimesh.get_instance_transform(k)
			var w := xf * ab
			if w.size.y < 1.0:
				continue
			var c := Vector2(w.get_center().x, w.get_center().z)
			if not alan.has_point(c):
				continue
			e.append({"d": [c, maxf(w.size.x, w.size.z) * 0.5], "ad": "sahne_" + String(mmi.name)})
	return e


## G30c (DÜZELTME 8): uzak sürü modelli öküzde DOKULU pişmiş ağdan (HayvanPisir.ag, katman 0 ≤ 1500 üçgen: katman 1 dokuyu
## kaydırıyordu; derili model
## değil): öküzler tek çoklu ağ (örnek rengi = don çarpanı, HayvanModel.don_carpan: yakındaki öküzlerle aynı kural), boyunduruk
## modeli (kiriş + iki kayış, kendi dokusuyla) ikinci çoklu ağ. Eskiden köşe renkli ağ krem tonlarla boyanıyordu (aynı
## karede çizgi film öküz). false: model kurulamadı (eski yol).
func _herd_model(xs: Array, cs: Array) -> bool:
	const HP := preload("res://scripts/npc/hayvan_pisir.gd")
	var ag := HP.ag("okuz", Ox.H, "dur", 0)
	if ag == null or ag.get_surface_count() == 0:
		return false
	# yarım okunan önbellek ağı (yük altında): yeniden pişirilir
	var sa := ag.surface_get_arrays(0)
	if sa.size() <= Mesh.ARRAY_INDEX or not (sa[Mesh.ARRAY_VERTEX] is PackedVector3Array) or (sa[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		ag = HP._katman_ag(HP._derile("okuz", Ox.H, "dur"), 0, true)
	var bn := HayvanModel.boyun_noktasi_tur("okuz", Ox.H)
	var yk := HayvanModel.boyunduruk_ag(1.5)
	var oxf: Array = []
	var ocs: Array = []
	var yxf: Array = []
	for i in xs.size():
		var t: Transform3D = xs[i]
		for k in 2:
			var sx := -0.75 if k == 0 else 0.75
			oxf.append(t * Transform3D(Basis(Vector3.UP, deg_to_rad(-sx * 4.0)), Vector3(sx, 0, 0)))
			var don: Color = cs[i] if k == 0 else cs[(i + 1) % cs.size()]
			# pişmiş malzemede keskinleştirme/kıl deseni yok (yakın öküzün gölgelendiricisi koyu desen ekliyor): aynı ortalama
			# ton için %25 koyu
			ocs.append(HayvanModel.don_carpan("okuz", don) * Color(0.75, 0.75, 0.75))
		yxf.append(t * Transform3D(Basis.IDENTITY, bn))
	var mat := (HP.malzeme("okuz", false) as BaseMaterial3D).duplicate() as BaseMaterial3D
	var mm := Scenery.scatter(self, ag, oxf, ocs, mat)
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm.visibility_range_end = 160.0
	mm.name = "SuruOkuz"
	mm.set_meta("birlik_yok", true)            # GorselDil dokunmaz (HayvanModel gibi; malzeme burada kurulur)
	mm.set_meta("hayvan_model", "okuz")
	_herd.append(mm)
	if yk != null:
		var ym := Scenery.scatter(self, yk, yxf, [], null)
		ym.material_override = null                    # yüzeylerin kendi (ahşap dokulu) malzemesi
		ym.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ym.visibility_range_end = 160.0
		ym.name = "SuruBoyunduruk"
		ym.set_meta("gmodel", HayvanModel.BOYUNDURUK)
		_herd.append(ym)
	return true


## Uzak öküz çifti: iki düşük ayrıntılı öküz (+Z ileri, x ±0,75) ve boyunduruk; köşe rengi (açık gövde, koyu
## bacak/baş altı, krem boynuz); örnek rengi gövde tonunu çeşitlendirir. Öküz başına 8 kutu (96 üçgen).
func _herd_pair_mesh() -> ArrayMesh:
	# CANLI (kalite notu 32): boyunduruk çifti canli_kit'ten (orta katman, öküz başına ~280 üçgen; kesit halkalı gövde,
	# baş, boynuz, eklemli bacak); kutu yok. Açık post (örnek rengi boyar), çift x = ±0,75, ortak boyunduruk yuvarlak.
	var ck = preload("res://scripts/world/ist/canli_kit.gd")
	var acc = ck.Acc.new()
	for sx: float in [-0.75, 0.75]:
		var o: Dictionary = {"renk": Color(0.74, 0.62, 0.48), "H": 1.48, "poz": "dur", "bas_yaw": -sx * 8.0, "tohum": int(sx > 0.0) + 1}
		acc.add(ck.birikim("okuz", 1, o), Transform3D(Basis.IDENTITY, Vector3(sx, 0, 0)))
	# G30b: modelli öküzlerin çiftinde boyunduruk da model (köşe renkli, zincirsiz; boyun noktasında), yoksa boru
	var yk = HayvanModel.boyunduruk_acc(1.5, HayvanModel.boyun_noktasi_tur("okuz", 1.48)) if HayvanModel.var_mi("okuz") else null
	if yk == null:
		yk = ck.Acc.new()
		ck._tube(yk, [[Vector3(-1.05, 1.6, 0.95), 0.06, 0.065, 0.065, Color(0.55, 0.38, 0.24)], [Vector3(0, 1.64, 0.95), 0.075, 0.08, 0.08, Color(0.6, 0.42, 0.26)],
			[Vector3(1.05, 1.6, 0.95), 0.06, 0.065, 0.065, Color(0.55, 0.38, 0.24)]], 5, true, true, 0.5, [], 0.0, Vector3.BACK)
	acc.add(yk, Transform3D.IDENTITY)
	return acc.mesh()


## Uzak sürü ve iki canlı takım yalnız 11 Nisan'da (çekme) görünür: 6 Nisan'da top henüz yolda, 12 Nisan atışında
## öküzler ordugâha çekilmiş (eskiden her evrede sahnedeydiler; kazık ve atış evrelerinde üçgen bütçesini yiyordu)
func _herd_show(on: bool) -> void:
	for h in _herd:
		h.visible = on
	for t: Dictionary in _ox_teams:
		(t["team"] as Node3D).visible = on
		(t["herder"] as Node3D).visible = on
		(t["herder"] as Node3D).process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


## Canlı öküzün parçaları (gövde, baş, bacaklar, kuyruk) kendi içinde tek ağ: canlandırma sürer, çizim azalır
func _bake_ox(o: Ox) -> void:
	# G30: gerçek model (derili ağ) pişirilmez: tek ağdır, iskeletle canlanır (bake_static derili ağı bağ pozuna dondururdu)
	if o.get("_hm") != null:
		return
	var body: Node3D = o.get("_body")
	var parts: Array = [o.get("_head"), o.get("_tail")]
	parts.append_array(o.get("_legs"))
	for pn in parts:
		var part := pn as Node3D
		if part:
			Props.bake_static(part, part.get_children())
	var direct: Array = []
	for c in body.get_children():
		if c is MeshInstance3D:
			direct.append(c)
	Props.bake_static(body, direct)


func _place_team(t: Dictionary) -> void:
	var team: Node3D = t["team"]
	var x: float = t["x"]
	var z: float = t["z"]
	team.global_position = Vector3(x, gy(x, z), z)
	var herder: Soldier = t["herder"]
	var hp := team.to_global(Vector3(float(t.get("yan", -1.7)), 0, 0.2))
	herder.global_position = Vector3(hp.x, gy(hp.x, hp.z), hp.z)
	herder.rotation.y = PI * 0.5


## Takımlar kızak çekilirken bataryaya doğru yürür (0,55 m/sn), yolun sonunda durur; öküzler ara sıra böğürür
func _tick_oxen(delta: float) -> void:
	for t: Dictionary in _ox_teams:
		if phase == "haul" and float(t["x"]) < float(t["end"]) and not (t == _ox_teams[0] and _okuz_durum != ""):      # sürücüsüyle konuşulan takım durur
			t["x"] = minf(float(t["end"]), float(t["x"]) + delta * 0.55)
			_place_team(t)
		t["bellow"] = float(t["bellow"]) - delta
		if float(t["bellow"]) <= 0.0:
			t["bellow"] = randf_range(6.0, 14.0)
			((t["oxen"] as Array).pick_random() as Ox).bellow()


# ---------------------------------------------------------------- öküzcü: Şahi'nin son metrelerini öküzler çeker

func _okuzcu() -> Soldier:
	return _ox_teams[0]["herder"]


## Konuşulana dek arada bir oyuncuya el eder: seçenek önceden görünür
func _tick_okuzcu(delta: float) -> void:
	if phase != "haul" or GameState.autotest:
		return
	if _okuz_durum == "su":
		_su_hedefi()
	if _okuz_durum != "" or player.frozen or kizak.yol > OKUZ_SINIR or kizak.roller_held:
		return
	_okuz_el -= delta
	if _okuz_el <= 0.0 and not hud.is_talking() and player.global_position.distance_to(_okuzcu().global_position) < 18.0:
		_okuz_el = 10.0
		var h := _okuzcu()
		if float(_ox_teams[0]["x"]) >= float(_ox_teams[0]["end"]):
			Stage.face(h, player.global_position)
		h.emote("wave")


func _okuz_odak(id: String) -> void:
	var k := ""
	match id:
		"okuzcu":
			if _okuz_durum == "" and not kizak.roller_held:
				k = "UI_PROMPT28O_OKUZCU_SIGMAZ" if kizak.yol > OKUZ_SINIR else ("UI_PROMPT28O_OKUZCU_TANIDIK" if Siege.outcome(35) == "35O.1" else "UI_PROMPT28O_OKUZCU")
		"su_al":
			if _okuz_durum == "su" and carrying != "kova" and not kizak.roller_held:
				k = "UI_PROMPT28O_SU_AL"
		"su_ver":
			if carrying == "kova":
				k = "UI_PROMPT28O_SU_VER"
		"gulle_al":
			if carrying != "gulle" and not kizak.on_rope and not kizak.roller_held:
				k = "UI_PROMPT28O_GULLE_AL"
		"gulle_koy":
			if carrying == "gulle":
				k = "UI_PROMPT28O_GULLE_KOY"
		"namlu_bak":
			if not _namluda and not kizak.on_rope and not kizak.roller_held:
				k = "UI_PROMPT28O_NAMLU_BAK"
	if k != "":      # kızak işinin odak işleyicisi aynı anda istemi silebilir: yazı ondan sonra
		_okuz_istem = tr(k)
		hud.set_prompt.call_deferred(_okuz_istem)
	elif _okuz_istem != "" and hud.prompt_text() == _okuz_istem:
		_okuz_istem = ""
		hud.set_prompt("")


func _okuzcu_kullan() -> void:
	if _okuz_durum != "" or kizak.yol > OKUZ_SINIR or kizak.bitti or kizak.roller_held:
		return
	_okuz_durum = "konus"
	_yana_birak()
	if _sensiz == "haul":      # bölük onsuz çekiyordu: konuşma, su ve öküzler sürerken bekler
		_isine_dondu()
	if kizak.on_rope:
		kizak.halat_birak()
	hud.set_prompt("")
	var h := _okuzcu()
	Stage.face(h, player.global_position)
	var koku := await _kolonya_karari()
	if koku or Siege.outcome(35) == "35O.1":
		if not koku:
			h.emote("nod")
		_okuz_cagir()
	else:
		_su_basla()


## Kolonya: Türk usulü ikram, avuca bir fıs. Öküzcü su taşıtmadan gelir; 1453'teki onu Frenk suyu sanır
func _kolonya_karari() -> bool:
	if not GameState.has_item("cologne"):
		return false
	var h := _okuzcu()
	player.frozen = true
	var c := await hud.choose(["UI_C28O_KOLONYA", "UI_C28O_KOLONYASIZ"], 0.0, 0 if GameState.autotest_variant == "okuz_kolonya" else 1)
	var verdi := c == 0 and GameState.spend("cologne", "okuzcu_28o")
	if verdi:
		GameState.flags["ch28o_koku"] = true      # 41o'da öküzcü bunu anar
		player.stow_hands(false)                  # kızak işi elleri cebe koymuştu
		await Stage.walk_player(player, h.global_position, 1.15, h.global_position + Vector3(0, 1.2, 0), 3.0)
		Stage.face(h, player.global_position)
		var bana := player.global_position - h.global_position
		bana.y = 0.0
		# Boş elinin avucunu açar. Kol yerine oturunca avucun yeri okunur, şişe oraya eğilir
		Stage.reach(h, h.global_position + Vector3(0, 1.0, 0) + bana.normalized() * 0.5, 3.9, true)
		player.show_prop("cologne", 4.7)
		if not Stage.fast():
			await get_tree().create_timer(1.3, false).timeout
			var d := Dok.kur(player, _bos_avuc(h), {"bekle": 0.1, "yuk": 0.1, "pay": 0.0, "sn": 1.0})
			var t := 0.0
			while t < 2.4:      # akış başlayana dek avucu izler: adam nefes aldıkça el kayıyor, kolonya yanına dökülüyordu
				if t < 0.7 and is_instance_valid(d):
					d.hedef = _bos_avuc(h)
				await get_tree().process_frame
				t += get_process_delta_time()
		h.set_meta("spk", "SPK_SOLDIER")      # kartta kendi yüzü; sözden sonra kalkar (gülle haberini o vermesin)
		get_tree().create_timer(7.0, false).timeout.connect(func() -> void:
			if is_instance_valid(h):
				h.remove_meta("spk"))
		hud.bark("SPK_SOLDIER", "REACT_SOLDIER_COLOGNE", 4.0)
		player.stow_hands(true)
	player.frozen = false
	if verdi and not Stage.fast():      # avucundakini yüzüne sürer, sonra öküzlerine döner
		await get_tree().create_timer(0.3, false).timeout
		h.emote("facepalm")      # üvendireyi tutmayan eliyle
		await get_tree().create_timer(1.9, false).timeout
	return verdi


## Üvendireyi tutmayan elin çizilen avucu (dünya)
func _bos_avuc(k: Soldier) -> Vector3:
	var gd := k.find_child("GDeri", true, false)
	if gd != null and gd.has_method("avuc"):
		var a: Array = gd.call("avuc", "l")
		if (a[1] as Vector3).is_finite():
			return a[1]
	return k.rig.elbow_l.to_global(Vector3(0, -0.28, 0.06))


## Koşulmaya geliyor. Su taşınırken kızak ilerlemiş olabilir: sınır bir daha yoklanır
func _okuz_cagir() -> void:
	var t: Dictionary = _ox_teams[0]
	var team: Node3D = t["team"]
	var h := _okuzcu()
	_su_bitir()
	if kizak.yol > OKUZ_SINIR or kizak.bitti:
		_okuz_durum = "gec"
		h.emote("shrug")
		hud._toast(tr("UI_PROMPT28O_OKUZCU_SIGMAZ"), Color("ffd27a"), 3.5)
		return
	_okuz_durum = "geliyor"
	kizak.cekici_cagir()      # öküzler yoldayken kızak çekilmez: onlardan önce yerine varmasın
	hud.set_objective(tr("UI_OBJ28O_OKUZ_GELIR"))
	t["kosulu"] = true
	if team.has_meta("kizak"):      # kendi kütük kızağı olduğu yerde kalır
		(team.get_meta("kizak") as Node3D).reparent(_haul_ek)
	(t["zincir"] as Node3D).visible = false
	_cekici = CekiciTakim.kur(self, team, h, kizak, {"zemin": _gyf})
	_cekici.kosuldu.connect(_okuz_kosuldu)
	# Bölüğün, Urban'ın, davulcunun ve su fıçısının açığından dolanır, halatın ucunun önünden yola girer
	var ilk := maxf(3.0, team.global_position.x + 1.5)
	var yol: Array = [Vector2(ilk, 133.0), Vector2(ilk + 5.0, 130.2), Vector2(haul_x + 16.5, 130.2), Vector2(haul_x + 19.5, 124.5), Vector2(haul_x + 22.0, 124.5)]
	if not await _cekici.yanas(yol.map(func(q: Vector2) -> Vector3: return Vector3(q.x, 0, q.y + O.z))):
		_okuz_durum = "gec"
		kizak.cekici_birak()


## Zincir bağlandı: bölük sevinir, Urban omuz silker, öküzler çeker
func _okuz_kosuldu() -> void:
	_okuz_durum = "kosuldu"
	((_ox_teams[0]["oxen"] as Array)[0] as Ox).bellow()
	for i in mini(4, kizak.haulers.size()):
		var s: Soldier = kizak.haulers[i]["s"]
		get_tree().create_timer(0.3 + 0.2 * i, false).timeout.connect(func() -> void:
			if is_instance_valid(s):
				s.emote("cheer"))
	urban.emote("shrug")


# Eşyasız karşılık: öküzler susuz, bir kova su taşınır (gidiş dönüş ~35 m). Oyuncu serbesttir, halata da dönebilir
func _su_basla() -> void:
	_okuz_durum = "su"
	_okuzcu().emote("shrug")
	_su_kutu = Props.interactable(_ox_teams[0]["team"], "su_ver", Vector3(2.4, 1.4, 1.6), Vector3(0, 0.7, 1.9))
	_kova_kutu.collision_layer = 2
	_su_iz = []
	_su_hedefi()


## Su işinin yazısı: kızak işi kendi yazısını koyunca (halat, kütük) ona bırakılır, el boşalınca geri gelir
func _su_hedefi() -> void:
	var iz: Array = [carrying, kizak.on_rope, kizak.need_roller, kizak.roller_held, kizak.basis_n]
	if iz == _su_iz:
		return
	_su_iz = iz
	if kizak.on_rope or kizak.need_roller or kizak.roller_held:
		return
	if carrying == "kova":
		hud.set_objective.call_deferred(tr("UI_OBJ28O_SU_VER"), (_ox_teams[0]["team"] as Node3D).to_global(Vector3(0, 1.0, 1.6)))
	else:
		hud.set_objective.call_deferred(tr("UI_OBJ28O_SU_AL"), _kova.global_position + Vector3(0, 0.7, 0))


func _su_al() -> void:
	if _okuz_durum != "su" or carrying == "kova" or kizak.roller_held or kizak.on_rope:
		return
	_yana_birak()
	carrying = "kova"
	hud.set_prompt("")
	_kova_ciz("kova")
	_kova.visible = false
	_kova_kutu.collision_layer = 0
	Audio.sfx("dok", -12.0)
	_carry = Node3D.new()
	_carry.position = Vector3(-0.3, -0.3, -0.8)
	player.camera.add_child(_carry)
	EsyaModel.kova_as(player, _carry, "kova", Vector3.ZERO)
	player.hiz_ver("yuk", 0.75)
	Carry.attach(player, _carry, {"weight": 0.75, "balance": true})


## Kova elden iner: yere, oyuncunun önüne (ya da verilen yere)
func _kova_birak(yer := Vector3.INF) -> void:
	carrying = ""
	player.hiz_al("yuk")
	player.free_hold = Vector3.INF
	if is_instance_valid(_carry):
		_carry.queue_free()
	_carry = null
	if yer == Vector3.INF:
		yer = _yol_disi(player.global_position - player.global_basis.z * 0.8 - player.global_basis.x * 0.35)
	_kova.global_position = Vector3(yer.x, gy(yer.x, yer.z), yer.z)
	_kova.visible = true
	_kova_kutu.collision_layer = 2 if _okuz_durum == "su" else 0


func _su_ver() -> void:
	if carrying != "kova" or _okuz_durum != "su":
		return
	_okuz_durum = "iciyor"
	hud.set_prompt("")
	var t: Dictionary = _ox_teams[0]
	var team: Node3D = t["team"]
	var h := _okuzcu()
	_kova_birak(team.to_global(Vector3(0.62, 0, 2.05)))
	Audio.sfx_at("dok", _kova, -8.0)
	((t["oxen"] as Array)[0] as Ox).bellow()
	hud.set_objective("")
	Stage.face(h, player.global_position)
	h.emote("nod")
	if not GameState.autotest:
		await get_tree().create_timer(1.8, false).timeout
		await Stage.walk_on_ground(h, team.to_global(Vector3(1.35, 0, 2.3)), _gyf, 1.6)
	if phase != "haul":
		return
	_kova.visible = false      # boş kovayı öküzcü sol eline alır
	var kv := h.give_tool("bucket", {"hand": "l", "activity": ""})
	var dolu := kv.get_node_or_null("GModel") if kv else null
	if dolu:
		dolu.free()
		EsyaModel.k38_el(kv, "bos_kova")
	Audio.sfx_at("al", h, -6.0)
	_okuz_cagir()


## Yerdeki kova eldekiyle aynı model: alınana dek boş, doldurulunca dolu
func _kova_ciz(ad: String) -> void:
	var eski := _kova.get_node_or_null("GModel")
	if eski:
		eski.free()
	var m := EsyaModel.k38_el(_kova, ad)
	if m == null:
		if eski == null and _kova.get_node_or_null("Kova") == null:
			Mutfak.kova(_kova, Vector3.ZERO, 0.17, 0.3, Color("3a4a52"))
		return
	var alt := INF
	var ters := _kova.global_transform.affine_inverse()
	for mi: MeshInstance3D in _kova.find_children("*", "MeshInstance3D", true, false):
		alt = minf(alt, ((ters * mi.global_transform) * mi.get_aabb()).position.y)
	m.position.y = -alt      # modelin kökü kulpunda


## Yere bırakılan yük kızağın, çekenlerin ve öküzlerin yolunda kalmaz: oyuncunun durduğu yana iner
func _yol_disi(q: Vector3) -> Vector3:
	if absf(q.z - HAUL_Z) < 2.9 and q.x > HAUL_FROM - 5.0 and q.x < HAUL_TO + 19.0:
		q.z = HAUL_Z + (2.9 if player.global_position.z >= HAUL_Z else -2.9)
	return q


## Eldeki yük (kova, gülle) oyuncunun yanına iner: önünde konuştuğu kişi ya da uzandığı eşya var. Sağı kapalıysa soluna
func _yana_birak() -> void:
	if not carrying in ["kova", "gulle"]:
		return
	var p := player.global_position
	var yan := player.global_basis.x * 0.8
	var r := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.4, 0), p + yan * 1.3 + Vector3(0, 0.4, 0), 1)
	r.exclude = [player.get_rid()]
	if not get_world_3d().direct_space_state.intersect_ray(r).is_empty():
		yan = -yan
	if carrying == "kova":
		_kova_birak(_yol_disi(p + yan))
	else:
		_gulle_birak(p + yan)


## Halata ya da kütüğe uzanan, elindekini (kova, gülle) yere bırakır
func _kova_yere() -> void:
	if carrying in ["kova", "gulle"]:
		_drop()


func _su_bitir() -> void:
	_kova_yere()
	if is_instance_valid(_su_kutu):
		_su_kutu.queue_free()
	_su_kutu = null
	if _kova_kutu:
		_kova_kutu.collision_layer = 0


# ---------------------------------------------------------------- kızak çekilirken gezen oyuncunun küçük işleri (sayaç, görev yazısı yok)

const GULLE_YERI := Vector3(-4.5, 0.15, 0.2)      # Urban'ın yığınındaki boş yer (topun yereli)

var _yerdeki: Node3D           # surdan gelen, yerde duran güllelerden oyuncuya en yakını
var _yerdeki_kutu: StaticBody3D
var _gulle_kutu: StaticBody3D  # yığının başı
var _gulle_t := 0.0
var _gulle_kondu := false
var _namluda := false
var _namlu_bakis := Vector3.ZERO      # yan topun sura baktığı yer


## Surdan gelen gülle yerde kalır: oyuncu alıp Urban'ın yığınına koyabilir (bir kez)
func _tick_gulle(delta: float) -> void:
	if GameState.autotest or carrying == "gulle":
		return
	if phase != "haul" or _gulle_kondu:
		if is_instance_valid(_yerdeki_kutu):
			_yerdeki_kutu.queue_free()
		return
	_gulle_t -= delta
	if _gulle_t > 0.0:
		return
	_gulle_t = 1.0
	if _gulle_kutu == null:
		_gulle_kutu = Props.interactable(gun, "gulle_koy", Vector3(2.0, 1.2, 2.4), Vector3(-4.7, 0.5, -0.4))
		_gulle_kutu.collision_layer = 0
		_namlu_kur()
	var son: Node3D = null
	var en := INF
	for n: Node3D in get_tree().get_nodes_in_group("yatan_gulle"):
		if n.is_queued_for_deletion() or not is_ancestor_of(n):
			continue
		var q := n.global_position
		var yatti: bool = (n.get_meta("yattigi", Vector3.INF) as Vector3).distance_to(q) < 0.02      # havadaki, yuvarlanan alınmaz
		n.set_meta("yattigi", q)
		# Kızağın ve çekenlerin yolundaki de alınmaz: altlarında kalır
		if yatti and absf(q.z - HAUL_Z) > 2.6 and q.distance_to(player.global_position) < en:
			en = q.distance_to(player.global_position)
			son = n
	if son == null or son == _yerdeki:
		return
	if is_instance_valid(_yerdeki_kutu):
		_yerdeki_kutu.queue_free()
	_yerdeki = son
	_yerdeki_kutu = Props.interactable(son, "gulle_al", Vector3(0.9, 0.9, 0.9), Vector3.ZERO)


func _gulle_al() -> void:
	if carrying == "gulle" or not is_instance_valid(_yerdeki) or kizak.on_rope or kizak.roller_held:
		return
	_yana_birak()
	carrying = "gulle"
	hud.set_prompt("")
	Audio.sfx("al", -7.5, 0.95)
	_yerdeki.remove_from_group("yatan_gulle")      # elde taşınırken eskiyen gülleyle silinmesin
	_yerdeki.visible = false
	_yerdeki_kutu.collision_layer = 0
	_gulle_kutu.collision_layer = 2
	_carry = Node3D.new()
	_carry.position = Vector3(0, -0.25, -0.58)
	player.camera.add_child(_carry)
	EsyaModel.agi_degistir(Props.ball(_carry, 0.16, Vector3.ZERO, Color("6e6a62"), Vector3.ONE, 10), "esya_gulle",
		{"e": EsyaModel._DUZ_E, "k": Vector3(1, 0, 0), "ton": Color(0.62, 0.62, 0.62)})      # göz önünde güneşte bembeyaz duruyordu
	player.iki_kolla(_carry)
	player.hiz_ver("yuk", 0.6)      # kırk beş kiloluk taş


func _gulle_birak(yer := Vector3.INF, yigina := false) -> void:
	carrying = ""
	player.hiz_al("yuk")
	player.free_hold = Vector3.INF
	if is_instance_valid(_carry):
		_carry.queue_free()
	_carry = null
	_gulle_kutu.collision_layer = 0
	if not is_instance_valid(_yerdeki):
		return
	if yer == Vector3.INF:
		yer = player.global_position - player.global_basis.z * 0.8
	if not yigina:
		yer = _yol_disi(yer)
		yer.y = gy(yer.x, yer.z) + 0.13
		_yerdeki_kutu.collision_layer = 2
		_yerdeki.set_meta("yattigi", yer)
		_yerdeki.add_to_group("yatan_gulle")
	_yerdeki.global_position = yer
	_yerdeki.visible = true
	Audio.sfx_at("gulle_yer", yer, -12.0, 1.1)


func _gulle_koy() -> void:
	if carrying != "gulle":
		return
	hud.set_prompt("")
	_gulle_kondu = true
	_gulle_birak(gun.to_global(GULLE_YERI), true)
	if player.global_position.distance_to(urban.global_position) < 30.0:
		Stage.face(urban, player.global_position)
		urban.emote("cheer")


## Yan bataryanın (ovadaki en yakın orta boy top) kuyruğu: başına geçen namlunun üstünden bakabilir
func _namlu_kur() -> void:
	var en: Dictionary = {}
	for g: Dictionary in walls.field._guns:
		if en.is_empty() or absf((g["muzzle"] as Vector3).x + 36.0) < absf((en["muzzle"] as Vector3).x + 36.0):
			en = g
	if en.is_empty():
		return
	var kuyruk: Vector3 = walls.field.to_global((en["muzzle"] as Vector3) - (en["dir"] as Vector3) * (7.0 if en["big"] else 5.8))
	Props.interactable(_haul_ek, "namlu_bak", Vector3(2.0, 1.4, 1.2), _haul_ek.to_local(kuyruk))
	var d: Vector3 = (walls.field.global_basis * (en["dir"] as Vector3)).normalized()
	var m := (sur.dis_sur_z1() - kuyruk.z) / minf(d.z, -0.1)
	_namlu_bakis = Vector3(kuyruk.x + d.x * m, sur.dis_yol_y() + 1.1, sur.dis_sur_z1())


## Yan bataryanın arkasından, namlunun üstünden sura bakış; o sırada surdan bir gülle kalkar: nereden atıldığı görülür
func _namlu_bak() -> void:
	if _namluda or kizak.on_rope or kizak.roller_held:
		return
	_yana_birak()
	_namluda = true
	hud.set_prompt("")
	var p := player.global_position
	var at := Vector3(p.x + 9.0, 0, p.z - 14.0)
	at.y = gy(at.x, at.z)
	get_tree().create_timer(1.6, false).timeout.connect(func() -> void: _uzaga_gulle(at, 0.1, _namlu_bakis.x + 2.5))
	await GitBak.yap(self, p, _namlu_bakis, {"yakinlas": 0.55, "kal": 2.6})
	_namluda = false


func _bot_okuz() -> void:
	await _okuzcu_kullan()
	if _okuz_durum == "su":
		_on_interact("su_al")
		_on_interact("su_ver")


## Batarya zemini (yayma P4): siper dibinde kazık çukurlarının çamuru, kızak yolunda çamur ve ayak izi, gelinen yolda
## kızak ve toynak izi, kazık yığınının dibinde yonga. Her tür tek çoklu ağ. Eskiden düz petek taş levhaydı.
func _build_ground() -> void:
	for bx: float in [-2.6, 14.4]:
		Nature.ground_detail(self, Rect2(bx, 112.6 + O.z, 6.2, 1.5), "mud", 2.4, 2801 + int(bx), _gyf)
	Nature.ground_detail(self, Rect2(-24.0, HAUL_Z - 2.8, 52.0, 5.6), "mud", 0.5, 2802, _gyf)
	Nature.ground_detail(self, Rect2(-24.0, HAUL_Z - 3.4, 52.0, 6.8), "footprint", 0.55, 2803, _gyf)
	Nature.ground_detail(self, Rect2(16.4, 119.2 + O.z, 3.4, 2.6), "chips", 3.0, 2804, _gyf)
	for rz: float in [-0.55, 0.55]:
		Nature.trail(self, [Vector3(-70.0, 0, HAUL_Z + rz), Vector3(HAUL_FROM - 4.6, 0, HAUL_Z + rz)], "wheel_ruts", _gyf, 1.0, 2805 + int(rz * 10.0), 0.05)
	Nature.trail(self, [Vector3(-70.0, 0, HAUL_Z + 4.0), Vector3(-14.0, 0, HAUL_Z + 4.0)], "hoofprint", _gyf, 0.5, 2807, 1.6)


	_batarya_cevresi()


## Bataryanın çevresi boş, düz bir ovaydı: yedek makaralar, don yağı kazanı (kızak yolu yağlanır), su fıçısı, halat, alet; nöbeti
## devreden bölük ateş başında; kütük yontanlar. Hepsi kızak yolunun ve oyuncunun yürüdüğü yerin dışında, yalnız görünüş.
var _haul_ek: Node3D
func _batarya_cevresi() -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 2828
	var yer := func(x: float, z: float) -> Vector3: return Vector3(x, gy(x, z + O.z), z + O.z)
	var kok := Node3D.new()
	kok.name = "BataryaCevresi"
	add_child(kok)
	# Zemin: siper önü ve yol dışında ot, çakıl, çiğnenmiş çamur; öküzlerin yanında saman
	var bos := func(x: float, z: float) -> bool: return absf(z - HAUL_Z) > 3.4 and not (x > 3.0 and x < 16.0 and z < 121.5 + O.z)
	Nature.ground_detail(kok, Rect2(-26.0, 114.0 + O.z, 56.0, 26.0), "grass", 0.7, 2811, _gyf, bos)
	Nature.ground_detail(kok, Rect2(-26.0, 114.0 + O.z, 56.0, 26.0), "tall_grass", 0.06, 2812, _gyf, bos)
	Nature.ground_detail(kok, Rect2(-26.0, 114.0 + O.z, 56.0, 26.0), "pebble", 0.8, 2813, _gyf)
	Nature.ground_detail(kok, Rect2(-20.0, 114.0 + O.z, 44.0, 20.0), "camp_mud", 0.09, 2814, _gyf)
	Nature.ground_detail(kok, Rect2(-14.0, 134.5 + O.z, 18.0, 6.0), "straw", 0.5, 2815, _gyf)
	Nature.ground_detail(kok, Rect2(24.0, 125.5 + O.z, 5.0, 4.0), "chips", 2.2, 2816, _gyf)
	# Kütük yontulan yer: iki sehpada yarı yontulmuş makara, balta, istif
	var s0: Vector3 = yer.call(26.2, 127.2)
	var kz: Array = []
	for sx: float in [-0.95, 0.95]:
		for sz: float in [-1.0, 1.0]:
			kz.append([s0 + Vector3(sx, -0.05, sz * 0.42), s0 + Vector3(sx, 0.72, -sz * 0.16), 0.045])
	Mutfak.direkler(kok, kz, Color("6d5438"), 2821)
	Mutfak.direkler(kok, [[s0 + Vector3(-1.5, 0.78, 0), s0 + Vector3(1.45, 0.78, 0.03), 0.22]], Color("9a7a52"), 2822)
	var is0: Vector3 = yer.call(29.2, 128.4)
	var ist: Array = []
	for i in 6:
		var kat := 0 if i < 3 else (1 if i < 5 else 2)
		ist.append([is0 + Vector3(((i - [0, 3, 5][kat]) - (2 - kat) * 0.5) * 0.5, 0.23 + kat * 0.41, -1.45 + rn.randf_range(-0.1, 0.1)),
				is0 + Vector3(((i - [0, 3, 5][kat]) - (2 - kat) * 0.5) * 0.5 + rn.randf_range(-0.03, 0.03), 0.23 + kat * 0.41, 1.45), 0.235])
	Mutfak.direkler(kok, ist, Color("7a5f42"), 2823)
	Mutfak.kati(kok, Vector3(1.5, 1.2, 2.9), is0 + Vector3(0, 0.6, 0))
	Mutfak.kati(kok, Vector3(2.9, 1.0, 0.7), s0 + Vector3(0, 0.5, 0))
	Mutfak.esya(kok, "esya/esya_balta", s0 + Vector3(0.5, 1.02, 0.02), Vector3(0.24, 0.1, 0.72), 70.0)
	# Halatçıların suyu, yedek halat, alet sandığı
	var f0: Vector3 = yer.call(15.4, 132.6)
	Mutfak.su_ficisi(kok, f0, 0.42, 0.95)
	Mutfak.esya(kok, "esya/el/esya_testi", f0 + Vector3(0.75, 0, 0.2), Vector3(0.26, 0.42, 0.26), 40.0)
	Mutfak.sandik(kok, f0 + Vector3(2.0, 0, 0.3), Vector3(0.95, 0.5, 0.55), 12.0)
	Stage.rope_coil(kok, f0 + Vector3(-1.3, 0, 0.4), 0.42, 4.0, 0.036)
	Stage.rope_coil(kok, f0 + Vector3(-1.28, 0.066, 0.42), 0.39, 3.5, 0.036, Color("a8895a"))
	# Nöbeti devreden bölük (öküzlerin yolunun dışında)
	Mutfak.ates_basi(kok, yer.call(-17.5, 128.9), -PI * 0.25, 6, 3, _gyf)
	var at := Node3D.new()
	kok.add_child(at)
	at.position = yer.call(-17.5, 128.9)
	Mutfak.yer_ocagi(at, 0.42, 2831)
	Mutfak.catma(kok, yer.call(-21.6, 129.6), 4)
	# Ovanın ön planı: ateş başına inen çiğnenmiş patika, sökülmüş çadırın ipleri ve kazıkları, indirilmiş yük, mola verenler
	var on := preload("res://scripts/level/on_plan.gd")
	var oz := O.z
	on.patika(kok, [Vector2(-1.0, 139.4 + oz), Vector2(-7.5, 137.6 + oz), Vector2(-12.4, 134.2 + oz), Vector2(-16.2, 131.0 + oz)], _gyf, 41)
	on.patika(kok, [Vector2(-7.5, 137.6 + oz), Vector2(-15.0, 139.6 + oz), Vector2(-25.0, 138.8 + oz)], _gyf, 42)
	on.cadir_yeri(kok, Vector2(-14.6, 136.7 + oz), 0.6, _gyf, 6)
	on.mola(kok, Vector2(-9.6, 133.4 + oz), 0.5, _gyf, 7, 2)
	on.yuk(kok, Vector2(-19.6, 134.4 + oz), 1.0, _gyf, 9)
	# Don yağı kazanı, dolu kovalar: yalnız çekme gününde (kızak yolunun kalasları bununla yağlanır)
	_haul_ek = Node3D.new()
	add_child(_haul_ek)
	var y0: Vector3 = yer.call(-8.6, 129.4)
	Mutfak.kazan(_haul_ek, y0, 0.86, 30.0, {"icerik": Color("d8c48a"), "ton": Color(0.5, 0.47, 0.44), "doygunluk": 0.3})
	for i in 3:
		Mutfak.kova(_haul_ek, yer.call(-7.3 + i * 0.46, 129.0 - 0.3 * (i % 2)), 0.17, 0.3, Color("d6c594"))
	_kova = Node3D.new()      # öküzlere su taşınan kova
	_haul_ek.add_child(_kova)
	_kova.position = yer.call(KOVA_YERI.x, KOVA_YERI.z)
	_kova_ciz("bos_kova")
	_kova_kutu = Props.interactable(_kova, "su_al", Vector3(1.2, 1.2, 1.2), Vector3(0, 0.5, 0))
	_kova_kutu.collision_layer = 0      # öküzcü su isteyene dek
	_haul_ek.visible = false


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(28, _outcome)
	if not GameState.autotest:
		hud.soz_akisi([["SPK_NIHAT", "D28O_N_END"]])      # "Kaydınız alındı Tolga Bey": tutanak ekrandayken
	await Siege.show_page(hud, 28)
	if not GameState.autotest:
		await hud.soz_bitsin()
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(28)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW28O_TITLE")
	c.nodes = [
		{"id": "stakes", "key": "FLOW28O_STAKES", "pos": Vector2(0.5, 0.12)},
		{"id": "28O.1", "key": "FLOW_28O_1", "pos": Vector2(0.3, 0.34), "outcome": true},
		{"id": "28O.2", "key": "FLOW_28O_2", "pos": Vector2(0.7, 0.34), "outcome": true},
		{"id": "shot", "key": "FLOW28O_SHOT", "pos": Vector2(0.5, 0.56)},
	]
	c.edges = [["stakes", "28O.1"], ["stakes", "28O.2"], ["28O.1", "shot"], ["28O.2", "shot"]]
	for k in ["stakes", _outcome, "shot"]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH28O_STATS") % [slips, tr("UI_CH28O_HIT") if hit else tr("UI_CH28O_NOHIT"), Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "28O.1", "lose": "28O.2", "birak": "28O.2"}.get(v, "28O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("28", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and stakes == STAKES and haul_x >= HAUL_TO
	ok = ok and (slips >= 1 if v == "lose" else slips == (1 if v == "birak" else 0))
	# Edirne'nin izi: kötü yolda kütük sık ve nişan Urban'da; iyi yolda kütük seyrek, nişan bandı geniş
	var want_every: float = {"edirne": 3.0, "edirne_ok": 6.0, "edirne_usta": 6.0}.get(v, ROLLER_EVERY)
	var yol: String = str(GameState.flags.get("ch28o_yol", ""))
	var not_ad: String = str(page.get("note", ""))
	ok = ok and yol == {"okuz": "okuz", "okuz_kolonya": "okuz", "birak": "birak"}.get(v, "halat")
	if v == "birak":
		ok = ok and not_ad == "UI_NOT28O_BIRAK" + ("" if hit else "M") and tr(not_ad) != not_ad
	if v.begins_with("okuz"):
		ok = ok and not_ad == "UI_NOT28O_OKUZ" + ("" if hit else "M") and tr(not_ad) != not_ad
	if v == "okuz_kolonya":
		ok = ok and GameState.charge("cologne") == 2 and GameState.flags.get("ch28o_koku", false)
	ok = ok and _master == (v in ["edirne", "edirne_usta"]) and is_equal_approx(_roller_every, want_every) \
		and is_equal_approx(gun_crew.tolerance, 24.0 if v in ["edirne_ok", "edirne_usta"] else 16.0)
	if v != "lose":
		ok = ok and rollers_set == {"edirne": 3, "edirne_ok": 1, "edirne_usta": 1}.get(v, 2)
	if v == "edirne":
		ok = ok and hit           # Urban'ın nişanı tutar
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s foto=%s usta=%s kütük=%.1f kızak=%.4f pay=%.1f kolonya=%d koku=%s)" % [expected, _outcome, not page.is_empty(),
			cam != null and cam.done, _master, _roller_every, haul_x, gun_crew.tolerance, GameState.charge("cologne"), GameState.flags.get("ch28o_koku", false)])
	print("AUTOTEST %s chapter=28o variant=%s outcome=%s stakes=%d slips=%d hit=%s master=%s roller_every=%.1f rollers=%d sur=%s yol=%s not=%s cekici=%.1f" % [
		"PASS" if ok else "FAIL", v, _outcome, stakes, slips, hit, _master, _roller_every, rollers_set, "eski" if sur.eski_mi else "yeni", yol, not_ad, kizak.cekici_m])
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
	kizak.goster(true)
	kizak.yere(1.0)
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = Vector3(haul_x - 9.0, gy(haul_x, HAUL_Z) + 4.5, HAUL_Z + 11.0)
	cv.look_at(sled.global_position + Vector3(5.0, 1.5, -2.0), Vector3.UP)
	cv.fov = 55.0
	cv.make_current()
	await get_tree().create_timer(0.6, false).timeout
	await _shot_png("c28o_cover.png")
	get_tree().quit()


# ================================================================ yürüyüş kanıtı (=yuru) ve kareler (=kare) — TAŞIMA-7

## Gerçek Player botu kazık işini gerçek tuşlarla yapar (ileri tuşu, E): açılış yeri → kazık yığını (E) → sıradaki çukur (E;
## tokmak bölümün kendi animasyonu) ×4. Çekiş (ritim) ve atış ölçülmez (bölümün kendi autotest botu). Satırlar:
## TASIMA28OYURU bacak=… ; son: TASIMA28OYURU OZET … ; mesafe: TASIMA28OMESAFE …
## =kare: aynı yol (bacaklar ışınlanır), çekiş ve atış bölümün autotest akışıyla; 6 an (--dialogshots; TASIMA28OKARE).
var _yz := {"bacak": 0, "takilma": 0, "dusme": 0, "tus_yok": 0, "sure": 0.0, "yol": 0.0}
var _kare_n := 0
var _kare_cekildi := {}


func _yuru_on() -> bool:
	return GameState.autotest and GameState.autotest_variant in ["yuru", "kare"]


func _kare_mi() -> bool:
	return GameState.autotest_variant == "kare"


func _yuru_surucu() -> void:
	await get_tree().process_frame
	Engine.time_scale = 1.0
	var set_ad := "eski" if sur.eski_mi else "yeni"
	var pile := Vector3(18.0, 0, 120.5) + O
	pile.y = gy(pile.x, pile.z)
	var bas := Vector3(16.0, 0, 123.0) + O
	print("TASIMA28OYURU set=%s O=%s haul_z=%.1f yigin=%s hedef=%s ova_y=%.2f" % [set_ad, O, HAUL_Z, pile, _hedef(), O.y])
	for m: Array in [["baslangic_yigin", bas, pile], ["yigin_cukur0", pile, _holes[0].global_position], ["yigin_cukur3", pile, _holes[3].global_position],
			["cukur_hedef_sur", _holes[0].global_position, _hedef()], ["top_hedef_sur", gun.global_position, _hedef()],
			["kizak_yolu", Vector3(HAUL_FROM, 0, HAUL_Z), Vector3(HAUL_TO, 0, HAUL_Z)], ["kizak_top", Vector3(HAUL_TO, 0, HAUL_Z), gun.global_position]]:
		var a: Vector3 = m[1]
		var b: Vector3 = m[2]
		print("TASIMA28OMESAFE set=%s %s=%.1f dy=%.1f" % [set_ad, m[0], Vector2(a.x - b.x, a.z - b.z).length(), b.y - a.y])
	while phase != "stakes" or player.frozen:
		await get_tree().process_frame
	await _kare_bir("acilis", _hedef() + Vector3(0, 4.0, 0))
	while stakes < STAKES:
		if player.frozen or _hammering:
			await get_tree().process_frame
			continue
		if carrying == "":
			await _yb("yigin", pile + Vector3(0, 0, -1.6), pile + Vector3(0, 0.5, 0))
			await _tus()
			if carrying == "":
				_yz["tus_yok"] += 1
				print("TASIMA28OYURU tus_yok yer=yigin odak=%s" % player.focus_id)
				_on_interact("stakes")
			await _kare_bir("kazik_yigini", _hedef() + Vector3(0, 4.0, 0))
		else:
			var h: Node3D = _holes[stakes]
			for k in _holes.size():
				if not _holes[k].has_meta("done"):
					h = _holes[k]
					break
			await _yb("cukur", h.global_position + Vector3(0, 0, 1.3), h.global_position + Vector3(0, 0.3, 0))
			var once := stakes
			await _tus()
			if stakes == once:
				_yz["tus_yok"] += 1
				print("TASIMA28OYURU tus_yok yer=cukur odak=%s" % player.focus_id)
				_on_interact("hole_%d" % _holes.find(h))
			await get_tree().process_frame
			await _kare_bir("kazik", _hedef() + Vector3(0, 4.0, 0))
	if not _kare_mi():
		return
	# =kare: çekiş ve atış bölümün kendi autotest akışıyla; anlar
	while phase != "haul" or player.frozen:
		await get_tree().process_frame
	await get_tree().create_timer(1.0, false).timeout
	await _kare_bir("kizak", sled.global_position + Vector3(4.0, 1.4, 0))
	while haul_x < (HAUL_FROM + HAUL_TO) * 0.5:
		await get_tree().process_frame
	var ps := sled.global_position + Vector3(6.0, 0, 9.0)
	player.global_position = Vector3(ps.x, gy(ps.x, ps.z) + 0.05, ps.z)
	await _kare_bir("kizak_yarim", _hedef() + Vector3(0, 2.0, 0))
	while phase != "shot":
		await get_tree().process_frame
	while not drill.active:
		await get_tree().process_frame
	await _kare_bir("top", _hedef() + Vector3(0, 4.0, 0))
	while cam == null:
		await get_tree().process_frame
	await get_tree().create_timer(0.6, false).timeout
	await _kare_bir("ilk_toz", _hedef() + Vector3(0, 3.0, 0))
	print("TASIMA28OKARE BITTI")


func _yuru_bitir() -> void:
	print("TASIMA28OYURU OZET set=%s bacak=%d takilma=%d dusme=%d tus_yok=%d sure=%.1f yol=%.1f kazik=%d/%d" % [
		"eski" if sur.eski_mi else "yeni", _yz["bacak"], _yz["takilma"], _yz["dusme"], _yz["tus_yok"], _yz["sure"], _yz["yol"], stakes, STAKES])
	get_tree().quit(0)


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
	if _kare_mi():
		player.global_position = Vector3(to.x, gy(to.x, to.z) + 0.05, to.z)
		player.velocity = Vector3.ZERO
	else:
		while t < 40.0:
			player.face(Vector3(to.x, player.global_position.y + 1.4, to.z))
			Input.action_press("move_forward")
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			var p := player.global_position
			yol += Vector2(p.x - son.x, p.z - son.z).length()
			son = p
			if p.y < gy(p.x, p.z) - 1.0:
				dus += 1
			var dd := Vector2(p.x - to.x, p.z - to.z).length()
			if dd < best - 0.2:
				best = dd
				iz = t
			if dd < 0.35:
				break
			if t - iz > 6.0:
				takil += 1
				break
		Input.action_release("move_forward")
	for k in 3:
		await get_tree().physics_frame
	player.face(bak)
	for k in 3:
		await get_tree().physics_frame
	_yz["bacak"] += 1
	_yz["takilma"] += takil
	_yz["dusme"] += mini(dus, 1)
	_yz["sure"] += t
	_yz["yol"] += yol
	print("TASIMA28OYURU bacak=%s sure=%.1f yol=%.1f takilma=%d dusme=%d son=%s odak=%s" % [ad, t, yol, takil, dus,
		player.global_position.snapped(Vector3.ONE * 0.1), player.focus_id])


func _kare_bir(ad: String, bak: Vector3) -> void:
	if not _kare_mi() or _kare_cekildi.has(ad):
		return
	_kare_cekildi[ad] = true
	var dir := GameState.dialog_shots_dir if GameState.dialog_shots_dir != "" else GameState.shots_dir
	if dir == "":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	if ResourceLoader.exists("res://tests/_ist/tasima7_pik.gd"):      # tests/ pakete girmez: preload bölümü indirilen oyunda derletmiyordu
		load("res://tests/_ist/tasima7_pik.gd").uygula(self)
	player.face(bak)
	for k in 20:
		await get_tree().process_frame
	player.face(bak)
	if ResourceLoader.exists("res://tests/_ist/tasima7_pik.gd"):
		load("res://tests/_ist/tasima7_pik.gd").yaz(self, ad)
	var dc := 0.0
	var pr := 0.0
	for k in 4:
		await RenderingServer.frame_post_draw
		dc += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		pr += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_kare_n += 1
	var f := dir.path_join("an_%02d_%s.jpg" % [_kare_n, ad])
	get_viewport().get_texture().get_image().save_jpg(f, 0.85)
	print("TASIMA28OKARE %s oyuncu=%s cizim=%.0f ilkel=%.0f sur=%s" % [f.get_file(), player.global_position.snapped(Vector3.ONE * 0.1),
		dc / 4.0, pr / 4.0, "eski" if sur.eski_mi else "yeni"])
