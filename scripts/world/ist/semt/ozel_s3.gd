extends RefCounted
## S3 ekibinin ortak yardımcısı (class_name YOK): ozel_*.gd kurucuları buradan yer bulur, parça ve çoklu ağ dizer.
## Parça yükleme S1'in semt_kit.gd'sinindir (ag, dugum, ek, var_mi); burada yalnız çağrılır. Eksik parçada kurucu hiçbir şey koymaz.
const DUNYA := "yok"                  # kanca klasördeki her ozel_*'ı tarar: "yok" olan çağrılmaz (yardımcı dosya)
const KIT := "res://scripts/world/ist/semt/semt_kit.gd"
## Sınama aracı başka yükleyici verebilir (docs/_kanit_semt/s3/arac/kare.gd `kit=`); oyunda null kalır.
static var kit: GDScript = null
## Kayıtta boy yoksa (sınama yükleyicisi): surum.json P9 "ust" satırı
const BITKI_BOY := {"servi": 12.18, "ihlamur": 12.24, "dut": 7.48, "fistik_cami": 13.63, "cali": 1.81, "zeytin": 5.63, "cinar": 16.69, "incir": 5.37,
	"erguvan": 6.12, "badem": 5.04, "erik": 4.83, "defne": 6.0}
## İşık değişince boyanacak kendi malzemelerimiz: malzeme → Callable(malzeme, kip)
static var _mal := []


static func k() -> GDScript:
	if kit == null and ResourceLoader.exists(KIT):
		kit = load(KIT)
	return kit


## Listedeki parçaların hepsi var mı? Biri yoksa çağıran semti eski hâliyle bırakır.
static func tam(adlar: Array) -> bool:
	var q := k()
	if q == null:
		return false
	for a: String in adlar:
		if not q.call("var_mi", a):
			push_error("SEMT EKSIK s3/" + a)
			return false
	return true


## Bitkinin kitteki adı: "erguvan", çeşit 0/1/2 → erguvan_a / _b / _c; çeşit yoksa ilki
static func bitki(tur: String, cesit := 0) -> String:
	var ad := tur + "_" + "abc"[cesit]
	if k() != null and not k().call("var_mi", ad):
		return tur + "_a" if k().call("var_mi", tur + "_a") else "bitki_%s_%d" % [tur, cesit]
	return ad


## Bitkinin gerçek boyu (m). Ağın kutusu kullanılmaz: taç kartı gölgelendiricide açılır, kutu servide 6,4 der, boy 12,2'dir
static func bitki_boy(tur: String, cesit := 0) -> float:
	var ad := bitki(tur, cesit)
	var e: Dictionary = k().call("ek", ad)
	if e.has("ust"):
		return maxf(float(e["ust"][1]), 0.1)
	return float(BITKI_BOY.get(tur, maxf((k().call("ag", ad, 2) as Mesh).get_aabb().end.y, 0.1)))


## Gerçek (e, n) metre → v2 noktası; h zeminin (denizde 0'ın) üstü
static func yer(e: float, n: float, h := 0.0) -> Vector3:
	var p := IstGeo.w2(e, n)
	return Vector3(p.x, maxf(IstGeo.h(p.x, p.y), 0.0) + h, p.y)


## Aynı ağın çok örneği. xf: Array[Transform3D]; renk/ozel: boş ya da örnek başına Color. bas/son: görünme aralığı (m), 0 = sınırsız
static func coklu(ana: Node3D, ad: String, ag: Mesh, xf: Array, renk := [], ozel := [], bas := 0.0, son := 0.0, golge := false) -> MultiMeshInstance3D:
	if ag == null or xf.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true             # kit gölgelendiricisi tonu hep buradan okur; kapalıyken okuduğu yer belirsiz (kapkara ot)
	mm.mesh = ag
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, renk[i] if i < renk.size() else Color.WHITE)
		mm.set_instance_custom_data(i, ozel[i] if i < ozel.size() else Color(0, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.name = ad
	mi.multimesh = mm
	mi.visibility_range_begin = bas
	mi.visibility_range_end = son
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	isaretle(mi)
	ana.add_child(mi)
	return mi


## Oyunun toplu işleyicileri kit ağına dokunmasın: birlik (gölgelendiriciye satır ekler, kit bozulur), pişirme, yürüme ağı
static func isaretle(n: Node) -> void:
	for q: Node in [n] + n.find_children("*", "", true, false):
		for a: String in ["birlik_yok", "no_bake", "no_walk"]:
			q.set_meta(a, true)


## Tek yapı, üç kademe: k0 ≤ s0, k1 ≤ s1, k2 ötesi (uzaklık yapının ortasından; büyük yapıda s0'a yarıçap eklenir)
static func anit(ana: Node3D, ad: String, xf: Transform3D, s0 := 60.0, s1 := 250.0) -> Node3D:
	var kok := Node3D.new()
	kok.name = "S3_" + ad
	kok.transform = xf
	ana.add_child(kok)
	var sinir := [0.0, s0, s1, 0.0]
	for i in 3:
		var n: Node3D = k().call("dugum", ad, i)
		if n == null:
			continue
		for g: Node in [n] + n.find_children("*", "GeometryInstance3D", true, false):
			if g is GeometryInstance3D:
				g.visibility_range_begin = sinir[i]
				g.visibility_range_end = sinir[i + 1]
		isaretle(n)
		kok.add_child(n)
	return kok


## Kitten türeyen malzemeler (_mal) kitin ışık satırını kendiliğinden almaz: ozel_s3_esle.gd düğümü saniyede bir bunu çağırır.
## Dönen: son durumun imzası (değişmediyse hiçbir şey yazılmaz)
static func esle(son: String) -> String:
	var q := k()
	var kip := ""
	if q != null and q.get("_kip") != null:
		kip = String(q.get("_kip"))
	var im := "%s|%d" % [kip, _mal.size()]
	for a: Array in _mal:
		if a.size() > 2:
			im += "|%s%s" % [a[2].get_shader_parameter("gunes_carpan"), a[2].get_shader_parameter("poz")]
	if im != son:
		for a: Array in _mal:
			(a[1] as Callable).call(a[0], kip)
	return im


## kaynak: türediği kit malzemesi (Esle onun ışığını izler)
static func mal_ekle(m: ShaderMaterial, boya: Callable, kaynak: ShaderMaterial = null) -> void:
	_mal.append([m, boya] if kaynak == null else [m, boya, kaynak])


## Gün kipi değişince: kitin ve bizim malzemelerimizin ışık satırı
static func isik(kip: String) -> void:
	var q := k()
	if q != null:
		for f: Dictionary in q.get_script_method_list():
			if f["name"] == "isik":
				q.call("isik", kip)
				break
	for a: Array in _mal:
		(a[1] as Callable).call(a[0], kip)
