extends Node3D
## YOL KARŞILAŞMALARI (açık dünya yapı taşı): oyuncu göreve yürürken 40–90 saniyelik yürüyüşte bir, yol kenarında küçük bir olay
## (kaçan keçi, çukura giren araba, bağrışan satıcılar, devriye, uzak top, ağlayan çocuk…). Yardım edilir ya da geçip gidilir.
## Aynı anda tek olay; duran oyuncuda sayaç işlemez, uzaklaşınca görünmeden kalkar. Olaylar: karsilasma_olay.gd. Yeni ses ve metin yok.
## ARAYÜZ:
##   kur(ebeveyn, ayar) → düğüm (static) · ayarla(ayar) · ac(on) · canli() → "" | olay adı · uygunlar() → [ad…]
##   cagir(ad, yer := INF) → bool (hemen kurar; yer verilirse orada) · bitir(sonuc) · temizle()
##   sinyal: basladi(ad, dugum) · bitti(ad, "yardim"|"konustu"|"gecti"|"uzak"|"iptal") · odul(ad, "akce"|"ikram"|"gonul", miktar)
## ayar (hepsi isteğe bağlı): yer "BYZ"|"GAL"|"CAMP" · donem "pre"|"siege"|"conq" · gece · bolum · tolga (verilmezse sahneden ve takvimden
##   bulunur) · gizli (gizlilik bölümünde kapalı; verilmezse bölüm oynanırken true, yolda false) · ag (yol_agi.gd örneği) ·
##   zemin Callable(Vector3) → float · yasak Callable(Vector3) → bool · yasam (CityLife) · su_y · sik Vector2(40, 90) ·
##   ilk Vector2 (yolun ilk olayı; kısa yolda 40 saniye yürünmüyor, hiç olay çıkmıyordu) ·
##   aday Callable(yer, ileri, yakin, uzak) → [Vector3…] yolun üstünden denenecek noktalar (dar yolda rastgele nokta yola düşmüyordu) ·
##   uzak (en çok kaç m ötede kurulur; açık yolda hazırlanırken koşan oyuncu 58 m'nin içine girip olayı düşürmesin) ·
##   odul_ver Callable(ad, tur, miktar)
## Karşılık: "akce" kese (flags["kese"], yan_is.gd ile aynı) · "ikram" bir avuç leblebi, çanta doluysa akçe · "gonul" Tarih Defteri'nden sayfa.
## Kayıt: GameState.flags["karsilasma"] {gorulen, son, kac}; oyuncunun fark etmediği olay görülmüş sayılmaz.

signal basladi(ad: String, dugum: Node3D)
signal bitti(ad: String, sonuc: String)
signal odul(ad: String, tur: String, miktar: int)

const OL := preload("res://scripts/acikdunya/karsilasma_olay.gd")
const GOZ := preload("res://scripts/street_eye.gd")      # yalnız gizlilik bölümleri listesi
const GOK := preload("res://scripts/acikdunya/gok_takvimi.gd")
const YB := preload("res://scripts/acikdunya/yer_bolgeleri.gd")
const YOL_YOL := "res://scripts/acikdunya/yol.gd"
const GUN_YOL := "res://scripts/acikdunya/gun_akisi.gd"
const YAN_YOL := "res://scripts/acikdunya/yan_is.gd"
const KADRO := "res://assets/models/g/kadro/%s.glb"
const GRUP := "yol_karsilasma"
const SON := ":krs"                # etkileşim kimliklerinin soneki: baştaki ad Quests ve Hud.show_reaction'ın tanıdığı kişi olabilir ("dervish:krs")
const YAKIN := 26.0                # olay en az bu uzaklıkta kurulur
const UZAK := 68.0
const ACIK_UZAK := 58.0            # hiçbir engel yoksa ancak bu uzaklıkta belirir (adam 20 piksel)
const YAKLASTI := 42.0             # oyuncu bir kez bu kadar yaklaştıysa olay "yanından geçilen" olur
const BIRAK := 48.0                # yanından geçilmiş olay: bundan uzakta ve görünmüyorsa kalkar
const BIRAK_YENI := 88.0           # henüz yaklaşılmamış olay: kurulduğu yerden (en çok 74 m) hep uzak, yoksa kurulur kurulmaz siliniyordu
const YENI_SURE := 45.0            # sn, oyuncu yürürken: bu sürede yaklaşmadıysa başka yola sapmıştır, BIRAK geçerli olur
const FARK := 32.0                 # bundan yakında görünen olay fark edilmiş sayılır
const BIRAK_BITMIS := 18.0
const BIRAK_KESIN := 95.0
const DUSUN := 0.2
const ARAMA := 0.08                # yer aranırken adım aralığı; her adımda tek aday nokta denenir (bütçe)

var acik := true
var test_on := false               # otomatik testte de çalışır (yoksa testlerde kapalı)
var sik := Vector2(40.0, 90.0)      # sn yürüyüş: iki olayın arası; ilk olay için ayrı aralık ayar["ilk"]
var ayar := {}
var prof_sum_us := 0.0
var prof_max_us := 0.0
var prof_n := 0
var kur_max_us := 0.0

var _o: RefCounted                 # canlı olay (OL.Olay)
var _pl: Player
var _hud: Hud
var _sayac := 0.0
var _aralik := 60.0
var _birik := 0.0
var _aday := ""
var _aday_n := 0
var _liste: Array = []             # sırada denenecek noktalar
var _elenen := {}
var _istem := ""
var _yasam: Node
var _sekil := CylinderShape3D.new()
var _sorgu := PhysicsShapeQueryParameters3D.new()


