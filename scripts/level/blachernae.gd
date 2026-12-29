class_name Blachernae
extends Node3D
## Blakherna sarayı önündeki sur, 12 Mayıs 1453 gecesi (Bölüm 30 ve 30o).
## Kara surlarının kuzey ucu: burada çifte sur ve hendek yoktur; tek, yüksek bir sur (Manuel Komnenos'un suru) ve
## arkasında yamaca tırmanan saray, önünde Tekfur Sarayı'nın tuğla-taş bantlı cephesi. O gece Osmanlılar bu sura
## büyük bir gece hücumu yaptı; İmparator bizzat geldi, hücum püskürtüldü.
## Koordinatlar: sur x boyunca (−60…60), dış yüzü z = WALL_Z1 (ova +Z), iç yüzü z = WALL_Z0; yürüyüş yolu y = WALK_Y.
##   · sur gövdesi, mazgallar (dışa bakan), 20 m arayla kuleler; yürüyüş yolu katı, iki kenarında görünmez korkuluk
##     (merdivenlerin ucunda açıklık: ladder_gap)
##   · içeride: avlu zemini, yola inen taş merdiven, sarayın cephesi ve ışıklı pencereler
##   · dışarıda: sura doğru hafifçe yükselen yamaç (katı), dağınık moloz, çalı; uzakta Osmanlı ordusu ve ateşleri

const BattleExtras := preload("res://scripts/level/battle_extras.gd")
const CLIMB := preload("res://scripts/npc/climb_anim.gd")
const SurGorevi := preload("res://scripts/npc/sur_gorevi.gd")
const WALL_Z0 := 0.0
const WALL_Z1 := 4.6
const WALK_Y := 12.0
const WALL_H := 12.0
const TOWERS := [-40.0, -20.0, 20.0, 40.0]
## Şehirden sur yoluna çıkan taş merdiven: ayağı, başı, eni (m). Eğimi 40°: oyuncunun yürüyebildiği en dik yer 45°, merdiven
## 50° iken ayağında takılıp kalıyordu
const MERDIVEN_ALT := Vector3(-17.6, 0.0, WALL_Z0 - 8.6)
const MERDIVEN_UST := Vector3(-6.0, WALK_Y, WALL_Z0 - 0.2)
const MERDIVEN_EN := 2.4
const C_STONE := Color("c8b89a")
const C_BRICK := Color("9a5040")

var lights: Array = []
## Tek harita: çevre (sur devamı, şehir, ordugâh, Haliç) World1453.surround ile kurulur; buradaki uzak siluetler kurulmaz
var in_world := true
var world: SiegeField
var moon: DirectionalLight3D
var ladder_gaps: Array = []        # x'ler: dış korkulukta merdiven açıklığı
## Canlı savunanlar: bu x aralığındaki sur yolu adamları uzak kalabalık (MultiMesh) yerine bölümün kurduğu canlı
## WallGuard olur (oyuncuya döner, yaklaşınca mızrakla dürter). night_assault yerlerini live_spots'a yazar.
var live_range := Vector2(1.0, -1.0)
var live_spots: Array[Transform3D] = []
## Bu kulenin tepesi boş kalır (bölüm oraya kendi tüfekçisini koyar)
var quiet_tower := INF
## Surdakilerin ve siper ardındaki Osmanlı okçularının işi (npc/sur_gorevi.gd); night_assault kurar
var gorev: Node3D
var _gorevli: Array = []             # kurulacak kişiler
var _t := 0.0
## TAŞIMA-9: yeni görünüş (şehirdeki Blakherna kalemi: scripts/world/ist/blak_set.gd) ya da eski set. Çarpışma, ölçü ve bütün
## bağlar (WALK_Y, WALL_Z0/Z1, TOWERS, rampa, korkuluklar, zemin y 0) İKİSİNDE AYNI; yalnız görünen ağ değişir.
## Seçim: SurSet.eski_istendi(bolum) (`--eskisur` ya da `--eskisur=30,30o`); add_child'dan önce verilir.
var bolum := "30"
## Sonda/test: −1 komut satırına bak, 0 yeni, 1 eski
var eski_zorla := -1
var eski := false
## Yeni sette yalnız görünüş: bu x'lere dayanan merdivenin tepesi dişe değil korkuluğa yaslanır (dişi kurulmaz). Bölüm 30'un
## merdivenleri (oyuncu çıkmaz). Oyuncunun çıktığı merdivenler build_guards(gaps): orada korkuluk da açılır (mazgal aralığı).
var dissiz: Array = []
var _gor: Node3D                    # yeni görünüş düğümü (sur taşı gölgelendiricisi yalnız bunun altında)
var _korkuluk_kuruldu := false
## Yeni set etkin mi (zemin_y için; sahneden çıkınca sıfırlanır)
static var _yeni_etkin := false

const BLAK_YOL := "res://scripts/world/ist/blak_set.gd"
## Haliç yanı (kıyı parçası level/kiyi.gd): düz ovanın ve avlunun bittiği x'ler; batısı suya inen kıyı. Köşe kulesinin batı yüzü suda
const KIYI := preload("res://scripts/level/kiyi.gd")
const KIYI_X := -36.0
const AVLU_X := -60.0
const KIYI_HAT := [Vector2(-75, -96), Vector2(-73, -78), Vector2(-70, -62), Vector2(-68, -40), Vector2(-67.2, -15), Vector2(-67, 2), Vector2(-65, 9),
	Vector2(-62, 17), Vector2(-58.5, 28), Vector2(-55, 40), Vector2(-50.5, 52), Vector2(-46.5, 62), Vector2(-45.3, 70), Vector2(-45.3, 90)]
var kiyi: Node3D
static var _kiyi_etkin: Node3D      # zemin_y durağan: son kurulan sahnenin kıyısı
const ESER_YOL := "res://scripts/world/ist/sehir_eser.gd"


static func slope_y(_z: float) -> float:
	## Dış zemin düz (y 0): hücum kalabalığı (BattleExtras) ve merdiven ayakları düz zemine göre kurulur
	return 0.0


## TAŞIMA-9: zemin sorgusu (merdiven ayağı, taşıma yolu, yaralı, çalı). Çarpışma her iki sette düz (y 0); yeni sette görünen
## zemin sur kuşağının zemin dilinde ±1,6 cm engebeli: ayaklar görünen yüze oturur (blak_set.zemin_y). Eski sette 0.
static func zemin_y(x: float, z: float) -> float:
	if not _yeni_etkin:
		return 0.0
	if x < KIYI_X and is_instance_valid(_kiyi_etkin):
		var y: float = _kiyi_etkin.y(x, z)
		if not is_nan(y):
			return y
	return load(BLAK_YOL).zemin_y(x, z)


func _ready() -> void:
	eski = SurSet.eski_istendi(bolum) if eski_zorla < 0 else eski_zorla == 1
	_yeni_etkin = not eski
	_etkin_sahip = get_instance_id()
	print("BLAKSET bolum=%s set=%s" % [bolum, "eski" if eski else "yeni"])
	Audio.voice_space("outdoor")
	moon = Night.environment(self, 0.008)
	moon.rotation_degrees = Vector3(-30, 150, 0)
	# 12 Mayıs gece yarısı ay ince hilaldi ve batmıştı (dolunay 22 Mayıs): ay diski görünmez, gece ışığı aynı kalır
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY      # gök malzemesinin kendi çizdiği disk de
	for c in get_children():
		if c is SkyBody:
			(c as SkyBody).visible = false
	if not eski:
		_gor = Node3D.new()
		_gor.name = "BlakGorunus"
		add_child(_gor)
	_ground()
	_wall()
	_palace()
	if not eski:
		_kule_kapilari(TOWERS, 4.0, WALL_Z1 - 2.1, WALL_Z1 - 0.3)
		# korkuluk ve dişler: bölüm build_guards ile merdiven yerlerini verir (aynı karede); vermezse kare sonunda kurulur
		_korkuluk.call_deferred()
	if in_world:
		# Oynanış alanı: surun iki yanı (x ±70), içeride avlu, dışarıda yamaç
		world = World1453.surround(self, "blachernae", [Rect2(-75.0, -62.0, 150.0, 130.0)])
		_kiyi_kur()      # komşu arazinin yüksekliği dünya kurulunca bellidir
		_join_tower()
	_outside()


static var _etkin_sahip := 0      # _yeni_etkin'i en son yazan sahne: arada başka Blakherna kurulduysa çıkan onunkini bozmaz

func _enter_tree() -> void:
	if is_node_ready():      # sahneden çıkarılıp geri konan set (uyuyan dünya) kendi durumunu yeniden yazar
		_yeni_etkin = not eski
		_kiyi_etkin = kiyi
		_etkin_sahip = get_instance_id()


func _exit_tree() -> void:
	if _etkin_sahip == get_instance_id():
		_yeni_etkin = false


## Gündüz ziyareti: gök, güneş, sönük meşaleler, ışıksız pencereler (12 Mayıs gecesi dışında buraya gelen oyuncu gece göğü, yanan
## meşale ve ışıklı pencere görüyordu). Gece hücumu (night_assault) kurulmadan çağrılır.
var gunduz := false

func make_day() -> void:
	gunduz = true
	for c in get_children():
		if c is WorldEnvironment:
			var e := (c as WorldEnvironment).environment
			var sm := e.sky.sky_material as ProceduralSkyMaterial
			sm.sky_top_color = Color("4a86c8")
			sm.sky_horizon_color = Color("c8dcec")
			sm.ground_horizon_color = Color("a89878")
			Look.refresh(c)      # pozlama, ortam ve pus ortak görünümden (LandWalls.make_day gibi)
			e.ambient_light_color = Color("c8ccd4")
		elif c is SkyBody:
			(c as SkyBody).visible = true
			(c as SkyBody).gunduz_cevir = true
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY
	moon.light_color = Color("fff4e0")
	moon.light_energy = 1.2
	moon.rotation_degrees = Vector3(-48, 150, 0)
	Night.mesaleler(self, false)
	for l in lights:
		if is_instance_valid(l):
			(l as OmniLight3D).light_energy = 0.0
	if is_instance_valid(_saray_isik):
		_saray_isik.visible = false
	if world:
		world.set_mode("day")
	var saray := get_node_or_null("BlakSaray") as Node3D
	if saray:      # pencereleri karanlık olan gündüz hâli
		saray.name = "BlakSarayGece"
		saray.queue_free()
		_saray_kur(false)
		if _korkuluk_kuruldu:
			_saray_bitir()


