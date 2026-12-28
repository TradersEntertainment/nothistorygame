extends RefCounted
## ORDUGÂH KAYDI: ordugâh öğelerinin (çadır öbekleri, bataryalar, siperler…) yakın ve orta katmanları bir kez kurulur, diske yazılır; sonraki
## açılışlarda oradan serilir. Tek çadır öbeğini örmek 100-500 ms, sermek 1-3 ms: perde kalktıktan sonra oyun 15 saniye bu yüzden takılıyordu.
## Kaydın adı öğeyi belirleyen her şeyin özetidir (kod, öğe, komşu yapılar, altındaki arazi, gece/model anahtarları); biri değişirse eski
## kayıt okunmaz. Kayda sığmayan öğe eskisi gibi kurulur (`neden`). Taşıyan: level/kurulu_kayit.gd. Çağıran: ordugah_yonetici.gd.
##   KY.hazirla(gece)               # ortak özet (öğe listesi kurulunca bir kez)
##   KY.iste(items, i, lod)         # kayıt varsa iş parçacığında okumaya başlar; yoksa null
##   KY.serim(okuma, ust)           # hazır okumadan serici; s.adim(us) bitince true, KY.serildi(s.kok)
##   KY.yaz(items, i, lod, host)    # kurulmuş katman
## Sınama: tests/_cevre/ordu_kayit.gd (kurulanla serilen aynı mı)

const Kayit := preload("res://scripts/level/kurulu_kayit.gd")
const OGE := preload("res://scripts/world/ist/oge_kayit.gd")
const K := preload("res://scripts/world/ist/ordugah_kit.gd")
const KISI := preload("res://scripts/world/ist/ordugah_kisi.gd")
const OCAK := preload("res://scripts/world/ist/ordugah_ocak.gd")
const CADIR := preload("res://scripts/world/ist/ordugah_cadir.gd")
const CANLI := preload("res://scripts/world/ist/canli_kit.gd")
const UzakObek := preload("res://scripts/world/uzak_obek.gd")
const AD := "ordu"
## Öğenin ağını belirleyen betikler (kurucular ve kullandıkları); çalışma anı betikleri (akış, yürüyüş) girmez
const BETIK := ["world/ist/ordugah", "world/ist/ordugah_cadir", "world/ist/ordugah_cephe", "world/ist/ordugah_donanma", "world/ist/ordugah_kanat",
	"world/ist/ordugah_kayit", "world/ist/ordugah_kisi", "world/ist/ordugah_kit", "world/ist/ordugah_oba", "world/ist/ordugah_ocak", "world/ist/ordugah_otag",
	"world/ist/ordugah_yapi", "world/ist/ordugah_yapi2", "world/ist/ordugah_yerleske", "world/ist/canli_kit", "world/ist/kumas", "world/ist/geo",
	"world/gmodel", "level/kurulu_kayit", "level/props", "level/flame", "level/scenery", "level/camp_day", "npc/crowd", "npc/hayvan_model",
	"npc/hayvan_pisir", "npc/kucuk_hayvan"]

static var acik := OS.get_environment("IST_ORDU_KAYIT") != "0"
static var say := {"serilen": 0, "yazilan": 0, "sigmayan": 0}
static var sure := {"imza": 0, "oku": 0, "serim": 0, "ortak": 0}      # µs, ana iş parçacığında (kapanışta yazılır)
static var ortak := {}                 # ortak ağ adı → ilk kuruluşu (ms), yalnız 20 ms üstü
static var neden := {}                  # kayda sığmayan öğe → nedeni
static var _genel := ""
static var _bul := {}                   # ortak ağ, malzeme → adı
static var _bul_n := -1


static func hazirla(gece: bool) -> void:
	_genel = OGE._ozet([IstSokak.onbellek_imza(BETIK.map(func(b: String) -> String: return "res://scripts/%s.gd" % b)), gece, IstOrdugah.tarih,
		str(GModel.katalog()).hash(), GModel.acik(), GModel.gece, IstGeo.OX, IstGeo.OZ, IstGeo.S, IstGeo.kiyi_yumusat, Props.outlines])


## Komşu yapılar imzaya girer: çadırlar onların çevresine konmaz (ordugah_yonetici.gd _komsular)
static func imza(items: Array, i: int, lod: int, komsular: Array) -> String:
	if not acik or _genel == "":
		return ""
	var it: Dictionary = items[i]
	return OGE._ozet([_genel, lod, String(it["kind"]), String(it["id"]), it["pos"], float(it["yaw"]), float(it["y"]), float(it["r"]), int(it["tohum"]),
		var_to_str(it["args"]), komsular, OGE._arazi(it["pos"], float(it["r"]) + OGE.PAY)])


