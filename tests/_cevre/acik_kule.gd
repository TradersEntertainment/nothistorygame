extends Node3D
## Gözcü noktaları mantık denemesi (bassiz.sh). Gerçek Player çıkışı yürür, E ile bakar, iner.
##   --is=e1,e2,...   sırayla (tek açılışta). Eski setler: e1 Galata, e2 Ayasofya (rampadan yürüyerek), e3 Ayasofya bakış ve iniş + Konstantin, e4 Boğazkesen, e5 ordugâh.
##   v2 yapıları gerçek ölçüsüyle: y1 Bozdoğan, y2-y5 sur kapıları, y6 Galata suru, y7 otağ kulesi. v2: IstDunya + IstSehir bütün
## Satırlar: KULE ... ; sonunda KULESONUC PASS/FAIL

const Gozcu := preload("res://scripts/acikdunya/gozcu_noktasi.gd")

const BOLUM := {"e1": ["galata"], "e2": ["ayasofya"], "e3": ["ayasofya_tepe", "konstantin"], "e4": ["rumeli"], "e5": ["otag"], "y1": ["bozdogan"],
	"y2": ["sur_romanos"], "y3": ["sur_kharisios"], "y4": ["sur_rhegion"], "y5": ["sur_altinkapi"], "y6": ["galata"], "y7": ["otag"]}      # ag: görünen ağ denetimi, ip: halattan iniş (saman aranmadan)

var player: Player
var hud: Hud
var hata := 0
var _kap: Node3D
var _t0 := 0
var yalniz: PackedStringArray = []
var dosya: FileAccess          # her satir aninda yazilir (sure dolup oldurulse de sonuc kalir)


func _ready() -> void:
	_t0 = Time.get_ticks_msec()
	var isi := "ag,ip,e1,e2,e3,e4,e5,y1,y2,y3,y4,y5,y6,y7,v2"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--is="):
			isi = a.trim_prefix("--is=")
		elif a.begins_with("--kayit="):
			dosya = FileAccess.open(a.trim_prefix("--kayit="), FileAccess.WRITE)
	_yaz("KULE basla is=%s acilis %d ms" % [isi, _t0])
	GameState.settings["auto_advance"] = false
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.global_position = Vector3(0, 300, 0)
	Engine.physics_ticks_per_second = 240
	Engine.max_physics_steps_per_frame = 32
	Engine.time_scale = 4.0
	for p: String in isi.split(","):
		GameState.flags.clear()
		GameState.discovered.clear()
		yalniz = PackedStringArray(BOLUM.get(p, []))
		var h0 := hata
		var t0 := Time.get_ticks_msec()
		if p.begins_with("e"):
			await _eski()
		elif p == "ag":
			await _ag()
		elif p == "ip":
			yalniz = PackedStringArray(["galata", "otag"])
			await _yeni(true)
		elif p.begins_with("y"):
			await _yeni()
		else:
			await _v2()
		_yaz("BOLUM %s %s %.0f sn" % [p, "PASS" if hata == h0 else "FAIL", (Time.get_ticks_msec() - t0) / 1000.0])
	_yaz("KULESONUC %s hata=%d is=%s sure=%.0f sn" % ["PASS" if hata == 0 else "FAIL", hata, isi, (Time.get_ticks_msec() - _t0) / 1000.0])
	get_tree().quit()


func _yaz(m: String) -> void:
	print(m)
	if dosya:
		dosya.store_line("[%.0f] %s" % [Time.get_ticks_msec() / 1000.0, m])
		dosya.flush()


func _ister(k: String) -> bool:
	return yalniz.is_empty() or k in yalniz


func _bak(kosul: bool, m: String) -> void:
	if not kosul:
		hata += 1
	_yaz("KULE %s %s" % ["tamam" if kosul else "HATA ", m])


func _bekle(n := 4) -> void:
	for i in n:
		await get_tree().physics_frame


