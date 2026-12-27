class_name IstSurlar
extends RefCounted
## İstanbul, Nisan 1453: Theodosius kara surları (iç sur, peribolos, dış sur, parateikhion, hendek) ve kapıları.
##
## YEREL ÇERÇEVE (bütün öğelerde aynı): sur boyunca eksen = yerel +x; dış yüz (ova, hendek) = +z; şehir = -z.
## z = 0 iç surun kalınlığının ortası; zemin y = 0. `yon_derece` = yerel +x ekseninin kuzeyden saat yönü açısıdır
## (sur güneyden kuzeye gidiyorsa +x güneye bakar; dış yüz batıya düşer). Şehir kurucusu host'u bu açıyla döndürür.
## Kesit (k = 1, metre): şehir tarafı → iç sur 5 kalın / 12 yüksek, kuleler 9 × 6 çıkıntı / 19 → peribolos 15 → dış sur
## 2,5 kalın / 8,5 yüksek, kuleler 4,5 × 4 / 13 → parateikhion terası 10 + alçak sur → hendek 20 geniş / 6 derin.
## Kapılar kendi dosyalarında (IstSurlarKapi); Nisan 1453 izleri IstSurlarAyrinti'da.
##
## ÖLÇEK: k yalnız kütleyi ölçekler. İnsan ölçüsü sabit: kapı ≥ 2,3 m, basamak ≤ 0,28 m, korkuluk 1,2 m, yürüme yolu
## ≥ 1,7 m. Bu yüzden k küçükken kalınlıklar ve sur boyu alt sınırlara oturur (dims()).

const C_STONE := Color("cdbd9e")
const C_BRICK := Color("96503a")
const C_MARBLE := Color("e6dfcf")
const C_WOOD := Color("7a5634")
const C_TILE := Color("b4532f")
const C_ROOF := Color("5c4840")          # SUR-4: kule çatısı soluk eski kiremit (doygun turuncu değil)
const C_EARTH := Color("7a6a4c")
const C_GRASS := Color("6a7b3c")
const ZEMIN := preload("res://scripts/world/ist/sur_zemin.gd")
const KULE := preload("res://scripts/world/ist/sur_kule.gd")
const OTURTMA := preload("res://scripts/world/ist/sur_oturtma.gd")
const OTAG := preload("res://scripts/world/ist/sur_oturtma_ag.gd")
const SurKit := preload("res://scripts/world/ist/sur_kit.gd")
const C_DARK := Color("1c1814")

const PARAPET_H := 1.2
const PARAPET_T := 0.45
const STEP_RISE := 0.26
const SPAN_NAME := "IstSurlar"
## lod 0'da durağan görsel parçalar tek ağda birleştirilir (çizim çağrısı azalır). Denetim kapatır (kütle kutusu bakar).
static var bake := true
## Kurulum penceresi (ŞEHİR-3, zaman dilimi): yalnız ortası x ∈ [pencere.x, pencere.y) olan parçalar kurulur. Şehir
## kurucusu uzun dilimin yakın katmanını pencere pencere ayrı karelerde kurar (tek iş ≤ 6 ms). Varsayılan: hepsi.
static var pencere := Vector2(-1e9, 1e9)
## SUR-5: true iken _s yalnız çarpışma kutusu kurar (görünen ağ başka yerde)
static var carp_only := false
## SUR-5 (D): gedik eni (m) ve kurulan gediklerin dünya konumları (süreklilik ölçütü "belgeli gedik" sayar)
const GEDIK_W := 8.0
## SUR-OYUN: poterna (dış surun küçük kapısı) boşluğu; yalnız o["poterna"] verilince oyulur
const POTERNA_W := 1.4
const POTERNA_H := 2.3
static var gedik_dunya: Array = []
## G26c SUR KİTİ (SurKit; docs/_kanit_sur26c/olcum.md): G26 pilotu (eski `*2` dilim/kule kabuğu: asılı mazgal, dendansız perde,
## eğik levha kule, havada sandık, iki renk) kaldırıldı. Kara surlarının kule yuvaları yeni kitle sınanır (kule tipi kurucunun
## formülünden: iç [0,1,0,2], büyük kapı kulesi, dış kare/U): model ancak ölçü (±%10) ve yol şartı (iç kulede sur yolu
## kapısı 12,03 m ve terasın tamamı yürünür: korkuluk gövdenin dışında konsollu; dış kulede teras ağzı) tutarsa kurulur;
## bugünkü paketteki modellerin hiçbiri tutmuyor → hepsi prosedürel, SurKit.kalan'a yazılır (bayrak açıkken). Gövde
## panelleri (`sur_*_panel4`) ölçüde değil (KARARLARIM 1): prosedürel. k ≠ 1'de kit sınanmaz (DÜZELTME 3).
const GM_KESIM := "kara"
## tur 0 kare, 1 sekizgen, 2 altıgen (paket notu: altıgen yuvaya sekizgen oturtulmuş model; altıgen model %28 bozuluyordu)
const GM_IC := ["sur_ic_kule_kare3k", "sur_ic_kule_sekiz4k", "sur_ic_kule_sekiz4k"]
const GM_DIS := ["sur_dis_kule3", "sur_dis_kule_yarim4"]


## Kara kulesi yuvası: model kurulabiliyorsa yuva sözlüğü (SurKit.kule_yuva), yoksa {} (prosedürel kalır)
static func _kit_ic(d: Dictionary, tw: Dictionary, tur: int, buyuk: bool) -> Dictionary:
	if not SurKit.acik(GM_KESIM) or not is_equal_approx(float(d["k"]), 1.0):
		return {}
	var T: float = d["T"]
	var ad: String = "sur_kapi_kulesi4" if buyuk else GM_IC[clampi(tur, 0, 2)]
	var x := float(tw["x"])
	var w := float(tw["w"])
	return SurKit.kule_yuva(GM_KESIM, "ic_buyuk" if buyuk else "ic_%d" % tur, ad, x - w * 0.5, x + w * 0.5, -T * 0.5 - 0.15, T * 0.5 + float(tw["p"]),
		float(d["HT"]), -1.0, "yan_kapi_12+teras_dis" if not buyuk else "yan_kapi_12+teras_dis+zemin_dolu")


static func _kit_dis(d: Dictionary, cx: float, tur: int) -> Dictionary:
	if not SurKit.acik(GM_KESIM) or not is_equal_approx(float(d["k"]), 1.0):
		return {}
	return SurKit.kule_yuva(GM_KESIM, "dis_%d" % tur, GM_DIS[clampi(tur, 0, 1)], cx - float(d["OTW"]) * 0.5, cx + float(d["OTW"]) * 0.5,
		float(d["zo0"]), float(d["zo1"]) + float(d["OTP"]), float(d["OTH"]), float(d.get("dis_dy", 0.0)) - 2.0, "teras_agiz_x")

static func _ic(x: float) -> bool:
	return x >= pencere.x and x < pencere.y


# ------------------------------------------------------------------ ölçüler

static func dims(k: float) -> Dictionary:
	var d := {}
	d["k"] = k
	d["T"] = maxf(5.0 * k, 3.0)             # iç sur kalınlığı
	d["OH"] = maxf(8.5 * k, 3.6)            # dış sur yüksekliği
	d["HW"] = maxf(12.0 * k, d["OH"] + 2.4) # iç sur yüksekliği
	d["TW"] = maxf(9.0 * k, 4.4)            # iç kule eni
	d["TP"] = maxf(6.0 * k, 3.0)            # iç kule çıkıntısı
	d["HT"] = maxf(19.0 * k, d["HW"] + 3.4) # iç kule tepesi
	d["PW"] = maxf(15.0 * k, 6.8)           # peribolos eni
	d["OT"] = maxf(2.5 * k, 2.6)            # dış sur kalınlığı
	d["OTW"] = maxf(4.5 * k, 3.2)
	d["OTP"] = maxf(4.0 * k, 2.0)
	d["OTH"] = d["OH"] + maxf(4.5 * k, 1.6)
	d["PTW"] = maxf(10.0 * k, 6.0)          # dış surdan hendek ağzına teras
	d["MW"] = maxf(20.0 * k, 7.0)           # hendek eni
	d["MD"] = maxf(6.0 * k, 3.0)            # hendek derinliği
	d["S"] = maxf(55.0 * k, 22.0)           # kule aralığı
	d["zi0"] = -d["T"] * 0.5
	d["zi1"] = d["T"] * 0.5
	d["zo0"] = d["zi1"] + d["PW"]
	d["zo1"] = d["zo0"] + d["OT"]
	d["zm0"] = d["zo1"] + d["PTW"]
	d["zm1"] = d["zm0"] + d["MW"]
	return d


## Hendeğin kapladığı alan (yerel): şehir zemini bu şeridi oymalıdır. [z0, z1] ve derinlik.
static func moat_strip(k: float) -> Dictionary:
	var d := dims(k)
	return {"z0": d["zm0"] - 0.9, "z1": d["zm1"] + 0.9, "derinlik": d["MD"]}


# ------------------------------------------------------------------ yerleşim (build, perches ve climbs ortak)

static func _layout(L: float, k: float, seed: int, o: Dictionary) -> Dictionary:
	var d := dims(k)
	# G23 (seçmeli; yalnız eski dünyanın düz hattı verir): teras ve hendek eni. Verilmezse ölçüler aynı.
	if o.has("ptw") or o.has("mw"):
		d["PTW"] = float(o.get("ptw", d["PTW"]))
		d["MW"] = float(o.get("mw", d["MW"]))
		d["zm0"] = d["zo1"] + d["PTW"]
		d["zm1"] = d["zm0"] + d["MW"]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var S: float = d["S"]
	var n := maxi(2, roundi(L / S))
	var step := L / n
	var gw: float = o.get("gw", 0.0)
	var bw: float = d["TW"] * float(o.get("bigw", 1.3))
	var bp: float = d["TP"] * float(o.get("bigp", 1.2))
	var gx := gw * 0.5 + bw * 0.5 + 0.9
	var itx: Array = []
	for i in n:
		var x := -L * 0.5 + step * (i + 0.5) + rng.randf_range(-0.08, 0.08) * step
		if gw > 0.0 and absf(x) < gx + step * 0.45:
			continue
		itx.append({"x": x, "w": d["TW"], "p": d["TP"]})
	if gw > 0.0:
		itx.append({"x": -gx, "w": bw, "p": bp})
		itx.append({"x": gx, "w": bw, "p": bp})
	itx.sort_custom(func(a, b): return a["x"] < b["x"])
	var otx: Array = []
	for i in range(itx.size() - 1):
		var xm: float = 0.5 * (float(itx[i]["x"]) + float(itx[i + 1]["x"]))
		if gw > 0.0 and absf(xm) < gx + float(d["OTW"]):
			continue
		otx.append(xm)
	var lay := {"d": d, "L": L, "itx": itx, "otx": otx, "gw": gw, "gx": gx, "rng_seed": seed}
	# Şehir tarafı iç merdiven: kapıyı içermeyen ilk boşluk
	var HW: float = d["HW"]
	var n_in := ceili(HW / STEP_RISE)
	lay["in_n"] = n_in
	for i in range(itx.size() - 1):
		var a: float = float(itx[i]["x"]) + float(itx[i]["w"]) * 0.5 + 1.0
		var b: float = float(itx[i + 1]["x"]) - float(itx[i + 1]["w"]) * 0.5 - 3.0
		if gw > 0.0 and a < 0.0 and b > 0.0:
			continue
		if b - a < n_in * 0.28:
			continue
		var tread := clampf((b - a) / n_in, 0.28, 0.42)
		lay["in_x0"] = a
		lay["in_tread"] = tread
		lay["in_x1"] = a + tread * n_in
		break
	# Peribolostan dış sur üstüne merdiven: iki dış kule arasının ortasında biter
	var OH: float = d["OH"]
	var n_out := ceili(OH / STEP_RISE)
	lay["out_n"] = n_out
	var ban: float = gw * 0.5 + 1.8 if gw > 0.0 else -1.0
	for i in range(otx.size() - 1):
		var xe: float = 0.5 * (float(otx[i]) + float(otx[i + 1]))
		var xs: float = xe - 0.42 * n_out
		if gw > 0.0 and xs < ban and xe + 1.0 > -ban:
			continue
		lay["out_x1"] = xe
		lay["out_x0"] = xs
		lay["out_tread"] = 0.42
		break
	if not lay.has("out_x1") and otx.size() > 0:
		var xe2: float = float(otx[otx.size() - 1]) + float(d["OTW"]) * 0.5 + ceili(float(d["OTH"] - d["OH"]) / STEP_RISE) * 0.42 + 2.5
		lay["out_x1"] = xe2
		lay["out_x0"] = xe2 - 0.42 * n_out
		lay["out_tread"] = 0.42
	# Hendek rampaları: yakın yaka (+x'e yükselir) ve uzak yaka (-x'e yükselir)
	var MD: float = d["MD"]
	lay["ramp_len"] = MD / 0.36
	lay["ramp_a_x"] = -L * 0.32 + (L * 0.0)
	lay["ramp_b_x"] = L * 0.32
	if o.get("rampa_sig", false):          # yeni şehrin dilimleri; bölüm setleri sözleşmedeki ölçüyle kalır
		lay.merge(rampa_yer(L, MD), true)
	return lay


## Yeni şehirde hendek rampası: dilime sığan kısa rampa (31°), ayağı uçtaki dolu bölmeden 2 m içeride; arazi çarpışması
## buna göre oyulur (IstSurOturtma.kur). Uzun rampanın ayağı bölmenin içine ya da dilimin dışına düşüyor, hendeğe inen çıkamıyordu.
static func rampa_yer(L: float, MD: float) -> Dictionary:
	var rl := MD / 0.6
	var x := minf(L * 0.32, L * 0.5 - rl - 5.0)
	return {"ramp_len": rl, "ramp_a_x": -x, "ramp_b_x": x, "ramp_z": 1.8, "ramp_w": 3.6}


# ------------------------------------------------------------------ küçük yardımcılar

static func _s(p: Node3D, lo: Vector3, hi: Vector3, col: Color, pat := "ashlar", lod := 0, nc := false) -> Node3D:
	var size := hi - lo
	if size.x < 0.001 or size.y < 0.001 or size.z < 0.001 or not _ic((lo.x + hi.x) * 0.5):
		return null
	var pos := (lo + hi) * 0.5
	if carp_only:
		# SUR-5: yalnız çarpışma (görünen ağ ayrı kurulur: hendek kesiti, yıkık korkuluk)
		if lod >= 2:
			return null
		var body := StaticBody3D.new()
		body.position = pos
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		if nc:
			body.set_meta("no_climb", true)
		_adim(body, pat)
		p.add_child(body)
		return body
	if lod <= 1:
		var b := Props.solid(p, size, pos, Color.WHITE)
		Props.set_pattern(b, col, pat)
		if nc:
			b.set_meta("no_climb", true)
		_adim(b, pat)
		return b
	var m := Props.box(p, size, pos, col)
	m.material_override = Props.mat(col, 0.0, false, "ashlar_far" if pat == "ashlar" else pat)
	return m


## Adım sesi: levhanın görünen ağı birleştirilip katısından ayrılıyor, desen oradan okunamıyordu (peribolos ve dış set taş çalıyordu)
static func _adim(b: Node3D, pat: String) -> void:
	if pat in ["dirt", "wood"]:
		b.set_meta("adim", "soft" if pat == "dirt" else "wood")


## Yalnız görünen (çarpışmasız) ince ayrıntı
static func _d(p: Node3D, lo: Vector3, hi: Vector3, col: Color, pat := "") -> MeshInstance3D:
	var size := hi - lo
	if size.x < 0.001 or size.y < 0.001 or size.z < 0.001 or not _ic((lo.x + hi.x) * 0.5):
		return null
	var m := Props.box(p, size, (lo + hi) * 0.5, col)
	if pat != "":
		m.material_override = Props.mat(col, 0.0, false, pat)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## Köşegen kama (yükselen eğim, katı). Taban merkezi `base`, +x yönünde (yaw ile döner) `rise` kadar yükselir.
static func _wedge(p: Node3D, base: Vector3, length: float, rise: float, width: float, yaw_deg: float, col: Color, pat := "ashlar") -> MeshInstance3D:
	if not _ic(base.x):
		return null
	var pm := PrismMesh.new()
	pm.left_to_right = 1.0
	pm.size = Vector3(length, rise, width)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = Props.mat(col, 0.0, false, pat)
	mi.position = base + Vector3(0, rise * 0.5, 0)
	mi.rotation_degrees = Vector3(0, yaw_deg, 0)
	p.add_child(mi)
	Props.make_solid(mi)
	return mi


