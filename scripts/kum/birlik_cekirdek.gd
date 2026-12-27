extends RefCounted
## BİRLİK ÇEKİRDEĞİ: iki (ya da daha çok) tarafın birlikleri kendi başına savaşır. Yalnız veri: sahne düğümü, ses, model yok.
##   var c := Cekirdek.new(tohum, alan)                       # alan: birlik_alan.gd
##   var b := c.birim_ekle(tur_verisi, "a", 40, Vector2(0, 20), PI, {"duzen": "saf", "general": true})
##   c.adim()                                                 # 0,1 sn ilerler (10 Hz); c.olaylar: o adımda olanlar
## Aynı tohum ve aynı emirler → aynı sonuç (c.karma()). Sayılar tür verisinden (birlik_veri/*.json) okunur; burada taraf, yıl
## ya da ordu adına göre koşul YOKTUR. adim() iş parçacığında koşabilir: sahneye dokunmaz.

const Alan := preload("res://scripts/kum/birlik_alan.gd")
const DT := 0.1

## Askerin hâli
enum { DUR, YURU, NISAN, ATES, VUR, SAVUN, COMEL, IRKIL, KAC, OLU, SEVIN, SOLUK }
## Birliğin durumu
enum { B_BEKLE, B_ILERLE, B_ATES, B_HUCUM, B_TUT, B_CEKIL, B_BOZGUN, B_TOPLAN, B_YOK }
const DURUM_ADI := ["bekle", "ilerle", "ates", "hucum", "tut", "cekil", "bozgun", "toplan", "yok"]
const DUZENLER := ["saf", "kol", "kare", "daginik"]
enum { ROL_ER, ROL_SANCAK, ROL_CAVUS, ROL_TOPCU, ROL_DAVUL }

const OYUNCU := -2                # hedef[i] bu ise asker oyuncuya nişan almıştır
const OYUNCU_NISAN_EN_COK := 2    # aynı anda oyuncuya nişan alan (Nisanci ile aynı)
const OYUNCU_ARA := 0.9           # oyuncuya giden iki atış arası en az (sn)
const OYUNCU_VURAN := 2           # aynı anda oyuncuyla dövüşen
const ARALA_TUR := 5               # sıkışan yaya bir adımda en çok bu kadar kez daha aralanır
const HUCRE := 1.5                # komşu ızgarası (m); alanın hücresiyle aynı
const YON_HIZ := 5.0              # askerin dönüşü (rad/sn)
const YORUL := 0.006              # koşarken saniyede yorgunluk
const DINLEN := 0.01
const KACAN_PAY := 0.6            # ayaktakilerin bu kadarı kaçıyorsa birlik bozulur
const KAYIP_TAVAN := 1.55         # kaybın moral tavanını düşürme payı
const ATLI_KORKU := 26.0          # hücum eden süvari bu kadar yaklaşınca piyadenin yüreği oynar (m)
const HIZLI_ISABET := 0.6         # koşan ata isabet payı
const TOPLAN_UZAK := 42.0         # bozulan birlik düşmandan bu kadar uzaklaşınca toplanabilir (m)


class Birim:
	var no := 0
	var ad := ""
	var tur: Dictionary
	var taraf := 0
	var askerler := PackedInt32Array()
	var ilk := 0
	var ayakta := 0
	var kacan := 0
	var durum := 0
	var durum_t := 0.0
	var moral := 100.0
	var general := true
	var emirli := false            # süren emir var: general karışmaz
	var ates_kip := "serbest"      # serbest | salvo | yok
	var oyuncu := 0                # oyuncuya: 0 karışmaz, 1 düşman, -1 dost
	var duzen := "saf"
	var duzen_istek := "saf"
	var kolon := 1
	var yuva := PackedVector2Array()
	var yuva_bak := PackedFloat32Array()
	var er_yuva := 0               # sancaktar ve çavuş yuvaları bundan sonra
	var on_y := 0.0                # ön safın yeri (yerel)
	var mer := Vector2.ZERO        # düzenin çapası
	var bas := 0.0                 # baktığı yön (rad; atan2(x, z))
	var ort := Vector2.ZERO        # ayaktakilerin ortası
	var yaricap := 4.0
	var git := Vector2.ZERO
	var git_bas := NAN
	var hedef := -1                # saldırılan / ateş edilen birim
	var dagilma := 0.0             # yuvadan ortalama uzaklık (m)
	var temas := 0
	var akis := PackedFloat32Array()
	var akis_hedef := Vector2.INF
	var ev := Vector2.ZERO         # bozulunca kaçtığı, toplandığı yer
	var sancak := -1
	var cavus := -1
	var salvo := 0
	var salvo_t := 0.0
	var ates_alti := 0.0           # son saniyelerde gelen ateş (söner)
	var bosluk := false            # saflarda boş yuva var
	var toplanma := 0
	var yandan := Vector2.INF      # süvarinin dolanma noktası
	var hucum_t := 0.0
	var dinlen_t := 0.0
	var toplar: Array = []         # topçu: {yan, poz, yon, dolu, faz, t, er}
	# Tür verisinden (döngüde sözlük okunmasın)
	var v_yuru := 1.4
	var v_kosar := 2.5
	var v_hucum := 4.2
	var v_kac := 4.4
	var y_cap := 0.42
	var saldiri := 0.5
	var savunma := 0.5
	var erim := 1.6
	var vurus_sn := 1.8
	var hasar := Vector2(25, 45)
	var zirh := 0.0
	var kalkan := 0.0
	var cesaret := 0.6
	var disiplin := 0.6
	var binek := false
	var bin_karsi := 1.0
	var carpma := 0.0
	var uzak := false
	var u_menzil := 0.0
	var u_etkili := 0.0
	var u_isabet := 0.0
	var u_hasar := Vector2.ZERO
	var u_doldur := 5.0
	var u_nisan := 1.4
	var u_saf := 2
	var u_kavis := false
	var u_hiz := 45.0
	var u_yururken := false
	var u_mermi := -1
	var u_silah := ""
	var top_veri := {}
	var aralik := Vector2(0.9, 1.2)
	var en_az := Vector2(0.7, 0.9)      # iki asker arası en az (m): yan yana, arka arkaya; veride "duzen": {"en_az": [x, y]}
	var derinlik := 3
	var kare_olur := false
	var cekilir := false
	var ana_duzen := "saf"


var alan: Alan
var rng := RandomNumberGenerator.new()
var tik := 0
var bitti := false
var kazanan := ""
var taraflar: Array[String] = []
var dusman := {}                   # taraf adı -> Array (düşman taraf adları); yoksa farklı taraf düşmandır
var birimler: Array[Birim] = []
var olaylar: Array = []            # bu adımda olanlar: [tür, …] (bkz. _olay çağrıları)

# Asker dizileri
var n := 0
var poz := PackedVector2Array()
var onceki := PackedVector2Array()
var hiz := PackedVector2Array()
var yon := PackedFloat32Array()
var yon_once := PackedFloat32Array()
var bak := PackedFloat32Array()     # boştayken bakındığı ek açı
var bak_t := PackedFloat32Array()
var birim_no := PackedInt32Array()
var yuva_no := PackedInt32Array()
var rol := PackedInt32Array()
var can := PackedFloat32Array()
var yurek := PackedFloat32Array()   # -1..1: kişiden kişiye cesaret farkı
var yorgun := PackedFloat32Array()
var durum := PackedInt32Array()
var sure := PackedFloat32Array()    # hâlin kalan süresi
var dolu := PackedFloat32Array()    # doldurmanın kalanı (0: silah dolu)
var mermi := PackedInt32Array()
var hedef := PackedInt32Array()
var vurdu := PackedInt32Array()     # bu vuruş çözüldü mü
var temasta := PackedInt32Array()

# Oyuncu
var oy_var := false
var oy_poz := Vector2.ZERO
var _oy_son := -100.0
var _oy_nisan := 0
var _oy_vuran := 0

var _bas := PackedInt32Array()
var _sonra := PackedInt32Array()
var _sikisan := PackedInt32Array()      # bu adımda biriyle iç içe kalan yayalar (_arala bir daha açar)
var _emirler: Array = []
var _varis := {}                    # adım -> [[hedef asker, yer, atan birim, zar, tür, çıkış]…]
var _bitis_t := 0.0


func _init(tohum := 1, p_alan: Alan = null) -> void:
	rng.seed = tohum
	alan = p_alan if p_alan != null else Alan.duz(Rect2(-90, -90, 180, 180))
	_bas.resize(alan.en * alan.boy)


# ------------------------------------------------------------------ kurma

func taraf_no(ad: String) -> int:
	var t := taraflar.find(ad)
	if t < 0:
		taraflar.append(ad)
		t = taraflar.size() - 1
	return t


func dusman_mi(a: int, b: int) -> bool:
	if a == b:
		return false
	if dusman.is_empty():
		return true
	var l = dusman.get(taraflar[a])
	return taraflar[b] in l if l is Array else true


static func _v2(a: Variant, y: Vector2) -> Vector2:
	return Vector2(float(a[0]), float(a[1])) if a is Array and (a as Array).size() >= 2 else y


static func _sozluk(a: Variant) -> Dictionary:
	return a if a is Dictionary else {}


