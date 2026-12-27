extends RefCounted
## ADLI ZEMİN VE UFUK: belgede yalnız adı yazan zemini ("zemin": "camur_1815") ve çevreyi ("ufuk": "waterloo") oyunun ortak parçalarıyla kurar.
## Kurulum: const ZeminParca := preload("res://scripts/kum/zemin_parca.gd"); var a := ZeminParca.ayar(belge, z); var n := ZeminParca.kur(host, z, a)  ·  ZeminParca.ufuk_kur(host, "waterloo", dolu, yer_y)
## Ayarlar: scripts/kum/veri/zeminler.json (yeni zemin ya da ufuk = bir kayıt). Zemin parçası `kur(host, yer, ayar)` ve `_y(x, z)` verir.
##   Birikinti: adı "su_" ile başlayan tetik (boyutu birikintinin eni ve boyu). Tümsek: adı "tumsek_" ile başlayan tetik (x düz üstün, z eteğin çapı; yer yüksekliği tümseğin boyu).
##   Tekerlek izi: iz_kayit desenindeki her varlığın arkasında kendiliğinden; başka iz için belgede "zemin": {"tur": ad, "tekerlek": [[x, z, x, z], …]}

const VERI := "res://scripts/kum/veri/zeminler.json"
const CEVRE := "res://scripts/level/saha_cevre.gd"
const Belge := preload("res://scripts/kum/belge.gd")
const Donem := preload("res://scripts/kum/donem.gd")
const YARI := 150.0            # oyuncunun gezebildiği yerin yarı eni (m): çarpışma burada kurulur (KumArazi.YARI)
const INCE_EN := 44.0          # sık ağın en büyük eni (m)
const KARE := 4.0              # sık ağ bu adıma oturur: nokta az oynayınca zemin yeniden kurulmaz
const SU_EN_COK := 24
const TEKER_EN_COK := 16
const IZ_BOY := 11.0           # topun arkasındaki tekerlek izi (m)
const TUMSEK_BOY := 0.8

static var _veri := {}


static func tablo(alan: String) -> Dictionary:
	if _veri.is_empty():
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(VERI))
		if j is Dictionary:
			_veri = j
		else:
			push_error("KUMREF zeminler.json okunamadı")
			print("KUMREF zeminler.json okunamadi")
	return _veri.get(alan, {})


static func adlar(alan: String) -> Array:
	return tablo(alan).keys()


static func ad(alan: String, kimlik: String) -> String:
	return Donem.ad_sec((tablo(alan).get(kimlik, {}) as Dictionary).get("ad"), kimlik)


static func var_mi(alan: String, kimlik: String) -> bool:
	return tablo(alan).has(kimlik)