## x boyunca merdiven: a = ilk basamağın başlangıç noktası (zemin y), yön dir (+1/-1), her basamak tread uzun.
## Dolgu kama + üstte basamak blokları (görünüm). zc = z ortası, w = genişlik. Son basamağın üstü = y0 + rise.
static func _stairs_x(p: Node3D, x0: float, dir: float, zc: float, w: float, y0: float, rise: float, n: int, tread: float, col: Color, lod := 0) -> void:
	if n <= 0:
		return
	var h := rise / n
	var length := tread * n
	var cx := x0 + dir * length * 0.5
	if lod <= 1:
		var yaw := 0.0 if dir > 0.0 else 180.0
		_wedge(p, Vector3(cx, y0, zc), length - 0.02, rise - 0.02, w - 0.04, yaw, col.darkened(0.12))
	for i in n:
		var top := y0 + h * (i + 1)
		var xa := x0 + dir * tread * i
		var xb := x0 + dir * tread * (i + 1)
		var lo := Vector3(minf(xa, xb), top - h, zc - w * 0.5)
		var hi := Vector3(maxf(xa, xb), top, zc + w * 0.5)
		_s(p, lo, hi, col.darkened(0.2) if lod <= 1 else col, "flagstone", lod)
	if lod <= 1 and not carp_only and _ic(cx):
		_basamak_taslari(p, x0, dir, zc, w, y0, h, n, tread, col)


