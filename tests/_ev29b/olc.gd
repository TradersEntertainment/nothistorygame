extends RefCounted
## G29b ölçüm ve eğme kurma (başsız araç; çalışma zamanı yalnız tabloyu okur — DÜZELTME 2).
##   model_olc(ad)          : modelin düzlemleri (bant içinde normal·eksen > 0,8 üçgenlerin alan ağırlıklı kip değeri;
##                            ek kutularının x aralığı dışlanır; sırt/saçak ışınla, bacasız ortanca) — DÜZELTME 3
##   hedef(v, tip)          : çarpışmanın düzlemleri (IstEvler.plan/shapes)
##   egme_kur(ad, v, tip)   : denetim noktaları + bant düzeltmeleri + sınır (KARARLARIM 2)
##   sonda2(v, tip, yuz, ek): sıkılaştırılmış sonda (DÜZELTME 4, KARARLARIM 1)

const Isin := preload("res://tests/_ev29b/isin.gd")
const RISE := IstEvler.RISE

static var _m := {}


## Prosedürel görünen saçak (sonda kalibrasyonu: kiremit saçağı görünen prosedürel saçağa göre)
static var _pref := {}

static func pros_isin(v: int, tip: String) -> Object:
	var k := "%d|%s" % [v, tip]
	if not _pref.has(k):
		var f := PackedVector3Array()
		if v >= 0:
			var pm := IstEvler.mesh(v, tip, 0)
			if pm != null:
				f = pm.get_faces()
		else:
			f = _doku_yuz(tip, false)
		_pref[k] = Isin.new(f)
	return _pref[k]


## Mahalle dokusunun YENI dışı evleri (DÜZELTME 10): v = −1, tip = "doku:L:D:H:tohum:tip" (mahalle_doku.gd _oge_kur)
static func doku_coz(tip: String) -> Array:
	var q := tip.split(":")
	return [Vector3(float(q[1]), float(q[3]), float(q[2])), int(q[4]), q[5]]


## Doku evinin anahtarı (çalışma zamanı IstEvModel.doku_anahtar ile aynı)
static func doku_anahtar(tip: String) -> String:
	var c := doku_coz(tip)
	var d: Vector3 = c[0]
	var p := IstEvler.plan(d.x, d.z, d.y, int(c[1]), String(c[2]))
	return IstEvModel.doku_anahtar(d.x, d.z, d.y, String(p["tip"]), String(p["cati"]))


## Doku evinin prosedürel yüzü (ek: yalnız ek düğümleri)
static func _doku_yuz(tip: String, ek: bool) -> PackedVector3Array:
	var c := doku_coz(tip)
	var d: Vector3 = c[0]
	var tmp := Node3D.new()
	IstEvler.ev(tmp, d.x, d.z, d.y, int(c[1]), 0, String(c[2]))
	var list: Array = IstEvModel.ek_dugumleri(tmp, d, _shapes(-1, tip)) if ek else tmp.find_children("*", "MeshInstance3D", true, false)
	var out := PackedVector3Array()
	if not list.is_empty():
		var holder := Node3D.new()
		var mi := World1453.bake(list, tmp, Transform3D.IDENTITY, holder, "D", 0.03, 0, false)
		if mi and mi.mesh:
			out = mi.mesh.get_faces()
		holder.free()
	tmp.free()
	return out


## Ek yüzü (sonda bileşik yüzü için)
static func ek_yuz(v: int, tip: String) -> PackedVector3Array:
	if v >= 0:
		var m := IstEvModel.ek_ag(v, tip)
		return m.get_faces() if m != null else PackedVector3Array()
	return _doku_yuz(tip, true)


## Çarpışma şekilleri: v2 evinde IstEvler.shapes; doku evinde aynı kurallar (gövde, çatı, dış merdiven; doku tipleri
## teras/kulübe: dükkân ve sundurma yok)
static func _shapes(v: int, tip: String) -> Array:
	if v >= 0:
		return IstEvler.shapes(v, tip)
	var c := doku_coz(tip)
	return IstEvModel.shapes_olcu(c[0], int(c[1]), String(c[2]))


