extends Node
const Eski := preload("res://tests/_agiz33h/lip_sync_eski.gd")
## G33h ÜNLÜ TEPE SÜRESİ (başsız): oyunun LipSync.poz()'u gerçek çizelgede (vizem_tr.res) 30 kare/sn'lik kare anlarında,
## 6 evrede (0, 5.5, … 27.5 ms). Her ünlü için: süre, tepe çene (bütün evrelerde en çok), "tepe karesi" sayısı (çene ≥
## 0,8 × o ünlünün tepesi ve ≥ 0,15) evre başına en az/ortalama. Kısa ünlüde (≤ 90 ms) evrelerin kaçında tepe tek kare.
## Tepe karesi: ünlünün [b − 35 ms, s + 35 ms] penceresinde çene ≥ 0,75 × ünlü pozu × zarf payı (ünlü ortasında) ve biçim
## uyuyor (O/U: yuvarlak ≥ 0,5 × poz; E/I: geniş ≥ 0,5 × poz). --eski: G33g sonu lip_sync (tests/_agiz33h/lip_sync_eski.gd).
## Kullanım: godot --headless --path . res://tests/_agiz33h/zaman.tscn -- ANAHTAR [ANAHTAR...] [--dok] [--eski]


func _ready() -> void:
	TranslationServer.set_locale("tr")
	var dok := false
	var eski := "--eski" in OS.get_cmdline_user_args()
	var anlar: Array = []
	for a in OS.get_cmdline_user_args():
		if a == "--eski":
			pass
		elif a == "--dok":
			dok = true
		else:
			anlar.append(a)
	var top_kisa := 0
	var top_tek := 0
	var top_sifir := 0
	var top_uns := 0
	var top_uns_acik := 0
	var top_mbp := 0
	var top_mbp_acik := 0
	for an: String in anlar:
		var c := LipSync.cizelge(an)
		if c.is_empty():
			print("ZAMAN %s cizelge_yok" % an)
			continue
		var ts: PackedFloat32Array = c["t"]
		var vs: PackedByteArray = c["v"]
		var son := LipSync.bitis(c)
		var seg := ""
		for i in ts.size():
			var s2: float = ts[i + 1] if i + 1 < ts.size() else ts[i] + 0.1
			seg += " %.3f-%.3f:%s" % [ts[i], s2, LipSync.AD[vs[i]]]
		print("CIZELGE %s%s" % [an, seg])
		# evre başına kare dizisi
		var ev := []
		for e in 6:
			var dz := []
			var t := e * 0.0055
			while t < son + 0.1:
				dz.append([t, Eski.poz(c, t) if eski else LipSync.poz(c, t)])
				t += 1.0 / 30.0
			ev.append(dz)
		if dok:
			for kq: Array in ev[0]:
				var i := LipSync._bul(c, kq[0])
				print("KARE %s t=%.3f vz=%s cene=%.3f yuv=%.3f gen=%.3f" % [an, kq[0], LipSync.AD[vs[i]] if i >= 0 else "-", kq[1].x, kq[1].y, kq[1].z])
		# ünlü–ünsüz–ünlü: ünsüzün kendi aralığında (± 10 ms) en az bir evrede bile çene ≤ 0,5 × komşu ünlü tepelerinin
		# küçüğü olan kare yoksa "kapanmayan"
		for i in range(1, ts.size() - 1):
			if not (vs[i] in [LipSync.ORTA, LipSync.DIS]) or not (vs[i - 1] in LipSync.UNLU) or not (vs[i + 1] in LipSync.UNLU):
				continue
			var b: float = ts[i]
			var s: float = ts[i + 1]
			var komsu := 9.0
			for k in [i - 1, i + 1]:
				var bk: float = ts[k]
				var sk: float = ts[k + 1] if k + 1 < ts.size() else bk + 0.1
				var tp := 0.0
				for dz: Array in ev:
					for kq: Array in dz:
						if kq[0] >= bk and kq[0] < sk:
							tp = maxf(tp, kq[1].x)
				komsu = minf(komsu, tp)
			var kapandi := 0
			for dz: Array in ev:
				var en := 9.0
				for kq: Array in dz:
					if kq[0] >= b - 0.01 and kq[0] < s + 0.01:
						en = minf(en, kq[1].x)
				if en <= 0.5 * komsu:
					kapandi += 1
			top_uns += 1
			if kapandi < 3:
				top_uns_acik += 1
				print("UNSUZ_ACIK %s %s %.3f-%.3f sure=%.0fms kapanan_evre=%d/6" % [an, LipSync.AD[vs[i]], b, s, (s - b) * 1000.0, kapandi])
		# G33h tur 3: m/b/p'nin KENDİ ses aralığındaki (şerit etiketi [M]) karelerde ağız açık mı (çene > 0,02)
		for i in ts.size():
			if vs[i] != LipSync.KAPALI:
				continue
			var mb: float = ts[i]
			var ms: float = ts[i + 1] if i + 1 < ts.size() else mb + 0.1
			var acik := 0
			var tum := 0
			for dz: Array in ev:
				for kq: Array in dz:
					if kq[0] >= mb and kq[0] < ms:
						tum += 1
						if kq[1].x > 0.02:
							acik += 1
			top_mbp += tum
			top_mbp_acik += acik
			if acik > 0:
				print("MBP_ACIK %s %.3f-%.3f sure=%.0fms acik_kare=%d/%d" % [an, mb, ms, (ms - mb) * 1000.0, acik, tum])
		for i in ts.size():
			if not (vs[i] in LipSync.UNLU):
				continue
			var b: float = ts[i]
			var s: float = ts[i + 1] if i + 1 < ts.size() else b + 0.1
			var vz: int = vs[i]
			var pz: Array = LipSync.POZ[vz]
			var zo := LipSync.zarf(c, 0.5 * (b + s))
			var tz := 1.0 if zo < 0.0 else clampf(LipSync.TUT_ZARF + (1.0 - LipSync.TUT_ZARF) * zo / 0.8, 0.0, 1.0)
			var ref := 0.75 * float(pz[0]) * tz
			var tepe := 0.0
			var say_en := 99
			var say_top := 0
			var tek := 0
			for dz: Array in ev:
				var n := 0
				for kq: Array in dz:
					if kq[0] >= b - 0.035 and kq[0] <= s + 0.035:
						var q: Vector3 = kq[1]
						var bicim := (vz != LipSync.YUV_O and vz != LipSync.YUV_U or q.y >= 0.5 * float(pz[1])) \
							and (vz != LipSync.GEN_E and vz != LipSync.GEN_I or q.z >= 0.5 * float(pz[2]))
						if bicim:
							tepe = maxf(tepe, q.x)
						if q.x >= ref and bicim:
							n += 1
				say_en = mini(say_en, n)
				say_top += n
				if n <= 1:
					tek += 1
			var kisa := s - b <= 0.09
			if kisa:
				top_kisa += 1
				if say_en <= 1:
					top_tek += 1
				if say_en == 0:
					top_sifir += 1
			print("UNLU %s %s %.3f-%.3f sure=%.0fms poz=%.2f tepe=%.3f tepe_kare_en=%d ort=%.1f tek_evre=%d/6%s" % [an,
				LipSync.AD[vs[i]], b, s, (s - b) * 1000.0, float(LipSync.POZ[vs[i]][0]), tepe, say_en, say_top / 6.0, tek,
				" KISA" if kisa else ""])
	print("ZAMAN_TOPLAM kisa_unlu=%d tepe_tek_kare=%d tepe_yok=%d unsuz=%d unsuz_kapanmayan=%d mbp_kare=%d mbp_acik_kare=%d" % [top_kisa, top_tek, top_sifir, top_uns, top_uns_acik, top_mbp, top_mbp_acik])
	get_tree().quit()
