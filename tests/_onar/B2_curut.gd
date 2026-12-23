extends Node3D
## B düzeltmelerinin ikinci gözü (başsız). Kare hızı --fixed-fps ile.
##   godot --headless --path . --fixed-fps 60 res://tests/_onar/B2_curut.tscn -- mod=kol,kaybol,hiz,olu,isik,kopuk,duraklat

var _yuruyen: Node3D
var _hiz := 0.0

func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v

func _physics_process(dt: float) -> void:
	if is_instance_valid(_yuruyen) and _hiz > 0.0:
		_yuruyen.global_position.z += _hiz * dt

func _kisi(at: Vector3, model := "") -> Person:
	var p := Person.new({"coat": Color("6a5a4a"), "hat": "helm", "beard": true})
	p.set_meta("no_talk", true)
	p.set_meta("no_chat", true)
	if model != "":
		p.set_meta("gderi_model", model)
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
	var kam := Camera3D.new()
	add_child(kam)
	kam.position = Vector3(3, 1.5, 3)
	kam.look_at(Vector3(0, 1, 0))
	kam.current = true
	await get_tree().process_frame
	for m in _arg("mod", "kol").split(","):
		await call("_" + m)
	get_tree().quit()

## Dikey ekseni dönük kolla duran bebek yürümeye / boşa / konuşmaya geçerken kolun bir karede en çok dönüşü
func _kol() -> void:
	for ne: String in ["yuru", "kos", "bos", "konus"]:
		for duru: String in ["", "arms_folded", "hands_behind", "hold_paper", "hand_in_coat"]:
			var p := _kisi(Vector3.ZERO)
			p.set_activity(duru)
			await _bekle(1.5)
			p.rig.activity = ""
			p.activity = ""
			if ne == "konus":
				p.talking = true
			elif ne != "bos":
				_yuruyen = p
				_hiz = 1.4 if ne == "yuru" else 4.0
			var q := [p.rig.arm_l.quaternion, p.rig.arm_r.quaternion]
			var en := [0.0, 0.0]
			var ilk := ""
			var t := 0.0
			while t < 0.6:
				await get_tree().process_frame
				t += get_process_delta_time()
				var i := 0
				for a: Node3D in [p.rig.arm_l, p.rig.arm_r]:
					var d := rad_to_deg((q[i] as Quaternion).angle_to(a.quaternion))
					en[i] = maxf(en[i], d)
					q[i] = a.quaternion
					if i == 0 and t < 0.12:
						ilk += "%.0f " % d
					i += 1
			print("KOL %s<-%s en_cok_kare sol=%.1f sag=%.1f derece  ilk: %s son_y=%.3f" % [ne, duru, en[0], en[1], ilk, p.rig.arm_l.rotation.y])
			_hiz = 0.0
			_yuruyen = null
			p.queue_free()
			await get_tree().process_frame

## Dürtüş bitip gövde dinlenmeye dönerken model gider: "hamle" işi ve sapın işareti kalıyor mu
func _kaybol() -> void:
	var p := _kisi(Vector3.ZERO, "biz_mizrakci")
	p.equip("spear")
	await _bekle(1.0)
	var sl = load("res://scripts/npc/spear_loop.gd").new()
	p.add_child(sl)
	await get_tree().process_frame
	sl._state = "thrust"
	sl._t = 0.0
	sl._dur = 1.0
	while sl._state == "thrust":
		await get_tree().process_frame
	sl._dur = 99.0
	await _bekle(0.05)
	var g := p.get_node("GDeri")
	print("KAYBOL once k=%.2f is='%s'" % [sl._mh.k, p.rig.activity])
	g.name = "Baska"      # MizrakHamle.olur artık false (model gitti)
	await _bekle(1.5)
	var sp := p.find_child("Spear", true, false)
	print("KAYBOL sonra is='%s' isaret=%s k=%.2f" % [p.rig.activity, str(sp.has_meta("hamle")), sl._mh.k if sl._mh else -1.0])
	g.name = "GDeri"
	await _bekle(0.8)
	print("KAYBOL dondu is='%s' isaret=%s k=%.2f" % [p.rig.activity, str(sp.has_meta("hamle")), sl._mh.k if sl._mh else -1.0])
	p.queue_free()
	await get_tree().process_frame