## Basamak taşları (yalnız görünüm, tek ağ): her basamağın üstünde alna 4 cm taşan aşınmış taş. Altındaki rıht koyu kalır;
## önden bakınca merdiven düz sarı levha gibi okunuyordu.
static func _basamak_taslari(p: Node3D, x0: float, dir: float, zc: float, w: float, y0: float, h: float, n: int, tread: float, col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var ust := y0 + h * (i + 1) + 0.004
		var on := x0 + dir * (tread * i - 0.04)
		var arka := x0 + dir * (tread * (i + 1) + 0.01)
		var zb := 6
		for j in zb:
			var za := zc - w * 0.5 - 0.02 + (w + 0.04) * j / zb
			var zz := zc - w * 0.5 - 0.02 + (w + 0.04) * (j + 1) / zb
			# ayak ortada aşındırır: alın ortada geri ve aşağıda
			var a1 := 0.022 * sin(PI * float(j) / zb) + 0.006 * sin(i * 5.1 + j * 2.3)
			var a2 := 0.022 * sin(PI * float(j + 1) / zb) + 0.006 * sin(i * 5.1 + (j + 1) * 2.3)
			var u1 := Vector3(on + dir * a1, ust - maxf(a1, 0.0) * 0.5, za)
			var u2 := Vector3(on + dir * a2, ust - maxf(a2, 0.0) * 0.5, zz)
			var b1 := Vector3(arka, ust, za)
			var b2 := Vector3(arka, ust, zz)
			var d1 := Vector3(on + dir * (a1 + 0.008), ust - 0.062, za)
			var d2 := Vector3(on + dir * (a2 + 0.008), ust - 0.062, zz)
			_dort(st, u1, u2, b2, b1, Vector3.UP)
			_dort(st, d1, d2, u2, u1, Vector3(-dir, 0.12, 0).normalized())
			_dort(st, d1 + Vector3(dir * 0.05, 0, 0), d2 + Vector3(dir * 0.05, 0, 0), d2, d1, Vector3.DOWN)
		for s: float in [-1.0, 1.0]:
			var z := zc + s * (w * 0.5 + 0.02)
			_dort(st, Vector3(on, ust - 0.062, z), Vector3(arka, ust - 0.062, z), Vector3(arka, ust, z), Vector3(on, ust, z), Vector3(0, 0, s))
	var mi := MeshInstance3D.new()
	mi.name = "Basamak_Taslari"
	mi.mesh = st.commit()
	mi.material_override = Props.mat(col.darkened(0.1), 0.0, false, "flagstone")
	p.add_child(mi)


## Dörtgen: köşe sırası ne olursa olsun yüzü n yönüne bakar
static func _dort(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	var ters := (b - a).cross(c - a).dot(n) > 0.0      # Godot ön yüzü saat yönü
	for q: Vector3 in ([a, c, b, a, d, c] if ters else [a, b, c, a, c, d]):
		st.set_normal(n)
		st.add_vertex(q)


static func _segs(x0: float, x1: float, cut: Array) -> Array:
	## [x0,x1] aralığından cut ([[a,b], …]) aralıklarını çıkarır
	var segs: Array = [[x0, x1]]
	for c in cut:
		var ca: float = c[0]
		var cb: float = c[1]
		var out: Array = []
		for s in segs:
			var sa: float = s[0]
			var sb: float = s[1]
			if cb <= sa or ca >= sb:
				out.append(s)
				continue
			if ca > sa:
				out.append([sa, ca])
			if cb < sb:
				out.append([cb, sb])
		segs = out
	return segs


## Korkuluk: katı alçak duvar + (lod 0) üstünde mazgal çıkıntıları (MultiMesh listesine)
static func _parapet_x(p: Node3D, x0: float, x1: float, z: float, y: float, col: Color, lod: int, mer: Array) -> void:
	if x1 - x0 < 0.3:
		return
	# SUR-5: üst çizgi cetvel değil: uzun kesimlerde yer yer YIKIK korkuluk (görünen alçalmış, üstünde düşmüş taşlar;
	# çarpışma tam boy kalır: sur üstü yürüyüşte düşme olmasın)
	var yik := Vector2(1e9, -1e9)
	# TUR-11: korkuluk ince taş örgü (sur_doku: köşe alfası 0,9 → 0,2 m sıra, tuğla hatılsız). Göz hizasındaki tuğla hatılı
	# 0,4–0,9 m'den iri şerit okunuyordu (Bölüm 25 an_01); çarpışma ve ölçü aynı
	var kc := Color(col.r, col.g, col.b, 0.9) if lod == 0 else col
	if lod == 0 and x1 - x0 > 14.0:
		var hh := fposmod(sin(x0 * 0.731 + z * 2.17 + y * 0.37) * 4373.17, 1.0)
		if hh < 0.45:
			var xc := lerpf(x0 + 4.0, x1 - 4.0, fposmod(hh * 7.31, 1.0))
			var yw := 2.0 + hh * 4.0
			yik = Vector2(xc - yw, xc + yw)
	if yik.x < yik.y:
		for sg in _segs(x0, x1, [[yik.x, yik.y]]):
			_s(p, Vector3(sg[0], y, z - PARAPET_T * 0.5), Vector3(sg[1], y + PARAPET_H, z + PARAPET_T * 0.5), kc, "ashlar", lod)
		carp_only = true
		_s(p, Vector3(yik.x, y, z - PARAPET_T * 0.5), Vector3(yik.y, y + PARAPET_H, z + PARAPET_T * 0.5), col, "ashlar", lod)
		carp_only = false
		if _ic((yik.x + yik.y) * 0.5):
			var ag = KULE.Ag.new()
			var rng := RandomNumberGenerator.new()
			rng.seed = int(absf(yik.x * 13.0 + z * 7.0))
			# kırık profil: dört basamaklı alçak kalıntı
			var n := 4
			for i in n:
				var xa := lerpf(yik.x, yik.y, float(i) / n)
				var xb := lerpf(yik.x, yik.y, float(i + 1) / n)
				var hk := PARAPET_H * (0.2 + 0.5 * absf(float(i) - 1.5) / 1.5) + rng.randf_range(-0.08, 0.1)
				ag.kutu(Vector3((xa + xb) * 0.5, y, z - PARAPET_T * 0.5), Vector3.RIGHT, Vector3.BACK, xb - xa, hk, PARAPET_T)
			for i in 5:
				KULE._moloz_tas(ag, Vector3(rng.randf_range(yik.x, yik.y), y, z + rng.randf_range(-0.9, 0.3)), rng)
			ag.mesh_ekle(p, KULE._tas_mat(col, 0), "YikikKorkuluk")
	else:
		_s(p, Vector3(x0, y, z - PARAPET_T * 0.5), Vector3(x1, y + PARAPET_H, z + PARAPET_T * 0.5), kc, "ashlar", lod)
	if lod == 0:
		# dişler insan boyunda (SUR-4: 1,0 m en, korkulukla 1,8 m; 1,8 m arayla); bin yıllık surda yer yer eksik diş
		var m := floori((x1 - x0) / 1.8)
		var off := ((x1 - x0) - m * 1.8) * 0.5
		for i in m:
			var xx := x0 + off + 0.9 + i * 1.8
			if absf(fposmod(xx * 0.37 + z * 1.3, 11.0)) < 0.8 or (xx > yik.x - 0.6 and xx < yik.y + 0.6):
				continue
			mer.append(Transform3D(Basis.from_scale(Vector3(1.0, 0.6, PARAPET_T)), Vector3(xx, y + PARAPET_H + 0.3, z)))


static func _parapet_z(p: Node3D, z0: float, z1: float, x: float, y: float, col: Color, lod: int, mer: Array) -> void:
	if z1 - z0 < 0.3:
		return
	_s(p, Vector3(x - PARAPET_T * 0.5, y, z0), Vector3(x + PARAPET_T * 0.5, y + PARAPET_H, z1), Color(col.r, col.g, col.b, 0.9) if lod == 0 else col, "ashlar", lod)
	if lod == 0:
		var m := floori((z1 - z0) / 1.8)
		var off := ((z1 - z0) - m * 1.8) * 0.5
		for i in m:
			mer.append(Transform3D(Basis.from_scale(Vector3(PARAPET_T, 0.6, 1.0)), Vector3(x, y + PARAPET_H + 0.3, z0 + off + 0.9 + i * 1.8)))


## Tepe çevresi korkuluğu; gap_x: x kenarlarında ortada bırakılan geçit (merdivenin indiği yer) [genişlik] ya da 0
static func _roof_ring(p: Node3D, x0: float, x1: float, z0: float, z1: float, y: float, col: Color, lod: int, mer: Array, gap := 0.0, gz := -1e9) -> void:
	var t := PARAPET_T * 0.5
	_parapet_x(p, x0, x1, z0 + t, y, col, lod, mer)
	_parapet_x(p, x0, x1, z1 - t, y, col, lod, mer)
	var zm := (z0 + z1) * 0.5 if gz < -1e8 else gz
	if gap > 0.0:
		_parapet_z(p, z0 + PARAPET_T, zm - gap * 0.5, x0 + t, y, col, lod, mer)
		_parapet_z(p, zm + gap * 0.5, z1 - PARAPET_T, x0 + t, y, col, lod, mer)
		_parapet_z(p, z0 + PARAPET_T, zm - gap * 0.5, x1 - t, y, col, lod, mer)
		_parapet_z(p, zm + gap * 0.5, z1 - PARAPET_T, x1 - t, y, col, lod, mer)
	else:
		_parapet_z(p, z0 + PARAPET_T, z1 - PARAPET_T, x0 + t, y, col, lod, mer)
		_parapet_z(p, z0 + PARAPET_T, z1 - PARAPET_T, x1 - t, y, col, lod, mer)


# ------------------------------------------------------------------ kuleler

static func _inner_tower(p: Node3D, d: Dictionary, tw: Dictionary, lod: int, _mer: Array, o: Dictionary, sira := 0) -> void:
	## SUR-5: kule artık kutu değil (KULE: plan çokgeni + profil; dönüşümlü kare / sekizgen / altıgen)
	var cx: float = tw["x"]
	if not _ic(cx):
		return
	var T: float = d["T"]
	var kid := int(absf(cx * 7.31 + float(o.get("tohum_k", 0)))) % 7
	var buyuk := float(tw["w"]) > float(d["TW"]) * 1.05
	var tur: int = [0, 1, 0, 2][(sira + int(o.get("tohum_k", 0))) % 4]
	if buyuk:
		tur = 1 if bool(o.get("mermer", false)) == false and String(o.get("ad", "")) in ["AzizRomanos", "Kharisios"] else 0
	if o.has("_kuleler"):
		(o["_kuleler"] as Array).append([KULE.plan_ic(cx, float(tw["w"]), -T * 0.5 - 0.15, T * 0.5 + float(tw["p"]), tur), 0.0, T * 0.5, 1.0])
	# G26c: kit yuvası (uyan model yoksa {}: prosedürel görünüş). Uyarsa görünen ağ modelden, çarpışma KULE'nin (_carp_*)
	var yv := _kit_ic(d, tw, tur, buyuk) if lod <= 1 else {}
	KULE.SurKuleGizle.acik = not yv.is_empty()
	KULE.ic_kule(p, {
		"cx": cx, "w": float(tw["w"]), "zb": -T * 0.5 - 0.15, "zf": T * 0.5 + float(tw["p"]), "zi1": T * 0.5,
		"yf": float(d["HW"]) + 0.03, "HT": float(d["HT"]), "yc": float(d["HT"]) - 0.5, "tur": tur,
		"tohum": int(absf(cx * 13.7)) + sira * 31, "hasar": float(o.get("hasar", 1.0)),
		"cati": kid == 1, "yazit": kid == 3 or kid == 6, "tas": o.get("tas", C_STONE),
	}, lod)
	KULE.SurKuleGizle.acik = false
	if not yv.is_empty():
		SurKit.kur(p, "sur_kapi_kulesi4" if buyuk else GM_IC[clampi(tur, 0, 2)], yv, lod)


static func _outer_tower(p: Node3D, d: Dictionary, cx: float, lod: int, _mer: Array, o: Dictionary, sira := 0) -> void:
	if not _ic(cx):
		return
	var zo0: float = d["zo0"]
	var zo1: float = d["zo1"]
	if o.has("_kuleler"):
		(o["_kuleler"] as Array).append([KULE.plan_dis(cx, float(d["OTW"]), zo0, zo1 + float(d["OTP"]), (sira + int(absf(cx))) % 2, 7), float(d.get("dis_dy", 0.0)), zo1, 1.0])
	var yv := _kit_dis(d, cx, (sira + int(absf(cx))) % 2) if lod <= 1 else {}
	KULE.SurKuleGizle.acik = not yv.is_empty()
	KULE.dis_kule(p, {
		"cx": cx, "w": float(d["OTW"]), "z0": zo0, "zf": zo1 + float(d["OTP"]), "y0": float(d.get("dis_dy", 0.0)) - 2.0,
		"OH": float(d["OH"]), "OTH": float(d["OTH"]), "tur": (sira + int(absf(cx))) % 2, "tohum": int(absf(cx * 11.3)) + sira * 17,
		"hasar": float(o.get("hasar", 1.0)), "tas": (o.get("tas", C_STONE) as Color).darkened(0.04),
		"gap_z": (zo0 + zo1) * 0.5, "gap_w": 1.8,
	}, lod)
	KULE.SurKuleGizle.acik = false
	if not yv.is_empty():
		SurKit.kur(p, GM_DIS[(sira + int(absf(cx))) % 2], yv, lod)


# ------------------------------------------------------------------ sur dilimi

## Düğümün dünya dönüşümü: ağaçtaysa global; değilse (uzak katman ağaç dışında kurulur) IstSehir'in verdiği dönüşüm ×
## üst düğümlerin yerel dönüşümü. [var mı, Transform3D]
static func _dunya_xf(n: Node3D) -> Array:
	if n.is_inside_tree():
		return [true, n.global_transform]
	if not ZEMIN.xf_var:
		return [false, Transform3D()]
	var acc := n.transform
	var q := n.get_parent()
	while q is Node3D:
		acc = (q as Node3D).transform * acc
		q = q.get_parent()
	return [true, ZEMIN.xf_dunya * acc]


## Şehirdeki dilimin dünya dönüşümü: [var mı, dönüşüm] (kesim sahnelerinde IstGeo'nun yüksekliği geçersizdir: yok)
static func _temel_xf(host: Node3D, root: Node3D) -> Array:
	return _dunya_xf(root) if IstSehir.v2 and not _kesimde(host) else [false, Transform3D()]


## x0…x1 × z0…z1 ayak izinde arazi tabanın `esik` m'sinden aşağıdaysa altına araziye inen taş temel (en çok 8 m'lik parçalar)
static func _alt_temel(p: Node3D, xw: Array, x0: float, x1: float, z0: float, z1: float, esik: float, col: Color, lod: int) -> void:
	if not xw[0] or lod >= 2:
		return
	var xf: Transform3D = xw[1]
	var n := maxi(1, ceili((x1 - x0) / 8.0))
	for i in n:
		var a := lerpf(x0, x1, float(i) / n)
		var b := lerpf(x0, x1, float(i + 1) / n)
		var alt := 0.0
		for t: float in [0.0, 0.5, 1.0]:
			for z: float in [z0, (z0 + z1) * 0.5, z1]:
				var w := xf * Vector3(lerpf(a, b, t), 0.0, z)
				alt = minf(alt, IstGeo.h(w.x, w.z) - w.y)
		if alt < esik:
			_s(p, Vector3(a, maxf(alt, -16.0) - 0.6, z0), Vector3(b, -0.03, z1), col, "ashlar", lod, true)


## Dış bölgenin (hendek kuşağı) kademesi: hendeğin dış yakasında arazi dilim tabanından ne kadar aşağıda (ortanca;
## 0 … −14 m; 1,5 m'den azsa 0). xf: dilim kökünün dünya dönüşümü.
static func dis_dy(xf: Transform3D, L: float, k: float) -> float:
	# OTURTMA: kuşak arazisi düzlenmeden önce ölçülüp kaydedilen kademe (düzlenmiş araziden yeniden ölçülmez: tek kaynak)
	var kd := OTURTMA.dy_bul(xf.origin)
	if not is_nan(kd):
		return kd
	var d := dims(k)
	var hs: Array = []
	for t: float in [-0.35, 0.0, 0.35]:
		for zz: float in [float(d["zm0"]) + 4.0, float(d["zm1"]) + 3.0, float(d["zm1"]) + 9.0]:
			var w := xf * Vector3(L * t, 0.0, zz)
			hs.append(IstGeo.h(w.x, w.z) - w.y)
	hs.sort()
	var med := float(hs[hs.size() / 2])
	if med > -1.5:
		return 0.0
	return clampf(med + 0.6, -14.0, 0.0)

static func _run(host: Node3D, L: float, k: float, lod: int, seed: int, o: Dictionary) -> Node3D:
	# TUR-7: kesim sahnesinde (SurOyun.kur kökü altında) şehirle AYNI görünüş (v2 hendek/zemin dili). Yalnız görünen ağ
	# değişir (sur_zemin.gd'nin v2 dalları); çarpışma aynı.
	var eski_v2 := IstSehir.v2
	if _kesimde(host):
		IstSehir.v2 = true
	var r := _run_ic(host, L, k, lod, seed, o)
	IstSehir.v2 = eski_v2
	if _kesimde(host) and r != null:
		# TUR-8: bölüm setinde (SurSetSahne) de sur taşı gölgelendiricisi: kesim yalnız gösterim sahnesinde
		# (sur_oyun_demo) uygula'dan geçiyordu, Bölüm 20'de sur eski "ashlar" dokusuyla çiziliyordu (iki ressam)
		load("res://scripts/world/ist/sur_doku.gd").uygula(r, 0)
		_levha_zemin_v2(r)
	return r


## TUR-11 (taşıma 5 §3a, Bölüm 21 an_01 "Grant'in altında gri düz dörtgen"): eteklerin örtmediği peribolos zemini pişmiş
## "dirt" desenli levhaydı (Props deseni: gece düz gri, kenarı eteğin cetvel kenarı). Kesimde "dirt" desenli levhalar eteklerle
## AYNI zemin malzemesine (zemin_v2: ot/toprak/çakıl öbekleri, dünya uzayında) geçer; köşe rengi (toprak ipucu) korunur.
## Ölçü, çarpışma aynı.
static func _levha_zemin_v2(r: Node) -> void:
	var dirt: Texture2D = Props.mat(Color.WHITE, 0.0, false, "dirt").albedo_texture
	var em: Material = OTAG.etek_malzeme()
	for c in r.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var m := mi.material_override as StandardMaterial3D
		if m != null and m.albedo_texture == dirt and m.vertex_color_use_as_albedo:
			mi.material_override = em


static func _kesimde(n: Node) -> bool:
	var q := n
	while q != null:
		if String(q.name).begins_with("SurOyun_"):
			return true
		q = q.get_parent()
	return false


## Şehir önündeki dikiş arkalığının üstü. Bölümün kendi döşemesi olan yerde (hub, 8y) SurHub.kur alçaltır: levha döşemeyle
## aynı düzlemde titriyor (12b, 10h: kapı önünde çizgi çizgi zemin), 8y'de kenarı yerde bej çizgi oluyordu.
static var sehir_alt := -0.12

static func _run_ic(host: Node3D, L: float, k: float, lod: int, seed: int, o: Dictionary) -> Node3D:
	var lay := _layout(L, k, seed, o)
	var d: Dictionary = lay["d"]
	var root := Node3D.new()
	root.name = String(o.get("ad", "IstSurlar"))
	host.add_child(root)
	var T: float = d["T"]
	var HW: float = d["HW"]
	var OH: float = d["OH"]
	var OT: float = d["OT"]
	var zi0: float = d["zi0"]
	var zi1: float = d["zi1"]
	var zo0: float = d["zo0"]
	var zo1: float = d["zo1"]
	var zm0: float = d["zm0"]
	var zm1: float = d["zm1"]
	var MD: float = d["MD"]
	var PTW: float = d["PTW"]
	var gw: float = lay["gw"]
	var gh: float = minf(float(o.get("gh", 3.6)), OH - 1.0)
	o = o.duplicate()
	o["gh"] = gh
	o["_kuleler"] = []
	var closed: bool = bool(o.get("kapali", false))
	var open_gate := gw > 0.0 and not closed
	var stone: Color = o.get("tas", C_STONE)
	var mer: Array = []
	var x0 := -L * 0.5
	var x1 := L * 0.5
	var apr := 12.0
	# ---- zemin: şehir önü kaldırımı, sur altı, peribolos, dış sur altı, teras
	# OTURTMA: zemin artık arazinin kendisi (kuşak düzlük kayıtları: arazi dilim tabanında). Şehir önü kaldırımı, peribolos ve
	# teras levhaları kalktı (düz gri levha / kalınlığı görünen yatay yüzey olmasın); yerlerinde arazinin 0,12 m altında
	# yalnız dikiş arkalığı. Duvar altları 3 m'lik temel (arazi dilim ucunda komşu tabana geçerken alt kenar görünmesin).
	_s(root, Vector3(x0, -3.0, zi0 - 4.0), Vector3(x1, sehir_alt, zi0), Color("7a6650"), "dirt", lod)
	var ag_xf := _temel_xf(host, root)
	# (temel levhaları duvar yüzlerinden 0,15 m içeride: dış kademe uzatmasıyla aynı düzlemde z-çakışması yapıp dış
	# surun dışında "beyaz/gri levha" bandı çiziyordu)
	_s(root, Vector3(x0, -3.5, zi0 + 0.15), Vector3(x1, -0.02, zi1 - 0.15), stone.darkened(0.2), "dirt", lod)
	_s(root, Vector3(x0, -3.0, zi1), Vector3(x1, -0.12, zo0), C_EARTH, "dirt", lod)
	# kıyıya inen uçta (Mermer Kule) zemin tabanın 3 m'den de aşağısında: levhaların ve merdivenlerin altı boşta görünüyordu
	for pz: Vector2 in [Vector2(zi0 - 3.98, zi0), Vector2(zi0 + 0.05, zi1 - 0.05), Vector2(zi1, zo0), Vector2(zo0 + 0.05, zo1 - 0.05)]:
		_alt_temel(root, ag_xf, x0, x1, pz.x, pz.y, -2.6, stone.darkened(0.08), lod)
	_s(root, Vector3(x0, -3.5, zo0 + 0.15), Vector3(x1, -0.02, zo1 - 0.15), stone.darkened(0.2), "dirt", lod)
	# SUR-4: dış bölge (parateikhion, hendek, set) araziye iner: dilim tabanı iç surun hattındaki ortanca yükseklikte;
	# arazi dışa doğru düşüyorsa hendek kuşağı 6 m'lik oyuk yerine yerden yüksek bir set üstünde kalıyordu (sahip_03).
	# Dış sur ve kuleleri bu kademe kadar aşağı uzar (dışarıdan bakınca daha yüksek dış sur; içte peribolos aynı).
	var dy := 0.0
	var xw: Array = _dunya_xf(root)
	if xw[0] and o.get("hendek", true):
		dy = dis_dy(xw[1], L, k)
	var dis := Node3D.new()
	dis.name = "Dis"
	dis.position.y = dy
	root.add_child(dis)
	if dy < 0.0:
		_s(root, Vector3(x0, dy - 2.5, zo0), Vector3(x1, 0.05, zo1), stone.darkened(0.06), "ashlar", lod, true)
		lay["dis_dy"] = dy
		d["dis_dy"] = dy
	# parateikhion terası: çiğnenmiş toprak (SUR-4: yeşil kutu yamaçta keskin kenarlı prizma okunuyordu; taban derin)
	_s(dis, Vector3(x0, -4.0, zo1), Vector3(x1, -0.12, zm0 - 0.9), Color("857158"), "dirt", lod)
	# ---- hendek
	if o.get("hendek", true):
		_build_moat(dis, lay, lod, stone, open_gate, mer, o)
	else:
		ZEMIN.set_(dis, x0, x1, zm0 - 0.9, lod, int(lay["rng_seed"]), pencere)
	# ---- iç sur (kapı boşluğu varsa kesilir)
	var in_cut: Array = []
	if open_gate:
		in_cut.append([-gw * 0.5, gw * 0.5])
	# OTURTMA: duvar gövdesi tabanın 1 m altından başlar (komşu dilim geçişinde arazi taban altına inse de yüz sürer)
	# TUR-13: iç poterna (yalnız Bölüm 26: ata SurSetSahne.ic_poterna) surun İÇİNE oyulur; çarpışma birleşimi aynı
	var ipx := _ic_poterna_x(host, o) if lod == 0 else NAN
	var gecit := false      # iç poterna gerçek geçit (SurSetSahne.ic_gecit)
	var in_cut_g: Array = in_cut.duplicate()
	if not is_nan(ipx):
		in_cut_g.append([ipx - POTERNA_W * 0.5, ipx + POTERNA_W * 0.5])
	for s in _segs(x0, x1, in_cut_g):
		_s(root, Vector3(s[0], -1.0, zi0), Vector3(s[1], HW, zi1), stone, "ashlar", lod, true)
	if not is_nan(ipx):
		gecit = _ic_gecit_mi(host)
		_ic_poterna_oyuk(root, d, ipx, stone, lod, gecit)
		host.set_meta("ic_poterna_oyuk", ipx)
	if open_gate:
		_s(root, Vector3(-gw * 0.5, gh, zi0), Vector3(gw * 0.5, HW, zi1), stone, "ashlar", lod, true)
	elif gw > 0.0:
		_s(root, Vector3(-gw * 0.5, 0, zi0), Vector3(gw * 0.5, HW, zi1), stone, "ashlar", lod, true)
	# ---- dış sur
	var out_cut: Array = []
	if open_gate:
		out_cut.append([-gw * 0.5, gw * 0.5])
	# SUR-5 (D): Mesoteikhion gedikleri (kuşatma hasarı): dış sur yıkık, gedikte moloz + fıçı/kazıklı stauroma
	var gedikler: Array = o.get("gedik", [])
	# G23 (seçmeli): gedik eni (eski dünyanın Lykos açıklığı); verilmezse GEDIK_W
	var gwg: float = float(o.get("gedik_w", GEDIK_W))
	for gx in gedikler:
		out_cut.append([float(gx) - gwg * 0.5, float(gx) + gwg * 0.5])
	# SUR-OYUN (seçenekle; şehir kurucusu vermez → görünüş aynı): oyun gediğinde stauroma kurulmaz (onarım aşamalarını
	# sur_oyun_parca kurar); dış surda poterna boşluğu (kanat ve çerçeve sur_oyun_parca'da)
	var sade_g: Array = o.get("gedik_sade", [])
	for gx in gedikler:
		_gedik(root, lay, float(gx), lod, stone, sade_g.has(gx), gwg)
	if o.has("poterna"):
		var ptx := float(o["poterna"])
		out_cut.append([ptx - POTERNA_W * 0.5, ptx + POTERNA_W * 0.5])
		_s(root, Vector3(ptx - POTERNA_W * 0.5, POTERNA_H, zo0), Vector3(ptx + POTERNA_W * 0.5, OH, zo1), stone.darkened(0.04), "ashlar", lod, true)
	for s in _segs(x0, x1, out_cut):
		_s(root, Vector3(s[0], -1.0, zo0), Vector3(s[1], OH, zo1), stone.darkened(0.04), "ashlar", lod, true)
	if open_gate:
		_s(root, Vector3(-gw * 0.5, gh, zo0), Vector3(gw * 0.5, OH, zo1), stone.darkened(0.04), "ashlar", lod, true)
	# ---- kuleler
	var itx: Array = lay["itx"]
	var otx: Array = lay["otx"]
	for ti in itx.size():
		_inner_tower(root, d, itx[ti], lod, mer, o, ti)
	for ti in otx.size():
		var yakin := false
		for gx in gedikler:
			if absf(float(gx) - float(otx[ti])) < gwg * 0.5 + float(d["OTW"]) * 0.5 + 1.0:
				yakin = true
		if yakin:
			continue                      # gedikte dış kule de yıkık (moloz yığınının içinde)
		_outer_tower(root, d, float(otx[ti]), lod, mer, o, ti)
	# ---- iç sur üstü: korkuluklar (kule aralarında)
	if lod == 0:
		var tcut: Array = []
		for tw in itx:
			tcut.append([float(tw["x"]) - float(tw["w"]) * 0.5, float(tw["x"]) + float(tw["w"]) * 0.5])
		var city_cut := tcut.duplicate()
		if lay.has("in_x1"):
			city_cut.append([float(lay["in_x1"]) - float(lay["in_tread"]) - 0.4, float(lay["in_x1"]) + 1.4])
		for s in _segs(x0, x1, city_cut):
			_parapet_x(root, s[0], s[1], zi0 + PARAPET_T * 0.5, HW, stone.darkened(0.03), lod, mer)
		for s in _segs(x0, x1, tcut):
			_parapet_x(root, s[0], s[1], zi1 - PARAPET_T * 0.5, HW, stone.darkened(0.03), lod, mer)
		# ---- dış sur üstü: korkuluklar; merdivenle kule tepelerine çıkış
		var ocut: Array = []
		var lt := ceili(float(d["OTH"] - OH) / STEP_RISE)
		var ltread := 0.42
		for cx2 in otx:
			ocut.append([float(cx2) - float(d["OTW"]) * 0.5, float(cx2) + float(d["OTW"]) * 0.5])
		var o_cut2 := ocut.duplicate()
		if lay.has("out_x1"):
			o_cut2.append([float(lay["out_x1"]) - 0.5, float(lay["out_x1"]) + 1.0])
		if open_gate:
			o_cut2.append([-gw * 0.5, gw * 0.5])
		var gcut: Array = []
		for gx in gedikler:
			gcut.append([float(gx) - gwg * 0.5, float(gx) + gwg * 0.5])
		o_cut2.append_array(gcut)
		for s in _segs(x0, x1, ocut + gcut + ([[-gw * 0.5, gw * 0.5]] if open_gate else [])):
			_parapet_x(root, s[0], s[1], zo1 - PARAPET_T * 0.5, OH, stone.darkened(0.06), lod, mer)
		for s in _segs(x0, x1, o_cut2):
			_parapet_x(root, s[0], s[1], zo0 + PARAPET_T * 0.5, OH, stone.darkened(0.06), lod, mer)
		for cx3 in otx:
			var ow: float = d["OTW"]
			var zc := (zo0 + zo1) * 0.5
			var wz: float = OT - 2.0 * PARAPET_T
			var rise: float = d["OTH"] - OH
			_stairs_x(root, float(cx3) - ow * 0.5 - lt * ltread, 1.0, zc, wz, OH, rise, lt, ltread, stone.lightened(0.05), lod)
			_stairs_x(root, float(cx3) + ow * 0.5 + lt * ltread, -1.0, zc, wz, OH, rise, lt, ltread, stone.lightened(0.05), lod)
	elif lod >= 1:
		# TUR-7: orta/uzak katmanda da korkuluk ve diş silueti (düz üstlü kutu duvar değil): tek ağ, duvarla aynı malzeme
		# (pişirmede duvara katılır: ek çizim yok)
		_uzak_disler(root, d, lay, x0, x1, gw, open_gate, stone, lod, gedikler, gwg)
		if lod == 1:
			IstSurlarAyrinti.payandalar(root, lay, stone, lod)
	# TUR-7: gedikte yıkılan dış kulenin kabuğu: iki yandaki tepe basamakları boşluğa çıkmasın (yalnız görünüm;
	# arayüz bu aralığı `kesik` verir)
	if lod == 0:
		for ti in otx.size():
			for gx in gedikler:
				if absf(float(gx) - float(otx[ti])) < gwg * 0.5 + float(d["OTW"]) * 0.5 + 1.0:
					_yikik_kule(root, d, float(otx[ti]), float(gx), stone.darkened(0.04), int(lay["rng_seed"]) + ti)
	# ---- merdivenler: şehirden iç sur üstüne, peribolostan dış sur üstüne
	if lod <= 1:
		if lay.has("in_x0"):
			var n_in: int = lay["in_n"]
			_stairs_x(root, float(lay["in_x0"]), 1.0, zi0 - 0.9, 1.8, 0.0, HW, n_in, float(lay["in_tread"]), stone.lightened(0.06), lod)
			# üst sahanlık: duvar kenarına yaslı, duvar üstüyle aynı yükseklik
			_s(root, Vector3(float(lay["in_x1"]), 0, zi0 - 1.8), Vector3(float(lay["in_x1"]) + 1.4, HW, zi0), stone.lightened(0.06), "flagstone", lod)
			_alt_temel(root, ag_xf, float(lay["in_x0"]), float(lay["in_x1"]) + 1.4, zi0 - 1.8, zi0, -0.2, stone, lod)
		if lay.has("out_x0"):
			var n_out: int = lay["out_n"]
			_stairs_x(root, float(lay["out_x0"]), 1.0, zo0 - 0.9, 1.8, 0.0, OH, n_out, 0.42, stone.lightened(0.06), lod)
			_s(root, Vector3(float(lay["out_x1"]), 0, zo0 - 1.8), Vector3(float(lay["out_x1"]) + 1.0, OH, zo0), stone.lightened(0.06), "flagstone", lod)
			_alt_temel(root, ag_xf, float(lay["out_x0"]), float(lay["out_x1"]) + 1.0, zo0 - 1.8, zo0, -0.2, stone, lod)
	# ---- mazgallar (tek MultiMesh)
	mer = mer.filter(func(t) -> bool: return t is Transform3D and _ic((t as Transform3D).origin.x))
	if lod == 0 and mer.size() > 0:
		# SUR-5: MultiMesh dişleri sur taşı gölgelendiricisinde dokusuz BEYAZ KÜP okunuyordu (kara_03_ust_a/b; sonda
		# --set=kimust: SurDilimi/@MultiMeshInstance3D ölçek 1,0×0,6×0,45). Artık pişen gerçek ağ: boyu oynak, kırık/eksik.
		KULE.disler_ag(root, mer, stone.darkened(0.06), int(lay["rng_seed"]))
	# ---- OTURTMA: sur dibi temas kuşağı (etek, dip bandı, döküntü ve bitki)
	var kes := {}
	var kp: Array = [[-gw * 0.5 - 0.6, gw * 0.5 + 0.6]] if open_gate else []
	kes["kapi"] = kp
	kes["sehir"] = kp + ([[float(lay["in_x0"]) - 1.0, float(lay["in_x1"]) + 1.8]] if lay.has("in_x0") else [])
	kes["peri"] = kp + ([[float(lay["out_x0"]) - 1.0, float(lay["out_x1"]) + 1.4]] if lay.has("out_x0") else [])
	var ki: Array = []
	for tw in itx:
		ki.append([float(tw["x"]) - float(tw["w"]) * 0.5, float(tw["x"]) + float(tw["w"]) * 0.5])
	var kd: Array = []
	for cx4 in otx:
		kd.append([float(cx4) - float(d["OTW"]) * 0.5, float(cx4) + float(d["OTW"]) * 0.5])
	var gk: Array = []
	for gx in gedikler:
		gk.append([float(gx) - gwg * 0.5 - 1.0, float(gx) + gwg * 0.5 + 1.0])
	kes["kule_ic"] = ki
	kes["kule_dis"] = kd
	# SUR-OYUN 4e (§3.4): taş merdivenlerin ayak izi (+1 m): kule kaidesi eteği burada yere iner (iç kulenin eteği
	# merdivenin ilk basamağının üstüne taşıyordu: 0,28 m etek > 0,255 m basamak → oyuncu basamağın 0,5 m önünde takılıyordu)
	var yasak: Array = []
	if lay.has("in_x0"):
		yasak.append(Rect2(float(lay["in_x0"]) - 1.2, zi0 - 3.2, float(lay["in_x1"]) - float(lay["in_x0"]) + 3.2, 3.4))
	if lay.has("out_x0"):
		yasak.append(Rect2(float(lay["out_x0"]) - 1.2, zo0 - 3.2, float(lay["out_x1"]) - float(lay["out_x0"]) + 2.8, 3.4))
	kes["yasak"] = yasak
	kes["gedik"] = gk
	kes["peri"] = (kes["peri"] as Array) + gk
	if lay.has("ramp_a_x"):
		kes["para"] = kp + [[float(lay["ramp_a_x"]) - 2.6, float(lay["ramp_a_x"]) + 1.6]] + gk
	# SUR-OYUN (seçenekle): poterna ve parateikhion geçitlerinin önünde etek kurulmaz (girişte takılma olmasın)
	if o.has("poterna"):
		# dış kuşak aşağıdaysa poternanın önünde +x'e inen taş basamak var (sur_oyun_parca): etek onun da önünden kalkar
		var pdx := POTERNA_W * 0.5 + 0.8
		if dy + -0.12 < -0.3:
			pdx = POTERNA_W * 0.5 + 0.4 + ceili((-0.02 - (dy - 0.12)) / STEP_RISE) * 0.32 + 1.2
		var ptr := [[float(o["poterna"]) - POTERNA_W * 0.5 - 0.8, float(o["poterna"]) + pdx]]
		kes["peri"] = (kes["peri"] as Array) + ptr
		kes["gedik"] = (kes["gedik"] as Array) + ptr
	# TUR-13: iç poternanın önünde iç surun peribolos yüzü eteği kurulmaz (kapı toprağa iner; eşik peribolos zemininde)
	if not is_nan(ipx):
		kes["ic_peri"] = [[ipx - POTERNA_W * 0.5 - 0.5, ipx + POTERNA_W * 0.5 + 0.5]]
		if gecit:      # geçidin şehir ağzında da etek yok
			kes["sehir"] = (kes["sehir"] as Array) + [[ipx - POTERNA_W * 0.5 - 0.3, ipx + POTERNA_W * 0.5 + 0.3]]
	for pg in o.get("para_gecit", []):
		kes["para"] = (kes.get("para", []) as Array) + [[float(pg[0]) - float(pg[1]) * 0.5 - 0.6, float(pg[0]) + float(pg[1]) * 0.5 + 0.6]]
	OTAG.kur(root, lay, lod, xw, dy, o["_kuleler"], kes, bool(o.get("hendek", true)))
	# ---- kapı ve ayrıntı
	if gw > 0.0:
		IstSurlarKapi.build(root, lay, lod, o)
		if dy < -0.6 and lod <= 1 and not _kesimde(host) and not bool(o.get("kapi_dolgu", false)):
			_kapi_sahanlik(root, gw * (1.55 if o.get("mermer", false) else 0.5) + 1.2, zo1, dy, stone, lod)
	if lod == 0:
		IstSurlarAyrinti.build(root, lay, o)
		_wall_niches(root, lay, o)
		if bake and root.is_inside_tree():
			Props.bake_static(root, [root])
	return root


## TUR-13 — İÇ POTERNA OYUĞU (Bölüm 26; tasima8 "kemerli ahşap kulübe" sorunu). Kapı surun önüne konmuyor, surun içine
## oyuluyor. Kim ister: oyun diliminin (SurOyun.kur "OyunDilimi") atalarından biri `ic_poterna == true` özelliğini
## (SurSetSahne) ya da "ic_poterna" metasını (test sahnesi) taşır. Yer SurOyun.ic_poterna() ile aynı (aynı arayüz).
## Varsayılan kurulumda (öteki bölümler, sözleşme sahneleri) NAN → hiçbir şey değişmez.
static func _ic_poterna_x(host: Node, o: Dictionary) -> float:
	if not (o.has("gedik_sade") or o.has("poterna")) or host == null or not host.is_inside_tree():
		return NAN
	var q: Node = host
	var istek := false
	var sur_set: Object = null
	var pid := ""
	while q != null:
		var v: Variant = q.get("ic_poterna")
		if (v is bool and v) or (q.has_meta("ic_poterna") and bool(q.get_meta("ic_poterna"))):
			istek = true
			var ss: Variant = q.get("sur")
			if ss is Object and ss != null and (ss as Object).get("a") != null:
				sur_set = ss
		if String(q.name).begins_with("SurOyun_"):
			pid = String(q.name).trim_prefix("SurOyun_")
		q = q.get_parent()
	if not istek or pid == "":
		return NAN
	var a: RefCounted = sur_set.get("a") if sur_set != null else null
	if a == null:
		a = (load("res://scripts/world/ist/sur_oyun.gd") as GDScript).call("arayuz", pid)
	var x := float((a.call("ic_poterna") as Dictionary)["x"])
	return x


## AÇIK DÜNYA: iç poterna gerçek geçit mi (atalardan biri `ic_gecit == true` özelliğini ya da metasını taşır)
static func _ic_gecit_mi(host: Node) -> bool:
	var q := host
	while q != null:
		var v: Variant = q.get("ic_gecit")
		if (v is bool and v) or (q.has_meta("ic_gecit") and bool(q.get_meta("ic_gecit"))):
			return true
		q = q.get_parent()
	return false


## İç poterna ölçüleri (sur_oyun_parca Poterna.kur_ic de bunları kullanır)
const IC_PO_HS := 1.9        # söve (kemer üzengisi) yüksekliği, peribolos zemininden (y −0,12) değil y 0'dan
const IC_PO_D := 1.45        # geçidin görünen derinliği (karanlık iç yüz)
const IC_PO_TIMP := 0.30     # kemerin altındaki taş alınlığın (lünet) yüzden derinliği


## Duvar parçaları (oyuğun üstü, arkası) + oyuğu dolduran yalnız-çarpışma kutusu (çarpışma birleşimi kesilmemiş duvarla
## AYNI: kapı önünde yürünen yüz yine z = zi1) + taş işçiliği (söve taşları, kemer kama taşları, tonoz, lünet). Taşlar
## duvar yüzüyle aynı düzlemde (1 cm önde: z-kavgası yok), sur taşı gölgelendiricisinden geçer (aynı ressam).
## gecit: arkası kapalı oyuk yerine boydan boya geçit (SurSetSahne.ic_gecit): taş örgülü tünel, şehir yüzünde aynı kemer.
static func _ic_poterna_oyuk(root: Node3D, d: Dictionary, px: float, stone: Color, lod: int, gecit := false) -> void:
	var zi0: float = d["zi0"]
	var zi1: float = d["zi1"]
	var HW: float = d["HW"]
	var w := POTERNA_W
	var r := w * 0.5
	var hs := IC_PO_HS
	var tepe := hs + r
	var D := IC_PO_D
	# geçitte dolgu 2 cm yukarıdan başlar: tonozun arkalığı kilit derzinde dolgunun aydınlık altına giriyordu
	_s(root, Vector3(px - r, tepe + (0.02 if gecit else 0.0), zi0), Vector3(px + r, HW, zi1), stone, "ashlar", lod, true)
	if gecit:
		_s(root, Vector3(px - r, -1.0, zi0 - 0.1), Vector3(px + r, -0.012, zi1), stone.darkened(0.12), "flagstone", lod, true)      # taban
	else:
		_s(root, Vector3(px - r, -1.0, zi0), Vector3(px + r, tepe, zi1 - D), stone, "ashlar", lod, true)
	var body := StaticBody3D.new()
	body.name = "IcPoternaOyukCarp"
	body.position = Vector3(px, (tepe - 1.0) * 0.5, zi1 - D * 0.5)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, tepe + 1.0, D)
	if gecit:      # yalnız tonozun üst yarısı: zıplayanın başı kemer taşının içine girmez
		body.name = "IcGecitTonozCarp"
		body.position = Vector3(px, hs + 0.62, (zi0 + zi1) * 0.5)
		bs.size = Vector3(w, 0.3, zi1 - zi0)
	cs.shape = bs
	body.add_child(cs)
	body.set_meta("no_climb", true)
	root.add_child(body)
	if carp_only:
		return
	var ag = KULE.Ag.new()
	var on := zi1 + 0.02
	var rng := RandomNumberGenerator.new()
	rng.seed = int(px * 31.0) + 13
	var ton := func() -> Color:
		var t := rng.randf_range(0.84, 1.0)
		return Color(t, t * 0.975, t * 0.94, KESME_A)
	# söve taşları (iki yanda, dönüşümlü uzun/kısa: köşe örgüsü), hem yüzde hem oyuğun yan yüzünde (söve derinliği)
	var y := -0.12
	var k := 0
	while y < hs - 0.05:
		var hh := minf(rng.randf_range(0.34, 0.42), hs - y)
		for sx: float in [-1.0, 1.0]:
			var ww := 0.42 if (k + (1 if sx > 0.0 else 0)) % 2 == 0 else 0.27
			var c: Color = ton.call()
			var xi := px + sx * r                      # açıklığın kenarı
			var xo := xi + sx * ww
			var y0 := y + 0.008
			var y1 := y + hh - 0.008
			# yüz (oyuk kenarından başlar), dış ucu ve üst/alt kenarı (2 cm kalınlık; aralarında 16 mm derz)
			ag.quad(Vector3(xi, y0, on), Vector3(xo, y0, on), Vector3(xo, y1, on), Vector3(xi, y1, on), Vector3.BACK, c)
			ag.quad(Vector3(xo, y0, zi1), Vector3(xo, y1, zi1), Vector3(xo, y1, on), Vector3(xo, y0, on), Vector3(sx, 0, 0), c.darkened(0.1))
			ag.quad(Vector3(xi, y1, zi1), Vector3(xo, y1, zi1), Vector3(xo, y1, on), Vector3(xi, y1, on), Vector3.UP, c.darkened(0.04))
			ag.quad(Vector3(xi, y0, zi1), Vector3(xo, y0, zi1), Vector3(xo, y0, on), Vector3(xi, y0, on), Vector3.DOWN, c.darkened(0.15))
			# oyuğun yan yüzü (söve derinliği 0,34 m): yüzden içeri
			var xr := xi - sx * 0.008
			ag.quad(Vector3(xr, y0, zi1 - 0.006), Vector3(xr, y0, zi1 - 0.34), Vector3(xr, y1, zi1 - 0.34), Vector3(xr, y1, zi1 - 0.006), Vector3(-sx, 0, 0), c.darkened(0.06))
		y += hh
		k += 1
	# kemer: 9 kama taşı (yarım daire, iç yarıçap r, dış r + 0,34; kilit taşı 6 cm uzun), alt uçları söve taşının üstünde
	var n := 9
	var rd := r + 0.34
	for i in n:
		var a0 := PI * float(i) / n + 0.011
		var a1 := PI * float(i + 1) / n - 0.011
		var ro := rd + (0.06 if i == n / 2 else 0.0)
		var c: Color = ton.call()
		var p0 := Vector3(px + cos(a0) * r, hs + sin(a0) * r, on)
		var p1 := Vector3(px + cos(a1) * r, hs + sin(a1) * r, on)
		var q0 := Vector3(px + cos(a0) * ro, hs + sin(a0) * ro, on)
		var q1 := Vector3(px + cos(a1) * ro, hs + sin(a1) * ro, on)
		# dış uçlar yatay/dikey kesilmez: taş radyal derzle biter (kulak yok: üzengi taşı söve taşının üstünde)
		ag.quad(p0, p1, q1, q0, Vector3.BACK, c)
		ag.quad(q0, q1, Vector3(q1.x, q1.y, zi1), Vector3(q0.x, q0.y, zi1), Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0), c.darkened(0.08))
		# radyal derz yüzleri (taşın iki yanı)
		ag.quad(p0, q0, Vector3(q0.x, q0.y, zi1), Vector3(p0.x, p0.y, zi1), Vector3(sin(a0), -cos(a0), 0), c.darkened(0.12))
		ag.quad(p1, q1, Vector3(q1.x, q1.y, zi1), Vector3(p1.x, p1.y, zi1), Vector3(-sin(a1), cos(a1), 0), c.darkened(0.12))
		# kemer altı (kama taşının iç yüzü, 0,34 m derin)
		ag.quad(Vector3(p0.x, p0.y, zi1 - 0.006), Vector3(p1.x, p1.y, zi1 - 0.006), Vector3(p1.x, p1.y, zi1 - IC_PO_TIMP),
			Vector3(p0.x, p0.y, zi1 - IC_PO_TIMP), Vector3(-cos((a0 + a1) * 0.5), -sin((a0 + a1) * 0.5), 0), c.darkened(0.12))
	# kemerle kesimin köşeleri arası (üçgen alınlar) yüz düzleminde: kama taşları köşeleri örter; ardını kapatan tonoz
	var nt := 12
	for i in nt:
		var a0 := PI * float(i) / nt
		var a1 := PI * float(i + 1) / nt
		var m := (a0 + a1) * 0.5
		var ra := r + (0.014 if gecit else 0.0)      # geçitte tonoz taşlarının derzinden görünen arkalık
		var zd := zi0 + IC_PO_TIMP if gecit else zi1 - D
		ag.quad(Vector3(px + cos(a0) * ra, hs + sin(a0) * ra, zi1 - IC_PO_TIMP), Vector3(px + cos(a1) * ra, hs + sin(a1) * ra, zi1 - IC_PO_TIMP),
			Vector3(px + cos(a1) * ra, hs + sin(a1) * ra, zd), Vector3(px + cos(a0) * ra, hs + sin(a0) * ra, zd),
			Vector3(-cos(m), -sin(m), 0), Color(0.36, 0.34, 0.31, KESME_A) if gecit else Color(0.62, 0.6, 0.56, KESME_A))
	if gecit:
		_ic_gecit_tas(ag, px, zi0, zi1, rng, ton)
	# lünet: kemerin altında, kanadın üstünde taş alınlık (yarım daire, yüzden 0,30 m içeride); altında söve başlığı (lento)
	for i in nt:
		var a0 := PI * float(i) / nt
		var a1 := PI * float(i + 1) / nt
		ag.tri(Vector3(px, hs, zi1 - IC_PO_TIMP), Vector3(px + cos(a0) * r, hs + sin(a0) * r, zi1 - IC_PO_TIMP),
			Vector3(px + cos(a1) * r, hs + sin(a1) * r, zi1 - IC_PO_TIMP), Vector3.BACK, Color(0.84, 0.81, 0.76, KESME_A))
	ag.kutu(Vector3(px, hs - 0.16, zi1 - IC_PO_TIMP - 0.02), Vector3.RIGHT, Vector3.BACK, w - 0.016, 0.16, 0.05, Color(0.92, 0.89, 0.84, KESME_A), true)
	# kesme taş (söve/kemer): sur taşı gölgelendiricisinin TEK TAŞ yolu (köşe alfası 0,8 = harpuşta: derzsiz, dane, liken;
	# gece payı duvarla aynı). "ashlar" deseni değil: duvarın taş sıraları kama taşlarının üstünden geçip onları duvara
	# gömüyordu; düz malzemede de gece duvar kararırken taşlar açık kalıyordu (aynı ressam değil). Derz = taşlar arası
	# boşlukta görünen duvar.
	ag.mesh_ekle(root, _kesme_tas_mat(), "Tas_IcPoternaKemer")


