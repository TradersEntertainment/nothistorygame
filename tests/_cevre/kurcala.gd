extends Node
## Kurcalayan bot: bölümü otomatik test kapalıyken, gerçek tuş olaylarıyla (InputEventKey / fare), hiç ışınlanmadan oynar ve
## bilerek yaramazlık yapar: 60 sn bekler, hedefin tersine gider, engelin yanından dolaşır, düşmanın dibine girer, işi yarıda
## bırakır. Gördüğü aksaklığı kendisi yazar. Hüküm vermez: "KB <bölüm> …" satırları okunup kareyle doğrulanır.
##   N=4000 SURE=240 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kurcala.tscn --bolum=37o [--sure=222] [--tohum=1] [--hiz=3] [--yan=O] [--evre=stockade]
## --evre: bölümün kendi botu (autotest) o evreye kadar hızla oynar, sonra yönetim kurcalayana geçer (derin evreler için)
## Bulgular: KARARMA, ISINLANDI, KISI_BELIRDI, KISI_KAYBOLDU, KISI_SICRADI, HAVADA, HEDEF60, HEDEF_GIZLI, E_ISLEMEDI, CIFT_TUS,
## KARANLIKTA_HASAR, KARANLIKTA_SES, DONUK, TAKILDI, DUSTU, COK_KARE (oyun durdu)

const YARAMAZ := ["bekle", "ters", "dolas", "dusman", "yarim"]
const GORUS := 32.0

var surucu := false
var evre := ""                  # doluysa: buraya kadar bölümün kendi botu oynar
var bolum := "37o"
var sure := 222.0
var hiz := 3.0
var rng := RandomNumberGenerator.new()
var ilk: Node
var hud: Hud
var pl: Player
var t := 0.0                    # oyun saati (sn)
var t0_ms := 0
var tuslar := {}                # basılı tuş -> bırakma anı (oyun saati)
var sayac := {}
var yazilan := {}
var davranis := "normal"
var dav_son := 0.0
var dav_yer := Vector3.ZERO
var sira: Array = []
var yapildi := {}
var hedef_ad := ""
var hedef_t := 0.0
var hedef_uzak := 0.0
var hedef_yaz := 0
var gec_t := 0.0
var sec_t := 0.0
var e_t := 0.0
var e_ad := ""
var e_say := 0
var tik_t := 0.0
var yan := 1.0
var yan_t := 0.0
var takil_yer := Vector3.ZERO
var takil_t := 0.0
var takil_top := 0.0
var kac_t := 0.0
var kac_yon := Vector3.ZERO
var donuk_t := 0.0
var kara := false
var kara_yer := Vector3.ZERO
var kara_t := 0.0
var serbest_t := -9.0           # oyuncunun en son serbest olduğu an
var son_yer := Vector3.INF
var kisiler := {}
var kisi_t := 0.0
var kisi_son := 0.0
var esya := {}
var esya_t := 0.0
var denet_t := 0.0
var durum_t := 0.0
var ses_ad := ""
var zipla_t := -1.0
var e_basis := -9.0             # son E basışı; o an vizör açık mıydı, hangi söz ekrandaydı
var e_vizor := false
var e_soz := ""
var bitti := false
var _e_re := RegEx.new()
var _c_re := RegEx.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_e_re.compile("(^|[\\s(\\[])E($|[\\s)\\]·:])")
	_c_re.compile("(^|[\\s(\\[])C($|[\\s)\\]·:!])")
	if surucu:
		return
	var r: Node = load("res://tests/_cevre/kurcala.gd").new()
	r.surucu = true
	r.name = "Kurcala"
	get_tree().root.add_child.call_deferred(r)
	r.kos.call_deferred()


