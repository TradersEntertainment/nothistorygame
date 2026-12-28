class_name KumKatalog
extends RefCounted
## KUM HAVUZU D1: varlık kataloğu. Kum havuzuna konabilen her şey burada TEK kayıttır; kayıt oyunun mevcut kurucusunu
## sarar (görsel indirim yok: aynı kurucu, aynı malzeme, aynı dış hat). Bölüm/dünya kodu değişmez; eksik çarpışmayı
## sarmalayıcı ekler.
##
## Arayüz:
##   KumKatalog.kayitlar() -> Array[Dictionary]        bütün kayıtlar (sabit sıra)
##   KumKatalog.kayit(kimlik) -> Dictionary             tek kayıt ({} = yok)
##   KumKatalog.var_mi(kimlik) -> bool
##   KumKatalog.kur(host, kimlik, ayar, tohum, olcek, lod := 0) -> Node3D
##       host'un altına kök düğüm ekler ve varlığı kurar. Kök: konum/yaw/ölçek çağıranın; altında "Gorsel" (görsel +
##       varlığın kendi StaticBody3D çarpışması). Gorsel kaydın yerleşme kuralıyla zemine oturtulur: görsel kutunun en
##       alçak noktası y = -gomme (gomme kayıtta; yalnız bilinçli gömülenlerde > 0, ör. ağaç kökü).
##       Kökte meta: kum_kayit, kum_aabb (yerel, ölçeksiz seçim kutusu), kum_kurma_ms.
##   KumKatalog.gorsel_aabb(kok) / carpisma_aabb(kok) -> AABB   (kök uzayında; ölçüm ve seçim)
##   KumKatalog.karma(kok) -> String                    durağan ağacın karması (sınıf, dönüşüm, ağ kutusu, şekil);
##       köşe baytları, canlandırma durumu ve malzeme girmez.
##   KumKatalog.ayar_tam(kimlik, ayar) -> Dictionary     eksik ayarları varsayılanla doldurur
##   KumKatalog.GOC                                      eski kimlik -> yeni kimlik (belgeler okurken uygulanır)
##
## Kayıt alanları: kimlik, ad {tr, en}, kategori, sinif (tekil|serpme|anit|baglam), kurucu (bu dosyadaki statik işlev
## adı), ayak_izi (Vector2, m), yerlesme {zemine_otur, egim_sinir (derece), gomme (m)}, carpisma (açıklama),
## carpisma_not (bilinçli fark; "" = yok), lod (katmanlar), ayarlar {ad: {secenek: [...], varsayilan}}, olcek_kilit,
## olcek_aralik [en az, en çok], simge (önizlemeden üretilir: simge(kimlik)), not.
## Kural: bir varlık = bir kök düğüm + kendi çarpışması; seçim AABB ile; düzenlemede birleştirme/pişirme yok.

const CADIR := preload("res://scripts/world/ist/ordugah_cadir.gd")
const OKIT := preload("res://scripts/world/ist/ordugah_kit.gd")
const BitkiKit := preload("res://scripts/level/bitki_kit.gd")

## Kimlik göçü: kayıt adı değişirse eski ad buraya yazılır (belge okunurken uygulanır)
const GOC := {"varil": "fici", "kosk_cadir": "cadir"}

const KATEGORILER := ["sur", "yapi", "asker", "kisi", "canli", "savas", "ates", "su", "bitki", "esya"]
## Kayıt modülleri: tanim() -> Array, kur(g, kimlik, ayar, tohum, lod), arazi(kimlik, ayar, boy) -> {duz, oyuk}. Yeni tür
## eklemek: scripts/kum/varlik_<ad>.gd yaz, adını buraya ekle. (load: modüller KumKatalog'u kullanır, döngü olmasın)
const MODULLER := ["varlik_sur", "varlik_canli", "varlik_ates", "varlik_birlik", "varlik_model"]
const Donem := preload("res://scripts/kum/donem.gd")

static var _kayitlar: Array = []
static var _dizin := {}
static var _simgeler := {}


static func kayitlar() -> Array:
	if _kayitlar.is_empty():
		_kayitlar = _tanimla()
		for m: String in MODULLER:
			var gd := modul(m)
			if gd != null:
				_kayitlar.append_array(gd.call("tanim"))
		for k: Dictionary in _kayitlar:
			_dizin[String(k["kimlik"])] = k
	return _kayitlar


static func kayit(kimlik: String) -> Dictionary:
	kayitlar()
	return _dizin.get(kimlik, {})


static func modul(ad_: String) -> GDScript:
	var yol := "res://scripts/kum/%s.gd" % ad_
	return load(yol) as GDScript if ResourceLoader.exists(yol) else null


## Kayıt bu dönemde palette görünsün mü ("" = bütün dönemler). Etiketsiz kayıt ve "genel" her dönemindir
static func donemde(k: Dictionary, donem: String) -> bool:
	if donem == "":
		return true
	if k.has("model") and bool(k.get("kutuphane", false)):
		return not Donem.suz([k["model"]], donem, "modeller").is_empty()
	var d: Array = k.get("donem", [])
	return d.is_empty() or d.has(donem) or d.has(Donem.GENEL)


