extends Node3D
## SUR GÖREVİ: surdaki (ve karşısındaki) askerlerin işi. Donuk kalabalık yerine herkes kendi işinde: okçu sadaktan ok çeker,
## gerer, nişan alır, bırakır; ok görünür uçar, karşıda bir şeye değer (toprağa, sipere, kalkana saplanır; biri düşer, yerine yenisi
## koşar); mızraklı aşağı saplar, taşçı taşı kaldırıp atar, merdivenin başındaki iter, kazanın başındaki yağı döker, komutan gösterir.
## Sahibi, 28 Aralık (30o): "elinde okla bekliyorlar böyle, ne atış ne bir şey var, hiç gerçek savaş kaosu yok".
##
##   const SurGorevi := preload("res://scripts/npc/sur_gorevi.gd")
##   var g := SurGorevi.kur(host, [{"yer": Vector3, "yon": rad, "is": "okcu", "taraf": "B", "coat": Color}, …], {ayar})
##   g.it(x)                 # x'teki merdivene en yakın itici işine başlar        g.sus() / g.basla()     # ateş kesilir / sürer
##   g.yakin(p, 14.0)        # yakındaki sağlam kişilerin sıraları                 g.al(i) -> tanım        # kişi gerçek kişiye döner
##
## Nasıl: kişiler kemik dokulu figürle (kum/birlik_figur.gd) çizilir: yüzlercesi birkaç çizim, her biri KENDİ hareketinde, hareketler
## karışarak geçer (poz atlaması yok), uzakta aynı figürün sade ağı. Figür pişene dek (ilk açılış) yerinde Crowd'un donuk kopyası durur;
## 150 m ötesinde yine Crowd'un silueti. Yeni bölüm yalnız yer listesi verir; işler ISLER tablosundadır.

const YOL := "res://scripts/npc/sur_gorevi.gd"
const Figur := preload("res://scripts/kum/birlik_figur.gd")
const Canli := preload("res://scripts/npc/kalabalik_canli.gd")
const Esleme := preload("res://scripts/npc/g_deri_esleme.gd")
const Moloz := preload("res://scripts/level/moloz.gd")

const AYAR := {
	"zemin": Callable(),       # (x, z) -> y dünya; yoksa Assault.ground_y
	"hedefler": Callable(),    # () -> Array[Node3D]: surdakilerin karşıdaki gerçek kişileri (tırmananlar, bekleyenler); çevrelerine atılır
	"dok": Callable(),         # (nereden, nereye): kızgın yağ (WallFight.pour_from); yoksa kazancı dökmez
	"kanat": 0.0,              # ok ucunun yanma payı (gece: 0,15–0,3)
	"menzil": Vector2(16.0, 62.0),
	"on": Vector2(16.0, 46.0), # hedef yokken okun düştüğü uzaklık (m, önüne)
	"yuz_z": INF,              # surun dış yüzü (dünya z): karşıdan gelen ok önüne ya da mazgala saplanır
	"dusen": 0.16,             # bir tarafta aynı anda yerde yatanların payı
	"ses": 42.0,               # yay sesinin duyulduğu uzaklık
}

const ADIM := 0.15              # kişi adımı; aradaki kareleri gölgelendirici doldurur (evre doğrusal akar, hareket aynı görünür)
const ADIM_UZAK := 0.24        # grubun bütün kişileri 24 m'den uzakken
const BASAMAK := [9.0, 26.0, 62.0]
const GECIS := 0.28
const G := 9.8

# Duruşlar: birlik_figur.gd'nin sırası (gövde, sol bacak, sağ bacak, sol diz, sağ diz, sol kol, sağ kol, sol dirsek, sağ dirsek, açıklık, kalça y)
const DUZ := [0.0, 0.0, 0.0, 0.05, 0.05, -0.1, -0.1, -0.2, -0.2, 0.0, 0.0]
const BAK_A := [0.5, 0.12, -0.18, 0.12, 0.2, -1.05, -0.35, -0.55, -0.5, 0.08, 0.0]
const BAK_B := [0.58, 0.12, -0.18, 0.14, 0.22, -1.15, -0.5, -0.45, -0.6, 0.1, 0.0]
const EGIL := [0.98, -0.75, -0.62, 0.95, 0.85, -0.95, -0.95, -0.12, -0.12, -0.08, -0.16]
const GOGUS := [-0.06, -0.12, 0.08, 0.2, 0.12, -1.0, -1.0, -1.55, -1.55, -0.06, -0.02]
const TEPE := [-0.14, 0.12, -0.2, 0.12, 0.2, -2.85, -2.85, -0.4, -0.4, 0.06, 0.0]
const SAVUR := [0.52, 0.2, -0.34, 0.15, 0.3, -1.45, -1.45, -0.08, -0.08, 0.02, -0.03]
const IT_A := [0.2, -0.32, 0.3, 0.4, 0.12, -1.25, -1.25, -0.95, -0.95, -0.02, -0.05]
const IT_B := [0.56, -0.5, 0.52, 0.55, 0.1, -1.72, -1.72, -0.06, -0.06, -0.02, -0.1]
const DOK_A := [0.08, -0.1, 0.12, 0.12, 0.08, -1.45, -1.45, -0.7, -0.7, -0.04, 0.0]
const DOK_B := [0.42, -0.12, 0.2, 0.15, 0.14, -1.62, -1.62, -0.12, -0.12, -0.04, -0.03]
const KAR_A := [0.26, -0.1, 0.12, 0.14, 0.1, -0.95, -1.1, -0.75, -0.7, -0.03, -0.02]
const KAR_B := [0.32, -0.1, 0.12, 0.14, 0.1, -1.25, -0.9, -0.35, -0.95, -0.02, -0.02]
const GOS_A := [0.06, -0.16, 0.14, 0.12, 0.1, -0.35, -1.62, -1.1, -0.06, 0.04, 0.0]
const GOS_B := [0.12, -0.2, 0.18, 0.14, 0.1, -0.5, -1.38, -1.2, -0.04, 0.06, 0.0]
const HAYKIR_A := [-0.12, -0.05, 0.05, 0.1, 0.1, -0.4, -2.75, -0.9, -0.3, 0.14, 0.0]
const HAYKIR_B := [0.04, -0.1, 0.1, 0.15, 0.12, -0.5, -2.2, -1.0, -0.6, 0.1, -0.02]

## Kişiye özel klipler (birlik_figur.gd tarifi); "yalniz": o silahla pişecekler
const KLIP := {
	"bak": {"tur": "poz", "sn": 2.2, "n": 18, "p": [[0.0, DUZ], [0.2, BAK_A], [0.52, BAK_B], [0.8, BAK_A], [1.0, DUZ]]},
	"tas": {"tur": "poz", "sn": 3.1, "n": 32, "p": [[0.0, DUZ], [0.17, EGIL], [0.27, EGIL], [0.42, GOGUS], [0.52, GOGUS], [0.65, TEPE], [0.71, TEPE], [0.78, SAVUR], [0.87, BAK_B], [1.0, DUZ]]},
	"istif": {"tur": "poz", "sn": 3.0, "n": 28, "p": [[0.0, DUZ], [0.18, EGIL], [0.28, EGIL], [0.44, GOGUS], [0.6, GOGUS], [0.76, EGIL], [0.84, EGIL], [1.0, DUZ]]},
	"it": {"tur": "poz", "sn": 1.9, "n": 20, "p": [[0.0, DUZ], [0.16, IT_A], [0.3, IT_B], [0.42, IT_A], [0.62, IT_B], [0.8, IT_B], [1.0, DUZ]]},
	"dok": {"tur": "poz", "sn": 3.6, "n": 32, "p": [[0.0, DUZ], [0.13, EGIL], [0.2, EGIL], [0.34, DOK_A], [0.46, DOK_A], [0.56, DOK_B], [0.82, DOK_B], [0.92, DOK_A], [1.0, DUZ]]},
	"kar": {"tur": "poz", "sn": 2.4, "n": 20, "d": true, "p": [[0.0, KAR_A], [0.5, KAR_B], [1.0, KAR_A]]},
	"goster": {"tur": "poz", "sn": 2.6, "n": 22, "p": [[0.0, DUZ], [0.14, GOS_A], [0.3, GOS_B], [0.42, GOS_A], [0.58, GOS_B], [0.8, GOS_A], [1.0, DUZ]]},
	"haykir": {"tur": "poz", "sn": 1.7, "n": 16, "p": [[0.0, DUZ], [0.2, HAYKIR_A], [0.42, HAYKIR_B], [0.62, HAYKIR_A], [1.0, DUZ]]},
	"asagi": {"tur": "hamle", "sn": 1.05, "n": 18, "h": [[0.0, -0.35], [0.28, -1.0], [0.43, 1.0], [0.53, 0.94], [1.0, -0.35]], "egim": 0.62},
	"egik": {"tur": "hamle", "sn": 1.8, "n": 12, "d": true, "h": [[0.0, -0.35], [0.5, -0.15], [1.0, -0.35]], "egim": 0.5},
}
const ORTAK := ["dur", "comel", "irkil", "yuru", "kos", "kac", "ol_a", "ol_b", "bak", "haykir"]
const SILAH_KLIP := {
	"yay": ["doldur", "nisan", "ates"],
	"mizrak": ["savun", "vur_a", "asagi", "egik"],
	"": ["tas", "istif", "it", "dok", "kar", "goster"],
}

