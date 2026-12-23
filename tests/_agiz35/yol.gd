extends Node
## G35 2. tur AĞIZ YOLU ölçüsü (başsız, ≈ 20 sn): oyunun yolu (g_deri_yuz_yol.gd) 30 kare/sn, 6 kare evresinde örneklenir. Ölçü birimi dudak
## aralığı (1 = tam açık a). Satır başına ve toplam:
##   acilis   kapalıdan (≤ 0,12) açığa (≥ 0,55) geçişte ara kare sayısı (tepenin %15'i ile %85'i arasında kalan kareler) 0/1/2/3+
##   sicrama  ardışık iki kare arası en büyük fark (ortanca p95, en çok)
##   mbp      m/b/p'nin kendi ses aralığında açık (≥ 0,03) kare; kapalı tutma süresi ortanca/en kısa (ms)
##   unsuz    ünlü arasındaki k/d/t/n/l/r… ünsüzünde görülen en küçük aralık: ≤ 0,35 olanların payı
##   hiza     ağız yolu ile sesin hedefi arasındaki kayma (ms, + ağız geç; satır başına en iyi ilinti): ortanca, en küçük, en büyük
##   tepe     ünlü tepesi / hedef düzeyi: ortanca, p10
##   bitis    son sesten sonra dudağın kapanması (ms)
##   dolu     ünlünün kendi ses aralığında (≥ 40 ms, sözü bitiren ünlü dışında) hedefinin yarısından açık kare payı; ilk/son 33 ms ayrı
##   yer      ünlü tepesinin ünlü içindeki yeri (0 baş, 1 son): ortanca, p10, p90
##   tasma    ünlüler arası ≥ 60 ms'lik ünsüzün ortasında (%40–70) 0,45'ten açık kare payı
## Kullanım: godot --headless --path . res://tests/_agiz35/yol.tscn -- [--say=120] [--model=hikmet] [--uzak=0] [--dok] [ANAHTAR…]
##   --eski=<res://…/lip_eski.gd,res://…/yama_eski.gd>: aynı ölçü bir önceki zincirle (karşılaştırma; dosyalar depoda değil)
const L := preload("res://scripts/npc/lip_sync.gd")
const Yol := preload("res://scripts/npc/g_deri_yuz_yol.gd")
const DT := 1.0 / 30.0
var LE: GDScript
var YE: GDScript
var ar: Array


func _dizi(c: Dictionary, e: float, uz: float, dt := DT) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	var t := e
	var son: float = L.bitis(c)
	var w := PackedFloat32Array()
	w.resize(13)
	while t < son + 0.35:
		var h: PackedFloat32Array
		if LE == null:
			w = Yol.agirlik(c, ar, t, uz)
		else:
			w = _eski_adim(c, t, w, dt, uz)
		var g := 0.0
		for k in w.size():
			g += w[k] * float(ar[k])
		o.append(g)
		t += dt
	return o


func _eski_adim(c: Dictionary, t: float, w: PackedFloat32Array, dt: float, uz: float) -> PackedFloat32Array:
	var t1: float = LE.kisa_uzat(c, t)
	var ag: Vector3 = LE.poz(c, t1)
	var ek: Vector2 = LE.poz_ek(c, t)
	var t2 := t1 + (0.016 if t1 == t else 0.0)
	var ag2: Vector3 = LE.poz(c, t2)
	var ek2: Vector2 = LE.poz_ek(c, t2)
	if ag.x < 0.001 or ag2.x < ag.x:
		ag2.x = ag.x
		ek2 = ek
		t2 = t1
	var kp: float = LE.kapanis(c, t)
	var bc: Vector2 = LE.bicim(c, t2)
	bc.x = maxf(bc.x, LE.bicim(c, t1).x)
	var ce: float = ag2.x * LE.unlu_yayi(c, t2) * LE.kapanis_oncesi(c, t)
	var tv: float = LE.unsuz_tavan(c, t1)
	var ara: bool = LE.ara_unsuz(c, t)
	if ara:
		ce = maxf(ce, 0.40 * uz)
		tv = maxf(tv, 0.40 * uz)
	var h: PackedFloat32Array = YE.agirlik(LE.paylar(c, t2), ce * (1.0 - kp), Vector2(ek2.x * (1.0 - kp), maxf(ek2.y, kp)), bc, uz, ara)
	YE.tavanla(h, tv, bc.y)
	var sus: bool = YE.cene_payi(h) < 0.001
	var kapan: bool = sus and h[0] > 0.5
	var once: float = YE.cene_payi(w)
	var gel := 1.0 - exp(-dt / 0.014)
	var git := 1.0 - exp(-dt / (0.050 if sus and not kapan else 0.028))
	for i in 10:
		if kapan:
			w[i] = h[i]
		else:
			w[i] = lerpf(w[i], h[i], gel if h[i] > w[i] else git)
			if sus:
				w[i] = move_toward(w[i], h[i], dt * 1.6)
	var ac: float = YE.cene_payi(w)
	if not sus:
		var ch: float = YE.cene_payi(h)
		var ust := lerpf(once, ch, gel if ch > once else git)
		if ac > ust + 0.001:
			for i in range(1, 10):
				w[i] *= ust / ac
	return w


