class_name CampDay
extends Node3D
## Bölüm 6a: Osmanlı ordugâhı, 23 Nisan 1453, gündüz (GDD §9.3).
## Ortada açık bir meydan; çevresinde otağa giden dört yolun durakları:
##   A · mutfak (Aşçıbaşı Kadri), B · tercüman çadırı (Lütfi), C · topçu alanı (Urban ve
##   büyük top), Y · pazar (kaçak keçi, kayıp yüzük, mektup yazdıran asker).
## Pazarın arkasında Çandarlı'nın adamı. Kuzeyde, tepede Padişah'ın otağı.

const SPAWN := Vector3(0.0, 0.0, 4.0)
const KITCHEN_SPAWN := Vector3(-11.0, 0.0, -3.0)
const KADRI_POS := Vector3(-13.0, 0.0, -7.5)   # tezgâhın arkasında, kazanların önünde
const KADRI_FRONT := Vector3(-13.0, 0.0, -6.5)  # tezgâhın önü (sahneler buna göre konumlanır)
const LUTFI_POS := Vector3(12.5, 0.0, -6.7)   # masanın arkasında, çadırın önünde
const URBAN_POS := Vector3(-3.0, 0.0, -20.0)
const SOLDIER_POS := Vector3(5.5, 0.0, 12.0)
const RING_POS := Vector3(-4.2, 0.0, 13.5)
const CANDARLI_POS := Vector3(9.0, 0.0, 19.5)
const MERCHANT_POS := Vector3(10.5, 0.0, 12.5)   # pazarın doğu ucu, keçinin ve yüzüğün sahibi (yalnız Bölüm 6)
const OTAG_POS := Vector3(0.0, 0.0, -62.0)
const ROAD_Z := -30.0
const Mutfak := preload("res://scripts/level/mutfak.gd")

const CAMP_PEOPLE := [
	{"coat": Color("b3262d"), "pants": Color("4a2a1e"), "hat": "turban", "mustache": true},
	{"coat": Color("2f5fa8"), "pants": Color("3a2a1e"), "hat": "turban", "mustache": true, "beard": true},
	{"coat": Color("3a6b3a"), "pants": Color("3a3a2a"), "hat": "turban", "mustache": true},
	{"coat": Color("c98a3a"), "pants": Color("4a3a2a"), "hat": "turban", "beard": true},
	{"coat": Color("8a2b22"), "pants": Color("2a2a2a"), "hat": "bork", "mustache": true},      # G26b: miğferli Avrupalı değil
	{"coat": Color("d8c8a8"), "pants": Color("5a4028"), "apron": Color("f0e8d8"), "hat": "turban", "mustache": true},
]

var kadri: Person
var lutfi: Person
var urban: Person
var envoy: Person        # Macar elçisi (topun yanında, Saruca ile)
var saruca: Person
var letter_soldier: Soldier
var candarli: Person
var with_merchant := false     # yalnız Bölüm 6 kurar (Y yolu)
var merchant: Person
var goat: Goat
var ring_node: Node3D
var cannon: Node3D
var lights: Array = []
## Nihat'ın uçarak gideceği şehir manzarasının seyir noktaları (yerel): [[id, konum, yarıçap], ...]
var landmarks: Array = []
## Bölümün kendi kurduğu yerler (Rect2, XZ): derin manzaranın çadırları, eşyası ve ağaçları buraya konmaz. add_child'dan
## önce verilir. (Bölüm 24o'da fırtına çadırları ve oyuncunun başladığı yer, ordugâhın manzara çadırlarının içindeydi.)
var extra_avoid: Array = []
var city_night: Node3D
var outer: OuterWorld
## Tek harita: ordugâh Maltepe'de, otağ dünyanınki; surlar, şehir, ova ve Haliç World1453'ten gelir. Uçuşlu
## bölümler (7, 11) kendi panoramalarını (CityPanorama, OuterWorld) kullanır: false.
var in_world := true
var world: SiegeField
## Kamerası sabit kısa sahne (level/kadraj.gd; add_child'dan önce): ordugâh aynen kurulur, dünyadan yalnız kareye giren
var kadraj := {}
static var world_mode := false
var _t := 0.0
var _env_node: WorldEnvironment
var _sun: DirectionalLight3D
const Emanet := preload("res://scripts/acikdunya/emanet.gd")
var gece := false
var senlik := false
var _gece_ek: Array[Node] = []       # make_night'ın kurduğu düğümler (gök, meşale, ateş, fener)
var _ilk_kisi: Array = []            # ordugâhın kendi kişilerinin ilk hâli: [kişi, yeri, görünür, işleme kipi, işi]
var cadirlar: Array[Node3D] = []     # ordugâhın tek tek kurulan çadırları (kapı +z; meta "yaricap")


## Bölüm ordugâhı bununla ister. Emanette ordugâh varsa (oyuncu önceki bölümden yürüyerek geldi) o verilir: kurulum yok, bölümün
## izi silinmiş, vakti bu bölümünki. Yoksa bugünkü gibi kurulur.
## ayar: "avoid" (extra_avoid) · "gece" · "senlik" · "ates" (gündüz de ateş başları yanar: oyuncu orada dinlenip kalktı)
static func al(bolum: Node, ayar := {}) -> CampDay:
	var d := Emanet.iste("camp", bolum, ayar) as CampDay
	if d == null:
		d = CampDay.new()
		d.extra_avoid = ayar.get("avoid", [])
		bolum.add_child(d)
		if ayar.get("gece", false):
			d.make_night(ayar.get("senlik", false))
		elif ayar.get("ates", false):
			d.gunduz(true)
		return d
	d.sifirla()
	if ayar.get("gece", false):
		d.make_night(ayar.get("senlik", false))
	else:
		d.gunduz(ayar.get("ates", false))
	for a: Rect2 in d.extra_avoid:
		if not a in (ayar.get("avoid", []) as Array):
			d._bosluk_doldur(a)
	if d.world and d.world.has_node("CityLife"):
		(d.world.get_node("CityLife") as CityLife).yenile(bolum, d.gece)
	return d


## Emanet sorar: kurulumu süren ordugâh taşınmaz (karelere yayılan işler ağaç dışında kalırdı)
func emanet_olur() -> bool:
	return in_world and kadraj.is_empty() and _t > 0.5      # süren çarpışma ağı (WorldWalk) yeni bölümde kaldığı yerden sürer


## Yeni bölümün boş istediği yere bu ordugâhın çadırı konmuşsa işe yaramaz
func emanet_uyar(ayar: Dictionary) -> bool:
	for a: Rect2 in ayar.get("avoid", []):
		if not a in extra_avoid:
			return false
	return true


func emanet_temizle() -> void:
	var tr := Engine.get_main_loop() as SceneTree
	for n in tr.get_nodes_in_group(Emanet.KUME):
		if n is CampDay and not n.is_queued_for_deletion():
			return            # yerine yenisi kurulmuş: genel ayarlar artık onun
	world_mode = false
	SiegeField.genel_sifirla()
	load("res://scripts/level/zemin.gd").yore("trakya")


## Bölümün ordugâhın kendi kişilerine yaptığı her şey (gizleme, taşıma, eline eşya) geri alınır; ona bölüm eklenen eşya silinir
func sifirla() -> void:
	if not is_instance_valid(ring_node):
		ring_node = null
	for k: Array in _ilk_kisi:
		if not is_instance_valid(k[0]):
			continue
		if k[0] is StaticBody3D:      # kişinin E alanı (9'da Çandarlı'nınki taşınıyor)
			k[0].transform = k[1]
			continue
		var p := k[0] as Person
		p.transform = k[1]
		p.visible = k[2]
		p.process_mode = k[3]
		p.talking = false
		p.look_target = null
		p.release_item()
		if p.activity != String(k[4]):
			p.set_activity(k[4])
	for b: Node in get_tree().get_nodes_in_group("interact_govde"):
		if b.has_meta("nokta_kati") and is_ancestor_of(b):
			(b as StaticBody3D).collision_layer = b.get_meta("nokta_kati")
			b.remove_meta("nokta_kati")


## Ordugâhın E noktasını kapatır ya da açar (Urban otağdayken dökümhanesinde onunla pazarlık edilmez). sifirla() hepsini açar
func nokta_ac(kimlik: String, on: bool) -> void:
	for b: Node in get_tree().get_nodes_in_group("interact_govde"):
		if b.get_meta("interact_id", "") != kimlik or not is_ancestor_of(b):
			continue
		var s := b as StaticBody3D
		if not on and not s.has_meta("nokta_kati"):
			s.set_meta("nokta_kati", s.collision_layer)
			s.collision_layer = 0
		elif on and s.has_meta("nokta_kati"):
			s.collision_layer = s.get_meta("nokta_kati")
			s.remove_meta("nokta_kati")


func _nokta_yeri(kimlik: String) -> Vector3:
	for b: Node in get_tree().get_nodes_in_group("interact_govde"):
		if b.get_meta("interact_id", "") == kimlik and is_ancestor_of(b) and (b as StaticBody3D).collision_layer != 0:
			var p := (b as Node3D).position
			return Vector3(p.x, CampDay.height(p.x, p.z), p.z)
	return Vector3.INF


## Görev bitti, sıradakine kadar oyuncu serbest (açık dünya yolu): ordugâhın yan işleri (ok, kazan, gülle pazarlığı)
## ve otağın gözcü noktası açılır; yol karşılaşmalarını yol.gd açar. Hepsi BÖLÜMÜN çocuğudur: sahne değişince onunla gider,
## emanetle taşınmaz. Kapatılmış E noktasının (nokta_ac) yan işi de açılmaz.
func serbest_ac(bolum: Node3D) -> void:
	if bolum.has_node("SerbestOrdugah"):
		return
	var k := Node3D.new()
	k.name = "SerbestOrdugah"
	bolum.add_child(k)
	var yan := load("res://scripts/acikdunya/yan_is.gd") as GDScript
	for t: Array in [["kazan", "mg:cauldron", "ordugah_kazan"], ["okculuk", "mg:archery", "ordugah_okculuk"], ["pazarlik", "mg:haggle_urban", "urban_gulle"]]:
		if gece and t[0] == "okculuk":      # karanlıkta nişan tahtası görünmez
			continue
		var p := _nokta_yeri(t[1])
		if p != Vector3.INF:
			yan.call("kur", k, t[0], global_transform * Transform3D(Basis(), p), {"ad": t[2], "satici": "urban", "mevcut": true})
	(load("res://scripts/acikdunya/gozcu_noktasi.gd") as GDScript).call("kur", k, {"donem": "kusatma", "gece": gece})
	# Yan işlerden kazanılan akçe Kadri'de iş görür: tezgâhın önünde çorba ve leblebi (Kadri yerinden alınmadıysa)
	if is_instance_valid(kadri) and kadri.visible and kadri.position.distance_to(KADRI_POS) < 1.0:
		(load("res://scripts/acikdunya/kese_tezgah.gd") as GDScript).call("kur", k, to_global(Vector3(-14.7, CampDay.height(-14.7, -5.7), -5.7)))


func _kisileri_kaydet() -> void:
	_ilk_kisi.clear()
	for c in get_children():
		if c is Person:
			_ilk_kisi.append([c, (c as Person).transform, (c as Person).visible, c.process_mode, (c as Person).activity])
		elif c is StaticBody3D and String(c.name).begins_with("Interact_"):
			_ilk_kisi.append([c, (c as StaticBody3D).transform])


## Önceki bölümün boş istediği alan çıplak kalmasın: 24o'nun fırtınada bağlanan üç çadırı bölümle birlikte gider, aynı yerde,
## aynı biçimde ordugâhın kendi çadırları durur (çevrelerindeki sabit çadırlara 4 m'den yakın değiller)
func _bosluk_yerleri(a: Rect2) -> Array:
	return [0.2, 0.5, 0.8].map(func(k: float) -> Vector3:
		var x := a.position.x + a.size.x * 0.4375
		var z := a.position.y + a.size.y * k
		return Vector3(x, CampDay.height(x, z), z))


func _bosluk_doldur(a: Rect2) -> void:
	extra_avoid = extra_avoid.filter(func(r: Rect2) -> bool: return r != a)
	for p: Vector3 in _bosluk_yerleri(a):
		if cadirlar.any(func(c: Node3D) -> bool: return Vector2(c.position.x - p.x, c.position.z - p.z).length() < float(c.get_meta("yaricap")) + 1.8):
			continue
		var t := Night.tent(self, p, 1.7, Color("d8cbb0"), Color("8a2b22"))
		t.set_meta("yaricap", 1.7)
		cadirlar.append(t)


## Geceden gündüze: meşale ve fenerler kalkar, gündüz göğü kurulur (gündüzken de çağrılır: bölümün boyadığı gök yenilenir).
## ates: üç ateş başı gündüz de yanar (yemek ateşi)
func gunduz(ates := false) -> void:
	_gok_sil()
	gece = false
	senlik = false
	_build_sky()
	if ates:
		var once := get_child_count()
		_ates_baslari(0.2)            # gün ışığında ateş yeri turuncuya boyamaz
		_gece_ek.assign(get_children().slice(once))
	if world:
		world.set_mode("day")
	if city_night:
		city_night.visible = false
		(city_night.get_parent().get_node("Stream") as CityStream).set_night(false)
	for n in get_tree().get_nodes_in_group("scenery_smoke"):
		var m := ((n as CPUParticles3D).mesh as PrimitiveMesh).material as StandardMaterial3D
		if m and m.has_meta("gunduz_renk"):
			m.albedo_color = m.get_meta("gunduz_renk")


## Sabah: güneş doğuda, surların üstünde (ordugâh şehrin batısında; ordugâhın gündüz güneşi ikindi güneşidir, batıdan gelir)
func sabah() -> void:
	_sun.rotation_degrees = Vector3(-32, -18, 0)
	_sun.light_color = Color("fff0dc")
	_sun.light_energy = 1.15


## Gün batımı (Bölüm 7, 17:00): alçak turuncu güneş batıda, otağın ardında (batı −z). Gündüz göğü boyanır; geri dönüşü gunduz()
func aksam() -> void:
	if gece or _sun == null or _env_node == null:
		return
	_sun.rotation_degrees = Vector3(-9, 172, 0)
	_sun.light_color = Color("ff9a5a")
	_sun.light_energy = 1.55
	var e := _env_node.environment
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	sm.sky_top_color = Color("4a5a8a")
	sm.sky_horizon_color = Color("f0a878")
	sm.ground_horizon_color = Color("b08060")
	sm.ground_bottom_color = Color("7a6450")
	e.ambient_light_energy = 0.8
	e.fog_light_color = Color("d8a888")


## Gök (ortam, güneş, ay, yıldız) ve make_night'ın kurduğu her şey. Ağaçtan hemen çıkar: aynı karede iki güneş, iki ortam olmasın
func _gok_sil() -> void:
	var sil: Array[Node] = []
	for n in _gece_ek:
		if is_instance_valid(n):
			sil.append(n)
	_gece_ek.clear()
	for c in get_children():
		if (c is WorldEnvironment or c is DirectionalLight3D or c is SkyBody) and not c in sil:
			sil.append(c)
	for n in sil:
		remove_child(n)
		n.queue_free()
	_env_node = null
	_sun = null
	lights = lights.filter(func(l: Variant) -> bool: return is_instance_valid(l) and not (l as Node).is_queued_for_deletion() and (l as Node).is_inside_tree())


func _ready() -> void:
	add_to_group(Emanet.KUME)
	set_meta("emanet", "camp")
	GModel.on_yukle(["otag3", "sancak2", "ordugah_mehter_davulu", "esya_nisan_hedefi", "saman_yigini2", "ordugah_odun_yigini", "kazan", "urban_firin", "urban_kalip", "edirne_korukler", "asker_cadiri2", "cadir_koni", "cadir_subay", "ordugah_cadir_buyuk", "ordugah_tezgah", "kagni2", "gulle_yigini2", "esya_bombard_namlu", "esya_bombard_kizak", "tas_grubu_gri", "sandik", "ordugah_at_kazigi2"])      # G26: modeller iş parçacıklarında önden (yükleme bütçesi)
	Audio.voice_space("outdoor")
	_build_sky()
	if in_world:
		world_mode = true
		world = World1453.build(self, "camp", [Rect2(GRID_X0, GRID_Z0, GRID_N * GRID_STEP, GRID_N * GRID_STEP)], false,
			[Rect2(-38.0, -86.0, 76.0, 120.0)], kadraj)
		preload("res://scripts/level/ist_yer.gd").hazirla(Rect2(-60.0, -100.0, 120.0, 150.0))
	_build_ground()
	_build_kitchen()
	_build_chicken_yard()
	_build_calligrapher()
	_build_interpreter()
	_build_artillery()
	_build_archery()
	_build_mess()
	_build_market()
	_build_otag()
	_build_tents()
	Dressing.auto(self, {"yaya_yok": yaya_yok, "style": "camp", "seed": 1453, "rect": Rect2(-30, -58, 60, 84), "y_max": 2.0, "walkers": 8,
		"open_gap": 6.0, "open_clear": 3.2, "open_chance": 0.85,
		# G26b: mutfaktan (Kadri) pazara (Hikmet, 9 / 8.4) görüş şeridi boş kalır: yeni çarpışma boyları (saman yığını, çadırlar)
		# otomatik yerleşimi kaydırınca at bağı bu şeride düşüp Hikmet'i saklıyordu (VISAUDIT meshhidden D9_H_HERE, tam koşu 1)
		"reserved": [Rect2(-3.0, -62.0, 6.0, 34.0), Rect2(-7.0, 8.5, 14.0, 6.5), Rect2(-19.5, -2.5, 7.0, 8.0), Rect2(-4.0, -1.0, 8.0, 7.0),
			Rect2(-10.5, 1.0, 4.5, 6.0)] + _yol_yerleri(),
		"people": CAMP_PEOPLE})
	_kisileri_kaydet()


## Açık dünyada bu ordugâh sonraki bölümlere de gider: onların oyuncuyu koyduğu yere yığın düşmesin. 24o'nun ordugâhında 25'in
## son sahnesinin yerinde çuval yığını vardı, oyuncu üstünde duruyor, inince arasında kalıyordu. Yol kapalıysa dizilim eskisi gibi
func _yol_yerleri() -> Array:
	return [Rect2(1.5, -42.5, 6.0, 6.0)] if load("res://scripts/acikdunya/yol.gd").acik_mi() else []


func _exit_tree() -> void:
	if in_world and not Emanet.tasinir(self):
		world_mode = false


func _process(delta: float) -> void:
	_t += delta
	Night.flicker(lights, _t)


func _build_sky() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("3a7fc4")
	sm.sky_horizon_color = Color("c4dceb")
	# Yer tarafı (ortam ışığına karışır): çiğnenmiş toprak tonu, yeşil değil
	sm.ground_horizon_color = Color("cfc4aa")
	sm.ground_bottom_color = Color("7a6a50")
	sm.sky_energy_multiplier = 0.95
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color("c7d7e4")
	e.fog_density = 0.004
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.25
	e.tonemap_exposure = 0.88
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.06
	env.environment = e
	add_child(env)
	_env_node = env
	var sun := DirectionalLight3D.new()
	_sun = sun
	sun.rotation_degrees = Vector3(-42, 150, 0)
	sun.light_color = Color("ffe9c7")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	SkyBody.attach(self, sun)


## Gece: gökyüzü, ay ışığı ve yol boyunca meşaleler (Bölüm 11).
## festive: şenlik ateşleri (tarihte 26-27 Mayıs 1453 gecesi, son saldırıdan önce ordugâh baştan başa
## meşale ve fenerlerle aydınlatıldı; oyunda bir ay erken, 11. bölümün gecesinde).
func make_night(festive := false) -> void:
	for n in get_tree().get_nodes_in_group("scenery_smoke"):      # gunduz() geri verir
		var dm := ((n as CPUParticles3D).mesh as PrimitiveMesh).material as StandardMaterial3D
		if dm and not dm.has_meta("gunduz_renk"):
			dm.set_meta("gunduz_renk", dm.albedo_color)
	Scenery.darken_smoke(get_tree())
	# Eski gök hemen çıkar (ikinci çağrıda meşale, ateş de ikilenmez). Kare sonuna kadar iki ortam durursa o karede göğü boyayan
	# bölüm ölmek üzere olanı boyuyordu: gece göğünün altında gündüz ışığı kalıyordu
	_gok_sil()
	gece = true
	senlik = festive
	var once := get_child_count()
	Night.environment(self, 0.01)
	if world:
		world.set_mode("night")
	if city_night:
		city_night.visible = true
		(city_night.get_parent().get_node("Stream") as CityStream).set_night(true)
	for z in [-10.0, -22.0, -34.0, -46.0]:
		for sx in [-3.2, 3.2]:
			# sağdaki ikinci meşale büyük topun namlusunun içindeydi: kızağın dışına alındı
			lights.append(Night.torch(self, Vector3(5.6, 0, -22.4) if sx > 0.0 and z == -22.0 else Vector3(sx, 0, z), 2.2))
	_ates_baslari()
	if festive:
		_illuminate()
	_gece_ek.assign(get_children().slice(once))


