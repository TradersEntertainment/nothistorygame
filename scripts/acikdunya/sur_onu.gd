extends RefCounted
## SUR ÖNÜ: kuşatmada kapalı kapıların ve hendeğin ovaya bakan yanı. Kapı örülüdür, savunan dışarı çıkmaz: surun üstünden seslenir,
## yaklaşanın önüne uyarı oku düşer; dinlemeyenin çevresine yaylım iner ve siperdekiler onu geri çeker. Can gitmez.
## Bölge verisi yer_bolgeleri.gd'de ("uzaktan": true); sahibi yer_kurali.gd (şüphe, göz ve kademe onundur, burası yürütür).

const Yer := preload("res://scripts/acikdunya/yer_bolgeleri.gd")
const Yakalanma := preload("res://scripts/level/yakalanma.gd")
const SAKIN := 0                 # YerKurali'nin kademeleri
const BAKIS := 1
const DUR := 2
const ESIK_YAYLIM := 100.0
const DURAN := 8.0              # duran, sur boyunca ya da geri giden: şüphe/sn
const YAKLASAN := 21.0          # sura doğru yürüyen: "Dur!" hendeğe inmeden yetişir
const YAKLASAN_UYARILI := 10.0  # uyarıdan sonra: yaylıma en az 5 sn kalır
const HENDEK_Y := -1.5          # bundan aşağısı hendek: iki yandaki kuleler boydan boya görür
const OK_KALIR := 14.0

var y                           # YerKurali
var ok := 0                     # atılan ok (deneme)
var _z := INF                   # sura uzaklık (son tik)
var _ikinci := false
var _adam: Node3D
var _agiz: Node3D               # yakında gerçek savunan yoksa sesin çıktığı yer
var _yazi_t := 0.0
var _yazili := false            # uyarı şu an ekranda


func _init(kural) -> void:
	y = kural


## Bölgenin gözcüsü: oyuncunun hizasında, dış surun mazgal arası (sahne koordinatında)
func gozcu(p: Vector3) -> Vector3:
	return y._cerceve.affine_inverse() * ((y.bolge["gozcu"] as Callable).call(y._cerceve * p) as Vector3)


func isle(dt: float, p: Vector3, kk: int) -> void:
	y._k_t += dt
	y._bos_t = 0.01              # duran oyuncuda da işler
	var q := gozcu(p)
	var u := Vector2(q.x - p.x, q.z - p.z).length()
	var yaklasti := u < _z - 0.1 * dt
	_z = u
	var gordu: bool = kk >= Yer.IZIN and y._af <= 0.0 and y._gizli.is_empty() and _acik(q, p)
	if gordu:
		y.kusku = minf(ESIK_YAYLIM if kk == Yer.YASAK else 60.0, y.kusku + (DURAN if not yaklasti else (YAKLASAN_UYARILI if y.kademe == DUR else YAKLASAN)) * dt)
	else:
		y.kusku = maxf(0.0, y.kusku - 9.0 * dt)
	_yazi_isle(dt)
	match y.kademe:
		SAKIN, BAKIS:
			if y.kusku >= y.ESIK_DUR and gordu:
				y._kademe_ol(DUR)
				_ikinci = false
				_seslen(q)
				if kk == Yer.YASAK:
					_ok_at(q, _onune(q, p, 2.6), 0.5)
				if kk == Yer.YASAK:      # yalnız seslenilen (yan tutmayan, gece şehirli) düşman değildir, ok da atılmaz: yazı yok
					_yazi_t = 3.2
				y.durduruldu.emit(_adam, String(y.bolge.get("id", "")))
			elif y.kusku >= y.ESIK_BAK:
				y._kademe_ol(BAKIS)
			elif y.kusku < y.ESIK_BAK * 0.6:
				y._kademe_ol(SAKIN)
		DUR:
			if y.kusku >= ESIK_YAYLIM and y.bolge.has("okcu") and bool((y.bolge["okcu"] as Callable).call()):
				pass      # surda gerçek okçular atıyor (sur_karsilama.gd): oyuncu tutulup geri çekilmez, kalkanıyla ilerleyebilir
			elif y.kusku >= ESIK_YAYLIM:
				_yaylim(q, p)
			elif y.kusku >= 72.0 and not _ikinci:
				_ikinci = true
				for i in 2:
					_ok_at(q + Vector3(i * 1.6 - 0.8, 0, 0), _onune(q, p, 1.5 + i * 0.5), 0.35)
			elif y.kusku < 28.0:
				y._kademe_ol(BAKIS)


