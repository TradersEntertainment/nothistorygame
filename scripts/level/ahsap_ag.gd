extends RefCounted
## AHŞAP AĞI: yontma direk, odun ve balta uçlu kazık (Mutfak.direkler, direk_dizileri). Saf hesap: yalnız dizi üretir, iş parçacığında da
## koşar. Köşe köşe SurfaceTool çağrısı yerine diziler yerinde yazılır; halkanın kosinüsü direk başına bir kez alınır.
##   const AhsapAg := preload("res://scripts/level/ahsap_ag.gd");  var d := AhsapAg.dizi(liste, 0, liste.size(), renk, rn, gemi)
## liste: Mutfak.direkler'inki. rn'den çekiliş sırası, köşe ve üçgen sırası eski biçimle birebir aynıdır (tests/_cevre/sus_hiz_dene).

const SEG := 10
const BALTA := 14                       # balta ucunun çevresi
const SON := 7
const KAT: Array[float] = [-0.22, 0.0, 0.16, 0.34, 0.54, 0.76, 0.93, 1.0]
const BALTA_KOSE := SON * BALTA * 6 + BALTA * 3
const OZ := Color("cda878")

static var _bc := _tablo(BALTA, false)
static var _bs := _tablo(BALTA, true)


static func _tablo(n: int, sin_mi: bool) -> PackedFloat64Array:
	var o := PackedFloat64Array()
	for i in n:
		o.append(sin(TAU * i / n) if sin_mi else cos(TAU * i / n))
	return o


