extends Node3D
## CANLI KALABALIK: Crowd.place'in donuk kopyalarından kameraya yakın olanları kemik dokulu canlı figürle (kum/birlik_figur.gd) çizer:
## herkes kendi evresinde ve kendi hızında soluk alır, ağırlık değiştirir, bakınır; ayakları yerinde durur. Uzaklaşan donuk ağına döner.
## Kurulum (tek satır): KalabalikCanli.ekle(Crowd.place(parent, kisiler))   — Crowd.idle_vary bunu kendisi yapar.
## Ayarlar: YAKIN / CIK (canlıya geçiş ve dönüş uzaklığı), AYRINTI (tam ayrıntılı ağ), EN_COK, DUR_SN. CROWDCANLI0=1: kapalı.
##
## Duruşu olanlar (spec "pose") DURUS tablosundaki işi yapar: bağdaş kuran bakınır, konuşan susup dinler, göğü gösteren kolunu indirir.
## Donuk kalanlar: tabloda olmayan duruş, elinde alet olan, modelsiz ya da eğik duran kopya, yürüyen bir taşıtın üstündekiler,
## "no_vary" ya da "crowd_donuk" işaretli küme. Kıyafet değişmez: figür, donuk ağın kendi modelinden ve aynı tonla kurulur.

const Figur := preload("res://scripts/kum/birlik_figur.gd")
const Esleme := preload("res://scripts/npc/g_deri_esleme.gd")
const Bekle := preload("res://scripts/veri/bekle.gd")
const YAKIN := 30.0
const CIK := 34.0
const AYRINTI := 7.0
const EN_COK := 60            # aynı anda canlı kopya
const DUR_SN := 12.0          # kliplerin süresi (hepsi aynı: çiftin ve komşu mızrakların evre farkı korunur)
const YENI := 10              # bir yoklamada en çok bu kadar kopya canlanır
const ADIM := 8.0             # satırların yeniden yazılma aralığı (sn); arasını gölgelendirici bulur
const YOKLA := 0.3
const PAY := 160              # _yokla: kare başına bakılan kopya
const PISIR := 55.0           # figür bu uzaklıktan pişmeye başlar (yanına varınca hazır olsun)
const HIZ := 0.15
const SILAH := {"": "", "spear": "mizrak", "spear_shield": "mizrak_kalkan", "bow": "yay", "sword": "kilic", "sword_shield": "kilic_kalkan"}
const DISARI := Vector3(0, -9999, 0)      # artık canlanmayacak kopyanın yeri
const Duzen := preload("res://scripts/npc/kalabalik_duzen.gd")
## Konuşanın eli: klibin ilk yarısında anlatır, ikinci yarısında iner (mızrak, asa tutan el yerinde kalır)
const ANLAT := [[0.0, "sohbet_el"], [0.46, "sohbet_dinle"], [0.97, "sohbet_el"]]
## İş başına klip (birlik_figur.gd "klip" tarifi; bas: [t, sağa(-) sola(+), aşağı(+) yukarı(-)]). Konuşanın ilk yarısı anlatma (başı sık
## oynar), ikinci yarısı dinlemedir (gözü karşısındakinde, ağır ağır onaylar): çiftin öbürü yarım klip geriden gelir, söz sırayla geçer.
const KLIP := {
	"dur": {"tur": "rig", "n": 73, "sn": DUR_SN, "d": true, "isin": 2.0, "ek": {"bas": [[0.0, 0.0, 0.0], [0.22, 0.38, 0.04], [0.4, 0.34, 0.0], [0.55, -0.12, 0.08], [0.8, -0.3, 0.0], [1.0, 0.0, 0.0]],
		"agir": 0.035, "ayak": [0.06, -0.03]}},
	"konus_r": {"tur": "is", "k": ANLAT, "n": 73, "sn": DUR_SN, "d": true, "isin": 2.6, "ek": {"bas": [[0.0, -0.9, 0.02], [0.04, -0.97, 0.15], [0.08, -0.92, 0.0], [0.13, -1.0, 0.13], [0.18, -0.86, -0.05],
		[0.24, -0.5, 0.06], [0.3, -0.92, 0.0], [0.34, -1.0, 0.16], [0.39, -0.93, 0.01], [0.44, -0.98, 0.12], [0.5, -0.95, 0.02], [0.62, -0.97, 0.03], [0.66, -0.95, 0.17], [0.7, -0.96, 0.03],
		[0.8, -0.93, 0.05], [0.86, -0.4, 0.0], [0.91, -0.45, 0.03], [0.96, -0.9, 0.04], [1.0, -0.9, 0.02]], "agir": 0.03, "govde": -0.2, "ayak": [0.03, -0.06]}},
	"konus_l": {"tur": "is", "k": ANLAT, "n": 73, "sn": DUR_SN, "d": true, "isin": 3.7, "ek": {"bas": [[0.0, 0.92, 0.0], [0.05, 0.98, 0.14], [0.1, 0.9, 0.0], [0.16, 0.6, -0.06], [0.21, 0.95, 0.04],
		[0.25, 1.0, 0.16], [0.3, 0.93, 0.0], [0.36, 0.98, 0.13], [0.42, 0.88, -0.03], [0.5, 0.95, 0.02], [0.58, 0.97, 0.15], [0.62, 0.95, 0.03], [0.72, 0.94, 0.04], [0.78, 0.4, 0.02],
		[0.84, 0.38, 0.0], [0.89, 0.95, 0.04], [0.94, 0.96, 0.12], [1.0, 0.92, 0.0]], "agir": 0.03, "evre": 0.25, "govde": 0.2, "ayak": [-0.06, 0.03]}},
	"ufuk": {"tur": "rig", "n": 73, "sn": DUR_SN, "d": true, "isin": 3.1, "ek": {"bas": [[0.0, 0.1, -0.12], [0.12, 0.18, -0.38], [0.3, 0.32, -0.45], [0.42, -0.05, -0.4], [0.55, -0.35, -0.14],
		[0.7, -0.45, -0.08], [0.82, -0.1, -0.22], [1.0, 0.1, -0.12]], "agir": 0.03, "evre": 0.3, "ayak": [-0.05, 0.06]}},
	"yasla": {"tur": "rig", "n": 73, "sn": DUR_SN, "d": true, "isin": 2.3, "ek": {"bas": [[0.0, 0.2, 0.05], [0.1, 0.35, 0.14], [0.2, 0.1, 0.03], [0.3, -0.25, -0.04], [0.4, 0.25, 0.16], [0.5, 0.2, 0.05],
		[1.0, 0.2, 0.05]], "agir": 0.075, "ayak": [0.14, -0.06]}},
}
## Safta duran (tören, nöbet, hücum düzeni): gözü önünde, ağırlığını belli belirsiz değiştirir
const KLIP_SAF := {
	"dur": {"tur": "rig", "n": 73, "sn": DUR_SN, "d": true, "isin": 2.0, "ek": {"bas": [[0.0, 0.0, 0.0], [0.2, 0.1, 0.02], [0.42, 0.08, 0.0], [0.6, -0.04, 0.05], [0.82, -0.1, 0.0], [1.0, 0.0, 0.0]],
		"agir": 0.013, "ayak": [0.03, -0.02]}},
}
## HÜCUMU BEKLEYEN SAF (kişi tanımında "cosku": true): `cosku` yükselince sıra sıra bağırır, silahını havaya kaldırır, öne abanıp çekilir;
## sönünce yine safında durur. Kişinin coşkuya katıldığı eşik kendine özgüdür: hepsi aynı anda aynı şeyi yapmaz.
const C_DUR := [0.02, -0.06, 0.08, 0.1, 0.08, -0.14, -0.2, -0.3, -0.35, 0.03, -0.01]
const C_ONE := [0.16, -0.26, 0.2, 0.34, 0.12, -0.3, -0.5, -0.6, -0.8, 0.05, -0.05]
const C_KAL := [-0.1, -0.1, 0.1, 0.12, 0.1, -0.4, -2.7, -0.9, -0.3, 0.13, 0.0]
const C_IN := [0.06, -0.16, 0.14, 0.2, 0.12, -0.5, -2.1, -1.0, -0.65, 0.1, -0.03]
const KLIP_COSKU := {
	"dur": KLIP_SAF["dur"],
	"cosku_a": {"tur": "poz", "sn": DUR_SN, "n": 97, "d": true, "p": [[0.0, C_DUR], [0.05, C_KAL], [0.085, C_IN], [0.12, C_KAL], [0.155, C_IN], [0.19, C_KAL], [0.26, C_ONE], [0.34, C_DUR], [0.42, C_ONE],
		[0.47, C_KAL], [0.51, C_IN], [0.55, C_KAL], [0.62, C_ONE], [0.72, C_DUR], [0.79, C_KAL], [0.825, C_IN], [0.86, C_KAL], [0.93, C_ONE], [1.0, C_DUR]]},
	"cosku_b": {"tur": "poz", "sn": DUR_SN, "n": 97, "d": true, "p": [[0.0, C_DUR], [0.06, C_ONE], [0.11, C_DUR], [0.16, C_ONE], [0.21, C_DUR], [0.3, C_ONE], [0.35, C_KAL], [0.4, C_IN], [0.45, C_KAL], [0.54, C_DUR],
		[0.6, C_ONE], [0.65, C_DUR], [0.7, C_ONE], [0.75, C_DUR], [0.84, C_KAL], [0.88, C_IN], [0.92, C_KAL], [1.0, C_DUR]]},
}
const EVRE := [0.0, 0.0, 0.25, 0.3, 0.0, 0.0, 0.0]      # kliplerin "evre"si (ağırlığın başladığı yer)
const IS_KLIP := ["dur", "konus_r", "konus_l", "ufuk", "yasla", "cosku_a", "cosku_b"]      # ilk beşi kalabalik_duzen.gd sırası
const COSKU_GEC := 0.9        # sn: duruştan coşkuya geçiş
static var cosku := 0.0       # 0..1: "cosku" işaretli safların ne kadarı coşkun (level/hucum_ani.gd yürütür, sahneden çıkınca sıfırlar)
var _cosku := 0.0
const SAKLI := 0.001          # canlı çizilen kopyanın donuk ağı bu ölçeğe iner (yeri ve yönü okunabilir kalır)

