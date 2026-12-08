class_name Person
extends Node3D
## Genel low-poly insan: Büro memurları, Başdenetçi ve Paradoks İzi'ndeki hologram Tolga.
## Kıyafet, saç, şapka (none/fez/fedora/bun), gözlük ve bıyık seçilebilir.
## Sağ bacak kalçadan döner (tekme), sağ kol omuzdan (el sallama, damga vurma).

signal kick_hit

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
var look_target: Node3D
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
var _kit := 0          # aynı görünüşlü askerler arasında miğfer/zırh çeşidi (tohumdan)
## Asker zırhı ("helm" giyenlerde kendiliğinden): "" (kendiliğinden seçilir), "gambeson", "mail", "plate", "none"
var armor := ""
const SKINS := [Color("e8b894"), Color("e0a882"), Color("d9a07a"), Color("c98e6a"), Color("ecc0a0"), Color("b8805c")]


## G25: görünüş sözlüğü (GDeri eşlemesi okur: scripts/npc/g_deri_esleme.gd)
var gderi_p: Dictionary = {}

func _init(p := {}) -> void:
	gderi_p = p
	var seed := hash(str(p))
	var n: int = _look_count.get(seed, 0)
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
	_t = randf() * 10.0
	add_to_group("persons")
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


## Sürekli iş hareketi (Rig.activity): sit, sit_ground, stir, hammer, write, paint, carry, whittle.
## Araçlı işlerde araç ele geçer, iş bitince bırakılır: write (sağ elde kalem, sol elde defter), whittle (sol elde
## yontulan sopa, sağ elde çakı; çekişlerde talaş düşer, sopanın ucu sivrilir).
func set_activity(a: String) -> void:
	if a != activity:
		_drop_tools()
	activity = a
	if rig:
		rig.activity = a
	if _elbow_r == null:
		return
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


var _tools: Array[Node3D] = []
var _uzan_w := 0.0                 # reach_to ağırlığı (GDeri el IK'sı)
var _uzan_hedef := Vector3.ZERO
var _uzan_sol := false
var _tip: Node3D
var _shave_t := 0.0


func _drop_tools() -> void:
	for t in _tools:
		if is_instance_valid(t):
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
	Audio.sfx_at("paper_tear", self, -26.0)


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
	tw.tween_property(arm, "rotation", r0, 0.05 if fast else 0.3).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(el, "rotation", e0, 0.05 if fast else 0.3)
	tw.parallel().tween_property(self, "_uzan_w", 0.0, 0.05 if fast else 0.3).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_uzan_w = 0.0
	rig.lock = maxi(0, rig.lock - 1)
	if turned:
		Stage.work_end(self)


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
			for i in 4:
				Props.ball(c, 0.06, Vector3(-0.08 + (i % 2) * 0.16, 0.12, -0.05 + (i / 2) * 0.1), [Color("d83a2a"), Color("e8a020"), Color("8ab840")][i % 3], Vector3.ONE, 5)
		"sack":
			Props.ball(c, 0.2, Vector3(0, 0.04, 0), Color("c8b48a"), Vector3(1.2, 0.9, 0.9), 6)
		"tray":
			# Bakır sini: kuşbaşı kuzu ve doğranmış soğan (matbahtan). İki elin arasında taşınır (_process her karede
			# ellerin ortasına koyar: eskiden göğsün önünde, ellerin altında havada duruyordu, Radu)
			c.set_meta("between_hands", true)
			Props.cyl(c, 0.24, 0.025, Vector3.ZERO, Color("b87333"), Vector3.ZERO, 14)
			Props.cyl(c, 0.245, 0.012, Vector3(0, 0.016, 0), Color("d08a48"), Vector3.ZERO, 14)
			for i in 9:
				var a := i * 2.4
				Props.box(c, Vector3(0.05, 0.04, 0.05), Vector3(cos(a) * 0.13 * (0.4 + (i % 3) * 0.3), 0.035, sin(a) * 0.12 * (0.4 + (i % 3) * 0.3)),
					Color("a83a32") if i % 3 != 2 else Color("f0e6d0"), Vector3(0, i * 23, 0))
		"earth":
			# Toprak sepeti (sur onarımı, hendek dolgusu): örgü sepet, üstü tümsek toprak
			Props.cyl(c, 0.22, 0.26, Vector3.ZERO, Color("9a7a48"), Vector3.ZERO, 8, 0.27)
			Props.ball(c, 0.24, Vector3(0, 0.13, 0), Color("5a4630"), Vector3(1, 0.45, 1), 6)
		"barrel":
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


