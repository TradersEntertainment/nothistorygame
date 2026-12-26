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
## Dallanma v3: Edirne yolu (35O.2: kütük sık, 35O.1: seyrek) ve Edirne'deki deneme atışı (34O.2: nişanı Urban alır,
## 34O.1: nişan bandı geniş) burada hatırlanır.
##   --autotest[=lose|edirne|edirne_ok]   (varsayılan: 28O.1; =lose: kütük beklemeden bir kez çekilir;
##   edirne: 34O.2 + 35O.2, edirne_ok: 34O.1 + 35O.1)

const Mutfak := preload("res://scripts/level/mutfak.gd")
const IsDurumu := preload("res://scripts/level/is_durumu.gd")      # iş = dünya = sonuç: kazık ve kütük işi dünyadan okunur
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const GulleIzi := preload("res://scripts/level/gulle_izi.gd")
const STAKES := 4
const YIGIN := [Vector3(18.0, 0, 120.5), Vector3(0.6, 0, 118.8)]      # iki kazık yığını: sağdaki iki deliğe, soldakine
const DAVUL_HEY := 0.47        # hazırlık vuruşu ("hey"), asıl vuruştan yarım saniye önce
const DAVUL_AN := 0.8          # asıl vuruş yeşil bölgenin ortasında: davulla basan tam vaktindedir
const HAUL_FROM := -3.0       # kızağın x'i (bataryanın arkasındaki yol boyunca, +x'e çekilir)
const HAUL_TO := 9.0           # LandWalls.CANNON.x
## Kızak yolu mevzinin arka kenarında: barut fıçılarının (z ≤ 121,8) ve yan sepet duvarlarının (SiegeField.GUN_GATE_Z)
## gerisinden geçer. Eskiden z 122'deydi: kızak fıçıların, çeken bölük sepetlerin içinden geçiyordu.
const HAUL_Z_E := 124.5
## Yeni sette (TAŞIMA-7) bölüm yeni Mesoteikhion surunun SAĞLAM kipinde (11 Nisan: sur henüz gediksiz; eski set `intact`).
## Bölümün bütün işi ovada, bataryada (22o/32o kalıbı): ovadaki her yer eski koordinat + SurSet.ova_ofs (O) → aralarındaki
## mesafeler AYNI (kızak yolu HAUL_Z eski 124,5 → 124,5 + O.z, HAUL_FROM/HAUL_TO aynı). Sur yalnız hedef: ilk gülle sağlam
## dış surun ova yüzüne iner (gedik x'i = varsayılan kipin oyun gediğinin yeri, SurSet çerçevesi). Süreler (ROLLER_EVERY,
## STEP) aynı. Geri dönüş: ESKI_SUR ya da --eskisur[=28o].
const ESKI_SUR := false
var sur: SurSet
var O := Vector3.ZERO
static var _O := Vector3.ZERO          # gy() statik: ova kaydırması
var HAUL_Z := HAUL_Z_E
const ROLLER_EVERY := 4.0
const STEP := 1.0              # iyi bir "hey-yap" başına kızağın yolu (m); tam vaktinde 1,3
const ROLLER_SLOTS := [-3.0, 0.0, 3.0]    # kızağın altındaki kütüklerin yerleri (kızağa göre x)

var walls: LandWalls
var player: Player
var hud: Hud
var meter: RowMeter
var drill: GunDrill
var gun_crew: CannonCrew
var cam: TespitCam
var gun: Node3D
var urban: Person
var horse: Horse
var sultan: Person
var sled: Node3D
var _rollers: Array[Node3D] = []      # kızağın altındakiler (arkadan öne)
var _free_roller: Node3D               # arkadan çıkmış, yerde bekleyen kütük
var _teams: Array[Soldier] = []
var _nose := 0.0                       # kızağın burnunun eğikliği (önde kütük yokken)
var phase := "intro"
var _outcome := ""
var stakes := 0
var carrying := ""
var _carry: Node3D
var _holes: Array[Node3D] = []         # meta "done": delik tutuldu (biri çakıyor), "dolu": kazık çakıldı (sayılan bu)
var _yigin: Array[Node3D] = []         # yığının üstünden alınabilen kazıklar: alındıkça yığın azalır
var _azap: Person                      # çiti çakan azap: oyuncu işi bırakırsa sürdürür
var _azap_is := false
var _azap_tasiyor := false             # öne götürülen kütük azabın omzunda
var _son_kazik: Node3D
var _basis_n := 0                      # davula kaç kez basıldı (iyi kötü): oyuncunun emeği
var haul_x := HAUL_FROM
var _next_roller := ROLLER_EVERY
## Dallanma v3: Edirne yolunun (35o) izi. Köprü kırıldıysa ya da araba kaydıysa (35O.2) kızağın kayağı çatlak: kütük
## sık gerekir; yol temiz geçtiyse (35O.1) öküzcüler Tolga'yı tanır, kütük seyrek.
var _roller_every := ROLLER_EVERY
var _master := false          # 34O.2: Urban nişanı Tolga'ya bırakmadı
var need_roller := false
var roller_held := false
var rollers_set := 0          # kızağın önüne konan kütük (35O.2: 4, 35O.1: 2, yoksa 3)
var slips := 0
var _acc := 0.0
var hit := false
var _photo := ""
var _focus := ""
var _ball_t := 4.0
var _ball_n := 0
const KIZAK_YARI := 2.35      # kızağın ortasından yana: oyuncu bundan içeri giremez
var _t := 0.0
# yayma P4: halatçılar zeminin çocuğu (kızağın değil), kişi başına gecikmeyle kızağın ardından adım atar
var _haulers: Array[Dictionary] = []   # {"s": Soldier, "ox": kızağa göre x, "oz": z, "fx": izlediği kızak x'i, "wait": -1}
var _ropes: Array[MeshInstance3D] = []  # iki çekme halatı (dünya), uçları kızak halkasında ve sonda yerde kangal
var _coils: Array[MeshInstance3D] = []
var _on_rope := false                  # oyuncunun iki eli halatta (kızağın burnunun yanında, ilk halatçının önünde)
var _rope_side := 1.0
var _rope_yuru := 0.0                  # halattayken yürüme tuşu ne kadar basılı (kısa dokunuş halatı bıraktırmaz)
var _tutma: Node3D
var _davulcu: Person
var _davul: DrumBeat
var _davul_evre := 0.0
var _yigin_sol: Array[Node3D] = []
var _surt := 0.0
var _kazicilar: Array[Node3D] = []     # 6 Nisan: toprağa giren ordu
var _topcular: Array[Person] = []
var _seyirci: Array[Soldier] = []
var _ox_teams: Array[Dictionary] = []  # yakın, canlı öküz takımları (koşumlu, kızak çekerek yürür)
var _herd: Array[Node3D] = []          # uzak, durağan öküz sıraları (çoklu ağ)
var _gyf := func(x: float, z: float) -> float: return gy(x, z)


func _ready() -> void:
	GameState.snapshot(28)
	if GameState.autotest and GameState.autotest_variant.begins_with("edirne"):
		var bad := GameState.autotest_variant == "edirne"
		GameState.chapter_outcomes[34] = "34O.2" if bad else "34O.1"
		GameState.chapter_outcomes[35] = "35O.2" if bad else "35O.1"
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	meter = RowMeter.new()
	hud.add_child(meter)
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
	walls.field_keep = [Rect2(-18.0, 120.0, 48.0, 9.0)]     # kızak yolu ve çeken bölük: ova eşyası konmaz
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
	_build_stakes()
	_build_sled()
	_tutma = Node3D.new()
	add_child(_tutma)
	_tutma.global_basis = Basis.looking_at(Vector3(-1, 0, 0))
	# Ritmi veren davulcu kızağın yanında yürür (davul sesi boşluktan geliyordu)
	_davulcu = Stage._st_person(self, Color("8a2b22"), "turban", Vector3.ZERO)
	_davulcu.set_meta("no_yield", true)
	_davul = DrumBeat.attach(_davulcu, Color("c8a070"), false)
	_haul_show(false)        # Şahi 6 Nisan'da daha yolda: kızak ve çeken bölük 11 Nisan'da görünür (açılışta duruyordu)
	_build_oxen()
	_build_ground()
	_mevzi_bos(true)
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
		tw.chain().tween_callback(func(): Audio.sfx_at("land_thud", h, -4.0, 1.2))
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
	Audio.sfx("cannon", -17.0, 1.35)
	Audio.sfx("whoosh_fly", -12.0, 0.8)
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


## Omzunda kazık ya da kütük (Person.carry "plank" duruşu; kalasın yerine asıl yük)
func _azap_omuz(kutuk: bool) -> void:
	_azap.rig.is_dinlen = false
	_azap.rig.is_hedef = Vector3.INF
	_azap.drop_tools()
	_azap.carry("plank")
	for c in _azap._carried.get_children():
		_azap._carried.remove_child(c)
		c.queue_free()
	if kutuk:
		if EsyaModel.k38_el(_azap._carried, "kutuk", Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.7, 1.0, 0.7)), Vector3(0.04, 0.08, 0.1))) == null:
			Mutfak.direkler(_azap._carried, [[Vector3(0.04, 0.08, -0.8), Vector3(0.04, 0.08, 0.8), 0.15]], Color("8a6a44"), 287)
	else:
		Mutfak.direkler(_azap._carried, [[Vector3(0, 0.03, -1.05), Vector3(0, 0.03, 0.75), 0.075, 0.3]], Color("8a6844"), 288)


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
		Audio.sfx_at("pick_tap", st, 0.0, 0.75 + 0.05 * (i % 3))
	_azap.rig.is_dinlen = true


## Oyuncu kazık işini bırakmış: azap yığından bir kazık alır, boş bir deliğe çakar. Son boş delik oyuncunundur
func _azap_kazik() -> void:
	var bos := _bos_delikler()
	if _azap_is or phase != "stakes" or bos.size() < 2:
		return
	_azap_is = true
	# Oyuncunun yöneldiği (ona en yakın) delik değil, kalanların yığına en yakını
	bos.erase(bos.filter(func(h: Node3D) -> bool: return h.global_position == _kazik_yeri()).pop_front())
	bos.sort_custom(func(a: Node3D, b: Node3D) -> bool: return absf(a.global_position.x - 18.0) < absf(b.global_position.x - 18.0))
	var h: Node3D = bos[0]
	h.set_meta("done", true)
	_update_objective()
	var pile := Vector3(18.0, 0, 120.5) + O
	_azap.remove_meta("no_yield")
	await _azap_git([pile + Vector3(1.6, 0, 1.3)])
	_yigindan()
	_azap_omuz(false)
	Audio.sfx_at("land_pot", _azap, -8.0, 0.7)
	var hp := h.global_position
	var yer := hp + Vector3(0.46, 0, 0.6)
	# Topun döşemesinin öbür yanına mevzinin arkasından dolanır (oyuncu yolun üstündeyse onun da arkasından)
	var az := 122.9 + O.z if absf(player.global_position.z - 122.9 - O.z) > 1.4 else player.global_position.z + 1.9
	await _azap_git([Vector3(19.6, 0, 122.0 + O.z), Vector3(18.0, 0, az), Vector3(1.2, 0, az), yer] if hp.x < 9.0 else [yer + Vector3(0, 0, 3.0), yer])
	var yuk := _azap.drop_carry()
	if yuk:
		yuk.queue_free()
	await _azap_vur(_kazik_dik(h, 0.04), 4, 0.19)
	h.set_meta("dolu", true)
	_azap_is = false