static func kur(ebeveyn: Node, p_ayar := {}) -> Node3D:
	var n: Node3D = (load("res://scripts/acikdunya/karsilasma.gd") as GDScript).new()
	n.name = "YolKarsilasma"
	n.ayarla(p_ayar)
	ebeveyn.add_child(n)
	return n


func ayarla(p_ayar: Dictionary) -> void:
	for k in p_ayar:
		ayar[k] = p_ayar[k]
	sik = ayar.get("sik", sik)
	_yasam = ayar.get("yasam", _yasam)


func _ready() -> void:
	add_to_group(GRUP)
	process_mode = Node.PROCESS_MODE_PAUSABLE      # Hud'un altında kurulsa da duraklatınca kişiler durur
	top_level = true                # olaylar dünya koordinatında kurulur
	global_transform = Transform3D.IDENTITY
	_sorgu.shape = _sekil
	_sorgu.collision_mask = 3
	_yeni_aralik()
	if ayar.has("ilk"):
		_aralik = randf_range(ayar["ilk"].x, ayar["ilk"].y)


func _exit_tree() -> void:
	_istem_sil()


func ac(on: bool) -> void:
	acik = on
	if not on:
		temizle()


func canli() -> String:
	return "" if _o == null else String(_o.ad)


func olay() -> RefCounted:
	return _o


# ---------------------------------------------------------------- saat ve seçim

func _process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	var kurulu: bool = _o == null or _o.hazir
	if _o != null:
		_yasat(dt)
	elif acik:
		_birik += dt
		if _birik >= (DUSUN if _aday == "" else ARAMA):
			var d := minf(_birik, 0.5)
			_birik = 0.0
			_dusun(d)
	var us := float(Time.get_ticks_usec() - t0)
	if not kurulu:                 # kişi kurulumu ayrı ölçülür (tek seferlik, her iki karede bir adım)
		kur_max_us = maxf(kur_max_us, us)
		return
	prof_sum_us += us
	prof_max_us = maxf(prof_max_us, us)
	prof_n += 1


func _dusun(dt: float) -> void:
	if not _oyuncu() or _pl.horizontal_speed() < 0.8 or _kapali():
		return
	_sayac += dt
	if _sayac >= _aralik:
		_ara()


func _oyuncu() -> bool:
	if not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player") as Player
		if _pl:
			# Ertelenmiş: bölümün kendi odak dinleyicisi bilmediği kimlikte istemi siliyor, bizimki ondan sonra yazar
			_pl.focus_changed.connect(_odak, CONNECT_DEFERRED)
			_pl.interacted.connect(_etkilesim)
			_pl.item_used.connect(_esya)
	if not is_instance_valid(_hud):
		_hud = get_tree().get_first_node_in_group("hud") as Hud
	if not is_instance_valid(_yasam) and _hud and is_instance_valid(_hud.street_eye):
		var cl: Variant = _hud.street_eye.get("_cl")      # verilmediyse sahnenin kendi sokak ağı
		_yasam = cl if is_instance_valid(cl) else null
	return _pl != null and _hud != null


## Yeni olay çıkmaz: ara sahne, konuşma, dövüş, süreli an, menü, gizlilik bölümü, otomatik test
func _kapali() -> bool:
	if get_tree().paused or ((GameState.autotest or GameState.exitcheck) and not test_on):
		return true
	if _pl.frozen or _pl.is_down or _pl.acele() or _hud.cinematic or _hud.line_open or _hud.sureli_an() or _hud.mini_oyun_acik():
		return true
	if ResourceLoader.has_cached(YAN_YOL) and load(YAN_YOL).oynaniyor(get_tree()):
		return true
	# Gizlilik kuralı bölümün betiğinindir: yolda (bölüm uyurken) geçmez, yoksa 43o→25 yürüyüşünde hiç olay çıkmıyordu
	return bool(ayar.get("gizli", _yol_evre() == 0)) and str(_baglam()["bolum"]) in GOZ.STEALTH


## yol.gd'nin evresi (0: yolda değil, 1: biten bölümde serbest, 3: sıradaki bölümün yolunda)
func _yol_evre() -> int:
	return int(load(YOL_YOL).evre()) if ResourceLoader.has_cached(YOL_YOL) else 0


var _bag := {}
var _bag_t := -9999

## Kim, nerede, ne zaman: {bolum, donem, yer, gece, tolga, fes}
func _baglam() -> Dictionary:
	var ms := Time.get_ticks_msec()
	if ms - _bag_t < 1500 and not _bag.is_empty():
		return _bag
	_bag_t = ms
	var c := SideEvents.street_ctx(get_tree())
	var b := str(ayar.get("bolum", c["chapter"]))
	var donem := str(ayar["donem"]) if ayar.has("donem") else _donem(c["era"], _vakit(b, _yol_evre() == 1))
	_bag = {"bolum": b, "donem": donem, "yer": str(ayar["yer"]) if ayar.has("yer") else _nerede(c["place"], b, donem),
		"gece": bool(ayar["gece"]) if ayar.has("gece") else _gece_mi(b), "tolga": bool(ayar.get("tolga", c["tolga"])), "fes": bool(c["fez"])}
	return _bag


