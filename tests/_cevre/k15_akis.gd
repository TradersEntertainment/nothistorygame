extends Node
## 1815 kapısı (uc_sekme_1815.gd) baştan sona, gerçek tuş olaylarıyla. Başsız, boş sahnede (Büro yerine boş bir düğüm):
##   SURE=240 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/k15_akis.tscn [--tara: yalnız sekme taraması]
## Gerçek Bölüm 3'te, görüntülü, kareleriyle:
##   SURE=700 bash C:/oyun/arac/kapak.sh 3 --adet=0 --bekle=28 --kodbekle=600 --kod='var t = load("res://tests/_cevre/k15_akis.gd").new()|t.ch = ch|t.kare = "C:/oyun/kare/ajan/napolyon/"|ch.get_tree().root.add_child.call_deferred(t)'
var ch: Node
var pl: Player
var kb: Node
var s: Node
var hata := 0
var kare := ""
var gomulu := false               # Bölüm 17'nin içinden (k17_film.gd): yalnız saha oynanır, dönüşte saha_bitti
var tumu := false                 # kare alırken --an= yok sayılır: bir koşuda bütün anlar çekilir (kuyrukta bir kez beklenir)
var hiz_kare := 1.0
signal saha_bitti


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for q in OS.get_cmdline_user_args():
		if q.begins_with("--kare="):
			kare = q.substr(7)
	_kos.call_deferred()


func _bak(ad: String, olur: bool, ek := "") -> void:
	if not olur:
		hata += 1
	print("K15 %s %s %s" % ["tamam" if olur else "HATA", ad, ek])


func _bas(ad: String, on: bool) -> void:
	var e := InputEventAction.new()
	e.action = ad
	e.pressed = on
	Input.parse_input_event(e)


func _e() -> void:
	_bas("interact", true)
	await _k(3)
	_bas("interact", false)
	await _k(2)


func _k(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _bekle(f: Callable, sn := 25.0) -> bool:
	var t := Time.get_ticks_msec()
	while not f.call():
		if Time.get_ticks_msec() - t > sn * 1000.0:
			return false
		await get_tree().process_frame
	return true


func _an(ad: String, sn := 30.0) -> bool:
	var o: bool = await _bekle(func() -> bool: return is_instance_valid(s) and s.an == ad, sn)
	_bak("an " + ad, o, "" if o else "kaldigi an: " + (str(s.an) if is_instance_valid(s) else "saha yok"))
	return o


## Napolyon'un ayak kemikleri oturağın üstünde mi (sandalyenin yerelinde y ve x-z)
func _ayak_bak(ad: String) -> void:
	var sk: Skeleton3D = null
	for q: Skeleton3D in s.nap.find_children("*", "Skeleton3D", true, false):
		if q.get_bone_count() > 10:
			sk = q
	if sk == null:
		print("K15 AYAK iskelet yok ", ad)
		return
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i).to_lower()
		if n.contains("foot") or n.contains("ankle") or n.contains("ayak"):
			var y: Vector3 = s.sandalye.to_local(sk.to_global(sk.get_bone_global_pose(i).origin))
			print("K15 AYAK %s %s (%.2f, %.2f, %.2f)" % [ad, n, y.x, y.y, y.z])


func _cek(ad: String) -> void:
	if ad in ["04_napolyon", "05_top_batik", "11_tasima", "14_camur", "28_sandalye"] and is_instance_valid(s):
		_ayak_bak(ad)
	if kare == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(kare + ad + ".jpg", 0.92)
	print("K15 KARE %s fps=%d cizim=%d" % [ad, Engine.get_frames_per_second(), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])


func _git(p: Vector3, bak: Vector3) -> void:
	pl.global_position = Vector3(p.x, s.camur.yer_y(p.x, p.z) + 0.05, p.z)
	pl.velocity = Vector3.ZERO
	pl.face(bak)
	await _k(8)