## Tür verisinden birlik ekler. bas: baktığı yön (rad). sec: duzen, en (cephe, m), general, ates, oyuncu (0/1/-1), ad
func birim_ekle(tur: Dictionary, taraf: String, sayi: int, yer: Vector2, bas: float, sec := {}) -> Birim:
	var b := Birim.new()
	b.no = birimler.size()
	b.ad = str(sec.get("ad", ""))
	b.tur = tur
	b.taraf = taraf_no(taraf)
	b.general = bool(sec.get("general", true))
	b.oyuncu = int(sec.get("oyuncu", 0))
	var hz := _sozluk(tur.get("hiz"))
	b.v_yuru = float(hz.get("yuru", 1.4))
	b.v_kosar = float(hz.get("kosar", 2.5))
	b.v_hucum = float(hz.get("hucum", 4.2))
	b.v_kac = float(hz.get("kac", 4.4))
	b.y_cap = float(tur.get("cap", 0.42))
	b.zirh = float(tur.get("zirh", 0.0))
	b.kalkan = float(tur.get("kalkan", 0.0))
	b.cesaret = float(tur.get("cesaret", 0.6))
	b.disiplin = float(tur.get("disiplin", 0.6))
	b.binek = bool(tur.get("binek", false))
	b.cekilir = bool(tur.get("cekilir", false))
	b.moral = 60.0 + 40.0 * b.cesaret
	var yk := _sozluk(tur.get("yakin"))
	b.saldiri = float(yk.get("saldiri", 0.5))
	b.savunma = float(yk.get("savunma", 0.5))
	b.erim = float(yk.get("erim", 1.6))
	b.vurus_sn = float(yk.get("vurus_sn", 1.8))
	b.hasar = _v2(yk.get("hasar"), Vector2(25, 45))
	b.bin_karsi = float(yk.get("binek_karsi", 1.0))
	b.carpma = float(yk.get("carpma", 0.0))
	var uz := _sozluk(tur.get("uzak"))
	b.uzak = not uz.is_empty()
	if b.uzak:
		b.u_menzil = float(uz.get("menzil", 80))
		b.u_etkili = float(uz.get("etkili", b.u_menzil * 0.6))
		b.u_isabet = float(uz.get("isabet", 0.3))
		b.u_hasar = _v2(uz.get("hasar"), Vector2(40, 80))
		b.u_doldur = float(uz.get("doldur_sn", 6.0))
		b.u_nisan = float(uz.get("nisan_sn", 1.4))
		b.u_saf = int(uz.get("atis_saf", 2))
		b.u_kavis = bool(uz.get("kavisli", false))
		b.u_hiz = float(uz.get("hiz", 45))
		b.u_yururken = bool(uz.get("yururken_doldurur", false))
		b.u_mermi = int(uz.get("mermi", -1))
		b.u_silah = str(uz.get("silah", "yay"))
	b.top_veri = _sozluk(tur.get("top"))
	b.ates_kip = str(sec.get("ates", uz.get("kip", "serbest")))
	var dz := _sozluk(tur.get("duzen"))
	b.en_az = _v2(dz.get("en_az"), b.en_az)
	b.aralik = _v2(dz.get("aralik"), b.aralik).max(b.en_az)
	b.derinlik = maxi(1, int(dz.get("derinlik", 3)))
	b.kare_olur = bool(dz.get("kare", false))
	b.ana_duzen = str(dz.get("varsayilan", "saf"))
	b.duzen_istek = str(sec.get("duzen", b.ana_duzen))
	if not b.duzen_istek in DUZENLER:
		b.duzen_istek = b.ana_duzen
	b.duzen = b.duzen_istek
	b.kolon = maxi(1, roundi(float(sec["en"]) / _aralik(b).x)) if float(sec.get("en", 0.0)) > 0.0 else 0
	b.mer = yer
	b.ort = yer
	b.bas = bas
	b.git = yer
	b.git_bas = bas
	b.ev = yer - _yone(bas) * 30.0
	b.ilk = maxi(1, sayi)
	birimler.append(b)
	for k in b.ilk:
		b.askerler.append(_asker_ekle(b))
	b.ayakta = b.ilk
	# Sancaktar, çavuş, davulcu: en az 8 kişilik birlikte
	var rb: Array = dz.get("rutbe", ["sancaktar", "cavus"])
	if b.ilk >= 8:
		if "sancaktar" in rb:
			b.sancak = b.askerler[0]
			rol[b.sancak] = ROL_SANCAK
		if "cavus" in rb:
			b.cavus = b.askerler[1]
			rol[b.cavus] = ROL_CAVUS
		if "davulcu" in rb and b.ilk >= 24:
			rol[b.askerler[2]] = ROL_DAVUL
	if not b.top_veri.is_empty():
		var ad := clampi(b.ilk / maxi(2, int(b.top_veri.get("murettebat", 5))), 1, 8)
		var ara := float(b.top_veri.get("ara", 9.0))
		for k in ad:
			b.toplar.append({"yan": (float(k) - float(ad - 1) * 0.5) * ara, "poz": yer, "yon": bas,
				"dolu": rng.randf_range(0.0, 0.5) * float(b.top_veri.get("doldur_sn", 25)), "faz": 0, "t": 0.0, "er": 0})
	_duzen_kur(b)
	for i in b.askerler:
		poz[i] = _yuva_yeri(b, i)
		onceki[i] = poz[i]
		yon[i] = wrapf(bas + b.yuva_bak[yuva_no[i]], -PI, PI)
		yon_once[i] = yon[i]
	_topu_yerlestir(b, true)
	return b


func _asker_ekle(b: Birim) -> int:
	poz.append(b.mer)
	onceki.append(b.mer)
	hiz.append(Vector2.ZERO)
	yon.append(b.bas)
	yon_once.append(b.bas)
	bak.append(0.0)
	bak_t.append(rng.randf_range(0.5, 6.0))
	birim_no.append(b.no)
	yuva_no.append(0)
	rol.append(ROL_TOPCU if not b.top_veri.is_empty() else ROL_ER)
	can.append(float(b.tur.get("can", 100.0)))
	yurek.append(rng.randf_range(-1.0, 1.0))
	yorgun.append(0.0)
	durum.append(DUR)
	sure.append(0.0)
	dolu.append(0.0 if rng.randf() < 0.75 else rng.randf_range(0.2, 1.0) * b.u_doldur)
	mermi.append(b.u_mermi)
	hedef.append(-1)
	vurdu.append(0)
	temasta.append(0)
	n += 1
	_sonra.resize(n)
	return n - 1


static func _yone(a: float) -> Vector2:
	return Vector2(sin(a), cos(a))


static func _aci(v: Vector2) -> float:
	return atan2(v.x, v.y)


## Yerel düzen noktası (x: yana, y: öne) → dünya farkı
static func _don(v: Vector2, a: float) -> Vector2:
	var s := sin(a)
	var c := cos(a)
	return Vector2(v.x * c + v.y * s, -v.x * s + v.y * c)


static func _aralik(b: Birim) -> Vector2:
	return b.aralik * 2.4 if b.duzen == "daginik" else b.aralik


func _kolon(b: Birim, er: int) -> int:
	if b.duzen == "kol":
		return clampi(4, 1, maxi(er, 1))
	if b.kolon > 0 and b.duzen == "saf":
		return clampi(b.kolon, 1, maxi(er, 1))
	return clampi(maxi(ceili(float(er) / float(b.derinlik)), mini(er, 4)), 1, maxi(er, 1))


## Düzenin yuvaları: safta duran asker sayısı kadar. İlk yuvalar ön saf.
func _duzen_kur(b: Birim) -> void:
	var say := 0
	for i in b.askerler:
		if _safta(i):
			say += 1
	var ar := _aralik(b)
	var yv := PackedVector2Array()
	var yb := PackedFloat32Array()
	var ozel := 0
	for i in [b.sancak, b.cavus]:
		if i >= 0 and _safta(i):
			ozel += 1
	var er := maxi(say - ozel, 0)
	if not b.toplar.is_empty():
		# Topçu: her topun çevresinde mürettebat (namlunun yanında ve arkasında; ağzın önünde kimse yok)
		var yer := [Vector2(-1.15, 0.35), Vector2(1.15, 0.35), Vector2(-1.25, -0.9), Vector2(1.25, -0.9), Vector2(0.55, -2.4), Vector2(-0.9, -3.1),
			Vector2(1.5, -3.4), Vector2(-2.1, -2.2)]
		for k in er:
			var t: Dictionary = b.toplar[k % b.toplar.size()]
			var s := k / b.toplar.size()
			var y: Vector2 = yer[s % yer.size()] + Vector2(0, -1.4 * float(s / yer.size()))
			yv.append(y + Vector2(float(t["yan"]), 0))
			yb.append(clampf(-y.x * 0.7, -1.2, 1.2) if y.y > -2.0 else 0.0)
	elif b.duzen == "kare" and er >= 16:
		var saf := 3 if er >= 60 else 2
		var m := ceili(float(er) / float(4 * saf))
		var ic := float(m) * ar.x * 0.5 + 0.2
		for r in saf:
			for j in m:
				for s in 4:
					if yv.size() >= er:
						break
					yv.append(_don(Vector2((float(j) - float(m - 1) * 0.5) * ar.x, ic + float(saf - 1 - r) * maxf(ar.y * 0.85, b.en_az.y)), float(s) * PI * 0.5))
					yb.append(wrapf(float(s) * PI * 0.5, -PI, PI))
	else:
		var kol := _kolon(b, er)
		if b.duzen == "saf" and b.kolon <= 0:
			b.kolon = kol          # cephe sabit kalır: kayıpta arka saflar öne geçer
		var saf := ceili(float(er) / float(kol))
		for k in er:
			var r := k / kol
			var bu := mini(kol, er - r * kol)
			var p := Vector2((float(k % kol) - float(bu - 1) * 0.5) * ar.x, (float(saf - 1) * 0.5 - float(r)) * ar.y)
			if b.duzen == "daginik":
				p += Vector2(rng.randf_range(-0.8, 0.8) + (ar.x * 0.5 if r % 2 == 1 else 0.0), rng.randf_range(-0.9, 0.9))
			else:
				var oyna := ((ar - b.en_az) * 0.5).clamp(Vector2.ZERO, Vector2(0.07, 0.09))      # sapma en az aralığı bozmaz
				p += Vector2(rng.randf_range(-oyna.x, oyna.x), rng.randf_range(-oyna.y, oyna.y))
			yv.append(p)
			yb.append(0.0)
	var ust := 0.0
	var yan := 0.0
	for p in yv:
		ust = maxf(ust, p.y)
		yan = maxf(yan, absf(p.x))
	b.er_yuva = yv.size()
	b.on_y = ust
	# Sancaktar: safta ön orta, karede ve topçuda içeride. Çavuş: sağ uçta
	for i in [b.sancak, b.cavus]:
		if i >= 0 and _safta(i):
			var s: bool = i == b.sancak
			var y := Vector2(0, ust + 1.5) if s else Vector2(-yan - 1.3, ust - 0.3)
			if b.duzen == "kare":
				y = Vector2(0.5, -0.4) if s else Vector2(-1.1, 0.5)
			elif not b.toplar.is_empty():
				y = Vector2(0.6, -5.2) if s else Vector2(-1.6, -4.4)
			yv.append(y)
			yb.append(0.0)
	b.yuva = yv
	b.yuva_bak = yb
	b.yaricap = maxf(Vector2(yan, ust).length(), 2.0)
	_yerlestir(b)


