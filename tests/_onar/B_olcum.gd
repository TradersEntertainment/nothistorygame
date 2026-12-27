extends Node3D
## B ekibi ölçüsü (başsız): kişi itme, mızrak dürtüşü, kalkanlı duruş, koşuda ayak. Kare hızı --fixed-fps ile.
##   godot --headless --path . --fixed-fps 240 res://tests/_onar/B_olcum.tscn -- mod=itme|yavas|otur|sicra|hamle|kalkan|ayak [kisi=biz_mizrakci] [hiz=4]

var _iten: Person
var _iten_hiz := 0.0
var _iten_yon := Vector3.BACK
var _don := 0.0

func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v

func _physics_process(dt: float) -> void:
	if _iten and _iten_hiz > 0.0:
		if _don != 0.0:
			_iten_yon = _iten_yon.rotated(Vector3.UP, _don * dt)
			_iten.rotation.y = atan2(_iten_yon.x, _iten_yon.z)
		_iten.global_position += _iten_yon * _iten_hiz * dt

func _kisi(at: Vector3, model := "") -> Person:
	var p := Person.new({"coat": Color("6a5a4a"), "hat": "helm", "beard": true})
	p.set_meta("no_talk", true)
	p.set_meta("no_chat", true)
	if model != "":
		p.set_meta("spk" if model.begins_with("SPK_") else "gderi_model", model)
	else:
		p.set_meta("gderi_yok", true)
	p.position = at
	add_child(p)
	return p

func _bekle(sn: float) -> void:
	var t := 0.0
	while t < sn:
		await get_tree().process_frame
		t += get_process_delta_time()

func _ready() -> void:
	seed(7)
	var zem := StaticBody3D.new()
	var kut := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(200, 1, 200)
	kut.shape = b
	zem.add_child(kut)
	zem.position.y = -0.5
	add_child(zem)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	mi.mesh = pm
	add_child(mi)
	var kam := Camera3D.new()
	add_child(kam)
	kam.position = Vector3(3, 1.5, 3)
	kam.look_at(Vector3(0, 1, 0))
	kam.current = true
	await get_tree().process_frame
	for m in _arg("mod", "itme").split(","):
		await call("_" + m)
	get_tree().quit()

## Koşan, önünde duranı ne kadar çekiyor ve en az ne kadar yaklaşıyor
func _itme() -> void:
	for hiz: float in [1.4, 4.0]:
		var a := _kisi(Vector3(0, 0, -4))
		var o := _kisi(Vector3(0.12, 0, 0))
		await _bekle(0.3)
		_iten = a
		_iten_yon = Vector3.BACK
		_iten_hiz = hiz
		var en := 9.0
		var tepe := 0.0
		var once := o.global_position
		var temas := NAN
		var rs := 0.0
		for i in 100000:
			await get_tree().process_frame
			var d := Vector2(a.global_position.x - o.global_position.x, a.global_position.z - o.global_position.z).length()
			en = minf(en, d)
			tepe = maxf(tepe, o.global_position.distance_to(once) / get_process_delta_time())
			once = o.global_position
			rs = maxf(rs, a.rig.speed)
			if is_nan(temas) and a.global_position.z >= o.global_position.z:
				temas = Vector2(o.global_position.x - 0.12, o.global_position.z).length()
			if a.global_position.z > 2.0:
				break
		print("ITME hiz=%.1f en_yakin=%.2f yaninda=%.2f son=(%.2f,%.2f) rig_hiz_en=%.2f" % [hiz, en, temas, o.global_position.x, o.global_position.z, rs])
		_iten_hiz = 0.0
		_iten = null
		a.queue_free()
		o.queue_free()
		await get_tree().process_frame

## Dibindekinin yanında 0,3 m/sn kayan (eşik 0,5'in altında) yürüyor sayılmamalı; bakış hedefi varken yön titremesi
func _yavas() -> void:
	var a := _kisi(Vector3(0, 0, -0.6))
	var o := _kisi(Vector3(0.3, 0, 0))
	await _bekle(0.3)
	var say := [0, 0]
	a._yol_kalan.append(o)
	_iten = a
	_iten_yon = Vector3.BACK
	_iten_hiz = 0.3
	var don := 0
	var on := a._walk_face
	var t := 0.0
	while t < 1.5:
		await get_tree().process_frame
		t += get_process_delta_time()
		if a._walk_face != on:
			don += 1
			on = a._walk_face
	print("YAVAS o=(%.3f,%.3f) yuz_degisim=%d yaw=%.2f rig=%.2f" % [o.global_position.x, o.global_position.z, don, a.rotation.y, a.rig.speed])
	_iten_hiz = 0.0
	_iten = null
	a.queue_free()
	o.queue_free()
	await get_tree().process_frame

