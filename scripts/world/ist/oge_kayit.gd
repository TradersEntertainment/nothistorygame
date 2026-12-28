extends RefCounted
## ÖĞE KAYDI: v2 şehrinin anıtları ve sur dilimlerinin pişmiş katmanları (IstSehir._on_pisir) diske bir kez yazılır, sonraki açılışlarda
## oradan serilir. Eskiden 150'den çok anıt ve sur dilimi her bölüm açılışında baştan örülüp pişiriliyordu (23. bölümde ~28 sn).
## Kaydın adı öğeyi belirleyen her şeyin özetidir: kod, öğe, altındaki arazi, sur hattının kademeleri, gece/model anahtarları; biri değişirse
## eski kayıt okunmaz. Kayda sığmayan öğe (alev, bayrak, hazır model) eskisi gibi kurulur. Taşıyan: level/kurulu_kayit.gd. class_name YOK.
##   OGE.hazirla()                        # şehrin ortak durumunun özeti (arazi, sur kademeleri son hâlini alınca, bir kez)
##   OGE.iste(it, lod)                    # kaydı varsa iş parçacığında okumaya başlar
##   var n := OGE.ser(it, lod)            # kayıttan kurulan katman ("L1"); yoksa null: çağıran _build ile kurar
##   OGE.yaz(it, lod, n, ms)              # kurulmuş ve ağları bitmiş (World1453.ertele_bitir) katman
## Sınama: tests/_cevre/hiz_ist.gd (kurulanla serilen bit bit aynı mı)

const Kayit := preload("res://scripts/level/kurulu_kayit.gd")
const SOKAK := preload("res://scripts/world/ist/sokak.gd")
const SURDOKU := preload("res://scripts/world/ist/sur_doku.gd")
const OTURTMA := preload("res://scripts/world/ist/sur_oturtma.gd")
const ESER := preload("res://scripts/world/ist/sehir_eser.gd")
const SURKIT := preload("res://scripts/world/ist/sur_kit.gd")
const GORUNUS := preload("res://scripts/world/ist/sur_gorunus.gd")
const AD := "istoge"
const PAY := 45.0                       # öğenin çevresinde arazisi imzaya giren şerit (m)
## Kurucuların kullandığı betik klasörleri (geliştirmede imzaya hepsinin özeti girer; pakette yalnız oyunun sürümü)
const KLASOR := ["res://scripts/world/ist/", "res://scripts/world/"]
## İnsan, yürüme ve uçuş betikleri: anıtın ağına girmez, sık değişir (değişince bütün kayıtlar boşa yenilenmesin)
const KARISMAZ := ["world_walk", "world_flight", "rear_life", "shader_warmup", "city_life", "hayat", "ordugah_kisi", "ordugah_yonetici"]
const KALEM := ["props", "dressing", "cati_ag", "agac_kume", "bitki_kit", "mutfak", "ahsap_ag", "scenery", "nature", "lowpoly", "moloz", "mekan_doku", "kaldirim", "slipway",
	"blachernae", "byz_city", "ayasofya", "kurulu_kayit", "flame", "donanma"]

static var acik := OS.get_environment("IST_OGE_KAYIT") != "0"
static var say := {"serilen": 0, "yazilan": 0, "sigmayan": 0}
static var neden := {}                  # kayda sığmayan öğe → nedeni (sınama)
static var _genel := ""                 # hazirla(): kod ve şehrin ortak durumu
static var _sur := ""                   # hazirla(): sur hattının kademeleri
static var _bul := {}                   # doku ya da malzeme → adı
static var _bul_n := -1
static var _ser_ms := 0.0
static var _kur_ms := 0.0
static var _pahali: Array = []


# ---------------------------------------------------------------- imza