## İşler. silah: figürün elindeki; arm: Crowd kaleminin silahı; adim: sırayla yapılanlar, her biri
##   k klip · sn [az, çok] (verilmezse klip bir kez oynar; döngüsüz klip sonunda bekler) · h hız · p yapılma olasılığı (1)
##   o olay, oa olayın klipteki anı (0..1) · y "h": hedefe döner, yoksa evine · hs: bu adımda hedef seçilir
const ISLER := {
	"okcu": {"silah": "yay", "arm": "bow", "adim": [
		{"k": "dur", "sn": [0.3, 1.5]}, {"k": "doldur", "h": 1.25, "hs": true}, {"k": "nisan", "sn": [1.2, 2.3], "y": "h"}, {"k": "ates", "sn": [0.7, 1.0], "y": "h", "o": "ok", "oa": 0.12},
		{"k": "bak", "p": 0.3}, {"k": "comel", "p": 0.22}]},
	"mizrak": {"silah": "mizrak", "arm": "spear", "adim": [
		{"k": "dur", "sn": [0.5, 2.2]}, {"k": "bak", "p": 0.55}, {"k": "egik", "sn": [0.7, 1.5]}, {"k": "asagi"}, {"k": "asagi", "h": 1.15}, {"k": "asagi", "p": 0.5, "h": 0.9}, {"k": "egik", "sn": [0.4, 1.2]}, {"k": "haykir", "p": 0.2}]},
	"tas": {"silah": "", "arm": "", "adim": [
		{"k": "dur", "sn": [0.4, 2.4]}, {"k": "tas", "o": "tas", "oa": 0.755}, {"k": "bak", "p": 0.45}, {"k": "comel", "p": 0.2}, {"k": "haykir", "p": 0.18}]},
	"itici": {"silah": "", "arm": "", "adim": [
		{"k": "bak"}, {"k": "dur", "sn": [0.4, 1.6]}, {"k": "tas", "o": "tas", "oa": 0.755, "p": 0.5}, {"k": "goster", "p": 0.25}]},
	"dokucu": {"silah": "", "arm": "", "adim": [
		{"k": "dur", "sn": [1.0, 3.5]}, {"k": "bak"}, {"k": "dur", "sn": [4.0, 9.0]}, {"k": "dok", "o": "yag", "oa": 0.55}, {"k": "bak", "p": 0.7}]},
	"kazan": {"silah": "", "arm": "", "adim": [
		{"k": "kar", "sn": [6.0, 12.0]}, {"k": "dur", "sn": [0.8, 2.0]}, {"k": "goster", "p": 0.25}]},
	"istif": {"silah": "", "arm": "", "adim": [                  # taşı yığından alır, döner, ön sıranın ardına koyar
		{"k": "dur", "sn": [0.3, 1.6]}, {"k": "istif", "dy": 2.0}, {"k": "istif", "dy": -2.0, "h": 1.1}, {"k": "haykir", "p": 0.15}]},
	"okcu_siper": {"silah": "yay", "arm": "bow", "adim": [       # siperin ardında: doldururken çömelir, açılıp atar
		{"k": "comel", "p": 0.7}, {"k": "doldur", "h": 1.2, "hs": true}, {"k": "nisan", "sn": [1.0, 2.0], "y": "h"}, {"k": "ates", "sn": [0.6, 0.9], "y": "h", "o": "ok", "oa": 0.12},
		{"k": "dur", "sn": [0.2, 1.2]}]},
	"yedek": {"silah": "mizrak", "arm": "spear", "adim": [
		{"k": "dur", "sn": [1.0, 3.5]}, {"k": "haykir", "p": 0.4}, {"k": "comel", "p": 0.3}, {"k": "egik", "sn": [0.8, 1.8], "p": 0.4}]},
	"komutan": {"silah": "", "arm": "", "adim": [
		{"k": "dur", "sn": [0.8, 2.6]}, {"k": "goster", "o": "bagir", "oa": 0.15}, {"k": "dur", "sn": [0.5, 1.8]}, {"k": "haykir", "p": 0.5, "o": "bagir", "oa": 0.2}]},
	"nobet": {"silah": "mizrak", "arm": "spear", "adim": [
		{"k": "dur", "sn": [2.0, 5.0]}, {"k": "bak", "p": 0.6}, {"k": "egik", "sn": [1.0, 2.4], "p": 0.5}, {"k": "asagi", "p": 0.35}]},
}
## Yan yana gelen iki kişinin işi aynı olmasın: ön sıra bu sırayla dizilir
const SIRA_ON := ["okcu", "tas", "okcu", "mizrak", "okcu", "itici", "mizrak"]
const SIRA_KULE := ["okcu", "tas", "okcu", "mizrak"]


## Bir figürün dört basamaklı çizimi ve sade gölgesi
class Grup:
	var f: Figur.F
	var malz: ShaderMaterial
	var mm: Array[MultiMesh] = []
	var mi: Array[MultiMeshInstance3D] = []
	var no := {}
	var kis: Array = []        # bu figürle çizilenler
	var t := 0.0               # adım saati: gruplar ayrı karelerde yazılır, hepsi aynı kareye yığılmaz
	var ds := 0.1
	var dg := 0.1
	var si := 0
	var a := 1.0               # iki adım arası pay (gölgelendiricideki b_ara)
	var cizildi := false
	var yakin := true
	var son: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]      # basamak basamak çizilen satırlar


class Kisi:
	var i := 0
	var taraf := "B"
	var is_ad := ""
	var adimlar: Array = []
	var ev := Vector3.ZERO
	var ev_yon := 0.0
	var renk := Color.WHITE
	var coat := Color.WHITE
	var model := ""
	var near: MultiMeshInstance3D
	var g: Grup
	var hal := "is"            # is | dikkat | yuru | kac | yerde | yok
	var yer := Vector3.ZERO
	var yon := 0.0
	var sap := 0.0
	var ka := "dur"
	var kb := "dur"
	var fa := 0.0
	var fb := 0.0
	var w := 1.0
	var ha := 0.0              # evre hızı (1/sn)
	var hb := 0.0
	var da := true             # döngü mü
	var db := true
	var adim := -1
	var kal := 0.0
	var olay := ""
	var olay_f := 2.0
	var hedef := Vector3.INF
	var hk: Kisi
	var bak := Vector3.INF     # dikkat: baktığı nokta
	var git := Vector3.INF
	var hiz := 0.0
	var sira_disi := ""        # it(): sıradaki iş bununla kesilir
	var yerde_t := 0.0
	var can := 1
	var gor := Callable()      # verildiyse: kişi yalnız bu doğruyken görülebilir (surun ardı); değilken ne adım atar ne çizilir
	var cekildi := false       # yanına gelen oyuncuya, dövüşene yer açtı: o gidince işinin başına döner
	var vekil := false         # gerçek kişinin uzaktaki yerine geçer (WallGuard): yerini o yönetir
	var satir := PackedFloat32Array()
	var bas := 0               # çizildiği basamak ve oradaki sırası (-1: şu an çizilmiyor)
	var no := -1


