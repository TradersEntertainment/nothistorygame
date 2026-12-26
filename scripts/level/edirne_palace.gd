class_name EdirnePalace
extends Node3D
## Ara bölüm "Arıza" (v0.99.6): Edirne Eski Sarayı'nın (Saray-ı Atik; bugünkü Selimiye'nin yeri) has bahçesi, 1444 yazı.
## Şehzade Mehmed on iki yaşında; hocası Molla Gürânî; Eflak'ın rehine prensleri Vlad ve Radu (docs/SIEGE.md §Edirne).
##   Ortada fıskiyeli mermer havuz (Tolga'nın düştüğü yer), köşelerde çınarlar, kenarlarda gül tarhları ve serviler.
##   Kuzeyde Dershâne köşkü: yükseltilmiş ahşap döşeme, rahleler, minderler; hocanın değneği duvarda asılı.
##   Doğuda kütüphane köşkü: tavana dek raflar, kafesli pencere, masada Rumca kitap ve yazı takımı, ayaklı usturlap ve
##   gök küresi, duvarda Batlamyus haritası.
##   Batıda rehinelerin avlusu: odun kütüğü ve sivriltilmiş sopalar, mangal, nişan tahtası, rehine odalarının kapıları.
##   Güneyde saray kapısı (Halil Paşa ve muhafızlar buradan gelir).
##   Duvarların ardında: Eski Cami (1414, bitmiş), Muradiye (1436, tepede), Üç Şerefeli (1438–1447: yapımda, iskeleli
##   kubbe ve yarım kalmış üç şerefeli minare). Yeni Saray 1450'de başlar: bu manzarada yoktur.
## Ortam make_env() ile verilir: Büro'nun WorldEnvironment'ı değiştirilir (sahnede tek ortam kalsın, Bölüm 26'daki gibi).
## Bütün konumlar yereldir (seviye uzakta, Büro'dan ayrı kurulur).
##
## G32 (0.99.141): bütün çevre gerçek modellerle (assets/models/g/edirne, GModel.koy; katalog gerçek ölçüsü) ve dokulu,
## kontursuz kabuklarla (scripts/level/edirne_doku.gd: sıva, ahşap, kiremit, boyalı tavan, kafes, revzen, çini) yeniden
## kuruldu; zemin oyunun ortak zemin kitaplığıyla (zemin.gd, trakya: çim, yol aşınması, ağaç dibi, yapı dibi). Alan başına
## hep ya da hiç: alanın modellerinden biri eksikse (ya da GMODEL=0) o alan eski prosedürel kalemle kurulur (_eski_*).
## Sahne noktaları, çarpışmalar (modelle uyumlu ölçüde), interlude'un kullandığı düğümler (rod, shelf_book, notebook,
## astro/Rete/Rule, light_brazier) aynı. Kanıt ve rapor: docs/_kanit_edirne32/.

const POOL := Vector3(0.0, 0.0, 0.0)
const POOL_SIZE := Vector2(6.0, 4.0)
const RIM_H := 0.36             # havuz kenarı: basamak boyu (çıkılabilir)
const WATER_Y := 0.27
## Şehzade çınarın altında okur (yere serili halı)
const READ_SPOT := Vector3(6.1, 0.0, 4.4)
## G32: kuzeydeki iki çınar yarım metre köşklerden uzakta (13 m'lik modelin tacı köşk saçaklarına giriyordu: DÜZELTME 35)
const TREES := [Vector3(7.5, 0.0, 6.5), Vector3(-7.5, 0.0, 6.5), Vector3(8.0, 0.0, -6.0), Vector3(-8.0, 0.0, -6.0)]
## Dershâne: yükseltilmiş döşeme (0,3 m), güneye açık
const DERS := Vector3(0.0, 0.0, 14.5)
const DERS_SIZE := Vector2(9.0, 6.0)
const Kosk := preload("res://scripts/level/saray_kosk.gd")
const FLOOR_H := 0.3
const HOCA_SPOT := Vector3(0.0, FLOOR_H, 16.5)
const MEHMED_DERS := Vector3(0.7, FLOOR_H, 13.6)
const MINDER_UST := 0.05             # minder ve postun üstü, döşemeden (derste oturan bunun üstünde)
const TOLGA_DERS := Vector3(-1.3, FLOOR_H, 12.7)
## Kütüphane köşkü (doğu): batıya açık, girişi havuzdan gelen taş yolun ucunda. v0.99.17'de 5×6 m'den 7×8 m'ye
## büyüdü: doğu duvarının ortasında kafesli büyük pencere, iki yanında ayaklı usturlap ve gök küresi; masa pencerenin
## önünde, şehzade masa ile pencere arasında durur. Eskiden usturlap masanın raf tarafındaki ucundaydı ve arkadaki kitap
## destelerine karışıyordu; harita sehpası yan rafın önünü kapatıyordu.
const LIB := Vector3(16.5, 0.0, 1.0)
const LIB_SIZE := Vector2(7.0, 8.0)
const LIB_H := 3.6
const LIB_TABLE := Vector3(16.6, FLOOR_H, 1.0)
const LIB_TABLE_H := 0.72
const MEHMED_LIB := Vector3(17.6, FLOOR_H, 1.0)
const TOLGA_LIB := Vector3(15.3, FLOOR_H, 1.0)
const ASTRO_STAND := Vector3(18.5, FLOOR_H, -0.15)     # usturlabın ayaklı askısı (pencerenin güneyinde)
const ASTRO_SPOT := Vector3(18.3, FLOOR_H, 0.55)       # şehzade usturlabın yanında (Tolga'nın görüşünü kapatmadan)
const GLOBE_STAND := Vector3(18.5, FLOOR_H, 2.15)      # gök küresi (pencerenin kuzeyinde)
const SHELF_STAND := Vector3(17.3, FLOOR_H, -1.7)      # güney rafının önü (İskendernâme'ye uzanılır)
## Rehinelerin avlusu (batı)
const LOG := Vector3(-15.0, 0.0, -3.4)
const VLAD_SPOT := Vector3(-15.0, 0.0, -2.8)      # kütüğün arkasında, sopaları yontar (yüzü kütüğe)
const RADU_SPOT := Vector3(-13.6, 0.0, -2.2)
const BRAZIER := Vector3(-16.4, 0.0, -4.9)
const BUTT := Vector3(-16.5, 0.0, -12.2)      # nişan tahtası (yüzü kuzeye, Radu'ya)
const MEHMED_AVLU := Vector3(-12.2, 0.0, -2.9)
const TOLGA_AVLU := Vector3(-13.0, 0.0, -4.4)
## Kapı (güney) ve duvarlar
const GATE := Vector3(0.0, 0.0, -18.4)
const WALL_X := 22.0
const WALL_Z0 := -19.0
const WALL_Z1 := 20.5
const WALL_H := 4.6

const C_STONE := Color("d6c8ac")
const C_STONE_DARK := Color("b8a888")
const C_WOOD := Color("7a5232")
const C_WOOD_DARK := Color("4e321e")
const C_TILE := Color("a84a32")
const C_LAWN := Color("6f9a4a")
const C_PATH := Color("dccfb2")
const C_MARBLE := Color("eeeae0")
const C_LEAD := Color("6e7884")

const Zemin := preload("res://scripts/level/zemin.gd")
const ZeminSes := preload("res://scripts/ses/zemin_ses.gd")
const EdirneDoku := preload("res://scripts/level/edirne_doku.gd")

## G32: alanların modelleri (hep ya da hiç: biri eksikse alan eski kalemle kurulur)
const M_BAHCE := ["edirne_cinar", "edirne_servi", "edirne_elma_agaci", "edirne_simsir_bordur", "edirne_lale_tarhi",
	"edirne_gul_tarhi", "edirne_asma_cardagi", "edirne_tas_seki", "edirne_fiskiye", "edirne_bakir_sini",
	"edirne_sedir_yastikli", "edirne_minder", "otag_ici_hali2"]
const M_DUVAR := ["edirne_avlu_duvari", "edirne_saray_kapisi2"]
const M_DERS := ["otag_ici_buyuk_hali", "edirne_minder", "otag_ici_rahle", "edirne_hat_levhasi", "edirne_kitaplik",
	"edirne_kandillik"]
const M_KUTUP := ["edirne_kitaplik", "edirne_yazi_masasi", "edirne_gok_kuresi", "edirne_usturlap_askisi", "edirne_kandillik",
	"edirne_harita_levhasi", "edirne_kursu_mushaf", "edirne_divit_hokka", "otag_ici_sedir", "otag_ici_buyuk_hali"]
const M_AVLU := ["edirne_kutuk_tabure", "edirne_yontma_kutugu", "edirne_sopa_demeti", "edirne_ok_sadagi", "esya_nisan_hedefi",
	"otag_ici_mangal", "edirne_rehine_odalari"]
const M_UFUK := ["edirne_eski_cami", "edirne_uc_serefeli_insaat", "ev2_orta_ahsap", "ev2_kisa_ahsap", "ev2_genis_balkon", "edirne_servi"]
## Şehrin evleri: karsız, ahşap ve sıvalı iki katlılar (edirne_edirne_evi 1453 kışı için: damı karlı; burası yaz 1444)
const UFUK_EV := ["ev2_orta_ahsap", "ev2_kisa_ahsap", "ev2_genis_balkon"]

var sun: DirectionalLight3D
var rod: Node3D                 # hocanın değneği (duvarda asılı; derste Gürânî'nin elinde)
var notebook: Node3D            # şehzadenin defteri (kütüphane masasında)
var sticks: Node3D              # Vlad'ın sivrilttiği sopalar (kütüğün yanında)
var brazier_fire: Node3D        # mangal (kebap seçilince yanar)
var fountain: Node3D
var astro: Node3D               # usturlap (pencerenin yanında ayaklı askıda; şehzade halkalarını çevirir)
var shelf_book: Node3D          # raftaki İskendernâme (şehzade uzanıp alır)
var wall_shadow: Node3D         # rehine odalarının duvarı (vampir hikâyesinde yarasa gölgesi buraya düşer)
var _t := 0.0
var _jet: Array[MeshInstance3D] = []
var _tap_t := 3.0
var _map_mat: StandardMaterial3D   # kütüphanedeki Batlamyus haritası (doku arka planda çizilir, hazır olunca takılır)
## G32
var _yeni := false                 # GModel açık: yeni kalem (alan başına ayrıca modellerin hepsi var mı)
var _asinma: Dictionary = {}       # bahçe çiminin aşınma maskesi (yol, ağaç dibi, yapı dibi)
var _damla: CPUParticles3D         # büyük havuzun fıskiye suyu
var _koz: Node3D                   # mangal közü (yakılınca)
var _avlu_yeni := false


## Önden yüklenecek modeller (interlude sarayı kurmadan önce GModel.on_yukle ile ister)
static func modeller() -> Array:
	var a: Array = []
	for l: Array in [M_BAHCE, M_DUVAR, M_DERS, M_KUTUP, M_AVLU, M_UFUK]:
		for ad: String in l:
			if not a.has(ad):
				a.append(ad)
	return a


func _alan(adlar: Array) -> bool:
	if not _yeni:
		return false
	for ad: String in adlar:
		if not GModel.var_mi(ad):
			print("EDIRNE32 model yok: %s (alan eski kalemle)" % ad)
			return false
	return true


func _ready() -> void:
	_yeni = GModel.acik()
	NotebookArt.warm()
	if _yeni:
		_zemin()
	else:
		_ground()
	LoadingScreen.nabiz("edirne_zemin")
	if _alan(M_DUVAR):
		_duvarlar()
	else:
		_walls()
	LoadingScreen.nabiz("edirne_duvar")
	if _yeni:
		_havuz()
	else:
		_pool()
	if _alan(M_BAHCE):
		_bahce()
	else:
		_garden()
		_landscape()
	LoadingScreen.nabiz("edirne_bahce")
	if _alan(M_DERS):
		_dershane_yeni()
	else:
		_dershane()
	LoadingScreen.nabiz("edirne_dershane")
	if _alan(M_KUTUP) and EsyaModel.var_mi("esya_kitap") and EsyaModel.var_mi("esya_sehzade_defteri") \
			and EsyaModel.var_mi("esya_acik_kitap_kirmizi"):
		_kutuphane()
	else:
		_library()
	LoadingScreen.nabiz("edirne_kutuphane")
	if _alan(M_AVLU):
		_avlu_yeni = true
		_avlu()
	else:
		_courtyard()
	LoadingScreen.nabiz("edirne_avlu")
	if _alan(M_UFUK):
		_ufuk()
	else:
		_skyline()
	if not _asinma.is_empty():
		Zemin.asinma_uygula(_asinma)
	LoadingScreen.nabiz("edirne_ufuk")
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 150, 0)
	sun.light_color = Color("fff1d8")
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	SkyBody.attach(self, sun, false)


func _process(delta: float) -> void:
	_t += delta
	# (eski kalem) Batlamyus haritasının dokusu hazır olunca takılır; fıskiyenin üst üste damlaları iner kalkar.
	# Yeni kalemde harita modelin kendisi (edirne_harita_levhasi), fıskiye suyu parçacık: ikisi de burada güncellenmez.
	if _map_mat and _map_mat.albedo_texture == null and NotebookArt.map_ready():
		_map_mat.albedo_texture = NotebookArt.map_texture()
		_map_mat.albedo_color = Color.WHITE
	for i in _jet.size():
		_jet[i].position.y = WATER_Y + 0.55 + i * 0.22 + sin(_t * 6.0 + i * 1.3) * 0.04
	# Üç Şerefeli'nin iskelesinde ustalar çalışıyor: ara sıra uzaktan keski sesi
	_tap_t -= delta
	if _tap_t <= 0.0:
		_tap_t = randf_range(2.5, 6.0)
		if is_visible_in_tree():
			Audio.sfx("cekic", -27.0)


## 1444 yazı: açık mavi gök, ılık ışık, hafif pus (Büro'nun WorldEnvironment'ına takılır).
static func make_env() -> Environment:
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("4f86c6")
	sm.sky_horizon_color = Color("cfe0ee")
	sm.ground_horizon_color = Color("c8c4b0")
	sm.ground_bottom_color = Color("8a8670")
	sm.sun_angle_max = 8.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c8d2dc")
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.0
	e.fog_enabled = true
	e.fog_light_color = Color("dfe6ec")
	e.fog_density = 0.0028
	e.fog_sky_affect = 0.2
	e.glow_enabled = true
	e.glow_intensity = 0.35
	return e


# ---------------------------------------------------------------- zemin ve duvarlar

