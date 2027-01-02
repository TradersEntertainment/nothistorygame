class_name Person
extends Node3D
## Genel low-poly insan: Büro memurları, Başdenetçi ve Paradoks İzi'ndeki hologram Tolga.
## Kıyafet, saç, şapka (none/fez/fedora/bun), gözlük ve bıyık seçilebilir.
## Sağ bacak kalçadan döner (tekme), sağ kol omuzdan (el sallama, damga vurma).

signal kick_hit

const Evre := preload("res://scripts/veri/evre.gd")
var _yerel: Object = preload("res://scripts/npc/hiz.gd").al()      # HIZ 44: yerel (C++) yol; null: GDScript aynen
var coat := Color("3d4a5c")
var pants := Color("2b2f38")
var skin := Color("e0a57e")
var hair := Color("3a2a1e")
## Saç tipi (şapkasızken): CharKit.HAIR_STYLES. Görünüşte "hair_style" yoksa tohumla rastgele; "hair" rengi de.
var hair_style := ""
var hat := "none"
var scarf := Color("c86a8a")      # "scarf" şapkasında başörtüsünün rengi
var glasses := false
var mustache := false
var skirt := false
var beard := false
var apron := Color(0, 0, 0, 0)
var robe := Color(0, 0, 0, 0)
## Pijama (Bölüm 1, kostümden önce Tolga): çizgili üst/alt, terlik, pijamanın üstüne gevşek kravat. Renkleri çağıran verir.
var pyjama := false
## Çocuk: yuvarlak yüz, küçük burun, iri gözler, ince kaş, gür saç; kafa gövdeye göre büyük (boyu çağıran küçültür)
var child := false
var talking := false
var look_target: Node3D:
	set(v):
		if v != null and v == look_target and has_meta(&"_hud_turned"):
			remove_meta(&"_hud_turned")      # bölüm aynı bakışı kendisi de verdi: söz bitince geri alınmaz (Dinle.al)
		look_target = v
		bakis_kare = Engine.get_process_frames()
var bakis_kare := -1       # bakışın en son verildiği kare (Dinle: bölümün bu söz için bilerek verdiği bakış ayırt edilir)
## İş odağı (Stage.grip_hold): >0 iken look_target gövdeyi çevirmez; work_at işin dünya noktasıdır (yoksa Vector3.INF).
var work_focus := 0
var work_at := Vector3.INF

var _body: Node3D
var activity := ""
var _head: Node3D
var _mouth: MeshInstance3D
var _arm_r: Node3D
var _arm_l: Node3D
var _leg_r: Node3D
var _leg_l: Node3D
var _knee_l: Node3D
var _knee_r: Node3D
var _elbow_l: Node3D
var _elbow_r: Node3D
var _eyes: Node3D
var _brows: Node3D
var _t := 0.0
var _walk_face := false      # yürüyüş yönüne bakma histerezisi (0,35 başlar, 0,25 bırakır; Stage.gaze_dir / rig.gd ile aynı)
var _last_pos := Vector3.INF      # ilk karede ayarlanır (doğduğu yer, sahne merkezinden yürümüş sayılmasın)
var _mv_dt := 0.0                 # son hız ölçümünden bu yana geçen süre
var _mv_hiz := Vector3.ZERO
var _kim_t := -9.0                # son kımıldadığı an
var _fiz_t := -9.0                # iki kımıldayışı arasında boş kare en son ne zaman görüldü (fizik adımında yürütülüyor)
var _last_gpos := Vector3.INF
var _last_lpos := Vector3.INF
var _cw_dt := 0.0
var _busy := false
var rig: Rig
var _rest := {}             # Unclip.rest_settle: durunca görünen zemine oturur (sahnenin verdiği yükseklik yanlışsa)


## Yüz: görünüşte "face" ("fatih" gibi tasarlanmış bir ad ya da sözlük) yoksa görünüşten türeyen tohumla rastgele.
## Aynı görünüşteki figüranlar (kalabalık listeleri) sırayla farklı yüz alır; ilk örnek hep aynı yüzü taşır.
var face_spec: Dictionary = {}
var face_id := ""      # tasarlanmış yüzün adı ("fatih", "niko"...): konuşana kamera çevrilirken bulunur
static var _look_count: Dictionary = {}
static var _look_sahne := 0            # sayacın tutulduğu sahne: bölüm yeniden açılınca aynı kişi aynı yüzle gelsin
var _kit := 0          # aynı görünüşlü askerler arasında miğfer/zırh çeşidi (tohumdan)
## Asker zırhı ("helm" giyenlerde kendiliğinden): "" (kendiliğinden seçilir), "gambeson", "mail", "plate", "none"
var armor := ""
const SKINS := [Color("e8b894"), Color("e0a882"), Color("d9a07a"), Color("c98e6a"), Color("ecc0a0"), Color("b8805c")]


## G25: görünüş sözlüğü (GDeri eşlemesi okur: scripts/npc/g_deri_esleme.gd)
var gderi_p: Dictionary = {}

func _init(p := {}) -> void:
	gderi_p = p
	var seed := hash(str(p))
	var agac := Engine.get_main_loop() as SceneTree
	if agac and agac.current_scene and agac.current_scene.get_instance_id() != _look_sahne:
		_look_sahne = agac.current_scene.get_instance_id()
		_look_count.clear()
	var n: int = _look_count.get(seed, 0)
	if Evre.pisiyor():      # diske pişen figür sayaca girmez: yüzü ve boyu kaçıncı piştiğine bağlıydı, önbellek boşken sahnedeki kişilerinki de kayıyordu
		n = Evre.no(self) % 89
	else:
		_look_count[seed] = n + 1
	child = p.get("child", false)
	var fk = p.get("face", null)
	if child and fk == null:
		fk = {"head": Vector3(1.06, 1.0, 1.0), "nose": "button", "nose_s": 0.7, "eye_s": 1.35, "eye_gap": 0.36, "lid": 0.0,
			"brow": 0.55, "brow_tilt": -8.0, "ears": 0.95, "mouth_w": 0.8, "blush": true, "chin": 0.0, "wrinkles": false, "bags": false}
	if fk is String and CharKit.FACES.has(fk):
		face_spec = (CharKit.FACES[fk] as Dictionary).duplicate()
		face_id = fk
	elif fk is Dictionary:
		face_spec = fk
	else:
		face_spec = CharKit.random_face(seed + n * 7919)
		if not p.has("skin"):
			skin = SKINS[absi(seed + n * 31) % SKINS.size()]
	if child:
		face_spec = face_spec.duplicate()
		face_spec["young"] = true
	coat = p.get("coat", coat)
	pants = p.get("pants", pants)
	skin = p.get("skin", skin)
	hair = p.get("hair", hair)
	hat = p.get("hat", hat)
	scarf = p.get("scarf", scarf)
	glasses = p.get("glasses", glasses)
	mustache = p.get("mustache", mustache)
	skirt = p.get("skirt", skirt)
	beard = p.get("beard", beard)
	apron = p.get("apron", apron)
	robe = p.get("robe", robe)
	pyjama = bool(p.get("pyjama", false))
	armor = str(p.get("armor", ""))
	_kit = absi(seed + n * 977)
	if child:
		mustache = false
		beard = false
	hair_style = str(p.get("hair_style", ""))
	if hair_style == "" or not p.has("hair"):
		var rh := CharKit.random_hair(seed + n * 131, skirt or hat == "bun", bool(face_spec.get("wrinkles", false)))
		if hair_style == "":
			# Tasarlanmış yüzler (Nihat, Fatih...) düzgün kısa saçla kalır
			hair_style = "short" if face_id != "" else String(rh["style"])
		if not p.has("hair") and face_id == "":
			hair = rh["color"]


## Giysi kumaşı (scripts/npc/kumas.gd); uzun kaftanın bel yüksekliği ve boyu: üstündeki süsler de bununla bükülür
const Kumas := preload("res://scripts/npc/kumas.gd")
const GDeri_ := preload("res://scripts/npc/g_deri.gd")
const ROBE_UST := 0.95
const ROBE_BOY := 0.78

func _ready() -> void:
	Props.share_meshes = true          # aynı ölçülü parçalar kişiler arasında paylaşılır (kurulum hızı)
	CharKit.kukla_basla()
	_t = randf() * 10.0
	add_to_group("persons")
	set_meta("dogum_kare", Engine.get_process_frames())
	_portre = has_meta("portrait_double")
	Unclip.settle(self)
	_crowd_talk.call_deferred()
	_body = Node3D.new()
	add_child(_body)
	# Bacaklar (kalçadan döner), yuvarlak ayakkabılar — CharKit: yumuşak, karikatür oranlı parçalar
	var shoe := Color("b98a5e") if pyjama else Color("2a2420")      # pijamalıda terlik
	_leg_l = Node3D.new()
	_leg_l.position = Vector3(-0.1, 0.66, 0)
	_body.add_child(_leg_l)
	_knee_l = CharKit.leg(_leg_l, pants, shoe)
	_leg_r = Node3D.new()
	_leg_r.position = Vector3(0.1, 0.66, 0)
	_body.add_child(_leg_r)
	_knee_r = CharKit.leg(_leg_r, pants, shoe)
	if skirt:
		Kumas.silindir(_body, 0.2, 0.45, Vector3(0, 0.55, 0), pants, 14, 0.25)      # sallanır (scripts/npc/kumas.gd)
	# Asker zırhı: 15. yy savunucuları kapitone gambeson, zincir zırh (hauberk) ya da göğüs zırhı giyerdi
	var team := coat
	if hat == "helm" and armor == "":
		armor = ["gambeson", "mail", "plate"][_kit % 3]
	if armor == "mail":
		coat = Color("5e646c")
	# Gövde, boyun, yaka (sakallı/bıyıklı olanlar biraz göbekli: mizah)
	CharKit.torso(_body, coat, skin, 0.25, 0.6 if beard else 0.0)
	_armor(team)
	if robe.a > 0.0:
		# Uzun kaftan / cüppe: dizlere kadar, etekte hafif açılır
		# Kumaş: yürürken bacaklarla ve gövdenin hızıyla sallanır, rüzgârda dalgalanır (scripts/npc/kumas.gd); uçtaki şerit
		# eteğin bir parçası gibi bükülür
		Kumas.silindir(_body, 0.32, 0.78, Vector3(0, 0.56, 0), robe, 14, 0.25)
		Kumas.silindir(_body, 0.325, 0.06, Vector3(0, 0.2, 0), robe.darkened(0.18), 14, -1.0, Kumas.ETEK, ROBE_UST, ROBE_BOY)
	if apron.a > 0.0:
		var ap := Props.box(_body, Vector3(0.38, 0.62, 0.03), Vector3(0, 0.8, 0.25), apron)
		if robe.a > 0.0:
			Kumas.isaretle(ap, Kumas.ETEK, ROBE_UST, ROBE_BOY)      # kaftanla birlikte bükülür (içine girmesin)
	Props.prism(_body, Vector3(0.17, 0.12, 0.04), Vector3(0, 1.3, 0.21), Color("f1ede2"), Vector3(180, 0, 0))
	# Kollar
	_arm_l = Node3D.new()
	_arm_l.position = Vector3(-0.3, 1.28, 0)
	_body.add_child(_arm_l)
	_elbow_l = CharKit.arm(_arm_l, coat, skin)
	_arm_r = Node3D.new()
	_arm_r.position = Vector3(0.3, 1.28, 0)
	_body.add_child(_arm_r)
	_elbow_r = CharKit.arm(_arm_r, coat, skin)
	if pyjama:
		CharKit.pyjama_stripes(_body, _arm_l, _elbow_l, _arm_r, _elbow_r, _leg_l, _knee_l, _leg_r, _knee_r)
	if _pauldrons:
		for arm: Node3D in [_arm_l, _arm_r]:
			Props.ball(arm, 0.12, Vector3(0, -0.01, 0), Color("7c828a"), Vector3(1.15, 0.75, 1.15), 10)
		for el: Node3D in [_elbow_l, _elbow_r]:
			Props.cyl(el, 0.075, 0.16, Vector3(0, -0.12, 0), Color("7c828a"), Vector3.ZERO, 8, 0.068)
	# Kafa: iri gözler, iri burun, kalın kaşlar
	_head = Node3D.new()
	_head.position = Vector3(0, 1.58, 0)
	_body.add_child(_head)
	_eyes = Node3D.new()
	_head.add_child(_eyes)
	_brows = Node3D.new()
	_head.add_child(_brows)
	_mouth = CharKit.face(_head, _eyes, _brows, skin, hair, 0.2, 1.15 if mustache else 1.0, face_spec)
	if mustache:
		CharKit.mustache(_head, hair, 0.2, 1.1 if beard else 1.0, str(face_spec.get("mustache", "curl")))
	if beard:
		CharKit.beard(_head, hair, 0.2, str(face_spec.get("beard", "full")))
	if glasses:
		# Gözlerin önünde (CharKit.face göz hizası ve aralığı)
		var gx := 0.2 * lerpf(0.33, float(face_spec.get("eye_gap", 0.36)), 0.5)
		var gy := 0.2 * CharKit.EYE_Y
		for sx: float in [-1.0, 1.0]:
			Props.ring(_head, 0.034, 0.043, Vector3(sx * gx, gy, 0.205), Color("222222"), Vector3(90, 0, 0))
		Props.box(_head, Vector3(gx * 2.0 - 0.07, 0.008, 0.008), Vector3(0, gy + 0.008, 0.21), Color("222222"))
	# Saç ve şapka (şapkalılarda ense ve favoriler görünür)
	if hat in ["fez", "fedora", "cook", "helm", "plume", "turban", "bork", "azap", "cicak", "sultan", "condottiero", "kalpak", "vizier", "galero", "berretta", "bicorne", "soft_beret", "mongol", "robot", "courier"]:
		CharKit.hair_under_hat(_head, hair, 0.2, face_spec.get("head", Vector3(1.0, 1.06, 0.98)))
	match hat:
		"courier":
			# Zaman kuryesi kaskı (Büro, Kurye Zeki): sarı bisiklet kaskı, siyah siperlik, tepede turuncu döner
			# ikaz lambası ve sol yanda dikiz aynası. Fes yalnız Tolga'nın.
			Props.ball(_head, 0.215, Vector3(0, 0.12, -0.01), Color("f0c020"), Vector3(1.0, 0.62, 1.08), 12)
			for vx: float in [-0.07, 0.0, 0.07]:
				Props.box(_head, Vector3(0.025, 0.02, 0.26), Vector3(vx, 0.25, -0.02), Color("2a2a2e"))
			Props.box(_head, Vector3(0.26, 0.018, 0.07), Vector3(0, 0.13, 0.215), Color("1a1a1e"), Vector3(-14, 0, 0))
			Props.cyl(_head, 0.03, 0.03, Vector3(0, 0.265, 0), Color("2a2a2e"), Vector3.ZERO, 8)
			var bc := Props.cyl(_head, 0.04, 0.07, Vector3(0, 0.31, 0), Color("ff8a1a"), Vector3.ZERO, 10, 0.034, 1.4)
			bc.name = "Beacon"
			Props.cyl(_head, 0.006, 0.12, Vector3(-0.2, 0.12, 0.1), Color("2a2a2e"), Vector3(-40, 0, 30), 4)
			Props.cyl(_head, 0.035, 0.008, Vector3(-0.24, 0.17, 0.17), Color("c8d8e0"), Vector3(90, 0, 0), 10)
		"fez":
			Props.cyl(_head, 0.15, 0.2, Vector3(0, 0.25, 0), Color("b3262d"), Vector3.ZERO, 8, 0.12)
			Props.cyl(_head, 0.008, 0.16, Vector3(0.08, 0.28, -0.06), Color("141414"), Vector3(0, 0, 30), 4)
		"fedora":
			Props.cyl(_head, 0.3, 0.03, Vector3(0, 0.17, 0), Color("4a4038"), Vector3(-6, 0, 0), 10)
			Props.cyl(_head, 0.19, 0.18, Vector3(0, 0.27, 0), Color("4a4038"), Vector3.ZERO, 8, 0.16)
			Props.cyl(_head, 0.195, 0.05, Vector3(0, 0.2, 0), Color("1f1b18"), Vector3.ZERO, 8)
		"helm":
			_helm()
		"cook":
			# Aşçıbaşı külahı: uzun, beyaz, hafif şişkin
			Props.cyl(_head, 0.2, 0.08, Vector3(0, 0.15, 0), Color("e8e2d4"), Vector3.ZERO, 8)
			Props.cyl(_head, 0.2, 0.42, Vector3(0, 0.38, 0), Color("f6f2e8"), Vector3.ZERO, 8, 0.24)
		"bork":
			# Yeniçeri börkü (Soldier ile aynı): sırma kenar, uzun beyaz keçe, enseye düşen yatırtma
			Props.cyl(_head, 0.205, 0.08, Vector3(0, 0.16, 0), Color("c9a24a"), Vector3.ZERO, 16)
			Props.cyl(_head, 0.18, 0.45, Vector3(0, 0.38, -0.04), Color("f3efe4"), Vector3(-12, 0, 0), 16, 0.14)
			Kumas.pano(_head, Vector3(0.14, 0.4, 0.04), Vector3(0, 0.12, -0.24), Color("f3efe4"), Vector3(20, 0, 0), Kumas.UC)
		"azap":
			# Azap börkü: kırmızı keçe (yeniçerininki gibi ama kızıl ve sırmasız), enseye düşen yatırtma
			Props.cyl(_head, 0.2, 0.07, Vector3(0, 0.15, 0), Color("7a1e1a"), Vector3.ZERO, 14)
			Props.cyl(_head, 0.17, 0.34, Vector3(0, 0.33, -0.03), Color("a8281f"), Vector3(-10, 0, 0), 14, 0.13)
			Kumas.pano(_head, Vector3(0.13, 0.3, 0.035), Vector3(0, 0.12, -0.23), Color("a8281f"), Vector3(18, 0, 0), Kumas.UC)
		"cicak":
			# Sipahi çiçak miğferi: sivri tepeli çelik kubbe, çevresine sarılmış sarık, burun siperi, zincir boyunluk
			Props.ball(_head, 0.23, Vector3(0, 0.14, -0.01), Color("7e848c"), Vector3(1.0, 0.95, 1.0), 12)
			Props.cyl(_head, 0.03, 0.2, Vector3(0, 0.4, -0.01), Color("7e848c"), Vector3.ZERO, 8, 0.004)
			Props.cyl(_head, 0.245, 0.08, Vector3(0, 0.1, -0.01), Color("efe8d6"), Vector3.ZERO, 14)
			Props.box(_head, Vector3(0.025, 0.14, 0.05), Vector3(0, 0.03, 0.27), Color("7e848c"))     # burnun ÖNÜNDE (0.245), üstü bantta
			Props.ball(_head, 0.2, Vector3(0, -0.06, -0.09), Color("5e646c"), Vector3(1.0, 0.75, 0.8), 10)
		"turban":
			# Kaşların üstünde oturur: alında başı saran sargı, üstte kabarık; geriye hafif yatık. (Eskiden tek iri top
			# göz hizasına iniyordu: sarıklıların gözü görünmüyordu.)
			var cloth := Color("f3efe4")
			Props.ring(_head, 0.17, 0.235, Vector3(0, 0.17, -0.02), cloth.darkened(0.06), Vector3(-8, 0, 0))
			Props.ball(_head, 0.24, Vector3(0, 0.28, -0.04), cloth, Vector3(1.04, 0.7, 1.04), 10)
			Props.ball(_head, 0.055, Vector3(0, 0.26, 0.21), Color("2f5fa8"), Vector3.ONE, 6)
		"sultan":
			_sultan()
		"stemma":
			_basileus()
		"condottiero":
			_condottiero()
		"kalpak":
			_kalpak()
		"vizier":
			_vizier()
		"galero":
			_galero()
		"berretta":
			_berretta()
		"crown":
			# İmparator: altın taç, mor kenar
			Props.ball(_head, 0.215, Vector3(0, 0.06, -0.03), hair, Vector3(1.02, 0.9, 1.0), 10)
			Props.cyl(_head, 0.2, 0.14, Vector3(0, 0.2, 0), Color("d8b040"), Vector3.ZERO, 10)
			Props.cyl(_head, 0.205, 0.03, Vector3(0, 0.14, 0), Color("5a2a6a"), Vector3.ZERO, 10)
			for i in 4:
				var a := TAU * i / 4.0
				Props.ball(_head, 0.03, Vector3(sin(a) * 0.2, 0.22, cos(a) * 0.2), Color("c8323a"), Vector3.ONE, 5)
		"hood":
			# Kukuleta yüzü örtmez: ön yüzü yüzün (0.196) hemen arkasında biter, burun/ağız/gözler dışarıda; alt kenarı yukarıda
			Props.ball(_head, 0.25, Vector3(0, 0.09, -0.08), Color("2a2a30"), Vector3(1.0, 0.97, 1.05), 10)
		"kamelaukion":
			# Bizans memur külahı: silindir, kırmızı
			Props.ball(_head, 0.215, Vector3(0, 0.06, -0.03), hair, Vector3(1.02, 0.9, 1.0), 10)
			Props.cyl(_head, 0.19, 0.26, Vector3(0, 0.27, 0), Color("8a2b22"), Vector3.ZERO, 8, 0.2)
			Props.cyl(_head, 0.2, 0.04, Vector3(0, 0.16, 0), Color("c49a45"), Vector3.ZERO, 8)
		"priest":
			# Ortodoks rahip: saç arkada toplu, siyah silindir başlık (kalymmavchion)
			Props.ball(_head, 0.215, Vector3(0, 0.05, -0.03), hair, Vector3(1.02, 0.95, 1.02), 10)
			Props.cyl(_head, 0.2, 0.3, Vector3(0, 0.28, -0.01), Color("1a1818"), Vector3.ZERO, 12, 0.215)
		"skiadion":
			# Bizans saray memuru (Sfrancis): kubbeli, geniş kenarlı koyu şapka
			Props.ball(_head, 0.215, Vector3(0, 0.06, -0.03), hair, Vector3(1.02, 0.9, 1.0), 10)
			Props.ball(_head, 0.2, Vector3(0, 0.2, 0), Color("22283a"), Vector3(1.0, 0.8, 1.0), 10)
			Props.cyl(_head, 0.34, 0.03, Vector3(0, 0.17, 0), Color("1a1e2c"), Vector3.ZERO, 12)
			Props.cyl(_head, 0.205, 0.04, Vector3(0, 0.2, 0), Color("b08a40"), Vector3.ZERO, 12)
		"plume":
			# Cenevizli komutan: miğfer ve kırmızı sorguç
			Props.cyl(_head, 0.235, 0.22, Vector3(0, 0.22, -0.01), Color("a8aeb6"), Vector3.ZERO, 8, 0.18)
			Props.box(_head, Vector3(0.05, 0.3, 0.2), Vector3(0, 0.44, -0.02), Color("c8262f"), Vector3(-15, 0, 0))
		"bicorne":
			# Yan giyilen iki köşeli şapka + üç renkli kokart (Napolyon)
			Props.ball(_head, 0.1, Vector3(0, 0.27, -0.01), Color("15151a"), Vector3(2.7, 1.2, 0.55), 10)
			Props.cyl(_head, 0.035, 0.012, Vector3(0.14, 0.29, 0.05), Color("2a4ab0"), Vector3(90, 0, 0), 8)
			Props.cyl(_head, 0.02, 0.014, Vector3(0.14, 0.29, 0.056), Color("c42a22"), Vector3(90, 0, 0), 8)
		"laurel":
			# Defne çelengi (Sezar)
			CharKit.hair(_head, hair, hair_style, face_spec.get("head", Vector3(1.0, 1.06, 0.98)))     # bant saçın üstünde
			Props.ring(_head, 0.19, 0.225, Vector3(0, 0.12, 0), Color("4a7a2a"))
			for k in 6:
				var a := TAU * k / 6.0
				Props.ball(_head, 0.035, Vector3(sin(a) * 0.21, 0.13, cos(a) * 0.21), Color("5a8a32"), Vector3(1, 0.5, 1.6), 6)
		"soft_beret":
			# Yumuşak Rönesans beresi (Leonardo)
			Props.cyl(_head, 0.2, 0.06, Vector3(0, 0.2, -0.01), Color("2a1a20"), Vector3(-6, 0, 0), 12, 0.24)
		"mongol":
			# Kürk kenarlı, sivri tepeli Moğol başlığı (Cengiz Han)
			Props.cyl(_head, 0.23, 0.08, Vector3(0, 0.15, 0), Color("3a2a1e"), Vector3.ZERO, 12, 0.22)
			Props.cyl(_head, 0.19, 0.26, Vector3(0, 0.3, 0), Color("a8322a"), Vector3.ZERO, 10, 0.05)
			Props.ball(_head, 0.03, Vector3(0, 0.44, 0), Color("d4a640"), Vector3.ONE, 6)
		"astro":
			# Astronot kaskı: beyaz küre, koyu altın vizör
			# Yüz açıkta, kask okunur: arkası/yanları opak beyaz kabuk (dış çizgili), önde beyaz çerçeveli mavi-altın cam açıklık,
			# boyun halkası, camda parlama çizgisi. Kabuğun ön yüzü yüzün (0.196) arkasında biter.
			Props.ball(_head, 0.262, Vector3(0, 0.09, -0.07), Color("f4f2ec"), Vector3(1.0, 0.93, 1.0), 12)
			Props.ring(_head, 0.15, 0.225, Vector3(0, 0.05, 0.15), Color("f4f2ec"), Vector3(90, 0, 0))
			Props.ball(_head, 0.2, Vector3(0, 0.05, 0.12), Color(0.45, 0.62, 0.8, 0.22), Vector3(1.0, 1.0, 0.75), 12)
			Props.box(_head, Vector3(0.015, 0.1, 0.01), Vector3(-0.09, 0.12, 0.222), Color("ffffff"), Vector3(0, 0, 25), 1.2)
			Props.ring(_head, 0.15, 0.225, Vector3(0, -0.17, 0.0), Color("c8c6c0"))
		"robot":
			# 2150'den robot stajyer: gümüş kubbe, anten, parlayan vizör
			Props.ball(_head, 0.215, Vector3(0, 0.04, -0.01), Color("b8c2cc"), Vector3(1.0, 1.05, 1.0), 10)
			Props.box(_head, Vector3(0.3, 0.07, 0.04), Vector3(0, 0.02, 0.215), Color("3ae0e8"), Vector3.ZERO, 2.0)      # yüzün önünde oturur (içine gömülü değil)
			Props.cyl(_head, 0.008, 0.2, Vector3(0.08, 0.3, -0.02), Color("8a949e"), Vector3(0, 0, -12), 5)
			Props.ball(_head, 0.025, Vector3(0.1, 0.4, -0.02), Color("ff4a3a"), Vector3.ONE, 6, 1.5)
		"uraeus":
			# Altın taç bandı ve alında yılan (Kleopatra)
			CharKit.hair(_head, hair, hair_style, face_spec.get("head", Vector3(1.0, 1.06, 0.98)))     # bant saçın üstünde
			Props.ring(_head, 0.2, 0.225, Vector3(0, 0.1, 0), Color("d4a640"))
			Props.cyl(_head, 0.018, 0.07, Vector3(0, 0.15, 0.2), Color("d4a640"), Vector3(-15, 0, 0), 6)
		"bun":
			Props.ball(_head, 0.215, Vector3(0, 0.05, -0.02), hair, Vector3(1.02, 1.0, 1.02), 10)
			Props.ball(_head, 0.1, Vector3(0, 0.2, -0.16), hair, Vector3.ONE, 8)
		"veil":
			# Gelin: topuz, tepede ince taç, arkaya dökülen beyaz tül duvak
			Props.ball(_head, 0.215, Vector3(0, 0.05, -0.02), hair, Vector3(1.02, 1.0, 1.02), 10)
			Props.cyl(_head, 0.13, 0.04, Vector3(0, 0.23, -0.02), Color("e8d8a0"), Vector3(-10, 0, 0), 10)
			Props.box(_head, Vector3(0.36, 0.95, 0.03), Vector3(0, -0.2, -0.24), Color("f6f4ee"), Vector3(12, 0, 0))
			Props.box(_head, Vector3(0.44, 0.03, 0.26), Vector3(0, 0.2, -0.12), Color("f6f4ee"), Vector3(-8, 0, 0))
		"scarf":
			# Başörtüsü: saçı örter, çenenin altından bağlı
			Props.ball(_head, 0.235, Vector3(0, 0.05, -0.07), scarf, Vector3(1.04, 1.08, 1.04), 10)      # ön yüzü yüzün (0.196) arkasında: yüz açıkta
			Props.ball(_head, 0.08, Vector3(0, -0.2, 0.08), scarf, Vector3(1.2, 0.6, 0.8), 6)
		_:
			if child:
				# Gür, dağınık çocuk saçı: dolgun tepe ve alna düşen perçem
				CharKit.hair_cap(_head, hair, 0.2, 1.4)
				Props.ball(_head, 0.13, Vector3(0.03, 0.14, 0.13), hair, Vector3(1.45, 0.5, 0.75), 8)
			else:
				CharKit.hair(_head, hair, hair_style, face_spec.get("head", Vector3(1.0, 1.06, 0.98)))

	# Parçaları hareketli düğüm başına tek ağda birleştir (60 parça yerine ~9 çizim)
	CharKit.bake(self, [_body, _leg_l, _leg_r, _knee_l, _knee_r, _arm_l, _arm_r, _elbow_l, _elbow_r, _head, _eyes, _brows], [_mouth], [_eyes, _brows])
	if child:
		_head.scale = Vector3.ONE * 1.32
		_head.position.y += 0.04
	if pyjama:
		CharKit.tie(_body, Color("8f2430"))
	_make_rig()
	GDeri_.giydir(self, rig)      # G25: kadro modeli (scripts/npc/g_deri.gd)
	Props.share_meshes = false


