class_name IstEvModel
extends RefCounted
## G29: v2 şehrinin evleri gerçekçi modellerle (Tripo `ev3` kiti; docs/_ajan/gorev/G29_ev.md).
##
## Her `ev3` modeli şehrin bir ev SINIFINDAN türetildi ve o sınıfın temsilcisi prosedürel evin (IstEvler.mesh) AABB'sine
## oturtuldu: köken taban ortası, zemin y≈0, cephe +z. Yani evin xf'iyle ölçek 1, dönüş 0, gömme yok (DÜZELTME 5).
## Çarpışma ve tırmanma değişmez (IstEvler.shapes, sehir.gd _cell_col); model ona oturur.
##
## Çizim (DÜZELTME 2): model evler birleşik ağa pişirilmez. 64 m hücre başına, model parçası başına bir MultiMesh
## (GModel.pismis_ag: dönüşüm köşelere gömülü, LOD üretilmiş), 0–MODEL_M m. Aynı hücrede aynı evlerin prosedürel
## orta katmanı (IstEvler.mesh lod 1, birleşik) MODEL_M–IstSehir.MID; uzak (lod 2) katman sehir.gd'de olduğu gibi.
## İkisi aynı düğüm konumundan ölçülür: geçişte delik ya da çift görüntü yok.
##
## Ya hep ya hiç (KARARLARIM 5): şehirde kullanılan bütün (v, tip)'lerin modeli yoksa v2 bayrağı kapalı kalır ve eksik
## liste "EV29 model_iste" satırlarıyla basılır. EVMODEL=0 kapatır, EVMODEL=1 eksik varken de açar (yalnız test/kıyas).
## GMODEL=0 hepsini kapatır (eski prosedürel kit bozulmadan).

const KATEGORI := "ev3"
## Ayarlar (başarım ölçümü için ortamdan değiştirilebilir: G29EV_M, G29EV_HUCRE, G29EV_GOLGE, G29EV_HAT, G29EV_YAKIN)
static var MODEL_M := float(OS.get_environment("G29EV_M")) if OS.get_environment("G29EV_M") != "" else 200.0       # model en çok bu uzaklıkta (KARARLARIM 3)
static var HUCRE := float(OS.get_environment("G29EV_HUCRE")) if OS.get_environment("G29EV_HUCRE") != "" else 64.0  # model MultiMesh hücresi
static var GOLGE := OS.get_environment("G29EV_GOLGE") != "0"
static var HAT := OS.get_environment("G29EV_HAT") != "0"
static var YAKIN := float(OS.get_environment("G29EV_YAKIN")) if OS.get_environment("G29EV_YAKIN") != "" else 70.0      # gölge + dış hat bandı (IstSehir.NEAR)
## 200 m ötesi prosedürel katman: 2 = tek yüzeyli düz renk (uzak katmanın ağı; görünen renk orta katmanla aynı kural,
## hücre başına 1 çizim). 1 = dokulu orta ağ (64 m hücrede malzeme başına yüzey: ölçümde +250 çizimi aştı; docs/_kanit_ev29/basarim)
static var AYNA_KAPALI := OS.get_environment("G29EV_AYNA") == "0"
static var ORTA_LOD := 1 if OS.get_environment("G29EV_ORTA_LOD") == "1" else 2
## G29b Faz C: yakın plan ayrıntı katmanı (GorselDil "ev3"); G29B_AYRINTI=0 yalnız önce/sonra karesi için
static var AYRINTI := OS.get_environment("G29B_AYRINTI") != "0"
const TON := 0.05               # örnek başına ton farkı (palet içinde ±%5)
const TON_KADEME := 3           # 2–3 kademeli ton (DÜZELTME 4)
const SAPMA := 0.08             # en yakın sınıf: eksen başına ±%8

static var _kat_ok := false
static var _uye := {}           # "v|tip" → [ad]
static var _sinif_ad := {}      # sınıf anahtarı → [ad]
static var _cozum := {}         # "v|tip" → [ad] ([]: prosedürel)
static var _bilgi := {}         # ad → {ab, pts}
static var etkin := false       # bu kuruluşta v2 model evleri açık mı (hazirla)
static var eksik := {}          # "v|tip" → örnek sayısı (model iste)
static var say := {}            # sayaçlar (rapor)
static var _bayrak := ""
## YALNIZ TEST (Faz A boru hattı sınaması, ev3 yokken): G29EV_VEKIL=1 her (v, tip)'ye adına göre bir ev2 modeli
## verir ve onu prosedürel evin AABB'sine eksen başına gerer. Görsel sonuç DEĞİL (ev2 oranları tutmuyor; cephe yönü
## bilinmiyor); yalnız MultiMesh/görünürlük/ışık/başarım ölçümü için. Varsayılan kapalı.
static var vekil := OS.get_environment("G29EV_VEKIL") == "1"
## Hedef 2: sondadan (tests/_ev29/sonda.tscn → SONDA_TABLO) geçmeyen ya da sınanmamış (model, v, tip) eşlenmez
## (o örnek prosedürel kalır). Sonda aracı kendisi kapatır; EVMODEL=1 de süzer (yalnız eksik varken açar).
static var sonda_suz := true
const SONDA_TABLO := "res://scripts/world/ist/ev29_sonda.json"
static var _sonda := {}
static var _sonda_ok := false


## EVMODEL ortam/komut bayrağı: "0" kapalı, "1" zorla açık (eksik sınıf varken de), "" kural (tam kapsama)
static func bayrak() -> String:
	if _bayrak == "":
		_bayrak = "kural"
		var e := OS.get_environment("EVMODEL")
		if e == "0" or e == "1":
			_bayrak = e
		for a: String in OS.get_cmdline_user_args():
			if a == "--evmodel=0":
				_bayrak = "0"
			elif a == "--evmodel=1":
				_bayrak = "1"
	return _bayrak


## Sınıf anahtarı: (cephe L, saçak H, derinlik D, taban tip, over, cati, merdiven); çarpışma bu alanlardan
static func sinif(v: int, tip: String) -> String:
	var d := IstEvler.dims(v)
	var p := IstEvler.plan(d.x, d.z, d.y, IstEvler._tohum(v, tip), tip)
	return "%.1f|%.1f|%.1f|%s|%.1f|%s|%s" % [d.x, d.y, d.z, String(p["tip"]), float(p["over"]), String(p["cati"]), "m" if bool(p["merdiven"]) else "-"]


## ev3 katalog satırları: `uyeler` ([[v, tip], …]) ve kaynak örneğin sınıfı
static func _katalog() -> void:
	if _kat_ok:
		return
	_kat_ok = true
	var kat := GModel.katalog()
	for ad: String in kat:
		var k: Dictionary = kat[ad]
		if String(k.get("kategori", "")) != KATEGORI or not GModel.var_mi(ad):
			continue
		var uy = k.get("uyeler", [])
		if uy is Array:
			for u in uy:
				if u is Array and (u as Array).size() >= 2:
					var key := "%d|%s" % [int(u[0]), String(u[1])]
					if not _uye.has(key):
						_uye[key] = []
					(_uye[key] as Array).append(ad)
		if k.has("kaynak_v") and k.has("kaynak_tip"):
			var s := sinif(int(k["kaynak_v"]), String(k["kaynak_tip"]))
			if not _sinif_ad.has(s):
				_sinif_ad[s] = []
			(_sinif_ad[s] as Array).append(ad)
	for key in _uye:
		(_uye[key] as Array).sort()
	for s in _sinif_ad:
		(_sinif_ad[s] as Array).sort()


static func model_sayisi() -> int:
	_katalog()
	var hepsi := {}
	for key in _uye:
		for ad in _uye[key]:
			hepsi[ad] = true
	for s in _sinif_ad:
		for ad in _sinif_ad[s]:
			hepsi[ad] = true
	return hepsi.size()