func _ground() -> void:
	# Bahçenin dışı: toprak ve kuru ot (duvarların ardı yürünmez; manzara için)
	var outer := Props.box(self, Vector3(1400, 0.2, 1400), Vector3(0, -0.12, 0), Color("a89a72"))
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Bahçe: çimen, katı zemin
	var lawn := Props.solid(self, Vector3(WALL_X * 2.0, 0.2, WALL_Z1 - WALL_Z0), Vector3(0, -0.1, (WALL_Z0 + WALL_Z1) * 0.5), C_LAWN)
	lawn.get_child(0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lawn.set_meta("adim", "grass")
	# Yollar: havuzdan dört yöne taş döşeme
	for p: Array in [[Vector3(0, 0.005, 8.0), Vector3(2.0, 0.02, 9.0)], [Vector3(0, 0.005, -11.0), Vector3(2.0, 0.02, 15.0)],
			[Vector3(8.5, 0.005, 1.0), Vector3(11.0, 0.02, 2.0)], [Vector3(-8.5, 0.005, -1.0), Vector3(11.0, 0.02, 2.0)],
			[Vector3(0, 0.004, 0), Vector3(POOL_SIZE.x + 3.0, 0.02, POOL_SIZE.y + 3.0)]]:
		var b := Props.box(self, p[1], p[0], C_PATH)
		Props.set_pattern(b, C_PATH, "flagstone")
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _walls() -> void:
	var x0 := -WALL_X
	var x1 := WALL_X
	var segs := [
		[Vector3(x1 - x0 + 1.6, WALL_H, 0.8), Vector3(0, WALL_H * 0.5, WALL_Z1)],                 # kuzey
		[Vector3(0.8, WALL_H, WALL_Z1 - WALL_Z0), Vector3(x0, WALL_H * 0.5, (WALL_Z0 + WALL_Z1) * 0.5)],   # batı
		[Vector3(0.8, WALL_H, WALL_Z1 - WALL_Z0), Vector3(x1, WALL_H * 0.5, (WALL_Z0 + WALL_Z1) * 0.5)],   # doğu
		[Vector3(x1 - 2.2 + 0.8, WALL_H, 0.8), Vector3((x1 + 2.2) * 0.5 + 0.2, WALL_H * 0.5, WALL_Z0)],     # güney, kapının doğusu
		[Vector3(x1 - 2.2 + 0.8, WALL_H, 0.8), Vector3(-(x1 + 2.2) * 0.5 - 0.2, WALL_H * 0.5, WALL_Z0)],    # güney, kapının batısı
	]
	for sg: Array in segs:
		var w := Props.solid(self, sg[0], sg[1], C_STONE)
		Props.set_pattern(w, C_STONE, "ashlar")
		w.set_meta("no_climb", true)
		# Duvar başlığı: kiremit sırtı
		var top: Vector3 = sg[1]
		var sz: Vector3 = sg[0]
		Props.box(self, Vector3(sz.x + 0.2, 0.25, sz.z + 0.2), Vector3(top.x, WALL_H + 0.12, top.z), C_TILE)
	# Kapı: kemerli, kalın ahşap iki kanat (kapalı; Halil ile muhafızlar içeriden açılmış gibi gelir)
	var g := GATE
	var arch := Props.box(self, Vector3(5.6, WALL_H + 1.6, 1.2), g + Vector3(0, (WALL_H + 1.6) * 0.5, -0.4), C_STONE_DARK)
	Props.set_pattern(arch, C_STONE_DARK, "ashlar")
	# Kapı kemerin önünde: iki kanat, üstte sivri kemerli alınlık, çivi sıraları
	var door := Props.solid(self, Vector3(3.6, 3.4, 0.25), g + Vector3(0, 1.7, 0.35), C_WOOD_DARK)
	door.set_meta("no_climb", true)
	Props.set_pattern(door, C_WOOD_DARK, "wood")
	Props.box(self, Vector3(0.06, 3.4, 0.27), g + Vector3(0, 1.7, 0.35), Color("2a1a10"))
	Props.prism(self, Vector3(3.6, 1.0, 0.24), g + Vector3(0, 3.9, 0.3), C_STONE_DARK.darkened(0.15))
	for row in 3:
		for k in 6:
			Props.ball(self, 0.05, g + Vector3(-1.4 + k * 0.56, 0.8 + row * 0.9, 0.49), Color("8a7a5a"), Vector3.ONE, 5)


# ---------------------------------------------------------------- havuz ve bahçe

func _pool() -> void:
	var p := POOL
	var hx := POOL_SIZE.x * 0.5
	var hz := POOL_SIZE.y * 0.5
	# Dip: katı (içinde yürünür, su baldıra kadar), kenarlar alçak basamak
	Props.solid(self, Vector3(POOL_SIZE.x, 0.1, POOL_SIZE.y), p + Vector3(0, -0.05, 0), Color("6a8a8a"))
	for s: Array in [[Vector3(POOL_SIZE.x + 0.7, RIM_H, 0.35), Vector3(0, RIM_H * 0.5, hz + 0.17)],
			[Vector3(POOL_SIZE.x + 0.7, RIM_H, 0.35), Vector3(0, RIM_H * 0.5, -hz - 0.17)],
			[Vector3(0.35, RIM_H, POOL_SIZE.y), Vector3(hx + 0.17, RIM_H * 0.5, 0)],
			[Vector3(0.35, RIM_H, POOL_SIZE.y), Vector3(-hx - 0.17, RIM_H * 0.5, 0)]]:
		var r := Props.solid(self, s[0], p + (s[1] as Vector3), C_MARBLE)
		Props.set_pattern(r, C_MARBLE, "marble")
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = POOL_SIZE
	water.mesh = pm
	water.position = p + Vector3(0, WATER_Y, 0)
	var wm := CityPanorama.water_mat().duplicate() as StandardMaterial3D
	wm.albedo_color = Color("2e6f88")
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.albedo_color.a = 0.82
	water.material_override = wm
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	# Fıskiye: ortada küçük mermer kâse ve yükselen su
	fountain = Node3D.new()
	fountain.position = p
	add_child(fountain)
	Props.cyl(fountain, 0.18, 0.6, Vector3(0, 0.3, 0), C_MARBLE, Vector3.ZERO, 8)
	Props.cyl(fountain, 0.45, 0.12, Vector3(0, 0.62, 0), C_MARBLE, Vector3.ZERO, 10, 0.55)
	var jm := StandardMaterial3D.new()
	jm.albedo_color = Color(0.85, 0.95, 1.0, 0.55)
	jm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	jm.emission_enabled = true
	jm.emission = Color("cfefff")
	jm.emission_energy_multiplier = 0.3
	for i in 4:
		var d := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.07 - i * 0.012
		sm.height = sm.radius * 3.0
		d.mesh = sm
		d.material_override = jm
		d.position = Vector3(0, WATER_Y + 0.55 + i * 0.22, 0)
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fountain.add_child(d)
		_jet.append(d)


func _garden() -> void:
	# Çınarlar: büyük, gölgeli (şehzadenin okuduğu yer birinin altında)
	var xs: Array = []
	for tp: Vector3 in TREES:
		xs.append(Transform3D(Basis().scaled(Vector3(1.55, 1.7, 1.55)), tp))
	Scenery.scatter(self, Scenery.plane_tree_mesh(), xs, [], Scenery._vc_mat())
	for tp: Vector3 in TREES:
		Props.solid(self, Vector3(0.8, 4.0, 0.8), tp + Vector3(0, 2.0, 0), Color.WHITE).get_child(0).visible = false
	# Okuma halısı ve minder (çınarın altında)
	var rp := READ_SPOT
	Props.box(self, Vector3(1.8, 0.02, 1.3), rp + Vector3(0, 0.011, 0), Color("d8b040"))
	Props.box(self, Vector3(1.6, 0.025, 1.1), rp + Vector3(0, 0.013, 0), Color("8a1c24"))
	Props.box(self, Vector3(0.5, 0.18, 0.4), rp + Vector3(0.75, 0.09, 0.45), Color("2a3a6a"))
	# Gül tarhları (güney duvarı boyunca): oval tümsekte gül çalıları; serviler duvar boyunca
	var rng := RandomNumberGenerator.new()
	rng.seed = 1444
	var rd := Dressing.new(1444)
	for side: float in [-1.0, 1.0]:
		for k in 5:
			var bed := Vector3(side * (4.2 + k * 3.3), 0.0, -14.5)
			if absf(bed.x) > WALL_X - 2.0:
				continue
			_flower_bed(rd, rng, bed, Vector2(2.5, 1.3), [Color("c8263a"), Color("e86a8a"), Color("f0d0d8")], false)
	rd.build(self)
	var cy: Array = []
	for k in 9:
		var ez := -16.0 + k * 4.4
		# Kütüphane köşkünün arkasındakiler çatının içinden çıkıyordu
		if ez > LIB.z - LIB_SIZE.y * 0.5 - 1.5 and ez < LIB.z + LIB_SIZE.y * 0.5 + 1.5:
			continue
		cy.append(Transform3D(Basis().scaled(Vector3.ONE * 0.95), Vector3(WALL_X - 1.6, 0, ez)))
	for k in 9:
		cy.append(Transform3D(Basis().scaled(Vector3.ONE * 0.95), Vector3(-WALL_X + 1.6, 0, 6.0 + k * 1.6)))
	Scenery.scatter(self, Scenery.cypress_slim_mesh(), cy, [], Scenery._vc_mat())


## Bahçe peyzajı (v0.99.13): yürüyüş çizgilerinin (şehzadenin, Halil'in, kaçışın) dışında kalan köşelerde taş kenarlı
## lale tarhları, meyveli nar ve elma ağaçları, asma çardağı ve altında sedir; yolların kenarında alçak şimşir
## bordürler (geçiş yerlerinde açık), havuza bakan taş sekiler. Eskiden düz çimen, dört çınar ve birkaç gül tarhıydı.
func _landscape() -> void:
	var d := Dressing.new(1444)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1445
	var leaf := Color("4a7a34")
	# Lale tarhları: taş kenarlı oval tümsekler; laleler dağınık, renkler öbek öbek (eskiden dikdörtgen kasada ızgara
	# gibi diziliydi: "kare kare")
	var cols := [Color("c8263a"), Color("e8c040"), Color("8a3a8a"), Color("e86a3a"), Color("f0e8d8")]
	for bed: Array in [[Vector3(15.5, 0, 12.0), Vector2(4.0, 1.8)], [Vector3(15.0, 0, 15.6), Vector2(3.6, 1.7)],
			[Vector3(-7.5, 0, -9.0), Vector2(3.2, 1.6)], [Vector3(-7.2, 0, -12.1), Vector2(3.0, 1.5)], [Vector3(13.0, 0, -9.5), Vector2(3.6, 1.6)]]:
		_flower_bed(d, rng, bed[0], bed[1], cols, true)
	# Meyve ağaçları: nar (kırmızı), elma (kırmızı/yeşil)
	for tr: Array in [[Vector3(18.5, 0, 9.5), Color("b8202e")], [Vector3(11.5, 0, 17.2), Color("b8202e")], [Vector3(-11.0, 0, 17.0), Color("d84a2a")],
			[Vector3(-16.5, 0, 10.0), Color("9ac040")], [Vector3(17.5, 0, -13.0), Color("b8202e")], [Vector3(9.5, 0, -15.0), Color("d84a2a")],
			[Vector3(-8.0, 0, -16.0), Color("9ac040")]]:
		var tp: Vector3 = tr[0]
		d.cyl(0.11, 1.7, tp + Vector3(0, 0.85, 0), Color("5a3e26"), Vector3.ZERO, 6, 0.7)
		for k in 5:
			d.ball(rng.randf_range(0.55, 0.8), tp + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(1.8, 2.5), rng.randf_range(-0.6, 0.6)),
				leaf.darkened(rng.randf() * 0.25), Vector3(1, 0.85, 1), 12)
		for k in 14:
			var a := rng.randf() * TAU
			d.ball(0.075, tp + Vector3(cos(a) * 0.98, rng.randf_range(1.7, 2.6), sin(a) * 0.98), tr[1], Vector3.ONE, 5)
		Props.solid(self, Vector3(0.3, 2.0, 0.3), tp + Vector3(0, 1.0, 0), Color.WHITE).get_child(0).visible = false
	# Asma çardağı: dört direk, kafes, yaprak örtüsü, salkımlar; altında minderli sedir ve bakır sini
	var pg := Vector3(-14.0, 0, 14.0)
	for sx: float in [-1.4, 1.4]:
		for sz: float in [-1.0, 1.0]:
			d.cyl(0.07, 2.4, pg + Vector3(sx, 1.2, sz), C_WOOD, Vector3.ZERO, 6)
	for sz: float in [-1.0, 1.0]:
		d.box(Vector3(3.2, 0.1, 0.1), pg + Vector3(0, 2.42, sz), C_WOOD_DARK)
	for k in 7:
		d.box(Vector3(0.06, 0.06, 2.4), pg + Vector3(-1.5 + k * 0.5, 2.5, 0), C_WOOD)
	for k in 16:
		d.ball(rng.randf_range(0.35, 0.55), pg + Vector3(rng.randf_range(-1.5, 1.5), 2.62 + rng.randf_range(0.0, 0.15), rng.randf_range(-1.1, 1.1)),
			leaf.darkened(rng.randf() * 0.2), Vector3(1.2, 0.45, 1.2), 7)
	for k in 7:
		var gp := pg + Vector3(rng.randf_range(-1.3, 1.3), 2.36, rng.randf_range(-0.9, 0.9))
		for q in 6:
			d.ball(0.034, gp + Vector3(rng.randf_range(-0.04, 0.04), -q * 0.035, rng.randf_range(-0.04, 0.04)), Color("5a2a5a"), Vector3.ONE, 4)
	d.box(Vector3(2.4, 0.4, 0.7), pg + Vector3(0, 0.2, 0.7), C_WOOD_DARK)
	d.box(Vector3(2.4, 0.1, 0.7), pg + Vector3(0, 0.45, 0.7), Color("a8262f"))
	for k in 3:
		d.box(Vector3(0.5, 0.35, 0.14), pg + Vector3(-0.8 + k * 0.8, 0.66, 0.98), Color("d8b040"), Vector3(-12, 0, 0))
	d.cyl(0.28, 0.32, pg + Vector3(0, 0.16, -0.25), C_WOOD, Vector3.ZERO, 8)
	d.cyl(0.32, 0.03, pg + Vector3(0, 0.33, -0.25), Color("b87333"), Vector3.ZERO, 12)
	d.cyl(0.06, 0.2, pg + Vector3(0.1, 0.44, -0.25), Color("b87333"), Vector3.ZERO, 8, 0.6)
	for k in 2:
		d.cyl(0.035, 0.05, pg + Vector3(-0.12 + k * 0.08, 0.37, -0.3), Color("b87333"), Vector3.ZERO, 8, 1.2)
	Props.solid(self, Vector3(3.0, 0.6, 1.0), pg + Vector3(0, 0.3, 0.5), Color.WHITE).get_child(0).visible = false
	# Şimşir bordürler: yolların kenarında, geçiş yerleri açık. Gövde iç içe geçmiş yuvarlak öbeklerden: yanları ve
	# tepesi yumuşak dalgalı, uçları yuvarlak (eskiden düz kutu ve tepesinde top sırasıydı)
	var hedge := Color("2f5a2a")
	for hs: Array in [[Vector3(1.25, 0, 7.65), Vector3(0.42, 0.5, 5.3)], [Vector3(-1.25, 0, 7.65), Vector3(0.42, 0.5, 5.3)],
			[Vector3(-1.25, 0, -8.5), Vector3(0.42, 0.5, 7.0)], [Vector3(1.25, 0, -8.0), Vector3(0.42, 0.5, 6.0)],
			[Vector3(7.5, 0, 2.25), Vector3(4.0, 0.5, 0.42)], [Vector3(7.0, 0, -0.25), Vector3(3.0, 0.5, 0.42)],
			[Vector3(-8.25, 0, 0.25), Vector3(5.5, 0.5, 0.42)], [Vector3(-7.5, 0, -2.25), Vector3(5.0, 0.5, 0.42)]]:
		var hc: Vector3 = hs[0]
		var hz: Vector3 = hs[1]
		var ln := maxf(hz.x, hz.z)
		var dir := Vector3(1, 0, 0) if hz.x > hz.z else Vector3(0, 0, 1)
		var perp := Vector3(dir.z, 0, dir.x)
		var n := int((ln - 0.4) / 0.17)
		for k in n + 1:
			var p := hc + dir * (-ln * 0.5 + 0.22 + k * (ln - 0.44) / n)
			var r := rng.randf_range(0.25, 0.29)
			var scl := dir * 1.15 + perp * 0.82 + Vector3(0, 1.0, 0)
			d.ball(r, p + perp * rng.randf_range(-0.02, 0.02) + Vector3(0, 0.24 + rng.randf_range(-0.015, 0.02), 0),
				hedge.lightened(rng.randf() * 0.07), scl, 10)
			if k % 2 == 0:
				d.ball(rng.randf_range(0.13, 0.17), p + perp * rng.randf_range(-0.06, 0.06) + Vector3(0, 0.43, 0),
					hedge.lightened(0.05 + rng.randf() * 0.07), Vector3(1.2, 0.8, 1.2), 8)
		var hb := Props.solid(self, hz, hc + Vector3(0, hz.y * 0.5, 0), Color.WHITE)
		hb.get_child(0).visible = false
		hb.set_meta("no_climb", true)
	# Taş sekiler: havuza bakan iki sıra
	for bx: float in [-7.8, 7.8]:
		var bp := Vector3(bx, 0, -5.6)
		d.box(Vector3(1.6, 0.08, 0.5), bp + Vector3(0, 0.44, 0), C_MARBLE)
		for sxx: float in [-0.6, 0.6]:
			d.box(Vector3(0.18, 0.4, 0.4), bp + Vector3(sxx, 0.2, 0), C_STONE)
	d.build(self)


## Çiçek tarhı: yassı taşlardan oval kenar, ortası alçak toprak tümseği. tulips: dağınık laleler (renkler öbek öbek,
## boyları farklı, yanlarında yaprak); değilse gül çalıları (yaprak öbekleri, üstünde açmış güller).
func _flower_bed(d: Dressing, rng: RandomNumberGenerator, c: Vector3, sz: Vector2, cols: Array, tulips: bool) -> void:
	var a := sz.x * 0.5
	var b := sz.y * 0.5
	var n := int(PI * (a + b) / 0.17)
	for k in n:
		var t := TAU * k / n
		var p := c + Vector3(cos(t) * (a + 0.1), 0.05, sin(t) * (b + 0.1))
		d.ball(rng.randf_range(0.09, 0.12), p, C_STONE.darkened(rng.randf() * 0.12), Vector3(1.2, 0.55, 1.2), 6)
	d.ball(1.0, c + Vector3(0, 0.0, 0), Color("5a4630"), Vector3(a, 0.16, b), 16)
	var mound := func(x: float, z: float) -> float:
		return 0.16 * sqrt(maxf(0.0, 1.0 - pow(x / a, 2.0) - pow(z / b, 2.0)))
	if tulips:
		var count := int(PI * a * b / 0.05)
		for k in count:
			var rr := sqrt(rng.randf()) * 0.9
			var t := rng.randf() * TAU
			var x := cos(t) * rr * a
			var z := sin(t) * rr * b
			var tp := c + Vector3(x, mound.call(x, z) - 0.01, z)
			var h := rng.randf_range(0.2, 0.36)
			var col: Color = cols[int(floor((x * 1.1 + z * 0.6 + 7.0) / 0.55)) % cols.size()]
			if rng.randf() < 0.12:
				col = cols[rng.randi() % cols.size()]
			d.cyl(0.008, h, tp + Vector3(0, h * 0.5, 0), Color("4a7a3a"), Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)), 4)
			d.cyl(0.032, 0.07, tp + Vector3(0, h + 0.03, 0), col, Vector3.ZERO, 6, 1.35)
			if k % 2 == 0:
				d.box(Vector3(0.025, 0.14, 0.05), tp + Vector3(0.02, 0.07, 0), Color("4a8a3a"), Vector3(0, rng.randf() * 180.0, 20))
	else:
		var bushes := maxi(2, int(sz.x / 0.75))
		for k in bushes:
			var x := -a + 0.45 + k * (sz.x - 0.9) / maxf(1.0, bushes - 1) + rng.randf_range(-0.08, 0.08)
			var z := rng.randf_range(-0.12, 0.12) * b
			var bp := c + Vector3(x, mound.call(x, z), z)
			for q in 4:
				d.ball(rng.randf_range(0.2, 0.26), bp + Vector3(rng.randf_range(-0.14, 0.14), 0.2 + rng.randf_range(0.0, 0.1), rng.randf_range(-0.12, 0.12)),
					Color("3a6a2e").lightened(rng.randf() * 0.1), Vector3(1, 0.85, 1), 8)
			for f in 7:
				var fa := rng.randf() * TAU
				d.ball(0.055, bp + Vector3(cos(fa) * 0.24, rng.randf_range(0.25, 0.46), sin(fa) * 0.2), cols[f % cols.size()], Vector3.ONE, 6)


# ---------------------------------------------------------------- Dershâne

func _dershane() -> void:
	var c := DERS
	var hx := DERS_SIZE.x * 0.5
	var hz := DERS_SIZE.y * 0.5
	var fl := Props.solid(self, Vector3(DERS_SIZE.x, FLOOR_H, DERS_SIZE.y), c + Vector3(0, FLOOR_H * 0.5, 0), C_WOOD)
	Props.set_pattern(fl, C_WOOD, "wood")
	# Arka ve yan duvarlar (güney açık), sütunlar, saçaklı kiremit çatı
	var back := Props.solid(self, Vector3(DERS_SIZE.x, 3.2, 0.3), c + Vector3(0, FLOOR_H + 1.6, hz - 0.15), Color("efe6d2"))
	Props.set_pattern(back, Color("efe6d2"), "plaster")
	for s: float in [-1.0, 1.0]:
		var sw := Props.solid(self, Vector3(0.3, 3.2, DERS_SIZE.y * 0.55), c + Vector3(s * (hx - 0.15), FLOOR_H + 1.6, hz * 0.45), Color("efe6d2"))
		Props.set_pattern(sw, Color("efe6d2"), "plaster")
		Props.solid(self, Vector3(0.28, 3.2, 0.28), c + Vector3(s * (hx - 0.2), FLOOR_H + 1.6, -hz + 0.2), C_WOOD_DARK)
		Props.solid(self, Vector3(0.24, 3.2, 0.24), c + Vector3(s * 1.6, FLOOR_H + 1.6, -hz + 0.2), C_WOOD_DARK)
	Props.box(self, Vector3(DERS_SIZE.x + 1.6, 0.3, DERS_SIZE.y + 1.6), c + Vector3(0, FLOOR_H + 3.3, 0), C_WOOD_DARK)
	var roof := Props.prism(self, Vector3(DERS_SIZE.x + 2.0, 1.4, DERS_SIZE.y + 2.0), c + Vector3(0, FLOOR_H + 4.15, 0), C_TILE)
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Basamak (güney): döşemeye çıkış
	Props.solid(self, Vector3(2.4, FLOOR_H * 0.5, 0.5), c + Vector3(0, FLOOR_H * 0.25, -hz - 0.25), C_STONE)
	# Halı, minderler, rahleler
	Props.box(self, Vector3(6.6, 0.02, 4.2), c + Vector3(0, FLOOR_H + 0.011, 0.2), Color("d8b040"))
	Props.box(self, Vector3(6.2, 0.024, 3.8), c + Vector3(0, FLOOR_H + 0.013, 0.2), Color("7a1c22"))
	Props.box(self, Vector3(1.0, 0.04, 0.8), HOCA_SPOT + Vector3(0, 0.03, 0.1), Color("2a4a3a"))       # hocanın postu
	Props.box(self, Vector3(0.7, 0.04, 0.6), MEHMED_DERS + Vector3(0, 0.03, 0.0), Color("c8323a"))
	# Misafir minderi (Tolga derste oturur)
	Props.box(self, Vector3(0.7, 0.04, 0.6), TOLGA_DERS + Vector3(0, 0.03, 0.0), Color("2a5a7a"))
	for rx in [0.7, -1.3]:
		_rahle(Vector3(rx, FLOOR_H, 14.6), 0.0)
	# Avlunun taşından köşkün içine vuran gün ışığı (gölgesiz): hoca kapkara leke gibi oturuyordu
	var avlu_isigi := OmniLight3D.new()
	avlu_isigi.name = "AvluIsigi"
	avlu_isigi.light_color = Color("fff0d8")
	avlu_isigi.light_energy = 0.7
	avlu_isigi.omni_range = 4.6
	avlu_isigi.position = HOCA_SPOT + Vector3(0.5, 1.7, -2.6)
	add_child(avlu_isigi)
	_rahle(HOCA_SPOT + Vector3(0, 0, -0.95), PI)        # 0.99.140: bağdaşta modelin dizleri öne uzun (rahle kucağından geçiyordu)
	# İçeride: İznik çinisi kuşak (beyaz zeminde lacivert, firuze kenar), kafesli pencereler, boyalı tavan, köşede
	# kitaplık, tavandan kandil (eskiden çıplak sıva duvarlar, boş oda)
	var dd := Dressing.new(1443)
	var tile_runs := [[Vector3(0, 0, hz - 0.31), Vector3(DERS_SIZE.x - 0.7, 0, 0)],
		[Vector3(-hx + 0.31, 0, hz * 0.45 + 0.05), Vector3(0, 0, DERS_SIZE.y * 0.55 - 0.5)],
		[Vector3(hx - 0.31, 0, hz * 0.45 + 0.05), Vector3(0, 0, DERS_SIZE.y * 0.55 - 0.5)]]
	for run: Array in tile_runs:
		var mid: Vector3 = c + (run[0] as Vector3)
		var span: Vector3 = run[1]
		var along := span.normalized()
		var ln := span.length()
		var thin := Vector3(0.02, 0.0, 0.02) - along * 0.02
		dd.box(Vector3(maxf(span.x, thin.x), 0.9, maxf(span.z, thin.z)), mid + Vector3(0, FLOOR_H + 0.75, 0), Color("eef2f0"))
		dd.box(Vector3(maxf(span.x, thin.x) + 0.002, 0.08, maxf(span.z, thin.z) + 0.002), mid + Vector3(0, FLOOR_H + 1.22, 0), Color("2a8a8a"))
		var nt := int(ln / 0.3)
		for k in nt:
			var tp := mid + along * (-ln * 0.5 + 0.15 + k * 0.3) + Vector3(0, FLOOR_H + 0.75, 0)
			var face := Vector3(-along.z, 0, along.x) * 0.012
			if run[0].z > hz - 0.5:
				face = Vector3(0, 0, -0.012)
			elif run[0].x < 0.0:
				face = Vector3(0.012, 0, 0)
			else:
				face = Vector3(-0.012, 0, 0)
			var tsz := Vector3(0.16, 0.16, 0.004) if absf(along.x) > 0.5 else Vector3(0.004, 0.16, 0.16)
			dd.box(tsz, tp + face, Color("2a4a9a"), Vector3(0, 0, 45) if absf(along.x) > 0.5 else Vector3(45, 0, 0))
			dd.box(tsz * Vector3(0.45, 0.45, 1.0) if absf(along.x) > 0.5 else tsz * Vector3(1.0, 0.45, 0.45), tp + face * 1.4, Color("c8323a"))
			dd.box(tsz * Vector3(0.5, 0.5, 1.0) if absf(along.x) > 0.5 else tsz * Vector3(1.0, 0.5, 0.5), tp + face * 1.2 + Vector3(0, 0.3, 0), Color("2a8a8a"),
				Vector3(0, 0, 45) if absf(along.x) > 0.5 else Vector3(45, 0, 0))
	for sgn: float in [-1.0, 1.0]:
		var wc := c + Vector3(sgn * (hx - 0.29), FLOOR_H + 2.0, hz * 0.45)
		dd.box(Vector3(0.03, 0.9, 0.8), wc, Color("cfe2ee"))
		for k in 5:
			dd.box(Vector3(0.035, 0.9, 0.025), wc + Vector3(0, 0, -0.36 + k * 0.18), C_WOOD_DARK, Vector3(k * 9.0 - 18.0, 0, 0))
			dd.box(Vector3(0.035, 0.025, 0.8), wc + Vector3(0, -0.36 + k * 0.18, 0), C_WOOD_DARK)
		dd.box(Vector3(0.06, 1.0, 0.9), wc + Vector3(sgn * 0.01, 0, 0), C_WOOD_DARK)
	dd.box(Vector3(DERS_SIZE.x - 0.4, 0.03, DERS_SIZE.y - 0.2), c + Vector3(0, FLOOR_H + 3.13, 0.0), Color("1c2a4e"))
	for gx in range(-6, 7):
		for gz in range(-4, 5):
			dd.box(Vector3(0.07, 0.01, 0.07), c + Vector3(gx * 0.6, FLOOR_H + 3.11, gz * 0.6), Color("d8b040"), Vector3(0, 45, 0))
	var bk := c + Vector3(-hx + 0.75, FLOOR_H, hz - 0.55)
	dd.box(Vector3(1.0, 1.5, 0.4), bk + Vector3(0, 0.75, 0), C_WOOD_DARK)
	var brng := RandomNumberGenerator.new()
	brng.seed = 1443
	for row in 3:
		dd.box(Vector3(0.96, 0.03, 0.38), bk + Vector3(0, 0.35 + row * 0.42, -0.02), C_WOOD)
		var bx := -0.38
		while bx < 0.38:
			var bh := brng.randf_range(0.05, 0.09)
			for k in brng.randi_range(1, 4):
				dd.box(Vector3(0.24, bh, 0.28), bk + Vector3(bx, 0.37 + row * 0.42 + bh * (k + 0.5), -0.04),
					[Color("7a1c22"), Color("2a3a6a"), Color("3a5a3a"), Color("6a4a2c")][brng.randi() % 4])
			bx += 0.27
	dd.build(self)
	var lamp := c + Vector3(0, FLOOR_H + 2.5, 0.4)
	Props.cyl(self, 0.008, 0.6, lamp + Vector3(0, 0.33, 0), Color("8a6a2a"), Vector3.ZERO, 4)
	Props.ring(self, 0.24, 0.27, lamp, Color("c49a45"))
	for k in 5:
		var a := TAU * k / 5.0
		Props.ball(self, 0.04, lamp + Vector3(cos(a) * 0.255, -0.05, sin(a) * 0.255), Color("f0d890"), Vector3(1, 1.3, 1), 8, 1.4)
	# Duvarda: hat levhası, raf ve değnek (II. Murad'ın hocaya verdiği; rivayet)
	Props.box(self, Vector3(2.2, 0.7, 0.05), c + Vector3(0, FLOOR_H + 2.3, hz - 0.33), Color("1e3a30"))
	preload("res://scripts/level/el_yazi.gd").tabela(self, "RABBİ ZİDNÎ İLMÂ", c + Vector3(0, FLOOR_H + 2.3, hz - 0.36), 26, Color("e8d090"), Vector3(0, 180, 0), 2.0)
	rod = Node3D.new()
	rod.position = c + Vector3(2.4, FLOOR_H + 1.72, hz - 0.37)
	rod.rotation_degrees = Vector3(0, 0, 90)      # yatay (eğik ince çubuk havada duruyor sanılıyordu)
	add_child(rod)
	Kosk.degnek(rod)
	Kosk.degnek_askisi(self, rod.position, c.z + hz - 0.3)