func _process(delta: float) -> void:
	_t += delta
	if not gunduz:
		Night.flicker(lights, _t)
	if not _climbers.is_empty():
		_update_climbers(delta)


func _ground() -> void:
	# İçeride avlu (katı, düz)
	var ax := AVLU_X if _kiyili() else -70.0
	var dx := KIYI_X if _kiyili() else -70.0
	var avlu := Props.solid(self, Vector3(70.0 - ax, 0.4, 60), Vector3((70.0 + ax) * 0.5, -0.2, -30.0), Color.WHITE)
	Props.set_pattern(avlu, Color("7a6e5a"), "cobble")
	_gizle(avlu, "ground")
	# Dışarıda yamaç: üç kademeli katı parçalar (yürünür)
	for k in 6:
		var z0 := WALL_Z1 + k * 10.0
		var y0 := slope_y(z0 + 5.0)
		var b := Props.solid(self, Vector3(70.0 - dx, 0.4, 10.2), Vector3((70.0 + dx) * 0.5, y0 - 0.2, z0 + 5.0), Color.WHITE)
		Props.set_pattern(b, Color("4e4a36"), "dirt")
		_gizle(b, "ground")
	if eski:
		return
	# TAŞIMA-9: görünen zemin sur kuşağının zemin dilinde (Mesoteikhion'un ovası ve peribolosuyla aynı: kuru ot yamaları,
	# çıplak toprak, sura doğru taş tozu, ot tutamları). Çarpışma yukarıdaki düz levhalar (y 0, aynı)
	var BLAK := load(BLAK_YOL)
	BLAK.zemin(_gor, dx, 70.0, WALL_Z1, WALL_Z1 + 61.2, 0.0, [WALL_Z1], "BlakZemin_Dis")
	BLAK.zemin(_gor, ax, 70.0, -20.0, WALL_Z0, 0.0, [WALL_Z0], "BlakZemin_Ic")
	BLAK.zemin(_gor, ax, 70.0, -60.0, -20.0, 0.0, [WALL_Z0], "BlakZemin_Ic2")


func _kiyili() -> bool:
	return in_world and not eski


## Haliç yanı: ova suya iner, sur köşe kulesiyle suda biter, avlunun batısını deniz suru kapatır (levhanın kenarı havada bitiyordu; altından
## yüzüp şehre giriliyordu). Komşu arazinin görünen yüzüne kaynaşır: kuzeyde kuşatma ovası, güneyde Haliç surunun kıyı şeridi
func _kiyi_kur() -> void:
	_kiyi_etkin = null
	if not _kiyili():
		return
	kiyi = KIYI.kur(self, {"alan": [Rect2(-93.0, -78.0, 33.0, 82.5), Rect2(-93.0, 4.5, 57.0, 64.5)], "hat": KIYI_HAT, "su_y": World1453.SEA_Y,
		"sev": func(_x: float, z: float) -> float: return lerpf(lerpf(6.2, 13.0, smoothstep(-2.0, 8.0, z)), 9.0, smoothstep(30.0, 60.0, z)),
		"dunya": _dunya_y, "kaynas": func(_x: float, z: float) -> float: return maxf(smoothstep(-64.0, -77.0, z), smoothstep(54.0, 68.0, z)),
		"kaya": 26, "saz": 16, "tohum": 1453})
	_kiyi_etkin = kiyi
	var SUR := load("res://scripts/world/ist/sur_kule.gd")
	var tas: Material = SUR._tas_mat(C_STONE, 0)
	var zc := (WALL_Z0 + WALL_Z1) * 0.5
	KIYI.temel(_gor, Rect2(-66.5, zc - 4.5, 9.0, 9.0), -7.0, 0.05, tas)
	# Avlunun batı duvarı: Haliç surunun dünyadaki kalemi ve boyu; kuzeyde köşe kulesine, güneyde dünyanın suruna bağlanır
	var ag = SUR.Ag.new()
	var DS := load("res://scripts/world/ist/deniz_set.gd")
	const HH := 10.0
	DS.uzak_parca(ag, Vector3(AVLU_X, 0, WALL_Z0 - 2.0), Vector3(AVLU_X, 0, -62.4), 3.0, HH, -3.0, Vector3.LEFT)
	DS.uzak_kule(ag, Vector3(AVLU_X - 1.0, 0, -31.0), 8.0, HH + 4.5, -3.0, 0.0)
	var m: MeshInstance3D = ag.mesh_ekle(self, load("res://scripts/world/ist/sur_doku.gd").mat(1, Color("c9b89a"), false), "HalicSuru")
	if m:
		m.set_meta("no_bake", true)
	for k: Array in [[Vector3(3.0, HH + 7.0, 60.6), Vector3(AVLU_X, (HH - 7.0) * 0.5, -32.1)], [Vector3(0.5, 1.8, 60.6), Vector3(AVLU_X - 1.25, HH + 0.7, -32.1)],
			[Vector3(8.2, HH + 5.6 + 7.0, 8.2), Vector3(AVLU_X - 1.0, (HH + 5.6 - 7.0) * 0.5, -31.0)]]:
		_gizle(Props.solid(self, k[0], k[1], Color.WHITE), "wall")
	for r: Rect2 in [Rect2(AVLU_X - 1.5, -62.4, 1.5, 60.4), Rect2(AVLU_X - 5.0, -35.0, 8.0, 8.0)]:      # deniz yanındaki kaide (deniz_set: 0,35 m)
		KIYI.kaide_kati(self, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), [[-3.0, 0.35], [0.6, 0.35], [0.9, 0.0]])


## Dünyanın bu noktada GÖRÜNEN arazisi (yerel): kuzeyde ovanın ızgarası, güneyde Haliç surunun dışındaki kıyı şeridi
func _dunya_y(x: float, z: float) -> float:
	var o := World1453.region("blachernae").origin
	if z > 0.0:
		return SiegeField.surf(x + o.x, z + o.z) + 0.03
	return lerpf(-0.03, -4.0, clampf((-61.5 - x) / 29.2, 0.0, 1.0))


## Yeni sette kabuğun katı kutusu yalnız çarpışmadır: görünen kutu ağı gizlenir, gövde "görünür katı" sayılır (Unclip:
## düellocu düşüşü, ayakta durma denetimi eskisi gibi; meta "wall"/"ground")
func _gizle(b: Node3D, meta: String) -> void:
	if eski or b == null:
		return
	for c in b.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).visible = false
	b.set_meta(meta, true)


func _wall() -> void:
	shell_parts(_emit, "wall")
	if eski:
		Scenery.scatter(self, Scenery._boxm(Vector3.ONE), _merl, [], _merl_mat)
	else:
		# TAŞIMA-9: sur gövdesi ve kuleler şehirdeki Blakherna kalemiyle (blak_set.sur; korkuluk/dişler _korkuluk'ta)
		load(BLAK_YOL).sur(_gor, -60.0, 60.0, 0, {"tohum_L": 120.0})
		for tx: float in TOWERS:      # görünen kaide ve şev de katı (blak_set.sur'un ölçüleri)
			KIYI.kule_kaidesi(self, tx, 8.0, WALL_Z1 - 1.25, WALL_Z1 + 5.6, WALK_Y, 0)
		KIYI.kaide_kati(self, PackedVector2Array([Vector2(-60, WALL_Z1 - 1.0), Vector2(60, WALL_Z1 - 1.0), Vector2(60, WALL_Z1), Vector2(-60, WALL_Z1)]),
			[[-1.6, 0.55], [0.0, 0.55], [0.0, 0.42], [0.9, 0.42], [0.9, 0.28], [3.2, 0.0]])
	_merl = []
	for tx: float in TOWERS:
		lights.append(Night.torch(self, Vector3(tx - 4.6, WALK_Y, WALL_Z0 + 0.6), 1.6))
	# Yürüyüş yolu boyunca meşaleler. Üçüncüsü (x −6) taş merdivenin yola açıldığı ağzın ortasındaydı, merdivenden çıkan direğe
	# giriyordu: iç korkuluktaki açıklığın (x −8,6…−4,4) dışına alındı
	for k in 6:
		lights.append(Night.torch(self, Vector3(-30.0 + k * 12.0 if k != 2 else -9.0, WALK_Y, WALL_Z0 + 0.3), 1.4))
	# İçeriden yürüyüş yoluna çıkan taş merdiven (x −8)
	var stair := Props.ramp(self, MERDIVEN_ALT, MERDIVEN_UST, MERDIVEN_EN, Color.WHITE)
	Props.set_pattern(stair, C_STONE.darkened(0.1), "ashlar")
	if not eski:
		# basamaklı taş merdiven, altı dolu taş kütle (eski: havada eğik taş levha); çarpışma rampası aynı
		_gizle(stair, "wall")
		load(BLAK_YOL).merdiven(_gor, MERDIVEN_ALT, MERDIVEN_UST, MERDIVEN_EN, 0)
		_merdiven_dolgu()
		load("res://scripts/world/ist/sur_doku.gd").uygula(_gor, 0)


## Merdivenin altı görünüşte dolu taştır: yandan içine girilmesin (yalnız çarpışma, rampanın altında kalan kutular)
func _merdiven_dolgu() -> void:
	var yat := Vector3(MERDIVEN_UST.x - MERDIVEN_ALT.x, 0, MERDIVEN_UST.z - MERDIVEN_ALT.z)
	var adet := 8
	var boy := (yat.length() - 1.0) / adet
	for i in adet:
		var s := 1.0 + boy * i
		var h := WALK_Y * s / yat.length() - 0.3      # rampanın alt yüzünden aşağıda
		var orta := MERDIVEN_ALT + yat.normalized() * (s + boy * 0.5) + Vector3(0, h * 0.5, 0)
		_gizle(Props.solid(self, Vector3(MERDIVEN_EN - 0.1, h, boy), orta, Color.WHITE, Vector3(0, rad_to_deg(atan2(yat.x, yat.z)), 0)), "wall")
	# Son basamağın sur gövdesine giren 2,5 m'lik ucu (blak_set.merdiven): merdivenle sur arasındaki köşede ağın içine giriliyordu
	_gizle(Props.solid(self, Vector3(MERDIVEN_EN, WALK_Y - 0.15, 2.5), MERDIVEN_ALT + yat + yat.normalized() * 1.25 + Vector3(0, (WALK_Y - 0.15) * 0.5, 0), Color.WHITE,
		Vector3(0, rad_to_deg(atan2(yat.x, yat.z)), 0)), "wall")