## Geçidin içi ve şehir ağzı (yalnız `gecit`): yan duvarlarda sıra sıra kesme taş, üstte kama taşlı beşik tonoz, tabanda aşınmış
## döşeme; şehir yüzünde peribolos yüzündeki kemerin eşi ve bir basamaklık eşik. Ortası ışıktan uzak: taşlar içeri doğru koyulur.
static func _ic_gecit_tas(ag: Object, px: float, zi0: float, zi1: float, rng: RandomNumberGenerator, ton: Callable) -> void:
	var r := POTERNA_W * 0.5
	var hs := IC_PO_HS
	var z0 := zi0 + 0.34
	var z1 := zi1 - 0.34
	var koyu := func(z: float) -> float:      # ağızdan uzaklaştıkça
		return 0.08 + 0.46 * smoothstep(0.0, 1.9, minf(z - zi0, zi1 - z))
	# yan duvarlar: her sıra kendi derziyle, taşlar 0–10 mm oynak; ardında gölgede kalmış koyu harç (derzden sur gövdesinin
	# aydınlık yüzü görünüyor, derzler taştan parlak duruyordu)
	var harc := Color(0.33, 0.30, 0.26, KESME_A)
	for sx: float in [-1.0, 1.0]:
		var xh := px + sx * (r - 0.003)
		ag.quad(Vector3(xh, -0.02, z1), Vector3(xh, -0.02, z0), Vector3(xh, hs + 0.008, z0), Vector3(xh, hs + 0.008, z1), Vector3(-sx, 0, 0), harc)
		for hk in 3:      # tonozun üzengisinde de: oradaki derzden açıklığın dik kesimi görünüyordu
			var h0 := 0.008 + hk * 0.045
			var h1 := h0 + 0.045
			var x0 := px + sx * minf(sqrt(r * r - h0 * h0) + 0.0005, r - 0.0005)
			var x1 := px + sx * minf(sqrt(r * r - h1 * h1) + 0.0005, r - 0.0005)
			ag.quad(Vector3(x0, hs + h0, z1), Vector3(x0, hs + h0, z0), Vector3(x1, hs + h1, z0), Vector3(x1, hs + h1, z1), Vector3(-sx, 0, 0), harc)
		var y := -0.02
		while y < hs - 0.02:
			var hh := minf(rng.randf_range(0.27, 0.38), hs - y)
			if hs - y - hh < 0.12:
				hh = hs - y
			var z := z1
			while z > z0 + 0.01:
				var u := minf(rng.randf_range(0.42, 0.86), z - z0)
				if z - u - z0 < 0.2:
					u = z - z0
				var c := (ton.call() as Color).darkened(koyu.call(z - u * 0.5))
				var xr := px + sx * (r - 0.006 - rng.randf_range(0.0, 0.01))
				var ya := y + 0.007
				var yb := y + hh - 0.007
				var za := z - 0.007
				var zb := z - u + 0.007
				ag.quad(Vector3(xr, ya, za), Vector3(xr, ya, zb), Vector3(xr, yb, zb), Vector3(xr, yb, za), Vector3(-sx, 0, 0), c)
				var xd := px + sx * (r + 0.004)      # üst ve ön kenar: derzin gölgesi
				ag.quad(Vector3(xr, yb, za), Vector3(xr, yb, zb), Vector3(xd, yb, zb), Vector3(xd, yb, za), Vector3.UP, c.darkened(0.2))
				ag.quad(Vector3(xr, ya, za), Vector3(xr, yb, za), Vector3(xd, yb, za), Vector3(xd, ya, za), Vector3.BACK, c.darkened(0.25))
				z -= u
			y += hh
	# beşik tonoz: 9 kama taşı eninde halkalar, komşu halkaların derzi yarım taş kayık
	var z := zi1 - IC_PO_TIMP - 0.03
	var k := 0
	while z > zi0 + IC_PO_TIMP + 0.01:
		var u := minf(rng.randf_range(0.44, 0.62), z - zi0 - IC_PO_TIMP)
		var n := 9 if k % 2 == 0 else 10
		for i in n:
			var a0 := PI * (float(i) if k % 2 == 0 else clampf(i - 0.5, 0.0, 9.0)) / 9.0 + 0.009
			var a1 := PI * (float(i + 1) if k % 2 == 0 else clampf(i + 0.5, 0.0, 9.0)) / 9.0 - 0.009
			var c := (ton.call() as Color).darkened(minf(koyu.call(z - u * 0.5) + 0.12, 0.7))
			var rr := r - rng.randf_range(0.0, 0.008)
			var m := (a0 + a1) * 0.5
			for q in 2:      # taşın iç yüzü iki düz parça: kemer köşeli durmasın
				var b0 := lerpf(a0, a1, q * 0.5)
				var b1 := lerpf(a0, a1, q * 0.5 + 0.5)
				ag.quad(Vector3(px + cos(b0) * rr, hs + sin(b0) * rr, z - 0.007), Vector3(px + cos(b1) * rr, hs + sin(b1) * rr, z - 0.007),
					Vector3(px + cos(b1) * rr, hs + sin(b1) * rr, z - u + 0.007), Vector3(px + cos(b0) * rr, hs + sin(b0) * rr, z - u + 0.007),
					Vector3(-cos(m), -sin(m), 0), c)
		z -= u
		k += 1
	# döşeme: enine iki üç taş, ortası ayak aşındığından açık; derzine toprak dolmuş
	ag.quad(Vector3(px - r, -0.009, zi1 - 0.02), Vector3(px + r, -0.009, zi1 - 0.02), Vector3(px + r, -0.009, zi0 - 0.05), Vector3(px - r, -0.009, zi0 - 0.05), Vector3.UP, harc)
	z = zi1 - 0.02
	while z > zi0 - 0.05:
		var u := minf(rng.randf_range(0.46, 0.74), z - zi0 + 0.1)
		var bol: Array = [-r, rng.randf_range(-0.28, 0.02), r] if rng.randf() < 0.5 else [-r, rng.randf_range(-0.36, -0.16), rng.randf_range(0.14, 0.36), r]
		for i in bol.size() - 1:
			var xa: float = px + float(bol[i]) + 0.008
			var xb: float = px + float(bol[i + 1]) - 0.008
			var orta := 1.0 - absf((xa + xb) * 0.5 - px) / r
			var c := (ton.call() as Color).darkened(clampf(0.4 * float(koyu.call(z - u * 0.5)) + 0.12 - 0.12 * orta, 0.0, 0.7))
			var yu := rng.randf_range(-0.004, 0.004)
			ag.quad(Vector3(xa, yu, z - 0.008), Vector3(xb, yu, z - 0.008), Vector3(xb, yu, z - u + 0.008), Vector3(xa, yu, z - u + 0.008), Vector3.UP, c)
		z -= u
	# şehir ağzı: peribolos yüzündeki söve ve kemerin eşi (yüzden 2 cm önde)
	var on := zi0 - 0.02
	var y := -0.12
	k = 0
	while y < hs - 0.05:
		var hh := minf(rng.randf_range(0.34, 0.42), hs - y)
		for sx: float in [-1.0, 1.0]:
			var ww := 0.42 if (k + (1 if sx > 0.0 else 0)) % 2 == 0 else 0.27
			var c: Color = ton.call()
			var xi := px + sx * r
			var xo := xi + sx * ww
			var y0 := y + 0.008
			var y1 := y + hh - 0.008
			ag.quad(Vector3(xi, y0, on), Vector3(xo, y0, on), Vector3(xo, y1, on), Vector3(xi, y1, on), Vector3.FORWARD, c)
			ag.quad(Vector3(xo, y0, zi0), Vector3(xo, y1, zi0), Vector3(xo, y1, on), Vector3(xo, y0, on), Vector3(sx, 0, 0), c.darkened(0.1))
			ag.quad(Vector3(xi, y1, zi0), Vector3(xo, y1, zi0), Vector3(xo, y1, on), Vector3(xi, y1, on), Vector3.UP, c.darkened(0.04))
			ag.quad(Vector3(xi, y0, zi0), Vector3(xo, y0, zi0), Vector3(xo, y0, on), Vector3(xi, y0, on), Vector3.DOWN, c.darkened(0.15))
			var xr := xi - sx * 0.008
			ag.quad(Vector3(xr, y0, on), Vector3(xr, y0, zi0 + 0.34), Vector3(xr, y1, zi0 + 0.34), Vector3(xr, y1, on), Vector3(-sx, 0, 0), c.darkened(0.06))
		y += hh
		k += 1
	var rd := r + 0.34
	for i in 9:
		var a0 := PI * float(i) / 9.0 + 0.011
		var a1 := PI * float(i + 1) / 9.0 - 0.011
		var ro := rd + (0.06 if i == 4 else 0.0)
		var m := (a0 + a1) * 0.5
		var c: Color = ton.call()
		var p0 := Vector3(px + cos(a0) * r, hs + sin(a0) * r, on)
		var p1 := Vector3(px + cos(a1) * r, hs + sin(a1) * r, on)
		var q0 := Vector3(px + cos(a0) * ro, hs + sin(a0) * ro, on)
		var q1 := Vector3(px + cos(a1) * ro, hs + sin(a1) * ro, on)
		var ge := Vector3(0, 0, 0.02)
		ag.quad(p0, p1, q1, q0, Vector3.FORWARD, c)
		ag.quad(q0, q1, q1 + ge, q0 + ge, Vector3(cos(m), sin(m), 0), c.darkened(0.08))
		ag.quad(p0, q0, q0 + ge, p0 + ge, Vector3(sin(a0), -cos(a0), 0), c.darkened(0.12))
		ag.quad(p1, q1, q1 + ge, p1 + ge, Vector3(-sin(a1), cos(a1), 0), c.darkened(0.12))
		ag.quad(p0, p1, Vector3(p1.x, p1.y, zi0 + IC_PO_TIMP), Vector3(p0.x, p0.y, zi0 + IC_PO_TIMP), Vector3(-cos(m), -sin(m), 0), c.darkened(0.12))
	# şehir eşiği: toprağın 10 cm üstünde, yüzden 14 cm taşan iki taş
	for i in 2:
		ag.kutu(Vector3(px + (i - 0.5) * r, -0.16, zi0 - 0.14), Vector3.RIGHT, Vector3.BACK, r - 0.014, 0.156, 0.34, (ton.call() as Color).darkened(0.05))