## Belgeden zemin parçasının ayarı: birikinti, tümsek, tekerlek izi, sık ağın yeri
static func ayar(belge: KumBelge, z: Dictionary) -> Dictionary:
	var k: Dictionary = tablo("zemin")[String(z["tur"])]
	var a: Dictionary = (k.get("ayar", {}) as Dictionary).duplicate(true)
	for x: String in z:
		if not x in ["tur", "tekerlek", "yore"]:
			a[x] = z[x]
	var su: Array = []
	var tum: Array = []
	var ic := Rect2()
	var bos := true
	for t: Dictionary in belge.tetikler:
		var p: Vector3 = t["konum"]
		var b: Vector3 = t["boyut"]
		var tad := String(t["ad"])
		if tad.begins_with("su_"):
			if su.size() >= SU_EN_COK:
				push_error("KUMREF zemin: birikinti en çok %d, '%s' kurulmadı" % [SU_EN_COK, tad])
				print("KUMREF zemin birikinti fazla ad=%s" % tad)
				continue
			su.append({"c": Vector2(p.x, p.z), "yari": Vector2(b.x, b.z) * 0.5, "yaw": float(t["yaw"]), "derin": 0.12, "kose": 0.8})
		elif tad.begins_with("tumsek_"):
			tum.append({"c": Vector2(p.x, p.z), "r0": b.x * 0.5, "r1": b.z * 0.5, "h": p.y if p.y > 0.0 else TUMSEK_BOY})
	a["su"] = su
	a["tumsek"] = tum
	for n: Dictionary in belge.noktalar:
		var c: Vector3 = n["konum"]
		ic = Rect2(c.x, c.z, 0, 0) if bos else ic.expand(Vector2(c.x, c.z))
		bos = false
	ic = ic.grow(6.0)
	var o := ic.get_center().snapped(Vector2(KARE, KARE))
	var en := Vector2(clampf(snappedf(ic.size.x, KARE), 28.0, INCE_EN), clampf(snappedf(ic.size.y, KARE), 28.0, INCE_EN))
	a["ince"] = Rect2(o - en * 0.5, en)
	a["gez"] = Rect2(-YARI, -YARI, YARI * 2.0, YARI * 2.0)
	# Ayakların çiğnediği yer: askerin, topun ve kişinin durduğu alan
	var tek: Array = (z.get("tekerlek", []) as Array).duplicate()
	var c0 := Vector2.ZERO
	var say := 0
	var ayaklar: Array = []
	for v: Dictionary in belge.varliklar:
		var kayit := String(v["kayit"])
		var kat := String(KumKatalog.kayit(kayit).get("kategori", ""))
		var p: Vector3 = v["konum"]
		if kat in ["asker", "kisi", "savas", "ates"]:
			ayaklar.append(Vector2(p.x, p.z))
			c0 += Vector2(p.x, p.z)
			say += 1
		if Donem.uyar(kayit, k.get("iz_kayit", [])) and tek.size() < TEKER_EN_COK:
			var geri := Vector2(0, 1).rotated(-deg_to_rad(float(v["yaw"])) + 0.05 * float(int(v["tohum"]) % 5 - 2))
			var bas := Vector2(p.x, p.z) - geri * 0.4
			var son := Vector2(p.x, p.z) + geri * IZ_BOY
			tek.append([snappedf(bas.x, 0.01), snappedf(bas.y, 0.01), snappedf(son.x, 0.01), snappedf(son.y, 0.01)])
	a["tekerlek"] = tek
	if say > 0:
		c0 = (c0 / say).snapped(Vector2(KARE, KARE))
		var r := 26.0
		for p: Vector2 in ayaklar:
			r = maxf(r, minf(p.distance_to(c0) * 0.8, 70.0))
		a["cignenmis"] = Vector3(c0.x, c0.y, snappedf(r, KARE))
	return a


## Zemini kurar; döner: `_y(x, z)` veren düğüm
static func kur(host: Node3D, z: Dictionary, a: Dictionary) -> Node3D:
	var k: Dictionary = tablo("zemin")[String(z["tur"])]
	var t0 := Time.get_ticks_msec()
	var n: Node3D = (load(String(k["parca"])) as GDScript).call("kur", host, Vector3.ZERO, a)
	n.name = "ZeminParca"
	n.set_meta("adim", String(k.get("adim", "grass")))
	print("KUMZEMIN %s ms=%d su=%d iz=%d" % [z["tur"], Time.get_ticks_msec() - t0, (a["su"] as Array).size(), (a["tekerlek"] as Array).size()])
	return n


## Ufuktaki ağaç, çiftlik, tarla: kaydın belgesinden, ortak SahaCevre parçasıyla. dolu(x, z, pay) -> bool: sahanın kendi eşyası orada mı (üstüne ağaç gelmesin)
static func ufuk_kur(host: Node3D, kimlik: String, dolu: Callable, yer_y: Callable) -> Node3D:
	if not var_mi("ufuk", kimlik):
		push_error("KUMREF ufuk=%s" % kimlik)
		print("KUMREF ufuk=%s" % kimlik)
		return null
	var k: Dictionary = tablo("ufuk")[kimlik]
	var b: KumBelge = Belge.oku(String(k["belge"]))
	var once := b.varliklar.size()
	b.varliklar = b.varliklar.filter(func(v: Dictionary) -> bool:
		var kayit := String(v["kayit"])
		if Donem.uyar(kayit, k.get("haric", [])):
			return false
		var iz: Vector2 = KumKatalog.kayit(kayit).get("ayak_izi", Vector2.ONE)
		var p: Vector3 = v["konum"]
		return not dolu.call(p.x, p.z, minf(iz.x, iz.y) * 0.5 * float(v["olcek"])))
	var kalan := b.varliklar.size()
	var n: Node3D = (load(CEVRE) as GDScript).new()
	n.name = "Ufuk"
	host.add_child(n)
	n.call("_kur", b, yer_y)
	print("KUMUFUK %s varlik=%d/%d" % [kimlik, kalan, once])
	return n