func kos() -> void:
	var tohum := 1
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--bolum": bolum = v
			"--sure": sure = float(v)
			"--hiz": hiz = float(v)
			"--tohum": tohum = int(v)
			"--evre": evre = v
			"--yan": GameState.flags["siege_side"] = v
	rng.seed = tohum * 7919
	sira = YARAMAZ.duplicate()
	for i in tohum - 1:      # başka tohum başka yaramazlıkla başlar
		sira.append(sira.pop_front())
	GameState.autotest = evre != ""
	GameState.ensure_defaults_for(maxi(1, bolum.to_int()))
	get_tree().node_added.connect(_eklendi)
	t0_ms = Time.get_ticks_msec()
	GameState.change_scene("res://scenes/chapter%s.tscn" % bolum if bolum != "edirne" else "res://scenes/interlude_edirne.tscn", false)


func yaz(tur: String, ayrinti: String, anahtar := "") -> void:
	sayac[tur] = int(sayac.get(tur, 0)) + 1
	var k := tur + (anahtar if anahtar != "" else ayrinti)
	yazilan[k] = int(yazilan.get(k, 0)) + 1
	if yazilan[k] > 2:      # aynı bulgu en çok iki kez
		return
	print("KB %s %.0f %s | %s | evre=%s bot=%s hedef=\"%s\" yer=%s" % [bolum, t, tur, ayrinti, ilk.get("phase") if is_instance_valid(ilk) else "?", davranis,
		hedef_ad.left(46), pl.global_position.snappedf(0.1) if is_instance_valid(pl) else "-"])


func _bitir(neden: String) -> void:
	if bitti:
		return
	bitti = true
	print("KB %s OZET %s | oyun %.0f sn, gercek %d sn | %s" % [bolum, neden, t, (Time.get_ticks_msec() - t0_ms) / 1000, str(sayac)])
	get_tree().quit()


# ---------------------------------------------------------------- tuşlar

func _olay(tus: int, basili: bool) -> void:
	if tus < 0:      # fare: -1 sol, -2 sağ
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT if tus == -1 else MOUSE_BUTTON_RIGHT
		m.pressed = basili
		m.position = get_viewport().get_visible_rect().size * Vector2(0.5, 0.35)
		Input.parse_input_event(m)
		return
	var e := InputEventKey.new()
	e.keycode = tus as Key
	e.physical_keycode = tus as Key
	e.pressed = basili
	Input.parse_input_event(e)


func bas(tus: int, ne_kadar := 0.09) -> void:
	if not tuslar.has(tus):
		if tus == KEY_E:
			e_basis = t
			e_vizor = hud.tus.kamera
			e_soz = str(hud.simdiki.get("anahtar", "")) if hud.line_open else ""
		_olay(tus, true)
	tuslar[tus] = t + ne_kadar


func birak(tus: int) -> void:
	if tuslar.erase(tus):
		_olay(tus, false)


func _yurume_birak() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT]:
		birak(k)


# ---------------------------------------------------------------- her kare