## Kaydın bu ayar ve boyla araziden istediği: düzlük ve oyuk (kökün yerelinde)
static func arazi(kimlik: String, ayar: Dictionary, boy := 0.0) -> Dictionary:
	var k := kayit(kimlik)
	if k.has("modul"):
		return modul(String(k["modul"])).call("arazi", kimlik, ayar_tam(kimlik, ayar), boy)
	if String(k.get("kategori", "")) == "yapi":
		return {"duz": [{"c": Vector2.ZERO, "yari": (k["ayak_izi"] as Vector2) * 0.5 + Vector2.ONE * 0.5, "pay": 5.0}]}
	return {}


## Çizgi boyunu kaydın adımına ve en kısa boyuna oturtur
static func boy_oturt(kimlik: String, boy: float) -> float:
	var k := kayit(kimlik)
	var adim := float(k.get("cizgi_adim", 0.0))
	return maxf(snappedf(boy, adim) if adim > 0.0 else boy, float(k.get("cizgi_min", 1.0)))


static func var_mi(kimlik: String) -> bool:
	kayitlar()
	return _dizin.has(kimlik)


static func ad(k: Dictionary) -> String:
	var a: Dictionary = k.get("ad", {})
	var dil := TranslationServer.get_locale().substr(0, 2)
	return String(a.get(dil, a.get("tr", k.get("kimlik", "?"))))


## Eksik ayarları varsayılanla doldurur; tanımsız ayarlar korunur (belge kaybetmez)
static func ayar_tam(kimlik: String, ayar: Dictionary) -> Dictionary:
	var out := ayar.duplicate(true)
	var k := kayit(kimlik)
	var ay: Dictionary = k.get("ayarlar", {})
	for a: String in ay.keys():
		if not out.has(a):
			out[a] = (ay[a] as Dictionary)["varsayilan"]
	return out


static func _r(kimlik: String, tr_: String, en: String, kategori: String, kurucu: String, iz: Vector2, carp: String,
		ek := {}) -> Dictionary:
	var k := {"kimlik": kimlik, "ad": {"tr": tr_, "en": en}, "kategori": kategori, "sinif": "tekil", "kurucu": kurucu,
		"ayak_izi": iz, "yerlesme": {"zemine_otur": true, "egim_sinir": 12.0, "gomme": 0.0}, "carpisma": carp,
		"carpisma_not": "", "lod": [0, 1, 2], "ayarlar": {}, "olcek_kilit": false, "olcek_aralik": [0.5, 2.0], "not": "", "kod_notu": ""}
	for a: String in ek.keys():
		if a == "yerlesme":
			(k["yerlesme"] as Dictionary).merge(ek[a], true)
		else:
			k[a] = ek[a]
	return k


static func _sec(secenek: Array, varsayilan: Variant) -> Dictionary:
	return {"secenek": secenek, "varsayilan": varsayilan}


## Sayı ayarı (kaydırma kutusu)
static func _sayi(en_az: float, en_cok: float, adim: float, varsayilan: float) -> Dictionary:
	return {"tur": "sayi", "en_az": en_az, "en_cok": en_cok, "adim": adim, "varsayilan": varsayilan}


## Serbest yazı (grup adı gibi)
static func _metin(varsayilan: String) -> Dictionary:
	return {"tur": "metin", "varsayilan": varsayilan}


## Belgedeki adlı nokta ya da adlı varlık ("" = yok)
static func _ref(tur: String) -> Dictionary:
	return {"tur": "ref", "ref": tur, "varsayilan": ""}


## Uzun liste; editör dönem paketinin `alan` listesine göre süzer (kadro, roller)
static func _liste(secenek: Array, varsayilan: Variant, alan: String) -> Dictionary:
	return {"tur": "liste", "secenek": secenek, "varsayilan": varsayilan, "alan": alan}