## Fatih'in padişah kıyafeti (Nakkaş Sinan Bey ve Bellini portrelerinden): kırmızı kavuğun çevresine sarılmış iri
## beyaz kavuk sarığı, önde mücevherli sorguç ve tüy; samur kürk yakalı ve kürk şeritli kapaniçe (üst kaftan),
## çintemani desenli etek, arkadan sarkan uzun yenler, mücevherli kuşak ve hançer. Başka kimse böyle giyinmez.
func _sultan() -> void:
	var white := Color("f6f2e6")
	var red := Color("c8262f")
	var gold := Color("e0b440")
	var fur := Color("5a3a22")
	# Kavuk: uzun kırmızı külah ve çevresinde iri, yumurta biçimli beyaz sarık
	Props.cyl(_head, 0.12, 0.34, Vector3(0, 0.6, -0.01), red, Vector3.ZERO, 10, 0.08)
	Props.ball(_head, 0.3, Vector3(0, 0.36, -0.02), white, Vector3(1.2, 0.78, 1.15), 12)
	for k in 3:
		Props.ring(_head, 0.3 - k * 0.02, 0.33 - k * 0.02, Vector3(0, 0.25 + k * 0.09, -0.02), Color("e6dcc6"), Vector3(8 - k * 6, 0, 0))
	# Sorguç: altın ve yakut broş, beyaz balıkçıl tüyü
	Props.ball(_head, 0.055, Vector3(0, 0.4, 0.34), gold, Vector3(1, 1, 0.5), 8)
	Props.ball(_head, 0.03, Vector3(0, 0.4, 0.37), Color("b0101a"), Vector3.ONE, 6)
	Props.box(_head, Vector3(0.025, 0.34, 0.08), Vector3(0.0, 0.6, 0.29), white, Vector3(-18, 0, 0))
	Props.box(_head, Vector3(0.02, 0.24, 0.05), Vector3(0.05, 0.57, 0.28), Color("1a1a1a"), Vector3(-22, 0, 12))
	# Kapaniçe: samur kürk yaka ve önde kürk şeritler, kırmızı-altın kaftan
	Props.ring(_body, 0.19, 0.275, Vector3(0, 1.34, 0), fur, Vector3(-6, 0, 0))       # omuz topuna (x ±0.3) ve kalkan kola girmesin
	for sx in [-0.09, 0.09]:
		Kumas.isaretle(Props.box(_body, Vector3(0.07, 1.05, 0.05), Vector3(sx, 0.72, 0.3), fur), Kumas.ETEK, ROBE_UST, ROBE_BOY)       # kalçaya kadar: bacak şeride girmez
	Kumas.isaretle(Props.box(_body, Vector3(0.1, 1.0, 0.04), Vector3(0, 0.72, 0.29), gold.darkened(0.15)), Kumas.ETEK, ROBE_UST, ROBE_BOY)
	# Çintemani: eteğe üçlü altın benekler
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		if absf(wrapf(a, -PI, PI)) < 0.5:
			continue
		for k in 3:
			var off := Vector3(0.035 * (k - 1), 0.02 if k == 1 else 0.0, 0).rotated(Vector3.UP, a)
			Kumas.isaretle(Props.ball(_body, 0.022, Vector3(sin(a) * 0.3, 0.42, cos(a) * 0.3) + off, gold, Vector3(1, 1, 0.5), 5), Kumas.ETEK, ROBE_UST, ROBE_BOY)
	# Mücevherli kuşak ve hançer
	Props.cyl(_body, 0.27, 0.08, Vector3(0, 0.98, 0), gold, Vector3.ZERO, 12)
	Props.ball(_body, 0.035, Vector3(0, 0.98, 0.27), Color("2a8a4a"), Vector3.ONE, 6)
	Props.box(_body, Vector3(0.05, 0.22, 0.03), Vector3(0.12, 0.93, 0.26), gold, Vector3(0, 0, -25))
	# Arkadan sarkan uzun yenler (sallanır)
	for arm in [_arm_l, _arm_r]:
		Kumas.pano(arm, Vector3(0.13, 0.75, 0.05), Vector3(0, -0.42, -0.12), robe if robe.a > 0.0 else red, Vector3.ZERO, Kumas.UC)


## Son Bizans imparatoru XI. Konstantinos Palaiologos: kubbeli altın stemma tacı, iki yanda inci sarkıtlar (pendilia),
## tepede haç; mor kaftanın üstünde çapraz mücevherli altın loros, göğüste Palaiologos'ların çift başlı kartalı,
## ayakta imparatorluk kırmızısı çizmeler (tzangia).
func _basileus() -> void:
	var gold := Color("e0b440")
	var pearl := Color("f4f0e6")
	Props.ball(_head, 0.215, Vector3(0, 0.06, -0.03), hair, Vector3(1.02, 0.9, 1.0), 10)
	Props.cyl(_head, 0.2, 0.1, Vector3(0, 0.19, 0), gold, Vector3.ZERO, 12)
	Props.ball(_head, 0.2, Vector3(0, 0.23, 0), gold, Vector3(1, 0.75, 1), 12)
	for i in 6:
		var a := TAU * i / 6.0
		Props.ball(_head, 0.03, Vector3(sin(a) * 0.205, 0.19, cos(a) * 0.205), Color("b0101a") if i % 2 == 0 else Color("1a7a4a"), Vector3.ONE, 5)
	Props.box(_head, Vector3(0.03, 0.12, 0.03), Vector3(0, 0.43, 0), gold)
	Props.box(_head, Vector3(0.08, 0.03, 0.03), Vector3(0, 0.45, 0), gold)
	for sx in [-1, 1]:
		for k in 4:
			Props.ball(_head, 0.022, Vector3(sx * 0.2, 0.12 - k * 0.055, 0.04), pearl, Vector3.ONE, 5)
	# Loros: omuzdan çapraz inen mücevherli altın kuşak
	for sx in [-1, 1]:
		Kumas.isaretle(Props.box(_body, Vector3(0.1, 0.75, 0.03), Vector3(sx * 0.1, 0.95, 0.27), gold, Vector3(0, 0, sx * 22)), Kumas.ETEK, ROBE_UST, ROBE_BOY)
	Kumas.isaretle(Props.box(_body, Vector3(0.12, 0.6, 0.03), Vector3(0, 0.45, 0.33), gold), Kumas.ETEK, ROBE_UST, ROBE_BOY)
	for k in 5:
		Kumas.isaretle(Props.ball(_body, 0.02, Vector3(0, 0.25 + k * 0.1, 0.35), Color("b0101a") if k % 2 == 0 else Color("1a7a4a"), Vector3.ONE, 5), Kumas.ETEK, ROBE_UST, ROBE_BOY)
	# Çift başlı kartal (Palaiologos arması)
	Props.ball(_body, 0.055, Vector3(0, 1.12, 0.265), gold, Vector3(1.4, 1, 0.3), 6)
	for sx in [-1, 1]:
		Props.ball(_body, 0.025, Vector3(sx * 0.05, 1.19, 0.27), gold, Vector3.ONE, 5)
	# Tzangia: kırmızı imparatorluk çizmeleri
	for leg in [_knee_l, _knee_r]:
		var an := CharKit.ankle_of(leg)
		var off := an.position if an != leg else Vector3.ZERO
		Props.box(an, Vector3(0.14, 0.12, 0.22), Vector3(0, -0.3, 0.04) - off, Color("b0101a"))


## Giovanni Giustiniani Longo: Milano işi tam plaka zırh (göğüslük, omuzluklar), üstte Ceneviz haçlı (Aziz George)
## beyaz tabar, sorguçlu miğfer, belde kılıç.
## 15. yy savunucu miğferi (sivri külah değil): çoğu kettle hat (yuvarlak kubbe + geniş sarkık kenar), kimi sallet
## (arkaya uzanan kuyruk, göz yarıklı ön kenar); altında zincir boyunluk (aventail). Kenar kaşların üstünde.
func _helm() -> void:
	var steel := Color("7e848c")
	var dark := Color("555a62")
	if _kit % 4 == 3:
		# Sallet: kafayı saran kubbe, arkada uzun kuyruk, önde alçak siperlik
		Props.ball(_head, 0.235, Vector3(0, 0.12, -0.02), steel, Vector3(1.0, 0.95, 1.08), 12)
		Props.box(_head, Vector3(0.36, 0.04, 0.22), Vector3(0, 0.02, -0.2), steel, Vector3(-22, 0, 0))
		Props.box(_head, Vector3(0.4, 0.035, 0.08), Vector3(0, 0.1, 0.2), dark, Vector3(8, 0, 0))
		Props.box(_head, Vector3(0.03, 0.02, 0.3), Vector3(0, 0.34, -0.02), dark)
	else:
		# Kettle hat (chapel de fer): kubbe, çevresinde aşağı eğik geniş kenar
		Props.ball(_head, 0.235, Vector3(0, 0.16, -0.01), steel, Vector3(1.0, 0.8, 1.0), 12)
		Props.cyl(_head, 0.33, 0.025, Vector3(0, 0.12, -0.01), steel, Vector3.ZERO, 16, 0.28)       # kenar (eskiden 0.36; en çok %8 küçük)
		Props.cyl(_head, 0.335, 0.012, Vector3(0, 0.107, -0.01), dark, Vector3.ZERO, 16)
		Props.box(_head, Vector3(0.025, 0.03, 0.44), Vector3(0, 0.33, -0.01), dark)
	# Zincir boyunluk: ense ve yanlarda (yüzü, ağzı kapatmaz)
	Props.ball(_head, 0.2, Vector3(0, -0.06, -0.09), Color("5e646c"), Vector3(1.0, 0.75, 0.8), 10)


## Asker zırhı gövdeye: gambeson (kapitone dikiş çizgileri), zincir zırh (gri gövde, zincir etek, önde renkli yelek),
## göğüs zırhı (çelik göğüslük, omuzluklar). team: birliğin rengi (yelek/kuşak).
func _armor(team: Color) -> void:
	var steel := Color("7c828a")
	match armor:
		"gambeson":
			for k in 6:
				Props.box(_body, Vector3(0.44, 0.012, 0.02), Vector3(0, 0.72 + k * 0.1, 0.235 - absf(k - 2.5) * 0.004), team.darkened(0.3))
			Props.box(_body, Vector3(0.012, 0.56, 0.02), Vector3(0, 0.96, 0.245), team.darkened(0.3))
			Kumas.silindir(_body, 0.27, 0.16, Vector3(0, 0.62, 0), team.darkened(0.12), 12, 0.26)
		"mail":
			Kumas.silindir(_body, 0.27, 0.2, Vector3(0, 0.6, 0), Color("565c64"), 12, 0.25)
			Props.box(_body, Vector3(0.36, 0.6, 0.03), Vector3(0, 0.88, 0.24), team)
			Props.box(_body, Vector3(0.4, 0.06, 0.04), Vector3(0, 0.78, 0.25), Color("4a3a2a"))
		"plate":
			Props.ball(_body, 0.25, Vector3(0, 1.0, 0.07), steel, Vector3(0.95, 1.15, 0.72), 12)
			Props.cyl(_body, 0.27, 0.14, Vector3(0, 0.66, 0), steel.darkened(0.1), Vector3.ZERO, 12, 0.25)
			Props.box(_body, Vector3(0.4, 0.05, 0.04), Vector3(0, 0.76, 0.24), Color("4a3a2a"))
	if armor == "plate" or armor == "mail":
		_pauldrons = true


var _pauldrons := false


func _condottiero() -> void:
	var steel := Color("a8aeb6")
	# Armet: başı saran parlak kubbe, alın siperi ve yanak parçaları; tepede kızıl-beyaz tüy demeti arkaya kıvrılır
	# Açık yüzlü: kubbenin alt kenarı kaşların üstünde kalır (eskiden yüzü örtüyor, gözler görünmüyordu)
	Props.ball(_head, 0.245, Vector3(0, 0.19, -0.05), Color("c4cad2"), Vector3(1.0, 0.85, 1.0), 14)
	Props.box(_head, Vector3(0.44, 0.045, 0.08), Vector3(0, 0.165, 0.17), steel.darkened(0.15), Vector3(6, 0, 0))
	for sx: float in [-1.0, 1.0]:
		Props.box(_head, Vector3(0.05, 0.2, 0.2), Vector3(sx * 0.2, -0.04, 0.04), Color("c4cad2"), Vector3(0, 0, sx * -6.0))
	Props.box(_head, Vector3(0.03, 0.03, 0.36), Vector3(0, 0.36, -0.02), steel.darkened(0.2))
	for k in 5:
		var c := Color("c8262f") if k % 2 == 0 else Color("f4f0e6")
		Props.ball(_head, 0.07, Vector3((k - 2) * 0.03, 0.42 + k * 0.012, -0.06 - k * 0.05), c, Vector3(0.7, 1.0, 2.2), 8)
	# Tam takım İtalyan (Milano işi) plaka zırh: parlak göğüslük, boyunluk, kat kat omuzluklar, kolluklar,
	# bel etekliği ve baldır zırhı; sırtta kızıl pelerin, belde kılıç
	var bright := Color("c4cad2")
	for arm in [_arm_l, _arm_r]:
		Props.ball(arm, 0.14, Vector3(0, -0.02, 0), bright, Vector3(1.15, 0.8, 1.15), 12)
		Props.ball(arm, 0.12, Vector3(0, -0.1, 0), steel, Vector3(1.1, 0.55, 1.1), 10)
	for el in [_elbow_l, _elbow_r]:
		Props.cyl(el, 0.078, 0.18, Vector3(0, -0.12, 0), bright, Vector3.ZERO, 10, 0.07)
		Props.ball(el, 0.07, Vector3(0, 0.0, 0), steel, Vector3(1, 0.8, 1), 8)
	Props.ball(_body, 0.26, Vector3(0, 1.0, 0.07), bright, Vector3(0.98, 1.2, 0.75), 14)
	Props.box(_body, Vector3(0.02, 0.4, 0.02), Vector3(0, 1.0, 0.265), Color("e8ecf0"))
	Props.cyl(_body, 0.15, 0.08, Vector3(0, 1.33, 0), steel, Vector3.ZERO, 12, 0.12)
	for k in 3:
		Props.cyl(_body, 0.275 + k * 0.012, 0.07, Vector3(0, 0.74 - k * 0.065, 0), bright.darkened(0.06 * k), Vector3.ZERO, 14, 0.27 + k * 0.012)
	for leg in [_knee_l, _knee_r]:
		Props.cyl(leg, 0.08, 0.3, Vector3(0, -0.14, 0.0), bright, Vector3.ZERO, 10, 0.07)
		Props.ball(leg, 0.075, Vector3(0, 0.0, 0.03), steel, Vector3(1, 1, 1.1), 8)
	# Pelerin: omuzlardan dizlere, arkada hafif açılır
	Kumas.pano(_body, Vector3(0.52, 0.9, 0.03), Vector3(0, 0.84, -0.24), Color("8a1c22"), Vector3(-4, 0, 0), Kumas.PELERIN)      # sallanır
	Props.box(_body, Vector3(0.6, 0.06, 0.2), Vector3(0, 1.3, -0.14), Color("8a1c22"))
	Props.ball(_body, 0.035, Vector3(0.2, 1.3, 0.2), Color("d4a640"), Vector3.ONE, 8)
	Props.box(_body, Vector3(0.05, 0.6, 0.04), Vector3(-0.3, 0.55, 0.12), Color("6a6e74"), Vector3(0, 0, 10))
	Props.box(_body, Vector3(0.16, 0.03, 0.05), Vector3(-0.31, 0.86, 0.12), Color("c49a45"))


## Macar işi kalpak (Urban, Macar elçisi): kürk, kumaş tepe; elçide mücevherli balıkçıl tüyü (forgó) ve tek omza atılmış
## kürk yakalı mente.
func _kalpak() -> void:
	var fur := Color("4a3222")
	Props.cyl(_head, 0.21, 0.24, Vector3(0, 0.22, 0), fur, Vector3.ZERO, 12, 0.19)
	Props.ball(_head, 0.17, Vector3(0.05, 0.36, -0.02), coat.darkened(0.1), Vector3(1, 0.5, 1), 8)
	if apron.a <= 0.0:
		Props.ball(_head, 0.035, Vector3(0.12, 0.26, 0.17), Color("e0b440"), Vector3.ONE, 6)
		Props.box(_head, Vector3(0.02, 0.3, 0.05), Vector3(0.14, 0.42, 0.14), Color("f4f0e6"), Vector3(-10, 0, -15))
		Kumas.pano(_body, Vector3(0.5, 0.85, 0.04), Vector3(-0.08, 0.85, -0.26), coat.darkened(0.25), Vector3(0, 0, -8), Kumas.PELERIN)
		# Çocukta iri kafa boynu örter: kürk yaka çenenin önünden çubuk gibi taşmasın
		if not child:
			Props.ring(_body, 0.18, 0.26, Vector3(-0.06, 1.33, -0.02), fur, Vector3(-8, 0, 12))
		for k in 4:
			Props.ball(_body, 0.025, Vector3(0, 0.75 + k * 0.12, 0.26), Color("e0b440"), Vector3.ONE, 5)


## Osmanlı veziri (Çandarlı Halil, Saruca): padişahınkinden sade, beyaz, yüksek kallavi sarık; sorguçsuz; kürk yakalı
## uzun kaftan.
func _vizier() -> void:
	Props.cyl(_head, 0.16, 0.36, Vector3(0, 0.34, -0.02), Color("f6f2e6"), Vector3.ZERO, 10, 0.12)
	Props.ball(_head, 0.27, Vector3(0, 0.2, -0.02), Color("f3efe4"), Vector3(1.15, 0.72, 1.1), 10)
	Props.ring(_head, 0.27, 0.3, Vector3(0, 0.18, -0.02), Color("e6dcc6"), Vector3(10, 0, 0))
	Props.ring(_body, 0.2, 0.29, Vector3(0, 1.33, 0), Color("6a4a30"), Vector3(-6, 0, 0))
	for arm in [_arm_l, _arm_r]:
		Kumas.pano(arm, Vector3(0.12, 0.6, 0.05), Vector3(0, -0.38, -0.11), robe if robe.a > 0.0 else coat, Vector3.ZERO, Kumas.UC)


## Kardinal Isidoros: geniş kenarlı kırmızı kardinal şapkası (galero) ve sarkan püsküller, kırmızı pelerin (cappa).
func _galero() -> void:
	var red := Color("b3262d")
	Props.ball(_head, 0.215, Vector3(0, 0.06, -0.03), hair, Vector3(1.02, 0.9, 1.0), 10)
	Props.cyl(_head, 0.34, 0.03, Vector3(0, 0.19, 0), red, Vector3.ZERO, 16)       # eskiden 0.38 (%11 küçük)
	Props.cyl(_head, 0.19, 0.1, Vector3(0, 0.25, 0), red, Vector3.ZERO, 12, 0.17)
	for sx in [-1, 1]:
		Kumas.silindir(_head, 0.008, 0.45, Vector3(sx * 0.32, -0.04, 0), red.darkened(0.2), 4, -1.0, Kumas.UC)
		Kumas.isaretle(Props.ball(_head, 0.03, Vector3(sx * 0.32, -0.28, 0), red, Vector3(1, 1.4, 1), 5), Kumas.UC, 0.185, 0.45)
	Props.ball(_body, 0.34, Vector3(0, 1.18, 0), red.darkened(0.05), Vector3(1.0, 0.45, 0.9), 12)
	Props.box(_body, Vector3(0.05, 0.12, 0.02), Vector3(0, 1.08, 0.3), Color("e0b440"))
	Props.box(_body, Vector3(0.1, 0.03, 0.02), Vector3(0, 1.1, 0.3), Color("e0b440"))