## Rahle: X biçimli alçak kitap sehpası, üstünde açık kitap.
func _rahle(at: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	add_child(n)
	Props.box(n, Vector3(0.42, 0.03, 0.34), Vector3(0, 0.3, 0), C_WOOD, Vector3(-28, 0, 0))
	Props.box(n, Vector3(0.04, 0.32, 0.04), Vector3(-0.17, 0.16, 0.06), C_WOOD_DARK, Vector3(0, 0, 12))
	Props.box(n, Vector3(0.04, 0.32, 0.04), Vector3(0.17, 0.16, 0.06), C_WOOD_DARK, Vector3(0, 0, -12))
	Props.box(n, Vector3(0.36, 0.02, 0.26), Vector3(0, 0.33, -0.01), Color("efe6cf"), Vector3(-28, 0, 0))
	Props.box(n, Vector3(0.012, 0.025, 0.27), Vector3(0, 0.335, -0.01), Color("7a1c22"), Vector3(-28, 0, 0))


# ---------------------------------------------------------------- kütüphane köşkü

func _library() -> void:
	var c := LIB
	var hx := LIB_SIZE.x * 0.5
	var hz := LIB_SIZE.y * 0.5
	var x0 := c.x - hx          # açık batı kenarı
	var xe := c.x + hx - 0.3    # doğu duvarının iç yüzü
	var zs := c.z - hz + 0.3    # güney duvarının iç yüzü
	var zn := c.z + hz - 0.3    # kuzey duvarının iç yüzü
	var fy := FLOOR_H
	var d := Dressing.new(1432)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1432
	var cloth := [Color("7a1c22"), Color("2a3a6a"), Color("3a5a3a"), Color("6a4a2c"), Color("8a6a2a"), Color("4a2a3a"), Color("9a7a4a")]
	var fl := Props.solid(self, Vector3(LIB_SIZE.x, FLOOR_H, LIB_SIZE.y), c + Vector3(0, FLOOR_H * 0.5, 0), C_WOOD)
	Props.set_pattern(fl, C_WOOD, "wood")
	# Giriş basamağı: havuzdan gelen taş yolun ucunda
	Props.solid(self, Vector3(0.5, FLOOR_H * 0.5, 3.0), Vector3(x0 - 0.25, FLOOR_H * 0.25, c.z), C_STONE)
	# Duvarlar (doğu, kuzey, güney), köşe dikmeleri, saçak ve kiremit çatı
	var back := Props.solid(self, Vector3(0.3, LIB_H, LIB_SIZE.y), Vector3(xe + 0.15, fy + LIB_H * 0.5, c.z), Color("efe6d2"))
	Props.set_pattern(back, Color("efe6d2"), "plaster")
	for s: float in [-1.0, 1.0]:
		var sw := Props.solid(self, Vector3(LIB_SIZE.x, LIB_H, 0.3), c + Vector3(0, fy + LIB_H * 0.5, s * (hz - 0.15)), Color("efe6d2"))
		Props.set_pattern(sw, Color("efe6d2"), "plaster")
		Props.solid(self, Vector3(0.3, LIB_H, 0.3), c + Vector3(-hx + 0.15, fy + LIB_H * 0.5, s * (hz - 0.15)), C_WOOD_DARK)
	Props.box(self, Vector3(LIB_SIZE.x + 1.4, 0.3, LIB_SIZE.y + 1.4), c + Vector3(0, fy + LIB_H + 0.1, 0), C_WOOD_DARK)
	Props.prism(self, Vector3(LIB_SIZE.x + 1.8, 1.4, LIB_SIZE.y + 1.8), c + Vector3(0, fy + LIB_H + 0.95, 0), C_TILE, Vector3(0, 90, 0))
	# Açık cephenin üstünde ahşap kiriş ve altın çizgi
	d.box(Vector3(0.2, 0.3, LIB_SIZE.y), Vector3(x0 + 0.1, fy + LIB_H - 0.15, c.z), C_WOOD_DARK)
	d.box(Vector3(0.02, 0.04, LIB_SIZE.y - 0.4), Vector3(x0 - 0.005, fy + LIB_H - 0.2, c.z), Color("d8b040"))
	# Boyalı tavan: lacivert zemin, altın yıldızlar, ortada madalyon (kalem işi)
	d.box(Vector3(LIB_SIZE.x - 0.3, 0.03, LIB_SIZE.y - 0.6), c + Vector3(0, fy + LIB_H - 0.04, 0), Color("1c2a4e"))
	for gx in range(-5, 6):
		for gz in range(-6, 7):
			d.box(Vector3(0.07, 0.01, 0.07), c + Vector3(gx * 0.6, fy + LIB_H - 0.06, gz * 0.6), Color("d8b040"), Vector3(0, 45, 0))
	Props.ring(self, 0.62, 0.72, c + Vector3(0, fy + LIB_H - 0.065, 0), Color("d8b040"))
	Props.ring(self, 0.3, 0.38, c + Vector3(0, fy + LIB_H - 0.065, 0), Color("a8262f"))
	# Raflar: tavana yakın kitap dolapları. Güney ve kuzey duvarları boydan boya; doğu duvarında iki köşe dolabı,
	# ortası pencereye açık. Kitaplar dönemin usulünce yatık, üst üste (ciltler dikine dizilmezdi).
	var east_a := zs + 1.55
	var east_b := zn - 1.55
	_bookcase(d, Vector3(xe, fy, (zs + east_a) * 0.5), east_a - zs, Vector3(0, 0, 1), Vector3(-1, 0, 0), 2.95, 5, rng, cloth)
	_bookcase(d, Vector3(xe, fy, (east_b + zn) * 0.5), zn - east_b, Vector3(0, 0, 1), Vector3(-1, 0, 0), 2.95, 5, rng, cloth)
	var side_x0 := x0 + 1.9
	var side_x1 := xe - 0.45
	var shelf_x := SHELF_STAND.x
	_bookcase(d, Vector3((side_x0 + side_x1) * 0.5, fy, zs), side_x1 - side_x0, Vector3(1, 0, 0), Vector3(0, 0, 1), 2.8, 5, rng, cloth,
		[1, shelf_x - 0.25, shelf_x + 0.25])
	_bookcase(d, Vector3((side_x0 + side_x1) * 0.5, fy, zn), side_x1 - side_x0, Vector3(1, 0, 0), Vector3(0, 0, -1), 2.8, 5, rng, cloth)
	# Raftaki İskendernâme: güney dolabının ikinci rafında, kırmızı meşin cilt (şehzade uzanıp alır)
	var pitch := (2.8 - 0.3) / 5.0
	shelf_book = Node3D.new()
	shelf_book.position = Vector3(shelf_x, fy + 0.12 + pitch + 0.035 + 0.045, zs + 0.24)
	add_child(shelf_book)
	Props.box(shelf_book, Vector3(0.28, 0.09, 0.34), Vector3.ZERO, Color("8a1c24"))
	Props.box(shelf_book, Vector3(0.24, 0.07, 0.005), Vector3(0, 0, 0.171), Color("d8b040"))
	# Revzenler: yan duvarlarda dolapların üstünde, girişe yakın düz duvarda alçakta renkli camlı yuvarlak pencereler
	for s: float in [-1.0, 1.0]:
		var wz := c.z + s * (hz - 0.31)
		var spots := [Vector3(x0 + 1.0, fy + 2.75, wz)]
		for k in 3:
			spots.append(Vector3(side_x0 + 0.9 + k * 1.3, fy + 3.22, wz))
		for wp: Vector3 in spots:
			_revzen(d, wp, Vector3(0, 0, -s), 0.2)
	# Doğu duvarı: kafesli büyük pencere (sivri kemerli), üstünde revzen, altında minderli sedir
	_window(d, Vector3(xe - 0.01, fy, c.z))
	d.box(Vector3(0.55, 0.38, 2.3), Vector3(xe - 0.275, fy + 0.19, c.z), C_WOOD_DARK)
	d.box(Vector3(0.57, 0.08, 2.32), Vector3(xe - 0.285, fy + 0.42, c.z), Color("a8262f"))
	for k in 3:
		d.box(Vector3(0.14, 0.34, 0.55), Vector3(xe - 0.09, fy + 0.62, c.z - 0.68 + k * 0.68), Color("d8b040"), Vector3(0, 0, 12))
	d.solid(Vector3(0.55, 0.46, 2.3), Vector3(xe - 0.275, fy + 0.23, c.z))
	# Pirinç kandillik: masanın üstünde, iki halkada cam kandiller, yanık
	var lamp := LIB_TABLE + Vector3(0, 2.45, 0)
	d.cyl(0.008, LIB_H - 2.45, lamp + Vector3(0, (LIB_H - 2.45) * 0.5, 0), Color("8a6a2a"), Vector3.ZERO, 4)
	Props.ring(self, 0.44, 0.48, lamp, Color("c49a45"))
	Props.ring(self, 0.24, 0.27, lamp + Vector3(0, -0.22, 0), Color("c49a45"))
	for k in 8:
		var a := TAU * k / 8.0
		d.glow(Vector3(0.06, 0.09, 0.06), lamp + Vector3(cos(a) * 0.46, -0.07, sin(a) * 0.46), Color("f0d890"))
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		d.glow(Vector3(0.05, 0.08, 0.05), lamp + Vector3(cos(a) * 0.255, -0.29, sin(a) * 0.255), Color("f0d890"))
	var ll := OmniLight3D.new()
	ll.light_color = Color("ffd8a0")
	ll.light_energy = 0.85
	ll.omni_range = 7.0
	ll.position = lamp + Vector3(0, -0.2, 0)
	add_child(ll)
	# Pencereden giren gün ışığı
	var wl := OmniLight3D.new()
	wl.light_color = Color("e4ecff")
	wl.light_energy = 0.55
	wl.omni_range = 5.0
	wl.position = Vector3(xe - 0.9, fy + 1.9, c.z)
	add_child(wl)
	# Masa: pencerenin önünde, boyu kuzey-güney; eşyalar birbirinden ayrı: güney ucunda iki kapalı cilt (Şehnâme),
	# ortada rahlede açık Rumca kitap (Arrianos'un İskender'i), kuzey ucunda yazı takımı ve şehzadenin defteri
	var t := LIB_TABLE
	var th := LIB_TABLE_H
	d.box(Vector3(1.04, 0.05, 2.04), t + Vector3(0, th - 0.025, 0), C_WOOD)
	d.box(Vector3(1.06, 0.012, 2.06), t + Vector3(0, th - 0.05, 0), C_WOOD_DARK)
	for sx: float in [-1.0, 1.0]:
		d.box(Vector3(0.03, 0.1, 1.9), t + Vector3(sx * 0.47, th - 0.1, 0), C_WOOD_DARK)
		d.box(Vector3(0.006, 0.02, 1.7), t + Vector3(sx * 0.488, th - 0.1, 0), Color("d8b040"))
		for sz: float in [-1.0, 1.0]:
			d.cyl(0.04, th - 0.05, t + Vector3(sx * 0.44, (th - 0.05) * 0.5, sz * 0.92), C_WOOD_DARK, Vector3.ZERO, 8, 0.7)
			d.ball(0.05, t + Vector3(sx * 0.44, 0.04, sz * 0.92), C_WOOD_DARK, Vector3(1, 0.7, 1), 8)
	d.solid(Vector3(1.04, th, 2.04), t + Vector3(0, th * 0.5, 0))
	var top := t + Vector3(0, th, 0)
	# Güney ucu: iki kapalı cilt, üstteki lacivert Şehnâme
	d.box(Vector3(0.3, 0.06, 0.24), top + Vector3(0.18, 0.03, -0.72), Color("6a2a1c"), Vector3(0, 6, 0))
	d.box(Vector3(0.27, 0.05, 0.21), top + Vector3(0.18, 0.085, -0.72), Color("2a3a6a"), Vector3(0, -4, 0))
	Props.label(self, "ŞEHNÂME", top + Vector3(0.18, 0.112, -0.72), 9, Color("e8d090"), Vector3(-90, -90, 0), 0.22)
	# Orta: eğik kitap sehpası, üstünde açık kitap; yüzü batıya, Tolga'ya. Arkada ayak, önde kitabın dayandığı pervaz.
	var rh := top + Vector3(-0.05, 0.0, -0.05)
	var bk := Basis.from_euler(Vector3(0, 0, deg_to_rad(-35.0))) * Vector3(1, 0, 0)
	d.box(Vector3(0.02, 0.3, 0.46), rh + Vector3(-0.02, 0.15, 0) + bk * 0.03, C_WOOD_DARK, Vector3(0, 0, -35))
	d.box(Vector3(0.02, 0.2, 0.3), rh + Vector3(0.1, 0.09, 0), C_WOOD_DARK, Vector3(0, 0, 25))
	d.box(Vector3(0.05, 0.035, 0.46), rh + Vector3(-0.1, 0.0175, 0), C_WOOD_DARK)
	for side: float in [-1.0, 1.0]:
		var pg := rh + Vector3(-0.02, 0.15, side * 0.105)
		d.box(Vector3(0.012, 0.25, 0.2), pg, Color("f2e8d0"), Vector3(side * 8.0, 0, -35))
		var pb := Basis.from_euler(Vector3(deg_to_rad(side * 8.0), 0.0, deg_to_rad(-35.0)))
		for ln in 6:
			d.box(Vector3(0.002, 0.008, 0.15), pg + pb * Vector3(-0.007, 0.08 - ln * 0.032, 0), Color("2a2018"), Vector3(side * 8.0, 0, -35))
	d.box(Vector3(0.012, 0.27, 0.43), rh + Vector3(-0.02, 0.15, 0) + bk * 0.013, Color("6a2a1c"), Vector3(0, 0, -35))
	# Kuzey ucu: batı kenarında divit (kalem kutusu), hokka, kamış kalemler; doğu kenarında, şehzadenin elinin
	# altında defteri ve rıh serpintisi
	d.box(Vector3(0.06, 0.04, 0.28), top + Vector3(-0.28, 0.02, 0.55), Color("6a2a1c"))
	d.box(Vector3(0.062, 0.006, 0.12), top + Vector3(-0.28, 0.043, 0.5), Color("c49a45"))
	d.cyl(0.035, 0.06, top + Vector3(-0.28, 0.03, 0.83), Color("1a1a1e"), Vector3.ZERO, 10, 0.75)
	d.cyl(0.02, 0.012, top + Vector3(-0.28, 0.066, 0.83), Color("c49a45"), Vector3.ZERO, 10)
	for k in 3:
		d.cyl(0.004, 0.22, top + Vector3(-0.05 + k * 0.025, 0.006, 0.7), Color("c8a868"), Vector3(90, 0, 70 + k * 6), 4)
	d.cyl(0.022, 0.07, top + Vector3(0.1, 0.035, 0.86), Color("b87333"), Vector3.ZERO, 8, 0.6)
	notebook = Node3D.new()
	notebook.position = top + Vector3(0.28, 0.013, 0.5)
	add_child(notebook)
	Props.box(notebook, Vector3(0.24, 0.025, 0.17), Vector3.ZERO, Color("5a2e1c"))
	Props.box(notebook, Vector3(0.226, 0.002, 0.156), Vector3(0, 0.0135, 0), Color("b08a3a"))
	Props.box(notebook, Vector3(0.21, 0.003, 0.14), Vector3(0, 0.0145, 0), Color("6a3a22"))
	Props.ball(notebook, 0.035, Vector3(0, 0.016, 0), Color("c49a45"), Vector3(1.0, 0.08, 1.4), 10)
	# Usturlap: pencerenin güneyinde ayaklı askıda, göz hizasında (şehzade yanına gidip ağını çevirir)
	var ac := ASTRO_STAND + Vector3(0, 1.25, 0)
	astro = _astrolabe(ac)
	var col := ASTRO_STAND + Vector3(0, 0, -0.32)
	for k in 2:
		d.box(Vector3(0.5, 0.05, 0.07), col + Vector3(0, 0.025, 0), C_WOOD_DARK, Vector3(0, 45.0 + k * 90.0, 0))
	d.cyl(0.03, 1.62, col + Vector3(0, 0.81, 0), C_WOOD_DARK, Vector3.ZERO, 8, 0.8)
	d.ball(0.045, col + Vector3(0, 1.66, 0), Color("c49a45"), Vector3.ONE, 8)
	d.box(Vector3(0.03, 0.03, 0.36), Vector3(col.x, ac.y + 0.36, (col.z + ac.z) * 0.5 + 0.02), C_WOOD_DARK)
	d.cyl(0.003, 0.08, ac + Vector3(0, 0.31, 0), Color("6a4a2a"), Vector3.ZERO, 4)
	d.solid(Vector3(0.5, 1.7, 0.7), ASTRO_STAND + Vector3(0, 0.85, -0.15))
	# Gök küresi: pencerenin kuzeyinde, ayaklı; dikey meridyen halkası, ekliptik kuşağı, yıldızlar
	var gl := GLOBE_STAND
	var gc := gl + Vector3(0, 1.08, 0)
	d.cyl(0.2, 0.05, gl + Vector3(0, 0.025, 0), C_WOOD_DARK, Vector3.ZERO, 10)
	d.cyl(0.035, 0.74, gl + Vector3(0, 0.42, 0), C_WOOD_DARK, Vector3.ZERO, 8, 0.75)
	d.ball(0.05, gl + Vector3(0, 0.77, 0), Color("c49a45"), Vector3(1, 0.6, 1), 8)
	Props.ring(self, 0.3, 0.325, gc, Color("c49a45"), Vector3(90, 0, 0))
	Props.ball(self, 0.28, gc, Color("b8863a"), Vector3.ONE, 16)
	Props.ring(self, 0.28, 0.295, gc, Color("6a4a1a"), Vector3(23, 0, 0))
	for k in 22:
		var a := rng.randf() * TAU
		var e := rng.randf_range(-1.2, 1.2)
		d.ball(0.013, gc + Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e)) * 0.281, Color("f8f0d0"), Vector3.ONE, 4)
	d.solid(Vector3(0.6, 1.4, 0.6), gl + Vector3(0, 0.7, 0))
	# Kuzey duvarı, girişe yakın düz yer: Batlamyus usulü dünya haritası (iki ahşap çubuklu asma levha), altında sandık
	var mp := Vector3(x0 + 1.0, fy + 1.75, zn - 0.02)
	_map_mat = StandardMaterial3D.new()
	_map_mat.albedo_color = Color("f0e4c4")
	_map_mat.roughness = 1.0
	var mq := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.3, 0.9)
	mq.mesh = qm
	mq.material_override = _map_mat
	mq.position = mp
	mq.rotation_degrees = Vector3(0, 180, 0)
	mq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mq)
	for sy: float in [-1.0, 1.0]:
		d.cyl(0.025, 1.42, mp + Vector3(0, sy * 0.47, -0.02), C_WOOD_DARK, Vector3(0, 0, 90), 8)
		for sx: float in [-1.0, 1.0]:
			d.ball(0.035, mp + Vector3(sx * 0.72, sy * 0.47, -0.02), Color("c49a45"), Vector3.ONE, 6)
	d.cyl(0.003, 0.3, mp + Vector3(-0.3, 0.6, -0.01), Color("6a4a2a"), Vector3(0, 0, -40), 4)
	d.cyl(0.003, 0.3, mp + Vector3(0.3, 0.6, -0.01), Color("6a4a2a"), Vector3(0, 0, 40), 4)
	var ch := Vector3(x0 + 1.0, fy, zn - 0.3)
	d.box(Vector3(1.0, 0.44, 0.5), ch + Vector3(0, 0.22, 0), C_WOOD_DARK)
	d.box(Vector3(1.02, 0.05, 0.52), ch + Vector3(0, 0.44, 0), C_WOOD)
	for sx: float in [-1.0, 1.0]:
		d.box(Vector3(0.06, 0.4, 0.02), ch + Vector3(sx * 0.4, 0.22, -0.255), Color("c49a45"))
	for k in 3:
		d.cyl(0.04, 0.34, ch + Vector3(-0.28 + k * 0.2, 0.505, 0.02), Color("e2d3ac").darkened(k * 0.06), Vector3(0, 0, 90), 8)
		d.cyl(0.043, 0.03, ch + Vector3(-0.28 + k * 0.2, 0.505, 0.02), Color("a8262f"), Vector3(0, 0, 90), 8)
	d.solid(Vector3(1.0, 0.5, 0.5), ch + Vector3(0, 0.25, 0))
	# Güney duvarı, girişe yakın: uzun ayaklı kürsüde açık mushaf (yüzü odaya)
	var ks := Vector3(x0 + 1.0, fy, zs + 0.55)
	for s: float in [-1.0, 1.0]:
		d.box(Vector3(0.05, 1.05, 0.05), ks + Vector3(s * 0.16, 0.5, 0.0), C_WOOD_DARK, Vector3(0, 0, s * 14.0))
	d.box(Vector3(0.5, 0.03, 0.36), ks + Vector3(0, 1.02, 0), C_WOOD, Vector3(30, 0, 0))
	d.box(Vector3(0.44, 0.02, 0.3), ks + Vector3(0, 1.045, -0.005), Color("f2e8d0"), Vector3(30, 0, 0))
	d.box(Vector3(0.012, 0.025, 0.31), ks + Vector3(0, 1.05, -0.005), Color("1e5a3a"), Vector3(30, 0, 0))
	# Halı: kenar bordürlü, ortası lacivert, göbekte altın madalyon
	d.box(Vector3(5.2, 0.02, 5.6), c + Vector3(0.0, fy + 0.011, 0), Color("a8262f"))
	d.box(Vector3(4.8, 0.022, 5.2), c + Vector3(0.0, fy + 0.012, 0), Color("2a3a6a"))
	d.box(Vector3(1.2, 0.024, 1.2), c + Vector3(-1.4, fy + 0.013, 0), Color("c49a45"), Vector3(0, 45, 0))
	d.build(self)