## (v, tip) → aday modeller (Hedef 1): uyeler → aynı sınıf → en yakın sınıf (over/cati/merdiven/tip aynı, eksen ±%8)
static func adaylar(v: int, tip: String) -> Array:
	var key := "%d|%s" % [v, tip]
	if _cozum.has(key):
		return _cozum[key]
	_katalog()
	var out: Array = []
	if vekil:
		out = _vekil_aday(v, tip)
	elif IstEvEgme.aday_var():
		# G29b (DÜZELTME 6): eğme tablosunun adayları ("ad!sınıf"; aynı sınıf ya da eğme sınırı içinde en yakın sınıf)
		out = IstEvEgme.aday(v, tip)
	elif _uye.has(key):
		out = _uye[key]
	else:
		var s := sinif(v, tip)
		if _sinif_ad.has(s):
			out = _sinif_ad[s]
		else:
			var a := s.split("|")
			var en := INF
			for s2: String in _sinif_ad:
				var b := s2.split("|")
				if a[3] != b[3] or a[4] != b[4] or a[5] != b[5] or a[6] != b[6]:
					continue
				var fark := 0.0
				var tut := true
				for i in 3:
					var f := absf(float(b[i]) / maxf(float(a[i]), 0.01) - 1.0)
					fark = maxf(fark, f)
					tut = tut and f <= SAPMA
				if tut and fark < en:
					en = fark
					out = _sinif_ad[s2]
	if sonda_suz and not vekil:
		var gecen: Array = []
		for ad: String in out:
			if sonda_gecti(ad, v, tip):
				gecen.append(ad)
		out = gecen
	_cozum[key] = out
	return out


static func sonda_gecti(ad: String, v: int, tip: String) -> bool:
	if not _sonda_ok:
		_sonda_ok = true
		var f := FileAccess.open(SONDA_TABLO, FileAccess.READ)
		if f != null:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary and (d as Dictionary).get("sonuc") is Dictionary:
				_sonda = d["sonuc"]
	return bool(_sonda.get("%s|%d|%s" % [ad, v, tip], false))


## Kendi prosedürel evleri aynı karede kalan bağlama bölgeleri (IstBaglama.aktif_bolge → kurucu)
const PROSEDUREL_BOLGE := {"byz_walls": "ByzCity._house", "fallen31o": "fallen_city._house"}

const DOKU_EVLERI := ["7.0|3.4|6.0|teras", "7.0|3.4|6.0|kulube", "4.0|2.2|4.0|kulube"]

## Ölçüsü (sınıf anahtarının ilk dört alanı) tutan ev3 modeli var mı
static func _olcu_var(olcu: String) -> bool:
	_katalog()
	for s2: String in _sinif_ad:
		if s2.begins_with(olcu + "|"):
			return true
	return false


## Bir anahtar ("ev|v|tip") bu kuruluşta modelle mi çiziliyor
static func model_mi(key: String) -> bool:
	if not etkin or not key.begins_with("ev|"):
		return false
	var p := key.split("|")
	if p.size() < 3 or p[2].begins_with("c_"):
		return false            # çatı rotası parçaları kapsam dışı (DÜZELTME 8): prosedürel kalır
	return not adaylar(int(p[1]), p[2]).is_empty()


## Kuruluş başında (sehir.gd _layers2): kullanılan bütün (v, tip)'lerin modeli var mı; yoksa kapalı + eksik listesi
## G29b (DÜZELTME 11): IstSehir._houses evleri (_layers) — hazirla'dan önce kurulursa bekler, anahtarları kurala girer,
## katmanları _layers2'nin katmanlar'ından sonra kurulur; hazirla'dan sonra kurulursa hemen (anahtarı modelsizse o ev
## prosedürel kalır: _cell_up model_mi'ye bakar — görünmez ev olmaz).
static var _bekleyen: Array = []        # [weakref(host), g1, mid]
static var _hazir_id := 0

static func katmanlar_houses(host: Node3D, g1: Dictionary, mid: float) -> void:
	# _layers'ın orta MultiMesh'leri (NEAR–MID, lod 1): model evlerinkiler MODEL_M'den başlar (0–MODEL_M modelin)
	var ag_key := {}
	for ck in g1:
		for key: String in g1[ck]:
			if key.begins_with("ev|"):
				var p := key.split("|")
				var m := IstEvler.mesh(int(p[1]), p[2], 1)
				if m != null:
					ag_key[m] = key
	var orta: Array = []
	for c in host.get_children():
		if c is MultiMeshInstance3D and (c as MultiMeshInstance3D).multimesh != null and ag_key.has((c as MultiMeshInstance3D).multimesh.mesh):
			orta.append([weakref(c), ag_key[(c as MultiMeshInstance3D).multimesh.mesh]])
	g1 = g1.duplicate()
	g1["_orta"] = orta
	if IstSehir.active != null and IstSehir.active.get_instance_id() == _hazir_id:
		var n := 0
		for ck in g1:
			if not (g1[ck] is Dictionary):
				continue
			for key: String in g1[ck]:
				if key.begins_with("ev|") and not model_mi(key) and etkin:
					n += 1
		if n > 0:
			print("EV29B houses_sonra modelsiz_anahtar=%d (prosedurel kalir)" % n)
		katmanlar(host, g1, mid)
		return
	_bekleyen.append([weakref(host), g1, mid])


static func hazirla(g1: Dictionary, isik := {}) -> void:
	etkin = false
	eksik.clear()
	say.clear()
	_hazir_id = IstSehir.active.get_instance_id() if IstSehir.active != null else 0
	var bek: Array = []
	for b: Array in _bekleyen:
		if (b[0] as WeakRef).get_ref() != null:
			bek.append(b)
	_bekleyen.clear()
	if not IstSehir.v2 or not GModel.acik() or bayrak() == "0":
		print("EV29 v2 kapali (bayrak=%s gmodel=%s)" % [bayrak(), GModel.acik()])
		_isik_kayit.clear()
		return
	var sayi := {}
	for gg: Dictionary in [g1] + bek.map(func(b: Array) -> Dictionary: return b[1]):
		for ck in gg:
			if not (gg[ck] is Dictionary):
				continue
			for key: String in gg[ck]:
				if key.begins_with("ev|") and not key.split("|")[2].begins_with("c_"):
					sayi[key] = int(sayi.get(key, 0)) + (gg[ck][key] as Array).size()
	say["houses_bekleyen"] = bek.size()
	if OS.get_environment("G29B_LISTE") == "1":
		# araç: kurulan bütün (v, tip)'ler ve sayıları (tests/_ev29b/vtip.json'u tamamlamak için)
		for key: String in sayi:
			print("EV29B anahtar %s %d" % [key, int(sayi[key])])
	_bekleyen = bek
	var var_n := 0
	var ev_n := 0
	for key: String in sayi:
		var p := key.split("|")
		ev_n += int(sayi[key])
		if adaylar(int(p[1]), p[2]).is_empty():
			eksik[key] = sayi[key]
		else:
			var_n += int(sayi[key])
	# mahalle dokusunun YENI dışı evleri (mahalle_doku.gd _oge_kur: çiftlik 7×6×3,4 teras/kulübe, bağ kulübesi
	# 4×4×2,2): aynı karede iki üslup olmasın diye onların da ölçüsünde (cephe|saçak|derin|tip) model gerekir
	for dk: String in DOKU_EVLERI:
		if vekil:
			continue
		if IstEvEgme.aday_var():
			# G29b: doku evinin eğilmiş modeli tabloda var mı (çatı tohuma bağlı: kulübede düz ve kiremit ikisi de)
			var q := dk.split("|")
			var catilar := ["teras"] if q[3] == "teras" else ["duz", "kiremit"]
			for c: String in catilar:
				var k := doku_anahtar(float(q[0]), float(q[2]), float(q[1]), q[3], c)
				if IstEvEgme.aday_k(k).is_empty():
					eksik["doku|" + k.substr(5)] = 0
		elif not _olcu_var(dk):
			eksik["doku|" + dk] = 0
	# Hedef 6 / DÜZELTME 11: bölümün kendi prosedürel evleri aynı karede kalan bölgelerde (hub meydanı, 31o sokağı)
	# v2 evleri de modelsiz (ya hep ya hiç); eski dünya kurucuları için ev2 ±%12 tutmadı (docs/_kanit_ev29/olcum.md)
	var bolge := IstBaglama.aktif_bolge
	if PROSEDUREL_BOLGE.has(bolge) and bayrak() != "1":
		print("EV29 v2 bolge=%s prosedurel kalir (%s modelsiz; ya hep ya hic)" % [bolge, PROSEDUREL_BOLGE[bolge]])
		eksik["bolge|" + bolge] = 0
	etkin = eksik.is_empty() or bayrak() == "1"
	if model_sayisi() == 0 and not vekil:
		etkin = false
	if vekil:
		print("EV29 VEKIL kipi (yalniz test: ev2 modelleri prosedurel kutuya gerili; gorsel sonuc degil)")
	say["ev"] = ev_n
	say["modelli"] = var_n
	say["anahtar"] = sayi.size()
	say["eksik_anahtar"] = eksik.size()
	print("EV29 v2 etkin=%s bayrak=%s model=%d anahtar=%d eksik_anahtar=%d ev=%d modelli=%d" % [etkin, bayrak(), model_sayisi(), sayi.size(), eksik.size(), ev_n, var_n])
	var ks := eksik.keys()
	ks.sort()
	for key: String in ks:
		var p := key.split("|")
		if p[0] == "bolge":
			continue
		if p[0] == "doku":
			print("EV29 model_iste yer=mahalle_doku olcu=%s (cephe|saçak|derin|tip; YENI dışı)" % key.substr(5))
			continue
		print("EV29 model_iste v=%s tip=%s sinif=%s sayi=%d" % [p[1], p[2], sinif(int(p[1]), p[2]), int(eksik[key])])
	_secim.clear()
	if etkin:
		_sira_sec()
		var adlar := {}
		for key: String in sayi:
			var p := key.split("|")
			for ad: String in adaylar(int(p[1]), p[2]):
				adlar[taban(ad)] = true
		GModel.on_yukle(adlar.keys())
	isik_duzelt(isik)