## Venedik baylosu Girolamo Minotto: Venedik soylusu; kırmızı toga, yumuşak siyah berretta, omuzda siyah stola.
func _berretta() -> void:
	Props.ball(_head, 0.215, Vector3(0, 0.06, -0.03), hair, Vector3(1.02, 0.9, 1.0), 10)
	Props.ball(_head, 0.22, Vector3(0, 0.2, -0.02), Color("1a1a1e"), Vector3(1.05, 0.5, 1.05), 10)
	Kumas.isaretle(Props.box(_body, Vector3(0.1, 0.8, 0.04), Vector3(0.14, 0.9, 0.26), Color("1a1a1e")), Kumas.ETEK, ROBE_UST, ROBE_BOY)
	Kumas.isaretle(Props.box(_body, Vector3(0.12, 0.5, 0.04), Vector3(0.14, 1.05, -0.26), Color("1a1a1e")), Kumas.ETEK, ROBE_UST, ROBE_BOY)


## ELİ BOŞ İŞÇİ: iş hareketi verilip aleti unutulan kişi havayı dövüyor, boş kazan karıştırıyordu (21o'nun kazıcısı, 31o'da Kadri,
## Bizans'ın ikon ressamı). Yarım saniye sonra eli hâlâ boşsa işin kendi aletini alır. "elbos" meta'sı: bilerek boş
const IS_ALETI := {"hammer": "hammer", "chop": "axe", "dig": "shovel", "sweep": "broom", "saw": "saw", "stir": "ladle", "paint": "brush"}

func _alet_yokla(a: String) -> void:
	if activity != a or rig == null or not _tools.is_empty() or rig._el_dolu(0) or rig._el_dolu(1) or has_meta("elbos") \
			or get_meta("spk", "") == "SPK_NECMI":      # büronun çaycısına 1453'ün kepçesi verilmez
		return
	give_tool("pickaxe" if a == "chop" and get_meta("gderi_tip", "") == "madenci" else str(IS_ALETI[a]))


## Sürekli iş hareketi (Rig.activity): sit, sit_ground, stir, hammer, write, paint, carry, whittle.
## Araçlı işlerde araç ele geçer, iş bitince bırakılır: write (sağ elde kalem, sol elde defter), whittle (sol elde
## yontulan sopa, sağ elde çakı; çekişlerde talaş düşer, sopanın ucu sivrilir).
func set_activity(a: String) -> void:
	if a != activity:
		_drop_tools()
		if activity.begins_with("sit") and not a.begins_with("sit"):
			_kalkti = _t
	activity = a
	if rig:
		rig.activity = a
	if a == "swim" and is_inside_tree():
		(load("res://scripts/player/yuzme.gd") as GDScript).yuzucu(self)      # kulaçta sıçrama ve halka
	if _elbow_r == null:
		return
	if IS_ALETI.has(a) and is_inside_tree():
		get_tree().create_timer(0.5, false).timeout.connect(_alet_yokla.bind(a))
	match a:
		"write":
			# 0.99.140: defter kucakta açık (okuma kitabı gibi: GDeri dizlerin üstüne indirir, sol el kenarında), kamış kalem
			# sağ elde, ucu sağ sayfada. Eskiden defter bebeğin sol dirseğine, kalem sağ dirseğine bebek ölçüsünde bağlıydı:
			# modelin elleri başka yerde, defter ve kalem ellerin arasında havada (17e ders karesi)
			var book := Items.open_book(str(get_meta("okuma_kitabi", "kirmizi")))
			_body.add_child(book)
			book.position = Vector3(0, 0.8, 0.33)
			book.rotation_degrees = Vector3(-34, 22, 0)      # sol dizde, yüzü sol arkaya hafif dönük (GDeri yerleştirir)
			book.scale = Vector3.ONE * 0.62      # defter: 40 cm'lik açık cilt çocuğun kucağından taşıyordu (kenarı yanında)
			var pen := Node3D.new()
			pen.name = "Kalem"
			_elbow_r.add_child(pen)
			pen.position = Vector3(0, -0.29, 0.05)
			# Kamış kalem: ucu -Y'de (GDeri avuçtan sayfaya doğrultur); bebekte eski açısı
			var pc := Props.cyl(pen, 0.005, 0.16, Vector3(0, -0.04, 0), Color("6a4a2c"), Vector3.ZERO, 6, 0.0015)
			pc.name = "Kamis"
			EsyaModel.k38_el(pen, "kamis_kalem", Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0)))
			pen.rotation_degrees = Vector3(70, 0, 0)
			Props.strip_outlines(pen)
			_tools = [book, pen]
		"whittle":
			# Çakı: sağ elde; sopa: sol elde, ucu kendinden öteye. 0.99.139: bıçak oyunun iş aleti (Items.attach_tool: bıçak
			# modeli ve modelin avuç kavraması); sopa kavrama tablosunda "sopa" (avuç dibinde). Önceki elle kurulan çakı ve
			# sopa tabloda yoktu: modelin eli sopanın altında açık, bıçak elsiz duruyordu (17e Fable denetimi)
			var knife := Items.attach_tool(self, "knife", {"hand": "r", "mode": "fix"})
			if knife == null:
				knife = Node3D.new()
				_elbow_r.add_child(knife)
			var stick := Node3D.new()
			_elbow_l.add_child(stick)
			stick.position = Vector3(0, -0.3, 0.05)
			stick.rotation_degrees = Vector3(70, 0, 25)
			Props.cyl(stick, 0.016, 0.62, Vector3(0, 0.22, 0), Color("b89a6a"), Vector3.ZERO, 6)
			_tip = Props.cyl(stick, 0.016, 0.1, Vector3(0, 0.58, 0), Color("e8d8b0"), Vector3.ZERO, 6, 0.004)
			_tip.scale = Vector3(1.0, 0.4, 1.0)
			if EsyaModel.k38_el(stick, "yontma_sopasi") != null:
				# Ucun kökü sopanın kesik ağzında: yontuldukça (_tip.scale.y) dibinden uzar
				_tip = Node3D.new()
				stick.add_child(_tip)
				_tip.position = Vector3(0, 0.525, 0)
				_tip.scale = Vector3(1.0, 0.4, 1.0)
				EsyaModel.k38_el(_tip, "sopa_ucu")
			Props.strip_outlines(stick)       # 0.99.139: soyulmuş dal; kara dış çizgi eski üsluptu (gerçek modeller arasında)
			stick.set_meta("esya_tur", "sopa")
			_tools = [knife, stick]
		"read_ground":
			# Kucakta açık kitap (bağdaş kurmuş okur): sayfalar yüze doğru eğik; arada bir sayfa çevrilir
			var book := Items.open_book(str(get_meta("okuma_kitabi", "")))
			_body.add_child(book)
			book.position = Vector3(0, 0.8, 0.33)
			book.rotation_degrees = Vector3(-38, 0, 0)
			_tools = [book]


## G37 YANA ÇEKİLME (31o, saf kalkarken): yoldan geçen her kişi kenardakini ayrı ayrı itiyordu; birkaçı aynı karede itince kök
## tek karede 20 cm kayıyor, yerden kalkmakta olan (ayağı henüz altında değil) da itiliyordu. Bir karedeki itişlerin toplamı
## tek yürüyenin adımını geçmez; oturan gibi, oturduğu yerden kalkmakta olan da itilmez (KALKIS_BEKLE sn). GDERI_ITIS0=1: eskisi
static var _itis37 := not OS.has_environment("GDERI_ITIS0")
const KALKIS_BEKLE := 1.0
var _kalkti := -9.0
var _itis_kare := -1
var _itis_top := Vector3.ZERO

## G43: yana çekilme bir insan adımıdır. 4 m/sn'lik koşan, duran mızrakçıyı 6,4 m/sn ile (karede 10 cm) ve her karede başka
## yöne itiyordu: gövde sıçrıyor, ayak kayıyor, klip titriyordu (26, yedek bölük). Hız YOL_IVME ile YOL_EN'e çıkar; yön
## tersine dönünce ya da ara verince yeniden durağandan başlar. GDERI_YOL0=1: eskisi
static var _yol43 := not OS.has_environment("GDERI_YOL0")
const YOL_EN := 2.4
const YOL_IVME := 12.0
var _itis_hiz := 0.0
var _itis_t := -9.0
var _itis_yon := Vector3.ZERO
var _itis_dt := 0.0      # son itişten bu yana geçen süre (en çok bir kare + bir fizik adımı)

func _itis_kis(adim: Vector3, en: float) -> Vector3:
	var k := Engine.get_process_frames()
	if k != _itis_kare:
		_itis_kare = k
		_itis_top = Vector3.ZERO
		if _yol43:
			var dt := get_process_delta_time()
			# İten fizik adımında (60 Hz) yürür: yüksek tazelemede araya itişsiz kareler girer, süre son itişten sayılır
			_itis_dt = clampf(_t - _itis_t, dt, dt + get_physics_process_delta_time())
			if _t - _itis_t > maxf(0.12, 3.0 * dt) or _itis_yon.dot(adim) < 0.0:
				_itis_hiz = 0.0
				_itis_dt = dt
			_itis_t = _t
			_itis_yon = adim
			_itis_hiz = minf(_itis_hiz + YOL_IVME * _itis_dt, YOL_EN)
	if _yol43:
		en = minf(en, _itis_hiz * _itis_dt)
	var yeni := (_itis_top + adim).limit_length(maxf(en, _itis_top.length()))
	var d := yeni - _itis_top
	return d if d.length() > 0.0005 else Vector3.ZERO


var _tools: Array[Node3D] = []
var _uzan_w := 0.0                 # reach_to ağırlığı (GDeri el IK'sı)
var _uzan_hedef := Vector3.ZERO
var _uzan_sol := false
var _tip: Node3D
var _shave_t := 0.0


func _drop_tools() -> void:
	for t in _tools:
		if is_instance_valid(t):
			if t.has_meta("tool_tw") and t.get_meta("tool_tw") is Tween:      # alet gidince döngüsü silinmiş alete bakıp hata yazıyordu
				(t.get_meta("tool_tw") as Tween).kill()
			t.queue_free()
	_tools.clear()
	_tip = null
	if has_meta("tool_armed"):
		remove_meta("tool_armed")
		remove_meta("armed")


## Ele iş aleti verir (Items.tool_model: "hammer", "mallet", "axe", "cleaver", "knife", "pickaxe", "shovel", "broom",
## "ladle", "paddle", "brush", "saw", "bucket", "rammer", "chisel"). Kişi boştaysa aletin işine geçer (çekiç → "hammer",
## kazma → "chop", kürek → "dig", süpürge → "sweep", kepçe → "stir", fırça → "paint", testere → "saw"); opts "activity"
## başka iş seçer. İş değişince (set_activity) alet kalkar. opts: "hand" ("l"), "aim" (kişinin yerelinde iş noktası;
## "aim_world": true ise dünya noktası), "two_hands", "scale". set_activity'DEN SONRA çağırın (önce çağrılırsa iş
## değişiminde düşer). Örnek: usta.give_tool("hammer"); kadri.set_activity("chop"); kadri.give_tool("cleaver")
func give_tool(kind: String, opts := {}) -> Node3D:
	if _elbow_r == null:
		ready.connect(func(): give_tool(kind, opts), CONNECT_ONE_SHOT)
		return null
	var act: String = opts.get("activity", "")
	if act == "" and activity == "":
		act = str((Items.TOOLS.get(kind, [""]) as Array)[0])
	if act != "" and act != activity:
		set_activity(act)
	var t := Items.attach_tool(self, kind, opts)
	if t:
		_tools.append(t)
		if not has_meta("armed"):
			set_meta("armed", true)          # boşta kıpırdanma / yürüyüş kolu aleti gövdeye sokmasın
			set_meta("tool_armed", true)
	return t


## W20 FX-E (3. tur, #3c): elindeki tek elli alet dünyadaki bu noktaya vurur (Rig._vurus)
func is_hedefi(dunya: Vector3) -> void:
	if rig == null:
		ready.connect(func(): is_hedefi(dunya), CONNECT_ONE_SHOT)
		return
	for t in _tools:
		if is_instance_valid(t) and (t as Node3D).get_parent() == rig.elbow_r:
			rig.is_alet = t
			rig.is_hedef = dunya


## Eldeki iş aletlerini bırakır (iş sürer).
func drop_tools() -> void:
	_drop_tools()


