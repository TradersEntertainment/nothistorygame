extends RefCounted
## Yol ağını oyunun dünyasından verir. Eski dünya (World1453): pişmiş yol_veri_eski.res. v2 (IstDunya): pişmiş sur dışı ağı
## (yol_veri_v2.res) ile o bölümde kurulan şehir sokakları (IstSehir.sokak; bölümün oyun alanına göre değişir) birleşir.
## ARAYÜZ (hepsi static): dunya(tree) → "eski" | "v2" | "" · iste(dunya) (iş parçacığında kurmaya başlar)
##   hazir(dunya) → yol_agi örneği ya da null. Bölümden bölüme yaşar: kapı ve alan kararı buna değil kopya()'sına verilir
##   birak() → bellekteki ağlar bırakılır (ana menüye dönünce)
##   yol_ekle(noktalar, en) → bölümün kendi kurduğu sokak (31o'nun caddesi) v2 ağına katılır
## Veriyi üreten: yol_pisir.gd (koşu: tests/_cevre/acik_yol_ham.gd + D:/oyun_gecici/mini_yol/pisir.gd)

const Bekle := preload("res://scripts/veri/bekle.gd")

const AG := preload("res://scripts/acikdunya/yol_agi.gd")
const VERI := "res://scripts/acikdunya/yol_veri_%s.res"

static var _ag := {}            # dünya → yol_agi
static var _is := {}            # dünya → [görev kimliği, kutu]
static var _sokak: Object       # v2 ağının kurulduğu sokak düzeni
static var _ek: Array = []      # bölümün eklediği sokaklar; _ek_sokak düzeniyle birlikte geçerli
static var _ek_sokak: Object
static var _ek_say := 0         # yapımı süren ağ eskidiyse atılır


static func dunya(tree: SceneTree) -> String:
	if MapView.field(tree) == null:
		return ""
	return "v2" if MapView.v2 else "eski"


static func hazir(d: String) -> RefCounted:
	if d == "v2" and _ag.has(d) and _sokak != IstSehir.sokak:
		_ag.erase(d)
	if _ag.has(d):
		return _ag[d]
	if _is.has(d) and WorkerThreadPool.is_task_completed(_is[d][0]):
		Bekle.gorev(_is[d][0])
		var kutu: Array = _is[d][1]
		var eskidi: bool = d == "v2" and (_is[d][2] != _ek_say or _sokak != IstSehir.sokak)
		_is.erase(d)
		if not kutu.is_empty() and not eskidi:
			_ag[d] = kutu[0]
			return kutu[0]
	return null


static func iste(d: String) -> void:
	if d == "" or _is.has(d) or hazir(d) != null or not ResourceLoader.exists(VERI % d):
		return
	var kutu: Array = []
	if d == "v2":
		var s: IstSokak = IstSehir.sokak
		if s == null or s.streets.is_empty():
			return                                    # şehir daha kurulmadı: sonraki istekte
		_sokak = s
		var iz := {"occ": s.occ, "x0": s.x0, "z0": s.z0, "nx": s.nx, "nz": s.nz, "g": IstSokak.G}
		var st: Array = s.streets.duplicate()
		var ek: Array = _ek.duplicate() if _ek_sokak == s else []
		_is[d] = [WorkerThreadPool.add_task(func() -> void:
			kutu.append(birlestir(_oku(d), st + _ekler(st, ek, iz), iz)), false, "yol_agi_v2"), kutu, _ek_say]
	else:
		_is[d] = [WorkerThreadPool.add_task(func() -> void:
			var a := AG.new()
			a.kur(yol_kat(_yeni_kati(_oku(d), YENI_KATI), preload("res://scripts/acikdunya/halic_eksen.gd").EK_YOL))
			a.meydan_kur()                     # bir kez, burada: kopyalar ortak kullanır
			kutu.append(a), false, "yol_agi_eski"), kutu, 0]


## noktalar: v2 dünya (x, z). Şehrin sokak düzeni bölümün oyun alanını boş bırakır; oradaki sokağı bölüm bildirir.
static func yol_ekle(noktalar: PackedVector2Array, en := 6.0) -> void:
	if _ek_sokak != IstSehir.sokak:
		_ek = []
		_ek_sokak = IstSehir.sokak
	for e: Dictionary in _ek:
		if e["pts"] == noktalar:
			return                                 # aynı dünyada ikinci kez bildirildi
	_ek.append({"pts": noktalar, "w": en, "tur": "yol"})
	_ek_say += 1
	_ag.erase("v2")


