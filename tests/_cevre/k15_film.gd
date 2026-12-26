extends "res://tests/_cevre/k15_akis.gd"
## 1815 kapısının filmi: akış denemesinin aynısı, ama oyuncu ışınlanmaz; dönerek bakar, tuşla yürür, namluyu eliyle kurar gibi kurar.
## Onay bekleyen sözler C:/oyun/ses/taslak'tan, yalnız bu koşuda. Kayıt: bash C:/oyun/arac/k15_film.sh
const SES := "C:/oyun/ses/taslak/"
const SOZLER := {
	"dustu": ["K15T_DUSTU", "Ben sadece bakıyordum."],
	"karsila": ["K15T_KARSILA", "Denetçi mi? Güzel. Önce şu topu çamurdan çıkarın."],
	"kural": ["K15T_KURAL", "Gülle sekerse toprak kurudur, saldırırım. Saplanırsa beklerim. Bana üç sekme lazım."],
	"sekti": ["K15T_SEKTI", "Sekti! Demek kurumuş. Saldırı başlasın!"],
	"suda": ["K15T_SUDA", "Suda sekti, Majesteleri. Su genellikle ıslaktır."],
	"yakindan": ["K15T_YAKINDAN", "Bir daha atın, yakından bakacağım. Namluyu ben çeviririm; topçu subayıydım."],
	"sapma": ["K15T_SAPMA", "Kayıtlarda saldırı on bir buçukta. Saat daha on buçuk. Bu sapma... bana ait."],
	"islak": ["K15T_ISLAK", "Toprak... ıslak. Bekleriz."],
	"drouot": ["K15T_DROUOT", "Beklemeyi ben önerdim derim. Kim hatırlayacak?"],
	"kurudu": ["K15T_KURUDU", "Kurudu. İlk top sizin, denetçi bey."],
	"kayit": ["K15T_KAYIT", "On bir buçuk. Kayıtlara uygun."],
	"izler": ["K15T_IZLER", "Bu izler benimmiş."]}
var _tut: Array = []


func _ready() -> void:
	kare = "" if DisplayServer.get_name() == "headless" else "film"      # filmde zaman gerçek hızında aksın (kare alınmaz)
	var ceviri := Translation.new()
	ceviri.locale = "tr"
	var t := {}
	for ad: String in SOZLER:
		var k: String = SOZLER[ad][0]
		ceviri.add_message(k, SOZLER[ad][1])
		var a := AudioStreamMP3.load_from_file(SES + k + ".mp3")
		if a:
			a.take_over_path("res://assets/audio/voice/tr/%s.mp3" % k)
			_tut.append(a)
		t[ad] = k
	ceviri.add_message("SPK_DROUOT", "General Drouot")
	TranslationServer.add_translation(ceviri)
	load("res://scripts/uc_sekme_1815.gd").TASLAK = t
	super()


func _sn2(t: float) -> void:
	await get_tree().create_timer(t).timeout


## Film kaydında bilgisayarın saati oyununkinden geri kalır: süre kare sayısıyla tutulur
func _bekle(f: Callable, sn := 25.0) -> bool:
	var t := 0.0
	while not f.call():
		t += get_process_delta_time()
		if t > sn * 1.6:
			return false
		await get_tree().process_frame
	return true


func _cek(ad: String) -> void:
	print("K15 FILM kare=%d %s" % [Engine.get_process_frames(), ad])


func _cekilme() -> void:
	print("K15 FILM kare=%d cekilme" % Engine.get_process_frames())


func _don(bak: Vector3, sn := 0.7) -> void:
	var to := bak - pl.global_position
	var y := atan2(-to.x, -to.z)
	var x := atan2(to.y - pl.eye_height, Vector2(to.x, to.z).length())
	var y0 := pl.rotation.y
	var x0 := pl.camera.rotation.x
	var fark := wrapf(y - y0, -PI, PI)
	var sure := maxf(sn, absf(fark) / 2.2)
	var t := 0.0
	while t < sure:
		t += get_process_delta_time()
		var u := smoothstep(0.0, 1.0, minf(t / sure, 1.0))
		pl.rotation.y = y0 + fark * u
		pl.camera.rotation.x = lerpf(x0, x, u)
		await get_tree().process_frame


## Topun çevresinden dolaşan ara noktalar (yol topun içinden geçiyorsa)
func _dolas(p: Vector3) -> Array:
	if not is_instance_valid(s) or not is_instance_valid(s.top):
		return [p]
	var a: Vector3 = s.top.to_local(pl.global_position)
	var b: Vector3 = s.top.to_local(p)
	var kes := false
	for i in 21:
		var q := a.lerp(b, i / 20.0)
		if absf(q.x) < 1.25 and q.z > -1.7 and q.z < 2.3:
			kes = true
	if not kes:
		return [p]
	var yan := signf(b.x) if absf(b.x) > 0.9 else signf(a.x) if absf(a.x) > 0.2 else 1.0
	var o: Array = []
	for z in [a.z, b.z]:
		var w: Vector3 = s.top.to_global(Vector3(yan * 2.1, 0, clampf(z, -2.2, 2.9)))
		o.append(Vector3(w.x, p.y, w.z))
	return o + [p]


func _yuru(p: Vector3, dur: float) -> void:
	var uzak := Vector2(p.x - pl.global_position.x, p.z - pl.global_position.z).length()
	if uzak < 0.5 or pl.frozen:
		return
	await _don(Vector3(p.x, pl.global_position.y + pl.eye_height - 0.25, p.z), 0.35)
	_bas("move_forward", true)
	var t := 0.0
	var en := uzak
	var takildi := 0.0
	while t < uzak / 0.7 + 1.5 and takildi < 0.45:
		var dt := get_process_delta_time()
		t += dt
		var d := Vector2(p.x - pl.global_position.x, p.z - pl.global_position.z)
		if d.length() < dur or d.length() > en + 0.3:
			break
		takildi = 0.0 if d.length() < en - 0.004 else takildi + dt
		en = minf(en, d.length())
		pl.rotation.y = lerp_angle(pl.rotation.y, atan2(-d.x, -d.y), 0.15)
		await get_tree().process_frame
	_bas("move_forward", false)


