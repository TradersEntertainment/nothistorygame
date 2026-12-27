extends RefCounted
## OTURTMA: sur dibi temas kuşağı (surlar.gd _run çağırır; dilim yerel çerçevesi: x sur boyunca, +z dışarı, y 0 = dilim
## tabanı, dış bölge y = dy). Kutu / piramit YOK (kalite notu 32).
##  - etek: her duvar yüzünün ve her kule kaidesinin dibinde 3–6 m'lik yığılmış toprak / moloz eteği (0,3–0,8 m, düzensiz;
##    iç ucu duvarın içinden çıkar, dış ucu arazinin 3 cm altına iner: dikiş yok). Köşe rengi: duvar dibinde koyu temas
##    gölgesi (sahte AO), taş tozu, çıplak toprak; uçta arazinin kendi köşe rengi (aynı 6 m ızgaradan, aynı malzeme).
##  - dip bandı: duvarın alt 1,5 m'si toprak sıçraması, nem ve yosunla koyulaşır (yukarı doğru seyrelen benekli geçiş).
##  - sur dibi bitkisi ve döküntü: ot öbeği (ince yapraklı tutam), düşmüş taş (düzensiz kaya), çalı (düzensiz yuvarlak öbek),
##    çamur lekesi (etek köşe renginde).

const OTURTMA := preload("res://scripts/world/ist/sur_oturtma.gd")
const KULE := preload("res://scripts/world/ist/sur_kule.gd")
const KUME := preload("res://scripts/level/agac_kume.gd")

static var _ot: ArrayMesh
static var _cali: ArrayMesh
static var _bant_mat: ShaderMaterial
static var _ot_mat: StandardMaterial3D
static var _tas_mat: StandardMaterial3D
static var _etek_mat: ShaderMaterial


## Arazinin malzemesi (aynı palet / desen) ama kıyı bandı kapalı: etek ağı dilimin yerel uzayında (y ≈ 0), gölgelendirici
## onu deniz kıyısı sanıp ıslak/köpüklü boyuyordu
static func etek_malzeme() -> ShaderMaterial:
	if _etek_mat == null:
		_etek_mat = (load("res://scripts/level/zemin.gd").v2_malzeme() as ShaderMaterial).duplicate()
		_etek_mat.set_shader_parameter("su_y", -10000.0)
		# yerel uzaydaki aşınma maskesi ve kıyı ipucu etekte anlamsız (dilim yerel y ≈ 0): kapalı
		_etek_mat.set_shader_parameter("asinma_acik", 0.0)
	return _etek_mat



## Taş döşemenin dünya dikdörtgeni: etek bunun üstünde kırıntılı biter (sahne: döşemeyi kuran düğüm; o gidince kapanır)
static func doseme(sahne: Node, r: Rect2, y := 0.0) -> void:
	var m := etek_malzeme()
	m.set_shader_parameter("doseme", Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
	m.set_shader_parameter("doseme_y", y)
	sahne.tree_exiting.connect(func() -> void: m.set_shader_parameter("doseme", Vector4.ZERO))


static var sayac := {"etek": 0, "ucgen": 0}


static func _h(a: int, b: int) -> float:
	var h := (a * 73856093) ^ (b * 19349663)
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h & 0xffff) / 65535.0


## Arazinin LOD 0 ağındaki köşe rengi (aynı 6 m ızgara, aynı üçgen bölümü, aynı ışık düzeltmesi): etek ucu araziyle dikişsiz
static func arazi_renk(x: float, z: float) -> Color:
	var cell := 6.0
	var i := floori(x / cell)
	var j := floori(z / cell)
	var fx := x / cell - i
	var fz := z / cell - j
	var c00 := _kose(i * cell, j * cell)
	var c10 := _kose((i + 1) * cell, j * cell)
	var c01 := _kose(i * cell, (j + 1) * cell)
	var c11 := _kose((i + 1) * cell, (j + 1) * cell)
	# üçgenler: (a, a+1, a+W) ve (a+1, a+W+1, a+W): köşegen (i+1, j) – (i, j+1)
	if fx + fz <= 1.0:
		return c00 + (c10 - c00) * fx + (c01 - c00) * fz
	return c11 + (c01 - c11) * (1.0 - fx) + (c10 - c11) * (1.0 - fz)


static func _kose(x: float, z: float) -> Color:
	var kr: Array = OTURTMA.renk(x, z)
	var c: Color = kr[0] if float(kr[1]) > 0.0 else OTURTMA.R_TOPRAK
	# TUR-6: etek çıplak toprak (köşe alfası = çıplaklık; arazinin aynı ipucu)
	var cp := float(kr[2]) if kr.size() > 2 and float(kr[1]) > 0.0 else 0.9
	return Color.from_hsv(c.h, clampf(c.s * 1.25, 0.0, 1.0), c.v * 0.8, 1.0 - maxf(cp, 0.8))


## Kesim sahnesinde (dünya dışı) zemin levhasının rengi ve alfası (sur_gorunus.gd _levha ile aynı kural)
static func _kesim_renk(x: float, z: float, w: float) -> Color:
	var rc: Array = load("res://scripts/world/ist/sur_gorunus.gd").zemin_renk(x, z, w)
	var c: Color = rc[0]
	c.a = 1.0 - float(rc[1])
	return c