## Kim hangi yuvaya: ilerideki öne, yandaki yana (yollar kesişmez). Dönüşte, kayıpta ve düzen değişince çağrılır
func _yerlestir(b: Birim) -> void:
	var erler: Array = []
	var k := b.er_yuva
	for i in [b.sancak, b.cavus]:
		if i >= 0 and _safta(i):
			yuva_no[i] = mini(k, b.yuva.size() - 1)
			k += 1
	for i in b.askerler:
		if _safta(i) and i != b.sancak and i != b.cavus:
			erler.append(i)
	b.bosluk = false
	if erler.is_empty() or b.er_yuva <= 0:
		return
	if b.duzen == "kare" or not b.toplar.is_empty():
		# En yakın boş yuva (sıra: yuvadan askere)
		var bos := erler.duplicate()
		for y in mini(b.er_yuva, erler.size()):
			var h := b.mer + _don(b.yuva[y], b.bas)
			var iyi := 0
			var u := INF
			for q in bos.size():
				var u2 := poz[bos[q]].distance_squared_to(h)
				if u2 < u:
					u = u2
					iyi = q
			yuva_no[bos[iyi]] = y
			bos.remove_at(iyi)
		return
	var on := _yone(b.bas)
	var sag := _don(Vector2.RIGHT, b.bas)
	var ileri := {}
	var yana := {}
	for i: int in erler:
		ileri[i] = (poz[i] - b.mer).dot(on)
		yana[i] = (poz[i] - b.mer).dot(sag)
	erler.sort_custom(func(x: int, y: int) -> bool: return ileri[x] > ileri[y] if ileri[x] != ileri[y] else x < y)
	var kol := _kolon(b, erler.size())
	k = 0
	while k < erler.size():
		var saf := erler.slice(k, k + kol)
		saf.sort_custom(func(x: int, y: int) -> bool: return yana[x] < yana[y] if yana[x] != yana[y] else x < y)
		for j in saf.size():
			yuva_no[saf[j]] = mini(k + j, b.er_yuva - 1)
		k += kol


func _safta(i: int) -> bool:
	return durum[i] != OLU and durum[i] != KAC and durum[i] != SOLUK


func _yuva_yeri(b: Birim, i: int) -> Vector2:
	return b.mer + _don(b.yuva[mini(yuva_no[i], b.yuva.size() - 1)], b.bas) if not b.yuva.is_empty() else b.mer


# ------------------------------------------------------------------ emirler (adım başında uygulanır)

func emir(b: Birim, tip: String, a: Variant = null, ek: Variant = null) -> void:
	_emirler.append([b, tip, a, ek])


func _emir_uygula() -> void:
	for e: Array in _emirler:
		var b: Birim = e[0]
		if b.durum == B_YOK or b.durum == B_BOZGUN:
			continue
		match str(e[1]):
			"git":
				b.emirli = true
				b.hedef = -1
				b.git = alan.yakin_acik(e[2])
				var y: Vector2 = b.git - b.ort
				b.git_bas = _aci(y) if y.length() > 2.0 else b.bas
				if str(e[3]) in DUZENLER:
					b.duzen_istek = str(e[3])
				_gec(b, B_ILERLE)
			"saldir":
				if int(e[2]) >= 0 and int(e[2]) < birimler.size():
					b.emirli = true
					b.hedef = int(e[2])
					_gec(b, B_ILERLE)
			"tut":
				b.emirli = true
				b.git = b.mer
				b.git_bas = b.bas
				_gec(b, B_TUT)
			"ates":
				b.ates_kip = str(e[2])
				b.salvo = 0
			"duzen":
				if str(e[2]) in DUZENLER:
					b.duzen_istek = str(e[2])
			"cekil":
				b.emirli = true
				b.git = alan.yakin_acik(e[2] if e[2] is Vector2 else b.ort - _yone(b.bas) * 25.0)
				b.git_bas = b.bas
				_gec(b, B_CEKIL)
			"general":
				b.general = bool(e[2])
				b.emirli = not b.general
	_emirler.clear()


func _gec(b: Birim, d: int) -> void:
	if b.durum == d:
		return
	_olay(["durum", b.no, b.durum, d])
	b.durum = d
	b.durum_t = 0.0
	b.salvo = 0
	if d == B_HUCUM:
		b.hucum_t = 0.0


func _olay(o: Array) -> void:
	olaylar.append(o)


# ------------------------------------------------------------------ adım

func adim() -> void:
	olaylar = []
	tik += 1
	if bitti:
		_sevinc()
	_emir_uygula()
	_izgara()
	_oy_nisan = 0
	_oy_vuran = 0
	for i in n:
		if hedef[i] == OYUNCU:
			if durum[i] == NISAN:
				_oy_nisan += 1
			elif durum[i] == VUR or durum[i] == SAVUN:
				_oy_vuran += 1
	for b in birimler:
		if b.durum != B_YOK:
			_ozet(b)
	if not bitti:
		for b in birimler:
			if b.durum == B_YOK:
				continue
			if (tik + b.no) % 5 == 0:
				_moral(b)
				if b.general and not b.emirli and b.durum != B_BOZGUN and b.durum != B_TOPLAN:
					_general(b)
			_birim(b)
	_varanlar()
	for b in birimler:
		if b.durum != B_YOK:
			_topcu(b)
			_askerler(b)
	_arala()
	if not bitti and tik % 5 == 0:
		_bitis()


func _izgara() -> void:
	_bas.fill(-1)
	var ko: Vector2 = alan.koken
	var en: int = alan.en
	var boy: int = alan.boy
	for i in n:
		if durum[i] == OLU:
			continue
		var p := poz[i]
		var h := clampi(int((p.y - ko.y) / HUCRE), 0, boy - 1) * en + clampi(int((p.x - ko.x) / HUCRE), 0, en - 1)
		_sonra[i] = _bas[h]
		_bas[h] = i


func _ozet(b: Birim) -> void:
	b.durum_t += DT
	b.ates_alti = maxf(0.0, b.ates_alti - DT * 0.35)
	var o := Vector2.ZERO
	var ay := 0
	var kac := 0
	var tem := 0
	for i in b.askerler:
		var d := durum[i]
		if d == OLU:
			continue
		ay += 1
		if d == KAC or d == SOLUK:
			kac += 1
			continue
		o += poz[i]
		tem += temasta[i]
	b.ayakta = ay
	b.kacan = kac
	b.temas = tem
	if ay == 0:
		_gec(b, B_YOK)
	elif ay > kac:
		b.ort = o / float(ay - kac)


## Düşman birimi: yakın, üstüne az dost giden önce. Dönüş: birim numarası ya da -1
func _hedef_birim(b: Birim) -> int:
	var iyi := -1
	var puan := INF
	for d in birimler:
		if d.durum == B_YOK or d.durum == B_BOZGUN or d.ayakta - d.kacan <= 0 or not dusman_mi(b.taraf, d.taraf):
			continue
		var p := b.ort.distance_to(d.ort)
		for q in birimler:
			if q != b and q.taraf == b.taraf and q.hedef == d.no and q.durum != B_BOZGUN and q.durum != B_YOK:
				p += 14.0
		if b.binek:
			if d.bin_karsi > 1.0:
				p += 30.0          # süvari mızrak duvarına değil okçuya, tüfekçiye, topçuya gider
			if d.duzen == "kare":
				p += 60.0
		if d.no == b.hedef:
			p -= 8.0               # hedef sık sık değişmez
		if p < puan:
			puan = p
			iyi = d.no
	return iyi


func _uzaklik(b: Birim, d: Birim) -> float:
	return maxf(0.0, b.ort.distance_to(d.ort) - minf(b.yaricap, 6.0) * 0.5 - minf(d.yaricap, 6.0) * 0.5)


## Ateş hattında dost birlik var mı (düz atışta)
func _dost_onde(b: Birim, d: Birim) -> bool:
	if b.u_kavis:
		return false
	var a := b.ort
	var v := d.ort - a
	var u := v.length()
	if u < 6.0:
		return false
	v /= u
	for q in birimler:
		if q == b or q.durum == B_YOK or q.durum == B_BOZGUN or dusman_mi(b.taraf, q.taraf):
			continue
		var w := q.ort - a
		var ile := w.dot(v)
		if ile > 3.0 and ile < u - 2.0 and absf(w.dot(Vector2(-v.y, v.x))) < q.yaricap * 0.6 + 1.5:
			return true
	return false


## Basit general: her birlik kendi işini bilir (menzildeyse ateş, yakınsa hücum, süvari yandan, süvariye karşı kare)
func _general(b: Birim) -> void:
	var h := _hedef_birim(b)
	b.hedef = h
	if h < 0:
		if b.durum == B_HUCUM or b.durum == B_ATES or b.durum == B_ILERLE:
			b.git = b.ort
			_gec(b, B_TUT)
		return
	var d := birimler[h]
	var u := _uzaklik(b, d)
	if not b.toplar.is_empty():
		b.git = b.mer
		_gec(b, B_ATES)
		return
	if b.kare_olur:
		# Piyade yaklaşan süvariye karşı kare olur
		var tehdit := false
		for q in birimler:
			if q.binek and q.durum != B_YOK and q.durum != B_BOZGUN and dusman_mi(b.taraf, q.taraf) and q.ort.distance_to(b.ort) < (70.0 if b.duzen == "kare" else 55.0):
				tehdit = true
		if tehdit and b.temas == 0:
			b.duzen_istek = "kare"
			b.git = b.mer
			_gec(b, B_ATES if b.uzak else B_TUT)
			return
		if b.duzen_istek == "kare":
			b.duzen_istek = b.ana_duzen
	if b.binek:
		_suvari_general(b, d, u)
		return
	if b.temas > 2:
		_gec(b, B_HUCUM)
		return
	if not b.uzak or not _mermi_var(b):
		if u < 26.0 or (b.durum == B_HUCUM and u < 40.0):
			_gec(b, B_HUCUM)
		else:
			b.git = d.ort
			_gec(b, B_ILERLE)
		return
	var guc := float(b.ayakta - b.kacan) * (0.5 + b.saldiri) * (0.4 + b.moral * 0.006)
	var d_guc := float(d.ayakta - d.kacan) * (0.5 + d.saldiri) * (0.4 + d.moral * 0.006)
	var etkin := b.u_menzil * 0.95 if b.durum == B_ATES else b.u_etkili
	if b.durum == B_CEKIL and b.mer.distance_to(b.git) > 2.0:
		return
	if u > etkin or _dost_onde(b, d) or not (b.u_kavis or alan.gorur(b.ort, d.ort)):
		b.git = d.ort
		_gec(b, B_ILERLE)
	elif b.cekilir and u < b.u_etkili * 0.35 and d.durum == B_HUCUM and b.saldiri < d.saldiri and b.dinlen_t <= 0.0:
		b.git = alan.yakin_acik(b.ort + (b.ort - d.ort).normalized() * 22.0)
		b.git_bas = _aci(d.ort - b.ort)
		b.dinlen_t = 14.0
		_gec(b, B_CEKIL)
	elif b.saldiri >= 0.4 and (u < 32.0 and b.durum_t > 6.0 and (guc > d_guc * 1.35 or d.moral < 38.0) or d.durum == B_HUCUM and u < 9.0):
		_gec(b, B_HUCUM)
	elif b.durum != B_HUCUM or u > 14.0:
		b.git = b.mer
		_gec(b, B_ATES)