func _otur() -> void:
	for ne: String in ["sit", "corpse", "airborne", "no_yield", "ayakta"]:
		var a := _kisi(Vector3(0, 0, 0))
		var o := _kisi(Vector3(0.25, 0, 0))
		await _bekle(1.2)
		a.yol_iste()
		await _bekle(0.08)
		var x0 := o.global_position
		var ara0 := x0.distance_to(a.global_position)
		var l0 := a._yol_kalan.size()
		if ne == "sit":
			o.set_activity("sit_ground")
		elif ne != "ayakta":
			o.set_meta(ne, true)
		if ne == "airborne":
			o.position.y = 0.5
		await _bekle(0.6)
		var y1 := o.global_position.y
		var kayma := Vector2(o.global_position.x - x0.x, o.global_position.z - x0.z).length()
		o.remove_meta("airborne")
		await _bekle(0.6)
		print("OTUR %s ara0=%.3f liste0=%d kayma=%.3f y=%.2f sonra=%.3f liste=%d iten_kayma=%.3f" % [ne, ara0, l0, kayma, y1, Vector2(o.global_position.x - x0.x, o.global_position.z - x0.z).length(), a._yol_kalan.size(), a.global_position.length()])
		a.queue_free()
		o.queue_free()
		await get_tree().process_frame

## Sur mızraklısının kendi döngüsü: dürtüş dizisinin sonunda gövdenin dikey dönüşü ve işin silinip gelmesi
func _hamle() -> void:
	var p := _kisi(Vector3.ZERO, _arg("kisi", "biz_mizrakci"))
	p.equip("spear")
	await _bekle(1.0)
	var sl = load("res://scripts/npc/spear_loop.gd").new()
	p.add_child(sl)
	await get_tree().process_frame
	sl._state = "thrust"
	sl._t = 0.0
	sl._dur = 3.0
	var y := p.rig.body.rotation.y
	var is_ := p.rig.activity
	var bittimi := false
	var t := 0.0
	var en := 0.0
	var iz := ""
	while t < 1.6:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		if sl._state != "thrust":
			if not bittimi:
				sl._dur = 99.0
			bittimi = true
			t += dt
			var dy := rad_to_deg(p.rig.body.rotation.y - y)
			en = maxf(en, absf(dy))
			if t < 0.75 and (dt > 0.01 or Engine.get_process_frames() % 4 == 0):
				iz += "%.1f%s " % [rad_to_deg(p.rig.body.rotation.y), "" if p.rig.activity == "hamle" else "*"]
			if p.rig.activity != is_:
				print("HAMLE t=%.3f is '%s' -> '%s'" % [t, is_, p.rig.activity])
		is_ = p.rig.activity
		y = p.rig.body.rotation.y
	print("HAMLE en_cok_kare=%.2f derece son_y=%.5f iz=%s" % [en, p.rig.body.rotation.y, iz])
	p.rig.activity = "hamle"
	await _bekle(1.0)
	p.rig.activity = "crouch"
	await _bekle(1.0)
	print("COMEL son_y=%.4f" % p.rig.body.rotation.y)
	p.queue_free()
	await get_tree().process_frame

## Kalkanlı yürüyüşten duruş: kolun dikey ekseni
func _kalkan() -> void:
	var p := _kisi(Vector3.ZERO)
	p.equip("spear_shield", Color("5a2a24"))
	await _bekle(0.3)
	_iten = p
	_iten_yon = Vector3.BACK
	_iten_hiz = float(_arg("hiz", "1.4"))
	await _bekle(1.5)
	_iten_hiz = 0.0
	var y := p.rig.arm_l.rotation.y
	var en := 0.0
	var t := 0.0
	var iz := ""
	var bas := -1.0
	while t < 1.5:
		await get_tree().process_frame
		t += get_process_delta_time()
		var yy := p.rig.arm_l.rotation.y
		en = maxf(en, absf(rad_to_deg(yy - y)))
		if bas < 0.0 and absf(yy - y) > 0.02:
			bas = t
		if bas >= 0.0 and t - bas < 0.5:
			iz += "%.0f " % rad_to_deg(yy)
		y = yy
	print("KALKAN en_cok_kare=%.2f derece son=%.4f iz=%s" % [en, y, iz])
	_iten = null
	p.queue_free()
	await get_tree().process_frame

