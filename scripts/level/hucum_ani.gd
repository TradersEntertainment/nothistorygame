extends Node3D
## HÜCUM ANI (ortak parça): bir hücumu evre evre yürütür ve müziğin kırıldığı vuruşa kilitler. Bölüm yalnız veri verir.
## Sahibi, 28 Aralık (30o): "saldırma anları çok kötü müziğe uymuyor", "hiç epic değil".
##
##   const HucumAni := preload("res://scripts/level/hucum_ani.gd")
##   var hucum := HucumAni.kur(self, {"ordu": ordu, "oyuncu": player, "komutan": pasa, "komutan_yer": Vector3, …})
##   hucum.bekle()      # a) saf tutulur, kimse koşmaz; işaretlenen merdivenler yere iner
##   hucum.basla()      # b) nefes: müzik hücum parçasına geçer, komutan öne çıkar, boru çalar, saf öne abanır; parçanın İLK BÜYÜK VURUŞUNDA
##                      #    ön saf kopar (koptu), sonraki büyük vuruşlarda öbür dalgalar kalkar (vurus), merdivenler hep birden dikilir
##   hucum.basla({"duzey": 1, "merdiven": [...]})      # dalgalı bölüm: her dalgada yeniden (veriyi o dalga için değiştirir); arada sondur(), bekle()
##   await HucumAni.vurus_bekle(self, 3.0)      # küçük an (bir bölüğün kalkışı): çalan parçanın sıradaki büyük vuruşu, en çok 3 sn
##   hucum.carp()       # c) oyuncu surda: yalnız evre değişir     hucum.sondur()      # d) çekilme: ordu döner, sarsıntı ve bağırış söner
##
## Zaman sabit süreden değil, çalan parçanın yerinden okunur (Audio.muzik_yeri, Audio.VURUS). Parça ya da vuruş tablosu yoksa, sınama saati
## hızlı sarıyorsa oyunun saatiyle aynı aralıklar (YEDEK) işler. Oyuncunun kumandası ve kamerası hiç alınmaz; sarsıntı hafif ve Player.shake'ten geçer.
##
## "ordu": tut(bool), kaldir(n), geri_cekil() bilen kalabalık (level/night_army.gd, level/assault.gd). Şunlar varsa kullanılır: gerilim (0..1),
## nefes (bool: işaret verildi, vuruş bekleniyor), siper_al(p, r) (oraya ok iniyor),
## agi (koşanlar: yer, sayi, dususuyor), vurul(p, r, n), merdiven_tasit(boy, ayak, bitiş) ve tasi (level/hucum_tasi.gd).

const YOL := "res://scripts/level/hucum_ani.gd"
const Assault_ := preload("res://scripts/level/assault.gd")
const Canli := preload("res://scripts/npc/kalabalik_canli.gd")

