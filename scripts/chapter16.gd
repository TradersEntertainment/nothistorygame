extends Node3D
## Bölüm 16 — Gıdak (gizli · Sinerji). CHAPTERS Bölüm 16.
##
## Koşul: Bölüm 13'te pencere kaçmak üzere (13.2 olacak) ve Sinerji Tolga'yla birlikte (Bizans yolu, 4b).
## Oyuncu 90 saniyeliğine Sinerji olur. Kamera tavuk yüksekliğinde. Telsiz-Kumanda Tolga'nın elinden
## düşmüştür; Hasan ile Hüseyin Tolga'yı (yanlış anlayıp) mutfağa taşımaktadır.
## Amaç: kırmızı düğmeyi üç kez gagalamak; üç gaga birbirine benzemez:
##   1. kumanda öter: Lütfi ile muhafızlar dönüp bakar, kedi düğmenin önüne oturur (E gıdaklama kaçırır, Boşluk üstünden aşırır)
##   2. düğme takılır, muhafızlar kumandaya yürür; düğme çıkınca onlar varmadan
##   3. vurulur: pencere açılır, Tolga omuzdan ışığa karışır.
## Engeller: Hasan ile Hüseyin (yakalarlarsa başa fırlatırlar), kedi (siner, pençe atar), leblebi (basılı tutup bitiren kaybeder).
##   16.1 Düğme gagalandı → 13.6 (T1, Sinerji 2026'ya gelir) · 16.2 Leblebiye yenik düştü / süre bitti → 13.2
##   --autotest[=leb|late]   (varsayılan: 16.1)

const Esya := preload("res://scripts/level/buro_esya.gd")
const PencereIsik := preload("res://scripts/level/pencere_isik.gd")
const YururSoz := preload("res://scripts/level/yurur_soz.gd")
const CK := preload("res://scripts/world/ist/canli_kit.gd")
const TIME := 90.0
const START := Vector3(-11.0, 0.0, 10.0)
const REMOTE := Vector3(11.0, 0.0, -7.0)
const SACK := Vector3(4.3, 0.0, 3.1)      # KARARLAR: yolun ikinci yarısında, yürüyüş yolunun kenarında (kadraj dışındaydı; sonra odun yaran erin ardında kaldı, kimse görmüyordu)
const YEM := Vector3(3.62, 0.0, 3.46)       # çuvalın dibine dökülmüş leblebi: tavuk buna eğilir (çuvalın ağzı tavuktan yüksekte)
## Hasan ile Hüseyin "hasta"yı iki kapı arasında gezdirir: kuzeyde mutfağın yamağı, güneyde çadırın eri almaz, öbürünü gösterir
const UC: Array[Vector3] = [Vector3(0.2, 0.0, 0.6), Vector3(0.9, 0.0, 7.6)]
const TASI_HIZ := 2.4        # yükle ağır yürüyüş (eskiden sinüsle 3,8 m/sn'ye çıkıyorlardı)
const DON_HIZ := 3.0         # yerinde dönüş (rad/sn)
## Meydandan kumandaya: ateşlerin, su arabasının ve TERCÜMAN tabelasının arasından
const KUMANDA_YOLU: Array[Vector3] = [Vector3(2.4, 0, 1.75), Vector3(5.0, 0, -1.2), Vector3(7.4, 0, -2.3), Vector3(10.2, 0, -1.9), Vector3(11.4, 0, -3.5), Vector3(10.7, 0, -5.2)]
const DUGME_SURE := 4.2      # ikinci gagada takılan düğmenin yeniden çıkışı
const KEDI_YERI := Vector3(10.1, 0.0, -6.25)      # kumandanın önünde oturur
const KEDI_KACIS := Vector3(8.7, 0.0, -1.0)
## Omuzda taşıma: iki muhafızın ortaya uzaklığı, Tolga'nın omuz çizgisine yan kayması ve gövde ekseninin yüksekliği
const CARRY_GAP := 0.5
const CARRY_SIDE := 0.42
const CARRY_Y := 1.58
const TOPUK := 0.84       # Tolga'nın topukları ortanın bu kadar önünde: baldırı Hasan'ın, kürek kemiği Hüseyin'in omzunda
## Taşıyanın yükü kavradığı yer, taşıyana göre: [yan, yükseklik, yarıçap]. Hasan dıştaki bileği, Hüseyin dıştaki kolu tutar
var _tut_yer := [[0.52, 1.57, 0.052], [0.66, 1.55, 0.05]]
var _tutamak: Array[MeshInstance3D] = []

var day: CampDay
var player: Player
var hud: Hud
var phase := "intro"
var _outcome := ""
var _time := TIME
var _pecks := 0
var _caught := 0
var hasan: Tasiyan
var huseyin: Tasiyan
var cat: Node3D
var tolga_npc: Person
var remote: Node3D
var _red: MeshInstance3D
var _t := 0.0
var _step_t := 0.0        # muhafız adımı
var _blink_on := false    # kırmızı ışık yandığı an bip
var _blink_t := 0.0
var _tick_s := -1         # son saniyelerde tik
var _elapsed := 0.0       # gerçek geçen süre (yakalanma cezası sayılmaz)
var _beak: Node3D         # Sinerji'nin gagası: kadrajın altında, gagalarken ileri uzanır
var _mid := UC[0]           # taşıyanların ortası ve yönü
var _yaw := 0.0
var _shove := Vector3.ZERO  # kedinin itişi: birkaç karede, duvara çarparak
var _respawning := false
var _red_dead := false


## Boş kolu uzanabilen asker: GDeri'nin el hedefi alanları (Person ve Hikmet'te var, Soldier'da yoktu)
class Tasiyan extends Soldier:
	var _uzan_w := 0.0
	var _uzan_hedef := Vector3.ZERO
	var _uzan_sol := true