var ayar := {}
var kisiler: Array[Kisi] = []
var hazir := false                 # bütün figürler çizime girdi
var _tar := {"B": [], "O": []}
var _gruplar := {}
var _nearler: Array = []           # [yakın ağ, çiziliyor mu]
var _ham: Array = []
var _rng := RandomNumberGenerator.new()
var _kume_t := 0.0
var _acik := {}                    # donuk küme → 150 m içinde mi
var _gor := {}                     # gor işlevi → son yanıt
var _yanan: Array = []             # saplı yanan oklar [dönüşüm, kalan sn]
var _saat := 0.0
var _sustu := false
var _yerde := {"B": 0, "O": 0}
var _oklar: Array = []             # [a, v, t, sn, hedef kişi, taraf, yanar, son yer]
var _sapli := 0                    # saplı duran ok sayısı
var _sap_i := 0
var _ok_mm: MultiMesh
var _sapli_mm: MultiMesh
var _alev_mm: MultiMesh
var _tas_mm: MultiMesh
var _tasiyan := {}                 # elinde taş/kova olabilen kişiler (_klip ekler)
var _taslar: Array = []            # [yer, hız, dönüş, taban y]
var _kova_mm: MultiMesh
var _ses_t := {}
var block_pts := PackedVector3Array()
var _blok_t := 0.0
var _oyuncu: Node3D
var _engel := PackedVector3Array()      # oyuncu ve yakınındaki düellocular: figürler onların içinden geçmez
var _hedef_t := -9.0
var _hedef_k: Array = []
const ELDE := {"tas": [0.2, 0.755], "istif": [0.2, 0.82], "dok": [0.15, 0.97]}      # elinde bir şey olduğu klip payı
const OK_EN := 72
const SAPLI_EN := 170
const TAS_EN := 28


static func kur(host: Node3D, p_kisiler: Array, opts := {}) -> Node3D:
	var g: Node3D = (load(YOL) as GDScript).new()
	g.name = "SurGorevi"
	g.ayar = AYAR.merged(opts, true)
	g._ham = p_kisiler
	host.add_child(g)
	return g


## Ön sıranın işleri: n kişi, yan yana aynı iş yok
static func sirala(n: int, dizi: Array = SIRA_ON, bas := 0) -> Array:
	var o := []
	for i in n:
		o.append(dizi[(i + bas) % dizi.size()])
	return o


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	add_to_group("sur_gorevi")
	add_to_group("crowd_block")
	set_meta("no_bake", true)
	_rng.seed = 145329 + _ham.size()
	_mesh_kur()
	_ekle()
	_ses_isit()      # yüklemenin geri kalanı sürerken iş parçacığında okunur
	_hazirla.call_deferred()      # aynı karede eklenen vekiller de girsin


func _ekle() -> void:
	var host := get_parent() as Node3D
	var items: Array = []
	for d: Dictionary in _ham:
		var k := Kisi.new()
		k.i = kisiler.size()
		k.taraf = str(d.get("taraf", "B"))
		k.is_ad = str(d["is"])
		k.adimlar = ISLER[k.is_ad]["adim"]
		k.coat = d.get("coat", Color("5a6a7a"))
		var x := Transform3D(Basis(Vector3.UP, float(d.get("yon", 0.0))), d["yer"])
		var gx := host.global_transform * x
		k.gor = d.get("gor", Callable())
		k.ev = gx.origin
		k.ev_yon = atan2(gx.basis.z.x, gx.basis.z.z)
		k.yer = k.ev
		k.yon = k.ev_yon
		k.renk = Esleme.TONLAR[Esleme.ton(hash(k.coat.to_html()))]
		k.adim = _rng.randi() % k.adimlar.size() - 1
		k.kal = _rng.randf_range(0.0, 1.6)
		k.fa = _rng.randf()
		k.satir.resize(20)
		k.satir[15] = 1.0
		k.satir[11] = clampf(_rng.randf_range(0.1, 0.9), 0.0, 0.99)
		_satir_bas(k)
		kisiler.append(k)
		(_tar[k.taraf] as Array).append(k)
		var spec := {"side": k.taraf, "coat": k.coat, "arm": ISLER[k.is_ad]["arm"], "pose": ""}
		if k.taraf == "O":
			spec["hat"] = str(d.get("hat", "bork"))
		items.append([x, spec])
	_ham = []
	# Figür pişene dek donuk kopya; 150 m ötesinde hep siluet (Crowd'un kendi geçişi)
	for m in Crowd.place(host, items, true, false, null, "saf"):
		var mmi := m as MultiMeshInstance3D
		if mmi == null or not mmi.has_meta("crowd_spec"):
			continue
		mmi.set_meta("no_vary", true)      # canlı çizimi burası yapar (KalabalikCanli karışmaz)
		_nearler.append([mmi, true])
		var ad := str(mmi.multimesh.mesh.get_meta("gderi", ""))
		for j in mmi.multimesh.instance_count:
			var o := host.global_transform * mmi.multimesh.get_instance_transform(j).origin
			for k in kisiler:
				if k.near == null and k.yer.distance_squared_to(o) < 0.0004:
					k.near = mmi
					k.model = ad
					break


func _tanim(model: String, silah: String) -> Dictionary:
	var ad: Array = ORTAK + (SILAH_KLIP[silah] as Array)
	var kl := {}
	for a: String in ad:
		if KLIP.has(a):
			kl[a] = KLIP[a]
	return {"model": model, "silah": silah, "yalniz": ad, "klip": kl, "kisi": {"coat": Canli._duz_renk()}}


## Figürler sırayla, kareleri bölerek pişer; hazır olanın donuk kopyası çizimden kalkar
func _hazirla() -> void:
	var sira := {}
	for k in kisiler:
		if (k.near == null and not k.vekil) or k.model == "":
			continue
		var sl := str(ISLER[k.is_ad]["silah"])
		var a := k.model + "|" + sl
		if not sira.has(a):
			sira[a] = [_tanim(k.model, sl), []]
		(sira[a][1] as Array).append(k)
	var t0 := Time.get_ticks_usec()
	for a: String in sira:
		var t: Dictionary = sira[a][0]
		if not Figur.pay0 and not get_tree().paused:
			Figur.pay_en = Figur.PAY_US * 2
		await Figur.hazirla(t)
		Figur.pay_en = 40000
		if not is_inside_tree():
			return
		var f = Figur.al(t)
		if f == null or f.malz == null:
			continue
		var g := _grup(f)
		_gruplar[a] = g
		for k: Kisi in sira[a][1]:
			k.g = g
			_klip(k, "dur", 1.0, 0.0)
			k.fa = _rng.randf()
			_satir_bas(k)
			g.kis.append(k)
		g.t = fposmod(_gruplar.size() * 0.37, 1.0) * ADIM
		if LoadingScreen.current == null or Time.get_ticks_usec() - t0 > 60000:      # perde açıkken hepsi bir arada: oyunun ilk saniyelerine iş kalmaz
			await get_tree().process_frame
			t0 = Time.get_ticks_usec()
	hazir = true


## Savaşın sesleri arka planda okunur: her çeşidin ilk çalınışı diskten okunuyor, dövüşün ortasında kare 5-10 ms uzuyordu
const SESLER := ["yay", "ok_yer", "ok_tahta", "savur", "tas", "bagir", "zorlan", "nara", "kilic_cek", "kalkan_darbe", "iska"]
var _sesler: Array = []

func _ses_isit() -> void:
	var tablo := preload("res://scripts/ses/efekt_tablo.gd")
	var yol := {}
	for ad: String in SESLER:
		var aile := str(tablo.coz(ad)[0])
		for q: String in [aile] + (tablo.UZAK.get(aile, []) as Array).map(func(u: Array) -> String: return str(u[1])):
			var tek := Audio.SFX_DIR + q + ".ogg"
			if ResourceLoader.exists(tek):
				yol[tek] = true
				continue
			var n := 1
			while ResourceLoader.exists(Audio.SFX_DIR + "%s_%d.ogg" % [q, n]):
				yol[Audio.SFX_DIR + "%s_%d.ogg" % [q, n]] = true
				n += 1
	for y: String in yol:
		ResourceLoader.load_threaded_request(y)
	for y: String in yol:
		while is_inside_tree() and ResourceLoader.load_threaded_get_status(y) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		if not is_inside_tree():
			return
		_sesler.append(ResourceLoader.load_threaded_get(y))