## Yontarken: her itişte bir talaş kıvrımı bıçağın ucundan yere düşer (yerde birikir), sopanın ucu sivrilir.
func _whittle_tick(delta: float) -> void:
	_shave_t += delta
	if _shave_t < 1.0 / 0.9 or _tools.size() < 2 or not is_instance_valid(_tools[0]) or talking:
		return
	_shave_t = 0.0
	if _tip:
		_tip.scale.y = minf(1.6, _tip.scale.y + 0.05)
	var par := get_parent() as Node3D
	if par == null:
		return
	# 0.99.139: talaş bıçağın ağzından kopar (bıçak modelinin ağız ucu: aletin +Y'si) ve kıvrık bir halkadır; düz beyaz
	# kutu, gizli bebeğin elinden doğup modelin göğsünün önünde havada görünüyordu (17e Vlad karesi)
	var kn := _tools[0] as Node3D
	# Bıçağın ağzı iş aletinin +Z'sinde (Items.attach_tool: sap avuçta, ağız ileride)
	var from := kn.global_position + kn.global_basis.z.normalized() * 0.12 * global_basis.get_scale().y
	var curl := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.006
	tm.outer_radius = 0.011
	tm.rings = 8
	tm.ring_segments = 5
	curl.mesh = tm
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color("b89568")       # taze ahşap talaşı (güneşte beyaz çizgi gibi parlamasın)
	cm.roughness = 0.9
	curl.material_override = cm
	curl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	par.add_child(curl)
	curl.position = par.to_local(from)
	curl.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
	curl.scale = Vector3(1.0, 0.45, 1.0)
	curl.set_meta("transient", true)
	var land := par.to_local(Vector3(from.x + randf_range(-0.15, 0.15), global_position.y + 0.004, from.z + randf_range(-0.15, 0.15)))
	var tw := curl.create_tween()
	tw.tween_property(curl, "position", land, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(curl, "rotation:y", curl.rotation.y + 3.0, 0.45)
	# Yerde en çok 40 talaş: eskiler kaybolur
	_shavings.append(curl)
	if _shavings.size() > 40:
		var old: Node3D = _shavings.pop_front()
		if is_instance_valid(old):
			old.queue_free()


var _shavings: Array[Node3D] = []
var _read_t := 0.0


## Okurken: Rig'in sağ eli sayfaya uzandığı anda (t * 0,18'in her turunda) kucaktaki kitabın bir sayfası çevrilir.
func _read_tick(delta: float) -> void:
	_read_t += delta
	if _read_t < 1.0 / 0.18 or _tools.is_empty() or not is_instance_valid(_tools[0]) or talking:
		return
	_read_t = 0.0
	Items.flip_pages(_tools[0], 1, 0.45)
	Audio.sfx_at("kitap", self, -18.5)


## Yontarken sopa sol elden sağ eldeki bıçağa doğru uzanır (iki el ne yapıyorsa sopa ona göre durur; bıçak sopanın
## üstünde kayar). Her kare.
func _aim_stick() -> void:
	if _tools.size() < 2 or not is_instance_valid(_tools[0]) or not is_instance_valid(_tools[1]):
		return
	var st: Node3D = _tools[1]
	var a := st.global_position
	var b := (_tools[0] as Node3D).global_position
	var d := b - a
	if d.length() < 0.05:
		return
	var y := d.normalized()
	var x := y.cross(Vector3.UP)
	if x.length() < 0.1:
		x = y.cross(Vector3.FORWARD)
	x = x.normalized()
	st.global_basis = Basis(x, y, x.cross(y).normalized()).scaled(Vector3.ONE * scale.x)


## Sağ (ya da sol) el dünyadaki bir noktaya uzanır (raftan kitap almak, şişi ızgaraya koymak, birine bir şey vermek),
## bir an orada kalır, geri çekilir. Kol IK'si: Rig.reach.
func reach_to(target: Vector3, hold := 0.4, left := false) -> void:
	if rig == null or not is_inside_tree():
		return
	var arm := _arm_l if left else _arm_r
	var el := _elbow_l if left else _elbow_r
	if arm == null or el == null:
		return
	var turned := await Stage.work_turn(self, target)      # look_target gövdeyi başka yöne çevirdiyse önce hedefe döner
	if not is_inside_tree():
		return
	rig.lock += 1
	var r0 := arm.rotation
	var e0 := el.rotation
	Rig.reach(arm, el, target, Vector3.DOWN + global_transform.basis.x * (-0.6 if left else 0.6))
	var r1 := arm.rotation
	var e1 := el.rotation
	arm.rotation = r0
	el.rotation = e0
	# Otomatik testte hızlı; ara bölümün canlı çekiminde (shots17) gerçek hızda: uzanış karede görünsün
	var fast := GameState.autotest and not GameState.flags.has("shots17")
	var tw := create_tween()
	# 0.99.140: model eli uzanılan noktaya IK ile gider (GDeri; bebeğin kol açısı modelde eli 10-20 cm yana düşürüyordu)
	_uzan_hedef = target
	_uzan_sol = left
	tw.tween_property(arm, "rotation", r1, 0.05 if fast else 0.35).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(el, "rotation", e1, 0.05 if fast else 0.35)
	tw.parallel().tween_property(self, "_uzan_w", 1.0, 0.05 if fast else 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.05 if fast else hold)
	tw.tween_callback(func() -> void: rig.uzandi = Time.get_ticks_msec())
	tw.tween_property(arm, "rotation", r0, 0.05 if fast else 0.3).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(el, "rotation", e0, 0.05 if fast else 0.3)
	tw.parallel().tween_property(self, "_uzan_w", 0.0, 0.05 if fast else 0.3).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_uzan_w = 0.0
	rig.lock = maxi(0, rig.lock - 1)
	if turned:
		Stage.work_end(self)


## W20 FX-E: geri alma bayrağı (GDERI_FXE0=1 bu dalın bütün değişikliklerini kapatır)
static var FXE := not OS.has_environment("GDERI_FXE0")
## W20 FX-E (3. tur, #3b): kucaktaki yükün ağırlığını dengeleyen geri eğim (rad; Rig.yuk_egim)
static var FX3E_EGIM := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3EEGIM0")
const YUK_EGIM := {"barrel": 0.1, "sack": 0.09, "earth": 0.08, "crate": 0.07, "basket": 0.05}
static var FXE_FICI := FXE and not OS.has_environment("GDERI_FXEFICI0")


## W20 FX-E onarım (çürütücü önemli: toprak sepeti oyunda hiç görülmemişti): ilk oyun şeridinde (26 biz-mizrakci) toprak, basık
## tek renk küreydi: ağızda düz, kontur çizgili kara disk okunuyordu. Şimdi kesekli tümsek: iki sıklıkta gürültü, üstünde
## gömülü kesekler, zeminin kendi toprak dokusu (zemin_el dizisi), kenara doğru koyulaşan köşe rengi. Ağ bir kez kurulur.
## GDERI_FX3E0=1 / GDERI_FX3ETOPRAK0=1: eski küre
static var FX3E_TOPRAK := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3ETOPRAK0")
static var _toprak_m: ArrayMesh
const TOPRAK_R := 0.236          # sepet ağzının iç yarıçapı (m)
const TOPRAK_TABAN := 0.085      # kenarda toprağın yüksekliği (yük uzayı; sepetin ağız halkası 0,115'te)
const TOPRAK_BOY := 0.125        # tümseğin kenardan tepesine boyu

static func _toprak_agi() -> ArrayMesh:
	if _toprak_m == null:
		_toprak_m = toprak_kur()
	return _toprak_m


## buyut: ağın sonradan kaç kat büyütüleceği (yerdeki yığın). Kesekler, pürüz ve doku gerçek boyunda kalır.
static func toprak_kur(buyut := 1.0) -> ArrayMesh:
	var gr := FastNoiseLite.new()
	gr.seed = 7
	gr.frequency = 9.0
	var rs := RandomNumberGenerator.new()
	rs.seed = 41
	var kesek: Array = []      # [x, z, yarıçap, boy]
	for i in (26 if buyut == 1.0 else 70):
		var a := rs.randf() * TAU
		var r := sqrt(rs.randf()) * TOPRAK_R * 0.9
		kesek.append([cos(a) * r, sin(a) * r, rs.randf_range(0.014, 0.034) * (1.0 if buyut == 1.0 else 2.2 / buyut), rs.randf_range(0.5, 0.95)])
	var boy := func(x: float, z: float) -> float:
		var r := Vector2(x, z).length() / TOPRAK_R
		var y := TOPRAK_TABAN + TOPRAK_BOY * pow(maxf(0.0, 1.0 - r * r), 0.8)
		y += (gr.get_noise_2d(x, z) * 0.014 + gr.get_noise_2d(x * 3.1 + 5.0, z * 3.1) * (0.006 if buyut == 1.0 else 0.003)) * (1.0 - 0.6 * r)
		for k: Array in kesek:
			var u := Vector2(x - k[0], z - k[1]).length() / float(k[2])
			if u < 1.0:
				y = maxf(y, y + sqrt(1.0 - u * u) * float(k[2]) * float(k[3]))
		return y
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const HAL := 20
	const DIL := 48
	for h in HAL + 1:
		for d in DIL:
			var r := TOPRAK_R * float(h) / HAL
			var a := (d + 0.5 * (h % 2)) * TAU / DIL
			var x := cos(a) * r
			var z := sin(a) * r
			var y: float = boy.call(x, z)
			var e := 0.012
			var ort: float = (boy.call(x + e, z) + boy.call(x - e, z) + boy.call(x, z + e) + boy.call(x, z - e)) * 0.25
			var g := clampf(1.0 + (y - ort) * 26.0, 0.62, 1.25) * lerpf(1.0, 0.6, smoothstep(0.82, 1.0, float(h) / HAL))      # çukur koyu
			st.set_color(Color(g, g, g))
			st.set_uv(Vector2(x, z) * 2.6 * (1.0 if buyut == 1.0 else buyut * 0.45) + Vector2(0.5, 0.5))
			st.add_vertex(Vector3(x, y, z))
	for h in HAL:
		for d in DIL:
			var a0 := h * DIL + d
			var a1 := h * DIL + (d + 1) % DIL
			var b0 := a0 + DIL
			var b1 := a1 + DIL
			var tek := h % 2 == 1
			for i: int in ([a0, b1, b0, a0, a1, b1] if tek else [a0, a1, b0, a1, b1, b0]):
				st.add_index(i)
	st.generate_normals()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_disabled;
uniform sampler2DArray d_renk : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float var_mi = 0.0;
void fragment() {
	vec3 t = mix(vec3(0.36, 0.27, 0.19), texture(d_renk, vec3(UV, 2.0)).rgb, var_mi);
	t = mix(vec3(dot(t, vec3(0.3, 0.59, 0.11))), t, 0.6);      // doku turuncu; gündüz baharat gibi okunuyordu
	ALBEDO = t * vec3(0.88, 0.8, 0.78) * COLOR.rgb;      // 0,5 çarpanla gece sahnesinde (26) ağız simsiyah boşluktu
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	var dr = load("res://assets/textures/zemin_el/zemin_renk.jpg")
	if dr is TextureLayered:
		m.set_shader_parameter("d_renk", dr)
		m.set_shader_parameter("var_mi", 1.0)
	st.set_material(m)
	return st.commit()


## Önünde yük taşır (sandık, sepet ya da çuval) ve "carry" hareketine geçer.
func carry(kind := "crate") -> void:
	var c := Node3D.new()
	# Yük gövdenin (yarıçap 0.25) ÖNÜNDE durur: merkez z = gövde yüzü + yük yarı derinliği + küçük aralık (eskiden 0.34'te
	# yükün arka yarısı göğse/kaftana giriyordu). Kollar yükü yanlarından sarar (Rig._carry_arms).
	var load_z := {"basket": 0.5, "sack": 0.5, "earth": 0.52, "barrel": 0.52, "crate": 0.45, "tray": 0.5}.get(kind, 0.5) as float
	c.position = Vector3(0, 1.02, load_z)
	_body.add_child(c)
	_carried = c
	c.set_meta("yuk_tur", kind)      # G27: kadro modelinin kucak tutuşu (g_deri.gd _kucak) yükün yanının eğriliğini seçer
	match kind:
		"basket":
			Props.cyl(c, 0.2, 0.2, Vector3.ZERO, Color("b8904a"), Vector3.ZERO, 8, 0.24)
			if not EsyaModel.acik():      # modelli yolda boş hasır sepet (meyveler beş kenarlı küreydi)
				for i in 4:
					Props.ball(c, 0.06, Vector3(-0.08 + (i % 2) * 0.16, 0.12, -0.05 + (i / 2) * 0.1), [Color("d83a2a"), Color("e8a020"), Color("8ab840")][i % 3], Vector3.ONE, 5)
		"sack":
			Props.ball(c, 0.2, Vector3(0, 0.04, 0), Color("c8b48a"), Vector3(1.2, 0.9, 0.9), 6)
		"tray":
			# Bakır sini: kuşbaşı kuzu ve doğranmış soğan (matbahtan). İki elin arasında taşınır (_process her karede
			# ellerin ortasına koyar: eskiden göğsün önünde, ellerin altında havada duruyordu, Radu)
			c.set_meta("between_hands", true)
			_sini_k = 0.0
			Props.cyl(c, 0.24, 0.025, Vector3.ZERO, Color("b87333"), Vector3.ZERO, 14)
			Props.cyl(c, 0.245, 0.012, Vector3(0, 0.016, 0), Color("d08a48"), Vector3.ZERO, 14)
			for i in 9:
				var a := i * 2.4
				Props.box(c, Vector3(0.05, 0.04, 0.05), Vector3(cos(a) * 0.13 * (0.4 + (i % 3) * 0.3), 0.035, sin(a) * 0.12 * (0.4 + (i % 3) * 0.3)),
					Color("a83a32") if i % 3 != 2 else Color("f0e6d0"), Vector3(0, i * 23, 0))
		"earth":
			# Toprak sepeti (sur onarımı, hendek dolgusu): örgü sepet, üstü tümsek toprak
			Props.cyl(c, 0.22, 0.26, Vector3.ZERO, Color("9a7a48"), Vector3.ZERO, 8, 0.27)
			if EsyaModel.acik() and FX3E_TOPRAK:
				var tm := MeshInstance3D.new()
				tm.mesh = _toprak_agi()
				tm.name = "Toprak"
				c.add_child(tm)
			elif EsyaModel.acik():
				# Modelli yolda hasır sepetin içinde yumuşak toprak tümseği (altı kenarlı küre köşeli görünüyordu)
				var t := Props.ball(c, 0.2, Vector3(0, 0.15, 0), Color("5a4630"), Vector3(1, 0.4, 1), 16)
				t.name = "Toprak"
			else:
				Props.ball(c, 0.24, Vector3(0, 0.13, 0), Color("5a4630"), Vector3(1, 0.45, 1), 6)
		"barrel":
			if FXE_FICI:
				# W20 FX-E: fıçı DİK, göğse/karna dayalı kucaklanır (gerçek taşıma: fıçı gövdeye yaslanır, kollar yanlarından
				# sarar, eller yüzeyin önüne kıvrılır). Eskiden uzun ekseni ileri yatıktı: eller düz uçlara (yarıçap 0,5) yapışık,
				# avuç fıçının üstünde düz görünüyordu (26 biz-erkek). Merkez dirsek bandında (g_deri _kucak KUCAK_ALT)
				c.position.y = 1.06
				c.set_meta("fici_dik", true)
				Props.cyl(c, 0.2, 0.46, Vector3.ZERO, Color("7a5634"), Vector3.ZERO, 10)
				for y: float in [-0.14, 0.14]:
					Props.cyl(c, 0.205, 0.04, Vector3(0, y, 0), Color("3a3634"), Vector3.ZERO, 10)
			else:
				Props.cyl(c, 0.2, 0.46, Vector3(0, 0.05, 0), Color("7a5634"), Vector3(90, 0, 0), 10)
				for z: float in [-0.14, 0.14]:
					Props.cyl(c, 0.205, 0.04, Vector3(0, 0.05, z), Color("3a3634"), Vector3(90, 0, 0), 10)
		"plank":
			# Omuzda: sağ omzun üstünde, gövdeye paralel (gövdenin ve başın dışında), arka ucu biraz aşağıda
			c.position = Vector3(0.3, 1.43, 0.0)
			Props.box(c, Vector3(0.22, 0.06, 2.4), Vector3(0, 0, -0.15), Color("8a6440"), Vector3(-4, 0, 0))
			set_meta("shoulder_load", true)
		_:
			Props.box(c, Vector3(0.4, 0.3, 0.3), Vector3.ZERO, Color("8a6440"))
	EsyaModel.yuk(c, kind)
	if rig and FX3E_EGIM:
		rig.yuk_egim = float(YUK_EGIM.get(kind, 0.0))
	set_activity("carry")


var _carried: Node3D


## Taşıdığı yükü bırakır: yük dünyada (kişinin ebeveyninde) olduğu yerde kalır ve döner (sahne onu bir yere koyar ya da siler).
func drop_carry() -> Node3D:
	if not is_instance_valid(_carried):
		_carried = null
		return null
	var c := _carried
	_carried = null
	var gt := c.global_transform
	c.get_parent().remove_child(c)
	get_parent().add_child(c)
	c.global_transform = gt
	remove_meta("shoulder_load")
	if activity == "carry":
		set_activity("")
	return c


## W19M onarım 2 (plan adım 16 "drop_carry elle"; çürütücü mv2: ara bölüm Edirne'de Radu'nun sinisi elinden kalkıp 1,23 m
## ötedeki kütüğe 0,4 sn'de uçuyordu): iki elin arasında taşınan yükü (between_hands) elleriyle bir yere koyar. Önce yere
## döner (sinüs), çömelip öne eğilir, kollar (Rig.reach) yükü hedefe indirir (yük elleri izler: _process), yük bırakılır,
## sonra doğrulur. Döner: bırakılan yük. GDERI_YUKELLE0=1 (ya da hızlı otomatik test): eski yol, yük elden hedefe uçar
static var YUK_ELLE := not OS.has_environment("GDERI_YUKELLE0")
## İniş ve doğrulma (sn). Kütük üstü (0,68 m) taşıma yüksekliğinin (1,02) 0,34 m altında: bebek kolu (0,52) gövdeden
## 0,5 m öndeki yüke ancak dizler kırılıp kalçadan öne eğilince yetişir. Stüdyo y3 (30 fps, kütük 0,52 m önde): boyun 18 cm
## iner, 29 cm öne gider; sini kare başı ≤ 2,9 cm, el ≤ 4,5 cm, ayak ≤ 1,8 cm (Radu 0,86 ölçek y3r: 2,2 / 4,2 / 1,5)
const YUK_IN := 0.8
const YUK_KALK := 0.7
## Çömelme ve eğilme adımları (kalça inişi m, öne eğilme rad): eller hedefe YUK_PAY'dan yakın olana dek derinleşir
const YUK_COMEL := [Vector2(0.06, 0.3), Vector2(0.1, 0.38), Vector2(0.14, 0.46), Vector2(0.18, 0.54), Vector2(0.22, 0.6), Vector2(0.26, 0.66)]
const YUK_PAY := 0.015
## SİNİ KARNIN ÖNÜNDE: sini iki elin tam ortasındaydı; göbekli ya da kalın kaftanlı modelde arka kenarı karnın, ön kollar göğsün içinde
## kalıyordu. Modelin karnı ölçülür (GDeri.karin_z), sini ellerden o kadar öne kayar. GDERI_SINION0=1: eskisi
static var SINI_ON := not OS.has_environment("GDERI_SINION0")
const SINI_R := 0.245
var _sini_k := 0.0
const SINI_KAY := 0.05      # m: sini ellerin ortasından en çok bu kadar önde

func _sini_one(dt: float) -> void:
	var g = get_node_or_null("GDeri")
	if g == null or rig == null:
		return
	var kz: float = g.karin_z(1.02)
	if kz < 0.0:
		return
	var yer := to_local(_carried.global_position)
	var fark := kz + SINI_R * _carried.global_basis.get_scale().x / maxf(global_basis.get_scale().x, 0.01) + 0.008 - yer.z
	_sini_k = move_toward(_sini_k, clampf(fark, 0.0, SINI_KAY), 0.12 * dt)      # ele alınırken sıçramasın
	_carried.global_position += global_basis.z.normalized() * _sini_k


## Ellerin avuç noktası (between_hands yükü bunların ortasına konur: _process)
const YUK_EL := Vector3(0, -0.28, 0.04)
## Bırakışta model kolunun kucak tutuşundan bebek koluna kayış süresi (sn): 15,9 cm'lik dal farkı 0,4 sn'de kare başı
## en çok ~2 cm (30 fps, sinüs tepesi 1,57 × 15,9 / 12 kare)
const YUK_BIRAK := 0.4


func put_carry(yer: Vector3) -> Node3D:
	var c := _carried
	var elle := YUK_ELLE and is_inside_tree() and rig != null and is_instance_valid(c) and c.has_meta("between_hands") \
			and _arm_l != null and _arm_r != null and _elbow_l != null and _elbow_r != null and _leg_l != null \
			and _leg_r != null and _knee_l != null and _knee_r != null and not (GameState.autotest and not GameState.pace)
	if not elle:
		var t := drop_carry()
		if t:
			var tt := t.create_tween()
			tt.tween_property(t, "global_position", yer, 0.05 if GameState.autotest else 0.4)
			tt.parallel().tween_property(t, "global_rotation", Vector3.ZERO, 0.05 if GameState.autotest else 0.4)
		return t
	rig.lock += 1
	look_target = null
	# Yere dön (yükün ortası hedefin üstüne gelsin: kişi hedefin yanında durur)
	var to := yer - global_position
	var y0 := global_rotation.y
	var fark := wrapf(atan2(to.x, to.z) - y0, -PI, PI)
	if absf(fark) > 0.05:
		var td := create_tween()
		td.tween_method(func(a: float): global_rotation = Vector3(0, y0 + fark * a, 0), 0.0, 1.0,
				PI / 2.0 * absf(fark) / 3.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await td.finished
		if not is_instance_valid(c) or not is_inside_tree():
			rig.lock = maxi(0, rig.lock - 1)
			return drop_carry()
	var dugum: Array[Node3D] = [_body, _leg_l, _leg_r, _knee_l, _knee_r, _arm_l, _arm_r, _elbow_l, _elbow_r]
	var once: Array = []
	var simdi: Array = []
	for n in dugum:
		simdi.append([n.position, n.rotation])
		once.append(rig.dik_poz(n))
	var hl := _elbow_l.global_transform * YUK_EL
	var hr := _elbow_r.global_transform * YUK_EL
	var yari := (hl - hr) * 0.5
	yari.y = 0.0
	var el_y := (hl.y + hr.y) * 0.5 - c.global_position.y
	var L := -_knee_l.position.y * 2.0
	var x := global_transform.basis.x.normalized()
	var son: Array = []
	# Gövdenin dönme noktası ayakta (zemin): öne eğilince kalça öne kayıyordu, model ayakları kişi uzayında 22 cm öne
	# kaydı (stüdyo y1); Rig'in "doze"u gibi kalça (bacak kökü) çevresinde döndürülür
	var h := _leg_l.position.y
	for cm: Vector2 in YUK_COMEL:
		# Kalça cm.x iner: uyluk öne, baldır geri a kadar (ayak yerinde); gövde cm.y öne eğilir, bacaklar onu geri alır
		var a := acos(clampf(1.0 - cm.x / maxf(L, 0.1), -1.0, 1.0))
		_body.position.y = (once[0][0] as Vector3).y - cm.x + h * (1.0 - cos(cm.y))
		_body.position.z = (once[0][0] as Vector3).z - h * sin(cm.y)
		_body.rotation.x = cm.y
		_leg_l.rotation.x = -(a + cm.y)
		_leg_r.rotation.x = -(a + cm.y)
		_knee_l.rotation.x = 2.0 * a
		_knee_r.rotation.x = 2.0 * a
		var rl := Rig.reach(_arm_l, _elbow_l, yer + yari + Vector3(0, el_y, 0), Vector3.DOWN + x * 0.6)
		var rr := Rig.reach(_arm_r, _elbow_r, yer - yari + Vector3(0, el_y, 0), Vector3.DOWN - x * 0.6)
		son = []
		for n in dugum:
			son.append([n.position, n.rotation])
		if maxf(rl, rr) < YUK_PAY:
			break
	for i in dugum.size():
		dugum[i].position = simdi[i][0]
		dugum[i].rotation = simdi[i][1]
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in dugum.size():
		tw.tween_property(dugum[i], "position", son[i][0], YUK_IN)
		tw.tween_property(dugum[i], "rotation", son[i][1], YUK_IN)
	if _head:
		tw.tween_property(_head, "rotation:x", 0.25, YUK_IN)
	await tw.finished
	# Bırakınca GDeri kolu kucak tutuşundan (g_deri _kucak: eller sininin kenarında) bebeğin koluna geçer: el tek karede
	# 15,9 cm sıçrıyordu (stüdyo y2 k84); kol iki dal arasında YUK_BIRAK'ta kayar (elden ele devirdeki _el_karis)
	_el_karis_bas(YUK_BIRAK)
	var t := drop_carry()
	if t and is_instance_valid(t):
		# Kalan pay (Rig.reach artığı, ≤ YUK_PAY) yüzeye oturur
		var tt := t.create_tween()
		tt.tween_property(t, "global_position", yer, 0.12).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.15, false).timeout
	if not is_inside_tree():
		rig.lock = maxi(0, rig.lock - 1)      # W19M4: ağaçtan çıkan (yeniden eklenebilen) kişi kilitli kalmasın
		return t
	var tw2 := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in dugum.size():
		tw2.tween_property(dugum[i], "position", once[i][0], YUK_KALK)
	tw2.tween_property(_body, "rotation", Vector3.ZERO, YUK_KALK)
	for n: Node3D in [_leg_l, _leg_r, _knee_l, _knee_r]:
		tw2.tween_property(n, "rotation", Vector3.ZERO, YUK_KALK)
	tw2.tween_property(_arm_l, "rotation", Vector3(0, 0, -rig.arm_rest_z), YUK_KALK)
	tw2.tween_property(_arm_r, "rotation", Vector3(0, 0, rig.arm_rest_z), YUK_KALK)
	tw2.tween_property(_elbow_l, "rotation", Vector3(-0.14, 0, 0), YUK_KALK)
	tw2.tween_property(_elbow_r, "rotation", Vector3(-0.14, 0, 0), YUK_KALK)
	if _head:
		tw2.tween_property(_head, "rotation:x", 0.0, YUK_KALK)
	await tw2.finished
	rig.lock = maxi(0, rig.lock - 1)
	return t


func _make_rig() -> void:
	rig = Rig.new(self, {"body": _body, "head": _head, "arm_l": _arm_l, "arm_r": _arm_r, "leg_l": _leg_l,
		"leg_r": _leg_r, "eyes": _eyes, "brows": _brows, "arm_rest_z": 0.1,
		"knee_l": _knee_l, "knee_r": _knee_r, "elbow_l": _elbow_l, "elbow_r": _elbow_r})
	rig.activity = activity
	if FX3E_EGIM and is_instance_valid(_carried):
		rig.yuk_egim = float(YUK_EGIM.get(str(_carried.get_meta("yuk_tur", "")), 0.0))


const UzakAdim := preload("res://scripts/npc/uzak_adim.gd")
var _uzak := UzakAdim.new()

## Adımı seyreltilebilir mi: elleri arasında yük taşıyan, yontan, yol açması süren ve kadrajda iş yapan (sallanan alet, el işi) her karede
func _uzak_olur() -> bool:
	return (UzakAdim.Sira.acik or _yol_kalan.is_empty()) and not (_carried != null and is_instance_valid(_carried) and _carried.has_meta("between_hands")) \
			and activity != "whittle" and activity != "read_ground" and (UzakAdim.Sira.acik or activity == "" or rig == null or rig.kadraj_disi or DURAN_IS.has(activity))

const DURAN_IS := {"sit": 1, "lie": 1, "sleep": 1, "dead": 1, "guard": 1}


## Konuşma kartının stüdyo kopyası (PortraitStudio): kart kapanınca da modeli bölüm boyunca her karede yürüyordu (kişi başına ~0,8 ms,
## 30o'da iki kopya). Kart kapandıktan PORTRE_UYKU sn sonra (ağzı kapanmış, pozu dinlenmiş) uyur; show_for process_mode'u açarak uyandırır
const PORTRE_UYKU := 1.0
var _portre := false
var _portre_t := 0.0

func _portre_uyur(delta: float) -> bool:
	var vp := get_viewport() as SubViewport
	if vp == null or vp.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_portre_t = 0.0
		return false
	_portre_t += delta
	if _portre_t < PORTRE_UYKU:
		return false
	_portre_t = 0.0
	process_mode = Node.PROCESS_MODE_DISABLED
	return true


func _process(delta: float) -> void:
	if _portre and _portre_uyur(delta):
		return
	if _yerel != null:
		_yerel.call(&"person__process", self, delta)
		return
	if GameState.autotest:
		Unclip.walk_audit(self)
	var kare_dt := delta
	if _uzak_olur():      # modeli bu karede çizilmeyecek uzak/kadraj dışı kişi: adımı modelin karesinde, birikmiş süreyle
		delta = _uzak.sure(self, delta)
		if delta < 0.0:
			if UzakAdim.Sira.acik and (position != _last_lpos or not _yol_kalan.is_empty()):
				_clear_way(kare_dt)      # yürüyen yolunu her karede açar (itilen, birikmiş süreyle tek adımda sıçramasın)
			return
		_t += _uzak.atlanan
	else:
		_uzak.her_kare(self)
	_t += delta
	if _carried and is_instance_valid(_carried) and _carried.has_meta("between_hands") and _elbow_l and _elbow_r:
		var hl := _elbow_l.global_transform * Vector3(0, -0.28, 0.04)
		var hr := _elbow_r.global_transform * Vector3(0, -0.28, 0.04)
		_carried.global_position = (hl + hr) * 0.5 + Vector3(0, -0.03, 0)
		_carried.global_basis = Basis(Vector3.UP, global_rotation.y).scaled(_carried.global_basis.get_scale())
		if SINI_ON:
			_sini_one(delta)
	Unclip.rest_settle(self, _rest, delta)
	if not _busy and activity != "dead" and not has_meta("yigilma"):      # ölü sallanmaz (yerde yatanın gövdesi iki yana yalpalıyor, modeli de boşuna yürüyordu); yığılan/yatan bez bebeğin gövdesini sallamaz (scripts/npc/yigilma.gd)
		_body.rotation.z = sin(_t * 1.1) * 0.02
	_ambient_chat(delta)
	if activity == "whittle":
		_whittle_tick(delta)
		_aim_stick()
	elif activity == "read_ground":
		_read_tick(delta)
	# Yürüyen herkes gittiği yöne bakar (sahne betiği bir yöne döndürmüş olsa da geri geri yürünmez)
	if _last_pos == Vector3.INF:
		_last_pos = position
	var mv := position - _last_pos      # yerel: taşıyıcı (gemi) hareketi yürüme sayılmaz
	_last_pos = position
	if delta > 0.0:
		# Fizik adımında (60 Hz) yürütülen, yüksek tazelemede çoğu karede kımıldamaz: hız son kımıldamadan bu yana ölçülür
		# (240 Hz'de dört karede bir 4 kat hızlı, öbür üçünde duruyor sayılıyordu: yön ve bakış gidip geliyor)
		_mv_dt += delta
		var kim := Vector2(mv.x, mv.z).length() > 0.0001
		if kim:
			if _t - _kim_t > delta * 1.01 and _t - _kim_t < 2.1 * get_physics_process_delta_time():
				_fiz_t = _t
			_kim_t = _t
		if kim or _mv_dt > 0.9 * get_physics_process_delta_time():
			_mv_hiz = mv / _adim_sn(_mv_dt, delta) if mv.length() < 2.0 else Vector3.ZERO      # ışınlanma yürüme sayılmaz
			_mv_dt = 0.0
		mv = _mv_hiz * delta
	_clear_way(kare_dt if UzakAdim.Sira.acik else delta)
	# "geri_yuru": sahne bilerek geri geri yürütüyor (26: komutanın baş ucundaki taşıyıcı). Yoksa gövde her karede gidiş
	# yönüne dönmeye çalışıyor, sahne geri çeviriyordu: taşıyıcı ileri geri adım atıyor, komutan elinden kayıyordu
	# Yatan (basis.y yere yakın) dönmez: taşınan yaralı her karede gidiş yönüne çevriliyor, başı arkaya dönüp gözden kayboluyordu (26)
	if delta > 0.0 and look_target == null and not _busy and (activity == "" or activity == "carry") and not has_meta("geri_yuru") \
			and basis.y.y > 0.5:
		var hv := Vector2(mv.x, mv.z)
		_walk_face = hv.length() / delta > (0.25 if _walk_face else 0.35) and hv.length() < 2.0
		if _walk_face:
			chatting = false
			rotation.y = lerp_angle(rotation.y, atan2(mv.x, mv.z), clampf(delta * 8.0, 0.0, 1.0))
	var mouth_open := LipSync.mouth(_t, delta) if talking else (absf(sin(_t * 11.0)) * 0.7 if chatting else 0.0)
	# Değişmeyen ölçü yazılmaz (susan kişide dudak düğümü her kare iki kez yazılıyordu)
	var dudak := Vector3(rig.mouth_x if rig else 1.0, 0.22 * (1.0 + mouth_open * 2.8), _mouth.scale.z)
	if dudak != _mouth.scale:
		_mouth.scale = dudak
	# Dik dur: bir sahne karakteri yatırdıysa (look_at) biri takip edilirken yavaşça doğrulur.
	# Küçük baş sallama (0.25 rad altı) bozulmaz.
	if look_target and not _busy and (absf(rotation.x) > 0.25 or absf(rotation.z) > 0.25):
		rotation.x = lerpf(rotation.x, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		rotation.z = lerpf(rotation.z, 0.0, clampf(delta * 6.0, 0.0, 1.0))
	if look_target and not _busy:
		var to := look_target.global_position - global_position
		if get_parent() is Node3D:   # taşıyıcının (kayık, gemi) dönüşüne göre yerel yön
			to = (get_parent() as Node3D).global_transform.basis.inverse() * to
		to.y = 0.0
		var ham := to
		to = Stage.gaze_dir(self, activity, talking, to, mv, delta)      # iş/yürüyüş sürerken gövde işine döner
		if to.length() > 0.1:
			# yürüyüşün ilk 0,3 sn'sinde gövde hızlı döner (oyuncuya dönük durandan gidiş yönüne "ay yürüyüşü" yapmasın)
			var yeni_yuru := has_meta("gaze_walk_t") and GameState.play_time - float(get_meta("gaze_walk_t")) < 0.3
			if yeni_yuru or has_meta("gaze_walk"):
				rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(delta * (10.0 if yeni_yuru else 4.0), 0.0, 1.0))
			else:
				Donus.bakisla(self, look_target, to, to == ham, delta)      # önce baş, sonra gövde
	# İşinden (örs, kütük) yana dönen çekicini indirir, işine dönünce sürdürür: Urban oyuncuya bakarken boşluğa vuruyordu
	if activity == "hammer" or activity == "chop":
		rig.is_dondu = look_target != null and has_meta("gaze_home") and absf(angle_difference(rotation.y, float(get_meta("gaze_home")))) > 0.3
	rig.update(delta, talking or chatting, _busy)


## Tüfekle vurulan (Handgun._down): bez bebek gibi yığılır (scripts/npc/yigilma.gd)
func shot(from: Vector3) -> void:
	preload("res://scripts/npc/yigilma.gd").vuruldu(self, from)


## Dünya çerçevesinde `step` kadar başkasınca (itme, ışınlama) kaydırılan kişinin yer değişimi kendi yürüyüşü sayılmaz:
## yürüme eşiği, gövdenin gidiş yönüne dönmesi ve bakış denetimi bu kaymayı görmez.
func discount_move(step: Vector3) -> void:
	var par := get_parent() as Node3D
	var lstep: Vector3 = (par.global_transform.basis.inverse() * step) if par else step
	if _last_pos != Vector3.INF:
		_last_pos += lstep
	if _last_lpos != Vector3.INF:      # yol da açmaz (_clear_way): itilen, yürüyor sayılıp iteni ve komşusunu itiyordu
		_last_lpos += lstep
		_last_gpos += step
	GameState.look_audit_shift(self, lstep)


## Hız ölçümünün süresi: 60 Hz'in üstünde, fizik adımında yürütülen kişide tam adım sayısı. Kareyle ölçülünce iki adımın arası
## 75 Hz'de 1-2, 144 Hz'de 2-3 kare: hız %20-60 oynuyor, 0,45 m/sn ile yanaşan yürüyor sayılıp yanındakini itiyordu
func _adim_sn(dt: float, delta: float) -> float:
	var f := get_physics_process_delta_time()
	return dt if delta >= f or _t - _fiz_t > 0.25 else maxf(floorf(dt / f + 0.01), 1.0) * f


## Yol açma: bu kişi (sahnede yürütülen Fatih, elçi, imparator; atlıysa atıyla) yürürken önündeki ayaktaki insanlar
## yana çekilir; kimse kimsenin içinden geçmez. Oturanlar, yatanlar, atlılar ve "no_yield" işaretliler çekilmez.
func _clear_way(delta: float) -> void:
	var gp := global_position
	var lp := position
	var last := _last_gpos
	if delta <= 0.0 or last == Vector3.INF or _last_lpos == Vector3.INF or not is_visible_in_tree():
		_last_gpos = gp
		_last_lpos = lp
		_cw_dt = 0.0
		return
	# Hız, son yer değişiminden bu yana geçen süreyle ölçülür: Walker kişiyi fizik adımında (60 Hz) yürütür; kare sınırsızken
	# (CI, yüksek tazelemeli ekran) çoğu karede kımıldamaz, kımıldadığı karede bir fizik adımı kadar gider. Eskiden bu adım
	# tek karenin süresine bölünüyordu: hız 10–40 kat büyük çıkıyor, önündeki kişi bir iki karede 0,3 m yana fırlıyordu
	# (17e: Vlad taburesinden kalkarken sevinçle sıçrayan Radu havada yana kaydı; CI "VISAUDIT float walking").
	_cw_dt += delta
	var mounted := false
	# Kımıldamayan karede ata bakılmaz: yer değişimi iki hesapta da sıfırdır
	var q: Node = get_parent() if gp != last or lp != _last_lpos else null
	while q != null:
		if q is Horse:
			mounted = true
			break
		q = q.get_parent()
	# Yürüyüş, kişinin taşıyıcısına (gemi, kayık) göre yer değişimidir: gövde yönü de yerel konumdan ölçülür. Gemi
	# ilerlerken güvertede kollarını kavuşturmuş duran tayfa "yürüyor" sayılıp önündeki tayfayı yana itiyordu; itilen
	# küpeşte üstüne konup havada kalıyordu (CI 0.99.140, 19: VISAUDIT float, güvertenin 0,55 m üstü). At yürüyen
	# biniciyi taşır: atlının itişi dünya konumundan.
	var mv := Vector3(gp.x - last.x, 0, gp.z - last.z)
	if not mounted:
		var d := lp - _last_lpos
		var par := get_parent() as Node3D
		if par != null:
			d = par.global_basis * d
		mv = Vector3(d.x, 0, d.z)
	if mv.length() < 0.0001 and _cw_dt < 0.1:
		# Kımıldamadığı kare: süre birikir (hız sonraki fizik adımında doğru bölünsün). İki fizik adımı arasındaki kare duruş
		# sayılmaz; ondan uzun duran, yarım kalan çekilmeyi bitirir
		if _cw_dt > 0.9 * get_physics_process_delta_time():
			_yol_bitir(delta)
		return
	_last_gpos = gp
	_last_lpos = lp
	var dt := _adim_sn(_cw_dt, delta)
	_cw_dt = 0.0
	var spd := mv.length() / dt
	if spd < 0.5 or mv.length() > maxf(1.5, 8.0 * dt):
		_yol_bitir(dt)
		return
	if get_parent() is Duelist:
		return      # düellocu kimseyi itmez: kendisi çevresindekilerden ayrı durur (Unclip.push); eskiden küpeşte basamağındaki tayfayı güverteye itiyordu
	var dir := mv.normalized()
	var reach := 1.3 if mounted else 0.7
	for n in Unclip.yakindakiler(get_tree(), gp, reach + 1.2):
		var o := n as Person
		if o == null:
			continue
		# HIZ 44: ucuz uzaklık elemesi önce (_cekilir yan etkisiz; yürüyen kişi başına sahnedeki herkes için çağrılıyordu)
		var op := o.global_position
		var rel := Vector3(op.x - gp.x, 0, op.z - gp.z)
		if absf(op.y - gp.y) > 1.2 or rel.length() > reach + 1.2 or not _cekilir(o):
			continue
		var ahead := rel.dot(dir)
		if ahead < -0.3 or ahead > reach + 1.0:
			continue
		var side_v := rel - dir * ahead
		var off := side_v.length()
		if off >= reach:
			continue
		var side := side_v.normalized() if off > 0.05 else dir.cross(Vector3.UP)
		var step := side * minf(reach - off, maxf(spd, 1.2) * 1.6 * dt)
		if _itis37:
			step = o._itis_kis(step, maxf(spd, 1.2) * 1.6 * dt)
			if step == Vector3.ZERO:
				continue
		if _yana_it(o, step, side) and _yol43 and not _yol_kalan.has(o):
			_yol_kalan.append(o)


## o yoldan yana çekilebilir mi. Havadaki (sevinçle sıçrayan, "airborne") çekilemez: ayağı yerde değil; halata, dümene, kapıya tutunan ("grip_tw") da: elleri boşlukta kalıyordu
func _cekilir(o: Person) -> bool:
	return not (o == self or not o.is_visible_in_tree() or o.has_meta("no_yield") or o.has_meta("airborne") or o.activity.begins_with("sit") \
			or o.activity in ["row", "lie", "sleep", "dead", "ride", "swim"] or absf(o.global_rotation.x) > 0.4 or is_ancestor_of(o) or o.is_ancestor_of(self) \
			or o.has_meta("yigilma") or o.has_meta("corpse") or o.has_meta("grip_tw") or (_itis37 and o._t - o._kalkti < KALKIS_BEKLE))


## G43: sahnenin yürüttüğü ama yolu kapanan kişi (WallFight taşıyıcısı), dibinde (YOL_ARA) duranlardan yol ister. 26'da şeridin
## başı yedek bölük askerinin yerinin 18 cm yanındaydı: ikisi iç içe bekliyordu. disi: istenmeyecekler
func yol_iste(disi: Array = []) -> void:
	if not _yol43:
		return
	for n in get_tree().get_nodes_in_group("persons"):
		var o := n as Person
		if o == null or o in disi or _yol_kalan.has(o) or not _cekilir(o):
			continue
		var d := o.global_position - global_position
		if absf(d.y) < 0.9 and Vector2(d.x, d.z).length() < YOL_ARA:
			_yol_kalan.append(o)


## G43: çekilme insan hızında olunca (_itis_kis) iten kişi durduğunda yarım kalıyor, ikisi iç içe duruyordu (26: 18 cm).
## İten durduktan sonra da çekilen, aralarında YOL_ARA kalana dek uzaklaşır
const YOL_ARA := 0.55
var _yol_kalan: Array[Person] = []
var _yol_aci := 0.0       # çekilirken son boş bulunan yanın açısı
var _yol_dene := -9.0

func _yol_bitir(delta: float) -> void:
	for i in range(_yol_kalan.size() - 1, -1, -1):
		var o: Person = _yol_kalan[i] if is_instance_valid(_yol_kalan[i]) else null
		if o == null or not o.is_visible_in_tree() or absf(o.global_position.y - global_position.y) > 1.2:
			_yol_kalan.remove_at(i)
			continue
		if not _cekilir(o):
			# Listeye girdikten sonra oturan, yatan, düşen bırakılır; sıçrayan ya da yeni kalkan yalnız beklenir
			if not (o.has_meta("airborne") or (_itis37 and o._t - o._kalkti < KALKIS_BEKLE)):
				_yol_kalan.remove_at(i)
			continue
		var rel := Vector3(o.global_position.x - global_position.x, 0, o.global_position.z - global_position.z)
		if rel.length() >= YOL_ARA:
			_yol_kalan.remove_at(i)
			continue
		var side := rel.normalized() if rel.length() > 0.02 else global_basis.x.normalized()
		if o._t < o._yol_dene:
			continue
		var step := o._itis_kis(side * minf(YOL_ARA + 0.02 - rel.length(), YOL_EN * delta), YOL_EN * delta)
		if step == Vector3.ZERO:
			continue
		# O yan doluysa çaprazlar denenir; hiçbiri boş değilse az sonra yeniden (vazgeçince ikisi iç içe kalıyordu)
		var oldu := false
		for a: float in [o._yol_aci, 0.0, 0.9, -0.9, 1.8, -1.8]:
			if _yana_it(o, step.rotated(Vector3.UP, a), side.rotated(Vector3.UP, a)):
				o._yol_aci = a
				oldu = true
				break
		if not oldu:
			o._yol_aci = 0.0
			o._yol_dene = o._t + 0.25


## o kişisini side yönünde step kadar yana çeker; o yan doluysa (duvar, korkuluk, başkası) çekmez
func _yana_it(o: Person, step: Vector3, side: Vector3) -> bool:
	# Düellocunun gövdesi (Person) düellocuya bağlıdır: itilen gövde değil düellocunun kendisi olmalı (eskiden
	# gövde kayıp düellocu yerinde kalıyordu; taşıyıcılar dövüşten sonra nefeslenen dostun içinden geçiyordu).
	# Dövüşen düellocu itilmez.
	var mover: Node3D = o
	if o.get_parent() is Duelist:
		if (o.get_parent() as Duelist).target != null:
			return false
		mover = o.get_parent() as Node3D
	var space := get_world_3d().direct_space_state
	var from := mover.global_position + Vector3(0, 1.0, 0)
	var knee := mover.global_position + Vector3(0, 0.4, 0)
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + side * 0.45, 1)).is_empty() \
			or not space.intersect_ray(PhysicsRayQueryParameters3D.create(knee, knee + side * 0.45, 1)).is_empty():
		return false          # o yanda duvar ya da alçak küpeşte/korkuluk var: itilmez (yürüyen yine de yavaşça geçer)
	if Unclip.blocks_step(o, mover.global_position, mover.global_position + step, 0.5, [self]):
		return false          # o yanda başkası duruyor: onun içine itilmez
	if Unclip.in_solid(o, mover.global_position + step, 0.17) and not Unclip.in_solid(o, mover.global_position, 0.17):
		return false          # adım ışının ötesinde bir katının (sur, siper) içine girerdi
	mover.global_position += step
	o._itis_top += step
	# İtilmek yürümek değildir: kayma, itilenin kendi yer değişiminden (gövde yönü, bakış, yürüme eşiği) sayılmasın
	if mover == o:
		o.discount_move(step)
	# Yana çekildiği yerin GÖRÜNEN zemini (moloz, basamak): gömülmesin, havada kalmasın (görünmez çarpışma kutusunun
	# üstüne ya da altına değil)
	var fy := Unclip.floor_y(o, mover.global_position, 1.0, 1.0)
	if not is_nan(fy) and absf(fy - mover.global_position.y) < 0.9:
		mover.global_position.y = fy
	return true