func _mermi_var(b: Birim) -> bool:
	if b.u_mermi < 0:
		return true
	var t := 0
	for i in b.askerler:
		if _safta(i):
			t += mermi[i]
	return t > b.ayakta / 4


## Süvari: önce düşmanın yanına dolanır, sonra hızla dalar; uzun boğuşmaya girmez, açılıp yeniden dalar
func _suvari_general(b: Birim, d: Birim, u: float) -> void:
	if b.durum == B_CEKIL and b.durum_t < 9.0 and b.mer.distance_to(b.git) > 4.0:
		return
	if b.durum == B_HUCUM:
		if b.durum_t > 14.0 and b.temas > 0:
			b.git = alan.yakin_acik(b.ort + (b.ort - d.ort).normalized() * 32.0 + Vector2(rng.randf_range(-8, 8), rng.randf_range(-8, 8)))
			b.git_bas = _aci(d.ort - b.ort)
			b.yandan = Vector2.INF
			_gec(b, B_CEKIL)
		return
	var on := _yone(d.bas)
	if b.yandan == Vector2.INF or b.yandan.distance_to(d.ort) > 45.0:
		var yan := Vector2(-on.y, on.x)
		var s := 1.0 if (b.ort - d.ort).dot(yan) >= 0.0 else -1.0
		b.yandan = alan.yakin_acik(d.ort + yan * s * 30.0 - on * 4.0)
	var onde := (b.ort - d.ort).normalized().dot(on)
	if b.temas > 0 or (u < 45.0 and onde < 0.55) or minf(b.ort.distance_to(b.yandan), b.mer.distance_to(b.yandan)) < 9.0 or (b.durum == B_ILERLE and b.durum_t > 40.0) or u < 18.0:
		_gec(b, B_HUCUM)
	else:
		b.git = b.yandan
		_gec(b, B_ILERLE)


func _moral(b: Birim) -> void:
	if b.durum == B_BOZGUN:
		if b.durum_t > 5.0 and _en_yakin_dusman(b) > TOPLAN_UZAK:
			b.moral = minf(100.0, b.moral + 2.0 + 2.5 * b.disiplin)
			if b.moral > 46.0 and b.toplanma < 2 and b.ayakta >= maxi(6, int(float(b.ilk) * 0.3)):
				b.toplanma += 1
				_toplan(b)
		return
	var g := 0.35 + 0.35 * b.disiplin
	if b.sancak >= 0 and _safta(b.sancak):
		g += 0.3
	if b.cavus >= 0 and _safta(b.cavus):
		g += 0.2
	if b.temas > 0:
		g -= 0.7 + 0.6 * float(b.ilk - b.ayakta) / float(b.ilk)
	g -= minf(b.ates_alti, 3.0) * 0.3
	# Üstüne dörtnala gelen atlı: kare tutan ya da mızraklı birlik dayanır, dağınık okçu dayanamaz
	if not b.binek and b.duzen != "kare" and b.bin_karsi <= 1.0:
		for q in birimler:
			if q.binek and q.durum == B_HUCUM and dusman_mi(b.taraf, q.taraf) and _uzaklik(b, q) < ATLI_KORKU:
				g -= 5.5 * (1.25 - b.disiplin) * minf(1.0, float(q.ayakta) * 3.0 / float(maxi(b.ayakta, 1)))
	# Kayıp arttıkça moralin tavanı düşer: yarısını yitiren birlik ateş altında da çözülür
	var kayip := float(b.ilk - b.ayakta) / float(b.ilk)
	b.moral = clampf(b.moral + g, 0.0, (60.0 + 40.0 * b.cesaret) * clampf(1.0 - KAYIP_TAVAN * (1.35 - 0.6 * b.disiplin) * maxf(kayip - 0.12, 0.0), 0.0, 1.0))
	# Bireysel kopuş: yüreği az olan önce kaçar
	for i in b.askerler:
		if _safta(i) and i != b.sancak and b.moral + yurek[i] * 14.0 < 26.0 and rng.randf() < 0.16:
			_kacir(b, i)
	if (b.ayakta > 0 and float(b.kacan) > float(b.ayakta) * KACAN_PAY) or b.moral < 9.0:
		_boz(b)


func _boz(b: Birim) -> void:
	if b.durum == B_BOZGUN or b.durum == B_YOK:
		return
	_gec(b, B_BOZGUN)
	b.emirli = false
	_olay(["dagildi", b.no])
	for i in b.askerler:
		if _safta(i):
			_kacir(b, i)
	# Yandaki dost korkar, düşman yüreklenir
	for q in birimler:
		if q == b or q.durum == B_YOK or q.durum == B_BOZGUN or q.ort.distance_to(b.ort) > 34.0:
			continue
		q.moral = clampf(q.moral + (7.0 if dusman_mi(b.taraf, q.taraf) else -11.0 * (1.2 - q.disiplin)), 0.0, 100.0)


func _kacir(b: Birim, i: int) -> void:
	durum[i] = KAC
	sure[i] = rng.randf_range(0.0, 0.5)
	hedef[i] = -1
	temasta[i] = 0
	bak[i] = rng.randf_range(-0.7, 0.7)
	b.bosluk = true


func _toplan(b: Birim) -> void:
	b.mer = alan.yakin_acik(_kacan_ort(b))
	b.git = b.mer
	var h := _hedef_birim(b)
	if h >= 0:
		b.bas = _aci(birimler[h].ort - b.mer)
	b.git_bas = b.bas
	for i in b.askerler:
		if durum[i] == KAC or durum[i] == SOLUK:
			durum[i] = DUR
			sure[i] = 0.0
			bak[i] = 0.0
	b.kolon = 0
	b.duzen_istek = b.ana_duzen
	b.duzen = b.ana_duzen
	_duzen_kur(b)
	_gec(b, B_TOPLAN)


func _kacan_ort(b: Birim) -> Vector2:
	var o := Vector2.ZERO
	var k := 0
	for i in b.askerler:
		if durum[i] != OLU:
			o += poz[i]
			k += 1
	return o / float(maxi(k, 1))


func _en_yakin_dusman(b: Birim) -> float:
	var o := _kacan_ort(b)
	var u := INF
	for d in birimler:
		if d.durum != B_YOK and d.durum != B_BOZGUN and dusman_mi(b.taraf, d.taraf):
			u = minf(u, o.distance_to(d.ort))
	return u


func _bitis() -> void:
	var canli := {}
	var savas := false
	for b in birimler:
		if b.durum != B_YOK and b.durum != B_BOZGUN:
			canli[b.taraf] = true
		for c in birimler:
			if dusman_mi(b.taraf, c.taraf):
				savas = true
	var karsi := false
	for a: int in canli:
		for c: int in canli:
			if dusman_mi(a, c):
				karsi = true
	if not savas or karsi:
		_bitis_t = 0.0
		return
	_bitis_t += 0.5
	if _bitis_t < 6.0:
		return
	bitti = true
	kazanan = taraflar[canli.keys()[0]] if not canli.is_empty() else ""
	_olay(["bitti", kazanan])


## Savaş bitti: kazananlar sevinir (herkes kendi zamanında), sonra yerine döner
func _sevinc() -> void:
	for b in birimler:
		if b.durum == B_YOK or b.durum == B_BOZGUN or taraflar[b.taraf] != kazanan:
			continue
		if b.durum != B_TUT:
			b.mer = alan.yakin_acik(b.ort)
			b.git = b.mer
			b.git_bas = b.bas
			b.hedef = -1
			_duzen_kur(b)
			_gec(b, B_TUT)
		for i in b.askerler:
			if durum[i] == DUR and rng.randf() < 0.012:
				durum[i] = SEVIN
				sure[i] = rng.randf_range(1.6, 3.2)


# ------------------------------------------------------------------ birliğin yürüyüşü ve salvo