## Örneğin modeli (anahtar: ad [+ "@temsilci" vekilde] [+ "#ayna"]): birden çok aday varsa konumdan tohumla (Hedef 1);
## sokak sırası seçimi (_sira_sec) ardışık iki evde aynı anahtarı önler (aday ya da ayna ile; EV29ARDISIK sayar).
static var _secim := {}         # Vector2i(konum × 2) → ad (sıra bilinçli seçim)

static func sec(v: int, tip: String, pos: Vector3) -> String:
	var a := adaylar(v, tip)
	if a.is_empty():
		return ""
	var pk := Vector2i(floori(pos.x * 2.0), floori(pos.z * 2.0))
	var sc: String = _secim.get(pk, "")
	var ad := sc.get_slice("#", 0)
	var ayna := sc.ends_with("#ayna")
	if ad == "" or not a.has(ad):
		ad = a[0] if a.size() == 1 else a[absi(hash(pk)) % a.size()]
		ayna = ayna_olur(v, tip) and (absi(hash(pk)) / 7) % 2 == 1
	return ad + ("@" + _temsilci(v, tip) if vekil else "") + ("#ayna" if ayna else "")


## Ayna (Hedef 4; DÜZELTME 4): yalnız çarpışması x'te simetrik sınıfta (dış merdiven, sundurma, tente/dükkân olanlarda
## YASAK). Gövde, çıkma ve dam/kiremit çarpışması x'te simetrik; ekler değil.
static func ayna_olur(v: int, tip: String) -> bool:
	if AYNA_KAPALI:
		return false
	var d := IstEvler.dims(v)
	var p := IstEvler.plan(d.x, d.z, d.y, IstEvler._tohum(v, tip), tip)
	return String(p["tip"]) in ["sira", "kulube", "latin", "harap", "ambar"] and not bool(p["sundurma"]) and not bool(p["merdiven"])


## Hedef 4: sokak sırası boyunca (sokak.houses, "sira") ardışık iki evde aynı model olmasın: adayı birden çoksa
## öncekiyle aynı çıkan bir sonrakine kaydırılır. Tek adaylı sınıfta önlenemez (rapor: EV29ARDISIK; ton farkı var).
static func _sira_sec() -> void:
	var s := IstSehir.active
	if s == null or s.sokak == null:
		return
	var onceki := {}
	for h: Dictionary in s.sokak.houses:
		var a := adaylar(int(h["v"]), String(h["tip"]))
		if a.is_empty():
			continue
		var c: Vector2 = h["c"]
		var pk := Vector2i(floori(c.x * 2.0), floori(c.y * 2.0))
		var i := absi(hash(pk))
		var k := str(h.get("sira", -1))
		var secenek: Array = []
		for x: String in a:
			secenek.append(x)
			if ayna_olur(int(h["v"]), String(h["tip"])):
				secenek.append(x + "#ayna")
		var ad: String = secenek[i % secenek.size()]
		if secenek.size() > 1 and String(onceki.get(k, "")) == ad:
			ad = secenek[(i + 1) % secenek.size()]
		_secim[pk] = ad
		onceki[k] = ad


## Vekil adaylar: ev2 adlarından tipe göre (yalnız test)
static func _vekil_aday(v: int, tip: String) -> Array:
	var t := IstEvler.taban_tip(tip)
	var kat := GModel.katalog()
	var hepsi: Array = []
	for ad: String in kat:
		if String((kat[ad] as Dictionary).get("kategori", "")) == "ev2" and GModel.var_mi(ad):
			hepsi.append(ad)
	hepsi.sort()
	var ara := {"dukkan": "dukkan", "kule": "kule", "kulube": "kulube", "konak": "konak", "han": "han", "firin": "firin",
		"demirci": "demirci", "ambar": "ambar", "latin": "latin", "harap": "harap", "teras": "teras"}
	var out: Array = []
	if ara.has(t):
		for ad: String in hepsi:
			if ad.contains(String(ara[t])):
				out.append(ad)
	if out.is_empty():
		var d := IstEvler.dims(v)
		var on := "ev1_" if d.y < 4.0 else "ev2_"
		for ad: String in hepsi:
			if ad.begins_with(on) and not ad.contains("teras") and (ad.contains("dam") == IstEvler.ek(tip).contains("dam")):
				out.append(ad)
	if out.is_empty():
		out = hepsi
	# ev3 gibi sınıf başına tek model (çizim sayısı ev3'le kıyaslanabilir olsun)
	return [out[absi(hash(sinif(v, tip))) % out.size()]]


## Anahtardan katalog adı ("ad!sınıf@temsilci#ayna" → "ad")
static func taban(anahtar: String) -> String:
	return anahtar.get_slice("#", 0).get_slice("@", 0).get_slice("!", 0)


static var _temsil := {}

## Vekil: sınıfın temsilci (v, tip)'si (aynı sınıf aynı gerili ağı paylaşır; ev3'te bir model = bir sınıf)
static func _temsilci(v: int, tip: String) -> String:
	var s := sinif(v, tip)
	if not _temsil.has(s):
		_temsil[s] = "%d|%s" % [v, tip]
	return _temsil[s]


static var _ag := {}

