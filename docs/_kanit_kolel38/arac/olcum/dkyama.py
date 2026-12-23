import sys
f=sys.argv[1]; s=open(f).read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:100]); s=s.replace(a,b)
r('''var _dirsek: Array[Array] = []      # [ara,''','''## GOZ_K43_KOL3 md. 2-3 DİRSEK KATI ("dirsek içi eriyor, yen boru gibi C kıvrılıyor, desen iki kat uzuyor, kıvrımda kara delik"): geçiş
## kolun her yanında aynı uzunluktaydı: iç yüzdeki kumaş kısacık yayda eziliyor, dış yüzdeki 3-4 kat geriliyordu. Şimdi geçişin
## boyu bükülme yönüne göre değişir (Vector3: iç yüz, yanlar, dış yüz; ön kol boyu): iç yüzde üst kol ile ön kol düz kalıp açıortayda
## keskin bir katla birleşir (fazla kumaş içeride gizlenir), dış yüzde uzama bütün bölgeye yayılır. İç yüz KAT_KENAR'a dek bölünür.
## Bol yende (yarıçap KAT_BOL) katın iki yanına ikinci bir oluk: bükülünce ara kemiğin payı derinleştirir. GDERI_DIRSEKKAT0=1: eskisi
static var DIRSEK_KAT := not OS.has_environment("GDERI_DIRSEKKAT0")
const KAT_GECIS := Vector3(0.05, 0.4, 0.48)
const KAT_YAN := Vector2(0.25, 0.85)            # iç yüz geçişinin başladığı ve bittiği yer (1: tam bükülme yanı, 0: yan)
const KAT_KENAR := 0.06                         # iç yüzde kol boyunca en uzun kenar
const KAT_BOL := Vector2(0.24, 0.36)
const KAT_OLUK := Vector4(0.1, 0.29, 0.055, 0.12)     # olukların yeri (yanda, içte), yarı genişliği (ön kol boyu), ara kemiğin payı
const KAT_DIS := 0.85                           # ayrı dış yenin dirsek ucundaki yüzü ön kolu bu payla izler (geride sarkar)
const KISA_AZ := 0.055                          # yen ağzı sayılan halka duvarın en az ortalama kalınlığı (ön kol boyu)
const KISA_KAT := 0.5                           # ağzın içteki yeri kolun yarıçapının bu katından yakınsa kata girer
const KAT_NORMAL := 0.012                       # oluğun dinlenme normallerindeki derinliği (ön kol boyu)
var _dirsek: Array[Array] = []      # [ara,''')
r('''			key += "|dirsek5" if DIS_YEN else "|dirsek2"
''','''			key += ("|dirsek5" if DIS_YEN else "|dirsek2") + ("k12" if DIRSEK_KAT else "")
''')
r('''"SANDIKALT", "DAVUL"]''','''"SANDIKALT", "DAVUL", "DIRSEKKAT"]''')
r('''		# Dış yenin bükülme yanı: modelin önü (ağ uzayı)
		var one := Vector3.ZERO
		if not dy.is_empty():
''','''		# Bükülme yanı: modelin önü (ağ uzayı)
		var one := Vector3.ZERO
		if not dy.is_empty() or DIRSEK_KAT:
''')
r('''			if OS.has_environment("GDERI_DBG"):
				print("GDERI dis yen''','''			if OS.has_environment("GDERI_DBG") and not dy.is_empty():
				print("GDERI dis yen''')