func _process(dt: float) -> void:
	if not surucu or bitti or t0_ms == 0:
		return
	if Time.get_ticks_msec() / 1000.0 > sure:      # motorun açılışından beri: bassiz.sh 240 sn'de keser, özet ondan önce yazılsın
		_bitir("SURE")
		return
	var sc := get_tree().current_scene
	if sc == null or not (sc.get("hud") is Hud) or not (sc.get("player") is Player):
		return
	if ilk == null:
		ilk = sc
		hud = sc.get("hud")
		pl = sc.get("player")
		pl.hurt_taken.connect(func(a: float):
			# Donukken: ekranda yapılacak bir tuş (kalkan, eğil) yazıyorsa haklıdır
			if hud.is_faded() or (pl.frozen and not hud._qte.visible and not hud._objective_box.visible):
				yaz("KARANLIKTA_HASAR", "%.0f can gitti (%s)" % [a, "kararma" if hud.is_faded() else "donuk"], "h"))
		pl.interacted.connect(func(id: String):      # tek E basışı iki iş mi yaptı
			if t - e_basis < 0.12 and e_vizor:
				yaz("CIFT_TUS", "E hem fotoğraf hem iş (%s)" % id, "ef")
			elif t - e_basis < 0.12 and e_soz != "" and (not hud.line_open or str(hud.simdiki.get("anahtar", "")) != e_soz):
				yaz("CIFT_TUS", "E hem sözü geçti hem iş yaptı (%s)" % id, "es"))
		print("KB %s basladi, kurulum %d sn" % [bolum, (Time.get_ticks_msec() - t0_ms) / 1000])
	if sc != ilk:
		_bitir("SAHNE_DEGISTI " + sc.scene_file_path.get_file())
		return
	if evre != "":
		if str(sc.get("phase")) != evre:
			return
		evre = ""
		GameState.autotest = false
		for a in ["move_forward", "move_back", "move_left", "move_right", "sprint", "interact", "jump", "dive"]:
			Input.action_release(a)
		print("KB %s evre basladi: %s (%d sn)" % [bolum, sc.get("phase"), (Time.get_ticks_msec() - t0_ms) / 1000])
	if Engine.time_scale >= 0.99 and not is_equal_approx(Engine.time_scale, hiz):
		Engine.time_scale = hiz
	if get_tree().paused:
		if Engine.get_process_frames() % 90 == 0:
			_olay(KEY_ESCAPE, true)
			_olay.call_deferred(KEY_ESCAPE, false)
		return
	t += dt
	for k in tuslar.keys():
		if t >= tuslar[k]:
			birak(k)
	for c in hud.get_children():
		if c is Flowchart:
			_bitir("BOLUM_BITTI sonuc=%s" % str(ilk.get("_outcome")))
			return
	_denetle(dt)
	_oyna(dt)


# ---------------------------------------------------------------- oynayış

func _hedef() -> Variant:
	var p: Variant = hud.marker.target_position()
	if p == null and not hud.marker.choice_positions().is_empty():
		p = hud.marker.choice_positions()[0][0]
	return p


func _oyna(dt: float) -> void:
	var istem: String = hud._prompt.text if hud._prompt.visible else ""
	var qte: String = hud._qte.text if hud._qte.visible else ""
	if hud.kart_bekliyor or (hud._card != null and hud._card_live()):
		if t > gec_t:
			gec_t = t + 2.0
			bas(KEY_SPACE)
		return
	if hud.is_choosing():
		_yurume_birak()
		if sec_t == 0.0:
			sec_t = t + 1.5
		elif t > sec_t:
			sec_t = t + 1.5
			bas(KEY_1 + rng.randi() % maxi(1, mini(3, hud._choice_box.get_child_count())))
		return
	sec_t = 0.0
	if hud.line_open and t > gec_t:      # sözü okuyup geçer: sırayla E, Space, sol tık
		gec_t = t + rng.randf_range(1.6, 3.2)
		if pl.frozen or rng.randf() < 0.3:
			bas([KEY_E, KEY_SPACE, -1][rng.randi() % 3])
	_isler(istem, qte)
	if pl.frozen or pl.is_down:
		_yurume_birak()
		return
	if _dovus():
		return
	_davran(dt)


## Ekranda yazan tuşa basar (basılı tutulacaksa tutar); ritimde yeşil pencerede Space
func _isler(istem: String, qte: String) -> void:
	for m in get_tree().get_nodes_in_group("ritim_olcer"):
		if m.enabled and not m._pressed_this and m.phase > 0.76 and m.phase < 0.88 and not tuslar.has(KEY_SPACE):
			bas(KEY_SPACE)
			zipla_t = t
			return
	if _c_re.search(qte) != null:      # kalkan, çömelme
		bas(KEY_C, 0.9)
	var y := qte if _e_var(qte) or qte.containsn("space") or qte.containsn("boşluk") else istem
	if y == "" or t < e_t:
		return
	if y.containsn("space") or y.containsn("boşluk"):
		e_t = t + 0.5
		bas(KEY_SPACE)
		zipla_t = t
	elif _e_var(y) and davranis != "bekle":
		var tut := y.containsn("basılı") or y.containsn("hold")
		if davranis == "yarim" and y == istem:      # işi yarıda bırakır: kısa tutar, dönüp gider
			bas(KEY_E, 0.7)
			e_t = t + 14.0
			_yaramazlik("ters", 9.0)
			return
		bas(KEY_E, 4.0 if tut else 0.09)
		e_t = t + (4.3 if tut else 1.3)
		var ad := istem + hedef_ad + str(ilk.get("phase"))
		if ad == e_ad and not hud.line_open and not pl.frozen:
			e_say += 1
			if e_say == 5:
				yaz("E_ISLEMEDI", "istem \"%s\" 5 basışta değişmedi" % y, y)
		else:
			e_ad = ad
			e_say = 0