## Kitap dolabı: arkalık, yanlar ve dikmeler, raflar, alt kaide, üstte altın çizgili korniş; gözler kitapla dolar.
##   at: dolabın duvara yaslandığı çizginin ortası (zeminde); along: dolabın uzandığı yön; out: odaya bakan yön
##   skip: [raf, a, b] — o rafta along ekseninde a..b arası boş kalır (İskendernâme'nin yeri)
func _bookcase(d: Dressing, at: Vector3, length: float, along: Vector3, out: Vector3, height: float, rows: int,
		rng: RandomNumberGenerator, cloth: Array, skip := []) -> void:
	var depth := 0.45
	var ax := along.abs()
	var ox := out.abs()
	var mid := at + out * (depth * 0.5)
	d.box(ax * length + ox * 0.04 + Vector3(0, height, 0), at + out * 0.02 + Vector3(0, height * 0.5, 0), C_WOOD_DARK)
	d.box(ax * length + ox * depth + Vector3(0, 0.12, 0), mid + Vector3(0, 0.06, 0), C_WOOD_DARK)
	d.box(ax * (length + 0.1) + ox * (depth + 0.08) + Vector3(0, 0.14, 0), mid + out * 0.04 + Vector3(0, height + 0.07, 0), C_WOOD_DARK)
	d.box(ax * (length + 0.06) + ox * 0.006 + Vector3(0, 0.04, 0), at + out * (depth + 0.085) + Vector3(0, height + 0.07, 0), Color("d8b040"))
	var pitch := (height - 0.3) / rows
	for r in rows + 1:
		var y := 0.12 + r * pitch
		d.box(ax * length + ox * depth + Vector3(0, 0.035, 0), mid + Vector3(0, y + 0.0175, 0), C_WOOD)
	var bays := maxi(1, int(round(length / 0.9)))
	var bw := length / bays
	for k in bays + 1:
		d.box(ax * 0.05 + ox * depth + Vector3(0, height, 0), mid + along * (-length * 0.5 + k * bw) + Vector3(0, height * 0.5, 0), C_WOOD)
	d.solid(ax * length + ox * depth + Vector3(0, height + 0.14, 0), mid + Vector3(0, (height + 0.14) * 0.5, 0))
	var a0 := at.dot(ax)
	for r in rows:
		var y := 0.12 + r * pitch + 0.035
		for k in bays:
			var p := -length * 0.5 + k * bw + 0.2
			while p < -length * 0.5 + (k + 1) * bw - 0.2:
				var here := a0 + p
				if skip.size() == 3 and r == int(skip[0]) and here > float(skip[1]) - 0.15 and here < float(skip[2]) + 0.15:
					p += 0.12
					continue
				_shelf_slot(d, at + along * p + out * 0.24 + Vector3(0, y, 0), rng, cloth, along, out, pitch - 0.06)
				p += rng.randf_range(0.3, 0.4)


## Raf gözüne kitaplar: yatık deste (bağlı ciltler, arada bir sırt etiketi), bazen tomar demeti ya da meşin mahfaza.
##   at: gözün tabanı (rafın üstü, derinliğin ortası); along: raf boyu; out: odaya bakan yön; room: göz yüksekliği
func _shelf_slot(d: Dressing, at: Vector3, rng: RandomNumberGenerator, cloth: Array, along: Vector3, out: Vector3, room: float) -> void:
	var ax := along.abs()
	var ox := out.abs()
	var r := rng.randf()
	if r < 0.12:
		# Tomar demeti: rafın boyunca yatan üç rulo (ikisi altta, biri üstte), ortasında kırmızı bağ
		var rot := Vector3(0, 0, 90) if ax.x > 0.5 else Vector3(90, 0, 0)
		for k in 3:
			var dd := [-0.045, 0.045, 0.0][k] as float
			var o := out * dd + Vector3(0, 0.04 if k < 2 else 0.11, 0)
			d.cyl(0.04, 0.3, at + o, Color("e2d3ac").darkened(rng.randf() * 0.18), rot, 8)
			d.cyl(0.043, 0.03, at + o, Color("a8262f"), rot, 8)
		return
	if r < 0.2:
		d.box(ax * 0.24 + ox * 0.32 + Vector3(0, 0.16, 0), at + Vector3(0, 0.08, 0), Color("4a2a1a"))
		d.box(ax * 0.12 + ox * 0.004 + Vector3(0, 0.1, 0), at + out * 0.161 + Vector3(0, 0.08, 0), Color("c49a45"))
		return
	var h := rng.randf_range(0.05, 0.09)
	var stack := mini(rng.randi_range(1, 5), int(room / h))
	for k in stack:
		var w := rng.randf_range(0.22, 0.3)
		var col: Color = cloth[rng.randi() % cloth.size()]
		var jit := along * rng.randf_range(-0.015, 0.015) + out * rng.randf_range(-0.015, 0.015)
		d.box(ax * w + ox * 0.32 + Vector3(0, h, 0), at + jit + Vector3(0, h * (k + 0.5), 0), col)
		if rng.randf() < 0.35:
			d.box(ax * 0.08 + ox * 0.004 + Vector3(0, h * 0.5, 0), at + jit + out * 0.161 + Vector3(0, h * (k + 0.5), 0), Color("efe6cf"))


## Revzen: duvarda renkli camlı yuvarlak pencere (dört renkli cam, altın çerçeve); face: odaya bakan yön
func _revzen(d: Dressing, p: Vector3, face: Vector3, r: float) -> void:
	var rot := Vector3(90, 0, 0) if absf(face.z) > 0.5 else Vector3(0, 0, 90)
	d.cyl(r + 0.03, 0.03, p, Color("c49a45"), rot, 16)
	d.cyl(r, 0.034, p, Color("efe6d2"), rot, 16)
	var side := Vector3(face.z, 0, -face.x).abs()
	for q in 4:
		var a := q * PI * 0.5 + PI * 0.25
		var o := side * cos(a) * r * 0.42 + Vector3(0, sin(a) * r * 0.42, 0) + face * 0.02
		d.glow(side * r * 0.5 + face.abs() * 0.01 + Vector3(0, r * 0.5, 0), p + o, [Color("c84a3a"), Color("3a7ac8"), Color("e8c040"), Color("3aa86a")][q])


## Doğu duvarının kafesli penceresi: sivri kemerli ahşap çerçeve, açık mavi cam, kafes çıtaları, üstünde revzen.
##   at: duvarın iç yüzünde, pencerenin ortası (zeminde)
func _window(d: Dressing, at: Vector3) -> void:
	var w := 1.5
	var y0 := at.y + 0.95
	var y1 := at.y + 2.35
	var mid := (y0 + y1) * 0.5
	d.glow(Vector3(0.01, y1 - y0, w), Vector3(at.x - 0.005, mid, at.z), Color("cfe0ee"))
	# Sivri kemer: üçgen cam, önünde iki eğik kalas
	d.prism(Vector3(w, 0.52, 0.01), Vector3(at.x - 0.005, y1 + 0.26, at.z), Color("cfe0ee"), Vector3(0, 90, 0))
	for s: float in [-1.0, 1.0]:
		d.box(Vector3(0.08, 0.95, 0.1), Vector3(at.x - 0.04, y1 + 0.3, at.z + s * w * 0.27), C_WOOD_DARK, Vector3(s * -58.0, 0, 0))
		d.box(Vector3(0.08, y1 - y0 + 0.1, 0.1), Vector3(at.x - 0.04, mid, at.z + s * (w * 0.5 + 0.05)), C_WOOD_DARK)
	d.box(Vector3(0.12, 0.1, w + 0.3), Vector3(at.x - 0.06, y0 - 0.05, at.z), C_WOOD_DARK)
	d.box(Vector3(0.08, 0.06, w + 0.1), Vector3(at.x - 0.04, y1, at.z), C_WOOD_DARK)
	for k in 4:
		d.box(Vector3(0.03, y1 - y0, 0.025), Vector3(at.x - 0.02, mid, at.z - w * 0.5 + (k + 1) * w / 5.0), C_WOOD_DARK)
	for k in 5:
		d.box(Vector3(0.03, 0.025, w), Vector3(at.x - 0.02, y0 + (k + 1) * (y1 - y0) / 6.0, at.z), C_WOOD_DARK)
	_revzen(d, Vector3(at.x - 0.01, y1 + 0.85, at.z), Vector3(-1, 0, 0), 0.22)


## Usturlap (Uluğ Bey'in göğünün aleti): pirinç gövde (ana), derece halkası ve çentikleri, levhada müneccim
## kemerleri, üstünde döndürülen ağ (ekliptik halkası, yıldız işaretçileri) ve cetvel, tepede tahtı ve halkası.
## center: aletin ortası; ayaklı askıyı _library() kurar. Yüzü batıya (Tolga'ya) döner. "Rete" ve "Rule" çevrilir.
## Büyük bir usturlap: çapı otuz santim kadar (masadakinin bir buçuk katı).
func _astrolabe(center: Vector3) -> Node3D:
	var brass := Color("c49a45")
	var dark := Color("8a6626")
	var a := Node3D.new()
	a.position = center
	a.scale = Vector3.ONE * 1.5
	add_child(a)
	Props.cyl(a, 0.1, 0.012, Vector3.ZERO, brass, Vector3(0, 0, 90), 28)
	Props.ring(a, 0.088, 0.104, Vector3(-0.007, 0, 0), dark, Vector3(0, 0, 90))
	for i in 36:
		var ang := TAU * i / 36.0
		var ln := 0.012 if i % 3 == 0 else 0.007
		Props.box(a, Vector3(0.002, 0.0025, ln), Vector3(-0.0085, sin(ang) * (0.104 - ln * 0.5), cos(ang) * (0.104 - ln * 0.5)), Color("3a2a10"), Vector3(-rad_to_deg(ang), 0, 0))
	Props.cyl(a, 0.087, 0.003, Vector3(-0.005, 0, 0), Color("d4aa58"), Vector3(0, 0, 90), 28)
	for k in 4:
		var rr := 0.07 - k * 0.014
		Props.ring(a, rr - 0.0018, rr, Vector3(-0.0068, -0.012 + k * 0.009, 0), dark, Vector3(0, 0, 90))
	Props.box(a, Vector3(0.001, 0.0015, 0.17), Vector3(-0.0068, -0.012, 0), dark)
	var rete := Node3D.new()
	rete.name = "Rete"
	rete.position = Vector3(-0.0105, 0, 0)
	a.add_child(rete)
	Props.ring(rete, 0.081, 0.087, Vector3.ZERO, brass, Vector3(0, 0, 90))
	Props.ring(rete, 0.05, 0.056, Vector3(0, 0.026, 0), brass, Vector3(0, 0, 90))
	for k in 2:
		Props.box(rete, Vector3(0.002, 0.004, 0.17), Vector3.ZERO, brass, Vector3(k * 90.0 + 30.0, 0, 0))
	for k in 7:
		var ang := TAU * k / 7.0 + 0.4
		var tip := Vector3(0, sin(ang), cos(ang)) * (0.03 + (k % 3) * 0.015)
		Props.box(rete, Vector3(0.002, 0.003, 0.02), tip * 1.15, brass, Vector3(-rad_to_deg(ang), 0, 0))
		Props.ball(rete, 0.0035, tip * 0.95, Color("f0d890"), Vector3.ONE, 5, 0.4)
	var rule := Node3D.new()
	rule.name = "Rule"
	rule.position = Vector3(-0.0135, 0, 0)
	a.add_child(rule)
	Props.box(rule, Vector3(0.002, 0.008, 0.2), Vector3.ZERO, dark, Vector3(60, 0, 0))
	Props.cyl(a, 0.006, 0.03, Vector3(-0.01, 0, 0), dark, Vector3(0, 0, 90), 8)
	# Taht ve askı halkası, ipi sehpanın çubuğuna
	Props.box(a, Vector3(0.012, 0.03, 0.05), Vector3(0, 0.112, 0), brass)
	Props.ring(a, 0.011, 0.016, Vector3(0, 0.132, 0), brass, Vector3(0, 0, 90))
	Props.ring(a, 0.008, 0.011, Vector3(0, 0.152, 0), dark)
	Props.cyl(a, 0.0025, 0.02, Vector3(0, 0.165, 0), Color("6a4a2a"), Vector3.ZERO, 4)
	return a


# ---------------------------------------------------------------- rehinelerin avlusu

func _courtyard() -> void:
	# Rehine odaları: batı duvarına yaslı alçak yapı, iki kapı
	var hb := Props.solid(self, Vector3(3.0, 3.4, 12.0), Vector3(-WALL_X + 1.9, 1.7, -6.0), Color("e6dcc6"))
	Props.set_pattern(hb, Color("e6dcc6"), "plaster")
	Props.prism(self, Vector3(3.6, 1.0, 12.6), Vector3(-WALL_X + 1.9, 3.9, -6.0), C_TILE, Vector3(0, 90, 0))
	for dz in [-9.0, -3.0]:
		Props.box(self, Vector3(0.08, 2.1, 1.0), Vector3(-WALL_X + 3.42, 1.05, dz), C_WOOD_DARK)
		Props.box(self, Vector3(0.06, 0.5, 0.6), Vector3(-WALL_X + 3.43, 2.6, dz), Color("8a9aa0"))
	wall_shadow = hb
	# Vlad'ın taburesi (kütüğün arkasında oturup sopa yontar; çocuk boyu)
	Props.box(self, Vector3(0.4, 0.34, 0.36), VLAD_SPOT + Vector3(0, 0.17, 0.05), Color("6a4a30"))
	# Kütük ve sivriltilmiş sopalar (Vlad'ın işi)
	Props.solid(self, Vector3(0.9, 0.42, 0.5), LOG + Vector3(0, 0.21, 0), Color("6a5038"))
	Props.cyl(self, 0.24, 0.92, LOG + Vector3(0, 0.42, 0), Color("8a6a48"), Vector3(0, 0, 90), 8)
	sticks = Node3D.new()
	sticks.position = LOG + Vector3(-0.9, 0.0, -0.45)
	add_child(sticks)
	for k in 7:
		var st := Node3D.new()
		st.position = Vector3(k * 0.07, 0.05, k * 0.03)
		st.rotation_degrees = Vector3(0, 0, -78 + k * 2)
		sticks.add_child(st)
		Props.cyl(st, 0.018, 0.8, Vector3(0, 0.4, 0), Color("b89a6a"), Vector3.ZERO, 5)
		Props.cyl(st, 0.018, 0.1, Vector3(0, 0.85, 0), Color("e8d8b0"), Vector3.ZERO, 5, 0.001)
	# Talaş
	for k in 9:
		Props.box(self, Vector3(0.06, 0.008, 0.02), LOG + Vector3(randf_range(-0.6, 0.6), 0.005, randf_range(-0.6, 0.2)), Color("e8d8b0"),
			Vector3(0, randf() * 180, 0))
	# Mangal: bakır kazan, kömür; kebap seçilince yanar
	Props.cyl(self, 0.32, 0.5, BRAZIER + Vector3(0, 0.25, 0), Color("8a4a2a"), Vector3.ZERO, 10, 0.4)
	Props.solid(self, Vector3(0.6, 0.55, 0.6), BRAZIER + Vector3(0, 0.27, 0), Color.WHITE).get_child(0).visible = false
	Props.cyl(self, 0.36, 0.06, BRAZIER + Vector3(0, 0.53, 0), Color("b06a3a"), Vector3.ZERO, 10)
	for k in 5:
		Props.ball(self, 0.06, BRAZIER + Vector3(cos(k * 1.3) * 0.15, 0.55, sin(k * 1.3) * 0.15), Color("2a2420"), Vector3.ONE, 5)
	# Nişan tahtası ve ok sadağı
	Props.solid(self, Vector3(1.2, 1.2, 0.3), BUTT + Vector3(0, 0.9, 0), Color("c8b080"))
	for k in 3:
		Props.cyl(self, 0.45 - k * 0.14, 0.31, BUTT + Vector3(0, 1.0, 0.0), [Color("f0e8d8"), Color("a8262f"), Color("f0e8d8")][k],
			Vector3(90, 0, 0), 12)
	for zs in [-0.17, 0.17]:
		Props.ball(self, 0.08, BUTT + Vector3(0, 1.0, zs), Color("1a1a1a"), Vector3(1, 1, 0.3), 6)
	# Tahtanın iki ayağı
	for xs in [-0.45, 0.45]:
		Props.box(self, Vector3(0.08, 0.35, 0.08), BUTT + Vector3(xs, 0.17, 0.0), C_WOOD_DARK)


## Mangalı yakar (kebap; vampir hikâyesinde ışık). Kömürler kızarır; size: alevin boyu (ızgarada pişirirken alçak).
func light_brazier(size := 0.16) -> void:
	if brazier_fire == null:
		brazier_fire = Vfx.fire(self, BRAZIER + Vector3(0, 0.52 + size * 0.3, 0), size)
		if _avlu_yeni:
			_koz_yak()
			return
		for k in 7:
			Props.ball(self, 0.05, BRAZIER + Vector3(cos(k * 0.9) * 0.2, 0.56, sin(k * 0.9) * 0.2), Color("ff6a1a"), Vector3(1, 0.6, 1), 5, 1.4)


# ---------------------------------------------------------------- 1444 Edirne manzarası

func _skyline() -> void:
	var d := Dressing.new(1444)
	# Üç Şerefeli (yapımda): gövde, yarım kubbe ve iskele; en yüksek minare 2/3'te, kafes iskele ve çıkrık
	var u := Vector3(-55.0, 0.0, 150.0)
	d.box(Vector3(46.0, 15.0, 40.0), u + Vector3(0, 7.5, 0), Color("e0d8c8"))
	d.ball(12.5, u + Vector3(0, 15.0, 0), Color("b8b0a0"), Vector3(1.0, 0.55, 1.0), 14)
	for k in 4:
		d.ball(5.0, u + Vector3(-14.0 + (k % 2) * 28.0, 15.0, -12.0 + (k / 2) * 24.0), C_LEAD, Vector3(1.0, 0.7, 1.0), 10)
	var mins := [[Vector3(-26, 0, -22), 44.0, true], [Vector3(26, 0, -22), 52.0, false], [Vector3(-26, 0, 22), 30.0, true], [Vector3(26, 0, 22), 46.0, false]]
	for m: Array in mins:
		var mp: Vector3 = u + (m[0] as Vector3)
		var h: float = m[1]
		d.cyl(1.4, h, mp + Vector3(0, h * 0.5, 0), Color("e8e0d0"), Vector3.ZERO, 10)
		if m[2]:
			# Yapımda: iskele kafesi (dört direk, kuşaklar), tepede çıkrık
			for k in 4:
				var o := Vector3(cos(k * PI * 0.5 + 0.785), 0, sin(k * PI * 0.5 + 0.785)) * 2.4
				d.cyl(0.12, h + 6.0, mp + o + Vector3(0, (h + 6.0) * 0.5, 0), Color("8a6a40"), Vector3.ZERO, 4)
			var y := 4.0
			while y < h + 5.0:
				d.box(Vector3(5.0, 0.15, 0.15), mp + Vector3(0, y, 1.7), Color("8a6a40"))
				d.box(Vector3(5.0, 0.15, 0.15), mp + Vector3(0, y, -1.7), Color("8a6a40"))
				d.box(Vector3(0.15, 0.15, 5.0), mp + Vector3(1.7, y, 0), Color("8a6a40"))
				d.box(Vector3(0.15, 0.15, 5.0), mp + Vector3(-1.7, y, 0), Color("8a6a40"))
				y += 4.0
			d.box(Vector3(0.3, 4.0, 0.3), mp + Vector3(1.0, h + 8.0, 0), Color("6a4a2c"), Vector3(0, 0, 20))
			d.box(Vector3(0.3, 4.0, 0.3), mp + Vector3(-1.0, h + 8.0, 0), Color("6a4a2c"), Vector3(0, 0, -20))
		else:
			d.cyl(1.5, 6.0, mp + Vector3(0, h + 3.0, 0), Color("5a6470"), Vector3.ZERO, 10, 0.05)
			d.cyl(2.2, 0.8, mp + Vector3(0, h * 0.75, 0), Color("d8d0c0"), Vector3.ZERO, 10)
	# Kubbenin çevresinde iskele halkası
	for k in 16:
		var a := k * TAU / 16.0
		d.cyl(0.14, 10.0, u + Vector3(cos(a) * 13.5, 20.0, sin(a) * 13.5), Color("8a6a40"), Vector3.ZERO, 4)
	# Eski Cami (1414): dokuz kubbeli kare, bir minare
	var e := Vector3(70.0, 0.0, 120.0)
	d.box(Vector3(40.0, 13.0, 40.0), e + Vector3(0, 6.5, 0), Color("d8c8a8"))
	for k in 9:
		d.ball(6.0, e + Vector3(-12.5 + (k % 3) * 12.5, 13.0, -12.5 + (k / 3) * 12.5), C_LEAD, Vector3(1.0, 0.62, 1.0), 10)
	d.cyl(1.3, 40.0, e + Vector3(21.0, 20.0, -21.0), Color("e8e0d0"), Vector3.ZERO, 10)
	d.cyl(1.4, 5.0, e + Vector3(21.0, 42.5, -21.0), Color("5a6470"), Vector3.ZERO, 10, 0.05)
	d.cyl(2.0, 0.7, e + Vector3(21.0, 31.0, -21.0), Color("d8d0c0"), Vector3.ZERO, 10)
	# Muradiye (1436): doğuda tepede, iki kubbe ve minare
	var mu := Vector3(230.0, 23.4, -30.0)
	d.box(Vector3(28.0, 10.0, 18.0), mu + Vector3(0, 5.0, 0), Color("e0d4bc"))
	d.ball(6.0, mu + Vector3(-6.0, 10.0, 0), C_LEAD, Vector3(1.0, 0.65, 1.0), 10)
	d.ball(6.0, mu + Vector3(6.0, 10.0, 0), C_LEAD, Vector3(1.0, 0.65, 1.0), 10)
	d.cyl(1.1, 30.0, mu + Vector3(15.0, 15.0, 8.0), Color("e8e0d0"), Vector3.ZERO, 10)
	d.cyl(1.2, 4.0, mu + Vector3(15.0, 32.0, 8.0), Color("5a6470"), Vector3.ZERO, 10, 0.05)
	d.build(self)
	# Muradiye tepesi ve ufuktaki tepeler
	Props.ball(self, 70.0, Vector3(230.0, -38.0, -30.0), Color("8a9a62"), Vector3(1.6, 0.9, 1.3), 12)
	Scenery.hills(self, Vector3.ZERO, 520.0, 14, Color("8a9468"), 1444)
	# Şehir: damlar ve serviler (saray duvarlarının dışında)
	var xs: Array = []
	var cys: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1432
	for i in 260:
		var p := Vector3(rng.randf_range(-330.0, 330.0), 0.0, rng.randf_range(-330.0, 330.0))
		if absf(p.x) < WALL_X + 14.0 and p.z > WALL_Z0 - 14.0 and p.z < WALL_Z1 + 14.0:
			continue
		if p.distance_to(u) < 40.0 or p.distance_to(e) < 34.0:
			continue
		if rng.randf() < 0.18:
			cys.append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(1.0, 1.4)), p))
		else:
			xs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(4.0, 7.0)), p))
	Scenery.scatter(self, Scenery.house_mesh(), xs, [], Scenery._vc_mat())
	Scenery.scatter(self, Scenery.cypress_mesh(), cys, [], Scenery._vc_mat())
	for k in 4:
		Scenery.smoke_column(self, Vector3(rng.randf_range(-260.0, 260.0), 4.0, rng.randf_range(80.0, 280.0)))


