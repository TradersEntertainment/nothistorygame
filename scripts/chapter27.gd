extends Node3D
## Bölüm 27 — Ahitname (Tolga · 1 Haziran 1453, Galata). Kuşatmanın son sayfası ve Büro'da kapanış.
##
## Şehir düştükten üç gün sonra Galata: Ceneviz'in surlu kasabası kapılarını açmıştır, rıhtımda gemiye yetişmeye
## çalışanlar var. Tolga kararsız üç tanıdıkla konuşur (şarapçı Spinola, noter, balıkçı; Bölüm 10G'den): "kal" ya da
## "git" der. Tavsiye tarihi değiştirmez, sayfanın notunu değiştirir. Sonra kule meydanında Zağanos Paşa
## Sultan'ın Galata'ya verdiği ahitnameyi okur (tarihteki şartlar: mal ve can güvencesi, kiliseler kalır ama çan
## çalınmaz, haraç, serbest ticaret, gidenler dönerse malları iade, kendi kethüdaları). Tespit karesi: ahitname,
## paşa ve podesta Lomellino aynı karede. Ardından Büro'da kuşatma dosyası kapanır (eskiden Bölüm 26'nın sonuydu).
##   27.1 Kalanlar (en az iki kişiye "kal" dendi) · 27.2 Gidenler
## Bizans yolunda Bölüm 19'un brigantin kaptanı iskelenin dibinde Morosini'den yer bekler: Tolga'nın oyunu hatırlar.
## "Dönelim" dendiyse o da kalır (kalanlara sayılır: Saçaktaki Çocuk'a yeni bir yol), "kurtulalım" dendiyse gider.
## Osmanlı yolunda Bölüm 33o'nun Cenevizli tüccarı (Boğazkesen'de gümrükten geçen gemi) da rıhtımdadır: Tolga şarabını
## almadıysa (toll_gift "refuse") ahitnameye güvenip kalır (kalanlara sayılır), aldıysa Sakız'a gider.
##   --autotest[=leave|isidore|brig|brig_flee|toll|toll_take]   (varsayılan: 27.1)