static func hedef(v: int, tip: String) -> Dictionary:
	var d := IstEvler.dims(v) if v >= 0 else (doku_coz(tip)[0] as Vector3)
	var tohum := IstEvler._tohum(v, tip) if v >= 0 else int(doku_coz(tip)[1])
	var p := IstEvler.plan(d.x, d.z, d.y, tohum, tip if v >= 0 else String(doku_coz(tip)[2]))
	var t := {"L": d.x, "D": d.z, "H": d.y, "gf": float(p["gf"]), "over": float(p["over"]), "cati": String(p["cati"]),
		"tip": String(p["tip"]), "merdiven": bool(p["merdiven"]), "sundurma": bool(p["sundurma"])}
	t["ust"] = d.y > float(p["gf"]) + 0.1
	# ek x aralıkları (cephe ölçümünden dışlanır)
	var ekx: Array = []
	if String(p["tip"]) == "dukkan" and minf(d.x - 2.6, 3.4) >= 1.6:
		var w := minf(d.x - 2.6, 3.4)
		var cx := d.x * 0.5 - 0.6 - w * 0.5
		ekx.append([cx - w * 0.5 - 0.35, cx + w * 0.5 + 0.35])
	if bool(p["sundurma"]) and v >= 0:
		var sx := IstEvler._sundurma_x(v, tip)
		ekx.append([sx - 1.45, sx + 2.5])
	t["ekx"] = ekx
	return t


static func _ekte(x: float, ekx: Array) -> bool:
	for r: Array in ekx:
		if x >= float(r[0]) and x <= float(r[1]):
			return true
	return false


## Alan ağırlıklı kip (2 cm kova, ±2 kova düzleştirme); döner [değer, alan] ya da [NAN, 0]
static func _kip(vals: PackedFloat32Array, ws: PackedFloat32Array) -> Array:
	if vals.is_empty():
		return [NAN, 0.0]
	var h := {}
	for i in vals.size():
		var b := roundi(vals[i] / 0.02)
		h[b] = float(h.get(b, 0.0)) + ws[i]
	var en := -1.0
	var eb := 0
	for b: int in h:
		var s := 0.0
		for k in range(-2, 3):
			s += float(h.get(b + k, 0.0))
		if s > en:
			en = s
			eb = b
	var top := 0.0
	var ag := 0.0
	for i in vals.size():
		if absf(vals[i] - eb * 0.02) <= 0.05:
			top += vals[i] * ws[i]
			ag += ws[i]
	return [top / maxf(ag, 1e-9), ag]


## Dıştaki kip: yön işaretine göre en dıştaki, en güçlü tepenin ≥ %30'u alanlı tepe (girintili dükkân/atölye ağzında
## iç duvar ya da arka duvar seçilmesin). sgn: +1 en büyük değer dış, −1 en küçük.
static func _kip_dis(vals: PackedFloat32Array, ws: PackedFloat32Array, sgn: float) -> Array:
	if vals.is_empty():
		return [NAN, 0.0]
	var h := {}
	for i in vals.size():
		var b := roundi(vals[i] / 0.02)
		h[b] = float(h.get(b, 0.0)) + ws[i]
	var yum := {}
	var en := 0.0
	for b: int in h:
		var s := 0.0
		for k in range(-2, 3):
			s += float(h.get(b + k, 0.0))
		yum[b] = s
		en = maxf(en, s)
	var sec := 0
	var bul := false
	for b: int in yum:
		var s: float = yum[b]
		if s < en * 0.3:
			continue
		# yerel tepe
		if s < float(yum.get(b - 1, 0.0)) or s < float(yum.get(b + 1, 0.0)):
			continue
		if not bul or b * sgn > sec * sgn:
			sec = b
			bul = true
	var top := 0.0
	var ag := 0.0
	for i in vals.size():
		if absf(vals[i] - sec * 0.02) <= 0.05:
			top += vals[i] * ws[i]
			ag += ws[i]
	return [top / maxf(ag, 1e-9), ag]