## İlk 15 varlık (docs/_kum/VARLIK_ENVANTERI.md "D1 için ilk 15"). Sapmalar rapor.md'de.
static func _tanimla() -> Array:
	var ev_carp := "Çarpışma şehirdekiyle aynı (IstEvler.shapes): saçak taşması, baca ve çatı süsleri görsel kutuda, gövde/çatı şekillerinin dışında."
	var ev_not := "Şehirdeki pişmiş ev ağı (IstEvler.mesh, IstSehir.v2) ve aynı çarpışma şekilleri (IstEvler.shapes); örnek tohumdan seçilir. Ölçek kilitli (şehir evleri ölçeklenmez)."
	return [
		_r("cadir", "Çadır", "Tent", "yapi", "_kur_cadir", Vector2(8.0, 5.5), "kutu (kumaş gövde, ipler hariç)",
			{"ayarlar": {"tur": _sec(["buyuk", "pasa", "catma", "can", "koni"], "buyuk"),
				"renk": _sec(["beyaz", "krem", "turuncu"], "beyaz")}, "olcek_aralik": [0.7, 1.4], "donem": ["1453"],
			"carpisma_not": "Gergi ipleri ve kazıklar görsel kutuda, çarpışmada yok (oyundaki çadırlar da öyle).",
			"kod_notu": "OrdugahCadir.ekle (otağ/oba ile aynı malzeme, kumaş nefes alır). Ölçü _tur sx/sz."}),
		_r("ev_sira", "Sıra ev", "Row house", "yapi", "_kur_ev", Vector2(6.0, 9.0), "IstEvler.shapes",
			{"carpisma_not": ev_carp, "ayarlar": {"kat": _sec([1, 2], 2)}, "olcek_kilit": true, "lod": [0, 1, 2], "kod_notu": ev_not}),
		_r("ev_dukkan", "Dükkânlı ev", "House with shop", "yapi", "_kur_ev", Vector2(7.0, 10.0), "IstEvler.shapes",
			{"carpisma_not": ev_carp, "ayarlar": {"kat": _sec([1, 2], 1)}, "olcek_kilit": true, "kod_notu": ev_not}),
		_r("ev_kule", "Kule ev", "Tower house", "yapi", "_kur_ev", Vector2(6.0, 11.0), "IstEvler.shapes",
			{"carpisma_not": ev_carp, "olcek_kilit": true, "yerlesme": {"gomme": 1.6},
			"kod_notu": ev_not + " Dış taş merdivenin ayağı sur dibine iner (ağ kökenin 1,6 m altına): düz ovada gövde tabanı zeminde, merdiven ayağı zemin altında (bilinçli gömme)."}),
		_r("ev_kulube", "Kulübe", "Hut", "yapi", "_kur_ev", Vector2(5.0, 6.0), "IstEvler.shapes",
			{"carpisma_not": ev_carp, "olcek_kilit": true, "kod_notu": ev_not}),
		_r("agac", "Ağaç", "Tree", "bitki", "_kur_agac", Vector2(1.0, 1.0), "gövde silindiri",
			{"sinif": "serpme", "ayarlar": {"tur": _sec(["servi", "cinar", "zeytin", "dut", "nar", "incir", "defne", "erguvan",
				"badem", "kiraz", "ihlamur", "fistik_cami"], "servi")}, "lod": [0, 1, 2], "olcek_aralik": [0.6, 1.4],
			"yerlesme": {"gomme": 0.3, "egim_sinir": 30.0},
			"carpisma_not": "Yalnız gövde silindiri (taç çarpışmasız; oyundaki ağaçlarla aynı).",
			"kod_notu": "BitkiKit.dugum. Tohum etkisiz (ağ türe göre sabit): çeşitlilik yaw ve ölçekle. Kök tabanı bilerek 0,25 m gömük (bitki kiti kuralı)."}),
		_r("fici", "Fıçı", "Barrel", "esya", "_kur_esya", Vector2(0.8, 0.8), "Props.solid_model",
			{"ayarlar": {"model": _sec(["Barrel"], "Barrel")}, "lod": [0]}),
		_r("sandik", "Sandık", "Crate", "esya", "_kur_esya", Vector2(1.0, 1.0), "Props.solid_model",
			{"ayarlar": {"model": _sec(["Crate_Wooden"], "Crate_Wooden")}, "lod": [0]}),
		_r("tezgah", "Tezgâh", "Market stall", "esya", "_kur_esya", Vector2(3.0, 2.0), "Props.solid_model",
			{"ayarlar": {"model": _sec(["Stall_Empty"], "Stall_Empty")}, "lod": [0]}),
		_r("el_arabasi", "El arabası", "Handcart", "esya", "_kur_esya", Vector2(2.0, 1.5), "Props.solid_model",
			{"ayarlar": {"model": _sec(["Stall_Cart_Empty"], "Stall_Cart_Empty")}, "lod": [0]}),
		_r("sancak", "Sancak", "Banner", "esya", "_kur_sancak", Vector2(1.0, 0.5), "direk silindiri ya da Props.solid_model",
			{"ayarlar": {"model": _sec(["dikili", "Banner_1"], "dikili"), "renk": _sec(["kirmizi", "yesil", "mavi", "sari"], "kirmizi")},
			"lod": [0]}),
		_r("at", "At", "Horse", "canli", "_kur_at", Vector2(0.8, 2.4), "kutu 0,7 × 1,7 × 2,3",
			{"ayarlar": {"don": _sec(["kir", "doru", "yagiz", "al"], "doru"), "ortu": _sec(["kirmizi", "mavi", "yesil"], "kirmizi")},
			"lod": [0], "olcek_kilit": true,
			"carpisma_not": "Kuyruk ve yele uçları çarpışmasız.", "kod_notu": "Oyunun binek atı Horse.new (canli_kit; kutu parça yok). Karma canlandırmayı içermez."}),
		_r("merdiven", "Kuşatma merdiveni", "Siege ladder", "savas", "_kur_merdiven", Vector2(0.9, 6.0), "Ladder ince gövdesi",
			{"ayarlar": {"boy": _sayi(3.0, 16.0, 0.1, 6.0), "egim": _sayi(8.0, 90.0, 1.0, 90.0)}, "lod": [0], "olcek_kilit": true, "yasla": true, "donem": ["1453"],
			"yerlesme": {"egim_sinir": 8.0},
			"carpisma_not": "Ladder'ın kendi ince gövdesi (basamak düzlemi); tırmanma Area3D'si seçimde/ölçümde sayılmaz.",
			"not": "Sura yakın konunca duvara yaslanır (boyu ve eğimi duvardan ölçülür). Açık yerde yere yatık durur (egim 90)."}),
		_r("asker", "Asker (donuk)", "Soldier (frozen)", "asker", "_kur_asker", Vector2(0.6, 0.6), "kutu 0,5 × min(boy, 1,75) × 0,44",
			{"ayarlar": {"taraf": _sec(["osmanli", "bizans"], "osmanli"), "silah": _sec(["spear", "sword", "bow"], "spear"), "model": _liste([""] + (load("res://scripts/kum/varlik_canli.gd").call("modeller") as Array), "", "kadro")},
			"lod": [0, 1], "olcek_kilit": true, "donem": ["1453"],
			"carpisma_not": "Crowd.place(solid) kutusu (oyundaki donmuş askerlerle aynı); mızrak ucu kutunun dışında.",
			"kod_notu": "Crowd donmuş figür (pişmiş Soldier/Person). Kaftan rengi tohumdan."}),
		_r("top", "Top", "Cannon", "savas", "_kur_top", Vector2(1.2, 2.6), "kundak + namlu kutusu",
			{"lod": [0], "olcek_kilit": true, "ayarlar": {"tur": _sec(["kucuk", "buyuk", "sahra12"], "kucuk")},
			"kod_notu": "Boş top (kundak, Pivot, namlu, Muzzle). Mürettebatlısı: top_murettebat."}),
	]