## gemi(a, b, r, ton, don) -> yüzey dizileri: gemi direği (altıncı değeri true olan); Mutfak verir
static func dizi(liste: Array, bas: int, son: int, renk: Color, rn: RandomNumberGenerator, gemi := Callable()) -> Array:
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var U := PackedVector2Array()
	var I := PackedInt32Array()
	var n := 0
	var w := 0
	const S1 := SEG + 1
	var hv := PackedVector3Array()      # halkanın yönleri
	hv.resize(S1)
	var kd := PackedFloat64Array()      # kabuk şeridinin açıya bağlı payı
	kd.resize(S1)
	var au := PackedFloat64Array()      # kesik ağzın v'si (Mutfak._alin_uv)
	au.resize(S1)
	var ao := PackedFloat64Array()
	ao.resize(SEG)
	for i in S1:
		au[i] = absf(TAU * i / SEG / PI - 1.0) * 0.1
	for i in SEG:
		ao[i] = absf(TAU * (i + 0.5) / SEG / PI - 1.0) * 0.1
	for sira in range(bas, son):
		var l: Array = liste[sira]
		var a: Vector3 = l[0]
		var b: Vector3 = l[1]
		var r: float = l[2]
		var y := (b - a).normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.UP).normalized()
		var z := x.cross(y)
		var uz := a.distance_to(b)
		var hal := clampi(roundi(uz / 0.35), 3, 20)
		var egri := (x * rn.randf_range(-1, 1) + z * rn.randf_range(-1, 1)) * r * 0.35
		var don := rn.randf() * TAU
		var renkli: bool = l.size() > 4 and l[4] != null
		var ton: Color = ((l[4] as Color) if renkli else renk).lightened(rn.randf_range(0.0, 0.12)).darkened(rn.randf_range(0.0, 0.14))
		if l.size() > 5 and l[5]:
			var g: Array = gemi.call(a, b, r, ton, rn.randf() * TAU)
			V.append_array(g[Mesh.ARRAY_VERTEX])
			N.append_array(g[Mesh.ARRAY_NORMAL])
			C.append_array(g[Mesh.ARRAY_COLOR])
			U.append_array(g[Mesh.ARRAY_TEX_UV])
			var gi: PackedInt32Array = g[Mesh.ARRAY_INDEX]
			for k in gi.size():
				gi[k] += n
			I.append_array(gi)
			n = V.size()
			w = I.size()
			continue
		var budak := rn.randi_range(1, hal - 1)
		var tek := maxi(1, roundi(r / 0.16))      # kalın kütükte damar çevrede 2-3 kez döner: bir döşeme 2,8 m'ye gerilince yakından düz bulanık kahverengiydi
		var boyca := 1.3 if tek == 1 else 0.95
		var kazik: bool = l.size() > 3 and float(l[3]) > 0.0
		for i in S1:
			var an := TAU * i / SEG
			hv[i] = x * cos(an + don) + z * sin(an + don)
			if kazik:
				kd[i] = sin(float(i % SEG) * 1.9 + don * 5.0)
		var ek := (hal + 1) * S1
		V.resize(n + ek)
		N.resize(n + ek)
		C.resize(n + ek)
		U.resize(n + ek)
		I.resize(w + hal * SEG * 6)
		var ton2 := ton.darkened(0.2)
		var ton0 := ton.darkened(0.0)
		var p := n
		for j in hal + 1:
			var t := float(j) / hal
			var m := a.lerp(b, t) + egri * sin(t * PI)
			var rr := r * (1.06 - 0.12 * t) * (1.0 + rn.randf_range(-0.035, 0.035) + (0.07 if j == budak else 0.0))
			var uv := t * uz / boyca + don
			for i in S1:
				var v := hv[i]
				var ko := i % SEG
				var yb := j == budak and (ko == 2 or ko == 3)
				if kazik:      # soyulmamış kabuk: boyuna koyu şeritler, arada çıplak odun
					C[p] = ton.darkened(maxf(0.2 if yb else 0.0, 0.34 * smoothstep(-0.25, 0.35, kd[i] + 0.7 * sin(t * 5.0 + float(ko) * 0.9 + don * 9.0))))
				else:
					C[p] = ton2 if yb else ton0
				U[p] = Vector2(float(i) / SEG * tek + don, uv)
				N[p] = v
				V[p] = m + v * rr
				p += 1
		for j in hal:
			var q := n + j * S1
			for i in SEG:
				I[w] = q
				I[w + 1] = q + 1
				I[w + 2] = q + S1
				I[w + 3] = q + 1
				I[w + 4] = q + S1 + 1
				I[w + 5] = q + S1
				w += 6
				q += 1
		n += ek
		for uc in 2:      # kesik ağız: açık renk öz odun
			var m := a if uc == 0 else b
			var rr := r * (1.06 if uc == 0 else 0.94)
			var nn := -y if uc == 0 else y
			var siv: float = l[3] if uc == 1 and l.size() > 3 else 0.0
			if siv > 0.0:
				_balta(V, N, C, U, I, m, x, y, z, rr, siv, ton, rn)
				n = V.size()
				w = I.size()
				continue
			var hs := 2 if renkli else 1      # odun: ağızda koyu kabuk halkası, içi açık öz odun (düz gri kesitler taş yığını sanılıyordu)
			ek = S1 * hs + SEG
			V.resize(n + ek)
			N.resize(n + ek)
			C.resize(n + ek)
			U.resize(n + ek)
			var oz := ton.lerp(OZ, 0.66)
			var orta := oz.darkened(0.2) if renkli else ton.darkened(0.08)
			var av := don * 0.37
			p = n
			for hk in hs:
				var hr := 1.0 if hk == 0 else 0.86
				var hc := oz
				if hk == 0:
					hc = ton.darkened(0.12) if renkli else ton.lightened(0.25)
				var hu := rr * hr / 0.42 + don
				for i in S1:
					C[p] = hc
					U[p] = Vector2(hu, au[i] + av)
					N[p] = nn
					V[p] = m + hv[i] * rr * hr
					p += 1
			for i in SEG:
				C[p] = orta
				U[p] = Vector2(0.0 / 0.42 + don, ao[i] + av)
				N[p] = nn
				V[p] = m
				p += 1
			if renkli:
				var ic := n + S1
				I.resize(w + SEG * 9)
				for i in SEG:
					var u0 := ic + i
					var u1 := n + i
					var u6 := ic + S1 + i
					if uc == 0:
						I[w] = u0 + 1
						I[w + 1] = u0
						I[w + 2] = u6
						I[w + 3] = u0 + 1
						I[w + 4] = u1 + 1
						I[w + 5] = u0
						I[w + 6] = u1 + 1
						I[w + 7] = u1
						I[w + 8] = u0
					else:
						I[w] = u0
						I[w + 1] = u1
						I[w + 2] = u1 + 1
						I[w + 3] = u0
						I[w + 4] = u1 + 1
						I[w + 5] = u0 + 1
						I[w + 6] = u6
						I[w + 7] = u0
						I[w + 8] = u0 + 1
					w += 9
			else:
				I.resize(w + SEG * 3)
				for i in SEG:
					I[w] = n + S1 + i
					I[w + 1] = n + i + (1 if uc == 0 else 0)
					I[w + 2] = n + i + (0 if uc == 0 else 1)
					w += 3
			n += ek
	var o := []
	o.resize(Mesh.ARRAY_MAX)
	o[Mesh.ARRAY_VERTEX] = V
	o[Mesh.ARRAY_NORMAL] = N
	o[Mesh.ARRAY_COLOR] = C
	o[Mesh.ARRAY_TEX_UV] = U
	o[Mesh.ARRAY_INDEX] = I
	return o