## Yeni set: yürüyüş yolunun dış korkuluğu ve dişleri. Oyuncunun çıktığı merdivenlerde (ladder_gaps) mazgal aralığında
## korkuluk açılır; dissiz x'lerde (bölümün başka merdivenleri) diş kurulmaz.
func _korkuluk() -> void:
	if eski or _korkuluk_kuruldu or not is_instance_valid(_gor):
		return
	_korkuluk_kuruldu = true
	var BLAK := load(BLAK_YOL)
	var kes: Array = []
	for g: float in ladder_gaps:
		kes.append(BLAK.mazgal_araligi(g))
	BLAK.korkuluk_dis(_gor, -60.0, 60.0, 0, 120 * 13, kes, dissiz)
	load("res://scripts/world/ist/sur_doku.gd").uygula(_gor, 0)
	# çizim bütçesi: sur, kuleler, merdiven, zemin, saray malzeme malzeme tek ağ (eski set ≈ 470 ayrı ağ)
	var nb: int = BLAK.birlestir(_gor, "BlakBirlesik")
	var ns := _saray_bitir()
	print("BLAKSET birlestir sur=%d saray=%d" % [nb, ns])
	# Yakından bulanık leke gibi duran zemin ovanın kendi toprağı olur (çakıl, çatlak, çamur maskesi); sarayın düz beyaz
	# parlayan pencerelerine kafesli cam
	for m: MeshInstance3D in _gor.find_children("BlakBirlesik*", "MeshInstance3D", true, false):
		if m.get_aabb().size.y < 0.2 and m.get_aabb().size.x > 100.0:
			preload("res://scripts/level/zemin.gd").kutu_zemin(m, Color("9a8c70"))
	if _kiyili():      # avlunun toprağı güneyde ve doğuda şehrin zeminine karışarak biter
		for e: Array in [["AvluEtekG", Rect2(AVLU_X, -76.0, 86.0 - AVLU_X, 16.0), Vector2(1, -1)], ["AvluEtekD", Rect2(70.0, -60.0, 16.0, 60.0), Vector2(1, 0)]]:
			var r: Rect2 = e[1]
			load(BLAK_YOL).zemin(self, r.position.x, r.end.x, r.position.y, r.end.y, 0.0, [WALL_Z0], e[0])
			var m: MeshInstance3D = get_node_or_null(str(e[0]))
			if m:
				m.set_meta("no_bake", true)
				preload("res://scripts/level/zemin.gd").kutu_etek(m, r, e[2], Color("9a8c70"))
	if get_node_or_null("BlakSaray"):
		preload("res://scripts/level/savas_alani.gd").saray_onu(self, WALL_Z0, -16.0, [MERDIVEN_ALT, MERDIVEN_UST, MERDIVEN_EN])


func _saray_bitir() -> int:
	var saray := get_node_or_null("BlakSaray") as Node3D
	if saray:
		# şehirde saray İstanbul v2'nin görsel dil kuralından (gorsel_dil.gd: doygunluk/parlaklık tavanı, saf beyaz yok) geçer:
		# bölümde de aynı kural (kural yoksa "tekfur" deseni doygun kırmızı-beyaz dama, revak sütunları saf beyaz)
		load("res://scripts/world/ist/gorsel_dil.gd").uyumla(saray)
	var ns: int = load(BLAK_YOL).birlestir(saray, "BlakSarayBirlesik", 2.0) if saray else 0
	if saray:
		preload("res://scripts/level/savas_alani.gd").pencereler(saray)
	return ns


## Yürüyüş yolunun korkulukları: dış kenarda (merdiven açıklıkları hariç) ve iç kenarda (merdiven başı hariç)
func build_guards(gaps: Array, inner_open := true) -> void:
	ladder_gaps = gaps
	_korkuluk()
	var xs: Array = [-60.0]
	for g: float in gaps:
		xs.append(g - 0.9)
		xs.append(g + 0.9)
	xs.append(60.0)
	for i in range(0, xs.size(), 2):
		var a: float = xs[i]
		var b: float = xs[i + 1]
		if b - a < 0.2:
			continue
		var g := Props.solid(self, Vector3(b - a, 3.0, 0.3), Vector3((a + b) * 0.5, WALK_Y + 1.5, WALL_Z1 - 0.1), Color.WHITE)
		g.get_child(0).visible = false
		g.set_meta("no_climb", true)
	if not eski:
		# yalnız merdiven başı boş: kulelerin arkasında yol sürüyor, orada engel vardı da tırabzan görünmüyordu
		preload("res://scripts/level/savas_alani.gd").tirabzan(self, -58.0, 58.0, WALK_Y, WALL_Z0 + 0.14, [[-7.7, -4.5]])
	# İç kenar: taş merdivenin ağzı iki tarafta da açık (çıkan iner; Osmanlı bölümünde ağız görünmez duvarla kapalıydı). Gerisinde görünen
	# tırabzanın boyunda engel (1,1 m; oyuncunun sıçrayışı 0,7 m: üstünden aşılmaz, avluya merdivenle inilir)
	for seg: Vector2 in [Vector2(-60.0, -7.8), Vector2(-4.6, 60.0)]:
		var g2 := Props.solid(self, Vector3(seg.y - seg.x, 1.1, 0.2), Vector3((seg.x + seg.y) * 0.5, WALK_Y + 0.55, WALL_Z0 + 0.14), Color.WHITE)
		g2.get_child(0).visible = false
		g2.set_meta("no_climb", true)


var _saray_isik: OmniLight3D

func _saray_kur(gece: bool) -> void:
	var saray := Node3D.new()
	saray.name = "BlakSaray"
	add_child(saray)
	load(ESER_YOL).palace(saray, 0, gece)
	var b := StaticBody3D.new()      # revak sütunları (iki cephede yedişer): içlerinden geçiliyordu
	b.name = "SutunKati"
	b.set_meta("wall", true)
	b.set_meta("no_climb", true)
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.58, 3.0, 0.66)
	for k in 14:
		var cs := CollisionShape3D.new()
		cs.shape = sh
		cs.position = Vector3(-12.0 + (k % 7) * 4.0, 1.5, -15.69 if k < 7 else -26.31)
		b.add_child(cs)
	saray.add_child(b)


## Tekfur Sarayı: üç katlı, tuğla-taş bantlı cephe; kemerli pencereler (ışıklı), arkada yamaca tırmanan saray
func _palace() -> void:
	var z := -16.0
	if eski:
		shell_parts(_emit, "palace")
	else:
		# TAŞIMA-9: saray şehirdeki Blakherna Sarayı'nın kendisi (sehir_eser.palace: üç kat, kemerli pencere sıraları, revak,
		# balkon, kırma çatı, yan kuleler, avlu; gece pencereleri ışıklı). Aynı çerçeve (cephe z −16), bir kez kurulur
		_saray_kur(true)
	var l := OmniLight3D.new()
	_saray_isik = l
	l.light_color = Color("ffb060")
	l.light_energy = 2.0
	l.omni_range = 22.0
	l.position = Vector3(0, 6.0, z + 4.0)
	add_child(l)
	if in_world:
		return
	# Arkada yamaca tırmanan şehir (silüet)
	var rng := RandomNumberGenerator.new()
	rng.seed = 512
	for i in 30:
		var p := Vector3(rng.randf_range(-70.0, 70.0), 0, rng.randf_range(-80.0, -40.0))
		var h := rng.randf_range(5.0, 11.0)
		Props.box(self, Vector3(rng.randf_range(5.0, 9.0), h, rng.randf_range(5.0, 8.0)), p + Vector3(0, h * 0.5 + (-p.z - 40.0) * 0.2, 0),
			Color("c8b8a0").darkened(rng.randf_range(0.0, 0.3)))


func _outside() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1205
	# (beş köşeli gri toplardı: kırık taş ağları, dört çizim, yarısı toprağa gömülü)
	var MOL := preload("res://scripts/level/moloz.gd")
	var tas: Array = [[], [], [], []]
	for i in 50:
		var p := Vector3(rng.randf_range(-58.0, 58.0), 0, rng.randf_range(WALL_Z1 + 1.5, 50.0))
		var r := rng.randf_range(0.2, 0.55)
		p.y = zemin_y(p.x, p.z) + r * 0.18
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), i * 2.4, rng.randf_range(-0.3, 0.3))).scaled(Vector3(1.2, 0.75, 1.0) * r * 1.7)
		(tas[i % 4] as Array).append(Transform3D(b, p))
	for i in 4:
		# Topraklanmış taş rengi: renksiz verilince ay ışığında kar topağı gibi bembeyaz parlıyordu
		var rk: Array = []
		for t in (tas[i] as Array).size():
			rk.append([Color("5e564a"), Color("6b6254"), Color("4f493f")][(t * 7 + i) % 3])
		Scenery.scatter(self, MOL.taslar()[i], tas[i], rk, MOL.tas_mat())
	if in_world:
		return
	# Uzakta ordu ateşleri
	for i in 18:
		var p := Vector3(rng.randf_range(-60.0, 60.0), 0, rng.randf_range(70.0, 110.0))
		p.y = slope_y(p.z)
		lights.append(Night.campfire(self, p, 0.9))