## Kesme taş malzemesi (iç poterna söve/kemer/eşik): sur taşı gölgelendiricisi; köşe alfası 0,8 verilmeli (KESME_A)
const KESME_A := 0.8

static func _kesme_tas_mat() -> Material:
	return (load("res://scripts/world/ist/sur_doku.gd") as GDScript).call("mat", 0, Color.WHITE, true)


## TUR-7: orta/uzak katman korkuluğu: iç ve dış surun iki kenarında 1,2 m korkuluk + 1,0 m'lik dişler (2,0 m adım).
## Kule ve kapı aralıkları atlanır. Tek ağ, duvarın "ashlar_far" malzemesiyle (pişirmede duvara katılır).
## Korkuluk katıdır da (orta katman): eski dünyada kaba kurulan dilimlerin merdiveninden çıkan oyuncu görünen korkuluğun içinden
## geçip düşüyordu. Merdiven ağızları ve gedik açık kalır.
static func _uzak_disler(root: Node3D, d: Dictionary, lay: Dictionary, x0: float, x1: float, gw: float, open_gate: bool, stone: Color, lod: int, gedikler: Array = [], gwg := 0.0) -> void:
	var ag = KULE.Ag.new()
	var tcut: Array = []
	for tw in lay["itx"]:
		tcut.append([float(tw["x"]) - float(tw["w"]) * 0.5, float(tw["x"]) + float(tw["w"]) * 0.5])
	var ocut: Array = []
	for cx in lay["otx"]:
		ocut.append([float(cx) - float(d["OTW"]) * 0.5, float(cx) + float(d["OTW"]) * 0.5])
	var gcut: Array = []
	if open_gate:
		gcut.append([-gw * 0.5, gw * 0.5])
	for gx in gedikler:
		gcut.append([float(gx) - gwg * 0.5, float(gx) + gwg * 0.5])
	var mic: Array = [[float(lay["in_x1"]) - float(lay["in_tread"]) - 0.4, float(lay["in_x1"]) + 1.4]] if lay.has("in_x1") else []
	var mdis: Array = [[float(lay["out_x1"]) - 0.5, float(lay["out_x1"]) + 1.0]] if lay.has("out_x1") else []
	var hatlar := [[float(d["zi0"]), -1.0, float(d["HW"]), tcut + mic], [float(d["zi1"]), 1.0, float(d["HW"]), tcut],
		[float(d["zo0"]), -1.0, float(d["OH"]), ocut + gcut + mdis], [float(d["zo1"]), 1.0, float(d["OH"]), ocut + gcut]]
	for h: Array in hatlar:
		var zf: float = h[0]
		var sn: float = h[1]
		var y: float = h[2]
		var nn := Vector3(0, 0, sn)
		var zi := zf - sn * PARAPET_T
		for sg in _segs(x0, x1, h[3]):
			var a := float(sg[0])
			var b := float(sg[1])
			if b - a < 0.6 or not _ic((a + b) * 0.5):
				continue
			# korkuluk (dış yüz duvarla aynı düzlemde, üst, iç yüz)
			ag.quad(Vector3(a, y, zf), Vector3(b, y, zf), Vector3(b, y + PARAPET_H, zf), Vector3(a, y + PARAPET_H, zf), nn)
			ag.quad(Vector3(a, y + PARAPET_H, zf), Vector3(b, y + PARAPET_H, zf), Vector3(b, y + PARAPET_H, zi), Vector3(a, y + PARAPET_H, zi), Vector3.UP)
			ag.quad(Vector3(a, y, zi), Vector3(b, y, zi), Vector3(b, y + PARAPET_H, zi), Vector3(a, y + PARAPET_H, zi), -nn)
			if lod == 1:
				var eski := carp_only
				carp_only = true
				_s(root, Vector3(a, y, minf(zf, zi)), Vector3(b, y + PARAPET_H, maxf(zf, zi)), stone, "", 1)
				carp_only = eski
			var n := int(floor((b - a) / 2.0))
			for k in n:
				var mx := a + 1.0 + k * 2.0
				var hh := 0.75 if fposmod(sin(mx * 3.7 + zf) * 437.5, 1.0) > 0.1 else 0.35
				ag.kutu(Vector3(mx, y + PARAPET_H, zi), Vector3.RIGHT, nn, 1.0, hh, PARAPET_T)
	ag.mesh_ekle(root, KULE._tas_mat(stone, lod), "UzakKorkuluk")