const AYAR := {
	"ordu": null,
	"oyuncu": null,
	"komutan": null,             # Person: nefeste komutan_yer'e yürür, işaretten önce kolunu kaldırır, kopuşta bağırır
	"komutan_yer": Vector3.INF,
	"zemin": Callable(),         # (x, z) -> y, dünya
	"yon": Vector3.FORWARD,      # hücumun yönü (dünya)
	"muzik": "",                 # Audio.intensity'nin kümesi ("" : çalan küme)
	"duzey": 2,
	"dalga": [2, 2, 3],          # art arda büyük vuruşlarda kalkan dalga sayısı
	"nefes": 6.0,                # sn: işaretten kopuşa en çok bu kadar; büyük vuruş daha uzaksa kopuş ölçü başındadır
	"merdiven": [],              # vuruşta birlikte kalkacak merdivenler (Ladder)
	"merdiven_vurus": 3,         # kaçıncı büyük vuruşta (0: kopuş)
	"tirman": Callable(),        # (lad: Ladder, serbest: bool): o merdivenin tırmananlarını durdurur ya da salar
	"ok": Vector3.INF,           # surdaki okçuların ortası (dünya); INF: ok yağmuru yok
	"ok_en": 26.0,               # m: okların çıktığı sur boyu
	"alevli": 0.3,               # yanan okların payı
	"boru": true,
	"ses_yer": Vector3.INF,      # haykırışın ve borunun geldiği yer (dünya); INF: oyuncunun çevresi (hücumun içinde)
	"saflar": [],                # altlarındaki hazır dizili bölükler de bağırır, silah sallar (Node; kalabalik_canli.gd coskulu)
	"sarsinti": 1.0,             # savunan taraf ovadan uzaktaysa küçük
}
const YEDEK := [4.99, 9.99, 15.0, 21.68, 30.0]      # sn: siege_march'ın kendi aralıkları
## Audio.VURUS'ta olmayan parçaların büyük vuruşları (sn; siege_march'ta aynı ölçüm Audio.VURUS'u ±0,07 sn ile veriyor)
const EK_VURUS := {
	"siege_dread": [3.46, 10.32, 13.74, 20.6, 27.46, 34.32, 41.16, 48.04, 54.88, 61.74, 75.46, 89.28, 102.9],      # 3,42 sn'de bir davul; en ağırları
	"siege_dread_rise": [5.02, 9.8, 14.66, 19.5, 24.26, 36.28, 45.86, 55.52, 62.1, 74.72, 86.16, 98.74],      # 5,02: davullar girer (−28 → −18 dB)
}
## Ölçü başları [ilki, aralık] (sn): büyük vuruşların arası siege_march'ta 22 sn'yi bulur; marş zaten çalarken verilen emirde ordu 10 sn kıpırdamıyordu
const OLCU := {
	"siege_march": [4.99, 1.6667],     # 144 vuruş/dk, dört vuruş; ölçülen dokuz büyük vuruşun sekizi ölçü başında (±0,08 sn), 43,77 bir vuruş sonrasında
	"siege_dread": [3.46, 3.4295],
}
const NEFES_AZ := 1.2            # sn: işaretten hemen sonra gelen vuruş atlanır (bir nefeslik ara)
const DALGA_ARA := [2.5, 8.0]    # sn: iki dalganın arası
const YAKIN := 15.0              # m: ayak sesi ve titreme bu uzaklıktaki koşanlardan
const OK_EN := 64

enum {BOS, BEKLE, NEFES, HUCUM, CARP, SON}
const AD := ["", "bekleyis", "nefes", "hucum", "carpisma", "cekilme"]

signal koptu
signal vurus(no: int)

var ayar := {}
var evre := BOS
var kutle := 0.0                 # 0..1: oyuncunun çevresinden koşup geçenlerin ağırlığı
var _vno := 0                    # kaç büyük vuruş geçti
var _t := 0.0                    # sn: nefesin başından beri (oyun saati)
var _parca := ""
var _parca_sn := 0.0
var _hedef := -1.0               # sn: çalan parçada sıradaki kopuşun ya da dalganın yeri (-1: daha bakılmadı)
var _kitle_t := 0.0
var _kitle_yer := Vector3.ZERO
var _son := PackedVector3Array()      # koşanların bir önceki bakıştaki yeri
var _kosan := PackedInt32Array()      # şu an koşanlar
var _gum_t := 0.0
var _cos_t := 0.0
var _adim_t := 0.0
var _toz: CPUParticles3D
var _merdiven: Array = []        # [Ladder, hucum_tasi'deki no (-1: kendi düğümü), Node3D]
var _kalkti := false
var _rng := RandomNumberGenerator.new()
# ok yağmuru
var _ok_mm: MultiMesh
var _alev_mm: MultiMesh
var _ucan: Array = []            # [sıra, a, v, t, sn, yanar]
var _ok_i := 0
var _ok_t := 0.0
var _yagmur: Array = []          # [kalan sn, yer]