static func _isik(c: Color) -> Color:
	return Color.from_hsv(c.h, clampf(c.s * 1.25, 0.0, 1.0), c.v * 0.8)


## Bir yüz çizgisi: yerel (x0..x1) boyunca z = zf, etek s yönünde (+1 / −1) uzar; y taban; en: [en_min, en_max];
## kes: atlanacak x aralıkları
## TUR-13 duz: [[a, b], …] aralıklarında etek KESİLMEZ, yassılaşır (yükseklik 0; iki yanda 2,5 m'de eski boyuna çıkar):
## iç poterna önü (kapı toprağa iner, eteğin kesik ucu "kutu kenarlı basamak" bırakmaz)
static func yuz(e: Dictionary, x0: float, x1: float, zf: float, s: float, y: float, en_min: float, en_max: float, kes: Array, duz: Array = []) -> void:
	var lod: int = e["lod"]
	var adim := 1.5 if lod == 0 else 6.0
	var n := maxi(1, int(ceil((x1 - x0) / adim)))
	var row_prev: Array = []
	var prev_ok := false
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		var ok := true
		for k: Array in kes:
			if x > float(k[0]) - 0.6 and x < float(k[1]) + 0.6:
				ok = false
		var row: Array = []
		if ok:
			var tohum: int = e["tohum"]
			var hx := _h(tohum + roundi(x * 3.0), roundi(zf * 7.0))
			var hx2 := _h(tohum * 3 + roundi(x * 1.7), 11)
			var W := lerpf(en_min, en_max, 0.5 + 0.5 * sin(x * 0.37 + tohum) * 0.6 + (hx - 0.5) * 0.5)
			W = clampf(W, en_min, en_max)
			var h0 := 0.3 + 0.5 * clampf(0.5 + 0.5 * sin(x * 0.21 + tohum * 1.3) + (hx2 - 0.5) * 0.6, 0.0, 1.0)
			# TUR-9: kesik aralığın (kule, kapı, poterna) kıyısında etek birden bitiyordu: kesitin yüksekliği ve eni
			# 3 m'de sıfıra iner (gece D4'te "kutu kenarlı zemin basamağı")
			var dk := INF
			for k: Array in kes:
				dk = minf(dk, minf(absf(x - (float(k[0]) - 0.6)), absf(x - (float(k[1]) + 0.6))))
			var ink := smoothstep(0.0, 3.0, dk)
			# Kesimin uçları: komşu kesim başka tohumla kuruluyor, iki eteğin boyu tutmuyor, arada altı görünen dik bir
			# yarık kalıyordu (21, x −32). İki uçta aynı boya ve ene iner
			var ucta := smoothstep(0.0, 3.0, minf(x - x0, x1 - x))
			h0 = lerpf(0.42, h0, ucta)
			W = lerpf((en_min + en_max) * 0.5, W, ucta)
			h0 *= ink
			for k: Array in duz:
				var dd := maxf(float(k[0]) - x, x - float(k[1]))
				h0 *= smoothstep(0.0, 2.5, dd)
			W = maxf(W * lerpf(0.45, 1.0, ink), 0.5)
			for cc: float in [-0.35, 0.0, 0.35, 0.8, W * 0.45, W * 0.7, W]:
				var t := clampf(cc / W, 0.0, 1.0)
				var yy := h0 + 0.05 if cc < 0.0 else h0 * pow(1.0 - t, 1.6) * (1.0 + (_h(roundi(x * 5.0), roundi(cc * 9.0)) - 0.5) * 0.3 * ucta)
				if cc >= W:
					yy = -0.03
				row.append([cc, yy])
		if ok and prev_ok and IstSurlar._ic((float(e["_px"]) + x) * 0.5):
			_serit(e, row_prev, row, float(e["_px"]), x, zf, s, y)
		row_prev = row
		prev_ok = ok
		e["_px"] = x


## Etek şeridi: iki kesit arası (yerel)
static func _serit(e: Dictionary, ra: Array, rb: Array, xa: float, xb: float, zf: float, s: float, y: float) -> void:
	var pts: Array = []
	for r: Array in [ra, rb]:
		var xx := xa if r == ra else xb
		var row: Array = []
		for p: Array in r:
			row.append(Vector3(xx, y + float(p[1]), zf + s * float(p[0])))
		pts.append(row)
	_doldur(e, pts, s)