## "" = bu katman kaydedilmez (hazır modelle kurulan anıt zaten ucuz; kurucusunun girdisi bilinmeyen öğe her seferinde kurulur)
static func imza(it: Dictionary, lod: int) -> String:
	if not acik or it.has("gm") or it.has("gm_parca") or it.get("tek", false) or String(it["id"]) in ["hub_sehir", "hub_saray"] or (it.has("make") and not it.has("girdi")):
		return ""
	var p: Vector3 = it["pos"]
	var r := maxf(float(it.get("r", 10.0)), maxf(float(it.get("len", 0.0)), float(it.get("glen", 0.0))) * 0.5) + PAY
	var k: Array = [_genel, lod, String(it["id"]), p, float(it.get("yaw", 0.0)), float(it.get("k", 1.0)), String(it.get("mod", "")), it.get("girdi", [])]
	for a: String in ["hat", "kapi_hat", "glen", "len", "walk", "mk"]:
		k.append(it.get(a))
	k.append((it.get("data", {}) as Dictionary).get("gercek_olcu", Vector3.ZERO))
	if lod == 2:
		k.append(_arazi(Vector2(p.x, p.z), r))      # uzak katman yerleştirme sürerken kurulur: sonraki düzlemeler araziyi değiştirir
	else:
		if not it.has("kayit_ar"):
			it["kayit_ar"] = _ozet(_arazi(Vector2(p.x, p.z), r))
		k.append(it["kayit_ar"])
	if it.has("hat") or it.has("kapi_hat") or String(it.get("mod", "")) in IstSehir.SUR_MOD:
		k.append(_sur)
	return _ozet(k)


static func hazirla() -> void:
	_genel = _ozet([SOKAK.onbellek_imza(_betikler()), IstSehir.active.gece if is_instance_valid(IstSehir.active) else false, GModel.acik(), GModel.gece, IstGeo.OX,
		IstGeo.OZ, IstGeo.S, IstGeo.kiyi_yumusat, IstSehir.kapilar_kapali(), IstSurlar.sehir_alt, Props.outlines, Dressing.DOKU,
		SurSet.eski_istendi(""), SURKIT.ADAY.map(SURKIT.acik)])
	_sur = _ozet([OTURTMA.bantlar, OTURTMA.kusak, OTURTMA.dy_kayit, OTURTMA.ic_y_ozel])


static func _ozet(k: Array) -> String:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_MD5)
	c.update(var_to_bytes(k))
	return c.finish().hex_encode().substr(0, 20)


## Öğenin altındaki ve çevresindeki araziyi belirleyen düzlük kayıtları (sırasıyla: sonraki öncekinin üstüne yazar) ve bölge yaması
static func _arazi(m: Vector2, r: float) -> Array:
	var l: Array = []
	var no := {}
	for cx in range(floori((m.x - r) / 64.0), floori((m.x + r) / 64.0) + 1):
		for cz in range(floori((m.y - r) / 64.0), floori((m.y + r) / 64.0) + 1):
			for i: int in IstGeo._duz_izg.get(Vector2i(cx, cz), []):
				no[i] = true
	var sira := no.keys()
	sira.sort()
	for i: int in sira:
		var d: Array = IstGeo._duz[i]
		if (d[0] as Vector2).distance_to(m) < float(d[1]) + float(d[3]) + r:
			l.append(d)
	for y: Array in IstGeo._yama:
		if (y[0] as Vector2).distance_to(m) < float(y[2]) + r:
			var h := PackedFloat32Array()
			for j in 41:
				for i in 41:
					h.append(IstGeo.h(m.x + (i / 20.0 - 1.0) * r, m.y + (j / 20.0 - 1.0) * r))
			l.append([y[0], y[1], y[2], h])
	return l


static func _betikler() -> Array:
	var l: Array = []
	for d: String in KLASOR:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd") and not KARISMAZ.any(func(a: String) -> bool: return f.begins_with(a)):
				l.append(d + f)
	for f: String in KALEM:
		l.append("res://scripts/level/%s.gd" % f)
	l.sort()
	if l.size() < KALEM.size() + 2:      # paketli oyun: betik metni yok, sürüm girer
		l.append("res://scripts/world/ist/sehir.gd")
	return l


# ---------------------------------------------------------------- okuma, serme, yazma

## acele: hemen ardından ser() çağrılacak (uzak katman yerleştirme sırasında kurulur)
static func iste(it: Dictionary, lod: int, acele := false) -> void:
	var im := imza(it, lod)
	if im == "":
		return
	it.get_or_add("kayit_im", {})[lod] = im
	if Kayit.var_mi(AD, im):
		it.get_or_add("kayit", {})[lod] = Kayit.Okuma.new(AD, im, acele)