## Anahtarın (sec) pişmiş ağları ev yerelinde: oturtulmuş ev3 → GModel.pismis_ag (kimlik hedef); vekil → kutuya gerili
static func ags(anahtar: String, hat := HAT) -> Array:
	var ck := anahtar + ("|hat" if hat else "")
	if _ag.has(ck):
		return _ag[ck]
	if anahtar.ends_with("#ayna"):
		var kay := ags(anahtar.trim_suffix("#ayna"), hat)
		_ag[ck] = IstEvEgme.ob_ag(ck if anahtar.contains("!") else "", kay, func() -> Array: return _aynala(kay))
		return _ag[ck]
	var ad := taban(anahtar)
	var out: Array = []
	if not anahtar.contains("@"):
		var t0 := Time.get_ticks_usec()
		out = GModel.pismis_ag(ad, hedef(ad), hat)
		say["t_pismis_ms"] = float(say.get("t_pismis_ms", 0.0)) + (Time.get_ticks_usec() - t0) / 1000.0
		if anahtar.contains("!"):
			# G29b: model çarpışmaya eğilir (IstEvEgme; tablo tests/_ev29b/egme.tscn); eğilmiş + LOD'lu ağ diskte önbellekli
			t0 = Time.get_ticks_usec()
			out = IstEvEgme.aglar(out, IstEvEgme.kayit(anahtar.get_slice("@", 0)), ck)
			say["t_egme_ms"] = float(say.get("t_egme_ms", 0.0)) + (Time.get_ticks_usec() - t0) / 1000.0
	else:
		var vt := anahtar.get_slice("@", 1).split("|")
		var hm := IstEvler.mesh(int(vt[0]), vt[1], 1)
		var t := hm.get_aabb() if hm else AABB(Vector3(-3, 0, -4), Vector3(6, 6, 8))
		var taban := GModel.pismis_ag(ad, {"uyum": "olcek", "olcek": 1.0, "gomme": 0.0}, hat)
		var a := AABB()
		for i in taban.size():
			a = (taban[i] as Mesh).get_aabb() if i == 0 else a.merge((taban[i] as Mesh).get_aabb())
		var k := Vector3(t.size.x / maxf(a.size.x, 1e-3), t.size.y / maxf(a.size.y, 1e-3), t.size.z / maxf(a.size.z, 1e-3))
		for m: Mesh in taban:
			var im := ImporterMesh.new()
			for si in m.get_surface_count():
				var arr := m.surface_get_arrays(si)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				for i in vs.size():
					vs[i] = (vs[i] - a.position) * k + t.position
				arr[Mesh.ARRAY_VERTEX] = vs
				var ns = arr[Mesh.ARRAY_NORMAL]
				if ns is PackedVector3Array:
					var nn: PackedVector3Array = ns
					for i in nn.size():
						nn[i] = (nn[i] / k).normalized()
					arr[Mesh.ARRAY_NORMAL] = nn
				arr[Mesh.ARRAY_TANGENT] = null
				im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, m.surface_get_material(si))
			im.generate_lods(25.0, 60.0, [])
			out.append(im.get_mesh())
	# örnek tonu için malzemeler örnek rengini albedoya katar (vertex_color_use_as_albedo; DÜZELTME 4)
	var tonlu: Array = []
	for m: Mesh in out:
		var c := m.duplicate() as ArrayMesh
		if c == null:
			tonlu.append(m)
			continue
		for si in c.get_surface_count():
			c.surface_set_material(si, _ton_mat(c.surface_get_material(si)))
		tonlu.append(c)
	_ag[ck] = tonlu
	return tonlu


## Dış hatlı malzeme (GModel'in dış hatlı kipindeki malzemesi, örnek tonlu): tek yüzeyli ev3 ağının yakın bandı için
static var _hm := {}

static func _hat_mat(anahtar: String) -> Material:
	var ad := taban(anahtar)
	if _hm.has(ad):
		return _hm[ad]
	var mt: Material = null
	var sb := GModel._sablon_of(ad)
	if sb.size() == 1:
		var mats: Array = (sb[0] as Dictionary)["mats"]
		if mats.size() == 1 and mats[0] != null:
			var h := hedef(ad)
			var xf := GModel.donusum(ad, h)
			var sc := GModel.olcek_of(xf)
			mt = _ton_mat(GModel._mat_of(ad, mats[0], "%.3f" % sc, sc, 0, 0, h))
	_hm[ad] = mt
	return mt


## Model yerel kutusu ve noktaları (GModel şablonundan; ölçek 1, model ekseni = ev yereli)
static func bilgi(ad: String) -> Dictionary:
	if _bilgi.has(ad):
		return _bilgi[ad]
	var ab := GModel.kutu(ad)
	var pts: PackedVector3Array = (GModel._bilgi.get(ad, {}) as Dictionary).get("noktalar", PackedVector3Array())
	_bilgi[ad] = {"ab": ab, "pts": pts}
	return _bilgi[ad]


## Oturtulmuş modelin hedefi: GModel.donusum yatay ortalar ve tabanı −GOMME'ye indirir; ofs bunu geri alır (kimlik)
static func hedef(ad: String) -> Dictionary:
	var ab: AABB = bilgi(ad)["ab"]
	var c := ab.get_center()
	return {"uyum": "olcek", "olcek": 1.0, "gomme": 0.0, "ofs": Vector3(c.x, ab.position.y, c.z)}


## Modelin üçgenleri (ev yereli; ölçek 1): ışın sorguları için
static var _yuz := {}

static func _yuzler(ad: String) -> PackedVector3Array:
	if _yuz.has(ad):
		return _yuz[ad]
	var out := PackedVector3Array()
	for m: Mesh in ags(ad, false):
		out.append_array(m.get_faces())
	_yuz[ad] = out
	return out


## Işın ile üçgenler (Möller–Trumbore): en yakın t (yok: INF)
static func _isin(f: PackedVector3Array, o: Vector3, d: Vector3) -> float:
	var en := INF
	var i := 0
	while i + 2 < f.size():
		var a := f[i]
		var e1 := f[i + 1] - a
		var e2 := f[i + 2] - a
		i += 3
		var pv := d.cross(e2)
		var det := e1.dot(pv)
		if absf(det) < 1e-9:
			continue
		var inv := 1.0 / det
		var tv := o - a
		var u := tv.dot(pv) * inv
		if u < 0.0 or u > 1.0:
			continue
		var qv := tv.cross(e1)
		var w := d.dot(qv) * inv
		if w < 0.0 or u + w > 1.0:
			continue
		var t := e2.dot(qv) * inv
		if t > 0.0 and t < en:
			en = t
	return en


static var _cz := {}

## Cephe yüzünün z'si (ev yereli) (x, y)'de: önden (+z) geriye ışın. Gece pencere levhası ve kandil modele yaslanır.
## Ölçülemezse (ışın modele değmez) NAN.
static func cephe_z(ad: String, x: float, y: float) -> float:
	var key := "%s|%.1f|%.1f" % [ad, x, y]
	if _cz.has(key):
		return _cz[key]
	var t := _isin(_yuzler(ad), Vector3(x, y, 60.0), Vector3(0, 0, -1))
	var z := 60.0 - t if t < INF else NAN
	_cz[key] = z
	return z


## Modelin (x, z)'deki üst yüzeyi (ev yereli y; yukarıdan aşağı ışın). Yoksa NAN.
static func ust_y(ad: String, x: float, z: float) -> float:
	var key := "u%s|%.1f|%.1f" % [ad, x, z]
	if _cz.has(key):
		return _cz[key]
	var t := _isin(_yuzler(ad), Vector3(x, 80.0, z), Vector3(0, -1, 0))
	var y := 80.0 - t if t < INF else NAN
	_cz[key] = y
	return y


static func ust_y_v(ad: String, x: float, z: float, vars: float) -> float:
	var y := ust_y(ad, x, z)
	return vars if is_nan(y) else y


## hayat_veri ve öteki yerleştiriciler için: örneğin modeli (etkin değilse ya da modelsizse "")
static func ad_ev(v: int, tip: String, pos: Vector3) -> String:
	return sec(v, tip, pos) if etkin else ""


## Gece pencere levhasının z'si (sehir.gd _isik): model evde modelin cephe yüzü + 0,03; değilse prosedürel değer
static func pencere_z(v: int, tip: String, pos: Vector3, x: float, y: float, z_eski: float) -> float:
	if not etkin:
		return z_eski
	var ad := sec(v, tip, pos)
	if ad == "":
		return z_eski
	var z := cephe_z(ad, x, y)
	return z_eski if is_nan(z) else z + 0.03


## Gece pencere levhaları (sehir.gd _isik; KARARLARIM 4): kurulurken kaydedilir, hazirla'da model evlerinkinin z'si
## modelin cephe yüzüne çekilir (prosedürel formül çıkma olmayan evde de +OVER koyuyordu: levha havada)
static var _isik_kayit: Array = []

static func isik_kaydet(ck: Vector2i, i: int, v: int, tip: String, xf: Transform3D, wx: float, wy: float) -> void:
	_isik_kayit.append([ck, i, v, tip, xf, wx, wy])


static func isik_duzelt(isik: Dictionary) -> void:
	var n := 0
	if etkin:
		for r: Array in _isik_kayit:
			var ck: Vector2i = r[0]
			if not isik.has(ck) or int(r[1]) >= (isik[ck] as Array).size():
				continue
			var xf: Transform3D = r[4]
			var ad := sec(int(r[2]), String(r[3]), xf.origin)
			if ad == "":
				continue
			var z := cephe_z(ad, float(r[5]), float(r[6]))
			if is_nan(z):
				continue
			var t: Transform3D = isik[ck][int(r[1])]
			isik[ck][int(r[1])] = Transform3D(t.basis, xf * Vector3(float(r[5]), float(r[6]), z + 0.03))
			n += 1
	say["isik_model"] = n
	_isik_kayit.clear()