## Bölümün [takvim günü, saati] (gok_takvimi.gd); bilinmiyorsa []
func _vakit(b: String, son: bool) -> Array:
	return GOK.bolum_vakti(b, son)


## 29 Mayıs sabahından sonra şehir düşmüştür (38o öğlen biter: bölüm listesi onu hâlâ kuşatma sayıyor)
func _donem(cag: String, v: Array) -> String:
	return "conq" if not v.is_empty() and v[0] + v[1] / 24.0 >= GOK.gun(29, 5) + 8.0 / 24.0 else cag


## Verilmediyse gece mi: akan gün → sahnedeki ordugâhın ya da şehrin görünen ışığı → bitmiş bölümde takvim → sokak hayatı → takvim
func _gece_mi(b: String) -> bool:
	if ResourceLoader.has_cached(GUN_YOL):
		var g: Variant = load(GUN_YOL).get("ornek")
		if is_instance_valid(g):
			return bool(g.call("gece_mi"))
	for n in _pl.get_parent().get_children():      # 43o akşamüstü başlar, gece biter: oyuncunun gördüğü gök geçerli
		if n is CampDay:
			return (n as CampDay).gece
		if n is ByzCity:
			var gunes: Variant = n.get("_sun")
			if is_instance_valid(gunes):
				return not (gunes as Node3D).visible
	var m := _yol_evre() == 1
	var v := _vakit(b, m)
	var goz: Node = _hud.street_eye if _hud else null
	if goz != null and is_instance_valid(goz.get("_cl")) and not (m and not v.is_empty()):
		return bool(goz.call("is_night"))
	if v.is_empty():
		return false
	var d := GOK.dogus_batis(v[0])
	return v[1] < d[0] - 0.4 or v[1] > d[1] + 0.5


var _bolge: Array = []

## Verilmediyse yer: sahnenin şehri/ordugâhı (street_ctx) → oyuncunun durduğu bölge → bölümün tarafı.
## street_ctx hiçbirini bulamayınca "BYZ" der: Haliç'in Osmanlı kıyısında (17o) Bizans devriyesi çıkıyordu
func _nerede(p: String, b: String, donem: String) -> String:
	if p != "BYZ" or _pl.get_parent().get_children().any(func(n: Node) -> bool: return n is ByzCity):
		return p
	var f: Node3D = MapView.field(get_tree()) if not IstBaglama.aktif() else null
	if f != null:
		if _bolge.is_empty():
			_bolge = YB.v1()
		var t := str(YB.bul(_bolge, f.global_transform.affine_inverse() * _pl.global_position).get("tur", ""))
		if t != "":
			return "GAL" if t == "galata" else ("CAMP" if t in ["ordugah", "otag", "halic_osmanli"] else "BYZ")
	return "CAMP" if b.ends_with("o") and donem != "conq" else ("GAL" if b == "10g" else "BYZ")


func uygunlar() -> Array:
	if not _oyuncu():
		return []
	_bag_t = -9999
	var c := _baglam()
	return OL.TABLO.keys().filter(func(a: String) -> bool: return OL.uygun(a, c, get_tree()))


func _defter() -> Dictionary:
	if not GameState.flags.has("karsilasma"):
		GameState.flags["karsilasma"] = {"gorulen": [], "son": "", "kac": {}}
	return GameState.flags["karsilasma"]


## Torba: uygun olayların hepsi görülmeden hiçbiri yinelenmez; art arda aynı tür (iki çocuk, iki konuşma) gelmez
func _sec() -> String:
	var u := uygunlar().filter(func(a: String) -> bool: return not _elenen.has(a))
	var d := _defter()
	var g: Array = d["gorulen"]
	var son := str(d["son"])
	var taze := u.filter(func(a: String) -> bool: return not a in g)
	if taze.is_empty() and _elenen.is_empty():
		for a in u:
			g.erase(a)
		taze = u.filter(func(a: String) -> bool: return a != son)
	var baska := taze.filter(func(a: String) -> bool: return son == "" or OL.TABLO[a]["tur"] != (OL.TABLO.get(son, {}) as Dictionary).get("tur", ""))
	if not baska.is_empty():
		taze = baska
	return "" if taze.is_empty() else str(taze[randi() % taze.size()])


func _yeni_aralik() -> void:
	_sayac = 0.0
	_liste.clear()
	_aralik = randf_range(sik.x, sik.y)
	_aday = ""
	_elenen.clear()


## Düşünme adımı başına tek olayın birkaç yeri denenir; yer çıkmazsa sıradaki olay, hiçbiri olmazsa biraz sonra yeniden
func _ara() -> void:
	if _hud.street_busy():      # söz, telsiz, seçim ya da ses sürerken olay başlamaz
		return
	if _aday == "":
		_aday = _sec()
		_aday_n = 0
		if _aday == "":
			_elenen.clear()
			_sayac = _aralik * 0.6
			return
		_onden(OL.TABLO[_aday])
	_aday_n += 1
	var y := _yer_bul(OL.TABLO[_aday])
	if not y.is_empty():
		_baslat(_aday, y)
	elif _aday_n > 45:
		_elenen[_aday] = true
		_aday = ""


var _istek := {}                   # önden istenen eşya modelleri: yol → kaynak (yüklenene dek null)