func _make_rig() -> void:
	rig = Rig.new(self, {"body": _body, "head": _head, "arm_l": _arm_l, "arm_r": _arm_r, "leg_l": _leg_l,
		"leg_r": _leg_r, "eyes": _eyes, "brows": _brows, "arm_rest_z": 0.1,
		"knee_l": _knee_l, "knee_r": _knee_r, "elbow_l": _elbow_l, "elbow_r": _elbow_r})
	rig.activity = activity


func _process(delta: float) -> void:
	_t += delta
	if _carried and is_instance_valid(_carried) and _carried.has_meta("between_hands") and _elbow_l and _elbow_r:
		var hl := _elbow_l.global_transform * Vector3(0, -0.28, 0.04)
		var hr := _elbow_r.global_transform * Vector3(0, -0.28, 0.04)
		_carried.global_position = (hl + hr) * 0.5 + Vector3(0, -0.03, 0)
		_carried.global_basis = Basis(Vector3.UP, global_rotation.y).scaled(_carried.global_basis.get_scale())
	if GameState.autotest:
		Unclip.walk_audit(self)
	Unclip.rest_settle(self, _rest, delta)
	if not _busy and not has_meta("yigilma"):      # yığılan/yatan bez bebeğin gövdesini sallamaz (scripts/npc/yigilma.gd)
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
	_clear_way(delta)
	# "geri_yuru": sahne bilerek geri geri yürütüyor (26: komutanın baş ucundaki taşıyıcı). Yoksa gövde her karede gidiş
	# yönüne dönmeye çalışıyor, sahne geri çeviriyordu: taşıyıcı ileri geri adım atıyor, komutan elinden kayıyordu
	if delta > 0.0 and look_target == null and not _busy and activity in ["", "carry"] and not has_meta("geri_yuru"):
		var hv := Vector2(mv.x, mv.z)
		_walk_face = hv.length() / delta > (0.25 if _walk_face else 0.35) and hv.length() < 2.0
		if _walk_face:
			chatting = false
			rotation.y = lerp_angle(rotation.y, atan2(mv.x, mv.z), clampf(delta * 8.0, 0.0, 1.0))
	var mouth_open := LipSync.mouth(_t, delta) if talking else (absf(sin(_t * 11.0)) * 0.7 if chatting else 0.0)
	_mouth.scale.y = 0.22 * (1.0 + mouth_open * 2.8)
	_mouth.scale.x = rig.mouth_x if rig else 1.0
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
		to = Stage.gaze_dir(self, activity, talking, to, mv, delta)      # iş/yürüyüş sürerken gövde işine döner
		if to.length() > 0.1:
			# yürüyüşün ilk 0,3 sn'sinde gövde hızlı döner (oyuncuya dönük durandan gidiş yönüne "ay yürüyüşü" yapmasın)
			var turn := 10.0 if has_meta("gaze_walk_t") and Time.get_ticks_msec() - int(get_meta("gaze_walk_t")) < 300 else 4.0
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(delta * turn, 0.0, 1.0))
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
	GameState.look_audit_shift(self, lstep)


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
	var q: Node = get_parent()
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
		return
	_last_gpos = gp
	_last_lpos = lp
	var dt := _cw_dt
	_cw_dt = 0.0
	var spd := mv.length() / dt
	if spd < 0.5 or mv.length() > 1.5:
		return
	if get_parent() is Duelist:
		return      # düellocu kimseyi itmez: kendisi çevresindekilerden ayrı durur (Unclip.push); eskiden küpeşte basamağındaki tayfayı güverteye itiyordu
	var dir := mv.normalized()
	var reach := 1.3 if mounted else 0.7
	for n in get_tree().get_nodes_in_group("persons"):
		var o := n as Person
		# Havadaki (sevinçle sıçrayan, "airborne") yana çekilemez: ayağı yerde değil
		if o == null or o == self or not o.is_visible_in_tree() or o.has_meta("no_yield") or o.has_meta("airborne") or o.activity.begins_with("sit") \
				or o.activity in ["row", "lie", "sleep", "ride", "swim"] or absf(o.global_rotation.x) > 0.4 or is_ancestor_of(o) or o.is_ancestor_of(self):
			continue
		var rel := Vector3(o.global_position.x - gp.x, 0, o.global_position.z - gp.z)
		if absf(o.global_position.y - gp.y) > 1.2 or rel.length() > reach + 1.2:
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
		# Düellocunun gövdesi (Person) düellocuya bağlıdır: itilen gövde değil düellocunun kendisi olmalı (eskiden
		# gövde kayıp düellocu yerinde kalıyordu; taşıyıcılar dövüşten sonra nefeslenen dostun içinden geçiyordu).
		# Dövüşen düellocu itilmez.
		var mover: Node3D = o
		if o.get_parent() is Duelist:
			if (o.get_parent() as Duelist).target != null:
				continue
			mover = o.get_parent() as Node3D
		var space := get_world_3d().direct_space_state
		var from := mover.global_position + Vector3(0, 1.0, 0)
		var knee := mover.global_position + Vector3(0, 0.4, 0)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + side * 0.45, 1)).is_empty() \
				or not space.intersect_ray(PhysicsRayQueryParameters3D.create(knee, knee + side * 0.45, 1)).is_empty():
			continue          # o yanda duvar ya da alçak küpeşte/korkuluk var: itilmez (yürüyen yine de yavaşça geçer)
		if Unclip.blocks_step(o, mover.global_position, mover.global_position + step, 0.5, [self]):
			continue          # o yanda başkası duruyor: onun içine itilmez
		if Unclip.in_solid(o, mover.global_position + step, 0.17) and not Unclip.in_solid(o, mover.global_position, 0.17):
			continue          # adım ışının ötesinde bir katının (sur, siper) içine girerdi
		mover.global_position += step
		# İtilmek yürümek değildir: kayma, itilenin kendi yer değişiminden (gövde yönü, bakış, yürüme eşiği) sayılmasın
		if mover == o:
			o.discount_move(step)
		# Yana çekildiği yerin GÖRÜNEN zemini (moloz, basamak): gömülmesin, havada kalmasın (görünmez çarpışma kutusunun
		# üstüne ya da altına değil)
		var fy := Unclip.floor_y(o, mover.global_position, 1.0, 1.0)
		if not is_nan(fy) and absf(fy - mover.global_position.y) < 0.9:
			mover.global_position.y = fy


