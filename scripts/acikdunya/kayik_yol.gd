extends Node3D
## KAYIK YOLU (açık dünya yapı taşı). Bir örnek = bir kayık. İki kullanım: (1) oyuncu küçük kayığı kendisi sürer; (2) kayıkçı onu
## iki iskele arasında götürür (yolda etrafa bakılır, ayağa kalkılır). Zincir, sığlık, akıntı, devriye, suya düşüp geri çıkma var.
## class_name YOK: const Kayik := preload("res://scripts/acikdunya/kayik_yol.gd")
##
##   var su := Kayik.ortam_eski(World1453.region("galata"))      # ya da ortam_v2(xf), ya da elle Kayik.Ortam.new()
##   Kayik.iskele_kur(self, su, "Galata", kiyi, suya_yon)          # tahta iskele + iki bağlama yeri (hazır iskele: iskele_ekle)
##   var k := Kayik.new(); k.ortam = su; k.oyuncu = player; k.hud = hud; add_child(k); k.iskeleye_koy("Galata")
##   k.kayikci = true (add_child'dan önce): kayıkçılı; k.ucret = Callable(hedef) -> bool (para ya da iyilik; false: götürmez)
## Tuşlar (GameState eylemleri): A/D (kolda sol çubuk ya da LT/RT) o yanın küreği. Sırayla ve ritimle = hız; basılı tutmak = kürek
## suda durur, burun O YANA döner; ikisi birden = fren. W ağır ağır düz, S geri, Boşluk iki kürek birden. E: yanaş, bağla, çık.
## İşlevler: bin_() · in_() · iskeleye_koy(ad) · koy(yer, yaw) · gotur(ad) · cagir(ad) · oto_git(ad) · suya_dus(yan) · durum_al/ver
## Kayıkçı katıların (gemi, iskele, kaya) çevresinden dolaşır, önü kapanırsa bekler, devriye seslenince durur. Bedel yol açıksa alınır.
## Sinyaller: aşağıda. Kimse binmemişken ve oyuncu uzaktayken hiçbir iş yapmaz.

const OGRENME := 8.0          # ilk binişte tuş satırı bu kadar durur
const DON := preload("res://scripts/level/donanma.gd")
const Gemi := preload("res://scripts/level/gemi.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")

signal bindi
signal indi(nerede: String, konum: Vector3)            # iskele adı, "kiyi" ya da "su" (yüzerek çıktı)
signal baglandi(iskele: String)
signal cozuldu(iskele: String)
signal yola_cikti(nereden: String, nereye: String)     # yalnız kayıkçı
signal vardi(iskele: String)
signal suya_dustu
signal kayiga_cikti
signal karaya_oturdu
signal zincire_dayandi
signal ritim(seri: int)                                # 0..6
signal devriye(durum: String, gemi: Node3D)            # gordu, seslendi, gec, don, yakaladi, kacti

const KIMLIK := "kayik_yol"
const OLCEK := 1.1
const BAS_Z := -2.55          # pruva ve kıç ucu (kayık yereli)
const KIC_Z := 2.35
const YARI_EN := 0.84
const TABAN_Y := 0.1          # dip tahtaları
const SUR_KOLTUK := Vector3(0.0, 0.1, 1.34)
const YOLCU_KOLTUK := Vector3(0.0, 0.1, 1.55)
const KAYIKCI_YERI := Vector3(0.0, 0.115, 0.185)      # oturağın üstü tabanından 0,32 m yukarıda, kalçanın altında (ölçüldü)
const ISKARMOZ := Vector3(0.8, 0.74, 0.735)      # bir dikmesi gövdenin kendi ıskarmozuyla üst üste gelir
const IP_BAS := Vector3(0.0, 0.92, -2.3)
const IP_KIC := Vector3(0.0, 0.86, 2.2)

const CEKIS := 1.15           # bir kürek çekişi (sn)
const HAZIR := 0.9            # pala bu evrede havada bekler
const TUT := 0.26             # bundan uzun basış: kürek suda tutulur
const VURUS := 1.2            # tam çekişin verdiği hız (m/sn, tek kürek)

## Ekran yazıları: [istenen anahtar, var olan en yakın anahtar…]; hiçbiri yoksa simge (log/acikdunya/yazi_kayik.csv)
const YAZI := {
	"bin": ["UI_KAYIK_BIN", "UI_PROMPT44_BOAT"], "gec": ["UI_KAYIK_GEC", "UI_YOL_BOATMAN", "UI_PROMPT44_BOAT"], "geri_cik": ["UI_PROMPT44_BOAT"],
	"bagla": ["UI_KAYIK_BAGLA", "UI_PROMPT35O_LASH"], "yanas": ["UI_KAYIK_YANAS"], "cik": ["UI_KAYIK_CIK"], "kara": ["UI_KAYIK_KARA"],
	"kalk": ["UI_KAYIK_KALK"], "kurek": ["UI_KAYIK_KUREK"], "zincir": ["UI_KAYIK_ZINCIR", "UI_LOADTIP_3"], "sig": ["UI_KAYIK_SIG"],
	"dur": ["UI_KAYIK_DUR", "D2_S_BLOCK"], "gordu": ["UI_KAYIK_GORDU"], "yolyok": ["UI_KAYIK_YOLYOK"],
}
const SIMGE := {"yanas": "[E] · %s", "cik": "[E] · %s", "kara": "[E] ▲", "kalk": "[Space] ▲ ▼", "kurek": "A-D ◀▶ · W ▲ · S ▼", "sig": "S ▼", "gordu": "⚠", "yolyok": "× %s"}


## Suyun kuralları: bütün kayıklar aynı nesneyi paylaşır. Konumların hepsi sahne (global) koordinatında.
class Ortam:
	extends RefCounted
	var su_y := 0.0
	var derinlik := Callable()       # (x, z) -> metre; kara ≤ 0. Verilmezse her yer derin (yalnız katılar durdurur)
	var akinti := Callable()         # (Vector3) -> Vector3 m/sn
	var zincir: Array = []           # [[a, b], …] kütük hattı; kayık üstünden geçemez
	var zincir_acik := false
	var iskeleler := {}              # ad → [{"yer", "yaw", "baba", "cikis", "dolu"}, …]
	var devriyeler: Array = []       # devriye_kur / devriye_ekle doldurur
	var yasak := Callable()          # (Vector3) -> bool: burada kayık şüphe çeker. Verilmezse devriye yalnız dalga yapar
	var karar := Callable()          # (gemi) -> "gec" | "don" | "yakala": devriye yanaşınca. Verilmezse tezkire → geç, yoksa dön
	var gece := false                # gece uzaktan zor görülür
	var maske := 1

	func der(x: float, z: float) -> float:
		return float(derinlik.call(x, z)) if derinlik.is_valid() else 3.0

	func akis(p: Vector3) -> Vector3:
		return akinti.call(p) if akinti.is_valid() else Vector3.ZERO


var ortam: Ortam
var oyuncu: Player
var hud: Hud
var kayikci := false                       # add_child'dan önce
var gorunus := {}                          # kayıkçının Person sözlüğü; "tip" (gderi_tip) ve "model" (gderi_model) de alınır
var renk := Color("6a4a2c")
var bant := Color("7a5a38")
var ucret := Callable()                    # (hedef: String) -> bool; kayıkçı yola çıkmadan sorar
var hiz_kayikci := 4.0                     # Shift basılıyken 1,35 katı
var dusurur := true                        # ayakta denge kaybı ve sert çarpma suya düşürür
var girdi_disari := {}                     # boş değilse tuşların yerine: {"sol","sag","ileri","geri","iki","e","x","y"}

var tekne: Node3D
var adam: Person                           # kayıkçı
var durum := "bos"                         # bos, biniyor, suruyor, yolcu, iniyor, suda, cikiyor
var iskelede := ""                         # bağlı ya da yanaşık durduğu iskele
var bagli := false
var karada := false                        # burnu kuma çekili
var hiz := 0.0
var seri := 0
var ayakta := false
var denge := 0.0

var _kutu: StaticBody3D
var _govde: AnimatableBody3D
var _kavrama: Array[OarGrip] = []
var _kurekler: Array[Node3D] = []
var _yatik: MeshInstance3D                 # içeri alınmış kürekler (kimse sürmezken)
var _ip: MeshInstance3D
var _sargi: MeshInstance3D
var _yer := {}                             # tutulan bağlama yeri
var _yer_konum := Vector3.ZERO
var _yaw := 0.0
var _w := 0.0
var _t := 0.0
var _itki := Vector3.ZERO                  # çarpma, dalga
var _akis := Vector3.ZERO
var _yalpa := 0.0
var _yalpa_v := 0.0
var _dalga := 0.0
var _f: Array[float] = [-1.0, -1.0]
var _istek: Array[float] = [0.0, 0.0]
var _guc: Array[float] = [0.0, 0.0]
var _bas: Array[float] = [0.0, 0.0]
var _bekle: Array[float] = [0.0, 0.0]
var _fren: Array[bool] = [false, false]
var _onceki := {}
var _son_yan := -1
var _son_vurus := -9.0
var _sig := [false, false, false, false]   # pruva, kıç, sol, sağ
var _oturdu := false
var _temas_t := 0.0
var _zincir_t := -9.0
var _suzme := {}
var _koltuk := Vector3.ZERO
var _seyrek := 0.0
var _bag_p := 0.0
var _istem_ad := ""
var _istem_ek := ""
var _istem_son := ""
var _ogren := 0.0
var _kara_nokta := Vector3.INF
var _yakin_yer := []
var _yol: Array = []                       # kayıkçının yolu
var _hedef := ""
var _nereden := ""
var _evre := 0.0
var _denge_v := 0.0
var _gosterge: BalanceMeter
var _ip_t := 0.0
var _bekci_t := 0.0
var _oto := ""
var _oto_yol: Array = []
var _q: PhysicsShapeQueryParameters3D
var _q_yuz: PhysicsShapeQueryParameters3D
var _gec: Node
var _tw: Tween
var _yuz_p := Vector3.ZERO
var _yuz_yon := Vector3.FORWARD
var _dip := 3.0
var _el_gizli := false
var _tut_w := 0.0                           # 0: el sapa uzanıyor, 1: sapı kavradı
var _sakli := false                         # eldeki eşya cepte (Player.stow_hands sayacı bir kez artar)
var _odendi := false                       # bedel alındı, oyuncu daha karşıya geçmedi: yeniden alınmaz
var _bekleyen := ""                        # seçilen ama yolu kapalı hedef: oyuncu oturdukça ara ara denenir
var _soruyor := false
var _donuyor := false                      # devriye geri çevirdi: biniş iskelesine dönülüyor
var _dene_t := 0.0
var _bak_t := 0.0
var _kapali := false                       # önü kapandı, dolaşacak yer yok: kayıkçı bekler
var _kapali_s := 2.5
var _durduruldu := false                   # devriye seslendi: kayıkçı kürekleri bıraktı
var _takil_t := 0.0
var _takil_u := INF
var _neden := ""                           # son yol aramasının sonucu: "", "zincir", "dolu", "yol"
var _q_yol: PhysicsShapeQueryParameters3D
static var _bilir := {}                    # oyuncunun bir kez kullandığı tuş satırı bir daha çıkmaz


## Kürekleri ve elleri OarGrip'ten (öncelik 100) hemen sonra okur
class GecKare:
	extends Node
	var is_ := Callable()

	func _init() -> void:
		process_priority = 101

	func _process(_d: float) -> void:
		if is_.is_valid():
			is_.call()


# ================================================================ kurulum

func _ready() -> void:
	if ortam == null:
		ortam = Ortam.new()
	add_to_group("kayik_yol")
	if hud == null:
		hud = get_tree().get_first_node_in_group("hud") as Hud
	_kur()
	if oyuncu == null:
		oyuncu = get_tree().get_first_node_in_group("player") as Player
	if oyuncu:
		oyuncu.interacted.connect(_etkilesim)
		oyuncu.focus_changed.connect(func(_id: String) -> void: _odak.call_deferred())
	var tm := Timer.new()
	tm.wait_time = 0.5
	tm.autostart = true
	tm.timeout.connect(_bekci)
	add_child(tm)
	_yer_konum = global_position
	_yer_konum.y = ortam.su_y
	_yaw = global_rotation.y
	_yerles()
	_uyu(false)