## Kütük arkada bekliyor, oyuncu almıyor: azap omuzlayıp öne götürür. Oyuncu ondan önce alırsa bırakır
func _azap_kutuk() -> void:
	if _azap_is or not _kutuk_yerde():
		return
	_azap_is = true
	await _azap_git([_free_roller.global_position + Vector3(0.2, 0, 1.9)], 2.4)
	if _kutuk_yerde():
		_azap_tasiyor = true
		_kutuk_al()
		_azap_omuz(true)
		_update_objective()
		await _azap_git([Vector3(haul_x - 3.0, 0, HAUL_Z + 3.0), Vector3(haul_x + 5.6, 0, HAUL_Z + 2.5)], 1.7)
		Stage.face(_azap, sled.to_global(Vector3(5.6, 0, 0)))
		var yuk := _azap.drop_carry()
		var bas := yuk.global_transform if yuk else Transform3D.IDENTITY
		if yuk:
			yuk.queue_free()
		_azap_tasiyor = false
		if phase == "haul" and need_roller:
			_kutuk_koy(bas)
	await _azap_git([Vector3(haul_x - 3.0, 0, HAUL_Z + 3.2)])
	_azap.face_toward(sled.global_position)
	_azap_is = false


## Çıkan kütük yerde, kimse almamış
func _kutuk_yerde() -> bool:
	return phase == "haul" and need_roller and not roller_held and not _azap_tasiyor and is_instance_valid(_free_roller) and _free_roller.visible


## Kütük yerden kalkar (alınma alanı gider)
func _kutuk_al() -> void:
	_free_roller.visible = false
	for c in _free_roller.get_children():
		if c is StaticBody3D:
			c.queue_free()


## Kütük kızağın önüne kondu (oyuncu ya da azap): kızak yeniden çekilir
func _kutuk_koy(bas := Transform3D.IDENTITY) -> void:
	need_roller = false
	if _on_rope:
		hud.set_prompt("")
	rollers_set += 1
	_roller_in(_free_roller, bas)
	_free_roller = null
	Audio.sfx("land_thud", -8.0, 1.2)
	meter.say(tr("UI_HAUL_ROLLER_OK"), Color("9fe08a"), 1.4)
	_update_objective()


## Kızak: kalın kirişler, üstünde iki parçalı tunç namlu; altında üç makara kütüğü. +X yönüne çekilir.
func _build_sled() -> void:
	sled = Node3D.new()
	add_child(sled)
	_kizak_govde()
	for x: float in ROLLER_SLOTS:
		_rollers.append(_roller(sled, Vector3(x, 0.26, 0)))
	# Çeken bölükler: kızağın ön köşelerinden iki halat; adamlar iki halatın arasında, yüzleri kızağa dönük, kendi
	# yanlarındaki halatı iki elle tutar (Soldier "haul": eller halatın üstünde; halat dışta, iki yandan da görünür).
	# Eskiden kollar sabit açıdaydı, halat ellerin altından geçiyordu.
	var rope_col := Color("b89a6a")
	for side: float in [-1.0, 1.0]:
		var a := Vector3(4.45, 0.82, side * 1.05)
		var b := Vector3(17.8, 1.0, side * 1.75)
		Props.cyl(sled, 0.06, 0.5, a + Vector3(0.05, -0.05, 0), rope_col.darkened(0.2), Vector3(0, 0, 90), 6)   # kızağa bağlandığı halka
		# Halat (yayma P4): kızak halkasından halatçıların ellerinden geçer, sonda yere iner, ucu kangal. Eskiden kızağın
		# çocuğu iki düz krem çubuktu (Props.cyl), sarkmasız ve uçsuz.
		_ropes.append(Stage.rope(self, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.036, rope_col))
		_coils.append(Stage.rope_coil(self, Vector3.ZERO, 0.34, 3.5, 0.036, rope_col))
		for k in 6:
			var s := Soldier.new([Color("b3262d"), Color("6a4a3a"), Color("e8e0d0"), Color("2f5fa8")][(k + int(side + 1.0)) % 4], "haul",
				["bork", "turban", "azap"][k % 3])
			s.set_meta("no_talk", true)
			s.set_meta("climber", true)
			var x := 6.6 + k * 1.8
			var on := a.lerp(b, (x - a.x) / (b.x - a.x))
			# Zeminin çocuğu: kızakla kaymaz, kendi adımıyla izler (halatın iç yanında, kızağa (−X) bakar)
			add_child(s)
			s.rotation.y = -PI * 0.5 + side * (Soldier.HALAT_DON if Soldier.HALAT else 0.25)
			s.set("_t", randf() * 20.0)                              # her biri kendi soluğunda (aynı fazda sallanıyorlardı)
			_haulers.append({"s": s, "ox": x + 0.25 + randf_range(-0.15, 0.15), "oz": on.z - side * (Soldier.HALAT_YAN + randf_range(-0.02, 0.02) if Soldier.HALAT else 0.32 + randf_range(-0.06, 0.08)),
				"fx": HAUL_FROM, "wait": -1.0, "side": side})
			_teams.append(s)
	Props.interactable(sled, "roller_front", Vector3(1.4, 1.2, 3.0), Vector3(5.3, 0.6, 0))
	for hz: float in [-1.75, 1.75]:
		Props.interactable(sled, "halat", Vector3(2.4, 1.5, 1.1), Vector3(5.5, 0.9, hz))
	_place_sled()
	_yagli_yol()


## Kızağın gövdesi: iki ağır kiriş (burunları yukarı yontulu), enine traversler, namlu yatağı ve takozlar, demir kuşaklar;
## üstünde ordugâhtaki tunç namlunun aynısı, halatla bağlı. (Tek dev kutunun üstünde iki sarı silindirdi.)
func _kizak_govde() -> void:
	var ks: Array = []
	var mese := Color("6a4a2c")
	for s: float in [-1.0, 1.0]:
		ks.append([Vector3(8.2, 0.44, 0.42), Vector3(-0.2, 0.75, s * 0.92), mese])
		ks.append([Vector3(0.95, 0.36, 0.4), Vector3(4.2, 0.84, s * 0.92), mese.darkened(0.06), Vector3(0, 0, 14)])      # burun
		ks.append([Vector3(7.6, 0.2, 0.36), Vector3(-0.2, 0.69, s * 0.46), mese.darkened(0.2)])
	for x: float in [-3.7, -2.2, -0.6, 1.0, 2.5, 3.75]:
		ks.append([Vector3(0.34, 0.26, 2.7), Vector3(x, 1.04, 0), mese.darkened(0.12 + 0.05 * (int(absf(x) * 2.0) % 3)), Vector3(0, randf_range(-1.0, 1.0), 0)])
	var nm := Node3D.new()
	nm.name = "Namlu"
	nm.position = Vector3(0, 1.75, 0)
	nm.rotation.y = -PI * 0.5        # ağzı çekiş yönünde
	sled.add_child(nm)
	Props.cyl(nm, 0.62, 8.2, Vector3.ZERO, Color("8c5e26"), Vector3(90, 0, 0), 16)
	var yc := 0.62
	if EsyaModel.degistir(nm, "esya_bombard_namlu", {"e": [Vector3(-1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 0, 1), "y": "merkez"}) != null:
		var ab := EsyaModel.kutu(nm)
		yc = ab.size.x * 0.5
		nm.position.y = 1.12 - ab.position.y      # en kalın yeri traverslere oturur
	for x: float in [-2.9, 0.2, 3.1]:
		for s: float in [-1.0, 1.0]:      # namluyu iki yandan sıkan takozlar
			ks.append([Vector3(0.5, 0.3, 0.42), Vector3(x, 1.27, s * minf(yc * 0.86, 1.1)), mese.lightened(0.08), Vector3(s * 32.0, 0, 0)])
	Mutfak.kalaslar(sled, ks)
	# bağ halatları: namlunun üstünden iki kirişe
	for x: float in [-3.36, -0.97, 1.74]:      # takozların ve traverslerin arasından
		# Namlu kuyruğa doğru incelir: halat o yerdeki kalınlığa oturur (en kalın yerin çemberinde havada yay gibi duruyordu)
		var rx := _namlu_r(nm, x, yc) + 0.028
		var yol: Array = []
		for i in 21:
			var a := lerpf(-0.45, PI + 0.45, i / 20.0)
			yol.append(Vector3(x, nm.position.y + sin(a) * rx, cos(a) * rx))
		# kirişin dış yüzünden aşağı, altından içeri (uçları ahşabın içinden fırlıyordu)
		for q: Vector2 in [Vector2(1.012, 1.13), Vector2(0.95, 1.172), Vector2(0.75, 1.172), Vector2(0.52, 1.165), Vector2(0.495, 1.09), Vector2(0.495, 0.75)]:
			yol.push_front(Vector3(x, q.x, q.y))
			yol.append(Vector3(x, q.x, -q.y))
		for o: float in [0.0, 0.075]:
			var ip := Stage.rope(sled, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.03, Color("a8895a"))
			Stage.rope_to(ip, yol.map(func(q: Vector3) -> Vector3: return q + Vector3(o, 0, 0)))


## Namlunun kızak x'indeki yarıçapı: ağın o dilimdeki köşelerinden (ince kuşak ve kulp çıkıntıları sayılmasın diye %85'lik)
func _namlu_r(nm: Node3D, x: float, yoksa: float) -> float:
	var rs: Array[float] = []
	for n in nm.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != sled:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		for v: Vector3 in mi.mesh.get_faces():
			var q := t * v
			if absf(q.x - x) < 0.22 and q.y > nm.position.y:
				rs.append(Vector2(q.y - nm.position.y, q.z).length())
	if rs.size() < 8:
		return yoksa
	rs.sort()
	return rs[int((rs.size() - 1) * 0.85)]


## Kızak yolu: kütüklerin üstünde döndüğü, don yağı sürülmüş iki sıra kalas; yağ aralara taşmış (top çamura gömülmesin diye
## yol böyle döşenirdi). Yalnız çekme sahnesinde.
var _yol_n: Node3D
func _yagli_yol() -> void:
	_yol_n = Node3D.new()
	add_child(_yol_n)
	var ks: Array = []
	var x := HAUL_FROM - 7.0
	while x < HAUL_TO + 6.5:
		var L := randf_range(2.6, 3.4)
		for s: float in [-1.0, 1.0]:
			for k in 2:
				var p := Vector3(x + L * 0.5 + randf_range(-0.1, 0.1), 0, HAUL_Z + s * (0.72 + k * 0.4))
				p.y = gy(p.x, p.z) - 0.005
				ks.append([Vector3(L - 0.04, 0.07, 0.36), p, Color("4a3826").lightened(randf() * 0.14), Vector3(0, randf_range(-0.7, 0.7), 0)])
		var tr := Vector3(x, 0, HAUL_Z)
		tr.y = gy(tr.x, tr.z) - 0.05
		ks.append([Vector3(0.24, 0.1, 3.1), tr, Color("5a4430").darkened(randf() * 0.2), Vector3(0, randf_range(-3.0, 3.0), 0)])
		x += L
	Mutfak.kalaslar(_yol_n, ks)


## Makara kütüğü: ekseni kızağın enine (z); kabuğunda koyu bir şerit ve uçlarında demir bilezik (yuvarlandığı görünsün:
## düz silindir dönerken kıpırdamıyor gibiydi)
func _roller(parent: Node3D, pos: Vector3) -> Node3D:
	var r := Node3D.new()
	parent.add_child(r)
	r.position = pos
	# Kabuklu kütük, iki ucunda çakılı çember (on kenarlı düz boru ve iki çıtaydı); budakları dönüşü gösterir
	Props.cyl(r, 0.26, 3.0, Vector3.ZERO, Color("8a6a44"), Vector3(90, 0, 0), 10)
	if EsyaModel.k38_el(r, "kutuk", Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.18, 1.875, 1.18)), Vector3.ZERO)) != null:
		for z: float in [-1.36, 1.36]:
			var cb := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.245
			tm.outer_radius = 0.285
			tm.rings = 24
			tm.ring_segments = 6
			cb.mesh = tm
			cb.material_override = Props.mat(Color("3a3634"))
			cb.position = Vector3(0, 0, z)
			cb.rotation.x = PI * 0.5
			cb.scale = Vector3(1, 1.6, 1)
			r.add_child(cb)
		return r
	Props.box(r, Vector3(0.07, 0.05, 2.9), Vector3(0, 0.25, 0), Color("4a3622"))
	Props.box(r, Vector3(0.07, 0.05, 2.9), Vector3(0, -0.25, 0), Color("4a3622"))
	for z: float in [-1.42, 1.42]:
		Props.cyl(r, 0.275, 0.08, Vector3(0, 0, z), Color("3a3634"), Vector3(90, 0, 0), 10)
	if r.is_inside_tree():
		Props.bake_static(r, r.get_children())
	return r