func _grup(f: Figur.F) -> Grup:
	var g := Grup.new()
	g.f = f
	g.malz = f.malz.duplicate() as ShaderMaterial
	if f.malz.next_pass is ShaderMaterial:
		g.malz.next_pass = f.malz.next_pass.duplicate() as ShaderMaterial
	# 0–3: dört ayrıntı basamağı; 4–5: ilk ikisinin gölgesi (26 m'ye dek), bir basamak sade ağdan
	for l in 6:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_colors = true
		m.use_custom_data = true
		m.mesh = f.aglar[l if l < 4 else l - 3]
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = m
		mi.material_override = g.malz
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if l < 4 else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		mi.set_meta("no_walk", true)
		mi.visible = false
		add_child(mi)
		g.mm.append(m)
		g.mi.append(mi)
	g.no = f.klip_no
	return g


# ------------------------------------------------------------------ döngü

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_saat += dt
	_mermi_adim(dt)
	if _gruplar.is_empty():
		return
	_kume_t -= dt
	if _kume_t <= 0.0:
		_kume_t = 0.25
		_kume_adim()
	var cam := get_viewport().get_camera_3d()
	var kp := cam.global_position if cam else Vector3.ZERO
	# Kişilerin adımı kareler arasına yayılır; her grup kendi saatiyle, kendi karesinde yazılır
	for g: Grup in _gruplar.values():
		g.t += dt
		var n := g.kis.size()
		var son := mini(n, ceili(n * g.t / g.ds))
		while g.si < son:
			var k: Kisi = g.kis[g.si]
			if k.gor.is_null() or bool(_gor.get(k.gor, true)) or not k.hal in ["is", "dikkat"]:
				_kisi_adim(k)
			g.si += 1
		if g.t >= g.ds:
			_yayinla(g, kp)
			g.si = 0
			g.t = minf(g.t - g.ds, ADIM * 0.5)
			g.dg = g.ds
			g.ds = clampf(dt * 1.01, ADIM if g.yakin else ADIM_UZAK, 0.34)
		g.a = clampf(g.t / g.dg, 0.0, 1.0)
		if not g.cizildi:
			continue
		RenderingServer.material_set_param(g.malz.get_rid(), "b_ara", g.a)
		if g.malz.next_pass:
			RenderingServer.material_set_param(g.malz.next_pass.get_rid(), "b_ara", g.a)
	_elde_ciz()
	_blok_t -= dt
	if _blok_t <= 0.0:
		_blok_t = 0.2
		_blok()


## Oyuncunun yanındakiler kişi gibi yumuşak iter (Player._separate_from_persons). Figür de yer açar: işinin başındaki, oyuncunun ya da
## dövüşenin dibinde kaldıysa bir adım yana çekilir, o gidince döner (ekranı zırh kaplıyor, gövdeler iç içe geçiyordu)
func _blok() -> void:
	block_pts.clear()
	_engel.clear()
	if not is_instance_valid(_oyuncu):
		_oyuncu = get_tree().get_first_node_in_group("player") as Node3D
		if _oyuncu == null:
			return
	var o := _oyuncu.global_position
	_engel.append(o)
	for n in get_tree().get_nodes_in_group("duellolar"):
		var d := n as Node3D
		if d != null and d.visible and absf(d.global_position.x - o.x) < 14.0 and absf(d.global_position.z - o.z) < 14.0 and bool(d.call("alive")):
			_engel.append(d.global_position)
	for k in kisiler:
		if k.hal == "yok" or k.hal == "yerde" or absf(k.yer.x - o.x) > 14.0 or absf(k.yer.z - o.z) > 14.0:
			if k.cekildi and k.hal in ["is", "dikkat"]:
				_eve(k)
			continue
		if absf(k.yer.x - o.x) < 5.0 and absf(k.yer.z - o.z) < 5.0:
			block_pts.append(k.yer)
		if k.g == null or not k.hal in ["is", "dikkat"]:
			continue
		if k.cekildi:
			if _engele(k.ev, 1.7) == Vector3.INF:
				_eve(k)
			continue
		var e := _engele(k.yer, 0.85)
		if e != Vector3.INF:
			_cekil(k, e, 1.35)


## p'ye r'den yakın, aynı kattaki engel (yoksa INF)
func _engele(p: Vector3, r: float) -> Vector3:
	for e in _engel:
		if absf(e.y - p.y) < 1.3 and Vector2(e.x - p.x, e.z - p.z).length() < r:
			return e
	return Vector3.INF


func _eve(k: Kisi) -> void:
	k.cekildi = false
	if k.yer.distance_to(k.ev) < 0.2:
		return
	k.hal = "dikkat"
	k.bak = Vector3.INF
	git(k.i, k.ev, 1.7)


## e'den en az r uzağa, sıra boyunca yana; başkasının ve katının içine değil
func _cekil(k: Kisi, e: Vector3, r: float) -> void:
	var boy := Vector3(cos(k.ev_yon), 0, -sin(k.ev_yon))
	var s := 1.0 if (k.yer - e).dot(boy) >= 0.0 else -1.0
	for q: Array in [[s, 0.0], [s, -0.7], [-s, 0.0], [-s, -0.7]]:
		var h := e + boy * float(q[0]) * r + (k.yer - e) * 0.3 + _on(k.ev_yon) * float(q[1])
		h.y = k.yer.y
		if (_engele(h, r * 0.75) != Vector3.INF) or Unclip.in_solid(self, h, 0.2):
			continue
		var dolu := false
		for m in kisiler:
			if m != k and m.hal != "yok" and absf(m.yer.x - h.x) < 0.6 and absf(m.yer.z - h.z) < 0.6 and absf(m.yer.y - h.y) < 1.5:
				dolu = true
				break
		if dolu:
			continue
		var isi := k.hal == "is"
		git(k.i, h, 2.1)
		k.cekildi = isi
		return


## c'nin r çevresi boşalır (merdivenden çıkan ineceği yer, surdan atılanın çevresi)
func yer_ac(c: Vector3, r: float) -> void:
	for k in kisiler:
		if k.g != null and k.hal in ["is", "dikkat"] and absf(k.yer.y - c.y) < 1.6 and Vector2(k.yer.x - c.x, k.yer.z - c.z).length() < r:
			_cekil(k, c, r + 0.3)


func _satir_bas(k: Kisi) -> void:
	var s := k.satir
	s[0] = k.yer.x
	s[1] = k.yer.x
	s[2] = k.yer.z
	s[3] = k.yer.z
	s[4] = k.yer.y
	s[5] = k.yer.y
	s[6] = k.yon
	s[7] = k.yon
	s[12] = k.renk.r
	s[13] = k.renk.g
	s[14] = k.renk.b
	s[18] = 1.0
	s[19] = 1.0
	k.satir = s


## Yeni harekete karışarak geçer
func _klip(k: Kisi, ad: String, h := 1.0, gecis := GECIS) -> void:
	var q: Array = k.g.f.klip[ad]
	if k.ka == ad and k.da:
		k.ha = h / maxf(float(q[3]), 0.05)
		return
	if gecis > 0.0 and k.w > 0.45:      # geçişin ortasında yeniden geçerse eski baskın hareket kalır
		k.kb = k.ka
		k.fb = k.fa
		k.hb = k.ha
		k.db = k.da
	k.ka = ad
	if ad in ELDE:
		_tasiyan[k] = true
	k.fa = 0.0
	k.da = bool(q[2])
	k.ha = h / maxf(float(q[3]), 0.05)
	k.w = 0.0 if gecis > 0.0 else 1.0