func _birim(b: Birim) -> void:
	b.dinlen_t = maxf(0.0, b.dinlen_t - DT)
	if b.durum == B_BOZGUN:
		return
	var d: Birim = birimler[b.hedef] if b.hedef >= 0 else null
	if d != null and (d.durum == B_YOK or d.durum == B_BOZGUN or d.ayakta - d.kacan <= 0):
		d = null
		b.hedef = -1
		if b.emirli and (b.durum == B_ILERLE or b.durum == B_HUCUM or b.durum == B_ATES):
			b.emirli = false
			b.git = b.ort
			_gec(b, B_TUT)
	var v := 0.0
	var bak_a := b.bas
	match b.durum:
		B_ILERLE:
			if b.emirli and d != null:
				b.git = d.ort
				var u := _uzaklik(b, d)
				if b.uzak and b.ates_kip != "yok" and u < b.u_etkili * 0.9 and _mermi_var(b) and not _dost_onde(b, d):
					b.git = b.mer
					_gec(b, B_ATES)
				elif u < 26.0:
					_gec(b, B_HUCUM)
			v = b.v_yuru
			if b.binek or (b.mer.distance_to(b.git) > 60.0 and b.cesaret > 0.7) or (d != null and not b.uzak and b.mer.distance_to(d.ort) < 60.0):
				v = b.v_kosar
		B_HUCUM:
			b.hucum_t += DT
			if d != null:
				b.git = d.ort
				v = lerpf(b.v_kosar, b.v_hucum, clampf(b.hucum_t / 2.5, 0.0, 1.0))
				if b.temas > maxi(2, (b.ayakta - b.kacan) / 6):
					v = 0.5          # hat kapandı: çapa ağır ağır basar
			elif b.durum_t > 3.0:
				b.mer = alan.yakin_acik(b.ort)
				b.git = b.mer
				b.git_bas = b.bas
				_duzen_kur(b)
				_gec(b, B_TOPLAN)
		B_CEKIL:
			v = b.v_hucum if b.binek else b.v_kosar
		B_TOPLAN:
			if b.durum_t > 1.0 and b.dagilma < 1.6 or b.durum_t > 14.0:
				_gec(b, B_BEKLE)
		B_BEKLE, B_TUT, B_ATES:
			if d != null:
				bak_a = _aci(d.ort - b.mer)
				if b.duzen == "kare" or (not b.toplar.is_empty() and absf(angle_difference(b.bas, bak_a)) < 0.7):
					bak_a = b.bas
				elif b.emirli and b.durum == B_TUT and _uzaklik(b, d) > 45.0 and not is_nan(b.git_bas):
					bak_a = b.git_bas
			elif not is_nan(b.git_bas):
				bak_a = b.git_bas
	# Çapayı yürüt
	if b.durum == B_ILERLE or b.durum == B_HUCUM or b.durum == B_CEKIL:
		var to := b.git - b.mer
		var u := to.length()
		var y := to / u if u > 0.01 else Vector2.ZERO
		var dar := false
		if alan.engelli and u > 1.0 and not alan.acik_hat(b.mer, b.git, minf(b.yaricap, 5.0)):
			if b.akis_hedef.distance_to(b.git) > 6.0 or b.akis.is_empty():
				_akis_kur(b, b.git)
			var ay: Vector2 = alan.akis_yonu(b.akis, b.mer)
			if ay != Vector2.ZERO:
				y = ay
				dar = not alan.acik_hat(b.mer, b.mer + y * 7.0, minf(b.yaricap, 5.0))
		var ist := "kol" if dar and b.duzen != "kare" else b.duzen_istek
		if ist != b.duzen and b.temas == 0:
			b.duzen = ist
			_duzen_kur(b)
		if b.durum == B_CEKIL:
			bak_a = b.git_bas if not is_nan(b.git_bas) and u < 6.0 else (_aci(y) if b.binek or u > 9.0 else b.bas)
		elif u > 1.2:
			bak_a = _aci(y)
		var uyum := clampf(1.35 - b.dagilma / 3.2, 0.22, 1.0) if b.durum != B_HUCUM else clampf(1.5 - b.dagilma / 6.0, 0.5, 1.0)
		var don := clampf(1.0 - absf(angle_difference(b.bas, _aci(y))) / 1.6, 0.0, 1.0) if not b.binek and b.durum != B_CEKIL else 1.0
		var yeni := b.mer + y * minf(v * uyum * don * DT, u)
		b.mer = yeni if alan.gecilir(yeni) else alan.yakin_acik(yeni, 4)
		if u < 0.6 and b.durum != B_HUCUM:
			if alan.gecilir(b.git):
				b.mer = b.git
			b.emirli = b.emirli and not b.general
			_gec(b, B_TUT)
			if is_nan(b.git_bas):
				b.git_bas = b.bas
	elif b.duzen_istek != b.duzen and b.temas == 0:
		b.duzen = b.duzen_istek
		_duzen_kur(b)
	# Dönüş: dış kanat koşabildiği kadar; ters yöne dönüşte askerler oldukları yerde döner
	var f := angle_difference(b.bas, bak_a)
	if absf(f) > 2.2 and b.duzen != "kare" and b.temas == 0 and b.toplar.is_empty():
		b.bas = bak_a
		_yerlestir(b)
	elif absf(f) > 0.01:
		var w := clampf(b.v_kosar / maxf(b.yaricap, 2.0), 0.12, 1.2) * (1.0 if b.toplar.is_empty() else 0.35)
		b.bas = wrapf(b.bas + clampf(f, -w * DT, w * DT), -PI, PI)
	if b.bosluk and b.temas == 0 and (tik + b.no * 3) % 12 == 0:
		_duzen_kur(b)
	_topu_yerlestir(b, false)
	if b.uzak and b.ates_kip == "salvo":
		_salvo(b, d)


func _akis_kur(b: Birim, nokta: Vector2) -> void:
	var kay := PackedVector2Array([b.mer])
	for i in b.askerler:
		if durum[i] != OLU:
			kay.append(poz[i])
	b.akis = alan.akis(nokta, kay)
	b.akis_hedef = nokta


## Salvo: hazır ol → nişan → ateş → doldur. Birlik doldukça yeniden
func _salvo(b: Birim, d: Birim) -> void:
	if d == null or (b.durum != B_ATES and b.durum != B_TUT) or b.temas > 2 or _uzaklik(b, d) > b.u_menzil or _dost_onde(b, d):
		b.salvo = 0
		return
	b.salvo_t -= DT
	match b.salvo:
		0:
			var hazir := 0
			var say := 0
			for i in b.askerler:
				if _safta(i) and rol[i] != ROL_SANCAK and rol[i] != ROL_DAVUL:
					say += 1
					if dolu[i] <= 0.0:
						hazir += 1
			if say > 0 and float(hazir) >= float(say) * 0.88 and b.dagilma < 1.8:
				b.salvo = 1
				b.salvo_t = 0.9
				_olay(["komut", b.no, "hazir"])
		1:
			if b.salvo_t <= 0.0:
				b.salvo = 2
				b.salvo_t = b.u_nisan + 0.25
				_olay(["komut", b.no, "nisan"])
		2:
			if b.salvo_t <= 0.0:
				b.salvo = 3
				b.salvo_t = 0.7
				_olay(["komut", b.no, "ates"])
		3:
			if b.salvo_t <= 0.0:
				b.salvo = 0


# ------------------------------------------------------------------ topçu

func _topu_yerlestir(b: Birim, hemen: bool) -> void:
	for t: Dictionary in b.toplar:
		var h := b.mer + _don(Vector2(float(t["yan"]), 0.0), b.bas)
		t["poz"] = h if hemen else (t["poz"] as Vector2).move_toward(h, b.v_yuru * DT)


func _topcu(b: Birim) -> void:
	if b.toplar.is_empty() or b.durum == B_BOZGUN:
		return
	var tv := b.top_veri
	var d: Birim = birimler[b.hedef] if b.hedef >= 0 else null
	for k in b.toplar.size():
		var t: Dictionary = b.toplar[k]
		var p: Vector2 = t["poz"]
		var er := 0
		for i in b.askerler:
			if _safta(i) and poz[i].distance_squared_to(p) < 16.0:
				er += 1
		t["er"] = er
		if er < 2 or b.durum == B_ILERLE or b.durum == B_CEKIL:
			t["faz"] = 0
			continue
		if float(t["dolu"]) > 0.0:
			t["dolu"] = float(t["dolu"]) - DT * clampf(float(er) / float(tv.get("murettebat", 5)), 0.35, 1.0)
			continue
		if d == null or d.durum == B_YOK or bitti:
			continue
		var h := d.ort + (d.ort - b.ort).normalized().rotated(PI * 0.5) * (float(t["yan"]) * 0.35)
		var u := p.distance_to(h)
		if u > float(tv.get("menzil", 300)) or u < 4.0 or not alan.gorur(p, h) or _dost_onde(b, d):
			continue
		var f := angle_difference(float(t["yon"]), _aci(h - p))
		t["yon"] = wrapf(float(t["yon"]) + clampf(f, -0.25 * DT, 0.25 * DT), -PI, PI)
		if absf(f) > 0.03:
			continue
		if int(t["faz"]) == 0:
			t["faz"] = 1
			t["t"] = rng.randf_range(1.2, 2.4)
			_olay(["top_nisan", b.no, k])
			continue
		t["t"] = float(t["t"]) - DT
		if float(t["t"]) > 0.0:
			continue
		t["faz"] = 0
		t["dolu"] = float(tv.get("doldur_sn", 25)) * rng.randf_range(0.9, 1.2)
		var sap := float(tv.get("sapma", 0.02)) * u
		var yer := h + Vector2(rng.randf_range(-sap, sap), rng.randf_range(-sap, sap) * 1.6)
		var salkim := u < float(tv.get("salkim_menzil", 0.0))
		var sn := u / float(tv.get("hiz", 220))
		_olay(["top_ates", b.no, k, p, yer, sn, salkim])
		_varis_ekle(sn, [-1, yer, b.no, Vector2.ZERO, "salkim" if salkim else "gulle", p])


func _varis_ekle(sn: float, v: Array) -> void:
	var t := tik + maxi(1, roundi(sn / DT))
	if not _varis.has(t):
		_varis[t] = []
	(_varis[t] as Array).append(v)


## Havadaki ok, kurşun ve güllelerin inişi
func _varanlar() -> void:
	if not _varis.has(tik):
		return
	for v: Array in _varis[tik]:
		var b := birimler[int(v[2])]
		match str(v[4]):
			"gulle":
				_gulle(b, v[5], v[1])
			"salkim":
				_salkim(b, v[5], v[1])
			_:
				_mermi_indi(b, int(v[0]), v[1], v[3], str(v[4]), v[5])
	_varis.erase(tik)


func _mermi_indi(b: Birim, h: int, yer: Vector2, zar: Vector2, tur: String, cikis: Vector2) -> void:
	var vurulan := -1
	if h >= 0 and durum[h] != OLU:
		var d := birimler[birim_no[h]]
		var p := b.u_isabet * (1.0 - pow(clampf(cikis.distance_to(poz[h]) / b.u_menzil, 0.0, 1.0), 1.4) * 0.85)
		if durum[h] == COMEL:
			p *= 0.6
		if d.duzen == "daginik":
			p *= 0.62
		elif d.duzen == "kare" or d.duzen == "kol":
			p *= 1.2
		if d.binek:
			p *= 1.25 if hiz[h].length_squared() < 16.0 else 1.25 * HIZLI_ISABET
		# Kalkan yalnız önden korur
		if d.kalkan > 0.0 and absf(angle_difference(yon[h], _aci(cikis - poz[h]))) < 1.1:
			p *= 1.0 - d.kalkan
		if zar.x < p:
			vurulan = h
		elif zar.x < p * 1.5:
			vurulan = _yakin_asker(poz[h], 1.6, d.taraf, h)      # sıyıran ok yandakini bulur
	if vurulan >= 0:
		var d := birimler[birim_no[vurulan]]
		yer = poz[vurulan]
		_yarala(vurulan, lerpf(b.u_hasar.x, b.u_hasar.y, zar.y) * (1.0 - d.zirh), cikis, tur)
	_olay(["dustu", yer, tur, vurulan])
	_yakina_dustu(yer, 2.4, tur, b.taraf)