func _set_nose(v: float) -> void:
	_nose = v
	_place_sled()


func _place_sled() -> void:
	sled.global_position = Vector3(haul_x, gy(haul_x, HAUL_Z), HAUL_Z)
	# Önde kütük yokken burun öne eğilir (ön ucu toprağa değer)
	sled.rotation.z = -_nose
	# Kütükler kızağın altında yuvarlanır
	for r in _rollers:
		if is_instance_valid(r) and r.get_parent() == sled:
			r.rotation = Vector3(0, 0, -haul_x / 0.26)
	_lay_ropes()


## Halatların yeri: kızak halkasından halatçıların elleri hizasında (Soldier.rope bu çizgi: eller ona uzanır) sona;
## oyuncu ucu tutuyorsa sonu oyuncunun iki elinde, oradan yere; tutmuyorsa son halatçının ardında yere iner, ucu kangal.
func _lay_ropes() -> void:
	if _ropes.size() < 2:
		return
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var a := sled.to_global(Vector3(4.45, 0.82, side * 1.05))
		var b := sled.to_global(Vector3(17.8, 0.92, side * 1.75))
		# G38: halat halkadan ilk halatçının eline yükselir, sıra boyunca bel üstünde gerilir (0,9 m'de iki el yetişmiyordu)
		var p1 := a
		if Soldier.HALAT:
			p1 = a.lerp(b, (5.5 - 4.45) / (17.8 - 4.45))
			p1.y = gy(p1.x, p1.z) + Soldier.HALAT_Y
			if Soldier.HALAT_GOVDE:
				# Boş uç son halatçının arkadaki elinden sarkar (iki metre ötede havada bitiyordu)
				var son := -INF
				for d: Dictionary in _haulers:
					if float(d["side"]) == side:
						son = maxf(son, float(d["fx"]) - haul_x + float(d["ox"]))
				if son > 0.0:
					b = a.lerp(b, clampf((son + Soldier.HALAT_SON - 4.45) / (17.8 - 4.45), 0.0, 1.0))
			b.y = gy(b.x, b.z) + Soldier.HALAT_Y
		var coil := sled.to_global(Vector3(19.4, 0, side * 2.4))
		coil.y = gy(coil.x, coil.z)
		_coils[i].global_position = coil
		var pts: Array
		if true:
			var bas: Array = [a] if p1 != a else []
			var uc := p1
			if _on_rope and side == _rope_side:
				# Oyuncu ilk halatçının önünde: halat iki yumruğunun içinden geçer (eller bakışla oynarsa halat da onlarla)
				var q := sled.to_global(Vector3(5.2, 0, side * 1.13))
				_tutma.global_position = Vector3(q.x, gy(q.x, q.z) + 1.3, q.z)
				var on := Vector3(0, 0, -0.17)
				var geri := Vector3(0, 0, 0.15)
				player.hold_both(on if side > 0.0 else geri, geri if side > 0.0 else on, _tutma)
				var el := player._hold_both_points()
				bas.append(player.camera.to_global(el[0 if side > 0.0 else 1]))
				bas.append(player.camera.to_global(el[1 if side > 0.0 else 0]))
				uc = a.lerp(b, (6.35 - 4.45) / (17.8 - 4.45))
				uc.y = b.y
			pts = bas + Stage.sag_points(uc, b, 0.0 if Soldier.HALAT else 0.03, 10)
			var g := sled.to_global(Vector3(18.6, 0, side * 2.0))
			g.y = gy(g.x, g.z) + 0.04
			if Soldier.HALAT:      # son elden yere sarkarak iner (cetvel gibi dik iniyordu)
				if Soldier.HALAT_GOVDE:
					g = b + (b - p1).normalized() * 0.75      # elden sonra kısa bir kavisle iner, kalanı yerde kangala uzanır
					g.y = gy(g.x, g.z) + 0.04
				var bk := b + (b - p1).normalized() * (0.3 if Soldier.HALAT_GOVDE else 0.45)
				for t: float in [0.2, 0.4, 0.6, 0.8]:
					pts.append(b.lerp(bk, t).lerp(bk.lerp(g, t), t))
			pts.append_array([g, coil + Vector3(0, 0.1, 0)])
		Stage.rope_to(_ropes[i], pts)
		for d: Dictionary in _haulers:
			if float(d["side"]) == side:
				(d["s"] as Soldier).rope = [p1, b]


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
	_azap_vur(_son_kazik.get_node("Kazik"), 7, 0.15)
	while is_instance_valid(isi) and not isi.bitti:
		await get_tree().process_frame
		if GameState.autotest and not _hammering and not _yuru_on() and not _bos_delikler().is_empty():      # bot tokmak inerken yeni kazık almaz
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
		while not gec[0] and hud.chain_busy():
			await get_tree().process_frame
	player.frozen = true
	if _yuru_on() and not _kare_mi():
		_yuru_bitir()
		await get_tree().create_timer(60.0).timeout