## Takıldığı yerde önündeki çarpışma şekilleri
func _engel(h: Vector3) -> void:
	var y := h - player.global_position
	y.y = 0.0
	var q := PhysicsShapeQueryParameters3D.new()
	var kure := SphereShape3D.new()
	kure.radius = 0.25
	q.shape = kure
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	for yk: float in [0.35, 0.8, 1.2, 1.6]:
		q.transform = Transform3D(Basis.IDENTITY, player.global_position + y.normalized() * 0.35 + Vector3(0, yk, 0))
		for c: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 4):
			var b := c["collider"] as CollisionObject3D
			var o := b.shape_find_owner(c["shape"])
			var sk := b.shape_owner_get_shape(o, 0)
			_yaz("KULE engel yuk=%.1f %s sekil=%s %s yer=%s" % [yk, b.name, sk.get_class(), sk.get("size") if sk is BoxShape3D else "", b.global_transform * b.shape_owner_get_transform(o).origin])


func _yuzey(a: Vector3, b: Vector3) -> Vector3:
	var n := int(ceil(Vector2(b.x - a.x, b.z - a.z).length()))
	var y := a.y
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 1.5, p.z), Vector3(p.x, y - 1.0, p.z), 1)
		q.exclude = [player.get_rid()]
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty() or absf((h["position"] as Vector3).y - y) > 0.75:
			return p
		y = (h["position"] as Vector3).y
	return Vector3.INF


## Yol noktalarını gerçek Player ile yürür. Dönen: takıldığı nokta (-1: hepsi)
func _yuru(w: Array, sn := 9.0) -> int:
	player.frozen = false
	for i in w.size():
		var h: Vector3 = w[i]
		if Vector2(h.x - player.global_position.x, h.z - player.global_position.z).length() > maxf(14.0, 4.0 * absf(h.y - player.global_position.y)):
			# Uzun düz yol: yüzey metre metre ışınla sınanır, sonra oraya konur
			var kopuk := _yuzey(player.global_position, h)
			if kopuk != Vector3.INF:
				_yaz("KULE kopuk yuzey nokta=%d %s" % [i, kopuk])
				return i
			player.global_position = h + Vector3(0, 0.2, 0)
			player.velocity = Vector3.ZERO
			await _bekle(20)
			continue
		var t := 0.0
		var pay := sn + Vector2(h.x - player.global_position.x, h.z - player.global_position.z).length()
		var en := INF
		var durgun := 0.0
		var zipladi := false
		while true:
			var d := Vector2(h.x - player.global_position.x, h.z - player.global_position.z)
			if d.length() < 0.42:
				break
			player.face(Vector3(h.x, player.global_position.y + player.eye_height, h.z))
			Input.action_press("move_forward")
			await get_tree().physics_frame
			var dt := get_physics_process_delta_time()
			t += dt
			if d.length() < en - 0.02:
				en = d.length()
				durgun = 0.0
			else:
				durgun += dt
				if durgun > 0.9 and not zipladi:          # oyuncunun yapacağı gibi: alçak eşikte zıplar
					zipladi = true
					_yaz("KULE not: esikte ziplandi %s" % player.global_position)
					_engel(h)
					Input.action_press("jump")
					await get_tree().process_frame
					await get_tree().process_frame
					Input.action_release("jump")
			if durgun > 2.5 or t > pay:
				Input.action_release("move_forward")
				_yaz("KULE takildi nokta=%d hedef=%s oyuncu=%s" % [i, h, player.global_position])
				return i
	Input.action_release("move_forward")
	await _bekle(12)
	return -1


## Bir noktayı baştan sona dener
func _dene(v: Node3D, w: Array) -> void:
	var k: Dictionary = v.kayit
	var y := String(v.yer)
	player.global_position = (w[0] as Vector3) + Vector3(0, 0.25, 0)
	player.velocity = Vector3.ZERO
	await _bekle(30)
	var kaldi := await _yuru(w.slice(1) + [k["tepe"]])
	var d := player.global_position - (k["tepe"] as Vector3)
	_bak(kaldi == -1 and absf(d.y) < 1.0, "%s cikis=%s: dipten tepeye yuruyerek, yukseklik %.1f m, sapma y %.2f" % [y, k["cikis"], k["tepe"].y - (w[0] as Vector3).y, d.y])
	await _nokta(v)


