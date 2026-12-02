extends RefCounted
## class_name yok (preload ile: const SurKit := preload("res://scripts/world/ist/sur_kit.gd")).
## G26c — MODÜLER SUR KİTİ (model kule yerleştirici). Görünüş modelden, çarpışma kaynaktaki kutulardan (birebir aynı).
##
## Kural (docs/_kanit_sur26c/olcum.md; görev G26c DÜZELTME 2/4/9, KARARLARIM 1/5):
##   · Ölçek: tekdüze u (modelin kendi oranı) × eksen başına host ölçeği (fx, fy, fz). Eksen başına sapma ±%10'u aşarsa
##     model KURULMAZ (prosedürel kalır, `kalan` listesine yazılır). Kule ölçeği yuvanın kendi ölçüsünden; kademe kaydırmaz.
##   · Çapa: modelin teras kotu (ölçülen yürüme yüzeyi) yuvanın teras kotuna oturur (görünen üst ile çarpışma üstü aynı);
##     ayak izi yuvanın plan kutusuna (±0,15 m) oturur. Taban teras − ölçülü boy: yuvanın dibinden aşağıdaysa gömülür,
##     yukarıdaysa yuva kurulmaz (havada duran parça olmaz).
##   · Yol şartı: oyun yolu kulenin içinden ya da terasından geçiyorsa (kapı, geçit, korkuluk ağzı) model aynı yerde açıklık
##     taşımalı; ölçü tablosundaki `acik` alanı bunu söyler. Şart tutmazsa kurulmaz.
##   · Tek ton: SUR_TON (albedo çarpanı) ve SUR_DOY (doku doygunluğu) bütün model parçalarında aynı; prosedürel taşın
##     (sur_doku) ortalama rengine aynı karede eşitlenmiş (ΔRGB ≤ %6; docs/_kanit_sur26c/ton.md).
##   · Ayrıntı: lod 0 `GModel.kur` (kabuk: dış hat + gölge, çarpışmasız), lod 1 `GModel.coklu` (hücreli MultiMesh, dış hatsız),
##     lod 2 model değil (çağıranın dişli uzak silueti; KARARLARIM 3).
## Bayrak (KARARLARIM 5): kesim başına. KABUL listesindeki kesimler varsayılan açık; GMODEL_SUR=1 (ya da --gmodel_sur=1)
## bütün aday kesimleri açar, GMODEL_SUR=0 hepsini kapatır; GMODEL=0 her şeyi kapatır.

## Kabul edilen kesimler (varsayılan açık)
# 0.99.137 birleştirme (danışman görsel denetimi): Marmara kule modeli şehir yüzünde surdan dışarı taşıyor (havada silme ve
# denizlik) ve gecede ışık alan yüzde gövdeden ayrı renkte → kabul edilmedi, varsayılan kapalı (GMODEL_SUR=1 ile açılır).
const KABUL := []
## Aday kesimler (GMODEL_SUR=1 ile açılır; kabul edilmeyenler varsayılan kapalı)
const ADAY := ["marmara", "mesoteikhion", "kara", "deniz_set", "blakherna", "halic", "galata"]

## Prosedürel sur taşının (sur_doku tur 0/1, v2 GorselDil) ortalama rengine eşitleme: model dokusunun albedo çarpanı ve
## doygunluğu. Ölçüm docs/_kanit_sur26c/ton.md (gündüz ve gece aynı karede).
const SUR_TON := Color(0.78, 0.71, 0.635)
const SUR_DOY := 1.0
## Gece ek çarpanı (ay ışığında prosedürel sur taşının ortam payı modelinkinden düşük)
const SUR_GECE := Color(0.9, 0.8, 0.55)