## Uyarı yazısı 3,2 sn durur. Konuşma ya da seçenek kutusu açıkken yazılmaz (aynı yerde duruyorlar), kapanınca gelir
func _yazi_isle(dt: float) -> void:
	if _yazi_t <= 0.0:
		return
	if y.player.has_meta("sur_okculari"):      # okçular nişan aldı: "Kalkanı kaldır" yazısı aynı yerde çıkıyor, üst üste binmesin
		_yazi_sil()
		return
	var kutu: bool = y.hud.line_open or y.hud.is_choosing()
	if kutu == _yazili:
		_yazili = not kutu
		y._qte_yaz("" if kutu else y._yazi("UI_KURAL_SUR", "UI_TRESPASS_WARN" if String(y._kisi.get("taraf", "")) == "O" else ""))
	if _yazili:
		_yazi_t -= dt
	if _yazi_t <= 0.0 or y.kademe != DUR and y.kademe != BAKIS:
		_yazi_sil()


func _yazi_sil() -> void:
	_yazi_t = 0.0
	_yazili = false
	y._qte_yaz("")


## Oyuncu bölgeden çıktı
func cik() -> void:
	if _z == INF:
		return
	_z = INF
	_yazi_sil()
	if y.kademe == DUR:
		y.kusku = minf(y.kusku, 30.0)
		y._kademe_ol(BAKIS)


## Kural susturuldu ya da kapatıldı (ekranı yer_kurali.gd toplar)
func birak() -> void:
	_z = INF
	_yazi_t = 0.0


func _acik(q: Vector3, p: Vector3) -> bool:
	if (y._cerceve * p as Vector3).y < HENDEK_Y:
		return true
	var r := PhysicsRayQueryParameters3D.create(q, p + Vector3(0, maxf(0.6, y.player.eye_height - 0.1), 0), 1)
	r.exclude = [y.player.get_rid()]
	var h: Dictionary = y.player.get_world_3d().direct_space_state.intersect_ray(r)
	return h.is_empty() or (h["position"] as Vector3).distance_to(r.to) < 1.0


## Surda oyuncuya en yakın gerçek savunan bağırır; yoksa ses surun üstünden gelir
func _seslen(q: Vector3) -> void:
	_adam = null
	var en := 24.0
	# Surdakilerin çoğu Garrison.man (Person): yalnız "soldiers" aranınca hiçbiri bulunmuyor, konuşma kartı yüzsüz kalıyordu
	for n in y.get_tree().get_nodes_in_group("soldiers") + y.get_tree().get_nodes_in_group("persons").filter(func(k: Node) -> bool: return k.has_meta("garrison")):
		var s := n as Node3D
		if s == null or not s.is_visible_in_tree() or absf(s.global_position.y + 1.6 - q.y) > 2.5:
			continue
		var u := s.global_position.distance_to(q)
		if u < en:
			en = u
			_adam = s
	if _adam == null:
		if not is_instance_valid(_agiz):
			_agiz = Node3D.new()
			_agiz.name = "SurSesi"
			y.get_parent().add_child(_agiz)
		_agiz.global_position = q
		_adam = _agiz
	elif _adam is Person and _adam.get("rig") != null:
		(_adam as Person).face_toward(y.player.global_position)
	if not bool(y._ops.get("sessiz", false)):
		y.hud.witness_bark(_adam, "UI_STREET_BYZSOL", "SPK_CITY_GUARD", "CL_BARK_HALT")


## Oyuncunun sura bakan yanında m metre öndeki zemin
func _onune(q: Vector3, p: Vector3, m: float) -> Vector3:
	var d := Vector3(q.x - p.x, 0, q.z - p.z).normalized().rotated(Vector3.UP, randf_range(-0.35, 0.35))
	return _yere(p + d * m, p.y)


func _yere(c: Vector3, y0: float) -> Vector3:
	var fy := Unclip.floor_y(y.player, Vector3(c.x, y0, c.z), 2.0, 7.0)
	return Vector3(c.x, y0 if is_nan(fy) else fy, c.z)