## Rig.speed: fizik adımında ve çizim karesinde yürütülen, duran, ışınlanan; hızlı test saati
func _hiz_olc() -> void:
	for ol: float in [1.0, 4.0]:
		Engine.time_scale = ol
		var p := _kisi(Vector3.ZERO)
		await _bekle(0.3)
		_yuruyen = p
		_hiz = 2.0
		await _bekle(1.5)
		var az := 99.0
		var cok := 0.0
		var don := 0
		var t := 0.0
		while t < 1.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			az = minf(az, p.rig.speed)
			cok = maxf(cok, p.rig.speed)
			if not p._walk_face:
				don += 1
		_hiz = 0.0
		await _bekle(1.0)
		var dur := p.rig.speed
		p.position.x += 5.0
		await _bekle(0.05)
		var isin := p.rig.speed
		var z0 := p.position.z
		t = 0.0
		while t < 1.5:      # çizim karesinde (tween gibi)
			await get_tree().process_frame
			t += get_process_delta_time()
			p.position.z = z0 + 2.0 * t
		print("HIZ olcek=%.0f fizik=%.2f..%.2f yuruyor_sayilmayan_kare=%d dur=%.3f isinlanma=%.3f kare=%.2f" % [ol, az, cok, don, dur, isin, p.rig.speed])
		_yuruyen = null
		p.queue_free()
		await get_tree().process_frame
	Engine.time_scale = 1.0

## Yerde yatan ("dead") kişi: kökü henüz dönmeden de itilmez
func _olu() -> void:
	for ne: String in ["ayakta", "dead", "corpse"]:
		var a := _kisi(Vector3(0, 0, -2))
		var o := _kisi(Vector3(0.2, 0, 0))
		await _bekle(1.1)
		if ne == "dead":
			o.set_activity("dead")
		elif ne == "corpse":
			o.set_meta("corpse", true)
		_yuruyen = a
		_hiz = 1.4
		await _bekle(2.5)
		print("OLU %s kayma=%.2f iten_yana=%.3f" % [ne, Vector2(o.position.x - 0.2, o.position.z).length(), a.position.x])
		_hiz = 0.0
		_yuruyen = null
		a.queue_free()
		o.queue_free()
		await get_tree().process_frame

## Bileğin yerine oturması: hedefe kalan
func _bilek() -> void:
	var p := _kisi(Vector3.ZERO)
	await _bekle(1.0)
	var en := 0.0
	for i in 2:
		p.rig._holding[i] = false
		p.rig._wr_v[i] = -0.3
	await _bekle(2.0)
	for i in 2:
		var arm: Node3D = p.rig.arm_l if i == 0 else p.rig.arm_r
		var el: Node3D = p.rig.elbow_l if i == 0 else p.rig.elbow_r
		var h := clampf(-(arm.rotation.x + el.rotation.x) * 0.16, -0.3, 0.3) + 0.06
		en = maxf(en, absf(h - float(p.rig._wr_v[i])))
	print("BILEK kalan=%.4f rad (tutan=%s)" % [en, str(p.rig._holding)])
	p.queue_free()
	await get_tree().process_frame

## Koşarken kopan ayakla durup yeniden koşmaya başlayan: basılı ayak ilk karede sebepsiz kalkıyor mu
func _kopuk() -> void:
	var p := _kisi(Vector3.ZERO, "biz_mizrakci")
	await _bekle(1.0)
	var ga = p.get_node("GDeri")._ga
	_yuruyen = p
	var say := 0
	var bayat := 0
	for tur in 12:
		_hiz = 6.0
		var t := 0.0
		while t < 0.8 + 0.037 * tur:
			await get_tree().process_frame
			t += get_process_delta_time()
			for s in 2:
				if ga.kopuk[s] and ga.bas[s]:
					bayat += 1
		_hiz = 0.0
		t = 0.0
		while t < 0.5:
			await get_tree().process_frame
			t += get_process_delta_time()
		for s in 2:
			if ga.kopuk[s]:
				say += 1
	print("KOPUK durunca acik kalan=%d basiliyken acik kare=%d" % [say, bayat])
	_yuruyen = null
	p.queue_free()
	await get_tree().process_frame