func _kur() -> void:
	tekne = DON.kayik(self, Vector3.ZERO, 0.0, 1.0, renk, bant, {"kurek": false, "oturak_y": 0.374, "tohum": 3 if kayikci else 6})
	tekne.name = "KayikTekne"
	tekne.top_level = true
	# Gövde OLCEK kadar büyük; kök ölçeksiz kalır (kürekler, kişi ve çarpışma gerçek ölçüde)
	var ic := Node3D.new()
	ic.name = "Govde"
	for c in tekne.get_children():
		tekne.remove_child(c)
		ic.add_child(c)
	ic.scale = Vector3.ONE * OLCEK
	tekne.add_child(ic)
	for sx: float in [-1.0, 1.0]:
		_kurekler.append(OarGrip.make_oar(tekne, ISKARMOZ * Vector3(sx, 1, 1), sx, 0.68, 1.85, 0.028, Vector2(0.45, 0.16), 0.12))
	_yatik = Gemi.kurekler(tekne, [[Vector3(-0.3, 0.56, 1.95), Vector3(-0.36, 0.66, -0.75)], [Vector3(0.36, 0.56, 1.8), Vector3(0.28, 0.66, -0.9)]], 0.028, Color("9a7a50"))
	_kutu = Props.interactable(tekne, KIMLIK, Vector3(1.9, 1.3, 4.7), Vector3(0, 0.5, 0))
	# İçine atlanınca ya da yanından yürününce katı: taban ve dört borda (binince kapanır)
	_govde = AnimatableBody3D.new()
	_govde.name = "KayikKati"
	_govde.sync_to_physics = false
	_govde.set_meta("no_climb", true)
	tekne.add_child(_govde)
	for s: Array in [[Vector3(1.2, 0.1, 3.9), Vector3(0, 0.05, 0)], [Vector3(0.1, 0.6, 3.8), Vector3(-0.78, 0.4, 0)], [Vector3(0.1, 0.6, 3.8), Vector3(0.78, 0.4, 0)],
			[Vector3(1.1, 0.6, 0.1), Vector3(0, 0.5, -1.9)], [Vector3(1.1, 0.6, 0.1), Vector3(0, 0.5, 2.0)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = s[0]
		cs.shape = bs
		cs.position = s[1]
		_govde.add_child(cs)
	if kayikci:
		_adam_kur()
	Vfx.wake(tekne, ortam.su_y, {"stern": Vector3(0, 0, 2.1), "bow": Vector3(0, 0, -2.2), "width": 1.1, "far": 60.0})
	var kp := CapsuleShape3D.new()
	kp.radius = YARI_EN
	kp.height = 4.7
	_q = PhysicsShapeQueryParameters3D.new()
	_q.shape = kp
	_q.collision_mask = ortam.maske
	var kb := CapsuleShape3D.new()
	kb.radius = 0.28
	kb.height = 1.6
	_q_yuz = PhysicsShapeQueryParameters3D.new()
	_q_yuz.shape = kb
	_q_yuz.collision_mask = ortam.maske
	_q_yol = PhysicsShapeQueryParameters3D.new()
	_q_yol.shape = BoxShape3D.new()
	_q_yol.collision_mask = ortam.maske
	_kurek_goster(kayikci)


func _adam_kur() -> void:
	var g := {"coat": Color("3a5a6a"), "pants": Color("3a3a3a"), "hat": "none", "mustache": true, "skin": Color("c89070")}
	g.merge(gorunus, true)
	adam = Person.new(g)
	if gorunus.has("model"):
		adam.set_meta("gderi_model", gorunus["model"])
	else:
		adam.set_meta("gderi_tip", gorunus.get("tip", "venedik_denizci"))
	adam.set_meta("no_talk", true)
	adam.position = KAYIKCI_YERI           # kıça bakar: yolcuyla yüz yüze, sırtı gidilen yöne
	tekne.add_child(adam)
	adam.set_activity("row")
	if adam.rig:
		adam.rig.row_phase = Rig.ROW_REST
	OarGrip.attach(adam, [[_kurekler[0], "auto"], [_kurekler[1], "auto"]], ortam.su_y)


func _kurek_goster(suruluyor: bool) -> void:
	_yatik.visible = not suruluyor
	for k in _kurekler:
		k.visible = suruluyor


## Eski dünya (World1453). xf: sahneden dünyaya (World1453.region(ad)); dünya kökte duruyorsa birim dönüşüm.
static func ortam_eski(xf := Transform3D.IDENTITY) -> Ortam:
	var o := Ortam.new()
	var ters := xf.affine_inverse()
	o.su_y = (ters * Vector3(0, World1453.SEA_Y, 0)).y
	# Haliç'in şehir kıyısı surun 25-60 m önüne kadar toprak ve taş rıhtımdır; surface_h orayı 2,4 m derin su sayar. Görünen
	# kıyı HornWorld.kiyi_surf'te (pahalı: 1 m'lik gözlerde bir kez sorulur)
	var kiyi := {}
	o.derinlik = func(x: float, z: float) -> float:
		var w := xf * Vector3(x, 0, z)
		var y := World1453.surface_h(w.x, w.z)
		if w.x < World1453.HORN_S_X and w.x > World1453.HORN_S_X - 75.0 and w.z < -3.0 and w.z > World1453.SHORE_END_Z:
			var g := Vector2i(roundi(w.x), roundi(w.z))
			if not kiyi.has(g):
				kiyi[g] = HornWorld.kiyi_surf(g.x, g.y)
			y = maxf(y, kiyi[g])
		return World1453.SEA_Y - y
	o.akinti = func(p: Vector3) -> Vector3:
		return ters.basis * akinti_eski(xf * p)
	o.zincir = [[ters * (World1453.LANDMARKS["chain_s"] as Vector3), ters * (World1453.LANDMARKS["chain_n"] as Vector3)]]
	return o


## Haliç ağır ağır ağza akar (dereler), Boğaz Karadeniz'den Marmara'ya (eski haritada +x) belirgin akar
static func akinti_eski(w: Vector3) -> Vector3:
	if w.z < World1453.TIP.z + 60.0:
		return Vector3(0.9 * smoothstep(World1453.TIP.z + 60.0, World1453.TIP.z - 140.0, w.z), 0, 0)
	if w.x < World1453.HORN_S_X + 10.0:
		var orta := clampf(1.0 - absf(w.x - (World1453.HORN_S_X + World1453.horn_n_x(w.z)) * 0.5) / 110.0, 0.0, 1.0)
		return Vector3(0, 0, -0.1 - 0.16 * orta)
	return Vector3(0.12, 0, 0)


## Yeni dünya (IstDunya). xf: sahneden v2'ye (IstBaglama.xf). Deniz v2'de y = 0.
static func ortam_v2(xf := Transform3D.IDENTITY) -> Ortam:
	var o := Ortam.new()
	var ters := xf.affine_inverse()
	o.su_y = (ters * Vector3.ZERO).y
	o.derinlik = func(x: float, z: float) -> float:
		var w := xf * Vector3(x, 0, z)
		return -IstGeo.h(w.x, w.z)
	o.akinti = func(p: Vector3) -> Vector3:
		var w := xf * p
		if w.x > 230.0:                 # Boğaz: kuzeyden güneye (+z)
			return ters.basis * Vector3(0, 0, 0.9 * smoothstep(230.0, 420.0, w.x))
		return ters.basis * Vector3(0.14, 0, 0.1)
	var c := IstGeo.yol("zincir")
	for i in c.size() - 1:
		o.zincir.append([ters * Vector3(c[i].x, 0, c[i].y), ters * Vector3(c[i + 1].x, 0, c[i + 1].y)])
	return o


# ================================================================ iskeleler

## Var olan bir iskeleye bağlama yeri: yer (kayığın ortası, su yüzünde), yaw (burnu bu yöne), baba (ipin sarıldığı nokta),
## cikis (oyuncunun basacağı yer). Aynı adla yeniden çağrılırsa ikinci yer eklenir.
static func iskele_ekle(o: Ortam, ad: String, yer: Vector3, yaw: float, baba: Vector3, cikis: Vector3, baba_r := 0.12) -> void:
	if not o.iskeleler.has(ad):
		o.iskeleler[ad] = []
	yer.y = o.su_y
	(o.iskeleler[ad] as Array).append({"yer": yer, "yaw": yaw, "baba": baba, "cikis": cikis, "r": baba_r, "dolu": 0})


## Tahta iskele: kiyi (kıyıdaki ucu, üst yüzü), yon (suya doğru), boy ve en (m). Çarpışması ve iki yanında birer bağlama yeri var;
## ip uçtaki kazığa sarılır. İskelenin üstü sudan 0,55–1,0 m yüksek olmalı.
static func iskele_kur(parent: Node3D, o: Ortam, ad: String, kiyi: Vector3, yon: Vector3, boy := 9.0, en := 2.2) -> Node3D:
	yon.y = 0.0
	yon = yon.normalized()
	var kok := Node3D.new()
	kok.name = "IskeleKayik_" + ad.validate_node_name()
	parent.add_child(kok)
	kok.global_transform = Transform3D(Basis(Vector3.UP, atan2(yon.x, yon.z)), kiyi + yon * boy * 0.5)      # yerel +z suya
	var kz: Array = []
	var n := maxi(3, roundi(boy / 2.6) + 1)
	for i in n:
		kz.append(lerpf(-boy * 0.5 + 0.35, boy * 0.5 - 0.3, float(i) / (n - 1)))
	DON.iskele(kok, Vector3.ZERO, en, boy, kz, absi(ad.hash()) % 40)
	Mutfak.kati(kok, Vector3(en, 0.3, boy), Vector3(0, -0.15, 0)).set_meta("ground", true)
	var yaw := kok.global_rotation.y + PI      # burnu açığa
	for sx: float in [1.0, -1.0]:
		var kazik := Vector3(sx * (en * 0.5 + 0.02), 0.16, float(kz[n - 1]))
		var yer := kok.to_global(Vector3(sx * (en * 0.5 + 0.2 + YARI_EN), 0, float(kz[n - 1]) - 2.0))
		iskele_ekle(o, ad, yer, yaw, kok.to_global(kazik), kok.to_global(Vector3(sx * (en * 0.5 - 0.55), 0.02, float(kz[n - 1]) - 3.0)), 0.125)
	return kok


## Su noktasından kara yönüne yürüyüp kıyı çizgisini bulur (iskele_kur'a verilecek yer). Bulamazsa INF.
static func kiyi_bul(o: Ortam, su: Vector3, kara_yonu: Vector3, uzak := 60.0) -> Vector3:
	var d := (kara_yonu * Vector3(1, 0, 1)).normalized()
	var t := 0.0
	while t < uzak:
		var p := su + d * t
		if o.der(p.x, p.z) < 0.15:
			return Vector3(p.x, o.su_y, p.z)
		t += 0.5
	return Vector3.INF


## Boş yerlerden p'ye en yakını; hepsi doluysa boş sözlük
func _bos_yer(ad: String, p: Vector3) -> Dictionary:
	var iyi := {}
	var en_az := INF
	for y: Dictionary in ortam.iskeleler.get(ad, []):
		var k: int = y["dolu"]
		if k != 0 and k != get_instance_id() and is_instance_id_valid(k):
			continue
		var d := (y["yer"] as Vector3).distance_squared_to(p)
		if d < en_az:
			en_az = d
			iyi = y
	return iyi


func _yer_tut(y: Dictionary) -> void:
	if not _yer.is_empty() and _yer["dolu"] == get_instance_id():
		_yer["dolu"] = 0
	_yer = y
	if not y.is_empty():
		y["dolu"] = get_instance_id()


# ================================================================ dışarıdan çağrılanlar

## Kayığı bir iskeleye bağlı koyar
func iskeleye_koy(ad: String) -> bool:
	var y := _bos_yer(ad, _yer_konum)
	if y.is_empty():
		return false
	_birakilan()
	_yer_tut(y)
	_yer_konum = y["yer"]
	_yaw = y["yaw"]
	iskelede = ad
	karada = false
	_yerles()
	_ip_bagla()
	return true


## Kayığı su üstünde (ya da kıyıda) serbest bir yere koyar
func koy(yer: Vector3, yaw := 0.0, kumda := false) -> void:
	_birakilan()
	_yer_tut({})
	_ip_coz()
	iskelede = ""
	karada = kumda
	_yer_konum = Vector3(yer.x, ortam.su_y, yer.z)
	_yaw = yaw
	_yerles()


## Kayık elle bir yere konunca yarım kalan her iş (süzülme, yol, bağlama) düşer
func _birakilan() -> void:
	_suzme = {}
	_yol = []
	_hedef = ""
	_bekleyen = ""
	_donuyor = false
	_kapali = false
	_oto = ""
	_oto_yol = []
	hiz = 0.0
	_itki = Vector3.ZERO
	_bag_birak()


## Kaydedilecek küçük sözlük ve geri yükleme (oyuncu içindeyken de olur: yerinde oturur; kayıkçı yoldaysa yoluna devam eder).
## Suya düşmüşken alınan kayıt oyuncuyu kayıkta açar: denizin ortasında uyanmasın.
func durum_al() -> Dictionary:
	return {"x": _yer_konum.x, "z": _yer_konum.z, "yaw": _yaw, "iskele": iskelede if bagli else "", "karada": karada, "icinde": not durum in ["bos", "iniyor"],
		"hedef": _hedef if _hedef != "" else _bekleyen, "nereden": _nereden, "odendi": _odendi}


func durum_ver(d: Dictionary) -> void:
	var ic := bool(d.get("icinde", false)) and is_instance_valid(oyuncu)
	if durum != "bos" and not ic:
		_bosalt()
	if str(d.get("iskele", "")) == "" or not iskeleye_koy(str(d["iskele"])):
		koy(Vector3(float(d.get("x", 0.0)), 0, float(d.get("z", 0.0))), float(d.get("yaw", 0.0)), bool(d.get("karada", false)))
	_nereden = str(d.get("nereden", ""))
	_odendi = bool(d.get("odendi", false))
	if ic:
		_otur()
	var h := str(d.get("hedef", ""))
	if kayikci and h != "" and h != iskelede and not _yola(h, false) and ic:
		_bekleyen = h          # iskeleler ya da katılar daha kurulmamış olabilir: yolcu oturdukça yeniden denenir


func icinde() -> bool:
	return durum in ["suruyor", "yolcu"]


## Oyuncu kayığa biner (E ile kendiliğinden; ara sahne de çağırabilir). await edilebilir.
func bin_() -> void:
	if oyuncu == null or durum != "bos" or _baska_kayik() != null:
		return
	durum = "biniyor"
	_uyan()
	_istem("")
	_govde_ac(false)
	oyuncu.frozen = true
	oyuncu.velocity = Vector3.ZERO
	oyuncu.pinned = true
	_sakla(not kayikci)
	var k := YOLCU_KOLTUK if kayikci else SUR_KOLTUK
	oyuncu.sit_view(true)
	await _sek(func() -> Vector3: return tekne.to_global(k), 0.75, 0.28)
	if durum != "biniyor":
		return
	Audio.sfx("wood_creak", -12.0, 1.1)
	Audio.sfx("splash", -20.0, 0.8)
	_yalpa_v += 0.35
	_otur()
	bindi.emit()
	if kayikci:
		_hedef_sor()


func _otur() -> void:
	_uyan()
	_govde_ac(false)
	_kurek_goster(true)
	_sakla(not kayikci)
	oyuncu.pinned = true
	oyuncu.fall_guard = false
	oyuncu.floating = false
	_koltuk = YOLCU_KOLTUK if kayikci else SUR_KOLTUK
	if not oyuncu.seated:
		oyuncu.sit_view(true)
	ayakta = false
	denge = 0.0
	durum = "yolcu" if kayikci else "suruyor"
	if adam:
		adam.look_target = oyuncu
	if not kayikci:
		for i in 2:
			_f[i] = -1.0
			_istek[i] = 0.0
			_bas[i] = 0.0
		if _kavrama.is_empty():
			for k in _kurekler:      # oyuncu pruvaya bakar: sapı iterek çeker
				_kavrama.append(OarGrip.phantom(tekne, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.08, 1.2)), [[k, "auto"]], ortam.su_y, true))
			_gec = GecKare.new()
			(_gec as GecKare).is_ = _eller
			add_child(_gec)
		_kavrama_ac(true)
		if karada:
			# Kumdan geri itilir
			karada = false
			_itki = _ileri() * -2.2
			Audio.sfx("ship_haul", -12.0, 1.3)
		if _ogren <= 0.0 and not _bilir.has("kurek"):
			_ogren = OGRENME
	_yerles()
	oyuncu.face(tekne.to_global(Vector3(0, 1.1, -8.0)))
	oyuncu.frozen = false