static var ACIK := not OS.has_environment("CROWDCANLI0")

var _yakin: Array[Dictionary] = []    # kameraya yakın kümeler (_ele: her karede kümelerin bir dilimi elenir)
var _el := 0
var kume: Array[Dictionary] = []      # {mmi, t (tanım), yer (dünya), orta, r, xf, canli {sıra: kayıt}, dur (sn: bu süre donuk)}
var _cizim := {}                      # tanım anahtarı -> {f, malz, mm [tam, sade], no [iş başına klip]}
var _sira: Array = []                 # pişecek tanımlar
var _piser := false
var _saat := 0.0
var _t0 := 0.0
var _yok_t := 0.0
var _yi := -1                         # _yokla turunda sıradaki küme (-1: tur yok)
var _aday: Array = []                 # turda bulunan canlanacaklar [uzaklık, küme, sıra]
var sayi := 0                         # şu an canlı kopya (ölçüm)
var _cift := {}                       # çift no -> [evre, hız]
var _suren: Array[RID] = []           # şu an çizilen figürlerin malzemeleri (her kare yalnız evre yazılır)


static func ekle(dugumler: Array) -> void:
	if not ACIK:
		return
	for w in dugumler:
		if not (w is MultiMeshInstance3D):
			continue
		var mmi := w as MultiMeshInstance3D
		var t := tanim(mmi)
		if t.is_empty() or mmi.has_meta("kalabalik_canli"):
			continue
		if mmi.is_inside_tree():
			_kaydet(mmi, t)
		else:
			mmi.tree_entered.connect(_kaydet.bind(mmi, t), CONNECT_ONE_SHOT)