static func kur(host: Node3D, p_ayar: Dictionary) -> Node3D:
	var h: Node3D = (load(YOL) as GDScript).new()
	h.ayar = AYAR.duplicate()
	h.ayar.merge(p_ayar, true)
	h.name = "HucumAni"
	host.add_child(h)
	for k: Node in h.ayar["saflar"]:
		Canli.coskulu(k)
	return h


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_rng.seed = 1453


func _exit_tree() -> void:
	Canli.cosku = 0.0


## Çalan parçanın sıradaki vuruşuna kaç sn var: en_az..en_cok içindeki büyük vuruş, yoksa ölçü başı, o da bilinmiyorsa en_cok; parça tanınmıyorsa -1
static func siradaki(parca: String, sn: float, en_az: float, en_cok: float) -> float:
	var l: Array = Audio.VURUS.get(parca, EK_VURUS.get(parca, []))
	if l.is_empty():
		return -1.0
	for v: float in l:
		if v - sn >= en_az:
			if v - sn <= en_cok:
				return v - sn
			break
	if en_cok == INF:
		return 1000.0      # bu dönüşte büyük vuruş kalmadı
	var o: Array = OLCU.get(parca, [])
	if o.is_empty():
		return en_cok
	return float(o[0]) + ceilf((sn + en_az - float(o[0])) / float(o[1])) * float(o[1]) - sn


## Çalan parçanın sıradaki büyük vuruşunu (en çok `en` sn; daha uzaksa ölçü başını) bekler; parça bilinmiyorsa beklemez
static func vurus_bekle(host: Node, en := 3.0) -> void:
	if Engine.time_scale > 1.05:
		return
	var y: Array = Audio.muzik_yeri()
	var u := siradaki(y[0], y[1], 0.05, en)
	if u > 0.0 and u <= en:
		await host.get_tree().create_timer(u, false).timeout


## Film ve sınama için: evrenin adı ve sayıları
func durum() -> String:
	return "%s vurus=%d kutle=%.2f dusen=%d" % [AD[evre], _vno, kutle, _ucan.size()]


func _ordu() -> Node:
	return ayar["ordu"] if is_instance_valid(ayar["ordu"]) else null


func _y(p: Vector3) -> float:
	return float((ayar["zemin"] as Callable).call(p.x, p.z)) if (ayar["zemin"] as Callable).is_valid() else p.y


# ------------------------------------------------------------------ evreler

func bekle() -> void:
	evre = BEKLE
	Canli.cosku = 0.1
	var o := _ordu()
	if o and o.has_method("tut"):
		o.tut(true)
	for lad: Ladder in ayar["merdiven"]:
		_merdiven_indir(lad)


## İşaret verilir; ön saf ilk büyük vuruşta kopar. ek: ayarın bu dalga için değişenleri
func basla(ek := {}) -> void:
	if evre >= NEFES and evre != SON:
		return
	ayar.merge(ek, true)
	var o := _ordu()
	if evre != BEKLE and o and o.has_method("tut"):
		o.tut(true)
	if evre != BEKLE or ek.has("merdiven"):
		_merdiven.clear()
		_kalkti = false
		for lad: Ladder in ayar["merdiven"]:
			_merdiven_indir(lad)
	evre = NEFES
	if o and "nefes" in o:
		o.nefes = true
	_t = 0.0
	_vno = 0
	Audio.intensity(int(ayar["duzey"]), str(ayar["muzik"]))
	_hedef = -1.0
	if ayar["boru"]:
		var g: Vector3 = _ses_yeri() - (ayar["yon"] as Vector3) * 14.0
		Audio.sfx_at("horn", g + Vector3(0, 2.0, 0), 2.0, 0.96)
	var k: Variant = ayar["komutan"]
	if is_instance_valid(k) and (ayar["komutan_yer"] as Vector3) != Vector3.INF and not Stage.fast():
		_komutan_one(k)