## Blakherna'nın tek suru ile Theodosius'un çifte suru birleştiği yerde köşe kulesi (x +60), ve kuzey ucunda Haliç'e
## inen kule (x −60)
func _join_tower() -> void:
	shell_parts(_emit, "join")
	if eski:
		return
	# Görünüş: aynı iç kule kalemi, kabuğun kutusunun ölçüsünde (9 × 9 m, tepe WALL_H + 7)
	var BLAK := load(BLAK_YOL)
	var zc := (WALL_Z0 + WALL_Z1) * 0.5
	for i in 2:
		var tx: float = [62.0, -62.0][i]
		BLAK.kule(_gor, {"cx": tx, "w": 9.0, "zb": zc - 4.5, "zf": zc + 4.5, "zi1": WALL_Z1, "yf": WALK_Y + 0.03, "HT": WALL_H + 7.0,
			"yc": WALL_H + 6.5, "tur": 1, "tohum": 1451 + i * 17, "hasar": 0.5, "kapi_z0": WALL_Z0 + 0.4, "kapi_z1": WALL_Z1 - 0.4,
			"cati": false, "yazit": false, "tas": C_STONE, "zi0": zc - 5.5}, 0)      # zi0: şehir yanı kutuyla bir (sur yolunun altı 1,15 m içerideydi, görünmez duvar)
		KIYI.kule_kaidesi(self, tx, 9.0, zc - 4.5, zc + 4.5, WALK_Y, 1)
		KIYI.kaide_kati(self, PackedVector2Array([Vector2(tx - 4.5, zc - 5.5), Vector2(tx + 4.5, zc - 5.5), Vector2(tx + 4.5, zc - 4.0), Vector2(tx - 4.5, zc - 4.0)]),
			[[-2.0, 0.22], [1.1, 0.22], [WALK_Y, 0.0]])      # şehir yüzünde kaide yok, yalnız şev
	load("res://scripts/world/ist/sur_doku.gd").uygula(_gor, 0)
	_kule_kapilari([62.0, -62.0], 4.5, WALL_Z0 + 0.4, WALL_Z1 - 0.4)


## Kulelerin sur yoluna açılan kapıları gece sürgülüdür: kapı açık görünüyor, kulenin kutu çarpışması eşikte görünmez duvar gibi
## durduruyordu; Haliç ucundaki kapıdan da deniz görünüyordu. Şehrin ortak kanadı; ağları _korkuluk birleştirir
func _kule_kapilari(xs: Array, yari: float, z0: float, z1: float) -> void:
	var kanat := load("res://scripts/world/ist/kapi_kanat.gd")
	for tx: float in xs:
		for s: float in [-1.0, 1.0]:
			kanat.kur(_gor, Vector3(tx + s * (yari - 0.22), WALK_Y + 0.03, (z0 + z1) * 0.5), -s * PI * 0.5, z1 - z0, 3.0, true, 0, tx + s, false)


## Blakherna'nın yapı kabuğu tek yerde (ortak kurucu): bölümün kendi sahnesi (Props: katı, desenli) ve tek haritanın uzak
## görünüşü (HornWorld._blachernae: birleşik ağ) aynı ölçüleri buradan alır. emit(tür, boyut, konum, renk, desen, katı,
## işaret): tür "box" ya da "merl" (mazgal dişi), "glass" (ışıklı pencere), "dark" (karanlık pencere). part: "wall" (sur, tuğla
## bantlar, mazgallar, kuleler), "palace" (Tekfur Sarayı cephesi, pencereler, yan kuleler), "join" (iki uçtaki köşe kuleleri).
static func shell_parts(emit: Callable, part: String) -> void:
	match part:
		"wall":
			var t := WALL_Z1 - WALL_Z0
			emit.call("box", Vector3(120, WALL_H, t), Vector3(0, WALL_H * 0.5, (WALL_Z0 + WALL_Z1) * 0.5), C_STONE, "ashlar", true, "no_climb")
			for y: float in [3.2, 6.6, 10.0]:
				emit.call("box", Vector3(120, 0.45, 0.06), Vector3(0, y, WALL_Z1 + 0.03), C_BRICK, "", false, "")
			var x := -59.0
			while x < 59.0:
				emit.call("merl", Vector3(1.1, 1.1, 0.6), Vector3(x, WALK_Y + 0.55, WALL_Z1 - 0.3), C_STONE.darkened(0.08), "ashlar", false, "")
				x += 1.9
			for tx: float in TOWERS:
				emit.call("box", Vector3(8.0, WALL_H + 5.0, 8.0), Vector3(tx, (WALL_H + 5.0) * 0.5, WALL_Z1 + 1.6), C_STONE.darkened(0.04), "ashlar", true, "")
				for y: float in [4.0, 9.0, 14.0]:
					emit.call("box", Vector3(8.04, 0.45, 8.04), Vector3(tx, y, WALL_Z1 + 1.6), C_BRICK, "", false, "")
		"palace":
			var z := -16.0
			emit.call("box", Vector3(26.0, 16.0, 10.0), Vector3(0, 8.0, z - 5.0), Color("d8c8a8"), "tekfur", true, "")
			for row in 3:
				for k in 6:
					var lit := (row + k) % 3 != 0
					emit.call("glass" if lit else "dark", Vector3(1.4, 2.0 if row > 0 else 2.6, 0.08), Vector3(-10.0 + k * 4.0, 3.0 + row * 4.6, z + 0.02),
						Color("ffc070") if lit else Color("1c1814"), "", false, "")
					emit.call("box", Vector3(1.8, 0.35, 0.12), Vector3(-10.0 + k * 4.0, 4.3 + (0.3 if row == 0 else 0.0) + row * 4.6, z + 0.03), C_BRICK, "", false, "")
			for k in 2:
				var ox := -9.0 + k * 18.0
				emit.call("box", Vector3(5.0, 20.0, 5.0), Vector3(ox * 1.6, 10.0, z - 4.0), Color("d8c8a8"), "tekfur", true, "")
		"join":
			for tx: float in [62.0, -62.0]:
				emit.call("box", Vector3(9.0, WALL_H + 7.0, 9.0), Vector3(tx, (WALL_H + 7.0) * 0.5, (WALL_Z0 + WALL_Z1) * 0.5), C_STONE.darkened(0.06), "ashlar", true, "")
				for y: float in [4.0, 9.0, 14.0]:
					emit.call("box", Vector3(9.04, 0.45, 9.04), Vector3(tx, y, (WALL_Z0 + WALL_Z1) * 0.5), C_BRICK, "", false, "")


var _merl: Array = []
var _merl_mat: Material


## Bölümün kendi sahnesi için: kabuk parçasını Props ile kurar (eskisiyle aynı: katı gövdeler desenli, mazgallar tek
## çoklu ağ, ışıklı pencereler parlak)
func _emit(kind: String, size: Vector3, pos: Vector3, col: Color, pattern: String, solid: bool, tag: String) -> void:
	match kind:
		"merl":
			if not eski:
				return
			_merl.append(Transform3D(Basis.from_scale(size), pos))
			if _merl_mat == null:
				_merl_mat = Props.mat(col, 0.0, false, pattern)
		"glass":
			if not eski:
				return
			Props.box(self, size, pos, col).material_override = Props.mat(Color("ffc070"), 2.2, false, "", false)
		"dark":
			if not eski:
				return
			Props.box(self, size, pos, Color("ffc070")).material_override = Props.mat(col)
		_:
			if solid:
				var b := Props.solid(self, size, pos, Color.WHITE)
				Props.set_pattern(b, col, pattern)
				if tag != "":
					b.set_meta(tag, true)
				_gizle(b, "wall")
			elif eski:
				Props.box(self, size, pos, col)


# ---------------------------------------------------------------- 12 Mayıs gece hücumu (sahne dolgusu)

var _climbers: Array = []          # {p: Person, lad: Ladder, t, speed, fall}


## x, bölümün kendi alanlarından (skip) birine r'den yakın mı
static func _near_skip(x: float, skip: Array, r: float) -> bool:
	for sx: float in skip:
		if absf(x - sx) < r:
			return true
	return false


