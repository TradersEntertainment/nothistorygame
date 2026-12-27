extends "res://tests/_onar/D_yuz.gd"
## İkinci göz: yüz sürücüsünün sınır durumları (başsız, < 40 sn). Üzgün/gülen dinleyende germe, kare kenarı, duraklatma,
## büyük dt, silinen kişi / Hud, kurulmamış yüz, uzakta kart; ağız yolunda yedek (metin) çizelgeler ve biçim sürekliliği.
##   godot --headless --path . res://tests/_onar/D_goz.tscn


## köşenin dikey yeri (tools/agiz35/sekil.py kose: GUL 0,62, UZ −0,42)
func _kose(y) -> float:
	return 0.62 * y._yama_w[Yama.GUL_] - 0.42 * y._yama_w[Yama.UZ_]


func _ready() -> void:
	TranslationServer.set_locale("tr")
	kam = Camera3D.new()
	add_child(kam)
	kam.current = true
	hud = Hud.new()
	add_child(hud)
	await get_tree().process_frame
	var r := _kisi("fatih")
	var k: Node3D = r[0]
	var y = r[1]
	_uzakta(1.0)
	hud.line_open = true
	k.set("look_target", self)
	# --- 10: germe, ifadeli dinleyende
	for md: String in ["", "sad", "happy", "worried"]:
		y.rig.mood = md
		y._kip_t = 5.0
		y._kip_ara = 99.0
		for i in 90:
			y._guncelle(DT)
		var bas := _kose(y)
		var genis0: float = y._yama_w[Yama.GUL_]
		y._kip_tur = 2
		y._kip_t = 0.0
		var ust := 0.0
		var alt := 0.0
		var gen := 0.0
		for i in 66:
			y._guncelle(DT)
			ust = maxf(ust, _kose(y) - bas)
			alt = minf(alt, _kose(y) - bas)
			gen = maxf(gen, y._yama_w[Yama.GUL_] - genis0)
		for i in 60:
			y._guncelle(DT)
		_d("germe_kose_%s" % (md if md != "" else "notr"), ust < 0.09 and alt > -0.09 and gen > 0.1 and absf(_kose(y) - bas) < 0.01,
			"taban=%.2f yukari=%.3f asagi=%.3f genisleme=%.2f" % [bas, ust, alt, gen])
	y.rig.mood = ""
	# --- 6: kare kenarında gidip gelen yüz: kapı kapanmaz, sıfırlanmaz
	_satir(k, "D0_G_ARROWS")
	var kapandi := 0
	for i in 60:
		kam.rotation.y = PI if i % 3 else 0.0
		_adim(y, i * 16.67)
		kapandi += int(not y._kapi)
	_d("kare_kenari_kapi", kapandi == 0, "kapali_kare=%d" % kapandi)
	kam.rotation.y = 0.0
	# --- büyük dt ve sıfır dt
	_uzakta(3.0)
	for d: float in [0.0, 0.5, 2.0, DT]:
		hud.simdiki["t0"] = Time.get_ticks_msec() - 400
		y._guncelle(d)
		var sonlu := true
		for v in y._yama_w:
			sonlu = sonlu and is_finite(v) and v >= 0.0 and v <= 1.6
		_d("dt_%.2f" % d, sonlu and is_equal_approx(y._yama_uz(), 1.0), str(Array(y._yama_w).map(func(v): return snappedf(v, 0.01))))
	# --- duraklatma (> 500 ms ara): sıfırlanır, aynı karede yeniden yazılır (uzaklık payı da)
	k.set("talking", false)
	hud.line_open = false
	for i in 60:
		y._guncelle(DT)
	y._son_ms = Time.get_ticks_msec() - 900
	y._guncelle(DT)
	_d("duraklatma_sonrasi_dud", absf(y._yama.get_blend_shape_value(Yama.DUD_) - 1.0) < 0.01 and not y._sifir,
		"%.2f" % y._yama.get_blend_shape_value(Yama.DUD_))
	# --- 8: kapı kapanıp açılınca susan kişide pay ve kemikler yerinde
	kam.rotation.y = PI
	for i in 20:
		y._guncelle(DT)
	var kapali: bool = not y._kapi and y._sifir
	kam.rotation.y = 0.0
	y._guncelle(DT)
	_d("kapi_ac_kapa", kapali and y._kapi and absf(y._yama.get_blend_shape_value(Yama.DUD_) - 1.0) < 0.01, "%.2f" % y._yama.get_blend_shape_value(Yama.DUD_))
	# --- 4: uzakta (30 m) kart; g_deri.gd bekçisinin göreceği kartta()
	_uzakta(30.0)
	for i in 20:
		y._guncelle(DT)
	_d("uzakta_kartsiz", y._sifir and not y.kartta(), "")
	_satir(k, "D0_G_ARROWS")
	hud._live.target = k
	var en := 0.0
	for i in 90:
		_adim(y, 300 + i * 16.67)
		en = maxf(en, y._yama_acik)
	_d("uzakta_kartta", y.kartta() and en > 0.2 and absf(y._kam_uzak - 1.9) < 0.01, "cene=%.2f" % en)
	# kartın kişisi silinir; Hud silinir (sahne değişimi)
	var gecici := Node3D.new()
	add_child(gecici)
	hud._live.target = gecici
	gecici.free()
	_d("kart_kisisi_silindi", not y.kartta(), "")
	var bos = Yuz.new()
	_d("kurulmamis_yuz", not bos.kartta(), "")
	hud._live.target = k
	hud.free()
	y._guncelle(DT)
	for i in 20:
		y._guncelle(DT)
	_d("hud_silindi", not y.kartta() and y._sifir, "")
	hud = Hud.new()
	add_child(hud)
	k.free()
	y.guncelle(DT)
	_d("kisi_silindi", not y.var_mi and not y.kartta(), "")
	_yol()
	print("DGOZ %s hata=%d" % ["PASS" if hata == 0 else "FAIL", hata])
	get_tree().quit(0 if hata == 0 else 1)


