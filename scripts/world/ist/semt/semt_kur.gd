extends RefCounted
## SEMT yer dizicisi, v2 şehri (kanca-1a, yazan S1).
##   const SemtKur := preload("res://scripts/world/ist/semt/semt_kur.gd")
##   SemtKur.kur(sehir, bolum)          sehir.gd attach_v2 çağırır; açık semtlerin kayıtlarını dizer, ozel_* kurucularını çağırır
##   SemtKur.gizle("konstantin")        tekil eserin ESKİ ÇİZİMİNİ kapatır (layers = 0); çarpışması kalır, sonradan akışla
##                                      kurulan kademeleri de kapanır
##
## Yer kaydı (yer_<kol>.gd): {"id", "semt", "e", "n", "donus_y" (derece, v2'ye göre), "parca", "k" (en yakın kademe), "bolum": [],
##   "eski": true|false, "bolge": "", "yerel": [x, y, z, donus], "carp": "yok"|"ekle", "tarih": ""|"donanma"|"kizak"}
## İsteğe bağlı: "dy" (m; zemine göre) · "olcek" (eşit, varsayılan 1) · "ton" 0,01–1 (örnek tonu) · "gizle": ["eser kimliği"] ·
##   "arsa": true (çarpışması olmasa da yalnız --semt-arsa ile dizilir) · "otur": "orta"|"min"|"max" (zemin yüksekliği: ortası,
##   ayak izinin en alçağı ya da en yükseği; varsayılan "min": alt kenar havada kalmaz)
## v2'de yer: x = e·0,35 · z = −n·0,35. "bolge" yazılı kayıt yalnız eski dünyanındır (semt_eski.gd).
##
## Bir semtin parçalarından biri eksikse o semtin HİÇBİR kaydı dizilmez, hiçbir eseri gizlenmez (SEMT EKSIK <semt>/<parça>).
## Kademe: her hücrede en ince kademeden en kabaya bir zincir; ince düğümün visibility_parent'ı bir kabasıdır. İnce olan, kabası
## gerçekten gizlenince görünür: boşluk ve çift çizim olmaz. Hücre: k0 16 m, k1 48 m, k2 144 m.

const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const DOSYALAR := [
	preload("res://scripts/world/ist/semt/yer_s1.gd"),
	preload("res://scripts/world/ist/semt/yer_s1a.gd"), preload("res://scripts/world/ist/semt/yer_s1b.gd"),
	preload("res://scripts/world/ist/semt/yer_s1c.gd"), preload("res://scripts/world/ist/semt/yer_s1d.gd"),
	preload("res://scripts/world/ist/semt/yer_s2a.gd"),
	preload("res://scripts/world/ist/semt/yer_s2b.gd"), preload("res://scripts/world/ist/semt/yer_s3.gd")]
const HUCRE := [16.0, 48.0, 144.0]

static var gizli := {}               # eser kimliği → true (bu kurulumda)
static var ozet := ""


static func kayitlar() -> Array:
	var o: Array = []
	for d in DOSYALAR:
		o.append_array(d.YER)
	return o


## "Romanos kapısı içi" → preload edilmiş ozel_* betikleri: [{ad, semt, betik}]
static func ozeller() -> Array:
	var o: Array = []
	for f: String in Bayrak.dosyalar(["ozel_"]):
		var s := load(Bayrak.KLASOR + f + ".gd") as GDScript
		# Ayrıştırılamayan ya da kur'u olmayan dosya döngüyü yarıda kesmesin: yalnız kendi semti eksik kalır, hata yazılır
		if s == null or not s.can_instantiate():
			push_error("SEMT OZEL YUKLENMEDI " + f)
			continue
		var c := s.get_script_constant_map()
		o.append({"ad": f, "semt": String(c.get("SEMT", f.trim_prefix("ozel_"))), "parca": c.get("PARCA", []), "bolum": c.get("BOLUM", []), "gizle": c.get("GIZLE", []),
			"dunya": String(c.get("DUNYA", "v2")), "arsa": bool(c.get("ARSA", false)), "betik": s})
	return o


static func _kuru_var(b: GDScript) -> bool:
	return b.get_script_method_list().any(func(m: Dictionary) -> bool: return m["name"] == "kur")


## Tarih anahtarı: 22 Nisan'dan önce Haliç'te donanma ve kızak yok (IstOrdugah.tarih; Landmarks1453.fleet_in_horn ile aynı gün)
static func tarih_uygun(t: String) -> bool:
	return t == "" or IstOrdugah.tarih >= 422