## Sura dayalı hücum merdivenleri (tırmanan, düşen azaplar), merdiven ayağında bekleyen ve kalkan tutan bölükler,
## sur yolunda savunanlar (meşale, mızrak, yay), sur dibinde yanan çömlekler. skip: bölümün kendi merdiveni (x).
func night_assault(skip: Array, ottoman_side := true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1205
	var lh := WALK_Y + 0.6
	var engel: Array = []      # koşan dalganın girmeyeceği yerler (x, z): merdiven ayakları, siperler, bekleyen bölükler, ateşler
	var x := -54.0
	while x < 56.0:
		var near := false
		for sx: float in skip:
			if absf(x - sx) < 7.0:
				near = true
		# Kulelerin (8 m genişlik, surdan 3,6 m taşar) önüne merdiven dayanmaz: tırmananlar ve ayağında bekleyenler
		# kulenin içinde kalıyordu
		for tx: float in TOWERS:
			if absf(x - tx) < 6.2:
				near = true
		if not near:
			var lad := Ladder.new(lh, 14.0 + rng.randf_range(-2.0, 3.0), Color("6a4a2c").darkened(rng.randf_range(0.0, 0.25)))
			lad.position = Vector3(x + rng.randf_range(-1.0, 1.0), 0.0, WALL_Z1 + lh * sin(deg_to_rad(lad.tilt)) + 0.12)
			lad.position.x = MAZGAL_X0 + MAZGAL * roundf((lad.position.x - MAZGAL_X0) / MAZGAL)      # dişe değil mazgal açıklığına dayanır
			lad.position.y = minf(0.0, zemin_y(lad.position.x, lad.position.z))
			add_child(lad)
			lad.inilir = ottoman_side      # surdan ovaya bu merdivenlerden de dönülür
			lad.set_meta("no_climb", true)
			engel.append(Rect2(lad.position.x - 1.7, WALL_Z1, 3.4, lad.position.z + 4.4 - WALL_Z1))
			for k in rng.randi_range(1, 3):
				var p := Person.new(BattleExtras.osm_look(int(x * 7.0) + k))
				p.set_meta("no_talk", true)
				p.set_meta("no_yield", true)
				p.set_meta("climber", true)
				add_child(p)
				p.set_activity("climb_a")
				p.rotation.y = PI
				_climbers.append({"p": p, "lad": lad, "t": rng.randf_range(0.0, lh - 2.0) - k * 2.4, "speed": rng.randf_range(0.5, 0.9), "fall": -1.0, "dus": _dusus()})
			# Ayağında sırasını bekleyenler: hasır kalkan başlarının üstünde
			for k in 3:
				var w := Person.new(BattleExtras.osm_look(int(x * 3.0) + 40 + k))
				w.set_meta("no_talk", true)
				add_child(w)
				# Merdivenin önündeki sıranın (tırmanmayı bekleyenler) iki yanında: içlerine girmesinler
				w.position = lad.position + Vector3((1.0 if k % 2 == 0 else -1.0) * rng.randf_range(0.75, 1.4), 0, 1.6 + k * 1.1)
				w.rotation.y = PI
				_bekleyen.append(w)
				BattleExtras.overhead_shield(w, [Color("8a2a2a"), Color("2e4a7a"), Color("6a4a2a")][k], false, true)
		x += rng.randf_range(9.0, 13.0)
	# Ovada: hasır siperlerin ardında okçular (sura ateş eder), arkada mızraklı yedek bölükler ve meşaleler.
	# Bölümün yolu (skip x ±7) boş kalır.
	var items: Array = []
	var pavez: Array = []
	var gx := -58.0
	while gx < 58.0:
		var clear := not (kiyi and gx < -46.0)      # orası artık kumluk ve su
		for sx: float in skip:
			if absf(gx - sx) < 7.0:
				clear = false
		if clear:
			var mz := WALL_Z1 + 20.0 + rng.randf_range(-1.5, 1.5)
			var yaw := rng.randf_range(-8.0, 8.0)
			if eski:
				var mant := Props.box(self, Vector3(2.6, 1.9, 0.25), Vector3(gx, 0.95, mz), Color("66502f"), Vector3(-12.0, yaw, 0))
				mant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				# TAŞIMA-9: siper kutu levha değil, ova sahnesinin pavezi (Assault.pavez_ag; TUR-13), ayağı zeminde
				pavez.append(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(-12.0)), Vector3(gx, zemin_y(gx, mz), mz)))
			engel.append(Rect2(gx - 1.35, mz - 0.5, 2.7, 2.0))
			engel.append(Rect2(gx - 1.7, mz + 16.5, 3.6, 5.2))
			for k in 2:
				# Siperin iki yanından surdakilere ok atarlar (pavezin tam ardında tahtaya nişan alıyorlardı)
				_gorevli.append({"yer": Vector3(gx - 1.0 + k * 2.0, zemin_y(gx - 1.0 + k * 2.0, mz + 0.9), mz + 0.9), "yon": PI + rng.randf_range(-0.2, 0.2), "is": "okcu_siper", "taraf": "O",
					"coat": [Color("2e4a7a"), Color("7a2a24"), Color("6a4a2a")][k + int(gx) % 2]})
			for r in 3:
				for k in 3:
					# Bekleyen bölük cetvelle dizilmiş durmaz: her er biraz başka yere bakar, boyu ve yeri oynar (yeni rastgele sayı çekilmez, düzen aynı kalır)
					var oy := Vector2(sin(gx * 3.1 + r * 5.7 + k * 2.3), sin(gx * 1.7 + r * 2.9 + k * 7.1))
					items.append([Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.15, 0.15) + oy.x * 0.4).scaled(Vector3.ONE * (1.0 + oy.y * 0.045)),
						Vector3(gx - 1.15 + k * 1.15 + rng.randf_range(-0.2, 0.2) + oy.y * 0.18, 0, mz + 18.0 + r * 1.45 + oy.x * 0.38)),
						Crowd.ott(int(gx) + r * 3 + k, "spear")])
			if int(gx) % 3 == 0:
				lights.append(Night.torch(self, Vector3(gx + 1.6, 0, mz + 17.0), 1.2))
		gx += rng.randf_range(6.0, 8.0)
	Crowd.place(self, items, true, false, null, "saf")      # hücum düzeni
	if not pavez.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Assault.pavez_ag(2.6, 1.9, 0.1, Color("66502f"), -12.0)
		mm.instance_count = pavez.size()
		for i in pavez.size():
			mm.set_instance_transform(i, pavez[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Ahsap_Pavez"
		mmi.multimesh = mm
		mmi.material_override = IstSurlarKapi.kanat_mat()      # TUR-14: köşe rengi × ahşap damarı (pavez tahta + deri)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		Scenery.solidify(mmi, AABB(Vector3(-1.3, 0.0, -0.13), Vector3(2.6, 1.9, 0.26)), pavez, 1.0)      # içlerinden geçiliyordu
	# Sur dibinde yanan ateş çömlekleri ve kırık merdivenler. Bölümün kendi alanında (skip ±7) olmaz: 30o'da sırta
	# alınan yaralı azap bir ateşin dibinde, bir kırık merdivenin altında yatıyordu (kartında yüzü yerine tahta görünüyordu)
	for i in 9:
		var p := Vector3(rng.randf_range(-55.0, 55.0), 0.0, WALL_Z1 + rng.randf_range(0.8, 4.0))
		p.y = zemin_y(p.x, p.z)      # 10 cm yukarıda asılıydılar
		# Kule gövdesinin (yarısı 4 m) içinde ve hücum merdiveninin tam altında ateş olmaz
		if _near_skip(p.x, skip, 7.0) or _near_skip(p.x, TOWERS, 5.0) or _merdiven_altinda(p):
			continue
		lights.append(Night.campfire(self, p, 0.5))
		engel.append(Rect2(p.x - 0.5, p.z - 0.5, 1.0, 1.0))
	var kirik := Dressing.new(1208)
	for i in 6:
		var size := Vector3(0.7, 0.12, rng.randf_range(3.0, 6.0))
		var at := Vector3(rng.randf_range(-50.0, 50.0), 0.1, WALL_Z1 + rng.randf_range(2.0, 9.0))
		var rot := Vector3(0, rng.randf() * 180.0, rng.randf_range(-8.0, 8.0))
		if _near_skip(at.x, skip, 7.0 + size.z * 0.5):
			continue
		if eski:
			var b := Props.box(self, size, at, Color("5a3e26"), rot)
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			_kirik_merdiven(kirik, size, Vector3(at.x, zemin_y(at.x, at.z), at.z), rot.y, i)
	if not eski:
		for g in kirik.build(self).get_children():
			if g is GeometryInstance3D:
				(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Sur yolunda savunanlar (oynanış merdiveninin çevresi boş: orada bölümün kendi dövüşü var)
	var men: Array = []
	var mx := -58.0
	while mx < 58.0:
		var near2 := false
		for sx: float in skip:
			if absf(mx - sx) < 9.0:
				near2 = true
		for tx: float in TOWERS:
			if absf(mx - tx) < 4.4:
				near2 = true
		if not near2:
			_man(men, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(mx, WALK_Y, WALL_Z1 - 1.0)))
		mx += rng.randf_range(2.6, 4.2)
	_on_sira(men, skip)
	_wall_works(skip, rng)
	_avlu_yasat()
	_gorev_kur()
	# Ovanın geri kalanı: büyük gece hücumunun ordusu (bölükler, sura koşan dalgalar, ateşler, mehter). Kuzeyde
	# (x < −55) Haliç başlar; güneyde (x > 60) Theodosius surlarının önü
	var army := NightArmy.new()
	# x −44'ten kuzeyde (küçük x) arazi suyun altına iniyor
	army.field = Rect2(-44.0, WALL_Z1 + 26.0, 164.0, 96.0)
	army.engel = engel
	_engel = engel
	if world:
		# Bölümün kendi zemini (x ±70, z 65,8'e dek) düz; ötesi dünyanın inip çıkan arazisi: ordu y 0'da kurulunca güney
		# ucundakiler toprağa gömülü, kuzey ucundakiler havadaydı
		var kay := World1453.region("blachernae").origin
		for ky: Rect2 in SiegeField.KUYU_YERI:
			army.ates_bos.append(Rect2(ky.position - Vector2(kay.x, kay.z), ky.size).grow(0.5))
		army.ground = func(gx2: float, gz2: float) -> float:
			if gx2 < KIYI_X and gz2 <= 69.0:
				return zemin_y(gx2, gz2)
			return 0.0 if absf(gx2) <= 70.0 and gz2 <= WALL_Z1 + 61.2 else SiegeField.surf(gx2 + kay.x, gz2 + kay.z)
	army.wall_z = WALL_Z1
	army.skip = skip
	army.towers = TOWERS
	army.tower_out = 5.6
	army.blocks = 14
	army.runners = 140
	add_child(army)
	army.build()
	_ordu = army


## Tırmanışın düşme yüksekliği (m): on kişiden altısı yolda vurulup düşer, ötekiler tepeye varıp itilir
func _dusus() -> float:
	return randf_range(3.0, 10.0) if randf() < 0.6 else INF


const MAZGAL_X0 := -58.05            # mazgal açıklıklarının ortası: MAZGAL_X0 + 1,9 k
const MAZGAL := 1.9


## Ön sıra: her adam bir mazgal açıklığında, yan yana iki iş aynı değil; yandaki merdivenlerin başında itenler
func _on_sira(men: Array, skip: Array) -> void:
	var dolu := {}
	var xs: Array = []
	for m: Transform3D in men:
		var k := roundi((m.origin.x - MAZGAL_X0) / MAZGAL)
		if dolu.has(k):
			k += 1 if m.origin.x > MAZGAL_X0 + MAZGAL * k else -1
		if dolu.has(k):
			continue
		dolu[k] = true
		xs.append(MAZGAL_X0 + MAZGAL * k)
	# Boş kalan açıklıklar da dolar: son hücum gecesi surun üstünde omuz omuza dövüşülüyordu (üç dört metrede bir adam vardı)
	for k in 62:
		var gx := MAZGAL_X0 + MAZGAL * k
		if dolu.has(k) or gx > 56.0 or _near_skip(gx, skip, 9.0) or _near_skip(gx, TOWERS, 4.6):
			continue
		if gx >= live_range.x and gx <= live_range.y and (_near_skip(gx, skip, 15.5) \
				or live_spots.any(func(t: Transform3D) -> bool: return absf(t.origin.x - gx) < 1.35 and t.origin.z > WALL_Z1 - 1.8)):
			continue
		xs.append(gx)
	xs.sort()
	var isler: Array = SurGorevi.sirala(xs.size())
	var itici := {}
	for c: Dictionary in _climbers:
		var lx: float = (c["lad"] as Node3D).position.x
		if itici.has(lx) or (lx >= live_range.x and lx <= live_range.y):
			continue
		var en := -1
		for i in xs.size():
			if (en < 0 or absf(float(xs[i]) - lx) < absf(float(xs[en]) - lx)) and not itici.values().has(i):
				en = i
		if en >= 0 and absf(float(xs[en]) - lx) < 2.4:
			itici[lx] = en
			xs[en] = lx
			isler[en] = "itici"
	for i in xs.size():
		_gorevli.append({"yer": Vector3(xs[i], WALK_Y, WALL_Z1 - (0.95 if isler[i] in ["okcu", "itici"] else 0.8)), "yon": 0.0, "is": isler[i],
			"coat": Garrison.COATS[i % Garrison.COATS.size()]})


## Taş merdivenin ayağındaki iki nöbetçi: avluya inenin ilk gördükleri (yedek bölük ve taşçılar _avlu_yasat'ta)
func _avlu_kisileri() -> void:
	var c := Garrison.COATS
	_gorevli.append({"yer": Vector3(-20.6, 0.0, -9.6), "yon": PI * 0.5, "is": "nobet", "coat": c[1]})
	_gorevli.append({"yer": Vector3(-16.2, 0.0, -11.4), "yon": -0.2, "is": "nobet", "coat": c[0]})


var _ardi: Node3D      # level/sur_ardi.gd

## Surun ardındaki avlu: merdivenden inen boş kutuya değil yaralıların, yedek bölüğün, taş taşıyanların arasına iner (level/sur_ardi.gd).
## Ovadaki oyuncu göremez: orada hiç çizilmez
func _avlu_yasat() -> void:
	_avlu_kisileri()
	if eski:
		return
	var sa := preload("res://scripts/level/sur_ardi.gd")
	var yer := {"tas": Vector3(-22.8, 0, -5.6), "yarali": Vector3(-33.0, 0, -2.35), "ates": Vector3(-27.0, 0, -9.6), "yedek": Vector3(23.5, 0, -8.0), "tohum": 29,
		"gorunur": func() -> bool:
			var c := get_viewport().get_camera_3d()
			if c == null:
				return true
			var q := to_local(c.global_position)
			return q.z < WALL_Z0 + 2.4 or q.y > WALK_Y}
	_ardi = sa.kur(self, yer)
	_ardi.esle(get_node_or_null("SarayOnu"))
	_gorevli.append_array(sa.gorevli(yer))
	# Saray kapısının iki nöbetçisi de iş başında: gündüz hâlinin donuk kişileri içeri girene dönüp bakmıyordu bile
	for n: Node in get_tree().get_nodes_in_group("kapi_nobet"):
		if is_ancestor_of(n):
			_gorevli.append({"yer": to_local((n as Node3D).global_position), "yon": (n as Node3D).rotation.y, "is": "nobet", "coat": Garrison.COATS[_gorevli.size() % 2]})
			n.queue_free()
	for d: Dictionary in _gorevli:      # avludakiler: ovadan görülmezken ne adım atar ne çizilir
		if (d["yer"] as Vector3).z < WALL_Z0 and (d["yer"] as Vector3).y < 3.0:
			d["gor"] = yer["gorunur"]


func _gorev_kur() -> void:
	gorev = SurGorevi.kur(self, _gorevli, {"zemin": func(x: float, z: float) -> float: return zemin_y(x, z), "hedefler": _alttakiler, "dok": _yag_dok,
		"kanat": 0.22, "yuz_z": global_position.z + WALL_Z1})
	if _ardi:
		_ardi.isleri_ver(gorev, _gorevli)
	_gorevli = []


## Sur dibindeki gerçek kişiler: tırmananlar ve sırasını bekleyenler (okçuların ve taşçıların hedefi)
func _alttakiler() -> Array:
	var o: Array = []
	for w in _bekleyen:
		if is_instance_valid(w):
			o.append(w)
	return o


## Bölümün canlı nöbetçilerinin ok atacağı kişiler (merdiven ayağında bekleyenler)
func hedefler(n: int) -> Array:
	return _alttakiler().slice(0, n)


## Savunanların yeri: sur yolu, burçlar ve surun ardındaki avlu (SurNobeti "icerde"). Köşe kulesinin dışındaki kıyı şeridi ve deniz değil:
## surun hizasını geçen yüzücü "içeride" sayılıyor, savunanlar suda karşısına çıkıyordu
static func icerde(p: Vector3) -> bool:
	if p.y > WALK_Y - 0.8:
		return p.z < WALL_Z1 + 0.2 and absf(p.x) < 67.0
	return p.z < WALL_Z0 - 0.3 and p.x > AVLU_X and p.y > -1.0


## Surdan atılanın düşeceği yer: dış yüzden 3,4 m ötede, kulenin ve merdivenin altı değil
func dus_yeri(p: Vector3) -> Vector3:
	var x := p.x
	for _d in 6:
		var z := WALL_Z1 + (9.4 if _near_skip(x, TOWERS, 5.0) else 3.4)
		var q := Vector3(x, 0.0, z)
		if not _merdiven_altinda(q):
			q.y = zemin_y(x, z) + 0.05
			return q
		x += 1.3 if x < 0.0 else -1.3
	return Vector3(x, zemin_y(x, WALL_Z1 + 4.4) + 0.05, WALL_Z1 + 4.4)


## Oyuncu x'in çevresindeki savunanları kaçırdı: oradaki merdivenden tırmananlar artık itilmez, sur yoluna atlayıp tutunur
var _gedik := {}          # merdiven kimliği -> [kalan yer, …]

func gedik_ac(x: float) -> void:
	for c: Dictionary in _climbers:
		var lad: Ladder = c["lad"]
		if absf(lad.position.x - x) >= 11.0:
			continue
		if not _gedik.has(lad.get_instance_id()):
			_gedik[lad.get_instance_id()] = 0
		c["dus"] = INF          # yolda da vurulmazlar: yukarısı boşaldı
		c["speed"] = maxf(float(c["speed"]), 1.1)


## Tepeye varan azap mazgaldan sur yoluna iner, yolun kıyısında sura arkasını verip çevreyi kollar (en çok üç kişi)
func _yola_ciksin(c: Dictionary) -> bool:
	var lad: Ladder = c["lad"]
	var id := lad.get_instance_id()
	if not _gedik.has(id) or int(_gedik[id]) >= 3:
		return false
	var k: int = _gedik[id]
	_gedik[id] = k + 1
	var p: Person = c["p"]
	var ca: Node = CLIMB.of(p)
	if ca:
		ca.release(true, "")
	c["fall"] = -1.0
	c["yolda"] = true
	p.rotation.x = 0.0
	p.remove_meta("climber")
	var bas := p.position
	var ic := Vector3(lad.position.x, WALK_Y, WALL_Z1 - 1.3)
	# Merdivenin ağzını ve oyuncunun önünü kapatmazlar: iki yana açılıp sur yolunu tutarlar; kulenin içine yürümezler
	var sx: float = lad.position.x + [-4.4, 4.6, 2.4][k]
	if _near_skip(sx, TOWERS, 4.6):
		sx = lad.position.x + [-2.2, 2.4, 1.2][k]
	var son := Vector3(sx, WALK_Y, [WALL_Z1 - 1.5, WALL_Z1 - 1.8, WALL_Z1 - 3.0][k])
	var tw := p.create_tween()
	tw.tween_method(func(u: float) -> void:
		p.position = bas.lerp(ic, u) + Vector3(0, sin(u * PI) * 0.7, 0), 0.0, 1.0, 0.75)
	tw.tween_callback(func() -> void:
		Audio.sfx_at("inis", p, -9.0)
		p.equip("sword")
		Stage.walk_on_ground(p, to_global(son), func(_x: float, _z: float) -> float: return to_global(Vector3(0, WALK_Y, 0)).y, 2.6, to_global(son + Vector3(-6.0 if k % 2 == 0 else 6.0, 0, -1.0)))
		# Tuttuğu yerde kılıcını kaldırıp aşağıdakileri çağırır (kolları sarkık dikilmez)
		var cg := p.create_tween().set_loops(5)
		cg.tween_interval(2.6 + k * 0.9)
		cg.tween_callback(func() -> void:
			if is_instance_valid(p) and p.is_inside_tree() and not (p.get_parent() is Duelist):
				p.emote("cheer")
				if k == 0:
					Audio.sfx_at("nara", p, -6.0, 1.05)))
	if k == 0:
		Audio.sfx_at("nara", p, -2.0, 1.02)
	return true


var _yag: WallFight

func _yag_dok(a: Vector3, b: Vector3) -> void:
	if _yag == null:
		_yag = WallFight.new()
		add_child(_yag)
	_yag.pour_from(a, b, 0)


func _merdiven_altinda(p: Vector3) -> bool:
	for c: Dictionary in _climbers:
		if absf((c["lad"] as Node3D).position.x - p.x) < 1.3:
			return true
	return false


## Sur yolunun savunma donanımı ve ikinci sıra savunanlar: iç kenar boyunca taş yığınları, kaynayan yağ kazanları
## (mangalda), ok demetleri, fıçılar, kalkanlar; kulelerde sancaklar. Bölümün kendi dövüş alanı (skip ±8) ve taş
## merdivenin başı (x −9…−3) boş kalır; eşyalar alçak ve iç kenarda, yol açık.
func _wall_works(skip: Array, rng: RandomNumberGenerator) -> void:
	var d := Dressing.new(1206)
	var nd := Dressing.new(1207)
	var zi := WALL_Z0 + 0.55
	# İşler gerçek eşyayla (eskiden yalnız |x| < 36; yolun iki ucunda düz silindir kazan, köşeli gülle kalıyordu): kırık atma taşı, sacayağında yağ kazanı, sepette ok demeti ve
	# korkuluğa yaslı kalkan, demir mangal (küre taş, kütük gibi demet ve havada eğik duran düz kırmızı daire vardı)
	var MU := preload("res://scripts/level/mutfak.gd")
	var is_kok := Node3D.new()
	is_kok.name = "SurIsleri"
	is_kok.set_meta("no_bake", true)
	add_child(is_kok)
	var atma: Array = []
	var sepet: Array = []
	var x := -57.0
	var k := 0
	while x < 57.0:
		var busy := x > -9.5 and x < -2.5
		for sx: float in skip:
			if absf(x - sx) < 8.0:
				busy = true
		for tx: float in TOWERS:
			if absf(x - tx) < 4.5:
				busy = true
		if not busy:
			var y := WALK_Y
			var tur := k % 5
			if not eski and tur != 3:
				var yer := Vector3(x, y, zi)
				# Uçlardaki işlerin eski hâli rng'den kaç sayı çekiyorsa o kadar çekilir: yolun geri kalanının düzeni kaymasın
				var uc := absf(x) >= 36.0
				var rg := rng
				if uc:
					rg = RandomNumberGenerator.new()
					rg.seed = 1210 + k
					for i in ({0: 28, 2: 6}.get(tur, 0) as int):
						rng.randf()
				match tur:
					0:
						for i in 30:
							var r := 0.6 * sqrt(rg.randf())
							var a := rg.randf() * TAU
							atma.append([yer + Vector3(cos(a) * r * 1.2, 0.3 * maxf(0.0, 1.0 - r / 0.55) * rg.randf_range(0.6, 1.0), sin(a) * r * 0.55), rg.randf_range(0.13, 0.26), false])
						MU.kati(is_kok, Vector3(1.2, 0.3, 0.5), yer + Vector3(0, 0.15, 0))
					1:
						MU.kazan(is_kok, yer + Vector3(0, 0, 0.1), 0.8, k * 40.0, {"icerik": Color(0, 0, 0, 0), "doygunluk": 0.25, "ton": Color(0.42, 0.4, 0.39)})
						var yag := Props.cyl(is_kok, 0.32, 0.015, yer + Vector3(0, 0.8, 0.1), Color("7a4a16"), Vector3.ZERO, 22)
						yag.material_override = Props.mat(Color("8a5418"), 0.35, false, "", false)
					2:
						for i in 2:
							var sp := yer + Vector3(-0.45 + i * 0.62, 0.21, -0.02 + 0.06 * i)
							sepet.append(Transform3D(Basis(Vector3.UP, i * 1.3) * Basis.from_scale(Vector3(0.27, 0.42, 0.27)), sp))
							var ok: Node3D = BattleExtras.arrow_bundle(is_kok)
							ok.position = sp + Vector3(0, 0.29, 0)
							ok.basis = Basis(Vector3.BACK, 0.1 - i * 0.2) * Basis(Vector3.RIGHT, PI * 0.5)
						MU.kalkan(is_kok, Vector3(x + 1.15, y, WALL_Z0 + 0.44), Vector3.BACK, 0.36, 0.7)
					4:
						MU.demir_mangal(is_kok, yer, k + 3).queue_free()      # ışığı yok: yolun meşaleleri yeter, nesne başına ışık sınırı dolmasın
				tur = 9
			match tur:
				0:      # taş yığını (aşağı atılacak)
					for i in 7:
						d.ball(rng.randf_range(0.18, 0.3), Vector3(x + rng.randf_range(-0.5, 0.5), y + 0.15 + (i / 4) * 0.25, zi + rng.randf_range(-0.2, 0.25)),
							C_STONE.darkened(rng.randf_range(0.1, 0.35)), Vector3(1.1, 0.8, 1.0), 6)
				1:      # mangalda kaynayan yağ kazanı
					d.cyl(0.32, 0.25, Vector3(x, y + 0.13, zi), Color("2a2622"), Vector3.ZERO, 8)
					d.cyl(0.42, 0.5, Vector3(x, y + 0.5, zi), Color("3a3430"), Vector3.ZERO, 10, 0.85)
					nd.glow(Vector3(0.5, 0.4, 0.5), Vector3(x, y + 0.3, zi), Color("ffa030"))      # FIRE_COLS rengi: alev olur (iki turuncu kutu kalıyordu)
				2:      # ok demetleri ve dayalı kalkanlar
					for i in 3:
						d.cyl(0.12, 0.9, Vector3(x - 0.4 + i * 0.4, y + 0.45, zi), Color("8a6a40"), Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-8, 8)), 6)
					d.cyl(0.42, 0.06, Vector3(x + 0.9, y + 0.5, zi - 0.15), Color("7a2a24"), Vector3(70, 0, 0), 12)
				3:      # fıçı ve sandık
					d.barrel(Vector3(x, y, zi))
					d.crate(Vector3(x + 0.8, y, zi), 0.55, rng.randf_range(-20, 20))
				4:      # mangal (ısınma ve ok ucu yakma)
					d.cyl(0.08, 0.7, Vector3(x, y + 0.35, zi), Color("3a3634"), Vector3.ZERO, 5)
					d.cyl(0.35, 0.18, Vector3(x, y + 0.78, zi), Color("2a2622"), Vector3.ZERO, 8)
					nd.glow(Vector3(0.45, 0.35, 0.45), Vector3(x, y + 0.95, zi), Color("ffa040"))
			# İkinci sıra, donanımın başında: taşı yığından ön sıraya aktaran, kazanı karıştıran, yön gösteren, soluklanan yedek
			if rng.randf() < 0.6:
				var ay := rng.randf_range(-0.4, 0.4)
				var ax := x + rng.randf_range(0.8, 1.6)
				var tk := k % 5
				if ax >= live_range.x and ax <= live_range.y:      # bölümün canlı savunanı (WallGuard)
					live_spots.append(Transform3D(Basis(Vector3.UP, ay), Vector3(ax, WALK_Y, WALL_Z1 - 2.2)))
				elif tk == 1:
					_gorevli.append({"yer": Vector3(x + 0.86, WALK_Y, zi + 0.12), "yon": -PI * 0.5, "is": "kazan", "coat": Garrison.COATS[k % Garrison.COATS.size()]})
				elif tk == 0:
					_gorevli.append({"yer": Vector3(x + 0.1, WALK_Y, zi + 0.92), "yon": PI, "is": "istif", "coat": Garrison.COATS[k % Garrison.COATS.size()]})
				else:
					_gorevli.append({"yer": Vector3(ax, WALK_Y, WALL_Z1 - 2.5), "yon": ay, "is": "komutan" if tk == 2 else "yedek", "coat": Garrison.COATS[k % Garrison.COATS.size()]})
			k += 1
		x += rng.randf_range(3.6, 5.2)
	d.build(self)
	if not atma.is_empty():
		preload("res://scripts/level/moloz.gd").serp(is_kok, atma, rng, "Tas_Atma", Color(0.62, 0.54, 0.45))
	if not sepet.is_empty():
		MU.sepetler(is_kok, sepet)
	Flame.from_glow_boxes(nd.build(self))     # kazanların altındaki ateşler kutu değil alev
	# Kulelerde sancaklar (Palaiologos: kırmızı üstüne altın haç ve dört B) ve kule tepesinde okçular
	var ti := 0
	for tx: float in TOWERS:
		var top := WALL_H + 5.0
		Props.cyl(self, 0.06, 5.0, Vector3(tx, top + 2.5, WALL_Z1 + 1.6), Color("4a3420"), Vector3.ZERO, 5)
		if eski:
			Props.box(self, Vector3(0.04, 1.6, 2.4), Vector3(tx, top + 4.0, WALL_Z1 + 2.8), Color("8a1a2a"))
			Props.box(self, Vector3(0.05, 0.7, 0.7), Vector3(tx, top + 4.0, WALL_Z1 + 2.8), Color("d8b040"))
		else:
			# TAŞIMA-9: sancak levha değil dalgalanan kumaş (kumas.bayrak; TUR-12/13), aynı ölçü ve renk: kırmızı üstüne altın
			var kb := Node3D.new()
			kb.position = Vector3(tx, top + 4.8, WALL_Z1 + 1.6)
			add_child(kb)
			preload("res://scripts/world/ist/kumas.gd").bayrak(kb, Vector3.ZERO, Vector3.BACK, 2.4, 1.6, Color("8a1a2a"), palaiologos(), 8, "Sancak")
		if absf(tx - quiet_tower) < 1.0:
			continue
		for s2: float in [-2.4, 0.0, 2.4]:
			_gorevli.append({"yer": Vector3(tx + s2, top, WALL_Z1 + 4.4), "yon": rng.randf_range(-0.3, 0.3), "is": SurGorevi.SIRA_KULE[ti % SurGorevi.SIRA_KULE.size()],
				"coat": Garrison.COATS[ti % Garrison.COATS.size()]})
			ti += 1