# --- Kurma ------------------------------------------------------------------------------------------------------------

static func kur(host: Node, kimlik: String, ayar := {}, tohum := 0, olcek := 1.0, lod := 0) -> Node3D:
	var k := kayit(kimlik)
	if k.is_empty():
		push_error("KumKatalog: bilinmeyen kayıt '%s'" % kimlik)
		print("KUMKATALOG bilinmeyen kayit=%s" % kimlik)
		return null
	var t0 := Time.get_ticks_usec()
	var kok := Node3D.new()
	kok.name = "Varlik"
	kok.set_meta("kum_kayit", kimlik)
	host.add_child(kok)
	var g := Node3D.new()
	g.name = "Gorsel"
	kok.add_child(g)
	var a := ayar_tam(kimlik, ayar)
	if bool(k.get("olcek_kilit", false)):
		olcek = 1.0
	if k.has("modul"):
		modul(String(k["modul"])).call("kur", g, kimlik, a, tohum, lod)
	match String(k["kurucu"]):
		"_kur_cadir": _kur_cadir(g, kimlik, a, tohum, lod)
		"_kur_ev": _kur_ev(g, kimlik, a, tohum, lod)
		"_kur_agac": _kur_agac(g, kimlik, a, tohum, lod)
		"_kur_esya": _kur_esya(g, kimlik, a, tohum, lod)
		"_kur_sancak": _kur_sancak(g, kimlik, a, tohum, lod)
		"_kur_at": _kur_at(g, kimlik, a, tohum, lod)
		"_kur_merdiven": _kur_merdiven(g, kimlik, a, tohum, lod)
		"_kur_asker": _kur_asker(g, kimlik, a, tohum, lod)
		"_kur_top": _kur_top(g, kimlik, a, tohum, lod)
	kok.scale = Vector3.ONE * olcek
	# Yerleşme: görsel kutunun en alçak noktası y = -gomme
	var yer: Dictionary = k["yerlesme"]
	if bool(yer.get("zemine_otur", true)):
		var ab := gorsel_aabb(kok, false)
		if ab.size != Vector3.ZERO:
			g.position.y += -float(yer.get("gomme", 0.0)) - ab.position.y
	var kutu: AABB = g.get_meta("kum_kutu") if g.has_meta("kum_kutu") else gorsel_aabb(kok, false)
	if not bool(yer.get("zemine_otur", true)) and kutu.position.y < -0.6 and not g.has_meta("kum_kutu"):      # temel seçim kutusuna girmez
		kutu = AABB(Vector3(kutu.position.x, -0.6, kutu.position.z), Vector3(kutu.size.x, kutu.end.y + 0.6, kutu.size.z))
	kok.set_meta("kum_aabb", kutu)
	kok.set_meta("kum_kurma_ms", float(Time.get_ticks_usec() - t0) / 1000.0)
	return kok


## Yardımcı düğümler (editör çerçevesi, etiket) bu gruptadır: ölçüme ve karmaya girmez
const YARDIMCI := "kum_yardimci"