func _yuzde(a: Array, p: float) -> float:
	if a.is_empty():
		return -1.0
	a.sort()
	return a[clampi(int(p * (a.size() - 1) + 0.5), 0, a.size() - 1)]


func _ready() -> void:
	TranslationServer.set_locale("tr")
	var say := 0
	var model := "hikmet"
	var uz := 0.0
	var dok := false
	var anlar: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--say="):
			say = int(a.get_slice("=", 1))
		elif a.begins_with("--model="):
			model = a.get_slice("=", 1)
		elif a.begins_with("--uzak="):
			uz = float(a.get_slice("=", 1))
		elif a.begins_with("--eski="):
			LE = load(a.get_slice("=", 1).get_slice(",", 0))
			YE = load(a.get_slice("=", 1).get_slice(",", 1))
		elif a == "--dok":
			dok = true
		else:
			anlar.append(a)
	ar = Yol.Veri.ARALIK[model]
	L.cizelge("x")
	var hep: Array = L._dizin.keys().filter(func(k: String) -> bool: return k.begins_with("D"))
	hep.sort()
	for i in say:
		anlar.append(hep[int(float(i) * hep.size() / say)])
	var ac := [0, 0, 0, 0]
	var sic: Array = []
	var sic_en := 0.0
	var mbp := 0
	var mbp_kare := 0
	var mbp_acik := 0
	var tut: Array = []
	var uns := 0
	var uns_dar := 0
	var hiza: Array = []
	var tepe: Array = []
	var bit: Array = []
	var dolu := [0, 0, 0, 0, 0, 0]
	var yer: Array = []
	var tas := [0, 0]
	for an: String in anlar:
		var c: Dictionary = L.cizelge(an)
		if c.is_empty():
			print("YOL35 cizelge yok ", an)
			continue
		L.harf_ayir(c, tr(an))
		var ts: PackedFloat32Array = c["t"]
		var vs: PackedByteArray = c["v"]
		var n := ts.size()
		var son: float = L.bitis(c)
		for ev in 6:
			var e := ev * DT / 6.0
			var z := _dizi(c, e, uz)
			var en := 0.0
			for i in range(1, z.size()):
				en = maxf(en, absf(z[i] - z[i - 1]))
			sic.append(en)
			sic_en = maxf(sic_en, en)
			# açılışlar
			var i := 1
			while i < z.size() - 1:
				if z[i] >= 0.55 and z[i] >= z[i - 1] and z[i] > z[i + 1]:
					var b := i
					while b > 0 and z[b] > 0.15 * z[i] and z[b] > 0.12 and b > i - 9:
						b -= 1
					if z[b] <= maxf(0.15 * z[i], 0.12):
						var u := b + 1
						while z[u] < 0.85 * z[i]:
							u += 1
						ac[mini(u - b - 1, 3)] += 1
				i += 1
			if dok and ev == 0:
				for k in n:
					var s1: float = ts[k + 1] if k + 1 < n else ts[k] + 0.1
					var zs := ""
					for q in 5:
						zs += " %.2f" % L.zarf(c, lerpf(ts[k], s1, 0.1 + 0.2 * q))
					print("SES %s %.3f %3.0f ms %s zarf%s" % [an, ts[k], 1000.0 * (s1 - ts[k]), L.AD[vs[k]], zs])
				for q in z.size():
					var t := e + q * DT
					var j: int = L._bul(c, t)
					var bi := ""
					if LE == null:
						var w := Yol.agirlik(c, ar, t, uz)
						for k in w.size():
							bi += (" %s%.2f" % [Yol.Veri.SIRA[k], w[k]]) if w[k] > 0.03 else ""
					print("KARE %s t=%.3f %s g=%.2f %s  %s" % [an, t, L.AD[vs[j]] if j >= 0 else "-", z[q], "#".repeat(int(z[q] * 40)), bi])
			for k in n - 1:
				var v := int(vs[k])
				if v == L.KAPALI:
					for q in range(int(ceil((ts[k] - e) / DT)), int(floor((ts[k + 1] - e) / DT)) + 1):
						if q >= 0 and q < z.size():
							mbp_kare += 1
							mbp_acik += int(z[q] >= 0.03)
				elif v == L.ORTA and k > 0 and vs[k - 1] in L.UNLU and vs[k + 1] in L.UNLU:
					var m := 9.0
					for q in range(int(ceil((ts[k] - 0.012 - e) / DT)), int(floor((ts[k + 1] + 0.012 - e) / DT)) + 1):
						if q >= 0 and q < z.size():
							m = minf(m, z[q])
					if m < 9.0:
						uns += 1
						uns_dar += int(m <= 0.35)
		# süre ve hiza 240 kare/sn'de
		var f := _dizi(c, 0.0, uz, 1.0 / 240.0)
		for k in n:
			var b := ts[k]
			var s: float = ts[k + 1] if k + 1 < n else b + 0.045
			if vs[k] == L.KAPALI:
				mbp += 1
				var o := clampi(int(0.5 * (b + s) * 240.0), 0, f.size() - 1)
				var x := o
				var y := o
				while x > 0 and f[x - 1] < 0.03:
					x -= 1
				while y < f.size() - 1 and f[y + 1] < 0.03:
					y += 1
				tut.append(0.0 if f[o] >= 0.03 else (y - x + 1) / 0.24)
			elif vs[k] in L.UNLU:
				var hd := float(ar[Yol._SEKIL[int(vs[k])]])
				var m := 0.0
				for q in range(maxi(int((b - 0.02) * 240.0), 0), mini(int((s + 0.02) * 240.0), f.size())):
					m = maxf(m, f[q])
				tepe.append(minf(m / hd, 1.3))
				if s - b >= 0.040 and k + 1 < n and vs[k + 1] != L.DINLENME:
					var ty := b
					var tm := 0.0
					for q in range(maxi(int(b * 240.0), 0), mini(int(s * 240.0) + 1, f.size())):
						var ac_ := int(f[q] >= 0.5 * hd)
						dolu[0] += 1
						dolu[1] += ac_
						if q / 240.0 < b + 0.033:
							dolu[2] += 1
							dolu[3] += ac_
						if q / 240.0 > s - 0.033:
							dolu[4] += 1
							dolu[5] += ac_
					for q in range(maxi(int((b - 0.03) * 240.0), 0), mini(int((s + 0.03) * 240.0) + 1, f.size())):
						if f[q] > tm + 0.002:
							tm = f[q]
							ty = q / 240.0
					yer.append((ty - b) / (s - b))
			elif vs[k] != L.DINLENME and s - b >= 0.060 and k > 0 and k + 1 < n and vs[k - 1] in L.UNLU and vs[k + 1] in L.UNLU:
				for q in range(int((b + 0.4 * (s - b)) * 240.0), mini(int((b + 0.7 * (s - b)) * 240.0) + 1, f.size())):
					tas[0] += 1
					tas[1] += int(f[q] > 0.45)
		# ses hizası: ağız yolu ile sesin basamaklı hedefi (ünlü düzeyi, ünsüz 0,2, kapalı 0) arasında ilintiyi en büyük yapan kayma
		var hed := PackedFloat32Array()
		hed.resize(f.size())
		for q in f.size():
			var j: int = L._bul(c, q / 240.0)
			var v := int(vs[j]) if j >= 0 else 0
			hed[q] = float(ar[Yol._SEKIL[v]]) if v in L.UNLU else (0.0 if v == L.KAPALI or v == L.DINLENME else 0.2)
		var eniyi := -9.0
		var kay := 0
		for ky in range(-24, 25):
			var tp := 0.0
			for q in range(maxi(ky, 0), mini(f.size(), f.size() + ky)):
				tp += f[q] * hed[q - ky]
			if tp > eniyi:
				eniyi = tp
				kay = ky
		hiza.append(kay / 0.24)
		var q0 := int(son * 240.0)
		while q0 < f.size() and f[q0] >= 0.03:
			q0 += 1
		bit.append((q0 / 240.0 - son) * 1000.0)
	var at := maxi(ac[0] + ac[1] + ac[2] + ac[3], 1)
	print("YOL35 %s model=%s uzak=%.1f satir=%d" % ["ESKI" if LE else "YENI", model, uz, anlar.size()])
	print("  acilis ara kare 0/1/2/3+: %d %d %d %d  (%%%.0f %%%.0f %%%.0f %%%.0f)" % (ac + ac.map(func(q): return 100.0 * q / at)))
	print("  sicrama ortanca=%.2f p95=%.2f en=%.2f" % [_yuzde(sic, 0.5), _yuzde(sic, 0.95), sic_en])
	print("  mbp=%d acik_kare=%d/%d tutma ortanca=%.0f en_kisa=%.0f alti70=%d" % [mbp, mbp_acik, mbp_kare, _yuzde(tut, 0.5), _yuzde(tut, 0.0),
		tut.filter(func(q): return q < 68.0).size()])
	print("  unsuz <=0.35: %d/%d (%%%.0f)" % [uns_dar, uns, 100.0 * uns_dar / maxi(uns, 1)])
	print("  hiza ortanca=%.0f en=%.0f..%.0f ms | tepe/hedef ortanca=%.2f p10=%.2f | bitis ortanca=%.0f p90=%.0f ms" % [_yuzde(hiza, 0.5), _yuzde(hiza, 0.0),
		_yuzde(hiza, 1.0), _yuzde(tepe, 0.5), _yuzde(tepe, 0.1), _yuzde(bit, 0.5), _yuzde(bit, 0.9)])
	print("  dolu=%%%.0f ilk33=%%%.0f son33=%%%.0f | yer ortanca=%.2f p10=%.2f p90=%.2f | tasma=%%%.0f" % [100.0 * dolu[1] / maxi(dolu[0], 1),
		100.0 * dolu[3] / maxi(dolu[2], 1), 100.0 * dolu[5] / maxi(dolu[4], 1), _yuzde(yer, 0.5), _yuzde(yer, 0.1), _yuzde(yer, 0.9), 100.0 * tas[1] / maxi(tas[0], 1)])
	get_tree().quit()