## Palaiologos sancağının deseni (bayrak yamaları, 0…1; 12b'deki sancağın aynısı): altın haç, dört köşesinde dört B. Direk
## yanındaki ikisi aynalı: bez iki yüzünden de aynı okunur.
static func palaiologos() -> Array:
	var al := Color("e0b030")
	var out: Array = [[0.0, 0.44, 1.0, 0.56, al], [0.46, 0.0, 0.54, 1.0, al]]
	for sag: bool in [false, true]:
		for v0: float in [0.08, 0.64]:
			for q: Array in [[0.0, 0.0, 0.26, 1.0], [0.0, 0.0, 0.84, 0.16], [0.0, 0.42, 0.84, 0.58], [0.0, 0.84, 0.84, 1.0],
					[0.74, 0.1, 1.0, 0.44], [0.74, 0.56, 1.0, 0.9]]:
				var a: float = q[0] if sag else 1.0 - float(q[2])
				var b: float = q[2] if sag else 1.0 - float(q[0])
				var u0 := 0.67 if sag else 0.15
				out.append([u0 + a * 0.18, v0 + float(q[1]) * 0.28, u0 + b * 0.18, v0 + float(q[3]) * 0.28, al])
	return out


## Sur dibinde kırık hücum merdiveni (yeni set): iki yan direk ve basamaklar, ortasından kırık (bir yarısı 8–14° kalkık,
## ucu yerde), eski kutu levhanın boyunda (en 0,7, boy size.z)
func _kirik_merdiven(d: Dressing, size: Vector3, at: Vector3, yaw_deg: float, i: int) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw_deg))
	var Lz := size.z
	var kir := Lz * (0.45 + 0.1 * float(i % 3))
	var col := Color("5a3e26").darkened(0.05 * float(i % 3))
	for parca in 2:
		var z0 := -Lz * 0.5 if parca == 0 else -Lz * 0.5 + kir
		var uz := kir if parca == 0 else Lz - kir
		var egim := 0.0 if parca == 0 else deg_to_rad(8.0 + 3.0 * float(i % 3))
		var pb := b * Basis(Vector3.RIGHT, -egim)
		var o := at + b * Vector3(0, 0.05, z0)
		for sx: float in [-0.3, 0.3]:
			var m := o + pb * Vector3(sx, 0, uz * 0.5)
			d.cyl(0.045, uz, m, col, (pb * Basis(Vector3.RIGHT, PI * 0.5)).get_euler() * (180.0 / PI), 6)
		var k := 0.25
		while k < uz - 0.1:
			d.cyl(0.03, 0.62, o + pb * Vector3(0, 0, k), col.lightened(0.05), (pb * Basis(Vector3.FORWARD, PI * 0.5)).get_euler() * (180.0 / PI), 5)
			k += 0.38