func _e_var(s: String) -> bool:
	return s != "" and _e_re.search(s) != null


func _dovus() -> bool:
	if get_tree().get_nodes_in_group("active_duel").is_empty() and not pl.combat:
		return false
	var en: Node3D = null
	for d in get_tree().get_nodes_in_group("active_duel"):
		for x in d.enemies:
			if is_instance_valid(x) and x.alive() and (en == null or x.global_position.distance_to(pl.global_position) < en.global_position.distance_to(pl.global_position)):
				en = x
	if en != null:
		_bak(en.global_position + Vector3(0, 1.4, 0), 0.3)
		var u := en.global_position.distance_to(pl.global_position)
		_tut(KEY_W, u > 1.9)
	if t > tik_t:
		tik_t = t + rng.randf_range(0.5, 0.9)
		if rng.randf() < 0.3:
			bas(-2, 0.6)
		else:
			bas(-1)
	return true


func _tut(tus: int, on: bool) -> void:
	if on:
		bas(tus, 0.25)
	else:
		birak(tus)


## Fareyle bakar gibi: ekransız koşuda fare kilitlenmediği için bakış açısı doğrudan, insan hızıyla döner
func _bak(nokta: Vector3, k := 0.2) -> void:
	if pl.frozen or (pl.combat and pl.lock_target != null):
		return
	var goz := pl.camera.global_position
	var d := nokta - goz
	if Vector2(d.x, d.z).length() < 0.05:
		return
	pl.rotation.y = lerp_angle(pl.rotation.y, atan2(-d.x, -d.z), k)
	pl.camera.rotation.x = lerpf(pl.camera.rotation.x, clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.3, 1.3), k)


func _yaramazlik(ad: String, ne_kadar: float) -> void:
	davranis = ad
	dav_son = t + ne_kadar
	takil_top = 0.0
	var h: Variant = _hedef()
	var y: Vector3 = (h - pl.global_position) if h is Vector3 else -pl.global_transform.basis.z * 10.0
	y.y = 0.0
	y = y.normalized() if y.length() > 0.1 else Vector3.FORWARD
	match ad:
		"ters": dav_yer = pl.global_position - y * 40.0
		"dolas": dav_yer = pl.global_position + y * 12.0 + y.cross(Vector3.UP) * (14.0 if rng.randf() < 0.5 else -14.0)
		"dusman":
			var en := _dusman()
			if en == null:
				davranis = "normal"
			else:
				dav_yer = en.global_position


func _dusman() -> Node3D:
	var iyi: Node3D = null
	for n in get_tree().get_nodes_in_group("soldiers") + get_tree().get_nodes_in_group("garrison"):
		var k := n as Node3D
		if k == null or not k.is_visible_in_tree() or absf(k.global_position.y - pl.global_position.y) > 4.0:
			continue
		if iyi == null or k.global_position.distance_to(pl.global_position) < iyi.global_position.distance_to(pl.global_position):
			iyi = k
	return iyi if iyi != null and iyi.global_position.distance_to(pl.global_position) < 40.0 else null