r('''		for tur in 4:
			# Yer başına normal''','''		# Kolun ortası (kemik yenin iç duvarına yakın olabiliyor: Nihat) ve çevredeki yer: 1 bükülme yanı, -1 dirsek ucu
		var yny := ek.cross(one)
		var mrk: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]      # kolun kendisi, ayrı dış yen
		var yar: Array[float] = [0.0, 0.0]                          # yarıçapı (ön kol boyu)
		for t in 2 if DIRSEK_KAT else 0:
			var x: Array[float] = []
			var y: Array[float] = []
			for k: int in ic:
				if absf(ic[k][0]) < 0.35 and ic[k][2] == (t == 1):
					x.append((v[k] - f0).dot(one))
					y.append((v[k] - f0).dot(yny))
			if x.size() > 7:
				x.sort()
				y.sort()
				var j := int(x.size() * 0.04)
				mrk[t] = one * (x[j] + x[-1 - j]) * 0.5 + yny * (y[j] + y[-1 - j]) * 0.5
				yar[t] = (x[-1 - j] - x[j] + y[-1 - j] - y[j]) * 0.25 / boy
		# Dirsekte biten sıvalı yen (işçi, çaycı) kolla tek parça olabiliyor: kolu çepeçevre saran, bileğe bakan halka duvar yenin ağzıdır.
		# Ağzın bükülme yanı kata giriyorsa yen ön kolu izlemez, eski yumuşak geçişle ara kemikte biter: [ağzın yeri, orta yarıçap] × 12 dilim
		var agiz: Array[Vector2] = []
		if DIRSEK_KAT and dy.is_empty() and yar[0] > 0.0:
			var dik: Array[Array] = []      # [dilim, s, yarıçap aralığı, orta yarıçap]
			for t in range(0, idx.size() - 2, 3):
				if not (ic.has(idx[t]) and ic.has(idx[t + 1]) and ic.has(idx[t + 2])):
					continue
				var a := v[idx[t]] - f0 - mrk[0]
				var b := v[idx[t + 1]] - f0 - mrk[0]
				var c := v[idx[t + 2]] - f0 - mrk[0]
				if (c - a).cross(b - a).normalized().dot(ek) < 0.6:
					continue
				var o := (a + b + c) / 3.0
				var r3 := [(a - ek * a.dot(ek)).length() / boy, (b - ek * b.dot(ek)).length() / boy, (c - ek * c.dot(ek)).length() / boy]
				dik.append([posmod(int(floor(atan2(o.dot(yny), o.dot(one)) / TAU * 12.0 + 0.5)), 12), o.dot(ek) / boy, r3.max() - r3.min(), (r3.max() + r3.min()) * 0.5])
			var en := KISA_AZ
			for h in 9:
				var s0 := 0.05 * h
				var gen: Array[float] = []
				var yer: Array[Vector3] = []
				gen.resize(12)
				yer.resize(12)
				for q in dik:
					if absf(q[1] - s0) < 0.09:
						gen[q[0]] = maxf(gen[q[0]], q[2])
						yer[q[0]] += Vector3(q[1], q[3], 1.0) * float(q[2])
				var ort := 0.0
				var bos := 0
				for q in gen:
					ort += q / 12.0
					bos += int(q < 0.03)
				if bos > 1 or ort <= en:
					continue
				en = ort
				agiz.clear()
				for q in 12:
					var y: Vector3 = yer[q] + (yer[(q + 1) % 12] + yer[(q + 11) % 12]) * 0.5
					agiz.append(Vector2(y.x, y.y) / maxf(y.z, 1e-6))
			if not agiz.is_empty():
				var icte := (agiz[0].x + agiz[1].x + agiz[11].x) / 3.0
				if OS.has_environment("GDERI_DBG"):
					print("GDERI agiz %s %s ic=%.2f yar=%.2f en=%.3f" % [ad, yan, icte, yar[0], en])
				if icte > yar[0] * KISA_KAT:
					agiz.clear()
		var on_c := func(k: int) -> float:
			var q := v[k] - f0 - mrk[int(ic[k][2])]
			return (q - ek * q.dot(ek)).normalized().dot(one)
		for tur in 5 if DIRSEK_KAT else 4:
			# Yer başına normal''')