## Ortam sohbeti: yan yana boşta duran iki kişi ara ara birbirine dönüp el kol hareketiyle konuşur, dinleyen başını
## sallar ya da güler. Sahne betiği (look_target, talking, iş hareketi) devredeyken ve yürürken olmaz.
var chatting := false
var halkada := false      # konuşma sırasını scripts/npc/sohbet.gd (Sohbet.halka) veriyor
var _chat_with: Person
var _chat_t := -1.0


const Donus := preload("res://scripts/npc/donus.gd")


func _ambient_chat(delta: float) -> void:
	if halkada:
		if talking or look_target or _busy or (rig != null and rig.speed > 0.2):
			chatting = false
		return
	if _chat_t < 0.0:
		_chat_t = randf_range(2.0, 9.0)
	if talking or look_target or _busy or activity != "" or GameState.autotest or rig == null or rig.speed > 0.2 \
			or has_meta("garrison") or has_meta("no_chat") \
			or (is_inside_tree() and get_tree().current_scene and get_tree().current_scene.has_meta("cinematic")):
		chatting = false
		_chat_with = null
		return
	_chat_t -= delta
	if _chat_with and is_instance_valid(_chat_with):
		var to := _chat_with.global_position - global_position
		if get_parent() is Node3D:   # taşıyıcının (kayık, gemi) dönüşüne göre yerel yön
			to = (get_parent() as Node3D).global_transform.basis.inverse() * to
		to.y = 0.0
		if to.length() > 3.2 or _chat_with.look_target or _chat_with.talking:
			chatting = false
			_chat_with = null
		elif to.length() > 0.1:
			Donus.bak(self, _chat_with, chatting)
			Donus.adim(self, atan2(to.x, to.z), delta, 0.3, 3.0)
	if _chat_t > 0.0:
		return
	if chatting:
		# Konuşma biter: dinleyen bazen güler ya da başını sallar
		chatting = false
		if _chat_with and is_instance_valid(_chat_with) and _chat_with._sohbete_uygun() and randf() < 0.45:
			_chat_with.emote(["nod", "laugh", "shrug"][randi() % 3])
		_chat_with = null
		_chat_t = randf_range(5.0, 12.0)
		return
	_chat_t = randf_range(2.5, 5.5)
	var best: Person = null
	var bd := 2.6
	for n in get_tree().get_nodes_in_group("persons"):
		var p := n as Person
		if p == null or p == self or not p.is_visible_in_tree() or p.look_target or p.talking or p.chatting or p._busy \
				or p.has_meta("garrison") or p.has_meta("no_chat") or not p._sohbete_uygun():
			continue   # nöbetteki asker, törendeki erkân, iş başındaki ve yürüyüp geçen sohbete dalmaz
		var d := p.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = p
	if best:
		chatting = true
		_chat_with = best
		best._chat_with = self      # dinleyen de döner
		best._chat_t = _chat_t + 0.5
	else:
		_chat_t = randf_range(6.0, 14.0)


## Sohbet eşi olabilir mi: eli boş (ayakta ya da oturuyor), yürümüyor, yatan ya da düşen değil
func _sohbete_uygun() -> bool:
	if rig == null or rig.speed > 0.2 or has_meta("corpse") or has_meta("yigilma") or has_meta("airborne"):
		return false
	var i := rig.activity if rig.activity != "" else activity
	return i == "" or i.begins_with("sit") or i in ["bagdas", "sirt_dayali", "otur_kutuk", "otur_sandik", "otur_eyer", "otur_tabure"]


## Bir noktaya en yakın karakter (eşya gösterince, selfie'de tepki için).
## Bir karakteri sahnede bir yere koyarken (ışınlama, ara sahne dizilişi) başka bir kişinin ya da katının içine
## düşmesin: istenen nokta doluysa çevresinde sarmal halinde ilk boş yer (yatayda r'den yakın kimse, gövde boyu
## kapsülde katı yok). Hiç yoksa istenen nokta.
## eye verilirse (oyuncunun gözü) o noktaya konan kişi oradan görünür de olmalı: göz-baş çizgisine kalabalıktan
## birinin başı ya da göğsü girmez (34o sonunda Urban, ipin arkasındaki kalabalıktan birinin tam ardında kalıyordu).
static func clear_spot(tree: SceneTree, want: Vector3, skip: Node = null, r := 0.7, eye := Vector3.INF) -> Vector3:
	var others: Array = tree.get_nodes_in_group("persons") + tree.get_nodes_in_group("player")
	var lookers: Array = tree.get_nodes_in_group("persons") + tree.get_nodes_in_group("soldiers") if eye.is_finite() else []
	var space: PhysicsDirectSpaceState3D = null
	if tree.current_scene is Node3D:
		space = (tree.current_scene as Node3D).get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	var excl: Array[RID] = []
	for o in tree.get_nodes_in_group("player"):
		if o is CollisionObject3D:
			excl.append((o as CollisionObject3D).get_rid())
	q.exclude = excl
	for k in 25:
		var p := want
		if k > 0:
			var a := k * 2.399
			p += Vector3(sin(a), 0, cos(a)) * (0.5 + 0.28 * k)
		var ok := true
		for o in others:
			if o == skip or not (o is Node3D) or not (o as Node3D).is_visible_in_tree():
				continue
			var d := (o as Node3D).global_position - p
			if Vector2(d.x, d.z).length() < r and absf(d.y) < 1.2:
				ok = false
				break
		if ok and space != null:
			q.transform = Transform3D(Basis(), p + Vector3(0, 0.25 + 0.75 + 0.05, 0))
			ok = space.intersect_shape(q, 1).is_empty()
		if ok and eye.is_finite():
			ok = not sight_blocked(lookers, eye, p + Vector3(0, 1.7, 0), skip)
		if ok:
			return p
	return want


## Gözden başa çizgiye cs'deki görünür birinin başı ya da göğsü 0,5 m'den yakın mı (Hud'ın "personhidden"
## denetiminin ölçüsü 0,28; burada pay bırakılır, duran kalabalık biraz kıpırdasa da kapatmasın).
static func sight_blocked(cs: Array, eye: Vector3, head: Vector3, skip: Node = null) -> bool:
	var seg := head - eye
	if seg.length_squared() < 0.01:
		return false
	for n in cs:
		var c := n as Node3D
		if c == null or c == skip or not c.is_visible_in_tree() or c.has_meta("corpse") or c.is_in_group("player"):
			continue
		if skip != null and (skip.is_ancestor_of(c) or c.is_ancestor_of(skip)):
			continue
		for h: float in [1.2, 1.7]:
			var pt := c.global_position + Vector3(0, h * c.scale.y, 0)
			var t := clampf((pt - eye).dot(seg) / seg.length_squared(), 0.0, 1.0)
			if t > 0.0 and t < 0.95 and (eye + seg * t).distance_to(pt) < 0.5:      # göz ucunda pay yok (Hud.sightline_gap)
				return true
	return false


static func nearest(tree: SceneTree, point: Vector3, max_dist := 2.5, exclude: Node = null) -> Person:
	var best: Person = null
	var bd := max_dist
	for n in tree.get_nodes_in_group("persons"):
		var p := n as Person
		if p and p != exclude and p.is_visible_in_tree():
			var d := (p.global_position + Vector3(0, 1.0, 0)).distance_to(point)
			if d < bd:
				bd = d
				best = p
	return best


## Tepki animasyonları (Rig): "surprise", "laugh", "shrug", "wave", "nod", "facepalm", "cheer".
func emote(kind: String) -> void:
	if _busy:
		return
	await rig.emote(kind)


## W19M onarım (çürütücü mv1 küçük): iş tepkinin tepe anında yapılır (Rig.tepede)
func emote_tepede(kind: String, is_: Callable) -> void:
	if _busy or rig == null:
		is_.call()
		return
	await rig.tepede(kind, is_)


## Damga vurma / masaya vurma: el hedefe iner ve değdiği karede ses çıkar (ElEsya.bas; kol başın üstüne kalkıp havada
## duruyordu). hedef verilmezse elindeki kâğıt, o da yoksa önündeki masa yüksekliği
func stamp(hedef := Vector3.INF) -> void:
	if ElEsya.canli(rig) and _uzan_w <= 0.0:
		var e := ElEsya.eldeki(self)
		if hedef == Vector3.INF:
			hedef = _esya_orta(e) if e != null else global_transform * Vector3(0.1, 0.8 if rig.activity in Rig.SEATED else 0.95, 0.42)
		await ElEsya.bas(self, hedef, func() -> void: Audio.sfx_at("stamp", self, -6.0), 0.14, e != null, 1.5)
		return
	rig.lock += 1
	var tw := create_tween()
	tw.tween_property(_arm_r, "rotation:x", -1.5, 0.2).set_ease(Tween.EASE_OUT)
	tw.tween_property(_arm_r, "rotation:x", -0.9, 0.08)
	tw.tween_callback(func(): Audio.sfx_at("stamp", self, -6.0))      # mühür kâğıda iner: sesi de olsun
	tw.tween_property(_arm_r, "rotation:x", 0.0, 0.3)
	await tw.finished
	rig.lock -= 1


## Tekme (hologram Tolga): geri çekiş, savuruş, darbe sinyali, geri dönüş.
func kick() -> void:
	_busy = true
	var tw := create_tween()
	tw.tween_property(_leg_r, "rotation:x", deg_to_rad(40), 0.35).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_body, "rotation:x", -0.1, 0.35)
	tw.tween_interval(0.12)
	tw.tween_property(_leg_r, "rotation:x", deg_to_rad(-85), 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_body, "rotation:x", 0.15, 0.13)
	tw.tween_callback(func(): kick_hit.emit())
	tw.tween_interval(0.3)
	# "Ay, ayağım!": ayağını tutup zıplar
	tw.tween_property(_leg_r, "rotation:x", deg_to_rad(-30), 0.2)
	tw.parallel().tween_property(_body, "rotation:x", 0.0, 0.2)
	tw.tween_property(self, "position:y", position.y + 0.15, 0.15)
	tw.tween_property(self, "position:y", position.y, 0.15)
	tw.tween_property(self, "position:y", position.y + 0.15, 0.15)
	tw.tween_property(self, "position:y", position.y, 0.15)
	tw.tween_property(_leg_r, "rotation:x", 0.0, 0.25)
	await tw.finished
	_busy = false


func is_busy() -> bool:
	return _busy


## Ölü yüzü (çizgi film): gözlerin yerine iki koyu "X", ağız düz bir çizgi. Kişi artık kıpırdamaz: nefes salınımı,
## göz kırpma, sohbet ve bakış durur (_process kapanır). Bir kez çağrılır.
func dead_face() -> void:
	if _head == null or _head.has_node("DeadEyes"):
		return
	_eyes.visible = false
	var x := Node3D.new()
	x.name = "DeadEyes"
	x.position = _eyes.position + Vector3(0, 0, 0.028)
	_head.add_child(x)
	var r := 0.2
	var gap := float(face_spec.get("eye_gap", 0.36))
	var es := float(face_spec.get("eye_s", 1.0))
	var bm := BoxMesh.new()
	bm.size = Vector3(0.055 * es, 0.014, 0.012)
	for sx: int in [-1, 1]:
		for a: float in [45.0, -45.0]:
			CharKit._mi(x, bm, Vector3(sx * r * gap, 0, 0), Color("1a1210"), Vector3(0, 0, a), Vector3.ONE, false)
	if _mouth:
		_mouth.scale = Vector3(0.75, 0.06, 1.0)
	if _brows:
		_brows.position.y -= 0.012
		_brows.rotation.z = 0.0
	talking = false
	chatting = false
	look_target = null
	set_process(false)


## Bütün parçaları yarı saydam, parlayan hologram malzemesine çevirir.
## Işıklı renkte dokulu, taramalı hologram (7'deki gibi); koyu renkte (10'da perdenin ardındaki gölge) düz siluet.
const HOLO_DOKULU := """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, fog_disabled;
uniform sampler2D doku : source_color, filter_linear_mipmap;
uniform float dokulu = 0.0;
uniform vec3 taban : source_color = vec3(0.6);
uniform vec3 renk : source_color = vec3(0.35, 0.95, 1.0);
void fragment() {
	float p = dot(mix(taban, texture(doku, UV).rgb, dokulu), vec3(0.30, 0.59, 0.11));
	float on = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float kenar = pow(1.0 - on, 2.2);
	float y = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
	float cizgi = 0.86 + 0.14 * sin(y * 210.0 - TIME * 6.0);
	ALBEDO = renk * (0.10 + 0.95 * sqrt(p) * (0.5 + 0.5 * on) + 0.85 * kenar) * cizgi;
	ALPHA = clamp(0.66 + 0.34 * kenar, 0.0, 1.0);
}
"""

static func make_hologram(node: Node, color := Color(0.35, 0.95, 1.0, 0.45)) -> void:
	if node is Node3D:      # model ilk _process'te giyiliyor: önce boyanınca boya bebeğe gidiyor, üstüne gerçek renkli kişi çıkıyordu
		load("res://scripts/npc/g_deri.gd").hemen(node)
	if color.get_luminance() > 0.3:
		node.set_meta("hologram", true)
		var g := Shader.new()
		g.code = HOLO_DOKULU
		CharKit.tam(node)
		for n in node.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			var ust := mi.material_override
			mi.material_override = null
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for i in mi.mesh.get_surface_count():
				var e: Material = ust if ust != null else mi.get_active_material(i)
				var hm := ShaderMaterial.new()
				hm.shader = g
				hm.set_shader_parameter("renk", Color(color.r, color.g, color.b))
				var t: Variant = null
				if e is BaseMaterial3D:
					t = (e as BaseMaterial3D).albedo_texture
					hm.set_shader_parameter("taban", (e as BaseMaterial3D).albedo_color)
				elif e is ShaderMaterial:
					t = (e as ShaderMaterial).get_shader_parameter("texture_albedo")
				if t is Texture2D:
					hm.set_shader_parameter("doku", t)
					hm.set_shader_parameter("dokulu", 1.0)
				mi.set_surface_override_material(i, hm)
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = Color(color.r, color.g, color.b)
	m.emission_energy_multiplier = 1.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_apply(node, m)


static func _apply(node: Node, m: Material) -> void:
	for c in node.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).material_override = m
		_apply(c, m)


## Bir noktaya dön (yalnız yatay: karakter eğilmez; look_at karakteri öne/arkaya yatırıyordu).
## Hikâye karakteri olmayan herkes (yoldan geçenler, askerler, halk) konuşulabilir ve eşya gösterilebilir:
## yakınında kendi etkileşim alanı yoksa kişiyle birlikte hareket eden "npc:crowd" alanı eklenir (SideEvents).
var _ct_tur := 0