func _kos() -> void:
	preload("res://tests/_cevre/k16_taslak.gd").yukle()
	if ch == null:
		ch = _bos_sahne()
	pl = ch.player
	if gomulu:
		kb = ch.get_node("KapiBolumu")
		s = kb.saha
		if s.atla == "kapi":      # yarıda kalan filmin sonu: yalnız kapı ve dönüş
			await _kapi_sonu([])
			return
		await _saha([pl.global_position, ch.hud._hedef_ham, ch.bureau.env_node.environment, ch.bureau.visible])
		return
	await get_tree().create_timer(1.0).timeout
	Engine.time_scale = hiz_kare if kare != "" else 3.0
	kb = ch.get_node_or_null("KapiBolumu")
	_bak("kapi bagli", kb != null)
	if kb == null:
		return _son()
	pl.frozen = false
	var st: Node3D = kb.kapi_yeri()
	_bak("kapi sahnesi", st != null or ch is Bos)
	if st:
		await _izler("a_izler_kuru", st)
		pl.global_position = Vector3(st.global_position.x * 0.45, 0.1, st.global_position.z)
		pl.face(st.global_position)
	var once := [pl.global_position, ch.hud._hedef_ham, ch.bureau.env_node.environment, ch.bureau.visible]
	var t0 := Time.get_ticks_msec()
	kb.on_yukle()
	_bak("on yukleme", await _bekle(func() -> bool: kb._process(1.0); return kb._yuklendi, 60.0), "%d ms" % (Time.get_ticks_msec() - t0))
	kb.gir()
	_cekilme()
	if not await _bekle(func() -> bool: return is_instance_valid(kb.saha), 20.0):
		_bak("saha", false)
		return _son()
	s = kb.saha
	for q in OS.get_cmdline_user_args():
		if q.begins_with("--an=") and not (tumu and kare != ""):
			s.atla = q.substr(5)
	if s.atla == "it":
		await _bekle(func() -> bool: return s.an != "", 40.0)
		_tara()
		await _orta(once)
		return
	if s.atla == "saat":
		await _bekle(func() -> bool: return s.an != "", 40.0)
		await _bekleyis(once)
		return
	if s.atla == "islak":
		await _son_yari(once)
		return
	await _saha(once)


func _saha(once: Array) -> void:
	if not await _an("dogrul", 150.0):      # sahanın kurulması: dolu makinede 30 sn'yi aşıyor
		return _son()
	_bak("buro uyudu", not ch.bureau.visible and ch.bureau.process_mode == PROCESS_MODE_DISABLED)
	_bak("ortam", gomulu or ch.bureau.env_node.environment != once[2])
	_tara()
	if "--tara" in OS.get_cmdline_user_args():
		return _son()
	await _k(20)
	await _cek("01_camurda")
	_bas("move_forward", true)
	await get_tree().create_timer(3.0).timeout
	await _cek("01b_dizde")
	_bak("dizde bekliyor", pl.eye_height > 0.7 and pl.eye_height < 1.4, "%.2f" % pl.eye_height)
	await _bekle(func() -> bool: return s.hat.durum == "sungu", 40.0)
	await get_tree().create_timer(0.35).timeout
	await _cek("01c_sunguler")
	await _an("hat", 40.0)
	_bas("move_forward", false)
	await get_tree().create_timer(1.0).timeout
	await _cek("02_hat")
	_bak("namlular izliyor", s.hat.talimler[3].izle > 0.5, "%.2f" % s.hat.talimler[3].izle)
	await _bekle(func() -> bool: return s.hat.durum == "nisan", 60.0)
	await get_tree().create_timer(2.5).timeout
	await _cek("02b_nisan")
	_bak("nihat namlunun onunde degil ya da kart gosteriyor", s.nihat.visible)
	_bak("secim acildi", await _bekle(func() -> bool: return ch.hud._choice_box.visible, 60.0))
	if gomulu:
		await get_tree().create_timer(1.1).timeout      # yazılar okunsun
	await _cek("02c_secim")
	_bas(secim, true)
	await _k(3)
	_bas(secim, false)
	await get_tree().create_timer(1.6).timeout
	await _cek("02d_karsilik")
	await _bekle(func() -> bool: return s.hat.durum == "ates", 30.0)
	await get_tree().create_timer(1.6).timeout
	await _cek("03_ates")
	_bak("sekiz tufek", await _bekle(func() -> bool: return s.hat.sayim["cit"] == 7 and s.hat.sayim["ciliz"] == 1, 15.0), str(s.hat.sayim))
	if not await _an("yol", 60.0):
		return _son()
	await _izle_cavus()
	if not await _an("kimlik", 60.0):
		return _son()
	_bak("camurda yavas", pl.hiz() < 0.95, "%.2f %s" % [pl.hiz(), s.camur.altta()])
	_bak("goz yuksekligi", absf(pl.eye_height - pl.eye_rest) < 0.5, "%.2f" % pl.eye_height)
	if gomulu:
		await _git(pl.global_position.lerp(s.nap.global_position, 0.22) * Vector3(1, 0, 1), s.nap.global_position + Vector3(0, 1.1, 0))
	pl.face(s.nap.global_position + Vector3(0, 1.1, 0))
	await get_tree().create_timer(1.5).timeout
	await _cek("04_napolyon")
	_bak("nihat yaninda", s.nihat.global_position.distance_to(pl.global_position) < 4.0, "%.1f" % s.nihat.global_position.distance_to(pl.global_position))
	await _orta(once)