## Kayıktan iner. nereye: verilmezse iskele çıkışı ya da en yakın basılır kıyı. Basacak yer yoksa inmez, false döner.
func in_(nereye := Vector3.INF) -> bool:
	if not icinde():
		return false
	var ad := iskelede if iskelede != "" else "kiyi"
	if nereye == Vector3.INF:
		nereye = _yer["cikis"] if iskelede != "" and not _yer.is_empty() else _kara_ara()
	if nereye == Vector3.INF:
		return false
	durum = "iniyor"
	_istem("")
	_kavrama_ac(false)
	_bag_birak()
	_bekleyen = ""
	ayakta = false
	denge = 0.0
	_denge_goster(false)
	oyuncu.frozen = true
	oyuncu.release_both()
	oyuncu.sit_view(false)
	hiz = 0.0
	if ad == "kiyi":
		karada = _sig[0]
	Audio.sfx("wood_creak", -14.0, 1.2)
	_yalpa_v -= 0.3
	var yukari := nereye.y - tekne.global_position.y > 0.95
	if yukari:
		oyuncu.reach_grab(nereye + Vector3(0, 0.1, 0))
	await _sek(func() -> Vector3: return nereye, 0.95 if yukari else 0.7, 0.35)
	oyuncu.release_grab()
	_birak()
	_kara_yaz(nereye)
	if adam:
		adam.look_target = null
	oyuncu.velocity = Vector3.ZERO
	durum = "bos"
	_kurek_goster(kayikci)
	_govde_ac(true)
	_sakla(false)
	oyuncu.frozen = false
	indi.emit(ad, nereye)
	return true


func _sakla(on: bool) -> void:
	if on != _sakli:
		_sakli = on
		oyuncu.stow_hands(on)


func _birak() -> void:
	oyuncu.pinned = false
	oyuncu.floating = false
	oyuncu.fall_guard = true
	oyuncu.seated = false


## Oyuncuyu olduğu yerde kayıktan çözer (kayıt yüklendi, kayık sahneden kalktı)
func _bosalt() -> void:
	ayakta = false
	denge = 0.0
	_istem("")
	_bag_birak()
	_kavrama_ac(false)
	_denge_goster(false)
	if _tw and _tw.is_valid():
		_tw.kill()
	if is_instance_valid(oyuncu):
		oyuncu.release_grab()
		_birak()
		if oyuncu.is_inside_tree():
			oyuncu.sit_view(false)
		_sakla(false)
		oyuncu.frozen = false
	durum = "bos"
	_kurek_goster(kayikci)
	_govde_ac(true)


## Dünyanın su kuralı (WorldWalk) suya gireni son bastığı karaya döndürür. İskele suyun üstünde olduğu için o yer hâlâ karşı kıyıydı:
## kayıkla geçip iskelenin kenarından düşen oyuncu geri ışınlanıyordu. Kayıktan indiği yer artık son bastığı yerdir.
func _kara_yaz(p: Vector3) -> void:
	for ww in get_tree().get_nodes_in_group("world_walk"):
		if "_land" in ww and "_land_body" in ww:
			ww.set("_land", p + Vector3(0, 0.1, 0))
			ww.set("_land_body", null)


## Oyuncu başka bir kayıkta mı (binmiş, suya düşmüş ya da iner biner durumda); değilse null
func _baska_kayik() -> Node:
	for k in get_tree().get_nodes_in_group("kayik_yol"):
		if k != self and k.oyuncu == oyuncu and k.durum != "bos":
			return k
	return null


## Kayıkçı bulunduğu yerden hedef iskeleye gider (oyuncu içindeyse götürür). Yol yoksa (zincir, katı, dolu iskele) false.
func gotur(hedef: String) -> bool:
	return _yola(hedef)


func _yola(hedef: String, haber := true) -> bool:
	if not kayikci or not ortam.iskeleler.has(hedef) or not _yol.is_empty() or not _suzme.is_empty() or hedef == iskelede:
		return false
	var y := _bos_yer(hedef, _yer_konum)
	if y.is_empty():
		_neden = "dolu"
		return false
	var cik := _cikis_noktasi()
	var rota := _rota(cik, _acik_nokta(y))
	if rota.is_empty():
		return false
	if iskelede != "":
		_nereden = iskelede
	_hedef = hedef
	_bekleyen = ""
	_donuyor = false
	_kapali = false
	_kapali_s = 2.5
	_takil_u = INF
	_ip_coz()
	_yer_tut(y)
	iskelede = ""
	karada = false
	_yol = rota
	var ilk: Vector3 = rota[1] if rota.size() > 1 else rota[0]
	_suz(cik, atan2(-(ilk.x - cik.x), -(ilk.z - cik.z)), maxf(2.2, cik.distance_to(_yer_konum) / 1.1), func() -> void: hiz = 0.6)
	_uyan()
	if durum == "yolcu" and not _bilir.has("kalk"):
		_istem("kalk")
		_ogren = OGRENME * 0.6
	if haber:
		yola_cikti.emit(_nereden, hedef)
	return true


## Boş kayıkçıyı oyuncunun iskelesine çağırır
func cagir(ad: String) -> bool:
	return kayikci and durum == "bos" and gotur(ad)


## Otomatik sürüş (bot ve ara sahne): oyuncu kürekteyken iskeleye kendisi gider, yanaşır, bağlar
func oto_git(ad: String) -> bool:
	if kayikci or durum != "suruyor":
		return false
	var y := _bos_yer(ad, _yer_konum)
	if y.is_empty():
		return false
	var cik := _cikis_noktasi()
	_oto_yol = _rota(cik, _acik_nokta(y))
	if _oto_yol.is_empty():
		return false
	if iskelede != "":
		_oto_yol.push_front(cik)
	_oto = ad
	return true


# ================================================================ yer ve yalpa

func _ileri() -> Vector3:
	return -Vector3(sin(_yaw), 0, cos(_yaw))


func _yerles() -> void:
	if tekne == null:
		return
	var y := ortam.su_y + 0.03
	var rx := 0.0
	var rz := 0.0
	if not karada:
		y += sin(_t * 1.15) * 0.022
		rx = sin(_t * 0.9) * 0.011 - hiz * 0.004
		rz = sin(_t * 1.27) * 0.013 + _yalpa
	else:
		rx = 0.045          # burnu kumda
		y += 0.05
	tekne.global_transform = Transform3D(Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, rx) * Basis(Vector3.BACK, rz), Vector3(_yer_konum.x, y, _yer_konum.z))
	if icinde():
		oyuncu.global_position = tekne.to_global(_koltuk)
		oyuncu.velocity = Vector3.ZERO


func _govde_ac(on: bool) -> void:
	_govde.collision_layer = 1 if on else 0
	_kutu.collision_layer = 2 if on else 0


func _dondur(aci: float) -> void:
	_yaw = wrapf(_yaw + aci, -PI, PI)
	if icinde():
		oyuncu.rotate_y(aci)


## Kayığı yavaşça bir yere süzer (iskeleye yanaşma, açılma)
func _suz(yer: Vector3, yaw: float, sure: float, sonra := Callable()) -> void:
	_suzme = {"a": _yer_konum, "ay": _yaw, "b": Vector3(yer.x, ortam.su_y, yer.z), "by": yaw, "t": 0.0, "T": 0.05 if Stage.fast() else sure, "sonra": sonra}
	hiz = 0.0
	_w = 0.0
	_itki = Vector3.ZERO


func _suz_adim(d: float) -> void:
	_suzme["t"] = float(_suzme["t"]) + d
	var k := clampf(float(_suzme["t"]) / float(_suzme["T"]), 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k)
	_yer_konum = (_suzme["a"] as Vector3).lerp(_suzme["b"], e)
	_dondur(wrapf(lerp_angle(float(_suzme["ay"]), float(_suzme["by"]), e) - _yaw, -PI, PI))
	if k >= 1.0:
		var s: Callable = _suzme["sonra"]
		_suzme = {}
		if s.is_valid():
			s.call()


## Oyuncuyu yayla taşır (binme, inme, tırmanma). hedef: Callable -> Vector3 (kayık kıpırdar)
func _sek(hedef: Callable, sure: float, kalkis: float) -> void:
	if _tw and _tw.is_valid():
		_tw.kill()
	var a := oyuncu.global_position
	_tw = create_tween()
	_tw.tween_method(func(k: float) -> void:
		if is_instance_valid(oyuncu) and is_instance_valid(tekne):
			var e := k * k * (3.0 - 2.0 * k)
			oyuncu.global_position = a.lerp(hedef.call(), e) + Vector3.UP * kalkis * 4.0 * k * (1.0 - k), 0.0, 1.0, 0.05 if Stage.fast() else sure)
	await _tw.finished


# ================================================================ her kare

func _uyan() -> void:
	set_process(true)
	set_physics_process(true)
	if adam:
		adam.process_mode = Node.PROCESS_MODE_INHERIT


func _uyu(adam_da := true) -> void:
	set_process(false)
	set_physics_process(false)
	if adam and adam_da:
		adam.process_mode = Node.PROCESS_MODE_DISABLED


## Yarım saniyede bir: kimse binmemişken oyuncu yakınsa kayık sallanır, uzaksa her şey durur
func _bekci() -> void:
	if durum != "bos" or not _yol.is_empty() or not _suzme.is_empty():
		_uyan()
		return
	var u := oyuncu.global_position.distance_to(_yer_konum) if is_instance_valid(oyuncu) else 0.0
	if u < 45.0:
		_uyan()
		set_physics_process(false)
		# Kayıkçı başka iskeledeyken müşteri görür: kendisi gelir
		if kayikci and is_instance_valid(oyuncu) and not oyuncu.frozen:
			_bekci_t = 0.0
	elif u < 400.0 and kayikci and not oyuncu.frozen:
		_uyu(u > 90.0)
		# Kendi kayığıyla yanaşan, ata binmiş oyuncu müşteri değildir
		var ad := _musteri_iskelesi() if not _mesgul() else ""
		if ad != "" and _kayikci_var(ad):
			ad = ""
		_bekci_t = _bekci_t + 0.5 if ad != "" and ad != iskelede else 0.0
		if _bekci_t >= 2.0:
			_bekci_t = 0.0
			cagir(ad)
	else:
		_uyu()
	if not _devriye_isi():
		return
	_uyan()


func _musteri_iskelesi() -> String:
	for ad: String in ortam.iskeleler:
		for y: Dictionary in ortam.iskeleler[ad]:
			if (y["cikis"] as Vector3).distance_squared_to(oyuncu.global_position) < 36.0:
				return ad
	return ""


## Oyuncu bu kayığa binecek durumda değil (başka kayıkta, atta)
func _mesgul() -> bool:
	return oyuncu.pinned or _baska_kayik() != null


## O iskelede bekleyen ya da oraya gelen başka bir kayıkçı var mı
func _kayikci_var(ad: String) -> bool:
	for k in get_tree().get_nodes_in_group("kayik_yol"):
		if k != self and k.kayikci and k.ortam == ortam and (k.iskelede == ad or k._hedef == ad):
			return true
	return false


func _process(d: float) -> void:
	d = minf(d, 0.1)
	_t += d
	_seyrek -= d
	var seyrek := _seyrek <= 0.0
	if seyrek:
		_seyrek = 0.12
	_dalga = 0.0
	_devriye_adim(d, seyrek)
	match durum:
		"suruyor":
			_surus(d, seyrek)
		"yolcu":
			_yolcu(d, seyrek)
		"suda":
			_yuz(d, seyrek)
	if not _suzme.is_empty():
		_suz_adim(d)
	elif not _yol.is_empty():
		_yol_adim(d, seyrek)
	elif durum in ["bos", "suda", "yolcu"] and not bagli and not karada and not kayikci:
		hiz = move_toward(hiz, 0.0, d * 0.6)
		_yer_konum += _ileri() * hiz * d
	# Yalpa: yay; dalga ve binen inen kişi sallar. Kürekler ıskarmozda dünya eksenindedir: yatış küçük kalır (44b)
	_yalpa_v += (-_yalpa * 14.0 - _yalpa_v * 1.7 + _dalga) * d
	_yalpa = clampf(_yalpa + _yalpa_v * d, -0.06 if icinde() and not kayikci else -0.1, 0.06 if icinde() and not kayikci else 0.1)
	_yerles()
	_ip_t -= d
	if bagli and _ip_t <= 0.0:
		_ip_t = 0.12
		_ip_guncelle()


func _physics_process(_d: float) -> void:
	if (durum == "suruyor" or not _yol.is_empty()) and _suzme.is_empty() and not karada:
		_engel()
	if durum == "suda":
		_yuz_engel()


# ================================================================ kendi kürek