## Koşu, yürüyüş ve dönüşte ayak: basılı/bırakılmış titremesi (3 kareden kısa aralık) ve taban sıçraması
func _ayak() -> void:
	# [hız, dönüş (rad/sn), kesikli hız (sn'de bir 0,4 kata iner)]
	for d: Array in [[_arg("hiz").to_float(), _arg("don").to_float(), _arg("kesik").to_float()]] if _arg("hiz") != "" else [[5.5, 0.0, 0.0], [4.0, 2.5, 0.0], [6.5, 3.0, 0.0], [8.0, 0.0, 0.0], [5.5, 0.0, 0.6], [4.0, -3.0, 0.5], [1.4, 1.5, 0.0], [1.4, 3.0, 0.5], [0.6, 2.5, 0.0],
			[1.7, 3.5, 0.3], [2.0, -4.0, 0.25]]:
		var p := _kisi(Vector3.ZERO, _arg("kisi", "biz_mizrakci"))
		await _bekle(1.0)
		var ga = p.get_node("GDeri")._ga
		_iten = p
		_iten_yon = Vector3.BACK
		_iten_hiz = d[0]
		_don = d[1]
		var onc := [true, true]
		var kare := [9.0, 9.0]
		var basma_ara := [false, false]
		var eku := [9.0, 9.0]
		var asili := 0
		var cab := [0.0, 0.0]
		var cab_en := 0.0      # indirme payının havadaki ayakta bir karede en çok düşüşü
		var titre := [0, 0]
		var birak := 0
		var sicra := 0.0
		var kay := 0.0
		var sonp := [Vector3.INF, Vector3.INF]
		var t := 0.0
		while t < 4.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			if d[2] > 0.0:
				_iten_hiz = d[0] * (0.4 if fmod(t, d[2] * 2.0) > d[2] else 1.0)
			if ga == null or t < 0.1:
				continue
			for s in 2:
				var bs: bool = ga.bas[s]
				kare[s] += get_process_delta_time()
				if not bool(ga.basma[s]):
					basma_ara[s] = true
				if not bs and float(ga.ek_u[s]) < 0.12 and float(ga.ek_u[s]) <= float(eku[s]):
					asili += 1      # bırakılan fark sönmüyor: her karede yeniden basıp bırakılıyor
				eku[s] = float(ga.ek_u[s]) if not bs else 9.0
				if not bs:
					cab_en = maxf(cab_en, float(cab[s]) - float(ga.cabuk[s]))
				cab[s] = float(ga.cabuk[s])
				if bs != onc[s]:
					if bs and kare[s] <= 0.1 and not basma_ara[s]:
						titre[s] += 1      # aynı basma diliminde bırakılıp yeniden bastı
						if _arg("iz") != "":
							print("  TITRE t=%.2f s=%d klip=%s ara=%.3f kopuk=%s zorla=%s obur=%s uzak=%.2f" % [t, s, p.get_node("GDeri")._anim, kare[s], str(ga.get("kopuk")),
								str(ga.zorla[s]), str(ga.bas[1 - s]), Vector2(ga.p_bas[s].x - ga.ev_h[s].x, ga.p_bas[s].z - ga.ev_h[s].z).length()])
					kare[s] = 0.0
					basma_ara[s] = false
					if not bs:
						birak += 1
				onc[s] = bs
				var h: Vector3 = ga.hedef[s]
				if (sonp[s] as Vector3) != Vector3.INF:
					var dv := h - (sonp[s] as Vector3)
					sicra = maxf(sicra, absf(dv.y))
					if h.y - float(ga.zg[s]) - float(ga.tbs[s]) < 0.02:
						kay += Vector2(dv.x, dv.z).length()
				sonp[s] = h
			kam_izle(p)
		print("AYAK hiz=%.1f don=%.1f kesik=%.1f klip=%s titreme=%s asili=%d cabuk_dusus=%.2f birakma=%d dikey_kare=%.3f yerde_yol=%.2f" % [d[0], d[1], d[2], p.get_node("GDeri")._anim, str(titre), asili, cab_en, birak, sicra, kay])
		_iten_hiz = 0.0
		_don = 0.0
		_iten = null
		p.queue_free()
		await get_tree().process_frame

func kam_izle(p: Person) -> void:
	var k := get_viewport().get_camera_3d()
	k.global_position = p.global_position + Vector3(2.5, 1.4, 2.5)
	k.look_at(p.global_position + Vector3(0, 1, 0))