func _davran(dt: float) -> void:
	if davranis != "normal" and t > dav_son:
		davranis = "normal"
		hedef_t = maxf(hedef_t, t - 20.0)      # yaramazlık hedefin süresine tam sayılmaz
	if davranis == "normal" and hedef_ad != "" and t - hedef_t > 3.0 and not yapildi.has(hedef_ad) and not sira.is_empty():
		yapildi[hedef_ad] = true      # her hedefte bir yaramazlık
		var y: String = sira.pop_front()
		sira.append(y)
		if y == "yarim":
			davranis = "yarim"
			dav_son = t + 40.0
		else:
			_yaramazlik(y, {"bekle": 62.0, "ters": 12.0, "dolas": 16.0, "dusman": 14.0}[y])
	if davranis == "bekle":
		_yurume_birak()
		return
	var h: Variant = _hedef()
	if davranis in ["ters", "dolas", "dusman"]:
		if davranis == "dusman":
			var en := _dusman()
			if en != null:
				dav_yer = en.global_position
		h = dav_yer
	if not h is Vector3:
		if t > dav_son or dav_yer.distance_to(pl.global_position) < 1.5:      # işaret yok: çevrede dolaşır
			dav_son = t + 9.0
			dav_yer = pl.global_position + Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-9, 9))
		h = dav_yer
	_yuru(h, dt)


func _yuru(h: Vector3, dt: float) -> void:
	var p := pl.global_position
	var d := h - p
	d.y = 0.0
	if pl.ladder != null:      # merdivende: yukarıdaysa W, aşağıdaysa S
		_tut(KEY_W, h.y > p.y - 0.5)
		_tut(KEY_S, h.y <= p.y - 0.5)
		return
	birak(KEY_S)
	if d.length() < 1.3:
		_yurume_birak()
		_bak(_odak(h), 0.25)
		takil_t = 0.0
		return
	var yon := d.normalized()
	if t < kac_t:
		yon = kac_yon
	else:
		yon = _acik_yon(yon)
	var goz := Vector3(p.x, p.y + 1.55, p.z)
	_bak(_odak(h) if d.length() < 2.6 else goz + yon * 5.0, clampf(dt * 7.0, 0.02, 0.6))
	var ileri := -pl.global_transform.basis.z
	_tut(KEY_W, ileri.dot(yon) > 0.35)
	_tut(KEY_SHIFT, d.length() > 14.0)
	# Takılma: 2 sn'de 0,5 m gidemediyse zıplar ve yana kaçar
	takil_t += dt
	if takil_t > 2.0:
		if p.distance_to(takil_yer) < 0.5:
			takil_top += takil_t
			bas(KEY_SPACE)
			yan = -yan
			kac_yon = yon.rotated(Vector3.UP, yan * rng.randf_range(1.0, 2.2))
			kac_t = t + rng.randf_range(0.8, 2.4)
			if takil_top > 24.0 and davranis == "normal":
				yaz("TAKILDI", "hedefe %.0f m kala ilerleyemiyor (hedef %s)" % [d.length(), h.snappedf(0.1)], hedef_ad)
				takil_top = 0.0
		takil_yer = p
		takil_t = 0.0


## Hedefin dibindeki etkileşim kutusuna bakar (işaret çoğu zaman başın üstünde durur)
func _odak(h: Vector3) -> Vector3:
	var iyi := h
	var en := 2.2
	for g in get_tree().get_nodes_in_group("interact_govde"):
		var k := g as Node3D
		if k != null and k.is_visible_in_tree():
			var u := k.global_position.distance_to(h)
			if u < en:
				en = u
				iyi = k.global_position
	return iyi


## Önü kapalıysa en küçük sapmayla açık yönü bulur; bir süre aynı yanda kalır
func _acik_yon(yon: Vector3) -> Vector3:
	for a: float in [0.0, 0.45, 0.9, 1.35, 1.8, 2.3]:
		for s: float in ([yan] if a == 0.0 else [yan, -yan]):
			var v := yon.rotated(Vector3.UP, a * s)
			if not _kapali(v):
				if a > 0.0 and t > yan_t:
					yan = s
					yan_t = t + 2.5
				return v
	return yon