static func _yardimci_mi(n: Node, kok: Node) -> bool:
	var q := n
	while q != null and q != kok:
		# Görünürlük bekçisi (atın kendi eklediği, yalnız pencerede çalışır): ağaçta önce mi sonra mı kurulduğuna göre yeri değişir, sahnenin parçası değil
		if q.is_in_group(YARDIMCI) or q is Area3D or q is VisibleOnScreenNotifier3D:
			return true
		q = q.get_parent()
	return false


static func _goreli(n: Node3D, kok: Node3D, olcekli: bool) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var q: Node = n
	while q != null and q != kok:
		if q is Node3D:
			xf = (q as Node3D).transform * xf
		q = q.get_parent()
	if olcekli:
		xf = Transform3D(Basis.from_scale(kok.scale), Vector3.ZERO) * xf
	return xf


## Görsel kutu (kök uzayında; olcekli = kökün ölçeği dahil). Gizli parçalar, Area3D ve yardımcılar sayılmaz.
static func gorsel_aabb(kok: Node3D, olcekli := true) -> AABB:
	var ab := AABB()
	var ilk := true
	for n in kok.find_children("*", "VisualInstance3D", true, false):
		var vi := n as VisualInstance3D
		if not (vi is GeometryInstance3D) or _yardimci_mi(vi, kok):
			continue
		if not _gorunur(vi, kok):
			continue
		if vi is MeshInstance3D and (vi as MeshInstance3D).mesh == null:
			continue
		# G30: derili ağda (HayvanModel) bağ kutusu iskelet kaymasını bilmez; dinlenme pozunun gerçek kutusu custom_aabb'de
		var gab := (vi as GeometryInstance3D).custom_aabb if (vi as GeometryInstance3D).custom_aabb.has_volume() else vi.get_aabb()
		var b := _goreli(vi, kok, olcekli) * gab
		ab = b if ilk else ab.merge(b)
		ilk = false
	return ab


static func _gorunur(n: Node3D, kok: Node3D) -> bool:
	var q: Node = n
	while q != null and q != kok:
		if q is Node3D and not (q as Node3D).visible:
			return false
		q = q.get_parent()
	return true


## Çarpışma kutusu (kök uzayında): bütün StaticBody3D şekilleri; Area3D sayılmaz.
static func carpisma_aabb(kok: Node3D, olcekli := true) -> AABB:
	var ab := AABB()
	var ilk := true
	for n in kok.find_children("*", "CollisionShape3D", true, false):
		var cs := n as CollisionShape3D
		if cs.shape == null or _yardimci_mi(cs, kok) or not (cs.get_parent() is StaticBody3D):
			continue
		var b := _goreli(cs, kok, olcekli) * _sekil_aabb(cs.shape)
		ab = b if ilk else ab.merge(b)
		ilk = false
	return ab


static func _sekil_aabb(s: Shape3D) -> AABB:
	if s is BoxShape3D:
		var z := (s as BoxShape3D).size
		return AABB(-z * 0.5, z)
	if s is CylinderShape3D:
		var c := s as CylinderShape3D
		return AABB(Vector3(-c.radius, -c.height * 0.5, -c.radius), Vector3(c.radius * 2.0, c.height, c.radius * 2.0))
	if s is CapsuleShape3D:
		var c := s as CapsuleShape3D
		return AABB(Vector3(-c.radius, -c.height * 0.5, -c.radius), Vector3(c.radius * 2.0, c.height, c.radius * 2.0))
	if s is SphereShape3D:
		var r := (s as SphereShape3D).radius
		return AABB(-Vector3.ONE * r, Vector3.ONE * r * 2.0)
	if s is ConvexPolygonShape3D:
		var p := (s as ConvexPolygonShape3D).points
		if p.is_empty():
			return AABB()
		var ab := AABB(p[0], Vector3.ZERO)
		for v in p:
			ab = ab.expand(v)
		return ab
	return s.get_debug_mesh().get_aabb()


## Durağan ağacın karması: düğüm sınıfları (ağaç sırasıyla), yuvarlanmış yerel dönüşümler (yalnız Gorsel'in kendisi ve
## doğrudan çocukları: canlandırılan iç kemikler girmez), ağ kutuları, çarpışma şekilleri.
static func karma(kok: Node3D) -> String:
	return karma_metin(kok).md5_text()


## Karmanın açık hâli: iki sahne farklı çıkarsa nerede ayrıldığı satır satır okunur
static func karma_metin(kok: Node3D) -> String:
	var s := PackedStringArray()
	s.append(String(kok.get_meta("kum_kayit", "")))
	s.append(_xf_s(kok.transform))
	if bool(kayit(String(kok.get_meta("kum_kayit", ""))).get("canli", false)):      # yaşayan: duruşu her an değişir
		return "\n".join(s)
	var g := kok.get_node_or_null("Gorsel") as Node3D
	if g:
		s.append(_xf_s(g.transform))
		for c in g.get_children():
			if c is Node3D:
				s.append(c.get_class() + _xf_s((c as Node3D).transform))
	for n in kok.find_children("*", "", true, false):
		if _yardimci_mi(n, kok):
			continue
		s.append(n.get_class())
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			s.append(_ab_s((n as MeshInstance3D).mesh.get_aabb()))
		elif n is CollisionShape3D and (n as CollisionShape3D).shape:
			s.append((n as CollisionShape3D).shape.get_class() + _ab_s(_sekil_aabb((n as CollisionShape3D).shape)))
	return "\n".join(s)