## Kayıttan kurulan katman, öğenin tutucusunun altında; kayıt yoksa ya da okunamadıysa null
static func ser(it: Dictionary, lod: int) -> Node3D:
	var o: Kayit.Okuma = (it.get("kayit", {}) as Dictionary).get(lod)
	if o == null:
		return null
	(it["kayit"] as Dictionary).erase(lod)
	var k := o.kayit()
	if k.is_empty():
		return null
	var s := Kayit.Serim.new(k, it["holder"], {"*": ad_al})
	s.adim()
	var n := s.kok as Node3D
	if it.has("hat") or it.has("kapi_hat") or String(it.get("mod", "")) in IstSehir.SUR_MOD:
		SURDOKU.gece_izle(n)
	if IstSehir.v2 and not it.has("make"):
		n.set_meta("zemin", IstSehir._yama_yer(it["pos"], float(it["yaw"])))
	say["serilen"] += 1
	return n


static func yaz(it: Dictionary, lod: int, n: Node3D) -> void:
	var im: String = (it.get("kayit_im", {}) as Dictionary).get(lod, "")
	if im == "" or not is_instance_valid(n) or n.has_meta("depo"):
		return
	var k := al(n)
	if k.is_empty():
		neden["%s/%d" % [it["id"], lod]] = Kayit.neden
		say["sigmayan"] += 1
		return
	Kayit.yaz(AD, im, k)
	say["yazilan"] += 1


## Ön pişirmenin dökümü: serilenlerin ve baştan kurulanların süresi, en pahalı kurulanlar
static func sure(it: Dictionary, lod: int, once: int, ms: float) -> void:
	if int(say["serilen"]) > once:
		_ser_ms += ms
	else:
		_kur_ms += ms
		_pahali.append([ms, "%s/%d" % [it["id"], lod]])


static func yazdir() -> void:
	_pahali.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("ISTOGEKAYIT %s ser_ms=%d kur_ms=%d pahali=%s" % [say, _ser_ms, _kur_ms, _pahali.slice(0, 14).map(func(a: Array) -> String: return "%s:%d" % [a[1], a[0]])])
	_pahali.clear()
	_ser_ms = 0.0
	_kur_ms = 0.0


static func al(n: Node3D) -> Dictionary:
	# serimde yeniden kurulanlar kayda girmez: gece izleyicisi (sur_doku.gd) ve zemin sorusu (_yama_yer)
	var iz := n.get_node_or_null("SurGeceIzle")
	if iz != null:
		n.remove_child(iz)
	var im := {}
	for a in ["zemin", "yer"]:
		if n.has_meta(a):
			im[a] = n.get_meta(a)
			n.remove_meta(a)
	var gor := n.visible
	n.visible = true
	var k := Kayit.al(n, {"?": ad_bul})
	n.visible = gor
	for a: String in im:
		n.set_meta(a, im[a])
	if iz != null:
		n.add_child(iz)
	return k


# ---------------------------------------------------------------- kodla üretilen ortak dokular ve malzemeler: ad ↔ kaynak

## (evler.gd de kullanır) Tanınan kaynağın adı; "" = tanınmadı (kayıt onu özellik özellik yazmayı dener ya da öğe kayda sığmaz)
static func ad_bul(r: Resource) -> String:
	if r is ShaderMaterial:
		for a: String in SURDOKU._mats:
			if SURDOKU._mats[a] == r:
				var m := r as ShaderMaterial
				return "sur|" + var_to_str([int(m.get_shader_parameter("tur")), m.get_shader_parameter("renk"), float(m.get_shader_parameter("yerel_dip")) > 0.5])
		for a: String in Flame._mats:
			if Flame._mats[a] == r:      # ortak alev malzemesi: gün ışığını Flame.update_day hepsine birden yazar
				var m := r as ShaderMaterial
				return "alev|" + var_to_str([a.get_slice("|", 0), m.get_shader_parameter("energy"), m.get_shader_parameter("core_color"), m.get_shader_parameter("edge_color")])
	var n := Props._noise_cache.size() + ESER._palet_tex.size() + IstBitkiYama._gtex.size() + IstBitkiYama._gmats.size() + GORUNUS._moloz.size()
	if n != _bul_n:
		_bul_n = n
		_bul.clear()
		for a: String in _sabit():
			var c: Callable = _sabit()[a]
			_bul[c.call()] = a
		for a in Props._noise_cache:
			_bul[Props._noise_cache[a]] = "desen|" + String(a)
		for a in IstBitkiYama._gmats:
			_bul[IstBitkiYama._gmats[a]] = "yama|" + var_to_str(IstBitkiYama._galan[a])
		for a: String in GORUNUS._moloz:
			_bul[GORUNUS._moloz[a]] = "moloz|" + a
		for a in IstBitkiYama._gtex:
			var t: Variant = IstBitkiYama._gtex[a]
			for i in ((t as Array).size() if t is Array else 1):
				_bul[t[i] if t is Array else t] = "tarla%s|%s" % [i if t is Array else "", a]
		for t: Variant in _bul.keys():
			if t is Texture2D and ESER._palet_tex.has((t as Texture2D).get_rid()) and ESER._palet_tex[(t as Texture2D).get_rid()] != t:
				_bul[ESER._palet_tex[(t as Texture2D).get_rid()]] = "palet|" + String(_bul[t])
	return _bul.get(r, "")