func _komutan_one(k: Person) -> void:
	var yer: Vector3 = ayar["komutan_yer"]
	var u := Vector2(yer.x - k.global_position.x, yer.z - k.global_position.z).length()
	await Stage.walk_on_ground(k, yer, func(x: float, z: float) -> float: return _y(Vector3(x, 0, z)), clampf(u / 2.6, 1.4, 3.4), yer + (ayar["yon"] as Vector3) * 5.0)
	if is_instance_valid(k) and evre == NEFES:
		k.emote("cheer")


func _kop() -> void:
	evre = HUCUM
	var o := _ordu()
	if o and "gerilim" in o:
		o.gerilim = 0.0
	if o and "nefes" in o:
		o.nefes = false
	var p := _ses_yeri()
	var yan := (ayar["yon"] as Vector3).cross(Vector3.UP)
	Audio.sfx_at("hucum", p, 4.0, 1.0)
	for i in 3:
		var q := p + yan * (float(i) - 1.0) * 9.0 + Vector3(0, 1.6, 0)
		get_tree().create_timer(0.12 + i * 0.22, false).timeout.connect(func() -> void: Audio.sfx_at("nara", q, 0.0, _rng.randf_range(0.9, 1.08)))
	_salla(0.3)
	var k: Variant = ayar["komutan"]
	if is_instance_valid(k) and not Stage.fast():
		k.emote("cheer")
	_ok_t = 2.2
	Canli.cosku = 1.0
	_cos_t = 9.0
	koptu.emit()


## no. büyük vuruş (0: kopuş)
func _vur(no: int) -> void:
	if no == 0:
		_kop()
	else:
		if evre == HUCUM:      # dövüşürken kamera vuruşla oynamaz
			_salla(0.14)
		Canli.cosku = 1.0
		_cos_t = 4.0
		vurus.emit(no)
	var o := _ordu()
	var d: Array = ayar["dalga"]
	if o and no < d.size():
		o.kaldir(int(d[no]))
	if o and no == maxi(d.size() - 1, 0) and o.has_method("tut"):
		o.tut(false)      # bundan sonra dalgalar kendi sırasıyla kalkar
	if no >= int(ayar["merdiven_vurus"]) and not _kalkti:
		merdivenler()


func carp() -> void:
	if evre == NEFES:
		_hedef = -1.0
		_vur(0)
		_vno = maxi(_vno, 1)
	if evre == HUCUM:
		evre = CARP
	if not _kalkti:
		merdivenler()


func sondur() -> void:
	evre = SON
	Canli.cosku = 0.0
	_yagmur.clear()
	var o := _ordu()
	if o:
		if "gerilim" in o:
			o.gerilim = 0.0
		if o.has_method("geri_cekil"):
			o.geri_cekil()


# ------------------------------------------------------------------ vuruş

## Sıradaki vuruş geldi mi (0 ya da 1). Kaynak: çalan parçanın yeri; yoksa oyun saati
func _gecen() -> int:
	var y: Array = Audio.muzik_yeri()
	var sn := float(y[1])
	var yeni: bool = y[0] != _parca or sn < _parca_sn - 0.25 or _hedef < 0.0      # parça değişti, başa döndü ya da dalga yeni kalktı
	_parca = y[0]
	_parca_sn = sn
	if yeni:
		var son := maxi((ayar["dalga"] as Array).size() - 1, int(ayar["merdiven_vurus"]))
		var u := siradaki(_parca, sn, maxf(NEFES_AZ - _t, 0.05), maxf(float(ayar["nefes"]) - _t, 0.05)) if evre == NEFES \
			else siradaki(_parca, sn, DALGA_ARA[0], DALGA_ARA[1] if _vno <= son else INF)      # hepsi kalktıktan sonra yalnız büyük vuruşlar
		_hedef = sn + u if u >= 0.0 else -1.0
	if _hedef < 0.0 or Engine.time_scale > 1.05:
		var n := 0
		for v: float in YEDEK:
			if v <= _t:
				n += 1
		return mini(maxi(n - _vno, 0), 1)
	if sn < _hedef:
		return 0
	_hedef = -1.0
	return 1