## Sur yolu adamı: canlı aralıktaysa live_spots'a, değilse uzak kalabalığa
func _man(men: Array, xf: Transform3D) -> void:
	if xf.origin.x >= live_range.x and xf.origin.x <= live_range.y:
		live_spots.append(xf)
	else:
		men.append(xf)


var _ordu: NightArmy
var _cekiliyor := false

## Hücum bitti (boru): ovadaki ordu geri döner, yandaki merdivenlerdekiler iner, ovaya yürür; yenisi başlamaz
func geri_cekil() -> void:
	_cekiliyor = true
	if is_instance_valid(gorev):
		gorev.sus()
	if is_instance_valid(_ordu):
		_ordu.geri_cekil()
	for i in _bekleyen.size():
		_sira_kac(_bekleyen[i], 0.3 + 0.35 * (i % 3) + 0.25 * fmod(i * 0.618, 1.0))
	_bekleyen.clear()


var _bekleyen: Array[Person] = []      # yandaki merdivenlerin dibinde kalkanla sıra bekleyenler
var _engel: Array = []                 # siper, ateş, yedek bölük (Rect2: x, z)


## Boru çalınca sırasını bekleyen de kalkanıyla ordugâha koşar (herkes kaçarken merdivenin dibinde bekliyordu): siperlerin
## arasındaki boşluktan geçer, yedeklerin önünde durup sura döner
func _sira_kac(w: Person, bekle: float) -> void:
	await get_tree().create_timer(bekle, false).timeout
	if not is_instance_valid(w):
		return
	var a := w.position
	var yan := 0.0
	for k in 21:
		yan = ceilf(k * 0.5) * 0.6 * (1.0 if k % 2 == 1 else -1.0)
		var serit := Rect2(a.x + yan - 0.5, WALL_Z1 + 14.0, 1.0, 17.0)
		if not _engel.any(func(r: Rect2) -> bool: return r.intersects(serit)):
			break
	var son := WALL_Z1 + 31.0 + randf_range(0.0, 3.0)
	var tw := w.create_tween()
	var hiz := randf_range(3.6, 4.6)
	var p0 := a
	for q: Vector3 in [Vector3(a.x + yan * 0.4, 0, WALL_Z1 + 8.0), Vector3(a.x + yan, 0, WALL_Z1 + 14.0), Vector3(a.x + yan, 0, son)]:
		tw.tween_method(_yerde_yuru.bind(w, p0, q), 0.0, 1.0, maxf(0.1, Vector2(q.x - p0.x, q.z - p0.z).length() / hiz))
		p0 = q
	tw.tween_callback(func() -> void: w.face_toward(w.global_position + Vector3(0, 0, -5.0)))