static func bolum_uygun(liste: Array, bolum: String) -> bool:
	return liste.is_empty() or bolum == "" or bolum in liste


## Bu kurulumda dizilecek kayıtlar: semt → [kayıt]; eksik parçalı semt hiç girmez. eski: eski dünyanın kayıtları mı
static func secilen(bolum: String, eski := false) -> Dictionary:
	var o := {}
	for r: Dictionary in kayitlar():
		var bolgeli := String(r.get("bolge", "")) != ""
		if (eski and not (bool(r.get("eski", false)) or bolgeli)) or (not eski and bolgeli):
			continue
		if not Bayrak.acik(r["semt"]) or not bolum_uygun(r.get("bolum", []), bolum) or not tarih_uygun(String(r.get("tarih", ""))):
			continue
		if (String(r.get("carp", "yok")) == "ekle" or bool(r.get("arsa", false))) and not Bayrak.arsa_acik():
			continue
		if not o.has(r["semt"]):
			o[r["semt"]] = []
		(o[r["semt"]] as Array).append(r)
	for semt: String in o.keys():
		var p: Array = []
		for r: Dictionary in o[semt]:
			if not r["parca"] in p:
				p.append(r["parca"])
		if Kit.eksik(semt, p) != "":
			o.erase(semt)
	return o


## Bölümün kendi sahnesini kurduğu alan (IstBaglama temizler): oraya semt kaydı konmaz
static func bolumun_alaninda(p: Vector3) -> bool:
	if not IstBaglama._sil_acik:
		return false
	if IstBaglama.yerel_icinde(IstBaglama._sil_alan.grow(4.0), p.x, p.z):
		return true
	return IstBaglama._sil_alan2.size != Vector2.ZERO and IstBaglama.yerel_icinde(IstBaglama._sil_alan2.grow(4.0), p.x, p.z)


## bolum: sahne dosyasının kısa adı ("7", "10h", "31o"; CityLife.chapter_of), test sahnesinde ""
static func kur(sehir: Node3D, bolum := "") -> void:
	gizli = {}
	ozet = ""
	if not Bayrak.var_mi():
		return
	var t0 := Time.get_ticks_msec()
	var kok := Node3D.new()
	kok.name = "Semt"
	var sec := secilen(bolum)
	var n := 0
	var dizim: Array = []
	for semt: String in sec:
		for r: Dictionary in sec[semt]:
			var xf := donusum(r)
			if bolumun_alaninda(xf.origin):
				continue
			dizim.append([r, xf])
			n += 1
			for g: String in r.get("gizle", []):
				gizli[g] = true
	sehir.add_child(kok)
	diz(kok, dizim)
	var oz := 0
	for o: Dictionary in ozeller():
		if o["dunya"] != "v2" or not Bayrak.acik(o["semt"]) or not bolum_uygun(o["bolum"], bolum) or (o["arsa"] and not Bayrak.arsa_acik()):
			continue
		if not _kuru_var(o["betik"]):
			push_error("SEMT OZEL kur() yok " + String(o["ad"]))
			continue
		if Kit.eksik(o["semt"], o["parca"]) != "":
			continue
		var k := Node3D.new()
		k.name = String(o["ad"])
		kok.add_child(k)
		o["betik"].kur(k, bolum)
		for g: String in o["gizle"]:
			gizli[g] = true
		oz += 1
	for g: String in gizli:
		_gizle_simdi(sehir, g)
	if Bayrak.arsa_acik():
		for d: Array in dizim:
			if not (d[0].get("gizle", []) as Array).is_empty():
				_konma_tasi(sehir, d[0], d[1])
	kok.add_child(Isik.new())
	ozet = "SEMTKUR semt=%d kayit=%d ozel=%d gizli=%d dugum=%d ms=%d" % [sec.size(), n, oz, gizli.size(), kok.find_children("*", "GeometryInstance3D", true, false).size(), Time.get_ticks_msec() - t0]
	print(ozet)