## TUR-7: gedikte yıkılmış dış kule: kaide kabuğu (plan çokgeni), basamakların indiği iki yan kenarı tepe hizasına (OTH)
## kadar kırık kenarlı durur, ova ve gedik yanı 2–5 m'ye kadar yıkık; içi ve önü moloz (düzensiz kaya). Yalnız görünüm.
static func _yikik_kule(root: Node3D, d: Dictionary, cx: float, gx: float, stone: Color, seed: int) -> void:
	if not _ic(cx):
		return
	var zo0: float = d["zo0"]
	var zo1: float = d["zo1"]
	var OTH: float = d["OTH"]
	var OH: float = d["OH"]
	var dy := float(d.get("dis_dy", 0.0))
	var w: float = d["OTW"]
	var poly := KULE.plan_dis(cx, w, zo0, zo1 + float(d["OTP"]), 0, 7)
	var c2 := KULE._merkez(poly)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 31 + 7
	var ag = KULE.Ag.new()
	var n := poly.size()
	var t := 0.9      # kabuk kalınlığı
	var ic := KULE._otele(poly, -t)
	var yon_g := signf(gx - cx)
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var ai := ic[i]
		var bi := ic[(i + 1) % n]
		var m := (a + b) * 0.5
		var nn := KULE._dis_normal(a, b, c2)
		# kenarın kalan yüksekliği: sur yönündeki (−z) kenarlar ve gediğin karşı yanı yüksek, ova ve gedik yanı yıkık
		var yuk := OTH - rng.randf_range(0.2, 1.4)
		if m.y > zo1 + 0.5:
			yuk = OH * rng.randf_range(0.25, 0.55)
		if signf(m.x - cx) == yon_g and absf(m.x - cx) > w * 0.25:
			yuk = minf(yuk, OH * rng.randf_range(0.3, 0.6))
		var ya := yuk + rng.randf_range(-0.8, 0.4)
		var yb := yuk + rng.randf_range(-0.8, 0.4)
		var ym := yuk - rng.randf_range(0.6, 2.2)
		var y0 := dy - 0.3 if m.y > zo1 - 0.1 else -0.3
		var n3 := Vector3(nn.x, 0, nn.y)
		# dış yüz (kırık üst kenar: ortası çökük)
		var mm := a.lerp(b, rng.randf_range(0.35, 0.65))
		var mmi := ai.lerp(bi, 0.5)
		ag.quad_auto(Vector3(a.x, y0, a.y), Vector3(mm.x, y0, mm.y), Vector3(mm.x, ym, mm.y), Vector3(a.x, ya, a.y), n3)
		ag.quad_auto(Vector3(mm.x, y0, mm.y), Vector3(b.x, y0, b.y), Vector3(b.x, yb, b.y), Vector3(mm.x, ym, mm.y), n3)
		# iç yüz ve kırık üst (kalınlık)
		ag.quad_auto(Vector3(ai.x, y0, ai.y), Vector3(bi.x, y0, bi.y), Vector3(bi.x, (ya + yb) * 0.5 - 0.5, bi.y), Vector3(ai.x, ya - 0.3, ai.y), -n3)
		ag.quad_auto(Vector3(a.x, ya, a.y), Vector3(mm.x, ym, mm.y), Vector3(mmi.x, ym - 0.2, mmi.y), Vector3(ai.x, ya - 0.3, ai.y), Vector3.UP)
		ag.quad_auto(Vector3(mm.x, ym, mm.y), Vector3(b.x, yb, b.y), Vector3(bi.x, (ya + yb) * 0.5 - 0.5, bi.y), Vector3(mmi.x, ym - 0.2, mmi.y), Vector3.UP)
	# moloz: içte yığın ve önde (ova yanı) dökülmüş bloklar
	for k in 26:
		var r := rng.randf_range(0.0, w * 0.7)
		var a2 := rng.randf_range(0.0, TAU)
		var p2 := c2 + Vector2(cos(a2) * r, absf(sin(a2)) * r * 1.4)
		var ytab := dy if p2.y > zo1 else 0.0
		KULE._moloz_tas(ag, Vector3(p2.x, ytab + rng.randf_range(0.0, 1.6) * (1.0 - r / (w * 0.8)), p2.y), rng)
	ag.mesh_ekle(root, KULE._tas_mat(stone, 0), "YikikKule")


## Sur yüzlerinde sıralı ok yarığı/niş (MultiMesh): iç surun ova yüzünde ve dış surun ova yüzünde
static func _wall_niches(root: Node3D, lay: Dictionary, o: Dictionary) -> void:
	var d: Dictionary = lay["d"]
	var L: float = lay["L"]
	var gw: float = lay["gw"]
	var dark: Array = []
	var lint: Array = []
	var rows: Array = [[float(d["zi1"]) + 0.02, float(d["HW"]) - 1.9, 1.0], [float(d["zo1"]) + 0.02, float(d["OH"]) * 0.5, 0.9]]
	for r in rows:
		var z: float = r[0]
		var y: float = r[1]
		var x := -L * 0.5 + 3.0
		while x < L * 0.5 - 2.0:
			var skip := gw > 0.0 and absf(x) < gw * 0.5 + 2.5
			for tw in lay["itx"]:
				if absf(float(tw["x"]) - x) < float(tw["w"]) * 0.5 + 0.8:
					skip = true
			if z > float(d["zo0"]):          # dış sırada gedik: duvar orada yıkık, niş boşlukta asılı kalıyordu
				for gx in o.get("gedik", []):
					if absf(float(gx) - x) < float(o.get("gedik_w", GEDIK_W)) * 0.5 + 0.7:
						skip = true
			if not skip and _ic(x):
				dark.append(Transform3D(Basis.from_scale(Vector3(0.5, float(r[2]) * 1.1, 0.06)), Vector3(x, y, z)))
				lint.append(Transform3D(Basis.from_scale(Vector3(0.85, 0.16, 0.08)), Vector3(x, y + float(r[2]) * 0.55 + 0.1, z)))
			x += 3.4
	if dark.size() > 0:
		Scenery.scatter(root, Scenery._boxm(Vector3.ONE), dark, [], Props.mat(C_DARK, 0.0, false, ""))
		Scenery.scatter(root, Scenery._boxm(Vector3.ONE), lint, [], Props.mat(C_BRICK, 0.0, false, "brick"))


static func _build_moat(root: Node3D, lay: Dictionary, lod: int, stone: Color, open_gate: bool, mer: Array, o: Dictionary) -> void:
	var d: Dictionary = lay["d"]
	var L: float = lay["L"]
	var x0 := -L * 0.5
	var x1 := L * 0.5
	var zm0: float = d["zm0"]
	var zm1: float = d["zm1"]
	var MD: float = d["MD"]
	var gw: float = lay["gw"]
	var scarp := stone.darkened(0.18)
	# yakın yaka istinat duvarı ve hendek dibi, karşı yaka duvarı, ova
	# SUR-5 (C): görünen hendek tek ağ (yumuşak kesit, taş kaplı yanlar, çamur taban, yer yer kayma); kutular yalnız çarpışma
	carp_only = true
	_s(root, Vector3(x0, -MD - 0.4, zm0 - 0.9), Vector3(x1, 0, zm0), scarp, "ashlar", lod, true)
	_s(root, Vector3(x0, -MD - 1.2, zm0), Vector3(x1, -MD, zm1), ZEMIN.CAMUR, "dirt", lod)
	_s(root, Vector3(x0, -MD - 0.4, zm1), Vector3(x1, 0, zm1 + 0.9), scarp, "ashlar", lod, true)
	carp_only = false
	ZEMIN.hendek_kesit(root, x0, x1, zm0 - 0.9, zm1 + 0.9, MD, lod, int(lay["rng_seed"]), pencere)
	# TUR-7: iki yakada düzensiz kıyı örtüsü (çökmüş/yenmiş kenar, ot saçağı; yalnız görünüm)
	if lod == 0:
		var kc: Array = []
		if gw > 0.0:
			kc.append([-gw * 0.5 - 1.6, gw * 0.5 + 1.6])
		for pg in o.get("para_gecit", []):
			kc.append([float(pg[0]) - float(pg[1]) * 0.5 - 0.5, float(pg[0]) + float(pg[1]) * 0.5 + 0.5])
		kc.append([float(lay["ramp_a_x"]) - float(lay["ramp_len"]) - 1.0, float(lay["ramp_a_x"]) + 1.0])
		var kc2: Array = kc.duplicate()
		kc2.append([float(lay["ramp_b_x"]) - 1.0, float(lay["ramp_b_x"]) + float(lay["ramp_len"]) + 1.0])
		ZEMIN.kiyi_ortu(root, x0 + 3.0, x1 - 3.0, zm1 + 0.9, 1.0, int(lay["rng_seed"]), kc2, pencere)
		ZEMIN.kiyi_ortu(root, x0 + 3.0, x1 - 3.0, zm0 - 0.9, -1.0, int(lay["rng_seed"]) + 3, kc, pencere)
	# dış yaka: OTURTMA — ayrı toprak set ağı (arazinin üstüne konmuş ikinci zemin, kendi renkleri) kalktı; dış omuz
	# arazinin kendisi (kuşak düzlük kaydı: hendek kıyısında harpuşta düzeyi, 12 m'de doğal araziye yumuşak geçiş)
	# parateikhion: terasın ucunda alçak sur; rampa başında ve kapı önünde geçit
	var pcut: Array = [[float(lay["ramp_a_x"]) - 2.2, float(lay["ramp_a_x"]) + 1.2]]
	if gw > 0.0:
		pcut.append([-gw * 0.5 - 1.2, gw * 0.5 + 1.2])
	for pg in o.get("para_gecit", []):
		pcut.append([float(pg[0]) - float(pg[1]) * 0.5, float(pg[0]) + float(pg[1]) * 0.5])
	for sg in _segs(x0, x1, pcut):
		_s(root, Vector3(sg[0], 0, zm0 - 1.8), Vector3(sg[1], 1.6, zm0 - 0.9), stone.darkened(0.08), "ashlar", lod, true)
		if lod == 0 and sg[1] - sg[0] > 1.0:
			# başlık dilim penceresine kırpılır ve en çok 10 m'lik parçalarla döşenir: tek uzun parça ortasına göre elenince
			# başlık hiç çizilmiyor, dişler 12 cm havada kalıyordu
			var ba := maxf(sg[0], pencere.x)
			var bb := minf(sg[1], pencere.y)
			var bn := maxi(1, ceili((bb - ba) / 10.0))
			for bi in bn:
				_d(root, Vector3(lerpf(ba, bb, float(bi) / bn), 1.6, zm0 - 1.75), Vector3(lerpf(ba, bb, float(bi + 1) / bn), 1.72, zm0 - 0.95), stone.darkened(0.04), "ashlar")
			# mazgallı hendek duvarı (SUR-4): dişler 1,0 × 0,6 m, 1,8 m arayla
			var mn := floori((float(sg[1]) - float(sg[0])) / 1.8)
			for mi2 in mn:
				var mx: float = float(sg[0]) + 0.9 + mi2 * 1.8
				# TUR-7: dişler dilim kökünde kurulur; parateikhion dış kademede (dy): dişler havada kalıyordu
				mer.append(Transform3D(Basis.from_scale(Vector3(1.0, 0.6, 0.8)), Vector3(mx, 1.72 + 0.3 + float(d.get("dis_dy", 0.0)), zm0 - 1.35)))
	# uç dolguları (tam yükseklik): hendek bölmesi/geçit
	var cw := 3.0
	# G23 (seçmeli): eski dünyanın kesintisiz düz hattında dilim uçlarında bölme yok (hendek boydan boya yürünür);
	# o["uc_dolgu"] = [eksi uç, artı uç]. Verilmezse iki uçta da bölme (aynı).
	var ucd: Array = o.get("uc_dolgu", [true, true])
	if bool(ucd[0]):
		_s(root, Vector3(x0, -MD, zm0), Vector3(x0 + cw, 0, zm1), scarp.lightened(0.04), "ashlar", lod, true)
	if bool(ucd[1]):
		_s(root, Vector3(x1 - cw, -MD, zm0), Vector3(x1, 0, zm1), scarp.lightened(0.04), "ashlar", lod, true)
	# G23 (seçmeli, K2): kapının önünde hendek toprak dolgu geçitle geçilir (eski dünyada kapılar açık ve yürünür)
	if gw > 0.0 and bool(o.get("kapi_dolgu", false)):
		_kapi_dolgu(root, gw * 0.5 + 1.2, zm0, zm1, MD, lod)
	# kapı önü: hendek köprüsü KALDIRILMIŞ/YIKIK (kuşatma; SUR-4 madde 6): iki yakada taş ayaklar, arası açık; ortada
	# kırık kalaslar (yalnız görünüm)
	elif gw > 0.0:
		var half := gw * 0.5 + 1.2
		var ay := float(o.get("kopru_ayak", 4.5))      # eski dünyanın dar hendeğinde kısa ayak: gedik açık kalsın
		# SUR-5: ayaklar kesme kutu değil: yıkık köprü ayağı (kademeli kırık taş sıraları, gedik yanına doğru alçalır,
		# üstünde düşmüş bloklar); çarpışma görünen sıraların kendisi (eskiden ayak boyunca düz tek kutuydu, havada yürünüyordu)
		var uclar := {}
		if _ic(0.0):
			var pk := pencere          # köprü tek pencerede kurulur: taşların katısı da onunla birlikte
			pencere = Vector2(-1e9, 1e9)
			carp_only = true
			var ag = KULE.Ag.new()
			var rng := RandomNumberGenerator.new()
			rng.seed = int(lay["rng_seed"]) + 91
			for side: float in [1.0, -1.0]:
				var zb := zm0 if side > 0.0 else zm1
				var nk := 5
				for k in nk:
					# yakadan gediğe: her sıra biraz daha alçak ve dar (kırık uç)
					var t := float(k) / nk
					var dz := ay / nk
					var z0k := zb + side * dz * k
					var w := half * 2.0 * (1.0 - 0.12 * t) + rng.randf_range(-0.4, 0.2)
					var yt := lerpf(0.0, -MD * 0.55, t * t) + rng.randf_range(-0.25, 0.1)
					var n2 := 3
					for m in n2:
						var xa := -w * 0.5 + w * float(m) / n2
						var xb := -w * 0.5 + w * float(m + 1) / n2
						var yy := yt - rng.randf_range(0.0, 0.5) * t
						var za := z0k if side > 0.0 else z0k - dz
						_s(root, Vector3(xa, -MD, za), Vector3(xb, yy, za + dz), stone, "ashlar", lod, true)
						if k == nk - 1 and side > 0.0:
							uclar[m] = Vector3((xa + xb) * 0.5, yy, za + dz * 0.6)
						ag.kutu(Vector3((xa + xb) * 0.5, -MD - 0.2, z0k if side > 0.0 else z0k - dz), Vector3.RIGHT, Vector3.BACK, xb - xa - 0.04, yy + MD + 0.2, dz - 0.04)
				for k2 in 6 if lod == 0 else 0:
					KULE._moloz_tas(ag, Vector3(rng.randf_range(-half, half), -MD, zb + side * (ay + rng.randf_range(0.3, 2.5))), rng)
			carp_only = false
			pencere = pk
			ag.mesh_ekle(root, KULE._tas_mat(stone.darkened(0.1), lod), "YikikKopru")
		if lod == 0 and _ic(0.0):
			# düşmüş köprü kalasları: üst ucu ayağın son sırasına, alt ucu hendek dibine dayalı
			for k: int in uclar:
				var ust: Vector3 = uclar[k] + Vector3(0, 0.14, 0)
				var alt := Vector3(ust.x + 0.5 - k * 0.45, -MD + 0.1, minf(ust.z + 2.6 + k * 0.4, zm1 - ay - 0.4))
				var km := Props.box(root, Vector3(0.35, 0.22, ust.distance_to(alt) + 0.3), (ust + alt) * 0.5, C_WOOD.darkened(0.2))
				km.basis = Basis.looking_at((alt - ust).normalized(), Vector3.UP)
			for k2 in 2:          # dibe yatmış ikisi
				var kx2 := -half + 1.0 + k2 * (half * 2.0 - 2.0)
				var km2 := Props.box(root, Vector3(0.35, 0.22, 3.2), Vector3(kx2, -MD + 0.1, (zm0 + zm1) * 0.5 + k2 * 1.5), C_WOOD.darkened(0.3))
				km2.basis = Basis.from_euler(Vector3(0.0, 0.4 - k2 * 0.9, 0.0))
	if lod >= 2:
		return
	# rampalar: yakın yakadan dibe, dipten karşı yakaya
	var ramp_len: float = lay["ramp_len"]
	var ax: float = lay["ramp_a_x"]
	var bx: float = lay["ramp_b_x"]
	var rz: float = lay.get("ramp_z", 1.3)
	var rw: float = lay.get("ramp_w", 2.6)
	if lay.has("ramp_z"):
		# rampa boyunca arazi çarpışması yakaya kadar oyulur: kıyının ızgarada eğrilen payını düz taban taşır
		carp_only = true
		_s(root, Vector3(ax - ramp_len - 5.0, -1.0, zm0 - 5.0), Vector3(ax + 4.0, 0, zm0 - 0.9), stone, "", lod, true)
		_s(root, Vector3(bx - 4.0, -1.0, zm1 + 0.9), Vector3(bx + ramp_len + 5.0, 0, zm1 + 5.0), stone, "", lod, true)
		carp_only = false
	var w1 := _wedge(root, Vector3(ax - ramp_len * 0.5, -MD, zm0 + rz), ramp_len, MD, rw, 0.0, stone.darkened(0.1))
	var w2 := _wedge(root, Vector3(bx + ramp_len * 0.5, -MD, zm1 - rz), ramp_len, MD, rw, 180.0, stone.darkened(0.1))
	# SUR-5: kama yalnız çarpışma; görünen toprak döküm rampa (uçtan bakınca "yeşil piramit" okunuyordu)
	for wm in [w1, w2]:
		if wm != null:
			(wm as MeshInstance3D).visible = false
	if w1 != null:
		ZEMIN.rampa(root, ax - ramp_len, ax, zm0 + rz, -MD, MD, rw, int(lay["rng_seed"]))
	if w2 != null:
		ZEMIN.rampa(root, bx + ramp_len, bx, zm1 - rz, -MD, MD, rw, int(lay["rng_seed"]) + 5)
	# kuru çamur tabanında yer yer su birikintisi ve saz (SUR-4; eskiden boydan boya tek su levhası)
	if lod == 0 and _ic(0.0):
		# bütün dilim için tek pencerede (pencere başına iki MultiMesh çizimi olmasın)
		ZEMIN.hendek_dibi(root, x0 + cw, x1 - cw, zm0, zm1, -MD, int(lay["rng_seed"]))