static func _kaydet(mmi: MultiMeshInstance3D, t: Dictionary) -> void:
	if mmi.has_meta("kalabalik_canli"):
		return
	# Katman sahnenin en üst düğümüne asılır (sahne değişince onunla silinir); sahne current_scene olmasa da çalışır
	var kok: Node = mmi
	while kok.get_parent() != null and kok.get_parent() != mmi.get_tree().root:
		kok = kok.get_parent()
	mmi.set_meta("kalabalik_canli", true)
	var k: Node = kok.get_meta("kalabalik_canli_dugum") if kok.has_meta("kalabalik_canli_dugum") else null
	if k == null or not is_instance_valid(k):
		k = (load("res://scripts/npc/kalabalik_canli.gd") as GDScript).new()
		k.name = "KalabalikCanli"
		kok.set_meta("kalabalik_canli_dugum", k)
		kok.add_child.call_deferred(k)
	mmi.set_meta("canli_dugum", k)
	k.kume.append({"mmi": mmi, "t": t, "canli": {}, "var": false, "dur": 0.0, "xf": Transform3D(), "yer": PackedVector3Array(), "orta": Vector3.INF, "r": 0.0})
	if not k._savas and str(t["silah"]) != "":
		k._savas = true
		_savas_hazirla(mmi)


var _savas := false

## Silahlı kalabalık: savaş sahnesidir. Top patlaması ve ordugâh aşçısının kepçesi ilk göründükleri karede diskten açılıyordu (kare 40-60 ms
## uzuyordu); perde altında hazırlanır
static func _savas_hazirla(d: Node) -> void:
	const KEPCE := "res://assets/models/g/esya/esya_kepce.glb"
	Vfx.hazirla(d)
	preload("res://scripts/level/ilk_kullanim.gd").iste(d, "kepce", [KEPCE], func(_kok: Node3D) -> void:
		load("res://scripts/npc/kavrama.gd").get("_ps")[KEPCE] = load(KEPCE))


## kok'un altında hücum düzeninde dizilmiş hazır bölükler de coşkuya katılır (tanımına "cosku" yazılmadan kurulmuş olanlar). Dönen: küme sayısı
static func coskulu(kok: Node, taraf := "O") -> int:
	var n := 0
	for mmi: MultiMeshInstance3D in kok.find_children("*", "MultiMeshInstance3D", true, false):
		if str(mmi.get_meta("crowd_duzen", "")) != "saf" or not mmi.has_meta("crowd_spec"):
			continue
		var spec: Dictionary = (mmi.get_meta("crowd_spec") as Dictionary).duplicate()
		if str(spec.get("side", "O")) != taraf or spec.get("cosku", false):
			continue
		spec["cosku"] = true
		mmi.set_meta("crowd_spec", spec)
		n += 1
		if not mmi.has_meta("canli_dugum") or not is_instance_valid(mmi.get_meta("canli_dugum")):
			continue
		for q: Dictionary in mmi.get_meta("canli_dugum").kume:
			if is_same(q["mmi"], mmi) and (q["canli"] as Dictionary).is_empty():
				q["t"] = tanim(mmi)
	return n


## Kopyayı gerçek kişiye çeviren ya da gizleyen kod önce bunu çağırır (i < 0: bütün küme): kopya asıl dönüşümüne döner ve artık
## canlanmaz. Çağrılmazsa saklanan küçük ölçek "asıl yeri" sanılıp öyle geri yazılır.
static func birak(mmi: MultiMeshInstance3D, i := -1) -> void:
	if not mmi.has_meta("canli_dugum") or not is_instance_valid(mmi.get_meta("canli_dugum")):
		return
	var k: Node = mmi.get_meta("canli_dugum")
	for q: Dictionary in k.kume:
		if not is_same(q["mmi"], mmi):
			continue
		for j in (q["canli"] as Dictionary).keys():
			if i < 0 or j == i:
				k._don(q, j)
				k._t0 = k._saat - ADIM      # satırlar bu karede yeniden yazılır (iki kez çizilmesin)
		var yer: PackedVector3Array = q["yer"]
		for j in yer.size():
			if i < 0 or j == i:
				yer[j] = DISARI
		q["yer"] = yer


## Duruş başına iş çizelgesi ([0..1, iş]) ve baş ([t, sağa(-) sola(+), aşağı(+) yukarı(-)]). Baş ölçülü oynar: bunlar birbirine ya da ateşe dönük kurulur
const BAS_OTUR := [[0.0, 0.0, 0.05], [0.1, 0.3, 0.02], [0.24, 0.34, 0.08], [0.32, 0.02, 0.14], [0.47, -0.04, 0.05], [0.56, -0.38, 0.02], [0.72, -0.34, 0.1], [0.8, -0.05, 0.2], [0.9, 0.0, 0.06], [1.0, 0.0, 0.05]]
const BAS_ANLAT := [[0.0, 0.0, 0.0], [0.05, 0.1, 0.1], [0.1, 0.14, -0.02], [0.17, -0.08, 0.1], [0.24, -0.16, 0.0], [0.31, 0.02, 0.12], [0.38, 0.12, 0.0], [0.48, 0.0, 0.03], [0.6, -0.06, 0.02], [0.65, -0.04, 0.16],
	[0.7, -0.05, 0.02], [0.82, 0.22, 0.04], [0.9, 0.18, 0.02], [1.0, 0.0, 0.0]]