## Model ölçüleri (katalog gerçek boyunda; olcum.md §2): gövde en (x), derinlik (z), teras kotu (yürüme yüzeyi), acik.
## acik: modelde oyun yoluna açıklık var mı ("yok" = kapalı gövde, kapalı teras korkuluğu)
const OLCU := {
	"deniz_kule_kare": {"en": 7.18, "derin": 7.20, "teras": 14.12, "boy": 16.0, "acik": "yok"},
	"deniz_kule_yuvarlak": {"en": 9.55, "derin": 10.24, "teras": 14.07, "boy": 16.0, "acik": "yok"},
	"sur_ic_kule_kare3": {"en": 6.90, "derin": 9.20, "teras": 17.21, "boy": 19.0, "acik": "yok"},
	# paket 9aa70893: oyun yuvasına oturtulmuş (metre, ölçek 1), sur yolu kapısı kesilmiş; ama teras korkuluğu gövdenin
	# ÜSTÜNDE ve İÇERİDE (kare3k 1,35 m, sekiz4k 0,75 m), oyunun çarpışma korkuluğu gövdenin DIŞINDA (+0,46, konsollu):
	# teras eşyaları (fıçı, gülle, kulübe) ve yürüyen oyuncu model korkuluğunun içine girer (olcum.md §2c)
	"sur_ic_kule_kare3k": {"en": 9.0, "derin": 11.15, "teras": 19.0, "boy": 20.976, "acik": "yan_kapi_12+teras_ic"},
	"sur_ic_kule_sekiz4k": {"en": 8.94, "derin": 11.09, "teras": 18.88, "boy": 21.109, "acik": "yan_kapi_12+teras_ic"},
	"sur_ic_kule_sekiz4": {"en": 10.00, "derin": 9.93, "teras": 16.99, "boy": 19.0, "acik": "yok"},
	"sur_ic_kule_alti4": {"en": 11.90, "derin": 11.90, "teras": 15.29, "boy": 18.0, "acik": "yok"},
	"sur_kapi_kulesi4": {"en": 10.00, "derin": 11.90, "teras": 19.50, "boy": 22.0, "acik": "zemin_gecit_x"},
	"sur_dis_kule_yarim4": {"en": 6.46, "derin": 7.35, "teras": 10.61, "boy": 12.0, "acik": "gecit_x_4.75"},
	"sur_dis_kule3": {"en": 5.11, "derin": 3.23, "teras": 11.78, "boy": 13.0, "acik": "gecit_z_6.5"},
	"blakherna_kule": {"en": 10.70, "derin": 10.85, "teras": 19.20, "boy": 22.0, "acik": "yok"},
	"galata_kule": {"en": 4.90, "derin": 5.05, "teras": 12.06, "boy": 15.0, "acik": "yok"},
}
const SINIR := 0.10
const AYAK_TOL := 0.15

## Kurulmayan yuvalar (rapor): "kesim|tip|model|neden" → sayı
static var kalan := {}
static var kurulan := {}
static var _bayrak := -1


## Kesim için model sur açık mı
static func acik(kesim: String) -> bool:
	if not GModel.acik():
		return false
	if _bayrak < 0:
		_bayrak = 2
		var e := OS.get_environment("GMODEL_SUR")
		if e == "1":
			_bayrak = 1
		elif e == "0":
			_bayrak = 0
		for a: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
			if a == "--gmodel_sur=1":
				_bayrak = 1
			elif a == "--gmodel_sur=0":
				_bayrak = 0
	if _bayrak == 0:
		return false
	if _bayrak == 1:
		return kesim in ADAY
	return kesim in KABUL


## Uyum: yuva (en W, derin D, teras T) ile model ölçüsü. Dönen {ok, u, f: Vector3 (x, y, z), sapma, neden}
static func uyum(ad: String, W: float, D: float, T: float, yol_acik := "yok") -> Dictionary:
	var m: Dictionary = OLCU.get(ad, {})
	if m.is_empty():
		return {"ok": false, "neden": "olcu_yok"}
	var rx := W / float(m["en"])
	var rz := D / float(m["derin"])
	var ry := T / float(m["teras"])
	var lo := minf(rx, minf(ry, rz))
	var hi := maxf(rx, maxf(ry, rz))
	var u := sqrt(lo * hi)
	var sap := sqrt(hi / lo) - 1.0
	var r := {"ok": true, "u": u, "f": Vector3(rx / u, ry / u, rz / u), "sapma": sap, "neden": ""}
	if sap > SINIR:
		r["ok"] = false
		r["neden"] = "olcu_%d" % roundi(sap * 100.0)
	elif String(m["acik"]) != yol_acik:
		r["ok"] = false
		r["neden"] = "yol_" + yol_acik + "_model_" + String(m["acik"])
	return r