func _crowd_talk() -> void:
	_ct_tur += 1
	var tur := _ct_tur            # yeniden çağrılırsa bekleyen eski tur bırakır
	for i in 2:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	# Dibinde başkasının konuşma alanı varken alan kurulmaz; ayrılınca (yürüyen komşu) yeniden bakılır, oyuncu yakındayken
	while tur == _ct_tur:
		if not is_inside_tree() or not visible or face_id != "" or has_meta("spk") or has_meta("no_talk") or get_meta("hologram", false):
			return
		if not _konusma_komsusu():
			break
		while true:
			await get_tree().create_timer(randf_range(1.2, 2.0), false).timeout
			if not is_inside_tree() or tur != _ct_tur:
				return
			var pl := get_tree().get_first_node_in_group("player") as Node3D
			if pl != null and pl.global_position.distance_squared_to(global_position) < 100.0:
				break
	if tur == _ct_tur:
		Props.interactable(self, "npc:crowd", Vector3(0.9, 1.9, 0.9), Vector3(0, 0.95, 0))


func _konusma_komsusu() -> bool:
	var here := global_position
	# HIZ 44: her kişi bütün sahne ağacını tarıyordu (büyük şehirde kişi başına 13 ms, 16 kişi aynı karede 218 ms):
	# Props.interactable'ın grubu
	var sahne := get_tree().current_scene
	for n in get_tree().get_nodes_in_group("interact_govde"):
		var b := n as Node3D
		if absf(b.global_position.y - 0.95 - here.y) > 1.5 or Vector2(b.global_position.x - here.x, b.global_position.z - here.z).length() >= 2.2:
			continue          # alanın ortası belde (0,95 m); 1,5 m aşağıdaki (surun dibi) ya da yukarıdaki sayılmaz
		if String(b.name).begins_with("Interact_") and sahne != null and sahne.is_ancestor_of(b):
			return true
	return false


## Kuşanılanı bırakır (düğüm adıyla: "Bow"): elden kaldırılır.
func unequip(node_name: String) -> void:
	for el: Node3D in [_elbow_l, _elbow_r]:
		if el:
			var n := el.get_node_or_null(node_name)
			if n:
				n.queue_free()
				IsSesi.kusan(self, node_name, true)


const IsSesi := preload("res://scripts/ses/is_sesi.gd")

## Silah kuşan (sur garnizonu): "spear" (dik mızrak), "bow" (sol elde yay), "shield" (sol kolda yuvarlak kalkan),
## "spear_shield"; "rod" (hocanın değneği). _ready'den sonra da çağrılabilir (CharKit.bake parçaları birleştirdikten sonra eklenir).
func equip(kind: String, shield_color := Color("7a2a24")) -> void:
	if _elbow_r == null:
		ready.connect(func(): equip(kind, shield_color), CONNECT_ONE_SHOT)
		return
	set_meta("armed", true)     # elinde eşya var: Rig boşta kıpırdanmada eşyayı gövdeye sokan kol hareketlerini yapmaz
	IsSesi.kusan(self, kind)
	match kind:
		"lamp":
			# Kandil: pişmiş topraktan yağ kandili (gövde, emzik, kulp), emzikte alev ve sıcak ışık
			var lp := Node3D.new()
			lp.name = "Lamp"
			lp.set_meta("esya_tur", "lamp")
			_elbow_r.add_child(lp)
			lp.position = Vector3(0, -0.3, 0.1)
			lp.scale = Vector3.ONE * 1.5
			Props.ball(lp, 0.08, Vector3.ZERO, Color("a0603a"), Vector3(1.0, 0.55, 1.25), 8)
			Props.cyl(lp, 0.022, 0.1, Vector3(0, 0.0, 0.1), Color("8a5030"), Vector3(80, 0, 0), 6)
			Props.cyl(lp, 0.012, 0.08, Vector3(0, 0.02, -0.1), Color("8a5030"), Vector3(-40, 0, 0), 5)
			var fl := Flame.tongue(lp, Vector3(0, 0.01, 0.15), 0.055, 0.12)      # parlak top yerine fitil alevi
			fl.material_override = Flame.mat("flame", 2.2, Color("fff6cc"), Color("ffa634"))
			fl.name = "Flame"
			var ll := OmniLight3D.new()
			ll.name = "Light"
			ll.position = Vector3(0, 0.12, 0.15)
			# G38: pişmiş toprak kandil modeli gerçek boyda (~22 cm; ilkeli 45 cm'di), kulpu tutuş noktasında, alev emziğin ağzında
			if EsyaModel.k38(lp, "esya_kandil", {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(0, 0, 1), "keep": ["Flame"],
					"kutu": AABB(Vector3(-0.06, -0.022, -0.16), Vector3(0.12, 0.08, 0.16))}) != null:
				fl.scale = Vector3(0.036, 0.075, 0.036)
				fl.position = Vector3(0, 0.004, -0.012)
			ll.light_color = Color("ffb060")
			ll.light_energy = 1.8
			ll.omni_range = 5.5
			lp.add_child(ll)
		"flashlight":
			# El feneri (Bölüm 8 ajanları): yumrukta tutulur, ön kolun doğrultusunda ileri uzanır (gövde, geniş kafa, yanan
			# cam). Kol öne kalkar (Rig.beam_arm); sahne ışığı ve koniyi "Flashlight/Lens"e bağlar, ışık elle birlikte döner.
			var fz := Node3D.new()
			fz.name = "Flashlight"
			fz.set_meta("esya_tur", "flashlight")
			_elbow_r.add_child(fz)
			fz.position = Vector3(0, -0.27, 0.01)
			Props.cyl(fz, 0.022, 0.2, Vector3(0, -0.03, 0), Color("2a2a30"), Vector3.ZERO, 8)
			Props.cyl(fz, 0.04, 0.06, Vector3(0, -0.15, 0), Color("3a3a42"), Vector3.ZERO, 10, 0.028)
			var lens := Props.cyl(fz, 0.034, 0.008, Vector3(0, -0.181, 0), Color("fff4d0"), Vector3.ZERO, 10)
			lens.material_override = Props.mat(Color("fff4d0"), 3.0, false, "", false)
			lens.name = "Lens"
			EsyaModel.k38(fz, "esya_el_feneri", {"ana": "-y", "k": Vector3(0, 1, 0), "y": "merkez", "keep": ["Lens"]})
			if rig:
				rig.beam_arm = true
		"cross":
			# Alay haçı: uzun sırıkta yaldızlı haç (litani başında taşınır)
			var cr := Node3D.new()
			cr.name = "Cross"
			cr.set_meta("esya_tur", "cross")
			_elbow_r.add_child(cr)
			cr.position = Vector3(0, -0.28, 0.08)
			cr.rotation_degrees = Vector3(0, 0, -7)      # elde tutuş noktası sabit, üst uç dışa yatık: geniş başlıklara (kavuk 0.36) girmez
			Props.cyl(cr, 0.022, 2.4, Vector3(0, 0.8, 0), Color("5a3a22"), Vector3.ZERO, 5)
			Props.box(cr, Vector3(0.05, 0.5, 0.04), Vector3(0, 2.2, 0), Color("d8b048"))
			Props.box(cr, Vector3(0.34, 0.05, 0.04), Vector3(0, 2.28, 0), Color("d8b048"))
			for q: Vector3 in [Vector3(0, 2.46, 0), Vector3(0.18, 2.28, 0), Vector3(-0.18, 2.28, 0), Vector3(0, 1.96, 0)]:
				Props.ball(cr, 0.035, q, Color("e8c860"), Vector3.ONE, 6)
			EsyaModel.k38_el(cr, "alay_haci")
		"censer":
			# Buhurdan: üç zincirle asılı, delikli kapaklı bronz kap; tütsü dumanı
			var cs := Node3D.new()
			cs.name = "Censer"
			cs.set_meta("esya_tur", "censer")
			_elbow_r.add_child(cs)
			cs.position = Vector3(0, -0.3, 0.06)
			# Üç zincir elin kancasından (kavrama noktası, yerel başlangıç) kabın ağzına açılır; halka halka (Stage.chain:
			# her halka bir öncekine dik). 0.99.141 Fable: üç düz çubuk zincir gibi okunmuyordu
			Props.ball(cs, 0.012, Vector3.ZERO, Color("b89040"), Vector3.ONE, 6)
			for k in 3:
				var a := k * TAU / 3.0
				# Zincir kap ağzının kulakçığında biter (Fable: bir zincirin ucu kapağın üstünde boşta kalıyordu)
				var uc := Vector3(cos(a) * 0.064, -0.458, sin(a) * 0.064)
				Stage.chain(cs, Vector3(0, -0.01, 0), uc, 0.0, 0.016, Color("b89040"))
				Props.ball(cs, 0.009, uc, Color("8a6428"), Vector3.ONE, 6)
			# Kap koyu bronz ve yuvarlak (16 kenar): 8 kenarlı açık sarı top oyuncak gibi duruyordu (0.99.141). Kendi metal
			# malzemesi (paylaşılan Props.mat önbelleğine dokunmadan): Fable "düz mat, metal hissi yok"
			var bronz := (Props.mat(Color("6a4a1c")).duplicate() as StandardMaterial3D)
			bronz.metallic = 0.75
			bronz.roughness = 0.38
			bronz.metallic_specular = 0.7
			bronz.next_pass = null          # dış hatsız (strip_outlines düz malzemeyle değiştirmesin)
			for parca: MeshInstance3D in [Props.ball(cs, 0.075, Vector3(0, -0.52, 0), Color("6a4a1c"), Vector3(1, 0.75, 1), 16),
					Props.cyl(cs, 0.062, 0.025, Vector3(0, -0.47, 0), Color("5a3e16"), Vector3.ZERO, 16),
					Props.ball(cs, 0.058, Vector3(0, -0.455, 0), Color("7a5620"), Vector3(1, 0.7, 1), 16),
					Props.ball(cs, 0.014, Vector3(0, -0.41, 0), Color("7a5620"), Vector3.ONE, 8)]:
				parca.material_override = bronz
			EsyaModel.k38_el(cs, "buhurdan")
			# 0.99.141 (Fable: zincirlerin arasında kara levha): ince zincirlerin konturu kalın kara şerit gibi görünüyordu
			Props.strip_outlines(cs)
			var sm := CPUParticles3D.new()
			sm.position = Vector3(0, -0.4, 0)
			sm.amount = 14
			sm.lifetime = 2.2
			sm.local_coords = false
			sm.direction = Vector3.UP
			sm.spread = 20.0
			sm.initial_velocity_min = 0.2
			sm.initial_velocity_max = 0.45
			sm.gravity = Vector3(0, 0.15, 0)
			# 0.99.141 (Fable: köşeli duman topları): altı kenarlı küre yerine yumuşak yuvarlak billboard (Vfx.smoke_wisp gibi)
			var smm := QuadMesh.new()
			smm.size = Vector2(0.13, 0.13)
			smm.material = Vfx._soft_mat(Color(0.86, 0.86, 0.88, 0.45))
			smm.material.billboard_keep_scale = true      # doğmamış parçacık görünmez (_soft_mat)
			sm.mesh = smm
			sm.color_ramp = Vfx._grad([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.0)])
			cs.add_child(sm)
		"fanari":
			# Alay feneri: uzun sırığın ucunda demir kafesli, cam yüzlü kandil (fırtınada da yanar)
			var fn := Node3D.new()
			fn.name = "Fanari"
			fn.set_meta("esya_tur", "fanari")
			_elbow_r.add_child(fn)
			fn.position = Vector3(0, -0.28, 0.08)
			fn.rotation_degrees = Vector3(0, 0, -7)
			Props.cyl(fn, 0.02, 2.3, Vector3(0, 0.75, 0), Color("5a3a22"), Vector3.ZERO, 5)
			var top := Vector3(0, 2.05, 0)
			Props.cyl(fn, 0.13, 0.05, top + Vector3(0, -0.16, 0), Color("b8963e"), Vector3.ZERO, 8)
			Props.cyl(fn, 0.14, 0.2, top + Vector3(0, 0.27, 0), Color("b8963e"), Vector3.ZERO, 8, 0.02)
			for k in 6:
				var a := k * TAU / 6.0
				Props.box(fn, Vector3(0.015, 0.34, 0.015), top + Vector3(cos(a) * 0.12, 0.0, sin(a) * 0.12), Color("2a2622"))
			var gl := Props.cyl(fn, 0.1, 0.3, top, Color("ffd890"), Vector3.ZERO, 8)
			gl.material_override = Props.mat(Color("ffcf80"), 1.6, true, "", false)
			var fl := Props.ball(fn, 0.03, top + Vector3(0, -0.02, 0), Color("fff0b0"), Vector3(1, 2.0, 1), 6)
			fl.material_override = Props.mat(Color("fff0b0"), 4.0, false, "", false)
			gl.name = "Cam"
			fl.name = "Alev"
			EsyaModel.k38_el(fn, "alay_feneri", Transform3D.IDENTITY, {"keep": ["Cam", "Alev"]})
			var ll := OmniLight3D.new()
			ll.position = top
			ll.light_color = Color("ffb868")
			ll.light_energy = 1.6
			ll.omni_range = 6.0
			fn.add_child(ll)
		"pick":
			# Madenci kazması: sap ve iki uçlu demir baş
			var pk := Node3D.new()
			pk.name = "Pick"
			pk.set_meta("esya_tur", "pick")
			_elbow_l.add_child(pk)
			pk.position = Vector3(0, -0.3, 0.06)
			# Sap elde, baş (demir) gövdeden DIŞARI taşır ve kısa: eskiden 0.9'luk sap omuza/başa uzanıyor, baş boyna giriyordu
			pk.rotation_degrees = Vector3(-12, 0, 10)
			Props.cyl(pk, 0.02, 0.78, Vector3(0, 0.12, 0), Color("6a4a2c"), Vector3.ZERO, 5)
			Props.box(pk, Vector3(0.46, 0.05, 0.05), Vector3(-0.12, 0.5, 0), Color("4a4a50"), Vector3(0, 0, 8))
		"rod":
			# Hocanın değneği: sağ elde dik tutulan ince sopa (elde döndürülen eşya gibi yüzün önünde yatmaz)
			var rd := Node3D.new()
			rd.name = "Rod"
			rd.set_meta("esya_tur", "rod")
			_elbow_r.add_child(rd)
			rd.position = Vector3(0, -0.28, 0.06)
			Props.cyl(rd, 0.012, 1.0, Vector3(0, 0.32, 0), Color("7a5a36"), Vector3.ZERO, 8, 0.007)
			EsyaModel.k38_el(rd, "hoca_degnegi")
			Props.strip_outlines(rd)      # 0.99.140: kara kontur yakında değneği altın kenarlı kalın tahta gibi gösteriyordu
		"staff", "flag":
			# Asa / sancak gönderi: mızrak gibi elde dik tutulur (gönderler kişinin yanında, elinden kopuk duruyordu)
			var st := Node3D.new()
			st.name = "Asa"
			st.set_meta("esya_tur", "spear")
			_elbow_r.add_child(st)
			st.position = Vector3(0, -0.28, 0.06)
			st.rotation_degrees = Vector3(0, 0, -5)
			var bayrakli := kind == "flag"
			var sboy := 2.45 if bayrakli else 1.75
			var govde := Props.cyl(st, 0.019, sboy, Vector3(0, sboy * 0.5 - 0.72, 0), Color("5a4028"), Vector3.ZERO, 9, 0.016)
			govde.name = "Sap"
			Props.ball(st, 0.036, Vector3(0, sboy - 0.71, 0), Color("c9a24a"), Vector3(1, 1.15, 1), 10)
			Props.cyl(st, 0.022, 0.05, Vector3(0, sboy - 0.76, 0), Color("c9a24a"), Vector3.ZERO, 10)
			if bayrakli:
				load("res://scripts/world/ist/kumas.gd").bayrak(st, Vector3(0, sboy - 0.79, 0), Vector3(1.0, 0, -0.35), 0.8, 0.56, shield_color, [], 8, "Sancak",
						0.0, false, true)      # dışa-geriye uçar: sahne rüzgârıyla dönünce taşıyanın yüzünü örtüyordu (10h)
			Props.strip_outlines(st)
		"torch":
			var tc := Node3D.new()
			tc.name = "Torch"
			tc.set_meta("esya_tur", "torch")
			_elbow_r.add_child(tc)
			tc.position = Vector3(0, -0.28, 0.06)
			Props.cyl(tc, 0.026, 0.95, Vector3(0, 0.33, 0), Color("5a3e26"), Vector3.ZERO, 5)
			Props.cyl(tc, 0.05, 0.16, Vector3(0, 0.78, 0), Color("2a221c"), Vector3.ZERO, 6)
			Flame.add(tc, Vector3(0, 0.86, 0), 0.2, 0.38, 0.9)
		"axe":
			var ax := Node3D.new()
			ax.name = "Axe"
			ax.set_meta("esya_tur", "axe")
			_elbow_r.add_child(ax)
			ax.position = Vector3(0, -0.28, 0.04)
			Props.cyl(ax, 0.025, 0.9, Vector3(0, 0.3, 0), Color("6a4a2c"), Vector3.ZERO, 5)
			Props.box(ax, Vector3(0.03, 0.2, 0.22), Vector3(0, 0.68, 0.1), Color("9aa0a8"))
		"spear":
			var sp := Node3D.new()
			sp.name = "Spear"
			sp.set_meta("esya_tur", "spear")
			_elbow_r.add_child(sp)
			sp.position = Vector3(0, -0.28, 0.06)
			sp.rotation_degrees = Vector3(0, 0, -7)      # üst uç dışa yatık: baş/başlığa girmez, tutuş eli sapta kalır
			Blades.mizrak(sp, -0.4, 2.6, 0.022)        # sap −0,40..2,20 (eskisiyle aynı), demir uç üstte
		"bow":
			var b := Node3D.new()
			b.name = "Bow"
			b.set_meta("esya_tur", "bow")
			_elbow_l.add_child(b)
			b.position = Vector3(0, -0.28, 0.08)
			Blades.bow_parts(b)
		"shield":
			var sh := Node3D.new()
			_elbow_l.add_child(sh)
			sh.position = Vector3(-0.08, -0.18, 0.12)
			sh.rotation_degrees = Vector3(0, -10, 0)
			Blades.shield(sh, shield_color, Color("9aa0a8")).scale = Vector3.ONE * 0.8
			if rig:      # Rig her karede önkolun dış yüzüne oturtur (siper pozunda el kalkanın önüne geçmesin)
				rig.arm_shield = sh
				rig.arm_shield_out = 0.6
		"spear_shield":
			equip("spear")
			equip("shield", shield_color)


## Gözler bir süre kapalı kalır (flaşta göz kırpar).
func shut_eyes(sec: float) -> void:
	if rig:
		rig.shut_eyes(sec)


## Eline bir eşya alıp inceler (Rig.hold_item); read: mektup okur gibi.
func hold_item(model: Node3D, read := false, spin := true) -> void:
	if rig:
		rig.hold_item(model, read, spin)


func release_item() -> void:
	if rig:
		rig.release_item()


var _tucked: Node3D


## Koltuğunun altında taşır (kitap, defter): sol kolla gövdenin arasında, kolla birlikte sallanır. hold_item'ın aksine
## Rig kilitlenmez: yürürken bacaklar işler, oturabilir.
func tuck(model: Node3D) -> void:
	untuck_free()
	if _arm_l == null:
		return
	if model.get_parent():
		model.get_parent().remove_child(model)
	_arm_l.add_child(model)
	model.position = Vector3(0.06, -0.27, 0.03)
	model.rotation_degrees = Vector3(0, 0, 90)
	# Eşya tutulan sayılmaz (Rig'in el bileği kontrolü yalnız dirseğin çocuklarına bakar); kol pozu Rig.tuck_l'de,
	# modelli kişide eşyayı GDeri modelin koluyla gövdesinin arasına koyar
	model.set_meta("not_held", true)
	_tucked = model
	if rig:
		rig.tuck_l = true


## Koltuk altındakini bırakır: dünyada olduğu yerde kalır ve döner (sahne onu bir yere koyar ya da eline alır).
func untuck() -> Node3D:
	var m := _tucked
	_tucked = null
	if rig:
		rig.tuck_l = false
	if not is_instance_valid(m):
		return null
	m.remove_meta("not_held")
	var gt := m.global_transform
	m.get_parent().remove_child(m)
	get_parent().add_child(m)
	m.global_transform = gt
	return m


func untuck_free() -> void:
	if is_instance_valid(_tucked):
		_tucked.queue_free()
	_tucked = null
	if rig:
		rig.tuck_l = false


## W20 FX-E (3. tur, #3d) EL ELE YAPRAK. İki kök: (1) alan kişi "inceleyen" (spin) sayıldığından kartvizit / mektup elinde kendi
## çevresinde DÖNÜYOR, dönen yaprak ne okuma ne gösterme tutuşuna giriyor, genel çimdikle üstünden, bileği 80° kırık
## tutuluyordu (23 İsmail). İnce yaprağı eline alan onu okur: read. (2) Verenin eli yaprağı tutmuyordu: oyuncunun eli
## (veren) yaprağı iki parmağında getirir, buluşmaya o uzatır (Player.el_ver_*). GDERI_FX3E0=1 / GDERI_FX3EDEVIR0=1: eski
static var FX3E_DEVIR := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3EDEVIR0")


func giyili_mi() -> bool:
	var g = get_node_or_null("GDeri")
	return g != null and g.has_method("giyili") and g.giyili()


## Eşya ince yapraksa (GDeri._yaprak ölçütü: en ince yanı ≤ 1,6 cm, en uzunu ≤ 40 cm) kendi uzayındaki kutusu; değilse boş.
## Ağaçta olmayan modelde de çalışır
static func yaprak_kutu(m: Node3D) -> AABB:
	var kutu := EsyaModel.yaprak(m)
	var ilk := kutu.size == Vector3.ZERO
	for c in (m.find_children("*", "MeshInstance3D", true, false) if ilk else []):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var x := mi.transform
		var u := mi.get_parent()
		while u != null and u != m and u is Node3D:
			x = (u as Node3D).transform * x
			u = u.get_parent()
		var b := x * mi.get_aabb()
		kutu = b if ilk else kutu.merge(b)
		ilk = false
	if ilk:
		return AABB()
	var boy := kutu.size * m.scale.abs()
	var a := boy.min_axis_index()
	var c2 := boy.max_axis_index()
	if a == c2 or boy[a] > 0.016 or boy[c2] > 0.4 or boy[3 - a - c2] < 0.05:
		return AABB()
	return kutu


## El değiştiren eşya: from (dünya) noktasından bu kişinin eline uçar, sonra tutar.
## veren: eşyayı elinde tutan oyuncu (Player.el_ver_basla; eşya onun elinin çocuğu)
func receive_item(model: Node3D, from: Vector3, read := false, spin := true, veren: Player = null) -> void:
	if not is_inside_tree():
		return
	if FX3E_DEVIR and spin and not read and giyili_mi() and yaprak_kutu(model).size != Vector3.ZERO:
		read = true
	if veren == null or not model.is_inside_tree():
		(get_tree().current_scene if get_tree().current_scene else get_tree().root).add_child(model)
		model.global_position = from
	if FXE_AL and await _al_ucan(model, read, spin, veren):
		return
	if veren != null:
		model.reparent(get_tree().current_scene)
	var to := global_position + Vector3(0, 1.25 * scale.y, 0) + global_transform.basis.z * 0.35
	var tw := create_tween()
	tw.tween_property(model, "global_position", to, 0.05 if GameState.autotest else 0.45).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if rig:
		rig.tut_ham(model, read, spin)


## W20 FX-E ALAN UZANIP ALIR (Handover.pass_to, sahnelerin receive_item'ı: 23 İsmail kartvizit, 10a/12 iç oğlanı, Fatih):
## eskiden eşya alanın göğsünün önüne (1,25 m) 0,45 sn uçuyor, hold_item onu tek karede bebeğin sarkık eline (0,72 m)
## atlatıyor, model eli eşyaya geç varıyordu. Şimdi eşya alanın kol erimindeki buluşma noktasına (göğsün önü, sağ omzun
## önüne yakın) DEVIR_AL'da gelirken alan aynı sürede eşyaya uzanır (_uzan_w; el hedefi eşyanın ortası); buluşunca aynı
## düğüm alanın eline geçer (dünya dönüşümü korunur) ve receive_from'un tutuşa kayma yolundan (_devir_tutus) tutuşa iner.
## Modelsiz (GDeri giyili değil) alan eski yoldan. Döner: true (eşya alındı), false (eski yol uygulanmalı).
## GDERI_FXE0=1 ya da GDERI_FXEAL0=1: eski yol
static var FXE_AL := FXE and not OS.has_environment("GDERI_FXEAL0")
const AL_ONDE := 0.36        # buluşma: göğüs hizasında omzun önünde (m)
const AL_ICE := 0.4          # sağ omuzdan göğüs ortasına doğru oran