const BAS_GOK := [[0.0, 0.0, 0.0], [0.2, 0.14, -0.05], [0.4, 0.08, 0.0], [0.52, 0.45, 0.05], [0.7, 0.42, 0.1], [0.8, 0.0, 0.0], [0.9, -0.12, -0.04], [1.0, 0.0, 0.0]]
const DURUS := {
	"sit_ground": [[[0.0, "sit_ground"]], BAS_OTUR, 0.0],
	"sohbet_el": [[[0.0, "sohbet_el"], [0.46, "sohbet_dinle"], [0.97, "sohbet_el"]], BAS_ANLAT, 0.03],
	"sohbet_iki_el": [[[0.0, "sohbet_iki_el"], [0.42, "sohbet_dinle"], [0.97, "sohbet_iki_el"]], BAS_ANLAT, 0.03],
	"sohbet_dinle": [[[0.0, "sohbet_dinle"], [0.52, "sohbet_el"], [0.86, "sohbet_dinle"]], BAS_ANLAT, 0.03],
	"sohbet_gul": [[[0.0, "sohbet_gul"], [0.3, "sohbet_dinle"], [0.97, "sohbet_gul"]], BAS_ANLAT, 0.03],
	"goge_isaret": [[[0.0, "goge_isaret"], [0.42, "goge_bak"], [0.97, "goge_isaret"]], BAS_GOK, 0.02],
	"goge_bak": [[[0.0, "goge_bak"]], BAS_GOK, 0.03],
	"goge_siper": [[[0.0, "goge_siper"], [0.6, "goge_bak"], [0.97, "goge_siper"]], BAS_GOK, 0.02],
}
static var _durus_k := {}


static func _durus(p: String) -> Dictionary:
	if not _durus_k.has(p):
		var d: Array = DURUS[p]
		_durus_k[p] = {"dur": {"tur": "is", "k": d[0], "n": 73, "sn": DUR_SN, "d": true, "isin": 2.6, "ek": {"bas": d[1], "agir": d[2]}}}
	return _durus_k[p]


## Kopyanın figür tanımı; canlanamayacak kümede boş
static func tanim(mmi: MultiMeshInstance3D) -> Dictionary:
	if not mmi.has_meta("crowd_spec") or mmi.has_meta("no_vary") or mmi.has_meta("crowd_donuk") or mmi.multimesh == null or mmi.multimesh.mesh == null:
		return {}
	var spec: Dictionary = mmi.get_meta("crowd_spec")
	var ad := str(mmi.multimesh.mesh.get_meta("gderi", ""))
	var kol := str(spec.get("arm", "")) if str(spec.get("side", "O")) != "C" else ""
	var poz := str(spec.get("pose", ""))
	if ad == "" or not SILAH.has(kol) or (poz != "" and not (DURUS.has(poz) and SILAH[kol] == "")):
		return {}
	if poz != "":
		return {"model": ad, "silah": "", "yalniz": ["dur"], "klip": _durus(poz), "poz": poz, "kisi": {"coat": _duz_renk()}}
	var k := KLIP
	if not Duzen.ACIK or not SILAH[kol].begins_with("mizrak"):
		k = KLIP.duplicate()
		k.erase("yasla")
		if not Duzen.ACIK:
			k = {"dur": KLIP["dur"]}
	if k.has("yasla"):
		if _dinler_k.is_empty():      # her küme için yeniden kopyalanıyordu (küme başına ~0,07 ms); değişmez
			_dinler_k = _dinler(k)
		k = _dinler_k
	if str(mmi.get_meta("crowd_duzen", "")) == "saf":
		k = KLIP_COSKU if spec.get("cosku", false) else KLIP_SAF
	return {"model": ad, "silah": SILAH[kol], "yalniz": k.keys(), "klip": k, "kisi": {"coat": _duz_renk()}}


static var _dinler_k := {}

## Mızraklı çiftte yalnız dinler: eli jest yapmaz (boş eli mızrağının önünden geçiyordu), klibin dinleme yarısı iki kez oynar
static func _dinler(k: Dictionary) -> Dictionary:
	var o := k.duplicate(true)
	for a: String in ["konus_r", "konus_l"]:
		var bas: Array = []
		for i in 2:
			for b: Array in KLIP[a]["ek"]["bas"]:
				if float(b[0]) >= 0.5 and (i == 1 or float(b[0]) < 0.99):
					bas.append([float(b[0]) - 0.5 * (1 - i), b[1], b[2]])
		o[a]["tur"] = "rig"
		o[a].erase("k")
		o[a]["ek"]["bas"] = bas
	return o


static var _duz := Color(0, 0, 0, 0)

## Tonu tam beyaz çıkan kaftan rengi: figür tek tonla pişer, kopyanın tonu satırdaki renkle verilir (renk başına ayrı figür gerekmez)
static func _duz_renk() -> Color:
	if _duz.a == 0.0:
		for i in 200:
			var c := Color8(120, 90, i)
			if Esleme.ton(hash(c.to_html())) == 0:
				_duz = c
				break
	return _duz


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY      # satırlar dünya yerini taşır: düğüm yerinde durmalı
	process_priority = 100
	add_to_group("kurulum_akisi")


func _process(dt: float) -> void:
	_saat += dt
	_yok_t -= dt
	_ele()
	if _yi >= 0 or _yok_t <= 0.0:
		_yokla()
	if absf(cosku - _cosku) > 0.12 or cosku != _cosku and (cosku == 0.0 or cosku == 1.0):
		_cosku = cosku
		_t0 = -INF
	if _saat - _t0 >= ADIM:
		_yaz()
	if sayi > 0:
		var a := (_saat - _t0) / ADIM
		for r in _suren:
			RenderingServer.material_set_param(r, "b_ara", a)