## Çavuşun peşinden kendi ayağıyla yürür
var secim := "choice_3"

func _izle_cavus() -> void:
	var t := 0.0
	var kare_t := 0.0
	var no := 0
	while s.an == "yol" and t < 70.0:
		var d := get_process_delta_time()
		t += d
		kare_t += d
		var v: Vector3 = s.cavus.global_position - pl.global_position
		var uz := Vector2(v.x, v.z).length()
		if s.refakat != null and is_instance_valid(s.refakat) and s.refakat.bitti:
			v = s.nap.global_position - pl.global_position
			uz = Vector2(v.x, v.z).length() - 1.5
		pl.rotation.y = lerp_angle(pl.rotation.y, atan2(-v.x, -v.z), 0.12)
		_bas("move_forward", uz > 2.3)
		if kare_t > 4.0 and no < 4:
			kare_t = 0.0
			no += 1
			await _cek("03b_yol%d" % no)
			print("K15 YOL nihat=%.1f er=%.1f cavus=%.1f" % [s.nihat.global_position.distance_to(pl.global_position), s.er.global_position.distance_to(pl.global_position), uz])
		await get_tree().process_frame
	_bas("move_forward", false)


func _orta(once: Array) -> void:
	if not await _an("it", 40.0):
		return _son()
	await _git(s.top.to_global(Vector3(1.4, 0, 2.6)), s.top.to_global(Vector3(0.3, 0.8, 1.3)))
	await _cek("05_top_batik")
	_bak("top odak", pl.focus_id == "k15_top", pl.focus_id)
	await _e()
	await _k(10)
	_bas("interact", true)
	await get_tree().create_timer(1.6).timeout
	await _cek("06_itis")
	await _an("ilk", 40.0)
	_bas("interact", false)
	_bak("top tumsekte", s.top.position.distance_to(s._n("top").origin) < 0.05, str(s.top.position))
	await _doldur(false)
	await _nisan(0.0, 9.0, "07_ilk")
	if not await _an("sekme", 40.0):
		return _son()
	_bak("ilk saplandi", s.son == 0, str(s.son))
	for i in 3:                      # üç boş atış: ipucu ve flama
		await _doldur(false)
		await _nisan(8.0, 7.0, "08_bos%d" % i)
		await _bekle(func() -> bool: return s.crew.state == "powder" or s.crew.state == "ball", 20.0)
	_bak("bayrak", s._isaret.size() > 0 or DisplayServer.get_name() == "headless", str(s._isaret.size()))
	await _doldur(false)
	await _nisan(_en.x, _en.y, "09_sekme")
	if not await _an("sapma", 30.0):
		return _son()
	_bak("uc sekme", s.son >= 3, str(s.son))
	await get_tree().create_timer(2.0).timeout
	await _cek("10_sapma")
	await get_tree().create_timer(3.0).timeout
	await _cek("11_tasima")
	await _son_yari(once)