func _al_ucan(model: Node3D, read: bool, spin: bool, veren: Player = null) -> bool:
	var gd_a = get_node_or_null("GDeri")
	if rig == null or _arm_r == null or _elbow_r == null or gd_a == null or not gd_a.has_method("giyili") or not gd_a.giyili() \
			or not gd_a.has_method("omuz_erim"):
		return false
	var oa: Array = gd_a.omuz_erim("r")
	if oa.is_empty() or oa[0] == Vector3.INF:
		return false
	var ileri := global_transform.basis.z
	ileri.y = 0.0
	ileri = ileri.normalized() if ileri.length() > 0.01 else Vector3.FORWARD
	var om: Vector3 = oa[0]
	var gogus := global_position + Vector3(0, 1.12 * scale.y, 0) + ileri * 0.28 * scale.y
	var M := om.lerp(Vector3(gogus.x, om.y, gogus.z), AL_ICE) + ileri * AL_ONDE * scale.y
	M.y = lerpf(om.y, gogus.y, 0.7)
	# Kol eriminde (DEVIR_ERIM_PAY): uzanan el eşyaya varır
	var ra := float(oa[1]) * DEVIR_ERIM_PAY
	if M.distance_to(om) > ra:
		M = om + (M - om).normalized() * ra
	rig.lock += 1
	if FXE_AL2:
		return await _al_uzan(model, read, spin, om, ra, gd_a, veren)
	if gd_a.get("_w2") != null and float(gd_a.get("_w2")) < Rig.EMOTE_W2:
		if float(gd_a.get("_w2")) <= 0.0:
			rig.kol_dinlen()
		var bek := 0.0
		while is_inside_tree() and is_instance_valid(model) and float(gd_a.get("_w2")) < Rig.EMOTE_W2 and bek < Rig.EMOTE_W2_SN:
			await get_tree().process_frame
			bek += maxf(get_process_delta_time(), 0.001)
	if not is_inside_tree() or not is_instance_valid(model) or not model.is_inside_tree():
		rig.lock = maxi(0, rig.lock - 1)
		return is_instance_valid(model) == false
	var x0 := model.global_position
	_uzan_hedef = _esya_orta(model)
	_uzan_sol = false
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Eşya buluşmaya yavaşlayarak gelir; el aynı sürede eşyanın ortasına uzanır (hedef her karede eşyanın o anki ortası)
	tw.tween_method(func(w: float):
		if is_instance_valid(model) and model.is_inside_tree():
			model.global_position = x0.lerp(M, w)
			_uzan_hedef = _esya_orta(model), 0.0, 1.0, DEVIR_AL).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(w: float):
		_uzan_w = w, 0.0, 1.0, DEVIR_AL)
	await tw.finished
	if not is_inside_tree() or not is_instance_valid(model) or not model.is_inside_tree():
		rig.lock = maxi(0, rig.lock - 1)
		_uzan_w = 0.0
		return true
	# Tutuşa kayma çağıranı bekletmez (eşya artık elde; eski yolda da hold_item'dan sonra dönülüyordu)
	_devir_tutus(model, read, spin, null, null, null, 0.0, rig.body.rotation.x if rig.body != null else 0.0)
	return true


## W20 FX-E onarım (#7, çürütücü önemli 4): _al_ucan'da eşya hiçbir elde değilken ~1 sn kalıyordu: alanın katman ağırlığı
## (_w2 < EMOTE_W2) beklenirken 0,17 sn verenin elinin önünde duruyor, sonra 0,8 sn tek başına göğsün önündeki buluşmaya
## süzülüyor (EASE_OUT: yolun çoğu ilk yarıda), alanın eli ona ancak sonda varıyordu; tutuşa kayma da beklenmiyordu.
## Şimdi: buluşma verenin elinin (from) kendisi, alanın kol eriminin dışındaysa erimin ucu (AL2_ERIM); eşya AL2_BEKLE boyunca
## verenin elinde durur (oyuncunun "give" uzatışı 0,18 sn'de varır, 0,53'e dek durur), sonra buluşmaya iner; alanın eli
## beklemeden (katman ağırlığı aynı anda açılır) eşyanın o anki ortasına uzanır ve AL2_SURE'de onunla buluşur. Kayıp yol
## yalnız verenin eli alanın eriminden uzaksa (aradaki fark), o da elin uzanışıyla eş zamanlı. Tutuşa kayma beklenir.
## GDERI_FXE0=1 / GDERI_FXEAL0=1 / GDERI_FXEAL20=1: tur 1 yolu (_al_ucan'ın kalanı)
static var FXE_AL2 := FXE_AL and not OS.has_environment("GDERI_FXEAL20")
const AL2_BEKLE := 0.3
const AL2_SURE := 0.6
const AL2_ERIM := 0.95
## W20 FX-E (3. tur, #3d): oyuncunun elinden verilen yaprağın buluşması alanın omzundan bu kadar aşağıda (m)
const VER_ALT := 0.24

func _al_uzan(model: Node3D, read: bool, spin: bool, om: Vector3, ra: float, gd_a: Node, veren: Player = null) -> bool:
	if gd_a.get("_w2") != null and float(gd_a.get("_w2")) <= 0.0:
		rig.kol_dinlen()
	var x0 := model.global_position
	var c0 := _esya_orta(model) if veren == null else _yaprak_alt(model)
	var M := c0
	if M.distance_to(om) > ra * AL2_ERIM:
		M = om + (M - om).normalized() * ra * AL2_ERIM
	if veren != null:
		# Buluşma göğsün altında: omuz hizasında verenin kolu alanın gövdesini kapatıyordu, alanın kolu dümdüzdü
		M.y = minf(M.y, om.y - VER_ALT * scale.y)
		if M.distance_to(om) > ra * AL2_ERIM:
			M = om + (M - om).normalized() * ra * AL2_ERIM
		# Yaprak verenin elinde kalır, onu buluşmaya el götürür
		veren.el_ver_uzat(c0, M, AL2_SURE - 0.1)
	var dM := M - c0
	_uzan_hedef = c0
	_uzan_sol = false
	_uzan_w = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(w: float):
		if is_instance_valid(model) and model.is_inside_tree():
			if veren == null:
				model.global_position = x0 + dM * w
			_uzan_hedef = _esya_orta(model) if veren == null else _yaprak_alt(model), 0.0, 1.0, AL2_SURE - AL2_BEKLE).set_delay(AL2_BEKLE if veren == null else 0.0) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(w: float):
		_uzan_w = w, 0.0, 1.0, AL2_SURE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	if not is_inside_tree() or not is_instance_valid(model) or not model.is_inside_tree():
		rig.lock = maxi(0, rig.lock - 1)
		_uzan_w = 0.0
		return true
	if veren != null and is_instance_valid(veren):
		# Alanın eli tutuşuna yaklaşırken (DEVIR_YAKLAS_SN) veren tutmayı sürdürür, sonra çeker
		veren.el_ver_birak(DEVIR_YAKLAS_SN if DEVIR_YAKLAS else 0.15)
	await _devir_tutus(model, read, spin, null, null, null, 0.0, rig.body.rotation.x if rig.body != null else 0.0)
	return true


## W19 adım 16 ELDEN ELE: veren eşyalı elini ortaya uzatıp tutar, alan oraya uzanır; eller buluşunca AYNI düğüm alanın eline
## geçer (dünya dönüşümü korunur) ve tutuşa kayar, veren bırakıp kolunu çeker. Eskiden veren eşyayı bırakınca silinip yerine
## yenisi alanın göğsüne 0,45 sn uçuyordu; eller hiç yaklaşmıyordu (w18 d v0: el arası 0,53-0,83 m). Verenin elinde eşya
## yoksa model eski yoldan (receive_item) uçar. GDERI_DEVIR0=1 eski yol.
static var DEVIR := not OS.has_environment("GDERI_DEVIR0")
## Uzanış ve bırakış süreleri (sn). Otomatik testte de gerçek: el ele geçiş karede görülsün (stüdyo v; reach_to'nun
## 0,05 sn'lik hızlısında veren kolu alan gelmeden çekiyordu, w18 d v1)
const DEVIR_UZAN := 0.6
const DEVIR_BIRAK := 0.7
## Alanın uzanışı (sn): el dinlenmeden buluşmaya ~0,7 m gider; 0,45 sn'de tepe 3,7 m/s idi (kare başı 25 cm, stüdyo v9)
const DEVIR_AL := 0.8
## Alanın eli yaprağın ortasından verenin eline bu oranda (0: orta; 0,4'te el arası 0,2 m altında, el yaprağın üstünde)
const DEVIR_ORTA := 0.4
## Buluşma noktası alanın omzundan (yerden DEVIR_OMUZ × boy) kol boyundan (DEVIR_KOL_BOY × boy) uzaksa alan aradaki farkın
## 0,5 m'sinde 1 rad olacak oranda, en çok DEVIR_EGIL kadar öne eğilir (tahttaki Fatih: iç oğlanı kürsünün önünde, 1,1 m
## önde ve 0,7 m aşağıda; eller buluşamıyordu). 0,4'te kaftanlı Fatih ayak bileğinden tahta gibi eğiliyordu (stüdyo vy2r, oyun
## 10a): 0,15 ve veren kaldırır (DEVIR_KALDIR)
const DEVIR_OMUZ := 1.42
const DEVIR_KOL_BOY := 0.6
const DEVIR_EGIL := 0.15
## Alan verenden bu kadar (m) yüksekte durunca (kürsü) veren eşyayı buluşmaya kaldırır: buluşma yüksekliği verenin elinden
## alanın göğsüne DEVIR_KALDIR oranında (0,5'te eğilme 0,4 rad sınırına dayanıyordu, stüdyo vy2: el arası 0,215)
const DEVIR_YUKSEK := 0.3
const DEVIR_KALDIR := 0.8
## Tutuşa kayma: en az DEVIR_SN; dönüş açısı büyükse açısal hız tepesi DEVIR_ACI_HIZ'ı (rad/s; smoothstep tepesi 1,5 ×
## açı / süre) aşmayacak kadar uzun: 15 fps'te kare başı ≤ 13°. w18 d v2'de yeni eşya dönüşü 0 başladığından tek karede 60°
const DEVIR_SN := 0.25
const DEVIR_ACI_HIZ := 3.5
## W19M onarım (Ö4): alanın elindeki kavranan eşya devirdeki dönüşünden Rig'in dik dönüşüne kare sınırıyla döner (Rig.update
## "devir_q"). GDERI_VARISDIK0=1: eski yol (birim dönüşe tween, sonra Rig'in dikmesi)
static var VARIS_DIK := not OS.has_environment("GDERI_VARISDIK0")
## Devirde eşyanın dünyadaki dönüşü kare başı en çok (rad; 13°): oyun içi şerit kareleri 0,056-0,1 sn sürüyor (çürütücü mv1
## ölçüsü dt), açısal hız sınırı (DEVIR_ACI_HIZ × dt) 0,1 sn'lik karede 20° veriyordu. 60 fps oyunda bağlamaz (3,3°)
const DEVIR_KARE_EN := 0.227
## Dönüş sınırı ilk bu kadar sürede (sn) sıfırdan DEVIR_ACI_HIZ'a çıkar (eşya elde birden dönmeye başlamasın)
const DEVIR_ACI_ISIN := 0.25
static var DEVIR_SAYIM := VARIS_DIK
## Alanın kolu tutuş pozuna bu sürede iner; eşyanın kayması en az bu kadar sürer (kol inerken eşya kolun dönüşünü
## kayma ağırlığı kadar alır: kayma bitmeden kol durur)
const DEVIR_KOL := 0.6
## W19M onarım 2 (çürütücü mv2: 12 Fatih devir yan şeridi 6 puan, "eşyayı düz avuçta tepsi gibi öne uzanmış kolla >1 sn
## tutuyor"): eşyayı kendisi incelemek için alan (okumuyor, kimseye göstermiyor: goster_alici yok) kolunu hold_item'ın gösterme
## pozuna (üst kol -0,9 öne, dirsek -0,95: el omuzdan ~0,45 m önde) değil, dirsek gövdenin yanında, ön kol öne-yukarı
## (el ~0,27 m önde, göğsün üstü) inceleme pozuna indirir. GDERI_DEVIRBAK0=1: gösterme pozu
## Onarım 2 ölçüsü (stüdyo vb1r, kol (-0,4, 0, -0,3) dirsek -1,6: bebek tutuş noktası omuzdan 2 cm aşağı, 33 cm önde): model
## eli omzunun 20 cm altında, ön kol yatay öne (yan görüntüde yine tepsi). Kol -0,55 öne, 0,5 içe dönük, dirsek -1,65: tutuş
## noktası omuzdan 4 cm yukarı, 27 cm önde, omzun 17 cm içinde (bebek geometrisiyle hesap): eşya göğsün önünde, baş ona eğik.
## İçe dönüşsüz denemede (vb2r, kol (-0,6, 0, -0,4)) el omzun önünde kalıyor, eşya omuz hizasında yana sunuluyordu
static var DEVIR_BAK := not OS.has_environment("GDERI_DEVIRBAK0")
## W19M onarım 3 (KAVRAMAAUDIT, tests/run_tests.sh testi düşürür): eşyadan kurulan tutuşa (okuma kenarları, düz avuç, eşya
## çimdiği) geçen alanın eli devir karesinde tutuşta değildi: eşya buluşmadan kayarken kol kemikleri anlık görüntüden slerp'le
## (_el_karis) arkadan geliyordu. Başsız autotest: 10a Fatih okuma çimdiği avuç 0,61 / 0,19 m; 12 değişkenlerinde iç oğlanı düz
## avuç 1,7-11,7 cm, Fatih 3,2-6,0 cm, eşya çimdiği 7-14 cm (taban 10a 0 satır). Kök: el eşyaya varmadan eşya yürüyordu. Yeni
## sıra: sahiplik geçer, eşya buluşmada durur (veren eli olduğu pozda tutar), alanın eli DEVIR_YAKLAS_SN'de tutuşuna yaklaşır
## (GDeri hedefte karıştırır; yaklaşan el kavrama saymaz), varınca veren bırakır ve eşya tutuşa kayar; el onu tutuşundan izler.
## Gösterilen yaprak (GDeri elden yerleştirir) eski yolda. GDERI_DEVIRYAKLAS0=1: eski yol
static var DEVIR_YAKLAS := not OS.has_environment("GDERI_DEVIRYAKLAS0")
## W19Y5 (#38, çürütücü mv3: 12:repair geri alma devri 7-9'da sahiplik karesinde el aralığı 0,23-0,30 m). Kürsüde oturan veren
## (Fatih) eşyayı omzundan erimin dışındaki buluşmaya uzatıyordu: eli 0,97 erimde kalıyor (oyun x12r: verenin hedefi y 1,26, eli
## 1,53), alanın (iç oğlanı) kolu da eşyaya 0,3 m yetişemiyordu. Buluşma iki kolun eriminin kesişimine çekilir (omuzlar ve erim
## GDeri'den, erimin DEVIR_ERIM_PAY'ı); kesişim yoksa omuzlar arası doğruda erimlerle orantılı nokta (alan eğilerek yetişir).
## İki erimin içindeki buluşma değişmez. GDERI_DEVIRERIM0=1: eski yol
static var DEVIR_ERIM := not OS.has_environment("GDERI_DEVIRERIM0")
const DEVIR_ERIM_PAY := 0.9
## Eski kol karışımının süresi (DEVIR_KOL). Stüdyo w3 (15 fps): 0,5 sn'de alanın el kemiği kare başı 25,2° dönüyordu (w3p,
## w3k; bayrak kapalı 21,2/20,9), 0,6 sn'de 21,1; okuyan alanın boş eli dinlenmeden kâğıdın kenarına ~0,5 m gelir (SINE tepe
## ~1,3 m/s). Eşya-el uzaklığının en büyüğü w3p/w3k 0,008 m (bayrak kapalı 0,068/0,050)
const DEVIR_YAKLAS_SN := 0.6
const DEVIR_BAK_KOL := Vector3(-0.55, -0.5, -0.15)
const DEVIR_BAK_DIRSEK := -1.65


func receive_from(giver: Node3D, model: Node3D = null, read := false, spin := true) -> Node3D:
	if not is_inside_tree() or rig == null or _arm_r == null or _elbow_r == null:
		return null
	var g_rig := Handover.rig_of(giver)
	var m: Node3D = null
	if DEVIR and g_rig != null and is_instance_valid(g_rig._held) and g_rig._held.get_child_count() > 0 and giver.is_inside_tree():
		m = g_rig._held.get_child(0) as Node3D
	if m == null:
		# Verenin elinde eşya yok (ya da eski yol): eşya verenin elinden uçar
		var from := giver.global_position + Vector3(0, 1.2, 0) if giver != null and is_instance_valid(giver) else global_position + Vector3(0, 1.2, 0)
		if g_rig != null and is_instance_valid(g_rig._held) and g_rig._held.get_child_count() > 0:
			from = (g_rig._held.get_child(0) as Node3D).global_position
		if g_rig != null:
			g_rig.birak_ham()
		if model != null:
			await receive_item(model, from, read, spin)
		return model
	if FX3E_DEVIR and spin and not read and giyili_mi() and yaprak_kutu(m).size != Vector3.ZERO:
		read = true          # W20 FX-E (3. tur, #3d): eline aldığı ince yaprağı okur (receive_item'daki gibi)
	# Çağıranın yedek modeli: verenin elindeki düğüm geçer (çağıran dönen düğümü kullanır). W19M onarım 2 (çürütücü mv2
	# küçük): yedek ancak devir tamamlanınca silinir; yarıda kalırsa geri döner (çağıran eski yoldan onu uçurur). Önceden baştan
	# siliniyor, devir yarıda kalınca çağıran (12 _give_to_fatih) form modeline düşüyordu: telefon forma dönüşürdü
	var yedek: Node3D = model if model != null and model != m and not model.is_inside_tree() else null
	var gp := giver as Person
	var gd = giver.get_node_or_null("GDeri")
	if g_rig._held_read and gp != null:
		# Okuyan veren (10a: Nihat formu iki elle okur) önce yaprağı tek elle gösterme tutuşuna alır: aynı düğüm, dünya yeri
		# korunur; GDeri yaprağı tutuşa, kolları (_el_karis) yeni dallarına kaydırır. Alan bu sürede gelir
		var xg := m.global_transform
		var g_hn0 := Transform3D()
		g_rig.tut_ham(m, false, false)
		# W19M onarım 3 (KAVRAMAAUDIT, 12:next başsız autotest 6 koşuda 3: Fatih tezkireyi geri verirken sağ eli eşya çimdiğinde
		# avuç 4,2-22,4 cm; devir ölçümü: el_karis 0,05-0,20, okuma kapalı, devir_q): yeni tutuş eşyadan kuruluyorsa (gösterilen yaprak
		# değil) sol el kenarında tutmayı sürdürür, eşya yerinde durur, sağ el DEVIR_YAKLAS_SN'de yeni tutuşuna yaklaşır; sonra sol
		# el bırakır ve eşya tutuş yerine kayar (sağ el onu tutuşundan izler)
		var g_yak := 0.0
		if gd != null and gd.has_method("giyili") and gd.giyili() and is_instance_valid(g_rig._held):
			g_hn0 = g_rig._held.transform
			g_rig._held.global_transform = xg * m.transform.affine_inverse()
			if DEVIR_YAKLAS and VARIS_DIK and gd.has_method("devir_esya_tutus") and gd.devir_esya_tutus():
				g_yak = DEVIR_YAKLAS_SN
				gp._el_yaklas = true
				gp._el_sol_tut = true
				gp._el_karis_bas(g_yak)
			else:
				gp._el_karis_bas(DEVIR_KOL)
				m.set_meta("gd_devir", {"el": true, "esk": xg})
		if VARIS_DIK and is_instance_valid(g_rig._held):
			# W19M onarım 2: yaprak olmayan okunan eşya (12.4 kumanda, tezkire; GDeri gd_devir'i yalnız yaprakta yürütür) Rig'in
			# dik dönüşüne tek karede geçiyordu (oyun r12b devir 7/8 ilk kare 60°/53°): okurkenki dünya dönüşünden kare başı
			# sınırla döner (Rig._devir_don, alandaki gibi)
			g_rig._held.set_meta("devir_q", xg.basis.orthonormalized().get_rotation_quaternion())
			g_rig._held.set_meta("devir_t", -g_yak)
		if g_yak > 0.0:
			gp._tutus_kaydir(g_rig._held, g_hn0, g_yak, DEVIR_KOL)
			await get_tree().create_timer(g_yak, false).timeout
			if is_instance_valid(gp):
				gp._el_yaklas = false
				gp._el_sol_tut = false
				gp._el_karis_bas(DEVIR_BIRAK, "l")          # yalnız sol el kenardan iner
		await get_tree().create_timer(DEVIR_KOL, false).timeout
		# W19M4: veren beklerken silinmiş olabilir (geçersiz düğümde is_inside_tree hata verir)
		if not is_inside_tree() or not is_instance_valid(m) or not is_instance_valid(giver) or not giver.is_inside_tree():
			return yedek
	var g_el: Vector3 = m.global_position
	if gd != null and gd.has_method("giyili") and gd.giyili() and gd.has_method("el_konumu"):
		g_el = gd.el_cizilen("r") if DEVIR_ERIM and gd.has_method("el_cizilen") else gd.el_konumu("r")
	# Buluşma: verenin eliyle alanın göğsünün arası (alana biraz yakın: alan kolunu daha az açar)
	var gogus := global_position + Vector3(0, 1.12 * scale.y, 0) + global_transform.basis.z.normalized() * 0.28
	var M := g_el.lerp(gogus, 0.45)
	M.y = lerpf(g_el.y, gogus.y, 0.5)
	if global_position.y - giver.global_position.y > DEVIR_YUKSEK:
		# Alan yüksekte (kürsüdeki Fatih): veren eşyayı yukarı kaldırır, buluşma alanın göğsüne yakın. Ortada buluşunca Fatih
		# ayak bileğinden tahta gibi 23° öne eğiliyordu (stüdyo vy2r, oyun 10a fatih devir #4-#6)
		M.y = lerpf(g_el.y, gogus.y, DEVIR_KALDIR)
	var gd_al = get_node_or_null("GDeri")
	if DEVIR_ERIM and gd != null and gd_al != null and gd.has_method("omuz_erim") and gd.giyili() \
			and gd_al.has_method("omuz_erim") and gd_al.giyili():
		M = _devir_bulus(M, gd.omuz_erim("r"), gd_al.omuz_erim("r"))
	var yon := (giver.global_position - global_position)
	yon.y = 0.0
	yon = yon.normalized() if yon.length() > 0.01 else Vector3.ZERO
	if gp != null:
		gp._uzat(M + yon * 0.03, DEVIR_UZAN)
	# Alan uzanır (kol IK'si ve GDeri el hedefi). Katman 1'deki alan önce katman 2'ye geçer (Rig.EMOTE_W2'ye dek, tepkideki
	# gibi): geçiş (0,2 sn) uzanışla üst üste binince el tek karede 31 cm atlıyordu (stüdyo v7, Fatih alan)
	rig.lock += 1
	var gd_a = get_node_or_null("GDeri")
	if gd_a != null and gd_a.get("_w2") != null and float(gd_a.get("_w2")) < Rig.EMOTE_W2:
		if float(gd_a.get("_w2")) <= 0.0:
			rig.kol_dinlen()
		var bek := 0.0
		while is_inside_tree() and float(gd_a.get("_w2")) < Rig.EMOTE_W2 and bek < Rig.EMOTE_W2_SN:
			await get_tree().process_frame
			bek += maxf(get_process_delta_time(), 0.001)
		if not is_inside_tree():
			rig.lock = maxi(0, rig.lock - 1)
			_devir_vazgec(gp)
			return yedek
	var r0 := _arm_r.rotation
	var e0 := _elbow_r.rotation
	Rig.reach(_arm_r, _elbow_r, M - yon * 0.03, Vector3.DOWN + global_transform.basis.x * 0.6)
	var r1 := _arm_r.rotation
	var e1 := _elbow_r.rotation
	_arm_r.rotation = r0
	_elbow_r.rotation = e0
	_uzan_hedef = M - yon * 0.03
	_uzan_sol = false
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var model_al: bool = gd_a != null and gd_a.has_method("giyili") and gd_a.giyili()
	var govde_x := rig.body.rotation.x if rig.body != null else 0.0
	var asim := (global_position + Vector3(0, DEVIR_OMUZ * scale.y, 0)).distance_to(M) - DEVIR_KOL_BOY * scale.y
	var egil := clampf(asim / 0.5, 0.0, DEVIR_EGIL)
	if egil > 0.02 and rig.body != null:
		tw.tween_property(rig.body, "rotation:x", govde_x + egil, DEVIR_AL)
	if not model_al:
		tw.tween_property(_arm_r, "rotation", r1, DEVIR_AL)
		tw.tween_property(_elbow_r, "rotation", e1, DEVIR_AL)
	# GDeri'li alanda bebeğin kolu dinlenmede kalır: model eli bebeğin avucundan buluşmaya düz gider (_uzan_w). Bebek kolu da
	# uzanınca iki ağırlık üst üste biniyor, el yolun başında iki kat hızlanıyordu. El hedefi eşyanın üstünde, ortasından
	# verenin eline DEVIR_ORTA kadar (alana 3 cm yakın; veren uzatırken eşya da gelir): buluşma noktasında el iri verenin
	# (asker) yaprağına 14 cm varamıyordu (v13); tam ortada eller 20 cm aralı kalıyordu (v14)
	tw.tween_method(func(w: float):
		if is_instance_valid(m) and m.is_inside_tree():
			var ve: Vector3 = m.global_position
			if gd != null and is_instance_valid(gd) and gd.has_method("el_konumu") and gd.giyili():
				# W19Y5: çizilen el (işlemde iskelet ham klip pozunda; GDeri.el_cizilen)
				ve = gd.el_cizilen("r") if DEVIR_ERIM and gd.has_method("el_cizilen") else gd.el_konumu("r")
			_uzan_hedef = _esya_orta(m).lerp(ve, DEVIR_ORTA) - yon * 0.03
		_uzan_w = w, 0.0, 1.0, DEVIR_AL)
	await tw.finished
	if not is_inside_tree() or not is_instance_valid(m):
		rig.lock = maxi(0, rig.lock - 1)
		_uzan_w = 0.0
		_devir_vazgec(gp)
		return yedek
	return await _devir_tutus(m, read, spin, yedek, gp, g_rig, egil, govde_x)