## Kalabalık sahnede yüzlerce küme var: her karede bir dilimine bakılır, yalnız yakındakiler _yokla'ya girer
func _ele() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or kume.is_empty():
		return
	var kp := cam.global_position
	for n in mini(kume.size(), maxi(4, kume.size() / 45)):
		_el = (_el + 1) % kume.size()
		var q := kume[_el]
		if not is_instance_valid(q["mmi"]) or (q["mmi"] as Node).is_queued_for_deletion() or not (q["mmi"] as Node).is_inside_tree():
			if is_instance_valid(q["mmi"]):
				_birak(q)      # ağaçtan çıkarılan küme küçülmüş kopyayla kalmasın
			kume.remove_at(_el)
			_yakin.erase(q)
			_yok_t = 0.0
			if kume.is_empty():
				return
			continue
		var mmi: MultiMeshInstance3D = q["mmi"]
		if q["orta"] == Vector3.INF:
			# İlk bakış: kuran kod place'ten sonra "no_vary" / "crowd_donuk" koymuş olabilir
			if tanim(mmi).is_empty():
				kume.remove_at(_el)
				if kume.is_empty():
					return
				continue
			_olc(q, mmi.global_transform)
		elif mmi.global_transform != q["xf"] and not q["var"]:
			_olc(q, mmi.global_transform)
		var yakin: bool = kp.distance_to(q["orta"]) < float(q["r"]) + PISIR
		if yakin and not q["var"]:
			q["var"] = true
			_yakin.append(q)
		elif not yakin and q["var"] and (q["canli"] as Dictionary).is_empty():
			q["var"] = false
			_yakin.erase(q)


## Yakın kümelerin kopyaları gezilir: canlanacaklar toplanır, uzaklaşan döner. Tur kare başına PAY kopyalık dilimlerle biter (tek
## karede binlerce uzaklık hesabı takılıyordu); canlanma turun sonunda, en yakından başlayarak.
func _yokla() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var kp := cam.global_position
	var degisti := false
	if _yi < 0:
		_yi = _yakin.size() - 1
		_aday.clear()
	_yi = mini(_yi, _yakin.size() - 1)
	var pay := PAY
	while _yi >= 0 and pay > 0:
		var i := _yi
		_yi -= 1
		var q := _yakin[i]
		pay -= 8 + (q["yer"] as PackedVector3Array).size()
		var mmi = q["mmi"]
		if not is_instance_valid(mmi) or (mmi as Node).is_queued_for_deletion() or not (mmi as Node).is_inside_tree():
			_yakin.remove_at(i)
			if is_instance_valid(mmi):
				_birak(q)
			(q["canli"] as Dictionary).clear()
			degisti = true
			continue
		var xf: Transform3D = (mmi as Node3D).global_transform
		if xf != q["xf"]:
			# Küme taşındı (gemi, araba): bir süre donuk, yerler yeniden okunur
			q["dur"] = 3.0
			degisti = _birak(q) or degisti
			_olc(q, xf)
		q["dur"] = maxf(float(q["dur"]) - YOKLA, 0.0)
		var c: Dictionary = q["canli"]
		if not (mmi as Node3D).is_visible_in_tree() or q["dur"] > 0.0 or kp.distance_to(q["orta"]) > float(q["r"]) + PISIR:
			degisti = _birak(q) or degisti
			continue
		if not _cizim.has(_key(q["t"])):
			_iste(q["t"])
			continue
		if _cizim[_key(q["t"])].is_empty():
			continue      # figür kurulamadı: donuk kalır
		var mm := (mmi as MultiMeshInstance3D).multimesh
		var yer: PackedVector3Array = q["yer"]
		var en := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
		var mesgul: Dictionary = (mmi as Node).get_meta("vary_busy", {})
		var gizli: Dictionary = (mmi as Node).get_meta("hidden", {})      # WallCrowd ya da RearLife gerçek kişiye çevirdi
		for j in yer.size():
			var d := kp.distance_to(yer[j])
			if c.has(j):
				var k: Dictionary = c[j]
				if j >= en or gizli.has(j) or mm.get_instance_transform(j).basis.x.length() > 0.5:
					# Başka biri (sahne, WallCrowd) kopyayı yeniden yazdı: onundur
					_goster(q)
					c.erase(j)
					mesgul.erase(j)
					yer[j] = DISARI
					degisti = true
				elif d > CIK:
					_don(q, j)
					degisti = true
				else:
					var sade: bool = d > (AYRINTI if k["sade"] else AYRINTI + 1.5)
					if sade != k["sade"]:
						k["sade"] = sade
						degisti = true
			elif d < YAKIN and j < en and not mesgul.has(j) and not gizli.has(j):
				_aday.append([d, q, j])
		q["yer"] = yer
	if _yi < 0:
		_yok_t = YOKLA
		if not _aday.is_empty():
			_aday.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
			var n := _say()
			var yeni := n + YENI
			for a in _aday:
				if n >= mini(EN_COK, yeni):
					break
				var q: Dictionary = a[1]
				if q["var"] and is_instance_valid(q["mmi"]) and not (q["canli"] as Dictionary).has(int(a[2])) and int(a[2]) < (q["mmi"] as MultiMeshInstance3D).multimesh.instance_count \
						and _canlan(q, int(a[2]), float(a[0])):
					n += 1
					degisti = true
			_aday.clear()
	if degisti:
		for q in _yakin:
			_ortul(q)
		_yaz()


func _key(t: Dictionary) -> String:
	return "%s|%s|%d%s" % [t["model"], t["silah"], (t["klip"] as Dictionary).size(), t.get("poz", "")]      # saf ve serbest düzenin figürü ayrıdır


func _say() -> int:
	var n := 0
	for q in _yakin:      # canlı kopyası olan küme hep buradadır
		n += (q["canli"] as Dictionary).size()
	return n