## Kapatılan eserin konma noktası yeni gövdenin damına çıkar (parçanın ek().konma alanı, ilk nokta). Yalnız YUKARI: eski çarpışma yerinde
## durduğundan daha alçak bir dama konulamaz; öyle gövde "olcek" ile eski tepeye eşitlenir. Yeni kapak eklenir, eskisi silinmez.
static func _konma_tasi(sehir: Node3D, r: Dictionary, xf: Transform3D) -> void:
	var l: Array = Kit.ek(String(r["parca"])).get("konma", [])
	if l.is_empty():
		return
	var y := xf * Vector3(l[0][0], l[0][1], l[0][2])
	for it: Dictionary in sehir.get("items"):
		if not String(it["id"]) in (r["gizle"] as Array) or not it.has("perch"):
			continue
		var e: Vector3 = it["perch"]
		if y.y < e.y - 0.15:
			print("SEMTKONMA ALCAK %s eski=%.2f yeni=%.2f (olcek ya da dy ile kaldır)" % [it["id"], e.y, y.y])
			continue
		sehir.call("_pad", y, "Konma_semt_" + String(it["id"]))
		it["perch"] = y
		print("SEMTKONMA %s %.2f m yukarı, %.2f m yana" % [it["id"], y.y - e.y, Vector2(y.x - e.x, y.z - e.z).length()])


static func gizle(id: String) -> void:
	gizli[id] = true
	if IstSehir.active != null and is_instance_valid(IstSehir.active):
		_gizle_simdi(IstSehir.active, id)


## dunya.gd'nin kendi düğümleri (şehir öğesi değil): gizle("ufuk"), gizle("kiz_kulesi"). Çarpışmaları kalır
const DUNYA_DUGUM := {"ufuk": "Ufuk", "kiz_kulesi": "KizKulesi"}

static func _gizle_simdi(sehir: Node3D, id: String) -> void:
	var bulundu := false
	if DUNYA_DUGUM.has(id) and sehir.get_parent() != null:
		var d := sehir.get_parent().get_node_or_null(NodePath(DUNYA_DUGUM[id]))
		if d != null:
			cizimi_kapat(d)
			return
	for it: Dictionary in sehir.get("items"):
		if String(it["id"]) == id:
			bulundu = true
			gizle_uygula(it)
	if not bulundu:
		push_error("SEMT GIZLE bulunamadı " + id)


## sehir.gd her kademe kurulunca çağırır: gizli eserin yeni kurulan çizimi de kapanır. Çarpışma, düğüm ve görünürlük durumu aynı kalır.
static func gizle_uygula(it: Dictionary) -> void:
	if gizli.is_empty() or not gizli.has(String(it["id"])):
		return
	for n in it["have"]:
		if n != null:
			cizimi_kapat(n)


static func cizimi_kapat(n: Node) -> void:
	if n.has_meta("semt_gizli"):
		return
	n.set_meta("semt_gizli", true)
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = 0
	for c in n.find_children("*", "VisualInstance3D", true, false):
		(c as VisualInstance3D).layers = 0


# ---------------------------------------------------------------- ışık

## Kitin ışık satırını sahnenin güneşinden seçer ve güneş değiştikçe yeniler (bölüm, ortamını dünyadan sonra kurar).
## Bölüm kendisi seçmek isterse: SemtKur.Isik.kip = "aksam"
class Isik extends Node:
	static var kip := ""
	var _t := 0.0
	var _son := ""

	func _init() -> void:
		name = "SemtIsik"

	func _process(dt: float) -> void:
		_t -= dt
		if _t > 0.0:
			return
		_t = 1.0
		var g := gunes(get_tree().root)
		var ort := get_viewport().world_3d.environment
		var k: String = kip if kip != "" else kip_sec(g)
		var im := "%s|%s|%s|%s" % [k, ort, g, [g.light_energy, g.light_color, g.global_basis.z.snapped(Vector3.ONE * 0.01)] if g != null else null]
		if im != _son:
			_son = im
			Kit.isik(k, ort, g)

	static func gunes(kok: Node) -> DirectionalLight3D:
		var en: DirectionalLight3D = null
		for l: DirectionalLight3D in kok.find_children("*", "DirectionalLight3D", true, false):
			if l.is_visible_in_tree() and l.light_energy > 0.0 and (en == null or l.light_energy > en.light_energy):
				en = l
		return en

	static func kip_sec(g: DirectionalLight3D) -> String:
		if g == null:
			return "gunduz"
		if g.light_color.b > g.light_color.r and g.light_energy < 0.8:
			return "gece"
		var y := rad_to_deg(asin(clampf(g.global_basis.z.y, -1.0, 1.0)))
		return "aksam" if y < 16.0 else ("ikindi" if y < 32.0 else "gunduz")


# ---------------------------------------------------------------- yer ve dizim