## Kapı önü sahanlığı: dış kuşağın aşağıda kaldığı kapılarda (3,5–11 m) eşik surun ortasında havada açılıyordu. Eşik düzeyinde
## taş sahanlık, iki yanında sur boyunca terasa inen basamaklar, önünde alçak korkuluk. yari: sahanlığın yarı eni.
static func _kapi_sahanlik(root: Node3D, yari: float, z: float, dy: float, stone: Color, lod: int) -> void:
	var tas := stone.darkened(0.1)
	var en := 3.4
	var inis := -dy + 0.12
	_s(root, Vector3(-yari, dy - 1.5, z), Vector3(yari, -0.02, z + en), tas, "ashlar", lod)
	_s(root, Vector3(-yari - 0.08, -0.02, z), Vector3(yari + 0.08, 0.02, z + en + 0.08), tas.lightened(0.05), "flagstone", lod)
	_s(root, Vector3(-yari, 0.0, z + en - 0.4), Vector3(yari, 0.95, z + en), tas, "ashlar", lod, true)
	var n := ceili(inis / STEP_RISE)
	var bas := 0.36 if n <= 26 else 0.31      # (Kharisios: 11 m; komşu dış kulenin önünde biter)
	for s: float in [-1.0, 1.0]:
		_stairs_x(root, s * (yari + n * bas), -s, z + 1.5, 2.6, dy - 0.12, inis, n, bas, tas.lightened(0.04), lod)


## G23 (K2): kapı önünde hendeği dolduran toprak geçit (eski dünyanın kutu dolgu geçidinin yeni kalemdeki karşılığı).
## Üstü y 0,02, yakadan yakaya (kıyı örtüsünün ötesine 1 m); iki yanı 1:1 şevle hendek dibine iner. Görünen ve çarpışan
## aynı dışbükey gövde (zemin malzemesi: sur dibi eteğiyle aynı).
static func _kapi_dolgu(root: Node3D, half: float, zm0: float, zm1: float, md: float, lod: int) -> void:
	if not _ic(0.0) or lod >= 2:
		return
	var za := zm0 - 1.0
	var zb := zm1 + 1.0
	var yt := 0.02
	var yb := -md - 0.05
	var hb := half + md + 0.05
	var pts := PackedVector3Array([
		Vector3(-half, yt, za), Vector3(half, yt, za), Vector3(half, yt, zb), Vector3(-half, yt, zb),
		Vector3(-hb, yb, za), Vector3(hb, yb, za), Vector3(hb, yb, zb), Vector3(-hb, yb, zb)])
	var ag = KULE.Ag.new()
	var col: Color = OTURTMA.R_TOPRAK
	# Görünen yüz: çiğnenmiş yol, dökülmüş yanlar, eteğe yayılan toprak (sekiz köşeli tek blok yukarıdan piramit gibi duruyordu)
	var gr := FastNoiseLite.new()
	gr.seed = 1453
	gr.frequency = 0.16
	var enine := [[-hb - 1.1, yb - 0.1], [-half - md * 0.7, -md * 0.8], [-half - md * 0.34, -md * 0.36], [-half - 0.15, yt - 0.13], [-half + 0.6, yt - 0.02], [-half * 0.42, yt - 0.035], [0.0, yt],
		[half * 0.42, yt - 0.035], [half - 0.6, yt - 0.02], [half + 0.15, yt - 0.13], [half + md * 0.34, -md * 0.36], [half + md * 0.7, -md * 0.8], [hb + 1.1, yb - 0.1]]
	var en := enine.size()
	var nz := maxi(4, ceili((zb - za) / 0.8))
	var ap := PackedVector3Array()
	for j in nz + 1:
		var z := lerpf(za, zb, float(j) / nz)
		var uc := 1.0 - smoothstep(0.0, 3.0, minf(z - za, zb - z))      # yakaya bağlanırken açılır
		for i in en:
			var x: float = enine[i][0]
			var yan := signf(x) * smoothstep(half * 0.5, half + 0.4, absf(x))
			var egim := smoothstep(half, half + md * 0.5, absf(x))
			var g1 := gr.get_noise_2d(signf(x) * 90.0 + float(i) * 2.2, z * 2.4)
			ap.append(Vector3(x + yan * (g1 * (0.7 + 1.3 * egim) + 0.7 * uc), float(enine[i][1]) + egim * gr.get_noise_2d(float(i) * 7.0 + 40.0, z * 3.1) * 0.55, z))
	for j in nz:
		for i in en - 1:
			var q := j * en + i
			for t: int in [q, q + 1, q + en + 1, q, q + en + 1, q + en]:
				var ti := t % en
				var tj := t / en
				var dx := ap[tj * en + mini(ti + 1, en - 1)] - ap[tj * en + maxi(ti - 1, 0)]
				var dz := ap[mini(tj + 1, nz) * en + ti] - ap[maxi(tj - 1, 0) * en + ti]
				var yol := 1.0 - smoothstep(half * 0.3, half * 0.95, absf(ap[t].x))
				ag.st.set_normal(dz.cross(dx).normalized())
				ag.st.set_color(col.darkened(clampf(0.08 + 0.1 * yol + 0.22 * gr.get_noise_2d(ap[t].x * 5.0, ap[t].z * 5.0), 0.0, 0.35)))
				ag.st.add_vertex(ap[t])
	ag.n += nz * (en - 1) * 2
	var mi: MeshInstance3D = ag.mesh_ekle(root, OTAG.etek_malzeme(), "Toprak_KapiDolgu")
	if mi != null:
		mi.set_meta("no_walk", true)
	var body := StaticBody3D.new()
	body.name = "KapiDolguCarp"
	var cs := CollisionShape3D.new()
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	cs.shape = sh
	body.add_child(cs)
	root.add_child(body)


# ------------------------------------------------------------------ GEDİK (Mesoteikhion)

## Dış surun yarı kalınlığı
static func OT_yari(d: Dictionary) -> float:
	return (float(d["zo1"]) - float(d["zo0"])) * 0.5


## Dış surda top gediği: beden 0,8 m'ye kadar yıkık (kırık profil, uçlara doğru yükselir); gedikten peribolosa ve
## parateikhion terasına yayılan moloz yığını (düzensiz kaya + toprak tümsek, kutu değil); gedikte stauroma: toprak dolu
## fıçılar, kazıklı toprak set, savunmacılar için sehpalar üstünde kalas yürüme tahtası (dış sur yürüme yolu hizasında,
## iki yandaki sur üstüne bağlanır; çarpışmalı).
static func _gedik(root: Node3D, lay: Dictionary, gx: float, lod: int, stone: Color, sade := false, gwg := GEDIK_W) -> void:
	if not _ic(gx):
		return
	var d: Dictionary = lay["d"]
	var zo0: float = d["zo0"]
	var zo1: float = d["zo1"]
	var OH: float = d["OH"]
	var h := gwg * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(gx * 17.0)) + 5
	var ag = KULE.Ag.new()
	var n := 6
	for i in n:
		var xa := gx - h + gwg * float(i) / n
		var xb := gx - h + gwg * float(i + 1) / n
		var t := absf((xa + xb) * 0.5 - gx) / h
		var hk := lerpf(0.8, OH * 0.7, t * t) + rng.randf_range(-0.3, 0.3)
		# Oyun gediği boydan boya yürünür (katısı 1 m): görünen taş uçlara doğru 2-4 m'ye çıkıyor, duran ve dövüşen taşın içinde kalıyordu
		if sade:
			hk = minf(hk, 1.02 + 0.08 * float(i % 2))
		ag.kutu(Vector3((xa + xb) * 0.5, -0.5, zo0), Vector3.RIGHT, Vector3.BACK, xb - xa, hk + 0.5, zo1 - zo0)
	if sade and lod <= 2:      # iki uçta ayakta kalan bedene yaslanan kırık taşlar (dümdüz kesik durmasın)
		var rk := RandomNumberGenerator.new()
		rk.seed = 3741
		var en := (zo1 - zo0) / 5.0
		for yn: float in [-1.0, 1.0]:
			for k in 5:
				ag.kutu(Vector3(gx + yn * (h - 0.13), 0.2, zo0 + en * k), Vector3.RIGHT, Vector3.BACK, 0.26, rk.randf_range(1.6, 3.2), en)
	if lod <= 1:
		carp_only = true
		_s(root, Vector3(gx - h, 0, zo0), Vector3(gx + h, 1.0, zo1), stone, "ashlar", lod, true)
		carp_only = false
	# TUR-12: oyun kesitinde (sade) tümsek ve kaya saçılımı KURULMAZ. Düz tabanla (dilimin y 0'ı) kuruluyordu; dış kuşak
	# 3,7 m aşağıda olduğundan tümseğin dış yarısı ve kayalar terasın ve GedikOnarim'ın moloz rampasının 1–3 m üstünde,
	# baş hizasında koyu çokgen olarak asılı kalıyordu (37o an_04). Oyun gediğinin molozunu sur_oyun_parca GedikOnarim
	# (Toprak_GedikMolozRampa + kırık taşlar) kesitin gerçek tabanına oturtarak kurar. Şehir kipi aynı.
	if sade:
		ag.mesh_ekle(root, KULE._tas_mat(stone.darkened(0.05), mini(lod, 2)), "GedikBeden")
		if lod <= 1 and root.is_inside_tree():
			gedik_dunya.append(root.global_transform * Vector3(gx, 0.0, zo1))
		return
	# moloz: içte peribolosa yayılan alçak tümsek, duvar kalıntısının üstünde yığın, dışta DIŞ TERASIN zeminine (dis_dy, 3,7 m'ye
	# kadar aşağıda) akan döküntü yamacı (tümsek ve kayalar iç zemin düzeyinde, terasın üstünde havada asılıydı). Dış yamacın
	# tepesi duvar kalıntısının 1,4 m altında biter: gedik geçilmez kalır.
	var tm = KULE.Ag.new()
	var dy := float(d.get("dis_dy", 0.0))
	var zc := (zo0 + zo1) * 0.5
	var R_ic := 5.2
	var R_dis := minf(5.2 + absf(dy) * 0.35, float(d["zm0"]) - 0.9 - zo1 - 1.4)
	var tepe_dis := -0.4 if dy < -1.0 else 0.6
	var taban_dis := dy - 0.16
	# (x, z) → moloz yüzeyi (iç tümsek, kalıntı üstü, dış yamaç)
	var yuz := func(px: float, pz: float) -> float:
		var ux := (px - gx) / (h + 1.5)
		if pz > zo1:
			var q := clampf(Vector2(ux, (pz - zo1) / R_dis).length(), 0.0, 1.0)
			return lerpf(tepe_dis, taban_dis, pow(q, 0.85))
		if pz < zo0:
			return lerpf(0.75, -0.04, clampf(Vector2(ux, (zo0 - pz) / R_ic).length(), 0.0, 1.0))
		return lerpf(1.5, 0.7, clampf(Vector2((px - gx) / (h * 0.62), (pz - zc) / (OT_yari(d) + 0.1)).length(), 0.0, 1.0))
	var kati := PackedVector3Array()
	var seg := 10
	for yan in 3:          # 0 iç, 1 dış, 2 kalıntının üstü
		var kat := [4, 6, 3][yan] as int
		var tur := seg * (2 if yan == 2 else 1)
		var G: Array = []
		for j in kat + 1:
			var ro := float(j) / kat
			var sira: Array = []
			for i in tur + 1:
				var a := PI * float(i) / seg
				var px: float
				var pz: float
				if yan == 2:
					px = gx + cos(a) * h * 0.62 * ro
					pz = zc + sin(a) * (OT_yari(d) + 0.1) * ro * 0.98
				else:
					px = gx + cos(a) * (h + 1.5) * ro
					pz = (zo1 + 0.01 + sin(a) * R_dis * ro) if yan == 1 else (zo0 - 0.01 - sin(a) * R_ic * ro)
				var oyna := 0.0 if j == 0 or j == kat else rng.randf_range(-0.16, 0.16) * (1.0 if yan == 1 else 0.5)
				if j > 0 and j < kat and yan != 2:
					px += rng.randf_range(-0.2, 0.2)
				var y: float = yuz.call(px, clampf(pz, zo0, zo1) if yan == 2 else pz)
				sira.append(Vector3(px, y + oyna, pz))
			if yan == 2:
				sira[tur] = sira[0]
			G.append(sira)
		for j in kat:
			for i in tur:
				var p0: Vector3 = G[j][i]
				var p1: Vector3 = G[j][i + 1]
				var p2: Vector3 = G[j + 1][i + 1]
				var p3: Vector3 = G[j + 1][i]
				for uc: Array in [[p0, p2, p1], [p0, p3, p2]]:
					var nr := ((uc[1] as Vector3) - (uc[0] as Vector3)).cross((uc[2] as Vector3) - (uc[0] as Vector3))
					if nr.length_squared() < 1e-8:
						continue
					tm.tri(uc[0], uc[1], uc[2], nr if nr.y > 0.0 else -nr)
					if yan != 2:
						kati.append_array(PackedVector3Array(uc))
	if lod <= 1 and not _kesimde(root):
		# yamaç ve tümsek elle tutulur (içine gömülerek yürünüyordu)
		var mb := StaticBody3D.new()
		mb.name = "GedikMolozKati"
		var mcs := CollisionShape3D.new()
		var msh := ConcavePolygonShape3D.new()
		msh.backface_collision = true
		msh.set_faces(kati)
		mcs.shape = msh
		mb.add_child(mcs)
		root.add_child(mb)
	# TUR-7: Props "rubble" deseni kiremit dama okunuyordu: sur kuşağının zemin dilinde döküm toprak-moloz
	tm.mesh_ekle(root, load("res://scripts/world/ist/sur_gorunus.gd")._moloz_mat(Color("7c705c")), "GedikMoloz")
	if lod >= 2:
		ag.mesh_ekle(root, KULE._tas_mat(stone.darkened(0.05), 2), "GedikBeden")
		return
	var kl: Array = []
	for i in (34 if lod == 0 else 10):
		var r := rng.randf_range(0.0, 1.0)
		var ang := rng.randf_range(0.0, TAU)
		var px := gx + cos(ang) * r * (h + 1.0)
		var pz := zc + sin(ang) * r * ((R_dis + 0.6) if sin(ang) > 0.0 else (R_ic + 0.4))
		var sc := rng.randf_range(0.35, 1.1)
		var yy := float(yuz.call(px, pz)) + sc * 0.16
		kl.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6))).scaled(Vector3(sc * 1.3, sc * 0.7, sc)), Vector3(px, yy, pz)))
	Scenery.scatter(root, KULE.kaya_mesh(), kl, [], load("res://scripts/world/ist/sur_gorunus.gd").kaya_tas_mat())      # TUR-7: kaya üstünde blok deseni yok
	ag.mesh_ekle(root, KULE._tas_mat(stone.darkened(0.05), lod), "GedikBeden")
	if lod == 1:
		return
	# stauroma: dış surun peribolos yüzü boyunca toprak dolu fıçılar, arkada kazıklı toprak set
	var zs := zo0 - 1.4
	var bx := gx - h + 0.6
	while bx < gx + h - 0.4:
		IstSurlarAyrinti._barrel(root, Vector3(bx, 0.0, zs + rng.randf_range(-0.15, 0.15)))
		bx += 0.95
	var tset := Props.ball(root, 0.5, Vector3(gx, 0.5, zs - 1.3), Color("5e4c36"), Vector3(GEDIK_W + 1.0, 1.4, 2.6), 8)
	tset.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if not _kesimde(root):
		Props.make_solid(tset, 0.96)
		# kazık sırası: iki yandan da aşılmaz (kazık boyu 2,5 m)
		carp_only = true
		_s(root, Vector3(gx - h, 0.0, zs + 0.55), Vector3(gx + h, 2.5, zs + 0.85), stone, "", lod, true)
		carp_only = false
	for i in int(GEDIK_W / 0.55):
		var kx := gx - h + 0.3 + i * 0.55
		Props.cyl(root, 0.07, 2.4, Vector3(kx, 1.4, zs + 0.7), C_WOOD.darkened(0.2), Vector3(-28.0 + rng.randf_range(-5.0, 5.0), 0, rng.randf_range(-4.0, 4.0)), 5, 0.02)
	# yürüme tahtası
	var yk := OH
	for sx: float in [-1.0, 0.0, 1.0]:
		var px2 := gx + sx * (h - 0.8)
		for sz: float in [zo0 + 0.4, zo1 - 0.4]:
			Props.cyl(root, 0.09, yk, Vector3(px2, yk * 0.5, sz), C_WOOD.darkened(0.1), Vector3.ZERO, 6)
		Props.box(root, Vector3(0.18, 0.22, zo1 - zo0), Vector3(px2, yk - 0.22, (zo0 + zo1) * 0.5), C_WOOD.darkened(0.15))
	for i in 7:
		var pz2 := zo0 + 0.25 + i * (zo1 - zo0 - 0.5) / 6.0
		Props.box(root, Vector3(GEDIK_W + 0.6, 0.07, 0.3), Vector3(gx + rng.randf_range(-0.1, 0.1), yk - 0.07, pz2), C_WOOD.lightened(0.04 * (i % 2)), Vector3(0, rng.randf_range(-0.8, 0.8), 0))
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(GEDIK_W + 0.6, 0.12, zo1 - zo0)
	body.set_meta("adim", "wood")
	cs.shape = bs
	body.add_child(cs)
	body.position = Vector3(gx, yk - 0.06, (zo0 + zo1) * 0.5)
	root.add_child(body)
	if root.is_inside_tree():
		gedik_dunya.append(root.global_transform * Vector3(gx, 0.0, zo1))