func _son_yari(once: Array) -> void:
	if not await _an("islak", 60.0):
		return _son()
	_bak("kapi kapandi", not s.buro.acik)
	await _doldur(true, false)          # önce kuru barut: gülle yine seker, yeniden denenir
	await _nisan(0.0, 6.0, "12_kuru")
	_bak("kuru: yeniden", await _bekle(func() -> bool: return s.crew.state == "powder", 20.0) and s.an == "islak")
	await _doldur(true, true)
	await _nisan(0.0, 6.0, "13_islak")
	_bak("islak gulle suya dustu", s.son == 0 and s.crew.sekme_yol["son"].z - s.global_position.z > -16.0, str(s.crew.sekme_yol["son"] - s.global_position))
	await get_tree().create_timer(1.2).timeout
	await _cek("14_camur")
	await _bekleyis(once)


## 10-13: saat, ilk top, kapı, dönüş
func _bekleyis(once: Array) -> void:
	if not await _an("saat", 40.0):
		return _son()
	var sa: Vector3 = s.saat.global_position
	await _git(sa + Vector3(0.1, 0, 1.25), sa)
	await _cek("20_masada_saat")
	_bak("saat odak", await _bekle(func() -> bool: return pl.focus_id == "k15_saat", 3.0), pl.focus_id)
	await _e()
	await get_tree().create_timer(1.0).timeout
	_bas("interact", true)
	await get_tree().create_timer(3.0).timeout
	await _cek("21_saat_kur")
	_bak("er yanina oturdu", await _bekle(func() -> bool: return s.er.activity == "otur_sandik", 30.0))
	await get_tree().create_timer(5.0).timeout
	await _cek("22_er_yaninda")
	_bak("zemin kuruyor", s.camur.islak < 0.7, "%.2f" % s.camur.islak)
	var g := await _an("ilktop", 90.0)
	_bak("er safta", s.er in s.hat.erler)
	_bas("interact", false)
	if not g:
		return _son()
	await get_tree().create_timer(0.8).timeout
	var t: Vector3 = s.topcular[2].global_position
	await _git(t + (Vector3(s.top.global_position.x, t.y, s.top.global_position.z) - t).normalized() * -1.4 + Vector3(0, 0, 0.6), t + Vector3(0, 1.2, 0))
	await _cek("23_fitilci")
	_bak("fitil odak", await _bekle(func() -> bool: return pl.focus_id == "k15_fitil", 3.0), pl.focus_id)
	await _e()
	await get_tree().create_timer(0.5).timeout
	await _cek("24_fitil_elde")
	var f: Vector3 = s.top.get_node("Pivot/Falya").global_position
	await _git(s.top.to_global(Vector3(1.35, 0, 1.3)), f)
	await _e()
	await get_tree().create_timer(0.38).timeout
	await _cek("25_falya")
	await get_tree().create_timer(1.6).timeout
	await _cek("26_ilk_top")
	_bak("er egildi", s.er.activity == "crouch", s.er.activity)
	await _bekle(func() -> bool: return s.crew.state == "idle", 20.0)
	await get_tree().create_timer(1.6).timeout
	await _cek("27_er_egik")
	await _bekle(func() -> bool: return s.er.activity == "", 30.0)
	await get_tree().create_timer(1.6).timeout
	await _cek("27b_batarya")
	_bak("kuru toprakta sekti", s.son > 0, str(s.son))
	await _kapi_sonu(once)