static func _xf_s(xf: Transform3D) -> String:
	var p := PackedStringArray()
	for v: Vector3 in [xf.basis.x, xf.basis.y, xf.basis.z, xf.origin]:
		p.append("%.3f,%.3f,%.3f" % [_s0(v.x), _s0(v.y), _s0(v.z)])
	return "[" + ";".join(p) + "]"


static func _ab_s(ab: AABB) -> String:
	return "(%.2f,%.2f,%.2f|%.2f,%.2f,%.2f)" % [_s0(ab.position.x), _s0(ab.position.y), _s0(ab.position.z), _s0(ab.size.x),
		_s0(ab.size.y), _s0(ab.size.z)]


static func _s0(x: float) -> float:
	var r := snappedf(x, 0.001)
	return 0.0 if is_zero_approx(r) else r


## Kurulan varlığın üçgen sayısı (en ayrıntılı katman)
static func ucgen(kok: Node3D) -> int:
	var t := 0
	for n in kok.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or _yardimci_mi(mi, kok) or not _gorunur(mi, kok):
			continue
		for i in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(i)
			var idx: Variant = arr[Mesh.ARRAY_INDEX]
			if idx is PackedInt32Array and (idx as PackedInt32Array).size() > 0:
				t += (idx as PackedInt32Array).size() / 3
			else:
				t += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return t


## Çizim çağrısı tahmini: görünen her ağ yüzeyi (+ dış hat geçişi) bir çağrı
static func cizim(kok: Node3D) -> int:
	var c := 0
	for n in kok.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or _yardimci_mi(mi, kok) or not _gorunur(mi, kok):
			continue
		for i in mi.mesh.get_surface_count():
			c += 1
			var m: Material = mi.material_override if mi.material_override else mi.get_active_material(i)
			if m and m.next_pass:
				c += 1
	return c


# --- Kurucular (mevcut kurucuları sarar) -----------------------------------------------------------------------------

static func _kur_cadir(g: Node3D, _kimlik: String, a: Dictionary, _tohum: int, lod: int) -> void:
	var tur := String(a.get("tur", "buyuk"))
	var o: Dictionary = CADIR._tur(tur, 0)
	var renk: Color = {"beyaz": Color.WHITE, "krem": OKIT.KREM, "turuncu": Color("e9b57a")}.get(String(a.get("renk", "beyaz")), Color.WHITE)
	var sx := float(o["sx"])
	var sz := float(o["sz"])
	# Çağıranlar çadırı zeminin 0,1 m altına koyar (taban y 0,1); oturtma kuralı en alçak köşeyi zemine indirir
	CADIR.ekle(g, tur, Transform3D(Basis().scaled(Vector3(sx, 1.0, sz)), Vector3(0, -CADIR.ZEMIN, 0)), renk, mini(lod, 2), "cadir")
	var mi := g.get_node("cadir") as MeshInstance3D
	var ab := mi.transform * mi.mesh.get_aabb()
	# Çarpışma: kumaş gövde (ip ve kazıklar hariç: duvar ölçüsü ~ ex/ez × 2 × ölçek)
	var w := sx * float(o["ex"]) * 2.0 * 0.96
	var d := sz * float(o["ez"]) * 2.0 * 0.96
	if tur in ["koni", "can"]:
		w = sx * 2.0 * 0.96
		d = sz * 2.0 * 0.96
	_kutu(g, Vector3(w, ab.end.y, d), Vector3(0, ab.end.y * 0.5, 0))


static func _ev_tip(kimlik: String) -> Array:
	match kimlik:
		"ev_sira": return ["sira", 2, 0.0]
		"ev_dukkan": return ["dukkan", 1, 6.0]
		"ev_kule": return ["kule", 3, 6.0]
		_: return ["kulube", 0, 0.0]


## Ev örneği: şehirdeki dizici gibi IstEvler.ornekler(kat, en az cephe) listesinden; tohumla seçilir
static func ev_ornek(kimlik: String, a: Dictionary, tohum: int) -> int:
	var t := _ev_tip(kimlik)
	var kat := int(a.get("kat", t[1]))
	var liste := IstEvler.ornekler(kat, float(t[2]))
	if liste.is_empty():
		liste = IstEvler.ornekler(kat)
	return int(liste[posmod(tohum, liste.size())])


static func _kur_ev(g: Node3D, kimlik: String, a: Dictionary, tohum: int, lod: int) -> void:
	var tip := String(_ev_tip(kimlik)[0])
	var v := ev_ornek(kimlik, a, tohum)
	# Sabit harita v2: pencere bandı ve önbellek yolu v2'ye göre (bayrak kurulur ve geri alınır)
	var eski_v2 := IstSehir.v2
	IstSehir.v2 = true
	var m := IstEvler.mesh(v, tip, mini(lod, 2))
	var sekiller := IstEvler.shapes(v, tip)
	IstSehir.v2 = eski_v2
	var mi := MeshInstance3D.new()
	mi.name = "ev"
	mi.mesh = m
	g.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Carpisma"
	for s: Array in sekiller:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	g.add_child(body)