func _olc(q: Dictionary, xf: Transform3D) -> void:
	var mm := (q["mmi"] as MultiMeshInstance3D).multimesh
	var yer := PackedVector3Array()
	var o := Vector3.ZERO
	for j in mm.instance_count:
		yer.append(xf * mm.get_instance_transform(j).origin)
		o += yer[j]
	o /= maxf(yer.size(), 1.0)
	var r := 0.0
	for p in yer:
		r = maxf(r, p.distance_to(o))
	q["yer"] = yer
	q["orta"] = o
	q["r"] = r
	q["xf"] = xf


func _canlan(q: Dictionary, j: int, d: float) -> bool:
	var mmi: MultiMeshInstance3D = q["mmi"]
	var tb: Array = mmi.get_meta("vary_base", [])      # kıpırdatılan küme (idle_vary, FarSway): o anki eğik hâli değil, asıl duruşu
	var ic: Transform3D = tb[j] if j < tb.size() else mmi.multimesh.get_instance_transform(j)
	if mmi.multimesh.get_instance_transform(j).basis.x.length() < 0.5:
		q["yer"][j] = DISARI
		return false
	var g := mmi.global_transform * ic
	var olc := g.basis.get_scale()
	if olc.x < 0.8 or absf(olc.x - olc.y) > 0.02 or g.basis.y.normalized().y < 0.999:
		q["yer"][j] = DISARI      # gizli, yamuk ya da eğik: hep donuk
		return false
	var h := absi(hash(g.origin.snapped(Vector3.ONE * 0.05)))
	var spec: Dictionary = mmi.get_meta("crowd_spec")
	var coat: Color = spec.get("coat", Color.WHITE)
	var isler: Array = mmi.get_meta("crowd_is", [])
	var bu: Array = isler[j] if j < isler.size() else [0, 0]
	var e := {"ic": ic, "yer": g.origin, "yon": atan2(g.basis.z.x, g.basis.z.z), "boy": olc.y, "sade": d > AYRINTI, "is": int(bu[0]), "mizrak": str(q["t"]["silah"]).begins_with("mizrak"),
		"faz": float(h % 997) / 997.0, "hiz": 1.0 + HIZ * (float((h / 997) % 1000) / 500.0 - 1.0), "renk": Esleme.TONLAR[Esleme.ton(hash(coat.to_html()))],
		"cos": 0, "esik": 0.05 + 0.85 * float((h / 13) % 101) / 100.0, "once": 0, "gec": -INF}
	if (q["t"]["klip"] as Dictionary).has("cosku_a"):
		e["cos"] = 5 if (h / 7) % 3 else 6
		if float(e["esik"]) < _cosku:
			e["is"] = e["cos"]
	_evre_ver(e, int(bu[1]))
	(q["canli"] as Dictionary)[j] = e
	var m: Dictionary = mmi.get_meta("vary_busy", {})
	m[j] = true
	mmi.set_meta("vary_busy", m)
	mmi.multimesh.set_instance_transform(j, Transform3D(ic.basis.scaled(Vector3.ONE * SAKLI), ic.origin))
	return true


## Kopyanın evresi ve hızı. cift: konuşan çiftin numarası (0: yok); öbürü yarım klip geriden gelir, biri anlatırken öteki dinler
func _evre_ver(e: Dictionary, cift: int) -> void:
	if e["mizrak"] or cift != 0:
		# Yan yana mızraklıların ve çiftlerin hızı aynıdır (8 m'lik kare başına): evre farkları bozulmaz
		e["hiz"] = 1.0 + HIZ * (float(absi(hash(Vector2i((Vector2(e["yer"].x, e["yer"].z) / 8.0).floor()))) % 1000) / 500.0 - 1.0)
	if cift != 0 and _cift.has(cift):
		e["faz"] = float(_cift[cift][0]) + 0.5
		e["hiz"] = _cift[cift][1]
		return
	if e["mizrak"]:
		_mizrak_ayir(e)
	if cift != 0:
		_cift[cift] = [e["faz"], e["hiz"]]


## MIZRAK ARASI: yan yana iki mızrak aynı anda aynı yana yatınca tek demet gibi görünüyordu (28o). Altı evreden, yatışı 2,6 m içindeki
## komşularınkinden en farklı kalanı seçilir. (Arkadaki sıranın mızrağı bakış yönüne göre yine öndekinin üstüne düşebilir.)
func _mizrak_ayir(e: Dictionary) -> void:
	var kom: Array = []
	for q in _yakin:
		for z: Dictionary in (q["canli"] as Dictionary).values():
			var uz: float = (z["yer"] as Vector3).distance_to(e["yer"])
			if z["mizrak"] and uz < 2.6:
				var y := []
				for t in 4:
					y.append(_yatis(z, float(z["faz"]) + t * 0.25))
				kom.append([1.0 / maxf(uz, 0.5), y])
	if kom.is_empty():
		return
	var en := -1.0
	var iyi: float = e["faz"]
	for a in 6:
		var f: float = fposmod(float(e["faz"]) + a / 6.0, 1.0)
		var puan := 0.0
		for t in 4:
			var y := _yatis(e, f + t * 0.25)
			for z: Array in kom:
				puan += y.distance_to(z[1][t]) * float(z[0])
		if puan > en:
			en = puan
			iyi = f
	e["faz"] = iyi


## Mızrağın ucunun dibine göre yeri (x, z): dibi yerinde kalır, el ağırlıkla birlikte yana gider
func _yatis(e: Dictionary, f: float) -> Vector2:
	var sol := Vector2(cos(e["yon"]), -sin(e["yon"]))      # mızrak kişinin solunda
	return sol * 0.45 * (1.0 if e["is"] == Duzen.YASLA else clampf(2.4 * sin((f + float(EVRE[e["is"]])) * TAU), -1.0, 1.0))