## 2. Şahi'yi çekmek (11 Nisan)
func _haul_phase() -> void:
	await hud.fade_to(1.0, 0.8)
	await hud.card([[tr("UI_CH28O_HAUL"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	await hud.soz_bitsin()
	phase = "haul"
	_mevzi_bos(false)
	_haul_show(true)
	_davulcu_yeri(true)
	# Azap 11 Nisan'da kızağın arka yanında: öne konmayan kütüğü o taşır
	while _azap_is:
		await get_tree().process_frame
	_azap.set_activity("")
	_azap.rig.is_dinlen = false
	_azap.rig.is_hedef = Vector3.INF
	_azap.remove_meta("no_yield")
	_azap.global_position = Vector3(haul_x - 3.0, gy(haul_x - 3.0, HAUL_Z + 3.2), HAUL_Z + 3.2)
	_azap.face_toward(Vector3(haul_x, 0, HAUL_Z))
	# Oyuncu bölüğün yanında, biraz açıkta: kızağı, halatları ve çeken iki sırayı birlikte görür. Eldeki eşya cebe
	# (yayma P4: çekerken elinde koli bandı vardı); halatın ucuna (son halatçının ardı) yürürse iki eliyle tutar.
	# (Halat ucunda başlatmak denendi: görüş halatçı sırasıyla kapanıyor, çizim yükü %35 artıyordu.)
	var ps := Vector3(haul_x + 7.5, 0, HAUL_Z + 7.0)
	player.global_position = Vector3(ps.x, gy(ps.x, ps.z) + 0.05, ps.z)
	player.face(Vector3(haul_x + 5.5, 1.0 + O.y, HAUL_Z))
	player.stow_hands(true)
	player.show_remote(false)            # 2. tur: eller görünmez (koli bandı gitmişti ama el boş havada açık duruyordu)
	_lay_ropes()
	# "Altmış öküz bunu Edirne'den getirdi": bakış replik boyunca öküzlere (kızak yolunun gerisinde, takımlar çekerek
	# gelir, ötede çiftler dinlenir); Urban o yanda konuşur. Replikten sonra bakış kızağa döner.
	urban.global_position = Vector3(haul_x + 1.0, gy(haul_x + 1.0, HAUL_Z + 6.0), HAUL_Z + 6.0)
	player.face(Vector3(-6.0, 0.9 + O.y, HAUL_Z + 7.5))      # solda öküzler, ortada Urban, sağda kızaktaki top
	await hud.fade_to(0.0, 0.8)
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
	_next_roller = _roller_every
	player.frozen = false
	meter.sound = ""
	meter.show_noise = false
	meter.stroke.connect(_on_stroke)
	meter.enabled = GameState.autotest      # gösterge halat eldeyken görünür
	_update_objective()
	# Boş durulursa: Urban (kütük bekliyorsa kütük diye) bağırır; sonra azap kütüğü öne kendisi koyar, kütük yerindeyse bölük
	# davulsuz asılır ama kızak yerinden oynamaz. Kayma sayısı (28O.2) boş durmaktan değişmez
	var isi := IsDurumu.tak(self, {"ad": "kizak", "say": func() -> int: return floori(haul_x - HAUL_FROM), "bitti": func() -> bool: return haul_x >= HAUL_TO - 0.01,
		"iz": func() -> Array: return [_basis_n, roller_held, _on_rope],
		"yer": func() -> Vector3: return _free_roller.global_position if _kutuk_yerde() else (sled.to_global(Vector3(5.3, 0, 0)) if roller_held or not _on_rope else Vector3.INF),
		"yuklu": func() -> bool: return roller_held,
		"kademeler": [
			[10.0, func() -> void:
				IsDurumu.seslen([urban], player)
				if need_roller and not _azap_tasiyor:
					hud.bark("SPK_URBAN", "D28O_U_ROLLER", 3.0, true)],
			[20.0, func() -> void:
				if _kutuk_yerde():
					_azap_kutuk()
				elif not need_roller:
					_stagger_heave(0.25)
					Audio.sfx("wood_creak", -8.0, 0.7)
					meter.say(tr("UI_HAUL_LATE"), Color("ff9a6a"))]],
		"tekrar": 9.0,
		"erken": func() -> void:
			need_roller = false
			_set_haul(HAUL_TO)})
	var bot := 0.0
	var lose := GameState.autotest and GameState.autotest_variant == "lose"
	if lose:      # oyuncunun yolu: halata asılı, kütük çıkınca da bir kez daha çeker (halatsız açılan çubuk sonu gizliyordu)
		_halata_asil()
	while haul_x < HAUL_TO - 0.01:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		if GameState.autotest:
			# Bot: kütük gerekince ibreyi durdurur (çekmez), kütüğü arkadan alıp öne koyar. "lose": ilk seferde halatı bırakmaz, çeker
			meter.enabled = _on_rope if lose and slips == 0 else not need_roller
			bot -= dt
			if bot <= 0.0 and need_roller and not meter.enabled:
				bot = 0.5
				if not roller_held and _free_roller:
					player.global_position = _free_roller.global_position + Vector3(0, 0.05, 1.2)
					_on_interact("roller_back")
				elif roller_held:
					player.global_position = sled.to_global(Vector3(5.6, 0.05, 2.2))
					_on_interact("roller_front")
		else:
			meter.enabled = _on_rope      # Space yalnız halat eldeyken çeker (kızak, oyuncu uzakta arkası dönükken de ilerliyordu)
			if _on_rope and Input.is_action_just_pressed("jump") and not player.frozen:
				meter.press()
		meter.bekle = need_roller      # kütük öne konana dek yeşil bölge söner
		# Urban halatçı sırasının yanında yürür, davula göre bağırır
		urban.global_position = urban.global_position.move_toward(_urban_spot(), dt * 2.4)      # yürür (dört metre sıçrıyordu)
		_rope_tick(dt)
	if is_instance_valid(isi) and not isi.bitti:
		isi.dur()
	meter.enabled = false
	meter.bekle = false
	meter.stroke.disconnect(_on_stroke)
	_drop()
	_halat_birak()
	player.stow_hands(false)
	player.show_remote(true)
	_lay_ropes()
	hud.set_objective("")
	hud.set_prompt("")
	# "Yerinde": söz, top döşemede ve sura dönükken söylenir (kızak daha 6,5 m geride, namlu yana bakarken söyleniyordu)
	player.frozen = true
	if not GameState.autotest:
		await get_tree().create_timer(0.7, false).timeout
		await hud.fade_to(1.0, 0.6)
	_yerine_kur()
	if not GameState.autotest:
		await hud.fade_to(0.0, 0.8)
	player.frozen = GameState.autotest
	await hud.soz_akisi([["SPK_URBAN", "D28O_U_PLACED" if slips == 0 else "D28O_U_PLACED_SLIP", func():
		for i in _seyirci.size():
			_seyirci[i].get_tree().create_timer(0.3 + 0.25 * i, false).timeout.connect(_seyirci[i].emote.bind("cheer"))]])
	player.frozen = true


## Top kızaktan döşemeye indi, namlusu sura dönük; çekenler çevresinde soluklanır, oyuncu bataryanın arkasından bakar
func _yerine_kur() -> void:
	phase = "yerinde"
	_haul_show(false)
	_azap.visible = false
	if _free_roller:
		_free_roller.visible = false
	walls.gun_present(true)
	gun = walls.build_great_gun()
	walls.gun_screen(true, 0.02)      # siperlik kalkık: namlunun ucunda sur görünür
	# Çeken bölükten altısı: halatı bıraktı, topun başında
	for yer: Vector3 in [Vector3(-2.5, 0, 4.4), Vector3(2.5, 0, 1.2), Vector3(-2.3, 0, -0.6), Vector3(3.0, 0, 3.9), Vector3(-3.6, 0, 6.2), Vector3(2.4, 0, -2.2)]:
		var d: Dictionary = _haulers.pop_back()
		var s: Soldier = d["s"]
		s.rope = []
		s.pose = "stand"
		s.visible = true
		var g := gun.to_global(yer)
		g.y = gy(g.x, g.z)
		s.global_position = g
		s.face_toward(gun.to_global(Vector3(0, 0, yer.z - 0.8)))
		DostTepki.tak(s, player, {"kalkan": false, "izle": false})
		_seyirci.append(s)
	urban.global_position = gun.to_global(Vector3(2.3, 0, 5.6))
	urban.global_position.y = gy(urban.global_position.x, urban.global_position.z)
	player.global_position = gun.to_global(Vector3(4.4, 0.05, 9.4))
	player.face(gun.to_global(Vector3(0.2, 2.2, -4.0)))
	player.show_remote(false)


## Davulcu kızağın sol yanında, halattakinin göz ucunda yürür
func _davulcu_yeri(hemen := false) -> void:
	var p := Vector3(haul_x + 0.6, 0, HAUL_Z + 4.4)
	if not hemen:
		p.x = move_toward(_davulcu.global_position.x, p.x, get_process_delta_time() * 1.5)
	p.y = gy(p.x, p.z)
	_davulcu.global_position = p
	_davulcu.rotation.y = PI * 0.5 + 0.35      # yüzü çekenlere


## Davul: hazırlık ("hey"), yarım saniye sonra asıl vuruş; asıl vuruş yeşilin ortasında. Eskiden yeşilin tam başında vuruyordu:
## davulu duyup basan hep geç kalıyordu. Kütük beklenirken ve halat eldeyken değilse susar. Tokmak deriye aynı anda iner.
func _davul_tick() -> void:
	if _davul == null or not _davulcu.visible:
		return
	_davulcu_yeri()
	var p := meter.phase
	if not meter.enabled or need_roller:
		_davul._t = 1.25
		_davul_evre = p
		return
	var u := fposmod(p - DAVUL_AN, 1.0)
	var hey := fposmod(DAVUL_HEY - DAVUL_AN, 1.0)
	_davul._t = 1.0 + 0.5 * u / hey if u < hey else 1.5 + 0.5 * (u - hey) / (1.0 - hey)
	if _davul_evre < DAVUL_HEY and p >= DAVUL_HEY:
		Audio.sfx("drum_boom", -16.0, 1.6)
	if _davul_evre < DAVUL_AN and p >= DAVUL_AN:
		Audio.sfx("drum_boom", -6.0, randf_range(0.97, 1.03))
	_davul_evre = p


# ---------------------------------------------------------------- halata asılmak

## Kızağın burnunun yanında, ilk halatçının önünde iki elle halata asılır; kızak yürüdükçe onunla geri geri adımlar
func _halata_asil() -> void:
	if _on_rope or roller_held:
		return
	_on_rope = true
	_rope_side = 1.0 if sled.to_local(player.global_position).z >= 0.0 else -1.0
	_rope_yuru = -0.6      # E'ye basarken basılı kalan yürüme tuşu sayılmaz
	player.speed_mult = 0.0
	player.show_remote(true)
	player.stow_hands(true)
	hud.set_prompt("")
	meter.phase = 0.0
	meter._pressed_this = false
	_davul_evre = 0.0
	Audio.sfx("ship_haul", -14.0, 1.1)
	var ileri := player.camera.global_position - player.camera.global_basis.z * 3.0
	var hedef := func(k: float): player.face(ileri.lerp(sled.to_global(Vector3(-0.5, 0.55, _rope_side * 0.75)), k))      # iki yumruk ve halat kadrajda
	create_tween().tween_method(hedef, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	_update_objective()


func _halat_birak() -> void:
	if not _on_rope:
		return
	_on_rope = false
	hud.set_prompt("")
	player.release_both()
	player.stow_hands(false)
	player.show_remote(false)
	player.speed_mult = 1.0
	meter.enabled = GameState.autotest
	_lay_ropes()
	if phase == "haul":
		_update_objective()
		player.odak_yenile()


## Çekilen kızağın içinden, namlunun altından ve ağzının önünden geçilmez: oyuncu yana itilir (topun altına giriyor, çekiş
## bitince yalnız namlunun içini görüyordu). Halatçıların önü açık kalır
func _kizaktan_it(dt: float) -> void:
	if GameState.autotest or not sled.visible or _on_rope:
		return
	var p := sled.to_local(player.global_position)
	if p.x < -4.9 or p.x > 6.3 or absf(p.z) >= KIZAK_YARI:
		return
	var z := move_toward(p.z, KIZAK_YARI if p.z >= 0.0 else -KIZAK_YARI, dt * 7.0)
	var g := sled.to_global(Vector3(p.x, p.y, z))
	player.global_position = Vector3(g.x, player.global_position.y, g.z)


## İbreye basış (RowMeter.stroke): iyi vakitte bölük asılır; erken/geç basışta bölük ritmi kaçırır
func _on_stroke(good: bool) -> void:
	if phase != "haul":
		return
	_basis_n += 1
	if not good and need_roller:      # davul sustu, vakit yok: uyarı yinelenir (çekiş sayılmaz)
		meter.say(tr("UI_HAUL_ROLLER_OUT"), Color("ffb45a"), 2.0)
		return
	if not good:
		meter.say(tr("UI_HAUL_EARLY") if meter.phase < RowMeter.WIN_A else tr("UI_HAUL_LATE"), Color("ff9a6a"))
		_stagger_heave(0.25)
		Audio.sfx("wood_creak", -16.0, 0.7)
		return
	var mid := (RowMeter.WIN_A + RowMeter.WIN_B) * 0.5
	var perfect := absf(meter.phase - mid) < (RowMeter.WIN_B - RowMeter.WIN_A) * 0.2
	_heave(true, perfect)


## Bir "hey-yap": bölük asılır, kızak ilerler (tam vaktinde daha çok). Kütük öne konmadan çekilirse kızak burnunu
## toprağa gömer, geri kayar.
func _heave(good: bool, perfect := false) -> void:
	if not good:
		return
	_stagger_heave(1.0)
	if _on_rope:
		player.shake(0.06)
	Audio.sfx("heave_shout", -4.0, randf_range(0.96, 1.04))
	if need_roller:
		slips += 1
		preload("res://scripts/ui/tutanak.gd").yaz("burun", 1.0)
		var back := maxf(HAUL_FROM, haul_x - 1.0)
		var tw0 := create_tween()
		tw0.tween_method(_set_haul, haul_x, back, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Fx.trauma(0.45)
		Audio.sfx("land_thud", -2.0, 0.7)
		Audio.sfx("wood_creak", -6.0, 0.55)
		Vfx.dust(self, sled.to_global(Vector3(4.6, 0.1, 0)), 1.4)
		meter.say(tr("UI_HAUL_SLIP"), Color("ff5a4a"), 1.6)
		hud.bark("SPK_URBAN", "D28O_U_SLIP", 3.0)
		_halat_birak()      # kızak geri kayarken halat elden kurtulur: sıradaki iş kütük
		return
	var step := STEP * (1.3 if perfect else 1.0)
	var to := minf(haul_x + step, HAUL_TO)
	meter.say((tr("UI_HAUL_PERFECT") if perfect else tr("UI_HAUL_GOOD")) % (to - haul_x), Color("9fe08a") if perfect else Color("fff3d6"))
	Audio.sfx("ship_haul", -8.0, randf_range(0.9, 1.1))
	Fx.trauma(0.12)
	var tw := create_tween()
	tw.tween_method(_set_haul, haul_x, to, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# Kızağın kayakları toz kaldırır
	for z: float in [-1.1, 1.1]:
		Vfx.dust(self, sled.to_global(Vector3(-4.2, 0.1, z)), 0.5)
	# Topuklarını toprağa gömen halatçıların ayağından da
	for i in 3:
		var hs := _teams[randi() % _teams.size()]
		if is_instance_valid(hs):
			Vfx.dust(self, hs.global_position + Vector3(-0.35, 0.05, 0), 0.32)
	if to >= HAUL_FROM + _next_roller and to < HAUL_TO - 0.5:
		_next_roller += _roller_every
		need_roller = true
		meter.say(tr("UI_HAUL_ROLLER_OUT"), Color("ffb45a"), 2.0)      # "+1.0 m" yazarken kütük çıkıyordu: ritmi bozmayan kızağı kaydırıyordu
		tw.tween_callback(_roller_out)
	_update_objective()


func _set_haul(x: float) -> void:
	haul_x = x
	_place_sled()


## Kütükler kızaktan geri kalır: en arkadaki kızağın altından yuvarlanıp çıkar, öbür ikisi bir yer geri kayar; önde
## kütük kalmayınca kızağın burnu öne eğilir. Çıkan kütük yerde bekler (al: E).
func _roller_out() -> void:
	if _rollers.is_empty():
		return
	var r: Node3D = _rollers.pop_front()
	# Halat elde kalır: yürüyen bırakır, kütüğe koşar; dinlemeyip bir daha çeken kızağı kaydırır (28O.2). Halat elden
	# kendiliğinden alınınca bu hatayı oyuncu yapamıyordu
	if _on_rope:
		hud.set_prompt(tr("UI_PROMPT28O_BIRAK"))
	hud.bark("SPK_URBAN", "D28O_U_ROLLER", 3.0, true)      # kütük çıkarken bağırır (çıktıktan sonra söylüyordu)
	var tw := create_tween().set_parallel()
	tw.tween_property(r, "position:x", -5.4, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "rotation:z", r.rotation.z + 9.0, 0.7)
	for i in _rollers.size():
		tw.tween_property(_rollers[i], "position:x", ROLLER_SLOTS[i], 0.7)
	tw.tween_method(_set_nose, _nose, 0.035, 0.7)
	tw.chain().tween_callback(func():
		# Yere düşen kütük: kızaktan ayrılır, dünyada kalır (kızak ilerlese de yerinde)
		var xf := r.global_transform
		sled.remove_child(r)
		add_child(r)
		r.global_transform = xf
		r.position.y = gy(r.position.x, r.position.z) + 0.26
		Props.interactable(r, "roller_back", Vector3(1.0, 1.0, 3.2), Vector3.ZERO)     # kütüğün ekseni yerel z
		_free_roller = r
		Audio.sfx("land_thud", -10.0, 1.3)
		_update_objective())


## Kütük kızağın önüne konur: önden altına yuvarlanır, burun kalkar
func _roller_in(r: Node3D, bas := Transform3D.IDENTITY) -> void:
	r.visible = true
	if r.get_parent():
		r.get_parent().remove_child(r)
	sled.add_child(r)
	for c in r.get_children():
		if c is StaticBody3D:
			c.queue_free()                    # yerde alınma alanı: artık kızağın altında
	r.position = Vector3(5.8, 0.26, 0)
	r.rotation = Vector3.ZERO
	_rollers.append(r)
	if bas != Transform3D.IDENTITY:      # azabın omzundan yere iner, sonra kızağın altına yuvarlanır
		r.global_transform = bas.orthonormalized()
		var ti := r.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		ti.tween_property(r, "position", Vector3(5.8, 0.26, 0), 0.45)
		ti.tween_property(r, "rotation", Vector3.ZERO, 0.45)
		await ti.finished
		if not is_instance_valid(r):
			return
	var tw := create_tween().set_parallel()
	tw.tween_property(r, "position:x", ROLLER_SLOTS[_rollers.size() - 1], 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "rotation:z", 7.0, 0.6)
	tw.tween_method(_set_nose, _nose, 0.0, 0.6)


## 3. İlk atış (12 Nisan): topu doldur, nişan al. Gülle sağlam sura iner; ilk toz bulutu tespit edilir.
func _first_shot() -> void:
	await hud.fade_to(1.0, 0.8)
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
	_setup_gun_crew()
	urban.global_position = gun.position + Vector3(4.8, 0, 4.4)
	horse.visible = true
	horse.global_position = gun.position + Vector3(-6.2, 0, 7.8)
	horse.rotation.y = PI
	_atis_ekibi()
	player.global_position = gun.position + Vector3(3.0, 0.05, 6.0)
	player.face(_hedef() + Vector3(0, 4.0, 0))
	await hud.card([[tr("UI_CH28O_SHOT"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	await hud.fade_to(0.0, 0.8)
	await hud.say("SPK_FATIH", "D28O_F_01")
	# Urban işi sayarken top doldurulmaya başlanır (on sekiz saniye donuktu)
	var soz: Array = [["SPK_URBAN", "D28O_U_SHOT"]]
	# Dallanma v3: Edirne'deki deneme atışının (34o) izi. Gülle kısa düştüyse Urban nişanı bırakmaz (Tolga yalnız doldurur);
	# direğin dibine indiyse nişan Tolga'nın, bant geniş.
	match Siege.outcome(34):
		"34O.2":
			_master = true
			gun_crew.master_aims = true
			soz.append(["SPK_URBAN", "D28O_U_EDIRNE_SHORT", func(): urban.emote("shrug")])
		"34O.1":
			gun_crew.tolerance = 24.0
			soz.append(["SPK_URBAN", "D28O_U_EDIRNE_OK"])
	gun_crew.objective_head = tr("UI_OBJ28O_LOAD_MASTER") if _master else tr("UI_OBJ28O_LOAD")
	if GameState.autotest:
		await hud.soz_akisi(soz)
	else:
		player.frozen = false
		hud.soz_akisi(soz, {"is": true})
	drill.start(0.25, 0.16)
	while drill.active:
		if gun_crew.state == "fly" and gun_crew.objective_head != "":      # gülle uçarken "doldur ve nişan al" kalmasın
			gun_crew.objective_head = ""
			hud.set_objective("")
		await get_tree().process_frame
	hud.set_objective("")
	if not drill.physical:
		walls.fire_flash()
		Audio.sfx("cannon", 2.0, 0.75)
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
	Audio.sfx("explosion_big", -8.0)
	# Barut dumanını rüzgâr çabuk dağıtır: dokuz saniye duruyor, surdaki ilk toz tespit karesinde dumanın ardında kalıyordu
	for c in walls.get_children():
		if c is CPUParticles3D and (c as CPUParticles3D).one_shot and (c as CPUParticles3D).lifetime > 5.0:
			(c as CPUParticles3D).speed_scale = 2.2
	# Topun önündeki siperlik tespit bitene dek açık kalır (kare alınırken inmiş oluyor, sur yerine kapak görünüyordu)
	var siper := walls.far_gun.get_node_or_null("Screen") as Node3D if walls.far_gun else null
	if siper:
		siper.process_mode = Node.PROCESS_MODE_DISABLED      # inen tween bekler
		siper.rotation.x = maxf(siper.rotation.x, deg_to_rad(78.0))
	if hit:
		_scar(at)
	var dz := drill.last_impact.z
	var soz_a := "D28O_U_HIT" if hit else ("D28O_U_MISS" if not drill.physical or dz == INF or (dz > sur.dis_sur_z1() + 1.0 and dz < sur.hendek_z1() + 6.0) else "")
	# "Hendek.": yalnız gülle surun önüne düştüyse. "Gördün mü?" derken bakış yarada kalır, oyuncu serbest: söz sürerken kareyi alır
	# (donuk oyuncunun başı surdan alınıp Urban'a çevriliyordu)
	urban.look_target = player
	if hit:
		for i in _seyirci.size() + _topcular.size():
			var k: Node3D = _seyirci[i] if i < _seyirci.size() else _topcular[i - _seyirci.size()]
			get_tree().create_timer(0.6 + 0.17 * i, false).timeout.connect(func():
				if is_instance_valid(k):
					k.call("emote", ["cheer", "surprise", "cheer", "point"][i % 4]))
	if not GameState.autotest:
		player.face(at + Vector3(0, 1.5, 0))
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
	Vfx.dust(self, at, 2.2)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ28O_PHOTO" if hit else "UI_OBJ28O_PHOTO_MISS"), target.global_position)    # ıska: toz surda değil
	cam = TespitCam.new(player, hud, target, "siege28o")
	hud.add_child(cam)
	cam.max_dist = 140.0
	cam.cone_deg = 10.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	var toz := 1.2
	while not cam.done and t < (3.0 if GameState.autotest else 30.0):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		toz -= get_process_delta_time()
		if toz <= 0.0:      # toz bulutu kare çekilene dek durur (1,6 sn'de sönüyor, tespit edilecek bir şey kalmıyordu)
			toz = 1.3
			Vfx.dust(self, at + Vector3(randf_range(-0.8, 0.8), randf_range(0.0, 0.8), 0.2), 2.0)
	cam.stop()
	hud.set_objective("")      # kare çekildi: Urban'ın sözü sürerken "Tespit" asılı kalmasın
	if not GameState.autotest:
		await hud.soz_bitsin()
	if siper:
		siper.process_mode = Node.PROCESS_MODE_INHERIT
	hud.set_objective("")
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
			["SPK_TOLGA", "D28O_T_END", func(): urban.look_target = player], ["SPK_NIHAT", "D28O_N_END"]], {"is": true})
		var ek := 14.0      # sözler bitti: iş bitene dek kısa bir pay, sonra bölüm kapanır
		while _yag in [1, 2, 3] and ek > 0.0:
			await get_tree().process_frame
			if not get_tree().paused:
				ek -= get_process_delta_time()
		_yag = 5
		hud.set_objective("")
		hud.set_prompt("")
		player.drop_prop()
		player.frozen = true
	if hit:
		GameState.bump_stat("first_shot", 1, true)
	_outcome = "28O.1" if slips == 0 else "28O.2"
	Siege.record(28, _photo, "SIEGE_NOTE_28O_%s%s" % [_outcome.split(".")[1] + ("C" if slips > 1 else ""), "" if hit else "M"])      # ıska: gülle hendekte


## İlk atışın hedefi: dış surun gedik yeri (eski LandWalls.BREACH; yeni sağlam kipte gedik yok: SurSet çerçevesinin x 0'ı,
## dış surun ortası = varsayılan kipin oyun gediğinin yeri, TUR-11 notu)
func _hedef() -> Vector3:
	return LandWalls.BREACH if sur.eski_mi else sur.gedik()


## Sağlam surda ilk gülle yarası: koyu oyuk, çatlaklar
func _scar(at: Vector3) -> void:
	var p := Vector3(at.x, clampf(at.y, 1.5, LandWalls.OUTER_H - 1.0), LandWalls.OUTER_Z1 + 0.02)
	if not sur.eski_mi:
		p = Vector3(at.x, clampf(at.y, sur.teras_y() + 1.5, sur.dis_yol_y() - 1.0), sur.dis_sur_z1() + 0.02)
	# Tek ağ: kenarı kırık, içi koyu huni (normaller içe eğik: oyuk gibi gölgelenir), dışına incelen çatlaklar (iki düz kareydi)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 26
	var hal: Array = [[1.0, Color("9a9282"), 0.35], [0.78, Color("b4ab98"), 0.9], [0.5, Color("5c554a"), 1.1], [0.24, Color("2c2823"), 0.5], [0.0, Color("1e1b18"), 0.0]]
	var rr: Array = []
	for i in N:
		rr.append(1.15 + 0.32 * sin(i * 2.7 + p.x) + randf_range(-0.24, 0.24))
	var kose := func(h: int, i: int) -> Vector3:
		var a := TAU * (i % N) / N
		var r: float = rr[i % N] * float(hal[h][0]) * (1.0 + (0.0 if h == 0 else 0.12 * sin(i * 3.1 + h * 2.0)))
		return Vector3(cos(a) * r, sin(a) * r * 0.86, 0.03 if h > 0 else 0.0)
	for h in hal.size() - 1:
		for i in N:
			for q: Array in [[h, i], [h + 1, i], [h, i + 1], [h, i + 1], [h + 1, i], [h + 1, i + 1]]:
				var a := TAU * (int(q[1]) % N) / N
				var eg: float = hal[q[0]][2]
				st.set_normal(Vector3(-cos(a) * eg, -sin(a) * eg, 1.0).normalized())
				st.set_color((hal[q[0]][1] as Color).darkened(0.12 * float((int(q[1]) * 7) % 3)))
				st.add_vertex(kose.call(q[0], q[1]))
	for k in 7:
		var a := TAU * k / 7.0 + randf_range(-0.3, 0.3)
		var u := Vector3(cos(a), sin(a), 0)
		var c := u * 0.8
		var w := randf_range(0.05, 0.09)
		for j in 4:
			var d := (u + Vector3(-u.y, u.x, 0) * randf_range(-0.7, 0.7)).normalized()
			var c2 := c + d * randf_range(0.3, 0.6)
			var w2 := w * 0.62 if j < 3 else 0.0
			var yn := Vector3(-d.y, d.x, 0)
			for v: Vector3 in [c - yn * w, c + yn * w, c2 + yn * w2, c - yn * w, c2 + yn * w2, c2 - yn * w2]:
				st.set_normal(Vector3.BACK)
				st.set_color(Color("2e2a25"))
				st.add_vertex(v + Vector3(0, 0, 0.022))
			c = c2
			w = w2
	var mi := MeshInstance3D.new()
	mi.name = "GulleYarasi"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = p


## İlk atışta batarya dolu: üç topçu işinin başında, dün topu çekenler geride bakıyor, Sultan'ın ardında iki atlı
## (tarihin ilk büyük atışı bomboş mevzide iki kişilik bir işti)
func _atis_ekibi() -> void:
	for q: Array in [[Vector3(-2.5, 0, 3.9), Vector3(-3.5, 0, 3.0), Color("6a4a3a"), "powder_ladle"], [Vector3(-1.5, 0, 6.6), Vector3(0, 0, 0), Color("4a5a3a"), "handspike"],
			[Vector3(5.9, 0, 1.4), Vector3(4.7, 0, -0.4), Color("7a5232"), ""]]:
		var t := Stage._st_person(self, q[2], "turban", Vector3.ZERO)
		var p := gun.to_global(q[0])
		p.y = gy(p.x, p.z)
		t.global_position = p
		t.face_toward(gun.to_global(q[1]))
		if q[3] != "":
			t.give_tool(q[3], {"activity": "", "aim": Vector3(0.25, 3.0, 0.6), "aim_world": false})
		DostTepki.tak(t, player, {"kalkan": false, "izle": false})
		_topcular.append(t)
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


## Edirne'de gülle kısa düştüyse nişan Urban'ın: topa yürür, oyuncunun namlu ağzından çekilmesini bekler, sonra ateşler
## (namlu kendi kendine dönüyor, top kimse dokunmadan, oyuncu ağzının dibindeyken patlıyordu)
func _usta_atisi() -> void:
	gun_crew.objective_head = tr("UI_OBJ28O_CEKIL")
	hud.set_objective(tr("UI_OBJ28O_CEKIL"), gun.to_global(Vector3(4.8, 1.0, 7.0)))
	var yer := gun.to_global(Vector3(2.4, 0, 4.4))
	yer.y = gy(yer.x, yer.z)
	Stage.walk_on_ground(urban, yer, _gyf, 2.4, gun.to_global(Vector3(0, 1.2, 0)))
	var t := 0.0
	var ses := 4.0
	while t < 12.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		ses -= dt
		var uzak := gun.to_local(player.global_position).z > 4.0
		if uzak and Vector2(urban.global_position.x - yer.x, urban.global_position.z - yer.z).length() < 0.4:
			break
		if not uzak and ses <= 0.0:
			ses = 4.5
			IsDurumu.seslen([urban], player)
			urban.emote("wave")
	if gun.to_local(player.global_position).z <= 4.0:
		await Stage.walk_player(player, gun.to_global(Vector3(4.8, 0, 7.0)), 0.4, _hedef(), 4.0)
	gun_crew.objective_head = ""
	hud.set_objective("")
	urban.look_target = null
	urban.face_toward(gun.to_global(Vector3(0, 0, 1.0)))
	urban.emote("point")
	if not GameState.autotest:      # atış kadrajda: oyuncu geri çekilirken ordugâha bakıyordu
		Stage.oyuncu_don(player, gun.to_global(Vector3(1.0, 1.4, 1.5)), 0.7)


func _setup_gun_crew() -> void:
	gun_crew = CannonCrew.new()
	add_child(gun_crew)
	gun_crew.player = player
	gun_crew.hud = hud
	gun_crew.pivot = gun.get_node("Pivot")
	gun_crew.muzzle = gun.get_node("Pivot/Muzzle")
	gun_crew.recoil_node = gun
	gun_crew.aim_spot = gun.to_global(Vector3(0, 0, 8.5))
	gun_crew.aim_back = 13.5
	gun_crew.aim_side = 2.6          # namlunun yanında: dev namlu sura bakışı kapatmasın (20o)
	gun_crew.supplies = {"powder": gun.to_global(Vector3(-2.7, 0, 2.2)), "ball": gun.to_global(Vector3(3.8, 0, -0.5)),
		"wad": gun.to_global(Vector3(-2.8, 0, 5.6)), "rammer": gun.to_global(Vector3(2.8, 0, 5.6))}
	gun_crew.spawn = ["wad"]
	gun_crew.target = func() -> Vector3: return _hedef() + Vector3(0, 4.0, 0)
	gun_crew.hit_radius = 5.0
	gun_crew.tolerance = 16.0
	gun_crew.ground_y = 0.0 if sur.eski_mi else sur.ova_y()      # yeni ova 3,6 m aşağıda (32o'da gülle namluda "yere düşüyordu")
	gun_crew.ok_acc = 0.5            # bölümün isabet eşiği: "İsabet!" denirken ekran "Kısa kaldı" yazmaz
	gun_crew.zemin = sur.dis_zemin_y  # kara: düşen gülle toprak savurur, hendeğin dibine kadar iner
	gun_crew.load_radius = 3.2
	gun_crew.design_elev = 5.0
	gun_crew.pitch_min = -2.0
	gun_crew.pitch_max = 14.0
	gun_crew.yaw_limit = 6.0
	# Nişana geçerken siperlik halatlarla kalkar: oyuncu hedefini (suru) görür. Eskiden yalnız ateşten hemen önce
	# kalkıyordu; nişan alırken önü kapalıydı.
	gun_crew.on_aim = func():
		walls.gun_screen(true, 0.7 if not GameState.autotest else 0.02)
		# Topçular nişancının önünden çekilir (biri namlunun arkasını, biri surdaki hedefi kapatıyordu)
		for i in 2:
			if i < _topcular.size() and not GameState.autotest:
				Stage.walk_on_ground(_topcular[i], gun.to_global([Vector3(-6.6, 0, 5.2), Vector3(2.9, 0, 7.4)][i]), _gyf, 2.6, gun.to_global(Vector3(0, 0, -4)))
	gun_crew.before_fire = func():
		if gun_crew.master_aims:      # nişanı Urban alıyorsa siperlik daha kapalı
			await get_tree().create_timer(walls.gun_screen(true, 0.7 if not GameState.autotest else 0.02), false).timeout
		# Fitil yanınca topçular geriye kaçar
		for i in _topcular.size():
			var k := _topcular[i]
			k.drop_tools()
			Stage.walk_on_ground(k, gun.to_global([Vector3(-7.0, 0, 6.8), Vector3(3.6, 0, 9.0), Vector3(5.6, 0, 7.2)][i]), _gyf, 3.0, gun.to_global(Vector3(0, 0, -4)))
	# Parlama ve duman topun sesiyle aynı anda (fitil yanmadan önce parlıyordu)
	gun_crew.on_blast = func():
		walls.fire_flash()
		DostTepki.tehdit(get_tree(), gun_crew.muzzle.global_position, "top")      # yanındakiler gürültüyle çöker
	gun_crew.after_fire = func():
		pass     # siperlik fire_flash'ten sonra kendiliğinden iner
	gun_crew.gulle_r = 0.27        # yığındaki, eldeki, uçan gülle aynı taş (68, 26, 40 cm idi)
	for c in gun.get_children():
		if c is Node3D and (c as Node3D).position.x > 4.2 and (c as Node3D).position.x < 5.4 and not c is StaticBody3D and absf((c as Node3D).position.y - 0.28) < 0.05:
			(c as Node3D).scale = Vector3.ONE * 0.27 / 0.34
			(c as Node3D).position.y -= 0.06
	gun_crew.tas_hedef = true
	gun_crew.usta_bekle = _usta_atisi
	gun_crew.ball_cam = true       # ilk gülle: kamera gülleyi sura kadar izler
	gun_crew.setup()
	drill.bind(gun_crew)


# ================================================================ etkileşim

func _update_objective() -> void:
	match phase:
		"stakes":
			var look := _kazik_yeri()
			var metin := tr("UI_OBJ28O_STAKES") % [stakes, STAKES]
			if _bos_delikler().any(func(h: Node3D) -> bool: return h.has_meta("dusuk")):
				metin = tr("UI_OBJ28O_DIK") % [stakes, STAKES]
			hud.set_objective(metin, look + Vector3(0, 1.0, 0) if look != Vector3.INF else null)
		"haul":
			if need_roller and roller_held:
				hud.set_objective(tr("UI_OBJ28O_ROLLER_PUT"), sled.to_global(Vector3(5.3, 0.8, 0)))
			elif _azap_tasiyor:
				hud.set_objective(tr("UI_OBJ28O_AZAP"), sled.to_global(Vector3(5.3, 0.8, 0)))
			elif need_roller:
				var at: Variant = _free_roller.global_position + Vector3(0, 0.6, 0) if _free_roller else sled.to_global(Vector3(-5.4, 0.8, 0))
				hud.set_objective(tr("UI_OBJ28O_ROLLER"), at)
			elif not _on_rope and not GameState.autotest:
				hud.set_objective(tr("UI_OBJ28O_ROPE"), sled.to_global(Vector3(5.5, 1.2, 1.5 if sled.to_local(player.global_position).z >= 0.0 else -1.5)))
			else:      # halat eldeyken gidilecek yer yok: işaret kızağın arkasını gösterip oyuncuyu halattan ayırıyordu
				hud.set_objective(tr("UI_OBJ28O_HAUL") % maxi(0, ceili(HAUL_TO - haul_x)), sled.global_position + Vector3(0, 2.0, 0) if GameState.autotest else null)


func _on_focus(id: String) -> void:
	_focus = id
	var k := ""
	match phase:
		"stakes":
			if id == "stakes" and carrying == "" and not _bos_delikler().is_empty():
				k = "UI_PROMPT28O_TAKE"
			elif id.begins_with("hole_") and _bos_delikler().has(_holes[int(id.trim_prefix("hole_"))]):
				if _holes[int(id.trim_prefix("hole_"))].has_meta("dusuk"):
					k = "UI_PROMPT28O_DIK"
				elif carrying == "stake":
					k = "UI_PROMPT28O_PLANT"
		"haul":
			if id == "roller_back" and _kutuk_yerde():
				k = "UI_PROMPT28O_ROLLER_TAKE"
			elif id in ["roller_front", "halat"] and roller_held:
				k = "UI_PROMPT28O_ROLLER_PUT"
			elif id in ["roller_front", "halat"] and not _on_rope and not need_roller and not GameState.autotest:
				k = "UI_PROMPT28O_ROPE"      # kütük öne konmadan halat işe yaramaz: istem oyuncuyu kütükten ayırıyordu
		"shot":
			if id == "yag_kup" and _yag == 1:
				k = "UI_PROMPT28O_YAG_AL"
			elif id == "yag_namlu" and _yag == 2:
				k = "UI_PROMPT28O_YAG_DOK"
	hud.set_prompt(tr(k) if k != "" else "")


func _on_interact(id: String) -> void:
	match phase:
		"shot":
			if id == "yag_kup" and _yag == 1:
				_yag_al()
			elif id == "yag_namlu" and _yag == 2:
				_yag_dok()
		"stakes":
			if id == "stakes" and carrying == "" and not _bos_delikler().is_empty():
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
		"haul":
			if id == "roller_back" and _kutuk_yerde():
				roller_held = true
				_kutuk_al()
				_pick("roller")
				_update_objective()
			elif id in ["roller_front", "halat"] and not roller_held and not need_roller and not GameState.autotest:
				_halata_asil()
			elif id in ["roller_front", "halat"] and roller_held:
				roller_held = false
				var bas := Transform3D.IDENTITY
				if is_instance_valid(_carry) and _carry.has_meta("eksen") and not GameState.autotest:      # elden iner, sonra kızağın altına yuvarlanır
					var z: Vector3 = (_carry.global_basis * (_carry.get_meta("eksen") as Vector3)).normalized()
					var x := Vector3.UP.cross(z).normalized()
					bas = Transform3D(Basis(x, z.cross(x), z), _carry.global_position)
				_drop()
				_kutuk_koy(bas)
				if not _kutuk_saka:      # aynı şaka her kütükte yineleniyordu
					_kutuk_saka = true
					hud.bark("SPK_TOLGA", "D28O_T_ROLLER", 2.0)


## "Daha fazlası tuncu çatlatır, tunç sabır ister": her atıştan sonra namluya zeytinyağı dökülür (küp topun yanında duruyordu,
## işi yoktu). Bölüm sonu sözleri sürerken oyuncu yağı alıp döker. 1 küpten al, 2 namluya dök, 3 dökülüyor, 4 bitti
var _kutuk_saka := false
var _yag := 0


func _yag_basla() -> void:
	if _yag != 0 or gun == null:
		return
	_yag = 1
	Props.interactable(gun, "yag_kup", Vector3(1.2, 1.5, 1.2), Vector3(-3.4, 0.75, -2.0))
	Props.interactable(gun, "yag_namlu", Vector3(2.7, 2.6, 5.6), Vector3(0, 1.3, 0.2))
	hud.set_objective(tr("UI_OBJ28O_YAG_AL"), gun.to_global(Vector3(-3.4, 0.9, -2.0)))
	player.odak_yenile()


func _yag_al() -> void:
	_yag = 2
	Audio.sfx("bronze_pour", -20.0, 1.5)
	var testi := Node3D.new()
	Mutfak.esya(testi, "esya/el/esya_testi", Vector3(0, -0.16, 0), Vector3(0.2, 0.32, 0.2), 200.0)
	Props.strip_outlines(testi)
	player.hold_model(testi)
	testi.position = Vector3(0.05, -0.29, -0.5)
	testi.rotation = Vector3(0, 0, -0.08)
	player.hold_both(Vector3(-0.1, -0.03, 0.02), Vector3(0.1, 0.0, 0.02), testi)      # iki avuç testinin karnında (elin yanında havadaydı)
	hud.set_objective(tr("UI_OBJ28O_YAG_DOK"), gun.to_global(Vector3(0, 1.7, 0.2)))
	player.odak_yenile()
	set_meta("testi", testi)


func _yag_dok() -> void:
	_yag = 3
	hud.set_prompt("")
	hud.set_objective("")
	var testi: Node3D = get_meta("testi")
	var yerel := gun.to_local(player.global_position)
	var z := clampf(yerel.z, -2.0, 2.4)
	var yan := -1.0 if yerel.x < 0.0 else 1.0
	player.frozen = true
	player.face(gun.to_global(Vector3(0, 1.75, z)))
	if is_instance_valid(testi):
		create_tween().tween_property(testi, "rotation", Vector3(-1.25, 0, 0.15), 0.45).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.45, false).timeout
	# Yağ testinin ağzından namlunun sırtına akar; değdiği yer cızırdayıp tüter
	var bas: Vector3 = testi.to_global(Vector3(0, 0.155, -0.035)) if is_instance_valid(testi) else player.camera.to_global(Vector3(0.05, -0.25, -0.7))
	var son := gun.to_global(Vector3(yan * 0.45, 1.9, z))
	var q := PhysicsRayQueryParameters3D.create(bas, bas.lerp(son, 1.4) + Vector3(0, -0.5, 0), 1)
	var v := get_world_3d().direct_space_state.intersect_ray(q)
	if not v.is_empty():
		son = v["position"]
	var ak := Node3D.new()
	add_child(ak)
	Stage.rope(ak, bas, son, 0.02, 0.012, Color("c9a02c"))
	Audio.sfx("bronze_pour", -16.0, 1.6)
	Audio.sfx("fuse_burn", -8.0, 0.8)
	Vfx.steam(self, son, true, 2.2)
	await get_tree().create_timer(1.7, false).timeout
	ak.queue_free()
	if is_instance_valid(testi):
		create_tween().tween_property(testi, "rotation", Vector3(0, 0, -0.08), 0.3)
	urban.emote("nod")
	await get_tree().create_timer(0.35, false).timeout
	if _yag != 3:
		return
	player.release_both()
	player.drop_prop()
	player.frozen = false
	_yag = 4


## Tokmak elde (kameranın sağ altında), üç kez kalkıp iner; her vuruşta kazık bir parça gömülür, toz ve tok ses.
var _hammering := false


func _hammer_in(st: Node3D, depth: float) -> void:
	var was := player.frozen
	player.frozen = true
	_hammering = true
	# Kazık tokmağı (3. tur): önce kazığın başına yürünür (1 m), bakış kazığın tepesine. Tokmak gerçek ölçüde (sap
	# ~90 cm, baş 18x12 cm), sağ yumruk sapın ucunda, sol yumruk 28 cm yukarıda. Her vuruşta tokmağın başı kazığın
	# tepesine iner (eksen sağ yumruktan tepeye kurulur), kazık görünür biçimde gömülür, değme anında toz ve yonga.
	# Eskiden vuruş havayaydı: kazık metrelerce ötedeydi, baş hiçbir şeye değmiyordu.
	var top := st.to_global(Vector3(0, 0.9, 0))
	var base := Vector3(top.x, gy(top.x, top.z) + 0.55, top.z)
	await Stage.walk_player(player, Vector3(top.x, player.global_position.y, top.z), 0.8, base, 1.2)
	# 4. tur: bakış ani değil, 0,3 sn'de kazığın dibine doğru iner (eğim ~50°: sur ve sepet yığını kadrajın dışında
	# kalır; eskiden ani dönüşle bakış sura gidiyor, üçgen +%42'ydi)
	var cam_f := -player.camera.global_transform.basis.z
	var from := player.camera.global_position + cam_f * 2.0
	if Stage.fast():
		player.face(base)
	else:
		var lt := create_tween()
		lt.tween_method(func(k: float): player.face(from.lerp(base, k)), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_SINE)
		await lt.finished
	var hm := Node3D.new()
	hm.set_meta("transient", true)
	player.camera.add_child(hm)
	var handle := Props.cyl(hm, 0.016, 1.0, Vector3(0, 0.5, 0), Color("6a4a2c"), Vector3.ZERO, 6)
	var head := Node3D.new()
	hm.add_child(head)
	Props.cyl(head, 0.06, 0.18, Vector3.ZERO, Color("8a6a44"), Vector3(0, 0, 90), 9)
	for sx: float in [-0.08, 0.08]:
		Props.cyl(head, 0.062, 0.02, Vector3(sx, 0, 0), Color("3a3634"), Vector3(0, 0, 90), 9)
	Props.strip_outlines(hm)
	# G38: gerçek balyoz; sap ve baş ayrı düğüm kalır (_maul_pose sapı uzatır, başı kaydırır)
	if EsyaModel.k38_el(head, "balyoz_bas") != null:
		var sap := Node3D.new()
		hm.add_child(sap)
		if EsyaModel.k38_el(sap, "balyoz_sap") != null:
			handle.queue_free()
			hm.set_meta("handle", sap)
	if not hm.has_meta("handle"):
		hm.set_meta("handle", handle)
	hm.set_meta("head", head)
	player.stow_hands(true)
	_maul_pose(hm, 0.0, st)
	var f := Stage.fast()
	# Vuran oyuncudur (tokmak üç kez kendiliğinden iniyordu): tokmak kalkar, E ile iner. Tepeden inen vuruş kazığı düz gömer;
	# kalkarken inen yarım vuruş az gömer ve kazığı yana yatırır, sonraki iyi vuruş doğrultur. Üç iyi vuruş yeter
	var inen := 0.0
	var egik := 0.0
	var yan := 1.0 if randf() < 0.5 else -1.0
	var k := 0
	if not f:
		hud.konusurken_is = true      # E tokmağındır: söz sürerken basış vuruşu yutup cümleyi geçiyordu
		hud.set_prompt(tr("UI_PROMPT28O_VUR"))
	while inen < 0.99 and k < 12 and is_instance_valid(st):
		var v := 0.0
		var durus := 0.0
		while not f and durus < 2.6:
			await get_tree().process_frame
			if get_tree().paused:
				continue
			var dt := get_process_delta_time()
			v = minf(1.0, v + dt / 0.42)
			if v >= 1.0:
				durus += dt
			_maul_pose(hm, sin(v * PI * 0.5) - (0.03 + 0.03 * sin(durus * 5.0) if v >= 1.0 else 0.0), st)
			if v > 0.22 and Input.is_action_just_pressed("interact"):
				break
		var iyi := f or v >= 0.85
		var v0 := 1.0 if f else sin(v * PI * 0.5)
		var tw := hm.create_tween()
		tw.tween_method(func(q: float): _maul_pose(hm, q, st), v0, 0.0, 0.03 if f else 0.05 + 0.09 * v0).set_ease(Tween.EASE_IN)
		await tw.finished
		_maul_pose(hm, 0.0, st)
		if is_instance_valid(st):
			inen += 1.0 / 3.0 if iyi else 1.0 / 6.0
			st.position.y -= depth * (1.0 / 3.0 if iyi else 1.0 / 6.0)
			egik = egik * 0.3 if iyi else clampf(egik + yan * randf_range(5.0, 8.0), -14.0, 14.0)
			st.create_tween().tween_property(st, "rotation_degrees:z", egik, 0.08)
			var tp := st.to_global(Vector3(0, 0.9, 0))
			Vfx.dust(self, tp + Vector3(0, 0.05, 0), 0.04)            # değme: tepeden küçük yonga tozu (büyüğü tokmağı örtüyordu)
			Vfx.dust(self, Vector3(tp.x, gy(tp.x, tp.z), tp.z), 0.07)  # dipte kabaran toprak
		Audio.sfx("pick_tap", -4.0 if iyi else -11.0, 0.75 + mini(k, 3) * 0.08 if iyi else 1.35)
		player.shake(0.04)
		k += 1
		# Değme anında kısa duraklama (tokmak kazığın başında görünür)
		if not f:
			for n in 4:
				_maul_pose(hm, 0.0, st)
				await get_tree().process_frame
	hud.set_prompt("")
	if not f:
		hud.konusurken_is = false
	player.release_both()
	player.stow_hands(false)
	hm.queue_free()
	player.frozen = was
	_hammering = false
	player.odak_yenile()


## Tokmağın duruşu: v = 0 vuruş (baş kazığın tepesinde), v = 1 kalkık (baş omzun üstünde, geride). Sağ yumruk
## kameranın yerelinde iner kalkar; tokmak ekseni sağ yumruktan kazığın tepesine (vuruşta) ya da yukarı-geriye
## (kalkıkta) kurulur, sol yumruk sapın 28 cm yukarısına konur; sap boyu başı tam tepeye getirecek kadar.
func _maul_pose(hm: Node3D, v: float, st: Node3D) -> void:
	if not is_instance_valid(hm) or not is_instance_valid(st):
		return
	var cam := player.camera
	var rc := Vector3(0.1, -0.24, -0.38).lerp(Vector3(0.1, -0.02, -0.34), v)
	var rw := player.rig.socket.global_position + cam.global_transform.basis.y * 0.035 if player.rig else cam.to_global(rc)
	var el: bool = (hm.get_meta("head") as Node3D).has_node("GModel")      # G38: sap iki yumruğun içinden geçer
	if el:
		rw = player.hand.global_transform * Player.YUMRUK if player._hand_shown else cam.to_global(rc + Player.YUMRUK)
	var top := st.to_global(Vector3(0, 0.96, 0))
	var strike := top - rw
	var d := clampf(strike.length(), 0.5, 1.4)
	var raised := (cam.global_transform.basis * Vector3(0.05, 0.8, 0.55)).normalized()
	var ax := strike.normalized().slerp(raised, clampf(v, 0.0, 1.0)).normalized()
	var lw := rw + ax * 0.28
	if el:
		var ek := cam.global_transform.basis.inverse() * ax
		player.iki_tut(cam.to_local(lw), ek, rc + Player.YUMRUK, ek)
	else:
		player.hold_both(cam.to_local(lw), rc)
	var x := ax.cross(Vector3.UP if absf(ax.y) < 0.95 else Vector3.FORWARD).normalized()
	hm.global_transform = Transform3D(Basis(x, ax, x.cross(ax)), rw)
	var handle: Node3D = hm.get_meta("handle")
	var head: Node3D = hm.get_meta("head")
	var dl := lerpf(d, 0.85, v)
	handle.scale = Vector3(1, dl + 0.1, 1)
	handle.position = Vector3(0, (dl - 0.1) * 0.5, 0)
	head.position = Vector3(0, dl, 0)


var _stake_sway := Vector3.ZERO
var _stake_yaw := INF


## Kazık taşıma (3. tur): sağ omuzda, iki el önde; Carry.attach'in ağırlık hissinin eşdeğeri (Carry sol eli free_hold
## ile yönettiği için iki elli tutuşla çakışıyordu): dönüşte yük geride kalıp yana yatar, adımda iner kalkar; eller
## bu salınımla birlikte gider, kazık her karede iki yumruğun içinden geçer.
func _stake_hold(delta: float) -> void:
	var yaw := player.camera.global_rotation.y
	if _stake_yaw == INF:
		_stake_yaw = yaw
	var dyaw := wrapf(yaw - _stake_yaw, -PI, PI)
	_stake_yaw = yaw
	var hv := Vector2(player.velocity.x, player.velocity.z).length()
	var bob := sin(_t * 9.0) * 0.012 * clampf(hv / 3.0, 0.0, 1.0)
	var want := Vector3(clampf(-dyaw / maxf(delta, 0.001) * 0.02, -0.06, 0.06), bob - 0.01 * clampf(hv / 3.0, 0.0, 1.0), 0)
	_stake_sway = _stake_sway.lerp(want, clampf(delta * 6.0, 0.0, 1.0)) if delta > 0.0 else want
	var sol := Vector3(0.3, -0.14, -0.74) + _stake_sway * 0.7
	var sag := Vector3(0.34, -0.22, -0.54) + _stake_sway
	if is_instance_valid(_carry) and _carry.has_node("GModel"):
		# G38: kazık iki yumruğun içinden geçer, yumruklar ona göre döner
		var ek := (sol - sag).normalized()
		player.iki_tut(sol + Vector3(0, 0, -0.06), ek, sag + Vector3(0, 0, -0.06), ek)
	else:
		player.hold_both(sol, sag)
	_fit_fists(_carry)


## Düğümün +Y eksenini sağ yumruktan sol yumruğa çevirir, kökü sağ yumruğa koyar (sap, kazık iki elin içinden geçer)
func _fit_fists(n: Node3D) -> void:
	if not is_instance_valid(n) or player.rig == null or player.free_rig == null:
		return
	var up := player.camera.global_transform.basis.y * 0.035      # avucun ortası (yuva avuç tabanında)
	var r: Vector3 = player.rig.socket.global_position + up
	var l: Vector3 = player.free_rig.socket.global_position + up
	if n.has_node("GModel"):
		r = player.hand.global_transform * Player.YUMRUK
		l = player.free_hand.global_transform * Player.YUMRUK
	var y := (l - r)
	if y.length() < 0.01:
		return
	y = y.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.FORWARD).normalized()
	n.global_transform = Transform3D(Basis(x, y, x.cross(y)), r)


func _pick(what: String) -> void:
	_halat_birak()
	carrying = what
	_carry = Node3D.new()
	_carry.position = Vector3(-0.3, -0.55, -1.0)
	player.camera.add_child(_carry)
	if what == "stake":
		# Kazık iki elde, göğsün önünde çapraz (yayma P4: sol elde kazık, sağ elde koli bandı duruyordu)
		# 2. tur: kazık (1,8 m, çap 10 cm) sağ omuzda, iki el önde tutar; arka ucu omzun ardında, ön ucu sağ kenarda
		# hafif yukarı (ekranı boydan boya kesmez)
		Props.cyl(_carry, 0.04, 1.5, Vector3(0, 0.6, 0), Color("8a6a44"), Vector3.ZERO, 6, 0.025)
		# G38: yontma kazık, sivri ucu önde (modelde uç aşağıda; boyu 0,73 m: çit kazığı boyuna uzar)
		EsyaModel.k38_el(_carry, "kazik", Transform3D(Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(1.75, 2.05, 1.75)), Vector3(0, 0.5, 0)))
		player.stow_hands(true)
		_stake_sway = Vector3.ZERO
		_stake_yaw = INF
		_stake_hold(0.0)
		_fit_fists(_carry)
		player.speed_mult = 0.85
	else:
		# Üç metrelik kızak kütüğü (yerdekiyle aynı boy; elde 1,6 m'ye iniyordu): ucu iki elde, arkası yerde sürünür
		var on := Vector3(0.1, -0.5, -0.92)
		var arka := Vector3(0.3, -1.5, 1.9)
		var ek := (on - arka).normalized()
		var kx := ek.cross(Vector3.UP).normalized()
		var kb := Basis(kx, ek, kx.cross(ek))
		_carry.position = (on + arka) * 0.5
		if EsyaModel.k38_el(_carry, "kutuk", Transform3D(kb * Basis.from_scale(Vector3(1.18, 1.875, 1.18)), Vector3.ZERO)) == null:
			Mutfak.direkler(_carry, [[ek * 1.5, ek * -1.5, 0.24]], Color("8a6a44"), 287)
		_carry.set_meta("eksen", ek)
		player.free_hold = Vector3(-0.16, -0.36, -0.72)      # sol el kütüğün üst yanından sarar
		player.speed_mult = 0.65
	Props.strip_outlines(_carry)
	if what != "stake":
		Carry.attach(player, _carry, {"weight": 0.95})
	Audio.sfx("land_pot", -10.0, 0.7)
	hud.set_prompt("")
	_update_objective()


func _drop() -> void:
	if carrying == "stake":
		player.release_both()
		player.stow_hands(false)
	carrying = ""
	player.free_hold = Vector3.INF
	player.speed_mult = 1.0
	if is_instance_valid(_carry):
		_carry.queue_free()
	_carry = null


func _process(delta: float) -> void:
	_t += delta
	_tick_haulers(delta)
	_tick_oxen(delta)
	if carrying == "stake" and is_instance_valid(_carry):
		_stake_hold(delta)
	elif carrying == "roller" and is_instance_valid(_carry) and player.velocity.length() > 0.8:      # sürünen ucu toz kaldırır
		_surt -= delta
		if _surt <= 0.0:
			_surt = 0.45
			var u := player.global_position + player.global_basis.z * 1.7
			u.y = gy(u.x, u.z) + 0.05
			Vfx.dust(self, u, 0.3)
			Audio.sfx("wood_creak", -20.0, 0.8)
	# 6 Nisan: surdaki Bizans topları arada bir atar; gülle siperin önüne ya da ardına düşer
	if phase == "haul":
		_kizaktan_it(delta)
		_davul_tick()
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
				Audio.sfx("whoosh_fly", -14.0, 0.8)
				DostTepki.tehdit(get_tree(), at, "top", 1.2)
				GulleIzi.ucur(self, Vector3(at.x * 0.4 + randf_range(-9.0, 9.0), sur.dis_yol_y() + 1.1, sur.dis_sur_z1() + 0.3), at, 1.2, 0.16,
					_gyf, player.global_position, func(): Fx.trauma(0.2))


# ================================================================ halatçılar, halat, öküzler, zemin (yayma P4)

func _haul_show(on: bool) -> void:
	_herd_show(on)
	sled.visible = on
	_yol_n.visible = on
	if _haul_ek:
		_haul_ek.visible = on
	if _davulcu:
		_davulcu.visible = on
	for t in _teams:
		t.visible = on
	for r in _ropes:
		r.visible = on
	for c in _coils:
		c.visible = on


## Oyuncunun halattaki yeri: kızağın burnunun yanında, ilk halatçının önünde, halatın dış yanında
func _rope_spot() -> Vector3:
	return sled.to_global(Vector3(5.75, 0, _rope_side * 1.42))


## Urban halatçı sırasının yanında (dışında) yürür: oyuncuya 7 m, sıraya bakar
func _urban_spot() -> Vector3:
	var x := haul_x + 10.5
	return Vector3(x, gy(x, HAUL_Z + 3.6), HAUL_Z + 3.6)


var _rope_hx := INF


## Halat eldeyken oyuncu kızakla birlikte geri adımlar; yürümek isterse (tuş çeyrek saniye basılı) halatı bırakır
func _rope_tick(dt: float) -> void:
	if _on_rope:
		if carrying != "" or player.is_down:
			_halat_birak()
		else:
			var y := _rope_spot()
			var p := player.global_position
			var h := Vector3(y.x, p.y, y.z)
			player.global_position = p.move_toward(h, dt * maxf(2.5, p.distance_to(h) * 7.0))
			var tus := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
			if absf(tus.x) > 0.3 or tus.y < -0.3:      # geri tuşu halatı bıraktırmaz: asılan geri geri yürür
				_rope_yuru += dt
			else:
				_rope_yuru = maxf(0.0, minf(_rope_yuru, 0.0))
			if _rope_yuru > 0.25:
				_halat_birak()
	_rope_hx = haul_x
	_lay_ropes()


func _stagger_heave(amp: float) -> void:
	for s in _teams:
		var dl := randf_range(0.0, 0.24)
		var am := amp * randf_range(0.78, 1.0)
		if dl < 0.03:
			s.heave = maxf(s.heave, am)
		else:
			get_tree().create_timer(dl, false).timeout.connect(func():
				if is_instance_valid(s):
					s.heave = maxf(s.heave, am))


## Halatçılar kızağı kendi adımlarıyla izler: kızak ilerleyince her biri kendi gecikmesiyle (0-0,3 sn) geri adım atar
## (adımda bacaklar "heave" ile oynar), tabanı her karede zemine basar. Eskiden kızağın çocuğuydular: kızakla birlikte
## ayakları yerde kayıyordu.
func _tick_haulers(delta: float) -> void:
	for d: Dictionary in _haulers:
		var s: Soldier = d["s"]
		if not is_instance_valid(s) or not s.visible:
			continue
		var fx: float = d["fx"]
		if absf(haul_x - fx) > 0.004:
			if not d.get("moving", false):
				if float(d["wait"]) < 0.0:
					d["wait"] = randf_range(0.02, 0.3)
				d["wait"] = float(d["wait"]) - delta
				if float(d["wait"]) <= 0.0:
					d["moving"] = true
					s.heave = maxf(s.heave, 0.85)       # adım: bacaklar oynar
			if d.get("moving", false):
				fx = move_toward(fx, haul_x, delta * 2.6)
				d["fx"] = fx
		else:
			d["moving"] = false
			d["wait"] = -1.0
		var p := Vector3(fx + float(d["ox"]), 0, HAUL_Z + float(d["oz"]))
		p.y = gy(p.x, p.z)
		s.global_position = p
		Stage.plant_feet(s, _gyf)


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
		Stage.chain(team, zn, zb, ThraceRoad.zincir_sarkma(zn, zb), 0.05, Color("3a3a40"), 0.25)
		var herder := Soldier.new(Color("7a5232"), "stand", "turban")
		herder.set_meta("no_talk", true)
		add_child(herder)
		_goad(herder)
		var x0 := -9.0 - i * 4.0
		var z := HAUL_Z + 8.5 + i * 3.6
		_ox_teams.append({"team": team, "oxen": oxen, "herder": herder, "x": x0, "z": z, "end": -3.0 - i * 4.0, "bellow": randf_range(3.0, 9.0)})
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
	var hp := team.to_global(Vector3(-1.7, 0, 0.2))
	herder.global_position = Vector3(hp.x, gy(hp.x, hp.z), hp.z)
	herder.rotation.y = PI * 0.5


## Takımlar kızak çekilirken bataryaya doğru yürür (0,55 m/sn), yolun sonunda durur; öküzler ara sıra böğürür
func _tick_oxen(delta: float) -> void:
	for t: Dictionary in _ox_teams:
		if phase == "haul" and float(t["x"]) < float(t["end"]):
			t["x"] = minf(float(t["end"]), float(t["x"]) + delta * 0.55)
			_place_team(t)
		t["bellow"] = float(t["bellow"]) - delta
		if float(t["bellow"]) <= 0.0:
			t["bellow"] = randf_range(6.0, 14.0)
			((t["oxen"] as Array).pick_random() as Ox).bellow()


## Sürücünün üvendiresi: sağ elde, ucunda küçük demir mıh (Bölüm 2 slipway._goad gibi)
func _goad(sol: Soldier) -> void:
	var el: Node3D = sol.rig.elbow_r if sol.rig else null
	if el == null:
		return
	var g := Node3D.new()
	el.add_child(g)
	g.position = Vector3(0, -0.28, 0.06)
	Props.cyl(g, 0.02, 1.9, Vector3(0, 0.55, 0), Color("6a4a2c"), Vector3.ZERO, 5)
	Props.cyl(g, 0.012, 0.08, Vector3(0, 1.53, 0), Color("4a4d52"), Vector3.ZERO, 4)
	if EsyaModel.k38_el(g, "uvendire") != null:
		g.set_meta("esya_tur", "rod")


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
	_haul_ek.visible = false


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(28, _outcome)
	await Siege.show_page(hud, 28)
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
	var expected: String = {"": "28O.1", "lose": "28O.2"}.get(v, "28O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("28", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and stakes == STAKES and haul_x >= HAUL_TO
	ok = ok and (slips >= 1 if v == "lose" else slips == 0)
	# Edirne'nin izi: kötü yolda kütük sık ve nişan Urban'da; iyi yolda kütük seyrek, nişan bandı geniş
	var want_every: float = {"edirne": 3.0, "edirne_ok": 6.0}.get(v, ROLLER_EVERY)
	ok = ok and _master == (v == "edirne") and is_equal_approx(_roller_every, want_every) \
		and is_equal_approx(gun_crew.tolerance, 24.0 if v == "edirne_ok" else 16.0)
	if v != "lose":
		ok = ok and rollers_set == {"edirne": 3, "edirne_ok": 1}.get(v, 2)
	if v == "edirne":
		ok = ok and hit           # Urban'ın nişanı tutar
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s foto=%s usta=%s kütük=%.1f)" % [expected, _outcome, not page.is_empty(),
			cam != null and cam.done, _master, _roller_every])
	print("AUTOTEST %s chapter=28o variant=%s outcome=%s stakes=%d slips=%d hit=%s master=%s roller_every=%.1f rollers=%d sur=%s" % [
		"PASS" if ok else "FAIL", v, _outcome, stakes, slips, hit, _master, _roller_every, rollers_set, "eski" if sur.eski_mi else "yeni"])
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
	haul_x = -2.0
	_place_sled()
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
