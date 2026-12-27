extends Node
## 5'in sökümünde yakalanma baskısı: projektör açıkken makineyi gerçek girdiyle (E, yürüyüş) söken üç oyuncu.
##   duran: ışığa hiç bakmaz · acemi: ışık üstüne gelince (0,25 sn sonra) kaçar, E'yi basılı tutar · dikkatli: yaklaşan ışığı görür, ritim tutar
##   SURE=235 N=400 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/sokum_baski.tscn [--tarz=duran,acemi,dikkatli] [--tempo=0.8]
## Satırlar: "BASKI …" (yakalanma, süre, her cıvatanın süresi ve ışığın o yere gelmediği en kısa aralık). Bölümün kendi botu ışığı kapalı sayar.
## tempo: ikinci cıvatadan sonra işlerin süresi bu katla (yalnız burada, öneri denemesi)
var ch: Node
var pl: Player
var tempo := 1.0


func _arg(ad: String, y: String) -> String:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--%s=" % ad):
			return x.trim_prefix("--%s=" % ad)
	return y


func _ready() -> void:
	GameState.skip_title = true
	GameState.settings["auto_advance"] = true
	tempo = float(_arg("tempo", "1.0"))
	Engine.time_scale = 2.0
	Engine.physics_ticks_per_second = 120
	for t: String in _arg("tarz", "duran,acemi,dikkatli").split(","):
		await _oyna(t)
	print("BASKI SONUC bitti")
	get_tree().quit()


func _bas(ad: String) -> void:
	for p: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = ad
		e.pressed = p
		Input.parse_input_event(e)
		await get_tree().process_frame