## İki kesit satırını (aynı sayıda nokta) üçgenler; köşe rengi duvardan uzaklığa göre
static func _doldur(e: Dictionary, pts: Array, s: float) -> void:
	var st: SurfaceTool = e["st"]
	var xf: Transform3D = e["xf"]
	var dunya: bool = e["dunya"]
	var ra: Array = pts[0]
	var rb: Array = pts[1]
	var m := ra.size()
	var cols: Array = []
	for r: Array in [ra, rb]:
		var cr: Array = []
		var w0: Vector3 = r[0]
		for k in m:
			var v: Vector3 = r[k]
			var dd := Vector2(v.x - w0.x, v.z - w0.z).length() - 0.35
			var wv := xf * v
			var hz := _h(roundi(wv.x * 2.0), roundi(wv.z * 2.0))
			var col: Color
			# TUR-9: uçtaki zemin rengi kesimde de zeminin kendi paletinden (sur_gorunus.zemin_renk; kesim levhası aynı
			# işlevle boyanır: eskiden sabit toprak rengi → Bölüm 21 an_01'de gri/kahve DÜZ KENARLI YAMA)
			var uc: Color = arazi_renk(wv.x, wv.z) if dunya else _kesim_renk(wv.x + float(e.get("ox", 0.0)), wv.z, dd + 0.35)
			if k == m - 1:
				col = uc
				if e.has("ince") and dunya:      # görünen ince etek uçta arazinin otuna karışır (kahverengi testere dişi kenar)
					var kr: Array = OTURTMA.renk(wv.x, wv.z)
					if kr.size() > 2 and float(kr[1]) > 0.0:
						col.a = 1.0 - float(kr[2])
			else:
				var toz := OTURTMA.R_TOZ.lerp(OTURTMA.R_TOPRAK, hz * 0.7)
				if hz > 0.78:
					toz = toz.lerp(OTURTMA.R_KOYU, 0.6)          # çamur lekesi
				col = _isik(toz)
				var tk := clampf((dd - 0.6) / 2.4, 0.0, 1.0)
				col = col.lerp(uc, tk)
				# sahte AO: duvarın dibinde koyu temas gölgesi (TUR-9: daha az; gece kenarı kutu gibi koyu çiziyordu)
				var ao := lerpf(0.68, 1.0, smoothstep(0.0, 1.4, dd))
				col = Color(col.r * ao, col.g * ao, col.b * ao)
				# TUR-9: köşe alfası = 1 − çıplaklık (zemin_v2). Etek gövdesi alfa 1 (otlu desen) kalıyordu, çevresindeki
				# zemin çıplak (≤ 0,2): etek AYRI DESENLİ düz kenarlı yama okunuyordu. Duvar dibinde çıplak, uca doğru zeminin
				# kendi değerine.
				col.a = lerpf(0.04, uc.a, tk)
			cr.append(col)
		cols.append(cr)
	if e.has("ince"):
		_ince(e["ince"], xf, ra, rb, cols)
	for k in m - 1:
		var a: Vector3 = ra[k]
		var b: Vector3 = ra[k + 1]
		var c: Vector3 = rb[k]
		var d: Vector3 = rb[k + 1]
		var u0 := _yatis(k, m)
		var u1 := _yatis(k + 1, m)
		_tri(st, a, b, c, cols[0][k], cols[0][k + 1], cols[1][k], u0, u1, u0)
		_tri(st, b, d, c, cols[0][k + 1], cols[1][k + 1], cols[1][k], u1, u1, u0)
		e["n"] = int(e["n"]) + 2
	# saçılan döküntü ve bitki (yalnız yakın)
	if int(e["lod"]) == 0:
		var x := (ra[0] as Vector3).x
		var tohum: int = e["tohum"]
		for q in 3:
			var hz := _h(tohum + roundi(x * 7.0), q * 17 + roundi((ra[0] as Vector3).z * 3.0))
			var hz2 := _h(tohum * 5 + roundi(x * 3.0), q * 31 + 7)
			var k := clampi(1 + int(hz2 * (m - 3)), 1, m - 2)
			var p := (ra[k] as Vector3).lerp(rb[k], hz)
			var tt := (hz * 7.0) - floorf(hz * 7.0)
			if q == 0 and hz2 < 0.55:
				(e["ot"] as Array).append(Transform3D(Basis(Vector3.UP, hz * TAU).scaled(Vector3.ONE * (0.6 + 0.7 * tt)), p - Vector3(0, 0.05, 0)))
			elif q == 1 and hz2 < 0.3:
				var sc := 0.25 + 0.45 * tt
				(e["tas"] as Array).append(Transform3D(Basis.from_euler(Vector3(hz * 3.0, hz2 * 6.0, tt)).scaled(Vector3(sc * 1.3, sc * 0.65, sc)), p + Vector3(0, sc * 0.12, 0)))
			elif q == 2 and hz2 < 0.12:
				var sc2 := 0.7 + 0.8 * tt
				(e["cali"] as Array).append(Transform3D(Basis(Vector3.UP, hz2 * TAU).scaled(Vector3(sc2, sc2 * (0.7 + 0.3 * hz), sc2)), p - Vector3(0, 0.08, 0)))