## Ortam sohbeti: yan yana boşta duran iki kişi ara ara birbirine dönüp el kol hareketiyle konuşur, dinleyen başını
## sallar ya da güler. Sahne betiği (look_target, talking, iş hareketi) devredeyken ve yürürken olmaz.
var chatting := false
var _chat_with: Person
var _chat_t := -1.0


func _ambient_chat(delta: float) -> void:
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
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(delta * 3.0, 0.0, 1.0))
	if _chat_t > 0.0:
		return
	if chatting:
		# Konuşma biter: dinleyen bazen güler ya da başını sallar
		chatting = false
		if _chat_with and is_instance_valid(_chat_with) and randf() < 0.45:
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
				or p.has_meta("garrison") or p.has_meta("no_chat"):
			continue   # nöbetteki asker ve törendeki erkân sohbete dalmaz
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
			if t > 0.05 and t < 0.95 and (eye + seg * t).distance_to(pt) < 0.5:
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


## Damga vurma / masaya vurma: sağ kol kalkar ve iner.
func stamp() -> void:
	rig.lock += 1
	var tw := create_tween()
	tw.tween_property(_arm_r, "rotation:x", -2.2, 0.2).set_ease(Tween.EASE_OUT)
	tw.tween_property(_arm_r, "rotation:x", -0.9, 0.08)
	tw.tween_callback(func(): Audio.sfx("stamp", -6.0))      # mühür kâğıda iner: sesi de olsun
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
static func make_hologram(node: Node, color := Color(0.35, 0.95, 1.0, 0.45)) -> void:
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
func _crowd_talk() -> void:
	for i in 2:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if not is_inside_tree() or not visible or face_id != "" or has_meta("spk") or has_meta("no_talk") or get_meta("hologram", false):
		return
	var here := global_position
	for n in get_tree().current_scene.find_children("Interact_*", "StaticBody3D", true, false):
		var b := n as Node3D
		if Vector2(b.global_position.x - here.x, b.global_position.z - here.z).length() < 2.2:
			return
	Props.interactable(self, "npc:crowd", Vector3(0.9, 1.9, 0.9), Vector3(0, 0.95, 0))