func _kapi_sonu(once: Array) -> void:
	if not await _an("kapi", 40.0):
		return _son()
	pl.face(s.sandalye.global_position + Vector3(0, 0.8, 0))
	await get_tree().create_timer(0.8).timeout
	await _cek("28_sandalye")
	var b: Vector3 = s.buro.global_position
	await _git(b + s.buro.global_basis.z * 4.0, b + Vector3(0, 1.3, 0))
	await get_tree().create_timer(2.5).timeout
	await _cek("15_kapi")
	_bas("move_forward", true)
	_bak("donus", await _bekle(func() -> bool: return not kb.iceride, 25.0), str(kb.son_sonuc))
	_bas("move_forward", false)
	if gomulu:
		return _son()
	await get_tree().create_timer(1.5).timeout
	await _cek("16_buroda")
	if kb.kapi_yeri():
		var yp := pl.global_transform
		await _izler("17_izler_yas", kb.kapi_yeri())
		pl.global_transform = yp
	var ky: Dictionary = kb.koridor_yeri()      # koridordaki kapıdan ortaya çıkılır, koridorda olmayandan girilen yere
	var bek: Vector3 = ch.bureau.to_global(ky["donus_yer"]) if not ky.is_empty() else once[0]
	_bak("yer", Vector2(pl.global_position.x - bek.x, pl.global_position.z - bek.z).length() < 0.6, str(pl.global_position))
	_bak("hedef", ch.hud._hedef_ham == once[1])
	_bak("ortam geri", ch.bureau.env_node.environment == once[2])
	_bak("buro geri", ch.bureau.visible == once[3] and ch.bureau.process_mode != PROCESS_MODE_DISABLED and not ch._busy)
	_bak("hiz", is_equal_approx(pl.hiz(), 1.0), str(pl.hiz()))
	_bak("goz", absf(pl.eye_height - pl.eye_rest) < 0.02, str(pl.eye_height))
	_son()


## Koridordaki çamurlu izler, asansörün önünden ve kapının önünden
func _izler(ad: String, st: Node3D) -> void:
	pl.global_position = Vector3(-0.6, 0.1, -36.0)
	pl.face(Vector3(0.4, 0.0, -41.0))
	await get_tree().create_timer(0.6).timeout
	await _cek(ad + "1")
	pl.global_position = Vector3(st.global_position.x * 0.1, 0.1, st.global_position.z + 3.2)
	pl.face(st.global_position + Vector3(-0.6, -0.6, 0.4))
	await get_tree().create_timer(0.6).timeout
	await _cek(ad + "2")


func _cekilme() -> void:
	for i in 5:
		await get_tree().create_timer(0.8).timeout
		await _cek("00_cekilme%d" % i)


func _doldur(barut: bool, islat := false) -> void:
	var c: CannonCrew = s.crew
	if barut:
		await _bekle(func() -> bool: return c.state == "powder", 20.0)
		await _git(c.supplies["powder"] + Vector3(0.5, 0, 1.2), c.supplies["powder"] + Vector3(0, 0.4, 0))
		await _e()
		_bak("barut elde", c.carrying == "powder", "%s state=%s sogu=%.2f uzak=%.1f donuk=%s basili=%s" % [c.carrying, c.state, c._cooldown,
			pl.global_position.distance_to(c.supplies["powder"]), pl.frozen, Input.is_action_pressed("interact")])
		if islat:
			await _cek("12a_barut_elde")
			var su: Vector3 = s.to_global(s._su("su_kova"))
			await _git(su + Vector3(0.5, 0, 1.35), su + Vector3(0, 0.7, 0))
			_bas("interact", true)
			await get_tree().create_timer(0.9).timeout
			await _cek("12b_islatma")
			await get_tree().create_timer(0.9).timeout
			_bas("interact", false)
			_bak("barut islak", s.barut_islak)
		await _namlu()
		_bak("barut namluda", c.state == "ball", c.state)
	await _bekle(func() -> bool: return c.state == "ball", 20.0)
	await _git(c.supplies["ball"] + Vector3(-1.0, 0, 1.0), c.supplies["ball"] + Vector3(0, 0.2, 0))
	await _e()
	_bak("gulle elde", c.carrying == "ball", c.carrying)
	if atis_no == 0:
		await _cek("06b_gulle")
	atis_no += 1
	await _namlu()
	_bak("gulle namluda", c.state == "aim", c.state)

var atis_no := 0


func _namlu() -> void:
	var m: Vector3 = s.crew.muzzle.global_position
	await _git(m + Vector3(-1.1, -m.y, -0.7), m)
	await _e()
	await get_tree().create_timer(0.9).timeout