## Tuşların bu karedeki hâli. LT/RT doğrudan eksenden okunur (eylemleri başka işlere de bağlı)
func _girdi() -> Dictionary:
	if not girdi_disari.is_empty():
		return girdi_disari
	if oyuncu.frozen or (hud and (hud.is_choosing() or hud.is_bag_open())):
		return {}
	if _oto != "":
		return _oto_girdi()
	var lt := false
	var rt := false
	if GameState.pad:
		for p: int in range(4):      # bağlı olmayan kolun ekseni 0 okunur
			lt = lt or Input.get_joy_axis(p, JOY_AXIS_TRIGGER_LEFT) > 0.5
			rt = rt or Input.get_joy_axis(p, JOY_AXIS_TRIGGER_RIGHT) > 0.5
	var sus := hud != null and hud.is_talking()      # E sözü geçer, kayıktan indirmez
	return {"sol": lt or Input.is_action_pressed("move_left"), "sag": rt or Input.is_action_pressed("move_right"), "ileri": Input.is_action_pressed("move_forward"),
		"geri": Input.is_action_pressed("move_back"), "iki": Input.is_action_pressed("jump"), "e": Input.is_action_pressed("interact") and not sus}


## Kolda RT aynı zamanda eldeki eşyayı kullanır: kürekteyken tetikler yalnız kürektir
func _input(ev: InputEvent) -> void:
	if durum == "suruyor" and ev is InputEventJoypadMotion and (ev as InputEventJoypadMotion).axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		get_viewport().set_input_as_handled()


func _surus(d: float, seyrek: bool) -> void:
	var g := _girdi()
	var yeni := {}
	for k: String in ["sol", "sag", "iki", "e", "ileri", "geri"]:
		yeni[k] = bool(g.get(k, false)) and not bool(_onceki.get(k, false))
	_onceki = g.duplicate()
	var suzuluyor := not _suzme.is_empty()
	var kurek_var: bool = yeni["sol"] or yeni["sag"] or yeni["iki"] or yeni["ileri"] or yeni["geri"]
	if kurek_var and _istem_ad == "kurek":      # tuş satırını okudu ve kullandı: çekilir, bir daha çıkmaz
		_bilir["kurek"] = true
		_ogren = minf(_ogren, 1.0)
	if bagli and kurek_var and not suzuluyor:
		_coz_ve_acil()
	elif not bagli and iskelede != "" and kurek_var and not suzuluyor:
		_ayril()
	var ileri := bool(g.get("ileri", false)) and not suzuluyor
	var geri := bool(g.get("geri", false)) and not suzuluyor
	var yanlar := [bool(g.get("sol", false)), bool(g.get("sag", false))]
	for i in 2:
		_bas[i] = _bas[i] + d if yanlar[i] and not suzuluyor else 0.0
	if not suzuluyor and not bagli:
		if yeni["iki"]:
			_ritim_vur(-1)
			_istek = [_vurus_gucu() * 0.92, _vurus_gucu() * 0.92]
		else:
			for i in 2:
				if yeni["sol" if i == 0 else "sag"]:
					_ritim_vur(i)
					_istek[i] = _vurus_gucu()
	if ileri and _istek[0] <= 0.0 and _istek[1] <= 0.0 and _hazir_mi(0) and _hazir_mi(1):
		for i in 2:
			if _bas[i] <= 0.0:
				_istek[i] = 0.42
	var itis := 0.0
	var donus := 0.0
	for i in 2:
		var r := _kurek_adim(i, d, geri)
		itis += r
		donus += (-0.075 if i == 0 else 0.075) * signf(r) * (1.0 if absf(r) > 0.0001 else 0.0)
	# Suda tutulan kürek: burun o yana döner, kayık yavaşlar
	var fr := int(_fren[0]) + int(_fren[1])
	if fr == 1:
		donus += (1.0 if _fren[0] else -1.0) * (0.6 + 0.12 * minf(absf(hiz), 3.5))
	hiz += itis
	hiz -= signf(hiz) * minf(absf(hiz), (0.1 * absf(hiz) + 0.05 * hiz * hiz + fr * (0.22 * absf(hiz) + (0.7 if fr == 2 else 0.0))) * d)
	if _sig[0] and hiz > 0.0:
		if not _oturdu and hiz > 0.35:
			_oturdu = true
			Audio.sfx("land_thud", -12.0, 0.7)
			Fx.trauma(0.06 + hiz * 0.03)
			_uyari("sig")
			karaya_oturdu.emit()
		hiz = move_toward(hiz, 0.0, 7.0 * d)
	elif not _sig[0]:
		_oturdu = false
	if _sig[1] and hiz < 0.0:
		hiz = move_toward(hiz, 0.0, 7.0 * d)
	_w = lerpf(_w, donus, clampf(d * 3.2, 0.0, 1.0))
	if not suzuluyor and not bagli:
		_dondur(_w * d)
		var v := _ileri() * hiz + _itki
		if not _oturdu and iskelede == "":
			v += _akis
		var yana := Vector3(cos(_yaw), 0, -sin(_yaw))
		if _sig[2]:
			v += yana * 0.5
		if _sig[3]:
			v -= yana * 0.5
		_yer_konum += v * d
		_itki = _itki.move_toward(Vector3.ZERO, d * 1.6)
		_zincir_adim()
	if seyrek:
		_akis = ortam.akis(_yer_konum)
		_sig_bak()
		_surus_istem()
	_e_isle(g, yeni, d)


## Kürek i'yi bir kare ilerletir, bu karede verdiği hızı döndürür
func _kurek_adim(i: int, d: float, geri: bool) -> float:
	var f := _f[i]
	var v := 0.0
	_fren[i] = false
	if _bas[i] > TUT and not geri:
		# Pala suda durur
		if f >= 0.14 and f <= 0.32:
			_f[i] = 0.21
			_fren[i] = true
		else:
			_f[i] = fposmod((HAZIR if f < 0.0 else f) + d * 2.0, 1.0)
		_istek[i] = 0.0
		_bekle[i] = 0.0
	elif geri:
		if f < 0.0:
			f = 0.5
		if f <= OarGrip.DRIVE:
			v = -_itis(f, d) * 0.3
		_f[i] = fposmod(f - d / CEKIS * 1.1, 1.0)
		_istek[i] = 0.0
		_bekle[i] = 0.0
	elif f >= 0.0 and f < OarGrip.DRIVE:
		v = _itis(f, d) * _guc[i]
		_f[i] = f + d / CEKIS
	elif _istek[i] > 0.0:
		if f < 0.0:
			f = HAZIR - 0.04
			if i < _kavrama.size():
				_kavrama[i]._w = maxf(_kavrama[i]._w, 0.6)
		f += d / CEKIS * 2.8
		if f >= 1.0:
			f -= 1.0
			_guc[i] = _istek[i]
			_istek[i] = 0.0
			_bekle[i] = 0.0
		_f[i] = f
	elif f >= 0.0 and f < HAZIR:
		_f[i] = f + d / CEKIS
	elif f >= 0.0:
		_bekle[i] += d
		if _bekle[i] > 2.2:
			_f[i] = -1.0
	if i < _kavrama.size():
		_kavrama[i].phase = _f[i] if _f[i] >= 0.0 else Rig.ROW_REST
	return 0.0 if _sig[0] and v > 0.0 else v


## Çekişin DRIVE boyunca dağılan itişi (toplamı VURUS)
func _itis(f: float, d: float) -> float:
	return VURUS * sin(PI * clampf(f / OarGrip.DRIVE, 0.0, 1.0)) * PI * 0.5 * (d / CEKIS) / OarGrip.DRIVE


func _hazir_mi(i: int) -> bool:
	return _bas[i] > 0.0 or _f[i] < 0.0 or _f[i] >= HAZIR


func _vurus_gucu() -> float:
	return lerpf(0.6, 1.0, seri / 6.0)


## Ritim: iki yan sırayla, 0,38–0,95 sn arayla (Boşluk: 0,95–1,6). Seri uzadıkça çekiş güçlenir; telaş suyu döver.
func _ritim_vur(yan: int) -> void:
	var ara := _t - _son_vurus
	var iyi := false
	if yan < 0:
		iyi = ara >= 0.95 and ara <= 1.6
	elif yan == _son_yan:
		seri = maxi(0, seri - 1)      # aynı yandan çekmek döndürür, hız serisi sönümlenir
	else:
		iyi = ara >= 0.38 and ara <= 0.95
	if iyi:
		seri = mini(6, seri + 1)
		Audio.sfx("splash", -16.0, randf_range(1.2, 1.35))
		if seri == 6:
			_dalga += 0.4
	elif ara < 0.38:
		seri = maxi(0, seri - 2)
		Audio.sfx("splash", -10.0, 0.9)
		_yalpa_v += 0.12 if yan == 0 else -0.12
	elif ara > 1.6:
		seri = 0
	if randf() < 0.25:
		Audio.sfx("wood_creak", -24.0, randf_range(1.1, 1.3))
	_son_yan = yan
	_son_vurus = _t
	ritim.emit(seri)


func _kavrama_ac(on: bool) -> void:
	for k in _kavrama:
		if is_instance_valid(k):
			k.phase = Rig.ROW_REST
			k.set_process(on)
	if _gec:
		_gec.set_process(on)
	_tut_w = 0.0
	if not on and is_instance_valid(oyuncu):
		oyuncu.release_both()
		oyuncu.free_hold = Vector3.INF
		_sag_el(true)


## Oyuncunun elleri iki kürek sapında. Sap kadraj dışındaysa (yana bakıyor) el bırakır.
func _eller() -> void:
	if durum != "suruyor" or not is_instance_valid(oyuncu) or _kavrama.size() < 2:
		return
	var n: Array = [null, null]
	var ters := oyuncu.camera.global_transform.affine_inverse()
	for i in 2:
		var k := _kavrama[i]
		k._cam_clear_on = false      # iki küçük kürek kameranın iki yanında: büyük tek küreğin kaçışı gerekmez
		k._cam_clear = 0.0
		if k.handle_point == Vector3.INF:
			continue
		var u := (k.handle_point - k.lock_point).normalized()
		# Sap göğse çok yakınken el sap boyunca ıskarmoza kayar; kol boyunu aşınca bakış doğrusunda öne çekilir (ekranda yeri aynı)
		var p := ters * k.handle_point
		var y := ters.basis * -u
		if absf(y.z) > 0.05:
			p += y * clampf((minf(p.z, -0.36) - p.z) / y.z, 0.0, 0.34)
		if p.z < -0.74 and p.z > -1.15:
			p *= 0.74 / -p.z
		if p.z < -0.28 and p.z > -0.75 and absf(p.x) < 0.5 and p.y > -0.5 and p.y < 0.08:
			n[i] = [p, (ters.basis * u).normalized()]
	if n[0] != null and n[1] != null:
		_sag_el(true)
		oyuncu.iki_tut(n[0][0], n[0][1], n[1][0], n[1][1])
		_el_otur(oyuncu.free_hand, oyuncu._both_l, oyuncu._sol_q(oyuncu._both_l, -20.0, 30.0, n[0][1]))
		_el_otur(oyuncu.hand, oyuncu._both_r, oyuncu._sag_q(oyuncu._both_r, n[1][1]))
	else:
		oyuncu.release_both()
		_sag_el(false)
		if n[0] != null:
			oyuncu.sol_tut(n[0][0], n[0][1])
			_el_otur(oyuncu.free_hand, oyuncu.free_hold, oyuncu._sol_q(oyuncu.free_hold, -20.0, 30.0, n[0][1]))
	_tut_w = move_toward(_tut_w, 1.0, get_process_delta_time() * 3.0) if n[0] != null else 0.0


## Player elleri hedefe yumuşak götürür: çekişte sap saniyede bir metreden hızlı gittiği için el sekiz on santim geride, sapın
## altında kalıyordu. Kavrayış oturunca (üçte bir saniye) el sapla birebir gider.
func _el_otur(el: Node3D, p: Vector3, q: Quaternion) -> void:
	if el == null or _tut_w <= 0.0:
		return
	el.position = el.position.lerp(p, _tut_w)
	el.quaternion = el.quaternion.slerp(q, _tut_w)


## Yana bakarken sağ el sapta, görüş dışındadır: boş el havada durmasın
func _sag_el(on: bool) -> void:
	if _el_gizli == on and oyuncu.hand:
		_el_gizli = not on
		oyuncu.hand.visible = on


# ---------------------------------------------------------------- sığlık, katı, zincir

func _sig_bak() -> void:
	var il := _ileri()
	var ya := Vector3(cos(_yaw), 0, -sin(_yaw))
	var p := _yer_konum
	for i in 4:
		var q: Vector3 = [p + il * (-BAS_Z + 0.25), p - il * (KIC_Z + 0.15), p - ya * (YARI_EN + 0.3), p + ya * (YARI_EN + 0.3)][i]
		_sig[i] = ortam.der(q.x, q.z) < 0.35


## Rıhtım, gemi, kaya: kayığın kapsülü dünyaya değiyorsa dışarı itilir, hız kırılır
func _engel() -> void:
	_temas_t = maxf(0.0, _temas_t - get_physics_process_delta_time())
	_q.exclude = _haric()
	_q.transform = Transform3D(Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, PI * 0.5), _yer_konum + Vector3(0, 0.5, 0))
	var r := get_world_3d().direct_space_state.get_rest_info(_q)
	if r.is_empty() or absf((r["normal"] as Vector3).y) > 0.8:
		return
	var n: Vector3 = r["point"]
	var il := _ileri()
	var s := clampf((n - _yer_konum).dot(il), -1.5, 1.5)
	var disa := _yer_konum + il * s - n
	disa.y = 0.0
	var gir := YARI_EN - disa.length()
	disa = disa.normalized() if disa.length() > 0.05 else ((r["normal"] as Vector3) * Vector3(1, 0, 1)).normalized()
	if disa == Vector3.ZERO:
		return
	_yer_konum += disa * clampf(gir, 0.0, 0.25)
	_carp(disa, n)