## Döşemenin üstüne yayılan eteğin görünen ağı (hub, 8y): kesitler arası beşe bölünür, dış yarısı gürültüyle iner çıkar;
## toprak taşın üstünde cetvelle kesilmiş üçgen değil, düzensiz bir kıyıyla biter. Çarpışma kaba ağda kalır.
static func _ince(st: SurfaceTool, xf: Transform3D, ra: Array, rb: Array, cols: Array) -> void:
	var m := ra.size()
	var N := 5
	var p: Array = []
	var c: Array = []
	for q in N + 1:
		var t := float(q) / N
		var pr: Array = []
		var cr: Array = []
		for k in m:
			var v := (ra[k] as Vector3).lerp(rb[k], t)
			var w := xf * v
			var g := sin(w.x * 2.3 + w.z * 1.1) * 0.4 + sin(w.x * 1.2 - w.z * 3.1 + 1.3) * 0.35 + sin(w.x * 5.9 + w.z * 4.7) * 0.25
			v.y += g * [0.0, 0.0, 0.01, 0.03, 0.07, 0.085, 0.0][mini(k, 6)]
			pr.append(v)
			cr.append((cols[0][k] as Color).lerp(cols[1][k], t))
		p.append(pr)
		c.append(cr)
	for q in N:
		for k in m - 1:
			var u0 := _yatis(k, m)
			var u1 := _yatis(k + 1, m)
			_tri(st, p[q][k], p[q][k + 1], p[q + 1][k], c[q][k], c[q][k + 1], c[q + 1][k], u0, u1, u0)
			_tri(st, p[q][k + 1], p[q + 1][k + 1], p[q + 1][k], c[q][k + 1], c[q + 1][k + 1], c[q + 1][k], u1, u1, u0)


## Eteğin ucu arazinin ışığını alır (normal yukarı döner): alçak güneşte dışa eğik uç kararıp aydınlık arazide testere dişi
## gibi üçgen üçgen seçiliyordu (12b şafağı). Renk zaten aynıydı.
## Uç köşesi (son satır) 10 döner: _tri onu tam yatık sayar ve UV2 ile işaretler (kırıntı yalnız son şeritte)
static func _yatis(k: int, m: int) -> float:
	if k >= m - 1:
		return 10.0
	return smoothstep(0.35, 0.80, float(k) / maxf(m - 1, 1))


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, ua := 0.0, ub := 0.0, uc := 0.0) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-10:
		return
	if n.y > 0.0:
		var t := b
		b = c
		c = t
		var tc := cb
		cb = cc
		cc = tc
		var tu := ub
		ub = uc
		uc = tu
	var nn := -(b - a).cross(c - a).normalized()
	for p in [[a, ca, ua], [b, cb, ub], [c, cc, uc]]:
		st.set_color(p[1])
		st.set_uv2(Vector2(1.0 if float(p[2]) > 5.0 else 0.0, 0.0))      # uç: gölgelendirici kırıntılayarak bitirir (zemin_v2 "uc")
		st.set_normal(nn.lerp(Vector3.UP, minf(p[2], 1.0)).normalized())
		st.add_vertex(p[0])


## Kule kaidesinin çevresinde etek (plan çokgeni, y taban; arka kenarlar (duvarın içi) atlanır: zb'den geçen kenar)
## Kule kenarı kapı geçidine mi bakıyor: yan kenar (dış normal x yönünde) ve normal yönünde 1 m ötesi kapı kesiğinin içinde.
static func _kapiya_bakar(a: Vector2, b: Vector2, c2: Vector2, e: Dictionary) -> bool:
	var nk := KULE._dis_normal(a, b, c2)
	if absf(nk.x) <= 0.7:
		return false
	var mx := (a.x + b.x) * 0.5 + nk.x
	for kk: Array in e.get("kapi", []):
		if mx > float(kk[0]) and mx < float(kk[1]):
			return true
	return false