func _yakin_asker(p: Vector2, r: float, taraf: int, haric: int) -> int:
	var iyi := -1
	var u := r * r
	var h: int = alan.hucre(p)
	var en: int = alan.en
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var h2 := h + dz * en + dx
			if h2 < 0 or h2 >= _bas.size():
				continue
			var j := _bas[h2]
			while j >= 0:
				if j != haric and durum[j] != OLU and birimler[birim_no[j]].taraf == taraf:
					var q := poz[j].distance_squared_to(p)
					if q < u:
						u = q
						iyi = j
				j = _sonra[j]
	return iyi


## Gülle: düştüğü yerden atış yönünde sekerek gider, yolundakileri biçer
func _gulle(b: Birim, cikis: Vector2, yer: Vector2) -> void:
	var y := (yer - cikis).normalized()
	var yol := float(b.top_veri.get("sekme", 14.0))
	var hs := _v2(b.top_veri.get("hasar"), Vector2(90, 160))
	var kalan := int(b.top_veri.get("delme", 5))
	var yan := Vector2(-y.y, y.x)
	var sira: Array = []
	for i in n:
		if durum[i] == OLU:
			continue
		var w := poz[i] - (yer - y * 2.0)
		var ile := w.dot(y)
		if ile > 0.0 and ile < yol and absf(w.dot(yan)) < 0.55 + birimler[birim_no[i]].y_cap * 0.4:
			sira.append([ile, i])
	sira.sort_custom(func(a: Array, c: Array) -> bool: return a[0] < c[0] if a[0] != c[0] else a[1] < c[1])
	for s: Array in sira:
		if kalan <= 0:
			break
		if rng.randf() < 0.8:
			kalan -= 1
			_yarala(int(s[1]), rng.randf_range(hs.x, hs.y), cikis, "gulle")
	_olay(["gulle", yer, y, yol])
	_yakina_dustu(yer, 6.0, "gulle", b.taraf)


func _salkim(b: Birim, cikis: Vector2, yer: Vector2) -> void:
	var y := (yer - cikis).normalized()
	var men := cikis.distance_to(yer) * 1.25
	var tane := int(b.top_veri.get("salkim_tane", 14))
	for i in n:
		if tane <= 0:
			break
		if durum[i] == OLU or not dusman_mi(b.taraf, birimler[birim_no[i]].taraf):
			continue
		var w := poz[i] - cikis
		var u := w.length()
		if u < men and u > 1.0 and w.dot(y) / u > 0.985 and rng.randf() < 0.42 * (1.0 - u / men * 0.6):
			tane -= 1
			_yarala(i, rng.randf_range(60, 130), cikis, "salkim")
	_olay(["gulle", yer, y, 0.0])
	_yakina_dustu(yer, 5.0, "gulle", b.taraf)


## Yanına düşen: çömelir ya da irkilir, dönüp bakar; birlik baskı altında kalır
func _yakina_dustu(p: Vector2, r: float, tur: String, atan_taraf: int) -> void:
	var g := ceili(r / HUCRE)
	var h: int = alan.hucre(p)
	var en: int = alan.en
	var hx := h % en
	var hz := h / en
	var gulle := tur == "gulle"
	var say := {}
	for z in range(maxi(hz - g, 0), mini(hz + g + 1, alan.boy)):
		for x in range(maxi(hx - g, 0), mini(hx + g + 1, en)):
			var j := _bas[z * en + x]
			while j >= 0:
				var dj := durum[j]
				if dj != OLU and poz[j].distance_to(p) < r:
					var b := birimler[birim_no[j]]
					say[b.no] = true
					if dj == DUR or dj == YURU or (dj == NISAN and b.salvo == 0):
						if rng.randf() < (1.15 - b.cesaret) * (0.75 if gulle else 0.4) - yurek[j] * 0.12:
							var com := not b.binek and rng.randf() < 0.6
							durum[j] = COMEL if com else IRKIL
							sure[j] = rng.randf_range(0.7, 1.9) if com else rng.randf_range(0.35, 0.7)
							hedef[j] = -1
							bak[j] = clampf(angle_difference(yon[j], _aci(p - poz[j])), -1.2, 1.2)
							bak_t[j] = sure[j] + rng.randf_range(0.3, 1.0)
							_olay(["irkil", j, p])
				j = _sonra[j]
	for k: int in say:
		var b := birimler[k]
		if b.taraf != atan_taraf:
			b.ates_alti = minf(b.ates_alti + (0.8 if gulle else 0.06), 5.0)
			if gulle:
				b.moral = maxf(0.0, b.moral - 2.2 * (1.2 - b.disiplin))


# ------------------------------------------------------------------ yaralanma ve ölüm

## Dışarıdan da çağrılır (oyuncunun vuruşu). neden: "yakin" | "yay" | "tufek" | "gulle" | "oyuncu"…
func yarala(i: int, miktar: float, nereden: Vector2, neden: String) -> void:
	if i >= 0 and i < n:
		_yarala(i, miktar, nereden, neden)


func _yarala(i: int, miktar: float, nereden: Vector2, neden: String) -> void:
	if durum[i] == OLU:
		return
	can[i] -= miktar
	if can[i] > 0.0:
		_olay(["yara", i, nereden, neden])
		if durum[i] != KAC and durum[i] != VUR and durum[i] != SOLUK:
			durum[i] = IRKIL
			sure[i] = rng.randf_range(0.35, 0.6)
			hedef[i] = -1
		return
	var b := birimler[birim_no[i]]
	durum[i] = OLU
	sure[i] = 0.0
	hiz[i] = Vector2.ZERO
	temasta[i] = 0
	hedef[i] = -1
	b.bosluk = true
	var arkadan := absf(angle_difference(b.bas, _aci(nereden - poz[i]))) > 1.7
	b.moral = maxf(0.0, b.moral - 118.0 / float(b.ilk) * (1.45 - 0.75 * b.disiplin) * (1.35 if arkadan else 1.0))
	_olay(["oldu", i, _aci(poz[i] - nereden), neden])
	if i == b.sancak:
		b.moral = maxf(0.0, b.moral - 9.0)
		b.sancak = -1
		_sancagi_al(b, i)
	elif i == b.cavus:
		b.moral = maxf(0.0, b.moral - 4.0)
		b.cavus = -1
	# Yanındakiler irkilir, düşene bakar
	var haric := i
	for k in 2:
		var j := _yakin_asker(poz[i], 2.2, b.taraf, haric)
		if j < 0:
			break
		haric = j
		if durum[j] == DUR or durum[j] == YURU:
			durum[j] = IRKIL
			sure[j] = rng.randf_range(0.3, 0.8)
			bak[j] = clampf(angle_difference(yon[j], _aci(poz[i] - poz[j])), -1.4, 1.4)
			bak_t[j] = rng.randf_range(0.8, 2.0)
			_olay(["irkil", j, poz[i]])


## Sancak yere düşmez: en yakındaki er alır
func _sancagi_al(b: Birim, dusen: int) -> void:
	var iyi := -1
	var u := INF
	for i in b.askerler:
		if _safta(i) and rol[i] == ROL_ER:
			var q := poz[i].distance_squared_to(poz[dusen])
			if q < u:
				u = q
				iyi = i
	if iyi >= 0 and u < 400.0:
		b.sancak = iyi
		rol[iyi] = ROL_SANCAK
		rol[dusen] = ROL_ER
		_olay(["sancak", b.no, dusen, iyi])


# ------------------------------------------------------------------ askerler