# ================================================================ G32: yeni kalem (gerçek modeller, dokulu kabuklar)

## Model: katalog gerçek ölçüsüyle (ek: carpan, gomme, kat…), konum ve yaw (derece). Kabuk (çarpışmasız; çarpışma
## kutuları yerinde, görünmez). Dönen: tutucu düğüm (null: yok).
func _koy(ad: String, pos: Vector3, yaw: float, ek := {}, parent: Node3D = null) -> Node3D:
	return GModel.koy(parent if parent else self, ad, pos, yaw, _hedef(ad, ek))


## Hedef: ek'te "uyum" (ayak/boy) varsa o (katalogda gerçek ölçüsü olmayan modeller), yoksa katalog gerçek ölçüsü
func _hedef(ad: String, ek: Dictionary) -> Dictionary:
	if ek.has("uyum") and String(ek["uyum"]) != "olcek":
		return ek
	return GModel.gercek_hedef(ad, ek)


## Modelin oyundaki kutusu, yaw 0'da (tutucu yereli)
func _olcu(ad: String, ek := {}) -> Vector3:
	return GModel.kutu(ad).size * GModel.olcek_of(GModel.donusum(ad, _hedef(ad, ek)))


## Modelin uzun yatay ekseni yerel x mi
func _uzun_x(ad: String) -> bool:
	var ab := GModel.kutu(ad)
	return ab.size.x >= ab.size.z


## Görünmez katı (çarpışma; modelin görünen kabuğu ayrı)
func _kati(size: Vector3, pos: Vector3, tirmanma_yok := true) -> StaticBody3D:
	var b := Props.solid(self, size, pos, Color.WHITE)
	b.get_child(0).visible = false
	if tirmanma_yok:
		b.set_meta("no_climb", true)
	return b


## Saray yerelinden aşınma maskesinin dünya düzlemine (x, z)
func _w(x: float, z: float) -> Vector2:
	return Vector2(global_position.x + x, global_position.z + z)


func _asin_cizgi(a: Vector2, b: Vector2, en: float, kanal := Zemin.YOL, guc := 1.0) -> void:
	if not _asinma.is_empty():
		Zemin.asinma_cizgi(_asinma, _w(a.x, a.y), _w(b.x, b.y), en, kanal, guc)


func _asin_daire(c: Vector2, r: float, kanal := Zemin.YOL, guc := 1.0) -> void:
	if not _asinma.is_empty():
		Zemin.asinma_daire(_asinma, _w(c.x, c.y), r, kanal, guc)


func _asin_kutu(c: Vector2, yarim: Vector2, etek := 0.8) -> void:
	if not _asinma.is_empty():
		Zemin.asinma_kutu(_asinma, _w(c.x, c.y), yarim, 0.0, etek)


# ---------------------------------------------------------------- zemin (ortak zemin kitaplığı)

## Dış: kuru ot ve toprak; bahçe: çim (trakya yöresi), aşınma maskesiyle yollar, ağaç dipleri, yapı dipleri, avlu. Taş
## yollar dokulu kesme taş (kontursuz; kir katmanı), kenarlarında çimen aşınıp toprağa döner (keskin bıçak kenarı yok).
func _zemin() -> void:
	var dis := MeshInstance3D.new()
	dis.name = "DisZemin"
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 1400)
	dis.mesh = pm
	dis.position = Vector3(0, -0.03, 0)
	dis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dm := Zemin.kopya("trakya")
	dm.set_shader_parameter("ipucu", Color("8f8a5c"))
	dm.set_shader_parameter("kuruluk", 0.6)
	dis.material_override = dm
	add_child(dis)
	# Bahçe: katı zemin (görünmez kutu) + çim levhası
	var zc := (WALL_Z0 + WALL_Z1) * 0.5
	var lawn := Props.solid(self, Vector3(WALL_X * 2.0, 0.2, WALL_Z1 - WALL_Z0), Vector3(0, -0.1, zc), C_LAWN)
	lawn.get_child(0).visible = false
	# Kutunun üstü çim levhasıyla aynı yükseklikte (y = 0): görünen zeminin çarpışmasıdır. İşaretsizken "görünmez kutu"
	# sayılıyordu (Unclip.standable): yerde yürüyen (Walker.ground) avluda basacak zemin bulamıyor, havuz kenarından inen
	# şehzade 0,3 m yükseklikten yavaşça süzülüyordu (CI 0.99.140, 17 osm: VISAUDIT float walking)
	lawn.set_meta("ground", true)
	lawn.set_meta("adim", "grass")      # sarayın çimi; taş yollar aşağıda kendi bölgesi
	var cim := MeshInstance3D.new()
	cim.name = "BahceCimi"
	var cp := PlaneMesh.new()
	cp.size = Vector2(WALL_X * 2.0, WALL_Z1 - WALL_Z0)
	cim.mesh = cp
	cim.position = Vector3(0, 0, zc)
	cim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cm := Zemin.kopya("trakya")
	cm.set_shader_parameter("ipucu", Color("5b7540"))      # ot tutamlarıyla aynı ton (çiğ sarı yeşil halı gibiydi)
	cm.set_shader_parameter("kuruluk", 0.24)
	cim.material_override = cm
	add_child(cim)
	_asinma = Zemin.asinma_baslat(self, Rect2(_w(-WALL_X, WALL_Z0), Vector2(WALL_X * 2.0, WALL_Z1 - WALL_Z0)), 0.25, cm)
	# Taş yollar: havuzdan dört yöne; havuz çevresi döşeme. Yollar havuz döşemesinin kenarında başlar (üst üste binen eş
	# düzlemli levha yok). Kenarlarında çiğnenmiş çim şeridi.
	var taslar: Array = []
	for p: Array in [[Vector3(0, 0.004, 8.0), Vector3(2.0, 0.02, 9.0)], [Vector3(0, 0.004, -11.0), Vector3(2.0, 0.02, 15.0)],
			[Vector3(9.25, 0.004, 1.0), Vector3(9.5, 0.02, 2.0)], [Vector3(-9.25, 0.004, -1.0), Vector3(9.5, 0.02, 2.0)],
			# havuz çevresi: kenar taşlarının dışında dört şerit (havuzun içi dip düzlemi)
			[Vector3(0, 0.004, 2.775), Vector3(POOL_SIZE.x + 3.0, 0.02, 1.45)], [Vector3(0, 0.004, -2.775), Vector3(POOL_SIZE.x + 3.0, 0.02, 1.45)],
			[Vector3(3.775, 0.004, 0), Vector3(1.45, 0.02, 4.1)], [Vector3(-3.775, 0.004, 0), Vector3(1.45, 0.02, 4.1)]]:
		var c: Vector3 = p[0]
		var s: Vector3 = p[1]
		taslar.append(Rect2(c.x - s.x * 0.5, c.z - s.z * 0.5, s.x, s.z))
		ZeminSes.bolge(self, "stone", c, Vector3(s.x, 0.6, s.z))
		if s.x > s.z:      # taşların arası ve kenarı: basılmış toprak
			_asin_cizgi(Vector2(c.x - s.x * 0.5, c.z), Vector2(c.x + s.x * 0.5, c.z), s.z + 0.3, Zemin.YOL, 1.0)
		else:
			_asin_cizgi(Vector2(c.x, c.z - s.z * 0.5), Vector2(c.x, c.z + s.z * 0.5), s.x + 0.3, Zemin.YOL, 1.0)
		_asin_kutu(Vector2(c.x, c.z), Vector2(s.x * 0.5, s.z * 0.5), 0.35)
	Kosk.tas_yol(self, taslar, 0.0, C_PATH.darkened(0.08))
	var duz := func(_x: float, _z: float) -> float: return 0.0
	var cimde := func(pay: float) -> Callable:
		return func(x: float, z: float) -> bool:
			for r: Rect2 in taslar:
				if r.grow(pay).has_point(Vector2(x, z)):
					return false
			return not Rect2(-POOL_SIZE.x * 0.5 - 0.3, -POOL_SIZE.y * 0.5 - 0.3, POOL_SIZE.x + 0.6, POOL_SIZE.y + 0.6).has_point(Vector2(x, z)) and not (x > LIB.x - 5.2 and absf(z - LIB.z) < 5.2) and not (z > 11.0 and absf(x) < 5.6) and Vector2(x - READ_SPOT.x, z - READ_SPOT.z).length() > 1.9 and Vector2(x + 5.2, z - 4.45).length() > 1.7
	# Çim üç boyutlu: yol kenarlarında sık, açıkta seyrek ot tutamı
	Nature.ground_detail(self, Rect2(-14.0, -14.0, 28.0, 25.0), "grass", 7.0, 1441, duz, cimde.call(0.05), 7000)
	for r: Rect2 in taslar:
		Nature.ground_detail(self, r.grow(0.28), "grass", 9.0, 1442 + int(r.position.x * 3.0 + r.position.y), duz, cimde.call(-0.06), 900)
	# Yürüme çizgileri: kütüphane köşkünden avluya (şehzadenin yolu), kapıdan havuza
	_asin_cizgi(Vector2(12.4, 1.0), Vector2(6.5, -3.8), 1.0, Zemin.YOL, 0.55)
	_asin_cizgi(Vector2(6.5, -3.8), Vector2(-5.0, -3.8), 1.0, Zemin.YOL, 0.45)
	_asin_cizgi(Vector2(-5.0, -3.8), Vector2(-12.2, -2.9), 1.2, Zemin.YOL, 0.6)
	_asin_cizgi(Vector2(0.6, 10.9), Vector2(5.5, 9.8), 0.9, Zemin.YOL, 0.4)
	_asin_cizgi(Vector2(5.5, 9.8), Vector2(10.8, 6.0), 0.9, Zemin.YOL, 0.4)
	_asin_cizgi(Vector2(10.8, 6.0), Vector2(12.4, 1.0), 0.9, Zemin.YOL, 0.4)
	# Duvar dipleri (temas kararması, toprak eteği)
	_asin_cizgi(Vector2(-WALL_X + 0.4, WALL_Z0), Vector2(-WALL_X + 0.4, WALL_Z1), 1.4, Zemin.TEMAS, 0.8)
	_asin_cizgi(Vector2(WALL_X - 0.4, WALL_Z0), Vector2(WALL_X - 0.4, WALL_Z1), 1.4, Zemin.TEMAS, 0.8)
	_asin_cizgi(Vector2(-WALL_X, WALL_Z1 - 0.4), Vector2(WALL_X, WALL_Z1 - 0.4), 1.4, Zemin.TEMAS, 0.8)
	_asin_cizgi(Vector2(-WALL_X, WALL_Z0 + 0.4), Vector2(WALL_X, WALL_Z0 + 0.4), 1.4, Zemin.TEMAS, 0.8)


# ---------------------------------------------------------------- avlu duvarları ve kapı

## Avlu duvarı parçaları (edirne_avlu_duvari 4 m: ara taş + tuğla şerit, kiremit başlıklı): her kenar eşit parçalara
## bölünür (3,4–4,6 m, ±%15), kalınlık 0,8; köşelerde kenarlar birbirinin içine biner (bindirme duvarın içinde gizli).
## Çarpışma bugünkü kutular (görünmez katı). Kapı edirne_saray_kapisi2 (yaz, karsız; iki kuleli taş kapı): boy 6,2,
## en ≈ 7,75, derinlik ≈ 2,6; açıklık ≈ 2,1 × 3,2 (kanatlar kapalı).
func _duvarlar() -> void:
	var x0 := -WALL_X
	var x1 := WALL_X
	var segs := [
		[Vector3(x1 - x0 + 1.6, WALL_H, 0.8), Vector3(0, WALL_H * 0.5, WALL_Z1)],
		[Vector3(0.8, WALL_H, WALL_Z1 - WALL_Z0), Vector3(x0, WALL_H * 0.5, (WALL_Z0 + WALL_Z1) * 0.5)],
		[Vector3(0.8, WALL_H, WALL_Z1 - WALL_Z0), Vector3(x1, WALL_H * 0.5, (WALL_Z0 + WALL_Z1) * 0.5)],
		[Vector3(x1 - 2.2 + 0.8, WALL_H, 0.8), Vector3((x1 + 2.2) * 0.5 + 0.2, WALL_H * 0.5, WALL_Z0)],
		[Vector3(x1 - 2.2 + 0.8, WALL_H, 0.8), Vector3(-(x1 + 2.2) * 0.5 - 0.2, WALL_H * 0.5, WALL_Z0)],
	]
	for sg: Array in segs:
		# çarpışma kutusu duvarın gölgesini de atar (yalnız gölge): parçaların birleşim yerleri ve dış hatları ince gölge
		# çizgisi bırakıyordu (eğik koyu çizgiler)
		var kb := _kati(sg[0], sg[1])
		var km := kb.get_child(0) as MeshInstance3D
		km.visible = true
		km.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var kg := 2.8                 # kapı kemerinin yarı eni
	_duvar_dizisi(Vector3(x0 - 0.4, 0, WALL_Z1), Vector3(x1 + 0.4, 0, WALL_Z1), 1)
	_duvar_dizisi(Vector3(x0, 0, WALL_Z0 - 0.385), Vector3(x0, 0, WALL_Z1 - 0.4), 2)
	_duvar_dizisi(Vector3(x1, 0, WALL_Z0 - 0.385), Vector3(x1, 0, WALL_Z1 - 0.4), 3)
	_duvar_dizisi(Vector3(KAPI_GOVDE, 0, WALL_Z0), Vector3(x1 + 0.36, 0, WALL_Z0), 4)
	_duvar_dizisi(Vector3(-KAPI_GOVDE, 0, WALL_Z0), Vector3(x0 - 0.36, 0, WALL_Z0), 5)
	# Kapı: sivri kemerli taş kapı, iki yanda kubbeli kule (kanatlar modelde). edirne_saray_kapisi'nin çatısı karlı
	# (yaz sahnesinde kar gibi görünüyordu); bu model yaz için üretilmiş. Duvar uçları kulelerin içinde, içeri ≈ 0,5 m taşar.
	var ad := "edirne_saray_kapisi2"
	var yaw := 0.0 if _uzun_x(ad) else 90.0
	var h := {"uyum": "boy", "boy": 6.2, "kat": "tas", "gomme": 0.06}
	var gm := GModel.koy(self, ad, GATE + Vector3(0, 0, -0.8), yaw + KAPI_YAW, h)
	# Kapı kanadının çarpışması (kapalı; Halil ile muhafızlar içeriden gelir) ve kemerin yan ayakları
	var door := _kati(Vector3(3.6, 3.4, 0.25), GATE + Vector3(0, 1.7, -0.8))
	door.set_meta("no_climb", true)
	for s: float in [-1.0, 1.0]:
		_kati(Vector3(1.0, 6.2, 1.6), GATE + Vector3(s * (kg - 0.5), 3.1, -0.8))
	if gm == null:
		push_warning("EDIRNE32 kapı modeli kurulamadı")


## Kapı modelinin ön yüzünü avluya (+z) çeviren ek dönüş (stüdyo karesine göre)
const KAPI_YAW := 180.0
## Duvarın kapı yapısına girdiği yer (orta gövdenin yarı eni ≈ 1,6, kuleler ±1,6..±3,9: duvar ucu kulenin içinde gizli)
const KAPI_GOVDE := 1.9


## a → b boyunca duvar parçaları. tohum: parça çeşidi (yaw 0/180 sırayla, boyca hafif ölçek farkı yok: boy WALL_H sabit)
func _duvar_dizisi(a: Vector3, b: Vector3, tohum: int) -> void:
	var ad := "edirne_avlu_duvari"
	var L := a.distance_to(b)
	# parça boyu: model boyu WALL_H'ye tekdüze ölçeklenince uzunluğu (≈6,8 m); kenar eşit parçalara (±%15)
	var ab0 := GModel.kutu(ad)
	var uz0 := maxf(ab0.size.x, ab0.size.z) * (WALL_H + 0.08) / ab0.size.y
	var n := maxi(1, int(round(L / uz0)))
	var pl := L / n
	var dir := (b - a) / L
	var ab := GModel.kutu(ad)
	var uzx := ab.size.x >= ab.size.z
	var h := GModel.gercek_hedef(ad, {"kat": "tas", "gomme": 0.08, "golge": false})
	var s := float(h["olcek"])
	var uzun := (ab.size.x if uzx else ab.size.z) * s
	var kalin := (ab.size.z if uzx else ab.size.x) * s
	var boy := ab.size.y * s
	var along_x := absf(dir.x) > 0.5
	var yaw := 0.0 if along_x == uzx else 90.0
	for i in n:
		var c := a + dir * (pl * (i + 0.5))
		var g := GModel.koy(self, ad, c, yaw + (180.0 if (i + tohum) % 2 == 1 else 0.0), h)
		if g == null:
			continue
		# tutucu yerelinde: uzun eksen parça boyuna, kalınlık 0,8'e, boy WALL_H'ye (taban gömmesi dahil)
		# doğu ve batı kenarları 1,2 cm yüksek: köşe bindirmesinde başlıklar eş düzlem olmasın
		# parçalar uçlarda 6'şar cm bindirir (model uçları dik değil: uç uca dizilince birleşimde ince aralık açılıyordu);
		# bindirmede eş düzlem yüz kalmasın diye tek sıradakiler 1,6 cm kalın, başlıkları 6 mm yüksek
		var tek := (i + tohum) % 2 == 1
		var fb := (WALL_H + 0.08 + (0.012 if tohum == 2 or tohum == 3 else 0.0) + (0.006 if tek else 0.0)) / boy
		var fu := (pl + 0.12) / uzun
		var fk := (0.8 + (0.016 if tek else 0.0)) / kalin
		g.scale = Vector3(fu, fb, fk) if uzx else Vector3(fk, fb, fu)
		if tek:
			g.position.y += 0.003      # bindirmedeki yatay silmeler de eş düzlem olmasın


# ---------------------------------------------------------------- havuz

## Büyük havuz: mermer kenar (dokulu, kontursuz), dip mermer plakalar (suyun altında yosunlu), su aynı. Ortadaki eski
## fıskiye (mantar masa + üst üste saydam toplar) yerine kenar mermerinden lale ağızlı fıskiye başı ve ince, küçük
## damlalı su sütunu (parçacık; kameraya yakın solar). Fıskiye başı çarpışmasız. Çarpışma, su yüksekliği, Tolga'nın
## düşüp çıkma yolu değişmez.
func _havuz() -> void:
	var p := POOL
	var hx := POOL_SIZE.x * 0.5
	var hz := POOL_SIZE.y * 0.5
	var dip := Props.solid(self, Vector3(POOL_SIZE.x, 0.1, POOL_SIZE.y), p + Vector3(0, -0.05, 0), Color("6a8a8a"))
	dip.get_child(0).visible = false
	EdirneDoku.duzlem(self, p + Vector3(0, 0.006, 0), Vector3(POOL_SIZE.x, 0, 0), Vector3(0, 0, -POOL_SIZE.y),
		EdirneDoku.mat("havuz_dibi"), Vector2(2.0, 2.0), "HavuzDibi")
	for s: Array in [[Vector3(POOL_SIZE.x + 0.7, RIM_H, 0.35), Vector3(0, RIM_H * 0.5, hz + 0.17)],
			[Vector3(POOL_SIZE.x + 0.7, RIM_H, 0.35), Vector3(0, RIM_H * 0.5, -hz - 0.17)],
			[Vector3(0.35, RIM_H, POOL_SIZE.y - 0.012), Vector3(hx + 0.17, RIM_H * 0.5, 0)],
			[Vector3(0.35, RIM_H, POOL_SIZE.y - 0.012), Vector3(-hx - 0.17, RIM_H * 0.5, 0)]]:
		(EdirneDoku.kati(self, s[0], p + (s[1] as Vector3), C_MARBLE, "marble").get_child(0) as Node3D).visible = false
	# Silmeli, derzli mermer kenar ve kıpırdayan su (dört beyaz kutu ile düz mavi levhaydı)
	Kosk.havuz_kenari(self, p, POOL_SIZE, RIM_H, 0.345, WATER_Y)
	Kosk.havuz_suyu(self, p + Vector3(0, WATER_Y, 0), POOL_SIZE)
	fountain = Node3D.new()
	fountain.name = "Fiskiye"
	fountain.position = p
	add_child(fountain)
	# Fıskiye başı: dipten yükselen ince mermer gövde, bilezik, lale ağzı (taç yaprakları dışa açılan kâse)
	EdirneDoku.silindir(fountain, 0.1, 0.36, Vector3(0, 0.2, 0), C_MARBLE, "marble", 12, 0.07)
	EdirneDoku.silindir(fountain, 0.095, 0.035, Vector3(0, 0.39, 0), C_MARBLE.darkened(0.06), "marble", 12)
	EdirneDoku.silindir(fountain, 0.045, 0.1, Vector3(0, 0.455, 0), C_MARBLE, "marble", 12, 0.13)
	for k in 6:
		var a := TAU * k / 6.0
		var yp := EdirneDoku.silindir(fountain, 0.035, 0.09, Vector3(cos(a) * 0.1, 0.5, sin(a) * 0.1), C_MARBLE, "marble", 6, 0.005)
		yp.rotation = Vector3(0, -a, 0)
		yp.rotate_object_local(Vector3(0, 0, 1), deg_to_rad(-28.0))
	# Su: ince, saydam damlalar (ağızdan 0,5 m yükselip havuza düşer); kameraya yakın solar
	_damla = CPUParticles3D.new()
	_damla.name = "FiskiyeSuyu"
	_damla.position = Vector3(0, 0.52, 0)
	_damla.amount = 90
	_damla.lifetime = 0.75
	_damla.preprocess = 1.0
	_damla.direction = Vector3.UP
	_damla.spread = 5.0
	_damla.initial_velocity_min = 2.9
	_damla.initial_velocity_max = 3.3
	_damla.gravity = Vector3(0, -9.8, 0)
	_damla.scale_amount_min = 0.6
	_damla.scale_amount_max = 1.2
	var sm := SphereMesh.new()
	sm.radius = 0.011
	sm.height = 0.03
	sm.radial_segments = 6
	sm.rings = 3
	var dmm := StandardMaterial3D.new()
	dmm.albedo_color = Color(0.86, 0.94, 1.0, 0.55)
	dmm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	dmm.distance_fade_min_distance = 0.6
	dmm.distance_fade_max_distance = 2.4
	sm.material = dmm
	_damla.mesh = sm
	_damla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fountain.add_child(_damla)