## Örnek tonu (2–3 kademe, palet içinde ±%5): MultiMesh örnek rengi (malzemede vertex_color_use_as_albedo)
static func ton(pos: Vector3) -> Color:
	var k := absi(hash(Vector2i(floori(pos.x), floori(pos.z)))) % TON_KADEME
	var f := 1.0 + TON * (float(k) / float(TON_KADEME - 1) * 2.0 - 1.0)
	return Color(f, f, f * (1.0 - 0.01 * float(k)), 1.0)


static var _mat_ton := {}

static func _ton_mat(m: Material) -> Material:
	if not (m is BaseMaterial3D):
		return m
	if _mat_ton.has(m):
		return _mat_ton[m]
	var d := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
	d.vertex_color_use_as_albedo = true
	_mat_ton[m] = d
	return d


## Model evlerin katmanları (sehir.gd _layers2'den tek satır): g1'deki (144 m) model örnekleri 64 m hücrelere yeniden
## bölünür; her hücrede model MultiMesh'leri (0–MODEL_M) ve aynı evlerin prosedürel orta katmanı (MODEL_M–mid).
static func katmanlar(host: Node3D, g1: Dictionary, mid: float) -> void:
	if not etkin:
		return
	var houses_orta: Array = g1.get("_orta", [])
	for o: Array in houses_orta:
		var mmi: GeometryInstance3D = (o[0] as WeakRef).get_ref()
		if mmi != null and model_mi(String(o[1])):
			mmi.visibility_range_begin = MODEL_M
	var t0 := Time.get_ticks_usec()
	var hucreler := {}          # Vector2i → {"ad": {ad: [xf]}, "ev": {key: [xf]}}
	for ck in g1:
		if not (g1[ck] is Dictionary):
			continue
		for key: String in g1[ck]:
			if not model_mi(key):
				continue
			var p := key.split("|")
			for xf: Transform3D in g1[ck][key]:
				var hk := Vector2i(floori(xf.origin.x / HUCRE), floori(xf.origin.z / HUCRE))
				if not hucreler.has(hk):
					hucreler[hk] = {"ad": {}, "ev": {}}
				var hc: Dictionary = hucreler[hk]
				var ad := sec(int(p[1]), p[2], xf.origin)
				if not hc["ad"].has(ad):
					hc["ad"][ad] = []
				(hc["ad"][ad] as Array).append(xf)
				if not hc["ev"].has(key):
					hc["ev"][key] = []
				(hc["ev"][key] as Array).append(xf)
	var mm_n := 0
	var ornek := 0
	for hk: Vector2i in hucreler:
		LoadingScreen.nabiz("ev29_hucre")
		var hc: Dictionary = hucreler[hk]
		var cen := Vector3((hk.x + 0.5) * HUCRE, 0.0, (hk.y + 0.5) * HUCRE)
		var yy := 0.0
		var nn := 0
		for ad: String in hc["ad"]:
			for xf: Transform3D in hc["ad"][ad]:
				yy += xf.origin.y
				nn += 1
		cen.y = yy / maxf(nn, 1)
		var kok := Node3D.new()
		kok.name = "EvModel_%d_%d" % [hk.x, hk.y]
		kok.position = cen
		host.add_child(kok)
		for ad: String in hc["ad"]:
			for bant: Array in _bantlar():
				var xs: Array = hc["ad"][ad]
				# G29b (DÜZELTME 7): geometri tek (dış hatsız ağ); dış hat yakın bantta material_override ile
				for mesh: Mesh in ags(ad, false):
					var mm := MultiMesh.new()
					mm.transform_format = MultiMesh.TRANSFORM_3D
					mm.use_colors = true
					mm.mesh = mesh
					mm.instance_count = xs.size()
					var local: Array = []
					for i in xs.size():
						var xf: Transform3D = xs[i]
						var lx := Transform3D(xf.basis, xf.origin - cen)
						local.append(lx)
						mm.set_instance_transform(i, lx)
						mm.set_instance_color(i, ton(xf.origin))
					var mi := MultiMeshInstance3D.new()
					mi.name = ("EvMM_" + ad).validate_node_name()
					mi.multimesh = mm
					if bool(bant[2]) and mesh.get_surface_count() == 1:
						var hm := _hat_mat(ad)
						if hm != null:
							mi.material_override = hm
					mi.set_meta("gmodel", taban(ad))
					if AYRINTI:
						mi.set_meta("gmodel_kat", KATEGORI)      # G29b Faz C: GorselDil KURAL "ev3" (yakın plan ayrıntısı)
					mi.set_meta("no_bake", true)
					mi.set_meta("no_walk", true)
					mi.set_meta("xforms", local)
					mi.visibility_range_begin = float(bant[0])
					mi.visibility_range_end = float(bant[1])
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(bant[3]) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					kok.add_child(mi)
					mm_n += 1
			ornek += (hc["ad"][ad] as Array).size()
		# G29b: model evlerin prosedürel ekleri (tente/tezgâh, sundurma, dış merdiven): hücre başına birleşik ağ
		var te := Time.get_ticks_usec()
		var ekm := _ek_birlesik(hc["ev"], cen)
		say["t_ek_ms"] = float(say.get("t_ek_ms", 0.0)) + (Time.get_ticks_usec() - te) / 1000.0
		if ekm:
			ekm.visibility_range_end = MODEL_M
			ekm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if GOLGE else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			kok.add_child(ekm)
			say["ek_hucre"] = int(say.get("ek_hucre", 0)) + 1
		# aynı evlerin prosedürel orta katmanı (MODEL_M–mid): birleşik tek ağ (malzeme başına yüzey)
		# (_houses evlerinde orta katman _layers'ın kendi MultiMesh'i: MODEL_M'den başlatıldı)
		var orta := _birlesik(hc["ev"], cen) if not g1.has("_orta") else null
		if orta:
			IstSehir._cizgisiz(orta)
			orta.visibility_range_begin = MODEL_M
			orta.visibility_range_end = mid
			orta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			kok.add_child(orta)
	say["hucre"] = hucreler.size()
	say["mm"] = mm_n
	say["ornek"] = ornek
	say["kur_ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	print("EV29 katman hucre=%d mm=%d ornek=%d kur_ms=%.1f renk_fark_max=%.3f (boyamadan önce, 0..1)" % [hucreler.size(), mm_n, ornek, say["kur_ms"], float(say.get("renk_fark_max", -1.0))])
	print("EV29B katman_sure pismis_ms=%.0f egme_ms=%.0f ek_ms=%.0f ob_oku=%d ob_yaz=%d ek_ornek=%d doku_model=%d" % [float(say.get("t_pismis_ms", 0.0)), float(say.get("t_egme_ms", 0.0)), float(say.get("t_ek_ms", 0.0)), IstEvEgme.ob_say.get("oku", 0), IstEvEgme.ob_say.get("yaz", 0), int(say.get("ek_ornek", 0)), int(say.get("doku_model", 0))])
	# G29b: bekleyen _houses katmanları (hazirla'da sayıldı)
	var bek := _bekleyen
	_bekleyen = []
	for b: Array in bek:
		var h: Node3D = (b[0] as WeakRef).get_ref()
		if h != null and h.is_inside_tree():
			katmanlar(h, b[1], float(b[2]))


## G29b Hedef 2 (DÜZELTME 8–9): evin prosedürel ekleri (dükkân ağzı koyu levhası, tente, tezgâh ve malı; sundurma ve
## yanındaki 1,0 m sıra; dış taş merdiven ve korkuluğu) ayrı ağ: IstEvler.ev() lod 0'ının, gövde dışında duran ve
## ek çarpışma kutularına (IstEvler.shapes) değen düğümleri, ev yereli. Modelin kendi eki eğmede ezilir
## (IstEvEgme.ez); bunlar onun yerine, çarpışmanın tam üstünde. Dış merdiven taşı modelin duvar rengine boyanır
## (ΔRGB; aynı desen dili: IstEvler "ashlar"). Ek yoksa null.
static var _ek := {}
static var ek_bilgi := {}       # "v|tip|ad" → {"merdiven_renk": [önce, sonra, model]}

static func ek_ag(v: int, tip: String, anahtar := "") -> Mesh:
	var ad := taban(anahtar) if anahtar != "" else ""
	var key := "%d|%s|%s" % [v, tip, ad]
	if _ek.has(key):
		return _ek[key]
	var d := IstEvler.dims(v)
	var shp := IstEvler.shapes(v, tip)
	if _ek_kutular(d, shp).is_empty() and IstEvler.taban_tip(tip) != "demirci":
		_ek[key] = null
		return null
	var tmp := Node3D.new()
	ek_kur(tmp, d, IstEvler._tohum(v, tip), tip, IstEvler._sundurma_x(v, tip))
	var list: Array = tmp.find_children("*", "MeshInstance3D", true, false)
	var m: Mesh = null
	if not list.is_empty():
		var holder := Node3D.new()
		var mi := World1453.bake(list, tmp, Transform3D.IDENTITY, holder, "Ek", 0.03, 0, false)
		m = mi.mesh if mi else null
		holder.free()
	tmp.free()
	if m != null and ad != "" and bool(IstEvler.plan(d.x, d.z, d.y, IstEvler._tohum(v, tip), tip)["merdiven"]):
		m = _ek_boya(m, anahtar, key)
	_ek[key] = m
	return m


## Ekleri çarpışmalarının tam yerinde kurar (IstEvler'in kendi ek kurucuları, lod 0). Sundurma x'i çarpışmanınki
## (IstEvler._sundurma_x): prosedürel ev() pencere rng'si yüzünden görüntüyü başka x'e koyabiliyor (G29b bulgusu).
static func ek_kur(host: Node3D, d: Vector3, tohum: int, tip: String, sx: float) -> void:
	var p := IstEvler.plan(d.x, d.z, d.y, tohum, tip)
	var fz := d.z * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum * 97 + 13
	if String(p["tip"]) == "dukkan":
		IstEvler._shop(host, d.x, fz, rng, 0)
	elif String(p["tip"]) == "demirci":
		# açık atölye ağzının koyu levhası ve ocak (çarpışma cephesi tam: model girintisi levhanın arkasında kalır)
		IstEvler._demirci(host, p, 0)
	if bool(p["sundurma"]):
		IstEvler._sundurma(host, sx, 2.6, 1.3, fz, 0)
	if bool(p["merdiven"]):
		IstEvler._dis_merdiven(host, p, 0)


## Ek çarpışma kutuları (gövde dışında): [AABB (0,12 büyütülmüş), yer kutusu mu (tezgâh/sıra)]
static func _ek_kutular(d: Vector3, shp: Array) -> Array:
	var kutular: Array = []
	for sh: Array in shp:
		if not (sh[0] is BoxShape3D):
			continue
		var o: Vector3 = (sh[1] as Transform3D).origin
		if o.z <= d.z * 0.5 + 0.05 and absf(o.x) <= d.x * 0.5 + 0.05:
			continue
		var sz := (sh[0] as BoxShape3D).size
		kutular.append([AABB(o - sz * 0.5, sz).grow(0.12), o.y + sz.y * 0.5 <= IstEvler.CRATE + 0.05])
	return kutular


## IstEvler.ev() ile kurulmuş evin (tmp kökü, ev yereli) ek düğümleri
static func ek_dugumleri(tmp: Node3D, d: Vector3, shp: Array) -> Array:
	var kutular := _ek_kutular(d, shp)
	var list: Array = []
	if kutular.is_empty():
		return list
	for n: MeshInstance3D in tmp.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null:
			continue
		var rel := Transform3D.IDENTITY
		var cur: Node = n
		while cur != null and cur != tmp:
			if cur is Node3D:
				rel = (cur as Node3D).transform * rel
			cur = cur.get_parent()
		var ab := rel * n.mesh.get_aabb()
		var c := ab.get_center()
		if c.z <= d.z * 0.5 + 0.01 and absf(c.x) <= d.x * 0.5 + 0.01:
			continue
		var deg := false
		var alt := false
		for k: Array in kutular:
			if (k[0] as AABB).intersects(ab):
				deg = true
				alt = alt or bool(k[1])
		# cephe üstündeki ince levhalar (pencere, kapı) yalnız tezgâh/sıra kutusuna değiyorsa (dükkân ağzı) alınır
		if deg and ab.size.z < 0.1 and c.z < d.z * 0.5 + 0.1 and not alt:
			deg = false
		if deg:
			list.append(n)
	return list


## Ölçüden çarpışma (mahalle dokusu evleri; IstEvler.shapes ile aynı kurallar: gövde, çıkma, çatı, dış merdiven —
## doku tipleri teras/kulübe: dükkân ve sundurma yok)
static func shapes_olcu(d: Vector3, tohum: int, tip: String) -> Array:
	var p := IstEvler.plan(d.x, d.z, d.y, tohum, tip)
	var L := d.x
	var D := d.z
	var H := d.y
	var over: float = p["over"]
	var gf: float = p["gf"]
	var out: Array = []
	out.append([IstEvler._bs(Vector3(L, gf, D)), Transform3D(Basis.IDENTITY, Vector3(0, gf * 0.5, 0))])
	if H > gf + 0.1:
		out.append([IstEvler._bs(Vector3(L, H - gf, D + over)), Transform3D(Basis.IDENTITY, Vector3(0, gf + (H - gf) * 0.5, over * 0.5))])
	match String(p["cati"]):
		"duz", "teras":
			var mr := bool(p["merdiven"])
			out.append([IstEvler._bs(Vector3(L + (0.1 if mr else 0.2), 0.18, D + over + 0.2)), Transform3D(Basis.IDENTITY, Vector3(-0.05 if mr else 0.0, H + 0.09, over * 0.5))])
			if String(p["cati"]) == "teras":
				out.append([IstEvler._bs(Vector3(L - 0.4, 1.0, 0.3)), Transform3D(Basis.IDENTITY, Vector3(-0.2, H + 0.68, D * 0.5 + over - 0.15))])
				for sd in [-1, 1]:
					out.append([IstEvler._bs(Vector3(0.3, 1.0, D * 0.6)), Transform3D(Basis.IDENTITY, Vector3(sd * (L * 0.5 - 0.25), H + 0.68, D * 0.2 + over * 0.5))])
		"kiremit", "harap":
			var conv := ConvexPolygonShape3D.new()
			var z0 := -D * 0.5
			var z1 := D * 0.5 + over
			var zm := (z0 + z1) * 0.5
			conv.points = PackedVector3Array([Vector3(-L * 0.5, H, z0), Vector3(-L * 0.5, H, z1), Vector3(-L * 0.5, H + IstEvler.RISE - 0.1, zm),
				Vector3(L * 0.5, H, z0), Vector3(L * 0.5, H, z1), Vector3(L * 0.5, H + IstEvler.RISE - 0.1, zm)])
			out.append([conv, Transform3D.IDENTITY])
	if bool(p["merdiven"]):
		var top: float = H + (0.18 if String(p["cati"]) == "teras" else 0.2)
		var n := int(ceil(top / 0.30))
		var rise := top / n
		var run := D - 0.6
		var stepd := run / n
		for k in 2:
			var ust := -0.02 - k * 0.3
			out.append([IstEvler._bs(Vector3(1.0, ust + 1.6, 0.3)), Transform3D(Basis.IDENTITY, Vector3(L * 0.5 + 0.5, (ust - 1.6) * 0.5, D * 0.5 + 0.15 + k * 0.3))])
		for i in n:
			var hh := (i + 1) * rise
			out.append([IstEvler._bs(Vector3(1.0, hh, stepd + 0.02)), Transform3D(Basis.IDENTITY, Vector3(L * 0.5 + 0.5, hh * 0.5, D * 0.5 - 0.2 - (i + 0.5) * stepd))])
			out.append([IstEvler._bs(Vector3(0.16, hh + 1.0, stepd + 0.02)), Transform3D(Basis.IDENTITY, Vector3(L * 0.5 + 0.92, (hh + 1.0) * 0.5, D * 0.5 - 0.2 - (i + 0.5) * stepd))])
	return out


## Mahalle dokusu evinin tablo anahtarı ("doku|L|D|H|tip|çatı")
static func doku_anahtar(L: float, D: float, H: float, tip: String, cati: String) -> String:
	return "doku|%.1f|%.1f|%.1f|%s|%s" % [L, D, H, tip, cati]


## G29b (DÜZELTME 10): mahalle dokusunun YENI dışı evleri (mahalle_doku.gd _oge_kur: çiftlik 7×6×3,4 teras/kulübe, bağ
## kulübesi 4×4×2,2). v2 model katmanı açıksa ve bu ölçüye eğilmiş model varsa: prosedürel ev kurulur (çarpışma aynı),
## gövde görüntüsü gizlenir (ek düğümleri kalır: dış merdiven), yerine eğilmiş model (tek örnekli MultiMesh; mahalle
## dokusu MultiMesh'leri olduğu gibi taşır). Döner: model kondu mu (değilse çağıran prosedürel kurar).
static func doku_ev(host: Node3D, L: float, D: float, H: float, tohum: int, lod: int, tip: String) -> bool:
	if not etkin:
		return false
	var p := IstEvler.plan(L, D, H, tohum, tip)
	var a := IstEvEgme.aday_k(doku_anahtar(L, D, H, String(p["tip"]), String(p["cati"])))
	if a.is_empty():
		return false
	var an: String = a[absi(tohum * 7 + 3) % a.size()]
	var ev := Node3D.new()
	host.add_child(ev)
	IstEvler.ev(ev, L, D, H, tohum, lod, tip)
	var d := Vector3(L, H, D)
	var kalir := {}
	for n in ek_dugumleri(ev, d, shapes_olcu(d, tohum, tip)):
		kalir[n] = true
	for n: MeshInstance3D in ev.find_children("*", "MeshInstance3D", true, false):
		if not kalir.has(n):
			n.visible = false
	for mesh: Mesh in ags(an, false):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D.IDENTITY)
		mm.set_instance_color(0, ton(host.position))
		var mi := MultiMeshInstance3D.new()
		mi.name = ("EvDoku_" + taban(an)).validate_node_name()
		mi.multimesh = mm
		if HAT and lod == 0 and mesh.get_surface_count() == 1 and _hat_mat(an) != null:
			mi.material_override = _hat_mat(an)
		mi.set_meta("gmodel", taban(an))
		if AYRINTI:
			mi.set_meta("gmodel_kat", KATEGORI)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(mi)
	say["doku_model"] = int(say.get("doku_model", 0)) + 1
	return true