func _askerler(b: Birim) -> void:
	var err := 0.0
	var say := 0
	var tehdit := false            # yakınında düşman var: temas aranır
	for q in birimler:
		if q.durum != B_YOK and dusman_mi(b.taraf, q.taraf) and q.ort.distance_to(b.ort) < b.yaricap + q.yaricap + 14.0:
			tehdit = true
	var hb: Birim = birimler[b.hedef] if b.hedef >= 0 else null
	var ates_ok := b.uzak and hb != null and hb.durum != B_YOK and b.ates_kip != "yok" and not bitti \
		and (b.durum == B_ATES or b.durum == B_TUT or b.durum == B_BEKLE) \
		and _uzaklik(b, hb) < b.u_menzil and not _dost_onde(b, hb) and (b.u_kavis or alan.gorur(b.ort, hb.ort))
	# Düz atışta yalnız ilk u_saf saf ateş eder; karede ve topçuda herkes
	var saf_y := b.on_y - _aralik(b).y * (float(b.u_saf) - 0.4) if not b.u_kavis and b.duzen != "kare" else -INF
	var yakin_dov := b.durum == B_HUCUM or b.temas > 0
	var yuruyor := b.durum == B_ILERLE or b.durum == B_CEKIL or b.durum == B_HUCUM
	var oy_dus := oy_var and b.oyuncu == 1 and not bitti
	var bin := b.binek
	var yv_say := b.yuva.size()
	for i in b.askerler:
		var d := durum[i]
		var p := poz[i]
		onceki[i] = p
		yon_once[i] = yon[i]
		if d == OLU:
			continue
		sure[i] -= DT
		if d == KAC or d == SOLUK:
			_kacan(b, i)
			continue
		# Bakınma (kişiden kişiye ayrı zaman)
		bak_t[i] -= DT
		if bak_t[i] <= 0.0:
			bak_t[i] = rng.randf_range(2.2, 7.0)
			bak[i] = rng.randf_range(-0.35, 0.35) if rng.randf() < 0.7 else (rng.randf_range(-1.0, 1.0) if b.durum == B_BEKLE else 0.0)
		var yv := mini(yuva_no[i], yv_say - 1)
		var saf_yon := b.bas + (b.yuva_bak[yv] if yv >= 0 else 0.0)
		var ist_yon := saf_yon + bak[i]
		var ist := Vector2.ZERO
		var yeni := d
		temasta[i] = 0
		var h := hedef[i]
		if h >= 0 and (durum[h] == OLU or (d != NISAN and poz[h].distance_squared_to(p) > 400.0)):
			h = -1
		elif h == OYUNCU and d != NISAN and d != VUR:
			h = -1
		# --- düşman yakında mı
		if tehdit and (d == DUR or d == YURU or d == NISAN or d == SAVUN):
			if h < 0 or (tik + i) % 4 == 0 or poz[h].distance_squared_to(p) > 9.0:
				var y := _yakin_dusman(p, b.taraf, 4.5 if yakin_dov else 2.8)
				if y >= 0:
					h = y
					if d == NISAN:
						yeni = DUR
			if h >= 0:
				var q := poz[h] - p
				var u := q.length() - (birimler[birim_no[h]].y_cap + b.y_cap) * 0.5 + 0.4
				if u < 5.0:
					ist_yon = _aci(q)
					if u <= b.erim:
						temasta[i] = 1
						if sure[i] <= 0.0:
							yeni = VUR
							sure[i] = b.vurus_sn * rng.randf_range(0.8, 1.25) * (1.0 + yorgun[i] * 0.5)
							vurdu[i] = 0
							_olay(["vur", i, h, sure[i]])
						else:
							yeni = SAVUN
					elif yakin_dov or u < 3.0:
						ist = q.normalized() * (b.v_hucum if b.durum == B_HUCUM else b.v_kosar)
						yeni = YURU
		# --- oyuncu yakında mı
		if oy_dus and h < 0 and (d == DUR or d == YURU or d == SAVUN):
			var q := oy_poz - p
			var u := q.length()
			if u < b.erim + 0.25 and _oy_vuran < OYUNCU_VURAN:
				temasta[i] = 1
				ist_yon = _aci(q)
				if sure[i] <= 0.0:
					yeni = VUR
					h = OYUNCU
					_oy_vuran += 1
					vurdu[i] = 0
					sure[i] = b.vurus_sn * rng.randf_range(1.0, 1.4)
					_olay(["oy_hamle", i, sure[i]])
				else:
					yeni = SAVUN
			elif u < 7.0 and u > 1.2 and not bin and _oy_vuran < OYUNCU_VURAN:
				ist_yon = _aci(q)
				ist = q / u * b.v_kosar
				yeni = YURU
		hedef[i] = h
		match yeni:
			VUR:
				if h == OYUNCU:
					ist_yon = _aci(oy_poz - p)
					if vurdu[i] == 0 and sure[i] < b.vurus_sn * 0.5:
						vurdu[i] = 1
						_olay(["oy_vurus", i, rng.randf_range(b.hasar.x, b.hasar.y), b.erim])
				elif h >= 0:
					ist_yon = _aci(poz[h] - p)
					temasta[i] = 1
					if vurdu[i] == 0 and sure[i] < b.vurus_sn * 0.5:
						vurdu[i] = 1
						_vurus(b, i, h)
				if sure[i] <= 0.0:
					yeni = SAVUN if h >= 0 else DUR
					sure[i] = rng.randf_range(0.15, 0.7)
			COMEL, IRKIL, SEVIN, ATES:
				if sure[i] <= 0.0:
					yeni = DUR
					sure[i] = 0.0
			NISAN:
				if h == -1 or (h == OYUNCU and not oy_dus) or (h >= 0 and not ates_ok):
					yeni = DUR
					hedef[i] = -1
				else:
					ist_yon = _aci((oy_poz if h == OYUNCU else poz[h]) - p)
					var salvo := b.ates_kip == "salvo" and h != OYUNCU
					if (not salvo and sure[i] <= 0.0) or (salvo and b.salvo == 3 and rng.randf() < 0.38):
						_at(b, i, h)
						yeni = ATES
						sure[i] = 0.5
					elif salvo and b.salvo == 0:
						yeni = DUR
			DUR, YURU, SAVUN:
				if ist == Vector2.ZERO and temasta[i] == 0:
					# --- yuvasına
					var hy := b.mer + _don(b.yuva[yv], b.bas) if yv >= 0 else b.mer
					var q := hy - p
					var u := q.length()
					err += u
					say += 1
					if u > (0.12 if yuruyor else (0.18 if d == YURU else 0.75)):
						yeni = YURU
						var hz := b.v_yuru
						if b.durum == B_HUCUM:
							hz = b.v_hucum
						elif b.durum == B_CEKIL or bin or u > 3.0:
							hz = b.v_kosar
						if u > 2.0 and b.durum != B_HUCUM:
							hz *= 1.18
						hz *= 1.0 - yorgun[i] * 0.3
						var y := q / u
						if alan.engelli and u > 1.5 and not alan.acik_hat(p, hy):
							# Önü kapalı: birliğin akış alanını izler
							if b.akis.is_empty():
								_akis_kur(b, b.git)
							var ay: Vector2 = alan.akis_yonu(b.akis, p)
							if ay != Vector2.ZERO:
								y = ay
						ist = y * minf(hz, u / DT * 0.6)
						ist_yon = _aci(y)
						if (u < 1.2 and not yuruyor) or (absf(angle_difference(b.bas, ist_yon)) < 0.5 and u < 2.5):
							ist_yon = saf_yon      # küçük düzeltmede gövdesini çevirmez, yan adım atar
					else:
						yeni = DUR
						if ates_ok or (oy_dus and b.uzak):
							yeni = _ates_dusun(b, i, yv, hb, ates_ok, saf_y, saf_yon)
							if yeni == NISAN:
								ist_yon = _aci((oy_poz if hedef[i] == OYUNCU else poz[hedef[i]]) - p)
				# Doldurma: dururken (yay yürürken de)
				if dolu[i] > 0.0 and (yeni == DUR or b.u_yururken):
					dolu[i] -= DT * (1.0 - yorgun[i] * 0.3)
		durum[i] = yeni
		_yuru(b, i, p, ist, ist_yon, bin)
	b.dagilma = lerpf(b.dagilma, err / float(maxi(say, 1)), 0.3)


## Ateş kararı: silahı dolu, safı önde, hedefi önünde
func _ates_dusun(b: Birim, i: int, yv: int, hb: Birim, ates_ok: bool, saf_y: float, saf_yon: float) -> int:
	if dolu[i] > 0.0 or rol[i] == ROL_SANCAK or rol[i] == ROL_DAVUL or mermi[i] == 0:
		return DUR
	# Oyuncu: menzilde ve önündeyse, aynı anda en çok iki kişi
	if oy_var and b.oyuncu == 1 and _oy_nisan < OYUNCU_NISAN_EN_COK and tik * DT - _oy_son > OYUNCU_ARA:
		var q := oy_poz - poz[i]
		var u := q.length()
		if u < b.u_menzil and u > 2.0 and absf(angle_difference(saf_yon, _aci(q))) < 1.2 and rng.randf() < 0.05 \
				and (b.u_kavis or alan.gorur(poz[i], oy_poz)):
			_oy_nisan += 1
			_oy_son = tik * DT
			hedef[i] = OYUNCU
			sure[i] = maxf(1.35, b.u_nisan)
			_olay(["oy_nisan", i, sure[i]])
			return NISAN
	if not ates_ok or yv < 0 or b.yuva[yv].y < saf_y:
		return DUR
	if b.ates_kip == "salvo":
		if b.salvo != 2 or rng.randf() > 0.35:
			return DUR
	elif rng.randf() > 0.09:
		return DUR
	var iyi := -1
	var pu := INF
	var u_say := hb.askerler.size()
	for k in 4:
		var j := hb.askerler[rng.randi() % u_say]
		if durum[j] == OLU or (durum[j] == KAC and rng.randf() < 0.7):
			continue
		var q := poz[j] - poz[i]
		var u := q.length()
		if u < b.u_menzil and u < pu and absf(angle_difference(saf_yon, _aci(q))) < 1.0:
			pu = u
			iyi = j
	if iyi < 0:
		return DUR
	hedef[i] = iyi
	sure[i] = b.u_nisan * rng.randf_range(0.8, 1.45)
	return NISAN


func _at(b: Birim, i: int, h: int) -> void:
	dolu[i] = b.u_doldur * rng.randf_range(0.8, 1.3) * (1.25 - 0.4 * b.disiplin)
	if mermi[i] > 0:
		mermi[i] -= 1
	hedef[i] = -1
	if h == OYUNCU:
		_oy_son = tik * DT
		_olay(["ates", i, oy_poz, oy_poz.distance_to(poz[i]) / b.u_hiz, b.u_silah, OYUNCU, rng.randf_range(b.u_hasar.x, b.u_hasar.y)])
		return
	var u := poz[h].distance_to(poz[i])
	var sn := u / b.u_hiz * (1.15 if b.u_kavis else 1.0)
	var sap := 0.4 + u * 0.018
	var yer := poz[h] + hiz[h] * sn + Vector2(rng.randf_range(-sap, sap), rng.randf_range(-sap, sap))
	_olay(["ates", i, yer, sn, b.u_silah, h, 0.0])
	_varis_ekle(sn, [h, yer, b.no, Vector2(rng.randf(), rng.randf()), b.u_silah, poz[i]])


func _yakin_dusman(p: Vector2, taraf: int, r: float) -> int:
	var g := ceili(r / HUCRE)
	var ko: Vector2 = alan.koken
	var en: int = alan.en
	var boy: int = alan.boy
	var hx := int((p.x - ko.x) / HUCRE)
	var hz := int((p.y - ko.y) / HUCRE)
	var iyi := -1
	var u := r * r
	for z in range(maxi(hz - g, 0), mini(hz + g + 1, boy)):
		for x in range(maxi(hx - g, 0), mini(hx + g + 1, en)):
			var j := _bas[z * en + x]
			while j >= 0:
				var q := poz[j].distance_squared_to(p)
				if q < u and durum[j] != OLU:
					var t := birimler[birim_no[j]].taraf
					if t != taraf and dusman_mi(taraf, t):
						if durum[j] == KAC or durum[j] == SOLUK:
							q += 4.0
						if q < u:
							u = q
							iyi = j
				j = _sonra[j]
	return iyi