func _carp(disa: Vector3, nokta: Vector3) -> void:
	var v := _ileri() * hiz + _itki
	var giris := -v.dot(disa)
	if giris <= 0.05:
		return
	if giris > 0.6 and _temas_t <= 0.0 and icinde():
		_temas_t = 0.5
		Audio.sfx("land_thud", -14.0 + minf(giris, 5.0) * 1.6, 1.25)
		Fx.trauma(0.05 + giris * 0.05)
		Vfx.water_ring(self, nokta, ortam.su_y, 0.3, 1.4, 1.0, 0.5)
		_yalpa_v += 0.25 * signf(disa.cross(_ileri()).y)
		seri = 0
		if dusurur and not kayikci and giris > 4.9:
			suya_dus(1.0 if randf() < 0.5 else -1.0)
			return
	hiz *= 1.0 - 0.85 * absf(_ileri().dot(disa))
	_itki = disa * minf(giris * 0.3, 0.9)


func _haric() -> Array[RID]:
	var r: Array[RID] = [_govde.get_rid()]
	if is_instance_valid(oyuncu):
		r.append(oyuncu.get_rid())
	return r


## a → b şeridinde suyun üstünde katı (gemi, iskele, kaya, kıyı) var mı. en: yarım genişlik, uzat: iki uçtan taşan pay (m)
func _kati_var(a: Vector3, b: Vector3, en: float, uzat := 0.6) -> bool:
	var ab := (b - a) * Vector3(1, 0, 1)
	var u := ab.length()
	(_q_yol.shape as BoxShape3D).size = Vector3(en * 2.0, 1.25, u + uzat * 2.0)
	_q_yol.exclude = _haric()
	_q_yol.transform = Transform3D(Basis(Vector3.UP, atan2(ab.x, ab.z)) if u > 0.01 else Basis(), Vector3((a.x + b.x) * 0.5, ortam.su_y + 0.8, (a.z + b.z) * 0.5))
	return not get_world_3d().direct_space_state.intersect_shape(_q_yol, 1).is_empty()


## a → b doğrusu kapalı zinciri kesiyor mu (süzülen kayık çarpışma adımına girmez: yüzene giderken zincirin üstünden geçiyordu)
func _zincir_keser(a: Vector3, b: Vector3) -> bool:
	if ortam.zincir_acik:
		return false
	for z: Array in ortam.zincir:
		if Geometry2D.segment_intersects_segment(Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(z[0].x, z[0].z), Vector2(z[1].x, z[1].z)) != null:
			return true
	return false


## Haliç zinciri: kayık kütüklerin üstünden aşamaz. Dönüş: bu karede dayandı mı
func _zincir_adim() -> bool:
	if ortam.zincir_acik:
		return false
	var il := _ileri()
	for z: Array in ortam.zincir:
		var a := Vector2(z[0].x, z[0].z)
		var b := Vector2(z[1].x, z[1].z)
		var ab := b - a
		var L2 := ab.length_squared()
		if L2 < 0.01:
			continue
		var c := Vector2(_yer_konum.x, _yer_konum.z)
		if c.distance_squared_to(a + ab * clampf((c - a).dot(ab) / L2, 0.0, 1.0)) > 16.0:
			continue
		var nn := Vector2(-ab.y, ab.x).normalized()
		var yan := signf((c - a).dot(nn))
		if yan == 0.0:
			yan = 1.0
		for s: float in [-BAS_Z, 0.0, -KIC_Z]:
			var q := c + Vector2(il.x, il.z) * s
			var t := (q - a).dot(ab) / L2
			if t < 0.0 or t > 1.0:
				continue
			var u := (q - a).dot(nn) * yan - 0.6          # kütüğün yarıçapı ve kayığın burnu
			if u < 0.0:
				var disa := Vector3(nn.x, 0, nn.y) * yan
				_yer_konum += disa * minf(-u, 0.4)
				_carp(disa, Vector3(q.x, ortam.su_y, q.y))
				if _t - _zincir_t > 4.0:
					Audio.sfx("kick_metal", -14.0, 0.6)
					_uyari("zincir")
					zincire_dayandi.emit()
				_zincir_t = _t
				return true
	return false


# ---------------------------------------------------------------- yanaşma, bağlama, çıkma

## İskelenin açığındaki su noktası (yola buradan girilir, buradan çıkılır)
func _acik_nokta(y: Dictionary) -> Vector3:
	var yer: Vector3 = y["yer"]
	var disa := ((yer - (y["cikis"] as Vector3)) * Vector3(1, 0, 1)).normalized()
	var b := -Vector3(sin(float(y["yaw"])), 0, cos(float(y["yaw"])))
	# Burnu rıhtıma dönük yerde bu nokta rıhtımın içine düşüyordu: ilk açık olanı alınır
	for q: Vector3 in [yer + disa * 1.6 + b * 6.0, yer + disa * 7.0, yer + disa * 1.6 - b * 6.0]:
		if ortam.der(q.x, q.z) > 0.6 and not _kati_var(q, q, 1.4, 1.4):
			return q
	return yer + disa * 1.6 + b * 6.0


## Yolun başladığı su noktası: iskeledeyse önü, açıktaysa olduğu yer
func _cikis_noktasi() -> Vector3:
	return _acik_nokta(_yer) if iskelede != "" and not _yer.is_empty() else _yer_konum


## 0,12 sn'de bir: en yakın bağlama yeri ve kıyı; istem satırı
func _surus_istem() -> void:
	_yakin_yer = []
	_kara_nokta = Vector3.INF
	if not _suzme.is_empty():
		_istem("")
		return
	if iskelede != "":
		_istem("cik" if bagli else "bagla")
		return
	if absf(hiz) < 1.8:
		for ad: String in ortam.iskeleler:
			var y := _bos_yer(ad, _yer_konum)
			if not y.is_empty() and (y["yer"] as Vector3).distance_squared_to(_yer_konum) < 30.0:
				_yakin_yer = [ad, y]
				_istem("yanas", ad)
				return
	if absf(hiz) < 0.9 and (_oturdu or _sig[0] or _sig[1] or _sig[2] or _sig[3] or _temas_t > 0.0 or _t - _son_vurus > 1.0):
		if _yakin_kati():
			_kara_nokta = _kara_ara()
			if _kara_nokta != Vector3.INF:
				_istem("kara")
				return
	if _ogren > 0.0:
		_ogren -= 0.12
		_istem("kurek")
		return
	_istem("")


## Kayığın çevresinde kıyı ya da rıhtım var mı (ucuz ön eleme)
func _yakin_kati() -> bool:
	if _sig[0] or _sig[1] or _sig[2] or _sig[3]:
		return true
	var uz := get_world_3d().direct_space_state
	var ya := Vector3(cos(_yaw), 0, -sin(_yaw))
	for yo: Vector3 in [_ileri() * 4.2, ya * 2.4, -ya * 2.4]:
		var q := PhysicsRayQueryParameters3D.create(_yer_konum + Vector3(0, 0.35, 0), _yer_konum + Vector3(0, 0.35, 0) + yo, ortam.maske, [oyuncu.get_rid(), _govde.get_rid()])
		if not uz.intersect_ray(q).is_empty():
			return true
	return false


## Kayıktan basılabilecek en yakın kuru, düz, boş yer (önce burnun önü, sonra yanlar). Yoksa INF
func _kara_ara() -> Vector3:
	var uz := get_world_3d().direct_space_state
	for a: float in [0.0, 0.45, -0.45, 0.9, -0.9, 1.57, -1.57]:
		var yon := _ileri().rotated(Vector3.UP, a)
		var kok := _yer_konum + _ileri() * (2.4 if absf(a) < 0.6 else (1.6 if absf(a) < 1.0 else -0.4))
		var ofs := 0.1 if absf(a) < 0.6 else YARI_EN - 0.2
		for m: float in [0.6, 1.0, 1.5, 2.1]:
			var p := kok + yon * (ofs + m)
			var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, ortam.su_y + 2.6, p.z), Vector3(p.x, ortam.su_y - 0.05, p.z), ortam.maske, [oyuncu.get_rid(), _govde.get_rid()])
			var h := uz.intersect_ray(q)
			if h.is_empty() or (h["normal"] as Vector3).y < 0.75:
				continue
			var y: Vector3 = h["position"]
			if y.y > ortam.su_y + 1.75:
				continue
			_q_yuz.transform = Transform3D(Basis(), y + Vector3(0, 1.0, 0))
			_q_yuz.exclude = [oyuncu.get_rid(), _govde.get_rid()]
			if uz.intersect_shape(_q_yuz, 1).is_empty():
				return y + Vector3(0, 0.03, 0)
	return Vector3.INF


func _e_isle(_g: Dictionary, yeni: Dictionary, d: float) -> void:
	var e := bool(_g.get("e", false))
	if not _suzme.is_empty():
		_bag_birak()
		return
	if iskelede != "" and not bagli:
		# İpi kazığa sar: E basılı
		if e:
			if _bag_p <= 0.0:
				Audio.sfx("cloth", -12.0, 1.1)
				oyuncu.reach_grab(_yer["baba"])
			_bag_p += d / 0.9
			if hud:
				hud.set_red_progress(minf(_bag_p, 1.0), tr("UI_LASH35O_BAR"))
			if _bag_p >= 1.0:
				_bag_birak()
				_ip_bagla()
				Audio.sfx("ship_haul", -12.0, 1.4)
				baglandi.emit(iskelede)
		else:
			_bag_birak()
		return
	if not yeni["e"]:
		return
	if bagli:
		in_()
	elif not _yakin_yer.is_empty():
		_yanas(_yakin_yer[0], _yakin_yer[1])
	elif _kara_nokta != Vector3.INF:
		in_(_kara_nokta)


## Yarım kalan bağlama: el iner, çubuk ekrandan kalkar
func _bag_birak() -> void:
	if _bag_p <= 0.0:
		return
	_bag_p = 0.0
	if is_instance_valid(oyuncu):
		oyuncu.release_grab()
	if is_instance_valid(hud):
		hud.set_red_progress(0.0)


## Kayık iskeleye süzülür; iki yönden yakın olanıyla (burnu açığa ya da kıyıya) durur
func _yanas(ad: String, y: Dictionary) -> void:
	_yer_tut(y)
	_istem("")
	var yaw: float = y["yaw"]
	if absf(wrapf(yaw - _yaw, -PI, PI)) > PI * 0.5:
		yaw = wrapf(yaw + PI, -PI, PI)
	var u := (y["yer"] as Vector3).distance_to(_yer_konum)
	_suz(y["yer"], yaw, clampf(u / 1.2, 1.2, 4.5), func() -> void:
		iskelede = ad
		Audio.sfx("land_thud", -20.0, 1.3)
		_yalpa_v += 0.15)


func _ayril() -> void:
	_bag_birak()
	iskelede = ""
	if not _yer.is_empty():
		var disa := ((_yer["yer"] as Vector3) - (_yer["cikis"] as Vector3)) * Vector3(1, 0, 1)
		_itki = disa.normalized() * 1.1          # iskeleden elle itilir
	_yer_tut({})


## İlk kürek darbesi ipi çözer: el kazığa uzanır, ip kayığa düşer, kayık iskeleden itilir
func _coz_ve_acil() -> void:
	var ad := iskelede
	_ip_coz()
	Audio.sfx("cloth", -14.0, 0.9)
	_ayril()
	cozuldu.emit(ad)


func _ip_bagla() -> void:
	_ip_coz()
	bagli = true
	var b: Vector3 = _yer["baba"]
	var r: float = _yer.get("r", 0.12)
	_sargi = Stage.rope_wrap(self, to_local(b), r + 0.012, -0.1, 0.06, 2.5, 0.018)
	_ip = Stage.rope(self, to_local(b + Vector3(0, -0.03, 0)), to_local(_ip_ucu(b)), 0.12, 0.018)


func _ip_ucu(b: Vector3) -> Vector3:
	var p := tekne.to_global(IP_BAS)
	var q := tekne.to_global(IP_KIC)
	return p if p.distance_squared_to(b) < q.distance_squared_to(b) else q


func _ip_guncelle() -> void:
	if not is_instance_valid(_ip) or (is_instance_valid(oyuncu) and oyuncu.global_position.distance_squared_to(_yer_konum) > 600.0):
		return
	var b: Vector3 = _yer["baba"]
	var u := _ip_ucu(b)
	Stage.rope_to(_ip, Stage.sag_points(to_local(b + Vector3(0, -0.03, 0)), to_local(u), clampf(0.5 - b.distance_to(u) * 0.12, 0.05, 0.3), 8))


func _ip_coz() -> void:
	bagli = false
	for m: Variant in [_ip, _sargi]:      # Variant: silinmiş düğüm türlü diziye girmez, bütün diziyi düşürür
		if is_instance_valid(m):
			m.queue_free()
	_ip = null
	_sargi = null


# ================================================================ kayıkçı

## İskeleler birden çoksa sorar; tekse doğrudan yola çıkar. Vazgeçilirse oturulan yerden E ile inilir.
func _hedef_sor() -> void:
	if _soruyor:
		return
	_soruyor = true
	await _hedef_sec()
	_soruyor = false


## Bedel ancak yol açıksa istenir; kapalı iskele söylenir, kalanlar yeniden sorulur
func _hedef_sec() -> void:
	var l: Array = ortam.iskeleler.keys().filter(func(ad: String) -> bool: return ad != iskelede)
	var sor := l.size() > 1 and hud != null
	while not l.is_empty():
		l = l.slice(0, 5)
		var s := 0
		if sor:
			s = await hud.choose(l + ["UI_CH7_LEAVE"], 0.0, 0, "")
			if durum != "yolcu" or s < 0 or s >= l.size():
				return
		var ad: String = l[s]
		var y := _bos_yer(ad, _yer_konum)
		if y.is_empty():
			_neden = "dolu"
		elif not _rota(_cikis_noktasi(), _acik_nokta(y)).is_empty():
			if not _odendi and ucret.is_valid():
				if not bool(await ucret.call(ad)):
					return
				_odendi = true
			if durum == "yolcu" and not gotur(ad):
				_bekleyen = ad      # sorulurken yer doldu: bedel durur, yol açılınca çıkılır
			return
		_uyari("zincir" if _neden == "zincir" else "yolyok", ad)
		l.erase(ad)
		sor = hud != null
		if not is_inside_tree():
			return