func _process(delta: float) -> void:
	if evre == BOS:
		return
	if evre == NEFES or evre == HUCUM or evre == CARP:
		_t += delta
		var n := _gecen()
		if evre == NEFES:
			var o := _ordu()
			if o and "gerilim" in o:
				o.gerilim = smoothstep(1.2, 4.6, _t)
			if n == 0 and _t > float(ayar["nefes"]) + 1.0:
				n = 1
				_hedef = -1.0
		for _i in n:
			_vur(_vno)
			_vno += 1
		_ok_yagmuru(delta)
		if evre == NEFES:
			Canli.cosku = 0.12 + 0.5 * smoothstep(2.0, 5.0, _t)
		else:      # her büyük vuruşta kalanlar yeniden coşar, arada yarısı soluklanır
			_cos_t -= delta
			if _cos_t <= 0.0:
				Canli.cosku = 0.5
	if evre >= HUCUM:
		_kitle(delta)
	if not _ucan.is_empty():
		_oklar(delta)


# ------------------------------------------------------------------ yerin titremesi, ayak sesi, toz

func _orta() -> Vector3:
	var p: Variant = ayar["oyuncu"]
	return (p as Node3D).global_position if is_instance_valid(p) else Vector3.ZERO


func _ses_yeri() -> Vector3:
	return ayar["ses_yer"] if (ayar["ses_yer"] as Vector3) != Vector3.INF else _orta()


func _salla(g: float) -> void:
	var p: Variant = ayar["oyuncu"]
	if is_instance_valid(p) and p.has_method("shake"):
		p.shake(g * float(ayar["sarsinti"]))


## Yakından koşup geçenler: yer titrer, ayak sesleri ve zırh şakırtısı kütleye dönüşür, toz kalkar. Koşan yoksa hiçbiri yoktur
func _kitle(delta: float) -> void:
	_kitle_t -= delta
	var o := _ordu()
	var agi: Node = o.get("agi") if o else null
	if _kitle_t <= 0.0:
		_kitle_t = 0.25
		var n := 0
		var top := Vector3.ZERO
		if is_instance_valid(agi):
			var kp := _orta()
			if _son.size() != agi.sayi():
				_son.resize(agi.sayi())
			_kosan.clear()
			for no in agi.sayi():
				var q: Vector3 = agi.yer(no)
				if _son[no].distance_squared_to(q) > 0.2 and not agi.dususuyor(no):      # 0,25 sn'de 45 cm'den çok
					_kosan.append(no)
					if absf(q.x - kp.x) < YAKIN and absf(q.z - kp.z) < YAKIN:
						n += 1
						top += q
				_son[no] = q
		if n > 0:
			_kitle_yer = top / n
		kutle = lerpf(kutle, clampf(n / 26.0, 0.0, 1.0), 0.45)
	if kutle < 0.03:
		if _toz:
			_toz.emitting = false
		return
	_salla(0.05 + 0.11 * kutle)
	_gum_t -= delta
	if _gum_t <= 0.0:
		_gum_t = _rng.randf_range(1.9, 2.5)
		Audio.sfx_at("gumbur", _kitle_yer, lerpf(-14.0, -2.0, kutle), _rng.randf_range(1.15, 1.35))
	_adim_t -= delta
	if _adim_t <= 0.0:
		_adim_t = lerpf(0.22, 0.09, kutle)
		var p := _kitle_yer + Vector3(_rng.randf_range(-6.0, 6.0), 0.1, _rng.randf_range(-6.0, 6.0))
		Audio.sfx_at("zirh" if _rng.randf() < 0.25 else "camur", p, lerpf(-12.0, -4.0, kutle), _rng.randf_range(0.8, 1.15))
	if _toz == null:
		_toz = Vfx.dust_trail(self, Vector3.ZERO, Vector3(6.0, 0.15, 4.5), Color(0.5, 0.44, 0.36, 0.3))
		_toz.amount = 40
		_toz.lifetime = 1.5
	_toz.global_position = _kitle_yer + Vector3(0, 0.25, 0)
	_toz.emitting = kutle > 0.12