# ---------------------------------------------------------------- bahçe

## Has bahçe: dört çınar (TREES; çarpışma gövde kutusu), duvar diplerinde serviler (aralık 2,4–3,2 m, boy %85–110,
## dönüş tohumlu: özdeş dizi yok), meyve ağaçları (elma; narlar için de elma %80–95: nar modeli yok), yol kenarlarında
## şimşir bordürler (2 m parçalar bindirerek; geçişler açık), lale ve gül tarhları, asma çardağı (altında yastıklı sedir
## ve bakır sini), havuza bakan taş sekiler, batı yarıda ayrı süs havuzu (edirne_fiskiye, 3 m), çınar altında okuma
## halısı ve minder. Ağaç dipleri ve tarh çevreleri zemin maskesinde (toprak, çiğnenmiş çim).
func _bahce() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1444
	# Çınarlar
	for i in TREES.size():
		var tp: Vector3 = TREES[i]
		# kuzeydekiler (köşklerin yanında) ×0,78–0,82: taç saçak yüksekliğinde köşklerden ≥ 0,1 m uzak (kesit: taç 0,25 boyda
		# başlar, saçak hizasında yarıçap boyun %40–45'i); güneydekiler ×0,92–1,05
		var cc := rng.randf_range(0.78, 0.82) if tp.z > 0.0 else rng.randf_range(0.92, 1.05)
		# ASCI 44: hazır modelin yaprakları top top taş gibi duruyordu; oyunun öbür yerlerindeki yaprak kümeli çınar, aynı boyda
		var don := rng.randf_range(0.0, 360.0)
		if Scenery.AgacKume.acik():
			Kosk.cinar(self, tp - Vector3(0, 0.06, 0), _olcu("edirne_cinar", {"carpan": cc}).y, deg_to_rad(don), i)
		else:
			_koy("edirne_cinar", tp, don, {"kat": "bitki", "gomme": 0.12, "carpan": cc})
		_kati(Vector3(0.8, 4.0, 0.8), tp + Vector3(0, 2.0, 0))
		_asin_daire(Vector2(tp.x, tp.z), 1.6, Zemin.TEMAS, 0.7)
		_asin_daire(Vector2(tp.x, tp.z), 2.6, Zemin.YOL, 0.35)
	LoadingScreen.nabiz("edirne_cinar")
	# Okuma halısı ve minder (çınarın altında): kilim modeli, minder modeli
	var rp := READ_SPOT
	var hg := _koy("otag_ici_hali2", rp, 0.0, {"carpan": 1.8 / 6.0, "kat": "kumas", "gomme": -0.003})
	if hg:
		hg.scale = Vector3(1.0, 0.02 / maxf(_olcu("otag_ici_hali2", {"carpan": 1.8 / 6.0}).y, 0.001), 1.0)     # kilim 2 cm (model kalın)
	_koy("edirne_minder", rp + Vector3(0.75, 0, 0.45), 18.0, {"carpan": 0.72, "kat": "kumas", "gomme": 0.0})
	# Serviler: doğu duvarı (kütüphane köşkünün arkası boş), batı duvarının kuzey yarısı
	var cy: Array = []
	var z := -16.0
	while z < 19.0:
		if not (z > LIB.z - LIB_SIZE.y * 0.5 - 1.5 and z < LIB.z + LIB_SIZE.y * 0.5 + 1.5):
			cy.append(Vector3(WALL_X - 1.6, 0, z))
		z += rng.randf_range(2.4, 3.2)
	z = 6.0
	while z < 19.0:
		cy.append(Vector3(-WALL_X + 1.6, 0, z))
		z += rng.randf_range(2.4, 3.2)
	for cp: Vector3 in cy:
		_silindir_kati(0.45, 3.0, cp)      # gövde ve alt dallar; duvarla arası açık (arkasında oyuncu sıkışmaz)
		_koy("edirne_servi", cp, rng.randf_range(0.0, 360.0), {"kat": "bitki", "gomme": 0.1, "carpan": rng.randf_range(0.85, 1.1)})
		_asin_daire(Vector2(cp.x, cp.z), 0.9, Zemin.TEMAS, 0.6)
	LoadingScreen.nabiz("edirne_servi")
	# Meyve ağaçları (elma; eskiden nar olanlar biraz kısa). Gül tarhlarının arkasındakiler tarhın dışına alındı.
	for tr: Array in [[Vector3(18.5, 0, 9.5), true], [Vector3(11.5, 0, 17.2), true], [Vector3(-11.0, 0, 17.0), false],
			[Vector3(-16.5, 0, 10.0), false], [Vector3(17.8, 0, -12.4), true], [Vector3(9.0, 0, -16.6), false],
			[Vector3(-8.6, 0, -16.6), false]]:
		var tp: Vector3 = tr[0]
		var c := rng.randf_range(0.8, 0.95) if tr[1] else rng.randf_range(0.92, 1.08)
		var don := rng.randf_range(0.0, 360.0)
		if Scenery.AgacKume.acik():
			Kosk.cinar(self, tp - Vector3(0, 0.05, 0), _olcu("edirne_elma_agaci", {"carpan": c}).y * 1.08, deg_to_rad(don), 1 + int(don) % 2)
		else:
			_koy("edirne_elma_agaci", tp, don, {"kat": "bitki", "gomme": 0.08, "carpan": c})
		_kati(Vector3(0.3, 2.0, 0.3), tp + Vector3(0, 1.0, 0))
		_asin_daire(Vector2(tp.x, tp.z), 0.9, Zemin.TEMAS, 0.6)
	# Gül tarhları: güney duvarı boyunca
	for side: float in [-1.0, 1.0]:
		for k in 5:
			var bed := Vector3(side * (4.2 + k * 3.3), 0.0, -14.5)
			if absf(bed.x) > WALL_X - 2.0:
				continue
			_tarh("edirne_gul_tarhi", bed, Vector2(3.0, 1.2), rng)
	# Lale tarhları
	for bed: Array in [[Vector3(15.5, 0, 12.0), Vector2(4.0, 1.8)], [Vector3(15.0, 0, 15.6), Vector2(3.6, 1.7)],
			[Vector3(-7.5, 0, -9.0), Vector2(3.2, 1.6)], [Vector3(-7.2, 0, -12.1), Vector2(3.0, 1.5)], [Vector3(13.0, 0, -9.5), Vector2(3.6, 1.6)]]:
		_tarh("edirne_lale_tarhi", bed[0], bed[1], rng)
	LoadingScreen.nabiz("edirne_tarh")
	# Asma çardağı: altında yastıklı sedir ve bakır sini
	var pg := Vector3(-14.0, 0, 14.0)
	_koy("edirne_asma_cardagi", pg, 0.0, {"kat": "ahsap", "gomme": 0.06})
	_koy("edirne_sedir_yastikli", pg + Vector3(0, 0, 0.75), SEDIR_YAW, {"kat": "ahsap", "gomme": 0.04})
	_koy("edirne_bakir_sini", pg + Vector3(0, 0, -0.45), 0.0, {"kat": "metal", "gomme": 0.0})
	_kati(Vector3(2.4, 0.6, 0.85), pg + Vector3(0, 0.3, 0.75))
	_kati(Vector3(0.5, 0.6, 0.5), pg + Vector3(0, 0.3, -0.45))      # sini
	var cd := _olcu("edirne_asma_cardagi")
	for k in 4:      # çardağın dört direği (model kesiti: direk ekseni enin %40,4'ünde)
		_kati(Vector3(0.2, 2.2, 0.2), pg + Vector3((-1.0 if k % 2 == 0 else 1.0) * cd.x * 0.404, 1.1, (-1.0 if k < 2 else 1.0) * cd.z * 0.404))
	_asin_daire(Vector2(pg.x, pg.z), 1.9, Zemin.YOL, 0.55)
	# Süs havuzu (fıskiyeli sekizgen mermer havuz, eni 3 m): batı yarıda, yürüme çizgilerinin dışında, büyük havuzdan
	# ≥ 6 m. Çarpışma havuzun ayak izi (alçak).
	var fp := SUS_HAVUZU
	var fh := {"kat": "tas", "gomme": 0.04}
	fh["carpan"] = 3.0 / maxf(_olcu("edirne_fiskiye").x, _olcu("edirne_fiskiye").z)
	_koy("edirne_fiskiye", fp, 22.5, fh)
	_kati(Vector3(2.5, 0.5, 2.5), fp + Vector3(0, 0.25, 0))
	_asin_daire(Vector2(fp.x, fp.z), 2.2, Zemin.TEMAS, 0.7)
	# Şimşir bordürler: yolların kenarında, geçişler açık; 2 m parçalar uç uca bindirerek (son parça kısaltılmaz)
	for hs: Array in [[Vector3(1.25, 0, 7.65), Vector3(0.42, 0.5, 5.3)], [Vector3(-1.25, 0, 7.65), Vector3(0.42, 0.5, 5.3)],
			[Vector3(-1.25, 0, -8.5), Vector3(0.42, 0.5, 7.0)], [Vector3(1.25, 0, -8.0), Vector3(0.42, 0.5, 6.0)],
			[Vector3(7.5, 0, 2.25), Vector3(4.0, 0.5, 0.42)], [Vector3(7.0, 0, -0.25), Vector3(3.0, 0.5, 0.42)],
			[Vector3(-8.25, 0, 0.25), Vector3(5.5, 0.5, 0.42)], [Vector3(-7.5, 0, -2.25), Vector3(5.0, 0.5, 0.42)]]:
		var hc: Vector3 = hs[0]
		var hz: Vector3 = hs[1]
		var ln := maxf(hz.x, hz.z)
		var dir := Vector3(1, 0, 0) if hz.x > hz.z else Vector3(0, 0, 1)
		Kosk.cit(self, hc, hz, int(ln * 10.0 + hc.x + dir.x))      # model pürüzsüz boru gibiydi
		var hb := _kati(hz, hc + Vector3(0, hz.y * 0.5, 0))
		hb.set_meta("no_climb", true)
	LoadingScreen.nabiz("edirne_simsir")
	for k: Array in Kosk.duvar_susu(self, WALL_X - 0.4, WALL_Z1 - 0.4):      # payanda ve çeşmenin çarpışması
		_kati(k[0], k[1]).set_meta("no_climb", true)
	if not Scenery.HALK0:
		Kosk.avlu_kisileri(self)
		var kl := _koy("otag_ici_hali2", Vector3(-5.2, 0, 4.45), 90.0, {"carpan": 1.8 / 6.0, "kat": "kumas", "gomme": -0.003})
		if kl:
			kl.scale = Vector3(1.0, 0.02 / maxf(_olcu("otag_ici_hali2", {"carpan": 1.8 / 6.0}).y, 0.001), 1.0)
		_koy("otag_ici_rahle", Vector3(-5.2, 0.02, 4.45), 90.0, {"uyum": "boy", "boy": 0.35, "kat": "ahsap", "gomme": 0.0})
		var dt := Dressing.new(1444)
		for tk: Array in [[Vector3(9.05, 0, -4.95), 0.3], [Vector3(9.5, 0, -4.65), 1.2], [Vector3(11.0, 0, -8.2), 0.7]]:
			dt.at(tk[0], tk[1]).amphora(Vector3.ZERO)
			_silindir_kati(0.18, 0.7, tk[0])
		dt.build(self)
	# Taş sekiler: havuza bakan iki seki, çınarların önünde (gövde z -5,2'ye kadar geliyor; yürüyüş çizgisi z -3,8)
	for bx: float in [-7.6, 7.6]:
		_koy("edirne_tas_seki", Vector3(bx, 0, -4.75), SEKI_YAW, {"kat": "tas", "gomme": 0.04})
		_kati(Vector3(2.0, 0.5, 0.6), Vector3(bx, 0.25, -4.75))


## Ayakta duran ince şeylerin (servi, testi) görünmez katısı
func _silindir_kati(r: float, h: float, p: Vector3) -> void:
	var b := StaticBody3D.new()
	b.set_meta("no_climb", true)
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = h
	c.shape = s
	c.position = Vector3(0, h * 0.5, 0)
	b.add_child(c)
	b.position = p
	add_child(b)


## Süs havuzunun yeri (bahçenin batı yarısı, Dershâne'nin batısı; çınar ve çardağın arasında)
const SUS_HAVUZU := Vector3(-8.8, 0.0, 11.4)
## Model yönleri (stüdyo karelerine göre): sedirin arkası kuzeye (oturan güneye, siniye bakar); seki yüzü kuzeye (havuza)
const SEDIR_YAW := 90.0
const SEKI_YAW := 90.0


## Tarh modeli: uzun ekseni x'e, ayak izi eski tarhın boyuna yakın (en çok ±%15); çevresinde toprak eteği
func _tarh(ad: String, c: Vector3, sz: Vector2, rng: RandomNumberGenerator) -> void:
	var m := _olcu(ad)
	var uz := maxf(m.x, m.z)
	var carpan := clampf(sz.x / uz, 0.85, 1.15)
	var yaw := (0.0 if _uzun_x(ad) else 90.0) + (180.0 if rng.randf() < 0.5 else 0.0)
	_koy(ad, c, yaw, {"kat": "bitki", "gomme": 0.03, "carpan": carpan})
	_asin_kutu(Vector2(c.x, c.z), Vector2(uz * carpan * 0.5, minf(m.x, m.z) * carpan * 0.5), 0.3)


# ---------------------------------------------------------------- köşk kabukları (dokulu, kontursuz)

const C_SIVA := Color("efe6d2")

## Köşk kabuğu: yükseltilmiş ahşap döşeme, sıva duvarlar, ahşap dikmeler, saçak tahtası, kiremit çatı (modeli yok:
## G32 DÜZELTME 3, dokulu prosedürel; düz renk ve dış hat yok)
func _kosk_doseme(c: Vector3, sz: Vector2) -> void:
	EdirneDoku.kati(self, Vector3(sz.x, FLOOR_H, sz.y), c + Vector3(0, FLOOR_H * 0.5, 0), C_WOOD, "wood")
	# üstü: ahşap döşeme tahtaları (oyunun mekân dokusu, 1,5 m karo), döşemenin 4 mm üstünde
	if MekanDoku.var_mi("ahsap_doseme"):
		MekanDoku.zemin(self, c + Vector3(0, FLOOR_H + 0.004, 0), sz - Vector2(0.02, 0.02), "ahsap_doseme", Color("d8b894"))


## Boyalı ahşap tavan (kalem işi; tek düzlem, yüzü aşağı)
func _tavan(c: Vector3, sz: Vector2, y: float) -> void:
	EdirneDoku.duzlem(self, Vector3(c.x, y, c.z), Vector3(sz.x, 0, 0), Vector3(0, 0, sz.y), EdirneDoku.mat("tavan"), Vector2(0.6, 0.6), "Tavan")


## Kafesli pencere (duvar iç yüzünde): açık cam (hafif ışıyan), önünde alfa dokulu kafes, ahşap çerçeve.
##   at: pencerenin ortası (iç yüz), out: odaya bakan yön, w × h: açıklık. dis: duvarın dış yüzü (cam koyu, ışımaz)
func _kafesli_pencere(at: Vector3, out: Vector3, w: float, h: float, dis := false) -> void:
	var yan := Vector3(-out.z, 0, out.x)        # out × up'ın tersi: düzlemin u yönü (yüz out'a bakar)
	var u := Vector3(out.z, 0, -out.x) * w
	if u.cross(Vector3(0, h, 0)).dot(out) < 0.0:
		u = -u
	EdirneDoku.duzlem(self, at + out * 0.004, u, Vector3(0, h, 0), EdirneDoku.mat("cam", Color("2c333c")) if dis else EdirneDoku.mat("cam", Color.WHITE, false, 0.35), Vector2(w, h), "PencereCam")
	EdirneDoku.duzlem(self, at + out * 0.022, u, Vector3(0, h, 0), EdirneDoku.mat("kafes", Color.WHITE, true, 0.0, true), Vector2(0.24, 0.24), "Kafes")
	var ax := yan.abs()
	var ox := out.abs()
	EdirneDoku.kutu(self, ax * (w + 0.16) + ox * 0.1 + Vector3(0, 0.08, 0), at + out * 0.05 + Vector3(0, -h * 0.5 - 0.04, 0), C_WOOD_DARK, "wood")
	EdirneDoku.kutu(self, ax * (w + 0.16) + ox * 0.07 + Vector3(0, 0.07, 0), at + out * 0.035 + Vector3(0, h * 0.5 + 0.035, 0), C_WOOD_DARK, "wood")
	for s: float in [-1.0, 1.0]:
		EdirneDoku.kutu(self, ax * 0.07 + ox * 0.07 + Vector3(0, h, 0), at + out * 0.035 + yan * s * (w * 0.5 + 0.035), C_WOOD_DARK, "wood")


## Revzen: renkli camlı yuvarlak pencere (alfa dokulu, ışıyan tek düzlem); face: odaya bakan yön (dis: dışarıya, sönük)
func _revzen_yeni(p: Vector3, face: Vector3, r: float, dis := false) -> void:
	var u := Vector3(face.z, 0, -face.x) * (r * 2.0)
	if u.cross(Vector3(0, 1, 0)).dot(face) < 0.0:
		u = -u
	EdirneDoku.duzlem(self, p + face * 0.006, u, Vector3(0, r * 2.0, 0), Kosk.revzen_dis() if dis else Kosk.revzen(), Vector2(-1, -1), "Revzen")


## Duvara düzlem (yüzü out'a): merkez, en (yatay), boy; malzeme ve karo
func _duvar_duzlem(c: Vector3, out: Vector3, en: float, boy: float, m: Material, karo: Vector2, ad: String) -> MeshInstance3D:
	var u := Vector3(out.z, 0, -out.x) * en
	if u.cross(Vector3(0, 1, 0)).dot(out) < 0.0:
		u = -u
	return EdirneDoku.duzlem(self, c, u, Vector3(0, boy, 0), m, karo, ad)


## Tavandan sarkan kandillik (edirne_kandillik): tepesi tavanda (askısı modelde ya da ince zincir), altı y_alt'ta
func _kandillik(p: Vector3, tavan_y: float, carpan := 1.0) -> void:
	var m := _olcu("edirne_kandillik", {"carpan": carpan})
	var y0 := minf(tavan_y - m.y, p.y)
	_koy("edirne_kandillik", Vector3(p.x, y0, p.z), 0.0, {"kat": "metal", "gomme": 0.0, "carpan": carpan})
	var ust := y0 + m.y
	if tavan_y - ust > 0.02:
		EdirneDoku.silindir(self, 0.008, tavan_y - ust + 0.02, Vector3(p.x, (ust + tavan_y) * 0.5, p.z), Color("8a6a2a"), "", 6)


# ---------------------------------------------------------------- Dershâne (yeni)