func _oyna(tarz: String) -> void:
	GameState.flags["machine"] = "free"
	GameState.flags["panel_cracked"] = true
	GameState.flags.erase("backup_remote")
	ch = (load("res://scenes/chapter5.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(ch)
	while not is_instance_valid(ch.get("player")) or str(ch.get("phase")) != "protect":
		await get_tree().process_frame
		if ch.get("hud") and ch.hud.get("line_open"):
			await _bas("advance")
	pl = ch.player
	pl.frozen = false
	pl.global_position = Vector3(0.6, 0.05, 0.4)
	pl.velocity = Vector3.ZERO
	ch._dismantle()
	while ch._is == null:
		await get_tree().process_frame
	var w: Node = ch._is
	var t0: float = ch._t
	var sup0: int = ch._suspicion
	var son := sup0
	var sira := -1
	var is_t0 := t0
	var gor := 0.0
	var kac := false
	var kacis := 0.0
	var isik := 0.0
	var bosalt: Array = []
	var saniye := -1
	while w.sira < w.isler.size() and ch._t - t0 < 150.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		if w.sira != sira:
			if sira >= 0:
				bosalt.append("%s=%.1f" % [w.isler[sira]["ad"], ch._t - is_t0])
			sira = w.sira
			is_t0 = ch._t
			if sira < w.isler.size() and sira >= 2 and tempo != 1.0:
				w.isler[sira]["sure"] = float(w.isler[sira]["sure"]) * tempo
			if sira >= w.isler.size():
				break
		if ch._suspicion != son:
			son = ch._suspicion
			print("BASKI %s yakalandi %d. t=%.1f is=%s civatada=%s k=%.2f" % [tarz, son - sup0, ch._t - t0, w.isler[sira]["ad"], w.civatada(), w.k])
		var ic: bool = ch._in_beam()
		isik += dt if ic else 0.0
		if ch._busy or pl.frozen:
			_birak()
			continue
		var g: Dictionary = w.isler[sira]
		var yer: Vector3 = ch.garage.global_transform * ((g["dur"] as Callable).call(w.k) as Vector3)
		var uyari := false
		match tarz:
			"acemi":
				gor = gor + dt if ic else 0.0
				uyari = gor > 0.25
			"dikkatli":
				uyari = _gelir(pl.global_position, 0.0, 0.55)
		if uyari and not kac:
			kac = true
			kacis = 0.0
		if kac:
			kacis += dt
			Input.action_release("interact")
			# İşin yeri 0,3 sn sonra da ışıksızsa döner
			if kacis > 0.35 and not _gelir(yer, 0.0, 0.9) and not ic:
				kac = false
				_birak()
			else:
				_kos(_kacis_yeri())
				continue
		var u := Vector2(yer.x - pl.global_position.x, yer.z - pl.global_position.z)
		if not w.basinda and u.length() > 0.45:
			_kos(yer)
			continue
		_birak(false)
		if not w.basinda:
			pl.face(ch.garage.global_transform * (g["kutu"][0] as Vector3))
		if w.civatada() and tarz == "dikkatli":
			var c: Node = w.civata
			if c.t > c.ara + 0.06 and not Input.is_action_pressed("interact"):
				Input.action_press("interact")
			else:
				Input.action_release("interact")
		else:
			Input.action_press("interact")
		if int(ch._t - t0) / 10 != saniye:
			saniye = int(ch._t - t0) / 10
			print("BASKI iz %s t=%.0f sira=%d k=%.2f don=%s basinda=%s odak=%s yer=%s" % [tarz, ch._t - t0, w.sira, w.k, w.civata.don if w.civata else "-", w.basinda, pl.focus_id, pl.global_position.snapped(Vector3.ONE * 0.1)])
	_birak()
	var bitti: bool = w.sira >= w.isler.size()
	print("BASKI %s %s sure=%.1f yakalanma=%d isikta=%.1f isler: %s" % [tarz, "BITTI" if bitti else "BITMEDI", ch._t - t0, ch._suspicion - sup0, isik, " ".join(bosalt)])
	if tarz == _arg("tarz", "duran,acemi,dikkatli").split(",")[0]:
		_pay(w)
	ch.queue_free()
	for i in 6:
		await get_tree().process_frame


## Işık p'yi t0..t1 sn sonra örter mi (bölümün kendi hesabıyla)
func _gelir(p: Vector3, t0: float, t1: float) -> bool:
	var dz: float = ch._beam.position.z - p.z
	if dz < 0.0 or dz > 8.0:
		return false
	var yari := dz * tan(deg_to_rad(ch.BEAM_ANGLE)) + 0.25
	var t := t0
	while t <= t1:
		if absf(p.x - sin((ch._t + t) * 0.42) * 3.3) < yari:
			return true
		t += 0.05
	return false


## Işığın geldiği yöne doğru içinden geçip arkasına çıkar ya da önünden kaçar: hangisinde ışıkta daha az kalıyorsa
func _kacis_yeri() -> Vector3:
	var en := INF
	var son := pl.global_position
	for x: float in [-3.2, -2.4, -1.6, -0.8, 0.0, 0.8, 1.6, 2.4, 3.2]:
		for z: float in [-0.2, 0.9, 1.9]:
			var h := Vector3(x, pl.global_position.y, z)
			var L := h.distance_to(pl.global_position)
			var c := 0.0
			var t := 0.0
			while t < 2.6:
				var p := pl.global_position.move_toward(h, 3.4 * t)
				c += 1.0 if _gelir(p, t, t) else 0.0
				t += 0.1
			c += L * 0.15
			if c < en:
				en = c
				son = h
	return son


func _kos(h: Vector3) -> void:
	Input.action_release("interact")
	if Vector2(h.x - pl.global_position.x, h.z - pl.global_position.z).length() < 0.25:
		_birak()
		return
	pl.face(Vector3(h.x, pl.global_position.y + pl.eye_height, h.z))
	Input.action_press("move_forward")


func _birak(e := true) -> void:
	Input.action_release("move_forward")
	if e:
		Input.action_release("interact")


## Her işin yerinde ışığın gelmediği en kısa aralık ve bir cıvatanın gerçek süresi (ritimle / basılı tutarak)
func _pay(w: Node) -> void:
	var c: Node3D = w.Civata.kur(ch.garage, Transform3D(Basis(), Vector3(0, 3, 0)), {})
	var ritimle: float = ceilf((c.tur - 1) / 2.0) * (c.ara + 0.08) + 0.24      # ilk çeviriş hemen, sonrakiler ikişer
	var basili: float = (c.tur - 1) * c.agir + 0.24
	c.queue_free()
	for g: Dictionary in w.isler:
		var yer: Vector3 = ch.garage.global_transform * ((g["dur"] as Callable).call(0.0) as Vector3)
		var ara: Array = []
		var bos := 0.0
		var t := 0.0
		var ilk := true
		while t < 45.0:
			if _gelir(yer, t, t):
				if bos > 0.0 and not ilk:
					ara.append(snappedf(bos, 0.1))
				ilk = false
				bos = 0.0
			else:
				bos += 0.05
			t += 0.05
		print("BASKI pay %s isiksiz_araliklar=%s civata ritimle=%.1f basili=%.1f is_suresi=%.1f en_kisa_pay=%.1f" % [g["ad"], ara, ritimle, basili, float(g["sure"]), (ara.min() if ara.size() > 0 else 45.0) - basili])