## Kopya donuk ağına döner
func _don(q: Dictionary, j: int) -> void:
	var mmi: MultiMeshInstance3D = q["mmi"]
	var c: Dictionary = q["canli"]
	if j < mmi.multimesh.instance_count and mmi.multimesh.get_instance_transform(j).basis.x.length() < 0.5:
		mmi.multimesh.set_instance_transform(j, c[j]["ic"])
	_goster(q)
	c.erase(j)
	(mmi.get_meta("vary_busy", {}) as Dictionary).erase(j)


## HIZ: kopyalarının hepsi canlı çizilen kümenin donuk ağı hiç çizilmez (küçültülmüş kopya da köşe ve gölge çizimi harcıyordu).
## Düğümün `visible` alanı değişmez; bir kopya geri dönünce çizim açılır.
func _ortul(q: Dictionary) -> void:
	var c: Dictionary = q["canli"]
	if c.is_empty() or q.get("ortulu", false) or not is_instance_valid(q["mmi"]):
		return
	var mmi: MultiMeshInstance3D = q["mmi"]
	var mm := mmi.multimesh
	var en := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
	var n := c.size()
	for j in mmi.get_meta("hidden", {}):
		if not c.has(j):
			n += 1
	if n >= en:
		q["ortulu"] = true
		RenderingServer.instance_set_visible(mmi.get_instance(), false)


func _goster(q: Dictionary) -> void:
	if q.get("ortulu", false):
		q["ortulu"] = false
		RenderingServer.instance_set_visible((q["mmi"] as MultiMeshInstance3D).get_instance(), (q["mmi"] as Node3D).is_visible_in_tree())


func _birak(q: Dictionary) -> bool:
	var c: Dictionary = q["canli"]
	if c.is_empty():
		return false
	for j in c.keys():
		_don(q, j)
	return true


## Figür kare kare, sırayla pişer (ilk açılışta takılma olmasın); hazır olana dek küme donuktur
func _iste(t: Dictionary) -> void:
	if not _sira.any(func(s: Dictionary) -> bool: return _key(s) == _key(t)):
		_sira.append(t)
	if not _piser and not _perde:
		_pisir()


## HIZ: önbellekteki figürün dosyası iş parçacığında açılır (12-25 ms: 0 ve 26'nın ilk saniyelerinde her figür bir kareyi uzatıyordu), ağı ve
## dokusu sonra ana işte kurulur → [iş, anahtar, model, [sonuç]]; bellekte olan ya da daha hiç pişmemiş figürde boş
static func _oku_basla(t: Dictionary) -> Array:
	var key := Figur._anahtar(t)
	if Figur._hazir.has(key):
		return []
	var ad := Figur._model(t)
	var yol := Figur._dosya(key, ad)
	if not FileAccess.file_exists(yol):
		return []
	var son := [null]
	return [WorkerThreadPool.add_task(func() -> void: son[0] = _dosya_ac(yol), false, "kalabalık figürü"), key, ad, son]