## Dış merdiven taşı: köşe renkleri modelin ortalama duvar rengine oranlanır (desen içi tonlar korunur)
static func _ek_boya(m: Mesh, anahtar: String, key: String) -> Mesh:
	var mr := model_renk(anahtar)
	if mr.is_empty() or not (m is ArrayMesh):
		return m
	var top := Vector4.ZERO
	var surf: Array = []
	for si in m.get_surface_count():
		var arr := m.surface_get_arrays(si)
		surf.append(arr)
		var cs = arr[Mesh.ARRAY_COLOR]
		if cs is PackedColorArray:
			for c: Color in cs:
				top += Vector4(c.r, c.g, c.b, 1.0)
	if top.w <= 0.0:
		return m
	var once := Color(top.x / top.w, top.y / top.w, top.z / top.w)
	var hc: Color = mr[1]
	var o := Vector3(hc.r / maxf(once.r, 0.02), hc.g / maxf(once.g, 0.02), hc.b / maxf(once.b, 0.02))
	var am := ArrayMesh.new()
	var sonra := Vector4.ZERO
	for si in surf.size():
		var arr: Array = surf[si]
		var cs = arr[Mesh.ARRAY_COLOR]
		if cs is PackedColorArray:
			var yeni := PackedColorArray(cs)
			for i in yeni.size():
				var c: Color = yeni[i]
				yeni[i] = Color(clampf(c.r * o.x, 0.0, 1.0), clampf(c.g * o.y, 0.0, 1.0), clampf(c.b * o.z, 0.0, 1.0), c.a)
				sonra += Vector4(yeni[i].r, yeni[i].g, yeni[i].b, 1.0)
			arr[Mesh.ARRAY_COLOR] = yeni
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(si, m.surface_get_material(si))
	if sonra.w > 0.0:
		ek_bilgi[key] = {"merdiven_renk": [once, Color(sonra.x / sonra.w, sonra.y / sonra.w, sonra.z / sonra.w), hc]}
	return am