func _git(p: Vector3, bak: Vector3) -> void:
	var L := _dolas(p)
	for i in L.size():
		await _yuru(L[i], 0.3 if i == L.size() - 1 else 0.55)
	var p0 := pl.global_position
	var y: float = s.camur.yer_y(p.x, p.z) + 0.05 if is_instance_valid(s) else p.y
	var h := Vector3(p.x, y, p.z)
	if p0.distance_to(h) > 0.8:
		print("K15 FILM kaydirildi %.1f m" % p0.distance_to(h))
	var sure := clampf(p0.distance_to(h) / 1.6, 0.05, 1.2)
	var t2 := 0.0
	_don(bak, maxf(sure, 0.6))
	while t2 < maxf(sure, 0.65):
		t2 += get_process_delta_time()
		pl.global_position = p0.lerp(h, smoothstep(0.0, 1.0, minf(t2 / sure, 1.0)))
		pl.velocity = Vector3.ZERO
		await get_tree().process_frame
	pl.face(bak)
	await _k(4)


## Koridor: önce asansörün önündeki izler, sonra izleri sürerek 1815 kapısı
func _izler(ad: String, st: Node3D) -> void:
	print("K15 FILM kare=%d %s" % [Engine.get_process_frames(), ad])
	if ad.begins_with("17"):
		pl.global_position = Vector3(st.global_position.x * 0.1, 0.1, st.global_position.z + 3.2)
		pl.face(st.global_position + Vector3(-0.6, -0.6, 0.4))
		await _sn2(0.8)
		await ch.hud.say("SPK_NIHAT", "K15T_IZLER")
		await _sn2(1.5)
		return
	pl.global_position = Vector3(-0.6, 0.1, -46.0)
	pl.face(Vector3(0.4, 0.0, -51.0))
	await _sn2(2.0)
	pl.frozen = false
	await _git(Vector3(st.global_position.x * 0.15, 0.1, st.global_position.z + 3.0), st.global_position + Vector3(-0.6, -0.6, 0.4))
	await _sn2(1.6)
	await _don(st.global_position + Vector3(0, 0.2, 0), 0.8)
	await _sn2(0.8)


func _nisan(yaw: float, elev: float, ad: String) -> void:
	var c: CannonCrew = s.crew
	await _git(c.aim_spot, c.muzzle.global_position)
	await _e()
	await _sn2(0.9)
	_bak("nisan", c._aiming, "%s elev=%.1f" % [c.state, c.elev])
	var y0: float = c.yaw
	var e0: float = c.elev
	var t := 0.0
	while c._aiming and t < 2.4:
		t += get_process_delta_time()
		var u := smoothstep(0.0, 1.0, minf(t / 2.2, 1.0))
		c.yaw = lerpf(y0, clampf(yaw, -c.yaw_limit, c.yaw_limit), u)
		c.elev = lerpf(e0, clampf(elev, c.pitch_min, c.pitch_max), u)
		c._apply_aim()
		await get_tree().process_frame
	await _sn2(0.5)
	var n0: int = s.atis
	await _cek(ad)
	await _e()
	_bak("atis bitti", await _bekle(func() -> bool: return s.atis > n0, 30.0), "sekme=%d" % s.son)


func _orta(once: Array) -> void:
	if not await _an("it", 40.0):
		return _son()
	await _git(s.top.to_global(Vector3(1.4, 0, 2.6)), s.top.to_global(Vector3(0.3, 0.8, 1.3)))
	await _e()
	await _k(10)
	_bas("interact", true)
	await _an("ilk", 40.0)
	_bas("interact", false)
	await _doldur(false)
	await _nisan(0.0, 9.0, "07_ilk")
	if not await _an("sekme", 40.0):
		return _son()
	await _doldur(false)
	await _nisan(8.0, 7.0, "08_bos")
	await _bekle(func() -> bool: return s.crew.state == "powder" or s.crew.state == "ball", 20.0)
	await _doldur(false)
	await _nisan(_en.x, _en.y, "09_sekme")
	if not await _an("sapma", 30.0):
		return _son()
	await _sn2(0.4)
	await _git(s.top.to_global(Vector3(2.3, 0, 0.2)), s.nap.global_position + Vector3(0, 1.4, 0))
	await _izle(func() -> bool: return s.an == "islak", 60.0)
	await _son_yari(once)


## Napolyon'u gözle izler (yürürken, suya otururken)
func _izle(bitti: Callable, sn: float) -> void:
	var t := 0.0
	while not bitti.call() and t < sn:
		t += get_process_delta_time()
		if not pl.frozen:
			var d: Vector3 = s.nap.global_position + Vector3(0, 1.1, 0) - pl.global_position
			pl.rotation.y = lerp_angle(pl.rotation.y, atan2(-d.x, -d.z), 0.07)
			pl.camera.rotation.x = lerpf(pl.camera.rotation.x, atan2(d.y - pl.eye_height, Vector2(d.x, d.z).length()), 0.07)
		await get_tree().process_frame


func _son_yari(once: Array) -> void:
	if not await _an("islak", 60.0):
		return _son()
	await _doldur(true, true)
	await _nisan(0.0, 6.0, "13_islak")
	await _sn2(0.6)
	await _don(s.nap.global_position + Vector3(0, 1.2, 0), 0.8)
	await _bekleyis(once)