# ------------------------------------------------------------------ KAYIT

## Gerçek konumlar: CityGeo.ANCHORS (romanos, pege, golden_gate, harisios) ve aralarındaki doğrusal kestirimler.
static func catalog() -> Array:
	var bearing := func(a: Vector2, b: Vector2) -> float:
		# a'dan b'ye giden hattın (güneyden kuzeye gidiş) tersi: +x ekseni güneye bakar
		var v := b - a
		var br := rad_to_deg(atan2(v.x, v.y))
		return fposmod(br + 180.0, 360.0)
	var gg := Vector2(-4838.49, -1636.40)
	var pg := Vector2(-5241.70, -434.15)
	var rm := Vector2(-4939.29, 1113.20)
	var hz := Vector2(-3771.67, 2337.72)
	var yon_s: float = bearing.call(gg, pg)
	var yon_m: float = bearing.call(pg, rm)
	var yon_k: float = bearing.call(rm, hz)
	var out: Array = []
	out.append(_cat("sur", "Theodosius kara surları (hat)", pg.x, pg.y + 300.0, Vector3(50.0, 19.0, 5700.0), yon_m, "saglam", "sur", Vector3(0, 28.0, 0), 60.0, true))
	out.append(_cat("altin_kapi", "Altın Kapı (Chryseia Pyle)", gg.x, gg.y, Vector3(44.0, 21.0, 50.0), yon_s, "kapali", "kapi", Vector3(0, 30.0, 4.0), 40.0, true))
	out.append(_cat("ksylokerkos", "Ksylokerkos Kapısı (Belgrad)", lerpf(gg.x, pg.x, 0.45), lerpf(gg.y, pg.y, 0.45), Vector3(40.0, 19.0, 50.0), yon_s, "kapali", "kapi", Vector3(0, 28.0, 4.0), 36.0, false))
	out.append(_cat("pege", "Pege Kapısı (Silivri)", pg.x, pg.y, Vector3(40.0, 19.0, 50.0), yon_m, "saglam", "kapi", Vector3(0, 28.0, 4.0), 36.0, true))
	out.append(_cat("rhegion", "Rhegion Kapısı (Mevlevihane)", lerpf(pg.x, rm.x, 0.45), lerpf(pg.y, rm.y, 0.45), Vector3(40.0, 19.0, 50.0), yon_m, "saglam", "kapi", Vector3(0, 28.0, 4.0), 36.0, false))
	out.append(_cat("mesoteikhion", "Mesoteikhion (Lykos vadisi, alçalan kesim)", rm.x + 60.0, rm.y - 170.0, Vector3(80.0, 19.0, 50.0), yon_m, "harap", "sur", Vector3(0, 28.0, 0), 50.0, true))
	out.append(_cat("romanos", "Aziz Romanos Kapısı (Topkapı)", rm.x, rm.y, Vector3(48.0, 21.0, 50.0), yon_k, "harap", "kapi", Vector3(0, 30.0, 4.0), 44.0, true))
	out.append(_cat("pempton", "Pempton Kapısı (Sulukule)", lerpf(rm.x, hz.x, 0.45), lerpf(rm.y, hz.y, 0.45), Vector3(36.0, 19.0, 50.0), yon_k, "harap", "kapi", Vector3(0, 28.0, 4.0), 36.0, false))
	out.append(_cat("kharisios", "Kharisios Kapısı (Edirnekapı)", hz.x, hz.y, Vector3(48.0, 22.0, 52.0), yon_k, "harap", "kapi", Vector3(0, 30.0, 4.0), 44.0, true))
	out.append(_cat("kaligaria", "Kaligaria Kapısı (Eğrikapı)", hz.x + 180.0, hz.y + 360.0, Vector3(30.0, 18.0, 22.0), yon_k + 20.0, "saglam", "kapi", Vector3(0, 26.0, 2.0), 30.0, false))
	out.append(_cat("kerkoporta", "Kerkoporta (küçük kapı)", hz.x + 90.0, hz.y + 170.0, Vector3(20.0, 16.0, 22.0), yon_k + 10.0, "saglam", "kapi", Vector3(0, 24.0, 2.0), 26.0, true))
	return out


static func _cat(id: String, ad: String, e: float, n: float, olcu: Vector3, yon: float, durum: String, tur: String, bakis: Vector3, r: float, gorev: bool) -> Dictionary:
	return {
		"id": id, "ad": ad, "dogu_m": e, "kuzey_m": n, "gercek_olcu": olcu, "yon_derece": yon,
		"durum": durum, "tur": tur, "bakis": bakis, "bakis_r": r, "gorev": gorev,
	}


## Hat boyunca dayanak noktaları (gerçek doğu, kuzey) — şehir kurucusu sur dilimlerini bunların arasına dizer.
static func route() -> Array:
	return [
		["marmara", Vector2(-4838.49, -2100.0)], ["altin_kapi", Vector2(-4838.49, -1636.40)],
		["pege", Vector2(-5241.70, -434.15)], ["romanos", Vector2(-4939.29, 1113.20)],
		["kharisios", Vector2(-3771.67, 2337.72)], ["blakherna", Vector2(-3326.46, 2816.40)],
	]


# ------------------------------------------------------------------ DİLİM (hat)

static func build_run(host: Node3D, uzunluk: float = 110.0, k: float = 0.5, lod: int = 0, tohum: int = 1453) -> void:
	_run(host, uzunluk, k, lod, tohum, {"ad": "SurDilimi"})


static func build_sur(host: Node3D, k: float = 0.5, lod: int = 0) -> void:
	build_run(host, maxf(110.0 * k, 90.0), k, lod, 1453)


static func perches_sur(k: float = 0.5) -> Array:
	return _perches(maxf(110.0 * k, 90.0), k, 1453, {})


static func climbs_sur(k: float = 0.5) -> Array:
	return _climbs(maxf(110.0 * k, 90.0), k, 1453, {})


static func _perches(L: float, k: float, seed: int, o: Dictionary) -> Array:
	var lay := _layout(L, k, seed, o)
	var d: Dictionary = lay["d"]
	var out: Array = []
	var itx: Array = lay["itx"]
	if itx.size() > 0:
		out.append(Vector3(float(itx[0]["x"]), float(d["HT"]) + 0.02, 0.5 * (float(d["T"]) * 0.5 + float(d["TP"]) - float(d["T"]) * 0.5)))
	if itx.size() > 1:
		var last: Dictionary = itx[itx.size() - 1]
		out.append(Vector3(float(last["x"]), float(d["HT"]) + 0.02, 0.5 * float(d["TP"])))
	var otx: Array = lay["otx"]
	if otx.size() > 0:
		out.append(Vector3(float(otx[0]), float(d["OTH"]) + 0.02, float(d["zo0"]) + 0.5 * (float(d["OT"]) + float(d["OTP"]))))
	out.append(Vector3(0.0, float(d["HW"]) + 0.02, 0.0))
	return out


static func _climbs(L: float, k: float, seed: int, o: Dictionary) -> Array:
	var lay := _layout(L, k, seed, o)
	var d: Dictionary = lay["d"]
	var out: Array = []
	var zi0: float = d["zi0"]
	var zo0: float = d["zo0"]
	if lay.has("in_x0"):
		out.append([Vector3(float(lay["in_x0"]) - 0.6, 0.0, zi0 - 0.9), Vector3(float(lay["in_x1"]) + 0.7, float(d["HW"]), zi0 - 0.9), "basamak"])
		out.append([Vector3(float(lay["in_x1"]) + 0.7, float(d["HW"]), zi0 - 0.9), Vector3(float(lay["in_x1"]) + 0.7, float(d["HW"]), 0.0), "basamak"])
	if lay.has("out_x0"):
		out.append([Vector3(float(lay["out_x0"]) - 0.6, 0.0, zo0 - 0.9), Vector3(float(lay["out_x1"]) + 0.5, float(d["OH"]), zo0 - 0.9), "basamak"])
		out.append([Vector3(float(lay["out_x1"]) + 0.5, float(d["OH"]), zo0 - 0.9), Vector3(float(lay["out_x1"]) + 0.5, float(d["OH"]), (zo0 + float(d["zo1"])) * 0.5), "basamak"])
	# dış kule tepesine sur üstünden merdiven
	var otx: Array = lay["otx"]
	if otx.size() > 0:
		var cx := float(otx[0])
		var lt := ceili(float(d["OTH"] - d["OH"]) / STEP_RISE)
		var zc := (zo0 + float(d["zo1"])) * 0.5
		out.append([Vector3(cx - float(d["OTW"]) * 0.5 - lt * 0.42 - 0.4, float(d["OH"]), zc), Vector3(cx, float(d["OTH"]), zc), "basamak"])
	# hendek: dipten teras ve karşı yakaya rampalar
	if not o.get("hendek", true):
		return out
	var zm0: float = d["zm0"]
	var zm1: float = d["zm1"]
	var MD: float = d["MD"]
	var rl: float = lay["ramp_len"]
	var ax: float = lay["ramp_a_x"]
	var bx: float = lay["ramp_b_x"]
	var rz: float = lay.get("ramp_z", 1.3)
	out.append([Vector3(ax - rl + 1.0, -MD, zm0 + rz), Vector3(ax - 0.3, -0.05, zm0 + rz), "basamak"])
	out.append([Vector3(bx + rl - 1.0, -MD, zm1 - rz), Vector3(bx + 0.3, -0.05, zm1 - rz), "basamak"])
	return out


# ------------------------------------------------------------------ KAPILAR VE ÖZEL KESİMLER

const OPTS := {
	"altin_kapi": {"ad": "AltinKapi", "gw": 6.4, "gh": 5.2, "kapali": true, "mermer": true, "bigw": 1.5, "bigp": 1.3, "tas": Color("e0d7c3"), "hasar": 0.3},
	"ksylokerkos": {"ad": "Ksylokerkos", "gw": 3.6, "gh": 3.4, "kapali": true, "bigw": 1.1, "bigp": 1.0, "hasar": 0.7},
	"pege": {"ad": "Pege", "gw": 4.2, "gh": 4.2, "bigw": 1.3, "bigp": 1.2, "hasar": 1.0},
	"rhegion": {"ad": "Rhegion", "gw": 4.0, "gh": 4.0, "bigw": 1.2, "bigp": 1.5, "hasar": 0.6},
	"romanos": {"ad": "AzizRomanos", "gw": 5.0, "gh": 4.6, "bigw": 1.5, "bigp": 1.4, "koridor": true, "hasar": 2.0},
	"pempton": {"ad": "Pempton", "gw": 3.6, "gh": 3.6, "bigw": 1.0, "bigp": 1.0, "hasar": 2.2},
	"kharisios": {"ad": "Kharisios", "gw": 5.0, "gh": 4.4, "bigw": 1.3, "bigp": 1.7, "hasar": 1.6},
	"kaligaria": {"ad": "Kaligaria", "gw": 3.4, "gh": 3.4, "bigw": 0.9, "bigp": 0.9, "hendek": false, "hasar": 0.6},
	"kerkoporta": {"ad": "Kerkoporta", "gw": 2.6, "gh": 2.8, "bigw": 0.8, "bigp": 0.8, "hendek": false, "hasar": 0.4},
	"mesoteikhion": {"ad": "Mesoteikhion", "hasar": 3.0},
}


static func _gate_len(id: String, k: float) -> float:
	return maxf(150.0 * k, 90.0) if id != "mesoteikhion" else maxf(190.0 * k, 110.0)


static func _build_id(host: Node3D, id: String, k: float, lod: int) -> void:
	_run(host, _gate_len(id, k), k, lod, 1000 + id.hash() % 997, OPTS[id])


static func _perches_id(id: String, k: float) -> Array:
	return _perches(_gate_len(id, k), k, 1000 + id.hash() % 997, OPTS[id])


static func _climbs_id(id: String, k: float) -> Array:
	return _climbs(_gate_len(id, k), k, 1000 + id.hash() % 997, OPTS[id])


static func build_altin_kapi(host: Node3D, k: float = 0.5, lod: int = 0) -> void:
	_build_id(host, "altin_kapi", k, lod)
static func perches_altin_kapi(k: float = 0.5) -> Array:
	return _perches_id("altin_kapi", k)
static func climbs_altin_kapi(k: float = 0.5) -> Array:
	return _climbs_id("altin_kapi", k)

static func build_ksylokerkos(host: Node3D, k: float = 0.5, lod: int = 0) -> void:
	_build_id(host, "ksylokerkos", k, lod)
static func perches_ksylokerkos(k: float = 0.5) -> Array:
	return _perches_id("ksylokerkos", k)
static func climbs_ksylokerkos(k: float = 0.5) -> Array:
	return _climbs_id("ksylokerkos", k)

static func build_pege(host: Node3D, k: float = 0.5, lod: int = 0) -> void:
	_build_id(host, "pege", k, lod)
static func perches_pege(k: float = 0.5) -> Array:
	return _perches_id("pege", k)
static func climbs_pege(k: float = 0.5) -> Array:
	return _climbs_id("pege", k)

static func build_rhegion(host: Node3D, k: float = 0.5, lod: int = 0) -> void:
	_build_id(host, "rhegion", k, lod)
static func perches_rhegion(k: float = 0.5) -> Array:
	return _perches_id("rhegion", k)
static func climbs_rhegion(k: float = 0.5) -> Array:
	return _climbs_id("rhegion", k)

static func build_romanos(host: Node3D, k: float = 0.5, lod: int = 0) -> void:
	_build_id(host, "romanos", k, lod)
static func perches_romanos(k: float = 0.5) -> Array:
	return _perches_id("romanos", k)
static func climbs_romanos(k: float = 0.5) -> Array:
	return _climbs_id("romanos", k)

static func build_pempton(host: Node3D, k: float = 0.5, lod: int = 0) -> void:
	_build_id(host, "pempton", k, lod)
static func perches_pempton(k: float = 0.5) -> Array:
	return _perches_id("pempton", k)
static func climbs_pempton(k: float = 0.5) -> Array:
	return _climbs_id("pempton", k)

static func build_kharisios(host: Node3D, k: float = 0.5, lod: int = 0) -> void:
	_build_id(host, "kharisios", k, lod)
static func perches_kharisios(k: float = 0.5) -> Array:
	return _perches_id("kharisios", k)
static func climbs_kharisios(k: float = 0.5) -> Array:
	return _climbs_id("kharisios", k)

static func build_kaligaria(host: Node3D, k: float = 0.5, lod: int = 0) -> void:
	_build_id(host, "kaligaria", k, lod)
static func perches_kaligaria(k: float = 0.5) -> Array:
	return _perches_id("kaligaria", k)
static func climbs_kaligaria(k: float = 0.5) -> Array:
	return _climbs_id("kaligaria", k)

static func build_kerkoporta(host: Node3D, k: float = 0.5, lod: int = 0) -> void:
	_build_id(host, "kerkoporta", k, lod)
static func perches_kerkoporta(k: float = 0.5) -> Array:
	return _perches_id("kerkoporta", k)
static func climbs_kerkoporta(k: float = 0.5) -> Array:
	return _climbs_id("kerkoporta", k)

static func build_mesoteikhion(host: Node3D, k: float = 0.5, lod: int = 0) -> void:
	_build_id(host, "mesoteikhion", k, lod)
static func perches_mesoteikhion(k: float = 0.5) -> Array:
	return _perches_id("mesoteikhion", k)
static func climbs_mesoteikhion(k: float = 0.5) -> Array:
	return _climbs_id("mesoteikhion", k)


## Kimlikle çağrı (önizleme ve şehir kurucusu için)
static func build_by_id(host: Node3D, id: String, k: float = 0.5, lod: int = 0) -> void:
	if id == "sur":
		build_sur(host, k, lod)
	else:
		_build_id(host, id, k, lod)