func _nokta(v: Node3D) -> void:
	var k: Dictionary = v.kayit
	var y := String(v.yer)
	player.frozen = false
	if player.global_position.distance_to(k["tepe"]) > 2.0:
		player.global_position = (k["tepe"] as Vector3) + Vector3(0, 0.3, 0)
		player.velocity = Vector3.ZERO
	var t := 0
	while player.focus_id != "gozcu:" + y and t < 900:
		await get_tree().physics_frame
		t += 1
	_bak(player.focus_id == "gozcu:" + y and hud.prompt_text() != "", "%s istem '%s' odak=%s" % [y, hud.prompt_text(), player.focus_id])
	if player.focus_id != "gozcu:" + y:
		return
	var harita0 := Gozcu.acilanlar().size()
	var bas := player.global_position
	var t1 := Time.get_ticks_msec()
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = true
	Input.parse_input_event(e)
	for i in 4:
		await get_tree().process_frame
	if not v._busy:
		player.interacted.emit("gozcu:" + y)
		_yaz("KULE not: E olayi bassizda ulasmadi, sinyal elle verildi")
	var kam_ok := false
	var en_ust := -INF
	while v._busy and Time.get_ticks_msec() - t1 < 15000:
		var c := get_viewport().get_camera_3d()
		if c != null and c != player.camera:
			kam_ok = true
			en_ust = maxf(en_ust, c.global_position.y)
		await get_tree().process_frame
	_bak(kam_ok and not v._busy and get_viewport().get_camera_3d() == player.camera and not player.frozen and player.global_position.distance_to(bas) < 0.3,
		"%s ufuk turu: kamera %.1f m yukseldi, kontrol geri geldi, %.1f sn" % [y, en_ust - bas.y, (Time.get_ticks_msec() - t1) / 1000.0 * Engine.time_scale])
	_bak(Gozcu.acik(y) and Gozcu.acilanlar().size() == harita0 + 1 and v.done, "%s acildi (%d/%d) sozler=%s" % [y, Gozcu.acilanlar().size(), Gozcu.toplam(), GameState.flags.get("gozcu_soz", [])])
	await _inis(v)


func _inis(v: Node3D) -> void:
	var y := String(v.yer)
	var ta := Time.get_ticks_msec()
	while (v._araniyor or not v.inis.has("tur")) and Time.get_ticks_msec() - ta < 15000:
		await get_tree().physics_frame
		if String(v.kayit["cikis"]) in ["dip", "yamac"]:
			break
	_bak(not v._araniyor, "%s inis aramasi bitti" % y)
	var tur := String(v.inis.get("tur", ""))
	if tur == "":
		_yaz("KULE bilgi  %s inis yok (cikis=%s): geldigi yoldan iner" % [y, v.kayit["cikis"]])
		return
	if v.kayit.has("ic"):
		var ice: float = ((v.inis["yer"] as Vector3) - (v.kayit["tepe"] as Vector3)).dot(v.kayit["ic"])
		var dipte: float = ((v.kayit["dip"] as Vector3) - (v.kayit["tepe"] as Vector3)).dot(v.kayit["ic"])
		_bak(ice > 1.5 and dipte > 0.0, "%s inis sehir yaninda: %.1f m iceride (merdivenin dibi %.1f m)" % [y, ice, dipte])
	var ust := player.global_position.y
	player.global_position = (v.kenar as Vector3) + Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO
	var t := 0
	while player.focus_id != "gozcu:" + y + ":in" and t < 300:
		await get_tree().physics_frame
		t += 1
	var istem := hud.prompt_text()
	player.interacted.emit(player.focus_id)
	var t1 := Time.get_ticks_msec()
	await _bekle(2)
	while v._busy and Time.get_ticks_msec() - t1 < 12000:
		await get_tree().process_frame
	await _bekle(60)
	var yer_: Vector3 = v.inis["yer"]
	_bak(not v._busy and not player.frozen and not player.pinned and player.is_on_floor() and absf(player.global_position.y - yer_.y) < 0.8 and ust - player.global_position.y > 3.5,
		"%s inis=%s istem='%s' dusus %.1f m, %.1f sn, yerde ve serbest" % [y, tur, istem, ust - player.global_position.y, (Time.get_ticks_msec() - t1) / 1000.0 * Engine.time_scale])


func _butce(v: Node3D) -> void:
	player.global_position = v.global_position + Vector3(200, 0, 0)
	var t := Time.get_ticks_usec()
	for i in 2000:
		v._tik()
	var uzak := (Time.get_ticks_usec() - t) / 2000.0
	_yaz("KULE butce uzakta tik %.2f us (saniyede 1), _process kapali=%s" % [uzak, not v.is_processing()])