# ------------------------------------------------------------------ merdivenler

## Merdiven sura dayalı başlamaz: ya bir dalga omuzlayıp getirir ya da ayağında, ovaya uzatılmış yatar. Tırmananları dibinde bekler
func _merdiven_indir(lad: Ladder) -> void:
	if Stage.fast():
		lad.visible = true
		return
	lad.visible = false
	var t := ayar["tirman"] as Callable
	if t.is_valid():
		t.call(lad, false)
	var bitis := Transform3D(lad.global_transform.basis * Basis.from_euler(Vector3(deg_to_rad(-lad.tilt), 0, 0)), lad.global_position)
	var o := _ordu()
	var no := -1
	if o and o.has_method("merdiven_tasit"):
		no = o.merdiven_tasit(lad.height, lad.global_position, bitis, lad.color, lad.aralik)
	if no < 0 and o and is_instance_valid(o.get("tasi")):      # yakında dalga yok: ayağında yerde yatar
		no = o.tasi.merdiven(lad.height, PackedInt32Array(), lad.global_position, bitis, lad.color, lad.aralik)
	_merdiven.append([lad, no])


func merdivenler() -> void:
	_kalkti = true
	var o := _ordu()
	for i in _merdiven.size():
		var lad: Ladder = _merdiven[i][0]
		var no: int = _merdiven[i][1]
		var bitince := func() -> void:
			if is_instance_valid(lad):
				lad.visible = true
				if (ayar["tirman"] as Callable).is_valid():
					(ayar["tirman"] as Callable).call(lad, true)
		if no >= 0 and o:
			o.tasi.merdiven_kaldir(no, _rng.randf_range(0.0, 0.3), bitince)
		else:
			bitince.call()


# ------------------------------------------------------------------ surdan ok yağmuru

## Birkaç saniyede bir, koşanların önüne ve üstüne bir yaylım iner; inen yaylım koşanlardan birkaçını düşürür. Oyuncuya dokunmaz
func _ok_yagmuru(delta: float) -> void:
	if (ayar["ok"] as Vector3) == Vector3.INF or evre != HUCUM and evre != CARP:
		return
	_ok_t -= delta
	if _ok_t <= 0.0:
		_ok_t = _rng.randf_range(2.6, 4.4)
		var h := _ok_hedefi()
		if h != Vector3.INF:
			_yaylim(h, 16)
	for i in range(_yagmur.size() - 1, -1, -1):
		_yagmur[i][0] = float(_yagmur[i][0]) - delta
		if float(_yagmur[i][0]) <= 0.0:
			var o := _ordu()
			var p: Vector3 = _yagmur[i][1]
			_yagmur.remove_at(i)
			if o and o.has_method("vurul"):
				if o.vurul(p, 4.0, _rng.randi_range(1, 3)) > 0:
					Audio.sfx_at("bagir", p + Vector3.UP, -3.0, _rng.randf_range(0.8, 1.0))


## Oyuncunun önündeki koşanların ortası (biraz ilerisi): yaylım bakılan yere iner, oyuncunun dibine değil
func _ok_hedefi() -> Vector3:
	var o := _ordu()
	var agi: Node = o.get("agi") if o else null
	if not is_instance_valid(agi) or _kosan.is_empty():
		return Vector3.INF
	var kp := _orta()
	var yon: Vector3 = ayar["yon"]
	var iyi := Vector3.INF
	var puan := INF
	for _k in 24:
		var q: Vector3 = agi.yer(_kosan[_rng.randi() % _kosan.size()]) + yon * 5.0
		var u := q.distance_to(kp)
		if u < 7.0 or (q - kp).dot(yon) < 2.0:
			continue
		if u < puan:
			puan = u
			iyi = q
	return iyi