func _ates_baslari(guc := 1.0) -> void:
	for p in [Vector3(-12.0, 0, -2.0), Vector3(11.0, 0, -3.0), Vector3(-4.0, 0, 9.0)]:
		var l := Night.campfire(self, p, 0.8)
		l.set_meta("base", float(l.get_meta("base")) * guc)
		lights.append(l)
	# Ateşlerin çevresi: açık yön oyuncunun geldiği taraf (mutfak, yol).
	for q: Array in [[Vector3(-12.0, 0, -2.0), -PI * 0.5, 2], [Vector3(11.0, 0, -3.0), PI, 5], [Vector3(-4.0, 0, 9.0), -PI * 0.25, 7]]:
		Mutfak.ates_basi(self, q[0], q[1], q[2], 3, CampDay.height)


## Küçük meşalenin ağı. bas: zifte batmış bez sarılı uç (metre); değilse sırık (boyu 1, ölçekle uzar; hafif eğri, kesiti düzensiz)
static func _mesale_ag(bas: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(1.0 if bas else 0.0, 0, 0))
	var kat: Array = []      # [y, yarıçap, x kayması, z kayması]
	if bas:
		for k in 15:
			var t := k / 14.0
			kat.append([t * 0.19, (0.034 + 0.018 * sin(minf(t * 1.25, 1.0) * PI * 0.62)) * (1.0 + 0.10 * (k % 2)) * (1.0 if k < 14 else 0.45), 0.004 * sin(t * 9.0), 0.004 * cos(t * 7.0)])
	else:
		for k in 9:
			var t := k / 8.0
			kat.append([-0.10 if k == 0 else t, lerpf(0.036, 0.024, t) * (1.0 + 0.07 * sin(k * 2.3)), 0.016 * sin(t * 5.0) * (1.0 - t), 0.014 * sin(t * 3.7 + 1.0) * (1.0 - t)])
	var n := 9
	for k in kat.size():
		for i in n + 1:
			var a := TAU * i / n
			var r: float = float(kat[k][1]) * (1.0 + 0.09 * sin((i % n) * 2.7 + (0.0 if not bas else k * 0.9)))
			st.set_uv(Vector2(a * 0.034, kat[k][0]))
			st.add_vertex(Vector3(cos(a) * r + float(kat[k][2]), kat[k][0], sin(a) * r + float(kat[k][3])))
	for k in kat.size() - 1:
		for i in n:
			var v := k * (n + 1) + i
			for q: int in [v, v + 1, v + n + 1, v + 1, v + n + 2, v + n + 1]:
				st.add_index(q)
	st.generate_normals()
	return st.commit()


## Yol boyu fener dizisinin yeri: sağ sıra büyük topun kızağını dışından dolaşır (direk kızağın içindeydi)
static func _fener_yer(sx: float, z: float) -> Vector3:
	var k := clampf(1.0 - absf(z + 20.0) / 6.0, 0.0, 1.0) if sx > 0.0 else 0.0
	return Vector3(sx + 2.2 * k, 0.0, z + 0.6 * k)