static func donusum(r: Dictionary) -> Transform3D:
	var p := IstGeo.w2(float(r["e"]), float(r["n"]))
	var ol := float(r.get("olcek", 1.0))
	var bas := Basis(Vector3.UP, deg_to_rad(float(r.get("donus_y", 0.0))))
	var y := zemin(r, bas, p, func(x: float, z: float) -> float: return IstGeo.h(x, z))
	return Transform3D(bas.scaled(Vector3.ONE * ol), Vector3(p.x, y + float(r.get("dy", 0.0)), p.y))


## Ayak izinin dört köşesi ve ortasında zemin; "otur" kuralına göre tek yükseklik
static func zemin(r: Dictionary, bas: Basis, p: Vector2, h: Callable) -> float:
	var o: float = h.call(p.x, p.y)
	var kural := String(r.get("otur", "min"))
	if kural == "orta":
		return o
	for q: Vector2 in ayak(String(r["parca"]), float(r.get("olcek", 1.0))):
		var w := bas * Vector3(q.x, 0.0, q.y)
		var y: float = h.call(p.x + w.x, p.y + w.z)
		o = maxf(o, y) if kural == "max" else minf(o, y)
	return o


## Parçanın yatay kutusunun köşeleri (yerel x, z)
static func ayak(parca: String, olcek := 1.0) -> Array:
	var e := Kit.ek(parca)
	if not e.has("alt"):
		return []
	var a: Array = e["alt"]
	var u: Array = e["ust"]
	return [Vector2(a[0], a[2]) * olcek, Vector2(u[0], a[2]) * olcek, Vector2(u[0], u[2]) * olcek, Vector2(a[0], u[2]) * olcek]


## dizim: [[kayıt, Transform3D]]; hücre hücre, parça ve kademe başına bir MultiMesh; carp "ekle" ise parça kutularından gövde
static func diz(kok: Node3D, dizim: Array, hucre := HUCRE) -> void:
	var h := {}                       # [parça, ince kademe, k2 hücresi] → {k1 hücresi → {k0 hücresi → [[xf, kayıt]]}}
	for d: Array in dizim:
		var r: Dictionary = d[0]
		var o: Vector3 = (d[1] as Transform3D).origin
		var ince := int(r.get("k", 0))
		var a := [r["parca"], ince, _h(o, hucre[2])]
		if not h.has(a):
			h[a] = {}
		var b := _h(o, hucre[1])
		if not h[a].has(b):
			h[a][b] = {}
		var c := _h(o, hucre[0])
		if not h[a][b].has(c):
			h[a][b][c] = []
		h[a][b][c].append(d)
	for a: Array in h:
		var kd := Kit.kademeler(a[0]).filter(func(k: int) -> bool: return k >= int(a[1]))
		if kd.is_empty():
			kd = [Kit.kademeler(a[0]).back()]
		var uz: Array = Kit.uzakliklar(a[0])
		var hepsi: Array = []
		for b in h[a]:
			for c in h[a][b]:
				hepsi.append_array(h[a][b][c])
		var ust: Node3D = null
		if 2 in kd:
			ust = _mm(kok, a[0], 2, hepsi, null, float(uz[1]) + _yaricap(hepsi) if kd.size() > 1 else 0.0, float(uz[2]) if uz.size() > 2 else 0.0)
		for b in h[a]:
			var orta: Array = []
			for c in h[a][b]:
				orta.append_array(h[a][b][c])
			var u1 := ust
			if 1 in kd:
				u1 = _mm(kok, a[0], 1, orta, ust, float(uz[0]) + _yaricap(orta) if 0 in kd else 0.0, 0.0 if ust != null else float(uz[2] if uz.size() > 2 else 0.0))
			if 0 in kd:
				for c in h[a][b]:
					_mm(kok, a[0], 0, h[a][b][c], u1, 0.0, 0.0)
	for d: Array in dizim:
		if String(d[0].get("carp", "yok")) == "ekle":
			_carp(kok, d[0], d[1])


static func _h(p: Vector3, b: float) -> Vector2i:
	return Vector2i(floori(p.x / b), floori(p.z / b))


## Hücredeki örneklerin merkezden en uzak kökü (kademe sınırı "en yakın yüze uzaklık" kalsın diye eklenir)
static func _yaricap(l: Array) -> float:
	var c := Vector3.ZERO
	for d: Array in l:
		c += (d[1] as Transform3D).origin
	c /= l.size()
	var o := 0.0
	for d: Array in l:
		var r := 0.0
		for q: Vector2 in ayak(String(d[0]["parca"]), float(d[0].get("olcek", 1.0))):
			r = maxf(r, q.length())
		o = maxf(o, c.distance_to((d[1] as Transform3D).origin) + r)
	return o