static func _dosya_ac(yol: String) -> Variant:
	var f := FileAccess.open_compressed(yol, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	return f.get_var() if f != null else null


static func _oku_bitir(t: Dictionary, o: Array) -> void:
	Bekle.gorev(o[0])
	var v: Variant = o[3][0]
	if not Figur._hazir.has(o[1]) and v is Dictionary and (v as Dictionary).has("aglar") and str((v as Dictionary).get("model", "")) == o[2]:
		Figur._bitir(t, o[1], v)


var _perde := false      # yükleme perdesi altında: istekler sırada toplanır, hepsi birlikte okunur
var _okunan := -1        # iş parçacığında açılan dosyanın işi

## Yükleme perdesi kalkmadan (GameState._akis_bitir) çevredeki kalabalığın pişmiş figürleri kurulur ve kopyaları canlanır
func akis_bitir() -> void:
	if kume.is_empty() or not is_inside_tree() or get_viewport().get_camera_3d() == null:
		return
	_perde = true
	for k in 46:
		_ele()
	_tur()
	var ilk := 1 if _piser else 0      # ilki kare kare pişiyor
	var isler: Array = []
	for i in range(ilk, _sira.size()):
		isler.append(_oku_basla(_sira[i]))
	var kalan: Array = _sira.slice(0, ilk)
	for i in isler.size():
		var t: Dictionary = _sira[ilk + i]
		if not isler[i].is_empty():
			_oku_bitir(t, isler[i])
		if Figur._hazir.has(Figur._anahtar(t)):
			_kur(t)
		else:
			kalan.append(t)
	_sira = kalan
	_perde = false
	_sur_gorevlileri()
	if not _piser and not _sira.is_empty():
		_pisir()
	for k in EN_COK / YENI:
		_tur()


## Surda iş başındaki figürler de (sur_gorevi.gd) aynı önbellekten gelir: perde kalkınca birer birer, ana işte okunuyorlardı (0'ın ve 26o'nun ilk 4
## saniyesinde üç karede bir 15-20 ms). Dosyaları burada birlikte açılır; kurulumu yine onundur, hazırını bulur
func _sur_gorevlileri() -> void:
	var isler := {}
	for g: Node in get_tree().get_nodes_in_group("sur_gorevi"):
		if g.get("hazir"):
			continue
		var tablo: Dictionary = (g.get_script() as GDScript).get_script_constant_map()["ISLER"]
		for k: RefCounted in g.get("kisiler"):
			var model := str(k.get("model"))
			var silah := str(tablo[k.get("is_ad")]["silah"])
			if model != "" and not isler.has(model + "|" + silah):
				var t: Dictionary = g.call("_tanim", model, silah)
				isler[model + "|" + silah] = [t, _oku_basla(t)]
	for i: Array in isler.values():
		if not i[1].is_empty():
			_oku_bitir(i[0], i[1])


## Baştan sona bir yoklama
func _tur() -> void:
	_yi = -1
	_yokla()
	while _yi >= 0:
		_yokla()


func _pisir() -> void:
	_piser = true
	while not _sira.is_empty():
		var t: Dictionary = _sira[0]
		var o := _oku_basla(t)
		if not o.is_empty():
			_okunan = o[0]
			while not WorkerThreadPool.is_task_completed(o[0]):
				await get_tree().process_frame
				if not is_inside_tree():
					_piser = false
					return
			_okunan = -1
			_oku_bitir(t, o)
		if not Figur.pay0 and not get_tree().paused:
			Figur.pay_en = Figur.PAY_US
			Figur._pay = Figur.PAY_US
		await Figur.hazirla(t)
		Figur.pay_en = 40000
		if not is_inside_tree():
			_piser = false
			return
		_kur(t)
		_sira.pop_front()
		await get_tree().process_frame
	_piser = false


func _kur(t: Dictionary) -> void:
	var f = Figur.al(t)
	if f == null or f.malz == null:
		_cizim[_key(t)] = {}
		return
	var malz: Array[ShaderMaterial] = [f.malz.duplicate() as ShaderMaterial]      # b_ara bizim saatimizle yürür
	if f.malz.next_pass is ShaderMaterial:
		malz[0].next_pass = f.malz.next_pass.duplicate() as ShaderMaterial
		malz.append(malz[0].next_pass as ShaderMaterial)
	# [yakın, uzak, yakının gölgesi, uzağın gölgesi]: gölge bir basamak sade ağdan düşer. Dört gölge katmanı tam ağı yeniden çiziyordu
	# (37o: 7 m içinde 30 er × 16 bin üçgen × 4)
	var mm: Array[MultiMesh] = []
	var dugum: Array[MultiMeshInstance3D] = []
	for l in 4:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_colors = true
		m.use_custom_data = true
		m.mesh = f.aglar[l if l < 2 else l - 1]
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = m
		mi.material_override = malz[0]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if l < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		mi.set_meta("no_walk", true)
		add_child(mi)
		mm.append(m)
		dugum.append(mi)
	_cizim[_key(t)] = {"f": f, "malz": malz, "mm": mm, "dugum": dugum, "no": IS_KLIP.map(func(ad: String) -> int: return int(f.klip_no.get(ad, f.klip_no["dur"])))}


## Canlı kopyaların satırları: yer sabit, evre şimdiden ADIM sn sonrasına
func _yaz() -> void:
	_t0 = _saat
	var buf := {}
	sayi = 0
	for k in _cizim:
		buf[k] = [PackedFloat32Array(), PackedFloat32Array(), AABB(), AABB()]
	for q in _yakin:
		var c: Dictionary = q["canli"]
		if c.is_empty():
			continue
		var k := _key(q["t"])
		var z: Dictionary = _cizim[k]
		var dizi: Array = buf[k]
		for j in c:
			var e: Dictionary = c[j]
			var yer: Vector3 = e["yer"]
			var f0 := fposmod(float(e["faz"]) + _saat * float(e["hiz"]) / DUR_SN, 1.0)
			var f1 := f0 + ADIM * float(e["hiz"]) / DUR_SN
			if e["is"] == Duzen.YASLA:      # klibin ilk yarısında ağırlık mızrak yanındadır: orada gidip gelir
				f0 = _yasla(e, _saat)
				f1 = _yasla(e, _saat + ADIM)
			if e["cos"] > 0:
				var yeni: int = e["cos"] if float(e["esik"]) < _cosku else 0
				if yeni != e["is"]:
					e["once"] = e["is"]
					e["is"] = yeni
					e["gec"] = _saat
			var s := Figur.satir(yer, e["yon"], z["no"][e["is"]], f0, e["boy"], e["renk"])
			s[10] = f1
			if e["cos"] > 0 and _saat - float(e["gec"]) < COSKU_GEC:      # iki duruş arasında yumuşak geçiş (gölgelendirici sınırlar)
				s[11] = float(z["no"][e["once"]]) + fposmod(s[11], 1.0)
				s[16] = f0
				s[17] = f1
				s[18] = (_saat - float(e["gec"])) / COSKU_GEC
				s[19] = s[18] + ADIM / COSKU_GEC
			var l := 1 if e["sade"] else 0
			var kt := AABB(yer - Vector3(1.6, 0.6, 1.6), Vector3(3.2, 4.2, 3.2))
			var b: PackedFloat32Array = dizi[l]
			dizi[2 + l] = kt if b.is_empty() else (dizi[2 + l] as AABB).merge(kt)
			b.append_array(s)
			dizi[l] = b
			sayi += 1
	_suren.clear()
	for k in _cizim:
		if (_cizim[k] as Dictionary).is_empty():
			continue
		if not (buf[k][0] as PackedFloat32Array).is_empty() or not (buf[k][1] as PackedFloat32Array).is_empty():
			for m: ShaderMaterial in _cizim[k]["malz"]:
				_suren.append(m.get_rid())
		for l in 4:
			var m: MultiMesh = _cizim[k]["mm"][l]
			var b: PackedFloat32Array = buf[k][l % 2]
			var n := b.size() / 20
			if m.instance_count != n:
				m.instance_count = n
			if n > 0:
				m.custom_aabb = buf[k][2 + l % 2]
				m.buffer = b


func _yasla(e: Dictionary, t: float) -> float:
	return 0.25 + 0.16 * sin((float(e["faz"]) + t * float(e["hiz"]) / 27.0) * TAU)


func _exit_tree() -> void:
	if _okunan >= 0:
		Bekle.gorev(_okunan)
		_okunan = -1
	for q in kume:
		if is_instance_valid(q["mmi"]):
			_birak(q)