## Şenlik: yüzlerce fener (çadır tepelerinde, direklerde), uzakta büyük ateşler, yol boyunca fener dizileri,
## otağın çevresinde ışık halkası. Tek MultiMesh (ucuz); yakındaki birkaç ateş gerçek ışık verir.
func _illuminate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2605
	# Uzakta: her çadırın önünde bir kandil. Bu uzaklıkta yalnız sıcak hale görünür (ışık tozu); yakın
	# olanların dibinde küçük alev de seçilir (eskiden kaba turuncu küreler)
	var far_glow: Array = []
	var near_flame: Array = []
	var poles: Array = []
	var baslar: Array = []
	for i in 900:
		var a := rng.randf() * TAU
		var r := rng.randf_range(14.0, 150.0)
		var p := Vector3(sin(a) * r, 0, cos(a) * r - 10.0)
		if absf(p.x) < 4.0 and p.z < -8.0 and p.z > -64.0:
			continue
		# Otağın çevresi (dinleme yeri, nöbetçilerin yolu) ve mutfağın önü açık kalır
		if Vector2(p.x - OTAG_POS.x, p.z - OTAG_POS.z).length() < 14.0 or Vector2(p.x - KITCHEN_SPAWN.x, p.z - KITCHEN_SPAWN.z).length() < 7.0:
			continue
		# Çadırın kapısının yanında, direğe asılı (insan boyu): eskiden 4 m'ye kadar çıkıp gökte asılı duruyordu
		p.y = CampDay.height(p.x, p.z) + rng.randf_range(1.3, 2.1)
		far_glow.append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.35, 0.6) * (1.0 + r / 60.0)), p))
		if r < 45.0:
			var yh := CampDay.height(p.x, p.z)
			var eg := Basis(Vector3(sin(a * 7.0), 0, cos(a * 5.0)).normalized(), 0.05 * sin(a * 11.0)) * Basis(Vector3.UP, a * 9.0)
			var tepe := Vector3(p.x, yh, p.z) + eg * Vector3(0, p.y - yh, 0)
			near_flame.append(Transform3D(Basis().scaled(Vector3(0.15, 0.30, 0.15)), tepe + Vector3(0, 0.02, 0)))
			poles.append(Transform3D(eg * Basis.from_scale(Vector3(1, p.y - yh, 1)), Vector3(p.x, yh, p.z)))
			baslar.append(Transform3D(eg, tepe - eg * Vector3(0, 0.15, 0)))
	Flame.scatter_glows(self, far_glow, 0.9)
	Flame.scatter_flames(self, near_flame, 1.6)
	# Yakındakilerin sırığı: ucunda zift bezli baş (beş kenarlı düz koyu silindir, tepesinde mum alevi vardı)
	var dal := ShaderMaterial.new()
	dal.shader = preload("res://scripts/level/mesale_dal.gdshader")
	dal.set_shader_parameter("doku", Dressing.siva_doku())
	Scenery.scatter(self, _mesale_ag(false), poles, [], dal).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Scenery.scatter(self, _mesale_ag(true), baslar, [], dal).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Yol boyunca ve otağın çevresinde kâğıt fenerler: sarkan ipte, içinde mum yanan ince keten gövde
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("f2d8a0")
	paper.emission_enabled = true
	paper.emission = Color("ffb850")
	paper.emission_energy_multiplier = 1.3
	var cap := Color("3a2a1a")
	var lantern := CylinderMesh.new()
	lantern.top_radius = 0.1
	lantern.bottom_radius = 0.13
	lantern.height = 0.3
	lantern.radial_segments = 10
	var lan_xf: Array = []
	var lan_glow: Array = []
	var rope_pts: Array = []
	for sx in [-3.6, 3.6]:
		var z := -8.0
		while z > -60.0:
			var sag := sin(fposmod(z, 6.0) / 6.0 * PI) * 0.5
			var lp := _fener_yer(sx, z) + Vector3(0, 3.05 - sag, 0)
			lan_xf.append(Transform3D(Basis(), lp))
			lan_glow.append(Transform3D(Basis().scaled(Vector3.ONE * 1.1), lp))
			rope_pts.append(lp + Vector3(0, 0.15, 0))
			z -= 1.5
	var halka: Array = []
	for k in 36:
		var a2 := k * TAU / 36.0
		var lp := OTAG_POS + Vector3(sin(a2) * 11.0, CampDay.height(OTAG_POS.x, OTAG_POS.z) + 4.4, cos(a2) * 11.0)
		lan_xf.append(Transform3D(Basis().scaled(Vector3.ONE * 1.25), lp))
		lan_glow.append(Transform3D(Basis().scaled(Vector3.ONE * 1.5), lp))
		halka.append(lp + Vector3(0, 0.24, 0))
	# Halkanın ipi ve direkleri (ayakları dışarıda: nöbetçinin yolu ve kapının önü boş); fenerler havada duruyordu
	preload("res://scripts/level/fener_dizisi.gd").kur(self, halka, {"halka": true, "merkez": OTAG_POS,
		"zemin": func(p: Vector3) -> Vector3: return Vector3(p.x, CampDay.height(p.x, p.z), p.z)})
	Scenery.scatter(self, lantern, lan_xf, [], paper).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var caps: Array = []
	for x: Transform3D in lan_xf:
		caps.append(Transform3D(x.basis, x.origin + x.basis * Vector3(0, 0.17, 0)))
	var capm := CylinderMesh.new()
	capm.top_radius = 0.04
	capm.bottom_radius = 0.11
	capm.height = 0.05
	capm.radial_segments = 8
	Scenery.scatter(self, capm, caps, [], Props.mat(cap)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Flame.scatter_glows(self, lan_glow, 0.8, Color("ffe6b0"), Color("ff9a3a"))
	# Fener dizilerinin ipleri ve direkleri
	var fener_dir: Array = []      # damarlı yontma direk (düz beş kenarlı koyu silindir gece kapkara siluet gibiydi)
	for sx in [-3.6, 3.6]:
		var z2 := -8.0
		while z2 > -60.0:
			var fy := _fener_yer(sx, z2)
			var fd := Props.cyl(self, 0.05, 3.6, fy + Vector3(0, 1.8, 0), Color("4a3020"), Vector3.ZERO, 5)
			Props.make_solid(fd)
			if Mutfak.acik():
				fd.visible = false
				fener_dir.append([fy + Vector3(0, -0.2, 0), fy + Vector3(0.02, 3.62, 0), 0.058])
				Stage.rope_wrap(self, fy + Vector3(0.02, 3.2, 0), 0.066, 0.0, 0.1, 4.0, 0.009, Color("a08256"))
			z2 -= 6.0
	if not fener_dir.is_empty():
		Mutfak.direkler(self, fener_dir, Color("b08a5e"), 24)
	for i in range(rope_pts.size() - 1):
		var p0: Vector3 = rope_pts[i]
		var p1: Vector3 = rope_pts[i + 1]
		if absf(p0.x - p1.x) > 0.1:
			continue
		var mid := (p0 + p1) * 0.5
		var seg := Props.cyl(self, 0.012, p0.distance_to(p1), mid, Color("6a5a40"), Vector3.ZERO, 4)
		seg.look_at_from_position(mid, p1, Vector3.UP if absf((p1 - p0).normalized().y) < 0.99 else Vector3.RIGHT)
		seg.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	# Uzakta büyük ateşler: kor yığını, titreyen alev ve geniş sıcak hale (eskiden ışıksız turuncu koniler);
	# yakında üç gerçek ateş
	var fx: Array = []
	var flames: Array = []
	var halos: Array = []
	var embers: Array = []
	for i in 60:
		var a3 := rng.randf() * TAU
		var r3 := rng.randf_range(30.0, 140.0)
		var p3 := Vector3(sin(a3) * r3, 0, cos(a3) * r3 - 10.0)
		p3.y = CampDay.height(p3.x, p3.z)
		var k3 := rng.randf_range(1.0, 2.2)
		fx.append(Transform3D(Basis().scaled(Vector3(1, rng.randf_range(1.2, 2.4), 1) * k3), p3 + Vector3(0, 0.8, 0)))
		var w := 1.1 * k3
		var h := rng.randf_range(1.6, 2.6) * k3
		flames.append(Transform3D(Basis().scaled(Vector3(w, h, w)), p3 + Vector3(0, 0.15, 0)))
		flames.append(Transform3D(Basis().scaled(Vector3(w * 0.6, h * 0.7, w * 0.6)), p3 + Vector3(w * 0.3, 0.1, 0.2)))
		# Hale alevin boyunu pek aşmaz: çadırların ardındaki ateşin halesi gökte asılı top gibi görünmesin
		halos.append(Transform3D(Basis().scaled(Vector3.ONE * h * 0.95), p3 + Vector3(0, h * 0.35, 0)))
		embers.append(Transform3D(Basis().scaled(Vector3(k3, 1, k3)), p3 + Vector3(0, 0.12, 0)))
	# Ateş yatağı (tur 2): yumuşak kenarlı kül yatağı, üstünde üç boyutlu kömür yığını (koyu, ışımaz), aralarına
	# gömülü küçük kor parçaları (loş), çevresinde yarı gömülü taş halka. Parlaklık alevin kendisinden gelir. (Eskiden yerde
	# parlayan düz turuncu bir disk vardı: yakından lav gölü gibiydi.) Her tür tek çoklu ağ.
	var ash: Array = []
	var ash_c: Array = []
	var coals: Array = []
	var coal_c: Array = []
	var kor: Array = []
	var stones: Array = []
	var stone_c: Array = []
	for x: Transform3D in embers:
		var k3 := x.basis.get_scale().x
		var o := x.origin - Vector3(0, 0.12, 0)
		ash.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(2.0 * k3, 1.0, 2.0 * k3)), o + Vector3(0, 0.02, 0)))
		ash_c.append(Color("4a4642").lerp(Color("6e6a64"), rng.randf()))
		for c in 16:
			var ra := sqrt(rng.randf()) * 0.5 * k3
			var aa := rng.randf() * TAU
			var cs := rng.randf_range(0.16, 0.3) * k3
			coals.append(Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3(cs * 1.4, cs * 0.8, cs)),
				o + Vector3(cos(aa) * ra, 0.03 + (0.22 * k3) * (1.0 - ra / (0.5 * k3)) * rng.randf_range(0.5, 1.0), sin(aa) * ra)))
			coal_c.append(Color("1c1916").lerp(Color("3a332c"), rng.randf()))
		for c in 6:
			var ra2 := sqrt(rng.randf()) * 0.4 * k3
			var aa2 := rng.randf() * TAU
			var ks := rng.randf_range(0.1, 0.17) * k3
			kor.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(ks, ks * 0.7, ks)),
				o + Vector3(cos(aa2) * ra2, 0.03 + 0.06 * k3, sin(aa2) * ra2)))
		for st in 10:
			var a4 := st * TAU / 10.0 + rng.randf_range(-0.12, 0.12)
			var ss := rng.randf_range(0.22, 0.32) * k3
			stones.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))).scaled(Vector3(ss * 1.3, ss, ss)),
				o + Vector3(cos(a4), 0, sin(a4)) * 0.85 * k3 + Vector3(0, ss * 0.3, 0)))
			stone_c.append(Color("6a6660").lerp(Color("8e8a82"), rng.randf()))
	Scenery.scatter(self, Nature.detail_mesh("ash"), ash, ash_c, Nature._soft(false)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Scenery.scatter(self, Nature.rock(2), coals, coal_c, Nature.rock_material()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var km := StandardMaterial3D.new()
	km.albedo_color = Color("3a1a0e")
	km.emission_enabled = true
	km.emission = Color("ff5a18")
	km.emission_energy_multiplier = 0.55
	Scenery.scatter(self, Nature.rock(0), kor, [], km).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Scenery.scatter(self, Nature.rock(1), stones, stone_c, Nature.rock_material()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Flame.scatter_flames(self, flames, 1.7)
	Flame.scatter_glows(self, halos, 0.32, Color("ffc070"), Color("ff6a18"))
	# Ateşin içinden yürünmesin (ordugâhın içindekiler): eski koninin boyu kadar
	var fm := Node3D.new()
	add_child(fm)
	var cone_ab := AABB(Vector3(-0.7, -0.8, -0.7), Vector3(1.4, 1.6, 1.4))
	var holder := MultiMeshInstance3D.new()
	fm.add_child(holder)
	Scenery.solidify(holder, cone_ab, fx, 0.8, true)
	# Otağa giden yolun (meşaleli cadde, x ±3,2) dışında: eskiden biri yolun tam ortasında yanıyordu
	for p4 in [Vector3(-16.0, 0, 6.0), Vector3(17.0, 0, 8.0), Vector3(-10.5, 0, -27.0)]:
		lights.append(Night.campfire(self, p4, 1.4))
	for q: Array in [[Vector3(-16.0, 0, 6.0), -0.4, 3], [Vector3(17.0, 0, 8.0), PI + 0.4, 4], [Vector3(-10.5, 0, -27.0), 0.3, 6]]:
		Mutfak.ates_basi(self, q[0], q[1], q[2], 3, CampDay.height)


## Arazi yüksekliği: oynanan alan (otağ dahil) düzdür; tepeler ve dalgalar yalnızca kenarlarda başlar.
static var _noise: FastNoiseLite
## Görünen arazinin ızgarası (_build_ground): x -90..90, z -110..70, 45 × 45 kare (4 m)
const GRID_X0 := -90.0
const GRID_Z0 := -110.0
const GRID_STEP := 4.0
const GRID_N := 45
const OUTER_Y := 3.4           # arazinin bittiği yerde devam eden zemin levhalarının üstü


## Görünen arazinin yüzeyi: ızgara köşelerinde raw_height, aralarda arazi ağıyla aynı üçgenlerde doğrusal. Çadırlar,
## eşyalar, askerler buna oturur. (Eskiden gürültülü yükseklik fonksiyonunun kendisine oturuyordu: 4 m'lik üçgenlerle
## çizilen tepelerde 1,5 m'ye kadar havada ya da toprağa gömülü kalıyorlardı.)
static func height(x: float, z: float) -> float:
	var fx := (x - GRID_X0) / GRID_STEP
	var fz := (z - GRID_Z0) / GRID_STEP
	if fx < 0.0 or fz < 0.0 or fx > GRID_N or fz > GRID_N:
		if world_mode:
			# Tek harita: ızgaranın ötesi dünyanın ovası (görünen yüzeyi); çadırlar ve ağaçlar gömülmesin, havada kalmasın
			var w := World1453.to_world("camp", Vector3(x, 0.0, z))
			return SiegeField.surf(w.x, w.z) - World1453.region("camp").origin.y
		return OUTER_Y      # arazinin ötesi: _build_scenery'deki düz zemin levhalarının üstü (ağaçlar havada kalmasın)
	var i := mini(int(fx), GRID_N - 1)
	var j := mini(int(fz), GRID_N - 1)
	var u := fx - i
	var v := fz - j
	var xa := GRID_X0 + i * GRID_STEP
	var za := GRID_Z0 + j * GRID_STEP
	var hb := raw_height(xa + GRID_STEP, za)
	var hc := raw_height(xa, za + GRID_STEP)
	if u + v <= 1.0:
		var ha := raw_height(xa, za)
		return ha + (hb - ha) * u + (hc - ha) * v
	var hd := raw_height(xa + GRID_STEP, za + GRID_STEP)
	return hd + (hc - hd) * (1.0 - u) + (hb - hd) * (1.0 - v)


## Arazinin kendi yüksekliği (ızgara köşelerinde). Düz alan ızgara çizgilerine (x ±38, z -86..34) kadar uzanır:
## yürünen düz zeminin (x ±37.5, z -85.5..33.5) her yerinde görünen arazi de düzdür. (Eskiden x ±36'dan başlayan
## yükselti bir sonraki köşeye kadar üçgenle yayılıyor, kenarda ayak görünen toprağa 0,4 m gömülüyordu.)
static func raw_height(x: float, z: float) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 23
		_noise.frequency = 0.03
	var edge := maxf(absf(x) - 38.0, maxf(-z - 86.0, z - 34.0))
	if edge <= 0.0:
		return 0.0
	if world_mode:
		# Dünyanın arazisi (düz alana rampayla iner): ızgaranın kenarında dünyanın görünen yüzeyiyle aynı yükseklik, içeride
		# hep onun üstünde (dünyanın kenar gözleri ordugâhın altına uzanır, toprağı delmesin)
		var w := World1453.to_world("camp", Vector3(x, 0.0, z))
		var oy := World1453.region("camp").origin.y
		var dunya := SiegeField.surf(w.x, w.z) - oy
		var son := GRID_N * GRID_STEP
		if minf(minf(x - GRID_X0, GRID_X0 + son - x), minf(z - GRID_Z0, GRID_Z0 + son - z)) < 0.01:
			return dunya
		return maxf(SiegeField.ground(w.x, w.z, true) - oy, dunya + 0.16)
	return _noise.get_noise_2d(x, z) * clampf(edge / 14.0, 0.0, 1.0) * 5.0 + edge * 0.12


func _build_ground() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 23
	noise.frequency = 0.03
	var hf := func(x: float, z: float) -> float:
		return CampDay.raw_height(x, z)
	# Haftalardır on binlerce asker, at ve deve çiğniyor: çimen yok; çiğnenmiş toprak, çamur, kuru ot.
	# Ordugâhın dışına doğru seyrek, sararmış çayır.
	var cf := func(x: float, z: float, y: float, steep: float) -> Color:
		if absf(x) < 2.2 and z < -24.0 and z > -60.0:
			return Color("6e5638")
		var n := noise.get_noise_2d(x * 3.0, z * 3.0) * 0.5 + 0.5
		var soil := Color("6a4e34").lerp(Color("7e6242"), n).lerp(Color("4a3826"), clampf(0.3 - n, 0.0, 0.3) * 1.6)
		var d := Vector2(x, z + 4.0).length()
		return soil.lerp(Color("76704a"), clampf((d - 40.0) / 40.0, 0.0, 0.6))
	load("res://scripts/level/zemin.gd").yore("ordugah", self)      # ZEMİN: yöre paleti
	var arazi := LowPoly.solid(LowPoly.terrain(GRID_X0, GRID_X0 + GRID_N * GRID_STEP, GRID_Z0, GRID_Z0 + GRID_N * GRID_STEP, GRID_N, GRID_N, hf, cf))
	# Otağ yolundan ve kapının önünden her gün yüzlerce kişi geçer: dal yığını, çalı, taş orada bitmez (ikizler dalın içinde duruyordu)
	load("res://scripts/level/zemin.gd").yol_ac(arazi, func(x: float, z: float) -> bool: return z > -58.0 and z < -12.0 and absf(x) < (2.8 if z < -42.0 else 1.5))
	add_child(arazi)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(74, 1, 118)
	shape.shape = box
	shape.position = Vector3(0, -0.5, -26)
	floor_body.add_child(shape)
	add_child(floor_body)
	# Kenarda sınır yok: ızgara arazisi katı (LowPoly.solid), ötesi dünyanın ordugâhı ve ovası (WorldWalk)
	# Meydanın ortasında bayrak direği
	if Mutfak.acik():
		_bayrak_dibi(Vector3(0, 0, -4.0))
	else:
		Props.cyl(self, 0.08, 7.0, Vector3(0, 3.5, -4.0), Color("6a4c30"), Vector3.ZERO, 6)
	_post(Vector3(0, 0, -4.0), 7.0)
	var bd := Dressing.new(416)      # meydan sancağı: rüzgârda dalgalanan kumaş (oylama 1: düz levha)
	bd.sancak(Vector3(0, 0, -4.0), 7.0, 2.3, 1.5, Color("b3262d"))
	bd.build(self)


func _pavilion(pos: Vector3, size: Vector2, color: Color, band: Color) -> void:
	for k in 4:
		var p := pos + Vector3((k % 2 - 0.5) * size.x, 1.5, (k / 2 - 0.5) * size.y)
		Props.make_solid(Props.cyl(self, 0.07, 3.0, p, Color("5a4028"), Vector3.ZERO, 6))      # direğin içinden yürünmesin
	Props.box(self, Vector3(size.x + 0.6, 0.08, size.y + 0.6), pos + Vector3(0, 3.05, 0), color)
	Props.prism(self, Vector3(size.x + 0.6, 1.0, size.y + 0.6), pos + Vector3(0, 3.6, 0), color.darkened(0.06))
	Props.box(self, Vector3(size.x + 0.62, 0.3, 0.04), pos + Vector3(0, 2.85, size.y / 2 + 0.3), band)
	Props.box(self, Vector3(size.x + 0.62, 0.3, 0.04), pos + Vector3(0, 2.85, -size.y / 2 - 0.3), band)


## İnce direk (tabela, bayrak): içinden yürünmesin
## Bayrak direğinin dibi: yontma direk, çevresinde istiflenmiş taş, bağ halatı; yanında mehter davulu ve çatılmış silahlar
func _bayrak_dibi(p: Vector3) -> void:
	Mutfak.direkler(self, [[p + Vector3(0, -0.2, 0), p + Vector3(0, 7.02, 0), 0.085], [p + Vector3(0.26, -0.15, 0.1), p + Vector3(0.05, 1.05, 0.02), 0.055], [p + Vector3(-0.2, -0.15, 0.2), p + Vector3(-0.04, 0.95, 0.03), 0.05], [p + Vector3(-0.05, -0.15, -0.28), p + Vector3(0, 1.0, -0.05), 0.052]], Color("6e5238"), 71)
	Stage.rope_wrap(self, p + Vector3(0, 0.86, 0), 0.135, 0.0, 0.16, 5.0, 0.014, Color("a08256"))
	Stage.rope(self, p + Vector3(0.1, 6.8, 0), p + Vector3(0.12, 1.15, 0.02), 0.05, 0.008, Color("a08256"))      # sancağın ipi
	var rn := RandomNumberGenerator.new()
	rn.seed = 72
	var xs: Array = []
	var cs: Array = []
	for i in 22:
		var kat := 0 if i < 14 else 1
		var u := i * TAU / (14.0 if kat == 0 else 8.0) + rn.randf_range(-0.1, 0.1)
		var r := (0.52 if kat == 0 else 0.3) + rn.randf_range(-0.05, 0.05)
		var k := rn.randf_range(0.24, 0.36)
		xs.append(Transform3D(Basis.from_euler(Vector3(rn.randf_range(-0.3, 0.3), rn.randf() * TAU, 0)) * Basis.from_scale(Vector3(k * 1.2, k * 0.75, k)), p + Vector3(cos(u) * r, 0.07 + kat * 0.15, sin(u) * r)))
		cs.append(Color("8a8274").darkened(rn.randf_range(0.0, 0.25)))
	Scenery.scatter(self, Nature.rock(1), xs, cs, Nature.rock_material())
	Mutfak.kati(self, Vector3(1.1, 0.4, 1.1), p + Vector3(0, 0.2, 0))
	# Meydan çıplaktı: sancağın dibinde mehter davulları, solda çatılmış mızraklar, sağda zırh askısı (yollar açık:
	# doğuş yerinden mutfağa, Tercüman'a ve otağa giden çizgiler)
	for k in 2:
		var dp := p + Vector3([1.12, 0.98][k], 0, [-0.35, 0.72][k])
		if GModel.koy(self, "ordugah_mehter_davulu", dp, 200.0 + k * 65.0, {"ayak": Vector2(0.78, 0.78), "kat": "ahsap"}) != null:
			Mutfak.kati(self, Vector3(0.62, 0.7, 0.62), dp + Vector3(0, 0.35, 0))
	Mutfak.catma(self, p + Vector3(-3.7, 0, -0.9), 2)
	Mutfak.catma(self, p + Vector3(-5.1, 0, 0.1), 5)
	var z := Node3D.new()
	z.name = "ZirhAskisi"
	z.position = p + Vector3(3.5, 0, -1.5)
	z.rotation_degrees.y = -24.0
	add_child(z)
	Mutfak.zirh_askisi(z, 2, 3)
	Mutfak.kati(z, Vector3(1.6, 1.8, 0.7), Vector3(0.47, 0.9, 0.35))


## Meydanın önü (6, 7, 9, 10 çağırır): doğuş yerinden bakınca geniş, çıplak topraktı. Solda yükü indirilen erzak kağnısı,
## sağda kilimde oturanlar ve göğü gösteren iki arkadaş, kenarda su arabası. Doğuş yerinden (0, 4) mutfağa, Tercüman'a,
## hattata ve otağa giden dört hat açık kalır: eşya bu hatların arasındaki üçgenlerde durur.
func meydan_doldur() -> void:
	if not Mutfak.acik() or has_node("ErzakKagnisi"):      # emanet ordugâhta önceki bölüm (9) doldurmuş olabilir
		return
	var k := Node3D.new()
	k.name = "ErzakKagnisi"
	k.position = Vector3(-3.1, 0, -2.95)
	k.rotation_degrees.y = -80.0
	add_child(k)
	GModel.koy(k, "kagni2", Vector3(0, 0, 0.85), 0.0, GModel.gercek_hedef("kagni2", {"kat": "ahsap", "carpan": 0.85}))
	Mutfak.kati(k, Vector3(1.8, 1.2, 2.1), Vector3(0, 0.6, 0))
	Mutfak.kati(k, Vector3(0.3, 0.8, 1.7), Vector3(0, 0.4, 1.85))
	for i in 4:      # kasadaki çuvallar
		Mutfak.esya(k, "esya_barut_torbasi", Vector3([-0.28, 0.3, -0.26, 0.05][i], [0.76, 0.76, 0.76, 1.14][i], [-0.6, -0.55, 0.1, -0.4][i]),
			Vector3(0.52, 0.44, 0.46), i * 73.0, {"doygunluk": 0.45, "ton": [Color(0.95, 0.88, 0.74), Color(0.84, 0.76, 0.62)][i % 2]})
	Mutfak.cuval(self, Vector3(-4.35, 0, -1.55), Vector3(0.56, 0.5, 0.5), 30.0)
	Mutfak.cuval(self, Vector3(-3.85, 0, -1.35), Vector3(0.54, 0.46, 0.5), 105.0, Color(0.84, 0.76, 0.62))
	Mutfak.sandik(self, Vector3(-2.05, 0, -1.55), Vector3(0.72, 0.5, 0.5), 14.0)
	# Yükü indiren hamal ile sayan arkadaşı (canlı: konuşur, ağırlık değiştirir)
	var hamal := _meydan_kisi({"coat": Color("7a5a3a"), "pants": Color("3a2a1e"), "hat": "turban", "mustache": true}, Vector3(-2.85, 0, -1.35), Vector3(-4.6, 0, -0.6), "")
	hamal.carry("sack")
	_meydan_kisi({"coat": Color("2f5fa8"), "pants": Color("2a2a30"), "hat": "bork", "mustache": true}, Vector3(-4.75, 0, -0.85), Vector3(-2.85, 0, -1.35), "sohbet_el")
	# Kilimde iki kişi yemek yer, laflar; arkalarında ikisi gökyüzünü izler
	Mutfak.hali(self, Vector3(3.15, 0.012, -2.0), 24.0, Vector2(2.1, 1.35))
	Mutfak.esya(self, "esya/el/esya_testi", Vector3(3.3, 0.02, -2.42), Vector3(0.2, 0.34, 0.2), 40.0)
	for i in 2:
		Mutfak.esya(self, "esya/el/esya_corba_kasesi", Vector3(3.0 + i * 0.3, 0.03, -1.92 - i * 0.1), Vector3(0.17, 0.075, 0.17), i * 90.0)
	var l: Array = []
	for i in 2:
		var q: Vector3 = [Vector3(2.5, 0, -2.22), Vector3(3.8, 0, -1.72)][i]
		var sp: Dictionary = ([Scenery._H_KIRMIZI, Scenery._H_AZAP][i] as Dictionary).duplicate()
		sp["pose"] = "sit_ground"
		l.append([Transform3D(Basis(Vector3.UP, atan2(3.15 - q.x, -1.97 - q.z)), q), sp])
	Crowd.idle_vary(Crowd.place(self, l, false, true), {"max_mm": 2, "turn": 0.25})
	_meydan_kisi({"coat": Color("3a6b3a"), "pants": Color("3a2a1e"), "hat": "bork", "mustache": true}, Vector3(-1.75, 0, -6.2), Vector3(2.6, 0, -12.0), "goge_isaret")
	_meydan_kisi({"coat": Color("8a6a4a"), "pants": Color("2a2a30"), "hat": "turban", "beard": true, "mustache": true}, Vector3(-2.6, 0, -6.5), Vector3(1.9, 0, -12.0), "goge_bak")
	_meydan_zemini()
	_yerdeki_silahlar()
	# Kenarda su arabası (Tercüman yolunun dışında), oku yoldan öteye
	(load("res://scripts/level/ova_yolu.gd") as GDScript).call("su_kagnisi", self, Vector3(7.7, 0, 0.4), 0.65)


## Meydanın ön zemini (oylama 2: "boş, düz toprak"): erzak kağnısının ve su arabasının tekerlek izleri, kağnıdan dökülen ve
## kilimin çevresine saçılan saman, ayak değmeyen yerlerde kısa ot öbekleri. Hepsi çoklu ağ, çarpışmasız.
## Ordugâh bölümden bölüme taşınır: her yeni oyuncu için bir kez (kusak.gd, yerdeki silah). Sura koşana surdakiler karşılık verir
func oyuncu_geldi(p: Player) -> void:
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	if in_world and hud != null and p.get_parent() != null:
		load("res://scripts/acikdunya/yer_kurali.gd").ordugah_suru(p.get_parent(), p, hud)
		var k := get_node_or_null("SurKarsilama")
		if k == null:
			k = load("res://scripts/acikdunya/sur_karsilama.gd").new()
			k.name = "SurKarsilama"
			add_child(k)
		k.oyuncu = p


## Kalkan askısının dibinde unutulmuş kılıç ve kalkan: oyuncu alıp kuşanır (scripts/player/kusak.gd)
func _yerdeki_silahlar() -> void:
	var Kusak: GDScript = load("res://scripts/player/kusak.gd")
	Kusak.birak(self, "kilic", Vector3(10.0, 0.0, 1.9), 20.0)
	Kusak.birak(self, "kalkan", Vector3(10.1, 0.0, 0.7), 10.0)


func _meydan_zemini() -> void:
	var hf := func(x: float, z: float) -> float: return CampDay.height(x, z)
	var nz := FastNoiseLite.new()
	nz.seed = 77
	nz.frequency = 0.11
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Kağnının geldiği yol: kapıdan gelir, kilimin önünden dönüp yükün indirildiği yere varır (yumuşak eğri)
	var egri := Curve3D.new()
	for q: Array in [[Vector3(5.4, 0, 13.0), Vector3(-0.6, 0, -2.2)], [Vector3(2.7, 0, 6.0), Vector3(-0.8, 0, -2.0)], [Vector3(0.45, 0, 0.3), Vector3(-0.8, 0, -1.5)], [Vector3(-2.0, 0, -2.75), Vector3(-1.4, 0, -0.1)]]:
		egri.add_point(q[0], -(q[1] as Vector3), q[1])
	var yol: Array = Array(egri.tessellate_even_length(5, 0.35))
	# Çiğnene çiğnene tozlanmış yürüme yolları: çakılı toprak örter (otağa, mutfağa, Tercüman'a)
	for y: Array in [[Vector3(0.2, 0, 9.0), Vector3(-0.1, 0, 3.6), Vector3(0.15, 0, -1.0), Vector3(-0.2, 0, -6.0), Vector3(0.1, 0, -12.0)],
			[Vector3(-0.1, 0, 3.6), Vector3(-2.3, 0, 1.6), Vector3(-5.2, 0, -0.9), Vector3(-8.6, 0, -4.6)], [Vector3(0.1, 0, 3.6), Vector3(2.4, 0, 1.75), Vector3(5.0, 0, -1.0), Vector3(8.8, 0, -4.4)]]:
		for q: float in [-0.5, 0.0, 0.5]:
			_ribbon(st, y, 0.98, Color("8d7350"), 0.44, nz, 0.35, Vector3(q, 0, 0), 940 + int(q * 4.0))
	for sx: float in [-0.6, 0.6]:
		# Dar oluk, dibi koyu; dış kenarında kabaran kuru toprak
		var t := 910 + int(sx * 10.0)
		_ribbon(st, yol, 0.3, Color("7a5f40"), 0.62, nz, 0.3, Vector3(sx, 0, 0), t)
		_ribbon(st, yol, 0.1, Color("46331f"), 0.7, nz, 0.3, Vector3(sx, 0, 0), t)
		_ribbon(st, yol, 0.09, Color("b79a70"), 0.5, nz, 0.3, Vector3(sx + 0.17, 0, 0), t)
	var mi := MeshInstance3D.new()
	mi.name = "MeydanIzleri"
	mi.mesh = st.commit()
	mi.material_override = Nature._soft(false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	mi.set_meta("soft", true)
	add_child(mi)
	var kagni := Vector2(-3.2, -1.7)
	var kilim := Vector2(3.15, -2.0)
	Nature.ground_detail(self, Rect2(-7.0, -5.0, 13.0, 9.0), "straw", 9.0, 641, hf, func(x: float, z: float) -> bool:
		var q := Vector2(x, z)
		var k := maxf(1.0 - q.distance_to(kagni) / 3.4, 0.7 * (1.0 - q.distance_to(kilim) / 2.4))
		return k > 0.0 and nz.get_noise_2d(x * 6.0, z * 6.0) * 0.5 + 0.5 < k * 1.15)
	Nature.ground_detail(self, Rect2(-10.0, -6.0, 20.0, 15.0), "grass", 2.6, 642, hf, func(x: float, z: float) -> bool:
		var q := Vector2(x, z)
		if q.distance_to(kilim) < 1.6 or absf(x) < 1.1 + 0.6 * nz.get_noise_2d(z * 3.0, 5.0):
			return false
		return nz.get_noise_2d(x * 1.6 + 40.0, z * 1.6) > (0.1 if q.length() > 5.5 else 0.22))
	# Elle konmuş eşya (alçak, çarpışmasız; yürüyüş çizgilerinin arasında). Kurulacak çadırın kazıkları, tokmağı, ipi
	var kz: Array = []
	for i in 7:
		var o := Vector3(2.05 + (i % 4) * 0.085, 0.04 + (i / 4) * 0.065, 1.25 + (i % 3) * 0.03)
		var d := Vector3(sin(0.5 + (i % 3 - 1) * 0.16), 0, cos(0.5 + (i % 3 - 1) * 0.16)) * 0.24
		kz.append(Mutfak.direk(o - d, o + d, 0.033, i * 1.3))
	kz.append(Mutfak.direk(Vector3(2.62, 0.035, 0.78), Vector3(2.98, 0.035, 1.1), 0.033, 0.4))
	Mutfak.coklu(self, "esya/el/esya_kazik", kz)
	Mutfak.coklu(self, "esya_tokmak", [Mutfak.direk(Vector3(1.62, 0.06, 1.02), Vector3(1.74, 0.09, 1.5), 0.075, 0.3)])
	load("res://scripts/level/donanma.gd").kangal(self, Vector3(2.75, 0.01, 1.62), 0.2, 3, 0.022)
	# Kağnıdan inen erzak: soğan küfesi, yuvarlanan birkaç soğan, dökülen arpaya üşüşen güvercinler (yaklaşınca havalanırlar)
	var er := Mutfak.Boya.new()
	Mutfak.esya(self, "esya_sepet", Vector3(-3.05, 0, -0.35), Vector3(0.5, 0.34, 0.5), 20.0)
	Mutfak.sepet_dolu(er, Vector3(-3.05, 0, -0.35), 0.5, 0.34)
	for q: Vector3 in [Vector3(-2.62, 0.0, -0.05), Vector3(-2.45, 0.0, -0.42), Vector3(-2.8, 0.0, 0.22)]:
		Mutfak.sogan(er, q, q.x * 9.0, 1.0, Vector3(1.2, 0, 0.4))
	er.kur(self, "MeydanErzak")
	GModel.koy(self, "saman_yigini2", Vector3(-1.85, -0.04, -4.05), 40.0, GModel.gercek_hedef("saman_yigini2", {"kat": "bitki", "carpan": 0.32}))
	Mutfak.fici(self, Vector3(-1.35, 0, -3.3), 40.0, 0.88)
	Mutfak.kova(self, Vector3(-0.95, 0, -2.75), 0.15, 0.27, Color("5f7476"))
	preload("res://scripts/level/kus_suru.gd").kur(self, [Vector3(-1.62, 0, 0.2), Vector3(-1.5, 0, 0.72), Vector3(-2.35, 0, 1.0), Vector3(-1.85, 0, 1.12), Vector3(-2.75, 0, 0.7)], {"ur": 2.4, "seed": 6})
	# Delinip devrilmiş çuvaldan dökülen arpa (güvercinler bunun başında)
	Mutfak.tane_dokuntu(self, Vector3(-2.02, 0.0, 0.5), 0.3, 0.09, Color("c79a55"), 9)
	Mutfak.esya(self, "esya_barut_torbasi", Vector3(-2.42, 0.2, 0.18), Vector3(0.46, 0.56, 0.4), 52.0, {"egim": Vector3(84, 0, 0), "doygunluk": 0.45, "ton": Color(0.84, 0.76, 0.62)})
	_meydan_isleri()
	_meydan_obekleri()


## Ön alanda iş görenler (oylama 4: "ön yarı bomboş çakıl"): kütüğe oturmuş çadır kazığı yontan er, su arabasının yanında odun
## yaran er, ikisinin arasında ocağın kokusuna gelmiş köpek
func _meydan_isleri() -> void:
	var y := Vector3(1.98, 0, 0.3)
	var yontan := _meydan_kisi({"coat": Color("8a5a34"), "pants": Color("3a2a1e"), "hat": "turban", "beard": true, "mustache": true}, y, y + Vector3(-0.5, 0, 3.0), "whittle")
	yontan.set_meta("no_chat", true)
	var ark := Vector3(0.5, 0, -3.0).normalized()
	var ot := y + ark * 0.04 + Vector3(0, 0.17, 0)
	Mutfak.direkler(self, [[ot - ark.cross(Vector3.UP) * 0.5, ot + ark.cross(Vector3.UP) * 0.62, 0.2]], Color("5e4a34"), 811)
	var o := Vector3(5.0, 0, 0.75)
	var yon := Vector3(-0.62, 0, 0.55).normalized()
	var yaran := _meydan_kisi({"coat": Color("6a6a4a"), "pants": Color("2a2a30"), "hat": "turban", "mustache": true}, o, o + yon, "chop")
	yaran.set_meta("no_chat", true)
	var kut := o + yon * 0.82
	Mutfak.coklu(self, "esya/el/esya_kutuk", [Mutfak.direk(kut + Vector3(0, -0.05, 0), kut + Vector3(0, 0.55, 0), 0.3, 0.7)])      # yarma kütüğü: üstünde halkaları (postlu tabureydi)
	Mutfak.kati(self, Vector3(0.55, 0.55, 0.55), kut + Vector3(0, 0.275, 0))
	yaran.give_tool("axe", {"activity": "chop"})
	var hd := kut + Vector3(0, 0.8, 0)      # balta kütüğün üstündeki odunun tepesine iner
	yaran.is_hedefi(global_transform * hd if is_inside_tree() else hd)
	var od: Array = [Mutfak.direk(kut + Vector3(0, 0.53, 0), kut + Vector3(0.02, 0.8, 0.01), 0.075, 0.4)]
	for i in 9:      # yarılmış odunlar kütüğün dibinde
		var a := 0.5 + i * 0.62
		var c := kut + Vector3(cos(a) * (0.5 + 0.12 * (i % 3)), 0.055 + 0.09 * float(i % 4 == 3), sin(a) * (0.5 + 0.12 * (i % 3)))
		var d := Vector3(sin(a * 2.3), 0.0, cos(a * 2.3)) * 0.19
		od.append(Mutfak.direk(c - d, c + d, 0.055, i * 1.1))
	Mutfak.coklu(self, "esya/el/esya_kutuk", od)
	var hf := func(x: float, z: float) -> float: return CampDay.height(x, z)
	Nature.ground_detail(self, Rect2(0.6, -0.4, 5.4, 3.0), "chips", 11.0, 643, hf, func(x: float, z: float) -> bool:
		var q := Vector2(x, z)
		return q.distance_to(Vector2(1.9, 0.75)) < 0.55 or q.distance_to(Vector2(kut.x, kut.z)) < 0.95)
	preload("res://scripts/level/kopek.gd").kur(self, Vector3(2.95, 0, -0.45), -2.5)
	Mutfak.kati(self, Vector3(0.3, 0.55, 0.7), Vector3(2.95, 0.27, -0.45), rad_to_deg(-2.5))


## Meydanın orta alanı (oylama 3: "geniş ve boş"): kilimdekilerin yemek ateşi, mutfağın doğusunda bölük ateşi, hattatın ardında
## kışlık odun, saman ve kap kacak. Yürüyüş hatları (otağ yolu |x| < 1,3; mutfak, Tercüman ve topçu çizgileri) açık.
func _meydan_obekleri() -> void:
	Mutfak.ocak(self, Transform3D(Basis(Vector3.UP, 0.6), Vector3(1.98, 0, -0.95)))
	Mutfak.kati(self, Vector3(0.95, 0.6, 0.95), Vector3(1.98, 0.3, -0.95))
	var od: Array = []
	for i in 6:
		var c := Vector3(1.28 + (i % 3) * 0.135 + (i / 3) * 0.07, 0.06 + (i / 3) * 0.105, -1.95 + (i % 2) * 0.03)
		var d := Vector3(sin(0.35 + (i % 3 - 1) * 0.07), 0, cos(0.35 + (i % 3 - 1) * 0.07)) * 0.27
		od.append(Mutfak.direk(c - d, c + d, 0.062, i * 1.7))
	Mutfak.coklu(self, "esya/el/esya_kutuk", od)
	# Bölük ateşi: iki kütük, yer yatakları, odun, tencere; başında oturanlar
	var at := Vector3(-6.0, 0, -8.8)
	var ab := Node3D.new()
	ab.position = at
	add_child(ab)
	Mutfak.yer_ocagi(ab, 0.42, 88)
	Mutfak.kati(self, Vector3(0.9, 0.5, 0.9), at + Vector3(0, 0.25, 0))
	Mutfak.ates_basi(self, at, 1.14, 9, 2, CampDay.height)
	# Hattatın ardındaki yük: odun istifi, saman, fıçı, küfe, dürülü hasırlar
	var yk := Node3D.new()
	yk.name = "MeydanYuku"
	yk.position = Vector3(6.2, 0, -9.3)
	yk.rotation_degrees.y = -24.0
	add_child(yk)
	Mutfak.odun_istifi(yk, Vector3(1.7, 0.72, 0.8), 12)
	Mutfak.kati(yk, Vector3(1.8, 0.75, 0.85), Vector3(0, 0.37, 0))
	GModel.koy(yk, "saman_yigini2", Vector3(-1.35, -0.05, -0.5), 15.0, GModel.gercek_hedef("saman_yigini2", {"kat": "bitki", "carpan": 0.5}))
	Mutfak.fici(yk, Vector3(1.35, 0, 0.1), 15.0, 0.95)
	Mutfak.esya(yk, "esya_sepet", Vector3(0.75, 0, 0.78), Vector3(0.5, 0.36, 0.5), 50.0)
	var hs: Array = []
	for i in 3:
		var hc := Vector3(-0.38 + i * 0.04, 0.1 + float(i == 2) * 0.165, 0.74 - i * 0.2 * float(i < 2) - 0.1 * float(i == 2))
		var hd := Vector3(0.5, 0, 0.03 - i * 0.03)
		hs.append(Mutfak.direk(hc - hd, hc + hd, 0.1, i * 1.3))
	Mutfak.coklu(yk, "esya/el/esya_hasir_rulo", hs)
	Mutfak.esya(yk, "esya_kazan", Vector3(0.2, 0.72, 0), Vector3(0.42, 0.3, 0.42), 30.0)


func _meydan_kisi(gorunus: Dictionary, p: Vector3, bak: Vector3, is_adi: String) -> Person:
	var s := Person.new(gorunus)
	s.set_meta("gderi_tip", "osm_asker")
	s.position = p
	s.rotation.y = atan2(bak.x - p.x, bak.z - p.z)
	add_child(s)
	if is_adi != "":
		s.set_activity(is_adi)
	return s


func _post(pos: Vector3, h: float) -> void:
	var b := Props.solid(self, Vector3(0.18, h, 0.18), pos + Vector3(0, h * 0.5, 0), Color.WHITE)
	b.get_child(0).visible = false
	b.set_meta("no_climb", true)


func _sign(pos: Vector3, text: String, rot := 0.0) -> void:
	if Mutfak.acik():
		Mutfak.tabela(self, pos, text, rot)
		return
	Props.cyl(self, 0.05, 2.2, pos + Vector3(0, 1.1, 0), Color("4a3020"), Vector3.ZERO, 5)
	_post(pos, 2.2)
	Props.box(self, Vector3(1.8, 0.45, 0.06), pos + Vector3(0, 2.0, 0), Color("c8a868"), Vector3(0, rot, 0))
	var n := Vector3(sin(deg_to_rad(rot)), 0, cos(deg_to_rad(rot)))
	preload("res://scripts/level/el_yazi.gd").tabela(self, text, pos + Vector3(0, 2.0, 0) + n * 0.035, 36, Color("2a1a10"), Vector3(0, rot, 0), 1.6)
	# Arka yüz de yazılı: öbür taraftan boş, beyaz bir tahta görünmesin
	preload("res://scripts/level/el_yazi.gd").tabela(self, text, pos + Vector3(0, 2.0, 0) - n * 0.035, 36, Color("2a1a10"), Vector3(0, rot + 180.0, 0), 1.6)


# ---------------------------------------------------------------- A · mutfak

## Mutfağın batısında tavuk kümesi: çitle çevrili avlu, kümes, yem; üç serbest tavuk (kovalanabilir).
## Hattat (yan karakter): tercüman çadırının yanında alçak yazı masası, kâğıtlar, hokka.
func _build_calligrapher() -> void:
	var p := Vector3(7.2, 0, -5.4)
	var ms := Props.solid(self, Vector3(1.2, 0.35, 0.6), p + Vector3(0, 0.175, 0.7), Color("6b4428"))
	# Masanın uzun kenarı hattatın önünde (dikine duruyor, kâğıt yarısı boşta, divit havada kalıyordu)
	var yz: Node3D = GModel.koy(self, "edirne_yazi_masasi", p + Vector3(0, 0, 0.74), 90.0, {"ayak": Vector2(9.0, 0.98), "kat": "ahsap"}) if Mutfak.acik() else null
	var ym := yz != null
	if ym:      # ASCI 44: kutu sıra yerine yer masası, divit, kâğıt; yanında rulolar
		ms.get_child(0).visible = false
		var ub := Mutfak.ust_y(yz)
		Mutfak.esya(self, "esya/el/esya_not_yapragi", p + Vector3(-0.08, ub + 0.002, 0.74), Vector3(0.22, 0.008, 0.31), 6.0, {"e": Mutfak.YATIK})
		GModel.koy(self, "edirne_divit_hokka", p + Vector3(0.29, ub, 0.72), 70.0, {"gomme": 0.0, "boy": 0.1, "kat": "metal"})
		for k in 3:
			Mutfak.esya(self, "esya/el/esya_harita_rulosu", p + Vector3(-0.92 + (k % 2) * 0.09, 0.055 * float(k == 2), 0.45 + k * 0.03), Vector3(0.44, 0.07, 0.07), 80.0 + k * 9.0, {"ana": ""})
	else:
		Props.box(self, Vector3(0.5, 0.01, 0.35), p + Vector3(-0.2, 0.36, 0.7), Color("efe6cf"), Vector3(0, 8, 0))
		Props.cyl(self, 0.05, 0.08, p + Vector3(0.35, 0.39, 0.65), Color("1a1a1a"), Vector3.ZERO, 8)
		Props.cyl(self, 0.006, 0.25, p + Vector3(0.3, 0.45, 0.7), Color("c8a060"), Vector3(0, 0, 30), 4)
	for k in (0 if ym else 3):
		Props.cyl(self, 0.04, 0.4, p + Vector3(-0.8, 0.05 + k * 0.08, 0.3), Color("efe6cf"), Vector3(0, 0, 90), 6)
	var h := Person.new({"coat": Color("3a4a6a"), "pants": Color("2a2a30"), "hat": "turban", "beard": true, "robe": Color("3a4a6a"), "hair": Color("5a5a5a")})
	h.set_meta("gderi_tip", "osm_ulema")      # G25b: kadro modeli tipi
	h.position = p
	add_child(h)
	h.set_activity("write")
	Props.interactable(self, "npc:calligrapher", Vector3(1.2, 2.0, 1.4), p + Vector3(0, 1.0, 0.3))


func _build_chicken_yard() -> void:
	var yard := Rect2(-20.2, -2.0, 6.0, 7.0)      # doğu kenarı mutfak ateşinden 2,2 m: çit ateş başında oturanların içinden geçiyordu
	var wood := Color("8a6440")
	var c := Vector3(yard.get_center().x, 0, yard.get_center().y)
	var yeni := Mutfak.acik()
	if yeni:
		Mutfak.cit(self, yard)
	for x in ([] if yeni else [yard.position.x, yard.end.x]):
		Props.box(self, Vector3(0.06, 0.06, yard.size.y), Vector3(x, 0.55, c.z), wood)
		Props.box(self, Vector3(0.06, 0.06, yard.size.y), Vector3(x, 0.25, c.z), wood)
	for z in ([] if yeni else [yard.position.y, yard.end.y]):
		Props.box(self, Vector3(yard.size.x, 0.06, 0.06), Vector3(c.x, 0.55, z), wood)
		Props.box(self, Vector3(yard.size.x, 0.06, 0.06), Vector3(c.x, 0.25, z), wood)
	# Çit katıdır (içinden yürünmez; 0,6 m: üstünden atlanıp tavuk kovalanabilir)
	for spec: Array in [[Vector3(0.12, 0.6, yard.size.y), Vector3(yard.position.x, 0.3, c.z)], [Vector3(0.12, 0.6, yard.size.y), Vector3(yard.end.x, 0.3, c.z)],
			[Vector3(yard.size.x, 0.6, 0.12), Vector3(c.x, 0.3, yard.position.y)], [Vector3(yard.size.x, 0.6, 0.12), Vector3(c.x, 0.3, yard.end.y)]]:
		var fb := Props.solid(self, spec[0], spec[1], Color.WHITE)
		fb.get_child(0).visible = false
	var x := yard.position.x
	while x <= yard.end.x + 0.01 and not yeni:
		for z in [yard.position.y, yard.end.y]:
			Props.cyl(self, 0.04, 0.7, Vector3(x, 0.35, z), Color("6b4428"), Vector3.ZERO, 4)
		x += 1.5
	var km := Vector3(yard.position.x + 0.9, 0, yard.position.y + 0.8)
	if yeni and GModel.koy(self, "sundurma", km, 90.0, {"uyum": "olcek", "olcek": 1.45, "kat": "ahsap"}) != null:
		Mutfak.kati(self, Vector3(1.2, 1.2, 1.2), km + Vector3(0, 0.6, 0))      # tahta kümes; önünde saman
		for k in 3:
			GModel.koy(self, "saman_yigini2", km + Vector3(1.05 - k * 0.55, -0.03, 1.0 + (k % 2) * 0.25), k * 70.0, GModel.gercek_hedef("saman_yigini2", {"kat": "bitki", "carpan": 0.3 + 0.07 * (k % 2)}))
	else:
		Props.solid(self, Vector3(1.4, 1.0, 1.1), km + Vector3(0, 0.5, 0), Color("a07a4e"))
		Props.prism(self, Vector3(1.6, 0.6, 1.3), km + Vector3(0, 1.3, 0), Color("8a2b22"))
	for k in 8:
		Props.ball(self, 0.04, Vector3(c.x + randf_range(-1.5, 1.5), 0.03, c.z + randf_range(-1.5, 1.5)), Color("e0b85a"), Vector3.ONE, 4)
	for k in 3:
		var hen := Chicken.new()
		hen.yard = yard
		hen.position = Vector3(c.x - 1.0 + k, 0, c.z - 1.0 + k * 0.8)
		add_child(hen)


## Dolaşan askerlerin girmediği yerler (Dressing "yaya_yok"; ByzCity'deki gibi). Bölüm add_child'dan önce ekler: 7'de Büro kapısıyla
## masanın arası (yürüyenler gökten inmiş kapının önünden, daktilonun içinden geçer gibi geçiyordu)
var yaya_yok: Array = []

func _build_kitchen() -> void:
	var c := Vector3(-13.0, 0, -8.0)
	var yeni := Mutfak.acik()
	if yeni:
		Mutfak.tente(self, c, Vector2(6.0, 4.0), Color("c2b08a"), Color("8a2b22"), [Vector2(-1.8, -0.8), Vector2(0.0, -0.8), Vector2(1.8, -0.8)])
	else:
		_pavilion(c, Vector2(6.0, 4.0), Color("e0d4b8"), Color("8a2b22"))
	if yeni:      # tentenin doğu alnına asılı: ayaklı levha tezgâhı ve kazanları örtüyordu (kör oylama 3)
		Mutfak.tabela(self, c + Vector3(3.0, 0.52, 0), "MUTFAK", 90.0, 2.5)
	else:
		_sign(Vector3(-9.0, 0, -3.8), "MUTFAK", 45.0)
	# Kazanlar ve ocak
	for i in 3:
		var p := c + Vector3(-1.8 + i * 1.8, 0, -0.8)
		# G26: sacayaklı bakır kazan modeli (altında kendi ateşi); ışık aynı (titreme listesi)
		var icerik: Color = [Color("a8763a"), Color("d8c89a"), Color("9a4a26")][i]      # nohut, yoğurt çorbası, etli
		if yeni and Mutfak.kazan(self, p, [1.12, 0.94, 1.2][i], 30.0 + i * 50.0, {"icerik": icerik, "ayak": 0.36}) != null:
			lights.append(_ates_isigi(p + Vector3(0, 0.05, 0), 0.5))
		elif GModel.koy(self, "kazan", p, 30.0 + i * 50.0, {"boy": 1.35, "ayak": Vector2(1.3, 1.3), "kat": "metal"}) != null:
			lights.append(_ates_isigi(p + Vector3(0, 0.05, 0), 0.5))
			if yeni:      # modelin durağan alevinin içinde titreyen alev
				Flame.add(self, p + Vector3(0, 0.1, 0), 0.42, 0.55, 0.9)
				Flame.tongue(self, p + Vector3(0.1, 0.08, 0.08), 0.24, 0.38)
		else:
			Props.cyl(self, 0.5, 0.4, p + Vector3(0, 0.2, 0), Color("6a6a70"), Vector3.ZERO, 8)
			Props.cyl(self, 0.62, 0.7, p + Vector3(0, 0.75, 0), Color("b87a3a"), Vector3.ZERO, 12, 0.55)
			Props.cyl(self, 0.56, 0.02, p + Vector3(0, 1.11, 0), Color("d8b070"), Vector3.ZERO, 12)
			lights.append(Night.campfire(self, p + Vector3(0, 0.05, 0), 0.5))
		var kb := Props.solid(self, Vector3(1.1, 1.1, 1.1), p + Vector3(0, 0.55, 0), Color.WHITE)     # kazanın içinden geçilmesin
		kb.get_child(0).visible = false
		kb.set_meta("no_climb", true)
	# Tezgâh, soğan ve nohut çuvalları. G26b: ahşap sehpalı tezgâh `ordugah_tezgah` (×1,2: 2,4 × 0,9 m, üstü 0,9 m; Kadri'nin
	# kesme tahtası 0,905'te); çarpışma kutusu modelin boyunda, mallar onun üstünde (×0,84 sıkıştırıldı)
	var tz := Props.solid(self, Vector3(3.0, 0.9, 0.8), c + Vector3(0, 0.45, 1.4), Color("8a6440"))
	var gsk := 1.0
	if GModel.koy(self, "ordugah_tezgah", c + Vector3(0, 0, 1.4), 90.0, GModel.gercek_hedef("ordugah_tezgah", {"kat": "ahsap", "carpan": 1.2, "doku": "res://assets/textures/ordugah/tezgah_mutfak.res"})) != null:
		tz.get_child(0).visible = false
		tz.scale = Vector3(0.8, 1.0, 1.0)
		gsk = 0.84
	if yeni:
		_mutfak_erzak(c)
	elif Kit.has_food():
		# Hazır yiyecekler (Quaternius Ultimate Food, CC0): ekmek, patlıcan, şalgam, tavuk budu, tabaklar, bıçak
		var goods := ["Bread", "Bread", "Turnip", "Turnip", "Turnip", "Lettuce_Whole", "Mushroom", "Turnip"]
		# Kadri'nin önü (kesme tahtası, tezgâhın ortası) açık kalır: mallar iki yana (tahta önündeki
		# patlıcanların ardında kalıyordu)
		var gx := [-1.38 * gsk, -1.08 * gsk, -0.78 * gsk, 0.48 * gsk, 0.76 * gsk, 1.04 * gsk, -1.23 * gsk, 0.62 * gsk]
		for i in 8:
			Kit.food(self, goods[i], c + Vector3(gx[i], 0.9, 1.35 + (i % 2) * 0.12), i * 0.7)
		Kit.food(self, "Knife", c + Vector3(1.3 * gsk, 0.9, 1.6), 0.4)
		for i in 3:
			var px: float = [-1.05, -0.6, 0.6][i] * gsk
			Kit.food(self, "Plate", c + Vector3(px, 0.9, 1.72), 0.0)
			Kit.food(self, ["ChickenLeg", "Bread_Slice", "Fish"][i], c + Vector3(px, 0.92, 1.72), i * 1.3)
		# Ocak başında tencereler ve tava
		Kit.food(self, "CookingPot2_Soup", c + Vector3(2.1, 0, 0.3), 0.3)
		Kit.food(self, "CookingPot", c + Vector3(2.25, 0, 0.85), 1.1)
		Kit.food(self, "FryingPan", c + Vector3(1.2, 0, 0.45), 2.0)
		Kit.food(self, "Jar_Large", c + Vector3(-2.7, 0, 0.3), 0.0)
	else:
		for i in 6:
			Props.ball(self, 0.09, c + Vector3(-1.2 + i * 0.45, 0.98, 1.4), Color("c8a060") if i % 2 == 0 else Color("e8e0cc"), Vector3.ONE, 6)
	for i in (0 if yeni else 3):
		Props.ball(self, 0.35, c + Vector3(2.9, 0.3, -1.4 + i * 0.8), Color("c8b894"), Vector3(1, 0.9, 1), 7)
	var sk := Props.solid(self, Vector3(0.7, 0.6, 2.3), c + Vector3(2.9, 0.3, -0.6), Color.WHITE)     # çuvallar
	sk.get_child(0).visible = false
	sk.set_meta("no_climb", true)
	# Kadri'nin dev kazanı ve erzak fıçıları (Kimi modelleri)
	if yeni:
		if Mutfak.kazan(self, c + Vector3(-3.6, 0, -1.2), 1.42, 20.0, {"ayak": 0.4}) == null:
			GModel.koy(self, "kazan", c + Vector3(-3.6, 0, -1.2), 20.0, {"boy": 1.6, "ayak": Vector2(1.6, 1.6), "kat": "metal"})
		Mutfak.kati(self, Vector3(1.35, 1.4, 1.35), c + Vector3(-3.6, 0.7, -1.2))
		# Karıştırma küreği kazanın ağzına dayalı, kepçe kenarında
		Mutfak.esya(self, "esya/el/esya_karistirma_kuregi", c + Vector3(-3.25, 0.95, -0.95), Vector3(0.14, 1.35, 0.05), 40.0, {"ana": "-y", "egim": Vector3(-14, 0, -20)})
	else:
		Props.solid_model(Props.model(self, "cauldron", c + Vector3(-3.6, 0, -1.2), 20.0, 1.2))
	Props.interactable(self, "mg:cauldron", Vector3(1.8, 1.6, 1.8), c + Vector3(-3.6, 0.8, -1.2))
	for bp in [c + Vector3(-3.4, 0, 1.3), c + Vector3(-3.6, 0, 2.2), c + Vector3(-4.3, 0, 1.7)]:
		var by := randf() * 360.0
		if yeni:
			Mutfak.fici(self, bp, by, 1.05)
		else:
			Props.solid_model(Props.model(self, "barrel", bp, by))
	kadri = Person.new({"face": "kadri", "coat": Color("f3efe4"), "pants": Color("6a5a48"), "hat": "cook", "mustache": true, "hair": Color("2a1e14"), "apron": Color("e8e2d4"), "skin": Color("d9a07a")})
	kadri.position = KADRI_POS
	kadri.scale = Vector3(1.12, 1.0, 1.12)
	kadri.set_meta("no_unclip", true)      # tezgâhın ardındaki yeri elle verildi: birleşik ağın kutusu onu 2,4 m öteye, tezgâhın önüne itiyor, E ile konuşulamıyordu
	add_child(kadri)
	kadri.set_activity("chop")
	# Satır elde, önünde tezgâhta kesme tahtası ve doğranan soğan (eskiden eli boş havayı doğruyordu)
	# Satır: kasap satırı (31 cm; ağzın en alt noktası tahta yüzünün ~5 cm altına iner: doğrarken tahtaya gömülür)
	kadri.give_tool("cleaver", {"scale": 1.1})
	# (Tahta, soğan, kütük ve odunlar tek birleşik ağ: Dressing; çizim sayısı artmasın)
	var dk := Dressing.new(458)
	dk.at(Vector3.ZERO, 0.0)
	# Satırın indiği yer (sonda: ağzın en alt noktası Kadri'nin 0,55 m önünde, 0,87 m'de): tahta tam orada, üstü 0,905
	var board := KADRI_POS + Vector3(0.0, 0.89, 0.62)
	if yeni:
		Mutfak.esya(self, "esya_kalas", board - Vector3(0, 0.015, 0), Vector3(0.56, 0.03, 0.28), 4.0, {"ana": "", "ton": Color(1.5, 1.3, 1.05)})
		var bs := Mutfak.Boya.new()
		Mutfak.sogan(bs, board + Vector3(-0.2, 0.012, 0.05), 0.6, 1.15, Vector3(0, 0, 0.0))
		Mutfak.sogan(bs, board + Vector3(-0.13, 0.05, -0.06), 2.0, 1.05, Vector3(1.5, 0, 0.2))
		for k in 7:       # halka doğranmış soğan: ince beyaz halkalar
			var hr := 0.034 - absf(k - 3) * 0.004
			bs.torna(Mutfak._xf(board + Vector3(0.05 + k * 0.03, 0.017 + 0.004 * (k % 3), (k % 3 - 1) * 0.028), k * 0.9, 1.0, Vector3(0.12 * (k % 3), 0, 0.2)),
				[Vector2(hr * 0.45, 0.0), Vector2(hr, 0.0), Vector2(hr * 1.02, 0.006), Vector2(hr * 0.8, 0.0085), Vector2(hr * 0.62, 0.006), Vector2(hr * 0.45, 0.0075)],
				func(t: float, _a: float, g: float) -> Color: return Color("c9c0a4").lerp(Color("8f8650"), clampf(0.5 * float(t < 0.35) + g * 0.4, 0.0, 1.0)), 16)
		bs.kur(self, "Dogranan")
	else:
		dk.box(Vector3(0.55, 0.03, 0.28), board, Color("b08a5a"), Vector3(0, 4, 0))
		dk.ball(0.075, board + Vector3(-0.19, 0.075, 0.03), Color("d8b878"), Vector3(1, 0.85, 1), 7)
		for k in 5:
			dk.box(Vector3(0.05, 0.012, 0.09), board + Vector3(0.06 + k * 0.045, 0.021, 0.0 + (k % 2) * 0.03), Color("efe6cf"), Vector3(0, k * 17, 0))
	# Odun yarma kütüğü, saplı balta ve yarılmış odun yığını (mutfağın doğu köşesi; ocakların odunu)
	var chop := Vector3(-8.6, 0, -11.3)
	if yeni:
		Mutfak.coklu(self, "esya/el/esya_kutuk", [Mutfak.direk(chop + Vector3(0, -0.05, 0), chop + Vector3(0, 0.57, 0), 0.31, 0.4)])
		GModel.koy(self, "ordugah_kalas_yigini", chop + Vector3(1.15, 0, 0.1), 70.0, {"uyum": "olcek", "olcek": 1.25, "kat": "ahsap"})
		Mutfak.kati(self, Vector3(0.95, 0.6, 1.1), chop + Vector3(1.15, 0.3, 0.1))
	else:
		dk.cyl(0.3, 0.55, chop + Vector3(0, 0.275, 0), Color("6b4a2e"), Vector3.ZERO, 9)
		dk.cyl(0.28, 0.02, chop + Vector3(0, 0.555, 0), Color("c8a878"), Vector3.ZERO, 9)
	var axe := Items.tool_model("axe")
	# Ağzı (-Y) kütüğe gömülü, sap (+Z'nin tersi) yukarı kalkık
	var az := Vector3(0.75, -0.45, 0.0).normalized()
	var ay := Vector3(0.45, 0.75, 0.0).normalized()
	var aln := float(axe.get_meta("len", 0.7))
	axe.transform = Transform3D(Basis(ay.cross(az), ay, az), chop + Vector3(0, 0.6, 0) - az * aln + ay * 0.05)
	add_child(axe)
	for k in (0 if yeni else 6):
		dk.cyl(0.07, 0.5, chop + Vector3(0.85, 0.08 + (k / 3) * 0.13, -0.3 + (k % 3) * 0.15 + (k / 3) * 0.07), Color("8a6440"), Vector3(90, 0, 0), 5)
	if not yeni:
		dk.build(self)
	Props.interactable(self, "kadri", Vector3(1.2, 2.0, 1.2), KADRI_POS + Vector3(0, 1.0, 0))


## ASCI 44: tezgâhın üstü ve mutfağın çevresi. Kadri'nin önü (tahta, ±0,34 m) boş kalır; mallar iki yanda, ayrı işler:
## solda ekmek ve kâseler, sağda sebze. Yerde nohut, bulgur ve un çuvalları, sepetler, küp; dışarıda taş ocak, kil fırın.
func _mutfak_erzak(c: Vector3) -> void:
	var b := Mutfak.Boya.new()
	var ty := 0.9
	var o := c + Vector3(0, ty, 1.4)
	# Sol: üst üste somun ve pide
	for q: Array in [[-1.02, 0.02, -0.12, 0.3, 1.0], [-0.72, 0.0, -0.17, 1.2, 0.95], [-0.88, 0.085, -0.13, 2.1, 0.95]]:
		Mutfak.somun(b, o + Vector3(q[0], q[1], q[2]), q[3], q[4])
	for k in 4:
		Mutfak.pide(b, o + Vector3(-0.97 + (k % 2) * 0.03, k * 0.024, 0.2 - (k % 2) * 0.02), k * 1.1, 0.92)
	Mutfak.esya(self, "esya/el/esya_yahni_tabagi", o + Vector3(-0.56, 0, 0.2), Vector3(0.25, 0.07, 0.25), 20.0)
	for k in 4:
		Mutfak.kase(b, o + Vector3(-0.44, k * 0.02, -0.2), k * 0.9, 0.95, false, k)
	Mutfak.esya(self, "esya/el/esya_tahta_kasik", o + Vector3(-0.72, 0, 0.27), Vector3(0.24, 0.025, 0.05), 65.0, {"ana": ""})
	# Sağ: sebze
	Mutfak.lahana(b, o + Vector3(0.98, 0, -0.1), 0.4, 1.0)
	Mutfak.lahana(b, o + Vector3(0.74, 0, -0.2), 1.9, 0.88)
	for k in 3:
		Mutfak.salgam(b, o + Vector3(0.52 + k * 0.1, 0.045, 0.02 + (k % 2) * 0.05), k * 1.3, 0.95, Vector3(1.35, 0, 0))
	for k in 6:      # pırasa ve mor havuç (Nisan: patlıcan yok)
		Mutfak.pirasa(b, o + Vector3(0.56 + (k % 3) * 0.05, 0.03 * float(k / 3), 0.16), PI * 0.5 + 0.5 + k * 0.05, 0.85)
	for k in 5:
		Mutfak.havuc(b, o + Vector3(0.3 + (k % 3) * 0.045, 0.028 * float(k / 3), 0.24), 0.3 + k * 0.12, 1.05, k == 3)
	for k in 5:
		Mutfak.sogan(b, o + Vector3(0.95 + (k % 3) * 0.085, 0.0 if k < 3 else 0.055, 0.16 + (k / 3) * 0.05 + (k % 2) * 0.03), k * 1.7, 0.95, Vector3(0.5 * (k % 2), 0, 0.35))
	Mutfak.esya(self, "esya/el/esya_testi", o + Vector3(-1.1, 0, 0.26), Vector3(0.15, 0.27, 0.15), -30.0)
	# Direk aralarında asılı soğan hevengi (Kadri'nin ve kazanların önünü kapatmaz)
	# Her heveng, tezgâh, çuvallar ve sepetler ayrı ağ: tek ağın kutusu bütün mutfağı (Kadri'yi de) kaplıyordu
	for q: Array in [[-2.55, 0.8], [-2.3, 0.62], [2.45, 0.7]]:
		var hb := Mutfak.Boya.new()
		Mutfak.heveng(hb, self, c + Vector3(q[0], 3.02, 2.0), q[1])
		hb.kur(self)
	b.kur(self)
	b = Mutfak.Boya.new()
	# Çuvallar: ağzı açık bez çuvallar; bulgur, nohut, mercimek, un
	for q: Array in [[2.95, -1.4, 15.0, 1.12, "a8824a", "7a5626"], [2.88, -0.72, 130.0, 1.0, "b8945a", "8a6434"], [3.0, -0.05, 250.0, 1.08, "7a3f1c", "54280f"], [2.42, 0.22, 60.0, 0.86, "c4b494", "a8987a"]]:
		var ck := float(q[3])
		var cp := c + Vector3(q[0], -0.03, q[1])
		Mutfak.esya(self, "esya_barut_torbasi", cp, Vector3(0.54, 0.66, 0.5) * ck, q[2], {"ton": Color(0.86, 0.74, 0.56)})
		Mutfak.tane(b, cp + Vector3(0, 0.62 * ck, 0), 0.165 * ck, 0.07, Color(q[4]), Color(q[5]))
	b.kur(self)
	b = Mutfak.Boya.new()
	# Sepetler: soğan ve lahana
	for q: Array in [[-2.45, 0.55, 0], [-2.0, 0.95, 1]]:
		var sp := c + Vector3(q[0], 0, q[1])
		Mutfak.esya(self, "esya_sepet", sp, Vector3(0.5, 0.34, 0.5), 40.0 * q[2])
		Mutfak.kati(self, Vector3(0.42, 0.34, 0.42), sp + Vector3(0, 0.17, 0))
		Mutfak.sepet_dolu(b, sp, 0.5, 0.34, q[2])
	Mutfak.esya(self, "esya/el/esya_testi", c + Vector3(1.55, 0, 0.75), Vector3(0.3, 0.52, 0.3), 70.0)
	Mutfak.esya(self, "esya_toprak_comlek", c + Vector3(1.25, 0, 0.45), Vector3(0.38, 0.36, 0.38), 10.0)
	Mutfak.esya(self, "esya_kova", c + Vector3(-2.75, 0, -1.6), Vector3(0.36, 0.44, 0.36), 25.0)
	b.kur(self)
	# Tentenin arkasında taş ocak ve kil ekmek fırını, yanlarında su arabası
	for q: Array in [["ordugah_saha_mutfagi", Vector3(-1.9, 0, -3.7), 180.0, 1.55, Vector3(1.2, 1.2, 1.0)], ["ordugah_seyyar_firin", Vector3(1.2, 0, -3.9), 160.0, 1.7, Vector3(1.4, 1.2, 1.5)]]:
		var h := {"uyum": "olcek", "olcek": q[3], "kat": "tas"}
		if q[0] == "ordugah_seyyar_firin":      # sıvalı kil: dokusu balkabağı gibi turuncuydu
			h["doygunluk"] = 0.45
			h["ton"] = Color(0.98, 0.93, 0.84)
		if GModel.koy(self, q[0], c + q[1], q[2], h) != null:
			Mutfak.kati(self, q[4], c + q[1] + Vector3(0, q[4].y * 0.5, 0), q[2])
	for k in 3:      # kazanlardan çorba buğusu
		Vfx.smoke_wisp(self, to_global(c + Vector3(-1.8 + k * 1.8, 1.15, -0.8)), 1.7)


## G26: modelin kendi ateşi olan ocaklarda yalnız ışık (Night.campfire ile aynı renk/güç/menzil; titreme tabanı)
func _ates_isigi(pos: Vector3, size: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, 0.9 * size, 0)
	light.light_color = Color("ff9a40")
	light.light_energy = 2.2 * size
	light.omni_range = 9.0 * size
	light.set_meta("base", light.light_energy)
	add_child(light)
	return light


# ---------------------------------------------------------------- B · tercüman

func _build_interpreter() -> void:
	var c := Vector3(13.0, 0, -8.0)
	var t := Night.tent(self, c + Vector3(0, 0, -2.2), 3.0, Color("e8e0cc"), Color("2f5fa8"))
	t.rotation.y = 0.0
	_sign(Vector3(9.0, 0, -3.8), "TERCÜMAN", -45.0)
	# Masa, parşömenler, mürekkep
	var ms := Props.solid(self, Vector3(1.8, 0.75, 0.9), c + Vector3(0, 0.375, 2.2), Color("7a5a38"))     # masanın içinden geçilmesin
	var tm := Mutfak.acik() and GModel.koy(self, "ordugah_tezgah", c + Vector3(0, 0, 2.2), 90.0, GModel.gercek_hedef("ordugah_tezgah", {"kat": "ahsap", "carpan": 1.0})) != null
	if tm:      # ASCI 44: kutu masa yerine sehpalı masa, rulolar, açık defter, divit
		ms.get_child(0).visible = false
		for i in 5:
			Mutfak.esya(self, "esya/el/esya_harita_rulosu", c + Vector3(-0.62 + (i % 3) * 0.1, 0.75 + 0.065 * float(i / 3), 2.12 + (i % 3) * 0.02), Vector3(0.46, 0.07, 0.07), 84.0 + i * 7.0, {"ana": ""})
		Mutfak.esya(self, "esya_acik_kitap_kirmizi", c + Vector3(-0.05, 0.75, 2.2), Vector3(0.42, 0.05, 0.3), 184.0)
		GModel.koy(self, "edirne_divit_hokka", c + Vector3(0.42, 0.75, 2.15), 200.0, {"boy": 0.12, "kat": "metal"})
		Mutfak.esya(self, "esya_kalas", c + Vector3(0, 0.36, 2.69), Vector3(1.66, 0.34, 0.035), 0.0, {"ana": "", "ton": Color(1.3, 1.2, 1.05)})
		if load("res://scripts/level/el_yazi.gd").yaz(self, "7 DİL · 1 TERCÜMAN", c + Vector3(0, 0.53, 2.714), 1.4, 0.15, Color("f3e4bd")) == null:
			Props.label(self, "7 DİL · 1 TERCÜMAN", c + Vector3(0, 0.53, 2.712), 30, Color("e4d6b0"), Vector3.ZERO, 1.4)
	for i in (0 if tm else 4):
		Props.cyl(self, 0.05, 0.5, c + Vector3(-0.6 + i * 0.35, 0.8, 2.0), Color("efe6cf"), Vector3(0, 0, 90), 6)
	# "7 dil" tabelası: masanın önüne asılı (havada durmasın, Lütfi'nin yüzünü de örtmesin)
	if not tm:
		Props.cyl(self, 0.06, 0.1, c + Vector3(0.7, 0.8, 2.4), Color("1a1a1a"), Vector3.ZERO, 8)
		Props.box(self, Vector3(1.6, 0.45, 0.04), c + Vector3(0, 0.52, 2.67), Color("f4f1ea"))
		Props.label(self, "7 DİL · 1 TERCÜMAN", c + Vector3(0, 0.52, 2.7), 30, Color("2f5fa8"), Vector3.ZERO, 1.4)
	lutfi = Person.new({"face": "lutfi", "coat": Color("3a6b3a"), "pants": Color("2a3a2a"), "hat": "turban", "mustache": true, "beard": true, "hair": Color("3a2a1e"), "robe": Color("3a6b3a")})
	lutfi.position = LUTFI_POS
	add_child(lutfi)
	Props.interactable(self, "lutfi", Vector3(1.2, 2.0, 1.2), LUTFI_POS + Vector3(0, 1.0, 0))


# ---------------------------------------------------------------- C · topçu

const BARUT_FICI := Vector3(-5.1, 0.45, -0.5)      # büyük topa göre: üç barut fıçısının ortası

func _build_artillery() -> void:
	var c := Vector3(3.0, 0, -21.0)
	# G26b: tabela döküm kalıbının yerinden doğuya (kalıp 5 m'lik iskeleyle geldi)
	_sign(Vector3(1.6, 0, -13.2) if GModel.acik() and GModel.var_mi("urban_kalip") else Vector3(-2.0, 0, -15.5), "TOPÇU", 20.0)
	# Büyük top (Şahi): iki parçalı tunç namlu (arkada dar barut odası, önde geniş namlu; birleşim yerinde vida
	# pabuçları), süs halkaları, geniş ağız; kama takozlu, demir kuşaklı ağır ahşap kızak. Namlu ekseni yerel +z.
	cannon = Node3D.new()
	cannon.position = c
	cannon.rotation.y = deg_to_rad(-20)
	add_child(cannon)
	# G26b (DÜZELTME 13, KARARLARIM 4): namlu `esya_bombard_namlu` (ağzı +z) bugünkü boyunda (7,2 m, z −3,9…+3,3) ve ekseninde
	# (y ≈ 1,3); kızak `esya_bombard_kizak` ×5 (5 × 2,9 m, arka takozu 1,5 m; yatağı 0,39 m'de, kanalı namluyu taşır).
	# ×6'da kızak 3,5 m ene, takoz 1,84 m'ye çıkıyor, 10b'de fitil başındaki Urban'ı oyuncudan saklıyordu (VISAUDIT
	# meshhidden D10B_U_FUSE_URBAN_ULIGHTER, tam koşu 1). Oyun ölçüsü (top). Düğüm adları
	# ("Crack") ve fire_cannon ağzı (+z 3,4, y 1,3) aynı; çatlak ve falya namlunun yüzeyinde.
	var gm_top := GModel.acik() and GModel.var_mi("esya_bombard_namlu") and GModel.var_mi("esya_bombard_kizak")
	if gm_top:
		var hk := {"uyum": "olcek", "olcek": KIZAK_OLCEK, "on": "+x", "kat": "ahsap"}
		GModel.koy(cannon, "esya_bombard_kizak", Vector3(0, 0, -0.3), 0.0, hk)
		var nl := 7.2 / GModel.kutu("esya_bombard_namlu").size.z
		var hn := {"uyum": "olcek", "olcek": nl, "kat": "metal", "gomme": 0.0}
		var nr := GModel.kutu("esya_bombard_namlu").size.y * nl * 0.5
		var yatak := 0.078 * KIZAK_OLCEK
		preload("res://scripts/level/namlu_ici.gd").koy(GModel.koy(cannon, "esya_bombard_namlu", Vector3(0, yatak - 0.02, -0.32), 0.0, hn))
		var eks := yatak - 0.02 + nr
		# çatlak: namlunun sağ üst yüzünde (yüzey ışınla), falya ve fitil arka üstte
		var hn2 := hn.duplicate()
		hn2["ofs"] = Vector3(0, yatak - 0.02, -0.32)
		var cy := GModel.yuzey_y("esya_bombard_namlu", hn2, 0.42, -0.6, 5.0)
		if cy == -INF:
			cy = eks + nr * 0.88
		var crack := Props.box(cannon, Vector3(0.05, 0.5, 0.9), Vector3(0.44, cy - 0.06, -0.6), Color("2a1a10"), Vector3(0, 0, 25))
		crack.name = "Crack"
		var fy := GModel.yuzey_y("esya_bombard_namlu", hn2, 0.0, -2.9, 5.0)
		if fy == -INF:
			fy = eks + nr
		Props.cyl(cannon, 0.05, 0.08, Vector3(0, fy, -2.9), Color("2a2a2e"), Vector3.ZERO, 6)
		# Falyadan çıkıp kıvrılan bükümlü fitil ipi (düz, açık renk dört köşe çubuktu)
		var fit := MeshInstance3D.new()
		fit.name = "Fitil"
		fit.position = Vector3(0.1, fy + 0.2, -3.0)
		fit.mesh = Stage.rope_mesh([Vector3(-0.1, -0.2, 0.1), Vector3(-0.085, -0.1, 0.085), Vector3(-0.03, 0.0, 0.04), Vector3(0.0, 0.08, -0.01),
			Vector3(0.05, 0.13, -0.06), Vector3(0.12, 0.12, -0.09), Vector3(0.17, 0.06, -0.1)], 0.014, Color("6e5836"))
		cannon.add_child(fit)
	else:
		_top_eski()
	# Bölüm 6'da bantlandıysa top bütün ordugâh bölümlerinde bantlı durur (patlayan topun yenisi bantsızdır)
	if GameState.flags.get("cannon_taped", false) and not GameState.flags.get("big_bang", false):
		preload("res://scripts/level/top_bandi.gd").sar(cannon, cannon.get_node("Crack"))
	# Kızak ve namlu katıdır (eskiden içinden yürünüyordu): görünmez kutular topla birlikte döner
	for spec: Array in [[Vector3(2.6, 0.8, 7.6), Vector3(0, 0.4, 0)], [Vector3(1.9, 1.3, 7.0), Vector3(0, 1.3, -0.3)]]:
		var cb := Props.solid(cannon, spec[0], spec[1], Color.WHITE)
		cb.get_child(0).visible = false
		cb.set_meta("no_climb", true)
	# G26b: taş gülle yığını `gulle_yigini2` (köşeli portakal yığını yerine; oyun ölçüsü: 2,4 m piramit, gülle r ≈ 0,3)
	if GModel.koy(self, "gulle_yigini2", c + Vector3(4.1, 0, 1.3), 15.0, {"uyum": "boy", "boy": 1.3, "kat": "tas"}) == null:
		for i in 5:
			Props.ball(self, 0.45, c + Vector3(3.2 + (i % 3) * 0.9, 0.45 + (i / 3) * 0.8, 1.5 - (i / 3) * 0.4), Color("6a6a70"), Vector3.ONE, 8)
	for i in 3:      # x ≈ -2: meydandan otağa giden düz yol (x -1,5…0,4) açık kalır
		Mutfak.fici(self, c + BARUT_FICI + Vector3(0.06 * (i % 2), -BARUT_FICI.y, (i - 1) * 0.92), i * 70.0)      # çemberli fıçı (sekiz köşe düz sütundu)
	# Gülle yığını ve barut fıçıları da katı
	for spec: Array in [[Vector3(2.7, 1.3, 1.4), c + Vector3(4.1, 0.65, 1.3)], [Vector3(0.8, 0.9, 2.8), c + BARUT_FICI]]:
		var sb := Props.solid(self, spec[0], spec[1], Color.WHITE)
		sb.get_child(0).visible = false
		sb.set_meta("no_climb", true)
	# G26b (DÜZELTME 12): Urban'ın döküm ocağı `urban_firin` (5 × 6 m, bacalı, iki körüklü; ağzı +x) ve döküm çukuru/kalıbı
	# `urban_kalip` (5 × 5 m iskele) gerçek ölçüde; oynanış alanının batısına ve kuzeyine kaydı. Urban, örsü ve aşınma maskesi
	# (FOUNDRY_C) kalıpla birlikte. Model yoksa bugünkü kurucu (eski yer).
	var f := c + Vector3(-5.6, 0, 2.8)
	if GModel.acik() and GModel.var_mi("urban_firin") and GModel.var_mi("urban_kalip"):
		f = _dokum_yeni()
	else:
		_dokum_eski(f)
	urban = Person.new({"coat": Color("6a4a2c"), "pants": Color("3a2a1e"), "hat": "kalpak", "face": "urban", "mustache": true, "beard": true, "hair": Color("8a5a2a"), "apron": Color("4a3020"), "skin": Color("e8b894")})
	# Urban döküm ocağının önünde, kalıbın yanında (URBAN_POS ocağın arkasında kalıyordu: güneyden gelen oyuncu onu
	# kubbenin ardında görmüyordu). URBAN_POS ize ve sahne noktalarına dayanak olarak kalır.
	urban.position = f + Vector3(1.5, 0, 3.0)
	if f == FOUNDRY_C:
		urban.position = FOUNDRY_C + Vector3(3.3, 0, 1.4)      # kalıbın doğu kenarında, demir kuşağı döver
	urban.scale = Vector3(1.2, 1.1, 1.2)
	add_child(urban)
	urban.set_activity("hammer")
	urban.give_tool("hammer", {"scale": 1.35})        # demirci çekici (~45 cm sap)
	# Önünde örs: kalıbın demir kuşağını döver. Büyük çekicin başı Urban'ın 0,43 m sağına, 1,1 m önüne, 1,29 m'ye iner
	load("res://scripts/level/ors.gd").kur(self, urban.position + URBAN_ORS, {"yuz": URBAN_ORS_YUZ, "yon": -78.0, "olcek": 1.2})
	urban.set_meta("spk", "SPK_URBAN")
	# Macar elçisi ve Topçubaşı Saruca (yan sahne)
	envoy = Person.new({"coat": Color("2f5a3a"), "pants": Color("3a2a1e"), "hat": "kalpak", "mustache": true, "hair": Color("8a5a2a")})
	envoy.position = c + Vector3(4.2, 0, 4.8)
	envoy.rotation.y = PI * 0.8
	envoy.set_meta("spk", "SPK_HUNGARIAN")
	add_child(envoy)
	saruca = Person.new({"coat": Color("8a2b22"), "pants": Color("3a2a1e"), "robe": Color("8a2b22"), "hat": "vizier", "beard": true, "mustache": true, "skin": Color("d09a70")})
	saruca.position = c + Vector3(3.0, 0, 4.2)
	saruca.rotation.y = -PI * 0.7
	saruca.set_meta("spk", "SPK_SARUCA")
	add_child(saruca)
	Props.interactable(self, "ev:envoy", Vector3(2.4, 2.0, 1.8), c + Vector3(3.6, 1.0, 4.5))
	Props.interactable(self, "urban", Vector3(1.3, 2.2, 1.3), urban.position + Vector3(0, 1.1, 0))
	Props.interactable(self, "cannon", Vector3(2.4, 2.5, 3.0), c + Vector3(0, 1.3, 0))

const KIZAK_OLCEK := 5.0       # G26b: top kızağı ölçeği (bkz. _artillery)


const PAZAR := Rect2(-11.0, 14.2, 22.0, 4.4)      # tezgâhların önü (x, z): katı kaya düşmez (oyuncu kayayla direğin arasına sıkışıyordu)
const URBAN_ORS := Vector3(0.43, 0, 1.1)      # örsün Urban'a göre yeri: çekicin indiği nokta
const URBAN_ORS_YUZ := 1.27      # Urban 1,1 boy ölçeğinde, çekicinin başı bu yüksekliğe iner
## G26b: döküm yerinin merkezi (kalıbın ortası) ve ocağın merkezi (ağzı +x, kalıba bakar)
const FOUNDRY_C := Vector3(-4.2, 0.0, -17.0)
const FURNACE_C := Vector3(-10.0, 0.0, -22.0)


func _dokum_yeni() -> Vector3:
	var fo := GModel.koy(self, "urban_firin", FURNACE_C, -90.0, GModel.gercek_hedef("urban_firin", {"on": "+x", "kat": "tas"}))
	if fo != null:
		var ob := Props.solid(self, Vector3(3.4, 3.0, 6.6), FURNACE_C + Vector3(0, 1.5, 0), Color.WHITE)
		ob.get_child(0).visible = false
		ob.set_meta("no_climb", true)
	var fl := OmniLight3D.new()
	fl.position = FURNACE_C + Vector3(3.4, 0.9, 0)
	fl.light_color = Color("ff9a40")
	fl.light_energy = 1.6
	fl.omni_range = 6.0
	add_child(fl)
	var ka := GModel.koy(self, "urban_kalip", FOUNDRY_C, 0.0, GModel.gercek_hedef("urban_kalip", {"on": "-z", "kat": "ahsap"}))
	if ka != null:
		var kb := Props.solid(self, Vector3(4.4, 3.0, 4.6), FOUNDRY_C + Vector3(0, 1.5, 0), Color.WHITE)
		kb.get_child(0).visible = false
		kb.set_meta("no_climb", true)
	return FOUNDRY_C


func _dokum_eski(f: Vector3) -> void:
	# Döküm ocağı: tuğla kubbeli ocak (ağzında kor), körük, çukurda dikilmiş kil kalıp ve kızıl tunç akan oluk
	var ocb := Props.solid(self, Vector3(2.4, 1.6, 2.4), f + Vector3(0, 0.8, 0), Color.WHITE)
	Props.set_pattern(ocb, Color("b8573a"), "brick")
	Props.ball(self, 1.3, f + Vector3(0, 1.6, 0), Color("a84a30"), Vector3(1, 0.7, 1), 12)
	Props.cyl(self, 0.3, 1.2, f + Vector3(0, 2.9, 0), Color("8a3a26"), Vector3.ZERO, 8)
	var mouth := Props.box(self, Vector3(0.7, 0.6, 0.06), f + Vector3(0, 0.6, 1.22), Color("ff8a2a"))
	mouth.material_override = Props.mat(Color("ff7a1a"), 3.0, false, "", false)
	var fl := OmniLight3D.new()
	fl.position = f + Vector3(0, 0.8, 1.8)
	fl.light_color = Color("ff9a40")
	fl.light_energy = 1.4
	fl.omni_range = 5.0
	add_child(fl)
	var kor := Props.box(self, Vector3(0.9, 0.35, 0.6), f + Vector3(1.6, 0.4, 0.6), Color("5a3a22"), Vector3(0, 0, 12))
	Props.make_solid(kor)
	Props.cyl(self, 0.06, 0.8, f + Vector3(1.15, 0.45, 0.6), Color("3a3a3e"), Vector3(0, 0, 90), 6)
	var ch := Props.box(self, Vector3(0.3, 0.12, 1.8), f + Vector3(0, 0.3, 2.2), Color("ff6a1a"), Vector3(-8, 0, 0))
	ch.material_override = Props.mat(Color("ff6a1a"), 2.2, false, "", false)
	Props.cyl(self, 1.1, 0.25, f + Vector3(0, 0.05, 3.6), Color("4a3a2a"), Vector3.ZERO, 12)
	Props.make_solid(Props.cyl(self, 0.75, 2.6, f + Vector3(0, 1.3, 3.6), Color("9a6a44"), Vector3.ZERO, 12, 0.55))      # döküm kalıbı
	for yy: float in [0.6, 1.3, 2.0]:
		Props.cyl(self, 0.78 - yy * 0.08, 0.08, f + Vector3(0, yy, 3.6), Color("3a3a3e"), Vector3.ZERO, 12)


## Bugünkü (prosedürel) büyük top: model yoksa
func _top_eski() -> void:
	var bronze := Color("8c5e26")
	var wood := Color("6a4a2c")
	Props.box(cannon, Vector3(2.4, 0.45, 7.4), Vector3(0, 0.22, 0), wood)
	for sx: float in [-1.0, 1.0]:
		Props.box(cannon, Vector3(0.35, 0.7, 7.6), Vector3(sx * 1.1, 0.35, 0), wood.darkened(0.15))
		for z: float in [-2.8, -0.6, 1.6]:
			Props.box(cannon, Vector3(0.38, 0.74, 0.12), Vector3(sx * 1.1, 0.36, z), Color("3a3a3e"))
	for z: float in [-2.2, 0.6, 2.6]:
		Props.prism(cannon, Vector3(1.9, 0.45, 0.6), Vector3(0, 0.62, z), wood.darkened(0.25))
	Props.cyl(cannon, 0.66, 2.3, Vector3(0, 1.25, -2.35), bronze.darkened(0.08), Vector3(90, 0, 0), 14)
	Props.cyl(cannon, 0.7, 0.3, Vector3(0, 1.25, -3.45), bronze.darkened(0.2), Vector3(90, 0, 0), 14)
	Props.ball(cannon, 0.35, Vector3(0, 1.25, -3.65), bronze.darkened(0.2), Vector3(1, 1, 0.6), 10)
	Props.cyl(cannon, 0.92, 4.4, Vector3(0, 1.3, 1.0), bronze, Vector3(90, 0, 0), 16, 0.86)
	Props.cyl(cannon, 1.0, 0.35, Vector3(0, 1.28, -1.2), bronze.darkened(0.12), Vector3(90, 0, 0), 16)
	for k in 8:
		var a := TAU * k / 8.0
		Props.box(cannon, Vector3(0.22, 0.22, 0.4), Vector3(sin(a) * 1.05, 1.28 + cos(a) * 1.05, -1.2), bronze.darkened(0.2), Vector3(0, 0, -rad_to_deg(a)))
	for z: float in [-0.2, 1.0, 2.2]:
		Props.cyl(cannon, 0.97, 0.14, Vector3(0, 1.3, z), bronze.lightened(0.12), Vector3(90, 0, 0), 16)
	Props.cyl(cannon, 0.95, 0.5, Vector3(0, 1.3, 0.4), Color("8a5a1e"), Vector3(90, 0, 0), 16)
	Props.cyl(cannon, 1.0, 0.3, Vector3(0, 1.3, 3.1), bronze.lightened(0.05), Vector3(90, 0, 0), 16, 1.08)
	Props.cyl(cannon, 0.62, 0.05, Vector3(0, 1.3, 3.27), Color("141210"), Vector3(90, 0, 0), 16)
	var crack := Props.box(cannon, Vector3(0.06, 0.5, 0.9), Vector3(0.88, 1.62, -0.6), Color("2a1a10"), Vector3(0, 0, 25))
	crack.name = "Crack"
	Props.cyl(cannon, 0.05, 0.12, Vector3(0, 1.93, -2.9), Color("2a2a2e"), Vector3.ZERO, 6)
	Props.cyl(cannon, 0.015, 0.5, Vector3(0.1, 2.1, -3.0), Color("e8d8b0"), Vector3(0, 0, 30), 4)


## Büyük top ateşlenir: ağız ateşi ve duman, toz, geri tepme, gülle uzağa uçar. Çatlak mavi yanar (zaman penceresi).
func fire_cannon(fast := false) -> void:
	var dir := (cannon.global_transform.basis * Vector3(0, 0, 1)).normalized()
	var muzzle := cannon.global_position + Vector3(0, 1.3, 0) + dir * 3.4
	Audio.sfx_at("top", muzzle, 6.0)
	Vfx.explosion(self, muzzle, 0.6)
	Vfx.dust(self, cannon.global_position + dir * 4.0, 1.4)
	Vfx.dust(self, cannon.global_position - dir * 1.0, 0.9)
	var home := cannon.position
	var recoil := create_tween()
	recoil.tween_property(cannon, "position", home - dir * 1.1, 0.02 if fast else 0.08).set_ease(Tween.EASE_OUT)
	recoil.tween_property(cannon, "position", home, 0.05 if fast else 1.1).set_trans(Tween.TRANS_SINE)
	var ball := Props.ball(self, 0.45, muzzle, Color("6a6a70"), Vector3.ONE, 10)
	var to := muzzle + dir * 160.0 + Vector3(0, -6.0, 0)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		var p := muzzle.lerp(to, k)
		p.y += sin(k * PI) * 38.0
		ball.global_position = p, 0.0, 1.0, 0.05 if fast else 2.4)
	tw.tween_callback(ball.queue_free)


## Zaman penceresi çatlakta açılır: bütün pencerelerdeki ışık girdabı (düz camgöbeği simit halkalardı), yüzü `bakan`a dönük.
func open_window_at_crack(bakan := Vector3.INF) -> Node3D:
	var crack := cannon.get_node_or_null("Crack") as Node3D
	var at := crack.global_position if crack else cannon.global_position + Vector3(0, 1.8, 0)
	if crack and crack is MeshInstance3D:
		(crack as MeshInstance3D).material_override = Props.mat(Color("5ad0ff"), 4.0, false, "", false)
	var w := preload("res://scripts/level/pencere_isik.gd").new()
	w.boy = 2.5
	add_child(w)
	w.global_position = at + Vector3(0, 1.3, 0)
	if bakan != Vector3.INF:
		w.rotation.y = atan2(bakan.x - at.x, bakan.z - at.z) - global_rotation.y
	w.ac(0.05 if Stage.fast() else 0.8)
	Vfx.stars(self, w.global_position)
	return w


## Meydanın doğusunda yemek molası: ocak başında bağdaş kurmuş üç asker (biri konuşur, ötekiler dinler).
func _build_mess() -> void:
	var m := Vector3(9.0, 0, 6.0)
	var d := Dressing.new(66)
	d.at(m, 0.0)
	d.hearth(Vector3.ZERO)
	for k in 3:
		if Mutfak.acik() and Mutfak.esya(self, "esya/el/esya_corba_kasesi", m + Vector3(cos(k * TAU / 3.0 + 0.95), 0, sin(k * TAU / 3.0 + 0.95)) * 0.98, Vector3(0.19, 0.08, 0.19), k * 60.0) != null:
			continue
		d.cyl(0.12, 0.05, Vector3(cos(k * 2.1) * 0.8, 0.03, sin(k * 2.1) * 0.8), Color("d8d0c0"), Vector3.ZERO, 8)
	# Oylama 1 ("çıplak toprakta tek başına bir ocak"): bölüğün ocak başı; odunu, çatılmış mızrağı, kalkanı, yatağı, testisi
	if Mutfak.acik():
		Mutfak.ates_basi(self, m, 2.59 - PI, 1, 0)      # oturma kütükleri, kilimler, istiflenmiş odun
		d.at(m + Vector3(-0.5, 0, -3.1), 0.12)
		d.spear_rack(Vector3.ZERO)
		d.at(m + Vector3(1.75, 0, -2.75), -0.2)
		d.shields(Vector3.ZERO)
		d.at(m + Vector3(2.75, 0, -0.7), 0.0)
		d.sack(Vector3(0.1, 0, -0.35))
		d.sack(Vector3(-0.22, 0, -0.75))
		for q: Array in [[Vector3(-3.0, 0, 1.6), 70.0], [Vector3(-2.2, 0, 2.5), 118.0]]:
			GModel.koy(self, "ordugah_kilim_yatak", m + q[0] + Vector3(0, 0.015, 0), q[1], {"ayak": Vector2(0.9, 1.8), "kat": "kumas"})
		Mutfak.esya(self, "esya/el/esya_testi", m + Vector3(1.72, 0, 0.75), Vector3(0.2, 0.34, 0.2), 40.0)
		var ek := Mutfak.Boya.new()
		Mutfak.esya(self, "esya_sepet", m + Vector3(1.95, 0, 0.25), Vector3(0.42, 0.2, 0.42), 15.0)
		for i in 3:
			Mutfak.somun(ek, m + Vector3(1.95 + (i - 1) * 0.1, 0.11 + 0.05 * (i % 2), 0.25 + 0.07 * (i % 2)), i * 1.3, 0.75)
		ek.kur(self, "OcakEkmegi")
		d.at(m, 0.0)
	d.build(self)
	var coats := [Color("b3262d"), Color("2f5fa8"), Color("3a6b3a")]
	for k in 3:
		var a := k * TAU / 3.0 + 0.5
		var s := Person.new({"coat": coats[k], "pants": Color("3a2a1e"), "hat": "turban", "mustache": true, "beard": k == 1})
		# Üç ayrı kişi (oylama 1: aynı yüz, aynı kaftan üç kopyaydı): azap, işçi, yeniçeri
		s.set_meta("gderi_tip", ["osm_azap", "osm_isci", "osm_yeniceri"][k])
		if k == 2:
			s.set_meta("gderi_model", "asker_yeniceri_mavi")
		s.position = m + Vector3(cos(a), 0, sin(a)) * 1.25
		s.rotation.y = atan2(-cos(a), -sin(a))
		add_child(s)
		s.set_activity("sit_ground")
		if k == 0:      # anlatan, kazana değil yanındakine döner (eli kazanın içinden geçiyordu)
			s.rotation.y += 0.7
			s.talking = true
		elif k == 1:
			s.rotation.y -= 0.35


## Atış yerinin eşyası: iki kazığa gerili atış ipi, ağaç sehpada asılı yaylar, sepette oklar ve sadak (yerde beyaz bir çıta,
## kahverengi bir kutu ve üstünde üç halka vardı)
func _ok_takimi(a: Vector3) -> void:
	Mutfak.direkler(self, [[a + Vector3(-2.5, -0.1, 2.2), a + Vector3(-2.52, 0.2, 2.2), 0.03, true], [a + Vector3(2.5, -0.1, 2.2), a + Vector3(2.52, 0.2, 2.2), 0.03, true]], Color("7a5a3a"), 31)
	Stage.rope(self, a + Vector3(-2.5, 0.12, 2.2), a + Vector3(2.5, 0.12, 2.2), 0.06, 0.012, Color("cdbb90"))
	var s := a + Vector3(2.8, 0, 2.6)
	var l: Array = []
	for sx: float in [-0.66, 0.66]:
		for sz: float in [-0.24, 0.24]:
			l.append([s + Vector3(sx, -0.03, sz), s + Vector3(sx, 1.42, -sz * 0.12), 0.032])
	l.append([s + Vector3(-0.82, 1.36, 0), s + Vector3(0.82, 1.38, 0), 0.034])
	l.append([s + Vector3(-0.7, 0.42, 0.17), s + Vector3(0.7, 0.42, 0.17), 0.024])
	Mutfak.direkler(self, l, Color("6e5238"), 32)
	var yay: Array = []
	for i in 4:      # yaylar kirişinden çıtaya asılı
		var o2 := s + Vector3(-0.48 + i * 0.32, 0.86, 0.1)
		var b := Basis(Vector3.UP, 0.25 - 0.16 * i)
		yay.append(Transform3D(b * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(0.11, 0.29, 1.12)), o2))
		Stage.rope(self, o2 + b * Vector3(0, 0.55, -0.13), o2 + b * Vector3(0, -0.55, -0.13), 0.0, 0.0035, Color("d8ceb0"))
	Mutfak.coklu(self, "silah/silah_yay", yay, {"duz": true})
	var o := a + Vector3(-2.6, 0, 2.6)
	Mutfak.esya(self, "esya_sepet", o, Vector3(0.4, 0.42, 0.4), 30.0)
	var ok: Array = []
	for i in 11:
		var u := i * 2.4
		var r := 0.03 * sqrt(float(i))
		ok.append(Mutfak.direk(o + Vector3(cos(u) * r, 0.05, sin(u) * r), o + Vector3(cos(u) * r * 2.4, 0.84 + 0.02 * (i % 3), sin(u) * r * 2.4), 0.022, u))
	Mutfak.coklu(self, "esya_ok", ok)
	Mutfak.esya(self, "silah/silah_sadak", o + Vector3(0.36, 0.0, 0.16), Vector3(0.2, 0.6, 0.16), 20.0, {"ana": "y", "egim": Vector3(-12, 0, 0)})


## Topçu alanının doğusunda okçuluk talim alanı (mini oyun): iki saman hedef, atış çizgisi, yay sehpası.
## Urban'ın yanında hatıra gülle tezgâhı (pazarlık mini oyunu).
func _build_archery() -> void:
	var a := Vector3(16.5, 0, -18.0)
	_sign(a + Vector3(-3.2, 0, 4.2), "TALİM", -20.0)
	for k in 2:
		var t := a + Vector3(-1.8 + k * 3.6, 0, -5.0)
		# G26: saman ok hedefi modeli (yüzü +z, atış çizgisine); çarpışma bugünkü dikmeler ve halka (görünmez)
		# G26b: nişan hedefi `esya_nisan_hedefi` (sehpalı saman hedef, 1,3 m; yüzü +z, atış çizgisine). Oyun ölçüsü: oynanışa bağlı
		# hedef (ok isabet halkası r 1,02, 1,6 m'de) → hedef yüzü halkayı örtsün diye ×1,6 (2,1 m sehpa)
		var gm := GModel.koy(self, "esya_nisan_hedefi", t + Vector3(0, 0, 0.1), 180.0, GModel.gercek_hedef("esya_nisan_hedefi", {"on": "+x", "kat": "bitki", "carpan": 1.6}))
		for sx in [-0.45, 0.45]:
			var dk := Props.cyl(self, 0.06, 2.2, t + Vector3(sx, 1.0, 0.15), Color("5a3a22"), Vector3(-12, 0, sx * 20.0), 5)
			Props.make_solid(dk)
			dk.visible = gm == null
		var rings := [Color("d8b860"), Color("f4f0e4"), Color("2a2a2a"), Color("2f5fa8"), Color("c8262f"), Color("ffd24a")]
		for r in rings.size():
			if gm != null and r > 0:
				break
			var ring := Props.cyl(self, 0.95 - r * 0.16 if r > 0 else 1.02, 0.12 + r * 0.01, t + Vector3(0, 1.6, 0.02 * r), rings[r], Vector3(90, 0, 0), 20)
			if r == 0:
				Props.make_solid(ring)      # hedefin içinden yürünmesin
				ring.visible = gm == null
		if gm != null:
			continue
		Props.ball(self, 0.1, t + Vector3(0, 2.72, 0), Color("c8262f"), Vector3.ONE, 8)
		for i in 3:
			var off := Vector3(-0.3 + i * 0.25, 1.3 + (i % 2) * 0.35, 0.1)
			Props.cyl(self, 0.012, 0.6, t + off + Vector3(0, 0, 0.3), Color("6a4a2a"), Vector3(80, 0, 0), 4)
	for k in 3:
		var hb := Props.solid(self, Vector3(1.2, 0.6, 0.7), a + Vector3(-4.4 + k * 0.3, 0.3, -6.5 + k * 1.2), Color("d8b860"))
		# G26: saman yığını (1453'te balya yok); çarpışma aynı kutu
		if GModel.koy(self, "saman_yigini2", a + Vector3(-4.4 + k * 0.3, 0, -6.5 + k * 1.2), k * 60.0, GModel.gercek_hedef("saman_yigini2", {"kat": "bitki", "carpan": 1.1, "ton": Scenery.SAMAN_TON})) != null:
			hb.get_child(0).visible = false
			hb.scale = Vector3(1.0, 0.85, 1.0)
	# Atış çizgisi, yay sehpası, ok sepeti
	var okm := Mutfak.acik() and EsyaModel.var_mi("silah/silah_yay")
	if okm:
		_ok_takimi(a)
	else:
		Props.box(self, Vector3(5.0, 0.03, 0.12), a + Vector3(0, 0.02, 2.2), Color("f2e6c9"))
	var sehpa := Props.solid(self, Vector3(1.4, 1.0, 0.25), a + Vector3(2.8, 0.5, 2.6), Color("6b4428"))
	sehpa.get_child(0).visible = not okm
	for i in (0 if okm else 3):
		Props.ring(self, 0.35, 0.4, a + Vector3(2.4 + i * 0.4, 1.3, 2.6), Color("8a5a2a"), Vector3(0, 0, 90))
	var okk := Props.cyl(self, 0.16, 0.6, a + Vector3(-2.6, 0.3, 2.6), Color("6a3a22"), Vector3.ZERO, 8)
	Props.make_solid(okk)
	okk.visible = not okm
	for i in (0 if okm else 5):
		Props.cyl(self, 0.01, 0.5, a + Vector3(-2.66 + i * 0.03, 0.8, 2.6), Color("c8a868"), Vector3(0, 0, -8 + i * 4), 4)
	var archer := Person.new({"coat": Color("8a2b22"), "pants": Color("3a2a1e"), "hat": "turban", "mustache": true})
	archer.set_meta("gderi_tip", "osm_azap")      # G25b: kadro modeli tipi
	archer.position = a + Vector3(-1.2, 0, 2.6)
	archer.rotation.y = PI
	add_child(archer)
	if okm:      # azap talim yapıyor: yayı gerer, nişangâha atar (eli boş, dimdik bekliyordu)
		archer.position.x = a.x - 1.8
		archer.equip("bow")
		var al := preload("res://scripts/npc/archer_loop.gd").new()
		al.hedef = a + Vector3(-1.8, 1.6, -4.85)
		archer.add_child(al)
	Props.interactable(self, "mg:archery", Vector3(1.8, 2.0, 1.4), a + Vector3(2.6, 1.0, 2.6))
	# Hatıra gülle tezgâhı (Urban)
	var u := Vector3(-6.8, 0, -17.2)
	if GModel.acik() and GModel.var_mi("urban_kalip"):
		u = Vector3(-9.0, 0, -14.4)      # G26b: kalıbın iskelesi eski yere taştı
	var ht := Props.solid(self, Vector3(1.6, 0.8, 0.8), u + Vector3(0, 0.4, 0), Color("5a3a24"))
	var htm := Mutfak.acik() and EsyaModel.var_mi("esya_gulle") and GModel.koy(self, "ordugah_tezgah", u, 90.0, GModel.gercek_hedef("ordugah_tezgah", {"kat": "ahsap", "carpan": 1.0})) != null
	if htm:      # ASCI 44: kutu tezgâh ve gri boncuk yerine sehpalı tezgâh, demir ve taş gülleler
		ht.get_child(0).visible = false
		for i in 7:
			var r := 0.15 + 0.035 * ((i * 2) % 3)
			Mutfak.esya(self, "esya_gulle", u + Vector3(-0.6 + (i % 4) * 0.27 + 0.13 * float(i / 4), 0.735, 0.12 - 0.26 * float(i / 4)), Vector3.ONE * r, i * 70.0)
		Mutfak.tabela(self, u + Vector3(0.0, 0, -0.62), "HATIRA GÜLLE", 0.0)
	for i in (0 if htm else 5):
		Props.ball(self, 0.1 + (i % 2) * 0.04, u + Vector3(-0.55 + i * 0.27, 0.92, 0.05 * (i % 2)), Color("6a6a70"), Vector3.ONE, 8)
	if not htm:
		Props.cyl(self, 0.03, 1.6, u + Vector3(0.7, 0.8, -0.3), Color("4a3020"), Vector3.ZERO, 5)
		Props.box(self, Vector3(1.3, 0.35, 0.05), u + Vector3(0.1, 1.6, -0.3), Color("c8a868"))
		preload("res://scripts/level/el_yazi.gd").tabela(self, "HATIRA GÜLLE", u + Vector3(0.1, 1.6, -0.27), 30, Color("2a1a10"), Vector3.ZERO, 1.2)
	Props.interactable(self, "mg:haggle_urban", Vector3(1.8, 1.4, 1.2), u + Vector3(0, 0.8, 0.2))


# ---------------------------------------------------------------- Y · pazar

func _build_market() -> void:
	if Mutfak.acik() and EsyaModel.var_mi("esya_sepet"):      # orta tezgâhın gölgeliğinin üstünde (boş çayırda tek başına duruyordu)
		Mutfak.tabela(self, Vector3(0, 1.0, 16.28), "PAZAR", 180.0, -1.0)
	else:
		_sign(Vector3(-2.5, 0, 7.2), "PAZAR", 0.0)
	# Tente bezi: bitki boyalı keten (kök boya, çivit, cehri, zeytin) ve boyasız ham bez
	var awning := [Color("8a4a3a"), Color("56627a"), Color("a0804e"), Color("64704e"), Color("b8ab8e")]
	var yeni := Mutfak.acik() and EsyaModel.var_mi("esya_sepet")
	if yeni:
		Mutfak.pazar(self, awning)
	var dm := Dressing.new(748)      # direkler ve tenteler tek birleşik ağ (eskiden 25 ayrı çizim)
	dm.at(Vector3.ZERO, 0.0)
	for i in 5:
		var p := Vector3(-8.0 + i * 4.0, 0, 17.0)
		var tz := Props.solid(self, Vector3(2.4, 0.9, 1.2), p + Vector3(0, 0.45, 0), Color("7a5a38"))
		# G26b (G26 denetimi "kutu tezgâh"): ahşap sehpalı tezgâh `ordugah_tezgah` ×1,2 (2,4 × 1,05 m, üstü 0,9 m; mallar
		# üstünde, eskisi gibi); kutu yalnız çarpışma
		if GModel.koy(self, "ordugah_tezgah", p, 90.0, GModel.gercek_hedef("ordugah_tezgah", {"kat": "ahsap", "carpan": 1.2})) != null:
			tz.get_child(0).visible = false
			tz.scale = Vector3(1.0, 1.0, 0.9)
		if yeni:
			continue
		for k in 4:
			dm.cyl(0.04, 2.2, p + Vector3(-1.1 + (k % 2) * 2.2, 1.1, -0.55 + (k / 2) * 1.1), Color("4a3020"), Vector3.ZERO, 4)
		dm.box(Vector3(2.8, 0.05, 1.8), p + Vector3(0, 2.2, 0.2), awning[i], Vector3(-10, 0, 0))
		if Kit.has_food():
			# Her tezgâhın kendi malı (Quaternius Ultimate Food, CC0): meyve, sebze, ekmek, balık, kap kacak
			var goods: Array = [["Apple", "Apple_Green"], ["Turnip", "Lettuce_Whole"], ["Bread", "Bread_Slice"],
				["Fish", "Fish"], ["Jar_Large", "CookingPot", "FryingPan"]][i]
			if i < 2:
				var prng := RandomNumberGenerator.new()
				prng.seed = 60 + i
				Kit.produce(self, p + Vector3(0, 0.9, -0.15), 2.1, 0.8, prng, goods)
				continue
			for k in 10:
				var g: String = goods[k % goods.size()]
				var big := g in ["Jar_Large", "CookingPot", "FryingPan", "Fish", "Bread"]
				if big and k >= 5:
					continue
				var q := p + Vector3(-0.95 + (k % 5) * 0.47, 0.9, -0.35 + (k / 5) * 0.3)
				Kit.food(self, g, q, k * 1.7)
		else:
			for k in 5:
				Props.ball(self, 0.13, p + Vector3(-0.9 + k * 0.45, 1.0, -0.2), [Color("e0a020"), Color("b3262d"), Color("6a8a3a"), Color("e8e0cc"), Color("c98a3a")][(k + i) % 5], Vector3.ONE, 6)
	if not yeni:
		dm.build(self)
	# Kaçak keçi
	goat = Goat.new()
	goat.position = Vector3(0, 0, 11.0)
	goat.bounds = Rect2(-7.0, 8.5, 14.0, 6.5)
	add_child(goat)
	Props.interactable(goat, "goat", Vector3(0.9, 1.0, 1.1), Vector3(0, 0.5, 0))
	# Kayıp mühür yüzüğü: tozun içinde parıldar
	ring_node = Node3D.new()
	ring_node.position = RING_POS
	add_child(ring_node)
	var r := Props.ring(ring_node, 0.03, 0.05, Vector3(0, 0.02, 0), Color("ffd24a"), Vector3.ZERO, 3.0)
	r.material_override = Props.mat(Color("ffd24a"), 3.0, false, "", false)
	Props.ball(ring_node, 0.025, Vector3(0.04, 0.035, 0), Color("c8262f"), Vector3.ONE, 5, 2.0)
	Props.interactable(ring_node, "ring", Vector3(0.6, 0.4, 0.6), Vector3(0, 0.2, 0))
	# Mektup yazdıracak asker (okuma yazma bilmiyor)
	letter_soldier = Soldier.new(Color("3a6b3a"), "stand", "bork")
	letter_soldier.set_meta("spk", "SPK_SOLDIER")      # portre ve kadraj onu bulsun (stüdyo portresi çıkıyordu)
	letter_soldier.position = SOLDIER_POS
	letter_soldier.rotation.y = PI * 0.8
	add_child(letter_soldier)
	var otur := Props.solid(self, Vector3(0.5, 0.45, 0.5), SOLDIER_POS + Vector3(0.8, 0.22, 0.2), Color("8a6440"))
	if Mutfak.acik() and GModel.koy(self, "edirne_kutuk_tabure", SOLDIER_POS + Vector3(0.8, 0, 0.2), 25.0, {"ayak": Vector2(0.52, 0.52), "boy": 0.45, "kat": "ahsap"}) != null:
		otur.get_child(0).visible = false      # kutu yalnız çarpışma: kütük tabure
	Props.interactable(self, "letter", Vector3(1.0, 1.9, 1.0), SOLDIER_POS + Vector3(0, 0.95, 0))
	# Çandarlı'nın adamı: pazarın arkasında, kukuletalı
	candarli = Person.new({"coat": Color("2a2a30"), "pants": Color("1f1f24"), "hat": "hood", "robe": Color("2a2a30"), "mustache": true, "hair": Color("1a1a1a")})
	candarli.set_meta("spk", "SPK_CANDARLI")
	candarli.position = CANDARLI_POS
	candarli.rotation.y = PI
	add_child(candarli)
	Props.interactable(self, "candarli", Vector3(1.2, 2.0, 1.2), CANDARLI_POS + Vector3(0, 1.0, 0))
	if with_merchant:
		# Pazar tüccarı: keçi, yüzük ve mektup işlerini verir; üçü bitince kaftanı kendisi verir
		merchant = Person.new({"coat": Color("7a5a38"), "pants": Color("3a2a1e"), "hat": "turban", "mustache": true,
			"beard": true, "skin": Color("d9a07a")})
		merchant.position = MERCHANT_POS
		merchant.rotation.y = PI
		merchant.set_meta("spk", "SPK_MERCHANT")
		add_child(merchant)
		Props.interactable(self, "merchant", Vector3(1.2, 2.0, 1.2), MERCHANT_POS + Vector3(0, 1.0, 0))


# ---------------------------------------------------------------- otağ

func _build_otag() -> void:
	_sign(Vector3(2.6, 0, ROAD_Z + 2.0), "OTAĞ ↑", 0.0)
	var base := OTAG_POS
	# G26b: yuvarlak otağ `otag3` gerçek ölçüsünde (çap 14 m, kapı +z, kapalı perdeli; KARARLARIM 2); çarpışma aşağıdaki
	# silindir (r 7,05; değişmedi). Tepeye prosedürel yaldızlı alem. Model yoksa bugünkü kurucu.
	var otag_m := GModel.koy(self, "otag3", base, 180.0, GModel.gercek_hedef("otag3", {"on": "+x", "kat": "kumas"}))
	if otag_m != null:
		otag_alem(self, otag_m, GModel.gercek_hedef("otag3", {"on": "+x"}), "otag3")
	if otag_m == null:
		Props.cyl(self, 7.0, 4.0, base + Vector3(0, 2.0, 0), Color("b3262d"), Vector3.ZERO, 16)
	var wall := StaticBody3D.new()
	wall.position = base + Vector3(0, 3.0, 0)
	wall.set_meta("no_climb", true)
	var wcs := CollisionShape3D.new()
	var wcy := CylinderShape3D.new()
	wcy.radius = 7.05
	wcy.height = 6.0
	wcs.shape = wcy
	wall.add_child(wcs)
	add_child(wall)
	if otag_m != null:
		_otag_cevre(base)
	else:
		_otag_eski(base)
	# Kapı saçağı (sayeban): iki direk, altın saçaklı kırmızı gölgelik (G26: modelin kendi kapı saçağı var)
	var door := base + Vector3(0, 0, 7.0)
	for sx in ([] if otag_m != null else [-1.6, 1.6]):
		Props.cyl(self, 0.07, 3.2, door + Vector3(sx, 1.6, 2.6), Color("d8b040"), Vector3.ZERO, 6)
	if otag_m == null:
		Props.box(self, Vector3(3.6, 0.1, 2.8), door + Vector3(0, 3.2, 1.3), Color("c8323a"), Vector3(-8, 0, 0))
		Props.box(self, Vector3(3.6, 0.3, 0.04), door + Vector3(0, 3.0, 2.72), Color("e0b848"))
	for i in 8:
		if i == 0:
			continue          # yolun üstündeki çadır kapıyı kapatıyordu
		var a := TAU * i / 8.0
		Night.tent(self, base + Vector3(sin(a) * 13.0, 0, cos(a) * 13.0), 2.0, Color("e0d4b8"), Color("d8b040"))
	# Yol kenarında sancaklar. G26b (DÜZELTME 9-10): sıra kırmızı `sancak2`, `tug2`, yeşil `sancak2`, boş; her sırada yan yana
	# en çok iki kopya. Bayraklı sancak x ±2,8 hattından ±3,6'ya çekilir (bezin alt ucu 1,6 m: Bölüm 11'de konuşanı
	# göz hizasında örtmesin, VISAUDIT); hatta yalnız tuğ. Direğin çarpışması sancağın yerinde.
	var sira := [["sancak2", Color.WHITE, 3.6], ["tug", Color.WHITE, 2.8], ["sancak2", Color("2f6a3a"), 3.6], ["", Color.WHITE, 2.8]]
	for zi in 4:
		var z: float = [-34.0, -40.0, -46.0, -52.0][zi]
		var sm: Array = sira[zi]
		for side in [-1, 1]:
			var y := 0.0
			var x: float = side * float(sm[2])
			if String(sm[0]) == "tug":      # at kuyruklu tuğ (hazır model kapalı kara şemsiye gibi duruyordu)
				preload("res://scripts/level/tug.gd").koy(self, Vector3(x, y, z), 3.1, 0.7 * side, int(side > 0))
				_post(Vector3(x, y, z), 3.0)
				continue
			if GModel.acik() and GModel.var_mi("sancak2"):
				if String(sm[0]) == "":
					continue
				var hd := GModel.gercek_hedef(String(sm[0]), {"kat": "kumas", "yaw": 90.0 * side})
				if sm[1] != Color.WHITE:
					hd["kirmizi"] = sm[1]
				if GModel.koy(self, String(sm[0]), Vector3(x, y, z), 0.0, hd) != null:
					_post(Vector3(x, y, z), 3.0)
					continue
			var dir := Props.cyl(self, 0.05, 4.0, Vector3(side * 2.8, y + 2.0, z), Color("5a4028"), Vector3.ZERO, 5)
			Props.make_solid(dir)
			var yd := Dressing.new(1238 + int(z) + int(side))
			yd.kumas(Vector3(side * 2.8, y + 3.95, z), 1.1, 1.2, Color("b3262d") if side < 0 else Color("3a6b3a"), [[0.0, 0.0, 1.0, 0.08, Color("d9c48a")], [0.0, 0.92, 1.0, 1.0, Color("d9c48a")]])
			yd.build(self)


## G26b: otağ modelinin tepesine yaldızlı alem (≈ 0,8 m: kısa boyun, büyük küre, küçük tepe küresi; v2 otağıyla aynı biçim,
## hilal yok). Model tepesi `GModel.ust` ile (holder yereli → host). Dönen: alemin tepe noktası (host yereli).
static func otag_alem(host: Node3D, holder: Node3D, hedef: Dictionary, ad: String) -> Vector3:
	var tepe: Vector3 = holder.transform * (GModel.ust(ad, hedef)[1] as Vector3)
	var gold := Color("d8b040")
	Props.cyl(host, 0.05, 0.42, tepe + Vector3(0, 0.17, 0), gold.darkened(0.1), Vector3.ZERO, 6)
	Props.ball(host, 0.19, tepe + Vector3(0, 0.5, 0), gold, Vector3.ONE, 10)
	Props.cyl(host, 0.025, 0.14, tepe + Vector3(0, 0.74, 0), gold.darkened(0.1), Vector3.ZERO, 5)
	Props.ball(host, 0.065, tepe + Vector3(0, 0.83, 0), gold.lightened(0.1), Vector3.ONE, 8)
	return tepe + Vector3(0, 0.9, 0)


## G26: model otağın çevresi: kapının iki yanında tuğlar, sağda mehter davulları (yoldan ve kapıdan uzak, çarpışmalı)
## G26b: tuğ `tug2` gerçek boyda (3 m)
func _otag_cevre(base: Vector3) -> void:
	for sx in [-1.0, 1.0]:
		var tp := base + Vector3(sx * 3.3, 0, 9.4)
		preload("res://scripts/level/tug.gd").koy(self, tp, 3.3, 0.5 * sx, int(sx > 0.0))
		_post(tp, 3.0)
	for k in 2:
		var dp := base + Vector3(8.6 + k * 1.5, 0, 6.2 - k * 1.1)
		if GModel.koy(self, "ordugah_mehter_davulu", dp, 20.0 + k * 35.0, {"ayak": Vector2(1.1, 1.1), "kat": "ahsap"}) != null:
			var b := Props.solid(self, Vector3(1.0, 0.8, 1.0), dp + Vector3(0, 0.4, 0), Color.WHITE)
			b.get_child(0).visible = false
			b.set_meta("no_climb", true)


func _otag_eski(base: Vector3) -> void:
	Props.cyl(self, 7.4, 3.2, base + Vector3(0, 5.6, 0), Color("c8323a"), Vector3.ZERO, 16, 0.3)
	Props.cyl(self, 7.05, 0.5, base + Vector3(0, 3.8, 0), Color("d8b040"), Vector3.ZERO, 16)
	Props.cyl(self, 0.08, 2.4, base + Vector3(0, 8.4, 0), Color("d8b040"), Vector3.ZERO, 6)
	Props.ball(self, 0.3, base + Vector3(0, 9.7, 0), Color("d8b040"), Vector3.ONE, 8)
	# Alem (hilal) ve otağ işlemesi: kırmızı çuha üstüne aplike sivri kemer panolar, rumi bordür (Topkapı otağları gibi)
	Props.ring(self, 0.32, 0.45, base + Vector3(0, 10.35, 0), Color("e8c050"), Vector3(0, 0, 0)).rotation_degrees = Vector3(90, 0, 0)
	var gold := Color("e0b848")
	var cream := Color("f4e8cc")
	var navy := Color("28366a")
	# Panolar tek birleşik ağ (Dressing; eskiden 96 ayrı parça = 96 çizim çağrısı; çizim bütçesi)
	var dp := Dressing.new(819)
	for i in 16:
		var a := TAU * (i + 0.5) / 16.0
		var rd := rad_to_deg(a)
		var wp := base + Vector3(sin(a) * 7.02, 1.7, cos(a) * 7.02)
		dp.at(Vector3.ZERO, 0.0)
		dp.box(Vector3(1.5, 2.2, 0.06), wp, cream, Vector3(0, rd, 0))
		dp.box(Vector3(1.06, 1.06, 0.06), wp + Vector3(0, 1.1, 0), cream, Vector3(0, rd, 45))
		dp.box(Vector3(1.0, 1.7, 0.07), wp + Vector3(0, -0.1, 0), navy, Vector3(0, rd, 0))
		dp.box(Vector3(0.7, 0.7, 0.07), wp + Vector3(0, 0.75, 0), navy, Vector3(0, rd, 45))
		var ep := base + Vector3(sin(a) * 7.45, 5.2, cos(a) * 7.45)
		dp.box(Vector3(0.5, 0.5, 0.05), ep, gold, Vector3(-18, rd, 45))
		dp.at(wp + Vector3(0, 0.1, 0), a)
		dp.ball(0.22, Vector3.ZERO, gold, Vector3(1, 1, 0.3), 8)
	dp.build(self)
	Props.cyl(self, 7.06, 0.25, base + Vector3(0, 0.3, 0), gold, Vector3.ZERO, 16)


## Derin manzara: oynanan alanın dışında yüzlerce çadır, askerler, atlar, dumanlar; güneyde Konstantinopolis'in
## kara surları ve ardında şehir; çevrede ağaçlar ve ufku kapatan tepeler (boş ufuk yok).
func _build_scenery() -> void:
	var avoid := [Rect2(-26, -36, 52, 62), Rect2(-9, -92, 18, 60), Rect2(-22, -84, 44, 30)] + extra_avoid
	var hf := func(x: float, z: float) -> float:
		return CampDay.height(x, z)
	Scenery.camp(self, Vector3(0, 0, -20), 28.0, 125.0, 320, avoid, hf)
	Scenery.trees(self, Vector3(0, 0, -20), 60.0, 150.0, 160, avoid + [Rect2(-300, 55, 600, 300)], hf, 11)
	if not in_world:
		_build_panorama()
	Scenery.ground_detail(self, Rect2(-85, -105, 170, 170), 1700, hf, Color("8a8450"), 21, func(x: float, z: float) -> bool: return not PAZAR.has_point(Vector2(x, z)))
	_build_mud()
	_clutter()


## Uçuşlu bölümler: ufka kadar kendi panoraması (surlar, şehir, dış dünya, tepeler)
func _build_panorama() -> void:
	# Arazinin bittiği yerde zemin devam eder (ufuk boşluğu yok)
	# Surların ötesi (z > 122) CityPanorama'nın arazisi ve denizi
	for spec in [[Vector3(900, 2, 52), Vector3(0, 2.4, 96)], [Vector3(900, 2, 400), Vector3(0, 2.4, -310)],
			[Vector3(360, 2, 180), Vector3(-270, 2.4, -20)], [Vector3(360, 2, 180), Vector3(270, 2.4, -20)]]:
		var g := Props.box(self, spec[0], spec[1], Color("6e7046"))
		g.material_override = Props.mat(Color("6e7046"), 0.0, false, "", false)
		g.set_meta("far_scenery", true)      # uçan Nihat bu zemine iner (içine düşmez)
	var walls := Node3D.new()
	walls.position = Vector3(0, 3.6, 0)
	walls.set_meta("far_scenery", true)      # uçuşta surların ve kulelerin içinden geçilmez
	add_child(walls)
	Scenery.city_walls(walls, 118.0, 520.0, 1.0, 1204, false, false)
	landmarks = CityPanorama.build(self, 3.4)
	city_night = get_node("CityPanorama/night")
	# Dış dünya: uçuşta ufuk boş kalmasın (Trakya tarlaları ve köyleri, ordugâhlar, Marmara, Boğaz, Asya yakası)
	outer = OuterWorld.build(self, {
		"y0": 3.4, "wl": 0.15, "seed": 1453, "center": Vector2(0, 200), "extent": 4200.0,
		# Ordugâhın zemini (±90 m, y≈0): dış dünyanın gizli katmanı bunun altında kalsın
		"inner_floor": func(x: float, z: float) -> float:
			return CampDay.height(x, z) if absf(x) <= 90.0 and z >= -110.0 and z <= 70.0 else 3.4,
		"inner": [Rect2(-450, -510, 900, 632), Rect2(-720, 122, 972, 424)],
		"water": [Rect2(455, -4600, 4200, 4722), Rect2(-362, 122, 4800, 878), Rect2(-4600, 880, 4238, 120)],
		"camps": [Rect2(-1500, -700, 1000, 800), Rect2(-520, -1700, 1040, 1150), Rect2(-1300, 160, 520, 640),
			Rect2(-440, -500, 880, 290), Rect2(-440, -210, 270, 280), Rect2(170, -210, 270, 280)],
		"no_camp": [Rect2(-165, -195, 330, 340)],
		"inner_colors": [Color("6e7046"), Color("74844c")],
		"towns": [[Vector2(-100, 1110), 170.0, 140], [Vector2(700, 1160), 150.0, 100], [Vector2(-950, 720), 90.0, 40]],
	})
	Scenery.hills(self, Vector3(0, 0, -30), 230.0, 30, Color("6a7a48"))


func _clutter() -> void:
	# Meydanın kenarlarında eşya yığınları (oynanan noktaları kapatmaz)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var spots: Array = []
	for i in 60:
		var a := rng.randf() * TAU
		var r := rng.randf_range(20.0, 34.0)
		var p := Vector3(sin(a) * r, 0, cos(a) * r - 6.0)
		if absf(p.x) < 8.0 and p.z < -18.0:
			continue
		for a2: Rect2 in extra_avoid:      # bölümün çadırlarının içine düşen kağnı çadırın arkasına (24o'da üçüncü çadırın içindeydi)
			for c: Vector3 in _bosluk_yerleri(a2):
				if Vector2(p.x - c.x, p.z - c.z).length() < 2.2:
					p = c + Vector3(-3.9, 0, 1.6)
		p.y = CampDay.height(p.x, p.z)
		spots.append(p)
	Scenery.camp_clutter(self, spots)


func world_forms() -> Array:
	if world:
		return World1453.flight_data(world)["forms"]
	var root := get_node("CityPanorama") as Node3D
	var out: Array = []
	for f in CityPanorama.form_spots():
		out.append([f[0], root.to_global(f[1])])
	# Asya yakası: Üsküdar'ın kilisesinin kubbesi
	out.append([12, to_global(Vector3(-100.0, outer.height(-100.0, 1110.0) + 13.0, 1110.0))])
	return out


func world_perches() -> Array:
	if world:
		return World1453.flight_data(world)["perches"]
	var root := get_node("CityPanorama") as Node3D
	var out: Array = []
	for p in CityPanorama.perch_spots():
		out.append([p[0], root.to_global(p[1]), p[2]])
	return out


func world_landmarks() -> Array:
	if world:
		return World1453.flight_data(world)["landmarks"]
	var out: Array = []
	for l in landmarks:
		out.append([l[0], to_global(l[1]), l[2]])
	return out


## Çiğnenmiş ordugâh zemini (Nature.ground_detail / trail, her tür tek çoklu ağ, çarpışmasız): meydanda ve
## yollarda koyu çamur yamaları, ayak ve at izleri, otağ yolunda tekerlek izi; mutfakta ve tavuk avlusunda saman, ocak
## diplerinde kül ve kömür; topçu ocağının önünde kömür tozu. Kuşbakışında (43o) yollar ve çiğnenmiş alanlar büyük ölçekli
## çamur yamalarıyla seçilir. Eskiden: tek renk zemin, üstünde gökyüzü mavisi yansıtan parlak düz elips "birikintiler".
func _build_mud() -> void:
	var hf := func(x: float, z: float) -> float: return CampDay.height(x, z)
	var area := Rect2(-38.0, -64.0, 76.0, 98.0)
	var seed := 611
	for kd: Array in [["camp_mud", 0.08], ["footprint", 0.2], ["straw", 0.5], ["ash", 0.6], ["coal", 1.6], ["chips", 0.6]]:
		var kind: String = kd[0]
		var dmax: float = kd[1]
		var keep := func(x: float, z: float) -> bool: return CampDay._wear_pick(x, z, kind, dmax)
		Nature.ground_detail(self, area, kind, dmax, seed, hf, keep, 6000)
		seed += 1
	# Atlıların izi (yönlü, seyrek)
	Nature.trail(self, [Vector3(-0.9, 0, -60.0), Vector3(-0.9, 0, -26.0), Vector3(1.2, 0, -12.0), Vector3(4.5, 0, 2.0),
		Vector3(8.5, 0, 14.0), Vector3(12.0, 0, 24.0)], "hoofprint", hf, 1.1, 622, 0.55)
	_build_ruts()


## Araba izleri (OvaYolu.iz: iki dar oluk, arası çiğnenmiş açık toprak): otağ yolundan mutfağa inen erzak yolu ve pazarın
## arkasından geçen mal yolu. Noktalar arazinin kendisinden
func _build_ruts() -> void:
	var oy := load("res://scripts/level/ova_yolu.gd") as GDScript
	var gy := func(x: float, z: float) -> float: return CampDay.height(x, z)
	oy.call("iz", self, [Vector2(0.2, -59.0), Vector2(0.2, -43.0), Vector2(0.2, -27.0), Vector2(-1.5, -14.0), Vector2(-6.0, -4.2), Vector2(-10.5, -2.6)], gy, 700)
	_on_plan(gy)
	oy.call("iz", self, [Vector2(-27.0, 31.0), Vector2(-16.0, 24.0), Vector2(-4.0, 21.8), Vector2(6.0, 22.2), Vector2(16.0, 24.5), Vector2(28.0, 31.0)], gy, 712)


## Ordugâh ön planı (kör oylama 3: "karenin alt yarısı boş toprak"): meydandan mutfağa ve pazara çiğnenmiş patikalar, yol
## kenarında mola verenler, sökülmüş çadırın kazıkları ve ipleri, indirilmiş yük. Yürüyüş çizgileri boş
func _on_plan(gy: Callable) -> void:
	var on := load("res://scripts/level/on_plan.gd") as GDScript
	on.call("patika", self, [Vector2(0.1, 11.5), Vector2(-0.1, 3.6), Vector2(-2.3, 1.6), Vector2(-5.2, -0.9), Vector2(-8.4, -4.0), Vector2(-12.6, -5.0)], gy, 31)
	on.call("patika", self, [Vector2(9.5, 14.8), Vector2(4.6, 12.3), Vector2(0.1, 12.2), Vector2(-5.5, 13.2), Vector2(-12.0, 16.5)], gy, 32)
	on.call("mola", self, Vector2(-7.9, 1.2), 1.9, gy, 5, 2)
	on.call("yuk", self, Vector2(-10.9, 3.7), 1.9, gy, 4)
	on.call("cadir_yeri", self, Vector2(-2.1, 5.8), 0.5, gy, 3)


## Şerit: path (yerel, y yok sayılır) boyunca step m'de bir örnek; genişlik w (gürültüyle 0,6-1,4 kat), yanlara savrulma;
## orta çizgi alfa a (yakın ayrıntı alanında daha az), iki kenar 0. side: yolun soluna göre kaydırma (x: yan, tekerlek izi).
func _ribbon(st: SurfaceTool, path: Array, w: float, col: Color, a: float, nz: FastNoiseLite, step: float, side: Vector3, seed: int) -> void:
	var pts: Array = []
	for k in path.size() - 1:
		var p0: Vector3 = path[k]
		var p1: Vector3 = path[k + 1]
		var n := maxi(1, int(Vector2(p1.x - p0.x, p1.z - p0.z).length() / step))
		for j in n:
			pts.append(p0.lerp(p1, float(j) / n))
	pts.append(path[path.size() - 1])
	var prev: Array = []
	for k in pts.size():
		var p: Vector3 = pts[k]
		var q: Vector3 = pts[mini(k + 1, pts.size() - 1)]
		var o: Vector3 = pts[maxi(k - 1, 0)]
		var d := Vector3(q.x - o.x, 0, q.z - o.z).normalized()
		var lat := Vector3(-d.z, 0, d.x)
		var t := float(seed) * 13.1
		var c := p + lat * (side.x + nz.get_noise_2d(p.x * 0.7 + t, p.z * 0.7) * (0.06 if w < 1.0 else w * 0.35))
		var hw := w * 0.5 * clampf(1.0 + nz.get_noise_2d(p.x * 1.3, p.z * 1.3 + t) * 0.8, 0.55, 1.45)
		var near := absf(c.x) < 36.0 and c.z > -64.0 and c.z < 32.0 and w > 1.0
		var ca := a * (0.4 if near else 1.0) * (1.0 if k > 0 and k < pts.size() - 1 else 0.0)
		if w < 1.0:      # teker oluğu kesintisiz fırça çizgisi değil: sert yerde silinir, yumuşak yerde derinleşir
			ca *= lerpf(0.18, 1.0, smoothstep(-0.28, 0.22, nz.get_noise_2d(p.x * 3.1 + side.x * 23.0, p.z * 3.1 + 17.0)))
		var cc := col.lerp(col.darkened(0.12), nz.get_noise_2d(p.x * 3.0, p.z * 3.0 + t) * 0.5 + 0.5)
		var lift := 0.05 if w > 1.0 else 0.06
		var row: Array = []
		for f: float in [-1.0, -0.45, 0.0, 0.45, 1.0]:
			var v := c + lat * (hw * f)
			v.y = CampDay.height(v.x, v.z) + lift
			var al := ca * (1.0 if absf(f) < 0.1 else (0.85 if absf(f) < 0.9 else 0.0))
			var egik := Vector3.UP if w >= 0.5 or w < 0.2 or absf(f) > 0.9 or f == 0.0 else (Vector3.UP - lat * signf(f) * 0.9).normalized()      # oluğun yanakları
			row.append([v, Color(cc.r, cc.g, cc.b, clampf(al, 0.0, 1.0)), egik])
		if not prev.is_empty():
			for f in 4:
				for tri: Array in [[prev[f], prev[f + 1], row[f]], [prev[f + 1], row[f + 1], row[f]]]:
					for vv: Array in tri:
						st.set_color(vv[1])
						st.set_normal(vv[2])
						st.add_vertex(vv[0])
		prev = row


## Zemin aşınmasının yere göre yoğunluğu (adet/m²): ground_detail'in keep'i, dmax ile seyreltir (her tür tek çağrı).
static func _wear_w(x: float, z: float, kind: String) -> float:
	var road := absf(x) < 3.0 and z < -24.0 and z > -60.0            # otağ yolu
	var sq := Vector2(x, z - 2.0).length() < 15.0                     # meydan
	# Meydandan duraklara giden patikalar (mutfak, tercüman, topçu, pazar)
	var lane := 99.0
	for seg: Array in [[Vector2(0, 2), Vector2(-12, -5)], [Vector2(0, 2), Vector2(12, -5)], [Vector2(0, 2), Vector2(-3, -17)],
			[Vector2(0, 2), Vector2(0, 15)], [Vector2(0, -4), Vector2(0, -26)], [Vector2(-12, -5), Vector2(-16, 1)]]:
		lane = minf(lane, Geometry2D.get_closest_point_to_segment(Vector2(x, z), seg[0], seg[1]).distance_to(Vector2(x, z)))
	var kitchen := Rect2(-18.5, -11.5, 11.0, 9.5).has_point(Vector2(x, z))
	var yard := Rect2(-19.5, -2.5, 7.0, 8.0).has_point(Vector2(x, z))
	var market := Rect2(-11.0, 14.5, 22.0, 5.5).has_point(Vector2(x, z))
	var foundry := Vector2(x + 2.6, z + 18.2).length()               # topçu döküm ocağı (c + (-5.6, 0, 2.8))
	if GModel.acik() and GModel.var_mi("urban_kalip"):
		foundry = Vector2(x - FOUNDRY_C.x, z - FOUNDRY_C.z).length() * 0.6      # G26b: kalıp 5 m (eski 1,5 m'lik çukurun ölçeğinde)
	var mess := Vector2(x - 9.0, z - 6.0).length()                    # yemek molası ocağı
	var tent_ring := Vector2(x, z + 8.0).length() > 24.0
	match kind:
		"camp_mud":
			if road or lane < 1.6:
				return 0.11
			if sq or kitchen or foundry < 5.0:
				return 0.05
			return 0.0 if tent_ring else 0.012
		"footprint":
			if lane < 1.3 or road:
				return 0.32
			if sq or market or kitchen:
				return 0.14
			return 0.0 if tent_ring else 0.02
		"straw":
			if yard:
				return 0.5
			if market or (kitchen and x < -14.0):
				return 0.12
			return 0.0 if tent_ring else 0.006
		"ash":
			# Kazan ocaklarının dibi (c + (-1.8..1.8, 0, -0.8)), yemek ocağı, döküm ocağının önü
			var pot := minf(minf(Vector2(x + 14.8, z + 8.8).length(), Vector2(x + 13.0, z + 8.8).length()), Vector2(x + 11.2, z + 8.8).length())
			if pot < 0.95 or (mess > 0.55 and mess < 1.3) or (foundry > 1.6 and foundry < 3.2 and z > -18.0):
				return 0.6
			return 0.0
		"coal":
			var pot2 := minf(minf(Vector2(x + 14.8, z + 8.8).length(), Vector2(x + 13.0, z + 8.8).length()), Vector2(x + 11.2, z + 8.8).length())
			if pot2 < 0.8 or (mess > 0.55 and mess < 1.1):
				return 1.6
			if foundry > 1.5 and foundry < 4.2:
				return 1.0
			return 0.0
		"chips":
			# Mutfağın doğu köşesinde odun yarma kütüğü (_build_kitchen): çevresinde yonga
			if Vector2(x + 8.6, z + 11.3).length() < 1.4:
				return 0.6
			return 0.0
		"pebble":
			return 0.05 if (sq or lane < 2.0) else 0.0
	return 0.0


## Deterministik seyreltme: (x, z)'deki yoğunluk / dmax olasılığıyla tutar.
static func _wear_pick(x: float, z: float, kind: String, dmax: float) -> bool:
	var w := _wear_w(x, z, kind)
	if w <= 0.0:
		return false
	var h := fposmod(sin(x * 12.9898 + z * 78.233 + kind.length() * 3.1) * 43758.5453, 1.0)
	return h < w / dmax


func _build_tents() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var colors := [Color("d8cbb0"), Color("c8b894"), Color("e0d4b8")]
	var bands := [Color("8a2b22"), Color("2f5fa8"), Color("3a6b3a"), Color("c98a3a")]
	for i in 40:
		var a := rng.randf() * TAU
		var r := rng.randf_range(26.0, 70.0)
		var p := Vector3(sin(a) * r, 0, cos(a) * r - 8.0)
		if absf(p.x) < 6.0 and p.z < -20.0:
			continue
		if absf(p.x) < 11.5 and p.z > 13.0 and p.z < 23.5:
			p.z = 24.5      # ASCI 44: sebze tezgâhının içinden geçen çadır pazarın arkasına alındı
		p.y = CampDay.height(p.x, p.z) - 0.15
		var yc := rng.randf_range(1.6, 2.6)
		var t := Night.tent(self, p, yc, colors[i % 3], bands[i % 4])
		t.rotation.y = rng.randf() * TAU
		t.set_meta("yaricap", yc)
		cadirlar.append(t)
	_build_scenery()