func _kapali(v: Vector3) -> bool:
	var sp := pl.get_world_3d().direct_space_state
	var yan_v := v.cross(Vector3.UP) * 0.28
	for y: float in [0.45, 1.2]:
		for s: float in [-1.0, 1.0]:
			var a := pl.global_position + Vector3(0, y, 0) + yan_v * s
			var q := PhysicsRayQueryParameters3D.create(a, a + v * 1.5, pl.collision_mask, [pl.get_rid()])
			if not sp.intersect_ray(q).is_empty():
				return true
	var g := pl.global_position + v * 1.3 + Vector3(0, 0.6, 0)      # önünde zemin yoksa (3 m) o yöne gitmez
	return sp.intersect_ray(PhysicsRayQueryParameters3D.create(g, g + Vector3(0, -3.6, 0), pl.collision_mask, [pl.get_rid()])).is_empty()


# ---------------------------------------------------------------- denetim

func _denetle(dt: float) -> void:
	var yer := pl.global_position
	var a: float = hud._fade.color.a
	if not pl.frozen:
		serbest_t = t
	# Kararma: başladığı yer, bittiği yer
	if not kara and a > 0.6:
		kara = true
		kara_yer = son_yer if son_yer != Vector3.INF else yer
		kara_t = t
	elif kara and a < 0.3:
		kara = false
		var d := yer.distance_to(kara_yer)
		yaz("KARARMA", "%.1f sn, oyuncu %.0f m yer değiştirdi, kararmadan %s serbestti" % [t - kara_t, d, "hemen önce" if kara_t - serbest_t < 0.8 else "önce değil,"], "%d" % int(t))
	if son_yer != Vector3.INF and not kara and a < 0.3 and not hud.is_faded():
		var hizi := yer.distance_to(son_yer) / maxf(dt, 0.001)
		if yer.distance_to(son_yer) > 1.6 and hizi > 25.0:
			yaz("ISINLANDI", "%.1f m, kararma yok (%s)" % [yer.distance_to(son_yer), "donuk" if pl.frozen else "serbest"], "%d" % int(t / 5.0))
	son_yer = yer
	if yer.y < -40.0:
		yaz("DUSTU", "dünyanın altına düştü", "d")
	# Ritimde Space aynı anda zıplatıyor mu
	if zipla_t > 0.0 and t - zipla_t < 0.25 and pl.velocity.y > 2.0:
		yaz("CIFT_TUS", "Space hem iş hem zıplama (%s)" % (hud._qte.text if hud._qte.visible else hud._prompt.text).left(40), "space")
		zipla_t = -1.0
	# Kapkara ekranda ayak üstü söz
	if a > 0.95 and hud.is_talking() and not hud.line_open and not pl.frozen:
		var sa: String = str(hud.simdiki.get("anahtar", ""))
		if sa != ses_ad:
			ses_ad = sa
			yaz("KARANLIKTA_SES", sa)
	# Donuk ama söz, kart, seçim yok
	if pl.frozen and not hud.is_talking() and not hud.line_open and not hud.is_choosing() and not hud.is_faded() and not hud._qte.visible:
		donuk_t += dt
		if donuk_t > 20.0:
			yaz("DONUK", "20 sn söz ve tuş yok, oyuncu donuk")
			donuk_t = -40.0
	else:
		donuk_t = minf(donuk_t, 0.0) if donuk_t < 0.0 else 0.0
	_hedef_denet()
	kisi_t -= dt
	if kisi_t <= 0.0:
		kisi_t = 0.12
		_kisi_denet(a)
	esya_t -= dt
	if esya_t <= 0.0:
		esya_t = 1.0
		_esya_denet()
	denet_t -= dt
	if denet_t <= 0.0:
		denet_t = 1.5
		if a < 0.3:
			hud._ground_audit(8)
	durum_t -= dt
	if durum_t <= 0.0:
		durum_t = 20.0
		print("KB %s %.0f durum evre=%s yer=%s donuk=%s can=%.0f bot=%s hedef=\"%s\" istem=\"%s\" kare/sn=%d" % [bolum, t, ilk.get("phase"), yer.snappedf(0.1), pl.frozen, pl.hp,
			davranis, hedef_ad.left(50), hud._prompt.text.left(30), Engine.get_frames_per_second()])