func _yaylim(h: Vector3, n: int) -> void:
	if _ok_mm == null:
		_ok_mm = _mm(Assault_.arrow_mesh(), Crowd.material(), OK_EN)
		_alev_mm = _mm(Vfx.koz(0.09, Color(1.0, 0.55, 0.18), 2.2), null, OK_EN)
	var sur: Vector3 = ayar["ok"]
	var yan := (ayar["yon"] as Vector3).cross(Vector3.UP)
	var sure := 1.5
	Audio.sfx_at("yay", sur + yan * clampf((h - sur).dot(yan), -float(ayar["ok_en"]), float(ayar["ok_en"])), 2.0, 0.95)
	for i in n:
		var a := sur + yan * (clampf((h - sur).dot(yan), -float(ayar["ok_en"]), float(ayar["ok_en"])) + _rng.randf_range(-9.0, 9.0)) + Vector3(0, _rng.randf_range(0.6, 1.4), 0)
		var r := sqrt(_rng.randf()) * 4.5
		var c := _rng.randf() * TAU
		var b := h + Vector3(cos(c) * r, 0, sin(c) * r)
		b.y = _y(b)
		var sn := sure * _rng.randf_range(0.9, 1.15)
		var v := (b - a) / sn
		v.y += 0.5 * 9.8 * sn
		var sira := _ok_i
		_ok_i = (_ok_i + 1) % OK_EN
		for k in range(_ucan.size() - 1, -1, -1):
			if _ucan[k][0] == sira:
				_ucan.remove_at(k)
		_ucan.append([sira, a, v, -_rng.randf_range(0.0, 0.25), sn, _rng.randf() < float(ayar["alevli"])])
	_yagmur.append([sure + 0.1, h])
	get_tree().create_timer(sure - 0.35, false).timeout.connect(func() -> void:
		Audio.sfx_at("ok_gec", h + Vector3(0, 2.5, 0), -2.0, _rng.randf_range(0.95, 1.1))
		var o := _ordu()
		if o and o.has_method("siper_al"):      # vınlamayı duyan siner
			o.siper_al(h, 6.0))


func _oklar(delta: float) -> void:
	for k in range(_ucan.size() - 1, -1, -1):
		var o: Array = _ucan[k]
		o[3] = float(o[3]) + delta
		var t: float = o[3]
		if t < 0.0:
			continue
		var bitti := t >= float(o[4])
		t = minf(t, float(o[4]))
		var v: Vector3 = o[2] + Vector3(0, -9.8 * t, 0)
		var p: Vector3 = o[1] + (o[2] as Vector3) * t + Vector3(0, -4.9 * t * t, 0)
		var z := v.normalized()
		var x := Vector3.UP.cross(z).normalized()
		var tr := Transform3D(Basis(x, z.cross(x), z), p - (z * 0.3 if bitti else Vector3.ZERO))
		_ok_mm.set_instance_transform(o[0], tr)
		_alev_mm.set_instance_transform(o[0], Transform3D(Basis.IDENTITY, p + z * 0.4) if o[5] and not bitti else GIZLI)
		if bitti:
			if int(o[0]) % 4 == 0:
				Audio.sfx_at("ok_yer", p, -8.0, _rng.randf_range(0.9, 1.2))
				Vfx.dust(self, p, 0.25)
			_ucan.remove_at(k)


const GIZLI := Transform3D(Vector3(0.001, 0, 0), Vector3(0, 0.001, 0), Vector3(0, 0, 0.001), Vector3(0, -300, 0))

func _mm(ag: Mesh, mal: Material, n: int) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = ag
	m.instance_count = n
	for i in n:
		m.set_instance_transform(i, GIZLI)
	m.custom_aabb = AABB(Vector3(-400, -40, -400), Vector3(800, 120, 800))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	if mal != null:
		mi.material_override = mal
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	add_child(mi)
	return m