## Kuşanılanı bırakır (düğüm adıyla: "Bow"): elden kaldırılır.
func unequip(node_name: String) -> void:
	for el: Node3D in [_elbow_l, _elbow_r]:
		if el:
			var n := el.get_node_or_null(node_name)
			if n:
				n.queue_free()


## Silah kuşan (sur garnizonu): "spear" (dik mızrak), "bow" (sol elde yay), "shield" (sol kolda yuvarlak kalkan),
## "spear_shield"; "rod" (hocanın değneği). _ready'den sonra da çağrılabilir (CharKit.bake parçaları birleştirdikten sonra eklenir).
func equip(kind: String, shield_color := Color("7a2a24")) -> void:
	if _elbow_r == null:
		ready.connect(func(): equip(kind, shield_color), CONNECT_ONE_SHOT)
		return
	set_meta("armed", true)     # elinde eşya var: Rig boşta kıpırdanmada eşyayı gövdeye sokan kol hareketlerini yapmaz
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
			var fl := Props.ball(lp, 0.03, Vector3(0, 0.06, 0.15), Color("ffd070"), Vector3(1, 2.0, 1), 6, 3.0)
			fl.material_override = Props.mat(Color("ffd070"), 4.0, false, "", false)
			fl.name = "Flame"
			var ll := OmniLight3D.new()
			ll.name = "Light"
			ll.position = Vector3(0, 0.12, 0.15)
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
			sm.scale_amount_min = 0.5
			sm.scale_amount_max = 1.4
			# 0.99.141 (Fable: köşeli duman topları): altı kenarlı küre yerine yumuşak yuvarlak billboard (Vfx.smoke_wisp gibi);
			# yükseldikçe büyür ve söner
			var smm := QuadMesh.new()
			smm.size = Vector2(0.13, 0.13)
			smm.material = Vfx._soft_mat(Color(0.86, 0.86, 0.88, 0.45))
			sm.mesh = smm
			var sc := Curve.new()
			sc.add_point(Vector2(0.0, 0.4))
			sc.add_point(Vector2(1.0, 2.2))
			sm.scale_amount_curve = sc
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
			Props.strip_outlines(rd)      # 0.99.140: kara kontur yakında değneği altın kenarlı kalın tahta gibi gösteriyordu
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


## El değiştiren eşya: from (dünya) noktasından bu kişinin eline uçar, sonra tutar.
func receive_item(model: Node3D, from: Vector3, read := false, spin := true) -> void:
	if not is_inside_tree():
		return
	get_tree().current_scene.add_child(model)
	model.global_position = from
	var to := global_position + Vector3(0, 1.25 * scale.y, 0) + global_transform.basis.z * 0.35
	var tw := create_tween()
	tw.tween_property(model, "global_position", to, 0.05 if GameState.autotest else 0.45).set_trans(Tween.TRANS_SINE)
	await tw.finished
	hold_item(model, read, spin)


func face_toward(p: Vector3) -> void:
	var to := p - global_position
	if Vector2(to.x, to.z).length() > 0.01:
		global_rotation = Vector3(0, atan2(to.x, to.z), 0)


## Oyuncudan uzaklaşarak yürüyüp gider (bacaklar tween hızından kendiliğinden yürür). hide: sonunda görünmez olur.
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
	tw.tween_property(self, "global_position", global_position + dir * dist, secs * maxf(dist, 0.5) / 5.0)
	if hide:
		tw.tween_callback(func(): visible = false)
	await tw.finished