static func _kur_agac(g: Node3D, _kimlik: String, a: Dictionary, _tohum: int, lod: int) -> void:
	var tur := String(a.get("tur", "servi"))
	var d := BitkiKit.dugum(tur, mini(lod, 2), 1.0, true)
	if lod == 0:      # yanına gidilen ağaç: şehirdeki bahçe ağacının sık yapraklı, kıvrık dallı hâli (kural bitki.gd'de)
		(d.get_node("govde_tac") as MeshInstance3D).mesh = load("res://scripts/world/ist/bitki.gd").tree_mesh(tur, 0)
	g.add_child(d)


const SANCAK_RENK := {"kirmizi": Color("a8302a"), "yesil": Color("2f6b3a"), "mavi": Color("2f4f8a"), "sari": Color("c9a23a")}

## "dikili": yere saplı direkte dalgalanan sancak (ordugâhtakinin aynısı). "Banner_1": duvar askısı; düz yerde kolu havada kalır
static func _kur_sancak(g: Node3D, kimlik: String, a: Dictionary, tohum: int, lod: int) -> void:
	if String(a.get("model", "dikili")) != "dikili":
		_kur_esya(g, kimlik, a, tohum, lod)
		return
	var Y := load("res://scripts/world/ist/ordugah_yapi.gd") as GDScript
	var Bld: GDScript = (load("res://scripts/world/ist/ordugah_kit.gd") as GDScript).get("Bld")
	var w: RefCounted = Bld.new("wood")
	var f: RefCounted = Bld.new("")
	const H := 4.6
	Y.call("sancak", w, f, Vector3(0, -0.3, 0), H + 0.3, SANCAK_RENK.get(String(a.get("renk", "kirmizi")), Color("a8302a")))
	w.call("solid_cyl", Vector3(0, H * 0.5, 0), 0.07, H)
	w.call("done", g, "dir")
	f.call("done", g, "bayrak")


static func _kur_esya(g: Node3D, _kimlik: String, a: Dictionary, _tohum: int, _lod: int) -> void:
	var ad := String(a.get("model", "Barrel"))
	if a.has("renk"):
		ad += "#" + (SANCAK_RENK.get(String(a["renk"]), Kit.CLOTH_DEFAULT) as Color).to_html(false)
	var m := Node3D.new()
	m.name = "model"
	g.add_child(m)
	for p: Array in Kit.prop_parts(ad):
		var mi := MeshInstance3D.new()
		mi.mesh = p[0]
		mi.transform = p[1]
		m.add_child(mi)
	var body := Props.solid_model(m)
	if body:
		body.name = "Carpisma"


const AT_DON := {"kir": Color("f2efe8"), "doru": Color("7a4a2a"), "yagiz": Color("2a221e"), "al": Color("9a5a32")}
const AT_ORTU := {"kirmizi": Color("b3262d"), "mavi": Color("2f4f8a"), "yesil": Color("2f6b3a")}

static func _kur_at(g: Node3D, _kimlik: String, a: Dictionary, _tohum: int, _lod: int) -> void:
	var h := Horse.new(AT_DON.get(String(a.get("don", "doru")), Color("7a4a2a")), AT_ORTU.get(String(a.get("ortu", "kirmizi")), Color("b3262d")))
	h.name = "at"
	g.add_child(h)
	# Çarpışma: gövde kutusu (kit.gd:215-219 ölçüsü, ölçeksiz) + baş/boyun kutusu (görsel kutunun ön üstü)
	var body := _kutu(g, Vector3(0.7, 1.7, 2.3), Vector3(0, 0.85, 0))
	var ab := gorsel_aabb(g.get_parent() as Node3D, false)
	var on := ab.end.z
	if on > 1.2:
		_sekil(body, Vector3(0.4, ab.end.y - 1.4, on - 1.0), Vector3(0, (ab.end.y + 1.4) * 0.5, (on + 1.0) * 0.5))


static func _kur_merdiven(g: Node3D, _kimlik: String, a: Dictionary, _tohum: int, _lod: int) -> void:
	var boy := float(a.get("boy", 6.0))
	var egim := float(a.get("egim", 90.0))
	var l := Ladder.new(boy, egim)
	l.name = "merdiven"
	l.inilir = egim < 85.0      # duvara yaslanan merdivenden çıkan iner
	g.add_child(l)
	# Ladder kendi ince gövdesini kurar (çarpışma). Yere yatıkta merkez boyun yarısına kayar; yaslanmışta ayağı kökte
	if egim >= 80.0:
		l.position = Vector3(0, 0, boy * 0.5 * sin(deg_to_rad(egim)))