## Model bantları: [başla, bit, dış hat, gölge]. Yakın bant (0–YAKIN) prosedürel yakın katman gibi gölgeli ve dış hatlı,
## orta bant (YAKIN–MODEL_M) prosedürel orta katman gibi gölgesiz ve dış hatsız (aynı düğüm: geçişte delik yok)
static func _bantlar() -> Array:
	if YAKIN <= 0.0:
		return [[0.0, MODEL_M, HAT, GOLGE]]
	return [[0.0, YAKIN, HAT, GOLGE], [YAKIN, MODEL_M, false, false]]


## Aynalanmış ağ (yerel x → −x): köşeler ve normaller aynalanır, üçgen sargısı çevrilir (negatif ölçekli MultiMesh
## yerine ayrı pişmiş ağ; DÜZELTME 4). LOD'lar yeniden üretilir.
static func _aynala(kaynak: Array) -> Array:
	var out: Array = []
	for m: Mesh in kaynak:
		var im := ImporterMesh.new()
		for si in m.get_surface_count():
			var arr := m.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in vs.size():
				vs[i] = Vector3(-vs[i].x, vs[i].y, vs[i].z)
			arr[Mesh.ARRAY_VERTEX] = vs
			if arr[Mesh.ARRAY_NORMAL] is PackedVector3Array:
				var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				for i in ns.size():
					ns[i] = Vector3(-ns[i].x, ns[i].y, ns[i].z)
				arr[Mesh.ARRAY_NORMAL] = ns
			arr[Mesh.ARRAY_TANGENT] = null
			if arr[Mesh.ARRAY_INDEX] is PackedInt32Array:
				var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				var t := 0
				while t + 2 < ix.size():
					var tmp := ix[t + 1]
					ix[t + 1] = ix[t + 2]
					ix[t + 2] = tmp
					t += 3
				arr[Mesh.ARRAY_INDEX] = ix
			else:
				# indekssiz: üçgen başına köşe sırası çevrilir (2. ve 3. köşe)
				var n := vs.size()
				for key in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
					var dz = arr[key]
					if dz == null or dz.size() != n:
						continue
					var t2 := 0
					while t2 + 2 < n:
						var tmp2 = dz[t2 + 1]
						dz[t2 + 1] = dz[t2 + 2]
						dz[t2 + 2] = tmp2
						t2 += 3
					arr[key] = dz
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, m.surface_get_material(si))
		im.generate_lods(25.0, 60.0, [])
		out.append(im.get_mesh())
	return out


## Hücrenin model evlerinin ek ağları tek ağa (malzeme başına yüzey)
static func _ek_birlesik(gruplar: Dictionary, cen: Vector3) -> MeshInstance3D:
	var by_mat := {}
	var n := 0
	for key: String in gruplar:
		var p := key.split("|")
		for xf: Transform3D in gruplar[key]:
			var m := ek_ag(int(p[1]), p[2], sec(int(p[1]), p[2], xf.origin))
			if m == null:
				continue
			for si in m.get_surface_count():
				var sm: Material = m.surface_get_material(si)
				var mk := IstSehir._mat_key(sm)
				if not by_mat.has(mk):
					var nst := SurfaceTool.new()
					nst.begin(Mesh.PRIMITIVE_TRIANGLES)
					by_mat[mk] = [nst, sm]
				(by_mat[mk][0] as SurfaceTool).append_from(m, si, Transform3D(xf.basis, xf.origin - cen))
			n += 1
	if by_mat.is_empty():
		return null
	var am := ArrayMesh.new()
	for mk in by_mat:
		(by_mat[mk][0] as SurfaceTool).commit(am)
		am.surface_set_material(am.get_surface_count() - 1, by_mat[mk][1])
	var mi := MeshInstance3D.new()
	mi.name = "EvEk"
	mi.mesh = am
	mi.set_meta("no_walk", true)
	mi.set_meta("no_bake", true)
	say["ek_ornek"] = int(say.get("ek_ornek", 0)) + n
	return mi