func _sil(n: Node) -> void:
	player.frozen = true
	player.zone_focus = ""
	n.queue_free()
	for c in get_children():
		if c.name.begins_with("Gozcu_"):
			c.queue_free()
	await _bekle(6)


# ---------------------------------------------------------------- eski dünya setleri

func _eski() -> void:
	if _ister("galata"):
		await _eski_galata()
	if _ister("ayasofya") or _ister("ayasofya_tepe"):
		await _eski_ayasofya()
	if _ister("rumeli"):
		await _eski_rumeli()
	if _ister("otag"):
		await _eski_otag()
	_yaz("KULE acilan=%s kesif=%s" % [Gozcu.acilanlar(), GameState.discovered.keys()])


func _eski_galata() -> void:
	var g := Galata.new()
	g.in_world = false
	add_child(g)
	await _bekle(8)
	var l: Array = Gozcu.kur(self, {"donem": "kusatma", "gece": false})
	_bak(l.size() == 1 and l[0].yer == "galata", "Galata seti: %d nokta" % l.size())
	var t := Galata.TOWER
	var w: Array = [Vector3(t.x + 10.8, 0.0, t.z + 11.0), Vector3(t.x + 10.8, 4.1, t.z + 1.2), Vector3(t.x + 9.0, 4.0, t.z), Vector3(t.x + 4.2, 4.0, t.z), Vector3(t.x + 3.05, 4.0, t.z)]
	for k in range(1, 37):
		var a := PI * 0.5 + TAU * 1.5 * k / 36.0
		w.append(t + Vector3(sin(a) * 3.05, 0, cos(a) * 3.05))
	var up0 := PI * 0.5 + TAU * 1.5 + deg_to_rad(20.0)
	for k in range(0, 37):
		var a := up0 + TAU * 1.5 * k / 36.0
		w.append(t + Vector3(sin(a) * 3.15, 0, cos(a) * 3.15))
	w.append(t + Vector3(sin(up0 + TAU * 1.5 + 0.35) * 2.9, 0, cos(up0 + TAU * 1.5 + 0.35) * 2.9))
	if l.size() > 0:
		_butce(l[0])
		await _dene(l[0], w)
	await _sil(g)


func _eski_ayasofya() -> void:
	GameState.flags.erase("climbed_ayasofya")
	var b := ByzCity.new()
	b.part = "aya"
	if "in_world" in b:
		b.set("in_world", false)
	add_child(b)
	await _bekle(8)
	var l: Array = Gozcu.kur(self, {"donem": "kusatma", "gece": false})
	var ad: Array = l.map(func(x: Node) -> String: return x.yer)
	_bak(ad == ["ayasofya", "konstantin"], "Ayasofya parcasi: %s" % [ad])
	var c := ByzCity.AYA + Vector3(-12.5, 0, 12.5)
	var w: Array = [c + Vector3(0, 0, 7.0), c + Vector3(0, 0, 3.6), c + Vector3(0, 0, 2.7)]
	for k in range(1, 61):
		var a := TAU * 2.5 * k / 60.0
		w.append(c + Vector3(sin(a) * 2.6, 0, cos(a) * 2.6))
	w.append(c + Vector3(0, 0, -5.0))
	for v in l:
		if not _ister(v.yer) and _ister("ayasofya_tepe"):      # yürüyüş e2'de; burada yalnız bakış ve iniş
			await _nokta(v)
			continue
		if not _ister(v.yer):
			continue
		if v.yer == "ayasofya":
			await _dene(v, w)
			_bak(bool(GameState.flags.get("climbed_ayasofya", false)), "climbed_ayasofya bayragi")
		else:
			await _nokta(v)
	await _sil(b)


## Boğazkesen yamacı
func _eski_rumeli() -> void:
	var bo := Bogaz.new()
	add_child(bo)
	await _bekle(8)
	var l: Array = Gozcu.kur(self, {"donem": "once", "gece": false})
	_bak(l.size() == 1 and l[0].yer == "rumeli", "Bogaz seti: %d nokta" % l.size())
	if l.size() > 0:
		await _dene(l[0], [l[0].kayit["dip"]] + l[0].kayit["yol"])
	await _sil(bo)


func _eski_otag() -> void:
	var d := CampDay.new()
	d.in_world = false
	add_child(d)
	await _bekle(8)
	var l: Array = Gozcu.kur(self, {"donem": "kusatma", "gece": true})
	_bak(l.size() == 1 and l[0].yer == "otag", "Ordugah seti: %d nokta" % l.size())
	if l.size() > 0:
		await _nokta(l[0])
	await _sil(d)