## Dershâne: kabuk dokulu (ahşap döşeme, sıva duvar, ahşap dikmeler, kiremit çatı, boyalı tavan); içeride İznik çini
## kuşağı (çini dokulu düzlem), iki kafesli pencere, köşe kitaplığı (edirne_kitaplik), halka avize (edirne_kandillik),
## halı (otag_ici_buyuk_hali), minderler (edirne_minder, oturma kalınlığına basık), rahleler (otag_ici_rahle 0,35 m),
## hat levhası (edirne_hat_levhasi; "Rabbi zidnî ilmâ" yazısı modelde), değnek iki ahşap çivide. Sahne noktaları aynı.
func _dershane_yeni() -> void:
	var c := DERS
	var hx := DERS_SIZE.x * 0.5
	var hz := DERS_SIZE.y * 0.5
	_kosk_doseme(c, DERS_SIZE)
	var sv := Kosk.siva(global_position.y + FLOOR_H + 3.12, global_position.y + FLOOR_H)
	var ks: Array = []
	var ts: Array = []
	var gz := func(b: Node) -> void: (b.get_child(0) as Node3D).visible = false
	var sr := func(b: Node) -> void: (b.get_child(0) as MeshInstance3D).material_override = sv
	sr.call(EdirneDoku.kati(self, Vector3(DERS_SIZE.x, 3.2, 0.3), c + Vector3(0, FLOOR_H + 1.6, hz - 0.15), C_SIVA, "plaster"))
	for s: float in [-1.0, 1.0]:
		sr.call(EdirneDoku.kati(self, Vector3(0.3, 3.2, DERS_SIZE.y * 0.55 - 0.3), c + Vector3(s * (hx - 0.15), FLOOR_H + 1.6, hz * 0.45 - 0.15), C_SIVA, "plaster"))
		gz.call(EdirneDoku.kati(self, Vector3(0.28, 3.2, 0.28), c + Vector3(s * (hx - 0.2), FLOOR_H + 1.6, -hz + 0.2), C_WOOD_DARK, "wood"))
		gz.call(EdirneDoku.kati(self, Vector3(0.24, 3.2, 0.24), c + Vector3(s * 1.6, FLOOR_H + 1.6, -hz + 0.2), C_WOOD_DARK, "wood"))
		Kosk.dikme(ks, ts, c + Vector3(s * (hx - 0.2), FLOOR_H, -hz + 0.2), 3.15, Vector3.RIGHT, Color("6a4527"), s > 0.0, s < 0.0)
		Kosk.dikme(ks, ts, c + Vector3(s * 1.6, FLOOR_H, -hz + 0.2), 3.15, Vector3.RIGHT, Color("6a4527"))
	EdirneDoku.kutu(self, Vector3(DERS_SIZE.x + 1.6, 0.3, DERS_SIZE.y + 1.6), c + Vector3(0, FLOOR_H + 3.3, 0), C_WOOD_DARK, "wood")
	Kosk.dikme_kur(self, ks, ts)
	Kosk.kirma_cati(self, Vector3(DERS_SIZE.x + 2.0, 1.7, DERS_SIZE.y + 2.0), c + Vector3(0, FLOOR_H + 4.3, 0))      # oluklu kiremit ağı zaten var; düz boya örtüyordu
	# Basamak (güney): kesme taş
	EdirneDoku.kati(self, Vector3(2.4, FLOOR_H * 0.5, 0.5), c + Vector3(0, FLOOR_H * 0.25, -hz - 0.25), C_STONE, "ashlar")
	_asin_kutu(Vector2(c.x, c.z), Vector2(hx, hz), 0.9)
	# Boyalı tavan
	_tavan(c, Vector2(DERS_SIZE.x - 0.4, DERS_SIZE.y - 0.2), FLOOR_H + 3.13)
	# İznik çini kuşağı (arka ve yan duvarlar) ve üstünde firuze bordür
	var y_c := FLOOR_H + 0.75
	var cini := EdirneDoku.mat("cini")
	var bordur := EdirneDoku.mat("cini_bordur")
	_duvar_duzlem(Vector3(c.x, y_c, c.z + hz - 0.31), Vector3(0, 0, -1), DERS_SIZE.x - 0.7, 0.9, cini, Vector2(0.3, 0.3), "Cini")
	_duvar_duzlem(Vector3(c.x, FLOOR_H + 1.24, c.z + hz - 0.31), Vector3(0, 0, -1), DERS_SIZE.x - 0.7, 0.08, bordur, Vector2(0.32, 0.08), "CiniBordur")
	for s: float in [-1.0, 1.0]:
		var zc := c.z + hz * 0.45 + 0.05
		_duvar_duzlem(Vector3(c.x + s * (hx - 0.31), y_c, zc), Vector3(-s, 0, 0), DERS_SIZE.y * 0.55 - 0.5, 0.9, cini, Vector2(0.3, 0.3), "Cini")
		_duvar_duzlem(Vector3(c.x + s * (hx - 0.31), FLOOR_H + 1.24, zc), Vector3(-s, 0, 0), DERS_SIZE.y * 0.55 - 0.5, 0.08, bordur, Vector2(0.32, 0.08), "CiniBordur")
		# Kafesli pencere (yan duvarlarda)
		_kafesli_pencere(Vector3(c.x + s * (hx - 0.3), FLOOR_H + 2.0, c.z + hz * 0.45), Vector3(-s, 0, 0), 0.8, 0.9)
		_kafesli_pencere(Vector3(c.x + s * hx, FLOOR_H + 2.0, c.z + hz * 0.45), Vector3(s, 0, 0), 0.8, 0.9, true)
	# Halı, hocanın postu, minderler
	_hali("otag_ici_buyuk_hali", c + Vector3(0, FLOOR_H, 0.2), HALI_YAW, {"uyum": "ayak", "ayak": Vector2(6.6, 4.2), "kat": "kumas", "gomme": -0.004, "doygunluk": 0.72})
	_minder(HOCA_SPOT + Vector3(0, 0, 0.1), 1.25, 0.05, 0.0)
	_minder(MEHMED_DERS, 0.9, 0.07, 8.0)
	_minder(TOLGA_DERS, 0.9, 0.07, -6.0)
	# Rahleler (öğrencilerin önünde; hocanınki kendi önünde, ters yöne)
	for rx: float in [0.7, -1.3]:
		_koy("otag_ici_rahle", Vector3(rx, FLOOR_H, 14.6), RAHLE_YAW, {"uyum": "boy", "boy": 0.35, "kat": "ahsap", "gomme": 0.0})
	_koy("otag_ici_rahle", HOCA_SPOT + Vector3(0, 0, -0.95), RAHLE_YAW + 180.0, {"uyum": "boy", "boy": 0.35, "kat": "ahsap", "gomme": 0.0})
	# Köşe kitaplığı (arka duvarın batı ucu)
	var kd := _olcu("edirne_kitaplik", KITAPLIK_EK)
	_raf(c + Vector3(-hx + 0.3 + maxf(kd.x, kd.z) * 0.5 + 0.05, FLOOR_H, hz - 0.3 - minf(kd.x, kd.z) * 0.5 - 0.02), Vector3(0, 0, -1))
	# Halka avize
	_kandillik(c + Vector3(0, FLOOR_H + 2.35, 0.4), FLOOR_H + 3.12)
	# Hat levhası (arka duvar)
	var hl := _olcu("edirne_hat_levhasi", {"carpan": 2.0})
	_koy("edirne_hat_levhasi", c + Vector3(0, FLOOR_H + 2.3 - hl.y * 0.5, hz - 0.3 - minf(hl.x, hl.z) * 0.5 - 0.005), LEVHA_YAW,
		{"kat": "ahsap", "gomme": 0.0, "carpan": 2.0})
	# Değnek: duvarda iki ahşap çivinin üstünde
	rod = Node3D.new()
	rod.position = c + Vector3(2.4, FLOOR_H + 1.72, hz - 0.37)
	rod.rotation_degrees = Vector3(0, 0, 90)      # yatay (eğik ince çubuk havada duruyor sanılıyordu)
	add_child(rod)
	Kosk.degnek(rod)
	Kosk.degnek_askisi(self, rod.position, c.z + hz - 0.3)


## Model yönleri (stüdyo karelerine göre ayarlanır)
const HALI_YAW := 0.0
const RAHLE_YAW := 90.0
const LEVHA_YAW := 90.0


## Halı: modeli ayak izine oturtur, kalınlığı 2 cm'ye basar (modeller kalın)
func _hali(ad: String, p: Vector3, yaw: float, ek: Dictionary) -> void:
	var e := ek.duplicate()
	e["gomme"] = 0.0
	var g := _koy(ad, p + Vector3(0, 0.007, 0), yaw, e)      # döşeme tahtalarının (4 mm) üstünde
	if g:
		g.scale = Vector3(1.0, 0.02 / maxf(_olcu(ad, e).y, 0.001), 1.0)


## Oturma minderi: edirne_minder, kalınlığı `kalin` m'ye basık (oturan FLOOR_H'de: gömülmez)
func _minder(p: Vector3, carpan: float, kalin: float, yaw: float) -> void:
	var g := _koy("edirne_minder", p, yaw, {"kat": "kumas", "gomme": 0.0, "carpan": carpan})
	if g:
		var m := _olcu("edirne_minder", {"carpan": carpan})
		g.scale = Vector3(1.0, kalin / maxf(m.y, 0.01), 1.0)


# ---------------------------------------------------------------- kütüphane köşkü (yeni)

## Kütüphane: kabuk dokulu (ahşap döşeme, taş basamak, sıva duvarlar, ahşap dikme ve açık cephe kirişi, kiremit çatı,
## boyalı tavan ve madalyon); raflar edirne_kitaplik birimleri (doğuda iki köşe, güney ve kuzeyde ikişer; kitaplar yatık),
## dokuz revzen ve doğu duvarında kafesli pencere (cam + kafes düzlemleri), altında sedir (otag_ici_sedir, derinlik 0,55),
## iki yanında usturlap askısı (palace.astro: Rete ve Rule ayrı pivotlu) ve gök küresi, masa (edirne_yazi_masasi,
## uzun ekseni kuzey-güney) ve üstünde Şehnâme (esya_kitap ×2), açık kitap, divit-hokka ve şehzadenin defteri
## (palace.notebook), kandillik, harita levhası, kürsüde mushaf, halı. Raftaki İskendernâme (palace.shelf_book) güney
## dolabının bir rafında, SHELF_STAND hizasında.
func _kutuphane() -> void:
	var c := LIB
	var hx := LIB_SIZE.x * 0.5
	var hz := LIB_SIZE.y * 0.5
	var x0 := c.x - hx
	var xe := c.x + hx - 0.3
	var zs := c.z - hz + 0.3
	var zn := c.z + hz - 0.3
	var fy := FLOOR_H
	_kosk_doseme(c, LIB_SIZE)
	EdirneDoku.kati(self, Vector3(0.5, FLOOR_H * 0.5, 3.0), Vector3(x0 - 0.25, FLOOR_H * 0.25, c.z), C_STONE, "ashlar")
	var sv := Kosk.siva(global_position.y + fy + LIB_H - 0.07, global_position.y + fy)
	var ks: Array = []
	var ts: Array = []
	(EdirneDoku.kati(self, Vector3(0.3, LIB_H, LIB_SIZE.y), Vector3(xe + 0.15, fy + LIB_H * 0.5, c.z), C_SIVA, "plaster").get_child(0) as MeshInstance3D).material_override = sv
	for s: float in [-1.0, 1.0]:
		(EdirneDoku.kati(self, Vector3(LIB_SIZE.x - 0.6, LIB_H, 0.3), c + Vector3(0, fy + LIB_H * 0.5, s * (hz - 0.15)), C_SIVA, "plaster").get_child(0) as MeshInstance3D).material_override = sv
		(EdirneDoku.kati(self, Vector3(0.3, LIB_H, 0.3), c + Vector3(-hx + 0.15, fy + LIB_H * 0.5, s * (hz - 0.15)), C_WOOD_DARK, "wood").get_child(0) as Node3D).visible = false
		Kosk.dikme(ks, ts, c + Vector3(-hx + 0.15, fy, s * (hz - 0.15)), LIB_H - 0.3, Vector3.BACK, Color("6a4527"), s > 0.0, s < 0.0)
	Kosk.dikme_kur(self, ks, ts)
	EdirneDoku.kutu(self, Vector3(LIB_SIZE.x + 1.4, 0.3, LIB_SIZE.y + 1.4), c + Vector3(0, fy + LIB_H + 0.1, 0), C_WOOD_DARK, "wood")
	Kosk.kirma_cati(self, Vector3(LIB_SIZE.x + 1.8, 1.7, LIB_SIZE.y + 1.8), c + Vector3(0, fy + LIB_H + 1.1, 0), Color("bd7a58"), 6)
	EdirneDoku.kutu(self, Vector3(0.2, 0.3, LIB_SIZE.y - 0.6), Vector3(x0 + 0.1, fy + LIB_H - 0.15, c.z), C_WOOD_DARK, "wood")
	_asin_kutu(Vector2(c.x, c.z), Vector2(hx, hz), 0.9)
	# Boyalı tavan ve madalyon
	_tavan(c, Vector2(LIB_SIZE.x - 0.3, LIB_SIZE.y - 0.6), fy + LIB_H - 0.06)
	EdirneDoku.duzlem(self, c + Vector3(0, fy + LIB_H - 0.07, 0), Vector3(1.5, 0, 0), Vector3(0, 0, 1.5), EdirneDoku.mat("madalyon", Color.WHITE, true),
		Vector2(-1, -1), "Madalyon")
	# Raflar (edirne_kitaplik): doğu köşeleri ve güney/kuzey duvarları
	var kd := _olcu("edirne_kitaplik", KITAPLIK_EK)
	var ken := maxf(kd.x, kd.z)
	var der := minf(kd.x, kd.z)
	_raf(Vector3(xe - der * 0.5 - 0.01, fy, zs + ken * 0.5), Vector3(-1, 0, 0))
	_raf(Vector3(xe - der * 0.5 - 0.01, fy, zn - ken * 0.5), Vector3(-1, 0, 0))
	for k in 2:
		var rx := RAF_X0 + ken * (k + 0.5)
		_raf(Vector3(rx, fy, zs + der * 0.5 + 0.01), Vector3(0, 0, 1))
		_raf(Vector3(rx, fy, zn - der * 0.5 - 0.01), Vector3(0, 0, -1))
	# Raftaki İskendernâme: güney dolabının rafında, kırmızı meşin cilt (şehzade uzanıp alır)
	shelf_book = Node3D.new()
	shelf_book.name = "RaftakiIskendername"
	shelf_book.position = Vector3(SHELF_STAND.x, fy + kd.y * RAF_ORAN + 0.03, zs + RAF_DERIN)
	add_child(shelf_book)
	shelf_book.add_child(EsyaModel.kur("esya_sehzade_defteri", AABB(Vector3(-0.135, -0.03, -0.095), Vector3(0.27, 0.06, 0.19)),
		{"k": Vector3(1, 1, 1), "y": "merkez"}))
	# Revzenler: yan duvarlarda, girişe yakın alçakta ve dolapların üstünde
	for s: float in [-1.0, 1.0]:
		var wz := c.z + s * (hz - 0.3)
		var spots := [Vector3(x0 + 1.0, fy + 2.75, wz)]
		for k in 3:
			spots.append(Vector3(x0 + 2.8 + k * 1.3, fy + LIB_H - 0.7, wz))
		for wp: Vector3 in spots:
			_revzen_yeni(wp, Vector3(0, 0, -s), 0.2)
			_revzen_yeni(wp + Vector3(0, 0, s * 0.3), Vector3(0, 0, s), 0.2, true)      # aynı duvarın dışı
	# Doğu duvarı: kafesli büyük pencere, üstünde revzen, altında sedir
	_kafesli_pencere(Vector3(xe, fy + 1.65, c.z), Vector3(-1, 0, 0), 1.5, 1.4)
	_revzen_yeni(Vector3(xe, fy + 2.85, c.z), Vector3(-1, 0, 0), 0.22)
	_kafesli_pencere(Vector3(xe + 0.3, fy + 1.65, c.z), Vector3(1, 0, 0), 1.5, 1.4, true)
	_revzen_yeni(Vector3(xe + 0.3, fy + 2.85, c.z), Vector3(1, 0, 0), 0.22, true)
	var sd := _olcu("otag_ici_sedir")
	var sk := 0.55 / maxf(minf(sd.x, sd.z), 0.01)
	var sg := _koy("otag_ici_sedir", Vector3(xe - 0.285, fy, c.z), SEDIR_KUT_YAW, {"kat": "ahsap", "gomme": 0.0, "carpan": sk})
	if sg:
		# uzun kenar pencereye (2,3 m): derinlik ölçeğinden ayrı
		var uz := maxf(sd.x, sd.z) * sk
		var f := 2.3 / maxf(uz, 0.01)
		sg.scale = Vector3(f, 1.0, 1.0) if sd.x >= sd.z else Vector3(1.0, 1.0, f)
	_kati(Vector3(0.55, 0.46, 2.3), Vector3(xe - 0.275, fy + 0.23, c.z))
	# Kandillik (masanın üstünde)
	_kandillik(LIB_TABLE + Vector3(0, 2.25, 0), fy + LIB_H - 0.06)
	var ll := OmniLight3D.new()
	ll.light_color = Color("ffd8a0")
	ll.light_energy = 0.85
	ll.omni_range = 7.0
	ll.position = LIB_TABLE + Vector3(0, 2.25, 0)
	add_child(ll)
	var wl := OmniLight3D.new()
	wl.light_color = Color("e4ecff")
	wl.light_energy = 0.55
	wl.omni_range = 5.0
	wl.position = Vector3(xe - 0.9, fy + 1.9, c.z)
	add_child(wl)
	# Masa: uzun ekseni kuzey-güney; eşyalar masanın üstünde (taşmaz)
	var md := _olcu("edirne_yazi_masasi")
	var mg := _koy("edirne_yazi_masasi", LIB_TABLE, 90.0 if md.x >= md.z else 0.0, {"kat": "ahsap", "gomme": 0.0})
	if mg:
		mg.scale = Vector3(1.0, LIB_TABLE_H / maxf(md.y, 0.01), 1.0)     # tabla LIB_TABLE_H'de (eşya yükseklikleri)
	var mw := minf(md.x, md.z)
	var ml := maxf(md.x, md.z)
	_kati(Vector3(mw, LIB_TABLE_H, ml), LIB_TABLE + Vector3(0, LIB_TABLE_H * 0.5, 0))
	var top := LIB_TABLE + Vector3(0, LIB_TABLE_H, 0)
	# Güney ucu: iki kapalı cilt (Şehnâme)
	for k in 2:
		var b := EsyaModel.kur("esya_kitap", AABB(Vector3(-0.16, 0.0, -0.12), Vector3(0.32, 0.055, 0.24)), {"k": Vector3(1, 1, 1), "y": "taban"})
		b.position = top + Vector3(0.08, 0.002 + k * 0.057, -ml * 0.5 + 0.28)
		b.rotation_degrees = Vector3(0, [96.0, 85.0][k], 0)      # uzun kenarı masa boyunca
		add_child(b)
	# Orta: açık Rumca kitap (Arrianos'un İskender'i), yüzü batıya (Tolga'ya)
	var ab := EsyaModel.kur("esya_acik_kitap_kirmizi", AABB(Vector3(-0.2, -0.005, -0.135), Vector3(0.4, 0.06, 0.27)), {"e": [Vector3(0, 0, 1), Vector3(0, 1, 0)], "k": Vector3(1, 0, 1)})
	ab.position = top + Vector3(-0.04, 0.006, -0.05)
	ab.rotation_degrees = Vector3(0, 90, 0)
	add_child(ab)
	# Kuzey ucu: divit ve hokka (batı kenarı), şehzadenin defteri (doğu kenarı)
	_koy("edirne_divit_hokka", top + Vector3(-mw * 0.5 + 0.12, 0, ml * 0.5 - 0.2), 90.0, {"kat": "ahsap", "gomme": -0.002})
	notebook = Node3D.new()
	notebook.name = "Defter"
	notebook.position = top + Vector3(mw * 0.5 - 0.15, 0.013, 0.5)
	add_child(notebook)
	notebook.add_child(EsyaModel.kur("esya_sehzade_defteri", AABB(Vector3(-0.12, -0.0125, -0.085), Vector3(0.24, 0.025, 0.17)),
		{"k": Vector3(1, 1, 1), "y": "merkez"}))
	# Usturlap askısı (pencerenin güneyinde): palace.astro askıdaki levhanın ortasında; Rete ve Rule ayrı pivotlu
	_koy("edirne_usturlap_askisi", ASTRO_STAND + USTURLAP_OFS, USTURLAP_YAW, {"kat": "metal", "gomme": 0.0, "carpan": USTURLAP_CARPAN})
	astro = _astro_halka(ASTRO_STAND + Vector3(0, 1.25, 0))
	_kati(Vector3(0.5, 1.7, 0.7), ASTRO_STAND + Vector3(0, 0.85, -0.15))
	# Gök küresi (pencerenin kuzeyinde)
	_koy("edirne_gok_kuresi", GLOBE_STAND, 200.0, {"kat": "metal", "gomme": 0.0})
	_kati(Vector3(0.6, 1.2, 0.6), GLOBE_STAND + Vector3(0, 0.6, 0))
	# Kuzey duvarı (girişe yakın): Batlamyus haritası levhası
	var hd := _olcu("edirne_harita_levhasi")
	_koy("edirne_harita_levhasi", Vector3(x0 + 1.0, fy + 1.75 - hd.y * 0.5, zn - minf(hd.x, hd.z) * 0.5 - 0.005), HARITA_YAW, {"kat": "ahsap", "gomme": 0.0})
	# Güney duvarı (girişe yakın): kürsüde mushaf
	_koy("edirne_kursu_mushaf", Vector3(x0 + 1.0, fy, zs + 0.55), KURSU_YAW, {"kat": "ahsap", "gomme": 0.0})
	_kati(Vector3(0.45, 1.0, 0.45), Vector3(x0 + 1.0, fy + 0.5, zs + 0.55))
	# Halı
	_hali("otag_ici_buyuk_hali", c + Vector3(0, fy, 0), HALI_YAW + 90.0, {"uyum": "ayak", "ayak": Vector2(5.2, 5.6), "kat": "kumas", "gomme": -0.004, "doygunluk": 0.72})


## Kütüphane model ayarları (stüdyo ve ölçüye göre): güney/kuzey dolaplarının batı ucu; İskendernâme'nin rafı (döşemeden
## raf üstü yüksekliği, duvar iç yüzünden derinlik); usturlap askısının kayması, dönüşü ve ölçeği
const RAF_X0 := 14.72
const KITAPLIK_EK := {"kat": "ahsap", "gomme": 0.0, "carpan": 0.95}
## İskendernâme'nin rafı: modelin yukarı bakan yüz kesitinde boyun %42,5'i (döşemeden ≈0,93 m)
const RAF_ORAN := 0.425
const RAF_DERIN := 0.24
const USTURLAP_OFS := Vector3.ZERO
const USTURLAP_YAW := 180.0
const USTURLAP_CARPAN := 1.39
const SEDIR_KUT_YAW := 180.0
const HARITA_YAW := 90.0
const KURSU_YAW := -90.0
const KITAPLIK_ON := 90.0     # modelin önü yerel +x'te (stüdyo karesi)


## Kitap dolabı birimi: zeminde, önü `out` yönüne
func _raf(p: Vector3, out: Vector3) -> void:
	var yaw := rad_to_deg(atan2(-out.x, -out.z)) + KITAPLIK_ON
	_koy("edirne_kitaplik", p, yaw, KITAPLIK_EK)
	var kd := _olcu("edirne_kitaplik", KITAPLIK_EK)
	var ken := maxf(kd.x, kd.z)
	var der := minf(kd.x, kd.z)
	var ax := Vector3(absf(out.z), 0, absf(out.x))
	var ox := out.abs()
	_kati(ax * ken + ox * der + Vector3(0, kd.y, 0), p + Vector3(0, kd.y * 0.5, 0))


## Usturlabın dönen parçaları (askıdaki model levhanın önünde, batıya bakar): ağ (halka, kollar, yıldız işaretçileri)
## ve cetvel; pirinç, kontursuz. Düğüm adları "Rete" ve "Rule" (interlude _spin_astro döndürür).
func _astro_halka(center: Vector3) -> Node3D:
	var brass := EdirneDoku.kabuk(Color("9a7a3c"), "")
	var dark := EdirneDoku.kabuk(Color("5a4220"), "")
	var a := Node3D.new()
	a.name = "Usturlap"
	a.position = center + USTURLAP_LEVHA
	a.scale = Vector3.ONE * USTURLAP_R / 0.1
	add_child(a)
	var rete := Node3D.new()
	rete.name = "Rete"
	rete.position = Vector3(-0.004, 0, 0)
	a.add_child(rete)
	var r1 := Props.ring(rete, 0.081, 0.087, Vector3.ZERO, Color("d4aa58"), Vector3(0, 0, 90))
	r1.material_override = brass
	var r2 := Props.ring(rete, 0.05, 0.056, Vector3(0, 0.026, 0), Color("d4aa58"), Vector3(0, 0, 90))
	r2.material_override = brass
	for k in 2:
		Props.box(rete, Vector3(0.002, 0.004, 0.17), Vector3.ZERO, Color("d4aa58"), Vector3(k * 90.0 + 30.0, 0, 0)).material_override = brass
	for k in 7:
		var ang := TAU * k / 7.0 + 0.4
		var tip := Vector3(0, sin(ang), cos(ang)) * (0.03 + (k % 3) * 0.015)
		Props.box(rete, Vector3(0.002, 0.003, 0.02), tip * 1.15, Color("d4aa58"), Vector3(-rad_to_deg(ang), 0, 0)).material_override = brass
	var rule := Node3D.new()
	rule.name = "Rule"
	rule.position = Vector3(-0.007, 0, 0)
	a.add_child(rule)
	Props.box(rule, Vector3(0.002, 0.008, 0.2), Vector3.ZERO, Color("8a6626"), Vector3(60, 0, 0)).material_override = dark
	return a