## bas: bu uzaklıktan yakında gizlenir (0 = hep), son: bu uzaklıktan sonra çizilmez (0 = hep)
static func _mm(kok: Node3D, parca: String, k: int, l: Array, ust: Node3D, bas: float, son: float) -> MultiMeshInstance3D:
	var c := Vector3.ZERO
	for d: Array in l:
		c += (d[1] as Transform3D).origin
	c /= l.size()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = Kit.ag(parca, k)
	mm.instance_count = l.size()
	var p11 := Kit.aile(parca) == "p11"
	for i in l.size():
		var x: Transform3D = l[i][1]
		mm.set_instance_transform(i, Transform3D(x.basis, x.origin - c))
		if p11:                                          # P11 kuralı: renk bez tonu × 0,5; özel veri rüzgâr evresi, kandil, şerit boyası, yıpranma
			var hh := float(hash(Vector2i(roundi(x.origin.x * 10.0), roundi(x.origin.z * 10.0))) % 997) / 997.0
			mm.set_instance_color(i, Color(0.5, 0.5, 0.5).lightened(hh * 0.12))
			mm.set_instance_custom_data(i, Color(hh, 1.0, 0.4 + 0.2 * float(int(hh * 13.0) % 3), 0.15 + 0.3 * hh))
			continue
		mm.set_instance_color(i, Color.WHITE)
		var sv: Color = l[i][0].get("siva", Color(0, 0, 0, 0))             # yalnız ev ağları okur (semt_kit.gd _ev_golgelendirici)
		mm.set_instance_custom_data(i, Color(float(l[i][0].get("ton", 0.0)), sv.r, sv.g, sv.b))
	var mi := MultiMeshInstance3D.new()
	mi.name = ("%s_k%d_%d" % [parca.replace("/", "_"), k, kok.get_child_count()]).validate_node_name()
	mi.multimesh = mm
	mi.position = c
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k == 0 and not bool(l[0][0].get("golgesiz", false)) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if bas > 0.0:
		mi.visibility_range_begin = bas
		mi.visibility_range_begin_margin = 4.0
	if son > 0.0:
		mi.visibility_range_end = son + _yaricap(l)
		mi.visibility_range_end_margin = 8.0
	for a: String in ["no_walk", "no_bake", "birlik_yok"]:
		mi.set_meta(a, true)
	mi.set_meta("semt", l[0][0]["semt"])
	kok.add_child(mi)
	if ust != null:
		mi.visibility_parent = mi.get_path_to(ust)
	return mi


## Kutular parçanın ek().carp alanından ([x, y, z, en, boy, derinlik, dönüş°], merkez); yoksa parça kutusu
static func _carp(kok: Node3D, r: Dictionary, xf: Transform3D) -> void:
	var e := Kit.ek(String(r["parca"]))
	var kutu: Array = e.get("carp", [])
	if e.get("carpsiz", false):                                          # teslimde "yok": yürünür zemin, ağ yığını
		return
	if kutu.is_empty() and Kit.aile(String(r["parca"])) == "bitki":      # ağaç: yalnız gövde; alçak ot kutusuz
		if float((e.get("ust", [0, 0, 0]) as Array)[1]) < 1.6:
			return
		kutu = [[0.0, 1.1, 0.0, 0.45, 2.2, 0.45, 0.0]]
	if kutu.is_empty() and e.has("alt"):
		var a := Vector3(e["alt"][0], maxf(0.0, e["alt"][1]), e["alt"][2])
		var u := Vector3(e["ust"][0], e["ust"][1], e["ust"][2])
		var m := (a + u) * 0.5
		kutu = [[m.x, m.y, m.z, u.x - a.x, u.y - a.y, u.z - a.z, 0.0]]
	if kutu.is_empty():
		return
	var ol := float(r.get("olcek", 1.0))
	var g := StaticBody3D.new()
	g.name = ("Carp_" + String(r["id"])).validate_node_name()
	g.transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
	g.set_meta("semt_carp", r["id"])
	for b: Array in kutu:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(b[3], b[4], b[5]) * ol
		cs.shape = bs
		cs.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(b[6]) if b.size() > 6 else 0.0)), Vector3(b[0], b[1], b[2]) * ol)
		g.add_child(cs)
	kok.add_child(g)