static func kule(e: Dictionary, poly: PackedVector2Array, y: float, ic_z: float, s: float) -> void:
	var n := poly.size()
	var c2 := KULE._merkez(poly)
	if not IstSurlar._ic(c2.x):
		return
	var tohum: int = e["tohum"]
	var W := 3.2
	var lod: int = e["lod"]
	var parca := 3 if lod == 0 else 1
	# TUR-13: iç kule (çokgeni şehir yüzünün 0,15 m önünden başlar; surlar._inner_tower) yan kenarlarının şehir ucu surun
	# içinde kırpılır: köşedeki satır şehir yüzü ile yan kenarın normallerinin ortasına (çapraza) uzanıp şehir yanında
	# üçgen "kama" bırakıyordu (Romanos iç kapısının iki yanı; kule kaidesi şehir yanında artık surun içinde)
	var miny := INF
	for v in poly:
		miny = minf(miny, v.y)
	var ic_kule := s > 0.0 and absf(miny + ic_z + 0.15) < 0.02
	var kirp := -ic_z + 1.0
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		# duvarın içinde kalan kenar (iç yüz) atlanır
		if s > 0.0 and maxf(a.y, b.y) <= ic_z + 0.01 or s < 0.0 and minf(a.y, b.y) >= ic_z - 0.01:
			continue
		# 0.99.126 (göz kontrolü): kapıyı iki yandan tutan kulelerin GEÇİDE bakan yan kenarına etek konmaz. 2,6–4,2 m'lik
		# etek 5 m'lik geçide iki yandan girip ortada çatlakla buluşuyordu (8y ve hub Romanos iç kapısı: geçitte 0,1–0,35 m
		# toprak tümseği; çarpışması da vardı). Ölçüt: kenarın dış normali yönünde 1 m ötesi kapı kesiğinin içinde.
		# Komşu kenar geçide bakıyorsa o uçta normal harmanlanmaz (köşede etek geçide doğru yelpazelenmesin).
		if _kapiya_bakar(a, b, c2, e):
			continue
		var p0 := poly[(i - 1 + n) % n]
		var p3 := poly[(i + 2) % n]
		var na := KULE._dis_normal(a, b, c2) if _kapiya_bakar(p0, a, c2, e) \
			else KULE._dis_normal(p0, a, c2).lerp(KULE._dis_normal(a, b, c2), 0.5).normalized()
		var nb := KULE._dis_normal(a, b, c2) if _kapiya_bakar(b, p3, c2, e) \
			else KULE._dis_normal(a, b, c2).lerp(KULE._dis_normal(b, p3, c2), 0.5).normalized()
		# Komşu kenar geçide bakıp atlandıysa etek o köşede döşemenin altına iner (tam yükseklikte, bıçakla kesilmiş gibi
		# bitiyordu: 12b ve 8y'de taş yolun üstünde düz kenarlı kahverengi levha)
		var sonuk_a := _kapiya_bakar(p0, a, c2, e)
		var sonuk_b := _kapiya_bakar(b, p3, c2, e)
		var ka := a
		var kb := b
		if ic_kule:
			if a.y < kirp and b.y > kirp:
				a = a.lerp(b, (kirp - a.y) / (b.y - a.y))
				na = KULE._dis_normal(poly[i], poly[(i + 1) % n], c2)
			elif b.y < kirp and a.y > kirp:
				b = b.lerp(a, (kirp - b.y) / (a.y - b.y))
				nb = KULE._dis_normal(poly[i], poly[(i + 1) % n], c2)
		for q in parca:
			var t0 := float(q) / parca
			var t1 := float(q + 1) / parca
			var pa := a.lerp(b, t0)
			var pb := a.lerp(b, t1)
			var nra := na.lerp(nb, t0).normalized()
			var nrb := na.lerp(nb, t1).normalized()
			var rows: Array = []
			for side in 2:
				var p := pa if side == 0 else pb
				var nr := nra if side == 0 else nrb
				var hx := _h(tohum + roundi(p.x * 3.0), roundi(p.y * 3.0))
				var h0 := 0.35 + 0.45 * hx
				var Wl := W * (0.8 + 0.5 * hx)
				var ink := 1.0
				if sonuk_a:
					ink = smoothstep(0.0, 2.4, p.distance_to(ka))
				if sonuk_b:
					ink = minf(ink, smoothstep(0.0, 2.4, p.distance_to(kb)))
				h0 *= ink
				var row: Array = []
				for c: float in [-0.5, 0.0, 0.35, 0.8, Wl * 0.5, Wl * 0.75, Wl]:
					var tt := clampf(c / Wl, 0.0, 1.0)
					var yy := h0 + 0.05 if c < 0.0 else h0 * pow(1.0 - tt, 1.6)
					if c >= Wl:
						yy = -0.03
					yy -= 0.05 * (1.0 - ink)
					var pp := p + nr * c
					# SUR-OYUN 4e: merdiven ayak izinde etek yere iner (basamağa taşmaz)
					if c > 0.0 and merdiven_duzelt:
						for yr: Rect2 in e["yasak"]:
							if yr.has_point(pp):
								yy = -0.03
					row.append(Vector3(pp.x, y + yy, pp.y))
				rows.append(row)
			_doldur(e, rows, s)


## Dip bandı (nem, toprak sıçraması, yosun): yüz çizgisi boyunca dikey şerit; gölgelendirici benekli seyreltir
## uc (TUR-9): parçanın ait olduğu düz yüz bölümünün iki ucu; verilirse bant uçlara 1,8 m'de söner (kesik aralıkta birden
## biten koyu bant duvarda "dikdörtgen koyu levha" okunuyordu, gece D4). Köşe rengi kırmızı kanalı = sönme çarpanı.
static func bant(e: Dictionary, a: Vector2, b: Vector2, nr: Vector2, y: float, ofs := 0.03, ust := 1.6, uc: Array = []) -> void:
	var bst: SurfaceTool = e["bst"]
	var L := a.distance_to(b)
	if L < 0.2:
		return
	# pencereli kurulum: yalnız bu pencerenin x aralığındaki parçalar (dilim birkaç işte kurulur)
	if L > 2.5:
		var n := int(ceil(L / 2.0))
		var u2: Array = uc if not uc.is_empty() else []
		for k in n:
			bant(e, a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), nr, y, ofs, ust, u2)
		return
	if not IstSurlar._ic((a.x + b.x) * 0.5):
		return
	var n3 := Vector3(nr.x, 0, nr.y)
	var p0 := Vector3(a.x, y - 0.3, a.y) + n3 * ofs
	var p1 := Vector3(b.x, y - 0.3, b.y) + n3 * ofs
	var u := Vector3(0, ust + 0.3, 0)
	var vs := [p0, p1, p1 + u, p0 + u]
	var uv := [Vector2(0, 0), Vector2(L, 0), Vector2(L, ust + 0.3), Vector2(0, ust + 0.3)]
	var sn := [1.0, 1.0]
	if not uc.is_empty():
		for q in 2:
			var pq: Vector2 = a if q == 0 else b
			var du := minf(pq.distance_to(uc[0]), pq.distance_to(uc[1]))
			sn[q] = clampf(du / 1.8, 0.0, 1.0)
	for ix: int in [0, 1, 2, 0, 2, 3]:
		var f: float = sn[0] if ix == 0 or ix == 3 else sn[1]
		bst.set_color(Color(f, 1.0, 1.0, 1.0))
		bst.set_normal(n3)
		bst.set_uv(uv[ix])
		bst.add_vertex(vs[ix])
	# sarım: normal tarafından saat yönü; n3'e göre çevir
	e["bn"] = int(e["bn"]) + 2