func _kisi_adim(k: Kisi) -> void:
	if k.g == null:
		return
	var dt := k.g.ds
	var s := k.satir
	s[0] = s[1]
	s[2] = s[3]
	s[4] = s[5]
	s[6] = s[7]
	var fa0 := k.fa
	var fb0 := k.fb
	var w0 := k.w
	var ka0 := k.ka
	var kb0 := k.kb
	var ist := k.ev_yon + k.sap
	match k.hal:
		"is":
			k.kal -= dt
			if k.kal <= 0.0:
				_siradaki(k)
			var ad: Dictionary = k.adimlar[k.adim] if k.adim >= 0 else {}
			if str(ad.get("y", "")) == "h" and k.hedef != Vector3.INF:
				ist = atan2(k.hedef.x - k.yer.x, k.hedef.z - k.yer.z)
			elif ad.has("dy") and k.fa > 0.3 and k.fa < 0.9:
				ist = k.yon + clampf(angle_difference(k.yon, k.ev_yon + float(ad["dy"])), -2.6 * dt, 2.6 * dt)
		"dikkat":
			if k.bak != Vector3.INF:
				ist = atan2(k.bak.x - k.yer.x, k.bak.z - k.yer.z)
			if not k.da and k.fa >= 1.0:      # haykırdı, irkildi: son karede donmaz
				_klip(k, "dur")
		"yuru", "kac":
			ist = _yuru_adim(k, dt)
		"yerde":
			_yerde_adim(k, dt)
			ist = k.yon
		"yok":
			if k.yerde_t > 0.0:          # kaçan: ortalık yatışınca, görülmediği an yerine döner
				k.yerde_t -= dt
				if k.yerde_t <= 0.0:
					if gorulmez(k.i) and (not is_instance_valid(_oyuncu) or _oyuncu.global_position.distance_to(k.ev) > 14.0):
						geri(k.i)
					else:
						k.yerde_t = 3.0
			return
	k.yon += clampf(angle_difference(k.yon, ist), -5.5 * dt, 5.5 * dt)
	# Evreler
	if k.ka != ka0 or k.kb != kb0:
		fa0 = k.fa
		fb0 = k.fb
		w0 = k.w
	k.fa += k.ha * dt
	k.fb += k.hb * dt
	if not k.da:
		k.fa = minf(k.fa, 1.0)
	if not k.db:
		k.fb = minf(k.fb, 1.0)
	k.w = minf(1.0, k.w + dt / GECIS)
	if k.olay != "" and k.fa >= k.olay_f:
		var o := k.olay
		k.olay = ""
		_olay(k, o)
	s[1] = k.yer.x
	s[3] = k.yer.z
	s[5] = k.yer.y
	s[7] = k.yon
	s[8] = float(k.g.no.get(k.ka, 0))
	s[9] = fa0
	s[10] = k.fa
	s[11] = float(k.g.no.get(k.kb, 0)) + fposmod(s[11], 1.0)
	s[16] = fb0
	s[17] = k.fb
	s[18] = w0
	s[19] = k.w
	if k.da and k.fa > 64.0:
		k.fa -= 64.0
	if k.db and k.fb > 64.0:
		k.fb -= 64.0
	k.satir = s


func _siradaki(k: Kisi) -> void:
	if k.sira_disi != "":
		var kl := k.sira_disi
		k.sira_disi = ""
		_klip(k, kl)
		k.kal = float(k.g.f.klip[kl][3])
		k.olay = ""
		return
	for _d in k.adimlar.size() + 1:
		k.adim = (k.adim + 1) % k.adimlar.size()
		var a: Dictionary = k.adimlar[k.adim]
		if a.has("p") and _rng.randf() > float(a["p"]):
			continue
		var kl := str(a["k"])
		if _sustu and str(a.get("o", "")) in ["ok", "tas", "yag"] or _sustu and kl in ["doldur", "nisan", "asagi"]:
			kl = "dur"
			a = {"k": "dur", "sn": [1.0, 3.0]}
		var h := float(a.get("h", 1.0)) * _rng.randf_range(0.92, 1.08)
		if a.get("hs", false):
			_hedef_sec(k)
		k.sap = _rng.randf_range(-0.22, 0.22) if kl == "dur" else 0.0
		_klip(k, kl, h)
		var sn := float(k.g.f.klip[kl][3]) / h
		if a.has("sn"):
			sn = _rng.randf_range(float(a["sn"][0]), float(a["sn"][1]))
		k.kal = sn
		k.olay = str(a.get("o", ""))
		k.olay_f = float(a.get("oa", 0.5))
		return


func _yuru_adim(k: Kisi, dt: float) -> float:
	var d := k.git - k.yer
	var u := Vector2(d.x, d.z).length()
	if u < maxf(k.hiz * dt, 0.12):
		k.yer = Vector3(k.git.x, k.yer.y, k.git.z)
		if k.hal == "kac":
			k.hal = "yok"
			k.yerde_t = 30.0
			return k.yon
		if k.bak != Vector3.INF:
			k.hal = "dikkat"
			_klip(k, _hazir(k))
		else:
			k.hal = "is"
			k.kal = 0.0
		return k.yon
	var y := Vector3(d.x, 0, d.z) / u
	var n := k.yer + y * k.hiz * dt
	var e := _engele(n, 0.85) if not _engel.is_empty() else Vector3.INF
	if e != Vector3.INF and Vector2(n.x - e.x, n.z - e.z).length() < Vector2(k.yer.x - e.x, k.yer.z - e.z).length() + 0.02:
		if u < 1.1 and k.hal != "kac":      # varacağı yer dolu: burada kalır
			k.git = Vector3(k.yer.x, k.git.y, k.yer.z)
			return k.yon
		var r := Vector3(k.yer.x - e.x, 0, k.yer.z - e.z).normalized()
		var tg := r.cross(Vector3.UP)
		if tg.dot(y) < (0.0 if absf(tg.dot(y)) > 0.05 else (-1.0 if k.i % 2 == 0 else 1.0)):
			tg = -tg
		n = e + (r * 0.88 + tg * k.hiz * dt).normalized() * 0.88
		y = tg
	k.yer = Vector3(n.x, k.yer.y, n.z)
	if absf(d.y) > 0.02:
		k.yer.y = move_toward(k.yer.y, k.git.y, absf(d.y) / u * k.hiz * dt)
	return atan2(y.x, y.z)


## Vurulan yere serilir, bir süre yatar; görülmediği anda kalkar gider, yerine arkadan yenisi koşar
func _yerde_adim(k: Kisi, dt: float) -> void:
	k.yerde_t -= dt
	if k.yerde_t > 0.0:
		return
	var cam := get_viewport().get_camera_3d()
	if not NightArmy._gorulmez(cam, k.yer) or not NightArmy._gorulmez(cam, k.ev) or _engele(k.ev, 2.5) != Vector3.INF:      # sırtı dönük oyuncunun içine kalkmaz
		k.yerde_t = 2.0
		return
	_yerde[k.taraf] -= 1
	k.can = 1
	k.yer = k.ev
	k.yon = k.ev_yon
	_klip(k, "dur", 1.0, 0.0)
	_satir_bas(k)
	k.hal = "is"
	k.kal = _rng.randf_range(0.5, 2.0)


## Saniyede dört kez: 150 m sınırı (Crowd'un siluetine geçiş küme küme), surun ardı görülebilir mi
func _kume_adim() -> void:
	var cam := get_viewport().get_camera_3d()
	var kp := cam.global_position if cam else Vector3.ZERO
	for q: Array in _nearler:
		if is_instance_valid(q[0]):
			_acik[q[0]] = Crowd.yakin_cizilir(q[0], kp)
	for k in kisiler:
		if not k.gor.is_null():
			_gor[k.gor] = null
	for f: Callable in _gor.keys():
		_gor[f] = bool(f.call())


func _yayinla(g: Grup, kp: Vector3) -> void:
	var b: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var az: Array[Vector3] = [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]
	var cok: Array[Vector3] = [-Vector3.INF, -Vector3.INF, -Vector3.INF, -Vector3.INF]
	var yk := false
	for k: Kisi in g.kis:
		k.no = -1
		if k.hal == "yok" or not _acik.get(k.near, true) or not (k.gor.is_null() or bool(_gor.get(k.gor, true))):
			continue
		var d := kp.distance_to(k.yer)
		var l := 0 if d < BASAMAK[0] else 1 if d < BASAMAK[1] else 2 if d < BASAMAK[2] else 3
		yk = yk or d < 24.0
		k.bas = l
		k.no = b[l].size() / 20
		b[l].append_array(k.satir)
		az[l] = az[l].min(k.yer)
		cok[l] = cok[l].max(k.yer)
	g.cizildi = false
	g.yakin = yk
	for l in 6:
		var kl := l if l < 4 else l - 4
		var n := b[kl].size() / 20
		var mi := g.mi[l]
		if mi.visible != (n > 0):
			mi.visible = n > 0
		if n == 0:
			continue
		g.cizildi = true
		# Yer dörder dörder ayrılır: kişi basamak değiştirdikçe ekran kartındaki alan yeniden kurulmasın
		var m := g.mm[l]
		var en := maxi(m.instance_count, ceili(n / 4.0) * 4)
		if m.instance_count != en:
			m.instance_count = en
		if b[kl].size() != en * 20:
			b[kl].resize(en * 20)
		m.custom_aabb = AABB(az[kl] - Vector3(2.0, 0.8, 2.0), cok[kl] - az[kl] + Vector3(4.0, 4.4, 4.0))
		m.buffer = b[kl]
		m.visible_instance_count = n
	g.son = b
	for q: Array in _nearler:      # figürü çizilen kümenin donuk kopyası çizimden kalkar
		if q[1] and is_instance_valid(q[0]) and g.kis.any(func(k: Kisi) -> bool: return k.near == q[0]):
			q[1] = false
			RenderingServer.instance_set_visible((q[0] as MultiMeshInstance3D).get_instance(), false)