## Su üstünde yol: açıksa düz çizgi; araya kara, gemi, iskele giriyorsa çevresinden dolaşır. Yol yoksa (zincir) boş döner.
func _rota(a: Vector3, b: Vector3) -> Array:
	_neden = ""
	a.y = ortam.su_y
	b.y = ortam.su_y
	if _gecer(a, b, a, b):
		return [b]
	_neden = "zincir" if _zincir_keser(a, b) else "yol"
	if _neden == "zincir" and _zincir_kapatir(a, b):
		return []
	# A*: a → b doğrultusuna dizili gözler; kapalı gözler ancak sıra gelince ölçülür
	var ab := b - a
	var u := ab.length()
	if u < 1.0:
		return [b]
	var gz := u / maxf(1.0, roundf(u / clampf(u / 45.0, 5.0, 10.0)))
	var ix := ab / u
	var iz := Vector3(-ix.z, 0, ix.x)
	var son := Vector2i(roundi(u / gz), 0)
	var acik: Array[Vector3] = [Vector3(-u, 0, 0)]      # (−tahmin, göz): küçükten büyüğe dizili, sondan alınır
	var g := {Vector2i.ZERO: 0.0}
	var gelen := {}
	var bitti := {}
	var bos := {Vector2i.ZERO: true, son: true}
	# Varış kapalı bir cepteyse (rıhtımın ardı, gemilerin arası) bütün suyu taramadan anlaşılır: önce varıştan geriye 60 göz
	var cep: Array[Vector2i] = [son]
	var ci := 0
	while ci < cep.size() and cep.size() < 60:
		for m: Vector2i in [cep[ci] + Vector2i(-1, 0), cep[ci] + Vector2i(0, 1), cep[ci] + Vector2i(0, -1), cep[ci] + Vector2i(1, 0),
				cep[ci] + Vector2i(-1, -1), cep[ci] + Vector2i(-1, 1), cep[ci] + Vector2i(1, -1), cep[ci] + Vector2i(1, 1)]:
			if m in cep or absi(m.y) > 26 or m.x < -8 or m.x > son.x + 8:
				continue
			var pm := a + (ix * m.x + iz * m.y) * gz
			if not bos.has(m):
				bos[m] = _goz_bos(pm, ix * gz * 0.5, iz * gz * 0.5, minf(pm.distance_to(a), pm.distance_to(b)) < gz * 1.6)
			if bos[m] and not _zincir_keser(a + (ix * cep[ci].x + iz * cep[ci].y) * gz, pm):
				cep.append(m)
		ci += 1
	if cep.size() < 60 and not cep.has(Vector2i.ZERO):
		return []
	while not acik.is_empty() and bitti.size() < 2400:
		var t: Vector3 = acik.pop_back()
		var k := Vector2i(roundi(t.y), roundi(t.z))
		if bitti.has(k):
			continue
		bitti[k] = true
		if k == son:
			break
		var pk := a + (ix * k.x + iz * k.y) * gz
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var m := k + Vector2i(dx, dz)
				if bitti.has(m) or m.x < -8 or m.x > son.x + 8 or absi(m.y) > 26:
					continue
				var pm := a + (ix * m.x + iz * m.y) * gz
				if not bos.has(m):
					bos[m] = _goz_bos(pm, ix * gz * 0.5, iz * gz * 0.5, minf(pm.distance_to(a), pm.distance_to(b)) < gz * 1.6)
				if not bos[m] or _zincir_keser(pk, pm):
					continue
				var y: float = float(g[k]) + gz * (1.4142 if dx != 0 and dz != 0 else 1.0)
				if y >= float(g.get(m, INF)):
					continue
				g[m] = y
				gelen[m] = k
				var e := Vector3(-(y + pm.distance_to(b) * 1.08), m.x, m.y)
				acik.insert(acik.bsearch(e), e)
	if not gelen.has(son):
		return []
	_neden = ""
	var p: Array = [b]
	var kk: Vector2i = gelen[son]
	while kk != Vector2i.ZERO:
		p.push_front(a + (ix * kk.x + iz * kk.y) * gz)
		kk = gelen[kk]
	p.push_front(a)
	# Fazla köşeler atılır: açık olan en uzun düzlükler kalır
	var o: Array = []
	var i := 0
	while i < p.size() - 1:
		var j := p.size() - 1
		while j > i + 1 and not _gecer(p[i], p[j], a, b):
			j = i + maxi(1, (j - i) / 2)
		o.append(p[j])
		i = j
	return o


## p → q düz gidilir mi: derinlik, zincir, katılar. Yolun iki ucunda (iskele dibi) pay dardır.
func _gecer(p: Vector3, q: Vector3, bas: Vector3, son: Vector3) -> bool:
	if _zincir_keser(p, q):
		return false
	var n := maxi(1, ceili(p.distance_to(q) / 6.0))
	for i in n:
		var a := p.lerp(q, float(i) / n)
		var b := p.lerp(q, float(i + 1) / n)
		var o := (a + b) * 0.5
		var dar := minf(o.distance_to(bas), o.distance_to(son)) < 9.0
		if ortam.der(o.x, o.z) < (0.4 if dar else 0.9) or (i < n - 1 and ortam.der(b.x, b.z) < (0.4 if dar else 0.9)):
			return false
		if _kati_var(a, b, 1.1 if dar else 2.6):
			return false
	return true


## Yol aramasının bir gözü boş mu (x, z: gözün yarı kenarları)
func _goz_bos(p: Vector3, x: Vector3, z: Vector3, dar: bool) -> bool:
	if ortam.der(p.x, p.z) < (0.4 if dar else 0.9):
		return false
	if dar:
		return not _kati_var(p - x, p + x, x.length() * 0.8, 0.0)
	for q: Vector3 in [p + x, p - x, p + z, p - z]:
		if ortam.der(q.x, q.z) < 0.6:
			return false
	return not _kati_var(p - x, p + x, x.length() + 1.2, 1.2)


## Zincir iki ucundan karaya bağlı ve a ile b ayrı yanlarında: aramadan "yol yok" denir
func _zincir_kapatir(a: Vector3, b: Vector3) -> bool:
	var kez := 0
	var uc := {}
	for z: Array in ortam.zincir:
		if Geometry2D.segment_intersects_segment(Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(z[0].x, z[0].z), Vector2(z[1].x, z[1].z)) != null:
			kez += 1
		for p: Vector3 in z:
			var k := Vector2i(roundi(p.x), roundi(p.z))
			uc[k] = int(uc.get(k, 0)) + 1
	for k: Vector2i in uc:
		if uc[k] == 1 and ortam.der(k.x, k.y) > 1.0:
			return false
	return kez % 2 == 1


func _yol_adim(d: float, seyrek: bool) -> void:
	if durum in ["suda", "cikiyor"]:      # yolcu suda: kürekler durur, kayık onu bekler
		_dur_adim(d)
		return
	if seyrek:
		_akis = ortam.akis(_yer_konum)
		_yol_bak()
	if _kapali or _durduruldu:
		_dur_adim(d)
		return
	var h: Vector3 = _yol[0]
	var f := (h - _yer_konum) * Vector3(1, 0, 1)
	var son := _yol.size() == 1
	if f.length() < (2.0 if son else 4.5):
		_yol.pop_front()
		_takil_u = INF
		if _yol.is_empty():
			_vardi()
		return
	var fark := wrapf(atan2(-f.x, -f.z) - _yaw, -PI, PI)
	_w = lerpf(_w, clampf(fark * 1.1, -0.5, 0.5), clampf(d * 2.0, 0.0, 1.0))
	_dondur(_w * d)
	var hizli := durum == "yolcu" and not oyuncu.frozen and Input.is_action_pressed("sprint")
	var ust := hiz_kayikci * (1.35 if hizli else 1.0) * (1.0 - 0.6 * clampf(absf(fark) - 0.3, 0.0, 1.0))
	ust = minf(ust, 0.8 + f.length() * (0.28 if son else 0.45))      # köşeye yavaş girer
	hiz = move_toward(hiz, ust, d * 0.8)
	_evre = fposmod(_evre + d * (0.42 + 0.06 * hiz), 1.0)
	# Çekişte kayık hafifçe ileri atılır
	var it := 1.0 + 0.09 * sin(PI * clampf(_evre / OarGrip.DRIVE, 0.0, 1.0)) - 0.04
	_yer_konum += (_ileri() * hiz * it + _akis * 0.3 + _itki) * d
	_itki = _itki.move_toward(Vector3.ZERO, d * 1.6)
	if adam and adam.rig:
		adam.rig.row_phase = _evre


## Kayıkçı kürekleri bırakır, kayık süzülüp durur
func _dur_adim(d: float) -> void:
	hiz = move_toward(hiz, 0.0, d * 1.4)
	_yer_konum += _ileri() * hiz * d
	if adam and adam.rig:
		adam.rig.row_phase = Rig.ROW_REST


## Yolda gözcülük: devriye seslendiyse durur; önü kapandıysa (geçen gemi) ya da ilerleyemiyorsa yeni yol arar, yoksa bekler
func _yol_bak() -> void:
	_durduruldu = false
	if durum == "yolcu":
		for dv: Dictionary in ortam.devriyeler:
			_durduruldu = _durduruldu or (dv["hal"] == "geliyor" and is_instance_valid(dv["gemi"]))
	_bak_t -= 0.12
	if _bak_t > 0.0 or _durduruldu:
		return
	_bak_t = 0.48
	var f := ((_yol[0] as Vector3) - _yer_konum) * Vector3(1, 0, 1)
	var u := f.length()
	if not _kapali:
		if u < _takil_u - 0.3:
			_takil_u = u
			_takil_t = 0.0
		else:
			_takil_t += 0.48
	var il := f / maxf(u, 0.01)
	var onu := _yer_konum.distance_to(_yol[-1]) > 10.0 and _kati_var(_yer_konum + il * 1.5, _yer_konum + il * minf(u, 7.0 + hiz * 3.0), 1.0)
	if not onu and _takil_t < 6.0 and not _zincir_keser(_yer_konum, _yol[0]):      # zincir yoldayken de gerilebilir
		_kapali = false
		_kapali_s = 2.5
		return
	_takil_t = 0.0
	_takil_u = INF
	var r := _rota(_yer_konum, _acik_nokta(_yer))
	_kapali = r.is_empty()
	if _kapali:      # her denemede biraz daha seyrek arar
		_bak_t = _kapali_s
		_kapali_s = minf(_kapali_s * 1.6, 15.0)
	else:
		_yol = r
		_bak_t = 1.5


## Devriye geri çevirdi: yolcu bindiği iskeleye götürülür (bedel durur)
func _geri_don() -> void:
	if _yol.is_empty() or _nereden == "" or _nereden == _hedef:
		return
	var y := _bos_yer(_nereden, _yer_konum)
	if y.is_empty():
		return
	var r := _rota(_yer_konum, _acik_nokta(y))
	if r.is_empty():
		return
	_yer_tut(y)
	_yol = r
	_hedef = _nereden
	_donuyor = true
	_takil_u = INF


func _vardi() -> void:
	var y := _yer
	if adam and adam.rig:
		adam.rig.row_phase = Rig.ROW_REST
	var yaw: float = y["yaw"]
	if absf(wrapf(yaw - _yaw, -PI, PI)) > PI * 0.5:
		yaw = wrapf(yaw + PI, -PI, PI)
	var ad := _hedef
	_suz(y["yer"], yaw, maxf(2.6, (y["yer"] as Vector3).distance_to(_yer_konum) / 1.1), func() -> void:
		iskelede = ad
		_hedef = ""
		if not _donuyor and durum != "bos":
			_odendi = false
		_donuyor = false
		hiz = 0.0
		_ip_bagla()
		Audio.sfx("land_thud", -18.0, 1.3)
		Audio.sfx("ship_haul", -16.0, 1.4)
		_yalpa_v += 0.2
		vardi.emit(ad))


func _yolcu(d: float, seyrek: bool) -> void:
	var g := _girdi()
	var iki: bool = bool(g.get("iki", false)) and not bool(_onceki.get("iki", false))
	var e: bool = bool(g.get("e", false)) and not bool(_onceki.get("e", false))
	_onceki = g.duplicate()
	if iki:
		_kalk(not ayakta)
		_bilir["kalk"] = true
		_ogren = 0.0
	if ayakta:
		_denge_adim(d, float(int(bool(g.get("sag", false))) - int(bool(g.get("sol", false)))))
		if durum != "yolcu":
			return
	var duruyor := _suzme.is_empty() and _yol.is_empty() and not _soruyor
	if seyrek:
		if duruyor and _bekleyen != "":
			_dene_t -= 0.12
			if _dene_t <= 0.0:
				_dene_t = 3.0
				gotur(_bekleyen)
		if duruyor and iskelede != "":
			_istem("cik")
		elif duruyor and _bekleyen == "":
			_istem("gec")      # suyun ortasında hedefsiz kaldı: yeniden sorulur
		elif _ogren > 0.0 and not (hud and hud.is_choosing()):
			_ogren -= 0.12
			_istem("kalk")
		else:
			_istem("")
	if e and duruyor:
		if iskelede != "":
			in_()
		elif _bekleyen == "":
			_hedef_sor()


func _kalk(on: bool) -> void:
	ayakta = on
	_sakla(on)
	oyuncu.sit_view(not on)
	Audio.sfx("wood_creak", -18.0, 1.2 if on else 0.95)
	_yalpa_v += 0.18
	if on:
		denge = 0.0
		_denge_v = 0.0
	else:
		_denge_goster(false)