func _hedef_denet() -> void:
	var ham: String = hud._objective.text.replace("\n", " ") if hud._objective_box.visible else ""
	var ad := ""
	for c in ham:
		if not c in "0123456789":
			ad += c
	var h: Variant = _hedef()
	var u := pl.global_position.distance_to(h) if h is Vector3 else -1.0
	if ad != hedef_ad:
		hedef_ad = ad
		hedef_t = t
		hedef_uzak = u
		hedef_yaz = 0
		e_say = 0
	if ad == "":
		return
	if pl.frozen or hud.is_faded() or davranis == "bekle":
		return
	if t - hedef_t > 60.0 * (hedef_yaz + 1):
		hedef_yaz += 1
		yaz("HEDEF60", "%d sn değişmedi; hedefe %.0f m (başta %.0f m)%s" % [int(t - hedef_t), u, hedef_uzak, ", İŞARET YOK" if u < 0.0 else ""], ad + str(hedef_yaz))
	var hd: Variant = hud.marker.target
	if typeof(hd) == TYPE_OBJECT and is_instance_valid(hd) and hd is Node3D and hd.is_inside_tree() and not hd.is_visible_in_tree():
		yaz("HEDEF_GIZLI", "işaret görünmeyen düğümü gösteriyor: " + Hud.audit_src(hd), ad)


func _gorunur(k: Node3D, nokta: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not cam.is_position_in_frustum(nokta) or cam.global_position.distance_to(nokta) > GORUS:
		return false
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, nokta, 0xFFFFFFFF, [pl.get_rid()])
	var c := cam.get_world_3d().direct_space_state.intersect_ray(q)
	if c.is_empty():
		return true
	return (c.position as Vector3).distance_to(nokta) < 0.7 or (is_instance_valid(k) and c.collider is Node and k.is_ancestor_of(c.collider))


func _kisi_denet(a: float) -> void:
	var simdi := {}
	var arasi := maxf(t - kisi_son, 0.05)      # ağır karede iki bakış arası uzar: koşan kişi sıçramış sayılmasın
	kisi_son = t
	var acik := a < 0.3 and not hud.is_faded() and t > 4.0
	for n in get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers"):
		var k := n as Node3D
		if k == null or simdi.has(k.get_instance_id()):
			continue
		var id := k.get_instance_id()
		var g := k.is_visible_in_tree()
		var p := k.global_position
		var e: Array = kisiler.get(id, [])
		var bilgi := "%s spk=%s %s" % [k.name if e.is_empty() else e[2], k.get_meta("spk", ""), Hud.audit_src(k).left(90)] if e.is_empty() or g != e[0] or p.distance_to(e[1]) > 1.2 else str(e[3])
		if acik and kara_t < t - 1.5 and not e.is_empty():
			if g and not e[0] and _gorunur(k, p + Vector3(0, 1.2, 0)):
				yaz("KISI_BELIRDI", "%.0f m önde: %s" % [p.distance_to(pl.global_position), bilgi], bilgi)
			elif not g and e[0] and _gorunur(k, (e[1] as Vector3) + Vector3(0, 1.2, 0)):
				yaz("KISI_KAYBOLDU", "%.0f m önde: %s" % [(e[1] as Vector3).distance_to(pl.global_position), bilgi], bilgi)
			elif g and e[0] and p.distance_to(e[1]) > maxf(2.2, 14.0 * arasi) and _gorunur(k, p + Vector3(0, 1.2, 0)) and _gorunur(k, (e[1] as Vector3) + Vector3(0, 1.2, 0)):
				yaz("KISI_SICRADI", "%.1f m: %s" % [p.distance_to(e[1]), bilgi], bilgi)
		elif acik and kara_t < t - 1.5 and e.is_empty() and g and not kisiler.is_empty() and _gorunur(k, p + Vector3(0, 1.2, 0)):
			yaz("KISI_BELIRDI", "yeni kuruldu, %.0f m önde: %s" % [p.distance_to(pl.global_position), bilgi], bilgi)
		simdi[id] = [g, p, k.name, bilgi]
	if acik and kara_t < t - 1.5:
		for id in kisiler:
			if not simdi.has(id) and kisiler[id][0] and _gorunur(null, (kisiler[id][1] as Vector3) + Vector3(0, 1.2, 0)):
				yaz("KISI_KAYBOLDU", "silindi, %.0f m önde: %s" % [(kisiler[id][1] as Vector3).distance_to(pl.global_position), kisiler[id][3]], str(kisiler[id][3]))
	kisiler = simdi