func _yerde_yuru(u: float, w: Node3D, a: Vector3, b: Vector3) -> void:
	var p := a.lerp(b, u)
	p.y = zemin_y(p.x, p.z)
	w.position = p


func _climber_pose(p: Person, act: String) -> void:
	if p.rig and p.rig.activity != act:
		p.rig.activity = act


const YerAc := preload("res://scripts/npc/yer_ac.gd")
var _yol_t := 0.0
var _oy_mer: Ladder      # oyuncunun son çıktığı yan merdiven
var _oy_t := 0.0

func _update_climbers(delta: float) -> void:
	# Aynı merdivendekiler arasında en az 2 m (merdivende bir boy, aşağıda sırada 0,8 m): hızlısı yavaşın içine girmez
	var by_lad := {}
	for c: Dictionary in _climbers:
		if float(c["fall"]) < 0.0 and is_instance_valid(c["p"]) and not c.has("yolda"):
			var k: int = (c["lad"] as Node).get_instance_id()
			if not by_lad.has(k):
				by_lad[k] = []
			(by_lad[k] as Array).append(c)
	for k in by_lad:
		var line: Array = by_lad[k]
		line.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) > float(b["t"]))
		for i in range(1, line.size()):
			line[i]["t"] = minf(float(line[i]["t"]), float(line[i - 1]["t"]) - 2.0)
	# Oyuncu bu merdivenlerden birinde: altındaki bir boy geriden peşinden çıkar (vurulmaz, içine girmez), üstündeki önünden hızlanır.
	# Yukarıda dövüşürken yeni kimse sıradan çıkmaz: yardıma gelen dost aynı basamaklardan geçecek (SurNobeti)
	var oy := get_tree().get_first_node_in_group("player") as Player if is_inside_tree() else null
	if is_instance_valid(oy) and oy.ladder != null:
		_oy_mer = oy.ladder
		_oy_t = 8.0
		for c: Dictionary in _climbers:
			if c["lad"] != oy.ladder or float(c["fall"]) >= 0.0 or c.has("yolda"):
				continue
			if float(c["t"]) - 0.93 < oy._ladder_t + 0.4:
				c["dus"] = INF
				c["t"] = minf(float(c["t"]), oy._ladder_t + 0.93 - 2.0)
				c["speed"] = maxf(float(c["speed"]), 1.2)
			else:
				c["t"] = maxf(float(c["t"]) + 1.4 * delta, oy._ladder_t + 0.93 + 1.9)
	elif _oy_t > 0.0:
		_oy_t -= delta
	# Merdivene yürüyenin önündeki sırada bekleyen kenara çekilir, yine sura döner
	_yol_t -= delta
	if _yol_t <= 0.0 and is_instance_valid(oy) and oy.ladder == null and not _bekleyen.is_empty():
		_yol_t = 0.7
		YerAc.bak(oy, _bekleyen, {"yakin": 1.6, "zemin": func(x: float, z: float) -> float: return zemin_y(x, z),
			"sinir": func(q: Vector3) -> bool: return to_local(q).z > WALL_Z1 + 1.0, "sonra": func(w: Node3D) -> void: w.rotation.y = PI})
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	for c: Dictionary in _climbers:
		var p: Person = c["p"]
		var lad: Ladder = c["lad"]
		if not is_instance_valid(p) or c.has("yolda"):
			continue
		if float(c["fall"]) >= 0.0:
			var fca: Node = CLIMB.of(p)
			if fca:
				fca.release(true, "fall")
			c["fall"] = float(c["fall"]) + delta
			var f: float = c["fall"]
			p.position += Vector3(0, -9.0 * f * delta, 1.6 * delta) if p.position.y > 0.15 else Vector3.ZERO
			p.rotation.x = minf(f * 2.0, 1.5)
			_climber_pose(p, "fall" if p.position.y > 0.2 else "dead")
			if p.position.y <= 0.15:
				p.position.y = 0.15
				if not _cekiliyor and f > 3.0 and NightArmy._gorulmez(cam, p.global_position) and NightArmy._gorulmez(cam, lad.to_global(Vector3(0, 0, 2.2))):
					# Yeniden başlar (sahne dolgusu: merdiven hiç boşalmaz). Yalnız düştüğü yer de sıranın yeri de görünmezken: eskiden
					# yerde yatan asker bakanın gözü önünde ayağa kalkıp sıraya ışınlanıyordu
					c["fall"] = -1.0
					c["t"] = -3.0
					c["dus"] = _dusus()
					p.rotation.x = 0.0
			continue
		if _cekiliyor:      # basamakta iner, yerde yedeklerin hizasına (surdan ~36 m) dek yürür
			c["t"] = maxf(float(c["t"]) - (1.3 if float(c["t"]) > 0.0 else 7.0) * delta, -85.0)
		elif lad == _oy_mer and _oy_t > 0.0 and float(c["t"]) <= 0.0 and oy != null and oy.ladder == null:
			pass
		else:
			c["t"] = float(c["t"]) + float(c["speed"]) * delta
		# Merdivene gelen oyuncuya sıradakiler bir adım yana açılır, o çıkana ya da gidene dek bekler (dipte yüzü ekranı kaplıyordu)
		if not _cekiliyor and (float(c["t"]) <= 0.0 or float(c.get("kay", 0.0)) != 0.0):
			var yana := 0.0
			if is_instance_valid(oy):
				var r := to_local(oy.global_position) - lad.position
				if absf(r.x) < 1.6 and r.z > -0.5 and r.z < 4.4 and r.y < 3.0:
					if float(c.get("kay", 0.0)) == 0.0:
						c["kay_y"] = -1.0 if r.x > 0.1 or (r.x > -0.1 and lad.get_index() % 2 == 0) else 1.0
					yana = 1.05 * float(c["kay_y"])
			c["kay"] = move_toward(float(c.get("kay", 0.0)), yana, 1.7 * delta)
			if yana != 0.0 or absf(float(c["kay"])) > 0.05:
				c["t"] = minf(float(c["t"]), 0.0)
		var t: float = c["t"]
		# Sırada ayakta bekler; merdivende el ve ayak sırayla (eskiden her durumda tek bir tırmanma pozunda donuktu:
		# yerde, sırada bir ayağı havada, eğik duran asker)
		_climber_pose(p, "" if t <= 0.0 else ("climb_a" if int(t / 0.42) % 2 == 0 else "climb_b"))
		if t >= lad.height - 2.3 and not _cekiliyor and not c.has("itildi") and is_instance_valid(gorev) and not _gedik.has(lad.get_instance_id()):
			c["itildi"] = true
			gorev.it(lad.position.x)      # başındaki savunan merdivene abanır, tepeye varanı atar
		if t >= lad.height - 1.2 and not _cekiliyor:
			c.erase("itildi")
			if _yola_ciksin(c):
				continue
			c["fall"] = 0.0            # tepede itilir (savunanlar)
			continue
		# Merdivende ortak tırmanma animasyonu (gövde merdivene paralel, eller/ayaklar basamakta); sırada ayakta bekler.
		# Uzaktakiler (kameradan 25 m+) ucuz sürüm: IK üç karede bir
		var ca: Node = CLIMB.of(p)
		if t > 0.0:
			if ca == null:
				ca = CLIMB.attach(p, lad, t - 0.93, "blachernae")
				ca.blend_from(p.global_position, 0.5)
			ca.follow(t - 0.93)
			ca.full = cam == null or cam.global_position.distance_to(p.global_position) < 25.0
		else:
			if ca:
				ca.release(true, "")
			p.position = lad.position + Vector3(float(c.get("kay", 0.0)), 0, 1.0 - t * 0.4)
			if _cekiliyor:
				p.rotation.y = 0.0 if t > -84.0 else PI
			p.position.y = maxf(p.position.y, lad.position.y)
		if t > float(c["dus"]) and not _cekiliyor:
			c["fall"] = 0.0