# ------------------------------------------------------------------ olaylar

func _olay(k: Kisi, ad: String) -> void:
	match ad:
		"ok":
			_ok_at(k)
		"tas":
			_tas_at(k)
		"yag":
			var f: Callable = ayar["dok"]
			if f.is_valid() and _gorunur(k.yer, 45.0):
				var on := _on(k.yon)
				var a := k.yer + on * 1.5 + Vector3(0, 1.0, 0)
				var b := k.yer + on * 2.6
				b.y = _zemin(b)
				f.call(a, b)
		"bagir":
			_ses("bagir" if _rng.randf() < 0.6 else "zorlan", k.yer + Vector3(0, 1.6, 0), -3.0, 7.0, 38.0, _rng.randf_range(0.94, 1.06))


static func _on(y: float) -> Vector3:
	return Vector3(sin(y), 0, cos(y))


func _zemin(p: Vector3) -> float:
	var f: Callable = ayar["zemin"]
	return float(f.call(p.x, p.z)) if f.is_valid() else Assault.ground_y(p.x, p.z)


func _gorunur(p: Vector3, en: float) -> bool:
	var c := get_viewport().get_camera_3d()
	return c != null and c.global_position.distance_to(p) < en


## ad başına en sık ara (sn): elli okçunun yayı üst üste binmesin
func _ses(ad: String, p: Vector3, db: float, ara: float, uzak: float, perde := 1.0) -> void:
	if not _gorunur(p, uzak) or _saat - float(_ses_t.get(ad, -99.0)) < ara:
		return
	_ses_t[ad] = _saat
	Audio.sfx_at(ad, p, db, perde, 9.0, uzak + 12.0)


## Hedef: karşı taraftan biri, duvarın dibindeki gerçek kişiler ya da önündeki yer. Menzil ve bakış açısı içinde.
func _hedef_sec(k: Kisi) -> void:
	k.hk = null
	k.hedef = Vector3.INF
	var mz: Vector2 = ayar["menzil"]
	var on := _on(k.ev_yon)
	var karsi: Array = _tar["O" if k.taraf == "B" else "B"]
	if not karsi.is_empty() and _rng.randf() < 0.72:
		for _d in 7:
			var h: Kisi = karsi[_rng.randi() % karsi.size()]
			if h.hal == "yok" or h.hal == "yerde":
				continue
			var d := h.yer - k.yer
			d.y = 0.0
			var u := d.length()
			if u < mz.x or u > mz.y or d.dot(on) / u < 0.72:
				continue
			k.hk = h
			var a := _rng.randf() * TAU
			k.hedef = h.yer + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.4, 1.9)
			return
	var f: Callable = ayar["hedefler"]
	if k.taraf == "B" and f.is_valid() and _rng.randf() < 0.55:
		if _saat - _hedef_t > 1.5:
			_hedef_t = _saat
			_hedef_k = f.call()
		for _d in 4:
			if _hedef_k.is_empty():
				break
			var n = _hedef_k[_rng.randi() % _hedef_k.size()]
			if not is_instance_valid(n) or not (n as Node3D).is_inside_tree():
				continue
			var d := (n as Node3D).global_position - k.yer
			d.y = 0.0
			if d.length() < 9.0 or d.length() > mz.y or d.normalized().dot(on) < 0.6:
				continue
			k.hedef = (n as Node3D).global_position + Vector3(_rng.randf_range(-1.6, 1.6), 0, _rng.randf_range(-0.4, 1.8))
			k.hedef.y = _zemin(k.hedef)
			return
	var u: Vector2 = ayar["on"]
	k.hedef = k.yer + (on + on.cross(Vector3.UP) * _rng.randf_range(-0.3, 0.3)) * _rng.randf_range(u.x, u.y)
	k.hedef.y = _zemin(k.hedef)


func _ok_at(k: Kisi) -> void:
	if k.hedef == Vector3.INF or _oklar.size() >= OK_EN:
		return
	var el := k.yer + Basis(Vector3.UP, k.yon) * Vector3(0.05, 1.42, 0.62)
	var son := k.hedef
	var hk := k.hk
	if k.taraf == "O" and float(ayar["yuz_z"]) != INF:
		# Aşağıdan: çoğu mazgal taşına ve korkuluğa saplanır, kimi aşıp yolun üstüne düşer
		var r := _rng.randf()
		if r < 0.55:
			son = Vector3(k.hedef.x, k.hedef.y + _rng.randf_range(-1.6, 1.15), float(ayar["yuz_z"]) + 0.02)
			hk = null
		elif r < 0.8:
			son.y = k.hedef.y + _rng.randf_range(0.0, 0.04)
		else:
			son.y = k.hedef.y + 1.1
	elif hk != null and _rng.randf() < 0.3:
		son = hk.yer + Vector3(_rng.randf_range(-0.2, 0.2), 1.0, _rng.randf_range(-0.2, 0.2))
	var sn := clampf(el.distance_to(son) / 31.0, 0.35, 2.4)
	var v := (son - el) / sn
	v.y += 0.5 * G * sn
	_oklar.append([el, v, 0.0, sn, hk, k.taraf, _rng.randf() < float(ayar["kanat"]), son])
	_ses("yay", el, -5.0, 0.09, float(ayar["ses"]), _rng.randf_range(0.96, 1.12))


func _tas_at(k: Kisi) -> void:
	if _taslar.size() >= TAS_EN:
		return
	var on := _on(k.yon)
	var a := k.yer + on * 0.95 + Vector3(0, 1.75, 0)
	var son := k.yer + on * _rng.randf_range(2.2, 4.0) + on.cross(Vector3.UP) * _rng.randf_range(-0.7, 0.7)
	son.y = _zemin(son)
	var vy := 0.6
	var h := a.y - son.y
	var sn := (vy + sqrt(vy * vy + 2.0 * G * maxf(h, 0.2))) / G
	var v := (son - a) / sn
	v.y = vy
	_taslar.append([a, v, _rng.randf() * TAU, son.y])
	_ses("savur", a, -9.0, 0.3, 22.0)


# ------------------------------------------------------------------ oklar, taşlar, eldekiler (tek çizim)

func _mesh_kur() -> void:
	_ok_mm = _mm(Assault.arrow_mesh(), Crowd.material(), OK_EN)
	_sapli_mm = _mm(Assault.arrow_mesh(), Crowd.material(), SAPLI_EN)
	_alev_mm = _mm(Vfx.koz(0.09, Color(1.0, 0.55, 0.18), 2.2), null, 48)
	_tas_mm = _mm(Moloz.kiriklar()[0], Moloz.kirik_mat(), TAS_EN + 16, true)
	_kova_mm = _mm(Props.fici_ag(0.17, 0.3, Color("5a4630")), Crowd.material(), 8)


func _mm(ag: Mesh, mal: Material, n: int, renkli := false) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = renkli
	m.mesh = ag
	m.instance_count = n
	if renkli:
		for i in n:
			m.set_instance_color(i, Color(0.62, 0.55, 0.47).darkened(_rng.randf() * 0.25))
	m.visible_instance_count = 0
	m.custom_aabb = AABB(Vector3(-400, -40, -400), Vector3(800, 120, 800))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	if mal != null:
		mi.material_override = mal
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	add_child(mi)
	return m


static func _bak_yon(p: Vector3, y: Vector3) -> Transform3D:
	var z := y.normalized()
	var x := Vector3.UP.cross(z)
	x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT
	return Transform3D(Basis(x, z.cross(x), z), p)