## Prosedürel orta ağların (IstEvler.mesh lod 1) tek ağa toplanışı; konum düğüm yereli (kok konumu cen)
static func _birlesik(gruplar: Dictionary, cen: Vector3) -> MeshInstance3D:
	var by_mat := {}
	for key: String in gruplar:
		var p := key.split("|")
		var m := uzak_ag(int(p[1]), p[2], ORTA_LOD)
		if m == null:
			continue
		for si in m.get_surface_count():
			var sm: Material = m.surface_get_material(si)
			var mk := IstSehir._mat_key(sm)
			if not by_mat.has(mk):
				var nst := SurfaceTool.new()
				nst.begin(Mesh.PRIMITIVE_TRIANGLES)
				by_mat[mk] = [nst, sm]
			for xf: Transform3D in gruplar[key]:
				(by_mat[mk][0] as SurfaceTool).append_from(m, si, Transform3D(xf.basis, xf.origin - cen))
	if by_mat.is_empty():
		return null
	var am := ArrayMesh.new()
	for mk in by_mat:
		(by_mat[mk][0] as SurfaceTool).commit(am)
		am.surface_set_material(am.get_surface_count() - 1, by_mat[mk][1])
	var mi := MeshInstance3D.new()
	mi.name = "EvOrta"
	mi.mesh = am
	mi.set_meta("no_walk", true)
	return mi


# ---------------------------------------------------------------- renk kuralı (Hedef 5: uzak katmanın GÖRÜNEN rengi = modelin)

static var _renk := {}
static var _uzak := {}

## Modelin ortalama albedo rengi: [çatı, duvar] (üçgen ortasındaki doku örneği × albedo, alan ağırlıklı; çatı: normal.y > 0,35).
## Doku okunamazsa (başsız sürücü) [].
static func model_renk(anahtar: String) -> Array:
	if _renk.has(anahtar):
		return _renk[anahtar]
	var top := [Vector4.ZERO, Vector4.ZERO]
	var imgs := {}
	for m: Mesh in ags(anahtar, false):
		for si in m.get_surface_count():
			var mt := m.surface_get_material(si) as BaseMaterial3D
			var img: Image = null
			var ac := Color.WHITE
			if mt != null:
				ac = mt.albedo_color
				if mt.albedo_texture != null:
					if not imgs.has(mt.albedo_texture):
						var im := mt.albedo_texture.get_image()
						if im != null:
							if im.is_compressed():
								im.decompress()
							if im.get_width() > 256:
								im.resize(256, 256 * im.get_height() / im.get_width(), Image.INTERPOLATE_BILINEAR)
						imgs[mt.albedo_texture] = im
					img = imgs[mt.albedo_texture]
					if img == null:
						_renk[anahtar] = []
						return []
			var arr := m.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var uv = arr[Mesh.ARRAY_TEX_UV]
			var ix = arr[Mesh.ARRAY_INDEX]
			var n := (ix as PackedInt32Array).size() if ix is PackedInt32Array else vs.size()
			var t := 0
			while t + 2 < n:
				var i0: int = ix[t] if ix is PackedInt32Array else t
				var i1: int = ix[t + 1] if ix is PackedInt32Array else t + 1
				var i2: int = ix[t + 2] if ix is PackedInt32Array else t + 2
				t += 3
				var cr := (vs[i1] - vs[i0]).cross(vs[i2] - vs[i0])
				var alan := cr.length() * 0.5
				if alan < 1e-5:
					continue
				var c := ac
				if img != null and uv is PackedVector2Array:
					var u: Vector2 = ((uv as PackedVector2Array)[i0] + (uv as PackedVector2Array)[i1] + (uv as PackedVector2Array)[i2]) / 3.0
					var px := Vector2i(posmod(int(u.x * img.get_width()), img.get_width()), posmod(int(u.y * img.get_height()), img.get_height()))
					var tc := img.get_pixelv(px)
					c = Color(tc.r * ac.r, tc.g * ac.g, tc.b * ac.b)
				var k := 0 if absf(cr.normalized().y) > 0.35 else 1
				top[k] += Vector4(c.r * alan, c.g * alan, c.b * alan, alan)
	var out: Array = []
	for v4: Vector4 in top:
		out.append(Color(v4.x / v4.w, v4.y / v4.w, v4.z / v4.w) if v4.w > 0.0 else Color(0.6, 0.55, 0.5))
	_renk[anahtar] = out
	return out


## Prosedürel ağın (lod 2: tek yüzey, köşe renkli) model evleri için yeniden boyanmış kopyası: çatı ve duvar köşeleri
## modelin ortalamasına oranla (desen içi tonlar korunur). Model yoksa ya da etkin değilse IstEvler.mesh aynen.
static func uzak_ag(v: int, tip: String, lod: int) -> Mesh:
	var m := IstEvler.mesh(v, tip, lod)
	if lod < 2 or not etkin or m == null or not model_mi("ev|%d|%s" % [v, tip]):
		return m
	var key := "%d|%s|%d" % [v, tip, lod]
	if _uzak.has(key):
		return _uzak[key]
	var an := sec(v, tip, Vector3.ZERO)
	var mr := model_renk(an)
	if mr.is_empty() or not (m is ArrayMesh):
		_uzak[key] = m
		return m
	var am := ArrayMesh.new()
	var once := [Vector4.ZERO, Vector4.ZERO]
	var surf: Array = []
	for si in m.get_surface_count():
		var arr := m.surface_get_arrays(si)
		surf.append(arr)
		var ns = arr[Mesh.ARRAY_NORMAL]
		var cs = arr[Mesh.ARRAY_COLOR]
		if not (cs is PackedColorArray) or not (ns is PackedVector3Array):
			continue
		for i in (cs as PackedColorArray).size():
			var c: Color = cs[i]
			var k := 0 if absf((ns[i] as Vector3).y) > 0.35 else 1
			once[k] += Vector4(c.r, c.g, c.b, 1.0)
	var oran: Array = []
	for k in 2:
		var o: Vector4 = once[k]
		var pc := Color(o.x / o.w, o.y / o.w, o.z / o.w) if o.w > 0.0 else Color(1, 1, 1)
		var hc: Color = mr[k]
		oran.append(Vector3(hc.r / maxf(pc.r, 0.02), hc.g / maxf(pc.g, 0.02), hc.b / maxf(pc.b, 0.02)))
		var fark := maxf(absf(hc.r - pc.r), maxf(absf(hc.g - pc.g), absf(hc.b - pc.b)))
		say["renk_fark_max"] = maxf(float(say.get("renk_fark_max", 0.0)), fark)
	for si in surf.size():
		var arr: Array = surf[si]
		var ns = arr[Mesh.ARRAY_NORMAL]
		var cs = arr[Mesh.ARRAY_COLOR]
		if cs is PackedColorArray and ns is PackedVector3Array:
			var yeni := PackedColorArray(cs)
			for i in yeni.size():
				var r: Vector3 = oran[0 if absf((ns[i] as Vector3).y) > 0.35 else 1]
				var c: Color = yeni[i]
				yeni[i] = Color(clampf(c.r * r.x, 0.0, 1.0), clampf(c.g * r.y, 0.0, 1.0), clampf(c.b * r.z, 0.0, 1.0), c.a)
			arr[Mesh.ARRAY_COLOR] = yeni
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(si, m.surface_get_material(si))
	_uzak[key] = am
	return am


## Disk önbelleği imzasına girecek parçalar (DÜZELTME 3): eşleme dosyası, katalog ve bayraklar
static func imza_parcalari() -> Array:
	return ["res://scripts/world/ist/ev_model.gd", GModel.KATALOG, SONDA_TABLO, "res://scripts/world/ist/ev_egme.gd", IstEvEgme.EGME_TABLO, "gm=%s|ev=%s" % [GModel.acik(), bayrak()]]