## Bölümün sokakları, iki ucundan en yakın şehir sokağına uzatılmış; ızgarada yerleri açılır. Uç önce kendi doğrultusunda oyun
## alanından çıkar (oradaki evler ızgarada yazılı değildir, yana sapan yol içlerinden geçerdi); önü sur ya da evse kapalı uçtur.
static func _ekler(st: Array, ek: Array, iz: Dictionary) -> Array:
	if ek.is_empty():
		return []
	var sp := PackedVector2Array()
	for s: Dictionary in st:
		sp.append_array(s["pts"])
	var out: Array = []
	for e: Dictionary in ek:
		var pl := (e["pts"] as PackedVector2Array).duplicate()
		for uc in 2:
			var q := pl[pl.size() - 1]
			var yon := (q - pl[pl.size() - 2]).normalized() * 2.0
			for k in 30:
				if AG.hucre(iz, q) != 3:
					break
				q += yon
			if not AG.hucre(iz, q) in [2, 3, 4]:
				var yl := AG._kapi_yolu(iz, q, sp, false)
				if not yl.is_empty():
					pl.append_array(yl[1])
			pl.reverse()
		_yolu_ac(iz, pl, float(e["w"]) * 0.5 + 2.0)
		out.append({"pts": pl, "w": e["w"], "tur": e["tur"]})
	return out


## Sokağın doluluk ızgarasındaki yeri açılır (oyun alanı "dolu" yazılıdır); iz'in kendi kopyası değişir
static func _yolu_ac(iz: Dictionary, pl: PackedVector2Array, r: float) -> void:
	var occ := (iz["occ"] as PackedByteArray).duplicate()      # oyunun kendi ızgarası değişmesin
	var g := float(iz["g"])
	for i in pl.size() - 1:
		var k := maxi(1, int(ceil(pl[i].distance_to(pl[i + 1]) / g)))
		for j in k + 1:
			var q := pl[i].lerp(pl[i + 1], float(j) / k)
			var c := Vector2i(int((q.x - float(iz["x0"])) / g), int((q.y - float(iz["z0"])) / g))
			var n := int(ceil(r / g))
			for x in range(maxi(c.x - n, 0), mini(c.x + n, int(iz["nx"]) - 1) + 1):
				for y in range(maxi(c.y - n, 0), mini(c.y + n, int(iz["nz"]) - 1) + 1):
					if Vector2(x - c.x, y - c.y).length() * g <= r:
						occ[y * int(iz["nx"]) + x] = 0
	iz["occ"] = occ


## Pişmiş yol ağına sonradan bir yol katar (y: veri, bugün halic_eksen.gd EK_YOL): tarif yürünen yolun üstünden gitsin. Yolun her
## köşesi en yakın patikaya da bağlanır; yola her yerden girilip çıkılır. y: "cizgi" [(x, z)…] · "kapi" ağdaki geçidin adı, "kapi_z" çizginin
## bu z'den ötesi geçit kapalıyken yoktur (karası bölümün kendi arazisidir) · "son" [(x, z)…] çizginin ucundan geçidin başına, eşyanın arasından
static func yol_kat(v: Dictionary, y: Dictionary) -> Dictionary:
	var o := v.duplicate()
	var p: PackedVector2Array = (v["p"] as PackedVector2Array).duplicate()
	var e: PackedInt32Array = (v["e"] as PackedInt32Array).duplicate()
	var t: PackedByteArray = (v["tur"] as PackedByteArray).duplicate()
	var w: PackedFloat32Array = (v["en"] as PackedFloat32Array).duplicate()
	var k: PackedInt32Array = (v["kapi"] as PackedInt32Array).duplicate()
	var kara := {}      # karadaki düğümler (su yolu ve iskele ucu değil)
	for i in t.size():
		if t[i] in [AG.YOL, AG.PATIKA, AG.ORDUGAH, AG.KIZAK]:
			kara[e[i * 2]] = true
			kara[e[i * 2 + 1]] = true
	var a := AG.new()
	a.engel_kur(v.get("engel", PackedVector2Array()))
	var kopru := -1
	for i in (v["kapilar"] as Array).size():
		if v["kapilar"][i]["ad"] == y["kapi"]:
			kopru = i
	var once := -1
	for q: Vector2 in y["cizgi"]:
		var dolgu := once >= 0 and p[once].y > float(y["kapi_z"])
		if dolgu and kopru < 0:
			break
		var bu := p.size()
		p.append(q)
		var yakin := -1
		var uz := 75.0
		for i: int in kara if not dolgu else {}:
			var u := p[i].distance_to(q)
			if u < uz and not a.engelli(p[i], q):
				uz = u
				yakin = i
		# Son parça da karadan geçen yoldur: "köprü" türünde at yavaş sayılıyor, altın iz çadırların içinden geçen patikaya sapıyordu
		for b: Array in [[once, AG.YOL, 6.0], [yakin, AG.PATIKA, 3.0]]:
			if int(b[0]) >= 0:
				e.append_array([int(b[0]), bu])
				t.append(int(b[1]))
				w.append(float(b[2]))
				k.append(kopru if dolgu else -1)
		once = bu
	for q: Vector2 in y["son"] if kopru >= 0 else []:
		p.append(q)
		e.append_array([once, p.size() - 1])
		t.append(AG.YOL)
		w.append(4.0)
		k.append(kopru)
		once = p.size() - 1
	var bas: Variant = (v["yer"] as Dictionary).get(y["kapi"])
	for i in (v["p"] as PackedVector2Array).size() if kopru >= 0 and bas is Vector2 else 0:
		if p[i].distance_to(bas) < 1.0:
			e.append_array([once, i])
			t.append(AG.KOPRU)
			w.append(6.0)
			k.append(kopru)
			break
	for b: Array in [["p", p], ["e", e], ["tur", t], ["en", w], ["kapi", k]]:
		o[b[0]] = b[1]
	return o


