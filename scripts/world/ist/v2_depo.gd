extends RefCounted
## AÇIK DÜNYA P7 · PARÇA DEPOSU. v2 şehri başka ayarla yeniden kurulacaksa (bölge değişti: hub → otağ) giden şehrin PİŞMİŞ
## parçaları (anıtların ve sur dilimlerinin üç katmanı, ordugâhın uzak ağları) sökülür, gelen şehirde aynı öğe aynı
## biçimdeyse kurulup pişirilmeden yerine takılır. Yerleştirme, düzleme, sokak ve halk yine baştan hesaplanır: doğruluk
## onlardan gelir, depo yalnız aynı çıkacak işi tekrarlamaz. Anahtar öğenin kendisi VE altındaki arazidir.
## IstBaglama.build doldurur (emanetteki eski şehirden) ve kurulum bitince boşaltır. class_name YOK.

static var acik := false             # eski şehir geliyor: atmadan önce sök
static var _oge := {}                # imza → [L0, L1, L2]
static var _ordu := {}               # hücre imzası → [ağ, yarıçap, gece ateşleri]
static var alinan := 0
static var sokulen := 0
static var kacan := 0                # depoda karşılığı olmayan (yeri, komşusu ya da zemini değişmiş) katman


static func dolu() -> bool:
	return not _oge.is_empty()


## Öğenin biçimini belirleyen her şey: kimlik, ölçek, sur dilimi boyu ve altındaki arazi (kurucular eteği zemine indirir).
## İlk kurulduğu anda hesaplanır ve öğede kalır (sonradan gelen düzlemeler iki kurulumda da aynı anda yoktur).
static func imza(it: Dictionary) -> int:
	if it.has("dim"):
		return it["dim"]
	var p: Vector3 = it["pos"]
	var r := float(it.get("r", 10.0)) + 4.0
	var b := Basis(Vector3.UP, float(it.get("yaw", 0.0)))
	var h := PackedFloat32Array()
	for j in 5:
		for i in 5:
			var q := p + b * Vector3((i - 2) * 0.5 * r, 0.0, (j - 2) * 0.5 * r)
			h.append(snappedf(IstGeo.h(q.x, q.z) - p.y, 0.02))
	var k := [String(it["id"]), String(it.get("hat", "")), snappedf(float(it.get("k", 1.0)), 0.001), snappedf(float(it.get("glen", 0.0)), 0.01),
		snappedf(float(it.get("len", 0.0)), 0.01), snappedf(float(it.get("yaw", 0.0)), 0.0005), p.snapped(Vector3.ONE * 0.02), h]
	it["dim"] = hash(k)
	return it["dim"]


## Giden şehrin parçalarını söker (şehir ağaç dışında, silinmek üzere)
static func sok(s: IstSehir, ordu: Node) -> void:
	bosalt()
	if s != null and is_instance_valid(s):
		for it: Dictionary in s.items:
			if it.get("tek", false) or it.has("pis_n") or it.has("sub") or String(it["id"]) in ["hub_sehir", "hub_saray"] or not it.has("dim"):
				continue
			var ns := [null, null, null]
			var n := 0
			for l in 3:
				var d: Variant = it["have"][l]
				if not is_instance_valid(d) and it.has("pre"):
					d = it["pre"][l]
				if not is_instance_valid(d) or not (d is Node3D):
					continue
				var dn := d as Node3D
				if dn.get_parent() != null:
					dn.get_parent().remove_child(dn)
				it["have"][l] = null
				if it.has("pre"):
					it["pre"][l] = null
				ns[l] = dn
				n += 1
			if n > 0:
				_oge[int(it["dim"])] = ns
				sokulen += n
	if ordu != null and is_instance_valid(ordu):
		for hc: Dictionary in ordu.get("hucreler"):
			if hc.has("im") and is_instance_valid(hc["mi"]):
				_ordu[hc["im"]] = [(hc["mi"] as MeshInstance3D).mesh, hc["r"], hc.get("ates", [])]
	print("V2DEPO sokuldu oge=%d katman=%d ordu=%d" % [_oge.size(), sokulen, _ordu.size()])


## Aynı öğenin katmanı depodaysa verir (ebeveynsiz); yoksa null
static func al(it: Dictionary, lod: int) -> Node3D:
	if _oge.is_empty():
		return null
	var ns: Variant = _oge.get(imza(it))
	if ns == null or not is_instance_valid(ns[lod]):
		kacan += 1
		return null
	var n: Node3D = ns[lod]
	ns[lod] = null
	alinan += 1
	return n


## Ordugâh hücresinin biçimi: öğeleri, altındaki arazi ve çevresindeki yapılar (çadırlar onlardan uzak durur)
static func ordu_imza(items: Array, idx: Array, cen: Vector2, hucre: float, gece: bool) -> int:
	var k: Array = [gece, cen]
	for i: int in idx:
		var it: Dictionary = items[i]
		k.append([it["id"], it["pos"], it["yaw"], it["y"], it["r"], it["tohum"], str(it["args"])])
	for o: Dictionary in items:
		if o["kind"] != "kanat" and o["kind"] != "siper" and (o["pos"] as Vector2).distance_to(cen) < hucre * 1.4 + float(o["r"]):
			k.append([o["pos"], o["r"]])
	for j in 33:
		for i in 33:
			var q := cen + Vector2(i - 16, j - 16) * (hucre / 16.0)
			k.append(snappedf(IstGeo.h(q.x, q.y), 0.02) + (1000.0 if IstGeo.su(q.x, q.y) else 0.0))
	return hash(k)


static func ordu_al(im: int) -> Array:
	return _ordu.get(im, [])


static func bosalt() -> void:
	for ns: Array in _oge.values():
		for n: Variant in ns:
			if is_instance_valid(n):
				(n as Node).free()
	_oge.clear()
	_ordu.clear()
	sokulen = 0
	alinan = 0
	kacan = 0