## Surdan yay çizip yere saplanan ok
func _ok_at(q: Vector3, hedef: Vector3, gecik := 0.0) -> void:
	ok += 1
	var sahne := y.get_parent() as Node3D
	var a := MeshInstance3D.new()
	a.name = "SurOku"
	a.mesh = Assault.arrow_mesh()
	a.material_override = Crowd.material()
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.visible = false
	sahne.add_child(a)
	var u := q.distance_to(hedef)
	var yuk := clampf(u * 0.07, 0.6, 2.5)
	# Ucu 12 cm gömülü: ağın ucu +z 0,515
	var yer := func(t: float) -> Vector3: return q.lerp(hedef, t) + Vector3(0, yuk * 4.0 * t * (1.0 - t), 0)
	var uc := func(t: float) -> void:
		if not is_instance_valid(a) or not a.is_inside_tree():
			return
		a.visible = true
		var c: Vector3 = yer.call(t)
		var yon: Vector3 = ((yer.call(minf(1.0, t + 0.02)) as Vector3) - (yer.call(maxf(0.0, t - 0.02)) as Vector3)).normalized()
		a.global_transform = Transform3D(Basis.looking_at(-yon, Vector3.UP if absf(yon.y) < 0.95 else Vector3.RIGHT), c - yon * 0.39)
	var tw := a.create_tween()
	tw.tween_interval(maxf(0.01, gecik))
	tw.tween_callback(func() -> void: Audio.sfx_at("ok_gec", a, 1.5, 1.10))
	tw.tween_method(uc, 0.0, 1.0, clampf(u / 34.0, 0.35, 1.1))
	tw.tween_callback(func() -> void:
		Audio.sfx_at("ok_yer", hedef, 0.0, 1.28)
		Vfx.dust(sahne, hedef, 0.3))
	tw.tween_interval(OK_KALIR)
	tw.tween_callback(a.queue_free)


## Uyarıyı dinlemedi: çevresine yaylım iner, siperdekiler kolundan tutup geri çeker
func _yaylim(q: Vector3, p: Vector3) -> void:
	y._busy = true
	y.caught += 1
	var no: int = y._is_no
	var id := String(y.bolge.get("id", ""))
	y.player.frozen = true
	if y.player.zone_focus == y.ETKILESIM:
		y.player.zone_focus = ""
	_yazi_sil()
	Audio.sfx("war_cry", -10.0, 0.95)
	for i in 9:
		var a := TAU * i / 9.0 + randf_range(-0.25, 0.25)
		_ok_at(q + Vector3(randf_range(-6.0, 6.0), 0, 0), _yere(p + Vector3(sin(a), 0, cos(a)) * randf_range(0.9, 2.6), p.y), randf_range(0.0, 0.45))
	y.yakalandi.emit(id)
	if GameState.autotest:
		print("YERKURALI surdan yaylim=%d bolge=%s" % [y.caught, id])
	await y.get_tree().create_timer(1.35, false).timeout
	if not is_instance_valid(y) or not y.is_inside_tree() or y._is_no != no:
		return
	Audio.sfx("ok_gec", 6.5, 0.93)
	Fx.trauma(0.3)
	if y.bolge.get("it", false):      # bölgenin "it" ayarı: ekran kararmaz, oyuncu taşınmaz, kendi ayağıyla birkaç adım geri çekilir
		await Yakalanma.it(y.get_parent(), q, 6.0)
		if not is_instance_valid(y) or not y.is_inside_tree() or y._is_no != no:
			return
		y.kusku = 0.0
		y._af = 6.0
		y._davranis_n = ""
		y._kademe_ol(SAKIN)
		y.player.frozen = false
		y._busy = false
		y.serbest.emit(id, y.player.global_position, false)
		return
	await y.hud.fade_to(1.0, 0.3)
	if not is_instance_valid(y) or not y.is_inside_tree() or y._is_no != no:
		return
	var c: Vector3 = y._cikis_bul()
	if not y._yakin_mi(c):      # gece ordugâh da kâğıt soruyor: geldiği yana, okun yetişmediği yere
		c = p + Vector3(p.x - q.x, 0, p.z - q.z).normalized() * 26.0
	var w: Vector3 = y._cerceve * c          # ovanın yüzü: yükseklik hendeğin dibinden alınınca toprağın altına bırakıyordu
	w.y = maxf(w.y, 0.0)
	c = y._cerceve.affine_inverse() * w
	var to: Vector3 = _yere(c, c.y) + Vector3(0, 0.05, 0)
	y.player.global_position = to
	y.player.velocity = Vector3.ZERO
	y.player.face(Vector3(q.x, to.y + 1.6, q.z))
	y._eski = to
	var kart: String = y._yazi("UI_KURAL_SUR_DON", "")
	if kart != "":
		await y.hud.card([[kart, 24, Color("f2e6c9")]], 2.0 if not GameState.autotest else 0.3)
		y.hud.clear_card()
	if not is_instance_valid(y) or not y.is_inside_tree() or y._is_no != no:
		return
	y.kusku = 0.0
	y._af = y.AF
	y._davranis_n = ""
	y._kademe_ol(SAKIN)
	y._bolge_p = Vector3.INF
	y._bolge_bak(to)
	await y.hud.fade_to(0.0, 0.35)
	if not is_instance_valid(y) or not y.is_inside_tree() or y._is_no != no:
		return
	y.player.frozen = false
	y._busy = false
	y.serbest.emit(id, to, false)