static func iste(im: String, acele := false) -> Kayit.Okuma:
	return Kayit.Okuma.new(AD, im, acele) if im != "" and Kayit.var_mi(AD, im) else null


## Okuma bitmiş olmalı (o.hazir()); kayıt bozuksa null
static func serim(o: Kayit.Okuma, ust: Node) -> Kayit.Serim:
	var k := o.kayit()
	return null if k.is_empty() else Kayit.Serim.new(k, ust, {"*": ad_al})


## Serilen katmanın çalışma anı bağları: uzak öbek (aynı yerdeki küçük çoklu ağlar birlikte çizilir)
static func serildi(n: Node) -> void:
	say["serilen"] += 1
	for m in n.find_children("*", "MultiMeshInstance3D", true, false):
		if m.has_meta("gmodel"):
			UzakObek.yaz(m)


static func yaz(im: String, id: String, n: Node3D) -> void:
	if im == "" or not is_instance_valid(n):
		return
	var k := al(n)
	if k.is_empty():
		neden[id] = Kayit.neden
		say["sigmayan"] += 1
		return
	Kayit.yaz(AD, im, k)
	say["yazilan"] += 1


static func al(n: Node3D) -> Dictionary:
	for c in n.find_children("Canli_l*", "MeshInstance3D", true, false):
		c.remove_meta("canli_acc")      # hayvan biriktiricisi (canli_kit.gd): ağ kuruldu, işi bitti
	return Kayit.al(n, {"?": ad_bul})


# ---------------------------------------------------------------- ortak ağlar ve malzemeler: ad ↔ kaynak

static func ad_bul(r: Resource) -> String:
	var n := K._mesh_cache.size() + KISI._fig.size() + KISI._tip_ad.size() + K.Bld._mats.size() + CADIR._tmat.size() + OCAK._dmat.size() \
		+ (1 if OCAK._dmesh else 0) + (1 if OCAK._zmat else 0) + (1 if KISI._fmat else 0) + (1 if CANLI._mat else 0) + (1 if CANLI._mat_ordu else 0) + (1 if CANLI._mat_ordu_u else 0)
	if n != _bul_n:
		_bul_n = n
		_bul.clear()
		for a: String in K._mesh_cache:
			_bul[K._mesh_cache[a]] = "cadir|" + a
		for a: String in KISI._fig:
			_bul[KISI._fig[a]] = "figur|" + a
		for m: Mesh in KISI._tip_ad:
			_bul[Crowd.mat_for(m)] = "tip_m|" + String(KISI._tip_ad[m])
			_bul[m] = "tip|" + String(KISI._tip_ad[m])
		for a: String in K.Bld._mats:
			_bul[K.Bld._mats[a]] = "vmat|" + a
		for m: Material in CADIR._tmat_ad:
			_bul[m] = "tek|" + var_to_str(CADIR._tmat_ad[m])
		for a: String in OCAK._dmat:
			_bul[OCAK._dmat[a]] = "duman|" + a
		for e: Array in [[OCAK._dmesh, "duman_ag"], [OCAK._zmat, "ocak_zemin"], [KISI._fmat, "figur_m"], [CANLI._mat, "canli"], [CANLI._mat_ordu, "canli_ordu"], [CANLI._mat_ordu_u, "canli_ordu_u"]]:
			if e[0] != null:
				_bul[e[0]] = e[1]
	return _bul[r] if _bul.has(r) else OGE.ad_bul(r)


static func ad_al(ad: String) -> Resource:
	var t0 := Time.get_ticks_usec()
	var r := _ad_al(ad)
	var dt := Time.get_ticks_usec() - t0
	sure["ortak"] += dt
	if dt > 20000:
		ortak[ad.left(60)] = dt / 1000
	return r


static func _ad_al(ad: String) -> Resource:
	var b := ad.get_slice("|", 0)
	var s := ad.substr(b.length() + 1)
	match b:
		"cadir":
			return K.tent_mesh(s)
		"figur":
			return KISI.figur(s)
		"tip":
			return KISI._tip_agi(s)
		"tip_m":
			return Crowd.mat_for(KISI._tip_agi(s))
		"vmat":
			return K.Bld.vmat(s)
		"tek":
			var d: Array = str_to_var(s)
			return CADIR.tek_mat(d[0], d[1])
		"duman":
			return OCAK.duman_mat(s == "g")
		"duman_ag":
			return OCAK.duman_mesh()
		"ocak_zemin":
			return OCAK.zemin_mat()
		"figur_m":
			return KISI._figmat()
		"canli":
			return CANLI.mat()
		"canli_ordu":
			return CANLI.mat_ordu()
		"canli_ordu_u":
			return CANLI.mat_ordu_uzak()
	return OGE.ad_al(ad)