## Modeller iş parçacığında önden yüklenir, kurulum onları bekler (başsız kipte GModel gibi: yok)
func _onden(t: Dictionary) -> void:
	GModel.on_yukle(t.get("model", []))
	if DisplayServer.get_name() == "headless":
		return
	for a: String in t.get("esya", []):
		var y := EsyaModel.dosya(a)
		if not _istek.has(y) and EsyaModel.var_mi(a) and ResourceLoader.load_threaded_request(y, "", true) == OK:
			_istek[y] = null
	# Kişilerin gövdeleri de: her biri ilk kurulduğu karede diskten okunuyordu (tellalın karesi 260 ms)
	var c := _baglam()
	var ad: String = OL.TABLO.find_key(t)
	var osm: bool = c["yer"] == "CAMP" or c["donem"] == "pre" or (c["donem"] == "conq" and ad in ["devriye", "tellal"])
	for a: String in (OL.KADRO.get(ad, [[], []]) as Array)[0 if osm else 1]:
		var y := KADRO % a
		if not _istek.has(y) and not ResourceLoader.has_cached(y) and ResourceLoader.exists(y) and ResourceLoader.load_threaded_request(y) == OK:
			_istek[y] = null


func _yuklendi(t: Dictionary) -> bool:
	for y: String in _istek:
		if _istek[y] == null:
			if ResourceLoader.load_threaded_get_status(y) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
			var d := ResourceLoader.load_threaded_get(y)
			_istek[y] = d if d != null else false      # okunamadıysa bir daha sorulmaz
	return GModel.hazir_mi(t.get("model", []))


func cagir(ad: String, yer := Vector3.INF) -> bool:
	if not OL.TABLO.has(ad) or not _oyuncu():
		return false
	temizle()
	_bag_t = -9999
	_baglam()
	var t: Dictionary = OL.TABLO[ad]
	_onden(t)
	var y := {}
	if yer.is_finite():
		var p := Vector3(yer.x, zemin(yer), yer.z)
		y = {"p": p, "hat": hat_bul(p, minf(8.0, float(t["yol"]))) if t.has("yol") else PackedVector3Array()}
	else:
		for i in 120:
			y = _yer_bul(t, false)
			if not y.is_empty():
				break
	if y.is_empty() or (t.has("yol") and (y["hat"] as PackedVector3Array).size() < 2):
		return false
	_baslat(ad, y)
	_o.zorla = true
	return true


# ---------------------------------------------------------------- yer