func _mermi_adim(dt: float) -> void:
	var n := 0
	var al := 0
	for i in range(_oklar.size() - 1, -1, -1):
		var o: Array = _oklar[i]
		o[2] += dt
		var t: float = o[2]
		var v: Vector3 = o[1]
		if t >= float(o[3]):
			_ok_indi(o)
			_oklar[i] = _oklar[-1]
			_oklar.pop_back()
			continue
		var p: Vector3 = o[0] + v * t + Vector3(0, -0.5 * G * t * t, 0)
		var x := _bak_yon(p, v + Vector3(0, -G * t, 0))
		_ok_mm.set_instance_transform(n, x)
		n += 1
		if o[6] and al < 48:
			_alev_mm.set_instance_transform(al, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.85 + 0.3 * sin(_saat * 31.0 + i))), p + x.basis.z * 0.42))
			al += 1
	_ok_mm.visible_instance_count = n
	for i in range(_yanan.size() - 1, -1, -1):
		var q: Array = _yanan[i]
		q[1] = float(q[1]) - dt
		if float(q[1]) <= 0.0:
			_yanan.remove_at(i)
		elif al < 48:
			var x: Transform3D = q[0]
			_alev_mm.set_instance_transform(al, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * clampf(float(q[1]), 0.0, 1.0) * (0.9 + 0.25 * sin(_saat * 23.0 + al))), x.origin + x.basis.z * 0.3 + Vector3(0, 0.05, 0)))
			al += 1
	_alev_mm.visible_instance_count = al


func _ok_indi(o: Array) -> void:
	var v: Vector3 = o[1] + Vector3(0, -G * float(o[3]), 0)
	var son: Vector3 = o[7]
	var hk: Kisi = o[4]
	var kalir := true
	if hk != null and hk.g != null and hk.hal in ["is", "dikkat"]:
		var u := Vector2(son.x - hk.yer.x, son.z - hk.yer.z).length()
		if u < 0.45 and son.y > hk.yer.y + 0.4:
			kalir = not _vur(hk)
		elif u < 2.0 and hk.hal == "is" and hk.ka in ["dur", "bak", "egik", "goster", "doldur"] and _rng.randf() < 0.6:
			_klip(hk, "comel" if _rng.randf() < 0.6 else "irkil")
			hk.kal = float(hk.g.f.klip[hk.ka][3])
			hk.olay = ""
	_ses("ok_yer", son, -11.0, 0.12, 26.0, _rng.randf_range(0.95, 1.2))
	if _gorunur(son, 20.0):
		Vfx.dust(self, son, 0.2)
	if not kalir:
		return
	var x := _bak_yon(son - v.normalized() * 0.36, v)
	_sapli = mini(_sapli + 1, SAPLI_EN)
	if o[6]:
		_yanan.append([x, 5.0])
	_sapli_mm.set_instance_transform(_sap_i, x)
	_sap_i = (_sap_i + 1) % SAPLI_EN
	_sapli_mm.visible_instance_count = _sapli


## Döner: düştü mü
func _vur(k: Kisi) -> bool:
	if k.g == null or k.hal != "is":
		return false
	var en := maxi(1, int((_tar[k.taraf] as Array).size() * float(ayar["dusen"])))
	if k.vekil or int(_yerde[k.taraf]) >= en or _rng.randf() < 0.35:
		_klip(k, "irkil")
		k.kal = float(k.g.f.klip["irkil"][3])
		k.olay = ""
		_ses("ok_tahta", k.yer + Vector3(0, 1.2, 0), -7.0, 0.4, 30.0)
		return false
	dusur(k.i)
	return true


func dusur(i: int) -> void:
	var k := kisiler[i]
	if k.g == null or k.hal in ["yerde", "yok"]:
		return
	k.hal = "yerde"
	_yerde[k.taraf] += 1
	k.yerde_t = _rng.randf_range(22.0, 45.0)
	k.olay = ""
	_klip(k, "ol_b" if _rng.randf() < 0.6 else "ol_a", 1.0, 0.15)
	_ses("zorlan", k.yer + Vector3(0, 1.4, 0), -2.0, 1.5, 40.0, _rng.randf_range(0.78, 0.9))


## Eldeki taş ve kova, düşen taş: satırla aynı ara değerde
func _elde_ciz() -> void:
	var n := 0
	var kv := 0
	var dt := get_process_delta_time()
	for i in range(_taslar.size() - 1, -1, -1):
		var q: Array = _taslar[i]
		var v: Vector3 = q[1]
		v.y -= G * dt
		q[1] = v
		q[0] = (q[0] as Vector3) + v * dt
		q[2] = float(q[2]) + dt * 4.0
		if (q[0] as Vector3).y <= float(q[3]):
			var p := Vector3((q[0] as Vector3).x, float(q[3]), (q[0] as Vector3).z)
			_ses("tas", p, -6.0, 0.25, 34.0, _rng.randf_range(0.85, 1.1))
			if _gorunur(p, 34.0):
				Vfx.dust(self, p, 0.6)
			_taslar[i] = _taslar[-1]
			_taslar.pop_back()
			continue
		_tas_mm.set_instance_transform(n, Transform3D(Basis.from_euler(Vector3(q[2], float(q[2]) * 0.7, 0)).scaled(Vector3(0.36, 0.25, 0.3)), q[0]))
		n += 1
	for k: Kisi in _tasiyan.keys():
		if not k.ka in ELDE:
			_tasiyan.erase(k)
			continue
		if k.g == null or k.hal != "is":
			continue
		var a := k.g.a
		var f := lerpf(k.satir[9], k.satir[10], a)
		var tas: bool = k.ka != "dok"
		if f < float(ELDE[k.ka][0]) or f > float(ELDE[k.ka][1]) or (tas and n >= TAS_EN + 16) or (not tas and kv >= 8):
			continue
		var el := _eller(_ara(KLIP[k.ka]["p"], f))
		var x := Transform3D(Basis(Vector3.UP, lerp_angle(k.satir[6], k.satir[7], a)), Vector3(lerpf(k.satir[0], k.satir[1], a), lerpf(k.satir[4], k.satir[5], a), lerpf(k.satir[2], k.satir[3], a)))
		if tas:
			_tas_mm.set_instance_transform(n, x * Transform3D(Basis.from_scale(Vector3(0.36, 0.25, 0.3)), el))
			n += 1
		else:
			var dev := smoothstep(0.46, 0.58, f) * (1.0 - smoothstep(0.84, 0.94, f)) * 1.9
			_kova_mm.set_instance_transform(kv, x * Transform3D(Basis(Vector3.RIGHT, dev), el + Vector3(0, -0.12, 0.02)))
			kv += 1
	_tas_mm.visible_instance_count = n
	_kova_mm.visible_instance_count = kv


static func _ara(p: Array, f: float) -> Array:
	return Figur._ara(p, f)


## İki avucun ortası (kişinin yereli) duruş anahtarından: kalça 0,92, omuz kalçadan 0,47, kol 0,3 + 0,31
static func _eller(d: Array) -> Vector3:
	var g := float(d[0])
	var a := (float(d[5]) + float(d[6])) * 0.5
	var e := (float(d[7]) + float(d[8])) * 0.5
	var p := Vector2(0.0, 0.47)                                    # (z, y) gövdenin yereli
	p += Vector2(-sin(a), -cos(a)) * 0.3
	p += Vector2(-sin(a + e), -cos(a + e)) * 0.36
	var r := Vector2(p.x * cos(g) + p.y * sin(g), -p.x * sin(g) + p.y * cos(g))
	return Vector3(0, 0.92 + float(d[10]) + r.y, r.x)


# ------------------------------------------------------------------ dışarıdan

## x'teki merdivene en yakın itici (yoksa eli boş en yakın kişi) hemen iter
func it(x: float, r := 2.2) -> void:
	var en: Kisi = null
	var eu := r
	for k in kisiler:
		if k.g != null and k.hal == "is" and k.taraf == "B" and str(ISLER[k.is_ad]["silah"]) == "" and k.is_ad in ["itici", "tas"]:
			var u := absf(k.yer.x - x)
			if u < eu:
				eu = u
				en = k
	if en != null and en.ka != "it":
		en.sira_disi = "it"
		if en.ka != "tas" or en.fa < 0.15 or en.fa > 0.8:
			en.kal = 0.0


## Hücum bitti: yeni ok, taş yok; herkes bakar, bekler
func sus() -> void:
	_sustu = true