r('''					if not ic.has(a) or not ic.has(b) or v[a].distance_to(v[b]) <= DIRSEK_KENAR * boy:
						continue
''','''					if not ic.has(a) or not ic.has(b):
						continue
					# İç yüzde kol boyunca sık (kat keskin, oluk okunur); çevre boyunca eski aralık yeter
					var sik := DIRSEK_KAT and absf(float(ic[a][0]) - float(ic[b][0])) > KAT_KENAR and minf(absf(ic[a][0]), absf(ic[b][0])) < KAT_OLUK.y + KAT_OLUK.z \
							and maxf(on_c.call(a), on_c.call(b)) > 0.3
					if v[a].distance_to(v[b]) <= DIRSEK_KENAR * boy and not sik:
						continue
''')
r('''			var hu := (1.0 - smoothstep(-DIRSEK_GECIS, 0.0, s)) * top
			var hf := smoothstep(0.0, DIRSEK_GECIS, s) * top
			var dk := v[k] - f0
			if dyen:
''','''			var hu := (1.0 - smoothstep(-DIRSEK_GECIS, 0.0, s)) * top
			var hf := smoothstep(0.0, DIRSEK_GECIS, s) * top
			var dk := v[k] - f0
			if DIRSEK_KAT:
				# t: üst koldan (0) ara kemikten (0,5) geçip ön kola (1), neredeyse doğrusal: uzama bölgeye eşit yayılır
				var c: float = on_c.call(k)
				var gec := lerpf(KAT_GECIS.y, KAT_GECIS.x, smoothstep(KAT_YAN.x, KAT_YAN.y, c)) if c > KAT_YAN.x else lerpf(KAT_GECIS.y, KAT_GECIS.z, smoothstep(0.0, 1.0, KAT_YAN.x - c))
				var x := clampf(s / gec * 0.5 + 0.5, 0.0, 1.0)
				var t := lerpf(smoothstep(0.0, 1.0, x), x, 0.5)
				if dyen:
					t *= lerpf(DIS_YEN_PAY.y, KAT_DIS, smoothstep(0.2, 0.9, -c))
				# Dirsekte biten sıvalı yen (işçi) ön kolu izlemez: eski yumuşak geçişle ara kemikte biter, ağzı kata girmez
				var kisa := 0.0
				if not agiz.is_empty():
					var q := dk - mrk[0]
					var da := fposmod(atan2(q.dot(yny), q.dot(one)) / TAU * 12.0, 12.0)
					var ay := agiz[int(da) % 12].lerp(agiz[(int(da) + 1) % 12], da - floorf(da))
					kisa = 1.0 if s < ay.x - 0.07 else (0.0 if s > ay.x + 0.09 else smoothstep(0.88, 1.0, (q - ek * q.dot(ek)).length() / (boy * ay.y)))
				hu = lerpf(maxf(1.0 - 2.0 * t, 0.0) * top, hu, kisa)
				hf = maxf(2.0 * t - 1.0, 0.0) * top * (1.0 - kisa)
				# İkinci kat: katın iki yanında, dirsek ucuna doğru birleşen oluk (yalnız bol kumaşta)
				var bol := smoothstep(KAT_BOL.x, KAT_BOL.y, yar[int(dyen)]) * smoothstep(0.15, 0.5, c) * (1.0 - kisa)
				if bol > 0.01 and not (s > 0.0 and dyen and s > KAT_OLUK.y):
					var u := (absf(s) - lerpf(KAT_OLUK.x, KAT_OLUK.y, smoothstep(0.1, 0.9, c))) / KAT_OLUK.z
					var h := exp(-u * u) * bol
					hu *= 1.0 - KAT_OLUK.w * h if s < 0.0 else 1.0
					hf *= 1.0 - KAT_OLUK.w * h if s > 0.0 else 1.0
					var eg := -2.0 * u * h * KAT_NORMAL / KAT_OLUK.z * signf(s) * signf(n[k].dot(dk - ek * dk.dot(ek)))
					n[k] = (n[k] + ek * eg).normalized()
					normal_degisti = true
			elif dyen:
''')
r('''	if bolundu:
		arr[Mesh.ARRAY_VERTEX] = v
''','''	if bolundu or normal_degisti:
		arr[Mesh.ARRAY_VERTEX] = v
''')
r('''	var bolundu := false
	for yan: String in ["L_", "R_"]:
		var ara''','''	var bolundu := false
	var normal_degisti := false
	for yan: String in ["L_", "R_"]:
		var ara''')
s=s.replace('const DIRSEK_BOLGE := 0.5\n','static var DIRSEK_BOLGE := 0.5 if OS.has_environment("GDERI_DIRSEKKAT0") else 0.62\n')
open(f,'w').write(s)