## W20 FX-E: receive_from'un el ele kısmı (buluşmada aynı düğüm alanın eline geçer, tutuşa kayar, veren bırakır) ayrı
## işlevde: uçarak gelen eşyayı (receive_item) alan da aynı yoldan alır (_al_ucan). Davranış receive_from için aynı.
func _devir_tutus(m: Node3D, read: bool, spin: bool, yedek: Node3D, gp: Person, g_rig: Rig, egil: float, govde_x: float) -> Node3D:
	# El ele: aynı düğüm alanın eline (dünya dönüşümü korunur), sonra tutuşa kayar. GDeri'de alanın eli uzanma hedefinden
	# (_uzan_w) gösterme tutuşuna geçer; tutan el buluşmada kalır (_devir_w 1) ve DEVIR_KOL'da tutuş yerine çekilir. Uzanma
	# ağırlığı 0,35 sn'de sönünce el uzanılan noktadan tutuşa tek karede 13 cm sıçrıyordu (stüdyo v4)
	var xf := m.global_transform
	_devir_hedef = _uzan_hedef
	rig.lock = maxi(0, rig.lock - 1)
	rig.tut_ham(m, read, spin)
	if yedek != null and is_instance_valid(yedek):
		yedek.free()
	# W19M onarım (Ö1): Rig eldeki eşyayı 12 karede bir sayar; alanın eli kavrama dalına ancak sonraki sayımda geçiyor, o
	# karede eşyaya 12 cm sıçrıyordu (stüdyo vp2). Sayım bir sonraki karede (kol dalı _el_karis'le kayar)
	if DEVIR_SAYIM:
		rig._hold_check = 1
	_uzan_w = 0.0
	_devir_w = 1.0
	var model_el = get_node_or_null("GDeri")
	var gd_tut: bool = model_el != null and model_el.has_method("giyili") and model_el.giyili()
	# W19M onarım 3: eşyadan kurulan tutuşta önce el eşyaya yaklaşır (DEVIR_YAKLAS); kol, eşyanın kayması ve verenin bırakışı
	# bu süre kadar sonra başlar
	var yaklas := DEVIR_YAKLAS_SN if DEVIR_YAKLAS and gd_tut and model_el.has_method("devir_esya_tutus") \
			and model_el.devir_esya_tutus() else 0.0
	_el_yaklas = yaklas > 0.0
	_el_karis_bas(yaklas if yaklas > 0.0 else DEVIR_KOL)
	var hn := rig._held
	if hn != null and is_instance_valid(hn) and m.get_parent() == hn:
		# Kol tutuş pozuna hold_item'ın 0,35 sn'lik doğrusal tween'i yerine SINE ile DEVIR_KOL sürede iner (aynı hedef; sonra
		# kurulan tween her karede üstüne yazar): dirsek altındaki eşya kolla birlikte kare başı 27° dönüyordu (stüdyo v3)
		var tk := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		# İnceleyen alan (spin: elinde döndürür); getirip götüren (12 _page_return'de iç oğlanı, spin yok) gösterme pozunda taşır
		var bak := DEVIR_BAK and not read and spin and not has_meta("goster_alici")
		tk.tween_property(_arm_r, "rotation", DEVIR_BAK_KOL if bak else Vector3(-0.8 if read else -0.9, 0, -0.35), DEVIR_KOL).set_delay(yaklas)
		tk.tween_property(_elbow_r, "rotation:x", DEVIR_BAK_DIRSEK if bak else -0.95, DEVIR_KOL).set_delay(yaklas)
		# Tutuş düğümü (hold_item'ın dirsek altındaki düğümü) eşyayı yerinde bırakacak yerden başlar, kişinin çerçevesinde
		# kendi yerine (dirseğe bağlı, kolla birlikte inen) kayar. GDeri'li kişide gösterilen yaprağı ve okunan eşyayı GDeri
		# yerleştirir: onlar gd_devir metasıyla kayar
		var hedef := hn.transform
		hn.global_transform = xf * m.transform.affine_inverse()
		if read and gd_tut:
			# eller kenarlara eşyayla aynı sürede kayar; W19M onarım 3: eller yaklaşırken (bek) eşya buluşmada durur, eller
			# varınca eşyayı tutuşlarından izler (kol karışımı yeniden başlamaz)
			hn.set_meta("gd_devir", {"en": DEVIR_KOL, "el": gd_tut and yaklas <= 0.0, "bek": yaklas})
		else:
			m.set_meta("gd_devir", {"el": gd_tut, "esk": xf})
			# Kayma sürerken GDeri imzası tutuş düğümünü de sayar (g_deri _dis_yazar; okuma tutuşunda saymaz)
			hn.set_meta("devir_kay", true)
			var dir := hn.get_parent() as Node3D
			var ref0 := global_transform.affine_inverse() * hn.global_transform
			if VARIS_DIK and not read:
				# W19M onarım (Ö4): kavranan eşyanın (telefon, küp) dönüşünü Rig yürütür: her karede diktiği dönüşe (held_basis)
				# devirdeki dünya dönüşünden kare başı sınırla döner (Rig.update, "devir_q"); burada yalnız yer kayar. Önceden
				# hedef birim dönüşken ön kolla birlikte dönüyor, yarım tura varınca kısa yol tek karede 80° atlıyor, kayma
				# bitince Rig eşyayı tek karede 107° dikiyordu (stüdyo vp1, telefon Fatih'in elinde)
				hn.set_meta("devir_q", hn.global_basis.orthonormalized().get_rotation_quaternion())
				hn.set_meta("devir_t", -yaklas)          # W19M onarım 3: yaklaşma bitene dek dönmez (Rig._devir_don)
				if rig._held_tw != null and rig._held_tw.is_valid():
					# İnceleme dönüşü (hold_item spin) eşya ele oturunca başlar: ikisi üst üste kare başı 18° (oyun 12, küp)
					rig._held_tw.pause()
				# W19M onarım 3: tween tutuş düğümüne bağlı (yaklaşmayla uzayan kayma sürerken düğüm silinirse tween de biter)
				var tk3 := hn.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				var kay3 := func(w: float):
					if is_instance_valid(hn) and is_instance_valid(dir) and hn.get_parent() == dir and is_inside_tree():
						var son := global_transform.affine_inverse() * (dir.global_transform * hedef)
						hn.global_position = global_transform * ref0.origin.lerp(son.origin, w)
				if yaklas > 0.0:
					tk3.tween_method(kay3, 0.0, 0.0, yaklas)          # W19M onarım 3: yaklaşmada buluşmada durur
				tk3.tween_method(kay3, 0.0, 1.0, DEVIR_KOL)
				tk3.tween_callback(func():
					if is_instance_valid(hn):
						hn.position = hedef.origin
						hn.remove_meta("devir_kay"))
			else:
				var aci := Quaternion(hn.transform.basis.orthonormalized()).angle_to(Quaternion(hedef.basis.orthonormalized()))
				# W19M onarım 3: tween tutuş düğümüne bağlı (yaklaşmayla uzayan kayma sürerken düğüm silinirse tween de biter)
				var tk2 := hn.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				var kay2 := func(w: float):
					if is_instance_valid(hn) and is_instance_valid(dir) and hn.get_parent() == dir and is_inside_tree():
						var son := global_transform.affine_inverse() * (dir.global_transform * hedef)
						hn.global_transform = global_transform * ref0.interpolate_with(son, w)
				if yaklas > 0.0:
					tk2.tween_method(kay2, 0.0, 0.0, yaklas)          # W19M onarım 3: yaklaşmada buluşmada durur
				tk2.tween_method(kay2, 0.0, 1.0, maxf(DEVIR_KOL, 1.5 * aci / DEVIR_ACI_HIZ))
				tk2.tween_callback(func():
					if is_instance_valid(hn):
						hn.transform = hedef
						hn.remove_meta("devir_kay"))
	if yaklas > 0.0:
		# W19M onarım 3: alanın eli tutuşuna varana dek veren eşyayı olduğu yerde tutar (kolu o pozda durur), sonra bırakır
		if gp != null and is_instance_valid(gp):
			gp._el_karis_tut()
		await get_tree().create_timer(yaklas, false).timeout
		_el_yaklas = false
		if gp != null and is_instance_valid(gp) and not gp.is_inside_tree():
			gp = null
	if g_rig != null and g_rig._held != null and is_instance_valid(g_rig._held) and g_rig._held.get_child_count() == 0:
		g_rig.birak_ham()
		# Veren boş elini indirir: kol dalı yaprak tutuşundan bebeğin koluna geçer; Rig eldeki eşyayı 12 karede bir sayar,
		# geçiş birkaç kare sonra el tek karede 25 cm sıçrayarak oluyordu (stüdyo v7, Nihat veren). Sayım bir sonraki karede,
		# kol iki dal arasında DEVIR_BIRAK'ta kayar
		g_rig._hold_check = 1
		if gp != null:
			gp._el_karis_bas(DEVIR_BIRAK)
	var tw2 := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw2.tween_property(self, "_devir_w", 0.0, DEVIR_KOL)
	if egil > 0.02 and rig.body != null:
		tw2.parallel().tween_property(rig.body, "rotation:x", govde_x, DEVIR_KOL)
	if gp != null and is_instance_valid(gp):
		gp._uzat_birak(DEVIR_BIRAK, g_rig != null and g_rig._held == null)
	await tw2.finished
	return m



## W19M onarım (çürütücü küçük): devir yarıda kalınca (alan ağaçtan çıktı, eşya silindi) veren uzattığı kolu çeker ve
## _uzat'ın kilidini bırakır (önceden kilit ve _devir_w 1'de kalıyor, veren kolu uzalı donuyordu)
## Buluşma noktası iki kolun eriminde (DEVIR_ERIM): og/oa [omuz, erim] (GDeri.omuz_erim). Kürelere sırayla izdüşüm (iki dışbükey
## kümenin kesişimine yakınsar); kesişim yoksa omuzlar arası doğruda erimlerle orantılı nokta
static func _devir_bulus(M: Vector3, og: Array, oa: Array) -> Vector3:
	var sg: Vector3 = og[0]
	var sa: Vector3 = oa[0]
	if sg == Vector3.INF or sa == Vector3.INF:
		return M
	var rg := float(og[1]) * DEVIR_ERIM_PAY
	var ra := float(oa[1]) * DEVIR_ERIM_PAY
	if M.distance_to(sg) <= rg and M.distance_to(sa) <= ra:
		return M
	if sg.distance_to(sa) >= rg + ra:
		return sg + (sa - sg) * (rg / maxf(rg + ra, 0.001))
	var p := M
	for i in 24:
		if p.distance_to(sg) > rg:
			p = sg + (p - sg).normalized() * rg
		if p.distance_to(sa) > ra:
			p = sa + (p - sa).normalized() * ra
		if p.distance_to(sg) <= rg + 0.003:
			break
	return p


func _devir_vazgec(gp: Person) -> void:
	if gp != null and is_instance_valid(gp) and gp.is_inside_tree() and gp._devir_veren:
		gp._uzat_birak(DEVIR_BIRAK)


## Elden ele vermede verenin kolu: eşyalı el hedefe uzanır ve orada TUTAR (reach_to gibi kendiliğinden geri çekmez);
## _uzat_birak ile önceki pozuna döner. GDeri'nin el hedefi (_uzan_w) kullanılmaz: uzanma dalı gösterme tutuşunu
## (_goster_tutus) kapatıyor, el bebeğin bilek açısına dönüp kâğıdı tek karede 76° döndürüyordu (stüdyo v1). GDeri tutuşu
## _devir_w ağırlığıyla _devir_hedef'e (buluşma noktası) uzatır; bebeğin kolu da oraya uzanır (modelsiz kişi)
var _uzat_r0 := Vector3.ZERO
var _uzat_e0 := Vector3.ZERO
var _devir_w := 0.0
var _devir_hedef := Vector3.ZERO
## W19M onarım (Ö1, Ö4): bu kişi eşyayı uzatan veren (_uzat → _uzat_birak sonu). GDeri kavranan eşyayı (telefon, küp) da
## buluşmaya uzatır (_devir_uzat; alanın _devir_w'si değil), Rig eşyayı gövdeye dik tutar (uzatma kilidi onu ön kola yatırıyor,
## telefon 0,2 sn'de 100° dönüyordu: stüdyo vp1 kare başı 17°)
var _devir_veren := false
## El karışımı: GDeri kolları bu ağırlıkla (1 → 0) devir anındaki pozlarından (her yeni _el_karis_no'da alınan görüntü) o
## karedeki dallarının pozuna kaydırır. Devirde kol dalı değişiyor (uzanma → tutuş ya da okuma kenarları; verende tutuş →
## bebeğin kolu): okuyan alanın boş eli dinlenmeden kâğıdın kenarına tek karede 56 cm atlıyordu (stüdyo v8o)
var _el_karis := 0.0
var _el_karis_no := 0
var _el_karis_tw: Tween

## yan: karışım yalnız bu koldadır ("l"/"r"; boş: iki kol). W19M onarım 3
func _el_karis_bas(sure: float, yan := "") -> void:
	if _el_karis_tw != null and _el_karis_tw.is_valid():
		_el_karis_tw.kill()
	_el_karis_no += 1
	_el_karis = 1.0
	_el_karis_yan = yan
	_el_karis_tw = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_el_karis_tw.tween_property(self, "_el_karis", 0.0, sure)

## W19M onarım 3: karışım yaklaşan alanın eli için (GDeri eşyadan kurulan tutuşu hedefte karıştırır, yaklaşan el kavrama
## saymaz); receive_from yaklaşma bitince indirir
var _el_yaklas := false

## W19M onarım 3: veren, alanın eli eşyaya yaklaşırken kolunu devir anındaki pozunda tutar (karışım 1'de durur); bırakınca
## _el_karis_bas o pozdan dinlenmeye kaydırır
func _el_karis_tut() -> void:
	if _el_karis_tw != null and _el_karis_tw.is_valid():
		_el_karis_tw.kill()
	_el_karis_no += 1
	_el_karis = 1.0
	_el_karis_yan = ""

## W19M onarım 3: okuyan veren yaprak olmayan eşyayı tek ele alırken sol eli kenarında tutar (GDeri o kolu karışımın başındaki
## pozunda tutar); _el_karis_yan: karışımın kolu
var _el_sol_tut := false
var _el_karis_yan := ""

## W19M onarım 3: tutuş düğümü (dirseğin çocuğu) önce bek sn kişinin çerçevesinde olduğu yerde durur (eşya yerinde, el ona
## yaklaşır), sonra sure sn'de kendi yerine (hedef: dirseğe göre) kayar; dönüşünü Rig yürütür (devir_q). Tween düğüme bağlı
func _tutus_kaydir(hn: Node3D, hedef: Transform3D, bek: float, sure: float) -> void:
	if hn == null or not is_instance_valid(hn):
		return
	var dir := hn.get_parent() as Node3D
	var ref0 := global_transform.affine_inverse() * hn.global_transform
	hn.set_meta("devir_kay", true)
	var kay := func(w: float):
		if is_instance_valid(hn) and is_instance_valid(dir) and hn.get_parent() == dir and is_inside_tree():
			var son := global_transform.affine_inverse() * (dir.global_transform * hedef)
			hn.global_position = global_transform * ref0.origin.lerp(son.origin, w)
	var tk := hn.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tk.tween_method(kay, 0.0, 0.0, bek)
	tk.tween_method(kay, 0.0, 1.0, sure)
	tk.tween_callback(func():
		if is_instance_valid(hn):
			hn.position = hedef.origin
			hn.remove_meta("devir_kay"))


## Eşyanın ağlarının dünya kutusunun ortası (ağ yoksa düğümün yeri)
## Yaprağın alt kenarı: alan, verenin tuttuğu kâğıdı ortasından değil kenarından tutar (30 Aralık, 17: el kâğıdın ortasından delip çıkıyor,
## kolu kâğıdın arkasında kaldığı için kopuk duruyordu)
static func _yaprak_alt(m: Node3D) -> Vector3:
	var c := _esya_orta(m)
	var alt := c.y
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh != null and mi.is_visible_in_tree():
			alt = minf(alt, (mi.global_transform * mi.mesh.get_aabb()).position.y)
	return Vector3(c.x, minf(c.y, alt + 0.015), c.z)


static func _esya_orta(m: Node3D) -> Vector3:
	var ab := AABB()
	var ilk := true
	for c in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		ab = b if ilk else ab.merge(b)
		ilk = false
	return m.global_position if ilk else ab.get_center()


func _uzat(target: Vector3, sure: float) -> void:
	if rig == null or _arm_r == null or _elbow_r == null:
		return
	rig.lock += 1
	_uzat_r0 = _arm_r.rotation
	_uzat_e0 = _elbow_r.rotation
	Rig.reach(_arm_r, _elbow_r, target, Vector3.DOWN + global_transform.basis.x * 0.6)
	var r1 := _arm_r.rotation
	var e1 := _elbow_r.rotation
	_arm_r.rotation = _uzat_r0
	_elbow_r.rotation = _uzat_e0
	_devir_hedef = target
	_devir_veren = true
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_arm_r, "rotation", r1, sure)
	tw.tween_property(_elbow_r, "rotation", e1, sure)
	tw.tween_property(self, "_devir_w", 1.0, sure)


## bos: el eşyayı verdi; kol tutuş pozuna değil dinlenmeye iner (tutuş pozuna dönüp Rig bırakınca ikinci kez iniyordu)
## GDeri'li verende bebek kolu hemen dinlenmeye geçer, model kolu oraya _el_karis ile (receive_from başlatır) kayar
func _uzat_birak(sure: float, bos := false) -> void:
	if rig == null or _arm_r == null:
		return
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var gd_v = get_node_or_null("GDeri")
	if bos and gd_v != null and gd_v.has_method("giyili") and gd_v.giyili():
		_arm_r.rotation = Vector3(0, 0, rig.arm_rest_z)
		_elbow_r.rotation = Vector3(-0.14, 0, 0)
		tw.tween_interval(sure)
	else:
		tw.tween_property(_arm_r, "rotation", Vector3(0, 0, rig.arm_rest_z) if bos else _uzat_r0, sure)
		tw.tween_property(_elbow_r, "rotation", Vector3(-0.14, 0, 0) if bos else _uzat_e0, sure)
	tw.tween_property(self, "_devir_w", 0.0, sure)
	await tw.finished
	_devir_veren = false
	rig.lock = maxi(0, rig.lock - 1)


func face_toward(p: Vector3) -> void:
	var to := p - global_position
	if Vector2(to.x, to.z).length() > 0.01:
		global_rotation = Vector3(0, atan2(to.x, to.z), 0)


## leave(hide) yolunun sonu: kişi göz önünde silinmez. Görülüyorsa aynı adımla yürümeyi sürdürür (duvarda yana döner), köşeyi
## dönünce, uzaklaşınca ya da oyuncu başka yana bakınca gizlenir. Sahne betiği yerini değiştirirse karışmaz
func _gozden_cik(dir: Vector3, hiz: float) -> void:
	if GameState.autotest or not _goruluyor():
		visible = false
		return
	var zeminli := not is_nan(Unclip.floor_y(self, global_position, 0.6, 0.6))
	var d := {"t": 0.0, "yon": dir, "yer": global_position, "bak": 0.0, "dur": false, "bitti": false}
	var adim := func(t: float) -> void:
		var dt: float = t - float(d["t"])
		d["t"] = t
		if d["bitti"]:
			return
		if not visible or global_position.distance_to(d["yer"]) > 0.5:
			d["bitti"] = true
			return
		d["bak"] = float(d["bak"]) - dt
		if float(d["bak"]) <= 0.0:
			d["bak"] = 0.2
			if not _goruluyor():
				visible = false
				return
			d["dur"] = true
			var sira: Array = [d["yon"]]
			for a: float in [0.0, 35.0, -35.0, 70.0, -70.0, 100.0, -100.0]:
				sira.append(dir.rotated(Vector3.UP, deg_to_rad(a)))
			var g := global_position + Vector3(0, 1.0, 0)
			for y: Vector3 in sira:
				var engel := false
				for alt: float in [0.0, 0.55]:      # göğüs ve diz üstü (alçak çit)
					var a0 := g - Vector3(0, alt, 0)
					engel = engel or not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a0, a0 + y * 1.0, 1)).is_empty()
				if engel:
					continue
				if zeminli and is_nan(Unclip.floor_y(self, global_position + y * 0.6, 0.8, 0.8)):
					continue
				d["yon"] = y
				d["dur"] = false
				break
		if d["dur"]:
			return
		var yon: Vector3 = d["yon"]
		var q := global_position + yon * hiz * dt
		if zeminli:
			var fy := Unclip.floor_y(self, q, 0.6, 0.6)
			if is_nan(fy):
				return
			q.y = fy
		global_position = q
		global_rotation.y = lerp_angle(global_rotation.y, atan2(yon.x, yon.z), minf(1.0, dt * 6.0))
		d["yer"] = q
	var tw := create_tween()
	tw.tween_method(adim, 0.0, 25.0, 25.0)
	tw.tween_callback(func() -> void:
		if not d["bitti"]:
			visible = false)


## Oyuncunun kamerası bu kişiyi görüyor mu (kadraj, 40 m, arada duvar)
func _goruluyor() -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_visible_in_tree():
		return false
	var h := get_tree().get_first_node_in_group("hud") as Hud
	if (h != null and h.is_faded()) or cam.global_position.distance_to(global_position) > 40.0:
		return false
	var space := get_world_3d().direct_space_state
	for y: float in [0.3, 1.1, 1.65]:
		var p := global_position + Vector3(0, y, 0)
		if cam.is_position_in_frustum(p):
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, p, 1))
			if hit.is_empty() or p.distance_to(hit["position"]) < 0.5:
				return true
	return false


## Oyuncudan uzaklaşarak yürüyüp gider (bacaklar tween hızından kendiliğinden yürür). hide: görüşten çıkınca görünmez olur.
## Yolda bir duvar varsa daha kısa yürür.
func leave(away_from: Vector3, dist := 5.0, secs := 3.0, hide := false) -> void:
	if not is_inside_tree():
		return
	look_target = null
	talking = false
	var dir := global_position - away_from
	dir.y = 0.0
	if dir.length() < 0.1:
		dir = -global_transform.basis.z
	dir = dir.normalized()
	var space := get_world_3d().direct_space_state
	var eye := global_position + Vector3(0, 1.0, 0)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + dir * dist, 1))
	if not hit.is_empty():
		dist = maxf(0.0, eye.distance_to(hit["position"]) - 0.6)
	face_toward(global_position + dir)
	var tw := create_tween()
	var bas := global_position
	if is_nan(Unclip.floor_y(self, bas, 0.6, 0.6)):
		tw.tween_property(self, "global_position", bas + dir * dist, secs * maxf(dist, 0.5) / 5.0)      # çarpışmasız zemin
	else:
		# Ayağı zemini izler (eğim, basamak); önü 0,6 m'den derine iniyorsa (rıhtım kenarı, sur) orada durur
		var dur := [false]
		var adim := func(u: float) -> void:
			if dur[0]:
				return
			var q := bas + dir * dist * u
			q.y = global_position.y
			var fy := Unclip.floor_y(self, q, 0.6, 0.6)
			if is_nan(fy) or is_nan(Unclip.floor_y(self, q + dir * 0.35, 0.8, 0.8)):
				dur[0] = true
				return
			q.y = fy
			global_position = q
		tw.tween_method(adim, 0.0, 1.0, secs * maxf(dist, 0.5) / 5.0)
	if hide:
		tw.tween_callback(_gozden_cik.bind(dir, 5.0 / maxf(secs, 0.5)))
	await tw.finished