## Model ölçümü (model yereli, eğmesiz). Bant tahmini kaynak sınıfın ölçüsünden (model ona oturtuldu).
static func model_olc(ad: String) -> Dictionary:
	if _m.has(ad):
		return _m[ad]
	var kat: Dictionary = GModel.katalog()[ad]
	var kv := int(kat.get("kaynak_v", 0))
	var kt := String(kat.get("kaynak_tip", "sira"))
	var k := hedef(kv, kt)
	var f := IstEvModel._yuzler(ad)
	var n := f.size() / 3
	var cs := PackedVector3Array()
	var ns := PackedVector3Array()
	var ar := PackedFloat32Array()
	cs.resize(n)
	ns.resize(n)
	ar.resize(n)
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for i in n:
		var a := f[i * 3]
		var b := f[i * 3 + 1]
		var c := f[i * 3 + 2]
		var cr := (b - a).cross(c - a)
		ar[i] = cr.length() * 0.5
		ns[i] = cr.normalized() if ar[i] > 1e-9 else Vector3.ZERO
		cs[i] = (a + b + c) / 3.0
		lo = lo.min(a.min(b.min(c)))
		hi = hi.max(a.max(b.max(c)))
	# sargı yönü: dışa bakan normal toplamı pozitif olmalı
	var mer := (lo + hi) * 0.5
	var sg := 0.0
	for i in n:
		sg += ar[i] * ns[i].dot(cs[i] - mer)
	var s := 1.0 if sg >= 0.0 else -1.0
	var L: float = k["L"]
	var D: float = k["D"]
	var H: float = k["H"]
	var gf: float = k["gf"]
	var ekx: Array = k["ekx"]
	var r := {"ad": ad, "kaynak": [kv, kt], "aabb": [lo, hi]}
	# bant süzgeçleri: [eksen, işaret, y0, y1, x sınırı (|x|), z0, z1, ek dışla]
	var sec := func(ax: int, sgn: float, y0: float, y1: float, xm: float, z0: float, z1: float, ekd: bool) -> Array:
		var vs := PackedFloat32Array()
		var ws := PackedFloat32Array()
		for i in n:
			var nn := ns[i] * s
			if nn[ax] * sgn <= 0.8:
				continue
			var c := cs[i]
			if c.y < y0 or c.y > y1 or absf(c.x) > xm or c.z < z0 or c.z > z1:
				continue
			if ekd and _ekte(c.x, ekx):
				continue
			vs.append(c[ax])
			ws.append(ar[i])
		return _kip_dis(vs, ws, sgn) if ax != 1 else _kip(vs, ws)
	var ust := H > gf + 0.1
	r["zf0"] = sec.call(2, 1.0, 0.4, (gf if ust else H) * 0.8, L * 0.45, -INF, INF, true)[0]
	if is_nan(float(r["zf0"])):
		r["zf0"] = sec.call(2, 1.0, 0.4, (gf if ust else H) * 0.8, L * 0.45, -INF, INF, false)[0]
	var pay := minf(0.3, (H - gf) * 0.2)
	r["zf1"] = sec.call(2, 1.0, gf + pay, H - pay, L * 0.45, -INF, INF, false)[0] if ust else NAN
	r["zb"] = sec.call(2, -1.0, 0.4, H - 0.3, L * 0.45, -INF, INF, false)[0]
	var zb := float(r["zb"]) if not is_nan(float(r["zb"])) else -D * 0.5
	var zf := float(r["zf0"]) if not is_nan(float(r["zf0"])) else D * 0.5
	# dış merdivenli modelde sağ yan: merdiven ve korkuluk bandı (+x dış 0,8 m) dışlanır
	var xm_sag := (hi.x - 0.8) if bool(k["merdiven"]) else INF
	r["xr"] = sec.call(0, 1.0, 0.4, H - 0.3, xm_sag, zb + 0.3, zf - 0.3, false)[0]
	r["xl"] = sec.call(0, -1.0, 0.4, H - 0.3, INF, zb + 0.3, zf - 0.3, false)[0]
	# kat çizgisi: çıkmanın altı (aşağı bakan, cephenin önünde)
	r["gfm"] = NAN
	if ust and not is_nan(float(r["zf1"])) and float(r["zf1"]) - zf > 0.2:
		# yalnız çıkmanın derinliğinde (cephe ile çıkma yüzü arası): tente/saçak altı seçilmesin
		r["gfm"] = sec.call(1, -1.0, gf - 0.5, gf + 0.8, L * 0.45, zf + 0.1, float(r["zf1"]) + 0.05, false)[0]
	# düz dam / teras döşemesi ve korkuluk üstü
	if String(k["cati"]) in ["duz", "teras", "mazgal"]:
		r["yd"] = sec.call(1, 1.0, H - 0.6, H + 0.8, L * 0.4, -D * 0.4, D * 0.4, false)[0]
		if String(k["cati"]) != "duz":
			r["yp"] = sec.call(1, 1.0, H + 0.75, H + 1.6, INF, -INF, INF, false)[0]
	_m[ad] = r
	return r