func _isin(a: Vector3, b: Vector3, maske := 1) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, maske)
	if is_instance_valid(_pl):
		q.exclude = [_pl.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


## Yürünen zeminin yüksekliği (ışın; yoksa verilen y). Yakın üstten iner: tente ve dam sayılmaz
func zemin(p: Vector3) -> float:
	var z: Callable = ayar.get("zemin", Callable())
	if z.is_valid():
		return float(z.call(p))
	var h := _isin(p + Vector3(0, 1.3, 0), p + Vector3(0, -6.0, 0))
	return p.y if h.is_empty() else (h["position"] as Vector3).y


func yerel_y(kok: Node3D, x: float, z: float) -> float:
	return kok.to_local(Vector3(0, zemin(kok.to_global(Vector3(x, 0.4, z))), 0)).y


## Boş, düz, üstü açık, kuru, çevresi de aynı düzeyde yer mi: evetse zemine oturmuş nokta, değilse INF
func _uygun_yer(q: Vector3, r: float) -> Vector3:
	var gy := _pl.global_position.y
	var h := _isin(Vector3(q.x, gy + 6.0, q.z), Vector3(q.x, gy - 14.0, q.z))
	if h.is_empty() or (h["normal"] as Vector3).y < 0.94:
		return Vector3.INF
	var p: Vector3 = h["position"]
	var su := float(ayar.get("su_y", -1.0 if gy > -0.9 else -INF))
	if p.y < su + 0.1 or absf(p.y - gy) > 5.0:
		return Vector3.INF
	var ust := p.y
	for k in 5:
		var a := k * TAU / 5.0
		var s := Vector3(p.x + cos(a) * r, p.y + 1.2, p.z + sin(a) * r)
		var hs := _isin(s, s + Vector3(0, -2.2, 0))
		if hs.is_empty() or absf((hs["position"] as Vector3).y - p.y) > 0.16 + 0.07 * r:
			return Vector3.INF
		ust = maxf(ust, (hs["position"] as Vector3).y)
	if not _isin(p + Vector3(0, 0.5, 0), p + Vector3(0, 9.0, 0)).is_empty():
		return Vector3.INF
	_sekil.radius = r
	_sekil.height = 1.5
	_sorgu.transform = Transform3D(Basis(), Vector3(p.x, ust + 0.92, p.z))
	_sorgu.exclude = [_pl.get_rid()]
	if not get_world_3d().direct_space_state.intersect_shape(_sorgu, 1).is_empty():
		return Vector3.INF
	# Dam, çadır tepesi, rıhtım kenarı: birkaç adım ötesi boşluksa oraya kurulmaz (duvar boşluk sayılmaz)
	for k in 6:
		var a := k * TAU / 6.0 + 0.3
		var s := Vector3(p.x + cos(a) * (r + 2.2), ust + 1.2, p.z + sin(a) * (r + 2.2))
		if _isin(Vector3(p.x, ust + 1.2, p.z), s).is_empty() and _isin(s, s + Vector3(0, -2.5, 0)).is_empty():
			return Vector3.INF
	for g in ["persons", "soldiers"]:
		for n in get_tree().get_nodes_in_group(g):
			if (n as Node3D).global_position.distance_squared_to(p) < (r + 1.2) * (r + 1.2):
				return Vector3.INF
	# Görevin kendi hedefinin üstüne kurulmaz
	var ob = _hud.marker.target if _hud.marker else null
	var hp: Vector3 = ob if ob is Vector3 else ((ob as Node3D).global_position if ob is Node3D and is_instance_valid(ob) else Vector3.INF)
	if hp.is_finite() and hp.distance_to(p) < r + 9.0:
		return Vector3.INF
	var yk: Callable = ayar.get("yasak", Callable())
	return Vector3.INF if yk.is_valid() and bool(yk.call(p)) else p


## Oyuncu bu noktayı şu an görür mü (kadrajda ve arada katı yok)
func gorunur(p: Vector3, boy := 1.5) -> bool:
	var cam := _pl.camera
	if cam == null or not cam.is_inside_tree():
		return false
	if not (cam.is_position_in_frustum(p + Vector3(0, boy, 0)) or cam.is_position_in_frustum(p + Vector3(0, 0.3, 0))):
		return false
	return _isin(cam.global_position, p + Vector3(0, boy, 0)).is_empty() or _isin(cam.global_position, p + Vector3(0, 0.5, 0)).is_empty()


func _uzak() -> float:
	return float(ayar.get("uzak", UZAK))


func _adaylar() -> Array:
	var gp := _pl.global_position
	var v := Vector3(_pl.velocity.x, 0, _pl.velocity.z)
	var ileri := v.normalized() if v.length() > 0.8 else -_pl.global_transform.basis.z
	var out: Array = []
	var ek: Callable = ayar.get("aday", Callable())
	if ek.is_valid():
		out = ek.call(gp, ileri, YAKIN + 4.0, _uzak())
	var ag = ayar.get("ag")
	for k in 3:
		var yon := ileri.rotated(Vector3.UP, randf_range(-0.7, 0.7))
		var q := gp + yon * randf_range(YAKIN + 4.0, UZAK)
		if ag != null:
			var e: Dictionary = ag.en_yakin(Vector2(q.x, q.z))
			if not e.is_empty() and float(e.get("uzak", 999.0)) < 30.0:
				var n: Vector2 = e["nokta"]
				var i := int(e["kenar"])
				var d: Vector2 = (ag.p[ag.eb[i]] - ag.p[ag.ea[i]]).normalized()
				n += Vector2(-d.y, d.x) * (maxf(1.2, float(ag.en[i]) * 0.5 - 1.0) * (1.0 if k % 2 == 0 else -1.0))
				q = Vector3(n.x, gp.y, n.y)
		out.append(q)
	if ag == null and _yasam is IstHayatYakin and _yasam.graph_ready:      # yeni şehrin sokakları (dünya x-z, 32 m'lik hücrelerde)
		var ist := _yasam as IstHayatYakin
		for k in 24:
			if out.size() > 6:
				break
			var a := ist.to_local(gp + ileri.rotated(Vector3.UP, randf_range(-1.2, 1.2)) * randf_range(YAKIN, UZAK))
			var hucre: PackedInt32Array = ist._hash.get(Vector2i(floori(a.x / IstHayatYakin.HC), floori(a.z / IstHayatYakin.HC)), PackedInt32Array())
			if hucre.is_empty():
				continue
			var n: Vector2 = ist._P[hucre[randi() % hucre.size()]]
			var q := ist.to_global(Vector3(n.x, a.y, n.y))
			var to := Vector3(q.x - gp.x, 0, q.z - gp.z)
			if to.length() > YAKIN and to.length() < UZAK and to.normalized().dot(ileri) > 0.35:
				out.push_front(q + to.normalized().cross(Vector3.UP) * (1.6 if k % 2 == 0 else -1.6))
	elif ag == null and is_instance_valid(_yasam) and _yasam.get("nodes") is PackedVector3Array and bool(_yasam.get("graph_ready")):
		var ns: PackedVector3Array = _yasam.get("nodes")
		var w := _yasam.get("world") as Node3D
		for k in 24:
			if ns.is_empty() or out.size() > 6:
				break
			var q: Vector3 = ns[randi() % ns.size()]
			if w:
				q = w.global_transform * q
			var to := Vector3(q.x - gp.x, 0, q.z - gp.z)
			if to.length() > YAKIN and to.length() < UZAK and to.normalized().dot(ileri) > 0.35:
				out.push_front(q + to.normalized().cross(Vector3.UP) * (1.6 if k % 2 == 0 else -1.6))
	return out


## Tek aday noktayı dener; olmazsa boş döner (çağıran sonraki adımda yeniden sorar)
func _yer_bul(t: Dictionary, gizli := true) -> Dictionary:
	if _liste.is_empty():
		_liste = _adaylar()
	var q: Vector3 = _liste.pop_front()
	var m := Vector2(q.x - _pl.global_position.x, q.z - _pl.global_position.z).length()
	if m < YAKIN or m > _uzak() + 6.0:
		return {}
	var p := _uygun_yer(q, float(t["r"]))
	if not p.is_finite() or (gizli and m < ACIK_UZAK and gorunur(p)):
		return {}
	if not t.has("yol"):
		return {"p": p, "hat": PackedVector3Array()}
	var h := hat_bul(p, float(t["yol"]))
	return {} if h.is_empty() else {"p": p, "hat": h}


## Yürüyenlerin yolu: ağ varsa ağdan, yoksa oyuncunun yanından geçen düz çizginin açık kısmı; o kapalıysa rastgele bir yönün.
## en_az metreden kısaysa boş
func hat_bul(p: Vector3, en_az: float) -> PackedVector3Array:
	var gp := _pl.global_position
	var yon := Vector3(gp.x - p.x, 0, gp.z - p.z)
	if yon.length() < 0.5:
		yon = _pl.global_transform.basis.z
	var uz := yon.length()
	yon = yon.normalized()
	var yan := gp + yon.cross(Vector3.UP) * 1.9
	var hedef := yan + yon * maxf(24.0, en_az - uz)
	var ara := PackedVector2Array()
	var ag = ayar.get("ag")
	if ag != null:
		var y: Dictionary = ag.yol_bul(Vector2(p.x, p.z), Vector2(hedef.x, hedef.z), "yaya")
		if bool(y.get("tam", false)):
			ara = y["nokta"]
	if ara.size() < 2:
		ara = PackedVector2Array([Vector2(p.x, p.z), Vector2(yan.x, yan.z), Vector2(hedef.x, hedef.z)])
	var h := _cizgi(p, ara, en_az)
	if h.is_empty():      # ağsız şehirde düz çizgi hep bir eve çarpıyor, devriye hiç çıkmıyordu
		var s := p + yon.rotated(Vector3.UP, randf_range(-1.4, 1.4)) * maxf(24.0, en_az + 1.0)
		h = _cizgi(p, PackedVector2Array([Vector2(p.x, p.z), Vector2(s.x, s.z)]), en_az)
	return h


## Çizginin baştan kesintisiz yürünen kısmı (zemine oturmuş noktalar)
func _cizgi(p: Vector3, ara: PackedVector2Array, en_az: float) -> PackedVector3Array:
	var out := PackedVector3Array([p])
	var son := p
	var boy := 0.0
	for i in range(1, ara.size()):
		var a := ara[i - 1]
		var n := maxi(1, ceili(a.distance_to(ara[i]) / 2.5))
		for k in range(1, n + 1):
			var s := a.lerp(ara[i], float(k) / n)
			var h := _isin(Vector3(s.x, son.y + 1.6, s.y), Vector3(s.x, son.y - 2.0, s.y))
			if h.is_empty() or (h["normal"] as Vector3).y < 0.86:
				return out if boy >= en_az else PackedVector3Array()
			var c: Vector3 = h["position"]
			if absf(c.y - son.y) > 1.0 or not _isin(son + Vector3(0, 0.8, 0), c + Vector3(0, 0.8, 0)).is_empty():
				return out if boy >= en_az else PackedVector3Array()
			boy += son.distance_to(c)
			out.append(c)
			son = c
			if out.size() > 60:
				return out
	return out if boy >= en_az else PackedVector3Array()


## Oyuncudan uzağa giden en açık yön (olay bitince kişiler oraya yürür)
func kacis(p: Vector3, uz := 14.0) -> Vector3:
	var dis := Vector3(p.x - _pl.global_position.x, 0, p.z - _pl.global_position.z).normalized()
	var en := p
	var puan := 0.0
	for k in 7:
		var y := dis.rotated(Vector3.UP, (k - 3) * 0.5)
		var h := _isin(p + Vector3(0, 0.9, 0), p + Vector3(0, 0.9, 0) + y * uz)
		var l := uz if h.is_empty() else maxf(0.0, p.distance_to(h["position"]) - 1.2)
		var pn := l * (1.0 - absf(k - 3) * 0.08)
		if pn > puan:
			puan = pn
			en = p + y * l
	return en


# ---------------------------------------------------------------- yaşam döngüsü

func _baslat(ad: String, y: Dictionary) -> void:
	var o: RefCounted = OL.Olay.new()
	o.ad = ad
	o.r = float(OL.TABLO[ad]["r"])
	o.hat = y["hat"]
	o.c = _baglam()
	o.pl = _pl
	var k := Node3D.new()
	k.name = "Karsilasma_" + ad
	add_child(k)
	k.visible = false
	k.global_position = y["p"]
	var bak := _pl.global_position - k.global_position
	k.rotation.y = atan2(bak.x, bak.z)      # yerel +Z yola (gelen oyuncuya) bakar
	o.kok = k
	_o = o
	o.adim = OL.kur(ad, self, o)
	_yeni_aralik()


## Oyuncu olayı gördü (ya da yanından geçti): torbada görülmüş sayılır
func _farket(o: RefCounted) -> void:
	o.fark = true
	var d := _defter()
	if not o.ad in (d["gorulen"] as Array):
		(d["gorulen"] as Array).append(o.ad)
	d["son"] = o.ad


## Olayın gövdesi (kişi, hayvan): kökün çocuğu değilse kökle birlikte ayrıca kaldırılır; hazır olana dek görünmez
func ekle(o: RefCounted, n: Node3D, p: Vector3) -> Node3D:
	n.position = p                 # bu düğüm dünyanın başlangıcında durur: yerel = dünya
	n.visible = o.hazir
	add_child(n)
	o.ek.append(n)
	return n


func _yasat(dt: float) -> void:
	var o := _o
	if not is_instance_valid(o.kok) or not is_instance_valid(_pl):
		_o = null
		return
	if get_tree().paused:
		return
	if not o.hazir:
		_kuruyor(o, dt)
		return
	o.t += dt
	o.ft += dt
	OL.tik(self, o, dt)
	if _o != o:
		return
	_kuyruk(o, dt)
	o.yt += dt
	if o.yt >= 0.25:
		o.yt = 0.0
		if _istem != "" and _pl.focus_id.ends_with(SON) and _hud.prompt_text() == "" and not _pl.frozen:
			_hud.set_prompt(_istem)      # bölüm istemi arada silmiş olabilir
		_kalkar_mi(o)


## Kişiler iki karede bir kurulur (gövde kurulumu kareyi uzatmasın); hepsi hazır olunca birden belirir
func _kuruyor(o: RefCounted, dt: float) -> void:
	o.kare += 1
	if o.kare % 2 == 1 or not _yuklendi(OL.TABLO[o.ad]):
		return
	if not o.adim.is_empty():
		(o.adim.pop_front() as Callable).call()
		return
	# Hazırlanırken oyuncu bu yana döndüyse beklenir (kimse gözünün önünde belirmez); hep bakıyorsa vazgeçilir
	if not o.zorla and o.kok.global_position.distance_to(_pl.global_position) < ACIK_UZAK and gorunur(o.kok.global_position):
		o.bekler += dt * 2.0
		if o.bekler > 4.0:
			bitir("uzak")
		return
	o.hazir = true
	o.kok.visible = true
	for n in o.ek:
		n.visible = true
	basladi.emit(o.ad, o.kok)


## Uzakta ve görünmüyorsa iz bırakmadan kalkar
func _kalkar_mi(o: RefCounted) -> void:
	var m := INF
	var gor := false
	var ler: Array = o.govde.filter(func(n) -> bool: return is_instance_valid(n))
	if ler.is_empty():
		ler = [o.kok]
	var en: Node3D = o.kok
	for n: Node3D in ler:
		var u := n.global_position.distance_to(_pl.global_position)
		if u < m:
			m = u
			en = n
	o.yakin = o.yakin or m < YAKLASTI
	if _pl.horizontal_speed() > 0.8:
		o.yuru += 0.25
	if not o.fark and (m < 16.0 or m < FARK and gorunur(en.global_position)):
		_farket(o)
	if m <= (BIRAK_BITMIS if o.bitti else (BIRAK if o.yakin or o.yuru > YENI_SURE else maxf(BIRAK_YENI, _uzak() + 20.0))):
		return
	if m < maxf(BIRAK_KESIN, _uzak() + 27.0):
		for n: Node3D in ler:
			gor = gor or gorunur(n.global_position)
		gor = gor or gorunur(o.kok.global_position, 0.8)
	if not gor:
		bitir("uzak")


## Olay sonuçlandı; kişiler yerinde kalır, oyuncu uzaklaşınca kalkar
func tamam(o: RefCounted, sonuc: String) -> void:
	if o.bitti:
		return
	o.bitti = true
	var k: Dictionary = _defter()["kac"]
	k[sonuc] = int(k.get(sonuc, 0)) + 1
	bitti.emit(o.ad, sonuc)


func bitir(sonuc := "iptal") -> void:
	var o := _o
	if o == null:
		return
	tamam(o, sonuc)
	if not o.fark:      # kimse görmedi: sıradaki için baştan beklenmez
		_sayac = _aralik * 0.7
	temizle()


func temizle() -> void:
	var o := _o
	_o = null
	_istem_sil()
	if o == null:
		return
	if o.v.get("cubuk", false) and is_instance_valid(_hud):
		_hud.set_red_progress(0.0)
	for n in o.ek + [o.kok]:
		if is_instance_valid(n):
			n.queue_free()
	o.birak()
	for y: String in _istek.keys():      # gövdeleri giyen tutuyor; giyilmeyen bellekte kalmasın
		if _istek[y] != null and y.begins_with(KADRO.get_base_dir()):
			_istek.erase(y)


# ---------------------------------------------------------------- söz, istem, karşılık

## Sıraya söz koyar: [kim (null: Tolga), rol, anahtar, bekleme, konuşmacı]. Sesi olmayan anahtar söylenmez
func soz(o: RefCounted, kim: Node3D, rol: String, anahtar: String, bekle := 0.0, spk := "") -> void:
	if kim == null and not bool(o.c["tolga"]):
		return
	o.sozler.append([kim, rol, anahtar, bekle, spk, 0.0])


func _kuyruk(o: RefCounted, dt: float) -> void:
	if o.sozler.is_empty():
		return
	var s: Array = o.sozler[0]
	s[5] += dt
	if float(s[5]) < float(s[3]) or _pl.frozen:
		return
	if float(s[5]) > float(s[3]) + 9.0:      # bölümün sözü uzun sürdü: geç kalan söz söylenmez
		o.sozler.pop_front()
		return
	if _hud.street_busy() or _hud.yabanci_susar():
		return
	o.sozler.pop_front()
	var k: String = s[2]
	if _hud.voice_stream(k) == null:
		return
	if not o.sozler.is_empty():
		(o.sozler[0] as Array)[5] = 0.0
	if s[0] == null:
		_hud.bark("SPK_TOLGA", k, 3.0)
	elif is_instance_valid(s[0]):
		if String(s[4]) != "":
			_hud.witness_bark(s[0], SideEvents.role_label(s[1]) if String(s[1]) != "" else String(s[4]), s[4], k, 3.0)
		else:
			_hud.street_bark(s[0], s[1], k, 3.0)
	o.dendi.append(k)


func yazi(anahtar: String, yedek: String) -> String:
	var t := GameState.tr_pad(anahtar)
	return yedek if t == anahtar or t == anahtar + "_PAD" else t


func _odak(kimlik: String) -> void:
	if _o != null and _o.hazir and kimlik.ends_with(SON) and is_instance_valid(_pl) and _pl.focus_id == kimlik:
		istem_yaz(OL.istem(self, _o, kimlik.trim_suffix(SON)))
	else:
		_istem_sil()


func istem_yaz(t: String) -> void:
	_istem_sil()
	if t != "":
		_hud.set_prompt(t)
		_istem = t


func _istem_sil() -> void:
	if _istem != "" and is_instance_valid(_hud) and _hud._istem_ham == _istem:
		_hud.set_prompt("")
	_istem = ""


func _etkilesim(kimlik: String) -> void:
	if _o != null and _o.hazir and kimlik.ends_with(SON) and not _pl.frozen:
		OL.etkilesim(self, _o, kimlik.trim_suffix(SON))
		_odak.call_deferred(_pl.focus_id)


func _esya(hedef: String, esya: String) -> void:
	if _o != null and _o.hazir and hedef.ends_with(SON) and OL.esya(self, _o, esya):
		_tepki_sus()


## Kişi karşılığını olayın içinde verdi: Player'ın bu basışta ardından söyleyeceği genel söz ("omuz silker") söylenmez.
## Tek basışlık: Player hemen sorar, eski işleyici geri konur (yol.gd bölümünkini saklıyor, üstüne yazılmasın)
func _tepki_sus() -> void:
	var eski := _pl.item_handler
	var pl := _pl
	var sus := func(_t: String, _e: String) -> bool:
		pl.item_handler = eski
		return true
	pl.item_handler = sus
	(func() -> void:
		if is_instance_valid(pl) and pl.item_handler == sus:
			pl.item_handler = eski).call_deferred()


func ver(o: RefCounted, tur: String, n: int) -> void:
	var f: Callable = ayar.get("odul_ver", Callable())
	if f.is_valid():
		f.call(o.ad, tur, n)
	else:
		match tur:
			"akce": _akce(n)
			"ikram":
				if not _avuc(o):
					_akce(n * 2)
			"gonul":
				if not _sayfa(o) and o.ad != "dervis":      # dervişin verecek akçesi yok, sözü karşılıktır
					_akce(n)
	odul.emit(o.ad, tur, n)


func _akce(n: int) -> void:
	GameState.flags["kese"] = maxi(0, int(GameState.flags.get("kese", 0)) + n)
	_hud._toast("+" + tr("MG_HAG_AKCE") % n, Color("ffcf4a"), 3.0)
	Audio.sfx("ui_confirm", -10.0)


## Çantadaki leblebi bir avuç dolar (başlangıçtaki dört avucu geçmez). Çantada yoksa ya da doluysa false
func _avuc(o: RefCounted) -> bool:
	var n := GameState.charge("chickpeas")
	if not bool(o.c["tolga"]) or n <= 0 or n >= int(GameState.CHARGES["chickpeas"]):
		return false
	var c: Dictionary = GameState.flags.get("charges", {})
	c["chickpeas"] = n + 1
	GameState.flags["charges"] = c
	GameState.bag_changed.emit("chickpeas", "gain", "krs_" + o.ad)      # Hud "çantaya eklendi" der, çanta şeridi yenilenir
	Audio.sfx("cloth", -8.0)
	return true


## Kaçırılmış sayfa kalmadıysa verilecekler: o yerde konuşulan, ileriyi anlatmayan ilk sayfalar
const YER_SAYFA := {"BYZ": ["6b_1", "6b_2", "4_2", "10h_1", "10h_3"], "GAL": ["4_3", "10g_1", "10g_2"], "CAMP": ["6a_1", "6a_2", "6a_3", "9_3", "7_1", "10_2"]}

## Yardım edilen kişi anlatır, Tolga yazar: Tarih Defteri'ne bir sayfa. Önce oynanmış bölümlerde kaçırılanlar. Yoksa false
func _sayfa(o: RefCounted) -> bool:
	var simdi := str(o.c["bolum"])      # bu bölümün sayfaları yerde duruyor olabilir
	var l: Array = []
	for s in GameState.chapter_outcomes.values():
		var b := str(s).to_lower().get_slice(".", 0)
		if not Lore.PAGES.has(b):
			b = b.left(-1)                # "4a" → "4"
		if Lore.PAGES.has(b) and b != simdi:
			for i in int(Lore.PAGES[b]):
				l.append("%s_%d" % [b, i + 1])
	var yeni := func(s: String) -> bool: return not GameState.lore.has(s) and s.get_slice("_", 0) != simdi
	l = l.filter(yeni)
	if l.is_empty():
		l = (YER_SAYFA.get(o.c["yer"], []) as Array).filter(yeni)
	if l.is_empty():
		return false
	var id := str(l[randi() % l.size()])
	GameState.find_lore(id)
	Audio.sfx("newspaper", -6.0, 1.15)
	_hud.lore_page(id)
	return true