# ---------------------------------------------------------------- v2 yapıları tek tek

## Görünen ağ denetimi: ekransız çizimde sahne sorgusu boş döner, ağlar elle verilir
func _ag() -> void:
	var v = Gozcu.new()
	add_child(v)
	var ka := CylinderMesh.new()          # atlanan boşluğun içinden geçen ağ
	ka.height = 6.0
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ka.get_mesh_arrays())
	var icte := MeshInstance3D.new()
	icte.mesh = am
	add_child(icte)
	icte.global_position = Vector3(3.0, 5.0, 0.4)
	var uzakta := icte.duplicate() as MeshInstance3D
	add_child(uzakta)
	uzakta.global_position = Vector3(9.0, 5.0, 0)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = MultiMesh.new()
	mmi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mmi.multimesh.mesh = am
	mmi.multimesh.instance_count = 2
	mmi.multimesh.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3(40, 0, 0)))
	mmi.multimesh.set_instance_transform(1, Transform3D.IDENTITY)          # ekransız çizimde örnek konumu geri okunmaz: yer düğümden
	add_child(mmi)
	mmi.global_position = Vector3(3.2, 4.0, 0)
	var a: Array = []
	for l: Array in [[uzakta], [icte], [uzakta, icte], [mmi]]:
		a.append(await v._gorunen_bos(Vector3(3, 0, 0), Vector3(0, 12, 0), Vector3.RIGHT, l))
	_bak(a == [true, false, false, false], "gorunen ag denetimi: uzakta bos, icte dolu, ikisi dolu, cok ornekli dolu = %s" % [a])
	# İş yükü: 80 bin üçgenli ağ
	var buyuk := SphereMesh.new()
	buyuk.radial_segments = 200
	buyuk.rings = 200
	var cok := PackedVector3Array()
	cok.append_array(buyuk.get_faces())
	var c := [false]
	var t := Time.get_ticks_usec()
	Gozcu._kesisir([[cok, PackedVector3Array([Vector3(-3, 5, 0), Vector3(3, -0.1, 9)])]], c)
	_yaz("KULE ag taramasi %d ucgen: %.1f ms (is parcaciginda)" % [cok.size() / 3, (Time.get_ticks_usec() - t) / 1000.0])
	for n: Node in [icte, uzakta, mmi, v]:
		n.queue_free()
	await _bekle(4)


func _yeni(ip := false) -> void:
	var kap := Node3D.new()
	add_child(kap)
	_kap = kap
	Props.solid(kap, Vector3(1400, 1.0, 1400), Vector3(0, -0.5, 0), Color("6a6a60"))
	var bz := IstGeo.yol("bozdogan")
	var L := bz[0].distance_to(bz[bz.size() - 1])
	var uz := L / IstSehir.K_UNLU
	var liste: Array = []
	var out: Array = []
	if _ister("bozdogan"):
		var h := _tut("bozdogan", Vector3(0, 0, 0))
		IstKemerSu.build_bozdogan(h, IstSehir.K_UNLU, 0, uz)
		Gozcu._v2_kemer({"k": 0.6, "r": L * 0.5}, h, Vector3(0, 0, -400), out)
		_yaz("KULE kemer boyu %.0f m, tepe y %.1f" % [L, out[0]["tepe"].y])
		liste.append(out[0])
	var x := 60.0
	for kapi: String in Gozcu.SUR_KAPI:
		if not _ister(Gozcu.SUR_KAPI[kapi]):
			continue
		var hk := _tut(kapi, Vector3(x, 0, 0))
		IstSurlar._build_id(hk, kapi, 1.0, 0)
		out = []
		Gozcu._v2_kapi({"k": 1.0}, hk, Gozcu.SUR_KAPI[kapi], kapi, out)
		if out.is_empty():
			_bak(false, "%s merdiven verisi yok" % kapi)
		else:
			liste.append(out[0])
		x += 90.0
	if _ister("galata"):
		var gs := _tut("galata_sur", Vector3(-80, 0, 0))
		IstGalata.build_galata_sur(gs, IstSehir.K_UNLU, 0)
		out = []
		Gozcu._v2_galata({"k": IstSehir.K_UNLU}, gs, out)
		liste.append(out[0])
	if _ister("otag"):
		var ot := _tut("otag", Vector3(-200, 0, 0))
		IstOrdugah.build_otag(ot, 0.5, 0)
		var cl: Array = IstOrdugah.climbs_otag(0.5)
		var pr: Vector3 = IstOrdugah.perches_otag(0.5)[1]
		out = []
		Gozcu._satir(out, {"id": "otag", "tur": "ust", "cikis": "basamak", "dip": cl[0][0], "yol": [cl[0][1]], "tepe": pr,
			"orta": pr + Vector3(0, 6.0, 0), "yor": 3.5, "bak": Vector3(0, 6, 120)}, ot.global_transform)
		liste.append(out[0])
	_yaz("KULE yapilar kuruldu")
	await _bekle(6)
	for k: Dictionary in liste:
		_yaz("KULE yer %s dip=%s yol=%s tepe=%s" % [k["id"], k["dip"], k["yol"], k["tepe"]])
	for k: Dictionary in liste:
		var v = Gozcu.new()
		v.yer = k["id"]
		v.kayit = k
		v.secenek = {"donem": "kusatma", "gece": false}
		v.name = "Gozcu_" + String(k["id"])
		add_child(v)
		v.global_position = k["tepe"]
		v._basla()
		if ip:
			await _ip_dene(v)
			continue
		await _dene(v, [k["dip"]] + k["yol"])
	await _sil(kap)