## Temas hattında bir vuruş: saldırı, savunma, yorgunluk, moral, yön, at ve mızrak
func _vurus(b: Birim, i: int, h: int) -> void:
	if durum[h] == OLU or poz[h].distance_to(poz[i]) > b.erim + 1.2:
		return
	var d := birimler[birim_no[h]]
	yorgun[i] = minf(1.0, yorgun[i] + 0.012)
	yorgun[h] = minf(1.0, yorgun[h] + 0.006)
	var gel := absf(angle_difference(yon[h], _aci(poz[i] - poz[h])))
	var p := 0.34 + (b.saldiri * (1.0 - yorgun[i] * 0.35) * (0.7 + b.moral * 0.003) - d.savunma * (1.0 - yorgun[h] * 0.35) * (0.7 + d.moral * 0.003)) * 0.5
	if gel > 2.0:
		p += 0.25
	elif gel > 1.1:
		p += 0.12
	elif d.kalkan > 0.0:
		p *= 1.0 - d.kalkan * 0.6
	if d.binek:
		p *= b.bin_karsi
	if durum[h] == KAC:
		p += 0.3
	var dortnal := b.binek and hiz[i].length() > 4.0
	if dortnal:
		p += b.carpma * (0.35 if d.bin_karsi > 1.0 and gel < 1.1 else 1.0)
	if rng.randf() < clampf(p, 0.05, 0.92):
		_yarala(h, rng.randf_range(b.hasar.x, b.hasar.y) * (1.0 - d.zirh) * (1.5 if dortnal else 1.0), poz[i], "yakin")
	else:
		_olay(["savustu", h, i])
		if durum[h] == DUR or durum[h] == SAVUN:
			durum[h] = SAVUN
			sure[h] = maxf(sure[h], 0.3)


## Kaçan: düşmandan uzağa, evine doğru, dağınık. Alanın kıyısına ya da evine varan soluklanır (kaybolmaz)
func _kacan(b: Birim, i: int) -> void:
	var p := poz[i]
	if durum[i] == SOLUK:
		_yuru(b, i, p, Vector2.ZERO, yon[i], b.binek)
		return
	var y := (b.ev - p).normalized().rotated(bak[i])
	var d := _yakin_dusman(p, b.taraf, 6.0)
	if d >= 0:
		y = (y + (p - poz[d]).normalized() * 1.2).normalized()
	if alan.engelli and not alan.acik_hat(p, p + y * 3.0):
		if b.akis.is_empty() or b.akis_hedef.distance_to(b.ev) > 6.0:
			_akis_kur(b, b.ev)
		var ay: Vector2 = alan.akis_yonu(b.akis, p)
		if ay != Vector2.ZERO:
			y = ay
	var r: Rect2 = alan.kutu().grow(-3.0)
	var kiyi := not r.has_point(p + y * 1.5)
	if d < 0 and (kiyi or p.distance_to(b.ev) < 5.0):
		durum[i] = SOLUK
		_yuru(b, i, p, Vector2.ZERO, yon[i], b.binek)
		return
	if kiyi:
		y = (r.get_center() - p).normalized().rotated(1.2 if i % 2 == 0 else -1.2)
	if sure[i] > 0.0:
		_yuru(b, i, p, Vector2.ZERO, _aci(y), b.binek)      # bir an donup kalır, sonra koşar
		return
	_yuru(b, i, p, y * b.v_kac * (1.0 - yorgun[i] * 0.35) * (1.0 - yurek[i] * 0.08), _aci(y), b.binek)


## Yürüyüş: istenen hız + komşudan ayrışma + engel; dönüş hızı sınırlı. İki yaya birbirine en_az'dan çok sokulamaz: omuz omuza dar,
## arka arkaya geniş (elips); düşmanla her yönden arka arkaya payı kadar
func _yuru(b: Birim, i: int, p: Vector2, ist: Vector2, ist_yon: float, bin: bool) -> void:
	var it := Vector2.ZERO
	var duz := Vector2.ZERO
	var ko: Vector2 = alan.koken
	var en: int = alan.en
	var hx := int((p.x - ko.x) / HUCRE)
	var hz := int((p.y - ko.y) / HUCRE)
	var cap := b.y_cap
	var onum := _yone(yon[i])
	var yanim := Vector2(onum.y, -onum.x)
	var v := hiz[i].lerp(ist, 0.22 if bin else 0.42)
	var kacar := durum[i] == KAC
	for z in range(maxi(hz - 1, 0), mini(hz + 2, alan.boy)):
		for x in range(maxi(hx - 1, 0), mini(hx + 2, en)):
			var j := _bas[z * en + x]
			while j >= 0:
				if j != i:
					var q := p - poz[j]
					var u2 := q.length_squared()
					if u2 < 5.0:
						var kom := birimler[birim_no[j]]
						var ar := cap + kom.y_cap
						var u := sqrt(u2)
						if u < 0.02:
							q = Vector2(0.02 if i < j else -0.02, 0.013)
							u = 0.024
						if u < ar:
							it += q / u * (1.0 - u / ar)
						var dar := ar * 0.72
						if not bin and not kom.binek:      # yaya yayaya: ölçü bakılan yöne göre
							dar = b.en_az.y if kom.taraf != b.taraf else u / maxf(Vector2(q.dot(yanim) / b.en_az.x, q.dot(onum) / b.en_az.y).length(), 0.01)
						if u < dar:
							duz += q / u * (dar - u) * 0.5
							var ic := v.dot(q / u)
							if ic < 0.0 and not bin:      # öndekinin üstüne yürümez; çarpışma yoksa yanından dolanır (herkes aynı yandan)
								v -= q / u * ic
								if b.temas == 0 or kacar:
									v += Vector2(q.y, -q.x) / u * ic * 0.5
				j = _sonra[j]
	if ist == Vector2.ZERO and v.length_squared() < 0.02:
		v = Vector2.ZERO
	var kay := (it * 1.5).limit_length(1.3)
	if ist == Vector2.ZERO and kay.length_squared() < 0.05:
		kay = Vector2.ZERO           # duran asker milim milim kaymasın
	var y := p + (v + kay) * DT + duz.limit_length(0.12 if bin else 0.22)      # at çarpınca sıkışan yaya çabuk açılır
	if not alan.gecilir(y):
		if alan.gecilir(Vector2(y.x, p.y)):
			y = Vector2(y.x, p.y)
		elif alan.gecilir(Vector2(p.x, y.y)):
			y = Vector2(p.x, y.y)
		else:
			y = p if alan.gecilir(p) else alan.yakin_acik(p, 6)
		v *= 0.6
	hiz[i] = v
	poz[i] = y
	if not bin and duz.length_squared() > 0.0004:
		_sikisan.append(i)
	var hzl := v.length()
	if hzl > b.v_kosar * 0.9:
		yorgun[i] = minf(1.0, yorgun[i] + YORUL * DT)
	elif hzl < 0.3:
		yorgun[i] = maxf(0.0, yorgun[i] - DINLEN * DT)
	var w := YON_HIZ * (0.5 if bin else 1.0) * DT
	yon[i] = wrapf(yon[i] + clampf(angle_difference(yon[i], ist_yon) * 0.45, -w, w), -PI, PI)


## İtilen er arkasındakinin içine girmesin: bu adımda sıkışan yayalar en çok ARALA_TUR kez daha aralanır (safa dalan at, sıkışan çarpışma); açılan er sonraki tura girmez, kalabalık açıksa iş yapmaz
func _arala() -> void:
	var ko: Vector2 = alan.koken
	var en: int = alan.en
	for _tur in ARALA_TUR:
		var kalan := PackedInt32Array()
		for i in _sikisan:
			if durum[i] == OLU:
				continue
			var b := birimler[birim_no[i]]
			var p := poz[i]
			var hx := int((p.x - ko.x) / HUCRE)
			var hz := int((p.y - ko.y) / HUCRE)
			var onum := _yone(yon[i])
			var yanim := Vector2(onum.y, -onum.x)
			var it := Vector2.ZERO
			for z in range(maxi(hz - 1, 0), mini(hz + 2, alan.boy)):
				for x in range(maxi(hx - 1, 0), mini(hx + 2, en)):
					var j := _bas[z * en + x]
					while j >= 0:
						var q := p - poz[j]
						var u := q.length()
						if j != i and u < 2.0 and u > 0.01 and durum[j] != OLU:
							var kom := birimler[birim_no[j]]
							var dar := (b.y_cap + kom.y_cap) * 0.72
							if not kom.binek:
								dar = b.en_az.y if kom.taraf != b.taraf else u / maxf(Vector2(q.dot(yanim) / b.en_az.x, q.dot(onum) / b.en_az.y).length(), 0.01)
							if u < dar:
								it += q / u * (dar - u) * 0.5
						j = _sonra[j]
			if it.length_squared() < 0.0001:
				continue
			kalan.append(i)
			var y := p + it.limit_length(0.12)
			if alan.gecilir(y):
				poz[i] = y
		_sikisan = kalan
		if kalan.is_empty():
			break
	_sikisan = PackedInt32Array()


# ------------------------------------------------------------------ sayım ve karma

func sayim() -> Dictionary:
	var s := {}
	for b in birimler:
		var ad := taraflar[b.taraf]
		if not s.has(ad):
			s[ad] = {"toplam": 0, "ayakta": 0, "olu": 0, "kacan": 0}
		var t: Dictionary = s[ad]
		for i in b.askerler:
			t["toplam"] += 1
			if durum[i] == OLU:
				t["olu"] += 1
			elif durum[i] == KAC or durum[i] == SOLUK:
				t["kacan"] += 1
			else:
				t["ayakta"] += 1
	return s


## Benzetimin karması: aynı tohum ve emirler aynı karmayı verir
func karma() -> int:
	return hash([tik, poz, yon, can, durum, dolu, rng.state])


## Bozuk sayı denetimi: konum, yön, can sonlu mu; herkes alanın içinde mi. Dönüş: ilk bozuk asker (-1: yok)
func denetle() -> int:
	var r: Rect2 = alan.kutu().grow(0.5)
	for i in n:
		if not poz[i].is_finite() or not is_finite(yon[i]) or not is_finite(can[i]) or not r.has_point(poz[i]):
			return i
	return -1