## Baltayla yontulmuş kazık ucu (oylama 3: "çizgi film kalemi gibi düz ve parlak"): her biri ayrı yükseklikte başlayan 5-6 düz balta
## yüzü, aralarında kalan kabuk, kararmış ve kırık küt uç. Köşeler paylaşılmaz (yüzler keskin): dizilerin sonuna BALTA_KOSE köşe ekler
static func _balta(V: PackedVector3Array, N: PackedVector3Array, C: PackedColorArray, U: PackedVector2Array, I: PackedInt32Array,
		m: Vector3, x: Vector3, y: Vector3, z: Vector3, r: float, siv: float, ton: Color, rn: RandomNumberGenerator) -> void:
	# Yüzler: açı, başladığı kat, uçta kalan yarıçap; rengi kat kat (yağmur gören uç kararır)
	var adet := rn.randi_range(5, 6)
	var a0 := rn.randf() * TAU
	var aci := PackedFloat64Array()
	var kat0 := PackedFloat64Array()
	var kalan := PackedFloat64Array()
	var karart := PackedFloat64Array()
	const K1 := SON + 1
	for j in K1:
		karart.append(0.22 * smoothstep(0.55, 1.0, KAT[j]))
	var boya := PackedColorArray()      # [0 … K1): kabuk, sonra yüz yüz
	boya.resize(K1 * (adet + 1))
	for k in adet:
		aci.append(a0 + TAU * k / adet + rn.randf_range(-0.22, 0.22))
		kat0.append(rn.randf_range(-0.2, 0.3))
		kalan.append(r * rn.randf_range(0.1, 0.24))
		var renk := ton.lerp(Color("9a7f5c"), rn.randf_range(0.18, 0.42)).darkened(rn.randf_range(0.0, 0.26))
		for j in K1:
			boya[(k + 1) * K1 + j] = renk.darkened(karart[j])
	var kabuk := ton.darkened(0.3)
	for j in K1:
		boya[j] = kabuk.darkened(karart[j])
	var egik := rn.randf() * TAU
	# Köşeler: konum ve onu kesen yüz (−1: kabuk)
	var g := PackedVector3Array()
	g.resize(BALTA * K1)
	var kes := PackedInt32Array()
	kes.resize(BALTA * K1)
	var kos := PackedFloat64Array()
	kos.resize(adet)
	for i in BALTA:
		var an := TAU * i / BALTA
		var yan := x * _bc[i] + z * _bs[i]
		for k in adet:
			kos[k] = cos(an - aci[k])
		for j in K1:
			var h := KAT[j]
			var en := r * (1.015 if h < 0.0 else 1.0)
			var kim := -1
			for k in adet:
				var c := kos[k]
				var k0 := kat0[k]
				if c < 0.2 or h <= k0:
					continue
				var d := lerpf(r, kalan[k], (h - k0) / (1.0 - k0)) / c
				if d < en:
					en = d
					kim = k
			var ust := h * siv - (0.05 * siv * (1.0 + cos(an - egik)) if j == SON else 0.0)      # uç eğri kırılmış
			g[j * BALTA + i] = m + yan * en + y * ust
			kes[j * BALTA + i] = kim
	var n := V.size()
	var ilk := n
	V.resize(n + BALTA_KOSE)
	N.resize(n + BALTA_KOSE)
	C.resize(n + BALTA_KOSE)
	U.resize(n + BALTA_KOSE)
	for j in SON:
		var alt := j * BALTA
		var v0 := KAT[j] * siv / 0.5
		var v1 := KAT[j + 1] * siv / 0.5
		for i in BALTA:
			var i1 := i + 1 if i + 1 < BALTA else 0
			var ic := alt + BALTA + i
			var pc := g[ic]
			var kc := kes[ic]
			for uc in 2:
				# [0, 1, 2] ve [1, 3, 2]: 0-1 bu katın, 2-3 üst katın köşeleri
				var ia := alt + (i if uc == 0 else i1)
				var ib := (alt + i1) if uc == 0 else (ic - i + i1)
				var pa := g[ia]
				var pb := g[ib]
				var nr := (pc - pa).cross(pb - pa)
				var orta := (pa + pb + pc) / 3.0 - m
				var dis := orta - y * orta.dot(y)
				if nr.length_squared() < 1e-12:
					nr = dis
				nr = nr.normalized() * (1.0 if nr.dot(dis) >= 0.0 else -1.0)
				var ka := kes[ia]
				var kb := kes[ib]
				var kim := kc if kc >= 0 else (kb if kb >= 0 else ka)
				var say := int(ka >= 0) + int(kb >= 0) + int(kc >= 0)
				var rk := 0 if say < 2 else (kim + 1) * K1
				var kay := float(kim) * 0.37
				var u0 := float(i) / BALTA * 1.3 + kay
				var u1 := float(i + 1) / BALTA * 1.3 + kay
				N[n] = nr
				N[n + 1] = nr
				N[n + 2] = nr
				C[n] = boya[rk + j]
				C[n + 1] = boya[rk + j + uc]
				C[n + 2] = boya[rk + j + 1]
				U[n] = Vector2(u0 if uc == 0 else u1, v0)
				U[n + 1] = Vector2(u1, v0 if uc == 0 else v1)
				U[n + 2] = Vector2(u0, v1)
				V[n] = pa
				V[n + 1] = pb
				V[n + 2] = pc
				n += 3
	var tepe := SON * BALTA      # kırık küt tepe
	var orta2 := Vector3.ZERO
	for i in BALTA:
		orta2 += g[tepe + i] / BALTA
	orta2 = orta2 + y * 0.01
	for i in BALTA:
		V[n] = orta2
		V[n + 1] = g[tepe + i]
		V[n + 2] = g[tepe + (i + 1) % BALTA]
		for k in 3:
			C[n] = kabuk
			U[n] = Vector2(0.5, 0.5)
			N[n] = y
			n += 1
	var w := I.size()
	I.resize(w + BALTA_KOSE)
	for k in BALTA_KOSE:
		I[w + k] = ilk + k
