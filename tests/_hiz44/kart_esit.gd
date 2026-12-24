extends "res://tests/_hiz44/hiz.gd"
## HIZ 44: kart tutuşu aramalarının (Kavrama.kart_poz, GDeri._oku_kart_ara) hızlı yolu eskisiyle bit bit aynı mı.
## godot --headless --fixed-fps 60 --path . res://tests/_hiz44/kart_esit.tscn -- n=8 [modeller=...]
## sen=kagit mod=dok dosya=/tam/yol.bin: kişiler ölçeği ve yeri oynayan kâğıdı okur/gösterir, poz dökümü (kiyas.py; eski yol GDERI_HIZ0=1)
## Her model, iki el, kalınlık ve ölçek adım adım (elden ele geçen yaprak gibi): KARTESIT satırı, sonda PASS/FAIL ve süreler.
const Kavrama := preload("res://scripts/npc/kavrama.gd")

func _basla(i: int, sen: String) -> void:
	super(i, sen)
	if sen == "kagit":
		var k := _kagit()
		_ps[i].hold_item(k, 0.0, i % 4 != 3)
		_ps[i].set_meta("kagit", k)


func _adim(i: int, sen: String, dt: float) -> void:
	super(i, sen, dt)
	if sen == "kagit":
		var k: Node3D = _ps[i].get_meta("kagit")
		var f := absf(sin(_t * 1.3 + i * 0.7))
		k.scale = Vector3.ONE * (0.85 + 0.2 * f)
		if _f == 21:
			k.set_meta("yer", k.position)
		elif _f > 90:
			k.position = (k.get_meta("yer") as Vector3) + Vector3(0.03 * sin(_t * 2.1), 0.05 * f, 0.02 * cos(_t))
		if _f % 40 == i * 5:
			_ps[i].rotation.y += 0.3


func _process(dt: float) -> void:
	if str(_arg["sen"]) == "kagit":
		super(dt)
		return
	if _bitti:
		return
	_f += 1
	_t += dt
	if _f == 40:
		_bitti = true
		_kiyasla()


func _kiyasla() -> void:
	var kotu := 0
	var say := 0
	var us := [0, 0]
	var ilk := 0
	var kipler := {}          # kip -> [ısınmış arama µs, sayısı]
	for s in _ps:
		var g = s.find_child("GDeri", true, false)
		if g == null or not g.giyili():
			continue
		var olc: float = g.skel.global_transform.basis.get_scale().x
		for z in g._zincir:
			if z["tur"] != "kol" or not z.has("kv_b"):
				continue
			var b: Dictionary = z["kv_b"]
			Kavrama.parmak_olc(g.skel, b)
			for i in 14:
				var kal := (0.0008 + 0.00011 * i) if i < 7 else 0.004 + 0.0013 * (i - 7)
				for kip in [[true, 40.0, ""], [true, 55.0, ""], [true, 70.0, ""], [false, 0.0, ""], [false, 0.0, "goster"]]:
					var r: Array = []
					for yol in 2:
						Kavrama._kh_acik = yol == 1
						Kavrama._kart.clear()
						var t0 := Time.get_ticks_usec()
						r.append(var_to_bytes(Kavrama.kart_poz(b, olc, kal, kip[0], kip[1], kip[2])))
						var dt := Time.get_ticks_usec() - t0
						us[yol] += dt
						if yol == 1 and i == 0:
							ilk += dt
						elif yol == 1:
							var ka := str(kip)
							kipler[ka] = [int(kipler.get(ka, [0, 0])[0]) + dt, int(kipler.get(ka, [0, 0])[1]) + 1]
					say += 1
					if r[0] != r[1]:
						kotu += 1
						if kotu < 6:
							print("KARTESIT FARK %s kal=%.5f kip=%s" % [str(b["id"]), kal, str(kip)])
	print("KARTESIT %s arama=%d fark=%d eski=%.2f ms yeni=%.2f ms (ilk aramalar %.1f ms toplam)" % ["PASS" if kotu == 0 and say > 0 else "FAIL", say, kotu,
		us[0] / 1000.0 / maxi(say, 1), us[1] / 1000.0 / maxi(say, 1), ilk / 1000.0])
	for ka in kipler:
		print("KARTESIT ısınmış %s: %.2f ms" % [ka, kipler[ka][0] / 1000.0 / kipler[ka][1]])
	get_tree().quit(0 if kotu == 0 else 1)