## Ayakta denge: durgun suda kendiliğinden durur; dalga iter, A/D gövdeyi karşıya verir. Uzun süre bir yana yaslanan düşer.
func _denge_adim(d: float, x: float) -> void:
	_denge_v += (_dalga * 1.1 + x * 1.5 - denge * 1.25 - _denge_v * 0.75 + sin(_t * 1.27) * 0.12 + (denge * 1.6 if absf(denge) > 0.62 else 0.0)) * d
	denge += _denge_v * d
	_koltuk.x = clampf(denge * 0.2, -0.24, 0.24)
	oyuncu.balance_arms(clampf(denge, -1.0, 1.0) if absf(denge) > 0.2 else INF)
	_denge_goster(absf(denge) > 0.4)
	if absf(denge) >= 1.0:
		if dusurur:
			suya_dus(signf(denge))
		else:
			_kalk(false)


func _denge_goster(on: bool) -> void:
	if on and hud:
		if _gosterge == null:
			_gosterge = BalanceMeter.new()
			_gosterge.show_keys = true
			_gosterge.label_text = tr("UI_BALANCE")
			hud.add_child(_gosterge)
		_gosterge.visible = true
		var vp := get_viewport().get_visible_rect().size
		_gosterge.position = Vector2((vp.x - _gosterge.size.x) * 0.5, vp.y * 0.24)      # konuşma kutusunun üstüne binmez (Bölüm 4'teki yeri)
		_gosterge.value = denge
	elif is_instance_valid(_gosterge):
		_gosterge.visible = false
	if not on and is_instance_valid(oyuncu) and not ayakta:
		oyuncu.balance_arms(INF)


# ================================================================ suya düşme ve geri çıkma

## Oyuncu kayıktan suya düşer (yan: -1 sol, 1 sağ)
func suya_dus(yan := 1.0) -> void:
	if not icinde():
		return
	durum = "cikiyor"
	_kavrama_ac(false)
	_bag_birak()
	ayakta = false
	_denge_goster(false)
	_istem("")
	oyuncu.frozen = true
	oyuncu.sit_view(false)
	_sakla(true)
	oyuncu.flail(0.6)
	Audio.sfx("wood_creak", -8.0, 0.9)
	_yalpa_v += 0.9 * yan
	hiz *= 0.4
	var ya := tekne.global_transform.basis.x * yan
	_yuz_p = _yer_konum + Vector3(ya.x, 0, ya.z).normalized() * 2.0
	var h := Vector3(_yuz_p.x, ortam.su_y - 1.25, _yuz_p.z)
	await _sek(func() -> Vector3: return h, 0.55, 0.45)
	if not is_instance_valid(oyuncu):
		return
	Vfx.water_entry(self, h, ortam.su_y, 1.0)
	Audio.sfx("splash", -3.0, 0.85)
	Fx.trauma(0.25)
	if hud:
		hud.wet(3.0)
	oyuncu.su_y = ortam.su_y      # kulaç, köpük, iz: scripts/player/yuzme.gd
	oyuncu.floating = true
	oyuncu.yuzme.esik = 1.75      # burada hızlı yüzüş 1,9 m/sn
	oyuncu.pinned = true
	oyuncu.fall_guard = false
	durum = "suda"
	_dip = 3.0
	_kara_nokta = Vector3.INF
	oyuncu.frozen = false
	_onceki = {"e": true}
	suya_dustu.emit()


func _yuz(d: float, seyrek: bool) -> void:
	var x := 0.0
	var y := 0.0
	var e := false
	if not girdi_disari.is_empty():
		x = float(girdi_disari.get("x", 0.0))
		y = float(girdi_disari.get("y", 0.0))
		e = bool(girdi_disari.get("e", false))
	elif not oyuncu.frozen:
		x = Input.get_axis("move_left", "move_right")
		y = Input.get_axis("move_forward", "move_back")
		e = Input.is_action_pressed("interact")
	var yeni_e := e and not bool(_onceki.get("e", false))
	_onceki = {"e": e}
	var yon := (oyuncu.global_transform.basis * Vector3(x, 0, y)) * Vector3(1, 0, 1)
	var hz := 1.9 if Input.is_action_pressed("sprint") else 1.45
	_yuz_p += (yon.limit_length(1.0) * hz + _akis * 0.5) * d
	# Sığda ayağı yere değer: yüzme biter, dibin üstünde yürür
	oyuncu.global_position = Vector3(_yuz_p.x, ortam.su_y - minf(1.25, _dip), _yuz_p.z)
	if yon.length() > 0.1:
		_yuz_yon = yon.normalized()
	# Kayıkçı düşeni bekler; uzaklaşırsa yanına çeker (iskeleye bağlıysa yerinde kalır)
	if seyrek and kayikci and not bagli and absf(hiz) < 0.2 and _suzme.is_empty() and _yuz_p.distance_to(_yer_konum) > 9.0 and not _zincir_keser(_yer_konum, _yuz_p):
		var yk := _yuz_p.move_toward(_yer_konum, 2.6)
		if ortam.der(yk.x, yk.z) > 0.6 and not _kati_var(_yer_konum, yk, 1.0, 0.0):
			_suz(yk, _yaw, _yuz_p.distance_to(_yer_konum) / 2.0)
	if not seyrek:
		if yeni_e:
			_yuz_e()
		return
	_dip = maxf(0.0, ortam.der(_yuz_p.x, _yuz_p.z))
	oyuncu.floating = _dip > 1.0
	_akis = ortam.akis(_yuz_p) if _dip > 1.0 else Vector3.ZERO
	_kara_nokta = _yuz_kara()
	if _kayiga_uzak() < 1.5:
		_istem("geri_cik")
	elif _yuz_iskele() != Vector3.INF:
		_istem("cik", _musteri_iskelesi())
	elif _kara_nokta != Vector3.INF:
		_istem("kara")
	else:
		_istem("")
	if yeni_e:
		_yuz_e()
	elif _kara_nokta != Vector3.INF and _kara_nokta.y < ortam.su_y + 0.45 and yon.length() > 0.1:
		_sudan_cik(_kara_nokta, "su")      # alçak kıyı: yürüyerek çıkar


func _yuz_e() -> void:
	if _kayiga_uzak() < 1.5:
		kayiga_cik()
	elif _yuz_iskele() != Vector3.INF:
		_sudan_cik(_yuz_iskele(), "su")
	elif _kara_nokta != Vector3.INF:
		_sudan_cik(_kara_nokta, "su")


## Yüzücünün kayığın gövdesine uzaklığı
func _kayiga_uzak() -> float:
	var il := _ileri()
	var v := (_yuz_p - _yer_konum) * Vector3(1, 0, 1)
	return maxf(0.0, (v - il * clampf(v.dot(il), -2.1, 2.1)).length() - YARI_EN * 0.6)


func _yuz_iskele() -> Vector3:
	for ad: String in ortam.iskeleler:
		for y: Dictionary in ortam.iskeleler[ad]:
			var c: Vector3 = y["cikis"]
			if Vector2(c.x - _yuz_p.x, c.z - _yuz_p.z).length() < 2.6:
				return c
	return Vector3.INF


## Küpeşteye tutunup kayığa çıkar; kayık o yana yatar, üstünden su damlar
func kayiga_cik() -> void:
	if durum != "suda":
		return
	durum = "cikiyor"
	_istem("")
	# Düşeni almaya gelen kayık durur; iskeleye yanaşan (sonunda işi olan süzülme) yanaşmasını sürdürür
	if not _suzme.is_empty() and not (_suzme["sonra"] as Callable).is_valid():
		_suzme = {}
	oyuncu.frozen = true
	var yan := signf((_yuz_p - _yer_konum).dot(Vector3(cos(_yaw), 0, -sin(_yaw))))
	if yan == 0.0:
		yan = 1.0
	oyuncu.reach_grab(tekne.to_global(Vector3(yan * 0.8, 0.72, 0.6)))
	Audio.sfx("splash", -9.0, 1.1)
	_yalpa_v += 0.7 * yan
	oyuncu.floating = false
	var k := YOLCU_KOLTUK if kayikci else SUR_KOLTUK
	oyuncu.sit_view(true)
	await _sek(func() -> Vector3: return tekne.to_global(k), 1.15, 0.4)
	if not is_instance_valid(oyuncu):
		return
	oyuncu.release_grab()
	Audio.sfx("wood_creak", -10.0, 1.0)
	_yalpa_v -= 0.5 * yan
	_otur()
	Vfx.drip(oyuncu, 5.0)
	kayiga_cikti.emit()


## Yüzdüğü yönde, bir adım ötede kuru ve boş yer. Dünyanın su kuralı (WorldWalk) suda bırakılanı eski yerine döndürdüğü
## için oyuncu ancak suyun üstündeki yere bırakılır.
func _yuz_kara() -> Vector3:
	var uz := get_world_3d().direct_space_state
	for m: float in [0.7, 1.2]:
		var p := _yuz_p + _yuz_yon * m
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, ortam.su_y + 1.7, p.z), Vector3(p.x, ortam.su_y - 0.05, p.z), ortam.maske, [oyuncu.get_rid(), _govde.get_rid()])
		var h := uz.intersect_ray(q)
		if h.is_empty() or (h["normal"] as Vector3).y < 0.7:
			continue
		var y: Vector3 = h["position"]
		_q_yuz.exclude = [oyuncu.get_rid(), _govde.get_rid()]
		_q_yuz.transform = Transform3D(Basis(), y + Vector3(0, 1.0, 0))
		if uz.intersect_shape(_q_yuz, 1).is_empty():
			return y + Vector3(0, 0.03, 0)
	return Vector3.INF


func _sudan_cik(p: Vector3, ad: String) -> void:
	durum = "cikiyor"
	_istem("")
	oyuncu.frozen = true
	oyuncu.floating = false
	var yuksek := p.y > ortam.su_y - 0.4
	if yuksek:
		oyuncu.reach_grab(p)
	await _sek(func() -> Vector3: return p, 1.0 if yuksek else 0.3, 0.3 if yuksek else 0.0)
	if not is_instance_valid(oyuncu):
		return
	oyuncu.release_grab()
	_birak()
	_kara_yaz(p)
	_bekleyen = ""
	_sakla(false)
	Vfx.water_exit(oyuncu, Callable(), 6.0)
	durum = "bos"
	_kurek_goster(kayikci)
	_govde_ac(true)
	oyuncu.frozen = false
	indi.emit(ad, p)


func _yuz_engel() -> void:
	_q_yuz.exclude = [oyuncu.get_rid(), _govde.get_rid()]
	_q_yuz.transform = Transform3D(Basis(), Vector3(_yuz_p.x, ortam.su_y - 0.3, _yuz_p.z))
	var r := get_world_3d().direct_space_state.get_rest_info(_q_yuz)
	if not r.is_empty() and absf((r["normal"] as Vector3).y) < 0.7:
		var n := ((r["normal"] as Vector3) * Vector3(1, 0, 1)).normalized()
		_yuz_p += n * 0.04
	# Kayığın gövdesinden geçilmez
	var il := _ileri()
	var v := (_yuz_p - _yer_konum) * Vector3(1, 0, 1)
	var dis := v - il * clampf(v.dot(il), -1.9, 1.9)
	if dis.length() < YARI_EN + 0.25 and dis.length() > 0.01:
		_yuz_p += dis.normalized() * minf(0.05, YARI_EN + 0.25 - dis.length())


# ================================================================ devriye

## Devriye kadırgası kurar: yol boyunca (kapalı çizgi) kürekle dolaşır. opt: hiz (2.6), gorus (55 m; gece yarısı), tayfa (true)
static func devriye_kur(parent: Node3D, o: Ortam, yol: Array, opt := {}) -> Node3D:
	var g := SeaBattle.war_galley(parent, Vector3.ZERO, 0.0, false, true)
	g.name = "DevriyeKadirga"
	g.top_level = true
	g.global_position = Vector3((yol[0] as Vector3).x, o.su_y, (yol[0] as Vector3).z)
	if opt.get("tayfa", true):
		SeaBattle.tayfa_kalabalik(g, [g])
	Vfx.wake(g, o.su_y, {"stern": Vector3(0, 0, 9.6), "bow": Vector3(0, 0, -11.5), "width": 3.2, "far": 140.0})
	var dv := {"gemi": g, "yol": yol.duplicate(), "i": 1 % yol.size(), "hiz": float(opt.get("hiz", 2.6)), "v": 0.0, "gorus": float(opt.get("gorus", 55.0)), "suphe": 0.0,
		"hal": "gezi", "t": 0.0, "dur": 0.0, "evre": 0.0, "yaw": 0.0, "kurek": g.get_node_or_null("Kurekler"), "kare": -1, "dalga_t": 0.0}
	if yol.size() > 1:
		var f: Vector3 = (yol[1] as Vector3) - (yol[0] as Vector3)
		dv["yaw"] = atan2(-f.x, -f.z)
	g.global_rotation.y = dv["yaw"]
	o.devriyeler.append(dv)
	return g


## Bölümün kendi gemisi: kayık kuralı onu yalnız izler (dalgası sallar, görür), yerini değiştirmez
static func devriye_ekle(o: Ortam, gemi: Node3D, gorus := 55.0) -> void:
	o.devriyeler.append({"gemi": gemi, "yol": [], "gorus": gorus, "suphe": 0.0, "hal": "gezi", "t": 0.0, "dur": 0.0, "v": 2.5, "kare": -1, "dalga_t": 0.0})


## Oyuncu yakınında gezen devriye varsa bu düğüm uyanık kalır
func _devriye_isi() -> bool:
	if not is_instance_valid(oyuncu):
		return false
	for dv: Dictionary in ortam.devriyeler:
		if is_instance_valid(dv["gemi"]) and not (dv["yol"] as Array).is_empty() and (dv["gemi"] as Node3D).global_position.distance_squared_to(oyuncu.global_position) < 360000.0:
			return true
	return false