## Halattan iniş: saman araması atlanır, halat yeri elle aranır
func _ip_dene(v: Node3D) -> void:
	var y := String(v.yer)
	v._araniyor = true               # kendi araması başlamasın
	v._otur()
	v._oyuncu()
	var b: Dictionary = await v._ip_ara(v.kayit["tepe"])
	v._araniyor = false
	if b.is_empty():
		_yaz("KULE bilgi  %s halat yeri yok" % y)
		return
	v.inis = b
	v.kenar = b["kenar"]
	v._ip_kur()
	v.done = true
	player.frozen = false
	_yaz("KULE halat %s ust=%s alt=%s" % [y, b["kenar"], b["yer"]])
	player.global_position = (b["kenar"] as Vector3) + Vector3(0, 0.1, 0)
	await _bekle(20)
	await _inis(v)


func _tut(ad: String, p: Vector3) -> Node3D:
	var h := Node3D.new()
	h.name = "T_" + ad
	_kap.add_child(h)
	h.global_position = p
	return h


# ---------------------------------------------------------------- v2 bütün

func _v2() -> void:
	MapView.v2 = true
	IstDunya.gok_kur = false
	var d := IstDunya.build(self, false, Vector3.ZERO)
	d.add_to_group(MapView.GROUP)
	_yaz("KULE v2 kuruldu %.0f sn" % ((Time.get_ticks_msec() - _t0) / 1000.0))
	await _bekle(4)
	var t := Time.get_ticks_usec()
	var n: Array = Gozcu.noktalar(self)
	_yaz("KULE noktalar() %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	var adlar: Array = n.map(func(k: Dictionary) -> String: return k["id"])
	adlar.sort()
	var hepsi: Array = Gozcu.YERLER.keys()
	hepsi.sort()
	_bak(adlar == hepsi, "v2'de cikan noktalar: %s" % [adlar])
	for k: Dictionary in n:
		var p := Gozcu.harita_yeri(k["id"])
		var g := MapView.to_world(d, k["tepe"])
		_bak(p != Vector2.INF and MapView.inside(p) and p.distance_to(g) < float(Gozcu.YERLER[k["id"]]["r"]) * 0.6,
			"%s tepe=%s arazi=%.1f harita=%s sapma %.0f m" % [k["id"], k["tepe"], IstGeo.h(g.x, g.y), p, p.distance_to(g)])
	GameState.flags["gozcu_bozdogan"] = true
	t = Time.get_ticks_usec()
	var m: Array = Gozcu.isaretler(get_tree())
	_yaz("KULE isaretler %.1f ms: %s" % [(Time.get_ticks_usec() - t) / 1000.0, m.map(func(q: Dictionary) -> String: return q["anahtar"])])
	_bak(m.size() >= 3, "Bozdogan acilinca cevredeki yapilar isaretlendi (%d)" % m.size())