static func _kalan(kesim: String, tip: String, ad: String, neden: String) -> void:
	var k := "%s|%s|%s|%s" % [kesim, tip, ad, neden]
	kalan[k] = int(kalan.get(k, 0)) + 1


## Kule yuvası: plan kutusu x0…x1 × z0…z1 (host yereli), teras y_teras, yuvanın dibi y_dip (model tabanı bunun altına
## gömülebilir, üstünde kalamaz). Dönen: dönüşüm bilgisi {xf: Transform3D (host yereli, eksen ölçekli), olcek} ya da {}.
static func kule_yuva(kesim: String, tip: String, ad: String, x0: float, x1: float, z0: float, z1: float, y_teras: float, y_dip: float, yol_acik := "yok") -> Dictionary:
	if not GModel.var_mi(ad):
		_kalan(kesim, tip, ad, "model_yok")
		return {}
	var uy := uyum(ad, x1 - x0, z1 - z0, y_teras - y_dip, yol_acik)
	if not bool(uy["ok"]):
		_kalan(kesim, tip, ad, String(uy["neden"]))
		return {}
	var m: Dictionary = OLCU[ad]
	var ab := GModel.kutu(ad)
	if ab.size.y <= 0.0:
		_kalan(kesim, tip, ad, "yuklenemedi")
		return {}
	var s_kat := float(m["boy"]) / ab.size.y
	var u: float = uy["u"]
	var f: Vector3 = uy["f"]
	# taban: teras − ölçülü teras boyu (modelin kendi tabanı); yuvanın dibinden yukarıda kalırsa havada olur → kurma
	var taban := y_teras - float(m["teras"]) * u * f.y
	if taban > y_dip + 0.05:
		_kalan(kesim, tip, ad, "taban_havada_%.2f" % (taban - y_dip))
		return {}
	var b := Basis.from_scale(f)
	var o := Vector3((x0 + x1) * 0.5, taban, (z0 + z1) * 0.5)
	kurulan[kesim + "|" + ad] = int(kurulan.get(kesim + "|" + ad, 0)) + 1
	return {"xf": Transform3D(b, o), "olcek": s_kat * u, "sapma": uy["sapma"], "taban": taban}


## Model hedefi (tek ton)
static func hedef(olcek: float) -> Dictionary:
	return {"uyum": "olcek", "olcek": olcek, "on": "-z", "kabuk": true, "kat": "tas", "ton": SUR_TON, "gomme": 0.0}


## Tek kule (host düğümü eksen ölçekli); lod 0 dış hatlı + gölgeli kabuk, lod 1 dış hatsız. Dönen düğüm ya da null.
static func kur(parent: Node3D, ad: String, yuva: Dictionary, lod := 0) -> Node3D:
	if yuva.is_empty():
		return null
	var h := Node3D.new()
	h.name = "SurKit_" + ad
	h.transform = yuva["xf"]
	h.set_meta("surkit", ad)
	parent.add_child(h)
	var m := GModel.kur(h, ad, hedef(float(yuva["olcek"])), mini(lod, 1))
	if m == null:
		h.free()
		return null
	_birlik_disi(m)
	return h