func basla() -> void:
	_sustu = false


func saglam(i: int) -> bool:
	var k := kisiler[i]
	return k.g != null and k.hal in ["is", "dikkat"]


func yolda(i: int) -> bool:
	return kisiler[i].g != null and kisiler[i].hal == "yuru"


## Yürürken varınca, dururken hep bu noktaya bakar
func bak(i: int, p: Vector3) -> void:
	kisiler[i].bak = p


func yer(i: int) -> Vector3:
	return kisiler[i].yer


func sayi(taraf := "B") -> int:
	return (_tar[taraf] as Array).size()


## p'ye r içinde, aynı kattaki (±dy) sağlam kişiler, yakından uzağa
func yakin(p: Vector3, r: float, taraf := "B", dy := 2.6) -> Array[int]:
	var l: Array = []
	for k: Kisi in _tar[taraf]:
		if k.g == null or k.vekil or not k.hal in ["is", "dikkat"] or absf(k.yer.y - p.y) > dy:
			continue
		var u := Vector2(k.yer.x - p.x, k.yer.z - p.z).length()
		if u <= r:
			l.append([u, k.i])
	l.sort()
	var o: Array[int] = []
	for q: Array in l:
		o.append(int(q[1]))
	return o


static func _hazir(k: Kisi) -> String:
	return "egik" if k.g.f.klip.has("egik") else ("nisan" if k.g.f.klip.has("doldur") and k.g.no.has("nisan") else "dur")


## Birine döner, işini bırakır (mızrağını doğrultur); bak INF: işine geri döner
func dikkat(i: int, p: Vector3, irkil := false) -> void:
	var k := kisiler[i]
	if k.g == null or not k.hal in ["is", "dikkat"]:
		return
	k.bak = p
	if p == Vector3.INF:
		if k.hal == "dikkat":
			k.hal = "is"
			k.kal = 0.0
		return
	k.cekildi = false
	if k.hal == "dikkat":
		return
	k.hal = "dikkat"
	k.olay = ""
	_klip(k, "irkil" if irkil else "dur")


## Koşarak bir yere gider. kac: varınca kaybolur (görülmediğinde yerine döner)
func git(i: int, p: Vector3, hiz := 3.4, kac := false) -> void:
	var k := kisiler[i]
	if k.g == null or k.hal in ["yerde", "yok"]:
		return
	k.cekildi = false
	k.git = p
	if k.hal == "yuru" and k.hiz == hiz and not kac:      # yolda: yalnız varacağı yer değişti
		return
	k.hiz = hiz
	k.olay = ""
	k.hal = "kac" if kac else "yuru"
	var ad := "kac" if kac else ("yuru" if hiz < 2.2 else "kos")
	var q: Array = k.g.f.klip[ad]
	_klip(k, ad, hiz / maxf(float(q[4]) / maxf(float(q[3]), 0.05), 0.2) if float(q[4]) > 0.0 else 1.0)


## Silahını düşürmüş, işini bırakmış kişi yerine yürür, işine döner
func ise_don(i: int) -> void:
	var k := kisiler[i]
	if k.g == null or not k.hal in ["dikkat", "yuru"]:
		return
	k.bak = Vector3.INF
	if k.yer.distance_to(k.ev) < 0.3:
		k.hal = "is"
		k.kal = 0.0
	else:
		k.hal = "dikkat"
		git(i, k.ev, 1.7)


## Haykırır, el eder (uzaktaki haber verir): işi kesilir, sonra sürer
func haykir(i: int, p := Vector3.INF) -> void:
	var k := kisiler[i]
	if k.g == null or not k.hal in ["is", "dikkat"]:
		return
	_klip(k, "haykir")
	k.olay = ""
	k.kal = float(k.g.f.klip["haykir"][3])
	if p != Vector3.INF and k.hal == "is":
		k.hedef = Vector3.INF
		k.sap = clampf(angle_difference(k.ev_yon, atan2(p.x - k.yer.x, p.z - k.yer.z)), -2.4, 2.4)


## Figürün çizimden o anda kalkması: satırı grubun sıradaki adımını (0,1-0,3 sn) beklerse yerine konan gerçek kişiyle iki gövde iç içe görünüyordu
func _sil(k: Kisi) -> void:
	k.hal = "yok"
	k.yerde_t = 0.0
	if k.no < 0 or k.g == null:
		return
	var b := k.g.son[k.bas]
	b[k.no * 20 + 4] = -900.0
	b[k.no * 20 + 5] = -900.0
	k.g.son[k.bas] = b
	k.no = -1
	for l: int in [k.bas, k.bas + 4]:
		if l < k.g.mm.size() and (l == k.bas or l - 4 < 2) and k.g.mm[l].instance_count * 20 == b.size():
			k.g.mm[l].buffer = b


## Kişi figürden çıkar: yerine gerçek kişi (Duelist, Soldier) konur; aynı model, aynı ton (npc/ayni_kisi.gd kopya_giysisi)
func al(i: int) -> Dictionary:
	var k := kisiler[i]
	var o := {"yer": k.yer, "yon": k.yon, "model": k.model, "coat": k.coat, "is": k.is_ad, "silah": str(ISLER[k.is_ad]["silah"]), "i": i}
	_sil(k)
	return o


## Alınan kişi (dövüşte düştü ya da çekildi) sn sonra, görülmediği an yerine yenisi gelir
func sonra_geri(i: int, sn := 40.0) -> void:
	if kisiler[i].hal == "yok":
		kisiler[i].yerde_t = sn


## Alınan ya da kaçan kişi yerine döner (görülmediği an)
func geri(i: int) -> void:
	var k := kisiler[i]
	if k.hal != "yok" or k.g == null:
		return
	k.yer = k.ev
	k.yon = k.ev_yon
	k.bak = Vector3.INF
	k.hedef = Vector3.INF
	_klip(k, "dur", 1.0, 0.0)
	_satir_bas(k)
	k.hal = "is"
	k.kal = _rng.randf_range(0.2, 1.6)


func gorulmez(i: int) -> bool:
	return NightArmy._gorulmez(get_viewport().get_camera_3d(), kisiler[i].ev)


func yok_mu(i: int) -> bool:
	return kisiler[i].hal == "yok"


# ------------------------------------------------------------------ gerçek kişinin uzaktaki yerine geçen figür (WallGuard)

## yer, yon dünyada. Yeni figür pişmesin diye zaten kullanılan modellerden biri seçilir; döner: sıra (-1: uygun model yok)
func vekil_ekle(p_yer: Vector3, p_yon: float, is_ad: String, coat: Color) -> int:
	var modeller: Array = []
	for k in kisiler:
		if k.taraf == "B" and k.model != "" and str(ISLER[k.is_ad]["silah"]) == str(ISLER[is_ad]["silah"]) and not modeller.has(k.model):
			modeller.append(k.model)
	if modeller.is_empty():
		return -1
	var k := Kisi.new()
	k.i = kisiler.size()
	k.vekil = true
	k.is_ad = is_ad
	k.adimlar = ISLER[is_ad]["adim"]
	k.coat = coat
	k.model = modeller[k.i % modeller.size()]
	k.ev = p_yer
	k.ev_yon = p_yon
	k.yer = p_yer
	k.yon = p_yon
	k.renk = Esleme.TONLAR[Esleme.ton(hash(coat.to_html()))]
	k.adim = _rng.randi() % k.adimlar.size() - 1
	k.satir.resize(20)
	k.satir[15] = 1.0
	k.satir[11] = clampf(_rng.randf_range(0.1, 0.9), 0.0, 0.99)
	k.hal = "yok"
	_satir_bas(k)
	kisiler.append(k)
	(_tar["B"] as Array).append(k)
	return k.i


func model(i: int) -> String:
	return kisiler[i].model


func kaftan(i: int) -> Color:
	return kisiler[i].coat


## Şu an çizimde mi (yerine geçtiği gerçek kişi ancak o zaman gizlenir)
func cizilen(i: int) -> bool:
	return kisiler[i].no >= 0


func pisti(i: int) -> bool:
	return kisiler[i].g != null


## Göze batmadan değişilebilecek an: ayakta duruyor, bakıyor
func duragan(i: int) -> bool:
	return kisiler[i].ka in ["dur", "bak"] and kisiler[i].w > 0.8


func gizle(i: int) -> void:
	_sil(kisiler[i])