## Gemileri karede bir kez tek kayık yürütür: oyuncunun içinde olduğu kayık (yoksa ilk uyanık olan)
func _devriye_adim(d: float, seyrek: bool) -> void:
	if ortam.devriyeler.is_empty() or (durum == "bos" and _baskasi_suruyor()):
		return
	var kare := Engine.get_process_frames()
	for dv: Dictionary in ortam.devriyeler:
		var g: Node3D = dv["gemi"] if is_instance_valid(dv["gemi"]) else null
		if g == null or dv["kare"] == kare:
			continue
		dv["kare"] = kare
		if icinde() or durum == "suda":
			_devriye_bak(dv, g, d, seyrek)
		elif durum == "bos" and dv["hal"] != "gezi":
			dv["hal"] = "gezi"
			dv["suphe"] = 0.0
		if not (dv["yol"] as Array).is_empty():
			_devriye_yuru(dv, g, d)


func _baskasi_suruyor() -> bool:
	for k in get_tree().get_nodes_in_group("kayik_yol"):
		if k != self and k.ortam == ortam and k.durum != "bos":
			return true
	return false


func _devriye_yuru(dv: Dictionary, g: Node3D, d: float) -> void:
	var hd: Vector3 = (dv["yol"] as Array)[dv["i"]]
	var ust: float = dv["hiz"]
	if dv["hal"] in ["geliyor", "yaninda"] and durum != "bos":
		var yan := (g.global_position - _yer_konum) * Vector3(1, 0, 1)
		hd = _yer_konum + yan.normalized() * 20.0      # mahmuzu 15,6 m önünde: kayığa 4 m kala durur
		ust = clampf(g.global_position.distance_to(hd) * 0.35, 0.0, 4.6)
		# Kadırga sığlığa giremez: kayık orada güvendedir; bir süre bekler, vazgeçer
		var on := g.global_position - Vector3(sin(float(dv["yaw"])), 0, cos(float(dv["yaw"]))) * (13.0 + float(dv["v"]) * float(dv["v"]) / 3.0)      # durma yolu payı
		if ust > 0.2 and ortam.der(on.x, on.z) < 1.2:
			ust = 0.0
			dv["v"] = move_toward(float(dv["v"]), 0.0, d * 1.5)
			dv["sig_t"] = float(dv.get("sig_t", 0.0)) + d
			if float(dv["sig_t"]) > 12.0:
				dv["sig_t"] = 0.0
				_devriye_bitir(dv, g, "kacti", 30.0)
	var f := (hd - g.global_position) * Vector3(1, 0, 1)
	if dv["hal"] == "gezi" and f.length() < 9.0:
		dv["i"] = (int(dv["i"]) + 1) % (dv["yol"] as Array).size()
	var v: float = move_toward(float(dv["v"]), ust, d * 0.5)
	dv["v"] = v
	if f.length() > 1.5:
		var fark := wrapf(atan2(-f.x, -f.z) - float(dv["yaw"]), -PI, PI)
		dv["yaw"] = float(dv["yaw"]) + clampf(fark, -0.16, 0.16) * d * clampf(v, 0.3, 1.0)
	var il := -Vector3(sin(float(dv["yaw"])), 0, cos(float(dv["yaw"])))
	var p := g.global_position + il * v * d
	p.y = ortam.su_y + sin(_t * 0.7) * 0.05
	g.global_transform = Transform3D(Basis(Vector3.UP, float(dv["yaw"])) * Basis(Vector3.BACK, sin(_t * 0.6) * 0.012), p)
	# On sekiz kürek tek çizim: iki yanın yönü birer kez hesaplanır, yalnız yerleri ayrı
	var mi: MultiMeshInstance3D = dv["kurek"]
	if mi and is_instance_valid(oyuncu) and oyuncu.global_position.distance_squared_to(p) < 22500.0:
		dv["evre"] = fposmod(float(dv["evre"]) + d * (0.2 + 0.09 * v), 1.0)
		_devriye_kurek(mi.multimesh, float(dv["evre"]), clampf(v, 0.0, 1.0))


static func _devriye_kurek(mm: MultiMesh, ph: float, w: float) -> void:
	var r := 0.0
	var der := 0.0
	if ph < OarGrip.DRIVE:
		r = 0.5 + 0.5 * cos(PI * ph / OarGrip.DRIVE)
		der = 1.0 - smoothstep(OarGrip.DRIVE - 0.06, OarGrip.DRIVE + 0.02, ph)
	else:
		r = 0.5 - 0.5 * cos(PI * (ph - OarGrip.DRIVE) / (1.0 - OarGrip.DRIVE))
		der = smoothstep(0.93, 1.0, ph)
	der *= w
	var sal := lerpf(0.0, lerpf(0.3, -0.42, r), w)            # pala: yakalayışta önde (−z), bitişte arkada
	var in_ := asin((SeaBattle.GALLEY_DECK + 0.45 + lerpf(-0.3, 0.12, der)) / 4.0)
	for s in 2:
		var sx := -1.0 if s == 0 else 1.0
		var x := Vector3(sx * cos(sal) * cos(in_), -sin(in_), sin(sal) * cos(in_))
		var y := (Vector3.UP - x * x.y).normalized()
		y = y.rotated(x, der * PI * 0.5)
		var b := Basis(x, y, x.cross(y))
		for i in 9:
			mm.set_instance_transform(i * 2 + s, Transform3D(b, Vector3(sx * 1.8, SeaBattle.GALLEY_DECK + 0.45, -6.5 + i * 1.5)))


## Devriyenin bakışı: yalnız yasak suda şüphelenir. Yavaş ve sessiz kürek, gece ve uzaklık şüpheyi azaltır.
func _devriye_bak(dv: Dictionary, g: Node3D, d: float, _seyrek_mi: bool) -> void:
	var u := g.global_position.distance_to(_yer_konum)
	# Dümen suyu: yakından geçen kadırga kayığı sallar
	dv["dalga_t"] = float(dv["dalga_t"]) - d
	if u < 24.0 and float(dv["v"]) > 0.8:
		_dalga += sin(_t * 2.4) * 2.6 * (1.0 - u / 24.0)
		if float(dv["dalga_t"]) <= 0.0:
			dv["dalga_t"] = 1.6
			Vfx.water_ring(self, _yer_konum, ortam.su_y, 0.8, 2.6, 1.6, 0.3)
	if dv["hal"] == "gezi":
		dv["t"] = float(dv["t"]) - d      # yalnız bekleme süresi; kaçma süresi ayrı sayılır (kac_t)
	if not ortam.yasak.is_valid():
		dv["hal"] = "gezi"
		return
	if durum == "suda" or float(dv["t"]) > 0.0 and dv["hal"] == "gezi":
		return
	var gorus: float = float(dv["gorus"]) * (0.55 if ortam.gece else 1.0)
	var icerde: bool = ortam.yasak.call(_yer_konum)
	match String(dv["hal"]):
		"gezi":
			var once: float = dv["suphe"]
			if icerde and u < gorus:
				var ses := 0.18 + 0.5 * clampf(absf(hiz) / 4.0, 0.0, 1.0)
				dv["suphe"] = minf(1.0, once + (1.0 - u / gorus) * ses * d)
			else:
				dv["suphe"] = maxf(0.0, once - 0.1 * d)
			if once < 0.35 and float(dv["suphe"]) >= 0.35:
				_uzak_ses("horn", g, -5.0)
				_uyari("gordu")
				devriye.emit("gordu", g)
			if float(dv["suphe"]) >= 1.0:
				dv["hal"] = "geliyor"
				dv["dur"] = 0.0
				dv["kac_t"] = 0.0
				dv["ses_t"] = 7.0
				_uzak_ses("whistle", g, 0.0)
				_uyari("dur")
				devriye.emit("seslendi", g)
		"geliyor":
			if u > gorus * 1.7:
				_devriye_bitir(dv, g, "kacti", 20.0)
				return
			var kaciyor := absf(hiz) >= 0.7
			# Durmayana yeniden seslenir
			dv["ses_t"] = float(dv.get("ses_t", 0.0)) - d
			if kaciyor and float(dv["ses_t"]) <= 0.0:
				dv["ses_t"] = 7.0
				_uzak_ses("whistle", g, 0.0)
				_uyari("dur")
			# Bölümün kendi gemisi (yolsuz) kayığa gelmez: uzaktan sorar, yoksa duran kayık sonsuza dek beklerdi
			if u < 25.0 or (dv["yol"] as Array).is_empty():
				# Duran kayık sorgulanır; yanı başında kaçmayı sürdüren (toplam 7 sn) yakalanır
				if not kaciyor:
					dv["dur"] = float(dv["dur"]) + d
					if float(dv["dur"]) > 1.6:
						_devriye_karar(dv, g)
				else:
					dv["dur"] = 0.0
					dv["kac_t"] = float(dv.get("kac_t", 0.0)) + d
					if float(dv["kac_t"]) > 7.0:
						_devriye_bitir(dv, g, "yakaladi", 60.0)
		"yaninda":      # "don" dendi: yasak sudan çıkana dek yanında gelir
			dv["don_t"] = float(dv.get("don_t", 0.0)) + d
			if not icerde:
				_devriye_bitir(dv, g, "kacti", 30.0)
			elif float(dv["don_t"]) > 45.0:
				_devriye_bitir(dv, g, "yakaladi", 60.0)


## Su üstünde uzaktan duyulan ses. Audio.sfx_at 18 m'de susuyor, devriye ise 55 m'den görüyor: seslenişi oyuncuya ulaşmıyordu
func _uzak_ses(ad: String, dugum: Node3D, db: float) -> void:
	var yol := Audio.SFX_DIR + ad + ".ogg"
	if not dugum.is_inside_tree() or not ResourceLoader.exists(yol):
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = load(yol)
	p.volume_db = db
	p.unit_size = 14.0
	p.max_distance = 160.0
	p.attenuation_filter_cutoff_hz = 20500.0
	p.bus = "SFX"
	dugum.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _devriye_karar(dv: Dictionary, g: Node3D) -> void:
	var k := "gec" if GameState.in_pocket("tezkire") else "don"
	if ortam.karar.is_valid():
		k = str(ortam.karar.call(g))
	match k:
		"gec":
			_devriye_bitir(dv, g, "gec", 90.0)
		"yakala":
			_devriye_bitir(dv, g, "yakaladi", 60.0)
		_:
			dv["hal"] = "yaninda"
			dv["don_t"] = 0.0
			if kayikci:
				_geri_don()
			devriye.emit("don", g)


func _devriye_bitir(dv: Dictionary, g: Node3D, ne: String, bekle: float) -> void:
	dv["hal"] = "gezi"
	dv["suphe"] = 0.0
	dv["t"] = bekle
	if ne == "yakaladi":
		hiz = 0.0
	devriye.emit(ne, g)


# ================================================================ bot, istem, kapanış

func _oto_girdi() -> Dictionary:
	if iskelede != "" and not bagli:
		return {"e": true}
	if bagli:
		if iskelede == _oto:
			_oto = ""
			return {}
		return {"ileri": true}
	if not _suzme.is_empty():
		return {}
	if _oto_yol.is_empty():
		var y := _bos_yer(_oto, _yer_konum)
		if y.is_empty():
			_oto = ""
		elif absf(hiz) < 1.6:
			_yanas(_oto, y)
		return {"sol": true, "sag": true}
	var f := ((_oto_yol[0] as Vector3) - _yer_konum) * Vector3(1, 0, 1)
	if f.length() < (3.0 if _oto_yol.size() == 1 else 5.0):
		_oto_yol.pop_front()
		return {}
	var a := wrapf(atan2(-f.x, -f.z) - _yaw, -PI, PI)
	return {"ileri": absf(a) < 0.9 and (_oto_yol.size() > 1 or f.length() > 8.0 or absf(hiz) < 1.2), "sol": a > 0.14, "sag": a < -0.14}


func _metin(ad: String, ek := "") -> String:
	for k: String in YAZI.get(ad, []):
		var t := GameState.tr_pad(k)
		if t != k:
			return t % tr(ek) if "%s" in t else t
	var s := str(SIMGE.get(ad, ""))
	return s % tr(ek) if "%s" in s else s


## İstem satırı: yalnız kendi yazdığını siler, başkasının istemini ezmez
func _istem(ad: String, ek := "") -> void:
	if not is_instance_valid(hud):
		return
	if ek == "":
		ek = iskelede
	var ayni := ad == _istem_ad and ek == _istem_ek
	if ayni and (ad == "" or hud.prompt_text() != ""):
		return
	if ad == "":
		_istem_ad = ""
		if hud.prompt_text() == _istem_son:
			hud.set_prompt("")
		return
	_istem_ad = ad
	_istem_ek = ek
	hud.set_prompt(_metin(ad, ek))
	_istem_son = hud.prompt_text()


## Kısa uyarı (anahtarı henüz yoksa en yakın yazı ya da simge); uzunluğuna göre durur, sonra yalnız kendi yazdığını siler
func _uyari(ad: String, ek := "") -> void:
	var t := _metin(ad, ek)
	if t == "" or not is_instance_valid(hud):
		return
	hud.set_qte(t)
	get_tree().create_timer(clampf(t.length() * 0.075, 2.6, 6.0)).timeout.connect(func() -> void:
		if is_instance_valid(hud) and hud._qte_ham == t:
			hud.set_qte(""))


func _odak() -> void:
	if durum != "bos" or not is_instance_valid(oyuncu):
		return
	if oyuncu.focus_id == KIMLIK and oyuncu.odak_govde() == _kutu and _yol.is_empty() and _suzme.is_empty() and not _mesgul():
		_istem_ad = ""
		_istem("gec" if kayikci else "bin")
	elif _istem_ad in ["gec", "bin"]:
		_istem("")


func _etkilesim(id: String) -> void:
	if id == KIMLIK and durum == "bos" and oyuncu.odak_govde() == _kutu and _yol.is_empty() and _suzme.is_empty() and not _mesgul():
		bin_()


func _exit_tree() -> void:
	_yer_tut({})
	if durum != "bos":
		_bosalt()
	if is_instance_valid(_gosterge):
		_gosterge.queue_free()