## Metinden yedek çizelgeler ve gerçek satırlar: aralık (_ham) ve biçimin aralıkla çarpımı 1 ms'de sıçramaz
func _yol() -> void:
	var Y := preload("res://scripts/npc/g_deri_yuz_yol.gd")
	var L := preload("res://scripts/npc/lip_sync.gd")
	var hep: Array = L._dizin.keys().filter(func(q: String) -> bool: return q.begins_with("D"))
	hep.sort()
	var ar: Array = Y.Veri.ARALIK["tolga2"]
	var cz: Array = []
	for i in 6:
		var an: String = hep[int((i + 0.5) * hep.size() / 6)]
		var c: Dictionary = L.cizelge(an).duplicate()
		c.erase("yol2")
		cz.append([an, c])
		cz.append(["metin:" + an, L.metin_cizelge(tr(an).left(60), 3.0)])
	for m: String in ["Bas, as, aş! Ay... Yas.", "Mmm.", "...", "Oğuz?", "Ssst! Şşş."]:
		cz.append(["metin:" + m, L.metin_cizelge(m, 1.6)])
	var basamak := 0
	var bicim := 0
	var en_b := 0.0
	var gec := 0.0
	for e: Array in cz:
		var c: Dictionary = e[1]
		L.harf_ayir(c, str(e[0]).trim_prefix("metin:") if str(e[0]).begins_with("metin:") else tr(e[0]))
		var y: Dictionary = Y.hazirla(c, ar)
		var ts: PackedFloat32Array = c["t"]
		for uz: float in [0.0, 1.0]:
			var on := -1.0
			var ob := PackedFloat32Array()
			var son := minf(ts[-1] + 0.3, 4.0)
			for q in range(-50, int(son * 1000.0)):
				var t := q * 0.001
				var x: float = Y._ham(c, y, t, uz).x
				if on >= 0.0 and absf(x - on) > 0.028:
					basamak += 1
					print("BASAMAK %s t=%.3f %.3f -> %.3f" % [e[0], t, on, x])
				on = x
				var b: PackedFloat32Array = Y.bicim(c, t)
				var g: float = maxf(x, 0.0)
				if not ob.is_empty():
					var f := 0.0
					for i in b.size():
						f = maxf(f, absf(b[i] - ob[i]) * minf(g, 1.0))
					en_b = maxf(en_b, f)
					if f > 0.12:
						bicim += 1
						print("BICIM %s t=%.3f g=%.2f fark=%.2f" % [e[0], t, g, f])
				ob = b
			# satır sonu: son sesten 0,25 sn sonra ağız kapalı (HIZ_SUS)
			var a: PackedFloat32Array = Y.agirlik(c, ar, ts[-1] + 0.25, uz)
			for v in a:
				gec = maxf(gec, v)
	_d("yol_basamak", basamak == 0, str(basamak))
	_d("bicim_sicramasi", bicim == 0, "%d en=%.3f" % [bicim, en_b])
	_d("satir_sonu_kapali", gec < 0.01, "%.3f" % gec)