static func _f(x) -> float:
	return NAN if x == null else float(x)


## Eğme kaydı (model ad → hedef (v, tip)). Döner {"e": kayıt, "duz": bant düzeltmeleri, "en": en büyük gövde %, "red": neden}
## Önce kat çizgisi denetim noktasıyla; sınırı aşarsa kat çizgisi yalnız z bant harmanlamasında (y'de denetim yok)
static func egme_kur(ad: String, v: int, tip: String, iter := 3) -> Dictionary:
	var r1 := _egme_kur(ad, v, tip, iter, true)
	if String(r1["red"]) == "" or not r1.has("e"):
		return r1
	var r2 := _egme_kur(ad, v, tip, iter, false)
	if String(r2["red"]) == "":
		r2["duz"]["kat_cizgisi_y"] = false
		return r2
	return r1


static func _egme_kur(ad: String, v: int, tip: String, iter: int, gf_y: bool) -> Dictionary:
	var M := model_olc(ad)
	var T := hedef(v, tip)
	var L: float = T["L"]
	var D: float = T["D"]
	var H: float = T["H"]
	var gf: float = T["gf"]
	var over: float = T["over"]
	var cati := String(T["cati"])
	var out := {"red": ""}
	for key in ["zf0", "zb", "xr", "xl"]:
		if is_nan(_f(M[key])):
			out["red"] = "olcum_yok:" + key
			return out
	var zf0 := _f(M["zf0"])
	var zb := _f(M["zb"])
	var xl := _f(M["xl"])
	var xr := _f(M["xr"])
	var zf1 := _f(M.get("zf1"))
	var ust: bool = T["ust"]
	if ust and (is_nan(zf1) or absf(zf1 - zf0) > 1.2):
		zf1 = zf0 + (over if absf(zf1 - zf0) > 1.2 and over > 0.0 else 0.0) if not is_nan(zf1) else zf0
	var gfm := _f(M.get("gfm"))
	if ust and is_nan(gfm):
		gfm = gf if zf1 - zf0 > 0.2 else -1.0
	if not ust:
		gfm = -1.0
	var ez := {"on": zf0, "ony": (gfm if gfm > 0.0 else gf) - 0.2, "sag": xr, "sol": xl, "yany": -1.0}
	var e := {"x": [[xl, xr], [-L * 0.5, L * 0.5]], "z0": [[zb, zf0], [-D * 0.5, D * 0.5]], "gfm": gfm, "ez": ez,
		"y": [[0.0], [0.0]]}
	# kısa, çıkmasız üst bant (< 0,6 m: saçak altı şeridi) zemin cephesinin devamı (KARARLARIM 1 kalibrasyonu)
	var kisa := ust and over == 0.0 and H - gf < 0.6
	if kisa:
		zf1 = zf0
	if ust:
		e["z1"] = [[zb, zf1], [-D * 0.5, D * 0.5 + over]]
	# ek x aralıkları model ekseninde (x eşlemesinin tersi): orada ezme kat çizgisine dek
	var bol: Array = []
	var gtop := (gfm if gfm > 0.0 else gf) - 0.02
	for rx: Array in T["ekx"]:
		var sxx := L / maxf(xr - xl, 1e-3)
		bol.append([xl + (float(rx[0]) + L * 0.5) / sxx, xl + (float(rx[1]) + L * 0.5) / sxx, gtop])
	ez["bolge"] = bol
	var f0 := IstEvModel._yuzler(ad)
	var duz := {}
	var en_iyi := {}
	for it in iter:
		# y: kat çizgisi + saçak/sırt ya da dam (xz eğilmiş yüzde ölçülür: eğilmiş noktanın yüksekliği eğmeyle eşlenir)
		var ym: Array = [0.0]
		var yt: Array = [0.0]
		if gfm > 0.0 and gf_y:
			ym.append(gfm)
			yt.append(gf)
		var yanust := H - 0.15
		if cati == "kiremit" or cati == "harap":
			var e2 := e.duplicate(true)
			e2["y"] = [[0.0], [0.0]]
			var iw = Isin.new(IstEvEgme.yuzler(f0, e2))
			var z1 := D * 0.5 + over
			var sac := Isin.orta([iw.ust(-0.25 * L, z1 - 0.05), iw.ust(0.25 * L, z1 - 0.05)])
			var pi_ = pros_isin(v, tip)
			var sref := Isin.orta([pi_.ust(-0.25 * L, z1 - 0.05), pi_.ust(0.25 * L, z1 - 0.05)])
			if is_nan(sref):
				sref = H + 0.22
			var sirt := _sirt(iw, L, D, over)
			if is_nan(sac) or is_nan(sirt):
				out["red"] = "cati_olcum_yok"
				return out
			if it > 0 and duz.has("_sac_r"):
				pass
			ym.append_array([sac, sirt])
			yt.append_array([sref, H + RISE - 0.1])
			duz["sacak_m"] = snappedf(sac, 0.01)
			duz["sirt_m"] = snappedf(sirt, 0.01)
			# yan duvar ezmesi saçağın altında (modelin kendi dış merdiveni yok; kiremitte saçak taşması korunur)
			yanust = sac - 0.3
		else:
			var yd := _f(M.get("yd"))
			if is_nan(yd):
				out["red"] = "dam_olcum_yok"
				return out
			var sek := H + (0.2 if cati == "mazgal" else 0.18)
			ym.append(yd)
			yt.append(sek)
			if cati != "duz":
				var yp := _f(M.get("yp"))
				var pt := H + (1.2 if cati == "mazgal" else 1.18)
				if not is_nan(yp) and yp > yd + 0.3:
					ym.append(yp)
					yt.append(pt)
			# dış merdivenli evde modelin kendi merdiveni korkuluğuyla birlikte ezilir (korkuluk üstünün 0,3 m üstüne dek)
			var ypm := _f(M.get("yp"))
			yanust = (ypm if not is_nan(ypm) else yd) + 0.3
		ez["yany"] = yanust if bool(T["merdiven"]) else -1.0
		# artan olmalı
		for i in range(1, ym.size()):
			if float(ym[i]) <= float(ym[i - 1]) + 0.05:
				out["red"] = "y_sira_bozuk"
				return out
		e["y"] = [ym, yt]
		# sonda kalıntısıyla düzeltme (aynı tanım; düzlem kestirimi ışının gördüğü yüzeye çekilir)
		if it < iter - 1:
			var r := sonda2(v, tip, IstEvEgme.yuzler(f0, e), ek_yuz(v, tip))
			if bool(r.get("gecti", false)):
				en_iyi = e.duplicate(true)
			if OS.get_environment("EGME_IZ") == "1":
				print("IZ it=%d gf_y=%s x=%s z0=%s r=%s" % [it, gf_y, str(e["x"]), str(e["z0"]), JSON.stringify(r)])
			var X: Array = e["x"]
			var Z0: Array = e["z0"]
			var sx := (float(X[1][1]) - float(X[1][0])) / maxf(float(X[0][1]) - float(X[0][0]), 1e-3)
			var sz := (float(Z0[1][1]) - float(Z0[1][0])) / maxf(float(Z0[0][1]) - float(Z0[0][0]), 1e-3)
			if r.get("cephe_fark") != null:
				Z0[0][1] = float(Z0[0][1]) + float(r["cephe_fark"]) / sz
			if r.get("arka_fark") != null:
				Z0[0][0] = float(Z0[0][0]) - float(r["arka_fark"]) / sz
			if ust and kisa:
				var Z1k: Array = e["z1"]
				Z1k[0][0] = Z0[0][0]
				Z1k[0][1] = Z0[0][1]
			elif ust:
				var Z1: Array = e["z1"]
				Z1[0][0] = Z0[0][0]
				var sz1 := (float(Z1[1][1]) - float(Z1[1][0])) / maxf(float(Z1[0][1]) - float(Z1[0][0]), 1e-3)
				if r.get("ust_kat_fark") != null:
					Z1[0][1] = float(Z1[0][1]) + float(r["ust_kat_fark"]) / sz1
			if r.get("yan_sag_fark") != null:
				X[0][1] = float(X[0][1]) + float(r["yan_sag_fark"]) / sx
			if r.get("yan_sol_fark") != null:
				X[0][0] = float(X[0][0]) - float(r["yan_sol_fark"]) / sx
			# ezme düzlemleri ölçülen düzlemlerde kalır (kalıntı düzeltmesi onları kaydırırsa ezme duvarın kendisini iter)
	# son tur sondadan geçmiyorsa geçen son tur kullanılır (y yeniden ölçülünce kısa bantta salınım olabiliyor)
	if not en_iyi.is_empty() and not bool(sonda2(v, tip, IstEvEgme.yuzler(f0, e), ek_yuz(v, tip)).get("gecti", false)):
		e = en_iyi
		duz["tur"] = "onceki"
	# bant düzeltmeleri ve sınır (KARARLARIM 2)
	var X2: Array = e["x"]
	var Z02: Array = e["z0"]
	var Y2: Array = e["y"]
	var pc := func(m0: float, m1: float, t0: float, t1: float) -> float:
		return (t1 - t0) / maxf(m1 - m0, 1e-3) - 1.0
	duz["x"] = pc.call(X2[0][0], X2[0][1], X2[1][0], X2[1][1])
	duz["z_zemin"] = pc.call(Z02[0][0], Z02[0][1], Z02[1][0], Z02[1][1])
	if ust:
		var Z12: Array = e["z1"]
		duz["z_ust"] = pc.call(Z12[0][0], Z12[0][1], Z12[1][0], Z12[1][1])
		duz["cikma_m"] = (float(Z12[1][1]) - float(Z02[1][1])) - (float(Z12[0][1]) - float(Z02[0][1]))
	var ym2: Array = Y2[0]
	var yt2: Array = Y2[1]
	var red := ""
	var en := 0.0
	for key in ["x", "z_zemin", "z_ust"]:
		if duz.has(key):
			en = maxf(en, absf(float(duz[key])))
			if absf(float(duz[key])) > 0.20:
				red += "%s %+.0f%% " % [key, float(duz[key]) * 100.0]
	if duz.has("cikma_m") and absf(float(duz["cikma_m"])) > 0.35:
		red += "cikma %+.2fm " % float(duz["cikma_m"])
	for i in range(1, ym2.size()):
		var bm := float(ym2[i]) - float(ym2[i - 1])
		var bt := float(yt2[i]) - float(yt2[i - 1])
		var oran := bt / maxf(bm, 1e-3) - 1.0
		var ad_ := "y%d" % i
		duz[ad_] = oran
		var cat_band := (cati == "kiremit" or cati == "harap") and i == ym2.size() - 1
		if cat_band:
			if absf(oran) > 0.45:
				red += "cati %+.0f%% " % (oran * 100.0)
		elif bt >= 2.0:
			en = maxf(en, absf(oran))
			if absf(oran) > 0.20:
				red += "%s %+.0f%% " % [ad_, oran * 100.0]
		elif absf(bt - bm) > 0.35:
			red += "%s %+.2fm " % [ad_, bt - bm]
	for key in duz:
		if duz[key] is float:
			duz[key] = snappedf(float(duz[key]), 0.001)
	out["e"] = _yuvarla(e)
	out["duz"] = duz
	out["en"] = snappedf(en, 0.001)
	out["red"] = red.strip_edges()
	return out