func _ready() -> void:
	GameState.snapshot(16)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	player.eye_height = 0.32
	player.eye_rest = 0.32
	player.speed_mult = 0.9
	player.step_voice = "chicken"
	add_child(player)
	player.interacted.connect(func(_id: String): pass)
	player.frozen = true
	hud.set_fez(false)
	hud.set_signal(0)
	hud.set_cinematic(true)
	day = CampDay.new()
	add_child(day)
	if day.ring_node:
		day.ring_node.queue_free()
	day.goat.chase = null
	day.meydan_doldur()      # gündüz ordugâhı: yük indirenler, kilimde yiyenler
	# Tavuk hattatla konuşmaz, okçuluk oynamaz: ordugâhın Tolga'ya ait etkileşimleri kapalı
	for b in get_tree().get_nodes_in_group("interact_govde"):
		if day.is_ancestor_of(b) and b is CollisionObject3D:
			(b as CollisionObject3D).collision_layer = 0
	_build()
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _build() -> void:
	# Yerdeki Telsiz-Kumanda: yanıp sönen kırmızı düğme
	remote = Node3D.new()
	remote.position = REMOTE
	add_child(remote)
	var rg := Node3D.new()      # gövde: onaylı telsiz-kumanda modeli, sırtüstü yatar (düz kutuydu)
	remote.add_child(rg)
	Props.box(rg, Vector3(0.16, 0.06, 0.3), Vector3(0, 0.03, 0), Color("2a2d34"))
	Props.cyl(rg, 0.01, 0.2, Vector3(0.05, 0.08, -0.14), Color("1a1a1e"), Vector3(70, 0, 0), 4)
	EsyaModel.degistir(rg, "esya_telsiz_kumanda2", {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 0, 1),
		"kutu": AABB(Vector3(-0.08, 0.0, -0.24), Vector3(0.16, 0.06, 0.39))})
	_red = Props.cyl(remote, 0.04, 0.03, Vector3(0, 0.075, 0.05), Color("ff3030"), Vector3.ZERO, 8, -1.0, 2.0)
	_red_mat = [Props.mat(Color("6a1a1a"), 0.1, false, "", false), Props.mat(Color("d81414"), 0.5, false, "", false)]
	_red.material_override = _red_mat[1]
	var glow := OmniLight3D.new()
	_glow = glow
	glow.position = Vector3(0, 0.3, 0)
	glow.light_color = Color("ff4040")
	glow.light_energy = 1.5
	glow.omni_range = 3.0
	remote.add_child(glow)
	_pencere_kur()
	# Leblebi çuvalı (ağzı açık, etrafa dökülmüş)
	# Çul çuval: aşağıda geniş, ağzı açık ve kıvrık, içi tepeleme leblebi
	if Esya.acik():
		Esya.leblebi_cuvali(self, SACK)
	else:
		var sk := Props.cyl(self, 0.42, 0.7, SACK + Vector3(0, 0.35, 0), Color.WHITE, Vector3.ZERO, 10, 0.34)
		Props.set_pattern(sk, Color("b89868"), "wood")
		Props.cyl(self, 0.37, 0.1, SACK + Vector3(0, 0.72, 0), Color("a88858"), Vector3.ZERO, 10, 0.4)
		Props.ball(self, 0.33, SACK + Vector3(0, 0.74, 0), Color("e8d0a0"), Vector3(1, 0.45, 1), 10)
		for i in 10:
			var ta := i * TAU / 10.0
			Props.ball(self, 0.045, SACK + Vector3(cos(ta) * 0.22, 0.86, sin(ta) * 0.22), Color("f0dcae"), Vector3.ONE, 5)
		for i in 14:
			var a := i * 0.9
			Props.ball(self, 0.05, SACK + Vector3(cos(a) * (0.6 + i * 0.04), 0.05, sin(a) * (0.6 + i * 0.04)), Color("e8d8a8"), Vector3.ONE, 5)
		preload("res://scripts/level/el_yazi.gd").tabela(self, "LEBLEBİ", SACK + Vector3(0, 0.4, 0.43), 26, Color("5a3a24"), Vector3(-6, 0, 0), 0.6)
		preload("res://scripts/level/el_yazi.gd").tabela(self, "LEBLEBİ", SACK + Vector3(0, 0.4, -0.43), 26, Color("5a3a24"), Vector3(6, 180, 0), 0.6)
	_yem_kur()
	_yer_izleri()
	# Hasan ile Hüseyin: Tolga'yı omuzlarında taşıyorlar (yanlış anlamış, "hasta" sanıyorlar)
	hasan = Tasiyan.new(Color("b3262d"), "stand", "bork")
	hasan.set_meta("spk", "SPK_HASAN")
	huseyin = Tasiyan.new(Color("2f5fa8"), "stand", Soldier.huseyin_hat())
	huseyin.set_meta("spk", "SPK_HUSEYIN")
	add_child(hasan)
	add_child(huseyin)
	# Arka arkaya yürürler, Tolga ikisinin sağ omzunda: sağ el yükü tutar (Rig "carry" + omuz yükü)
	for g: Soldier in [hasan, huseyin]:
		g.set_meta("shoulder_load", true)
		g.set_meta("no_turn", true)      # yönü yük verir: yerinde dönerken gövde adımın yönüne sapmasın
		g.rig.activity = "carry"
		_tutamak.append(_tutamak_kur(_tut_yer[_tutamak.size()][2]))
	tolga_npc = Person.new({"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"), "hat": "fez" if GameState.flags.get("fez", true) else "none", "skin": Color("e6ad88")})
	add_child(tolga_npc)
	# Sırt üstü, kaskatı (hasta sanılıyor): yürümez, kolları yanında
	tolga_npc.set_activity("lie")
	tolga_npc.rig.lock += 1
	# İki kapıdaki iki kişi: yamak ve çadırın eri. Hasta yaklaşınca kollarıyla öbür kapıyı gösterirler
	_kapici = [_kapici_kur({"coat": Color("d8cdb4"), "pants": Color("6a5a48"), "hat": "turban", "mustache": true}, Vector3(0.05, 0, -1.25), UC[1], "hamal2"),
		_kapici_kur({"coat": Color("8a5a34"), "pants": Color("2a2a30"), "hat": "turban", "beard": true, "mustache": true}, Vector3(1.06, 0, 9.45), UC[0])]
	# Kedi: turuncu, tombul, kararlı. CANLI (kalite notu 32): canli_kit kedisi; bacakları, kuyruğu ve başı ayrı oynar (donuk
	# bir kedi yerde kayıyordu). Dururken oturan gerçek model (cat.gd'deki ikili)
	cat = Node3D.new()
	add_child(cat)
	var kk: Dictionary = CK.dugum("kedi", {"renk": Color("e08a3a"), "H": 0.34, "lod": 0, "birlestir": ["kulak"], "golge": false})
	_kedi_kit = kk["root"]
	_kedi_p = kk["p"]
	cat.add_child(_kedi_kit)
	_kedi_otur = preload("res://scripts/npc/kucuk_hayvan.gd").kedi_dugum(0.36, Color("a8541c"))
	if _kedi_otur:
		# Ortak kedi boyası güneşte patlıyor (neon sarı-yeşil): burada kendi tekir dokusu, turuncuya çalan düz boyayla
		var km := StandardMaterial3D.new()
		km.albedo_texture = ((_kedi_otur as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("doku")
		km.albedo_color = Color(1.0, 0.76, 0.52)
		km.roughness = 0.95
		km.metallic_specular = 0.15
		(_kedi_otur as MeshInstance3D).material_override = km
		cat.add_child(_kedi_otur)
	cat.position = KEDI_YERI
	_yaw = atan2(UC[1].x - UC[0].x, UC[1].z - UC[0].z)
	_koy()


func _kapici_kur(gorunus: Dictionary, p: Vector3, bak: Vector3, model := "") -> Person:
	var k := Person.new(gorunus)
	k.set_meta("no_chat", true)
	if model != "":
		k.set_meta("gderi_model", model)
	k.position = p
	k.rotation.y = atan2(bak.x - p.x, bak.z - p.z)
	add_child(k)
	return k


## Meydanın toprağı düz boş levhaydı (göz tavuk boyunda, yere çok yakın): çuvalı getiren arabanın izi, çarık, nal, tavuk ve kedi
## izleri, saman, yarı gömülü taş, kırık testi ile ip. Hepsi çarpışmasız.
func _yer_izleri() -> void:
	var Iz := preload("res://scripts/level/zemin_iz.gd")
	var g: Vector3 = Iz.gunes(day)
	var hf := func(x: float, z: float) -> float: return CampDay.height(x, z)
	Iz.teker(self, [Vector3(-19.0, 0, 17.5), Vector3(-11.0, 0, 15.6), Vector3(-4.2, 0, 14.2), Vector3(2.0, 0, 11.6), Vector3(8.0, 0, 6.5), Vector3(13.0, 0, 0.5)], g, hf)
	Iz.teker(self, [Vector3(-15.0, 0, 6.0), Vector3(-6.0, 0, 5.2), Vector3(3.0, 0, 2.4), Vector3(9.0, 0, -4.0), Vector3(12.5, 0, -12.0)], g, hf, 1.18)
	var l: Array = []
	Iz.yuru(l, [Vector3(4.0, 0, 14.0), Vector3(5.2, 0, 8.4), Vector3(6.0, 0, 2.2)], 0, 161)
	Iz.yuru(l, [Vector3(6.4, 0, 1.6), Vector3(7.6, 0, -1.4), Vector3(9.8, 0, -4.8)], 0, 162)
	Iz.yuru(l, [Vector3(-3.6, 0, 11.6), Vector3(-5.4, 0, 7.0), Vector3(-4.2, 0, 1.0), Vector3(0.6, 0, -5.0), Vector3(8.6, 0, -7.6)], 0, 163, 0.7)
	Iz.yuru(l, [Vector3(-13.0, 0, 12.0), Vector3(-7.0, 0, 11.0), Vector3(-1.0, 0, 7.4), Vector3(5.0, 0, 6.6), Vector3(12.0, 0, 8.0)], 0, 164, 0.7)
	Iz.yuru(l, [Vector3(-19.0, 0, 17.6), Vector3(-11.0, 0, 15.7), Vector3(-4.2, 0, 14.3), Vector3(2.0, 0, 11.7), Vector3(8.0, 0, 6.6), Vector3(13.0, 0, 0.6)], 1, 165, 0.9)
	Iz.yuru(l, [START, Vector3(-8.0, 0, 8.6), Vector3(-5.6, 0, 7.8), Vector3(-1.0, 0, 5.4), Vector3(3.0, 0, 2.4), Vector3(4.9, 0, 1.2)], 2, 166, 0.95)
	Iz.yuru(l, [Vector3(5.9, 0, -0.2), Vector3(7.2, 0, -2.6), Vector3(8.6, 0, -4.4), Vector3(10.4, 0, -6.4)], 2, 167, 0.9)
	Iz.yuru(l, [Vector3(13.0, 0, -5.4), Vector3(11.8, 0, -6.2), Vector3(10.4, 0, -7.6), Vector3(9.2, 0, -6.6), Vector3(11.0, 0, -5.6), Vector3(12.8, 0, -7.0)], 3, 168, 0.95)
	Iz.izler(self, l, g, hf)
	var dip := SACK + Vector3(0, 0, 0)
	Iz.saman(self, [[dip, 1.5, 150], [dip + Vector3(-1.6, 0, 1.6), 1.0, 90], [START + Vector3(1.2, 0, -0.9), 1.6, 130], [Vector3(-6.6, 0, 9.4), 1.3, 90], [Vector3(-1.0, 0, 6.6), 2.2, 110],
		[Vector3(3.6, 0, 9.8), 1.8, 90], [Vector3(6.4, 0, 1.6), 1.7, 90], [REMOTE + Vector3(-1.0, 0, 0.9), 1.5, 110], [REMOTE + Vector3(1.6, 0, -1.4), 1.2, 70]], 1601, Color("a58a55"), Color("d6bf88"), Vector2(0.05, 0.16), hf)
	Iz.tas(self, [[dip + Vector3(0.4, 0, 0.6), 2.6, 46, 0.012, 0.055], [START + Vector3(1.0, 0, -0.5), 2.6, 46, 0.012, 0.06], [Vector3(-5.0, 0, 6.6), 3.6, 60, 0.014, 0.085], [Vector3(2.4, 0, 6.4), 3.8, 60, 0.014, 0.08],
		[Vector3(7.4, 0, -1.2), 3.4, 50, 0.014, 0.08], [REMOTE, 2.8, 56, 0.012, 0.06]], 1602, hf)
	Iz.dokuntu(self, Vector3(-7.7, 0, 8.6), 1603)
	Iz.dokuntu(self, Vector3(3.1, 0, 7.3), 1604)
	Iz.dokuntu(self, REMOTE + Vector3(-2.3, 0, 1.5), 1605)



static func _yatay(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Taşıyanların işi: "yuru" (iki kapı arası), "dur" (kapıda: alınmaz), "bak" (kumanda öttü), "gel" (kumandaya), "bekle"
## (kumandanın başında), "git" (meydana dönüş)
var _hal := "yuru"
var _hal_t := 0.0
var _uc := 1
var _isaret := false
var _yol: Array[Vector3] = []
var _kapici: Array[Person] = []


func _tasi(delta: float) -> void:
	_hal_t -= delta
	match _hal:
		"yuru":
			if _yuru_nokta(UC[_uc], delta, 0.06):
				_hal = "dur"
				_hal_t = 0.35
			elif not _isaret and _yatay(_mid, UC[_uc]) < 2.4:
				_isaret = true
				_kapici[_uc].emote("point")      # "buraya değil, oraya"
		"dur":
			if _hal_t <= 0.0:
				_uc = 1 - _uc
				_isaret = false
				_hal = "yuru"
		"bak":
			_yone_don(REMOTE, delta)
			if _hal_t <= 0.0:
				_hal = "yuru"
		"gel", "git":
			if _yol.is_empty() or _yuru_nokta(_yol[0], delta, 0.45 if _yol.size() > 1 else 0.1):
				if not _yol.is_empty():
					_yol.remove_at(0)
				if _yol.is_empty():
					_hal_t = 3.5
					_hal = "bekle" if _hal == "gel" else "yuru"
		"bekle":
			_yone_don(REMOTE, delta)
			if _hal_t <= 0.0:
				_donus_yolu()


## Bir noktaya yürürler: önce yerlerinde dönerler, sonra adım atarlar. Varınca true
func _yuru_nokta(h: Vector3, delta: float, yakin: float) -> bool:
	var d := Vector3(h.x - _mid.x, 0, h.z - _mid.z)
	if d.length() <= yakin:
		return true
	if _yone_don(h, delta) < 0.5:
		_mid += d.normalized() * minf(d.length(), TASI_HIZ * delta)
	return false


func _yone_don(h: Vector3, delta: float) -> float:
	var fark := wrapf(atan2(h.x - _mid.x, h.z - _mid.z) - _yaw, -PI, PI)
	_yaw = wrapf(_yaw + clampf(fark, -DON_HIZ * delta, DON_HIZ * delta), -PI, PI)
	return absf(fark)


func _kumandaya_gel() -> void:
	_yol = KUMANDA_YOLU.duplicate()
	_hal = "gel"


func _donus_yolu() -> void:
	# Yolun en yakın noktasından geri
	var n := 0
	for i in KUMANDA_YOLU.size():
		if _yatay(_mid, KUMANDA_YOLU[i]) < _yatay(_mid, KUMANDA_YOLU[n]):
			n = i
	_yol = []
	for i in range(n, -1, -1):
		_yol.append(KUMANDA_YOLU[i])
	_uc = 1
	_isaret = false
	_hal = "git"


## Askerler ile yük: ikisi birlikte, ortadaki Tolga'yla döner
func _koy() -> void:
	var fwd := Vector3(sin(_yaw), 0, cos(_yaw))
	var side := Vector3(cos(_yaw), 0, -sin(_yaw))      # askerin yerel +X'i: yükün durduğu omuz
	hasan.position = _mid + fwd * CARRY_GAP
	huseyin.position = _mid - fwd * CARRY_GAP
	hasan.rotation.y = _yaw
	huseyin.rotation.y = _yaw
	# Ayaklar önde, baş arkada; yüzü göğe; sırtı iki omzun üstünde
	var up := -fwd
	var face := Vector3.UP
	tolga_npc.transform = Transform3D(Basis(up.cross(face), up, face), _mid + fwd * TOPUK + side * CARRY_SIDE + Vector3(0, CARRY_Y, 0))
	for i in _tutamak.size():
		var g: Tasiyan = [hasan, huseyin][i]
		_tutamak[i].transform = Transform3D(Basis(side, fwd, side.cross(fwd)), g.position + fwd * 0.085 + side * float(_tut_yer[i][0]) + Vector3(0, float(_tut_yer[i][1]), 0))


## Görünmez tutamak: GDeri omuz yükünü yakındaki ağlardan arar ve insanı yük saymaz (merdiven, sedye sırığı bulur). Yük burada
## Tolga olduğundan el boşta kalıyor, kol başın arkasına bükülüyor, yeni içi boş bir boruya dönüyordu. Çizilmez, gölge atmaz
func _tutamak_kur(r: float) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 0.3
	c.radial_segments = 8
	c.rings = 1
	var m := MeshInstance3D.new()
	m.name = "Tutamak"
	m.mesh = c
	m.layers = 0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## Yakındaki ya da ötüşe dönmüş askerin başı tavuğu izler (tavuğu ancak yakalarken görüyorlardı)
func _muhafiz_bak() -> void:
	for g: Tasiyan in [hasan, huseyin]:
		if g.rig == null:
			continue
		var gorur := _hal in ["bak", "gel", "bekle"] or _yatay(g.position, player.global_position) < 4.5
		if gorur or _elde:
			g.rig.bak_yer = player.camera.global_position
			g.rig.stare_t = 0.3


## Lütfi masasında yazıya eğik durur; kumanda ötünce bir an dönüp bakar
var _lutfi_t := 0.0


func _lutfi_isi(delta: float) -> void:
	_lutfi_t -= delta
	var l: Person = day.lutfi if is_instance_valid(day) else null
	if l == null or not is_instance_valid(l) or l.rig == null:
		return
	l.rig.bak_yer = REMOTE + Vector3(0, 0.1, 0) if _lutfi_t > 0.0 else CampDay.LUTFI_POS + Vector3(0.45, 0.75, 0.95)
	l.rig.stare_t = 0.3
	l.rotation.y = lerp_angle(l.rotation.y, -0.95 if _lutfi_t > 0.0 else 0.3, clampf(delta * 4.0, 0.0, 1.0))


# ================================================================ düğme, pencere, leblebi

var _red_mat: Array = []      # [sönük, yanık]
var _glow: OmniLight3D
var _dugme_ic := 0.0          # >0: düğme içeride takılı, çıkmasına kalan süre
var _girdap: Node3D           # pencere: üçüncü gagaya dek küçük ve soluk
var _huzme: MeshInstance3D    # düğmenin üstünde ince kırmızı parıltı: uzaktan seçilsin

const HUZME_KOD := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float guc = 1.0;
varying float uzak;
void vertex() {
	vec3 k = MODEL_MATRIX[3].xyz;
	vec3 z = normalize(vec3(CAMERA_POSITION_WORLD.x - k.x, 0.0, CAMERA_POSITION_WORLD.z - k.z) + vec3(0.0001));
	vec3 x = cross(vec3(0.0, 1.0, 0.0), z);
	uzak = distance(CAMERA_POSITION_WORLD, k);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(k + x * VERTEX.x * clamp(uzak / 11.0, 1.0, 2.4) + vec3(0.0, VERTEX.y, 0.0), 1.0)).xyz;
}
void fragment() {
	float yan = 1.0 - abs(UV.x - 0.5) * 2.0;
	ALBEDO = mix(vec3(1.0, 0.10, 0.07), vec3(1.0, 0.55, 0.42), pow(yan, 5.0));
	ALPHA = clamp(pow(yan, 1.6) * smoothstep(0.0, 0.8, UV.y) * guc * smoothstep(2.5, 8.0, uzak), 0.0, 0.85);
}
"""


func _pencere_kur() -> void:
	_girdap = PencereIsik.new()
	_girdap.boy = 1.9
	add_child(_girdap)
	_girdap.position = REMOTE + Vector3(0, 0.95, 0)
	_girdap.guc = 0.46      # parlaklık karesiyle büyür: 0,2 hiç görünmüyordu
	var q := QuadMesh.new()
	q.size = Vector2(0.2, 2.6)
	_huzme = MeshInstance3D.new()
	_huzme.mesh = q
	var sh := Shader.new()
	sh.code = HUZME_KOD
	var m := ShaderMaterial.new()
	m.shader = sh
	_huzme.material_override = m
	_huzme.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_huzme.position = REMOTE + Vector3(0, 1.4, 0.05)
	_huzme.custom_aabb = AABB(Vector3(-1, -1.4, -1), Vector3(2, 2.8, 2))
	add_child(_huzme)


func _girdap_ac(g: float, sure := 0.6) -> void:
	create_tween().tween_property(_girdap, "guc", g, sure).set_trans(Tween.TRANS_SINE)


func _dugme_isi(delta: float) -> void:
	if not is_instance_valid(_red):
		return
	if _dugme_ic > 0.0 and not _elde:
		_dugme_ic = maxf(0.0, _dugme_ic - delta)
		if _dugme_ic == 0.0:
			_dugme_cikti()
	# Takılı düğme gittikçe hızlı yanıp söner
	_blink_t += delta / (lerpf(0.2, 0.45, _dugme_ic / DUGME_SURE) if _dugme_ic > 0.0 else 0.6)
	var on := fmod(_blink_t, 1.0) < 0.66 and not _red_dead
	_red.material_override = _red_mat[1 if on else 0]
	_glow.visible = on
	(_huzme.material_override as ShaderMaterial).set_shader_parameter("guc", 0.85 if on else 0.12 if not _red_dead else 0.0)
	# Yaklaşınca kumanda da bipler (düğme yalnız ışıktan bulunuyordu)
	if on and not _blink_on and phase == "free" and _yatay(player.global_position, REMOTE) < 7.0:
		Audio.sfx_at("radio_beep", remote, -22.0)
	_blink_on = on
	var y := player.global_position - _girdap.position
	_girdap.rotation.y = atan2(y.x, y.z)


func _dugme_cikti() -> void:
	create_tween().tween_property(_red, "scale:y", 1.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Audio.sfx_at("radio_beep", remote, -4.0, 1.5)
	if phase == "free":
		hud.set_objective(tr("UI_OBJ16_SON"), REMOTE + Vector3(0, 0.6, 0))


## Çuvalın dibine dökülmüş leblebi yığını: yenen taneler azalır
var _yem_mm: MultiMesh
var _yedi := 0.0          # 0..1
var _yiyor := false
var _ye_t := 0.0
const YEM_N := 460
var _yem_tepe: MeshInstance3D


func _yem_kur() -> void:
	var tane := SphereMesh.new()
	tane.radius = 0.0135
	tane.height = 0.0235
	tane.radial_segments = 10
	tane.rings = 5
	_yem_mm = MultiMesh.new()
	_yem_mm.transform_format = MultiMesh.TRANSFORM_3D
	_yem_mm.use_colors = true
	_yem_mm.mesh = tane
	_yem_mm.instance_count = YEM_N
	var r := RandomNumberGenerator.new()
	r.seed = 1616
	for i in YEM_N:
		# İlk sıradakiler en son yenir: kenara saçılanlar
		var u := r.randf() * TAU
		var d := 0.21 * sqrt(r.randf()) if i > 60 else r.randf_range(0.2, 0.37)      # ilk 60: kenara saçılanlar
		_yem_mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(r.randf() * TAU, r.randf() * TAU, 0)), Vector3(cos(u) * d, _tane_y(d), sin(u) * d)))
		_yem_mm.set_instance_color(i, Color("d9b46c").lerp(Color("b98a48"), r.randf()))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.75
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _yem_mm
	mi.material_override = m
	mi.position = YEM
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# Tanelerin altındaki yığın: arasından toprak görünmesin
	var tepe := SphereMesh.new()
	tepe.radius = 1.0
	tepe.height = 2.0
	_yem_tepe = MeshInstance3D.new()
	_yem_tepe.mesh = tepe
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color("8a6636")
	tm.roughness = 0.9
	_yem_tepe.material_override = tm
	_yem_tepe.position = YEM
	_yem_tepe.scale = Vector3(0.19, 0.066, 0.19)
	_yem_tepe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_yem_tepe)


func _yem_ciz() -> void:
	_yem_mm.visible_instance_count = roundi(YEM_N * (1.0 - _yedi) + 26.0 * _yedi)      # birkaç kırıntı kalır
	# Yığın çöker: kalan taneler havada, alttaki tümsek çıplak kalmasın
	for i in YEM_N:
		var t := _yem_mm.get_instance_transform(i)
		t.origin.y = _tane_y(Vector2(t.origin.x, t.origin.z).length())
		_yem_mm.set_instance_transform(i, t)
	_yem_tepe.scale = Vector3(0.19, 0.066 * maxf(0.02, 1.0 - _yedi * 2.2), 0.19)


func _tane_y(d: float) -> float:
	return 0.011 + 0.074 * maxf(0.0, 1.0 - _yedi * 1.7) * sqrt(maxf(0.0, 1.0 - pow(d / 0.215, 2.0)))


## Leblebiye dalmak: E basılı tutuldukça yer, bırakan vazgeçer, bitiren pencereyi kaçırır
func _ye_adim(delta: float, yakin: bool) -> void:
	var yer := yakin and Input.is_action_pressed("interact") and not _respawning and not _gaga_mesgul
	if yer != _yiyor:
		_yiyor = yer
		player.frozen = yer
		player.velocity = Vector3.ZERO
		_ye_t = 0.25
	if not _yiyor:
		return
	var y := player.global_position - YEM
	y.y = 0.0
	var on := YEM + (y.normalized() if y.length() > 0.05 else Vector3(-0.8, 0, 0.6)) * 0.17
	on.y = player.global_position.y
	player.global_position = player.global_position.move_toward(on, delta * 1.8)
	_bak_adim(YEM + Vector3(0, 0.05, 0), delta)
	_ye_t -= delta
	if _ye_t <= 0.0:
		_ye_t = 0.42
		_gaga_vur()
		Audio.sfx("chop", -11.0, randf_range(1.5, 1.8))
		_yedi = minf(1.0, _yedi + 0.15)
		_yem_ciz()
		if _yedi >= 1.0:
			_yiyor = false
			_finish_fail("leb")


# ================================================================ kare kare

var _istem_son := ""
var _gaga_mesgul := false


## İstem yalnız değişince yazılır: tuş öğretimi (hud.ogret) boş istemin yerinde durur, her karede silinmesin
func _istem(t: String) -> void:
	if t != _istem_son:
		_istem_son = t
		hud.set_prompt(t)


## Pencere çubuğu 13'tekiyle aynı: dolu başlar, boşalır; mavi, turuncu, kırmızı (dolarken "iş ilerliyor" sanılıyordu)
func _sure_ciz(kalan: float) -> void:
	var v := kalan / TIME
	hud.set_chase(tr("UI_CH16_TIME") % maxi(0, ceili(kalan)), v)
	hud._chase_bar.color = Color("7cc8ff") if v > 0.5 else (Color("ffb13b") if v > 0.25 else Color("ff5a4a"))


## Bakışı bir noktaya kare kare yaklaştırır
func _bak_adim(p: Vector3, delta: float, hiz := 9.0) -> void:
	var to := p - player.global_position
	var k := 1.0 - exp(-hiz * delta)
	player.rotation.y = lerp_angle(player.rotation.y, atan2(-to.x, -to.z), k)
	player.camera.rotation.x = lerpf(player.camera.rotation.x, atan2(to.y - player.eye_height, Vector2(to.x, to.z).length()), k)


func _don(p: Vector3, sure := 0.5) -> void:
	if Stage.fast():
		player.face(p)
		return
	var to := p - player.global_position
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "rotation:y", player.rotation.y + wrapf(atan2(-to.x, -to.z) - player.rotation.y, -PI, PI), sure)
	tw.tween_property(player.camera, "rotation:x", atan2(to.y - player.eye_height, Vector2(to.x, to.z).length()), sure)
	await tw.finished


func _bakiyor(p: Vector3, dibi: float, aci: float) -> bool:
	var d := p - player.global_position
	d.y = 0.0
	var ileri := -player.global_basis.z
	ileri.y = 0.0
	return d.length() < dibi or ileri.angle_to(d) < aci


func _process(delta: float) -> void:
	_t += delta
	_dugme_isi(delta)
	if is_instance_valid(day):
		_lutfi_isi(delta)
	if phase in ["lost", "intro", "free"]:      # açılışta ve kayıpta sahne donmaz
		if not _elde:                            # tavuğu tutan muhafız durur
			_tasi(delta)
			_koy()
		_muhafiz_bak()
		_kedi_isi(delta)
	if phase != "free":
		return
	_tavuk_isi(delta)
	if _shove.length() > 0.05:
		player.move_and_collide(_shove * delta)
		_shove = _shove.move_toward(Vector3.ZERO, delta * 22.0)
	if not _respawning:      # kapılıp fırlatılırken süre durur: bedel yalnız aşağıdaki kesinti
		_time -= delta
	_elapsed += delta
	_sure_ciz(_time)
	# Son on saniye: her saniye tik, son üçte uyarı
	var sec := int(ceil(_time))
	if sec <= 10 and sec != _tick_s and sec > 0:
		_tick_s = sec
		if sec <= 3:
			Audio.stinger("warn", -4.0)
		else:
			Audio.sfx("timer_tick", -10.0)
	var p := player.global_position
	# Muhafızlar yükle ağır adımlarla yürür: yaklaşınca duyulur (yakalanma uyarısız geliyordu)
	_step_t -= delta
	if _step_t <= 0.0 and _hal in ["yuru", "gel", "git"] and not _elde:
		_step_t = 0.42
		for g in [hasan, huseyin]:
			if p.distance_to(g.position) < 9.0:
				Audio.sfx_at("footstep_grass_%d" % randi_range(1, 4), g, -8.0)
	# Muhafızlar yakalarsa: başa (Hüseyin tavukları sever)
	if not _respawning and not _gaga_mesgul and minf(_yatay(p, hasan.position), _yatay(p, huseyin.position)) < 1.3:
		_caught += 1
		_time -= 8.6
		_respawn()
	var near_sack := (_yatay(p, YEM) < 1.1 and _bakiyor(YEM, 0.6, 0.75)) or _yiyor
	var near_remote := not near_sack and _yatay(p, REMOTE) < 1.35 and _bakiyor(REMOTE, 0.45, 0.7) and p.y < 0.35 \
			and _dugme_ic <= 0.0 and not _kedi_engel()
	if _respawning or _gaga_mesgul:
		_istem("")
	elif near_sack:
		_istem(tr("UI_PROMPT16_YE"))
	elif near_remote:
		_istem(GameState.tr_pad("UI_PROMPT16_PECK") % (3 - _pecks))
	else:
		_istem("")
	# İstem düğmenin üstüne biniyordu: bu bölümde artının epey altında durur
	hud._prompt.position.y = hud.get_viewport().get_visible_rect().size.y * 0.69
	_ye_adim(delta, near_sack)
	if phase != "free":
		return
	if (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("kick")) and not _respawning and not _gaga_mesgul:
		if near_remote:
			_peck()
		elif not near_sack:
			_gidakla()
	if _time <= 0.0:
		_time = 0.0
		_finish_fail("late")


# ================================================================ kedi

var _kedi_kit: Node3D
var _kedi_p := {}
var _kedi_otur: Node3D
## otur (yerinde), kovala, sin (pençeden önce), atla, cekil, bekci (düğmenin önünde), kac
var _kedi_hal := "otur"
var _kedi_t := 0.0
var _kedi_adim := 0.0
var _kedi_urk := 0
var _kedi_urk_t := 0.0
var _bekci_aci := 0.0
var _ogrenildi := false        # kedi bir kez gıdaklanarak kaçırıldı ya da üstünden aşıldı
var _ogretiliyor := false


func _kedi_gec(h: String, sure := 0.0) -> void:
	_kedi_hal = h
	_kedi_t = sure
	if h in ["kovala", "bekci"] and not _ogretiliyor and phase == "free":
		_ogretiliyor = true
		hud.ogret(tr("UI_OGRET16_KEDI"), func() -> bool: return phase != "free" or _ogrenildi or _pecks >= 2)


## Kedi düğmenin önünü kesiyor mu (arkasına geçen tavuk gagalar)
func _kedi_engel() -> bool:
	if _pecks != 1 or not _kedi_hal in ["bekci", "sin", "atla"]:
		return false
	var a := cat.position - REMOTE
	var b := player.global_position - REMOTE
	a.y = 0.0
	b.y = 0.0
	return a.length() < 1.4 and a.angle_to(b) < 1.2


## Düğmenin çevresinde oturur; tavuk yaklaşınca kalkar, kovalar, siner ve pençe atar. Sinerken gıdaklanan, çekilen ya da
## üstünden süzülen tavuğu ıskalar. İlk gagadan sonra düğmenin önüne geçer
func _kedi_isi(delta: float) -> void:
	var p := player.global_position
	var serbest := phase == "free" and not _respawning
	var uz := _yatay(p, cat.position)
	_kedi_t -= delta
	_kedi_urk_t -= delta
	if _kedi_urk_t <= 0.0:
		_kedi_urk = 0
	var hedef := cat.position
	var hiz := 0.0
	var otur := false
	match _kedi_hal:
		"otur":
			hedef = KEDI_YERI
			hiz = 2.6
			otur = _yatay(cat.position, KEDI_YERI) < 0.05
			if serbest and _pecks == 1:
				_kedi_gec("bekci")
			elif serbest and uz < 3.4 and _yatay(p, REMOTE) < 6.0:
				_kedi_gec("kovala")
		"kovala":
			hedef = Vector3(p.x, 0, p.z)
			hiz = 2.3
			if not serbest or _yatay(p, REMOTE) > 6.0 or uz > 4.5:
				_kedi_gec("otur")
			elif uz < 0.95 and p.y < 0.35 and not _gaga_mesgul:
				_kedi_gec("sin", 0.42)
		"sin":
			if _kedi_t <= 0.0:
				if serbest and uz < 1.3 and p.y < 0.35 and not _gaga_mesgul:
					_pence()
				else:
					_kedi_gec("cekil", 1.2)
		"cekil":
			# Oyuncudan uzak yana, açık tarafa (çadırın bezine ve masaya girmez: güney ile batı arası)
			var k := cat.position - Vector3(p.x, 0, p.z)
			var a := clampf(wrapf(atan2(k.z, k.x), -0.6, TAU - 0.6), deg_to_rad(45.0), deg_to_rad(235.0))
			hedef = REMOTE + Vector3(cos(a), 0, sin(a)) * 2.6
			hiz = 3.2
			if _kedi_t <= 0.0:
				_kedi_gec("bekci" if _pecks == 1 else "otur")
		"bekci":
			var y := p - REMOTE
			_bekci_aci = rotate_toward(_bekci_aci, atan2(y.x, y.z), 1.5 * delta)
			hedef = REMOTE + Vector3(sin(_bekci_aci), 0, cos(_bekci_aci)) * 0.5
			hiz = 3.8
			otur = _yatay(cat.position, hedef) < 0.06 and uz > 1.35
			if _pecks != 1:
				_kedi_gec("kac", 6.0)
			elif serbest and uz < 1.05 and p.y < 0.35 and _yatay(cat.position, REMOTE) < 0.9 and not _gaga_mesgul:
				_kedi_gec("sin", 0.5)
		"kac":
			hedef = KEDI_KACIS
			hiz = 4.6
			otur = _yatay(cat.position, KEDI_KACIS) < 0.05
			if _kedi_t <= 0.0:
				_kedi_gec("bekci" if _pecks == 1 else "otur")
	# Üstünden süzülen tavuk öğrenmiş demektir
	if serbest and _ogretiliyor and p.y > 0.4 and uz < 0.8:
		_ogrenildi = true
	var once := cat.position
	if hiz > 0.0:
		var d := hedef - cat.position
		d.y = 0.0
		cat.position += d.normalized() * minf(d.length(), hiz * delta)
	var gidis := cat.position - once
	var v := gidis.length() / maxf(delta, 0.001)
	if v > 0.3:
		cat.rotation.y = lerp_angle(cat.rotation.y, atan2(gidis.x, gidis.z), clampf(delta * 12.0, 0.0, 1.0))
	elif _kedi_hal in ["sin", "atla", "bekci"] or (otur and serbest and uz < 6.0):
		cat.rotation.y = lerp_angle(cat.rotation.y, atan2(p.x - cat.position.x, p.z - cat.position.z), clampf(delta * 8.0, 0.0, 1.0))
	_kedi_oynat(delta, v, otur)


## Bacak, kuyruk ve baş: adım yolun uzunluğundan; sinerken gövde alçalır, kuyruk ucu titrer
func _kedi_oynat(delta: float, v: float, otur: bool) -> void:
	var o := otur and _kedi_otur != null
	_kedi_kit.visible = not o
	if _kedi_otur:
		_kedi_otur.visible = o
	if o:
		return
	_kedi_adim = fposmod(_kedi_adim + v * delta * TAU / 0.52, TAU)
	var w := clampf(v / 1.2, 0.0, 1.0)
	var a := sin(_kedi_adim) * lerpf(0.0, 0.62, w)
	var sin_ := _kedi_hal == "sin"
	var k := clampf(delta * 14.0, 0.0, 1.0)
	_kedi_kit.position.y = lerpf(_kedi_kit.position.y, -0.07 if sin_ else 0.0, k)
	for i in 4:
		var s := 1.0 if i in [0, 3] else -1.0
		var b: Node3D = _kedi_p.get("b%d" % i)
		var d: Node3D = _kedi_p.get("d%d" % i)
		var bx := a * s
		var dx := maxf(0.0, -a * s) * (1.2 if i < 2 else -0.7)
		if sin_:
			bx = -0.75 if i < 2 else 0.55
			dx = 1.3 if i < 2 else -1.0
		elif _kedi_hal == "atla" and i == 0:
			bx = -1.5      # pençe
			dx = -0.3
		if b:
			b.rotation.x = lerpf(b.rotation.x, bx, k)
		if d:
			d.rotation.x = lerpf(d.rotation.x, dx, k)
	var ku: Node3D = _kedi_p.get("kuyruk")
	if ku:
		ku.rotation.z = sin(_t * (16.0 if sin_ else 5.0)) * (0.22 if sin_ else 0.35)
	var bo: Node3D = _kedi_p.get("boyun")
	if bo:
		bo.rotation.x = lerpf(bo.rotation.x, 0.45 if sin_ else 0.0, k)


func _pence() -> void:
	_kedi_gec("atla", 9.0)
	var p := player.global_position
	var d := Vector3(p.x - cat.position.x, 0, p.z - cat.position.z)
	var bas := cat.position
	var son := bas + d.normalized() * maxf(0.0, d.length() - 0.52)
	_don(cat.position + Vector3(0, 0.22, 0), 0.14)      # neyin vurduğu görülsün
	await _ucus(0.2, func(k: float) -> void: cat.position = bas.lerp(son, k) + Vector3(0, sin(k * PI) * 0.22, 0))
	cat.position.y = 0.0
	if phase == "free" and not _respawning:
		var away := player.global_position - cat.position
		away.y = 0.0
		_shove = away.normalized() * 9.0          # birkaç karede ~2 m geri savrulur, çite çarpınca durur
		player.shake(0.3)
		hud.bark("SPK_SINERJI", "D16_S_CAT", 1.5)
		Audio.sfx("cartoon_boing", -10.0, 0.8)     # kedinin pençesi
		Audio.sfx("chicken", -2.0, 1.3)
	_kedi_gec("cekil", 1.6)      # her pençeden sonra yerine çekilir (masaya sıkışan tavuğu durmadan pençeliyordu)


## Gıdaklayan tavuktan ürker: sinmişken hemen, kovalarken ikincide, düğmenin başında üçüncüde kaçar
func _kedi_urkut() -> void:
	if _yatay(player.global_position, cat.position) > 2.8 or not _kedi_hal in ["kovala", "sin", "bekci"]:
		return
	_kedi_urk += 1
	_kedi_urk_t = 3.0
	var geri := cat.position - player.global_position
	geri.y = 0.0
	if _pecks == 1:
		if _kedi_urk >= 3:
			_kedi_urk = 0
			_ogrenildi = true
			Audio.sfx("whoosh_fly", -14.0, 1.5)
			_kedi_gec("kac", 8.0)
			hud.set_objective(tr("UI_OBJ16_IKI"), REMOTE + Vector3(0, 0.6, 0))
		else:
			create_tween().tween_property(_kedi_kit, "position:z", 0.0, 0.25).from(-0.12)      # geri sıçrar gibi irkilir
			_kedi_gec("bekci")
	elif _kedi_hal == "sin" or _kedi_urk >= 2:
		_kedi_urk = 0
		_ogrenildi = true
		_kedi_gec("cekil", 1.6)


## Sinerji'nin gagası: kavisli, iki parçalı, burun delikli; dibinde ak tüy, altında kırmızı sakal (iki düz sarı üçgen
## arayüz oku sanılıyordu). Tek ağ, kök düğüm ve yeri eskisi gibi
func _make_beak() -> void:
	_beak = Node3D.new()
	player.camera.add_child(_beak)
	_beak.position = Vector3(0, -0.118, GAGA_Z)
	var mi := MeshInstance3D.new()
	mi.mesh = _gaga_agi()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beak.add_child(mi)


const GAGA_Z := -0.19


static func _gaga_agi() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var kemik := Color("d0913e")
	# Üst gaga: sırtı keskince, ucu aşağı kıvrık. Halka: [z, y, yarı en, üst yükseklik, alt yükseklik]
	var ust: Array = []
	for i in 15:
		var t := i / 14.0
		var e := pow(1.0 - t, 0.85)
		ust.append([-0.074 * t, 0.004 + 0.0055 * sin(t * PI * 0.85) - 0.0175 * pow(t, 2.5), 0.0138 * e + 0.0005, 0.0125 * e + 0.0005, 0.0035 * e + 0.0004])
	_gaga_boru(st, ust, kemik, Color("8a5a2a"), 0.65)
	var alt: Array = []
	for i in 9:
		var t := i / 8.0
		var e := pow(1.0 - t, 0.7)
		alt.append([-0.052 * t, -0.004 - 0.0045 * t, 0.0112 * e + 0.0003, 0.002 * e + 0.0002, 0.007 * e + 0.0003])
	_gaga_boru(st, alt, kemik.darkened(0.2), kemik.darkened(0.45))
	for sx: float in [-1.0, 1.0]:
		_gaga_top(st, Vector3(sx * 0.0083, 0.0128, -0.0165), Vector3(0.0013, 0.0012, 0.0042), Color("3a2416"))      # burun deliği
		_gaga_top(st, Vector3(sx * 0.006, -0.0175, -0.004), Vector3(0.0048, 0.0105, 0.004), Color("b3241f"))      # sakal
	# Alnın ak tüyü: düz bir kubbe, gaganın dibinde iki sıra kısa tüy (iri tutamlar peruk gibi duruyordu)
	var orta := Vector3(0, -0.004, 0.019)
	var yr := Vector3(0.019, 0.0185, 0.0225)
	_gaga_top(st, orta, yr, Color("f0eade"), Basis.IDENTITY, 26, 18)
	for sira in 2:
		var n := 15 + sira
		for i in n:
			var a := -0.35 + (PI + 0.7) * (i + 0.5 * sira) / (n - 1)
			var z := -0.0012 + 0.0046 * sira
			var k := sqrt(maxf(0.0, 1.0 - pow((z - orta.z) / yr.z, 2.0))) * 0.97
			var yat := 0.75 - 0.13 * sira
			_gaga_top(st, Vector3(cos(a) * yr.x * k, orta.y + sin(a) * yr.y * k, z), Vector3(0.0027, 0.0021, 0.0060),
				Color("f4efe3").darkened(0.05 * ((i * 3 + sira) % 4) / 3.0), Basis(Vector3.UP, -yat * cos(a)) * Basis(Vector3.RIGHT, yat * sin(a)))
	st.index()
	st.generate_normals()
	return st.commit()


static func _gaga_boru(st: SurfaceTool, h: Array, ust: Color, uc: Color, sirt := 0.0) -> void:
	const N := 18
	var nk := func(j: int, i: int) -> Vector3:
		var r: Array = h[j]
		var a := TAU * (i % N) / N
		var y := sin(a) * float(r[4])
		if sin(a) > 0.0:
			y = float(r[3]) * lerpf(sin(a), pow(1.0 - absf(cos(a)), 0.8), sirt)
		return Vector3(cos(a) * float(r[2]), float(r[1]) + y, r[0])
	for j in h.size() - 1:
		var c0 := ust.lerp(uc, pow(float(j) / (h.size() - 1), 1.6))
		var c1 := ust.lerp(uc, pow(float(j + 1) / (h.size() - 1), 1.6))
		for i in N:
			for q: Array in [[j, i, c0], [j + 1, i, c1], [j + 1, i + 1, c1], [j, i, c0], [j + 1, i + 1, c1], [j, i + 1, c0]]:
				st.set_color(q[2])
				st.add_vertex(nk.call(q[0], q[1]))


static func _gaga_top(st: SurfaceTool, c: Vector3, r: Vector3, renk: Color, don := Basis.IDENTITY, n := 8, m := 6) -> void:
	var nk := func(j: int, i: int) -> Vector3:
		var v := PI * j / m
		var a := TAU * (i % n) / n
		return c + don * (Vector3(sin(v) * cos(a), sin(v) * sin(a), cos(v)) * r)
	for j in m:
		for i in n:
			for q: Array in [[j, i], [j, i + 1], [j + 1, i + 1], [j, i], [j + 1, i + 1], [j + 1, i]]:
				st.set_color(renk)
				st.add_vertex(nk.call(q[0], q[1]))


## Tek gaga vuruşu: baş iner kalkar, gaga uzanır
func _gaga_vur() -> void:
	var tw := create_tween()
	tw.tween_property(player, "eye_height", player.eye_rest - 0.05, 0.07)
	tw.tween_property(player, "eye_height", player.eye_rest, 0.13)
	if _beak:
		var bt := create_tween()
		bt.tween_property(_beak, "position:z", GAGA_Z - 0.05, 0.07)
		bt.tween_property(_beak, "position:z", GAGA_Z, 0.13)


## Düğmeyi gagalar: tavuk düğmenin başına sokulur, bakış düğmeye iner, gaganın ucu değdiği an düğme göçer
func _peck() -> void:
	if phase != "free" or _gaga_mesgul or _dugme_ic > 0.0 or _pecks >= 3:
		return
	_gaga_mesgul = true
	_istem("")
	player.frozen = true
	player.velocity = Vector3.ZERO
	var dugme := REMOTE + Vector3(0, 0.085, 0.05)
	var y := player.global_position - dugme
	y.y = 0.0
	var yer := dugme + (y.normalized() if y.length() > 0.05 else Vector3(-0.8, 0, 0.6)) * 0.15
	yer.y = player.global_position.y
	var bas := player.global_position
	var sure := 0.03 if Stage.fast() else clampf(bas.distance_to(yer) / 3.6, 0.1, 0.3)
	await _ucus(sure, func(k: float) -> void:
		player.global_position = bas.lerp(yer, smoothstep(0.0, 1.0, k))
		_bak_adim(dugme, get_process_delta_time(), 16.0))
	player.face(dugme)
	_gaga_vur()
	await _ucus(0.07, func(_k: float) -> void: pass)
	_pecks += 1
	Audio.sfx("chicken", -6.0, 1.2)
	Audio.sfx("pick_tap", -8.0, 1.6)            # gaga plastiğe değer
	var rt := create_tween()
	rt.tween_property(_red, "scale:y", 0.3, 0.05)
	if _pecks == 1:
		rt.tween_property(_red, "scale:y", 1.0, 0.18)
	await _ucus(0.03 if Stage.fast() else 0.3, func(_k: float) -> void: pass)
	_gaga_mesgul = false
	if phase != "free":
		return
	match _pecks:
		1:
			player.frozen = false
			_gaga_bir()
		2:
			player.frozen = false
			_gaga_iki()
		_:
			_win()


## Kumanda öter: Lütfi ile muhafızlar dönüp bakar, kedi gelip düğmenin önüne oturur
func _gaga_bir() -> void:
	Audio.sfx_at("radio_beep", remote, 0.0)
	_lutfi_t = 3.0
	_hal = "bak"
	_hal_t = 2.0
	_girdap_ac(0.6)
	var y := player.global_position - REMOTE
	_bekci_aci = atan2(y.x, y.z)
	_kedi_urk = 0
	_kedi_gec("bekci")
	hud.set_objective(tr("UI_OBJ16_KEDI"), cat, 0.5)


## Düğme takılır, muhafızlar kumandaya yürür: çıkınca onlar varmadan bir kez daha
func _gaga_iki() -> void:
	Audio.sfx_at("radio_beep", remote, 0.0, 0.8)
	_dugme_ic = DUGME_SURE
	_lutfi_t = 5.0
	_girdap_ac(0.75)
	_kumandaya_gel()
	hud.set_objective(tr("UI_OBJ16_GEL"), REMOTE + Vector3(0, 0.6, 0))
	_muhafiz_sozu()


## Muhafızların tavuk sözleri sırayla: 1-2 Hasan ("Hüseyin, tavuk kaçıyor!"), 3 Hüseyin ("...Hasan"). Söyleyeni döndürür
var _soz_n := 0


func _muhafiz_sozu() -> Tasiyan:
	_soz_n = mini(_soz_n + 1, 3)
	hud.bark("SPK_HUSEYIN" if _soz_n == 3 else "SPK_HASAN", "D16_G_CATCH_%d" % _soz_n, 2.5)
	return huseyin if _soz_n == 3 else hasan


## Yakalanınca: sözü söyleyen muhafız boştaki eliyle uzanır, çırpınan tavuğu havada kapar, yüzüne kaldırıp bakar, kolunu
## savurup geldiği yere fırlatır (tavuk kendi kendine havalanıyor, tutan el görünmüyordu). Yük omuzda kalır.
func _respawn() -> void:
	_respawning = true
	_elde = true
	player.frozen = true
	player.velocity = Vector3.ZERO
	player.gravity_on = false
	_shove = Vector3.ZERO
	_yiyor = false
	_istem("")
	var g := _muhafiz_sozu()      # söz tavuk daha yerdeyken başlar
	Audio.sfx("chicken", -4.0)
	var on := Vector3(sin(_yaw), 0, cos(_yaw))
	var bos := Vector3(-on.z, 0, on.x)      # boştaki kolun yanı (yükün öbür tarafı)
	var kok := g.global_position
	var yuz := func() -> Vector3: return kok + Vector3(0, 1.6, 0)
	var alt := kok + on * 0.52 + bos * 0.34
	var bas := player.global_position
	bas.y = 0.0
	# Yerde ayağının dibine doğru kaçışır; bacakların içinden değil çevresinden (kamera kaftanın içine giriyordu)
	var r0 := maxf(0.62, _yatay(bas, kok))
	var a0 := atan2(bas.x - kok.x, bas.z - kok.z)
	var r1 := _yatay(alt, kok)
	var a1 := wrapf(atan2(alt.x - kok.x, alt.z - kok.z) - a0, -PI, PI)
	var kos := 0.02 if Stage.fast() else clampf((absf(a1) * 0.7 + absf(r0 - r1)) / 3.4, 0.12, 0.6)
	await _ucus(kos, func(k: float) -> void:
		var r := lerpf(r0, r1, k)
		player.global_position = Vector3(kok.x + sin(a0 + a1 * k) * r, absf(sin(k * 9.0)) * 0.05, kok.z + cos(a0 + a1 * k) * r)
		g._uzan_hedef = alt + Vector3(0, 0.75, 0)
		g._uzan_w = smoothstep(0.0, 1.0, k) * 0.7
		_bak_adim(yuz.call(), get_process_delta_time(), 10.0))
	# Çırpınıp sıçrar, el altından kapar
	var kap := alt + Vector3(0, 0.56, 0)
	await _ucus(0.3, func(k: float) -> void:
		player.global_position = alt.lerp(kap, sin(k * PI * 0.5))
		g._uzan_w = lerpf(0.7, 1.0, k)
		_ele_koy(g, on)
		_bak_adim(yuz.call(), get_process_delta_time(), 14.0))
	Audio.sfx("cloth", -8.0, 1.3)
	var ust := kok + on * 0.56 + bos * 0.1 + Vector3(0, 1.22, 0)
	await _ucus(0.4, func(k: float) -> void:
		player.global_position = kap.lerp(ust, smoothstep(0.0, 1.0, k))
		_ele_koy(g, on)
		_bak_adim(yuz.call(), get_process_delta_time(), 14.0))
	await _ucus(1.1, func(k: float) -> void:
		player.global_position = ust + Vector3(0, sin(k * 22.0) * 0.02, 0)
		player.camera.rotation.z = sin(k * 26.0) * 0.06
		_ele_koy(g, on)
		_bak_adim(yuz.call(), get_process_delta_time(), 14.0))
	# Kol geriye gerilir, savurur
	var gergin := kok + on * 0.3 + bos * 0.55 + Vector3(0, 0.72, 0)
	var cik := kok + on * 0.72 + bos * 0.42 + Vector3(0, 1.45, 0)
	await _ucus(0.26, func(k: float) -> void:
		player.global_position = ust.lerp(gergin, smoothstep(0.0, 1.0, k))
		_ele_koy(g, on))
	Audio.sfx("whoosh_fly", -8.0, 1.2)
	Audio.sfx("chicken", -2.0, 1.25)
	await _ucus(0.13, func(k: float) -> void:
		player.global_position = gergin.lerp(cik, k)
		_ele_koy(g, on))
	create_tween().tween_property(g, "_uzan_w", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	_elde = false
	if _hal == "bak":
		_hal = "yuru"
	elif _hal in ["gel", "bekle"]:
		_donus_yolu()
	var son := START + Vector3(0, 0.1, 0)
	await _ucus(1.35, func(k: float) -> void:
		player.global_position = cik.lerp(son, k) + Vector3(0, sin(k * PI) * 3.4, 0)
		player.camera.rotation.z = sin(k * 34.0) * 0.12 * (1.0 - k)
		if int(k * 9.0) != _kanat:
			_kanat = int(k * 9.0)
			Audio.sfx("cloth", -10.0, 1.7))
	player.camera.rotation.z = 0.0
	player.global_position = son
	player.gravity_on = true
	player.shake(0.4)
	Audio.sfx("land_thud", -8.0, 1.4)
	if phase == "free":
		player.frozen = false
	_respawning = false


## Tutan el tavuğun karnının altında
func _ele_koy(g: Tasiyan, on: Vector3) -> void:
	g._uzan_hedef = player.global_position + Vector3(0, player.eye_height - 0.17, 0) - on * 0.06


var _elde := false        # muhafız tavuğu tutuyor: devriye o an durur
var _kanat := -1
var _bakan_t := 0.0


func _ucus(sn: float, adim: Callable) -> void:
	var u := 0.0
	while u < sn and is_inside_tree():
		await get_tree().process_frame
		if get_tree().paused:
			continue
		u += get_process_delta_time()
		adim.call(clampf(u / sn, 0.0, 1.0))


## Boşta E: gıdaklar (gagası oynar); yakındakiler dönüp bakar, kedi ürker
var _gidak_t := 0.0


func _gidakla() -> void:
	if _t - _gidak_t < 0.3:
		return
	_gidak_t = _t
	Audio.sfx("chicken", -5.0, randf_range(0.95, 1.25))
	if _beak:
		var bt := create_tween()
		bt.tween_property(_beak, "position:y", -0.106, 0.06)
		bt.tween_property(_beak, "position:y", -0.118, 0.1)
	_bakan_t = 0.0
	_kedi_urkut()


## Tavuğun kendi işleri: havada Boşluk basılıyken kanat çırpıp süzülür; yanından geçtiği insanlar ona bakar, kimi güler
func _tavuk_isi(delta: float) -> void:
	if not player.is_on_floor() and Input.is_action_pressed("jump") and player.velocity.y < -0.9 and not _respawning:
		player.velocity.y = -0.9
		var k := int(_t * 7.0)
		if k != _kanat:
			_kanat = k
			Audio.sfx("cloth", -14.0, 1.8)
	_bakan_t -= delta
	if _bakan_t > 0.0:
		return
	_bakan_t = 1.0
	for n in get_tree().get_nodes_in_group("persons"):
		var p := n as Person
		if p == null or p == tolga_npc or p == day.lutfi or p in _kapici or not p.is_visible_in_tree():
			continue
		var d := p.global_position.distance_to(player.global_position)
		if d < 5.0 and p.look_target != player:
			p.set_meta("eski_bakis", p.look_target)
			p.look_target = player
			if randf() < 0.5:
				p.emote("laugh" if randf() < 0.6 else "surprise")
		elif d > 7.0 and p.look_target == player:
			var e = p.get_meta("eski_bakis", null)
			p.look_target = e if is_instance_valid(e) else null


func _eat() -> void:
	# Otomatik denemenin kısa yolu: yığını bir solukta bitirir (oyuncu basılı tutarak yer: _ye_adim)
	player.frozen = true
	player.face(YEM + Vector3(0, 0.05, 0))
	_yedi = 1.0
	_yem_ciz()
	_finish_fail("leb")


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH16_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH16_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	player.global_position = START + Vector3(0, 0.1, 0)
	player.face(REMOTE + Vector3(0, 0.2, 0))
	if player.hand:
		player.hand.visible = false
	player.show_remote(false)
	_make_beak()
	_capture_mouse()
	_t = 0.0
	await hud.fade_to(0.0, 1.0)
	await hud.say("SPK_SINERJI", "D16_S_01")
	# "Kırmızı ışığa bakar": ışık 28 m ötede, 8 cm'lik düğme; bakış oraya gider
	var ara := _ara_kamera()
	await hud.say("SPK_SINERJI", "D16_S_02")
	_ara_birak(ara)
	hud.marker_in_cinematic = true
	hud.set_objective(tr("UI_OBJ16_2"), REMOTE + Vector3(0, 0.6, 0))
	phase = "free"
	player.frozen = false
	if GameState.autotest:
		await _auto()
	while _outcome == "":
		await get_tree().process_frame
	await _end_chapter()


## Düğmeye bakan kısa ara kamera: yavaşça sokulur. Hızlı denemede yok (null)
func _ara_kamera(bas := Vector3(-0.45, 0.75, 1.9), son := Vector3(-0.2, 0.36, 0.85), sure := 3.2) -> Camera3D:
	if Stage.fast():
		return null
	var k := Camera3D.new()
	k.fov = 42.0
	k.near = 0.05
	k.cull_mask = player.camera.cull_mask
	k.attributes = player.camera.attributes
	k.environment = player.camera.environment
	add_child(k)
	var bak := REMOTE + Vector3(0, 0.12, 0)
	k.look_at_from_position(REMOTE + bas, bak)
	k.make_current()
	var tw := k.create_tween()
	tw.tween_method(func(u: float) -> void: k.look_at_from_position(REMOTE + bas.lerp(son, u), bak), 0.0, 1.0, sure).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return k


func _ara_birak(k: Camera3D) -> void:
	if k == null:
		return
	player.camera.make_current()
	k.queue_free()


func _win() -> void:
	if phase != "free":
		return
	phase = "won"
	player.frozen = true
	_istem("")
	hud._place_prompt()
	hud.set_chase("", 0.0)
	hud.set_objective("")
	Audio.sfx("radio_beep", 0.0)
	Audio.stinger("victory")
	await _omuzdan_cek()
	await hud.fade_to(0.9, 0.2, Color.WHITE)
	Audio.sfx("machine_jump", 0.0)
	tolga_npc.visible = false
	for t in _tutamak:
		t.visible = false
	remote.visible = false                    # kumanda da Tolga'yla gitti
	_girdap.visible = false
	_girdap.set_process(false)
	_huzme.visible = false
	for g: Tasiyan in [hasan, huseyin]:
		# Omuzdaki yük gitti: taşıma pozu çözülür (boş omza tutunuyorlardı)
		g.remove_meta("shoulder_load")
		g.remove_meta("no_turn")
		g.rig.activity = ""
	# Sinerji de gitti: kamera artık tavuk gözü değil, olanı uzaktan gören biri
	if _beak:
		_beak.visible = false
	player.eye_height = Player.EYE
	player.eye_rest = Player.EYE
	player.step_voice = ""
	player.speed_mult = 1.0
	player.camera.fov = float(GameState.settings.get("fov", 72.0))
	# İki muhafızı açık bir yerden, yan yana gör
	var mid := (hasan.global_position + huseyin.global_position) * 0.5
	player.global_position = _goz_yeri(mid)
	player.face(mid + Vector3(0, 1.5, 0))
	hasan.look_target = huseyin
	huseyin.look_target = hasan
	await hud.fade_to(0.0, 0.6, Color.WHITE)
	await hud.say("SPK_HASAN", "D16_H_GONE")
	if GameState._item_variant("_HUCUBE"):
		GameState.flags["cube_one_face"] = true         # bir yüzünü 7'den beri çözmüştü (müzedeki küp de öyle)
		huseyin.rig.hold_item(Handover.item_model("cube"), false, false)    # "Küp bende ama": elinde
	await hud.say("SPK_HUSEYIN", "D16_HU_GONE")
	await hud.fade_to(0.9, 0.2, Color.WHITE)
	hud.marker_in_cinematic = false
	await hud.card([[tr("UI_CH16_WIN"), 30, Color("2a2a30")], [tr("UI_CH16_WIN_SUB3"), 18, Color(0.16, 0.16, 0.2, 0.85)]], 3.0)
	hud.clear_card()
	await _garage_epilogue()
	GameState.flags["tolga_fate"] = "T1"
	GameState.flags["sinerji_2026"] = true
	GameState.chapter_outcomes[13] = "13.6"
	_outcome = "16.1"


## Üçüncü gaganın ödülü: kumandanın üstünde pencere açılır, tavuk çırpınıp havalanır, bakışı omuzdaki Tolga'ya döner;
## Tolga omuzdan ışığa karışıp pencereye süzülür
func _omuzdan_cek() -> void:
	_girdap.ac(0.8)
	if Stage.fast():
		return
	Audio.sfx("cloth", -8.0, 1.7)
	create_tween().tween_property(player, "eye_height", 0.95, 0.6).set_trans(Tween.TRANS_SINE)
	await _ucus(0.55, func(_k: float) -> void: _bak_adim(_girdap.global_position, get_process_delta_time(), 7.0))
	var t0 := tolga_npc.global_transform
	var orta := t0 * Vector3(0, 0.9, 0)
	var isik := PencereIsik.new()
	isik.boy = 1.7
	add_child(isik)
	isik.global_position = orta
	isik.ac(0.45)
	var uzak := orta.distance_to(player.global_position)
	create_tween().tween_property(player.camera, "fov", clampf(72.0 * 7.0 / maxf(uzak, 1.0), 26.0, player.camera.fov), 0.5).set_trans(Tween.TRANS_SINE)
	await _ucus(0.65, func(_k: float) -> void:
		var y := player.camera.global_position - isik.global_position
		isik.rotation.y = atan2(y.x, y.z)
		_bak_adim(orta, get_process_delta_time(), 9.0))
	Audio.sfx("whoosh_fly", -4.0, 0.8)
	for g: Tasiyan in [hasan, huseyin]:
		g.emote("surprise")
	var son := _girdap.global_position
	await _ucus(0.8, func(k: float) -> void:
		var e := k * k
		var c := orta.lerp(son, e) + Vector3(0, sin(k * PI) * 0.9, 0)
		var b := t0.basis.rotated(Vector3.UP, e * 5.0).scaled(Vector3.ONE * lerpf(1.0, 0.06, e))
		tolga_npc.global_transform = Transform3D(b, c - b * Vector3(0, 0.9, 0))
		isik.global_position = c
		isik.scale = Vector3.ONE * lerpf(1.0, 0.4, e)
		_bak_adim(c, get_process_delta_time(), 12.0))
	isik.queue_free()


## Muhafızları gören boş bir yer: göz ile iki baş arasında katı ya da kişi yok (kumandanın yanında çadır ve masa var)
func _goz_yeri(mid: Vector3) -> Vector3:
	var uzay := get_world_3d().direct_space_state
	var kure := PhysicsShapeQueryParameters3D.new()
	var sf := SphereShape3D.new()
	sf.radius = 0.4
	kure.shape = sf
	kure.collision_mask = 1
	kure.exclude = [player.get_rid()]
	for r: float in [3.4, 2.9, 4.0]:
		for sapma: float in [0.0, 0.3, -0.3, 0.6, -0.6]:
			for yan: float in [-1.0, 1.0]:
				var a := _yaw + yan * PI * 0.5 + sapma
				var y := mid + Vector3(sin(a), 0, cos(a)) * r
				kure.transform = Transform3D(Basis.IDENTITY, y + Vector3(0, 1.0, 0))
				if not uzay.intersect_shape(kure, 1).is_empty():
					continue
				var acik := true
				for h: Vector3 in [hasan.global_position, huseyin.global_position]:
					var q := PhysicsRayQueryParameters3D.create(y + Vector3(0, Player.EYE, 0), h + Vector3(0, 1.5, 0), 1, [player.get_rid()])
					if not uzay.intersect_ray(q).is_empty():
						acik = false
				for n in get_tree().get_nodes_in_group("persons"):
					var k := n as Node3D
					if k == null or k == tolga_npc or not k.is_visible_in_tree():
						continue
					var en := Geometry3D.get_closest_point_to_segment(k.global_position, y, mid)
					if en.distance_to(k.global_position) < 0.7:
						acik = false
				if acik:
					return y + Vector3(0, 0.05, 0)
	return mid - Vector3(cos(_yaw), 0, -sin(_yaw)) * 3.4 + Vector3(0, 0.05, 0)


## 13.1'deki garaj dönüşü, bu kez yanında tavukla (16.1'den sonra doğrudan 14'e geçiliyordu)
func _garage_epilogue() -> void:
	hud.set_fade(1.0, Color.WHITE)
	for c in get_children():
		if c is Node3D and c != player:
			c.queue_free()
	await get_tree().process_frame
	GameState.kurulum_perdesi_ac(scene_file_path, "garaj", false)      # beyaz kararma altında: yalnız nabız
	var garage := Garage.new()
	add_child(garage)
	garage.spin = 1.0
	garage.panel_screen.text = "----"
	garage.gidenler_rafta_yok()
	if GameState.chapter_outcomes.get(8, "") == "8.3":
		preload("res://scripts/level/delil_rafi.gd").garaja(garage)      # "Üç etiket hâlâ üstünde"
	Audio.music("garage", 1.0)
	Audio.ambience("fluorescent")
	Audio.step_surface = "stone"
	player.global_position = Garage.PLATFORM_POS.lerp(Garage.SPAWN_POS, 0.4) + Vector3(0, 0.05, 0)
	var hk := Hikmet.new()
	hk.position = Garage.SPAWN_POS + Vector3(0, 0, -0.3)
	hk.look_target = player
	add_child(hk)
	var hen := Chicken.new()
	hen.position = Vector3(0.95, 0.0, -0.45)      # Tolga'yla birlikte döndü: arkasında, daha görünmüyor
	add_child(hen)
	player.face(hk.global_position + Vector3(0, 1.4, 0))
	# Artık Tolga: HUD, fes ve elde kumanda (yeni oyuncu nesnesinde kumanda "çıkarılmamış" sayılıyordu: telefon tutuluyordu)
	hud.set_cinematic(false)
	hud.set_fez(GameState.flags.get("fez", true))
	if player.hand:
		player.hand.visible = true
	player.show_remote(true)
	player.select_item(0)
	GameState.kurulum_perdesi_kapat()
	await hud.fade_to(0.0, 1.2, Color.WHITE)
	create_tween().tween_property(garage, "spin", 0.0, 2.0)
	# Sözler 13'teki gibi oyuncu gezerken akar (baştan sona donuktu)
	var ayak := Vector3(0.72, 0.0, 1.5)
	var soz: Array = [["SPK_HIKMET", "D13_H_BACK_1" if GameState.flags.get("has_kaftan", false) else "D13_H_BACK_1_NOKAFTAN"]]
	if GameState.chapter_outcomes.get(8, "") == "8.3":
		soz.append_array([func() -> void:
				hk.look_target = garage.panel_node
				_don(garage.panel_node.global_position + Vector3(-0.45, 0.95, 0.0), 0.7),
			["SPK_HIKMET", "D13_H_BACK_DEPOT"]])      # makineye el konmuştu: garaja nasıl döndüğü (13'teki gibi)
	soz.append_array([
		func() -> void:
			# Bir tavuk yürüyüp Hikmet'in ayağının dibinde durur: ikisi de ona bakar
			Audio.sfx("chicken", -6.0)
			_tavuk_yuru(hen, ayak)
			hk.look_target = hen
			_don(ayak + Vector3(0, 0.5, 0), 0.6),
		["SPK_HIKMET", "D16_H_SINERJI"], ["SPK_TOLGA", "D16_T_SINERJI"]])
	await YururSoz.oyna(hud, player, soz, hk)
	if "chickpeas" in GameState.bag:      # çanta kimliği chickpeas ("leblebi" hiç eşleşmiyordu, ödül oynamıyordu)
		# Cebinde leblebi varsa bir tane yere bırakır: Sinerji gagalar (ödül; ordugâhta çuvala dalmamıştı)
		player.frozen = true
		player.velocity = Vector3.ZERO
		await _don(hen.global_position + Vector3(0, 0.3, 0), 0.35)
		player.hand_gesture("show")
		var pea := Node3D.new()
		Props.ball(pea, 0.025, Vector3.ZERO, Color("e8d0a0"), Vector3.ONE, 5)
		add_child(pea)
		pea.global_position = player.camera.global_transform * Vector3(0.05, -0.2, -0.5)
		var drop := hen.global_position + Vector3(-0.15, 0.03, -0.2)
		Handover.audit_distance(player, pea.global_position, drop)
		var pt := create_tween()
		pt.tween_property(pea, "global_position", drop, 0.05 if Stage.fast() else 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await pt.finished
		hen.peck()
		Audio.sfx("chicken", -8.0, 1.2)
		Audio.sfx("chop", -14.0, 1.8)
		await get_tree().create_timer(0.05 if Stage.fast() else 0.8, false).timeout
		pea.queue_free()
	hen.follow = player      # artık peşinde
	hk.look_target = player
	await YururSoz.oyna(hud, player, [["SPK_HIKMET", "D13_H_BACK_3"]], hk)
	player.frozen = true
	player.velocity = Vector3.ZERO
	await hud.fade_to(1.0, 0.8)


func _tavuk_yuru(h: Chicken, hedef: Vector3) -> void:
	var d := hedef - h.position
	d.y = 0.0
	h.rotation.y = atan2(d.x, d.z)
	create_tween().tween_property(h, "position", hedef, 0.05 if Stage.fast() else d.length() / 1.5)


func _finish_fail(why: String) -> void:
	if phase != "free":
		return
	phase = "lost"
	player.frozen = true
	hud.set_prompt("")
	hud.set_chase("", 0.0)
	hud.set_objective("")
	Audio.music("", 1.2)                # tavuk müziği susar: kayıp
	hud._place_prompt()
	if why == "leb":
		await hud.say("SPK_SINERJI", "D16_S_LEB")
	# Kayıp görünür: bakış düğmeye gider, ışık orada söner, pencere kapanır
	var ara := _ara_kamera(Vector3(-0.3, 0.45, 1.15), Vector3(-0.2, 0.36, 0.85), 1.4)
	if ara:
		await get_tree().create_timer(0.9, false).timeout
	_red_dead = true                    # "Kırmızı ışık söner"
	_dugme_ic = 0.0
	_girdap.kapan(0.5)
	Audio.sfx("machine_jump", -10.0)
	if why == "leb":
		if ara:
			await get_tree().create_timer(1.0, false).timeout
		await hud.fade_to(1.0, 0.6)
		_ara_birak(ara)
		await hud.card([[tr("UI_CH16_LEB"), 28, Color("f2e6c9")]], 2.4)
	else:
		await hud.say("SPK_SINERJI", "D16_S_LATE")
		await hud.fade_to(1.0, 0.4)
		_ara_birak(ara)
	hud.clear_card()
	GameState.flags["tolga_fate"] = "T2"
	GameState.chapter_outcomes[13] = "13.2"
	_outcome = "16.2"


func _auto() -> void:
	match GameState.autotest_variant:
		"leb":
			player.global_position = SACK + Vector3(0.8, 0.1, 0)
			await get_tree().process_frame
			_eat()
		"late":
			_time = 0.05
		_:
			for n in 3:
				await _oto_gaga(n + 1)


## Botun gagası: oyuncunun yaptığını yapar (kediyi gıdaklayarak kaçırır, takılan düğmenin çıkmasını bekler)
func _oto_gaga(n: int) -> void:
	while _pecks < n and phase == "free":
		if not _respawning and not _gaga_mesgul:
			player.global_position = REMOTE + Vector3(-0.55, 0.05, 0.45)
			player.face(REMOTE + Vector3(0, 0.1, 0.05))
			if _kedi_engel():
				_gidakla()
				await get_tree().create_timer(0.4, false).timeout
			elif _dugme_ic <= 0.0:
				_peck()
		await get_tree().process_frame


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	if is_instance_valid(_beak):
		_beak.visible = false
	GameState.set_outcome(16, _outcome)
	GameState.set_outcome(13, GameState.chapter_outcomes[13])
	await hud.fade_to(1.0, 0.8)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=16 -> 14 outcome=%s" % _outcome)
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file("res://scenes/chapter14.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter14.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW16_TITLE")
	c.nodes = [
		{"id": "drop", "key": "FLOW16_DROP", "pos": Vector2(0.5, 0.16)},
		{"id": "16.1", "key": "FLOW_16_1", "pos": Vector2(0.28, 0.46), "outcome": true},
		{"id": "16.2", "key": "FLOW_16_2B", "pos": Vector2(0.72, 0.46), "outcome": true},
	]
	c.edges = [["drop", "16.1"], ["drop", "16.2"]]
	c.taken["drop"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH16_STATS") % [_pecks, _caught, int(_elapsed)],
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW16_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "16.1", "leb": "16.2", "late": "16.2"}[v]
	var want13 := "13.6" if expected == "16.1" else "13.2"
	var ok: bool = _outcome == expected and GameState.chapter_outcomes.get(13, "") == want13
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s" % [expected, _outcome])
	print("AUTOTEST %s chapter=16 variant=%s outcome=%s ch13=%s pecks=%d" % ["PASS" if ok else "FAIL", v, _outcome,
		GameState.chapter_outcomes.get(13, ""), _pecks])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	await get_tree().create_timer(0.6, false).timeout
	if player.hand:
		player.hand.visible = false
	_mid = Vector3(0.55, 0, 4.0)
	_koy()
	player.global_position = Vector3(-5.0, 0.1, 7.5)
	player.face(hasan.global_position + Vector3(1.0, 1.4, 0))
	hud.set_objective(tr("UI_OBJ16_2"), REMOTE + Vector3(0, 0.6, 0))
	_sure_ciz(64.0)
	hud.bark("SPK_SINERJI", "D16_S_02", 30.0)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join("c16_01_gidak.png"))
	print("shot: c16_01_gidak.png")
	# Yakından: omuzda taşınan Tolga (yandan)
	hud._sub_box.visible = false
	var mid := (hasan.global_position + huseyin.global_position) * 0.5
	for v in [["c16_02_carry.png", Vector3(3.2, 0.1, 0.4)], ["c16_03_carry.png", Vector3(-1.6, 0.1, 3.0)]]:
		player.global_position = mid + v[1]
		player.face(mid + Vector3(0, 1.3, 0))
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(v[0]))
		print("shot: ", v[0])
	get_tree().quit()