const Esya := preload("res://scripts/level/buro_esya.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Toren := preload("res://scripts/level/toren.gd")
const KapiNobeti := preload("res://scripts/level/kapi_nobeti.gd")
const Serbest := preload("res://scripts/ui/serbest_soz.gd")
const SPEAKERS := {"wine": "SPK_WINE", "notary": "SPK_NOTARY", "fishmonger": "SPK_FISHMONGER", "captain": "SPK_CAPTAIN",
	"double": "SPK_DOUBLE"}
const UNDECIDED := ["wine", "notary", "fishmonger"]
const KEY := {"wine": "W", "notary": "NT", "fishmonger": "F"}
## Tören: kulenin önündeki meydan
const CER := Vector3(8.0, 0.0, -50.8)

var galata: Galata
var extra: Node3D                 # rıhtım kalabalığı ve tören (Büro'ya geçerken birlikte silinir)
var bureau: Bureau
var player: Player
var hud: Hud
var phase := "intro"
var _outcome := ""
var _busy := false
var _advised: Dictionary = {}     # id -> "stay" / "go"
var stayed := 0
var stayed_undecided := 0      # yalnız üç kararsızdan kalanlar (sayaç "x/3"; kaptan ve tüccar ayrıca kalanlara sayılır)
var zaganos: Person
var podesta: Person
var scroll: Node3D
var cam: TespitCam
var _teslim_kisi: Person
var _photo := ""
## Bölüm 26'da Sultan'ın tezkiresiyle (ya da lağımcıbaşı Kasım'ın sözüyle) esir kafilesinden çıkarılan Isidoros:
## gemi kuyruğunda, sade bir cüppeyle
var isidore: Person
var _isidore_queued := false        # rıhtım Büro'ya geçerken silinir: rapor bu bayrağa bakar
var _isidore_thanked := false
## Bölüm 19'un kaptanı (brig_vote varsa): iskelenin dibinde
var brig: Person
var _brig_talked := false
var _brig_stays := false
## Bölüm 33o'nun Cenevizli tüccarı (toll_gift varsa): iskelenin öbür yanında
var genoese: Person
var _genoese_talked := false
var _genoese_stays := false


## Gemi sırasındaki bir kişi: yükü yerdeyse yuk (kaldırınca elinde), konuşulabiliyorsa id
class Sirada extends RefCounted:
	var p: Person
	var yuk: Node3D
	var tur := "sack"
	var id := ""
	var yuruyor := false


## Son kare: ahitname havada tutulurken, paşa ile podestanın yüzü de vizörün içindeyken ve masanın önünden çekilir. (Yalnız masadaki
## kâğıda bakılıyordu: arkadan, dibinden, podestasız kare de sayılıyordu)
class UcluKare extends TespitCam:
	var yuzler: Array[Node3D] = []
	var hazir := Callable()

	func _aim() -> int:
		var a := super._aim()
		if a != 2 or not hazir.is_valid() or not bool(hazir.call()):
			return 0
		var vs := player.camera.get_viewport().get_visible_rect().size
		var g := minf(vs.y * 0.66, vs.x * 0.7)
		var r := Rect2((vs - Vector2(g, g * 0.74)) * 0.5 - Vector2(0, vs.y * 0.05), Vector2(g, g * 0.74))      # TespitCam._draw'daki çerçeve
		for y: Node3D in yuzler:
			if not is_instance_valid(y):
				return 0
			var b := y.global_position + Vector3(0, 1.62, 0)
			if player.camera.is_position_behind(b) or not r.has_point(player.camera.unproject_position(b)):
				return 0
		return 2


func _ready() -> void:
	GameState.snapshot(27)
	if GameState.autotest and GameState.autotest_variant == "isidore":
		GameState.flags["isidore_freed"] = true
	if GameState.autotest and GameState.autotest_variant.begins_with("brig"):
		GameState.flags["brig_vote"] = 1 if GameState.autotest_variant == "brig_flee" else 0
		GameState.flags["brig_tezkire"] = GameState.autotest_variant == "brig"
	if GameState.autotest and GameState.autotest_variant.begins_with("toll"):
		# 33o: beşinci kalem bulundu; şarap reddedildi (toll) ya da alındı (toll_take)
		GameState.flags["siege_side"] = "O"
		GameState.flags["toll_hidden"] = true
		GameState.flags["toll_gift"] = "take" if GameState.autotest_variant == "toll_take" else "refuse"
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	preload("res://scripts/player/sikisma.gd").kur(player)      # kaya ile direk arasında kilitli kalınıyordu
	player.interacted.connect(_on_interact)
	player.focus_changed.connect(_on_focus)
	hud.chain_done.connect(func():      # yolda söylenen söz bitince, bakılan kişinin istemi kendiliğinden gelir
		if phase in ["free", "walk"] and not _busy and not player.frozen:
			_on_focus(player.focus_id))
	player.frozen = true
	hud.set_fez(false)
	hud.set_signal(0)
	galata = Galata.new()
	add_child(galata)
	extra = Node3D.new()
	add_child(extra)
	_dress_galata()
	_build_ceremony()
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


## Tanıdık yüzler yalnız 10G'de (Tolga Galata'da o pazarlıkları yapmıştı): diğer rotalarda ilk kez görür.
func _known_galata() -> bool:
	return str(GameState.chapter_outcomes.get(10, "")).begins_with("10G")


## Kuyrukta ve meydanda aynı adam yan yana duruyordu (üç tek modelden seçiliyordu). [model tipi, kaçıncı çeşit, renk tonu]
const KUYRUK := [["ceneviz_tuccar", 0, 5], ["biz_kadin", 0, 0], ["latin_halk", 0, 0], ["biz_erkek", 1, 0], ["biz_kadin", 1, 2],
	["latin_halk", 1, 3], ["biz_erkek", 2, 1], ["biz_kadin", 2, 0]]
## Masanın çevresindeki üç ileri gelen: adsız yüzler (rıhtımda konuşulan noterin, şarapçının ve kaptanın ikiziydiler)
const ILERI := [["latin_halk", 1, 5], ["biz_erkek", 2, 4], ["latin_halk", 0, 4]]
const HALK := [["latin_halk", 0, 0], ["biz_kadin", 0, 3], ["biz_erkek", 0, 0], ["venedik_denizci", 0, 0], ["hamal", 0, 0],
	["biz_kadin", 1, 0], ["latin_halk", 0, 6], ["biz_erkek", 1, 5], ["latin_halk", 1, 2], ["biz_kadin", 2, 2]]


static func _cesit(p: Node3D, q: Array) -> void:
	p.set_meta("gderi_tip", q[0])
	var t: int = int(q[2]) * 7
	while t % 6 != int(q[1]):      # tiplerde 1, 2 ya da 3 aday var: 6'ya kalan hepsinde istenen adayı verir; t / 7 renk tonudur
		t += 1
	p.set_meta("gderi_tohum", t)


## 10G'nin Galata'sı, üç gün sonrası: Sultan'ın burundaki görüntüsü, çocuk ve pazarlık yok; rıhtımda gemiye
## sıra bekleyenler, bohçalar, sandıklar.
func _dress_galata() -> void:
	galata.fatih.visible = false
	# Öğle vakti iskele meşalesi yanmaz: direk ve bez kalır, alev ile ışığı söner
	for l: Variant in galata.lights:
		if l is Light3D:
			(l as Light3D).visible = false
	galata.lights.clear()
	var ms: Vector3 = Galata.GANGWAY + Vector3(-2.2, 0, -0.4)
	for m: MeshInstance3D in galata.find_children("*", "MeshInstance3D", true, false):
		if (m.mesh == Flame.flame_mesh() or m.mesh == Flame.glow_mesh()) and Vector2(m.global_position.x - ms.x, m.global_position.z - ms.z).length() < 0.6:
			m.visible = false
	for n in galata.get_children():
		if n is Soldier and (n as Node3D).global_position.distance_to(Galata.FATIH_POINT) < 4.0:
			n.visible = false
		elif n.is_in_group("cat_owner") or n is Cat:      # sahibi yokken kedi teslim edilemiyordu, peşte kalıyordu
			n.queue_free()
	# Kimlikle aranır: düğüm adında ':' '_' olur, adla hiç bulunmuyordu (boş kaldırımda "Konuş: Marco" çıkıyor, 1 Haziran'da
	# şarap ve barut pazarlığı oynanıyordu)
	for n in galata.get_children():
		if String(n.get_meta("interact_id", "")) in ["npc:kid", "mg:haggle_wine", "mg:haggle_double"]:
			n.queue_free()
	_yeni_duzen()
	for id in galata.npcs:
		(galata.npcs[id] as Person).look_target = player
	# Gemiye sıra: iskeleye doğru bohçalı, sandıklı bir kuyruk
	var cols := [Color("7a5a3a"), Color("5a6a4a"), Color("4a5a7a"), Color("6a2a3a"), Color("8a6a4a"), Color("3a4a5a"), Color("6a5a3a"), Color("5a3a4a")]
	for k in 8:
		var i := 7 - k      # baştan sona
		# Kuyruğun beşincisi: tezkireyle kurtarılan Isidoros (Bölüm 26), kırmızısız, ak sakallı
		var isi: bool = i == 4 and GameState.flags.get("isidore_freed", false)
		var spec := {"coat": cols[i], "pants": Color("3a3a3a"), "hat": ["plume", "none", "none", "plume"][i % 4],
			"skirt": i % 3 == 1, "mustache": i % 2 == 0, "hair": [Color("3a2a1e"), Color("5a3a1e"), Color("6a6a6a")][i % 3], "n": 60 + i}
		if isi:
			spec = {"coat": Color("5a4a3c"), "robe": Color("5a4a3c"), "pants": Color("3a3028"), "beard": true, "hair": Color("e8e8e8"),
				"hat": "none", "skin": Color("e8c0a0"), "face": "cardinal", "n": 64}
		var p := Person.new(spec)
		p.set_meta("gderi_tip", "" if isi else ("biz_kadin" if spec.get("skirt", false) else ("ceneviz_tuccar" if spec["hat"] == "plume" else "latin_halk")))      # G25b: kadro modeli tipi
		if not isi:
			if Esya.acik():
				_cesit(p, KUYRUK[i])
			p.set_meta("no_talk", true)
			p.set_meta("no_chat", true)
		# Isidoros sıranın yanında, bohçasının başında bekler: konuşulana dek ötekiler önünden geçip biner
		p.position = Vector3(11.5, 0, -2.45) if isi else _kuyruk_yer(_kuyruk.size())
		p.rotation.y = PI / 2.0      # yüzü iskeleye (kuyruk kaptana sırtını dönmüştü)
		extra.add_child(p)
		if isi:
			preload("res://scripts/npc/cuppe_soluk.gd").tak(p)      # "kırmızısız": kadro modeli al kardinal cüppesiyle geliyordu
			isidore = p
			_isidore_queued = true
			p.set_meta("spk", "SPK_ISIDORE")
			p.look_target = player
			Props.interactable(extra, "isidore", Vector3(1.2, 2.0, 1.2), p.position + Vector3(0, 1.0, 0))
		var s := Sirada.new()
		s.p = p
		s.tur = "crate" if i % 3 == 0 else "sack"
		if isi:
			_isi_sira = s
		else:
			_kuyruk.append(s)
		# "Herkes bohçasını sırtlamış": yarısının yükü elinde, ötekilerin ayağının dibinde (hepsininki yerdeydi)
		if k in [1, 2, 4, 6, 7] and not isi:
			p.carry(s.tur)
			continue
		s.yuk = Node3D.new()
		extra.add_child(s.yuk)
		s.yuk.position = p.position + Vector3(0.1 - (i % 2) * 0.25, 0, 0.66 if not isi else -0.62)
		if s.tur == "crate":
			Mutfak.sandik(s.yuk, Vector3.ZERO, Vector3(0.5, 0.34, 0.36), 6.0 - i * 5.0)
		else:
			Mutfak.cuval(s.yuk, Vector3.ZERO, Vector3(0.46, 0.46, 0.46), i * 40.0, [Color(0.95, 0.88, 0.74), Color(0.78, 0.7, 0.66), Color(0.7, 0.74, 0.7)][i % 3])
	# Balıkçının tezgâhının yanında karısının bağladığı bohçalar
	for q: Array in [[Vector3(1.62, 0, 0.62), 0.5, 20.0], [Vector3(1.98, 0, 0.98), 0.42, 95.0], [Vector3(1.55, 0, 1.12), 0.38, 160.0]]:
		Mutfak.cuval(extra, Galata.FISH + (q[0] as Vector3), Vector3.ONE * float(q[1]), q[2], [Color(0.78, 0.7, 0.66), Color(0.95, 0.88, 0.74), Color(0.7, 0.74, 0.7)][int(q[2]) % 3])
	# Brigantinin kaptanı (Bölüm 19 oynandıysa): iskelenin dibinde, sandıkların sokak tarafında sırasını bekler
	if GameState.flags.has("brig_vote"):
		# 19'daki sarık kılıktı; Galata'da Venedikli kaptan başlığıyla (Morosini'nin tüylü şapkasından ayrı)
		brig = Person.new({"coat": Color("2a3a6a"), "pants": Color("2a2226"), "hat": "berretta", "beard": true, "mustache": true,
			"skin": Color("dcae88"), "hair": Color("3a2a1e"), "n": 71,
			"face": {"nose": "long", "brow": 1.2, "beard": "short", "head": Vector3(1.0, 1.05, 1.0)}})
		brig.set_meta("spk", "SPK_BRIG")
		brig.position = Galata.GANGWAY + Vector3(-0.1, 0, -2.9)
		brig.rotation.y = PI
		extra.add_child(brig)
		brig.look_target = player
		Props.interactable(extra, "brig", Vector3(1.2, 2.0, 1.2), brig.position + Vector3(0, 1.0, 0))
	# Boğazkesen'in Cenevizli tüccarı (Bölüm 33o oynandıysa): kaptanın sokak tarafında, defteri koltuğunun altında
	if GameState.flags.has("toll_gift"):
		genoese = Person.new({"coat": Color("2f4a6a"), "pants": Color("2a2226"), "hat": "berretta", "mustache": true, "beard": true,
			"skin": Color("e0b08a"), "n": 72})
		genoese.set_meta("spk", "SPK_GENOESE")
		if Esya.acik():      # konuşmacı etiketi zırhlı Ceneviz askerine bağlıydı: tüccar miğferle şarap konuşuyordu
			_cesit(genoese, ["ceneviz_tuccar", 0, 3])
		genoese.position = Galata.GANGWAY + Vector3(1.3, 0, -3.6)
		genoese.rotation.y = PI
		extra.add_child(genoese)
		genoese.look_target = player
		if EsyaModel.acik() and EsyaModel.var_mi("esya_sehzade_defteri"):
			genoese.tuck(EsyaModel.kur("esya_sehzade_defteri", AABB(Vector3(-0.095, -0.03, -0.135), Vector3(0.19, 0.06, 0.27)),
				{"e": [Vector3(0, 0, 1), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "y": "merkez"}))
		Props.interactable(extra, "genoese", Vector3(1.2, 2.0, 1.2), genoese.position + Vector3(0, 1.0, 0))
	# İskelenin dibinde yüklenmeyi bekleyen sandıklar ve dürülmüş halılar
	# (kuyruk eskiden sandıkların ve fıçıların içinden geçiyordu: yük iskelenin öbür yanında, kuyruğun yolu açık)
	for k in 5:
		Mutfak.sandik(extra, Galata.GANGWAY + Vector3(2.0 + (k % 3) * 0.92 + (k / 3) * 0.42, (k / 3) * 0.55, -0.7), Vector3(0.86, 0.55, 0.6), [3.0, -5.0, 2.0, -4.0, 6.0][k], Color(0.8, 0.7, 0.58), k < 3)
	var hali := preload("res://scripts/level/hasir_model.gd")
	for k in 3:
		var hr: Node3D = hali.rulo(1.6, 0.16, 61 + k)
		extra.add_child(hr)
		hr.position = Galata.GANGWAY + Vector3(3.0, [0.16, 0.16, 0.43][k], -1.75 - [0.0, 0.34, 0.17][k])
	Mutfak.kati(extra, Vector3(1.6, 0.6, 0.7), Galata.GANGWAY + Vector3(3.0, 0.3, -1.92))


## Kasaba kapılarını açtı: iki uçta kanatlar açık, ağzında ikişer yeniçeri; geçmek isteyeni mızrakla çevirirler. Venedik gemisinin
## sancağı inik, iskelede geçişe göz yuman iki nöbetçi
func _yeni_duzen() -> void:
	for sgn: float in [-1.0, 1.0]:
		galata.kapi_ac(sgn)
		var kn := KapiNobeti.kur(extra, player, {"yer": Vector3(sgn * 44.0, 0, -13.0), "yon": Vector3(-sgn, 0, 0), "ara": 1.5, "yarim": 2.6})
		kn.set("soz", func(_kez: int, kim: Person) -> void:
			if phase in ["free", "walk"]:
				kim.emote("point")
				hud.bark("SPK_JANISSARY", "CL_BARK_J_QUARTER", 4.0))
	var sn := galata.find_child("VenedikSancagi", true, false) as Node3D
	if sn:
		sn.visible = false
	for q: Array in [[Vector3(-3.4, 0, -4.2), 0.35, Color("b3262d")], [Vector3(4.9, 0, -2.6), -0.9, Color("9e2a2a")]]:
		var j := Person.new({"coat": q[2], "pants": Color("2f4a63"), "hat": "bork", "mustache": true, "beard": q[1] < 0.0, "skin": Color("d9a47a")})
		for m: String in ["no_talk", "no_chat", "no_rally", "armed"]:
			j.set_meta(m, true)
		j.position = Galata.GANGWAY + (q[0] as Vector3)
		j.position.y = 0.0
		j.rotation.y = q[1]
		j.ready.connect(func(): j.equip("spear"), CONNECT_ONE_SHOT)
		extra.add_child(j)


## Gemi sırası: baştaki kişi iskelenin dibinde (x 15,25), arkası 1,25 m arayla batıya uzar
var _kuyruk: Array[Sirada] = []
var _isi_sira: Sirada
var _binecek := 0
var _hepsi := false          # üç öğüt de verildi: sıradakilerin hepsi biner, sonradan gelen de
var _biniyor := false
var _binen := 0

static func _kuyruk_yer(k: int) -> Vector3:
	return Vector3(15.25 - k * 1.25, 0, -1.4 + posmod(7 - k, 2) * 0.35)


func _yuru(p: Person, y: Vector3, hiz := 1.35) -> void:
	if Stage.fast():
		await Stage.approach(p, y, 0.0, hiz)
	else:
		await Walker.go(p, y, hiz).arrived


## Yerdeki yükünü eğilip kaldırır
func _yuku_al(s: Sirada) -> void:
	var y := s.yuk
	s.yuk = null
	if is_instance_valid(y):
		if not Stage.fast():
			Stage.face(s.p, y.global_position)
			s.p.set_activity("lean_down")
			await get_tree().create_timer(0.55, false).timeout
		if is_instance_valid(y):
			y.queue_free()
	if is_instance_valid(s.p) and s.p.activity != "carry":
		s.p.carry(s.tur)


## Sıradaki yerine yürür; o yürürken sıra kaydıysa yeni yerine sürer (kişi başına tek yürüyüş)
func _yerine(s: Sirada) -> void:
	if s.yuruyor:
		return
	s.yuruyor = true
	for deneme in 8:
		if not is_inside_tree() or not is_instance_valid(s.p) or not s.p.is_inside_tree():
			return
		var k := _kuyruk.find(s)
		if k < 0:
			break
		var y := _kuyruk_yer(k)
		if Vector2(s.p.position.x - y.x, s.p.position.z - y.z).length() < 0.4:
			break
		await _yuku_al(s)
		await _yuru(s.p, y)
	s.yuruyor = false
	if is_instance_valid(s.p) and _kuyruk.has(s):
		s.p.rotation.y = PI / 2.0


## Baştan n kişi gemiye biner, arkadakiler ilerler. (Sekiz kişi bölüm boyunca kıpırdamıyor, gemiye kimse binmiyordu)
func _bindir(n: int) -> void:
	_binecek += n
	if _biniyor:
		return
	_biniyor = true
	while not _kuyruk.is_empty() and (_hepsi or _binecek > 0):
		var s := _kuyruk[0]
		if s.yuruyor:
			await get_tree().process_frame
			if not is_inside_tree():
				return
			continue
		_binecek = maxi(0, _binecek - 1)
		_kuyruk.erase(s)
		_gemiye(s)
		await get_tree().create_timer(1.3, false).timeout
		if galata == null:
			return
		for o in _kuyruk:
			_yerine(o)
		await get_tree().create_timer(1.6, false).timeout
		if galata == null:
			return
	_binecek = 0
	_biniyor = false
	if phase != "walk" or _busy or GameState.autotest:
		return
	_on_focus(player.focus_id)      # kaptana bakan oyuncuda istem kendiliğinden gelir
	# Son yolcu bindi, "yer kalmadı" şimdi doğru: yakındaki oyuncuya kaptan kendisi söyler (söz neredeyse hiç duyulmuyordu)
	var k: Person = galata.npcs["captain"]
	if not _kaptan_dedi and _kuyruk.is_empty() and player.global_position.distance_to(k.global_position) < 8.0 and not hud.chain_busy() and not hud.line_open:
		_kaptan_dedi = true
		k.look_target = player
		hud.say_chain([[SPEAKERS["captain"], "D27_C_1"]])


var _kaptan_dedi := false

## İskele tahtasının ve güvertenin yüksekliği
static func _tahta_y(_x: float, z: float) -> float:
	return lerpf(0.05, 1.84, clampf((z - 0.25) / 5.2, 0.0, 1.0)) if z < 5.5 else 1.25


## Güvertede durulacak yerler: uzaktan yakına dolar, sonra gelen öncekinin içinden geçmez
const GUVERTE := [Vector2(26.2, 7.6), Vector2(25.2, 6.4), Vector2(24.2, 7.8), Vector2(23.2, 6.3), Vector2(22.2, 7.8), Vector2(13.2, 7.7), Vector2(21.3, 6.3),
	Vector2(14.0, 6.4), Vector2(14.8, 7.8), Vector2(15.5, 6.4), Vector2(19.2, 7.9), Vector2(18.4, 7.9), Vector2(17.6, 7.9), Vector2(16.4, 7.9)]

func _gemiye(s: Sirada) -> void:
	var p := s.p
	var kaptan: Person = galata.npcs["captain"]
	kaptan.look_target = p
	kaptan.emote("nod")
	await _yuku_al(s)
	if not is_instance_valid(p) or galata == null:
		return
	p.look_target = null
	for n in p.get_children():      # güvertedekiyle konuşulmaz
		if n.has_meta("interact_id"):
			n.queue_free()
	await _yuru(p, Vector3(16.6, 0, -0.95), 1.5)
	if not is_instance_valid(p) or galata == null:
		return
	kaptan.look_target = player
	var y: Vector2 = GUVERTE[mini(_binen, GUVERTE.size() - 1)]
	_binen += 1
	for q: Vector3 in [Vector3(17.0, 0, 0.3), Vector3(17.0, 0, 6.3), Vector3(y.x, 0, 6.3), Vector3(y.x, 0, y.y)]:
		await Stage.approach(p, q, 0.0, 1.5, Vector3.ZERO, _tahta_y)
		if not is_instance_valid(p) or not p.is_inside_tree():
			return
	p.face_toward(Vector3(17.0 + (y.x - 17.0) * 0.5, 0, -8.0))      # kalan kıyıya bakar


## "Gidin" denen: tezgâhını toplayıp örter, yükünü alır, gemi kuyruğunun sonuna girer; sıra gelince biner. Tezgâhtaki sözünü
## ("Mürekkep hazır") kuyrukta söylemesin diye konuşma alanı kalkar, yanına gelene başını eğer. Kaptan ile Cenevizli konuşulur kalır.
func _kuyruga(p: Person, id: String) -> void:
	for kok: Node in [galata, extra]:
		for n in kok.get_children():
			if String(n.get_meta("interact_id", "")) == id and n is Node3D:
				if id in UNDECIDED:
					n.queue_free()
				else:
					n.reparent(p)
					(n as Node3D).position = Vector3(0, (n as Node3D).position.y, 0)
	p.look_target = null
	p.set_activity("")
	p.untuck_free()
	var s := Sirada.new()
	s.p = p
	s.id = id
	s.tur = "sack" if id in ["fishmonger", "brig"] else "crate"
	s.yuruyor = true
	if id in UNDECIDED:
		await _tezgah_topla(p, id)
		if galata == null or not is_instance_valid(p):
			return
		_selam(p)
	p.carry(s.tur)
	if id in UNDECIDED:      # tezgâhın arkasından önüne dolanır
		var yuz := 1.0 if p.position.z < -5.0 else -1.0
		await Stage.approach(p, p.position + Vector3(1.95, 0, 2.7 * yuz), 0.0, 1.5)
	if galata == null or not is_instance_valid(p):
		return
	_kuyruk.append(s)
	s.yuruyor = false
	await _yerine(s)
	if _hepsi and galata != null:
		_bindir(0)


## Kuyruktaki tanıdık, yanına gelene bir kez başını eğer
func _selam(p: Person) -> void:
	while is_instance_valid(p) and p.is_inside_tree() and p.position.y < 0.3:
		if not Stage.fast() and p.position.z > -4.0 and p.global_position.distance_to(player.global_position) < 3.0:
			p.look_target = player
			await p.emote("nod")
			if is_instance_valid(p):
				p.look_target = null
			return
		await get_tree().create_timer(0.3, false).timeout


## Tezgâhın üstünün ortası (dünya) ve satıcının yüzü (+1 kuleye sırtı dönük)
func _tezgah(id: String) -> Vector3:
	var t: Vector3 = {"wine": Galata.WINE, "notary": Galata.NOTARY, "fishmonger": Galata.FISH}[id]
	return t + Vector3(0, 0.9, -0.9 if t.z < -5.0 else 0.9)


func _tezgah_topla(p: Person, id: String) -> void:
	var o := _tezgah(id)
	if not Stage.fast():
		Stage.face(p, o)
		p.set_activity("lean_down")
		await get_tree().create_timer(0.7, false).timeout
		if galata == null or not is_instance_valid(p):
			return
	for n in galata.get_children():
		var d := n as Node3D
		if d != null and not d is Person and not d.has_meta("interact_id") and absf(d.position.x - o.x) < 1.3 and absf(d.position.z - o.z) < 0.5 \
				and d.position.y > 0.85 and d.position.y < 1.4:
			d.visible = false
	var bez := Node3D.new()
	extra.add_child(bez)
	bez.position = o + Vector3(0, 0.085 if id == "fishmonger" else 0.03, 0)      # balıklar ve kalas uçları bezi delmesin
	Mutfak.ortu(bez, Vector3.ZERO, Vector2(2.42, 1.0), {"wine": Color("8a7a62"), "notary": Color("7d8086"), "fishmonger": Color("a89a7c")}[id], 31)
	if not Stage.fast():
		var yan := signf(p.position.z - o.z)      # satıcının önünden karşıya serilir
		bez.scale.z = 0.05
		bez.position.z = o.z + yan * 0.4
		var tw := bez.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		tw.tween_property(bez, "scale:z", 1.0, 0.8)
		tw.tween_property(bez, "position:z", o.z, 0.8)
		await tw.finished
		if is_instance_valid(p):
			p.set_activity("")


## "Kalın" denen işine döner: şarapçı etiket, noter yeni defterin ilk sayfasını yazar, balıkçı balığını ayıklar (üçü de aynı duruşta
## kalıyordu)
func _ise_basla(p: Person, id: String) -> void:
	p.look_target = null
	Stage.face(p, _tezgah(id))
	if Stage.fast():
		return
	if id == "fishmonger":
		p.give_tool("knife")
		return
	if id == "wine":
		var o := _tezgah(id)
		for k in 3:
			Mutfak.esya(extra, "esya/el/esya_not_yapragi", o + Vector3(-0.12 + k * 0.16, 0.004 + 0.002 * k, -0.28), Vector3(0.1, 0.006, 0.14), 80.0 + k * 13.0, {"e": Mutfak.YATIK})
	while is_instance_valid(p) and p.is_inside_tree():
		if not _busy and not p.talking and phase in ["free", "walk"] and p.look_target == null:
			await p.emote("write")
		if not is_inside_tree():
			return
		await get_tree().create_timer(1.6, false).timeout


## Kule meydanı: masa, üstünde açılmış ahitname (Rumca metin, üstte tuğra, altta kırmızı mühür), paşa, podesta,
## iki yanda yeniçeri, karşıda Ceneviz ileri gelenleri ve halk.
func _build_ceremony() -> void:
	# Meydanın zemini Galata sahnesinin kaldırımı dışında, dünyadan gelir; yavaş makinede oyuncu buraya ışınlandığında
	# o parça henüz katılaşmamış olabiliyordu (WARN_VOID_TELEPORT). Görünen zeminin hizasında görünmez, kalıcı bir taban
	var floor := Props.solid(extra, Vector3(24.0, 0.4, 22.0), CER + Vector3(0, -0.2, 4.0), Color(0, 0, 0, 0))
	floor.get_child(0).visible = false
	floor.set_meta("ground", true)
	# Öğle güneşi: alçak ikindi ışığında evlerin gölgesi masanın ve paşanın üstündeydi, güneş boş kule duvarına vuruyordu
	for n in galata.get_children():
		if n is DirectionalLight3D:
			(n as DirectionalLight3D).rotation_degrees = Vector3(-57, -34, 0)
	# Tören masası: çatma ayaklı kalın masa, üstünde yanlardan sarkan kırmızı örtü (içi dolu tahta bloktu)
	var table := Props.solid(extra, Vector3(1.6, 0.8, 0.8), CER + Vector3(0, 0.4, -0.6), Color("5a3a22"))
	table.name = "CerTable"
	table.get_child(0).visible = false
	var tm: Vector3 = CER + Vector3(0, 0, -0.6)
	var ay: Array = []
	for sx: float in [-0.66, 0.66]:
		for sz: float in [-0.28, 0.28]:
			ay.append([tm + Vector3(sx, 0, sz), tm + Vector3(sx, 0.74, sz), 0.045])
		ay.append([tm + Vector3(sx, 0.16, -0.28), tm + Vector3(sx, 0.16, 0.28), 0.028])
	ay.append([tm + Vector3(-0.66, 0.16, 0), tm + Vector3(0.66, 0.16, 0), 0.028])
	Mutfak.direkler(extra, ay, Color("5a3a22"), 27)
	var tk: Array = []
	for k in 4:
		tk.append([Vector3(1.6, 0.05, 0.198), tm + Vector3(0, 0.765, -0.3 + k * 0.2), Color("6a4428").darkened(0.05 * (k % 2))])
	Mutfak.kalaslar(extra, tk)
	var ort := Mutfak.masa_ortusu(extra, tm + Vector3(0, 0.795, 0), Vector2(1.6, 0.8), 0.34, Color("8a2228"), Color("c9a24a"))
	ort.name = "CerOrtu"
	scroll = Node3D.new()
	scroll.position = CER + Vector3(0, 0.84, -0.6)
	extra.add_child(scroll)
	if Esya.acik():
		Esya.ahidname(scroll, 0.52, 0.72)
	else:
		Props.box(scroll, Vector3(0.62, 0.012, 0.86), Vector3.ZERO, Color("efe3c2"), Vector3(0, 8, 0))
		Props.cyl(scroll, 0.035, 0.66, Vector3(0, 0.03, -0.44), Color("e0d2ae"), Vector3(0, 0, 90), 8)
		Props.cyl(scroll, 0.035, 0.66, Vector3(0, 0.03, 0.44), Color("e0d2ae"), Vector3(0, 0, 90), 8)
		for k in 9:
			Props.box(scroll, Vector3(0.44 - (k % 3) * 0.05, 0.002, 0.018), Vector3(0.0, 0.008, -0.22 + k * 0.055), Color("3a3028"), Vector3(0, 8, 0))
		Props.ball(scroll, 0.07, Vector3(0.0, 0.01, -0.33), Color("c9a24a"), Vector3(1.6, 0.1, 1.0), 8)      # tuğra
		var seal := Props.cyl(scroll, 0.05, 0.02, Vector3(0.12, 0.012, 0.36), Color("a8201a"), Vector3.ZERO, 10)
		seal.material_override = Props.mat(Color("a8201a"), 0.2, false, "", false)
	zaganos = Person.new({"coat": Color("2f4a6a"), "pants": Color("2a2a30"), "hat": "turban", "beard": true, "mustache": true, "robe": Color("2f4a6a"),
		"skin": Color("d9a07a"), "face": {"nose": "hook", "brow": 1.3, "brow_tilt": 8.0, "beard": "short", "head": Vector3(0.98, 1.08, 0.98)}})
	zaganos.set_meta("spk", "SPK_ZAGANOS")
	zaganos.set_meta("afar", true)      # meydanda ilan okur (resmî tören: meydana dönük, bilerek uzakta)
	zaganos.position = CER + Vector3(-0.15, 0, -1.52)      # kâğıdın başında (yandaydı, elleri boştu)
	extra.add_child(zaganos)
	podesta = Person.new({"coat": Color("6a1a2a"), "pants": Color("2a2a30"), "hat": "none", "beard": true, "hair": Color("8a8a8a"),
		"robe": Color("6a1a2a"), "skin": Color("e8c0a0"), "n": 91})
	podesta.set_meta("spk", "SPK_PODESTA")
	podesta.set_meta("afar", true)      # paşaya cevap verir (tören)
	podesta.position = CER + Vector3(0.72, 0, -1.30)      # paşanın yanında, yüzü kareye (masanın ucunda oyuncuya yandan duruyordu)
	extra.add_child(podesta)
	# Zağanos yüzünü meydana, podesta paşaya döner
	zaganos.look_at_from_position(zaganos.position, CER + Vector3(0, 0, 8), Vector3.UP)
	zaganos.rotate_y(PI)
	podesta.look_at_from_position(podesta.position, podesta.position + Vector3(-0.62, 0, 1.0), Vector3.UP)
	podesta.rotate_y(PI)
	for t: Person in [zaganos, podesta]:
		t.set_meta("no_chat", true)      # törende ayaküstü sohbete dalıp birbirlerine dönüyorlardı: kâğıt meydana yan kalıyordu
	# Paşanın iki yanında börklü yeniçeriler (ikisi mızraklı nöbetçi). Dördü aynı pozda ikişer ikişer duruyordu
	Toren.askerler(extra, CER)
	Toren.zemin(extra, CER)
	Toren.giydir(galata, Galata.TOWER)
	Toren.sokak(extra, Galata.TOWER)
	Toren.masa(extra, CER + Vector3(0, 0.80, -0.6))
	# Ceneviz ileri gelenleri ve meydandaki halk: yerlerini ve işlerini Toren.halk verir
	var ileri: Array = []
	for i in 3:
		var e := Person.new({"coat": [Color("3a3a5a"), Color("5a4a2a"), Color("2a4a3a")][i], "pants": Color("2a2a30"), "hat": "plume",
			"beard": i != 1, "hair": Color("6a6a6a"), "robe": [Color("3a3a5a"), Color("5a4a2a"), Color("2a4a3a")][i], "n": 95 + i})
		e.set_meta("gderi_tip", "ceneviz_tuccar")      # G25b: kadro modeli tipi
		if Esya.acik():
			_cesit(e, ILERI[i])
		e.set_meta("no_talk", true)
		e.set_meta("no_chat", true)
		extra.add_child(e)
		ileri.append(e)
	var halk: Array = []
	for i in 10:
		var c := Person.new({"coat": Galata.GAL_PEOPLE[i % 6]["coat"], "pants": Color("3a3a3a"), "skirt": i % 4 == 1,
			"mustache": i % 2 == 0, "hat": ["none", "plume", "none", "none", "plume"][i % 5], "n": 120 + i})
		c.set_meta("gderi_tip", "biz_kadin" if i % 4 == 1 else ("ceneviz_tuccar" if i % 5 in [1, 4] else "latin_halk"))      # G25b: kadro modeli tipi
		if Esya.acik():
			_cesit(c, HALK[i])
		c.set_meta("no_talk", true)
		c.set_meta("no_chat", true)
		extra.add_child(c)
		halk.append(c)
	# İki yanda toplanır, ortada oyuncunun durduğu yere doğru bir koridor kalır
	# Fermana eğilen yok: kâğıdın üstünü örtüyordu. O ileri gelen masanın önünde, yanda durup dinler
	var bos := Node3D.new()
	extra.add_child(bos)
	Toren.halk(extra, CER, [bos, ileri[1], ileri[2]], halk, 0.80)
	Toren._bak(ileri[0], CER + Vector3(-1.95, 0, 0.35), CER + Vector3(-0.1, 0, -1.4))
	Toren._poz(ileri[0], "hands_behind")
	# Meydan kıpırdar (yayma P2: ahitname okunurken herkes dimdik ve kımıltısızdı): aralıklı jest, baş uzatma, fısıldaşma
	Crowd.idle_vary(halk, {"emotes": ["nod", "whisper", "shrug", "cross_self", "nod"]})
	_davulcu_kur()


## Kulenin dibinde davulcu: meydana çağrı onun yerinden gelir, tören başlayınca susar (yönsüz dört vuruş duyuluyor, davulcu yoktu)
var _davul: DrumBeat
var _davul_ses: AudioStreamPlayer3D
var _davul_son := -1

func _davulcu_kur() -> void:
	var d := Person.new({"coat": Color("8a2b22"), "pants": Color("2f3f6a"), "hat": "turban", "mustache": true, "n": 151})
	d.set_meta("gderi_tip", "osm_azap")
	d.set_meta("no_talk", true)
	d.set_meta("no_chat", true)
	extra.add_child(d)
	Toren._bak(d, CER + Vector3(-3.95, 0, -2.35), CER + Vector3(-1.5, 0, 9.0))
	_davul = DrumBeat.attach(d, Color("c8a070"), false)
	_davul.set_process(false)
	_davul_ses = AudioStreamPlayer3D.new()
	_davul_ses.stream = Audio._load(Audio.SFX_DIR + "drum_boom.ogg", false)
	_davul_ses.pitch_scale = 0.8
	_davul_ses.unit_size = 14.0
	_davul_ses.max_distance = 130.0
	_davul_ses.max_polyphony = 3
	_davul_ses.bus = "SFX"
	d.add_child(_davul_ses)


func _davul_cal(ac: bool) -> void:
	if is_instance_valid(_davul):
		_davul.set_process(ac)


func _process(_delta: float) -> void:
	if not is_instance_valid(_davul) or not _davul.is_processing() or _davul._dum_done == _davul_son:
		return
	_davul_son = _davul._dum_done
	if _davul_son >= 0:
		_davul_ses.volume_db = -13.0 if hud.line_open else -4.0      # söz sürerken kısık
		_davul_ses.play()


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH27_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH27_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	player.global_position = Galata.SPAWN + Vector3(0, 0.1, 0)
	player.face(Galata.GANGWAY + Vector3(0, 1.6, 0))
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı)
	_capture_mouse()
	if not Stage.fast():      # son iki yolcu yüküyle oyuncunun önünden geçip sıraya girer
		_batidan(_kuyruk[-2], Vector3(-16.6, 0, -4.9))
		_batidan(_kuyruk[-1], Vector3(-17.7, 0, -4.2))
	await hud.fade_to(0.0, 1.0)
	# Osmanlı yolunda 31o (aynı gün öğlen Ayasofya) bundan önce oynandı: açılış ona bağlanır
	var lines: Array = [["SPK_NIHAT", "D27O_N_01" if Siege.side() == "O" and Siege._plays(31) else "D27_N_01"],
		["SPK_TOLGA", "D27_T_01" if _known_galata() else "D27_T_01_NEW"],
		["SPK_NIHAT", "D27_N_02" if _known_galata() else "D27_N_02_NEW"]]
	if isidore:
		lines.append(["SPK_NIHAT", "D27_N_ISI"])         # gemi kuyruğunda tanıdık bir ak sakal
	if brig:
		lines.append(["SPK_NIHAT", "D27_N_BRIG"])        # yirmi gün aynı güvertede olunan kaptan
	if genoese:
		lines.append(["SPK_NIHAT", "D27_N_GENOESE"])     # Boğazkesen'in gümrüğünden geçen tüccar
	# İlk söz durarak dinlenir, gerisi rıhtımda yürürken: şarapçının yanına varıldığında sohbet açıktır (hedef ekrandayken yanında
	# on beş saniye istemsiz bekleniyordu)
	if not GameState.autotest:
		await hud.say(lines[0][0], lines[0][1])
		lines.pop_front()
	phase = "free"
	Lore.scatter(self, "27")
	player.frozen = false
	_update_objective()
	hud.say_chain(lines)
	while hud.chain_busy():
		await get_tree().process_frame
	_on_focus(player.focus_id)
	if GameState.autotest:
		for id in UNDECIDED:
			await _talk(id)
		await _talk("double")
		if isidore:
			# Oyuncu gibi: kuyruğun sokak tarafından yanına gidip konuşur
			player.global_position = isidore.global_position + Vector3(0, 0.05, -1.6)
			await _talk("isidore")
		if brig:
			player.global_position = brig.global_position + Vector3(0, 0.05, -1.6)
			await _talk("brig")
		if genoese:
			player.global_position = genoese.global_position + Vector3(0, 0.05, -1.6)
			await _talk("genoese")
	while _advised.size() < UNDECIDED.size() or _busy:
		await get_tree().process_frame
	await _to_square()
	await _ceremony()
	_outcome = "27.1" if stayed >= 2 else "27.2"
	var ek := "B" if _outcome == "27.1" and stayed_undecided < 2 else ""      # çoğuna "gidin" denmişken "çoğuna kalın dedim" yazmasın
	Siege.record(27, _photo, "SIEGE_NOTE_27_%s%s" % [_outcome.split(".")[1], ek])
	await Siege.show_page(hud, 27)
	await _epilogue()
	await _end_chapter()


func _batidan(s: Sirada, yer: Vector3) -> void:
	s.yuruyor = true
	s.p.global_position = yer
	Stage.face(s.p, yer + Vector3(5, 0, 0))
	await get_tree().create_timer(1.2, false).timeout
	await _yuru(s.p, Vector3(-3.0, 0, yer.z), 1.25)
	s.yuruyor = false
	_yerine(s)


func _update_objective() -> void:
	if phase == "free":
		# En yakın kararsız gösterilir (sabit sıra oyuncuyu önünden geçtiği balıkçıya sonradan geri yolluyordu)
		var en := ""
		for id in UNDECIDED:
			if not _advised.has(id) and (en == "" or player.global_position.distance_to(galata.npcs[id].global_position) < player.global_position.distance_to(galata.npcs[en].global_position)):
				en = id
		if en != "":
			hud.set_objective(tr("UI_OBJ27_OGUT") % [_advised.size(), UNDECIDED.size()], galata.npcs[en])
			return
	elif phase == "walk":
		# Yolda biriyle konuşunca hedef ve işaret siliniyor, bir daha gelmiyordu
		hud.set_objective(tr("UI_OBJ27_MEYDAN"), _meydan_yer)
		return
	hud.set_objective("")


## Meydanın işareti sokaktan götürür (evlerin arkasındaki masayı gösterip kapalı bir kapıya çıkarıyordu): yalnız oyuncunun yerinden
func _meydan_yer() -> Vector3:
	var z := player.global_position.z
	if z > -13.0:
		return Vector3(8.0, 1.6, -14.5)
	if z > -29.0:
		return Vector3(8.0, 1.6, -31.0)
	return CER + Vector3(0, 1.6, 0)


## Şu an bu kişiyle konuşulabilir mi: üç kararsız dinlendikten sonra da (meydana yürürken) ötekilerle konuşulur. Kaptanın "yer
## kalmadı"sı sıradakiler binince (iskelede sekiz kişi beklerken ve üçü daha yollanırken söylüyordu)
func _acik(id: String) -> bool:
	if id == "captain" and not (phase == "walk" and _kuyruk.is_empty() and not _biniyor):
		return false
	return not _busy and phase in ["free", "walk"] and _spk_of(id) != "" and not hud.chain_busy()


func _talk(id: String) -> void:
	if not _acik(id):
		return
	_busy = true
	player.frozen = true
	hud.set_prompt("")
	var p: Person = {"isidore": isidore, "brig": brig, "genoese": genoese}.get(id, null)
	if p == null:
		p = galata.npcs[id]
	if GameState.autotest:      # oyunda konuşma yakından başlar (etkileşim menzili); test botu yerinden çağırıyordu
		await Stage.walk_player(player, p.global_position, 1.4, p.global_position + Vector3(0, 1.5, 0), 3.0)
	else:
		await galata.tezgah_onu(player, p)
	player.face(p.global_position + Vector3(0, 1.5, 0))
	if _advised.get(id, "") == "stay":
		p.look_target = player      # işini bırakıp bakar
	var spk: String = SPEAKERS.get(id, "")
	if id in UNDECIDED and not _advised.has(id):
		var k: String = KEY[id]
		# Şarapçı 10G'de kurye olarak tanıdı; başka yolda Tolga onu ilk kez görür
		var first_line := "D27_%s_1" % k
		if id == "wine" and not _known_galata():
			first_line = "D27_W_1_NEW"
		await _say(spk, first_line)
		# brig/toll varyantları: yalnız şarapçıya "kal" denir; ikinci kalan kaptan ya da Cenevizli tüccardır (ya da değildir)
		var v := GameState.autotest_variant
		var pick := 1 if v == "leave" or ((v.begins_with("brig") or v.begins_with("toll")) and id != "wine") else 0
		var c := await hud.choose(["UI_C27_STAY", "UI_C27_GO"], 0.0, pick)
		if c == 0:
			stayed += 1
			stayed_undecided += 1
			_advised[id] = "stay"
		else:
			_advised[id] = "go"
		# Karşılığı dinlerken oyuncu serbesttir (her kararsızda yarım dakika donuktu); Nihat'ın sözü sıradakine yürürken gelir
		var son := "STAY" if c == 0 else "GO"
		if not GameState.autotest:
			hud.set_objective("")
		await Serbest.soyle(self, p, [["SPK_TOLGA", "D27_T_%s_%s" % [k, son]], [spk, "D27_%s_%s" % [k, son]]], 7.0)
		if c != 0:
			_kuyruga(p, id)
		else:
			_ise_basla(p, id)
		_hepsi = _advised.size() == UNDECIDED.size()
		_bindir(2)      # her öğütten sonra iki yolcu biner, sıra ilerler; üçüncüden sonra hepsi
		if _advised.size() == 1:
			if GameState.autotest:
				await hud.say("SPK_NIHAT", "D27_N_ADVICE")
			else:
				hud.say_chain([["SPK_NIHAT", "D27_N_ADVICE"]])
	elif id in UNDECIDED:
		await _say(spk, "D27_%s_AGAIN" % KEY[id])
		p.look_target = null
		Stage.face(p, _tezgah(id))
	elif id == "captain":
		_kaptan_dedi = true
		await _say(spk, "D27_C_1")
	elif id == "isidore":
		await _isidore()
	elif id == "brig":
		await _brig_talk()
	elif id == "genoese":
		await _genoese_talk()
	elif id == "double":
		await _say(spk, "D27_D_1")
		await _t("D27_T_D_2")
	_busy = false
	_update_objective()
	# Üç kararsız da dinlendiyse oyuncu bırakılmaz: meydana çağrı hemen gelir
	if phase == "walk" or (phase == "free" and _advised.size() < UNDECIDED.size()):
		player.frozen = false


## Kararsızlar dinlendi: meydandan davul sesi, Tolga kuleye çıkar. Oyuncu yürür; 90 sn'de gelmezse kararır ve
## meydana alınır (sokakta kaybolan oyuncu töreni kaçırmasın).
func _to_square() -> void:
	phase = "walk"
	hud.set_objective("")
	_davul_cal(true)                    # "Kule meydanında davul çalıyor"
	_update_objective()
	if GameState.autotest:
		await hud.say("SPK_NIHAT", "D27_N_SQUARE")
	else:
		hud.say_chain([["SPK_NIHAT", "D27_N_SQUARE"]])
	player.frozen = false
	var t := 0.0
	var limit := 0.5 if GameState.autotest else INF      # oyuncu gelene dek tören başlamaz (90 sn dolunca kararıp ışınlanıyordu)
	while t < limit and (_busy or hud.chain_busy() or Vector2(player.global_position.x - CER.x, player.global_position.z - CER.z).length() > 6.5):
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	phase = "ceremony"
	hud.set_objective("")
	hud.set_prompt("")
	if Vector2(player.global_position.x - CER.x, player.global_position.z - CER.z).length() > 11.0:
		player.frozen = true
		await hud.fade_to(1.0, 0.6)
		player.global_position = CER + Vector3(0.0, 0.1, 5.8)
		await hud.fade_to(0.0, 0.6)
		player.face(zaganos.global_position + Vector3(0, 1.5, 0))


func _ceremony() -> void:
	phase = "ceremony"
	_davul_cal(false)
	Audio.sfx("crowd_gasp", -12.0)
	var flas := false
	var soz: Array = [["SPK_ZAGANOS", "D27_Z_01"], ["SPK_ZAGANOS", "D27_Z_02", _kagidi_kaldir], ["SPK_ZAGANOS", "D27_Z_03"], ["SPK_ZAGANOS", "D27_Z_04"],
		["SPK_PODESTA", "D27_P_01", _podesta_uzan], ["SPK_TOLGA", "D27_T_GREEK"], ["SPK_ZAGANOS", "D27_Z_05"], ["SPK_NIHAT", "D27_N_PHOTO"]]
	if GameState.autotest:
		for s: Array in soz.slice(0, 7):
			if s.size() > 2:
				(s[2] as Callable).call()
			await _say(s[0], s[1])
	else:
		# Ahitname okunurken oyuncunun işi vardır: kareyi istediği an çeker (elli saniye yalnız dinliyordu). Flaşa podesta o cümlenin
		# sonunda şaşırır; söz bitene dek çekmeyene Nihat hatırlatır
		hud.set_objective(tr("UI_OBJ27_DINLE"), scroll, 1.1)      # kâğıt masadayken yer seçilir; paşa kaldırınca çekilir
		player.frozen = false
		_kamera_kur()
		for s: Array in soz.slice(0, 7):
			await hud.say_chain([s])
			if cam.done and not flas:
				flas = true
				await hud.say_chain([["SPK_PODESTA", "D27_P_FLASH"]])
		if not cam.done:
			hud.set_objective(tr("UI_OBJ27_PHOTO"), scroll, 1.1)
			await hud.say_chain([soz[7]])
	player.frozen = false
	if GameState.autotest:
		hud.set_objective(tr("UI_OBJ27_PHOTO"), scroll, 1.1)
		await hud.say("SPK_NIHAT", "D27_N_PHOTO")
		_kamera_kur()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # kare çekilene dek beklenir (45 sn dolunca sayfa fotoğrafsız kapanıyor, Nihat yine "kareniz dosyada" diyordu)
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	cam.stop()
	hud.set_objective("")
	hud.set_prompt("")
	var son: Array = []
	if cam.done and not flas:
		son.append(["SPK_PODESTA", "D27_P_FLASH"])
	son.append_array([["SPK_NIHAT", "D27_N_END_STAY" if stayed >= 2 else "D27_N_END_GO"], ["SPK_TOLGA", "D27_T_END"], ["SPK_NIHAT", "D27_N_LONDON"]])
	if GameState.autotest:
		player.frozen = true
		for s: Array in son:
			await _say(s[0], s[1])
	else:
		_halk_dagilir()
		await hud.say_chain(son)
		player.frozen = true


## Paşa ahitnameyi masadan alır, iki eliyle göğsünün önünde, yazılı yüzü meydana dönük tutar (masada yatıkken yazı da tuğra da
## görünmüyordu). Kâğıt artık onun: işaret ve kare hedefi onunla gider
var _kagit_havada := false

func _kagidi_kaldir() -> void:
	scroll.reparent(zaganos)
	var ilk := scroll.transform
	# yerelde yazı +y'ye, üst kenar -z'ye bakar: dikilince yazı öne, tuğra yukarı; üstü hafif geride (yüzü göz hizasına)
	var son := Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.10), Vector3(0, 1.13, 0.43))
	var yer := func(t: float) -> void:
		if is_instance_valid(scroll):
			var x := ilk.interpolate_with(son, t)
			x.origin.y += 0.22 * sin(PI * t)      # alt kenarı masaya sürtmesin
			scroll.transform = x
	var tut := func() -> void:
		Stage.grip_hold(zaganos, scroll, [Vector3(-0.25, 0.006, -0.19), Vector3(0.25, 0.006, -0.19)], -1.0, 0.0,
			{"eksenler": [Vector3.BACK, Vector3.BACK], "r": 0.012})
	if Stage.fast():
		yer.call(1.0)
		tut.call()
	else:
		var tw := zaganos.create_tween()
		tw.tween_property(zaganos.rig, "bel_egim", 0.5, 0.6).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(tut)
		tw.tween_interval(0.35)
		tw.tween_method(yer, 0.0, 1.0, 1.3).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(zaganos.rig, "bel_egim", 0.0, 1.1).set_trans(Tween.TRANS_SINE)
		await tw.finished
	if is_inside_tree() and phase == "ceremony":
		_kagit_havada = true
		if cam != null and not cam.done:
			hud.set_objective(tr("UI_OBJ27_KARE"), scroll, 1.1)