## Oyun sürerken eklenen ya da oynatılan eşya: hareket edip duran ama altında, yanında hiçbir şey olmayan havadadır
func _eklendi(n: Node) -> void:
	if ilk == null or t < 1.0 or not n is Node3D or n is Light3D or n is CPUParticles3D or n is GPUParticles3D or n is Camera3D or n is AudioStreamPlayer3D:
		return
	if n.get_parent() == ilk or (n is MeshInstance3D and n.get_parent() != null and n.get_parent().get_parent() == ilk and not n.get_parent() is Person):
		if esya.size() < 1500 and not n is Person and not n is Soldier:
			esya[n.get_instance_id()] = [Vector3.INF, 0, 0, false]


func _esya_denet() -> void:
	for id in esya.keys():
		var n := instance_from_id(id) as Node3D
		if n == null or not n.is_inside_tree() or n.is_queued_for_deletion():
			esya.erase(id)
			continue
		var e: Array = esya[id]
		if e[3] or not n.is_visible_in_tree():
			continue
		var p := n.global_position
		if e[0] == Vector3.INF or p.distance_to(e[0]) > 0.02:
			e[1] += 1
			e[2] = 0
		else:
			e[2] += 1
		e[0] = p
		if e[1] >= 2 and e[2] == 5 and p.distance_to(pl.global_position) < 45.0:
			var k := _kutu(n)
			if k.size == Vector3.ZERO or k.size.length() > 6.0:
				continue
			var q := PhysicsShapeQueryParameters3D.new()
			var b := BoxShape3D.new()
			b.size = k.size + Vector3.ONE * 0.5
			q.shape = b
			q.transform = Transform3D(Basis.IDENTITY, k.get_center() - Vector3(0, 0.12, 0))
			var degen := false
			for c in pl.get_world_3d().direct_space_state.intersect_shape(q, 8):
				if not n.is_ancestor_of(c.collider) and c.collider != n:
					degen = true
			var alt := pl.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(k.get_center(), k.get_center() + Vector3(0, -12, 0)))
			if not degen and not alt.is_empty():      # altında hiç çarpışma yoksa (uzak ova) zemin bilinmez, sayılmaz
				var bosluk: float = k.position.y - (alt.position as Vector3).y
				if bosluk > 0.35:
					e[3] = true
					yaz("HAVADA", "%s %s boy %s, altı %.1f m boş (%s)" % [Hud.audit_src(n).left(100), p.snappedf(0.1), k.size.snappedf(0.1), bosluk, (alt.collider as Node).name], str(n.name).rstrip("0123456789") + str(k.size.snappedf(0.2)))


func _kutu(n: Node3D) -> AABB:
	var r := AABB()
	var ilk_m := true
	for m in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
		var g := m as MeshInstance3D
		if g.mesh == null or not g.is_visible_in_tree():
			continue
		var b := g.global_transform * g.get_aabb()
		r = b if ilk_m else r.merge(b)
		ilk_m = false
	return r