static func birak() -> void:
	for d: String in _is:
		Bekle.gorev(_is[d][0])
	_is.clear()
	_ag.clear()
	_ek = []
	_ek_sokak = null
	_sokak = null


## Ordugâh meydanında veri pişirildikten sonra yeri değişen katılar (ağın x, z'si; ordugâhta x' = 30 − x, z' = 418 − z).
## Tavuk avlusunun çiti (CampDay._build_chicken_yard) kaydı: çadıra giden iz çitin içinden geçiyordu. İkincisi meydanın kuzeyindeki
## kırmızı şeritli çadır (ordugâhta 9,5 / 34,7): sipere giden iz ortasından geçiyor, yol gösteren çadıra dayanıyordu.
## Bulan: tests/_cevre/yol_engel.gd. Veri yeniden pişince boşaltılır.
const YENI_KATI := [Rect2(44.2, 413.0, 6.0, 7.0), Rect2(17.4, 380.2, 6.2, 6.2)]


## Katılar doluluk ızgarasına işlenir; içlerinden geçen yol çevrelerinden dolanır, içlerinde kalan ucun yolu kalkar
static func _yeni_kati(v: Dictionary, katilar: Array) -> Dictionary:
	if katilar.is_empty() or (v.get("meydan", {}) as Dictionary).is_empty():
		return v
	var my: Dictionary = (v["meydan"] as Dictionary).duplicate()
	var dolu: PackedByteArray = (my["dolu"] as PackedByteArray).duplicate()      # paketli dizi başvuruyla gelir
	var n := int(my["n"])
	for k: Rect2 in katilar:
		var g := k.grow(0.4)
		for z in range(maxi(0, floori(g.position.y - float(my["z0"]))), mini(n, ceili(g.end.y - float(my["z0"])))):
			for x in range(maxi(0, floori(g.position.x - float(my["x0"]))), mini(n, ceili(g.end.x - float(my["x0"])))):
				dolu[z * n + x] = 1
	my["dolu"] = dolu
	var y := v.duplicate()
	y["meydan"] = my
	var p: PackedVector2Array = (v["p"] as PackedVector2Array).duplicate()
	var e: PackedInt32Array = v["e"]
	var tur: PackedByteArray = v["tur"]
	var en: PackedFloat32Array = v["en"]
	var kapi: PackedInt32Array = v["kapi"]
	var e2 := PackedInt32Array()
	var tur2 := PackedByteArray()
	var en2 := PackedFloat32Array()
	var kapi2 := PackedInt32Array()
	var ara: AStarGrid2D = null
	for i in e.size() / 2:
		var a := p[e[i * 2]]
		var b := p[e[i * 2 + 1]]
		var degdi: Array = katilar.filter(func(k: Rect2) -> bool: return k.has_point(a) or k.has_point(b) or AG._kutu_keser(k, a, b))
		var uclar := PackedInt32Array([e[i * 2], e[i * 2 + 1]])
		if not degdi.is_empty():
			if degdi.any(func(k: Rect2) -> bool: return k.has_point(a) or k.has_point(b)):
				continue
			if ara == null:
				ara = AG.meydan_agi(my)
			var h := AG.meydan_yolu(my, ara, a, b)
			if h.is_empty():
				continue
			uclar = PackedInt32Array([e[i * 2]])
			for j in range(1, h.size() - 1):
				uclar.append(p.size())
				p.append(h[j])
			uclar.append(e[i * 2 + 1])
		for j in uclar.size() - 1:
			e2.append(uclar[j])
			e2.append(uclar[j + 1])
			tur2.append(tur[i])
			en2.append(en[i])
			kapi2.append(kapi[i])
	y["p"] = p
	y["e"] = e2
	y["tur"] = tur2
	y["en"] = en2
	y["kapi"] = kapi2
	return y


static func _oku(d: String) -> Dictionary:
	return (ResourceLoader.load(VERI % d, "", ResourceLoader.CACHE_MODE_IGNORE) as Resource).get_meta("ag")


## Sur dışı ağı + şehir sokakları: kapının içindeki nokta en yakın sokağa bağlanır
static func birlestir(dis: Dictionary, sokaklar: Array, iz: Dictionary) -> RefCounted:
	var a := AG.new()
	a.engel_kur(dis["engel"])
	a.kur(AG.birles(dis, AG.sokaktan(sokaklar, iz, a), iz))
	return a