## Tek ton (DÜZELTME 7): v2'nin görsel dil kuralı ("tas": doygunluk tavanı 0,34, parlaklık aralığı) model dokusunu prosedürel
## sur taşından (sur_doku gölgelendiricisi, kendi tonu) daha soluk ve gri bırakıyordu (ölçüm ton.md: ΔRGB %15–21). Kit
## modelleri kuraldan muaf (`birlik_yok`); renk eşitlemesi kitin kendi malzemesinde: doku doygunluğu SUR_DOY (Image.adjust_bcs;
## GModel'in `doygunluk` anahtarı yalnız düşürür), albedo çarpanı SUR_TON (GModel `ton`), gece ay ışığı tabanı.
static var _kit_mat := {}
static var _kit_doku := {}

static func _birlik_disi(n: Node) -> void:
	var GD = load("res://scripts/world/ist/gorsel_dil.gd")
	var gece: bool = GD.gece_mod or GModel.gece
	var hepsi: Array = n.find_children("*", "GeometryInstance3D", true, false)
	if n is GeometryInstance3D:
		hepsi.append(n)
	for c: GeometryInstance3D in hepsi:
		c.set_meta("birlik_yok", true)
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			for si in mi.get_surface_override_material_count():
				var m := mi.get_surface_override_material(si)
				if m is BaseMaterial3D:
					mi.set_surface_override_material(si, _kit_mat_of(m as BaseMaterial3D, gece))
		elif c is MultiMeshInstance3D:
			var mmi := c as MultiMeshInstance3D
			var mesh := mmi.multimesh.mesh if mmi.multimesh != null else null
			if mesh != null and mesh.get_surface_count() == 1 and mesh.surface_get_material(0) is BaseMaterial3D:
				mmi.material_override = _kit_mat_of(mesh.surface_get_material(0) as BaseMaterial3D, gece)


static func _kit_mat_of(m: BaseMaterial3D, gece: bool) -> BaseMaterial3D:
	var k := "%d|%s" % [m.get_instance_id(), gece]
	if _kit_mat.has(k):
		return _kit_mat[k]
	var d := m.duplicate() as BaseMaterial3D
	if absf(SUR_DOY - 1.0) > 0.001 and d.albedo_texture != null:
		d.albedo_texture = _doygun(d.albedo_texture)
	if gece:
		# gece: prosedürel sur taşı ay ışığında yalnız ortam payıyla çizilir (sur_doku gece payı); model de ışığı yalnız
		# ortamdan alır, kendi ay ışığı tabanı (emisyon) yok: tonu SUR_GECE ile düşürülür (ölçüm ton.md)
		d.albedo_color = Color(d.albedo_color.r * SUR_GECE.r, d.albedo_color.g * SUR_GECE.g, d.albedo_color.b * SUR_GECE.b, d.albedo_color.a)
	_kit_mat[k] = d
	return d


static func _doygun(t: Texture2D) -> Texture2D:
	var k := t.get_instance_id()
	if _kit_doku.has(k):
		return _kit_doku[k]
	var img := t.get_image()
	if img == null:
		_kit_doku[k] = t
		return t
	img = img.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	img.adjust_bcs(1.0, 1.0, SUR_DOY)
	img.generate_mipmaps()
	var it := ImageTexture.create_from_image(img)
	_kit_doku[k] = it
	return it


## lod 1: aynı modelin bütün yuvaları tek çağrıda (hücreli MultiMesh, dış hatsız, gölgesiz)
static func coklu(parent: Node3D, ad: String, yuvalar: Array) -> Array:
	if yuvalar.is_empty():
		return []
	var xs: Array = []
	for y: Dictionary in yuvalar:
		xs.append(y["xf"])
	var out := GModel.coklu(parent, ad, hedef(float((yuvalar[0] as Dictionary)["olcek"])), xs, false, false, "tas")
	for mm: Node in out:
		_birlik_disi(mm)
	return out


## Rapor satırları
static func ozet() -> String:
	var s := "SURKIT ozet kurulan=%s" % [JSON.stringify(kurulan)]
	for k: String in kalan:
		s += "\nSURKIT kalan %s n=%d" % [k, int(kalan[k])]
	return s