static func _yuvarla(x):
	if x is float:
		return snappedf(x, 0.0001)
	if x is Array:
		var a: Array = []
		for y in x:
			a.append(_yuvarla(y))
		return a
	if x is Dictionary:
		var d := {}
		for k in x:
			d[k] = _yuvarla(x[k])
		return d
	return x


## Sırt: birkaç x'te (z boyunca en yüksek) ortanca — baca tek x'i bozar, ortancayı bozmaz (DÜZELTME 3)
static func _sirt(iw: Object, L: float, D: float, over: float) -> float:
	var z0 := -D * 0.5
	var z1 := D * 0.5 + over
	var ss: Array = []
	for fx in [-0.3, -0.1, 0.1, 0.3]:
		var en := -INF
		for k in 21:
			var u: float = iw.ust(fx * L, lerpf(z0, z1, k / 20.0))
			if not is_nan(u):
				en = maxf(en, u)
		ss.append(en if en > -INF else NAN)
	return Isin.orta(ss)


## Sıkılaştırılmış sonda (yeni tanım). yuz: modelin eğilmiş yüzü; ek: prosedürel ek yüzü (bileşik: yuz + ek).
## Döner {*_fark, *_ok, gecti}
static func sonda2(v: int, tip: String, yuz: PackedVector3Array, ek: PackedVector3Array) -> Dictionary:
	var T := hedef(v, tip)
	var L: float = T["L"]
	var D: float = T["D"]
	var H: float = T["H"]
	var gf: float = T["gf"]
	var over: float = T["over"]
	var cati := String(T["cati"])
	var iw = Isin.new(yuz)
	# cephe bileşik yüzde (model + ek: dükkân/atölye ağzının koyu levhası görünen cephedir; DÜZELTME 8–9)
	var ic = iw
	if not ek.is_empty():
		var cf := yuz.duplicate()
		cf.append_array(ek)
		ic = Isin.new(cf)
	var r := {}
	var ok := func(ad: String, fark: float, tol: float) -> void:
		r[ad + "_fark"] = snappedf(fark, 0.01) if not is_nan(fark) else null
		r[ad + "_ok"] = not is_nan(fark) and absf(fark) <= tol
	if cati in ["duz", "teras", "mazgal"]:
		var sek := H + (0.2 if cati == "mazgal" else 0.18)
		var y0 := 80.0 if cati == "duz" else H + 0.9
		var us: Array = []
		for q: Vector2 in [Vector2(0, 0), Vector2(-0.2 * L, -0.2 * D), Vector2(0.2 * L, 0.1 * D)]:
			us.append(iw.ust(q.x, q.y, y0))
		ok.call("dam", Isin.orta(us) - sek, 0.08)
		if cati == "teras":
			var pt := H + 1.18
			ok.call("korkuluk_on", iw.ust(-0.2, D * 0.5 + over - 0.15, H + 1.9) - pt, 0.10)
			ok.call("korkuluk_yan", Isin.orta([iw.ust(L * 0.5 - 0.25, D * 0.2, H + 1.9), iw.ust(-(L * 0.5 - 0.25), D * 0.2, H + 1.9)]) - pt, 0.10)
		elif cati == "mazgal":
			var pt := H + 1.2
			var ms: Array = []
			for i in maxi(int(L / 1.2) - 1, 1):
				ms.append(iw.ust(-L * 0.5 + 1.2 + i * 1.2, D * 0.5 - 0.2, H + 2.5))
			var mn := INF
			for m in ms:
				if not is_nan(float(m)):
					mn = minf(mn, float(m))
			ok.call("korkuluk_on", (mn - pt) if mn < INF else NAN, 0.10)
	else:
		ok.call("sirt", _sirt(iw, L, D, over) - (H + RISE - 0.1), 0.30)
		var z1 := D * 0.5 + over
		var sac := Isin.orta([iw.ust(-0.25 * L, z1 - 0.05), iw.ust(0.25 * L, z1 - 0.05)])
		var pi_ = pros_isin(v, tip)
		var sref := Isin.orta([pi_.ust(-0.25 * L, z1 - 0.05), pi_.ust(0.25 * L, z1 - 0.05)])
		if is_nan(sref):
			sref = H + 0.22
		ok.call("sacak", sac - sref, 0.15)
	# cephe (ek x aralıkları dışında; KARARLARIM 1)
	var ekx: Array = T["ekx"]
	var xs: Array = []
	for fx in [-0.4, -0.3, 0.3, 0.4, -0.2, 0.2, 0.0]:
		if not _ekte(fx * L, ekx):
			xs.append(fx * L)
		if xs.size() >= 4:
			break
	# cephe ve çıkma: x başına üç yükseklik (kapı/pencere boşluğu ve harap delikleri tek ışını bozar, ortancayı bozmaz)
	var yc := minf(1.2, gf * 0.4)
	var hc: Array = []
	for y in [yc - 0.4, yc, yc + 0.4]:
		if y > 0.3 and y < gf - 0.3:
			for x: float in xs:
				hc.append(ic.on(x, y))
	ok.call("cephe", Isin.orta(hc) - D * 0.5, 0.15)
	var yb := 1.5 if not T["ust"] else 1.5
	var ys := [minf(yb, H * 0.5)]
	if T["ust"] and not (over == 0.0 and H - gf < 0.6):
		var yu := gf + (H - gf) * 0.5
		var xs4 := [-0.4 * L, -0.3 * L, 0.3 * L, 0.4 * L]
		var hu: Array = []
		var dy := (H - gf) * 0.25 if H - gf > 1.2 else 0.0
		for y in ([yu - dy, yu, yu + dy] if dy > 0.0 else [yu]):
			for x: float in xs4:
				hu.append(iw.on(x, y))
		ok.call("ust_kat", Isin.orta(hu) - (D * 0.5 + over), 0.15)
		# yan/arka üst bantta yalnız bant ≥ 1 m ise (daha incesinde ışın saçak taşmasına değer; KARARLARIM 1 kalibrasyonu)
		if H - gf >= 1.0:
			ys.append(yu)
	# yan duvarlar ve arka yüz (DÜZELTME 4: ±0,15)
	for sd in [1.0, -1.0]:
		var hs: Array = []
		for y: float in ys:
			for z in [-0.25 * D, 0.0, 0.25 * D]:
				hs.append(iw.yan(sd, y, z))
		ok.call("yan_sag" if sd > 0 else "yan_sol", sd * (Isin.orta(hs) - sd * L * 0.5), 0.15)
	var ar: Array = []
	for y: float in ys:
		for x in [-0.3 * L, 0.0, 0.3 * L]:
			ar.append(iw.arka(x, y))
	ok.call("arka", -(Isin.orta(ar) + D * 0.5), 0.15)
	# ekler: kutu üstünde 5 ışın (bileşik yüz)
	if not ek.is_empty() or true:
		var bf := yuz.duplicate()
		bf.append_array(ek)
		var ib = Isin.new(bf)
		var en := 0.0
		var n := 0
		var eok := true
		for sh: Array in _shapes(v, tip):
			if not (sh[0] is BoxShape3D):
				continue
			var bx := sh[0] as BoxShape3D
			var o: Vector3 = (sh[1] as Transform3D).origin
			if o.z <= D * 0.5 + 0.05 and absf(o.x) <= L * 0.5 + 0.05:
				continue
			var top := o.y + bx.size.y * 0.5
			if top < 0.2:
				continue
			var merd := absf(o.x) > L * 0.5 and bx.size.x <= 1.05
			var tezgah := not merd and absf(top - IstEvler.CRATE) < 0.05
			n += 1
			for q: Vector2 in [Vector2.ZERO, Vector2(-0.35, -0.35), Vector2(0.35, -0.35), Vector2(-0.35, 0.35), Vector2(0.35, 0.35)]:
				var px := o.x + q.x * bx.size.x
				var pz := o.z + q.y * bx.size.z
				var y := ib.ust(px, pz, top + 0.35)
				var fk := (y - top) if not is_nan(y) else -9.0
				var iyi := false
				if merd:
					iyi = absf(fk) <= 0.05
				elif tezgah:
					iyi = fk >= -0.08 and fk <= 0.35
				else:
					iyi = absf(fk) <= 0.08
				if not iyi:
					eok = false
					en = maxf(en, absf(fk))
					if not r.has("ek_detay"):
						r["ek_detay"] = []
					if (r["ek_detay"] as Array).size() < 6:
						(r["ek_detay"] as Array).append([snappedf(px, 0.01), snappedf(pz, 0.01), snappedf(top, 0.01), snappedf(fk, 0.01)])
		if n > 0:
			r["ek_n"] = n
			r["ek_fark"] = snappedf(en, 0.01)
			r["ek_ok"] = eok
	var g := true
	for k: String in r:
		if k.ends_with("_ok") and not bool(r[k]):
			g = false
	r["gecti"] = g
	return r