## Bant parçasının sönme uçları: dilimin kendi ucu (komşu dilimde devam eder) uç sayılmaz, yalnız kesik aralık kıyısı
static func _uclar(sg: Array, x0: float, x1: float, z: float) -> Array:
	var a := Vector2(float(sg[0]), z) if float(sg[0]) > x0 + 0.01 else Vector2(-1e6, z)
	var b := Vector2(float(sg[1]), z) if float(sg[1]) < x1 - 0.01 else Vector2(1e6, z)
	return [a, b]


static func _bant_malzeme() -> ShaderMaterial:
	if _bant_mat != null:
		return _bant_mat
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, specular_disabled, blend_mix, depth_draw_never;
uniform vec3 camur : source_color = vec3(0.30, 0.26, 0.20);
uniform vec3 yosun : source_color = vec3(0.27, 0.30, 0.17);
varying vec3 wp;
float hs(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float gn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hs(i), hs(i + vec2(1, 0)), f.x), mix(hs(i + vec2(0, 1)), hs(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float h = UV.y - 0.3;                   // zeminden yükseklik (m; bant zeminin 0,3 m altından başlar)
	vec2 q = vec2(UV.x, UV.y);
	float n = gn(q * vec2(1.3, 2.1)) * 0.5 + gn(q * vec2(4.7, 6.1)) * 0.3 + gn(q * vec2(13.0, 11.0)) * 0.2;
	// TUR-7 (ikinci geçiş): benek/kesik (discard) YOK: sert kenarlı benekler gece "siyah tırtıklı bant" okunuyordu.
	// Yumuşak geçişli ıslak-toz taban lekesi: dipte yoğun, düzensiz bir üst sınırla (0,5–1,4 m) yukarı doğru söner.
	float ust = 0.55 + 0.85 * gn(vec2(UV.x * 0.45, 7.0)) + (n - 0.5) * 0.35;
	float a = 1.0 - smoothstep(0.0, ust, max(h, 0.0));
	a *= a;
	a *= 0.62 * (0.75 + 0.25 * n);
	a *= COLOR.r;      // TUR-9: kesik aralık kıyısında söner
	float ym = smoothstep(0.55, 0.85, gn(q * vec2(0.9, 1.6))) * (1.0 - smoothstep(0.1, 0.7, h));
	vec3 c = mix(camur, yosun, ym * 0.7);
	c *= 0.9 + 0.2 * gn(q * 5.0);
	ALBEDO = c;
	ALPHA = a;
	ROUGHNESS = 1.0;
}
"""
	_bant_mat = ShaderMaterial.new()
	_bant_mat.shader = sh
	return _bant_mat


## Ot öbeği: 14 ince yaprak, boyları karışık; her biri dipten dik çıkıp ucunda kıvrılır, kimi kurumuş (7 geniş düz üçgendi:
## duvar dibinde kâğıttan kesilmiş sarı yıldız gibi duruyordu)
static func ot_mesh() -> ArrayMesh:
	if _ot != null:
		return _ot
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 14:
		var a := TAU * k / 14.0 * 2.0 + _h(k, 3) * 1.3
		var r := 0.015 + 0.085 * _h(k, 5)
		var yon := Vector3(cos(a), 0.0, sin(a))
		var base := yon * r
		var hgt := 0.16 + 0.42 * _h(k, 7) * _h(k, 7) + 0.06 * _h(k, 13)
		var egim := hgt * (0.22 + 0.55 * _h(k, 9))
		var yb := a + (_h(k, 11) - 0.5) * 1.6
		var side := Vector3(-sin(yb), 0.0, cos(yb)) * (0.0085 + 0.006 * _h(k, 15))
		var orta := base + yon * egim * 0.30 + Vector3(0, hgt * 0.60, 0)
		var tip := base + yon * egim + Vector3(0, hgt * (0.98 - 0.25 * _h(k, 9)), 0)
		var kuru := _h(k, 17) > 0.62
		var c0 := Color(0.36, 0.38, 0.22) if not kuru else Color(0.46, 0.41, 0.27)
		var c1 := Color(0.50, 0.52, 0.32) if not kuru else Color(0.60, 0.54, 0.37)
		var c2 := Color(0.60, 0.60, 0.40) if not kuru else Color(0.68, 0.61, 0.43)
		var nr := (Vector3(0, 0.9, 0) + yon * 0.5).normalized()
		for v: Array in [[base - side, c0], [base + side, c0], [orta + side * 0.8, c1], [base - side, c0], [orta + side * 0.8, c1], [orta - side * 0.8, c1],
				[orta - side * 0.8, c1], [orta + side * 0.8, c1], [tip, c2]]:
			st.set_color(v[1])
			st.set_normal(nr)
			st.add_vertex(v[0])
		for v: Array in [[base + side, c0], [base - side, c0], [orta + side * 0.8, c1], [orta + side * 0.8, c1], [base - side, c0], [orta - side * 0.8, c1],
				[orta + side * 0.8, c1], [orta - side * 0.8, c1], [tip, c2]]:
			st.set_color(v[1])
			st.set_normal(nr)
			st.add_vertex(v[0])
	_ot = st.commit()
	return _ot


## Çalı: üç alçak öbek; içi koyu, dışı sık yaprak kümesi (agac_kume dokusu), dipten çıkan ince dallar. Eskisi düz renkli
## köşeli toplardı ("zeytin yeşili kaya"). Kendi malzemesiyle gelir (Scenery.scatter ve _mm onu kullanır).
static func cali_mesh() -> ArrayMesh:
	if _cali != null:
		return _cali
	var g := KUME.Ag.new()
	var rn := RandomNumberGenerator.new()
	rn.seed = 77
	var y1 := Color("6c7146")      # gölgelendirici rengi 2,2 üsle koyultur: gece yerde kapkara delik gibi okunuyordu
	var y2 := Color("a5a26c")
	var dal := Color("7a664e")
	for b in 3:
		var m := Vector3((b - 1) * 0.33, 0.27 - b * 0.03, (_h(b, 2) - 0.5) * 0.45)
		var r := 0.36 - b * 0.05
		g.cekirdek(m, Vector3(r * 0.6, r * 0.5, r * 0.6), y1.darkened(0.35), 0.1, 6, 4)
		for d in 3:
			var an := d * 2.1 + b
			g.dal(Vector3(m.x * 0.6 + cos(an) * 0.05, -0.06, m.z * 0.6 + sin(an) * 0.05), m + Vector3(cos(an) * r * 0.6, r * 0.45, sin(an) * r * 0.6), 0.016, 0.006, dal, 4)
		for q in 22:
			var y := 1.0 - 1.55 * (q + 0.5) / 22.0
			var an: float = q * 2.39996 + b * 1.3 + rn.randf_range(-0.25, 0.25)
			var k := sqrt(maxf(0.0, 1.0 - y * y))
			var dd := Vector3(cos(an) * k, y, sin(an) * k)
			var yatik := (dd + Vector3(rn.randf_range(-0.7, 0.7), rn.randf_range(-0.5, 0.5), rn.randf_range(-0.7, 0.7))).normalized()
			var yan := yatik.cross(Vector3.UP if absf(yatik.y) < 0.92 else Vector3.RIGHT).normalized().rotated(yatik, rn.randf() * TAU)
			g.kart(m + dd * Vector3(r, r * 0.74, r) * (0.86 if q % 3 != 0 else 0.62), dd, yan, yatik.cross(yan), r * rn.randf_range(0.36, 0.52),
				y1.darkened(0.25), y2.lerp(y1, rn.randf() * 0.5), Vector3(0, 0.15, 0), 0.12)
	_cali = g.bitir(KUME.mat())
	return _cali


## Kesim sahnesinde dilim kökünün SurOyun_* köküne göre x ötelemesi (zemin levhası kök çerçevesinde boyanır)
static func _kesim_ox(root: Node) -> float:
	var ox := 0.0
	var nd: Node = root
	while nd != null and nd is Node3D and not String(nd.name).begins_with("SurOyun_"):
		ox += (nd as Node3D).position.x
		nd = nd.get_parent()
	return ox if nd != null else 0.0


static func _mm(p: Node3D, mesh: Mesh, xfs: Array, mat: Material, ad: String) -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = ad
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)


## SUR-OYUN 4e: merdiven ayak izinde kule eteği yere iner (yalnız ÖNCE|SONRA karşılaştırma karesi kapatır)
static var merdiven_duzelt := true

## surlar.gd _run sonunda: dilimin bütün yüzlerinde etek, kule kaidelerinde etek, dip bandı, döküntü. lay: _layout çıktısı;
## kuleler: [[plan, y, iç_z, yön]]; kes_*: atlanacak x aralıkları
static func kur(root: Node3D, lay: Dictionary, lod: int, xw: Array, dy: float, kuleler: Array, kes: Dictionary, hendek: bool) -> void:
	if lod >= 2:
		return
	var d: Dictionary = lay["d"]
	var L: float = lay["L"]
	var x0 := -L * 0.5
	var x1 := L * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bst := SurfaceTool.new()
	bst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var e := {"st": st, "bst": bst, "n": 0, "bn": 0, "lod": lod, "tohum": int(lay["rng_seed"]),
		"xf": xw[1] if xw[0] else Transform3D(), "dunya": bool(xw[0]) and not OTURTMA.kusak.is_empty(),
		"ot": [], "tas": [], "cali": [], "_px": 0.0, "yasak": kes.get("yasak", []), "ox": _kesim_ox(root),
		"kapi": kes.get("kapi", [])}
	if lod == 0 and IstSurlar.sehir_alt < -0.2:
		e["ince"] = SurfaceTool.new()
		(e["ince"] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var zi0: float = d["zi0"]
	var zi1: float = d["zi1"]
	var zo0: float = d["zo0"]
	var zo1: float = d["zo1"]
	var zm0: float = d["zm0"]
	var kule_ic: Array = kes.get("kule_ic", [])
	var kule_dis: Array = kes.get("kule_dis", [])
	# yüzler: şehir yüzü, iç surun peribolos yüzü (iç kuleler arası), dış surun peribolos yüzü, dış surun teras yüzü (dış
	# kuleler arası), parateikhion alçak duvarının teras yüzü
	yuz(e, x0, x1, zi0, -1.0, 0.0, 3.0, 6.0, kes.get("sehir", []))
	yuz(e, x0, x1, zi1, 1.0, 0.0, 3.0, 5.0, kule_ic + kes.get("kapi", []), kes.get("ic_peri", []))
	yuz(e, x0, x1, zo0, -1.0, 0.0, 3.0, 5.0, kes.get("peri", []))
	if hendek:
		yuz(e, x0, x1, zo1, 1.0, dy, 2.5, 3.6, kule_dis + kes.get("kapi", []) + kes.get("gedik", []))
		yuz(e, x0, x1, zm0 - 1.8, -1.0, dy, 2.2, 3.2, kes.get("para", []))
	for k: Array in kuleler:
		kule(e, k[0], float(k[1]), float(k[2]), float(k[3]))
	# dip bandı: düz yüzler (kesik aralıklar dışında)
	var segs := func(cut: Array) -> Array:
		var out: Array = [[x0, x1]]
		for c: Array in cut:
			var nv: Array = []
			for v: Array in out:
				if float(c[1]) <= float(v[0]) or float(c[0]) >= float(v[1]):
					nv.append(v)
				else:
					if float(c[0]) > float(v[0]):
						nv.append([v[0], c[0]])
					if float(c[1]) < float(v[1]):
						nv.append([c[1], v[1]])
			out = nv
		return out
	for sg: Array in segs.call(kes.get("sehir", [])):
		bant(e, Vector2(sg[0], zi0), Vector2(sg[1], zi0), Vector2(0, -1), 0.0, 0.03, 1.6, _uclar(sg, x0, x1, zi0))
	for sg: Array in segs.call(kule_ic + kes.get("kapi", []) + kes.get("ic_peri", [])):
		bant(e, Vector2(sg[0], zi1), Vector2(sg[1], zi1), Vector2(0, 1), 0.0, 0.03, 1.6, _uclar(sg, x0, x1, zi1))
	for sg: Array in segs.call(kes.get("peri", [])):
		bant(e, Vector2(sg[0], zo0), Vector2(sg[1], zo0), Vector2(0, -1), 0.0, 0.03, 1.6, _uclar(sg, x0, x1, zo0))
	if hendek:
		for sg: Array in segs.call(kule_dis + kes.get("kapi", []) + kes.get("gedik", [])):
			bant(e, Vector2(sg[0], zo1), Vector2(sg[1], zo1), Vector2(0, 1), dy, 0.03, 1.6, _uclar(sg, x0, x1, zo1))
	for k: Array in kuleler:
		var poly: PackedVector2Array = k[0]
		var n := poly.size()
		var c2 := KULE._merkez(poly)
		for i in n:
			var a := poly[i]
			var b := poly[(i + 1) % n]
			var s := float(k[3])
			if s > 0.0 and maxf(a.y, b.y) <= float(k[2]) + 0.01 or s < 0.0 and minf(a.y, b.y) >= float(k[2]) - 0.01:
				continue
			bant(e, a, b, KULE._dis_normal(a, b, c2), float(k[1]), 0.36, 1.5)
	if int(e["n"]) > 0:
		var mi := MeshInstance3D.new()
		mi.name = "SurDibiEtek"
		mi.mesh = st.commit()
		mi.material_override = etek_malzeme()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		if lod == 0:
			var body := StaticBody3D.new()
			body.name = "SurDibiEtekGovde"
			var cs := CollisionShape3D.new()
			cs.shape = mi.mesh.create_trimesh_shape()
			if e.has("ince"):
				mi.mesh = (e["ince"] as SurfaceTool).commit()
			body.add_child(cs)
			root.add_child(body)
		sayac["etek"] = int(sayac["etek"]) + 1
		sayac["ucgen"] = int(sayac["ucgen"]) + int(e["n"])
	if int(e["bn"]) > 0 and lod == 0:
		var bm := MeshInstance3D.new()
		bm.name = "SurDibiBant"
		bm.mesh = bst.commit()
		bm.material_override = _bant_malzeme()
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bm)
	if lod == 0:
		if _ot_mat == null:
			_ot_mat = StandardMaterial3D.new()
			_ot_mat.vertex_color_use_as_albedo = true
			_ot_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			_ot_mat.roughness = 1.0
			_ot_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			_tas_mat = StandardMaterial3D.new()
			_tas_mat.albedo_color = Color("8e8472")
			_tas_mat.roughness = 1.0
		_mm(root, ot_mesh(), e["ot"], _ot_mat, "SurDibiOt")
		# TUR-7: düşmüş taş ince taneli kireçtaşı (kaya üstünde blok deseni ahşap damarı gibi okunuyordu)
		_mm(root, KULE.kaya_mesh(), e["tas"], load("res://scripts/world/ist/sur_gorunus.gd").kaya_tas_mat(), "SurDibiTas")
		_mm(root, cali_mesh(), e["cali"], KUME.mat(), "SurDibiCali")