## Askıdaki levhanın ortası (askı modeline göre; ASTRO_STAND + 1,25 m'den kayma) ve yarıçapı
const USTURLAP_LEVHA := Vector3(-0.35, 0, 0)     # levhanın ortası askının 0,29 m batısında (kesit), ön yüzü −0,33
const USTURLAP_R := 0.3


# ---------------------------------------------------------------- rehinelerin avlusu (yeni)

## Rehine avlusu: batı duvarına yaslı rehine odaları (edirne_rehine_odalari, ahşap sundurmalı, iki kapı; düz duvar yüzü
## yarasa gölgesinin düştüğü yerde), Vlad'ın taburesi (edirne_kutuk_tabure 0,34 m), yontma kütüğü (edirne_yontma_kutugu)
## iki kısa takozun üstünde (üstü ≈0,66 m: interlude'un sini, poliçe, mühür ve çentikleri bu yükseklikte), yanına yaslı
## sivri sopa demeti, mangal (otag_ici_mangal; ağzı 0,56 m), nişan hedefi (esya_nisan_hedefi; yüzü kuzeye, BUTT + z 0,17
## düzleminde, merkezi 1,0 m), ok sadağı. Eski kutu talaşlar kalktı (yontarken düşen talaş Person'da). Avlu zemini
## çiğnenmiş toprak, mangal çevresi isli.
func _avlu() -> void:
	# Rehine odaları: sırtı batı duvarına; önü doğuya
	# Model 5,4 m derin (sundurma ve saçak dahil): ön duvarı ODALAR_ON'da; sırtı avlu duvarının içine ve ardına gömülü
	# (bina 3,6 m, duvar 4,6 m: dışarıdan görünen yok). Çarpışma avlu duvarından ön duvara; sundurmanın altına girilir:
	# direkler ve korkuluk ayrı ince kutular, güney kapının önü açık (model kesiti, derinlik ve boy oranlarıyla).
	var od := _olcu("edirne_rehine_odalari")
	var uz := maxf(od.x, od.z)
	var ox := ODALAR_ON - ODALAR_GOVDE * od.x
	var oyaw := (90.0 if od.x >= od.z else 0.0) + ODALAR_YAW
	wall_shadow = _koy("edirne_rehine_odalari", Vector3(ox, 0, ODALAR_Z), oyaw, {"kat": "tas", "gomme": 0.06})
	var on_duvar := ODALAR_ON - 1.2
	_kati(Vector3(on_duvar + WALL_X - 0.4, 3.4, uz * 0.93), Vector3((on_duvar - WALL_X + 0.4) * 0.5, 1.7, ODALAR_Z))
	var ktx := ODALAR_ON - 0.12
	for dz: float in [-0.466, -0.231, 0.0, 0.231, 0.466]:
		_kati(Vector3(0.2, 2.5, 0.2), Vector3(ktx, 1.25, ODALAR_Z + dz * uz))
	for kz: Vector2 in [Vector2(-0.466, -0.231), Vector2(0.0, 0.466)]:
		_kati(Vector3(0.12, 0.85, (kz.y - kz.x) * uz), Vector3(ktx, 0.425, ODALAR_Z + (kz.x + kz.y) * 0.5 * uz))
	_asin_cizgi(Vector2(ODALAR_ON + 0.3, ODALAR_Z - uz * 0.5), Vector2(ODALAR_ON + 0.3, ODALAR_Z + uz * 0.5), 1.6, Zemin.TEMAS, 0.8)
	# Çiğnenmiş avlu, Radu'nun atış yolu, mangal isi
	_asin_daire(Vector2(LOG.x, LOG.z), 2.8, Zemin.YOL, 0.85)
	_asin_daire(Vector2(BRAZIER.x, BRAZIER.z), 1.6, Zemin.YOL, 0.8)
	_asin_daire(Vector2(BRAZIER.x, BRAZIER.z), 0.9, Zemin.IS, 0.6)
	_asin_cizgi(Vector2(-15.6, -8.4), Vector2(BUTT.x, BUTT.z + 0.6), 1.4, Zemin.YOL, 0.5)
	_asin_daire(Vector2(-15.6, -8.4), 1.0, Zemin.YOL, 0.7)
	# Vlad'ın taburesi
	_koy("edirne_kutuk_tabure", VLAD_SPOT + Vector3(0, 0, 0.05), 30.0, {"kat": "ahsap", "gomme": 0.02, "carpan": 0.34 / 0.45})
	# Yontma kütüğü: iki kısa takozun üstünde (üstü 0,66)
	var kk := _olcu("edirne_yontma_kutugu")
	var kh := kk.y
	var takoz := 0.66 - kh
	for s: float in [-1.0, 1.0]:
		_koy("edirne_kutuk_tabure", LOG + Vector3(s * 0.3, 0, 0), 40.0 + s * 50.0, {"kat": "ahsap", "gomme": 0.0,
			"carpan": (takoz + 0.02) / 0.45})
	var kg := _koy("edirne_yontma_kutugu", LOG + Vector3(0, takoz, 0), 0.0 if kk.x >= kk.z else 90.0, {"kat": "ahsap", "gomme": 0.0})
	if kg:
		# derinlik 0,49 (önü z +0,245: interlude'un çentikleri kütüğün yüzünde)
		var dz := minf(kk.x, kk.z)
		kg.scale = Vector3(1.0, 1.0, 0.49 / maxf(dz, 0.01)) if kk.x >= kk.z else Vector3(0.49 / maxf(dz, 0.01), 1.0, 1.0)
	_kati(Vector3(1.0, 0.66, 0.5), LOG + Vector3(0, 0.33, 0))
	# Sivri sopa demeti: kütüğün batı ucuna yaslı
	sticks = _koy("edirne_sopa_demeti", LOG + SOPA_OFS, SOPA_YAW, {"uyum": "boy", "boy": 1.2, "kat": "ahsap", "gomme": 0.0})
	if sticks:
		sticks.rotation_degrees.z = SOPA_EGIM
	# Mangal: ağzı 0,56 m; çarpışma ≤ 0,6 × 0,6
	var mg := _olcu("otag_ici_mangal")
	_koy("otag_ici_mangal", BRAZIER, MANGAL_YAW, {"uyum": "boy", "boy": MANGAL_BOY, "kat": "metal", "gomme": 0.0})
	_kati(Vector3(0.6, 0.55, 0.6), BRAZIER + Vector3(0, 0.27, 0))
	# Nişan hedefi: yüzü kuzeye (Radu'ya); oklar BUTT + (±0,3; 1,0 ± 0,25; +0,17)'ye saplanır
	_koy("esya_nisan_hedefi", BUTT + NISAN_OFS, NISAN_YAW, {"kat": "ahsap", "gomme": 0.02, "carpan": NISAN_CARPAN})
	_kati(Vector3(1.2, 1.7, 0.3), BUTT + Vector3(0, 0.85, 0))
	# Ok sadağı: Radu'nun atış yerinin batısında, rehine odalarının duvarına yaslı
	_koy("edirne_ok_sadagi", Vector3(-18.05, 0, -8.6), 90.0, {"kat": "ahsap", "gomme": 0.02})
	if mg == Vector3.ZERO:
		push_warning("EDIRNE32 mangal ölçüsü yok")


## Avlu model ayarları (stüdyo ve ölçüye göre)
const ODALAR_Z := -6.0
const ODALAR_YAW := 0.0
const ODALAR_ON := -18.4         # sundurmanın ön kenarı (RADU_WATCH -17,3'ten ≥ 0,8 m); ön duvar 1,35 m geride (x ≈ -19,63:
                                 # yarasa gölgesi orada, interlude _bat_shadow wall_x)
const ODALAR_GOVDE := 0.457      # sundurma kenarının modelin merkezinden uzaklığı / model derinliği (kesit ±0,31 / 0,678)
const SOPA_OFS := Vector3(-0.75, 0.0, 0.0)
const SOPA_YAW := -90.0
const SOPA_EGIM := 0.0
const MANGAL_BOY := 0.56
const MANGAL_YAW := 90.0
const NISAN_OFS := Vector3(0, 0, -0.1)
const NISAN_YAW := -90.0
const NISAN_CARPAN := 1.14


## Mangal közü (yakılınca): ağza oturan kızgın kömür diski (öz ışımalı doku), üstünde alev
func _koz_yak() -> void:
	_koz = Node3D.new()
	_koz.name = "Koz"
	_koz.position = BRAZIER + Vector3(0, KOZ_Y, 0)
	add_child(_koz)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = KOZ_R
	cm.bottom_radius = KOZ_R * 0.9
	cm.height = 0.04
	cm.radial_segments = 16
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = EdirneDoku.mat("koz", Color.WHITE, false, 1.6)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_koz.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color("ff8a3a")
	l.light_energy = 0.6
	l.omni_range = 2.2
	l.position = Vector3(0, 0.15, 0)
	_koz.add_child(l)


## Közün yüksekliği (ağzın 2–4 cm altı) ve yarıçapı (ağız iç yarıçapı)
const KOZ_Y := 0.35
const KOZ_R := 0.26


# ---------------------------------------------------------------- 1444 Edirne manzarası (yeni)

## Ufuk: yapımdaki Üç Şerefeli (iskeleli) ve Eski Cami modelleri (uzak katman: dış hatsız, gölgesiz), Muradiye uzak siluet
## (dokulu kesme taş ve kurşun, kontursuz) dokulu tepede; ufuktaki tepeler ortak zemin malzemesiyle (kuru ot); şehir damları
## UFUK_EV evleri (karsız) ve serviler edirne_servi (seyrek, uzak; MultiMesh); duman sütunları.
func _ufuk() -> void:
	var u := Vector3(-55.0, 0.0, 150.0)
	var e := Vector3(70.0, 0.0, 120.0)
	var uc := GModel.koy(self, "edirne_uc_serefeli_insaat", u, 15.0, GModel.gercek_hedef("edirne_uc_serefeli_insaat", {"kat": "tas", "gomme": 0.3}), 1)
	if uc:
		_minare_iskelesi(uc)
	GModel.koy(self, "edirne_eski_cami", e, -10.0, GModel.gercek_hedef("edirne_eski_cami", {"kat": "tas", "gomme": 0.3}), 1)
	# Muradiye (1436): tepede, iki kubbe ve minare (uzak siluet; kesme taş ve kurşun dokulu, kontursuz). Taban, tepenin
	# yapının köşelerindeki yüksekliğinde (ortası 25,0, köşeleri 23,55): altında boşluk kalmaz
	var mu := Vector3(230.0, 23.4, -30.0)
	_uzak_kutu(Vector3(28.0, 10.0, 18.0), mu + Vector3(0, 5.0, 0), Color("e0d4bc"), "ashlar")
	for dx: float in [-6.0, 6.0]:
		_uzak_kure(6.0, mu + Vector3(dx, 10.0, 0), Color("7a8490"), Vector3(1.0, 0.65, 1.0))
	_uzak_silindir(1.1, 1.1, 30.0, mu + Vector3(15.0, 14.9, 8.0), Color("e8e0d0"), "ashlar")
	_uzak_silindir(1.2, 0.06, 4.0, mu + Vector3(15.0, 32.0, 8.0), Color("6a7480"), "concrete")
	_uzak_silindir(1.9, 1.9, 0.6, mu + Vector3(15.0, 24.0, 8.0), Color("d8d2c4"), "marble")
	# Muradiye tepesi ve ufuktaki tepeler: ortak zemin malzemesi (kuru ot, toprak)
	var tm := Zemin.kopya("trakya")
	tm.set_shader_parameter("ipucu", Color("8a9462"))
	tm.set_shader_parameter("kuruluk", 0.45)
	_tepe(Vector3(230.0, -38.0, -30.0), 70.0, Vector3(1.6, 0.9, 1.3), tm)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1444
	for i in 14:
		var a := TAU * i / 14 + rng.randf_range(-0.1, 0.1)
		var r := 520.0 + rng.randf_range(-20.0, 30.0)
		# Yer 700 m'ye dümdüz uzanıyor; bahçe duvarının (4,6 m) üstünden görünmesi için sırt 38 m'yi geçmeli: geniş, yayvan
		# ve yarıdan çoğu toprağın içinde. Her üçüncüsü alçak (ufuk testere gibi dizilmesin).
		var size := rng.randf_range(40.0, 75.0)
		var ust := size * (0.45 if i % 3 == 1 else 0.85)
		_tepe(Vector3(sin(a) * r, -ust * 0.6, cos(a) * r), size * 2.6, Vector3(1.25, ust * 1.6 / (size * 2.6), 0.8), tm)
	# Şehir: damlar ve serviler (saray duvarlarının dışında)
	var xs: Array = [[], [], []]
	var cys: Array = []
	rng.seed = 1432
	for i in 260:
		var p := Vector3(rng.randf_range(-330.0, 330.0), 0.0, rng.randf_range(-330.0, 330.0))
		if absf(p.x) < WALL_X + 14.0 and p.z > WALL_Z0 - 14.0 and p.z < WALL_Z1 + 14.0:
			continue
		if p.distance_to(u) < 45.0 or p.distance_to(e) < 34.0:
			continue
		if rng.randf() < 0.18:
			cys.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.15)), p))
		elif rng.randf() < 0.6:
			(xs[i % 3] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.2)), p))
	for k in 3:
		GModel.coklu(self, UFUK_EV[k], {"uyum": "boy", "boy": EV_BOY, "kat": "tas", "gomme": 0.2}, xs[k], false, false, "tas")
	GModel.coklu(self, "edirne_servi", GModel.gercek_hedef("edirne_servi", {"kat": "bitki", "gomme": 0.2}), cys, false, false, "bitki")
	for k in 4:
		Scenery.smoke_column(self, Vector3(rng.randf_range(-260.0, 260.0), 4.0, rng.randf_range(80.0, 280.0)))


## Modelin minaresi delik deşik bir kabuktu, bahçeden bakınca içinden gök görünüyordu. İçine örülmüş taş gövde (kabuğun
## açıkları kaplaması henüz konmamış yer gibi okunur), çevresine ahşap iskele: sekiz direk, kuşaklar, çapraz payandalar,
## kalas katlar, merdivenler, tepede çıkrık ve taş sepeti, üç duvarcı.
func _minare_iskelesi(h: Node3D) -> void:
	const DON := preload("res://scripts/level/donanma.gd")
	var c := Vector3(24.03, 0.0, -20.82)      # modelin (en 60 m) minare ekseni; gövdenin dışı 3,0–3,8 m
	const DIP := 15.0
	const UST := 63.4
	const ADIM := 4.3
	var g := EdirneDoku.silindir(h, 2.9, UST - DIP, c + Vector3(0, (UST + DIP) * 0.5, 0), Color("cdbf9f"), "ashlar", 16, 2.86)
	g.name = "MinareGovdesi"
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rn := RandomNumberGenerator.new()
	rn.seed = 1438
	var ag := DON.Gemi.Ag.new()
	var ah := Color("8a6a42")
	var uc := func(k: int, r: float, y: float) -> Vector3:
		var a := TAU * k / 8.0 + 0.39
		return c + Vector3(cos(a) * r, y, sin(a) * r)
	for k in 8:      # direkler: ek yerlerinde üst üste binen kütükler
		var y0 := DIP
		while y0 < UST + 1.0:
			var y1 := minf(y0 + 9.0, UST + 2.6)
			var ote := 0.1 * (int(y0) % 2)
			DON.silindir(ag, (uc.call(k, 4.75 + ote, y0 - 0.6) as Vector3), (uc.call(k, 4.7 + ote, y1) as Vector3), 0.15, 0.12, ah.darkened(rn.randf_range(0.1, 0.35)), 6)
			y0 = y1
	var kat := 0
	var y := DIP + 4.4
	while y < UST + 1.2:
		for k in 8:
			DON.silindir(ag, uc.call(k, 4.85, y) as Vector3, uc.call(k + 1, 4.85, y + rn.randf_range(-0.08, 0.08)) as Vector3, 0.1, 0.09, ah.darkened(rn.randf_range(0.05, 0.3)), 5)
			if (k + kat) % 2 == 0:      # çapraz payanda, kattan kata yön değiştirir
				DON.silindir(ag, uc.call(k, 4.9, y - ADIM + 0.3) as Vector3, uc.call(k + 1, 4.9, y - 0.2) as Vector3, 0.08, 0.07, ah.darkened(rn.randf_range(0.15, 0.4)), 5)
			# kalas döşeme: her direk aralığında üç uzun tahta (bir aralık merdivene açık)
			if k != kat % 8:
				for t in 3:
					var p0: Vector3 = uc.call(k, 3.75 + 0.42 * t, y + 0.13)
					var p1: Vector3 = uc.call(k + 1, 3.75 + 0.42 * t, y + 0.13)
					var yon := (p1 - p0).normalized()
					DON.kutu(ag, Transform3D(Basis(yon.cross(Vector3.UP) * -1.0, Vector3.UP, yon), (p0 + p1) * 0.5), Vector3(0.38, 0.07, p0.distance_to(p1) + 0.3), ah.lightened(rn.randf_range(0.0, 0.22)))
		# merdiven
		var m0: Vector3 = (uc.call(kat % 8, 4.2, y - ADIM + 0.2) as Vector3).lerp(uc.call(kat % 8 + 1, 4.2, y - ADIM + 0.2) as Vector3, 0.25)
		var m1: Vector3 = (uc.call(kat % 8, 4.2, y + 0.9) as Vector3).lerp(uc.call(kat % 8 + 1, 4.2, y + 0.9) as Vector3, 0.7)
		var en := (Vector3(m1.x - m0.x, 0, m1.z - m0.z)).normalized().cross(Vector3.UP) * 0.26
		for s: float in [-1.0, 1.0]:
			DON.silindir(ag, m0 + en * s, m1 + en * s, 0.06, 0.05, ah.darkened(0.1), 5)
		for b in 14:
			var o := m0.lerp(m1, (b + 0.7) / 14.5)
			DON.silindir(ag, o - en * 1.1, o + en * 1.1, 0.035, 0.035, ah.lightened(0.1), 4)
		y += ADIM
		kat += 1
	# Çıkrık: bahçeye bakan yanda iki sereni, makarası, ipin ucunda taş dolu sepet
	var sy: float = UST + 1.4
	var dis := Vector3(-0.615, 0, -0.789)
	var yan := dis.cross(Vector3.UP)
	for s: float in [-1.0, 1.0]:
		DON.silindir(ag, c + dis * 3.6 + yan * s * 0.9 + Vector3(0, sy, 0), c + dis * 6.2 + Vector3(0, sy + 3.4, 0), 0.14, 0.11, ah.darkened(0.25), 6)
	DON.silindir(ag, c + dis * 1.2 + Vector3(0, sy + 0.4, 0), c + dis * 6.2 + Vector3(0, sy + 3.4, 0), 0.1, 0.09, ah.darkened(0.3), 6)
	DON.silindir(ag, c + dis * 6.2 + yan * -0.22 + Vector3(0, sy + 3.1, 0), c + dis * 6.2 + yan * 0.22 + Vector3(0, sy + 3.1, 0), 0.24, 0.24, ah.darkened(0.4), 10)
	DON.silindir(ag, c + dis * 6.4 + Vector3(0, sy + 3.1, 0), c + dis * 6.4 + Vector3(0, sy - 7.2, 0), 0.04, 0.04, Color("a89468"), 5)
	DON.silindir(ag, c + dis * 6.4 + Vector3(0, sy - 8.0, 0), c + dis * 6.4 + Vector3(0, sy - 7.3, 0), 0.42, 0.55, Color("7d6036"), 9)
	var mi: MeshInstance3D = DON.Gemi._koy(h, ag, DON.Gemi._iki_yuz(), "MinareIskelesi")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Duvarcılar: üst iki katta, yüzleri minareye dönük
	for w: Array in [[5.45, 9, Color("b09a72"), "turban"], [6.5, 10, Color("6a4a34"), "turban"], [4.6, 10, Color("5a6a4a"), "turban"]]:
		var py := DIP + 4.4 + ADIM * float(w[1]) + 0.17
		var a := TAU * float(w[0]) / 8.0 + 0.39
		var p := Person.new({"coat": w[2], "pants": Color("4a3f30"), "hat": w[3], "hair": Color("2a1e14"), "mustache": true, "skin": Color("c89468")})
		p.set_meta("no_talk", true)
		p.position = c + Vector3(cos(a) * 4.0, py, sin(a) * 4.0)
		p.rotation.y = atan2(-cos(a), -sin(a))
		h.add_child(p)
		p.set_activity("hammer")
		p.give_tool("hammer")
		p.add_child(SeaBattle.EkranUykusu.new())


const EV_BOY := 7.0


func _uzak_kutu(size: Vector3, pos: Vector3, col: Color, pat: String) -> void:
	var m := EdirneDoku.kutu(self, size, pos, col, pat)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _uzak_silindir(r0: float, r1: float, h: float, pos: Vector3, col: Color, pat: String) -> void:
	var m := EdirneDoku.silindir(self, r0, h, pos, col, pat, 12, r1)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _uzak_kure(r: float, pos: Vector3, col: Color, scl: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r      # is_hemisphere açıkken boy yarım kürenin kendi boyu
	sm.radial_segments = 16
	sm.rings = 8
	sm.is_hemisphere = true
	mi.mesh = sm
	mi.position = pos
	mi.scale = scl
	mi.material_override = EdirneDoku.kabuk(col, "concrete")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Tepe: yarım küre (basık), ortak zemin malzemesi
func _tepe(pos: Vector3, r: float, scl: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 32
	sm.rings = 14
	mi.mesh = sm
	mi.position = pos
	mi.scale = scl
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