static func ad_al(ad: String) -> Resource:
	var b := ad.get_slice("|", 0)
	var s := ad.substr(b.length() + 1)
	match b:
		"sur":
			var d: Array = str_to_var(s)
			return SURDOKU.mat(d[0], d[1], d[2])
		"alev":
			var d: Array = str_to_var(s)
			return Flame.mat(d[0], d[1], d[2], d[3])
		"desen":
			return Props._pattern_tex(s)
		"tarla":
			if not IstBitkiYama._gtex.has(s):
				IstBitkiYama._gtex[s] = IstBitkiYama.ground_tex(s)
			return IstBitkiYama._gtex[s]
		"tarla0", "tarla1":
			return IstBitkiYama._tarla_doku(s)[int(b.right(1))]
		"yama":
			var d: Array = str_to_var(s)
			return IstBitkiYama.ground_mat(d[0], d[1])
		"moloz":
			return GORUNUS._moloz_mat(Color.html(s))
		"palet":
			return ESER._tex_of(ad_al(s) as Texture2D)
	return (_sabit()[ad] as Callable).call()


static func _sabit() -> Dictionary:
	return {"siva": Dressing.siva_doku, "sira": Dressing.sira_doku, "agac": Props.agac_doku, "kalas": Props.kalas_doku,
		"damar": func() -> Resource: return preload("res://scripts/level/mutfak.gd").damar_mat().albedo_texture,
		"yontma": func() -> Resource: return load("res://scripts/level/mekan_doku.gd").yontma_mat().albedo_texture,
		"toprak": func() -> Resource: return Props.toprak_mat(Color.WHITE).albedo_texture,
		"kiremit": func() -> Resource: return Props.cati_mat().albedo_texture,
		"kirik_m": (load("res://scripts/level/moloz.gd") as GDScript).kirik_mat, "gulle_izi": IstSurlarAyrinti._iz_mat, "liman_su": (load("res://scripts/level/donanma.gd") as GDScript).liman_su_mat,
		"kalas_m": (load("res://scripts/world/ist/eski_sur.gd") as GDScript)._kalas_mat, "oda": ESER._oda_mat,
		"balik_agi": (load("res://scripts/level/donanma.gd") as GDScript).balik_agi_mat,
		"bez": (load("res://scripts/level/mutfak.gd") as GDScript).bez_mat.bind(false), "bez_i": (load("res://scripts/level/mutfak.gd") as GDScript).bez_mat.bind(true),
		"kanat": IstSurlarKapi.damar_doku, "kirik": func() -> Resource: return load("res://scripts/level/moloz.gd").kirik_mat().albedo_texture,
		"zemin_sur": (load("res://scripts/world/ist/sur_zemin.gd") as GDScript)._mat, "etek": (load("res://scripts/world/ist/sur_oturtma_ag.gd") as GDScript).etek_malzeme,
		"bant": (load("res://scripts/world/ist/sur_oturtma_ag.gd") as GDScript)._bant_malzeme,
		"dressing": Dressing._material, "duvar": Dressing.duvar_mat,
		"cali": (load("res://scripts/level/agac_kume.gd") as GDScript).mat, "cali_i": (load("res://scripts/level/agac_kume.gd") as GDScript).mat.bind(true), "bitki": (load("res://scripts/level/bitki_kit.gd") as GDScript).mat,
		"kumas": (load("res://scripts/world/ist/kumas.gd") as GDScript).mat, "kumas_l": (load("res://scripts/world/ist/kumas.gd") as GDScript).mat.bind(false)}