static func _kur_asker(g: Node3D, _kimlik: String, a: Dictionary, tohum: int, lod: int) -> void:
	var taraf := String(a.get("taraf", "osmanli"))
	var silah := String(a.get("silah", "spear"))
	var m: ArrayMesh
	var model := String(a.get("model", ""))
	if model != "":      # kadrodan herhangi bir model (başka dönem, başka taraf): donuk figür olarak pişer
		m = Crowd.ottoman(Crowd.OTT_COATS[posmod(tohum, Crowd.OTT_COATS.size())], "bork", silah, "", model)
	elif taraf == "bizans":
		m = Crowd.byzantine(Crowd.BYZ_COATS[posmod(tohum, Crowd.BYZ_COATS.size())], silah)
	else:
		m = Crowd.ottoman(Crowd.OTT_COATS[posmod(tohum, Crowd.OTT_COATS.size())], "bork", silah)
	var mi := MeshInstance3D.new()
	mi.name = "asker"
	mi.mesh = m
	mi.material_override = Crowd.mat_for(m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	g.add_child(mi)
	# Crowd.place(..., solid=true) kutusu: 0,5 × min(boy, 1,75) × 0,44
	var h := minf(m.get_aabb().end.y, 1.75)
	_kutu(g, Vector3(0.5, h, 0.44), Vector3(0, h * 0.5, 0))


## Boş top (oyunun küçük topu; namlu -Z)
static func _kur_top(g: Node3D, _kimlik: String, a: Dictionary, _tohum: int, _lod: int) -> void:
	modul("varlik_ates").call("top_yap", g, String(a.get("tur", "kucuk")))


static func _kutu(g: Node3D, boyut: Vector3, merkez: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Carpisma"
	g.add_child(body)
	_sekil(body, boyut, merkez)
	return body


static func _sekil(body: StaticBody3D, boyut: Vector3, merkez: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = boyut
	cs.shape = bs
	cs.position = merkez
	body.add_child(cs)


# --- Simge (önizlemeden; başsızda yok) ---------------------------------------------------------------------------------

## Kendi görseli olmayan, zemini oyan kayıt (hendek): simgede küçük bir toprak parçasında oyuğuyla görünür
static func _oyuk_onizle(kok: Node3D, kimlik: String, a: Dictionary) -> bool:
	var m := String(kayit(kimlik).get("modul", ""))
	if m != "varlik_sur":
		return false
	var oyuk: Array = (modul(m).call("arazi", kimlik, ayar_tam(kimlik, a), float(a.get("_boy", 6.0))) as Dictionary).get("oyuk", [])
	if oyuk.is_empty():
		return false
	var t: RefCounted = load("res://scripts/kum/arazi.gd").new()
	var kap := Node3D.new()
	kok.add_child(kap)
	var y: Vector2 = oyuk[0]["yari"]
	kap.position = Vector3(oyuk[0]["c"].x, 0, oyuk[0]["c"].y)
	for o: Dictionary in oyuk:
		o["c"] = (o["c"] as Vector2) - Vector2(kap.position.x, kap.position.z)
	t.call("ayarla", {"tur": "duz", "ot": false}, [], oyuk)
	t.call("kur", kap, 0.5, y * 2.0 + Vector2(3, 5))
	return true


## 128×128 simge: varlık kendi SubViewport'unda kurulur, tek kare çizilir. Başsız koşuda null (görüntü yok).
static func simge(host: Node, kimlik: String, ayar := {}) -> Texture2D:
	var anahtar := kimlik + ("" if ayar.is_empty() else str(ayar))
	if _simgeler.has(anahtar):
		return _simgeler[anahtar]
	if DisplayServer.get_name() == "headless":
		return null
	var vp := SubViewport.new()
	vp.size = Vector2i(128, 128)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	host.add_child(vp)
	var isik := DirectionalLight3D.new()
	isik.rotation_degrees = Vector3(-46, -38, 0)
	isik.light_energy = 1.1
	vp.add_child(isik)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.8)
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var a := ayar.duplicate()
	if bool(kayit(kimlik).get("cizgi", false)):
		a["_boy"] = boy_oturt(kimlik, 16.0)
	var kok := kur(vp, kimlik, a)
	var ab := gorsel_aabb(kok)
	if ab.size.length() < 0.05 and _oyuk_onizle(kok, kimlik, a):
		ab = gorsel_aabb(kok)
	elif ab.size.length() < 0.05 or bool(kayit(kimlik).get("canli", false)):      # ışık, duman, kişi: seçim kutusu
		ab = kok.get_meta("kum_aabb", ab)
	var cam := Camera3D.new()
	cam.fov = 35.0
	vp.add_child(cam)
	var r := maxf(ab.size.length() * 0.5, 0.3)
	var mrk := ab.get_center()
	cam.position = mrk + Vector3(0.75, 0.55, 1.0).normalized() * r / tan(deg_to_rad(17.5)) * 1.05
	cam.look_at(mrk, Vector3.UP)
	cam.far = r * 8.0 + 50.0
	cam.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	var tx := ImageTexture.create_from_image(img)
	_simgeler[anahtar] = tx
	vp.queue_free()
	return tx