## Duraklatma: dönüşte hız ve yer sıçramıyor
func _duraklat() -> void:
	var a := _kisi(Vector3(0, 0, -1.5))
	var o := _kisi(Vector3(0.1, 0, 0))
	await _bekle(1.1)
	process_mode = Node.PROCESS_MODE_ALWAYS
	a.process_mode = Node.PROCESS_MODE_PAUSABLE
	o.process_mode = Node.PROCESS_MODE_PAUSABLE
	_yuruyen = a
	_hiz = 2.0
	await _bekle(0.3)
	_hiz = 0.0
	get_tree().paused = true
	await _bekle(1.0)
	get_tree().paused = false
	_hiz = 2.0
	var once := o.position
	var en := 0.0
	var v := 0.0
	var t := 0.0
	while t < 1.5:
		await get_tree().process_frame
		t += get_process_delta_time()
		en = maxf(en, o.position.distance_to(once) / get_process_delta_time())
		once = o.position
		v = maxf(v, a.rig.speed)
	print("DURAKLAT itilenin en cok hizi=%.2f m/sn  itenin rig hizi=%.2f  o=(%.2f,%.2f)" % [en, v, o.position.x, o.position.z])
	_hiz = 0.0
	_yuruyen = null
	a.queue_free()
	o.queue_free()
	await get_tree().process_frame

## İtilen itiş sırasında silinir, gizlenir
func _silinen() -> void:
	var a := _kisi(Vector3(0, 0, -1.0))
	var o := _kisi(Vector3(0.1, 0, 0))
	var o2 := _kisi(Vector3(-0.15, 0, 0.4))
	await _bekle(1.1)
	_yuruyen = a
	_hiz = 1.4
	await _bekle(0.5)
	var l0 := a._yol_kalan.size()
	o.free()
	o2.visible = false
	_hiz = 0.0
	await _bekle(0.5)
	print("SILINEN liste %d -> %d" % [l0, a._yol_kalan.size()])
	_yuruyen = null
	a.queue_free()
	o2.queue_free()
	await get_tree().process_frame

## Eşik altı (0,45 m/sn: Walker'ın varış hızı) yaklaşan kimseyi itmez; 0,3 m/sn'de yürüyüş yönü açılıp kapanmaz
func _esik() -> void:
	var a := _kisi(Vector3(0, 0, -1.2))
	var o := _kisi(Vector3(0.3, 0, 0))
	await _bekle(1.1)
	_yuruyen = a
	_hiz = 0.45
	await _bekle(2.0)
	var kay := Vector2(o.position.x - 0.3, o.position.z).length()
	a.position = Vector3(0, 0, -6)
	await _bekle(0.3)
	var iz := ""
	for v: float in [0.27, 0.3, 0.33, 0.38]:
		_hiz = v
		await _bekle(0.3)
		var on := a._walk_face
		var n := 0
		var t := 0.0
		while t < 1.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			if a._walk_face != on:
				n += 1
				on = a._walk_face
		iz += "%.2f:%d " % [v, n]
	print("ESIK 0,45 m/sn itme=%.3f m  yon acilip kapanma (m/sn:kez) %s" % [kay, iz])
	_hiz = 0.0
	_yuruyen = null
	a.queue_free()
	o.queue_free()
	await get_tree().process_frame

## Çizim karesinde (tween gibi) yürüyen: her kare hızında yürüyor sayılır ve yol açtırır
func _tween() -> void:
	var a := _kisi(Vector3(0, 0, -1.6))
	var o := _kisi(Vector3(0.3, 0, 0))
	await _bekle(1.1)
	var n := 0
	var t := 0.0
	var tw := a.create_tween()
	tw.tween_property(a, "position:z", 0.8, 3.0)
	while t < 3.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 0.05 and t < 2.9 and not a._walk_face:
			n += 1
	print("TWEEN 0,8 m/sn yuruyor sayilmayan kare=%d itilen=%.3f m  en son ara=%.2f" % [n, Vector2(o.position.x - 0.3, o.position.z).length(), a.position.distance_to(o.position)])
	a.queue_free()
	o.queue_free()
	await get_tree().process_frame

## Betik özeti: .gd varsa onunki, yalnız .gdc varsa (dağıtılan sürüm) ikilininki, ikisi de yoksa boş
func _ozet() -> void:
	var f := FileAccess.open("user://b2_ozet.gdc", FileAccess.WRITE)
	f.store_string("ikili")
	f.close()
	var c := load("res://scripts/npc/crowd.gd")
	print("OZET gd=%s gdc=%s yok='%s' tuz=%s" % [str(c._ozet("res://scripts/npc/rig.gd") == FileAccess.get_md5("res://scripts/npc/rig.gd")),
		str(c._ozet("user://b2_ozet.gd") == "ikili".md5_text()), c._ozet("user://b2_yok.gd"), c._cache_path("x").get_file()])
	DirAccess.remove_absolute("user://b2_ozet.gdc")