## "Metin Rumca yazılmış": podesta kâğıdın kenarına uzanıp yazıyı gösterir
func _podesta_uzan() -> void:
	if not Stage.fast() and is_instance_valid(scroll):
		podesta.reach_to(scroll.to_global(Vector3(0.24, 0.0, 0.05)), 3.0)


## Tespit karesi: ahitname paşanın elinde, podesta yanında
func _kamera_kur() -> void:
	var uk := UcluKare.new(player, hud, scroll, "siege27")
	uk.yuzler = [zaganos, podesta]
	uk.hazir = func() -> bool: return _kagit_havada and player.global_position.z > CER.z
	cam = uk
	hud.add_child(cam)
	cam.max_dist = 16.0
	cam.cone_deg = 12.0
	cam.taken.connect(func(path: String):
		_photo = path
		hud.set_objective(tr("UI_OBJ27_SONU"), zaganos))
	cam.start()


## Tören bitti: paşa ile podesta selamlaşır, halk onaylar (herkes kare çekildikten sonra da aynı duruşta kalıyordu)
func _halk_dagilir() -> void:
	zaganos.emote("nod")
	podesta.emote("bow")
	Audio.sfx("crowd_gasp", -16.0, 0.9)


## Kuşatmanın kapanışı: Büro'da dosya teslim edilir, Tolga 26 Nisan öğlesine döner.
func _epilogue() -> void:
	phase = "epilogue"
	await hud.fade_to(1.0, 0.8)
	galata.queue_free()
	galata = null
	extra.queue_free()
	for c in get_children():
		if c is Lore:
			c.queue_free()
	zaganos = null
	podesta = null
	await get_tree().process_frame
	await GameState.kurulum_perdesi_bekle(scene_file_path, "buro")
	bureau = Bureau.new()
	add_child(bureau)
	Audio.music("bureau")
	Audio.ambience("fluorescent")
	var nihat := Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true,
		"hair": Color("3a2a1e"), "skin": Color("ecb892")})
	nihat.position = Bureau.NIHAT_OFFICE_POS
	bureau.add_child(nihat)
	nihat.look_target = player
	var pages := Siege.page_count()
	var total := Siege.page_total()
	var board := Node3D.new()
	board.position = Vector3(-2.9, 1.65, 1.0)
	board.rotation.y = PI / 2.0
	bureau.add_child(board)
	if Esya.acik():
		Esya.beyaz_pano(board, 1.7, 1.2)
	else:
		Props.box(board, Vector3(1.7, 1.2, 0.06), Vector3.ZERO, Color("f4f4f0"))
	Props.label(board, tr("PROP17_WIKI_TITLE"), Vector3(-0.24, 0.44, 0.035), 28, Color("202122"), Vector3.ZERO, 1.0)
	var left := total - pages
	for i in 5:
		var y := 0.22 - i * 0.18
		Props.box(board, Vector3(0.9, 0.045, 0.005), Vector3(-0.3, y, 0.035), Color("a2a9b1"))
		if i < ceili(left * 5.0 / total):
			Props.label(board, tr("PROP17_WIKI_CN"), Vector3(0.46, y, 0.036), 13, Color("cc2a2a"), Vector3.ZERO)
	player.global_position = Bureau.SPAWN_POS + Vector3(0, 0.05, 0)
	player.face(nihat.global_position + Vector3(0, 1.5, 0))
	nihat.face_toward(player.global_position)      # kararma açılınca sırtı dönük konuşmasın
	await GameState.kurulum_perdesi_kapat()
	await hud.card([[tr("UI_CH26_WED"), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	await hud.fade_to(0.0, 1.0)
	# "Ekrana bakın": Nihat panoya döner ve eliyle gösterir; kendi teşekküründe yine Tolga'ya bakar
	var soz: Array = [["SPK_NIHAT", "D26_N_EPI_1"], ["SPK_NIHAT", "D26_N_EPI_ALL" if left == 0 else "D26_N_EPI_SOME", func():
		nihat.look_target = board
		nihat.emote("point")]]
	if GameState.autotest:
		for s: Array in soz:
			await hud.say(s[0], s[1])
	else:
		# Dosyayı oyuncu kendisi götürüp teslim eder; sonra söz sürerken odada serbesttir (36 saniye donuktu)
		phase = "teslim"
		_teslim_kisi = nihat
		Props.interactable(nihat, "teslim", Vector3(1.2, 2.0, 1.2), Vector3(0, 1.0, 0))
		hud.set_objective(tr("UI_OBJ27_TESLIM"), nihat, 1.1)
		player.frozen = false
		while phase == "teslim":
			await get_tree().process_frame
		player.frozen = true
		hud.set_objective("")
		hud.set_prompt("")
		await Handover.pass_to(self, player, nihat, Handover.form_model())
		player.frozen = false
		await hud.say_chain(soz)
	Audio.sfx("stamp", -2.0)
	if GameState.autotest:
		await hud.say("SPK_TOLGA", "D26_T_EPI")
		await hud.say("SPK_NIHAT", "D26_N_EPI_2")
	else:
		Handover.release(nihat)
		nihat.look_target = player
		await hud.say_chain([["SPK_TOLGA", "D26_T_EPI"], ["SPK_NIHAT", "D26_N_EPI_2"]])
		player.frozen = true
	# Büro'nun zimmet telefonu (17'de telefonu olmayana verildi) iade edilir
	if GameState.flags.get("bureau_phone", false) and GameState.has_item("phone"):
		await hud.say("SPK_NIHAT", "D26_N_PHONE_BACK")
		await hud.say("SPK_TOLGA", "D26_T_PHONE_BACK")
		await Handover.pass_to(self, player, nihat, Handover.item_model("phone"))
		Handover.release(nihat)
		GameState.lose("phone", "bureau_return")
		GameState.flags.erase("bureau_phone")
	player.frozen = GameState.autotest
	await hud.soz_akisi([["SPK_NIHAT", "D26_N_RETURN"], ["SPK_TOLGA", "D26_T_RETURN"]])
	player.frozen = true
	GameState.flags["siege_done"] = true
	Siege.fes_geri()
	await hud.fade_to(1.0, 1.0)
	Audio.sfx("machine_jump", -4.0)
	await hud.card([[tr("UI_ACT4_END"), 34, Color("f2e6c9")], [tr(GameState.line_variant("UI_ACT4_END_SUB")) % [pages, total], 18, Color(1, 1, 1, 0.75)]], 3.5)
	hud.clear_card()


# ================================================================ etkileşim

## Konuşulabilen kişinin adı ("" = konuşulmaz): kalıcı tanıdıklar ve rotaya göre gelen Isidoros, brigantinin kaptanı.
func _spk_of(id: String) -> String:
	return {"isidore": "SPK_ISIDORE", "brig": "SPK_BRIG", "genoese": "SPK_GENOESE"}.get(id, SPEAKERS.get(id, ""))


func _on_focus(id: String) -> void:
	var p := ""
	if phase == "teslim" and id == "teslim":
		p = tr("UI_PROMPT27_TESLIM")
	elif _acik(id):
		p = tr("UI_PROMPT3_TALK") % tr(_spk_of(id))
	hud.set_prompt(p)


func _on_interact(id: String) -> void:
	if phase == "teslim" and id == "teslim":
		phase = "epilogue"
		return
	if not _acik(id):
		return
	await _talk(id)
	_on_focus(player.focus_id)


func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


## Gemi kuyruğundaki Isidoros: "tuğralı kâğıdın sahibi". Roma'ya gidiyor; ikinci konuşmada yalnız başını eğer.
func _isidore() -> void:
	isidore.talking = true
	# 26'da kafileden tezkireyle ya da lağımcıbaşı Kasım'ın sözüyle çıktı (isidore_by)
	var by_kasim: bool = GameState.flags.get("isidore_by", "") == "kasim"
	await hud.say("SPK_ISIDORE", "D27_I_AGAIN" if _isidore_thanked else ("D27_I_THANKS_KASIM" if by_kasim else "D27_I_THANKS"))
	isidore.talking = false
	if not _isidore_thanked:
		_isidore_thanked = true
		await _t("D27_T_I_THANKS")
		# Konuşuldu: konuşma alanıyla birlikte sıranın sonuna girer
		for n in extra.get_children():
			if String(n.get_meta("interact_id", "")) == "isidore":
				n.reparent(isidore)
				(n as Node3D).position = Vector3(0, (n as Node3D).position.y, 0)
		isidore.look_target = null
		_kuyruk.append(_isi_sira)
		_yerine(_isi_sira)
		if _hepsi:
			_bindir(0)


## Brigantinin kaptanı: Tolga'nın Bölüm 19'daki oyunu ve devriyeye gösterilen tezkireyi hatırlar. "Dönelim" denmişse
## Galata'da kalır (kalanlara sayılır), "kurtulalım" denmişse Morosini'nin gemisine sırasını bekler.
func _brig_talk() -> void:
	brig.talking = true
	if _brig_talked:
		await hud.say("SPK_BRIG", "D27_B_AGAIN")
		brig.talking = false
		return
	_brig_talked = true
	brig.talking = false
	var back := int(GameState.flags.get("brig_vote", 0)) == 0
	var soz: Array = [["SPK_BRIG", "D27_B_1_FLEE" if int(GameState.flags.get("brig_vote", 0)) == 1 else "D27_B_1"]]
	if GameState.flags.get("brig_tezkire", false):
		soz.append(["SPK_BRIG", "D27_B_TEZKIRE"])
	soz.append_array([["SPK_BRIG", "D27_B_RETURN" if back else "D27_B_FLEE"], ["SPK_TOLGA", "D27_T_B_RETURN" if back else "D27_T_B_FLEE"]])
	await Serbest.soyle(self, brig, soz)
	if back:
		_brig_stays = true
		stayed += 1
	else:
		_kuyruga(brig, "brig")     # "kurtulalım": gemiye sıra bekler (yerinde kalıyordu)


## Boğazkesen'in tüccarı: Ağustos'taki gümrüğü hatırlar. Beşinci kalem bulunduysa onu, bulunmadıysa Galata'ya vardığını
## söyler. Şarabı reddeden gümrükçünün sultanına güvenir ve kalır (kalanlara sayılır); şarabı alanınkine güvenmez.
func _genoese_talk() -> void:
	genoese.talking = true
	if _genoese_talked:
		await hud.say("SPK_GENOESE", "D27_GN_AGAIN")
		genoese.talking = false
		return
	_genoese_talked = true
	var found: bool = GameState.flags.get("toll_hidden", false)
	var honest: bool = GameState.flags.get("toll_gift", "") == "refuse"
	genoese.talking = false
	await Serbest.soyle(self, genoese, [["SPK_GENOESE", "D27_GN_FOUND" if found else "D27_GN_MISSED"],
		["SPK_GENOESE", "D27_GN_STAY" if honest else "D27_GN_GO"],
		["SPK_TOLGA", ("D27_T_GN_STAY" if found else "D27_T_GN_STAY_MISSED") if honest else "D27_T_GN_GO"]])
	if honest:
		_genoese_stays = true
		stayed += 1
	else:
		_kuyruga(genoese, "genoese")


func _npc(speaker: String) -> Person:
	match speaker:
		"SPK_ZAGANOS":
			return zaganos
		"SPK_PODESTA":
			return podesta
	if galata:
		for id in SPEAKERS:
			if SPEAKERS[id] == speaker:
				return galata.npcs[id]
	return null


func _say(speaker: String, key: String) -> void:
	var who := _npc(speaker)
	if who:
		who.talking = true
	await hud.say(speaker, key)
	if who and is_instance_valid(who):
		who.talking = false


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(27, _outcome)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"replay":
			GameState.replay_scene()
		"next":
			GameState.change_scene(Siege.return_path())
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW27_TITLE")
	c.nodes = [
		{"id": "harbor", "key": "FLOW27_HARBOR", "pos": Vector2(0.5, 0.12)},
		{"id": "ahd", "key": "FLOW27_AHD", "pos": Vector2(0.5, 0.3)},
		{"id": "27.1", "key": "FLOW_27_1", "pos": Vector2(0.3, 0.56), "outcome": true},
		{"id": "27.2", "key": "FLOW_27_2", "pos": Vector2(0.7, 0.56), "outcome": true},
	]
	c.edges = [["harbor", "ahd"], ["ahd", "27.1"], ["ahd", "27.2"]]
	for k in ["harbor", "ahd", _outcome]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH27_STATS") % [stayed_undecided, UNDECIDED.size(), Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "27.1", "leave": "27.2", "brig": "27.1", "brig_flee": "27.2", "toll": "27.1", "toll_take": "27.2"}.get(v, "27.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("27", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and _advised.size() == 3 \
		and GameState.flags.get("siege_done", false)
	# Tezkireyle kurtarılan Isidoros gemi kuyruğunda; kurtarılmadıysa hiç yok
	if _isidore_queued != (v == "isidore") or (v == "isidore" and not _isidore_thanked):
		printerr("AUTOTEST: Isidoros rıhtımda=%s teşekkür=%s" % [_isidore_queued, _isidore_thanked])
		ok = false
	# Brigantinin kaptanı yalnız Bölüm 19 oynandıysa rıhtımda; "dönelim" oyunu hatırlayıp kalır
	if _brig_talked != v.begins_with("brig") or _brig_stays != (v == "brig"):
		printerr("AUTOTEST: kaptan konuştu=%s kaldı=%s" % [_brig_talked, _brig_stays])
		ok = false
	# Boğazkesen'in tüccarı yalnız 33o oynandıysa rıhtımda; şarabı reddedilen kalır
	if _genoese_talked != v.begins_with("toll") or _genoese_stays != (v == "toll"):
		printerr("AUTOTEST: Cenevizli konuştu=%s kaldı=%s" % [_genoese_talked, _genoese_stays])
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s)" % [expected, _outcome, not page.is_empty()])
	print("AUTOTEST %s chapter=27 variant=%s outcome=%s stayed=%d brig=%s genoese=%s" % ["PASS" if ok else "FAIL", v, _outcome, stayed,
		_brig_stays, _genoese_stays])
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
	await get_tree().create_timer(0.8, false).timeout
	player.global_position = Galata.SPAWN + Vector3(8.0, 0.1, 1.0)
	player.face(Galata.GANGWAY + Vector3(0, 1.6, 0))
	hud.bark("SPK_WINE", "D27_W_1", 30.0)
	await _shot("c27_01_harbor.png")
	player.global_position = CER + Vector3(0.0, 0.1, 5.8)
	player.face(zaganos.global_position + Vector3(0, 1.5, 0))
	hud.bark("SPK_ZAGANOS", "D27_Z_02", 30.0)
	await _shot("c27_02_ahd.png")
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = CER + Vector3(0.6, 3.4, 7.0)
	cv.look_at(CER + Vector3(0.4, 1.0, -0.8), Vector3.UP)
	cv.fov = 55.0
	cv.make_current()
	await _shot("c27_cover.png")
	get_tree().quit()