func _nisan(yaw: float, elev: float, ad: String) -> void:
	var c: CannonCrew = s.crew
	await _git(c.aim_spot, c.muzzle.global_position)
	await _e()
	await get_tree().create_timer(0.8).timeout
	_bak("nisan", c._aiming, "%s elev=%.1f" % [c.state, c.elev])
	if c._aiming:
		c.yaw = clampf(yaw, -c.yaw_limit, c.yaw_limit)
		c.elev = clampf(elev, c.pitch_min, c.pitch_max)
		c._apply_aim()
	await _k(4)
	await _cek(ad + "_nisan")
	var n0: int = s.atis
	await _e()
	await get_tree().create_timer(1.9).timeout
	await _cek(ad + "_ucus")
	_bak("atis bitti", await _bekle(func() -> bool: return s.atis > n0, 30.0), "sekme=%d" % s.son)


var _en := Vector2(-4.0, 1.0)

## Hangi yön ve yükseklik kaç sekme verir (oyunun kendi zemini ve hesabıyla)
func _tara() -> void:
	const Sekme := preload("res://scripts/combat/sekme.gd")
	var t0: Transform3D = s.top.transform
	s.top.transform = s._n("top")
	var piv: Node3D = s.top.get_node("Pivot")
	var agiz: Vector3 = (s.top.get_node("Pivot/Muzzle") as Node3D).global_position
	var o := piv.global_position
	var uz := agiz.distance_to(o)
	var en := -1
	var say := 0
	for yi in range(-60, -19, 2):
		var satir := ""
		for ei in range(-4, 25, 2):
			var y := deg_to_rad(yi * 0.1)
			var e := deg_to_rad(ei * 0.1)
			var d := (Vector3.FORWARD.rotated(Vector3.UP, y) * cos(e) + Vector3.UP * sin(e)).normalized()
			var r: Dictionary = Sekme.yol(o + d * (uz + 0.7), d * 62.0, s.camur.yuzey, {})
			satir += str(r["sekme"])
			if r["sekme"] >= 3:
				say += 1
				# en geniş bölgenin ortası: komşuları da tutan
				if r["sekme"] >= en:
					en = r["sekme"]
					_en = Vector2(yi * 0.1, ei * 0.1)
		print("K15 TARA yon=%.1f  yukseklik -0.4..2.4: %s" % [yi * 0.1, satir])
	_bak("uc sekme penceresi", say >= 12, "%d nokta, en iyi %s (%d)" % [say, _en, en])
	s.top.transform = t0


## Bölüm 3'ün bu denemede okunan yanı: oyuncu, ekran, Büro'nun kancası ve ortamı
class Bos extends Node3D:
	var player: Player
	var hud: Hud
	var bureau: BosBuro
	var _busy := false


class BosBuro extends Node3D:
	var env_node: WorldEnvironment
	func kapi_isi(_y: String, _i: Callable, _h := Callable()) -> void: pass
	func kapi_istemi(_y: String, _a: String) -> void: pass


## Karenin bütün _process yazımları bitince (çizilecek hâl). process_frame'de okunan el, fizik adımının ara yazımı olabilir: parmaklar 38 mm uzakta ölçülüyordu
class Gec extends Node:
	signal son
	func _process(_d: float) -> void:
		son.emit()

var _gec: Node

func _cizim() -> void:
	if not is_instance_valid(_gec):
		_gec = Gec.new()
		_gec.process_priority = 100000
		add_child(_gec)
	await _gec.son


func _bos_sahne() -> Node:
	var b := Bos.new()
	b.name = "Bolum"
	get_tree().root.add_child(b)
	get_tree().current_scene = b
	b.hud = Hud.new()
	b.add_child(b.hud)
	b.player = Player.new()
	b.add_child(b.player)
	b.bureau = BosBuro.new()
	b.add_child(b.bureau)
	b.bureau.env_node = WorldEnvironment.new()
	b.bureau.env_node.environment = Environment.new()
	b.bureau.add_child(b.bureau.env_node)
	var yer := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	yer.add_child(cs)
	b.bureau.add_child(yer)
	b.player.global_position = Vector3(0, 0.1, 0)
	preload("res://scripts/kapi_bolumu.gd").kur(b, b.bureau, load("res://scripts/uc_sekme_1815.gd").kapi_ayari({"mesgul": func(on: bool) -> void: b._busy = on}))
	return b


func _son() -> void:
	if gomulu:
		saha_bitti.emit()
		return
	Engine.time_scale = 1.0
	print("K15 BITTI hata=%d" % hata)
	get_tree().quit()
